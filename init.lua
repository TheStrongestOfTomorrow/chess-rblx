--!optimize 2
-- init.lua
-- Chess.rblx Bootstrap & Embedding SDK.
-- Runs either:
--   1. Bundled inside dist/chess.lua (`loadstring(game:HttpGet(...))()` or LocalScript),
--   2. Directly in standalone Lua/Luau (`require("init").boot(opts)`).
--
-- Supports host embedding via either loader arguments or getgenv().CHESS_RBLX_CONTEXT.
local VERSION = "1.0.0"

local loaderRequire = (__CHESS_REQUIRE ~= nil) and __CHESS_REQUIRE or require
local buildId = (type(__CHESS_BUILD) == "string") and __CHESS_BUILD or ("dev-" .. VERSION)

local Engine = loaderRequire("src.core.engine")
local Mods = loaderRequire("mods.registry")
local Storage = loaderRequire("src.storage.storage")
local Relay = loaderRequire("src.net.relay")

local hostContext = ...

local function getGlobalEnv()
	if type(getgenv) == "function" then
		local ok, env = pcall(getgenv)
		if ok and type(env) == "table" then
			return env
		end
	end
	return _G
end

local function isRobloxClient()
	if type(game) ~= "userdata" and type(game) ~= "table" then
		return false
	end
	local ok, players = pcall(function() return game:GetService("Players") end)
	if not ok or not players then
		return false
	end
	return players.LocalPlayer ~= nil or type(gethui) == "function"
end

local function resolveContext(explicitOpts)
	local env = getGlobalEnv()
	local globalCtx = rawget(env, "CHESS_RBLX_CONTEXT")
	local ctx = {}
	if type(globalCtx) == "table" then
		for k, v in pairs(globalCtx) do ctx[k] = v end
	end
	if type(hostContext) == "table" then
		for k, v in pairs(hostContext) do ctx[k] = v end
	end
	if type(explicitOpts) == "table" then
		for k, v in pairs(explicitOpts) do ctx[k] = v end
	end
	return ctx
end

local SLOT_KEY = "__ChessRBLXClient"

local function boot(explicitOpts)
	local ctx = resolveContext(explicitOpts)
	local env = getGlobalEnv()
	local existing = rawget(env, SLOT_KEY)

	if existing and existing.alive then
		if existing.build == buildId and ctx.reload ~= true then
			if existing.app and existing.app.window then
				if ctx.reuse ~= true then
					existing.app.window.toggle()
				else
					existing.app.window.setVisible(true)
				end
			end
			return existing
		end
		if type(existing.Unload) == "function" then
			pcall(existing.Unload)
		end
	end

	if ctx.mods then
		Mods.applyMods(ctx.mods)
	end

	local vault = Storage.createVault({
		folder = ctx.vaultFolder or "ChessRBLX",
		secret = ctx.vaultSecret or "",
		useLuaIO = ctx.useLuaIO,
	})
	pcall(vault.load)

	local relay = Relay.create(ctx.relayConfig or {})

	local app = nil
	if ctx.headless ~= true and isRobloxClient() then
		local App = loaderRequire("src.ui.app")
		ctx.vault = vault
		ctx.relay = relay
		local mounted, err = App.mount(ctx)
		if mounted then
			app = mounted
		else
			warn("[chess-rblx] GUI mount skipped: " .. tostring(err))
		end
	end

	local sdk = {
		version = VERSION,
		build = buildId,
		alive = true,
		headless = (app == nil),
		Engine = Engine,
		Mods = Mods,
		Storage = Storage,
		Relay = relay,
		Vault = vault,
		App = app,
	}

	function sdk.Search(fenOrPos, opts)
		if app and app.isRelayLocked and app.isRelayLocked() then
			return nil, "Fair Play: Search disabled during active 2P Relay"
		end
		local pos = (type(fenOrPos) == "string") and assert(Engine.fromFEN(fenOrPos)) or (fenOrPos or Engine.initialPosition())
		return Engine.search(pos, opts)
	end

	function sdk.Analyze(fenOrPos, opts)
		if app and app.isRelayLocked and app.isRelayLocked() then
			return nil, "Fair Play: Analysis disabled during active 2P Relay"
		end
		local pos = (type(fenOrPos) == "string") and assert(Engine.fromFEN(fenOrPos)) or (fenOrPos or Engine.initialPosition())
		return Engine.analyze(pos, opts)
	end

	function sdk.DetectOpening(moves, startFEN, uptoPly)
		return Engine.detectOpening(moves, startFEN, uptoPly)
	end

	function sdk.FlipSide()
		if app then app.flipBoard() end
	end

	function sdk.ToggleAnalysis()
		if app then return app.toggleAnalysis() end
		return false
	end

	function sdk.ReviewGame(opts)
		if app then return app.reviewGame(opts) end
		return false
	end

	function sdk.IsRelayLocked()
		return (app and app.isRelayLocked) and app.isRelayLocked() or false
	end

	function sdk.SetPreset(presetId)
		if app then
			app.setPreset(presetId)
		else
			vault.setSetting("preset", Engine.preset(presetId).id)
		end
	end

	function sdk.SetTheme(themeId)
		if app then
			app.setTheme(themeId)
		else
			vault.setSetting("theme", Mods.getTheme(themeId).id)
		end
	end

	function sdk.SetWeights(weightId)
		if app then
			app.setWeights(weightId)
		else
			vault.setSetting("weights", Mods.getWeights(weightId).id)
		end
	end

	function sdk.ImportFEN(fen)
		if app then return app.importFEN(fen) end
		return Engine.fromFEN(fen)
	end

	function sdk.ImportPGN(pgn)
		if app then return app.importPGN(pgn) end
		return Engine.importPGN(pgn)
	end

	function sdk.ExportPGN(game)
		return Engine.exportPGN(game)
	end

	sdk.Puzzles = Engine.Puzzles
	sdk.Lessons = Engine.Lessons
	sdk.Repertoire = Engine.Repertoire
	sdk.Bots = Engine.Bots
	sdk.Coaches = Engine.Coaches
	sdk.Profile = Engine.Profile
	sdk.Variants = Engine.Variants
	sdk.Explorer = Engine.Explorer
	sdk.Studies = Engine.Studies
	sdk.Gauntlet = Engine.Gauntlet
	sdk.ListOpenings = Engine.listOpenings

	function sdk.GetProfile()
		if app and app.getProfile then return app.getProfile() end
		local p = Engine.Profile.normalize(vault.getSetting("playerProfile", Engine.Profile.defaultData()))
		local u, tot = Engine.Profile.unlockedCount(p)
		local dp, dk = Engine.Profile.pickDailyPuzzle(Engine.Puzzles.list())
		return {
			profile = p,
			title = Engine.Profile.getTitle(p.elo),
			dailyPuzzle = dp,
			dailyKey = dk,
			unlockedCount = u,
			totalAchievements = tot,
		}
	end

	function sdk.StartDailyPuzzle()
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.startDailyPuzzle then return app.startDailyPuzzle() end
		return false, "no-ui"
	end

	function sdk.StartVariant(variantId, seed)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.startVariant then return app.startVariant(variantId, seed) end
		return true, Engine.Variants.createState(variantId, seed)
	end

	function sdk.ToggleThreatScanner(flag)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.toggleThreatScanner then return app.toggleThreatScanner(flag) end
		return false, "no-ui"
	end

	function sdk.ExploreOpenings(fenOrPos, limit)
		if sdk.IsRelayLocked() then return {}, "fair-play-lock" end
		if type(fenOrPos) == "string" then
			local pos = assert(Engine.fromFEN(fenOrPos))
			return Engine.Explorer.explore(pos, limit)
		elseif type(fenOrPos) == "table" and fenOrPos.board then
			return Engine.Explorer.explore(fenOrPos, limit)
		elseif app and app.exploreOpenings then
			return app.exploreOpenings(type(fenOrPos) == "number" and fenOrPos or limit)
		end
		return Engine.Explorer.explore(Engine.initialPosition(), limit)
	end

	function sdk.SetCoach(coachIdOrIdx)
		if app and app.setCoach then return app.setCoach(coachIdOrIdx) end
		local c = Engine.Coaches.get(coachIdOrIdx)
		vault.setSetting("coachId", c.id)
		return c
	end

	function sdk.SetCoachName(customName)
		if app and app.setCoachName then return app.setCoachName(customName) end
		return false
	end

	function sdk.GetCoachChat()
		if app and app.getState then
			local st = app.getState()
			return st.coach
		end
		return nil
	end

	function sdk.AskCoach(questionText)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.askCoach then return app.askCoach(questionText) end
		return false, "no-ui"
	end

	function sdk.ChallengeCoach(coachIdOrIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.challengeCoach then return app.challengeCoach(coachIdOrIdx) end
		return false, "no-ui"
	end

	function sdk.GetCareerStats()
		if app and app.getCareerStats then return app.getCareerStats() end
		return vault.getCareerSummary()
	end

	function sdk.SetBot(botIdOrIdx)
		if app and app.setBot then return app.setBot(botIdOrIdx) end
		local b = Engine.Bots.get(botIdOrIdx)
		vault.setSetting("botId", b.id)
		vault.setSetting("preset", b.preset)
		return b
	end

	function sdk.SetBotName(customName)
		if app and app.setBotName then return app.setBotName(customName) end
		return false
	end

	function sdk.GetBotChat()
		if app and app.getState then
			local st = app.getState()
			return st.bot
		end
		return nil
	end

	function sdk.ToggleBotChat(flag)
		if app and app.toggleBotChat then return app.toggleBotChat(flag) end
		local nextMuted = (flag ~= nil) and (flag == true) or (not vault.getSetting("botChatMuted", false))
		vault.setSetting("botChatMuted", nextMuted)
		return not nextMuted
	end

	function sdk.SendChat(text, quickId)
		if app and app.sendChat then return app.sendChat(text, quickId) end
		if relay and relay.enabled then return relay.sendChat(text, { quickId = quickId }) end
		return false, "no-ui-or-relay"
	end

	function sdk.PollChat()
		if app and app.pollChatNow then return app.pollChatNow() end
		if relay and relay.enabled then return relay.pollChat() end
		return {}
	end

	function sdk.GetChatHistory()
		if app and app.getChatHistory then return app.getChatHistory() end
		return {}
	end

	function sdk.ShowWelcome()
		if app then app.showWelcome(); return true end
		return false
	end

	function sdk.SetTab(tabId)
		if app then return app.setTab(tabId) end
		return false
	end

	function sdk.StartLesson(idOrIdx, stepIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startLesson(idOrIdx, stepIdx) end
		return false, "no-ui"
	end

	function sdk.StartOpeningCourse(idOrIdx, mode, lineId)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startOpeningCourse(idOrIdx, mode, lineId) end
		return false, "no-ui"
	end

	function sdk.StartNextDueOpening()
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startNextDueOpening() end
		return false, "no-ui"
	end

	function sdk.StartPuzzle(idOrIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startPuzzle(idOrIdx) end
		return false, "no-ui"
	end

	function sdk.NextPuzzle()
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.nextPuzzle() end
		return false, "no-ui"
	end

	function sdk.StartPuzzleRush(durationSec)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startPuzzleRush(durationSec) end
		return false, "no-ui"
	end

	function sdk.StartCoordDrill(durationSec, seedSq)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startCoordDrill(durationSec, seedSq) end
		return false, "no-ui"
	end

	function sdk.StartEndgameDrill(idOrIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startEndgameDrill(idOrIdx) end
		return false, "no-ui"
	end

	function sdk.StartMistakeDrills()
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startMistakeDrills() end
		return false, "no-ui"
	end

	function sdk.StartOpeningPractice(uciLine, label, sideToPlay)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startOpeningPractice(uciLine, label, sideToPlay) end
		return false, "no-ui"
	end

	function sdk.ToggleBlindfold(flag)
		if app then return app.toggleBlindfold(flag) end
		return false
	end

	function sdk.EnterBoardEditor(fromCurrent)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.enterBoardEditor(fromCurrent) end
		return false, "no-ui"
	end

	function sdk.ExitBoardEditor(applyToGame)
		if app then return app.exitBoardEditor(applyToGame) end
		return false, "no-ui"
	end

	function sdk.EditorPlacePiece(sqOrName, pieceCode)
		if app then return app.editorPlacePiece(sqOrName, pieceCode) end
		return false
	end

	function sdk.StartStudy(idOrIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startStudy(idOrIdx) end
		return false, "no-ui"
	end

	function sdk.StepStudy(delta)
		if app then return app.stepStudy(delta) end
		return false
	end

	function sdk.SaveStudyChapter(title)
		if app then return app.saveStudyChapter(title) end
		return nil
	end

	function sdk.StartGauntletMatch(stageIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startGauntletMatch(stageIdx) end
		return false, "no-ui"
	end

	function sdk.GetGauntletStatus()
		if app then return app.getGauntletStatus() end
		local st = Engine.Gauntlet.normalize(vault.getSetting("gauntletProgress", nil))
		return Engine.Gauntlet.summary(st), st
	end

	function sdk.ToggleBlunderGuard(flag)
		if sdk.IsRelayLocked() then return false end
		if app then return app.toggleBlunderGuard(flag) end
		local cur = vault.getSetting("blunderGuard", false) == true
		local nxt = (flag ~= nil) and (flag == true) or (not cur)
		vault.setSetting("blunderGuard", nxt)
		return nxt
	end

	function sdk.GetPositionalReport(fenOrPos)
		if sdk.IsRelayLocked() then return nil, "fair-play-lock" end
		if app and not fenOrPos then return app.getPositionalReport() end
		local p = (type(fenOrPos) == "string") and assert(Engine.fromFEN(fenOrPos)) or (fenOrPos or Engine.initialPosition())
		return Engine.Explorer.positionalReport(p)
	end

	function sdk.PickAdaptivePuzzle(themeFilter)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.pickAdaptivePuzzle(themeFilter) end
		return false, "no-ui"
	end

	function sdk.GetThemeStats()
		if app then return app.getThemeStats() end
		return Engine.Trainer.summarizeThemeStats(vault.getSetting("puzzleThemeStats", {}))
	end

	function sdk.EndgameCoach(fenOrPos)
		if sdk.IsRelayLocked() then return nil, "fair-play-lock" end
		if app and not fenOrPos then return app.endgameCoach() end
		local p = (type(fenOrPos) == "string") and assert(Engine.fromFEN(fenOrPos)) or (fenOrPos or Engine.initialPosition())
		return Engine.Trainer.endgameCoachAdvice(Engine, p, nil)
	end

	function sdk.ExportAnnotatedPGN(moves, startFEN, reviewData, result)
		if app and not moves then return app.exportAnnotatedPGN() end
		return Engine.Trainer.exportAnnotatedPGN(Engine, moves or {}, startFEN, reviewData, result or "*")
	end

	function sdk.ToggleFullscreen(flag)
		if app and app.toggleFullscreen then return app.toggleFullscreen(flag) end
		return false
	end

	function sdk.Rematch(swapColors)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.rematch then return app.rematch(swapColors) end
		return false, "no-ui"
	end

	function sdk.CycleBot(delta)
		if app and app.cycleBot then return app.cycleBot(delta) end
		return nil
	end

	function sdk.CycleCoach(delta)
		if app and app.cycleCoach then return app.cycleCoach(delta) end
		return nil
	end

	function sdk.TellJoke()
		if app and app.tellJoke then return app.tellJoke() end
		return nil, nil
	end

	function sdk.StartBobbyFischerMode(seed)
		if app and app.startBobbyFischerMode then return app.startBobbyFischerMode(seed) end
		return false
	end

	function sdk.JoinOnlineQueue(opts)
		if app and app.joinOnlineQueue then return app.joinOnlineQueue(opts) end
		return false
	end

	function sdk.CancelOnlineQueue()
		if app and app.cancelOnlineQueue then return app.cancelOnlineQueue() end
		return false
	end

	function sdk.PollOnlineQueueOnce()
		if app and app.pollOnlineQueueOnce then return app.pollOnlineQueueOnce() end
		return nil
	end

	function sdk.Toggle()
		if app and app.window then
			return app.window.toggle()
		end
		return false
	end

	function sdk.Unload()
		if not sdk.alive then return end
		sdk.alive = false
		if app then
			app.unload()
			app = nil
		end
		if rawget(env, SLOT_KEY) == sdk then
			rawset(env, SLOT_KEY, nil)
		end
		if rawget(env, "ChessRBLX") == sdk then
			rawset(env, "ChessRBLX", nil)
		end
	end

	if app then
		local prevOnUnload = ctx.onUnload
		ctx.onUnload = function()
			sdk.alive = false
			if rawget(env, SLOT_KEY) == sdk then
				rawset(env, SLOT_KEY, nil)
			end
			if rawget(env, "ChessRBLX") == sdk then
				rawset(env, "ChessRBLX", nil)
			end
			if type(prevOnUnload) == "function" then
				pcall(prevOnUnload)
			end
		end
	end

	rawset(env, SLOT_KEY, sdk)
	if ctx.exportGlobal ~= false then
		rawset(env, "ChessRBLX", sdk)
	end

	return sdk
end

-- Auto-boot when executed directly (dist/chess.lua loadstring or top-level LocalScript).
-- When required as a Lua library module in headless tests, callers can invoke .boot(opts).
if __CHESS_MODULES ~= nil or (type(hostContext) == "table") or isRobloxClient() then
	return boot()
end

return {
	VERSION = VERSION,
	BUILD = buildId,
	boot = boot,
	Engine = Engine,
	Mods = Mods,
	Storage = Storage,
	Relay = Relay,
}
