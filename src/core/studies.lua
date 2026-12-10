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

-- 5 Famous Annotated Master Studies (100% legal UCI sequences + ply commentary).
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
		title = "Game of the Century Opening (Byrne vs Fischer, 1956)",
		subtitle = "13-year-old Bobby Fischer's Grunfeld counterattack & Queen sacrifice",
		uciLine = "g1f3 g8f6 c2c4 g7g6 b1c3 f8g7 d2d4 e8g8 c1f4 d7d5 d1b3 d5c4 b3c4 c7c6 e2e4 b8d7 a1d1 d7b6 c4c5 c8g4 f4g5 b6a4 c5a3 a4c3 b2c3 f6e4",
		notes = {
			[10] = "5...d5 strikes straight into White's center before White castles.",
			[22] = "11...Na4!! launches a stunning queenside & tactical counterattack.",
			[26] = "13...Nxe4! opens the e-file directly against White's uncastled King.",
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
