--!optimize 2
-- Responsive touch layout and compact startup. Desktop layout remains unchanged.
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
