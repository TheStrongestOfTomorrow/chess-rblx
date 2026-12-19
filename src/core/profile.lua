--!optimize 2
-- src/core/profile.lua
-- Player Profile, Rapid/Boss Elo Rating Ladder, Rank Titles, Daily Puzzle Streak,
-- and 16 Vault-persisted Achievements.
local M = {}

local TITLES = {
	{ min = 1900, code = "GM",  name = "Grandmaster",      color = { 235, 186, 62 } },
	{ min = 1700, code = "FM",  name = "FIDE Master",      color = { 216, 126, 62 } },
	{ min = 1500, code = "CM",  name = "Candidate Master", color = { 168, 126, 224 } },
	{ min = 1250, code = "TAC", name = "Tactician",        color = { 82, 156, 224 } },
	{ min = 1000, code = "CLB", name = "Club Player",      color = { 88, 179, 104 } },
	{ min = 0,    code = "NOV", name = "Novice",           color = { 154, 164, 184 } },
}

M.ACHIEVEMENTS = {
	{ id = "first_win",      name = "First Victory",     desc = "Win a game against any opponent Bot" },
	{ id = "streak_3",       name = "Hot Streak",        desc = "Win 3 games in a row against Bots or Coaches" },
	{ id = "giant_slayer",   name = "Giant Slayer",      desc = "Defeat an 1850+ Bot (Vex, Atlas, or Aegis)" },
	{ id = "aegis_breaker",  name = "Engine Crusher",    desc = "Defeat Aegis (~2100+)" },
	{ id = "coach_slayer",   name = "Teacher Surpassed", desc = "Beat an Expert Coach (~2100+) in Boss Mode" },
	{ id = "brilliant_mind", name = "Spark of Genius",   desc = "Play a !! Brilliant sacrifice move" },
	{ id = "sharpshooter",   name = "Sharpshooter",      desc = "Finish a reviewed game with 90%+ accuracy" },
	{ id = "clean_sweep",    name = "Blunder-Free",      desc = "Win a 10+ ply reviewed game with 0 blunders" },
	{ id = "puzzle_solver",  name = "Tactical Eye",      desc = "Solve 5+ tactical puzzles" },
	{ id = "rush_5",         name = "Speed Demon",       desc = "Score 5+ in a single Puzzle Rush" },
	{ id = "daily_streak",   name = "Daily Solver",      desc = "Solve the Daily Puzzle" },
	{ id = "scholar_grad",   name = "Chess Scholar",     desc = "Master 5+ Learn Chess stages" },
	{ id = "opening_master", name = "Opening Theorist",  desc = "Reach SRS Level 3+ in an Opening branch" },
	{ id = "endgame_tech",   name = "Endgame Maestro",   desc = "Win an Endgame Drill" },
	{ id = "marathon",       name = "Marathon Battle",   desc = "Finish a game lasting 40+ plies" },
	{ id = "blindfold_ace",  name = "Third Eye",         desc = "Win a game with Blindfold Mode active" },
	{ id = "gauntlet_champ", name = "Gauntlet Champion", desc = "Earn the Grandmaster Crown across all 7 Gauntlet stages" },
	{ id = "master_scholar", name = "Master Annotator",  desc = "Study an Immortal Master Study or save your own chapter" },
	{ id = "chess960_win",   name = "Fischer Random Ace",desc = "Win a Chess960 / Custom Variant match" },
	{ id = "tactician_25",   name = "Puzzle Centurion",  desc = "Solve 25+ tactical puzzles total" },
}

local ACH_BY_ID = {}
for i = 1, #M.ACHIEVEMENTS do
	ACH_BY_ID[M.ACHIEVEMENTS[i].id] = M.ACHIEVEMENTS[i]
end

function M.defaultData()
	return {
		elo = 1200,
		peakElo = 1200,
		games = 0,
		wins = 0,
		losses = 0,
		draws = 0,
		winStreak = 0,
		bestStreak = 0,
		puzzlesSolved = 0,
		dailyStreak = 0,
		lastDailyKey = "",
		achievements = {},
	}
end

function M.normalize(raw)
	local d = M.defaultData()
	if type(raw) == "table" then
		for k, v in pairs(d) do
			if raw[k] ~= nil and type(raw[k]) == type(v) then
				d[k] = raw[k]
			end
		end
	end
	if type(d.achievements) ~= "table" then
		d.achievements = {}
	end
	return d
end

function M.getTitle(elo)
	local r = tonumber(elo) or 1200
	for i = 1, #TITLES do
		if r >= TITLES[i].min then
			return TITLES[i]
		end
	end
	return TITLES[#TITLES]
end

function M.expectedScore(playerElo, oppElo)
	return 1 / (1 + math.pow(10, ((oppElo or 1200) - (playerElo or 1200)) / 400))
end

function M.updateElo(profile, oppElo, score)
	local p = M.normalize(profile)
	local exp = M.expectedScore(p.elo, oppElo)
	local k = (p.games < 20 or p.elo < 1400) and 32 or 24
	local delta = math.floor(k * (score - exp) + 0.5)
	p.elo = math.max(400, p.elo + delta)
	if p.elo > (p.peakElo or 0) then
		p.peakElo = p.elo
	end
	p.games = (p.games or 0) + 1
	if score >= 0.99 then
		p.wins = (p.wins or 0) + 1
		p.winStreak = (p.winStreak or 0) + 1
		if p.winStreak > (p.bestStreak or 0) then
			p.bestStreak = p.winStreak
		end
	elseif score <= 0.01 then
		p.losses = (p.losses or 0) + 1
		p.winStreak = 0
	else
		p.draws = (p.draws or 0) + 1
		p.winStreak = 0
	end
	return p, delta
end

function M.todayKey(unixTs)
	if type(os) == "table" and type(os.date) == "function" then
		return tostring(os.date("!%Y-%m-%d", unixTs))
	end
	return "2026-01-01"
end

function M.pickDailyPuzzle(puzzlesList, dayKey)
	if not puzzlesList or #puzzlesList == 0 then return nil, "" end
	local key = tostring(dayKey or M.todayKey())
	local h = 2166136261
	for i = 1, #key do
		h = (h * 16777619 + string.byte(key, i)) % 2147483647
	end
	local idx = (h % #puzzlesList) + 1
	return puzzlesList[idx], key
end

function M.markDailySolved(profile, dayKey)
	local p = M.normalize(profile)
	local key = tostring(dayKey or M.todayKey())
	local firstToday = (p.lastDailyKey ~= key)
	if firstToday then
		p.dailyStreak = (p.dailyStreak or 0) + 1
		p.lastDailyKey = key
	end
	return p, firstToday
end

function M.unlock(profile, id, ts)
	local p = M.normalize(profile)
	if not ACH_BY_ID[id] or p.achievements[id] ~= nil then
		return p, nil
	end
	p.achievements[id] = tonumber(ts) or os.time()
	return p, ACH_BY_ID[id]
end

function M.unlockedCount(profile)
	local p = M.normalize(profile)
	local n = 0
	for k in pairs(p.achievements) do
		if ACH_BY_ID[k] then n = n + 1 end
	end
	return n, #M.ACHIEVEMENTS
end

function M.evaluateAchievements(profile, ctx)
	local p = M.normalize(profile)
	ctx = ctx or {}
	local newly = {}
	local function try(id, cond)
		if cond and p.achievements[id] == nil and ACH_BY_ID[id] then
			p.achievements[id] = tonumber(ctx.ts) or os.time()
			newly[#newly + 1] = ACH_BY_ID[id]
		end
	end

	try("first_win", (p.wins or 0) >= 1 or (ctx.outcome == "win"))
	try("streak_3", (p.winStreak or 0) >= 3 or (p.bestStreak or 0) >= 3)
	try("giant_slayer", ctx.outcome == "win" and (tonumber(ctx.oppElo) or 0) >= 1850)
	try("aegis_breaker", ctx.outcome == "win" and ctx.botId == "aegis")
	try("coach_slayer", ctx.outcome == "win" and ctx.vsCoach == true)
	try("brilliant_mind", ctx.brilliant == true)
	try("sharpshooter", (tonumber(ctx.accuracy) or 0) >= 90 and (tonumber(ctx.plyCount) or 0) >= 8)
	try("clean_sweep", ctx.won == true and (tonumber(ctx.blunders) or 1) == 0 and (tonumber(ctx.plyCount) or 0) >= 10)
	try("puzzle_solver", (p.puzzlesSolved or 0) >= 5 or (tonumber(ctx.puzzleRating) or 0) >= 1300)
	try("rush_5", (tonumber(ctx.rushScore) or 0) >= 5)
	try("daily_streak", (p.dailyStreak or 0) >= 1 or ctx.dailySolved == true)
	try("scholar_grad", (tonumber(ctx.lessonsDone) or 0) >= 5)
	try("opening_master", ctx.openingMastered == true)
	try("endgame_tech", ctx.endgameWon == true)
	try("marathon", (tonumber(ctx.plyCount) or 0) >= 40)
	try("blindfold_ace", ctx.outcome == "win" and ctx.blindfold == true)
	try("gauntlet_champ", ctx.gauntletCrown == true)
	try("master_scholar", ctx.studyOpened == true)
	try("chess960_win", ctx.outcome == "win" and ctx.variantId ~= nil and ctx.variantId ~= "standard")
	try("tactician_25", (p.puzzlesSolved or 0) >= 25)

	return p, newly
end

return M
