--!optimize 2
-- src/core/puzzles.lua
-- Curated tactical & checkmate puzzle bank + theoretical endgame drills.
local loaderRequire = (__CHESS_REQUIRE ~= nil) and __CHESS_REQUIRE or require

local B = loaderRequire("src.core.board")
local Mv = loaderRequire("src.core.moves")
local FEN = loaderRequire("src.core.fen")

local M = {}

local PUZZLES = {
	{
		id = "back_rank_1",
		title = "Back-Rank Knockout",
		theme = "Back-Rank Mate",
		rating = 820,
		fen = "6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1",
		line = { "d1d8" },
	},
	{
		id = "scholar_finish",
		title = "Scholar's Diagonal Strike",
		theme = "Mate in 1",
		rating = 850,
		fen = "r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4",
		line = { "h5f7" },
	},
	{
		id = "black_back_rank",
		title = "Black Back-Rank Strike",
		theme = "Back-Rank Mate",
		rating = 900,
		fen = "6k1/5ppp/8/8/8/8/3r1PPP/6K1 b - - 0 1",
		line = { "d2d1" },
	},
	{
		id = "arabian_mate",
		title = "Arabian Knight & Rook",
		theme = "Arabian Mate",
		rating = 920,
		fen = "7k/8/5N2/8/8/8/6R1/6K1 w - - 0 1",
		line = { "g2g8" },
	},
	{
		id = "epaulette_mate",
		title = "Epaulette Checkmate",
		theme = "Checkmate Pattern",
		rating = 960,
		fen = "3rkr2/8/7Q/8/8/8/8/6K1 w - - 0 1",
		line = { "h6e6" },
	},
	{
		id = "opera_mate",
		title = "Morphy's Opera Mate",
		theme = "Checkmate Pattern",
		rating = 1000,
		fen = "4kb2/5pp1/8/6B1/8/8/8/3R2K1 w - - 0 1",
		line = { "d1d8" },
	},
	{
		id = "bodens_mate",
		title = "Boden's Criss-Cross Mate",
		theme = "Bishop Pair Mate",
		rating = 1040,
		fen = "1bkr4/2pp4/8/8/8/8/8/5BK1 w - - 0 1",
		line = { "f1a6" },
	},
	{
		id = "knight_royal_fork",
		title = "Royal Knight Fork",
		theme = "Knight Fork",
		rating = 1060,
		fen = "4k3/1q6/8/8/4N3/8/8/4K3 w - - 0 1",
		line = { "e4d6", "e8d7", "d6b7" },
	},
	{
		id = "lolli_mate",
		title = "Lolli's Corner Mate",
		theme = "Mate in 1",
		rating = 1100,
		fen = "5rk1/5p1p/5PpQ/8/8/8/8/6K1 w - - 0 1",
		line = { "h6g7" },
	},
	{
		id = "black_queen_fork",
		title = "Black Knight Royal Fork",
		theme = "Knight Fork",
		rating = 1140,
		fen = "6k1/8/8/3n4/8/8/8/1K1Q4 b - - 0 1",
		line = { "d5c3", "b1c2", "c3d1" },
	},
	{
		id = "two_move_pin",
		title = "Absolute Pin on b3",
		theme = "Pin",
		rating = 1190,
		fen = "6k1/8/4q3/8/8/8/P7/3B2K1 w - - 0 1",
		line = { "d1b3", "e6b3", "a2b3" },
	},
	{
		id = "damiano_m2",
		title = "Damiano Spearhead Mate-in-2",
		theme = "Mate in 2",
		rating = 1220,
		fen = "5rk1/5p1p/5P2/8/8/8/8/3Q2K1 w - - 0 1",
		line = { "d1g4", "g8h8", "g4g7" },
	},
	{
		id = "bishop_skewer",
		title = "Diagonal Skewer on f3",
		theme = "Skewer",
		rating = 1260,
		fen = "r7/6pp/8/3k4/8/8/4B1PP/6K1 w - - 0 1",
		line = { "e2f3", "d5e5", "f3a8" },
	},
	{
		id = "queen_cage_m2",
		title = "Queen Cage Mate-in-2",
		theme = "Mate in 2",
		rating = 1290,
		fen = "7k/8/5K2/8/8/1Q6/8/8 w - - 0 1",
		line = { "b3g3", "h8h7", "g3g7" },
	},
	{
		id = "discovered_check",
		title = "Discovered Attack Wins Queen",
		theme = "Discovered Attack",
		rating = 1320,
		fen = "4k3/8/8/8/q7/8/4N3/4R1K1 w - - 0 1",
		line = { "e2c3", "e8d7", "c3a4" },
	},
	{
		id = "anastasia_mate",
		title = "Anastasia's Mate",
		theme = "Checkmate Pattern",
		rating = 1380,
		fen = "4r2k/4N1pp/8/8/8/7Q/8/1K2R3 w - - 0 1",
		line = { "h3h7", "h8h7", "e1h1" },
	},
	{
		id = "knight_promo_mate",
		title = "Knight Underpromotion Mate",
		theme = "Underpromotion",
		rating = 1440,
		fen = "6nr/5Ppk/6pp/8/8/8/8/5K2 w - - 0 1",
		line = { "f7f8n" },
	},
	{
		id = "deflection_mate",
		title = "Back-Rank Queen Deflection",
		theme = "Deflection",
		rating = 1490,
		fen = "3r2k1/2q2ppp/8/8/3Q4/8/5PPP/3R2K1 w - - 0 1",
		line = { "d4d8", "c7d8", "d1d8" },
	},
	{
		id = "fork_sac",
		title = "Sacred f7 Bishop Sacrifice",
		theme = "Sacrifice & Fork",
		rating = 1540,
		fen = "r1b1k3/pppqpppp/8/8/2B5/5N2/PPPPQPPP/3R2K1 w - - 0 1",
		line = { "c4f7", "e8f7", "f3e5" },
	},
	{
		id = "philidor_smother",
		title = "Philidor's Legacy",
		theme = "Smothered Mate",
		rating = 1650,
		fen = "5rk1/5Npp/8/8/8/1Q6/8/6K1 w - - 0 1",
		line = { "f7h6", "g8h8", "b3g8", "f8g8", "h6f7" },
	},
	{
		id = "corner_queen_m1",
		title = "Back-Rank Queen Sweep",
		theme = "Mate in 1",
		rating = 880,
		fen = "6k1/5ppp/8/8/8/8/5PPP/2Q3K1 w - - 0 1",
		line = { "c1c8" },
	},
	{
		id = "dovetail_mate",
		title = "Dovetail Checkmate",
		theme = "Checkmate Pattern",
		rating = 940,
		fen = "8/8/3r1p2/4k3/8/5P2/4Q3/6K1 w - - 0 1",
		line = { "e2e4" },
	},
	{
		id = "swallowtail_mate",
		title = "Swallow-Tail Checkmate",
		theme = "Checkmate Pattern",
		rating = 1020,
		fen = "3r1r2/4k3/8/8/3N4/8/4Q3/6K1 w - - 0 1",
		line = { "e2e6" },
	},
	{
		id = "bishop_battery_m1",
		title = "Bishop-Backed Back Rank",
		theme = "Checkmate Pattern",
		rating = 1080,
		fen = "6k1/5ppp/8/8/3B4/8/4Q3/6K1 w - - 0 1",
		line = { "e2e8" },
	},
	{
		id = "smother_corner_m1",
		title = "Corner Smothered Knight",
		theme = "Smothered Mate",
		rating = 1120,
		fen = "6rk/6pp/8/6N1/8/8/8/6K1 w - - 0 1",
		line = { "g5f7" },
	},
	{
		id = "double_check_m1",
		title = "Protected Rook Back Rank",
		theme = "Checkmate Pattern",
		rating = 1160,
		fen = "4r1k1/5ppp/4R3/8/8/2B5/8/6K1 w - - 0 1",
		line = { "e6e8" },
	},
	{
		id = "corner_lolli_m1",
		title = "Lolli Fianchetto Finish",
		theme = "Mate in 1",
		rating = 1200,
		fen = "6k1/5p1p/5PpQ/8/8/8/8/6K1 w - - 0 1",
		line = { "h6g7" },
	},
	{
		id = "discovered_rook_win",
		title = "Discovered Check Wins Queen",
		theme = "Discovered Attack",
		rating = 1290,
		fen = "4k3/8/8/8/4q3/8/4R3/4B1K1 w - - 0 1",
		line = { "e2e4" },
	},
	{
		id = "diag_pin_skewer",
		title = "Absolute Pin on the Rook",
		theme = "Pin",
		rating = 1350,
		fen = "6k1/8/4r3/8/8/8/8/1B4K1 w - - 0 1",
		line = { "b1a2", "g8f7", "a2e6" },
	},
	{
		id = "back_rank_deflect_v2",
		title = "Queen Sacrifice Back Rank M2",
		theme = "Queen Sacrifice",
		rating = 1560,
		fen = "2r3k1/5ppp/8/8/8/4Q3/5PPP/4R1K1 w - - 0 1",
		line = { "e3e8", "c8e8", "e1e8" },
	},
	{
		id = "arabian_clean_m2",
		title = "Arabian Rook & Knight Mate",
		theme = "Checkmate Pattern",
		rating = 960,
		fen = "6rk/6pp/5N2/8/8/8/7R/6K1 w - - 0 1",
		line = { "h2h7" },
	},
	{
		id = "ladder_mate_m1",
		title = "Two-Rook Ladder Finale",
		theme = "Mate in 1",
		rating = 820,
		fen = "5k2/R7/8/8/8/8/1R6/6K1 w - - 0 1",
		line = { "b2b8" },
	},
	{
		id = "epaulette_m1_clean",
		title = "Epaulette Checkmate",
		theme = "Checkmate Pattern",
		rating = 980,
		fen = "3rkr2/8/8/8/8/4Q3/8/6K1 w - - 0 1",
		line = { "e3e6" },
	},
	{
		id = "hook_m2_clean",
		title = "Hook Checkmate Pattern",
		theme = "Checkmate Pattern",
		rating = 1040,
		fen = "5rk1/5p2/5N2/6P1/8/8/7R/6K1 w - - 0 1",
		line = { "h2h7" },
	},
	{
		id = "smothered_king_box_m2",
		title = "Corner Rook & Knight Box",
		theme = "Checkmate Pattern",
		rating = 1060,
		fen = "7k/5Kpp/8/6N1/8/8/8/7R w - - 0 1",
		line = { "h1h7" },
	},
	{
		id = "double_bishop_disc_m1",
		title = "King Discovery Checkmate",
		theme = "Discovered Check",
		rating = 1140,
		fen = "7k/8/5K2/8/2B5/8/1B6/8 w - - 0 1",
		line = { "f6g6" },
	},
	{
		id = "x_ray_backrank_m2",
		title = "X-Ray Queen Battery Mate",
		theme = "X-Ray Attack",
		rating = 1100,
		fen = "3r2k1/5ppp/8/8/8/8/3Q4/3R2K1 w - - 0 1",
		line = { "d2d8" },
	},
	{
		id = "greco_battery_m1",
		title = "Greco Bishop-Queen Battery",
		theme = "Mate in 1",
		rating = 1020,
		fen = "5r1k/5ppp/8/8/3Q4/2B5/8/6K1 w - - 0 1",
		line = { "d4g7" },
	},
	{
		id = "royal_fork_c7",
		title = "Knight Royal Fork",
		theme = "Fork",
		rating = 1180,
		fen = "q3k3/8/8/3N4/8/8/8/4K3 w - - 0 1",
		line = { "d5c7", "e8d7", "c7a8" },
	},
	{
		id = "queen_diag_skewer",
		title = "Diagonal Skewer Wins Rook",
		theme = "Skewer",
		rating = 1220,
		fen = "7r/8/8/4k3/8/8/8/2Q3K1 w - - 0 1",
		line = { "c1b2", "e5e6", "b2h8" },
	},
	{
		id = "discover_check_win_r",
		title = "Absolute Pin on the d-File",
		theme = "Pin",
		rating = 1260,
		fen = "4k3/3r4/8/8/8/3B4/3R4/6K1 w - - 0 1",
		line = { "d3b5" },
	},
	{
		id = "fork_bishop_m2",
		title = "Queen Check Fork Wins Bishop",
		theme = "Double Attack",
		rating = 1300,
		fen = "4k3/8/8/3b4/8/2Q5/8/6K1 w - - 0 1",
		line = { "c3e5", "e8f7", "e5d5" },
	},
	{
		id = "fork_deflect_m2",
		title = "Knight Fork Deflection",
		theme = "Deflection",
		rating = 1420,
		fen = "4r1k1/5ppp/8/8/4N3/8/4R3/4R1K1 w - - 0 1",
		line = { "e4f6", "g7f6", "e2e8" },
	},
	{
		id = "damiano_m2_exact",
		title = "Damiano's Checkmate M2",
		theme = "Checkmate Pattern",
		rating = 1480,
		fen = "4r1k1/5p2/6P1/7Q/8/8/8/6K1 w - - 0 1",
		line = { "h5h7", "g8f8", "h7f7" },
	},
	{
		id = "legal_mate_m2",
		title = "Legal's Classic Trap Mate",
		theme = "Checkmate Pattern",
		rating = 1520,
		fen = "r2qkbnr/ppp2ppp/2np4/4N3/2B1P1b1/2N5/PPPP1PPP/R1BQK2R w KQkq - 0 1",
		line = { "c4f7", "e8e7", "c3d5" },
	},
	{
		id = "boden_q_sac_m2",
		title = "Boden's Criss-Cross Sacrifice",
		theme = "Queen Sacrifice",
		rating = 1600,
		fen = "2kr4/pp1n4/2p5/8/5B2/2QB4/PPP5/4K3 w - - 0 1",
		line = { "c3c6", "b7c6", "d3a6" },
	},
	{
		id = "morphy_real_opera_m2",
		title = "Morphy's Opera Finale (1858)",
		theme = "Queen Sacrifice",
		rating = 1640,
		fen = "4kb1r/p2n1ppp/4q3/4p1B1/4P3/1Q6/PPP2PPP/2KR4 w - - 0 1",
		line = { "b3b8", "d7b8", "d1d8" },
	},
	{
		id = "underpromo_rook_stlm",
		title = "Stalemate-Avoidance Rook Promo",
		theme = "Underpromotion",
		rating = 1720,
		fen = "8/2P5/2K5/k7/p7/P1P5/8/8 w - - 0 1",
		line = { "c7c8r", "a5a6", "c8a8" },
	},
	{
		id = "promo_rook_combo",
		title = "Promotion Decoy Mate in 3",
		theme = "Mate in 3",
		rating = 1760,
		fen = "5rk1/4P3/5K2/8/8/8/8/4R3 w - - 0 1",
		line = { "e7f8q", "g8f8", "f6g6", "f8g8", "e1e8" },
	},
	{
		id = "black_rank_windmill",
		title = "Seventh-Rank Windmill Combo",
		theme = "Windmill",
		rating = 1820,
		fen = "5rk1/5ppp/8/8/8/2B5/6R1/6K1 w - - 0 1",
		line = { "g2g7", "g8h8", "g7f7", "h8g8", "f7g7" },
	},
}

local ENDGAMES = {
	{
		id = "lucena",
		title = "Lucena Position (Building the Bridge)",
		category = "Rook Endgame",
		goal = "Win as White",
		fen = "1K1k4/1P6/8/8/8/8/r7/2R5 w - - 0 1",
	},
	{
		id = "philidor",
		title = "Philidor Defense (6th/3rd Rank Hold)",
		category = "Rook Endgame",
		goal = "Hold Draw as Black",
		fen = "4k3/8/4r3/4PK2/8/8/R7/8 b - - 0 1",
	},
	{
		id = "kp_opposition",
		title = "King & Pawn Opposition",
		category = "Pawn Endgame",
		goal = "Outflank & Promote as White",
		fen = "4k3/8/4K3/4P3/8/8/8/8 w - - 0 1",
	},
	{
		id = "outside_passer",
		title = "Outside Passed Pawn Decoy",
		category = "Pawn Endgame",
		goal = "Win as White",
		fen = "8/6pp/4k3/8/P4P2/4K3/6PP/8 w - - 0 1",
	},
	{
		id = "rook_behind_passer",
		title = "Rook Behind the Passed Pawn",
		category = "Rook Endgame",
		goal = "Push & Win as White",
		fen = "6k1/5p2/6p1/P7/6r1/8/5PPP/R5K1 w - - 0 1",
	},
	{
		id = "queen_vs_7th",
		title = "Queen vs Pawn on the 7th Rank",
		category = "Queen Endgame",
		goal = "Win Staircase as White",
		fen = "8/8/8/8/2Q5/8/4pk2/K7 w - - 0 1",
	},
	{
		id = "kq_vs_k",
		title = "King & Queen Checkmate Box",
		category = "Basic Mate",
		goal = "Force Edge Mate in Under 10 Moves",
		fen = "8/8/4k3/8/8/8/3Q4/4K3 w - - 0 1",
	},
	{
		id = "kr_vs_k",
		title = "King & Rook Box Method",
		category = "Basic Mate",
		goal = "Cut Off King & Deliver Mate",
		fen = "8/8/3k4/8/8/8/R7/4K3 w - - 0 1",
	},
	{
		id = "pawn_breakthrough",
		title = "Three-Pawn Breakthrough",
		category = "Pawn Endgame",
		goal = "Sacrifice to Force Promotion",
		fen = "8/5ppp/8/5PPP/8/8/7k/5K2 w - - 0 1",
	},
	{
		id = "ocb_fortress",
		title = "Opposite-Colored Bishops Hold",
		category = "Bishop Endgame",
		goal = "Blockade Pawns & Hold Draw as Black",
		fen = "8/4k3/8/2b1PP2/4K3/8/4B3/8 b - - 0 1",
	},
	{
		id = "kbn_vs_k",
		title = "Bishop & Knight Corner Mate",
		category = "Master Mate",
		goal = "Drive Enemy King to Matching Corner",
		fen = "8/8/8/3k4/8/3K4/3BN3/8 w - - 0 1",
	},
	{
		id = "wrong_rook_pawn",
		title = "Wrong-Colored Bishop + h-Pawn Draw",
		category = "Fortress Hold",
		goal = "Reach h8 Corner Fortress as Black",
		fen = "7k/8/5K2/7P/8/4B3/8/8 b - - 0 1",
	},
	{
		id = "vancura_hold",
		title = "Vancura Rook Side-Checks",
		category = "Rook Endgame",
		goal = "Harass a6-Pawn From Side as Black",
		fen = "r7/8/P4k2/8/1K6/R7/8/8 b - - 0 1",
	},
	{
		id = "queen_vs_rook_fort",
		title = "Philidor Queen vs Rook Endgame",
		category = "Master Endgame",
		goal = "Separate King & Rook to Win as White",
		fen = "4k3/4r3/8/4K3/8/3Q4/8/8 w - - 0 1",
	},
}

function M.list()
	return PUZZLES
end

function M.count()
	return #PUZZLES
end

function M.get(idOrIdx)
	if type(idOrIdx) == "number" then
		return PUZZLES[((idOrIdx - 1) % #PUZZLES) + 1]
	end
	for i = 1, #PUZZLES do
		if PUZZLES[i].id == idOrIdx then
			return PUZZLES[i]
		end
	end
	return nil
end

function M.byRating(rating)
	local target = rating or 1200
	local best, bestDiff = PUZZLES[1], math.huge
	for i = 1, #PUZZLES do
		local d = math.abs(PUZZLES[i].rating - target)
		if d < bestDiff then
			best, bestDiff = PUZZLES[i], d
		end
	end
	return best
end

function M.byTheme(theme)
	local out = {}
	local t = string.lower(tostring(theme or ""))
	for i = 1, #PUZZLES do
		if t == "" or string.lower(PUZZLES[i].theme):find(t, 1, true) then
			out[#out + 1] = PUZZLES[i]
		end
	end
	return out
end

function M.listEndgames()
	return ENDGAMES
end

function M.getEndgame(idOrIdx)
	if type(idOrIdx) == "number" then
		return ENDGAMES[((idOrIdx - 1) % #ENDGAMES) + 1]
	end
	for i = 1, #ENDGAMES do
		if ENDGAMES[i].id == idOrIdx then
			return ENDGAMES[i]
		end
	end
	return nil
end

function M.validateAll()
	local errs = {}
	for i = 1, #PUZZLES do
		local p = PUZZLES[i]
		local pos, ferr = B.fromFEN(p.fen)
		if not pos then
			errs[#errs + 1] = p.id .. ": bad FEN (" .. tostring(ferr) .. ")"
		else
			for step, uci in ipairs(p.line) do
				local legal = Mv.legal(pos)
				local matched = nil
				for j = 1, #legal do
					if FEN.toUCI(legal[j]) == uci then
						matched = legal[j]
						break
					end
				end
				if not matched then
					errs[#errs + 1] = string.format("%s step %d: illegal %s", p.id, step, tostring(uci))
					break
				end
				B.applyMove(pos, matched)
			end
		end
	end
	for i = 1, #ENDGAMES do
		local eg = ENDGAMES[i]
		local pos, ferr = B.fromFEN(eg.fen)
		if not pos then
			errs[#errs + 1] = "endgame " .. eg.id .. ": bad FEN (" .. tostring(ferr) .. ")"
		end
	end
	return #errs == 0, errs
end

return M
