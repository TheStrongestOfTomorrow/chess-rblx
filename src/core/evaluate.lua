--!optimize 2
-- src/core/evaluate.lua
-- Material + Piece-Square Table (PST) evaluation with moddable weights.
-- Positive scores favour WHITE (in centipawns). Pure Luau/Lua.
local bit = require("src.core.bit32")
local B = require("src.core.board")

local tableCreate = table.create or function(n, v)
	local t = {}
	if v ~= nil then
		for i = 1, n do t[i] = v end
	end
	return t
end

local P_PAWN, P_KNIGHT, P_BISHOP, P_ROOK, P_QUEEN, P_KING = 1, 2, 3, 4, 5, 6

local VALUE = {
	[P_PAWN] = 100,
	[P_KNIGHT] = 320,
	[P_BISHOP] = 330,
	[P_ROOK] = 500,
	[P_QUEEN] = 900,
	[P_KING] = 0,
}

-- PST tables are ordered in standard FEN visual layout:
-- indices 1..8 = rank 8 (a8..h8), ..., indices 57..64 = rank 1 (a1..h1).
-- For White on square s (a1=0..h8=63), flip rank via bit.bxor(s, 56).
-- For Black on square s, mirror vertically back to White perspective = s itself.
local PST_PAWN = {
	 0,  0,  0,  0,  0,  0,  0,  0,
	50, 50, 50, 50, 50, 50, 50, 50,
	10, 10, 20, 30, 30, 20, 10, 10,
	 5,  5, 10, 25, 25, 10,  5,  5,
	 0,  0,  0, 20, 20,  0,  0,  0,
	 5, -5,-10,  0,  0,-10, -5,  5,
	 5, 10, 10,-20,-20, 10, 10,  5,
	 0,  0,  0,  0,  0,  0,  0,  0,
}
local PST_KNIGHT = {
	-50,-40,-30,-30,-30,-30,-40,-50,
	-40,-20,  0,  0,  0,  0,-20,-40,
	-30,  0, 10, 15, 15, 10,  0,-30,
	-30,  5, 15, 20, 20, 15,  5,-30,
	-30,  0, 15, 20, 20, 15,  0,-30,
	-30,  5, 10, 15, 15, 10,  5,-30,
	-40,-20,  0,  5,  5,  0,-20,-40,
	-50,-40,-30,-30,-30,-30,-40,-50,
}
local PST_BISHOP = {
	-20,-10,-10,-10,-10,-10,-10,-20,
	-10,  0,  0,  0,  0,  0,  0,-10,
	-10,  0,  5, 10, 10,  5,  0,-10,
	-10,  5,  5, 10, 10,  5,  5,-10,
	-10,  0, 10, 10, 10, 10,  0,-10,
	-10, 10, 10, 10, 10, 10, 10,-10,
	-10,  5,  0,  0,  0,  0,  5,-10,
	-20,-10,-10,-10,-10,-10,-10,-20,
}
local PST_ROOK = {
	 0,  0,  0,  0,  0,  0,  0,  0,
	 5, 10, 10, 10, 10, 10, 10,  5,
	-5,  0,  0,  0,  0,  0,  0, -5,
	-5,  0,  0,  0,  0,  0,  0, -5,
	-5,  0,  0,  0,  0,  0,  0, -5,
	-5,  0,  0,  0,  0,  0,  0, -5,
	-5,  0,  0,  0,  0,  0,  0, -5,
	 0,  0,  0,  5,  5,  0,  0,  0,
}
local PST_QUEEN = {
	-20,-10,-10, -5, -5,-10,-10,-20,
	-10,  0,  0,  0,  0,  0,  0,-10,
	-10,  0,  5,  5,  5,  5,  0,-10,
	 -5,  0,  5,  5,  5,  5,  0, -5,
	  0,  0,  5,  5,  5,  5,  0, -5,
	-10,  5,  5,  5,  5,  5,  0,-10,
	-10,  0,  5,  0,  0,  0,  0,-10,
	-20,-10,-10, -5, -5,-10,-10,-20,
}
local PST_KING = {
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-20,-30,-30,-40,-40,-30,-30,-20,
	-10,-20,-20,-20,-20,-20,-20,-10,
	 20, 20,  0,  0,  0,  0, 20, 20,
	 20, 30, 10,  0,  0, 10, 30, 20,
}

local DEFAULT = {
	id = "balanced",
	name = "Balanced Standard",
	values = VALUE,
	pst = {
		[P_PAWN] = PST_PAWN,
		[P_KNIGHT] = PST_KNIGHT,
		[P_BISHOP] = PST_BISHOP,
		[P_ROOK] = PST_ROOK,
		[P_QUEEN] = PST_QUEEN,
		[P_KING] = PST_KING,
	},
	doubledPawn = 20,
	isolatedPawn = 15,
	bishopPair = 25,
}

local function evaluate(pos, weights)
	local W = weights or DEFAULT
	local values, pst = W.values, W.pst
	local b, score = pos.board, 0
	local wp = tableCreate(8, 0)
	local bp = tableCreate(8, 0)
	if #wp < 8 then
		for i = 1, 8 do wp[i] = 0; bp[i] = 0 end
	end
	local wBishops, bBishops = 0, 0

	for s = 0, 63 do
		local p = b[s]
		if p ~= 0 then
			local t, isWhite = B.typeOf(p), (p > 0)
			local idx = isWhite and bit.bxor(s, 56) or s
			local v = values[t] + pst[t][idx + 1]
			if isWhite then
				score = score + v
				if t == P_BISHOP then wBishops = wBishops + 1 end
			else
				score = score - v
				if t == P_BISHOP then bBishops = bBishops + 1 end
			end
			if t == P_PAWN then
				local f = (s % 8) + 1
				if isWhite then wp[f] = wp[f] + 1 else bp[f] = bp[f] + 1 end
			end
		end
	end

	local bpBonus = W.bishopPair or 0
	if wBishops >= 2 then score = score + bpBonus end
	if bBishops >= 2 then score = score - bpBonus end

	local dw, iw = W.doubledPawn or 20, W.isolatedPawn or 15
	for f = 1, 8 do
		if wp[f] > 1 then score = score - (wp[f] - 1) * dw end
		if bp[f] > 1 then score = score + (bp[f] - 1) * dw end
		local wl = (f > 1) and wp[f - 1] or 0
		local wr = (f < 8) and wp[f + 1] or 0
		if wp[f] > 0 and wl == 0 and wr == 0 then score = score - iw end
		local bl = (f > 1) and bp[f - 1] or 0
		local br = (f < 8) and bp[f + 1] or 0
		if bp[f] > 0 and bl == 0 and br == 0 then score = score + iw end
	end
	return score
end

local M = {}
M.DEFAULT = DEFAULT
M.evaluate = evaluate
return M
