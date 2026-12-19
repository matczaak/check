#ifndef CK_POSITION_HPP
#define CK_POSITION_HPP

#include <cstdint>
#include <string>
#include <vector>

namespace ck {

enum Color : int {
    WHITE = 0,
    BLACK = 1,
    COLOR_NONE = 2
};

inline Color operator~(Color c) { return Color(c ^ 1); }

enum PieceType : int {
    PAWN = 0,
    KNIGHT = 1,
    BISHOP = 2,
    ROOK = 3,
    QUEEN = 4,
    KING = 5,
    PIECE_TYPE_NONE = 6
};

enum MoveFlag : uint8_t {
    FLAG_NORMAL = 0,
    FLAG_PROMOTION = 1,
    FLAG_EN_PASSANT = 2,
    FLAG_CASTLING = 3
};

// Compact 16-bit move:
// bits 0..5:   from (0..63)
// bits 6..11:  to (0..63) (for castling, 'to' is the rook square!)
// bits 12..13: promo piece type - 1 (0=N, 1=B, 2=R, 3=Q)
// bits 14..15: MoveFlag
struct Move {
    uint16_t raw = 0xFFFF;

    Move() = default;
    explicit Move(uint16_t r) : raw(r) {}
    Move(int from, int to, MoveFlag flag = FLAG_NORMAL, PieceType promo = KNIGHT) {
        uint16_t p = (flag == FLAG_PROMOTION) ? uint16_t(promo - KNIGHT) : 0;
        raw = uint16_t((from & 63) | ((to & 63) << 6) | ((p & 3) << 12) | ((uint16_t(flag) & 3) << 14));
    }

    static Move none() { return Move(0xFFFF); }

    int from() const { return raw & 63; }
    int to() const { return (raw >> 6) & 63; }
    MoveFlag flag() const { return MoveFlag((raw >> 14) & 3); }
    PieceType promotion() const { return PieceType(((raw >> 12) & 3) + KNIGHT); }
    bool isNone() const { return raw == 0xFFFF; }
    bool operator==(Move o) const { return raw == o.raw; }
    bool operator!=(Move o) const { return raw != o.raw; }
};

struct StateInfo {
    uint64_t hash = 0;
    int epSquare = -1;
    uint8_t castlingMask = 0; // bit 0: WK, 1: WQ, 2: BK, 3: BQ
    int halfmoveClock = 0;
    PieceType capturedType = PIECE_TYPE_NONE;
    Color capturedColor = COLOR_NONE;
    int capturedSq = -1;
};

class Position {
public:
    Position();
    Position(const Position &) = default;
    Position &operator=(const Position &) = default;
    Position(Position &&) = default;
    Position &operator=(Position &&) = default;

    bool setFEN(const std::string &fen, bool isChess960 = false);
    std::string toFEN() const;
    void setStartPos();

    bool isChess960() const { return chess960_; }
    Color sideToMove() const { return stm_; }
    int halfmoveClock() const { return halfmoveClock_; }
    int fullmoveNumber() const { return fullmoveNumber_; }
    int epSquare() const { return epSquare_; }
    uint64_t hash() const { return hash_; }

    PieceType pieceTypeAt(int sq) const { return boardType_[sq]; }
    Color pieceColorAt(int sq) const { return boardColor_[sq]; }
    uint64_t pieces(Color c, PieceType pt) const { return byColor_[c] & byType_[pt]; }
    uint64_t pieces(Color c) const { return byColor_[c]; }
    uint64_t pieces(PieceType pt) const { return byType_[pt]; }
    uint64_t occupied() const { return byColor_[WHITE] | byColor_[BLACK]; }
    int kingSquare(Color c) const;

    bool isAttacked(int sq, Color bySide) const;
    bool isInCheck(Color c) const;
    bool isInCheck() const { return isInCheck(stm_); }

    std::vector<Move> generateLegalMoves() const;
    bool makeMove(Move m, StateInfo &undo);
    void unmakeMove(Move m, const StateInfo &undo);

    // Converts a Move to/from UCI. For castling:
    // standard chess outputs e1g1/e1c1, chess960 outputs KxR (e1h1, etc.).
    // moveFromUCI accepts both standard and KxR castling encodings.
    std::string moveToUCI(Move m) const;
    Move moveFromUCI(const std::string &uci) const;

    // UI destination square for a move (for castling, returns g1/c1/g8/c8 even though m.to() is rookSq)
    int displayToSquare(Move m) const;

    // Game-end / draw queries
    bool isCheckmate() const;
    bool isStalemate() const;
    bool isInsufficientMaterial() const;
    bool isFiftyMoveDraw() const { return halfmoveClock_ >= 100; }
    bool isThreefoldRepetition() const;

    int promotionCount(Color c, PieceType pt) const;

    struct GameStatus {
        enum Reason { None, Checkmate, Stalemate, Insufficient, FiftyMove, Threefold };
        bool over = false;
        Reason reason = None;
        Color winner = COLOR_NONE;
    };
    GameStatus status() const;

    // Material imbalance (white minus black in centipawns/100: P=1, N=3, B=3, R=5, Q=9)
    int materialBalance() const;

    uint64_t perft(int depth);

    static void initTables();

private:
    uint64_t byColor_[2];
    uint64_t byType_[6];
    Color boardColor_[64];
    PieceType boardType_[64];

    Color stm_;
    int epSquare_;
    uint8_t castlingMask_;
    int castlingRookSq_[2][2]; // [color][0=KS, 1=QS]
    int promotions_[2][4];     // [color][KNIGHT..QUEEN - KNIGHT]
    int halfmoveClock_;
    int fullmoveNumber_;
    bool chess960_;
    uint64_t hash_;
    std::vector<uint64_t> hashHistory_;

    void clear();
    void putPiece(int sq, Color c, PieceType pt);
    void removePiece(int sq);
    uint64_t computeHash() const;
    void generatePseudoLegal(std::vector<Move> &out) const;
    bool isMoveLegal(Move m);
};

} // namespace ck

#endif // CK_POSITION_HPP
