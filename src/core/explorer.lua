--!optimize 2
-- src/core/explorer.lua
-- Opening Explorer (ECO continuations + Gambit book tags) & Tactical Threat Scanner
-- (finds hanging pieces, attacked targets, and undefended defenders in any position).
local B = require("src.core.board")
local Mv = require("src.core.moves")
local FEN = require("src.core.fen")
local Book = require("src.core.book")
local Openings = require("src.core.openings")
local EV = require("src.core.evaluate")

local M = {}

local PIECE_VALUES = {
	[1] = 1,
	[2] = 3,
	[3] = 3,
	[4] = 5,
	[5] = 9,
	[6] = 100,
}

local PIECE_NAMES = {
	[1] = "Pawn",
	[2] = "Knight",
	[3] = "Bishop",
	[4] = "Rook",
	[5] = "Queen",
	[6] = "King",
}

-- Returns sorted legal continuations that appear in the Opening Catalog or Book.
function M.explore(pos, limit)
	if not pos then return {} end
	local maxItems = tonumber(limit) or 8
	local legal = Mv.legal(pos)
	local isMain = Book.candidates(pos, { gambitBook = false })
	local isGam = Book.candidates(pos, { gambitBook = true })
	local out = {}

	for i = 1, #legal do
		local m = legal[i]
		local san = FEN.toSAN(pos, m)
		local uci = FEN.toUCI(m)
		local p2 = B.clone(pos)
		B.applyMove(p2, m)
		local eco = Openings.lookupPosition(p2)
		local mainHit, gamHit = false, false
		for _, bm in ipairs(isMain) do
			if bm.from == m.from and bm.to == m.to and bm.promo == m.promo then mainHit = true break end
		end
		for _, gm in ipairs(isGam) do
			if gm.from == m.from and gm.to == m.to and gm.promo == m.promo then gamHit = true break end
		end
		if eco or mainHit or gamHit then
			local priority = (mainHit and 3 or 0) + (gamHit and 2 or 0) + (eco and 1 or 0)
			local tag = gamHit and not mainHit and "Gambit" or (mainHit and "Mainline" or "Theory")
			out[#out + 1] = {
				uci = uci,
				san = san,
				from = m.from,
				to = m.to,
				eco = eco and eco.eco or "",
				name = eco and eco.name or ("Book " .. san),
				tag = tag,
				priority = priority,
			}
		end
	end
	table.sort(out, function(a, b)
		if a.priority ~= b.priority then return a.priority > b.priority end
		return a.san < b.san
	end)
	while #out > maxItems do
		table.remove(out)
	end
	return out
end

-- Scans `side` (default: side to move) for hanging / under-defended pieces attacked by opponent.
function M.findThreats(pos, targetSide)
	if not pos then return {} end
	local side = targetSide or pos.side
	local opp = -side
	local threats = {}

	for sq = 0, 63 do
		local p = pos.board[sq]
		if p ~= 0 and ((side == B.WHITE and p > 0) or (side == B.BLACK and p < 0)) then
			local pt = math.abs(p)
			if pt <= 5 then
				local attacked = B.isSquareAttacked(pos.board, sq, opp)
				if attacked then
					local defended = B.isSquareAttacked(pos.board, sq, side)
					local val = PIECE_VALUES[pt] or 1
					threats[#threats + 1] = {
						square = sq,
						squareName = FEN.squareName(sq),
						piece = p,
						pieceName = PIECE_NAMES[pt] or "Piece",
						value = val,
						hanging = not defended,
						label = defended and "Attacked" or "HANGING!",
					}
				end
			end
		end
	end

	table.sort(threats, function(a, b)
		if a.hanging ~= b.hanging then return a.hanging end
		return a.value > b.value
	end)
	return threats
end

-- Computes WDL win probabilities & positional factor breakdown for any board.
function M.positionalReport(pos)
	if not pos then return nil end
	local wMat, bMat = 0, 0
	local centerSq = { [27] = true, [28] = true, [35] = true, [36] = true }
	local wCenter, bCenter = 0, 0
	for sq = 0, 63 do
		local p = pos.board[sq]
		if p ~= 0 then
			local pt = math.abs(p)
			local val = PIECE_VALUES[pt] or 0
			if p > 0 then
				wMat = wMat + val
				if centerSq[sq] then wCenter = wCenter + 1 end
			else
				bMat = bMat + val
				if centerSq[sq] then bCenter = bCenter + 1 end
			end
		end
	end
	local legalCnt = #Mv.legal(pos)
	local rawEval = EV.evaluate(pos)
	local whiteCp = (pos.side == B.WHITE) and rawEval or -rawEval
	local winProb = 100.0 / (1.0 + math.exp(-0.00368208 * math.max(-2000, math.min(2000, whiteCp))))
	local drawProb = math.max(5, math.floor(38 * math.exp(-math.abs(whiteCp) / 380) + 0.5))
	local winWhite = math.max(1, math.min(99 - drawProb, math.floor(winProb * (100 - drawProb) / 100 + 0.5)))
	local winBlack = math.max(0, 100 - drawProb - winWhite)
	local threatsSide = M.findThreats(pos, pos.side)
	local hangingCnt = 0
	for i = 1, #threatsSide do
		if threatsSide[i].hanging then hangingCnt = hangingCnt + 1 end
	end
	return {
		whiteCp = whiteCp,
		materialDiff = wMat - bMat,
		centerDiff = wCenter - bCenter,
		legalMoves = legalCnt,
		hangingCount = hangingCnt,
		threats = threatsSide,
		wdl = { white = winWhite, draw = drawProb, black = winBlack },
	}
end

return M
