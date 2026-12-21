--!optimize 2
-- Responsive touch layout for the workbench. Desktop layout remains unchanged.
local M = {}

function M.install(win, layout, applyFullscreenLayout, context, app)
	local ok, input = pcall(function() return game and game:GetService("UserInputService") end)
	if not ok or not input or not input.TouchEnabled then
		win.onFullscreenChanged(applyFullscreenLayout)
		return
	end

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
		local portrait = win.isFullscreen() and size and size.X > 0 and size.Y > size.X
		if layout.layoutTraining then layout.layoutTraining(portrait) end
		if portrait then
			viewport.Visible = true
			viewport.Position = UDim2.new(0, 12, 0.48, 0)
			viewport.Size = UDim2.new(1, -24, 0.52, -12)
			if layout.rightPane.Parent ~= viewport then layout.rightPane.Parent = viewport end
			layout.rightPane.Position = UDim2.fromOffset(0, 0)
			layout.rightPane.Size = UDim2.new(1, -6, 0, 620)
			layout.leftPane.Position = UDim2.fromOffset(12, 54)
			layout.leftPane.Size = UDim2.new(1, -24, 0.48, -60)
		else
			if layout.rightPane.Parent ~= win.body then layout.rightPane.Parent = win.body end
			viewport.Visible = false
			applyFullscreenLayout(win.isFullscreen())
		end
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
		if context.autoFullscreenTouch ~= false
			and (size.X < (context.width or 900) or size.Y < (context.height or 600)) then
			win.setFullscreen(true)
		end
	end
	win.track(win.screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(initialFit))
	initialFit()
	responsive()
end

return M
