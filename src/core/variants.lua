--!optimize 2
-- src/core/variants.lua
-- Chess Variants & Handicap Presets:
--   - Fischer Random (Chess960) full 0..959 deterministic setup generator
--   - King of the Hill (KOTH): reaching d4/e4/d5/e5 with the King wins!
--   - Three-Check: delivering 3 checks wins!
--   - Odds / Handicap setups (Queen Odds, Rook Odds, Knight Odds, Pawn Wave)
local B = require("src.core.board")
local FEN = require("src.core.fen")

local M = {}

local KOTH_SQUARES = {
	[FEN.parseSquare("d4")] = true,
	[FEN.parseSquare("e4")] = true,
	[FEN.parseSquare("d5")] = true,
	[FEN.parseSquare("e5")] = true,
}

-- Standard FIDE Chess960 Scharnagl 0..959 mapping (produces valid FEN without castling flags).
function M.chess960Rank(id)
	local n = math.floor(tonumber(id) or 518) % 960
	if n < 0 then n = n + 960 end
	local row = { false, false, false, false, false, false, false, false }

	local n2 = math.floor(n / 4)
	local b1 = n % 4
	row[b1 * 2 + 2] = "B"

	local n3 = math.floor(n2 / 4)
	local b2 = n2 % 4
	row[b2 * 2 + 1] = "B"

	local n4 = math.floor(n3 / 6)
	local qIdx = (n3 % 6) + 1
	local empty = 0
	for i = 1, 8 do
		if not row[i] then
			empty = empty + 1
			if empty == qIdx then
				row[i] = "Q"
				break
			end
		end
	end

	local knightTable = {
		{ 1, 2 }, { 1, 3 }, { 1, 4 }, { 1, 5 }, { 2, 3 },
		{ 2, 4 }, { 2, 5 }, { 3, 4 }, { 3, 5 }, { 4, 5 },
	}
	local pair = knightTable[(n4 % 10) + 1]
	local kEmpty = 0
	for i = 1, 8 do
		if not row[i] then
			kEmpty = kEmpty + 1
			if kEmpty == pair[1] or kEmpty == pair[2] then
				row[i] = "N"
			end
		end
	end

	local rem = { "R", "K", "R" }
	local rIdx = 1
	for i = 1, 8 do
		if not row[i] then
			row[i] = rem[rIdx]
			rIdx = rIdx + 1
		end
	end
	return table.concat(row)
end

function M.chess960FEN(id)
	local chosen = (id ~= nil) and tonumber(id) or math.random(0, 959)
	local whiteRank = M.chess960Rank(chosen)
	local blackRank = string.lower(whiteRank)
	return string.format("%s/pppppppp/8/8/8/8/PPPPPPPP/%s w KQkq - 0 1", blackRank, whiteRank), (chosen % 960)
end

M.VARIANTS = {
	{
		id = "standard",
		name = "Standard Chess",
		desc = "Classic FIDE rules from the standard starting position.",
		fen = function() return "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" end,
	},
	{
		id = "chess960",
		name = "Chess960 (Bobby Fischer Random)",
		desc = "Bobby Fischer's randomized back-rank chess (960 setups) behind pawns, with full Chess960 castling!",
		fen = function(seed) return M.chess960FEN(seed) end,
	},
	{
		id = "koth",
		name = "King of the Hill (KOTH)",
		desc = "Win by checkmate OR by marching your King safely onto d4, e4, d5, or e5!",
		fen = function() return "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" end,
	},
	{
		id = "threecheck",
		name = "Three-Check Chess",
		desc = "Win by checkmate OR by delivering 3 legal checks to the enemy King!",
		fen = function() return "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" end,
	},
	{
		id = "queen_odds",
		name = "Queen Odds (Bot Handicap)",
		desc = "Opponent starts without a Queen — great confidence booster vs Strong/Expert bots!",
		fen = function() return "rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" end,
	},
	{
		id = "rook_odds",
		name = "Rook Odds (Bot Handicap)",
		desc = "Opponent starts without the a8 Rook — test your conversion technique!",
		fen = function() return "1nbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQk - 0 1" end,
	},
	{
		id = "knight_odds",
		name = "Knight Odds (Bot Handicap)",
		desc = "Opponent starts without the b8 Knight — subtle positional advantage challenge.",
		fen = function() return "r1bqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" end,
	},
	{
		id = "horde_pawns",
		name = "Pawn Wave (Extra Pawns)",
		desc = "White commands an extra forward vanguard of pawns vs Black's full army!",
		fen = function() return "rnbqkbnr/pppppppp/8/8/2PPPP2/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" end,
	},
	{
		id = "racing_kings",
		name = "Racing Kings (Rank 8 Sprint)",
		desc = "No pawns — both Kings race across ranks 1-8! First King to step onto Rank 8 wins!",
		fen = function() return "8/8/8/8/8/8/krbnNBRK/qrbnNBRQ w - - 0 1" end,
	},
	{
		id = "knight_mare",
		name = "Knightmare Horde",
		desc = "White commands 7 leaping Knights + King against Black's classical army!",
		fen = function() return "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/NNNNKNNN w kq - 0 1" end,
	},
	{
		id = "pawn_storm",
		name = "Grand Pawn Storm",
		desc = "Twelve charging White pawns vs Black's heavy pieces — break through before getting swept!",
		fen = function() return "rnbqkbnr/pppppppp/8/8/1PPPPPP1/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" end,
	},
}

function M.list()
	return M.VARIANTS
end

function M.get(idOrIdx)
	if type(idOrIdx) == "number" then
		return M.VARIANTS[((idOrIdx - 1) % #M.VARIANTS) + 1]
	end
	for i = 1, #M.VARIANTS do
		if M.VARIANTS[i].id == idOrIdx then
			return M.VARIANTS[i]
		end
	end
	return M.VARIANTS[1]
end

function M.createState(variantId, seed)
	local v = M.get(variantId)
	local fen, extra = v.fen(seed)
	return {
		id = v.id,
		name = v.name,
		desc = v.desc,
		fen = fen,
		seed = extra,
		checksByWhite = 0,
		checksByBlack = 0,
	}
end

-- Check variant-specific extra win conditions after a move is committed.
-- `moverSide` is the side that JUST played the move (`B.WHITE` or `B.BLACK`).
function M.checkOutcome(state, pos, moverSide, isCheck)
	if not state or state.id == "standard" then
		return nil, nil
	end
	if state.id == "koth" then
		local kSq = B.findKing(pos.board, moverSide)
		if kSq and kSq >= 0 and KOTH_SQUARES[kSq] then
			local res = (moverSide == B.WHITE) and "1-0" or "0-1"
			return "koth", res
		end
	elseif state.id == "threecheck" and isCheck then
		if moverSide == B.WHITE then
			state.checksByWhite = (state.checksByWhite or 0) + 1
			if state.checksByWhite >= 3 then
				return "threecheck", "1-0"
			end
		else
			state.checksByBlack = (state.checksByBlack or 0) + 1
			if state.checksByBlack >= 3 then
				return "threecheck", "0-1"
			end
		end
	elseif state.id == "racing_kings" then
		local kSq = B.findKing(pos.board, moverSide)
		if kSq and kSq >= 0 and math.floor(kSq / 8) == 7 then
			local res = (moverSide == B.WHITE) and "1-0" or "0-1"
			return "racing_kings", res
		end
	end
	return nil, nil
end

return M
