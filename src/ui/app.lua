--!optimize 2
-- src/ui/app.lua
-- Main ScreenGui chess workbench orchestrating:
--   - Eval bar, interactive board (PNG/badge + drag-drop + hint arrows), captured strip
--   - Move list + review controls (|< < > >|) + optional chess clocks
--   - Ctrl+K Command Palette (ELO, Relay URL/Room/Player/File mode, Vault browser,
--     writefile/readfile .pgn/.fen I/O, Opening Book, Clocks, Sound mute, Themes/PST)
--   - Async search cancellation, cooperative yielding, encrypted vault, and 2P auto-polling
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
	move    = "rbxassetid://9118823101",
	capture = "rbxassetid://9118826040",
	castle  = "rbxassetid://9118823101",
	check   = "rbxassetid://9118828562",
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
	local flipped = (context.flipped ~= nil) and context.flipped or vault.getSetting("flipped", false)
	local soundMuted = (context.soundMuted ~= nil) and context.soundMuted or vault.getSetting("soundMuted", false)
	local useBook = (context.useBook ~= nil) and context.useBook or vault.getSetting("useBook", true)
	local timeControlId = context.timeControl or vault.getSetting("timeControl", "untimed")
	local twoPlayerMode = context.twoPlayer == true
	local humanSide = context.humanSide or Engine.WHITE

	local function getTC(id)
		for _, tc in ipairs(TIME_CONTROLS) do
			if tc.id == id then return tc end
		end
		return TIME_CONTROLS[1]
	end

	local win, err = Win.createWindow({
		title = "Chess.rblx — Luau Workbench",
		width = context.width or 790,
		height = context.height or 550,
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

	local clockCapLabel = Instance.new("TextLabel")
	clockCapLabel.Name = "ClockAndMaterial"
	clockCapLabel.Size = UDim2.new(1, 0, 0, 32)
	clockCapLabel.Position = UDim2.fromOffset(0, 51)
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
	toastLabel.Position = UDim2.fromOffset(0, 86)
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
	moveScroll.Size = UDim2.new(1, 0, 1, -228)
	moveScroll.Position = UDim2.fromOffset(0, 114)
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

	-- Move review controls (|<  <  >  >|)
	local reviewBar = Instance.new("Frame")
	reviewBar.Name = "ReviewBar"
	reviewBar.Size = UDim2.new(1, 0, 0, 26)
	reviewBar.Position = UDim2.new(0, 0, 1, -108)
	reviewBar.BackgroundTransparency = 1
	reviewBar.Parent = rightPane

	local reviewLayout = Instance.new("UIGridLayout")
	reviewLayout.CellSize = UDim2.new(0.235, 0, 1, 0)
	reviewLayout.CellPadding = UDim2.new(0.02, 0, 0, 0)
	reviewLayout.Parent = reviewBar

	local btnGrid = Instance.new("Frame")
	btnGrid.Size = UDim2.new(1, 0, 0, 74)
	btnGrid.Position = UDim2.new(0, 0, 1, -74)
	btnGrid.BackgroundTransparency = 1
	btnGrid.Parent = rightPane

	local btnLayout = Instance.new("UIGridLayout")
	btnLayout.CellSize = UDim2.new(0.48, 0, 0, 32)
	btnLayout.CellPadding = UDim2.new(0.04, 0, 0, 8)
	btnLayout.Parent = btnGrid

	local actionButtons = {}
	local function makeStyledButton(parentFrame, label, onClick)
		local b = Instance.new("TextButton")
		b.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 12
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
	local repCounts = { [Engine.positionKey(pos)] = 1 }
	local lastTelemetry = { score = 0, depth = 0, nodes = 0 }
	local searchToken = 0
	local relayToken = 0
	local clockToken = 0
	local botThinking = false
	local reviewIdx = nil
	local clockExpiredResult = nil
	local tcObj = getTC(timeControlId)
	local whiteClock = tcObj.base
	local blackClock = tcObj.base
	local boardView

	local app = {
		window = win,
		vault = vault,
		relay = relay,
		alive = true,
	}

	local function notify(msg)
		toastLabel.Text = msg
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

	local function updateEvalBar(whiteCp)
		local ratio
		if math.abs(whiteCp) >= 900000 then
			ratio = (whiteCp > 0) and 0.96 or 0.04
		else
			ratio = 0.5 + 0.46 * (whiteCp / (math.abs(whiteCp) + 450))
		end
		evalWhiteFill.Size = UDim2.fromScale(1, ratio)
		evalWhiteFill.Position = UDim2.fromScale(0, 1 - ratio)
	end

	local function updateSidebar(displayPos)
		local cur = displayPos or pos
		local status, result = Engine.gameStatus(pos, repCounts)
		if clockExpiredResult then
			status = "timeout"
			result = clockExpiredResult
		end

		local sideName = (pos.side == Engine.WHITE) and "White" or "Black"
		if reviewIdx ~= nil then
			statusTitle.Text = string.format("Review (%d / %d)", reviewIdx, #historyMoves)
		elseif status == "timeout" then
			statusTitle.Text = "Time out (" .. tostring(result) .. ")"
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
		local modeLabel = twoPlayerMode
			and ("2P " .. (relay.mode == "file" and "File" or "Relay") .. " (" .. relay.roomId .. ")")
			or ("Bot: " .. presetObj.label)
		local whiteEval = (pos.side == Engine.WHITE) and (lastTelemetry.score or 0) or -(lastTelemetry.score or 0)
		updateEvalBar(whiteEval)

		metaLabel.Text = string.format(
			"%s | %s\nEval %+d cp | d%d (%d nodes)",
			modeLabel,
			currentWeights.name or currentWeights.id,
			whiteEval,
			lastTelemetry.depth or 0,
			lastTelemetry.nodes or 0
		)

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
				local w = sanLog[i] or ""
				local bl = sanLog[i + 1]
				if reviewIdx == i then w = "[" .. w .. "]" end
				if bl and reviewIdx == (i + 1) then bl = "[" .. bl .. "]" end
				lines[#lines + 1] = bl and string.format("%d. %s %s", n, w, bl) or string.format("%d. %s", n, w)
			end
			moveText.Text = table.concat(lines, "\n")
		end
	end

	local function syncBoard()
		if reviewIdx ~= nil then
			local rPos, rLast = buildPositionAt(reviewIdx)
			boardView.setInteractive(false, 0)
			boardView.setPosition(rPos, rLast, flipped)
			updateSidebar(rPos)
			return
		end
		local _, ended = Engine.gameStatus(pos, repCounts)
		local isOver = (ended ~= nil) or (clockExpiredResult ~= nil)
		local last = historyMoves[#historyMoves]
		local allowInput = (not isOver) and (not botThinking) and (twoPlayerMode or pos.side == humanSide)
		local activeSide = twoPlayerMode and 0 or humanSide
		boardView.setInteractive(allowInput, activeSide)
		boardView.setPosition(pos, last, flipped)
		updateSidebar(pos)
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
				local _, ended = Engine.gameStatus(pos, repCounts)
				if not ended and not clockExpiredResult and #historyMoves > 0 then
					if pos.side == Engine.WHITE then
						whiteClock = math.max(0, whiteClock - dt)
						if whiteClock <= 0 then
							clockExpiredResult = "0-1"
							playSound("gameover")
							syncBoard()
							notify("White flagged — 0-1")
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
							notify("Black flagged — 1-0")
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
		reviewIdx = nil
		boardView.clearArrow()
		local mover = pos.side
		local san = Engine.toSAN(pos, move)
		sanLog[#sanLog + 1] = san
		historyStates[#historyStates + 1] = Engine.applyMove(pos, move)
		historyMoves[#historyMoves + 1] = move

		if tcObj.inc > 0 then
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
			if context.hooks and type(context.hooks.onGameOver) == "function" then
				pcall(context.hooks.onGameOver, result)
			end
		end
		return san, result
	end

	local startRelayPoller
	local function triggerBotMove(forcePlay)
		if not app.alive or botThinking or clockExpiredResult then return end
		if not forcePlay and (twoPlayerMode or pos.side == humanSide) then return end
		local _, ended = Engine.gameStatus(pos, repCounts)
		if ended then return end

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
	end

	local function showHintArrow()
		if botThinking or clockExpiredResult then return end
		local _, ended = Engine.gameStatus(pos, repCounts)
		if ended then return end
		searchToken = searchToken + 1
		local myToken = searchToken
		botThinking = true
		syncBoard()
		spawnTask(function()
			local best, score, nodes, depth, pv = Engine.search(pos, {
				preset = currentPreset,
				weights = currentWeights,
				repCounts = repCounts,
				useBook = false,
			})
			if not app.alive or myToken ~= searchToken then return end
			botThinking = false
			lastTelemetry = { score = score or 0, depth = depth or 0, nodes = nodes or 0 }
			syncBoard()
			if best then
				boardView.setArrow(best.from, best.to, currentTheme.accent)
				local lineStr = Engine.toSAN(pos, best)
				if pv and #pv > 1 then
					local cloneP = Engine.clone(pos)
					local parts = {}
					for i = 1, math.min(4, #pv) do
						parts[#parts + 1] = Engine.toSAN(cloneP, pv[i])
						Engine.applyMove(cloneP, pv[i])
					end
					lineStr = table.concat(parts, " ")
				end
				notify(string.format("Hint: %s (%+d cp, d%d)", lineStr, score or 0, depth or 0))
			end
		end)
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
		humanSide = humanSide,
		assetBaseUrl = context.assetBaseUrl,
		assetCacheDir = context.assetCacheDir,
		disableCustomAssets = context.disableCustomAssets,
		assets = context.assets,
		track = win.track,
		onMove = onUserMove,
	})

	function app.newGame()
		searchToken = searchToken + 1
		botThinking = false
		reviewIdx = nil
		clockExpiredResult = nil
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog = {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		lastTelemetry = { score = 0, depth = 0, nodes = 0 }
		whiteClock, blackClock = tcObj.base, tcObj.base
		boardView.clearArrow()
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
		elseif pos.side ~= humanSide then
			triggerBotMove()
		end
	end

	function app.undo()
		if botThinking then
			searchToken = searchToken + 1
			botThinking = false
		end
		reviewIdx = nil
		clockExpiredResult = nil
		boardView.clearArrow()
		local steps = (not twoPlayerMode and pos.side == humanSide and #historyMoves >= 2) and 2 or 1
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
			table.remove(sanLog)
			Engine.unmake(pos, m, prev)
		end
		syncBoard()
		notify("Undid move")
	end

	function app.flipBoard()
		flipped = not flipped
		vault.setSetting("flipped", flipped)
		boardView.setFlipped(flipped)
		notify(flipped and "Board flipped (Black bottom)" or "Board flipped (White bottom)")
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
		clockCapLabel.TextColor3 = Win.color3(currentTheme.text)
		toastLabel.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		toastLabel.TextColor3 = Win.color3(currentTheme.accent)
		moveScroll.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		moveText.TextColor3 = Win.color3(currentTheme.text)
		for _, item in ipairs(actionButtons) do
			item.btn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
			item.btn.TextColor3 = Win.color3(currentTheme.text)
			item.stroke.Color = Win.color3(currentTheme.border)
		end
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
		botThinking = false
		reviewIdx = nil
		clockExpiredResult = nil
		pos = parsed
		startFEN = fen
		historyMoves, historyStates, sanLog = {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		boardView.clearArrow()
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
		botThinking = false
		reviewIdx = nil
		clockExpiredResult = nil
		pos = parsed.startFEN and Engine.fromFEN(parsed.startFEN) or Engine.initialPosition()
		startFEN = parsed.startFEN
		historyMoves, historyStates, sanLog = {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		boardView.clearArrow()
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
		if reviewIdx ~= nil then
			notify(string.format("Review: ply %d / %d", reviewIdx, #historyMoves))
		else
			notify("Returned to live position")
		end
	end

	function app.unload()
		if not app.alive then return end
		app.alive = false
		searchToken = searchToken + 1
		relayToken = relayToken + 1
		clockToken = clockToken + 1
		botThinking = false
		win.destroy()
		if type(context.onUnload) == "function" then
			pcall(context.onUnload)
		end
	end

	-- Review controls bar
	makeStyledButton(reviewBar, "|<", function() app.stepReview("start") end)
	makeStyledButton(reviewBar, "<",  function() app.stepReview(-1) end)
	makeStyledButton(reviewBar, ">",  function() app.stepReview(1) end)
	makeStyledButton(reviewBar, ">|", function() app.stepReview("end") end)

	-- Action buttons (2x2)
	makeStyledButton(btnGrid, "New Game", app.newGame)
	makeStyledButton(btnGrid, "Undo", app.undo)
	makeStyledButton(btnGrid, "Flip Board", app.flipBoard)
	makeStyledButton(btnGrid, "Hint", showHintArrow)

	local function buildCommands()
		local cmds = {
			{ category = "Game", label = "New Game", keywords = "reset restart", run = app.newGame },
			{ category = "Game", label = "Flip Board", keywords = "rotate orientation", run = app.flipBoard },
			{ category = "Game", label = "Undo Last Move", keywords = "takeback", run = app.undo },
			{ category = "Game", label = "Show Hint Arrow (Best Move)", keywords = "hint best move arrow analyze", run = showHintArrow },
			{
				category = "Game",
				label = "Force Bot Move Now",
				keywords = "ai play move force",
				run = function()
					if not botThinking then triggerBotMove(true) end
				end,
			},
			{
				category = "Game",
				label = "Swap Player Side (White / Black)",
				keywords = "color play black white",
				run = function()
					humanSide = -humanSide
					flipped = (humanSide == Engine.BLACK)
					syncBoard()
					notify(humanSide == Engine.WHITE and "Playing as White" or "Playing as Black")
					if twoPlayerMode then
						startRelayPoller()
					elseif pos.side ~= humanSide then
						triggerBotMove()
					end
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
				keywords = "multiplayer http network 2p",
				run = function()
					twoPlayerMode = not twoPlayerMode
					syncBoard()
					if twoPlayerMode then
						startRelayPoller()
						notify("Mode: 2-Player Relay (" .. relay.roomId .. ")")
					else
						relayToken = relayToken + 1
						notify("Mode: Player vs Bot")
					end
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
					relay.configure({ baseUrl = url })
					twoPlayerMode = true
					syncBoard()
					startRelayPoller()
					notify("Local File Relay active: " .. url)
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

		for _, tcItem in ipairs(TIME_CONTROLS) do
			cmds[#cmds + 1] = {
				category = "Clock",
				label = "Time Control: " .. tcItem.label,
				keywords = "clock timer blitz rapid bullet " .. tcItem.id,
				run = function() app.setTimeControl(tcItem.id) end,
			}
		end

		for _, preset in ipairs(Engine.PRESETS) do
			cmds[#cmds + 1] = {
				category = "AI ELO",
				label = "Difficulty: " .. preset.label,
				keywords = "elo bot ai depth " .. preset.id,
				run = function() app.setPreset(preset.id) end,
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
	end
	return app
end

return M
