#import "CKChessBridge.h"
#include "CKPosition.hpp"
#include "CKPGN.hpp"
#include <cstdlib>

@implementation CKMoveObj
@end

@implementation CKPGNMoveNode
@end

@implementation CKPGNParseResult
@end

static CKPGNMoveNode *convertPGNNode(const ck::PGNNode &node) {
    CKPGNMoveNode *obj = [[CKPGNMoveNode alloc] init];
    obj.uci = [NSString stringWithUTF8String:node.uci.c_str()];
    obj.san = [NSString stringWithUTF8String:node.san.c_str()];
    obj.fenAfter = [NSString stringWithUTF8String:node.fenAfter.c_str()];
    obj.comment = [NSString stringWithUTF8String:node.comment.c_str()];
    obj.ply = node.ply;
    NSMutableArray *kids = [NSMutableArray arrayWithCapacity:node.children.size()];
    for (const auto &ch : node.children) {
        [kids addObject:convertPGNNode(ch)];
    }
    obj.children = kids;
    return obj;
}

@interface CKChessPosition () {
    ck::Position _pos;
}
@end

@implementation CKChessPosition

- (instancetype)init {
    self = [super init];
    if (self) {
        _pos.setStartPos();
    }
    return self;
}

- (instancetype)initWithFEN:(NSString *)fen chess960:(BOOL)chess960 {
    self = [super init];
    if (self) {
        if (fen.length > 0) {
            _pos.setFEN(fen.UTF8String, chess960);
        } else {
            _pos.setStartPos();
        }
    }
    return self;
}

- (id)copyWithZone:(NSZone *)zone {
    CKChessPosition *copy = [[CKChessPosition allocWithZone:zone] init];
    copy->_pos = _pos;
    return copy;
}

- (BOOL)setFEN:(NSString *)fen chess960:(BOOL)chess960 {
    if (!fen) return NO;
    return _pos.setFEN(fen.UTF8String, chess960);
}

- (void)resetToStartPos {
    _pos.setStartPos();
}

- (NSString *)fen {
    return [NSString stringWithUTF8String:_pos.toFEN().c_str()];
}

- (BOOL)isChess960 {
    return _pos.isChess960();
}

- (NSInteger)sideToMove {
    return _pos.sideToMove() == ck::WHITE ? 0 : 1;
}

- (NSInteger)fullmoveNumber {
    return _pos.fullmoveNumber();
}

- (NSInteger)halfmoveClock {
    return _pos.halfmoveClock();
}

- (NSString *)pieceCodeAtSquare:(NSInteger)sq {
    if (sq < 0 || sq >= 64) return nil;
    ck::PieceType pt = _pos.pieceTypeAt((int)sq);
    if (pt == ck::PIECE_TYPE_NONE) return nil;
    ck::Color c = _pos.pieceColorAt((int)sq);
    static const char *typeChars = "PNBRQK";
    char buf[3] = { (c == ck::WHITE ? 'w' : 'b'), typeChars[pt], '\0' };
    return [NSString stringWithUTF8String:buf];
}

- (NSInteger)pieceColorAtSquare:(NSInteger)sq {
    if (sq < 0 || sq >= 64) return -1;
    ck::Color c = _pos.pieceColorAt((int)sq);
    if (c == ck::WHITE) return 0;
    if (c == ck::BLACK) return 1;
    return -1;
}

- (NSInteger)kingSquareForColor:(NSInteger)color {
    return _pos.kingSquare(color == 0 ? ck::WHITE : ck::BLACK);
}

- (CKMoveObj *)moveObjFromMove:(ck::Move)m {
    CKMoveObj *obj = [[CKMoveObj alloc] init];
    obj.fromSquare = m.from();
    obj.toSquare = m.to();
    obj.displayToSquare = _pos.displayToSquare(m);
    obj.uci = [NSString stringWithUTF8String:_pos.moveToUCI(m).c_str()];
    obj.san = [NSString stringWithUTF8String:ck::moveToSAN(_pos, m).c_str()];
    obj.isPromotion = (m.flag() == ck::FLAG_PROMOTION);
    if (obj.isPromotion) {
        static const char *promos = "nbrq";
        char p[2] = { promos[m.promotion() - ck::KNIGHT], '\0' };
        obj.promotionChar = [NSString stringWithUTF8String:p];
    }
    obj.isCastling = (m.flag() == ck::FLAG_CASTLING);
    obj.isEnPassant = (m.flag() == ck::FLAG_EN_PASSANT);
    obj.isCapture = obj.isEnPassant || (_pos.pieceTypeAt(m.to()) != ck::PIECE_TYPE_NONE && !obj.isCastling);
    return obj;
}

- (NSArray *)legalMoves {
    auto moves = _pos.generateLegalMoves();
    NSMutableArray *arr = [NSMutableArray arrayWithCapacity:moves.size()];
    for (ck::Move m : moves) {
        [arr addObject:[self moveObjFromMove:m]];
    }
    return arr;
}

- (NSArray *)legalMovesFromSquare:(NSInteger)fromSq {
    auto moves = _pos.generateLegalMoves();
    NSMutableArray *arr = [NSMutableArray array];
    for (ck::Move m : moves) {
        if (m.from() == (int)fromSq) {
            [arr addObject:[self moveObjFromMove:m]];
        }
    }
    return arr;
}

- (BOOL)makeUCIMove:(NSString *)uci {
    if (!uci) return NO;
    ck::Move m = _pos.moveFromUCI(uci.UTF8String);
    if (m.isNone()) return NO;
    ck::StateInfo undo;
    return _pos.makeMove(m, undo);
}

- (NSString *)sanForUCIMove:(NSString *)uci {
    if (!uci) return nil;
    ck::Move m = _pos.moveFromUCI(uci.UTF8String);
    if (m.isNone()) return nil;
    return [NSString stringWithUTF8String:ck::moveToSAN(_pos, m).c_str()];
}

- (BOOL)isInCheck { return _pos.isInCheck(); }
- (BOOL)isCheckmate { return _pos.isCheckmate(); }
- (BOOL)isStalemate { return _pos.isStalemate(); }
- (BOOL)isInsufficientMaterial { return _pos.isInsufficientMaterial(); }
- (BOOL)isFiftyMoveDraw { return _pos.isFiftyMoveDraw(); }
- (BOOL)isThreefoldRepetition { return _pos.isThreefoldRepetition(); }
- (NSInteger)materialBalance { return _pos.materialBalance(); }

- (NSDictionary *)capturedPiecesFromStart {
    static const int startCounts[5] = {8, 2, 2, 2, 1}; // P, N, B, R, Q
    static const char *codes[5] = {"P", "N", "B", "R", "Q"};
    NSMutableArray *whiteLost = [NSMutableArray array];
    NSMutableArray *blackLost = [NSMutableArray array];

    int wTotalPromo = 0, bTotalPromo = 0;
    for (int pt = ck::KNIGHT; pt <= ck::QUEEN; ++pt) {
        wTotalPromo += _pos.promotionCount(ck::WHITE, (ck::PieceType)pt);
        bTotalPromo += _pos.promotionCount(ck::BLACK, (ck::PieceType)pt);
    }

    for (int pt = ck::QUEEN; pt >= ck::PAWN; --pt) {
        int wc = __builtin_popcountll(_pos.pieces(ck::WHITE, (ck::PieceType)pt));
        int bc = __builtin_popcountll(_pos.pieces(ck::BLACK, (ck::PieceType)pt));
        int wPromoAdjust = (pt == ck::PAWN) ? -wTotalPromo : _pos.promotionCount(ck::WHITE, (ck::PieceType)pt);
        int bPromoAdjust = (pt == ck::PAWN) ? -bTotalPromo : _pos.promotionCount(ck::BLACK, (ck::PieceType)pt);
        int wMissing = std::max(0, startCounts[pt] + wPromoAdjust - wc);
        int bMissing = std::max(0, startCounts[pt] + bPromoAdjust - bc);
        for (int i = 0; i < wMissing; ++i) [whiteLost addObject:[NSString stringWithUTF8String:codes[pt]]];
        for (int i = 0; i < bMissing; ++i) [blackLost addObject:[NSString stringWithUTF8String:codes[pt]]];
    }
    return @{@"w": whiteLost, @"b": blackLost};
}

- (BOOL)isPseudoLegalPremoveFrom:(NSInteger)fromSq to:(NSInteger)toSq forColor:(NSInteger)color {
    if (fromSq < 0 || fromSq >= 64 || toSq < 0 || toSq >= 64 || fromSq == toSq) return NO;
    ck::Color c = (color == 0) ? ck::WHITE : ck::BLACK;
    if (_pos.pieceColorAt((int)fromSq) != c) return NO;
    ck::PieceType pt = _pos.pieceTypeAt((int)fromSq);
    if (pt == ck::PIECE_TYPE_NONE) return NO;

    int ff = (int)fromSq & 7, fr = (int)fromSq >> 3;
    int tf = (int)toSq & 7, tr = (int)toSq >> 3;
    int df = std::abs(tf - ff), dr = std::abs(tr - fr);

    switch (pt) {
        case ck::PAWN: {
            int dir = (c == ck::WHITE) ? 1 : -1;
            int rdiff = tr - fr;
            if (df == 0 && rdiff == dir) return YES;
            if (df == 0 && rdiff == 2 * dir && ((c == ck::WHITE && fr == 1) || (c == ck::BLACK && fr == 6))) return YES;
            if (df == 1 && rdiff == dir) return YES;
            return NO;
        }
        case ck::KNIGHT:
            return (df == 1 && dr == 2) || (df == 2 && dr == 1);
        case ck::BISHOP:
            return df == dr && df > 0;
        case ck::ROOK:
            return (df == 0 && dr > 0) || (dr == 0 && df > 0);
        case ck::QUEEN:
            return (df == dr && df > 0) || (df == 0 && dr > 0) || (dr == 0 && df > 0);
        case ck::KING:
            if (df <= 1 && dr <= 1) return YES;
            // Allow castling premove (king 2 squares horizontally or onto rook)
            if (dr == 0 && (df == 2 || (_pos.pieceColorAt((int)toSq) == c && _pos.pieceTypeAt((int)toSq) == ck::ROOK))) return YES;
            return NO;
        default:
            return NO;
    }
}

- (NSString *)resolveLegalUCIMoveFrom:(NSInteger)fromSq to:(NSInteger)toSq promotion:(NSString *)promoChar {
    auto moves = _pos.generateLegalMoves();
    for (ck::Move m : moves) {
        if (m.from() != (int)fromSq) continue;
        if (m.to() == (int)toSq || _pos.displayToSquare(m) == (int)toSq) {
            if (m.flag() == ck::FLAG_PROMOTION) {
                char want = promoChar.length > 0 ? tolower([promoChar UTF8String][0]) : 'q';
                static const char *promos = "nbrq";
                char got = promos[m.promotion() - ck::KNIGHT];
                if (got != want) continue;
            }
            return [NSString stringWithUTF8String:_pos.moveToUCI(m).c_str()];
        }
    }
    return nil;
}

+ (NSString *)squareName:(NSInteger)sq {
    if (sq < 0 || sq >= 64) return @"";
    char buf[3] = { (char)('a' + (sq & 7)), (char)('1' + (sq >> 3)), '\0' };
    return [NSString stringWithUTF8String:buf];
}

+ (NSInteger)squareFromName:(NSString *)name {
    if (name.length < 2) return -1;
    const char *s = name.UTF8String;
    int f = s[0] - 'a', r = s[1] - '1';
    if (f < 0 || f > 7 || r < 0 || r > 7) return -1;
    return (r << 3) | f;
}

+ (CKPGNParseResult *)parsePGN:(NSString *)pgnText {
    if (!pgnText) return nil;
    ck::PGNGame game;
    if (!ck::parsePGN(pgnText.UTF8String, game)) return nil;
    CKPGNParseResult *res = [[CKPGNParseResult alloc] init];
    NSMutableDictionary *hdrs = [NSMutableDictionary dictionary];
    for (const auto &kv : game.headers) {
        NSString *k = [NSString stringWithUTF8String:kv.first.c_str()];
        if (!k) k = [[NSString alloc] initWithBytes:kv.first.data() length:kv.first.size() encoding:NSISOLatin1StringEncoding];
        NSString *v = [NSString stringWithUTF8String:kv.second.c_str()];
        if (!v) v = [[NSString alloc] initWithBytes:kv.second.data() length:kv.second.size() encoding:NSISOLatin1StringEncoding];
        if (k && v) hdrs[k] = v;
    }
    res.headers = hdrs;
    res.initialFEN = [NSString stringWithUTF8String:game.initialFEN.c_str()] ?: @"";
    res.isChess960 = game.isChess960;
    res.result = [NSString stringWithUTF8String:game.result.c_str()] ?: @"*";
    res.rootNode = convertPGNNode(game.root);
    return res;
}

+ (NSArray *)sanListFromUCIMoves:(NSArray *)uciMoves initialFEN:(NSString *)fen chess960:(BOOL)chess960 {
    ck::Position pos;
    if (fen.length > 0) pos.setFEN(fen.UTF8String, chess960);
    NSMutableArray *sans = [NSMutableArray arrayWithCapacity:uciMoves.count];
    for (NSString *uci in uciMoves) {
        ck::Move m = pos.moveFromUCI(uci.UTF8String);
        if (m.isNone()) break;
        [sans addObject:[NSString stringWithUTF8String:ck::moveToSAN(pos, m).c_str()]];
        ck::StateInfo undo;
        pos.makeMove(m, undo);
    }
    return sans;
}

@end
