#ifndef CK_PGN_HPP
#define CK_PGN_HPP

#include "CKPosition.hpp"
#include <map>
#include <string>
#include <vector>

namespace ck {

struct PGNNode {
    Move move;
    std::string san;
    std::string uci;
    std::string fenAfter;
    std::string comment;
    std::vector<int> nags;
    int ply = 0; // 1-based ply from root
    std::vector<PGNNode> children; // children[0] = mainline continuation, children[1..] = variations
};

struct PGNGame {
    std::map<std::string, std::string> headers;
    std::string initialFEN;
    bool isChess960 = false;
    std::string result = "*";
    PGNNode root; // root.children[0] is first move
};

// Bidirectional SAN <-> Move
std::string moveToSAN(const Position &pos, Move m);
Move moveFromSAN(const Position &pos, const std::string &san);

// Parse / Serialize PGN
bool parsePGN(const std::string &pgnText, PGNGame &outGame);
std::string serializePGN(const PGNGame &game);

// Helper to build a PGNGame from space-separated UCI moves (like Lichess gameStream)
PGNGame buildPGNFromUCIMoves(const std::string &initialFEN,
                             bool isChess960,
                             const std::vector<std::string> &uciMoves);

} // namespace ck

#endif // CK_PGN_HPP
