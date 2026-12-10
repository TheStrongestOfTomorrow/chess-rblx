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
local Puzzles = require("src.core.puzzles")
local Lessons = require("src.core.lessons")
local Repertoire = require("src.core.repertoire")
local Bots = require("src.core.bots")
local Coaches = require("src.core.coaches")
local Profile = require("src.core.profile")
local Variants = require("src.core.variants")
local Explorer = require("src.core.explorer")
local Studies = require("src.core.studies")
local Gauntlet = require("src.core.gauntlet")
local Trainer = require("src.core.trainer")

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
M.listOpenings = Openings.list
M.Puzzles = Puzzles
M.Lessons = Lessons
M.Repertoire = Repertoire
M.Bots = Bots
M.Coaches = Coaches
M.Profile = Profile
M.Variants = Variants
M.Explorer = Explorer
M.Studies = Studies
M.Gauntlet = Gauntlet
M.Trainer = Trainer
M.see = SR.seeCapture
M.moveKey = SR.moveKey

M.CLASSIFICATIONS = {
	brilliant  = { id = "brilliant",  label = "Brilliant",  symbol = "!!", color = { 27, 172, 166 },  order = 1 },
	great      = { id = "great",      label = "Great",      symbol = "!",  color = { 92, 139, 176 },  order = 2 },
	best       = { id = "best",       label = "Best",       symbol = "★",  color = { 129, 182, 76 },  order = 3 },
	excellent  = { id = "excellent",  label = "Excellent",  symbol = "✓",  color = { 150, 188, 75 },  order = 4 },
	good       = { id = "good",       label = "Good",       symbol = "",   color = { 127, 166, 80 },  order = 5 },
	book       = { id = "book",       label = "Book",       symbol = "BK", color = { 168, 136, 101 }, order = 6 },
	inaccuracy = { id = "inaccuracy", label = "Inaccuracy", symbol = "?!", color = { 247, 192, 69 },  order = 7 },
	mistake    = { id = "mistake",    label = "Mistake",    symbol = "?",  color = { 229, 143, 42 },  order = 8 },
	blunder    = { id = "blunder",    label = "Blunder",    symbol = "??", color = { 202, 52, 49 },   order = 9 },
}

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
		excludeMoveKey = opts.excludeMoveKey,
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
	local reqMultiPv = math.max(1, opts.multiPV or opts.multiPv or 1)
	local best, score, nodes, depth, pv, cands, seldepth = M.search(pos, {
		timeLimit = opts.timeLimit or 1.2,
		maxDepth = opts.maxDepth or 6,
		maxNodes = opts.maxNodes,
		excludeMoveKey = opts.excludeMoveKey,
		weights = opts.weights,
		repCounts = opts.repCounts,
		yield = opts.yield,
		clock = opts.clock,
		yieldEvery = opts.yieldEvery,
		frameBudget = opts.frameBudget,
		useBook = false,
		exact = true,
		noise = 0,
		multiPv = reqMultiPv,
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
	local lines = {}
	if cands and #cands > 0 then
		for i = 1, #cands do
			local c = cands[i]
			lines[i] = {
				move = c.move,
				uci = FEN.toUCI(c.move),
				san = FEN.toSAN(pos, c.move),
				score = c.score,
				whiteScore = (pos.side == B.WHITE) and c.score or -c.score,
			}
		end
	elseif best then
		lines[1] = {
			move = best,
			uci = FEN.toUCI(best),
			san = pvSan[1] or FEN.toSAN(pos, best),
			score = score or 0,
			whiteScore = whiteScore,
		}
	end
	return {
		bestMove = best,
		bestUCI = best and FEN.toUCI(best) or nil,
		bestSAN = (best and pvSan[1]) or (best and FEN.toSAN(pos, best)) or nil,
		score = score or 0,
		whiteScore = whiteScore,
		nodes = nodes or 0,
		depth = depth or 0,
		seldepth = seldepth or depth or 0,
		pv = pv or {},
		pvSAN = pvSan,
		lines = lines,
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

local PIECE_MAT = {
	[B.P_PAWN] = 100,
	[B.P_KNIGHT] = 320,
	[B.P_BISHOP] = 330,
	[B.P_ROOK] = 500,
	[B.P_QUEEN] = 900,
	[B.P_KING] = 0,
}

local function staticMaterialBalance(pos, side)
	local diff = 0
	for s = 0, 63 do
		local p = pos.board[s]
		if p ~= 0 then
			local v = PIECE_MAT[B.typeOf(p)] or 0
			if B.colorOf(p) == side then
				diff = diff + v
			else
				diff = diff - v
			end
		end
	end
	return diff
end

local function normalizeScoreForWin(cp)
	if not cp then return 0 end
	if cp >= 900000 then return 2000 end
	if cp <= -900000 then return -2000 end
	if cp > 2000 then return 2000 end
	if cp < -2000 then return -2000 end
	return cp
end

function M.winProbability(cp)
	local norm = normalizeScoreForWin(cp)
	return 100.0 / (1.0 + math.exp(-0.00368208 * norm))
end

local function moveAccuracyPct(winLoss)
	local acc = 103.1668 * math.exp(-0.04354 * math.max(0, winLoss)) - 3.1669
	return math.max(0, math.min(100, acc))
end

local function maxOppSeeOnMoveDest(posBefore, posAfter, move, values)
	local matVals = values or PIECE_MAT
	local oppMoves = Mv.legal(posAfter)
	local bestDestSee = 0
	local bestOtherSee = 0
	for i = 1, #oppMoves do
		local om = oppMoves[i]
		if om.cap ~= 0 or om.flag == "e" then
			local sc = SR.seeCapture(posAfter.board, om, matVals)
			if om.to == move.to and sc > bestDestSee then
				bestDestSee = sc
			elseif om.to ~= move.to and sc >= 250 and not B.isSquareAttacked(posBefore.board, om.to, -posBefore.side) and sc > bestOtherSee then
				bestOtherSee = sc
			end
		end
	end
	return math.max(bestDestSee, bestOtherSee), bestDestSee
end

local function emptyClassCounts()
	local counts = {}
	for k in pairs(M.CLASSIFICATIONS) do
		counts[k] = 0
	end
	return counts
end

-- Single-move analysis & classification (defaults to highest-rated "expert" search/weights).
function M.evaluateMove(posBefore, move, posAfter, opts)
	opts = opts or {}
	local depth = opts.maxDepth or 5
	local timeLimit = opts.timeLimit or 0.16
	local maxNodes = opts.maxNodes or 6000
	local weights = opts.weights or M.DEFAULT_WEIGHTS
	local yieldFn = opts.yield
	local ply = opts.ply or 1

	local preAna = M.analyze(posBefore, {
		preset = opts.preset or "expert",
		maxDepth = depth,
		timeLimit = timeLimit,
		maxNodes = maxNodes,
		weights = weights,
		repCounts = opts.repCounts,
		yield = yieldFn,
	})
	local bestM = preAna.bestMove
	local beforeMover = preAna.score or 0
	local isBestMove = bestM and (bestM.from == move.from and bestM.to == move.to and bestM.promo == move.promo)

	local afterMover
	if isBestMove then
		afterMover = beforeMover
	else
		local stAfter, resAfter = M.gameStatus(posAfter, opts.repCounts)
		if resAfter then
			afterMover = (stAfter == "checkmate") and SR.MATE or 0
		else
			local postAna = M.analyze(posAfter, {
				preset = opts.preset or "expert",
				maxDepth = math.max(3, depth - 1),
				timeLimit = math.max(0.08, timeLimit * 0.75),
				maxNodes = math.max(2500, math.floor(maxNodes * 0.7)),
				weights = weights,
				repCounts = opts.repCounts,
				yield = yieldFn,
			})
			afterMover = -(postAna.score or 0)
		end
	end

	local mover = posBefore.side
	local winBefore = M.winProbability(beforeMover)
	local winAfter = M.winProbability(afterMover)
	local rawCpLoss = isBestMove and 0 or math.max(0, beforeMover - afterMover)
	local winLoss = isBestMove and 0 or math.max(0, winBefore - winAfter)
	local cpLoss = math.min(1200, rawCpLoss)

	local legalBefore = Mv.legal(posBefore)
	local onlyOneLegal = (#legalBefore == 1)
	local inBook = (not onlyOneLegal) and (ply <= 20) and (Openings.lookupPosition(posAfter) ~= nil) and (winLoss <= 2.2)

	local matVals = (weights and weights.values) or (M.DEFAULT_WEIGHTS and M.DEFAULT_WEIGHTS.values) or PIECE_MAT
	local matBefore = staticMaterialBalance(posBefore, mover)
	local oppSeeGain, oppDestSee = maxOppSeeOnMoveDest(posBefore, posAfter, move, matVals)
	local isSoundOutcome = ((afterMover >= -80) and (winLoss <= 2.2)) or ((afterMover >= 150) and (winLoss <= 4.5))
	local isNormalSac = (matBefore <= 550) and (oppSeeGain >= 150) and isSoundOutcome and (beforeMover < 850)
	local isMateSac = (afterMover >= 900000) and (oppDestSee >= 250) and isSoundOutcome
	local isBrilliant = (not onlyOneLegal) and (not inBook) and (isNormalSac or isMateSac)

	local isGreat = false
	if (not onlyOneLegal) and (not inBook) and (not isBrilliant) and isBestMove and #legalBefore > 1 and bestM then
		local _, secScore = M.search(posBefore, {
			maxDepth = math.max(2, depth - 1),
			timeLimit = math.min(0.12, timeLimit * 0.7),
			maxNodes = math.max(2000, math.floor(maxNodes * 0.5)),
			weights = weights,
			exact = true,
			useBook = false,
			excludeMoveKey = SR.moveKey(bestM),
			yield = yieldFn,
		})
		if secScore ~= nil then
			local cmpScore = math.min(afterMover, beforeMover)
			local winGap = M.winProbability(cmpScore) - M.winProbability(secScore)
			local cpGap = normalizeScoreForWin(cmpScore) - normalizeScoreForWin(secScore)
			if (winGap >= 9.0 or cpGap >= 120) and afterMover >= -120 and beforeMover < 850 then
				isGreat = true
			end
		end
	end

	local missedMate = (beforeMover >= 900000 and afterMover < 250)
	local classId
	if isBrilliant then
		classId = "brilliant"
	elseif onlyOneLegal then
		classId = "best"
	elseif inBook then
		classId = "book"
	elseif isGreat then
		classId = "great"
	elseif beforeMover > -900000 and afterMover <= -900000 then
		classId = "blunder"
	elseif missedMate then
		classId = "blunder"
	elseif isBestMove or winLoss <= 0.8 then
		classId = "best"
	elseif winLoss <= 2.5 then
		classId = "excellent"
	elseif winLoss <= 5.5 then
		classId = "good"
	elseif winLoss <= 11.0 then
		classId = "inaccuracy"
	elseif winLoss <= 22.0 then
		classId = "mistake"
	else
		classId = "blunder"
	end

	local cls = M.CLASSIFICATIONS[classId]
	return {
		classId = classId,
		label = cls.label,
		symbol = cls.symbol,
		color = cls.color,
		playedSAN = FEN.toSAN(posBefore, move),
		playedUCI = FEN.toUCI(move),
		bestMove = bestM,
		bestSAN = preAna.bestSAN,
		bestUCI = preAna.bestUCI,
		pvSAN = preAna.pvSAN,
		beforeMover = beforeMover,
		afterMover = afterMover,
		cpLoss = cpLoss,
		winLoss = winLoss,
		missedMate = missedMate,
		foundMate = (afterMover >= 900000),
		modelPreset = opts.preset or "expert",
	}
end

function M.reviewGame(moves, opts)
	opts = opts or {}
	local n = moves and #moves or 0
	local depth = opts.maxDepth or 4
	local timePerPos = opts.timeLimit or 0.22
	local weights = opts.weights
	local yieldFn = opts.yield
	local isCancelled = opts.isCancelled
	local onProgress = opts.onProgress

	local startPos = opts.startFEN and assert(B.fromFEN(opts.startFEN)) or B.initialPosition()
	local positions = { [0] = startPos }
	local evalsWhite = {}
	local bestMoves = {}
	local bestSANs = {}
	local moveSANs = {}

	for i = 1, n do
		local p = B.clone(positions[i - 1])
		moveSANs[i] = FEN.toSAN(p, moves[i])
		B.applyMove(p, moves[i])
		positions[i] = p
	end

	-- Single pass N + 1 analyses: each state i provides both "after move i" and "before move i+1".
	local runRep = { [Zob.id(startPos.key)] = 1 }
	for i = 0, n do
		if isCancelled and isCancelled() then return nil, "cancelled" end
		local cur = positions[i]
		if i > 0 then
			local k = Zob.id(cur.key)
			runRep[k] = (runRep[k] or 0) + 1
		end
		local st, resStr = M.gameStatus(cur, runRep)
		if resStr then
			if st == "checkmate" then
				evalsWhite[i] = (cur.side == B.WHITE) and -SR.MATE or SR.MATE
			else
				evalsWhite[i] = 0
			end
		else
			local ana = M.analyze(cur, {
				maxDepth = depth,
				timeLimit = timePerPos,
				weights = weights,
				repCounts = runRep,
				yield = yieldFn,
			})
			evalsWhite[i] = ana.whiteScore or 0
			bestMoves[i] = ana.bestMove
			bestSANs[i] = ana.bestSAN
		end
		if onProgress then
			pcall(onProgress, i, n)
		end
		if yieldFn then yieldFn() end
	end

	local reviewed = {}
	local whiteAccSum, whiteAccCnt, whiteCpSum = 0, 0, 0
	local blackAccSum, blackAccCnt, blackCpSum = 0, 0, 0
	local whiteCounts = emptyClassCounts()
	local blackCounts = emptyClassCounts()

	for i = 1, n do
		if isCancelled and isCancelled() then return nil, "cancelled" end
		local posBefore = positions[i - 1]
		local posAfter = positions[i]
		local m = moves[i]
		local mover = posBefore.side
		local bestM = bestMoves[i - 1]

		local beforeMover = (mover == B.WHITE) and evalsWhite[i - 1] or -evalsWhite[i - 1]
		local afterMover = (mover == B.WHITE) and evalsWhite[i] or -evalsWhite[i]
		local isBestMove = bestM and (bestM.from == m.from and bestM.to == m.to and bestM.promo == m.promo)

		local winBefore = M.winProbability(beforeMover)
		local winAfter = M.winProbability(afterMover)
		local rawCpLoss = isBestMove and 0 or math.max(0, beforeMover - afterMover)
		local winLoss = isBestMove and 0 or math.max(0, winBefore - winAfter)
		local cpLoss = math.min(1200, rawCpLoss)

		local legalBefore = Mv.legal(posBefore)
		local onlyOneLegal = (#legalBefore == 1)

		-- Check opening book membership up to move 10 (20 plies)
		local inBook = (not onlyOneLegal) and (i <= 20) and (Openings.lookupPosition(posAfter) ~= nil) and (winLoss <= 2.2)

		-- Check sound sacrifice ("Brilliant !!")
		local matVals = (weights and weights.values) or (M.DEFAULT_WEIGHTS and M.DEFAULT_WEIGHTS.values) or PIECE_MAT
		local matBefore = staticMaterialBalance(posBefore, mover)
		local oppSeeGain, oppDestSee = maxOppSeeOnMoveDest(posBefore, posAfter, m, matVals)
		local isSoundOutcome = ((afterMover >= -80) and (winLoss <= 2.2)) or ((afterMover >= 150) and (winLoss <= 4.5))
		local isNormalSac = (matBefore <= 550) and (oppSeeGain >= 150) and isSoundOutcome and (beforeMover < 850)
		local isMateSac = (afterMover >= 900000) and (oppDestSee >= 250) and isSoundOutcome
		local isBrilliant = (not onlyOneLegal) and (not inBook) and (isNormalSac or isMateSac)

		-- Check single saving / winning only-move ("Great !")
		local isGreat = false
		if (not onlyOneLegal) and (not inBook) and (not isBrilliant) and isBestMove then
			if #legalBefore > 1 and bestM then
				local _, secScore = M.search(posBefore, {
					maxDepth = math.max(2, depth - 1),
					timeLimit = math.min(0.14, timePerPos * 0.7),
					weights = weights,
					exact = true,
					useBook = false,
					excludeMoveKey = SR.moveKey(bestM),
					yield = yieldFn,
				})
				if secScore ~= nil then
					local cmpScore = math.min(afterMover, beforeMover)
					local cmpWin = M.winProbability(cmpScore)
					local secWin = M.winProbability(secScore)
					local winGap = cmpWin - secWin
					local cpGap = normalizeScoreForWin(cmpScore) - normalizeScoreForWin(secScore)
					if (winGap >= 9.0 or cpGap >= 120) and afterMover >= -120 and beforeMover < 850 then
						isGreat = true
					end
				end
			end
		end

		-- Classify outcome
		local classId
		if isBrilliant then
			classId = "brilliant"
		elseif onlyOneLegal then
			classId = "best"
		elseif inBook then
			classId = "book"
		elseif isGreat then
			classId = "great"
		elseif beforeMover > -900000 and afterMover <= -900000 then
			classId = "blunder"
		elseif beforeMover >= 900000 and afterMover < 250 then
			classId = "blunder"
		elseif isBestMove or winLoss <= 0.8 then
			classId = "best"
		elseif winLoss <= 2.5 then
			classId = "excellent"
		elseif winLoss <= 5.5 then
			classId = "good"
		elseif winLoss <= 11.0 then
			classId = "inaccuracy"
		elseif winLoss <= 22.0 then
			classId = "mistake"
		else
			classId = "blunder"
		end

		local cls = M.CLASSIFICATIONS[classId]
		local acc = (classId == "book") and 100 or moveAccuracyPct(winLoss)
		reviewed[i] = {
			ply = i,
			side = mover,
			san = moveSANs[i],
			uci = FEN.toUCI(m),
			from = m.from,
			to = m.to,
			bestMove = bestM,
			bestUCI = bestM and FEN.toUCI(bestM) or nil,
			bestSAN = bestSANs[i - 1],
			beforeWhiteCp = evalsWhite[i - 1],
			afterWhiteCp = evalsWhite[i],
			cpLoss = cpLoss,
			winLoss = winLoss,
			accuracy = acc,
			classId = classId,
			label = cls.label,
			symbol = cls.symbol,
			color = cls.color,
		}

		if mover == B.WHITE then
			whiteCounts[classId] = whiteCounts[classId] + 1
			whiteAccSum = whiteAccSum + acc
			whiteAccCnt = whiteAccCnt + 1
			whiteCpSum = whiteCpSum + cpLoss
		else
			blackCounts[classId] = blackCounts[classId] + 1
			blackAccSum = blackAccSum + acc
			blackAccCnt = blackAccCnt + 1
			blackCpSum = blackCpSum + cpLoss
		end
	end

	local wAcpl = (whiteAccCnt > 0) and math.floor(whiteCpSum / whiteAccCnt + 0.5) or 0
	local bAcpl = (blackAccCnt > 0) and math.floor(blackCpSum / blackAccCnt + 0.5) or 0
	local function acplToElo(acpl)
		return math.max(400, math.min(2800, math.floor(2700 * math.exp(-0.014 * acpl) + 0.5)))
	end

	return {
		moves = reviewed,
		white = {
			accuracy = (whiteAccCnt > 0) and (math.floor((whiteAccSum / whiteAccCnt) * 10 + 0.5) / 10) or 100,
			avgCpLoss = wAcpl,
			perfElo = acplToElo(wAcpl),
			counts = whiteCounts,
		},
		black = {
			accuracy = (blackAccCnt > 0) and (math.floor((blackAccSum / blackAccCnt) * 10 + 0.5) / 10) or 100,
			avgCpLoss = bAcpl,
			perfElo = acplToElo(bAcpl),
			counts = blackCounts,
		},
	}
end

return M
