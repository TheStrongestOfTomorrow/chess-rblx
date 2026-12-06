--!optimize 2
-- src/core/moves.lua
-- Pseudo-legal and fully-legal move generation. Pure Luau/Lua.
local bit = require("src.core.bit32")
local B = require("src.core.board")

local tableCreate = table.create or function(n)
	return {}
end

local P_PAWN, P_KNIGHT, P_BISHOP, P_ROOK, P_QUEEN, P_KING = 1, 2, 3, 4, 5, 6
local WHITE_PROMOS = { 5, 4, 3, 2 }
local BLACK_PROMOS = { -5, -4, -3, -2 }
local PAWN_DF = { -1, 1 }

local function pseudo(pos, side)
	side = side or pos.side
	local b, enemy = pos.board, -side
	local moves = tableCreate(48)
	local fwd = side == 1 and 1 or -1
	local startRank = side == 1 and 1 or 6
	local promoRank = side == 1 and 7 or 0
	local promos = side == 1 and WHITE_PROMOS or BLACK_PROMOS
	local pawnPiece = side * P_PAWN

	for s = 0, 63 do
		local p = b[s]
		if p ~= 0 and B.colorOf(p) == side then
			local t, f, r = B.typeOf(p), s % 8, (s - s % 8) / 8
			if p == pawnPiece then
				local r1 = r + fwd
				if r1 >= 0 and r1 <= 7 then
					local to1 = s + fwd * 8
					if b[to1] == 0 then
						if r1 == promoRank then
							for i = 1, 4 do
								moves[#moves + 1] = { from = s, to = to1, piece = p, cap = 0, capSq = to1, promo = promos[i], flag = "n" }
							end
						else
							moves[#moves + 1] = { from = s, to = to1, piece = p, cap = 0, capSq = to1, promo = 0, flag = "n" }
							if r == startRank then
								local to2 = s + fwd * 16
								if b[to2] == 0 then
									moves[#moves + 1] = { from = s, to = to2, piece = p, cap = 0, capSq = to2, promo = 0, flag = "p2" }
								end
							end
						end
					end
					for i = 1, 2 do
						local nf = f + PAWN_DF[i]
						if nf >= 0 and nf <= 7 then
							local toC = r1 * 8 + nf
							local tgt = b[toC]
							if tgt ~= 0 and B.colorOf(tgt) == enemy then
								if r1 == promoRank then
									for j = 1, 4 do
										moves[#moves + 1] = { from = s, to = toC, piece = p, cap = tgt, capSq = toC, promo = promos[j], flag = "n" }
									end
								else
									moves[#moves + 1] = { from = s, to = toC, piece = p, cap = tgt, capSq = toC, promo = 0, flag = "n" }
								end
							elseif pos.ep == toC then
								moves[#moves + 1] = { from = s, to = toC, piece = p, cap = enemy * P_PAWN, capSq = r * 8 + nf, promo = 0, flag = "e" }
							end
						end
					end
				end
			elseif t == P_KNIGHT or t == P_KING then
				local dirs = (t == P_KNIGHT) and B.KNIGHT_D or B.KING_D
				for i = 1, 8 do
					local d = dirs[i]
					local nf, nr = f + d[1], r + d[2]
					if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 then
						local to = nr * 8 + nf
						local tgt = b[to]
						if tgt == 0 or B.colorOf(tgt) == enemy then
							moves[#moves + 1] = { from = s, to = to, piece = p, cap = (tgt ~= 0 and tgt or 0), capSq = to, promo = 0, flag = "n" }
						end
					end
				end
			else
				local dirs = (t == P_BISHOP and B.BISHOP_D) or (t == P_ROOK and B.ROOK_D) or B.ALL_D
				local count = #dirs
				for i = 1, count do
					local d = dirs[i]
					local nf, nr = f + d[1], r + d[2]
					while nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 do
						local to = nr * 8 + nf
						local tgt = b[to]
						if tgt == 0 then
							moves[#moves + 1] = { from = s, to = to, piece = p, cap = 0, capSq = to, promo = 0, flag = "n" }
						else
							if B.colorOf(tgt) == enemy then
								moves[#moves + 1] = { from = s, to = to, piece = p, cap = tgt, capSq = to, promo = 0, flag = "n" }
							end
							break
						end
						nf = nf + d[1]
						nr = nr + d[2]
					end
				end
			end
		end
	end

	-- Castling (king must not be in check, nor pass through or land on an attacked square).
	if side == 1 then
		if bit.band(pos.castling, 1) ~= 0 and b[4] == P_KING and b[5] == 0 and b[6] == 0 and b[7] == P_ROOK then
			if not B.isSquareAttacked(b, 4, -1) and not B.isSquareAttacked(b, 5, -1) and not B.isSquareAttacked(b, 6, -1) then
				moves[#moves + 1] = { from = 4, to = 6, piece = P_KING, cap = 0, capSq = 6, promo = 0, flag = "c" }
			end
		end
		if bit.band(pos.castling, 2) ~= 0 and b[4] == P_KING and b[3] == 0 and b[2] == 0 and b[1] == 0 and b[0] == P_ROOK then
			if not B.isSquareAttacked(b, 4, -1) and not B.isSquareAttacked(b, 3, -1) and not B.isSquareAttacked(b, 2, -1) then
				moves[#moves + 1] = { from = 4, to = 2, piece = P_KING, cap = 0, capSq = 2, promo = 0, flag = "c" }
			end
		end
	else
		if bit.band(pos.castling, 4) ~= 0 and b[60] == -P_KING and b[61] == 0 and b[62] == 0 and b[63] == -P_ROOK then
			if not B.isSquareAttacked(b, 60, 1) and not B.isSquareAttacked(b, 61, 1) and not B.isSquareAttacked(b, 62, 1) then
				moves[#moves + 1] = { from = 60, to = 62, piece = -P_KING, cap = 0, capSq = 62, promo = 0, flag = "c" }
			end
		end
		if bit.band(pos.castling, 8) ~= 0 and b[60] == -P_KING and b[59] == 0 and b[58] == 0 and b[57] == 0 and b[56] == -P_ROOK then
			if not B.isSquareAttacked(b, 60, 1) and not B.isSquareAttacked(b, 59, 1) and not B.isSquareAttacked(b, 58, 1) then
				moves[#moves + 1] = { from = 60, to = 58, piece = -P_KING, cap = 0, capSq = 58, promo = 0, flag = "c" }
			end
		end
	end

	return moves
end

local function legal(pos)
	local pseudoMoves = pseudo(pos, pos.side)
	local legalMoves = tableCreate(#pseudoMoves)
	local b = pos.board
	local mySide = pos.side
	local kingSq = B.findKing(b, mySide)
	for i = 1, #pseudoMoves do
		local m = pseudoMoves[i]
		local prev = B.applyMove(pos, m)
		local checkSq = (B.typeOf(m.piece) == P_KING) and m.to or kingSq
		if not B.isSquareAttacked(b, checkSq, -mySide) then
			legalMoves[#legalMoves + 1] = m
		end
		B.unmake(pos, m, prev)
	end
	return legalMoves
end

local M = {}
M.pseudo = pseudo
M.legal = legal
return M
