--!optimize 2
-- src/core/repertoire.lua
-- Anti-Rote Opening Repertoire & Spaced-Repetition (SRS) Trainer.
-- Teaches *why* moves work (5-question strategic blueprints, pawn breaks,
-- opponent threats, per-move semantic cues, multi-branch opponent replies, and
-- Stockfish-verified eval/trap notes) rather than blind sequence memorization.
local loaderRequire = (__CHESS_REQUIRE ~= nil) and __CHESS_REQUIRE or require

local B = loaderRequire("src.core.board")
local FEN = loaderRequire("src.core.fen")

local M = {}

-- Chessable-style spaced repetition intervals (seconds): 4h, 1d, 3d, 7d, 21d.
M.SRS_INTERVALS = { 14400, 86400, 259200, 604800, 1814400 }

local COURSES = {
	-- =========================================================================
	-- 1. ITALIAN GAME (White)
	-- =========================================================================
	{
		id = "italian",
		eco = "C50-C57",
		name = "Italian Game (Mainlines & Two Knights)",
		side = B.WHITE,
		tag = "Classical · King's Pawn",
		summary = "Strike f7 early, adapt to Black's 3rd move (3...Bc5 vs 3...Nf6), and build a central clamp or kingside attack.",
		blueprint = {
			pawnStructure = "Build a c3 + d4 pawn center in the Giuoco Piano, or play e4-e5 / d3 when locking the center.",
			kingSafety = "Castle kingside early (O-O), play Re1 to support e4, and target Black's vulnerable f7 square.",
			bestPiece = "Your c4 Bishop (eyes f7) and your b1-Knight routing Nb1-d2-f1-g3 toward Black's kingside!",
			middlegamePlan = "If 3...Bc5, slowly build c3-d3-O-O-Re1-Nbd2 and strike d4 or kingside. If 3...Nf6, attack f7 with Ng5!",
			watchOut = "Watch for Black's ...d5 center counter-strike! Always check if e4 is guarded before pushing d4.",
			tabiya = "e2e4 e7e5 g1f3 b8c6 f1c4",
			cueArrows = { "c4f7", "c2c3", "d2d4", "b1d2" },
			cueSquares = { "f7", "d4", "e4" },
		},
		lines = {
			{
				id = "italian_giuoco",
				name = "Giuoco Pianissimo (3...Bc5)",
				moves = {
					{ uci = "e2e4", cue = "Claim the center and open lines for your Queen and King's Bishop.", plan = "1. e4 claims central space and controls d5 and f5.", hint = "Push a central pawn two squares." },
					{ uci = "e7e5", plan = "Black mirrors your central claim — symmetric open game." },
					{ uci = "g1f3", cue = "Develop a Knight toward the center and immediately attack Black's e5 pawn.", plan = "2. Nf3 develops with tempo, forcing Black to defend e5.", hint = "Develop your kingside Knight to attack e5." },
					{ uci = "b8c6", plan = "Black defends e5 naturally with Nc6." },
					{ uci = "f1c4", cue = "Deploy your Bishop to its most active diagonal aiming directly at Black's weakest pre-castling square (f7)!", plan = "3. Bc4 eyes f7 (only guarded by the King!) and clears O-O.", hint = "Develop your light-squared Bishop onto the a2-g8 diagonal." },
					{ uci = "f8c5", plan = "Black plays the Giuoco Piano (3...Bc5), mirroring control of d4 and f2." },
					{ uci = "c2c3", cue = "Black challenges d4 with ...Bc5. Prepare a future d2-d4 pawn break with extra support!", plan = "4. c3 creates an anchor for d4 and opens a retreat square (Bc2) if attacked.", hint = "Prepare d4 using a queenside pawn." },
					{ uci = "g8f6", plan = "Black develops and attacks e4." },
					{ uci = "d2d3", cue = "Support e4 calmly without giving up central tension too early (Giuoco Pianissimo).", plan = "5. d3 solidifies e4 and frees your dark-squared Bishop.", hint = "Defend e4 with a pawn while keeping the center flexible." },
					{ uci = "d7d6", plan = "Black shores up e5 and opens c8-h3." },
					{ uci = "e1g1", cue = "Your kingside is clear! Tuck the King to safety and activate your h1 Rook.", plan = "6. O-O completes kingside safety; next plan is Re1 -> Nbd2 -> Nf1-g3.", hint = "Castle kingside." },
				},
			},
			{
				id = "italian_two_knights",
				name = "Two Knights Attack (3...Nf6 4. Ng5)",
				moves = {
					{ uci = "e2e4", cue = "Claim central space and open diagonals.", plan = "1. e4 stakes out center control.", hint = "Central pawn push." },
					{ uci = "e7e5", plan = "Black mirrors in the center." },
					{ uci = "g1f3", cue = "Develop and threaten e5.", plan = "2. Nf3 attacks e5 immediately.", hint = "Knight to f3." },
					{ uci = "b8c6", plan = "Black guards e5." },
					{ uci = "f1c4", cue = "Target f7 and prepare castling.", plan = "3. Bc4 builds the Italian setup.", hint = "Bishop to c4." },
					{ uci = "g8f6", plan = "BRANCH! Black ignores f7 to counterattack e4 (Two Knights Defense). Time to test Black!" },
					{ uci = "f3g5", cue = "Black left f7 defended ONLY by the King! Form a lethal Knight+Bishop battery on f7 right now.", plan = "4. Ng5! Directly threatens Nxf7 (forking Q+R) and Bxf7+. Forces 4...d5.", hint = "Jump your f3 Knight forward to join Bc4 against f7.", traps = { b1c3 = "Nc3 allows 4...Nxe4! (center fork trick: Nxe4 d5!). Strike f7 directly with Ng5!" } },
					{ uci = "d7d5", plan = "Black blocks the c4-f7 diagonal (the only good reply!)." },
					{ uci = "e4d5", cue = "Capture the blocking pawn and re-open the diagonal!", plan = "5. exd5 removes the block. If 5...Nxd5?? White plays 6. Nxf7! (Fried Liver); best is 5...Na5.", hint = "Capture on d5 with the e4 pawn." },
					{ uci = "c6a5", plan = "Black avoids the Fried Liver trap by kicking Bc4 (Polerio Defense)." },
					{ uci = "c4b5", cue = "Counter-attack Black's King with check before retreating your Bishop!", plan = "6. Bb5+ disrupts Black's coordination with tempo.", hint = "Give check with your attacked Bishop." },
					{ uci = "c7c6", plan = "Black blocks and sacrifices a pawn for activity." },
					{ uci = "d5c6", cue = "Accept the pawn on c6 — open the b-file against Black's queenside.", plan = "7. dxc6 grabs a clean pawn.", hint = "Capture toward the queenside." },
					{ uci = "b7c6", plan = "Black recaptures and attacks Bb5." },
					{ uci = "b5e2", cue = "Don't trade your good Bishop into trouble — tuck it safely on e2 to hold the extra pawn!", plan = "8. Be2 keeps White a healthy pawn up (after 8...h6 9. Nf3 e4 10. Ne5).", hint = "Retreat the attacked Bishop to a safe square on the kingside." },
				},
			},
			{
				id = "italian_hungarian",
				name = "Hungarian Defense Punish (3...Be7)",
				moves = {
					{ uci = "e2e4", cue = "Claim the center.", plan = "1. e4 claims central space.", hint = "King's pawn two squares." },
					{ uci = "e7e5", plan = "Black mirrors." },
					{ uci = "g1f3", cue = "Develop with tempo on e5.", plan = "2. Nf3.", hint = "Knight to f3." },
					{ uci = "b8c6", plan = "Black defends e5." },
					{ uci = "f1c4", cue = "Aim at f7.", plan = "3. Bc4.", hint = "Bishop to c4." },
					{ uci = "f8e7", plan = "BRANCH! Passive Hungarian Defense — Black avoids tricks, giving up pressure on d4." },
					{ uci = "d2d4", cue = "Because Black's Bishop sits passively on e7 instead of c5, immediately seize the full center!", plan = "4. d4! Punishes Black's passivity — you dominate central space right away.", hint = "Strike the center immediately with your d-pawn." },
					{ uci = "d7d6", plan = "Black reinforces e5 passively." },
					{ uci = "e1g1", cue = "Lock in King safety while holding strong central tension.", plan = "5. O-O keeps a comfortable space advantage (Stockfish ~0.0 to +0.4).", hint = "Castle kingside." },
				},
			},
		},
	},

	-- =========================================================================
	-- 2. EVANS GAMBIT (White)
	-- =========================================================================
	{
		id = "evans",
		eco = "C51-C52",
		name = "Evans Gambit (Sacrifice for Tempo)",
		side = B.WHITE,
		tag = "Romantic Gambit · Tempo Attack",
		summary = "Give up the b4 flank pawn to gain massive tempos with c3 + d4, rip open the center, and storm Black's uncastled King.",
		blueprint = {
			pawnStructure = "Trade the flank b-pawn for a rapid c3 + d4 central avalanche!",
			kingSafety = "Castle fast (O-O) while Black's King stays stuck on e8 along open e/f files.",
			bestPiece = "c4-Bishop (eyes f7) and Qb3/Ba3 cutting off Black from castling!",
			middlegamePlan = "After b4 Bxb4 c3 Ba5 d4 exd4 O-O, sacrifice or push e5 before Black stabilizes.",
			watchOut = "Don't slow down! If you stop creating threats after giving up b4, Black just enjoys an extra queenside pawn.",
			tabiya = "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4",
			cueArrows = { "b2b4", "c2c3", "d2d4", "c4f7" },
			cueSquares = { "d4", "f7", "c3" },
		},
		lines = {
			{
				id = "evans_accepted",
				name = "Evans Accepted Mainline (4...Bxb4)",
				moves = {
					{ uci = "e2e4", cue = "Open the center.", plan = "1. e4.", hint = "Central pawn push." },
					{ uci = "e7e5", plan = "Symmetrical response." },
					{ uci = "g1f3", cue = "Develop and hit e5.", plan = "2. Nf3.", hint = "Knight to f3." },
					{ uci = "b8c6", plan = "Defends e5." },
					{ uci = "f1c4", cue = "Target f7.", plan = "3. Bc4.", hint = "Bishop to c4." },
					{ uci = "f8c5", plan = "Black puts the Bishop on c5 — making it a target for your b-pawn!" },
					{ uci = "b2b4", cue = "Deflect Black's active c5 Bishop away from the center by offering a flank pawn!", plan = "4. b4!? The Evans Gambit: gain tempo on Bc5 to build c3 + d4 instantly.", hint = "Offer your b-pawn to kick the c5 Bishop." },
					{ uci = "c5b4", plan = "Black accepts the gambit pawn." },
					{ uci = "c2c3", cue = "Gain ANOTHER tempo hitting the Bishop while building support for d4!", plan = "5. c3 attacks Bb4 and prepares d2-d4 with a free move.", hint = "Kick the Bishop with c3 while supporting d4." },
					{ uci = "b4a5", plan = "Black drops back to a5 (staying pinned along the a5-e1 diagonal)." },
					{ uci = "d2d4", cue = "Blast open the center immediately while Black is behind in development!", plan = "6. d4 tears open lines toward f7 and e8.", hint = "Push d4 to challenge e5 immediately." },
					{ uci = "e5d4", plan = "Black opens the e-file and c3-pin." },
					{ uci = "e1g1", cue = "Don't waste time recapturing d4 yet — castle fast! If 7...dxc3? 8. Qb3! attacks f7 & c3!", plan = "7. O-O! Classic Evans principle: speed and King safety beat a pawn.", hint = "Castle kingside (c3 pawn is poisoned!)." },
				},
			},
			{
				id = "evans_declined",
				name = "Evans Declined (4...Bb6)",
				moves = {
					{ uci = "e2e4", cue = "Claim the center.", plan = "1. e4.", hint = "Central pawn." },
					{ uci = "e7e5", plan = "Open game." },
					{ uci = "g1f3", cue = "Develop with tempo.", plan = "2. Nf3.", hint = "Knight to f3." },
					{ uci = "b8c6", plan = "Defends e5." },
					{ uci = "f1c4", cue = "Aim at f7.", plan = "3. Bc4.", hint = "Bishop to c4." },
					{ uci = "f8c5", plan = "Black plays Bc5." },
					{ uci = "b2b4", cue = "Launch the Evans Gambit!", plan = "4. b4!?", hint = "Advance b4." },
					{ uci = "c5b6", plan = "BRANCH! Black declines the pawn, tucking the Bishop to b6." },
					{ uci = "a2a4", cue = "Threaten to trap the b6 Bishop with a4-a5 while claiming huge queenside space!", plan = "5. a4! Forces Black to create a retreat square with ...a6 or ...a5.", hint = "Push your rook pawn to threaten trapping Bb6." },
					{ uci = "a7a6", plan = "Black makes luft for the Bishop on a7." },
					{ uci = "b1c3", cue = "Develop smoothly! With b4+a4 already gained, you hold easy queenside space and central control.", plan = "6. Nc3 develops toward d5 with a super comfortable game.", hint = "Bring out your queenside Knight." },
				},
			},
			{
				id = "evans_ba5_d5",
				name = "Lasker's Defense Check (6...d6)",
				moves = {
					{ uci = "e2e4", cue = "Claim the center.", plan = "1. e4.", hint = "Central pawn." },
					{ uci = "e7e5", plan = "Open game." },
					{ uci = "g1f3", cue = "Attack e5.", plan = "2. Nf3.", hint = "Knight to f3." },
					{ uci = "b8c6", plan = "Defend e5." },
					{ uci = "f1c4", cue = "Target f7.", plan = "3. Bc4.", hint = "Bishop to c4." },
					{ uci = "f8c5", plan = "Giuoco Piano." },
					{ uci = "b2b4", cue = "Offer the gambit pawn.", plan = "4. b4!?", hint = "b4 pawn." },
					{ uci = "c5b4", plan = "Accepted." },
					{ uci = "c2c3", cue = "Hit the Bishop with tempo.", plan = "5. c3.", hint = "c3 push." },
					{ uci = "b4a5", plan = "Retreat to a5." },
					{ uci = "d2d4", cue = "Strike the center.", plan = "6. d4.", hint = "Push d4." },
					{ uci = "d7d6", plan = "BRANCH! Black refuses ...exd4 and holds the center solidly." },
					{ uci = "d1b3", cue = "Keep the tension! Attack f7 and b7 together, forcing Black into awkward defense.", plan = "7. Qb3! Targets f7 immediately, forcing ...Qd7 or ...Nh6.", hint = "Form a Queen+Bishop battery aiming at f7!" },
				},
			},
		},
	},

	-- =========================================================================
	-- 3. RUY LOPEZ / SPANISH (White)
	-- =========================================================================
	{
		id = "ruy_lopez",
		eco = "C60-C78",
		name = "Ruy Lopez (Spanish Torture)",
		side = B.WHITE,
		tag = "Championship · Long-Term Squeeze",
		summary = "Put indirect pressure on e5 via Nc6, keep the Spanish Bishop alive, and execute the classic c3 + d4 + Re1 + Nbd2-f1-g3 squeeze.",
		blueprint = {
			pawnStructure = "Build c3 + d4 while preserving e4; open the d-file or press Black's e5 stronghold.",
			kingSafety = "Castle kingside early and play h3 to block annoying ...Bg4 pins on your f3-Knight.",
			bestPiece = "Your light-squared 'Spanish Bishop' (Bb5-a4-b3-c2) slices across the kingside all game long!",
			middlegamePlan = "Castle, play Re1 to defend e4, expand with c3 + d4, and maneuver Nb1-d2-f1-g3.",
			watchOut = "After 3...a6 4. Ba4 Nf6 5. O-O, remember e4 is temporarily loose until 6. Re1 (if 5...Nxe4, White strikes with 6. d4! winning the center!).",
			tabiya = "e2e4 e7e5 g1f3 b8c6 f1b5",
			cueArrows = { "f1b5", "b5c6", "c2c3", "d2d4" },
			cueSquares = { "c6", "e5", "d4" },
		},
		lines = {
			{
				id = "ruy_morphy",
				name = "Morphy Defense (3...a6 4. Ba4 Nf6)",
				moves = {
					{ uci = "e2e4", cue = "Claim the center.", plan = "1. e4.", hint = "Central pawn." },
					{ uci = "e7e5", plan = "Black mirrors." },
					{ uci = "g1f3", cue = "Attack e5.", plan = "2. Nf3.", hint = "Knight to f3." },
					{ uci = "b8c6", plan = "Defend e5." },
					{ uci = "f1b5", cue = "Pin/pressure the Knight that defends Black's e5 pawn!", plan = "3. Bb5 — The Ruy Lopez. Applies indirect pressure on e5.", hint = "Develop your light-squared Bishop onto the a4-e8 diagonal." },
					{ uci = "a7a6", plan = "Morphy Defense: Black questions your Bishop immediately." },
					{ uci = "b5a4", cue = "Preserve the Spanish Bishop's diagonal — don't trade without good reason yet!", plan = "4. Ba4 keeps long-term pressure on the a2-g8 / a4-e8 diagonals.", hint = "Step back one square keeping pressure on c6." },
					{ uci = "g8f6", plan = "Black attacks e4." },
					{ uci = "e1g1", cue = "Don't worry about e4 yet! Castle — if 5...Nxe4, White crushes the center with 6. d4!", plan = "5. O-O! Noah's Ark / Open Lopez tactics protect e4 dynamically.", hint = "Castle kingside." },
					{ uci = "f8e7", plan = "Closed Spanish: Black prepares to castle safely." },
					{ uci = "f1e1", cue = "Now actually defend e4 with your Rook so you truly threaten Bxc6 + Nxe5!", plan = "6. Re1 defends e4 and prepares c3 + d4 + Nbd2-f1-g3.", hint = "Swing your Rook to e1 behind the e4 pawn." },
				},
			},
			{
				id = "ruy_berlin",
				name = "Berlin Defense (3...Nf6 4. O-O Nxe4)",
				moves = {
					{ uci = "e2e4", cue = "Claim the center.", plan = "1. e4.", hint = "Central pawn." },
					{ uci = "e7e5", plan = "Open game." },
					{ uci = "g1f3", cue = "Attack e5.", plan = "2. Nf3.", hint = "Knight to f3." },
					{ uci = "b8c6", plan = "Defend e5." },
					{ uci = "f1b5", cue = "Enter the Ruy Lopez.", plan = "3. Bb5.", hint = "Bishop to b5." },
					{ uci = "g8f6", plan = "BRANCH! The Berlin Defense — counter-attacking e4 right away." },
					{ uci = "e1g1", cue = "Ignore ...Nxe4 and castle quickly! Your Rook on e1 will skewer Black's King and Knight.", plan = "4. O-O invites 4...Nxe4 into rapid open-file tactics.", hint = "Castle kingside." },
					{ uci = "f6e4", plan = "Black grabs the e4 pawn." },
					{ uci = "d2d4", cue = "Rip open the e-file while Black's King sits on e8!", plan = "5. d4! Threatens Re1 pinning the Knight.", hint = "Strike the center with d4." },
					{ uci = "e4d6", plan = "Black retreats the Knight to hit Bb5." },
					{ uci = "b5c6", cue = "Now trade on c6 to wreck Black's pawn structure while recovering e5!", plan = "6. Bxc6 enters the famous Berlin Endgame (+0.28 for White).", hint = "Capture the Knight on c6." },
					{ uci = "d7c6", plan = "Black recaptures away from the center." },
					{ uci = "d4e5", cue = "Win the e5 pawn back with tempo against Black's d6 Knight!", plan = "7. dxe5 wins space and kicks Nd6 — clean advantage for White.", hint = "Capture on e5 to regain your pawn and attack the Knight." },
				},
			},
			{
				id = "ruy_exchange",
				name = "Exchange Variation (4. Bxc6)",
				moves = {
					{ uci = "e2e4", cue = "Claim center.", plan = "1. e4.", hint = "Central pawn." },
					{ uci = "e7e5", plan = "Open game." },
					{ uci = "g1f3", cue = "Attack e5.", plan = "2. Nf3.", hint = "Knight to f3." },
					{ uci = "b8c6", plan = "Defend e5." },
					{ uci = "f1b5", cue = "Ruy Lopez.", plan = "3. Bb5.", hint = "Bishop to b5." },
					{ uci = "a7a6", plan = "Black asks the Bishop." },
					{ uci = "b5c6", cue = "Play the Exchange Variation: damage Black's queenside pawn structure immediately!", plan = "4. Bxc6 trades Bishop for Knight to saddle Black with doubled c-pawns for the endgame.", hint = "Capture on c6." },
					{ uci = "d7c6", plan = "Black opens the d-file for Queen+Bishop." },
					{ uci = "e1g1", cue = "Why NOT 5. Nxe5? Because 5...Qd4! forks your Knight and e4 pawn! Castle safely instead!", plan = "5. O-O! Avoids 5. Nxe5?? Qd4! and prepares d4 next.", hint = "Castle first (remember e5 is poisoned by ...Qd4!).", traps = { f3e5 = "Careful! 5. Nxe5?? walks into 5...Qd4! double-attacking Ne5 and e4!" } },
				},
			},
		},
	},

	-- =========================================================================
	-- 4. LONDON SYSTEM (White)
	-- =========================================================================
	{
		id = "london",
		eco = "D02 / A45",
		name = "London System (Solid Universal d4)",
		side = B.WHITE,
		tag = "System · Rock-Solid Triangle",
		summary = "Develop your dark-squared Bishop outside the pawn chain BEFORE playing e3, forming a rock-solid d4+e3+c3 pyramid.",
		blueprint = {
			pawnStructure = "Build the unbreakable c3-d4-e3 pawn triangle; plant a Knight on e5!",
			kingSafety = "Safe kingside castle behind e3/f2/g2/h2 — or opposite-side attack vs King's Indian!",
			bestPiece = "Your dark-squared Bishop on f4/g3 controls the crucial b8-h2 diagonal and e5 square.",
			middlegamePlan = "Plant Nf3 -> Ne5, reinforce with f4 or Bd3/Qe2, and launch a kingside storm (or c4 vs passive play).",
			watchOut = "Remember to play Bf4 BEFORE e3! And against 1...d5 2. Bf4 c5!, reinforce d4 calmly with c3.",
			tabiya = "d2d4 d7d5 c1f4",
			cueArrows = { "c1f4", "e2e3", "c2c3", "f3e5" },
			cueSquares = { "f4", "e5", "c3" },
		},
		lines = {
			{
				id = "london_d5",
				name = "Classical 2...Nf6 (Pyramid + Bg3)",
				moves = {
					{ uci = "d2d4", cue = "Seize central d4 and open your dark-squared Bishop.", plan = "1. d4 controls e5 and c5.", hint = "Push the Queen's pawn two squares." },
					{ uci = "d7d5", plan = "Black challenges d4 symmetrically." },
					{ uci = "c1f4", cue = "Crucial rule: get your dark-squared Bishop OUTSIDE the pawn chain BEFORE playing e3!", plan = "2. Bf4 claims the b8-h2 diagonal before locking it in.", hint = "Develop your dark-squared Bishop to f4." },
					{ uci = "g8f6", plan = "Black develops naturally." },
					{ uci = "e2e3", cue = "Now that Bf4 is out, lock in the solid pawn structure and open f1-a6!", plan = "3. e3 cements d4 and unlocks Bd3.", hint = "Support d4 and open your light-squared Bishop." },
					{ uci = "e7e6", plan = "Black mirrors solidly." },
					{ uci = "g1f3", cue = "Develop your Knight toward e5 control.", plan = "4. Nf3 controls e5 and prepares O-O.", hint = "Knight to f3." },
					{ uci = "f8d6", plan = "Black challenges your prized f4 Bishop!" },
					{ uci = "f4g3", cue = "Retreat to g3! If Black trades ...Bxg3, you recapture hxg3 and open the h-file for your Rook!", plan = "5. Bg3! Keeps the tension — ...Bxg3 hxg3 gives White a dream attacking h-file.", hint = "Tuck the Bishop back to g3 (invite hxg3!)." },
				},
			},
			{
				id = "london_c5",
				name = "Early ...c5 Challenge (c3 Anchor)",
				moves = {
					{ uci = "d2d4", cue = "Claim d4.", plan = "1. d4.", hint = "Queen's pawn." },
					{ uci = "d7d5", plan = "Symmetric reply." },
					{ uci = "c1f4", cue = "Develop Bf4 outside the pawn chain.", plan = "2. Bf4.", hint = "Bishop to f4." },
					{ uci = "c7c5", plan = "BRANCH! Black attacks d4 right away — threatening ...cxd4 and ...Qb6 targeting b2!" },
					{ uci = "e2e3", cue = "Guard d4 calmly with a pawn so ...cxd4 never loses central presence!", plan = "3. e3 keeps a solid pawn on d4 after ...cxd4 exd4.", hint = "Support d4 with the e-pawn." },
					{ uci = "b8c6", plan = "Black adds pressure on d4." },
					{ uci = "c2c3", cue = "Complete the London Pyramid (c3-d4-e3) — d4 is rock solid and Qb3/Nd2 are ready!", plan = "4. c3! Rock-solid triangle defending d4 and b2.", hint = "Complete the pyramid with c3." },
					{ uci = "g8f6", plan = "Black develops." },
					{ uci = "b1d2", cue = "Develop your Knight to d2 (keeping c3 free!) ready to reinforce Nf3 or swing to e5.", plan = "5. Nd2 keeps the pyramid healthy and prepares Bd3 + Ngf3.", hint = "Develop your queenside Knight without blocking c3." },
				},
			},
			{
				id = "london_jobava_kid",
				name = "Vs King's Indian (...Nf6 / ...g6 Attack)",
				moves = {
					{ uci = "d2d4", cue = "Claim d4.", plan = "1. d4.", hint = "Queen's pawn." },
					{ uci = "g8f6", plan = "BRANCH! Black plays an Indian setup instead of ...d5." },
					{ uci = "c1f4", cue = "Develop your signature Bishop to f4 right away!", plan = "2. Bf4.", hint = "Bishop to f4." },
					{ uci = "g7g6", plan = "Black fianchettos — setting up a King's Indian kingside fortress." },
					{ uci = "b1c3", cue = "Switch gears against ...g6: push for the e4 break with Nc3 + Qd2 + Bh6 to trade Black's dragon Bishop!", plan = "3. Nc3 prepares e4 and Qd2-Bh6 (the 150 Attack setup!).", hint = "Put your queenside Knight on c3 to prepare e4." },
					{ uci = "f8g7", plan = "Black completes the fianchetto." },
					{ uci = "e2e4", cue = "Claim the FULL center with e4 + d4!", plan = "4. e4 grabs space before Black breaks with ...d5.", hint = "Push e4!" },
					{ uci = "d7d6", plan = "Black stops e5 and prepares ...O-O." },
					{ uci = "d1d2", cue = "Connect your Queen with Bf4 to prepare Bh6 (trading off Black's precious g7 Bishop!) and O-O-O!", plan = "5. Qd2 sets up Bh6 + O-O-O for a sharp opposite-side attack.", hint = "Battery Queen behind f4 Bishop on d2." },
				},
			},
		},
	},

	-- =========================================================================
	-- 5. QUEEN'S GAMBIT (White)
	-- =========================================================================
	{
		id = "queens_gambit",
		eco = "D06-D37",
		name = "Queen's Gambit (Center & Minority Attack)",
		side = B.WHITE,
		tag = "Strategic · Championship Standard",
		summary = "Use the flank c-pawn to undermine Black's d5 stronghold, take central space, and crush with the Minority Attack or e4 break.",
		blueprint = {
			pawnStructure = "Challenge d5 with c4; in QGD, launch b4-b5 (Minority Attack) to create a backward c6 pawn!",
			kingSafety = "Castle kingside safely; beware the ...c5 break or ...Bb4+ checks in QGA.",
			bestPiece = "Your dark-squared Bishop (Bg5 pinning Nf6) and queenside Rooks on the open c-file.",
			middlegamePlan = "If 2...e6: pin with Bg5 + cxd5 + b4-b5. If 2...dxc4: grab the center with e4 + Bxc4!",
			watchOut = "After 2...dxc4, Black CANNOT safely cling to the c4 pawn with ...b5 (a4 / axb5 / Qf3 wins a Rook!).",
			tabiya = "d2d4 d7d5 c2c4",
			cueArrows = { "c2c4", "c1g5", "e2e4", "b2b4" },
			cueSquares = { "d5", "c4", "f6" },
		},
		lines = {
			{
				id = "qg_declined",
				name = "Queen's Gambit Declined (2...e6)",
				moves = {
					{ uci = "d2d4", cue = "Seize central d4.", plan = "1. d4.", hint = "Queen's pawn." },
					{ uci = "d7d5", plan = "Black meets you in the center." },
					{ uci = "c2c4", cue = "Offer a flank pawn to deflect Black's central d5 pawn and fight for e4/c5!", plan = "2. c4 — The Queen's Gambit (not a true sacrifice since Black can't hold c4!).", hint = "Attack d5 from the flank with your c-pawn." },
					{ uci = "e7e6", plan = "QGD: Black holds d5, boxing in their c8 Bishop!" },
					{ uci = "b1c3", cue = "Pile pressure onto d5 with your queenside Knight BEFORE blocking c4!", plan = "3. Nc3 pressures d5 and prepares e4.", hint = "Knight to c3 attacking d5." },
					{ uci = "g8f6", plan = "Black defends d5." },
					{ uci = "c1g5", cue = "Pin the defender of d5 (f6-Knight) to Black's Queen!", plan = "4. Bg5 creates intense pressure on d5 and prepares e3/cxd5.", hint = "Pin Nf6 to Black's Queen." },
					{ uci = "f8e7", plan = "Black breaks the pin." },
					{ uci = "e2e3", cue = "Solidify d4 and open f1-c4! Next plan: Nf3, Bd3/Rc1, O-O, and cxd5 + Minority Attack.", plan = "5. e3 keeps everything defended and readies your kingside.", hint = "Open your light-squared Bishop with e3." },
				},
			},
			{
				id = "qg_slav",
				name = "Slav Defense (2...c6)",
				moves = {
					{ uci = "d2d4", cue = "Seize central d4.", plan = "1. d4.", hint = "Queen's pawn." },
					{ uci = "d7d5", plan = "Black holds center." },
					{ uci = "c2c4", cue = "Offer the Queen's Gambit.", plan = "2. c4.", hint = "c4 pawn." },
					{ uci = "c7c6", plan = "BRANCH! Slav Defense: Black supports d5 with c6 so their c8 Bishop isn't trapped!" },
					{ uci = "g1f3", cue = "Develop flexibly — stop ...e5 and keep Ne5/cxd5 options ready.", plan = "3. Nf3 is the cleanest response vs the Slav.", hint = "Develop your kingside Knight first." },
					{ uci = "g8f6", plan = "Black develops." },
					{ uci = "b1c3", cue = "Press d5!", plan = "4. Nc3 puts maximum pressure on d5.", hint = "Develop Nc3." },
					{ uci = "d5c4", plan = "Black finally takes c4 to play ...Bf5." },
					{ uci = "a2a4", cue = "STOP 5...b5! Black wanted ...b5 to hold the extra pawn — stop it cold with a4!", plan = "5. a4! Classic Slav stopper: kills ...b5 so White comfortably wins c4 back with e3/Bxc4.", hint = "Prevent ...b5 on the queenside right away!" },
				},
			},
			{
				id = "qg_accepted",
				name = "Queen's Gambit Accepted (2...dxc4)",
				moves = {
					{ uci = "d2d4", cue = "Seize d4.", plan = "1. d4.", hint = "Queen's pawn." },
					{ uci = "d7d5", plan = "Center challenge." },
					{ uci = "c2c4", cue = "Offer c4.", plan = "2. c4.", hint = "c4 pawn." },
					{ uci = "d5c4", plan = "BRANCH! Black surrenders the center by capturing c4!" },
					{ uci = "e2e4", cue = "Black gave up d5 — grab the ENTIRE center immediately with both pawns and attack c4 with Bf1!", plan = "3. e4! Takes full central control (note 3. Nf3 is safer vs 3...e5; e4 is the sharp mainline!).", hint = "Grab the center with e4!" },
					{ uci = "e7e5", plan = "Black strikes back at d4 immediately." },
					{ uci = "g1f3", cue = "Guard d4 and develop — ignore c4 while keeping strong central tension!", plan = "4. Nf3 develops and keeps e5 under pressure.", hint = "Develop Nf3 guarding d4." },
					{ uci = "e5d4", plan = "Black trades center pawns." },
					{ uci = "f1c4", cue = "Recapture the c4 pawn while putting your Bishop on the deadly a2-g8 diagonal aiming at f7!", plan = "5. Bxc4 leaves White with huge lead in development and open lines.", hint = "Recapture c4 with your Bishop!" },
				},
			},
		},
	},

	-- =========================================================================
	-- 6. VIENNA GAMBIT (White)
	-- =========================================================================
	{
		id = "vienna",
		eco = "C25-C29",
		name = "Vienna Game & Gambit (Sharp e4 Attack)",
		side = B.WHITE,
		tag = "Aggressive · King's Gambit Improved",
		summary = "Play 2. Nc3 before f4 so Black CANNOT play the annoying 3...Qh4+ check, then smash Black if they accept 3...exf4!",
		blueprint = {
			pawnStructure = "Use the f2-f4 break to tear open the f-file for your castled Rook; push e4-e5 vs ...exf4!",
			kingSafety = "2. Nc3 covers e4 and blocks ...Qh4+ (after Nf3), letting you attack safely!",
			bestPiece = "Light-squared Bishop on c4 + f-file Rook after O-O + Qe2/Nf3.",
			middlegamePlan = "If 3...exf4: play 4. e5! chasing Nf6 back to g8! If 3...d5 (soundest): 4. fxe5 Nxe4 5. Nf3 and slow attack.",
			watchOut = "If Black plays 2...Nc6 instead of 2...Nf6 (Copycat), avoid f4 traps unless ready — play 3. Bc4 + d3!",
			tabiya = "e2e4 e7e5 b1c3",
			cueArrows = { "f2f4", "e4e5", "f1c4" },
			cueSquares = { "f4", "e5", "f7" },
		},
		lines = {
			{
				id = "vienna_trap_exf4",
				name = "Accepted Trap: 3...exf4 4. e5! (+1.6)",
				moves = {
					{ uci = "e2e4", cue = "Open the center.", plan = "1. e4.", hint = "King's pawn." },
					{ uci = "e7e5", plan = "Black mirrors." },
					{ uci = "b1c3", cue = "Guard e4 and prepare f4 safely without blocking your Queen's f-pawn!", plan = "2. Nc3 — The Vienna Game.", hint = "Develop queenside Knight first." },
					{ uci = "g8f6", plan = "Black attacks e4." },
					{ uci = "f2f4", cue = "Launch the Vienna Gambit! Attack e5 directly — notice 3...Qh4+ isn't possible after ...Nf6 blocks or later!", plan = "3. f4! Strikes e5; if Black takes ...exf4, e4-e5 wins huge tempo!", hint = "Push the f-pawn to attack e5." },
					{ uci = "e5f4", plan = "MISTAKE by Black! Taking f4 walks straight into a brutal central kick!" },
					{ uci = "e4e5", cue = "Kick the f6 Knight IMMEDIATELY! Black has no good square and must retreat all the way to g8!", plan = "4. e5! Chases Nf6 out of play (Stockfish +1.56 for White!).", hint = "Push e5 to attack the Knight!" },
					{ uci = "d8e7", plan = "Black pins e5 trying to survive." },
					{ uci = "d1e2", cue = "Unpin e5 with Qe2! Now Nf6 STILL has to crawl back to g8!", plan = "5. Qe2 breaks the pin; after 5...Ng8 6. Nf3 White dominates.", hint = "Step behind e5 with your Queen." },
				},
			},
			{
				id = "vienna_gambit_d5",
				name = "Best Defense: 3...d5 Counter",
				moves = {
					{ uci = "e2e4", cue = "Open game.", plan = "1. e4.", hint = "e4 push." },
					{ uci = "e7e5", plan = "Symmetrical." },
					{ uci = "b1c3", cue = "Vienna setup.", plan = "2. Nc3.", hint = "Knight to c3." },
					{ uci = "g8f6", plan = "Black attacks e4." },
					{ uci = "f2f4", cue = "Strike with f4!", plan = "3. f4.", hint = "f4 gambit." },
					{ uci = "d7d5", plan = "BRANCH! Black knows theory — countering in the center (the ONLY sound reply!)." },
					{ uci = "f4e5", cue = "Capture on e5 to drive Black's Knight into an outpost decision.", plan = "4. fxe5 hits f6.", hint = "Take on e5 with the f-pawn." },
					{ uci = "f6e4", plan = "Black hops into e4." },
					{ uci = "g1f3", cue = "Do NOT grab e4 with Nxe4?? (Wait: 5. Nxe4 dxe4 leaves e4 awkward; 5. Nf3 calmly develops and guards h4/d4!)", plan = "5. Nf3! Guards Qh4+ and readies d3 / Qe2 to challenge e4.", hint = "Develop your kingside Knight calmly to f3." },
				},
			},
			{
				id = "vienna_copycat",
				name = "Copycat Line (2...Nc6 3. Bc4)",
				moves = {
					{ uci = "e2e4", cue = "Open game.", plan = "1. e4.", hint = "e4 push." },
					{ uci = "e7e5", plan = "Symmetrical." },
					{ uci = "b1c3", cue = "Vienna Game.", plan = "2. Nc3.", hint = "Knight to c3." },
					{ uci = "b8c6", plan = "BRANCH! Black copies you without ...Nf6 — if 3. f4?! Black plays 3...exf4 4. Nf3 g5!" },
					{ uci = "f1c4", cue = "Since Black played ...Nc6, transpose into a super sharp Bc4 setup targeting f7!", plan = "3. Bc4 aims at f7 (if 3...Bc5 4. Qg4!! hits g7!).", hint = "Aim your Bishop at f7." },
					{ uci = "g8f6", plan = "Black stops Qg4." },
					{ uci = "d2d3", cue = "Now f2-f4 is BACK on the menu! Prepare f4 safely by guarding e4 with d3.", plan = "4. d3 opens c1-h6 and sets up f2-f4 next turn!", hint = "Guard e4 with d3 before pushing f4." },
				},
			},
		},
	},

	-- =========================================================================
	-- 7. ALIEN GAMBIT VS CARO-KANN (White) — Honest Stockfish Warning!
	-- =========================================================================
	{
		id = "alien",
		eco = "B15",
		name = "Alien Gambit vs Caro-Kann (6. Nxf7!?)",
		side = B.WHITE,
		tag = "Tricky Practical Trap · ⚠️ -1.4 Stockfish",
		summary = "Lure Black into 5...h6 against your g5 Knight, then SACRIFICE it on f7 to drag Black's King into the center! Objectively unsound (-1.4/-2.7), practically lethal in fast games.",
		blueprint = {
			pawnStructure = "Sacrifice a full piece for ONLY the f7 pawn — speed and checks are EVERYTHING!",
			kingSafety = "Black's King loses castling rights on f7! Never let Black trade Queens or play ...Be7/O-O.",
			bestPiece = "Bc4+ (cuts across the open a2-g8 diagonal), Qf3, and Ne4/d2-f3 charging into e5!",
			middlegamePlan = "After 6. Nxf7 Kxf7 7. Bc4+, drag the King with checks: Qf3 / Ne5+ / O-O / Bf4!",
			watchOut = "⚠️ Honesty check: Stockfish rates Black ~-1.4 to -2.7 after best defense (7...e6 & ...c5). Play this as a fun surprise blitz weapon, NEVER trade Queens!",
			tabiya = "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4g5 h7h6 g5f7",
			cueArrows = { "e4g5", "g5f7", "f1c4", "d1f3" },
			cueSquares = { "f7", "c4", "e6" },
		},
		lines = {
			{
				id = "alien_main_e6",
				name = "Main King Hunt (7...e6)",
				moves = {
					{ uci = "e2e4", cue = "Seize center.", plan = "1. e4.", hint = "King's pawn." },
					{ uci = "c7c6", plan = "Black chooses the Caro-Kann." },
					{ uci = "d2d4", cue = "Grab full center vs Caro-Kann!", plan = "2. d4 builds e4+d4.", hint = "Push d4." },
					{ uci = "d7d5", plan = "Black challenges e4." },
					{ uci = "b1c3", cue = "Defend e4 with a Knight (Nd2 also works!).", plan = "3. Nc3 guards e4.", hint = "Knight to c3." },
					{ uci = "d5e4", plan = "Black captures on e4." },
					{ uci = "c3e4", cue = "Recapture with a central Knight!", plan = "4. Nxe4.", hint = "Take with Knight." },
					{ uci = "g8f6", plan = "Black challenges Ne4 (Tartakower setup)." },
					{ uci = "e4g5", cue = "Instead of trading on f6, leap forward onto g5 eyeing the tender f7 square!", plan = "5. Ng5 threatens Nxf7 and tempts Black to kick it with ...h6.", hint = "Jump your Knight aggressively toward f7!" },
					{ uci = "h7h6", plan = "THE BAIT! Black tries to kick Ng5 — walking straight into the Alien Gambit!" },
					{ uci = "g5f7", cue = "IGNITE THE ALIEN GAMBIT! Fork Black's Queen and Rook on f7 — forcing ...Kxf7!", plan = "6. Nxf7!? Unsound by engine (-1.4/-2.7), terrifying over the board!", hint = "Sacrifice the attacked Knight on f7!" },
					{ uci = "e8f7", plan = "Forced — else Black loses Queen or Rook." },
					{ uci = "f1c4", cue = "Drag Black's King into the crossfire with an immediate developing CHECK!", plan = "7. Bc4+ forces Black's King to step or weaken dark squares.", hint = "Check the exposed f7 King with your Bishop!" },
					{ uci = "e7e6", plan = "Black blocks the check (note: leaves e6 pawn backward!)." },
					{ uci = "g1f3", cue = "Rush your final minor piece into the hunt — eyeing e5+ against the stranded King!", plan = "8. Nf3 readies Ne5+ and O-O / Qe2 to keep attacking e6.", hint = "Develop your kingside Knight toward the e5 outpost." },
				},
			},
			{
				id = "alien_ke8_retreat",
				name = "King Scampers Back (7...Ke8)",
				moves = {
					{ uci = "e2e4", cue = "Claim center.", plan = "1. e4.", hint = "e4 push." },
					{ uci = "c7c6", plan = "Caro-Kann." },
					{ uci = "d2d4", cue = "Build center.", plan = "2. d4.", hint = "d4 push." },
					{ uci = "d7d5", plan = "Challenge e4." },
					{ uci = "b1c3", cue = "Defend e4.", plan = "3. Nc3.", hint = "Nc3." },
					{ uci = "d5e4", plan = "Take e4." },
					{ uci = "c3e4", cue = "Recapture.", plan = "4. Nxe4.", hint = "Nxe4." },
					{ uci = "g8f6", plan = "Challenge Knight." },
					{ uci = "e4g5", cue = "Eye f7!", plan = "5. Ng5.", hint = "Ng5." },
					{ uci = "h7h6", plan = "Bait taken." },
					{ uci = "g5f7", cue = "Sacrifice on f7!", plan = "6. Nxf7!?", hint = "Nxf7!" },
					{ uci = "e8f7", plan = "Forced capture." },
					{ uci = "f1c4", cue = "Check immediately!", plan = "7. Bc4+.", hint = "Bc4+." },
					{ uci = "f7e8", plan = "BRANCH! Black tries running home to e8 — now castling is permanently lost!" },
					{ uci = "g1f3", cue = "Develop fast — with Black uncastled, Stockfish evaluates this nearly EQUAL (-0.11) despite the piece down!", plan = "8. Nf3 locks in Ne5/O-O/Qd3 pressure; Black struggles to untangle!", hint = "Bring Nf3 straight toward e5." },
				},
			},
			{
				id = "alien_bf5_avoid",
				name = "If Black Plays Classical 4...Bf5",
				moves = {
					{ uci = "e2e4", cue = "Center.", plan = "1. e4.", hint = "e4." },
					{ uci = "c7c6", plan = "Caro-Kann." },
					{ uci = "d2d4", cue = "Center.", plan = "2. d4.", hint = "d4." },
					{ uci = "d7d5", plan = "Challenge." },
					{ uci = "b1c3", cue = "Defend e4.", plan = "3. Nc3.", hint = "Nc3." },
					{ uci = "d5e4", plan = "Capture." },
					{ uci = "c3e4", cue = "Recapture.", plan = "4. Nxe4.", hint = "Nxe4." },
					{ uci = "c8f5", plan = "BRANCH! No ...Nf6 yet — Black develops Classical 4...Bf5!" },
					{ uci = "e4g3", cue = "Don't let Bf5 relax! Kick the Bishop immediately with tempo!", plan = "5. Ng3 attacks Bf5 cleanly.", hint = "Hit the Bishop with your Knight." },
					{ uci = "f5g6", plan = "Black drops back to g6." },
					{ uci = "h2h4", cue = "Still aggressive! Threaten h5 trapping the g6 Bishop (Tal/Classical Bayonet attack)!", plan = "6. h4! Forces 6...h6 and gives White +0.64 advantage.", hint = "March your h-pawn to threaten trapping Bg6!" },
				},
			},
		},
	},

	-- =========================================================================
	-- 8. CARO-KANN DEFENSE (Black)
	-- =========================================================================
	{
		id = "caro_kann",
		eco = "B10-B18",
		name = "Caro-Kann Defense (Rock-Solid Counter)",
		side = B.BLACK,
		tag = "Black Repertoire · Sound Fortress",
		summary = "Meet 1. e4 with c6 + d5, solve your light-squared Bishop BEFORE playing ...e6, and shatter White's center with ...c5!",
		blueprint = {
			pawnStructure = "Use ...c6 to guard d5, solve Bc8 to f5/g4 BEFORE ...e6, then break with ...c5 against White's d4!",
			kingSafety = "Super safe kingside (O-O), NO weak f7 diagonal like e4-e5 games!",
			bestPiece = "Your light-squared Bishop (Bf5 -> g6) outside the pawn chain!",
			middlegamePlan = "Against Advance (3. e5): play 3...Bf5 + ...e6 + ...c5! Against Mainline (4. Nxe4): 4...Bf5 -> ...Nd7 -> ...Ngf6!",
			watchOut = "NEVER play 4...Nf6 5. Ng5 h6?? allowing the Alien Gambit (if 4...Nf6 5. Nxf6+, recapture ...exf6 or ...gxf6; or simply play Classical 4...Bf5!).",
			tabiya = "e2e4 c7c6 d2d4 d7d5",
			cueArrows = { "c7c6", "d7d5", "c8f5", "c6c5" },
			cueSquares = { "d5", "f5", "c5" },
		},
		lines = {
			{
				id = "caro_classical",
				name = "Classical Mainline (4. Nxe4 Bf5)",
				moves = {
					{ uci = "e2e4", plan = "White claims center." },
					{ uci = "c7c6", cue = "Prepare ...d5 with a pawn so White can't chase your Queen around after ...dxd4!", plan = "1...c6 — Caro-Kann Defense.", hint = "Support the d5 push with your c-pawn." },
					{ uci = "d2d4", plan = "White builds a full center." },
					{ uci = "d7d5", cue = "Challenge e4 immediately!", plan = "2...d5 strikes the center cleanly.", hint = "Push d5!" },
					{ uci = "b1c3", plan = "White defends e4." },
					{ uci = "d5e4", cue = "Release tension on e4 so your c8 Bishop gets a clear diagonal!", plan = "3...dxe4 trades pawns to open up c8-f5.", hint = "Capture White's e4 pawn." },
					{ uci = "c3e4", plan = "White centralizes the Knight." },
					{ uci = "c8f5", cue = "Golden rule of the Caro-Kann: get your light-squared Bishop OUTSIDE before playing ...e6!", plan = "4...Bf5 develops with tempo hitting Ne4 and side-steps all Ng5/Nxf7 tricks!", hint = "Develop your light-squared Bishop with tempo against Ne4." },
					{ uci = "e4g3", plan = "White attacks your Bishop." },
					{ uci = "f5g6", cue = "Keep your prized Bishop alive on g6 — ready for ...Nd7, ...e6, ...Ngf6, ...c5!", plan = "5...Bg6 maintains a strong diagonal and rock-solid structure.", hint = "Tuck the Bishop safely onto g6." },
				},
			},
			{
				id = "caro_advance",
				name = "Advance Variation (3. e5 Bf5 + ...c5)",
				moves = {
					{ uci = "e2e4", plan = "Center." },
					{ uci = "c7c6", cue = "Prepare ...d5.", plan = "1...c6.", hint = "c6 push." },
					{ uci = "d2d4", plan = "Center." },
					{ uci = "d7d5", cue = "Challenge e4.", plan = "2...d5.", hint = "d5 push." },
					{ uci = "e4e5", plan = "BRANCH! White locks the center (Advance Variation) hoping to cramp you!" },
					{ uci = "c8f5", cue = "Unlike the French Defense, your c8 Bishop is NOT trapped behind e6! Get it outside right now!", plan = "3...Bf5 claims the h7-b1 diagonal before closing the gate with ...e6.", hint = "Develop your light-squared Bishop outside to f5!" },
					{ uci = "g1f3", plan = "White develops quietly." },
					{ uci = "e7e6", cue = "Now close the door cleanly — locking your Bishop OUTSIDE and opening f8-e7/c5!", plan = "4...e6 supports d5 and frees Be7.", hint = "Play e6 now that your Bishop is outside." },
					{ uci = "f1e2", plan = "White prepares to castle." },
					{ uci = "c6c5", cue = "Strike the base of White's pawn chain (d4) immediately! Don't play passively!", plan = "5...c5! Essential Caro-Kann pawn break fighting back at White's d4 base.", hint = "Push c5 to undermine d4!" },
				},
			},
			{
				id = "caro_exchange",
				name = "Exchange Variation (3. exd5)",
				moves = {
					{ uci = "e2e4", plan = "Center." },
					{ uci = "c7c6", cue = "Prepare ...d5.", plan = "1...c6.", hint = "c6 push." },
					{ uci = "d2d4", plan = "Center." },
					{ uci = "d7d5", cue = "Challenge e4.", plan = "2...d5.", hint = "d5 push." },
					{ uci = "e4d5", plan = "BRANCH! White plays the Exchange Variation." },
					{ uci = "c6d5", cue = "Recapture with the c-pawn to open the c-file and activate Nc6 + Bf5/Bg4!", plan = "3...cxd5 opens the c-file for your Rook and avoids trapping your own pieces.", hint = "Recapture with the c6 pawn." },
					{ uci = "f1d3", plan = "White controls b1-h7." },
					{ uci = "b8c6", cue = "Pressure d4 right away — forcing White into c3!", plan = "4...Nc6 attacks d4 immediately.", hint = "Develop your Knight to attack d4." },
					{ uci = "c2c3", plan = "White defends d4." },
					{ uci = "g8f6", cue = "Develop smoothly toward ...Bg4 (pinning f3) or ...Qc7 + ...e6!", plan = "5...Nf6 prepares ...Bg4 / ...g6 with a harmonious position.", hint = "Develop kingside Knight to f6." },
				},
			},
		},
	},

	-- =========================================================================
	-- 9. SICILIAN NAJDORF (Black)
	-- =========================================================================
	{
		id = "najdorf",
		eco = "B90-B97",
		name = "Sicilian Najdorf (5...a6 Dynamite)",
		side = B.BLACK,
		tag = "Black Repertoire · Bobby Fischer Favorite",
		summary = "Create an asymmetrical battle with 1...c5, control b5 with 5...a6, then strike with ...e5 (hole vs pressure) or ...e6 + ...b5!",
		blueprint = {
			pawnStructure = "2 extra central pawns after ...cxd4; fight back with the ...d5 or ...e5 pawn breaks and ...b5 queenside expansion!",
			kingSafety = "Often wait before castling or castle into ...Be7 + O-O while generating c-file counterplay with ...Rc8!",
			bestPiece = "Your c8 Bishop (to e6/b7), Knight on c6/d7, and heavy artillery along the half-open c-file!",
			middlegamePlan = "In the Najdorf (5...a6), respond to White's 6th move: vs 6. Be2 -> 6...e5!; vs 6. Bg5/Bc4 -> 6...e6!",
			watchOut = "Don't play 6...e5 against 6. Bg5! (6. Bg5 e6 stops White's pieces from dominating d5 while guarding f6!).",
			tabiya = "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6",
			cueArrows = { "c7c5", "a7a6", "e7e5", "b7b5" },
			cueSquares = { "c5", "d5", "b5" },
		},
		lines = {
			{
				id = "najdorf_e5",
				name = "Classical / 6. Be2 -> 6...e5! Central Grab",
				moves = {
					{ uci = "e2e4", plan = "White plays 1. e4." },
					{ uci = "c7c5", cue = "Fight asymmetrically for d4 right from move 1 (Sicilian Defense)!", plan = "1...c5 imbalances the game immediately and secures a future half-open c-file.", hint = "Challenge d4 with a flank pawn." },
					{ uci = "g1f3", plan = "White prepares d4." },
					{ uci = "d7d6", cue = "Control e5 and guard c5/e5 before revealing your setup.", plan = "2...d6 stops e4-e5 and opens your c8 Bishop.", hint = "Support e5/c5 with d6." },
					{ uci = "d2d4", plan = "White opens the Sicilian!" },
					{ uci = "c5d4", cue = "Trade your flank c-pawn for White's central d-pawn — netting a 2-to-1 center pawn majority!", plan = "3...cxd4 trades flank pawn for center pawn.", hint = "Capture on d4!" },
					{ uci = "f3d4", plan = "White centralizes." },
					{ uci = "g8f6", cue = "Develop with tempo attacking White's unguarded e4 pawn!", plan = "4...Nf6 forces White to defend e4.", hint = "Attack e4 with your Knight." },
					{ uci = "b1c3", plan = "White defends e4." },
					{ uci = "a7a6", cue = "Play the Najdorf! Take away b5 from ALL of White's pieces while preparing ...e5 / ...b5!", plan = "5...a6! Stops Bb5+ and Ndb5/Ncb5 while staying 100% flexible.", hint = "Prevent pieces from landing on b5!" },
					{ uci = "f1e2", plan = "BRANCH! White chooses the calm Classical 6. Be2." },
					{ uci = "e7e5", cue = "Now that White's Knight can't jump to b5 and Be2 isn't pressing d5 yet, seize center space and kick Nd4!", plan = "6...e5! Gains instant center space; you plan ...Be7, ...O-O, ...Be6, and ...d5!", hint = "Kick the d4 Knight with e5!" },
					{ uci = "d4b3", plan = "White retreats the Knight." },
					{ uci = "f8e7", cue = "Develop smoothly and prepare kingside castling (then ...Be6 + ...Rc8!).", plan = "7...Be7 prepares O-O and fights back cleanly.", hint = "Develop your dark-squared Bishop." },
				},
			},
			{
				id = "najdorf_bg5",
				name = "Sharp 6. Bg5 -> 6...e6! Wall",
				moves = {
					{ uci = "e2e4", plan = "1. e4." },
					{ uci = "c7c5", cue = "Sicilian!", plan = "1...c5.", hint = "c5 push." },
					{ uci = "g1f3", plan = "White develops." },
					{ uci = "d7d6", cue = "Control e5.", plan = "2...d6.", hint = "d6." },
					{ uci = "d2d4", plan = "Open center." },
					{ uci = "c5d4", cue = "Trade flank for center.", plan = "3...cxd4.", hint = "cxd4." },
					{ uci = "f3d4", plan = "Recapture." },
					{ uci = "g8f6", cue = "Attack e4.", plan = "4...Nf6.", hint = "Nf6." },
					{ uci = "b1c3", plan = "Defend e4." },
					{ uci = "a7a6", cue = "Control b5 (Najdorf!).", plan = "5...a6.", hint = "a6." },
					{ uci = "c1g5", plan = "BRANCH! White plays the razor-sharp 6. Bg5 threatening Bxf6 + Nd5!" },
					{ uci = "e7e6", cue = "White threatens Bxf6 followed by Nd5! Guard d5 and prepare to unpin with ...Be7!", plan = "6...e6! Essential shield blocking Bxf6/Nd5 disasters (remember: NEVER 6...e5?! vs Bg5!).", hint = "Shield d5 and f6 with a small central pawn step." },
					{ uci = "f2f4", plan = "White prepares e5 / Qf3." },
					{ uci = "f8e7", cue = "Break the pin on your Knight and ready castling or ...h6 / ...Qc7 counterplay.", plan = "7...Be7 unpins Nf6 cleanly (Stockfish evaluates ~0.0 equal!).", hint = "Break the pin with your dark-squared Bishop." },
				},
			},
			{
				id = "najdorf_bc4",
				name = "Fischer-Sozin 6. Bc4 -> 6...e6 + ...b5!",
				moves = {
					{ uci = "e2e4", plan = "1. e4." },
					{ uci = "c7c5", cue = "Sicilian.", plan = "1...c5.", hint = "c5." },
					{ uci = "g1f3", plan = "Develop." },
					{ uci = "d7d6", cue = "Control e5.", plan = "2...d6.", hint = "d6." },
					{ uci = "d2d4", plan = "Open Sicilian." },
					{ uci = "c5d4", cue = "Take center pawn.", plan = "3...cxd4.", hint = "cxd4." },
					{ uci = "f3d4", plan = "Recapture." },
					{ uci = "g8f6", cue = "Attack e4.", plan = "4...Nf6.", hint = "Nf6." },
					{ uci = "b1c3", plan = "Guard e4.", plan = "5. Nc3.", hint = "Nc3." },
					{ uci = "a7a6", cue = "Najdorf!", plan = "5...a6.", hint = "a6." },
					{ uci = "f1c4", plan = "BRANCH! White aims directly at e6/f7 with 6. Bc4!" },
					{ uci = "e7e6", cue = "Shut down the Bc4 diagonal immediately before it hits f7!", plan = "6...e6 blunts Bc4 cold — a key lesson vs every e4/Bc4 Sicilian!", hint = "Blunt the a2-g8 diagonal with your e-pawn!" },
					{ uci = "c4b3", plan = "White steps back anticipating ...b5." },
					{ uci = "b7b5", cue = "You already played ...a6! Launch your queenside storm with ...b5 hitting e4 via ...Bb7!", plan = "7...b5! Expands with tempo threatening ...b4 undermining e4.", hint = "Expand on the queenside supported by a6!" },
				},
			},
		},
	},

	-- =========================================================================
	-- 10. KING'S INDIAN DEFENSE (Black)
	-- =========================================================================
	{
		id = "kids",
		eco = "E60-E90",
		name = "King's Indian Defense (Dynamic Counterattack)",
		side = B.BLACK,
		tag = "Black Repertoire · Kasparov & Fischer Style",
		summary = "Let White build a big center, fianchetto your Dragon Bishop, castle safely, then counter-strike White's center with ...e5 (or ...c5) and storm the Kingside!",
		blueprint = {
			pawnStructure = "Against classical e4+d4+c4, strike with ...e5! Against Samisch (f3), strike with ...c5 (or ...e5)!",
			kingSafety = "Tuck your King safely inside the g7-fianchetto shelter; in locked e5/d5 structures, unleash ...f5-f4 + ...g5-g4!",
			bestPiece = "Your fianchetto Bishop on g7 rakes the whole h8-a1 diagonal!",
			middlegamePlan = "Complete Nf6-g6-Bg7-d6-O-O FIRST, then strike the center with ...e5 (or ...c5) before launching kingside pawns!",
			watchOut = "Remember: NEVER strike ...e5 BEFORE ...d6 and ...Bg7 (else White pushes d5/dxe5 trapping your Knight/King!).",
			tabiya = "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6",
			cueArrows = { "g7f6", "e7e5", "f7f5", "c7c5" },
			cueSquares = { "g7", "e5", "d4" },
		},
		lines = {
			{
				id = "kid_classical",
				name = "Classical KID (5. Nf3 -> 6...e5!)",
				moves = {
					{ uci = "d2d4", plan = "White opens d4." },
					{ uci = "g8f6", cue = "Stop 2. e4 immediately and stay hyper-flexible!", plan = "1...Nf6 stops e4 on move 1 and invites an Indian battle.", hint = "Develop your kingside Knight to control e4." },
					{ uci = "c2c4", plan = "White claims queenside space." },
					{ uci = "g7g6", cue = "Prepare to fianchetto your dark-squared Bishop onto the long h8-a1 diagonal!", plan = "2...g6 begins the King's Indian fortress.", hint = "Prepare a kingside fianchetto." },
					{ uci = "b1c3", plan = "White prepares e4." },
					{ uci = "f8g7", cue = "Put your Bishop on g7 aiming right through d4!", plan = "3...Bg7 fires across the long diagonal and clears O-O.", hint = "Fianchetto your Bishop to g7." },
					{ uci = "e2e4", plan = "White claims the classical center (e4+d4+c4)." },
					{ uci = "d7d6", cue = "CRITICAL: Stop White from pushing e5 and kicking your Knight! Always play ...d6 before ...e5!", plan = "4...d6 holds e5 and supports ...e5 next!", hint = "Stop e4-e5 first with your d-pawn!" },
					{ uci = "g1f3", plan = "White develops classically." },
					{ uci = "e8g8", cue = "Tuck your King safely away before opening central action!", plan = "5...O-O completes safety — now you are ready for the central break.", hint = "Castle kingside!" },
					{ uci = "f1e2", plan = "White prepares to castle." },
					{ uci = "e7e5", cue = "NOW strike the center! Challenge d4 immediately — if White locks with d5, you launch ...Nh5 + ...f5!", plan = "6...e5! The signature King's Indian break!", hint = "Challenge d4 with the e-pawn break!" },
				},
			},
			{
				id = "kid_samisch",
				name = "Vs Samisch 5. f3 -> ...c5! Strike",
				moves = {
					{ uci = "d2d4", plan = "1. d4." },
					{ uci = "g8f6", cue = "Control e4.", plan = "1...Nf6.", hint = "Nf6." },
					{ uci = "c2c4", plan = "2. c4." },
					{ uci = "g7g6", cue = "Prepare fianchetto.", plan = "2...g6.", hint = "g6." },
					{ uci = "b1c3", plan = "3. Nc3." },
					{ uci = "f8g7", cue = "Fianchetto Bishop.", plan = "3...Bg7.", hint = "Bg7." },
					{ uci = "e2e4", plan = "4. e4." },
					{ uci = "d7d6", cue = "Stop e5!", plan = "4...d6.", hint = "d6." },
					{ uci = "f2f3", plan = "BRANCH! White plays the aggressive Samisch (5. f3) preparing Be3, Qd2, and g4-h4!" },
					{ uci = "e8g8", cue = "Get castled before counter-striking White's pawn structure!", plan = "5...O-O.", hint = "Castle kingside." },
					{ uci = "c1e3", plan = "White builds the Samisch wall." },
					{ uci = "c7c5", cue = "Because White skipped Nf3 and pushed f3, punish their loose dark squares & d4 with a Benoni-style ...c5 break!", plan = "6...c5! Challenges White's overextended center (after 7. dxc5 dxc5 or 7. Nge2 Nc6, Black gets huge play!).", hint = "Challenge d4 from the flank with c5!" },
				},
			},
			{
				id = "kid_vs_london",
				name = "Vs London System (2. Bf4)",
				moves = {
					{ uci = "d2d4", plan = "1. d4." },
					{ uci = "g8f6", cue = "Control e4.", plan = "1...Nf6.", hint = "Nf6." },
					{ uci = "c1f4", plan = "BRANCH! White goes for the London System instead of c4." },
					{ uci = "g7g6", cue = "Stick to your King's Indian Dragon plan — ...Bg7 will slice cleanly across d4!", plan = "2...g6 keeps your setup flexible and solid vs the London.", hint = "Fianchetto g6." },
					{ uci = "b1c3", plan = "White plays Nc3 eyeing e4." },
					{ uci = "f8g7", cue = "Put your Bishop on g7!", plan = "3...Bg7.", hint = "Bg7." },
					{ uci = "e2e3", plan = "White plays solidly." },
					{ uci = "d7d6", cue = "Support a future ...e5 break (or ...c5) while keeping your pieces coordinated!", plan = "4...d6 holds e5.", hint = "Support e5 with d6." },
					{ uci = "g1f3", plan = "White develops." },
					{ uci = "e8g8", cue = "Castle to safety, ready to strike with ...c5 or ...Nbd7-e5!", plan = "5...O-O reaches a healthy King's Indian setup (~+0.4 balanced).", hint = "Castle kingside." },
				},
			},
		},
	},

	-- =========================================================================
	-- 11. CATALAN OPENING (White)
	-- =========================================================================
	{
		id = "catalan",
		eco = "E00-E09",
		name = "Catalan Opening (Fianchetto Squeeze)",
		side = B.WHITE,
		tag = "Grandmaster · Positional Squeeze",
		summary = "Combine 1. d4 2. c4 with a radiant g2 Bishop pressuring Black's entire queenside along the long diagonal.",
		blueprint = {
			pawnStructure = "Push d4 + c4 + g3; play e4 when Black surrenders the center, or target c7/b7 with Ne5 + Bg2.",
			kingSafety = "Castle early (O-O) behind your safe fianchettoed g2 Bishop.",
			bestPiece = "Your g2 'Catalan Dragon' Bishop — it controls b7/a8 and often outlasts every opponent minor piece!",
			middlegamePlan = "If Black takes ...dxc4, win it back harmoniously with Qa4+ / Qxc4 or Ne5. If Closed, expand with e4 or b3-Bb2.",
			watchOut = "In Open Catalan (...dxc4), don't panic to grab c4 immediately — finish development first!",
			tabiya = "d2d4 g8f6 c2c4 e7e6 g2g3",
			cueArrows = { "g2b7", "d1a4", "e2e4", "g1f3" },
			cueSquares = { "g2", "d4", "c4" },
		},
		lines = {
			{
				id = "catalan_open",
				name = "Open Catalan (4...dxc4)",
				moves = {
					{ uci = "d2d4", cue = "Claim the center with your Queen's pawn.", plan = "1. d4 seizes d4 and e5.", hint = "Push the d-pawn two squares." },
					{ uci = "g8f6", plan = "Black develops and stops 2. e4." },
					{ uci = "c2c4", cue = "Expand on the queenside and challenge d5.", plan = "2. c4 grabs space.", hint = "Push c2-c4." },
					{ uci = "e7e6", plan = "Black prepares ...d5 and ...Be7." },
					{ uci = "g2g3", cue = "Prepare to fianchetto your light-squared Bishop onto the unstoppable a8-h1 diagonal!", plan = "3. g3 launches the Catalan.", hint = "Push g2-g3." },
					{ uci = "d7d5", plan = "Black fights for d5." },
					{ uci = "f1g2", cue = "Place your Bishop on g2 aiming directly down toward c6 and b7.", plan = "4. Bg2 pins down Black's queenside development.", hint = "Fianchetto your Bishop to g2." },
					{ uci = "d5c4", plan = "BRANCH! Black plays Open Catalan (4...dxc4) grabbing the pawn." },
					{ uci = "g1f3", cue = "Stay calm! Develop Nf3 first to prepare castling — Black cannot hold c4 for long.", plan = "5. Nf3 prevents ...Nc6/e5 tricks and gets ready to castle.", hint = "Develop your kingside Knight." },
					{ uci = "f8e7", plan = "Black develops." },
					{ uci = "e1g1", cue = "Tuck your King safely away before reclaiming c4 with Qc2 or Na3.", plan = "6. O-O reaches the elite Grandmaster Open Catalan setup.", hint = "Castle kingside." },
				},
			},
			{
				id = "catalan_closed",
				name = "Closed Catalan (4...Be7)",
				moves = {
					{ uci = "d2d4", cue = "Open with d4.", plan = "1. d4.", hint = "Push d4." },
					{ uci = "g8f6", plan = "Black plays Nf6." },
					{ uci = "c2c4", cue = "Expand with c4.", plan = "2. c4.", hint = "Push c4." },
					{ uci = "e7e6", plan = "Black holds solidly." },
					{ uci = "g2g3", cue = "Launch the Catalan fianchetto.", plan = "3. g3.", hint = "Push g3." },
					{ uci = "d7d5", plan = "Black stakes out d5." },
					{ uci = "f1g2", cue = "Place the Dragon Bishop on g2.", plan = "4. Bg2.", hint = "Bishop to g2." },
					{ uci = "f8e7", plan = "BRANCH! Black keeps the center tense with 4...Be7 (Closed Catalan)." },
					{ uci = "g1f3", cue = "Develop smoothly toward O-O while eyeing e5.", plan = "5. Nf3 keeps full central flexibility.", hint = "Develop Knight to f3." },
					{ uci = "e8g8", plan = "Black castles." },
					{ uci = "e1g1", cue = "Castle kingside to complete the Catalan fortress — next aim for Qc2, Nbd2, and b3!", plan = "6. O-O secures your King with lasting long-term pressure.", hint = "Castle kingside." },
				},
			},
		},
	},

	-- =========================================================================
	-- 12. SICILIAN SVESHNIKOV (Black)
	-- =========================================================================
	{
		id = "sveshnikov",
		eco = "B33",
		name = "Sicilian Sveshnikov (Dynamic Counterattack)",
		side = B.BLACK,
		tag = "Sharp · Dynamic Counterplay",
		summary = "Shock White with 5...e5!, accepting a backward d6 pawn in exchange for rapid piece play, the Bishop pair, and ...f5!",
		blueprint = {
			pawnStructure = "Play ...e5 to kick White's d4 Knight off the center, accept the d5 hole temporarily, and break with ...f5!",
			kingSafety = "Castle kingside (O-O) after 6...d6 and 7...Be7, or challenge f3 directly with ...Bxf3.",
			bestPiece = "Your dark-squared Bishop on g5/f8 and your ...f5 pawn break tearing open the kingside!",
			middlegamePlan = "After 6. Ndb5 d6 7. Bg5 a6 8. Na3 b5 9. Nd5 Be7 10. Bxf6 Bxf6 11. c3 Bg5, fight for d5 and prepare ...f5!",
			watchOut = "Never let White cement a permanent Knight on d5 unchallenged — trade it or drive it away with ...Nxd5 / ...Be6 / ...Bg5!",
			tabiya = "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g8f6 b1c3 e7e5",
			cueArrows = { "e7e5", "a7a6", "b7b5", "f7f5" },
			cueSquares = { "e5", "d4", "f5" },
		},
		lines = {
			{
				id = "sveshnikov_main",
				name = "9. Nd5 Be7 Mainline",
				moves = {
					{ uci = "e2e4", plan = "White opens with e4." },
					{ uci = "c7c5", cue = "Challenge d4 asymmetrically with the Sicilian!", plan = "1...c5 fights for d4.", hint = "Push c7-c5." },
					{ uci = "g1f3", plan = "White develops." },
					{ uci = "b8c6", cue = "Control d4 and prepare 5...e5!", plan = "2...Nc6 fights for central dark squares.", hint = "Knight to c6." },
					{ uci = "d2d4", plan = "White opens the center." },
					{ uci = "c5d4", cue = "Trade the wing c-pawn for White's central d-pawn.", plan = "3...cxd4 nets a half-open c-file.", hint = "Capture on d4." },
					{ uci = "f3d4", plan = "White recaptures." },
					{ uci = "g8f6", cue = "Attack e4 with tempo to force White's Knight to c3!", plan = "4...Nf6 attacks e4.", hint = "Develop Knight to f6." },
					{ uci = "b1c3", plan = "White defends e4." },
					{ uci = "e7e5", cue = "The signature Sveshnikov shock! Kick White's d4 Knight immediately!", plan = "5...e5! gains space and forces 6. Ndb5 into the sideline.", hint = "Strike the Knight with e7-e5!" },
					{ uci = "d4b5", plan = "White jumps toward d6." },
					{ uci = "d7d6", cue = "Stop Nd6+ cold and open your c8 Bishop!", plan = "6...d6 blocks d6 and frees Bc8.", hint = "Defend c5/d6 with d7-d6." },
					{ uci = "c1g5", plan = "White pins f6 to seize d5." },
					{ uci = "a7a6", cue = "Kick the annoying b5 Knight back to the rim!", plan = "7...a6 drives White's Knight to a3.", hint = "Kick the Knight with a7-a6." },
					{ uci = "b5a3", plan = "White's Knight retreats to a3." },
					{ uci = "b7b5", cue = "Seize huge queenside space and lock the a3 Knight out of c4!", plan = "8...b5 dominates the queenside and threatens ...b4.", hint = "Expand with b7-b5!" },
				},
			},
			{
				id = "sveshnikov_bxf6",
				name = "9. Bxf6 g6 Sharp Line",
				moves = {
					{ uci = "e2e4", plan = "White plays 1. e4." },
					{ uci = "c7c5", cue = "Sicilian counterattack.", plan = "1...c5.", hint = "Push c5." },
					{ uci = "g1f3", plan = "2. Nf3." },
					{ uci = "b8c6", cue = "Develop Nc6.", plan = "2...Nc6.", hint = "Knight to c6." },
					{ uci = "d2d4", plan = "3. d4." },
					{ uci = "c5d4", cue = "Trade on d4.", plan = "3...cxd4.", hint = "Capture d4." },
					{ uci = "f3d4", plan = "White retakes." },
					{ uci = "g8f6", cue = "Hit e4 immediately.", plan = "4...Nf6.", hint = "Knight to f6." },
					{ uci = "b1c3", plan = "White defends e4." },
					{ uci = "e7e5", cue = "Strike with the Sveshnikov ...e5!", plan = "5...e5!", hint = "Push e7-e5." },
					{ uci = "d4b5", plan = "White hits d6." },
					{ uci = "d7d6", cue = "Shut down d6.", plan = "6...d6.", hint = "Push d7-d6." },
					{ uci = "c1g5", plan = "White pins f6." },
					{ uci = "a7a6", cue = "Chase the Knight back to a3.", plan = "7...a6.", hint = "Push a7-a6." },
					{ uci = "g5f6", plan = "BRANCH! White tries 8. Bxf6 first before retreating Na3." },
					{ uci = "g7f6", cue = "Recapture with the g-pawn — prepare ...f5 and claim the Bishop pair!", plan = "8...gxf6! fights for the open g-file and dynamic ...f5 counterplay!", hint = "Capture on f6 with your g-pawn." },
				},
			},
		},
	},
}

-- Build a merged multi-branch move tree for an entire opening course.
-- Nodes look like: { move = "uci", san = "SAN", ply = N, side = 1|-1, cue = ..., plan = ..., hint = ..., traps = ..., children = { [uci]=node }, childOrder = {...}, lineIds = {...} }
local function buildTree(course)
	local root = { ply = 0, children = {}, childOrder = {}, lineIds = {} }
	for _, line in ipairs(course.lines or {}) do
		local pos = B.initialPosition()
		local node = root
		for idx, mvSpec in ipairs(line.moves) do
			local uci = mvSpec.uci
			local m = FEN.matchUCI(pos, uci)
			if m then
				local child = node.children[uci]
				if not child then
					child = {
						uci = uci,
						san = FEN.toSAN(pos, m),
						ply = idx,
						side = pos.side,
						cue = mvSpec.cue,
						plan = mvSpec.plan,
						hint = mvSpec.hint,
						traps = mvSpec.traps,
						children = {},
						childOrder = {},
						lineIds = {},
					}
					node.children[uci] = child
					node.childOrder[#node.childOrder + 1] = uci
				end
				child.lineIds[#child.lineIds + 1] = line.id
				B.applyMove(pos, m)
				node = child
			end
		end
	end
	return root
end

function M.list()
	return COURSES
end

function M.count()
	return #COURSES
end

function M.get(idOrIdx)
	if type(idOrIdx) == "number" then
		return COURSES[((idOrIdx - 1) % #COURSES) + 1]
	end
	for i = 1, #COURSES do
		if COURSES[i].id == idOrIdx then
			return COURSES[i]
		end
	end
	return nil
end

function M.buildTree(idOrCourse)
	local c = type(idOrCourse) == "table" and idOrCourse or M.get(idOrCourse)
	if not c then return nil end
	return buildTree(c)
end

-- Spaced-repetition helpers (Vault stores `repertoireSRS[lineId] = { level, dueAt, streak, lapses }`).
function M.getCard(srsMap, lineId)
	if type(srsMap) ~= "table" then
		return { level = 0, dueAt = 0, streak = 0, lapses = 0 }
	end
	local c = srsMap[lineId]
	if type(c) ~= "table" then
		return { level = 0, dueAt = 0, streak = 0, lapses = 0 }
	end
	return c
end

function M.recordResult(srsMap, lineId, cleanSolve, nowTs)
	srsMap = srsMap or {}
	local now = nowTs or os.time()
	local prev = M.getCard(srsMap, lineId)
	local nextCard
	if cleanSolve then
		local lv = math.min(#M.SRS_INTERVALS, (prev.level or 0) + 1)
		local interval = M.SRS_INTERVALS[lv] or M.SRS_INTERVALS[#M.SRS_INTERVALS]
		nextCard = {
			level = lv,
			dueAt = now + interval,
			streak = (prev.streak or 0) + 1,
			lapses = prev.lapses or 0,
			lastClean = true,
			updatedAt = now,
		}
	else
		nextCard = {
			level = 1,
			dueAt = now, -- keep immediately due so the player drills the weak line again!
			streak = 0,
			lapses = (prev.lapses or 0) + 1,
			lastClean = false,
			updatedAt = now,
		}
	end
	srsMap[lineId] = nextCard
	return nextCard, srsMap
end

function M.dueLines(srsMap, nowTs, courseFilterId)
	local now = nowTs or os.time()
	local due = {}
	for _, course in ipairs(COURSES) do
		if not courseFilterId or course.id == courseFilterId then
			for _, line in ipairs(course.lines) do
				local card = M.getCard(srsMap, line.id)
				if (card.level or 0) == 0 or (card.dueAt or 0) <= now then
					due[#due + 1] = {
						course = course,
						line = line,
						card = card,
					}
				end
			end
		end
	end
	return due
end

function M.courseMastery(srsMap, courseId)
	local c = M.get(courseId)
	if not c then return 0, 0, 0 end
	local mastered, started = 0, 0
	for _, line in ipairs(c.lines) do
		local card = M.getCard(srsMap, line.id)
		if (card.level or 0) >= 1 then started = started + 1 end
		if (card.level or 0) >= 3 then mastered = mastered + 1 end
	end
	return mastered, started, #c.lines
end

function M.validateAll()
	local errs = {}
	for _, course in ipairs(COURSES) do
		if course.blueprint and course.blueprint.tabiya then
			local pos = B.initialPosition()
			for tok in course.blueprint.tabiya:gmatch("%S+") do
				local m = FEN.matchUCI(pos, tok)
				if not m then
					errs[#errs + 1] = string.format("%s tabiya illegal %s", course.id, tok)
					break
				end
				B.applyMove(pos, m)
			end
		end
		for _, line in ipairs(course.lines) do
			local pos = B.initialPosition()
			for stepIdx, mv in ipairs(line.moves) do
				local m = FEN.matchUCI(pos, mv.uci)
				if not m then
					errs[#errs + 1] = string.format("%s/%s step %d illegal %s", course.id, line.id, stepIdx, tostring(mv.uci))
					break
				end
				B.applyMove(pos, m)
			end
		end
		local tree = buildTree(course)
		if not tree or #tree.childOrder == 0 then
			errs[#errs + 1] = string.format("%s failed buildTree", course.id)
		end
	end
	return #errs == 0, errs
end

return M
