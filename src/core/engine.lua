--!optimize 2
-- src/core/engine.lua
-- Public engine facade: ties together board, moves, search, FEN/PGN, evaluation,
-- opening book, ECO opening detection, draw rules, ELO presets, and Perft.
local B = require("src.core.board")
local Mv = require("src.core.moves")
local SR = require("src.core.search")
local FEN = require("src.core.fen")
local EV = require("src.core.evaluate")
local Zob = require("src.core.zobrist")
local Book = require("src.core.book")
local Openings = require("src.core.openings")

local M = {}

M.WHITE = B.WHITE
M.BLACK = B.BLACK
M.P_PAWN = B.P_PAWN
M.P_KNIGHT = B.P_KNIGHT
M.P_BISHOP = B.P_BISHOP
M.P_ROOK = B.P_ROOK
M.P_QUEEN = B.P_QUEEN
M.P_KING = B.P_KING
M.sq = B.sq
M.fileOf = B.fileOf
M.rankOf = B.rankOf
M.typeOf = B.typeOf
M.colorOf = B.colorOf

M.initialPosition = B.initialPosition
M.clone = B.clone
M.fromFEN = B.fromFEN
M.toFEN = B.toFEN
M.make = B.make
M.unmake = B.unmake
M.applyMove = B.applyMove
M.legalMoves = Mv.legal
M.pseudoMoves = Mv.pseudo
M.isSquareAttacked = B.isSquareAttacked
M.findKing = B.findKing

M.squareName = FEN.squareName
M.parseSquare = FEN.parseSquare
M.toUCI = FEN.toUCI
M.matchUCI = FEN.matchUCI
M.toSAN = FEN.toSAN
M.matchSAN = FEN.matchSAN
M.exportPGN = FEN.exportPGN
M.importPGN = FEN.importPGN
M.evaluate = EV.evaluate
M.DEFAULT_WEIGHTS = EV.DEFAULT
M.extractFeatures = EV.extractFeatures
M.packWeights = EV.packWeights
M.unpackWeights = EV.unpackWeights
M.dotFeatures = EV.dotFeatures
M.bookMove = Book.pick
M.validateBook = Book.validateAll
M.detectOpening = Openings.detect
M.lookupOpening = Openings.lookupPosition
M.validateOpenings = Openings.validateAll
M.openingCount = Openings.count
M.see = SR.seeCapture

M.PRESETS = {
	{ id = "beginner",     label = "Beginner (~850)",      depth = 2, time = 0.35, noise = 125, maxDrop = 260, multiPv = 5, bookMaxMoves = 2 },
	{ id = "casual",       label = "Casual (~1200)",       depth = 3, time = 0.65, noise = 82,  maxDrop = 175, multiPv = 4, bookMaxMoves = 5 },
	{ id = "intermediate", label = "Intermediate (~1550)", depth = 4, time = 1.00, noise = 0,   maxDrop = 0,   multiPv = 1 },
	{ id = "strong",       label = "Strong (~1750)",       depth = 6, time = 2.20, noise = 0,   maxDrop = 0,   multiPv = 1 },
	{ id = "expert",       label = "Expert (~1900+)",      depth = 8, time = 3.50, noise = 0,   maxDrop = 0,   multiPv = 1 },
}
M.DEFAULT_PRESET = "intermediate"

function M.preset(id)
	for i = 1, #M.PRESETS do
		if M.PRESETS[i].id == id then
			return M.PRESETS[i]
		end
	end
	return M.PRESETS[3]
end

function M.positionKey(pos)
	return Zob.id(pos.key)
end

-- Detects FIDE dead material draws: K vs K, K+N vs K, K+B vs K,
-- and K+B vs K+B with bishops on the same square color.
function M.insufficientMaterial(board)
	local wMinors, bMinors = 0, 0
	local wBishopColor, bBishopColor = nil, nil
	for s = 0, 63 do
		local p = board[s]
		if p ~= 0 then
			local t = B.typeOf(p)
			if t == B.P_PAWN or t == B.P_ROOK or t == B.P_QUEEN then
				return false
			elseif t == B.P_KNIGHT then
				if p > 0 then wMinors = wMinors + 1 else bMinors = bMinors + 1 end
				if (wMinors + bMinors) > 1 then return false end
			elseif t == B.P_BISHOP then
				local sqCol = ((s % 8) + ((s - (s % 8)) / 8)) % 2
				if p > 0 then
					wMinors = wMinors + 1
					if wBishopColor == nil then wBishopColor = sqCol end
				else
					bMinors = bMinors + 1
					if bBishopColor == nil then bBishopColor = sqCol end
				end
			end
		end
	end
	local total = wMinors + bMinors
	if total <= 1 then return true end
	if wMinors == 1 and bMinors == 1 and wBishopColor ~= nil and wBishopColor == bBishopColor then
		return true
	end
	return false
end

function M.gameStatus(pos, repCounts)
	local moves = Mv.legal(pos)
	local kingSq = B.findKing(pos.board, pos.side)
	local inCheck = B.isSquareAttacked(pos.board, kingSq, -pos.side)
	if #moves == 0 then
		if inCheck then
			return "checkmate", (pos.side == 1) and "0-1" or "1-0"
		end
		return "stalemate", "1/2-1/2"
	end
	if pos.halfmove >= 100 then
		return "fifty-move", "1/2-1/2"
	end
	if repCounts and (repCounts[Zob.id(pos.key)] or 0) >= 3 then
		return "threefold", "1/2-1/2"
	end
	if M.insufficientMaterial(pos.board) then
		return "insufficient", "1/2-1/2"
	end
	return inCheck and "check" or "ongoing", nil
end

function M.search(pos, opts)
	opts = opts or {}
	local p = M.preset(opts.preset or M.DEFAULT_PRESET)
	if opts.useBook == true then
		local maxBookMoves = opts.bookMaxMoves or p.bookMaxMoves
		if not maxBookMoves or (pos.fullmove or 1) <= maxBookMoves then
			local useGambits = opts.gambitBook
			if useGambits == nil and opts.weights and opts.weights.id == "aggressive" then
				useGambits = true
			end
			local bm = Book.pick(pos, { deterministic = opts.deterministicBook, gambitBook = useGambits })
			if bm then
				return bm, 0, 1, 1, { bm }
			end
		end
	end
	return SR.search(pos, {
		timeLimit = opts.timeLimit or p.time,
		maxDepth = opts.maxDepth or p.depth,
		maxNodes = opts.maxNodes,
		yield = opts.yield,
		clock = opts.clock,
		weights = opts.weights,
		ttSize = opts.ttSize,
		yieldEvery = opts.yieldEvery or 2500,
		frameBudget = opts.frameBudget,
		repCounts = opts.repCounts,
		nullMove = opts.nullMove,
		lmr = opts.lmr,
		exact = opts.exact,
		noise = (opts.noise ~= nil) and opts.noise or p.noise,
		maxDrop = opts.maxDrop or p.maxDrop,
		multiPv = opts.multiPv or p.multiPv,
		rng = opts.rng,
	})
end

function M.bestMove(pos, opts)
	return M.search(pos, opts)
end

function M.analyze(pos, opts)
	opts = opts or {}
	local best, score, nodes, depth, pv = M.search(pos, {
		timeLimit = opts.timeLimit or 1.2,
		maxDepth = opts.maxDepth or 6,
		weights = opts.weights,
		repCounts = opts.repCounts,
		yield = opts.yield,
		clock = opts.clock,
		yieldEvery = opts.yieldEvery,
		frameBudget = opts.frameBudget,
		useBook = false,
		exact = true,
		noise = 0,
		multiPv = 1,
	})
	local whiteScore = (pos.side == B.WHITE) and (score or 0) or -(score or 0)
	local pvSan = {}
	if pv and #pv > 0 then
		local cloneP = B.clone(pos)
		for i = 1, #pv do
			pvSan[i] = FEN.toSAN(cloneP, pv[i])
			B.applyMove(cloneP, pv[i])
		end
	end
	return {
		bestMove = best,
		bestUCI = best and FEN.toUCI(best) or nil,
		bestSAN = (best and pvSan[1]) or (best and FEN.toSAN(pos, best)) or nil,
		score = score or 0,
		whiteScore = whiteScore,
		nodes = nodes or 0,
		depth = depth or 0,
		pv = pv or {},
		pvSAN = pvSan,
	}
end

function M.perft(pos, depth)
	if depth == 0 then return 1 end
	local moves = Mv.legal(pos)
	if depth == 1 then return #moves end
	local nodes = 0
	for i = 1, #moves do
		local m = moves[i]
		local prev = B.applyMove(pos, m)
		nodes = nodes + M.perft(pos, depth - 1)
		B.unmake(pos, m, prev)
	end
	return nodes
end

function M.divide(pos, depth)
	local moves = Mv.legal(pos)
	local total = 0
	local lines = {}
	for i = 1, #moves do
		local m = moves[i]
		local prev = B.applyMove(pos, m)
		local n = M.perft(pos, depth - 1)
		B.unmake(pos, m, prev)
		total = total + n
		lines[#lines + 1] = FEN.toUCI(m) .. ": " .. tostring(n)
	end
	table.sort(lines)
	return total, lines
end

return M
