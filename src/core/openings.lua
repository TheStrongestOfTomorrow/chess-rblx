--!optimize 2
-- src/core/openings.lua
-- ECO Opening & Gambit detector (transposition-aware via 4-field FEN prefix).
-- Recognizes mainlines, sidelines, defenses, and named gambits as moves are played
-- or reviewed, matching Lichess / Chess.com style opening banners.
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
-- Using FEN prefix keys means transpositions (e.g. 1.d4 Nf6 2.c4 e6 3.Nc3 vs 1.c4 e6 2.Nc3 Nf6 3.d4)
-- resolve cleanly without maintaining fragile hand-typed FEN strings.
local RAW_LINES = {
	-- 1. e4 Openings & Gambits
	{ "C20", "King's Pawn Opening", "e2e4" },
	{ "C20", "King's Pawn: Open Game", "e2e4 e7e5" },
	{ "C21", "Center Game", "e2e4 e7e5 d2d4 e5d4" },
	{ "C21", "Danish Gambit", "e2e4 e7e5 d2d4 e5d4 c2c3" },
	{ "C21", "Danish Gambit Accepted", "e2e4 e7e5 d2d4 e5d4 c2c3 d4c3 f1c4" },
	{ "C22", "Center Game: Paulsen Attack", "e2e4 e7e5 d2d4 e5d4 d1d4 b8c6" },
	{ "C23", "Bishop's Opening", "e2e4 e7e5 f1c4" },
	{ "C24", "Bishop's Opening: Berlin Defense", "e2e4 e7e5 f1c4 g8f6" },
	{ "C25", "Vienna Game", "e2e4 e7e5 b1c3" },
	{ "C29", "Vienna Gambit", "e2e4 e7e5 b1c3 g8f6 f2f4" },
	{ "C25", "Vienna: Frankenstein-Dracula Variation", "e2e4 e7e5 b1c3 g8f6 f1c4 f6e4" },
	{ "C30", "King's Gambit", "e2e4 e7e5 f2f4" },
	{ "C31", "King's Gambit: Falkbeer Countergambit", "e2e4 e7e5 f2f4 d7d5" },
	{ "C33", "King's Gambit Accepted", "e2e4 e7e5 f2f4 e5f4" },
	{ "C34", "King's Gambit: King's Knight Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3" },
	{ "C37", "King's Gambit: Muzio Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 f1c4 g5g4 e1g1" },
	{ "C40", "King's Knight Opening", "e2e4 e7e5 g1f3" },
	{ "C40", "Elephant Gambit", "e2e4 e7e5 g1f3 d7d5" },
	{ "C40", "Latvian Gambit", "e2e4 e7e5 g1f3 f7f5" },
	{ "C41", "Philidor Defense", "e2e4 e7e5 g1f3 d7d6" },
	{ "C42", "Petrov's Defense", "e2e4 e7e5 g1f3 g8f6" },
	{ "C42", "Petrov: Stafford Gambit", "e2e4 e7e5 g1f3 g8f6 f3e5 b8c6" },
	{ "C44", "Scotch Game", "e2e4 e7e5 g1f3 b8c6 d2d4" },
	{ "C44", "Scotch Gambit", "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f1c4" },
	{ "C44", "Goring Gambit", "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 c2c3" },
	{ "C45", "Scotch Game: Classical", "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4 f8c5" },
	{ "C46", "Three Knights Opening", "e2e4 e7e5 g1f3 b8c6 b1c3" },
	{ "C47", "Four Knights Game", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6" },
	{ "C47", "Halloween Gambit", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f3e5" },
	{ "C48", "Four Knights: Spanish Variation", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f1b5" },
	{ "C50", "Italian Game", "e2e4 e7e5 g1f3 b8c6 f1c4" },
	{ "C50", "Italian: Blackburne Shilling Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 c6d4" },
	{ "C50", "Italian: Hungarian Defense", "e2e4 e7e5 g1f3 b8c6 f1c4 f8e7" },
	{ "C51", "Italian: Evans Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4" },
	{ "C52", "Italian: Evans Gambit Accepted", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4 c5b4 c2c3" },
	{ "C53", "Italian: Giuoco Piano", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5" },
	{ "C54", "Italian: Giuoco Pianissimo", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3 g8f6 d2d3" },
	{ "C55", "Italian: Two Knights Defense", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6" },
	{ "C57", "Two Knights: Fried Liver / Lolli Attack", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 d7d5 e4d5 f6d5" },
	{ "C57", "Two Knights: Traxler Counterattack", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 f8c5" },
	{ "C60", "Ruy Lopez (Spanish Opening)", "e2e4 e7e5 g1f3 b8c6 f1b5" },
	{ "C63", "Ruy Lopez: Schliemann Gambit", "e2e4 e7e5 g1f3 b8c6 f1b5 f7f5" },
	{ "C65", "Ruy Lopez: Berlin Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 g8f6" },
	{ "C68", "Ruy Lopez: Exchange Variation", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5c6" },
	{ "C70", "Ruy Lopez: Morphy Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4" },
	{ "C78", "Ruy Lopez: Archangel / Closed", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1" },
	{ "C89", "Ruy Lopez: Marshall Attack", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 e8g8 c2c3 d7d5" },

	-- Sicilian Defense
	{ "B20", "Sicilian Defense", "e2e4 c7c5" },
	{ "B20", "Sicilian: Wing Gambit", "e2e4 c7c5 b2b4" },
	{ "B21", "Sicilian: Smith-Morra Gambit", "e2e4 c7c5 d2d4 c5d4 c2c3" },
	{ "B22", "Sicilian: Alapin Variation", "e2e4 c7c5 c2c3" },
	{ "B23", "Sicilian: Closed Variation", "e2e4 c7c5 b1c3" },
	{ "B27", "Sicilian: Hyperaccelerated Dragon", "e2e4 c7c5 g1f3 g7g6" },
	{ "B30", "Sicilian: Rossolimo Variation", "e2e4 c7c5 g1f3 b8c6 f1b5" },
	{ "B32", "Sicilian: Open", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4" },
	{ "B33", "Sicilian: Sveshnikov Variation", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g8f6 b1c3 e7e5" },
	{ "B35", "Sicilian: Dragon Variation", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g7g6 b1c3 f8g7" },
	{ "B40", "Sicilian: Pin / Paulsen", "e2e4 c7c5 g1f3 e7e6" },
	{ "B50", "Sicilian: Modern", "e2e4 c7c5 g1f3 d7d6" },
	{ "B51", "Sicilian: Moscow Variation", "e2e4 c7c5 g1f3 d7d6 f1b5" },
	{ "B70", "Sicilian: Classical Dragon", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 g7g6" },
	{ "B90", "Sicilian: Najdorf Variation", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6" },

	-- French, Caro-Kann, Scandinavian, Alekhine, Pirc
	{ "C00", "French Defense", "e2e4 e7e6" },
	{ "C00", "French Defense", "e2e4 e7e6 d2d4 d7d5" },
	{ "C01", "French: Exchange Variation", "e2e4 e7e6 d2d4 d7d5 e4d5" },
	{ "C02", "French: Advance Variation", "e2e4 e7e6 d2d4 d7d5 e4e5" },
	{ "C03", "French: Tarrasch Variation", "e2e4 e7e6 d2d4 d7d5 b1d2" },
	{ "C11", "French: Classical Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6" },
	{ "C15", "French: Winawer Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 f8b4" },
	{ "B10", "Caro-Kann Defense", "e2e4 c7c6" },
	{ "B12", "Caro-Kann: Advance Variation", "e2e4 c7c6 d2d4 d7d5 e4e5" },
	{ "B13", "Caro-Kann: Exchange Variation", "e2e4 c7c6 d2d4 d7d5 e4d5 c6d5" },
	{ "B14", "Caro-Kann: Panov-Botvinnik Attack", "e2e4 c7c6 d2d4 d7d5 e4d5 c6d5 c2c4" },
	{ "B18", "Caro-Kann: Classical Variation", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5" },
	{ "B01", "Scandinavian Defense", "e2e4 d7d5" },
	{ "B01", "Scandinavian: Modern / Icelandic Gambit", "e2e4 d7d5 e4d5 g8f6" },
	{ "B02", "Alekhine's Defense", "e2e4 g8f6" },
	{ "B06", "Modern Defense", "e2e4 g7g6" },
	{ "B07", "Pirc Defense", "e2e4 d7d6 d2d4 g8f6 b1c3" },
	{ "B09", "Pirc: Austrian Attack", "e2e4 d7d6 d2d4 g8f6 b1c3 g7g6 f2f4" },
	{ "B00", "Nimzowitsch Defense", "e2e4 b8c6" },
	{ "B00", "Owen's Defense", "e2e4 b7b6" },

	-- 1. d4 Openings & Gambits
	{ "A40", "Queen's Pawn Opening", "d2d4" },
	{ "A40", "Englund Gambit", "d2d4 e7e5" },
	{ "D00", "Queen's Pawn: Symmetrical", "d2d4 d7d5" },
	{ "D00", "Blackmar-Diemer Gambit", "d2d4 d7d5 e2e4" },
	{ "D02", "London System", "d2d4 d7d5 g1f3 g8f6 c1f4" },
	{ "D02", "London System (Bf4)", "d2d4 d7d5 c1f4" },
	{ "D06", "Queen's Gambit", "d2d4 d7d5 c2c4" },
	{ "D07", "Queen's Gambit: Chigorin Defense", "d2d4 d7d5 c2c4 b8c6" },
	{ "D08", "Albin Countergambit", "d2d4 d7d5 c2c4 e7e5" },
	{ "D10", "Slav Defense", "d2d4 d7d5 c2c4 c7c6" },
	{ "D20", "Queen's Gambit Accepted", "d2d4 d7d5 c2c4 d5c4" },
	{ "D30", "Queen's Gambit Declined", "d2d4 d7d5 c2c4 e7e6" },
	{ "D43", "Semi-Slav Defense", "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 e7e6" },
	{ "A45", "Trompowsky Attack", "d2d4 g8f6 c1g5" },
	{ "A46", "Torre Attack", "d2d4 g8f6 g1f3 e7e6 c1g5" },
	{ "A51", "Budapest Gambit", "d2d4 g8f6 c2c4 e7e5" },
	{ "A53", "Old Indian Defense", "d2d4 g8f6 c2c4 d7d6" },
	{ "A57", "Benko Gambit", "d2d4 g8f6 c2c4 c7c5 d4d5 b7b5" },
	{ "A60", "Benoni Defense", "d2d4 g8f6 c2c4 c7c5 d4d5" },
	{ "A80", "Dutch Defense", "d2d4 f7f5" },
	{ "A82", "Dutch: Staunton Gambit", "d2d4 f7f5 e2e4" },
	{ "E00", "Catalan Opening", "d2d4 g8f6 c2c4 e7e6 g2g3" },
	{ "E12", "Queen's Indian Defense", "d2d4 g8f6 c2c4 e7e6 g1f3 b7b6" },
	{ "E20", "Nimzo-Indian Defense", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4" },
	{ "E60", "King's Indian Defense", "d2d4 g8f6 c2c4 g7g6" },
	{ "D70", "Grunfeld Defense", "d2d4 g8f6 c2c4 g7g6 b1c3 d7d5" },

	-- Flank & Irregular Openings
	{ "A00", "Polish Opening (Orangutan)", "b2b4" },
	{ "A00", "Grob's Attack", "g2g4" },
	{ "A01", "Nimzowitsch-Larsen Attack", "b2b3" },
	{ "A02", "Bird's Opening", "f2f4" },
	{ "A03", "Bird's Opening: From's Gambit", "f2f4 e7e5" },
	{ "A04", "Reti Opening", "g1f3" },
	{ "A06", "Tennison Gambit", "g1f3 d7d5 e2e4" },
	{ "A10", "English Opening", "c2c4" },
	{ "A20", "English: Reversed Sicilian", "c2c4 e7e5" },
	{ "A30", "English: Symmetrical Variation", "c2c4 c7c5" },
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

return M
