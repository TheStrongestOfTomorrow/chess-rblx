--!optimize 2
-- src/ui/board.lua
-- Interactive 8x8 Roblox chess board view rendering real piece PNG images
-- (via src/ui/assets.lua getcustomasset cache or theme rbxassetid:// overrides)
-- inside ImageLabel elements, with a clean styled circular badge fallback
-- ("K", "Q", "R", "B", "N", "P") for standard Studio LocalScripts.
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
	local assetLoader = opts.assets or Assets.createLoader({
		baseUrl = opts.assetBaseUrl,
		cacheDir = opts.assetCacheDir,
		disabled = opts.disableCustomAssets,
	})

	local container = Instance.new("Frame")
	container.Name = "BoardContainer"
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = parent

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.DominantAxis = Enum.DominantAxis.Height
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

	local squares = {}
	local selectedSq = nil
	local legalByFrom = {}
	local currentPos = nil
	local lastMove = nil
	local flipped = opts.flipped == true
	local interactive = true
	local humanSide = opts.humanSide or Engine.WHITE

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

	function view.redraw()
		if not currentPos then return end
		local b = currentPos.board
		local targets = selectedSq and legalByFrom[selectedSq] or nil
		local targetMap = {}
		if targets then
			for i = 1, #targets do
				local m = targets[i]
				local list = targetMap[m.to]
				if not list then
					list = {}
					targetMap[m.to] = list
				end
				list[#list + 1] = m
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
			if selectedSq == s then
				bg = theme.selectSq
			end
			if inCheck and s == kingSq then
				bg = theme.checkSq
			end
			cell.btn.BackgroundColor3 = Win.color3(bg)

			local p = b[s]
			renderPiece(cell.piece, p, theme, assetLoader)

			local tm = targetMap[s]
			if tm then
				local isCapture = (p ~= 0) or (tm[1] and tm[1].flag == "e")
				cell.dot.Visible = not isCapture
				cell.ring.Visible = isCapture
				cell.dot.BackgroundColor3 = Win.color3(theme.legalDot)
				cell.ringStroke.Color = Win.color3(theme.captureRing)
			else
				cell.dot.Visible = false
				cell.ring.Visible = false
			end

			-- Coordinate labels on outer bottom rank / left file of current view.
			cell.rankLbl.Visible = (col == 0)
			cell.rankLbl.Text = tostring(r + 1)
			cell.rankLbl.TextColor3 = Win.color3(isLight and theme.darkSq or theme.lightSq)
			cell.fileLbl.Visible = (row == 7)
			cell.fileLbl.Text = FILES[f + 1]
			cell.fileLbl.TextColor3 = Win.color3(isLight and theme.darkSq or theme.lightSq)
		end
	end

	local function handleSquareClick(s)
		if not interactive or not currentPos or promoOverlay.Visible then return end
		if humanSide ~= 0 and currentPos.side ~= humanSide then return end

		if selectedSq ~= nil then
			local list = legalByFrom[selectedSq]
			if list then
				local matches = {}
				for i = 1, #list do
					if list[i].to == s then
						matches[#matches + 1] = list[i]
					end
				end
				if #matches == 1 then
					selectedSq = nil
					view.redraw()
					if onUserMove then onUserMove(matches[1]) end
					return
				elseif #matches > 1 then
					-- Promotion choice
					pendingPromos = matches
					refreshPromoPieces()
					promoOverlay.Visible = true
					return
				end
			end
		end

		local p = currentPos.board[s]
		if p ~= 0 and Engine.colorOf(p) == currentPos.side and legalByFrom[s] then
			selectedSq = (selectedSq == s) and nil or s
		else
			selectedSq = nil
		end
		view.redraw()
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

		squares[s] = {
			btn = btn,
			piece = pieceWidget,
			dot = dot,
			ring = ring,
			ringStroke = rs,
			rankLbl = rankLbl,
			fileLbl = fileLbl,
		}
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

	function view.setInteractive(flag, side)
		interactive = (flag == true)
		if side ~= nil then humanSide = side end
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
