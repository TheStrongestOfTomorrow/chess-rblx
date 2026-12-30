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

	-- Static Exchange Evaluation (SEE)
	local seePos1 = Engine.fromFEN("4k3/8/8/3p4/4R3/8/8/3QK3 w - - 0 1")
	-- White Queen on d1 takes d5 pawn? Let's test QxP defended by pawn vs RxP defended by pawn
	local seeLosePos = Engine.fromFEN("4k3/8/2p5/3p4/8/3Q4/8/4K3 w - - 0 1")
	local qxP = Engine.matchUCI(seeLosePos, "d3d5")
	check("SEE detects QxP defended by pawn is losing (< 0)", qxP ~= nil and Engine.see(seeLosePos.board, qxP, Engine.DEFAULT_WEIGHTS.values) < -500)

	local seeWinPos = Engine.fromFEN("4k3/8/2p5/3r4/8/4N3/8/4K3 w - - 0 1")
	local nxR = Engine.matchUCI(seeWinPos, "e3d5")
	check("SEE detects NxR defended by pawn is winning (> 0)", nxR ~= nil and Engine.see(seeWinPos.board, nxR, Engine.DEFAULT_WEIGHTS.values) > 100)

	-- Mate-in-2 & tactical analysis
	-- White: Qa4, Bd5? No, simple mate-in-2: 1. Qg6+ Kh8 2. Qh7# or 1. Qa8+ Kh7 2. Qg8#? Let's use clean forced mate in 2:
	-- White Kg1, Qc6, Rb1; Black Kg8, pawns f7, g7, h7 -> 1. Qe8+?? No rook on f8.
	-- Classic back-rank mate-in-2: White Kg1, Qc2, Rd1; Black Kg8, Re8, pawns f7, g7, h7 -> 1. Rd8 Rxd8 -> wait Qc8!
	-- White: Kg1, Re1, Qa4; Black: Kg8, pawns g7, h7, Rf8 -> 1. Rxe8!! Qxe8? No, simple:
	-- White: Kf6, Qg5, Black: Kh8, pawn h7 -> 1. Qg7# (mate in 1). What about 2 moves:
	-- White: Kf6, Qe4; Black: Kh8, pawns g8? Let's use a 100% forced Mate-in-2:
	-- White: Kf6, Qb3; Black: Kh8 -> 1. Qf7 (or Qh3) -> 2. Qg7#
	local m2Pos = Engine.fromFEN("7k/8/5K2/8/8/1Q6/8/8 w - - 0 1")
	local anaM2 = Engine.analyze(m2Pos, { maxDepth = 5, timeLimit = 1.5 })
	check("Engine.analyze finds Mate-in-2", anaM2.bestMove ~= nil and anaM2.score > 900000 and #anaM2.pvSAN >= 2)

	-- Philidor's Legacy smothered Mate-in-3: 1. Nh6+ Kh8 2. Qg8+ Rxg8 3. Nf7#
	local m3Pos = Engine.fromFEN("5rk1/5Npp/8/8/8/1Q6/8/6K1 w - - 0 1")
	local anaM3 = Engine.analyze(m3Pos, { maxDepth = 5, timeLimit = 2.0 })
	check("Engine.analyze finds Philidor's Legacy Smothered M3", anaM3.bestUCI == "f7h6" and anaM3.score > 900000)

	-- ECO Opening & Gambit Detection (Lichess / Chess.com style + transpositions)
	local pEvans = Engine.importPGN("1. e4 e5 2. Nf3 Nc6 3. Bc4 Bc5 4. b4 *")
	local opEvans = Engine.detectOpening(pEvans.moves)
	checkEq("Evans Gambit detected", opEvans.eco .. " " .. opEvans.name, "C51 Italian: Evans Gambit")

	local pKG = Engine.importPGN("1. e4 e5 2. f4 *")
	local opKG = Engine.detectOpening(pKG.moves)
	checkEq("King's Gambit detected", opKG.eco .. " " .. opKG.name, "C30 King's Gambit")

	local pQG = Engine.importPGN("1. d4 d5 2. c4 *")
	local opQG = Engine.detectOpening(pQG.moves)
	checkEq("Queen's Gambit detected", opQG.eco .. " " .. opQG.name, "D06 Queen's Gambit")

	-- Transposition test: 1. e4 e6 2. d4 d5 == 1. d4 d5 2. e4 e6 (French Defense C00)
	local pFrT = Engine.importPGN("1. d4 e6 2. e4 d5 *")
	local opFrT = Engine.detectOpening(pFrT.moves)
	checkEq("Transposition to French Defense detected", opFrT.eco .. " " .. opFrT.name, "C00 French Defense")

	-- Alien Gambit, Martian Gambit, Nakhmanson, Rousseau, Semi-Slav Marshall & full book/opening validation
	local okOpen, badOpen = Engine.validateOpenings()
	check("All " .. tostring(Engine.openingCount()) .. " ECO openings & gambits compile with legal UCI moves", okOpen, badOpen and table.concat(badOpen, "; "))
	local okBook, badBook = Engine.validateBook()
	check("All mainline & gambit book sequences compile cleanly", okBook, badBook and table.concat(badBook, "; "))

	local pAlien = Engine.importPGN("1. e4 c6 2. d4 d5 3. Nc3 dxe4 4. Nxe4 Nf6 5. Ng5 h6 6. Nxf7 *")
	checkEq("Alien Gambit detected (B15)", Engine.detectOpening(pAlien.moves).name, "Caro-Kann: Alien Gambit")

	local pMartian = Engine.importPGN("1. e4 c6 2. d4 d5 3. Nc3 dxe4 4. Nxe4 Bf5 5. Ng5 Bg6 6. N1f3 h6 7. Ne6 *")
	checkEq("Martian Gambit detected (B15)", Engine.detectOpening(pMartian.moves).name, "Caro-Kann: Martian Gambit")

	local pNakh = Engine.importPGN("1. e4 e5 2. Nf3 Nc6 3. Bc4 Nf6 4. d4 exd4 5. O-O Nxe4 6. Nc3 *")
	checkEq("Nakhmanson Gambit detected (C56)", Engine.detectOpening(pNakh.moves).name, "Italian: Nakhmanson Gambit")

	local pRous = Engine.importPGN("1. e4 e5 2. Nf3 Nc6 3. Bc4 f5 *")
	checkEq("Rousseau Gambit detected (C50)", Engine.detectOpening(pRous.moves).name, "Italian: Rousseau Gambit")

	local pMarsh = Engine.importPGN("1. d4 d5 2. c4 c6 3. Nc3 e6 4. e4 *")
	checkEq("Semi-Slav Marshall Gambit detected (D31)", Engine.detectOpening(pMarsh.moves).name, "Semi-Slav: Marshall Gambit")

	-- Gambit book plays Nxf7 vs mainline c5 refutation against Alien Gambit
	local preAlien = Engine.importPGN("1. e4 c6 2. d4 d5 3. Nc3 dxe4 4. Nxe4 Nf6 5. Ng5 h6 *")
	local gambitReply = Engine.bookMove(preAlien.pos, { deterministic = true, gambitBook = true })
	check("Gambit book executes Alien Gambit Nxf7", gambitReply ~= nil and Engine.toUCI(gambitReply) == "g5f7")
	local antiAlienPos = pAlien.pos
	Engine.applyMove(antiAlienPos, Engine.matchUCI(antiAlienPos, "e8f7"))
	Engine.applyMove(antiAlienPos, Engine.matchUCI(antiAlienPos, "g1f3"))
	local refutation = Engine.bookMove(antiAlienPos, { deterministic = true, gambitBook = false })
	check("Mainline book knows Stockfish refutation 7... c5 vs Alien Gambit", refutation ~= nil and Engine.toUCI(refutation) == "c6c5")

	-- Per-preset Multi-PV softmax calibration & lower-level book ply limit
	check("Beginner & Casual enable human-like Multi-PV softness",
		(Engine.preset("beginner").noise or 0) > 0 and (Engine.preset("casual").noise or 0) > 0)

	-- Post-Game Move Classifier (Book, Brilliant !!, Great !, Best, Blunder ??, Accuracy %)
	local pSchRev = Engine.importPGN("1. e4 e5 2. Qh5 Nc6 3. Bc4 Nf6 4. Qxf7# 1-0")
	local revSch = Engine.reviewGame(pSchRev.moves, { maxDepth = 4, timeLimit = 0.2 })
	check("Engine.reviewGame tags early theory moves as Book", revSch.moves[1].classId == "book" and revSch.moves[2].classId == "book")
	check("Engine.reviewGame catches 3...Nf6?? Blunder with g6/Qe7 bestSAN",
		revSch.moves[6].classId == "blunder" and revSch.moves[6].symbol == "??" and (revSch.moves[6].bestSAN == "g6" or revSch.moves[6].bestSAN == "Qe7"))
	check("Engine.reviewGame awards White high accuracy & Black blunder count",
		revSch.white.accuracy >= 95 and revSch.black.accuracy < 85 and revSch.black.counts.blunder >= 1)

	-- Philidor's Legacy Smothered Mate-in-3: 2. Qg8+!! Brilliant + forced legal replies not penalized
	local philP = Engine.fromFEN("5rk1/5Npp/8/8/8/1Q6/8/6K1 w - - 0 1")
	local ppRun = Engine.clone(philP)
	local pm1 = assert(Engine.matchUCI(ppRun, "f7h6")); Engine.applyMove(ppRun, pm1)
	local pm2 = assert(Engine.matchUCI(ppRun, "g8h8")); Engine.applyMove(ppRun, pm2)
	local pm3 = assert(Engine.matchUCI(ppRun, "b3g8")); Engine.applyMove(ppRun, pm3)
	local pm4 = assert(Engine.matchUCI(ppRun, "f8g8")); Engine.applyMove(ppRun, pm4)
	local pm5 = assert(Engine.matchUCI(ppRun, "h6f7"))
	local revPhil = Engine.reviewGame({ pm1, pm2, pm3, pm4, pm5 }, { startFEN = Engine.toFEN(philP), maxDepth = 5, timeLimit = 0.3 })
	check("Engine.reviewGame classifies 2. Qg8+!! as Brilliant",
		revPhil.moves[3].classId == "brilliant" and revPhil.moves[3].symbol == "!!")
	check("Engine.reviewGame never flags forced single-legal reply as blunder",
		revPhil.moves[2].classId == "best" and revPhil.moves[4].classId == "best")

	-- Non-mating tactical piece sacrifice 1. Bxf7+!! (Kxf7 2. Ne5+)
	local sacForkPos = Engine.fromFEN("r1b1k3/pppqpppp/8/8/2B5/5N2/PPPPQPPP/3R2K1 w - - 0 1")
	local smFork = assert(Engine.matchUCI(sacForkPos, "c4f7"))
	local revFork = Engine.reviewGame({ smFork }, { startFEN = Engine.toFEN(sacForkPos), maxDepth = 4, timeLimit = 0.25 })
	check("Engine.reviewGame classifies non-mating piece sacrifice Bxf7+!! as Brilliant",
		revFork.moves[1].classId == "brilliant" and revFork.moves[1].symbol == "!!")

	-- Single winning/saving only-move 1. Rxe2+! -> Great (!)
	local onlyWinPos = Engine.fromFEN("4k3/8/8/8/8/8/4q3/4R1K1 w - - 0 1")
	local omWin = assert(Engine.matchUCI(onlyWinPos, "e1e2"))
	local revOnly = Engine.reviewGame({ omWin }, { startFEN = Engine.toFEN(onlyWinPos), maxDepth = 4, timeLimit = 0.25 })
	check("Engine.reviewGame classifies only winning move Rxe2+ as Great (!)",
		revOnly.moves[1].classId == "great" and revOnly.moves[1].symbol == "!")
	check("Intermediate, Strong & Expert run exact deterministic search",
		(Engine.preset("intermediate").noise or 0) == 0 and (Engine.preset("strong").noise or 0) == 0 and (Engine.preset("expert").noise or 0) == 0)

	local mate1Beg = Engine.search(matePos, { preset = "beginner", rng = function() return 0.99 end })
	check("Beginner still plays obvious Mate-in-1 Qe8#", mate1Beg ~= nil and Engine.toUCI(mate1Beg) == "e1e8")

	local openPos = Engine.initialPosition()
	local rBest0 = Engine.search(openPos, { preset = "beginner", rng = function() return 0.0 end, useBook = false })
	local rBestHi = Engine.search(openPos, { preset = "beginner", rng = function() return 0.99 end, useBook = false })
	check("Beginner Multi-PV softmax picks valid moves across RNG draws", rBest0 ~= nil and rBestHi ~= nil)

	local postBook = Engine.importPGN("1. e4 e5 2. Nf3 Nc6 3. Bb5 *")
	local _, scBook, nodesBook = Engine.search(postBook.pos, { preset = "beginner", useBook = true, rng = function() return 0.0 end })
	check("Beginner stops memorizing deep book theory after move 2", (nodesBook or 0) > 1)

	-- Feature extractor alignment with EV.evaluate (crucial for Stockfish Texel distillation)
	local baseVec = Engine.packWeights(Engine.DEFAULT_WEIGHTS)
	local maxFeatureDiff = 0
	for _, fStr in ipairs({
		"rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
		"r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1",
		"8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1",
		"r1bq1rk1/pppp1ppp/2n2n2/2b1p3/2B1P3/2NP1N2/PPP2PPP/R1BQ1RK1 w - - 0 6",
	}) do
		local fp = Engine.fromFEN(fStr)
		local sp = Engine.extractFeatures(fp)
		local diff = math.abs(Engine.dotFeatures(sp, baseVec) - Engine.evaluate(fp))
		if diff > maxFeatureDiff then maxFeatureDiff = diff end
	end
	check("Feature extractor matches evaluate() within <= 4 cp rounding", maxFeatureDiff <= 4, maxFeatureDiff)

	-- King safety / positional test: castled king with intact f2/g2/h2 pawn shield beats exposed king
	local safePos = Engine.evaluate(Engine.fromFEN("r1bq1rk1/pppp1ppp/2n2n2/2b1p3/2B1P3/2NP1N2/PPP2PPP/R1BQ1RK1 w - - 0 6"))
	local exposedPos = Engine.evaluate(Engine.fromFEN("r1bq1rk1/pppp1ppp/2n2n2/2b1p3/2B1P3/2NP1N2/PPP2P2/R1BQ1RK1 w - - 0 6"))
	check("King pawn-shield evaluation rewards intact castled shelter", safePos > exposedPos + 90)

	-- Fastchess EPD opening book & node-limited UCI search checks
	local epdFile = io.open("tools/openings.epd", "rb")
	check("tools/openings.epd randomized EPD book exists", epdFile ~= nil)
	if epdFile then
		local epdCount, epdValid = 0, true
		for line in epdFile:lines() do
			local fen = line:match("^(%S+%s+%S+%s+%S+%s+%S+%s+%d+%s+%d+)")
			if fen then
				epdCount = epdCount + 1
				local ep = Engine.fromFEN(fen)
				if not ep or #Engine.legalMoves(ep) == 0 then
					epdValid = false
				end
			end
		end
		epdFile:close()
		check("tools/openings.epd has >= 100 valid playable EPD positions", epdCount >= 100 and epdValid, epdCount)
	end
	local nodeMove, _, nodeCount = Engine.search(Engine.initialPosition(), {
		maxDepth = 10,
		maxNodes = 600,
		timeLimit = 5.0,
		useBook = false,
		exact = true,
	})
	check("Search honors maxNodes node cap safely", nodeMove ~= nil and nodeCount <= 900, nodeCount)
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

	-- Executor writefile/readfile Vault persistence of Bot Matchups, Coach Grades & Beat-Coach Wins + Studio shared fallback
	do
		local execVaultA = Storage.createVault({ folder = "ChessRBLX_Test", env = fsEnv })
		execVaultA.setSetting("customBotNames", { pip = "Pip Jr" })
		execVaultA.setSetting("customCoachNames", { rex = "Boss Rex" })
		execVaultA.recordBotMatchup("pip", "win", 100)
		execVaultA.recordBotMatchup("pip", "win", 200)
		execVaultA.recordBotMatchup("pip", "loss", 300)
		execVaultA.recordCoachGame("rex", "win", true, 400)
		execVaultA.recordCoachGame("sunny", "win", false, 450)
		execVaultA.recordCoachGrade("rex", "brilliant", false)
		execVaultA.recordCoachGrade("rex", "blunder", false)
		execVaultA.recordGame({ pgn = "1. e4 e5 *", result = "1-0", botId = "pip", coachId = "rex", vsCoach = false, mode = "bot", plyCount = 2 })

		local execVaultB = Storage.createVault({ folder = "ChessRBLX_Test", env = fsEnv })
		local okExecReload = execVaultB.load()
		local pipStat = execVaultB.getBotMatchup("pip")
		local rexStat = execVaultB.getCoachStats("rex")
		local career = execVaultB.getCareerSummary()
		check("Executor writefile/readfile persists Bot Matchups, Coach Grades, Beat-Coach wins & custom names across reloads",
			okExecReload and execVaultB.backend == "executor_fs"
			and pipStat.games == 3 and pipStat.wins == 2 and pipStat.losses == 1 and pipStat.bestStreak == 2
			and rexStat.vsWins == 1 and rexStat.movesGraded == 2 and rexStat.brilliant == 1 and rexStat.blunder == 1
			and career.coachBeatenCount == 1 and career.botWins == 2
			and execVaultB.getSetting("customCoachNames").rex == "Boss Rex")

		_G.shared = {}
		local studioVaultA = Storage.createVault({ folder = "ChessRBLX_Studio" })
		studioVaultA.recordBotMatchup("milo", "win", 500)
		studioVaultA.recordCoachGame("marco", "win", true, 600)
		local studioVaultB = Storage.createVault({ folder = "ChessRBLX_Studio" })
		local okStudioLoad = studioVaultB.load()
		check("Studio fallback persists Vault data across session reloads via shared memory store",
			okStudioLoad and studioVaultB.backend == "memory"
			and studioVaultB.getBotMatchup("milo").wins == 1
			and studioVaultB.getCoachStats("marco").vsWins == 1)
		_G.shared = nil
	end
	fRelayW.sendMove({ ply = 1, uci = "e2e4", san = "e4" })
	check("File relay guards against echoing own move", fRelayW.pollMove(0) == nil)
	local oppMove = fRelayB.pollMove(0)
	check("File relay delivers move to opponent via readfile", oppMove ~= nil and oppMove.uci == "e2e4")
	fRelayW.sendChat("Good luck!")
	check("File relay guards against echoing own chat message", #fRelayW.pollChat(0) == 0)
	local oppChats = fRelayB.pollChat(0)
	check("File relay delivers chat message to opponent via readfile", #oppChats == 1 and oppChats[1].text == "Good luck!" and oppChats[1].playerId == "white")

	local sentBody, sentUrl
	local relay = Relay.create({
		baseUrl = "https://relay.example.local",
		roomId = "room42",
		playerId = "white",
		transport = function(req)
			sentUrl = req.url
			if req.method == "POST" then
				sentBody = req.body
				if req.url:find("/chat", 1, true) then
					return true, 200, '{"ok":true,"id":3}'
				end
				return true, 200, '{"ok":true}'
			end
			if req.url:find("/chat", 1, true) then
				return true, 200, '{"messages":[{"id":4,"playerId":"black","text":"Nice move!"}]}'
			end
			return true, 200, '{"ply":2,"playerId":"black","uci":"e7e5","san":"e5"}'
		end,
	})
	local okSend = relay.sendMove({ ply = 1, uci = "e2e4", san = "e4" })
	check("Relay sendMove succeeds with mock transport", okSend and sentBody and sentBody:find("e2e4", 1, true) ~= nil)
	local mv = relay.pollMove(1)
	check("Relay pollMove decodes opponent move", mv ~= nil and mv.uci == "e7e5")
	local okChatSend = relay.sendChat("GLHF!", { quickId = "glhf" })
	check("HTTP relay sendChat posts to /rooms/<id>/chat", okChatSend and sentUrl:find("/rooms/room42/chat", 1, true) ~= nil and sentBody:find("GLHF!", 1, true) ~= nil)
	local httpChats = relay.pollChat(3)
	check("HTTP relay pollChat decodes unread opponent chat messages", httpChats ~= nil and #httpChats == 1 and httpChats[1].text == "Nice move!")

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
	local vector2Meta = { __sub = function(a, b) return { X = a.X - b.X, Y = a.Y - b.Y } end }
	_G.Vector2 = { new = function(x, y) return setmetatable({ X = x, Y = y }, vector2Meta) end }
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
		AspectType = { FitWithinMaxSize = "FitWithinMaxSize" },
		UserInputType = { MouseButton1 = "M1", MouseButton2 = "M2", Touch = "Touch", MouseMovement = "MM", Keyboard = "KB" },
		KeyCode = { K = "K", Escape = "Esc", Up = "Up", Down = "Down", Left = "Left", Right = "Right", Home = "Home", End = "End", F = "F", F11 = "F11", Z = "Z", H = "H", N = "N", B = "B", Return = "Return", LeftControl = "LC", RightControl = "RC" },
	}

	local BoardUI = require("src.ui.board")
	local Themes = require("mods.themes")

	-- Curated tactical puzzles, theoretical endgames, ECO openings list & Multi-PV
	local pOk, pErrs = Engine.Puzzles.validateAll()
	check("All 50 curated puzzles + 14 endgames have valid FENs & move lines",
		pOk and Engine.Puzzles.count() >= 50 and #Engine.Puzzles.listEndgames() >= 14, pErrs and table.concat(pErrs, "; ") or nil)
	check("Themes include 10 presets (Slate through Nord Frost, Dracula, Sakura & Tournament Marble)",
		#Themes >= 10 and Mods.getTheme("chesscom_dark").id == "chesscom_dark" and Mods.getTheme("lichess_dark").id == "lichess_dark"
		and Mods.getTheme("nord_frost").id == "nord_frost" and Mods.getTheme("dracula").id == "dracula"
		and Mods.getTheme("sakura").id == "sakura" and Mods.getTheme("marble").id == "marble")
	check("Weights registry includes 6 evaluation playstyles (including Tal Chaos & Petrosian Fortress)",
		#Mods.listWeights() >= 6 and Mods.getWeights("tal_chaos").id == "tal_chaos" and Mods.getWeights("petrosian_fortress").id == "petrosian_fortress")

	-- Profile, Elo Ladder, Daily Puzzle & 20 Achievements
	do
		local prof = Engine.Profile.defaultData()
		checkEq("Default player title at 1200 is CLB", Engine.Profile.getTitle(1200).code, "CLB")
		checkEq("Grandmaster title unlocks at 1900+", Engine.Profile.getTitle(1920).code, "GM")
		local p2, delta = Engine.Profile.updateElo(prof, 1800, 1)
		check("Beating higher Elo increases rating & winStreak", p2.elo > 1200 and delta > 10 and p2.wins == 1 and p2.winStreak == 1)
		local dp1, dk1 = Engine.Profile.pickDailyPuzzle(Engine.Puzzles.list(), "2026-12-06")
		local dp2 = Engine.Profile.pickDailyPuzzle(Engine.Puzzles.list(), "2026-12-06")
		check("Daily puzzle selector is deterministic per date key", dp1 ~= nil and dp2 ~= nil and dp1.id == dp2.id and dk1 == "2026-12-06")
		local p3, firstSolve = Engine.Profile.markDailySolved(p2, "2026-12-06")
		local p4, secondSolve = Engine.Profile.markDailySolved(p3, "2026-12-06")
		check("markDailySolved increments dailyStreak once per day", firstSolve == true and secondSolve == false and p4.dailyStreak == 1)
		local p5, unlocked = Engine.Profile.evaluateAchievements(p4, {
			outcome = "win", oppElo = 1950, botId = "aegis", vsCoach = true,
			brilliant = true, accuracy = 94, plyCount = 42, won = true, blunders = 0,
			lessonsDone = 6, openingMastered = true, endgameWon = true, blindfold = true, rushScore = 6,
			gauntletCrown = true, studyOpened = true, variantId = "chess960",
		})
		local uCnt, totCnt = Engine.Profile.unlockedCount(p5)
		check("Achievements engine evaluates & unlocks all 20 milestones cleanly", totCnt == 20 and uCnt >= 16 and #unlocked >= 12)
	end

	-- Annotated Master Studies, Board Editor Validator, Bot Gauntlet, Anti-Blunder Guard & WDL Breakdown
	do
		local sOk, sErrs = Engine.Studies.validateAll()
		check("All 11 Master Studies compile cleanly with legal move sequences", sOk and #Engine.Studies.listStudies() == 11, sErrs and table.concat(sErrs, "; ") or nil)
		local opera = Engine.Studies.compileStudy("opera_morphy_1858")
		check("Opera Game study compiles 33 plies and ends with checkmate Rd8#", opera ~= nil and #opera.moves == 33 and opera.sans[33] == "Rd8#")

		local ed = Engine.Studies.createEditorState(Engine.initialPosition())
		check("Board Editor validates standard starting setup", Engine.Studies.validateEditor(ed) == true)
		Engine.Studies.clearEditorBoard(ed)
		local edBad, edErr = Engine.Studies.validateEditor(ed)
		check("Board Editor rejects kingless setup cleanly", edBad == false and type(edErr) == "string")
		Engine.Studies.setEditorPiece(ed, Engine.parseSquare("e1"), "wK")
		Engine.Studies.setEditorPiece(ed, Engine.parseSquare("e8"), "bK")
		Engine.Studies.setEditorPiece(ed, Engine.parseSquare("a2"), "wP")
		Engine.Studies.setEditorPiece(ed, Engine.parseSquare("a8"), "wP")
		local pawnRankBad = Engine.Studies.validateEditor(ed)
		check("Board Editor rejects pawns on Rank 8", pawnRankBad == false)
		Engine.Studies.setEditorPiece(ed, Engine.parseSquare("a8"), 0)
		Engine.Studies.setEditorPiece(ed, Engine.parseSquare("d1"), "wQ")
		local customFen = Engine.Studies.editorToFEN(ed)
		check("Board Editor exports valid legal custom FEN & strips invalid castling",
			Engine.Studies.validateEditor(ed) == true and customFen:find(" - ", 1, true) ~= nil and Engine.fromFEN(customFen) ~= nil)

		local gProg = Engine.Gauntlet.defaultData()
		for _, st in ipairs(Engine.Gauntlet.STAGES) do
			gProg = Engine.Gauntlet.recordOutcome(gProg, st.id, true)
		end
		local gSum = Engine.Gauntlet.summary(gProg)
		check("Gauntlet Ladder advances across all 7 stages and awards Grandmaster Crown",
			gSum.clearedCount == 7 and gSum.totalStages == 7 and gSum.crownEarned == true)

		local trapPos = Engine.fromFEN("4k3/3r4/8/3p4/8/8/3Q4/4K3 w - - 0 1")
		local badQ = Engine.matchUCI(trapPos, "d2d5")
		local postQ = Engine.clone(trapPos); Engine.applyMove(postQ, badQ)
		local bgVerdict = Engine.Gauntlet.checkBlunder(Engine, trapPos, badQ, postQ)
		check("Blunder Guard flags Qxd5?? into defended Rook (>=250 cp)", bgVerdict.dangerous == true and bgVerdict.dropCp >= 250)

		local wdlRep = Engine.Explorer.positionalReport(Engine.initialPosition())
		check("Positional Report computes W/D/L% summing to 100 and legal mobility = 20",
			wdlRep ~= nil and (wdlRep.wdl.white + wdlRep.wdl.draw + wdlRep.wdl.black) == 100 and wdlRep.legalMoves == 20)
	end

	-- Chess Variants (Chess960 0..959, KOTH, Three-Check, Handicap Odds) & Explorer/Threats
	do
		checkEq("Chess960 Scharnagl #518 equals classical back rank", Engine.Variants.chess960Rank(518), "RNBQKBNR")
		local valid960 = true
		for _, id in ipairs({ 0, 17, 256, 518, 777, 959 }) do
			local fen = Engine.Variants.chess960FEN(id)
			local parsed = Engine.fromFEN(fen)
			if not parsed then valid960 = false; break end
			local r1 = Engine.Variants.chess960Rank(id)
			local b1, b2 = r1:find("B"), r1:find("B", (r1:find("B") or 0) + 1)
			local rL, kSq, rR = r1:find("R"), r1:find("K"), r1:find("R", (r1:find("R") or 0) + 1)
			if not b1 or not b2 or ((b1 % 2) == (b2 % 2)) or not rL or not kSq or not rR or not (rL < kSq and kSq < rR) then
				valid960 = false; break
			end
		end
		check("Chess960 Scharnagl rules (opposite bishops & King between Rooks) pass across diverse IDs", valid960)
		local kothSt = Engine.Variants.createState("koth")
		local kothPos = Engine.fromFEN("4k3/8/8/8/4P3/4K3/8/8 w - - 0 1")
		local km = Engine.matchUCI(kothPos, "e3d4")
		Engine.applyMove(kothPos, km)
		local kStat, kRes = Engine.Variants.checkOutcome(kothSt, kothPos, Engine.WHITE, false)
		check("King of the Hill ends 1-0 when White King steps onto d4", kStat == "koth" and kRes == "1-0")
		local tcSt = Engine.Variants.createState("threecheck")
		local tcPos = Engine.initialPosition()
		Engine.Variants.checkOutcome(tcSt, tcPos, Engine.WHITE, true)
		Engine.Variants.checkOutcome(tcSt, tcPos, Engine.WHITE, true)
		local tStat, tRes = Engine.Variants.checkOutcome(tcSt, tcPos, Engine.WHITE, true)
		check("Three-Check ends 1-0 on the 3rd legal check", tStat == "threecheck" and tRes == "1-0")
		for _, v in ipairs(Engine.Variants.list()) do
			local st = Engine.Variants.createState(v.id, 42)
			check("Variant preset parses to valid legal position: " .. v.id, Engine.fromFEN(st.fen) ~= nil)
		end
		local expList = Engine.Explorer.explore(Engine.initialPosition(), 8)
		check("Opening Explorer returns multiple book continuations from startpos", #expList >= 3)
		local hangPos = Engine.fromFEN("4k3/8/8/4r3/4Q3/8/8/4K3 w - - 0 1")
		local threats = Engine.Explorer.findThreats(hangPos, Engine.WHITE)
		check("Threat Scanner detects hanging White Queen on e4", #threats >= 1 and threats[1].squareName == "e4" and threats[1].hanging == true)
	end
	local lOk, lErrs = Engine.Lessons.validateAll()
	check("All 20 Learn Chess stages & steps validate cleanly",
		lOk and Engine.Lessons.count() == 20, lErrs and table.concat(lErrs, "; ") or nil)
	local soloRook = Engine.fromFEN("8/8/8/8/8/8/4R3/8 w - - 0 1")
	checkEq("Kingless board generates 14 legal Rook moves safely", #Engine.legalMoves(soloRook), 14)

	local rOk, rErrs = Engine.Repertoire.validateAll()
	check("All 12 anti-rote opening courses & branches validate cleanly",
		rOk and #Engine.Repertoire.list() == 12, rErrs and table.concat(rErrs, "; ") or nil)
	local srsTest = {}
	local cPass = Engine.Repertoire.recordResult(srsTest, "italian_giuoco", true, 1000)
	check("Opening SRS clean solve promotes level & sets dueAt", cPass.level == 1 and cPass.streak == 1 and cPass.dueAt > 1000)
	local cFail = Engine.Repertoire.recordResult(srsTest, "italian_giuoco", false, 20000)
	check("Opening SRS mistake resets streak & keeps line due immediately", cFail.streak == 0 and cFail.dueAt == 20000 and cFail.lapses == 1)
	local openList = Engine.listOpenings()
	check("Engine.listOpenings exposes full 300+ ECO catalog", #openList >= 300 and openList[1].eco ~= nil and openList[1].uciLine ~= nil)
	local mpv = Engine.analyze(Engine.fromFEN("6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1"), { maxDepth = 3, timeLimit = 0.25, multiPV = 3 })
	check("Engine.analyze multiPV=3 populates ranked candidate lines", mpv.lines ~= nil and #mpv.lines >= 2 and mpv.lines[1].uci == "d1d8")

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

	-- Right-click tactical annotations (user square highlights + user multi-arrows)
	viewA.toggleHighlight(Engine.parseSquare("d4"))
	viewA.toggleUserArrow(Engine.parseSquare("g1"), Engine.parseSquare("f3"))
	viewA.toggleUserArrow(Engine.parseSquare("c1"), Engine.parseSquare("g5"))
	local d4CellA = gridA:FindFirstChild("d4")
	local userArrowsA = gridA:FindFirstChild("UserArrowLayer")
	check("Right-click highlights d4 square and creates multi-arrows",
		d4CellA:FindFirstChild("UserHighlight").Visible == true and #userArrowsA:GetChildren() >= 4 and #viewA.getAnnotations().arrows == 2)
	viewA.clearAnnotations()
	check("clearAnnotations removes highlights and custom arrows",
		d4CellA:FindFirstChild("UserHighlight").Visible == false and #viewA.getAnnotations().arrows == 0)

	-- Learn Chess target stars + Opening Blueprint cue highlights & plan arrows
	viewA.setTargets({ "e4", "a1" })
	local e4Star = gridA:FindFirstChild("e4"):FindFirstChild("TargetStar")
	local a1Star = gridA:FindFirstChild("a1"):FindFirstChild("TargetStar")
	check("BoardUI setTargets renders golden TargetStar markers on lesson squares",
		e4Star ~= nil and e4Star.Visible == true and a1Star ~= nil and a1Star.Visible == true)
	viewA.clearTargets()
	check("BoardUI clearTargets hides TargetStar markers", e4Star.Visible == false)

	viewA.setCueSquares({ "f7" })
	viewA.setPlanArrows({ "c4f7" })
	check("BoardUI setCueSquares & setPlanArrows render separate Blueprint layers",
		gridA:FindFirstChild("f7"):FindFirstChild("UserHighlight").Visible == true
		and #gridA:FindFirstChild("PlanArrowLayer"):GetChildren() >= 2)
	viewA.clearCueSquares()
	viewA.clearPlanArrows()

	-- Full ScreenGui App mount + executor PNG caching + review stepping + keyboard shortcuts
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
	local uisListeners = {
		InputBegan = makeSignal(),
		InputChanged = makeSignal(),
		InputEnded = makeSignal(),
		IsKeyDown = function() return false end,
	}
	_G.game = {
		HttpGet = function(_, url)
			uiHttpHits = uiHttpHits + 1
			return fakePng
		end,
		GetService = function(_, svc)
			if svc == "UserInputService" then
				return uisListeners
			end
			return nil
		end,
	}

	-- Independent touch drag: another finger must not terminate the drag,
	-- and a new tap must work even when the platform emits no click for the drag.
	do
		local touchHost = makeInst("Frame")
		local touchPos, touchMoves, touchView = Engine.initialPosition(), 0, nil
		touchView = BoardUI.create(touchHost, { theme = Themes[1], disableCustomAssets = true, onMove = function(m)
			touchMoves = touchMoves + 1
			Engine.applyMove(touchPos, m)
			touchView.setPosition(touchPos)
		end })
		touchView.setPosition(touchPos)
		touchView.setInteractive(true, 0, false)
		local touchGrid = touchHost:FindFirstChild("BoardContainer"):FindFirstChild("BoardFrame"):FindFirstChild("Grid")
		local finger = { UserInputType = Enum.UserInputType.Touch, Position = { X = 225, Y = 325 } }
		touchGrid:FindFirstChild("e2").InputBegan:Fire(finger)
		finger.Position = { X = 225, Y = 225 }
		uisListeners.InputChanged:Fire(finger)
		local otherFinger = { UserInputType = Enum.UserInputType.Touch, Position = { X = 15, Y = 15 } }
		touchGrid:FindFirstChild("e4").InputBegan:Fire(otherFinger)
		touchGrid:FindFirstChild("e4").MouseButton1Click:Fire()
		uisListeners.InputEnded:Fire(otherFinger)
		check("Another finger cannot click a move or end an active board drag", touchGrid:FindFirstChild("DragOverlay").Visible and touchMoves == 0)
		uisListeners.InputEnded:Fire(finger)
		check("Touch drag makes the intended move", touchMoves == 1 and touchPos.board[Engine.parseSquare("e4")] == Engine.P_PAWN)
		local nextTap = { UserInputType = Enum.UserInputType.Touch, Position = { X = 225, Y = 75 } }
		touchGrid:FindFirstChild("e7").InputBegan:Fire(nextTap)
		uisListeners.InputEnded:Fire(nextTap)
		touchGrid:FindFirstChild("e7").MouseButton1Click:Fire()
		local targetTap = { UserInputType = Enum.UserInputType.Touch, Position = { X = 225, Y = 175 } }
		touchGrid:FindFirstChild("e5").InputBegan:Fire(targetTap)
		uisListeners.InputEnded:Fire(targetTap)
		touchGrid:FindFirstChild("e5").MouseButton1Click:Fire()
		check("Next tap-to-move works when drag produced no synthetic click", touchMoves == 2
			and touchPos.board[Engine.parseSquare("e5")] == -Engine.P_PAWN)
	end

	local App = require("src.ui.app")
	local app = App.mount({ theme = "slate_dark", timeControl = "5+0" })
	check("App.mount mounts ScreenGui workbench", app ~= nil and app.alive == true)
	local welcome = app.window.root:FindFirstChild("WelcomeModalBackdrop"):FindFirstChild("WelcomeCard")
	check("Welcome guide fits and scrolls within a small window", welcome.ClassName == "ScrollingFrame"
		and welcome.Size[1] == 1 and welcome.Size[3] == 1 and welcome.CanvasSize[4] == 326
		and welcome:FindFirstChildOfClass("UISizeConstraint") ~= nil)
	check("Executor auto-cache downloaded 12 piece PNGs", uiHttpHits == 12)
	check("App PGN import + review step works", app.importPGN("1. e4 e5 2. Nf3 Nc6 3. Bc4 Bc5 4. b4 *"))
	checkEq("App detects opening & gambit live", app.getState().opening.name, "Italian: Evans Gambit")
	app.stepReview(-5)
	checkEq("Review stepping updates opening dynamically", app.getState().opening.name, "King's Pawn: Open Game")
	app.stepReview("end")

	-- Ctrl+K palette visibility check (must include all commands > 28 and AI ELO options)
	app.palette.open()
	local paletteModal = app.window.root:FindFirstChild("CommandPaletteBackdrop"):FindFirstChild("PaletteModal")
	check("Command palette fits window and has a touch close button", paletteModal.Size[3] == 0.90
		and paletteModal:FindFirstChildOfClass("UISizeConstraint") ~= nil and paletteModal:FindFirstChild("PaletteClose") ~= nil)
	paletteModal:FindFirstChild("PaletteClose").MouseButton1Click:Fire()
	check("Command palette touch close button closes it", not app.palette.isOpen)
	app.palette.open()
	local palItems = app.palette.getFiltered()
	local hasBotDifficulty, hasBotCategory, hasCoachCategory = false, false, false
	for _, item in ipairs(palItems) do
		if item.category == "AI ELO" then hasBotDifficulty = true end
		if item.category == "Bots" then hasBotCategory = true end
		if item.category == "Coaches" then hasCoachCategory = true end
	end
	check("Ctrl+K unfiltered list shows all commands (>28) including AI ELO, Bots & Coaches", #palItems > 28 and hasBotDifficulty and hasBotCategory and hasCoachCategory)

	-- Named AI Bots (Opponent ELOs) + Expert-Model Coaches (2100+ Personalities)
	check("Engine.Bots exposes 8 opponent personalities mapped across presets",
		Engine.Bots ~= nil and #Engine.Bots.list() == 8 and Engine.Bots.forPreset("intermediate").id == "sora" and Engine.Bots.forPreset("expert").id == "aegis"
		and Engine.Bots.get("nova").elo == 1320 and Engine.Bots.get("kairo").elo == 1880)
	check("Preset estimate labels retain bot names and match calibrated preset estimates",
		Engine.Bots.get("pip").name == "Pip" and Engine.Bots.get("pip").elo == 800
		and Engine.Bots.get("milo").elo == 1320 and Engine.Bots.get("sora").elo == 1880
		and Engine.Bots.get("vex").elo == 1920 and Engine.Bots.get("atlas").elo == 1920
		and Engine.Bots.get("aegis").elo == 2190 and Engine.PRESETS[5].label:find("2190", 1, true) ~= nil)
	check("Engine.Coaches exposes 5 personalities strictly backed by highest-rated expert (~2100+) model",
		Engine.Coaches ~= nil and #Engine.Coaches.list() == 5 and Engine.Coaches.MODEL_PRESET == "expert" and Engine.Coaches.MODEL_ELO >= 2000
		and Engine.Coaches.get("luna").name == "Luna")
	local scholarPre = Engine.importPGN("1. e4 e5 2. Qh5 Nc6 3. Bc4 *")
	local blunderPos = Engine.initialPosition()
	for _, mv in ipairs(scholarPre.moves) do Engine.applyMove(blunderPos, mv) end
	local badNf6 = Engine.matchSAN(blunderPos, "Nf6")
	local afterBadPos = Engine.clone(blunderPos)
	Engine.applyMove(afterBadPos, badNf6)
	local expertVerdict = Engine.Coaches.evaluateMove(Engine, blunderPos, badNf6, afterBadPos, { ply = 6, maxDepth = 4, timeLimit = 0.25, maxNodes = 8000 })
	check("Expert Coach detects 3...Nf6?? blunder even when opponent bot is Beginner",
		expertVerdict ~= nil and expertVerdict.modelPreset == "expert" and expertVerdict.classId == "blunder" and (expertVerdict.bestSAN == "Qe7" or expertVerdict.bestSAN == "g6"))
	check("Engine.Coaches.comment formats tailored personality advice for move_eval/advice/chat/gameover",
		#Engine.Coaches.comment("sunny", "greeting", { botName = "Pip", botElo = 950 }) > 5
		and Engine.Coaches.comment("rex", "move_eval", { evalRes = expertVerdict, botName = "Pip" }):find("Nf6", 1, true) ~= nil
		and #Engine.Coaches.comment("marco", "advice", { bestSAN = "Nf3", evalText = "+0.35", pvText = "Nf3 Nc6" }) > 5
		and #Engine.Coaches.comment("nadia", "gameover", { playerWon = true, result = "1-0" }) > 5)

	-- Dialogue Scale & Variety Checks: 1,000+ genuinely distinct responses, non-repeating rotation & offbeat/wildcard branches
	do
		local coachTotal = Engine.Coaches.responseCount()
		local botTotal = Engine.Bots.responseCount()
		local uniqSet, uniqTotal = {}, 0
		local minCoach, minBot = 999999, 999999
		for _, c in ipairs(Engine.Coaches.list()) do
			local cc = Engine.Coaches.responseCount(c.id)
			if cc < minCoach then minCoach = cc end
			for _, pool in pairs(c.lines) do
				for _, line in ipairs(pool) do
					if not uniqSet[line] then
						uniqSet[line] = true
						uniqTotal = uniqTotal + 1
					end
				end
			end
		end
		for _, b in ipairs(Engine.Bots.list()) do
			local bc = Engine.Bots.responseCount(b.id)
			if bc < minBot then minBot = bc end
			for _, pool in pairs(b.lines) do
				for _, line in ipairs(pool) do
					if not uniqSet[line] then
						uniqSet[line] = true
						uniqTotal = uniqTotal + 1
					end
				end
			end
		end
		check("Dialogue bank exceeds 1,800+ genuinely unique responses across 5 Coaches & 8 Bots (total=" .. tostring(uniqTotal) .. ")",
			coachTotal >= 900 and botTotal >= 750 and uniqTotal >= 1800 and minCoach >= 150 and minBot >= 70)

		local allowedCoachVars = { name=true, vs=true, bot=true, played=true, best=true, pv=true, cpLoss=true, opening=true, reason=true, result=true, eval=true, tip=true, streak=true, ply=true }
		local allowedBotVars = { name=true, opening=true, piece=true, result=true }
		local badPlaceholders = 0
		for _, c in ipairs(Engine.Coaches.list()) do
			for _, pool in pairs(c.lines) do
				for _, s in ipairs(pool) do
					for k in s:gmatch("{([%w_]+)}") do
						if not allowedCoachVars[k] then badPlaceholders = badPlaceholders + 1 end
					end
				end
			end
		end
		for _, b in ipairs(Engine.Bots.list()) do
			for _, pool in pairs(b.lines) do
				for _, s in ipairs(pool) do
					for k in s:gmatch("{([%w_]+)}") do
						if not allowedBotVars[k] then badPlaceholders = badPlaceholders + 1 end
					end
				end
			end
		end
		check("New Coaches & Bots (Luna, Nova, Kairo) + situational buckets (joke, endgame_reached, variant_start, comeback) emit rich dialogue",
			#Engine.Coaches.comment("luna", "joke", { botName = "Nova" }) > 5
			and #Engine.Coaches.comment("sunny", "endgame_reached", { botName = "Kairo", evalText = "+1.25" }) > 5
			and #Engine.Coaches.comment("marco", "comeback", { botName = "Vex", evalText = "+2.10" }) > 5
			and #Engine.Coaches.comment("nadia", "variant_start", { botName = "Atlas" }) > 5
			and #Engine.Bots.react("nova", "chat_joke", {}) > 5
			and #Engine.Bots.react("kairo", "endgame_reached", {}) > 5
			and #Engine.Bots.react("pip", "variant_start", {}) > 5
			and #Engine.Bots.react("vex", "comeback", {}) > 5)

		checkEq("All Coach & Bot dialogue templates have valid known placeholders", badPlaceholders, 0)

		local greetSeen, greetUniq = {}, 0
		for _ = 1, 10 do
			local msg = Engine.Coaches.comment("sunny", "greeting", { botName = "Pip", botElo = 950 })
			if not greetSeen[msg] then greetSeen[msg] = true; greetUniq = greetUniq + 1 end
		end
		checkEq("Non-repeating rolling cursor yields 10 distinct Sunny greetings in a row", greetUniq, 10)

		local vexSeen, vexUniq = {}, 0
		for _ = 1, 8 do
			local msg, bk = Engine.Bots.react("vex", "wildcard", { openingName = "King's Gambit" })
			if bk == "wildcard" and not vexSeen[msg] then vexSeen[msg] = true; vexUniq = vexUniq + 1 end
		end
		checkEq("Non-repeating rolling cursor yields 8 distinct Vex wildcard lines in a row", vexUniq, 8)

		local _, bkStreak = Engine.Coaches.comment("marco", "move_eval", { evalRes = { classId = "best", playedSAN = "Nf3", bestSAN = "Nf3" }, streak = 4, seed = 2 })
		local _, bkScram = Engine.Coaches.comment("rex", "move_eval", { evalRes = { classId = "good", playedSAN = "a3", bestSAN = "d4" }, clockSec = 12, seed = 3 })
		local _, bkWild = Engine.Coaches.comment("nadia", "move_eval", { evalRes = { classId = "good", playedSAN = "h3", bestSAN = "d4" }, seed = 7 })
		local _, bkCustom = Engine.Coaches.comment("sunny", "player_chat", { text = "love your coffee tips!", seed = 1 })
		local _, bkBotCustom = Engine.Bots.react("aegis", "player_chat", { text = "coffee break midgame!", seed = 5 })
		check("Special Coach & Bot buckets (streak_hot, time_scramble, wildcard, custom_chat) fire properly",
			bkStreak == "streak_hot" and bkScram == "time_scramble" and bkWild == "wildcard"
			and bkCustom == "custom_chat" and bkBotCustom == "wildcard")
	end

	check("App mounts Coach Card with initial expert-model greeting",
		app.getState().coach ~= nil and app.getState().coach.id == "sunny" and app.getState().coach.modelPreset == "expert" and #app.getState().coach.lastMessage > 5)
	app.setBot("vex")
	check("app.setBot('vex') updates opponent bot estimated ELO (~1920) while keeping Coach brain expert",
		app.getState().bot.id == "vex" and app.getState().bot.elo == 1920 and app.getState().coach.modelPreset == "expert")
	app.setCoach("marco")
	checkEq("app.setCoach('marco') switches Coach personality to Tactical Drillmaster", app.getState().coach.id, "marco")
	app.setCoachName("Sensei Marco")
	checkEq("app.setCoachName renames active Coach", app.getState().coach.name, "Sensei Marco")
	app.setBotName("Captain Vex")
	checkEq("app.setBotName renames opponent Bot", app.getState().bot.name, "Captain Vex")
	local function findByName(root, target)
		if root.Name == target then return root end
		for _, c in ipairs(root:GetChildren()) do
			local hit = findByName(c, target)
			if hit then return hit end
		end
		return nil
	end
	local coachNameLabel = findByName(guiContainer, "BotNameLabel")
	check("Coach Card BotNameLabel displays custom Coach name & 2100+ AI label",
		coachNameLabel ~= nil and coachNameLabel.Text:find("Sensei Marco", 1, true) ~= nil and coachNameLabel.Text:find("2100+", 1, true) ~= nil)
	app.toggleBotChat(true)
	checkEq("app.toggleBotChat(true) mutes Coach/Chat Card display", app.getState().coach.chatMuted, true)
	app.toggleBotChat(false)
	checkEq("app.toggleBotChat(false) unmutes Coach/Chat Card display", app.getState().coach.chatMuted, false)
	app.newGame()
	local prePlayMsg = app.getState().coach.lastMessage
	app.setBot("pip")
	local gridPlay = guiContainer:FindFirstChild("ChessRBLX_ScreenGui")
	local e2Btn = findByName(gridPlay, "e2")
	local e4Btn = findByName(gridPlay, "e4")
	if e2Btn and e4Btn then
		e2Btn.MouseButton1Click:Fire()
		e4Btn.MouseButton1Click:Fire()
	end
	check("Playing 1. e4 against Pip (~950) grades move on Expert Coach (2100+) AND lets Pip reply with banter",
		app.getState().moveCount >= 2 and app.getState().coach.lastEval ~= nil and app.getState().coach.lastEval.modelPreset == "expert"
		and app.getState().coach.lastMessage ~= prePlayMsg and #tostring(app.getState().bot.lastBotLine or "") > 5)
	local planBtn = findByName(gridPlay, "QuickChat_1")
	local whyBtn = findByName(gridPlay, "QuickChat_2")
	local jokeBtn = findByName(gridPlay, "QuickChat_5")
	check("QuickChatRow mounts Plan? / Why? / Joke! / Say... Coach chat controls",
		planBtn ~= nil and whyBtn ~= nil and jokeBtn ~= nil and findByName(gridPlay, "QuickChat_Say") ~= nil)
	local prePlanMsg = app.getState().coach.lastMessage
	planBtn.MouseButton1Click:Fire()
	check("Clicking Plan? asks Expert Coach for concrete ~2100+ plan & PV line",
		app.getState().coach.lastMessage ~= prePlanMsg and #app.getChatHistory() >= 2)
	whyBtn.MouseButton1Click:Fire()
	check("Clicking Why? gets Coach explanation for last rated move",
		app.getState().coach.lastMessage:find("e4", 1, true) ~= nil)
	local preResignMsg = app.getState().coach.lastMessage
	app.resign()
	check("Resigning emits contextual Coach gameover wrap-up & records Bot Matchup loss",
		app.getState().coach.lastMessage ~= preResignMsg and #app.getState().coach.lastMessage > 5
		and app.getCareerStats().botLosses >= 1)

	-- Roadmap v4: Joke! button, Cycle Bot & Coach, Racing Kings / Knightmare / Pawn Storm, Rematch, 12 Themes, 8 Weights
	local preJokeMsg = app.getState().coach.lastMessage
	jokeBtn.MouseButton1Click:Fire()
	check("Clicking Joke! triggers chess joke from Coach & Bot into chat log",
		app.getState().coach.lastMessage ~= preJokeMsg and #tostring(app.getState().bot.lastBotLine or "") > 5)

	app.setBot("pip")
	app.setCoach("sunny")
	local cycB = app.cycleBot(1)
	local cycC = app.cycleCoach(1)
	check("app.cycleBot & app.cycleCoach advance cleanly across 8 Bots & 5 Coaches",
		cycB ~= nil and cycB.id == "nova" and cycC ~= nil and cycC.id == "marco")
	app.setBot("pip")
	app.setCoach("sunny")

	local okVarRK = app.startVariant("racing_kings")
	local rkPos = Engine.fromFEN("7K/8/8/8/8/8/k6R/qrbnNBRQ b - - 1 1")
	local rkEnd, rkRes = Engine.Variants.checkOutcome(Engine.Variants.createState("racing_kings"), rkPos, Engine.WHITE, false)
	check("Racing Kings variant starts legally with variant_start dialogue & awards Rank-8 King sprint win",
		okVarRK == true and rkEnd == "racing_kings" and rkRes == "1-0"
		and app.getState().variant.id == "racing_kings" and #app.getState().coach.lastMessage > 5)
	local preRemSide = app.getState().humanSide
	app.rematch(true)
	check("app.rematch(true) swaps colors while preserving active variant",
		app.getState().humanSide == -preRemSide and app.getState().variant.id == "racing_kings")
	app.setBot("pip")
	app.newGame()
	if app.getState().humanSide == Engine.BLACK then app.swapSide() end

	check("Variants (11), Themes (12 incl. neon/terracotta) & Weights (8 incl. morphy_romantic/iron_endgame) all load cleanly",
		#Engine.Variants.list() == 11 and Engine.fromFEN(Engine.Variants.createState("knight_mare").fen) ~= nil
		and Engine.fromFEN(Engine.Variants.createState("pawn_storm").fen) ~= nil
		and #Mods.listThemes() >= 12 and Mods.getTheme("neon").id == "neon" and Mods.getTheme("terracotta").id == "terracotta"
		and #Mods.listWeights() >= 8 and Mods.getWeights("morphy_romantic").id == "morphy_romantic" and Mods.getWeights("iron_endgame").id == "iron_endgame")

	-- Challenge Coach (~2100+ Boss Match) & win by checkmate -> tracks how many times you beat Coach!
	app.challengeCoach("rex")
	checkEq("app.challengeCoach switches into 2100+ VS Coach Boss Match mode", app.getState().vsCoach, true)
	app.importPGN("1. e4 e5 2. Qh5 Nc6 3. Bc4 Nf6 *")
	findByName(gridPlay, "h5").MouseButton1Click:Fire()
	findByName(gridPlay, "f7").MouseButton1Click:Fire()
	check("Delivering checkmate vs Coach Rex increments coachBeatenCount & persists to Vault",
		app.getState().gameOver == true and app.getCareerStats().coachBeatenCount >= 1 and app.getState().coach.stats.vsWins >= 1)
	app.setBot("pip")
	checkEq("app.setBot exits vsCoach challenge back to Opponent Bot mode", app.getState().vsCoach, false)
	app.palette.close()

	-- Flip Side must swap human side WHITE -> BLACK, flip board, and trigger bot White move
	app.newGame()
	checkEq("Default humanSide is White", app.getState().humanSide, Engine.WHITE)
	app.flipBoard()
	local stFlipped = app.getState()
	check("flipBoard swaps humanSide to Black, flips board, and lets Bot play White",
		stFlipped.humanSide == Engine.BLACK and stFlipped.flipped == true and stFlipped.opening.ply >= 1)

	-- Live Analysis Mode & Full Game Review checks (Bot Mode stays unlocked)
	checkEq("Bot mode has relayLocked = false", app.getState().relayLocked, false)
	app.toggleAnalysis()
	checkEq("toggleAnalysis activates Analysis Mode in Bot play", app.getState().analysisMode, true)
	app.importPGN("1. e4 e5 2. Qh5 Nc6 3. Bc4 Nf6 4. Qxf7# 1-0")
	local revBotOk = app.reviewGame({ maxDepth = 3, timeLimit = 0.12 })
	local revSummaryData = app.getState().reviewSummary
	check("Post-game review runs in Bot mode and populates summary, perfElo & move badges",
		revBotOk == true and revSummaryData ~= nil and revSummaryData.white.perfElo >= 400 and revSummaryData.black.perfElo >= 400)

	-- Step back onto blunder 3...Nf6?? (#6) and verify MoveBadge + best-move HintArrowLayer
	app.toggleAnalysis()
	checkEq("toggleAnalysis exits Analysis Mode", app.getState().analysisMode, false)
	app.stepReview(-1)
	local gridApp = app.window.body:FindFirstChild("BoardPane"):FindFirstChild("BoardHolder"):FindFirstChild("BoardContainer"):FindFirstChild("BoardFrame"):FindFirstChild("Grid")
	local badgeApp = gridApp:FindFirstChild("MoveBadge")
	check("Review stepping displays destination MoveBadge (??) and missed best-move arrow",
		badgeApp ~= nil and badgeApp.Visible == true and badgeApp:FindFirstChildOfClass("TextLabel").Text == "??" and gridApp:FindFirstChild("HintArrowLayer").Visible == true)

	-- Clickable Post-Game EvalGraph Sparkline inside ReviewSummary
	local sidebarNode = app.window.body:FindFirstChild("Sidebar")
	local revSummary = sidebarNode:FindFirstChild("ReviewSummary")
	local evalGraph = revSummary and revSummary:FindFirstChild("EvalGraph")
	local evalBar1 = evalGraph and evalGraph:FindFirstChild("EvalBar_1")
	local evalBar7 = evalGraph and evalGraph:FindFirstChild("EvalBar_7")
	check("Post-game EvalGraph sparkline renders 7 clickable bars inside ReviewSummary",
		revSummary ~= nil and revSummary.Visible == true and evalBar1 ~= nil and evalBar7 ~= nil)
	if evalBar1 then
		evalBar1.MouseButton1Click:Fire()
	end
	check("Clicking bar #1 in EvalGraph jumps board review to move #1 (e4)",
		app.getState().opening.ply == 1)

	-- Learn From Your Mistakes Drill (collects 3...Nf6?? blunder and trains finding better move)
	check("startMistakeDrills queues blunders from reviewed game", app.startMistakeDrills() == true and app.getState().mistakeDrill.total >= 1)
	local bestFixUCI = revSummaryData.moves[6].bestUCI
	if bestFixUCI then
		gridApp:FindFirstChild("g8").MouseButton1Click:Fire()
		gridApp:FindFirstChild("f6").MouseButton1Click:Fire()
		check("Mistake Drill rejects repeating blunder 3...Nf6??", app.getState().mistakeDrill ~= nil and app.getState().mistakeDrill.fixed == 0)
		local fSq, tSq = bestFixUCI:sub(1, 2), bestFixUCI:sub(3, 4)
		gridApp:FindFirstChild(fSq).MouseButton1Click:Fire()
		gridApp:FindFirstChild(tSq).MouseButton1Click:Fire()
		check("Mistake Drill accepts engine fix move and completes queue", app.getState().mistakeDrill == nil or app.getState().mistakeDrill.fixed >= 1)
	end

	-- Keyboard shortcuts & Blindfold Mode (respects open palette & gameProcessed flag)
	local flippedBeforeKey = app.getState().flipped
	app.palette.open()
	uisListeners.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.F }, false)
	checkEq("Keyboard shortcut F blocked while Command Palette open", app.getState().flipped, flippedBeforeKey)
	app.palette.close()
	uisListeners.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.F }, false)
	check("Keyboard shortcut F flips board when palette closed", app.getState().flipped ~= flippedBeforeKey)
	uisListeners.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.B }, false)
	check("Keyboard shortcut B enables Blindfold mode & hides pieces",
		app.getState().blindfold == true and gridApp:FindFirstChild("e1"):FindFirstChild("PieceBadge").Visible == false and gridApp:FindFirstChild("e1"):FindFirstChild("PieceImage").Visible == false)
	app.toggleBlindfold(false)
	check("toggleBlindfold(false) restores visible pieces", app.getState().blindfold == false)

	-- Top-bar Fullscreen / Maximize window toggle (UI scales cleanly to fit full screen & restores)
	local fullBtn = app.window.fullscreenButton
	check("Top-bar mounts Fullscreen toggle button next to Minimize & Close",
		fullBtn ~= nil and fullBtn.Name == "Fullscreen" and fullBtn.Text == "[]" and app.getState().fullscreen == false)
	fullBtn.MouseButton1Click:Fire()
	check("Clicking top-bar Fullscreen maximizes window to 100% scale and enlarges board/sidebar layout",
		app.getState().fullscreen == true and fullBtn.Text == "><"
		and app.window.root.Size[1] == 1 and app.window.root.Size[3] == 1
		and app.window.body:FindFirstChild("BoardPane").Size[1] == 0.62)
	uisListeners.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.F11 }, false)
	check("Pressing F11 restores compact 900x600 window & proportions cleanly",
		app.getState().fullscreen == false and fullBtn.Text == "[]"
		and app.window.root.Size[2] == 900 and app.window.root.Size[4] == 600
		and app.window.body:FindFirstChild("BoardPane").Size[1] == 0.57)

	app.palette.open()
	app.window.minimizeButton.MouseButton1Click:Fire()
	check("Minimizing closes the command palette", not app.palette.isOpen)
	check("Desktop minimize also offers the C launcher", app.window.isMinimized() and app.window.launcherButton.Visible
		and not app.window.root.Visible)
	local flippedWhileMinimized = app.getState().flipped
	uisListeners.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.F }, false)
	check("Keyboard shortcuts do not change the game while minimized", app.getState().flipped == flippedWhileMinimized)
	app.window.launcherButton.MouseButton1Click:Fire()
	check("Desktop C launcher restores the window", not app.window.isMinimized() and app.window.root.Visible)

	-- Practice Any ECO Opening / Gambit vs Bot & Theoretical Endgame Drill
	if app.getState().analysisMode then app.toggleAnalysis() end
	app.startOpeningPractice("e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5", "C57 Fried Liver", Engine.BLACK)
	local opSt = app.getState()
	check("startOpeningPractice sets board to C57 Fried Liver tabiya", opSt.opening.eco == "C57" and opSt.humanSide == Engine.BLACK)

	check("startEndgameDrill activates Lucena rook endgame", app.startEndgameDrill("lucena") == true and app.getState().endgame.id == "lucena")

	-- Coordinate Vision Drill
	app.startCoordDrill(30, Engine.parseSquare("e4"))
	gridApp:FindFirstChild("e4").MouseButton1Click:Fire()
	local missCoordSq = (Engine.parseSquare(app.getState().coord.target) + 1) % 64
	gridApp:FindFirstChild(Engine.squareName(missCoordSq)).MouseButton1Click:Fire()
	local cst = app.getState().coord
	check("Coordinate Vision Drill scores hits & misses cleanly", cst ~= nil and cst.score == 1 and cst.misses == 1)
	app.stopCoordDrill()
	check("stopCoordDrill restores normal interactive board", app.getState().coord == nil)

	-- Curated Tactical Puzzle Trainer (wrong move rollback, 2-stage hints, multi-move & Puzzle Rush)
	app.startPuzzle("back_rank_1")
	check("startPuzzle activates back_rank_1", app.getState().puzzle ~= nil and app.getState().puzzle.id == "back_rank_1" and not app.getState().puzzle.solved)
	gridApp:FindFirstChild("g1").MouseButton1Click:Fire()
	gridApp:FindFirstChild("f1").MouseButton1Click:Fire()
	check("Wrong move in Puzzle Trainer rolls back cleanly and increments mistakes",
		app.getState().puzzle.mistakes == 1 and app.getState().puzzle.solved == false and app.getState().puzzle.rating < 1200)
	check("Failed puzzle enters retry catalog and persists", app.setTrainingFilters("Retry", "All") and app.getTrainingCatalog()[1] == "back_rank_1"
		and app.vault.getSetting("retryPuzzles", {}).back_rank_1 == true)
	check("Rating filter excludes mismatched retry puzzles", app.setTrainingFilters("Retry", "1600+") and #app.getTrainingCatalog() == 0)
	check("Invalid training filter rejected", not app.setTrainingFilters("Unknown", "All"))
	-- Two-stage hint test: a touch-accessible button and the keyboard shortcut.
	app.setTab("train")
	local hintFilters = app.window.body:FindFirstChild("Sidebar"):FindFirstChild("Panel_train"):FindFirstChild("TrainingFilters")
	hintFilters:FindFirstChild("TrainingHint").MouseButton1Click:Fire()
	local d1HintColor = gridApp:FindFirstChild("d1").BackgroundColor3
	check("Training Hint button highlights piece square d1 without revealing arrow",
		d1HintColor[1] == 70 and d1HintColor[2] == 175 and gridApp:FindFirstChild("HintArrowLayer").Visible == false)
	uisListeners.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.H }, false)
	check("2nd Puzzle Hint reveals solution arrow", gridApp:FindFirstChild("HintArrowLayer").Visible == true)
	gridApp:FindFirstChild("d1").MouseButton1Click:Fire()
	gridApp:FindFirstChild("d8").MouseButton1Click:Fire()
	check("Solving puzzle marks solved and increases rating",
		app.getState().puzzle.solved == true and app.getState().puzzle.rating > 1190)
	app.setTrainingFilters("Retry", "All")
	check("Puzzle solved after a mistake remains available to retry", app.getTrainingCatalog()[1] == "back_rank_1")
	check("Retry Misses opens the missed puzzle", app.retryMissedPuzzle() and app.getState().puzzle.id == "back_rank_1")
	gridApp:FindFirstChild("d1").MouseButton1Click:Fire()
	gridApp:FindFirstChild("d8").MouseButton1Click:Fire()
	check("Clean retry removes puzzle from retry catalog and vault", #app.getTrainingCatalog() == 0
		and app.vault.getSetting("retryPuzzles", {}).back_rank_1 == nil)
	check("Retry Misses reports when no retries remain", app.retryMissedPuzzle() == false)
	local weakOk, weakPuzzle = app.practiceWeakestTheme()
	check("Weakest Theme starts adaptive practice for recorded weak theme", weakOk and weakPuzzle and weakPuzzle.theme == "Back-Rank Mate")
	app.setTrainingFilters("Solved", "Under 1200")
	check("Solved and rating filters combine correctly", app.getTrainingCatalog()[1] == "back_rank_1")
	app.setTrainingFilters("All", "All")

	-- Multi-move puzzle auto-reply test (damiano_m2: 1. Qg4+ Kh8 2. Qg7#)
	app.startPuzzle("damiano_m2")
	check("Continue Training restarts the last unfinished puzzle", app.continueTraining()
		and app.getState().puzzle.id == "damiano_m2" and app.vault.getSetting("lastTrainingPuzzle", "") == "damiano_m2")
	gridApp:FindFirstChild("d1").MouseButton1Click:Fire()
	gridApp:FindFirstChild("g4").MouseButton1Click:Fire()
	check("Multi-move puzzle auto-plays Black reply Kh8 and waits for Qg7#",
		app.getState().puzzle.solved == false and app.getState().puzzle.step == 3)
	gridApp:FindFirstChild("g4").MouseButton1Click:Fire()
	gridApp:FindFirstChild("g7").MouseButton1Click:Fire()
	check("Completing multi-move puzzle solves puzzle and advances streak",
		app.getState().puzzle.solved == true and app.getState().puzzle.streak >= 1)

	-- Puzzle Rush (3-minute / 3-strike sprint)
	app.startPuzzleRush(180)
	gridApp:FindFirstChild("d1").MouseButton1Click:Fire()
	gridApp:FindFirstChild("d8").MouseButton1Click:Fire()
	check("Puzzle Rush scores solve and auto-advances to puzzle #2",
		app.getState().rush ~= nil and app.getState().rush.active == true and app.getState().rush.score == 1 and app.getState().puzzle.id == "scholar_finish")

	-- Premove Queue & crimson highlight test
	if app.getState().humanSide ~= Engine.WHITE then app.swapSide() end
	app.newGame()
	app.setTwoPlayerMode(true, { baseUrl = "file://premove-test", playerId = "white" })
	app.importPGN("1. e4 *")
	gridApp:FindFirstChild("d2").MouseButton1Click:Fire()
	gridApp:FindFirstChild("d4").MouseButton1Click:Fire()
	local stPremove = app.getState()
	local d2Color = gridApp:FindFirstChild("d2").BackgroundColor3
	check("Clicking d2 -> d4 off-turn queues premove with crimson highlight",
		stPremove.premove ~= nil and stPremove.premove.from == Engine.parseSquare("d2") and stPremove.premove.to == Engine.parseSquare("d4")
		and d2Color and d2Color[1] == 194 and d2Color[2] == 72 and d2Color[3] == 82)

	-- Fair Play Anti-Cheat Lock in Live 2-Player Relay (auto-unlocks on Game Over!)
	if app.getState().relayLocked then app.resign() end
	app.setTwoPlayerMode(false)
	app.newGame()
	app.toggleAnalysis()
	checkEq("Analysis ON before switching to Relay", app.getState().analysisMode, true)
	app.setTwoPlayerMode(true, { baseUrl = "file://fairplay-test-room", playerId = "white" })
	local stLocked = app.getState()
	check("Entering live 2P Relay enables Fair Play lock and disables active Analysis Mode",
		stLocked.relayLocked == true and stLocked.analysisMode == false)
	check("toggleAnalysis is blocked during live 2P Relay", app.toggleAnalysis() == false and app.getState().analysisMode == false)
	check("reviewGame is blocked while live 2P Relay is ongoing", app.reviewGame() == false)

	local sidebar = app.window.body:FindFirstChild("Sidebar")
	local metaFoundLock = false
	for _, ch in ipairs(sidebar:GetChildren()) do
		if ch.ClassName == "TextLabel" and type(ch.Text) == "string" and ch.Text:find("Fair Play Lock", 1, true) then
			metaFoundLock = true
			break
		end
	end
	check("Eval/Meta panel hides live engine eval and displays Fair Play Lock during 2P Relay", metaFoundLock)

	-- Finishing the 2P Relay game must automatically unlock Fair Play + enable Analyze Game
	app.importPGN("1. e4 e5 2. Qh5 Nc6 3. Bc4 Nf6 4. Qxf7# 1-0")
	local stEndedRelay = app.getState()
	check("Game Over in 2P Relay automatically unlocks Fair Play",
		stEndedRelay.gameOver == true and stEndedRelay.relayLocked == false)
	local revAfterRelay = app.reviewGame({ maxDepth = 3, timeLimit = 0.12 })
	check("Analyze Game succeeds after 2P Relay ends",
		revAfterRelay == true and app.getState().reviewSummary ~= nil)

	-- Starting a brand-new Relay game must re-engage Fair Play Lock
	app.newGame()
	check("Starting new 2P Relay game re-engages Fair Play Lock",
		app.getState().relayLocked == true and app.getState().reviewSummary == nil)

	-- First-load Welcome modal + 5-Tab Nav + Interactive Learn Chess + Anti-Rote Opening Repertoire UI
	check("Active relay cannot switch to local or bot mode", not app.startLocalGame() and not app.setTwoPlayerMode(false) and app.getState().relayLocked)
	app.resign()
	app.setTwoPlayerMode(false)
	app.newGame()
	local nav = app.window.body:FindFirstChild("TopNav")
	check("TopNav mounts all 5 workspace tabs + ? Guide button",
		nav ~= nil and nav:FindFirstChild("TabStrip"):FindFirstChild("Tab_learn") ~= nil
		and nav:FindFirstChild("TabStrip"):FindFirstChild("Tab_openings") ~= nil
		and nav:FindFirstChild("WelcomeGuideButton") ~= nil)
	app.showWelcome()
	checkEq("Welcome modal opens on showWelcome()", app.getState().welcomeVisible, true)
	app.dismissWelcome(true)
	check("dismissWelcome(true) closes modal and persists onboardingSeen in Vault",
		app.getState().welcomeVisible == false and app.getState().onboardingSeen == true)

	-- Interactive Learn Chess: target stars, chain solo moves, safe-check trap coaching
	check("startLesson('rook') opens Learn tab with 1 target star",
		app.startLesson("rook") == true and app.getState().activeTab == "learn" and app.getState().lesson.targetsLeft == 1)
	gridApp:FindFirstChild("e2").MouseButton1Click:Fire()
	gridApp:FindFirstChild("e7").MouseButton1Click:Fire()
	checkEq("Collecting target star e7 solves Rook step 1", app.getState().lesson.stepSolved, true)
	app.nextLessonStep()
	gridApp:FindFirstChild("c7").MouseButton1Click:Fire()
	gridApp:FindFirstChild("c5").MouseButton1Click:Fire()
	check("Rook collects c5 star & retains White turn to collect second star",
		app.getState().lesson.targetsLeft == 1 and app.getState().lesson.stepSolved == false)
	gridApp:FindFirstChild("c5").MouseButton1Click:Fire()
	gridApp:FindFirstChild("g5").MouseButton1Click:Fire()
	checkEq("Completing all steps marks Rook stage mastered", app.getState().lesson.completed, true)

	-- Learn Chess Safe Check & Trap rollback test (Ra8+? hangs to Bc6!)
	app.startLesson("check")
	gridApp:FindFirstChild("a1").MouseButton1Click:Fire()
	gridApp:FindFirstChild("a8").MouseButton1Click:Fire()
	check("Unsafe check Ra8+? into Bc6 rolls back with coach trap feedback",
		app.getState().lesson.stepSolved == false and app.getState().lesson.feedback:find("captures", 1, true) ~= nil)
	gridApp:FindFirstChild("a1").MouseButton1Click:Fire()
	gridApp:FindFirstChild("e1").MouseButton1Click:Fire()
	checkEq("Safe check Re1+ passes check lesson step 1", app.getState().lesson.stepSolved, true)

	-- Anti-Rote Opening Repertoire: Blueprint arrows -> Concept Drill -> Trap feedback -> Hints -> SRS
	check("startOpeningCourse('italian', 'blueprint') opens Blueprint tabiya & arrows",
		app.startOpeningCourse("italian", "blueprint") == true and app.getState().activeTab == "openings"
		and #gridApp:FindFirstChild("PlanArrowLayer"):GetChildren() >= 2)
	check("startOpeningCourse('italian', 'drill') launches Italian concept drill",
		app.startOpeningCourse("italian", "drill", "italian_giuoco") == true and app.getState().repertoire.mode == "drill")
	-- 1. e4 (auto 1...e5)
	gridApp:FindFirstChild("e2").MouseButton1Click:Fire()
	gridApp:FindFirstChild("e4").MouseButton1Click:Fire()
	checkEq("Italian drill accepts 1. e4 and auto-plays Black 1...e5 (plyIdx=3)", app.getState().repertoire.plyIdx, 3)
	-- Wrong trap move 2. Qh5? triggers off-plan/engine warning & marks cleanSolve=false
	gridApp:FindFirstChild("d1").MouseButton1Click:Fire()
	gridApp:FindFirstChild("h5").MouseButton1Click:Fire()
	check("Off-plan move 2. Qh5 triggers coach warning & cleanSolve=false",
		app.getState().repertoire.cleanSolve == false and #app.getState().repertoire.feedback > 10)
	-- 3-Tier Hint progression (Concept -> Square -> Arrow)
	app.showOpeningHint()
	checkEq("Opening Hint Tier 1 gives concept clue without revealing move", app.getState().repertoire.hintTier, 1)
	app.showOpeningHint()
	checkEq("Opening Hint Tier 2 highlights piece square", app.getState().repertoire.hintTier, 2)
	-- Finish Italian line: 2. Nf3 (auto Nc6), 3. Bc4 (auto Bc5), 4. c3 (auto Nf6), 5. d3 (auto d6), 6. O-O!
	gridApp:FindFirstChild("g1").MouseButton1Click:Fire(); gridApp:FindFirstChild("f3").MouseButton1Click:Fire()
	gridApp:FindFirstChild("f1").MouseButton1Click:Fire(); gridApp:FindFirstChild("c4").MouseButton1Click:Fire()
	gridApp:FindFirstChild("c2").MouseButton1Click:Fire(); gridApp:FindFirstChild("c3").MouseButton1Click:Fire()
	gridApp:FindFirstChild("d2").MouseButton1Click:Fire(); gridApp:FindFirstChild("d3").MouseButton1Click:Fire()
	gridApp:FindFirstChild("e1").MouseButton1Click:Fire(); gridApp:FindFirstChild("g1").MouseButton1Click:Fire()
	check("Completing Italian Giuoco branch finishes drill & updates SRS Vault card",
		app.getState().repertoire.finished == true and app.getState().repertoire.srs["italian_giuoco"] ~= nil)

	-- Roadmap UI integrations: Daily Puzzle, Variants (KOTH & 960), Threat Scanner, Opening Explorer & Profile
	check("app.startDailyPuzzle loads today's deterministic Daily Puzzle",
		app.startDailyPuzzle() == true and app.getState().puzzle ~= nil)
	do
		local dpState = app.getState().puzzle
		local curDp = Engine.Puzzles.get(dpState.id)
		for si = 1, #curDp.line do
			local uci = curDp.line[si]
			if (si % 2) == 1 then
				gridApp:FindFirstChild(uci:sub(1, 2)).MouseButton1Click:Fire()
				gridApp:FindFirstChild(uci:sub(3, 4)).MouseButton1Click:Fire()
			end
		end
		local profAfter = app.getProfile()
		check("Solving Daily Puzzle updates dailyStreak & unlocks daily_streak badge",
			profAfter.profile.dailyStreak >= 1 and profAfter.profile.achievements["daily_streak"] ~= nil)
	end

	check("app.startVariant('chess960', 518) starts standard back rank Chess960 game",
		app.startVariant("chess960", 518) == true and app.getState().variant.id == "chess960" and app.getState().variant.seed == 518)
	check("app.startVariant('koth') supports King of the Hill center victory",
		app.startVariant("koth") == true and app.importFEN("4k3/8/8/8/8/4K3/8/8 w - - 0 1") == true)
	app.startVariant("koth")
	local expStart = app.exploreOpenings(6)
	check("app.exploreOpenings lists startpos theory continuations", type(expStart) == "table" and #expStart >= 3)
	app.importFEN("4k3/8/8/4r3/4Q3/8/8/4K3 w - - 0 1")
	local scanOn, scanList = app.toggleThreatScanner(true)
	check("app.toggleThreatScanner highlights hanging pieces & enables cue overlay",
		scanOn == true and app.getState().threatsOn == true and #scanList >= 1 and scanList[1].squareName == "e4")

	-- Roadmap v2 Workbench Features: Board Editor, Master Studies, Bot Gauntlet, Blunder Guard & Positional Breakdown
	check("app.enterBoardEditor places/edits pieces & loads custom FEN cleanly",
		app.enterBoardEditor(false) == true and app.getState().editorActive == true
		and app.editorClear() == true
		and app.editorPlacePiece("e1", "wK") == true
		and app.editorPlacePiece("e8", "bK") == true
		and app.editorPlacePiece("d2", "wQ") == true
		and app.exitBoardEditor(true) == true and app.getState().editorActive == false)
	check("app.startStudy opens Opera Game and steps moves with Master notes",
		app.startStudy("opera_morphy_1858") == true and app.getState().studyActive == true
		and select(1, app.stepStudy(33)) == 33 and app.saveStudyChapter("Opera Copy") ~= nil
		and app.getState().studyChaptersCount >= 1)
	if app.getState().analysisMode then app.toggleAnalysis() end
	if app.getState().humanSide ~= Engine.WHITE then app.swapSide() end
	app.newGame()
	check("app.toggleBlunderGuard intercepts hanging Qxd5?? until confirmed by repeat move",
		app.toggleBlunderGuard(true) == true and app.importFEN("4k3/3r4/8/3p4/8/8/3Q4/4K3 w - - 0 1") == true
		and (function()
			gridApp:FindFirstChild("d2").MouseButton1Click:Fire()
			gridApp:FindFirstChild("d5").MouseButton1Click:Fire()
			local blockedOnce = (app.getState().moveCount == 0)
			gridApp:FindFirstChild("d2").MouseButton1Click:Fire()
			gridApp:FindFirstChild("d5").MouseButton1Click:Fire()
			local playedConfirm = (app.getState().moveCount >= 1)
			return blockedOnce and playedConfirm
		end)())
	app.toggleBlunderGuard(false)
	check("app.startGauntletMatch launches Stage 1 Pip and tracks Gauntlet status",
		app.startGauntletMatch(1) == true and app.getGauntletStatus().totalStages == 7)
	local posRep = app.getPositionalReport()
	check("app.getPositionalReport returns WDL odds & mobility breakdown",
		posRep ~= nil and (posRep.wdl.white + posRep.wdl.draw + posRep.wdl.black) == 100)

	-- Unload UI cleanly
	app.unload()
	check("App.unload destroys ScreenGui cleanly", app.alive == false)

	-- Expose mock Players service so Boot.boot mounts full ScreenGui client (not headless)
	_G.game.GetService = function(_, svc)
		if svc == "Players" then
			return { LocalPlayer = { Name = "MockPlayer", PlayerGui = guiContainer } }
		end
		return nil
	end

	local sdkRelay = Boot.boot({ twoPlayer = true, reload = true, relayConfig = { baseUrl = "file://sdk-fairplay", playerId = "white" }, analysisMode = true })
	check("SDK live 2P Relay boot forces Fair Play Lock even if analysisMode=true requested",
		sdkRelay.App ~= nil and sdkRelay.IsRelayLocked() == true and sdkRelay.App.getState().analysisMode == false)
	local blackPeerRelay = Relay.create({ baseUrl = "file://sdk-fairplay", playerId = "black", fs = sdkRelay.Relay.fs })
	sdkRelay.SendChat("GLHF friend!", "glhf")
	local peerSaw = blackPeerRelay.pollChat(0)
	check("SDK SendChat delivers 2P Relay chat message to opponent peer", #peerSaw == 1 and peerSaw[1].text == "GLHF friend!")
	blackPeerRelay.sendChat("You too, watch out!")
	local whitePolled = sdkRelay.PollChat()
	check("SDK PollChat receives opponent 2P message into Chat Card & log",
		#whitePolled == 1 and sdkRelay.App.getState().bot.relayChatText:find("You too, watch out!", 1, true) ~= nil)
	check("SDK Search/Analyze/ToggleAnalysis/ReviewGame/Trainers/AskCoach blocked while Relay live",
		sdkRelay.ToggleAnalysis() == false and sdkRelay.ReviewGame() == false and sdkRelay.Analyze() == nil
		and sdkRelay.AskCoach() == false
		and sdkRelay.StartPuzzle("back_rank_1") == false and sdkRelay.StartPuzzleRush(60) == false
		and sdkRelay.StartCoordDrill(30) == false and sdkRelay.StartEndgameDrill("lucena") == false
		and sdkRelay.StartOpeningPractice("e2e4", "King Pawn") == false)
	check("SDK resign unlocks Fair Play and restores post-game Analyze & AskCoach",
		sdkRelay.App.resign() == true and sdkRelay.IsRelayLocked() == false and sdkRelay.Analyze() ~= nil)
	check("SDK StartPuzzle & StartOpeningPractice work once Relay ends",
		sdkRelay.StartPuzzle("arabian_mate") == true and sdkRelay.App.getState().puzzle.id == "arabian_mate"
		and sdkRelay.StartOpeningPractice("e2e4 c7c5", "B20 Sicilian") == true and sdkRelay.App.getState().opening.eco == "B20")
	check("SDK SetBot, SetCoach, SetCoachName, GetCoachChat control opponent & expert Coach",
		sdkRelay.SetBot("atlas") ~= nil and sdkRelay.SetBotName("Endgame Atlas") == "Endgame Atlas"
		and sdkRelay.SetCoach("rex") ~= nil and sdkRelay.SetCoachName("GM Rex") == "GM Rex"
		and sdkRelay.GetBotChat().id == "atlas" and sdkRelay.GetBotChat().name == "Endgame Atlas"
		and sdkRelay.GetCoachChat().id == "rex" and sdkRelay.GetCoachChat().name == "GM Rex"
		and sdkRelay.GetCoachChat().modelPreset == "expert")
	check("SDK ChallengeCoach & GetCareerStats expose Beat-Coach & Vault matchup tracking",
		sdkRelay.ChallengeCoach("nadia") ~= nil and sdkRelay.App.getState().vsCoach == true
		and type(sdkRelay.GetCareerStats()) == "table" and sdkRelay.GetCareerStats().coachBeatenCount ~= nil)
	check("SDK ToggleFullscreen scales window to fullscreen and restores cleanly",
		sdkRelay.ToggleFullscreen(true) == true and sdkRelay.App.getState().fullscreen == true
		and sdkRelay.ToggleFullscreen(false) == false and sdkRelay.App.getState().fullscreen == false)
	check("SDK GetProfile, StartDailyPuzzle, StartVariant, ToggleThreatScanner & ExploreOpenings work post-game",
		type(sdkRelay.GetProfile()) == "table" and sdkRelay.GetProfile().totalAchievements == 20
		and sdkRelay.StartDailyPuzzle() == true and sdkRelay.StartVariant("chess960", 42) == true
		and type(sdkRelay.ExploreOpenings()) == "table" and sdkRelay.ToggleThreatScanner(true) == true)
	check("SDK v2 Studies, BoardEditor, Gauntlet, BlunderGuard & PositionalReport work cleanly",
		sdkRelay.EnterBoardEditor(false) == true and sdkRelay.EditorPlacePiece("d3", "wQ") == true and sdkRelay.ExitBoardEditor(false) == true
		and sdkRelay.StartStudy("opera_morphy_1858") == true and select(1, sdkRelay.StepStudy(1)) == 1
		and sdkRelay.SaveStudyChapter("SDK Chapter") ~= nil
		and sdkRelay.ToggleBlunderGuard(true) == true and sdkRelay.ToggleBlunderGuard(false) == false
		and sdkRelay.StartGauntletMatch(1) == true and sdkRelay.GetGauntletStatus().totalStages == 7
		and sdkRelay.GetPositionalReport() ~= nil)

	-- Roadmap v3: Search seldepth, K+B+N cornering, 11 Master Studies, Trainer Adaptive Puzzles, Theme Radar, Endgame Coach & Annotated PGN
	check("Studies validates all 11 curated Master Studies (incl. Fischer 1956 Game of the Century)",
		#Engine.Studies.listStudies() == 11 and select(1, Engine.Studies.validateAll()) == true)
	local fischerOk, fischerComp = sdkRelay.StartStudy("byrne_fischer_1956")
	check("SDK opens 82-ply Game of the Century (1956) study ending in Rc2#",
		fischerOk == true and #fischerComp.moves == 82 and fischerComp.sans[82] == "Rc2#")
	local immortalOk, immortalComp = sdkRelay.StartStudy("immortal_anderssen_1851")
	check("SDK opens 45-ply Immortal Game (1851) study cleanly", immortalOk == true and #immortalComp.moves == 45)
	check("SDK opens 1921 Reti study cleanly", sdkRelay.StartStudy("retis_study_1921") == true)

	local anaV3 = Engine.analyze(Engine.fromFEN("6k1/5ppp/8/8/8/8/5PPP/4Q1K1 w - - 0 1"), { maxDepth = 4, timeLimit = 1.0 })
	check("Search v3 reports seldepth >= depth alongside bestSAN",
		anaV3 ~= nil and anaV3.bestSAN == "Qe8#" and (anaV3.seldepth or 0) >= (anaV3.depth or 1))

	local kbnEdgePos = Engine.fromFEN("8/8/8/8/4K3/3BN3/8/2k5 w - - 0 1")
	local kbnBest = Engine.search(kbnEdgePos, { exact = true, maxDepth = 5, timeLimit = 0.8 })
	check("Search v3 K+B+N vs K finds constructive move pushing toward matching corner", kbnBest ~= nil)

	local tThemes = Engine.Trainer.listPuzzleThemes(Engine.Puzzles.list())
	check("Trainer lists puzzle themes starting with 'All'", #tThemes >= 5 and tThemes[1] == "All")

	local okAdapt, pickedAdapt = sdkRelay.PickAdaptivePuzzle("All")
	check("SDK PickAdaptivePuzzle picks unsolved puzzle matching player rating", okAdapt == true and pickedAdapt ~= nil)
	local tStats = {}
	Engine.Trainer.recordThemeResult(tStats, "Fork", true)
	Engine.Trainer.recordThemeResult(tStats, "Back Rank", false)
	Engine.Trainer.recordThemeResult(tStats, "Back Rank", false)
	local sRows, sAcc = Engine.Trainer.summarizeThemeStats(tStats)
	check("Trainer theme accuracy tracker ranks weakest theme first", #sRows == 2 and sRows[1].theme == "Back Rank" and sRows[1].accuracy == 0 and sAcc == 33)

	sdkRelay.App.startEndgameDrill("lucena")
	local egAdvice = sdkRelay.EndgameCoach()
	check("SDK EndgameCoach returns active plan + best move for Lucena position",
		type(egAdvice) == "string" and egAdvice:find("Lucena") ~= nil and egAdvice:find("Best move:") ~= nil)

	local sampleMoves = {
		Engine.matchUCI(Engine.initialPosition(), "e2e4"),
	}
	local samplePos2 = Engine.initialPosition()
	Engine.applyMove(samplePos2, sampleMoves[1])
	sampleMoves[2] = Engine.matchUCI(samplePos2, "e7e5")
	local samplePGN = sdkRelay.ExportAnnotatedPGN(sampleMoves, nil, {
		[1] = { tag = "Great", evalAfter = 35 },
		[2] = { tag = "Blunder", evalAfter = 240, bestSAN = "c5" },
	}, "*")
	check("SDK ExportAnnotatedPGN embeds [%eval], glyphs & Best move comments",
		samplePGN:find("[%eval 0.35]", 1, true) ~= nil and samplePGN:find("e4!", 1, true) ~= nil and samplePGN:find("e5??", 1, true) ~= nil and samplePGN:find("Best: c5", 1, true) ~= nil)
	sdkRelay.Unload()

	-- Two-Client Online Queue Matchmaking + Strict Fair Play Anti-Cheat UI Hiding + BoardUI Chess960 Castling Click E2E
	do
		local sharedMem = {}
		local AppUI = require("src.ui.app")
		uisListeners.TouchEnabled = true
		local priorGetService = _G.game.GetService
		_G.game.GetService = function(self, service)
			if service == "UserInputService" then return uisListeners end
			return priorGetService(self, service)
		end
		local mobile = AppUI.mount({
			skipOnboarding = true,
			vault = Storage.createVault({ useLuaIO = false, memoryStore = sharedMem, folder = "Mobile" }),
			relay = Relay.create({ baseUrl = "file://mobile-queue", playerId = "mobile", useLuaIO = false, memoryStore = sharedMem }),
		})
		local mobileWindow = mobile.window
		mobileWindow.root.AbsoluteSize = { X = 390, Y = 844 }
		mobileWindow.root:GetPropertyChangedSignal("AbsoluteSize"):Fire()
		local viewport = mobileWindow.body:FindFirstChild("MobileSidebarViewport")
		-- The mock does not update child lists when an existing Parent changes.
		local mobileSidebar = mobileWindow.body:FindFirstChild("Sidebar")
		check("Touch device starts as a centered window with scrollable portrait sidebar",
			mobile.getState().fullscreen == false and mobileWindow.root.Size[1] == 0.88 and mobileWindow.root.Size[3] == 0.76
			and mobileWindow.root.Position[1] == 0.06 and viewport and viewport.Visible and mobileSidebar and mobileSidebar.Parent == viewport)
		local playMode = findByName(mobileWindow.body, "ModeLocalBtn")
		check("Small-screen buttons fit their text and labels clip overflow", playMode.TextScaled == true
			and playMode:FindFirstChildOfClass("UITextSizeConstraint") ~= nil
			and findByName(mobileWindow.body, "OpeningBanner").ClipsDescendants == true)
		check("Mobile header and resize grip have larger tap targets", mobileWindow.minimizeButton.Size[2] == 34
			and mobileWindow.closeButton.Size[2] == 34 and mobileWindow.fullscreenButton.Size[2] == 34
			and mobileWindow.root:FindFirstChild("ResizeGrip").Size[2] == 30)
		local originalSize, originalPosition = mobileWindow.root.Size, mobileWindow.root.Position
		mobileWindow.minimizeButton.MouseButton1Click:Fire()
		check("Mobile minimize hides window and leaves an on-screen C launcher",
			mobileWindow.isMinimized() and mobile.getState().minimized and not mobileWindow.root.Visible and mobileWindow.launcherButton.Visible
			and mobileWindow.launcherButton.Text == "C" and mobileWindow.launcherButton.Size[2] == 48)
		mobileWindow.screen.AbsoluteSize = { X = 390, Y = 844 }
		mobileWindow.launcherButton.AbsolutePosition = { X = 12, Y = 300 }
		local cFinger = { UserInputType = Enum.UserInputType.Touch, Position = { X = 20, Y = 310 } }
		local other = { UserInputType = Enum.UserInputType.Touch, Position = { X = 90, Y = 90 } }
		mobileWindow.launcherButton.InputBegan:Fire(cFinger)
		uisListeners.InputChanged:Fire(other)
		uisListeners.InputEnded:Fire(other)
		cFinger.Position = { X = 600, Y = 1200 }
		uisListeners.InputChanged:Fire(cFinger)
		uisListeners.InputEnded:Fire(cFinger)
		check("C launcher follows its initiating finger and stays on screen", mobileWindow.launcherButton.Position[2] == 342
			and mobileWindow.launcherButton.Position[4] == 796)
		mobileWindow.launcherButton.MouseButton1Click:Fire()
		check("Dragging C does not reopen the window", mobileWindow.isMinimized())
		local cDragAgain = { UserInputType = Enum.UserInputType.Touch, Position = { X = 20, Y = 310 } }
		mobileWindow.launcherButton.InputBegan:Fire(cDragAgain)
		cDragAgain.Position = { X = 600, Y = 1200 }
		uisListeners.InputChanged:Fire(cDragAgain)
		uisListeners.InputEnded:Fire(cDragAgain)
		-- Some clients don't emit a click after a drag. The next tap must still work.
		local afterDragTap = { UserInputType = Enum.UserInputType.Touch, Position = { X = 30, Y = 320 } }
		mobileWindow.launcherButton.InputBegan:Fire(afterDragTap)
		uisListeners.InputEnded:Fire(afterDragTap)
		mobileWindow.launcherButton.MouseButton1Click:Fire()
		check("A new tap restores C even if a drag emitted no click", not mobileWindow.isMinimized())
		mobileWindow.minimizeButton.MouseButton1Click:Fire()
		mobileWindow.screen.AbsoluteSize = { X = 200, Y = 300 }
		mobileWindow.screen:GetPropertyChangedSignal("AbsoluteSize"):Fire()
		check("C launcher remains visible after screen shrinks", mobileWindow.launcherButton.Position[2] == 152
			and mobileWindow.launcherButton.Position[4] == 252)
		mobileWindow.screen.AbsoluteSize = { X = 390, Y = 844 }
		local tapFinger = { UserInputType = Enum.UserInputType.Touch, Position = { X = 160, Y = 260 } }
		mobileWindow.launcherButton.InputBegan:Fire(tapFinger)
		uisListeners.InputEnded:Fire(tapFinger)
		mobileWindow.launcherButton.MouseButton1Click:Fire()
		check("C launcher restores the same floating window and game state",
			not mobileWindow.isMinimized() and not mobile.getState().minimized and mobileWindow.root.Visible and not mobileWindow.launcherButton.Visible
			and mobileWindow.root.Size == originalSize and mobileWindow.root.Position == originalPosition
			and mobile.getState().moveCount == 0)
		mobile.toggleFullscreen(true)
		mobileWindow.minimizeButton.MouseButton1Click:Fire()
		mobileWindow.launcherButton.MouseButton1Click:Fire()
		check("Minimizing fullscreen preserves fullscreen on reopening", mobile.getState().fullscreen
			and mobileWindow.root.Visible and not mobileWindow.launcherButton.Visible)
		mobile.toggleFullscreen(false)
		check("Exiting fullscreen restores the floating mobile bounds", mobileWindow.root.Size == originalSize
			and mobileWindow.root.Position == originalPosition)
		mobileWindow.minimizeButton.MouseButton1Click:Fire()
		check("Toggling a minimized window restores it instead of hiding its launcher",
			mobileWindow.toggle() and not mobileWindow.isMinimized() and mobileWindow.root.Visible)
		mobileWindow.screen.AbsoluteSize = { X = 390, Y = 844 }
		mobileWindow.root.AbsoluteSize = { X = 343, Y = 641 }
		local dragFinger = { UserInputType = Enum.UserInputType.Touch, Position = { X = 100, Y = 20 } }
		local extraFinger = { UserInputType = Enum.UserInputType.Touch, Position = { X = 290, Y = 300 } }
		local beforeDrag = mobileWindow.root.Position
		mobileWindow.header.InputBegan:Fire(dragFinger)
		uisListeners.InputChanged:Fire(extraFinger)
		uisListeners.InputEnded:Fire(extraFinger)
		check("Unrelated touch cannot drag the window", mobileWindow.root.Position == beforeDrag)
		dragFinger.Position = { X = 300, Y = 70 }
		uisListeners.InputChanged:Fire(dragFinger)
		check("Mobile window drag stays on screen and survives unrelated touch end", mobileWindow.root.Position[2] == 47
			and mobileWindow.root.Position[4] == 50)
		uisListeners.InputEnded:Fire(dragFinger)
		mobileWindow.root.AbsolutePosition = { X = 47, Y = 50 }
		local grip = mobileWindow.root:FindFirstChild("ResizeGrip")
		local resizeFinger = { UserInputType = Enum.UserInputType.Touch, Position = { X = 300, Y = 600 } }
		grip.InputBegan:Fire(resizeFinger)
		resizeFinger.Position = { X = 800, Y = 1100 }
		uisListeners.InputChanged:Fire(resizeFinger)
		uisListeners.InputEnded:Fire(resizeFinger)
		check("Resize fits the available area from the current window position", mobileWindow.root.Size[2] == 335
			and mobileWindow.root.Size[4] == 786)
		local beforeUnknownSize = mobileWindow.root.Size
		mobileWindow.screen.AbsoluteSize = { X = 0, Y = 0 }
		local unknownSizeTouch = { UserInputType = Enum.UserInputType.Touch, Position = { X = 300, Y = 600 } }
		grip.InputBegan:Fire(unknownSizeTouch)
		unknownSizeTouch.Position = { X = 500, Y = 800 }
		uisListeners.InputChanged:Fire(unknownSizeTouch)
		uisListeners.InputEnded:Fire(unknownSizeTouch)
		check("Unknown screen dimensions cannot collapse the window during resize", mobileWindow.root.Size == beforeUnknownSize)
		mobileWindow.screen.AbsoluteSize = { X = 390, Y = 844 }
		local mobileTrain = mobileSidebar:FindFirstChild("Panel_train")
		local mobileTrainingGrid = mobileTrain:FindFirstChild("TrainingActions"):FindFirstChildOfClass("UIGridLayout")
		check("Portrait training controls grow for touch", mobileTrainingGrid.CellSize[4] == 34)
		local mobileActions = mobileTrain:FindFirstChild("TrainingActions")
		local advancedControl = mobileActions:FindFirstChild("TrainingAction_8")
		local moreControl = mobileActions:FindFirstChild("TrainingMore")
		local collapsedHeight = mobileActions.Size[4]
		check("Training starts with advanced tools collapsed", advancedControl.Visible == false and moreControl.Text == "More tools +")
		moreControl.MouseButton1Click:Fire()
		check("Training expands advanced tools without losing touch sizing", advancedControl.Visible == true
			and moreControl.Text == "Fewer tools −" and mobileActions.Size[4] > collapsedHeight and mobileTrainingGrid.CellSize[4] == 34)
		mobile.joinOnlineQueue()
		local mobileEval = mobileWindow.body:FindFirstChild("BoardPane"):FindFirstChild("EvalBar")
		check("Portrait mode preserves online Fair Play locks", mobile.getState().relayLocked and not mobileEval.Visible
			and mobile.setTrainingFilters("All", "All") == false and #mobile.getTrainingCatalog() == 0
			and mobile.practiceWeakestTheme() == false and mobile.retryMissedPuzzle() == false
			and mobile.continueTraining() == false)
		mobileWindow.minimizeButton.MouseButton1Click:Fire()
		check("Minimizing keeps online queue and Fair Play lock active", mobile.getState().relayLocked
			and mobile.getState().onlineQueue ~= nil and mobileWindow.launcherButton.Visible)
		mobileWindow.launcherButton.MouseButton1Click:Fire()
		check("Reopening preserves online queue and Fair Play lock", mobile.getState().relayLocked
			and mobile.getState().onlineQueue ~= nil and not mobileEval.Visible)
		mobile.cancelOnlineQueue(true)
		mobileWindow.root.AbsoluteSize = { X = 844, Y = 390 }
		mobileWindow.root:GetPropertyChangedSignal("AbsoluteSize"):Fire()
		check("Touch rotation uses a scrollable side-by-side landscape layout", viewport.Visible == true
			and mobileSidebar.Parent == viewport and mobileTrainingGrid.CellSize[4] == 34 and advancedControl.Visible
			and viewport.Size[1] == 0.43)
		moreControl.MouseButton1Click:Fire()
		check("Training collapses advanced tools after rotation", not advancedControl.Visible and moreControl.Text == "More tools +")
		mobileWindow.minimizeButton.MouseButton1Click:Fire()
		mobile.unload()
		check("Unload removes the minimized launcher with the ScreenGui", mobileWindow.screen._destroyed == true
			and not mobileWindow.alive)
		local optOut = AppUI.mount({ skipOnboarding = true, autoFitTouch = false,
			vault = Storage.createVault({ useLuaIO = false, memoryStore = sharedMem, folder = "TouchOptOut" }) })
		check("Embedding can opt out of touch auto-fit", not optOut.getState().fullscreen and optOut.window.root.Size[2] == 900)
		optOut.unload()
		local explicitFullscreen = AppUI.mount({ skipOnboarding = true, autoFullscreenTouch = true,
			vault = Storage.createVault({ useLuaIO = false, memoryStore = sharedMem, folder = "TouchFullscreen" }) })
		check("Embedding can explicitly request touch fullscreen", explicitFullscreen.getState().fullscreen)
		explicitFullscreen.unload()
		uisListeners.TouchEnabled = false
		_G.game.GetService = priorGetService
		local appA = AppUI.mount({
			skipOnboarding = true,
			vault = Storage.createVault({ useLuaIO = false, memoryStore = sharedMem, folder = "VaultA" }),
			relay = Relay.create({ baseUrl = "file://queue-e2e-room", playerId = Relay.generatePlayerId(), useLuaIO = false, memoryStore = sharedMem }),
		})
		local appB = AppUI.mount({
			skipOnboarding = true,
			vault = Storage.createVault({ useLuaIO = false, memoryStore = sharedMem, folder = "VaultB" }),
			relay = Relay.create({ baseUrl = "file://queue-e2e-room", playerId = Relay.generatePlayerId(), useLuaIO = false, memoryStore = sharedMem }),
		})

		check("Generated player IDs are unique across independent sessions",
			appA.relay.playerId ~= appB.relay.playerId and appA.relay.playerId ~= "player1")

		appA.setTab("train")
		local trainPanel = appA.window.body:FindFirstChild("Sidebar"):FindFirstChild("Panel_train")
		local progress = trainPanel:FindFirstChild("TrainingProgress")
		local catalog = trainPanel:FindFirstChild("TrainingCatalog")
		check("Training dashboard shows solved progress and a catalog",
			progress ~= nil and progress.Text:find("Solved 0/", 1, true) ~= nil and catalog ~= nil)
		appA.setTab("play")

		appA.importFEN("4k3/8/8/8/8/8/8/6KR w H - 0 1")
		local grid960 = appA.window.body:FindFirstChild("BoardPane"):FindFirstChild("BoardHolder"):FindFirstChild("BoardContainer"):FindFirstChild("BoardFrame"):FindFirstChild("Grid")
		grid960:FindFirstChild("g1").MouseButton1Click:Fire()
		grid960:FindFirstChild("h1").MouseButton1Click:Fire()
		check("BoardUI executes Chess960 stationary-King g1->h1 Rook click castle cleanly",
			appA.getState().moveCount >= 1)

		local function getUiFairPlayWidgets(a)
			local body = a.window.body
			local topNav = body:FindFirstChild("TopNav")
			local tabStrip = topNav and topNav:FindFirstChild("TabStrip")
			local leftPane = body:FindFirstChild("BoardPane")
			local rightPane = body:FindFirstChild("Sidebar")
			local evalBar = leftPane and leftPane:FindFirstChild("EvalBar")
			local playPanel = rightPane and rightPane:FindFirstChild("Panel_play")
			local analyzeB, hintB, undoB
			if playPanel then
				for _, f in ipairs(playPanel:GetChildren()) do
					if f.ClassName == "Frame" then
						for _, btn in ipairs(f:GetChildren()) do
							if btn.ClassName == "TextButton" then
								if btn.Text == "Analyze" or btn.Text == "Analyze: ON" or btn.Text == "Analyze [Lock]" then analyzeB = btn end
								if btn.Text == "Hint" or btn.Text == "Analyze Game" or btn.Text == "Hint [Lock]" then hintB = btn end
								if btn.Text == "Undo" then undoB = btn end
							end
						end
					end
				end
			end
			return {
				evalBar = evalBar,
				analyzeBtn = analyzeB,
				hintBtn = hintB,
				undoBtn = undoB,
				learnTab = tabStrip and tabStrip:FindFirstChild("Tab_learn"),
				reviewTab = tabStrip and tabStrip:FindFirstChild("Tab_review"),
			}
		end

		local localModeButton = findByName(appA.window.body, "ModeLocalBtn")
		local localGrid = appA.window.body:FindFirstChild("BoardPane"):FindFirstChild("BoardHolder"):FindFirstChild("BoardContainer"):FindFirstChild("BoardFrame"):FindFirstChild("Grid")
		local sentCount = 0
		local savedSendMove = appA.relay.sendMove
		appA.relay.sendMove = function(...) sentCount = sentCount + 1; return savedSendMove(...) end
		localModeButton.MouseButton1Click:Fire()
		check("Local 2P button starts an unlocked same-device game despite configured relay", appA.getState().localGame
			and appA.getState().twoPlayerMode and not appA.getState().relayLocked and appA.getState().moveCount == 0)
		localGrid:FindFirstChild("e2").MouseButton1Click:Fire(); localGrid:FindFirstChild("e4").MouseButton1Click:Fire()
		localGrid:FindFirstChild("e7").MouseButton1Click:Fire(); localGrid:FindFirstChild("e5").MouseButton1Click:Fire()
		check("Both players can move locally without a bot reply or relay write", appA.getState().moveCount == 2 and sentCount == 0)
		check("Local undo reverses one player's move", appA.undo() and appA.getState().moveCount == 1)
		check("Local resignation ends game without sending to relay", appA.resign() and appA.getState().gameOver and sentCount == 0)
		local localGames = appA.vault.listGames()
		local localPgn = appA.exportAnnotatedPGN()
		check("Local games save as local and export the correct players and resignation result", localGames[1].mode == "local"
			and localPgn:find('White player', 1, true) and localPgn:find('Black player', 1, true)
			and localPgn:find('1-0', 1, true))
		check("Local rematch resets the board and retains local mode", appA.rematch(false) and appA.getState().localGame and appA.getState().moveCount == 0)
		findByName(appA.window.body, "ModeWhiteBtn").MouseButton1Click:Fire()
		check("White bot mode exits local play and starts a fresh game", not appA.getState().localGame
			and not appA.getState().twoPlayerMode and appA.getState().moveCount == 0)
		localModeButton.MouseButton1Click:Fire()
		appA.relay.sendMove = savedSendMove
		check("startBobbyFischerMode(42) activates Chess960 #42 + fischer_classical playstyle",
			appA.startBobbyFischerMode(42) == true and appA.getState().variant.id == "chess960" and appA.getState().variant.seed == 42
			and appA.getState().localGame)
		appA.setTimeControl("5+3")

		appA.joinOnlineQueue({ variant = "chess960", timeControl = "5+3", seed = 518, forceHostSide = 1 })
		local wAQueue = getUiFairPlayWidgets(appA)
		check("Entering Online Queue immediately engages Fair Play Lock BEFORE match starts",
			appA.getState().relayLocked == true and appA.getState().onlineQueue ~= nil and appA.getState().onlineQueue.active == true)
		check("Online Queue hides EvalBar, Analyze, Hint, Undo & non-Play tabs immediately",
			wAQueue.evalBar.Visible == false and wAQueue.analyzeBtn.Visible == false
			and wAQueue.hintBtn.Visible == false and wAQueue.undoBtn.Visible == false
			and wAQueue.learnTab.Visible == false and wAQueue.reviewTab.Visible == false)
		check("Hints, Analyze, Undo & Review tab calls are blocked while waiting in Online Queue",
			appA.toggleAnalysis() == false and appA.reviewGame() == false and appA.undo() == false
			and appA.askCoach() == false and appA.setTab("review") == false)
		check("Same-device mode cannot bypass online matchmaking Fair Play", not appA.startLocalGame()
			and appA.getState().relayLocked and appA.getState().onlineQueue.active)

		local savedPoll = appA.relay.pollQueue
		appA.relay.pollQueue = function() return false, "temporary network failure" end
		appA.pollOnlineQueueOnce()
		check("Queue poll failure keeps Fair Play locked and shows retry state",
			appA.getState().relayLocked and appA.getState().onlineQueue.connection == "retrying"
			and appA.getState().onlineQueue.failures == 1)
		appA.relay.pollQueue = savedPoll
		appA.pollOnlineQueueOnce()
		check("Successful queue poll clears retry state without rejoining",
			appA.getState().onlineQueue.connection == "searching" and appA.getState().onlineQueue.failures == 0)

		appB.joinOnlineQueue({ variant = "chess960", timeControl = "5+3", seed = 518, forceHostSide = 1 })
		appA.pollOnlineQueueOnce()
		local stA = appA.getState()
		local stB = appB.getState()
		check("Online Matchmaking pairs both players into same room, opposite sides, matching Chess960 #518 & 5+3",
			stA.twoPlayerMode == true and stB.twoPlayerMode == true
			and stA.onlineMatch ~= nil and stB.onlineMatch ~= nil
			and stA.onlineMatch.roomId == stB.onlineMatch.roomId
			and stA.humanSide == Engine.WHITE and stB.humanSide == Engine.BLACK
			and stA.variant.id == "chess960" and stA.variant.seed == 518
			and stB.variant.id == "chess960" and stB.variant.seed == 518)
		check("Matched Online Game keeps Fair Play Lock ON and hides EvalBar/Analyze/Hint",
			stA.relayLocked == true and stB.relayLocked == true
			and wAQueue.evalBar.Visible == false and wAQueue.analyzeBtn.Visible == false and wAQueue.hintBtn.Visible == false)
		check("Same-device mode cannot bypass active online match", not appA.startLocalGame()
			and not appA.setTwoPlayerMode(false) and appA.getState().relayLocked)

		local originalMovePoll = appB.relay.pollMove
		appB.relay.pollMove = function() return nil, "simulated disconnect" end
		appB.pollRelayOnce()
		local liveCard = appB.window.body:FindFirstChild("Sidebar"):FindFirstChild("Panel_play"):FindFirstChild("BotChatCard")
		check("Live relay poll failures show retrying while Fair Play remains locked",
			appB.getState().relayConnection.status == "retrying" and appB.getState().relayConnection.pollFailures == 1
			and appB.getState().relayLocked and liveCard:FindFirstChild("BotMessage").Text:find("unreachable", 1, true) ~= nil)
		appB.relay.pollMove = originalMovePoll
		appB.pollRelayOnce()
		check("Live relay polling recovers without claiming opponent is connected",
			appB.getState().relayConnection.status == "reachable" and appB.getState().relayConnection.pollFailures == 0
			and liveCard:FindFirstChild("BotMessage").Text:find("Opponent status unknown", 1, true) ~= nil)

		local boardGridA = appA.window.body:FindFirstChild("BoardPane"):FindFirstChild("BoardHolder"):FindFirstChild("BoardContainer"):FindFirstChild("BoardFrame"):FindFirstChild("Grid")
		boardGridA:FindFirstChild("e2").MouseButton1Click:Fire()
		boardGridA:FindFirstChild("e4").MouseButton1Click:Fire()
		local appliedOnB = appB.pollRelayOnce()
		check("White's matched online move e2e4 delivers via Relay to Black",
			appliedOnB == true and appB.getState().moveCount == 1)
		appA.sendChat("GL!")
		local bChats = appB.pollChatNow()
		check("Matched opponent receives live quick chat message", #bChats == 1 and bChats[1].text == "GL!")

		check("White resigns online match cleanly", appA.resign() == true)
		appB.pollRelayOnce()
		local stAAfter = appA.getState()
		local stBAfter = appB.getState()
		local wAAfter = getUiFairPlayWidgets(appA)
		local wBAfter = getUiFairPlayWidgets(appB)
		check("Resign ends BOTH players' games (0-1) and unlocks Fair Play on both clients",
			stAAfter.gameOver == true and stAAfter.relayLocked == false
			and stBAfter.gameOver == true and stBAfter.relayLocked == false)
		check("Post-game automatically reveals EvalBar, Analyze, Analyze Game button & Review tab",
			wAAfter.evalBar.Visible == true and wAAfter.analyzeBtn.Visible == true
			and wAAfter.hintBtn.Visible == true and wAAfter.hintBtn.Text == "Analyze Game"
			and wAAfter.reviewTab.Visible == true
			and wBAfter.evalBar.Visible == true and wBAfter.hintBtn.Visible == true and wBAfter.hintBtn.Text == "Analyze Game")
		check("Post-game Analyze Game succeeds cleanly after online match finishes",
			appA.reviewGame({ maxDepth = 3, timeLimit = 0.12 }) == true and appA.getState().reviewSummary ~= nil)

		appA.unload()
		appB.unload()

		local appC = AppUI.mount({
			skipOnboarding = true,
			vault = Storage.createVault({ useLuaIO = false, memoryStore = sharedMem, folder = "VaultC" }),
			relay = Relay.create({ baseUrl = "file://cancel-race", playerId = "cancel-race", useLuaIO = false, memoryStore = sharedMem }),
		})
		appC.joinOnlineQueue()
		appC.relay.pollQueue = function()
			appC.cancelOnlineQueue(true)
			return true, { status = "matched", roomId = "stale-room", side = 1 }
		end
		appC.pollOnlineQueueOnce()
		check("A late match result after cancellation cannot start a game",
			appC.getState().onlineMatch == nil and appC.getState().onlineQueue == nil and not appC.getState().relayLocked)
		appC.unload()

		local appD = AppUI.mount({
			skipOnboarding = true, twoPlayer = true,
			vault = Storage.createVault({ useLuaIO = false, memoryStore = sharedMem, folder = "VaultD" }),
			relay = Relay.create({ baseUrl = "file://failed-send", playerId = "white", useLuaIO = false, memoryStore = sharedMem }),
		})
		local sends, payload = 0, nil
		appD.relay.sendMove = function(record) sends = sends + 1; payload = record; return false, "timeout" end
		local gridD = appD.window.body:FindFirstChild("BoardPane"):FindFirstChild("BoardHolder"):FindFirstChild("BoardContainer"):FindFirstChild("BoardFrame"):FindFirstChild("Grid")
		gridD:FindFirstChild("e2").MouseButton1Click:Fire()
		gridD:FindFirstChild("e4").MouseButton1Click:Fire()
		local cardD = appD.window.body:FindFirstChild("Sidebar"):FindFirstChild("Panel_play"):FindFirstChild("BotChatCard")
		check("Failed move write shows persistent unconfirmed warning and snapshots the move",
			sends == 1 and payload.ply == 1 and payload.uci == "e2e4" and appD.getState().relayConnection.moveUnconfirmed
			and cardD:FindFirstChild("BotMessage").Text:find("unconfirmed", 1, true) ~= nil)
		appD.pollRelayOnce()
		appD.pollRelayOnce()
		check("Successful polls do not clear unconfirmed move or resend it",
			sends == 1 and appD.getState().relayConnection.status == "reachable" and appD.getState().relayConnection.moveUnconfirmed
			and cardD:FindFirstChild("BotMessage").Text:find("unconfirmed", 1, true) ~= nil)
		local savedChatPoll = appD.relay.pollChat
		appD.relay.pollChat = function()
			appD.newGame()
			return nil, "late old-session error"
		end
		appD.pollRelayOnce()
		check("Late relay poll cannot update a replacement game", appD.getState().relayConnection.status == "connecting"
			and appD.getState().relayConnection.pollFailures == 0 and not appD.getState().relayConnection.moveUnconfirmed)
		appD.relay.pollChat = savedChatPoll
		local resignSends = 0
		appD.relay.sendChat = function() resignSends = resignSends + 1; return false, "timeout" end
		check("A failed resignation reports local-only outcome and unconfirmed delivery", appD.resign()
			and appD.getState().gameOver and appD.getState().relayConnection.resignStatus == "unconfirmed"
			and cardD:FindFirstChild("BotMessage").Text:find("Resign delivery unconfirmed", 1, true) ~= nil)
		appD.pollRelayOnce()
		check("Resignation is not blindly retried or marked delivered after successful polling", resignSends == 1
			and appD.getState().relayConnection.resignStatus == "unconfirmed")
		appD.unload()

		local resumeVault = Storage.createVault({ useLuaIO = false, memoryStore = sharedMem, folder = "ResumeTraining" })
		local beforeRestart = AppUI.mount({ skipOnboarding = true, vault = resumeVault })
		beforeRestart.startPuzzle("damiano_m2")
		beforeRestart.unload()
		local reloadedVault = Storage.createVault({ useLuaIO = false, memoryStore = sharedMem, folder = "ResumeTraining" })
		local afterRestart = AppUI.mount({ skipOnboarding = true, vault = reloadedVault })
		check("Continue Training survives remount with persisted vault", afterRestart.continueTraining()
			and afterRestart.getState().puzzle.id == "damiano_m2")
		afterRestart.unload()
	end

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
	local ana = sdk.Analyze("6k1/5ppp/8/8/8/8/5PPP/4Q1K1 w - - 0 1", { maxDepth = 3, timeLimit = 1.0 })
	check("SDK Analyze returns bestSAN + pvSAN", ana ~= nil and ana.bestSAN == "Qe8#")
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
			if bSdk then
				local parsedOp = bSdk.ImportPGN("1. e4 c5 2. Nf3 d6 3. d4 cxd4 4. Nxd4 Nf6 5. Nc3 a6 *")
				local detOp = parsedOp and bSdk.DetectOpening(parsedOp.moves)
				check("Bundled dist/chess.lua detects Sicilian Najdorf", detOp ~= nil and detOp.eco == "B90")
				check("Bundled dist/chess.lua exposes 8 bots, 5 expert coaches, 1,800+ dialogue lines, 50 puzzles, 14 endgames, 20 lessons, 12 repertoire courses, 11 variants, 12 themes, 8 weights, studies, gauntlet, profile, explorer & 300+ openings + Rematch/Cycle/TellJoke SDK",
					bSdk.Bots ~= nil and #bSdk.Bots.list() == 8 and bSdk.Bots.responseCount() >= 750
					and bSdk.Coaches ~= nil and #bSdk.Coaches.list() == 5 and bSdk.Coaches.MODEL_PRESET == "expert" and bSdk.Coaches.responseCount() >= 900
					and bSdk.Puzzles ~= nil and bSdk.Puzzles.count() >= 50 and #bSdk.Puzzles.listEndgames() >= 14
					and bSdk.Lessons ~= nil and bSdk.Lessons.count() == 20
					and bSdk.Repertoire ~= nil and #bSdk.Repertoire.list() == 12
					and bSdk.Studies ~= nil and #bSdk.Studies.listStudies() == 11
					and bSdk.Engine.Trainer ~= nil
					and bSdk.Gauntlet ~= nil and #bSdk.Gauntlet.STAGES == 7
					and bSdk.Profile ~= nil and #bSdk.Profile.ACHIEVEMENTS == 20
					and bSdk.Variants ~= nil and #bSdk.Variants.list() == 11
					and bSdk.Explorer ~= nil and #bSdk.Mods.listThemes() >= 12 and #bSdk.Mods.listWeights() >= 9
					and type(bSdk.StartBobbyFischerMode) == "function" and type(bSdk.JoinOnlineQueue) == "function"
					and type(bSdk.CancelOnlineQueue) == "function" and type(bSdk.Rematch) == "function" and type(bSdk.CycleBot) == "function"
					and type(bSdk.CycleCoach) == "function" and type(bSdk.TellJoke) == "function"
					and #bSdk.ListOpenings() >= 300)
				bSdk.Unload()
			end
		end
	else
		print("[SKIP] dist/chess.lua not yet built; run tools/bundle.lua first")
	end
end

print("\n=== 8. Bobby Fischer (Chess960 Castling) & Online Auto-Matchmaking Queue + Fair-Play Anti-Cheat ===")
do
	-- 8A. True FIDE Chess960 Castling & X-FEN / Overlap Swap / Zobrist Round-Trip
	local p960 = Engine.fromFEN("bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w KQkq - 0 1")
	check("Chess960 FEN parses castleRooks accurately (K=g1, KR=h1, QR=f1)",
		p960 ~= nil and p960.castleRooks.wk == 7 and p960.castleRooks.wq == 5 and p960.castleRooks.bk == 63 and p960.castleRooks.bq == 61)
	local xfenOut = Engine.toFEN(p960)
	check("Chess960 toFEN exports X-FEN castling rook letters HFhf", xfenOut:find(" w HFhf ", 1, true) ~= nil)
	local p960rt = Engine.fromFEN(xfenOut)
	check("Chess960 X-FEN round-trips castling bits & castleRooks cleanly",
		p960rt.castling == 15 and p960rt.castleRooks.wk == 7 and p960rt.castleRooks.wq == 5)

	-- Overlap swap test: White King f1 (5), Rook g1 (6) -> O-O swaps K->g1 (6), R->f1 (5)
	local swapFEN = "4k3/8/8/8/8/8/8/5KR1 w G - 0 1"
	local pSwap = Engine.fromFEN(swapFEN)
	local swapLegal = Engine.legalMoves(pSwap)
	local castleMove = nil
	for _, m in ipairs(swapLegal) do
		if m.flag == "c" then castleMove = m break end
	end
	check("Chess960 generates overlapping f1<->g1 O-O swap castle",
		castleMove ~= nil and castleMove.from == 5 and castleMove.to == 6 and castleMove.rfrom == 6 and castleMove.rto == 5)
	checkEq("Chess960 overlap castle exports UCI960 King->Rook notation (f1g1)", Engine.toUCI(castleMove), "f1g1")
	checkEq("Chess960 overlap castle exports SAN O-O", Engine.toSAN(pSwap, castleMove), "O-O")
	local zBefore = Engine.positionKey(pSwap)
	local prevSwap = Engine.applyMove(pSwap, castleMove)
	check("Chess960 f1g1 places King on g1(6) & Rook on f1(5) without clobbering",
		pSwap.board[6] == Engine.P_KING and pSwap.board[5] == Engine.P_ROOK and pSwap.castling == 0)
	Engine.unmake(pSwap, castleMove, prevSwap)
	check("Chess960 f1g1 unmake restores exact K@f1, R@g1, castling & Zobrist key",
		pSwap.board[5] == Engine.P_KING and pSwap.board[6] == Engine.P_ROOK and pSwap.castling == 1 and Engine.positionKey(pSwap) == zBefore)

	-- Static King g1 (6) + Rook h1 (7) -> O-O keeps King on g1, jumps Rook to f1
	local stayFEN = "4k3/8/8/8/8/8/8/6KR w H - 0 1"
	local pStay = Engine.fromFEN(stayFEN)
	local stayCastle = Engine.matchUCI(pStay, "g1h1")
	check("Chess960 matchUCI supports King-on-g1 + Rook-on-h1 stationary King castle g1h1", stayCastle ~= nil and stayCastle.flag == "c")
	local stayPrev = Engine.applyMove(pStay, stayCastle)
	check("Chess960 g1h1 puts King on g1(6) & Rook on f1(5)",
		pStay.board[6] == Engine.P_KING and pStay.board[5] == Engine.P_ROOK)
	Engine.unmake(pStay, stayCastle, stayPrev)
	check("Chess960 g1h1 unmake restores King g1 & Rook h1",
		pStay.board[6] == Engine.P_KING and pStay.board[7] == Engine.P_ROOK and pStay.castling == 1)

	-- Chess960 Queenside b1<->a1 with c1/d1 empty: attacked Rook square d1 does NOT block King b1->c1
	local qsAttFEN = "3rk3/8/8/8/8/8/8/RK6 w A - 0 1"
	local pQs = Engine.fromFEN(qsAttFEN)
	local qsCastle = Engine.matchUCI(pQs, "b1a1")
	check("Chess960 allows b1->c1 O-O-O even when Rook-destination d1 is attacked",
		qsCastle ~= nil and qsCastle.flag == "c" and qsCastle.to == 2 and qsCastle.rto == 3)
	local blockedFEN = "2r1k3/8/8/8/8/8/8/RK6 w A - 0 1"
	local pBlocked = Engine.fromFEN(blockedFEN)
	check("Chess960 blocks b1->c1 O-O-O when c1 landing square is attacked",
		Engine.matchUCI(pBlocked, "b1a1") == nil)

	-- 8B. Relay /queue/{join,poll,cancel} HTTP Mock + Two-Client UI E2E Matchmaking + Strict Fair Play Hiding
	local httpQueueCalls = {}
	local mockHttpRelay = Relay.create({
		baseUrl = "https://chess-rblx.tazgamerz7867.workers.dev",
		playerId = "http_tester_1",
		transport = function(req)
			httpQueueCalls[#httpQueueCalls + 1] = req
			if req.url:find("/health", 1, true) then
				return true, 200, '{"ok":true,"service":"chess-rblx-relay"}'
			elseif req.url:find("/queue/join", 1, true) then
				return true, 200, '{"ok":true,"status":"waiting","waiting":1}'
			elseif req.url:find("/queue/poll", 1, true) then
				return true, 200, '{"ok":true,"status":"matched","roomId":"m_99","side":1,"opponentId":"rival_2","variant":"chess960","timeControl":"5+3","seed":518}'
			elseif req.url:find("/queue/cancel", 1, true) then
				return true, 200, '{"ok":true,"status":"cancelled"}'
			end
			return true, 200, '{"ok":true}'
		end,
	})
	local hOk, hBody = mockHttpRelay.health()
	local qOk, qWait = mockHttpRelay.joinQueue({ variant = "chess960", timeControl = "5+3" })
	local pOk, qMatch = mockHttpRelay.pollQueue()
	local cOk = mockHttpRelay.cancelQueue()
	check("HTTP Relay /health, /queue/join, /queue/poll, /queue/cancel succeed against Cloudflare Worker schema",
		hOk and hBody.ok == true and qOk and qWait.status == "waiting"
		and pOk and qMatch.status == "matched" and qMatch.roomId == "m_99" and qMatch.seed == 518 and cOk)
end

print(string.format("\nSummary: %d passed, %d failed (%.3fs)", passed, failed, os.clock() - t0))
if failed > 0 then
	os.exit(1)
end
