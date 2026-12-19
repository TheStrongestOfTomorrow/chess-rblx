--!optimize 2
-- src/core/studies.lua
-- Curated Annotated Master Studies, Vault-Persisted User Study Chapters,
-- and Interactive Board Editor / Custom FEN Builder & Legality Validator.
local B = require("src.core.board")
local FEN = require("src.core.fen")

local M = {}

local PIECE_TO_CHAR = {
	[1] = "P", [2] = "N", [3] = "B", [4] = "R", [5] = "Q", [6] = "K",
	[-1] = "p", [-2] = "n", [-3] = "b", [-4] = "r", [-5] = "q", [-6] = "k",
}

-- 10 Famous Annotated Master Studies (100% legal UCI sequences + ply commentary).
M.MASTER_STUDIES = {
	{
		id = "opera_morphy_1858",
		title = "The Opera Game (Morphy vs Allies, 1858)",
		subtitle = "Rapid development, open files & Queen sacrifice finish",
		uciLine = "e2e4 e7e5 g1f3 d7d6 d2d4 c8g4 d4e5 g4f3 d1f3 d6e5 f1c4 g8f6 f3b3 d8e7 b1c3 c7c6 c1g5 b7b5 c3b5 c6b5 c4b5 b8d7 e1c1 a8d8 d1d7 d8d7 h1d1 e7e6 b5d7 f6d7 b3b8 d7b8 d1d8",
		notes = {
			[1] = "White claims the center immediately.",
			[6] = "3...Bg4 fights for the pin, allowing Morphy to seize a huge lead in development.",
			[19] = "10. Nxb5!! sacrifices a Knight to shred Black's queenside and pin the d7 Knight.",
			[23] = "12. O-O-O brings the final Rook straight onto the open d-file with tempo.",
			[31] = "16. Qb8+!! deflects Black's last defender on d7.",
			[33] = "17. Rd8# — The iconic Opera Mate!",
		},
	},
	{
		id = "immortal_anderssen_1851",
		title = "The Immortal Game (Anderssen vs Kieseritzky, 1851)",
		subtitle = "Sacrificing BOTH Rooks and Queen for a sparkling minor-piece mate",
		uciLine = "e2e4 e7e5 f2f4 e5f4 f1c4 d8h4 e1f1 b7b5 c4b5 g8f6 g1f3 h4h6 d2d3 f6h5 f3h4 h6g5 h4f5 c7c6 g2g4 h5f6 h1g1 c6b5 h2h4 g5g6 h4h5 g6g5 d1f3 f6g8 c1f4 g5f6 b1c3 f8c5 c3d5 f6b2 f4d6 c5g1 e4e5 b2a1 f1e2 b8a6 f5g7 e8d8 f3f6 g8f6 d6e7",
		notes = {
			[3] = "King's Gambit Accepted — Anderssen launches a romantic attacking struggle.",
			[35] = "18. Bd6! ignores the hanging Rooks to tighten the mating net around Black's King.",
			[39] = "20. Ke2!! steps out of trouble while both Rooks fall.",
			[43] = "22. Qf6+!! sacrifices the Queen to deflect the Knight off e7.",
			[45] = "23. Be7# — Pure checkmate with just three minor pieces left!",
		},
	},
	{
		id = "evergreen_anderssen_1852",
		title = "The Evergreen Game (Anderssen vs Dufresne, 1852)",
		subtitle = "Quiet move 19. Rad1!! followed by a devastating double-pin mate",
		uciLine = "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4 c5b4 c2c3 b4a5 d2d4 e5d4 e1g1 d4d3 d1b3 d8f6 e4e5 f6g6 f1e1 g8e7 c1a3 b7b5 b3b5 a8b8 b5a4 a5b6 b1d2 c8b7 d2e4 g6f5 c4d3 f5h5 e4f6 g7f6 e5f6 h8g8 a1d1 h5f3 e1e7 c6e7 a4d7 e8d7 d3f5 d7e8 f5d7 e8f8 a3e7",
		notes = {
			[7] = "Evans Gambit accepted — rapid open lines for White's Bishops.",
			[37] = "19. Rad1!! calmly prepares Qxd7+! leaving the f3 Knight immune due to pin tactics.",
			[41] = "21. Qxd7+!! King decoy pulling Black into a double discovered check.",
			[43] = "22. Bf5+! Double check! Only 22...Ke8 avoids immediate mate.",
			[47] = "24. Bxe7# — The Evergreen finish!",
		},
	},
	{
		id = "legal_trap_classic",
		title = "Legal's Mate (Paris, 1750)",
		subtitle = "Ignoring the pin to unleash a deadly minor-piece checkmate",
		uciLine = "e2e4 e7e5 g1f3 d7d6 f1c4 c8g4 b1c3 b8c6 f3e5 g4d1 c4f7 e8e7 c3d5",
		notes = {
			[9] = "5. Nxe5!! sacrifices the Queen to exploit Black's exposed f7 square and uncastled King.",
			[10] = "5...Bxd1 falls right into the forced mate-in-2!",
			[11] = "6. Bxf7+ drives the King onto e7.",
			[13] = "7. Nd5# — Pure coordination with two Knights and a Bishop.",
		},
	},
	{
		id = "scholars_refutation",
		title = "Scholar's Trap & Crisp Refutation",
		subtitle = "How aggressive early Queen sorties lose tempo against calm development",
		uciLine = "e2e4 e7e5 d1h5 b8c6 f1c4 g7g6 h5f3 g8f6 g1e2 f8g7 e1g1 d7d6 d2d3 c8g4",
		notes = {
			[3] = "2. Qh5 looks menacing but leaves the Queen vulnerable to development with tempo.",
			[6] = "3...g6 kicks the Queen cleanly without allowing Qxe5+ (thanks to 2...Nc6!).",
			[8] = "4...Nf6 seals the f7 weakness and finishes kingside development.",
			[14] = "7...Bg4 seizes the initiative and exposes White's cramped setup.",
		},
	},
	{
		id = "fried_liver_attack",
		title = "Fried Liver & Lolli Sacrifice (C57)",
		subtitle = "Knight sacrifice on f7 pulling the Black King into a crossfire",
		uciLine = "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 d7d5 e4d5 f6d5 g5f7 e8f7 d1f3 f7e6 b1c3 c6b4",
		notes = {
			[7] = "4. Ng5 targets the vulnerable f7 square immediately.",
			[10] = "5...Nxd5 allows the classic 6. Nxf7!! Fried Liver sacrifice (5...Na5 avoids it).",
			[13] = "7. Qf3+ forces the Black King to step onto e6 to hold the pinned Knight.",
			[15] = "8. Nc3 piles on d5 while Black's King stands exposed in the center.",
		},
	},
	{
		id = "fischer_byrne_1956",
		title = "Game of the Century (Byrne vs Fischer, 1956)",
		subtitle = "13-year-old Bobby Fischer's Grunfeld counterattack & Queen sacrifice",
		uciLine = "g1f3 g8f6 c2c4 g7g6 b1c3 f8g7 d2d4 e8g8 c1f4 d7d5 d1b3 d5c4 b3c4 c7c6 e2e4 b8d7 a1d1 d7b6 c4c5 c8g4 f4g5 b6a4 c5a3 a4c3 b2c3 f6e4",
		notes = {
			[10] = "5...d5 strikes straight into White's center before White castles.",
			[22] = "11...Na4!! launches a stunning queenside & tactical counterattack.",
			[26] = "13...Nxe4! opens the e-file directly against White's uncastled King.",
		},
	},
	{
		id = "lucena_bridge_masterclass",
		title = "Lucena Position: Building the Bridge",
		subtitle = "The must-know Rook endgame technique to shelter your King and promote",
		startFEN = "1K1k4/1P6/8/8/8/8/r7/2R5 w - - 0 1",
		uciLine = "c1d1 d8e7 d1d4 a2a1 b8c7 a1c1 c7b6 c1b1 b6c6 b1c1 c6b5 c1b1 d4b4",
		notes = {
			[1] = "1. Rd1+ drives Black's King one file away from the pawn.",
			[3] = "2. Rd4!! cuts off the King and rises to the 4th rank ready to build the bridge.",
			[5] = "3. Kc7 steps out; Black must start vertical checks from behind.",
			[13] = "7. Rb4! The bridge blocks the final check — White promotes next move!",
		},
	},
	{
		id = "retis_study_1921",
		title = "Reti's Paradoxical King Chase (1921)",
		subtitle = "One diagonal step chases TWO distant goals at once!",
		startFEN = "7K/8/k1P5/7p/8/8/8/8 w - - 0 1",
		uciLine = "h8g7 h5h4 g7f6 a6b6 f6e5 h4h3 e5d6 h3h2 c6c7 b6b7 d6d7",
		notes = {
			[1] = "White looks hopelessly behind the h-pawn — yet 1. Kg7!! approaches BOTH the h-pawn and c6.",
			[3] = "2. Kf6!! threatens Ke6-d7 while entering the square of Black's h-pawn.",
			[7] = "4. Kd6! White catches the h-pawn OR supports c7 at the exact same moment.",
			[11] = "6. Kd7! Both pawns promote — miraculous draw!",
		},
	},
	{
		id = "smothered_queen_immortal",
		title = "Philidor's Legacy (Smothered Mate)",
		subtitle = "The classic Knight-and-Queen double checkmate motif",
		startFEN = "5rk1/5Npp/8/8/8/1Q6/8/6K1 w - - 0 1",
		uciLine = "f7h6 g8h8 b3g8 f8g8 h6f7",
		notes = {
			[1] = "1. Nh6+!! Double check! Black's King must move to h8 (1...Kf8 2. Qf7#).",
			[3] = "2. Qg8+!! Sacrifices the Queen to force Black's Rook to block the escape square.",
			[5] = "3. Nf7# — Pure Smothered Checkmate!",
		},
	},
	{
		id = "byrne_fischer_1956",
		title = "Game of the Century (Byrne vs Bobby Fischer, 1956)",
		subtitle = "13-year-old Bobby Fischer's immortal Queen sacrifice & windmill finish",
		uciLine = "g1f3 g8f6 c2c4 g7g6 b1c3 f8g7 d2d4 e8g8 c1f4 d7d5 d1b3 d5c4 b3c4 c7c6 e2e4 b8d7 a1d1 d7b6 c4c5 c8g4 f4g5 b6a4 c5a3 a4c3 b2c3 f6e4 g5e7 d8b6 f1c4 e4c3 e7c5 f8e8 e1f1 g4e6 c5b6 e6c4 f1g1 c3e2 g1f1 e2d4 f1g1 d4e2 g1f1 e2c3 f1g1 a7b6 a3b4 a8a4 b4b6 c3d1 h2h3 a4a2 g1h2 d1f2 h1e1 e8e1 b6d8 g7f8 f3e1 c4d5 e1f3 f2e4 d8b8 b7b5 h3h4 h7h5 f3e5 g8g7 h2g1 f8c5 g1f1 e4g3 f1e1 c5b4 e1d1 d5b3 d1c1 g3e2 c1b1 e2c3 b1c1 a2c2",
		notes = {
			[22] = "11...Na4!! Fischer sacrifices a pawn and opens the center against White's uncastled King.",
			[34] = "17...Be6!! The immortal Queen sacrifice! If 18. Bxb6 Bxc4+ unleashes a devastating windmill.",
			[36] = "18...Bxc4+! The windmill begins: Fischer scoops material with discovered checks.",
			[82] = "41...Rc2# — Pure checkmate with coordinated minor pieces and Rook!",
		},
	},
}

function M.listStudies()
	return M.MASTER_STUDIES
end

function M.getStudy(idOrIdx)
	if type(idOrIdx) == "number" then
		return M.MASTER_STUDIES[((idOrIdx - 1) % #M.MASTER_STUDIES) + 1]
	end
	for i = 1, #M.MASTER_STUDIES do
		if M.MASTER_STUDIES[i].id == idOrIdx then
			return M.MASTER_STUDIES[i]
		end
	end
	return M.MASTER_STUDIES[1]
end

function M.compileStudy(study)
	local s = (type(study) == "table") and study or M.getStudy(study)
	if not s then return nil, "study not found" end
	local pos = s.startFEN and assert(B.fromFEN(s.startFEN)) or B.initialPosition()
	local positions = { [0] = B.clone(pos) }
	local moves = {}
	local sans = {}
	for tok in tostring(s.uciLine or ""):gmatch("%S+") do
		local m = FEN.matchUCI(pos, tok)
		if not m then
			return nil, "illegal move in study: " .. tok
		end
		sans[#sans + 1] = FEN.toSAN(pos, m)
		moves[#moves + 1] = m
		B.applyMove(pos, m)
		positions[#positions + 1] = B.clone(pos)
	end
	return {
		id = s.id or "custom",
		title = s.title or "Study Chapter",
		subtitle = s.subtitle or "",
		notes = s.notes or {},
		startFEN = s.startFEN,
		moves = moves,
		sans = sans,
		positions = positions,
	}
end

function M.validateAll()
	local errs = {}
	for i = 1, #M.MASTER_STUDIES do
		local c, err = M.compileStudy(M.MASTER_STUDIES[i])
		if not c then
			errs[#errs + 1] = tostring(M.MASTER_STUDIES[i].id) .. ": " .. tostring(err)
		end
	end
	return #errs == 0, errs
end

-- User Study Notebook helpers (stored neatly in Vault settings table)
function M.addChapter(chapters, entry)
	local list = (type(chapters) == "table") and chapters or {}
	list[#list + 1] = {
		id = entry.id or ("ch_" .. tostring(os.time()) .. "_" .. tostring(#list + 1)),
		title = tostring(entry.title or ("Chapter " .. tostring(#list + 1))),
		subtitle = tostring(entry.subtitle or "Custom saved position / game"),
		startFEN = entry.startFEN,
		uciLine = tostring(entry.uciLine or ""),
		notes = (type(entry.notes) == "table") and entry.notes or {},
		createdAt = tonumber(entry.createdAt) or os.time(),
	}
	return list, list[#list]
end

-- =========================================================================
-- INTERACTIVE BOARD EDITOR & FEN VALIDATOR
-- =========================================================================
function M.createEditorState(fromPos)
	local board = {}
	for s = 0, 63 do
		board[s] = fromPos and fromPos.board[s] or 0
	end
	return {
		active = true,
		board = board,
		side = fromPos and fromPos.side or B.WHITE,
		castling = fromPos and fromPos.castling or 15,
		selectedPiece = B.P_QUEEN,
	}
end

function M.clearEditorBoard(st)
	for s = 0, 63 do st.board[s] = 0 end
	st.castling = 0
	return st
end

function M.resetEditorBoard(st)
	local init = B.initialPosition()
	for s = 0, 63 do st.board[s] = init.board[s] end
	st.side = B.WHITE
	st.castling = 15
	return st
end

function M.setEditorPiece(st, sq, pieceCode)
	if not st or sq == nil or sq < 0 or sq > 63 then return false end
	if type(pieceCode) == "string" then
		local map = {
			wP = 1, wN = 2, wB = 3, wR = 4, wQ = 5, wK = 6,
			bP = -1, bN = -2, bB = -3, bR = -4, bQ = -5, bK = -6,
			empty = 0, [""] = 0,
		}
		pieceCode = map[pieceCode] or 0
	end
	st.board[sq] = tonumber(pieceCode) or 0
	return true
end

function M.validateEditor(st)
	if not st then return false, "no editor state" end
	local wk, bk = 0, 0
	local wkSq, bkSq = -1, -1
	for s = 0, 63 do
		local p = st.board[s] or 0
		if p == B.P_KING then wk = wk + 1; wkSq = s
		elseif p == -B.P_KING then bk = bk + 1; bkSq = s
		elseif math.abs(p) == B.P_PAWN then
			local r = (s - s % 8) / 8
			if r == 0 or r == 7 then
				return false, "Pawns cannot stand on Rank 1 or Rank 8"
			end
		end
	end
	if wk ~= 1 then return false, "Board must contain exactly 1 White King" end
	if bk ~= 1 then return false, "Board must contain exactly 1 Black King" end
	local opp = -st.side
	local oppKingSq = (opp == B.WHITE) and wkSq or bkSq
	if B.isSquareAttacked(st.board, oppKingSq, st.side) then
		return false, "Opponent King is already in check on your turn"
	end
	return true, nil
end

function M.editorToFEN(st)
	local rows = {}
	for r = 7, 0, -1 do
		local empty = 0
		local rowStr = {}
		for f = 0, 7 do
			local p = st.board[r * 8 + f] or 0
			if p == 0 then
				empty = empty + 1
			else
				if empty > 0 then rowStr[#rowStr + 1] = tostring(empty); empty = 0 end
				rowStr[#rowStr + 1] = PIECE_TO_CHAR[p] or "P"
			end
		end
		if empty > 0 then rowStr[#rowStr + 1] = tostring(empty) end
		rows[#rows + 1] = table.concat(rowStr)
	end

	-- Auto-strip invalid castling flags if King/Rooks are not on home squares
	local cMask = st.castling or 0
	if st.board[4] ~= B.P_KING then cMask = cMask - (cMask % 4) end
	if st.board[60] ~= -B.P_KING then cMask = cMask % 4 end
	local cChars = {}
	if (cMask % 2) >= 1 and st.board[7] == B.P_ROOK and st.board[4] == B.P_KING then cChars[#cChars + 1] = "K" end
	if ((cMask - (cMask % 2)) % 4) >= 2 and st.board[0] == B.P_ROOK and st.board[4] == B.P_KING then cChars[#cChars + 1] = "Q" end
	if ((cMask - (cMask % 4)) % 8) >= 4 and st.board[63] == -B.P_ROOK and st.board[60] == -B.P_KING then cChars[#cChars + 1] = "k" end
	if cMask >= 8 and st.board[56] == -B.P_ROOK and st.board[60] == -B.P_KING then cChars[#cChars + 1] = "q" end
	local cStr = (#cChars > 0) and table.concat(cChars) or "-"

	local sideChar = (st.side == B.BLACK) and "b" or "w"
	return string.format("%s %s %s - 0 1", table.concat(rows, "/"), sideChar, cStr)
end

return M
