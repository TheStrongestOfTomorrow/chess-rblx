--!optimize 2
-- src/core/search.lua
-- Iterative-deepening negamax with alpha-beta pruning, quiescence search,
-- Zobrist transposition table, repetition detection, null-move pruning, LMR,
-- MVV-LVA + killer + history ordering, PV extraction, and cooperative
-- os.clock() / task.wait() frame yielding every 2,500 nodes.
-- Pure Luau/Lua (no Roblox API dependencies; dynamic task.wait fallback).
local B = require("src.core.board")
local Mv = require("src.core.moves")
local EV = require("src.core.evaluate")
local Zob = require("src.core.zobrist")

local tableCreate = table.create or function(n)
	return {}
end

local MATE, INF = 1000000, 2000000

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

local function orderMoves(moves, ttKey, ply, killers, history, VALUES)
	local kt = killers[ply]
	local k1 = kt and kt[1] or -1
	local k2 = kt and kt[2] or -1
	for i = 1, #moves do
		local m = moves[i]
		local mk = moveKey(m)
		local s = 0
		if mk == ttKey then
			s = 1000000
		elseif m.cap ~= 0 then
			local victim = B.typeOf(m.cap)
			local att = B.typeOf(m.piece)
			s = 100000 + (VALUES[victim] or 0) * 16 - (VALUES[att] or 0)
		elseif mk == k1 or mk == k2 then
			s = 90000
		else
			local hp = history[m.piece]
			s = hp and hp[m.to] or 0
		end
		if m.promo ~= 0 then
			s = s + 800 + (VALUES[B.typeOf(m.promo)] or 0)
		end
		m.score = s
	end
	table.sort(moves, function(a, b) return a.score > b.score end)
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
	if frameBudget == nil then frameBudget = 0.008 end
	local repCounts = opts.repCounts
	local enableNMP = (opts.nullMove ~= false)
	local enableLMR = (opts.lmr ~= false)

	local now0 = getTime()
	local ctx = {
		tt = {},
		killers = {},
		history = {},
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
		if not inCheck then
			local stand = (pos.side == 1) and EV.evaluate(pos, weights) or -EV.evaluate(pos, weights)
			if stand >= beta then return beta end
			if stand > alpha then alpha = stand end
		end
		local moves = inCheck and Mv.legal(pos) or genCaptures(pos, pos.side)
		if #moves == 0 then
			return inCheck and (-MATE + ply) or alpha
		end
		orderMoves(moves, -1, ply, ctx.killers, ctx.history, VALUES)
		local legalSeen = 0
		for i = 1, #moves do
			local m = moves[i]
			local prev = B.applyMove(pos, m)
			local moverSide = -pos.side
			local ksq = (B.typeOf(m.piece) == B.P_KING) and m.to or B.findKing(pos.board, moverSide)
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
		if inCheck and legalSeen == 0 then
			return -MATE + ply
		end
		return alpha
	end

	local function negamax(depth, alpha, beta, ply, allowNull)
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
				if entry.flag == 0 then return entry.value end
				if entry.flag == 1 and entry.value > alpha then alpha = entry.value end
				if entry.flag == 2 and entry.value < beta then beta = entry.value end
				if alpha >= beta then return entry.value end
			end
		end

		if depth <= 0 then
			return quiesce(alpha, beta, ply)
		end

		local inCheck = B.isSquareAttacked(pos.board, B.findKing(pos.board, pos.side), -pos.side)

		-- Null-move pruning (skip when in check or pawn-only endgame to guard against zugzwang).
		if enableNMP and allowNull and ply > 0 and depth >= 3 and not inCheck
			and beta < MATE - 200 and beta > -MATE + 200
			and hasNonPawnMaterial(pos.board, pos.side) then
			local prevEp = pos.ep
			pos.ep = -1
			if prevEp ~= -1 then Zob.xorEp(pos.key, prevEp % 8) end
			pos.side = -pos.side
			Zob.xorSide(pos.key)

			local R = (depth >= 6) and 3 or 2
			local nsc = -negamax(depth - 1 - R, -beta, -beta + 1, ply + 1, false)

			Zob.xorSide(pos.key)
			pos.side = -pos.side
			pos.ep = prevEp
			if prevEp ~= -1 then Zob.xorEp(pos.key, prevEp % 8) end

			if ctx.timeUp then return alpha end
			if nsc >= beta then return beta end
		end

		local moves = Mv.legal(pos)
		if #moves == 0 then
			return inCheck and (-MATE + ply) or 0
		end

		orderMoves(moves, ttMove and moveKey(ttMove) or -1, ply, ctx.killers, ctx.history, VALUES)
		local best, alphaOrig, bestMove = -INF, alpha, nil
		for i = 1, #moves do
			local m = moves[i]
			local prev = B.applyMove(pos, m)
			local sc
			local didReduced = false

			if enableLMR and i > 3 and depth >= 3 and not inCheck and m.cap == 0 and m.promo == 0 then
				local givesCheck = B.isSquareAttacked(pos.board, B.findKing(pos.board, pos.side), -pos.side)
				if not givesCheck then
					local red = (depth >= 6 and i >= 8) and 2 or 1
					sc = -negamax(depth - 1 - red, -alpha - 1, -alpha, ply + 1, true)
					didReduced = true
					if sc > alpha and not ctx.timeUp then
						sc = -negamax(depth - 1, -beta, -alpha, ply + 1, true)
					end
				end
			end

			if not didReduced then
				sc = -negamax(depth - 1, -beta, -alpha, ply + 1, true)
			end
			B.unmake(pos, m, prev)

			if ctx.timeUp then return alpha end
			if sc > best then
				best = sc
				bestMove = m
			end
			if sc > alpha then alpha = sc end
			if alpha >= beta then
				if m.cap == 0 then
					local kt = ctx.killers[ply]
					ctx.killers[ply] = { moveKey(m), kt and kt[1] or -1 }
					local hp = ctx.history[m.piece]
					if not hp then
						hp = {}
						ctx.history[m.piece] = hp
					end
					hp[m.to] = (hp[m.to] or 0) + depth * depth
				end
				break
			end
		end

		local flag = (best <= alphaOrig) and 2 or (best >= beta and 1 or 0)
		ctx.tt[idx] = {
			key = { lo = key.lo, hi = key.hi },
			depth = depth,
			flag = flag,
			value = best,
			move = bestMove,
		}
		return best
	end

	local first = Mv.legal(pos)
	if #first == 0 then
		local inCheck = B.isSquareAttacked(pos.board, B.findKing(pos.board, pos.side), -pos.side)
		return nil, inCheck and -MATE or 0, 0, 0, {}
	end

	ctx.pathIds[0] = Zob.id(pos.key)
	local bestMove, bestScore, depthReached = first[1], 0, 0
	for depth = 1, maxDepth do
		if ctx.timeUp then break end
		local moves = Mv.legal(pos)
		if #moves == 0 then break end
		orderMoves(moves, bestMove and moveKey(bestMove) or -1, 0, ctx.killers, ctx.history, VALUES)
		local bestVal, localBest, a = -INF, nil, -INF
		for i = 1, #moves do
			local m = moves[i]
			local prev = B.applyMove(pos, m)
			local sc = -negamax(depth - 1, -INF, -a, 1, true)
			B.unmake(pos, m, prev)
			if ctx.timeUp then break end
			if sc > bestVal then
				bestVal = sc
				localBest = m
			end
			if sc > a then a = sc end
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
M.moveKey = moveKey
M.genCaptures = genCaptures
M.orderMoves = orderMoves
M.MATE = MATE
return M
