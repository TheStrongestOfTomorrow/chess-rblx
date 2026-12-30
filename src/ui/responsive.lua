--!optimize 2
-- Responsive touch layout and compact startup. Desktop layout remains unchanged.
local M = {}

function M.install(win, layout, applyFullscreenLayout, context, app)
	local ok, input = pcall(function() return game and game:GetService("UserInputService") end)
	if not ok or not input or not input.TouchEnabled then
		win.onFullscreenChanged(applyFullscreenLayout)
		return
	end

	-- Keep text inside its own control; small touch windows have narrower labels.
	local function constrainText(node)
		if node.ClassName == "TextLabel" or node.ClassName == "TextButton" or node.ClassName == "TextBox" then
			node.ClipsDescendants = true
			if not node.TextWrapped and Enum.TextTruncate then node.TextTruncate = Enum.TextTruncate.AtEnd end
		end
	end
	local function constrainTree(node)
		constrainText(node)
		for _, child in ipairs(node:GetChildren()) do constrainTree(child) end
	end
	constrainTree(win.body)
	if win.body.DescendantAdded then win.track(win.body.DescendantAdded:Connect(constrainText)) end
	local function fitButton(button)
		button.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MinTextSize = 8
		limit.MaxTextSize = 11
		limit.Parent = button
	end
	for _, button in ipairs(layout.playBtns or {}) do fitButton(button) end
	for _, entry in pairs(layout.eloPills or {}) do fitButton(entry.btn) end
	for _, entry in pairs(layout.tcPills or {}) do fitButton(entry.btn) end

	local viewport = Instance.new("ScrollingFrame")
	viewport.Name = "MobileSidebarViewport"
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.ScrollBarThickness = 5
	viewport.CanvasSize = UDim2.fromOffset(0, 620)
	viewport.Visible = false
	viewport.Parent = win.body


	local function responsive()
		if not app.alive then return end
		local size = win.root.AbsoluteSize
		if not size or size.X <= 0 or size.Y <= 0 then return end
		local portrait = size.Y > size.X
		local full = win.isFullscreen()
		applyFullscreenLayout(full)
		if layout.layoutTraining then layout.layoutTraining(true) end
		viewport.Visible = true
		if layout.rightPane.Parent ~= viewport then layout.rightPane.Parent = viewport end
		if portrait then
			local top = full and 54 or 46
			viewport.Position = UDim2.new(0, 12, 0.48, 0)
			viewport.Size = UDim2.new(1, -24, 0.52, -12)
			layout.leftPane.Position = UDim2.fromOffset(12, top)
			layout.leftPane.Size = UDim2.new(1, -24, 0.48, -(top + 6))
		else
			-- Landscape phones can be short: scroll the sidebar rather than clipping controls.
			viewport.Position = layout.rightPane.Position
			viewport.Size = layout.rightPane.Size
		end
		layout.rightPane.Position = UDim2.fromOffset(0, 0)
		layout.rightPane.Size = UDim2.new(1, -6, 0, 620)
	end

	win.onFullscreenChanged(function(isFull)
		applyFullscreenLayout(isFull)
		responsive()
	end)
	win.track(win.root:GetPropertyChangedSignal("AbsoluteSize"):Connect(responsive))

	-- AbsoluteSize can initially be zero while the ScreenGui is being parented.
	local checkedInitialSize = false
	local function initialFit()
		if checkedInitialSize or not app.alive then return end
		local size = win.screen.AbsoluteSize
		if not size or size.X <= 0 or size.Y <= 0 then return end
		checkedInitialSize = true
		if size.X < (context.width or 900) or size.Y < (context.height or 600) then
			if context.autoFullscreenTouch == true then
				win.setFullscreen(true)
			elseif context.autoFitTouch ~= false then
				-- A centered floating window keeps the game visible around it.
				win.root.Size = UDim2.fromScale(0.88, 0.76)
				win.root.Position = UDim2.fromScale(0.06, 0.12)
			end
		end
	end
	win.track(win.screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(initialFit))
	initialFit()
	responsive()
end

return M
