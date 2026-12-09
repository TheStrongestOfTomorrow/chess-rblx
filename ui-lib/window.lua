--!optimize 2
-- ui-lib/window.lua
-- Lightweight draggable & resizable Roblox ScreenGui window manager.
-- Includes dynamic host checks so the module loads cleanly even off-Roblox.
local M = {}

local function getService(name)
	if type(game) ~= "userdata" and type(game) ~= "table" then return nil end
	local ok, svc = pcall(function() return game:GetService(name) end)
	return ok and svc or nil
end

function M.color3(rgb)
	if typeof and Color3 and Color3.fromRGB then
		return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	end
	return rgb
end

local function resolveGuiParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	local coreGui = getService("CoreGui")
	if coreGui then
		local ok = pcall(function() return coreGui.Name end)
		if ok then return coreGui end
	end
	local players = getService("Players")
	if players and players.LocalPlayer then
		return players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			or players.LocalPlayer:WaitForChild("PlayerGui", 5)
	end
	return nil
end

function M.createWindow(opts)
	opts = opts or {}
	local UIS = getService("UserInputService")
	local Players = getService("Players")
	local parent = opts.parent or resolveGuiParent()
	if not parent then
		return nil, "no Roblox GUI container available"
	end

	local title = opts.title or "Chess Workbench"
	local width = opts.width or 760
	local height = opts.height or 540
	local minW = opts.minWidth or 520
	local minH = opts.minHeight or 380
	local theme = opts.theme

	local connections = {}
	local function track(conn)
		if conn then connections[#connections + 1] = conn end
		return conn
	end

	local screen = Instance.new("ScreenGui")
	screen.Name = opts.name or "ChessRBLX_ScreenGui"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.DisplayOrder = opts.displayOrder or 50

	if type(syn) == "table" and type(syn.protect_gui) == "function" then
		pcall(syn.protect_gui, screen)
	end
	screen.Parent = parent

	local root = Instance.new("Frame")
	root.Name = "Window"
	root.Size = UDim2.fromOffset(width, height)
	root.Position = opts.position or UDim2.new(0.5, -math.floor(width / 2), 0.5, -math.floor(height / 2))
	root.BackgroundColor3 = M.color3(theme.windowBg)
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Parent = screen

	local rootCorner = Instance.new("UICorner")
	rootCorner.CornerRadius = UDim.new(0, 10)
	rootCorner.Parent = root

	local rootStroke = Instance.new("UIStroke")
	rootStroke.Color = M.color3(theme.border)
	rootStroke.Thickness = 1.5
	rootStroke.Parent = root

	-- Title bar (drag handle)
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 38)
	header.BackgroundColor3 = M.color3(theme.panelBg)
	header.BorderSizePixel = 0
	header.Active = true
	header.Parent = root

	local headerDivider = Instance.new("Frame")
	headerDivider.Size = UDim2.new(1, 0, 0, 1)
	headerDivider.Position = UDim2.new(0, 0, 1, -1)
	headerDivider.BackgroundColor3 = M.color3(theme.border)
	headerDivider.BorderSizePixel = 0
	headerDivider.Parent = header

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.BackgroundTransparency = 1
	titleLabel.Position = UDim2.fromOffset(14, 0)
	titleLabel.Size = UDim2.new(1, -244, 1, 0)
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 14
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextColor3 = M.color3(theme.text)
	titleLabel.Text = title
	titleLabel.Parent = header

	local cmdBtn = Instance.new("TextButton")
	cmdBtn.Name = "PaletteButton"
	cmdBtn.Size = UDim2.fromOffset(122, 24)
	cmdBtn.Position = UDim2.new(1, -226, 0.5, -12)
	cmdBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
	cmdBtn.BorderSizePixel = 0
	cmdBtn.Font = Enum.Font.GothamMedium
	cmdBtn.TextSize = 11
	cmdBtn.TextColor3 = M.color3(theme.mutedText)
	cmdBtn.Text = "Commands (Ctrl+K)"
	cmdBtn.AutoButtonColor = true
	cmdBtn.Parent = header
	local cmdCorner = Instance.new("UICorner")
	cmdCorner.CornerRadius = UDim.new(0, 6)
	cmdCorner.Parent = cmdBtn
	local cmdStroke = Instance.new("UIStroke")
	cmdStroke.Color = M.color3(theme.border)
	cmdStroke.Thickness = 1
	cmdStroke.Parent = cmdBtn

	local fullBtn = Instance.new("TextButton")
	fullBtn.Name = "Fullscreen"
	fullBtn.Size = UDim2.fromOffset(26, 24)
	fullBtn.Position = UDim2.new(1, -96, 0.5, -12)
	fullBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
	fullBtn.BorderSizePixel = 0
	fullBtn.Font = Enum.Font.GothamBold
	fullBtn.TextSize = 11
	fullBtn.TextColor3 = M.color3(theme.text)
	fullBtn.Text = "[]"
	fullBtn.Parent = header
	local fullCorner = Instance.new("UICorner")
	fullCorner.CornerRadius = UDim.new(0, 6)
	fullCorner.Parent = fullBtn
	local fullStroke = Instance.new("UIStroke")
	fullStroke.Color = M.color3(theme.border)
	fullStroke.Thickness = 1
	fullStroke.Parent = fullBtn

	local minBtn = Instance.new("TextButton")
	minBtn.Name = "Minimize"
	minBtn.Size = UDim2.fromOffset(26, 24)
	minBtn.Position = UDim2.new(1, -64, 0.5, -12)
	minBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
	minBtn.BorderSizePixel = 0
	minBtn.Font = Enum.Font.GothamBold
	minBtn.TextSize = 14
	minBtn.TextColor3 = M.color3(theme.text)
	minBtn.Text = "-"
	minBtn.Parent = header
	local minCorner = Instance.new("UICorner")
	minCorner.CornerRadius = UDim.new(0, 6)
	minCorner.Parent = minBtn

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "Close"
	closeBtn.Size = UDim2.fromOffset(26, 24)
	closeBtn.Position = UDim2.new(1, -32, 0.5, -12)
	closeBtn.BackgroundColor3 = Color3.fromRGB(185, 62, 62)
	closeBtn.BorderSizePixel = 0
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 12
	closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeBtn.Text = "X"
	closeBtn.Parent = header
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 6)
	closeCorner.Parent = closeBtn

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Position = UDim2.fromOffset(0, 38)
	body.Size = UDim2.new(1, 0, 1, -38)
	body.BackgroundTransparency = 1
	body.Parent = root

	-- Resize grip (bottom-right)
	local grip = Instance.new("TextButton")
	grip.Name = "ResizeGrip"
	grip.Size = UDim2.fromOffset(18, 18)
	grip.Position = UDim2.new(1, -18, 1, -18)
	grip.BackgroundTransparency = 1
	grip.Text = "//"
	grip.Font = Enum.Font.Code
	grip.TextSize = 12
	grip.TextColor3 = M.color3(theme.mutedText)
	grip.ZIndex = 20
	grip.Parent = root

	-- Drag & Resize interaction
	local dragging, resizing = false, false
	local dragStartMouse, dragStartPos, dragStartSize
	local savedHeight = height
	local minimized = false
	local fullscreen = false
	local savedBounds = { size = root.Size, pos = root.Position }
	local fullscreenCallbacks = {}

	local function clampPosition(x, y, w, h)
		local viewSize = screen.AbsoluteSize
		if viewSize.X <= 0 or viewSize.Y <= 0 then return x, y end
		local maxX = math.max(0, viewSize.X - 60)
		local maxY = math.max(0, viewSize.Y - 40)
		return math.clamp(x, -w + 80, maxX), math.clamp(y, 0, maxY)
	end

	if UIS then
		track(header.InputBegan:Connect(function(input)
			if fullscreen then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStartMouse = Vector2.new(input.Position.X, input.Position.Y)
				dragStartPos = Vector2.new(root.AbsolutePosition.X, root.AbsolutePosition.Y)
			end
		end))

		track(grip.InputBegan:Connect(function(input)
			if minimized or fullscreen then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				resizing = true
				dragStartMouse = Vector2.new(input.Position.X, input.Position.Y)
				dragStartSize = Vector2.new(root.AbsoluteSize.X, root.AbsoluteSize.Y)
			end
		end))

		track(UIS.InputChanged:Connect(function(input)
			if fullscreen or (not dragging and not resizing) then return end
			if input.UserInputType ~= Enum.UserInputType.MouseMovement
				and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStartMouse
			if dragging then
				local nx, ny = clampPosition(
					dragStartPos.X + delta.X,
					dragStartPos.Y + delta.Y,
					root.AbsoluteSize.X,
					root.AbsoluteSize.Y
				)
				root.Position = UDim2.fromOffset(nx, ny)
			elseif resizing then
				local view = screen.AbsoluteSize
				local maxW = math.max(minW, view.X - 24)
				local maxH = math.max(minH, view.Y - 24)
				local nw = math.clamp(dragStartSize.X + delta.X, minW, maxW)
				local nh = math.clamp(dragStartSize.Y + delta.Y, minH, maxH)
				savedHeight = nh
				root.Size = UDim2.fromOffset(nw, nh)
			end
		end))

		track(UIS.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
				resizing = false
			end
		end))
	end

	local win = {
		screen = screen,
		root = root,
		header = header,
		body = body,
		titleLabel = titleLabel,
		cmdButton = cmdBtn,
		fullscreenButton = fullBtn,
		minimizeButton = minBtn,
		closeButton = closeBtn,
		alive = true,
	}

	function win.isFullscreen()
		return fullscreen
	end

	function win.setFullscreen(flag)
		local target = (flag == true)
		if target == fullscreen then
			return fullscreen
		end
		fullscreen = target
		if fullscreen then
			if minimized then
				minimized = false
				body.Visible = true
				minBtn.Text = "-"
				root.Size = UDim2.fromOffset(root.AbsoluteSize.X, math.max(minH, savedHeight))
			end
			savedBounds = { size = root.Size, pos = root.Position }
			dragging = false
			resizing = false
			root.Position = UDim2.fromOffset(0, 0)
			root.Size = UDim2.fromScale(1, 1)
			rootCorner.CornerRadius = UDim.new(0, 0)
			grip.Visible = false
			fullBtn.Text = "><"
		else
			local restore = savedBounds or {}
			root.Size = restore.size or UDim2.fromOffset(width, height)
			root.Position = restore.pos or (opts.position or UDim2.new(0.5, -math.floor(width / 2), 0.5, -math.floor(height / 2)))
			rootCorner.CornerRadius = UDim.new(0, 10)
			grip.Visible = not minimized
			fullBtn.Text = "[]"
		end
		for i = 1, #fullscreenCallbacks do
			pcall(fullscreenCallbacks[i], fullscreen)
		end
		return fullscreen
	end

	function win.toggleFullscreen()
		return win.setFullscreen(not fullscreen)
	end

	function win.onFullscreenChanged(fn)
		if type(fn) == "function" then
			fullscreenCallbacks[#fullscreenCallbacks + 1] = fn
		end
	end

	track(fullBtn.MouseButton1Click:Connect(function()
		win.toggleFullscreen()
	end))

	track(minBtn.MouseButton1Click:Connect(function()
		if fullscreen then
			win.setFullscreen(false)
		end
		minimized = not minimized
		if minimized then
			savedHeight = root.AbsoluteSize.Y
			body.Visible = false
			grip.Visible = false
			root.Size = UDim2.fromOffset(root.AbsoluteSize.X, 38)
			minBtn.Text = "+"
		else
			body.Visible = true
			grip.Visible = true
			root.Size = UDim2.fromOffset(root.AbsoluteSize.X, math.max(minH, savedHeight))
			minBtn.Text = "-"
		end
	end))

	function win.setTitle(text)
		titleLabel.Text = text
	end

	function win.setVisible(visible)
		screen.Enabled = visible
	end

	function win.toggle()
		screen.Enabled = not screen.Enabled
		return screen.Enabled
	end

	function win.applyTheme(newTheme)
		theme = newTheme
		root.BackgroundColor3 = M.color3(theme.windowBg)
		rootStroke.Color = M.color3(theme.border)
		header.BackgroundColor3 = M.color3(theme.panelBg)
		headerDivider.BackgroundColor3 = M.color3(theme.border)
		titleLabel.TextColor3 = M.color3(theme.text)
		cmdBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
		cmdBtn.TextColor3 = M.color3(theme.mutedText)
		cmdStroke.Color = M.color3(theme.border)
		fullBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
		fullBtn.TextColor3 = M.color3(theme.text)
		fullStroke.Color = M.color3(theme.border)
		minBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
		minBtn.TextColor3 = M.color3(theme.text)
		grip.TextColor3 = M.color3(theme.mutedText)
	end

	function win.track(conn)
		return track(conn)
	end

	function win.destroy()
		if not win.alive then return end
		win.alive = false
		for i = 1, #connections do
			pcall(function() connections[i]:Disconnect() end)
		end
		connections = {}
		pcall(function() screen:Destroy() end)
	end

	return win
end

return M
