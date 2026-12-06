--!optimize 2
-- src/core/engine.lua
-- Public engine facade: ties together board, moves, search, FEN/PGN, evaluation,
-- difficulty/ELO presets, and Perft verification. Pure Luau/Lua.
local B = require("src.core.board")
local Mv = require("src.core.moves")
local SR = require("src.core.search")
local FEN = require("src.core.fen")
local EV = require("src.core.evaluate")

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

M.PRESETS = {
	{ id = "beginner",     label = "Beginner (~800)",      depth = 2, time = 0.40 },
	{ id = "casual",       label = "Casual (~1200)",       depth = 3, time = 0.70 },
	{ id = "intermediate", label = "Intermediate (~1500)", depth = 4, time = 1.00 },
	{ id = "strong",       label = "Strong (~1800)",       depth = 5, time = 1.25 },
	{ id = "expert",       label = "Expert (~2100)",       depth = 6, time = 1.60 },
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

function M.gameStatus(pos)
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
	return inCheck and "check" or "ongoing", nil
end

function M.search(pos, opts)
	opts = opts or {}
	local p = M.preset(opts.preset or M.DEFAULT_PRESET)
	return SR.search(pos, {
		timeLimit = opts.timeLimit or p.time,
		maxDepth = opts.maxDepth or p.depth,
		yield = opts.yield,
		clock = opts.clock,
		weights = opts.weights,
		ttSize = opts.ttSize,
		yieldEvery = opts.yieldEvery or 2500,
		frameBudget = opts.frameBudget,
	})
end

function M.bestMove(pos, opts)
	return M.search(pos, opts)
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
		local san = FEN.toSAN(pos, m)
		local prev = B.applyMove(pos, m)
		local n = M.perft(pos, depth - 1)
		B.unmake(pos, m, prev)
		total = total + n
		lines[#lines + 1] = san .. ": " .. tostring(n)
	end
	return total, lines
end

return M
