--!optimize 2
-- src/core/openings.lua
-- ECO Opening & Gambit detector (transposition-aware via 3-field FEN prefix).
-- Recognizes mainlines, sidelines, defenses, traps, and gambits as moves are
-- played or reviewed, matching Lichess / Chess.com style opening banners.
local B = require("src.core.board")
local Mv = require("src.core.moves")

local M = {}

local function prefixOf(pos)
	local full = B.toFEN(pos)
	local b, s, c = full:match("^(%S+)%s+(%S+)%s+(%S+)")
	if not b then return full end
	return b .. " " .. s .. " " .. c
end

-- Build the FEN-keyed lookup table lazily once by replaying UCI sequences from startpos.
-- 3-field FEN prefix keys let transpositions resolve automatically regardless of move order.
local RAW_LINES = {
	-- =========================================================================
	-- 1. e4 e5 Open Games, Traps & Sharp Gambits (C20-C99)
	-- =========================================================================
	{ "C20", "King's Pawn Opening", "e2e4" },
	{ "C20", "King's Pawn: Open Game", "e2e4 e7e5" },
	{ "C20", "Wayward Queen Attack", "e2e4 e7e5 d1h5" },
	{ "C20", "Kiddie Countergambit (Scholars Trap)", "e2e4 e7e5 d1h5 g8f6" },
	{ "C20", "Napoleon Opening", "e2e4 e7e5 d1f3" },
	{ "C20", "Bongcloud Attack", "e2e4 e7e5 e1e2" },
	{ "C20", "King's Pawn: Alapin's Opening", "e2e4 e7e5 g1e2" },
	{ "C20", "Portuguese Opening", "e2e4 e7e5 f1b5" },
	{ "C21", "Center Game", "e2e4 e7e5 d2d4 e5d4" },
	{ "C21", "Danish Gambit", "e2e4 e7e5 d2d4 e5d4 c2c3" },
	{ "C21", "Danish Gambit Accepted", "e2e4 e7e5 d2d4 e5d4 c2c3 d4c3 f1c4" },
	{ "C21", "Danish Gambit: Double Gambit", "e2e4 e7e5 d2d4 e5d4 c2c3 d4c3 f1c4 c3b2 c1b2" },
	{ "C21", "Danish Gambit: Sorensen Defense", "e2e4 e7e5 d2d4 e5d4 c2c3 d7d5" },
	{ "C22", "Center Game: Paulsen Attack", "e2e4 e7e5 d2d4 e5d4 d1d4 b8c6" },
	{ "C22", "Center Game: Hall Variation", "e2e4 e7e5 d2d4 e5d4 d1d4 b8c6 d4e3" },
	{ "C23", "Bishop's Opening", "e2e4 e7e5 f1c4" },
	{ "C23", "Bishop's Opening: Calabrese Countergambit", "e2e4 e7e5 f1c4 f7f5" },
	{ "C23", "Bishop's Opening: Lewis Gambit", "e2e4 e7e5 f1c4 f8c5 d2d4" },
	{ "C23", "Bishop's Opening: Four Pawns Gambit", "e2e4 e7e5 f1c4 f8c5 b2b4 c5b4 f2f4" },
	{ "C24", "Bishop's Opening: Berlin Defense", "e2e4 e7e5 f1c4 g8f6" },
	{ "C24", "Bishop's Opening: Ponziani-Urusov Gambit", "e2e4 e7e5 f1c4 g8f6 d2d4" },
	{ "C24", "Bishop's Opening: Urusov Gambit", "e2e4 e7e5 f1c4 g8f6 d2d4 e5d4 g1f3" },
	{ "C25", "Vienna Game", "e2e4 e7e5 b1c3" },
	{ "C25", "Vienna Game: Max Lange Defense", "e2e4 e7e5 b1c3 b8c6" },
	{ "C25", "Vienna: Hamppe-Allgaier Gambit", "e2e4 e7e5 b1c3 b8c6 f2f4 e5f4 g1f3 g7g5 h2h4 g5g4 f3g5" },
	{ "C25", "Vienna: Pierce Gambit", "e2e4 e7e5 b1c3 b8c6 f2f4 e5f4 g1f3 g7g5 d2d4" },
	{ "C25", "Vienna: Fyfe Gambit", "e2e4 e7e5 b1c3 b8c6 d2d4" },
	{ "C26", "Vienna Game: Falkbeer Variation", "e2e4 e7e5 b1c3 g8f6" },
	{ "C27", "Vienna: Frankenstein-Dracula Variation", "e2e4 e7e5 b1c3 g8f6 f1c4 f6e4" },
	{ "C28", "Vienna: Copycat / Stanley Variation", "e2e4 e7e5 b1c3 g8f6 f1c4 b8c6" },
	{ "C29", "Vienna Gambit", "e2e4 e7e5 b1c3 g8f6 f2f4" },
	{ "C29", "Vienna Gambit: Breyer / Mainline", "e2e4 e7e5 b1c3 g8f6 f2f4 d7d5" },

	-- King's Gambit
	{ "C30", "King's Gambit", "e2e4 e7e5 f2f4" },
	{ "C30", "King's Gambit Declined: Classical", "e2e4 e7e5 f2f4 f8c5" },
	{ "C30", "King's Gambit: Keene's Defense", "e2e4 e7e5 f2f4 d8h4 g2g3 h4e7" },
	{ "C31", "King's Gambit: Falkbeer Countergambit", "e2e4 e7e5 f2f4 d7d5" },
	{ "C31", "Falkbeer: Nimzowitsch-Marshall Countergambit", "e2e4 e7e5 f2f4 d7d5 e4d5 c7c6" },
	{ "C33", "King's Gambit Accepted", "e2e4 e7e5 f2f4 e5f4" },
	{ "C33", "King's Gambit: Bishop's Gambit", "e2e4 e7e5 f2f4 e5f4 f1c4" },
	{ "C33", "King's Gambit: Breyer Gambit", "e2e4 e7e5 f2f4 e5f4 d1f3" },
	{ "C33", "King's Gambit: Orsini Gambit", "e2e4 e7e5 f2f4 e5f4 b2b3" },
	{ "C34", "King's Gambit: King's Knight Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3" },
	{ "C35", "King's Gambit: Cunningham Defense", "e2e4 e7e5 f2f4 e5f4 g1f3 f8e7" },
	{ "C36", "King's Gambit: Abbazia Defense", "e2e4 e7e5 f2f4 e5f4 g1f3 d7d5" },
	{ "C37", "King's Gambit: Quaade Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 b1c3" },
	{ "C37", "King's Gambit: Muzio Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 f1c4 g5g4 e1g1" },
	{ "C38", "King's Gambit: Philidor Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 f1c4 f8g7" },
	{ "C39", "King's Gambit: Allgaier Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 h2h4 g5g4 f3g5" },
	{ "C39", "King's Gambit: Kieseritzky Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 h2h4 g5g4 f3e5" },

	-- King's Knight, Philidor, Petrov, Ponziani, Scotch
	{ "C40", "King's Knight Opening", "e2e4 e7e5 g1f3" },
	{ "C40", "Elephant Gambit", "e2e4 e7e5 g1f3 d7d5" },
	{ "C40", "Elephant Gambit: Wasp / Paulsen", "e2e4 e7e5 g1f3 d7d5 e4d5 d8d5" },
	{ "C40", "Latvian Gambit", "e2e4 e7e5 g1f3 f7f5" },
	{ "C40", "Latvian Gambit: Greco / Corkscrew", "e2e4 e7e5 g1f3 f7f5 f3e5" },
	{ "C40", "Damiano Defense", "e2e4 e7e5 g1f3 f7f6" },
	{ "C40", "Gunderam / Brazilian Defense", "e2e4 e7e5 g1f3 d8e7" },
	{ "C41", "Philidor Defense", "e2e4 e7e5 g1f3 d7d6" },
	{ "C41", "Philidor Countergambit", "e2e4 e7e5 g1f3 d7d6 d2d4 f7f5" },
	{ "C41", "Philidor: Legal Trap Line", "e2e4 e7e5 g1f3 d7d6 f1c4 c8g4 b1c3 g7g6 f3e5" },
	{ "C42", "Petrov's Defense", "e2e4 e7e5 g1f3 g8f6" },
	{ "C42", "Petrov: Cochrane Gambit", "e2e4 e7e5 g1f3 g8f6 f3e5 d7d6 e5f7" },
	{ "C42", "Petrov: Stafford Gambit", "e2e4 e7e5 g1f3 g8f6 f3e5 b8c6" },
	{ "C42", "Petrov: Stafford Gambit Accepted", "e2e4 e7e5 g1f3 g8f6 f3e5 b8c6 e5c6 d7c6" },
	{ "C43", "Petrov: Modern / Steinitz Attack", "e2e4 e7e5 g1f3 g8f6 d2d4" },
	{ "C44", "Ponziani Opening", "e2e4 e7e5 g1f3 b8c6 c2c3" },
	{ "C44", "Ponziani: Steinitz Countergambit", "e2e4 e7e5 g1f3 b8c6 c2c3 f7f5" },
	{ "C44", "Irish Gambit (Chicago Gambit)", "e2e4 e7e5 g1f3 b8c6 f3e5" },
	{ "C44", "Scotch Game", "e2e4 e7e5 g1f3 b8c6 d2d4" },
	{ "C44", "Scotch Gambit", "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f1c4" },
	{ "C44", "Goring Gambit", "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 c2c3" },
	{ "C45", "Scotch Game: Classical", "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4 f8c5" },
	{ "C45", "Scotch Game: Schmidt / Mieses", "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4 g8f6" },
	{ "C46", "Three Knights Opening", "e2e4 e7e5 g1f3 b8c6 b1c3" },
	{ "C47", "Four Knights Game", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6" },
	{ "C47", "Halloween Gambit", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f3e5" },
	{ "C47", "Scotch Four Knights", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 d2d4" },
	{ "C48", "Four Knights: Spanish Variation", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f1b5" },
	{ "C48", "Four Knights: Rubinstein Countergambit", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f1b5 c6d4" },

	-- Italian Game & Gambits
	{ "C50", "Italian Game", "e2e4 e7e5 g1f3 b8c6 f1c4" },
	{ "C50", "Italian: Rousseau Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 f7f5" },
	{ "C50", "Italian: Blackburne Shilling Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 c6d4" },
	{ "C50", "Italian: Hungarian Defense", "e2e4 e7e5 g1f3 b8c6 f1c4 f8e7" },
	{ "C50", "Italian: Jerome Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c4f7" },
	{ "C51", "Italian: Evans Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4" },
	{ "C52", "Italian: Evans Gambit Accepted", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4 c5b4 c2c3" },
	{ "C53", "Italian: Giuoco Piano", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5" },
	{ "C54", "Italian: Giuoco Pianissimo", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3 g8f6 d2d3" },
	{ "C55", "Italian: Two Knights Defense", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6" },
	{ "C56", "Italian: Scotch Gambit (Two Knights)", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 d2d4 e5d4" },
	{ "C56", "Italian: Nakhmanson Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 d2d4 e5d4 e1g1 f6e4 b1c3" },
	{ "C57", "Two Knights: Knight Attack (Ng5)", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5" },
	{ "C57", "Two Knights: Traxler Counterattack", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 f8c5" },
	{ "C57", "Two Knights: Fried Liver Attack", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 d7d5 e4d5 f6d5 g5f7" },
	{ "C57", "Two Knights: Lolli Attack", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 d7d5 e4d5 f6d5 d2d4" },
	{ "C58", "Two Knights: Polerio Defense", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 d7d5 e4d5 c6a5" },

	-- Ruy Lopez
	{ "C60", "Ruy Lopez (Spanish Opening)", "e2e4 e7e5 g1f3 b8c6 f1b5" },
	{ "C60", "Ruy Lopez: Cozio Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 g8e7" },
	{ "C61", "Ruy Lopez: Bird's Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 c6d4" },
	{ "C62", "Ruy Lopez: Steinitz Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 d7d6" },
	{ "C63", "Ruy Lopez: Schliemann / Jaenisch Gambit", "e2e4 e7e5 g1f3 b8c6 f1b5 f7f5" },
	{ "C64", "Ruy Lopez: Classical (Cordel)", "e2e4 e7e5 g1f3 b8c6 f1b5 f8c5" },
	{ "C65", "Ruy Lopez: Berlin Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 g8f6" },
	{ "C65", "Ruy Lopez: Fishing Pole Trap", "e2e4 e7e5 g1f3 b8c6 f1b5 g8f6 e1g1 f6g4" },
	{ "C68", "Ruy Lopez: Exchange Variation", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5c6" },
	{ "C70", "Ruy Lopez: Morphy Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4" },
	{ "C78", "Ruy Lopez: Archangel / Closed", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1" },
	{ "C80", "Ruy Lopez: Open Variation", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f6e4" },
	{ "C89", "Ruy Lopez: Marshall Attack", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 e8g8 c2c3 d7d5" },

	-- =========================================================================
	-- Caro-Kann Defense & Sharp Gambits (B10-B19) — incl. Alien & Martian!
	-- =========================================================================
	{ "B10", "Caro-Kann Defense", "e2e4 c7c6" },
	{ "B10", "Caro-Kann: Hillbilly Attack", "e2e4 c7c6 f1c4" },
	{ "B10", "Caro-Kann: Two Knights Attack", "e2e4 c7c6 g1f3 d7d5 b1c3" },
	{ "B12", "Caro-Kann: Advance Variation", "e2e4 c7c6 d2d4 d7d5 e4e5" },
	{ "B12", "Caro-Kann: Advance Tal Variation", "e2e4 c7c6 d2d4 d7d5 e4e5 c8f5 h2h4" },
	{ "B12", "Caro-Kann: Fantasy Variation", "e2e4 c7c6 d2d4 d7d5 f2f3" },
	{ "B12", "Caro-Kann: Rasa-Studier Gambit", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 f2f3" },
	{ "B13", "Caro-Kann: Exchange Variation", "e2e4 c7c6 d2d4 d7d5 e4d5 c6d5" },
	{ "B14", "Caro-Kann: Panov-Botvinnik Attack", "e2e4 c7c6 d2d4 d7d5 e4d5 c6d5 c2c4" },
	{ "B15", "Caro-Kann: Main / Tartakower Setup", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6" },
	{ "B15", "Caro-Kann: Tartakower Variation", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4f6 e7f6" },
	{ "B15", "Caro-Kann: Forgacs / Gurgenidze", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4g5" },
	{ "B15", "Caro-Kann: Alien Gambit", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4g5 h7h6 g5f7" },
	{ "B15", "Caro-Kann: Alien Gambit Accepted", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4g5 h7h6 g5f7 e8f7 g1f3" },
	{ "B15", "Caro-Kann: Martian Gambit", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5 e4g5 f5g6 g1f3 h7h6 g5e6" },
	{ "B17", "Caro-Kann: Karpov Variation", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 b8d7" },
	{ "B18", "Caro-Kann: Classical Variation", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5" },

	-- =========================================================================
	-- Sicilian Defense & Gambits (B20-B99)
	-- =========================================================================
	{ "B20", "Sicilian Defense", "e2e4 c7c5" },
	{ "B20", "Sicilian: Wing Gambit", "e2e4 c7c5 b2b4" },
	{ "B20", "Sicilian: Bowdler Attack", "e2e4 c7c5 f1c4" },
	{ "B20", "Sicilian: Mengarini / Portsmouth Gambit", "e2e4 c7c5 g1f3 b8c6 b2b4" },
	{ "B21", "Sicilian: Smith-Morra Gambit", "e2e4 c7c5 d2d4 c5d4 c2c3" },
	{ "B21", "Sicilian: Smith-Morra Gambit Accepted", "e2e4 c7c5 d2d4 c5d4 c2c3 d4c3 b1c3" },
	{ "B21", "Sicilian: Smith-Morra Siberian Trap", "e2e4 c7c5 d2d4 c5d4 c2c3 d4c3 b1c3 b8c6 g1f3 e7e6 f1c4 g8f6 e1g1 d8c7 d1e2 f6g4" },
	{ "B21", "Sicilian: Grand Prix Attack", "e2e4 c7c5 b1c3 b8c6 f2f4" },
	{ "B22", "Sicilian: Alapin Variation", "e2e4 c7c5 c2c3" },
	{ "B23", "Sicilian: Closed Variation", "e2e4 c7c5 b1c3" },
	{ "B27", "Sicilian: Hyperaccelerated Dragon", "e2e4 c7c5 g1f3 g7g6" },
	{ "B30", "Sicilian: Rossolimo Variation", "e2e4 c7c5 g1f3 b8c6 f1b5" },
	{ "B32", "Sicilian: Open", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4" },
	{ "B32", "Sicilian: Kalashnikov Variation", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 e7e5 d4b5 d7d6" },
	{ "B33", "Sicilian: Sveshnikov Variation", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g8f6 b1c3 e7e5" },
	{ "B35", "Sicilian: Accelerated Dragon", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g7g6" },
	{ "B40", "Sicilian: Pin / Paulsen", "e2e4 c7c5 g1f3 e7e6" },
	{ "B41", "Sicilian: Kan Variation", "e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 a7a6" },
	{ "B44", "Sicilian: Taimanov Variation", "e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 b8c6" },
	{ "B50", "Sicilian: Modern", "e2e4 c7c5 g1f3 d7d6" },
	{ "B51", "Sicilian: Moscow Variation", "e2e4 c7c5 g1f3 d7d6 f1b5" },
	{ "B56", "Sicilian: Classical", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 b8c6" },
	{ "B70", "Sicilian: Dragon Variation", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 g7g6" },
	{ "B76", "Sicilian: Dragon Yugoslav Attack", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 g7g6 c1e3 f8g7 f2f3" },
	{ "B80", "Sicilian: Scheveningen Variation", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 e7e6" },
	{ "B90", "Sicilian: Najdorf Variation", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6" },
	{ "B96", "Sicilian: Najdorf Bg5", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6 c1g5" },
	{ "B97", "Sicilian: Najdorf Poisoned Pawn", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6 c1g5 e7e6 f2f4 d8b6" },

	-- =========================================================================
	-- French, Scandinavian, Alekhine, Pirc & Uncommon 1. e4 (B00-C19)
	-- =========================================================================
	{ "C00", "French Defense", "e2e4 e7e6" },
	{ "C00", "French Defense", "e2e4 e7e6 d2d4 d7d5" },
	{ "C00", "French: Wing Gambit", "e2e4 e7e6 g1f3 d7d5 e4e5 c7c5 b2b4" },
	{ "C01", "French: Exchange Variation", "e2e4 e7e6 d2d4 d7d5 e4d5" },
	{ "C02", "French: Advance Variation", "e2e4 e7e6 d2d4 d7d5 e4e5" },
	{ "C02", "French: Advance Milner-Barry Gambit", "e2e4 e7e6 d2d4 d7d5 e4e5 c7c5 c2c3 b8c6 g1f3 d8b6 f1d3" },
	{ "C02", "French: Nimzowitsch / Orthoschnapp Gambit", "e2e4 e7e6 d2d4 d7d5 e4e5 c7c5 d1g4" },
	{ "C03", "French: Tarrasch Variation", "e2e4 e7e6 d2d4 d7d5 b1d2" },
	{ "C10", "French: Rubinstein Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 d5e4" },
	{ "C11", "French: Classical Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6" },
	{ "C11", "French: Burn Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6 c1g5 d5e4" },
	{ "C12", "French: MacCutcheon Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6 c1g5 f8b4" },
	{ "C13", "French: Chatard-Alekhine Attack", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6 c1g5 f8e7 e4e5 f6d7 h2h4" },
	{ "C15", "French: Winawer Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 f8b4" },
	{ "C18", "French: Winawer Poisoned Pawn", "e2e4 e7e6 d2d4 d7d5 b1c3 f8b4 e4e5 c7c5 a2a3 b4c3 b2c3 g8e7 d1g4" },
	{ "B01", "Scandinavian Defense", "e2e4 d7d5" },
	{ "B01", "Scandinavian: Modern / Marshall", "e2e4 d7d5 e4d5 g8f6" },
	{ "B01", "Scandinavian: Icelandic-Palme Gambit", "e2e4 d7d5 e4d5 g8f6 c2c4 e7e6" },
	{ "B01", "Scandinavian: Portuguese Gambit", "e2e4 d7d5 e4d5 g8f6 d2d4 c8g4" },
	{ "B01", "Scandinavian: Mieses-Kotroc", "e2e4 d7d5 e4d5 d8d5 b1c3 d5a5" },
	{ "B02", "Alekhine's Defense", "e2e4 g8f6" },
	{ "B03", "Alekhine: Four Pawns Attack", "e2e4 g8f6 e4e5 f6d5 d2d4 d7d6 c2c4 d5b6 f2f4" },
	{ "B06", "Modern Defense", "e2e4 g7g6" },
	{ "B07", "Pirc Defense", "e2e4 d7d6 d2d4 g8f6 b1c3" },
	{ "B09", "Pirc: Austrian Attack", "e2e4 d7d6 d2d4 g8f6 b1c3 g7g6 f2f4" },
	{ "B00", "Nimzowitsch Defense", "e2e4 b8c6" },
	{ "B00", "Colorado Gambit", "e2e4 b8c6 g1f3 f7f5" },
	{ "B00", "Owen's Defense", "e2e4 b7b6" },
	{ "B00", "St. George Defense", "e2e4 a7a6" },

	-- =========================================================================
	-- 1. d4 Closed, Semi-Closed & Gambits (A40-A99, D00-E99)
	-- =========================================================================
	{ "A40", "Queen's Pawn Opening", "d2d4" },
	{ "A40", "Englund Gambit", "d2d4 e7e5" },
	{ "A40", "Englund Gambit: Hartlaub / Felbecker", "d2d4 e7e5 d4e5 b8c6 g1f3 d8e7" },
	{ "A40", "Englund Gambit: Soller Gambit", "d2d4 e7e5 d4e5 f7f6" },
	{ "A40", "Englund Gambit: Charlick", "d2d4 e7e5 d4e5 d7d6" },
	{ "D00", "Queen's Pawn: Symmetrical", "d2d4 d7d5" },
	{ "D00", "Blackmar-Diemer Gambit", "d2d4 d7d5 e2e4" },
	{ "D00", "Blackmar-Diemer: Ryder Gambit", "d2d4 d7d5 e2e4 d5e4 b1c3 g8f6 f2f3 e4f3 d1f3" },
	{ "D01", "Richter-Veresov Attack", "d2d4 d7d5 b1c3 g8f6 c1g5" },
	{ "D01", "Jobava London System", "d2d4 d7d5 b1c3 g8f6 c1f4" },
	{ "D02", "London System", "d2d4 d7d5 g1f3 g8f6 c1f4" },
	{ "D02", "London System (Bf4)", "d2d4 d7d5 c1f4" },
	{ "D04", "Colle System", "d2d4 d7d5 g1f3 g8f6 e2e3" },
	{ "D00", "Stonewall Attack", "d2d4 d7d5 e2e3 g8f6 f1d3 c7c5 c2c3 b8c6 f2f4" },
	{ "D06", "Queen's Gambit", "d2d4 d7d5 c2c4" },
	{ "D07", "Queen's Gambit: Chigorin Defense", "d2d4 d7d5 c2c4 b8c6" },
	{ "D08", "Albin Countergambit", "d2d4 d7d5 c2c4 e7e5" },
	{ "D08", "Albin Countergambit: Lasker Trap Line", "d2d4 d7d5 c2c4 e7e5 d4e5 d5d4 e2e3" },
	{ "D10", "Slav Defense", "d2d4 d7d5 c2c4 c7c6" },
	{ "D10", "Slav: Diemer / Winawer Countergambit", "d2d4 d7d5 c2c4 c7c6 b1c3 e7e5" },
	{ "D15", "Slav: Geller Gambit", "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 d5c4 e2e4" },
	{ "D20", "Queen's Gambit Accepted", "d2d4 d7d5 c2c4 d5c4" },
	{ "D30", "Queen's Gambit Declined", "d2d4 d7d5 c2c4 e7e6" },
	{ "D31", "Semi-Slav: Marshall Gambit", "d2d4 d7d5 c2c4 c7c6 b1c3 e7e6 e2e4" },
	{ "D32", "Tarrasch Defense", "d2d4 d7d5 c2c4 e7e6 b1c3 c7c5" },
	{ "D32", "Tarrasch: Von Hennig-Schara Gambit", "d2d4 d7d5 c2c4 e7e6 b1c3 c7c5 c4d5 c5d4" },
	{ "D38", "QGD: Ragozin Defense", "d2d4 d7d5 c2c4 e7e6 g1f3 g8f6 b1c3 f8b4" },
	{ "D43", "Semi-Slav Defense", "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 e7e6" },
	{ "D44", "Semi-Slav: Anti-Moscow / Botvinnik", "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 e7e6 c1g5 d5c4" },
	{ "D52", "QGD: Cambridge Springs Defense", "d2d4 d7d5 c2c4 e7e6 b1c3 g8f6 c1g5 b8d7 e2e3 c7c6 g1f3 d8a5" },
	{ "A45", "Trompowsky Attack", "d2d4 g8f6 c1g5" },
	{ "A46", "Torre Attack", "d2d4 g8f6 g1f3 e7e6 c1g5" },
	{ "A50", "Maddigan / Black Knights Tango", "d2d4 g8f6 c2c4 b8c6" },
	{ "A51", "Budapest Gambit", "d2d4 g8f6 c2c4 e7e5" },
	{ "A51", "Budapest: Fajarowicz Variation", "d2d4 g8f6 c2c4 e7e5 d4e5 f6e4" },
	{ "A52", "Budapest: Adler / Rubinstein", "d2d4 g8f6 c2c4 e7e5 d4e5 f6g4" },
	{ "A53", "Old Indian Defense", "d2d4 g8f6 c2c4 d7d6" },
	{ "A56", "Benoni: Czech / Modern", "d2d4 g8f6 c2c4 c7c5" },
	{ "A57", "Benko Gambit", "d2d4 g8f6 c2c4 c7c5 d4d5 b7b5" },
	{ "A58", "Benko Gambit Accepted", "d2d4 g8f6 c2c4 c7c5 d4d5 b7b5 c4b5 a7a6 b5a6" },
	{ "A60", "Benoni Defense", "d2d4 g8f6 c2c4 c7c5 d4d5" },
	{ "A80", "Dutch Defense", "d2d4 f7f5" },
	{ "A82", "Dutch: Staunton Gambit", "d2d4 f7f5 e2e4" },
	{ "A83", "Dutch: Staunton Accepted", "d2d4 f7f5 e2e4 f5e4 b1c3 g8f6 c1g5" },
	{ "A84", "Dutch: Classical / Stonewall", "d2d4 f7f5 c2c4 e7e6" },
	{ "A87", "Dutch: Leningrad Variation", "d2d4 f7f5 c2c4 g8f6 g2g3 g7g6" },
	{ "E00", "Catalan Opening", "d2d4 g8f6 c2c4 e7e6 g2g3" },
	{ "E06", "Catalan: Closed Variation", "d2d4 g8f6 c2c4 e7e6 g2g3 d7d5 f1g2 f8e7 g1f3" },
	{ "E12", "Queen's Indian Defense", "d2d4 g8f6 c2c4 e7e6 g1f3 b7b6" },
	{ "E15", "Queen's Indian: Fianchetto", "d2d4 g8f6 c2c4 e7e6 g1f3 b7b6 g2g3" },
	{ "E20", "Nimzo-Indian Defense", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4" },
	{ "E24", "Nimzo-Indian: Samisch Variation", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 a2a3 b4c3 b2c3" },
	{ "E32", "Nimzo-Indian: Classical (Noa)", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 d1c2" },
	{ "E41", "Nimzo-Indian: Hubner / Rubinstein", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 e2e3" },
	{ "E60", "King's Indian Defense", "d2d4 g8f6 c2c4 g7g6" },
	{ "E80", "King's Indian: Samisch Variation", "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 f2f3" },
	{ "E90", "King's Indian: Classical", "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 g1f3" },
	{ "D70", "Grunfeld Defense", "d2d4 g8f6 c2c4 g7g6 b1c3 d7d5" },
	{ "D85", "Grunfeld: Exchange Variation", "d2d4 g8f6 c2c4 g7g6 b1c3 d7d5 c4d5 f6d5 e2e4" },

	-- =========================================================================
	-- Flank & Irregular Openings / Gambits (A00-A39)
	-- =========================================================================
	{ "A00", "Anderssen's Opening", "a2a3" },
	{ "A00", "Ware Opening", "a2a4" },
	{ "A00", "Polish Opening (Orangutan)", "b2b4" },
	{ "A00", "Polish: Outflank / Sokolsky Gambit", "b2b4 e7e5 c1b2 f8b4 b2e5" },
	{ "A00", "Saragossa Opening", "c2c3" },
	{ "A00", "Van't Kruijs Opening", "e2e3" },
	{ "A00", "Barnes Opening", "f2f3" },
	{ "A00", "Grob's Attack", "g2g4" },
	{ "A00", "Grob: Spike / Fritz Gambit", "g2g4 d7d5 f1g2 c8g4 c2c4" },
	{ "A00", "Benko's Opening", "g2g3" },
	{ "A00", "Sodium Attack (Durkin)", "b1a3" },
	{ "A00", "Dunst / Van Geet Opening", "b1c3" },
	{ "A01", "Nimzowitsch-Larsen Attack", "b2b3" },
	{ "A02", "Bird's Opening", "f2f4" },
	{ "A03", "Bird's Opening: From's Gambit", "f2f4 e7e5" },
	{ "A03", "Bird's Opening: From's Gambit Accepted", "f2f4 e7e5 f4e5 d7d6 e5d6 f8d6" },
	{ "A04", "Reti Opening", "g1f3" },
	{ "A06", "Tennison Gambit", "g1f3 d7d5 e2e4" },
	{ "A06", "Tennison Gambit: ICBM Trap Line", "g1f3 d7d5 e2e4 d5e4 f3g5 g8f6 d2d3" },
	{ "A09", "Reti Gambit", "g1f3 d7d5 c2c4" },
	{ "A10", "English Opening", "c2c4" },
	{ "A10", "English: Anglo-Dutch", "c2c4 f7f5" },
	{ "A13", "English: Agincourt Defense", "c2c4 e7e6" },
	{ "A20", "English: Reversed Sicilian", "c2c4 e7e5" },
	{ "A22", "English: Bremen / Carls-Bremen", "c2c4 e7e5 b1c3 g8f6" },
	{ "A30", "English: Symmetrical Variation", "c2c4 c7c5" },

	-- =========================================================================
	-- Extended Grandmaster Theory Expansion (35+ Deep Variations)
	-- =========================================================================
	{ "C65", "Ruy Lopez: Berlin Wall Endgame", "e2e4 e7e5 g1f3 b8c6 f1b5 g8f6 e1g1 f6e4 d2d4 e4d6 b5c6 d7c6 d4e5 d6f5 d1d8 e8d8" },
	{ "C78", "Ruy Lopez: Arkhangelsk Variation", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 b7b5 a4b3 c8b7" },
	{ "C86", "Ruy Lopez: Worrall Attack", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 d1e2" },
	{ "C92", "Ruy Lopez: Zaitsev System", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 d7d6 c2c3 e8g8 h2h3 c8b7" },
	{ "C95", "Ruy Lopez: Breyer Variation", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 d7d6 c2c3 e8g8 h2h3 c6b8" },
	{ "C98", "Ruy Lopez: Chigorin Closed", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 d7d6 c2c3 e8g8 h2h3 c6a5 b3c2 c7c5 d2d4 d8c7" },
	{ "C42", "Petrov: Stafford Gambit", "e2e4 e7e5 g1f3 g8f6 f3e5 b8c6" },
	{ "C42", "Petrov: Cochrane Gambit", "e2e4 e7e5 g1f3 g8f6 f3e5 d7d6 e5f7" },
	{ "B22", "Sicilian: Alapin Variation", "e2e4 c7c5 c2c3" },
	{ "B23", "Sicilian: Grand Prix Attack", "e2e4 c7c5 b1c3 b8c6 f2f4" },
	{ "B30", "Sicilian: Rossolimo Attack", "e2e4 c7c5 g1f3 b8c6 f1b5" },
	{ "B33", "Sicilian: Sveshnikov Variation", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g8f6 b1c3 e7e5" },
	{ "B32", "Sicilian: Kalashnikov Variation", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 e7e5" },
	{ "B41", "Sicilian: Kan / Paulsen", "e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 a7a6" },
	{ "B47", "Sicilian: Taimanov Bastion", "e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 b8c6 b1c3 d8c7" },
	{ "B52", "Sicilian: Moscow Check", "e2e4 c7c5 g1f3 d7d6 f1b5 c8d7" },
	{ "B63", "Sicilian: Richter-Rauzer Attack", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 b8c6 c1g5" },
	{ "B96", "Sicilian: Najdorf Polugaevsky", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6 c1g5 e7e6 f2f4 b7b5" },
	{ "B12", "Caro-Kann: Fantasy Variation", "e2e4 c7c6 d2d4 d7d5 f2f3" },
	{ "B13", "Caro-Kann: Panov-Botvinnik Attack", "e2e4 c7c6 d2d4 d7d5 e4d5 c6d5 c2c4" },
	{ "B18", "Caro-Kann: Classical Mainline", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5" },
	{ "C03", "French: Tarrasch System", "e2e4 e7e6 d2d4 d7d5 b1d2" },
	{ "C10", "French: Rubinstein Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 d5e4" },
	{ "C11", "French: Classical Burn / Steinitz", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6" },
	{ "C18", "French: Winawer Poisoned Pawn", "e2e4 e7e6 d2d4 d7d5 b1c3 f8b4 e4e5 c7c5 a2a3 b4c3 b2c3 g8e7 d1g4" },
	{ "D11", "Slav: Breyer / Chameleon", "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 e2e3" },
	{ "D15", "Slav: Chebanenko (4...a6)", "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 a7a6" },
	{ "D37", "QGD: 5.Bf4 Classical", "d2d4 d7d5 c2c4 e7e6 g1f3 g8f6 b1c3 f8e7 c1f4" },
	{ "D78", "Grunfeld: Russian System", "d2d4 g8f6 c2c4 g7g6 b1c3 d7d5 g1f3 f8g7 d1b3" },
	{ "D90", "Grunfeld: Three Knights / Bf4", "d2d4 g8f6 c2c4 g7g6 b1c3 d7d5 g1f3 f8g7 c1f4" },
	{ "E04", "Catalan: Open Mainline", "d2d4 g8f6 c2c4 e7e6 g2g3 d7d5 f1g2 d5c4 g1f3" },
	{ "E30", "Nimzo-Indian: Leningrad", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 c1g5" },
	{ "E46", "Nimzo-Indian: Reshevsky / O-O", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 e2e3 e8g8" },
	{ "E97", "King's Indian: Mar del Plata", "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 g1f3 e8g8 f1e2 e7e5 e1g1 b8c6 d4d5 c6e7" },
	{ "A70", "Modern Benoni: Classical", "d2d4 g8f6 c2c4 c7c5 d4d5 e7e6 b1c3 e6d5 c4d5 d7d6 e2e4 g7g6" },
	{ "A90", "Dutch: Stonewall Formation", "d2d4 f7f5 c2c4 e7e6 g2g3 g8f6 f1g2 d7d5" },
}

local INDEX = nil

local function matchUCIQuick(pos, uci)
	local fromSq = (string.byte(uci, 1) - 97) + (tonumber(string.sub(uci, 2, 2)) - 1) * 8
	local toSq = (string.byte(uci, 3) - 97) + (tonumber(string.sub(uci, 4, 4)) - 1) * 8
	local promoCh = (#uci >= 5) and string.sub(uci, 5, 5) or nil
	local moves = Mv.legal(pos)
	for i = 1, #moves do
		local m = moves[i]
		if m.from == fromSq and m.to == toSq then
			if not promoCh then
				if m.promo == 0 then return m end
			else
				local pt = B.typeOf(m.promo)
				local want = (promoCh == "q" and 5) or (promoCh == "r" and 4) or (promoCh == "b" and 3) or 2
				if pt == want then return m end
			end
		end
	end
	return nil
end

local function ensureIndex()
	if INDEX then return INDEX end
	INDEX = {}
	local startPos = B.initialPosition()
	INDEX[prefixOf(startPos)] = { eco = "-", name = "Starting Position" }
	for i = 1, #RAW_LINES do
		local row = RAW_LINES[i]
		local p = B.initialPosition()
		local ok = true
		for uci in row[3]:gmatch("%S+") do
			local m = matchUCIQuick(p, uci)
			if not m then
				ok = false
				break
			end
			B.applyMove(p, m)
		end
		if ok then
			INDEX[prefixOf(p)] = { eco = row[1], name = row[2] }
		end
	end
	return INDEX
end

function M.count()
	return #RAW_LINES
end

function M.list()
	local out = {}
	for i = 1, #RAW_LINES do
		local row = RAW_LINES[i]
		local plies = 0
		for _ in row[3]:gmatch("%S+") do
			plies = plies + 1
		end
		out[i] = { eco = row[1], name = row[2], uciLine = row[3], plyCount = plies }
	end
	return out
end

function M.validateAll()
	local idx = ensureIndex()
	local invalid = {}
	for i = 1, #RAW_LINES do
		local row = RAW_LINES[i]
		local p = B.initialPosition()
		for uci in row[3]:gmatch("%S+") do
			local m = matchUCIQuick(p, uci)
			if not m then
				invalid[#invalid + 1] = string.format("%s (%s): illegal %s", row[1], row[2], uci)
				break
			end
			B.applyMove(p, m)
		end
	end
	return #invalid == 0, invalid, idx
end

function M.lookupPosition(pos)
	local idx = ensureIndex()
	return idx[prefixOf(pos)]
end

-- Walk the move list from startFEN/startpos and return the deepest recognized ECO opening.
function M.detect(moves, startFEN, limitPly)
	local idx = ensureIndex()
	local pos = startFEN and B.fromFEN(startFEN) or B.initialPosition()
	local hit0 = idx[prefixOf(pos)]
	local bestEco = hit0 and hit0.eco or "-"
	local bestName = hit0 and hit0.name or "Custom Position"
	local n = limitPly and math.min(limitPly, #moves) or #moves
	local bestPly = 0
	for i = 1, n do
		B.applyMove(pos, moves[i])
		local hit = idx[prefixOf(pos)]
		if hit then
			bestEco = hit.eco
			bestName = hit.name
			bestPly = i
		end
	end
	return { eco = bestEco, name = bestName, ply = n, matchedPly = bestPly }
end

M.RAW_LINES = RAW_LINES
return M
