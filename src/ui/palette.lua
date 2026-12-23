--!optimize 2
-- src/ui/palette.lua
-- ProjectUAI-style Ctrl+K Command Palette ("Find a command") with fuzzy filter,
-- keyboard navigation, dynamic submenus, and inline text-prompt mode.
local Win = require("ui-lib.window")

local M = {}

local function getUIS()
	if type(game) ~= "userdata" and type(game) ~= "table" then return nil end
	local ok, svc = pcall(function() return game:GetService("UserInputService") end)
	return ok and svc or nil
end

local function fuzzyScore(query, text)
	if query == "" then return 1 end
	local q = string.lower(query)
	local t = string.lower(text)
	local exact = t:find(q, 1, true)
	if exact then
		return 1000 - exact
	end
	local qi, score = 1, 0
	local qLen = #q
	for ti = 1, #t do
		if string.byte(t, ti) == string.byte(q, qi) then
			score = score + 10
			qi = qi + 1
			if qi > qLen then return score end
		end
	end
	return nil
end

function M.create(window, opts)
	opts = opts or {}
	local theme = opts.theme
	local getCommands = opts.getCommands or function() return {} end
	local UIS = getUIS()

	local backdrop = Instance.new("TextButton")
	backdrop.Name = "CommandPaletteBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	backdrop.BackgroundTransparency = 0.45
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.Visible = false
	backdrop.ZIndex = 40
	backdrop.Parent = window.root

	local modal = Instance.new("Frame")
	modal.Name = "PaletteModal"
	modal.Size = UDim2.new(0.92, 0, 0.90, 0)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.BackgroundColor3 = Win.color3(theme.panelBg)
	modal.BorderSizePixel = 0
	modal.ZIndex = 41
	modal.Parent = backdrop
	local modalLimit = Instance.new("UISizeConstraint")
	modalLimit.MaxSize = Vector2.new(700, 340)
	modalLimit.Parent = modal

	local modalCorner = Instance.new("UICorner")
	modalCorner.CornerRadius = UDim.new(0, 10)
	modalCorner.Parent = modal
	local modalStroke = Instance.new("UIStroke")
	modalStroke.Color = Win.color3(theme.accent)
	modalStroke.Thickness = 1.5
	modalStroke.Parent = modal

	local searchBox = Instance.new("TextBox")
	searchBox.Name = "QueryInput"
	searchBox.Size = UDim2.new(1, -64, 0, 36)
	searchBox.Position = UDim2.fromOffset(12, 12)
	searchBox.BackgroundColor3 = Win.color3(theme.surfaceBg)
	searchBox.BorderSizePixel = 0
	searchBox.Font = Enum.Font.GothamMedium
	searchBox.TextSize = 13
	searchBox.TextColor3 = Win.color3(theme.text)
	searchBox.PlaceholderColor3 = Win.color3(theme.mutedText)
	searchBox.PlaceholderText = "Find a command (AI Level, Analyze, Flip, Relay, Files, Theme)..."
	searchBox.Text = ""
	searchBox.ClearTextOnFocus = false
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.ZIndex = 42
	searchBox.Parent = modal

	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 6)
	boxCorner.Parent = searchBox
	local boxPad = Instance.new("UIPadding")
	boxPad.PaddingLeft = UDim.new(0, 10)
	boxPad.PaddingRight = UDim.new(0, 10)
	boxPad.Parent = searchBox

	local closeButton = Instance.new("TextButton")
	closeButton.Name = "PaletteClose"
	closeButton.Size = UDim2.fromOffset(36, 36)
	closeButton.Position = UDim2.new(1, -48, 0, 12)
	closeButton.BackgroundColor3 = Win.color3(theme.surfaceBg)
	closeButton.BorderSizePixel = 0
	closeButton.Font = Enum.Font.GothamBold
	closeButton.TextSize = 16
	closeButton.TextColor3 = Win.color3(theme.text)
	closeButton.Text = "X"
	closeButton.ZIndex = 42
	closeButton.Parent = modal
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 6)
	closeCorner.Parent = closeButton

	local hintLabel = Instance.new("TextLabel")
	hintLabel.Size = UDim2.new(1, -24, 0, 18)
	hintLabel.Position = UDim2.fromOffset(14, 52)
	hintLabel.BackgroundTransparency = 1
	hintLabel.Font = Enum.Font.Gotham
	hintLabel.TextSize = 11
	hintLabel.TextColor3 = Win.color3(theme.mutedText)
	hintLabel.TextXAlignment = Enum.TextXAlignment.Left
	hintLabel.Text = "Up/Down · Enter to run · Scroll for all commands · Esc to close"
	hintLabel.ZIndex = 42
	hintLabel.Parent = modal

	local listScroll = Instance.new("ScrollingFrame")
	listScroll.Name = "CommandList"
	listScroll.Size = UDim2.new(1, -24, 1, -84)
	listScroll.Position = UDim2.fromOffset(12, 74)
	listScroll.BackgroundTransparency = 1
	listScroll.BorderSizePixel = 0
	listScroll.ScrollBarThickness = 5
	listScroll.CanvasSize = UDim2.fromOffset(0, 0)
	listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listScroll.ZIndex = 42
	listScroll.Parent = modal

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 4)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = listScroll

	local palette = { isOpen = false }
	local filtered = {}
	local selectedIdx = 1
	local rows = {}
	local promptHandler = nil
	local submenuGetter = nil
	local renderList

	local function clearRows()
		for i = 1, #rows do
			rows[i]:Destroy()
		end
		rows = {}
	end

	local function close()
		palette.isOpen = false
		promptHandler = nil
		submenuGetter = nil
		backdrop.Visible = false
		searchBox.PlaceholderText = "Find a command (AI Level, Analyze, Flip, Relay, Files, Theme)..."
		searchBox.Text = ""
		pcall(function() searchBox:ReleaseFocus() end)
	end

	local function executeCommand(cmd)
		if not cmd then return end
		if type(cmd.submenu) == "function" then
			submenuGetter = cmd.submenu
			promptHandler = nil
			selectedIdx = 1
			searchBox.Text = ""
			searchBox.PlaceholderText = cmd.placeholder or ("Filter " .. (cmd.label or "items") .. "...")
			hintLabel.Text = (cmd.label or "Submenu") .. " — Enter to select · Esc to go back"
			renderList()
			pcall(function() searchBox:CaptureFocus() end)
			return
		end
		if type(cmd.prompt) == "table" then
			promptHandler = cmd.prompt
			clearRows()
			searchBox.Text = cmd.prompt.initial or ""
			searchBox.PlaceholderText = cmd.prompt.placeholder or "Enter value and press Enter..."
			hintLabel.Text = (cmd.prompt.title or cmd.label) .. " — Press Enter to confirm, Esc to cancel"
			pcall(function() searchBox:CaptureFocus() end)
			return
		end
		close()
		if type(cmd.run) == "function" then
			cmd.run()
		end
	end

	renderList = function()
		clearRows()
		if promptHandler then return end
		local q = searchBox.Text or ""
		local all = submenuGetter and submenuGetter() or getCommands()
		local scored = {}
		for i = 1, #all do
			local c = all[i]
			local haystack = (c.category or "") .. " " .. (c.label or "") .. " " .. (c.keywords or "")
			local sc = fuzzyScore(q, haystack)
			if sc then
				scored[#scored + 1] = { cmd = c, score = sc, order = i }
			end
		end
		table.sort(scored, function(a, b)
			if a.score ~= b.score then return a.score > b.score end
			return a.order < b.order
		end)
		filtered = {}
		local maxItems = (q == "") and #scored or math.min(40, #scored)
		for i = 1, maxItems do
			filtered[i] = scored[i].cmd
		end
		if selectedIdx > #filtered then selectedIdx = math.max(1, #filtered) end

		for i = 1, #filtered do
			local cmd = filtered[i]
			local row = Instance.new("TextButton")
			row.Size = UDim2.new(1, -6, 0, 32)
			row.BackgroundColor3 = Win.color3(i == selectedIdx and theme.accent or theme.surfaceBg)
			row.BackgroundTransparency = (i == selectedIdx) and 0.2 or 0.1
			row.BorderSizePixel = 0
			row.Text = ""
			row.LayoutOrder = i
			row.ZIndex = 43
			row.Parent = listScroll

			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0, 6)
			rc.Parent = row

			local cat = Instance.new("TextLabel")
			cat.Size = UDim2.fromOffset(92, 32)
			cat.Position = UDim2.fromOffset(10, 0)
			cat.BackgroundTransparency = 1
			cat.Font = Enum.Font.GothamBold
			cat.TextSize = 10
			cat.TextColor3 = Win.color3(theme.mutedText)
			cat.TextXAlignment = Enum.TextXAlignment.Left
			cat.Text = string.upper(cmd.category or "CMD")
			cat.ZIndex = 44
			cat.Parent = row

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -112, 1, 0)
			lbl.Position = UDim2.fromOffset(104, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamMedium
			lbl.TextSize = 12
			lbl.TextColor3 = Win.color3(theme.text)
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Text = cmd.label
			lbl.ZIndex = 44
			lbl.Parent = row

			row.MouseButton1Click:Connect(function()
				executeCommand(cmd)
			end)
			rows[#rows + 1] = row
		end
	end

	function palette.open()
		palette.isOpen = true
		promptHandler = nil
		submenuGetter = nil
		selectedIdx = 1
		backdrop.Visible = true
		searchBox.Text = ""
		searchBox.PlaceholderText = "Find a command (AI Level, Analyze, Flip, Relay, Files, Theme)..."
		hintLabel.Text = "Up/Down · Enter to run · Scroll for all commands · Esc to close"
		renderList()
		pcall(function() searchBox:CaptureFocus() end)
	end

	function palette.openSubmenu(title, getter, placeholder)
		palette.isOpen = true
		promptHandler = nil
		submenuGetter = getter
		selectedIdx = 1
		backdrop.Visible = true
		searchBox.Text = ""
		searchBox.PlaceholderText = placeholder or ("Filter " .. (title or "options") .. "...")
		hintLabel.Text = (title or "Submenu") .. " — Enter to select · Esc to close"
		renderList()
		pcall(function() searchBox:CaptureFocus() end)
	end

	function palette.toggle()
		if palette.isOpen then close() else palette.open() end
	end

	function palette.close()
		close()
	end

	function palette.getFiltered()
		return filtered
	end

	function palette.applyTheme(newTheme)
		theme = newTheme
		modal.BackgroundColor3 = Win.color3(theme.panelBg)
		modalStroke.Color = Win.color3(theme.accent)
		searchBox.BackgroundColor3 = Win.color3(theme.surfaceBg)
		searchBox.TextColor3 = Win.color3(theme.text)
		searchBox.PlaceholderColor3 = Win.color3(theme.mutedText)
		closeButton.BackgroundColor3 = Win.color3(theme.surfaceBg)
		closeButton.TextColor3 = Win.color3(theme.text)
		hintLabel.TextColor3 = Win.color3(theme.mutedText)
		if palette.isOpen then renderList() end
	end

	window.track(backdrop.MouseButton1Click:Connect(close))
	window.track(closeButton.MouseButton1Click:Connect(close))
	window.track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		if palette.isOpen and not promptHandler then
			selectedIdx = 1
			renderList()
		end
	end))
	window.track(searchBox.FocusLost:Connect(function(enterPressed)
		if not palette.isOpen or not enterPressed then return end
		if promptHandler then
			local value = searchBox.Text
			local fn = promptHandler.submit
			close()
			if type(fn) == "function" then fn(value) end
		elseif filtered[selectedIdx] then
			executeCommand(filtered[selectedIdx])
		end
	end))

	if UIS then
		window.track(UIS.InputBegan:Connect(function(input, gameProcessed)
			if not window.alive or window.isMinimized() or window.screen.Enabled == false then return end
			local ctrl = UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
			if ctrl and input.KeyCode == Enum.KeyCode.K then
				palette.toggle()
				return
			end
			if not palette.isOpen then return end
			if input.KeyCode == Enum.KeyCode.Escape then
				if submenuGetter and not promptHandler then
					palette.open()
				else
					close()
				end
			elseif not promptHandler and input.KeyCode == Enum.KeyCode.Down then
				if #filtered > 0 then
					selectedIdx = (selectedIdx % #filtered) + 1
					renderList()
				end
			elseif not promptHandler and input.KeyCode == Enum.KeyCode.Up then
				if #filtered > 0 then
					selectedIdx = ((selectedIdx - 2) % #filtered) + 1
					renderList()
				end
			elseif not gameProcessed and input.KeyCode == Enum.KeyCode.Return then
				if promptHandler then
					local value = searchBox.Text
					local fn = promptHandler.submit
					close()
					if type(fn) == "function" then fn(value) end
				elseif filtered[selectedIdx] then
					executeCommand(filtered[selectedIdx])
				end
			end
		end))
	end

	return palette
end

return M
