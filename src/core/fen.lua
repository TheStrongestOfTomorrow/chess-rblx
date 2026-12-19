--!optimize 2
-- src/core/fen.lua
-- Standard Algebraic Notation (SAN), UCI coordinate notation, and PGN import/export.
-- FEN import/export lives in src/core/board.lua. Pure Luau/Lua.
local B = require("src.core.board")
local Mv = require("src.core.moves")

local tableCreate = table.create or function(n)
	return {}
end

local P_PAWN, P_KNIGHT, P_BISHOP, P_ROOK, P_QUEEN, P_KING = 1, 2, 3, 4, 5, 6
local FILES = "abcdefgh"
local PIECE_LETTER = {
	[P_KNIGHT] = "N",
	[P_BISHOP] = "B",
	[P_ROOK] = "R",
	[P_QUEEN] = "Q",
	[P_KING] = "K",
}
local PROMO_CHAR = {
	[P_KNIGHT] = "n",
	[P_BISHOP] = "b",
	[P_ROOK] = "r",
	[P_QUEEN] = "q",
}

local M = {}

local function squareName(s)
	local f = (s % 8) + 1
	local r = ((s - s % 8) / 8) + 1
	return string.sub(FILES, f, f) .. tostring(r)
end
M.squareName = squareName

function M.parseSquare(name)
	if type(name) ~= "string" or #name ~= 2 then return nil end
	local f = string.byte(name, 1) - 97
	local r = string.byte(name, 2) - 49
	if f < 0 or f > 7 or r < 0 or r > 7 then return nil end
	return r * 8 + f
end

function M.toUCI(move)
	if move.flag == "c" and move.rfrom ~= nil then
		local stdFrom = (move.piece > 0) and 4 or 60
		local stdRook = (move.to == 6 and 7) or (move.to == 2 and 0) or (move.to == 62 and 63) or 56
		if move.from ~= stdFrom or move.rfrom ~= stdRook then
			return squareName(move.from) .. squareName(move.rfrom)
		end
	end
	local out = squareName(move.from) .. squareName(move.to)
	if move.promo ~= 0 then
		out = out .. (PROMO_CHAR[B.typeOf(move.promo)] or "q")
	end
	return out
end

function M.matchUCI(pos, uci)
	if type(uci) ~= "string" or #uci < 4 then return nil end
	local fromSq = M.parseSquare(string.sub(uci, 1, 2))
	local toSq = M.parseSquare(string.sub(uci, 3, 4))
	if not fromSq or not toSq then return nil end
	local promoCh = #uci >= 5 and string.lower(string.sub(uci, 5, 5)) or nil
	local legal = Mv.legal(pos)
	for i = 1, #legal do
		local m = legal[i]
		if m.from == fromSq and (m.to == toSq or (m.flag == "c" and m.rfrom == toSq)) then
			if promoCh then
				if m.promo ~= 0 and PROMO_CHAR[B.typeOf(m.promo)] == promoCh then
					return m
				end
			elseif m.promo == 0 or B.typeOf(m.promo) == P_QUEEN then
				return m
			end
		end
	end
	return nil
end

-- Build SAN for a legal move in the current position.
function M.toSAN(pos, move)
	local t = B.typeOf(move.piece)
	local out
	if t == P_KING and move.flag == "c" then
		out = (move.to == 6 or move.to == 62) and "O-O" or "O-O-O"
	else
		local dest = squareName(move.to)
		if t == P_PAWN then
			if move.cap ~= 0 then
				local ff = (move.from % 8) + 1
				out = string.sub(FILES, ff, ff) .. "x" .. dest
			else
				out = dest
			end
			if move.promo ~= 0 then
				out = out .. "=" .. (PIECE_LETTER[B.typeOf(move.promo)] or "Q")
			end
		else
			local legal = Mv.legal(pos)
			local peers = tableCreate(4)
			for i = 1, #legal do
				local m = legal[i]
				if m.to == move.to and B.typeOf(m.piece) == t and m.from ~= move.from then
					peers[#peers + 1] = m
				end
			end
			local disambig = ""
			if #peers > 0 then
				local ff = move.from % 8
				local rf = (move.from - ff) / 8
				local uniqueFile, uniqueRank = true, true
				for i = 1, #peers do
					local pf = peers[i].from % 8
					local pr = (peers[i].from - pf) / 8
					if pf == ff then uniqueFile = false end
					if pr == rf then uniqueRank = false end
				end
				if uniqueFile then
					disambig = string.sub(FILES, ff + 1, ff + 1)
				elseif uniqueRank then
					disambig = tostring(rf + 1)
				else
					disambig = string.sub(FILES, ff + 1, ff + 1) .. tostring(rf + 1)
				end
			end
			out = (PIECE_LETTER[t] or "?") .. disambig .. (move.cap ~= 0 and "x" or "") .. dest
		end
	end

	local prev = B.applyMove(pos, move)
	local oppKing = B.findKing(pos.board, pos.side)
	local inCheck = B.isSquareAttacked(pos.board, oppKing, -pos.side)
	local replies = inCheck and Mv.legal(pos) or nil
	B.unmake(pos, move, prev)
	if inCheck then
		out = out .. ((replies and #replies == 0) and "#" or "+")
	end
	return out
end

local function stripSuffix(san)
	return (san:gsub("[%+#!%?]+$", ""))
end

-- Parse a single SAN token into a legal move (or nil).
function M.matchSAN(pos, san)
	if type(san) ~= "string" or san == "" then return nil end
	local bare = stripSuffix(san)
	local legal = Mv.legal(pos)
	for i = 1, #legal do
		local m = legal[i]
		if stripSuffix(M.toSAN(pos, m)) == bare then
			return m
		end
	end
	local lower = string.lower(bare)
	if lower == "0-0" then lower = "o-o"
	elseif lower == "0-0-0" then lower = "o-o-o" end
	for i = 1, #legal do
		local m = legal[i]
		if string.lower(stripSuffix(M.toSAN(pos, m))) == lower then
			return m
		end
	end
	return nil
end

-- Export a game ({ moves = {...}, headers = {...}, startFEN = ..., result = ... }) to PGN.
function M.exportPGN(game)
	local pos
	if game.startFEN then
		pos = assert(B.fromFEN(game.startFEN))
	else
		pos = B.initialPosition()
	end
	local out = tableCreate(#game.moves + 8)
	if game.headers then
		local order = { "Event", "Site", "Date", "Round", "White", "Black", "Result" }
		for i = 1, #order do
			local k = order[i]
			if game.headers[k] then
				out[#out + 1] = string.format('[%s "%s"]', k, tostring(game.headers[k]))
			end
		end
		if game.startFEN then
			out[#out + 1] = '[SetUp "1"]'
			out[#out + 1] = string.format('[FEN "%s"]', game.startFEN)
		end
		out[#out + 1] = ""
	elseif game.startFEN then
		out[#out + 1] = '[SetUp "1"]'
		out[#out + 1] = string.format('[FEN "%s"]', game.startFEN)
		out[#out + 1] = ""
	end

	local body = tableCreate(#game.moves * 2 + 2)
	local plyOffset = (pos.side == -1) and 1 or 0
	local moveNum = pos.fullmove or 1
	if plyOffset == 1 and #game.moves > 0 then
		body[#body + 1] = tostring(moveNum) .. "..."
	end
	for i = 1, #game.moves do
		local m = game.moves[i]
		if pos.side == 1 then
			body[#body + 1] = tostring(moveNum) .. "."
		end
		body[#body + 1] = M.toSAN(pos, m)
		B.make(pos, m)
		if pos.side == 1 then
			moveNum = moveNum + 1
		end
	end
	if game.result then
		body[#body + 1] = game.result
	end
	out[#out + 1] = table.concat(body, " ")
	return table.concat(out, "\n")
end

-- Import a PGN string; returns { pos, moves, headers, result, startFEN } or (nil, err).
function M.importPGN(pgn)
	if type(pgn) ~= "string" then return nil, "PGN must be a string" end
	local headers = {}
	for key, val in pgn:gmatch('%[(%w+)%s+"([^"]*)"%]') do
		headers[key] = val
	end
	local body = pgn:gsub('%[%w+%s+"[^"]*"%]', " ")
	body = body:gsub(";[^\n]*", " ")
	body = body:gsub("%b{}", " ")
	-- Strip nested parentheses variations iteratively.
	local prevLen
	repeat
		prevLen = #body
		body = body:gsub("%b()", " ")
	until #body == prevLen

	local tokens = tableCreate(64)
	for tok in body:gmatch("%S+") do
		-- Drop move numbers ("1.", "12...", "12.") and NAG annotations ("$1").
		if not tok:match("^%d+%.+$") and not tok:match("^%$%d+$") then
			local cleaned = tok:gsub("^%d+%.+", "")
			if cleaned ~= "" then
				tokens[#tokens + 1] = cleaned
			end
		end
	end

	local result
	local last = tokens[#tokens]
	if last == "1-0" or last == "0-1" or last == "1/2-1/2" or last == "*" then
		result = last
		tokens[#tokens] = nil
	end

	local pos, err
	if headers.FEN then
		pos, err = B.fromFEN(headers.FEN)
		if not pos then return nil, err end
	else
		pos = B.initialPosition()
	end

	local moves = tableCreate(#tokens)
	for i = 1, #tokens do
		local m = M.matchSAN(pos, tokens[i])
		if not m then
			return nil, "could not parse move #" .. tostring(i) .. ": " .. tokens[i]
		end
		moves[#moves + 1] = m
		B.make(pos, m)
	end
	return {
		pos = pos,
		moves = moves,
		headers = headers,
		result = result or headers.Result,
		startFEN = headers.FEN,
	}
end

return M
