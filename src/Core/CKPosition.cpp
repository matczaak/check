#include "CKPosition.hpp"

#include <algorithm>
#include <cctype>
#include <mutex>
#include <sstream>

namespace ck {

namespace {

constexpr uint64_t FILE_A = 0x0101010101010101ULL;
constexpr uint64_t FILE_B = FILE_A << 1;
constexpr uint64_t FILE_G = FILE_A << 6;
constexpr uint64_t FILE_H = FILE_A << 7;
constexpr uint64_t RANK_1 = 0x00000000000000FFULL;
constexpr uint64_t RANK_4 = RANK_1 << 24;
constexpr uint64_t RANK_5 = RANK_1 << 32;
constexpr uint64_t RANK_8 = RANK_1 << 56;

uint64_t KNIGHT_ATTACKS[64];
uint64_t KING_ATTACKS[64];
uint64_t PAWN_ATTACKS[2][64];

uint64_t ZOBRIST_PIECE[2][6][64];
uint64_t ZOBRIST_EP[8];
uint64_t ZOBRIST_CASTLE[16];
uint64_t ZOBRIST_STM;

std::once_flag gInitFlag;

inline int popLsb(uint64_t &b) {
    int sq = __builtin_ctzll(b);
    b &= b - 1;
    return sq;
}

inline int popCount(uint64_t b) {
    return __builtin_popcountll(b);
}

inline int fileOf(int sq) { return sq & 7; }
inline int rankOf(int sq) { return sq >> 3; }
inline int makeSq(int f, int r) { return (r << 3) | f; }

uint64_t splitmix64(uint64_t &state) {
    uint64_t z = (state += 0x9e3779b97f4a7c15ULL);
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
    z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
    return z ^ (z >> 31);
}

uint64_t slidingAttacks(int sq, uint64_t occ, const int dirs[][2], int numDirs) {
    uint64_t att = 0;
    int f0 = fileOf(sq);
    int r0 = rankOf(sq);
    for (int d = 0; d < numDirs; ++d) {
        int df = dirs[d][0];
        int dr = dirs[d][1];
        int f = f0 + df;
        int r = r0 + dr;
        while (f >= 0 && f < 8 && r >= 0 && r < 8) {
            int s = makeSq(f, r);
            uint64_t bit = 1ULL << s;
            att |= bit;
            if (occ & bit) break;
            f += df;
            r += dr;
        }
    }
    return att;
}

uint64_t rookAttacks(int sq, uint64_t occ) {
    static const int dirs[4][2] = {{1,0}, {-1,0}, {0,1}, {0,-1}};
    return slidingAttacks(sq, occ, dirs, 4);
}

uint64_t bishopAttacks(int sq, uint64_t occ) {
    static const int dirs[4][2] = {{1,1}, {1,-1}, {-1,1}, {-1,-1}};
    return slidingAttacks(sq, occ, dirs, 4);
}

} // namespace

void Position::initTables() {
    std::call_once(gInitFlag, []() {
        for (int sq = 0; sq < 64; ++sq) {
            uint64_t b = 1ULL << sq;
            uint64_t k = 0;
            if (b & ~FILE_A) k |= (b << 7) | (b >> 1) | (b >> 9);
            if (b & ~FILE_H) k |= (b << 9) | (b << 1) | (b >> 7);
            k |= (b << 8) | (b >> 8);
            KING_ATTACKS[sq] = k;

            uint64_t n = 0;
            if (b & ~(FILE_A | FILE_B)) n |= (b << 6) | (b >> 10);
            if (b & ~(FILE_G | FILE_H)) n |= (b << 10) | (b >> 6);
            if (b & ~FILE_A) n |= (b << 15) | (b >> 17);
            if (b & ~FILE_H) n |= (b << 17) | (b >> 15);
            KNIGHT_ATTACKS[sq] = n;

            uint64_t wp = 0;
            if (b & ~FILE_A) wp |= (b << 7);
            if (b & ~FILE_H) wp |= (b << 9);
            PAWN_ATTACKS[WHITE][sq] = wp;

            uint64_t bp = 0;
            if (b & ~FILE_A) bp |= (b >> 9);
            if (b & ~FILE_H) bp |= (b >> 7);
            PAWN_ATTACKS[BLACK][sq] = bp;
        }

        uint64_t seed = 0x20121010C89B54ULL;
        for (int c = 0; c < 2; ++c)
            for (int pt = 0; pt < 6; ++pt)
                for (int sq = 0; sq < 64; ++sq)
                    ZOBRIST_PIECE[c][pt][sq] = splitmix64(seed);
        for (int f = 0; f < 8; ++f) ZOBRIST_EP[f] = splitmix64(seed);
        for (int m = 0; m < 16; ++m) ZOBRIST_CASTLE[m] = splitmix64(seed);
        ZOBRIST_STM = splitmix64(seed);
    });
}

Position::Position() {
    initTables();
    setStartPos();
}

void Position::clear() {
    byColor_[0] = byColor_[1] = 0;
    for (int i = 0; i < 6; ++i) byType_[i] = 0;
    for (int i = 0; i < 64; ++i) {
        boardColor_[i] = COLOR_NONE;
        boardType_[i] = PIECE_TYPE_NONE;
    }
    stm_ = WHITE;
    epSquare_ = -1;
    castlingMask_ = 0;
    castlingRookSq_[0][0] = castlingRookSq_[0][1] = -1;
    castlingRookSq_[1][0] = castlingRookSq_[1][1] = -1;
    for (int c = 0; c < 2; ++c) {
        for (int p = 0; p < 4; ++p) promotions_[c][p] = 0;
    }
    halfmoveClock_ = 0;
    fullmoveNumber_ = 1;
    chess960_ = false;
    hash_ = 0;
    hashHistory_.clear();
}

void Position::putPiece(int sq, Color c, PieceType pt) {
    uint64_t bit = 1ULL << sq;
    byColor_[c] |= bit;
    byType_[pt] |= bit;
    boardColor_[sq] = c;
    boardType_[sq] = pt;
}

void Position::removePiece(int sq) {
    Color c = boardColor_[sq];
    PieceType pt = boardType_[sq];
    if (c == COLOR_NONE) return;
    uint64_t bit = ~(1ULL << sq);
    byColor_[c] &= bit;
    byType_[pt] &= bit;
    boardColor_[sq] = COLOR_NONE;
    boardType_[sq] = PIECE_TYPE_NONE;
}

int Position::kingSquare(Color c) const {
    uint64_t k = pieces(c, KING);
    return k ? __builtin_ctzll(k) : -1;
}

void Position::setStartPos() {
    setFEN("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", false);
}

bool Position::setFEN(const std::string &fen, bool isChess960) {
    clear();
    chess960_ = isChess960;

    std::istringstream iss(fen);
    std::string boardStr, stmStr, castleStr, epStr;
    if (!(iss >> boardStr >> stmStr >> castleStr >> epStr)) return false;

    int half = 0, full = 1;
    if (iss >> half) halfmoveClock_ = std::max(0, half);
    if (iss >> full) fullmoveNumber_ = std::max(1, full);

    int rank = 7, file = 0;
    for (char ch : boardStr) {
        if (ch == '/') {
            if (file != 8 || rank == 0) return false;
            --rank;
            file = 0;
        } else if (ch >= '1' && ch <= '8') {
            file += (ch - '0');
            if (file > 8) return false;
        } else {
            if (file >= 8) return false;
            Color c = std::isupper(static_cast<unsigned char>(ch)) ? WHITE : BLACK;
            char low = static_cast<char>(std::tolower(static_cast<unsigned char>(ch)));
            PieceType pt = PIECE_TYPE_NONE;
            switch (low) {
                case 'p': pt = PAWN; break;
                case 'n': pt = KNIGHT; break;
                case 'b': pt = BISHOP; break;
                case 'r': pt = ROOK; break;
                case 'q': pt = QUEEN; break;
                case 'k': pt = KING; break;
                default: return false;
            }
            putPiece(makeSq(file, rank), c, pt);
            ++file;
        }
    }
    if (rank != 0 || file != 8) return false;

    if (stmStr == "w") stm_ = WHITE;
    else if (stmStr == "b") stm_ = BLACK;
    else return false;

    if (castleStr != "-") {
        int wkSq = kingSquare(WHITE);
        int bkSq = kingSquare(BLACK);
        for (char ch : castleStr) {
            if (ch == 'K' && wkSq >= 0) {
                // Find kingside rook on rank 1
                for (int f = 7; f > fileOf(wkSq); --f) {
                    int s = makeSq(f, 0);
                    if (boardColor_[s] == WHITE && boardType_[s] == ROOK) {
                        castlingMask_ |= 1;
                        castlingRookSq_[WHITE][0] = s;
                        break;
                    }
                }
            } else if (ch == 'Q' && wkSq >= 0) {
                for (int f = 0; f < fileOf(wkSq); ++f) {
                    int s = makeSq(f, 0);
                    if (boardColor_[s] == WHITE && boardType_[s] == ROOK) {
                        castlingMask_ |= 2;
                        castlingRookSq_[WHITE][1] = s;
                        break;
                    }
                }
            } else if (ch == 'k' && bkSq >= 0) {
                for (int f = 7; f > fileOf(bkSq); --f) {
                    int s = makeSq(f, 7);
                    if (boardColor_[s] == BLACK && boardType_[s] == ROOK) {
                        castlingMask_ |= 4;
                        castlingRookSq_[BLACK][0] = s;
                        break;
                    }
                }
            } else if (ch == 'q' && bkSq >= 0) {
                for (int f = 0; f < fileOf(bkSq); ++f) {
                    int s = makeSq(f, 7);
                    if (boardColor_[s] == BLACK && boardType_[s] == ROOK) {
                        castlingMask_ |= 8;
                        castlingRookSq_[BLACK][1] = s;
                        break;
                    }
                }
            } else if (ch >= 'A' && ch <= 'H' && wkSq >= 0) {
                chess960_ = true;
                int rf = ch - 'A';
                int s = makeSq(rf, 0);
                if (boardColor_[s] == WHITE && boardType_[s] == ROOK) {
                    if (rf > fileOf(wkSq)) {
                        castlingMask_ |= 1;
                        castlingRookSq_[WHITE][0] = s;
                    } else {
                        castlingMask_ |= 2;
                        castlingRookSq_[WHITE][1] = s;
                    }
                }
            } else if (ch >= 'a' && ch <= 'h' && bkSq >= 0) {
                chess960_ = true;
                int rf = ch - 'a';
                int s = makeSq(rf, 7);
                if (boardColor_[s] == BLACK && boardType_[s] == ROOK) {
                    if (rf > fileOf(bkSq)) {
                        castlingMask_ |= 4;
                        castlingRookSq_[BLACK][0] = s;
                    } else {
                        castlingMask_ |= 8;
                        castlingRookSq_[BLACK][1] = s;
                    }
                }
            }
        }
    }

    if (epStr != "-" && epStr.size() == 2) {
        int ef = epStr[0] - 'a';
        int er = epStr[1] - '1';
        if (ef >= 0 && ef < 8 && er >= 0 && er < 8) {
            epSquare_ = makeSq(ef, er);
        }
    }

    hash_ = computeHash();
    hashHistory_.push_back(hash_);
    return true;
}

std::string Position::toFEN() const {
    static const char PCHARS[] = "pnbrqk";
    std::string fen;
    for (int r = 7; r >= 0; --r) {
        int empty = 0;
        for (int f = 0; f < 8; ++f) {
            int sq = makeSq(f, r);
            if (boardType_[sq] == PIECE_TYPE_NONE) {
                ++empty;
            } else {
                if (empty > 0) {
                    fen.push_back(char('0' + empty));
                    empty = 0;
                }
                char ch = PCHARS[boardType_[sq]];
                if (boardColor_[sq] == WHITE) ch = static_cast<char>(std::toupper(static_cast<unsigned char>(ch)));
                fen.push_back(ch);
            }
        }
        if (empty > 0) fen.push_back(char('0' + empty));
        if (r > 0) fen.push_back('/');
    }

    fen += (stm_ == WHITE) ? " w " : " b ";

    if (castlingMask_ == 0) {
        fen += "-";
    } else if (!chess960_) {
        if (castlingMask_ & 1) fen += 'K';
        if (castlingMask_ & 2) fen += 'Q';
        if (castlingMask_ & 4) fen += 'k';
        if (castlingMask_ & 8) fen += 'q';
    } else {
        std::vector<char> rights;
        if (castlingMask_ & 1) rights.push_back(char('A' + fileOf(castlingRookSq_[WHITE][0])));
        if (castlingMask_ & 2) rights.push_back(char('A' + fileOf(castlingRookSq_[WHITE][1])));
        if (castlingMask_ & 4) rights.push_back(char('a' + fileOf(castlingRookSq_[BLACK][0])));
        if (castlingMask_ & 8) rights.push_back(char('a' + fileOf(castlingRookSq_[BLACK][1])));
        std::sort(rights.begin(), rights.end());
        for (char c : rights) fen += c;
    }

    fen += ' ';
    if (epSquare_ >= 0) {
        fen += char('a' + fileOf(epSquare_));
        fen += char('1' + rankOf(epSquare_));
    } else {
        fen += '-';
    }

    fen += ' ' + std::to_string(halfmoveClock_) + ' ' + std::to_string(fullmoveNumber_);
    return fen;
}

uint64_t Position::computeHash() const {
    uint64_t h = 0;
    for (int sq = 0; sq < 64; ++sq) {
        if (boardType_[sq] != PIECE_TYPE_NONE) {
            h ^= ZOBRIST_PIECE[boardColor_[sq]][boardType_[sq]][sq];
        }
    }
    if (stm_ == BLACK) h ^= ZOBRIST_STM;
    h ^= ZOBRIST_CASTLE[castlingMask_ & 15];
    if (epSquare_ >= 0) h ^= ZOBRIST_EP[fileOf(epSquare_)];
    return h;
}

bool Position::isAttacked(int sq, Color bySide) const {
    if (PAWN_ATTACKS[~bySide][sq] & pieces(bySide, PAWN)) return true;
    if (KNIGHT_ATTACKS[sq] & pieces(bySide, KNIGHT)) return true;
    if (KING_ATTACKS[sq] & pieces(bySide, KING)) return true;

    uint64_t occ = occupied();
    uint64_t rq = pieces(bySide, ROOK) | pieces(bySide, QUEEN);
    if (rq && (rookAttacks(sq, occ) & rq)) return true;
    uint64_t bq = pieces(bySide, BISHOP) | pieces(bySide, QUEEN);
    if (bq && (bishopAttacks(sq, occ) & bq)) return true;

    return false;
}

bool Position::isInCheck(Color c) const {
    int ksq = kingSquare(c);
    if (ksq < 0) return false;
    return isAttacked(ksq, ~c);
}

void Position::generatePseudoLegal(std::vector<Move> &out) const {
    const Color us = stm_;
    const Color them = ~us;
    const uint64_t ourPieces = pieces(us);
    const uint64_t theirPieces = pieces(them);
    const uint64_t occ = ourPieces | theirPieces;
    const uint64_t empty = ~occ;

    // Pawns
    uint64_t pawns = pieces(us, PAWN);
    int pushDir = (us == WHITE) ? 8 : -8;
    uint64_t promoRank = (us == WHITE) ? RANK_8 : RANK_1;
    uint64_t doublePushRank = (us == WHITE) ? RANK_4 : RANK_5;

    uint64_t singlePush = (us == WHITE) ? ((pawns << 8) & empty) : ((pawns >> 8) & empty);
    uint64_t doublePush = (us == WHITE) ? (((singlePush << 8) & empty) & doublePushRank)
                                        : (((singlePush >> 8) & empty) & doublePushRank);

    uint64_t b = singlePush & ~promoRank;
    while (b) {
        int to = popLsb(b);
        out.emplace_back(to - pushDir, to);
    }
    b = singlePush & promoRank;
    while (b) {
        int to = popLsb(b);
        int from = to - pushDir;
        out.emplace_back(from, to, FLAG_PROMOTION, QUEEN);
        out.emplace_back(from, to, FLAG_PROMOTION, ROOK);
        out.emplace_back(from, to, FLAG_PROMOTION, BISHOP);
        out.emplace_back(from, to, FLAG_PROMOTION, KNIGHT);
    }
    b = doublePush;
    while (b) {
        int to = popLsb(b);
        out.emplace_back(to - 2 * pushDir, to);
    }

    // Pawn captures
    uint64_t pCopy = pawns;
    while (pCopy) {
        int from = popLsb(pCopy);
        uint64_t att = PAWN_ATTACKS[us][from] & theirPieces;
        while (att) {
            int to = popLsb(att);
            if ((1ULL << to) & promoRank) {
                out.emplace_back(from, to, FLAG_PROMOTION, QUEEN);
                out.emplace_back(from, to, FLAG_PROMOTION, ROOK);
                out.emplace_back(from, to, FLAG_PROMOTION, BISHOP);
                out.emplace_back(from, to, FLAG_PROMOTION, KNIGHT);
            } else {
                out.emplace_back(from, to);
            }
        }
        if (epSquare_ >= 0 && (PAWN_ATTACKS[us][from] & (1ULL << epSquare_))) {
            out.emplace_back(from, epSquare_, FLAG_EN_PASSANT);
        }
    }

    // Knights
    uint64_t knights = pieces(us, KNIGHT);
    while (knights) {
        int from = popLsb(knights);
        uint64_t att = KNIGHT_ATTACKS[from] & ~ourPieces;
        while (att) out.emplace_back(from, popLsb(att));
    }

    // Bishops & Queens (diagonal)
    uint64_t bq = pieces(us, BISHOP) | pieces(us, QUEEN);
    while (bq) {
        int from = popLsb(bq);
        uint64_t att = bishopAttacks(from, occ) & ~ourPieces;
        while (att) out.emplace_back(from, popLsb(att));
    }

    // Rooks & Queens (orthogonal)
    uint64_t rq = pieces(us, ROOK) | pieces(us, QUEEN);
    while (rq) {
        int from = popLsb(rq);
        uint64_t att = rookAttacks(from, occ) & ~ourPieces;
        while (att) out.emplace_back(from, popLsb(att));
    }

    // King
    int ksq = kingSquare(us);
    if (ksq >= 0) {
        uint64_t att = KING_ATTACKS[ksq] & ~ourPieces;
        while (att) out.emplace_back(ksq, popLsb(att));

        // Castling
        int rank = (us == WHITE) ? 0 : 7;
        for (int side = 0; side < 2; ++side) {
            uint8_t bit = uint8_t(1 << ((us == WHITE ? 0 : 2) + side));
            if (!(castlingMask_ & bit)) continue;
            int rsq = castlingRookSq_[us][side];
            if (rsq < 0) continue;

            int kDest = makeSq(side == 0 ? 6 : 2, rank);
            int rDest = makeSq(side == 0 ? 5 : 3, rank);

            // Check path emptiness (all squares in [min(ksq,kDest)..max(ksq,kDest)]
            // and [min(rsq,rDest)..max(rsq,rDest)] except ksq and rsq must be empty)
            bool blocked = false;
            int minF = std::min({fileOf(ksq), fileOf(kDest), fileOf(rsq), fileOf(rDest)});
            int maxF = std::max({fileOf(ksq), fileOf(kDest), fileOf(rsq), fileOf(rDest)});
            for (int f = minF; f <= maxF; ++f) {
                int s = makeSq(f, rank);
                if (s == ksq || s == rsq) continue;
                if (boardType_[s] != PIECE_TYPE_NONE) {
                    blocked = true;
                    break;
                }
            }
            if (blocked) continue;

            // Check king path is not attacked
            int kStep = (kDest > ksq) ? 1 : -1;
            bool attacked = false;
            for (int f = fileOf(ksq); ; f += kStep) {
                if (isAttacked(makeSq(f, rank), them)) {
                    attacked = true;
                    break;
                }
                if (f == fileOf(kDest)) break;
            }
            if (!attacked) {
                out.emplace_back(ksq, rsq, FLAG_CASTLING);
            }
        }
    }
}

bool Position::makeMove(Move m, StateInfo &undo) {
    undo.hash = hash_;
    undo.epSquare = epSquare_;
    undo.castlingMask = castlingMask_;
    undo.halfmoveClock = halfmoveClock_;
    undo.capturedType = PIECE_TYPE_NONE;
    undo.capturedColor = COLOR_NONE;
    undo.capturedSq = -1;

    const Color us = stm_;
    const Color them = ~us;
    const int from = m.from();
    const int to = m.to();
    const MoveFlag flag = m.flag();
    const PieceType movedType = boardType_[from];

    if (movedType == PIECE_TYPE_NONE || boardColor_[from] != us) return false;

    ++halfmoveClock_;
    epSquare_ = -1;

    if (flag == FLAG_CASTLING) {
        int rank = (us == WHITE) ? 0 : 7;
        bool kingSide = (fileOf(to) > fileOf(from));
        int kDest = makeSq(kingSide ? 6 : 2, rank);
        int rDest = makeSq(kingSide ? 5 : 3, rank);

        removePiece(from);
        removePiece(to);
        putPiece(kDest, us, KING);
        putPiece(rDest, us, ROOK);
    } else if (flag == FLAG_EN_PASSANT) {
        int capSq = makeSq(fileOf(to), rankOf(from));
        undo.capturedType = boardType_[capSq];
        undo.capturedColor = boardColor_[capSq];
        undo.capturedSq = capSq;
        removePiece(capSq);
        removePiece(from);
        putPiece(to, us, PAWN);
        halfmoveClock_ = 0;
    } else {
        if (boardType_[to] != PIECE_TYPE_NONE) {
            undo.capturedType = boardType_[to];
            undo.capturedColor = boardColor_[to];
            undo.capturedSq = to;
            removePiece(to);
            halfmoveClock_ = 0;
        }
        removePiece(from);
        PieceType placeType = (flag == FLAG_PROMOTION) ? m.promotion() : movedType;
        putPiece(to, us, placeType);
        if (flag == FLAG_PROMOTION && placeType >= KNIGHT && placeType <= QUEEN) {
            ++promotions_[us][placeType - KNIGHT];
        }

        if (movedType == PAWN) {
            halfmoveClock_ = 0;
            if (std::abs(rankOf(to) - rankOf(from)) == 2) {
                int ep = (from + to) / 2;
                // Set epSquare if an enemy pawn can actually capture or unconditionally per FEN
                epSquare_ = ep;
            }
        }
    }

    // Update castling rights if king or rook moved or rook captured
    if (movedType == KING) {
        castlingMask_ &= (us == WHITE) ? ~0x03 : ~0x0C;
    } else if (movedType == ROOK) {
        if (from == castlingRookSq_[us][0]) castlingMask_ &= (us == WHITE) ? ~1 : ~4;
        if (from == castlingRookSq_[us][1]) castlingMask_ &= (us == WHITE) ? ~2 : ~8;
    }
    if (undo.capturedType == ROOK) {
        if (undo.capturedSq == castlingRookSq_[them][0]) castlingMask_ &= (them == WHITE) ? ~1 : ~4;
        if (undo.capturedSq == castlingRookSq_[them][1]) castlingMask_ &= (them == WHITE) ? ~2 : ~8;
    }

    stm_ = them;
    if (us == BLACK) ++fullmoveNumber_;

    hash_ = computeHash();
    hashHistory_.push_back(hash_);
    return true;
}

void Position::unmakeMove(Move m, const StateInfo &undo) {
    stm_ = ~stm_;
    if (stm_ == BLACK) --fullmoveNumber_;

    const Color us = stm_;
    const int from = m.from();
    const int to = m.to();
    const MoveFlag flag = m.flag();

    if (flag == FLAG_CASTLING) {
        int rank = (us == WHITE) ? 0 : 7;
        bool kingSide = (fileOf(to) > fileOf(from));
        int kDest = makeSq(kingSide ? 6 : 2, rank);
        int rDest = makeSq(kingSide ? 5 : 3, rank);

        removePiece(kDest);
        removePiece(rDest);
        putPiece(from, us, KING);
        putPiece(to, us, ROOK);
    } else if (flag == FLAG_EN_PASSANT) {
        removePiece(to);
        putPiece(from, us, PAWN);
        putPiece(undo.capturedSq, undo.capturedColor, undo.capturedType);
    } else {
        PieceType placedType = boardType_[to];
        removePiece(to);
        if (flag == FLAG_PROMOTION && placedType >= KNIGHT && placedType <= QUEEN) {
            --promotions_[us][placedType - KNIGHT];
        }
        PieceType origType = (flag == FLAG_PROMOTION) ? PAWN : placedType;
        putPiece(from, us, origType);
        if (undo.capturedType != PIECE_TYPE_NONE) {
            putPiece(undo.capturedSq, undo.capturedColor, undo.capturedType);
        }
    }

    hash_ = undo.hash;
    epSquare_ = undo.epSquare;
    castlingMask_ = undo.castlingMask;
    halfmoveClock_ = undo.halfmoveClock;
    if (!hashHistory_.empty()) hashHistory_.pop_back();
}

bool Position::isMoveLegal(Move m) {
    StateInfo undo;
    Color us = stm_;
    if (!makeMove(m, undo)) return false;
    bool legal = !isInCheck(us);
    unmakeMove(m, undo);
    return legal;
}

std::vector<Move> Position::generateLegalMoves() const {
    std::vector<Move> pseudo;
    pseudo.reserve(64);
    generatePseudoLegal(pseudo);

    std::vector<Move> legal;
    legal.reserve(pseudo.size());
    Position copy = *this;
    for (Move m : pseudo) {
        if (copy.isMoveLegal(m)) {
            legal.push_back(m);
        }
    }
    return legal;
}

int Position::displayToSquare(Move m) const {
    if (m.flag() == FLAG_CASTLING) {
        int rank = rankOf(m.from());
        bool kingSide = (fileOf(m.to()) > fileOf(m.from()));
        return makeSq(kingSide ? 6 : 2, rank);
    }
    return m.to();
}

std::string Position::moveToUCI(Move m) const {
    if (m.isNone()) return "";
    int toSq = (!chess960_ && m.flag() == FLAG_CASTLING) ? displayToSquare(m) : m.to();
    std::string uci;
    uci += char('a' + fileOf(m.from()));
    uci += char('1' + rankOf(m.from()));
    uci += char('a' + fileOf(toSq));
    uci += char('1' + rankOf(toSq));
    if (m.flag() == FLAG_PROMOTION) {
        static const char PROMOS[] = "nbrq";
        uci += PROMOS[m.promotion() - KNIGHT];
    }
    return uci;
}

Move Position::moveFromUCI(const std::string &uci) const {
    if (uci.size() < 4) return Move::none();
    int ff = uci[0] - 'a', fr = uci[1] - '1';
    int tf = uci[2] - 'a', tr = uci[3] - '1';
    if (ff < 0 || ff > 7 || fr < 0 || fr > 7 || tf < 0 || tf > 7 || tr < 0 || tr > 7) {
        return Move::none();
    }
    int from = makeSq(ff, fr);
    int to = makeSq(tf, tr);
    PieceType promo = PIECE_TYPE_NONE;
    if (uci.size() >= 5) {
        switch (std::tolower(static_cast<unsigned char>(uci[4]))) {
            case 'n': promo = KNIGHT; break;
            case 'b': promo = BISHOP; break;
            case 'r': promo = ROOK; break;
            case 'q': promo = QUEEN; break;
            default: return Move::none();
        }
    }

    auto legal = generateLegalMoves();
    for (Move m : legal) {
        if (m.from() != from) continue;
        if (m.flag() == FLAG_PROMOTION) {
            if (m.to() == to && m.promotion() == promo) return m;
        } else if (m.flag() == FLAG_CASTLING) {
            if (promo == PIECE_TYPE_NONE && (m.to() == to || displayToSquare(m) == to)) return m;
        } else {
            if (m.to() == to && promo == PIECE_TYPE_NONE) return m;
        }
    }
    return Move::none();
}

bool Position::isCheckmate() const {
    return isInCheck(stm_) && generateLegalMoves().empty();
}

bool Position::isStalemate() const {
    return !isInCheck(stm_) && generateLegalMoves().empty();
}

bool Position::isInsufficientMaterial() const {
    if (pieces(PAWN) || pieces(ROOK) || pieces(QUEEN)) return false;
    int wn = popCount(pieces(WHITE, KNIGHT));
    int wb = popCount(pieces(WHITE, BISHOP));
    int bn = popCount(pieces(BLACK, KNIGHT));
    int bb = popCount(pieces(BLACK, BISHOP));

    int totalMinors = wn + wb + bn + bb;
    if (totalMinors <= 1) return true; // K vs K, K+N vs K, K+B vs K
    if (wn == 0 && bn == 0 && wb == 1 && bb == 1) {
        // K+B vs K+B on same color squares
        int wSq = __builtin_ctzll(pieces(WHITE, BISHOP));
        int bSq = __builtin_ctzll(pieces(BLACK, BISHOP));
        bool wLight = ((fileOf(wSq) + rankOf(wSq)) & 1) != 0;
        bool bLight = ((fileOf(bSq) + rankOf(bSq)) & 1) != 0;
        if (wLight == bLight) return true;
    }
    return false;
}

bool Position::isThreefoldRepetition() const {
    int count = 0;
    for (uint64_t h : hashHistory_) {
        if (h == hash_) {
            ++count;
            if (count >= 3) return true;
        }
    }
    return false;
}

int Position::promotionCount(Color c, PieceType pt) const {
    if (c > BLACK || pt < KNIGHT || pt > QUEEN) return 0;
    return promotions_[c][pt - KNIGHT];
}

Position::GameStatus Position::status() const {
    GameStatus s;
    if (isCheckmate()) {
        s.over = true;
        s.reason = GameStatus::Checkmate;
        s.winner = ~stm_;
    } else if (isStalemate()) {
        s.over = true;
        s.reason = GameStatus::Stalemate;
    } else if (isInsufficientMaterial()) {
        s.over = true;
        s.reason = GameStatus::Insufficient;
    } else if (isFiftyMoveDraw()) {
        s.over = true;
        s.reason = GameStatus::FiftyMove;
    } else if (isThreefoldRepetition()) {
        s.over = true;
        s.reason = GameStatus::Threefold;
    }
    return s;
}

int Position::materialBalance() const {
    static const int VALS[6] = {1, 3, 3, 5, 9, 0};
    int score = 0;
    for (int pt = PAWN; pt < KING; ++pt) {
        score += VALS[pt] * (popCount(pieces(WHITE, PieceType(pt))) - popCount(pieces(BLACK, PieceType(pt))));
    }
    return score;
}

uint64_t Position::perft(int depth) {
    if (depth == 0) return 1ULL;
    auto moves = generateLegalMoves();
    if (depth == 1) return moves.size();

    uint64_t nodes = 0;
    StateInfo undo;
    for (Move m : moves) {
        makeMove(m, undo);
        nodes += perft(depth - 1);
        unmakeMove(m, undo);
    }
    return nodes;
}

} // namespace ck
