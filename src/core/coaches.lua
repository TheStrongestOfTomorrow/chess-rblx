--!optimize 2
-- src/core/coaches.lua
-- Chess Coaches powered strictly by the highest-rated ("expert", ~1950+) engine model,
-- decoupled from the opponent Bot's ELO rating. Provides distinct coaching personalities,
-- custom coach renaming, real-time move grading explanations, and 700+ varied responses
-- backed by src/core/coach_lines.lua with non-repeating rotation and wildcard flavor.
local CoachLines = require("src.core.coach_lines")

local M = {}

M.MODEL_PRESET = "expert"
M.MODEL_ELO = 1950

M.QUICK_CHATS = {
	{ id = "ask_plan", short = "Plan?", text = "What's the best plan here?" },
	{ id = "why",      short = "Why?",  text = "Why did my last move rate like that?" },
	{ id = "oops",     short = "Oops!", text = "Oops, what did I miss?" },
	{ id = "gg",       short = "GG!",   text = "Great game, thanks Coach!" },
}

local LINE_BANK = CoachLines.build()

local COACHES = {
	{
		id = "sunny",
		name = "Sunny",
		badge = "S",
		color = { 88, 179, 104 },
		title = "Encouraging Mentor",
		bio = "Warm, plain-English Grandmaster coach (~1950+ model) who explains ideas clearly while you play any opponent.",
		lines = LINE_BANK.sunny,
	},
	{
		id = "marco",
		name = "Marco",
		badge = "M",
		color = { 229, 134, 52 },
		title = "Tactical Drillmaster",
		bio = "Sharp tactical coach (~1950+ model) obsessed with checks, captures, forks, and punishing hanging pieces.",
		lines = LINE_BANK.marco,
	},
	{
		id = "nadia",
		name = "Nadia",
		badge = "N",
		color = { 168, 126, 224 },
		title = "GM Strategist",
		bio = "Calm Grandmaster positional coach (~1950+ model) focused on piece harmony, pawn breaks, and prophylaxis.",
		lines = LINE_BANK.nadia,
	},
	{
		id = "rex",
		name = "Rex",
		badge = "R",
		color = { 208, 72, 82 },
		title = "Blunt Challenger",
		bio = "Witty, brutally honest Grandmaster coach (~1950+ model) who calls out blunders with humor and exact fixes.",
		lines = LINE_BANK.rex,
	},
	{
		id = "luna",
		name = "Luna",
		badge = "L",
		color = { 139, 92, 246 },
		title = "Attacking Architect",
		bio = "Creative Grandmaster coach (~1950+ model) who celebrates bold initiative, diagonals, and inspiring comebacks.",
		lines = LINE_BANK.luna,
	},
}

local PIECE_WORDS = {
	[1] = "pawn",
	[2] = "Knight",
	[3] = "Bishop",
	[4] = "Rook",
	[5] = "Queen",
}

-- Per-(coach, bucket) rolling cursor & last-picked tracking so dialogue never feels stale.
local bucketCursors = {}
local lastPickedLine = {}

function M.list()
	return COACHES
end

function M.count()
	return #COACHES
end

function M.get(idOrIdx)
	if type(idOrIdx) == "number" then
		return COACHES[((idOrIdx - 1) % #COACHES) + 1]
	end
	for i = 1, #COACHES do
		if COACHES[i].id == idOrIdx then
			return COACHES[i]
		end
	end
	return COACHES[1]
end

-- Returns total unique template responses across one coach (or all coaches if nil).
function M.responseCount(idOrIdx)
	local total = 0
	if idOrIdx ~= nil then
		local c = type(idOrIdx) == "table" and idOrIdx or M.get(idOrIdx)
		for _, pool in pairs(c.lines) do
			total = total + #pool
		end
		return total
	end
	for i = 1, #COACHES do
		for _, pool in pairs(COACHES[i].lines) do
			total = total + #pool
		end
	end
	return total
end

function M.displayName(coachOrId, customName)
	local c = type(coachOrId) == "table" and coachOrId or M.get(coachOrId)
	if type(customName) == "string" then
		local trimmed = customName:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed ~= "" then
			return trimmed
		end
	end
	return c.name
end

local function formatTpl(tpl, vars)
	return (tpl:gsub("{([%w_]+)}", function(k)
		return tostring((vars and vars[k]) or "")
	end))
end

local function pickPool(coach, bucketName, vars, seed)
	local pool = coach.lines[bucketName] or coach.lines.best or coach.lines.wildcard
	if not pool or #pool == 0 then return "" end
	local key = coach.id .. ":" .. tostring(bucketName)
	local n = #pool
	local idx
	if seed ~= nil then
		idx = ((math.abs(math.floor(tonumber(seed) or 1)) - 1) % n) + 1
	else
		local cur = (bucketCursors[key] or 0) + 1
		if cur > n then cur = 1 end
		idx = cur
	end
	-- Avoid back-to-back repetition whenever a bucket has multiple lines.
	if n > 1 and pool[idx] == lastPickedLine[key] then
		idx = (idx % n) + 1
	end
	bucketCursors[key] = idx
	lastPickedLine[key] = pool[idx]
	return formatTpl(pool[idx], vars)
end

-- Helper to describe why a good move worked based on move context.
local function buildMoveReason(ctx)
	local parts = {}
	if ctx.isCheck then
		parts[#parts + 1] = "delivers check with tempo"
	elseif ctx.isCastle then
		parts[#parts + 1] = "secures King safety & connects Rooks"
	elseif ctx.promoted then
		parts[#parts + 1] = "promotes a passed pawn"
	elseif ctx.capturedType and math.abs(ctx.capturedType) >= 2 then
		local pw = PIECE_WORDS[math.abs(ctx.capturedType)] or "piece"
		parts[#parts + 1] = "wins the " .. pw
	elseif ctx.openingName and ctx.openingName ~= "Starting Position" and (ctx.ply or 0) <= 10 then
		parts[#parts + 1] = "follows " .. ctx.openingName
	end
	if #parts == 0 then return "" end
	return " — " .. table.concat(parts, ", ")
end

-- Evaluates a player's move strictly using the highest-rated ("expert") model.
function M.evaluateMove(engine, posBefore, move, posAfter, opts)
	if engine == nil or type(engine.evaluateMove) ~= "function" then
		return nil
	end
	local eOpts = {}
	if type(opts) == "table" then
		for k, v in pairs(opts) do eOpts[k] = v end
	end
	eOpts.preset = M.MODEL_PRESET
	eOpts.maxDepth = eOpts.maxDepth or 4
	eOpts.timeLimit = eOpts.timeLimit or 0.14
	eOpts.maxNodes = eOpts.maxNodes or 4500
	return engine.evaluateMove(posBefore, move, posAfter, eOpts)
end

function M.comment(coachOrId, event, ctx)
	local coach = type(coachOrId) == "table" and coachOrId or M.get(coachOrId)
	ctx = ctx or {}
	local seed = ctx.seed or ctx.ply
	local sNum = math.abs(math.floor(tonumber(seed) or 1))
	local evalRes = ctx.evalRes or {}
	local pvText = (evalRes.pvSAN and #evalRes.pvSAN > 0) and table.concat(evalRes.pvSAN, " ", 1, math.min(3, #evalRes.pvSAN))
		or (ctx.pvText or (evalRes.bestSAN or ""))
	local vsText = ctx.botName and string.format("%s (~%d)", ctx.botName, tonumber(ctx.botElo) or 1500) or "the engine"

	local vars = {
		name = M.displayName(coach, ctx.customName),
		vs = vsText,
		bot = ctx.botName or "the bot",
		played = evalRes.playedSAN or ctx.playedSAN or "that move",
		best = evalRes.bestSAN or ctx.bestSAN or "the top move",
		pv = pvText ~= "" and pvText or "solid development",
		cpLoss = tostring(math.floor((evalRes.cpLoss or ctx.cpLoss or 0) + 0.5)),
		opening = ctx.openingName or "opening theory",
		reason = buildMoveReason(ctx),
		result = ctx.result or "*",
		eval = ctx.evalText or "+0.0",
		tip = ctx.tip or "",
		streak = tostring(tonumber(ctx.streak) or 0),
		ply = tostring(tonumber(ctx.ply) or sNum),
	}

	if event == "greeting" then
		return pickPool(coach, "greeting", vars, seed), "greeting"
	end

	if event == "wildcard" then
		return pickPool(coach, "wildcard", vars, seed), "wildcard"
	end

	if event == "endgame_reached" or event == "variant_start" or event == "comeback" or event == "joke" then
		if coach.lines[event] then
			return pickPool(coach, event, vars, seed), event
		end
	end

	if event == "move_eval" then
		if evalRes.missedMate then
			return pickPool(coach, "missed_mate", vars, seed), "missed_mate"
		end
		local cid = evalRes.classId or "good"
		-- Surface time-scramble urgencies, hot streaks, or occasional offbeat "something else" wildcard tips cleanly.
		if ctx.clockSec and ctx.clockSec > 0 and ctx.clockSec < 30 and (sNum % 3 == 0) and coach.lines.time_scramble then
			return pickPool(coach, "time_scramble", vars, seed), "time_scramble"
		end
		if (tonumber(ctx.streak) or 0) >= 3 and (cid == "best" or cid == "excellent" or cid == "great" or cid == "brilliant")
			and (sNum % 2 == 0) and coach.lines.streak_hot then
			return pickPool(coach, "streak_hot", vars, seed), "streak_hot"
		end
		if cid == "good" and (sNum % 7 == 0) and coach.lines.wildcard then
			return pickPool(coach, "wildcard", vars, seed), "wildcard"
		end
		return pickPool(coach, cid, vars, seed), cid
	end

	if event == "bot_blunder" then
		return pickPool(coach, "bot_blunder", vars, seed), "bot_blunder"
	end

	if event == "advice" then
		return pickPool(coach, "advice", vars, seed), "advice"
	end

	if event == "player_chat" then
		local qid = tostring(ctx.quickId or ""):lower()
		local rawText = tostring(ctx.text or "")
		local low = rawText:lower()
		if qid == "why" or low:find("why", 1, true) or low:find("rate", 1, true) then
			if ctx.lastEval then
				local oldCtx = {
					evalRes = ctx.lastEval,
					openingName = ctx.lastEval.openingName or ctx.openingName,
					isCheck = ctx.lastEval.isCheck,
					isCastle = ctx.lastEval.isCastle,
					promoted = ctx.lastEval.promoted,
					capturedType = ctx.lastEval.capturedType,
					ply = ctx.lastEval.ply or seed,
					customName = ctx.customName,
					botName = ctx.botName,
					botElo = ctx.botElo,
				}
				return M.comment(coach, "move_eval", oldCtx)
			end
			return pickPool(coach, "why_none", vars, seed), "why_none"
		end
		if qid == "oops" or low:find("oops", 1, true) or low:find("miss", 1, true) then
			if ctx.lastEval and (ctx.lastEval.classId == "mistake" or ctx.lastEval.classId == "blunder" or ctx.lastEval.classId == "inaccuracy") then
				return M.comment(coach, "move_eval", {
					evalRes = ctx.lastEval,
					customName = ctx.customName,
					botName = ctx.botName,
					botElo = ctx.botElo,
				})
			end
			return pickPool(coach, "oops", vars, seed), "oops"
		end
		if qid == "gg" or low:find("gg", 1, true) or low:find("thanks", 1, true) then
			return pickPool(coach, "gg", vars, seed), "gg"
		end
		if qid == "joke" or low:find("joke", 1, true) or low:find("funny", 1, true) or low:find("laugh", 1, true) then
			if coach.lines.joke then
				return pickPool(coach, "joke", vars, seed), "joke"
			end
		end
		if ctx.adviceLine then
			return ctx.adviceLine, "advice"
		end
		if rawText ~= "" and qid == "" then
			if (sNum % 4 == 0) and coach.lines.wildcard then
				return pickPool(coach, "wildcard", vars, seed), "wildcard"
			end
			if coach.lines.custom_chat then
				return pickPool(coach, "custom_chat", vars, seed), "custom_chat"
			end
		end
		return pickPool(coach, "oops", vars, seed), "oops"
	end

	if event == "gameover" then
		local bucket = "draw"
		if ctx.playerWon == true then bucket = "win"
		elseif ctx.playerWon == false then bucket = "lose" end
		return pickPool(coach, bucket, vars, seed), bucket
	end

	return pickPool(coach, "greeting", vars, seed), "greeting"
end

return M
