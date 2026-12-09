--!optimize 2
-- src/ui/app.lua
-- Main ScreenGui chess workbench orchestrating:
--   - Eval bar, interactive board (PNG/badge + drag-drop + hint/analysis arrows)
--   - Live ECO Opening & Gambit detector banner (Lichess / Chess.com style)
--   - Captured pieces + material balance, optional clocks, review bar (|< < > >|)
--   - Live Analysis Mode & Full Game Blunder/Accuracy Review using the upgraded engine
--   - Working Flip Side (swaps player White <-> Black & rotates board + triggers bot),
--     accessible Bot Level submenu + full scrollable Ctrl+K palette, writefile/readfile I/O,
--     and auto-polling 2P relay
local Engine = require("src.core.engine")
local Win = require("ui-lib.window")
local BoardUI = require("src.ui.board")
local PaletteUI = require("src.ui.palette")
local Mods = require("mods.registry")
local Storage = require("src.storage.storage")
local Relay = require("src.net.relay")

local M = {}

local TIME_CONTROLS = {
	{ id = "untimed", label = "Untimed",          base = 0,   inc = 0 },
	{ id = "1+0",     label = "1+0 Bullet",       base = 60,  inc = 0 },
	{ id = "3+2",     label = "3+2 Blitz",        base = 180, inc = 2 },
	{ id = "5+0",     label = "5+0 Blitz",        base = 300, inc = 0 },
	{ id = "10+0",    label = "10+0 Rapid",       base = 600, inc = 0 },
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
	local relay = context.relay or Relay.create({
		baseUrl = relayCfg.baseUrl or vault.getSetting("relayUrl", ""),
		roomId = relayCfg.roomId or vault.getSetting("relayRoom", "default"),
		playerId = relayCfg.playerId or vault.getSetting("relayPlayer", "player1"),
		transport = relayCfg.transport,
	})

	local currentTheme = Mods.getTheme(context.theme or vault.getSetting("theme", "slate_dark"))
	local currentWeights = Mods.getWeights(context.weights or vault.getSetting("weights", "balanced"))
	local currentPreset = context.preset or vault.getSetting("preset", Engine.DEFAULT_PRESET)
	local humanSide = context.humanSide or Engine.WHITE
	local flipped = (context.flipped ~= nil) and context.flipped or vault.getSetting("flipped", (humanSide == Engine.BLACK))
	local soundMuted = (context.soundMuted ~= nil) and context.soundMuted or vault.getSetting("soundMuted", false)
	local useBook = (context.useBook ~= nil) and context.useBook or vault.getSetting("useBook", true)
	local gambitBook = (context.gambitBook ~= nil) and context.gambitBook or vault.getSetting("gambitBook", false)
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
		title = "Chess.rblx — Luau Workbench",
		width = context.width or 800,
		height = context.height or 560,
		theme = currentTheme,
	})
	if not win then
		return nil, err
	end

	-- SoundService helper (safe pcall; never blocks or fails if unsupported)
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

	-- Main split layout inside window.body
	local leftPane = Instance.new("Frame")
	leftPane.Name = "BoardPane"
	leftPane.Size = UDim2.new(0.64, -14, 1, -20)
	leftPane.Position = UDim2.fromOffset(12, 10)
	leftPane.BackgroundTransparency = 1
	leftPane.Parent = win.body

	-- Vertical Evaluation Bar along the left side of BoardPane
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

	local evalWhiteFill = Instance.new("Frame")
	evalWhiteFill.Name = "WhiteFill"
	evalWhiteFill.Size = UDim2.fromScale(1, 0.5)
	evalWhiteFill.Position = UDim2.fromScale(0, 0.5)
	evalWhiteFill.BackgroundColor3 = Color3.fromRGB(238, 242, 248)
	evalWhiteFill.BorderSizePixel = 0
	evalWhiteFill.Parent = evalBarBg

	local boardHolder = Instance.new("Frame")
	boardHolder.Name = "BoardHolder"
	boardHolder.Size = UDim2.new(1, -20, 1, 0)
	boardHolder.Position = UDim2.fromOffset(20, 0)
	boardHolder.BackgroundTransparency = 1
	boardHolder.Parent = leftPane

	local rightPane = Instance.new("Frame")
	rightPane.Name = "Sidebar"
	rightPane.Size = UDim2.new(0.36, -14, 1, -20)
	rightPane.Position = UDim2.new(0.64, 4, 0, 10)
	rightPane.BackgroundColor3 = Win.color3(currentTheme.panelBg)
	rightPane.BorderSizePixel = 0
	rightPane.Parent = win.body
	local sideCorner = Instance.new("UICorner")
	sideCorner.CornerRadius = UDim.new(0, 8)
	sideCorner.Parent = rightPane
	local sideStroke = Instance.new("UIStroke")
	sideStroke.Color = Win.color3(currentTheme.border)
	sideStroke.Thickness = 1
	sideStroke.Parent = rightPane

	local sidePad = Instance.new("UIPadding")
	sidePad.PaddingTop = UDim.new(0, 10)
	sidePad.PaddingBottom = UDim.new(0, 10)
	sidePad.PaddingLeft = UDim.new(0, 10)
	sidePad.PaddingRight = UDim.new(0, 10)
	sidePad.Parent = rightPane

	local statusTitle = Instance.new("TextLabel")
	statusTitle.Size = UDim2.new(1, 0, 0, 20)
	statusTitle.BackgroundTransparency = 1
	statusTitle.Font = Enum.Font.GothamBold
	statusTitle.TextSize = 14
	statusTitle.TextXAlignment = Enum.TextXAlignment.Left
	statusTitle.TextColor3 = Win.color3(currentTheme.text)
	statusTitle.Text = "White to move"
	statusTitle.Parent = rightPane

	local metaLabel = Instance.new("TextLabel")
	metaLabel.Size = UDim2.new(1, 0, 0, 28)
	metaLabel.Position = UDim2.fromOffset(0, 21)
	metaLabel.BackgroundTransparency = 1
	metaLabel.Font = Enum.Font.Gotham
	metaLabel.TextSize = 11
	metaLabel.TextWrapped = true
	metaLabel.TextXAlignment = Enum.TextXAlignment.Left
	metaLabel.TextYAlignment = Enum.TextYAlignment.Top
	metaLabel.TextColor3 = Win.color3(currentTheme.mutedText)
	metaLabel.Parent = rightPane

	local openingLabel = Instance.new("TextLabel")
	openingLabel.Name = "OpeningBanner"
	openingLabel.Size = UDim2.new(1, 0, 0, 18)
	openingLabel.Position = UDim2.fromOffset(0, 49)
	openingLabel.BackgroundTransparency = 1
	openingLabel.Font = Enum.Font.GothamBold
	openingLabel.TextSize = 11
	openingLabel.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
	openingLabel.TextXAlignment = Enum.TextXAlignment.Left
	openingLabel.TextColor3 = Win.color3(currentTheme.accent)
	openingLabel.Text = "Opening: Starting Position"
	openingLabel.Parent = rightPane

	local clockCapLabel = Instance.new("TextLabel")
	clockCapLabel.Name = "ClockAndMaterial"
	clockCapLabel.Size = UDim2.new(1, 0, 0, 28)
	clockCapLabel.Position = UDim2.fromOffset(0, 68)
	clockCapLabel.BackgroundTransparency = 1
	clockCapLabel.Font = Enum.Font.Code
	clockCapLabel.TextSize = 11
	clockCapLabel.TextWrapped = true
	clockCapLabel.TextXAlignment = Enum.TextXAlignment.Left
	clockCapLabel.TextYAlignment = Enum.TextYAlignment.Top
	clockCapLabel.TextColor3 = Win.color3(currentTheme.text)
	clockCapLabel.Text = "Untimed | Material: Even"
	clockCapLabel.Parent = rightPane

	local toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.new(1, 0, 0, 22)
	toastLabel.Position = UDim2.fromOffset(0, 98)
	toastLabel.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
	toastLabel.BorderSizePixel = 0
	toastLabel.Font = Enum.Font.GothamMedium
	toastLabel.TextSize = 11
	toastLabel.TextColor3 = Win.color3(currentTheme.accent)
	toastLabel.Text = "Ready — Ctrl+K for commands"
	toastLabel.Parent = rightPane
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0, 5)
	tc.Parent = toastLabel

	local moveScroll = Instance.new("ScrollingFrame")
	moveScroll.Name = "MoveList"
	moveScroll.Size = UDim2.new(1, 0, 1, -234)
	moveScroll.Position = UDim2.fromOffset(0, 124)
	moveScroll.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
	moveScroll.BorderSizePixel = 0
	moveScroll.ScrollBarThickness = 5
	moveScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	moveScroll.CanvasSize = UDim2.fromOffset(0, 0)
	moveScroll.Parent = rightPane
	local msc = Instance.new("UICorner")
	msc.CornerRadius = UDim.new(0, 6)
	msc.Parent = moveScroll

	local moveText = Instance.new("TextLabel")
	moveText.Size = UDim2.new(1, -12, 0, 0)
	moveText.Position = UDim2.fromOffset(6, 6)
	moveText.AutomaticSize = Enum.AutomaticSize.Y
	moveText.BackgroundTransparency = 1
	moveText.Font = Enum.Font.Code
	moveText.TextSize = 12
	moveText.TextWrapped = true
	moveText.TextXAlignment = Enum.TextXAlignment.Left
	moveText.TextYAlignment = Enum.TextYAlignment.Top
	moveText.TextColor3 = Win.color3(currentTheme.text)
	moveText.Text = "(No moves yet)"
	moveText.Parent = moveScroll

	-- Post-game Review summary strip (shown after Analyze Game runs)
	local reviewSummaryBox = Instance.new("Frame")
	reviewSummaryBox.Name = "ReviewSummary"
	reviewSummaryBox.Size = UDim2.new(1, 0, 0, 40)
	reviewSummaryBox.Position = UDim2.new(0, 0, 1, -148)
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

	local reviewSummaryLabel = Instance.new("TextLabel")
	reviewSummaryLabel.Size = UDim2.new(1, -10, 1, -4)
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

	-- Move review controls (|<  <  >  >|)
	local reviewBar = Instance.new("Frame")
	reviewBar.Name = "ReviewBar"
	reviewBar.Size = UDim2.new(1, 0, 0, 26)
	reviewBar.Position = UDim2.new(0, 0, 1, -104)
	reviewBar.BackgroundTransparency = 1
	reviewBar.Parent = rightPane

	local reviewLayout = Instance.new("UIGridLayout")
	reviewLayout.CellSize = UDim2.new(0.235, 0, 1, 0)
	reviewLayout.CellPadding = UDim2.new(0.02, 0, 0, 0)
	reviewLayout.Parent = reviewBar

	-- 3x2 Action Buttons Grid (New, Undo, Flip Side / Analyze, Hint, Level)
	local btnGrid = Instance.new("Frame")
	btnGrid.Size = UDim2.new(1, 0, 0, 70)
	btnGrid.Position = UDim2.new(0, 0, 1, -72)
	btnGrid.BackgroundTransparency = 1
	btnGrid.Parent = rightPane

	local btnLayout = Instance.new("UIGridLayout")
	btnLayout.CellSize = UDim2.new(0.32, 0, 0, 32)
	btnLayout.CellPadding = UDim2.new(0.02, 0, 0, 6)
	btnLayout.Parent = btnGrid

	local actionButtons = {}
	local function makeStyledButton(parentFrame, label, onClick)
		local b = Instance.new("TextButton")
		b.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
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
		b.MouseButton1Click:Connect(onClick)
		actionButtons[#actionButtons + 1] = { btn = b, stroke = bs }
		return b
	end

	-- Game state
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
	local clockToken = 0
	local botThinking = false
	local reviewIdx = nil
	local reviewData = nil
	local clockExpiredResult = nil
	local manualGameResult = nil
	local tcObj = getTC(timeControlId)
	local whiteClock = tcObj.base
	local blackClock = tcObj.base
	local boardView
	local analyzeBtn
	local hintBtn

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
		if not twoPlayerMode or not relay.enabled then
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
			"Acc W %.1f%% | B %.1f%%\n!! %d  ! %d  * %d  ?! %d  ? %d  ?? %d",
			data.white.accuracy or 100,
			data.black.accuracy or 100,
			sum("brilliant"),
			sum("great"),
			sum("best"),
			sum("inaccuracy"),
			sum("mistake"),
			sum("blunder")
		)
	end

	local function refreshReviewPanel()
		if reviewData then
			reviewSummaryBox.Visible = true
			reviewSummaryLabel.Text = formatReviewSummaryText(reviewData)
			moveScroll.Size = UDim2.new(1, 0, 1, -278)
		else
			reviewSummaryBox.Visible = false
			reviewSummaryLabel.Text = ""
			moveScroll.Size = UDim2.new(1, 0, 1, -234)
		end
	end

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
		if analyzeBtn then
			if locked then
				analyzeBtn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
				analyzeBtn.TextColor3 = Win.color3(currentTheme.mutedText)
				analyzeBtn.Text = "Analyze [Lock]"
			elseif analysisMode then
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
			if locked then
				hintBtn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
				hintBtn.TextColor3 = Win.color3(currentTheme.mutedText)
				hintBtn.Text = "Hint [Lock]"
			elseif over and #historyMoves > 0 then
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

	local function enforceRelayFairPlay(quiet)
		if isRelayFairPlayLocked() and analysisMode then
			analysisMode = false
			analysisToken = analysisToken + 1
			analysisLineText = ""
			lastTelemetry = { score = 0, depth = 0, nodes = 0 }
			if boardView then boardView.clearArrow() end
			if not quiet then
				notify("Fair Play: Live Analysis disabled during live 2P Relay")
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
		if analysisMode then
			statusTitle.Text = (reviewIdx ~= nil)
				and string.format("Analysis (%d/%d) · %s", reviewIdx, #historyMoves, sideName)
				or ("Analysis · " .. sideName .. " to move")
		elseif reviewIdx ~= nil then
			statusTitle.Text = string.format("Review (%d / %d)", reviewIdx, #historyMoves)
		elseif status == "timeout" then
			statusTitle.Text = "Time out (" .. tostring(result) .. ")"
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
		if analysisMode then
			modeLabel = "Analysis Engine (" .. presetObj.id .. ")"
		elseif twoPlayerMode then
			modeLabel = "2P " .. (relay.mode == "file" and "File" or "Relay") .. " (" .. relay.roomId .. ")"
		else
			local youColor = (humanSide == Engine.WHITE) and "W" or "B"
			modeLabel = string.format("You: %s | Bot: %s", youColor, presetObj.label)
		end

		local whiteEval = (cur.side == Engine.WHITE) and (lastTelemetry.score or 0) or -(lastTelemetry.score or 0)
		local activeReviewIdx = (reviewIdx ~= nil) and reviewIdx or #historyMoves
		if not locked and reviewData and reviewData.moves[activeReviewIdx] and not analysisMode then
			whiteEval = reviewData.moves[activeReviewIdx].afterWhiteCp or whiteEval
		end
		updateEvalBar(whiteEval, locked)

		if locked then
			metaLabel.Text = string.format(
				"%s · Fair Play Lock\nEval & Hints unlock at Game Over",
				modeLabel
			)
		else
			local evalStr
			if math.abs(whiteEval) >= 900000 then
				local plies = math.max(1, 1000000 - math.abs(whiteEval))
				evalStr = (whiteEval > 0 and "+M" or "-M") .. tostring(math.ceil(plies / 2))
			else
				evalStr = string.format("%+.2f", whiteEval / 100)
			end

			if analysisMode and analysisLineText ~= "" then
				metaLabel.Text = string.format(
					"Eval %s (d%d) · %s",
					evalStr,
					lastTelemetry.depth or 0,
					analysisLineText
				)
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

		local op = Engine.detectOpening(historyMoves, startFEN, reviewIdx)
		if op.eco and op.eco ~= "-" then
			openingLabel.Text = string.format("%s · %s", op.eco, op.name)
		else
			openingLabel.Text = "Opening: " .. tostring(op.name or "Starting Position")
		end

		local wCap, bCap, matDiff = computeCaptured(cur)
		local matStr = (matDiff == 0) and "Even" or string.format("%+d", matDiff)
		local clockLine = (tcObj.base > 0)
			and string.format("W %s  |  B %s  (Mat %s)", formatClock(whiteClock), formatClock(blackClock), matStr)
			or string.format("Untimed  |  Mat: %s", matStr)
		local capLine = string.format("Cap W:[%s]  B:[%s]", wCap ~= "" and wCap or "-", bCap ~= "" and bCap or "-")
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
				maxDepth = 6,
				weights = currentWeights,
				repCounts = (reviewIdx == nil) and repCounts or nil,
			})
			if not app.alive or not analysisMode or myAna ~= analysisToken or isRelayFairPlayLocked() then return end
			lastTelemetry = { score = res.score or 0, depth = res.depth or 0, nodes = res.nodes or 0 }
			if res.pvSAN and #res.pvSAN > 0 then
				local pvList = {}
				for i = 1, math.min(4, #res.pvSAN) do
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
			if res.bestSAN then
				notify(string.format("Best: %s · %s", res.bestSAN, analysisLineText))
			end
		end)
	end

	local function syncBoard()
		enforceRelayFairPlay(true)
		refreshReviewPanel()
		if reviewIdx ~= nil then
			local rPos, rLast = buildPositionAt(reviewIdx)
			boardView.setInteractive(false, 0)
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
		local allowInput = (not isOver) and (not botThinking) and (analysisMode or twoPlayerMode or pos.side == humanSide)
		local activeSide = (analysisMode or twoPlayerMode) and 0 or humanSide
		boardView.setInteractive(allowInput, activeSide)
		boardView.setPosition(pos, last, flipped)
		applyReviewBoardOverlay(#historyMoves)
		updateSidebar(pos)
		if analysisMode and not isRelayFairPlayLocked() then
			runLiveAnalysis(pos)
		end
	end

	local function startClockLoop()
		clockToken = clockToken + 1
		local myClock = clockToken
		if tcObj.base <= 0 then return end
		if type(task) ~= "table" or type(task.spawn) ~= "function" or type(task.wait) ~= "function" then
			return
		end
		spawnTask(function()
			local lastT = os.clock()
			while app.alive and myClock == clockToken and tcObj.base > 0 do
				waitFrame(0.25)
				if not app.alive or myClock ~= clockToken then break end
				local now = os.clock()
				local dt = now - lastT
				lastT = now
				local isOver = isGameEnded()
				if not analysisMode and not isOver and #historyMoves > 0 then
					if pos.side == Engine.WHITE then
						whiteClock = math.max(0, whiteClock - dt)
						if whiteClock <= 0 then
							clockExpiredResult = "0-1"
							playSound("gameover")
							syncBoard()
							notify((twoPlayerMode and relay.enabled) and "White flagged (0-1) — Fair Play unlocked! Click Analyze Game" or "White flagged — 0-1")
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
							syncBoard()
							notify((twoPlayerMode and relay.enabled) and "Black flagged (1-0) — Fair Play unlocked! Click Analyze Game" or "Black flagged — 1-0")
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

	local function commitMove(move)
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

		if tcObj.inc > 0 and not analysisMode then
			if mover == Engine.WHITE then whiteClock = whiteClock + tcObj.inc
			else blackClock = blackClock + tcObj.inc end
		end

		local k = Engine.positionKey(pos)
		repCounts[k] = (repCounts[k] or 0) + 1

		local status, result = Engine.gameStatus(pos, repCounts)
		if result then
			playSound("gameover")
		elseif status == "check" then
			playSound("check")
		elseif move.flag == "k" or move.flag == "q" then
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
		if result then
			local fen = Engine.toFEN(pos)
			local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = result })
			vault.recordGame({ pgn = pgn, result = result, preset = currentPreset, fen = fen })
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

	local startRelayPoller
	local function triggerBotMove(forcePlay)
		if not app.alive or botThinking or isGameEnded() then return false end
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
				useBook = (useBook and not forcePlay),
				gambitBook = gambitBook or (currentWeights.id == "aggressive"),
			})
			if not app.alive or myToken ~= searchToken then return end
			botThinking = false
			lastTelemetry = { score = score or 0, depth = depth or 0, nodes = nodes or 0 }
			if best then
				local san = commitMove(best)
				notify(string.format("Bot played %s (d%d, %d nodes)", san, depth or 0, nodes or 0))
			else
				syncBoard()
			end
		end)
		return true
	end

	local function showHintArrow()
		if isRelayFairPlayLocked() then
			notify("Fair Play: Hints are locked during an active 2P Relay game")
			return false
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

	startRelayPoller = function()
		relayToken = relayToken + 1
		local myRelay = relayToken
		if not twoPlayerMode or not relay.enabled then return end
		if type(task) ~= "table" or type(task.spawn) ~= "function" or type(task.wait) ~= "function" then
			return
		end
		spawnTask(function()
			while app.alive and myRelay == relayToken and twoPlayerMode and relay.enabled do
				local _, ended = Engine.gameStatus(pos, repCounts)
				if ended or clockExpiredResult then break end
				if humanSide == 0 or pos.side ~= humanSide then
					local mv = relay.pollMove(#historyMoves)
					if not app.alive or myRelay ~= relayToken then break end
					if mv and mv.uci then
						local matched = Engine.matchUCI(pos, mv.uci)
						if matched then
							local san = commitMove(matched)
							notify("Opponent played " .. san)
						end
					end
				end
				waitFrame(1.2)
			end
		end)
	end

	local function onUserMove(move)
		if botThinking or clockExpiredResult then return end
		local san, result = commitMove(move)
		if analysisMode then return end
		if twoPlayerMode and relay.enabled then
			spawnTask(function()
				local ok, errMsg = relay.sendMove({
					ply = #historyMoves,
					uci = Engine.toUCI(move),
					san = san,
					fen = Engine.toFEN(pos),
				})
				notify(ok and ("Sent " .. san .. " to relay") or ("Relay error: " .. tostring(errMsg)))
			end)
			if not result then startRelayPoller() end
		elseif not result and not twoPlayerMode then
			triggerBotMove()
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
	})

	function app.newGame()
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		lastTelemetry = { score = 0, depth = 0, nodes = 0 }
		analysisLineText = ""
		whiteClock, blackClock = tcObj.base, tcObj.base
		boardView.clearArrow()
		boardView.clearMoveBadge()
		if twoPlayerMode and relay.enabled and relay.mode == "file" then
			relay.reset()
		else
			relay.lastPly = 0
		end
		syncBoard()
		startClockLoop()
		notify("Started new game")
		if twoPlayerMode then
			startRelayPoller()
		elseif not analysisMode and pos.side ~= humanSide then
			triggerBotMove()
		end
	end

	function app.undo()
		if botThinking then
			searchToken = searchToken + 1
			botThinking = false
		end
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		boardView.clearArrow()
		boardView.clearMoveBadge()
		local steps = (not analysisMode and not twoPlayerMode and pos.side == humanSide and #historyMoves >= 2) and 2 or 1
		if #historyMoves == 0 then
			notify("Nothing to undo")
			return
		end
		for _ = 1, math.min(steps, #historyMoves) do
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
		syncBoard()
		notify("Undid move")
	end

	function app.resign()
		local over = isGameEnded()
		if over then
			notify("Game is already finished")
			return false
		end
		local losingSide = twoPlayerMode and pos.side or humanSide
		manualGameResult = (losingSide == Engine.WHITE) and "0-1" or "1-0"
		playSound("gameover")
		syncBoard()
		local msg = (twoPlayerMode and relay.enabled)
			and string.format("Resigned (%s) — Fair Play unlocked! Click Analyze Game", manualGameResult)
			or string.format("Game Over (%s) — Click Analyze Game to review", manualGameResult)
		notify(msg)
		if context.hooks and type(context.hooks.onGameOver) == "function" then
			pcall(context.hooks.onGameOver, manualGameResult)
		end
		return true
	end

	function app.setTwoPlayerMode(enabled, cfg)
		twoPlayerMode = (enabled == true)
		if cfg then
			relay.configure(cfg)
		end
		if twoPlayerMode then
			enforceRelayFairPlay(false)
			startRelayPoller()
			notify(isRelayFairPlayLocked()
				and ("2P Relay Active (" .. relay.roomId .. ") — Fair Play Lock ON")
				or ("Mode: 2-Player (" .. relay.roomId .. ")"))
		else
			relayToken = relayToken + 1
			notify("Mode: Player vs Bot")
		end
		syncBoard()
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

	-- Flip Side button / SDK Flip: in Bot mode swaps player White <-> Black AND flips board!
	-- In 2P Relay or Analysis mode, rotates visual board orientation.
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

	function app.setPreset(presetId)
		local p = Engine.preset(presetId)
		currentPreset = p.id
		vault.setSetting("preset", currentPreset)
		updateSidebar(pos)
		notify("Difficulty: " .. p.label)
	end

	function app.setTimeControl(tcId)
		tcObj = getTC(tcId)
		timeControlId = tcObj.id
		vault.setSetting("timeControl", timeControlId)
		whiteClock, blackClock = tcObj.base, tcObj.base
		clockExpiredResult = nil
		startClockLoop()
		syncBoard()
		notify("Clock: " .. tcObj.label)
	end

	function app.setTheme(themeId)
		currentTheme = Mods.getTheme(themeId)
		vault.setSetting("theme", currentTheme.id)
		win.applyTheme(currentTheme)
		boardView.applyTheme(currentTheme)
		evalStroke.Color = Win.color3(currentTheme.border)
		rightPane.BackgroundColor3 = Win.color3(currentTheme.panelBg)
		sideStroke.Color = Win.color3(currentTheme.border)
		statusTitle.TextColor3 = Win.color3(currentTheme.text)
		metaLabel.TextColor3 = Win.color3(currentTheme.mutedText)
		openingLabel.TextColor3 = Win.color3(currentTheme.accent)
		clockCapLabel.TextColor3 = Win.color3(currentTheme.text)
		toastLabel.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		toastLabel.TextColor3 = Win.color3(currentTheme.accent)
		moveScroll.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		moveText.TextColor3 = Win.color3(currentTheme.text)
		reviewSummaryBox.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		rss.Color = Win.color3(currentTheme.border)
		reviewSummaryLabel.TextColor3 = Win.color3(currentTheme.text)
		for _, item in ipairs(actionButtons) do
			item.btn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
			item.btn.TextColor3 = Win.color3(currentTheme.text)
			item.stroke.Color = Win.color3(currentTheme.border)
		end
		refreshAnalyzeButtonStyle()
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
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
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
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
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

	function app.getState()
		return {
			humanSide = humanSide,
			flipped = flipped,
			preset = currentPreset,
			analysisMode = analysisMode,
			twoPlayerMode = twoPlayerMode,
			relayLocked = isRelayFairPlayLocked(),
			gameOver = isGameEnded(),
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
		clockToken = clockToken + 1
		botThinking = false
		win.destroy()
		if type(context.onUnload) == "function" then
			pcall(context.onUnload)
		end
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

	-- Review controls bar
	makeStyledButton(reviewBar, "|<", function() app.stepReview("start") end)
	makeStyledButton(reviewBar, "<",  function() app.stepReview(-1) end)
	makeStyledButton(reviewBar, ">",  function() app.stepReview(1) end)
	makeStyledButton(reviewBar, ">|", function() app.stepReview("end") end)

	-- 3x2 Action buttons
	makeStyledButton(btnGrid, "New Game", app.newGame)
	makeStyledButton(btnGrid, "Undo", app.undo)
	makeStyledButton(btnGrid, "Flip Side", app.flipBoard)
	analyzeBtn = makeStyledButton(btnGrid, "Analyze", app.toggleAnalysis)
	hintBtn = makeStyledButton(btnGrid, "Hint", showHintArrow)
	makeStyledButton(btnGrid, "Level", function()
		app.palette.openSubmenu("Change Bot AI Difficulty", buildLevelSubmenu, "Filter bot level...")
	end)
	refreshAnalyzeButtonStyle()

	local function buildCommands()
		local locked = isRelayFairPlayLocked()
		local lockTag = locked and " [LOCKED in Live Relay]" or ""
		local cmds = {
			{
				category = "AI ELO",
				label = "Change Bot Difficulty / Level...",
				keywords = "bot ai elo level strength depth difficulty",
				placeholder = "Choose bot ELO preset...",
				submenu = buildLevelSubmenu,
			},
			{
				category = "Analysis",
				label = (analysisMode and "Disable Live Analysis Mode" or "Enable Live Analysis Mode") .. lockTag,
				keywords = "analyze engine eval pv arrow stockfish fairplay",
				run = app.toggleAnalysis,
			},
			{
				category = "Analysis",
				label = "Analyze Game (Brilliant, Great, Mistake, Blunder, Accuracy)" .. lockTag,
				keywords = "analyze game review accuracy brilliant great blunder mistake book",
				run = app.reviewGame,
			},
			{
				category = "Analysis",
				label = "Review: Jump to Next Key Move (!! / ! / ? / ??)",
				keywords = "next blunder mistake brilliant great jump review",
				run = function() app.stepError(1) end,
			},
			{
				category = "Analysis",
				label = "Review: Jump to Previous Key Move (!! / ! / ? / ??)",
				keywords = "prev previous blunder mistake brilliant great jump review",
				run = function() app.stepError(-1) end,
			},
			{ category = "Game", label = "Swap Player Side (White / Black)", keywords = "color play black white flip side", run = app.swapSide },
			{ category = "Game", label = "Rotate Board View Only", keywords = "flip rotate orientation view", run = app.rotateBoard },
			{ category = "Game", label = "New Game", keywords = "reset restart", run = app.newGame },
			{ category = "Game", label = "Undo Last Move", keywords = "takeback", run = app.undo },
			{ category = "Game", label = "Resign Game (Unlock Post-Game Review)", keywords = "resign forfeit quit end", run = app.resign },
			{ category = "Game", label = "Show Hint Arrow (Best Move)" .. lockTag, keywords = "hint best move arrow", run = showHintArrow },
			{
				category = "Game",
				label = "Force Bot Move Now",
				keywords = "ai play move force bot",
				run = function()
					if not botThinking then triggerBotMove(true) end
				end,
			},
			{
				category = "Audio",
				label = soundMuted and "Unmute Move Sounds" or "Mute Move Sounds",
				keywords = "sound audio sfx mute",
				run = function()
					soundMuted = not soundMuted
					vault.setSetting("soundMuted", soundMuted)
					notify(soundMuted and "Sounds muted" or "Sounds enabled")
				end,
			},
			{
				category = "Book",
				label = useBook and "Disable Opening Book" or "Enable Opening Book",
				keywords = "opening book bot variety",
				run = function()
					useBook = not useBook
					vault.setSetting("useBook", useBook)
					notify(useBook and "Opening book enabled" or "Opening book disabled")
				end,
			},
			{
				category = "Book",
				label = gambitBook and "Book Style: Switch to Mainline Theory" or "Book Style: Enable Sharp Gambits (Alien/Evans/Morra)",
				keywords = "gambit aggressive alien martian evans king morra stafford",
				run = function()
					gambitBook = not gambitBook
					vault.setSetting("gambitBook", gambitBook)
					notify(gambitBook and "Bot Book: Sharp Gambits ON" or "Bot Book: Mainline Theory")
				end,
			},
			{
				category = "Notation",
				label = "Import FEN Position...",
				keywords = "load board fen",
				prompt = {
					title = "Paste FEN string",
					placeholder = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
					submit = app.importFEN,
				},
			},
			{
				category = "Notation",
				label = "Import PGN Game...",
				keywords = "load moves pgn",
				prompt = {
					title = "Paste PGN moves",
					placeholder = "1. e4 e5 2. Nf3 Nc6 3. Bb5 a6",
					submit = app.importPGN,
				},
			},
			{
				category = "Notation",
				label = "Export FEN (Copy / Print)",
				keywords = "copy fen",
				run = function()
					local fen = Engine.toFEN(pos)
					local copied = copyToClipboard(fen)
					print("[chess-rblx] FEN: " .. fen)
					notify(copied and "Copied FEN to clipboard" or "Printed FEN to console")
				end,
			},
			{
				category = "Notation",
				label = "Export PGN (Copy / Print)",
				keywords = "copy pgn",
				run = function()
					local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN })
					local copied = copyToClipboard(pgn)
					print("[chess-rblx] PGN:\n" .. pgn)
					notify(copied and "Copied PGN to clipboard" or "Printed PGN to console")
				end,
			},
			{
				category = "Files",
				label = "Export PGN to File (writefile)...",
				keywords = "save pgn file writefile disk",
				prompt = {
					title = "Save PGN under chess-rblx/saves/",
					initial = "game1.pgn",
					placeholder = "game1.pgn",
					submit = function(name)
						local p = sanitizeFilename(name, ".pgn")
						local _, res = Engine.gameStatus(pos, repCounts)
						local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = res or "*" })
						local ok, werr = vault.fs.writeText(p, pgn)
						notify(ok and ("Saved " .. p) or ("Write failed: " .. tostring(werr)))
					end,
				},
			},
			{
				category = "Files",
				label = "Import PGN from File (readfile)...",
				keywords = "load open pgn file readfile disk",
				prompt = {
					title = "Load PGN from chess-rblx/saves/",
					initial = "game1.pgn",
					placeholder = "game1.pgn",
					submit = function(name)
						local p = sanitizeFilename(name, ".pgn")
						local body, rerr = vault.fs.readText(p)
						if not body then
							notify("Read failed: " .. tostring(rerr))
							return
						end
						app.importPGN(body)
					end,
				},
			},
			{
				category = "Files",
				label = "Export FEN to File (writefile)...",
				keywords = "save fen file writefile disk",
				prompt = {
					title = "Save FEN under chess-rblx/saves/",
					initial = "pos1.fen",
					placeholder = "pos1.fen",
					submit = function(name)
						local p = sanitizeFilename(name, ".fen")
						local ok, werr = vault.fs.writeText(p, Engine.toFEN(pos))
						notify(ok and ("Saved " .. p) or ("Write failed: " .. tostring(werr)))
					end,
				},
			},
			{
				category = "Files",
				label = "Import FEN from File (readfile)...",
				keywords = "load open fen file readfile disk",
				prompt = {
					title = "Load FEN from chess-rblx/saves/",
					initial = "pos1.fen",
					placeholder = "pos1.fen",
					submit = function(name)
						local p = sanitizeFilename(name, ".fen")
						local body, rerr = vault.fs.readText(p)
						if not body then
							notify("Read failed: " .. tostring(rerr))
							return
						end
						app.importFEN(body:gsub("^%s+", ""):gsub("%s+$", ""))
					end,
				},
			},
			{
				category = "Vault",
				label = "Save Current Game to Vault (writefile)",
				keywords = "persist save history writefile",
				run = function()
					local _, res = Engine.gameStatus(pos, repCounts)
					local ok = vault.recordGame({
						pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = res or "*" }),
						result = res or "*",
						preset = currentPreset,
						fen = Engine.toFEN(pos),
					})
					notify(ok and ("Saved (" .. vault.backend .. ")") or "Save failed")
				end,
			},
			{
				category = "Vault",
				label = "Browse & Load Saved Games (readfile)...",
				keywords = "load vault history saved games readfile",
				placeholder = "Select saved game to load...",
				submenu = function()
					local list = vault.listGames()
					if #list == 0 then
						return {
							{
								category = "Vault",
								label = "(No saved games in vault yet)",
								run = function() notify("No saved games in vault") end,
							},
						}
					end
					local sub = {}
					for i = #list, 1, -1 do
						local g = list[i]
						local preview = (g.pgn and g.pgn ~= "") and g.pgn:sub(1, 28) or (g.fen or ""):sub(1, 28)
						sub[#sub + 1] = {
							category = "#" .. tostring(i),
							label = string.format("%s | %s | %s", tostring(g.result or "*"), tostring(g.preset or "?"), preview),
							keywords = tostring(g.result) .. " " .. tostring(g.pgn),
							run = function()
								if g.pgn and g.pgn ~= "" then
									app.importPGN(g.pgn)
								elseif g.fen and g.fen ~= "" then
									app.importFEN(g.fen)
								end
							end,
						}
					end
					return sub
				end,
			},
			{
				category = "Relay",
				label = twoPlayerMode and "Switch to Bot Mode" or "Switch to 2-Player Relay Mode",
				keywords = "multiplayer http network 2p fairplay",
				run = function()
					app.setTwoPlayerMode(not twoPlayerMode)
				end,
			},
			{
				category = "Relay",
				label = "Configure Relay Server URL...",
				keywords = "http url cloudflared tunnel",
				prompt = {
					title = "Enter Relay URL (https://...trycloudflare.com or file://room)",
					initial = relay.baseUrl,
					placeholder = "https://your-tunnel.trycloudflare.com",
					submit = function(url)
						vault.setSetting("relayUrl", url)
						relay.configure({ baseUrl = url })
						enforceRelayFairPlay(false)
						syncBoard()
						if relay.enabled and twoPlayerMode then startRelayPoller() end
						notify(relay.enabled and ("Relay URL saved: " .. url) or "Relay URL saved (no transport)")
					end,
				},
			},
			{
				category = "Relay",
				label = "Set Relay Room ID...",
				keywords = "room code lobby id",
				prompt = {
					title = "Enter Room ID (shared by both players)",
					initial = relay.roomId,
					placeholder = "room-42",
					submit = function(rm)
						vault.setSetting("relayRoom", rm)
						relay.configure({ roomId = rm })
						if relay.enabled and twoPlayerMode then startRelayPoller() end
						notify("Relay Room: " .. relay.roomId)
					end,
				},
			},
			{
				category = "Relay",
				label = "Set Relay Player ID...",
				keywords = "player id name white black",
				prompt = {
					title = "Enter your unique Player ID (e.g. white or black)",
					initial = relay.playerId,
					placeholder = "player1",
					submit = function(pid)
						vault.setSetting("relayPlayer", pid)
						relay.configure({ playerId = pid })
						notify("Relay Player ID: " .. relay.playerId)
					end,
				},
			},
			{
				category = "Relay",
				label = "Use Local File Relay (writefile/readfile)",
				keywords = "local file relay writefile readfile same pc",
				run = function()
					local url = "file://" .. (relay.roomId or "default")
					vault.setSetting("relayUrl", url)
					app.setTwoPlayerMode(true, { baseUrl = url })
					notify("Local File Relay active (Fair Play Lock ON): " .. url)
				end,
			},
			{
				category = "Relay",
				label = "Poll Opponent Move Now",
				keywords = "sync fetch network",
				run = function()
					if not relay.enabled then notify("Relay not configured") return end
					spawnTask(function()
						local mv, rerr = relay.pollMove(#historyMoves)
						if mv and mv.uci then
							local matched = Engine.matchUCI(pos, mv.uci)
							if matched then
								commitMove(matched)
								notify("Applied relay move: " .. mv.uci)
								return
							end
						end
						notify(rerr and ("Relay: " .. tostring(rerr)) or "No new move yet")
					end)
				end,
			},
		}

		for _, preset in ipairs(Engine.PRESETS) do
			local activeTag = (preset.id == currentPreset) and " [ACTIVE]" or ""
			cmds[#cmds + 1] = {
				category = "AI ELO",
				label = "Difficulty: " .. preset.label .. activeTag,
				keywords = "elo bot ai depth level strength " .. preset.id,
				run = function() app.setPreset(preset.id) end,
			}
		end

		for _, tcItem in ipairs(TIME_CONTROLS) do
			cmds[#cmds + 1] = {
				category = "Clock",
				label = "Time Control: " .. tcItem.label,
				keywords = "clock timer blitz rapid bullet " .. tcItem.id,
				run = function() app.setTimeControl(tcItem.id) end,
			}
		end

		for _, th in ipairs(Mods.listThemes()) do
			cmds[#cmds + 1] = {
				category = "Theme",
				label = "Board Theme: " .. th.name,
				keywords = "color skin mod " .. th.id,
				run = function() app.setTheme(th.id) end,
			}
		end

		for _, wt in ipairs(Mods.listWeights()) do
			cmds[#cmds + 1] = {
				category = "PST Mod",
				label = "Eval Weights: " .. (wt.name or wt.id),
				keywords = "pst evaluation weights mod " .. wt.id,
				run = function() app.setWeights(wt.id) end,
			}
		end

		cmds[#cmds + 1] = {
			category = "System",
			label = "Unload Chess Client Cleanly",
			keywords = "exit quit close destroy",
			run = app.unload,
		}
		return cmds
	end

	app.palette = PaletteUI.create(win, {
		theme = currentTheme,
		getCommands = buildCommands,
	})

	win.track(win.cmdButton.MouseButton1Click:Connect(app.palette.toggle))
	win.track(win.closeButton.MouseButton1Click:Connect(app.unload))

	syncBoard()
	startClockLoop()
	if twoPlayerMode and relay.enabled then
		startRelayPoller()
	elseif not analysisMode and not twoPlayerMode and pos.side ~= humanSide then
		triggerBotMove()
	end
	return app
end

return M
