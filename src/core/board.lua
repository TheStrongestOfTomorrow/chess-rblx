--!optimize 2
-- src/core/board.lua
-- Board model, FEN import/export, make/unmake, attack detection. Pure Luau/Lua.
local bit = require("src.core.bit32")
local Zob = require("src.core.zobrist")

local tableCreate = table.create or function(n, v)
	local t = {}
	if v ~= nil then
		for i = 1, n do t[i] = v end
	end
	return t
end

-- Piece encoding: 0 empty; white positive 1..6 (P N B R Q K); black negative.
local P_PAWN, P_KNIGHT, P_BISHOP, P_ROOK, P_QUEEN, P_KING = 1, 2, 3, 4, 5, 6
local C = {
	P_PAWN = P_PAWN, P_KNIGHT = P_KNIGHT, P_BISHOP = P_BISHOP,
	P_ROOK = P_ROOK, P_QUEEN = P_QUEEN, P_KING = P_KING,
	WHITE = 1, BLACK = -1,
}

local function sq(file, rank) return rank * 8 + file end -- a1 = 0 .. h8 = 63
local function fileOf(s) return s % 8 end
local function rankOf(s) return (s - s % 8) / 8 end
local function colorOf(p) return p > 0 and 1 or -1 end
local function typeOf(p) return p > 0 and p or -p end
C.sq, C.fileOf, C.rankOf, C.colorOf, C.typeOf = sq, fileOf, rankOf, colorOf, typeOf

local KNIGHT_D = { {1,2},{2,1},{2,-1},{1,-2},{-1,-2},{-2,-1},{-2,1},{-1,2} }
local KING_D   = { {1,0},{1,1},{0,1},{-1,1},{-1,0},{-1,-1},{0,-1},{1,-1} }
local BISHOP_D = { {1,1},{1,-1},{-1,1},{-1,-1} }
local ROOK_D   = { {1,0},{-1,0},{0,1},{0,-1} }
local ALL_D    = { {1,1},{1,-1},{-1,1},{-1,-1},{1,0},{-1,0},{0,1},{0,-1} }
C.KNIGHT_D, C.KING_D, C.BISHOP_D, C.ROOK_D, C.ALL_D = KNIGHT_D, KING_D, BISHOP_D, ROOK_D, ALL_D

local PIECE_CHARS = { "P", "N", "B", "R", "Q", "K" }
local CHAR_TO_TYPE = { p = P_PAWN, n = P_KNIGHT, b = P_BISHOP, r = P_ROOK, q = P_QUEEN, k = P_KING }
local ROOK_CASTLE_MASK = { [0] = 2, [7] = 1, [56] = 8, [63] = 4 }
local PAWN_DF = { -1, 1 }

function C.findKing(board, color)
	local k = color * P_KING
	for i = 0, 63 do
		if board[i] == k then return i end
	end
	return -1
end

function C.isSquareAttacked(board, s, byColor)
	if s < 0 or s > 63 then return false end
	local f, r = s % 8, (s - s % 8) / 8
	local pfwd = byColor == 1 and 1 or -1
	local pawnPiece = byColor * P_PAWN
	for i = 1, 2 do
		local nf, nr = f + PAWN_DF[i], r - pfwd
		if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 and board[nr * 8 + nf] == pawnPiece then
			return true
		end
	end
	local knightPiece = byColor * P_KNIGHT
	for i = 1, 8 do
		local d = KNIGHT_D[i]
		local nf, nr = f + d[1], r + d[2]
		if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 and board[nr * 8 + nf] == knightPiece then
			return true
		end
	end
	local kingPiece = byColor * P_KING
	for i = 1, 8 do
		local d = KING_D[i]
		local nf, nr = f + d[1], r + d[2]
		if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 and board[nr * 8 + nf] == kingPiece then
			return true
		end
	end
	local bishopPiece, queenPiece = byColor * P_BISHOP, byColor * P_QUEEN
	for i = 1, 4 do
		local d = BISHOP_D[i]
		local nf, nr = f + d[1], r + d[2]
		while nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 do
			local p = board[nr * 8 + nf]
			if p ~= 0 then
				if p == bishopPiece or p == queenPiece then return true end
				break
			end
			nf = nf + d[1]
			nr = nr + d[2]
		end
	end
	local rookPiece = byColor * P_ROOK
	for i = 1, 4 do
		local d = ROOK_D[i]
		local nf, nr = f + d[1], r + d[2]
		while nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 do
			local p = board[nr * 8 + nf]
			if p ~= 0 then
				if p == rookPiece or p == queenPiece then return true end
				break
			end
			nf = nf + d[1]
			nr = nr + d[2]
		end
	end
	return false
end

function C.initialPosition()
	local board = tableCreate(64, 0)
	board[0] = 0
	for i = 1, 63 do board[i] = 0 end
	local back = { P_ROOK, P_KNIGHT, P_BISHOP, P_QUEEN, P_KING, P_BISHOP, P_KNIGHT, P_ROOK }
	for f = 0, 7 do
		board[sq(f, 0)] = back[f + 1]
		board[sq(f, 1)] = P_PAWN
		board[sq(f, 6)] = -P_PAWN
		board[sq(f, 7)] = -back[f + 1]
	end
	return {
		board = board,
		side = 1,
		castling = 15,
		castleRooks = { wk = 7, wq = 0, bk = 63, bq = 56 },
		ep = -1,
		halfmove = 0,
		fullmove = 1,
		key = Zob.compute(board, 1, 15, -1),
	}
end

function C.clone(pos)
	local board = tableCreate(64, 0)
	for i = 0, 63 do board[i] = pos.board[i] end
	local cr = pos.castleRooks
	return {
		board = board,
		side = pos.side,
		castling = pos.castling,
		castleRooks = cr and { wk = cr.wk, wq = cr.wq, bk = cr.bk, bq = cr.bq } or { wk = 7, wq = 0, bk = 63, bq = 56 },
		ep = pos.ep,
		halfmove = pos.halfmove,
		fullmove = pos.fullmove,
		key = { lo = pos.key.lo, hi = pos.key.hi },
	}
end

function C.fromFEN(fen)
	if type(fen) ~= "string" then return nil, "FEN must be a string" end
	local parts = tableCreate(6)
	for w in fen:gmatch("%S+") do
		parts[#parts + 1] = w
	end
	if #parts < 2 then return nil, "incomplete FEN" end
	local rows = tableCreate(8)
	for r in parts[1]:gmatch("[^/]+") do
		rows[#rows + 1] = r
	end
	if #rows ~= 8 then return nil, "FEN must have 8 ranks" end

	local board = tableCreate(64, 0)
	for i = 0, 63 do board[i] = 0 end
	for rank = 0, 7 do
		local row = rows[rank + 1]
		local file = 0
		for ch in row:gmatch(".") do
			local byte = string.byte(ch)
			if byte >= 49 and byte <= 56 then
				file = file + (byte - 48)
			else
				local low = string.lower(ch)
				local pt = CHAR_TO_TYPE[low]
				if not pt then return nil, "invalid FEN piece: " .. ch end
				if file > 7 then return nil, "rank overflow in FEN" end
				local col = (ch == low) and -1 or 1
				board[sq(file, 7 - rank)] = col * pt
				file = file + 1
			end
		end
		if file ~= 8 then return nil, "invalid rank width in FEN" end
	end

	local side = (parts[2] == "b") and -1 or 1

	-- Locate Kings & back-rank Rooks to support both Standard and Chess960 / X-FEN castling.
	local wK, bK = 4, 60
	for f = 0, 7 do
		if board[f] == P_KING then wK = f end
		if board[56 + f] == -P_KING then bK = 56 + f end
	end
	local wkRook, wqRook, bkRook, bqRook = 7, 0, 63, 56
	for f = 7, 0, -1 do
		if board[f] == P_ROOK and f > wK then wkRook = f; break end
	end
	for f = 0, 7 do
		if board[f] == P_ROOK and f < wK then wqRook = f; break end
	end
	for f = 7, 0, -1 do
		if board[56 + f] == -P_ROOK and (56 + f) > bK then bkRook = 56 + f; break end
	end
	for f = 0, 7 do
		if board[56 + f] == -P_ROOK and (56 + f) < bK then bqRook = 56 + f; break end
	end

	local cast = 0
	if parts[3] and parts[3] ~= "-" then
		for ch in parts[3]:gmatch(".") do
			local byte = string.byte(ch)
			if ch == "K" then
				cast = bit.bor(cast, 1)
			elseif ch == "Q" then
				cast = bit.bor(cast, 2)
			elseif ch == "k" then
				cast = bit.bor(cast, 4)
			elseif ch == "q" then
				cast = bit.bor(cast, 8)
			elseif byte >= 65 and byte <= 72 then
				local rf = byte - 65
				if rf > wK then
					cast = bit.bor(cast, 1); wkRook = rf
				elseif rf < wK then
					cast = bit.bor(cast, 2); wqRook = rf
				end
			elseif byte >= 97 and byte <= 104 then
				local rf = byte - 97
				if (56 + rf) > bK then
					cast = bit.bor(cast, 4); bkRook = 56 + rf
				elseif (56 + rf) < bK then
					cast = bit.bor(cast, 8); bqRook = 56 + rf
				end
			end
		end
	end
	local ep = -1
	if parts[4] and parts[4] ~= "-" then
		local f = string.byte(parts[4], 1) - 97
		local r = tonumber(string.sub(parts[4], 2))
		if f >= 0 and f <= 7 and r and r >= 1 and r <= 8 then
			ep = sq(f, r - 1)
		end
	end
	local half = tonumber(parts[5]) or 0
	local full = tonumber(parts[6]) or 1
	return {
		board = board,
		side = side,
		castling = cast,
		castleRooks = { wk = wkRook, wq = wqRook, bk = bkRook, bq = bqRook },
		ep = ep,
		halfmove = half,
		fullmove = full,
		key = Zob.compute(board, side, cast, ep),
	}
end

function C.toFEN(pos)
	local b = pos.board
	local rankStrs = tableCreate(8)
	for rank = 7, 0, -1 do
		local parts = tableCreate(8)
		local empty = 0
		for file = 0, 7 do
			local p = b[sq(file, rank)]
			if p == 0 then
				empty = empty + 1
			else
				if empty > 0 then
					parts[#parts + 1] = tostring(empty)
					empty = 0
				end
				local ch = PIECE_CHARS[typeOf(p)]
				parts[#parts + 1] = (p > 0) and ch or string.lower(ch)
			end
		end
		if empty > 0 then
			parts[#parts + 1] = tostring(empty)
		end
		rankStrs[#rankStrs + 1] = table.concat(parts)
	end
	local side = pos.side == 1 and "w" or "b"
	local cr = pos.castleRooks
	local is960 = cr and (
		(bit.band(pos.castling, 1) ~= 0 and (cr.wk ~= 7 or b[4] ~= P_KING))
		or (bit.band(pos.castling, 2) ~= 0 and (cr.wq ~= 0 or b[4] ~= P_KING))
		or (bit.band(pos.castling, 4) ~= 0 and (cr.bk ~= 63 or b[60] ~= -P_KING))
		or (bit.band(pos.castling, 8) ~= 0 and (cr.bq ~= 56 or b[60] ~= -P_KING))
	)
	local castParts = tableCreate(4)
	if is960 then
		if bit.band(pos.castling, 1) ~= 0 then castParts[#castParts + 1] = string.char(65 + (cr.wk % 8)) end
		if bit.band(pos.castling, 2) ~= 0 then castParts[#castParts + 1] = string.char(65 + (cr.wq % 8)) end
		if bit.band(pos.castling, 4) ~= 0 then castParts[#castParts + 1] = string.char(97 + (cr.bk % 8)) end
		if bit.band(pos.castling, 8) ~= 0 then castParts[#castParts + 1] = string.char(97 + (cr.bq % 8)) end
	else
		if bit.band(pos.castling, 1) ~= 0 then castParts[#castParts + 1] = "K" end
		if bit.band(pos.castling, 2) ~= 0 then castParts[#castParts + 1] = "Q" end
		if bit.band(pos.castling, 4) ~= 0 then castParts[#castParts + 1] = "k" end
		if bit.band(pos.castling, 8) ~= 0 then castParts[#castParts + 1] = "q" end
	end
	local cast = (#castParts > 0) and table.concat(castParts) or "-"
	local ep = "-"
	if pos.ep ~= -1 then
		ep = string.char(97 + fileOf(pos.ep)) .. tostring(rankOf(pos.ep) + 1)
	end
	return table.concat({
		table.concat(rankStrs, "/"),
		side,
		cast,
		ep,
		tostring(pos.halfmove),
		tostring(pos.fullmove),
	}, " ")
end

-- Make a move, mutating pos and updating the Zobrist key incrementally.
function C.make(pos, m)
	local b, enemy = pos.board, -pos.side
	local pt = typeOf(m.piece)
	local cr = pos.castleRooks
	if m.flag == "c" then
		local rfrom, rto = m.rfrom, m.rto
		if not rfrom or not rto then
			if m.to == 6 then rfrom, rto = cr and cr.wk or 7, 5
			elseif m.to == 2 then rfrom, rto = cr and cr.wq or 0, 3
			elseif m.to == 62 then rfrom, rto = cr and cr.bk or 63, 61
			else rfrom, rto = cr and cr.bq or 56, 59 end
		end
		local rook = b[rfrom]
		Zob.xorPiece(pos.key, m.piece, m.from)
		b[m.from] = 0
		Zob.xorPiece(pos.key, rook, rfrom)
		b[rfrom] = 0
		b[m.to] = m.piece
		Zob.xorPiece(pos.key, m.piece, m.to)
		b[rto] = rook
		Zob.xorPiece(pos.key, rook, rto)
	else
		Zob.xorPiece(pos.key, m.piece, m.from)
		if m.flag == "e" then
			Zob.xorPiece(pos.key, m.cap, m.capSq)
			b[m.capSq] = 0
		elseif m.cap ~= 0 then
			Zob.xorPiece(pos.key, m.cap, m.to)
		end
		b[m.from] = 0
		if m.promo ~= 0 then
			b[m.to] = m.promo
			Zob.xorPiece(pos.key, m.promo, m.to)
		else
			b[m.to] = m.piece
			Zob.xorPiece(pos.key, m.piece, m.to)
		end
	end
	local oc, nc = pos.castling, pos.castling
	if oc ~= 0 then
		if pt == P_KING then
			if pos.side == 1 then
				nc = bit.band(nc, bit.bnot(3))
			else
				nc = bit.band(nc, bit.bnot(12))
			end
		end
		if cr then
			if m.from == cr.wk or m.to == cr.wk then nc = bit.band(nc, bit.bnot(1)) end
			if m.from == cr.wq or m.to == cr.wq then nc = bit.band(nc, bit.bnot(2)) end
			if m.from == cr.bk or m.to == cr.bk then nc = bit.band(nc, bit.bnot(4)) end
			if m.from == cr.bq or m.to == cr.bq then nc = bit.band(nc, bit.bnot(8)) end
		else
			local mFrom = ROOK_CASTLE_MASK[m.from]
			if mFrom then nc = bit.band(nc, bit.bnot(mFrom)) end
			local mTo = ROOK_CASTLE_MASK[m.to]
			if mTo then nc = bit.band(nc, bit.bnot(mTo)) end
		end
	end
	if oc ~= nc then
		local diff = bit.bxor(oc, nc)
		for i = 0, 3 do
			if bit.band(diff, bit.lshift(1, i)) ~= 0 then
				Zob.xorCastling(pos.key, i + 1)
			end
		end
		pos.castling = nc
	end
	if pos.ep ~= -1 then Zob.xorEp(pos.key, fileOf(pos.ep)) end
	if m.flag == "p2" then
		pos.ep = (m.from + m.to) / 2
		Zob.xorEp(pos.key, fileOf(pos.ep))
	else
		pos.ep = -1
	end
	if pt == P_PAWN or m.cap ~= 0 or m.flag == "e" then
		pos.halfmove = 0
	else
		pos.halfmove = pos.halfmove + 1
	end
	Zob.xorSide(pos.key)
	pos.side = enemy
	if enemy == 1 then pos.fullmove = pos.fullmove + 1 end
end

function C.unmake(pos, m, prev)
	local b = pos.board
	Zob.xorSide(pos.key)
	pos.side = -pos.side
	pos.fullmove = prev.f
	pos.halfmove = prev.h
	if pos.ep ~= -1 then Zob.xorEp(pos.key, fileOf(pos.ep)) end
	if prev.e ~= -1 then Zob.xorEp(pos.key, fileOf(prev.e)) end
	pos.ep = prev.e
	if pos.castling ~= prev.c then
		local diff = bit.bxor(pos.castling, prev.c)
		for i = 0, 3 do
			if bit.band(diff, bit.lshift(1, i)) ~= 0 then
				Zob.xorCastling(pos.key, i + 1)
			end
		end
		pos.castling = prev.c
	end
	if m.flag == "c" then
		local cr = pos.castleRooks
		local rfrom, rto = m.rfrom, m.rto
		if not rfrom or not rto then
			if m.to == 6 then rfrom, rto = cr and cr.wk or 7, 5
			elseif m.to == 2 then rfrom, rto = cr and cr.wq or 0, 3
			elseif m.to == 62 then rfrom, rto = cr and cr.bk or 63, 61
			else rfrom, rto = cr and cr.bq or 56, 59 end
		end
		local rook = b[rto]
		Zob.xorPiece(pos.key, m.piece, m.to)
		b[m.to] = 0
		Zob.xorPiece(pos.key, rook, rto)
		b[rto] = 0
		b[m.from] = m.piece
		Zob.xorPiece(pos.key, m.piece, m.from)
		b[rfrom] = rook
		Zob.xorPiece(pos.key, rook, rfrom)
	else
		local moved = (m.promo ~= 0) and m.promo or m.piece
		Zob.xorPiece(pos.key, moved, m.to)
		b[m.to] = 0
		b[m.from] = m.piece
		Zob.xorPiece(pos.key, m.piece, m.from)
		if m.cap ~= 0 then
			Zob.xorPiece(pos.key, m.cap, m.capSq)
			b[m.capSq] = m.cap
		end
	end
end

function C.applyMove(pos, m)
	local prev = { c = pos.castling, e = pos.ep, h = pos.halfmove, f = pos.fullmove }
	C.make(pos, m)
	return prev
end

-- Legal move generation helper (lazy-required to avoid circular init load).
function C.legalMoves(pos)
	local M = require("src.core.moves")
	return M.legal(pos)
end

return C
