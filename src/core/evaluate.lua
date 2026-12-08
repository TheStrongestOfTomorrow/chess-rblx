--!optimize 2
-- src/core/evaluate.lua
-- Tapered Material + Piece-Square Table (MG/EG King interpolation) +
-- Mobility + Rook Open/7th + King Safety Pawn Shield + Knight Outposts +
-- Passed/Connected/Doubled/Isolated Pawns evaluation. Positive = WHITE (centipawns).
-- Every term is exposed on DEFAULT weights and mirrored in extractFeatures(pos)
-- so Stockfish Texel distillation trains exact coefficients 1:1.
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
	 -3,  0,  5,  5,  5,  5,  0, -3,
	-10,  2,  5,  5,  5,  5,  2,-10,
	-10,  0,  3,  0,  0,  3,  0,-10,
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
	mobilityKnight = 4,
	mobilityBishop = 4,
	mobilityRook = 3,
	mobilityQueen = 2,
	devPenalty = 14,
	tempo = 0,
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

local function analyzeBoard(pos)
	local b = pos.board
	local phase = 0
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
	local matCnt = { 0, 0, 0, 0, 0, 0 }
	local pstTerms = {} -- list of { pieceType, sqIdx1, sign }
	local mobN, mobB, mobR, mobQ = 0, 0, 0, 0

	for s = 0, 63 do
		local p = b[s]
		if p ~= 0 then
			local t, isWhite = B.typeOf(p), (p > 0)
			local sign = isWhite and 1 or -1
			phase = phase + (PHASE_WEIGHT[t] or 0)
			if t == P_KING then
				if isWhite then wKingSq = s else bKingSq = s end
			else
				matCnt[t] = matCnt[t] + sign
				local idx = isWhite and bit.bxor(s, 56) or s
				pstTerms[#pstTerms + 1] = { t, idx + 1, sign }
				local f = s % 8
				local r = (s - f) / 8

				if t == P_KNIGHT then
					mobN = mobN + sign * (countMobility(b, f, r, sign, KNIGHT_D, false) - 4)
					if isWhite then whiteKnights[#whiteKnights + 1] = s else blackKnights[#blackKnights + 1] = s end
				elseif t == P_BISHOP then
					mobB = mobB + sign * (countMobility(b, f, r, sign, BISHOP_D, true) - 6)
					if isWhite then wBishops = wBishops + 1 else bBishops = bBishops + 1 end
				elseif t == P_ROOK then
					mobR = mobR + sign * (countMobility(b, f, r, sign, ROOK_D, true) - 6)
					if isWhite then whiteRooks[#whiteRooks + 1] = s else blackRooks[#blackRooks + 1] = s end
				elseif t == P_QUEEN then
					mobQ = mobQ + sign * (countMobility(b, f, r, sign, ALL_D, true) - 10)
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
			end
		end
	end

	if phase > MAX_PHASE then phase = MAX_PHASE end
	local egWeight = MAX_PHASE - phase

	-- King shield units (half-units: +2 = rank+1 pawn, +1 = rank+2 pawn, -2 = open file)
	local shieldUnits = 0
	if phase >= 8 then
		if wKingSq ~= -1 then
			local kf = wKingSq % 8
			local kr = (wKingSq - kf) / 8
			if kr <= 1 then
				for df = -1, 1 do
					local nf = kf + df
					if nf >= 0 and nf <= 7 then
						if b[(kr + 1) * 8 + nf] == P_PAWN then
							shieldUnits = shieldUnits + 1
						elseif b[(kr + 2) * 8 + nf] == P_PAWN then
							shieldUnits = shieldUnits + 0.5
						elseif wp[nf + 1] == 0 then
							shieldUnits = shieldUnits - 1
						end
					end
				end
			end
		end
		if bKingSq ~= -1 then
			local kf = bKingSq % 8
			local kr = (bKingSq - kf) / 8
			if kr >= 6 then
				for df = -1, 1 do
					local nf = kf + df
					if nf >= 0 and nf <= 7 then
						if b[(kr - 1) * 8 + nf] == -P_PAWN then
							shieldUnits = shieldUnits - 1
						elseif b[(kr - 2) * 8 + nf] == -P_PAWN then
							shieldUnits = shieldUnits - 0.5
						elseif bp[nf + 1] == 0 then
							shieldUnits = shieldUnits + 1
						end
					end
				end
			end
		end
	end

	local openFiles, semiOpenFiles, seventhRank = 0, 0, 0
	for i = 1, #whiteRooks do
		local s = whiteRooks[i]
		local f = (s % 8) + 1
		local r = (s - (s % 8)) / 8
		if wp[f] == 0 then
			if bp[f] == 0 then openFiles = openFiles + 1 else semiOpenFiles = semiOpenFiles + 1 end
		end
		if r == 6 then seventhRank = seventhRank + 1 end
	end
	for i = 1, #blackRooks do
		local s = blackRooks[i]
		local f = (s % 8) + 1
		local r = (s - (s % 8)) / 8
		if bp[f] == 0 then
			if wp[f] == 0 then openFiles = openFiles - 1 else semiOpenFiles = semiOpenFiles - 1 end
		end
		if r == 1 then seventhRank = seventhRank - 1 end
	end

	local outposts = 0
	for i = 1, #whiteKnights do
		local s = whiteKnights[i]
		local f = s % 8
		local r = (s - f) / 8
		if r >= 3 and r <= 5 then
			local supported = (f > 0 and b[(r - 1) * 8 + f - 1] == P_PAWN)
				or (f < 7 and b[(r - 1) * 8 + f + 1] == P_PAWN)
			if supported then
				local canAttack = (f > 0 and wMaxRankOnFile[f] > r) or (f < 7 and wMaxRankOnFile[f + 2] > r)
				if not canAttack then outposts = outposts + 1 end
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
				if not canAttack then outposts = outposts - 1 end
			end
		end
	end

	local passedUnits = { 0, 0, 0, 0, 0, 0, 0, 0 }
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
			local defended = (f > 1 and b[(r - 1) * 8 + (f - 2)] == P_PAWN)
				or (f < 8 and b[(r - 1) * 8 + f] == P_PAWN)
			passedUnits[r + 1] = passedUnits[r + 1] + (defended and 1.25 or 1.0)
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
			local defended = (f > 1 and b[(r + 1) * 8 + (f - 2)] == -P_PAWN)
				or (f < 8 and b[(r + 1) * 8 + f] == -P_PAWN)
			passedUnits[8 - r] = passedUnits[8 - r] - (defended and 1.25 or 1.0)
		end
	end

	local devUnits = 0
	if phase >= 16 then
		for _, sq in ipairs({ 1, 2, 5, 6 }) do
			if b[sq] == P_KNIGHT or b[sq] == P_BISHOP then devUnits = devUnits + 1 end
		end
		for _, sq in ipairs({ 57, 58, 61, 62 }) do
			if b[sq] == -P_KNIGHT or b[sq] == -P_BISHOP then devUnits = devUnits - 1 end
		end
	end

	local bishopPairs = ((wBishops >= 2) and 1 or 0) - ((bBishops >= 2) and 1 or 0)
	local doubledCnt, isolatedCnt = 0, 0
	for f = 1, 8 do
		if wp[f] > 1 then doubledCnt = doubledCnt + (wp[f] - 1) end
		if bp[f] > 1 then doubledCnt = doubledCnt - (bp[f] - 1) end
		local wl = (f > 1) and wp[f - 1] or 0
		local wr = (f < 8) and wp[f + 1] or 0
		if wp[f] > 0 and wl == 0 and wr == 0 then isolatedCnt = isolatedCnt + 1 end
		local bl = (f > 1) and bp[f - 1] or 0
		local br = (f < 8) and bp[f + 1] or 0
		if bp[f] > 0 and bl == 0 and br == 0 then isolatedCnt = isolatedCnt - 1 end
	end

	return {
		phase = phase,
		egWeight = egWeight,
		matCnt = matCnt,
		pstTerms = pstTerms,
		wKingIdx = (wKingSq ~= -1) and (bit.bxor(wKingSq, 56) + 1) or nil,
		bKingIdx = (bKingSq ~= -1) and (bKingSq + 1) or nil,
		shieldUnits = shieldUnits,
		mobN = mobN,
		mobB = mobB,
		mobR = mobR,
		mobQ = mobQ,
		openFiles = openFiles,
		semiOpenFiles = semiOpenFiles,
		seventhRank = seventhRank,
		outposts = outposts,
		passedUnits = passedUnits,
		devUnits = devUnits,
		bishopPairs = bishopPairs,
		doubledCnt = doubledCnt,
		isolatedCnt = isolatedCnt,
		tempo = pos.side,
	}
end

local function evaluate(pos, weights)
	local W = weights or DEFAULT
	local values, pst = W.values, W.pst
	local kingEgPst = W.kingEndgamePst or PST_KING_EG
	local passedTable = W.passedPawn or PASSED_PAWN
	local f = analyzeBoard(pos)
	local score = 0

	for t = 1, 5 do
		if f.matCnt[t] ~= 0 then
			score = score + f.matCnt[t] * values[t]
		end
	end
	for i = 1, #f.pstTerms do
		local term = f.pstTerms[i]
		score = score + term[3] * pst[term[1]][term[2]]
	end

	score = score
		+ f.mobN * (W.mobilityKnight or 4)
		+ f.mobB * (W.mobilityBishop or 4)
		+ f.mobR * (W.mobilityRook or 3)
		+ f.mobQ * (W.mobilityQueen or 2)

	if f.wKingIdx then
		local mg = pst[P_KING][f.wKingIdx]
		local eg = kingEgPst[f.wKingIdx]
		score = score + math.floor((mg * f.phase + eg * f.egWeight) / MAX_PHASE)
	end
	if f.bKingIdx then
		local mg = pst[P_KING][f.bKingIdx]
		local eg = kingEgPst[f.bKingIdx]
		score = score - math.floor((mg * f.phase + eg * f.egWeight) / MAX_PHASE)
	end
	if f.shieldUnits ~= 0 then
		local shieldW = W.kingShield or 14
		score = score + math.floor((f.shieldUnits * shieldW * f.phase) / MAX_PHASE)
	end

	score = score
		+ f.openFiles * (W.rookOpenFile or 26)
		+ f.semiOpenFiles * (W.rookSemiOpen or 13)
		+ f.seventhRank * (W.rookSeventh or 22)
		+ f.outposts * (W.knightOutpost or 18)

	if passedTable then
		for r = 1, 8 do
			if f.passedUnits[r] ~= 0 then
				local term = f.passedUnits[r] * (passedTable[r] or 0)
				score = score + ((term >= 0) and math.floor(term) or -math.floor(-term))
			end
		end
	end

	score = score
		- f.devUnits * (W.devPenalty or 14)
		+ f.bishopPairs * (W.bishopPair or 0)
		- f.doubledCnt * (W.doubledPawn or 20)
		- f.isolatedCnt * (W.isolatedPawn or 15)
		+ f.tempo * (W.tempo or 0)

	return score
end

-- Extract fixed-order 470-element sparse float vector matching W weights 1:1 for Stockfish Texel training:
--   [1..5]     values[1..5]
--   [6..325]   pst[1..5][1..64] (5 * 64 = 320)
--   [326..389] pst[6][1..64] (MG king PST weighted by phase/24)
--   [390..453] kingEndgamePst[1..64] (EG king PST weighted by (24-phase)/24)
--   [454..461] passedPawn[1..8]
--   [462]      doubledPawn (negated sign so dot product adds)
--   [463]      isolatedPawn (negated sign)
--   [464]      bishopPair
--   [465]      rookOpenFile
--   [466]      rookSemiOpen
--   [467]      rookSeventh
--   [468]      knightOutpost
--   [469]      kingShield (weighted by phase/24)
--   [470]      mobilityKnight
--   [471]      mobilityBishop
--   [472]      mobilityRook
--   [473]      mobilityQueen
--   [474]      devPenalty (negated sign)
--   [475]      tempo
local FEATURE_DIM = 475

local function extractFeatures(pos)
	local f = analyzeBoard(pos)
	local sparse = {}
	local function add(idx, val)
		if val ~= 0 then
			sparse[idx] = (sparse[idx] or 0) + val
		end
	end
	for t = 1, 5 do
		add(t, f.matCnt[t])
	end
	for i = 1, #f.pstTerms do
		local term = f.pstTerms[i]
		local base = 5 + (term[1] - 1) * 64
		add(base + term[2], term[3])
	end
	local pRatio = f.phase / MAX_PHASE
	local egRatio = f.egWeight / MAX_PHASE
	if f.wKingIdx then
		add(325 + f.wKingIdx, pRatio)
		add(389 + f.wKingIdx, egRatio)
	end
	if f.bKingIdx then
		add(325 + f.bKingIdx, -pRatio)
		add(389 + f.bKingIdx, -egRatio)
	end
	for r = 1, 8 do
		add(453 + r, f.passedUnits[r])
	end
	add(462, -f.doubledCnt)
	add(463, -f.isolatedCnt)
	add(464, f.bishopPairs)
	add(465, f.openFiles)
	add(466, f.semiOpenFiles)
	add(467, f.seventhRank)
	add(468, f.outposts)
	add(469, f.shieldUnits * pRatio)
	add(470, f.mobN)
	add(471, f.mobB)
	add(472, f.mobR)
	add(473, f.mobQ)
	add(474, -f.devUnits)
	add(475, f.tempo)
	return sparse, FEATURE_DIM
end

local function packWeights(W)
	W = W or DEFAULT
	local vec = {}
	for t = 1, 5 do vec[t] = W.values[t] or 0 end
	for t = 1, 5 do
		local p = W.pst[t]
		local base = 5 + (t - 1) * 64
		for i = 1, 64 do vec[base + i] = p[i] or 0 end
	end
	local kp = W.pst[P_KING]
	local kep = W.kingEndgamePst or PST_KING_EG
	for i = 1, 64 do
		vec[325 + i] = kp[i] or 0
		vec[389 + i] = kep[i] or 0
	end
	local pp = W.passedPawn or PASSED_PAWN
	for i = 1, 8 do vec[453 + i] = pp[i] or 0 end
	vec[462] = W.doubledPawn or 20
	vec[463] = W.isolatedPawn or 15
	vec[464] = W.bishopPair or 30
	vec[465] = W.rookOpenFile or 26
	vec[466] = W.rookSemiOpen or 13
	vec[467] = W.rookSeventh or 22
	vec[468] = W.knightOutpost or 18
	vec[469] = W.kingShield or 14
	vec[470] = W.mobilityKnight or 4
	vec[471] = W.mobilityBishop or 4
	vec[472] = W.mobilityRook or 3
	vec[473] = W.mobilityQueen or 2
	vec[474] = W.devPenalty or 14
	vec[475] = W.tempo or 0
	return vec
end

local function unpackWeights(vec, id, name)
	local values = { 100, 320, 335, 500, 900, 0 }
	for t = 1, 5 do values[t] = math.floor((vec[t] or values[t]) + 0.5) end
	local pst = {}
	for t = 1, 5 do
		local p = {}
		local base = 5 + (t - 1) * 64
		for i = 1, 64 do p[i] = math.floor((vec[base + i] or 0) + 0.5) end
		pst[t] = p
	end
	local kp, kep = {}, {}
	for i = 1, 64 do
		kp[i] = math.floor((vec[325 + i] or 0) + 0.5)
		kep[i] = math.floor((vec[389 + i] or 0) + 0.5)
	end
	pst[6] = kp
	local pp = {}
	for i = 1, 8 do pp[i] = math.floor((vec[453 + i] or 0) + 0.5) end
	return {
		id = id or "trained",
		name = name or "Stockfish-Trained Eval",
		values = values,
		pst = pst,
		kingEndgamePst = kep,
		passedPawn = pp,
		doubledPawn = math.floor((vec[462] or 20) + 0.5),
		isolatedPawn = math.floor((vec[463] or 15) + 0.5),
		bishopPair = math.floor((vec[464] or 30) + 0.5),
		rookOpenFile = math.floor((vec[465] or 26) + 0.5),
		rookSemiOpen = math.floor((vec[466] or 13) + 0.5),
		rookSeventh = math.floor((vec[467] or 22) + 0.5),
		knightOutpost = math.floor((vec[468] or 18) + 0.5),
		kingShield = math.floor((vec[469] or 14) + 0.5),
		mobilityKnight = math.floor((vec[470] or 4) + 0.5),
		mobilityBishop = math.floor((vec[471] or 4) + 0.5),
		mobilityRook = math.floor((vec[472] or 3) + 0.5),
		mobilityQueen = math.floor((vec[473] or 2) + 0.5),
		devPenalty = math.floor((vec[474] or 14) + 0.5),
		tempo = math.floor((vec[475] or 0) + 0.5),
	}
end

local function dotFeatures(sparse, vec)
	local s = 0
	for idx, val in pairs(sparse) do
		s = s + val * (vec[idx] or 0)
	end
	return s
end

local M = {}
M.DEFAULT = DEFAULT
M.FEATURE_DIM = FEATURE_DIM
M.evaluate = evaluate
M.extractFeatures = extractFeatures
M.packWeights = packWeights
M.unpackWeights = unpackWeights
M.dotFeatures = dotFeatures
return M
