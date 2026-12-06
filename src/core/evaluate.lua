--!optimize 2
-- src/core/evaluate.lua
-- Tapered Material + Piece-Square Table (MG/EG King interpolation) +
-- Mobility + Rook Open/7th + King Safety Pawn Shield + Knight Outposts +
-- Passed/Connected/Doubled/Isolated Pawns evaluation. Positive = WHITE (centipawns).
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
	[P_BISHOP] = 335,
	[P_ROOK] = 500,
	[P_QUEEN] = 900,
	[P_KING] = 0,
}

local PST_PAWN = {
	 0,  0,  0,  0,  0,  0,  0,  0,
	50, 50, 50, 50, 50, 50, 50, 50,
	10, 10, 20, 30, 30, 20, 10, 10,
	 5,  5, 10, 25, 25, 10,  5,  5,
	 0,  0,  5, 22, 22,  5,  0,  0,
	 5, -5,-10,  0,  0,-10, -5,  5,
	 5, 10, 10,-20,-20, 10, 10,  5,
	 0,  0,  0,  0,  0,  0,  0,  0,
}
local PST_KNIGHT = {
	-50,-40,-30,-30,-30,-30,-40,-50,
	-40,-20,  0,  5,  5,  0,-20,-40,
	-30,  5, 12, 18, 18, 12,  5,-30,
	-30,  5, 16, 22, 22, 16,  5,-30,
	-30,  0, 16, 22, 22, 16,  0,-30,
	-30,  5, 12, 15, 15, 12,  5,-30,
	-40,-20,  0,  5,  5,  0,-20,-40,
	-50,-40,-30,-30,-30,-30,-40,-50,
}
local PST_BISHOP = {
	-20,-10,-10,-10,-10,-10,-10,-20,
	-10,  0,  0,  0,  0,  0,  0,-10,
	-10,  0,  8, 12, 12,  8,  0,-10,
	-10,  5,  8, 12, 12,  8,  5,-10,
	-10,  0, 12, 12, 12, 12,  0,-10,
	-10, 10, 10, 10, 10, 10, 10,-10,
	-10,  8,  0,  0,  0,  0,  8,-10,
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
	 15, 20,  0,-10,-10,  0, 20, 15,
	 20, 32, 10,-15,-15, 10, 32, 20,
}
local PST_KING_EG = {
	-50,-40,-30,-20,-20,-30,-40,-50,
	-30,-20,-10,  0,  0,-10,-20,-30,
	-30,-10, 20, 30, 30, 20,-10,-30,
	-30,-10, 30, 42, 42, 30,-10,-30,
	-30,-10, 30, 42, 42, 30,-10,-30,
	-30,-10, 20, 30, 30, 20,-10,-30,
	-30,-30,  0,  0,  0,  0,-30,-30,
	-50,-30,-30,-30,-30,-30,-30,-50,
}

local PASSED_PAWN = { 0, 12, 20, 34, 58, 92, 140, 0 }
local PHASE_WEIGHT = { [P_PAWN] = 0, [P_KNIGHT] = 1, [P_BISHOP] = 1, [P_ROOK] = 2, [P_QUEEN] = 4, [P_KING] = 0 }
local MAX_PHASE = 24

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
	kingEndgamePst = PST_KING_EG,
	passedPawn = PASSED_PAWN,
	doubledPawn = 20,
	isolatedPawn = 15,
	bishopPair = 30,
	rookOpenFile = 26,
	rookSemiOpen = 13,
	rookSeventh = 22,
	knightOutpost = 18,
	kingShield = 14,
}

local KNIGHT_D = B.KNIGHT_D
local BISHOP_D = B.BISHOP_D
local ROOK_D = B.ROOK_D
local ALL_D = B.ALL_D

local function countMobility(b, f, r, side, dirs, sliding)
	local cnt = 0
	local nDirs = #dirs
	for i = 1, nDirs do
		local d = dirs[i]
		local nf, nr = f + d[1], r + d[2]
		if sliding then
			while nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 do
				local p = b[nr * 8 + nf]
				if p == 0 then
					cnt = cnt + 1
				else
					if (side == 1 and p < 0) or (side == -1 and p > 0) then
						cnt = cnt + 1
					end
					break
				end
				nf = nf + d[1]
				nr = nr + d[2]
			end
		else
			if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 then
				local p = b[nr * 8 + nf]
				if p == 0 or (side == 1 and p < 0) or (side == -1 and p > 0) then
					cnt = cnt + 1
				end
			end
		end
	end
	return cnt
end

local function evaluate(pos, weights)
	local W = weights or DEFAULT
	local values, pst = W.values, W.pst
	local kingEgPst = W.kingEndgamePst or PST_KING_EG
	local passedTable = W.passedPawn or PASSED_PAWN
	local b, score, phase = pos.board, 0, 0

	local wp = tableCreate(8, 0)
	local bp = tableCreate(8, 0)
	local wMaxRankOnFile = tableCreate(8, -1)
	local bMinRankOnFile = tableCreate(8, 8)
	if #wp < 8 then
		for i = 1, 8 do
			wp[i] = 0; bp[i] = 0
			wMaxRankOnFile[i] = -1
			bMinRankOnFile[i] = 8
		end
	end

	local wBishops, bBishops = 0, 0
	local wKingSq, bKingSq = -1, -1
	local whitePawns, blackPawns = {}, {}
	local whiteRooks, blackRooks = {}, {}
	local whiteKnights, blackKnights = {}, {}

	for s = 0, 63 do
		local p = b[s]
		if p ~= 0 then
			local t, isWhite = B.typeOf(p), (p > 0)
			phase = phase + (PHASE_WEIGHT[t] or 0)
			if t == P_KING then
				if isWhite then wKingSq = s else bKingSq = s end
			else
				local idx = isWhite and bit.bxor(s, 56) or s
				local v = values[t] + pst[t][idx + 1]
				local f = s % 8
				local r = (s - f) / 8

				if t == P_KNIGHT then
					local mob = countMobility(b, f, r, isWhite and 1 or -1, KNIGHT_D, false)
					v = v + (mob - 4) * 4
					if isWhite then whiteKnights[#whiteKnights + 1] = s else blackKnights[#blackKnights + 1] = s end
				elseif t == P_BISHOP then
					local mob = countMobility(b, f, r, isWhite and 1 or -1, BISHOP_D, true)
					v = v + (mob - 6) * 4
					if isWhite then wBishops = wBishops + 1 else bBishops = bBishops + 1 end
				elseif t == P_ROOK then
					local mob = countMobility(b, f, r, isWhite and 1 or -1, ROOK_D, true)
					v = v + (mob - 6) * 3
					if isWhite then whiteRooks[#whiteRooks + 1] = s else blackRooks[#blackRooks + 1] = s end
				elseif t == P_QUEEN then
					local mob = countMobility(b, f, r, isWhite and 1 or -1, ALL_D, true)
					v = v + (mob - 10) * 2
				elseif t == P_PAWN then
					local fi = f + 1
					if isWhite then
						wp[fi] = wp[fi] + 1
						whitePawns[#whitePawns + 1] = s
						if r < bMinRankOnFile[fi] then bMinRankOnFile[fi] = r end
					else
						bp[fi] = bp[fi] + 1
						blackPawns[#blackPawns + 1] = s
						if r > wMaxRankOnFile[fi] then wMaxRankOnFile[fi] = r end
					end
				end

				if isWhite then score = score + v else score = score - v end
			end
		end
	end

	-- Tapered middlegame/endgame King PST + Middlegame Pawn Shield / King Safety
	if phase > MAX_PHASE then phase = MAX_PHASE end
	local egWeight = MAX_PHASE - phase
	local shieldW = W.kingShield or 14

	if wKingSq ~= -1 then
		local wi = bit.bxor(wKingSq, 56) + 1
		local mg = values[P_KING] + pst[P_KING][wi]
		local eg = values[P_KING] + kingEgPst[wi]
		score = score + math.floor((mg * phase + eg * egWeight) / MAX_PHASE)
		if phase >= 8 then
			local kf = wKingSq % 8
			local kr = (wKingSq - kf) / 8
			local shield = 0
			if kr <= 1 then
				for df = -1, 1 do
					local nf = kf + df
					if nf >= 0 and nf <= 7 then
						if b[(kr + 1) * 8 + nf] == P_PAWN then
							shield = shield + shieldW
						elseif b[(kr + 2) * 8 + nf] == P_PAWN then
							shield = shield + math.floor(shieldW * 0.5)
						elseif wp[nf + 1] == 0 then
							shield = shield - shieldW
						end
					end
				end
			end
			score = score + math.floor((shield * phase) / MAX_PHASE)
		end
	end
	if bKingSq ~= -1 then
		local bi = bKingSq + 1
		local mg = values[P_KING] + pst[P_KING][bi]
		local eg = values[P_KING] + kingEgPst[bi]
		score = score - math.floor((mg * phase + eg * egWeight) / MAX_PHASE)
		if phase >= 8 then
			local kf = bKingSq % 8
			local kr = (bKingSq - kf) / 8
			local shield = 0
			if kr >= 6 then
				for df = -1, 1 do
					local nf = kf + df
					if nf >= 0 and nf <= 7 then
						if b[(kr - 1) * 8 + nf] == -P_PAWN then
							shield = shield + shieldW
						elseif b[(kr - 2) * 8 + nf] == -P_PAWN then
							shield = shield + math.floor(shieldW * 0.5)
						elseif bp[nf + 1] == 0 then
							shield = shield - shieldW
						end
					end
				end
			end
			score = score - math.floor((shield * phase) / MAX_PHASE)
		end
	end

	-- Rook on open/semi-open file & 7th rank
	local rOpen = W.rookOpenFile or 26
	local rSemi = W.rookSemiOpen or 13
	local r7th = W.rookSeventh or 22
	for i = 1, #whiteRooks do
		local s = whiteRooks[i]
		local f = (s % 8) + 1
		local r = (s - (s % 8)) / 8
		if wp[f] == 0 then
			score = score + (bp[f] == 0 and rOpen or rSemi)
		end
		if r == 6 then score = score + r7th end
	end
	for i = 1, #blackRooks do
		local s = blackRooks[i]
		local f = (s % 8) + 1
		local r = (s - (s % 8)) / 8
		if bp[f] == 0 then
			score = score - (wp[f] == 0 and rOpen or rSemi)
		end
		if r == 1 then score = score - r7th end
	end

	-- Knight outposts (ranks 4..6 supported by friendly pawn, unassailable by enemy pawns)
	local outpostW = W.knightOutpost or 18
	for i = 1, #whiteKnights do
		local s = whiteKnights[i]
		local f = s % 8
		local r = (s - f) / 8
		if r >= 3 and r <= 5 then
			local supported = (f > 0 and b[(r - 1) * 8 + f - 1] == P_PAWN)
				or (f < 7 and b[(r - 1) * 8 + f + 1] == P_PAWN)
			if supported then
				local canAttack = (f > 0 and wMaxRankOnFile[f] > r) or (f < 7 and wMaxRankOnFile[f + 2] > r)
				if not canAttack then score = score + outpostW end
			end
		end
	end
	for i = 1, #blackKnights do
		local s = blackKnights[i]
		local f = s % 8
		local r = (s - f) / 8
		if r >= 2 and r <= 4 then
			local supported = (f > 0 and b[(r + 1) * 8 + f - 1] == -P_PAWN)
				or (f < 7 and b[(r + 1) * 8 + f + 1] == -P_PAWN)
			if supported then
				local canAttack = (f > 0 and bMinRankOnFile[f] < r) or (f < 7 and bMinRankOnFile[f + 2] < r)
				if not canAttack then score = score - outpostW end
			end
		end
	end

	-- Passed pawn bonuses (with extra bonus if defended by adjacent friendly pawn)
	if passedTable then
		for i = 1, #whitePawns do
			local s = whitePawns[i]
			local f = (s % 8) + 1
			local r = (s - (s % 8)) / 8
			local blocked = false
			for df = -1, 1 do
				local nf = f + df
				if nf >= 1 and nf <= 8 and wMaxRankOnFile[nf] > r then
					blocked = true
					break
				end
			end
			if not blocked then
				local baseB = passedTable[r + 1] or 0
				local defended = (f > 1 and b[(r - 1) * 8 + (f - 2)] == P_PAWN)
					or (f < 8 and b[(r - 1) * 8 + f] == P_PAWN)
				score = score + baseB + (defended and math.floor(baseB * 0.25) or 0)
			end
		end
		for i = 1, #blackPawns do
			local s = blackPawns[i]
			local f = (s % 8) + 1
			local r = (s - (s % 8)) / 8
			local blocked = false
			for df = -1, 1 do
				local nf = f + df
				if nf >= 1 and nf <= 8 and bMinRankOnFile[nf] < r then
					blocked = true
					break
				end
			end
			if not blocked then
				local baseB = passedTable[8 - r] or 0
				local defended = (f > 1 and b[(r + 1) * 8 + (f - 2)] == -P_PAWN)
					or (f < 8 and b[(r + 1) * 8 + f] == -P_PAWN)
				score = score - baseB - (defended and math.floor(baseB * 0.25) or 0)
			end
		end
	end

	-- Undeveloped back-rank minor piece penalty in opening/middlegame
	if phase >= 16 then
		local devPen = 14
		for _, sq in ipairs({ 1, 2, 5, 6 }) do
			if b[sq] == P_KNIGHT or b[sq] == P_BISHOP then score = score - devPen end
		end
		for _, sq in ipairs({ 57, 58, 61, 62 }) do
			if b[sq] == -P_KNIGHT or b[sq] == -P_BISHOP then score = score + devPen end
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
