--!optimize 2
-- src/ui/app.lua
-- Modern Tabbed Roblox ScreenGui Chess Workbench:
--   Tabs: Play | Learn | Openings | Train | Review  (+ "? Guide" Welcome modal)
--   - First-load "Welcome & Learn Chess" onboarding modal persisted in Vault
--   - Play: Eval bar, drag/click board, premoves, ELO pills, clocks, captured balance, review bar
--   - Learn: Interactive 20-stage course (target stars + rule/tactic challenges + trap coaching)
--   - Openings: Anti-rote 5-question Blueprints + Semantic Concept Drills + Branching + SRS
--   - Train: Tactical Puzzles, 3-Min Puzzle Rush (3 strikes), Endgame Drills, Coord & Blindfold
--   - Review: Live Multi-PV, Analyze Game, clickable Eval Graph, Mistake Drills, Vault & Themes
--   - Full Ctrl+K Command Palette & 2P Fair-Play Anti-Cheat Lock preserved
local Engine = require("src.core.engine")
local Win = require("ui-lib.window")
local BoardUI = require("src.ui.board")
local PaletteUI = require("src.ui.palette")
local Mods = require("mods.registry")
local Storage = require("src.storage.storage")
local Relay = require("src.net.relay")

local M = {}

local TIME_CONTROLS = {
	{ id = "untimed", label = "Untimed",             short = "Free",  base = 0,   inc = 0 },
	{ id = "1+0",     label = "1+0 Bullet",          short = "1+0",   base = 60,  inc = 0 },
	{ id = "3+2",     label = "3+2 Blitz",           short = "3+2",   base = 180, inc = 2 },
	{ id = "5+0",     label = "5+0 Blitz",           short = "5+0",   base = 300, inc = 0 },
	{ id = "5+3",     label = "5+3 Fischer Blitz",   short = "5+3",   base = 300, inc = 3 },
	{ id = "10+5",    label = "10+5 Fischer Rapid",  short = "10+5",  base = 600, inc = 5 },
	{ id = "10+0",    label = "10+0 Rapid",          short = "10m",   base = 600, inc = 0, hiddenPill = true },
	{ id = "15+10",   label = "15+10 Fischer Class", short = "15+10", base = 900, inc = 10, hiddenPill = true },
}

local SOUND_IDS = {
	move     = "rbxassetid://9118823101",
	capture  = "rbxassetid://9118826040",
	castle   = "rbxassetid://9118823101",
	check    = "rbxassetid://9118828562",
	gameover = "rbxassetid://9118830902",
}

local PIECE_LETTERS = {
	[Engine.P_PAWN] = "P", [Engine.P_KNIGHT] = "N", [Engine.P_BISHOP] = "B",
	[Engine.P_ROOK] = "R", [Engine.P_QUEEN] = "Q",
}

local MAT_VALUES = {
	[Engine.P_PAWN] = 1, [Engine.P_KNIGHT] = 3, [Engine.P_BISHOP] = 3,
	[Engine.P_ROOK] = 5, [Engine.P_QUEEN] = 9,
}

local PRESET_SHORTS = {
	beginner = "Pip ~800",
	casual = "Milo ~1320",
	intermediate = "Sora ~1880",
	strong = "Vex ~1920",
	expert = "Aegis ~2190",
}

local function spawnTask(fn)
	if type(task) == "table" and type(task.spawn) == "function" then
		return task.spawn(fn)
	end
	return fn()
end

local function waitFrame(sec)
	if type(task) == "table" and type(task.wait) == "function" then
		return task.wait(sec)
	end
end

local function copyToClipboard(str)
	local clip = rawget(_G, "setclipboard")
	if not clip and type(getgenv) == "function" then
		local ok, g = pcall(getgenv)
		if ok and type(g) == "table" then clip = g.setclipboard end
	end
	if type(clip) == "function" then
		local ok = pcall(clip, str)
		return ok
	end
	return false
end

local function formatClock(sec)
	local s = math.max(0, math.floor(sec + 0.5))
	local m = math.floor(s / 60)
	local r = s % 60
	return string.format("%02d:%02d", m, r)
end

local function sanitizeFilename(name, ext)
	local clean = tostring(name or "game"):gsub("[^%w%-%_%.]", "_")
	if clean == "" then clean = "game" end
	if clean:sub(-#ext) ~= ext then
		clean = clean .. ext
	end
	return "chess-rblx/saves/" .. clean
end

local function computeCaptured(pos)
	local counts = {
		[1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0,
		[-1] = 0, [-2] = 0, [-3] = 0, [-4] = 0, [-5] = 0,
	}
	local wMat, bMat = 0, 0
	for s = 0, 63 do
		local p = pos.board[s]
		if p ~= 0 then
			local t = Engine.typeOf(p)
			if t ~= Engine.P_KING then
				counts[p] = (counts[p] or 0) + 1
				local v = MAT_VALUES[t] or 0
				if p > 0 then wMat = wMat + v else bMat = bMat + v end
			end
		end
	end
	local startMax = { [1] = 8, [2] = 2, [3] = 2, [4] = 2, [5] = 1 }
	local wLost, bLost = {}, {}
	local order = { Engine.P_QUEEN, Engine.P_ROOK, Engine.P_BISHOP, Engine.P_KNIGHT, Engine.P_PAWN }
	for _, t in ipairs(order) do
		local mw = math.max(0, startMax[t] - (counts[t] or 0))
		for _ = 1, mw do wLost[#wLost + 1] = PIECE_LETTERS[t] end
		local mb = math.max(0, startMax[t] - (counts[-t] or 0))
		for _ = 1, mb do bLost[#bLost + 1] = PIECE_LETTERS[t] end
	end
	return table.concat(bLost, ""), table.concat(wLost, ""), wMat - bMat
end

function M.mount(context)
	context = context or {}
	if context.mods then
		Mods.applyMods(context.mods)
	end

	local vault = context.vault or Storage.createVault({
		folder = context.vaultFolder or "ChessRBLX",
		secret = context.vaultSecret or "",
	})
	pcall(vault.load)

	local relayCfg = context.relayConfig or {}
	local savedPid = relayCfg.playerId or vault.getSetting("relayPlayer", "")
	if savedPid == "" or savedPid == "player1" then
		savedPid = Relay.generatePlayerId()
		pcall(vault.setSetting, "relayPlayer", savedPid)
	end
	local relay = context.relay or Relay.create({
		baseUrl = relayCfg.baseUrl or vault.getSetting("relayUrl", ""),
		roomId = relayCfg.roomId or vault.getSetting("relayRoom", "default"),
		playerId = savedPid,
		transport = relayCfg.transport,
	})

	local currentTheme = Mods.getTheme(context.theme or vault.getSetting("theme", "slate_dark"))
	local currentWeights = Mods.getWeights(context.weights or vault.getSetting("weights", "balanced"))
	local currentPreset = context.preset or vault.getSetting("preset", Engine.DEFAULT_PRESET)
	local botPrefs = {
		customNames = vault.getSetting("customBotNames", {}),
		customCoachNames = vault.getSetting("customCoachNames", {}),
		muted = (context.botChatMuted ~= nil) and (context.botChatMuted == true) or (vault.getSetting("botChatMuted", false) == true),
		lastMessage = "",
		relayChatText = "",
		chatLog = {},
		quickBtns = {},
		lastCoachEval = nil,
		coachStreak = 0,
		lastBotLine = "",
		prevBotScore = nil,
		lastOpeningName = nil,
		vsCoach = (context.vsCoach ~= nil) and (context.vsCoach == true) or (vault.getSetting("vsCoach", false) == true),
		gameRecorded = false,
		profile = Engine.Profile.normalize(vault.getSetting("playerProfile", Engine.Profile.defaultData())),
		variant = Engine.Variants.createState("standard"),
		threatsOn = false,
		dailyPuzzle = nil,
		dailyKey = "",
		blunderGuard = vault.getSetting("blunderGuard", false) == true,
		gauntlet = Engine.Gauntlet.normalize(vault.getSetting("gauntletProgress", nil)),
		gauntletActive = false,
		studyChapters = vault.getSetting("studyChapters", {}),
		activeStudy = nil,
		editor = nil,
		pendingBlunder = nil,
		themeStats = vault.getSetting("puzzleThemeStats", {}),
		solvedPuzzles = vault.getSetting("solvedPuzzles", {}),
		retryPuzzles = vault.getSetting("retryPuzzles", {}),
		puzzleTheme = "All",
		lastSeldepth = 0,
		lastCoachAdvice = "",
		endgameTalked = false,
		comebackTalked = false,
		prevPlayerEval = nil,
		jokeBtn = nil,
		botBtn = nil,
		onlineQueue = nil,
		onlineMatch = nil,
		relayConnection = { status = "connecting", pollFailures = 0 },
	}
	if type(botPrefs.customNames) ~= "table" then botPrefs.customNames = {} end
	if type(botPrefs.customCoachNames) ~= "table" then botPrefs.customCoachNames = {} end
	if type(botPrefs.studyChapters) ~= "table" then botPrefs.studyChapters = {} end
	if type(botPrefs.themeStats) ~= "table" then botPrefs.themeStats = {} end
	if type(botPrefs.solvedPuzzles) ~= "table" then botPrefs.solvedPuzzles = {} end
	if type(botPrefs.retryPuzzles) ~= "table" then botPrefs.retryPuzzles = {} end
	do
		botPrefs.dailyPuzzle, botPrefs.dailyKey = Engine.Profile.pickDailyPuzzle(Engine.Puzzles.list())
		botPrefs.syncAchievements = function(ctx, notifyFn)
			local pNext, newly = Engine.Profile.evaluateAchievements(botPrefs.profile, ctx)
			botPrefs.profile = pNext
			vault.setSetting("playerProfile", botPrefs.profile)
			if newly and #newly > 0 and notifyFn then
				notifyFn("Achievement Unlocked: " .. newly[1].name .. " (" .. newly[1].desc .. ")")
			end
			return newly
		end
		local reqBot = context.bot or context.botId or (context.preset and nil) or vault.getSetting("botId", nil)
		botPrefs.bot = reqBot and Engine.Bots.get(reqBot) or Engine.Bots.forPreset(currentPreset)
		if (context.bot or context.botId) and not context.preset then
			currentPreset = botPrefs.bot.preset
		end
		if context.botName and type(context.botName) == "string" and context.botName ~= "" then
			botPrefs.customNames[botPrefs.bot.id] = context.botName
		end
		local reqCoach = context.coach or context.coachId or vault.getSetting("coachId", "sunny")
		botPrefs.coach = Engine.Coaches.get(reqCoach)
		if context.coachName and type(context.coachName) == "string" and context.coachName ~= "" then
			botPrefs.customCoachNames[botPrefs.coach.id] = context.coachName
		end
		if botPrefs.vsCoach then
			currentPreset = Engine.Coaches.MODEL_PRESET
		end
	end
	local humanSide = context.humanSide or Engine.WHITE
	local flipped = (context.flipped ~= nil) and context.flipped or vault.getSetting("flipped", (humanSide == Engine.BLACK))
	local soundMuted = (context.soundMuted ~= nil) and context.soundMuted or vault.getSetting("soundMuted", false)
	local useBook = (context.useBook ~= nil) and context.useBook or vault.getSetting("useBook", true)
	local gambitBook = (context.gambitBook ~= nil) and context.gambitBook or vault.getSetting("gambitBook", false)
	local premovesEnabled = (context.premoves ~= nil) and context.premoves or vault.getSetting("premovesEnabled", true)
	local puzzleRating = vault.getSetting("puzzleRating", 1200)
	local puzzleStreak = vault.getSetting("puzzleStreak", 0)
	local puzzleCursor = vault.getSetting("puzzleCursor", 0)
	local puzzleRushBest = vault.getSetting("puzzleRushBest", 0)
	local coordBest = vault.getSetting("coordBest", 0)
	local learnProgress = vault.getSetting("learnProgress", {})
	if type(learnProgress) ~= "table" then learnProgress = {} end
	local repertoireSRS = vault.getSetting("repertoireSRS", {})
	if type(repertoireSRS) ~= "table" then repertoireSRS = {} end
	local onboardingSeen = vault.getSetting("onboardingSeen", false) == true

	local timeControlId = context.timeControl or vault.getSetting("timeControl", "untimed")
	local twoPlayerMode = context.twoPlayer == true
	local analysisMode = context.analysisMode == true

	local function getTC(id)
		for _, tc in ipairs(TIME_CONTROLS) do
			if tc.id == id then return tc end
		end
		return TIME_CONTROLS[1]
	end

	local win, err = Win.createWindow({
		title = "Chess.rblx — Modern Chess Platform",
		width = context.width or 900,
		height = context.height or 600,
		minWidth = 580,
		minHeight = 420,
		theme = currentTheme,
	})
	if not win then
		return nil, err
	end

	local soundCache = {}
	local soundSvc = nil
	if type(game) == "userdata" or type(game) == "table" then
		pcall(function() soundSvc = game:GetService("SoundService") end)
	end
	local function playSound(kind)
		if soundMuted or not soundSvc or not SOUND_IDS[kind] then return end
		pcall(function()
			local snd = soundCache[kind]
			if not snd then
				snd = Instance.new("Sound")
				snd.Name = "ChessSFX_" .. kind
				snd.SoundId = SOUND_IDS[kind]
				snd.Volume = 0.45
				snd.Parent = soundSvc
				soundCache[kind] = snd
			end
			if type(soundSvc.PlayLocalSound) == "function" then
				soundSvc:PlayLocalSound(snd)
			else
				snd:Play()
			end
		end)
	end

	-- Theme tracking lists so setTheme updates every visual element smoothly.
	local themedPanels = {}
	local themedSurfaces = {}
	local themedTexts = {}
	local themedMuted = {}
	local themedAccents = {}

	local function regPanel(f, st) themedPanels[#themedPanels + 1] = { f = f, st = st } end
	local function regSurface(f, st) themedSurfaces[#themedSurfaces + 1] = { f = f, st = st } end
	local function regText(lbl) themedTexts[#themedTexts + 1] = lbl end
	local function regMuted(lbl) themedMuted[#themedMuted + 1] = lbl end
	local function regAccent(lbl) themedAccents[#themedAccents + 1] = lbl end

	local function makeRoundButton(parentFrame, label, size, pos, onClick, isSurface, transient)
		local b = Instance.new("TextButton")
		b.Size = size
		if pos then b.Position = pos end
		b.BackgroundColor3 = Win.color3(isSurface ~= false and currentTheme.surfaceBg or currentTheme.panelBg)
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 11
		b.TextColor3 = Win.color3(currentTheme.text)
		b.Text = label
		b.Parent = parentFrame
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 6)
		bc.Parent = b
		local bs = Instance.new("UIStroke")
		bs.Color = Win.color3(currentTheme.border)
		bs.Thickness = 1
		bs.Parent = b
		if onClick then
			b.MouseButton1Click:Connect(onClick)
		end
		if not transient then
			regSurface(b, bs)
			regText(b)
		end
		return b, bs
	end

	-- =========================================================================
	-- TOP NAVIGATION BAR (Play | Learn | Openings | Train | Review | ? Guide)
	-- =========================================================================
	local TABS = {
		{ id = "play",     label = "Play" },
		{ id = "learn",    label = "Learn" },
		{ id = "openings", label = "Openings" },
		{ id = "train",    label = "Train" },
		{ id = "review",   label = "Review" },
	}
	local activeTab = "play"
	local tabButtons = { _layout = {} }
	local gns, tabStrip
	do
		local topNav = Instance.new("Frame")
		topNav.Name = "TopNav"
		topNav.Size = UDim2.new(1, -24, 0, 34)
		topNav.Position = UDim2.fromOffset(12, 6)
		topNav.BackgroundColor3 = Win.color3(currentTheme.panelBg)
		topNav.BorderSizePixel = 0
		topNav.Parent = win.body
		local tnc = Instance.new("UICorner")
		tnc.CornerRadius = UDim.new(0, 8)
		tnc.Parent = topNav
		local tns = Instance.new("UIStroke")
		tns.Color = Win.color3(currentTheme.border)
		tns.Thickness = 1
		tns.Parent = topNav
		regPanel(topNav, tns)

		tabStrip = Instance.new("Frame")
		tabStrip.Name = "TabStrip"
		tabStrip.Size = UDim2.new(1, -96, 1, -6)
		tabStrip.Position = UDim2.fromOffset(4, 3)
		tabStrip.BackgroundTransparency = 1
		tabStrip.Parent = topNav

		local tabGrid = Instance.new("UIGridLayout")
		tabGrid.CellSize = UDim2.new(0.192, 0, 1, 0)
		tabGrid.CellPadding = UDim2.new(0.01, 0, 0, 0)
		tabGrid.Parent = tabStrip

		local guideBtn = Instance.new("TextButton")
		guideBtn.Name = "WelcomeGuideButton"
		guideBtn.Size = UDim2.fromOffset(82, 26)
		guideBtn.Position = UDim2.new(1, -86, 0.5, -13)
		guideBtn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		guideBtn.BorderSizePixel = 0
		guideBtn.Font = Enum.Font.GothamBold
		guideBtn.TextSize = 11
		guideBtn.TextColor3 = Win.color3(currentTheme.accent)
		guideBtn.Text = "? Guide"
		guideBtn.Parent = topNav
		local gnc = Instance.new("UICorner")
		gnc.CornerRadius = UDim.new(0, 6)
		gnc.Parent = guideBtn
		gns = Instance.new("UIStroke")
		gns.Color = Win.color3(currentTheme.accent)
		gns.Thickness = 1
		gns.Parent = guideBtn
		regSurface(guideBtn, nil)
		regAccent(guideBtn)
		tabButtons._guideBtn = guideBtn
		tabButtons._layout.topNav = topNav
		tabButtons._layout.guideBtn = guideBtn
	end
	local guideNavBtn = tabButtons._guideBtn

	-- =========================================================================
	-- MAIN SPLIT WORKBENCH: BoardPane (Left) + Sidebar (Right)
	-- =========================================================================
	local evalWhiteFill, boardHolder
	local statusTitle, metaLabel, openingLabel, clockCapLabel, toastLabel
	local reviewSummaryBox, reviewSummaryLabel, evalGraphFrame
	local evalGraphBars = {}
	local tabPanels = {}
	local playPanel, learnPanel, openingsPanel, trainPanel, reviewPanel
	do
		local leftPane = Instance.new("Frame")
		leftPane.Name = "BoardPane"
		leftPane.Size = UDim2.new(0.57, -14, 1, -54)
		leftPane.Position = UDim2.fromOffset(12, 46)
		leftPane.BackgroundTransparency = 1
		leftPane.Parent = win.body

		local evalBarBg = Instance.new("Frame")
		evalBarBg.Name = "EvalBar"
		evalBarBg.Size = UDim2.new(0, 14, 1, -4)
		evalBarBg.Position = UDim2.fromOffset(0, 2)
		evalBarBg.BackgroundColor3 = Color3.fromRGB(32, 36, 44)
		evalBarBg.BorderSizePixel = 0
		evalBarBg.ClipsDescendants = true
		evalBarBg.Parent = leftPane
		local evalCorner = Instance.new("UICorner")
		evalCorner.CornerRadius = UDim.new(0, 4)
		evalCorner.Parent = evalBarBg
		local evalStroke = Instance.new("UIStroke")
		evalStroke.Color = Win.color3(currentTheme.border)
		evalStroke.Thickness = 1
		evalStroke.Parent = evalBarBg
		regPanel(nil, evalStroke)

		evalWhiteFill = Instance.new("Frame")
		evalWhiteFill.Name = "WhiteFill"
		evalWhiteFill.Size = UDim2.fromScale(1, 0.5)
		evalWhiteFill.Position = UDim2.fromScale(0, 0.5)
		evalWhiteFill.BackgroundColor3 = Color3.fromRGB(238, 242, 248)
		evalWhiteFill.BorderSizePixel = 0
		evalWhiteFill.Parent = evalBarBg

		boardHolder = Instance.new("Frame")
		boardHolder.Name = "BoardHolder"
		boardHolder.Size = UDim2.new(1, -20, 1, 0)
		boardHolder.Position = UDim2.fromOffset(20, 0)
		boardHolder.BackgroundTransparency = 1
		boardHolder.Parent = leftPane

		local rightPane = Instance.new("Frame")
		rightPane.Name = "Sidebar"
		rightPane.Size = UDim2.new(0.43, -14, 1, -54)
		rightPane.Position = UDim2.new(0.57, 4, 0, 46)
		rightPane.BackgroundColor3 = Win.color3(currentTheme.panelBg)
		rightPane.BorderSizePixel = 0
		rightPane.Parent = win.body
		tabButtons._layout.leftPane = leftPane
		tabButtons._layout.evalBarBg = evalBarBg
		tabButtons._layout.rightPane = rightPane
		local sideCorner = Instance.new("UICorner")
		sideCorner.CornerRadius = UDim.new(0, 8)
		sideCorner.Parent = rightPane
		local sideStroke = Instance.new("UIStroke")
		sideStroke.Color = Win.color3(currentTheme.border)
		sideStroke.Thickness = 1
		sideStroke.Parent = rightPane
		regPanel(rightPane, sideStroke)

		local sidePad = Instance.new("UIPadding")
		sidePad.PaddingTop = UDim.new(0, 8)
		sidePad.PaddingBottom = UDim.new(0, 8)
		sidePad.PaddingLeft = UDim.new(0, 10)
		sidePad.PaddingRight = UDim.new(0, 10)
		sidePad.Parent = rightPane

		statusTitle = Instance.new("TextLabel")
		statusTitle.Size = UDim2.new(1, 0, 0, 20)
		statusTitle.BackgroundTransparency = 1
		statusTitle.Font = Enum.Font.GothamBold
		statusTitle.TextSize = 14
		statusTitle.TextXAlignment = Enum.TextXAlignment.Left
		statusTitle.TextColor3 = Win.color3(currentTheme.text)
		statusTitle.Text = "White to move"
		statusTitle.Parent = rightPane
		regText(statusTitle)

		metaLabel = Instance.new("TextLabel")
		metaLabel.Size = UDim2.new(1, 0, 0, 26)
		metaLabel.Position = UDim2.fromOffset(0, 20)
		metaLabel.BackgroundTransparency = 1
		metaLabel.Font = Enum.Font.Gotham
		metaLabel.TextSize = 11
		metaLabel.TextWrapped = true
		metaLabel.TextXAlignment = Enum.TextXAlignment.Left
		metaLabel.TextYAlignment = Enum.TextYAlignment.Top
		metaLabel.TextColor3 = Win.color3(currentTheme.mutedText)
		metaLabel.Parent = rightPane
		regMuted(metaLabel)

		openingLabel = Instance.new("TextLabel")
		openingLabel.Name = "OpeningBanner"
		openingLabel.Size = UDim2.new(1, 0, 0, 17)
		openingLabel.Position = UDim2.fromOffset(0, 46)
		openingLabel.BackgroundTransparency = 1
		openingLabel.Font = Enum.Font.GothamBold
		openingLabel.TextSize = 11
		openingLabel.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
		openingLabel.TextXAlignment = Enum.TextXAlignment.Left
		openingLabel.TextColor3 = Win.color3(currentTheme.accent)
		openingLabel.Text = "Opening: Starting Position"
		openingLabel.Parent = rightPane
		regAccent(openingLabel)

		clockCapLabel = Instance.new("TextLabel")
		clockCapLabel.Name = "ClockAndMaterial"
		clockCapLabel.Size = UDim2.new(1, 0, 0, 26)
		clockCapLabel.Position = UDim2.fromOffset(0, 64)
		clockCapLabel.BackgroundTransparency = 1
		clockCapLabel.Font = Enum.Font.Code
		clockCapLabel.TextSize = 10
		clockCapLabel.TextWrapped = true
		clockCapLabel.TextXAlignment = Enum.TextXAlignment.Left
		clockCapLabel.TextYAlignment = Enum.TextYAlignment.Top
		clockCapLabel.TextColor3 = Win.color3(currentTheme.text)
		clockCapLabel.Text = "Untimed | Material: Even"
		clockCapLabel.Parent = rightPane
		regText(clockCapLabel)

		toastLabel = Instance.new("TextLabel")
		toastLabel.Size = UDim2.new(1, 0, 0, 22)
		toastLabel.Position = UDim2.fromOffset(0, 91)
		toastLabel.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		toastLabel.BorderSizePixel = 0
		toastLabel.Font = Enum.Font.GothamMedium
		toastLabel.TextSize = 10
		toastLabel.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
		toastLabel.TextColor3 = Win.color3(currentTheme.accent)
		toastLabel.Text = "Ready — Pick a tab above or Ctrl+K"
		toastLabel.Parent = rightPane
		local tc = Instance.new("UICorner")
		tc.CornerRadius = UDim.new(0, 5)
		tc.Parent = toastLabel
		regSurface(toastLabel, nil)
		regAccent(toastLabel)

		reviewSummaryBox = Instance.new("Frame")
		reviewSummaryBox.Name = "ReviewSummary"
		reviewSummaryBox.Size = UDim2.new(1, 0, 0, 62)
		reviewSummaryBox.Position = UDim2.fromOffset(0, 117)
		reviewSummaryBox.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		reviewSummaryBox.BorderSizePixel = 0
		reviewSummaryBox.Visible = false
		reviewSummaryBox.Parent = rightPane
		local rsc = Instance.new("UICorner")
		rsc.CornerRadius = UDim.new(0, 6)
		rsc.Parent = reviewSummaryBox
		local rss = Instance.new("UIStroke")
		rss.Color = Win.color3(currentTheme.border)
		rss.Thickness = 1
		rss.Parent = reviewSummaryBox
		regSurface(reviewSummaryBox, rss)

		reviewSummaryLabel = Instance.new("TextLabel")
		reviewSummaryLabel.Size = UDim2.new(1, -10, 0, 34)
		reviewSummaryLabel.Position = UDim2.fromOffset(5, 2)
		reviewSummaryLabel.BackgroundTransparency = 1
		reviewSummaryLabel.Font = Enum.Font.Code
		reviewSummaryLabel.TextSize = 10
		reviewSummaryLabel.TextWrapped = true
		reviewSummaryLabel.TextXAlignment = Enum.TextXAlignment.Left
		reviewSummaryLabel.TextYAlignment = Enum.TextYAlignment.Top
		reviewSummaryLabel.TextColor3 = Win.color3(currentTheme.text)
		reviewSummaryLabel.Text = ""
		reviewSummaryLabel.Parent = reviewSummaryBox
		regText(reviewSummaryLabel)

		evalGraphFrame = Instance.new("Frame")
		evalGraphFrame.Name = "EvalGraph"
		evalGraphFrame.Size = UDim2.new(1, -10, 0, 20)
		evalGraphFrame.Position = UDim2.fromOffset(5, 38)
		evalGraphFrame.BackgroundColor3 = Color3.fromRGB(22, 26, 34)
		evalGraphFrame.BorderSizePixel = 0
		evalGraphFrame.ClipsDescendants = true
		evalGraphFrame.Parent = reviewSummaryBox
		local egc = Instance.new("UICorner")
		egc.CornerRadius = UDim.new(0, 4)
		egc.Parent = evalGraphFrame

		local function makeTabPanel(id)
			local p = Instance.new("Frame")
			p.Name = "Panel_" .. id
			p.Position = UDim2.fromOffset(0, 117)
			p.Size = UDim2.new(1, 0, 1, -117)
			p.BackgroundTransparency = 1
			p.Visible = (id == activeTab)
			p.Parent = rightPane
			tabPanels[id] = p
			return p
		end

		playPanel = makeTabPanel("play")
		learnPanel = makeTabPanel("learn")
		openingsPanel = makeTabPanel("openings")
		trainPanel = makeTabPanel("train")
		reviewPanel = makeTabPanel("review")
	end

	-- =========================================================================
	-- CORE WORKBENCH STATE
	-- =========================================================================
	local pos = Engine.initialPosition()
	local startFEN = nil
	local historyMoves = {}
	local historyStates = {}
	local sanLog = {}
	local sanAnnotations = {}
	local repCounts = { [Engine.positionKey(pos)] = 1 }
	local lastTelemetry = { score = 0, depth = 0, nodes = 0 }
	local analysisLineText = ""
	local searchToken = 0
	local analysisToken = 0
	local relayToken = 0
	local queueToken = 0
	local clockToken = 0
	local botThinking = false
	local reviewIdx = nil
	local reviewData = nil
	local puzzleState = nil
	local rushState = nil
	local coordState = nil
	local mistakeDrill = nil
	local endgameDrill = nil
	local lessonState = nil
	local repState = nil
	local clockExpiredResult = nil
	local manualGameResult = nil
	local tcObj = getTC(timeControlId)
	local whiteClock = tcObj.base
	local blackClock = tcObj.base
	local boardView
	local analyzeBtn
	local hintBtn
	local undoBtn
	local rematchBtn
	local newGameBtn
	local welcomeVisible = false

	local app = {
		window = win,
		vault = vault,
		relay = relay,
		alive = true,
	}

	local function notify(msg)
		toastLabel.Text = msg
	end

	local function isGameEnded()
		local status, ended = Engine.gameStatus(pos, repCounts)
		local finalRes = ended or clockExpiredResult or manualGameResult
		return (finalRes ~= nil), status, finalRes
	end

	local function isRelayFairPlayLocked()
		if botPrefs and botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			return true
		end
		if not twoPlayerMode or not (relay.enabled and not botPrefs.localGame) then
			return false
		end
		local over = isGameEnded()
		return not over
	end

	app.isRelayLocked = isRelayFairPlayLocked

	local function formatReviewSummaryText(data)
		if not data then return "" end
		local wc = data.white.counts
		local bc = data.black.counts
		local function sum(k) return (wc[k] or 0) + (bc[k] or 0) end
		return string.format(
			"W %.1f%% (~%d) | B %.1f%% (~%d)\n!! %d  ! %d  * %d  ?! %d  ? %d  ?? %d",
			data.white.accuracy or 100,
			data.white.perfElo or 1500,
			data.black.accuracy or 100,
			data.black.perfElo or 1500,
			sum("brilliant"),
			sum("great"),
			sum("best"),
			sum("inaccuracy"),
			sum("mistake"),
			sum("blunder")
		)
	end

	local syncBoard
	local refreshPlayPills
	local refreshLearnUI
	local refreshOpeningsUI
	local refreshTrainUI
	local refreshReviewTabUI

	local function renderEvalGraph()
		for i = 1, #evalGraphBars do
			evalGraphBars[i].btn.Visible = false
		end
		if not reviewData or not reviewData.moves or #reviewData.moves == 0 then
			return
		end
		local n = #reviewData.moves
		local activePly = (reviewIdx ~= nil) and reviewIdx or n
		for i = 1, n do
			local entry = evalGraphBars[i]
			if not entry then
				local b = Instance.new("TextButton")
				b.Name = "EvalBar_" .. tostring(i)
				b.BorderSizePixel = 0
				b.Text = ""
				b.AutoButtonColor = false
				b.Parent = evalGraphFrame
				local barIdx = i
				b.MouseButton1Click:Connect(function()
					if #historyMoves == 0 then return end
					reviewIdx = (barIdx >= #historyMoves) and nil or barIdx
					if syncBoard then syncBoard() end
				end)
				entry = { btn = b }
				evalGraphBars[i] = entry
			end
			local bar = entry.btn
			local mv = reviewData.moves[i]
			local cp = mv.afterWhiteCp or 0
			local ratio
			if math.abs(cp) >= 900000 then
				ratio = (cp > 0) and 0.94 or 0.06
			else
				ratio = 0.5 + 0.44 * (cp / (math.abs(cp) + 450))
			end
			bar.Size = UDim2.fromScale(1 / n, ratio)
			bar.Position = UDim2.fromScale((i - 1) / n, 1 - ratio)
			if i == activePly then
				bar.BackgroundColor3 = Win.color3(currentTheme.accent)
			elseif mv.classId == "blunder" then
				bar.BackgroundColor3 = Color3.fromRGB(202, 52, 49)
			elseif mv.classId == "mistake" then
				bar.BackgroundColor3 = Color3.fromRGB(229, 143, 42)
			elseif mv.classId == "brilliant" then
				bar.BackgroundColor3 = Color3.fromRGB(27, 172, 166)
			else
				bar.BackgroundColor3 = (cp >= 0) and Color3.fromRGB(232, 236, 244) or Color3.fromRGB(115, 124, 140)
			end
			bar.Visible = true
		end
	end

	local function refreshReviewPanel()
		local isFull = win.isFullscreen and win.isFullscreen() or false
		local baseTop = isFull and 140 or 117
		local summaryTop = isFull and 216 or 183
		local showSummary = (reviewData ~= nil) and (activeTab == "play" or activeTab == "review")
		if showSummary then
			reviewSummaryBox.Visible = true
			reviewSummaryBox.Position = UDim2.fromOffset(0, baseTop)
			reviewSummaryBox.Size = UDim2.new(1, 0, 0, isFull and 70 or 62)
			reviewSummaryLabel.Text = formatReviewSummaryText(reviewData)
			playPanel.Position = UDim2.fromOffset(0, summaryTop)
			playPanel.Size = UDim2.new(1, 0, 1, -summaryTop)
			reviewPanel.Position = UDim2.fromOffset(0, summaryTop)
			reviewPanel.Size = UDim2.new(1, 0, 1, -summaryTop)
			renderEvalGraph()
		else
			reviewSummaryBox.Visible = false
			reviewSummaryLabel.Text = ""
			playPanel.Position = UDim2.fromOffset(0, baseTop)
			playPanel.Size = UDim2.new(1, 0, 1, -baseTop)
			reviewPanel.Position = UDim2.fromOffset(0, baseTop)
			reviewPanel.Size = UDim2.new(1, 0, 1, -baseTop)
			for i = 1, #evalGraphBars do
				evalGraphBars[i].btn.Visible = false
			end
		end
		for _, id in ipairs({ "learn", "openings", "train" }) do
			local p = tabPanels[id]
			if p then
				p.Position = UDim2.fromOffset(0, baseTop)
				p.Size = UDim2.new(1, 0, 1, -baseTop)
			end
		end
	end

	local function refreshTabStyles()
		local locked = isRelayFairPlayLocked()
		if locked and activeTab ~= "play" then
			activeTab = "play"
		end
		for _, t in ipairs(TABS) do
			local tb = tabButtons[t.id]
			if tb then
				if t.id ~= "play" then
					tb.btn.Visible = not locked
				end
				local on = (t.id == activeTab)
				tb.btn.BackgroundColor3 = Win.color3(on and currentTheme.accent or currentTheme.surfaceBg)
				tb.btn.Font = on and Enum.Font.GothamBold or Enum.Font.GothamMedium
				tb.btn.TextColor3 = Win.color3(currentTheme.text)
				tb.stroke.Color = Win.color3(on and currentTheme.accent or currentTheme.border)
			end
			if tabPanels[t.id] then
				tabPanels[t.id].Visible = (t.id == activeTab)
			end
		end
		refreshReviewPanel()
	end

	function app.setTab(tabId)
		local valid = false
		for _, t in ipairs(TABS) do
			if t.id == tabId then valid = true break end
		end
		if not valid then return false end
		if tabId ~= "play" and isRelayFairPlayLocked() then
			notify("Fair Play: Practice & Analysis tabs unlock after the match finishes")
			return false
		end
		activeTab = tabId
		refreshTabStyles()
		if tabId == "play" and refreshPlayPills then refreshPlayPills()
		elseif tabId == "learn" and refreshLearnUI then refreshLearnUI()
		elseif tabId == "openings" and refreshOpeningsUI then refreshOpeningsUI()
		elseif tabId == "train" and refreshTrainUI then refreshTrainUI()
		elseif tabId == "review" and refreshReviewTabUI then refreshReviewTabUI() end
		return true
	end

	for idx, t in ipairs(TABS) do
		local tb = Instance.new("TextButton")
		tb.Name = "Tab_" .. t.id
		tb.BackgroundColor3 = Win.color3(t.id == activeTab and currentTheme.accent or currentTheme.surfaceBg)
		tb.BorderSizePixel = 0
		tb.Font = Enum.Font.GothamBold
		tb.TextSize = 11
		tb.TextColor3 = Win.color3(currentTheme.text)
		tb.Text = t.label
		tb.LayoutOrder = idx
		tb.Parent = tabStrip
		local tc2 = Instance.new("UICorner")
		tc2.CornerRadius = UDim.new(0, 6)
		tc2.Parent = tb
		local ts2 = Instance.new("UIStroke")
		ts2.Color = Win.color3(t.id == activeTab and currentTheme.accent or currentTheme.border)
		ts2.Thickness = 1
		ts2.Parent = tb
		tb.MouseButton1Click:Connect(function() app.setTab(t.id) end)
		tabButtons[t.id] = { btn = tb, stroke = ts2 }
	end

	-- =========================================================================
	-- =========================================================================
	-- PLAY TAB UI (Side/Mode pills, Bot ELO pills, Clock pills, Moves, Actions)
	-- =========================================================================
	local moveText, reviewBar, btnGrid
	local makeStyledButton
	do
		local playModeRow = Instance.new("Frame")
		playModeRow.Size = UDim2.new(1, 0, 0, 24)
		playModeRow.BackgroundTransparency = 1
		playModeRow.Parent = playPanel
		local playModeGrid = Instance.new("UIGridLayout")
		playModeGrid.CellSize = UDim2.new(0.19, 0, 1, 0)
		playModeGrid.CellPadding = UDim2.new(0.0125, 0, 0, 0)
		playModeGrid.Parent = playModeRow

		local playWhiteBtn, playWhiteStroke = makeRoundButton(playModeRow, "White", UDim2.fromScale(1, 1), nil, function()
			if botPrefs.onlineQueue and botPrefs.onlineQueue.active then app.cancelOnlineQueue(true) end
			local wasLocal = botPrefs.localGame
			if twoPlayerMode and not app.setTwoPlayerMode(false) then return end
			if humanSide ~= Engine.WHITE then app.swapSide() else notify("Playing as White") end
			if wasLocal then app.newGame() end
			refreshPlayPills()
		end)
		playWhiteBtn.Name = "ModeWhiteBtn"
		local playBlackBtn, playBlackStroke = makeRoundButton(playModeRow, "Black", UDim2.fromScale(1, 1), nil, function()
			if botPrefs.onlineQueue and botPrefs.onlineQueue.active then app.cancelOnlineQueue(true) end
			local wasLocal = botPrefs.localGame
			if twoPlayerMode and not app.setTwoPlayerMode(false) then return end
			if humanSide ~= Engine.BLACK then app.swapSide() else notify("Playing as Black") end
			if wasLocal then app.newGame() end
			refreshPlayPills()
		end)
		playBlackBtn.Name = "ModeBlackBtn"
		local playFischerBtn, playFischerStroke = makeRoundButton(playModeRow, "Fischer 960", UDim2.fromScale(1, 1), nil, function()
			app.toggleBobbyFischerMode()
			refreshPlayPills()
		end)
		playFischerBtn.Name = "ModeFischerBtn"
		local playLocalBtn, playLocalStroke = makeRoundButton(playModeRow, "Local 2P", UDim2.fromScale(1, 1), nil, function()
			app.startLocalGame()
		end)
		playLocalBtn.Name = "ModeLocalBtn"
		local playOnlineBtn, playOnlineStroke = makeRoundButton(playModeRow, "Online", UDim2.fromScale(1, 1), nil, function()
			if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
				app.cancelOnlineQueue()
			elseif twoPlayerMode and not botPrefs.localGame then
				if isRelayFairPlayLocked() then
					notify("Resign or finish your active live game before leaving Relay")
				else
					app.setTwoPlayerMode(false)
				end
			else
				app.joinOnlineQueue()
			end
			refreshPlayPills()
		end)
		playOnlineBtn.Name = "ModeOnlineBtn"

		local eloRow = Instance.new("Frame")
		eloRow.Size = UDim2.new(1, 0, 0, 22)
		eloRow.Position = UDim2.fromOffset(0, 28)
		eloRow.BackgroundTransparency = 1
		eloRow.Parent = playPanel
		local eloGrid = Instance.new("UIGridLayout")
		eloGrid.CellSize = UDim2.new(0.188, 0, 1, 0)
		eloGrid.CellPadding = UDim2.new(0.015, 0, 0, 0)
		eloGrid.Parent = eloRow

		local eloPills = {}
		for _, pr in ipairs(Engine.PRESETS) do
			local b, st = makeRoundButton(eloRow, PRESET_SHORTS[pr.id] or pr.id, UDim2.fromScale(1, 1), nil, function()
				app.setPreset(pr.id)
				refreshPlayPills()
			end)
			b.TextSize = 10
			eloPills[pr.id] = { btn = b, stroke = st }
		end

		local tcRow = Instance.new("Frame")
		tcRow.Size = UDim2.new(1, 0, 0, 22)
		tcRow.Position = UDim2.fromOffset(0, 54)
		tcRow.BackgroundTransparency = 1
		tcRow.Parent = playPanel
		local tcGrid = Instance.new("UIGridLayout")
		tcGrid.CellSize = UDim2.new(0.155, 0, 1, 0)
		tcGrid.CellPadding = UDim2.new(0.014, 0, 0, 0)
		tcGrid.Parent = tcRow

		local tcPills = {}
		for _, tcItem in ipairs(TIME_CONTROLS) do
			if not tcItem.hiddenPill then
				local b, st = makeRoundButton(tcRow, tcItem.short, UDim2.fromScale(1, 1), nil, function()
					app.setTimeControl(tcItem.id)
					refreshPlayPills()
				end)
				b.TextSize = 10
				tcPills[tcItem.id] = { btn = b, stroke = st }
			end
		end

		local botCard = Instance.new("Frame")
		botCard.Name = "BotChatCard"
		botCard.Size = UDim2.new(1, 0, 0, 42)
		botCard.Position = UDim2.fromOffset(0, 80)
		botCard.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		botCard.BorderSizePixel = 0
		botCard.Parent = playPanel
		local bcc = Instance.new("UICorner")
		bcc.CornerRadius = UDim.new(0, 6)
		bcc.Parent = botCard
		local bcs = Instance.new("UIStroke")
		bcs.Color = Win.color3(currentTheme.border)
		bcs.Thickness = 1
		bcs.Parent = botCard
		regSurface(botCard, bcs)

		local botAvatar = Instance.new("TextLabel")
		botAvatar.Name = "BotAvatar"
		botAvatar.Size = UDim2.fromOffset(28, 28)
		botAvatar.Position = UDim2.fromOffset(6, 7)
		botAvatar.BackgroundColor3 = Win.color3(botPrefs.coach.color)
		botAvatar.BorderSizePixel = 0
		botAvatar.Font = Enum.Font.GothamBlack
		botAvatar.TextSize = 13
		botAvatar.TextColor3 = Color3.fromRGB(255, 255, 255)
		botAvatar.Text = botPrefs.coach.badge
		botAvatar.Parent = botCard
		local bac = Instance.new("UICorner")
		bac.CornerRadius = UDim.new(1, 0)
		bac.Parent = botAvatar

		local botNameLbl = Instance.new("TextLabel")
		botNameLbl.Name = "BotNameLabel"
		botNameLbl.Size = UDim2.new(1, -180, 0, 14)
		botNameLbl.Position = UDim2.fromOffset(40, 3)
		botNameLbl.BackgroundTransparency = 1
		botNameLbl.Font = Enum.Font.GothamBold
		botNameLbl.TextSize = 10
		botNameLbl.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
		botNameLbl.TextXAlignment = Enum.TextXAlignment.Left
		botNameLbl.TextColor3 = Win.color3(currentTheme.accent)
		botNameLbl.Text = string.format("Coach %s (2100+ AI) · %s", Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]), botPrefs.coach.title)
		botNameLbl.Parent = botCard
		regAccent(botNameLbl)

		local switchCoachBtn = makeRoundButton(botCard, "Coach", UDim2.fromOffset(38, 15), UDim2.new(1, -134, 0, 2), function()
			local allC = Engine.Coaches.list()
			local nextIdx = 1
			for idx, c in ipairs(allC) do
				if c.id == botPrefs.coach.id then
					nextIdx = (idx % #allC) + 1
					break
				end
			end
			app.setCoach(allC[nextIdx].id)
		end)
		switchCoachBtn.Name = "SwitchCoachBtn"
		switchCoachBtn.TextSize = 9

		local renameBtn = makeRoundButton(botCard, "Rename", UDim2.fromOffset(46, 15), UDim2.new(1, -93, 0, 2), function()
			if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
				app.cancelOnlineQueue()
				return
			end
			if not app.palette then return end
			if twoPlayerMode then
				app.palette.openPrompt("Set Relay Room ID (talk & play with friend):", function(rm)
					vault.setSetting("relayRoom", rm)
					relay.configure({ roomId = rm })
					if (relay.enabled and not botPrefs.localGame) then startRelayPoller() end
					refreshBotCard()
					notify("Relay Room: " .. relay.roomId)
				end, {
					initial = relay.roomId,
					placeholder = "room-42",
				})
			else
				app.palette.openPrompt("Give Coach " .. botPrefs.coach.name .. " a custom name:", function(val)
					app.setCoachName(val)
				end, {
					initial = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]),
					placeholder = botPrefs.coach.name,
				})
			end
		end)
		renameBtn.TextSize = 9

		local muteBotBtn = makeRoundButton(botCard, botPrefs.muted and "Muted" or "Chat ON", UDim2.fromOffset(42, 15), UDim2.new(1, -44, 0, 2), function()
			app.toggleBotChat()
		end)
		muteBotBtn.TextSize = 9

		local botMsgLbl = Instance.new("TextLabel")
		botMsgLbl.Name = "BotMessage"
		botMsgLbl.Size = UDim2.new(1, -46, 0, 23)
		botMsgLbl.Position = UDim2.fromOffset(40, 17)
		botMsgLbl.BackgroundTransparency = 1
		botMsgLbl.Font = Enum.Font.Gotham
		botMsgLbl.TextSize = 10
		botMsgLbl.TextWrapped = true
		botMsgLbl.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
		botMsgLbl.TextXAlignment = Enum.TextXAlignment.Left
		botMsgLbl.TextYAlignment = Enum.TextYAlignment.Top
		botMsgLbl.TextColor3 = Win.color3(currentTheme.text)
		botMsgLbl.Text = ""
		botMsgLbl.Parent = botCard
		regText(botMsgLbl)

		botPrefs.card = botCard
		botPrefs.avatar = botAvatar
		botPrefs.nameLbl = botNameLbl
		botPrefs.msgLbl = botMsgLbl
		botPrefs.muteBtn = muteBotBtn
		botPrefs.renameBtn = renameBtn
		botPrefs.switchBtn = switchCoachBtn

		local quickChatRow = Instance.new("Frame")
		quickChatRow.Name = "QuickChatRow"
		quickChatRow.Size = UDim2.new(1, 0, 0, 22)
		quickChatRow.Position = UDim2.fromOffset(0, 126)
		quickChatRow.BackgroundTransparency = 1
		quickChatRow.Parent = playPanel
		local qcGrid = Instance.new("UIGridLayout")
		qcGrid.CellSize = UDim2.new(0.155, 0, 1, 0)
		qcGrid.CellPadding = UDim2.new(0.014, 0, 0, 0)
		qcGrid.Parent = quickChatRow

		for idx, qc in ipairs(Engine.Coaches.QUICK_CHATS) do
			local qIdx = idx
			local qBtn = makeRoundButton(quickChatRow, qc.short, UDim2.fromScale(1, 1), nil, function()
				local item = twoPlayerMode and Engine.Bots.QUICK_CHATS[qIdx] or Engine.Coaches.QUICK_CHATS[qIdx]
				if item then
					app.sendChat(item.text, item.id)
				end
			end)
			qBtn.Name = "QuickChat_" .. tostring(idx)
			qBtn.TextSize = 10
			botPrefs.quickBtns[idx] = qBtn
		end
		local jokeBtn = makeRoundButton(quickChatRow, "Joke!", UDim2.fromScale(1, 1), nil, function()
			app.tellJoke()
		end)
		jokeBtn.Name = "QuickChat_5"
		jokeBtn.TextSize = 10
		botPrefs.jokeBtn = jokeBtn
		local sayBtn = makeRoundButton(quickChatRow, "Say...", UDim2.fromScale(1, 1), nil, function()
			if app.palette then
				local titleTxt = twoPlayerMode and ("Talk in 2P Relay room '" .. relay.roomId .. "':") or ("Say something to " .. Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id]) .. ":")
				app.palette.openPrompt(titleTxt, function(txt)
					app.sendChat(txt)
				end, {
					placeholder = twoPlayerMode and "Type a message to your opponent..." or "Nice move! / Good luck!",
				})
			end
		end)
		sayBtn.Name = "QuickChat_Say"
		sayBtn.TextSize = 10

		local moveScroll = Instance.new("ScrollingFrame")
		moveScroll.Name = "MoveList"
		moveScroll.Size = UDim2.new(1, 0, 1, -248)
		moveScroll.Position = UDim2.fromOffset(0, 152)
		moveScroll.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		moveScroll.BorderSizePixel = 0
		moveScroll.ScrollBarThickness = 5
		moveScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		moveScroll.CanvasSize = UDim2.fromOffset(0, 0)
		moveScroll.Parent = playPanel
		local msc = Instance.new("UICorner")
		msc.CornerRadius = UDim.new(0, 6)
		msc.Parent = moveScroll
		regSurface(moveScroll, nil)

		moveText = Instance.new("TextLabel")
		moveText.Size = UDim2.new(1, -12, 0, 0)
		moveText.Position = UDim2.fromOffset(6, 6)
		moveText.AutomaticSize = Enum.AutomaticSize.Y
		moveText.BackgroundTransparency = 1
		moveText.Font = Enum.Font.Code
		moveText.TextSize = 11
		moveText.TextWrapped = true
		moveText.TextXAlignment = Enum.TextXAlignment.Left
		moveText.TextYAlignment = Enum.TextYAlignment.Top
		moveText.TextColor3 = Win.color3(currentTheme.text)
		moveText.Text = "(No moves yet)"
		moveText.Parent = moveScroll
		regText(moveText)

		reviewBar = Instance.new("Frame")
		reviewBar.Name = "ReviewBar"
		reviewBar.Size = UDim2.new(1, 0, 0, 24)
		reviewBar.Position = UDim2.new(0, 0, 1, -94)
		reviewBar.BackgroundTransparency = 1
		reviewBar.Parent = playPanel
		local reviewLayout = Instance.new("UIGridLayout")
		reviewLayout.CellSize = UDim2.new(0.235, 0, 1, 0)
		reviewLayout.CellPadding = UDim2.new(0.02, 0, 0, 0)
		reviewLayout.Parent = reviewBar

		btnGrid = Instance.new("Frame")
		btnGrid.Size = UDim2.new(1, 0, 0, 64)
		btnGrid.Position = UDim2.new(0, 0, 1, -66)
		btnGrid.BackgroundTransparency = 1
		btnGrid.Parent = playPanel
		local btnLayout = Instance.new("UIGridLayout")
		btnLayout.CellSize = UDim2.new(0.238, 0, 0, 29)
		btnLayout.CellPadding = UDim2.new(0.016, 0, 0, 6)
		btnLayout.Parent = btnGrid

		tabButtons._layout.playModeRow = playModeRow
		tabButtons._layout.eloRow = eloRow
		tabButtons._layout.tcRow = tcRow
		tabButtons._layout.quickChatRow = quickChatRow
		tabButtons._layout.moveScroll = moveScroll
		tabButtons._layout.btnLayout = btnLayout
		tabButtons._layout.eloPills = eloPills
		tabButtons._layout.tcPills = tcPills
		tabButtons._layout.playBtns = { playWhiteBtn, playBlackBtn, playFischerBtn, playLocalBtn, playOnlineBtn }
		tabButtons._layout.sayBtn = sayBtn
		tabButtons._layout.quickChatRow = quickChatRow

		makeStyledButton = function(parentFrame, label, onClick)
			local b = makeRoundButton(parentFrame, label, UDim2.fromScale(1, 1), nil, onClick, true)
			return b
		end

		refreshPlayPills = function()
			local function markPill(btn, st, active)
				btn.BackgroundColor3 = Win.color3(active and currentTheme.accent or currentTheme.surfaceBg)
				st.Color = Win.color3(active and currentTheme.accent or currentTheme.border)
			end
			local queueing = (botPrefs.onlineQueue ~= nil and botPrefs.onlineQueue.active == true)
			local isFischer = (botPrefs.variant and botPrefs.variant.id == "chess960")
			playOnlineBtn.Text = queueing and "Queueing..." or (twoPlayerMode and not botPrefs.localGame and "Live 2P" or "Online")
			markPill(playWhiteBtn, playWhiteStroke, (not twoPlayerMode) and (not queueing) and humanSide == Engine.WHITE)
			markPill(playBlackBtn, playBlackStroke, (not twoPlayerMode) and (not queueing) and humanSide == Engine.BLACK)
			markPill(playFischerBtn, playFischerStroke, isFischer)
			markPill(playLocalBtn, playLocalStroke, twoPlayerMode and botPrefs.localGame)
			markPill(playOnlineBtn, playOnlineStroke, queueing or (twoPlayerMode and not botPrefs.localGame))
			for id, entry in pairs(eloPills) do
				markPill(entry.btn, entry.stroke, id == currentPreset)
			end
			for id, entry in pairs(tcPills) do
				markPill(entry.btn, entry.stroke, id == timeControlId)
			end
		end
	end

	-- =========================================================================
	-- POSITION HELPERS & EVAL BAR
	-- =========================================================================
	local function buildPositionAt(plyIndex)
		local p = startFEN and Engine.fromFEN(startFEN) or Engine.initialPosition()
		local last = nil
		for i = 1, math.min(plyIndex, #historyMoves) do
			last = historyMoves[i]
			Engine.applyMove(p, last)
		end
		return p, last
	end

	local function updateEvalBar(whiteCp, locked)
		if locked then
			evalWhiteFill.Size = UDim2.fromScale(1, 0.5)
			evalWhiteFill.Position = UDim2.fromScale(0, 0.5)
			evalWhiteFill.BackgroundColor3 = Color3.fromRGB(108, 114, 126)
			return
		end
		evalWhiteFill.BackgroundColor3 = Color3.fromRGB(238, 242, 248)
		local ratio
		if math.abs(whiteCp) >= 900000 then
			ratio = (whiteCp > 0) and 0.96 or 0.04
		else
			ratio = 0.5 + 0.46 * (whiteCp / (math.abs(whiteCp) + 450))
		end
		evalWhiteFill.Size = UDim2.fromScale(1, ratio)
		evalWhiteFill.Position = UDim2.fromScale(0, 1 - ratio)
	end

	local function refreshAnalyzeButtonStyle()
		local locked = isRelayFairPlayLocked()
		local over = isGameEnded()
		if tabButtons._layout and tabButtons._layout.evalBarBg then
			tabButtons._layout.evalBarBg.Visible = not locked
		end
		if undoBtn then
			undoBtn.Visible = not locked
		end
		if rematchBtn then
			rematchBtn.Visible = (not locked) or over
		end
		if newGameBtn then
			local inLiveMatch = (botPrefs and ((botPrefs.onlineQueue and botPrefs.onlineQueue.active) or (botPrefs.onlineMatch ~= nil and not over)))
			newGameBtn.Visible = not inLiveMatch
		end
		if botPrefs and botPrefs.botBtn then
			botPrefs.botBtn.Visible = not locked
		end
		if analyzeBtn then
			analyzeBtn.Visible = not locked
			if analysisMode then
				analyzeBtn.BackgroundColor3 = Win.color3(currentTheme.accent)
				analyzeBtn.TextColor3 = Win.color3(currentTheme.text)
				analyzeBtn.Text = "Analyze: ON"
			else
				analyzeBtn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
				analyzeBtn.TextColor3 = Win.color3(currentTheme.text)
				analyzeBtn.Text = "Analyze"
			end
		end
		if hintBtn then
			hintBtn.Visible = not locked
			if over and #historyMoves > 0 then
				hintBtn.BackgroundColor3 = Win.color3(currentTheme.accent)
				hintBtn.TextColor3 = Win.color3(currentTheme.text)
				hintBtn.Text = "Analyze Game"
			else
				hintBtn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
				hintBtn.TextColor3 = Win.color3(currentTheme.text)
				hintBtn.Text = "Hint"
			end
		end
	end

	local function pushChatLog(fromName, text, kind)
		botPrefs.chatLog[#botPrefs.chatLog + 1] = {
			from = tostring(fromName or "System"),
			text = tostring(text or ""),
			kind = kind or "system",
		}
		if #botPrefs.chatLog > 40 then
			table.remove(botPrefs.chatLog, 1)
		end
	end

	local function refreshBotCard()
		local qcPool = twoPlayerMode and Engine.Bots.QUICK_CHATS or Engine.Coaches.QUICK_CHATS
		for i = 1, #botPrefs.quickBtns do
			local btn = botPrefs.quickBtns[i]
			if btn and qcPool[i] then
				btn.Text = qcPool[i].short
			end
		end
		if botPrefs.botBtn then
			if twoPlayerMode then
				botPrefs.botBtn.Text = "2P Mode"
			elseif botPrefs.vsCoach then
				botPrefs.botBtn.Text = "VS Coach"
			else
				local bName = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])
				botPrefs.botBtn.Text = "Bot: " .. bName:sub(1, 6)
			end
		end

		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			if botPrefs.avatar then
				botPrefs.avatar.BackgroundColor3 = Win.color3(currentTheme.accent)
				botPrefs.avatar.Text = "Q"
			end
			if botPrefs.nameLbl then
				local vTag = (botPrefs.onlineQueue.variant == "chess960") and "Fischer 960" or "Standard"
				botPrefs.nameLbl.Text = string.format("Online Queue · %s · %s", vTag, tostring(botPrefs.onlineQueue.timeControl or "5+0"))
			end
			if botPrefs.switchBtn then botPrefs.switchBtn.Visible = false end
			if botPrefs.renameBtn then botPrefs.renameBtn.Visible = true; botPrefs.renameBtn.Text = "Cancel" end
			if botPrefs.muteBtn then botPrefs.muteBtn.Visible = false end
			if botPrefs.msgLbl then
				local q = botPrefs.onlineQueue
				if q.connection == "retrying" then
					botPrefs.msgLbl.Text = "Connection interrupted. Retrying search; tap Cancel to stop."
				elseif q.connection == "connecting" then
					botPrefs.msgLbl.Text = "Connecting to matchmaking... Tap Cancel to stop."
				else
					botPrefs.msgLbl.Text = string.format("Searching (%d waiting). Tap Cancel to stop.", q.waiting or 1)
				end
			end
			if tabButtons._layout and tabButtons._layout.quickChatRow then
				tabButtons._layout.quickChatRow.Visible = false
			end
			return
		end
		if botPrefs.renameBtn then botPrefs.renameBtn.Visible = true end
		if botPrefs.muteBtn then botPrefs.muteBtn.Visible = true end
		if tabButtons._layout and tabButtons._layout.quickChatRow then
			tabButtons._layout.quickChatRow.Visible = true
		end

		if twoPlayerMode then
			if botPrefs.localGame then
				if botPrefs.avatar then botPrefs.avatar.Text = "2P" end
				if botPrefs.nameLbl then botPrefs.nameLbl.Text = "Same-device chess · White vs Black" end
				if botPrefs.msgLbl then botPrefs.msgLbl.Text = "Take turns on this device. Resign ends the current side's game." end
				if botPrefs.switchBtn then botPrefs.switchBtn.Visible = false end
				if botPrefs.renameBtn then botPrefs.renameBtn.Visible = false end
				if botPrefs.muteBtn then botPrefs.muteBtn.Visible = false end
				if tabButtons._layout and tabButtons._layout.quickChatRow then tabButtons._layout.quickChatRow.Visible = false end
				return
			end
			if botPrefs.avatar then
				botPrefs.avatar.BackgroundColor3 = Win.color3(currentTheme.accent)
				botPrefs.avatar.Text = "2P"
			end
			if botPrefs.nameLbl then
				local modeTag = (relay.enabled and not botPrefs.localGame) and (relay.mode == "file" and "Local 2P" or "Live Relay") or "Offline 2P"
				local oppTag = (botPrefs.onlineMatch and botPrefs.onlineMatch.opponentId) and (" vs " .. tostring(botPrefs.onlineMatch.opponentId)) or ""
				botPrefs.nameLbl.Text = string.format("Room: %s%s · %s", tostring(relay.roomId or "default"), oppTag, modeTag)
			end
			if botPrefs.switchBtn then
				botPrefs.switchBtn.Visible = false
			end
			if botPrefs.renameBtn then
				botPrefs.renameBtn.Text = "Room"
			end
			if botPrefs.muteBtn then
				botPrefs.muteBtn.Text = botPrefs.muted and "Muted" or "Chat ON"
			end
			if botPrefs.msgLbl then
				local connection = botPrefs.relayConnection
				if (relay.enabled and not botPrefs.localGame) and connection.resignStatus == "unconfirmed" then
					botPrefs.msgLbl.Text = "Resign delivery unconfirmed. Opponent may not see it."
				elseif (relay.enabled and not botPrefs.localGame) and connection.moveUnconfirmed then
					botPrefs.msgLbl.Text = "Move delivery unconfirmed. Game may be out of sync."
				elseif (relay.enabled and not botPrefs.localGame) and connection.moveStatus == "sending" then
					botPrefs.msgLbl.Text = "Sending move to relay..."
				elseif (relay.enabled and not botPrefs.localGame) and connection.status == "retrying" then
					botPrefs.msgLbl.Text = "Relay unreachable. Retrying; opponent status unknown."
				elseif botPrefs.muted then
					botPrefs.msgLbl.Text = "(Chat muted — click 'Chat ON' to enable)"
				elseif botPrefs.relayChatText ~= "" then
					botPrefs.msgLbl.Text = botPrefs.relayChatText
				else
					botPrefs.msgLbl.Text = (relay.enabled and not botPrefs.localGame)
						and (connection.status == "reachable" and "Relay reachable. Opponent status unknown." or "Connecting to relay...")
						or "Configure Relay URL or Local File Relay to chat live!"
				end
			end
			return
		end

		local c = botPrefs.coach
		local custom = botPrefs.customCoachNames[c.id]
		local cName = Engine.Coaches.displayName(c, custom)
		if botPrefs.avatar then
			botPrefs.avatar.BackgroundColor3 = Win.color3(c.color)
			botPrefs.avatar.Text = (custom and custom ~= "" and custom:sub(1, 1):upper()) or c.badge
		end
		if botPrefs.nameLbl then
			if botPrefs.vsCoach then
				local cs = vault.getCoachStats(c.id)
				botPrefs.nameLbl.Text = string.format("VS Coach %s (2100+ Boss) · Beat %dx (%d-%d-%d)", cName, cs.vsWins or 0, cs.vsWins or 0, cs.vsLosses or 0, cs.vsDraws or 0)
			else
				local bm = vault.getBotMatchup(botPrefs.bot.id)
				local bName = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])
				botPrefs.nameLbl.Text = string.format("Coach %s (2100+ AI) · %s %d-%d-%d", cName, bName, bm.wins or 0, bm.losses or 0, bm.draws or 0)
			end
		end
		if botPrefs.switchBtn then
			botPrefs.switchBtn.Visible = true
		end
		if botPrefs.renameBtn then
			botPrefs.renameBtn.Text = "Rename"
		end
		if botPrefs.muteBtn then
			botPrefs.muteBtn.Text = botPrefs.muted and "Muted" or "Chat ON"
		end
		if botPrefs.msgLbl then
			botPrefs.msgLbl.Text = botPrefs.muted and "(Coach messages muted — click 'Chat ON' to enable)" or (botPrefs.lastMessage or "")
		end
	end

	local function emitCoachReaction(event, ctx)
		if not botPrefs or not botPrefs.coach then return nil end
		local args = {}
		if type(ctx) == "table" then
			for k, v in pairs(ctx) do args[k] = v end
		end
		args.customName = botPrefs.customCoachNames[botPrefs.coach.id]
		args.botName = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])
		args.botElo = botPrefs.bot.elo
		args.ply = args.ply or #historyMoves
		local msg = Engine.Coaches.comment(botPrefs.coach, event, args)
		if msg and msg ~= "" then
			botPrefs.lastMessage = msg
			if event ~= "greeting" then
				local cName = Engine.Coaches.displayName(botPrefs.coach, args.customName)
				pushChatLog("Coach " .. cName, msg, "coach")
			end
			refreshBotCard()
		end
		return msg
	end

	local function emitBotBanter(event, ctx)
		if not botPrefs or not botPrefs.bot or twoPlayerMode then return nil end
		local args = {}
		if type(ctx) == "table" then
			for k, v in pairs(ctx) do args[k] = v end
		end
		args.customName = botPrefs.customNames[botPrefs.bot.id]
		args.ply = args.ply or #historyMoves
		local msg, bucket = Engine.Bots.react(botPrefs.bot, event, args)
		if msg and msg ~= "" then
			botPrefs.lastBotLine = msg
			if event ~= "greeting" then
				local bName = Engine.Bots.displayName(botPrefs.bot, args.customName)
				pushChatLog(bName, msg, "bot")
			end
		end
		return msg, bucket
	end

	local function enforceRelayFairPlay(quiet)
		if isRelayFairPlayLocked() then
			local cleared = false
			if analysisMode then
				analysisMode = false
				analysisToken = analysisToken + 1
				analysisLineText = ""
				lastTelemetry = { score = 0, depth = 0, nodes = 0 }
				cleared = true
			end
			if botPrefs and botPrefs.threatsOn then
				botPrefs.threatsOn = false
				cleared = true
			end
			if boardView then
				boardView.clearArrow()
				boardView.clearCueSquares()
				boardView.clearHintHighlight()
			end
			if cleared and not quiet then
				notify("Fair Play Lock ON — Hints & Analysis hidden until Game Over")
			end
		end
		refreshAnalyzeButtonStyle()
	end

	local function updateSidebar(displayPos)
		local cur = displayPos or pos
		local locked = isRelayFairPlayLocked()
		local status, result = Engine.gameStatus(cur, (reviewIdx == nil) and repCounts or nil)
		if reviewIdx == nil and (clockExpiredResult or manualGameResult) then
			status = clockExpiredResult and "timeout" or "resign"
			result = clockExpiredResult or manualGameResult
		end

		local sideName = (cur.side == Engine.WHITE) and "White" or "Black"
		if coordState and coordState.active then
			statusTitle.Text = "Click " .. Engine.squareName(coordState.target)
		elseif lessonState and lessonState.active then
			local step = lessonState.stage.steps[lessonState.stepIdx]
			statusTitle.Text = string.format("Learn: %s (%d/%d)", lessonState.stage.title, lessonState.stepIdx, #lessonState.stage.steps)
			if lessonState.completed then
				statusTitle.Text = "Stage Mastered: " .. lessonState.stage.title
			elseif step and step.title then
				statusTitle.Text = string.format("%s · %s", lessonState.stage.title, step.title)
			end
		elseif repState and repState.active then
			local modeTxt = (repState.mode == "blueprint") and "Blueprint"
				or (repState.mode == "tour" and "Guided Tour" or "Concept Drill")
			statusTitle.Text = string.format("%s · %s", repState.course.name:match("^[^%(]+") or repState.course.id, modeTxt)
		elseif analysisMode then
			statusTitle.Text = (reviewIdx ~= nil)
				and string.format("Analysis (%d/%d) · %s", reviewIdx, #historyMoves, sideName)
				or ("Analysis · " .. sideName .. " to move")
		elseif mistakeDrill and mistakeDrill.active then
			statusTitle.Text = string.format("Fix Mistake %d/%d · %s", mistakeDrill.index, #mistakeDrill.items, sideName)
		elseif rushState and rushState.active then
			statusTitle.Text = string.format("Puzzle Rush · Score %d (%d♥)", rushState.score, rushState.strikes)
		elseif puzzleState and puzzleState.active then
			statusTitle.Text = puzzleState.solved
				and string.format("Puzzle Solved! (%d)", puzzleRating)
				or string.format("Puzzle · %s to move", sideName)
		elseif reviewIdx ~= nil then
			statusTitle.Text = string.format("Review (%d / %d)", reviewIdx, #historyMoves)
		elseif status == "timeout" then
			statusTitle.Text = "Time out (" .. tostring(result) .. ")"
		elseif status == "koth" then
			statusTitle.Text = "King of the Hill! (" .. tostring(result) .. ")"
		elseif status == "threecheck" then
			statusTitle.Text = "Three-Check Win! (" .. tostring(result) .. ")"
		elseif status == "resign" then
			statusTitle.Text = "Resigned (" .. tostring(result) .. ")"
		elseif status == "checkmate" then
			statusTitle.Text = "Checkmate (" .. tostring(result) .. ")"
		elseif status == "stalemate" then
			statusTitle.Text = "Stalemate (1/2-1/2)"
		elseif status == "fifty-move" then
			statusTitle.Text = "Draw: 50-move rule"
		elseif status == "threefold" then
			statusTitle.Text = "Draw: Threefold rep."
		elseif status == "insufficient" then
			statusTitle.Text = "Draw: Insufficient mat."
		elseif botThinking then
			statusTitle.Text = sideName .. " thinking..."
		elseif status == "check" then
			statusTitle.Text = sideName .. " in check!"
		else
			statusTitle.Text = sideName .. " to move"
		end

		local presetObj = Engine.preset(currentPreset)
		local modeLabel
		local pRank = Engine.Profile.getTitle(botPrefs.profile.elo)
		local pTag = string.format("[%s %d]", pRank.code, botPrefs.profile.elo)
		if analysisMode then
			modeLabel = pTag .. " Analysis Engine (" .. presetObj.id .. ")"
		elseif twoPlayerMode then
			modeLabel = pTag .. " 2P " .. (relay.mode == "file" and "File" or "Relay") .. " (" .. relay.roomId .. ")"
		elseif lessonState and lessonState.active then
			modeLabel = string.format("Interactive Lesson · Step %d/%d", lessonState.stepIdx, #lessonState.stage.steps)
		elseif repState and repState.active then
			local card = repState.activeLine and Engine.Repertoire.getCard(repertoireSRS, repState.activeLine.id) or nil
			modeLabel = card and string.format("%s · SRS Lv %d · Streak %d", repState.course.eco, card.level or 0, card.streak or 0) or repState.course.eco
		else
			local youColor = (humanSide == Engine.WHITE) and "W" or "B"
			local coachDisplay = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id])
			if botPrefs.vsCoach then
				local cs = vault.getCoachStats(botPrefs.coach.id)
				modeLabel = string.format("%s You: %s | VS Coach %s (~2100+) · Beat %dx", pTag, youColor, coachDisplay, cs.vsWins or 0)
			else
				local botDisplay = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])
				local bm = vault.getBotMatchup(botPrefs.bot.id)
				modeLabel = string.format("%s You: %s | vs %s (~%d · %d-%d-%d)", pTag, youColor, botDisplay, botPrefs.bot.elo, bm.wins or 0, bm.losses or 0, bm.draws or 0)
			end
		end

		local whiteEval = (cur.side == Engine.WHITE) and (lastTelemetry.score or 0) or -(lastTelemetry.score or 0)
		local activeReviewIdx = (reviewIdx ~= nil) and reviewIdx or #historyMoves
		if not locked and reviewData and reviewData.moves[activeReviewIdx] and not analysisMode then
			whiteEval = reviewData.moves[activeReviewIdx].afterWhiteCp or whiteEval
		end
		updateEvalBar(whiteEval, locked)

		if locked then
			metaLabel.Text = (botPrefs.onlineQueue and botPrefs.onlineQueue.active)
				and string.format("Online Queue (%s · %s)\nFair Play Lock · Hints hidden", tostring(botPrefs.onlineQueue.variant), tostring(botPrefs.onlineQueue.timeControl))
				or string.format("%s · Fair Play Lock\nEval & Hints unlock at Game Over", modeLabel)
		else
			local evalStr
			if math.abs(whiteEval) >= 900000 then
				local plies = math.max(1, 1000000 - math.abs(whiteEval))
				evalStr = (whiteEval > 0 and "+M" or "-M") .. tostring(math.ceil(plies / 2))
			else
				evalStr = string.format("%+.2f", whiteEval / 100)
			end

			if analysisMode and analysisLineText ~= "" then
				metaLabel.Text = string.format("Eval %s (d%d) · %s", evalStr, lastTelemetry.depth or 0, analysisLineText)
			else
				metaLabel.Text = string.format(
					"%s | %s\nEval %s | d%d (%d nodes)",
					modeLabel,
					currentWeights.name or currentWeights.id,
					evalStr,
					lastTelemetry.depth or 0,
					lastTelemetry.nodes or 0
				)
			end
		end

		if coordState and coordState.active then
			openingLabel.Text = string.format("Coords: %d | Best: %d | %.0fs", coordState.score, coordBest, math.max(0, coordState.timeLeft))
		elseif lessonState and lessonState.active then
			local step = lessonState.stage.steps[lessonState.stepIdx]
			if step and step.kind == "targets" then
				openingLabel.Text = string.format("Stars left: %d | Moves: %d (Par %d)", #lessonState.targets, lessonState.movesMade, step.parMoves or 1)
			else
				openingLabel.Text = string.format("Lesson: %s · %s", lessonState.stage.title, lessonState.stage.subtitle)
			end
		elseif repState and repState.active then
			local lnName = repState.activeLine and repState.activeLine.name or "Blueprint"
			openingLabel.Text = string.format("%s · %s", repState.course.eco, lnName)
		elseif mistakeDrill and mistakeDrill.active then
			local curItem = mistakeDrill.items[mistakeDrill.index]
			openingLabel.Text = string.format("Mistake #%d: You played %s (%s) — fix it!", curItem.ply, curItem.badSAN, curItem.label)
		elseif rushState and rushState.active then
			openingLabel.Text = string.format("Rush: %d (Best %d) · %.0fs · %s", rushState.score, puzzleRushBest, math.max(0, rushState.timeLeft), puzzleState and puzzleState.puzzle.theme or "")
		elseif puzzleState and puzzleState.active then
			local p = puzzleState.puzzle
			openingLabel.Text = string.format("Puzzle %s (%d) · %s | Streak %d", p.title, puzzleRating, p.theme, puzzleStreak)
		elseif endgameDrill and endgameDrill.active then
			openingLabel.Text = string.format("Endgame: %s · %s", endgameDrill.item.title, endgameDrill.item.goal)
		elseif locked then
			if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
				openingLabel.Text = "Online Queue · Fair Play ON"
			elseif botPrefs.variant and botPrefs.variant.id ~= "standard" then
				local seedTxt = botPrefs.variant.seed and (" #" .. tostring(botPrefs.variant.seed)) or ""
				openingLabel.Text = "Fair Play: " .. botPrefs.variant.name .. seedTxt
			else
				openingLabel.Text = "Fair Play: Live Match (Book Hidden)"
			end
		elseif botPrefs.variant and botPrefs.variant.id ~= "standard" then
			local extraTxt = (botPrefs.variant.id == "threecheck")
				and string.format(" · Checks W:%d/3 B:%d/3", botPrefs.variant.checksByWhite or 0, botPrefs.variant.checksByBlack or 0)
				or (botPrefs.variant.seed and (" #" .. tostring(botPrefs.variant.seed)) or "")
			openingLabel.Text = "Variant: " .. botPrefs.variant.name .. extraTxt
		else
			local op = Engine.detectOpening(historyMoves, startFEN, reviewIdx)
			if op.eco and op.eco ~= "-" then
				openingLabel.Text = string.format("%s · %s", op.eco, op.name)
			else
				openingLabel.Text = "Opening: " .. tostring(op.name or "Starting Position")
			end
		end

		local wCap, bCap, matDiff = computeCaptured(cur)
		local matStr = (matDiff == 0) and "Even" or string.format("%+d", matDiff)
		local clockLine = (tcObj.base > 0)
			and string.format("W %s | B %s (Mat %s)", formatClock(whiteClock), formatClock(blackClock), matStr)
			or string.format("Untimed | Mat: %s", matStr)
		local capLine = string.format("Cap W:[%s] B:[%s]", wCap ~= "" and wCap or "-", bCap ~= "" and bCap or "-")
		clockCapLabel.Text = clockLine .. "\n" .. capLine

		if #sanLog == 0 then
			moveText.Text = "(No moves yet)"
		else
			local lines = {}
			for i = 1, #sanLog, 2 do
				local n = math.floor((i - 1) / 2) + 1
				local w = (sanLog[i] or "") .. (sanAnnotations[i] or "")
				local bl = sanLog[i + 1] and ((sanLog[i + 1] or "") .. (sanAnnotations[i + 1] or "")) or nil
				if reviewIdx == i then w = "[" .. w .. "]" end
				if bl and reviewIdx == (i + 1) then bl = "[" .. bl .. "]" end
				lines[#lines + 1] = bl and string.format("%d. %s %s", n, w, bl) or string.format("%d. %s", n, w)
			end
			moveText.Text = table.concat(lines, "\n")
		end
	end

	local function applyReviewBoardOverlay(idx)
		if isRelayFairPlayLocked() or not reviewData or not idx or idx <= 0 or not reviewData.moves[idx] then
			boardView.clearMoveBadge()
			if not analysisMode then
				boardView.clearArrow()
			end
			return
		end
		local info = reviewData.moves[idx]
		local sym = (info.symbol ~= "" and info.symbol) or "+"
		boardView.setMoveBadge(info.to, sym, info.color)
		if not analysisMode then
			if (info.classId == "inaccuracy" or info.classId == "mistake" or info.classId == "blunder") and info.bestMove then
				boardView.setArrow(info.bestMove.from, info.bestMove.to, { 129, 182, 76 })
			else
				boardView.clearArrow()
			end
		end
	end

	local function runLiveAnalysis(targetPos)
		if not analysisMode or not app.alive or isRelayFairPlayLocked() then return end
		analysisToken = analysisToken + 1
		local myAna = analysisToken
		local snap = Engine.clone(targetPos)
		spawnTask(function()
			local res = Engine.analyze(snap, {
				timeLimit = 0.75,
				maxDepth = 5,
				multiPV = 3,
				weights = currentWeights,
				repCounts = (reviewIdx == nil) and repCounts or nil,
			})
			if not app.alive or not analysisMode or myAna ~= analysisToken or isRelayFairPlayLocked() then return end
			lastTelemetry = { score = res.score or 0, depth = res.depth or 0, nodes = res.nodes or 0 }
			botPrefs.lastSeldepth = res.seldepth or res.depth or 0
			if res.lines and #res.lines > 1 then
				local parts = {}
				for i = 1, math.min(3, #res.lines) do
					local ln = res.lines[i]
					local scStr = (math.abs(ln.whiteScore) >= 900000)
						and ((ln.whiteScore > 0 and "+M" or "-M") .. tostring(math.ceil(math.max(1, 1000000 - math.abs(ln.whiteScore)) / 2)))
						or string.format("%+.2f", ln.whiteScore / 100)
					local lineDetail = (i == 1 and res.pvSAN and #res.pvSAN > 1) and (ln.san .. " " .. table.concat({ res.pvSAN[2], res.pvSAN[3] }, " "):gsub("%s+$", "")) or ln.san
					parts[#parts + 1] = string.format("#%d %s (%s)", i, lineDetail, scStr)
				end
				analysisLineText = table.concat(parts, " | ")
			elseif res.pvSAN and #res.pvSAN > 0 then
				local pvList = {}
				for i = 1, math.min(5, #res.pvSAN) do
					pvList[i] = res.pvSAN[i]
				end
				analysisLineText = table.concat(pvList, " ")
			else
				analysisLineText = ""
			end
			if res.bestMove then
				boardView.setArrow(res.bestMove.from, res.bestMove.to, currentTheme.accent)
			else
				boardView.clearArrow()
			end
			updateSidebar(snap)
			if refreshReviewTabUI then refreshReviewTabUI() end
			if res.bestSAN then
				notify(string.format("d%d/%d Best %s · %s", res.depth or 0, botPrefs.lastSeldepth or 0, res.bestSAN, analysisLineText))
			end
		end)
	end

	syncBoard = function()
		enforceRelayFairPlay(true)
		refreshReviewPanel()
		if botPrefs.editor and botPrefs.editor.active then
			local edFen = Engine.Studies.editorToFEN(botPrefs.editor)
			local edPos = Engine.fromFEN(edFen)
			if not edPos then
				edPos = Engine.initialPosition()
				for s = 0, 63 do edPos.board[s] = botPrefs.editor.board[s] or 0 end
				edPos.side = botPrefs.editor.side
			end
			boardView.setInteractive(false, 0, false)
			boardView.setPosition(edPos, nil, flipped)
			updateSidebar(edPos)
			if refreshReviewTabUI then refreshReviewTabUI() end
			return
		end
		if reviewIdx ~= nil then
			local rPos, rLast = buildPositionAt(reviewIdx)
			boardView.setInteractive(false, 0, false)
			boardView.setPosition(rPos, rLast, flipped)
			applyReviewBoardOverlay(reviewIdx)
			updateSidebar(rPos)
			if analysisMode and not isRelayFairPlayLocked() then
				runLiveAnalysis(rPos)
			end
			return
		end
		local isOver = isGameEnded()
		local last = historyMoves[#historyMoves]
		local inPuzzle = (puzzleState ~= nil and puzzleState.active)
		local inMistake = (mistakeDrill ~= nil and mistakeDrill.active)
		local inLesson = (lessonState ~= nil and lessonState.active)
		local inRep = (repState ~= nil and repState.active)
		local activeSide
		local allowInput
		if coordState and coordState.active then
			activeSide = 0
			allowInput = false
		elseif inLesson then
			local step = lessonState.stage.steps[lessonState.stepIdx]
			activeSide = Engine.WHITE
			allowInput = (not lessonState.completed) and (not lessonState.stepSolved) and (not lessonState.busy)
				and (step and (step.kind == "targets" or pos.side == Engine.WHITE))
		elseif inRep then
			activeSide = repState.course.side
			allowInput = (repState.mode == "drill") and (not repState.finished) and (not repState.busy) and (pos.side == repState.course.side)
		elseif inPuzzle then
			activeSide = puzzleState.playerSide
			allowInput = (not puzzleState.solved) and (not puzzleState.busy) and (pos.side == puzzleState.playerSide)
		elseif inMistake then
			local curItem = mistakeDrill.items[mistakeDrill.index]
			activeSide = curItem.side
			allowInput = (pos.side == curItem.side)
		else
			activeSide = (analysisMode or (twoPlayerMode and not (relay.enabled and not botPrefs.localGame))) and 0 or humanSide
			allowInput = (not isOver) and (not botThinking) and (analysisMode or (twoPlayerMode and (not (relay.enabled and not botPrefs.localGame) or activeSide == 0 or pos.side == activeSide)) or pos.side == humanSide)
		end
		local allowPremove = premovesEnabled and (not isOver) and (not analysisMode) and (not inPuzzle) and (not inMistake)
			and (not inLesson) and (not inRep) and (not (coordState and coordState.active)) and (activeSide ~= 0)
		boardView.setInteractive(allowInput, activeSide, allowPremove)
		boardView.setPosition(pos, last, flipped)
		if botPrefs.threatsOn and not inLesson and not inRep and not isRelayFairPlayLocked() then
			local th = Engine.Explorer.findThreats(pos)
			local hangSq = {}
			for i = 1, #th do
				if th[i].hanging then hangSq[#hangSq + 1] = th[i].square end
			end
			boardView.setCueSquares(hangSq, { 224, 62, 62 })
		elseif not inRep then
			boardView.clearCueSquares()
		end
		applyReviewBoardOverlay(#historyMoves)
		updateSidebar(pos)
		refreshTabStyles()
		if refreshPlayPills then refreshPlayPills() end
		if refreshLearnUI then refreshLearnUI() end
		if refreshOpeningsUI then refreshOpeningsUI() end
		if refreshTrainUI then refreshTrainUI() end
		if refreshReviewTabUI then refreshReviewTabUI() end
		if analysisMode and not isRelayFairPlayLocked() then
			runLiveAnalysis(pos)
		end
	end

	local function finalizeGameRecord(result)
		if not result or botPrefs.gameRecorded then return end
		if lessonState or repState or puzzleState or rushState or coordState or mistakeDrill then return end
		botPrefs.gameRecorded = true
		local fen = Engine.toFEN(pos)
		local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = result })
		vault.recordGame({
			pgn = pgn,
			result = result,
			preset = currentPreset,
			fen = fen,
			botId = (not twoPlayerMode and not botPrefs.vsCoach) and botPrefs.bot.id or nil,
			coachId = not twoPlayerMode and botPrefs.coach.id or nil,
			vsCoach = botPrefs.vsCoach == true,
			mode = botPrefs.localGame and "local" or (twoPlayerMode and "relay" or (botPrefs.vsCoach and "coach" or "bot")),
			plyCount = #historyMoves,
		})
		if not twoPlayerMode and not analysisMode and not endgameDrill then
			local outcome = "draw"
			local scoreNum = 0.5
			if result == "1-0" then
				outcome = (humanSide == Engine.WHITE) and "win" or "loss"
				scoreNum = (humanSide == Engine.WHITE) and 1 or 0
			elseif result == "0-1" then
				outcome = (humanSide == Engine.BLACK) and "win" or "loss"
				scoreNum = (humanSide == Engine.BLACK) and 1 or 0
			end
			local oppElo = botPrefs.vsCoach and Engine.Coaches.MODEL_ELO or (botPrefs.bot and botPrefs.bot.elo or 1200)
			local pUp, delta = Engine.Profile.updateElo(botPrefs.profile, oppElo, scoreNum)
			botPrefs.profile = pUp
			if botPrefs.vsCoach then
				vault.recordCoachGame(botPrefs.coach.id, outcome, true)
			else
				vault.recordBotMatchup(botPrefs.bot.id, outcome)
				vault.recordCoachGame(botPrefs.coach.id, outcome, false)
			end
			local stageAward = nil
			if botPrefs.gauntletActive then
				local curSt = Engine.Gauntlet.currentStage(botPrefs.gauntlet)
				botPrefs.gauntlet = Engine.Gauntlet.recordOutcome(botPrefs.gauntlet, curSt.id, outcome == "win")
				vault.setSetting("gauntletProgress", botPrefs.gauntlet)
				stageAward = curSt
				botPrefs.gauntletActive = false
			end
			botPrefs.syncAchievements({
				outcome = outcome,
				oppElo = oppElo,
				botId = (not botPrefs.vsCoach) and botPrefs.bot.id or nil,
				vsCoach = botPrefs.vsCoach == true,
				plyCount = #historyMoves,
				blindfold = boardView and boardView.isBlindfold() or false,
				variantId = botPrefs.variant and botPrefs.variant.id or "standard",
				gauntletCrown = botPrefs.gauntlet and botPrefs.gauntlet.crownEarned == true,
			}, notify)
			if stageAward then
				if outcome == "win" then
					local sumG = Engine.Gauntlet.summary(botPrefs.gauntlet)
					notify(sumG.crownEarned and "GAUNTLET COMPLETE! Grandmaster Crown Earned!" or string.format("Gauntlet Stage Cleared (%d/%d)! Next: %s", sumG.clearedCount, sumG.totalStages, sumG.current.name))
				else
					notify("Gauntlet Stage Failed — retry " .. stageAward.name .. " anytime!")
				end
			elseif delta ~= 0 then
				notify(string.format("Profile Elo: %d (%+d) [%s]", botPrefs.profile.elo, delta, Engine.Profile.getTitle(botPrefs.profile.elo).code))
			end
			refreshBotCard()
		elseif endgameDrill and endgameDrill.active then
			local pWon = (result == "1-0" and humanSide == Engine.WHITE) or (result == "0-1" and humanSide == Engine.BLACK)
			if pWon then
				botPrefs.syncAchievements({ endgameWon = true, plyCount = #historyMoves }, notify)
			end
		end
	end

	local function startClockLoop()
		clockToken = clockToken + 1
		local myClock = clockToken
		local needsTick = (tcObj.base > 0) or (rushState and rushState.active) or (coordState and coordState.active)
		if not needsTick then return end
		if type(task) ~= "table" or type(task.spawn) ~= "function" or type(task.wait) ~= "function" then
			return
		end
		spawnTask(function()
			local lastT = os.clock()
			while app.alive and myClock == clockToken and ((tcObj.base > 0) or (rushState and rushState.active) or (coordState and coordState.active)) do
				waitFrame(0.25)
				if not app.alive or myClock ~= clockToken then break end
				local now = os.clock()
				local dt = now - lastT
				lastT = now
				if coordState and coordState.active then
					coordState.timeLeft = math.max(0, coordState.timeLeft - dt)
					if coordState.timeLeft <= 0 then
						coordState.active = false
						boardView.setSquareIntercept(nil)
						playSound("gameover")
						syncBoard()
						notify(string.format("Coord Drill Over! Score: %d (Best: %d)", coordState.score, coordBest))
					else
						updateSidebar(pos)
					end
				elseif rushState and rushState.active then
					rushState.timeLeft = math.max(0, rushState.timeLeft - dt)
					if rushState.timeLeft <= 0 then
						rushState.active = false
						if puzzleState then puzzleState.solved = true end
						playSound("gameover")
						syncBoard()
						notify(string.format("Puzzle Rush Time's Up! Score: %d (Best: %d)", rushState.score, puzzleRushBest))
					else
						updateSidebar(pos)
					end
				elseif not analysisMode and not lessonState and not repState and not isGameEnded() and #historyMoves > 0 and tcObj.base > 0 then
					if pos.side == Engine.WHITE then
						whiteClock = math.max(0, whiteClock - dt)
						if whiteClock <= 0 then
							clockExpiredResult = "0-1"
							playSound("gameover")
							finalizeGameRecord("0-1")
							if not twoPlayerMode then
								emitCoachReaction("gameover", { playerWon = (humanSide ~= Engine.WHITE), result = "0-1", ply = #historyMoves })
							end
							syncBoard()
							notify((twoPlayerMode and (relay.enabled and not botPrefs.localGame)) and "White flagged (0-1) — Fair Play unlocked! Review Game" or "White flagged — 0-1")
							if context.hooks and type(context.hooks.onGameOver) == "function" then
								pcall(context.hooks.onGameOver, "0-1")
							end
							break
						end
					else
						blackClock = math.max(0, blackClock - dt)
						if blackClock <= 0 then
							clockExpiredResult = "1-0"
							playSound("gameover")
							finalizeGameRecord("1-0")
							if not twoPlayerMode then
								emitCoachReaction("gameover", { playerWon = (humanSide ~= Engine.BLACK), result = "1-0", ply = #historyMoves })
							end
							syncBoard()
							notify((twoPlayerMode and (relay.enabled and not botPrefs.localGame)) and "Black flagged (1-0) — Fair Play unlocked! Review Game" or "Black flagged — 1-0")
							if context.hooks and type(context.hooks.onGameOver) == "function" then
								pcall(context.hooks.onGameOver, "1-0")
							end
							break
						end
					end
					if reviewIdx == nil then updateSidebar(pos) end
				end
			end
		end)
	end

	local function commitMove(move, skipGameOverRecord)
		local wasLocked = isRelayFairPlayLocked()
		reviewIdx = nil
		reviewData = nil
		boardView.clearArrow()
		boardView.clearMoveBadge()
		local mover = pos.side
		local san = Engine.toSAN(pos, move)
		sanLog[#sanLog + 1] = san
		sanAnnotations[#sanLog] = nil
		historyStates[#historyStates + 1] = Engine.applyMove(pos, move)
		historyMoves[#historyMoves + 1] = move

		if tcObj.inc > 0 and not analysisMode and not lessonState and not repState then
			if mover == Engine.WHITE then whiteClock = whiteClock + tcObj.inc
			else blackClock = blackClock + tcObj.inc end
		end

		local k = Engine.positionKey(pos)
		repCounts[k] = (repCounts[k] or 0) + 1

		local status, result = Engine.gameStatus(pos, repCounts)
		if not result and not skipGameOverRecord and botPrefs.variant and botPrefs.variant.id ~= "standard" then
			local vStat, vRes = Engine.Variants.checkOutcome(botPrefs.variant, pos, mover, status == "check")
			if vRes then
				status = vStat
				result = vRes
				manualGameResult = vRes
			end
		end
		if result then
			playSound("gameover")
		elseif status == "check" then
			playSound("check")
		elseif move.flag == "c" then
			playSound("castle")
		elseif move.cap ~= 0 or move.flag == "e" then
			playSound("capture")
		else
			playSound("move")
		end

		syncBoard()

		if context.hooks and type(context.hooks.onMove) == "function" then
			pcall(context.hooks.onMove, {
				uci = Engine.toUCI(move),
				san = san,
				fen = Engine.toFEN(pos),
				ply = #historyMoves,
			})
		end
		if result and not skipGameOverRecord then
			finalizeGameRecord(result)
			if not twoPlayerMode and not analysisMode and not endgameDrill then
				local pWon = nil
				if result == "1-0" then pWon = (humanSide == Engine.WHITE)
				elseif result == "0-1" then pWon = (humanSide == Engine.BLACK) end
				emitCoachReaction("gameover", { playerWon = pWon, result = result, ply = #historyMoves })
			end
			if wasLocked then
				notify(string.format("Game Over (%s) — Fair Play unlocked! Click Analyze Game", tostring(result)))
			else
				notify(string.format("Game Over (%s) — Click Analyze Game to review", tostring(result)))
			end
			if context.hooks and type(context.hooks.onGameOver) == "function" then
				pcall(context.hooks.onGameOver, result)
			end
		end
		return san, result
	end

	local function clearTrainingModes()
		puzzleState = nil
		rushState = nil
		mistakeDrill = nil
		endgameDrill = nil
		lessonState = nil
		repState = nil
		botPrefs.editor = nil
		botPrefs.activeStudy = nil
		botPrefs.pendingBlunder = nil
		if coordState then coordState = nil end
		if boardView then
			boardView.setSquareIntercept(nil)
			boardView.clearFlash()
			boardView.clearHintHighlight()
			boardView.clearTargets()
			boardView.clearCueSquares()
			boardView.clearPlanArrows()
			boardView.clearPremove()
			boardView.clearAnnotations()
		end
	end

	local function revertLastSingleMove()
		if #historyMoves == 0 then return end
		local k = Engine.positionKey(pos)
		if repCounts[k] then
			repCounts[k] = math.max(0, repCounts[k] - 1)
		end
		local m = table.remove(historyMoves)
		local prev = table.remove(historyStates)
		table.remove(sanAnnotations, #sanLog)
		table.remove(sanLog)
		Engine.unmake(pos, m, prev)
	end

	-- =========================================================================
	-- WELCOME & LEARN CHESS FIRST-LOAD MODAL OVERLAY
	-- =========================================================================
	local welcomeBackdrop, wcs
	do
		welcomeBackdrop = Instance.new("Frame")
		welcomeBackdrop.Name = "WelcomeModalBackdrop"
		welcomeBackdrop.Size = UDim2.fromScale(1, 1)
		welcomeBackdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		welcomeBackdrop.BackgroundTransparency = 0.48
		welcomeBackdrop.Visible = false
		welcomeBackdrop.ZIndex = 36
		welcomeBackdrop.Parent = win.root

		local welcomeCard = Instance.new("ScrollingFrame")
		welcomeCard.Name = "WelcomeCard"
		welcomeCard.Size = UDim2.new(1, -20, 1, -20)
		welcomeCard.Position = UDim2.fromScale(0.5, 0.5)
		welcomeCard.AnchorPoint = Vector2.new(0.5, 0.5)
		welcomeCard.CanvasSize = UDim2.fromOffset(0, 326)
		welcomeCard.ScrollBarThickness = 4
		welcomeCard.BackgroundColor3 = Win.color3(currentTheme.panelBg)
		welcomeCard.BorderSizePixel = 0
		welcomeCard.ZIndex = 37
		welcomeCard.Parent = welcomeBackdrop
		local welcomeLimit = Instance.new("UISizeConstraint")
		welcomeLimit.MaxSize = Vector2.new(470, 326)
		welcomeLimit.Parent = welcomeCard
		local wcc = Instance.new("UICorner")
		wcc.CornerRadius = UDim.new(0, 10)
		wcc.Parent = welcomeCard
		wcs = Instance.new("UIStroke")
		wcs.Color = Win.color3(currentTheme.accent)
		wcs.Thickness = 1.5
		wcs.Parent = welcomeCard
		regPanel(welcomeCard, nil)

		local wTitle = Instance.new("TextLabel")
		wTitle.Size = UDim2.new(1, -28, 0, 28)
		wTitle.Position = UDim2.fromOffset(14, 14)
		wTitle.BackgroundTransparency = 1
		wTitle.Font = Enum.Font.GothamBlack
		wTitle.TextSize = 18
		wTitle.TextXAlignment = Enum.TextXAlignment.Left
		wTitle.TextColor3 = Win.color3(currentTheme.text)
		wTitle.Text = "Welcome to Chess.rblx"
		wTitle.ZIndex = 38
		wTitle.Parent = welcomeCard
		regText(wTitle)

		local wSub = Instance.new("TextLabel")
		wSub.Size = UDim2.new(1, -28, 0, 44)
		wSub.Position = UDim2.fromOffset(14, 44)
		wSub.BackgroundTransparency = 1
		wSub.Font = Enum.Font.Gotham
		wSub.TextSize = 12
		wSub.TextWrapped = true
		wSub.TextXAlignment = Enum.TextXAlignment.Left
		wSub.TextYAlignment = Enum.TextYAlignment.Top
		wSub.TextColor3 = Win.color3(currentTheme.mutedText)
		wSub.Text = "New to chess or jumping straight in? Learn piece movement & rules interactively, study opening plans without rote memorizing, or play adaptive bots."
		wSub.ZIndex = 38
		wSub.Parent = welcomeCard
		regMuted(wSub)

		local function makeWelcomeChoice(yPos, titleTxt, descTxt, isAccent, onClick)
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, -28, 0, 56)
			btn.Position = UDim2.fromOffset(14, yPos)
			btn.BackgroundColor3 = Win.color3(isAccent and currentTheme.accent or currentTheme.surfaceBg)
			btn.BorderSizePixel = 0
			btn.Text = ""
			btn.ZIndex = 38
			btn.Parent = welcomeCard
			local bc = Instance.new("UICorner")
			bc.CornerRadius = UDim.new(0, 8)
			bc.Parent = btn
			local bs = Instance.new("UIStroke")
			bs.Color = Win.color3(isAccent and currentTheme.accent or currentTheme.border)
			bs.Thickness = 1
			bs.Parent = btn

			local t1 = Instance.new("TextLabel")
			t1.Size = UDim2.new(1, -16, 0, 22)
			t1.Position = UDim2.fromOffset(10, 6)
			t1.BackgroundTransparency = 1
			t1.Font = Enum.Font.GothamBold
			t1.TextSize = 13
			t1.TextXAlignment = Enum.TextXAlignment.Left
			t1.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
			t1.TextColor3 = Win.color3(currentTheme.text)
			t1.Text = titleTxt
			t1.ZIndex = 39
			t1.Parent = btn

			local t2 = Instance.new("TextLabel")
			t2.Size = UDim2.new(1, -16, 0, 22)
			t2.Position = UDim2.fromOffset(10, 28)
			t2.BackgroundTransparency = 1
			t2.Font = Enum.Font.Gotham
			t2.TextSize = 11
			t2.TextWrapped = true
			t2.TextYAlignment = Enum.TextYAlignment.Top
			t2.TextXAlignment = Enum.TextXAlignment.Left
			t2.TextColor3 = Win.color3(isAccent and currentTheme.text or currentTheme.mutedText)
			t2.Text = descTxt
			t2.ZIndex = 39
			t2.Parent = btn

			btn.MouseButton1Click:Connect(onClick)
			if not isAccent then
				regSurface(btn, bs)
				regText(t1)
				regMuted(t2)
			end
			return btn
		end

		function app.dismissWelcome(persist)
			welcomeVisible = false
			welcomeBackdrop.Visible = false
			if persist ~= false then
				onboardingSeen = true
				vault.setSetting("onboardingSeen", true)
			end
		end

		function app.showWelcome()
			welcomeVisible = true
			welcomeBackdrop.Visible = true
		end

		makeWelcomeChoice(96,
			"1. Learn Chess (Interactive 20-Stage Course)",
			"Piece moves with target stars, safe captures, castling, en passant, checkmate & stalemate!",
			true,
			function()
				app.dismissWelcome(true)
				app.setTab("learn")
				app.startLesson(1)
			end
		)
		makeWelcomeChoice(160,
			"2. Opening Plans & Concept Trainer (Anti-Rote SRS)",
			"Understand pawn breaks, king safety & opponent branches with spaced repetition.",
			false,
			function()
				app.dismissWelcome(true)
				app.setTab("openings")
				app.startOpeningCourse("italian", "blueprint")
			end
		)
		makeWelcomeChoice(224,
			"3. Play vs Bot / Explore Workbench",
			"Jump right onto the board (always revisit '? Guide' or Learn tab anytime).",
			false,
			function()
				app.dismissWelcome(true)
				app.setTab("play")
			end
		)

		local wLaterBtn = Instance.new("TextButton")
		wLaterBtn.Name = "WelcomeRemindLater"
		wLaterBtn.Size = UDim2.new(1, -28, 0, 26)
		wLaterBtn.Position = UDim2.fromOffset(14, 288)
		wLaterBtn.BackgroundTransparency = 1
		wLaterBtn.Font = Enum.Font.Gotham
		wLaterBtn.TextSize = 11
		wLaterBtn.TextColor3 = Win.color3(currentTheme.mutedText)
		wLaterBtn.Text = "Skip for now (ask again next launch)"
		wLaterBtn.ZIndex = 38
		wLaterBtn.Parent = welcomeCard
		wLaterBtn.MouseButton1Click:Connect(function()
			app.dismissWelcome(false)
		end)
		regMuted(wLaterBtn)
		guideNavBtn.MouseButton1Click:Connect(app.showWelcome)
	end

	-- =========================================================================
	-- INTERACTIVE LEARN CHESS COURSE ENGINE & TAB UI
	-- =========================================================================
	local selectedLearnUnit = "all"
	local learnBrowserBox, learnActiveBox, learnHeader, learnScroll
	local unitBtns, learnRows = {}, {}
	local lStageTitle, lGoalLabel, lFeedbackLabel, lControls
	do
		learnBrowserBox = Instance.new("Frame")
		learnBrowserBox.Size = UDim2.fromScale(1, 1)
		learnBrowserBox.BackgroundTransparency = 1
		learnBrowserBox.Parent = learnPanel

		learnActiveBox = Instance.new("Frame")
		learnActiveBox.Size = UDim2.fromScale(1, 1)
		learnActiveBox.BackgroundTransparency = 1
		learnActiveBox.Visible = false
		learnActiveBox.Parent = learnPanel

		learnHeader = Instance.new("TextLabel")
		learnHeader.Size = UDim2.new(1, -92, 0, 20)
		learnHeader.BackgroundTransparency = 1
		learnHeader.Font = Enum.Font.GothamBold
		learnHeader.TextSize = 12
		learnHeader.TextXAlignment = Enum.TextXAlignment.Left
		learnHeader.TextColor3 = Win.color3(currentTheme.text)
		learnHeader.Text = "Learn Chess · 0 / 16 Mastered"
		learnHeader.Parent = learnBrowserBox
		regText(learnHeader)

		makeRoundButton(learnBrowserBox, "Welcome Guide", UDim2.fromOffset(88, 22), UDim2.new(1, -88, 0, 0), function()
			app.showWelcome()
		end)

		local unitBar = Instance.new("Frame")
		unitBar.Size = UDim2.new(1, 0, 0, 22)
		unitBar.Position = UDim2.fromOffset(0, 24)
		unitBar.BackgroundTransparency = 1
		unitBar.Parent = learnBrowserBox
		local unitGrid = Instance.new("UIGridLayout")
		unitGrid.CellSize = UDim2.new(0.188, 0, 1, 0)
		unitGrid.CellPadding = UDim2.new(0.015, 0, 0, 0)
		unitGrid.Parent = unitBar

		for _, u in ipairs({
			{ id = "all",     label = "All" },
			{ id = "pieces",  label = "Pieces" },
			{ id = "rules",   label = "Rules" },
			{ id = "mates",   label = "Mates" },
			{ id = "tactics", label = "Tactics" },
		}) do
			local b, st = makeRoundButton(unitBar, u.label, UDim2.fromScale(1, 1), nil, function()
				selectedLearnUnit = u.id
				if refreshLearnUI then refreshLearnUI() end
			end)
			b.TextSize = 10
			unitBtns[u.id] = { btn = b, stroke = st }
		end

		learnScroll = Instance.new("ScrollingFrame")
		learnScroll.Name = "LearnStageList"
		learnScroll.Size = UDim2.new(1, 0, 1, -52)
		learnScroll.Position = UDim2.fromOffset(0, 52)
		learnScroll.BackgroundTransparency = 1
		learnScroll.BorderSizePixel = 0
		learnScroll.ScrollBarThickness = 5
		learnScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		learnScroll.CanvasSize = UDim2.fromOffset(0, 0)
		learnScroll.Parent = learnBrowserBox
		local learnListLayout = Instance.new("UIListLayout")
		learnListLayout.Padding = UDim.new(0, 5)
		learnListLayout.SortOrder = Enum.SortOrder.LayoutOrder
		learnListLayout.Parent = learnScroll

		local lCoachCard = Instance.new("Frame")
		lCoachCard.Size = UDim2.new(1, 0, 1, -68)
		lCoachCard.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		lCoachCard.BorderSizePixel = 0
		lCoachCard.Parent = learnActiveBox
		local lcc = Instance.new("UICorner")
		lcc.CornerRadius = UDim.new(0, 8)
		lcc.Parent = lCoachCard
		local lcs = Instance.new("UIStroke")
		lcs.Color = Win.color3(currentTheme.border)
		lcs.Thickness = 1
		lcs.Parent = lCoachCard
		regSurface(lCoachCard, lcs)

		lStageTitle = Instance.new("TextLabel")
		lStageTitle.Size = UDim2.new(1, -16, 0, 22)
		lStageTitle.Position = UDim2.fromOffset(8, 8)
		lStageTitle.BackgroundTransparency = 1
		lStageTitle.Font = Enum.Font.GothamBold
		lStageTitle.TextSize = 13
		lStageTitle.TextXAlignment = Enum.TextXAlignment.Left
		lStageTitle.TextColor3 = Win.color3(currentTheme.accent)
		lStageTitle.Text = ""
		lStageTitle.Parent = lCoachCard
		regAccent(lStageTitle)

		lGoalLabel = Instance.new("TextLabel")
		lGoalLabel.Size = UDim2.new(1, -16, 0, 46)
		lGoalLabel.Position = UDim2.fromOffset(8, 32)
		lGoalLabel.BackgroundTransparency = 1
		lGoalLabel.Font = Enum.Font.GothamBold
		lGoalLabel.TextSize = 12
		lGoalLabel.TextWrapped = true
		lGoalLabel.TextXAlignment = Enum.TextXAlignment.Left
		lGoalLabel.TextYAlignment = Enum.TextYAlignment.Top
		lGoalLabel.TextColor3 = Win.color3(currentTheme.text)
		lGoalLabel.Text = ""
		lGoalLabel.Parent = lCoachCard
		regText(lGoalLabel)

		lFeedbackLabel = Instance.new("TextLabel")
		lFeedbackLabel.Size = UDim2.new(1, -16, 1, -86)
		lFeedbackLabel.Position = UDim2.fromOffset(8, 80)
		lFeedbackLabel.BackgroundTransparency = 1
		lFeedbackLabel.Font = Enum.Font.Gotham
		lFeedbackLabel.TextSize = 11
		lFeedbackLabel.TextWrapped = true
		lFeedbackLabel.TextXAlignment = Enum.TextXAlignment.Left
		lFeedbackLabel.TextYAlignment = Enum.TextYAlignment.Top
		lFeedbackLabel.TextColor3 = Win.color3(currentTheme.mutedText)
		lFeedbackLabel.Text = ""
		lFeedbackLabel.Parent = lCoachCard
		regMuted(lFeedbackLabel)

		lControls = Instance.new("Frame")
		lControls.Size = UDim2.new(1, 0, 0, 62)
		lControls.Position = UDim2.new(0, 0, 1, -62)
		lControls.BackgroundTransparency = 1
		lControls.Parent = learnActiveBox
		local lGrid = Instance.new("UIGridLayout")
		lGrid.CellSize = UDim2.new(0.32, 0, 0, 28)
		lGrid.CellPadding = UDim2.new(0.02, 0, 0, 6)
		lGrid.Parent = lControls
	end

	local function loadLessonStep(stage, stepIdx)
		local step = stage.steps[stepIdx]
		if not step then return false end
		local parsed, ferr = Engine.fromFEN(step.fen)
		if not parsed then
			notify("Lesson FEN error: " .. tostring(ferr))
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		pos = parsed
		startFEN = step.fen
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		flipped = false

		local targetsCopy = {}
		if step.targets then
			for i, t in ipairs(step.targets) do targetsCopy[i] = t end
		end
		lessonState = {
			active = true,
			stage = stage,
			stepIdx = stepIdx,
			seqStep = 1,
			targets = targetsCopy,
			movesMade = 0,
			stepSolved = false,
			completed = false,
			busy = false,
			feedback = step.explain or stage.intro,
		}
		boardView.clearArrow()
		boardView.clearHintHighlight()
		boardView.clearMoveBadge()
		boardView.clearAnnotations()
		boardView.clearCueSquares()
		boardView.clearPlanArrows()
		if #targetsCopy > 0 then
			boardView.setTargets(targetsCopy)
		else
			boardView.clearTargets()
		end
		-- Auto-play setupMove (e.g. Black double pawn dash right before en passant!)
		if step.setupMove then
			local sm = Engine.matchUCI(pos, step.setupMove)
			if sm then
				commitMove(sm, true)
			end
		else
			syncBoard()
		end
		-- On Step 1 of Piece movement stages, show visual helpful guide arrow on first move
		if stepIdx == 1 and step.kind == "targets" and step.hintArrow then
			local f = Engine.parseSquare(step.hintArrow:sub(1, 2))
			local t = Engine.parseSquare(step.hintArrow:sub(3, 4))
			if f and t then boardView.setPlanArrows({ { from = f, to = t } }) end
		end
		notify(string.format("%s (%d/%d): %s", stage.title, stepIdx, #stage.steps, step.goal))
		return true
	end

	function app.startLesson(idOrIdx, stepIdx)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Lessons disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(true)
		local stage = Engine.Lessons.get(idOrIdx or 1)
		if not stage then
			notify("Lesson not found: " .. tostring(idOrIdx))
			return false
		end
		clearTrainingModes()
		if activeTab ~= "learn" then
			app.setTab("learn")
		end
		return loadLessonStep(stage, stepIdx or 1)
	end

	function app.nextLessonStep()
		if not lessonState or not lessonState.active then return false end
		local st = lessonState.stage
		if lessonState.stepIdx < #st.steps then
			return loadLessonStep(st, lessonState.stepIdx + 1)
		end
		local nextOrder = (st.order % Engine.Lessons.count()) + 1
		return app.startLesson(nextOrder, 1)
	end

	function app.showLessonHint()
		if not lessonState or not lessonState.active then return false end
		local step = lessonState.stage.steps[lessonState.stepIdx]
		if not step then return false end
		local arrowStr = step.hintArrow
		if step.kind == "sequence" and step.line and step.line[lessonState.seqStep] then
			arrowStr = step.line[lessonState.seqStep]
		end
		if arrowStr and #arrowStr >= 4 then
			local f = Engine.parseSquare(arrowStr:sub(1, 2))
			local t = Engine.parseSquare(arrowStr:sub(3, 4))
			if f and t then
				boardView.setArrow(f, t, currentTheme.accent)
				notify("Lesson Hint: Try " .. arrowStr:sub(1, 2) .. " -> " .. arrowStr:sub(3, 4))
				return true
			end
		elseif step.hintSquare then
			local s = Engine.parseSquare(step.hintSquare)
			if s then
				boardView.setHintHighlight(s)
				notify("Lesson Hint: Look at the piece on " .. step.hintSquare)
				return true
			end
		end
		return false
	end

	makeRoundButton(lControls, "Hint", UDim2.fromScale(1, 1), nil, app.showLessonHint)
	makeRoundButton(lControls, "Reset Step", UDim2.fromScale(1, 1), nil, function()
		if lessonState and lessonState.active then
			loadLessonStep(lessonState.stage, lessonState.stepIdx)
		end
	end)
	makeRoundButton(lControls, "Next ->", UDim2.fromScale(1, 1), nil, app.nextLessonStep)
	makeRoundButton(lControls, "<- Prev", UDim2.fromScale(1, 1), nil, function()
		if lessonState and lessonState.active then
			if lessonState.stepIdx > 1 then
				loadLessonStep(lessonState.stage, lessonState.stepIdx - 1)
			else
				local prevOrd = ((lessonState.stage.order - 2) % Engine.Lessons.count()) + 1
				app.startLesson(prevOrd, 1)
			end
		end
	end)
	makeRoundButton(lControls, "All Stages", UDim2.fromScale(1, 1), nil, function()
		clearTrainingModes()
		syncBoard()
		notify("Choose any Learn Chess stage")
	end)
	makeRoundButton(lControls, "? Welcome", UDim2.fromScale(1, 1), nil, app.showWelcome)

	refreshLearnUI = function()
		local stages = Engine.Lessons.list()
		local mastered = 0
		for _, st in ipairs(stages) do
			if learnProgress[st.id] then mastered = mastered + 1 end
		end
		learnHeader.Text = string.format("Learn Chess · %d / %d Mastered", mastered, #stages)

		if lessonState and lessonState.active then
			learnBrowserBox.Visible = false
			learnActiveBox.Visible = true
			local st = lessonState.stage
			local step = st.steps[lessonState.stepIdx]
			lStageTitle.Text = string.format("%d. %s · Step %d/%d", st.order, st.title, lessonState.stepIdx, #st.steps)
			lGoalLabel.Text = step and step.goal or ""
			lFeedbackLabel.Text = (lessonState.feedback or "") .. "\n\nIntro: " .. (st.intro or "")
			return
		end

		learnBrowserBox.Visible = true
		learnActiveBox.Visible = false
		for id, u in pairs(unitBtns) do
			local on = (id == selectedLearnUnit)
			u.btn.BackgroundColor3 = Win.color3(on and currentTheme.accent or currentTheme.surfaceBg)
			u.stroke.Color = Win.color3(on and currentTheme.accent or currentTheme.border)
		end
		for i = 1, #learnRows do
			learnRows[i]:Destroy()
		end
		learnRows = {}
		local filtered = Engine.Lessons.byUnit(selectedLearnUnit)
		for idx, st in ipairs(filtered) do
			local done = learnProgress[st.id] == true
			local row = Instance.new("TextButton")
			row.Size = UDim2.new(1, -6, 0, 40)
			row.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
			row.BorderSizePixel = 0
			row.Text = ""
			row.LayoutOrder = idx
			row.Parent = learnScroll
			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0, 6)
			rc.Parent = row
			local rs = Instance.new("UIStroke")
			rs.Color = Win.color3(done and { 95, 190, 95 } or currentTheme.border)
			rs.Thickness = 1
			rs.Parent = row

			local badge = Instance.new("TextLabel")
			badge.Size = UDim2.fromOffset(30, 24)
			badge.Position = UDim2.fromOffset(6, 8)
			badge.BackgroundColor3 = Win.color3(done and { 60, 150, 82 } or currentTheme.panelBg)
			badge.BorderSizePixel = 0
			badge.Font = Enum.Font.GothamBold
			badge.TextSize = 11
			badge.TextColor3 = Win.color3(currentTheme.text)
			badge.Text = done and "✓" or tostring(st.order)
			badge.Parent = row
			local bc2 = Instance.new("UICorner")
			bc2.CornerRadius = UDim.new(0, 5)
			bc2.Parent = badge

			local tLbl = Instance.new("TextLabel")
			tLbl.Size = UDim2.new(1, -46, 0, 18)
			tLbl.Position = UDim2.fromOffset(42, 4)
			tLbl.BackgroundTransparency = 1
			tLbl.Font = Enum.Font.GothamBold
			tLbl.TextSize = 11
			tLbl.TextXAlignment = Enum.TextXAlignment.Left
			tLbl.TextColor3 = Win.color3(currentTheme.text)
			tLbl.Text = st.title .. " (" .. tostring(#st.steps) .. " steps)"
			tLbl.Parent = row

			local sLbl = Instance.new("TextLabel")
			sLbl.Size = UDim2.new(1, -46, 0, 14)
			sLbl.Position = UDim2.fromOffset(42, 22)
			sLbl.BackgroundTransparency = 1
			sLbl.Font = Enum.Font.Gotham
			sLbl.TextSize = 10
			sLbl.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
			sLbl.TextXAlignment = Enum.TextXAlignment.Left
			sLbl.TextColor3 = Win.color3(currentTheme.mutedText)
			sLbl.Text = st.subtitle
			sLbl.Parent = row

			row.MouseButton1Click:Connect(function()
				app.startLesson(st.id, 1)
			end)
			learnRows[#learnRows + 1] = row
		end
	end

	-- =========================================================================
	-- ANTI-ROTE OPENING REPERTOIRE & SRS TAB UI
	-- =========================================================================
	local repDueBtn, repModeBar, repCatalogScroll, repWorkBox, repCoachText, repCtrlGrid
	local repModeBtns, repCatalogRows = {}, {}
	do
		repDueBtn = makeRoundButton(openingsPanel, "Due Today: 0", UDim2.new(0.56, -4, 0, 24), UDim2.fromOffset(0, 0), function()
			app.startNextDueOpening()
		end)
		repDueBtn.Font = Enum.Font.GothamBold
		makeRoundButton(openingsPanel, "All 10 Courses", UDim2.new(0.44, 0, 0, 24), UDim2.new(0.56, 4, 0, 0), function()
			if repState then repState.showCatalog = not repState.showCatalog
			else clearTrainingModes() end
			refreshOpeningsUI()
		end)

		repModeBar = Instance.new("Frame")
		repModeBar.Size = UDim2.new(1, 0, 0, 22)
		repModeBar.Position = UDim2.fromOffset(0, 28)
		repModeBar.BackgroundTransparency = 1
		repModeBar.Visible = false
		repModeBar.Parent = openingsPanel
		local repModeGrid = Instance.new("UIGridLayout")
		repModeGrid.CellSize = UDim2.new(0.24, 0, 1, 0)
		repModeGrid.CellPadding = UDim2.new(0.013, 0, 0, 0)
		repModeGrid.Parent = repModeBar
		for _, rm in ipairs({
			{ id = "blueprint", label = "Blueprint" },
			{ id = "tour",      label = "Tour" },
			{ id = "drill",     label = "Drill SRS" },
			{ id = "spar",      label = "Spar Bot" },
		}) do
			local b, st = makeRoundButton(repModeBar, rm.label, UDim2.fromScale(1, 1), nil, function()
				if not repState then return end
				if rm.id == "spar" then
					app.sparCurrentOpening()
				else
					app.startOpeningCourse(repState.course.id, rm.id, repState.activeLine and repState.activeLine.id)
				end
			end)
			b.TextSize = 10
			repModeBtns[rm.id] = { btn = b, stroke = st }
		end

		repCatalogScroll = Instance.new("ScrollingFrame")
		repCatalogScroll.Name = "OpeningCatalog"
		repCatalogScroll.Size = UDim2.new(1, 0, 1, -30)
		repCatalogScroll.Position = UDim2.fromOffset(0, 28)
		repCatalogScroll.BackgroundTransparency = 1
		repCatalogScroll.BorderSizePixel = 0
		repCatalogScroll.ScrollBarThickness = 5
		repCatalogScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		repCatalogScroll.CanvasSize = UDim2.fromOffset(0, 0)
		repCatalogScroll.Parent = openingsPanel
		local repCatalogLayout = Instance.new("UIListLayout")
		repCatalogLayout.Padding = UDim.new(0, 5)
		repCatalogLayout.SortOrder = Enum.SortOrder.LayoutOrder
		repCatalogLayout.Parent = repCatalogScroll

		repWorkBox = Instance.new("Frame")
		repWorkBox.Size = UDim2.new(1, 0, 1, -54)
		repWorkBox.Position = UDim2.fromOffset(0, 54)
		repWorkBox.BackgroundTransparency = 1
		repWorkBox.Visible = false
		repWorkBox.Parent = openingsPanel

		local repCoachCard = Instance.new("ScrollingFrame")
		repCoachCard.Size = UDim2.new(1, 0, 1, -66)
		repCoachCard.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		repCoachCard.BorderSizePixel = 0
		repCoachCard.ScrollBarThickness = 4
		repCoachCard.AutomaticCanvasSize = Enum.AutomaticSize.Y
		repCoachCard.CanvasSize = UDim2.fromOffset(0, 0)
		repCoachCard.Parent = repWorkBox
		local rcc = Instance.new("UICorner")
		rcc.CornerRadius = UDim.new(0, 8)
		rcc.Parent = repCoachCard
		local rcs = Instance.new("UIStroke")
		rcs.Color = Win.color3(currentTheme.border)
		rcs.Thickness = 1
		rcs.Parent = repCoachCard
		regSurface(repCoachCard, rcs)

		repCoachText = Instance.new("TextLabel")
		repCoachText.Size = UDim2.new(1, -14, 0, 0)
		repCoachText.Position = UDim2.fromOffset(7, 7)
		repCoachText.AutomaticSize = Enum.AutomaticSize.Y
		repCoachText.BackgroundTransparency = 1
		repCoachText.Font = Enum.Font.Gotham
		repCoachText.TextSize = 11
		repCoachText.TextWrapped = true
		repCoachText.TextXAlignment = Enum.TextXAlignment.Left
		repCoachText.TextYAlignment = Enum.TextYAlignment.Top
		repCoachText.TextColor3 = Win.color3(currentTheme.text)
		repCoachText.Text = ""
		repCoachText.Parent = repCoachCard
		regText(repCoachText)

		repCtrlGrid = Instance.new("Frame")
		repCtrlGrid.Size = UDim2.new(1, 0, 0, 60)
		repCtrlGrid.Position = UDim2.new(0, 0, 1, -60)
		repCtrlGrid.BackgroundTransparency = 1
		repCtrlGrid.Parent = repWorkBox
		local rcg = Instance.new("UIGridLayout")
		rcg.CellSize = UDim2.new(0.32, 0, 0, 27)
		rcg.CellPadding = UDim2.new(0.02, 0, 0, 5)
		rcg.Parent = repCtrlGrid
	end

	local function buildOpeningCueBoardOverlay(course)
		if not course or not course.blueprint then return end
		boardView.clearCueSquares()
		boardView.clearPlanArrows()
		if course.blueprint.cueSquares then
			boardView.setCueSquares(course.blueprint.cueSquares, { 242, 184, 62 })
		end
		if course.blueprint.cueArrows then
			boardView.setPlanArrows(course.blueprint.cueArrows)
		end
	end

	local function advanceRepertoireOpponent(fromAuto)
		if not repState or not repState.active or repState.mode ~= "drill" or repState.finished then return end
		local playerSide = repState.course.side
		if pos.side == playerSide then
			-- Reached a player turn: display the semantic cue!
			local expNode = repState.activeLine and repState.activeLine.moves[repState.plyIdx]
			if not expNode then
				-- Check if tree has any child for player
				local treeChildKey = repState.treeNode and repState.treeNode.childOrder and repState.treeNode.childOrder[1]
				if not treeChildKey then
					repState.finished = true
					local lineId = repState.activeLine and repState.activeLine.id or repState.course.id
					local card = Engine.Repertoire.recordResult(repertoireSRS, lineId, repState.cleanSolve)
					vault.setSetting("repertoireSRS", repertoireSRS)
					if (card.level or 0) >= 3 then
						botPrefs.syncAchievements({ openingMastered = true }, notify)
					end
					playSound("gameover")
					repState.feedback = string.format("Branch Complete! SRS Level %d (Streak %d).\nTry another opponent branch or click 'Spar Bot' to play out the middlegame!", card.level or 1, card.streak or 0)
					syncBoard()
					notify(string.format("Branch Complete! SRS Lv %d", card.level or 1))
					return
				end
			else
				repState.hintTier = 0
				repState.feedback = (repState.lastOppNote and (repState.lastOppNote .. "\n\n") or "")
					.. "GOAL: " .. (expNode.cue or "Find the plan-driven move.")
				syncBoard()
			end
			return
		end

		-- Opponent's turn in Drill: follow activeLine (or branch randomly if in multi-branch)
		local nextSpec = repState.activeLine and repState.activeLine.moves[repState.plyIdx]
		if not nextSpec then
			repState.finished = true
			local lineId = repState.activeLine and repState.activeLine.id or repState.course.id
			local card = Engine.Repertoire.recordResult(repertoireSRS, lineId, repState.cleanSolve)
			vault.setSetting("repertoireSRS", repertoireSRS)
			playSound("gameover")
			repState.feedback = string.format("Branch Complete! SRS Level %d (Streak %d).\nReady to Spar vs Bot or review next due line!", card.level or 1, card.streak or 0)
			syncBoard()
			notify(string.format("Branch Complete! SRS Lv %d", card.level or 1))
			return
		end

		local m = Engine.matchUCI(pos, nextSpec.uci)
		if not m then return end
		repState.busy = true
		local function doOpp()
			if not app.alive or not repState or not repState.active then return end
			repState.busy = false
			if repState.treeNode and repState.treeNode.children and repState.treeNode.children[nextSpec.uci] then
				repState.treeNode = repState.treeNode.children[nextSpec.uci]
			end
			repState.plyIdx = repState.plyIdx + 1
			repState.lastOppNote = nextSpec.plan and ("Opponent: " .. nextSpec.plan) or nil
			commitMove(m, true)
			advanceRepertoireOpponent(true)
		end
		if fromAuto and type(task) == "table" and type(task.wait) == "function" then
			spawnTask(function()
				waitFrame(0.18)
				doOpp()
			end)
		else
			doOpp()
		end
	end

	function app.startOpeningCourse(courseIdOrIdx, mode, lineId)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Opening Trainer disabled during live 2P Relay")
			return false
		end
		app.dismissWelcome(true)
		local course = Engine.Repertoire.get(courseIdOrIdx or 1)
		if not course then
			notify("Opening course not found: " .. tostring(courseIdOrIdx))
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()

		local chosenLine = course.lines[1]
		if lineId then
			for _, ln in ipairs(course.lines) do
				if ln.id == lineId then chosenLine = ln break end
			end
		elseif mode == "drill" then
			-- Pick a due branch line first (anti-rote varied opponent replies!), else cycle randomly
			local due = Engine.Repertoire.dueLines(repertoireSRS, os.time(), course.id)
			if #due > 0 then
				chosenLine = due[1].line
			elseif #course.lines > 1 then
				chosenLine = course.lines[math.random(1, #course.lines)]
			end
		end

		local tree = Engine.Repertoire.buildTree(course)
		local chosenMode = mode or "blueprint"
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		flipped = (course.side == Engine.BLACK)

		repState = {
			active = true,
			course = course,
			mode = chosenMode,
			tree = tree,
			treeNode = tree,
			activeLine = chosenLine,
			plyIdx = 1,
			tourIdx = 0,
			hintTier = 0,
			cleanSolve = true,
			finished = false,
			busy = false,
			showCatalog = false,
			feedback = "",
			lastOppNote = nil,
		}
		if activeTab ~= "openings" then
			app.setTab("openings")
		end
		boardView.clearArrow()
		boardView.clearHintHighlight()
		boardView.clearMoveBadge()
		boardView.clearAnnotations()

		if chosenMode == "blueprint" then
			-- Load the signature tabiya position so the learner immediately sees the structure + plan arrows!
			if course.blueprint and course.blueprint.tabiya then
				for tok in course.blueprint.tabiya:gmatch("%S+") do
					local m = Engine.matchUCI(pos, tok)
					if m then commitMove(m, true) end
				end
			end
			buildOpeningCueBoardOverlay(course)
			repState.feedback = "Read the 5 Strategic Questions below BEFORE drilling!"
			syncBoard()
			notify("Blueprint: " .. course.name)
		elseif chosenMode == "tour" then
			repState.tourIdx = 0
			repState.feedback = "Guided Tour (" .. chosenLine.name .. "): Step through with Next -> to learn every idea!"
			syncBoard()
			notify("Tour: " .. chosenLine.name)
		else
			repState.feedback = "Concept Drill: " .. chosenLine.name
			syncBoard()
			advanceRepertoireOpponent(false)
		end
		return true
	end

	function app.startNextDueOpening()
		local due = Engine.Repertoire.dueLines(repertoireSRS, os.time())
		if #due > 0 then
			return app.startOpeningCourse(due[1].course.id, "drill", due[1].line.id)
		end
		return app.startOpeningCourse(1, "drill")
	end

	function app.showOpeningHint()
		if not repState or not repState.active or repState.mode ~= "drill" or repState.finished then return false end
		local mv = repState.activeLine and repState.activeLine.moves[repState.plyIdx]
		if not mv then return false end
		repState.hintTier = math.min(3, (repState.hintTier or 0) + 1)
		if repState.hintTier == 1 then
			repState.feedback = "HINT (Tier 1 Concept): " .. (mv.hint or mv.cue or "Think about the strategic goal!")
			refreshOpeningsUI()
			notify("Hint 1/3: Concept clue shown")
		elseif repState.hintTier == 2 then
			local f = Engine.parseSquare(mv.uci:sub(1, 2))
			if f then boardView.setHintHighlight(f) end
			repState.feedback = string.format("HINT (Tier 2 Piece): Move the highlighted piece on %s. (%s)", mv.uci:sub(1, 2), mv.hint or "")
			refreshOpeningsUI()
			notify("Hint 2/3: Piece square " .. mv.uci:sub(1, 2))
		else
			repState.cleanSolve = false
			local f = Engine.parseSquare(mv.uci:sub(1, 2))
			local t = Engine.parseSquare(mv.uci:sub(3, 4))
			if f and t then boardView.setArrow(f, t, currentTheme.accent) end
			repState.feedback = "HINT (Tier 3 Reveal): Play " .. mv.uci .. " — " .. (mv.plan or "")
			refreshOpeningsUI()
			notify("Hint 3/3: Arrow revealed")
		end
		return true
	end

	function app.stepOpeningTour(delta)
		if not repState or not repState.active or repState.mode ~= "tour" then return false end
		local mvs = repState.activeLine.moves
		local nextIdx = math.max(0, math.min(#mvs, (repState.tourIdx or 0) + delta))
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		for i = 1, nextIdx do
			local m = Engine.matchUCI(pos, mvs[i].uci)
			if m then commitMove(m, true) end
		end
		repState.tourIdx = nextIdx
		boardView.clearArrow()
		if nextIdx == 0 then
			repState.feedback = "Start of " .. repState.activeLine.name .. ". Press Next -> to walk through each plan!"
		else
			local curMv = mvs[nextIdx]
			repState.feedback = string.format("Ply %d (%s): %s", nextIdx, sanLog[nextIdx] or curMv.uci, curMv.plan or curMv.cue or "")
			if curMv.uci and #curMv.uci >= 4 then
				local f = Engine.parseSquare(curMv.uci:sub(1, 2))
				local t = Engine.parseSquare(curMv.uci:sub(3, 4))
				if f and t then boardView.setArrow(f, t, currentTheme.accent) end
			end
		end
		syncBoard()
		return true
	end

	function app.sparCurrentOpening()
		if not repState or not repState.active then return false end
		local uciParts = {}
		for _, m in ipairs(historyMoves) do
			uciParts[#uciParts + 1] = Engine.toUCI(m)
		end
		if #uciParts == 0 and repState.activeLine then
			for _, mv in ipairs(repState.activeLine.moves) do
				uciParts[#uciParts + 1] = mv.uci
			end
		end
		local label = repState.course.eco .. " " .. (repState.activeLine and repState.activeLine.name or repState.course.name)
		local playSide = repState.course.side
		app.setTab("play")
		return app.startOpeningPractice(table.concat(uciParts, " "), label, playSide)
	end

	local repBtn1 = makeRoundButton(repCtrlGrid, "Hint (1-3)", UDim2.fromScale(1, 1), nil, function()
		if not repState then return end
		if repState.mode == "tour" then app.stepOpeningTour(-1)
		elseif repState.mode == "blueprint" then buildOpeningCueBoardOverlay(repState.course); notify("Highlighted key breaks & squares!")
		else app.showOpeningHint() end
	end)
	local repBtn2 = makeRoundButton(repCtrlGrid, "Next Branch", UDim2.fromScale(1, 1), nil, function()
		if not repState then return end
		if repState.mode == "tour" then
			app.stepOpeningTour(1)
		else
			local lines = repState.course.lines
			local curIdx = 1
			for i, ln in ipairs(lines) do if repState.activeLine and ln.id == repState.activeLine.id then curIdx = i break end end
			local nextLn = lines[(curIdx % #lines) + 1]
			app.startOpeningCourse(repState.course.id, (repState.mode == "blueprint") and "drill" or repState.mode, nextLn.id)
		end
	end)
	local repBtn3 = makeRoundButton(repCtrlGrid, "Spar vs Bot", UDim2.fromScale(1, 1), nil, app.sparCurrentOpening)
	local repBtn4 = makeRoundButton(repCtrlGrid, "Blueprint", UDim2.fromScale(1, 1), nil, function()
		if repState then app.startOpeningCourse(repState.course.id, "blueprint", repState.activeLine and repState.activeLine.id) end
	end)
	local repBtn5 = makeRoundButton(repCtrlGrid, "Start Drill", UDim2.fromScale(1, 1), nil, function()
		if repState then app.startOpeningCourse(repState.course.id, "drill", repState.activeLine and repState.activeLine.id) end
	end)
	local repBtn6 = makeRoundButton(repCtrlGrid, "Due Next", UDim2.fromScale(1, 1), nil, app.startNextDueOpening)

	refreshOpeningsUI = function()
		local due = Engine.Repertoire.dueLines(repertoireSRS, os.time())
		repDueBtn.Text = string.format("Due Review: %d lines", #due)
		local showCatalog = (not repState) or (not repState.active) or (repState.showCatalog == true)
		if showCatalog then
			repModeBar.Visible = false
			repWorkBox.Visible = false
			repCatalogScroll.Visible = true
			for i = 1, #repCatalogRows do repCatalogRows[i]:Destroy() end
			repCatalogRows = {}
			for idx, c in ipairs(Engine.Repertoire.list()) do
				local mastered, _, total = Engine.Repertoire.courseMastery(repertoireSRS, c.id)
				local sideTag = (c.side == Engine.WHITE) and "W" or "B"
				local row = Instance.new("TextButton")
				row.Size = UDim2.new(1, -6, 0, 48)
				row.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
				row.BorderSizePixel = 0
				row.Text = ""
				row.LayoutOrder = idx
				row.Parent = repCatalogScroll
				local rc = Instance.new("UICorner")
				rc.CornerRadius = UDim.new(0, 6)
				rc.Parent = row
				local rs = Instance.new("UIStroke")
				rs.Color = Win.color3(currentTheme.border)
				rs.Thickness = 1
				rs.Parent = row

				local badge = Instance.new("TextLabel")
				badge.Size = UDim2.fromOffset(26, 26)
				badge.Position = UDim2.fromOffset(6, 11)
				badge.BackgroundColor3 = (c.side == Engine.WHITE) and Color3.fromRGB(236, 240, 246) or Color3.fromRGB(36, 40, 48)
				badge.BorderSizePixel = 0
				badge.Font = Enum.Font.GothamBlack
				badge.TextSize = 11
				badge.TextColor3 = (c.side == Engine.WHITE) and Color3.fromRGB(24, 28, 36) or Color3.fromRGB(240, 244, 250)
				badge.Text = sideTag
				badge.Parent = row
				local bc3 = Instance.new("UICorner")
				bc3.CornerRadius = UDim.new(0, 5)
				bc3.Parent = badge

				local tLbl = Instance.new("TextLabel")
				tLbl.Size = UDim2.new(1, -42, 0, 18)
				tLbl.Position = UDim2.fromOffset(38, 4)
				tLbl.BackgroundTransparency = 1
				tLbl.Font = Enum.Font.GothamBold
				tLbl.TextSize = 11
				tLbl.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
				tLbl.TextXAlignment = Enum.TextXAlignment.Left
				tLbl.TextColor3 = Win.color3(currentTheme.text)
				tLbl.Text = string.format("%s · %s (%d/%d Lv3+)", c.eco, c.name, mastered, total)
				tLbl.Parent = row

				local sLbl = Instance.new("TextLabel")
				sLbl.Size = UDim2.new(1, -42, 0, 22)
				sLbl.Position = UDim2.fromOffset(38, 22)
				sLbl.BackgroundTransparency = 1
				sLbl.Font = Enum.Font.Gotham
				sLbl.TextSize = 10
				sLbl.TextWrapped = true
				sLbl.TextXAlignment = Enum.TextXAlignment.Left
				sLbl.TextColor3 = Win.color3(currentTheme.mutedText)
				sLbl.Text = c.tag .. " — " .. tostring(#c.lines) .. " branches"
				sLbl.Parent = row

				row.MouseButton1Click:Connect(function()
					app.startOpeningCourse(c.id, "blueprint")
				end)
				repCatalogRows[#repCatalogRows + 1] = row
			end
			return
		end

		repCatalogScroll.Visible = false
		repModeBar.Visible = true
		repWorkBox.Visible = true
		for id, entry in pairs(repModeBtns) do
			local on = (id == repState.mode)
			entry.btn.BackgroundColor3 = Win.color3(on and currentTheme.accent or currentTheme.surfaceBg)
			entry.stroke.Color = Win.color3(on and currentTheme.accent or currentTheme.border)
		end

		local c = repState.course
		local bp = c.blueprint
		if repState.mode == "blueprint" then
			repBtn1.Text = "Plan Arrows"
			repBtn2.Text = "Tour Line"
			repCoachText.Text = string.format(
				"%s (%s)\n%s\n\n1. PAWN BREAKS: %s\n\n2. KING SAFETY: %s\n\n3. BEST PIECE: %s\n\n4. MIDDLEGAME PLAN: %s\n\n5. WATCH OUT: %s",
				c.name, c.eco, c.summary,
				bp.pawnStructure, bp.kingSafety, bp.bestPiece, bp.middlegamePlan, bp.watchOut
			)
		elseif repState.mode == "tour" then
			repBtn1.Text = "<- Prev"
			repBtn2.Text = "Next ->"
			local ln = repState.activeLine
			repCoachText.Text = string.format(
				"GUIDED TOUR: %s\nBranch %s (%d plies)\n\n%s\n\nTip: Switch to 'Drill SRS' once you understand WHY each move is played!",
				c.name, ln.name, #ln.moves, repState.feedback or ""
			)
		else
			repBtn1.Text = "Hint (1-3)"
			repBtn2.Text = "Next Branch"
			local ln = repState.activeLine
			local card = Engine.Repertoire.getCard(repertoireSRS, ln.id)
			repCoachText.Text = string.format(
				"CONCEPT DRILL · %s\nBranch: %s (SRS Lv %d · Streak %d)\n\n%s",
				c.eco, ln.name, card.level or 0, card.streak or 0, repState.feedback or ""
			)
		end
	end

	-- =========================================================================
	-- TRAIN TAB UI (Puzzles, Rush, Endgames, Coord Drill, Blindfold)
	-- =========================================================================
	local trainStatsLabel, trainScroll
	botPrefs.trainStatusFilter, botPrefs.trainRatingFilter = "All", "All"
	local trainRows = {}
	local showHintArrow
	do
		local trainTopRow = Instance.new("Frame")
		trainTopRow.Name = "TrainingActions"
		trainTopRow.Size = UDim2.new(1, 0, 0, 171)
		trainTopRow.BackgroundTransparency = 1
		trainTopRow.Parent = trainPanel
		local trainTopGrid = Instance.new("UIGridLayout")
		trainTopGrid.CellSize = UDim2.new(0.49, 0, 0, 25)
		trainTopGrid.CellPadding = UDim2.new(0.02, 0, 0, 3)
		trainTopGrid.SortOrder = Enum.SortOrder.LayoutOrder
		trainTopGrid.Parent = trainTopRow

		trainStatsLabel = Instance.new("TextLabel")
		trainStatsLabel.Name = "TrainingProgress"
		trainStatsLabel.Size = UDim2.new(1, 0, 0, 32)
		trainStatsLabel.Position = UDim2.fromOffset(0, 173)
		trainStatsLabel.TextWrapped = true
		trainStatsLabel.BackgroundTransparency = 1
		trainStatsLabel.Font = Enum.Font.GothamBold
		trainStatsLabel.TextSize = 11
		trainStatsLabel.TextXAlignment = Enum.TextXAlignment.Left
		trainStatsLabel.TextColor3 = Win.color3(currentTheme.accent)
		trainStatsLabel.Text = "Rating 1200 · Daily 0 · Rush Best 0 · Coord Best 0"
		trainStatsLabel.Parent = trainPanel
		regAccent(trainStatsLabel)

		local filterRow = Instance.new("Frame")
		filterRow.Name = "TrainingFilters"
		filterRow.Size = UDim2.new(1, 0, 0, 28)
		filterRow.Position = UDim2.fromOffset(0, 208)
		filterRow.BackgroundTransparency = 1
		filterRow.Parent = trainPanel
		tabButtons._layout.trainingActions = trainTopRow
		tabButtons._layout.trainingGrid = trainTopGrid
		tabButtons._layout.trainingProgress = trainStatsLabel
		tabButtons._layout.trainingFilters = filterRow
		botPrefs.trainStatusButton = makeRoundButton(filterRow, "Status: All", UDim2.new(0.38, 0, 1, 0), UDim2.fromScale(0, 0), function()
			local nextFilter = ({ All = "Unsolved", Unsolved = "Retry", Retry = "Solved", Solved = "All" })[botPrefs.trainStatusFilter]
			app.setTrainingFilters(nextFilter, botPrefs.trainRatingFilter)
		end)
		botPrefs.trainStatusButton.Name = "StatusFilter"
		botPrefs.trainRatingButton = makeRoundButton(filterRow, "Rating: All", UDim2.new(0.38, 0, 1, 0), UDim2.fromScale(0.39, 0), function()
			local nextFilter = ({ All = "Under 1200", ["Under 1200"] = "1200-1599", ["1200-1599"] = "1600+", ["1600+"] = "All" })[botPrefs.trainRatingFilter]
			app.setTrainingFilters(botPrefs.trainStatusFilter, nextFilter)
		end)
		botPrefs.trainRatingButton.Name = "RatingFilter"
		local trainHint = makeRoundButton(filterRow, "Hint", UDim2.new(0.22, 0, 1, 0), UDim2.fromScale(0.78, 0), function()
			if showHintArrow then showHintArrow() end
		end)
		trainHint.Name = "TrainingHint"

		trainScroll = Instance.new("ScrollingFrame")
		trainScroll.Name = "TrainingCatalog"
		trainScroll.Size = UDim2.new(1, 0, 1, -240)
		trainScroll.Position = UDim2.fromOffset(0, 240)
		trainScroll.BackgroundTransparency = 1
		trainScroll.BorderSizePixel = 0
		trainScroll.ScrollBarThickness = 5
		trainScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		trainScroll.CanvasSize = UDim2.fromOffset(0, 0)
		trainScroll.Parent = trainPanel
		tabButtons._layout.trainingCatalog = trainScroll
		local trainListLayout = Instance.new("UIListLayout")
		trainListLayout.Padding = UDim.new(0, 4)
		trainListLayout.SortOrder = Enum.SortOrder.LayoutOrder
		trainListLayout.Parent = trainScroll

		local expanded, touchPortrait = false, false
		local advanced = {}
		local actions = {
			{ "Adaptive Puzzle", function() app.pickAdaptivePuzzle() end },
			{ "Daily Puzzle", function() app.startDailyPuzzle() end },
			{ "Puzzle Rush 3m", function() app.startPuzzleRush(180) end },
			{ "Next Puzzle", function() app.nextPuzzle() end },
			{ "Weakest Theme", function() app.practiceWeakestTheme() end },
			{ "Retry Misses", function() app.retryMissedPuzzle() end },
			{ "Continue Training", function() app.continueTraining() end },
			{ "Coord Drill 30s", function()
				if coordState and coordState.active then app.stopCoordDrill() else app.startCoordDrill(30) end
			end },
			{ "Gauntlet Ladder", function() app.startGauntletMatch() end },
			{ "Master Studies", function() app.startStudy(1) end },
			{ "Endgame Coach", function() app.endgameCoach() end },
			{ "Blindfold (B)", function() app.toggleBlindfold() end },
			{ "Threat Scan", function() app.toggleThreatScanner() end },
		}
		for i, action in ipairs(actions) do
			local button = makeRoundButton(trainTopRow, action[1], UDim2.fromScale(1, 1), nil, action[2])
			button.Name = "TrainingAction_" .. tostring(i)
			button.LayoutOrder = i
			if i > 7 then
				button.Visible = false
				advanced[#advanced + 1] = button
			end
		end
		local moreButton
		local function layoutTraining(isTouchPortrait)
			touchPortrait = isTouchPortrait == true
			local height = touchPortrait and 34 or 25
			local rows = math.ceil((8 + (expanded and #advanced or 0)) / 2)
			local gridHeight = rows * (height + 3) - 3
			trainTopGrid.CellSize = UDim2.new(0.49, 0, 0, height)
			trainTopRow.Size = UDim2.new(1, 0, 0, gridHeight)
			trainStatsLabel.Position = UDim2.fromOffset(0, gridHeight + 4)
			filterRow.Position = UDim2.fromOffset(0, gridHeight + 40)
			trainScroll.Position = UDim2.fromOffset(0, gridHeight + 72)
			trainScroll.Size = UDim2.new(1, 0, 1, -(gridHeight + 72))
		end
		moreButton = makeRoundButton(trainTopRow, "More tools +", UDim2.fromScale(1, 1), nil, function()
			expanded = not expanded
			for _, button in ipairs(advanced) do button.Visible = expanded end
			moreButton.Text = expanded and "Fewer tools −" or "More tools +"
			layoutTraining(touchPortrait)
		end)
		moreButton.Name = "TrainingMore"
		moreButton.LayoutOrder = #actions + 1
		tabButtons._layout.layoutTraining = layoutTraining
		layoutTraining(false)
	end

	botPrefs.matchesTrainingFilters = function(puzzle)
		local solved = botPrefs.solvedPuzzles[puzzle.id] == true
		local retry = botPrefs.retryPuzzles[puzzle.id] == true
		if botPrefs.trainStatusFilter == "Solved" and not solved then return false end
		if botPrefs.trainStatusFilter == "Unsolved" and solved then return false end
		if botPrefs.trainStatusFilter == "Retry" and not retry then return false end
		local rating = tonumber(puzzle.rating) or 0
		if botPrefs.trainRatingFilter == "Under 1200" and rating >= 1200 then return false end
		if botPrefs.trainRatingFilter == "1200-1599" and (rating < 1200 or rating >= 1600) then return false end
		if botPrefs.trainRatingFilter == "1600+" and rating < 1600 then return false end
		return true
	end

	function app.setTrainingFilters(status, rating)
		if isRelayFairPlayLocked() then return false end
		local validStatus = { All = true, Unsolved = true, Retry = true, Solved = true }
		local validRating = { All = true, ["Under 1200"] = true, ["1200-1599"] = true, ["1600+"] = true }
		if not validStatus[status] or not validRating[rating] then return false end
		botPrefs.trainStatusFilter, botPrefs.trainRatingFilter = status, rating
		if refreshTrainUI then refreshTrainUI() end
		return true
	end

	function app.getTrainingCatalog()
		if isRelayFairPlayLocked() then return {}, "fair-play-lock" end
		local result = {}
		for _, puzzle in ipairs(Engine.Puzzles.list()) do
			if botPrefs.matchesTrainingFilters(puzzle) then result[#result + 1] = puzzle.id end
		end
		return result
	end

	refreshTrainUI = function()
		if activeTab ~= "train" then return end
		botPrefs.trainStatusButton.Text = "Status: " .. botPrefs.trainStatusFilter
		botPrefs.trainRatingButton.Text = "Rating: " .. botPrefs.trainRatingFilter
		local unl, totA = Engine.Profile.unlockedCount(botPrefs.profile)
		local _, overallAcc = Engine.Trainer.summarizeThemeStats(botPrefs.themeStats)
		local solved = 0
		for _, puzzle in ipairs(Engine.Puzzles.list()) do
			if botPrefs.solvedPuzzles[puzzle.id] then solved = solved + 1 end
		end
		trainStatsLabel.Text = string.format(
			"Solved %d/%d · Rating %d · Accuracy %d%%\nDaily streak %d · Rush best %d · Badges %d/%d",
			solved, Engine.Puzzles.count(), puzzleRating, overallAcc, botPrefs.profile.dailyStreak or 0, puzzleRushBest, unl, totA
		)
		for i = 1, #trainRows do trainRows[i]:Destroy() end
		trainRows = {}
		local orderIdx = 0
		for _, eg in ipairs(Engine.Puzzles.listEndgames()) do
			if botPrefs.trainStatusFilter == "All" and botPrefs.trainRatingFilter == "All" then
			orderIdx = orderIdx + 1
			local b = makeRoundButton(trainScroll, string.format("[Endgame] %s — %s", eg.title, eg.goal), UDim2.new(1, -6, 0, 36), nil, function()
				app.startEndgameDrill(eg.id)
			end, true, true)
			b.TextSize = 10
			b.TextXAlignment = Enum.TextXAlignment.Left
			b.LayoutOrder = orderIdx
			trainRows[#trainRows + 1] = b
			end
		end
		for idx, pz in ipairs(Engine.Puzzles.list()) do
			if botPrefs.matchesTrainingFilters(pz) then
			orderIdx = orderIdx + 1
			local b = makeRoundButton(trainScroll, string.format("[%s #%d · %d] %s (%s)", botPrefs.solvedPuzzles[pz.id] and "Solved" or "Puzzle", idx, pz.rating, pz.title, pz.theme), UDim2.new(1, -6, 0, 36), nil, function()
				app.startPuzzle(pz.id)
			end, true, true)
			b.TextSize = 10
			b.TextXAlignment = Enum.TextXAlignment.Left
			b.LayoutOrder = orderIdx
			trainRows[#trainRows + 1] = b
			end
		end
		if orderIdx == 0 then
			local empty = makeRoundButton(trainScroll, "No puzzles match these filters", UDim2.new(1, -6, 0, 32), nil, nil, true, true)
			trainRows[#trainRows + 1] = empty
		end
	end

	-- =========================================================================
	-- REVIEW TAB UI (Live Multi-PV, Analyze Game, Mistakes, Vault & Themes)
	-- =========================================================================
	local revLiveBtn, revAnalyzeBtn, revMistakeBtn, revBlunderBtn, revInfoLabel
	local revThemeBtns = {}
	do
		local revBtnGrid = Instance.new("Frame")
		revBtnGrid.Size = UDim2.new(1, 0, 0, 114)
		revBtnGrid.BackgroundTransparency = 1
		revBtnGrid.Parent = reviewPanel
		local revGrid = Instance.new("UIGridLayout")
		revGrid.CellSize = UDim2.new(0.49, 0, 0, 24)
		revGrid.CellPadding = UDim2.new(0.02, 0, 0, 4)
		revGrid.Parent = revBtnGrid

		revLiveBtn = makeRoundButton(revBtnGrid, "Live Multi-PV: OFF", UDim2.fromScale(1, 1), nil, function() app.toggleAnalysis() end)
		revAnalyzeBtn = makeRoundButton(revBtnGrid, "Analyze Game", UDim2.fromScale(1, 1), nil, function() app.reviewGame() end)
		makeRoundButton(revBtnGrid, "<- Prev Key Move", UDim2.fromScale(1, 1), nil, function() app.stepError(-1) end)
		makeRoundButton(revBtnGrid, "Next Key Move ->", UDim2.fromScale(1, 1), nil, function() app.stepError(1) end)
		revMistakeBtn = makeRoundButton(revBtnGrid, "Fix Mistakes Drill", UDim2.fromScale(1, 1), nil, function() app.startMistakeDrills() end)
		makeRoundButton(revBtnGrid, "Annotated PGN", UDim2.fromScale(1, 1), nil, function()
			local apgn = app.exportAnnotatedPGN()
			notify("Exported Annotated PGN (" .. tostring(#apgn) .. " chars)")
			if refreshReviewTabUI then refreshReviewTabUI() end
		end)
		revBlunderBtn = makeRoundButton(revBtnGrid, "Blunder Guard", UDim2.fromScale(1, 1), nil, function() app.toggleBlunderGuard() end)
		makeRoundButton(revBtnGrid, "Save Game to Vault", UDim2.fromScale(1, 1), nil, function()
			local _, res = Engine.gameStatus(pos, repCounts)
			local ok = vault.recordGame({
				pgn = app.exportAnnotatedPGN(),
				result = res or "*",
				preset = currentPreset,
				fen = Engine.toFEN(pos),
			})
			notify(ok and ("Saved (" .. vault.backend .. ")") or "Save failed")
			refreshReviewTabUI()
		end)

		local revThemeRow = Instance.new("Frame")
		revThemeRow.Size = UDim2.new(1, 0, 0, 48)
		revThemeRow.Position = UDim2.fromOffset(0, 118)
		revThemeRow.BackgroundTransparency = 1
		revThemeRow.Parent = reviewPanel
		local revThemeGrid = Instance.new("UIGridLayout")
		revThemeGrid.CellSize = UDim2.new(0.19, 0, 0, 21)
		revThemeGrid.CellPadding = UDim2.new(0.01, 0, 0, 4)
		revThemeGrid.Parent = revThemeRow
		for _, th in ipairs(Mods.listThemes()) do
			local shortName = th.name:match("^%S+") or th.id
			local b, st = makeRoundButton(revThemeRow, shortName, UDim2.fromScale(1, 1), nil, function()
				app.setTheme(th.id)
			end)
			b.TextSize = 9
			revThemeBtns[th.id] = { btn = b, stroke = st }
		end

		local revInfoBox = Instance.new("ScrollingFrame")
		revInfoBox.Size = UDim2.new(1, 0, 1, -172)
		revInfoBox.Position = UDim2.fromOffset(0, 170)
		revInfoBox.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		revInfoBox.BorderSizePixel = 0
		revInfoBox.ScrollBarThickness = 4
		revInfoBox.AutomaticCanvasSize = Enum.AutomaticSize.Y
		revInfoBox.CanvasSize = UDim2.fromOffset(0, 0)
		revInfoBox.Parent = reviewPanel
		local ribc = Instance.new("UICorner")
		ribc.CornerRadius = UDim.new(0, 6)
		ribc.Parent = revInfoBox
		regSurface(revInfoBox, nil)

		revInfoLabel = Instance.new("TextLabel")
		revInfoLabel.Size = UDim2.new(1, -12, 0, 0)
		revInfoLabel.Position = UDim2.fromOffset(6, 6)
		revInfoLabel.AutomaticSize = Enum.AutomaticSize.Y
		revInfoLabel.BackgroundTransparency = 1
		revInfoLabel.Font = Enum.Font.Code
		revInfoLabel.TextSize = 11
		revInfoLabel.TextWrapped = true
		revInfoLabel.TextXAlignment = Enum.TextXAlignment.Left
		revInfoLabel.TextYAlignment = Enum.TextYAlignment.Top
		revInfoLabel.TextColor3 = Win.color3(currentTheme.text)
		revInfoLabel.Text = "Enable Live Multi-PV or click Analyze Game after finishing a game."
		revInfoLabel.Parent = revInfoBox
		regText(revInfoLabel)
	end

	refreshReviewTabUI = function()
		local locked = isRelayFairPlayLocked()
		revLiveBtn.Visible = not locked
		revAnalyzeBtn.Visible = not locked
		revMistakeBtn.Visible = not locked
		revBlunderBtn.Visible = not locked
		revLiveBtn.Text = locked and "Multi-PV [Lock]" or (analysisMode and "Multi-PV: ON" or "Multi-PV: OFF")
		for id, entry in pairs(revThemeBtns) do
			local on = (id == currentTheme.id)
			entry.btn.BackgroundColor3 = Win.color3(on and currentTheme.accent or currentTheme.surfaceBg)
			entry.stroke.Color = Win.color3(on and currentTheme.accent or currentTheme.border)
		end
		if locked then
			revInfoLabel.Text = "FAIR PLAY LOCK ACTIVE: Hints, Live Multi-PV, Eval Bar & Analyze Game are hidden and locked until your live match finishes!"
			return
		end
		local parts = {}
		local pRank = Engine.Profile.getTitle(botPrefs.profile.elo)
		local unlA, totA = Engine.Profile.unlockedCount(botPrefs.profile)
		local gSum = Engine.Gauntlet.summary(botPrefs.gauntlet)
		parts[#parts + 1] = string.format(
			"PROFILE: [%s] %s · %d Elo (Peak %d) · %dW-%dL-%dD · Badges %d/%d",
			pRank.code, pRank.name, botPrefs.profile.elo, botPrefs.profile.peakElo or botPrefs.profile.elo,
			botPrefs.profile.wins or 0, botPrefs.profile.losses or 0, botPrefs.profile.draws or 0, unlA, totA
		)
		parts[#parts + 1] = string.format(
			"GAUNTLET: %d/%d Cleared (%s) · Blunder Guard: %s",
			gSum.clearedCount, gSum.totalStages, gSum.crownEarned and "CROWN EARNED!" or gSum.current.name,
			botPrefs.blunderGuard and "ON" or "OFF"
		)
		if botPrefs.editor and botPrefs.editor.active then
			local okEd, errEd = Engine.Studies.validateEditor(botPrefs.editor)
			parts[#parts + 1] = string.format(
				"BOARD EDITOR ACTIVE: Click squares to place/toggle pieces · Turn: %s · Status: %s · Click 'Edit Board' or run 'Apply Editor FEN' in Ctrl+K to play!",
				(botPrefs.editor.side == Engine.WHITE) and "White" or "Black",
				okEd and "VALID FEN" or tostring(errEd)
			)
		elseif botPrefs.activeStudy and botPrefs.activeStudy.compiled then
			local comp = botPrefs.activeStudy.compiled
			local stPly = botPrefs.activeStudy.ply or 0
			local noteStr = comp.notes[stPly] or "(Step through moves with Left/Right or Ctrl+K Step Study)"
			parts[#parts + 1] = string.format("STUDY [%d/%d]: %s — %s", stPly, #comp.moves, comp.title, noteStr)
		end
		if analysisMode and analysisLineText ~= "" then
			parts[#parts + 1] = string.format("MULTI-PV TOP LINES (d%d/%d):\n%s", lastTelemetry.depth or 0, botPrefs.lastSeldepth or 0, analysisLineText)
		elseif reviewData then
			parts[#parts + 1] = string.format(
				"GAME REVIEW SUMMARY:\nWhite: %.1f%% acc | ACPL %.1f | Est. Elo %d\nBlack: %.1f%% acc | ACPL %.1f | Est. Elo %d\nClick any bar in EvalGraph above to jump to that move!",
				reviewData.white.accuracy, reviewData.white.acpl or 0, reviewData.white.perfElo,
				reviewData.black.accuracy, reviewData.black.acpl or 0, reviewData.black.perfElo
			)
		else
			parts[#parts + 1] = "Tip: Toggle 'Multi-PV', run 'Analyze Game', or open Ctrl+K for 10 Master Studies & Board Editor."
		end
		if botPrefs.lastCoachAdvice and botPrefs.lastCoachAdvice ~= "" then
			parts[#parts + 1] = "COACH ADVICE: " .. botPrefs.lastCoachAdvice
		end
		do
			local tRows, tAcc = Engine.Trainer.summarizeThemeStats(botPrefs.themeStats)
			if #tRows > 0 then
				local topT = {}
				for i = 1, math.min(4, #tRows) do
					topT[#topT + 1] = string.format("%s %d%% (%d/%d)", tRows[i].theme, tRows[i].accuracy, tRows[i].solved, tRows[i].attempts)
				end
				parts[#parts + 1] = string.format("TACTICAL RADAR (%d%% overall · weakest first): %s", tAcc, table.concat(topT, " · "))
			end
		end
		if not isRelayFairPlayLocked() then
			local repPos = Engine.Explorer.positionalReport(pos)
			if repPos then
				parts[#parts + 1] = string.format(
					"WDL ODDS: W %d%% · D %d%% · B %d%% | Mat %+d | Center %+d | Moves %d | Hanging %d",
					repPos.wdl.white, repPos.wdl.draw, repPos.wdl.black,
					math.floor(repPos.materialDiff / 100), repPos.centerDiff, repPos.legalMoves, repPos.hangingCount
				)
			end
			local threats = Engine.Explorer.findThreats(pos)
			if #threats > 0 then
				local tList = {}
				for i = 1, math.min(4, #threats) do
					tList[#tList + 1] = string.format("%s@%s (%s)", threats[i].pieceName, threats[i].squareName, threats[i].label)
				end
				parts[#parts + 1] = "THREAT SCAN: " .. table.concat(tList, " · ")
			end
			if #historyMoves <= 20 then
				local bookList = Engine.Explorer.explore(pos, 5)
				if #bookList > 0 then
					local eList = {}
					for i = 1, #bookList do
						eList[#eList + 1] = string.format("%s [%s] %s", bookList[i].san, bookList[i].tag, bookList[i].name)
					end
					parts[#parts + 1] = "OPENING EXPLORER:\n" .. table.concat(eList, "\n")
				end
			end
		end
		local savedGames = vault.listGames()
		if #savedGames > 0 then
			parts[#parts + 1] = "\nVAULT SAVED GAMES (" .. tostring(#savedGames) .. "):"
			for i = #savedGames, math.max(1, #savedGames - 4), -1 do
				local g = savedGames[i]
				parts[#parts + 1] = string.format("#%d %s (%s): %s", i, tostring(g.result or "*"), tostring(g.preset or "?"), (g.pgn or g.fen or ""):sub(1, 34))
			end
		end
		revInfoLabel.Text = table.concat(parts, "\n")
	end

	-- =========================================================================
	-- BOT, RELAY, LESSON & OPENING DRILL HANDLERS
	-- =========================================================================
	local startRelayPoller
	local onUserMove

	local function executeQueuedPremove()
		if not app.alive or not premovesEnabled or analysisMode or (puzzleState and puzzleState.active)
			or (mistakeDrill and mistakeDrill.active) or (coordState and coordState.active)
			or (lessonState and lessonState.active) or (repState and repState.active) or isGameEnded() then
			return false
		end
		local pm = boardView and boardView.getPremove()
		if not pm then return false end
		boardView.clearPremove()
		if humanSide ~= 0 and pos.side ~= humanSide then return false end
		local legal = Engine.legalMoves(pos)
		local matched = nil
		for i = 1, #legal do
			local m = legal[i]
			if m.from == pm.from and (m.to == pm.to or (m.flag == "c" and m.rfrom == pm.to)) then
				if not matched or m.promo == (pm.promo or Engine.P_QUEEN) then
					matched = m
				end
			end
		end
		if matched then
			notify("Executed premove " .. Engine.toSAN(pos, matched))
			onUserMove(matched)
			return true
		end
		notify("Premove cancelled (not legal)")
		return false
	end

	local function triggerBotMove(forcePlay)
		if not app.alive or botThinking or isGameEnded() or (puzzleState and puzzleState.active)
			or (mistakeDrill and mistakeDrill.active) or (coordState and coordState.active)
			or (lessonState and lessonState.active) or (repState and repState.active) then
			return false
		end
		if isRelayFairPlayLocked() then
			if forcePlay then notify("Fair Play: Bot play disabled during live 2P Relay") end
			return false
		end
		if analysisMode and not forcePlay then return false end
		if not forcePlay and (twoPlayerMode or pos.side == humanSide) then return false end

		searchToken = searchToken + 1
		local myToken = searchToken
		botThinking = true
		syncBoard()

		spawnTask(function()
			local best, score, nodes, depth = Engine.search(pos, {
				preset = currentPreset,
				weights = currentWeights,
				repCounts = repCounts,
				useBook = (useBook and not forcePlay and not endgameDrill),
				gambitBook = gambitBook or (currentWeights.id == "aggressive"),
			})
			if not app.alive or myToken ~= searchToken then return end
			botThinking = false
			lastTelemetry = { score = score or 0, depth = depth or 0, nodes = nodes or 0 }
			if best then
				local botCap = best.cap or 0
				local botPromo = (best.promo and best.promo ~= 0)
				local botCastle = (best.flag == "c")
				local san = commitMove(best)
				local stAfter = Engine.gameStatus(pos, repCounts)
				local dName = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])
				if stAfter ~= "checkmate" and stAfter ~= "stalemate" and stAfter ~= "insufficient" and stAfter ~= "threefold" and stAfter ~= "fifty-move" then
					local prevEval = botPrefs.prevBotScore
					botPrefs.prevBotScore = score or 0
					if prevEval and (score or 0) <= -240 and prevEval >= -40 and not botPrefs.muted then
						emitCoachReaction("bot_blunder", { ply = #historyMoves })
					end
					local op = Engine.detectOpening(historyMoves, startFEN)
					local opName = (op and op.name and op.name ~= "Starting Position") and op.name or nil
					local opChanged = (opName ~= nil and opName ~= botPrefs.lastOpeningName)
					if opName then botPrefs.lastOpeningName = opName end
					local banter = emitBotBanter("bot_move", {
						botScore = score or 0,
						prevBotScore = prevEval,
						isCheck = (stAfter == "check"),
						isCastle = botCastle,
						promoted = botPromo,
						capturedType = (botCap ~= 0) and Engine.typeOf(botCap) or nil,
						openingName = opName,
						openingChanged = opChanged,
						ply = #historyMoves,
					})
					if banter and not botPrefs.muted then
						notify(string.format("%s (%s): %s", dName, san, banter))
					else
						notify(string.format("%s played %s (d%d, %d nodes)", dName, san, depth or 0, nodes or 0))
					end
				end
				executeQueuedPremove()
			else
				syncBoard()
			end
		end)
		return true
	end

	showHintArrow = function()
		if isRelayFairPlayLocked() then
			notify("Fair Play: Hints are hidden & locked until the match finishes")
			return false
		end
		if lessonState and lessonState.active then
			return app.showLessonHint()
		end
		if repState and repState.active and repState.mode == "drill" then
			return app.showOpeningHint()
		end
		if mistakeDrill and mistakeDrill.active then
			local item = mistakeDrill.items[mistakeDrill.index]
			local m = item and item.bestUCI and Engine.matchUCI(pos, item.bestUCI)
			if m then
				boardView.setArrow(m.from, m.to, currentTheme.accent)
				notify("Mistake Drill Hint: Try " .. tostring(item.bestSAN or Engine.toSAN(pos, m)))
				return true
			end
		end
		if puzzleState and puzzleState.active and not puzzleState.solved then
			local targetPos = (reviewIdx ~= nil) and select(1, buildPositionAt(reviewIdx)) or pos
			local expUCI = puzzleState.puzzle.line[puzzleState.step]
			local m = expUCI and Engine.matchUCI(targetPos, expUCI)
			if m then
				if (puzzleState.hintStage or 0) == 0 then
					puzzleState.hintStage = 1
					boardView.setHintHighlight(m.from)
					notify("Puzzle Hint (1/2): Move piece on " .. Engine.squareName(m.from) .. " (H again for move)")
				else
					puzzleState.hintStage = 2
					boardView.clearHintHighlight()
					boardView.setArrow(m.from, m.to, currentTheme.accent)
					notify("Puzzle Hint (2/2): Play " .. Engine.toSAN(targetPos, m))
				end
				return true
			end
		end
		if isGameEnded() and #historyMoves > 0 then
			return app.reviewGame()
		end
		if botThinking then return false end
		local targetPos = (reviewIdx ~= nil) and select(1, buildPositionAt(reviewIdx)) or pos
		local _, ended = Engine.gameStatus(targetPos, (reviewIdx == nil) and repCounts or nil)
		if ended then return false end
		searchToken = searchToken + 1
		local myToken = searchToken
		botThinking = true
		syncBoard()
		spawnTask(function()
			local res = Engine.analyze(targetPos, {
				timeLimit = 1.0,
				maxDepth = 6,
				weights = currentWeights,
				repCounts = (reviewIdx == nil) and repCounts or nil,
			})
			if not app.alive or myToken ~= searchToken then return end
			botThinking = false
			if isRelayFairPlayLocked() then
				syncBoard()
				return
			end
			lastTelemetry = { score = res.score or 0, depth = res.depth or 0, nodes = res.nodes or 0 }
			updateSidebar(targetPos)
			if res.bestMove then
				boardView.setArrow(res.bestMove.from, res.bestMove.to, currentTheme.accent)
				local pvText = (res.pvSAN and #res.pvSAN > 0) and table.concat(res.pvSAN, " ") or tostring(res.bestSAN)
				notify(string.format("Hint: %s (%+d cp, d%d)", pvText, res.score or 0, res.depth or 0))
			end
		end)
		return true
	end

	local function applyRemoteResign(resignRes)
		if isGameEnded() then return false end
		manualGameResult = resignRes
		playSound("gameover")
		finalizeGameRecord(manualGameResult)
		syncBoard()
		notify(string.format("Opponent resigned (%s) — Fair Play unlocked! Click Analyze Game", tostring(manualGameResult)))
		if context.hooks and type(context.hooks.onGameOver) == "function" then
			pcall(context.hooks.onGameOver, manualGameResult)
		end
		return true
	end

	function app.pollRelayOnce()
		if not twoPlayerMode or not (relay.enabled and not botPrefs.localGame) then return false end
		local connection, room, baseUrl = botPrefs.relayConnection, relay.roomId, relay.baseUrl
		local appliedMove, pollError, polled = false, nil, false
		local function currentSession()
			return app.alive and twoPlayerMode and (relay.enabled and not botPrefs.localGame)
				and botPrefs.relayConnection == connection and relay.roomId == room and relay.baseUrl == baseUrl
		end
		local _, ended = Engine.gameStatus(pos, repCounts)
		if not ended and not clockExpiredResult and not manualGameResult and (humanSide == 0 or pos.side ~= humanSide) then
			polled = true
			local called, mv, err = pcall(relay.pollMove, #historyMoves)
			if not currentSession() then return false end
			if not called then pollError = tostring(mv)
			elseif err then pollError = tostring(err) end
			if called and mv and mv.uci then
				local matched = Engine.matchUCI(pos, mv.uci)
				if matched then
					local san = commitMove(matched)
					notify("Opponent played " .. san)
					executeQueuedPremove()
					appliedMove = true
				end
			end
		end
		if type(relay.pollChat) == "function" then
			polled = true
			local called, incoming, err = pcall(relay.pollChat)
			if not currentSession() then return appliedMove end
			if not called then pollError = pollError or tostring(incoming)
			elseif err then pollError = pollError or tostring(err) end
			if called and type(incoming) == "table" and #incoming > 0 then
				local gotVisible = false
				for i = 1, #incoming do
					local m = incoming[i]
					local txt = tostring(m.text or "")
					local resCode = txt:match("^__RESIGN__:(.+)$")
					if resCode then
						applyRemoteResign(resCode)
					else
						gotVisible = true
						local sender = (m.playerId and m.playerId ~= "") and m.playerId or "Opponent"
						local line = string.format("%s: %s", sender, txt)
						pushChatLog(sender, txt, "opponent")
						botPrefs.relayChatText = line
					end
				end
				if gotVisible and not botPrefs.muted and botPrefs.relayChatText ~= "" then
					notify(botPrefs.relayChatText)
				end
			end
		end
		if polled then
			if pollError then
				connection.status = "retrying"
				connection.pollFailures = math.min((connection.pollFailures or 0) + 1, 5)
			else
				connection.status = "reachable"
				connection.pollFailures = 0
			end
			refreshBotCard()
		end
		return appliedMove
	end

	startRelayPoller = function()
		relayToken = relayToken + 1
		local myRelay = relayToken
		if not twoPlayerMode or not (relay.enabled and not botPrefs.localGame) then return end
		if type(task) ~= "table" or type(task.spawn) ~= "function" or type(task.wait) ~= "function" then
			return
		end
		spawnTask(function()
			while app.alive and myRelay == relayToken and twoPlayerMode and (relay.enabled and not botPrefs.localGame) do
				app.pollRelayOnce()
				if not app.alive or myRelay ~= relayToken then break end
				local failures = botPrefs.relayConnection.pollFailures or 0
				waitFrame(math.min(1.2 * (2 ^ failures), 20))
			end
		end)
	end

	local function loadSinglePuzzleInternal(p)
		local parsed, ferr = Engine.fromFEN(p.fen)
		if not parsed then
			notify("Bad puzzle FEN: " .. tostring(ferr))
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		pos = parsed
		startFEN = p.fen
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		puzzleState = {
			active = true,
			puzzle = p,
			step = 1,
			solved = false,
			busy = false,
			mistakes = 0,
			penalized = false,
			hintStage = 0,
			playerSide = pos.side,
		}
		flipped = (pos.side == Engine.BLACK)
		boardView.clearArrow()
		boardView.clearHintHighlight()
		boardView.clearMoveBadge()
		boardView.clearPremove()
		boardView.clearAnnotations()
		syncBoard()
		return true
	end

	local function loadMistakeItem(idx)
		local item = mistakeDrill.items[idx]
		if not item then
			mistakeDrill.active = false
			syncBoard()
			notify("All mistakes drilled! Great practice!")
			return
		end
		local parsed = Engine.fromFEN(item.preFEN)
		if not parsed then
			mistakeDrill.index = idx + 1
			loadMistakeItem(idx + 1)
			return
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = false
		reviewIdx = nil
		clockExpiredResult = nil
		manualGameResult = nil
		pos = parsed
		startFEN = item.preFEN
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		flipped = (item.side == Engine.BLACK)
		boardView.clearArrow()
		boardView.clearHintHighlight()
		boardView.clearMoveBadge()
		syncBoard()
		notify(string.format("Mistake %d/%d: Find better than %s (%s)", idx, #mistakeDrill.items, item.badSAN, item.label))
	end

	onUserMove = function(move)
		if botThinking or clockExpiredResult then return end

		-- 1. Interactive Learn Chess Course handler
		if lessonState and lessonState.active then
			if lessonState.busy or lessonState.stepSolved or lessonState.completed then return end
			local st = lessonState.stage
			local step = st.steps[lessonState.stepIdx]
			if not step then return end
			local playedUCI = Engine.toUCI(move)

			if step.kind == "targets" then
				lessonState.movesMade = lessonState.movesMade + 1
				boardView.clearPlanArrows()
				commitMove(move, true)
				-- Keep solo side WHITE so learner chains moves cleanly to gather remaining stars!
				pos.side = Engine.WHITE
				local destName = Engine.squareName(move.to)
				local hitIdx = nil
				for ti, tName in ipairs(lessonState.targets) do
					if tName == destName then hitIdx = ti break end
				end
				if hitIdx then
					table.remove(lessonState.targets, hitIdx)
					playSound("capture")
					boardView.setTargets(lessonState.targets)
				end
				if #lessonState.targets == 0 then
					lessonState.stepSolved = true
					playSound("gameover")
					if lessonState.stepIdx >= #st.steps then
						lessonState.completed = true
						learnProgress[st.id] = true
						vault.setSetting("learnProgress", learnProgress)
						do
							local doneCnt = 0
							for _ in pairs(learnProgress) do doneCnt = doneCnt + 1 end
							botPrefs.syncAchievements({ lessonsDone = doneCnt }, notify)
						end
						lessonState.feedback = "STAGE MASTERED! " .. (step.explain or "")
						notify("Mastered " .. st.title .. "! Click Next ->")
					else
						lessonState.feedback = "Step Complete! " .. (step.explain or "")
						notify("Great job! Click Next -> for Step " .. tostring(lessonState.stepIdx + 1))
					end
				else
					lessonState.feedback = string.format("Collected %s! %d star(s) remaining.", hitIdx and destName or "step", #lessonState.targets)
				end
				syncBoard()
				return
			end

			-- Standard chess / rule / sequence step
			commitMove(move, true)
			local isOk = false
			local coachErr = nil
			local stStatus = Engine.gameStatus(pos, repCounts)

			if step.traps and step.traps[playedUCI] then
				coachErr = step.traps[playedUCI]
			elseif step.kind == "move" then
				for _, acc in ipairs(step.acceptMoves or {}) do
					if playedUCI == acc then isOk = true break end
				end
			elseif step.kind == "rule" and step.rule == "check" then
				if stStatus == "check" or stStatus == "checkmate" then
					-- Also make sure moved piece isn't hanging to free capture (e.g. Ra8+? captured by Bc6!)
					if Engine.isSquareAttacked(pos.board, move.to, pos.side) then
						coachErr = "That gives check, BUT the opponent captures your checking piece right back! Find a SAFE check."
					else
						isOk = true
					end
				else
					coachErr = "That move doesn't attack the opponent's King! Look for a direct check."
				end
			elseif step.kind == "sequence" then
				local expUCI = step.line[lessonState.seqStep]
				if playedUCI == expUCI or stStatus == "checkmate" then
					isOk = true
				end
			end

			if isOk then
				if step.kind == "sequence" and lessonState.seqStep < #step.line then
					lessonState.seqStep = lessonState.seqStep + 1
					local replyUCI = step.line[lessonState.seqStep]
					if replyUCI then
						lessonState.seqStep = lessonState.seqStep + 1
						lessonState.busy = true
						syncBoard()
						local function doReply()
							if not app.alive or not lessonState or not lessonState.active then return end
							lessonState.busy = false
							local rm = Engine.matchUCI(pos, replyUCI)
							if rm then commitMove(rm, true) end
							notify("Nice! Now finish step " .. tostring(math.ceil(lessonState.seqStep / 2)))
						end
						if type(task) == "table" and type(task.wait) == "function" then
							spawnTask(function() waitFrame(0.18); doReply() end)
						else
							doReply()
						end
						return
					end
				end
				lessonState.stepSolved = true
				playSound("gameover")
				if lessonState.stepIdx >= #st.steps then
					lessonState.completed = true
					learnProgress[st.id] = true
					vault.setSetting("learnProgress", learnProgress)
					do
						local doneCnt = 0
						for _ in pairs(learnProgress) do doneCnt = doneCnt + 1 end
						botPrefs.syncAchievements({ lessonsDone = doneCnt }, notify)
					end
					lessonState.feedback = "STAGE MASTERED! " .. (step.explain or "")
					notify("Mastered " .. st.title .. "! Click Next ->")
				else
					lessonState.feedback = "Correct! " .. (step.explain or "")
					notify("Correct! Click Next -> for Step " .. tostring(lessonState.stepIdx + 1))
				end
				syncBoard()
			else
				revertLastSingleMove()
				lessonState.feedback = coachErr or ("Not quite — re-read the goal: " .. (step.goal or "") .. " (Click Hint if stuck!)")
				playSound("check")
				syncBoard()
				notify(coachErr or "Try a different move! (Press H for Hint)")
			end
			return
		end

		-- 2. Anti-Rote Opening Repertoire Concept Drill handler
		if repState and repState.active then
			if repState.mode ~= "drill" or repState.finished or repState.busy then return end
			local playedUCI = Engine.toUCI(move)
			local expSpec = repState.activeLine and repState.activeLine.moves[repState.plyIdx]
			if not expSpec then return end

			-- Accept matching move OR an alternative sibling branch move for player's color!
			local matchedLine = nil
			local matchedSpec = nil
			if playedUCI == expSpec.uci then
				matchedLine = repState.activeLine
				matchedSpec = expSpec
			elseif repState.treeNode and repState.treeNode.children and repState.treeNode.children[playedUCI] then
				local altNode = repState.treeNode.children[playedUCI]
				if altNode.lineIds and altNode.lineIds[1] then
					for _, ln in ipairs(repState.course.lines) do
						if ln.id == altNode.lineIds[1] then
							matchedLine = ln
							matchedSpec = ln.moves[repState.plyIdx]
							break
						end
					end
				end
			end

			if matchedSpec then
				repState.activeLine = matchedLine or repState.activeLine
				if repState.treeNode and repState.treeNode.children and repState.treeNode.children[playedUCI] then
					repState.treeNode = repState.treeNode.children[playedUCI]
				end
				repState.plyIdx = repState.plyIdx + 1
				repState.hintTier = 0
				boardView.clearHintHighlight()
				boardView.clearArrow()
				repState.lastOppNote = matchedSpec.plan and ("Nice! " .. matchedSpec.plan) or "Clean plan move!"
				commitMove(move, true)
				notify(repState.lastOppNote)
				advanceRepertoireOpponent(true)
			else
				repState.cleanSolve = false
				local errMsg = expSpec.traps and expSpec.traps[playedUCI]
				if not errMsg then
					-- Ask our engine quickly if the move drops material/advantage vs the repertoire goal
					local preSnap = Engine.clone(pos)
					local testPos = Engine.clone(pos)
					Engine.applyMove(testPos, move)
					local afterAna = Engine.analyze(testPos, { maxDepth = 3, timeLimit = 0.08, weights = currentWeights })
					local bestAna = Engine.analyze(preSnap, { maxDepth = 3, timeLimit = 0.08, weights = currentWeights })
					local dropCp = (bestAna.score or 0) - (-(afterAna.score or 0))
					if dropCp >= 110 then
						errMsg = string.format("Engine warning (-%.1f pawns)! Repertoire goal: %s", dropCp / 100, expSpec.cue or "")
					else
						errMsg = string.format("Off-plan move — playable sideline, but here the strategic goal is: %s", expSpec.cue or "")
					end
				end
				repState.feedback = errMsg .. "\n\n(Press Hint for a Tier 1 Concept clue without revealing the move!)"
				playSound("check")
				syncBoard()
				notify("Off-plan! Check Coach card or press H for concept hint")
			end
			return
		end

		-- 3. Mistake Drill handler
		if mistakeDrill and mistakeDrill.active then
			local item = mistakeDrill.items[mistakeDrill.index]
			if not item then return end
			local playedUCI = Engine.toUCI(move)
			commitMove(move)
			local st = Engine.gameStatus(pos, repCounts)
			local solved = (playedUCI == item.bestUCI) or (st == "checkmate")
			if not solved then
				local afterAna = Engine.analyze(pos, { maxDepth = 3, timeLimit = 0.14, weights = currentWeights })
				local afterMover = -(afterAna.score or 0)
				local wpAfter = Engine.winProbability(afterMover)
				if wpAfter >= (item.bestWinProb - 4.0) then
					solved = true
				end
			end
			if solved then
				mistakeDrill.fixed = mistakeDrill.fixed + 1
				mistakeDrill.index = mistakeDrill.index + 1
				if mistakeDrill.index > #mistakeDrill.items then
					local total = #mistakeDrill.items
					mistakeDrill.active = false
					syncBoard()
					notify(string.format("Mistake Drill Complete! Fixed %d/%d", total, total))
				else
					loadMistakeItem(mistakeDrill.index)
				end
			else
				revertLastSingleMove()
				syncBoard()
				notify("Still drops advantage (like " .. item.badSAN .. ") — try again! (H for hint)")
			end
			return
		end

		-- 4. Puzzle / Rush handler
		if puzzleState and puzzleState.active then
			if puzzleState.solved then
				notify("Puzzle solved! Run 'Next Puzzle' (or press N)")
				return
			end
			if puzzleState.busy then return end
			local p = puzzleState.puzzle
			local expectedUCI = p.line[puzzleState.step]
			local playedUCI = Engine.toUCI(move)
			commitMove(move)
			local st = Engine.gameStatus(pos, repCounts)
			if playedUCI == expectedUCI or st == "checkmate" then
				puzzleState.hintStage = 0
				boardView.clearHintHighlight()
				puzzleState.step = puzzleState.step + 1
				if puzzleState.step > #p.line or st == "checkmate" then
					puzzleState.solved = true
					if rushState and rushState.active then
						rushState.score = rushState.score + 1
						if rushState.score > puzzleRushBest then
							puzzleRushBest = rushState.score
							vault.setSetting("puzzleRushBest", puzzleRushBest)
						end
						botPrefs.profile.puzzlesSolved = (botPrefs.profile.puzzlesSolved or 0) + 1
						botPrefs.syncAchievements({ rushScore = rushState.score, puzzleRating = puzzleRating }, notify)
						rushState.index = rushState.index + 1
						local nextP = Engine.Puzzles.get(rushState.index)
						if nextP and loadSinglePuzzleInternal(nextP) then
							notify(string.format("Rush +1! Score: %d (Best %d) | %d♥ left", rushState.score, puzzleRushBest, rushState.strikes))
						else
							syncBoard()
						end
					else
						if puzzleState.mistakes == 0 then
							puzzleRating = puzzleRating + 16
							puzzleStreak = puzzleStreak + 1
						else
							puzzleRating = puzzleRating + 5
						end
						botPrefs.profile.puzzlesSolved = (botPrefs.profile.puzzlesSolved or 0) + 1
						botPrefs.solvedPuzzles[p.id] = true
						-- Keep a missed puzzle in the retry list until a clean solve.
						botPrefs.retryPuzzles[p.id] = (puzzleState.mistakes > 0) and true or nil
						vault.setSetting("retryPuzzles", botPrefs.retryPuzzles)
						Engine.Trainer.recordThemeResult(botPrefs.themeStats, p.theme, puzzleState.mistakes == 0)
						vault.setSetting("solvedPuzzles", botPrefs.solvedPuzzles)
						vault.setSetting("puzzleThemeStats", botPrefs.themeStats)
						local dailyBadge = false
						if puzzleState.isDaily then
							local pUp, firstToday = Engine.Profile.markDailySolved(botPrefs.profile, botPrefs.dailyKey)
							botPrefs.profile = pUp
							dailyBadge = firstToday
						end
						botPrefs.syncAchievements({ puzzleRating = puzzleRating, dailySolved = (puzzleState.isDaily == true) }, notify)
						vault.setSetting("puzzleRating", puzzleRating)
						vault.setSetting("puzzleStreak", puzzleStreak)
						syncBoard()
						if dailyBadge then
							notify(string.format("Daily Puzzle Solved! Streak: %d | Rating %d", botPrefs.profile.dailyStreak or 1, puzzleRating))
						else
							notify(string.format("Puzzle Solved! Rating %d | Streak %d (N for next)", puzzleRating, puzzleStreak))
						end
					end
				else
					local replyUCI = p.line[puzzleState.step]
					puzzleState.step = puzzleState.step + 1
					puzzleState.busy = true
					syncBoard()
					spawnTask(function()
						if type(task) == "table" and type(task.wait) == "function" then
							waitFrame(0.22)
						end
						if not app.alive or not puzzleState or not puzzleState.active then return end
						puzzleState.busy = false
						local replyMove = Engine.matchUCI(pos, replyUCI)
						if replyMove then
							commitMove(replyMove)
							notify(string.format("Good move! Find step %d/%d", math.ceil(puzzleState.step / 2), math.ceil(#p.line / 2)))
						else
							syncBoard()
						end
					end)
				end
			else
				if rushState and rushState.active then
					rushState.strikes = rushState.strikes - 1
					revertLastSingleMove()
					if rushState.strikes <= 0 then
						rushState.active = false
						puzzleState.solved = true
						playSound("gameover")
						syncBoard()
						notify(string.format("Puzzle Rush Over (3 strikes)! Score: %d (Best: %d)", rushState.score, puzzleRushBest))
					else
						rushState.index = rushState.index + 1
						local nextP = Engine.Puzzles.get(rushState.index)
						if nextP and loadSinglePuzzleInternal(nextP) then
							notify(string.format("Strike! %d♥ left — Next puzzle", rushState.strikes))
						else
							syncBoard()
						end
					end
				else
					if not puzzleState.penalized then
						botPrefs.retryPuzzles[p.id] = true
						vault.setSetting("retryPuzzles", botPrefs.retryPuzzles)
						puzzleState.penalized = true
						puzzleRating = math.max(400, puzzleRating - 10)
						puzzleStreak = 0
						Engine.Trainer.recordThemeResult(botPrefs.themeStats, p.theme, false)
						vault.setSetting("puzzleThemeStats", botPrefs.themeStats)
						vault.setSetting("puzzleRating", puzzleRating)
						vault.setSetting("puzzleStreak", puzzleStreak)
					end
					puzzleState.mistakes = puzzleState.mistakes + 1
					revertLastSingleMove()
					syncBoard()
					notify("Try again. Theme: " .. tostring(p.theme) .. " — tap Hint for help.")
				end
			end
			return
		end

		-- 5. Normal / Analysis / Endgame / 2P Relay move handler
		local userCap = move.cap or 0
		local userPromo = (move.promo and move.promo ~= 0)
		local userCastle = (move.flag == "c")
		if botPrefs.blunderGuard and (not analysisMode) and (not twoPlayerMode) and (not isRelayFairPlayLocked()) then
			local uciCand = Engine.toUCI(move)
			local fenPre = Engine.toFEN(pos)
			if botPrefs.pendingBlunder and botPrefs.pendingBlunder.uci == uciCand and botPrefs.pendingBlunder.fen == fenPre then
				botPrefs.pendingBlunder = nil
			else
				local postGuardPos = Engine.clone(pos)
				Engine.applyMove(postGuardPos, move)
				local bg = Engine.Gauntlet.checkBlunder(Engine, pos, move, postGuardPos, {
					weights = currentWeights,
					repCounts = repCounts,
				})
				if bg and bg.dangerous then
					botPrefs.pendingBlunder = { uci = uciCand, fen = fenPre, info = bg }
					if boardView then
						boardView.setArrow(move.from, move.to, { 229, 143, 42 })
					end
					notify(string.format(
						"BLUNDER GUARD: %s %s! Best: %s — Play %s again to confirm or pick another move.",
						Engine.toSAN(pos, move),
						bg.missedMate and "misses forced Mate" or ("drops ~" .. tostring(bg.dropCp) .. " cp"),
						tostring(bg.bestSAN or "?"),
						Engine.toSAN(pos, move)
					))
					return
				end
				botPrefs.pendingBlunder = nil
			end
		end
		local preMovePos = (not analysisMode and not twoPlayerMode) and Engine.clone(pos) or nil
		local san, result = commitMove(move)
		if analysisMode then return end
		if twoPlayerMode and (relay.enabled and not botPrefs.localGame) then
			-- Snapshot before yielding: the board or room may change while the request runs.
			local connection, room, baseUrl = botPrefs.relayConnection, relay.roomId, relay.baseUrl
			local payload = { ply = #historyMoves, uci = Engine.toUCI(move), san = san, fen = Engine.toFEN(pos) }
			connection.moveStatus = "sending"
			refreshBotCard()
			spawnTask(function()
				if not app.alive or not twoPlayerMode or botPrefs.relayConnection ~= connection or relay.roomId ~= room or relay.baseUrl ~= baseUrl then return end
				local called, ok = pcall(relay.sendMove, payload)
				if not app.alive or not twoPlayerMode or botPrefs.relayConnection ~= connection or relay.roomId ~= room or relay.baseUrl ~= baseUrl then return end
				connection.moveStatus = (called and ok) and "sent" or "unconfirmed"
				if not called or not ok then connection.moveUnconfirmed = true end
				refreshBotCard()
				notify((called and ok) and ("Sent " .. san .. " to relay (opponent delivery not confirmed)")
					or "Move delivery unconfirmed; game may be out of sync. Do not assume it was received.")
			end)
			if not result then startRelayPoller() end
		elseif not twoPlayerMode then
			local postMovePos = Engine.clone(pos)
			local stAfterUser = Engine.gameStatus(postMovePos, repCounts)
			local op = Engine.detectOpening(historyMoves, startFEN)
			local opName = (op and op.name and op.name ~= "Starting Position") and op.name or nil
			local myPly = #historyMoves
			local myMoveToken = searchToken
			spawnTask(function()
				if not app.alive or myMoveToken ~= searchToken then return end
				local ev = preMovePos and Engine.Coaches.evaluateMove(Engine, preMovePos, move, postMovePos, {
					ply = myPly,
					weights = currentWeights,
					repCounts = repCounts,
					maxDepth = 4,
					timeLimit = 0.14,
					maxNodes = 4500,
				}) or nil
				if not app.alive or myMoveToken ~= searchToken then return end
				if ev then
					ev.openingName = opName
					ev.isCheck = (stAfterUser == "check")
					ev.isCastle = userCastle
					ev.promoted = userPromo
					ev.capturedType = (userCap ~= 0) and Engine.typeOf(userCap) or nil
					ev.ply = myPly
					botPrefs.lastCoachEval = ev
					vault.recordCoachGrade(botPrefs.coach.id, ev.classId, ev.missedMate)
					if ev.classId == "brilliant" or ev.classId == "great" or ev.classId == "best" or ev.classId == "excellent" or ev.classId == "book" then
						botPrefs.coachStreak = (botPrefs.coachStreak or 0) + 1
					else
						botPrefs.coachStreak = 0
					end
					local activeClock = (tcObj.base and tcObj.base > 0) and ((humanSide == Engine.WHITE) and whiteClock or blackClock) or nil
					local evalStr = string.format("%+.2f", (ev.afterHumanCp or 0) / 100)
					if not result then
						if (not botPrefs.comebackTalked) and botPrefs.prevPlayerEval and botPrefs.prevPlayerEval <= -200 and (ev.afterHumanCp or 0) >= 100 then
							botPrefs.comebackTalked = true
							emitCoachReaction("comeback", { evalText = evalStr, ply = myPly })
							emitBotBanter("comeback", { ply = myPly })
						elseif (not botPrefs.endgameTalked) and myPly >= 10 then
							local npMat = 0
							local pVals = { [Engine.P_KNIGHT] = 300, [Engine.P_BISHOP] = 300, [Engine.P_ROOK] = 500, [Engine.P_QUEEN] = 900 }
							for sqIdx = 0, 63 do
								local pc = postMovePos.board[sqIdx]
								if pc ~= 0 then npMat = npMat + (pVals[Engine.typeOf(pc)] or 0) end
							end
							if npMat <= 2600 then
								botPrefs.endgameTalked = true
								emitCoachReaction("endgame_reached", { evalText = evalStr, ply = myPly })
								emitBotBanter("endgame_reached", { ply = myPly })
							else
								emitCoachReaction("move_eval", {
									evalRes = ev,
									openingName = opName,
									isCheck = ev.isCheck,
									isCastle = ev.isCastle,
									promoted = ev.promoted,
									capturedType = ev.capturedType,
									streak = botPrefs.coachStreak,
									clockSec = activeClock,
									ply = myPly,
								})
							end
						else
							emitCoachReaction("move_eval", {
								evalRes = ev,
								openingName = opName,
								isCheck = ev.isCheck,
								isCastle = ev.isCastle,
								promoted = ev.promoted,
								capturedType = ev.capturedType,
								streak = botPrefs.coachStreak,
								clockSec = activeClock,
								ply = myPly,
							})
						end
					end
					botPrefs.prevPlayerEval = ev.afterHumanCp
				end
				if not result and not endgameDrill then
					triggerBotMove()
				end
			end)
		end
	end

	boardView = BoardUI.create(boardHolder, {
		theme = currentTheme,
		flipped = flipped,
		humanSide = (analysisMode or twoPlayerMode) and 0 or humanSide,
		assetBaseUrl = context.assetBaseUrl,
		assetCacheDir = context.assetCacheDir,
		disableCustomAssets = context.disableCustomAssets,
		assets = context.assets,
		track = win.track,
		onMove = onUserMove,
		onPremove = function(pm)
			if pm then
				notify(string.format("Premove queued: %s -> %s (right-click to cancel)", Engine.squareName(pm.from), Engine.squareName(pm.to)))
			else
				notify("Premove cleared")
			end
		end,
	})

	-- =========================================================================
	-- PUBLIC APP METHODS (Backward-Compatible + New Tabs/Courses)
	-- =========================================================================
	function app.newGame()
		botPrefs.relayConnection = { status = "connecting", pollFailures = 0 }
		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			app.cancelOnlineQueue(true)
		end
		botPrefs.onlineMatch = nil
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		lastTelemetry = { score = 0, depth = 0, nodes = 0 }
		analysisLineText = ""
		botPrefs.prevBotScore = nil
		botPrefs.lastCoachEval = nil
		botPrefs.coachStreak = 0
		botPrefs.lastBotLine = ""
		botPrefs.lastOpeningName = nil
		botPrefs.gameRecorded = false
		botPrefs.endgameTalked = false
		botPrefs.comebackTalked = false
		botPrefs.prevPlayerEval = nil
		botPrefs.variant = Engine.Variants.createState("standard")
		whiteClock, blackClock = tcObj.base, tcObj.base
		boardView.clearArrow()
		boardView.clearMoveBadge()
		boardView.clearPremove()
		if twoPlayerMode and (relay.enabled and not botPrefs.localGame) and relay.mode == "file" then
			relay.reset()
		else
			relay.lastPly = 0
		end
		emitCoachReaction("greeting", { ply = 1 })
		syncBoard()
		startClockLoop()
		notify(botPrefs.localGame and "Started same-device game: White vs Black" or ("Started new game vs " .. Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])))
		if twoPlayerMode then
			startRelayPoller()
		elseif not analysisMode and pos.side ~= humanSide then
			triggerBotMove()
		end
	end

	function app.undo()
		if isRelayFairPlayLocked() then
			notify("Fair Play: Undo is hidden & disabled during live Online/Relay play")
			return false
		end
		if botThinking then
			searchToken = searchToken + 1
			botThinking = false
		end
		if (puzzleState and puzzleState.active) or (mistakeDrill and mistakeDrill.active)
			or (coordState and coordState.active) or (lessonState and lessonState.active)
			or (repState and repState.active) then
			notify("Use Reset Step / Restart inside active drill or start a New Game")
			return false
		end
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		boardView.clearArrow()
		boardView.clearMoveBadge()
		boardView.clearPremove()
		local steps = (not analysisMode and not twoPlayerMode and pos.side == humanSide and #historyMoves >= 2) and 2 or 1
		if #historyMoves == 0 then
			notify("Nothing to undo")
			return false
		end
		for _ = 1, math.min(steps, #historyMoves) do
			revertLastSingleMove()
		end
		syncBoard()
		notify("Undid move")
		return true
	end

	function app.resign()
		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			app.cancelOnlineQueue()
			return true
		end
		local over = isGameEnded()
		if over then
			notify("Game is already finished")
			return false
		end
		local losingSide
		if botPrefs.onlineMatch or (twoPlayerMode and (relay.enabled and not botPrefs.localGame) and (relay.playerId == "white" or relay.playerId == "black")) then
			losingSide = (humanSide ~= 0) and humanSide or ((relay.playerId == "black") and Engine.BLACK or Engine.WHITE)
		elseif twoPlayerMode then
			losingSide = pos.side
		else
			losingSide = humanSide
		end
		manualGameResult = (losingSide == Engine.WHITE) and "0-1" or "1-0"
		playSound("gameover")
		finalizeGameRecord(manualGameResult)
		if twoPlayerMode and (relay.enabled and not botPrefs.localGame) and type(relay.sendChat) == "function" then
			local resOut = manualGameResult
			local connection, room, baseUrl = botPrefs.relayConnection, relay.roomId, relay.baseUrl
			connection.resignStatus = "sending"
			spawnTask(function()
				if not app.alive or not twoPlayerMode or botPrefs.relayConnection ~= connection or relay.roomId ~= room or relay.baseUrl ~= baseUrl then return end
				local called, sent = pcall(relay.sendChat, "__RESIGN__:" .. tostring(resOut), { quickId = "sys_resign" })
				if not app.alive or not twoPlayerMode or botPrefs.relayConnection ~= connection or relay.roomId ~= room or relay.baseUrl ~= baseUrl then return end
				connection.resignStatus = (called and sent) and "sent" or "unconfirmed"
				refreshBotCard()
				notify((called and sent) and "Resignation sent to relay; opponent receipt is not confirmed."
					or "Resignation delivery unconfirmed. Your opponent may not see it.")
			end)
		end
		if not twoPlayerMode then
			emitCoachReaction("gameover", { playerWon = (losingSide ~= humanSide), result = manualGameResult, ply = #historyMoves })
		end
		syncBoard()
		local msg = (twoPlayerMode and (relay.enabled and not botPrefs.localGame))
			and (botPrefs.relayConnection.resignStatus == "unconfirmed"
				and "Resignation delivery unconfirmed. Your opponent may not see it."
				or string.format("Resigned locally (%s); opponent receipt not confirmed.", manualGameResult))
			or string.format("Game Over (%s) — Click Analyze Game to review", manualGameResult)
		notify(msg)
		if context.hooks and type(context.hooks.onGameOver) == "function" then
			pcall(context.hooks.onGameOver, manualGameResult)
		end
		return true
	end

	function app.startLocalGame()
		if isRelayFairPlayLocked() then
			notify("Finish or resign your online game, or cancel matchmaking first")
			return false
		end
		if botPrefs.localGame and twoPlayerMode then
			notify("Already playing on this device; use New Game to restart")
			return true
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		relayToken = relayToken + 1
		botThinking = false
		analysisMode = false
		botPrefs.onlineMatch = nil
		botPrefs.relayConnection = { status = "idle", pollFailures = 0 }
		botPrefs.localGame = true
		twoPlayerMode = true
		flipped = false
		app.dismissWelcome(false)
		app.newGame()
		app.setTab("play")
		refreshBotCard()
		return true
	end

	function app.setTwoPlayerMode(enabled, cfg)
		if not enabled and isRelayFairPlayLocked() then
			notify("Finish or resign your online game, or cancel matchmaking first")
			return false
		end
		botPrefs.localGame = false
		botPrefs.relayConnection = { status = "connecting", pollFailures = 0 }
		if enabled and botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			app.cancelOnlineQueue(true)
		end
		twoPlayerMode = (enabled == true)
		if cfg then
			relay.configure(cfg)
		elseif twoPlayerMode and relay.baseUrl == "" and relay.hasHttpTransport and relay.hasHttpTransport() then
			relay.configure({ baseUrl = Relay.DEFAULT_URL })
		end
		if twoPlayerMode then
			app.dismissWelcome(false)
			enforceRelayFairPlay(false)
			startRelayPoller()
			notify(isRelayFairPlayLocked()
				and ("2P Relay Active (" .. relay.roomId .. ") — Fair Play Lock ON")
				or ("Mode: 2-Player (" .. relay.roomId .. ")"))
		else
			botPrefs.onlineMatch = nil
			relayToken = relayToken + 1
			notify("Mode: Player vs Bot")
		end
		refreshBotCard()
		syncBoard()
		return true
	end

	function app.swapSide()
		if botThinking then
			searchToken = searchToken + 1
			botThinking = false
		end
		humanSide = -humanSide
		flipped = (humanSide == Engine.BLACK)
		vault.setSetting("flipped", flipped)
		syncBoard()
		notify(humanSide == Engine.WHITE and "Playing as White (White bottom)" or "Playing as Black (Black bottom)")
		if twoPlayerMode then
			startRelayPoller()
		elseif not analysisMode and pos.side ~= humanSide then
			triggerBotMove()
		end
	end

	function app.rotateBoard()
		flipped = not flipped
		vault.setSetting("flipped", flipped)
		boardView.setFlipped(flipped)
		notify(flipped and "Board view: Black bottom" or "Board view: White bottom")
	end

	function app.flipBoard()
		if not twoPlayerMode and not analysisMode then
			app.swapSide()
		else
			app.rotateBoard()
		end
	end

	function app.toggleAnalysis()
		if not analysisMode and isRelayFairPlayLocked() then
			notify("Fair Play: Live Analysis disabled during live 2P Relay (unlocks at Game Over)")
			return false
		end
		analysisMode = not analysisMode
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		analysisLineText = ""
		if not analysisMode then
			boardView.clearArrow()
		end
		refreshAnalyzeButtonStyle()
		syncBoard()
		notify(analysisMode and "Analysis Mode ON (Free move + live engine)" or "Analysis Mode OFF")
		if not analysisMode and not twoPlayerMode and reviewIdx == nil and pos.side ~= humanSide then
			triggerBotMove()
		end
		return true
	end

	function app.reviewGame(opts)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Analyze Game unlocks automatically once the Relay game ends")
			return false
		end
		if #historyMoves == 0 then
			notify("Play or import a game first to review")
			return false
		end
		if botThinking then
			searchToken = searchToken + 1
			botThinking = false
		end
		opts = opts or {}
		analysisToken = analysisToken + 1
		local myAna = analysisToken
		notify("Analyzing game (" .. tostring(#historyMoves) .. " plies)...")

		local syncResult = nil
		spawnTask(function()
			local yieldFn = nil
			if type(task) == "table" and type(task.wait) == "function" then
				yieldFn = function() waitFrame(0) end
			end
			local rev = Engine.reviewGame(historyMoves, {
				startFEN = startFEN,
				maxDepth = opts.maxDepth or 4,
				timeLimit = opts.timeLimit or 0.18,
				weights = currentWeights,
				yield = yieldFn,
				isCancelled = function()
					return (not app.alive) or (myAna ~= analysisToken) or isRelayFairPlayLocked()
				end,
				onProgress = function(i, total)
					if app.alive and myAna == analysisToken then
						notify(string.format("Analyzing game... %d / %d", i, total))
					end
				end,
			})
			if not rev or not app.alive or myAna ~= analysisToken or isRelayFairPlayLocked() then
				return
			end
			reviewData = rev
			syncResult = rev
			for i = 1, #rev.moves do
				local rm = rev.moves[i]
				if rm.classId == "good" or rm.classId == "excellent" then
					sanAnnotations[i] = ""
				else
					sanAnnotations[i] = rm.symbol or ""
				end
			end
			syncBoard()
			local wc, bc = rev.white.counts, rev.black.counts
			local function tot(k) return (wc[k] or 0) + (bc[k] or 0) end
			do
				local pInfo = (humanSide == Engine.WHITE) and rev.white or rev.black
				local pRes = select(3, isGameEnded())
				local wonGame = (pRes == "1-0" and humanSide == Engine.WHITE) or (pRes == "0-1" and humanSide == Engine.BLACK)
				botPrefs.syncAchievements({
					brilliant = ((pInfo.counts.brilliant or 0) > 0),
					accuracy = pInfo.accuracy,
					blunders = pInfo.counts.blunder or 0,
					won = wonGame,
					plyCount = #historyMoves,
				}, notify)
			end
			notify(string.format(
				"Analyze Game: W %.1f%% | B %.1f%% (!!:%d !:%d ?:%d ??:%d)",
				rev.white.accuracy, rev.black.accuracy,
				tot("brilliant"), tot("great"), tot("mistake"), tot("blunder")
			))
		end)
		return true, syncResult
	end

	function app.stepError(dir)
		if not reviewData or #historyMoves == 0 then
			notify("Run 'Analyze Game' first")
			return
		end
		local stepDir = (dir and dir < 0) and -1 or 1
		local cur = (reviewIdx ~= nil) and reviewIdx or (stepDir < 0 and (#historyMoves + 1) or 0)
		local i = cur + stepDir
		while i >= 1 and i <= #historyMoves do
			local info = reviewData.moves[i]
			if info and (info.classId == "brilliant" or info.classId == "great"
				or info.classId == "inaccuracy" or info.classId == "mistake" or info.classId == "blunder") then
				reviewIdx = (i >= #historyMoves) and nil or i
				syncBoard()
				notify(string.format("#%d %s (%s %s)", i, info.san, info.label, info.symbol))
				return
			end
			i = i + stepDir
		end
		notify("No more notable moves in that direction")
	end

	function app.setBot(botIdOrIdx)
		local b = Engine.Bots.get(botIdOrIdx)
		botPrefs.bot = b
		botPrefs.vsCoach = false
		currentPreset = Engine.preset(b.preset).id
		currentWeights = Mods.getWeights(b.weights or "balanced")
		gambitBook = (b.gambitBook == true)
		vault.setSetting("vsCoach", false)
		vault.setSetting("botId", b.id)
		vault.setSetting("preset", currentPreset)
		vault.setSetting("weights", currentWeights.id)
		vault.setSetting("gambitBook", gambitBook)
		botPrefs.prevBotScore = nil
		emitCoachReaction("greeting", { ply = #historyMoves + 1 })
		updateSidebar(pos)
		if refreshPlayPills then refreshPlayPills() end
		local dName = Engine.Bots.displayName(b, botPrefs.customNames[b.id])
		notify(string.format("Opponent: %s (~%d · %s)", dName, b.elo, b.title))
		return b
	end

	function app.challengeCoach(coachIdOrIdx)
		if coachIdOrIdx ~= nil then
			botPrefs.coach = Engine.Coaches.get(coachIdOrIdx)
			vault.setSetting("coachId", botPrefs.coach.id)
		end
		botPrefs.vsCoach = true
		twoPlayerMode = false
		botPrefs.localGame = false
		currentPreset = Engine.Coaches.MODEL_PRESET
		currentWeights = Mods.getWeights("balanced")
		gambitBook = false
		vault.setSetting("vsCoach", true)
		vault.setSetting("preset", currentPreset)
		vault.setSetting("weights", currentWeights.id)
		vault.setSetting("gambitBook", false)
		botPrefs.prevBotScore = nil
		if #historyMoves > 0 then
			app.newGame()
		else
			emitCoachReaction("greeting", { ply = 1 })
			syncBoard()
		end
		local cName = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id])
		notify(string.format("Challenge Mode: Playing directly vs Coach %s (~2100+)", cName))
		return botPrefs.coach
	end

	function app.getCareerStats()
		return vault.getCareerSummary()
	end

	function app.setBotName(newName)
		local b = botPrefs.bot
		local clean = tostring(newName or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" or clean == b.name then
			botPrefs.customNames[b.id] = nil
		else
			botPrefs.customNames[b.id] = clean
		end
		vault.setSetting("customBotNames", botPrefs.customNames)
		updateSidebar(pos)
		local dName = Engine.Bots.displayName(b, botPrefs.customNames[b.id])
		notify("Opponent renamed to: " .. dName)
		return dName
	end

	function app.setCoach(coachIdOrIdx)
		local c = Engine.Coaches.get(coachIdOrIdx)
		botPrefs.coach = c
		vault.setSetting("coachId", c.id)
		emitCoachReaction("greeting", { ply = #historyMoves + 1 })
		updateSidebar(pos)
		local cName = Engine.Coaches.displayName(c, botPrefs.customCoachNames[c.id])
		notify(string.format("Coach: %s (2100+ Expert · %s)", cName, c.title))
		return c
	end

	function app.setCoachName(newName)
		local c = botPrefs.coach
		local clean = tostring(newName or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" or clean == c.name then
			botPrefs.customCoachNames[c.id] = nil
		else
			botPrefs.customCoachNames[c.id] = clean
		end
		vault.setSetting("customCoachNames", botPrefs.customCoachNames)
		emitCoachReaction("greeting", { ply = #historyMoves + 1 })
		updateSidebar(pos)
		local cName = Engine.Coaches.displayName(c, botPrefs.customCoachNames[c.id])
		notify("Coach renamed to: " .. cName)
		return cName
	end

	function app.askCoach(questionText)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Coach advice disabled during active 2P Relay")
			return false, "fair-play-lock"
		end
		if (lessonState and lessonState.active) or (repState and repState.active and repState.mode == "drill") or (puzzleState and puzzleState.active and not puzzleState.solved) then
			showHintArrow()
			return true
		end
		local targetPos = (reviewIdx ~= nil) and select(1, buildPositionAt(reviewIdx)) or pos
		local _, ended = Engine.gameStatus(targetPos, (reviewIdx == nil) and repCounts or nil)
		if ended then
			local msg = emitCoachReaction("gg", { ply = #historyMoves + 1 })
			return true, msg
		end
		local ana = Engine.analyze(targetPos, {
			preset = Engine.Coaches.MODEL_PRESET,
			maxDepth = 5,
			timeLimit = 0.25,
			maxNodes = 10000,
			weights = currentWeights,
			repCounts = (reviewIdx == nil) and repCounts or nil,
		})
		if not ana or not ana.bestSAN then return false end
		local sc = ana.score or 0
		local evalText
		if math.abs(sc) >= 900000 then
			evalText = (sc > 0 and "+M" or "-M") .. tostring(math.ceil(math.max(1, 1000000 - math.abs(sc)) / 2))
		else
			evalText = string.format("%+.2f", sc / 100)
		end
		local pvText = (ana.pvSAN and #ana.pvSAN > 0) and table.concat(ana.pvSAN, " ", 1, math.min(4, #ana.pvSAN)) or ana.bestSAN
		local tip = (sc >= 900000) and "Forcing checkmate on the board!"
			or (ana.bestMove and (ana.bestMove.cap or 0) ~= 0 and "Captures material cleanly.")
			or (ana.bestMove and (ana.bestMove.flag == "c") and "Secures King safety.")
			or "Improves piece activity and central control."
		local msg = emitCoachReaction("advice", {
			bestSAN = ana.bestSAN,
			evalText = evalText,
			pvText = pvText,
			tip = tip,
			text = questionText,
			ply = #historyMoves + 1,
		})
		if ana.bestMove and boardView then
			boardView.setArrow(ana.bestMove.from, ana.bestMove.to, botPrefs.coach.color)
		end
		if msg and not botPrefs.muted then
			local cName = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id])
			notify(string.format("Coach %s: %s", cName, msg))
		end
		return { message = msg, analysis = ana }
	end

	function app.toggleBotChat(flag)
		botPrefs.muted = (flag ~= nil) and (flag == true) or (not botPrefs.muted)
		vault.setSetting("botChatMuted", botPrefs.muted)
		refreshBotCard()
		notify(botPrefs.muted and "Coach & Chat messages muted" or "Coach & Chat messages enabled")
		return not botPrefs.muted
	end
	app.toggleCoachChat = app.toggleBotChat

	function app.sendChat(text, quickId)
		local clean = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" then return false end
		if twoPlayerMode then
			local sender = (relay.playerId and relay.playerId ~= "") and relay.playerId or "You"
			pushChatLog(sender, clean, "you")
			botPrefs.relayChatText = "You: " .. clean
			refreshBotCard()
			if (relay.enabled and not botPrefs.localGame) and type(relay.sendChat) == "function" then
				spawnTask(function()
					local ok, resOrErr = relay.sendChat(clean, { quickId = quickId })
					notify(ok and ("Sent: " .. clean) or ("Chat relay error: " .. tostring(resOrErr)))
				end)
			else
				notify("Chat (offline 2P): " .. clean)
			end
			return true
		end
		pushChatLog("You", clean, "you")
		local low = clean:lower()
		if quickId == "ask_plan" or low:find("plan", 1, true) or low:find("best", 1, true) or low:find("hint", 1, true) or low:find("what should", 1, true) then
			local res = app.askCoach(clean)
			return true, type(res) == "table" and res.message or botPrefs.lastMessage
		end
		if quickId == "joke" or low:find("joke", 1, true) or low:find("funny", 1, true) or low:find("laugh", 1, true) then
			local coachReply, botReply = app.tellJoke()
			return true, coachReply or botReply
		end
		local reply = emitCoachReaction("player_chat", {
			text = clean,
			quickId = quickId,
			lastEval = botPrefs.lastCoachEval,
			ply = #historyMoves + 1,
		})
		if low:find("hello", 1, true) or low:find("hi ", 1, true) or low == "hi" or low:find("nice day", 1, true) or low:find("good day", 1, true) then
			emitBotBanter("greeting", { ply = #historyMoves + 1 })
		end
		local cName = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id])
		if reply and not botPrefs.muted then
			notify(string.format("Coach %s: %s", cName, reply))
		end
		return true, reply
	end

	function app.tellJoke()
		if twoPlayerMode then
			app.sendChat("Got a good chess joke for you!", "joke")
			return "Sent joke ping to room!", nil
		end
		local cMsg = emitCoachReaction("joke", { ply = #historyMoves + 1 })
		local bMsg = emitBotBanter("joke", { ply = #historyMoves + 1 })
		local cName = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id])
		local showMsg = cMsg or bMsg
		if showMsg and not botPrefs.muted then
			notify(string.format("Coach %s: %s", cName, showMsg))
		end
		return cMsg, bMsg
	end

	function app.cycleBot(delta)
		local list = Engine.Bots.list()
		local curIdx = 1
		for i = 1, #list do
			if list[i].id == botPrefs.bot.id then
				curIdx = i
				break
			end
		end
		local step = (delta and delta < 0) and -1 or 1
		local nextIdx = ((curIdx - 1 + step) % #list) + 1
		return app.setBot(list[nextIdx].id)
	end

	function app.cycleCoach(delta)
		local list = Engine.Coaches.list()
		local curIdx = 1
		for i = 1, #list do
			if list[i].id == botPrefs.coach.id then
				curIdx = i
				break
			end
		end
		local step = (delta and delta < 0) and -1 or 1
		local nextIdx = ((curIdx - 1 + step) % #list) + 1
		return app.setCoach(list[nextIdx].id)
	end

	function app.rematch(swapColors)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Rematch available once current Relay game finishes")
			return false
		end
		if swapColors then
			humanSide = -humanSide
			flipped = (humanSide == Engine.BLACK)
			vault.setSetting("flipped", flipped)
		end
		local activeVar = (botPrefs.variant and botPrefs.variant.id) or "standard"
		if activeVar ~= "standard" then
			return app.startVariant(activeVar)
		end
		app.newGame()
		return true
	end

	function app.pollChatNow()
		if not twoPlayerMode or not (relay.enabled and not botPrefs.localGame) or type(relay.pollChat) ~= "function" then
			return {}
		end
		local incoming = relay.pollChat()
		if type(incoming) == "table" and #incoming > 0 then
			local visibleOut = {}
			for i = 1, #incoming do
				local m = incoming[i]
				local txt = tostring(m.text or "")
				local resCode = txt:match("^__RESIGN__:(.+)$")
				if resCode then
					applyRemoteResign(resCode)
				else
					visibleOut[#visibleOut + 1] = m
					local sender = (m.playerId and m.playerId ~= "") and m.playerId or "Opponent"
					pushChatLog(sender, txt, "opponent")
					botPrefs.relayChatText = string.format("%s: %s", sender, txt)
				end
			end
			if #visibleOut > 0 then
				refreshBotCard()
				if not botPrefs.muted and botPrefs.relayChatText ~= "" then
					notify(botPrefs.relayChatText)
				end
			end
			return visibleOut
		end
		return incoming or {}
	end

	function app.getChatHistory()
		local copy = {}
		for i = 1, #botPrefs.chatLog do
			copy[i] = botPrefs.chatLog[i]
		end
		return copy
	end

	function app.setPreset(presetId)
		local p = Engine.preset(presetId)
		local b = Engine.Bots.forPreset(p.id)
		botPrefs.bot = b
		botPrefs.vsCoach = false
		currentPreset = p.id
		currentWeights = Mods.getWeights(b.weights or "balanced")
		gambitBook = (b.gambitBook == true)
		vault.setSetting("vsCoach", false)
		vault.setSetting("botId", b.id)
		vault.setSetting("preset", currentPreset)
		vault.setSetting("weights", currentWeights.id)
		vault.setSetting("gambitBook", gambitBook)
		emitCoachReaction("greeting", { ply = #historyMoves + 1 })
		updateSidebar(pos)
		if refreshPlayPills then refreshPlayPills() end
		notify(string.format("Opponent: %s (%s)", Engine.Bots.displayName(b, botPrefs.customNames[b.id]), p.label))
	end

	function app.setTimeControl(tcId)
		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			local qv = botPrefs.onlineQueue.variant or "standard"
			app.cancelOnlineQueue(true)
			return app.joinOnlineQueue({ variant = qv, timeControl = tcId })
		end
		if isRelayFairPlayLocked() and twoPlayerMode and (relay.enabled and not botPrefs.localGame) then
			notify("Fair Play: Clock cannot be changed mid-match")
			return false
		end
		tcObj = getTC(tcId)
		timeControlId = tcObj.id
		vault.setSetting("timeControl", timeControlId)
		whiteClock, blackClock = tcObj.base, tcObj.base
		clockExpiredResult = nil
		startClockLoop()
		syncBoard()
		notify("Clock: " .. tcObj.label)
		return true
	end

	function app.setTheme(themeId)
		currentTheme = Mods.getTheme(themeId)
		vault.setSetting("theme", currentTheme.id)
		win.applyTheme(currentTheme)
		boardView.applyTheme(currentTheme)
		wcs.Color = Win.color3(currentTheme.accent)
		gns.Color = Win.color3(currentTheme.accent)
		for _, item in ipairs(themedPanels) do
			if item.f then item.f.BackgroundColor3 = Win.color3(currentTheme.panelBg) end
			if item.st then item.st.Color = Win.color3(currentTheme.border) end
		end
		for _, item in ipairs(themedSurfaces) do
			if item.f then item.f.BackgroundColor3 = Win.color3(currentTheme.surfaceBg) end
			if item.st then item.st.Color = Win.color3(currentTheme.border) end
		end
		for _, lbl in ipairs(themedTexts) do
			lbl.TextColor3 = Win.color3(currentTheme.text)
		end
		for _, lbl in ipairs(themedMuted) do
			lbl.TextColor3 = Win.color3(currentTheme.mutedText)
		end
		for _, lbl in ipairs(themedAccents) do
			lbl.TextColor3 = Win.color3(currentTheme.accent)
		end
		refreshTabStyles()
		refreshPlayPills()
		refreshAnalyzeButtonStyle()
		if refreshReviewTabUI then refreshReviewTabUI() end
		if refreshTrainUI then refreshTrainUI() end
		if app.palette then app.palette.applyTheme(currentTheme) end
		notify("Theme: " .. currentTheme.name)
	end

	function app.setWeights(weightId)
		currentWeights = Mods.getWeights(weightId)
		vault.setSetting("weights", currentWeights.id)
		updateSidebar(pos)
		notify("PST Profile: " .. (currentWeights.name or currentWeights.id))
	end

	function app.importFEN(fen)
		local parsed, ferr = Engine.fromFEN(fen)
		if not parsed then
			notify("Invalid FEN: " .. tostring(ferr))
			return false
		end
		app.dismissWelcome(false)
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		botPrefs.gameRecorded = false
		clearTrainingModes()
		pos = parsed
		startFEN = fen
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		boardView.clearArrow()
		boardView.clearMoveBadge()
		syncBoard()
		notify("Imported FEN position")
		return true
	end

	function app.importPGN(pgn)
		local parsed, perr = Engine.importPGN(pgn)
		if not parsed then
			notify("Invalid PGN: " .. tostring(perr))
			return false
		end
		app.dismissWelcome(false)
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		botPrefs.gameRecorded = false
		clearTrainingModes()
		pos = parsed.startFEN and Engine.fromFEN(parsed.startFEN) or Engine.initialPosition()
		startFEN = parsed.startFEN
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		boardView.clearArrow()
		boardView.clearMoveBadge()
		for i = 1, #parsed.moves do
			local m = parsed.moves[i]
			sanLog[#sanLog + 1] = Engine.toSAN(pos, m)
			historyStates[#historyStates + 1] = Engine.applyMove(pos, m)
			historyMoves[#historyMoves + 1] = m
			local k = Engine.positionKey(pos)
			repCounts[k] = (repCounts[k] or 0) + 1
		end
		syncBoard()
		notify("Imported PGN (" .. tostring(#historyMoves) .. " plies)")
		return true
	end

	function app.setPremovesEnabled(flag)
		premovesEnabled = (flag == true)
		vault.setSetting("premovesEnabled", premovesEnabled)
		if not premovesEnabled then
			boardView.clearPremove()
		end
		syncBoard()
		notify(premovesEnabled and "Premoves ON" or "Premoves OFF")
	end

	function app.toggleBlindfold(flag)
		local nextVal = (flag ~= nil) and (flag == true) or (not boardView.isBlindfold())
		boardView.setBlindfold(nextVal)
		notify(nextVal and "Blindfold Mode ON (press B to reveal)" or "Blindfold Mode OFF")
		return nextVal
	end

	function app.startPuzzle(idOrIdx)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Puzzle Trainer disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(false)
		local p = (idOrIdx ~= nil) and Engine.Puzzles.get(idOrIdx) or Engine.Puzzles.get(puzzleCursor + 1)
		if not p then
			notify("Puzzle not found: " .. tostring(idOrIdx))
			return false
		end
		clearTrainingModes()
		if not loadSinglePuzzleInternal(p) then
			return false
		end
		vault.setSetting("lastTrainingPuzzle", p.id)
		notify(string.format("Puzzle: %s (%s · %d) — Find best move!", p.title, p.theme, p.rating))
		return true
	end

	function app.nextPuzzle()
		puzzleCursor = (puzzleCursor % Engine.Puzzles.count()) + 1
		vault.setSetting("puzzleCursor", puzzleCursor)
		return app.startPuzzle(puzzleCursor)
	end

	function app.pickAdaptivePuzzle(themeFilter)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Adaptive Puzzle disabled during live 2P Relay")
			return false
		end
		if themeFilter ~= nil then
			botPrefs.puzzleTheme = tostring(themeFilter)
		end
		local picked = Engine.Trainer.pickAdaptivePuzzle(Engine.Puzzles.list(), puzzleRating, botPrefs.solvedPuzzles, botPrefs.puzzleTheme)
		if not picked then return false end
		local ok = app.startPuzzle(picked.id)
		if ok then
			notify(string.format("Adaptive (%d): %s [%s · %d]", puzzleRating, picked.title, picked.theme, picked.rating))
		end
		return ok, picked
	end

	function app.practiceWeakestTheme()
		if isRelayFairPlayLocked() then return false end
		local rows = Engine.Trainer.summarizeThemeStats(botPrefs.themeStats)
		local theme = rows[1] and rows[1].theme or "All"
		return app.pickAdaptivePuzzle(theme)
	end

	function app.retryMissedPuzzle()
		if isRelayFairPlayLocked() then return false end
		for _, puzzle in ipairs(Engine.Puzzles.list()) do
			if botPrefs.retryPuzzles[puzzle.id] then
				return app.startPuzzle(puzzle.id)
			end
		end
		notify("No missed puzzles to retry yet. Try an adaptive puzzle!")
		return false
	end

	function app.continueTraining()
		if isRelayFairPlayLocked() then return false end
		local last = Engine.Puzzles.get(vault.getSetting("lastTrainingPuzzle", ""))
		if last and (not botPrefs.solvedPuzzles[last.id] or botPrefs.retryPuzzles[last.id]) then
			return app.startPuzzle(last.id)
		end
		for _, puzzle in ipairs(Engine.Puzzles.list()) do
			if botPrefs.retryPuzzles[puzzle.id] then return app.startPuzzle(puzzle.id) end
		end
		return app.pickAdaptivePuzzle("All")
	end

	function app.getThemeStats()
		return Engine.Trainer.summarizeThemeStats(botPrefs.themeStats)
	end

	function app.endgameCoach()
		if isRelayFairPlayLocked() then
			notify("Fair Play: Endgame Coach disabled during live 2P Relay")
			return ""
		end
		local advice = Engine.Trainer.endgameCoachAdvice(Engine, pos, endgameDrill and endgameDrill.item or nil)
		botPrefs.lastCoachAdvice = advice
		notify(advice)
		if refreshReviewTabUI then refreshReviewTabUI() end
		return advice
	end

	function app.exportAnnotatedPGN()
		local _, res = Engine.gameStatus(pos, repCounts)
		local rMoves = reviewData and reviewData.moves or nil
		local mapped = {}
		if rMoves then
			for i = 1, #rMoves do
				local m = rMoves[i]
				mapped[i] = {
					tag = m.label,
					evalAfter = m.afterWhiteScore,
					bestSAN = m.bestSAN,
				}
			end
		end
		return Engine.Trainer.exportAnnotatedPGN(Engine, historyMoves, startFEN, mapped, res or clockExpiredResult or manualGameResult or "*", {
			White = botPrefs.localGame and "White player" or ((humanSide == Engine.WHITE) and "Player" or (botPrefs.vsCoach and botPrefs.coach.name or botPrefs.bot.name)),
			Black = botPrefs.localGame and "Black player" or ((humanSide == Engine.BLACK) and "Player" or (botPrefs.vsCoach and botPrefs.coach.name or botPrefs.bot.name)),
		})
	end

	function app.startPuzzleRush(durationSec)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Puzzle Rush disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(false)
		clearTrainingModes()
		rushState = {
			active = true,
			timeLeft = durationSec or 180,
			strikes = 3,
			score = 0,
			index = 1,
		}
		local firstP = Engine.Puzzles.get(1)
		if not firstP or not loadSinglePuzzleInternal(firstP) then
			rushState = nil
			return false
		end
		startClockLoop()
		notify(string.format("Puzzle Rush Started! %.0fs · 3 strikes (Best %d)", rushState.timeLeft, puzzleRushBest))
		return true
	end

	function app.startCoordDrill(durationSec, fixedSeedSq)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Coordinate Drill disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(false)
		clearTrainingModes()
		local function pickNextSq(prevSq)
			local s = math.random(0, 63)
			if s == prevSq then s = (s + 7) % 64 end
			return s
		end
		coordState = {
			active = true,
			timeLeft = durationSec or 30,
			score = 0,
			misses = 0,
			target = (fixedSeedSq ~= nil) and fixedSeedSq or pickNextSq(-1),
		}
		boardView.setSquareIntercept(function(clickedSq)
			if not coordState or not coordState.active then return end
			if clickedSq == coordState.target then
				coordState.score = coordState.score + 1
				if coordState.score > coordBest then
					coordBest = coordState.score
					vault.setSetting("coordBest", coordBest)
				end
				playSound("move")
				boardView.flashSquare(clickedSq, { 95, 190, 95 })
				coordState.target = pickNextSq(coordState.target)
				updateSidebar(pos)
			else
				coordState.misses = coordState.misses + 1
				playSound("check")
				boardView.flashSquare(clickedSq, { 202, 52, 49 })
				updateSidebar(pos)
			end
		end)
		syncBoard()
		startClockLoop()
		notify("Coord Vision Drill: Click the named square on the board!")
		return true
	end

	function app.stopCoordDrill()
		if coordState then
			coordState.active = false
		end
		coordState = nil
		boardView.setSquareIntercept(nil)
		boardView.clearFlash()
		syncBoard()
		notify("Stopped Coordinate Vision Drill")
	end

	function app.startEndgameDrill(idOrIdx)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Endgame Drill disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(false)
		local eg = Engine.Puzzles.getEndgame(idOrIdx or 1)
		if not eg then
			notify("Endgame drill not found: " .. tostring(idOrIdx))
			return false
		end
		local parsed, ferr = Engine.fromFEN(eg.fen)
		if not parsed then
			notify("Bad endgame FEN: " .. tostring(ferr))
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()
		endgameDrill = { active = true, item = eg }
		pos = parsed
		startFEN = eg.fen
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		humanSide = pos.side
		flipped = (humanSide == Engine.BLACK)
		whiteClock, blackClock = tcObj.base, tcObj.base
		boardView.clearArrow()
		boardView.clearMoveBadge()
		syncBoard()
		startClockLoop()
		notify(string.format("Endgame: %s (%s)", eg.title, eg.goal))
		return true
	end

	function app.startMistakeDrills()
		if isRelayFairPlayLocked() then
			notify("Fair Play: Mistake Drill unlocks at Game Over")
			return false
		end
		if not reviewData or not reviewData.moves or #reviewData.moves == 0 then
			notify("Run 'Analyze Game' first to collect mistakes")
			return false
		end
		app.dismissWelcome(false)
		local items = {}
		local walkPos = startFEN and Engine.fromFEN(startFEN) or Engine.initialPosition()
		for i = 1, #historyMoves do
			local rm = reviewData.moves[i]
			if rm and (rm.classId == "mistake" or rm.classId == "blunder") then
				local preMoveEval = (rm.side == Engine.WHITE) and rm.beforeWhiteCp or -rm.beforeWhiteCp
				items[#items + 1] = {
					ply = i,
					preFEN = Engine.toFEN(walkPos),
					badSAN = rm.san,
					badUCI = rm.uci,
					label = rm.label,
					bestUCI = rm.bestUCI,
					bestSAN = rm.bestSAN,
					side = rm.side,
					bestWinProb = Engine.winProbability(preMoveEval),
				}
			end
			Engine.applyMove(walkPos, historyMoves[i])
		end
		if #items == 0 then
			notify("Clean game! Zero mistakes or blunders to drill.")
			return false
		end
		clearTrainingModes()
		mistakeDrill = {
			active = true,
			index = 1,
			fixed = 0,
			items = items,
		}
		loadMistakeItem(1)
		return true
	end

	function app.startOpeningPractice(uciLine, label, sideToPlay)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Opening Practice disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(false)
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		for tok in tostring(uciLine or ""):gmatch("%S+") do
			local m = Engine.matchUCI(pos, tok)
			if not m then break end
			sanLog[#sanLog + 1] = Engine.toSAN(pos, m)
			historyStates[#historyStates + 1] = Engine.applyMove(pos, m)
			historyMoves[#historyMoves + 1] = m
			local k = Engine.positionKey(pos)
			repCounts[k] = (repCounts[k] or 0) + 1
		end
		humanSide = (sideToPlay ~= nil) and sideToPlay or pos.side
		flipped = (humanSide == Engine.BLACK)
		whiteClock, blackClock = tcObj.base, tcObj.base
		boardView.clearArrow()
		boardView.clearMoveBadge()
		syncBoard()
		startClockLoop()
		notify("Practicing: " .. tostring(label or "Opening") .. " vs " .. Engine.preset(currentPreset).label)
		if pos.side ~= humanSide then
			triggerBotMove()
		end
		return true
	end

	function app.getProfile()
		local unl, tot = Engine.Profile.unlockedCount(botPrefs.profile)
		return {
			profile = botPrefs.profile,
			title = Engine.Profile.getTitle(botPrefs.profile.elo),
			dailyPuzzle = botPrefs.dailyPuzzle,
			dailyKey = botPrefs.dailyKey,
			unlockedCount = unl,
			totalAchievements = tot,
		}
	end

	function app.startDailyPuzzle()
		if isRelayFairPlayLocked() then
			notify("Fair Play: Daily Puzzle disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(false)
		local dp, dKey = Engine.Profile.pickDailyPuzzle(Engine.Puzzles.list())
		botPrefs.dailyPuzzle = dp
		botPrefs.dailyKey = dKey
		if not dp then return false end
		clearTrainingModes()
		if not loadSinglePuzzleInternal(dp) then return false end
		puzzleState.isDaily = true
		notify(string.format("Daily Puzzle (%s): %s (%d)", dKey, dp.title, dp.rating))
		return true
	end

	function app.getVariants()
		return Engine.Variants.list()
	end

	function app.startVariant(variantId, seed)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Variants disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(false)
		local st = Engine.Variants.createState(variantId, seed)
		local parsed, ferr = Engine.fromFEN(st.fen)
		if not parsed then
			notify("Variant FEN error: " .. tostring(ferr))
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()
		botPrefs.variant = st
		botPrefs.gameRecorded = false
		botPrefs.endgameTalked = false
		botPrefs.comebackTalked = false
		botPrefs.prevPlayerEval = nil
		pos = parsed
		startFEN = st.fen
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		lastTelemetry = { score = 0, depth = 0, nodes = 0 }
		analysisLineText = ""
		whiteClock, blackClock = tcObj.base, tcObj.base
		boardView.clearArrow()
		boardView.clearMoveBadge()
		if st.id ~= "standard" then
			emitCoachReaction("variant_start", { ply = 1, openingName = st.name })
			emitBotBanter("variant_start", { ply = 1, openingName = st.name })
		else
			emitCoachReaction("greeting", { ply = 1 })
		end
		syncBoard()
		startClockLoop()
		notify("Variant: " .. st.name .. (st.seed and (" #" .. tostring(st.seed)) or ""))
		if not analysisMode and not twoPlayerMode and pos.side ~= humanSide then
			triggerBotMove()
		end
		return true, st
	end

	function app.startBobbyFischerMode(seed)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Variants disabled during an active 2P Relay game")
			return false
		end
		if Mods.getWeights("fischer_classical") then
			currentWeights = Mods.getWeights("fischer_classical")
			vault.setSetting("weights", currentWeights.id)
		end
		return app.startVariant("chess960", seed)
	end

	function app.toggleBobbyFischerMode()
		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			local nextV = (botPrefs.onlineQueue.variant == "chess960") and "standard" or "chess960"
			botPrefs.onlineQueue.variant = nextV
			app.cancelOnlineQueue(true)
			return app.joinOnlineQueue({ variant = nextV, timeControl = timeControlId })
		end
		if isRelayFairPlayLocked() then
			notify("Fair Play: Variant changes locked until active match ends")
			return false
		end
		local isCur = (botPrefs.variant and botPrefs.variant.id == "chess960")
		if isCur then
			return app.startVariant("standard")
		end
		return app.startBobbyFischerMode()
	end

	local function applyOnlineMatch(match)
		queueToken = queueToken + 1
		botPrefs.onlineQueue = nil
		local mVar = (match.variant == "chess960") and "chess960" or "standard"
		local mTC = match.timeControl or timeControlId
		local mSeed = (mVar == "chess960") and (tonumber(match.seed) or 0) or nil
		local assignedSide = (tonumber(match.side) == -1) and Engine.BLACK or Engine.WHITE

		tcObj = getTC(mTC)
		timeControlId = tcObj.id
		vault.setSetting("timeControl", timeControlId)

		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()

		botPrefs.relayConnection = { status = "connecting", pollFailures = 0 }
		botPrefs.onlineMatch = {
			roomId = tostring(match.roomId or "default"),
			opponentId = tostring(match.opponentId or "Opponent"),
			variant = mVar,
			timeControl = timeControlId,
			seed = mSeed,
			side = assignedSide,
		}
		botPrefs.gameRecorded = false
		botPrefs.endgameTalked = false
		botPrefs.comebackTalked = false
		botPrefs.prevPlayerEval = nil
		botPrefs.relayChatText = ""
		botPrefs.chatLog = {}

		local st = Engine.Variants.createState(mVar, mSeed)
		botPrefs.variant = st
		if mVar == "chess960" then
			pos = Engine.fromFEN(st.fen)
			startFEN = st.fen
		else
			pos = Engine.initialPosition()
			startFEN = nil
		end
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		lastTelemetry = { score = 0, depth = 0, nodes = 0 }
		analysisLineText = ""
		whiteClock, blackClock = tcObj.base, tcObj.base

		humanSide = assignedSide
		flipped = (humanSide == Engine.BLACK)
		vault.setSetting("flipped", flipped)

		botPrefs.localGame = false
		twoPlayerMode = true
		relay.configure({ roomId = botPrefs.onlineMatch.roomId })
		relay.lastPly = 0
		relay.lastChatId = 0

		boardView.clearArrow()
		boardView.clearMoveBadge()
		enforceRelayFairPlay(true)
		refreshBotCard()
		syncBoard()
		startClockLoop()
		startRelayPoller()

		local sideStr = (humanSide == Engine.WHITE) and "White" or "Black"
		local vStr = (mVar == "chess960") and ("Fischer 960 #" .. tostring(mSeed or 0)) or "Standard"
		notify(string.format("MATCH FOUND vs %s! %s · %s · %s — Fair Play Lock ON", botPrefs.onlineMatch.opponentId, sideStr, vStr, tcObj.short))
		return true
	end

	function app.pollOnlineQueueOnce()
		if not botPrefs.onlineQueue or not botPrefs.onlineQueue.active then
			return nil
		end
		local queue = botPrefs.onlineQueue
		local ok, res = relay.pollQueue()
		if not app.alive or botPrefs.onlineQueue ~= queue or not queue.active then
			return nil
		end
		if not ok or type(res) ~= "table" then
			queue.connection = "retrying"
			queue.failures = math.min((queue.failures or 0) + 1, 5)
			refreshBotCard()
			return res
		end
		queue.connection = "searching"
		queue.failures = 0
		if ok and type(res) == "table" then
			if res.status == "matched" and res.roomId then
				applyOnlineMatch(res)
				return res
			elseif res.status == "waiting" then
				botPrefs.onlineQueue.waiting = tonumber(res.waiting) or 1
				refreshBotCard()
			elseif res.status == "idle" then
				local qv = botPrefs.onlineQueue.variant
				local qtc = botPrefs.onlineQueue.timeControl
				local jok, jres = relay.joinQueue({ variant = qv, timeControl = qtc })
				if not app.alive or botPrefs.onlineQueue ~= queue or not queue.active then
					return nil
				end
				if not jok then
					queue.connection = "retrying"
					queue.failures = 1
					refreshBotCard()
				end
				if jok and type(jres) == "table" and jres.status == "matched" and jres.roomId then
					applyOnlineMatch(jres)
					return jres
				end
			end
		end
		return res
	end

	local function startQueuePoller()
		queueToken = queueToken + 1
		local myQueue = queueToken
		if type(task) ~= "table" or type(task.spawn) ~= "function" or type(task.wait) ~= "function" then
			return
		end
		spawnTask(function()
			while app.alive and myQueue == queueToken and botPrefs.onlineQueue and botPrefs.onlineQueue.active do
				local failures = botPrefs.onlineQueue.failures or 0
				waitFrame(math.min(1.4 * (2 ^ failures), 20))
				if not app.alive or myQueue ~= queueToken or not botPrefs.onlineQueue or not botPrefs.onlineQueue.active then
					break
				end
				app.pollOnlineQueueOnce()
			end
		end)
	end

	function app.joinOnlineQueue(opts)
		opts = opts or {}
		if isGameEnded() == false and twoPlayerMode and (relay.enabled and not botPrefs.localGame) and not (botPrefs.onlineQueue and botPrefs.onlineQueue.active) then
			notify("Finish or Resign your active live match before queueing")
			return false
		end
		app.dismissWelcome(false)
		if relay.mode == "none" and relay.baseUrl == "" and relay.hasHttpTransport and relay.hasHttpTransport() then
			relay.configure({ baseUrl = Relay.DEFAULT_URL })
		end
		local qVar = opts.variant or ((botPrefs.variant and botPrefs.variant.id == "chess960") and "chess960" or "standard")
		local qTC = opts.timeControl or timeControlId
		if opts.timeControl then
			tcObj = getTC(qTC)
			timeControlId = tcObj.id
			vault.setSetting("timeControl", timeControlId)
		end

		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		relayToken = relayToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = false
		botPrefs.threatsOn = false
		botPrefs.onlineMatch = nil
		botPrefs.onlineQueue = {
			active = true,
			variant = qVar,
			timeControl = qTC,
			waiting = 1,
			connection = "connecting",
			failures = 0,
		}
		local queue = botPrefs.onlineQueue
		enforceRelayFairPlay(true)
		refreshBotCard()
		syncBoard()
		notify(string.format("Joining Online Queue (%s · %s)... Fair Play Lock ON", qVar == "chess960" and "Fischer 960" or "Standard", tcObj.short))

		local joinedSync = nil
		spawnTask(function()
			local ok, res = relay.joinQueue({
				variant = qVar,
				timeControl = qTC,
				seed = opts.seed,
				forceHostSide = opts.forceHostSide,
			})
			if not app.alive or botPrefs.onlineQueue ~= queue or not queue.active then
				-- A cancelled request may have reached the server after cancellation.
				-- Do not cancel a newer queue that reuses this player id.
				if not botPrefs.onlineQueue and ok then pcall(relay.cancelQueue) end
				return
			end
			if not ok then
				botPrefs.onlineQueue = nil
				refreshBotCard()
				syncBoard()
				notify("Online Queue error: " .. tostring(res))
				joinedSync = false
				return
			end
			if type(res) == "table" and res.status == "matched" and res.roomId then
				applyOnlineMatch(res)
				joinedSync = res
				return
			end
			if botPrefs.onlineQueue then
				botPrefs.onlineQueue.waiting = (type(res) == "table" and tonumber(res.waiting)) or 1
				botPrefs.onlineQueue.connection = "searching"
			end
			refreshBotCard()
			syncBoard()
			startQueuePoller()
			notify(string.format("Queueing (%s · %s)... %d waiting (click Online to cancel)", qVar == "chess960" and "Fischer 960" or "Standard", tcObj.short, botPrefs.onlineQueue and botPrefs.onlineQueue.waiting or 1))
			joinedSync = res
		end)
		return joinedSync ~= false, joinedSync
	end

	function app.cancelOnlineQueue(silent)
		queueToken = queueToken + 1
		local wasActive = (botPrefs.onlineQueue ~= nil and botPrefs.onlineQueue.active == true)
		botPrefs.onlineQueue = nil
		if wasActive then
			spawnTask(function()
				pcall(relay.cancelQueue)
			end)
		end
		refreshBotCard()
		syncBoard()
		if not silent and wasActive then
			notify("Cancelled Online Queue")
		end
		return wasActive
	end

	function app.toggleThreatScanner(flag)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Threat Scanner disabled during live 2P Relay")
			return false
		end
		botPrefs.threatsOn = (flag ~= nil) and (flag == true) or (not botPrefs.threatsOn)
		syncBoard()
		local th = Engine.Explorer.findThreats(pos)
		if botPrefs.threatsOn then
			local hang = 0
			for i = 1, #th do if th[i].hanging then hang = hang + 1 end end
			notify(string.format("Threat Scan ON: %d hanging, %d attacked piece(s)", hang, #th))
		else
			notify("Threat Scan OFF")
		end
		return botPrefs.threatsOn, th
	end

	function app.exploreOpenings(limit)
		if isRelayFairPlayLocked() then
			return {}, "fair-play-lock"
		end
		return Engine.Explorer.explore(pos, limit or 8)
	end

	function app.getPositionalReport()
		if isRelayFairPlayLocked() then
			return nil, "fair-play-lock"
		end
		return Engine.Explorer.positionalReport(pos)
	end

	function app.toggleBlunderGuard(flag)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Blunder Guard disabled during live 2P Relay")
			return false
		end
		botPrefs.blunderGuard = (flag ~= nil) and (flag == true) or (not botPrefs.blunderGuard)
		botPrefs.pendingBlunder = nil
		vault.setSetting("blunderGuard", botPrefs.blunderGuard)
		if refreshReviewTabUI then refreshReviewTabUI() end
		notify(botPrefs.blunderGuard and "Blunder Guard ON (warns before dropping 250+ cp)" or "Blunder Guard OFF")
		return botPrefs.blunderGuard
	end

	function app.getGauntletStatus()
		return Engine.Gauntlet.summary(botPrefs.gauntlet), botPrefs.gauntlet
	end

	function app.startGauntletMatch(stageIdx)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Gauntlet disabled during active 2P Relay")
			return false
		end
		app.dismissWelcome(false)
		local st
		if stageIdx then
			local idx = math.max(1, math.min(#Engine.Gauntlet.STAGES, math.floor(tonumber(stageIdx) or 1)))
			st = Engine.Gauntlet.STAGES[idx]
		else
			st = Engine.Gauntlet.currentStage(botPrefs.gauntlet)
		end
		botPrefs.gauntletActive = true
		if st.kind == "coach" then
			app.challengeCoach(st.id)
		else
			app.setBot(st.id)
			app.newGame()
		end
		notify("GAUNTLET " .. st.name .. " (" .. st.medal .. ") — Win to advance!")
		return true, st
	end

	function app.enterBoardEditor(fromCurrentPos)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Board Editor disabled during live 2P Relay")
			return false
		end
		app.dismissWelcome(false)
		clearTrainingModes()
		botPrefs.editor = Engine.Studies.createEditorState(fromCurrentPos ~= false and pos or Engine.initialPosition())
		boardView.setSquareIntercept(function(sq)
			local cur = botPrefs.editor.board[sq] or 0
			local brush = botPrefs.editor.selectedPiece or Engine.P_QUEEN
			botPrefs.editor.board[sq] = (cur == brush) and 0 or brush
			syncBoard()
		end)
		syncBoard()
		notify("Board Editor ON — click squares to place/remove " .. tostring(botPrefs.editor.selectedPiece) .. "; use Ctrl+K or Edit Board to apply!")
		return true
	end

	function app.editorPlacePiece(sqOrName, pieceCode)
		if not botPrefs.editor or not botPrefs.editor.active then
			app.enterBoardEditor(true)
		end
		local sq = (type(sqOrName) == "string") and Engine.parseSquare(sqOrName) or tonumber(sqOrName)
		if pieceCode ~= nil then
			botPrefs.editor.selectedPiece = pieceCode
		end
		local ok = Engine.Studies.setEditorPiece(botPrefs.editor, sq, botPrefs.editor.selectedPiece)
		syncBoard()
		return ok
	end

	function app.editorToggleSide()
		if not botPrefs.editor or not botPrefs.editor.active then return false end
		botPrefs.editor.side = (botPrefs.editor.side == Engine.WHITE) and Engine.BLACK or Engine.WHITE
		syncBoard()
		return botPrefs.editor.side
	end

	function app.editorClear()
		if not botPrefs.editor or not botPrefs.editor.active then return false end
		Engine.Studies.clearEditorBoard(botPrefs.editor)
		syncBoard()
		return true
	end

	function app.editorReset()
		if not botPrefs.editor or not botPrefs.editor.active then return false end
		Engine.Studies.resetEditorBoard(botPrefs.editor)
		syncBoard()
		return true
	end

	function app.exitBoardEditor(applyToGame)
		if not botPrefs.editor then return false end
		local ed = botPrefs.editor
		if applyToGame ~= false then
			local ok, errMsg = Engine.Studies.validateEditor(ed)
			if not ok then
				notify("Cannot apply custom position: " .. tostring(errMsg))
				return false, errMsg
			end
			local customFen = Engine.Studies.editorToFEN(ed)
			boardView.setSquareIntercept(nil)
			botPrefs.editor = nil
			local okLoad = app.importFEN(customFen)
			if okLoad then
				notify("Custom Board Editor FEN loaded cleanly!")
			end
			return okLoad
		end
		boardView.setSquareIntercept(nil)
		botPrefs.editor = nil
		syncBoard()
		notify("Exited Board Editor")
		return true
	end

	function app.listStudies()
		return Engine.Studies.listStudies(), botPrefs.studyChapters
	end

	function app.startStudy(idOrIdx)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Studies disabled during live 2P Relay")
			return false
		end
		app.dismissWelcome(false)
		local target = nil
		for _, ch in ipairs(botPrefs.studyChapters or {}) do
			if ch.id == idOrIdx or ch.title == idOrIdx then
				target = ch
				break
			end
		end
		target = target or Engine.Studies.getStudy(idOrIdx or 1)
		local compiled, errMsg = Engine.Studies.compileStudy(target)
		if not compiled then
			notify("Study error: " .. tostring(errMsg))
			return false, errMsg
		end
		clearTrainingModes()
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = true
		reviewIdx = nil
		reviewData = nil
		pos = Engine.clone(compiled.positions[0])
		startFEN = compiled.startFEN
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		for i = 1, #compiled.moves do
			local m = compiled.moves[i]
			sanLog[i] = compiled.sans[i]
			historyMoves[i] = m
			local beforeSnap = Engine.clone(compiled.positions[i - 1])
			local stateBefore = Engine.applyMove(beforeSnap, m)
			historyStates[i] = stateBefore
		end
		pos = Engine.clone(compiled.positions[#compiled.moves] or compiled.positions[0])
		reviewIdx = 0
		botPrefs.activeStudy = { compiled = compiled, ply = 0 }
		botPrefs.syncAchievements({ studyOpened = true }, notify)
		syncBoard()
		notify("Study: " .. compiled.title .. " — Step moves with Left/Right or StepStudy!")
		return true, compiled
	end

	function app.stepStudy(delta)
		if not botPrefs.activeStudy or not botPrefs.activeStudy.compiled then
			return false
		end
		local maxPly = #botPrefs.activeStudy.compiled.moves
		local nextPly = math.max(0, math.min(maxPly, (botPrefs.activeStudy.ply or 0) + (delta or 1)))
		botPrefs.activeStudy.ply = nextPly
		reviewIdx = nextPly
		syncBoard()
		local noteStr = botPrefs.activeStudy.compiled.notes[nextPly]
		if noteStr then
			notify(string.format("Move %d: %s", nextPly, noteStr))
		end
		return nextPly, noteStr
	end

	function app.saveStudyChapter(title)
		local uciTokens = {}
		for i = 1, #historyMoves do
			uciTokens[#uciTokens + 1] = Engine.toUCI(historyMoves[i])
		end
		local list, ch = Engine.Studies.addChapter(botPrefs.studyChapters, {
			title = title,
			startFEN = startFEN,
			uciLine = table.concat(uciTokens, " "),
		})
		botPrefs.studyChapters = list
		vault.setSetting("studyChapters", list)
		botPrefs.syncAchievements({ studyOpened = true }, notify)
		if refreshReviewTabUI then refreshReviewTabUI() end
		notify("Saved Study Chapter: " .. ch.title)
		return ch
	end

	function app.getState()
		return {
			activeTab = activeTab,
			welcomeVisible = welcomeVisible,
			onboardingSeen = onboardingSeen,
			humanSide = humanSide,
			flipped = flipped,
			preset = currentPreset,
			moveCount = #historyMoves,
			fullscreen = win.isFullscreen and win.isFullscreen() or false,
			minimized = win.isMinimized and win.isMinimized() or false,
			vsCoach = botPrefs.vsCoach == true,
			storageBackend = vault.backend,
			profile = botPrefs.profile,
			title = Engine.Profile.getTitle(botPrefs.profile.elo),
			variant = botPrefs.variant,
			threatsOn = botPrefs.threatsOn == true,
			blunderGuard = botPrefs.blunderGuard == true,
			gauntlet = Engine.Gauntlet.summary(botPrefs.gauntlet),
			editorActive = (botPrefs.editor ~= nil and botPrefs.editor.active == true),
			studyActive = (botPrefs.activeStudy ~= nil),
			studyChaptersCount = #(botPrefs.studyChapters or {}),
			bot = {
				id = botPrefs.bot.id,
				name = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id]),
				defaultName = botPrefs.bot.name,
				elo = botPrefs.bot.elo,
				title = botPrefs.bot.title,
				lastMessage = botPrefs.lastMessage,
				lastBotLine = botPrefs.lastBotLine,
				relayChatText = botPrefs.relayChatText,
				chatCount = #botPrefs.chatLog,
				chatMuted = botPrefs.muted,
				record = vault.getBotMatchup(botPrefs.bot.id),
			},
			coach = {
				id = botPrefs.coach.id,
				name = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]),
				defaultName = botPrefs.coach.name,
				title = botPrefs.coach.title,
				modelPreset = Engine.Coaches.MODEL_PRESET,
				modelElo = Engine.Coaches.MODEL_ELO,
				lastMessage = botPrefs.lastMessage,
				lastEval = botPrefs.lastCoachEval,
				streak = botPrefs.coachStreak,
				chatMuted = botPrefs.muted,
				stats = vault.getCoachStats(botPrefs.coach.id),
			},
			career = vault.getCareerSummary(),
			analysisMode = analysisMode,
			twoPlayerMode = twoPlayerMode,
			localGame = botPrefs.localGame == true and twoPlayerMode,
			relayLocked = isRelayFairPlayLocked(),
			gameOver = isGameEnded(),
			onlineQueue = botPrefs.onlineQueue,
			onlineMatch = botPrefs.onlineMatch,
			relayConnection = {
				status = botPrefs.relayConnection.status,
				pollFailures = botPrefs.relayConnection.pollFailures,
				moveStatus = botPrefs.relayConnection.moveStatus,
				moveUnconfirmed = botPrefs.relayConnection.moveUnconfirmed == true,
				resignStatus = botPrefs.relayConnection.resignStatus,
			},
			premovesEnabled = premovesEnabled,
			premove = boardView and boardView.getPremove() or nil,
			blindfold = boardView and boardView.isBlindfold() or false,
			lesson = lessonState and {
				active = lessonState.active,
				stageId = lessonState.stage.id,
				stepIdx = lessonState.stepIdx,
				stepSolved = lessonState.stepSolved,
				completed = lessonState.completed,
				targetsLeft = #lessonState.targets,
				feedback = lessonState.feedback,
			} or nil,
			repertoire = repState and {
				active = repState.active,
				courseId = repState.course.id,
				mode = repState.mode,
				lineId = repState.activeLine and repState.activeLine.id or nil,
				plyIdx = repState.plyIdx,
				hintTier = repState.hintTier,
				cleanSolve = repState.cleanSolve,
				finished = repState.finished,
				feedback = repState.feedback,
				srs = repertoireSRS,
			} or nil,
			puzzle = puzzleState and {
				id = puzzleState.puzzle.id,
				title = puzzleState.puzzle.title,
				solved = puzzleState.solved,
				mistakes = puzzleState.mistakes,
				step = puzzleState.step,
				rating = puzzleRating,
				streak = puzzleStreak,
			} or nil,
			rush = rushState and {
				active = rushState.active,
				score = rushState.score,
				strikes = rushState.strikes,
				best = puzzleRushBest,
				timeLeft = rushState.timeLeft,
			} or nil,
			coord = coordState and {
				active = coordState.active,
				score = coordState.score,
				misses = coordState.misses,
				best = coordBest,
				target = Engine.squareName(coordState.target),
			} or nil,
			mistakeDrill = mistakeDrill and {
				active = mistakeDrill.active,
				index = mistakeDrill.index,
				fixed = mistakeDrill.fixed,
				total = #mistakeDrill.items,
			} or nil,
			endgame = endgameDrill and endgameDrill.item or nil,
			reviewSummary = reviewData,
			opening = Engine.detectOpening(historyMoves, startFEN, reviewIdx),
		}
	end

	function app.stepReview(delta)
		if #historyMoves == 0 then return end
		if delta == "start" then
			reviewIdx = 0
		elseif delta == "end" then
			reviewIdx = nil
		elseif type(delta) == "number" then
			local base = (reviewIdx ~= nil) and reviewIdx or #historyMoves
			local nextIdx = math.max(0, math.min(#historyMoves, base + delta))
			reviewIdx = (nextIdx >= #historyMoves) and nil or nextIdx
		end
		syncBoard()
		local activeIdx = (reviewIdx ~= nil) and reviewIdx or #historyMoves
		if reviewIdx ~= nil then
			local info = reviewData and reviewData.moves[activeIdx]
			if info then
				local bestExtra = (info.bestSAN and info.bestSAN ~= info.san and (info.classId == "inaccuracy" or info.classId == "mistake" or info.classId == "blunder"))
					and (" · Best: " .. info.bestSAN) or ""
				notify(string.format("#%d %s (%s%s)%s", activeIdx, info.san, info.label, info.symbol ~= "" and (" " .. info.symbol) or "", bestExtra))
			else
				notify(string.format("Review: ply %d / %d", reviewIdx, #historyMoves))
			end
		else
			notify("Returned to live position")
		end
	end

	function app.unload()
		if not app.alive then return end
		app.alive = false
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		relayToken = relayToken + 1
		queueToken = queueToken + 1
		clockToken = clockToken + 1
		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			botPrefs.onlineQueue = nil
			pcall(relay.cancelQueue)
		end
		botThinking = false
		win.destroy()
		if type(context.onUnload) == "function" then
			pcall(context.onUnload)
		end
	end

	-- Review controls & 3x2 Play buttons
	makeStyledButton(reviewBar, "|<", function() app.stepReview("start") end)
	makeStyledButton(reviewBar, "<",  function() app.stepReview(-1) end)
	makeStyledButton(reviewBar, ">",  function() app.stepReview(1) end)
	makeStyledButton(reviewBar, ">|", function() app.stepReview("end") end)

	newGameBtn = makeStyledButton(btnGrid, "New Game", app.newGame)
	rematchBtn = makeStyledButton(btnGrid, "Rematch", function() app.rematch(true) end)
	undoBtn = makeStyledButton(btnGrid, "Undo", app.undo)
	makeStyledButton(btnGrid, "Flip Side", app.flipBoard)
	analyzeBtn = makeStyledButton(btnGrid, "Analyze", app.toggleAnalysis)
	hintBtn = makeStyledButton(btnGrid, "Hint", showHintArrow)
	botPrefs.botBtn = makeStyledButton(btnGrid, "Bot", function() app.cycleBot(1) end)
	makeStyledButton(btnGrid, "Resign", app.resign)
	refreshBotCard()
	refreshAnalyzeButtonStyle()

	-- Command Palette submenus & full command registry
	local function buildCoachSubmenu()
		local sub = {}
		for _, c in ipairs(Engine.Coaches.list()) do
			local curTag = (botPrefs.coach.id == c.id) and " [ACTIVE]" or ""
			local cName = Engine.Coaches.displayName(c, botPrefs.customCoachNames[c.id])
			local cs = vault.getCoachStats(c.id)
			sub[#sub + 1] = {
				category = "2100+ AI",
				label = string.format("Coach %s — %s · Beat %dx (%d-%d-%d)%s", cName, c.title, cs.vsWins or 0, cs.wins or 0, cs.losses or 0, cs.draws or 0, curTag),
				keywords = "coach personality mentor expert sunny marco nadia rex " .. c.id .. " " .. c.name .. " " .. cName,
				run = function() app.setCoach(c.id) end,
			}
		end
		return sub
	end

	local function buildBotSubmenu()
		local sub = {}
		for _, b in ipairs(Engine.Bots.list()) do
			local curTag = (not botPrefs.vsCoach and botPrefs.bot.id == b.id) and " [ACTIVE]" or ""
			local dName = Engine.Bots.displayName(b, botPrefs.customNames[b.id])
			local bm = vault.getBotMatchup(b.id)
			sub[#sub + 1] = {
				category = "~" .. tostring(b.elo),
				label = string.format("%s — %s (%dW-%dL-%dD)%s", dName, b.title, bm.wins or 0, bm.losses or 0, bm.draws or 0, curTag),
				keywords = "bot opponent persona " .. b.id .. " " .. b.name .. " " .. dName .. " " .. b.title,
				run = function() app.setBot(b.id) end,
			}
		end
		return sub
	end

	local function buildStatsSubmenu()
		local s = vault.getCareerSummary()
		local sub = {
			{
				category = "Storage",
				label = string.format("Backend: %s · Saved PGNs: %d · Graded Moves: %d (!! %d / ?? %d)", tostring(s.backend), s.savedGames, s.movesGraded, s.brilliancies, s.blunders),
				keywords = "vault backend executor writefile readfile studio memory",
				run = function() notify("Vault backend: " .. tostring(s.backend)) end,
			},
			{
				category = "Summary",
				label = string.format("Bots Total: %dW-%dL-%dD (%d games) | Coaches Beaten: %dx (%d games)", s.botWins, s.botLosses, s.botDraws, s.botGames, s.coachBeatenCount, s.coachVsGames),
				keywords = "career totals bots coaches beaten wins losses",
				run = function() notify(string.format("Bots %d-%d-%d | Beat Coaches %dx", s.botWins, s.botLosses, s.botDraws, s.coachBeatenCount)) end,
			},
		}
		for _, b in ipairs(Engine.Bots.list()) do
			local bm = vault.getBotMatchup(b.id)
			local dName = Engine.Bots.displayName(b, botPrefs.customNames[b.id])
			sub[#sub + 1] = {
				category = "Bot ~" .. tostring(b.elo),
				label = string.format("vs %s: %dW-%dL-%dD · Streak %d (Best %d)", dName, bm.wins or 0, bm.losses or 0, bm.draws or 0, bm.streak or 0, bm.bestStreak or 0),
				keywords = "bot matchup stats " .. b.id .. " " .. dName,
				run = function() app.setBot(b.id) end,
			}
		end
		for _, c in ipairs(Engine.Coaches.list()) do
			local cs = vault.getCoachStats(c.id)
			local cName = Engine.Coaches.displayName(c, botPrefs.customCoachNames[c.id])
			sub[#sub + 1] = {
				category = "Coach",
				label = string.format("Coach %s: Beat %dx (%d-%d-%d) | Coached %dW-%dL-%dD · Graded %d", cName, cs.vsWins or 0, cs.vsWins or 0, cs.vsLosses or 0, cs.vsDraws or 0, cs.wins or 0, cs.losses or 0, cs.draws or 0, cs.movesGraded or 0),
				keywords = "coach beat stats graded " .. c.id .. " " .. cName,
				run = function() app.challengeCoach(c.id) end,
			}
		end
		return sub
	end

	local function buildLevelSubmenu()
		local sub = {}
		for _, preset in ipairs(Engine.PRESETS) do
			local activeTag = (preset.id == currentPreset) and " [ACTIVE]" or ""
			sub[#sub + 1] = {
				category = "AI ELO",
				label = preset.label .. activeTag,
				keywords = "elo bot level difficulty " .. preset.id,
				run = function() app.setPreset(preset.id) end,
			}
		end
		return sub
	end

	local function buildLessonSubmenu()
		local sub = {}
		for _, st in ipairs(Engine.Lessons.list()) do
			local tag = learnProgress[st.id] and " [DONE]" or ""
			sub[#sub + 1] = {
				category = "Learn",
				label = string.format("#%d %s — %s%s", st.order, st.title, st.subtitle, tag),
				keywords = "learn chess tutorial " .. st.id .. " " .. st.unit .. " " .. st.title,
				run = function() app.startLesson(st.id, 1) end,
			}
		end
		return sub
	end

	local function buildCourseSubmenu()
		local sub = {
			{
				category = "SRS",
				label = "Review Next Due Opening Line (Spaced Repetition)",
				keywords = "due srs spaced repetition openings",
				run = app.startNextDueOpening,
			},
		}
		for _, c in ipairs(Engine.Repertoire.list()) do
			local m, _, tot = Engine.Repertoire.courseMastery(repertoireSRS, c.id)
			sub[#sub + 1] = {
				category = c.eco,
				label = string.format("%s (%s · %d/%d Lv3+) — Blueprint & Drill", c.name, (c.side == Engine.WHITE) and "White" or "Black", m, tot),
				keywords = "repertoire blueprint srs " .. c.id .. " " .. c.name,
				run = function() app.startOpeningCourse(c.id, "blueprint") end,
			}
		end
		return sub
	end

	local function buildPuzzleSubmenu()
		local sub = {
			{ category = "Trainer", label = string.format("Next Puzzle (Rating %d · Streak %d)", puzzleRating, puzzleStreak), keywords = "next puzzle trainer rating", run = app.nextPuzzle },
			{ category = "Trainer", label = string.format("Start Puzzle Rush 3:00 (Best %d)", puzzleRushBest), keywords = "puzzle rush timed sprint strikes", run = function() app.startPuzzleRush(180) end },
			{ category = "Trainer", label = string.format("Matched Puzzle (~%d Rating)", puzzleRating), keywords = "matched rating puzzle", run = function() local p = Engine.Puzzles.byRating(puzzleRating); if p then app.startPuzzle(p.id) end end },
		}
		for idx, p in ipairs(Engine.Puzzles.list()) do
			sub[#sub + 1] = {
				category = p.theme,
				label = string.format("#%d %s (%d)", idx, p.title, p.rating),
				keywords = p.id .. " " .. p.theme .. " " .. p.title .. " " .. tostring(p.rating),
				run = function() app.startPuzzle(p.id) end,
			}
		end
		return sub
	end

	local function buildEndgameSubmenu()
		local sub = {}
		for idx, eg in ipairs(Engine.Puzzles.listEndgames()) do
			sub[#sub + 1] = {
				category = eg.category,
				label = string.format("#%d %s (%s)", idx, eg.title, eg.goal),
				keywords = eg.id .. " " .. eg.category .. " " .. eg.title .. " endgame",
				run = function() app.startEndgameDrill(eg.id) end,
			}
		end
		return sub
	end

	local function buildOpeningSubmenu()
		local sub = {}
		local all = Engine.listOpenings()
		for i = 1, #all do
			local op = all[i]
			local playAsBlack = (op.plyCount % 2 == 1)
			local sideLabel = playAsBlack and "Black" or "White"
			local sideNum = playAsBlack and Engine.BLACK or Engine.WHITE
			sub[#sub + 1] = {
				category = op.eco,
				label = string.format("%s · %s (Play %s)", op.eco, op.name, sideLabel),
				keywords = op.eco .. " " .. op.name .. " " .. op.uciLine .. " opening gambit",
				run = function() app.startOpeningPractice(op.uciLine, op.eco .. " " .. op.name, sideNum) end,
			}
		end
		return sub
	end

	local function buildCommands()
		local locked = isRelayFairPlayLocked()
		local lockTag = locked and " [LOCKED in Live Relay]" or ""
		local cmds = {
			{ category = "Profile", label = string.format("Player Profile: [%s] %d Elo · %d/%d Achievements...", Engine.Profile.getTitle(botPrefs.profile.elo).code, botPrefs.profile.elo, select(1, Engine.Profile.unlockedCount(botPrefs.profile)), #Engine.Profile.ACHIEVEMENTS), keywords = "profile elo rank title badges achievements daily streak", placeholder = "Inspect achievements & profile stats...", submenu = function()
				local pr = app.getProfile()
				local sub = {
					{ category = pr.title.code, label = string.format("%s · %d Elo (Peak %d) · %dW-%dL-%dD · Daily Streak %d", pr.title.name, pr.profile.elo, pr.profile.peakElo or pr.profile.elo, pr.profile.wins or 0, pr.profile.losses or 0, pr.profile.draws or 0, pr.profile.dailyStreak or 0), run = function() notify(string.format("[%s] %d Elo", pr.title.code, pr.profile.elo)) end },
				}
				for _, ach in ipairs(Engine.Profile.ACHIEVEMENTS) do
					local got = pr.profile.achievements[ach.id] ~= nil
					sub[#sub + 1] = {
						category = got and "UNLOCKED" or "LOCKED",
						label = (got and "[DONE] " or "[ ] ") .. ach.name .. " — " .. ach.desc,
						run = function() notify((got and "Unlocked: " or "Locked: ") .. ach.name) end,
					}
				end
				return sub
			end },
			{ category = "Variants", label = "Chess Variants & Odds (Chess960, KOTH, Three-Check, Handicap)..." .. lockTag, keywords = "variant chess960 fischer random king of the hill koth three check odds handicap", placeholder = "Pick a variant or handicap...", submenu = function()
				local sub = {
					{ category = "960", label = "Chess960 (Random Seed 0-959)", keywords = "chess960 fischer random", run = function() app.startVariant("chess960") end },
				}
				for _, v in ipairs(Engine.Variants.list()) do
					if v.id ~= "chess960" then
						sub[#sub + 1] = {
							category = "Variant",
							label = v.name .. " — " .. v.desc,
							keywords = v.id .. " " .. v.name,
							run = function() app.startVariant(v.id) end,
						}
					end
				end
				return sub
			end },
			{ category = "Trainer", label = "Adaptive Puzzle Picker (Matches Your Rating & Themes)..." .. lockTag, keywords = "adaptive puzzle rating theme fork pin mate sacrifice", submenu = function()
				local sub = {}
				for _, th in ipairs(Engine.Trainer.listPuzzleThemes(Engine.Puzzles.list())) do
					sub[#sub + 1] = {
						category = "Theme",
						label = (th == "All") and string.format("Adaptive All Themes (Target %d)", puzzleRating) or ("Theme: " .. th),
						keywords = "adaptive puzzle " .. th,
						run = function() app.pickAdaptivePuzzle(th) end,
					}
				end
				return sub
			end },
			{ category = "Trainer", label = "Endgame Coach Plan & Opposition Guide" .. lockTag, keywords = "endgame coach advice plan opposition king lucena", run = function() app.endgameCoach() end },
			{ category = "Export", label = "Export Annotated PGN ([%eval] + Glyphs)" .. lockTag, keywords = "export pgn eval annotated glyphs review", run = function()
				local apgn = app.exportAnnotatedPGN()
				notify("Exported Annotated PGN (" .. tostring(#apgn) .. " chars)")
				if refreshReviewTabUI then refreshReviewTabUI() end
			end },
			{ category = "Tactics", label = (botPrefs.threatsOn and "Disable Hanging-Piece Threat Scanner" or "Enable Hanging-Piece Threat Scanner") .. lockTag, keywords = "threat scanner hanging piece blunder guard", run = function() app.toggleThreatScanner() end },
			{ category = "Safety", label = (botPrefs.blunderGuard and "Disable Anti-Blunder Guard (250cp Warning)" or "Enable Anti-Blunder Guard (250cp Warning)") .. lockTag, keywords = "blunder guard confirmation warning protect safety", run = function() app.toggleBlunderGuard() end },
			{ category = "Gauntlet", label = string.format("Bot Ladder Gauntlet: Start Next Stage (%s)%s", Engine.Gauntlet.currentStage(botPrefs.gauntlet).name, lockTag), keywords = "gauntlet ladder campaign boss pip milo sora vex atlas aegis rex", run = function() app.startGauntletMatch() end },
			{ category = "Studies", label = "Master Studies: Browse 10 Immortal Games & Saved Chapters..." .. lockTag, keywords = "study notebook chapter opera morphy immortal evergreen fischer fried liver legal lucena reti smothered", placeholder = "Open an annotated study or saved chapter...", submenu = function()
				local sub = {}
				for _, ms in ipairs(Engine.Studies.listStudies()) do
					sub[#sub + 1] = {
						category = "Master",
						label = ms.title .. " — " .. ms.subtitle,
						keywords = ms.id .. " " .. ms.title,
						run = function() app.startStudy(ms.id) end,
					}
				end
				for _, ch in ipairs(botPrefs.studyChapters or {}) do
					sub[#sub + 1] = {
						category = "Saved",
						label = ch.title .. " (" .. ch.subtitle .. ")",
						keywords = ch.id .. " " .. ch.title,
						run = function() app.startStudy(ch.id) end,
					}
				end
				sub[#sub + 1] = {
					category = "Save",
					label = "Save Current Game as New Study Chapter...",
					prompt = { title = "Chapter title:", placeholder = "My Brilliant Attack", submit = function(t) app.saveStudyChapter(t) end },
				}
				return sub
			end },
			{ category = "Editor", label = (botPrefs.editor and botPrefs.editor.active) and "Board Editor: Apply Custom FEN & Exit" or "Board Editor: Enter Interactive FEN Builder..." .. lockTag, keywords = "board editor setup fen custom position builder place pieces", run = function()
				if botPrefs.editor and botPrefs.editor.active then
					app.exitBoardEditor(true)
				else
					app.enterBoardEditor(true)
				end
			end },
			{ category = "Editor", label = "Board Editor: Select Piece / Flip Turn / Clear...", keywords = "editor piece queen rook bishop knight pawn king side clear reset", submenu = function()
				local defs = {
					{ label = "Brush: White Queen (wQ)", code = Engine.P_QUEEN },
					{ label = "Brush: White Rook (wR)", code = Engine.P_ROOK },
					{ label = "Brush: White Bishop (wB)", code = Engine.P_BISHOP },
					{ label = "Brush: White Knight (wN)", code = Engine.P_KNIGHT },
					{ label = "Brush: White Pawn (wP)", code = Engine.P_PAWN },
					{ label = "Brush: White King (wK)", code = Engine.P_KING },
					{ label = "Brush: Black Queen (bQ)", code = -Engine.P_QUEEN },
					{ label = "Brush: Black Rook (bR)", code = -Engine.P_ROOK },
					{ label = "Brush: Black Bishop (bB)", code = -Engine.P_BISHOP },
					{ label = "Brush: Black Knight (bN)", code = -Engine.P_KNIGHT },
					{ label = "Brush: Black Pawn (bP)", code = -Engine.P_PAWN },
					{ label = "Brush: Black King (bK)", code = -Engine.P_KING },
					{ label = "Brush: Eraser (Empty Square)", code = 0 },
				}
				local sub = {
					{ category = "Action", label = "Toggle Side to Move (White / Black)", run = function() app.editorToggleSide() end },
					{ category = "Action", label = "Reset Editor to Starting Position", run = function() app.editorReset() end },
					{ category = "Action", label = "Clear All Pieces From Board", run = function() app.editorClear() end },
					{ category = "Action", label = "Apply Editor Position & Start Playing", run = function() app.exitBoardEditor(true) end },
				}
				for _, d in ipairs(defs) do
					sub[#sub + 1] = {
						category = "Brush",
						label = d.label,
						run = function()
							if not botPrefs.editor or not botPrefs.editor.active then app.enterBoardEditor(true) end
							botPrefs.editor.selectedPiece = d.code
							notify("Editor Brush: " .. d.label)
						end,
					}
				end
				return sub
			end },
			{ category = "Openings", label = "Opening Explorer: Top Continuations Here..." .. lockTag, keywords = "opening explorer book moves lines theory gambit", placeholder = "Inspect or play a continuation...", submenu = function()
				local rows = app.exploreOpenings(10)
				if #rows == 0 then
					return { { category = "Explorer", label = "(Outside book lines in this position)", run = function() notify("No book moves here") end } }
				end
				local sub = {}
				for _, r in ipairs(rows) do
					sub[#sub + 1] = {
						category = r.tag,
						label = string.format("%s — %s %s (Click to play)", r.san, r.eco, r.name),
						keywords = r.san .. " " .. r.uci .. " " .. r.name .. " " .. r.tag,
						run = function()
							local m = Engine.matchUCI(pos, r.uci)
							if m then onUserMove(m) end
						end,
					}
				end
				return sub
			end },
			{ category = "Learn", label = "Show Welcome & Learn Chess Guide", keywords = "welcome onboarding tutorial guide learn chess help", run = app.showWelcome },
			{ category = "Learn", label = "Learn Chess: Browse " .. tostring(Engine.Lessons.count()) .. " Interactive Stages..." .. lockTag, keywords = "learn chess course rook pawn castling en passant checkmate stalemate", placeholder = "Choose a Learn Chess stage...", submenu = buildLessonSubmenu },
			{ category = "Openings", label = "Opening Blueprints & Concept Drills (" .. tostring(Engine.Repertoire.count()) .. " Courses)..." .. lockTag, keywords = "opening blueprint plan srs spaced repetition italian london alien najdorf caro kann catalan sveshnikov", placeholder = "Pick an opening repertoire course...", submenu = buildCourseSubmenu },
			{ category = "Openings", label = "Practice Any ECO Opening / Gambit vs Bot (" .. tostring(Engine.openingCount()) .. " Lines)..." .. lockTag, keywords = "opening gambit practice eco sicilian italian fried liver stafford alien", placeholder = "Search ECO opening or gambit...", submenu = buildOpeningSubmenu },
			{ category = "UI Tab", label = "Switch Tab: Play / Learn / Openings / Train / Review", keywords = "tab switch workspace play learn openings train review", submenu = function()
				local out = {}
				for _, t in ipairs(TABS) do
					out[#out + 1] = { category = "UI Tab", label = "Open " .. t.label .. " Tab", run = function() app.setTab(t.id) end }
				end
				return out
			end },
			{ category = "Coaches", label = "Choose Coach Personality (2100+ Expert AI: Sunny, Marco, Nadia, Rex, Luna)...", keywords = "coach mentor personality sunny marco nadia rex luna expert 2100", placeholder = "Select chess coach...", submenu = buildCoachSubmenu },
			{ category = "Coaches", label = "Cycle Next Coach (Sunny / Marco / Nadia / Rex / Luna)", keywords = "next coach switch mentor luna", run = function() app.cycleCoach(1) end },
			{ category = "Coaches", label = botPrefs.vsCoach and ("Coach: Switch Back to Opponent Bot (" .. Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id]) .. ")") or ("Coach: Challenge " .. Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]) .. " Directly (2100+ Boss Match)" .. lockTag), keywords = "challenge beat coach boss match 2100", run = function() if botPrefs.vsCoach then app.setBot(botPrefs.bot.id) else app.challengeCoach(botPrefs.coach.id) end end },
			{ category = "Coaches", label = "Rename Active Coach (" .. Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]) .. ")...", keywords = "rename coach custom name", prompt = { title = "Enter custom name for Coach " .. botPrefs.coach.name .. " (blank resets)", initial = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]), placeholder = botPrefs.coach.name, submit = app.setCoachName } },
			{ category = "Coaches", label = "Ask Coach: Best Plan Here (2100+ Expert)..." .. lockTag, keywords = "ask coach plan hint advice expert best move", run = function() app.askCoach() end },
			{ category = "Vault", label = "Stats: Bot Matchups, Beat-Coach & Graded Moves (Vault)...", keywords = "stats career matchups beat coach wins losses vault writefile readfile", placeholder = "Inspect persisted bot & coach stats...", submenu = buildStatsSubmenu },
			{ category = "AI ELO", label = "Change Bot Difficulty / Level...", keywords = "bot ai elo level strength depth difficulty", placeholder = "Choose bot ELO preset...", submenu = buildLevelSubmenu },
			{ category = "Bots", label = "Choose Opponent Bot (Pip, Nova, Milo, Sora, Kairo, Vex, Atlas, Aegis)...", keywords = "bot opponent name personality pip nova milo sora kairo vex atlas aegis", placeholder = "Select bot opponent...", submenu = buildBotSubmenu },
			{ category = "Bots", label = "Cycle Next Bot Opponent (8 Personalities)", keywords = "next bot switch opponent cycle", run = function() app.cycleBot(1) end },
			{ category = "Chat", label = "Ask Coach & Bot for a Chess Joke!", keywords = "joke funny laugh banter humor", run = app.tellJoke },
			{ category = "Bots", label = "Rename Opponent Bot (" .. Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id]) .. ")...", keywords = "rename bot custom name nickname", prompt = { title = "Enter custom name for " .. botPrefs.bot.name .. " (blank resets)", initial = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id]), placeholder = botPrefs.bot.name, submit = app.setBotName } },
			{ category = "Bots", label = botPrefs.muted and "Chat: Unmute Coach & 2P Chat Messages" or "Chat: Mute Coach & 2P Chat Messages", keywords = "coach bot chat mute banter messages relay", run = function() app.toggleBotChat() end },
			{ category = "Chat", label = "Chat: Send Message (Ask Coach or Talk in 2P Relay)...", keywords = "chat say talk message relay opponent coach", prompt = { title = twoPlayerMode and ("Talk in 2P Relay room '" .. relay.roomId .. "':") or ("Ask Coach " .. Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]) .. ":"), placeholder = twoPlayerMode and "Good luck, have fun!" or "What's the best plan here?", submit = function(txt) app.sendChat(txt) end } },
			{ category = "Chat", label = "Chat: Quick Chat Presets...", keywords = "quick chat plan why glhf nice oops gg emote", submenu = function()
				local q = {}
				local pool = twoPlayerMode and Engine.Bots.QUICK_CHATS or Engine.Coaches.QUICK_CHATS
				for _, qc in ipairs(pool) do
					q[#q + 1] = { category = "Quick Chat", label = qc.short .. " — " .. qc.text, run = function() app.sendChat(qc.text, qc.id) end }
				end
				return q
			end },
			{ category = "Chat", label = string.format("Chat: View Recent Chat Log (%d messages)...", #botPrefs.chatLog), keywords = "chat log history transcript messages", submenu = function()
				if #botPrefs.chatLog == 0 then
					return { { category = "Chat", label = "(No chat messages yet)", run = function() end } }
				end
				local out = {}
				for i = #botPrefs.chatLog, 1, -1 do
					local c = botPrefs.chatLog[i]
					out[#out + 1] = { category = c.from, label = c.text, run = function() notify(c.from .. ": " .. c.text) end }
				end
				return out
			end },
			{ category = "Analysis", label = (analysisMode and "Disable Live Analysis Mode" or "Enable Live Analysis Mode") .. lockTag, keywords = "analyze engine eval pv arrow stockfish fairplay", run = app.toggleAnalysis },
			{ category = "Analysis", label = "Analyze Game (Brilliant, Great, Mistake, Blunder, Accuracy)" .. lockTag, keywords = "analyze game review accuracy brilliant great blunder mistake book", run = app.reviewGame },
			{ category = "Analysis", label = "Review: Jump to Next Key Move (!! / ! / ? / ??)", keywords = "next blunder mistake brilliant great jump review", run = function() app.stepError(1) end },
			{ category = "Analysis", label = "Review: Jump to Previous Key Move (!! / ! / ? / ??)", keywords = "prev previous blunder mistake brilliant great jump review", run = function() app.stepError(-1) end },
			{ category = "Analysis", label = "Learn From Your Mistakes (Drill Blunders & Mistakes)" .. lockTag, keywords = "learn mistakes drill blunder fix trainer review", run = app.startMistakeDrills },
			{ category = "Puzzles", label = string.format("Today's Daily Puzzle (%s) — Streak %d%s", botPrefs.dailyKey or "", botPrefs.profile.dailyStreak or 0, lockTag), keywords = "daily puzzle streak challenge", run = app.startDailyPuzzle },
			{ category = "Puzzles", label = "Next Tactical Puzzle (Matched / Sequential)" .. lockTag, keywords = "puzzle tactics mate fork checkmate trainer", run = app.nextPuzzle },
			{ category = "Puzzles", label = string.format("Start Puzzle Rush 3:00 (Best %d)%s", puzzleRushBest, lockTag), keywords = "puzzle rush sprint timed 3 strikes", run = function() app.startPuzzleRush(180) end },
			{ category = "Puzzles", label = "Browse Curated Tactical Puzzles (" .. tostring(Engine.Puzzles.count()) .. " Verified)..." .. lockTag, keywords = "puzzle list theme mate fork pin skewer smothered", placeholder = "Search puzzle by theme, title, or rating...", submenu = buildPuzzleSubmenu },
			{ category = "Endgames", label = "Practice Theoretical Endgames vs Bot..." .. lockTag, keywords = "endgame lucena philidor opposition rook queen pawn drill", placeholder = "Choose endgame study...", submenu = buildEndgameSubmenu },
			{ category = "Vision", label = (coordState and coordState.active) and "Stop Coordinate Vision Drill" or string.format("Coordinate Vision Drill 30s (Best %d)%s", coordBest, lockTag), keywords = "coordinates vision board squares speed drill trainer", run = function() if coordState and coordState.active then app.stopCoordDrill() else app.startCoordDrill(30) end end },
			{ category = "Vision", label = (boardView and boardView.isBlindfold()) and "Disable Blindfold Board Mode (B)" or "Enable Blindfold Board Mode (B)", keywords = "blindfold hide pieces visualization trainer", run = function() app.toggleBlindfold() end },
			{ category = "Game", label = premovesEnabled and "Disable Move Premoves" or "Enable Move Premoves", keywords = "premove queue fast blitz bullet", run = function() app.setPremovesEnabled(not premovesEnabled) end },
			{ category = "Game", label = "Clear Board Arrows & Highlights (Esc)", keywords = "clear annotations right click arrow highlight", run = function() boardView.clearAnnotations(); boardView.clearPremove(); notify("Cleared board annotations") end },
			{ category = "Game", label = "Swap Player Side (White / Black)", keywords = "color play black white flip side", run = app.swapSide },
			{ category = "Game", label = "Rotate Board View Only", keywords = "flip rotate orientation view", run = app.rotateBoard },
			{ category = "Game", label = "Rematch (Keep Same Colors & Variant)" .. lockTag, keywords = "rematch restart again same colors variant", run = function() app.rematch(false) end },
			{ category = "Game", label = "Rematch & Swap Colors (White <-> Black)" .. lockTag, keywords = "rematch swap flip colors opposite side", run = function() app.rematch(true) end },
			{ category = "Game", label = "New Game", keywords = "reset restart", run = app.newGame },
			{ category = "Game", label = "Undo Last Move", keywords = "takeback", run = app.undo },
			{ category = "Game", label = "Resign Game (Unlock Post-Game Review)", keywords = "resign forfeit quit end", run = app.resign },
			{ category = "Game", label = "Show Hint Arrow (Best Move)" .. lockTag, keywords = "hint best move arrow", run = showHintArrow },
			{ category = "Game", label = "Force Bot Move Now", keywords = "ai play move force bot", run = function() if not botThinking then triggerBotMove(true) end end },
			{ category = "Audio", label = soundMuted and "Unmute Move Sounds" or "Mute Move Sounds", keywords = "sound audio sfx mute", run = function() soundMuted = not soundMuted; vault.setSetting("soundMuted", soundMuted); notify(soundMuted and "Sounds muted" or "Sounds enabled") end },
			{ category = "Book", label = useBook and "Disable Opening Book" or "Enable Opening Book", keywords = "opening book bot variety", run = function() useBook = not useBook; vault.setSetting("useBook", useBook); notify(useBook and "Opening book enabled" or "Opening book disabled") end },
			{ category = "Book", label = gambitBook and "Book Style: Switch to Mainline Theory" or "Book Style: Enable Sharp Gambits (Alien/Evans/Morra)", keywords = "gambit aggressive alien martian evans king morra stafford", run = function() gambitBook = not gambitBook; vault.setSetting("gambitBook", gambitBook); notify(gambitBook and "Bot Book: Sharp Gambits ON" or "Bot Book: Mainline Theory") end },
			{ category = "Notation", label = "Import FEN Position...", keywords = "load board fen", prompt = { title = "Paste FEN string", placeholder = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", submit = app.importFEN } },
			{ category = "Notation", label = "Import PGN Game...", keywords = "load moves pgn", prompt = { title = "Paste PGN moves", placeholder = "1. e4 e5 2. Nf3 Nc6 3. Bb5 a6", submit = app.importPGN } },
			{ category = "Notation", label = "Export FEN (Copy / Print)", keywords = "copy fen", run = function() local fen = Engine.toFEN(pos); local copied = copyToClipboard(fen); print("[chess-rblx] FEN: " .. fen); notify(copied and "Copied FEN to clipboard" or "Printed FEN to console") end },
			{ category = "Notation", label = "Export PGN (Copy / Print)", keywords = "copy pgn", run = function() local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN }); local copied = copyToClipboard(pgn); print("[chess-rblx] PGN:\n" .. pgn); notify(copied and "Copied PGN to clipboard" or "Printed PGN to console") end },
			{ category = "Files", label = "Export PGN to File (writefile)...", keywords = "save pgn file writefile disk", prompt = { title = "Save PGN under chess-rblx/saves/", initial = "game1.pgn", placeholder = "game1.pgn", submit = function(name) local p = sanitizeFilename(name, ".pgn"); local _, res = Engine.gameStatus(pos, repCounts); local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = res or "*" }); local ok, werr = vault.fs.writeText(p, pgn); notify(ok and ("Saved " .. p) or ("Write failed: " .. tostring(werr))) end } },
			{ category = "Files", label = "Import PGN from File (readfile)...", keywords = "load open pgn file readfile disk", prompt = { title = "Load PGN from chess-rblx/saves/", initial = "game1.pgn", placeholder = "game1.pgn", submit = function(name) local p = sanitizeFilename(name, ".pgn"); local body, rerr = vault.fs.readText(p); if not body then notify("Read failed: " .. tostring(rerr)); return end; app.importPGN(body) end } },
			{ category = "Files", label = "Export FEN to File (writefile)...", keywords = "save fen file writefile disk", prompt = { title = "Save FEN under chess-rblx/saves/", initial = "pos1.fen", placeholder = "pos1.fen", submit = function(name) local p = sanitizeFilename(name, ".fen"); local ok, werr = vault.fs.writeText(p, Engine.toFEN(pos)); notify(ok and ("Saved " .. p) or ("Write failed: " .. tostring(werr))) end } },
			{ category = "Files", label = "Import FEN from File (readfile)...", keywords = "load open fen file readfile disk", prompt = { title = "Load FEN from chess-rblx/saves/", initial = "pos1.fen", placeholder = "pos1.fen", submit = function(name) local p = sanitizeFilename(name, ".fen"); local body, rerr = vault.fs.readText(p); if not body then notify("Read failed: " .. tostring(rerr)); return end; app.importFEN(body:gsub("^%s+", ""):gsub("%s+$", "")) end } },
			{ category = "Vault", label = "Save Current Game to Vault (writefile)", keywords = "persist save history writefile", run = function() local _, res = Engine.gameStatus(pos, repCounts); local ok = vault.recordGame({ pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = res or "*" }), result = res or "*", preset = currentPreset, fen = Engine.toFEN(pos) }); notify(ok and ("Saved (" .. vault.backend .. ")") or "Save failed") end },
			{ category = "Vault", label = "Browse & Load Saved Games (readfile)...", keywords = "load vault history saved games readfile", placeholder = "Select saved game to load...", submenu = function()
				local list = vault.listGames()
				if #list == 0 then return { { category = "Vault", label = "(No saved games in vault yet)", run = function() notify("No saved games in vault") end } } end
				local sub = {}
				for i = #list, 1, -1 do
					local g = list[i]
					local preview = (g.pgn and g.pgn ~= "") and g.pgn:sub(1, 28) or (g.fen or ""):sub(1, 28)
					sub[#sub + 1] = {
						category = "#" .. tostring(i),
						label = string.format("%s | %s | %s", tostring(g.result or "*"), tostring(g.preset or "?"), preview),
						keywords = tostring(g.result) .. " " .. tostring(g.pgn),
						run = function() if g.pgn and g.pgn ~= "" then app.importPGN(g.pgn) elseif g.fen and g.fen ~= "" then app.importFEN(g.fen) end end,
					}
				end
				return sub
			end },
			{ category = "Variants", label = "Bobby Fischer Mode (Chess960 Randomized Back Rank)" .. lockTag, keywords = "bobby fischer chess960 random 960 castling variant", run = function() app.startBobbyFischerMode() end },
			{ category = "Relay", label = (botPrefs.onlineQueue and botPrefs.onlineQueue.active) and "Cancel Online Matchmaking Queue" or "Find Online Match (Global Queue · Standard / Fischer 960)", keywords = "online matchmaking queue find match global player 2p cloudflare", run = function() if botPrefs.onlineQueue and botPrefs.onlineQueue.active then app.cancelOnlineQueue() else app.joinOnlineQueue() end end },
			{ category = "Play", label = "Start Same-Device 2-Player Game", keywords = "local hotseat pass play two players offline", run = function() app.startLocalGame() end },
			{ category = "Relay", label = twoPlayerMode and "Switch to Bot Mode" or "Switch to 2-Player Relay Mode", keywords = "multiplayer http network 2p fairplay", run = function() app.setTwoPlayerMode(not twoPlayerMode) end },
			{ category = "Relay", label = "Configure Relay Server URL...", keywords = "http url cloudflared worker tunnel", prompt = { title = "Enter Relay URL (Cloudflare Worker or file://room)", initial = (relay.baseUrl ~= "" and relay.baseUrl or Relay.DEFAULT_URL), placeholder = Relay.DEFAULT_URL, submit = function(url) vault.setSetting("relayUrl", url); relay.configure({ baseUrl = url }); enforceRelayFairPlay(false); syncBoard(); if (relay.enabled and not botPrefs.localGame) and twoPlayerMode then startRelayPoller() end; notify((relay.enabled and not botPrefs.localGame) and ("Relay URL saved: " .. url) or "Relay URL saved (no transport)") end } },
			{ category = "Relay", label = "Set Relay Room ID...", keywords = "room code lobby id", prompt = { title = "Enter Room ID", initial = relay.roomId, placeholder = "room-42", submit = function(rm) vault.setSetting("relayRoom", rm); relay.configure({ roomId = rm }); if (relay.enabled and not botPrefs.localGame) and twoPlayerMode then startRelayPoller() end; notify("Relay Room: " .. relay.roomId) end } },
			{ category = "Relay", label = "Set Relay Player ID...", keywords = "player id name white black", prompt = { title = "Enter Player ID (white/black)", initial = relay.playerId, placeholder = "player1", submit = function(pid) vault.setSetting("relayPlayer", pid); relay.configure({ playerId = pid }); notify("Relay Player ID: " .. relay.playerId) end } },
			{ category = "Relay", label = "Use Local File Relay (writefile/readfile)", keywords = "local file relay writefile readfile same pc", run = function() local url = "file://" .. (relay.roomId or "default"); vault.setSetting("relayUrl", url); app.setTwoPlayerMode(true, { baseUrl = url }); notify("Local File Relay active (Fair Play Lock ON): " .. url) end },
			{ category = "Relay", label = "Poll Opponent Move & Chat Now", keywords = "sync fetch network chat", run = function()
				if not (relay.enabled and not botPrefs.localGame) then notify("Relay not configured") return end
				spawnTask(function()
					local mv, rerr = relay.pollMove(#historyMoves)
					if mv and mv.uci then
						local matched = Engine.matchUCI(pos, mv.uci)
						if matched then commitMove(matched); notify("Applied relay move: " .. mv.uci) end
					end
					local chats = app.pollChatNow()
					if (not mv or not mv.uci) and (#chats == 0) then
						notify(rerr and ("Relay: " .. tostring(rerr)) or "No new move or chat yet")
					end
				end)
			end },
		}

		for _, preset in ipairs(Engine.PRESETS) do
			local activeTag = (preset.id == currentPreset) and " [ACTIVE]" or ""
			cmds[#cmds + 1] = { category = "AI ELO", label = "Difficulty: " .. preset.label .. activeTag, keywords = "elo bot ai depth level strength " .. preset.id, run = function() app.setPreset(preset.id) end }
		end
		for _, tcItem in ipairs(TIME_CONTROLS) do
			cmds[#cmds + 1] = { category = "Clock", label = "Time Control: " .. tcItem.label, keywords = "clock timer blitz rapid bullet " .. tcItem.id, run = function() app.setTimeControl(tcItem.id) end }
		end
		for _, th in ipairs(Mods.listThemes()) do
			cmds[#cmds + 1] = { category = "Theme", label = "Board Theme: " .. th.name, keywords = "color skin mod " .. th.id, run = function() app.setTheme(th.id) end }
		end
		for _, wt in ipairs(Mods.listWeights()) do
			cmds[#cmds + 1] = { category = "PST Mod", label = "Eval Weights: " .. (wt.name or wt.id), keywords = "pst evaluation weights mod " .. wt.id, run = function() app.setWeights(wt.id) end }
		end
		cmds[#cmds + 1] = { category = "Window", label = (win.isFullscreen and win.isFullscreen()) and "Window: Exit Fullscreen (F11)" or "Window: Maximize Fullscreen (F11)", keywords = "fullscreen maximize resize big fit screen f11", run = function() app.toggleFullscreen() end }
		cmds[#cmds + 1] = { category = "System", label = "Unload Chess Client Cleanly", keywords = "exit quit close destroy", run = app.unload }
		return cmds
	end

	local function applyFullscreenLayout(isFull)
		local L = tabButtons._layout or {}
		if L.topNav then
			L.topNav.Size = UDim2.new(1, -24, 0, isFull and 42 or 34)
		end
		if tabStrip then
			tabStrip.Size = UDim2.new(1, isFull and -112 or -96, 1, isFull and -8 or -6)
			tabStrip.Position = UDim2.fromOffset(4, isFull and 4 or 3)
		end
		if L.guideBtn then
			L.guideBtn.Size = UDim2.fromOffset(isFull and 96 or 82, isFull and 32 or 26)
			L.guideBtn.Position = UDim2.new(1, isFull and -102 or -86, 0.5, isFull and -16 or -13)
			L.guideBtn.TextSize = isFull and 13 or 11
		end
		for _, t in ipairs(TABS) do
			local tb = tabButtons[t.id]
			if tb and tb.btn then
				tb.btn.TextSize = isFull and 13 or 11
			end
		end
		if L.leftPane then
			L.leftPane.Size = UDim2.new(isFull and 0.62 or 0.57, isFull and -16 or -14, 1, isFull and -62 or -54)
			L.leftPane.Position = UDim2.fromOffset(12, isFull and 54 or 46)
		end
		if L.evalBarBg then
			L.evalBarBg.Size = UDim2.new(0, isFull and 20 or 14, 1, -4)
		end
		if boardHolder then
			boardHolder.Size = UDim2.new(1, isFull and -28 or -20, 1, 0)
			boardHolder.Position = UDim2.fromOffset(isFull and 28 or 20, 0)
		end
		if L.rightPane then
			L.rightPane.Size = UDim2.new(isFull and 0.38 or 0.43, isFull and -12 or -14, 1, isFull and -62 or -54)
			L.rightPane.Position = UDim2.new(isFull and 0.62 or 0.57, isFull and 0 or 4, 0, isFull and 54 or 46)
		end
		statusTitle.Size = UDim2.new(1, 0, 0, isFull and 26 or 20)
		statusTitle.TextSize = isFull and 18 or 14
		metaLabel.Size = UDim2.new(1, 0, 0, isFull and 30 or 26)
		metaLabel.Position = UDim2.fromOffset(0, isFull and 26 or 20)
		metaLabel.TextSize = isFull and 13 or 11
		openingLabel.Size = UDim2.new(1, 0, 0, isFull and 20 or 17)
		openingLabel.Position = UDim2.fromOffset(0, isFull and 56 or 46)
		openingLabel.TextSize = isFull and 14 or 11
		clockCapLabel.Size = UDim2.new(1, 0, 0, isFull and 30 or 26)
		clockCapLabel.Position = UDim2.fromOffset(0, isFull and 76 or 64)
		clockCapLabel.TextSize = isFull and 13 or 10
		toastLabel.Size = UDim2.new(1, 0, 0, isFull and 28 or 22)
		toastLabel.Position = UDim2.fromOffset(0, isFull and 108 or 91)
		toastLabel.TextSize = isFull and 13 or 10
		reviewSummaryLabel.Size = UDim2.new(1, -10, 0, isFull and 40 or 34)
		reviewSummaryLabel.TextSize = isFull and 12 or 10
		evalGraphFrame.Position = UDim2.fromOffset(5, isFull and 44 or 38)
		if L.playModeRow then L.playModeRow.Size = UDim2.new(1, 0, 0, isFull and 30 or 24) end
		if L.eloRow then
			L.eloRow.Size = UDim2.new(1, 0, 0, isFull and 26 or 22)
			L.eloRow.Position = UDim2.fromOffset(0, isFull and 34 or 28)
		end
		if L.tcRow then
			L.tcRow.Size = UDim2.new(1, 0, 0, isFull and 26 or 22)
			L.tcRow.Position = UDim2.fromOffset(0, isFull and 64 or 54)
		end
		for _, b in ipairs(L.playBtns or {}) do b.TextSize = isFull and 13 or 11 end
		for _, entry in pairs(L.eloPills or {}) do entry.btn.TextSize = isFull and 12 or 10 end
		for _, entry in pairs(L.tcPills or {}) do entry.btn.TextSize = isFull and 12 or 10 end
		if botPrefs.card then
			botPrefs.card.Size = UDim2.new(1, 0, 0, isFull and 54 or 42)
			botPrefs.card.Position = UDim2.fromOffset(0, isFull and 94 or 80)
		end
		if botPrefs.avatar then
			botPrefs.avatar.Size = UDim2.fromOffset(isFull and 38 or 28, isFull and 38 or 28)
			botPrefs.avatar.Position = UDim2.fromOffset(isFull and 8 or 6, isFull and 8 or 7)
			botPrefs.avatar.TextSize = isFull and 16 or 13
		end
		if botPrefs.nameLbl then
			botPrefs.nameLbl.Size = UDim2.new(1, isFull and -200 or -180, 0, isFull and 18 or 14)
			botPrefs.nameLbl.Position = UDim2.fromOffset(isFull and 52 or 40, isFull and 4 or 3)
			botPrefs.nameLbl.TextSize = isFull and 13 or 10
		end
		if botPrefs.msgLbl then
			botPrefs.msgLbl.Size = UDim2.new(1, isFull and -58 or -46, 0, isFull and 30 or 23)
			botPrefs.msgLbl.Position = UDim2.fromOffset(isFull and 52 or 40, isFull and 22 or 17)
			botPrefs.msgLbl.TextSize = isFull and 12 or 10
		end
		if L.quickChatRow then
			L.quickChatRow.Size = UDim2.new(1, 0, 0, isFull and 28 or 22)
			L.quickChatRow.Position = UDim2.fromOffset(0, isFull and 152 or 126)
		end
		for _, qBtn in ipairs(botPrefs.quickBtns or {}) do qBtn.TextSize = isFull and 12 or 10 end
		if botPrefs.jokeBtn then botPrefs.jokeBtn.TextSize = isFull and 12 or 10 end
		if L.sayBtn then L.sayBtn.TextSize = isFull and 12 or 10 end
		if L.moveScroll then
			L.moveScroll.Position = UDim2.fromOffset(0, isFull and 186 or 152)
			L.moveScroll.Size = UDim2.new(1, 0, 1, isFull and -304 or -248)
		end
		moveText.TextSize = isFull and 14 or 11
		reviewBar.Size = UDim2.new(1, 0, 0, isFull and 30 or 24)
		reviewBar.Position = UDim2.new(0, 0, 1, isFull and -112 or -94)
		for _, ch in ipairs(reviewBar:GetChildren()) do
			if ch.ClassName == "TextButton" then ch.TextSize = isFull and 13 or 11 end
		end
		btnGrid.Size = UDim2.new(1, 0, 0, isFull and 76 or 64)
		btnGrid.Position = UDim2.new(0, 0, 1, isFull and -78 or -66)
		for _, ch in ipairs(btnGrid:GetChildren()) do
			if ch.ClassName == "TextButton" then ch.TextSize = isFull and 13 or 11 end
		end
		if L.btnLayout then
			L.btnLayout.CellSize = UDim2.new(0.238, 0, 0, isFull and 35 or 29)
		end
		refreshReviewPanel()
	end

	function app.toggleFullscreen(flag)
		if not win or not win.setFullscreen then return false end
		local nextState = (flag ~= nil) and (flag == true) or (not win.isFullscreen())
		win.setFullscreen(nextState)
		notify(nextState and "Fullscreen mode ON (click '><' or press F11 to restore)" or "Compact window restored")
		return nextState
	end

	require("src.ui.responsive").install(win, tabButtons._layout, applyFullscreenLayout, context, app)

	app.palette = PaletteUI.create(win, {
		theme = currentTheme,
		getCommands = buildCommands,
	})

	win.track(win.cmdButton.MouseButton1Click:Connect(app.palette.toggle))
	win.track(win.minimizeButton.MouseButton1Click:Connect(function()
		if app.palette and app.palette.isOpen then app.palette.close() end
	end))
	win.track(win.closeButton.MouseButton1Click:Connect(app.unload))

	local okUIS, UIS = pcall(function() return game and game:GetService("UserInputService") end)
	if okUIS and UIS and Enum and Enum.KeyCode then
		win.track(UIS.InputBegan:Connect(function(input, gameProcessed)
			if not app.alive or gameProcessed or win.isMinimized() or win.screen.Enabled == false then return end
			if app.palette and app.palette.isOpen then return end
			if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			local kc = input.KeyCode
			if kc == Enum.KeyCode.F11 then
				app.toggleFullscreen()
			elseif kc == Enum.KeyCode.Left then
				if botPrefs.activeStudy then app.stepStudy(-1) else app.stepReview(-1) end
			elseif kc == Enum.KeyCode.Right then
				if botPrefs.activeStudy then app.stepStudy(1) else app.stepReview(1) end
			elseif kc == Enum.KeyCode.Home then
				app.stepReview("start")
			elseif kc == Enum.KeyCode.End then
				app.stepReview("end")
			elseif kc == Enum.KeyCode.F then
				app.flipBoard()
			elseif kc == Enum.KeyCode.Z then
				app.undo()
			elseif kc == Enum.KeyCode.H then
				showHintArrow()
			elseif kc == Enum.KeyCode.B then
				app.toggleBlindfold()
			elseif kc == Enum.KeyCode.N then
				if lessonState and lessonState.active then
					app.nextLessonStep()
				elseif puzzleState and puzzleState.active then
					app.nextPuzzle()
				else
					app.newGame()
				end
			elseif kc == Enum.KeyCode.Escape then
				if welcomeVisible then
					app.dismissWelcome(false)
				elseif coordState and coordState.active then
					app.stopCoordDrill()
				else
					boardView.clearSelection()
					boardView.clearAnnotations()
					boardView.clearPremove()
				end
			end
		end))
	end

	refreshTabStyles()
	emitCoachReaction("greeting", { ply = 1 })
	syncBoard()
	startClockLoop()
	if (not onboardingSeen) and (context.skipOnboarding ~= true) and (not twoPlayerMode) and (not analysisMode) then
		app.showWelcome()
	end
	if twoPlayerMode and (relay.enabled and not botPrefs.localGame) then
		startRelayPoller()
	elseif not analysisMode and not twoPlayerMode and pos.side ~= humanSide then
		triggerBotMove()
	end
	return app
end

return M
