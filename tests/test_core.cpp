#include "CKPosition.hpp"
#include "CKPGN.hpp"

#include <cassert>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

#include "bitboard.h"
#include "endgame.h"
#include "position.h"
#include "search.h"
#include "thread.h"
#include "tt.h"
#include "uci.h"

namespace PSQT { void init(); }

int main() {
    ck::Position::initTables();

    // 1. Standard startpos Perft(1..5)
    ck::Position pos;
    pos.setStartPos();
    assert(pos.perft(1) == 20ULL);
    assert(pos.perft(2) == 400ULL);
    assert(pos.perft(3) == 8902ULL);
    assert(pos.perft(4) == 197281ULL);
    uint64_t p5 = pos.perft(5);
    std::cout << "Startpos Perft(5) = " << p5 << std::endl;
    assert(p5 == 4865609ULL);

    // 2. Kiwipete Perft(1..4)
    assert(pos.setFEN("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1"));
    assert(pos.perft(1) == 48ULL);
    assert(pos.perft(2) == 2039ULL);
    assert(pos.perft(3) == 97862ULL);
    uint64_t kp4 = pos.perft(4);
    std::cout << "Kiwipete Perft(4) = " << kp4 << std::endl;
    assert(kp4 == 4085603ULL);

    // 3. Chess960 castling test (King on f1, Rooks on b1 and g1 -> Shredder FEN BGbh)
    assert(pos.setFEN("1r2k2r/8/8/8/8/8/8/1R3KR1 w BGbh - 0 1", true));
    ck::Move m960 = pos.moveFromUCI("f1g1");
    assert(!m960.isNone());
    assert(m960.flag() == ck::FLAG_CASTLING);
    assert(ck::moveToSAN(pos, m960) == "O-O");
    assert(pos.moveToUCI(m960) == "f1g1");
    ck::StateInfo undo;
    pos.makeMove(m960, undo);
    assert(pos.kingSquare(ck::WHITE) == 6); // g1
    assert(pos.pieceTypeAt(5) == ck::ROOK); // f1
    pos.unmakeMove(m960, undo);
    assert(pos.kingSquare(ck::WHITE) == 5); // f1
    assert(pos.pieceTypeAt(6) == ck::ROOK); // g1

    // 4. SAN <-> UCI roundtrip + PGN variation parsing
    std::string pgn =
        "[Event \"Test\"]\n"
        "[Result \"1-0\"]\n\n"
        "1. e4 e5 (1... c5 2. Nf3 d6) 2. Qh5 Nc6 3. Bc4 Nf6 4. Qxf7# 1-0\n";
    ck::PGNGame game;
    assert(ck::parsePGN(pgn, game));
    assert(game.headers["Event"] == "Test");
    assert(game.root.children.size() == 1);
    assert(game.root.children[0].san == "e4");
    assert(game.root.children[0].children.size() == 2); // e5 and c5 variation
    assert(game.root.children[0].children[1].san == "c5");

    // 5. Stockfish 11 in-process smoke test
    UCI::init(Options);
    PSQT::init();
    Bitboards::init();
    ::Position::init();
    Bitbases::init();
    Endgames::init();
    Threads.set(1);
    Search::clear();

    std::istringstream fakeIn("uci\nisready\nposition startpos\ngo depth 4\nquit\n");
    std::ostringstream fakeOut;
    auto *origIn = std::cin.rdbuf(fakeIn.rdbuf());
    auto *origOut = std::cout.rdbuf(fakeOut.rdbuf());
    char prog[] = "sf11";
    char *argv[] = { prog, nullptr };
    UCI::loop(1, argv);
    Threads.main()->wait_for_search_finished();
    std::cin.rdbuf(origIn);
    std::cout.rdbuf(origOut);
    Threads.set(0);

    std::string sfOut = fakeOut.str();
    assert(sfOut.find("bestmove ") != std::string::npos);
    std::cout << "Stockfish 11 in-process test PASSED!" << std::endl;
    std::cout << "ALL M1 TESTS PASSED!" << std::endl;
    return 0;
}
