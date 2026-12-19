--!optimize 2
-- src/core/bots.lua
-- Named AI Chess Personalities + Contextual In-Game Bot Messages / Banter.
-- Backed by 550+ distinct personality lines in src/core/bot_lines.lua with
-- non-repeating rotation and offbeat wildcard flavor across all 6 opponent bots.
local BotLines = require("src.core.bot_lines")

local M = {}

M.QUICK_CHATS = {
	{ id = "glhf", short = "GL!", text = "Good luck, have fun!" },
	{ id = "nice", short = "Nice!", text = "Nice move!" },
	{ id = "oops", short = "Oops!", text = "Oops!" },
	{ id = "gg", short = "GG!", text = "Well played, GG!" },
}

local LINE_BANK = BotLines.build()

local BOTS = {
	{
		id = "pip",
		name = "Pip",
		elo = 950,
		preset = "beginner",
		weights = "balanced",
		gambitBook = false,
		badge = "P",
		color = { 88, 179, 104 },
		title = "Club Beginner",
		bio = "Friendly beginner learning the ropes — loves active pieces and occasionally forgets a pawn!",
		lines = LINE_BANK.pip,
	},
	{
		id = "nova",
		name = "Nova",
		elo = 1250,
		preset = "casual",
		weights = "aggressive",
		gambitBook = true,
		badge = "N",
		color = { 244, 114, 182 },
		title = "Coffeehouse Romantic",
		bio = "Cheerful cafe tactician who loves gambits, brave sacrifices, and lively game chatter!",
		lines = LINE_BANK.nova,
	},
	{
		id = "milo",
		name = "Milo",
		elo = 1350,
		preset = "casual",
		weights = "balanced",
		gambitBook = false,
		badge = "M",
		color = { 82, 156, 224 },
		title = "Blitz Tactician",
		bio = "Weekend club player who lives for forks, pins, and fast tactical brawls.",
		lines = LINE_BANK.milo,
	},
	{
		id = "sora",
		name = "Sora",
		elo = 1650,
		preset = "intermediate",
		weights = "positional",
		gambitBook = false,
		badge = "S",
		color = { 168, 126, 224 },
		title = "Positional Strategist",
		bio = "Calm tournament player who prizes bishop pairs, outposts, and clean pawn structure.",
		lines = LINE_BANK.sora,
	},
	{
		id = "kairo",
		name = "Kairo",
		elo = 1725,
		preset = "intermediate",
		weights = "petrosian_fortress",
		gambitBook = false,
		badge = "K",
		color = { 45, 212, 191 },
		title = "Zen Strategist",
		bio = "Philosophical master of calm prophylaxis, outposts, and serene dry humor.",
		lines = LINE_BANK.kairo,
	},
	{
		id = "vex",
		name = "Vex",
		elo = 1850,
		preset = "strong",
		weights = "aggressive",
		gambitBook = true,
		badge = "V",
		color = { 229, 134, 52 },
		title = "Gambit Daredevil",
		bio = "Sharp attacking specialist who thrives on King's Gambits, sacrifices, and opposite-side storms.",
		lines = LINE_BANK.vex,
	},
	{
		id = "atlas",
		name = "Atlas",
		elo = 1900,
		preset = "strong",
		weights = "endgame",
		gambitBook = false,
		badge = "A",
		color = { 216, 172, 62 },
		title = "Endgame Grinder",
		bio = "Relentless technician happy to trade Queens on move 10 and squeeze a half-pawn edge.",
		lines = LINE_BANK.atlas,
	},
	{
		id = "aegis",
		name = "Aegis",
		elo = 2100,
		preset = "expert",
		weights = "balanced",
		gambitBook = false,
		badge = "Ω",
		color = { 208, 72, 82 },
		title = "Grandmaster Engine",
		bio = "Maximum-depth (~2100+ Elo) tactical and positional machine — zero mercy on hanging pawns.",
		lines = LINE_BANK.aegis,
	},
}

local PRESET_DEFAULT_BOT = {
	beginner = "pip",
	casual = "milo",
	intermediate = "sora",
	strong = "vex",
	expert = "aegis",
}

local PIECE_WORDS = {
	[1] = "pawn",
	[2] = "Knight",
	[3] = "Bishop",
	[4] = "Rook",
	[5] = "Queen",
}

local bucketCursors = {}
local lastPickedLine = {}

function M.list()
	return BOTS
end

function M.count()
	return #BOTS
end

function M.get(idOrIdx)
	if type(idOrIdx) == "number" then
		return BOTS[((idOrIdx - 1) % #BOTS) + 1]
	end
	for i = 1, #BOTS do
		if BOTS[i].id == idOrIdx then
			return BOTS[i]
		end
	end
	return BOTS[1]
end

-- Returns total unique template responses across one bot (or all bots if nil).
function M.responseCount(idOrIdx)
	local total = 0
	if idOrIdx ~= nil then
		local b = type(idOrIdx) == "table" and idOrIdx or M.get(idOrIdx)
		for _, pool in pairs(b.lines) do
			total = total + #pool
		end
		return total
	end
	for i = 1, #BOTS do
		for _, pool in pairs(BOTS[i].lines) do
			total = total + #pool
		end
	end
	return total
end

function M.forPreset(presetId)
	local bid = PRESET_DEFAULT_BOT[presetId] or "pip"
	return M.get(bid)
end

function M.displayName(bot, customName)
	local b = type(bot) == "table" and bot or M.get(bot)
	if type(customName) == "string" then
		local trimmed = customName:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed ~= "" then
			return trimmed
		end
	end
	return b.name
end

local function formatTemplate(tpl, vars)
	return (tpl:gsub("{([%w_]+)}", function(k)
		return tostring((vars and vars[k]) or k)
	end))
end

local function pickPool(bot, bucketName, vars, seed)
	local pool = bot.lines[bucketName] or bot.lines.normal or bot.lines.wildcard
	if not pool or #pool == 0 then
		return "..."
	end
	local key = bot.id .. ":" .. tostring(bucketName)
	local n = #pool
	local idx
	if seed ~= nil then
		idx = ((math.abs(math.floor(tonumber(seed) or 1)) - 1) % n) + 1
	else
		local cur = (bucketCursors[key] or 0) + 1
		if cur > n then cur = 1 end
		idx = cur
	end
	if n > 1 and pool[idx] == lastPickedLine[key] then
		idx = (idx % n) + 1
	end
	bucketCursors[key] = idx
	lastPickedLine[key] = pool[idx]
	return formatTemplate(pool[idx], vars)
end

-- Compute a contextual, non-repetitive message for a bot given event & game telemetry.
function M.react(botOrId, event, ctx)
	local bot = type(botOrId) == "table" and botOrId or M.get(botOrId)
	ctx = ctx or {}
	local seed = ctx.seed or ctx.ply
	local sNum = math.abs(math.floor(tonumber(seed) or 1))
	local vars = {
		name = M.displayName(bot, ctx.customName),
		opening = ctx.openingName or "this opening",
		piece = PIECE_WORDS[math.abs(tonumber(ctx.capturedType) or 0)] or "piece",
		result = ctx.result or "",
	}

	if event == "greeting" then
		local line = pickPool(bot, "greeting", vars, seed)
		if ctx.customName and ctx.customName ~= "" and ctx.customName ~= bot.name then
			line = string.format("Hey! I'm %s (%s style, ~%d). Ready whenever you are!", vars.name, bot.name, bot.elo)
		end
		return line, "greeting"
	end

	if event == "wildcard" then
		return pickPool(bot, "wildcard", vars, seed), "wildcard"
	end

	if event == "endgame_reached" or event == "variant_start" or event == "comeback" or event == "joke" then
		local bName = (event == "joke") and "chat_joke" or event
		return pickPool(bot, bName, vars, seed), bName
	end

	if event == "gameover" then
		local bucket = "draw"
		if ctx.botWon == true then bucket = "win"
		elseif ctx.botWon == false then bucket = "lose" end
		return pickPool(bot, bucket, vars, seed), bucket
	end

	if event == "player_chat" then
		local qid = tostring(ctx.quickId or ""):lower()
		local low = tostring(ctx.text or ""):lower()
		local bucket = "chat_custom"
		if qid == "joke" or low:find("joke", 1, true) or low:find("funny", 1, true) or low:find("laugh", 1, true) then
			bucket = "chat_joke"
		elseif qid == "glhf" or low:find("good luck", 1, true) or low == "gl" or low == "glhf" then
			bucket = "chat_glhf"
		elseif qid == "nice" or low:find("nice", 1, true) or low:find("great", 1, true) or low:find("good move", 1, true) then
			bucket = "chat_nice"
		elseif qid == "oops" or low:find("oops", 1, true) or low:find("blunder", 1, true) or low:find("miss", 1, true) then
			bucket = "chat_oops"
		elseif qid == "gg" or low:find("gg", 1, true) or low:find("well played", 1, true) or low:find("thanks", 1, true) then
			bucket = "chat_gg"
		elseif (sNum % 5 == 0) and bot.lines.wildcard then
			bucket = "wildcard"
		end
		return pickPool(bot, bucket, vars, seed), bucket
	end

	if event == "user_move" then
		if ctx.promoted then
			return pickPool(bot, "user_promote", vars, seed), "user_promote"
		end
		if ctx.capturedType and math.abs(ctx.capturedType) >= 2 then
			return pickPool(bot, "user_capture_major", vars, seed), "user_capture_major"
		end
		if ctx.isCheck then
			return pickPool(bot, "user_check", vars, seed), "user_check"
		end
		if ctx.isCastle then
			return pickPool(bot, "user_castle", vars, seed), "user_castle"
		end
		if ctx.openingName and ctx.openingChanged and (ctx.ply or 0) <= 12 then
			local b = ctx.openingName:lower():find("gambit", 1, true) and "opening_gambit" or "opening"
			return pickPool(bot, b, vars, seed), b
		end
		return nil, nil
	end

	-- Default: "bot_move" — prioritize tactical milestones -> eval swings -> openings -> wildcard/normal chatter.
	local botScore = tonumber(ctx.botScore) or 0
	local prevBotScore = tonumber(ctx.prevBotScore)
	local playerSwing = prevBotScore and (prevBotScore - botScore) or 0

	if botScore >= 900000 then
		return pickPool(bot, "mate_seen", vars, seed), "mate_seen"
	end
	if ctx.promoted then
		return pickPool(bot, "bot_promote", vars, seed), "bot_promote"
	end
	if ctx.capturedType and math.abs(ctx.capturedType) >= 2 then
		return pickPool(bot, "bot_capture_major", vars, seed), "bot_capture_major"
	end
	if ctx.isCheck then
		return pickPool(bot, "bot_check", vars, seed), "bot_check"
	end
	if ctx.isCastle then
		return pickPool(bot, "bot_castle", vars, seed), "bot_castle"
	end
	if playerSwing >= 240 and (ctx.ply or 0) >= 6 then
		return pickPool(bot, "user_great", vars, seed), "user_great"
	end
	if playerSwing <= -220 and (ctx.ply or 0) >= 6 then
		return pickPool(bot, "user_blunder", vars, seed), "user_blunder"
	end
	if ctx.openingName and ctx.openingChanged and (ctx.ply or 0) <= 10 then
		local b = ctx.openingName:lower():find("gambit", 1, true) and "opening_gambit" or "opening"
		return pickPool(bot, b, vars, seed), b
	end
	if botScore >= 280 then
		return pickPool(bot, "winning", vars, seed), "winning"
	end
	if botScore <= -280 then
		return pickPool(bot, "losing", vars, seed), "losing"
	end
	if (sNum % 4 == 0) and bot.lines.wildcard then
		return pickPool(bot, "wildcard", vars, seed), "wildcard"
	end
	return pickPool(bot, "normal", vars, seed), "normal"
end

return M
