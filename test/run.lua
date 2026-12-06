--!optimize 2
-- test/run.lua
-- Headless verification suite: Perft move-gen ground truth, Zobrist make/unmake
-- consistency, FEN/PGN round-trips, search tactics, cooperative 2500-node
-- yielding, mods/vault/relay, SDK bootstrap, and bundled dist/chess.lua check.
--
-- Run with:
--   luajit test/run.lua   (or lua test/run.lua)
package.path = "./?.lua;./?/init.lua;" .. package.path

local Engine = require("src.core.engine")
local Zob = require("src.core.zobrist")
local Mods = require("mods.registry")
local Storage = require("src.storage.storage")
local Relay = require("src.net.relay")
local Boot = require("init")

local passed, failed = 0, 0
local t0 = os.clock()

local function check(name, cond, detail)
	if cond then
		passed = passed + 1
		print(string.format("[PASS] %s", name))
	else
		failed = failed + 1
		io.stderr:write(string.format("[FAIL] %s%s\n", name, detail and (": " .. tostring(detail)) or ""))
	end
end

local function checkEq(name, got, expected)
	check(name, got == expected, string.format("expected %s, got %s", tostring(expected), tostring(got)))
end

print("=== 1. Zobrist & Make/Unmake Consistency ===")
do
	local pos = Engine.initialPosition()
	local startFEN = Engine.toFEN(pos)
	local startKey = { lo = pos.key.lo, hi = pos.key.hi }
	local moves = Engine.legalMoves(pos)
	local allOk = true
	local mismatch = nil
	for _, m in ipairs(moves) do
		local prev = Engine.applyMove(pos, m)
		local recomputed = Zob.compute(pos.board, pos.side, pos.castling, pos.ep)
		if not Zob.equal(pos.key, recomputed) then
			allOk = false
			mismatch = "after make " .. Engine.toUCI(m)
			break
		end
		-- One ply deeper
		local replies = Engine.legalMoves(pos)
		for i = 1, math.min(5, #replies) do
			local r = replies[i]
			local prev2 = Engine.applyMove(pos, r)
			local rec2 = Zob.compute(pos.board, pos.side, pos.castling, pos.ep)
			if not Zob.equal(pos.key, rec2) then
				allOk = false
				mismatch = "after reply " .. Engine.toUCI(r)
			end
			Engine.unmake(pos, r, prev2)
			if not allOk then break end
		end
		Engine.unmake(pos, m, prev)
		if not Zob.equal(pos.key, startKey) or Engine.toFEN(pos) ~= startFEN then
			allOk = false
			mismatch = "after unmake " .. Engine.toUCI(m)
			break
		end
	end
	check("Zobrist incremental hash matches full recompute + clean unmake", allOk, mismatch)
end

print("\n=== 2. Standard Perft Benchmarks ===")
local PERFT_CASES = {
	{
		name = "Startpos",
		fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
		depths = { { 1, 20 }, { 2, 400 }, { 3, 8902 }, { 4, 197281 } },
	},
	{
		name = "Kiwipete (castles, captures, promos, pins)",
		fen = "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1",
		depths = { { 1, 48 }, { 2, 2039 }, { 3, 97862 } },
	},
	{
		name = "Position 3 (en-passant horizontal pin & promos)",
		fen = "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1",
		depths = { { 1, 14 }, { 2, 191 }, { 3, 2812 }, { 4, 43238 } },
	},
	{
		name = "Position 4 (castle & check promotions)",
		fen = "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1",
		depths = { { 1, 6 }, { 2, 264 }, { 3, 9467 } },
	},
	{
		name = "Position 5 (d7 promotion + discovered checks)",
		fen = "rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8",
		depths = { { 1, 44 }, { 2, 1486 }, { 3, 62379 } },
	},
}

for _, tc in ipairs(PERFT_CASES) do
	local pos, err = Engine.fromFEN(tc.fen)
	check(tc.name .. " FEN parse", pos ~= nil, err)
	if pos then
		for _, pair in ipairs(tc.depths) do
			local d, expected = pair[1], pair[2]
			local got = Engine.perft(pos, d)
			checkEq(string.format("%s perft(%d)", tc.name, d), got, expected)
		end
	end
end

print("\n=== 3. FEN & PGN Round-Trips ===")
do
	local fen = "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1"
	local pos = Engine.fromFEN(fen)
	checkEq("FEN round-trip", Engine.toFEN(pos), fen)

	local pgn = '[Event "Test"]\n[White "Player"]\n[Black "Bot"]\n\n1. e4 e5 2. Qh5 Nc6 3. Bc4 Nf6 {attack} (3... g6) 4. Qxf7# 1-0'
	local parsed, perr = Engine.importPGN(pgn)
	check("PGN import with headers/comments/variations", parsed ~= nil, perr)
	if parsed then
		checkEq("PGN move count", #parsed.moves, 7)
		local status, res = Engine.gameStatus(parsed.pos)
		checkEq("Scholar's Mate status", status, "checkmate")
		checkEq("Scholar's Mate result", res, "1-0")
		local exported = Engine.exportPGN({
			moves = parsed.moves,
			headers = parsed.headers,
			result = res,
		})
		local reparsed, rerr = Engine.importPGN(exported)
		check("PGN re-import round-trip", reparsed ~= nil, rerr)
		if reparsed then
			checkEq("PGN round-trip final FEN", Engine.toFEN(reparsed.pos), Engine.toFEN(parsed.pos))
		end
	end
end

print("\n=== 4. Search Tactics & Cooperative 2500-Node Yielding ===")
do
	-- Mate in 1: White Qe1 -> Qe8# (back-rank mate)
	local matePos = Engine.fromFEN("6k1/5ppp/8/8/8/8/5PPP/4Q1K1 w - - 0 1")
	local yieldCount = 0
	local best, score, nodes = Engine.search(matePos, {
		maxDepth = 3,
		timeLimit = 2.0,
		yieldEvery = 2500,
		frameBudget = 0,
		yield = function() yieldCount = yieldCount + 1 end,
	})
	check("Mate-in-1 move found", best ~= nil)
	if best then
		checkEq("Mate-in-1 SAN is Qe8#", Engine.toSAN(matePos, best), "Qe8#")
	end
	check("Mate-in-1 score near MATE", score and score > 900000, score)

	-- Depth-3 search on Kiwipete to exercise 2500-node yield boundaries without timeout
	local kiwi = Engine.fromFEN("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1")
	local y2 = 0
	local b2, _, n2, d2, pv2 = Engine.search(kiwi, {
		maxDepth = 3,
		timeLimit = 10.0,
		yieldEvery = 2500,
		frameBudget = 0,
		yield = function() y2 = y2 + 1 end,
	})
	check("Kiwipete search returned move", b2 ~= nil and (d2 or 0) == 3)
	check("Search extracts PV line", type(pv2) == "table" and #pv2 >= 1)
	check("Cooperative yield invoked every 2500 nodes", n2 >= 2500 and y2 == math.floor(n2 / 2500),
		string.format("nodes=%d yields=%d", n2 or 0, y2))

	-- Draw rules: Insufficient material & Threefold repetition
	checkEq("K vs K is insufficient", Engine.gameStatus(Engine.fromFEN("8/8/8/4k3/8/8/4K3/8 w - - 0 1")), "insufficient")
	checkEq("K+B vs K is insufficient", Engine.gameStatus(Engine.fromFEN("8/8/8/4k3/8/2B5/4K3/8 w - - 0 1")), "insufficient")
	checkEq("K+N vs K is insufficient", Engine.gameStatus(Engine.fromFEN("8/8/8/4k3/8/2N5/4K3/8 w - - 0 1")), "insufficient")
	checkEq("Same-color K+B vs K+B is insufficient", Engine.gameStatus(Engine.fromFEN("8/2b5/8/4k3/8/2B5/4K3/8 w - - 0 1")), "insufficient")
	checkEq("Opposite-color K+B vs K+B is ongoing", Engine.gameStatus(Engine.fromFEN("8/2b5/8/4k3/8/3B4/4K3/8 w - - 0 1")), "ongoing")
	checkEq("K+N+N vs K is ongoing", Engine.gameStatus(Engine.fromFEN("8/8/8/4k3/8/2NN4/4K3/8 w - - 0 1")), "ongoing")

	local repPos = Engine.initialPosition()
	local repCounts = { [Engine.positionKey(repPos)] = 3 }
	checkEq("Threefold repetition detected", Engine.gameStatus(repPos, repCounts), "threefold")

	-- Tapered endgame King centralization & Passed pawn scoring
	local egCenter = Engine.evaluate(Engine.fromFEN("4k3/8/8/8/4K3/8/8/8 w - - 0 1"))
	local egCorner = Engine.evaluate(Engine.fromFEN("4k3/8/8/8/8/8/8/K7 w - - 0 1"))
	check("Tapered endgame favors central King over corner King", egCenter > egCorner)

	local passedPos = Engine.evaluate(Engine.fromFEN("4k3/8/3P4/8/8/8/8/4K3 w - - 0 1"))
	local blockedPos = Engine.evaluate(Engine.fromFEN("4k3/3p4/3P4/8/8/8/8/4K3 w - - 0 1"))
	check("Passed pawn scores higher than blocked pawn", passedPos > blockedPos + 100)

	-- Opening book
	local bm = Engine.bookMove(Engine.initialPosition(), { deterministic = true })
	check("Opening book returns legal move on startpos", bm ~= nil and Engine.toUCI(bm) == "e2e4")
end

print("\n=== 5. Mods, Encrypted Vault, writefile/readfile FS & Relay ===")
do
	local themes = Mods.listThemes()
	local weights = Mods.listWeights()
	check("Built-in themes loaded", #themes >= 4)
	check("Built-in PST weights loaded", #weights >= 4)

	local customPos = Engine.initialPosition()
	local evalBalanced = Engine.evaluate(customPos, Mods.getWeights("balanced"))
	local evalAggressive = Engine.evaluate(customPos, Mods.getWeights("aggressive"))
	check("Custom PST evaluation computes numeric scores", type(evalBalanced) == "number" and type(evalAggressive) == "number")

	local vault = Storage.createVault({ secret = "top-secret-key" })
	vault.setSetting("preset", "expert")
	vault.recordGame({ pgn = "1. e4 e5 *", result = "*", preset = "expert" })
	local loadedOk = vault.load()
	check("Encrypted vault round-trip load", loadedOk)
	checkEq("Vault persisted preset", vault.getSetting("preset"), "expert")
	checkEq("Vault persisted history count", #vault.listGames(), 1)

	vault.setSecret("wrong-key")
	local badOk = vault.load()
	check("Wrong passphrase fails encrypted vault decode", not badOk)

	-- General writefile / readfile FS + Local File Relay ("file://")
	local fsFiles, fsDirs = {}, {}
	local fsEnv = {
		writefile = function(p, d) fsFiles[p] = d end,
		readfile = function(p) return fsFiles[p] end,
		isfile = function(p) return fsFiles[p] ~= nil end,
		makefolder = function(p) fsDirs[p] = true end,
		isfolder = function(p) return fsDirs[p] == true end,
	}
	local fs = Storage.createFS({ env = fsEnv })
	check("Storage.createFS detects writefile/readfile executor backend", fs.backend == "executor_fs")
	local okWr = fs.writeText("chess-rblx/saves/test.pgn", "1. e4 e5 *")
	local rdBody = fs.readText("chess-rblx/saves/test.pgn")
	check("FS writeText + readText round-trip creates nested dirs", okWr and fsDirs["chess-rblx/saves"] == true and rdBody == "1. e4 e5 *")

	local fRelayW = Relay.create({ baseUrl = "file://local-room", playerId = "white", env = fsEnv })
	local fRelayB = Relay.create({ baseUrl = "file://local-room", playerId = "black", env = fsEnv })
	check("File relay enabled via file:// URI", fRelayW.enabled and fRelayW.mode == "file" and fRelayW.roomId == "local-room")
	fRelayW.sendMove({ ply = 1, uci = "e2e4", san = "e4" })
	check("File relay guards against echoing own move", fRelayW.pollMove(0) == nil)
	local oppMove = fRelayB.pollMove(0)
	check("File relay delivers move to opponent via readfile", oppMove ~= nil and oppMove.uci == "e2e4")

	local sentBody
	local relay = Relay.create({
		baseUrl = "https://relay.example.local",
		roomId = "room42",
		playerId = "white",
		transport = function(req)
			if req.method == "POST" then
				sentBody = req.body
				return true, 200, '{"ok":true}'
			end
			return true, 200, '{"ply":2,"playerId":"black","uci":"e7e5","san":"e5"}'
		end,
	})
	local okSend = relay.sendMove({ ply = 1, uci = "e2e4", san = "e4" })
	check("Relay sendMove succeeds with mock transport", okSend and sentBody and sentBody:find("e2e4", 1, true) ~= nil)
	local mv = relay.pollMove(1)
	check("Relay pollMove decodes opponent move", mv ~= nil and mv.uci == "e7e5")

	-- Piece PNG auto-caching loader tests (Studio fallback + executor cache hit/miss)
	local Assets = require("src.ui.assets")
	local studioLoader = Assets.createLoader({ env = {}, disabled = false, sync = true })
	check("Assets loader disabled when getcustomasset unavailable", studioLoader.supported == false and studioLoader.warm() == false and studioLoader.getUri(6) == nil)

	local mockFs = {}
	local mockDirs = {}
	local fetchCount = 0
	local fakePng = "\137PNG\r\n\026\nFAKEPNG"
	local mockEnv = {
		getcustomasset = function(path) return "rbxasset://" .. path end,
		writefile = function(path, data) mockFs[path] = data end,
		isfile = function(path) return mockFs[path] ~= nil end,
		makefolder = function(path) mockDirs[path] = true end,
		isfolder = function(path) return mockDirs[path] == true end,
		httpGet = function() fetchCount = fetchCount + 1; return fakePng end,
	}
	local execLoader = Assets.createLoader({ env = mockEnv, sync = true })
	local warmed = execLoader.warm()
	check("Assets loader warms all 12 PNGs on cache miss", warmed and execLoader.supported and fetchCount == 12)
	check("Assets loader maps piece IDs and codes to getcustomasset URIs",
		execLoader.getUri(6) == "rbxasset://chess-rblx/assets/wK.png"
		and execLoader.getUri(-5) == "rbxasset://chess-rblx/assets/bQ.png"
		and execLoader.getUri("bP") == "rbxasset://chess-rblx/assets/bP.png")
	check("Assets loader created nested cache folder", mockDirs["chess-rblx"] == true and mockDirs["chess-rblx/assets"] == true)

	fetchCount = 0
	mockEnv.getcustomasset = nil
	mockEnv.getsynasset = function(path) return "synasset://" .. path end
	local cachedLoader = Assets.createLoader({ env = mockEnv, sync = true })
	cachedLoader.warm()
	check("Assets loader hits disk cache on 2nd run and supports getsynasset", fetchCount == 0 and cachedLoader.getUri(1) == "synasset://chess-rblx/assets/wP.png")

	local errFs = {}
	local badLoader = Assets.createLoader({
		sync = true,
		env = {
			getcustomasset = function(p) return "rbxasset://" .. p end,
			writefile = function(p, d) errFs[p] = d end,
			isfile = function(p) return errFs[p] ~= nil end,
			makefolder = function() end,
			httpGet = function() return "<html>404 Not Found</html>" end,
		},
	})
	badLoader.warm()
	check("Assets loader refuses to cache non-PNG HTTP responses", errFs["chess-rblx/assets/wK.png"] == nil and badLoader.getUri(6) == nil)
end

print("\n=== 6. Mock Roblox Instance UI & Workbench Smoke Suite ===")
do
	local function makeSignal()
		local fns = {}
		return {
			Connect = function(_, fn)
				local entry = { fn = fn }
				fns[#fns + 1] = entry
				return { Disconnect = function() entry.fn = nil end }
			end,
			Fire = function(_, ...)
				for _, e in ipairs(fns) do
					if e.fn then e.fn(...) end
				end
			end,
		}
	end

	local function makeInst(className)
		local children = {}
		local propChanged = {}
		local inst
		inst = {
			ClassName = className,
			Name = className,
			Visible = true,
			Text = "",
			Image = "",
			Size = {},
			Position = {},
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			ZIndex = 1,
			AbsolutePosition = { X = 0, Y = 0 },
			AbsoluteSize = { X = 400, Y = 400 },
			MouseButton1Click = makeSignal(),
			InputBegan = makeSignal(),
			InputChanged = makeSignal(),
			InputEnded = makeSignal(),
			FocusLost = makeSignal(),
			GetPropertyChangedSignal = function(_, prop)
				if not propChanged[prop] then propChanged[prop] = makeSignal() end
				return propChanged[prop]
			end,
			FindFirstChild = function(_, n)
				for _, c in ipairs(children) do
					if c.Name == n then return c end
				end
				return nil
			end,
			FindFirstChildOfClass = function(_, cls)
				for _, c in ipairs(children) do
					if c.ClassName == cls then return c end
				end
				return nil
			end,
			GetChildren = function() return children end,
			Destroy = function(self) self._destroyed = true end,
		}
		return setmetatable(inst, {
			__newindex = function(t, k, v)
				rawset(t, k, v)
				if k == "Parent" and v ~= nil and v ~= t then
					local kids = v:GetChildren()
					kids[#kids + 1] = t
				end
				if propChanged[k] then propChanged[k]:Fire() end
			end,
		})
	end

	_G.Instance = { new = function(cls) return makeInst(cls) end }
	_G.UDim = { new = function(a, b) return { a, b } end }
	_G.UDim2 = {
		new = function(a, b, c, d) return { a, b, c, d } end,
		fromScale = function(a, b) return { a, 0, b, 0 } end,
		fromOffset = function(a, b) return { 0, a, 0, b } end,
	}
	_G.Vector2 = { new = function(x, y) return { X = x, Y = y } end }
	_G.Color3 = {
		fromRGB = function(r, g, b) return { r, g, b } end,
		new = function(r, g, b) return { r * 255, g * 255, b * 255 } end,
	}
	_G.Enum = {
		Font = { GothamBlack = "GothamBlack", GothamBold = "GothamBold", GothamMedium = "GothamMedium", Gotham = "Gotham", Code = "Code" },
		ScaleType = { Fit = "Fit" },
		ApplyStrokeMode = { Border = "Border" },
		TextXAlignment = { Left = "Left", Right = "Right" },
		TextYAlignment = { Top = "Top" },
		AutomaticSize = { Y = "Y" },
		ZIndexBehavior = { Sibling = "Sibling" },
		SortOrder = { LayoutOrder = "LayoutOrder" },
		DominantAxis = { Height = "Height" },
		UserInputType = { MouseButton1 = "M1", Touch = "Touch", MouseMovement = "MM" },
		KeyCode = { K = "K", Escape = "Esc", Up = "Up", Down = "Down", Return = "Return", LeftControl = "LC", RightControl = "RC" },
	}

	local BoardUI = require("src.ui.board")
	local Themes = require("mods.themes")

	-- Studio circular badge mode + hint arrow + theme.pieceImages override
	local hostA = makeInst("Frame")
	local viewA = BoardUI.create(hostA, { theme = Themes[1] })
	viewA.setPosition(Engine.initialPosition())
	local gridA = hostA:FindFirstChild("BoardContainer"):FindFirstChild("BoardFrame"):FindFirstChild("Grid")
	local e1A = gridA:FindFirstChild("e1")
	check("Studio UI renders circular K badge on e1", e1A:FindFirstChild("PieceBadge").Visible and e1A:FindFirstChild("PieceBadge"):FindFirstChild("PieceLetter").Text == "K")
	check("Studio UI hides PieceImage when no PNG asset", e1A:FindFirstChild("PieceImage").Visible == false)

	viewA.setArrow(Engine.parseSquare("e2"), Engine.parseSquare("e4"))
	check("BoardUI Hint Arrow becomes visible", gridA:FindFirstChild("HintArrowLayer").Visible == true)
	viewA.clearArrow()
	check("BoardUI clearArrow hides HintArrowLayer", gridA:FindFirstChild("HintArrowLayer").Visible == false)

	local overrideTheme = {}
	for k, v in pairs(Themes[1]) do overrideTheme[k] = v end
	overrideTheme.pieceImages = { wK = "rbxassetid://999111" }
	viewA.applyTheme(overrideTheme)
	check("theme.pieceImages override switches e1 to ImageLabel", e1A:FindFirstChild("PieceImage").Visible and e1A:FindFirstChild("PieceImage").Image == "rbxassetid://999111")

	-- Full ScreenGui App mount + executor PNG caching + review stepping
	local guiContainer = makeInst("Folder")
	_G.gethui = function() return guiContainer end
	local uiFs, uiDirs = {}, {}
	local uiHttpHits = 0
	local fakePng = "\137PNG\r\n\026\nMOCKPNG"
	_G.getcustomasset = function(p) return "rbxasset://" .. p end
	_G.writefile = function(p, d) uiFs[p] = d end
	_G.readfile = function(p) return uiFs[p] end
	_G.isfile = function(p) return uiFs[p] ~= nil end
	_G.makefolder = function(p) uiDirs[p] = true end
	_G.isfolder = function(p) return uiDirs[p] == true end
	_G.game = {
		HttpGet = function(_, url)
			uiHttpHits = uiHttpHits + 1
			return fakePng
		end,
		GetService = function() return nil end,
	}

	local App = require("src.ui.app")
	local app = App.mount({ theme = "slate_dark", timeControl = "5+0" })
	check("App.mount mounts ScreenGui workbench", app ~= nil and app.alive == true)
	check("Executor auto-cache downloaded 12 piece PNGs", uiHttpHits == 12)
	check("App PGN import + review step works", app.importPGN("1. e4 e5 2. Nf3 Nc6 *"))
	app.stepReview(-1)
	app.stepReview("end")
	app.unload()
	check("App.unload destroys ScreenGui cleanly", app.alive == false)

	-- Clean up Roblox globals so Section 7 verifies pure headless bootstrap.
	for _, g in ipairs({ "Instance", "UDim", "UDim2", "Vector2", "Color3", "Enum", "gethui", "getcustomasset", "writefile", "readfile", "isfile", "makefolder", "isfolder", "game" }) do
		_G[g] = nil
	end
end

print("\n=== 7. SDK Headless Bootstrap & Bundle Verification ===")
do
	local sdk = Boot.boot({ headless = true, preset = "casual" })
	check("SDK headless boot", sdk ~= nil and sdk.alive == true and sdk.headless == true)
	local m, _, _, d = sdk.Search("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", { maxDepth = 2, timeLimit = 1.0 })
	check("SDK Search returns opening move", m ~= nil and d >= 1)
	sdk.Unload()
	check("SDK Unload clears slot", sdk.alive == false and rawget(_G, "ChessRBLX") == nil)

	local fh = io.open("dist/chess.lua", "rb")
	if fh then
		local bundleCode = fh:read("*a")
		fh:close()
		local loadFn = loadstring or load
		local chunk, lerr = loadFn(bundleCode, "@dist/chess.lua")
		check("dist/chess.lua compiles cleanly", chunk ~= nil, lerr)
		if chunk then
			local bSdk = chunk({ headless = true })
			check("dist/chess.lua executes headlessly", bSdk ~= nil and bSdk.Engine ~= nil and bSdk.alive == true)
			if bSdk then bSdk.Unload() end
		end
	else
		print("[SKIP] dist/chess.lua not yet built; run tools/bundle.lua first")
	end
end

print(string.format("\nSummary: %d passed, %d failed (%.3fs)", passed, failed, os.clock() - t0))
if failed > 0 then
	os.exit(1)
end
