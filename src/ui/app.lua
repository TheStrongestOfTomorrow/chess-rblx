--!optimize 2
-- src/ui/app.lua
-- Main ScreenGui chess workbench orchestrating the board, AI engine,
-- Command Palette, custom themes/PST mods, encrypted vault, and 2P HTTP relay.
local Engine = require("src.core.engine")
local Win = require("ui-lib.window")
local BoardUI = require("src.ui.board")
local PaletteUI = require("src.ui.palette")
local Mods = require("mods.registry")
local Storage = require("src.storage.storage")
local Relay = require("src.net.relay")

local M = {}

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

	local relay = context.relay or Relay.create(context.relayConfig or {})
	local currentTheme = Mods.getTheme(context.theme or vault.getSetting("theme", "slate_dark"))
	local currentWeights = Mods.getWeights(context.weights or vault.getSetting("weights", "balanced"))
	local currentPreset = context.preset or vault.getSetting("preset", Engine.DEFAULT_PRESET)
	local flipped = (context.flipped ~= nil) and context.flipped or vault.getSetting("flipped", false)
	local twoPlayerMode = context.twoPlayer == true
	local humanSide = context.humanSide or Engine.WHITE

	local win, err = Win.createWindow({
		title = "Chess.rblx — Luau Workbench",
		width = context.width or 780,
		height = context.height or 540,
		theme = currentTheme,
	})
	if not win then
		return nil, err
	end

	-- Main split layout inside window.body
	local leftPane = Instance.new("Frame")
	leftPane.Name = "BoardPane"
	leftPane.Size = UDim2.new(0.64, -14, 1, -20)
	leftPane.Position = UDim2.fromOffset(12, 10)
	leftPane.BackgroundTransparency = 1
	leftPane.Parent = win.body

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
	statusTitle.Size = UDim2.new(1, 0, 0, 22)
	statusTitle.BackgroundTransparency = 1
	statusTitle.Font = Enum.Font.GothamBold
	statusTitle.TextSize = 14
	statusTitle.TextXAlignment = Enum.TextXAlignment.Left
	statusTitle.TextColor3 = Win.color3(currentTheme.text)
	statusTitle.Text = "White to move"
	statusTitle.Parent = rightPane

	local metaLabel = Instance.new("TextLabel")
	metaLabel.Size = UDim2.new(1, 0, 0, 34)
	metaLabel.Position = UDim2.fromOffset(0, 24)
	metaLabel.BackgroundTransparency = 1
	metaLabel.Font = Enum.Font.Gotham
	metaLabel.TextSize = 11
	metaLabel.TextWrapped = true
	metaLabel.TextXAlignment = Enum.TextXAlignment.Left
	metaLabel.TextYAlignment = Enum.TextYAlignment.Top
	metaLabel.TextColor3 = Win.color3(currentTheme.mutedText)
	metaLabel.Parent = rightPane

	local toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.new(1, 0, 0, 22)
	toastLabel.Position = UDim2.fromOffset(0, 58)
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
	moveScroll.Size = UDim2.new(1, 0, 1, -168)
	moveScroll.Position = UDim2.fromOffset(0, 86)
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
	local function makeButton(label, onClick)
		local b = Instance.new("TextButton")
		b.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 12
		b.TextColor3 = Win.color3(currentTheme.text)
		b.Text = label
		b.Parent = btnGrid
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
	local lastTelemetry = { score = 0, depth = 0, nodes = 0 }
	local searchToken = 0
	local botThinking = false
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

	local function updateSidebar()
		local status, result = Engine.gameStatus(pos)
		local sideName = (pos.side == Engine.WHITE) and "White" or "Black"
		if status == "checkmate" then
			statusTitle.Text = "Checkmate (" .. tostring(result) .. ")"
		elseif status == "stalemate" then
			statusTitle.Text = "Stalemate (1/2-1/2)"
		elseif status == "fifty-move" then
			statusTitle.Text = "Draw: 50-move rule"
		elseif botThinking then
			statusTitle.Text = sideName .. " thinking..."
		elseif status == "check" then
			statusTitle.Text = sideName .. " in check!"
		else
			statusTitle.Text = sideName .. " to move"
		end

		local presetObj = Engine.preset(currentPreset)
		local modeLabel = twoPlayerMode and "2P Relay" or ("Bot: " .. presetObj.label)
		metaLabel.Text = string.format(
			"%s | PST: %s\nEval %+d cp | d%d (%d nodes)",
			modeLabel,
			currentWeights.name or currentWeights.id,
			lastTelemetry.score or 0,
			lastTelemetry.depth or 0,
			lastTelemetry.nodes or 0
		)

		if #sanLog == 0 then
			moveText.Text = "(No moves yet)"
		else
			local lines = {}
			for i = 1, #sanLog, 2 do
				local n = math.floor((i - 1) / 2) + 1
				local w = sanLog[i] or ""
				local bl = sanLog[i + 1]
				lines[#lines + 1] = bl and string.format("%d. %s %s", n, w, bl) or string.format("%d. %s", n, w)
			end
			moveText.Text = table.concat(lines, "\n")
		end
	end

	local function syncBoard()
		local last = historyMoves[#historyMoves]
		local allowInput = not botThinking and (twoPlayerMode or pos.side == humanSide)
		local activeSide = twoPlayerMode and 0 or humanSide
		boardView.setInteractive(allowInput, activeSide)
		boardView.setPosition(pos, last, flipped)
		updateSidebar()
	end

	local function commitMove(move)
		local san = Engine.toSAN(pos, move)
		local prev = Engine.applyMove(pos, move)
		historyMoves[#historyMoves + 1] = move
		historyStates[#historyStates + 1] = prev
		sanLog[#sanLog + 1] = san

		local status, result = Engine.gameStatus(pos)
		if type(context.hooks) == "table" and type(context.hooks.onMove) == "function" then
			pcall(context.hooks.onMove, { san = san, uci = Engine.toUCI(move), fen = Engine.toFEN(pos), status = status })
		end
		if result then
			vault.recordGame({
				pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = result }),
				result = result,
				preset = currentPreset,
				fen = Engine.toFEN(pos),
			})
			if type(context.hooks) == "table" and type(context.hooks.onGameOver) == "function" then
				pcall(context.hooks.onGameOver, result)
			end
		end
		syncBoard()
		return san, result
	end

	local function triggerBotMove(force)
		if not app.alive then return end
		if not force and twoPlayerMode then return end
		local status = Engine.gameStatus(pos)
		if status == "checkmate" or status == "stalemate" or status == "fifty-move" then return end
		if not force and pos.side == humanSide then return end

		searchToken = searchToken + 1
		local myToken = searchToken
		botThinking = true
		syncBoard()

		spawnTask(function()
			local best, score, nodes, depth = Engine.search(pos, {
				preset = currentPreset,
				weights = currentWeights,
				yield = function() waitFrame(0) end,
				yieldEvery = 2500,
			})
			if not app.alive or myToken ~= searchToken then
				return
			end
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

	local function onUserMove(move)
		if botThinking then return end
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
		elseif not result and not twoPlayerMode then
			triggerBotMove()
		end
	end

	boardView = BoardUI.create(leftPane, {
		theme = currentTheme,
		flipped = flipped,
		humanSide = humanSide,
		assetBaseUrl = context.assetBaseUrl,
		assetCacheDir = context.assetCacheDir,
		disableCustomAssets = context.disableCustomAssets,
		assets = context.assets,
		onMove = onUserMove,
	})

	function app.newGame()
		searchToken = searchToken + 1
		botThinking = false
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog = {}, {}, {}
		lastTelemetry = { score = 0, depth = 0, nodes = 0 }
		syncBoard()
		notify("Started new game")
		if not twoPlayerMode and pos.side ~= humanSide then
			triggerBotMove()
		end
	end

	function app.undo()
		if botThinking then
			searchToken = searchToken + 1
			botThinking = false
		end
		local steps = (not twoPlayerMode and pos.side == humanSide and #historyMoves >= 2) and 2 or 1
		if #historyMoves == 0 then
			notify("Nothing to undo")
			return
		end
		for _ = 1, math.min(steps, #historyMoves) do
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
		updateSidebar()
		notify("Difficulty: " .. p.label)
	end

	function app.setTheme(themeId)
		currentTheme = Mods.getTheme(themeId)
		vault.setSetting("theme", currentTheme.id)
		win.applyTheme(currentTheme)
		boardView.applyTheme(currentTheme)
		rightPane.BackgroundColor3 = Win.color3(currentTheme.panelBg)
		sideStroke.Color = Win.color3(currentTheme.border)
		statusTitle.TextColor3 = Win.color3(currentTheme.text)
		metaLabel.TextColor3 = Win.color3(currentTheme.mutedText)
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
		updateSidebar()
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
		pos = parsed
		startFEN = fen
		historyMoves, historyStates, sanLog = {}, {}, {}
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
		pos = parsed.startFEN and Engine.fromFEN(parsed.startFEN) or Engine.initialPosition()
		startFEN = parsed.startFEN
		historyMoves, historyStates, sanLog = {}, {}, {}
		for i = 1, #parsed.moves do
			local m = parsed.moves[i]
			sanLog[#sanLog + 1] = Engine.toSAN(pos, m)
			historyStates[#historyStates + 1] = Engine.applyMove(pos, m)
			historyMoves[#historyMoves + 1] = m
		end
		syncBoard()
		notify("Imported PGN (" .. tostring(#historyMoves) .. " plies)")
		return true
	end

	function app.unload()
		if not app.alive then return end
		app.alive = false
		searchToken = searchToken + 1
		botThinking = false
		pcall(vault.save)
		win.destroy()
		if type(context.onUnload) == "function" then
			pcall(context.onUnload)
		end
		if type(context.hooks) == "table" and type(context.hooks.onUnload) == "function" then
			pcall(context.hooks.onUnload)
		end
	end

	makeButton("New Game", app.newGame)
	makeButton("Undo", app.undo)
	makeButton("Flip Board", app.flipBoard)
	makeButton("Hint / AI Move", function()
		if botThinking then return end
		triggerBotMove(true)
	end)

	local function buildCommands()
		local cmds = {
			{ category = "Game", label = "New Game", keywords = "reset restart", run = app.newGame },
			{ category = "Game", label = "Flip Board", keywords = "rotate orientation", run = app.flipBoard },
			{ category = "Game", label = "Undo Last Move", keywords = "takeback", run = app.undo },
			{
				category = "Game",
				label = "Swap Player Side (White / Black)",
				keywords = "color play black white",
				run = function()
					humanSide = -humanSide
					flipped = (humanSide == Engine.BLACK)
					syncBoard()
					notify(humanSide == Engine.WHITE and "Playing as White" or "Playing as Black")
					if not twoPlayerMode and pos.side ~= humanSide then triggerBotMove() end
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
				category = "Vault",
				label = "Save Current Game to Vault",
				keywords = "persist save history",
				run = function()
					local _, res = Engine.gameStatus(pos)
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
				category = "Relay",
				label = twoPlayerMode and "Switch to Bot Mode" or "Switch to 2-Player Relay Mode",
				keywords = "multiplayer http network",
				run = function()
					twoPlayerMode = not twoPlayerMode
					syncBoard()
					notify(twoPlayerMode and "Mode: 2-Player HTTP Relay" or "Mode: Player vs Bot")
				end,
			},
			{
				category = "Relay",
				label = "Configure Relay Server URL...",
				keywords = "http url room",
				prompt = {
					title = "Enter HTTP Relay base URL",
					initial = relay.baseUrl,
					placeholder = "https://your-relay.example.com",
					submit = function(url)
						relay.configure({ baseUrl = url })
						notify(relay.enabled and ("Relay connected: " .. url) or "Relay URL saved (no HTTP transport)")
					end,
				},
			},
			{
				category = "Relay",
				label = "Poll Opponent Move from Relay",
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
	return app
end

return M
