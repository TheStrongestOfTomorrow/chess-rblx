--!optimize 2
-- src/ui/board.lua
-- Interactive 8x8 Roblox chess board view with legal move indicators,
-- last-move/check highlights, board flipping, and pawn promotion picker.
local Engine = require("src.core.engine")
local Win = require("ui-lib.window")

local M = {}

local GLYPHS = {
	[1]  = "♙", [2]  = "♘", [3]  = "♗", [4]  = "♖", [5]  = "♕", [6]  = "♔",
	[-1] = "♟", [-2] = "♞", [-3] = "♝", [-4] = "♜", [-5] = "♛", [-6] = "♚",
}

local FILES = { "a", "b", "c", "d", "e", "f", "g", "h" }

function M.create(parent, opts)
	opts = opts or {}
	local theme = opts.theme
	local onUserMove = opts.onMove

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
	local pendingPromos = nil
	local promoTypes = { Engine.P_QUEEN, Engine.P_ROOK, Engine.P_BISHOP, Engine.P_KNIGHT }
	for idx = 1, 4 do
		local pbtn = Instance.new("TextButton")
		pbtn.Size = UDim2.fromOffset(46, 54)
		pbtn.Position = UDim2.fromOffset(10 + (idx - 1) * 52, 10)
		pbtn.BackgroundColor3 = Win.color3(theme.surfaceBg)
		pbtn.BorderSizePixel = 0
		pbtn.Font = Enum.Font.GothamBold
		pbtn.TextSize = 32
		pbtn.TextColor3 = Win.color3(theme.text)
		pbtn.Text = GLYPHS[promoTypes[idx]]
		pbtn.ZIndex = 32
		pbtn.Parent = promoCard
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = pbtn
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

	local view = {}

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
			if p ~= 0 then
				cell.piece.Text = GLYPHS[p] or "?"
				if p > 0 then
					cell.piece.TextColor3 = Win.color3(theme.whitePiece)
					cell.pieceStroke.Color = Win.color3(theme.blackPiece)
				else
					cell.piece.TextColor3 = Win.color3(theme.blackPiece)
					cell.pieceStroke.Color = Win.color3(theme.whitePiece)
				end
				cell.piece.Visible = true
			else
				cell.piece.Visible = false
			end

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
					local sign = currentPos.side
					for idx = 1, 4 do
						promoButtons[idx].Text = GLYPHS[sign * promoTypes[idx]]
					end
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

		local pieceLbl = Instance.new("TextLabel")
		pieceLbl.Name = "Piece"
		pieceLbl.Size = UDim2.fromScale(1, 1)
		pieceLbl.BackgroundTransparency = 1
		pieceLbl.Font = Enum.Font.GothamBold
		pieceLbl.TextScaled = true
		pieceLbl.ZIndex = 3
		pieceLbl.Parent = btn

		local pieceStroke = Instance.new("UIStroke")
		pieceStroke.Thickness = 1.1
		pieceStroke.Transparency = 0.25
		pieceStroke.Parent = pieceLbl

		local dot = Instance.new("Frame")
		dot.Name = "LegalDot"
		dot.Size = UDim2.fromScale(0.28, 0.28)
		dot.Position = UDim2.fromScale(0.36, 0.36)
		dot.BackgroundTransparency = 0.2
		dot.BorderSizePixel = 0
		dot.Visible = false
		dot.ZIndex = 4
		dot.Parent = btn
		local dc = Instance.new("UICorner")
		dc.CornerRadius = UDim.new(1, 0)
		dc.Parent = dot

		local ring = Instance.new("Frame")
		ring.Name = "CaptureRing"
		ring.Size = UDim2.fromScale(0.86, 0.86)
		ring.Position = UDim2.fromScale(0.07, 0.07)
		ring.BackgroundTransparency = 1
		ring.Visible = false
		ring.ZIndex = 4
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
			piece = pieceLbl,
			pieceStroke = pieceStroke,
			dot = dot,
			ring = ring,
			ringStroke = rs,
			rankLbl = rankLbl,
			fileLbl = fileLbl,
		}
	end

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
		for _, pb in ipairs(promoButtons) do
			pb.BackgroundColor3 = Win.color3(theme.surfaceBg)
			pb.TextColor3 = Win.color3(theme.text)
		end
		view.redraw()
	end

	view.container = container
	return view
end

return M
