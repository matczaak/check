#import "CKLocalStockfish.h"
#import "CKFairPlayGuard.h"

#include <condition_variable>
#include <iostream>
#include <mutex>
#include <pthread.h>
#include <queue>
#include <sstream>
#include <streambuf>
#include <string>
#include <sys/resource.h>
#include <thread>
#include <vector>
#import <QuartzCore/QuartzCore.h>

#include "bitboard.h"
#include "endgame.h"
#include "position.h"
#include "search.h"
#include "thread.h"
#include "tt.h"
#include "uci.h"

namespace PSQT {
void init();
}

@implementation CKStockfishInfo
@end

namespace {

class QueueInputBuf : public std::streambuf {
public:
    void pushLine(const std::string &line) {
        {
            std::lock_guard<std::mutex> lk(mu_);
            lines_.push(line + "\n");
        }
        cv_.notify_one();
    }

    void close() {
        {
            std::lock_guard<std::mutex> lk(mu_);
            closed_ = true;
        }
        cv_.notify_all();
    }

protected:
    int_type underflow() override {
        if (gptr() < egptr()) return traits_type::to_int_type(*gptr());
        std::unique_lock<std::mutex> lk(mu_);
        cv_.wait(lk, [this]() { return !lines_.empty() || closed_; });
        if (lines_.empty()) return traits_type::eof();
        current_ = std::move(lines_.front());
        lines_.pop();
        setg(&current_[0], &current_[0], &current_[0] + current_.size());
        return traits_type::to_int_type(*gptr());
    }

private:
    std::mutex mu_;
    std::condition_variable cv_;
    std::queue<std::string> lines_;
    std::string current_;
    bool closed_ = false;
};

class CallbackOutputBuf : public std::streambuf {
public:
    using LineCallback = std::function<void(const std::string &)>;
    explicit CallbackOutputBuf(LineCallback cb) : cb_(std::move(cb)) {}

protected:
    int_type overflow(int_type ch) override {
        if (ch == traits_type::eof()) return ch;
        std::string lineToEmit;
        {
            std::lock_guard<std::mutex> lk(mu_);
            char c = static_cast<char>(ch);
            if (c == '\n') {
                lineToEmit.swap(buf_);
            } else if (c != '\r') {
                buf_ += c;
            }
        }
        if (cb_ && !lineToEmit.empty()) cb_(lineToEmit);
        return ch;
    }

    int sync() override {
        std::string lineToEmit;
        {
            std::lock_guard<std::mutex> lk(mu_);
            lineToEmit.swap(buf_);
        }
        if (cb_ && !lineToEmit.empty()) cb_(lineToEmit);
        return 0;
    }

private:
    LineCallback cb_;
    std::mutex mu_;
    std::string buf_;
};

} // namespace

@interface CKLocalStockfish () {
    QueueInputBuf *_inBuf;
    CallbackOutputBuf *_outBuf;
    std::streambuf *_origCin;
    std::streambuf *_origCout;
    std::thread _engineThread;
    BOOL _started;
    std::mutex _handlerMutex;
    NSInteger _activeSearchCount;
    CFTimeInterval _lastInfoTime[4];
    NSInteger _lastInfoDepth[4];
}
@property (nonatomic, copy) CKStockfishBestMoveBlock bestMoveHandler;
@property (nonatomic, copy) CKStockfishInfoBlock infoHandler;
@property (nonatomic, copy) CKStockfishEvalBlock evalHandler;
@property (nonatomic, strong) CKStockfishInfo *latestEvalInfo;
@end

@implementation CKLocalStockfish

+ (instancetype)sharedEngine {
    static CKLocalStockfish *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[CKLocalStockfish alloc] init];
    });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _started = NO;
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleFairPlayLockChanged:)
                                                     name:CKFairPlayLockDidChangeNotification
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    if (_started && _inBuf) {
        _inBuf->pushLine("quit");
        _inBuf->close();
        if (_engineThread.joinable()) _engineThread.join();
        std::cin.rdbuf(_origCin);
        std::cout.rdbuf(_origCout);
        delete _inBuf;
        delete _outBuf;
    }
}

- (void)handleFairPlayLockChanged:(NSNotification *)note {
    if ([[CKFairPlayGuard sharedGuard] isAnalysisLocked]) {
        [self stopSearch];
    }
}

- (void)startEngine {
    @synchronized(self) {
        if (_started) return;
        _started = YES;

        _inBuf = new QueueInputBuf();
        __weak CKLocalStockfish *weakSelf = self;
        _outBuf = new CallbackOutputBuf([weakSelf](const std::string &line) {
            [weakSelf handleUCILine:line];
        });

        _origCin = std::cin.rdbuf(_inBuf);
        _origCout = std::cout.rdbuf(_outBuf);

        _engineThread = std::thread([]() {
            struct sched_param sp;
            int policy = SCHED_OTHER;
            if (pthread_getschedparam(pthread_self(), &policy, &sp) == 0) {
                int minPrio = sched_get_priority_min(policy);
                int maxPrio = sched_get_priority_max(policy);
                sp.sched_priority = minPrio + (maxPrio - minPrio) / 4;
                pthread_setschedparam(pthread_self(), policy, &sp);
            }
            UCI::init(Options);
            PSQT::init();
            Bitboards::init();
            Position::init();
            Bitbases::init();
            Endgames::init();
            Threads.set(1);
            Search::clear();

            char prog[] = "stockfish";
            char *argv[] = { prog, nullptr };
            UCI::loop(1, argv);
            Threads.set(0);
        });

        [self sendCommand:@"uci"];
        [self sendCommand:@"setoption name Hash value 8"];
        [self sendCommand:@"setoption name Threads value 1"];
        [self sendCommand:@"isready"];
    }
}

- (void)sendCommand:(NSString *)cmd {
    if (!_started) [self startEngine];
    if (_inBuf && cmd.length > 0) {
        _inBuf->pushLine(cmd.UTF8String);
    }
}

- (void)stopSearch {
    if (!_started) return;
    {
        std::lock_guard<std::mutex> lk(_handlerMutex);
        self.bestMoveHandler = nil;
        self.infoHandler = nil;
        self.evalHandler = nil;
        self.latestEvalInfo = nil;
        for (int i = 0; i < 4; ++i) {
            _lastInfoTime[i] = 0;
            _lastInfoDepth[i] = 0;
        }
    }
    [self sendCommand:@"stop"];
}

- (void)requestBestMoveForFEN:(NSString *)fen
                        moves:(NSArray *)uciMoves
                   movetimeMs:(NSInteger)movetimeMs
                          elo:(NSInteger)elo
                     chess960:(BOOL)chess960
                   completion:(CKStockfishBestMoveBlock)completion {
    if ([[CKFairPlayGuard sharedGuard] isAnalysisLocked]) {
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(nil); });
        }
        return;
    }

    [self startEngine];
    [self sendCommand:@"stop"];

    {
        std::lock_guard<std::mutex> lk(_handlerMutex);
        self.infoHandler = nil;
        self.evalHandler = nil;
        self.latestEvalInfo = nil;
        self.bestMoveHandler = completion;
        _activeSearchCount++;
    }

    [self sendCommand:[NSString stringWithFormat:@"setoption name UCI_Chess960 value %@", chess960 ? @"true" : @"false"]];
    [self sendCommand:@"setoption name MultiPV value 1"];
    NSInteger effMovetime = MAX(50, movetimeMs);
    if (elo > 0 && elo < 2850) {
        NSInteger reqElo = MAX(1, elo);
        NSInteger clamped = MAX(1350, MIN(2850, reqElo));
        if (reqElo < 1350) {
            double ratio = (double)reqElo / 1350.0;
            effMovetime = MAX(50, (NSInteger)(effMovetime * ratio * 0.5));
        }
        [self sendCommand:@"setoption name UCI_LimitStrength value true"];
        [self sendCommand:[NSString stringWithFormat:@"setoption name UCI_Elo value %ld", (long)clamped]];
    } else {
        [self sendCommand:@"setoption name UCI_LimitStrength value false"];
    }

    NSMutableString *posCmd = [NSMutableString stringWithFormat:@"position %@",
                               fen.length > 0 ? [NSString stringWithFormat:@"fen %@", fen] : @"startpos"];
    if (uciMoves.count > 0) {
        [posCmd appendFormat:@" moves %@", [uciMoves componentsJoinedByString:@" "]];
    }
    [self sendCommand:posCmd];
    [self sendCommand:[NSString stringWithFormat:@"go movetime %ld", (long)effMovetime]];
}

- (void)evaluateFEN:(NSString *)fen
              moves:(NSArray *)uciMoves
         movetimeMs:(NSInteger)movetimeMs
         completion:(CKStockfishEvalBlock)completion {
    if ([[CKFairPlayGuard sharedGuard] isAnalysisLocked]) {
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, nil); });
        }
        return;
    }

    [self startEngine];
    [self sendCommand:@"stop"];

    {
        std::lock_guard<std::mutex> lk(_handlerMutex);
        self.bestMoveHandler = nil;
        self.infoHandler = nil;
        self.latestEvalInfo = nil;
        self.evalHandler = completion;
        _activeSearchCount++;
    }

    [self sendCommand:@"setoption name UCI_Chess960 value false"];
    [self sendCommand:@"setoption name UCI_LimitStrength value false"];
    [self sendCommand:@"setoption name MultiPV value 1"];

    NSMutableString *posCmd = [NSMutableString stringWithFormat:@"position %@",
                               fen.length > 0 ? [NSString stringWithFormat:@"fen %@", fen] : @"startpos"];
    if (uciMoves.count > 0) {
        [posCmd appendFormat:@" moves %@", [uciMoves componentsJoinedByString:@" "]];
    }
    [self sendCommand:posCmd];
    [self sendCommand:[NSString stringWithFormat:@"go movetime %ld", (long)MAX(80, movetimeMs)]];
}

- (void)startAnalysisForFEN:(NSString *)fen
                      moves:(NSArray *)uciMoves
                    multiPV:(NSInteger)multiPV
                   chess960:(BOOL)chess960
                infoHandler:(CKStockfishInfoBlock)infoHandler {
    if ([[CKFairPlayGuard sharedGuard] isAnalysisLocked]) {
        return;
    }

    [self startEngine];
    [self sendCommand:@"stop"];

    {
        std::lock_guard<std::mutex> lk(_handlerMutex);
        self.bestMoveHandler = nil;
        self.evalHandler = nil;
        self.latestEvalInfo = nil;
        self.infoHandler = infoHandler;
        _activeSearchCount++;
        for (int i = 0; i < 4; ++i) {
            _lastInfoTime[i] = 0;
            _lastInfoDepth[i] = 0;
        }
    }

    [self sendCommand:[NSString stringWithFormat:@"setoption name UCI_Chess960 value %@", chess960 ? @"true" : @"false"]];
    [self sendCommand:@"setoption name UCI_LimitStrength value false"];
    [self sendCommand:[NSString stringWithFormat:@"setoption name MultiPV value %ld", (long)MAX(1, MIN(3, multiPV))]];

    NSMutableString *posCmd = [NSMutableString stringWithFormat:@"position %@",
                               fen.length > 0 ? [NSString stringWithFormat:@"fen %@", fen] : @"startpos"];
    if (uciMoves.count > 0) {
        [posCmd appendFormat:@" moves %@", [uciMoves componentsJoinedByString:@" "]];
    }
    [self sendCommand:posCmd];
    [self sendCommand:@"go depth 20"];
}

- (void)handleUCILine:(const std::string &)line {
    if (line.rfind("bestmove ", 0) == 0) {
        std::istringstream iss(line);
        std::string tok, bm;
        iss >> tok >> bm;
        CKStockfishBestMoveBlock cb = nil;
        CKStockfishEvalBlock evCb = nil;
        CKStockfishInfo *evInfo = nil;
        {
            std::lock_guard<std::mutex> lk(_handlerMutex);
            if (_activeSearchCount > 0) _activeSearchCount--;
            if (_activeSearchCount > 0) return; // Stale bestmove from superseded search
            cb = self.bestMoveHandler;
            self.bestMoveHandler = nil;
            evCb = self.evalHandler;
            evInfo = self.latestEvalInfo;
            self.evalHandler = nil;
            self.latestEvalInfo = nil;
        }
        if (cb || evCb) {
            NSString *bmStr = (bm.empty() || bm == "(none)") ? nil : [NSString stringWithUTF8String:bm.c_str()];
            dispatch_async(dispatch_get_main_queue(), ^{
                if (cb) cb(bmStr);
                if (evCb) evCb(evInfo, bmStr);
            });
        }
        return;
    }

    if (line.rfind("info ", 0) == 0 && line.find(" pv ") != std::string::npos) {
        CKStockfishInfoBlock ib = nil;
        BOOL hasEval = NO;
        {
            std::lock_guard<std::mutex> lk(_handlerMutex);
            if (_activeSearchCount != 1) return; // Ignore info from superseded or stopped searches
            ib = self.infoHandler;
            hasEval = (self.evalHandler != nil);
        }
        if (!ib && !hasEval) return;

        CKStockfishInfo *info = [[CKStockfishInfo alloc] init];
        info.multiPV = 1;
        std::istringstream iss(line);
        std::string tok;
        while (iss >> tok) {
            if (tok == "depth") {
                int d = 0; iss >> d; info.depth = d;
            } else if (tok == "multipv") {
                int m = 1; iss >> m; info.multiPV = m;
            } else if (tok == "nodes") {
                unsigned long long n = 0; iss >> n; info.nodes = n;
            } else if (tok == "nps") {
                int n = 0; iss >> n; info.nps = n;
            } else if (tok == "score") {
                std::string kind; int val = 0;
                iss >> kind >> val;
                if (kind == "cp") {
                    info.isMate = NO;
                    info.scoreCP = val;
                } else if (kind == "mate") {
                    info.isMate = YES;
                    info.mateIn = val;
                    info.scoreCP = (val > 0) ? 10000 : -10000;
                }
            } else if (tok == "pv") {
                NSMutableArray *pv = [NSMutableArray array];
                std::string mv;
                while (iss >> mv) {
                    [pv addObject:[NSString stringWithUTF8String:mv.c_str()]];
                }
                info.pvUCI = pv;
                break;
            }
        }
        if (info.pvUCI.count > 0) {
            NSInteger pvIdx = MAX(1, MIN(3, info.multiPV));
            CFTimeInterval now = CACurrentMediaTime();
            {
                std::lock_guard<std::mutex> lk(_handlerMutex);
                if (_activeSearchCount != 1) return;
                if (self.evalHandler != nil && info.multiPV == 1) {
                    self.latestEvalInfo = info;
                }
                if (!self.infoHandler) return;
                if (now - _lastInfoTime[pvIdx] < 0.125 && info.depth <= _lastInfoDepth[pvIdx]) {
                    return;
                }
                _lastInfoTime[pvIdx] = now;
                _lastInfoDepth[pvIdx] = info.depth;
                ib = self.infoHandler;
            }
            if (!ib) return;
            dispatch_async(dispatch_get_main_queue(), ^{
                ib(info);
            });
        }
    }
}

@end
