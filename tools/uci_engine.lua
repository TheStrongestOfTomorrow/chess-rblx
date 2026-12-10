--!optimize 2
-- tools/uci_engine.lua
-- Standard UCI (Universal Chess Interface) driver for chess-rblx.
-- Allows Stockfish match runners, CuteChess, Arena GUI, and GitHub Actions
-- workflows to play games against chess-rblx over stdin/stdout.
--
-- Usage: luajit tools/uci_engine.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local Engine = require("src.core.engine")
local Mods = require("mods.registry")
local Storage = require("src.storage.storage")

local state = {
	pos = Engine.initialPosition(),
	repCounts = {},
	preset = Engine.DEFAULT_PRESET,
	weights = Engine.DEFAULT_WEIGHTS,
	useBook = false,
	gambitBook = false,
	limitByPreset = false,
}
state.repCounts[Engine.positionKey(state.pos)] = 1

local function out(line)
	io.write(line .. "\n")
	io.flush()
end

local function resetPosition(fen, movesList)
	if fen then
		local p = Engine.fromFEN(fen)
		if p then state.pos = p else state.pos = Engine.initialPosition() end
	else
		state.pos = Engine.initialPosition()
	end
	state.repCounts = { [Engine.positionKey(state.pos)] = 1 }
	if movesList then
		for _, uci in ipairs(movesList) do
			local m = Engine.matchUCI(state.pos, uci)
			if m then
				Engine.applyMove(state.pos, m)
				local k = Engine.positionKey(state.pos)
				state.repCounts[k] = (state.repCounts[k] or 0) + 1
			end
		end
	end
end

local function loadEvalJson(path)
	local fh = io.open(path, "rb")
	if not fh then return nil end
	local raw = fh:read("*a")
	fh:close()
	local data = Storage.decodeJSON(raw)
	if type(data) ~= "table" then return nil end
	if type(data.vec) == "table" then
		return Engine.unpackWeights(data.vec, data.id or "trained", data.name or "Trained Eval")
	elseif type(data[1]) == "number" then
		return Engine.unpackWeights(data, "trained", "Trained Eval")
	end
	return nil
end

local function splitTokens(line)
	local toks = {}
	for w in tostring(line):gmatch("%S+") do
		toks[#toks + 1] = w
	end
	return toks
end

local function handlePosition(toks)
	local idx = 2
	local fen = nil
	if toks[idx] == "startpos" then
		idx = idx + 1
	elseif toks[idx] == "fen" then
		idx = idx + 1
		local fenParts = {}
		while idx <= #toks and toks[idx] ~= "moves" do
			fenParts[#fenParts + 1] = toks[idx]
			idx = idx + 1
		end
		fen = table.concat(fenParts, " ")
	end
	local moves = {}
	if toks[idx] == "moves" then
		for i = idx + 1, #toks do
			moves[#moves + 1] = toks[i]
		end
	end
	resetPosition(fen, moves)
end

local function handleGo(toks)
	local depth, movetime, nodesLimit, wtime, btime, winc, binc = nil, nil, nil, nil, nil, 0, 0
	local i = 2
	while i <= #toks do
		local k = toks[i]
		if k == "depth" and toks[i + 1] then
			depth = tonumber(toks[i + 1]); i = i + 2
		elseif k == "movetime" and toks[i + 1] then
			movetime = tonumber(toks[i + 1]); i = i + 2
		elseif k == "nodes" and toks[i + 1] then
			nodesLimit = tonumber(toks[i + 1]); i = i + 2
		elseif k == "wtime" and toks[i + 1] then
			wtime = tonumber(toks[i + 1]); i = i + 2
		elseif k == "btime" and toks[i + 1] then
			btime = tonumber(toks[i + 1]); i = i + 2
		elseif k == "winc" and toks[i + 1] then
			winc = tonumber(toks[i + 1]) or 0; i = i + 2
		elseif k == "binc" and toks[i + 1] then
			binc = tonumber(toks[i + 1]) or 0; i = i + 2
		else
			i = i + 1
		end
	end

	local timeLimit
	if movetime then
		timeLimit = math.max(0.015, movetime / 1000.0 * 0.90)
	elseif wtime or btime then
		local rem = (state.pos.side == Engine.WHITE) and (wtime or 5000) or (btime or 5000)
		local inc = (state.pos.side == Engine.WHITE) and winc or binc
		local safeRem = math.max(20, rem - 25)
		timeLimit = math.max(0.02, math.min(safeRem * 0.45 / 1000.0, (safeRem / 24.0 + inc * 0.65) / 1000.0))
	elseif depth or nodesLimit then
		timeLimit = 30.0
	else
		timeLimit = 1.0
	end

	local presetObj = Engine.preset(state.preset)
	local maxDepth = depth or 16
	if state.limitByPreset then
		maxDepth = depth and math.min(depth, presetObj.depth) or presetObj.depth
		timeLimit = math.min(timeLimit, presetObj.time)
	end
	local t0 = os.clock()
	local best, score, nodes, depthReached, pv, _, seldepth = Engine.search(state.pos, {
		preset = state.preset,
		weights = state.weights,
		maxDepth = maxDepth,
		maxNodes = nodesLimit,
		timeLimit = timeLimit,
		repCounts = state.repCounts,
		useBook = state.useBook,
		gambitBook = state.gambitBook,
		exact = not state.limitByPreset,
		yieldEvery = 250,
		frameBudget = 1000.0, -- no cooperative task.wait needed in headless CLI UCI mode
	})
	local dt = math.max(0.001, os.clock() - t0)
	local nps = math.floor((nodes or 0) / dt)

	local scoreStr
	if score and math.abs(score) >= 900000 then
		local plies = math.max(1, 1000000 - math.abs(score))
		local mvs = math.ceil(plies / 2)
		scoreStr = "mate " .. tostring(score > 0 and mvs or -mvs)
	else
		scoreStr = "cp " .. tostring(score or 0)
	end

	local pvUci = {}
	for _, m in ipairs(pv or {}) do
		pvUci[#pvUci + 1] = Engine.toUCI(m)
	end
	if best and #pvUci == 0 then
		pvUci[1] = Engine.toUCI(best)
	end

	out(string.format("info depth %d seldepth %d score %s nodes %d time %d nps %d pv %s",
		depthReached or 1, seldepth or depthReached or 1, scoreStr, nodes or 0, math.floor(dt * 1000), nps, table.concat(pvUci, " ")))
	out("bestmove " .. (best and Engine.toUCI(best) or "0000"))
end

local function handleSetOption(line)
	local name, val = line:match("^setoption%s+name%s+(.-)%s+value%s+(.+)$")
	if not name then return end
	local lname = string.lower((name:gsub("^%s+", ""):gsub("%s+$", "")))
	val = val:gsub("^%s+", ""):gsub("%s+$", "")
	if lname == "preset" then
		state.preset = Engine.preset(val).id
	elseif lname == "weights" then
		state.weights = Mods.getWeights(val)
	elseif lname == "evalfile" then
		if val ~= "" and val ~= "default" then
			local loaded = loadEvalJson(val)
			if loaded then
				state.weights = loaded
			end
		else
			state.weights = Engine.DEFAULT_WEIGHTS
		end
	elseif lname == "usebook" or lname == "ownbook" then
		state.useBook = (string.lower(val) == "true")
	elseif lname == "gambitbook" then
		state.gambitBook = (string.lower(val) == "true")
	elseif lname == "limitbypreset" then
		state.limitByPreset = (string.lower(val) == "true")
	end
end

local function main()
	math.randomseed(os.time() + math.floor((os.clock() or 0) * 1000000))
	while true do
		local line = io.read("*l")
		if not line then break end
		line = line:gsub("\r$", ""):gsub("^%s+", ""):gsub("%s+$", "")
		if line ~= "" then
			local toks = splitTokens(line)
			local cmd = toks[1]
			if cmd == "uci" then
				out("id name Chess.rblx Luau")
				out("id author TheStrongestOfTomorrow")
				out("option name Preset type string default intermediate")
				out("option name Weights type string default balanced")
				out("option name EvalFile type string default default")
				out("option name OwnBook type check default false")
				out("option name UseBook type check default false")
				out("option name GambitBook type check default false")
				out("option name LimitByPreset type check default false")
				out("uciok")
			elseif cmd == "isready" then
				out("readyok")
			elseif cmd == "ucinewgame" then
				resetPosition(nil, nil)
			elseif cmd == "setoption" then
				handleSetOption(line)
			elseif cmd == "position" then
				handlePosition(toks)
			elseif cmd == "go" then
				handleGo(toks)
			elseif cmd == "eval" then
				local cp = Engine.evaluate(state.pos, state.weights)
				out("eval_cp " .. tostring(cp))
			elseif cmd == "perft" and toks[2] then
				local total, lines = Engine.divide(state.pos, tonumber(toks[2]) or 1)
				for _, l in ipairs(lines) do out(l) end
				out("Nodes searched: " .. tostring(total))
			elseif cmd == "quit" then
				break
			end
		end
	end
end

if rawget(_G, "__CHESS_UCI_NO_LOOP") ~= true then
	main()
end

return {
	resetPosition = resetPosition,
	state = state,
}
