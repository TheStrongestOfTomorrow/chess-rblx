--!optimize 2
-- src/core/search.lua
-- Iterative-deepening PVS negamax with aspiration windows, lazy legality,
-- Static Exchange Evaluation (SEE), on-demand move ordering, quiescence with
-- SEE & delta pruning, Zobrist TT (with mate-distance normalization), repetition
-- detection, check extensions, null-move pruning, LMR, countermoves, PV
-- extraction, and cooperative os.clock() / task.wait() yielding every 2,500 nodes.
local B = require("src.core.board")
local Mv = require("src.core.moves")
local EV = require("src.core.evaluate")
local Zob = require("src.core.zobrist")

local tableCreate = table.create or function(n)
	return {}
end

local MATE, INF = 1000000, 2000000
local KNIGHT_D = B.KNIGHT_D
local BISHOP_D = B.BISHOP_D
local ROOK_D = B.ROOK_D
local KING_D = B.KING_D
local ALL_D = B.ALL_D
local PAWN_DF = { -1, 1 }

local function defaultYield()
	if type(task) == "table" and type(task.wait) == "function" then
		task.wait()
	end
end

local function moveKey(m)
	return m.from * 64 + m.to + m.promo * 4096
end

local function hasNonPawnMaterial(board, side)
	local minP, maxP = side * B.P_KNIGHT, side * B.P_QUEEN
	for s = 0, 63 do
		local p = board[s]
		if side == 1 then
			if p >= minP and p <= maxP then return true end
		else
			if p <= minP and p >= maxP then return true end
		end
	end
	return false
end

local function smallestAttacker(board, used, sq, side, VALUES)
	local f, r = sq % 8, (sq - (sq % 8)) / 8
	local pfwd = (side == 1) and 1 or -1
	local pawnP = side * B.P_PAWN
	for i = 1, 2 do
		local nf, nr = f + PAWN_DF[i], r - pfwd
		if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 then
			local idx = nr * 8 + nf
			if not used[idx] and board[idx] == pawnP then
				return idx, VALUES[B.P_PAWN]
			end
		end
	end

	local knightP = side * B.P_KNIGHT
	for i = 1, 8 do
		local d = KNIGHT_D[i]
		local nf, nr = f + d[1], r + d[2]
		if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 then
			local idx = nr * 8 + nf
			if not used[idx] and board[idx] == knightP then
				return idx, VALUES[B.P_KNIGHT]
			end
		end
	end

	local bishopP = side * B.P_BISHOP
	for i = 1, 4 do
		local d = BISHOP_D[i]
		local nf, nr = f + d[1], r + d[2]
		while nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 do
			local idx = nr * 8 + nf
			if not used[idx] then
				local p = board[idx]
				if p ~= 0 then
					if p == bishopP then return idx, VALUES[B.P_BISHOP] end
					break
				end
			end
			nf = nf + d[1]
			nr = nr + d[2]
		end
	end

	local rookP = side * B.P_ROOK
	for i = 1, 4 do
		local d = ROOK_D[i]
		local nf, nr = f + d[1], r + d[2]
		while nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 do
			local idx = nr * 8 + nf
			if not used[idx] then
				local p = board[idx]
				if p ~= 0 then
					if p == rookP then return idx, VALUES[B.P_ROOK] end
					break
				end
			end
			nf = nf + d[1]
			nr = nr + d[2]
		end
	end

	local queenP = side * B.P_QUEEN
	for i = 1, 8 do
		local d = ALL_D[i]
		local nf, nr = f + d[1], r + d[2]
		while nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 do
			local idx = nr * 8 + nf
			if not used[idx] then
				local p = board[idx]
				if p ~= 0 then
					if p == queenP then return idx, VALUES[B.P_QUEEN] end
					break
				end
			end
			nf = nf + d[1]
			nr = nr + d[2]
		end
	end

	local kingP = side * B.P_KING
	for i = 1, 8 do
		local d = KING_D[i]
		local nf, nr = f + d[1], r + d[2]
		if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 then
			local idx = nr * 8 + nf
			if not used[idx] and board[idx] == kingP then
				return idx, 20000
			end
		end
	end
	return nil, nil
end

local function seeCapture(board, m, VALUES)
	local used = {}
	used[m.from] = true
	if m.flag == "e" then used[m.capSq] = true end

	local gain = {}
	local capVal = (m.cap ~= 0) and (VALUES[B.typeOf(m.cap)] or 100) or 0
	local pieceVal
	if m.promo ~= 0 then
		local pv = VALUES[B.typeOf(m.promo)] or 900
		gain[1] = capVal + pv - (VALUES[B.P_PAWN] or 100)
		pieceVal = pv
	else
		gain[1] = capVal
		local pt = B.typeOf(m.piece)
		pieceVal = (pt == B.P_KING) and 20000 or (VALUES[pt] or 100)
	end

	local d = 1
	local curSide = -B.colorOf(m.piece)
	local toSq = m.to
	while d < 24 do
		local attSq, attVal = smallestAttacker(board, used, toSq, curSide, VALUES)
		if not attSq then break end
		d = d + 1
		gain[d] = pieceVal - gain[d - 1]
		if math.max(-gain[d - 1], gain[d]) < 0 then
			break
		end
		used[attSq] = true
		pieceVal = attVal
		curSide = -curSide
	end

	for i = d - 1, 1, -1 do
		gain[i] = -math.max(-gain[i], gain[i + 1])
	end
	return gain[1]
end

local function genCaptures(pos, side)
	local all = Mv.pseudo(pos, side)
	local caps = tableCreate(16)
	for i = 1, #all do
		local m = all[i]
		if m.cap ~= 0 or m.promo ~= 0 then
			caps[#caps + 1] = m
		end
	end
	return caps
end

local function scoreMoves(moves, ttKey, ply, killers, history, counterMoveKey, board, VALUES, skipSEE)
	local kt = killers[ply]
	local k1 = kt and kt[1] or -1
	local k2 = kt and kt[2] or -1
	for i = 1, #moves do
		local m = moves[i]
		local mk = moveKey(m)
		local s
		if mk == ttKey then
			s = 2000000
		elseif m.cap ~= 0 or m.promo ~= 0 then
			local victim = (m.cap ~= 0) and (VALUES[B.typeOf(m.cap)] or 0) or 0
			local att = VALUES[B.typeOf(m.piece)] or 0
			local promoVal = (m.promo ~= 0) and (VALUES[B.typeOf(m.promo)] or 0) or 0
			local seeVal = skipSEE and 0 or seeCapture(board, m, VALUES)
			m._see = seeVal
			if seeVal >= 0 then
				s = 1000000 + victim * 16 - att + promoVal
			else
				s = -100000 + seeVal + promoVal
			end
		elseif mk == k1 then
			s = 900000
		elseif mk == k2 then
			s = 890000
		elseif mk == counterMoveKey then
			s = 850000
		else
			local hp = history[m.piece]
			s = hp and hp[m.to] or 0
		end
		m.score = s
	end
end

local function pickNextMove(moves, idx)
	local bestIdx = idx
	local bestScore = moves[idx].score
	local n = #moves
	for j = idx + 1, n do
		local sc = moves[j].score
		if sc > bestScore then
			bestScore = sc
			bestIdx = j
		end
	end
	if bestIdx ~= idx then
		moves[idx], moves[bestIdx] = moves[bestIdx], moves[idx]
	end
	return moves[idx]
end

local function scoreToTT(val, ply)
	if val >= MATE - 500 then return val + ply end
	if val <= -MATE + 500 then return val - ply end
	return val
end

local function scoreFromTT(val, ply)
	if val >= MATE - 500 then return val - ply end
	if val <= -MATE + 500 then return val + ply end
	return val
end

local function extractPV(pos, tt, mask, rootMove, maxLen)
	local pv = {}
	if not rootMove then return pv end
	local clonePos = B.clone(pos)
	local seen = {}
	local cur = rootMove
	for _ = 1, (maxLen or 8) do
		if not cur then break end
		local hid = Zob.id(clonePos.key)
		if seen[hid] then break end
		seen[hid] = true
		pv[#pv + 1] = cur
		B.applyMove(clonePos, cur)
		local entry = tt[Zob.index(clonePos.key, mask)]
		if entry and Zob.equal(entry.key, clonePos.key) then
			cur = entry.move
		else
			cur = nil
		end
	end
	return pv
end

local function search(pos, opts)
	opts = opts or {}
	local timeLimit = opts.timeLimit or 1.0
	local maxDepth = opts.maxDepth or 6
	local yieldFn = opts.yield or defaultYield
	local getTime = opts.clock or os.clock
	local weights = opts.weights
	local VALUES = (weights and weights.values) or EV.DEFAULT.values
	local TT_SIZE = opts.ttSize or 65536
	local mask = TT_SIZE - 1
	local yieldEvery = opts.yieldEvery or 2500
	local frameBudget = opts.frameBudget
	if frameBudget == nil then frameBudget = 0.015 end
	local repCounts = opts.repCounts
	local enableNMP = (opts.nullMove ~= false)
	local enableLMR = (opts.lmr ~= false)

	local now0 = getTime()
	local ctx = {
		tt = {},
		killers = {},
		history = {},
		counters = {},
		pathIds = {},
		nodes = 0,
		timeUp = false,
		start = now0,
		lastYield = now0,
		timeLimit = timeLimit,
		mask = mask,
	}

	local function isRepetition(ply, hid)
		if repCounts and (repCounts[hid] or 0) >= 2 then
			return true
		end
		for p = ply - 2, 0, -2 do
			if ctx.pathIds[p] == hid then
				return true
			end
		end
		return false
	end

	local function maybeYield()
		ctx.nodes = ctx.nodes + 1
		if (ctx.nodes % yieldEvery) == 0 then
			local now = getTime()
			if (now - ctx.start) >= ctx.timeLimit then
				ctx.timeUp = true
				return
			end
			if (now - ctx.lastYield) >= frameBudget then
				ctx.lastYield = now
				yieldFn()
			end
		end
	end

	local function quiesce(alpha, beta, ply)
		maybeYield()
		if ctx.timeUp then return alpha end
		local myKing = B.findKing(pos.board, pos.side)
		local inCheck = B.isSquareAttacked(pos.board, myKing, -pos.side)
		local stand = nil
		if not inCheck then
			stand = (pos.side == 1) and EV.evaluate(pos, weights) or -EV.evaluate(pos, weights)
			if stand >= beta then return beta end
			if stand > alpha then alpha = stand end
		end
		local moves = genCaptures(pos, pos.side)
		if inCheck then
			moves = Mv.pseudo(pos, pos.side)
		end
		if #moves == 0 then
			return inCheck and (-MATE + ply) or alpha
		end
		scoreMoves(moves, -1, ply, ctx.killers, ctx.history, -1, pos.board, VALUES, inCheck)

		local legalSeen = 0
		local nMoves = #moves
		for i = 1, nMoves do
			local m = pickNextMove(moves, i)
			if not inCheck then
				-- Prune clearly losing captures in quiescence (unless promotion).
				if m.promo == 0 and m._see ~= nil and m._see < 0 then
					-- Since moves are sorted by SEE/score, break or continue past bad captures.
				else
					local gain = (m.cap ~= 0 and (VALUES[B.typeOf(m.cap)] or 0) or 0)
						+ (m.promo ~= 0 and (VALUES[B.typeOf(m.promo)] or 0) or 0)
					-- Delta pruning
					if stand + gain + 200 >= alpha then
						local prev = B.applyMove(pos, m)
						local moverSide = -pos.side
						local ksq = (B.typeOf(m.piece) == B.P_KING) and m.to or myKing
						if not B.isSquareAttacked(pos.board, ksq, pos.side) then
							legalSeen = legalSeen + 1
							local sc = -quiesce(-beta, -alpha, ply + 1)
							B.unmake(pos, m, prev)
							if ctx.timeUp then return alpha end
							if sc >= beta then return beta end
							if sc > alpha then alpha = sc end
						else
							B.unmake(pos, m, prev)
						end
					end
				end
			else
				local prev = B.applyMove(pos, m)
				local ksq = (B.typeOf(m.piece) == B.P_KING) and m.to or myKing
				if not B.isSquareAttacked(pos.board, ksq, pos.side) then
					legalSeen = legalSeen + 1
					local sc = -quiesce(-beta, -alpha, ply + 1)
					B.unmake(pos, m, prev)
					if ctx.timeUp then return alpha end
					if sc >= beta then return beta end
					if sc > alpha then alpha = sc end
				else
					B.unmake(pos, m, prev)
				end
			end
		end
		if inCheck and legalSeen == 0 then
			return -MATE + ply
		end
		return alpha
	end

	local function negamax(depth, alpha, beta, ply, allowNull, prevMoveKey)
		maybeYield()
		if ctx.timeUp then return alpha end
		if pos.halfmove >= 100 then return 0 end

		local key = pos.key
		local hid = Zob.id(key)
		if ply > 0 and isRepetition(ply, hid) then
			return 0
		end
		ctx.pathIds[ply] = hid

		local idx = Zob.index(key, ctx.mask)
		local entry = ctx.tt[idx]
		local ttMove = nil
		if entry and Zob.equal(entry.key, key) then
			ttMove = entry.move
			if entry.depth >= depth then
				local ttVal = scoreFromTT(entry.value, ply)
				if entry.flag == 0 then return ttVal end
				if entry.flag == 1 and ttVal > alpha then alpha = ttVal end
				if entry.flag == 2 and ttVal < beta then beta = ttVal end
				if alpha >= beta then return ttVal end
			end
		end

		if depth <= 0 then
			return quiesce(alpha, beta, ply)
		end

		local myKing = B.findKing(pos.board, pos.side)
		local inCheck = B.isSquareAttacked(pos.board, myKing, -pos.side)
		local ext = (inCheck and ply < maxDepth + 6) and 1 or 0
		local isPV = (beta - alpha) > 1

		-- Razoring / depth-1 futility jump to quiescence when far below alpha
		if depth == 1 and not isPV and not inCheck and alpha > -MATE + 500 and beta < MATE - 500 then
			local staticEval = (pos.side == 1) and EV.evaluate(pos, weights) or -EV.evaluate(pos, weights)
			if staticEval + 220 <= alpha then
				return quiesce(alpha, beta, ply)
			end
		end

		-- Null-move pruning (skip when in check, PV node, or pawn-only endgame)
		if enableNMP and allowNull and not isPV and ply > 0 and depth >= 3 and not inCheck
			and beta < MATE - 500 and beta > -MATE + 500
			and hasNonPawnMaterial(pos.board, pos.side) then
			local prevEp = pos.ep
			pos.ep = -1
			if prevEp ~= -1 then Zob.xorEp(pos.key, prevEp % 8) end
			pos.side = -pos.side
			Zob.xorSide(pos.key)

			local R = (depth >= 6) and 3 or 2
			local nsc = -negamax(depth - 1 - R, -beta, -beta + 1, ply + 1, false, -1)

			Zob.xorSide(pos.key)
			pos.side = -pos.side
			pos.ep = prevEp
			if prevEp ~= -1 then Zob.xorEp(pos.key, prevEp % 8) end

			if ctx.timeUp then return alpha end
			if nsc >= beta then return beta end
		end

		local moves = Mv.pseudo(pos, pos.side)
		local counterKey = prevMoveKey and ctx.counters[prevMoveKey] or -1
		scoreMoves(moves, ttMove and moveKey(ttMove) or -1, ply, ctx.killers, ctx.history, counterKey or -1, pos.board, VALUES, false)

		local best, alphaOrig, bestMove = -INF, alpha, nil
		local legalSeen = 0
		local nMoves = #moves
		local nextDepth = depth - 1 + ext

		for i = 1, nMoves do
			local m = pickNextMove(moves, i)
			local prev = B.applyMove(pos, m)
			local ksq = (B.typeOf(m.piece) == B.P_KING) and m.to or myKing
			if not B.isSquareAttacked(pos.board, ksq, pos.side) then
				legalSeen = legalSeen + 1
				local curKey = moveKey(m)
				local sc

				if legalSeen == 1 then
					sc = -negamax(nextDepth, -beta, -alpha, ply + 1, true, curKey)
				else
					local didReduced = false
					if enableLMR and legalSeen > 3 and depth >= 3 and not inCheck and m.cap == 0 and m.promo == 0 then
						local givesCheck = B.isSquareAttacked(pos.board, B.findKing(pos.board, pos.side), -pos.side)
						if not givesCheck then
							local red = (depth >= 6 and legalSeen >= 8) and 2 or 1
							sc = -negamax(math.max(0, nextDepth - red), -alpha - 1, -alpha, ply + 1, true, curKey)
							didReduced = true
						end
					end
					if not didReduced then
						sc = -negamax(nextDepth, -alpha - 1, -alpha, ply + 1, true, curKey)
					end
					if sc > alpha and sc < beta and not ctx.timeUp then
						sc = -negamax(nextDepth, -beta, -alpha, ply + 1, true, curKey)
					end
				end

				B.unmake(pos, m, prev)

				if ctx.timeUp then return alpha end
				if sc > best then
					best = sc
					bestMove = m
				end
				if sc > alpha then alpha = sc end
				if alpha >= beta then
					if m.cap == 0 and m.promo == 0 then
						local kt = ctx.killers[ply]
						ctx.killers[ply] = { curKey, kt and kt[1] or -1 }
						if prevMoveKey and prevMoveKey ~= -1 then
							ctx.counters[prevMoveKey] = curKey
						end
						local hp = ctx.history[m.piece]
						if not hp then
							hp = {}
							ctx.history[m.piece] = hp
						end
						hp[m.to] = math.min(600000, (hp[m.to] or 0) + depth * depth)
					end
					break
				end
			else
				B.unmake(pos, m, prev)
			end
		end

		if legalSeen == 0 then
			return inCheck and (-MATE + ply) or 0
		end

		local flag = (best <= alphaOrig) and 2 or (best >= beta and 1 or 0)
		if not entry or not Zob.equal(entry.key, key) or depth >= entry.depth or flag == 0 then
			ctx.tt[idx] = {
				key = { lo = key.lo, hi = key.hi },
				depth = depth,
				flag = flag,
				value = scoreToTT(best, ply),
				move = bestMove,
			}
		end
		return best
	end

	local first = Mv.legal(pos)
	if #first == 0 then
		local inCheck = B.isSquareAttacked(pos.board, B.findKing(pos.board, pos.side), -pos.side)
		return nil, inCheck and -MATE or 0, 0, 0, {}
	end
	if #first == 1 then
		return first[1], (pos.side == 1) and EV.evaluate(pos, weights) or -EV.evaluate(pos, weights), 1, 1, { first[1] }
	end

	ctx.pathIds[0] = Zob.id(pos.key)
	local bestMove, bestScore, depthReached = first[1], 0, 0

	for depth = 1, maxDepth do
		if ctx.timeUp then break end
		if depth >= 3 and (getTime() - ctx.start) >= timeLimit * 0.68 then
			break
		end

		local winA, winB = -INF, INF
		if depth >= 4 and bestScore > -MATE + 500 and bestScore < MATE - 500 then
			winA = bestScore - 55
			winB = bestScore + 55
		end

		local moves = Mv.legal(pos)
		if #moves == 0 then break end
		scoreMoves(moves, bestMove and moveKey(bestMove) or -1, 0, ctx.killers, ctx.history, -1, pos.board, VALUES, false)
		local nRoot = #moves

		local iterDone = false
		local bestVal, localBest = -INF, nil
		while not iterDone and not ctx.timeUp do
			bestVal, localBest = -INF, nil
			local a, b = winA, winB
			for i = 1, nRoot do
				local m = (i == 1) and moves[1] or moves[i]
				if i == 1 then m = pickNextMove(moves, 1) else m = pickNextMove(moves, i) end
				local prev = B.applyMove(pos, m)
				local sc
				if i == 1 then
					sc = -negamax(depth - 1, -b, -a, 1, true, moveKey(m))
				else
					sc = -negamax(depth - 1, -a - 1, -a, 1, true, moveKey(m))
					if sc > a and sc < b and not ctx.timeUp then
						sc = -negamax(depth - 1, -b, -a, 1, true, moveKey(m))
					end
				end
				B.unmake(pos, m, prev)
				if ctx.timeUp then break end
				if sc > bestVal then
					bestVal = sc
					localBest = m
				end
				if sc > a then a = sc end
			end
			if ctx.timeUp then break end
			if bestVal <= winA and winA > -INF then
				winA = -INF
			elseif bestVal >= winB and winB < INF then
				winB = INF
			else
				iterDone = true
			end
		end

		if not ctx.timeUp and localBest then
			bestMove, bestScore, depthReached = localBest, bestVal, depth
		end
		if bestScore >= MATE - 100 or bestScore <= -MATE + 100 then
			break
		end
	end
	local pv = extractPV(pos, ctx.tt, ctx.mask, bestMove, 8)
	return bestMove, bestScore, ctx.nodes, depthReached, pv
end

local M = {}
M.search = search
M.seeCapture = seeCapture
M.moveKey = moveKey
M.genCaptures = genCaptures
M.orderMoves = scoreMoves
M.MATE = MATE
return M
