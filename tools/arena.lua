--!optimize 2
-- tools/arena.lua
-- Headless tactical benchmark & paired self-play SPRT Elo gauntlet for chess-rblx.
--
-- Usage:
--   luajit tools/arena.lua --tactical [--depth 4] [--time 0.8]
--   luajit tools/arena.lua --match --games 20 --weightsA trained.json --weightsB balanced --time 0.15
package.path = "./?.lua;./?/init.lua;" .. package.path

local Engine = require("src.core.engine")
local Mods = require("mods.registry")
local Storage = require("src.storage.storage")

local args = arg or {}
local opts = {
	mode = "tactical",
	games = 20,
	depth = 5,
	time = 0.25,
	weightsA = "balanced",
	weightsB = "balanced",
	presetA = nil,
	presetB = nil,
	openings = nil,
	randomOpenings = true,
	seed = nil,
	strict = false,
	json = false,
	timeSet = false,
}

local i = 1
while i <= #args do
	local a = args[i]
	if a == "--tactical" then opts.mode = "tactical"; i = i + 1
	elseif a == "--match" then opts.mode = "match"; i = i + 1
	elseif a == "--presets" then opts.mode = "presets"; i = i + 1
	elseif a == "--strict" then opts.strict = true; i = i + 1
	elseif a == "--json" then opts.json = true; i = i + 1
	elseif a == "--random-openings" then opts.randomOpenings = true; i = i + 1
	elseif a == "--sequential-openings" then opts.randomOpenings = false; i = i + 1
	elseif a == "--games" and args[i + 1] then opts.games = tonumber(args[i + 1]) or 20; i = i + 2
	elseif a == "--depth" and args[i + 1] then opts.depth = tonumber(args[i + 1]) or 5; i = i + 2
	elseif a == "--time" and args[i + 1] then opts.time = tonumber(args[i + 1]) or 0.25; opts.timeSet = true; i = i + 2
	elseif a == "--weightsA" and args[i + 1] then opts.weightsA = args[i + 1]; i = i + 2
	elseif a == "--weightsB" and args[i + 1] then opts.weightsB = args[i + 1]; i = i + 2
	elseif a == "--presetA" and args[i + 1] then opts.presetA = args[i + 1]; i = i + 2
	elseif a == "--presetB" and args[i + 1] then opts.presetB = args[i + 1]; i = i + 2
	elseif a == "--openings" and args[i + 1] then opts.openings = args[i + 1]; i = i + 2
	elseif a == "--seed" and args[i + 1] then opts.seed = tonumber(args[i + 1]); i = i + 2
	else i = i + 1 end
end

local function resolveWeights(spec)
	if spec and spec:match("%.json$") then
		local fh = assert(io.open(spec, "rb"))
		local raw = fh:read("*a")
		fh:close()
		local data = assert(Storage.decodeJSON(raw))
		return Engine.unpackWeights(data.vec or data, spec, data.name or spec)
	end
	return Mods.getWeights(spec or "balanced")
end

local TACTICAL_SUITE = {
	{ name = "Back-rank mate-in-1 (Qe8#)", fen = "6k1/5ppp/8/8/8/8/5PPP/4Q1K1 w - - 0 1", expect = { "e1e8" } },
	{ name = "Mate-in-2 (Qd8+!! Rxd8 Rxd8#)", fen = "2r3k1/5ppp/8/8/8/7P/3Q1PP1/3R2K1 w - - 0 1", expect = { "d2d8" } },
	{ name = "Philidor Legacy Smothered M3 (Nh6+)", fen = "5rk1/5Npp/8/8/8/1Q6/8/6K1 w - - 0 1", expect = { "f7h6" } },
	{ name = "Mate-in-2 Queen + King", fen = "7k/8/5K2/8/8/1Q6/8/8 w - - 0 1", expect = { "b3f7", "b3h3", "b3g3", "b3b7", "b3b8" } },
	{ name = "Win free rook via Knight fork Nc7+", fen = "r3k3/8/8/3N4/8/8/8/4K3 w - - 0 1", expect = { "d5c7" }, minScore = 150 },
	{ name = "Remove the defender / Rxd8+", fen = "3r2k1/5ppp/8/8/8/8/5PPP/2QR2K1 w - - 0 1", expect = { "d1d8", "c1c8" } },
	{ name = "Scholar's mate finish Qxf7#", fen = "r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4", expect = { "h5f7" } },
	{ name = "Knight fork Nd6+ winning Rook on b7", fen = "4k3/1r6/8/8/4N3/8/8/4K3 w - - 0 1", expect = { "e4d6" }, minScore = 150 },
	{ name = "Lucena bridge / Pawn push b8=Q", fen = "1K1k4/1P6/8/8/8/8/r7/2R5 w - - 0 1", expect = { "c1c8", "c1d1", "b8a7", "b8a8", "c1c4" }, minScore = 200 },
	{ name = "Avoid stalemate (do not throw away win)", fen = "7k/5Q2/6K1/8/8/8/8/8 w - - 0 1", expect = { "f7g7", "f7f8", "f7e8" }, minScore = 900000 },
	{ name = "Win Queen with knight fork Ne7+", fen = "4k3/8/8/3q4/8/4N3/8/4K3 w - - 0 1", expect = { "e3d5" } },
	{ name = "Defend back rank / win hanging bishop", fen = "r4rk1/ppp2ppp/8/3b4/8/2N5/PPP2PPP/R3R1K1 w - - 0 1", expect = { "c3d5" } },
	{ name = "Promotion tactic e8=Q+", fen = "4r1k1/3P1ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1", expect = { "d7e8q", "e1e8" } },
	{ name = "King & pawn opposition winning push", fen = "8/8/8/4k3/4P3/4K3/8/8 w - - 0 1", expect = { "e3d3", "e3f3", "e4e5" }, minScore = 50 },
}

local MATCH_OPENINGS = {
	"e2e4 e7e5 g1f3 b8c6 f1b5 a7a6",
	"e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4",
	"e2e4 e7e6 d2d4 d7d5 b1c3 g8f6",
	"e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5",
	"d2d4 d7d5 c2c4 e7e6 b1c3 g8f6",
	"d2d4 d7d5 c2c4 c7c6 g1f3 g8f6",
	"d2d4 g8f6 c2c4 g7g6 b1c3 f8g7",
	"c2c4 e7e5 b1c3 g8f6",
	"g1f3 d7d5 d2d4 g8f6 c1f4",
	"e2e4 e7e5 g1f3 b8c6 f1c4 f8c5",
	"d2d4 g8f6 c2c4 e7e6 b1c3 f8b4",
	"e2e4 c7c5 b1c3 b8c6 g1f3",
}

local function loadOpeningsPool()
	local pool = {}
	local epdPath = opts.openings or "tools/openings.epd"
	local fh = io.open(epdPath, "rb")
	if fh then
		for line in fh:lines() do
			local b, s, c, ep, hm, fm = line:match("^(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%d+)%s+(%d+)")
			if b then
				pool[#pool + 1] = { fen = string.format("%s %s %s %s %s %s", b, s, c, ep, hm, fm) }
			end
		end
		fh:close()
	end
	if #pool == 0 then
		for _, line in ipairs(MATCH_OPENINGS) do
			pool[#pool + 1] = { moves = line }
		end
	end
	if opts.randomOpenings and #pool > 1 then
		local seed = opts.seed or (os.time() + math.floor((os.clock() or 0) * 1000000))
		math.randomseed(seed)
		for idx = #pool, 2, -1 do
			local j = math.random(1, idx)
			pool[idx], pool[j] = pool[j], pool[idx]
		end
	end
	return pool
end

local function playGame(opening, wWeights, bWeights, depth, moveTime, wPreset, bPreset)
	local pos
	if type(opening) == "table" and opening.fen then
		pos = Engine.fromFEN(opening.fen) or Engine.initialPosition()
	else
		pos = Engine.initialPosition()
	end
	local rep = { [Engine.positionKey(pos)] = 1 }
	local openingLine = nil
	if type(opening) == "table" then
		openingLine = opening.moves
	elseif type(opening) == "string" then
		openingLine = opening
	end
	if openingLine then
		for uci in openingLine:gmatch("%S+") do
			local m = Engine.matchUCI(pos, uci)
			if m then
				Engine.applyMove(pos, m)
				local k = Engine.positionKey(pos)
				rep[k] = (rep[k] or 0) + 1
			end
		end
	end
	for _ = 1, 140 do
		local st, res = Engine.gameStatus(pos, rep)
		if res then
			if res == "1-0" then return 1.0, st
			elseif res == "0-1" then return 0.0, st
			else return 0.5, st end
		end
		local w = (pos.side == Engine.WHITE) and wWeights or bWeights
		local pr = (pos.side == Engine.WHITE) and wPreset or bPreset
		local pObj = pr and Engine.preset(pr) or nil
		local best, sc = Engine.search(pos, {
			preset = pr,
			maxDepth = pObj and pObj.depth or depth,
			timeLimit = pObj and math.min(moveTime, pObj.time) or moveTime,
			weights = w,
			repCounts = rep,
			useBook = false,
			frameBudget = 1000.0,
		})
		if not best then return 0.5, "no-move" end
		-- Adjudicate obvious material blowouts (> 900 cp for 5+ plies? Keep clean threshold > 1200)
		if sc and math.abs(sc) >= 900 and math.abs(sc) < 900000 then
			local whiteSc = (pos.side == Engine.WHITE) and sc or -sc
			return (whiteSc > 0) and 1.0 or 0.0, "adjudicated"
		end
		Engine.applyMove(pos, best)
		local k = Engine.positionKey(pos)
		rep[k] = (rep[k] or 0) + 1
	end
	return 0.5, "max-plies"
end

local function computeSPRT(wins, draws, losses, elo0, elo1)
	local n = wins + draws + losses
	if n == 0 then return 0, 0, "inconclusive" end
	local score = (wins + 0.5 * draws) / n
	local clamped = math.max(0.001, math.min(0.999, score))
	local elo = -400 * math.log(1 / clamped - 1) / math.log(10)
	local var = (wins * (1 - score) ^ 2 + draws * (0.5 - score) ^ 2 + losses * (0 - score) ^ 2) / n
	local se = (math.sqrt(var / n) * 400 / math.log(10)) / math.max(0.05, clamped * (1 - clamped))
	-- Simplified LLR approximation
	local p0 = 1 / (1 + 10 ^ (-elo0 / 400))
	local p1 = 1 / (1 + 10 ^ (-elo1 / 400))
	local sTotal = wins + 0.5 * draws
	local llr = sTotal * math.log(p1 / p0) + (n - sTotal) * math.log((1 - p1) / (1 - p0))
	return elo, se * 1.96, llr
end

if opts.mode == "tactical" then
	local w = resolveWeights(opts.weightsA)
	local solved, totalNodes, totalSec = 0, 0, 0
	for _, tc in ipairs(TACTICAL_SUITE) do
		local pos = assert(Engine.fromFEN(tc.fen))
		local t0 = os.clock()
		local best, sc, nodes = Engine.search(pos, {
			maxDepth = opts.depth,
			timeLimit = math.max(0.4, opts.time),
			weights = w,
			useBook = false,
			frameBudget = 1000.0,
		})
		local dt = os.clock() - t0
		totalSec = totalSec + dt
		totalNodes = totalNodes + (nodes or 0)
		local uci = best and Engine.toUCI(best) or "nil"
		local ok = false
		for _, exp in ipairs(tc.expect) do
			if uci == exp then ok = true break end
		end
		if ok and tc.minScore and (sc or -999999) < tc.minScore then ok = false end
		if ok then solved = solved + 1 end
		if not opts.json then
			print(string.format("[%s] %-42s got=%-6s score=%+7d nodes=%6d",
				ok and "PASS" or "MISS", tc.name, uci, sc or 0, nodes or 0))
		end
	end
	local nps = math.floor(totalNodes / math.max(0.001, totalSec))
	if opts.json then
		io.write(Storage.encodeJSON({
			solved = solved,
			total = #TACTICAL_SUITE,
			nodes = totalNodes,
			seconds = totalSec,
			nps = nps,
		}) .. "\n")
	else
		print(string.format("\nTactical Score: %d/%d solved | %d total nodes | %d NPS (%.2fs)",
			solved, #TACTICAL_SUITE, totalNodes, nps, totalSec))
	end
	if opts.strict and solved < #TACTICAL_SUITE - 1 then
		os.exit(1)
	end
elseif opts.mode == "match" then
	local wA = resolveWeights(opts.weightsA)
	local wB = resolveWeights(opts.weightsB)
	local pool = loadOpeningsPool()
	local winsA, draws, lossesA = 0, 0, 0
	local pairsCount = math.max(1, math.floor(opts.games / 2))
	local t0 = os.clock()
	for p = 1, pairsCount do
		local op = pool[((p - 1) % #pool) + 1]
		local r1 = playGame(op, wA, wB, opts.depth, opts.time, opts.presetA, opts.presetB)
		if r1 == 1.0 then winsA = winsA + 1 elseif r1 == 0.0 then lossesA = lossesA + 1 else draws = draws + 1 end
		local r2 = playGame(op, wB, wA, opts.depth, opts.time, opts.presetB, opts.presetA)
		if r2 == 0.0 then winsA = winsA + 1 elseif r2 == 1.0 then lossesA = lossesA + 1 else draws = draws + 1 end
	end
	local totalGames = winsA + draws + lossesA
	local elo, ci, llr = computeSPRT(winsA, draws, lossesA, 0, 20)
	local winRate = (winsA + 0.5 * draws) / math.max(1, totalGames)
	local dt = os.clock() - t0
	if opts.json then
		io.write(Storage.encodeJSON({
			games = totalGames,
			wins = winsA,
			draws = draws,
			losses = lossesA,
			winRate = winRate,
			elo = elo,
			ci95 = ci,
			llr = llr,
			seconds = dt,
		}) .. "\n")
	else
		local nameA = opts.presetA or opts.weightsA
		local nameB = opts.presetB or opts.weightsB
		print(string.format("Match %s vs %s (%d games, %.1fs): +%d / =%d / -%d (%.1f%%) | Elo %+.1f +/- %.1f | LLR %.2f",
			nameA, nameB, totalGames, dt, winsA, draws, lossesA, winRate * 100, elo, ci, llr))
	end
elseif opts.mode == "presets" then
	local w = resolveWeights(opts.weightsA)
	local pool = loadOpeningsPool()
	local pairsCount = math.max(1, math.floor(opts.games / 2))
	local capTime = opts.timeSet and opts.time or 3.5
	local rungs = {}
	for idx = 1, #Engine.PRESETS - 1 do
		local lo = Engine.PRESETS[idx]
		local hi = Engine.PRESETS[idx + 1]
		local winsHi, draws, lossesHi = 0, 0, 0
		local t0 = os.clock()
		for p = 1, pairsCount do
			local op = pool[((p - 1) % #pool) + 1]
			local r1 = playGame(op, w, w, hi.depth, capTime, hi.id, lo.id)
			if r1 == 1.0 then winsHi = winsHi + 1 elseif r1 == 0.0 then lossesHi = lossesHi + 1 else draws = draws + 1 end
			local r2 = playGame(op, w, w, hi.depth, capTime, lo.id, hi.id)
			if r2 == 0.0 then winsHi = winsHi + 1 elseif r2 == 1.0 then lossesHi = lossesHi + 1 else draws = draws + 1 end
		end
		local totalGames = winsHi + draws + lossesHi
		local elo, ci = computeSPRT(winsHi, draws, lossesHi, 0, 50)
		local winRate = (winsHi + 0.5 * draws) / math.max(1, totalGames)
		local dt = os.clock() - t0
		rungs[#rungs + 1] = {
			higher = hi.id,
			lower = lo.id,
			games = totalGames,
			wins = winsHi,
			draws = draws,
			losses = lossesHi,
			winRate = winRate,
			eloDiff = elo,
			ci95 = ci,
			seconds = dt,
		}
		if not opts.json then
			print(string.format("Ladder %-12s vs %-12s (%2d games, %4.1fs): +%d / =%d / -%d (%5.1f%%) | Delta %+6.1f +/- %.1f",
				hi.id, lo.id, totalGames, dt, winsHi, draws, lossesHi, winRate * 100, elo, ci))
			io.flush()
		end
	end
	if opts.json then
		io.write(Storage.encodeJSON({ rungs = rungs }) .. "\n")
	end
end
