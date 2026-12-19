#import "CKLearnCatalog.h"
#import "CKThemeManager.h"

@implementation CKLearnStage
@end

@implementation CKLearnLesson
@end

@implementation CKLearnDrill
@end

@implementation CKLearnOpening
@end

@implementation CKPracticeChapter
- (NSString *)goalDescription {
    if ([_goalType isEqualToString:@"mateIn"] && _goalMoves > 0) {
        return (_goalMoves == 1)
            ? CKL(@"Checkmate in 1 move!")
            : [NSString stringWithFormat:CKL(@"Checkmate in %ld moves!"), (long)_goalMoves];
    } else if ([_goalType isEqualToString:@"drawIn"] && _goalMoves > 0) {
        return (_goalMoves == 1)
            ? CKL(@"Hold a draw for 1 move.")
            : [NSString stringWithFormat:CKL(@"Hold a draw for %ld moves."), (long)_goalMoves];
    } else if ([_goalType isEqualToString:@"equalIn"] && _goalMoves > 0) {
        return (_goalMoves == 1)
            ? CKL(@"Equalize within 1 move.")
            : [NSString stringWithFormat:CKL(@"Equalize within %ld moves."), (long)_goalMoves];
    } else if ([_goalType isEqualToString:@"evalIn"] && _goalMoves > 0) {
        return (_goalMoves == 1)
            ? [NSString stringWithFormat:CKL(@"Find the winning tactic (%+ld.%ld+ in 1 move)."),
               (long)(_goalCP / 100), (long)(labs(_goalCP) % 100) / 10]
            : [NSString stringWithFormat:CKL(@"Find the winning tactic (%+ld.%ld+ in %ld moves)."),
               (long)(_goalCP / 100), (long)(labs(_goalCP) % 100) / 10, (long)_goalMoves];
    } else if ([_goalType isEqualToString:@"promotion"]) {
        return CKL(@"Promote a pawn with a winning advantage!");
    }
    return CKL(@"Checkmate the opponent!");
}
@end

@implementation CKPracticeStudy
@end

static NSString * const kCKLearnProgressKey = @"CKLearnLessonStarsV1";
static NSString * const kCKLearnCoordBestKey = @"CKLearnCoordBestV1";
static NSString * const kCKPracticeDoneKey = @"CKLichessPracticeDoneV1";

static CKLearnStage *CKStage(NSString *prompt,
                             NSString *hint,
                             NSString *explanation,
                             NSString *fen,
                             BOOL flipped,
                             NSArray *sol,
                             NSArray *arrows,
                             NSArray *circles) {
    CKLearnStage *s = [[CKLearnStage alloc] init];
    s.prompt = prompt;
    s.hint = hint;
    s.explanation = explanation;
    s.fen = fen;
    s.flipped = flipped;
    s.solutionUCI = sol;
    s.guideArrows = arrows ?: @[];
    s.highlightSquares = circles ?: @[];
    return s;
}

static CKLearnLesson *CKLesson(NSString *lid, NSString *chap, NSString *title, NSString *sub, NSString *diff, NSArray *stages) {
    CKLearnLesson *l = [[CKLearnLesson alloc] init];
    l.lessonId = lid;
    l.chapter = chap;
    l.title = title;
    l.subtitle = sub;
    l.difficulty = diff;
    l.stages = stages;
    return l;
}

static CKLearnDrill *CKDrill(NSString *did, NSString *title, NSString *sub, NSString *fen, NSInteger color, NSInteger elo) {
    CKLearnDrill *d = [[CKLearnDrill alloc] init];
    d.drillId = did;
    d.title = title;
    d.subtitle = sub;
    d.fen = fen;
    d.playerColor = color;
    d.stockfishElo = elo;
    return d;
}

static CKLearnOpening *CKOpening(NSString *oid, NSString *eco, NSString *name, NSString *sub, BOOL flipped, NSArray *uci, NSArray *notes) {
    CKLearnOpening *o = [[CKLearnOpening alloc] init];
    o.openingId = oid;
    o.eco = eco;
    o.name = name;
    o.subtitle = sub;
    o.flipped = flipped;
    o.uciMoves = uci;
    o.moveNotes = notes;
    return o;
}

@implementation CKLearnCatalog

+ (NSInteger)squareIndexFromAlgebraic:(NSString *)alg {
    if (alg.length < 2) return -1;
    unichar f = [alg characterAtIndex:0];
    unichar r = [alg characterAtIndex:1];
    if (f < 'a' || f > 'h' || r < '1' || r > '8') return -1;
    return (NSInteger)(r - '1') * 8 + (NSInteger)(f - 'a');
}

+ (NSString *)algebraicFromSquareIndex:(NSInteger)sq {
    if (sq < 0 || sq >= 64) return @"";
    int f = (int)(sq & 7);
    int r = (int)(sq >> 3);
    return [NSString stringWithFormat:@"%c%d", 'a' + f, r + 1];
}

+ (NSArray *)allChapters {
    return @[
        @"Foundations",
        @"Checkmate Patterns",
        @"Tactical Motifs",
        @"Essential Endgames",
        @"Opening Traps & Ideas"
    ];
}

+ (NSArray *)allLessons {
    static NSArray *cached = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        cached = @[
            // ==================== CHAPTER 1: FOUNDATIONS ====================
            CKLesson(@"found_rook_queen", @"Foundations", @"The Rook & Queen",
                     @"Command open files, ranks, and sweeping diagonals", @"Beginner", @[
                CKStage(@"Capture the undefended Black knight along the open file.",
                        @"Rooks slide straight along ranks and files as far as the path is clear.",
                        @"Well done! Rooks are strongest on open files with no pawns blocking them.",
                        @"6k1/8/8/3n4/8/8/8/3R2K1 w - - 0 1", NO,
                        @[@"d1d5"], @[@[@"d1", @"d5"]], @[@"d5"]),
                CKStage(@"Seize the open 7th rank by capturing the Black pawn with your rook.",
                        @"First look across the 7th rank—your rook can sweep horizontally.",
                        @"Rooks on the 7th rank paralyze the enemy king and attack pawns from behind.",
                        @"6k1/1R4p1/8/8/8/8/8/6K1 w - - 0 1", NO,
                        @[@"b7g7"], @[@[@"b7", @"g7"]], @[@"g7"]),
                CKStage(@"Use the Queen's combined power to capture the distant bishop on a8.",
                        @"The Queen moves like a Rook and Bishop combined—look along the long diagonal.",
                        @"Excellent! The Queen dominates the board by controlling files, ranks, and diagonals at once.",
                        @"b5k1/8/8/8/8/5Q2/8/6K1 w - - 0 1", NO,
                        @[@"f3a8"], @[@[@"f3", @"a8"]], @[@"a8"])
            ]),

            CKLesson(@"found_bishop_knight", @"Foundations", @"The Bishop & Knight",
                     @"Master long diagonals and the knight's L-shaped leap", @"Beginner", @[
                CKStage(@"Sniper the Black rook on h8 along the long light-squared diagonal.",
                        @"Bishops stay on their starting square color for the entire game.",
                        @"Clean strike! A bishop on an open long diagonal can influence both wings simultaneously.",
                        @"6kr/8/8/8/8/2B5/8/6K1 w - - 0 1", NO,
                        @[@"c3h8"], @[@[@"c3", @"h8"]], @[@"h8"]),
                CKStage(@"Leap over the pawns to capture the undefended rook on c6.",
                        @"Knights are the only pieces that can jump over other pieces in an L-shape (2+1).",
                        @"Nice jump! Knights thrive in closed positions where sliding pieces are blocked by pawns.",
                        @"6k1/8/2r5/2PPP3/3N4/8/8/6K1 w - - 0 1", NO,
                        @[@"d4c6"], @[@[@"d4", @"c6"]], @[@"c6"]),
                CKStage(@"Bring your knight to the golden central outpost on d5.",
                        @"A knight on the rim is dim—central squares maximize its 8 possible jumps.",
                        @"Superb! From d5 your knight attacks f6, e7, c7, and b6 all at once.",
                        @"6k1/8/8/8/8/2N5/8/6K1 w - - 0 1", NO,
                        @[@"c3d5"], @[], @[@"d5"])
            ]),

            CKLesson(@"found_pawns", @"Foundations", @"Pawns & Promotion",
                     @"Diagonal captures and crowning a new Queen", @"Beginner", @[
                CKStage(@"Capture the Black knight diagonally with your pawn.",
                        @"Pawns march straight forward, but they capture one square diagonally forward.",
                        @"Correct! Pawns are the soul of chess and can topple much more valuable pieces.",
                        @"6k1/8/8/4n3/3P4/8/8/6K1 w - - 0 1", NO,
                        @[@"d4e5"], @[@[@"d4", @"e5"]], @[@"e5"]),
                CKStage(@"Push your passed pawn to the 8th rank to promote to a Queen and deliver checkmate!",
                        @"Move the pawn from e7 to e8 and promote to a Queen.",
                        @"Crowned! Reaching the far rank transforms a humble pawn into a mighty Queen.",
                        @"6k1/4P1pp/8/8/8/8/8/6K1 w - - 0 1", NO,
                        @[@"e7e8q"], @[@[@"e7", @"e8"]], @[@"e8"]),
                CKStage(@"Capture the rook on f8 and promote to a Queen!",
                        @"You can capture diagonally onto the promotion square.",
                        @"Brilliant! Capturing onto the 8th rank promotes immediately and wins a full rook too.",
                        @"5rk1/4P1pp/8/8/8/8/8/6K1 w - - 0 1", NO,
                        @[@"e7f8q"], @[@[@"e7", @"f8"]], @[@"f8"])
            ]),

            CKLesson(@"found_special", @"Foundations", @"Castling & En Passant",
                     @"King safety and chess's classic special pawn capture", @"Beginner", @[
                CKStage(@"Castle kingside to tuck your king behind the pawns and activate the h1 rook.",
                        @"Move the White King two squares toward the h1 rook (e1 to g1).",
                        @"Textbook kingside castling! Your king is safe and your rook joins the center.",
                        @"r3k2r/ppp2ppp/2n2n2/3pp3/2B1P3/5N2/PPP2PPP/R3K2R w KQkq - 0 1", NO,
                        @[@"e1g1"], @[@[@"e1", @"g1"]], @[@"g1"]),
                CKStage(@"Castle queenside to bring your a1 rook directly onto the open d-file.",
                        @"Move the White King two squares toward the a1 rook (e1 to c1).",
                        @"Strong queenside castling! Notice how the rook lands immediately on the active d1 square.",
                        @"r3k2r/ppp2ppp/2n2n2/4p3/4P3/2N2N2/PPP2PPP/R3K2R w KQkq - 0 1", NO,
                        @[@"e1c1"], @[@[@"e1", @"c1"]], @[@"c1"]),
                CKStage(@"Black just pushed d7-d5 past your e5 pawn. Capture it en passant!",
                        @"Move your e5 pawn diagonally onto the empty d6 square where Black's pawn passed through.",
                        @"En passant! You may only capture en passant on the very next turn after a two-square pawn advance.",
                        @"6k1/ppp2ppp/8/3pP3/8/8/PPP2PPP/6K1 w - d6 0 1", NO,
                        @[@"e5d6"], @[@[@"e5", @"d6"]], @[@"d6"])
            ]),

            CKLesson(@"found_check", @"Foundations", @"Escaping Check",
                     @"The three golden ways out of check: Capture, Block, or Flee", @"Beginner", @[
                CKStage(@"Your king is in check from the rook on e8. Eliminate the attacker!",
                        @"Can one of your pieces capture the checking rook directly?",
                        @"Capturing the attacker is always the first escape to check—you just won a free rook!",
                        @"4r1k1/8/8/1B6/8/8/8/4K3 w - - 0 1", NO,
                        @[@"b5e8"], @[@[@"b5", @"e8"]], @[@"e8"]),
                CKStage(@"Your king is in check on the e-file. Interpose your bishop to block the check safely.",
                        @"Place your bishop on e2 so it shields the king and stays protected by the king.",
                        @"Smart block! Interposing a defended piece neutralizes the check and develops your bishop.",
                        @"4r1k1/8/8/8/8/8/5P1P/3BK2R w K - 0 1", NO,
                        @[@"d1e2"], @[@[@"d1", @"e2"]], @[@"e2"]),
                CKStage(@"Your king is checked by the knight—knights cannot be blocked! Step to safety on f1.",
                        @"Since no piece can capture the knight on f3, move your king to a safe adjacent square (f1).",
                        @"Well handled! Remember: checks from a knight can never be blocked—only captured or dodged.",
                        @"6k1/8/8/8/8/5n2/4PPPP/4K3 w - - 0 1", NO,
                        @[@"e1f1"], @[], @[@"f1"])
            ]),

            // ==================== CHAPTER 2: CHECKMATE PATTERNS ====================
            CKLesson(@"mate_backrank", @"Checkmate Patterns", @"Back-Rank Mate",
                     @"Punish an unventilated king trapped behind its own pawns", @"Beginner", @[
                CKStage(@"Deliver an instant back-rank checkmate!",
                        @"Black's pawns on f7, g7, and h7 form a prison. Invade the 8th rank.",
                        @"Classic back-rank mate! Always remember to create 'luft' (an escape square) for your own king.",
                        @"6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1", NO,
                        @[@"#mate"], @[], @[@"d8"]),
                CKStage(@"Two rooks are stronger than one—break through on the 8th rank in two moves!",
                        @"Sacrifice the first rook on d8; after Black recaptures, your second rook delivers mate.",
                        @"Clean battery! Doubled rooks on an open file shatter single-rook back-rank defenses.",
                        @"4r1k1/5ppp/8/8/8/8/3R1PPP/3R2K1 w - - 0 1", NO,
                        @[@"d2d8", @"e8d8", @"d1d8"], @[], @[@"d8"]),
                CKStage(@"Sacrifice your Queen on the back rank to force checkmate in two!",
                        @"Play Qe8+—Black's rook must capture, allowing Rxe8#.",
                        @"Devastating! When the back rank is weak, every defender is overloaded.",
                        @"5rk1/5ppp/8/8/8/8/4QPPP/4R1K1 w - - 0 1", NO,
                        @[@"e2e8", @"f8e8", @"e1e8"], @[], @[@"e8"])
            ]),

            CKLesson(@"mate_kiss", @"Checkmate Patterns", @"Queen & Support Mates",
                     @"The 'Kiss of Death'—a protected Queen right in front of the King", @"Beginner", @[
                CKStage(@"Deliver checkmate in one with your Queen protected by the Bishop.",
                        @"Place your Queen on g7 where the c3 bishop defends it.",
                        @"The Kiss of Death! A defended Queen adjacent to the enemy king takes away every escape square.",
                        @"6k1/5p1p/8/8/6Q1/2B5/8/6K1 w - - 0 1", NO,
                        @[@"g4g7"], @[@[@"c3", @"g7"]], @[@"g7"]),
                CKStage(@"Coordinate your Queen and Knight to checkmate on h7.",
                        @"Your knight on g5 guards h7—bring the Queen right onto that square.",
                        @"Sharp! The Queen + Knight duo is famous for swift kingside mating attacks.",
                        @"r1b2rk1/pppp1ppp/2n5/4p1NQ/2B1P3/8/PPPP1PPP/R1B2RK1 w - - 0 1", NO,
                        @[@"h5h7"], @[@[@"g5", @"h7"]], @[@"h7"]),
                CKStage(@"Deliver mate in one using your pawn as the Queen's bodyguard.",
                        @"Move the Queen to g7, where your f6 pawn protects her.",
                        @"Clinical! Even a single advanced pawn on the 6th rank can anchor a lethal mating net.",
                        @"5rk1/5p1p/5P2/8/6Q1/8/8/6K1 w - - 0 1", NO,
                        @[@"g4g7"], @[@[@"f6", @"g7"]], @[@"g7"])
            ]),

            CKLesson(@"mate_arabian_smothered", @"Checkmate Patterns", @"Arabian & Smothered Mate",
                     @"Timeless corner checkmates with Knight & Rook", @"Club", @[
                CKStage(@"Complete the classic Arabian Mate in the corner!",
                        @"Your knight on f6 covers g8 and defends h7—slide the rook to h7.",
                        @"The Arabian Mate! One of the oldest recorded checkmate patterns in chess history.",
                        @"7k/8/5N2/8/8/8/7R/6K1 w - - 0 1", NO,
                        @[@"h2h7"], @[@[@"f6", @"h7"]], @[@"h7"]),
                CKStage(@"Deliver a pure Smothered Mate—the enemy king is trapped by its own army!",
                        @"Check the Black king in the corner with your knight from f7.",
                        @"Smothered Mate! The knight is the only piece that can checkmate a completely walled-in king.",
                        @"6rk/6pp/8/6N1/8/8/8/6K1 w - - 0 1", NO,
                        @[@"g5f7"], @[@[@"g5", @"f7"]], @[@"f7"])
            ]),

            CKLesson(@"mate_opera_anastasia", @"Checkmate Patterns", @"Opera & Anastasia's Mate",
                     @"Masterpiece mating nets from Morphy and classic theory", @"Club", @[
                CKStage(@"Channel Paul Morphy (1858): deliver the famous Opera Mate!",
                        @"Your g5 bishop covers e7 and defends d8—bring the rook to d8.",
                        @"Morphy's Opera Mate! Played at the Paris Opera House in 1858—pure harmony of Rook and Bishop.",
                        @"1n2kb1r/p4ppp/4q3/4p1B1/4P3/8/PPP2PPP/3R2K1 w k - 0 1", NO,
                        @[@"d1d8"], @[@[@"g5", @"d8"]], @[@"d8"]),
                CKStage(@"Execute Anastasia's Mate along the h-file!",
                        @"Your knight on e7 seals g8 and g6—capture the h5 pawn with your rook for checkmate!",
                        @"Anastasia's Mate! The knight traps the king on the rim while the rook delivers the fatal check.",
                        @"5r2/4Nppk/8/7p/8/7R/8/6K1 w - - 0 1", NO,
                        @[@"h3h5"], @[@[@"e7", @"g8"], @[@"e7", @"g6"]], @[@"h5"])
            ]),

            CKLesson(@"mate_in_two", @"Checkmate Patterns", @"Forcing Mate in Two",
                     @"Calculate forcing checks one move deeper", @"Club", @[
                CKStage(@"Philidor's Legacy! Sacrifice your Queen to force a breathtaking Smothered Mate in two!",
                        @"Play Qg8+! Black's rook MUST capture on g8, trapping the king for Nf7#!",
                        @"Philidor's Legacy! One of the most celebrated Queen sacrifices in all of chess.",
                        @"r6k/6pp/8/6N1/8/1Q6/8/6K1 w - - 0 1", NO,
                        @[@"b3g8", @"a8g8", @"g5f7"], @[], @[@"g8"]),
                CKStage(@"Force checkmate in two moves by sacrificing your Queen to lure the King onto f8!",
                        @"Capture the f8 rook with your Queen (Qxf8+)! After Kxf8, your rook slides to e8 defended by the c6 bishop.",
                        @"Surgical! Sacrificing the Queen drew the King onto a fatal square where the Rook + Bishop finish the game.",
                        @"5rk1/5ppp/2BQ4/8/8/8/8/4R1K1 w - - 0 1", NO,
                        @[@"d6f8", @"g8f8", @"e1e8"], @[], @[@"f8"]),
                CKStage(@"Find the forcing Queen sacrifice that leads to a Bishop & Rook mate in two!",
                        @"Play Qb8+! Black's knight must capture, allowing your rook to deliver Morphy's Opera Mate on d8!",
                        @"Morphy's exact Opera Game finale! Sacrificing the Queen opens the d-file for an unstoppable mate.",
                        @"4kb1r/p2n1ppp/4q3/4p1B1/4P3/1Q6/PPP2PPP/3R2K1 w k - 0 1", NO,
                        @[@"b3b8", @"d7b8", @"d1d8"], @[], @[@"b8"])
            ]),

            // ==================== CHAPTER 3: TACTICAL MOTIFS ====================
            CKLesson(@"tac_forks", @"Tactical Motifs", @"Forks & Double Attacks",
                     @"Attack two high-value targets at the exact same moment", @"Beginner", @[
                CKStage(@"Play a devastating Royal Fork—attack the King and Queen simultaneously!",
                        @"Jump your knight to e7 to check the king and threaten the c8 Queen.",
                        @"Royal Fork! Because the king must answer check, the Queen is completely lost.",
                        @"2q3k1/5ppp/8/3N4/8/8/5PPP/6K1 w - - 0 1", NO,
                        @[@"d5e7"], @[@[@"e7", @"g8"], @[@"e7", @"c8"]], @[@"e7"]),
                CKStage(@"Use a humble pawn to fork both the Black rook and bishop!",
                        @"Advance your d-pawn one square to d5.",
                        @"Pawn fork! Even a 1-point pawn can win major material when enemy pieces stand on the same rank.",
                        @"6k1/5ppp/2r1b3/8/3P4/8/5PPP/6K1 w - - 0 1", NO,
                        @[@"d4d5"], @[@[@"d5", @"c6"], @[@"d5", @"e6"]], @[@"d5"]),
                CKStage(@"Find the Queen fork that gives check AND attacks the undefended rook on a8!",
                        @"Move your Queen to d5 for a check along the a2-g8 diagonal while eyeing a8.",
                        @"Sharp double attack! Always scan for loose (undefended) pieces when checking the king.",
                        @"r5k1/5ppp/8/8/8/3Q4/5PPP/6K1 w - - 0 1", NO,
                        @[@"d3d5"], @[@[@"d5", @"g8"], @[@"d5", @"a8"]], @[@"d5"])
            ]),

            CKLesson(@"tac_pins", @"Tactical Motifs", @"Absolute & Relative Pins",
                     @"Immobilize defenders and pile pressure onto pinned pieces", @"Club", @[
                CKStage(@"Pin the Black Queen to her own King along the diagonal!",
                        @"Slide your bishop to b3 so the Queen on d5 cannot move without exposing the king on g8.",
                        @"Absolute pin! The Queen is legally forbidden from moving off the a2-g8 diagonal.",
                        @"6k1/5ppp/8/3q4/8/8/B4PPP/6K1 w - - 0 1", NO,
                        @[@"a2b3"], @[@[@"b3", @"g8"]], @[@"d5"]),
                CKStage(@"Black's knight on e6 is already pinned to the king. Pile on with a pawn to win it!",
                        @"Push your f-pawn to f5—remember: PP on the PP (Put Pressure on the Pinned Piece)!",
                        @"Classic technique! When a piece is pinned, attack it with your cheapest unit—a pawn.",
                        @"4k3/8/4n3/8/5P2/8/8/4R1K1 w - - 0 1", NO,
                        @[@"f4f5"], @[@[@"e1", @"e8"]], @[@"e6"]),
                CKStage(@"Use your rook to pin the Black bishop to the king on the e-file.",
                        @"Slide your rook to e1—the bishop on e5 is trapped and undefended.",
                        @"Clean pin! An undefended piece pinned to the king is doomed.",
                        @"4k3/8/8/4b3/8/8/8/R5K1 w - - 0 1", NO,
                        @[@"a1e1"], @[@[@"e1", @"e8"]], @[@"e5"])
            ]),

            CKLesson(@"tac_skewers", @"Tactical Motifs", @"Skewers & X-Rays",
                     @"Pierce through a valuable piece to win what hides behind", @"Club", @[
                CKStage(@"Skewer the Black King to win the Queen standing behind him!",
                        @"Check the king along the a2-g8 diagonal from c4.",
                        @"Skewer! The reverse of a pin—the more valuable piece in front must step aside, exposing the prize behind.",
                        @"7q/6k1/8/8/8/8/1B6/6K1 w - - 0 1", NO,
                        @[@"b2c3"], @[@[@"c3", @"h8"]], @[@"g7", @"h8"]),
                CKStage(@"Use your rook to skewer the Black King and Rook along the 8th rank!",
                        @"Deliver check on a8—once the king moves, Black's rook on h8 falls.",
                        @"Razor sharp! Always watch for enemy Kings and Rooks aligned on the same rank or file.",
                        @"4k2r/8/8/8/8/8/8/R5K1 w - - 0 1", NO,
                        @[@"a1a8"], @[@[@"a8", @"h8"]], @[@"e8", @"h8"])
            ]),

            CKLesson(@"tac_discovered", @"Tactical Motifs", @"Discovered Attacks",
                     @"Move a blocking piece to unleash a hidden battery behind it", @"Club", @[
                CKStage(@"Unleash a discovered check to win the Black Queen on d5!",
                        @"Move your knight from e5 to c6+—the rook on e1 gives check while your knight attacks the Queen!",
                        @"Discovered check! Moving the knight delivers check from the rook behind it, giving the knight a free turn to attack.",
                        @"4k3/8/8/3qN3/8/8/8/4R1K1 w - - 0 1", NO,
                        @[@"e5c6"], @[@[@"e1", @"e8"], @[@"c6", @"d5"]], @[@"e5"]),
                CKStage(@"Move your bishop with check on c6 so the Queen and Rook coordinate against the Black king!",
                        @"Slide your d5 bishop to c6+—clearing the d-file for your Queen while checking the king!",
                        @"Double threat! When the uncovering piece ALSO gives check, the enemy defense collapses immediately.",
                        @"4k2r/8/8/3B4/8/8/8/3QR1K1 w - - 0 1", NO,
                        @[@"d5c6"], @[@[@"d1", @"d8"]], @[@"d5"])
            ]),

            CKLesson(@"tac_deflection", @"Tactical Motifs", @"Deflection & Overloading",
                     @"Pull the lone defender away from a critical square", @"Intermediate", @[
                CKStage(@"Black's Queen guards the d8 rook. Trade rooks to deflect her, then skewer/win on the diagonal!",
                        @"Play Rxd8+! When Black's Queen recaptures on d8, your bishop pins/attacks her from a5!",
                        @"Classic deflection! Forcing the single defender onto an awkward square breaks the entire position open.",
                        @"3r2k1/4qppp/8/8/8/2B5/5PPP/3R2K1 w - - 0 1", NO,
                        @[@"d1d8", @"e7d8", @"c3a5"], @[], @[@"d8"]),
                CKStage(@"Black's rook on f8 guards the back rank AND f7. Overload it!",
                        @"Slide your rook to e8—Black's rook is pinned to the back rank and cannot defend everything.",
                        @"Overloaded defender! One piece cannot guard two vital targets at the same time.",
                        @"5rk1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1", NO,
                        @[@"e1e8"], @[@[@"e8", @"f8"]], @[@"f8"])
            ]),

            // ==================== CHAPTER 4: ESSENTIAL ENDGAMES ====================
            CKLesson(@"end_opposition", @"Essential Endgames", @"King Opposition",
                     @"Seize direct opposition to escort a pawn to promotion", @"Club", @[
                CKStage(@"White to move: step directly in front of the Black king to seize the opposition!",
                        @"Move your king to e5 so the two kings face each other with one square between them.",
                        @"Direct opposition! Now whichever side Black's king steps to, your king outflanks on the opposite side to control the promotion square.",
                        @"8/4k3/8/8/4K3/4P3/8/8 w - - 0 1", NO,
                        @[@"e4e5"], @[@[@"e5", @"e7"]], @[@"e5"]),
                CKStage(@"Black stepped to d7. Outflank on the opposite side to seize the key f6 square!",
                        @"Advance your king diagonally to f6—never push the pawn before your king leads the way!",
                        @"Masterful technique! In King + Pawn endgames, the King leads and the Pawn follows.",
                        @"8/3k4/8/4K3/4P3/8/8/8 w - - 0 1", NO,
                        @[@"e5f6"], @[@[@"e5", @"f6"]], @[@"f6"])
            ]),

            CKLesson(@"end_square", @"Essential Endgames", @"Rule of the Square",
                     @"Know instantly whether a king can catch a passed pawn", @"Club", @[
                CKStage(@"Black's h-pawn is racing to h1. Step INSIDE the pawn's square right now!",
                        @"Count squares from h5 to h1 (4 squares) and count 4 files left to d5. Step onto d5 (or d4)!",
                        @"Rule of the Square! Stepping into the square guarantees your king will catch the pawn just in time.",
                        @"8/8/8/7p/2K5/8/8/6k1 w - - 0 1", NO,
                        @[@"c4d4"], @[@[@"c4", @"d4"]], @[@"d4"]),
                CKStage(@"Your a-pawn can outrun the Black king—push it immediately so Black cannot enter the square!",
                        @"Advance the pawn from a4 to a5—Black's king on f3 will be one step too slow.",
                        @"Unstoppable! Counting the square saves precious clock time in every endgame.",
                        @"8/8/8/8/P7/5k2/8/6K1 w - - 0 1", NO,
                        @[@"a4a5"], @[@[@"a4", @"a5"]], @[@"a5"])
            ]),

            CKLesson(@"end_ladder", @"Essential Endgames", @"Two-Rook Ladder Mate",
                     @"Drive the lone king to the edge rank by rank", @"Beginner", @[
                CKStage(@"Use the lawnmower technique: push the Black king back onto the 8th rank!",
                        @"Your a6 rook already cuts off the 6th rank—check on the 7th rank with your b1 rook.",
                        @"Smooth ladder! One rook acts as the wall while the other pushes the king back one rank.",
                        @"8/3k4/R7/8/8/8/8/1R4K1 w - - 0 1", NO,
                        @[@"b1b7"], @[@[@"b1", @"b7"]], @[@"b7"]),
                CKStage(@"Finish the ladder checkmate on the 8th rank!",
                        @"The b7 rook seals the 7th rank—deliver the final check on the 8th rank with your a6 rook.",
                        @"Clean ladder mate! Zero risk of stalemate and effortless even with 5 seconds left on the clock.",
                        @"4k3/1R6/R7/8/8/8/8/6K1 w - - 0 1", NO,
                        @[@"a6a8"], @[@[@"a6", @"a8"]], @[@"a8"])
            ]),

            CKLesson(@"end_lucena", @"Essential Endgames", @"Rook Endgame Principles",
                     @"Tarrasch's Rule: rooks belong behind passed pawns", @"Intermediate", @[
                CKStage(@"Cut off the Black king on the f-file so he can never approach your passed d-pawn!",
                        @"Slide your rook to f1 to build an invisible vertical barrier.",
                        @"Cutting off the enemy king by even one file is often the decisive winning technique in rook endgames.",
                        @"8/6k1/8/3P4/3K4/8/8/R5r1 w - - 0 1", NO,
                        @[@"a1f1"], @[@[@"f1", @"f8"]], @[@"f1"]),
                CKStage(@"Follow Tarrasch's Golden Rule: place your rook BEHIND your passed a-pawn!",
                        @"Move your rook to a1 so it pushes the pawn from behind while gaining more scope every move.",
                        @"Tarrasch's Rule! A rook behind a passed pawn grows stronger as the pawn advances, while a rook in front gets cramped.",
                        @"8/6k1/8/P7/8/8/6K1/3R3r w - - 0 1", NO,
                        @[@"d1a1"], @[@[@"a1", @"a8"]], @[@"a1"])
            ]),

            // ==================== CHAPTER 5: OPENING TRAPS & IDEAS ====================
            CKLesson(@"open_traps", @"Opening Traps & Ideas", @"Classic Opening Strikes",
                     @"Defend Scholar's Mate and master timeless opening tactics", @"Club", @[
                CKStage(@"Black to move: White threatens Qxf7# (Scholar's Mate). Defend f7 AND attack the Queen!",
                        @"Develop your knight or push g6? Look: g7-g6 blocks the f7 threat and kicks the Queen away!",
                        @"Solid defense! Playing g6 blocks the mate, attacks the early Queen, and prepares Bg7 + Nf6.",
                        @"r1bqkbnr/pppp1ppp/2n5/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR b KQkq - 3 3", YES,
                        @[@"g7g6"], @[@[@"g7", @"g6"]], @[@"g6"]),
                CKStage(@"The Fried Liver Attack! Sacrifice your knight on f7 to fork the Black Queen and Rook.",
                        @"Play Nxf7—when Black's king takes, your Queen will fly to f3 with a ferocious double attack.",
                        @"The legendary Fried Liver! White sacrifices a knight for a raging attack on the exposed Black king.",
                        @"r1bqkb1r/ppp2ppp/2n5/3np1N1/2B5/8/PPPP1PPP/RNBQK2R w KQkq - 0 6", NO,
                        @[@"g5f7"], @[@[@"f7", @"d8"], @[@"f7", @"h8"]], @[@"f7"]),
                CKStage(@"Légal's Trap (1750): Black greedily pinned your knight. Punish it with Nxe5!",
                        @"Ignore the pin on your Queen! Capture the e5 pawn with your f3 knight (if Bxd1, Bxf7+ Ke7 Nd5#!).",
                        @"Légal's Mate! One of chess's most famous traps—greedy captures in the opening lead to instant checkmate.",
                        @"rn1qkbnr/ppp2ppp/3p4/4p3/2B1P1b1/2N2N2/PPPP1PPP/R1BQK2R w KQkq - 0 5", NO,
                        @[@"f3e5"], @[@[@"f3", @"e5"], @[@"c4", @"f7"]], @[@"e5"])
            ])
        ];
    });
    return cached;
}

+ (NSArray *)lessonsForChapter:(NSString *)chapter {
    NSMutableArray *res = [NSMutableArray array];
    for (CKLearnLesson *l in [self allLessons]) {
        if ([l.chapter isEqualToString:chapter]) {
            [res addObject:l];
        }
    }
    return res;
}

+ (CKLearnLesson *)nextRecommendedLesson {
    for (CKLearnLesson *l in [self allLessons]) {
        if ([self starsForLessonId:l.lessonId] == 0) {
            return l;
        }
    }
    return [[self allLessons] firstObject];
}

+ (CKLearnLesson *)lessonAfterLesson:(CKLearnLesson *)lesson {
    NSArray *all = [self allLessons];
    for (NSUInteger i = 0; i + 1 < all.count; ++i) {
        CKLearnLesson *cur = all[i];
        if ([cur.lessonId isEqualToString:lesson.lessonId]) {
            return all[i + 1];
        }
    }
    return nil;
}

#pragma mark - Official Lichess /practice Studies

+ (NSDictionary *)loadedPracticeData {
    static NSDictionary *parsed = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSMutableArray *secNames = [NSMutableArray array];
        NSMutableDictionary *bySection = [NSMutableDictionary dictionary];
        NSMutableArray *allStudies = [NSMutableArray array];

        NSString *resPath = [[NSBundle mainBundle] resourcePath];
        NSString *jsonPath = [resPath stringByAppendingPathComponent:@"Learn/lichess_practice.json"];
        NSData *data = [NSData dataWithContentsOfFile:jsonPath];
        if (data.length > 0) {
            NSDictionary *root = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            NSArray *sections = [root isKindOfClass:[NSDictionary class]] ? root[@"sections"] : nil;
            if ([sections isKindOfClass:[NSArray class]]) {
                for (NSDictionary *sec in sections) {
                    NSString *sname = sec[@"name"];
                    NSArray *studies = sec[@"studies"];
                    if (![sname isKindOfClass:[NSString class]] || ![studies isKindOfClass:[NSArray class]]) continue;
                    [secNames addObject:sname];
                    NSMutableArray *secList = [NSMutableArray array];
                    for (NSDictionary *st in studies) {
                        CKPracticeStudy *ps = [[CKPracticeStudy alloc] init];
                        ps.studyId = st[@"id"] ?: @"";
                        ps.section = sname;
                        ps.title = st[@"title"] ?: @"Practice";
                        ps.subtitle = st[@"subtitle"] ?: @"";
                        NSMutableArray *chObjs = [NSMutableArray array];
                        NSArray *rawChs = st[@"chapters"];
                        if ([rawChs isKindOfClass:[NSArray class]]) {
                            for (NSDictionary *ch in rawChs) {
                                NSString *fen = ch[@"fen"];
                                if (![fen isKindOfClass:[NSString class]] || fen.length == 0) continue;
                                CKPracticeChapter *pc = [[CKPracticeChapter alloc] init];
                                pc.title = ch[@"title"] ?: ps.title;
                                pc.fen = fen;
                                pc.flipped = [ch[@"flipped"] boolValue];
                                pc.goalType = ch[@"goal"] ?: @"mate";
                                pc.goalCP = [ch[@"cp"] integerValue];
                                pc.goalMoves = [ch[@"moves"] integerValue];
                                pc.comment = [ch[@"comment"] isKindOfClass:[NSString class]] ? ch[@"comment"] : @"";
                                pc.guideArrows = [ch[@"arrows"] isKindOfClass:[NSArray class]] ? ch[@"arrows"] : @[];
                                pc.highlightSquares = [ch[@"circles"] isKindOfClass:[NSArray class]] ? ch[@"circles"] : @[];
                                [chObjs addObject:pc];
                            }
                        }
                        if (chObjs.count > 0) {
                            ps.chapters = chObjs;
                            [secList addObject:ps];
                            [allStudies addObject:ps];
                        }
                    }
                    bySection[sname] = secList;
                }
            }
        }
        parsed = @{@"sections": secNames, @"bySection": bySection, @"all": allStudies};
    });
    return parsed;
}

+ (NSArray *)allPracticeSections {
    return [self loadedPracticeData][@"sections"] ?: @[];
}

+ (NSArray *)practiceStudiesForSection:(NSString *)section {
    if (!section.length) return @[];
    return [self loadedPracticeData][@"bySection"][section] ?: @[];
}

+ (NSArray *)allPracticeStudies {
    return [self loadedPracticeData][@"all"] ?: @[];
}

+ (NSDictionary *)practiceDoneDict {
    NSDictionary *d = [[NSUserDefaults standardUserDefaults] dictionaryForKey:kCKPracticeDoneKey];
    return [d isKindOfClass:[NSDictionary class]] ? d : @{};
}

+ (BOOL)isPracticeChapterDone:(NSString *)studyId index:(NSInteger)chapterIndex {
    if (!studyId.length || chapterIndex < 0) return NO;
    NSString *key = [NSString stringWithFormat:@"%@_%ld", studyId, (long)chapterIndex];
    return [[self practiceDoneDict][key] boolValue];
}

+ (void)markPracticeChapterDone:(NSString *)studyId index:(NSInteger)chapterIndex {
    if (!studyId.length || chapterIndex < 0) return;
    NSString *key = [NSString stringWithFormat:@"%@_%ld", studyId, (long)chapterIndex];
    NSDictionary *cur = [self practiceDoneDict];
    if ([cur[key] boolValue]) return;
    NSMutableDictionary *m = [cur mutableCopy];
    m[key] = @YES;
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setObject:m forKey:kCKPracticeDoneKey];
    [ud synchronize];
}

+ (NSInteger)completedCountForPracticeStudy:(CKPracticeStudy *)study {
    if (!study) return 0;
    NSInteger done = 0;
    for (NSInteger i = 0; i < (NSInteger)study.chapters.count; ++i) {
        if ([self isPracticeChapterDone:study.studyId index:i]) done++;
    }
    return done;
}

+ (NSInteger)firstIncompleteIndexForPracticeStudy:(CKPracticeStudy *)study {
    if (!study || study.chapters.count == 0) return 0;
    for (NSInteger i = 0; i < (NSInteger)study.chapters.count; ++i) {
        if (![self isPracticeChapterDone:study.studyId index:i]) return i;
    }
    return 0;
}

+ (NSInteger)totalPracticeChaptersCompleted {
    NSInteger c = 0;
    for (CKPracticeStudy *st in [self allPracticeStudies]) {
        c += [self completedCountForPracticeStudy:st];
    }
    return c;
}

+ (NSInteger)totalPracticeChaptersCount {
    NSInteger c = 0;
    for (CKPracticeStudy *st in [self allPracticeStudies]) {
        c += (NSInteger)st.chapters.count;
    }
    return c;
}

+ (NSArray *)allEndgameDrills {
    static NSArray *cached = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        cached = @[
            CKDrill(@"drill_kq_k", @"Queen & King Checkmate",
                    @"Box the lone Black king into the edge without stalemating (Stockfish 1400)",
                    @"8/8/8/4k3/8/8/3Q4/4K3 w - - 0 1", 0, 1400),
            CKDrill(@"drill_kr_k", @"Rook & King Checkmate",
                    @"Shrink the box rank by rank and use opposition to mate (Stockfish 1500)",
                    @"8/8/8/4k3/8/8/3R4/4K3 w - - 0 1", 0, 1500),
            CKDrill(@"drill_kp_k", @"King & Pawn Promotion",
                    @"Lead with your king, take opposition, and promote (Stockfish 1500)",
                    @"8/4k3/8/8/4K3/4P3/8/8 w - - 0 1", 0, 1500),
            CKDrill(@"drill_bb_k", @"Two Bishops Checkmate",
                    @"Drive the enemy king into a corner with criss-cross diagonals (Stockfish 1500)",
                    @"8/8/8/4k3/8/8/2B2B2/4K3 w - - 0 1", 0, 1500),
            CKDrill(@"drill_q_p7", @"Queen vs. 7th-Rank Pawn",
                    @"Win the dangerous c2 pawn using staircase checks (Stockfish 1600)",
                    @"8/8/8/5Q2/8/4K3/2p5/1k6 w - - 0 1", 0, 1600),
            CKDrill(@"drill_lucena", @"The Lucena Position",
                    @"Build the famous bridge with your rook to promote the b7 pawn (Stockfish 1700)",
                    @"1K1k4/1P6/8/8/8/8/r7/4R3 w - - 0 1", 0, 1700),
            CKDrill(@"drill_bn_k", @"Knight & Bishop Checkmate",
                    @"Drive the lone king into the bishop-color corner h8 or a1 (Stockfish 1500)",
                    @"8/8/8/4k3/8/8/2BN4/4K3 w - - 0 1", 0, 1500),
            CKDrill(@"drill_philidor", @"Philidor Defense (Hold Draw)",
                    @"Play Black: hold the 6th rank with ...Ra6 and switch to rear checks (Stockfish 1700)",
                    @"8/3k4/8/3PK3/8/8/r7/4R3 b - - 0 1", 1, 1700),
            CKDrill(@"drill_q_vs_r", @"Queen vs. Rook Endgame",
                    @"Break Black's fortress with forks and cornering maneuvers (Stockfish 1600)",
                    @"8/8/4k3/4r3/8/8/3Q4/4K3 w - - 0 1", 0, 1600),
            CKDrill(@"drill_breakthrough", @"3-vs-3 Pawn Breakthrough",
                    @"Sacrifice two pawns with b6! to crown an unstoppable Queen (Stockfish 1500)",
                    @"6k1/ppp5/8/PPP5/8/8/8/6K1 w - - 0 1", 0, 1500),
            CKDrill(@"drill_outside_passer", @"Outside Passed Pawn",
                    @"Use your distant a-pawn as a decoy and sweep the kingside (Stockfish 1550)",
                    @"8/5pp1/4k3/8/P4P2/4K1P1/8/8 w - - 0 1", 0, 1550),
            CKDrill(@"drill_7th_rank", @"Rook on the 7th Rank",
                    @"Convert an active 7th-rank rook advantage into a clean win (Stockfish 1650)",
                    @"3r2k1/1R3ppp/8/8/8/5P2/5PPP/6K1 w - - 0 1", 0, 1650),
            CKDrill(@"drill_opp_bishops", @"Opposite-Colored Bishops",
                    @"Split passed pawns overwhelm the lone defender bishop (Stockfish 1600)",
                    @"8/3b1k2/8/1P2P3/8/4B3/6K1/8 w - - 0 1", 0, 1600),
            CKDrill(@"drill_greek_gift", @"Greek Gift Attack Live",
                    @"Launch Bxh7+! and convert the classic kingside mating storm (Stockfish 1550)",
                    @"r1bq1rk1/pppn1ppp/4p3/3p4/3P4/2NBPN2/PPP2PPP/R2Q1RK1 w - - 0 1", 0, 1550)
        ];
    });
    return cached;
}

+ (NSArray *)allOpenings {
    static NSArray *cached = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        cached = @[
            CKOpening(@"op_italian", @"C50", @"Italian Game",
                      @"Classical central control & rapid kingside development", NO,
                      @[@"e2e4", @"e7e5", @"g1f3", @"b8c6", @"f1c4", @"f8c5", @"c2c3", @"g8f6", @"d2d4", @"e5d4", @"c3d4", @"c5b4"],
                      @[
                        @"1. e4 — Claims central space and opens lines for the Queen and light-squared bishop.",
                        @"1... e5 — Black answers symmetrically, fighting for the d4 and f4 squares.",
                        @"2. Nf3 — Develops with tempo, immediately attacking Black's e5 pawn.",
                        @"2... Nc6 — The most natural way to defend e5 while developing a minor piece.",
                        @"3. Bc4 — The Italian Bishop aims directly at Black's weakest point, f7.",
                        @"3... Bc5 — Giuoco Piano ('Quiet Game'): Black mirrors rapid piece development.",
                        @"4. c3 — Prepares a strong central pawn advance with d2-d4.",
                        @"4... Nf6 — Counterattacks e4 before White can build a massive pawn center.",
                        @"5. d4 — Strikes the center immediately while attacking the c5 bishop.",
                        @"5... exd4 — Black must relieve the tension to avoid losing a tempo.",
                        @"6. cxd4 — White establishes a classic two-pawn center on d4 and e4.",
                        @"6... Bb4+ — Active counterplay with check, keeping White's king honest."
                      ]),
            CKOpening(@"op_ruylopez", @"C65", @"Ruy Lopez (Spanish)",
                      @"The timeless grandmaster battle for the center", NO,
                      @[@"e2e4", @"e7e5", @"g1f3", @"b8c6", @"f1b5", @"a7a6", @"b5a4", @"g8f6", @"e1g1", @"f8e7"],
                      @[
                        @"1. e4 — Stakes an immediate claim in the center.",
                        @"1... e5 — Classical response fighting for equal space.",
                        @"2. Nf3 — Develops and pressures e5.",
                        @"2... Nc6 — Defends the e5 pawn naturally.",
                        @"3. Bb5 — The Spanish Opening: pressures the defender of e5 (Nc6).",
                        @"3... a6 — Morphy Defense: forces the bishop to declare its intentions.",
                        @"4. Ba4 — Retreats while maintaining the pin threat along the a4-e8 diagonal.",
                        @"4... Nf6 — Counterattacks e4 and prepares kingside castling.",
                        @"5. O-O — Tucks the king away and gets the rook ready for e1.",
                        @"5... Be7 — Solid Closed Spanish setup, preparing ...b5 and ...O-O."
                      ]),
            CKOpening(@"op_sicilian", @"B90", @"Sicilian Najdorf",
                      @"Sharp, asymmetrical counterattacking chess for Black", YES,
                      @[@"e2e4", @"c7c5", @"g1f3", @"d7d6", @"d2d4", @"c5d4", @"f3d4", @"g8f6", @"b1c3", @"a7a6"],
                      @[
                        @"1. e4 — White opens for active piece play.",
                        @"1... c5 — The Sicilian Defense! Fights for d4 asymmetrically with a flank pawn.",
                        @"2. Nf3 — Prepares d2-d4 to open the center.",
                        @"2... d6 — Controls e5 and opens the diagonal for the c8 bishop.",
                        @"3. d4 — The Open Sicilian: trades a center pawn for piece activity.",
                        @"3... cxd4 — Black gains a 2-vs-1 central pawn majority!",
                        @"4. Nxd4 — Centralizes the knight powerfully.",
                        @"4... Nf6 — Develops with an immediate attack on e4.",
                        @"5. Nc3 — Defends e4 and controls d5.",
                        @"5... a6 — The famous Najdorf move! Stops Bb5/Nb5 and prepares ...e5 or ...b5."
                      ]),
            CKOpening(@"op_french", @"C00", @"French Defense",
                      @"Rock-solid pawn chain with deep counterattacking strikes", YES,
                      @[@"e2e4", @"e7e6", @"d2d4", @"d7d5", @"b1c3", @"g8f6", @"e4e5", @"f6d7", @"f2f4", @"c7c5"],
                      @[
                        @"1. e4 — White claims central space.",
                        @"1... e6 — Prepares ...d5 with pawn support so Black never loses central control.",
                        @"2. d4 — White occupies the full pawn center.",
                        @"2... d5 — Immediately challenges White's e4 pawn.",
                        @"3. Nc3 — Defends e4 while developing.",
                        @"3... Nf6 — Classical French: adds pressure on e4.",
                        @"4. e5 — Steinitz Variation: gains space and kicks the knight.",
                        @"4... Nfd7 — Reroutes the knight to support the key ...c5 pawn break.",
                        @"5. f4 — Reinforces the e5 spearhead.",
                        @"5... c5 — The signature French strike at the base of White's d4 pawn chain!"
                      ]),
            CKOpening(@"op_carokann", @"B12", @"Caro-Kann Defense",
                      @"Solid, dependable structure with an active light-squared bishop", YES,
                      @[@"e2e4", @"c7c6", @"d2d4", @"d7d5", @"b1c3", @"d5e4", @"c3e4", @"c8f5", @"e4g3", @"f5g6"],
                      @[
                        @"1. e4 — White opens centrally.",
                        @"1... c6 — Prepares ...d5 without blocking the c8 bishop!",
                        @"2. d4 — Takes the full center.",
                        @"2... d5 — Strikes e4 cleanly.",
                        @"3. Nc3 — Mainline defense of e4.",
                        @"3... dxe4 — Liquidates the center to open lines for Black's pieces.",
                        @"4. Nxe4 — White's knight occupies a strong central outpost.",
                        @"4... Bf5 — Classical Caro-Kann: develops the bishop OUTSIDE the pawn chain before playing ...e6!",
                        @"5. Ng3 — Gains time on the bishop.",
                        @"5... Bg6 — Retreats safely to an active diagonal, ready for ...Nd7, ...e6, and ...Ngf6."
                      ]),
            CKOpening(@"op_qgd", @"D37", @"Queen's Gambit Declined",
                      @"Classical positional chess fighting for central squares", NO,
                      @[@"d2d4", @"d7d5", @"c2c4", @"e7e6", @"b1c3", @"g8f6", @"c1g5", @"f8e7", @"e2e3", @"e8g8"],
                      @[
                        @"1. d4 — Solid, strategic central control protected by the Queen.",
                        @"1... d5 — Prevents e2-e4 and anchors the center.",
                        @"2. c4 — The Queen's Gambit! Offers a wing pawn to deflect Black's central d5 pawn.",
                        @"2... e6 — Declines the gambit, keeping a rock-solid hold on d5.",
                        @"3. Nc3 — Increases pressure on d5 and controls e4.",
                        @"3... Nf6 — Reinforces d5 and develops toward castling.",
                        @"4. Bg5 — Pins the f6 knight, indirectly weakening Black's control of d5.",
                        @"4... Be7 — Breaks the pin calmly and prepares castling.",
                        @"5. e3 — Solidifies d4 and opens the f1 bishop's diagonal.",
                        @"5... O-O — King safety first, leading to a rich classical middlegame."
                      ]),
            CKOpening(@"op_kid", @"E60", @"King's Indian Defense",
                      @"Hypermodern fianchetto inviting a ferocious kingside storm", YES,
                      @[@"d2d4", @"g8f6", @"c2c4", @"g7g6", @"b1c3", @"f8g7", @"e2e4", @"d7d6", @"g1f3", @"e8g8"],
                      @[
                        @"1. d4 — White takes central territory.",
                        @"1... Nf6 — Controls e4 flexibly without committing a pawn yet.",
                        @"2. c4 — Expands on the queenside.",
                        @"2... g6 — Prepares to fianchetto the dark-squared 'dragon' bishop on g7.",
                        @"3. Nc3 — Builds toward e2-e4.",
                        @"3... Bg7 — Aims along the full a1-h8 diagonal.",
                        @"4. e4 — White constructs a broad classical pawn center.",
                        @"4... d6 — Stops e4-e5 and prepares the counter-strike ...e5 or ...c5.",
                        @"5. Nf3 — Completes kingside development.",
                        @"5... O-O — Black castles safely before launching an explosive ...e5 kingside attack."
                      ]),
            CKOpening(@"op_london", @"D02", @"London System",
                      @"Harmonious pyramid setup playable against almost anything", NO,
                      @[@"d2d4", @"d7d5", @"c1f4", @"g8f6", @"e2e3", @"e7e6", @"g1f3", @"c7c5", @"c2c3", @"b8c6"],
                      @[
                        @"1. d4 — Establishes the central anchor.",
                        @"1... d5 — Classical response.",
                        @"2. Bf4 — The London signature! Gets the dark-squared bishop out before closing the chain with e3.",
                        @"2... Nf6 — Develops naturally.",
                        @"3. e3 — Supports d4 and opens the f1 bishop's diagonal.",
                        @"3... e6 — Solid development.",
                        @"4. Nf3 — Controls the key e5 outpost.",
                        @"4... c5 — Black challenges the center.",
                        @"5. c3 — Completes the rock-solid d4-c3-e3 London triangle!",
                        @"5... Nc6 — Typical middlegame where White plants Ne5 and builds a kingside attack."
                      ]),
            CKOpening(@"op_vienna", @"C25", @"Vienna Game",
                      @"Flexible kingside attack delaying Nf3 to play f2-f4", NO,
                      @[@"e2e4", @"e7e5", @"b1c3", @"g8f6", @"f2f4", @"d7d5", @"f4e5", @"f6e4"],
                      @[
                        @"1. e4 — Claims the center.",
                        @"1... e5 — Symmetrical answer.",
                        @"2. Nc3 — Defends e4 while keeping the f-pawn free to advance!",
                        @"2... Nf6 — Black's principled main reply.",
                        @"3. f4 — The Vienna Gambit! Strikes at e5 and opens the f-file for attack.",
                        @"3... d5 — The only strong counter: striking back in the center immediately.",
                        @"4. fxe5 — Opens the f-file and forces Black's knight to move.",
                        @"4... Nxe4 — Dynamic tactical play with sharp chances for both sides."
                      ]),
            CKOpening(@"op_scandi", @"B01", @"Scandinavian Defense",
                      @"Immediate central clash on move one with clear structure", YES,
                      @[@"e2e4", @"d7d5", @"e4d5", @"d8d5", @"b1c3", @"d5a5", @"d2d4", @"g8f6", @"g1f3", @"c7c6"],
                      @[
                        @"1. e4 — White opens centrally.",
                        @"1... d5 — Immediately challenges White's e4 pawn on move one!",
                        @"2. exd5 — Best response, accepting the central trade.",
                        @"2... Qxd5 — Recaptures cleanly (2...Nf6 is also popular).",
                        @"3. Nc3 — Develops with tempo against the Black Queen.",
                        @"3... Qa5 — The classic safe retreat, pinning the c3 knight if White isn't careful.",
                        @"4. d4 — Claims central space.",
                        @"4... Nf6 — Develops smoothly and prepares ...Bf5.",
                        @"5. Nf3 — Standard development.",
                        @"5... c6 — Gives the Queen a retreat on c7 and builds a sturdy Caro-Kann-like pawn wall."
                      ]),
            CKOpening(@"op_sicilian_dragon", @"B70", @"Sicilian Dragon",
                      @"Razor-sharp fianchetto battle with opposite-side castling", YES,
                      @[@"e2e4", @"c7c5", @"g1f3", @"d7d6", @"d2d4", @"c5d4", @"f3d4", @"g8f6", @"b1c3", @"g7g6", @"c1e3", @"f8g7"],
                      @[
                        @"1. e4 — Opens lines for active kingside attack.",
                        @"1... c5 — Sicilian Defense: fights asymmetrically for d4.",
                        @"2. Nf3 — Prepares d2-d4.",
                        @"2... d6 — Controls e5 and prepares ...Nf6.",
                        @"3. d4 — Opens the center immediately.",
                        @"3... cxd4 — Trades a flank pawn for White's central d-pawn.",
                        @"4. Nxd4 — Centralizes the knight.",
                        @"4... Nf6 — Develops and hits e4.",
                        @"5. Nc3 — Defends e4 naturally.",
                        @"5... g6 — The Dragon! Black's pawn chain d6-e7-f7-g6-h7 resembles a dragon's tail.",
                        @"6. Be3 — Prepares Qd2, f3, and O-O-O for the ferocious Yugoslav Attack.",
                        @"6... Bg7 — The mighty Dragon Bishop slices down the entire h8-a1 diagonal toward White's queenside!"
                      ]),
            CKOpening(@"op_sicilian_sveshnikov", @"B33", @"Sicilian Sveshnikov",
                      @"Fearless dynamic counterattack trading structure for piece activity", YES,
                      @[@"e2e4", @"c7c5", @"g1f3", @"b8c6", @"d2d4", @"c5d4", @"f3d4", @"g8f6", @"b1c3", @"e7e5", @"d4b5", @"d7d6"],
                      @[
                        @"1. e4 — Claims central space.",
                        @"1... c5 — Sicilian Defense.",
                        @"2. Nf3 — Standard development.",
                        @"2... Nc6 — Controls d4 immediately.",
                        @"3. d4 — Open Sicilian.",
                        @"3... cxd4 — Asymmetric pawn trade.",
                        @"4. Nxd4 — Active central knight.",
                        @"4... Nf6 — Attacks e4.",
                        @"5. Nc3 — Defends e4.",
                        @"5... e5 — The Sveshnikov! Boldly kicks the knight despite creating a hole on d5.",
                        @"6. Ndb5 — Aims straight for the d6 square.",
                        @"6... d6 — Stops Nd6+ and prepares ...a6, ...b5, and explosive active piece play!"
                      ]),
            CKOpening(@"op_scotch", @"C45", @"Scotch Game",
                      @"Direct, open central combat championed by Garry Kasparov", NO,
                      @[@"e2e4", @"e7e5", @"g1f3", @"b8c6", @"d2d4", @"e5d4", @"f3d4", @"g8f6", @"d4c6", @"b7c6"],
                      @[
                        @"1. e4 — Stakes central space.",
                        @"1... e5 — Classical reply.",
                        @"2. Nf3 — Attacks e5.",
                        @"2... Nc6 — Defends e5.",
                        @"3. d4 — The Scotch! Opens the center immediately instead of slow Spanish maneuvering.",
                        @"3... exd4 — Virtually forced to avoid being overrun in the center.",
                        @"4. Nxd4 — Recaptures with central dominance.",
                        @"4... Nf6 — Main reply, counterattacking e4 right away.",
                        @"5. Nxc6 — Shatters Black's queenside pawn structure.",
                        @"5... bxc6 — Black gets open lines and active pieces in exchange for doubled c-pawns."
                      ]),
            CKOpening(@"op_evans", @"C51", @"Evans Gambit",
                      @"Romantic 19th-century pawn sacrifice for a blistering attack", NO,
                      @[@"e2e4", @"e7e5", @"g1f3", @"b8c6", @"f1c4", @"f8c5", @"b2b4", @"c5b4", @"c2c3", @"b4a5", @"d2d4", @"e5d4"],
                      @[
                        @"1. e4 — Opens for quick development.",
                        @"1... e5 — Classical response.",
                        @"2. Nf3 — Attacks e5.",
                        @"2... Nc6 — Defends e5.",
                        @"3. Bc4 — Aims at f7.",
                        @"3... Bc5 — Giuoco Piano.",
                        @"4. b4!! — The Evans Gambit! Sacrifices a flank pawn to gain massive tempos and build a crushing center.",
                        @"4... Bxb4 — Accepting the gambit.",
                        @"5. c3 — Attacks the bishop while preparing d2-d4 with tempo.",
                        @"5... Ba5 — The safest retreat, keeping pressure on c3.",
                        @"6. d4 — Seizes the entire center and opens every attacking line.",
                        @"6... exd4 — White castles next move with raging piece activity and open files!"
                      ]),
            CKOpening(@"op_kings_gambit", @"C30", @"King's Gambit",
                      @"Swashbuckling sacrifice of the f-pawn for f-file firepower", NO,
                      @[@"e2e4", @"e7e5", @"f2f4", @"e5f4", @"g1f3", @"g7g5", @"f1c4", @"f8g7", @"e1g1", @"d7d6"],
                      @[
                        @"1. e4 — Claims central space.",
                        @"1... e5 — Symmetrical answer.",
                        @"2. f4!? — The King's Gambit! Offers the f-pawn to deflect Black's e5 pawn and open the f-file.",
                        @"2... exf4 — Accepted! Black grabs the pawn and challenges White to prove compensation.",
                        @"3. Nf3 — Stops ...Qh4+ and develops rapidly.",
                        @"3... g5 — Defends the extra f4 pawn aggressively.",
                        @"4. Bc4 — Aims straight at f7 while preparing kingside castling.",
                        @"4... Bg7 — Reinforces the kingside and eyes the long diagonal.",
                        @"5. O-O — Brings the rook straight onto the semi-open f-file.",
                        @"5... d6 — Solidifies the center before White strikes with d2-d4 and c2-c3."
                      ]),
            CKOpening(@"op_nimzo", @"E20", @"Nimzo-Indian Defense",
                      @"Hypermodern mastery controlling e4 with piece pressure", YES,
                      @[@"d2d4", @"g8f6", @"c2c4", @"e7e6", @"b1c3", @"f8b4", @"e2e3", @"e8g8", @"f1d3", @"d7d5"],
                      @[
                        @"1. d4 — Classical central advance.",
                        @"1... Nf6 — Controls e4 flexibly.",
                        @"2. c4 — Gains queenside space.",
                        @"2... e6 — Opens the f8 bishop's diagonal.",
                        @"3. Nc3 — Threatens to build a massive center with e2-e4.",
                        @"3... Bb4! — The Nimzo-Indian! Pins the knight to stop e2-e4 and threatens to double White's c-pawns.",
                        @"4. e3 — Rubinstein System: calm, flexible development.",
                        @"4... O-O — King safety first.",
                        @"5. Bd3 — Develops smoothly toward kingside castling.",
                        @"5... d5 — Strikes the center at the ideal moment, leading to rich strategic play."
                      ]),
            CKOpening(@"op_slav", @"D10", @"Slav Defense",
                      @"Rock-solid fortress supporting d5 without trapping the c8 bishop", YES,
                      @[@"d2d4", @"d7d5", @"c2c4", @"c7c6", @"g1f3", @"g8f6", @"b1c3", @"d5c4", @"a2a4", @"c8f5"],
                      @[
                        @"1. d4 — Solid central stake.",
                        @"1... d5 — Meets d4 head-on.",
                        @"2. c4 — Queen's Gambit.",
                        @"2... c6 — The Slav! Defends d5 while keeping the light-squared c8 bishop completely free!",
                        @"3. Nf3 — Natural development.",
                        @"3... Nf6 — Controls e4 and reinforces d5.",
                        @"4. Nc3 — Adds pressure to d5.",
                        @"4... dxc4 — Mainline Slav: takes the pawn now that ...Bf5 is ready.",
                        @"5. a4 — Stops Black from keeping the pawn with ...b5.",
                        @"5... Bf5 — Develops the bishop OUTSIDE the pawn chain before playing ...e6!"
                      ]),
            CKOpening(@"op_catalan", @"E04", @"Catalan Opening",
                      @"Grandmaster positional squeeze combining d4-c4 with g3-Bg2", NO,
                      @[@"d2d4", @"g8f6", @"c2c4", @"e7e6", @"g2g3", @"d7d5", @"f1g2", @"d5c4", @"g1f3", @"f8e7"],
                      @[
                        @"1. d4 — Strategic central control.",
                        @"1... Nf6 — Flexible development.",
                        @"2. c4 — Expands on the queenside.",
                        @"2... e6 — Solid setup.",
                        @"3. g3 — The Catalan! Prepares a deadly kingside fianchetto.",
                        @"3... d5 — Claims central space.",
                        @"4. Bg2 — The Catalan Bishop exerts relentless long-term pressure down the h1-a8 diagonal!",
                        @"4... dxc4 — Open Catalan: accepts the gambit pawn to gain space.",
                        @"5. Nf3 — Ignores c4 temporarily—White will castle and recapture smoothly with Qc2 or Ne5.",
                        @"5... Be7 — Solid development preparing ...O-O and counterplay with ...c5."
                      ]),
            CKOpening(@"op_english", @"A20", @"English Opening",
                      @"Flexible flank opening controlling d5 from the c-file", NO,
                      @[@"c2c4", @"e7e5", @"b1c3", @"g8f6", @"g2g3", @"d7d5", @"c4d5", @"f6d5", @"f1g2", @"d5b6"],
                      @[
                        @"1. c4 — The English Opening! A Reversed Sicilian with an extra tempo, fighting for d5 immediately.",
                        @"1... e5 — Reversed Sicilian: Black claims central space.",
                        @"2. Nc3 — Increases control over the key d5 square.",
                        @"2... Nf6 — Develops and prepares ...d5.",
                        @"3. g3 — Prepares the powerful g2 fianchetto.",
                        @"3... d5 — Strikes the center early.",
                        @"4. cxd5 — Gains a 2-to-1 central pawn majority!",
                        @"4... Nxd5 — Active central knight.",
                        @"5. Bg2 — Pressures d5 and the entire long diagonal.",
                        @"5... Nb6 — Retreats calmly while keeping c4 and d5 in focus."
                      ]),
            CKOpening(@"op_grunfeld", @"D85", @"Grünfeld Defense",
                      @"Counterattacking masterpiece inviting White to overextend the center", YES,
                      @[@"d2d4", @"g8f6", @"c2c4", @"g7g6", @"b1c3", @"d7d5", @"c4d5", @"f6d5", @"e2e4", @"d5c3", @"b2c3", @"f8g7"],
                      @[
                        @"1. d4 — White claims the center.",
                        @"1... Nf6 — Flexible hypermodern start.",
                        @"2. c4 — Expands queenside.",
                        @"2... g6 — Prepares ...Bg7.",
                        @"3. Nc3 — Builds toward e2-e4.",
                        @"3... d5! — The Grünfeld Defense! Hands White a huge pawn center so Black can blow it apart with pieces!",
                        @"4. cxd5 — Exchange Variation: accepts the challenge.",
                        @"4... Nxd5 — Recaptures cleanly.",
                        @"5. e4 — White constructs a mighty central pawn wall.",
                        @"5... Nxc3 — Draws White's b-pawn to c3, creating a target on d4.",
                        @"6. bxc3 — Reinforces d4 and opens the b-file.",
                        @"6... Bg7 — Aims straight at d4, ready to strike with ...c5 on the very next turn!"
                      ])
        ];
    });
    return cached;
}

#pragma mark - Progress Persistence

+ (NSDictionary *)progressDict {
    NSDictionary *d = [[NSUserDefaults standardUserDefaults] dictionaryForKey:kCKLearnProgressKey];
    return [d isKindOfClass:[NSDictionary class]] ? d : @{};
}

+ (NSInteger)starsForLessonId:(NSString *)lessonId {
    if (lessonId.length == 0) return 0;
    NSNumber *n = [self progressDict][lessonId];
    return n ? MAX(0, MIN(3, [n integerValue])) : 0;
}

+ (void)saveStars:(NSInteger)stars forLessonId:(NSString *)lessonId {
    if (lessonId.length == 0) return;
    NSInteger clamped = MAX(1, MIN(3, stars));
    NSInteger existing = [self starsForLessonId:lessonId];
    if (clamped <= existing) return;
    NSMutableDictionary *m = [[self progressDict] mutableCopy];
    m[lessonId] = @(clamped);
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setObject:m forKey:kCKLearnProgressKey];
    [ud synchronize];
}

+ (NSInteger)completedLessonCount {
    NSInteger c = 0;
    for (CKLearnLesson *l in [self allLessons]) {
        if ([self starsForLessonId:l.lessonId] > 0) c++;
    }
    return c;
}

+ (NSInteger)totalStarsEarned {
    NSInteger s = 0;
    for (CKLearnLesson *l in [self allLessons]) {
        s += [self starsForLessonId:l.lessonId];
    }
    return s;
}

+ (NSInteger)totalStarsAvailable {
    return (NSInteger)[self allLessons].count * 3;
}

+ (NSInteger)bestCoordinateScore {
    return [[NSUserDefaults standardUserDefaults] integerForKey:kCKLearnCoordBestKey];
}

+ (void)saveBestCoordinateScore:(NSInteger)score {
    if (score > [self bestCoordinateScore]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        [ud setInteger:score forKey:kCKLearnCoordBestKey];
        [ud synchronize];
    }
}

@end
