--!optimize 2
-- src/core/book.lua
-- Compact built-in opening book keyed by 4-field position prefix
-- (piece placement + side + castling + en-passant) for instant principled theory.
local B = require("src.core.board")
local FEN = require("src.core.fen")

local M = {}

local ENTRIES = {
	-- Startpos
	["rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq -"] = { "e2e4", "d2d4", "c2c4", "g1f3" },
	-- 1. e4
	["rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3"] = { "e7e5", "c7c5", "e7e6", "c7c6" },
	-- 1. e4 e5
	["rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq e6"] = { "g1f3", "f1c4", "b1c3" },
	-- 1. e4 e5 2. Nf3
	["rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq -"] = { "b8c6", "g8f6" },
	-- 1. e4 e5 2. Nf3 Nc6
	["r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq -"] = { "f1b5", "f1c4", "d2d4" },
	-- Ruy Lopez 3. Bb5
	["r1bqkbnr/pppp1ppp/2n5/1B2p3/4P3/5N2/PPPP1PPP/RNBQK2R b KQkq -"] = { "a7a6", "g8f6" },
	-- 3. Bb5 a6
	["r1bqkbnr/1ppp1ppp/p1n5/1B2p3/4P3/5N2/PPPP1PPP/RNBQK2R w KQkq -"] = { "b5a4", "b5c6" },
	-- 3... a6 4. Ba4 Nf6 5. O-O
	["r1bqkbnr/1ppp1ppp/p1n5/4p3/B3P3/5N2/PPPP1PPP/RNBQK2R b KQkq -"] = { "g8f6" },
	["r1bqkb1r/1ppp1ppp/p1n2n2/4p3/B3P3/5N2/PPPP1PPP/RNBQK2R w KQkq -"] = { "e1g1" },
	["r1bqkb1r/1ppp1ppp/p1n2n2/4p3/B3P3/5N2/PPPP1PPP/RNBQ1RK1 b kq -"] = { "f8e7", "b7b5" },
	-- Italian 3. Bc4
	["r1bqkbnr/pppp1ppp/2n5/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R b KQkq -"] = { "f8c5", "g8f6" },
	-- Italian: Giuoco Piano 3... Bc5
	["r1bqk1nr/pppp1ppp/2n5/2b1p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq -"] = { "c2c3", "d2d3", "b2b4" },
	-- Italian: Two Knights 3... Nf6
	["r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq -"] = { "d2d3", "b1c3", "d2d4" },
	-- Scotch 3. d4
	["r1bqkbnr/pppp1ppp/2n5/4p3/3PP3/5N2/PPP2PPP/RNBQKB1R b KQkq d3"] = { "e5d4" },
	["r1bqkbnr/pppp1ppp/2n5/8/3pP3/5N2/PPP2PPP/RNBQKB1R w KQkq -"] = { "f3d4", "f1c4" },
	-- Petrov 2... Nf6
	["rnbqkb1r/pppp1ppp/5n2/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq -"] = { "f3e5", "d2d4" },
	["rnbqkb1r/pppp1ppp/5n2/4N3/4P3/8/PPPP1PPP/RNBQKB1R b KQkq -"] = { "d7d6" },
	-- Sicilian 1. e4 c5
	["rnbqkbnr/pp1ppppp/8/2p5/4P3/8/PPPP1PPP/RNBQKBNR w KQkq c6"] = { "g1f3", "b1c3", "c2c3" },
	["rnbqkbnr/pp1ppppp/8/2p5/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq -"] = { "d7d6", "b8c6", "e7e6" },
	["rnbqkbnr/pp2pppp/3p4/2p5/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq -"] = { "d2d4", "f1b5" },
	["rnbqkbnr/pp2pppp/3p4/8/3pP3/5N2/PPP2PPP/RNBQKB1R w KQkq -"] = { "f3d4" },
	["rnbqkbnr/pp2pppp/3p4/8/3NP3/8/PPP2PPP/RNBQKB1R b KQkq -"] = { "g8f6" },
	["rnbqkb1r/pp2pppp/3p1n2/8/3NP3/8/PPP2PPP/RNBQKB1R w KQkq -"] = { "b1c3" },
	["rnbqkb1r/pp2pppp/3p1n2/8/3NP3/2N5/PPP2PPP/R1BQKB1R b KQkq -"] = { "a7a6", "g7g6", "e7e6" },
	-- French 1. e4 e6
	["rnbqkbnr/pppp1ppp/4p3/8/4P3/8/PPPP1PPP/RNBQKBNR w KQkq -"] = { "d2d4" },
	["rnbqkbnr/pppp1ppp/4p3/8/3PP3/8/PPP2PPP/RNBQKBNR b KQkq d3"] = { "d7d5" },
	["rnbqkbnr/ppp2ppp/4p3/3p4/3PP3/8/PPP2PPP/RNBQKBNR w KQkq d6"] = { "b1c3", "b1d2", "e4e5" },
	-- Caro-Kann 1. e4 c6
	["rnbqkbnr/pp1ppppp/2p5/8/4P3/8/PPPP1PPP/RNBQKBNR w KQkq -"] = { "d2d4" },
	["rnbqkbnr/pp1ppppp/2p5/8/3PP3/8/PPP2PPP/RNBQKBNR b KQkq d3"] = { "d7d5" },
	["rnbqkbnr/pp2pppp/2p5/3p4/3PP3/8/PPP2PPP/RNBQKBNR w KQkq d6"] = { "b1c3", "e4e5", "e4d5" },
	-- 1. d4
	["rnbqkbnr/pppppppp/8/8/3P4/8/PPP1PPPP/RNBQKBNR b KQkq d3"] = { "d7d5", "g8f6", "e7e6" },
	["rnbqkbnr/ppp1pppp/8/3p4/3P4/8/PPP1PPPP/RNBQKBNR w KQkq d6"] = { "c2c4", "g1f3", "c1f4" },
	["rnbqkbnr/ppp1pppp/8/3p4/2PP4/8/PP2PPPP/RNBQKBNR b KQkq c3"] = { "e7e6", "c7c6", "d5c4" },
	["rnbqkb1r/pppppppp/5n2/8/3P4/8/PPP1PPPP/RNBQKBNR w KQkq -"] = { "c2c4", "g1f3", "c1f4" },
	["rnbqkb1r/pppppppp/5n2/8/2PP4/8/PP2PPPP/RNBQKBNR b KQkq c3"] = { "e7e6", "g7g6", "c7c5" },
	["rnbqkb1r/pppp1ppp/4pn2/8/2PP4/8/PP2PPPP/RNBQKBNR w KQkq -"] = { "b1c3", "g1f3", "g2g3" },
	["rnbqkb1r/pppppp1p/5np1/8/2PP4/8/PP2PPPP/RNBQKBNR w KQkq -"] = { "b1c3", "g1f3" },
	-- 1. c4 & 1. Nf3
	["rnbqkbnr/pppppppp/8/8/2P5/8/PP1PPPPP/RNBQKBNR b KQkq c3"] = { "e7e5", "g8f6", "c7c5", "e7e6" },
	["rnbqkbnr/pppppppp/8/8/8/5N2/PPPPPPPP/RNBQKB1R b KQkq -"] = { "d7d5", "g8f6", "c7c5" },
}
M.ENTRIES = ENTRIES

local function fenKey(pos)
	local full = B.toFEN(pos)
	local b, s, c, e = full:match("^(%S+)%s+(%S+)%s+(%S+)%s+(%S+)")
	if not b then return full end
	return b .. " " .. s .. " " .. c .. " " .. e
end
M.fenKey = fenKey

function M.pick(pos, opts)
	opts = opts or {}
	local list = ENTRIES[fenKey(pos)]
	if not list or #list == 0 then return nil end

	local legalCandidates = {}
	for i = 1, #list do
		local m = FEN.matchUCI(pos, list[i])
		if m then
			legalCandidates[#legalCandidates + 1] = m
		end
	end
	if #legalCandidates == 0 then return nil end

	if opts.deterministic then
		return legalCandidates[1]
	end
	local idx = math.random(1, #legalCandidates)
	return legalCandidates[idx]
end

return M
