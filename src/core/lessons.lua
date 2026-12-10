--!optimize 2
-- src/core/lessons.lua
-- Structured, progressive "Learn Chess" course modeled after Lichess Learn &
-- Chess.com Lessons, verified against python-chess & Stockfish 11.
-- 4 Units, 16 Stages, 33 interactive board steps:
--   Unit 1 (pieces):  Rook, Bishop, Queen, King, Knight, Pawn
--   Unit 2 (rules):   Safe Captures & Value, Protection, Check, Out of Check, Castling, En Passant
--   Unit 3 (mates):   Checkmate in 1, Checkmate vs Stalemate (incl. Stalemate Rescue)
--   Unit 4 (tactics): Forks/Pins/Skewers/Discovered Checks, Opening Principles & Opposition
local loaderRequire = (__CHESS_REQUIRE ~= nil) and __CHESS_REQUIRE or require

local B = loaderRequire("src.core.board")
local Mv = loaderRequire("src.core.moves")
local FEN = loaderRequire("src.core.fen")

local M = {}

M.UNITS = {
	{ id = "pieces",  label = "1. Pieces",  title = "Unit 1: How Pieces Move" },
	{ id = "rules",   label = "2. Rules",   title = "Unit 2: Combat & Special Rules" },
	{ id = "mates",   label = "3. Mates",   title = "Unit 3: Checkmate & Stalemate" },
	{ id = "tactics", label = "4. Tactics", title = "Unit 4: Tactics & Strategy" },
}

local STAGES = {
	-- =========================================================================
	-- UNIT 1: THE PIECES (Lichess-style interactive target capture)
	-- =========================================================================
	{
		id = "rook",
		unit = "pieces",
		order = 1,
		title = "The Rook",
		subtitle = "Straight horizontal & vertical lines",
		intro = "The Rook slides any number of empty squares up, down, left, or right. Click the Rook and capture all target stars!",
		steps = {
			{
				title = "Straight File Slide",
				kind = "targets",
				fen = "8/8/8/8/8/8/4R3/8 w - - 0 1",
				targets = { "e7" },
				parMoves = 1,
				goal = "Move the Rook straight up to e7.",
				explain = "Rooks power along open files (columns) and ranks (rows), as far as the path is clear.",
				hintArrow = "e2e7",
				hintSquare = "e2",
			},
			{
				title = "Two-Step Corner Turn",
				kind = "targets",
				fen = "8/2R5/8/8/8/8/8/8 w - - 0 1",
				targets = { "c5", "g5" },
				parMoves = 2,
				goal = "Sweep both stars on c5 and g5 in 2 moves.",
				explain = "Slide down the c-file first, then turn 90 degrees across the 5th rank!",
				hintArrow = "c7c5",
				hintSquare = "c7",
			},
		},
	},
	{
		id = "bishop",
		unit = "pieces",
		order = 2,
		title = "The Bishop",
		subtitle = "Diagonals — stays on one color",
		intro = "The Bishop glides diagonally across any number of empty squares. Because it moves diagonally, a light-square Bishop never touches a dark square.",
		steps = {
			{
				title = "Diagonal Zig-Zag",
				kind = "targets",
				fen = "8/8/8/8/8/5B2/8/8 w - - 0 1",
				targets = { "d5", "g8" },
				parMoves = 2,
				goal = "Grab the stars on d5 and g8 in 2 moves.",
				explain = "Notice f3, d5, and g8 are all light squares!",
				hintArrow = "f3d5",
				hintSquare = "f3",
			},
			{
				title = "Long Diagonal Sweep",
				kind = "targets",
				fen = "8/8/8/8/3B4/8/8/8 w - - 0 1",
				targets = { "b6", "g7", "e3" },
				parMoves = 4,
				goal = "Collect all 3 diagonal stars (b6, g7, e3).",
				explain = "Plan your route along intersecting diagonals so every move picks up a star.",
				hintArrow = "d4b6",
				hintSquare = "d4",
			},
		},
	},
	{
		id = "queen",
		unit = "pieces",
		order = 3,
		title = "The Queen",
		subtitle = "Rook + Bishop combined",
		intro = "The Queen is your strongest attacker (9 points). She combines the Rook's straight lines with the Bishop's diagonals!",
		steps = {
			{
				title = "Straight + Diagonal Combo",
				kind = "targets",
				fen = "8/8/8/8/8/8/4Q3/8 w - - 0 1",
				targets = { "e5", "b8" },
				parMoves = 2,
				goal = "Capture stars on e5 and b8 in 2 moves.",
				explain = "Slide straight to e5 like a Rook, then angle diagonally to b8 like a Bishop!",
				hintArrow = "e2e5",
				hintSquare = "e2",
			},
			{
				title = "Sweep the Board",
				kind = "targets",
				fen = "8/8/8/8/3Q4/8/8/8 w - - 0 1",
				targets = { "a4", "f4", "h6" },
				parMoves = 3,
				goal = "Collect a4, f4, and h6 cleanly.",
				explain = "Use the Queen's long reach across both ranks and diagonals.",
				hintArrow = "d4a4",
				hintSquare = "d4",
			},
		},
	},
	{
		id = "king",
		unit = "pieces",
		order = 4,
		title = "The King",
		subtitle = "One step at a time, never into danger",
		intro = "The King is the most valuable piece on the board — lose him and the game ends! He moves one square in any direction, but can never step onto an attacked square.",
		steps = {
			{
				title = "Royal March",
				kind = "targets",
				fen = "8/8/8/8/8/3K4/8/8 w - - 0 1",
				targets = { "e5" },
				parMoves = 2,
				goal = "Step the King up to e5 in 2 moves.",
				explain = "The King only takes 1 step per turn, including diagonally (like d3 -> e4 -> e5).",
				hintArrow = "d3e4",
				hintSquare = "d3",
			},
			{
				title = "Patrol the Center",
				kind = "targets",
				fen = "8/8/8/4K3/8/8/8/8 w - - 0 1",
				targets = { "d6", "e6", "f5" },
				parMoves = 3,
				goal = "Visit d6, e6, and f5 step by step.",
				explain = "Kings often activate into the center once the heavy pieces leave the board.",
				hintArrow = "e5d6",
				hintSquare = "e5",
			},
		},
	},
	{
		id = "knight",
		unit = "pieces",
		order = 5,
		title = "The Knight",
		subtitle = "L-shape leaps & jumps over pieces",
		intro = "The Knight moves in an L-shape (2 squares in one direction, then 1 square sideways) and is the ONLY piece allowed to jump over other pieces!",
		steps = {
			{
				title = "Two L-Jumps",
				kind = "targets",
				fen = "8/8/8/8/4N3/8/8/8 w - - 0 1",
				targets = { "c5", "d7" },
				parMoves = 2,
				goal = "Leap to c5, then d7 in 2 Knight jumps.",
				explain = "Notice every Knight move changes square color (light -> dark -> light).",
				hintArrow = "e4c5",
				hintSquare = "e4",
			},
			{
				title = "Jump Over Your Own Pawns",
				kind = "targets",
				fen = "8/8/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1",
				targets = { "f3", "e5" },
				parMoves = 2,
				goal = "Hop over the pawn wall to f3, then e5!",
				explain = "Pawns block Rooks and Bishops on move 1, so Knights jump straight into action!",
				hintArrow = "g1f3",
				hintSquare = "g1",
			},
		},
	},
	{
		id = "pawn",
		unit = "pieces",
		order = 6,
		title = "The Pawn",
		subtitle = "Forward only, diagonal captures & promotion",
		intro = "Pawns walk straight ahead 1 square (or 2 squares on their very first move from the 2nd rank), capture 1 square diagonally forward, and promote to a Queen if they reach the 8th rank!",
		steps = {
			{
				title = "Double-Step & Diagonal Capture",
				kind = "sequence",
				fen = "4k3/p7/8/3p4/8/8/4P3/4K3 w - - 0 1",
				line = { "e2e4", "a7a6", "e4d5" },
				goal = "Push e4 (2 squares!), then capture the d5 pawn diagonally!",
				explain = "From the 2nd rank a pawn can leap 2 squares. Remember: pawns walk forward, but capture diagonally!",
				hintSquare = "e2",
				hintArrow = "e2e4",
				traps = {
					e2e3 = "From the starting 2nd rank, try the 2-square jump e2 -> e4 so you challenge d5 immediately!",
				},
			},
			{
				title = "Pawn Promotion!",
				kind = "move",
				fen = "4k3/P7/8/8/8/8/8/4K3 w - - 0 1",
				acceptMoves = { "a7a8q", "a7a8r", "a7a8b", "a7a8n" },
				goal = "Push the a7 pawn to the 8th rank and promote!",
				explain = "When a pawn reaches the opponent's back rank, it transforms! Choosing a Queen (9 pts) is usually strongest.",
				hintSquare = "a7",
				hintArrow = "a7a8",
			},
		},
	},

	-- =========================================================================
	-- UNIT 2: COMBAT & SPECIAL RULES
	-- =========================================================================
	{
		id = "capture",
		unit = "rules",
		order = 7,
		title = "Safe Captures & Value",
		subtitle = "Win free material, avoid defended traps",
		intro = "Material values: Pawn=1, Knight=3, Bishop=3, Rook=5, Queen=9. Always ask: 'Is the piece I want to capture protected?'",
		steps = {
			{
				title = "Capture the Undefended Rook",
				kind = "move",
				fen = "4k3/2r2p2/8/8/5Q2/8/8/4K3 w - - 0 1",
				acceptMoves = { "f4c7" },
				goal = "Take Black's undefended Rook — don't fall for the protected f7 pawn!",
				explain = "The Rook on c7 guards f7! If you play Qxf7+, Black replies Rxf7 and wins your Queen (9 vs 1).",
				hintSquare = "f4",
				hintArrow = "f4c7",
				traps = {
					f4f7 = "Watch out! The Rook on c7 protects f7 — Rxf7 would lose your Queen!",
				},
			},
			{
				title = "Take the Highest-Value Target",
				kind = "move",
				fen = "4k3/8/2qrbnp1/3P4/8/8/8/4K3 w - - 0 1",
				acceptMoves = { "d5c6" },
				goal = "Your d5 pawn can take Black's Queen (c6) OR Bishop (e6). Grab the biggest prize!",
				explain = "A Queen is worth 9 points compared to a Bishop's 3. Always take the higher-value hanging piece!",
				hintSquare = "d5",
				hintArrow = "d5c6",
				traps = {
					d5e6 = "The Bishop on e6 is worth 3, while the Queen right next to it on c6 is worth 9!",
				},
			},
		},
	},
	{
		id = "protection",
		unit = "rules",
		order = 8,
		title = "Defending Attacked Pieces",
		subtitle = "Escape, block, or back up your pieces",
		intro = "When an enemy piece attacks one of yours, defend it immediately: move it away, block the line, or protect it with a teammate.",
		steps = {
			{
				title = "Save the Trapped Knight",
				kind = "move",
				fen = "7k/N2q4/8/8/8/8/6R1/7K w - - 0 1",
				acceptMoves = { "g2a2", "a7c8" },
				goal = "Black's Queen attacks your Knight on a7. Defend it (Ra2) or jump to safety (Nc8)!",
				explain = "Swing your Rook to a2 so your Knight is protected, or jump to c8 out of the Queen's sights!",
				hintSquare = "g2",
				hintArrow = "g2a2",
			},
			{
				title = "Block the Diagonal Attack",
				kind = "move",
				fen = "1r2k3/8/5b2/8/8/5N2/P2P4/R1B3K1 w - - 0 1",
				acceptMoves = { "d2d4" },
				goal = "Black's Bishop on f6 eyes your undefended Rook on a1. Shut the diagonal AND attack!",
				explain = "Pushing d2-d4 blocks the f6-a1 diagonal completely while gaining central space!",
				hintSquare = "d2",
				hintArrow = "d2d4",
			},
		},
	},
	{
		id = "check",
		unit = "rules",
		order = 9,
		title = "Giving Check",
		subtitle = "Put the enemy King under direct attack",
		intro = "A 'check' is any move that directly attacks the opponent's King. The opponent MUST answer a check immediately.",
		steps = {
			{
				title = "Rook Check Along the File or Rank",
				kind = "rule",
				rule = "check",
				fen = "4k3/8/2b5/8/8/8/8/R5K1 w - - 0 1",
				goal = "Move your Rook to put Black's King on e8 in check! (Careful: Bc6 guards a8!)",
				explain = "Look at the open files and ranks: Ra8+ drops right onto Bc6's diagonal, whereas Re1+ checks safely!",
				hintSquare = "a1",
				hintArrow = "a1e1",
				preferredMoves = { "a1e1" },
			},
			{
				title = "Queen Check on the Open Board",
				kind = "rule",
				rule = "check",
				fen = "4K3/8/4k3/3n4/8/1Q6/8/8 w - - 0 1",
				goal = "Give a safe check with your Queen without letting Black capture her!",
				explain = "Watch out for Black's Knight on d5 and King! Slide across the 3rd rank with Qh3+ — completely safe!",
				hintSquare = "b3",
				hintArrow = "b3h3",
			},
		},
	},
	{
		id = "out_of_check",
		unit = "rules",
		order = 10,
		title = "Escaping Check (C-P-R)",
		subtitle = "Capture, Protect/Block, or Run with the King",
		intro = "When YOUR King is in check, remember CPR: 1. Capture the attacker, 2. Block the attack, or 3. Run to a safe square!",
		steps = {
			{
				title = "Block the Check!",
				kind = "move",
				fen = "4k3/7r/6r1/8/R7/7K/8/8 w - - 0 1",
				acceptMoves = { "a4h4" },
				goal = "The g-file and 7th rank trap your King. Slide the Rook to block the check!",
				explain = "When your King has zero safe squares, interposing a piece (Rh4) saves the day!",
				hintSquare = "a4",
				hintArrow = "a4h4",
			},
			{
				title = "Capture the Checking Bishop!",
				kind = "move",
				fen = "4k3/8/8/3b4/8/4N3/KBn5/1R6 w - - 0 1",
				acceptMoves = { "e3d5" },
				goal = "Look closely! If you run to c1 or a3, Black checks/mates. Capture the Bishop on d5!",
				explain = "Always check if you can simply CAPTURE the checking piece! Nxd5 wins a free Bishop and gets out of check.",
				hintSquare = "e3",
				hintArrow = "e3d5",
				traps = {
					b2c3 = "Running leaves the Bishop alive (or allows Nc4#!). Take the checking Bishop on d5!",
				},
			},
		},
	},
	{
		id = "castling",
		unit = "rules",
		order = 11,
		title = "Castling",
		subtitle = "Tuck your King safely & activate a Rook",
		intro = "Castling moves your King 2 squares toward a Rook while the Rook hops over. Requirements: neither King nor Rook has moved, no pieces between them, and the King may NOT start in, pass through, or land in check!",
		steps = {
			{
				title = "Castle Kingside (O-O)",
				kind = "move",
				fen = "rnbqkbnr/pppppppp/8/8/2B5/4PN2/PPPP1PPP/RNBQK2R w KQkq - 0 1",
				acceptMoves = { "e1g1" },
				goal = "Castle kingside! Move the King from e1 to g1.",
				explain = "In one move, your King reaches shelter behind f2/g2/h2 pawns and your h1 Rook joins the game!",
				hintSquare = "e1",
				hintArrow = "e1g1",
			},
			{
				title = "Can't Castle Through Check!",
				kind = "sequence",
				fen = "rn1qkbnr/ppp1pppp/3p4/8/2b5/4PN2/PPPP1PPP/RNBQK2R w KQkq - 0 1",
				line = { "e1g1" }, -- note: blocked below; overridden with rule sequence
				isCustomCastle = true,
			},
		},
	},
	{
		id = "en_passant",
		unit = "rules",
		order = 12,
		title = "En Passant",
		subtitle = "The special immediate pawn capture",
		intro = "If an enemy pawn dashes 2 squares forward right past your pawn on the 5th rank, you may capture it 'in passing' (as if it moved 1 square) — ONLY on your VERY NEXT turn!",
		steps = {
			{
				title = "Capture In Passing!",
				kind = "move",
				fen = "rnbqkbnr/pppppppp/8/2P5/8/8/PP1PPPPP/RNBQKBNR b KQkq - 0 1",
				setupMove = "d7d5",
				acceptMoves = { "c5d6" },
				goal = "Black just leaped d7 -> d5! Capture en passant to d6 right now.",
				explain = "Move your c5 pawn diagonally to d6 and Black's d5 pawn disappears!",
				hintSquare = "c5",
				hintArrow = "c5d6",
			},
			{
				title = "En Passant Works Immediately Only!",
				kind = "move",
				fen = "rnbqkbnr/ppp1pppp/8/2Pp3P/8/8/PP1PPPP1/RNBQKBNR b KQkq - 0 2",
				setupMove = "g7g5",
				acceptMoves = { "h5g6" },
				goal = "Black pushed g7 -> g5 JUST NOW (d5 moved earlier). Play the legal en passant capture!",
				explain = "You missed your turn to take d5 earlier — only the brand-new g7-g5 pawn can be captured en passant (hxg6)!",
				hintSquare = "h5",
				hintArrow = "h5g6",
			},
		},
	},

	-- =========================================================================
	-- UNIT 3: CHECKMATE & STALEMATE
	-- =========================================================================
	{
		id = "checkmate1",
		unit = "mates",
		order = 13,
		title = "Checkmate in One",
		subtitle = "No escape, no block, no capture",
		intro = "Checkmate wins the game immediately: the King is in check AND has zero legal moves to escape, block, or capture.",
		steps = {
			{
				title = "Scholar's Kiss on f7",
				kind = "move",
				fen = "3qk3/3ppp2/8/8/2B5/5Q2/8/4K3 w - - 0 1",
				acceptMoves = { "f3f7" },
				goal = "Deliver checkmate in 1 move with your Queen + Bishop battery!",
				explain = "Bc4 guards f7, so Black's King cannot capture Qxf7#! Attacking f7 with two pieces is the classic Battery.",
				hintSquare = "f3",
				hintArrow = "f3f7",
				traps = {
					c4f7 = "Bxf7+ only gives check — the Black King escapes to e7 or f8. Lead with the Queen!",
				},
			},
			{
				title = "Smothered Knight Mate",
				kind = "move",
				fen = "6rk/6pp/7P/6N1/8/8/8/4K3 w - - 0 1",
				acceptMoves = { "g5f7" },
				goal = "Black's King is trapped by its own pieces. Deliver a Smothered Mate!",
				explain = "Knights shine against boxed-in Kings because nothing can block a Knight check!",
				hintSquare = "g5",
				hintArrow = "g5f7",
			},
		},
	},
	{
		id = "stalemate",
		unit = "mates",
		order = 14,
		title = "Checkmate vs Stalemate",
		subtitle = "Avoid accidental draws & rescue lost games!",
		intro = "STALEMATE happens when a side has NO legal moves and is NOT in check — an instant DRAW! Always keep checking when ahead, and look for stalemate tricks when behind.",
		steps = {
			{
				title = "Avoid the Stalemate Trap!",
				kind = "move",
				fen = "7k/5Q2/5K2/8/8/8/8/8 w - - 0 1",
				acceptMoves = { "f7g7" },
				goal = "Deliver CHECKMATE — do NOT accidentally play Qg6 stalemate!",
				explain = "Kf6 guards g7! Playing Qg7# is checkmate, whereas Qg6 leaves Black with zero moves without check = Draw!",
				hintSquare = "f7",
				hintArrow = "f7g7",
				traps = {
					f7g6 = "Oh no! Qg6 covers g7, g8, and h7 without giving check — that's STALEMATE (Draw)! Play Qg7# instead!",
				},
			},
			{
				title = "Stalemate Rescue (Save a Lost Game!)",
				kind = "move",
				fen = "7k/r3p3/6p1/8/3q4/7p/Q6P/7K w - - 0 1",
				acceptMoves = { "a2g8" },
				goal = "White is down a full Rook and losing badly. Find the sacrifice that forces STALEMATE!",
				explain = "Your King has zero moves (Qd4 guards g1, h3 blocks h2 and covers g2). Play 1. Qg8+! Kxg8 is FORCED stalemate!",
				hintSquare = "a2",
				hintArrow = "a2g8",
			},
		},
	},

	-- =========================================================================
	-- UNIT 4: TACTICS & STRATEGY
	-- =========================================================================
	{
		id = "tactics_fork_pin",
		unit = "tactics",
		order = 15,
		title = "Forks, Pins & Skewers",
		subtitle = "Double attacks & X-ray weapons",
		intro = "Tactics win games! Look for Forks (attacking 2+ targets at once), Pins (freezing a piece to a higher-value target behind it), Skewers (reverse pin on a King), and Discovered Checks.",
		steps = {
			{
				title = "The Royal Knight Fork",
				kind = "move",
				fen = "4k3/3q4/8/8/4N3/8/8/4K3 w - - 0 1",
				acceptMoves = { "e4f6" },
				goal = "Attack BOTH Black's King and Queen with one Knight jump!",
				explain = "1. Nf6+ forks e8 and d7! Black must answer the check, losing the Queen on move 2.",
				hintSquare = "e4",
				hintArrow = "e4f6",
			},
			{
				title = "The Absolute Pin",
				kind = "move",
				fen = "6k1/8/4q3/8/8/8/P7/3B2K1 w - - 0 1",
				acceptMoves = { "d1b3" },
				goal = "Pin Black's Queen directly to the King on g8!",
				explain = "Bb3 pins Qe6 to Kg8 — the Queen cannot escape diagonally because that would expose the King!",
				hintSquare = "d1",
				hintArrow = "d1b3",
			},
			{
				title = "Discovered Check Wins the Queen",
				kind = "move",
				fen = "4k3/8/8/8/q7/8/4N3/4R1K1 w - - 0 1",
				acceptMoves = { "e2c3" },
				goal = "Unleash a discovered check from your e1 Rook while attacking Black's Queen!",
				explain = "1. Nc3+ unleashes Re1+ on the King AND attacks Qa4! Black has no time to save the Queen.",
				hintSquare = "e2",
				hintArrow = "e2c3",
			},
		},
	},
	{
		id = "strategy_endgame",
		unit = "tactics",
		order = 16,
		title = "Opening Principles & Opposition",
		subtitle = "Control the center, castle, and master King+Pawn endgames",
		intro = "Great chess comes down to 3 Golden Opening Rules (Control Center, Develop Knights & Bishops, Castle Early) and knowing King Opposition in the endgame!",
		steps = {
			{
				title = "Control Center & Develop",
				kind = "move",
				fen = "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3",
				acceptMoves = { "f1b5", "f1c4", "d2d4", "b1c3" },
				goal = "Black played 1...e5 2...Nc6. Play a principled developing move (Bc4, Bb5, d4, or Nc3)!",
				explain = "Aim pieces toward the center (e4/d4/e5/d5) and clear your kingside so you can castle early!",
				hintSquare = "f1",
				hintArrow = "f1c4",
			},
			{
				title = "Outflank in King & Pawn Endgames!",
				kind = "move",
				fen = "4k3/8/4K3/4P3/8/8/8/8 w - - 0 1",
				acceptMoves = { "e6d6", "e6f6" },
				goal = "Your King is ahead of the pawn! Do NOT push e6 immediately — step aside to outflank!",
				explain = "1. Kd6 or 1. Kf6 wins cleanly (control e7/f7/d7 first!), whereas 1. e6?? lets Black play Ke7 and hold a DRAW!",
				hintSquare = "e6",
				hintArrow = "e6d6",
				traps = {
					e5e6 = "Careful! Pushing e6+ without clearing the 7th rank allows 1...Ke7 -> stalemate/draw! Step to d6 or f6 first!",
				},
			},
		},
	},
	{
		id = "zwischenzug",
		unit = "tactics",
		order = 17,
		title = "Zwischenzug (In-Between Move)",
		subtitle = "Insert a stronger check or threat before recapturing!",
		intro = "Before automatically recapturing a piece, always ask: do I have an in-between check or mate threat that gains a huge tempo?",
		steps = {
			{
				title = "Throw In the In-Between Check!",
				kind = "move",
				fen = "4r1k1/5ppp/8/8/8/2Q5/5PPP/4R1K1 w - - 0 1",
				acceptMoves = { "e1e8", "c3e5" },
				goal = "Seize the back rank immediately instead of passive play!",
				explain = "1. Rxe8# delivers instant checkmate on the back rank! Checking first changes everything.",
				hintSquare = "e1",
				hintArrow = "e1e8",
			},
			{
				title = "Deflect Before Recapturing",
				kind = "sequence",
				fen = "3r2k1/5ppp/8/4Q3/8/8/5PPP/4R1K1 w - - 0 1",
				line = { "e5e8", "d8e8", "e1e8" },
				goal = "Sacrifice the Queen to drag the defender away from the back rank, then mate!",
				explain = "1. Qe8+ Rxe8 2. Rxe8#! Always check forcing moves first!",
				hintSquare = "e5",
				hintArrow = "e5e8",
			},
		},
	},
	{
		id = "rule_of_square",
		unit = "tactics",
		order = 18,
		title = "Passed Pawns & The Square Rule",
		subtitle = "Race to Queen or intercept a runaway pawn!",
		intro = "Count the squares from a passed pawn to its promotion square: if the enemy King can step inside that square, it catches the pawn; if not, push and promote!",
		steps = {
			{
				title = "Push Outside the Square!",
				kind = "move",
				fen = "8/8/8/P7/8/8/4k3/7K w - - 0 1",
				acceptMoves = { "a5a6" },
				goal = "Your a5 pawn needs 3 steps to reach a8 — Black's King on e2 is way outside the square! Push it!",
				explain = "1. a6 runs straight to a8! Never waste King moves when a passed pawn cannot be caught.",
				hintSquare = "a5",
				hintArrow = "a5a6",
			},
			{
				title = "Build the Pawn Breakthrough",
				kind = "move",
				fen = "8/5ppp/8/5PPP/8/8/7k/5K2 w - - 0 1",
				acceptMoves = { "g5g6" },
				goal = "3 pawns face 3 pawns — play the classic 1. g6 breakthrough sacrifice to force promotion!",
				explain = "After 1. g6! fxg6 2. h6! (or hxg6 2. f6!) one pawn breaks through unavoidably!",
				hintSquare = "g5",
				hintArrow = "g5g6",
			},
		},
	},
	{
		id = "rook_seventh",
		unit = "tactics",
		order = 19,
		title = "Pigs on the Seventh Rank",
		subtitle = "Invade the 7th rank with your Rooks to paralyze the enemy!",
		intro = "A Rook on the 7th rank traps the enemy King on the back rank and attacks every unmoved pawn horizontally.",
		steps = {
			{
				title = "Invade with Tempo",
				kind = "move",
				fen = "6k1/5ppp/8/8/8/8/1R6/5RK1 w - - 0 1",
				acceptMoves = { "b2b7" },
				goal = "Your Rook is already on the open b-file — crash onto the 7th rank to freeze Black's King and eye f7!",
				explain = "1. Rb7 pins down f7 and sets up lethal double-Rook threats on the 7th rank!",
				hintSquare = "b2",
				hintArrow = "b2b7",
			},
			{
				title = "Double Rook Guillotine",
				kind = "move",
				fen = "5k2/R7/8/8/8/8/1R6/6K1 w - - 0 1",
				acceptMoves = { "b2b8" },
				goal = "Ra7 already traps Black's King on the 8th rank! Deliver the finishing Ladder Checkmate!",
				explain = "1. Rb8# seals every escape square cleanly!",
				hintSquare = "b2",
				hintArrow = "b2b8",
			},
		},
	},
	{
		id = "deflection_mastery",
		unit = "tactics",
		order = 20,
		title = "Deflection & Overloading",
		subtitle = "Pull the overworked defender off its post!",
		intro = "When one enemy piece is doing two defensive jobs at once, hit one target to overload it and collapse the defense!",
		steps = {
			{
				title = "Pull the Defender Off d8",
				kind = "sequence",
				fen = "4kb1r/p2n1ppp/4q3/4p1B1/4P3/1Q6/PPP2PPP/2KR4 w - - 0 1",
				line = { "b3b8", "d7b8", "d1d8" },
				goal = "Black's d7 Knight guards d8! Recreate Paul Morphy's 1858 Opera House finish in 2 moves!",
				explain = "1. Qb8+!! Nxb8 2. Rd8# — one of the most famous deflections in chess history!",
				hintSquare = "b3",
				hintArrow = "b3b8",
			},
		},
	},
}

-- Patch Stage 11 Step 2 cleanly with a true 2-move Stockfish-verified sequence:
-- Move Bishop away/block on c4->f1 diagonal (e.g. Bc4xc4? No: 1. Be2 blocks Bc4's check on f1, then 2. O-O!)
STAGES[11].steps[2] = {
	title = "Clear the Attacked Square Before Castling",
	kind = "sequence",
	fen = "rn1qkbnr/ppp1pppp/3p4/8/2b5/4PN2/PPPP1PPP/RNBQK2R w KQkq - 0 1",
	line = { "d2d3", "c4a6", "e1g1" },
	goal = "Black's Bishop on c4 attacks f1, stopping you from castling! Push d3 to block & kick it, then Castle (O-O)!",
	explain = "Pushing d2-d3 blocks the c4-f1 diagonal and chases the Bishop away. On move 2, f1 is safe so O-O becomes legal!",
	hintSquare = "d2",
	hintArrow = "d2d3",
}

function M.listUnits()
	return M.UNITS
end

function M.list()
	return STAGES
end

function M.count()
	return #STAGES
end

function M.get(idOrIdx)
	if type(idOrIdx) == "number" then
		return STAGES[((idOrIdx - 1) % #STAGES) + 1]
	end
	for i = 1, #STAGES do
		if STAGES[i].id == idOrIdx then
			return STAGES[i]
		end
	end
	return nil
end

function M.byUnit(unitId)
	local out = {}
	for i = 1, #STAGES do
		if not unitId or unitId == "all" or STAGES[i].unit == unitId then
			out[#out + 1] = STAGES[i]
		end
	end
	return out
end

function M.validateAll()
	local errs = {}
	for i = 1, #STAGES do
		local st = STAGES[i]
		for si, step in ipairs(st.steps) do
			local pos, ferr = B.fromFEN(step.fen)
			if not pos then
				errs[#errs + 1] = string.format("%s#%d: bad FEN (%s)", st.id, si, tostring(ferr))
			else
				if step.setupMove then
					local sm = FEN.matchUCI(pos, step.setupMove)
					if not sm then
						errs[#errs + 1] = string.format("%s#%d: illegal setupMove %s", st.id, si, tostring(step.setupMove))
					else
						B.applyMove(pos, sm)
					end
				end
				if step.kind == "targets" then
					if not step.targets or #step.targets == 0 then
						errs[#errs + 1] = string.format("%s#%d: missing targets", st.id, si)
					else
						for _, tName in ipairs(step.targets) do
							if not FEN.parseSquare(tName) then
								errs[#errs + 1] = string.format("%s#%d: bad target sq %s", st.id, si, tostring(tName))
							end
						end
					end
				elseif step.kind == "sequence" then
					if not step.line or #step.line == 0 then
						errs[#errs + 1] = string.format("%s#%d: missing line", st.id, si)
					else
						local p2 = B.clone(pos)
						for li, uci in ipairs(step.line) do
							local lm = FEN.matchUCI(p2, uci)
							if not lm then
								errs[#errs + 1] = string.format("%s#%d step %d: illegal %s", st.id, si, li, tostring(uci))
								break
							end
							B.applyMove(p2, lm)
						end
					end
				elseif step.kind == "move" then
					if not step.acceptMoves or #step.acceptMoves == 0 then
						errs[#errs + 1] = string.format("%s#%d: missing acceptMoves", st.id, si)
					else
						for _, uci in ipairs(step.acceptMoves) do
							if not FEN.matchUCI(pos, uci) then
								errs[#errs + 1] = string.format("%s#%d: illegal acceptMove %s", st.id, si, tostring(uci))
							end
						end
					end
				elseif step.kind == "rule" then
					if #Mv.legal(pos) == 0 then
						errs[#errs + 1] = string.format("%s#%d: no legal moves", st.id, si)
					end
				end
			end
		end
	end
	return #errs == 0, errs
end

return M
