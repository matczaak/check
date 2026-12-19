#include "CKPGN.hpp"

#include <cctype>
#include <sstream>

namespace ck {

namespace {

inline int fileOf(int sq) { return sq & 7; }
inline int rankOf(int sq) { return sq >> 3; }

char pieceCharUpper(PieceType pt) {
    switch (pt) {
        case KNIGHT: return 'N';
        case BISHOP: return 'B';
        case ROOK: return 'R';
        case QUEEN: return 'Q';
        case KING: return 'K';
        default: return '\0';
    }
}

std::string sqName(int sq) {
    std::string s;
    s += char('a' + fileOf(sq));
    s += char('1' + rankOf(sq));
    return s;
}

} // namespace

std::string moveToSAN(const Position &pos, Move m) {
    if (m.isNone()) return "";

    std::string san;
    if (m.flag() == FLAG_CASTLING) {
        bool kingSide = (fileOf(m.to()) > fileOf(m.from()));
        san = kingSide ? "O-O" : "O-O-O";
    } else {
        PieceType pt = pos.pieceTypeAt(m.from());
        bool isCapture = (m.flag() == FLAG_EN_PASSANT) || (pos.pieceTypeAt(m.to()) != PIECE_TYPE_NONE);

        if (pt == PAWN) {
            if (isCapture) {
                san += char('a' + fileOf(m.from()));
                san += 'x';
            }
            san += sqName(m.to());
            if (m.flag() == FLAG_PROMOTION) {
                san += '=';
                san += pieceCharUpper(m.promotion());
            }
        } else {
            san += pieceCharUpper(pt);
            // Disambiguation
            auto legal = pos.generateLegalMoves();
            bool sameFile = false, sameRank = false, conflict = false;
            for (Move other : legal) {
                if (other == m) continue;
                if (other.to() == m.to() && pos.pieceTypeAt(other.from()) == pt) {
                    conflict = true;
                    if (fileOf(other.from()) == fileOf(m.from())) sameFile = true;
                    if (rankOf(other.from()) == rankOf(m.from())) sameRank = true;
                }
            }
            if (conflict) {
                if (!sameFile) {
                    san += char('a' + fileOf(m.from()));
                } else if (!sameRank) {
                    san += char('1' + rankOf(m.from()));
                } else {
                    san += sqName(m.from());
                }
            }
            if (isCapture) san += 'x';
            san += sqName(m.to());
        }
    }

    Position next = pos;
    StateInfo undo;
    next.makeMove(m, undo);
    if (next.isInCheck()) {
        san += next.generateLegalMoves().empty() ? '#' : '+';
    }
    return san;
}

Move moveFromSAN(const Position &pos, const std::string &rawSan) {
    std::string s = rawSan;
    // Strip check/mate/annotations
    while (!s.empty() && (s.back() == '+' || s.back() == '#' || s.back() == '!' || s.back() == '?')) {
        s.pop_back();
    }
    if (s.empty()) return Move::none();

    auto legal = pos.generateLegalMoves();

    // Castling
    if (s == "O-O" || s == "0-0") {
        for (Move m : legal) {
            if (m.flag() == FLAG_CASTLING && fileOf(m.to()) > fileOf(m.from())) return m;
        }
        return Move::none();
    }
    if (s == "O-O-O" || s == "0-0-0") {
        for (Move m : legal) {
            if (m.flag() == FLAG_CASTLING && fileOf(m.to()) < fileOf(m.from())) return m;
        }
        return Move::none();
    }

    PieceType promo = PIECE_TYPE_NONE;
    size_t eqPos = s.find('=');
    if (eqPos != std::string::npos && eqPos + 1 < s.size()) {
        switch (std::toupper(static_cast<unsigned char>(s[eqPos + 1]))) {
            case 'N': promo = KNIGHT; break;
            case 'B': promo = BISHOP; break;
            case 'R': promo = ROOK; break;
            case 'Q': promo = QUEEN; break;
            default: return Move::none();
        }
        s = s.substr(0, eqPos);
    } else if (s.size() >= 3 && s[s.size() - 2] >= '1' && s[s.size() - 2] <= '8') {
        switch (std::toupper(static_cast<unsigned char>(s.back()))) {
            case 'N': promo = KNIGHT; s.pop_back(); break;
            case 'B': promo = BISHOP; s.pop_back(); break;
            case 'R': promo = ROOK; s.pop_back(); break;
            case 'Q': promo = QUEEN; s.pop_back(); break;
            default: break;
        }
    }

    PieceType pt = PAWN;
    size_t idx = 0;
    if (std::isupper(static_cast<unsigned char>(s[0])) && s[0] != 'O') {
        switch (s[0]) {
            case 'N': pt = KNIGHT; break;
            case 'B': pt = BISHOP; break;
            case 'R': pt = ROOK; break;
            case 'Q': pt = QUEEN; break;
            case 'K': pt = KING; break;
            default: return Move();
        }
        idx = 1;
    }

    // Remove 'x'
    std::string body;
    for (size_t i = idx; i < s.size(); ++i) {
        if (s[i] != 'x') body += s[i];
    }
    if (body.size() < 2) return Move();

    int toFile = body[body.size() - 2] - 'a';
    int toRank = body[body.size() - 1] - '1';
    if (toFile < 0 || toFile > 7 || toRank < 0 || toRank > 7) return Move();
    int toSq = (toRank << 3) | toFile;

    int disambigFile = -1, disambigRank = -1;
    for (size_t i = 0; i + 2 < body.size(); ++i) {
        char c = body[i];
        if (c >= 'a' && c <= 'h') disambigFile = c - 'a';
        else if (c >= '1' && c <= '8') disambigRank = c - '1';
    }

    for (Move m : legal) {
        if (pos.pieceTypeAt(m.from()) != pt) continue;
        if (m.flag() == FLAG_CASTLING) continue;
        if (m.to() != toSq) continue;
        if (promo != PIECE_TYPE_NONE) {
            if (m.flag() != FLAG_PROMOTION || m.promotion() != promo) continue;
        } else {
            if (m.flag() == FLAG_PROMOTION) continue;
        }
        if (disambigFile >= 0 && fileOf(m.from()) != disambigFile) continue;
        if (disambigRank >= 0 && rankOf(m.from()) != disambigRank) continue;
        return m;
    }

    return Move();
}

namespace {

enum TokType { TOK_EOF, TOK_LPAREN, TOK_RPAREN, TOK_WORD, TOK_COMMENT, TOK_NAG, TOK_RESULT };

struct Token {
    TokType type;
    std::string text;
};

std::vector<Token> tokenizePGNBody(const std::string &src, size_t startPos) {
    std::vector<Token> toks;
    size_t i = startPos, n = src.size();
    while (i < n) {
        char c = src[i];
        if (std::isspace(static_cast<unsigned char>(c))) {
            ++i;
            continue;
        }
        if (c == ';') {
            while (i < n && src[i] != '\n') ++i;
            continue;
        }
        if (c == '{') {
            ++i;
            std::string comment;
            while (i < n && src[i] != '}') comment += src[i++];
            if (i < n) ++i;
            toks.push_back({TOK_COMMENT, comment});
            continue;
        }
        if (c == '(') {
            toks.push_back({TOK_LPAREN, "("});
            ++i;
            continue;
        }
        if (c == ')') {
            toks.push_back({TOK_RPAREN, ")"});
            ++i;
            continue;
        }
        if (c == '$') {
            ++i;
            std::string num;
            while (i < n && std::isdigit(static_cast<unsigned char>(src[i]))) num += src[i++];
            toks.push_back({TOK_NAG, num});
            continue;
        }
        std::string w;
        while (i < n && !std::isspace(static_cast<unsigned char>(src[i])) &&
               src[i] != '(' && src[i] != ')' && src[i] != '{' && src[i] != '}') {
            w += src[i++];
        }
        if (w == "1-0" || w == "0-1" || w == "1/2-1/2" || w == "*") {
            toks.push_back({TOK_RESULT, w});
        } else {
            toks.push_back({TOK_WORD, w});
        }
    }
    toks.push_back({TOK_EOF, ""});
    return toks;
}

void parseVariations(const std::vector<Token> &toks,
                     size_t &idx,
                     Position pos,
                     PGNNode &parent,
                     int ply,
                     std::string &outResult,
                     bool isVariation) {
    PGNNode *cur = &parent;
    Position prevPos = pos;
    PGNNode *prevParent = &parent;
    bool curIsChildOfPrevParent = false;
    size_t curChildIndex = 0;

    while (idx < toks.size()) {
        const Token &t = toks[idx];
        if (t.type == TOK_EOF) break;
        if (t.type == TOK_RPAREN) {
            ++idx;
            break;
        }
        if (t.type == TOK_RESULT) {
            if (!isVariation) outResult = t.text;
            ++idx;
            continue;
        }
        if (t.type == TOK_COMMENT) {
            if (!cur->comment.empty()) cur->comment += " ";
            cur->comment += t.text;
            ++idx;
            continue;
        }
        if (t.type == TOK_NAG) {
            if (!t.text.empty()) {
                int nag = 0;
                bool valid = true;
                for (char c : t.text) {
                    if (c < '0' || c > '9') { valid = false; break; }
                    if (nag <= 1000) nag = nag * 10 + (c - '0');
                }
                if (valid) cur->nags.push_back(nag);
            }
            ++idx;
            continue;
        }
        if (t.type == TOK_LPAREN) {
            ++idx;
            // Variation branches from prevParent at prevPos; pushing onto
            // prevParent->children may reallocate its vector, so restore cur by index.
            parseVariations(toks, idx, prevPos, *prevParent, ply - 1, outResult, true);
            if (curIsChildOfPrevParent && curChildIndex < prevParent->children.size()) {
                cur = &prevParent->children[curChildIndex];
            }
            continue;
        }
        if (t.type == TOK_WORD) {
            std::string w = t.text;
            ++idx;
            // Strip move number prefix like "12." or "12..."
            size_t dot = w.rfind('.');
            if (dot != std::string::npos) {
                w = w.substr(dot + 1);
                if (w.empty()) continue;
            }
            Move m = moveFromSAN(pos, w);
            if (m.isNone()) continue;

            PGNNode node;
            node.move = m;
            node.san = moveToSAN(pos, m);
            node.uci = pos.moveToUCI(m);
            node.ply = ply + 1;

            prevPos = pos;
            prevParent = cur;

            StateInfo undo;
            pos.makeMove(m, undo);
            node.fenAfter = pos.toFEN();
            ++ply;

            cur->children.push_back(std::move(node));
            curChildIndex = prevParent->children.size() - 1;
            curIsChildOfPrevParent = true;
            cur = &prevParent->children[curChildIndex];
        }
    }
}

void serializeNode(const PGNNode &parent, bool needMoveNum, std::ostringstream &oss) {
    if (parent.children.empty()) return;
    const PGNNode &main = parent.children[0];
    bool isWhite = (main.ply % 2 == 1);
    int moveNum = (main.ply + 1) / 2;

    if (isWhite) {
        oss << moveNum << ". " << main.san << " ";
    } else if (needMoveNum) {
        oss << moveNum << "... " << main.san << " ";
    } else {
        oss << main.san << " ";
    }

    for (int nag : main.nags) oss << "$" << nag << " ";
    if (!main.comment.empty()) oss << "{" << main.comment << "} ";

    bool nextNeedNum = false;
    for (size_t i = 1; i < parent.children.size(); ++i) {
        oss << "( ";
        // Temporarily wrap variation node
        PGNNode fakeParent;
        fakeParent.children.push_back(parent.children[i]);
        serializeNode(fakeParent, true, oss);
        oss << ") ";
        nextNeedNum = true;
    }

    serializeNode(main, nextNeedNum || !main.comment.empty(), oss);
}

} // namespace

bool parsePGN(const std::string &pgnText, PGNGame &outGame) {
    outGame = PGNGame();
    size_t i = 0, n = pgnText.size();

    // Parse headers
    while (i < n) {
        while (i < n && std::isspace(static_cast<unsigned char>(pgnText[i]))) ++i;
        if (i >= n || pgnText[i] != '[') break;
        size_t end = pgnText.find(']', i);
        if (end == std::string::npos) break;
        std::string line = pgnText.substr(i + 1, end - i - 1);
        size_t q1 = line.find('"');
        size_t q2 = line.rfind('"');
        if (q1 != std::string::npos && q2 != std::string::npos && q2 > q1) {
            std::string key = line.substr(0, q1);
            while (!key.empty() && std::isspace(static_cast<unsigned char>(key.back()))) key.pop_back();
            std::string val = line.substr(q1 + 1, q2 - q1 - 1);
            outGame.headers[key] = val;
        }
        i = end + 1;
    }

    auto itFen = outGame.headers.find("FEN");
    if (itFen != outGame.headers.end()) outGame.initialFEN = itFen->second;
    auto itVar = outGame.headers.find("Variant");
    if (itVar != outGame.headers.end() &&
        (itVar->second == "Chess960" || itVar->second == "From Position")) {
        outGame.isChess960 = (itVar->second == "Chess960");
    }
    auto itRes = outGame.headers.find("Result");
    if (itRes != outGame.headers.end()) outGame.result = itRes->second;

    Position pos;
    if (!outGame.initialFEN.empty()) {
        if (!pos.setFEN(outGame.initialFEN, outGame.isChess960)) return false;
    }

    auto toks = tokenizePGNBody(pgnText, i);
    size_t idx = 0;
    parseVariations(toks, idx, pos, outGame.root, 0, outGame.result, false);
    return true;
}

std::string serializePGN(const PGNGame &game) {
    std::ostringstream oss;
    for (const auto &kv : game.headers) {
        oss << "[" << kv.first << " \"" << kv.second << "\"]\n";
    }
    if (!game.headers.empty()) oss << "\n";
    serializeNode(game.root, true, oss);
    if (!game.result.empty()) oss << game.result << "\n";
    return oss.str();
}

PGNGame buildPGNFromUCIMoves(const std::string &initialFEN,
                             bool isChess960,
                             const std::vector<std::string> &uciMoves) {
    PGNGame game;
    game.initialFEN = initialFEN;
    game.isChess960 = isChess960;

    Position pos;
    if (!initialFEN.empty()) pos.setFEN(initialFEN, isChess960);

    PGNNode *cur = &game.root;
    int ply = 0;
    for (const std::string &uci : uciMoves) {
        Move m = pos.moveFromUCI(uci);
        if (m.isNone()) break;
        PGNNode node;
        node.move = m;
        node.san = moveToSAN(pos, m);
        node.uci = pos.moveToUCI(m);
        node.ply = ++ply;
        StateInfo undo;
        pos.makeMove(m, undo);
        node.fenAfter = pos.toFEN();
        cur->children.push_back(std::move(node));
        cur = &cur->children.back();
    }
    return game;
}

} // namespace ck
