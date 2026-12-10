--!optimize 2
-- src/core/gauntlet.lua
-- 7-Stage Bot Ladder Gauntlet Campaign & Anti-Blunder Guard Trainer Helper.
local M = {}

M.STAGES = {
	{ order = 1, kind = "bot",   id = "pip",   name = "Stage 1: Pip (~850)",         medal = "Bronze" },
	{ order = 2, kind = "bot",   id = "milo",  name = "Stage 2: Milo (~1200)",       medal = "Bronze+" },
	{ order = 3, kind = "bot",   id = "sora",  name = "Stage 3: Sora (~1550)",       medal = "Silver" },
	{ order = 4, kind = "bot",   id = "vex",   name = "Stage 4: Vex (~1750)",        medal = "Gold" },
	{ order = 5, kind = "bot",   id = "atlas", name = "Stage 5: Atlas (~1850)",      medal = "Platinum" },
	{ order = 6, kind = "bot",   id = "aegis", name = "Stage 6: Aegis (~1950+)",     medal = "Diamond" },
	{ order = 7, kind = "coach", id = "rex",   name = "Final Boss: Coach Rex (1950+)", medal = "Grandmaster Crown" },
}

function M.defaultData()
	return {
		stage = 1,
		cleared = {},
		wins = 0,
		attempts = 0,
		crownEarned = false,
	}
end

function M.normalize(raw)
	local d = M.defaultData()
	if type(raw) == "table" then
		if type(raw.stage) == "number" then d.stage = math.max(1, math.min(#M.STAGES, math.floor(raw.stage))) end
		if type(raw.wins) == "number" then d.wins = raw.wins end
		if type(raw.attempts) == "number" then d.attempts = raw.attempts end
		if raw.crownEarned == true then d.crownEarned = true end
		if type(raw.cleared) == "table" then
			for k, v in pairs(raw.cleared) do
				if v then d.cleared[k] = true end
			end
		end
	end
	return d
end

function M.currentStage(data)
	local d = M.normalize(data)
	return M.STAGES[d.stage] or M.STAGES[1]
end

function M.recordOutcome(data, stageId, won)
	local d = M.normalize(data)
	d.attempts = (d.attempts or 0) + 1
	if won then
		d.wins = (d.wins or 0) + 1
		d.cleared[stageId] = true
		local clearedCount = 0
		for i = 1, #M.STAGES do
			if d.cleared[M.STAGES[i].id] then clearedCount = clearedCount + 1 end
		end
		if clearedCount >= #M.STAGES then
			d.crownEarned = true
			d.stage = #M.STAGES
		else
			for i = 1, #M.STAGES do
				if not d.cleared[M.STAGES[i].id] then
					d.stage = i
					break
				end
			end
		end
	end
	return d
end

function M.summary(data)
	local d = M.normalize(data)
	local cleared = 0
	for i = 1, #M.STAGES do
		if d.cleared[M.STAGES[i].id] then cleared = cleared + 1 end
	end
	return {
		clearedCount = cleared,
		totalStages = #M.STAGES,
		current = M.currentStage(d),
		crownEarned = d.crownEarned == true,
		wins = d.wins or 0,
		attempts = d.attempts or 0,
	}
end

-- Anti-Blunder Guard: quickly checks if a human move drops >= threshold cp or misses Mate-in-1.
function M.checkBlunder(Engine, prePos, move, postPos, opts)
	opts = opts or {}
	local threshold = tonumber(opts.thresholdCp) or 250
	if not Engine or not prePos or not move or not postPos then
		return { dangerous = false }
	end
	local stAfter = Engine.gameStatus(postPos, opts.repCounts)
	if stAfter == "checkmate" then
		return { dangerous = false }
	end
	local preAna = Engine.analyze(prePos, {
		maxDepth = opts.maxDepth or 3,
		timeLimit = opts.timeLimit or 0.12,
		maxNodes = opts.maxNodes or 4000,
		weights = opts.weights,
	})
	if not preAna or not preAna.bestMove then
		return { dangerous = false }
	end
	if preAna.bestMove.from == move.from and preAna.bestMove.to == move.to and preAna.bestMove.promo == move.promo then
		return { dangerous = false }
	end
	local postAna = Engine.analyze(postPos, {
		maxDepth = math.max(2, (opts.maxDepth or 3) - 1),
		timeLimit = opts.timeLimit or 0.10,
		maxNodes = opts.maxNodes or 3500,
		weights = opts.weights,
	})
	local beforeCp = preAna.score or 0
	local afterCp = -(postAna and postAna.score or 0)
	local drop = beforeCp - afterCp
	local missedMate = (beforeCp >= 900000 and afterCp < 900000)
	local dangerous = missedMate or (drop >= threshold and afterCp < 400)
	return {
		dangerous = dangerous,
		dropCp = math.max(0, drop),
		missedMate = missedMate,
		bestSAN = preAna.bestSAN,
		bestUCI = preAna.bestUCI,
		afterCp = afterCp,
	}
end

return M
