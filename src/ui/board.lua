--!optimize 2
-- src/ui/board.lua
-- Interactive 8x8 Roblox chess board view:
--   - Renders real piece PNGs (theme.pieceImages rbxassetid:// overrides ->
--     src/ui/assets.lua getcustomasset cache) inside ImageLabels, with clean
--     circular badge fallback ("K", "Q", "R", "B", "N", "P") for Studio.
--   - Supports both click-to-move and pointer drag-and-drop.
--   - Includes a Hint / Best-Move arrow overlay and 4-piece promotion picker.
local Engine = require("src.core.engine")
local Win = require("ui-lib.window")
local Assets = require("src.ui.assets")

local M = {}

local PIECE_LABELS = {
	[Engine.P_PAWN] = "P",
	[Engine.P_KNIGHT] = "N",
	[Engine.P_BISHOP] = "B",
	[Engine.P_ROOK] = "R",
	[Engine.P_QUEEN] = "Q",
	[Engine.P_KING] = "K",
}

local PIECE_IMAGE_KEYS = Assets.PIECE_IMAGE_KEYS
local FILES = { "a", "b", "c", "d", "e", "f", "g", "h" }

local function getUIS()
	if type(game) ~= "userdata" and type(game) ~= "table" then return nil end
	local ok, svc = pcall(function() return game:GetService("UserInputService") end)
	return ok and svc or nil
end

local function createPieceWidget(parent, zBase)
	local badge = Instance.new("Frame")
	badge.Name = "PieceBadge"
	badge.Size = UDim2.fromScale(0.78, 0.78)
	badge.Position = UDim2.fromScale(0.11, 0.11)
	badge.BorderSizePixel = 0
	badge.Visible = false
	badge.ZIndex = zBase
	badge.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = badge

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = badge

	local label = Instance.new("TextLabel")
	label.Name = "PieceLetter"
	label.Size = UDim2.fromScale(0.76, 0.76)
	label.Position = UDim2.fromScale(0.12, 0.12)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = ""
	label.ZIndex = zBase + 1
	label.Parent = badge

	local image = Instance.new("ImageLabel")
	image.Name = "PieceImage"
	image.Size = UDim2.fromScale(0.86, 0.86)
	image.Position = UDim2.fromScale(0.07, 0.07)
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Fit
	image.Image = ""
	image.Visible = false
	image.ZIndex = zBase
	image.Parent = parent

	return {
		badge = badge,
		stroke = stroke,
		label = label,
		image = image,
	}
end

local function resolvePieceImage(theme, assetLoader, piece)
	-- 1. Theme-level rbxassetid:// overrides take highest priority.
	local imgs = theme and theme.pieceImages
	if type(imgs) == "table" then
		local override = imgs[piece] or imgs[PIECE_IMAGE_KEYS[piece]]
		if type(override) == "string" and override ~= "" then
			return override
		end
	end
	-- 2. Auto-cached getcustomasset PNG URI from chess-rblx/assets/.
	if assetLoader then
		local uri = assetLoader.getUri(piece)
		if type(uri) == "string" and uri ~= "" then
			return uri
		end
	end
	return nil
end

local function renderPiece(widget, piece, theme, assetLoader)
	if not piece or piece == 0 then
		widget.badge.Visible = false
		widget.image.Visible = false
		return
	end

	local asset = resolvePieceImage(theme, assetLoader, piece)
	if asset then
		widget.badge.Visible = false
		widget.image.Image = asset
		widget.image.Visible = true
		return
	end

	-- 3. Clean circular badge fallback when no image URI is available.
	widget.image.Visible = false
	local pt = Engine.typeOf(piece)
	local isWhite = piece > 0
	local scale = (pt == Engine.P_PAWN) and 0.68 or 0.78
	local offset = (1 - scale) * 0.5

	widget.badge.Size = UDim2.fromScale(scale, scale)
	widget.badge.Position = UDim2.fromScale(offset, offset)
	widget.label.Text = PIECE_LABELS[pt] or "?"

	if isWhite then
		local fill = theme.whitePieceFill or theme.whitePiece or { 250, 250, 252 }
		local textCol = theme.whitePieceText or theme.blackPiece or { 24, 28, 36 }
		local strokeCol = theme.whitePieceStroke or theme.blackPiece or { 52, 60, 74 }
		widget.badge.BackgroundColor3 = Win.color3(fill)
		widget.label.TextColor3 = Win.color3(textCol)
		widget.stroke.Color = Win.color3(strokeCol)
	else
		local fill = theme.blackPieceFill or theme.blackPiece or { 28, 32, 40 }
		local textCol = theme.blackPieceText or theme.whitePiece or { 244, 247, 252 }
		local strokeCol = theme.blackPieceStroke or theme.whitePiece or { 214, 222, 235 }
		widget.badge.BackgroundColor3 = Win.color3(fill)
		widget.label.TextColor3 = Win.color3(textCol)
		widget.stroke.Color = Win.color3(strokeCol)
	end
	widget.badge.Visible = true
end

function M.create(parent, opts)
	opts = opts or {}
	local theme = opts.theme
	local onUserMove = opts.onMove
	local trackFn = opts.track
	local UIS = getUIS()
	local assetLoader = opts.assets or Assets.createLoader({
		baseUrl = opts.assetBaseUrl,
		cacheDir = opts.assetCacheDir,
		disabled = opts.disableCustomAssets,
	})

	local container = Instance.new("Frame")
	container.Name = "BoardContainer"
	container.Size = UDim2.fromScale(1, 1)
	if Vector2 and Vector2.new then
		container.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	container.Position = UDim2.fromScale(0.5, 0.5)
	container.BackgroundTransparency = 1
	container.Parent = parent

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.DominantAxis = Enum.DominantAxis.Height
	if Enum and Enum.AspectType and Enum.AspectType.FitWithinMaxSize then
		aspect.AspectType = Enum.AspectType.FitWithinMaxSize
	end
	aspect.Parent = container

	local boardFrame = Instance.new("Frame")
	boardFrame.Name = "BoardFrame"
	boardFrame.Size = UDim2.fromScale(1, 1)
	boardFrame.BackgroundColor3 = Win.color3(theme.border)
	boardFrame.BorderSizePixel = 0
	boardFrame.Parent = container

	local boardCorner = Instance.new("UICorner")
	boardCorner.CornerRadius = UDim.new(0, 6)
	boardCorner.Parent = boardFrame

	local boardPad = Instance.new("UIPadding")
	boardPad.PaddingLeft = UDim.new(0, 2)
	boardPad.PaddingRight = UDim.new(0, 2)
	boardPad.PaddingTop = UDim.new(0, 2)
	boardPad.PaddingBottom = UDim.new(0, 2)
	boardPad.Parent = boardFrame

	local gridFrame = Instance.new("Frame")
	gridFrame.Name = "Grid"
	gridFrame.Size = UDim2.fromScale(1, 1)
	gridFrame.BackgroundTransparency = 1
	gridFrame.Parent = boardFrame

	-- Best-move / Hint arrow overlay (pure Frames, scales proportionally with Grid)
	local arrowLayer = Instance.new("Frame")
	arrowLayer.Name = "HintArrowLayer"
	arrowLayer.Size = UDim2.fromScale(1, 1)
	arrowLayer.BackgroundTransparency = 1
	arrowLayer.Visible = false
	arrowLayer.ZIndex = 12
	arrowLayer.Parent = gridFrame

	local arrowShaft = Instance.new("Frame")
	arrowShaft.Name = "ArrowShaft"
	arrowShaft.BorderSizePixel = 0
	arrowShaft.BackgroundTransparency = 0.22
	arrowShaft.ZIndex = 12
	arrowShaft.Parent = arrowLayer
	if Vector2 and Vector2.new then
		arrowShaft.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	local shaftCorner = Instance.new("UICorner")
	shaftCorner.CornerRadius = UDim.new(1, 0)
	shaftCorner.Parent = arrowShaft

	local arrowHead = Instance.new("Frame")
	arrowHead.Name = "ArrowHead"
	arrowHead.Size = UDim2.fromScale(0.052, 0.052)
	arrowHead.BorderSizePixel = 0
	arrowHead.BackgroundTransparency = 0.14
	arrowHead.ZIndex = 13
	arrowHead.Parent = arrowLayer
	if Vector2 and Vector2.new then
		arrowHead.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	local headCorner = Instance.new("UICorner")
	headCorner.CornerRadius = UDim.new(0, 3)
	headCorner.Parent = arrowHead

	-- Floating drag piece overlay
	local dragOverlay = Instance.new("Frame")
	dragOverlay.Name = "DragOverlay"
	dragOverlay.Size = UDim2.fromScale(1 / 8, 1 / 8)
	dragOverlay.BackgroundTransparency = 1
	dragOverlay.Visible = false
	dragOverlay.ZIndex = 25
	dragOverlay.Parent = gridFrame
	if Vector2 and Vector2.new then
		dragOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	local dragWidget = createPieceWidget(dragOverlay, 25)

	-- Custom user multi-arrow overlay (right-drag planning arrows, ZIndex 18)
	local userArrowLayer = Instance.new("Frame")
	userArrowLayer.Name = "UserArrowLayer"
	userArrowLayer.Size = UDim2.fromScale(1, 1)
	userArrowLayer.BackgroundTransparency = 1
	userArrowLayer.ZIndex = 18
	userArrowLayer.Parent = gridFrame

	-- Lesson / Blueprint strategic arrows overlay (ZIndex 11, separate from Hint & User arrows)
	local planArrowLayer = Instance.new("Frame")
	planArrowLayer.Name = "PlanArrowLayer"
	planArrowLayer.Size = UDim2.fromScale(1, 1)
	planArrowLayer.BackgroundTransparency = 1
	planArrowLayer.ZIndex = 11
	planArrowLayer.Parent = gridFrame

	-- Move classification badge overlay (top-right corner of destination square in review mode)
	local moveBadgeFrame = Instance.new("Frame")
	moveBadgeFrame.Name = "MoveBadge"
	moveBadgeFrame.Size = UDim2.fromScale(0.052, 0.052)
	moveBadgeFrame.BackgroundColor3 = Color3.fromRGB(27, 172, 166)
	moveBadgeFrame.BorderSizePixel = 0
	moveBadgeFrame.Visible = false
	moveBadgeFrame.ZIndex = 24
	moveBadgeFrame.Parent = gridFrame
	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(1, 0)
	badgeCorner.Parent = moveBadgeFrame
	local badgeStroke = Instance.new("UIStroke")
	badgeStroke.Color = Color3.fromRGB(22, 24, 28)
	badgeStroke.Thickness = 1.5
	badgeStroke.Parent = moveBadgeFrame
	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Text = ""
	badgeLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	badgeLabel.TextScaled = true
	badgeLabel.Font = Enum.Font.GothamBold
	badgeLabel.ZIndex = 24
	badgeLabel.Parent = moveBadgeFrame

	local squares = {}
	local selectedSq = nil
	local premoveFrom = nil
	local queuedPremove = nil
	local hintSquare = nil
	local flashOverlaySq = nil
	local flashOverlayColor = nil
	local hoverSq = nil
	local legalByFrom = {}
	local currentPos = nil
	local lastMove = nil
	local activeArrow = nil
	local activeBadge = nil
	local targetSquares = {}
	local cueSquares = {}
	local planArrows = {}
	local planArrowPool = {}
	local userHighlights = {}
	local userArrows = {}
	local userArrowPool = {}
	local flipped = opts.flipped == true
	local blindfold = opts.blindfold == true
	local interactive = true
	local allowPremove = false
	local humanSide = opts.humanSide or Engine.WHITE
	local onPremoveCb = opts.onPremove
	local onSquareIntercept = nil

	local dragFrom = nil
	local dragTouch = nil
	local dragIsPremove = false
	local rightDragFrom = nil
	local dragStartX, dragStartY = 0, 0
	local dragActive = false
	local suppressNextClick = false

	-- Promotion picker overlay (hidden until a promotion move is clicked).
	local promoOverlay = Instance.new("Frame")
	promoOverlay.Name = "PromotionPicker"
	promoOverlay.Size = UDim2.fromScale(1, 1)
	promoOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	promoOverlay.BackgroundTransparency = 0.45
	promoOverlay.Visible = false
	promoOverlay.ZIndex = 30
	promoOverlay.Parent = boardFrame

	local promoCard = Instance.new("Frame")
	promoCard.Size = UDim2.fromOffset(220, 74)
	promoCard.Position = UDim2.new(0.5, -110, 0.5, -37)
	promoCard.BackgroundColor3 = Win.color3(theme.panelBg)
	promoCard.BorderSizePixel = 0
	promoCard.ZIndex = 31
	promoCard.Parent = promoOverlay

	local promoCorner = Instance.new("UICorner")
	promoCorner.CornerRadius = UDim.new(0, 8)
	promoCorner.Parent = promoCard
	local promoStroke = Instance.new("UIStroke")
	promoStroke.Color = Win.color3(theme.accent)
	promoStroke.Thickness = 1.5
	promoStroke.Parent = promoCard

	local promoButtons = {}
	local promoWidgets = {}
	local pendingPromos = nil
	local promoTypes = { Engine.P_QUEEN, Engine.P_ROOK, Engine.P_BISHOP, Engine.P_KNIGHT }
	for idx = 1, 4 do
		local pbtn = Instance.new("TextButton")
		pbtn.Name = "Promo_" .. PIECE_LABELS[promoTypes[idx]]
		pbtn.Size = UDim2.fromOffset(46, 54)
		pbtn.Position = UDim2.fromOffset(10 + (idx - 1) * 52, 10)
		pbtn.BackgroundColor3 = Win.color3(theme.surfaceBg)
		pbtn.BorderSizePixel = 0
		pbtn.Text = ""
		pbtn.ZIndex = 32
		pbtn.Parent = promoCard
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = pbtn

		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(44, 44)
		holder.Position = UDim2.fromOffset(1, 5)
		holder.BackgroundTransparency = 1
		holder.ZIndex = 33
		holder.Parent = pbtn

		local pWidget = createPieceWidget(holder, 33)
		renderPiece(pWidget, promoTypes[idx], theme, assetLoader)

		pbtn.MouseButton1Click:Connect(function()
			local list = pendingPromos
			promoOverlay.Visible = false
			pendingPromos = nil
			if list then
				for _, m in ipairs(list) do
					if Engine.typeOf(m.promo) == promoTypes[idx] then
						selectedSq = nil
						if onUserMove then onUserMove(m) end
						return
					end
				end
			end
		end)
		promoButtons[idx] = pbtn
		promoWidgets[idx] = pWidget
	end

	local function refreshLegalIndex()
		legalByFrom = {}
		if not currentPos then return end
		local moves = Engine.legalMoves(currentPos)
		for i = 1, #moves do
			local m = moves[i]
			local list = legalByFrom[m.from]
			if not list then
				list = {}
				legalByFrom[m.from] = list
			end
			list[#list + 1] = m
		end
	end

	local view = { assets = assetLoader }

	local function refreshPromoPieces()
		local sign = currentPos and currentPos.side or 1
		for idx = 1, 4 do
			renderPiece(promoWidgets[idx], sign * promoTypes[idx], theme, assetLoader)
		end
	end

	local function sqToGrid(sq)
		local f = sq % 8
		local r = (sq - f) / 8
		local col = flipped and (7 - f) or f
		local row = flipped and r or (7 - r)
		return col, row
	end

	local function gridToSq(col, row)
		if col < 0 or col > 7 or row < 0 or row > 7 then return nil end
		local f = flipped and (7 - col) or col
		local r = flipped and row or (7 - row)
		return r * 8 + f
	end

	local function renderMoveBadge()
		if not activeBadge or activeBadge.sq == nil or not activeBadge.symbol or activeBadge.symbol == "" then
			moveBadgeFrame.Visible = false
			return
		end
		local col, row = sqToGrid(activeBadge.sq)
		moveBadgeFrame.Position = UDim2.fromScale((col + 0.62) / 8, (row + 0.02) / 8)
		moveBadgeFrame.BackgroundColor3 = Win.color3(activeBadge.color or theme.accent)
		badgeLabel.Text = tostring(activeBadge.symbol)
		moveBadgeFrame.Visible = true
	end

	local function canPiecePremoveReach(piece, fromSq, toSq)
		if piece == 0 or fromSq == toSq then return false end
		local side = Engine.colorOf(piece)
		local pt = Engine.typeOf(piece)
		local f1, r1 = fromSq % 8, math.floor(fromSq / 8)
		local f2, r2 = toSq % 8, math.floor(toSq / 8)
		local df, dr = f2 - f1, r2 - r1
		local af, ar = math.abs(df), math.abs(dr)
		if pt == Engine.P_PAWN then
			local dir = (side == Engine.WHITE) and 1 or -1
			local startR = (side == Engine.WHITE) and 1 or 6
			if dr == dir and af <= 1 then return true end
			if r1 == startR and dr == 2 * dir and df == 0 then return true end
			return false
		elseif pt == Engine.P_KNIGHT then
			return (af == 1 and ar == 2) or (af == 2 and ar == 1)
		elseif pt == Engine.P_BISHOP then
			return af == ar and af > 0
		elseif pt == Engine.P_ROOK then
			return (af == 0 or ar == 0) and (af + ar > 0)
		elseif pt == Engine.P_QUEEN then
			return af == ar or af == 0 or ar == 0
		elseif pt == Engine.P_KING then
			if af <= 1 and ar <= 1 then return true end
			return dr == 0 and af == 2 and (r1 == 0 or r1 == 7) and f1 == 4
		end
		return false
	end

	local function getUserArrowWidget(idx)
		local entry = userArrowPool[idx]
		if entry then return entry end
		local shaft = Instance.new("Frame")
		shaft.BorderSizePixel = 0
		shaft.BackgroundTransparency = 0.25
		shaft.ZIndex = 18
		shaft.Parent = userArrowLayer
		if Vector2 and Vector2.new then shaft.AnchorPoint = Vector2.new(0.5, 0.5) end
		local sc = Instance.new("UICorner")
		sc.CornerRadius = UDim.new(1, 0)
		sc.Parent = shaft

		local head = Instance.new("Frame")
		head.Size = UDim2.fromScale(0.04, 0.04)
		head.BorderSizePixel = 0
		head.BackgroundTransparency = 0.25
		head.ZIndex = 18
		head.Parent = userArrowLayer
		if Vector2 and Vector2.new then head.AnchorPoint = Vector2.new(0.5, 0.5) end
		local hc = Instance.new("UICorner")
		hc.CornerRadius = UDim.new(0, 3)
		hc.Parent = head

		entry = { shaft = shaft, head = head }
		userArrowPool[idx] = entry
		return entry
	end

	local function renderUserArrows()
		for i = 1, #userArrows do
			local a = userArrows[i]
			local c1, r1 = sqToGrid(a.from)
			local c2, r2 = sqToGrid(a.to)
			local x1, y1 = (c1 + 0.5) / 8, (r1 + 0.5) / 8
			local x2, y2 = (c2 + 0.5) / 8, (r2 + 0.5) / 8
			local dx, dy = x2 - x1, y2 - y1
			local dist = math.sqrt(dx * dx + dy * dy)
			local w = getUserArrowWidget(i)
			if dist < 0.01 then
				w.shaft.Visible = false
				w.head.Visible = false
			else
				local deg = math.deg(math.atan2(dy, dx))
				local col = Win.color3(a.color or { 78, 186, 114 })
				w.shaft.BackgroundColor3 = col
				w.head.BackgroundColor3 = col
				w.shaft.Size = UDim2.fromScale(math.max(0.02, dist - 0.03), 0.022)
				w.shaft.Position = UDim2.fromScale(x1 + dx * 0.45, y1 + dy * 0.45)
				w.shaft.Rotation = deg
				w.head.Position = UDim2.fromScale(x2 - (dx / dist) * 0.022, y2 - (dy / dist) * 0.022)
				w.head.Rotation = deg + 45
				w.shaft.Visible = true
				w.head.Visible = true
			end
		end
		for i = #userArrows + 1, #userArrowPool do
			userArrowPool[i].shaft.Visible = false
			userArrowPool[i].head.Visible = false
		end
	end

	local function renderPlanArrows()
		for i = 1, #planArrows do
			local a = planArrows[i]
			local c1, r1 = sqToGrid(a.from)
			local c2, r2 = sqToGrid(a.to)
			local x1, y1 = (c1 + 0.5) / 8, (r1 + 0.5) / 8
			local x2, y2 = (c2 + 0.5) / 8, (r2 + 0.5) / 8
			local dx, dy = x2 - x1, y2 - y1
			local dist = math.sqrt(dx * dx + dy * dy)
			local w = planArrowPool[i]
			if not w then
				local shaft = Instance.new("Frame")
				shaft.BorderSizePixel = 0
				shaft.BackgroundTransparency = 0.34
				shaft.ZIndex = 11
				shaft.Parent = planArrowLayer
				if Vector2 and Vector2.new then shaft.AnchorPoint = Vector2.new(0.5, 0.5) end
				local sc = Instance.new("UICorner")
				sc.CornerRadius = UDim.new(1, 0)
				sc.Parent = shaft

				local head = Instance.new("Frame")
				head.Size = UDim2.fromScale(0.038, 0.038)
				head.BorderSizePixel = 0
				head.BackgroundTransparency = 0.28
				head.ZIndex = 11
				head.Parent = planArrowLayer
				if Vector2 and Vector2.new then head.AnchorPoint = Vector2.new(0.5, 0.5) end
				local hc = Instance.new("UICorner")
				hc.CornerRadius = UDim.new(0, 3)
				hc.Parent = head

				w = { shaft = shaft, head = head }
				planArrowPool[i] = w
			end
			if dist < 0.01 then
				w.shaft.Visible = false
				w.head.Visible = false
			else
				local deg = math.deg(math.atan2(dy, dx))
				local col = Win.color3(a.color or { 240, 178, 52 })
				w.shaft.BackgroundColor3 = col
				w.head.BackgroundColor3 = col
				w.shaft.Size = UDim2.fromScale(math.max(0.02, dist - 0.03), 0.018)
				w.shaft.Position = UDim2.fromScale(x1 + dx * 0.45, y1 + dy * 0.45)
				w.shaft.Rotation = deg
				w.head.Position = UDim2.fromScale(x2 - (dx / dist) * 0.02, y2 - (dy / dist) * 0.02)
				w.head.Rotation = deg + 45
				w.shaft.Visible = true
				w.head.Visible = true
			end
		end
		for i = #planArrows + 1, #planArrowPool do
			planArrowPool[i].shaft.Visible = false
			planArrowPool[i].head.Visible = false
		end
	end

	local function renderArrow()
		if not activeArrow then
			arrowLayer.Visible = false
			return
		end
		local c1, r1 = sqToGrid(activeArrow.from)
		local c2, r2 = sqToGrid(activeArrow.to)
		local x1, y1 = (c1 + 0.5) / 8, (r1 + 0.5) / 8
		local x2, y2 = (c2 + 0.5) / 8, (r2 + 0.5) / 8
		local dx, dy = x2 - x1, y2 - y1
		local dist = math.sqrt(dx * dx + dy * dy)
		if dist < 0.01 then
			arrowLayer.Visible = false
			return
		end
		local deg = math.deg(math.atan2(dy, dx))
		local col = Win.color3(activeArrow.color or theme.accent)
		arrowShaft.BackgroundColor3 = col
		arrowHead.BackgroundColor3 = col
		arrowShaft.Size = UDim2.fromScale(math.max(0.02, dist - 0.03), 0.024)
		arrowShaft.Position = UDim2.fromScale(x1 + dx * 0.45, y1 + dy * 0.45)
		arrowShaft.Rotation = deg
		arrowHead.Position = UDim2.fromScale(x2 - (dx / dist) * 0.022, y2 - (dy / dist) * 0.022)
		arrowHead.Rotation = deg + 45
		arrowLayer.Visible = true
	end

	function view.redraw()
		if not currentPos then return end
		local b = currentPos.board
		local targets = selectedSq and legalByFrom[selectedSq] or nil
		local targetMap = {}
		if targets then
			for i = 1, #targets do
				local m = targets[i]
				if m.to ~= m.from then
					local list = targetMap[m.to]
					if not list then
						list = {}
						targetMap[m.to] = list
					end
					list[#list + 1] = m
				end
				if m.flag == "c" and m.rfrom ~= nil then
					local rlist = targetMap[m.rfrom]
					if not rlist then
						rlist = {}
						targetMap[m.rfrom] = rlist
					end
					rlist[#rlist + 1] = m
				end
			end
		end

		local kingSq = Engine.findKing(b, currentPos.side)
		local inCheck = (kingSq ~= -1) and Engine.isSquareAttacked(b, kingSq, -currentPos.side)

		for s = 0, 63 do
			local cell = squares[s]
			local f = s % 8
			local r = (s - f) / 8
			local col, row = sqToGrid(s)
			cell.btn.Position = UDim2.fromScale(col / 8, row / 8)

			local isLight = ((f + r) % 2 == 1)
			local bg = isLight and theme.lightSq or theme.darkSq
			if lastMove and (lastMove.from == s or lastMove.to == s) then
				bg = theme.lastMove
			end
			if queuedPremove and (queuedPremove.from == s or queuedPremove.to == s) then
				bg = theme.premoveSq or { 194, 72, 82 }
			end
			if premoveFrom == s then
				bg = { 218, 120, 126 }
			end
			if hintSquare == s then
				bg = { 70, 175, 235 }
			end
			if selectedSq == s then
				bg = theme.selectSq
			end
			if inCheck and s == kingSq then
				bg = theme.checkSq
			end
			if flashOverlaySq == s and flashOverlayColor then
				bg = flashOverlayColor
			end
			cell.btn.BackgroundColor3 = Win.color3(bg)
			if userHighlights[s] then
				cell.hlOverlay.BackgroundColor3 = Win.color3(userHighlights[s])
				cell.hlOverlay.Visible = true
			elseif cueSquares[s] then
				cell.hlOverlay.BackgroundColor3 = Win.color3(cueSquares[s])
				cell.hlOverlay.Visible = true
			else
				cell.hlOverlay.Visible = false
			end
			if cell.targetStar then
				cell.targetStar.Visible = (targetSquares[s] == true)
			end

			local p = ((dragActive and dragFrom == s) or blindfold) and 0 or b[s]
			renderPiece(cell.piece, p, theme, assetLoader)

			local tm = (not blindfold) and targetMap[s] or nil
			if tm then
				local isCapture = (b[s] ~= 0 and Engine.colorOf(b[s]) ~= currentPos.side) or (tm[1] and tm[1].flag == "e")
				local isHoveredTarget = (hoverSq == s)
				cell.dot.Visible = not isCapture
				cell.ring.Visible = isCapture
				cell.dot.Size = isHoveredTarget and UDim2.fromScale(0.38, 0.38) or UDim2.fromScale(0.28, 0.28)
				cell.dot.Position = isHoveredTarget and UDim2.fromScale(0.31, 0.31) or UDim2.fromScale(0.36, 0.36)
				cell.dot.BackgroundColor3 = Win.color3(isHoveredTarget and theme.accent or theme.legalDot)
				cell.ringStroke.Thickness = isHoveredTarget and 3.6 or 2.6
				cell.ringStroke.Color = Win.color3(theme.captureRing)
				if cell.hoverFrame then
					cell.hoverFrame.Visible = isHoveredTarget
				end
			else
				cell.dot.Visible = false
				cell.ring.Visible = false
				if cell.hoverFrame then
					cell.hoverFrame.Visible = false
				end
			end

			-- Coordinate labels on outer bottom rank / left file of current view (hidden during Coord Drill).
			local showCoords = (onSquareIntercept == nil)
			cell.rankLbl.Visible = showCoords and (col == 0)
			cell.rankLbl.Text = tostring(r + 1)
			cell.rankLbl.TextColor3 = Win.color3(isLight and theme.darkSq or theme.lightSq)
			cell.fileLbl.Visible = showCoords and (row == 7)
			cell.fileLbl.Text = FILES[f + 1]
			cell.fileLbl.TextColor3 = Win.color3(isLight and theme.darkSq or theme.lightSq)
		end

		renderArrow()
		renderPlanArrows()
		renderUserArrows()
		renderMoveBadge()
	end

	local function canMoveNormally()
		if not interactive or not currentPos or promoOverlay.Visible then return false end
		if humanSide ~= 0 and currentPos.side ~= humanSide then return false end
		return true
	end

	local function canPremoveNormally()
		if not allowPremove or not currentPos or promoOverlay.Visible then return false end
		if humanSide == 0 then return false end
		return (not interactive) or (currentPos.side ~= humanSide)
	end

	local function clearUserAnnotationsInternal()
		local had = false
		for _ in pairs(userHighlights) do had = true break end
		if #userArrows > 0 then had = true end
		if had then
			userHighlights = {}
			userArrows = {}
			renderUserArrows()
		end
	end

	local function tryExecuteMove(fromSq, toSq)
		local list = legalByFrom[fromSq]
		if not list then return false end
		local matches = {}
		for i = 1, #list do
			if list[i].to == toSq and list[i].to ~= list[i].from then
				matches[#matches + 1] = list[i]
			end
		end
		if #matches == 0 then
			for i = 1, #list do
				if list[i].flag == "c" and list[i].rfrom == toSq then
					matches[#matches + 1] = list[i]
				end
			end
		end
		if #matches == 1 then
			selectedSq = nil
			activeArrow = nil
			hintSquare = nil
			view.redraw()
			if onUserMove then onUserMove(matches[1]) end
			return true
		elseif #matches > 1 then
			pendingPromos = matches
			refreshPromoPieces()
			promoOverlay.Visible = true
			return true
		end
		return false
	end

	local function tryQueuePremove(fromSq, toSq)
		if not canPremoveNormally() then return false end
		local p = currentPos.board[fromSq]
		if p == 0 or Engine.colorOf(p) ~= humanSide then return false end
		if not canPiecePremoveReach(p, fromSq, toSq) then return false end
		queuedPremove = { from = fromSq, to = toSq, promo = Engine.P_QUEEN }
		premoveFrom = nil
		if onPremoveCb then onPremoveCb(queuedPremove) end
		view.redraw()
		return true
	end

	local function handleSquareClick(s)
		-- Ignore a second finger's click while a piece is actively being dragged.
		if dragActive then return end
		if suppressNextClick then
			suppressNextClick = false
			return
		end
		clearUserAnnotationsInternal()
		if onSquareIntercept then
			onSquareIntercept(s)
			return
		end
		if canMoveNormally() then
			if selectedSq ~= nil and tryExecuteMove(selectedSq, s) then
				return
			end
			local p = currentPos.board[s]
			if p ~= 0 and Engine.colorOf(p) == currentPos.side and legalByFrom[s] then
				selectedSq = (selectedSq == s) and nil or s
			else
				selectedSq = nil
			end
			view.redraw()
			return
		end

		if canPremoveNormally() then
			if premoveFrom ~= nil and tryQueuePremove(premoveFrom, s) then
				return
			end
			local p = currentPos.board[s]
			if p ~= 0 and Engine.colorOf(p) == humanSide then
				premoveFrom = (premoveFrom == s) and nil or s
			else
				premoveFrom = nil
				if queuedPremove then
					queuedPremove = nil
					if onPremoveCb then onPremoveCb(nil) end
				end
			end
			view.redraw()
		end
	end

	local function canControlSquare(s)
		if onSquareIntercept then return false, false end
		if canMoveNormally() then
			local p = currentPos.board[s]
			return p ~= 0 and Engine.colorOf(p) == currentPos.side and legalByFrom[s] ~= nil, false
		elseif canPremoveNormally() then
			local p = currentPos.board[s]
			return p ~= 0 and Engine.colorOf(p) == humanSide, true
		end
		return false, false
	end

	for s = 0, 63 do
		local btn = Instance.new("TextButton")
		btn.Name = Engine.squareName(s)
		btn.Size = UDim2.fromScale(1 / 8, 1 / 8)
		btn.Text = ""
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Parent = gridFrame

		local pieceWidget = createPieceWidget(btn, 3)

		local hlOverlay = Instance.new("Frame")
		hlOverlay.Name = "UserHighlight"
		hlOverlay.Size = UDim2.fromScale(1, 1)
		hlOverlay.BackgroundTransparency = 0.48
		hlOverlay.BorderSizePixel = 0
		hlOverlay.Visible = false
		hlOverlay.ZIndex = 2
		hlOverlay.Parent = btn

		local targetStar = Instance.new("TextLabel")
		targetStar.Name = "TargetStar"
		targetStar.Size = UDim2.fromScale(0.56, 0.56)
		targetStar.Position = UDim2.fromScale(0.22, 0.22)
		targetStar.BackgroundColor3 = Color3.fromRGB(246, 188, 52)
		targetStar.BackgroundTransparency = 0.12
		targetStar.BorderSizePixel = 0
		targetStar.Font = Enum.Font.GothamBlack
		targetStar.TextScaled = true
		targetStar.TextColor3 = Color3.fromRGB(22, 24, 30)
		targetStar.Text = "★"
		targetStar.Visible = false
		targetStar.ZIndex = 4
		targetStar.Parent = btn
		local tsc = Instance.new("UICorner")
		tsc.CornerRadius = UDim.new(1, 0)
		tsc.Parent = targetStar

		local dot = Instance.new("Frame")
		dot.Name = "LegalDot"
		dot.Size = UDim2.fromScale(0.28, 0.28)
		dot.Position = UDim2.fromScale(0.36, 0.36)
		dot.BackgroundTransparency = 0.2
		dot.BorderSizePixel = 0
		dot.Visible = false
		dot.ZIndex = 5
		dot.Parent = btn
		local dc = Instance.new("UICorner")
		dc.CornerRadius = UDim.new(1, 0)
		dc.Parent = dot

		local ring = Instance.new("Frame")
		ring.Name = "CaptureRing"
		ring.Size = UDim2.fromScale(0.88, 0.88)
		ring.Position = UDim2.fromScale(0.06, 0.06)
		ring.BackgroundTransparency = 1
		ring.Visible = false
		ring.ZIndex = 5
		ring.Parent = btn
		local rc = Instance.new("UICorner")
		rc.CornerRadius = UDim.new(1, 0)
		rc.Parent = ring
		local rs = Instance.new("UIStroke")
		rs.Thickness = 2.6
		rs.Parent = ring

		local hoverFrame = Instance.new("Frame")
		hoverFrame.Name = "LegalHoverFrame"
		hoverFrame.Size = UDim2.fromScale(0.94, 0.94)
		hoverFrame.Position = UDim2.fromScale(0.03, 0.03)
		hoverFrame.BackgroundTransparency = 1
		hoverFrame.Visible = false
		hoverFrame.ZIndex = 4
		hoverFrame.Parent = btn
		local hs = Instance.new("UIStroke")
		hs.Thickness = 2.2
		hs.Color = Color3.fromRGB(255, 255, 255)
		hs.Transparency = 0.28
		hs.Parent = hoverFrame

		local rankLbl = Instance.new("TextLabel")
		rankLbl.Size = UDim2.fromScale(0.26, 0.26)
		rankLbl.Position = UDim2.fromScale(0.04, 0.03)
		rankLbl.BackgroundTransparency = 1
		rankLbl.Font = Enum.Font.GothamBold
		rankLbl.TextScaled = true
		rankLbl.TextXAlignment = Enum.TextXAlignment.Left
		rankLbl.ZIndex = 2
		rankLbl.Parent = btn

		local fileLbl = Instance.new("TextLabel")
		fileLbl.Size = UDim2.fromScale(0.26, 0.26)
		fileLbl.Position = UDim2.fromScale(0.71, 0.72)
		fileLbl.BackgroundTransparency = 1
		fileLbl.Font = Enum.Font.GothamBold
		fileLbl.TextScaled = true
		fileLbl.TextXAlignment = Enum.TextXAlignment.Right
		fileLbl.ZIndex = 2
		fileLbl.Parent = btn

		btn.MouseButton1Click:Connect(function()
			handleSquareClick(s)
		end)

		if btn.InputBegan and Enum and Enum.UserInputType then
			btn.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch then
					-- A different finger must not take over an active drag.
					if dragTouch and input ~= dragTouch then return end
					-- Some devices emit no click after a drag. Don't swallow the next tap.
					suppressNextClick = false
					local okDrag, isPre = canControlSquare(s)
					if okDrag and input.Position then
						dragTouch = (input.UserInputType == Enum.UserInputType.Touch) and input or nil
						dragFrom = s
						dragIsPremove = isPre
						dragStartX = input.Position.X
						dragStartY = input.Position.Y
						dragActive = false
					end
				elseif Enum.UserInputType.MouseButton2 and input.UserInputType == Enum.UserInputType.MouseButton2 then
					rightDragFrom = s
				end
			end)
		end
		if btn.MouseEnter then
			btn.MouseEnter:Connect(function()
				if hoverSq ~= s then
					hoverSq = s
					if selectedSq ~= nil or dragActive or premoveFrom ~= nil then
						view.redraw()
					end
				end
			end)
		end
		if btn.MouseLeave then
			btn.MouseLeave:Connect(function()
				if hoverSq == s then
					hoverSq = nil
					if selectedSq ~= nil or dragActive or premoveFrom ~= nil then
						view.redraw()
					end
				end
			end)
		end

		squares[s] = {
			btn = btn,
			piece = pieceWidget,
			hlOverlay = hlOverlay,
			targetStar = targetStar,
			dot = dot,
			ring = ring,
			ringStroke = rs,
			hoverFrame = hoverFrame,
			rankLbl = rankLbl,
			fileLbl = fileLbl,
		}
	end

	if UIS and Enum and Enum.UserInputType then
		local function pointerRel(pos)
			local absPos = gridFrame.AbsolutePosition
			local absSize = gridFrame.AbsoluteSize
			if not absPos or not absSize or absSize.X <= 0 or absSize.Y <= 0 then
				return nil, nil
			end
			return (pos.X - absPos.X) / absSize.X, (pos.Y - absPos.Y) / absSize.Y
		end

		local c1 = UIS.InputChanged:Connect(function(input)
			if dragFrom == nil or not currentPos then return end
			if input.UserInputType ~= Enum.UserInputType.MouseMovement
				and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			if dragTouch and input ~= dragTouch then return end
			local p = input.Position
			if not p then return end
			local dx, dy = p.X - dragStartX, p.Y - dragStartY
			if not dragActive and (dx * dx + dy * dy) > 36 then
				dragActive = true
				selectedSq = dragFrom
				renderPiece(dragWidget, blindfold and 0 or currentPos.board[dragFrom], theme, assetLoader)
				dragOverlay.Visible = true
				view.redraw()
			end
			if dragActive then
				local rx, ry = pointerRel(p)
				if rx and ry then
					dragOverlay.Position = UDim2.fromScale(rx, ry)
					local col = math.floor(rx * 8)
					local row = math.floor(ry * 8)
					local nextHover = gridToSq(col, row)
					if nextHover ~= hoverSq then
						hoverSq = nextHover
						view.redraw()
					end
				end
			end
		end)

		local c2 = UIS.InputEnded:Connect(function(input)
			if Enum.UserInputType.MouseButton2 and input.UserInputType == Enum.UserInputType.MouseButton2 and rightDragFrom ~= nil then
				local fromSq = rightDragFrom
				rightDragFrom = nil
				if queuedPremove or premoveFrom then
					queuedPremove = nil
					premoveFrom = nil
					if onPremoveCb then onPremoveCb(nil) end
				end
				local targetSq = fromSq
				if input.Position then
					local rx, ry = pointerRel(input.Position)
					if rx and ry then
						local col = math.floor(rx * 8)
						local row = math.floor(ry * 8)
						targetSq = gridToSq(col, row) or fromSq
					end
				end
				if targetSq == fromSq then
					view.toggleHighlight(fromSq)
				else
					view.toggleUserArrow(fromSq, targetSq)
				end
				return
			end
			if dragFrom == nil then return end
			if input.UserInputType ~= Enum.UserInputType.MouseButton1
				and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			if dragTouch and input ~= dragTouch then return end
			local fromSq = dragFrom
			local isPre = dragIsPremove
			local wasDragging = dragActive
			dragFrom = nil
			dragTouch = nil
			dragIsPremove = false
			dragActive = false
			dragOverlay.Visible = false
			hoverSq = nil
			if wasDragging and input.Position then
				suppressNextClick = true
				local rx, ry = pointerRel(input.Position)
				if rx and ry then
					local col = math.floor(rx * 8)
					local row = math.floor(ry * 8)
					local targetSq = gridToSq(col, row)
					if targetSq ~= nil and targetSq ~= fromSq then
						if isPre then
							if tryQueuePremove(fromSq, targetSq) then return end
						else
							if tryExecuteMove(fromSq, targetSq) then return end
						end
					end
				end
				if isPre then
					premoveFrom = fromSq
				else
					selectedSq = fromSq
				end
				view.redraw()
			end
		end)

		if type(trackFn) == "function" then
			trackFn(c1)
			trackFn(c2)
		end
	end

	-- Warm local getcustomasset PNG cache (sync if already cached, async download if first run).
	assetLoader.warm(function()
		refreshPromoPieces()
		view.redraw()
	end)

	function view.setPosition(pos, last, isFlipped)
		currentPos = pos
		lastMove = last
		if isFlipped ~= nil then flipped = isFlipped end
		selectedSq = nil
		promoOverlay.Visible = false
		pendingPromos = nil
		dragFrom = nil
		dragTouch = nil
		dragActive = false
		dragOverlay.Visible = false
		refreshLegalIndex()
		view.redraw()
	end

	function view.setFlipped(f)
		flipped = (f == true)
		view.redraw()
	end

	function view.isFlipped()
		return flipped
	end

	function view.setArrow(fromSq, toSq, color)
		if fromSq == nil or toSq == nil then
			activeArrow = nil
		else
			activeArrow = { from = fromSq, to = toSq, color = color }
		end
		renderArrow()
	end

	function view.clearArrow()
		activeArrow = nil
		renderArrow()
	end

	function view.setMoveBadge(sq, symbol, color)
		if sq == nil or not symbol or symbol == "" then
			activeBadge = nil
		else
			activeBadge = { sq = sq, symbol = symbol, color = color }
		end
		renderMoveBadge()
	end

	function view.clearMoveBadge()
		activeBadge = nil
		renderMoveBadge()
	end

	function view.setInteractive(flag, side, premoveFlag)
		interactive = (flag == true)
		if side ~= nil then humanSide = side end
		if premoveFlag ~= nil then
			allowPremove = (premoveFlag == true)
			if not allowPremove then
				premoveFrom = nil
				queuedPremove = nil
			end
		end
	end

	function view.setPremove(pm)
		queuedPremove = pm
		premoveFrom = nil
		view.redraw()
	end

	function view.getPremove()
		return queuedPremove
	end

	function view.clearPremove()
		queuedPremove = nil
		premoveFrom = nil
		view.redraw()
	end

	function view.setBlindfold(flag)
		blindfold = (flag == true)
		view.redraw()
	end

	function view.isBlindfold()
		return blindfold
	end

	function view.setHintHighlight(sq)
		hintSquare = sq
		view.redraw()
	end

	function view.clearHintHighlight()
		hintSquare = nil
		view.redraw()
	end

	function view.setSquareIntercept(fn)
		onSquareIntercept = fn
		view.redraw()
	end

	function view.flashSquare(sq, color)
		flashOverlaySq = sq
		flashOverlayColor = color
		view.redraw()
	end

	function view.clearFlash()
		flashOverlaySq = nil
		flashOverlayColor = nil
		view.redraw()
	end

	function view.clearSelection()
		selectedSq = nil
		premoveFrom = nil
		dragFrom = nil
		dragTouch = nil
		dragActive = false
		dragOverlay.Visible = false
		hoverSq = nil
		view.redraw()
	end

	function view.toggleHighlight(sq, color)
		if sq == nil or sq < 0 or sq > 63 then return end
		if userHighlights[sq] then
			userHighlights[sq] = nil
		else
			userHighlights[sq] = color or { 78, 186, 114 }
		end
		view.redraw()
	end

	function view.toggleUserArrow(fromSq, toSq, color)
		if fromSq == nil or toSq == nil or fromSq == toSq then return end
		for i = 1, #userArrows do
			if userArrows[i].from == fromSq and userArrows[i].to == toSq then
				table.remove(userArrows, i)
				renderUserArrows()
				return
			end
		end
		userArrows[#userArrows + 1] = { from = fromSq, to = toSq, color = color or { 78, 186, 114 } }
		renderUserArrows()
	end

	function view.setTargets(sqList)
		targetSquares = {}
		if type(sqList) == "table" then
			for _, sqVal in ipairs(sqList) do
				local sIdx = (type(sqVal) == "string") and Engine.parseSquare(sqVal) or sqVal
				if sIdx ~= nil and sIdx >= 0 and sIdx <= 63 then
					targetSquares[sIdx] = true
				end
			end
		end
		view.redraw()
	end

	function view.clearTargets()
		targetSquares = {}
		view.redraw()
	end

	function view.setCueSquares(sqList, color)
		cueSquares = {}
		local c = color or { 242, 184, 62 }
		if type(sqList) == "table" then
			for _, sqVal in ipairs(sqList) do
				local sIdx = (type(sqVal) == "string") and Engine.parseSquare(sqVal) or sqVal
				if sIdx ~= nil and sIdx >= 0 and sIdx <= 63 then
					cueSquares[sIdx] = c
				end
			end
		end
		view.redraw()
	end

	function view.clearCueSquares()
		cueSquares = {}
		view.redraw()
	end

	function view.setPlanArrows(list)
		planArrows = {}
		if type(list) == "table" then
			for _, item in ipairs(list) do
				if type(item) == "string" and #item >= 4 then
					local f = Engine.parseSquare(item:sub(1, 2))
					local t = Engine.parseSquare(item:sub(3, 4))
					if f and t then
						planArrows[#planArrows + 1] = { from = f, to = t }
					end
				elseif type(item) == "table" and item.from ~= nil and item.to ~= nil then
					planArrows[#planArrows + 1] = item
				end
			end
		end
		renderPlanArrows()
	end

	function view.clearPlanArrows()
		planArrows = {}
		renderPlanArrows()
	end

	function view.clearAnnotations()
		userHighlights = {}
		userArrows = {}
		hintSquare = nil
		view.redraw()
	end

	function view.getAnnotations()
		return { highlights = userHighlights, arrows = userArrows }
	end

	function view.applyTheme(newTheme)
		theme = newTheme
		boardFrame.BackgroundColor3 = Win.color3(theme.border)
		promoCard.BackgroundColor3 = Win.color3(theme.panelBg)
		promoStroke.Color = Win.color3(theme.accent)
		for idx = 1, 4 do
			promoButtons[idx].BackgroundColor3 = Win.color3(theme.surfaceBg)
		end
		refreshPromoPieces()
		view.redraw()
	end

	view.container = container
	return view
end

return M
