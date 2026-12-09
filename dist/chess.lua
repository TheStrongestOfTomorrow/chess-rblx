--!optimize 2
-- Chess.rblx 1.0.0 -- Pure-Luau Chess Engine & Interactive ScreenGui Workbench
-- Build: 1.0.0-bb4475b063f4
-- Generated deterministically by tools/bundle.lua. Do not edit manually.
-- 21 modules, 302683 bytes of source.
--
--   mods.registry                  1997 bytes  bf008b4f5f670200
--   mods.themes                    3712 bytes  26b65f7844b4e200
--   mods.weights                   2055 bytes  5ff2ea781232b800
--   src.core.bit32                 1554 bytes  5fa1c8c07f256400
--   src.core.board                10480 bytes  596dc390c00f1600
--   src.core.book                  5815 bytes  9683ffd0b13cb400
--   src.core.engine               17413 bytes  3cb3b7e8f13de000
--   src.core.evaluate             18176 bytes  ad9652081651d800
--   src.core.fen                   7345 bytes  528ddbe0169e0c00
--   src.core.moves                 5604 bytes  15541a77ced84b80
--   src.core.openings             24369 bytes  1e16ce68144c2c00
--   src.core.puzzles               7188 bytes  ae9b1280f061e800
--   src.core.search               21022 bytes  1db4699038458800
--   src.core.zobrist               2378 bytes  d9da61efde9c6400
--   src.net.relay                  7649 bytes  3830c568561f1e00
--   src.storage.storage           12898 bytes  f700fa78b3211e00
--   src.ui.app                    93535 bytes  3c178e2f23de8f00
--   src.ui.assets                  6062 bytes  c824addf04ced800
--   src.ui.board                  32633 bytes  90aa0f902f648600
--   src.ui.palette                10870 bytes  a86d66a0d7151800
--   ui-lib.window                  9928 bytes  b85994a0f8b90800

local __CHESS_BUILD = "1.0.0-bb4475b063f4"
local __CHESS_MODULES = {}
local __CHESS_LOADED = {}
local __CHESS_LOADING = {}

local function __CHESS_REQUIRE(id)
	local key = id:gsub("/", "."):gsub("%.lua$", "")
	if __CHESS_LOADED[key] ~= nil then
		return __CHESS_LOADED[key]
	end
	local factory = __CHESS_MODULES[key]
	if not factory then
		error("[chess-rblx] module not found in bundle: " .. tostring(id))
	end
	if __CHESS_LOADING[key] then
		error("[chess-rblx] cyclic require detected: " .. tostring(key))
	end
	__CHESS_LOADING[key] = true
	local res = factory(__CHESS_REQUIRE)
	if res == nil then res = true end
	__CHESS_LOADING[key] = nil
	__CHESS_LOADED[key] = res
	return res
end

-- ==========================================================================
-- mods.registry
-- ==========================================================================
__CHESS_MODULES["mods.registry"] = function(require)
--!optimize 2
-- mods/registry.lua
-- Registry for board themes and custom PST/evaluation weight profiles.
-- Supports both built-in profiles and custom runtime mods passed via SDK hostContext.
local Themes = require("mods.themes")
local Weights = require("mods.weights")

local M = {}

local themeMap = {}
local themeOrder = {}
local weightMap = {}
local weightOrder = {}

function M.registerTheme(theme)
	if type(theme) ~= "table" or type(theme.id) ~= "string" then
		return false, "theme must be a table with string id"
	end
	if not themeMap[theme.id] then
		themeOrder[#themeOrder + 1] = theme.id
	end
	themeMap[theme.id] = theme
	return true
end

function M.registerWeights(profile)
	if type(profile) ~= "table" or type(profile.id) ~= "string" then
		return false, "weights profile must be a table with string id"
	end
	if type(profile.values) ~= "table" or type(profile.pst) ~= "table" then
		return false, "weights profile requires values and pst tables"
	end
	if not weightMap[profile.id] then
		weightOrder[#weightOrder + 1] = profile.id
	end
	weightMap[profile.id] = profile
	return true
end

function M.getTheme(id)
	return themeMap[id] or themeMap[themeOrder[1]]
end

function M.listThemes()
	local out = {}
	for i = 1, #themeOrder do
		out[i] = themeMap[themeOrder[i]]
	end
	return out
end

function M.getWeights(id)
	return weightMap[id] or weightMap[weightOrder[1]]
end

function M.listWeights()
	local out = {}
	for i = 1, #weightOrder do
		out[i] = weightMap[weightOrder[i]]
	end
	return out
end

function M.applyMods(customMods)
	if type(customMods) ~= "table" then return end
	if type(customMods.themes) == "table" then
		for _, t in ipairs(customMods.themes) do
			M.registerTheme(t)
		end
	end
	if type(customMods.weights) == "table" then
		for _, w in ipairs(customMods.weights) do
			M.registerWeights(w)
		end
	end
end

-- Seed built-ins on module load.
for i = 1, #Themes do M.registerTheme(Themes[i]) end
for i = 1, #Weights do M.registerWeights(Weights[i]) end

return M
end

-- ==========================================================================
-- mods.themes
-- ==========================================================================
__CHESS_MODULES["mods.themes"] = function(require)
--!optimize 2
-- mods/themes.lua
-- Built-in board and UI workbench themes. Users/mods can register more via mods.registry.
--
-- Optional piece customization fields supported on any theme:
--   whitePieceFill / whitePieceText / whitePieceStroke : { r, g, b }
--   blackPieceFill / blackPieceText / blackPieceStroke : { r, g, b }
--   pieceImages : optional map of piece overrides using rbxassetid:// URLs,
--                 keyed by signed piece id (1..6, -1..-6) or code ("wP".."bK").
local function rgb(r, g, b)
	return { r, g, b }
end

local BUILTIN = {
	{
		id = "slate_dark",
		name = "Slate Dark",
		lightSq = rgb(222, 227, 230),
		darkSq = rgb(118, 138, 158),
		selectSq = rgb(246, 232, 105),
		legalDot = rgb(52, 168, 83),
		captureRing = rgb(220, 68, 55),
		lastMove = rgb(186, 202, 108),
		checkSq = rgb(235, 77, 75),
		windowBg = rgb(22, 25, 32),
		panelBg = rgb(30, 34, 44),
		surfaceBg = rgb(38, 44, 56),
		border = rgb(58, 66, 84),
		accent = rgb(99, 145, 255),
		text = rgb(238, 242, 248),
		mutedText = rgb(154, 164, 184),
		whitePiece = rgb(252, 252, 252),
		blackPiece = rgb(28, 30, 36),
		whitePieceFill = rgb(248, 250, 252),
		whitePieceText = rgb(24, 28, 36),
		whitePieceStroke = rgb(52, 60, 74),
		blackPieceFill = rgb(30, 34, 44),
		blackPieceText = rgb(244, 247, 252),
		blackPieceStroke = rgb(214, 222, 235),
	},
	{
		id = "classic_wood",
		name = "Classic Wood",
		lightSq = rgb(240, 217, 181),
		darkSq = rgb(181, 136, 99),
		selectSq = rgb(246, 246, 105),
		legalDot = rgb(70, 140, 70),
		captureRing = rgb(200, 60, 50),
		lastMove = rgb(205, 210, 106),
		checkSq = rgb(220, 65, 65),
		windowBg = rgb(33, 25, 20),
		panelBg = rgb(44, 33, 26),
		surfaceBg = rgb(56, 42, 33),
		border = rgb(88, 66, 52),
		accent = rgb(214, 162, 92),
		text = rgb(246, 236, 224),
		mutedText = rgb(184, 160, 140),
		whitePiece = rgb(255, 250, 242),
		blackPiece = rgb(34, 24, 18),
		whitePieceFill = rgb(252, 245, 232),
		whitePieceText = rgb(44, 30, 20),
		whitePieceStroke = rgb(104, 76, 56),
		blackPieceFill = rgb(40, 28, 20),
		blackPieceText = rgb(248, 236, 218),
		blackPieceStroke = rgb(206, 174, 140),
	},
	{
		id = "emerald",
		name = "Emerald Tournament",
		lightSq = rgb(238, 238, 210),
		darkSq = rgb(118, 150, 86),
		selectSq = rgb(246, 246, 120),
		legalDot = rgb(38, 130, 68),
		captureRing = rgb(215, 65, 60),
		lastMove = rgb(186, 202, 68),
		checkSq = rgb(230, 70, 70),
		windowBg = rgb(20, 27, 23),
		panelBg = rgb(28, 37, 31),
		surfaceBg = rgb(36, 48, 40),
		border = rgb(58, 78, 65),
		accent = rgb(108, 198, 118),
		text = rgb(238, 246, 240),
		mutedText = rgb(154, 176, 160),
		whitePiece = rgb(254, 254, 250),
		blackPiece = rgb(26, 30, 26),
		whitePieceFill = rgb(252, 253, 246),
		whitePieceText = rgb(26, 36, 28),
		whitePieceStroke = rgb(62, 84, 68),
		blackPieceFill = rgb(28, 34, 30),
		blackPieceText = rgb(242, 248, 242),
		blackPieceStroke = rgb(202, 222, 204),
	},
	{
		id = "midnight",
		name = "Midnight Neon",
		lightSq = rgb(72, 82, 112),
		darkSq = rgb(38, 44, 66),
		selectSq = rgb(125, 95, 255),
		legalDot = rgb(72, 219, 251),
		captureRing = rgb(255, 107, 129),
		lastMove = rgb(86, 118, 178),
		checkSq = rgb(255, 71, 87),
		windowBg = rgb(14, 16, 24),
		panelBg = rgb(20, 23, 35),
		surfaceBg = rgb(28, 32, 48),
		border = rgb(52, 60, 90),
		accent = rgb(112, 161, 255),
		text = rgb(236, 240, 255),
		mutedText = rgb(140, 152, 188),
		whitePiece = rgb(240, 246, 255),
		blackPiece = rgb(16, 18, 26),
		whitePieceFill = rgb(234, 242, 255),
		whitePieceText = rgb(18, 24, 42),
		whitePieceStroke = rgb(112, 161, 255),
		blackPieceFill = rgb(18, 20, 32),
		blackPieceText = rgb(202, 218, 255),
		blackPieceStroke = rgb(125, 95, 255),
	},
}

return BUILTIN
end

-- ==========================================================================
-- mods.weights
-- ==========================================================================
__CHESS_MODULES["mods.weights"] = function(require)
--!optimize 2
-- mods/weights.lua
-- Built-in custom Piece-Square Table (PST) & material evaluation profiles.
local EV = require("src.core.evaluate")

local P_PAWN, P_KNIGHT, P_BISHOP, P_ROOK, P_QUEEN, P_KING = 1, 2, 3, 4, 5, 6

local function cloneTable(src)
	local out = {}
	for k, v in pairs(src) do
		if type(v) == "table" then
			out[k] = cloneTable(v)
		else
			out[k] = v
		end
	end
	return out
end

-- Aggressive Gambiteer: values knights/queens higher, centralizes pawns aggressively.
local aggressive = cloneTable(EV.DEFAULT)
aggressive.id = "aggressive"
aggressive.name = "Aggressive Gambiteer"
aggressive.values[P_PAWN] = 95
aggressive.values[P_KNIGHT] = 335
aggressive.values[P_BISHOP] = 335
aggressive.values[P_QUEEN] = 930
aggressive.doubledPawn = 12
aggressive.isolatedPawn = 8
aggressive.bishopPair = 30
aggressive.pst[P_PAWN] = {
	 0,  0,  0,  0,  0,  0,  0,  0,
	60, 60, 60, 65, 65, 60, 60, 60,
	15, 20, 30, 40, 40, 30, 20, 15,
	 5, 10, 20, 35, 35, 20, 10,  5,
	 0,  5, 10, 28, 28, 10,  5,  0,
	 0, -5, -5,  8,  8, -5, -5,  0,
	 5, 10,  5,-25,-25,  5, 10,  5,
	 0,  0,  0,  0,  0,  0,  0,  0,
}

-- Positional Fortress: prioritizes bishop pair, pawn structure, and safe king.
local positional = cloneTable(EV.DEFAULT)
positional.id = "positional"
positional.name = "Positional Fortress"
positional.values[P_BISHOP] = 345
positional.values[P_ROOK] = 515
positional.doubledPawn = 30
positional.isolatedPawn = 25
positional.bishopPair = 40

-- Endgame Grinder: activates king toward the center and prizes passed/advanced pawns.
local endgame = cloneTable(EV.DEFAULT)
endgame.id = "endgame"
endgame.name = "Endgame Grinder"
endgame.values[P_PAWN] = 115
endgame.values[P_ROOK] = 525
endgame.pst[P_KING] = {
	-40,-30,-20,-10,-10,-20,-30,-40,
	-20,  0, 10, 15, 15, 10,  0,-20,
	-10, 10, 25, 30, 30, 25, 10,-10,
	-10, 15, 30, 40, 40, 30, 15,-10,
	-10, 15, 30, 40, 40, 30, 15,-10,
	-10, 10, 20, 25, 25, 20, 10,-10,
	-20,  0, 10, 15, 15, 10,  0,-20,
	-40,-30,-20,-10,-10,-20,-30,-40,
}

return {
	EV.DEFAULT,
	aggressive,
	positional,
	endgame,
}
end

-- ==========================================================================
-- src.core.bit32
-- ==========================================================================
__CHESS_MODULES["src.core.bit32"] = function(require)
--!optimize 2
-- src/core/bit32.lua
-- 32-bit unsigned bitwise helpers.
-- Uses native `bit32` when present (Roblox Luau), otherwise a pure-Lua fallback
-- so the engine also runs in LuaJIT / standalone Luau / Lua 5.1+ environments.
local native = bit32
if not native then
	-- Pure-Lua 32-bit unsigned implementation (only used off-Roblox).
	local MOD = 4294967296
	local function u(x) return x % MOD end
	local function band(a, b)
		a, b = u(a), u(b)
		local r, m = 0, 1
		for _ = 0, 31 do
			if (a % 2 == 1) and (b % 2 == 1) then r = r + m end
			a, b, m = (a - a % 2) / 2, (b - b % 2) / 2, m * 2
		end
		return r
	end
	local function bor(a, b)
		a, b = u(a), u(b)
		local r, m = 0, 1
		for _ = 0, 31 do
			if (a % 2 == 1) or (b % 2 == 1) then r = r + m end
			a, b, m = (a - a % 2) / 2, (b - b % 2) / 2, m * 2
		end
		return r
	end
	local function bxor(a, b)
		a, b = u(a), u(b)
		local r, m = 0, 1
		for _ = 0, 31 do
			if (a % 2 == 1) ~= (b % 2 == 1) then r = r + m end
			a, b, m = (a - a % 2) / 2, (b - b % 2) / 2, m * 2
		end
		return r
	end
	local function bnot(a) return u(-1 - u(a)) end
	local function lshift(a, n)
		if n >= 32 then return 0 end
		return u(u(a) * (2 ^ n))
	end
	local function rshift(a, n)
		a = u(a)
		if n >= 32 then return 0 end
		return math.floor(a / (2 ^ n))
	end
	native = { band = band, bor = bor, bxor = bxor, bnot = bnot, lshift = lshift, rshift = rshift }
end

local M = {}
M.band = native.band
M.bor = native.bor
M.bxor = native.bxor
M.bnot = native.bnot
M.lshift = native.lshift
M.rshift = native.rshift
return M
end

-- ==========================================================================
-- src.core.board
-- ==========================================================================
__CHESS_MODULES["src.core.board"] = function(require)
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
		ep = -1,
		halfmove = 0,
		fullmove = 1,
		key = Zob.compute(board, 1, 15, -1),
	}
end

function C.clone(pos)
	local board = tableCreate(64, 0)
	for i = 0, 63 do board[i] = pos.board[i] end
	return {
		board = board,
		side = pos.side,
		castling = pos.castling,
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
	local cast = 0
	if parts[3] and parts[3] ~= "-" then
		if parts[3]:find("K", 1, true) then cast = cast + 1 end
		if parts[3]:find("Q", 1, true) then cast = cast + 2 end
		if parts[3]:find("k", 1, true) then cast = cast + 4 end
		if parts[3]:find("q", 1, true) then cast = cast + 8 end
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
	local castParts = tableCreate(4)
	if bit.band(pos.castling, 1) ~= 0 then castParts[#castParts + 1] = "K" end
	if bit.band(pos.castling, 2) ~= 0 then castParts[#castParts + 1] = "Q" end
	if bit.band(pos.castling, 4) ~= 0 then castParts[#castParts + 1] = "k" end
	if bit.band(pos.castling, 8) ~= 0 then castParts[#castParts + 1] = "q" end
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
	if m.flag == "c" then
		local rfrom, rto
		if m.to == 6 then rfrom, rto = 7, 5
		elseif m.to == 2 then rfrom, rto = 0, 3
		elseif m.to == 62 then rfrom, rto = 63, 61
		else rfrom, rto = 56, 59 end
		local rook = b[rfrom]
		b[rfrom] = 0
		b[rto] = rook
		Zob.xorPiece(pos.key, rook, rfrom)
		Zob.xorPiece(pos.key, rook, rto)
	end
	local oc, nc = pos.castling, pos.castling
	if pt == P_KING then
		if pos.side == 1 then
			nc = bit.band(nc, bit.bnot(3))
		else
			nc = bit.band(nc, bit.bnot(12))
		end
	end
	local mFrom = ROOK_CASTLE_MASK[m.from]
	if mFrom then nc = bit.band(nc, bit.bnot(mFrom)) end
	local mTo = ROOK_CASTLE_MASK[m.to]
	if mTo then nc = bit.band(nc, bit.bnot(mTo)) end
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
	local moved = (m.promo ~= 0) and m.promo or m.piece
	Zob.xorPiece(pos.key, moved, m.to)
	b[m.to] = 0
	b[m.from] = m.piece
	Zob.xorPiece(pos.key, m.piece, m.from)
	if m.cap ~= 0 then
		Zob.xorPiece(pos.key, m.cap, m.capSq)
		b[m.capSq] = m.cap
	end
	if m.flag == "c" then
		local rfrom, rto
		if m.to == 6 then rfrom, rto = 7, 5
		elseif m.to == 2 then rfrom, rto = 0, 3
		elseif m.to == 62 then rfrom, rto = 63, 61
		else rfrom, rto = 56, 59 end
		local rook = b[rto]
		b[rto] = 0
		b[rfrom] = rook
		Zob.xorPiece(pos.key, rook, rto)
		Zob.xorPiece(pos.key, rook, rfrom)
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
end

-- ==========================================================================
-- src.core.book
-- ==========================================================================
__CHESS_MODULES["src.core.book"] = function(require)
--!optimize 2
-- src/core/book.lua
-- Built-in opening book with two layers keyed by 3-field FEN prefix:
--   1. Sound Mainline & Anti-Trap theory (default for Balanced / Strong / Expert)
--   2. Sharp Gambit lines (Alien, Martian, Evans, King's, Smith-Morra, Nakhmanson,
--      Stafford, Halloween, Englund, etc.) enabled via opts.gambitBook or Aggressive style.
local B = require("src.core.board")
local FEN = require("src.core.fen")

local M = {}

local MAINLINE_SEQUENCES = {
	-- Start & classical 1. e4 / 1. d4 / 1. c4 / 1. Nf3 mainlines
	"e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7",
	"e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5c6 d7c6",
	"e2e4 e7e5 g1f3 b8c6 f1b5 g8f6 e1g1",
	"e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3 g8f6 d2d3",
	"e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 d2d3",
	"e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4 g8f6",
	"e2e4 e7e5 g1f3 g8f6 f3e5 d7d6 e5f3", -- anti-Petrov / sound line
	"e2e4 e7e5 g1f3 g8f6 d2d4 e5d4 e4e5",
	-- Sicilian mainlines & anti-Morra
	"e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6",
	"e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 g7g6",
	"e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 e7e6",
	"e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 b8c6",
	"e2e4 c7c5 c2c3 d7d5",
	-- French & Caro-Kann sound + Stockfish refutation vs Alien Gambit!
	"e2e4 e7e6 d2d4 d7d5 b1c3 g8f6",
	"e2e4 e7e6 d2d4 d7d5 b1d2 c7c5",
	"e2e4 e7e6 d2d4 d7d5 e4e5 c7c5 c2c3",
	"e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5 e4g3 f5g6",
	"e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4g5 h7h6 g5f7 e8f7 g1f3 c6c5", -- Stockfish refutation of Alien Gambit!
	"e2e4 c7c6 d2d4 d7d5 e4e5 c8f5",
	"e2e4 d7d5 e4d5 d8d5 b1c3 d5a5",
	-- 1. d4 mainlines + refutation vs Englund Gambit
	"d2d4 d7d5 c2c4 e7e6 b1c3 g8f6",
	"d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 e7e6",
	"d2d4 d7d5 c2c4 d5c4 g1f3 g8f6",
	"d2d4 d7d5 g1f3 g8f6 c1f4",
	"d2d4 g8f6 c2c4 e7e6 b1c3 f8b4",
	"d2d4 g8f6 c2c4 g7g6 b1c3 f8g7",
	"d2d4 g8f6 c2c4 g7g6 b1c3 d7d5",
	"d2d4 e7e5 d4e5 b8c6 g1f3 d8e7 c1f4 e7b4 f4d2 b4b2 b1c3", -- Stockfish anti-Englund!
	-- 1. c4 & 1. Nf3
	"c2c4 e7e5 b1c3 g8f6 g2g3",
	"c2c4 c7c5 b1c3 b8c6",
	"g1f3 d7d5 d2d4 g8f6",
}

local GAMBIT_SEQUENCES = {
	-- Caro-Kann Alien & Martian Gambits
	"e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4g5 h7h6 g5f7",
	"e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5 e4g5 f5g6 g1f3 h7h6 g5e6",
	-- Evans, Nakhmanson, Fried Liver, Rousseau, Traxler
	"e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4 c5b4 c2c3",
	"e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 d2d4 e5d4 e1g1 f6e4 b1c3",
	"e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 d7d5 e4d5 f6d5 g5f7",
	"e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 f8c5",
	"e2e4 e7e5 g1f3 b8c6 f1c4 f7f5",
	-- King's Gambit, Danish, Halloween, Stafford, Vienna Gambit
	"e2e4 e7e5 f2f4 e5f4 g1f3",
	"e2e4 e7e5 d2d4 e5d4 c2c3 d4c3 f1c4",
	"e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f3e5",
	"e2e4 e7e5 g1f3 g8f6 f3e5 b8c6",
	"e2e4 e7e5 b1c3 g8f6 f2f4 d7d5",
	-- Sicilian Smith-Morra & Wing Gambit
	"e2e4 c7c5 d2d4 c5d4 c2c3 d4c3 b1c3",
	"e2e4 c7c5 b2b4",
	-- Queen's Pawn Gambits: Blackmar-Diemer, Englund, Albin, Budapest, Benko, Marshall
	"d2d4 d7d5 e2e4 d5e4 b1c3 g8f6 f2f3",
	"d2d4 e7e5 d4e5 b8c6 g1f3 d8e7",
	"d2d4 d7d5 c2c4 e7e5",
	"d2d4 g8f6 c2c4 e7e5",
	"d2d4 g8f6 c2c4 c7c5 d4d5 b7b5",
	"d2d4 d7d5 c2c4 c7c6 b1c3 e7e6 e2e4",
}

local function fenKey(pos)
	local full = B.toFEN(pos)
	local b, s, c = full:match("^(%S+)%s+(%S+)%s+(%S+)")
	if not b then return full end
	return b .. " " .. s .. " " .. c
end
M.fenKey = fenKey

local MAIN_BOOK = nil
local GAMBIT_BOOK = nil

local function compileBook(sequences)
	local map = {}
	local bad = {}
	for i = 1, #sequences do
		local p = B.initialPosition()
		for uci in sequences[i]:gmatch("%S+") do
			local m = FEN.matchUCI(p, uci)
			if not m then
				bad[#bad + 1] = string.format("seq #%d illegal %s", i, uci)
				break
			end
			local k = fenKey(p)
			local list = map[k]
			if not list then
				list = {}
				map[k] = list
			end
			local dup = false
			for j = 1, #list do
				if list[j] == uci then dup = true break end
			end
			if not dup then
				list[#list + 1] = uci
			end
			B.applyMove(p, m)
		end
	end
	return map, bad
end

local BOOK_ERRORS = {}
local RNG_SEEDED = false

local function seedRngOnce()
	if RNG_SEEDED then return end
	RNG_SEEDED = true
	if math and type(math.randomseed) == "function" then
		pcall(function()
			local t = (os and type(os.time) == "function") and os.time() or 0
			local c = (os and type(os.clock) == "function") and math.floor(os.clock() * 1000000) or 0
			math.randomseed(t + c)
		end)
	end
end

local function ensureBooks()
	if not MAIN_BOOK then
		local b1, e1 = compileBook(MAINLINE_SEQUENCES)
		local b2, e2 = compileBook(GAMBIT_SEQUENCES)
		MAIN_BOOK = b1
		GAMBIT_BOOK = b2
		BOOK_ERRORS = {}
		for _, e in ipairs(e1) do BOOK_ERRORS[#BOOK_ERRORS + 1] = e end
		for _, e in ipairs(e2) do BOOK_ERRORS[#BOOK_ERRORS + 1] = e end
	end
	return MAIN_BOOK, GAMBIT_BOOK
end

function M.pick(pos, opts)
	opts = opts or {}
	local mainBook, gambitBook = ensureBooks()
	local k = fenKey(pos)
	local list = nil
	if opts.gambitBook then
		list = gambitBook[k] or mainBook[k]
	else
		list = mainBook[k]
	end
	if not list or #list == 0 then return nil end

	local legalCandidates = {}
	for i = 1, #list do
		local m = FEN.matchUCI(pos, list[i])
		if m then
			legalCandidates[#legalCandidates + 1] = m
		end
	end
	if #legalCandidates == 0 then return nil end

	if opts.deterministic then
		return legalCandidates[1]
	end
	seedRngOnce()
	return legalCandidates[math.random(1, #legalCandidates)]
end

function M.validateAll()
	local mainBook, gambitBook = ensureBooks()
	local countMain, countGambit = 0, 0
	for _ in pairs(mainBook) do countMain = countMain + 1 end
	for _ in pairs(gambitBook) do countGambit = countGambit + 1 end
	return #BOOK_ERRORS == 0, BOOK_ERRORS, countMain, countGambit
end

M.MAINLINE_SEQUENCES = MAINLINE_SEQUENCES
M.GAMBIT_SEQUENCES = GAMBIT_SEQUENCES
return M
end

-- ==========================================================================
-- src.core.engine
-- ==========================================================================
__CHESS_MODULES["src.core.engine"] = function(require)
--!optimize 2
-- src/core/engine.lua
-- Public engine facade: ties together board, moves, search, FEN/PGN, evaluation,
-- opening book, ECO opening detection, draw rules, ELO presets, and Perft.
local B = require("src.core.board")
local Mv = require("src.core.moves")
local SR = require("src.core.search")
local FEN = require("src.core.fen")
local EV = require("src.core.evaluate")
local Zob = require("src.core.zobrist")
local Book = require("src.core.book")
local Openings = require("src.core.openings")
local Puzzles = require("src.core.puzzles")

local M = {}

M.WHITE = B.WHITE
M.BLACK = B.BLACK
M.P_PAWN = B.P_PAWN
M.P_KNIGHT = B.P_KNIGHT
M.P_BISHOP = B.P_BISHOP
M.P_ROOK = B.P_ROOK
M.P_QUEEN = B.P_QUEEN
M.P_KING = B.P_KING
M.sq = B.sq
M.fileOf = B.fileOf
M.rankOf = B.rankOf
M.typeOf = B.typeOf
M.colorOf = B.colorOf

M.initialPosition = B.initialPosition
M.clone = B.clone
M.fromFEN = B.fromFEN
M.toFEN = B.toFEN
M.make = B.make
M.unmake = B.unmake
M.applyMove = B.applyMove
M.legalMoves = Mv.legal
M.pseudoMoves = Mv.pseudo
M.isSquareAttacked = B.isSquareAttacked
M.findKing = B.findKing

M.squareName = FEN.squareName
M.parseSquare = FEN.parseSquare
M.toUCI = FEN.toUCI
M.matchUCI = FEN.matchUCI
M.toSAN = FEN.toSAN
M.matchSAN = FEN.matchSAN
M.exportPGN = FEN.exportPGN
M.importPGN = FEN.importPGN
M.evaluate = EV.evaluate
M.DEFAULT_WEIGHTS = EV.DEFAULT
M.extractFeatures = EV.extractFeatures
M.packWeights = EV.packWeights
M.unpackWeights = EV.unpackWeights
M.dotFeatures = EV.dotFeatures
M.bookMove = Book.pick
M.validateBook = Book.validateAll
M.detectOpening = Openings.detect
M.lookupOpening = Openings.lookupPosition
M.validateOpenings = Openings.validateAll
M.openingCount = Openings.count
M.listOpenings = Openings.list
M.Puzzles = Puzzles
M.see = SR.seeCapture
M.moveKey = SR.moveKey

M.CLASSIFICATIONS = {
	brilliant  = { id = "brilliant",  label = "Brilliant",  symbol = "!!", color = { 27, 172, 166 },  order = 1 },
	great      = { id = "great",      label = "Great",      symbol = "!",  color = { 92, 139, 176 },  order = 2 },
	best       = { id = "best",       label = "Best",       symbol = "★",  color = { 129, 182, 76 },  order = 3 },
	excellent  = { id = "excellent",  label = "Excellent",  symbol = "✓",  color = { 150, 188, 75 },  order = 4 },
	good       = { id = "good",       label = "Good",       symbol = "",   color = { 127, 166, 80 },  order = 5 },
	book       = { id = "book",       label = "Book",       symbol = "BK", color = { 168, 136, 101 }, order = 6 },
	inaccuracy = { id = "inaccuracy", label = "Inaccuracy", symbol = "?!", color = { 247, 192, 69 },  order = 7 },
	mistake    = { id = "mistake",    label = "Mistake",    symbol = "?",  color = { 229, 143, 42 },  order = 8 },
	blunder    = { id = "blunder",    label = "Blunder",    symbol = "??", color = { 202, 52, 49 },   order = 9 },
}

M.PRESETS = {
	{ id = "beginner",     label = "Beginner (~850)",      depth = 2, time = 0.35, noise = 125, maxDrop = 260, multiPv = 5, bookMaxMoves = 2 },
	{ id = "casual",       label = "Casual (~1200)",       depth = 3, time = 0.65, noise = 82,  maxDrop = 175, multiPv = 4, bookMaxMoves = 5 },
	{ id = "intermediate", label = "Intermediate (~1550)", depth = 4, time = 1.00, noise = 0,   maxDrop = 0,   multiPv = 1 },
	{ id = "strong",       label = "Strong (~1750)",       depth = 6, time = 2.20, noise = 0,   maxDrop = 0,   multiPv = 1 },
	{ id = "expert",       label = "Expert (~1900+)",      depth = 8, time = 3.50, noise = 0,   maxDrop = 0,   multiPv = 1 },
}
M.DEFAULT_PRESET = "intermediate"

function M.preset(id)
	for i = 1, #M.PRESETS do
		if M.PRESETS[i].id == id then
			return M.PRESETS[i]
		end
	end
	return M.PRESETS[3]
end

function M.positionKey(pos)
	return Zob.id(pos.key)
end

-- Detects FIDE dead material draws: K vs K, K+N vs K, K+B vs K,
-- and K+B vs K+B with bishops on the same square color.
function M.insufficientMaterial(board)
	local wMinors, bMinors = 0, 0
	local wBishopColor, bBishopColor = nil, nil
	for s = 0, 63 do
		local p = board[s]
		if p ~= 0 then
			local t = B.typeOf(p)
			if t == B.P_PAWN or t == B.P_ROOK or t == B.P_QUEEN then
				return false
			elseif t == B.P_KNIGHT then
				if p > 0 then wMinors = wMinors + 1 else bMinors = bMinors + 1 end
				if (wMinors + bMinors) > 1 then return false end
			elseif t == B.P_BISHOP then
				local sqCol = ((s % 8) + ((s - (s % 8)) / 8)) % 2
				if p > 0 then
					wMinors = wMinors + 1
					if wBishopColor == nil then wBishopColor = sqCol end
				else
					bMinors = bMinors + 1
					if bBishopColor == nil then bBishopColor = sqCol end
				end
			end
		end
	end
	local total = wMinors + bMinors
	if total <= 1 then return true end
	if wMinors == 1 and bMinors == 1 and wBishopColor ~= nil and wBishopColor == bBishopColor then
		return true
	end
	return false
end

function M.gameStatus(pos, repCounts)
	local moves = Mv.legal(pos)
	local kingSq = B.findKing(pos.board, pos.side)
	local inCheck = B.isSquareAttacked(pos.board, kingSq, -pos.side)
	if #moves == 0 then
		if inCheck then
			return "checkmate", (pos.side == 1) and "0-1" or "1-0"
		end
		return "stalemate", "1/2-1/2"
	end
	if pos.halfmove >= 100 then
		return "fifty-move", "1/2-1/2"
	end
	if repCounts and (repCounts[Zob.id(pos.key)] or 0) >= 3 then
		return "threefold", "1/2-1/2"
	end
	if M.insufficientMaterial(pos.board) then
		return "insufficient", "1/2-1/2"
	end
	return inCheck and "check" or "ongoing", nil
end

function M.search(pos, opts)
	opts = opts or {}
	local p = M.preset(opts.preset or M.DEFAULT_PRESET)
	if opts.useBook == true then
		local maxBookMoves = opts.bookMaxMoves or p.bookMaxMoves
		if not maxBookMoves or (pos.fullmove or 1) <= maxBookMoves then
			local useGambits = opts.gambitBook
			if useGambits == nil and opts.weights and opts.weights.id == "aggressive" then
				useGambits = true
			end
			local bm = Book.pick(pos, { deterministic = opts.deterministicBook, gambitBook = useGambits })
			if bm then
				return bm, 0, 1, 1, { bm }
			end
		end
	end
	return SR.search(pos, {
		timeLimit = opts.timeLimit or p.time,
		maxDepth = opts.maxDepth or p.depth,
		maxNodes = opts.maxNodes,
		excludeMoveKey = opts.excludeMoveKey,
		yield = opts.yield,
		clock = opts.clock,
		weights = opts.weights,
		ttSize = opts.ttSize,
		yieldEvery = opts.yieldEvery or 2500,
		frameBudget = opts.frameBudget,
		repCounts = opts.repCounts,
		nullMove = opts.nullMove,
		lmr = opts.lmr,
		exact = opts.exact,
		noise = (opts.noise ~= nil) and opts.noise or p.noise,
		maxDrop = opts.maxDrop or p.maxDrop,
		multiPv = opts.multiPv or p.multiPv,
		rng = opts.rng,
	})
end

function M.bestMove(pos, opts)
	return M.search(pos, opts)
end

function M.analyze(pos, opts)
	opts = opts or {}
	local reqMultiPv = math.max(1, opts.multiPV or opts.multiPv or 1)
	local best, score, nodes, depth, pv, cands = M.search(pos, {
		timeLimit = opts.timeLimit or 1.2,
		maxDepth = opts.maxDepth or 6,
		maxNodes = opts.maxNodes,
		excludeMoveKey = opts.excludeMoveKey,
		weights = opts.weights,
		repCounts = opts.repCounts,
		yield = opts.yield,
		clock = opts.clock,
		yieldEvery = opts.yieldEvery,
		frameBudget = opts.frameBudget,
		useBook = false,
		exact = true,
		noise = 0,
		multiPv = reqMultiPv,
	})
	local whiteScore = (pos.side == B.WHITE) and (score or 0) or -(score or 0)
	local pvSan = {}
	if pv and #pv > 0 then
		local cloneP = B.clone(pos)
		for i = 1, #pv do
			pvSan[i] = FEN.toSAN(cloneP, pv[i])
			B.applyMove(cloneP, pv[i])
		end
	end
	local lines = {}
	if cands and #cands > 0 then
		for i = 1, #cands do
			local c = cands[i]
			lines[i] = {
				move = c.move,
				uci = FEN.toUCI(c.move),
				san = FEN.toSAN(pos, c.move),
				score = c.score,
				whiteScore = (pos.side == B.WHITE) and c.score or -c.score,
			}
		end
	elseif best then
		lines[1] = {
			move = best,
			uci = FEN.toUCI(best),
			san = pvSan[1] or FEN.toSAN(pos, best),
			score = score or 0,
			whiteScore = whiteScore,
		}
	end
	return {
		bestMove = best,
		bestUCI = best and FEN.toUCI(best) or nil,
		bestSAN = (best and pvSan[1]) or (best and FEN.toSAN(pos, best)) or nil,
		score = score or 0,
		whiteScore = whiteScore,
		nodes = nodes or 0,
		depth = depth or 0,
		pv = pv or {},
		pvSAN = pvSan,
		lines = lines,
	}
end

function M.perft(pos, depth)
	if depth == 0 then return 1 end
	local moves = Mv.legal(pos)
	if depth == 1 then return #moves end
	local nodes = 0
	for i = 1, #moves do
		local m = moves[i]
		local prev = B.applyMove(pos, m)
		nodes = nodes + M.perft(pos, depth - 1)
		B.unmake(pos, m, prev)
	end
	return nodes
end

function M.divide(pos, depth)
	local moves = Mv.legal(pos)
	local total = 0
	local lines = {}
	for i = 1, #moves do
		local m = moves[i]
		local prev = B.applyMove(pos, m)
		local n = M.perft(pos, depth - 1)
		B.unmake(pos, m, prev)
		total = total + n
		lines[#lines + 1] = FEN.toUCI(m) .. ": " .. tostring(n)
	end
	table.sort(lines)
	return total, lines
end

local PIECE_MAT = {
	[B.P_PAWN] = 100,
	[B.P_KNIGHT] = 320,
	[B.P_BISHOP] = 330,
	[B.P_ROOK] = 500,
	[B.P_QUEEN] = 900,
	[B.P_KING] = 0,
}

local function staticMaterialBalance(pos, side)
	local diff = 0
	for s = 0, 63 do
		local p = pos.board[s]
		if p ~= 0 then
			local v = PIECE_MAT[B.typeOf(p)] or 0
			if B.colorOf(p) == side then
				diff = diff + v
			else
				diff = diff - v
			end
		end
	end
	return diff
end

local function normalizeScoreForWin(cp)
	if not cp then return 0 end
	if cp >= 900000 then return 2000 end
	if cp <= -900000 then return -2000 end
	if cp > 2000 then return 2000 end
	if cp < -2000 then return -2000 end
	return cp
end

function M.winProbability(cp)
	local norm = normalizeScoreForWin(cp)
	return 100.0 / (1.0 + math.exp(-0.00368208 * norm))
end

local function moveAccuracyPct(winLoss)
	local acc = 103.1668 * math.exp(-0.04354 * math.max(0, winLoss)) - 3.1669
	return math.max(0, math.min(100, acc))
end

local function maxOppSeeOnMoveDest(posBefore, posAfter, move, values)
	local matVals = values or PIECE_MAT
	local oppMoves = Mv.legal(posAfter)
	local bestDestSee = 0
	local bestOtherSee = 0
	for i = 1, #oppMoves do
		local om = oppMoves[i]
		if om.cap ~= 0 or om.flag == "e" then
			local sc = SR.seeCapture(posAfter.board, om, matVals)
			if om.to == move.to and sc > bestDestSee then
				bestDestSee = sc
			elseif om.to ~= move.to and sc >= 250 and not B.isSquareAttacked(posBefore.board, om.to, -posBefore.side) and sc > bestOtherSee then
				bestOtherSee = sc
			end
		end
	end
	return math.max(bestDestSee, bestOtherSee), bestDestSee
end

local function emptyClassCounts()
	local counts = {}
	for k in pairs(M.CLASSIFICATIONS) do
		counts[k] = 0
	end
	return counts
end

function M.reviewGame(moves, opts)
	opts = opts or {}
	local n = moves and #moves or 0
	local depth = opts.maxDepth or 4
	local timePerPos = opts.timeLimit or 0.22
	local weights = opts.weights
	local yieldFn = opts.yield
	local isCancelled = opts.isCancelled
	local onProgress = opts.onProgress

	local startPos = opts.startFEN and assert(B.fromFEN(opts.startFEN)) or B.initialPosition()
	local positions = { [0] = startPos }
	local evalsWhite = {}
	local bestMoves = {}
	local bestSANs = {}
	local moveSANs = {}

	for i = 1, n do
		local p = B.clone(positions[i - 1])
		moveSANs[i] = FEN.toSAN(p, moves[i])
		B.applyMove(p, moves[i])
		positions[i] = p
	end

	-- Single pass N + 1 analyses: each state i provides both "after move i" and "before move i+1".
	local runRep = { [Zob.id(startPos.key)] = 1 }
	for i = 0, n do
		if isCancelled and isCancelled() then return nil, "cancelled" end
		local cur = positions[i]
		if i > 0 then
			local k = Zob.id(cur.key)
			runRep[k] = (runRep[k] or 0) + 1
		end
		local st, resStr = M.gameStatus(cur, runRep)
		if resStr then
			if st == "checkmate" then
				evalsWhite[i] = (cur.side == B.WHITE) and -SR.MATE or SR.MATE
			else
				evalsWhite[i] = 0
			end
		else
			local ana = M.analyze(cur, {
				maxDepth = depth,
				timeLimit = timePerPos,
				weights = weights,
				repCounts = runRep,
				yield = yieldFn,
			})
			evalsWhite[i] = ana.whiteScore or 0
			bestMoves[i] = ana.bestMove
			bestSANs[i] = ana.bestSAN
		end
		if onProgress then
			pcall(onProgress, i, n)
		end
		if yieldFn then yieldFn() end
	end

	local reviewed = {}
	local whiteAccSum, whiteAccCnt, whiteCpSum = 0, 0, 0
	local blackAccSum, blackAccCnt, blackCpSum = 0, 0, 0
	local whiteCounts = emptyClassCounts()
	local blackCounts = emptyClassCounts()

	for i = 1, n do
		if isCancelled and isCancelled() then return nil, "cancelled" end
		local posBefore = positions[i - 1]
		local posAfter = positions[i]
		local m = moves[i]
		local mover = posBefore.side
		local bestM = bestMoves[i - 1]

		local beforeMover = (mover == B.WHITE) and evalsWhite[i - 1] or -evalsWhite[i - 1]
		local afterMover = (mover == B.WHITE) and evalsWhite[i] or -evalsWhite[i]
		local isBestMove = bestM and (bestM.from == m.from and bestM.to == m.to and bestM.promo == m.promo)

		local winBefore = M.winProbability(beforeMover)
		local winAfter = M.winProbability(afterMover)
		local rawCpLoss = isBestMove and 0 or math.max(0, beforeMover - afterMover)
		local winLoss = isBestMove and 0 or math.max(0, winBefore - winAfter)
		local cpLoss = math.min(1200, rawCpLoss)

		local legalBefore = Mv.legal(posBefore)
		local onlyOneLegal = (#legalBefore == 1)

		-- Check opening book membership up to move 10 (20 plies)
		local inBook = (not onlyOneLegal) and (i <= 20) and (Openings.lookupPosition(posAfter) ~= nil) and (winLoss <= 2.2)

		-- Check sound sacrifice ("Brilliant !!")
		local matVals = (weights and weights.values) or (M.DEFAULT_WEIGHTS and M.DEFAULT_WEIGHTS.values) or PIECE_MAT
		local matBefore = staticMaterialBalance(posBefore, mover)
		local oppSeeGain, oppDestSee = maxOppSeeOnMoveDest(posBefore, posAfter, m, matVals)
		local isSoundOutcome = ((afterMover >= -80) and (winLoss <= 2.2)) or ((afterMover >= 150) and (winLoss <= 4.5))
		local isNormalSac = (matBefore <= 550) and (oppSeeGain >= 150) and isSoundOutcome and (beforeMover < 850)
		local isMateSac = (afterMover >= 900000) and (oppDestSee >= 250) and isSoundOutcome
		local isBrilliant = (not onlyOneLegal) and (not inBook) and (isNormalSac or isMateSac)

		-- Check single saving / winning only-move ("Great !")
		local isGreat = false
		if (not onlyOneLegal) and (not inBook) and (not isBrilliant) and isBestMove then
			if #legalBefore > 1 and bestM then
				local _, secScore = M.search(posBefore, {
					maxDepth = math.max(2, depth - 1),
					timeLimit = math.min(0.14, timePerPos * 0.7),
					weights = weights,
					exact = true,
					useBook = false,
					excludeMoveKey = SR.moveKey(bestM),
					yield = yieldFn,
				})
				if secScore ~= nil then
					local cmpScore = math.min(afterMover, beforeMover)
					local cmpWin = M.winProbability(cmpScore)
					local secWin = M.winProbability(secScore)
					local winGap = cmpWin - secWin
					local cpGap = normalizeScoreForWin(cmpScore) - normalizeScoreForWin(secScore)
					if (winGap >= 9.0 or cpGap >= 120) and afterMover >= -120 and beforeMover < 850 then
						isGreat = true
					end
				end
			end
		end

		-- Classify outcome
		local classId
		if isBrilliant then
			classId = "brilliant"
		elseif onlyOneLegal then
			classId = "best"
		elseif inBook then
			classId = "book"
		elseif isGreat then
			classId = "great"
		elseif beforeMover > -900000 and afterMover <= -900000 then
			classId = "blunder"
		elseif beforeMover >= 900000 and afterMover < 250 then
			classId = "blunder"
		elseif isBestMove or winLoss <= 0.8 then
			classId = "best"
		elseif winLoss <= 2.5 then
			classId = "excellent"
		elseif winLoss <= 5.5 then
			classId = "good"
		elseif winLoss <= 11.0 then
			classId = "inaccuracy"
		elseif winLoss <= 22.0 then
			classId = "mistake"
		else
			classId = "blunder"
		end

		local cls = M.CLASSIFICATIONS[classId]
		local acc = (classId == "book") and 100 or moveAccuracyPct(winLoss)
		reviewed[i] = {
			ply = i,
			side = mover,
			san = moveSANs[i],
			uci = FEN.toUCI(m),
			from = m.from,
			to = m.to,
			bestMove = bestM,
			bestUCI = bestM and FEN.toUCI(bestM) or nil,
			bestSAN = bestSANs[i - 1],
			beforeWhiteCp = evalsWhite[i - 1],
			afterWhiteCp = evalsWhite[i],
			cpLoss = cpLoss,
			winLoss = winLoss,
			accuracy = acc,
			classId = classId,
			label = cls.label,
			symbol = cls.symbol,
			color = cls.color,
		}

		if mover == B.WHITE then
			whiteCounts[classId] = whiteCounts[classId] + 1
			whiteAccSum = whiteAccSum + acc
			whiteAccCnt = whiteAccCnt + 1
			whiteCpSum = whiteCpSum + cpLoss
		else
			blackCounts[classId] = blackCounts[classId] + 1
			blackAccSum = blackAccSum + acc
			blackAccCnt = blackAccCnt + 1
			blackCpSum = blackCpSum + cpLoss
		end
	end

	local wAcpl = (whiteAccCnt > 0) and math.floor(whiteCpSum / whiteAccCnt + 0.5) or 0
	local bAcpl = (blackAccCnt > 0) and math.floor(blackCpSum / blackAccCnt + 0.5) or 0
	local function acplToElo(acpl)
		return math.max(400, math.min(2800, math.floor(2700 * math.exp(-0.014 * acpl) + 0.5)))
	end

	return {
		moves = reviewed,
		white = {
			accuracy = (whiteAccCnt > 0) and (math.floor((whiteAccSum / whiteAccCnt) * 10 + 0.5) / 10) or 100,
			avgCpLoss = wAcpl,
			perfElo = acplToElo(wAcpl),
			counts = whiteCounts,
		},
		black = {
			accuracy = (blackAccCnt > 0) and (math.floor((blackAccSum / blackAccCnt) * 10 + 0.5) / 10) or 100,
			avgCpLoss = bAcpl,
			perfElo = acplToElo(bAcpl),
			counts = blackCounts,
		},
	}
end

return M
end

-- ==========================================================================
-- src.core.evaluate
-- ==========================================================================
__CHESS_MODULES["src.core.evaluate"] = function(require)
--!optimize 2
-- src/core/evaluate.lua
-- Tapered Material + Piece-Square Table (MG/EG King interpolation) +
-- Mobility + Rook Open/7th + King Safety Pawn Shield + Knight Outposts +
-- Passed/Connected/Doubled/Isolated Pawns evaluation. Positive = WHITE (centipawns).
-- Every term is exposed on DEFAULT weights and mirrored in extractFeatures(pos)
-- so Stockfish Texel distillation trains exact coefficients 1:1.
local bit = require("src.core.bit32")
local B = require("src.core.board")

local tableCreate = table.create or function(n, v)
	local t = {}
	if v ~= nil then
		for i = 1, n do t[i] = v end
	end
	return t
end

local P_PAWN, P_KNIGHT, P_BISHOP, P_ROOK, P_QUEEN, P_KING = 1, 2, 3, 4, 5, 6

local VALUE = {
	[P_PAWN] = 100,
	[P_KNIGHT] = 320,
	[P_BISHOP] = 335,
	[P_ROOK] = 500,
	[P_QUEEN] = 900,
	[P_KING] = 0,
}

local PST_PAWN = {
	  0,  0,  0,  0,  0,  0,  0,  0,
	 50, 50, 50, 50, 50, 50, 50, 50,
	 10, 10, 20, 30, 30, 20, 10, 10,
	  5,  5, 10, 25, 25, 10,  5,  5,
	  0,  0,  5, 22, 22,  5,  0,  0,
	  5, -5,-10,  0,  0,-10, -5,  5,
	  5, 10, 10,-20,-20, 10, 10,  5,
	  0,  0,  0,  0,  0,  0,  0,  0,
}
local PST_KNIGHT = {
	-50,-40,-30,-30,-30,-30,-40,-50,
	-40,-20,  0,  5,  5,  0,-20,-40,
	-30,  5, 12, 18, 18, 12,  5,-30,
	-30,  5, 16, 22, 22, 16,  5,-30,
	-30,  0, 16, 22, 22, 16,  0,-30,
	-30,  5, 12, 15, 15, 12,  5,-30,
	-40,-20,  0,  5,  5,  0,-20,-40,
	-50,-40,-30,-30,-30,-30,-40,-50,
}
local PST_BISHOP = {
	-20,-10,-10,-10,-10,-10,-10,-20,
	-10,  0,  0,  0,  0,  0,  0,-10,
	-10,  0,  8, 12, 12,  8,  0,-10,
	-10,  5,  8, 12, 12,  8,  5,-10,
	-10,  0, 12, 12, 12, 12,  0,-10,
	-10, 10, 10, 10, 10, 10, 10,-10,
	-10,  8,  0,  0,  0,  0,  8,-10,
	-20,-10,-10,-10,-10,-10,-10,-20,
}
local PST_ROOK = {
	  0,  0,  0,  0,  0,  0,  0,  0,
	  5, 10, 10, 10, 10, 10, 10,  5,
	 -5,  0,  0,  0,  0,  0,  0, -5,
	 -5,  0,  0,  0,  0,  0,  0, -5,
	 -5,  0,  0,  0,  0,  0,  0, -5,
	 -5,  0,  0,  0,  0,  0,  0, -5,
	 -5,  0,  0,  0,  0,  0,  0, -5,
	  0,  0,  0,  5,  5,  0,  0,  0,
}
local PST_QUEEN = {
	-20,-10,-10, -5, -5,-10,-10,-20,
	-10,  0,  0,  0,  0,  0,  0,-10,
	-10,  0,  5,  5,  5,  5,  0,-10,
	 -5,  0,  5,  5,  5,  5,  0, -5,
	 -3,  0,  5,  5,  5,  5,  0, -3,
	-10,  2,  5,  5,  5,  5,  2,-10,
	-10,  0,  3,  0,  0,  3,  0,-10,
	-20,-10,-10, -5, -5,-10,-10,-20,
}
local PST_KING = {
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-20,-30,-30,-40,-40,-30,-30,-20,
	-10,-20,-20,-20,-20,-20,-20,-10,
	 15, 20,  0,-10,-10,  0, 20, 15,
	 20, 32, 10,-15,-15, 10, 32, 20,
}
local PST_KING_EG = {
	-50,-40,-30,-20,-20,-30,-40,-50,
	-30,-20,-10,  0,  0,-10,-20,-30,
	-30,-10, 20, 30, 30, 20,-10,-30,
	-30,-10, 30, 42, 42, 30,-10,-30,
	-30,-10, 30, 42, 42, 30,-10,-30,
	-30,-10, 20, 30, 30, 20,-10,-30,
	-30,-30,  0,  0,  0,  0,-30,-30,
	-50,-30,-30,-30,-30,-30,-30,-50,
}

local PASSED_PAWN = { 0, 12, 20, 34, 58, 92, 140, 0 }
local PHASE_WEIGHT = { [P_PAWN] = 0, [P_KNIGHT] = 1, [P_BISHOP] = 1, [P_ROOK] = 2, [P_QUEEN] = 4, [P_KING] = 0 }
local MAX_PHASE = 24

local DEFAULT = {
	id = "balanced",
	name = "Balanced Standard",
	values = VALUE,
	pst = {
		[P_PAWN] = PST_PAWN,
		[P_KNIGHT] = PST_KNIGHT,
		[P_BISHOP] = PST_BISHOP,
		[P_ROOK] = PST_ROOK,
		[P_QUEEN] = PST_QUEEN,
		[P_KING] = PST_KING,
	},
	kingEndgamePst = PST_KING_EG,
	passedPawn = PASSED_PAWN,
	doubledPawn = 20,
	isolatedPawn = 15,
	bishopPair = 30,
	rookOpenFile = 26,
	rookSemiOpen = 13,
	rookSeventh = 22,
	knightOutpost = 18,
	kingShield = 14,
	mobilityKnight = 4,
	mobilityBishop = 4,
	mobilityRook = 3,
	mobilityQueen = 2,
	devPenalty = 14,
	tempo = 0,
}

local KNIGHT_D = B.KNIGHT_D
local BISHOP_D = B.BISHOP_D
local ROOK_D = B.ROOK_D
local ALL_D = B.ALL_D

local function countMobility(b, f, r, side, dirs, sliding)
	local cnt = 0
	local nDirs = #dirs
	for i = 1, nDirs do
		local d = dirs[i]
		local nf, nr = f + d[1], r + d[2]
		if sliding then
			while nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 do
				local p = b[nr * 8 + nf]
				if p == 0 then
					cnt = cnt + 1
				else
					if (side == 1 and p < 0) or (side == -1 and p > 0) then
						cnt = cnt + 1
					end
					break
				end
				nf = nf + d[1]
				nr = nr + d[2]
			end
		else
			if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 then
				local p = b[nr * 8 + nf]
				if p == 0 or (side == 1 and p < 0) or (side == -1 and p > 0) then
					cnt = cnt + 1
				end
			end
		end
	end
	return cnt
end

local function analyzeBoard(pos)
	local b = pos.board
	local phase = 0
	local wp = tableCreate(8, 0)
	local bp = tableCreate(8, 0)
	local wMaxRankOnFile = tableCreate(8, -1)
	local bMinRankOnFile = tableCreate(8, 8)
	if #wp < 8 then
		for i = 1, 8 do
			wp[i] = 0; bp[i] = 0
			wMaxRankOnFile[i] = -1
			bMinRankOnFile[i] = 8
		end
	end

	local wBishops, bBishops = 0, 0
	local wKingSq, bKingSq = -1, -1
	local whitePawns, blackPawns = {}, {}
	local whiteRooks, blackRooks = {}, {}
	local whiteKnights, blackKnights = {}, {}
	local matCnt = { 0, 0, 0, 0, 0, 0 }
	local pstTerms = {} -- list of { pieceType, sqIdx1, sign }
	local mobN, mobB, mobR, mobQ = 0, 0, 0, 0

	for s = 0, 63 do
		local p = b[s]
		if p ~= 0 then
			local t, isWhite = B.typeOf(p), (p > 0)
			local sign = isWhite and 1 or -1
			phase = phase + (PHASE_WEIGHT[t] or 0)
			if t == P_KING then
				if isWhite then wKingSq = s else bKingSq = s end
			else
				matCnt[t] = matCnt[t] + sign
				local idx = isWhite and bit.bxor(s, 56) or s
				pstTerms[#pstTerms + 1] = { t, idx + 1, sign }
				local f = s % 8
				local r = (s - f) / 8

				if t == P_KNIGHT then
					mobN = mobN + sign * (countMobility(b, f, r, sign, KNIGHT_D, false) - 4)
					if isWhite then whiteKnights[#whiteKnights + 1] = s else blackKnights[#blackKnights + 1] = s end
				elseif t == P_BISHOP then
					mobB = mobB + sign * (countMobility(b, f, r, sign, BISHOP_D, true) - 6)
					if isWhite then wBishops = wBishops + 1 else bBishops = bBishops + 1 end
				elseif t == P_ROOK then
					mobR = mobR + sign * (countMobility(b, f, r, sign, ROOK_D, true) - 6)
					if isWhite then whiteRooks[#whiteRooks + 1] = s else blackRooks[#blackRooks + 1] = s end
				elseif t == P_QUEEN then
					mobQ = mobQ + sign * (countMobility(b, f, r, sign, ALL_D, true) - 10)
				elseif t == P_PAWN then
					local fi = f + 1
					if isWhite then
						wp[fi] = wp[fi] + 1
						whitePawns[#whitePawns + 1] = s
						if r < bMinRankOnFile[fi] then bMinRankOnFile[fi] = r end
					else
						bp[fi] = bp[fi] + 1
						blackPawns[#blackPawns + 1] = s
						if r > wMaxRankOnFile[fi] then wMaxRankOnFile[fi] = r end
					end
				end
			end
		end
	end

	if phase > MAX_PHASE then phase = MAX_PHASE end
	local egWeight = MAX_PHASE - phase

	-- King shield units (half-units: +2 = rank+1 pawn, +1 = rank+2 pawn, -2 = open file)
	local shieldUnits = 0
	if phase >= 8 then
		if wKingSq ~= -1 then
			local kf = wKingSq % 8
			local kr = (wKingSq - kf) / 8
			if kr <= 1 then
				for df = -1, 1 do
					local nf = kf + df
					if nf >= 0 and nf <= 7 then
						if b[(kr + 1) * 8 + nf] == P_PAWN then
							shieldUnits = shieldUnits + 1
						elseif b[(kr + 2) * 8 + nf] == P_PAWN then
							shieldUnits = shieldUnits + 0.5
						elseif wp[nf + 1] == 0 then
							shieldUnits = shieldUnits - 1
						end
					end
				end
			end
		end
		if bKingSq ~= -1 then
			local kf = bKingSq % 8
			local kr = (bKingSq - kf) / 8
			if kr >= 6 then
				for df = -1, 1 do
					local nf = kf + df
					if nf >= 0 and nf <= 7 then
						if b[(kr - 1) * 8 + nf] == -P_PAWN then
							shieldUnits = shieldUnits - 1
						elseif b[(kr - 2) * 8 + nf] == -P_PAWN then
							shieldUnits = shieldUnits - 0.5
						elseif bp[nf + 1] == 0 then
							shieldUnits = shieldUnits + 1
						end
					end
				end
			end
		end
	end

	local openFiles, semiOpenFiles, seventhRank = 0, 0, 0
	for i = 1, #whiteRooks do
		local s = whiteRooks[i]
		local f = (s % 8) + 1
		local r = (s - (s % 8)) / 8
		if wp[f] == 0 then
			if bp[f] == 0 then openFiles = openFiles + 1 else semiOpenFiles = semiOpenFiles + 1 end
		end
		if r == 6 then seventhRank = seventhRank + 1 end
	end
	for i = 1, #blackRooks do
		local s = blackRooks[i]
		local f = (s % 8) + 1
		local r = (s - (s % 8)) / 8
		if bp[f] == 0 then
			if wp[f] == 0 then openFiles = openFiles - 1 else semiOpenFiles = semiOpenFiles - 1 end
		end
		if r == 1 then seventhRank = seventhRank - 1 end
	end

	local outposts = 0
	for i = 1, #whiteKnights do
		local s = whiteKnights[i]
		local f = s % 8
		local r = (s - f) / 8
		if r >= 3 and r <= 5 then
			local supported = (f > 0 and b[(r - 1) * 8 + f - 1] == P_PAWN)
				or (f < 7 and b[(r - 1) * 8 + f + 1] == P_PAWN)
			if supported then
				local canAttack = (f > 0 and wMaxRankOnFile[f] > r) or (f < 7 and wMaxRankOnFile[f + 2] > r)
				if not canAttack then outposts = outposts + 1 end
			end
		end
	end
	for i = 1, #blackKnights do
		local s = blackKnights[i]
		local f = s % 8
		local r = (s - f) / 8
		if r >= 2 and r <= 4 then
			local supported = (f > 0 and b[(r + 1) * 8 + f - 1] == -P_PAWN)
				or (f < 7 and b[(r + 1) * 8 + f + 1] == -P_PAWN)
			if supported then
				local canAttack = (f > 0 and bMinRankOnFile[f] < r) or (f < 7 and bMinRankOnFile[f + 2] < r)
				if not canAttack then outposts = outposts - 1 end
			end
		end
	end

	local passedUnits = { 0, 0, 0, 0, 0, 0, 0, 0 }
	for i = 1, #whitePawns do
		local s = whitePawns[i]
		local f = (s % 8) + 1
		local r = (s - (s % 8)) / 8
		local blocked = false
		for df = -1, 1 do
			local nf = f + df
			if nf >= 1 and nf <= 8 and wMaxRankOnFile[nf] > r then
				blocked = true
				break
			end
		end
		if not blocked then
			local defended = (f > 1 and b[(r - 1) * 8 + (f - 2)] == P_PAWN)
				or (f < 8 and b[(r - 1) * 8 + f] == P_PAWN)
			passedUnits[r + 1] = passedUnits[r + 1] + (defended and 1.25 or 1.0)
		end
	end
	for i = 1, #blackPawns do
		local s = blackPawns[i]
		local f = (s % 8) + 1
		local r = (s - (s % 8)) / 8
		local blocked = false
		for df = -1, 1 do
			local nf = f + df
			if nf >= 1 and nf <= 8 and bMinRankOnFile[nf] < r then
				blocked = true
				break
			end
		end
		if not blocked then
			local defended = (f > 1 and b[(r + 1) * 8 + (f - 2)] == -P_PAWN)
				or (f < 8 and b[(r + 1) * 8 + f] == -P_PAWN)
			passedUnits[8 - r] = passedUnits[8 - r] - (defended and 1.25 or 1.0)
		end
	end

	local devUnits = 0
	if phase >= 16 then
		for _, sq in ipairs({ 1, 2, 5, 6 }) do
			if b[sq] == P_KNIGHT or b[sq] == P_BISHOP then devUnits = devUnits + 1 end
		end
		for _, sq in ipairs({ 57, 58, 61, 62 }) do
			if b[sq] == -P_KNIGHT or b[sq] == -P_BISHOP then devUnits = devUnits - 1 end
		end
	end

	local bishopPairs = ((wBishops >= 2) and 1 or 0) - ((bBishops >= 2) and 1 or 0)
	local doubledCnt, isolatedCnt = 0, 0
	for f = 1, 8 do
		if wp[f] > 1 then doubledCnt = doubledCnt + (wp[f] - 1) end
		if bp[f] > 1 then doubledCnt = doubledCnt - (bp[f] - 1) end
		local wl = (f > 1) and wp[f - 1] or 0
		local wr = (f < 8) and wp[f + 1] or 0
		if wp[f] > 0 and wl == 0 and wr == 0 then isolatedCnt = isolatedCnt + 1 end
		local bl = (f > 1) and bp[f - 1] or 0
		local br = (f < 8) and bp[f + 1] or 0
		if bp[f] > 0 and bl == 0 and br == 0 then isolatedCnt = isolatedCnt - 1 end
	end

	return {
		phase = phase,
		egWeight = egWeight,
		matCnt = matCnt,
		pstTerms = pstTerms,
		wKingIdx = (wKingSq ~= -1) and (bit.bxor(wKingSq, 56) + 1) or nil,
		bKingIdx = (bKingSq ~= -1) and (bKingSq + 1) or nil,
		shieldUnits = shieldUnits,
		mobN = mobN,
		mobB = mobB,
		mobR = mobR,
		mobQ = mobQ,
		openFiles = openFiles,
		semiOpenFiles = semiOpenFiles,
		seventhRank = seventhRank,
		outposts = outposts,
		passedUnits = passedUnits,
		devUnits = devUnits,
		bishopPairs = bishopPairs,
		doubledCnt = doubledCnt,
		isolatedCnt = isolatedCnt,
		tempo = pos.side,
	}
end

local function evaluate(pos, weights)
	local W = weights or DEFAULT
	local values, pst = W.values, W.pst
	local kingEgPst = W.kingEndgamePst or PST_KING_EG
	local passedTable = W.passedPawn or PASSED_PAWN
	local f = analyzeBoard(pos)
	local score = 0

	for t = 1, 5 do
		if f.matCnt[t] ~= 0 then
			score = score + f.matCnt[t] * values[t]
		end
	end
	for i = 1, #f.pstTerms do
		local term = f.pstTerms[i]
		score = score + term[3] * pst[term[1]][term[2]]
	end

	score = score
		+ f.mobN * (W.mobilityKnight or 4)
		+ f.mobB * (W.mobilityBishop or 4)
		+ f.mobR * (W.mobilityRook or 3)
		+ f.mobQ * (W.mobilityQueen or 2)

	if f.wKingIdx then
		local mg = pst[P_KING][f.wKingIdx]
		local eg = kingEgPst[f.wKingIdx]
		score = score + math.floor((mg * f.phase + eg * f.egWeight) / MAX_PHASE)
	end
	if f.bKingIdx then
		local mg = pst[P_KING][f.bKingIdx]
		local eg = kingEgPst[f.bKingIdx]
		score = score - math.floor((mg * f.phase + eg * f.egWeight) / MAX_PHASE)
	end
	if f.shieldUnits ~= 0 then
		local shieldW = W.kingShield or 14
		score = score + math.floor((f.shieldUnits * shieldW * f.phase) / MAX_PHASE)
	end

	score = score
		+ f.openFiles * (W.rookOpenFile or 26)
		+ f.semiOpenFiles * (W.rookSemiOpen or 13)
		+ f.seventhRank * (W.rookSeventh or 22)
		+ f.outposts * (W.knightOutpost or 18)

	if passedTable then
		for r = 1, 8 do
			if f.passedUnits[r] ~= 0 then
				local term = f.passedUnits[r] * (passedTable[r] or 0)
				score = score + ((term >= 0) and math.floor(term) or -math.floor(-term))
			end
		end
	end

	score = score
		- f.devUnits * (W.devPenalty or 14)
		+ f.bishopPairs * (W.bishopPair or 0)
		- f.doubledCnt * (W.doubledPawn or 20)
		- f.isolatedCnt * (W.isolatedPawn or 15)
		+ f.tempo * (W.tempo or 0)

	return score
end

-- Extract fixed-order 470-element sparse float vector matching W weights 1:1 for Stockfish Texel training:
--   [1..5]     values[1..5]
--   [6..325]   pst[1..5][1..64] (5 * 64 = 320)
--   [326..389] pst[6][1..64] (MG king PST weighted by phase/24)
--   [390..453] kingEndgamePst[1..64] (EG king PST weighted by (24-phase)/24)
--   [454..461] passedPawn[1..8]
--   [462]      doubledPawn (negated sign so dot product adds)
--   [463]      isolatedPawn (negated sign)
--   [464]      bishopPair
--   [465]      rookOpenFile
--   [466]      rookSemiOpen
--   [467]      rookSeventh
--   [468]      knightOutpost
--   [469]      kingShield (weighted by phase/24)
--   [470]      mobilityKnight
--   [471]      mobilityBishop
--   [472]      mobilityRook
--   [473]      mobilityQueen
--   [474]      devPenalty (negated sign)
--   [475]      tempo
local FEATURE_DIM = 475

local function extractFeatures(pos)
	local f = analyzeBoard(pos)
	local sparse = {}
	local function add(idx, val)
		if val ~= 0 then
			sparse[idx] = (sparse[idx] or 0) + val
		end
	end
	for t = 1, 5 do
		add(t, f.matCnt[t])
	end
	for i = 1, #f.pstTerms do
		local term = f.pstTerms[i]
		local base = 5 + (term[1] - 1) * 64
		add(base + term[2], term[3])
	end
	local pRatio = f.phase / MAX_PHASE
	local egRatio = f.egWeight / MAX_PHASE
	if f.wKingIdx then
		add(325 + f.wKingIdx, pRatio)
		add(389 + f.wKingIdx, egRatio)
	end
	if f.bKingIdx then
		add(325 + f.bKingIdx, -pRatio)
		add(389 + f.bKingIdx, -egRatio)
	end
	for r = 1, 8 do
		add(453 + r, f.passedUnits[r])
	end
	add(462, -f.doubledCnt)
	add(463, -f.isolatedCnt)
	add(464, f.bishopPairs)
	add(465, f.openFiles)
	add(466, f.semiOpenFiles)
	add(467, f.seventhRank)
	add(468, f.outposts)
	add(469, f.shieldUnits * pRatio)
	add(470, f.mobN)
	add(471, f.mobB)
	add(472, f.mobR)
	add(473, f.mobQ)
	add(474, -f.devUnits)
	add(475, f.tempo)
	return sparse, FEATURE_DIM
end

local function packWeights(W)
	W = W or DEFAULT
	local vec = {}
	for t = 1, 5 do vec[t] = W.values[t] or 0 end
	for t = 1, 5 do
		local p = W.pst[t]
		local base = 5 + (t - 1) * 64
		for i = 1, 64 do vec[base + i] = p[i] or 0 end
	end
	local kp = W.pst[P_KING]
	local kep = W.kingEndgamePst or PST_KING_EG
	for i = 1, 64 do
		vec[325 + i] = kp[i] or 0
		vec[389 + i] = kep[i] or 0
	end
	local pp = W.passedPawn or PASSED_PAWN
	for i = 1, 8 do vec[453 + i] = pp[i] or 0 end
	vec[462] = W.doubledPawn or 20
	vec[463] = W.isolatedPawn or 15
	vec[464] = W.bishopPair or 30
	vec[465] = W.rookOpenFile or 26
	vec[466] = W.rookSemiOpen or 13
	vec[467] = W.rookSeventh or 22
	vec[468] = W.knightOutpost or 18
	vec[469] = W.kingShield or 14
	vec[470] = W.mobilityKnight or 4
	vec[471] = W.mobilityBishop or 4
	vec[472] = W.mobilityRook or 3
	vec[473] = W.mobilityQueen or 2
	vec[474] = W.devPenalty or 14
	vec[475] = W.tempo or 0
	return vec
end

local function unpackWeights(vec, id, name)
	local values = { 100, 320, 335, 500, 900, 0 }
	for t = 1, 5 do values[t] = math.floor((vec[t] or values[t]) + 0.5) end
	local pst = {}
	for t = 1, 5 do
		local p = {}
		local base = 5 + (t - 1) * 64
		for i = 1, 64 do p[i] = math.floor((vec[base + i] or 0) + 0.5) end
		pst[t] = p
	end
	local kp, kep = {}, {}
	for i = 1, 64 do
		kp[i] = math.floor((vec[325 + i] or 0) + 0.5)
		kep[i] = math.floor((vec[389 + i] or 0) + 0.5)
	end
	pst[6] = kp
	local pp = {}
	for i = 1, 8 do pp[i] = math.floor((vec[453 + i] or 0) + 0.5) end
	return {
		id = id or "trained",
		name = name or "Stockfish-Trained Eval",
		values = values,
		pst = pst,
		kingEndgamePst = kep,
		passedPawn = pp,
		doubledPawn = math.floor((vec[462] or 20) + 0.5),
		isolatedPawn = math.floor((vec[463] or 15) + 0.5),
		bishopPair = math.floor((vec[464] or 30) + 0.5),
		rookOpenFile = math.floor((vec[465] or 26) + 0.5),
		rookSemiOpen = math.floor((vec[466] or 13) + 0.5),
		rookSeventh = math.floor((vec[467] or 22) + 0.5),
		knightOutpost = math.floor((vec[468] or 18) + 0.5),
		kingShield = math.floor((vec[469] or 14) + 0.5),
		mobilityKnight = math.floor((vec[470] or 4) + 0.5),
		mobilityBishop = math.floor((vec[471] or 4) + 0.5),
		mobilityRook = math.floor((vec[472] or 3) + 0.5),
		mobilityQueen = math.floor((vec[473] or 2) + 0.5),
		devPenalty = math.floor((vec[474] or 14) + 0.5),
		tempo = math.floor((vec[475] or 0) + 0.5),
	}
end

local function dotFeatures(sparse, vec)
	local s = 0
	for idx, val in pairs(sparse) do
		s = s + val * (vec[idx] or 0)
	end
	return s
end

local M = {}
M.DEFAULT = DEFAULT
M.FEATURE_DIM = FEATURE_DIM
M.evaluate = evaluate
M.extractFeatures = extractFeatures
M.packWeights = packWeights
M.unpackWeights = unpackWeights
M.dotFeatures = dotFeatures
return M
end

-- ==========================================================================
-- src.core.fen
-- ==========================================================================
__CHESS_MODULES["src.core.fen"] = function(require)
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
		if m.from == fromSq and m.to == toSq then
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
end

-- ==========================================================================
-- src.core.moves
-- ==========================================================================
__CHESS_MODULES["src.core.moves"] = function(require)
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
end

-- ==========================================================================
-- src.core.openings
-- ==========================================================================
__CHESS_MODULES["src.core.openings"] = function(require)
--!optimize 2
-- src/core/openings.lua
-- ECO Opening & Gambit detector (transposition-aware via 3-field FEN prefix).
-- Recognizes mainlines, sidelines, defenses, traps, and gambits as moves are
-- played or reviewed, matching Lichess / Chess.com style opening banners.
local B = require("src.core.board")
local Mv = require("src.core.moves")

local M = {}

local function prefixOf(pos)
	local full = B.toFEN(pos)
	local b, s, c = full:match("^(%S+)%s+(%S+)%s+(%S+)")
	if not b then return full end
	return b .. " " .. s .. " " .. c
end

-- Build the FEN-keyed lookup table lazily once by replaying UCI sequences from startpos.
-- 3-field FEN prefix keys let transpositions resolve automatically regardless of move order.
local RAW_LINES = {
	-- =========================================================================
	-- 1. e4 e5 Open Games, Traps & Sharp Gambits (C20-C99)
	-- =========================================================================
	{ "C20", "King's Pawn Opening", "e2e4" },
	{ "C20", "King's Pawn: Open Game", "e2e4 e7e5" },
	{ "C20", "Wayward Queen Attack", "e2e4 e7e5 d1h5" },
	{ "C20", "Kiddie Countergambit (Scholars Trap)", "e2e4 e7e5 d1h5 g8f6" },
	{ "C20", "Napoleon Opening", "e2e4 e7e5 d1f3" },
	{ "C20", "Bongcloud Attack", "e2e4 e7e5 e1e2" },
	{ "C20", "King's Pawn: Alapin's Opening", "e2e4 e7e5 g1e2" },
	{ "C20", "Portuguese Opening", "e2e4 e7e5 f1b5" },
	{ "C21", "Center Game", "e2e4 e7e5 d2d4 e5d4" },
	{ "C21", "Danish Gambit", "e2e4 e7e5 d2d4 e5d4 c2c3" },
	{ "C21", "Danish Gambit Accepted", "e2e4 e7e5 d2d4 e5d4 c2c3 d4c3 f1c4" },
	{ "C21", "Danish Gambit: Double Gambit", "e2e4 e7e5 d2d4 e5d4 c2c3 d4c3 f1c4 c3b2 c1b2" },
	{ "C21", "Danish Gambit: Sorensen Defense", "e2e4 e7e5 d2d4 e5d4 c2c3 d7d5" },
	{ "C22", "Center Game: Paulsen Attack", "e2e4 e7e5 d2d4 e5d4 d1d4 b8c6" },
	{ "C22", "Center Game: Hall Variation", "e2e4 e7e5 d2d4 e5d4 d1d4 b8c6 d4e3" },
	{ "C23", "Bishop's Opening", "e2e4 e7e5 f1c4" },
	{ "C23", "Bishop's Opening: Calabrese Countergambit", "e2e4 e7e5 f1c4 f7f5" },
	{ "C23", "Bishop's Opening: Lewis Gambit", "e2e4 e7e5 f1c4 f8c5 d2d4" },
	{ "C23", "Bishop's Opening: Four Pawns Gambit", "e2e4 e7e5 f1c4 f8c5 b2b4 c5b4 f2f4" },
	{ "C24", "Bishop's Opening: Berlin Defense", "e2e4 e7e5 f1c4 g8f6" },
	{ "C24", "Bishop's Opening: Ponziani-Urusov Gambit", "e2e4 e7e5 f1c4 g8f6 d2d4" },
	{ "C24", "Bishop's Opening: Urusov Gambit", "e2e4 e7e5 f1c4 g8f6 d2d4 e5d4 g1f3" },
	{ "C25", "Vienna Game", "e2e4 e7e5 b1c3" },
	{ "C25", "Vienna Game: Max Lange Defense", "e2e4 e7e5 b1c3 b8c6" },
	{ "C25", "Vienna: Hamppe-Allgaier Gambit", "e2e4 e7e5 b1c3 b8c6 f2f4 e5f4 g1f3 g7g5 h2h4 g5g4 f3g5" },
	{ "C25", "Vienna: Pierce Gambit", "e2e4 e7e5 b1c3 b8c6 f2f4 e5f4 g1f3 g7g5 d2d4" },
	{ "C25", "Vienna: Fyfe Gambit", "e2e4 e7e5 b1c3 b8c6 d2d4" },
	{ "C26", "Vienna Game: Falkbeer Variation", "e2e4 e7e5 b1c3 g8f6" },
	{ "C27", "Vienna: Frankenstein-Dracula Variation", "e2e4 e7e5 b1c3 g8f6 f1c4 f6e4" },
	{ "C28", "Vienna: Copycat / Stanley Variation", "e2e4 e7e5 b1c3 g8f6 f1c4 b8c6" },
	{ "C29", "Vienna Gambit", "e2e4 e7e5 b1c3 g8f6 f2f4" },
	{ "C29", "Vienna Gambit: Breyer / Mainline", "e2e4 e7e5 b1c3 g8f6 f2f4 d7d5" },

	-- King's Gambit
	{ "C30", "King's Gambit", "e2e4 e7e5 f2f4" },
	{ "C30", "King's Gambit Declined: Classical", "e2e4 e7e5 f2f4 f8c5" },
	{ "C30", "King's Gambit: Keene's Defense", "e2e4 e7e5 f2f4 d8h4 g2g3 h4e7" },
	{ "C31", "King's Gambit: Falkbeer Countergambit", "e2e4 e7e5 f2f4 d7d5" },
	{ "C31", "Falkbeer: Nimzowitsch-Marshall Countergambit", "e2e4 e7e5 f2f4 d7d5 e4d5 c7c6" },
	{ "C33", "King's Gambit Accepted", "e2e4 e7e5 f2f4 e5f4" },
	{ "C33", "King's Gambit: Bishop's Gambit", "e2e4 e7e5 f2f4 e5f4 f1c4" },
	{ "C33", "King's Gambit: Breyer Gambit", "e2e4 e7e5 f2f4 e5f4 d1f3" },
	{ "C33", "King's Gambit: Orsini Gambit", "e2e4 e7e5 f2f4 e5f4 b2b3" },
	{ "C34", "King's Gambit: King's Knight Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3" },
	{ "C35", "King's Gambit: Cunningham Defense", "e2e4 e7e5 f2f4 e5f4 g1f3 f8e7" },
	{ "C36", "King's Gambit: Abbazia Defense", "e2e4 e7e5 f2f4 e5f4 g1f3 d7d5" },
	{ "C37", "King's Gambit: Quaade Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 b1c3" },
	{ "C37", "King's Gambit: Muzio Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 f1c4 g5g4 e1g1" },
	{ "C38", "King's Gambit: Philidor Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 f1c4 f8g7" },
	{ "C39", "King's Gambit: Allgaier Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 h2h4 g5g4 f3g5" },
	{ "C39", "King's Gambit: Kieseritzky Gambit", "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 h2h4 g5g4 f3e5" },

	-- King's Knight, Philidor, Petrov, Ponziani, Scotch
	{ "C40", "King's Knight Opening", "e2e4 e7e5 g1f3" },
	{ "C40", "Elephant Gambit", "e2e4 e7e5 g1f3 d7d5" },
	{ "C40", "Elephant Gambit: Wasp / Paulsen", "e2e4 e7e5 g1f3 d7d5 e4d5 d8d5" },
	{ "C40", "Latvian Gambit", "e2e4 e7e5 g1f3 f7f5" },
	{ "C40", "Latvian Gambit: Greco / Corkscrew", "e2e4 e7e5 g1f3 f7f5 f3e5" },
	{ "C40", "Damiano Defense", "e2e4 e7e5 g1f3 f7f6" },
	{ "C40", "Gunderam / Brazilian Defense", "e2e4 e7e5 g1f3 d8e7" },
	{ "C41", "Philidor Defense", "e2e4 e7e5 g1f3 d7d6" },
	{ "C41", "Philidor Countergambit", "e2e4 e7e5 g1f3 d7d6 d2d4 f7f5" },
	{ "C41", "Philidor: Legal Trap Line", "e2e4 e7e5 g1f3 d7d6 f1c4 c8g4 b1c3 g7g6 f3e5" },
	{ "C42", "Petrov's Defense", "e2e4 e7e5 g1f3 g8f6" },
	{ "C42", "Petrov: Cochrane Gambit", "e2e4 e7e5 g1f3 g8f6 f3e5 d7d6 e5f7" },
	{ "C42", "Petrov: Stafford Gambit", "e2e4 e7e5 g1f3 g8f6 f3e5 b8c6" },
	{ "C42", "Petrov: Stafford Gambit Accepted", "e2e4 e7e5 g1f3 g8f6 f3e5 b8c6 e5c6 d7c6" },
	{ "C43", "Petrov: Modern / Steinitz Attack", "e2e4 e7e5 g1f3 g8f6 d2d4" },
	{ "C44", "Ponziani Opening", "e2e4 e7e5 g1f3 b8c6 c2c3" },
	{ "C44", "Ponziani: Steinitz Countergambit", "e2e4 e7e5 g1f3 b8c6 c2c3 f7f5" },
	{ "C44", "Irish Gambit (Chicago Gambit)", "e2e4 e7e5 g1f3 b8c6 f3e5" },
	{ "C44", "Scotch Game", "e2e4 e7e5 g1f3 b8c6 d2d4" },
	{ "C44", "Scotch Gambit", "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f1c4" },
	{ "C44", "Goring Gambit", "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 c2c3" },
	{ "C45", "Scotch Game: Classical", "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4 f8c5" },
	{ "C45", "Scotch Game: Schmidt / Mieses", "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4 g8f6" },
	{ "C46", "Three Knights Opening", "e2e4 e7e5 g1f3 b8c6 b1c3" },
	{ "C47", "Four Knights Game", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6" },
	{ "C47", "Halloween Gambit", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f3e5" },
	{ "C47", "Scotch Four Knights", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 d2d4" },
	{ "C48", "Four Knights: Spanish Variation", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f1b5" },
	{ "C48", "Four Knights: Rubinstein Countergambit", "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f1b5 c6d4" },

	-- Italian Game & Gambits
	{ "C50", "Italian Game", "e2e4 e7e5 g1f3 b8c6 f1c4" },
	{ "C50", "Italian: Rousseau Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 f7f5" },
	{ "C50", "Italian: Blackburne Shilling Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 c6d4" },
	{ "C50", "Italian: Hungarian Defense", "e2e4 e7e5 g1f3 b8c6 f1c4 f8e7" },
	{ "C50", "Italian: Jerome Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c4f7" },
	{ "C51", "Italian: Evans Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4" },
	{ "C52", "Italian: Evans Gambit Accepted", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4 c5b4 c2c3" },
	{ "C53", "Italian: Giuoco Piano", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5" },
	{ "C54", "Italian: Giuoco Pianissimo", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3 g8f6 d2d3" },
	{ "C55", "Italian: Two Knights Defense", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6" },
	{ "C56", "Italian: Scotch Gambit (Two Knights)", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 d2d4 e5d4" },
	{ "C56", "Italian: Nakhmanson Gambit", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 d2d4 e5d4 e1g1 f6e4 b1c3" },
	{ "C57", "Two Knights: Knight Attack (Ng5)", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5" },
	{ "C57", "Two Knights: Traxler Counterattack", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 f8c5" },
	{ "C57", "Two Knights: Fried Liver Attack", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 d7d5 e4d5 f6d5 g5f7" },
	{ "C57", "Two Knights: Lolli Attack", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 d7d5 e4d5 f6d5 d2d4" },
	{ "C58", "Two Knights: Polerio Defense", "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 d7d5 e4d5 c6a5" },

	-- Ruy Lopez
	{ "C60", "Ruy Lopez (Spanish Opening)", "e2e4 e7e5 g1f3 b8c6 f1b5" },
	{ "C60", "Ruy Lopez: Cozio Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 g8e7" },
	{ "C61", "Ruy Lopez: Bird's Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 c6d4" },
	{ "C62", "Ruy Lopez: Steinitz Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 d7d6" },
	{ "C63", "Ruy Lopez: Schliemann / Jaenisch Gambit", "e2e4 e7e5 g1f3 b8c6 f1b5 f7f5" },
	{ "C64", "Ruy Lopez: Classical (Cordel)", "e2e4 e7e5 g1f3 b8c6 f1b5 f8c5" },
	{ "C65", "Ruy Lopez: Berlin Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 g8f6" },
	{ "C65", "Ruy Lopez: Fishing Pole Trap", "e2e4 e7e5 g1f3 b8c6 f1b5 g8f6 e1g1 f6g4" },
	{ "C68", "Ruy Lopez: Exchange Variation", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5c6" },
	{ "C70", "Ruy Lopez: Morphy Defense", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4" },
	{ "C78", "Ruy Lopez: Archangel / Closed", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1" },
	{ "C80", "Ruy Lopez: Open Variation", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f6e4" },
	{ "C89", "Ruy Lopez: Marshall Attack", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 e8g8 c2c3 d7d5" },

	-- =========================================================================
	-- Caro-Kann Defense & Sharp Gambits (B10-B19) — incl. Alien & Martian!
	-- =========================================================================
	{ "B10", "Caro-Kann Defense", "e2e4 c7c6" },
	{ "B10", "Caro-Kann: Hillbilly Attack", "e2e4 c7c6 f1c4" },
	{ "B10", "Caro-Kann: Two Knights Attack", "e2e4 c7c6 g1f3 d7d5 b1c3" },
	{ "B12", "Caro-Kann: Advance Variation", "e2e4 c7c6 d2d4 d7d5 e4e5" },
	{ "B12", "Caro-Kann: Advance Tal Variation", "e2e4 c7c6 d2d4 d7d5 e4e5 c8f5 h2h4" },
	{ "B12", "Caro-Kann: Fantasy Variation", "e2e4 c7c6 d2d4 d7d5 f2f3" },
	{ "B12", "Caro-Kann: Rasa-Studier Gambit", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 f2f3" },
	{ "B13", "Caro-Kann: Exchange Variation", "e2e4 c7c6 d2d4 d7d5 e4d5 c6d5" },
	{ "B14", "Caro-Kann: Panov-Botvinnik Attack", "e2e4 c7c6 d2d4 d7d5 e4d5 c6d5 c2c4" },
	{ "B15", "Caro-Kann: Main / Tartakower Setup", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6" },
	{ "B15", "Caro-Kann: Tartakower Variation", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4f6 e7f6" },
	{ "B15", "Caro-Kann: Forgacs / Gurgenidze", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4g5" },
	{ "B15", "Caro-Kann: Alien Gambit", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4g5 h7h6 g5f7" },
	{ "B15", "Caro-Kann: Alien Gambit Accepted", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4g5 h7h6 g5f7 e8f7 g1f3" },
	{ "B15", "Caro-Kann: Martian Gambit", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5 e4g5 f5g6 g1f3 h7h6 g5e6" },
	{ "B17", "Caro-Kann: Karpov Variation", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 b8d7" },
	{ "B18", "Caro-Kann: Classical Variation", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5" },

	-- =========================================================================
	-- Sicilian Defense & Gambits (B20-B99)
	-- =========================================================================
	{ "B20", "Sicilian Defense", "e2e4 c7c5" },
	{ "B20", "Sicilian: Wing Gambit", "e2e4 c7c5 b2b4" },
	{ "B20", "Sicilian: Bowdler Attack", "e2e4 c7c5 f1c4" },
	{ "B20", "Sicilian: Mengarini / Portsmouth Gambit", "e2e4 c7c5 g1f3 b8c6 b2b4" },
	{ "B21", "Sicilian: Smith-Morra Gambit", "e2e4 c7c5 d2d4 c5d4 c2c3" },
	{ "B21", "Sicilian: Smith-Morra Gambit Accepted", "e2e4 c7c5 d2d4 c5d4 c2c3 d4c3 b1c3" },
	{ "B21", "Sicilian: Smith-Morra Siberian Trap", "e2e4 c7c5 d2d4 c5d4 c2c3 d4c3 b1c3 b8c6 g1f3 e7e6 f1c4 g8f6 e1g1 d8c7 d1e2 f6g4" },
	{ "B21", "Sicilian: Grand Prix Attack", "e2e4 c7c5 b1c3 b8c6 f2f4" },
	{ "B22", "Sicilian: Alapin Variation", "e2e4 c7c5 c2c3" },
	{ "B23", "Sicilian: Closed Variation", "e2e4 c7c5 b1c3" },
	{ "B27", "Sicilian: Hyperaccelerated Dragon", "e2e4 c7c5 g1f3 g7g6" },
	{ "B30", "Sicilian: Rossolimo Variation", "e2e4 c7c5 g1f3 b8c6 f1b5" },
	{ "B32", "Sicilian: Open", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4" },
	{ "B32", "Sicilian: Kalashnikov Variation", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 e7e5 d4b5 d7d6" },
	{ "B33", "Sicilian: Sveshnikov Variation", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g8f6 b1c3 e7e5" },
	{ "B35", "Sicilian: Accelerated Dragon", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g7g6" },
	{ "B40", "Sicilian: Pin / Paulsen", "e2e4 c7c5 g1f3 e7e6" },
	{ "B41", "Sicilian: Kan Variation", "e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 a7a6" },
	{ "B44", "Sicilian: Taimanov Variation", "e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 b8c6" },
	{ "B50", "Sicilian: Modern", "e2e4 c7c5 g1f3 d7d6" },
	{ "B51", "Sicilian: Moscow Variation", "e2e4 c7c5 g1f3 d7d6 f1b5" },
	{ "B56", "Sicilian: Classical", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 b8c6" },
	{ "B70", "Sicilian: Dragon Variation", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 g7g6" },
	{ "B76", "Sicilian: Dragon Yugoslav Attack", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 g7g6 c1e3 f8g7 f2f3" },
	{ "B80", "Sicilian: Scheveningen Variation", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 e7e6" },
	{ "B90", "Sicilian: Najdorf Variation", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6" },
	{ "B96", "Sicilian: Najdorf Bg5", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6 c1g5" },
	{ "B97", "Sicilian: Najdorf Poisoned Pawn", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6 c1g5 e7e6 f2f4 d8b6" },

	-- =========================================================================
	-- French, Scandinavian, Alekhine, Pirc & Uncommon 1. e4 (B00-C19)
	-- =========================================================================
	{ "C00", "French Defense", "e2e4 e7e6" },
	{ "C00", "French Defense", "e2e4 e7e6 d2d4 d7d5" },
	{ "C00", "French: Wing Gambit", "e2e4 e7e6 g1f3 d7d5 e4e5 c7c5 b2b4" },
	{ "C01", "French: Exchange Variation", "e2e4 e7e6 d2d4 d7d5 e4d5" },
	{ "C02", "French: Advance Variation", "e2e4 e7e6 d2d4 d7d5 e4e5" },
	{ "C02", "French: Advance Milner-Barry Gambit", "e2e4 e7e6 d2d4 d7d5 e4e5 c7c5 c2c3 b8c6 g1f3 d8b6 f1d3" },
	{ "C02", "French: Nimzowitsch / Orthoschnapp Gambit", "e2e4 e7e6 d2d4 d7d5 e4e5 c7c5 d1g4" },
	{ "C03", "French: Tarrasch Variation", "e2e4 e7e6 d2d4 d7d5 b1d2" },
	{ "C10", "French: Rubinstein Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 d5e4" },
	{ "C11", "French: Classical Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6" },
	{ "C11", "French: Burn Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6 c1g5 d5e4" },
	{ "C12", "French: MacCutcheon Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6 c1g5 f8b4" },
	{ "C13", "French: Chatard-Alekhine Attack", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6 c1g5 f8e7 e4e5 f6d7 h2h4" },
	{ "C15", "French: Winawer Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 f8b4" },
	{ "C18", "French: Winawer Poisoned Pawn", "e2e4 e7e6 d2d4 d7d5 b1c3 f8b4 e4e5 c7c5 a2a3 b4c3 b2c3 g8e7 d1g4" },
	{ "B01", "Scandinavian Defense", "e2e4 d7d5" },
	{ "B01", "Scandinavian: Modern / Marshall", "e2e4 d7d5 e4d5 g8f6" },
	{ "B01", "Scandinavian: Icelandic-Palme Gambit", "e2e4 d7d5 e4d5 g8f6 c2c4 e7e6" },
	{ "B01", "Scandinavian: Portuguese Gambit", "e2e4 d7d5 e4d5 g8f6 d2d4 c8g4" },
	{ "B01", "Scandinavian: Mieses-Kotroc", "e2e4 d7d5 e4d5 d8d5 b1c3 d5a5" },
	{ "B02", "Alekhine's Defense", "e2e4 g8f6" },
	{ "B03", "Alekhine: Four Pawns Attack", "e2e4 g8f6 e4e5 f6d5 d2d4 d7d6 c2c4 d5b6 f2f4" },
	{ "B06", "Modern Defense", "e2e4 g7g6" },
	{ "B07", "Pirc Defense", "e2e4 d7d6 d2d4 g8f6 b1c3" },
	{ "B09", "Pirc: Austrian Attack", "e2e4 d7d6 d2d4 g8f6 b1c3 g7g6 f2f4" },
	{ "B00", "Nimzowitsch Defense", "e2e4 b8c6" },
	{ "B00", "Colorado Gambit", "e2e4 b8c6 g1f3 f7f5" },
	{ "B00", "Owen's Defense", "e2e4 b7b6" },
	{ "B00", "St. George Defense", "e2e4 a7a6" },

	-- =========================================================================
	-- 1. d4 Closed, Semi-Closed & Gambits (A40-A99, D00-E99)
	-- =========================================================================
	{ "A40", "Queen's Pawn Opening", "d2d4" },
	{ "A40", "Englund Gambit", "d2d4 e7e5" },
	{ "A40", "Englund Gambit: Hartlaub / Felbecker", "d2d4 e7e5 d4e5 b8c6 g1f3 d8e7" },
	{ "A40", "Englund Gambit: Soller Gambit", "d2d4 e7e5 d4e5 f7f6" },
	{ "A40", "Englund Gambit: Charlick", "d2d4 e7e5 d4e5 d7d6" },
	{ "D00", "Queen's Pawn: Symmetrical", "d2d4 d7d5" },
	{ "D00", "Blackmar-Diemer Gambit", "d2d4 d7d5 e2e4" },
	{ "D00", "Blackmar-Diemer: Ryder Gambit", "d2d4 d7d5 e2e4 d5e4 b1c3 g8f6 f2f3 e4f3 d1f3" },
	{ "D01", "Richter-Veresov Attack", "d2d4 d7d5 b1c3 g8f6 c1g5" },
	{ "D01", "Jobava London System", "d2d4 d7d5 b1c3 g8f6 c1f4" },
	{ "D02", "London System", "d2d4 d7d5 g1f3 g8f6 c1f4" },
	{ "D02", "London System (Bf4)", "d2d4 d7d5 c1f4" },
	{ "D04", "Colle System", "d2d4 d7d5 g1f3 g8f6 e2e3" },
	{ "D00", "Stonewall Attack", "d2d4 d7d5 e2e3 g8f6 f1d3 c7c5 c2c3 b8c6 f2f4" },
	{ "D06", "Queen's Gambit", "d2d4 d7d5 c2c4" },
	{ "D07", "Queen's Gambit: Chigorin Defense", "d2d4 d7d5 c2c4 b8c6" },
	{ "D08", "Albin Countergambit", "d2d4 d7d5 c2c4 e7e5" },
	{ "D08", "Albin Countergambit: Lasker Trap Line", "d2d4 d7d5 c2c4 e7e5 d4e5 d5d4 e2e3" },
	{ "D10", "Slav Defense", "d2d4 d7d5 c2c4 c7c6" },
	{ "D10", "Slav: Diemer / Winawer Countergambit", "d2d4 d7d5 c2c4 c7c6 b1c3 e7e5" },
	{ "D15", "Slav: Geller Gambit", "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 d5c4 e2e4" },
	{ "D20", "Queen's Gambit Accepted", "d2d4 d7d5 c2c4 d5c4" },
	{ "D30", "Queen's Gambit Declined", "d2d4 d7d5 c2c4 e7e6" },
	{ "D31", "Semi-Slav: Marshall Gambit", "d2d4 d7d5 c2c4 c7c6 b1c3 e7e6 e2e4" },
	{ "D32", "Tarrasch Defense", "d2d4 d7d5 c2c4 e7e6 b1c3 c7c5" },
	{ "D32", "Tarrasch: Von Hennig-Schara Gambit", "d2d4 d7d5 c2c4 e7e6 b1c3 c7c5 c4d5 c5d4" },
	{ "D38", "QGD: Ragozin Defense", "d2d4 d7d5 c2c4 e7e6 g1f3 g8f6 b1c3 f8b4" },
	{ "D43", "Semi-Slav Defense", "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 e7e6" },
	{ "D44", "Semi-Slav: Anti-Moscow / Botvinnik", "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 e7e6 c1g5 d5c4" },
	{ "D52", "QGD: Cambridge Springs Defense", "d2d4 d7d5 c2c4 e7e6 b1c3 g8f6 c1g5 b8d7 e2e3 c7c6 g1f3 d8a5" },
	{ "A45", "Trompowsky Attack", "d2d4 g8f6 c1g5" },
	{ "A46", "Torre Attack", "d2d4 g8f6 g1f3 e7e6 c1g5" },
	{ "A50", "Maddigan / Black Knights Tango", "d2d4 g8f6 c2c4 b8c6" },
	{ "A51", "Budapest Gambit", "d2d4 g8f6 c2c4 e7e5" },
	{ "A51", "Budapest: Fajarowicz Variation", "d2d4 g8f6 c2c4 e7e5 d4e5 f6e4" },
	{ "A52", "Budapest: Adler / Rubinstein", "d2d4 g8f6 c2c4 e7e5 d4e5 f6g4" },
	{ "A53", "Old Indian Defense", "d2d4 g8f6 c2c4 d7d6" },
	{ "A56", "Benoni: Czech / Modern", "d2d4 g8f6 c2c4 c7c5" },
	{ "A57", "Benko Gambit", "d2d4 g8f6 c2c4 c7c5 d4d5 b7b5" },
	{ "A58", "Benko Gambit Accepted", "d2d4 g8f6 c2c4 c7c5 d4d5 b7b5 c4b5 a7a6 b5a6" },
	{ "A60", "Benoni Defense", "d2d4 g8f6 c2c4 c7c5 d4d5" },
	{ "A80", "Dutch Defense", "d2d4 f7f5" },
	{ "A82", "Dutch: Staunton Gambit", "d2d4 f7f5 e2e4" },
	{ "A83", "Dutch: Staunton Accepted", "d2d4 f7f5 e2e4 f5e4 b1c3 g8f6 c1g5" },
	{ "A84", "Dutch: Classical / Stonewall", "d2d4 f7f5 c2c4 e7e6" },
	{ "A87", "Dutch: Leningrad Variation", "d2d4 f7f5 c2c4 g8f6 g2g3 g7g6" },
	{ "E00", "Catalan Opening", "d2d4 g8f6 c2c4 e7e6 g2g3" },
	{ "E06", "Catalan: Closed Variation", "d2d4 g8f6 c2c4 e7e6 g2g3 d7d5 f1g2 f8e7 g1f3" },
	{ "E12", "Queen's Indian Defense", "d2d4 g8f6 c2c4 e7e6 g1f3 b7b6" },
	{ "E15", "Queen's Indian: Fianchetto", "d2d4 g8f6 c2c4 e7e6 g1f3 b7b6 g2g3" },
	{ "E20", "Nimzo-Indian Defense", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4" },
	{ "E24", "Nimzo-Indian: Samisch Variation", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 a2a3 b4c3 b2c3" },
	{ "E32", "Nimzo-Indian: Classical (Noa)", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 d1c2" },
	{ "E41", "Nimzo-Indian: Hubner / Rubinstein", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 e2e3" },
	{ "E60", "King's Indian Defense", "d2d4 g8f6 c2c4 g7g6" },
	{ "E80", "King's Indian: Samisch Variation", "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 f2f3" },
	{ "E90", "King's Indian: Classical", "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 g1f3" },
	{ "D70", "Grunfeld Defense", "d2d4 g8f6 c2c4 g7g6 b1c3 d7d5" },
	{ "D85", "Grunfeld: Exchange Variation", "d2d4 g8f6 c2c4 g7g6 b1c3 d7d5 c4d5 f6d5 e2e4" },

	-- =========================================================================
	-- Flank & Irregular Openings / Gambits (A00-A39)
	-- =========================================================================
	{ "A00", "Anderssen's Opening", "a2a3" },
	{ "A00", "Ware Opening", "a2a4" },
	{ "A00", "Polish Opening (Orangutan)", "b2b4" },
	{ "A00", "Polish: Outflank / Sokolsky Gambit", "b2b4 e7e5 c1b2 f8b4 b2e5" },
	{ "A00", "Saragossa Opening", "c2c3" },
	{ "A00", "Van't Kruijs Opening", "e2e3" },
	{ "A00", "Barnes Opening", "f2f3" },
	{ "A00", "Grob's Attack", "g2g4" },
	{ "A00", "Grob: Spike / Fritz Gambit", "g2g4 d7d5 f1g2 c8g4 c2c4" },
	{ "A00", "Benko's Opening", "g2g3" },
	{ "A00", "Sodium Attack (Durkin)", "b1a3" },
	{ "A00", "Dunst / Van Geet Opening", "b1c3" },
	{ "A01", "Nimzowitsch-Larsen Attack", "b2b3" },
	{ "A02", "Bird's Opening", "f2f4" },
	{ "A03", "Bird's Opening: From's Gambit", "f2f4 e7e5" },
	{ "A03", "Bird's Opening: From's Gambit Accepted", "f2f4 e7e5 f4e5 d7d6 e5d6 f8d6" },
	{ "A04", "Reti Opening", "g1f3" },
	{ "A06", "Tennison Gambit", "g1f3 d7d5 e2e4" },
	{ "A06", "Tennison Gambit: ICBM Trap Line", "g1f3 d7d5 e2e4 d5e4 f3g5 g8f6 d2d3" },
	{ "A09", "Reti Gambit", "g1f3 d7d5 c2c4" },
	{ "A10", "English Opening", "c2c4" },
	{ "A10", "English: Anglo-Dutch", "c2c4 f7f5" },
	{ "A13", "English: Agincourt Defense", "c2c4 e7e6" },
	{ "A20", "English: Reversed Sicilian", "c2c4 e7e5" },
	{ "A22", "English: Bremen / Carls-Bremen", "c2c4 e7e5 b1c3 g8f6" },
	{ "A30", "English: Symmetrical Variation", "c2c4 c7c5" },
}

local INDEX = nil

local function matchUCIQuick(pos, uci)
	local fromSq = (string.byte(uci, 1) - 97) + (tonumber(string.sub(uci, 2, 2)) - 1) * 8
	local toSq = (string.byte(uci, 3) - 97) + (tonumber(string.sub(uci, 4, 4)) - 1) * 8
	local promoCh = (#uci >= 5) and string.sub(uci, 5, 5) or nil
	local moves = Mv.legal(pos)
	for i = 1, #moves do
		local m = moves[i]
		if m.from == fromSq and m.to == toSq then
			if not promoCh then
				if m.promo == 0 then return m end
			else
				local pt = B.typeOf(m.promo)
				local want = (promoCh == "q" and 5) or (promoCh == "r" and 4) or (promoCh == "b" and 3) or 2
				if pt == want then return m end
			end
		end
	end
	return nil
end

local function ensureIndex()
	if INDEX then return INDEX end
	INDEX = {}
	local startPos = B.initialPosition()
	INDEX[prefixOf(startPos)] = { eco = "-", name = "Starting Position" }
	for i = 1, #RAW_LINES do
		local row = RAW_LINES[i]
		local p = B.initialPosition()
		local ok = true
		for uci in row[3]:gmatch("%S+") do
			local m = matchUCIQuick(p, uci)
			if not m then
				ok = false
				break
			end
			B.applyMove(p, m)
		end
		if ok then
			INDEX[prefixOf(p)] = { eco = row[1], name = row[2] }
		end
	end
	return INDEX
end

function M.count()
	return #RAW_LINES
end

function M.list()
	local out = {}
	for i = 1, #RAW_LINES do
		local row = RAW_LINES[i]
		local plies = 0
		for _ in row[3]:gmatch("%S+") do
			plies = plies + 1
		end
		out[i] = { eco = row[1], name = row[2], uciLine = row[3], plyCount = plies }
	end
	return out
end

function M.validateAll()
	local idx = ensureIndex()
	local invalid = {}
	for i = 1, #RAW_LINES do
		local row = RAW_LINES[i]
		local p = B.initialPosition()
		for uci in row[3]:gmatch("%S+") do
			local m = matchUCIQuick(p, uci)
			if not m then
				invalid[#invalid + 1] = string.format("%s (%s): illegal %s", row[1], row[2], uci)
				break
			end
			B.applyMove(p, m)
		end
	end
	return #invalid == 0, invalid, idx
end

function M.lookupPosition(pos)
	local idx = ensureIndex()
	return idx[prefixOf(pos)]
end

-- Walk the move list from startFEN/startpos and return the deepest recognized ECO opening.
function M.detect(moves, startFEN, limitPly)
	local idx = ensureIndex()
	local pos = startFEN and B.fromFEN(startFEN) or B.initialPosition()
	local hit0 = idx[prefixOf(pos)]
	local bestEco = hit0 and hit0.eco or "-"
	local bestName = hit0 and hit0.name or "Custom Position"
	local n = limitPly and math.min(limitPly, #moves) or #moves
	local bestPly = 0
	for i = 1, n do
		B.applyMove(pos, moves[i])
		local hit = idx[prefixOf(pos)]
		if hit then
			bestEco = hit.eco
			bestName = hit.name
			bestPly = i
		end
	end
	return { eco = bestEco, name = bestName, ply = n, matchedPly = bestPly }
end

M.RAW_LINES = RAW_LINES
return M
end

-- ==========================================================================
-- src.core.puzzles
-- ==========================================================================
__CHESS_MODULES["src.core.puzzles"] = function(require)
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
		fen = "4kr2/4pp2/8/6B1/8/8/8/3R2K1 w - - 0 1",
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
		title = "Diagonal Skewer on d5",
		theme = "Skewer",
		rating = 1260,
		fen = "r5k1/6pp/8/8/2B5/8/6PP/6K1 w - - 0 1",
		line = { "c4d5", "g8f8", "d5a8" },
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
		fen = "4k3/8/8/3q4/8/8/4N3/4R1K1 w - - 0 1",
		line = { "e2c3", "e8d7", "c3d5" },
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
		goal = "Promote & Win as White",
		fen = "4k3/8/8/4P3/4K3/8/8/8 w - - 0 1",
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
end

-- ==========================================================================
-- src.core.search
-- ==========================================================================
__CHESS_MODULES["src.core.search"] = function(require)
--!optimize 2
-- src/core/search.lua
-- Iterative-deepening PVS negamax with aspiration windows, lazy legality,
-- Static Exchange Evaluation (SEE), on-demand move ordering, quiescence with
-- SEE & delta pruning, Zobrist TT (with mate-distance normalization), repetition
-- detection, check extensions, null-move pruning, LMR, countermoves, PV
-- extraction, and cooperative os.clock() / task.wait() yielding every 2,500 nodes.
local B = require("src.core.board")
local Mv = require("src.core.moves")
local EV = require("src.core.evaluate")
local Zob = require("src.core.zobrist")

local tableCreate = table.create or function(n)
	return {}
end

local MATE, INF = 1000000, 2000000
local KNIGHT_D = B.KNIGHT_D
local BISHOP_D = B.BISHOP_D
local ROOK_D = B.ROOK_D
local KING_D = B.KING_D
local ALL_D = B.ALL_D
local PAWN_DF = { -1, 1 }

local function defaultYield()
	if type(task) == "table" and type(task.wait) == "function" then
		task.wait()
	end
end

local function moveKey(m)
	return m.from * 64 + m.to + m.promo * 4096
end

local function hasNonPawnMaterial(board, side)
	local minP, maxP = side * B.P_KNIGHT, side * B.P_QUEEN
	for s = 0, 63 do
		local p = board[s]
		if side == 1 then
			if p >= minP and p <= maxP then return true end
		else
			if p <= minP and p >= maxP then return true end
		end
	end
	return false
end

local function smallestAttacker(board, used, sq, side, VALUES)
	local f, r = sq % 8, (sq - (sq % 8)) / 8
	local pfwd = (side == 1) and 1 or -1
	local pawnP = side * B.P_PAWN
	for i = 1, 2 do
		local nf, nr = f + PAWN_DF[i], r - pfwd
		if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 then
			local idx = nr * 8 + nf
			if not used[idx] and board[idx] == pawnP then
				return idx, VALUES[B.P_PAWN]
			end
		end
	end

	local knightP = side * B.P_KNIGHT
	for i = 1, 8 do
		local d = KNIGHT_D[i]
		local nf, nr = f + d[1], r + d[2]
		if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 then
			local idx = nr * 8 + nf
			if not used[idx] and board[idx] == knightP then
				return idx, VALUES[B.P_KNIGHT]
			end
		end
	end

	local bishopP = side * B.P_BISHOP
	for i = 1, 4 do
		local d = BISHOP_D[i]
		local nf, nr = f + d[1], r + d[2]
		while nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 do
			local idx = nr * 8 + nf
			if not used[idx] then
				local p = board[idx]
				if p ~= 0 then
					if p == bishopP then return idx, VALUES[B.P_BISHOP] end
					break
				end
			end
			nf = nf + d[1]
			nr = nr + d[2]
		end
	end

	local rookP = side * B.P_ROOK
	for i = 1, 4 do
		local d = ROOK_D[i]
		local nf, nr = f + d[1], r + d[2]
		while nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 do
			local idx = nr * 8 + nf
			if not used[idx] then
				local p = board[idx]
				if p ~= 0 then
					if p == rookP then return idx, VALUES[B.P_ROOK] end
					break
				end
			end
			nf = nf + d[1]
			nr = nr + d[2]
		end
	end

	local queenP = side * B.P_QUEEN
	for i = 1, 8 do
		local d = ALL_D[i]
		local nf, nr = f + d[1], r + d[2]
		while nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 do
			local idx = nr * 8 + nf
			if not used[idx] then
				local p = board[idx]
				if p ~= 0 then
					if p == queenP then return idx, VALUES[B.P_QUEEN] end
					break
				end
			end
			nf = nf + d[1]
			nr = nr + d[2]
		end
	end

	local kingP = side * B.P_KING
	for i = 1, 8 do
		local d = KING_D[i]
		local nf, nr = f + d[1], r + d[2]
		if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7 then
			local idx = nr * 8 + nf
			if not used[idx] and board[idx] == kingP then
				return idx, 20000
			end
		end
	end
	return nil, nil
end

local function seeCapture(board, m, VALUES)
	local used = {}
	used[m.from] = true
	if m.flag == "e" then used[m.capSq] = true end

	local gain = {}
	local capVal = (m.cap ~= 0) and (VALUES[B.typeOf(m.cap)] or 100) or 0
	local pieceVal
	if m.promo ~= 0 then
		local pv = VALUES[B.typeOf(m.promo)] or 900
		gain[1] = capVal + pv - (VALUES[B.P_PAWN] or 100)
		pieceVal = pv
	else
		gain[1] = capVal
		local pt = B.typeOf(m.piece)
		pieceVal = (pt == B.P_KING) and 20000 or (VALUES[pt] or 100)
	end

	local d = 1
	local curSide = -B.colorOf(m.piece)
	local toSq = m.to
	while d < 24 do
		local attSq, attVal = smallestAttacker(board, used, toSq, curSide, VALUES)
		if not attSq then break end
		d = d + 1
		gain[d] = pieceVal - gain[d - 1]
		if math.max(-gain[d - 1], gain[d]) < 0 then
			break
		end
		used[attSq] = true
		pieceVal = attVal
		curSide = -curSide
	end

	for i = d - 1, 1, -1 do
		gain[i] = -math.max(-gain[i], gain[i + 1])
	end
	return gain[1]
end

local function genCaptures(pos, side)
	local all = Mv.pseudo(pos, side)
	local caps = tableCreate(16)
	for i = 1, #all do
		local m = all[i]
		if m.cap ~= 0 or m.promo ~= 0 then
			caps[#caps + 1] = m
		end
	end
	return caps
end

local function scoreMoves(moves, ttKey, ply, killers, history, counterMoveKey, board, VALUES, skipSEE)
	local kt = killers[ply]
	local k1 = kt and kt[1] or -1
	local k2 = kt and kt[2] or -1
	for i = 1, #moves do
		local m = moves[i]
		local mk = moveKey(m)
		local s
		if mk == ttKey then
			s = 2000000
		elseif m.cap ~= 0 or m.promo ~= 0 then
			local victim = (m.cap ~= 0) and (VALUES[B.typeOf(m.cap)] or 0) or 0
			local att = VALUES[B.typeOf(m.piece)] or 0
			local promoVal = (m.promo ~= 0) and (VALUES[B.typeOf(m.promo)] or 0) or 0
			local seeVal
			if skipSEE then
				seeVal = 0
			elseif victim >= att and m.promo == 0 then
				seeVal = victim - att
			else
				seeVal = seeCapture(board, m, VALUES)
			end
			m._see = seeVal
			if seeVal >= 0 then
				s = 1000000 + victim * 16 - att + promoVal
			else
				s = -100000 + seeVal + promoVal
			end
		elseif mk == k1 then
			s = 900000
		elseif mk == k2 then
			s = 890000
		elseif mk == counterMoveKey then
			s = 850000
		else
			local hp = history[m.piece]
			s = hp and hp[m.to] or 0
		end
		m.score = s
	end
end

local function pickNextMove(moves, idx)
	local bestIdx = idx
	local bestScore = moves[idx].score
	local n = #moves
	for j = idx + 1, n do
		local sc = moves[j].score
		if sc > bestScore then
			bestScore = sc
			bestIdx = j
		end
	end
	if bestIdx ~= idx then
		moves[idx], moves[bestIdx] = moves[bestIdx], moves[idx]
	end
	return moves[idx]
end

local function scoreToTT(val, ply)
	if val >= MATE - 500 then return val + ply end
	if val <= -MATE + 500 then return val - ply end
	return val
end

local function scoreFromTT(val, ply)
	if val >= MATE - 500 then return val - ply end
	if val <= -MATE + 500 then return val + ply end
	return val
end

local function extractPV(pos, tt, mask, rootMove, maxLen)
	local pv = {}
	if not rootMove then return pv end
	local clonePos = B.clone(pos)
	local seen = {}
	local cur = rootMove
	for _ = 1, (maxLen or 8) do
		if not cur then break end
		local hid = Zob.id(clonePos.key)
		if seen[hid] then break end
		seen[hid] = true
		pv[#pv + 1] = cur
		B.applyMove(clonePos, cur)
		local entry = tt[Zob.index(clonePos.key, mask)]
		if entry and Zob.equal(entry.key, clonePos.key) then
			cur = entry.move
		else
			cur = nil
		end
	end
	return pv
end

local function search(pos, opts)
	opts = opts or {}
	local timeLimit = opts.timeLimit or 1.0
	local maxDepth = opts.maxDepth or 6
	local maxNodes = opts.maxNodes
	local excludeKey = opts.excludeMoveKey
	local yieldFn = opts.yield or defaultYield
	local getTime = opts.clock or os.clock
	local weights = opts.weights
	local VALUES = (weights and weights.values) or EV.DEFAULT.values
	local TT_SIZE = opts.ttSize or 65536
	local mask = TT_SIZE - 1
	local yieldEvery = opts.yieldEvery or 2500
	local frameBudget = opts.frameBudget
	if frameBudget == nil then frameBudget = 0.015 end
	local repCounts = opts.repCounts
	local enableNMP = (opts.nullMove ~= false)
	local enableLMR = (opts.lmr ~= false)
	local noise = (opts.exact == true) and 0 or (opts.noise or 0)
	local multiPv = (opts.multiPv and opts.multiPv > 1) and opts.multiPv or ((noise > 0) and 4 or 1)
	local maxDrop = opts.maxDrop or (noise * 2)
	local rngFn = opts.rng or math.random

	local now0 = getTime()
	local ctx = {
		tt = {},
		killers = {},
		history = {},
		counters = {},
		pathIds = {},
		nodes = 0,
		hasRootBest = false,
		timeUp = false,
		start = now0,
		lastYield = now0,
		timeLimit = timeLimit,
		mask = mask,
	}

	local function isRepetition(ply, hid)
		if repCounts and (repCounts[hid] or 0) >= 2 then
			return true
		end
		for p = ply - 2, 0, -2 do
			if ctx.pathIds[p] == hid then
				return true
			end
		end
		return false
	end

	local function maybeYield()
		ctx.nodes = ctx.nodes + 1
		if maxNodes and ctx.hasRootBest and ctx.nodes >= maxNodes then
			ctx.timeUp = true
			return
		end
		if (ctx.nodes % yieldEvery) == 0 then
			local now = getTime()
			if (now - ctx.start) >= ctx.timeLimit then
				ctx.timeUp = true
				return
			end
			if (now - ctx.lastYield) >= frameBudget then
				ctx.lastYield = now
				yieldFn()
			end
		end
	end

	local function quiesce(alpha, beta, ply)
		maybeYield()
		if ctx.timeUp then return alpha end
		local myKing = B.findKing(pos.board, pos.side)
		local inCheck = B.isSquareAttacked(pos.board, myKing, -pos.side)
		local stand = nil
		if not inCheck then
			stand = (pos.side == 1) and EV.evaluate(pos, weights) or -EV.evaluate(pos, weights)
			if stand >= beta then return beta end
			if stand > alpha then alpha = stand end
		end
		local moves = genCaptures(pos, pos.side)
		if inCheck then
			moves = Mv.pseudo(pos, pos.side)
		end
		if #moves == 0 then
			return inCheck and (-MATE + ply) or alpha
		end
		scoreMoves(moves, -1, ply, ctx.killers, ctx.history, -1, pos.board, VALUES, inCheck)

		local legalSeen = 0
		local nMoves = #moves
		for i = 1, nMoves do
			local m = pickNextMove(moves, i)
			if not inCheck then
				-- Prune clearly losing captures in quiescence (unless promotion).
				if m.promo == 0 and m._see ~= nil and m._see < 0 then
					-- Since moves are sorted by SEE/score, break or continue past bad captures.
				else
					local gain = (m.cap ~= 0 and (VALUES[B.typeOf(m.cap)] or 0) or 0)
						+ (m.promo ~= 0 and (VALUES[B.typeOf(m.promo)] or 0) or 0)
					-- Delta pruning
					if stand + gain + 200 >= alpha then
						local prev = B.applyMove(pos, m)
						local moverSide = -pos.side
						local ksq = (B.typeOf(m.piece) == B.P_KING) and m.to or myKing
						if not B.isSquareAttacked(pos.board, ksq, pos.side) then
							legalSeen = legalSeen + 1
							local sc = -quiesce(-beta, -alpha, ply + 1)
							B.unmake(pos, m, prev)
							if ctx.timeUp then return alpha end
							if sc >= beta then return beta end
							if sc > alpha then alpha = sc end
						else
							B.unmake(pos, m, prev)
						end
					end
				end
			else
				local prev = B.applyMove(pos, m)
				local ksq = (B.typeOf(m.piece) == B.P_KING) and m.to or myKing
				if not B.isSquareAttacked(pos.board, ksq, pos.side) then
					legalSeen = legalSeen + 1
					local sc = -quiesce(-beta, -alpha, ply + 1)
					B.unmake(pos, m, prev)
					if ctx.timeUp then return alpha end
					if sc >= beta then return beta end
					if sc > alpha then alpha = sc end
				else
					B.unmake(pos, m, prev)
				end
			end
		end
		if inCheck and legalSeen == 0 then
			return -MATE + ply
		end
		return alpha
	end

	local function negamax(depth, alpha, beta, ply, allowNull, prevMoveKey)
		maybeYield()
		if ctx.timeUp then return alpha end
		if pos.halfmove >= 100 then return 0 end

		local key = pos.key
		local hid = Zob.id(key)
		if ply > 0 and isRepetition(ply, hid) then
			return 0
		end
		ctx.pathIds[ply] = hid

		local idx = Zob.index(key, ctx.mask)
		local entry = ctx.tt[idx]
		local ttMove = nil
		if entry and Zob.equal(entry.key, key) then
			ttMove = entry.move
			if entry.depth >= depth then
				local ttVal = scoreFromTT(entry.value, ply)
				if entry.flag == 0 then return ttVal end
				if entry.flag == 1 and ttVal > alpha then alpha = ttVal end
				if entry.flag == 2 and ttVal < beta then beta = ttVal end
				if alpha >= beta then return ttVal end
			end
		end

		if depth <= 0 then
			return quiesce(alpha, beta, ply)
		end

		local myKing = B.findKing(pos.board, pos.side)
		local inCheck = B.isSquareAttacked(pos.board, myKing, -pos.side)
		local ext = (inCheck and ply < maxDepth + 6) and 1 or 0
		local isPV = (beta - alpha) > 1
		local staticEval = nil

		-- Static evaluation pruning (Reverse Futility + Razoring) on shallow non-PV quiet nodes
		if depth <= 2 and not isPV and not inCheck and alpha > -MATE + 500 and beta < MATE - 500 then
			staticEval = (pos.side == 1) and EV.evaluate(pos, weights) or -EV.evaluate(pos, weights)
			if staticEval - 145 * depth >= beta and hasNonPawnMaterial(pos.board, pos.side) then
				return staticEval - 145 * depth
			end
			if depth == 1 and staticEval + 220 <= alpha then
				return quiesce(alpha, beta, ply)
			end
		end

		-- Null-move pruning (skip when in check, PV node, or pawn-only endgame)
		if enableNMP and allowNull and not isPV and ply > 0 and depth >= 3 and not inCheck
			and beta < MATE - 500 and beta > -MATE + 500
			and hasNonPawnMaterial(pos.board, pos.side) then
			local prevEp = pos.ep
			pos.ep = -1
			if prevEp ~= -1 then Zob.xorEp(pos.key, prevEp % 8) end
			pos.side = -pos.side
			Zob.xorSide(pos.key)

			local R = (depth >= 6) and 3 or 2
			local nsc = -negamax(depth - 1 - R, -beta, -beta + 1, ply + 1, false, -1)

			Zob.xorSide(pos.key)
			pos.side = -pos.side
			pos.ep = prevEp
			if prevEp ~= -1 then Zob.xorEp(pos.key, prevEp % 8) end

			if ctx.timeUp then return alpha end
			if nsc >= beta then return beta end
		end

		local moves = Mv.pseudo(pos, pos.side)
		local counterKey = prevMoveKey and ctx.counters[prevMoveKey] or -1
		scoreMoves(moves, ttMove and moveKey(ttMove) or -1, ply, ctx.killers, ctx.history, counterKey or -1, pos.board, VALUES, false)

		local best, alphaOrig, bestMove = -INF, alpha, nil
		local legalSeen = 0
		local nMoves = #moves
		local nextDepth = depth - 1 + ext

		for i = 1, nMoves do
			local m = pickNextMove(moves, i)
			local prev = B.applyMove(pos, m)
			local ksq = (B.typeOf(m.piece) == B.P_KING) and m.to or myKing
			if not B.isSquareAttacked(pos.board, ksq, pos.side) then
				legalSeen = legalSeen + 1
				local curKey = moveKey(m)
				local sc = nil
				local givesCheck = nil
				local pruned = false

				-- Depth <= 2 quiet futility & late move count pruning (skip checking/tactical/first moves)
				if depth <= 2 and not isPV and not inCheck and legalSeen > 1
					and m.cap == 0 and m.promo == 0 and best > -MATE + 500 then
					local lmpLimit = 5 + depth * 5
					local futile = staticEval and (staticEval + 165 * depth <= alpha)
					if futile or legalSeen > lmpLimit then
						givesCheck = B.isSquareAttacked(pos.board, B.findKing(pos.board, pos.side), -pos.side)
						if not givesCheck then
							pruned = true
						end
					end
				end

				if pruned then
					B.unmake(pos, m, prev)
				else
					if legalSeen == 1 then
						sc = -negamax(nextDepth, -beta, -alpha, ply + 1, true, curKey)
					else
						local didReduced = false
						if enableLMR and legalSeen > 3 and depth >= 3 and not inCheck and m.cap == 0 and m.promo == 0 then
							if givesCheck == nil then
								givesCheck = B.isSquareAttacked(pos.board, B.findKing(pos.board, pos.side), -pos.side)
							end
							if not givesCheck then
								local red = (depth >= 6 and legalSeen >= 8) and 2 or 1
								sc = -negamax(math.max(0, nextDepth - red), -alpha - 1, -alpha, ply + 1, true, curKey)
								didReduced = true
							end
						end
						if not didReduced then
							sc = -negamax(nextDepth, -alpha - 1, -alpha, ply + 1, true, curKey)
						end
						if sc > alpha and sc < beta and not ctx.timeUp then
							sc = -negamax(nextDepth, -beta, -alpha, ply + 1, true, curKey)
						end
					end

					B.unmake(pos, m, prev)

					if ctx.timeUp then return alpha end
					if sc > best then
						best = sc
						bestMove = m
					end
					if sc > alpha then alpha = sc end
					if alpha >= beta then
						if m.cap == 0 and m.promo == 0 then
							local kt = ctx.killers[ply]
							ctx.killers[ply] = { curKey, kt and kt[1] or -1 }
							if prevMoveKey and prevMoveKey ~= -1 then
								ctx.counters[prevMoveKey] = curKey
							end
							local hp = ctx.history[m.piece]
							if not hp then
								hp = {}
								ctx.history[m.piece] = hp
							end
							hp[m.to] = math.min(600000, (hp[m.to] or 0) + depth * depth)
						end
						break
					end
				end
			else
				B.unmake(pos, m, prev)
			end
		end

		if legalSeen == 0 then
			return inCheck and (-MATE + ply) or 0
		end

		local flag = (best <= alphaOrig) and 2 or (best >= beta and 1 or 0)
		if not entry or not Zob.equal(entry.key, key) or depth >= entry.depth or flag == 0 then
			ctx.tt[idx] = {
				key = { lo = key.lo, hi = key.hi },
				depth = depth,
				flag = flag,
				value = scoreToTT(best, ply),
				move = bestMove,
			}
		end
		return best
	end

	local first = Mv.legal(pos)
	if excludeKey then
		local filtered = {}
		for i = 1, #first do
			if moveKey(first[i]) ~= excludeKey then
				filtered[#filtered + 1] = first[i]
			end
		end
		first = filtered
	end
	if #first == 0 then
		local inCheck = B.isSquareAttacked(pos.board, B.findKing(pos.board, pos.side), -pos.side)
		return nil, inCheck and -MATE or 0, 0, 0, {}
	end
	if #first == 1 and not excludeKey and not opts.exact then
		return first[1], (pos.side == 1) and EV.evaluate(pos, weights) or -EV.evaluate(pos, weights), 1, 1, { first[1] }
	end

	ctx.pathIds[0] = Zob.id(pos.key)
	local bestMove, bestScore, depthReached = first[1], 0, 0
	local bestCands = nil

	for depth = 1, maxDepth do
		if ctx.timeUp then break end
		if depth >= 3 and (getTime() - ctx.start) >= timeLimit * 0.68 then
			break
		end

		local moves = Mv.legal(pos)
		if excludeKey then
			local filtered = {}
			for i = 1, #moves do
				if moveKey(moves[i]) ~= excludeKey then
					filtered[#filtered + 1] = moves[i]
				end
			end
			moves = filtered
		end
		if #moves == 0 then break end
		scoreMoves(moves, bestMove and moveKey(bestMove) or -1, 0, ctx.killers, ctx.history, -1, pos.board, VALUES, false)
		local nRoot = #moves

		local isLastDepth = (depth == maxDepth)
		local kMax = (multiPv > 1 and (isLastDepth or noise == 0 or depth >= math.min(maxDepth, 2))) and math.min(multiPv, nRoot) or 1
		local localCands = {}

		for k = 1, kMax do
			if ctx.timeUp then break end
			local winA, winB = -INF, INF
			if k == 1 and depth >= 4 and bestScore > -MATE + 500 and bestScore < MATE - 500 then
				winA = bestScore - 55
				winB = bestScore + 55
			end

			local iterDone = false
			local bestVal, localBest, localBestIdx = -INF, nil, k
			while not iterDone and not ctx.timeUp do
				bestVal, localBest, localBestIdx = -INF, nil, k
				local a, b = winA, winB
				for i = k, nRoot do
					local m = pickNextMove(moves, i)
					local prev = B.applyMove(pos, m)
					local sc
					if i == k then
						sc = -negamax(depth - 1, -b, -a, 1, true, moveKey(m))
					else
						sc = -negamax(depth - 1, -a - 1, -a, 1, true, moveKey(m))
						if sc > a and sc < b and not ctx.timeUp then
							sc = -negamax(depth - 1, -b, -a, 1, true, moveKey(m))
						end
					end
					B.unmake(pos, m, prev)
					if ctx.timeUp then break end
					if sc > bestVal then
						bestVal = sc
						localBest = m
						localBestIdx = i
					end
					if sc > a then a = sc end
				end
				if ctx.timeUp then break end
				if bestVal <= winA and winA > -INF then
					winA = -INF
				elseif bestVal >= winB and winB < INF then
					winB = INF
				else
					iterDone = true
				end
			end

			if ctx.timeUp or not localBest then break end
			if localBestIdx ~= k then
				moves[k], moves[localBestIdx] = moves[localBestIdx], moves[k]
			end
			localCands[k] = { move = localBest, score = bestVal }
			if k == 1 then
				bestMove, bestScore, depthReached = localBest, bestVal, depth
				ctx.hasRootBest = true
			end
		end

		if kMax > 1 and #localCands >= 1 and not ctx.timeUp then
			bestCands = localCands
		end

		if bestScore >= MATE - 100 or bestScore <= -MATE + 100 then
			break
		end
	end

	if noise > 0 and bestCands and #bestCands > 1 then
		local topScore = bestCands[1].score
		if topScore < MATE - 4 then
			local pool, wts = {}, {}
			local wSum = 0
			for i = 1, #bestCands do
				local c = bestCands[i]
				local safeFromMate = (topScore <= -MATE + 500) or (c.score > -MATE + 500)
				if safeFromMate and (topScore - c.score) <= maxDrop then
					local wt = math.exp(math.max(-20, (c.score - topScore) / noise))
					pool[#pool + 1] = c
					wts[#wts + 1] = wt
					wSum = wSum + wt
				end
			end
			if #pool > 1 and wSum > 0 then
				local r = rngFn() * wSum
				local acc = 0
				local picked = pool[1]
				for i = 1, #pool do
					acc = acc + wts[i]
					if r <= acc then
						picked = pool[i]
						break
					end
				end
				bestMove, bestScore = picked.move, picked.score
			end
		end
	end

	local pv = extractPV(pos, ctx.tt, ctx.mask, bestMove, 8)
	return bestMove, bestScore, ctx.nodes, depthReached, pv, bestCands
end

local M = {}
M.search = search
M.seeCapture = seeCapture
M.moveKey = moveKey
M.genCaptures = genCaptures
M.orderMoves = scoreMoves
M.MATE = MATE
return M
end

-- ==========================================================================
-- src.core.zobrist
-- ==========================================================================
__CHESS_MODULES["src.core.zobrist"] = function(require)
--!optimize 2
-- src/core/zobrist.lua
-- Zobrist hashing using bit32 pairs: every key is two 32-bit unsigned ints
-- {lo, hi}. Keys are combined by XORing the lo and hi halves independently
-- so keys never lose bits to Luau's 53-bit double mantissa.
local bit = require("src.core.bit32")
local tableCreate = table.create or function(n, v)
	local t = {}
	if v ~= nil then
		for i = 1, n do t[i] = v end
	end
	return t
end

-- Deterministic xorshift32 PRNG so keys are identical across runs and bundles.
local state = 0x9E3779B9
local function rnd32()
	state = bit.bxor(state, bit.lshift(state, 13))
	state = bit.bxor(state, bit.rshift(state, 17))
	state = bit.bxor(state, bit.lshift(state, 5))
	return state
end

local function pair()
	return { lo = rnd32(), hi = rnd32() }
end

local Z = {}
Z.piece = {}
for p = -6, -1 do
	local row = tableCreate(64)
	for s = 0, 63 do row[s] = pair() end
	Z.piece[p] = row
end
for p = 1, 6 do
	local row = tableCreate(64)
	for s = 0, 63 do row[s] = pair() end
	Z.piece[p] = row
end

Z.castling = { pair(), pair(), pair(), pair() } -- WK, WQ, BK, BQ (bits 1,2,4,8)
Z.ep = tableCreate(8)
for i = 0, 7 do Z.ep[i] = pair() end
Z.side = pair()

local M = {}

function M.empty()
	return { lo = 0, hi = 0 }
end

local function xor(key, p)
	key.lo = bit.bxor(key.lo, p.lo)
	key.hi = bit.bxor(key.hi, p.hi)
end
M.xor = xor

function M.xorPiece(key, piece, sq) xor(key, Z.piece[piece][sq]) end
function M.xorCastling(key, bitIndex) xor(key, Z.castling[bitIndex]) end
function M.xorEp(key, file) xor(key, Z.ep[file]) end
function M.xorSide(key) xor(key, Z.side) end

-- Build a key from scratch for a position descriptor.
function M.compute(board, side, castling, ep)
	local key = M.empty()
	for s = 0, 63 do
		local p = board[s]
		if p ~= 0 then xor(key, Z.piece[p][s]) end
	end
	if castling and castling ~= 0 then
		for i = 0, 3 do
			if bit.band(castling, bit.lshift(1, i)) ~= 0 then
				xor(key, Z.castling[i + 1])
			end
		end
	end
	if ep and ep ~= -1 then xor(key, Z.ep[ep % 8]) end
	if side == -1 then xor(key, Z.side) end
	return key
end

-- 32-bit masked table index into a transposition table (power-of-two mask).
function M.index(key, mask)
	return bit.band(bit.bxor(key.lo, key.hi), mask)
end

function M.equal(a, b)
	return a.lo == b.lo and a.hi == b.hi
end

function M.id(key)
	return string.format("%08x%08x", key.lo, key.hi)
end

return M
end

-- ==========================================================================
-- src.net.relay
-- ==========================================================================
__CHESS_MODULES["src.net.relay"] = function(require)
--!optimize 2
-- src/net/relay.lua
-- Optional 2-player relay adapter (sendMove / pollMove) supporting:
--   1. HTTP relay (executor request()/http_request()/syn.request or HttpService)
--   2. Local file relay ("file://<room>" via writefile/readfile for same-device 2P)
--   3. Custom injected transport functions for standalone tests
local Storage = require("src.storage.storage")

local M = {}

local function sanitizeName(s, fallback)
	local clean = tostring(s or ""):gsub("[^%w%-%_]", "")
	if clean == "" then return fallback or "default" end
	return clean
end

local function resolveHttpTransport(customHttp)
	if type(customHttp) == "function" then
		return customHttp
	end

	-- Executor HTTP functions (syn.request / request / http_request).
	local reqFn = rawget(_G, "request") or rawget(_G, "http_request")
	if not reqFn and type(getgenv) == "function" then
		local ok, g = pcall(getgenv)
		if ok and type(g) == "table" then
			reqFn = g.request or g.http_request or (type(g.syn) == "table" and g.syn.request)
		end
	end
	if type(reqFn) == "function" then
		return function(req)
			local ok, res = pcall(reqFn, {
				Url = req.url,
				Method = req.method or "GET",
				Headers = req.headers or { ["Content-Type"] = "application/json" },
				Body = req.body,
			})
			if not ok or type(res) ~= "table" then
				return false, 0, tostring(res)
			end
			local code = res.StatusCode or res.status or 200
			return code >= 200 and code < 300, code, res.Body or res.body or ""
		end
	end

	-- Standard Roblox HttpService fallback (requires HttpEnabled on server or Studio).
	if type(game) == "userdata" or type(game) == "table" then
		local ok, http = pcall(function() return game:GetService("HttpService") end)
		if ok and http then
			return function(req)
				local okReq, res = pcall(function()
					return http:RequestAsync({
						Url = req.url,
						Method = req.method or "GET",
						Headers = req.headers or { ["Content-Type"] = "application/json" },
						Body = req.body,
					})
				end)
				if not okReq or not res then
					return false, 0, tostring(res)
				end
				return res.Success, res.StatusCode, res.Body
			end
		end
	end

	return nil
end

function M.create(opts)
	opts = opts or {}
	local baseUrl = (opts.baseUrl or ""):gsub("/+$", "")
	local roomId = sanitizeName(opts.roomId, "default")
	local playerId = tostring(opts.playerId or "player1")
	local fileDir = (opts.fileDir or "chess-rblx/relay"):gsub("/+$", "")
	local fs = opts.fs or Storage.createFS({ env = opts.env, useLuaIO = opts.useLuaIO, memoryStore = opts.memoryStore })
	local customTransport = (type(opts.transport) == "function") and opts.transport or nil
	local httpTransport = resolveHttpTransport(customTransport)

	local adapter = {
		enabled = false,
		mode = "none",
		baseUrl = baseUrl,
		roomId = roomId,
		playerId = playerId,
		lastPly = 0,
		fs = fs,
	}

	local function refreshMode()
		local isFileMode = (opts.transport == "file") or (baseUrl:sub(1, 7) == "file://")
		if isFileMode then
			local urlRoom = baseUrl:sub(8):gsub("^/+", "")
			if urlRoom ~= "" then
				roomId = sanitizeName(urlRoom, roomId)
				adapter.roomId = roomId
			end
			adapter.mode = "file"
			adapter.enabled = (fs ~= nil)
		elseif baseUrl ~= "" and httpTransport ~= nil then
			adapter.mode = "http"
			adapter.enabled = true
		else
			adapter.mode = "none"
			adapter.enabled = false
		end
	end
	refreshMode()

	local function roomFilePath()
		return fileDir .. "/" .. sanitizeName(roomId, "default") .. ".json"
	end

	function adapter.configure(cfg)
		if cfg.baseUrl ~= nil then baseUrl = (cfg.baseUrl):gsub("/+$", ""); adapter.baseUrl = baseUrl end
		if cfg.roomId ~= nil then roomId = sanitizeName(cfg.roomId, "default"); adapter.roomId = roomId end
		if cfg.playerId ~= nil then playerId = tostring(cfg.playerId); adapter.playerId = playerId end
		if cfg.transport ~= nil then
			opts.transport = cfg.transport
			if type(cfg.transport) == "function" then
				httpTransport = cfg.transport
			elseif cfg.transport ~= "file" then
				httpTransport = resolveHttpTransport(nil)
			end
		end
		refreshMode()
	end

	function adapter.reset()
		adapter.lastPly = 0
		if not adapter.enabled then return false end
		if adapter.mode == "file" then
			return fs.writeText(roomFilePath(), Storage.encodeJSON({ roomId = roomId, moves = {} }))
		end
		return true
	end

	function adapter.sendMove(payload)
		if not adapter.enabled then
			return false, "relay not configured"
		end
		local record = {
			roomId = roomId,
			playerId = playerId,
			ply = payload.ply or 0,
			uci = payload.uci or "",
			san = payload.san or "",
			fen = payload.fen or "",
		}
		if adapter.mode == "file" then
			local path = roomFilePath()
			local state = { roomId = roomId, moves = {} }
			local existing = fs.readText(path)
			if existing then
				local parsed = Storage.decodeJSON(existing)
				if type(parsed) == "table" and type(parsed.moves) == "table" then
					state.moves = parsed.moves
				end
			end
			local replaced = false
			for i = 1, #state.moves do
				if state.moves[i].ply == record.ply and state.moves[i].playerId == record.playerId then
					state.moves[i] = record
					replaced = true
					break
				end
			end
			if not replaced then
				state.moves[#state.moves + 1] = record
			end
			local ok, err = fs.writeText(path, Storage.encodeJSON(state))
			if ok and record.ply > adapter.lastPly then
				adapter.lastPly = record.ply
			end
			return ok, err
		end

		local body = Storage.encodeJSON(record)
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/rooms/" .. roomId .. "/moves",
			method = "POST",
			headers = { ["Content-Type"] = "application/json" },
			body = body,
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		if payload.ply and payload.ply > adapter.lastPly then
			adapter.lastPly = payload.ply
		end
		local decoded = Storage.decodeJSON(resBody)
		return true, decoded or resBody
	end

	function adapter.pollMove(afterPly)
		if not adapter.enabled then
			return nil, "relay not configured"
		end
		local since = afterPly or adapter.lastPly

		if adapter.mode == "file" then
			local raw = fs.readText(roomFilePath())
			if not raw then return nil end
			local data = Storage.decodeJSON(raw)
			if type(data) ~= "table" or type(data.moves) ~= "table" then return nil end
			for i = 1, #data.moves do
				local mv = data.moves[i]
				if mv.ply and mv.ply > since and (not mv.playerId or mv.playerId ~= playerId) then
					if mv.ply > adapter.lastPly then adapter.lastPly = mv.ply end
					return mv
				end
			end
			return nil
		end

		local url = string.format("%s/rooms/%s/moves?after=%d&player=%s", baseUrl, roomId, since, playerId)
		local ok, status, resBody = httpTransport({
			url = url,
			method = "GET",
			headers = { ["Accept"] = "application/json" },
		})
		if not ok then
			return nil, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		local data, err = Storage.decodeJSON(resBody)
		if not data then
			return nil, err or "invalid JSON"
		end
		if type(data) == "table" and data.uci and (not data.ply or data.ply > since) then
			if data.playerId and data.playerId == playerId then
				return nil
			end
			if data.ply then adapter.lastPly = data.ply end
			return data
		end
		if type(data) == "table" and type(data.moves) == "table" and #data.moves > 0 then
			for i = 1, #data.moves do
				local mv = data.moves[i]
				if (not mv.ply or mv.ply > since) and (not mv.playerId or mv.playerId ~= playerId) then
					if mv.ply then adapter.lastPly = mv.ply end
					return mv
				end
			end
		end
		return nil
	end

	return adapter
end

return M
end

-- ==========================================================================
-- src.storage.storage
-- ==========================================================================
__CHESS_MODULES["src.storage.storage"] = function(require)
--!optimize 2
-- src/storage/storage.lua
-- Optional encrypted/local persistence vault for PGN history & settings, plus
-- general executor writefile/readfile/isfile/makefolder helpers for .pgn/.fen
-- exports and local file relay transport.
local bit = require("src.core.bit32")

local M = {}

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_REV = {}
for i = 1, 64 do
	B64_REV[string.sub(B64, i, i)] = i - 1
end

local function lookupGlobal(name, envOverride)
	if type(envOverride) == "table" and envOverride[name] ~= nil then
		return envOverride[name]
	end
	local v = rawget(_G, name)
	if v ~= nil then return v end
	if type(getgenv) == "function" then
		local ok, g = pcall(getgenv)
		if ok and type(g) == "table" and g[name] ~= nil then
			return g[name]
		end
	end
	return nil
end

local function b64Encode(data)
	local out = {}
	local len = #data
	for i = 1, len, 3 do
		local b1 = string.byte(data, i)
		local b2 = string.byte(data, i + 1)
		local b3 = string.byte(data, i + 2)
		local n = b1 * 65536 + (b2 or 0) * 256 + (b3 or 0)
		local c1 = bit.band(bit.rshift(n, 18), 63) + 1
		local c2 = bit.band(bit.rshift(n, 12), 63) + 1
		local c3 = bit.band(bit.rshift(n, 6), 63) + 1
		local c4 = bit.band(n, 63) + 1
		out[#out + 1] = string.sub(B64, c1, c1)
		out[#out + 1] = string.sub(B64, c2, c2)
		out[#out + 1] = b2 and string.sub(B64, c3, c3) or "="
		out[#out + 1] = b3 and string.sub(B64, c4, c4) or "="
	end
	return table.concat(out)
end

local function b64Decode(str)
	str = str:gsub("[^%w%+/=]", "")
	local out = {}
	for i = 1, #str, 4 do
		local c1 = B64_REV[string.sub(str, i, i)]
		local c2 = B64_REV[string.sub(str, i + 1, i + 1)]
		if not c1 or not c2 then break end
		local ch3 = string.sub(str, i + 2, i + 2)
		local ch4 = string.sub(str, i + 3, i + 3)
		local c3 = B64_REV[ch3] or 0
		local c4 = B64_REV[ch4] or 0
		local n = c1 * 262144 + c2 * 4096 + c3 * 64 + c4
		out[#out + 1] = string.char(bit.band(bit.rshift(n, 16), 255))
		if ch3 ~= "=" then
			out[#out + 1] = string.char(bit.band(bit.rshift(n, 8), 255))
		end
		if ch4 ~= "=" then
			out[#out + 1] = string.char(bit.band(n, 255))
		end
	end
	return table.concat(out)
end

-- Lightweight stream-cipher (xorshift32 keystream seeded from passphrase hash + salt).
local function deriveSeed(key, salt)
	local h = 0x811C9DC5
	local combined = tostring(salt) .. ":" .. tostring(key)
	for i = 1, #combined do
		h = bit.bxor(h, string.byte(combined, i))
		h = (h * 16777619) % 4294967296
	end
	if h == 0 then h = 0x9E3779B9 end
	return h
end

local function xorStream(data, key, salt)
	local s = deriveSeed(key, salt)
	local out = {}
	for i = 1, #data do
		s = bit.bxor(s, bit.lshift(s, 13))
		s = bit.bxor(s, bit.rshift(s, 17))
		s = bit.bxor(s, bit.lshift(s, 5))
		local k = bit.band(s, 255)
		out[i] = string.char(bit.bxor(string.byte(data, i), k))
	end
	return table.concat(out)
end

function M.encrypt(plainText, passphrase)
	if not passphrase or passphrase == "" then
		return "PLAIN:" .. b64Encode(plainText)
	end
	local salt = string.format("%08x", deriveSeed(passphrase, #plainText))
	local cipher = xorStream(plainText, passphrase, salt)
	return "V1:" .. salt .. ":" .. b64Encode(cipher)
end

function M.decrypt(payload, passphrase)
	if type(payload) ~= "string" then return nil, "invalid payload" end
	if payload:sub(1, 6) == "PLAIN:" then
		return b64Decode(payload:sub(7))
	end
	local salt, body = payload:match("^V1:([^:]+):(.+)$")
	if not salt or not body then
		return nil, "unknown vault format"
	end
	if not passphrase or passphrase == "" then
		return nil, "passphrase required"
	end
	return xorStream(b64Decode(body), passphrase, salt)
end

-- Minimal deterministic JSON-like serializer for flat/nested config & history tables.
local function escapeStr(s)
	return (s:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n"):gsub("\r", "\\r"):gsub("\t", "\\t"))
end

local function isArray(t)
	local count = 0
	for k in pairs(t) do
		if type(k) ~= "number" or k < 1 or k % 1 ~= 0 then return false end
		count = count + 1
	end
	return count == #t
end

local function encodeValue(v)
	local tv = type(v)
	if tv == "nil" then return "null"
	elseif tv == "boolean" then return v and "true" or "false"
	elseif tv == "number" then return tostring(v)
	elseif tv == "string" then return '"' .. escapeStr(v) .. '"'
	elseif tv == "table" then
		if isArray(v) then
			local parts = {}
			for i = 1, #v do parts[i] = encodeValue(v[i]) end
			return "[" .. table.concat(parts, ",") .. "]"
		else
			local keys = {}
			for k in pairs(v) do
				if type(k) == "string" then keys[#keys + 1] = k end
			end
			table.sort(keys)
			local parts = {}
			for i = 1, #keys do
				local k = keys[i]
				parts[#parts + 1] = '"' .. escapeStr(k) .. '":' .. encodeValue(v[k])
			end
			return "{" .. table.concat(parts, ",") .. "}"
		end
	end
	return "null"
end

local function decodeValue(str, pos)
	pos = pos or 1
	local function skipWs()
		local _, e = str:find("^%s*", pos)
		if e then pos = e + 1 end
	end
	skipWs()
	local ch = string.sub(str, pos, pos)
	if ch == '"' then
		pos = pos + 1
		local out = {}
		while pos <= #str do
			local c = string.sub(str, pos, pos)
			if c == '"' then
				return table.concat(out), pos + 1
			elseif c == "\\" then
				local nxt = string.sub(str, pos + 1, pos + 1)
				if nxt == "n" then out[#out + 1] = "\n"
				elseif nxt == "r" then out[#out + 1] = "\r"
				elseif nxt == "t" then out[#out + 1] = "\t"
				else out[#out + 1] = nxt end
				pos = pos + 2
			else
				out[#out + 1] = c
				pos = pos + 1
			end
		end
		error("unterminated string")
	elseif ch == "{" then
		pos = pos + 1
		local obj = {}
		skipWs()
		if string.sub(str, pos, pos) == "}" then return obj, pos + 1 end
		while pos <= #str do
			local k
			k, pos = decodeValue(str, pos)
			skipWs()
			if string.sub(str, pos, pos) ~= ":" then error("expected ':'") end
			pos = pos + 1
			local val
			val, pos = decodeValue(str, pos)
			obj[k] = val
			skipWs()
			local sep = string.sub(str, pos, pos)
			if sep == "}" then return obj, pos + 1 end
			if sep ~= "," then error("expected ',' or '}'") end
			pos = pos + 1
		end
	elseif ch == "[" then
		pos = pos + 1
		local arr = {}
		skipWs()
		if string.sub(str, pos, pos) == "]" then return arr, pos + 1 end
		while pos <= #str do
			local val
			val, pos = decodeValue(str, pos)
			arr[#arr + 1] = val
			skipWs()
			local sep = string.sub(str, pos, pos)
			if sep == "]" then return arr, pos + 1 end
			if sep ~= "," then error("expected ',' or ']'") end
			pos = pos + 1
		end
	elseif str:sub(pos, pos + 3) == "true" then
		return true, pos + 4
	elseif str:sub(pos, pos + 4) == "false" then
		return false, pos + 5
	elseif str:sub(pos, pos + 3) == "null" then
		return nil, pos + 4
	else
		local numStr = str:match("^%-?%d+%.?%d*[eE]?[%+%-]?%d*", pos)
		if numStr and #numStr > 0 then
			return tonumber(numStr), pos + #numStr
		end
		error("unexpected JSON token at " .. tostring(pos))
	end
end

M.encodeJSON = encodeValue
function M.decodeJSON(str)
	if type(str) ~= "string" or str == "" then return nil, "empty JSON" end
	local ok, res = pcall(decodeValue, str, 1)
	if not ok then return nil, res end
	return res
end

-- General file-system helper supporting executor writefile/readfile/isfile/makefolder,
-- optional lua io.open, or an in-memory fallback table.
function M.createFS(opts)
	opts = opts or {}
	local envOverride = opts.env
	local memoryStore = opts.memoryStore or {}

	local writeFn = lookupGlobal("writefile", envOverride)
	local readFn = lookupGlobal("readfile", envOverride)
	local isfileFn = lookupGlobal("isfile", envOverride)
	local makefolderFn = lookupGlobal("makefolder", envOverride)
	local isfolderFn = lookupGlobal("isfolder", envOverride)
	local listfilesFn = lookupGlobal("listfiles", envOverride)

	local backend = "memory"
	if opts.disabled ~= true and type(writeFn) == "function" and type(readFn) == "function" then
		backend = "executor_fs"
	elseif opts.useLuaIO and type(io) == "table" and type(io.open) == "function" then
		backend = "lua_io"
	end

	local fs = {
		backend = backend,
		supported = (backend ~= "memory"),
	}

	function fs.ensureDir(dirPath)
		if not dirPath or dirPath == "" or backend ~= "executor_fs" then return true end
		if type(makefolderFn) ~= "function" then return false end
		local acc = {}
		for part in dirPath:gmatch("[^/]+") do
			acc[#acc + 1] = part
			local path = table.concat(acc, "/")
			local exists = false
			if type(isfolderFn) == "function" then
				local ok, res = pcall(isfolderFn, path)
				exists = ok and (res == true)
			end
			if not exists then
				pcall(makefolderFn, path)
			end
		end
		return true
	end

	function fs.exists(filePath)
		if backend == "executor_fs" then
			if type(isfileFn) == "function" then
				local ok, res = pcall(isfileFn, filePath)
				return ok and (res == true)
			end
			local ok, body = pcall(readFn, filePath)
			return ok and type(body) == "string"
		elseif backend == "lua_io" then
			local fh = io.open(filePath, "rb")
			if fh then fh:close(); return true end
			return false
		else
			return memoryStore[filePath] ~= nil
		end
	end

	function fs.writeText(filePath, content)
		if type(filePath) ~= "string" or filePath == "" then
			return false, "invalid path"
		end
		local parent = filePath:match("^(.+)/[^/]+$")
		if parent then
			fs.ensureDir(parent)
		end
		if backend == "executor_fs" then
			local ok, err = pcall(writeFn, filePath, content)
			return ok, err
		elseif backend == "lua_io" then
			local fh, err = io.open(filePath, "wb")
			if not fh then return false, err end
			fh:write(content)
			fh:close()
			return true
		else
			memoryStore[filePath] = content
			return true
		end
	end

	function fs.readText(filePath)
		if backend == "executor_fs" then
			if type(isfileFn) == "function" then
				local okEx, exists = pcall(isfileFn, filePath)
				if not okEx or exists ~= true then
					return nil, "file not found: " .. tostring(filePath)
				end
			end
			local ok, res = pcall(readFn, filePath)
			if not ok or type(res) ~= "string" then
				return nil, "readfile failed: " .. tostring(res)
			end
			return res
		elseif backend == "lua_io" then
			local fh = io.open(filePath, "rb")
			if not fh then return nil, "file not found: " .. tostring(filePath) end
			local body = fh:read("*a")
			fh:close()
			return body
		else
			local body = memoryStore[filePath]
			if body == nil then return nil, "file not found: " .. tostring(filePath) end
			return body
		end
	end

	function fs.listDir(dirPath)
		if backend == "executor_fs" and type(listfilesFn) == "function" then
			local ok, res = pcall(listfilesFn, dirPath)
			if ok and type(res) == "table" then return res end
		elseif backend == "memory" then
			local prefix = dirPath:gsub("/+$", "") .. "/"
			local out = {}
			for k in pairs(memoryStore) do
				if k:sub(1, #prefix) == prefix then
					out[#out + 1] = k
				end
			end
			table.sort(out)
			return out
		end
		return {}
	end

	return fs
end

function M.createVault(opts)
	opts = opts or {}
	local folder = opts.folder or "ChessRBLX"
	local file = opts.file or (folder .. "/vault.dat")
	local secret = opts.secret or ""
	local fs = opts.fs or M.createFS(opts)

	local vault = {
		backend = fs.backend,
		fs = fs,
		data = {
			settings = {
				preset = "intermediate",
				theme = "slate_dark",
				weights = "balanced",
				flipped = false,
				soundMuted = false,
				timeControl = "untimed",
				useBook = true,
				relayUrl = "",
				relayRoom = "default",
				relayPlayer = "player1",
			},
			history = {},
		},
	}

	function vault.setSecret(newSecret)
		secret = newSecret or ""
	end

	function vault.save()
		local raw = encodeValue(vault.data)
		local sealed = M.encrypt(raw, secret)
		return fs.writeText(file, sealed)
	end

	function vault.load()
		local raw, rerr = fs.readText(file)
		if not raw then return false, rerr end
		local plain, derr = M.decrypt(raw, secret)
		if not plain then return false, derr end
		local parsed, jerr = M.decodeJSON(plain)
		if not parsed or type(parsed) ~= "table" then return false, jerr or "corrupt vault" end
		if type(parsed.settings) == "table" then
			for k, v in pairs(parsed.settings) do
				vault.data.settings[k] = v
			end
		end
		vault.data.history = parsed.history or {}
		return true
	end

	function vault.recordGame(entry)
		local list = vault.data.history
		list[#list + 1] = {
			pgn = entry.pgn or "",
			result = entry.result or "*",
			preset = entry.preset or "intermediate",
			fen = entry.fen or "",
		}
		if #list > 50 then
			table.remove(list, 1)
		end
		return vault.save()
	end

	function vault.listGames()
		return vault.data.history
	end

	function vault.setSetting(key, val)
		vault.data.settings[key] = val
		return vault.save()
	end

	function vault.getSetting(key, fallback)
		local v = vault.data.settings[key]
		if v == nil then return fallback end
		return v
	end

	return vault
end

return M
end

-- ==========================================================================
-- src.ui.app
-- ==========================================================================
__CHESS_MODULES["src.ui.app"] = function(require)
--!optimize 2
-- src/ui/app.lua
-- Main ScreenGui chess workbench orchestrating:
--   - Eval bar, interactive board (PNG/badge + drag-drop + hint/analysis arrows)
--   - Live ECO Opening & Gambit detector banner (Lichess / Chess.com style)
--   - Captured pieces + material balance, optional clocks, review bar (|< < > >|)
--   - Live Analysis Mode & Full Game Blunder/Accuracy Review using the upgraded engine
--   - Working Flip Side (swaps player White <-> Black & rotates board + triggers bot),
--     accessible Bot Level submenu + full scrollable Ctrl+K palette, writefile/readfile I/O,
--     and auto-polling 2P relay
local Engine = require("src.core.engine")
local Win = require("ui-lib.window")
local BoardUI = require("src.ui.board")
local PaletteUI = require("src.ui.palette")
local Mods = require("mods.registry")
local Storage = require("src.storage.storage")
local Relay = require("src.net.relay")

local M = {}

local TIME_CONTROLS = {
	{ id = "untimed", label = "Untimed",          base = 0,   inc = 0 },
	{ id = "1+0",     label = "1+0 Bullet",       base = 60,  inc = 0 },
	{ id = "3+2",     label = "3+2 Blitz",        base = 180, inc = 2 },
	{ id = "5+0",     label = "5+0 Blitz",        base = 300, inc = 0 },
	{ id = "10+0",    label = "10+0 Rapid",       base = 600, inc = 0 },
}

local SOUND_IDS = {
	move     = "rbxassetid://9118823101",
	capture  = "rbxassetid://9118826040",
	castle   = "rbxassetid://9118823101",
	check    = "rbxassetid://9118828562",
	gameover = "rbxassetid://9118830902",
}

local PIECE_LETTERS = {
	[Engine.P_PAWN] = "P", [Engine.P_KNIGHT] = "N", [Engine.P_BISHOP] = "B",
	[Engine.P_ROOK] = "R", [Engine.P_QUEEN] = "Q",
}

local MAT_VALUES = {
	[Engine.P_PAWN] = 1, [Engine.P_KNIGHT] = 3, [Engine.P_BISHOP] = 3,
	[Engine.P_ROOK] = 5, [Engine.P_QUEEN] = 9,
}

local function spawnTask(fn)
	if type(task) == "table" and type(task.spawn) == "function" then
		return task.spawn(fn)
	end
	return fn()
end

local function waitFrame(sec)
	if type(task) == "table" and type(task.wait) == "function" then
		return task.wait(sec)
	end
end

local function copyToClipboard(str)
	local clip = rawget(_G, "setclipboard")
	if not clip and type(getgenv) == "function" then
		local ok, g = pcall(getgenv)
		if ok and type(g) == "table" then clip = g.setclipboard end
	end
	if type(clip) == "function" then
		local ok = pcall(clip, str)
		return ok
	end
	return false
end

local function formatClock(sec)
	local s = math.max(0, math.floor(sec + 0.5))
	local m = math.floor(s / 60)
	local r = s % 60
	return string.format("%02d:%02d", m, r)
end

local function sanitizeFilename(name, ext)
	local clean = tostring(name or "game"):gsub("[^%w%-%_%.]", "_")
	if clean == "" then clean = "game" end
	if clean:sub(-#ext) ~= ext then
		clean = clean .. ext
	end
	return "chess-rblx/saves/" .. clean
end

local function computeCaptured(pos)
	local counts = {
		[1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0,
		[-1] = 0, [-2] = 0, [-3] = 0, [-4] = 0, [-5] = 0,
	}
	local wMat, bMat = 0, 0
	for s = 0, 63 do
		local p = pos.board[s]
		if p ~= 0 then
			local t = Engine.typeOf(p)
			if t ~= Engine.P_KING then
				counts[p] = (counts[p] or 0) + 1
				local v = MAT_VALUES[t] or 0
				if p > 0 then wMat = wMat + v else bMat = bMat + v end
			end
		end
	end
	local startMax = { [1] = 8, [2] = 2, [3] = 2, [4] = 2, [5] = 1 }
	local wLost, bLost = {}, {}
	local order = { Engine.P_QUEEN, Engine.P_ROOK, Engine.P_BISHOP, Engine.P_KNIGHT, Engine.P_PAWN }
	for _, t in ipairs(order) do
		local mw = math.max(0, startMax[t] - (counts[t] or 0))
		for _ = 1, mw do wLost[#wLost + 1] = PIECE_LETTERS[t] end
		local mb = math.max(0, startMax[t] - (counts[-t] or 0))
		for _ = 1, mb do bLost[#bLost + 1] = PIECE_LETTERS[t] end
	end
	return table.concat(bLost, ""), table.concat(wLost, ""), wMat - bMat
end

function M.mount(context)
	context = context or {}
	if context.mods then
		Mods.applyMods(context.mods)
	end

	local vault = context.vault or Storage.createVault({
		folder = context.vaultFolder or "ChessRBLX",
		secret = context.vaultSecret or "",
	})
	pcall(vault.load)

	local relayCfg = context.relayConfig or {}
	local relay = context.relay or Relay.create({
		baseUrl = relayCfg.baseUrl or vault.getSetting("relayUrl", ""),
		roomId = relayCfg.roomId or vault.getSetting("relayRoom", "default"),
		playerId = relayCfg.playerId or vault.getSetting("relayPlayer", "player1"),
		transport = relayCfg.transport,
	})

	local currentTheme = Mods.getTheme(context.theme or vault.getSetting("theme", "slate_dark"))
	local currentWeights = Mods.getWeights(context.weights or vault.getSetting("weights", "balanced"))
	local currentPreset = context.preset or vault.getSetting("preset", Engine.DEFAULT_PRESET)
	local humanSide = context.humanSide or Engine.WHITE
	local flipped = (context.flipped ~= nil) and context.flipped or vault.getSetting("flipped", (humanSide == Engine.BLACK))
	local soundMuted = (context.soundMuted ~= nil) and context.soundMuted or vault.getSetting("soundMuted", false)
	local useBook = (context.useBook ~= nil) and context.useBook or vault.getSetting("useBook", true)
	local gambitBook = (context.gambitBook ~= nil) and context.gambitBook or vault.getSetting("gambitBook", false)
	local premovesEnabled = (context.premoves ~= nil) and context.premoves or vault.getSetting("premovesEnabled", true)
	local puzzleRating = vault.getSetting("puzzleRating", 1200)
	local puzzleStreak = vault.getSetting("puzzleStreak", 0)
	local puzzleCursor = vault.getSetting("puzzleCursor", 0)
	local puzzleRushBest = vault.getSetting("puzzleRushBest", 0)
	local coordBest = vault.getSetting("coordBest", 0)
	local timeControlId = context.timeControl or vault.getSetting("timeControl", "untimed")
	local twoPlayerMode = context.twoPlayer == true
	local analysisMode = context.analysisMode == true

	local function getTC(id)
		for _, tc in ipairs(TIME_CONTROLS) do
			if tc.id == id then return tc end
		end
		return TIME_CONTROLS[1]
	end

	local win, err = Win.createWindow({
		title = "Chess.rblx — Luau Workbench",
		width = context.width or 800,
		height = context.height or 560,
		theme = currentTheme,
	})
	if not win then
		return nil, err
	end

	-- SoundService helper (safe pcall; never blocks or fails if unsupported)
	local soundCache = {}
	local soundSvc = nil
	if type(game) == "userdata" or type(game) == "table" then
		pcall(function() soundSvc = game:GetService("SoundService") end)
	end
	local function playSound(kind)
		if soundMuted or not soundSvc or not SOUND_IDS[kind] then return end
		pcall(function()
			local snd = soundCache[kind]
			if not snd then
				snd = Instance.new("Sound")
				snd.Name = "ChessSFX_" .. kind
				snd.SoundId = SOUND_IDS[kind]
				snd.Volume = 0.45
				snd.Parent = soundSvc
				soundCache[kind] = snd
			end
			if type(soundSvc.PlayLocalSound) == "function" then
				soundSvc:PlayLocalSound(snd)
			else
				snd:Play()
			end
		end)
	end

	-- Main split layout inside window.body
	local leftPane = Instance.new("Frame")
	leftPane.Name = "BoardPane"
	leftPane.Size = UDim2.new(0.64, -14, 1, -20)
	leftPane.Position = UDim2.fromOffset(12, 10)
	leftPane.BackgroundTransparency = 1
	leftPane.Parent = win.body

	-- Vertical Evaluation Bar along the left side of BoardPane
	local evalBarBg = Instance.new("Frame")
	evalBarBg.Name = "EvalBar"
	evalBarBg.Size = UDim2.new(0, 14, 1, -4)
	evalBarBg.Position = UDim2.fromOffset(0, 2)
	evalBarBg.BackgroundColor3 = Color3.fromRGB(32, 36, 44)
	evalBarBg.BorderSizePixel = 0
	evalBarBg.ClipsDescendants = true
	evalBarBg.Parent = leftPane
	local evalCorner = Instance.new("UICorner")
	evalCorner.CornerRadius = UDim.new(0, 4)
	evalCorner.Parent = evalBarBg
	local evalStroke = Instance.new("UIStroke")
	evalStroke.Color = Win.color3(currentTheme.border)
	evalStroke.Thickness = 1
	evalStroke.Parent = evalBarBg

	local evalWhiteFill = Instance.new("Frame")
	evalWhiteFill.Name = "WhiteFill"
	evalWhiteFill.Size = UDim2.fromScale(1, 0.5)
	evalWhiteFill.Position = UDim2.fromScale(0, 0.5)
	evalWhiteFill.BackgroundColor3 = Color3.fromRGB(238, 242, 248)
	evalWhiteFill.BorderSizePixel = 0
	evalWhiteFill.Parent = evalBarBg

	local boardHolder = Instance.new("Frame")
	boardHolder.Name = "BoardHolder"
	boardHolder.Size = UDim2.new(1, -20, 1, 0)
	boardHolder.Position = UDim2.fromOffset(20, 0)
	boardHolder.BackgroundTransparency = 1
	boardHolder.Parent = leftPane

	local rightPane = Instance.new("Frame")
	rightPane.Name = "Sidebar"
	rightPane.Size = UDim2.new(0.36, -14, 1, -20)
	rightPane.Position = UDim2.new(0.64, 4, 0, 10)
	rightPane.BackgroundColor3 = Win.color3(currentTheme.panelBg)
	rightPane.BorderSizePixel = 0
	rightPane.Parent = win.body
	local sideCorner = Instance.new("UICorner")
	sideCorner.CornerRadius = UDim.new(0, 8)
	sideCorner.Parent = rightPane
	local sideStroke = Instance.new("UIStroke")
	sideStroke.Color = Win.color3(currentTheme.border)
	sideStroke.Thickness = 1
	sideStroke.Parent = rightPane

	local sidePad = Instance.new("UIPadding")
	sidePad.PaddingTop = UDim.new(0, 10)
	sidePad.PaddingBottom = UDim.new(0, 10)
	sidePad.PaddingLeft = UDim.new(0, 10)
	sidePad.PaddingRight = UDim.new(0, 10)
	sidePad.Parent = rightPane

	local statusTitle = Instance.new("TextLabel")
	statusTitle.Size = UDim2.new(1, 0, 0, 20)
	statusTitle.BackgroundTransparency = 1
	statusTitle.Font = Enum.Font.GothamBold
	statusTitle.TextSize = 14
	statusTitle.TextXAlignment = Enum.TextXAlignment.Left
	statusTitle.TextColor3 = Win.color3(currentTheme.text)
	statusTitle.Text = "White to move"
	statusTitle.Parent = rightPane

	local metaLabel = Instance.new("TextLabel")
	metaLabel.Size = UDim2.new(1, 0, 0, 28)
	metaLabel.Position = UDim2.fromOffset(0, 21)
	metaLabel.BackgroundTransparency = 1
	metaLabel.Font = Enum.Font.Gotham
	metaLabel.TextSize = 11
	metaLabel.TextWrapped = true
	metaLabel.TextXAlignment = Enum.TextXAlignment.Left
	metaLabel.TextYAlignment = Enum.TextYAlignment.Top
	metaLabel.TextColor3 = Win.color3(currentTheme.mutedText)
	metaLabel.Parent = rightPane

	local openingLabel = Instance.new("TextLabel")
	openingLabel.Name = "OpeningBanner"
	openingLabel.Size = UDim2.new(1, 0, 0, 18)
	openingLabel.Position = UDim2.fromOffset(0, 49)
	openingLabel.BackgroundTransparency = 1
	openingLabel.Font = Enum.Font.GothamBold
	openingLabel.TextSize = 11
	openingLabel.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
	openingLabel.TextXAlignment = Enum.TextXAlignment.Left
	openingLabel.TextColor3 = Win.color3(currentTheme.accent)
	openingLabel.Text = "Opening: Starting Position"
	openingLabel.Parent = rightPane

	local clockCapLabel = Instance.new("TextLabel")
	clockCapLabel.Name = "ClockAndMaterial"
	clockCapLabel.Size = UDim2.new(1, 0, 0, 28)
	clockCapLabel.Position = UDim2.fromOffset(0, 68)
	clockCapLabel.BackgroundTransparency = 1
	clockCapLabel.Font = Enum.Font.Code
	clockCapLabel.TextSize = 11
	clockCapLabel.TextWrapped = true
	clockCapLabel.TextXAlignment = Enum.TextXAlignment.Left
	clockCapLabel.TextYAlignment = Enum.TextYAlignment.Top
	clockCapLabel.TextColor3 = Win.color3(currentTheme.text)
	clockCapLabel.Text = "Untimed | Material: Even"
	clockCapLabel.Parent = rightPane

	local toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.new(1, 0, 0, 22)
	toastLabel.Position = UDim2.fromOffset(0, 98)
	toastLabel.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
	toastLabel.BorderSizePixel = 0
	toastLabel.Font = Enum.Font.GothamMedium
	toastLabel.TextSize = 11
	toastLabel.TextColor3 = Win.color3(currentTheme.accent)
	toastLabel.Text = "Ready — Ctrl+K for commands"
	toastLabel.Parent = rightPane
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0, 5)
	tc.Parent = toastLabel

	local moveScroll = Instance.new("ScrollingFrame")
	moveScroll.Name = "MoveList"
	moveScroll.Size = UDim2.new(1, 0, 1, -234)
	moveScroll.Position = UDim2.fromOffset(0, 124)
	moveScroll.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
	moveScroll.BorderSizePixel = 0
	moveScroll.ScrollBarThickness = 5
	moveScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	moveScroll.CanvasSize = UDim2.fromOffset(0, 0)
	moveScroll.Parent = rightPane
	local msc = Instance.new("UICorner")
	msc.CornerRadius = UDim.new(0, 6)
	msc.Parent = moveScroll

	local moveText = Instance.new("TextLabel")
	moveText.Size = UDim2.new(1, -12, 0, 0)
	moveText.Position = UDim2.fromOffset(6, 6)
	moveText.AutomaticSize = Enum.AutomaticSize.Y
	moveText.BackgroundTransparency = 1
	moveText.Font = Enum.Font.Code
	moveText.TextSize = 12
	moveText.TextWrapped = true
	moveText.TextXAlignment = Enum.TextXAlignment.Left
	moveText.TextYAlignment = Enum.TextYAlignment.Top
	moveText.TextColor3 = Win.color3(currentTheme.text)
	moveText.Text = "(No moves yet)"
	moveText.Parent = moveScroll

	-- Post-game Review summary strip + clickable Eval Graph sparkline
	local reviewSummaryBox = Instance.new("Frame")
	reviewSummaryBox.Name = "ReviewSummary"
	reviewSummaryBox.Size = UDim2.new(1, 0, 0, 62)
	reviewSummaryBox.Position = UDim2.new(0, 0, 1, -170)
	reviewSummaryBox.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
	reviewSummaryBox.BorderSizePixel = 0
	reviewSummaryBox.Visible = false
	reviewSummaryBox.Parent = rightPane
	local rsc = Instance.new("UICorner")
	rsc.CornerRadius = UDim.new(0, 6)
	rsc.Parent = reviewSummaryBox
	local rss = Instance.new("UIStroke")
	rss.Color = Win.color3(currentTheme.border)
	rss.Thickness = 1
	rss.Parent = reviewSummaryBox

	local reviewSummaryLabel = Instance.new("TextLabel")
	reviewSummaryLabel.Size = UDim2.new(1, -10, 0, 34)
	reviewSummaryLabel.Position = UDim2.fromOffset(5, 2)
	reviewSummaryLabel.BackgroundTransparency = 1
	reviewSummaryLabel.Font = Enum.Font.Code
	reviewSummaryLabel.TextSize = 10
	reviewSummaryLabel.TextWrapped = true
	reviewSummaryLabel.TextXAlignment = Enum.TextXAlignment.Left
	reviewSummaryLabel.TextYAlignment = Enum.TextYAlignment.Top
	reviewSummaryLabel.TextColor3 = Win.color3(currentTheme.text)
	reviewSummaryLabel.Text = ""
	reviewSummaryLabel.Parent = reviewSummaryBox

	local evalGraphFrame = Instance.new("Frame")
	evalGraphFrame.Name = "EvalGraph"
	evalGraphFrame.Size = UDim2.new(1, -10, 0, 20)
	evalGraphFrame.Position = UDim2.fromOffset(5, 38)
	evalGraphFrame.BackgroundColor3 = Color3.fromRGB(22, 26, 34)
	evalGraphFrame.BorderSizePixel = 0
	evalGraphFrame.ClipsDescendants = true
	evalGraphFrame.Parent = reviewSummaryBox
	local egc = Instance.new("UICorner")
	egc.CornerRadius = UDim.new(0, 4)
	egc.Parent = evalGraphFrame
	local evalGraphBars = {}

	-- Move review controls (|<  <  >  >|)
	local reviewBar = Instance.new("Frame")
	reviewBar.Name = "ReviewBar"
	reviewBar.Size = UDim2.new(1, 0, 0, 26)
	reviewBar.Position = UDim2.new(0, 0, 1, -104)
	reviewBar.BackgroundTransparency = 1
	reviewBar.Parent = rightPane

	local reviewLayout = Instance.new("UIGridLayout")
	reviewLayout.CellSize = UDim2.new(0.235, 0, 1, 0)
	reviewLayout.CellPadding = UDim2.new(0.02, 0, 0, 0)
	reviewLayout.Parent = reviewBar

	-- 3x2 Action Buttons Grid (New, Undo, Flip Side / Analyze, Hint, Level)
	local btnGrid = Instance.new("Frame")
	btnGrid.Size = UDim2.new(1, 0, 0, 70)
	btnGrid.Position = UDim2.new(0, 0, 1, -72)
	btnGrid.BackgroundTransparency = 1
	btnGrid.Parent = rightPane

	local btnLayout = Instance.new("UIGridLayout")
	btnLayout.CellSize = UDim2.new(0.32, 0, 0, 32)
	btnLayout.CellPadding = UDim2.new(0.02, 0, 0, 6)
	btnLayout.Parent = btnGrid

	local actionButtons = {}
	local function makeStyledButton(parentFrame, label, onClick)
		local b = Instance.new("TextButton")
		b.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 11
		b.TextColor3 = Win.color3(currentTheme.text)
		b.Text = label
		b.Parent = parentFrame
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 6)
		bc.Parent = b
		local bs = Instance.new("UIStroke")
		bs.Color = Win.color3(currentTheme.border)
		bs.Thickness = 1
		bs.Parent = b
		b.MouseButton1Click:Connect(onClick)
		actionButtons[#actionButtons + 1] = { btn = b, stroke = bs }
		return b
	end

	-- Game state
	local pos = Engine.initialPosition()
	local startFEN = nil
	local historyMoves = {}
	local historyStates = {}
	local sanLog = {}
	local sanAnnotations = {}
	local repCounts = { [Engine.positionKey(pos)] = 1 }
	local lastTelemetry = { score = 0, depth = 0, nodes = 0 }
	local analysisLineText = ""
	local searchToken = 0
	local analysisToken = 0
	local relayToken = 0
	local clockToken = 0
	local botThinking = false
	local reviewIdx = nil
	local reviewData = nil
	local puzzleState = nil
	local rushState = nil
	local coordState = nil
	local mistakeDrill = nil
	local endgameDrill = nil
	local clockExpiredResult = nil
	local manualGameResult = nil
	local tcObj = getTC(timeControlId)
	local whiteClock = tcObj.base
	local blackClock = tcObj.base
	local boardView
	local analyzeBtn
	local hintBtn

	local app = {
		window = win,
		vault = vault,
		relay = relay,
		alive = true,
	}

	local function notify(msg)
		toastLabel.Text = msg
	end

	local function isGameEnded()
		local status, ended = Engine.gameStatus(pos, repCounts)
		local finalRes = ended or clockExpiredResult or manualGameResult
		return (finalRes ~= nil), status, finalRes
	end

	local function isRelayFairPlayLocked()
		if not twoPlayerMode or not relay.enabled then
			return false
		end
		local over = isGameEnded()
		return not over
	end

	app.isRelayLocked = isRelayFairPlayLocked

	local function formatReviewSummaryText(data)
		if not data then return "" end
		local wc = data.white.counts
		local bc = data.black.counts
		local function sum(k) return (wc[k] or 0) + (bc[k] or 0) end
		return string.format(
			"W %.1f%% (~%d) | B %.1f%% (~%d)\n!! %d  ! %d  * %d  ?! %d  ? %d  ?? %d",
			data.white.accuracy or 100,
			data.white.perfElo or 1500,
			data.black.accuracy or 100,
			data.black.perfElo or 1500,
			sum("brilliant"),
			sum("great"),
			sum("best"),
			sum("inaccuracy"),
			sum("mistake"),
			sum("blunder")
		)
	end

	local syncBoard
	local function renderEvalGraph()
		for i = 1, #evalGraphBars do
			evalGraphBars[i].btn.Visible = false
		end
		if not reviewData or not reviewData.moves or #reviewData.moves == 0 then
			return
		end
		local n = #reviewData.moves
		local activePly = (reviewIdx ~= nil) and reviewIdx or n
		for i = 1, n do
			local entry = evalGraphBars[i]
			if not entry then
				local b = Instance.new("TextButton")
				b.Name = "EvalBar_" .. tostring(i)
				b.BorderSizePixel = 0
				b.Text = ""
				b.AutoButtonColor = false
				b.Parent = evalGraphFrame
				local barIdx = i
				b.MouseButton1Click:Connect(function()
					if #historyMoves == 0 then return end
					reviewIdx = (barIdx >= #historyMoves) and nil or barIdx
					if syncBoard then syncBoard() end
				end)
				entry = { btn = b }
				evalGraphBars[i] = entry
			end
			local bar = entry.btn
			local mv = reviewData.moves[i]
			local cp = mv.afterWhiteCp or 0
			local ratio
			if math.abs(cp) >= 900000 then
				ratio = (cp > 0) and 0.94 or 0.06
			else
				ratio = 0.5 + 0.44 * (cp / (math.abs(cp) + 450))
			end
			bar.Size = UDim2.fromScale(1 / n, ratio)
			bar.Position = UDim2.fromScale((i - 1) / n, 1 - ratio)
			if i == activePly then
				bar.BackgroundColor3 = Win.color3(currentTheme.accent)
			elseif mv.classId == "blunder" then
				bar.BackgroundColor3 = Color3.fromRGB(202, 52, 49)
			elseif mv.classId == "mistake" then
				bar.BackgroundColor3 = Color3.fromRGB(229, 143, 42)
			elseif mv.classId == "brilliant" then
				bar.BackgroundColor3 = Color3.fromRGB(27, 172, 166)
			else
				bar.BackgroundColor3 = (cp >= 0) and Color3.fromRGB(232, 236, 244) or Color3.fromRGB(115, 124, 140)
			end
			bar.Visible = true
		end
	end

	local function refreshReviewPanel()
		if reviewData then
			reviewSummaryBox.Visible = true
			reviewSummaryLabel.Text = formatReviewSummaryText(reviewData)
			moveScroll.Size = UDim2.new(1, 0, 1, -300)
			renderEvalGraph()
		else
			reviewSummaryBox.Visible = false
			reviewSummaryLabel.Text = ""
			moveScroll.Size = UDim2.new(1, 0, 1, -234)
			for i = 1, #evalGraphBars do
				evalGraphBars[i].btn.Visible = false
			end
		end
	end

	local function buildPositionAt(plyIndex)
		local p = startFEN and Engine.fromFEN(startFEN) or Engine.initialPosition()
		local last = nil
		for i = 1, math.min(plyIndex, #historyMoves) do
			last = historyMoves[i]
			Engine.applyMove(p, last)
		end
		return p, last
	end

	local function updateEvalBar(whiteCp, locked)
		if locked then
			evalWhiteFill.Size = UDim2.fromScale(1, 0.5)
			evalWhiteFill.Position = UDim2.fromScale(0, 0.5)
			evalWhiteFill.BackgroundColor3 = Color3.fromRGB(108, 114, 126)
			return
		end
		evalWhiteFill.BackgroundColor3 = Color3.fromRGB(238, 242, 248)
		local ratio
		if math.abs(whiteCp) >= 900000 then
			ratio = (whiteCp > 0) and 0.96 or 0.04
		else
			ratio = 0.5 + 0.46 * (whiteCp / (math.abs(whiteCp) + 450))
		end
		evalWhiteFill.Size = UDim2.fromScale(1, ratio)
		evalWhiteFill.Position = UDim2.fromScale(0, 1 - ratio)
	end

	local function refreshAnalyzeButtonStyle()
		local locked = isRelayFairPlayLocked()
		local over = isGameEnded()
		if analyzeBtn then
			if locked then
				analyzeBtn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
				analyzeBtn.TextColor3 = Win.color3(currentTheme.mutedText)
				analyzeBtn.Text = "Analyze [Lock]"
			elseif analysisMode then
				analyzeBtn.BackgroundColor3 = Win.color3(currentTheme.accent)
				analyzeBtn.TextColor3 = Win.color3(currentTheme.text)
				analyzeBtn.Text = "Analyze: ON"
			else
				analyzeBtn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
				analyzeBtn.TextColor3 = Win.color3(currentTheme.text)
				analyzeBtn.Text = "Analyze"
			end
		end
		if hintBtn then
			if locked then
				hintBtn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
				hintBtn.TextColor3 = Win.color3(currentTheme.mutedText)
				hintBtn.Text = "Hint [Lock]"
			elseif over and #historyMoves > 0 then
				hintBtn.BackgroundColor3 = Win.color3(currentTheme.accent)
				hintBtn.TextColor3 = Win.color3(currentTheme.text)
				hintBtn.Text = "Analyze Game"
			else
				hintBtn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
				hintBtn.TextColor3 = Win.color3(currentTheme.text)
				hintBtn.Text = "Hint"
			end
		end
	end

	local function enforceRelayFairPlay(quiet)
		if isRelayFairPlayLocked() and analysisMode then
			analysisMode = false
			analysisToken = analysisToken + 1
			analysisLineText = ""
			lastTelemetry = { score = 0, depth = 0, nodes = 0 }
			if boardView then boardView.clearArrow() end
			if not quiet then
				notify("Fair Play: Live Analysis disabled during live 2P Relay")
			end
		end
		refreshAnalyzeButtonStyle()
	end

	local function updateSidebar(displayPos)
		local cur = displayPos or pos
		local locked = isRelayFairPlayLocked()
		local status, result = Engine.gameStatus(cur, (reviewIdx == nil) and repCounts or nil)
		if reviewIdx == nil and (clockExpiredResult or manualGameResult) then
			status = clockExpiredResult and "timeout" or "resign"
			result = clockExpiredResult or manualGameResult
		end

		local sideName = (cur.side == Engine.WHITE) and "White" or "Black"
		if coordState and coordState.active then
			statusTitle.Text = "Click " .. Engine.squareName(coordState.target)
		elseif analysisMode then
			statusTitle.Text = (reviewIdx ~= nil)
				and string.format("Analysis (%d/%d) · %s", reviewIdx, #historyMoves, sideName)
				or ("Analysis · " .. sideName .. " to move")
		elseif mistakeDrill and mistakeDrill.active then
			statusTitle.Text = string.format("Fix Mistake %d/%d · %s", mistakeDrill.index, #mistakeDrill.items, sideName)
		elseif rushState and rushState.active then
			statusTitle.Text = string.format("Puzzle Rush · Score %d (%d♥)", rushState.score, rushState.strikes)
		elseif puzzleState and puzzleState.active then
			statusTitle.Text = puzzleState.solved
				and string.format("Puzzle Solved! (%d)", puzzleRating)
				or string.format("Puzzle · %s to move", sideName)
		elseif reviewIdx ~= nil then
			statusTitle.Text = string.format("Review (%d / %d)", reviewIdx, #historyMoves)
		elseif status == "timeout" then
			statusTitle.Text = "Time out (" .. tostring(result) .. ")"
		elseif status == "resign" then
			statusTitle.Text = "Resigned (" .. tostring(result) .. ")"
		elseif status == "checkmate" then
			statusTitle.Text = "Checkmate (" .. tostring(result) .. ")"
		elseif status == "stalemate" then
			statusTitle.Text = "Stalemate (1/2-1/2)"
		elseif status == "fifty-move" then
			statusTitle.Text = "Draw: 50-move rule"
		elseif status == "threefold" then
			statusTitle.Text = "Draw: Threefold rep."
		elseif status == "insufficient" then
			statusTitle.Text = "Draw: Insufficient mat."
		elseif botThinking then
			statusTitle.Text = sideName .. " thinking..."
		elseif status == "check" then
			statusTitle.Text = sideName .. " in check!"
		else
			statusTitle.Text = sideName .. " to move"
		end

		local presetObj = Engine.preset(currentPreset)
		local modeLabel
		if analysisMode then
			modeLabel = "Analysis Engine (" .. presetObj.id .. ")"
		elseif twoPlayerMode then
			modeLabel = "2P " .. (relay.mode == "file" and "File" or "Relay") .. " (" .. relay.roomId .. ")"
		else
			local youColor = (humanSide == Engine.WHITE) and "W" or "B"
			modeLabel = string.format("You: %s | Bot: %s", youColor, presetObj.label)
		end

		local whiteEval = (cur.side == Engine.WHITE) and (lastTelemetry.score or 0) or -(lastTelemetry.score or 0)
		local activeReviewIdx = (reviewIdx ~= nil) and reviewIdx or #historyMoves
		if not locked and reviewData and reviewData.moves[activeReviewIdx] and not analysisMode then
			whiteEval = reviewData.moves[activeReviewIdx].afterWhiteCp or whiteEval
		end
		updateEvalBar(whiteEval, locked)

		if locked then
			metaLabel.Text = string.format(
				"%s · Fair Play Lock\nEval & Hints unlock at Game Over",
				modeLabel
			)
		else
			local evalStr
			if math.abs(whiteEval) >= 900000 then
				local plies = math.max(1, 1000000 - math.abs(whiteEval))
				evalStr = (whiteEval > 0 and "+M" or "-M") .. tostring(math.ceil(plies / 2))
			else
				evalStr = string.format("%+.2f", whiteEval / 100)
			end

			if analysisMode and analysisLineText ~= "" then
				metaLabel.Text = string.format(
					"Eval %s (d%d) · %s",
					evalStr,
					lastTelemetry.depth or 0,
					analysisLineText
				)
			else
				metaLabel.Text = string.format(
					"%s | %s\nEval %s | d%d (%d nodes)",
					modeLabel,
					currentWeights.name or currentWeights.id,
					evalStr,
					lastTelemetry.depth or 0,
					lastTelemetry.nodes or 0
				)
			end
		end

		if coordState and coordState.active then
			openingLabel.Text = string.format("Coords: %d  |  Best: %d  |  %.0fs", coordState.score, coordBest, math.max(0, coordState.timeLeft))
		elseif mistakeDrill and mistakeDrill.active then
			local curItem = mistakeDrill.items[mistakeDrill.index]
			openingLabel.Text = string.format("Mistake Drill #%d: You played %s (%s) — find better!", curItem.ply, curItem.badSAN, curItem.label)
		elseif rushState and rushState.active then
			openingLabel.Text = string.format("Rush: %d (Best %d) · %.0fs · %s", rushState.score, puzzleRushBest, math.max(0, rushState.timeLeft), puzzleState and puzzleState.puzzle.theme or "")
		elseif puzzleState and puzzleState.active then
			local p = puzzleState.puzzle
			openingLabel.Text = string.format("Puzzle %s (%d) · %s | Streak %d", p.title, puzzleRating, p.theme, puzzleStreak)
		elseif endgameDrill and endgameDrill.active then
			openingLabel.Text = string.format("Endgame: %s · %s", endgameDrill.item.title, endgameDrill.item.goal)
		else
			local op = Engine.detectOpening(historyMoves, startFEN, reviewIdx)
			if op.eco and op.eco ~= "-" then
				openingLabel.Text = string.format("%s · %s", op.eco, op.name)
			else
				openingLabel.Text = "Opening: " .. tostring(op.name or "Starting Position")
			end
		end

		local wCap, bCap, matDiff = computeCaptured(cur)
		local matStr = (matDiff == 0) and "Even" or string.format("%+d", matDiff)
		local clockLine = (tcObj.base > 0)
			and string.format("W %s  |  B %s  (Mat %s)", formatClock(whiteClock), formatClock(blackClock), matStr)
			or string.format("Untimed  |  Mat: %s", matStr)
		local capLine = string.format("Cap W:[%s]  B:[%s]", wCap ~= "" and wCap or "-", bCap ~= "" and bCap or "-")
		clockCapLabel.Text = clockLine .. "\n" .. capLine

		if #sanLog == 0 then
			moveText.Text = "(No moves yet)"
		else
			local lines = {}
			for i = 1, #sanLog, 2 do
				local n = math.floor((i - 1) / 2) + 1
				local w = (sanLog[i] or "") .. (sanAnnotations[i] or "")
				local bl = sanLog[i + 1] and ((sanLog[i + 1] or "") .. (sanAnnotations[i + 1] or "")) or nil
				if reviewIdx == i then w = "[" .. w .. "]" end
				if bl and reviewIdx == (i + 1) then bl = "[" .. bl .. "]" end
				lines[#lines + 1] = bl and string.format("%d. %s %s", n, w, bl) or string.format("%d. %s", n, w)
			end
			moveText.Text = table.concat(lines, "\n")
		end
	end

	local function applyReviewBoardOverlay(idx)
		if isRelayFairPlayLocked() or not reviewData or not idx or idx <= 0 or not reviewData.moves[idx] then
			boardView.clearMoveBadge()
			if not analysisMode then
				boardView.clearArrow()
			end
			return
		end
		local info = reviewData.moves[idx]
		local sym = (info.symbol ~= "" and info.symbol) or "+"
		boardView.setMoveBadge(info.to, sym, info.color)
		if not analysisMode then
			if (info.classId == "inaccuracy" or info.classId == "mistake" or info.classId == "blunder") and info.bestMove then
				boardView.setArrow(info.bestMove.from, info.bestMove.to, { 129, 182, 76 })
			else
				boardView.clearArrow()
			end
		end
	end

	local function runLiveAnalysis(targetPos)
		if not analysisMode or not app.alive or isRelayFairPlayLocked() then return end
		analysisToken = analysisToken + 1
		local myAna = analysisToken
		local snap = Engine.clone(targetPos)
		spawnTask(function()
			local res = Engine.analyze(snap, {
				timeLimit = 0.75,
				maxDepth = 5,
				multiPV = 3,
				weights = currentWeights,
				repCounts = (reviewIdx == nil) and repCounts or nil,
			})
			if not app.alive or not analysisMode or myAna ~= analysisToken or isRelayFairPlayLocked() then return end
			lastTelemetry = { score = res.score or 0, depth = res.depth or 0, nodes = res.nodes or 0 }
			if res.lines and #res.lines > 1 then
				local parts = {}
				for i = 1, math.min(3, #res.lines) do
					local ln = res.lines[i]
					local scStr = (math.abs(ln.whiteScore) >= 900000)
						and ((ln.whiteScore > 0 and "+M" or "-M") .. tostring(math.ceil(math.max(1, 1000000 - math.abs(ln.whiteScore)) / 2)))
						or string.format("%+.2f", ln.whiteScore / 100)
					parts[#parts + 1] = string.format("#%d %s (%s)", i, ln.san, scStr)
				end
				analysisLineText = table.concat(parts, " | ")
			elseif res.pvSAN and #res.pvSAN > 0 then
				local pvList = {}
				for i = 1, math.min(4, #res.pvSAN) do
					pvList[i] = res.pvSAN[i]
				end
				analysisLineText = table.concat(pvList, " ")
			else
				analysisLineText = ""
			end
			if res.bestMove then
				boardView.setArrow(res.bestMove.from, res.bestMove.to, currentTheme.accent)
			else
				boardView.clearArrow()
			end
			updateSidebar(snap)
			if res.bestSAN then
				notify(string.format("Best: %s · %s", res.bestSAN, analysisLineText))
			end
		end)
	end

	syncBoard = function()
		enforceRelayFairPlay(true)
		refreshReviewPanel()
		if reviewIdx ~= nil then
			local rPos, rLast = buildPositionAt(reviewIdx)
			boardView.setInteractive(false, 0, false)
			boardView.setPosition(rPos, rLast, flipped)
			applyReviewBoardOverlay(reviewIdx)
			updateSidebar(rPos)
			if analysisMode and not isRelayFairPlayLocked() then
				runLiveAnalysis(rPos)
			end
			return
		end
		local isOver = isGameEnded()
		local last = historyMoves[#historyMoves]
		local inPuzzle = (puzzleState ~= nil and puzzleState.active)
		local inMistake = (mistakeDrill ~= nil and mistakeDrill.active)
		local activeSide
		local allowInput
		if coordState and coordState.active then
			activeSide = 0
			allowInput = false
		elseif inPuzzle then
			activeSide = puzzleState.playerSide
			allowInput = (not puzzleState.solved) and (not puzzleState.busy) and (pos.side == puzzleState.playerSide)
		elseif inMistake then
			local curItem = mistakeDrill.items[mistakeDrill.index]
			activeSide = curItem.side
			allowInput = (pos.side == curItem.side)
		else
			activeSide = (analysisMode or (twoPlayerMode and not relay.enabled)) and 0 or humanSide
			allowInput = (not isOver) and (not botThinking) and (analysisMode or (twoPlayerMode and (not relay.enabled or activeSide == 0 or pos.side == activeSide)) or pos.side == humanSide)
		end
		local allowPremove = premovesEnabled and (not isOver) and (not analysisMode) and (not inPuzzle) and (not inMistake) and (not (coordState and coordState.active)) and (activeSide ~= 0)
		boardView.setInteractive(allowInput, activeSide, allowPremove)
		boardView.setPosition(pos, last, flipped)
		applyReviewBoardOverlay(#historyMoves)
		updateSidebar(pos)
		if analysisMode and not isRelayFairPlayLocked() then
			runLiveAnalysis(pos)
		end
	end

	local function startClockLoop()
		clockToken = clockToken + 1
		local myClock = clockToken
		local needsTick = (tcObj.base > 0) or (rushState and rushState.active) or (coordState and coordState.active)
		if not needsTick then return end
		if type(task) ~= "table" or type(task.spawn) ~= "function" or type(task.wait) ~= "function" then
			return
		end
		spawnTask(function()
			local lastT = os.clock()
			while app.alive and myClock == clockToken and ((tcObj.base > 0) or (rushState and rushState.active) or (coordState and coordState.active)) do
				waitFrame(0.25)
				if not app.alive or myClock ~= clockToken then break end
				local now = os.clock()
				local dt = now - lastT
				lastT = now
				if coordState and coordState.active then
					coordState.timeLeft = math.max(0, coordState.timeLeft - dt)
					if coordState.timeLeft <= 0 then
						coordState.active = false
						boardView.setSquareIntercept(nil)
						playSound("gameover")
						syncBoard()
						notify(string.format("Coord Drill Over! Score: %d (Best: %d)", coordState.score, coordBest))
					else
						updateSidebar(pos)
					end
				elseif rushState and rushState.active then
					rushState.timeLeft = math.max(0, rushState.timeLeft - dt)
					if rushState.timeLeft <= 0 then
						rushState.active = false
						if puzzleState then puzzleState.solved = true end
						playSound("gameover")
						syncBoard()
						notify(string.format("Puzzle Rush Time's Up! Score: %d (Best: %d)", rushState.score, puzzleRushBest))
					else
						updateSidebar(pos)
					end
				elseif not analysisMode and not isGameEnded() and #historyMoves > 0 and tcObj.base > 0 then
					if pos.side == Engine.WHITE then
						whiteClock = math.max(0, whiteClock - dt)
						if whiteClock <= 0 then
							clockExpiredResult = "0-1"
							playSound("gameover")
							syncBoard()
							notify((twoPlayerMode and relay.enabled) and "White flagged (0-1) — Fair Play unlocked! Click Analyze Game" or "White flagged — 0-1")
							if context.hooks and type(context.hooks.onGameOver) == "function" then
								pcall(context.hooks.onGameOver, "0-1")
							end
							break
						end
					else
						blackClock = math.max(0, blackClock - dt)
						if blackClock <= 0 then
							clockExpiredResult = "1-0"
							playSound("gameover")
							syncBoard()
							notify((twoPlayerMode and relay.enabled) and "Black flagged (1-0) — Fair Play unlocked! Click Analyze Game" or "Black flagged — 1-0")
							if context.hooks and type(context.hooks.onGameOver) == "function" then
								pcall(context.hooks.onGameOver, "1-0")
							end
							break
						end
					end
					if reviewIdx == nil then updateSidebar(pos) end
				end
			end
		end)
	end

	local function commitMove(move)
		local wasLocked = isRelayFairPlayLocked()
		reviewIdx = nil
		reviewData = nil
		boardView.clearArrow()
		boardView.clearMoveBadge()
		local mover = pos.side
		local san = Engine.toSAN(pos, move)
		sanLog[#sanLog + 1] = san
		sanAnnotations[#sanLog] = nil
		historyStates[#historyStates + 1] = Engine.applyMove(pos, move)
		historyMoves[#historyMoves + 1] = move

		if tcObj.inc > 0 and not analysisMode then
			if mover == Engine.WHITE then whiteClock = whiteClock + tcObj.inc
			else blackClock = blackClock + tcObj.inc end
		end

		local k = Engine.positionKey(pos)
		repCounts[k] = (repCounts[k] or 0) + 1

		local status, result = Engine.gameStatus(pos, repCounts)
		if result then
			playSound("gameover")
		elseif status == "check" then
			playSound("check")
		elseif move.flag == "k" or move.flag == "q" then
			playSound("castle")
		elseif move.cap ~= 0 or move.flag == "e" then
			playSound("capture")
		else
			playSound("move")
		end

		syncBoard()

		if context.hooks and type(context.hooks.onMove) == "function" then
			pcall(context.hooks.onMove, {
				uci = Engine.toUCI(move),
				san = san,
				fen = Engine.toFEN(pos),
				ply = #historyMoves,
			})
		end
		if result then
			local fen = Engine.toFEN(pos)
			local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = result })
			vault.recordGame({ pgn = pgn, result = result, preset = currentPreset, fen = fen })
			if wasLocked then
				notify(string.format("Game Over (%s) — Fair Play unlocked! Click Analyze Game", tostring(result)))
			else
				notify(string.format("Game Over (%s) — Click Analyze Game to review", tostring(result)))
			end
			if context.hooks and type(context.hooks.onGameOver) == "function" then
				pcall(context.hooks.onGameOver, result)
			end
		end
		return san, result
	end

	local startRelayPoller
	local onUserMove
	local function executeQueuedPremove()
		if not app.alive or not premovesEnabled or analysisMode or (puzzleState and puzzleState.active) or (mistakeDrill and mistakeDrill.active) or (coordState and coordState.active) or isGameEnded() then
			return false
		end
		local pm = boardView and boardView.getPremove()
		if not pm then return false end
		boardView.clearPremove()
		if humanSide ~= 0 and pos.side ~= humanSide then return false end
		local legal = Engine.legalMoves(pos)
		local matched = nil
		for i = 1, #legal do
			local m = legal[i]
			if m.from == pm.from and m.to == pm.to then
				if not matched or m.promo == (pm.promo or Engine.P_QUEEN) then
					matched = m
				end
			end
		end
		if matched then
			notify("Executed premove " .. Engine.toSAN(pos, matched))
			onUserMove(matched)
			return true
		end
		notify("Premove cancelled (not legal)")
		return false
	end

	local function triggerBotMove(forcePlay)
		if not app.alive or botThinking or isGameEnded() or (puzzleState and puzzleState.active) or (mistakeDrill and mistakeDrill.active) or (coordState and coordState.active) then return false end
		if isRelayFairPlayLocked() then
			if forcePlay then notify("Fair Play: Bot play disabled during live 2P Relay") end
			return false
		end
		if analysisMode and not forcePlay then return false end
		if not forcePlay and (twoPlayerMode or pos.side == humanSide) then return false end

		searchToken = searchToken + 1
		local myToken = searchToken
		botThinking = true
		syncBoard()

		spawnTask(function()
			local best, score, nodes, depth = Engine.search(pos, {
				preset = currentPreset,
				weights = currentWeights,
				repCounts = repCounts,
				useBook = (useBook and not forcePlay and not endgameDrill),
				gambitBook = gambitBook or (currentWeights.id == "aggressive"),
			})
			if not app.alive or myToken ~= searchToken then return end
			botThinking = false
			lastTelemetry = { score = score or 0, depth = depth or 0, nodes = nodes or 0 }
			if best then
				local san = commitMove(best)
				notify(string.format("Bot played %s (d%d, %d nodes)", san, depth or 0, nodes or 0))
				executeQueuedPremove()
			else
				syncBoard()
			end
		end)
		return true
	end

	local function showHintArrow()
		if mistakeDrill and mistakeDrill.active then
			local item = mistakeDrill.items[mistakeDrill.index]
			local m = item and item.bestUCI and Engine.matchUCI(pos, item.bestUCI)
			if m then
				boardView.setArrow(m.from, m.to, currentTheme.accent)
				notify("Mistake Drill Hint: Try " .. tostring(item.bestSAN or Engine.toSAN(pos, m)))
				return true
			end
		end
		if puzzleState and puzzleState.active and not puzzleState.solved then
			local targetPos = (reviewIdx ~= nil) and select(1, buildPositionAt(reviewIdx)) or pos
			local expUCI = puzzleState.puzzle.line[puzzleState.step]
			local m = expUCI and Engine.matchUCI(targetPos, expUCI)
			if m then
				if (puzzleState.hintStage or 0) == 0 then
					puzzleState.hintStage = 1
					boardView.setHintHighlight(m.from)
					notify("Puzzle Hint (1/2): Move piece on " .. Engine.squareName(m.from) .. " (press H again for full move)")
				else
					puzzleState.hintStage = 2
					boardView.clearHintHighlight()
					boardView.setArrow(m.from, m.to, currentTheme.accent)
					notify("Puzzle Hint (2/2): Play " .. Engine.toSAN(targetPos, m))
				end
				return true
			end
		end
		if isRelayFairPlayLocked() then
			notify("Fair Play: Hints are locked during an active 2P Relay game")
			return false
		end
		if isGameEnded() and #historyMoves > 0 then
			return app.reviewGame()
		end
		if botThinking then return false end
		local targetPos = (reviewIdx ~= nil) and select(1, buildPositionAt(reviewIdx)) or pos
		local _, ended = Engine.gameStatus(targetPos, (reviewIdx == nil) and repCounts or nil)
		if ended then return false end
		searchToken = searchToken + 1
		local myToken = searchToken
		botThinking = true
		syncBoard()
		spawnTask(function()
			local res = Engine.analyze(targetPos, {
				timeLimit = 1.0,
				maxDepth = 6,
				weights = currentWeights,
				repCounts = (reviewIdx == nil) and repCounts or nil,
			})
			if not app.alive or myToken ~= searchToken then return end
			botThinking = false
			if isRelayFairPlayLocked() then
				syncBoard()
				return
			end
			lastTelemetry = { score = res.score or 0, depth = res.depth or 0, nodes = res.nodes or 0 }
			updateSidebar(targetPos)
			if res.bestMove then
				boardView.setArrow(res.bestMove.from, res.bestMove.to, currentTheme.accent)
				local pvText = (res.pvSAN and #res.pvSAN > 0) and table.concat(res.pvSAN, " ") or tostring(res.bestSAN)
				notify(string.format("Hint: %s (%+d cp, d%d)", pvText, res.score or 0, res.depth or 0))
			end
		end)
		return true
	end

	startRelayPoller = function()
		relayToken = relayToken + 1
		local myRelay = relayToken
		if not twoPlayerMode or not relay.enabled then return end
		if type(task) ~= "table" or type(task.spawn) ~= "function" or type(task.wait) ~= "function" then
			return
		end
		spawnTask(function()
			while app.alive and myRelay == relayToken and twoPlayerMode and relay.enabled do
				local _, ended = Engine.gameStatus(pos, repCounts)
				if ended or clockExpiredResult then break end
				if humanSide == 0 or pos.side ~= humanSide then
					local mv = relay.pollMove(#historyMoves)
					if not app.alive or myRelay ~= relayToken then break end
					if mv and mv.uci then
						local matched = Engine.matchUCI(pos, mv.uci)
						if matched then
							local san = commitMove(matched)
							notify("Opponent played " .. san)
							executeQueuedPremove()
						end
					end
				end
				waitFrame(1.2)
			end
		end)
	end

	local function revertLastSingleMove()
		if #historyMoves == 0 then return end
		local k = Engine.positionKey(pos)
		if repCounts[k] then
			repCounts[k] = math.max(0, repCounts[k] - 1)
		end
		local m = table.remove(historyMoves)
		local prev = table.remove(historyStates)
		table.remove(sanAnnotations, #sanLog)
		table.remove(sanLog)
		Engine.unmake(pos, m, prev)
	end

	local function loadSinglePuzzleInternal(p)
		local parsed, ferr = Engine.fromFEN(p.fen)
		if not parsed then
			notify("Bad puzzle FEN: " .. tostring(ferr))
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		pos = parsed
		startFEN = p.fen
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		puzzleState = {
			active = true,
			puzzle = p,
			step = 1,
			solved = false,
			busy = false,
			mistakes = 0,
			penalized = false,
			hintStage = 0,
			playerSide = pos.side,
		}
		flipped = (pos.side == Engine.BLACK)
		boardView.clearArrow()
		boardView.clearHintHighlight()
		boardView.clearMoveBadge()
		boardView.clearPremove()
		boardView.clearAnnotations()
		syncBoard()
		return true
	end

	local function loadMistakeItem(idx)
		local item = mistakeDrill.items[idx]
		if not item then
			mistakeDrill.active = false
			syncBoard()
			notify("All mistakes drilled! Great practice!")
			return
		end
		local parsed = Engine.fromFEN(item.preFEN)
		if not parsed then
			mistakeDrill.index = idx + 1
			loadMistakeItem(idx + 1)
			return
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		analysisMode = false
		reviewIdx = nil
		clockExpiredResult = nil
		manualGameResult = nil
		pos = parsed
		startFEN = item.preFEN
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		flipped = (item.side == Engine.BLACK)
		boardView.clearArrow()
		boardView.clearHintHighlight()
		boardView.clearMoveBadge()
		syncBoard()
		notify(string.format("Mistake %d/%d: Find better than %s (%s)", idx, #mistakeDrill.items, item.badSAN, item.label))
	end

	onUserMove = function(move)
		if botThinking or clockExpiredResult then return end

		if mistakeDrill and mistakeDrill.active then
			local item = mistakeDrill.items[mistakeDrill.index]
			if not item then return end
			local playedUCI = Engine.toUCI(move)
			commitMove(move)
			local st = Engine.gameStatus(pos, repCounts)
			local solved = (playedUCI == item.bestUCI) or (st == "checkmate")
			if not solved then
				local afterAna = Engine.analyze(pos, { maxDepth = 3, timeLimit = 0.14, weights = currentWeights })
				local afterMover = -(afterAna.score or 0)
				local wpAfter = Engine.winProbability(afterMover)
				if wpAfter >= (item.bestWinProb - 4.0) then
					solved = true
				end
			end
			if solved then
				mistakeDrill.fixed = mistakeDrill.fixed + 1
				mistakeDrill.index = mistakeDrill.index + 1
				if mistakeDrill.index > #mistakeDrill.items then
					local total = #mistakeDrill.items
					mistakeDrill.active = false
					syncBoard()
					notify(string.format("Mistake Drill Complete! Fixed %d/%d", total, total))
				else
					loadMistakeItem(mistakeDrill.index)
				end
			else
				revertLastSingleMove()
				syncBoard()
				notify("Still drops advantage (like " .. item.badSAN .. ") — try again! (H for hint)")
			end
			return
		end

		if puzzleState and puzzleState.active then
			if puzzleState.solved then
				notify("Puzzle solved! Run 'Next Tactical Puzzle' (or press N)")
				return
			end
			if puzzleState.busy then return end
			local p = puzzleState.puzzle
			local expectedUCI = p.line[puzzleState.step]
			local playedUCI = Engine.toUCI(move)
			commitMove(move)
			local st = Engine.gameStatus(pos, repCounts)
			if playedUCI == expectedUCI or st == "checkmate" then
				puzzleState.hintStage = 0
				boardView.clearHintHighlight()
				puzzleState.step = puzzleState.step + 1
				if puzzleState.step > #p.line or st == "checkmate" then
					puzzleState.solved = true
					if rushState and rushState.active then
						rushState.score = rushState.score + 1
						if rushState.score > puzzleRushBest then
							puzzleRushBest = rushState.score
							vault.setSetting("puzzleRushBest", puzzleRushBest)
						end
						rushState.index = rushState.index + 1
						local nextP = Engine.Puzzles.get(rushState.index)
						if nextP and loadSinglePuzzleInternal(nextP) then
							notify(string.format("Rush +1! Score: %d (Best %d) | %d♥ left", rushState.score, puzzleRushBest, rushState.strikes))
						else
							syncBoard()
						end
					else
						if puzzleState.mistakes == 0 then
							puzzleRating = puzzleRating + 16
							puzzleStreak = puzzleStreak + 1
						else
							puzzleRating = puzzleRating + 5
						end
						vault.setSetting("puzzleRating", puzzleRating)
						vault.setSetting("puzzleStreak", puzzleStreak)
						syncBoard()
						notify(string.format("Puzzle Solved! Rating %d | Streak %d (N for next)", puzzleRating, puzzleStreak))
					end
				else
					local replyUCI = p.line[puzzleState.step]
					puzzleState.step = puzzleState.step + 1
					puzzleState.busy = true
					syncBoard()
					spawnTask(function()
						if type(task) == "table" and type(task.wait) == "function" then
							waitFrame(0.22)
						end
						if not app.alive or not puzzleState or not puzzleState.active then return end
						puzzleState.busy = false
						local replyMove = Engine.matchUCI(pos, replyUCI)
						if replyMove then
							commitMove(replyMove)
							notify(string.format("Good move! Find step %d/%d", math.ceil(puzzleState.step / 2), math.ceil(#p.line / 2)))
						else
							syncBoard()
						end
					end)
				end
			else
				if rushState and rushState.active then
					rushState.strikes = rushState.strikes - 1
					revertLastSingleMove()
					if rushState.strikes <= 0 then
						rushState.active = false
						puzzleState.solved = true
						playSound("gameover")
						syncBoard()
						notify(string.format("Puzzle Rush Over (3 strikes)! Score: %d (Best: %d)", rushState.score, puzzleRushBest))
					else
						rushState.index = rushState.index + 1
						local nextP = Engine.Puzzles.get(rushState.index)
						if nextP and loadSinglePuzzleInternal(nextP) then
							notify(string.format("Strike! %d♥ left — Next puzzle", rushState.strikes))
						else
							syncBoard()
						end
					end
				else
					if not puzzleState.penalized then
						puzzleState.penalized = true
						puzzleRating = math.max(400, puzzleRating - 10)
						puzzleStreak = 0
						vault.setSetting("puzzleRating", puzzleRating)
						vault.setSetting("puzzleStreak", puzzleStreak)
					end
					puzzleState.mistakes = puzzleState.mistakes + 1
					revertLastSingleMove()
					syncBoard()
					notify("Not the best move — try again! (Press H for hint)")
				end
			end
			return
		end

		local san, result = commitMove(move)
		if analysisMode then return end
		if twoPlayerMode and relay.enabled then
			spawnTask(function()
				local ok, errMsg = relay.sendMove({
					ply = #historyMoves,
					uci = Engine.toUCI(move),
					san = san,
					fen = Engine.toFEN(pos),
				})
				notify(ok and ("Sent " .. san .. " to relay") or ("Relay error: " .. tostring(errMsg)))
			end)
			if not result then startRelayPoller() end
		elseif not result and not twoPlayerMode then
			triggerBotMove()
		end
	end

	boardView = BoardUI.create(boardHolder, {
		theme = currentTheme,
		flipped = flipped,
		humanSide = (analysisMode or twoPlayerMode) and 0 or humanSide,
		assetBaseUrl = context.assetBaseUrl,
		assetCacheDir = context.assetCacheDir,
		disableCustomAssets = context.disableCustomAssets,
		assets = context.assets,
		track = win.track,
		onMove = onUserMove,
		onPremove = function(pm)
			if pm then
				notify(string.format("Premove queued: %s -> %s (right-click to cancel)", Engine.squareName(pm.from), Engine.squareName(pm.to)))
			else
				notify("Premove cleared")
			end
		end,
	})

	local function clearTrainingModes()
		puzzleState = nil
		rushState = nil
		mistakeDrill = nil
		endgameDrill = nil
		if coordState then
			coordState = nil
		end
		if boardView then
			boardView.setSquareIntercept(nil)
			boardView.clearFlash()
			boardView.clearHintHighlight()
			boardView.clearPremove()
			boardView.clearAnnotations()
		end
	end

	function app.newGame()
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		lastTelemetry = { score = 0, depth = 0, nodes = 0 }
		analysisLineText = ""
		whiteClock, blackClock = tcObj.base, tcObj.base
		boardView.clearArrow()
		boardView.clearMoveBadge()
		if twoPlayerMode and relay.enabled and relay.mode == "file" then
			relay.reset()
		else
			relay.lastPly = 0
		end
		syncBoard()
		startClockLoop()
		notify("Started new game")
		if twoPlayerMode then
			startRelayPoller()
		elseif not analysisMode and pos.side ~= humanSide then
			triggerBotMove()
		end
	end

	function app.undo()
		if botThinking then
			searchToken = searchToken + 1
			botThinking = false
		end
		if (puzzleState and puzzleState.active) or (mistakeDrill and mistakeDrill.active) or (coordState and coordState.active) then
			notify("Cannot undo mid-drill (start a new game or pick next drill)")
			return
		end
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		boardView.clearArrow()
		boardView.clearMoveBadge()
		boardView.clearPremove()
		local steps = (not analysisMode and not twoPlayerMode and pos.side == humanSide and #historyMoves >= 2) and 2 or 1
		if #historyMoves == 0 then
			notify("Nothing to undo")
			return
		end
		for _ = 1, math.min(steps, #historyMoves) do
			local k = Engine.positionKey(pos)
			if repCounts[k] then
				repCounts[k] = math.max(0, repCounts[k] - 1)
			end
			local m = table.remove(historyMoves)
			local prev = table.remove(historyStates)
			table.remove(sanAnnotations, #sanLog)
			table.remove(sanLog)
			Engine.unmake(pos, m, prev)
		end
		syncBoard()
		notify("Undid move")
	end

	function app.resign()
		local over = isGameEnded()
		if over then
			notify("Game is already finished")
			return false
		end
		local losingSide = twoPlayerMode and pos.side or humanSide
		manualGameResult = (losingSide == Engine.WHITE) and "0-1" or "1-0"
		playSound("gameover")
		syncBoard()
		local msg = (twoPlayerMode and relay.enabled)
			and string.format("Resigned (%s) — Fair Play unlocked! Click Analyze Game", manualGameResult)
			or string.format("Game Over (%s) — Click Analyze Game to review", manualGameResult)
		notify(msg)
		if context.hooks and type(context.hooks.onGameOver) == "function" then
			pcall(context.hooks.onGameOver, manualGameResult)
		end
		return true
	end

	function app.setTwoPlayerMode(enabled, cfg)
		twoPlayerMode = (enabled == true)
		if cfg then
			relay.configure(cfg)
		end
		if twoPlayerMode then
			enforceRelayFairPlay(false)
			startRelayPoller()
			notify(isRelayFairPlayLocked()
				and ("2P Relay Active (" .. relay.roomId .. ") — Fair Play Lock ON")
				or ("Mode: 2-Player (" .. relay.roomId .. ")"))
		else
			relayToken = relayToken + 1
			notify("Mode: Player vs Bot")
		end
		syncBoard()
	end

	function app.swapSide()
		if botThinking then
			searchToken = searchToken + 1
			botThinking = false
		end
		humanSide = -humanSide
		flipped = (humanSide == Engine.BLACK)
		vault.setSetting("flipped", flipped)
		syncBoard()
		notify(humanSide == Engine.WHITE and "Playing as White (White bottom)" or "Playing as Black (Black bottom)")
		if twoPlayerMode then
			startRelayPoller()
		elseif not analysisMode and pos.side ~= humanSide then
			triggerBotMove()
		end
	end

	function app.rotateBoard()
		flipped = not flipped
		vault.setSetting("flipped", flipped)
		boardView.setFlipped(flipped)
		notify(flipped and "Board view: Black bottom" or "Board view: White bottom")
	end

	-- Flip Side button / SDK Flip: in Bot mode swaps player White <-> Black AND flips board!
	-- In 2P Relay or Analysis mode, rotates visual board orientation.
	function app.flipBoard()
		if not twoPlayerMode and not analysisMode then
			app.swapSide()
		else
			app.rotateBoard()
		end
	end

	function app.toggleAnalysis()
		if not analysisMode and isRelayFairPlayLocked() then
			notify("Fair Play: Live Analysis disabled during live 2P Relay (unlocks at Game Over)")
			return false
		end
		analysisMode = not analysisMode
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		analysisLineText = ""
		if not analysisMode then
			boardView.clearArrow()
		end
		refreshAnalyzeButtonStyle()
		syncBoard()
		notify(analysisMode and "Analysis Mode ON (Free move + live engine)" or "Analysis Mode OFF")
		if not analysisMode and not twoPlayerMode and reviewIdx == nil and pos.side ~= humanSide then
			triggerBotMove()
		end
		return true
	end

	function app.reviewGame(opts)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Analyze Game unlocks automatically once the Relay game ends")
			return false
		end
		if #historyMoves == 0 then
			notify("Play or import a game first to review")
			return false
		end
		if botThinking then
			searchToken = searchToken + 1
			botThinking = false
		end
		opts = opts or {}
		analysisToken = analysisToken + 1
		local myAna = analysisToken
		notify("Analyzing game (" .. tostring(#historyMoves) .. " plies)...")

		local syncResult = nil
		spawnTask(function()
			local yieldFn = nil
			if type(task) == "table" and type(task.wait) == "function" then
				yieldFn = function() waitFrame(0) end
			end
			local rev = Engine.reviewGame(historyMoves, {
				startFEN = startFEN,
				maxDepth = opts.maxDepth or 4,
				timeLimit = opts.timeLimit or 0.18,
				weights = currentWeights,
				yield = yieldFn,
				isCancelled = function()
					return (not app.alive) or (myAna ~= analysisToken) or isRelayFairPlayLocked()
				end,
				onProgress = function(i, total)
					if app.alive and myAna == analysisToken then
						notify(string.format("Analyzing game... %d / %d", i, total))
					end
				end,
			})
			if not rev or not app.alive or myAna ~= analysisToken or isRelayFairPlayLocked() then
				return
			end
			reviewData = rev
			syncResult = rev
			for i = 1, #rev.moves do
				local rm = rev.moves[i]
				if rm.classId == "good" or rm.classId == "excellent" then
					sanAnnotations[i] = ""
				else
					sanAnnotations[i] = rm.symbol or ""
				end
			end
			syncBoard()
			local wc, bc = rev.white.counts, rev.black.counts
			local function tot(k) return (wc[k] or 0) + (bc[k] or 0) end
			notify(string.format(
				"Analyze Game: W %.1f%% | B %.1f%% (!!:%d !:%d ?:%d ??:%d)",
				rev.white.accuracy, rev.black.accuracy,
				tot("brilliant"), tot("great"), tot("mistake"), tot("blunder")
			))
		end)
		return true, syncResult
	end

	function app.stepError(dir)
		if not reviewData or #historyMoves == 0 then
			notify("Run 'Analyze Game' first")
			return
		end
		local stepDir = (dir and dir < 0) and -1 or 1
		local cur = (reviewIdx ~= nil) and reviewIdx or (stepDir < 0 and (#historyMoves + 1) or 0)
		local i = cur + stepDir
		while i >= 1 and i <= #historyMoves do
			local info = reviewData.moves[i]
			if info and (info.classId == "brilliant" or info.classId == "great"
				or info.classId == "inaccuracy" or info.classId == "mistake" or info.classId == "blunder") then
				reviewIdx = (i >= #historyMoves) and nil or i
				syncBoard()
				notify(string.format("#%d %s (%s %s)", i, info.san, info.label, info.symbol))
				return
			end
			i = i + stepDir
		end
		notify("No more notable moves in that direction")
	end

	function app.setPreset(presetId)
		local p = Engine.preset(presetId)
		currentPreset = p.id
		vault.setSetting("preset", currentPreset)
		updateSidebar(pos)
		notify("Difficulty: " .. p.label)
	end

	function app.setTimeControl(tcId)
		tcObj = getTC(tcId)
		timeControlId = tcObj.id
		vault.setSetting("timeControl", timeControlId)
		whiteClock, blackClock = tcObj.base, tcObj.base
		clockExpiredResult = nil
		startClockLoop()
		syncBoard()
		notify("Clock: " .. tcObj.label)
	end

	function app.setTheme(themeId)
		currentTheme = Mods.getTheme(themeId)
		vault.setSetting("theme", currentTheme.id)
		win.applyTheme(currentTheme)
		boardView.applyTheme(currentTheme)
		evalStroke.Color = Win.color3(currentTheme.border)
		rightPane.BackgroundColor3 = Win.color3(currentTheme.panelBg)
		sideStroke.Color = Win.color3(currentTheme.border)
		statusTitle.TextColor3 = Win.color3(currentTheme.text)
		metaLabel.TextColor3 = Win.color3(currentTheme.mutedText)
		openingLabel.TextColor3 = Win.color3(currentTheme.accent)
		clockCapLabel.TextColor3 = Win.color3(currentTheme.text)
		toastLabel.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		toastLabel.TextColor3 = Win.color3(currentTheme.accent)
		moveScroll.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		moveText.TextColor3 = Win.color3(currentTheme.text)
		reviewSummaryBox.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		rss.Color = Win.color3(currentTheme.border)
		reviewSummaryLabel.TextColor3 = Win.color3(currentTheme.text)
		for _, item in ipairs(actionButtons) do
			item.btn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
			item.btn.TextColor3 = Win.color3(currentTheme.text)
			item.stroke.Color = Win.color3(currentTheme.border)
		end
		refreshAnalyzeButtonStyle()
		if app.palette then app.palette.applyTheme(currentTheme) end
		notify("Theme: " .. currentTheme.name)
	end

	function app.setWeights(weightId)
		currentWeights = Mods.getWeights(weightId)
		vault.setSetting("weights", currentWeights.id)
		updateSidebar(pos)
		notify("PST Profile: " .. (currentWeights.name or currentWeights.id))
	end

	function app.importFEN(fen)
		local parsed, ferr = Engine.fromFEN(fen)
		if not parsed then
			notify("Invalid FEN: " .. tostring(ferr))
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()
		pos = parsed
		startFEN = fen
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		boardView.clearArrow()
		boardView.clearMoveBadge()
		syncBoard()
		notify("Imported FEN position")
		return true
	end

	function app.importPGN(pgn)
		local parsed, perr = Engine.importPGN(pgn)
		if not parsed then
			notify("Invalid PGN: " .. tostring(perr))
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()
		pos = parsed.startFEN and Engine.fromFEN(parsed.startFEN) or Engine.initialPosition()
		startFEN = parsed.startFEN
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		boardView.clearArrow()
		boardView.clearMoveBadge()
		for i = 1, #parsed.moves do
			local m = parsed.moves[i]
			sanLog[#sanLog + 1] = Engine.toSAN(pos, m)
			historyStates[#historyStates + 1] = Engine.applyMove(pos, m)
			historyMoves[#historyMoves + 1] = m
			local k = Engine.positionKey(pos)
			repCounts[k] = (repCounts[k] or 0) + 1
		end
		syncBoard()
		notify("Imported PGN (" .. tostring(#historyMoves) .. " plies)")
		return true
	end

	function app.setPremovesEnabled(flag)
		premovesEnabled = (flag == true)
		vault.setSetting("premovesEnabled", premovesEnabled)
		if not premovesEnabled then
			boardView.clearPremove()
		end
		syncBoard()
		notify(premovesEnabled and "Premoves ON" or "Premoves OFF")
	end

	function app.toggleBlindfold(flag)
		local nextVal = (flag ~= nil) and (flag == true) or (not boardView.isBlindfold())
		boardView.setBlindfold(nextVal)
		notify(nextVal and "Blindfold Mode ON (press B to reveal)" or "Blindfold Mode OFF")
		return nextVal
	end

	function app.startPuzzle(idOrIdx)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Puzzle Trainer disabled during an active 2P Relay game")
			return false
		end
		local p = (idOrIdx ~= nil) and Engine.Puzzles.get(idOrIdx) or Engine.Puzzles.get(puzzleCursor + 1)
		if not p then
			notify("Puzzle not found: " .. tostring(idOrIdx))
			return false
		end
		clearTrainingModes()
		if not loadSinglePuzzleInternal(p) then
			return false
		end
		notify(string.format("Puzzle: %s (%s · %d) — Find best move!", p.title, p.theme, p.rating))
		return true
	end

	function app.nextPuzzle()
		puzzleCursor = (puzzleCursor % Engine.Puzzles.count()) + 1
		vault.setSetting("puzzleCursor", puzzleCursor)
		return app.startPuzzle(puzzleCursor)
	end

	function app.startPuzzleRush(durationSec)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Puzzle Rush disabled during an active 2P Relay game")
			return false
		end
		clearTrainingModes()
		rushState = {
			active = true,
			timeLeft = durationSec or 180,
			strikes = 3,
			score = 0,
			index = 1,
		}
		local firstP = Engine.Puzzles.get(1)
		if not firstP or not loadSinglePuzzleInternal(firstP) then
			rushState = nil
			return false
		end
		startClockLoop()
		notify(string.format("Puzzle Rush Started! %.0fs · 3 strikes (Best %d)", rushState.timeLeft, puzzleRushBest))
		return true
	end

	function app.startCoordDrill(durationSec, fixedSeedSq)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Coordinate Drill disabled during an active 2P Relay game")
			return false
		end
		clearTrainingModes()
		local function pickNextSq(prevSq)
			local s = math.random(0, 63)
			if s == prevSq then s = (s + 7) % 64 end
			return s
		end
		coordState = {
			active = true,
			timeLeft = durationSec or 30,
			score = 0,
			misses = 0,
			target = (fixedSeedSq ~= nil) and fixedSeedSq or pickNextSq(-1),
		}
		boardView.setSquareIntercept(function(clickedSq)
			if not coordState or not coordState.active then return end
			if clickedSq == coordState.target then
				coordState.score = coordState.score + 1
				if coordState.score > coordBest then
					coordBest = coordState.score
					vault.setSetting("coordBest", coordBest)
				end
				playSound("move")
				boardView.flashSquare(clickedSq, { 95, 190, 95 })
				coordState.target = pickNextSq(coordState.target)
				updateSidebar(pos)
			else
				coordState.misses = coordState.misses + 1
				playSound("check")
				boardView.flashSquare(clickedSq, { 202, 52, 49 })
				updateSidebar(pos)
			end
		end)
		syncBoard()
		startClockLoop()
		notify("Coord Vision Drill: Click the named square on the board!")
		return true
	end

	function app.stopCoordDrill()
		if coordState then
			coordState.active = false
		end
		coordState = nil
		boardView.setSquareIntercept(nil)
		boardView.clearFlash()
		syncBoard()
		notify("Stopped Coordinate Vision Drill")
	end

	function app.startEndgameDrill(idOrIdx)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Endgame Drill disabled during an active 2P Relay game")
			return false
		end
		local eg = Engine.Puzzles.getEndgame(idOrIdx or 1)
		if not eg then
			notify("Endgame drill not found: " .. tostring(idOrIdx))
			return false
		end
		local parsed, ferr = Engine.fromFEN(eg.fen)
		if not parsed then
			notify("Bad endgame FEN: " .. tostring(ferr))
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()
		endgameDrill = { active = true, item = eg }
		pos = parsed
		startFEN = eg.fen
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		humanSide = pos.side
		flipped = (humanSide == Engine.BLACK)
		whiteClock, blackClock = tcObj.base, tcObj.base
		boardView.clearArrow()
		boardView.clearMoveBadge()
		syncBoard()
		startClockLoop()
		notify(string.format("Endgame: %s (%s)", eg.title, eg.goal))
		return true
	end

	function app.startMistakeDrills()
		if isRelayFairPlayLocked() then
			notify("Fair Play: Mistake Drill unlocks at Game Over")
			return false
		end
		if not reviewData or not reviewData.moves or #reviewData.moves == 0 then
			notify("Run 'Analyze Game' first to collect mistakes")
			return false
		end
		local items = {}
		local walkPos = startFEN and Engine.fromFEN(startFEN) or Engine.initialPosition()
		for i = 1, #historyMoves do
			local rm = reviewData.moves[i]
			if rm and (rm.classId == "mistake" or rm.classId == "blunder") then
				local preMoveEval = (rm.side == Engine.WHITE) and rm.beforeWhiteCp or -rm.beforeWhiteCp
				items[#items + 1] = {
					ply = i,
					preFEN = Engine.toFEN(walkPos),
					badSAN = rm.san,
					badUCI = rm.uci,
					label = rm.label,
					bestUCI = rm.bestUCI,
					bestSAN = rm.bestSAN,
					side = rm.side,
					bestWinProb = Engine.winProbability(preMoveEval),
				}
			end
			Engine.applyMove(walkPos, historyMoves[i])
		end
		if #items == 0 then
			notify("Clean game! Zero mistakes or blunders to drill.")
			return false
		end
		clearTrainingModes()
		mistakeDrill = {
			active = true,
			index = 1,
			fixed = 0,
			items = items,
		}
		loadMistakeItem(1)
		return true
	end

	function app.startOpeningPractice(uciLine, label, sideToPlay)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Opening Practice disabled during an active 2P Relay game")
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		for tok in tostring(uciLine or ""):gmatch("%S+") do
			local m = Engine.matchUCI(pos, tok)
			if not m then break end
			sanLog[#sanLog + 1] = Engine.toSAN(pos, m)
			historyStates[#historyStates + 1] = Engine.applyMove(pos, m)
			historyMoves[#historyMoves + 1] = m
			local k = Engine.positionKey(pos)
			repCounts[k] = (repCounts[k] or 0) + 1
		end
		if sideToPlay ~= nil then
			humanSide = sideToPlay
		else
			humanSide = pos.side
		end
		flipped = (humanSide == Engine.BLACK)
		whiteClock, blackClock = tcObj.base, tcObj.base
		boardView.clearArrow()
		boardView.clearMoveBadge()
		syncBoard()
		startClockLoop()
		notify("Practicing: " .. tostring(label or "Opening") .. " vs " .. Engine.preset(currentPreset).label)
		if pos.side ~= humanSide then
			triggerBotMove()
		end
		return true
	end

	function app.getState()
		return {
			humanSide = humanSide,
			flipped = flipped,
			preset = currentPreset,
			analysisMode = analysisMode,
			twoPlayerMode = twoPlayerMode,
			relayLocked = isRelayFairPlayLocked(),
			gameOver = isGameEnded(),
			premovesEnabled = premovesEnabled,
			premove = boardView and boardView.getPremove() or nil,
			blindfold = boardView and boardView.isBlindfold() or false,
			puzzle = puzzleState and {
				id = puzzleState.puzzle.id,
				title = puzzleState.puzzle.title,
				solved = puzzleState.solved,
				mistakes = puzzleState.mistakes,
				step = puzzleState.step,
				rating = puzzleRating,
				streak = puzzleStreak,
			} or nil,
			rush = rushState and {
				active = rushState.active,
				score = rushState.score,
				strikes = rushState.strikes,
				best = puzzleRushBest,
				timeLeft = rushState.timeLeft,
			} or nil,
			coord = coordState and {
				active = coordState.active,
				score = coordState.score,
				misses = coordState.misses,
				best = coordBest,
				target = Engine.squareName(coordState.target),
			} or nil,
			mistakeDrill = mistakeDrill and {
				active = mistakeDrill.active,
				index = mistakeDrill.index,
				fixed = mistakeDrill.fixed,
				total = #mistakeDrill.items,
			} or nil,
			endgame = endgameDrill and endgameDrill.item or nil,
			reviewSummary = reviewData,
			opening = Engine.detectOpening(historyMoves, startFEN, reviewIdx),
		}
	end

	function app.stepReview(delta)
		if #historyMoves == 0 then return end
		if delta == "start" then
			reviewIdx = 0
		elseif delta == "end" then
			reviewIdx = nil
		elseif type(delta) == "number" then
			local base = (reviewIdx ~= nil) and reviewIdx or #historyMoves
			local nextIdx = math.max(0, math.min(#historyMoves, base + delta))
			reviewIdx = (nextIdx >= #historyMoves) and nil or nextIdx
		end
		syncBoard()
		local activeIdx = (reviewIdx ~= nil) and reviewIdx or #historyMoves
		if reviewIdx ~= nil then
			local info = reviewData and reviewData.moves[activeIdx]
			if info then
				local bestExtra = (info.bestSAN and info.bestSAN ~= info.san and (info.classId == "inaccuracy" or info.classId == "mistake" or info.classId == "blunder"))
					and (" · Best: " .. info.bestSAN) or ""
				notify(string.format("#%d %s (%s%s)%s", activeIdx, info.san, info.label, info.symbol ~= "" and (" " .. info.symbol) or "", bestExtra))
			else
				notify(string.format("Review: ply %d / %d", reviewIdx, #historyMoves))
			end
		else
			notify("Returned to live position")
		end
	end

	function app.unload()
		if not app.alive then return end
		app.alive = false
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		relayToken = relayToken + 1
		clockToken = clockToken + 1
		botThinking = false
		win.destroy()
		if type(context.onUnload) == "function" then
			pcall(context.onUnload)
		end
	end

	local function buildLevelSubmenu()
		local sub = {}
		for _, preset in ipairs(Engine.PRESETS) do
			local activeTag = (preset.id == currentPreset) and " [ACTIVE]" or ""
			sub[#sub + 1] = {
				category = "AI ELO",
				label = preset.label .. activeTag,
				keywords = "elo bot level difficulty " .. preset.id,
				run = function() app.setPreset(preset.id) end,
			}
		end
		return sub
	end

	local function buildPuzzleSubmenu()
		local sub = {
			{
				category = "Trainer",
				label = string.format("Next Puzzle (Rating %d · Streak %d)", puzzleRating, puzzleStreak),
				keywords = "next puzzle trainer rating",
				run = app.nextPuzzle,
			},
			{
				category = "Trainer",
				label = string.format("Start Puzzle Rush 3:00 (Best %d)", puzzleRushBest),
				keywords = "puzzle rush timed sprint strikes",
				run = function() app.startPuzzleRush(180) end,
			},
			{
				category = "Trainer",
				label = string.format("Matched Puzzle (~%d Rating)", puzzleRating),
				keywords = "matched rating puzzle",
				run = function()
					local p = Engine.Puzzles.byRating(puzzleRating)
					if p then app.startPuzzle(p.id) end
				end,
			},
		}
		for idx, p in ipairs(Engine.Puzzles.list()) do
			sub[#sub + 1] = {
				category = p.theme,
				label = string.format("#%d %s (%d)", idx, p.title, p.rating),
				keywords = p.id .. " " .. p.theme .. " " .. p.title .. " " .. tostring(p.rating),
				run = function() app.startPuzzle(p.id) end,
			}
		end
		return sub
	end

	local function buildEndgameSubmenu()
		local sub = {}
		for idx, eg in ipairs(Engine.Puzzles.listEndgames()) do
			sub[#sub + 1] = {
				category = eg.category,
				label = string.format("#%d %s (%s)", idx, eg.title, eg.goal),
				keywords = eg.id .. " " .. eg.category .. " " .. eg.title .. " endgame",
				run = function() app.startEndgameDrill(eg.id) end,
			}
		end
		return sub
	end

	local function buildOpeningSubmenu()
		local sub = {}
		local all = Engine.listOpenings()
		for i = 1, #all do
			local op = all[i]
			local playAsBlack = (op.plyCount % 2 == 1)
			local sideLabel = playAsBlack and "Black" or "White"
			local sideNum = playAsBlack and Engine.BLACK or Engine.WHITE
			sub[#sub + 1] = {
				category = op.eco,
				label = string.format("%s · %s (Play %s)", op.eco, op.name, sideLabel),
				keywords = op.eco .. " " .. op.name .. " " .. op.uciLine .. " opening gambit",
				run = function()
					app.startOpeningPractice(op.uciLine, op.eco .. " " .. op.name, sideNum)
				end,
			}
		end
		return sub
	end

	-- Review controls bar
	makeStyledButton(reviewBar, "|<", function() app.stepReview("start") end)
	makeStyledButton(reviewBar, "<",  function() app.stepReview(-1) end)
	makeStyledButton(reviewBar, ">",  function() app.stepReview(1) end)
	makeStyledButton(reviewBar, ">|", function() app.stepReview("end") end)

	-- 3x2 Action buttons
	makeStyledButton(btnGrid, "New Game", app.newGame)
	makeStyledButton(btnGrid, "Undo", app.undo)
	makeStyledButton(btnGrid, "Flip Side", app.flipBoard)
	analyzeBtn = makeStyledButton(btnGrid, "Analyze", app.toggleAnalysis)
	hintBtn = makeStyledButton(btnGrid, "Hint", showHintArrow)
	makeStyledButton(btnGrid, "Level", function()
		app.palette.openSubmenu("Change Bot AI Difficulty", buildLevelSubmenu, "Filter bot level...")
	end)
	refreshAnalyzeButtonStyle()

	local function buildCommands()
		local locked = isRelayFairPlayLocked()
		local lockTag = locked and " [LOCKED in Live Relay]" or ""
		local cmds = {
			{
				category = "AI ELO",
				label = "Change Bot Difficulty / Level...",
				keywords = "bot ai elo level strength depth difficulty",
				placeholder = "Choose bot ELO preset...",
				submenu = buildLevelSubmenu,
			},
			{
				category = "Analysis",
				label = (analysisMode and "Disable Live Analysis Mode" or "Enable Live Analysis Mode") .. lockTag,
				keywords = "analyze engine eval pv arrow stockfish fairplay",
				run = app.toggleAnalysis,
			},
			{
				category = "Analysis",
				label = "Analyze Game (Brilliant, Great, Mistake, Blunder, Accuracy)" .. lockTag,
				keywords = "analyze game review accuracy brilliant great blunder mistake book",
				run = app.reviewGame,
			},
			{
				category = "Analysis",
				label = "Review: Jump to Next Key Move (!! / ! / ? / ??)",
				keywords = "next blunder mistake brilliant great jump review",
				run = function() app.stepError(1) end,
			},
			{
				category = "Analysis",
				label = "Review: Jump to Previous Key Move (!! / ! / ? / ??)",
				keywords = "prev previous blunder mistake brilliant great jump review",
				run = function() app.stepError(-1) end,
			},
			{
				category = "Analysis",
				label = "Learn From Your Mistakes (Drill Blunders & Mistakes)" .. lockTag,
				keywords = "learn mistakes drill blunder fix trainer review",
				run = app.startMistakeDrills,
			},
			{
				category = "Puzzles",
				label = "Next Tactical Puzzle (Matched / Sequential)" .. lockTag,
				keywords = "puzzle tactics mate fork checkmate trainer",
				run = app.nextPuzzle,
			},
			{
				category = "Puzzles",
				label = string.format("Start Puzzle Rush 3:00 (Best %d)%s", puzzleRushBest, lockTag),
				keywords = "puzzle rush sprint timed 3 strikes",
				run = function() app.startPuzzleRush(180) end,
			},
			{
				category = "Puzzles",
				label = "Browse Curated Tactical Puzzles (" .. tostring(Engine.Puzzles.count()) .. " Verified)..." .. lockTag,
				keywords = "puzzle list theme mate fork pin skewer smothered",
				placeholder = "Search puzzle by theme, title, or rating...",
				submenu = buildPuzzleSubmenu,
			},
			{
				category = "Endgames",
				label = "Practice Theoretical Endgames vs Bot..." .. lockTag,
				keywords = "endgame lucena philidor opposition rook queen pawn drill",
				placeholder = "Choose endgame study (Lucena, Philidor, Opposition)...",
				submenu = buildEndgameSubmenu,
			},
			{
				category = "Openings",
				label = "Practice Opening / Gambit vs Bot (" .. tostring(Engine.openingCount()) .. " Lines)..." .. lockTag,
				keywords = "opening gambit practice eco sicilian italian fried liver stafford alien",
				placeholder = "Search any ECO opening or gambit (e.g. Gambit, Sicilian, London)...",
				submenu = buildOpeningSubmenu,
			},
			{
				category = "Vision",
				label = (coordState and coordState.active) and "Stop Coordinate Vision Drill" or string.format("Coordinate Vision Drill 30s (Best %d)%s", coordBest, lockTag),
				keywords = "coordinates vision board squares speed drill trainer",
				run = function()
					if coordState and coordState.active then
						app.stopCoordDrill()
					else
						app.startCoordDrill(30)
					end
				end,
			},
			{
				category = "Vision",
				label = (boardView and boardView.isBlindfold()) and "Disable Blindfold Board Mode (B)" or "Enable Blindfold Board Mode (B)",
				keywords = "blindfold hide pieces visualization trainer",
				run = function() app.toggleBlindfold() end,
			},
			{
				category = "Game",
				label = premovesEnabled and "Disable Move Premoves" or "Enable Move Premoves",
				keywords = "premove queue fast blitz bullet",
				run = function() app.setPremovesEnabled(not premovesEnabled) end,
			},
			{
				category = "Game",
				label = "Clear Board Arrows & Highlights (Esc)",
				keywords = "clear annotations right click arrow highlight",
				run = function()
					boardView.clearAnnotations()
					boardView.clearPremove()
					notify("Cleared board annotations")
				end,
			},
			{ category = "Game", label = "Swap Player Side (White / Black)", keywords = "color play black white flip side", run = app.swapSide },
			{ category = "Game", label = "Rotate Board View Only", keywords = "flip rotate orientation view", run = app.rotateBoard },
			{ category = "Game", label = "New Game", keywords = "reset restart", run = app.newGame },
			{ category = "Game", label = "Undo Last Move", keywords = "takeback", run = app.undo },
			{ category = "Game", label = "Resign Game (Unlock Post-Game Review)", keywords = "resign forfeit quit end", run = app.resign },
			{ category = "Game", label = "Show Hint Arrow (Best Move)" .. lockTag, keywords = "hint best move arrow", run = showHintArrow },
			{
				category = "Game",
				label = "Force Bot Move Now",
				keywords = "ai play move force bot",
				run = function()
					if not botThinking then triggerBotMove(true) end
				end,
			},
			{
				category = "Audio",
				label = soundMuted and "Unmute Move Sounds" or "Mute Move Sounds",
				keywords = "sound audio sfx mute",
				run = function()
					soundMuted = not soundMuted
					vault.setSetting("soundMuted", soundMuted)
					notify(soundMuted and "Sounds muted" or "Sounds enabled")
				end,
			},
			{
				category = "Book",
				label = useBook and "Disable Opening Book" or "Enable Opening Book",
				keywords = "opening book bot variety",
				run = function()
					useBook = not useBook
					vault.setSetting("useBook", useBook)
					notify(useBook and "Opening book enabled" or "Opening book disabled")
				end,
			},
			{
				category = "Book",
				label = gambitBook and "Book Style: Switch to Mainline Theory" or "Book Style: Enable Sharp Gambits (Alien/Evans/Morra)",
				keywords = "gambit aggressive alien martian evans king morra stafford",
				run = function()
					gambitBook = not gambitBook
					vault.setSetting("gambitBook", gambitBook)
					notify(gambitBook and "Bot Book: Sharp Gambits ON" or "Bot Book: Mainline Theory")
				end,
			},
			{
				category = "Notation",
				label = "Import FEN Position...",
				keywords = "load board fen",
				prompt = {
					title = "Paste FEN string",
					placeholder = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
					submit = app.importFEN,
				},
			},
			{
				category = "Notation",
				label = "Import PGN Game...",
				keywords = "load moves pgn",
				prompt = {
					title = "Paste PGN moves",
					placeholder = "1. e4 e5 2. Nf3 Nc6 3. Bb5 a6",
					submit = app.importPGN,
				},
			},
			{
				category = "Notation",
				label = "Export FEN (Copy / Print)",
				keywords = "copy fen",
				run = function()
					local fen = Engine.toFEN(pos)
					local copied = copyToClipboard(fen)
					print("[chess-rblx] FEN: " .. fen)
					notify(copied and "Copied FEN to clipboard" or "Printed FEN to console")
				end,
			},
			{
				category = "Notation",
				label = "Export PGN (Copy / Print)",
				keywords = "copy pgn",
				run = function()
					local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN })
					local copied = copyToClipboard(pgn)
					print("[chess-rblx] PGN:\n" .. pgn)
					notify(copied and "Copied PGN to clipboard" or "Printed PGN to console")
				end,
			},
			{
				category = "Files",
				label = "Export PGN to File (writefile)...",
				keywords = "save pgn file writefile disk",
				prompt = {
					title = "Save PGN under chess-rblx/saves/",
					initial = "game1.pgn",
					placeholder = "game1.pgn",
					submit = function(name)
						local p = sanitizeFilename(name, ".pgn")
						local _, res = Engine.gameStatus(pos, repCounts)
						local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = res or "*" })
						local ok, werr = vault.fs.writeText(p, pgn)
						notify(ok and ("Saved " .. p) or ("Write failed: " .. tostring(werr)))
					end,
				},
			},
			{
				category = "Files",
				label = "Import PGN from File (readfile)...",
				keywords = "load open pgn file readfile disk",
				prompt = {
					title = "Load PGN from chess-rblx/saves/",
					initial = "game1.pgn",
					placeholder = "game1.pgn",
					submit = function(name)
						local p = sanitizeFilename(name, ".pgn")
						local body, rerr = vault.fs.readText(p)
						if not body then
							notify("Read failed: " .. tostring(rerr))
							return
						end
						app.importPGN(body)
					end,
				},
			},
			{
				category = "Files",
				label = "Export FEN to File (writefile)...",
				keywords = "save fen file writefile disk",
				prompt = {
					title = "Save FEN under chess-rblx/saves/",
					initial = "pos1.fen",
					placeholder = "pos1.fen",
					submit = function(name)
						local p = sanitizeFilename(name, ".fen")
						local ok, werr = vault.fs.writeText(p, Engine.toFEN(pos))
						notify(ok and ("Saved " .. p) or ("Write failed: " .. tostring(werr)))
					end,
				},
			},
			{
				category = "Files",
				label = "Import FEN from File (readfile)...",
				keywords = "load open fen file readfile disk",
				prompt = {
					title = "Load FEN from chess-rblx/saves/",
					initial = "pos1.fen",
					placeholder = "pos1.fen",
					submit = function(name)
						local p = sanitizeFilename(name, ".fen")
						local body, rerr = vault.fs.readText(p)
						if not body then
							notify("Read failed: " .. tostring(rerr))
							return
						end
						app.importFEN(body:gsub("^%s+", ""):gsub("%s+$", ""))
					end,
				},
			},
			{
				category = "Vault",
				label = "Save Current Game to Vault (writefile)",
				keywords = "persist save history writefile",
				run = function()
					local _, res = Engine.gameStatus(pos, repCounts)
					local ok = vault.recordGame({
						pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = res or "*" }),
						result = res or "*",
						preset = currentPreset,
						fen = Engine.toFEN(pos),
					})
					notify(ok and ("Saved (" .. vault.backend .. ")") or "Save failed")
				end,
			},
			{
				category = "Vault",
				label = "Browse & Load Saved Games (readfile)...",
				keywords = "load vault history saved games readfile",
				placeholder = "Select saved game to load...",
				submenu = function()
					local list = vault.listGames()
					if #list == 0 then
						return {
							{
								category = "Vault",
								label = "(No saved games in vault yet)",
								run = function() notify("No saved games in vault") end,
							},
						}
					end
					local sub = {}
					for i = #list, 1, -1 do
						local g = list[i]
						local preview = (g.pgn and g.pgn ~= "") and g.pgn:sub(1, 28) or (g.fen or ""):sub(1, 28)
						sub[#sub + 1] = {
							category = "#" .. tostring(i),
							label = string.format("%s | %s | %s", tostring(g.result or "*"), tostring(g.preset or "?"), preview),
							keywords = tostring(g.result) .. " " .. tostring(g.pgn),
							run = function()
								if g.pgn and g.pgn ~= "" then
									app.importPGN(g.pgn)
								elseif g.fen and g.fen ~= "" then
									app.importFEN(g.fen)
								end
							end,
						}
					end
					return sub
				end,
			},
			{
				category = "Relay",
				label = twoPlayerMode and "Switch to Bot Mode" or "Switch to 2-Player Relay Mode",
				keywords = "multiplayer http network 2p fairplay",
				run = function()
					app.setTwoPlayerMode(not twoPlayerMode)
				end,
			},
			{
				category = "Relay",
				label = "Configure Relay Server URL...",
				keywords = "http url cloudflared tunnel",
				prompt = {
					title = "Enter Relay URL (https://...trycloudflare.com or file://room)",
					initial = relay.baseUrl,
					placeholder = "https://your-tunnel.trycloudflare.com",
					submit = function(url)
						vault.setSetting("relayUrl", url)
						relay.configure({ baseUrl = url })
						enforceRelayFairPlay(false)
						syncBoard()
						if relay.enabled and twoPlayerMode then startRelayPoller() end
						notify(relay.enabled and ("Relay URL saved: " .. url) or "Relay URL saved (no transport)")
					end,
				},
			},
			{
				category = "Relay",
				label = "Set Relay Room ID...",
				keywords = "room code lobby id",
				prompt = {
					title = "Enter Room ID (shared by both players)",
					initial = relay.roomId,
					placeholder = "room-42",
					submit = function(rm)
						vault.setSetting("relayRoom", rm)
						relay.configure({ roomId = rm })
						if relay.enabled and twoPlayerMode then startRelayPoller() end
						notify("Relay Room: " .. relay.roomId)
					end,
				},
			},
			{
				category = "Relay",
				label = "Set Relay Player ID...",
				keywords = "player id name white black",
				prompt = {
					title = "Enter your unique Player ID (e.g. white or black)",
					initial = relay.playerId,
					placeholder = "player1",
					submit = function(pid)
						vault.setSetting("relayPlayer", pid)
						relay.configure({ playerId = pid })
						notify("Relay Player ID: " .. relay.playerId)
					end,
				},
			},
			{
				category = "Relay",
				label = "Use Local File Relay (writefile/readfile)",
				keywords = "local file relay writefile readfile same pc",
				run = function()
					local url = "file://" .. (relay.roomId or "default")
					vault.setSetting("relayUrl", url)
					app.setTwoPlayerMode(true, { baseUrl = url })
					notify("Local File Relay active (Fair Play Lock ON): " .. url)
				end,
			},
			{
				category = "Relay",
				label = "Poll Opponent Move Now",
				keywords = "sync fetch network",
				run = function()
					if not relay.enabled then notify("Relay not configured") return end
					spawnTask(function()
						local mv, rerr = relay.pollMove(#historyMoves)
						if mv and mv.uci then
							local matched = Engine.matchUCI(pos, mv.uci)
							if matched then
								commitMove(matched)
								notify("Applied relay move: " .. mv.uci)
								return
							end
						end
						notify(rerr and ("Relay: " .. tostring(rerr)) or "No new move yet")
					end)
				end,
			},
		}

		for _, preset in ipairs(Engine.PRESETS) do
			local activeTag = (preset.id == currentPreset) and " [ACTIVE]" or ""
			cmds[#cmds + 1] = {
				category = "AI ELO",
				label = "Difficulty: " .. preset.label .. activeTag,
				keywords = "elo bot ai depth level strength " .. preset.id,
				run = function() app.setPreset(preset.id) end,
			}
		end

		for _, tcItem in ipairs(TIME_CONTROLS) do
			cmds[#cmds + 1] = {
				category = "Clock",
				label = "Time Control: " .. tcItem.label,
				keywords = "clock timer blitz rapid bullet " .. tcItem.id,
				run = function() app.setTimeControl(tcItem.id) end,
			}
		end

		for _, th in ipairs(Mods.listThemes()) do
			cmds[#cmds + 1] = {
				category = "Theme",
				label = "Board Theme: " .. th.name,
				keywords = "color skin mod " .. th.id,
				run = function() app.setTheme(th.id) end,
			}
		end

		for _, wt in ipairs(Mods.listWeights()) do
			cmds[#cmds + 1] = {
				category = "PST Mod",
				label = "Eval Weights: " .. (wt.name or wt.id),
				keywords = "pst evaluation weights mod " .. wt.id,
				run = function() app.setWeights(wt.id) end,
			}
		end

		cmds[#cmds + 1] = {
			category = "System",
			label = "Unload Chess Client Cleanly",
			keywords = "exit quit close destroy",
			run = app.unload,
		}
		return cmds
	end

	app.palette = PaletteUI.create(win, {
		theme = currentTheme,
		getCommands = buildCommands,
	})

	win.track(win.cmdButton.MouseButton1Click:Connect(app.palette.toggle))
	win.track(win.closeButton.MouseButton1Click:Connect(app.unload))

	-- Keyboard shortcuts (respects text boxes and open Command Palette)
	local okUIS, UIS = pcall(function() return game and game:GetService("UserInputService") end)
	if okUIS and UIS and Enum and Enum.KeyCode then
		win.track(UIS.InputBegan:Connect(function(input, gameProcessed)
			if not app.alive or gameProcessed then return end
			if app.palette and app.palette.isOpen then return end
			if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			local kc = input.KeyCode
			if kc == Enum.KeyCode.Left then
				app.stepReview(-1)
			elseif kc == Enum.KeyCode.Right then
				app.stepReview(1)
			elseif kc == Enum.KeyCode.Home then
				app.stepReview("start")
			elseif kc == Enum.KeyCode.End then
				app.stepReview("end")
			elseif kc == Enum.KeyCode.F then
				app.flipBoard()
			elseif kc == Enum.KeyCode.Z then
				app.undo()
			elseif kc == Enum.KeyCode.H then
				showHintArrow()
			elseif kc == Enum.KeyCode.B then
				app.toggleBlindfold()
			elseif kc == Enum.KeyCode.N then
				if puzzleState and puzzleState.active then
					app.nextPuzzle()
				else
					app.newGame()
				end
			elseif kc == Enum.KeyCode.Escape then
				if coordState and coordState.active then
					app.stopCoordDrill()
				else
					boardView.clearAnnotations()
					boardView.clearPremove()
				end
			end
		end))
	end

	syncBoard()
	startClockLoop()
	if twoPlayerMode and relay.enabled then
		startRelayPoller()
	elseif not analysisMode and not twoPlayerMode and pos.side ~= humanSide then
		triggerBotMove()
	end
	return app
end

return M
end

-- ==========================================================================
-- src.ui.assets
-- ==========================================================================
__CHESS_MODULES["src.ui.assets"] = function(require)
--!optimize 2
-- src/ui/assets.lua
-- Auto-caching PNG piece loader for Roblox clients with executor filesystem APIs
-- (getcustomasset / getsynasset + writefile + isfile + makefolder).
-- Fetches the 12 transparent Staunton piece PNGs (wK..bP) once, caches them under
-- chess-rblx/assets/, and returns getcustomasset URIs. Falls back gracefully in
-- standard Studio LocalScripts where custom asset APIs are unavailable.
local M = {}

M.DEFAULT_BASE_URL = "https://raw.githubusercontent.com/TheStrongestOfTomorrow/chess-rblx/main/assets/pieces"
M.DEFAULT_CACHE_DIR = "chess-rblx/assets"
M.PIECE_CODES = {
	"wK", "wQ", "wR", "wB", "wN", "wP",
	"bK", "bQ", "bR", "bB", "bN", "bP",
}

local PIECE_IMAGE_KEYS = {
	[1]  = "wP", [2]  = "wN", [3]  = "wB", [4]  = "wR", [5]  = "wQ", [6]  = "wK",
	[-1] = "bP", [-2] = "bN", [-3] = "bB", [-4] = "bR", [-5] = "bQ", [-6] = "bK",
}
M.PIECE_IMAGE_KEYS = PIECE_IMAGE_KEYS

local PNG_MAGIC = "\137PNG\r\n\026\n"

local function lookupGlobal(name, envOverride)
	if type(envOverride) == "table" and envOverride[name] ~= nil then
		return envOverride[name]
	end
	local v = rawget(_G, name)
	if v ~= nil then return v end
	if type(getgenv) == "function" then
		local ok, g = pcall(getgenv)
		if ok and type(g) == "table" and g[name] ~= nil then
			return g[name]
		end
	end
	return nil
end

local function resolveHttpGet(envOverride)
	if type(envOverride) == "table" and type(envOverride.httpGet) == "function" then
		return envOverride.httpGet
	end
	if type(game) == "userdata" or type(game) == "table" then
		local ok, fn = pcall(function() return game.HttpGet end)
		if ok and type(fn) == "function" then
			return function(url)
				return game:HttpGet(url)
			end
		end
	end
	local reqFn = lookupGlobal("request", envOverride) or lookupGlobal("http_request", envOverride)
	if not reqFn then
		local synTbl = lookupGlobal("syn", envOverride)
		if type(synTbl) == "table" then reqFn = synTbl.request end
	end
	if type(reqFn) == "function" then
		return function(url)
			local ok, res = pcall(reqFn, { Url = url, Method = "GET" })
			if ok and type(res) == "table" then
				local code = res.StatusCode or res.status or 200
				if code >= 200 and code < 300 then
					return res.Body or res.body
				end
			end
			return nil
		end
	end
	return nil
end

function M.createLoader(opts)
	opts = opts or {}
	local envOverride = opts.env
	local baseUrl = (opts.baseUrl or M.DEFAULT_BASE_URL):gsub("/+$", "")
	local cacheDir = (opts.cacheDir or M.DEFAULT_CACHE_DIR):gsub("/+$", "")

	local getCustomAsset = lookupGlobal("getcustomasset", envOverride) or lookupGlobal("getsynasset", envOverride)
	local writeFile = lookupGlobal("writefile", envOverride)
	local isFile = lookupGlobal("isfile", envOverride)
	local makeFolder = lookupGlobal("makefolder", envOverride)
	local isFolder = lookupGlobal("isfolder", envOverride)
	local httpGet = resolveHttpGet(envOverride)

	local supported = (
		opts.disabled ~= true
		and type(getCustomAsset) == "function"
		and type(writeFile) == "function"
		and type(isFile) == "function"
		and type(makeFolder) == "function"
	)

	local uris = {}
	local loading = false
	local folderPrepared = false

	local function ensureCacheDirs()
		if not supported or folderPrepared then return end
		local acc = {}
		for part in cacheDir:gmatch("[^/]+") do
			acc[#acc + 1] = part
			local path = table.concat(acc, "/")
			local exists = false
			if type(isFolder) == "function" then
				local ok, res = pcall(isFolder, path)
				exists = ok and (res == true)
			end
			if not exists then
				pcall(makeFolder, path)
			end
		end
		folderPrepared = true
	end

	local function loadCachedOnly()
		if not supported then return 0 end
		local count = 0
		for i = 1, #M.PIECE_CODES do
			local code = M.PIECE_CODES[i]
			local filePath = cacheDir .. "/" .. code .. ".png"
			local okExists, exists = pcall(isFile, filePath)
			if okExists and exists == true then
				local okUri, uri = pcall(getCustomAsset, filePath)
				if okUri and type(uri) == "string" and uri ~= "" then
					uris[code] = uri
					count = count + 1
				end
			end
		end
		return count
	end

	local function fetchMissing()
		if not supported or type(httpGet) ~= "function" then
			return 0
		end
		ensureCacheDirs()
		local downloaded = 0
		for i = 1, #M.PIECE_CODES do
			local code = M.PIECE_CODES[i]
			if not uris[code] then
				local filePath = cacheDir .. "/" .. code .. ".png"
				local okExists, exists = pcall(isFile, filePath)
				if not (okExists and exists == true) or opts.forceRefresh == true then
					local okFetch, body = pcall(httpGet, baseUrl .. "/" .. code .. ".png")
					if okFetch and type(body) == "string" and #body >= 8 and string.sub(body, 1, 8) == PNG_MAGIC then
						local okWrite = pcall(writeFile, filePath, body)
						if okWrite then
							downloaded = downloaded + 1
						end
					end
				end
				local okCheck, existsNow = pcall(isFile, filePath)
				if okCheck and existsNow == true then
					local okUri, uri = pcall(getCustomAsset, filePath)
					if okUri and type(uri) == "string" and uri ~= "" then
						uris[code] = uri
					end
				end
			end
		end
		return downloaded
	end

	local loader = {
		supported = supported,
		baseUrl = baseUrl,
		cacheDir = cacheDir,
		uris = uris,
	}

	function loader.getUri(pieceOrCode)
		if type(pieceOrCode) == "string" then
			return uris[pieceOrCode]
		end
		local code = PIECE_IMAGE_KEYS[pieceOrCode]
		return code and uris[code] or nil
	end

	function loader.warm(onReady)
		if not supported then return false end
		local cached = loadCachedOnly()
		if cached == #M.PIECE_CODES and opts.forceRefresh ~= true then
			if type(onReady) == "function" then pcall(onReady, uris) end
			return true
		end
		if loading then return true end
		loading = true

		local function run()
			fetchMissing()
			loading = false
			if type(onReady) == "function" then
				pcall(onReady, uris)
			end
		end

		if opts.sync ~= true and type(task) == "table" and type(task.spawn) == "function" then
			task.spawn(run)
		else
			run()
		end
		return true
	end

	return loader
end

return M
end

-- ==========================================================================
-- src.ui.board
-- ==========================================================================
__CHESS_MODULES["src.ui.board"] = function(require)
--!optimize 2
-- src/ui/board.lua
-- Interactive 8x8 Roblox chess board view:
--   - Renders real piece PNGs (theme.pieceImages rbxassetid:// overrides ->
--     src/ui/assets.lua getcustomasset cache) inside ImageLabels, with clean
--     circular badge fallback ("K", "Q", "R", "B", "N", "P") for Studio.
--   - Supports both click-to-move and pointer drag-and-drop.
--   - Includes a Hint / Best-Move arrow overlay and 4-piece promotion picker.
local Engine = require("src.core.engine")
local Win = require("ui-lib.window")
local Assets = require("src.ui.assets")

local M = {}

local PIECE_LABELS = {
	[Engine.P_PAWN] = "P",
	[Engine.P_KNIGHT] = "N",
	[Engine.P_BISHOP] = "B",
	[Engine.P_ROOK] = "R",
	[Engine.P_QUEEN] = "Q",
	[Engine.P_KING] = "K",
}

local PIECE_IMAGE_KEYS = Assets.PIECE_IMAGE_KEYS
local FILES = { "a", "b", "c", "d", "e", "f", "g", "h" }

local function getUIS()
	if type(game) ~= "userdata" and type(game) ~= "table" then return nil end
	local ok, svc = pcall(function() return game:GetService("UserInputService") end)
	return ok and svc or nil
end

local function createPieceWidget(parent, zBase)
	local badge = Instance.new("Frame")
	badge.Name = "PieceBadge"
	badge.Size = UDim2.fromScale(0.78, 0.78)
	badge.Position = UDim2.fromScale(0.11, 0.11)
	badge.BorderSizePixel = 0
	badge.Visible = false
	badge.ZIndex = zBase
	badge.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = badge

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = badge

	local label = Instance.new("TextLabel")
	label.Name = "PieceLetter"
	label.Size = UDim2.fromScale(0.76, 0.76)
	label.Position = UDim2.fromScale(0.12, 0.12)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = ""
	label.ZIndex = zBase + 1
	label.Parent = badge

	local image = Instance.new("ImageLabel")
	image.Name = "PieceImage"
	image.Size = UDim2.fromScale(0.86, 0.86)
	image.Position = UDim2.fromScale(0.07, 0.07)
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Fit
	image.Image = ""
	image.Visible = false
	image.ZIndex = zBase
	image.Parent = parent

	return {
		badge = badge,
		stroke = stroke,
		label = label,
		image = image,
	}
end

local function resolvePieceImage(theme, assetLoader, piece)
	-- 1. Theme-level rbxassetid:// overrides take highest priority.
	local imgs = theme and theme.pieceImages
	if type(imgs) == "table" then
		local override = imgs[piece] or imgs[PIECE_IMAGE_KEYS[piece]]
		if type(override) == "string" and override ~= "" then
			return override
		end
	end
	-- 2. Auto-cached getcustomasset PNG URI from chess-rblx/assets/.
	if assetLoader then
		local uri = assetLoader.getUri(piece)
		if type(uri) == "string" and uri ~= "" then
			return uri
		end
	end
	return nil
end

local function renderPiece(widget, piece, theme, assetLoader)
	if not piece or piece == 0 then
		widget.badge.Visible = false
		widget.image.Visible = false
		return
	end

	local asset = resolvePieceImage(theme, assetLoader, piece)
	if asset then
		widget.badge.Visible = false
		widget.image.Image = asset
		widget.image.Visible = true
		return
	end

	-- 3. Clean circular badge fallback when no image URI is available.
	widget.image.Visible = false
	local pt = Engine.typeOf(piece)
	local isWhite = piece > 0
	local scale = (pt == Engine.P_PAWN) and 0.68 or 0.78
	local offset = (1 - scale) * 0.5

	widget.badge.Size = UDim2.fromScale(scale, scale)
	widget.badge.Position = UDim2.fromScale(offset, offset)
	widget.label.Text = PIECE_LABELS[pt] or "?"

	if isWhite then
		local fill = theme.whitePieceFill or theme.whitePiece or { 250, 250, 252 }
		local textCol = theme.whitePieceText or theme.blackPiece or { 24, 28, 36 }
		local strokeCol = theme.whitePieceStroke or theme.blackPiece or { 52, 60, 74 }
		widget.badge.BackgroundColor3 = Win.color3(fill)
		widget.label.TextColor3 = Win.color3(textCol)
		widget.stroke.Color = Win.color3(strokeCol)
	else
		local fill = theme.blackPieceFill or theme.blackPiece or { 28, 32, 40 }
		local textCol = theme.blackPieceText or theme.whitePiece or { 244, 247, 252 }
		local strokeCol = theme.blackPieceStroke or theme.whitePiece or { 214, 222, 235 }
		widget.badge.BackgroundColor3 = Win.color3(fill)
		widget.label.TextColor3 = Win.color3(textCol)
		widget.stroke.Color = Win.color3(strokeCol)
	end
	widget.badge.Visible = true
end

function M.create(parent, opts)
	opts = opts or {}
	local theme = opts.theme
	local onUserMove = opts.onMove
	local trackFn = opts.track
	local UIS = getUIS()
	local assetLoader = opts.assets or Assets.createLoader({
		baseUrl = opts.assetBaseUrl,
		cacheDir = opts.assetCacheDir,
		disabled = opts.disableCustomAssets,
	})

	local container = Instance.new("Frame")
	container.Name = "BoardContainer"
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = parent

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.DominantAxis = Enum.DominantAxis.Height
	aspect.Parent = container

	local boardFrame = Instance.new("Frame")
	boardFrame.Name = "BoardFrame"
	boardFrame.Size = UDim2.fromScale(1, 1)
	boardFrame.BackgroundColor3 = Win.color3(theme.border)
	boardFrame.BorderSizePixel = 0
	boardFrame.Parent = container

	local boardCorner = Instance.new("UICorner")
	boardCorner.CornerRadius = UDim.new(0, 6)
	boardCorner.Parent = boardFrame

	local boardPad = Instance.new("UIPadding")
	boardPad.PaddingLeft = UDim.new(0, 2)
	boardPad.PaddingRight = UDim.new(0, 2)
	boardPad.PaddingTop = UDim.new(0, 2)
	boardPad.PaddingBottom = UDim.new(0, 2)
	boardPad.Parent = boardFrame

	local gridFrame = Instance.new("Frame")
	gridFrame.Name = "Grid"
	gridFrame.Size = UDim2.fromScale(1, 1)
	gridFrame.BackgroundTransparency = 1
	gridFrame.Parent = boardFrame

	-- Best-move / Hint arrow overlay (pure Frames, scales proportionally with Grid)
	local arrowLayer = Instance.new("Frame")
	arrowLayer.Name = "HintArrowLayer"
	arrowLayer.Size = UDim2.fromScale(1, 1)
	arrowLayer.BackgroundTransparency = 1
	arrowLayer.Visible = false
	arrowLayer.ZIndex = 12
	arrowLayer.Parent = gridFrame

	local arrowShaft = Instance.new("Frame")
	arrowShaft.Name = "ArrowShaft"
	arrowShaft.BorderSizePixel = 0
	arrowShaft.BackgroundTransparency = 0.22
	arrowShaft.ZIndex = 12
	arrowShaft.Parent = arrowLayer
	if Vector2 and Vector2.new then
		arrowShaft.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	local shaftCorner = Instance.new("UICorner")
	shaftCorner.CornerRadius = UDim.new(1, 0)
	shaftCorner.Parent = arrowShaft

	local arrowHead = Instance.new("Frame")
	arrowHead.Name = "ArrowHead"
	arrowHead.Size = UDim2.fromScale(0.052, 0.052)
	arrowHead.BorderSizePixel = 0
	arrowHead.BackgroundTransparency = 0.14
	arrowHead.ZIndex = 13
	arrowHead.Parent = arrowLayer
	if Vector2 and Vector2.new then
		arrowHead.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	local headCorner = Instance.new("UICorner")
	headCorner.CornerRadius = UDim.new(0, 3)
	headCorner.Parent = arrowHead

	-- Floating drag piece overlay
	local dragOverlay = Instance.new("Frame")
	dragOverlay.Name = "DragOverlay"
	dragOverlay.Size = UDim2.fromScale(1 / 8, 1 / 8)
	dragOverlay.BackgroundTransparency = 1
	dragOverlay.Visible = false
	dragOverlay.ZIndex = 25
	dragOverlay.Parent = gridFrame
	if Vector2 and Vector2.new then
		dragOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	local dragWidget = createPieceWidget(dragOverlay, 25)

	-- Custom user multi-arrow overlay (right-drag planning arrows, ZIndex 18)
	local userArrowLayer = Instance.new("Frame")
	userArrowLayer.Name = "UserArrowLayer"
	userArrowLayer.Size = UDim2.fromScale(1, 1)
	userArrowLayer.BackgroundTransparency = 1
	userArrowLayer.ZIndex = 18
	userArrowLayer.Parent = gridFrame

	-- Move classification badge overlay (top-right corner of destination square in review mode)
	local moveBadgeFrame = Instance.new("Frame")
	moveBadgeFrame.Name = "MoveBadge"
	moveBadgeFrame.Size = UDim2.fromScale(0.052, 0.052)
	moveBadgeFrame.BackgroundColor3 = Color3.fromRGB(27, 172, 166)
	moveBadgeFrame.BorderSizePixel = 0
	moveBadgeFrame.Visible = false
	moveBadgeFrame.ZIndex = 24
	moveBadgeFrame.Parent = gridFrame
	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(1, 0)
	badgeCorner.Parent = moveBadgeFrame
	local badgeStroke = Instance.new("UIStroke")
	badgeStroke.Color = Color3.fromRGB(22, 24, 28)
	badgeStroke.Thickness = 1.5
	badgeStroke.Parent = moveBadgeFrame
	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Text = ""
	badgeLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	badgeLabel.TextScaled = true
	badgeLabel.Font = Enum.Font.GothamBold
	badgeLabel.ZIndex = 24
	badgeLabel.Parent = moveBadgeFrame

	local squares = {}
	local selectedSq = nil
	local premoveFrom = nil
	local queuedPremove = nil
	local hintSquare = nil
	local flashOverlaySq = nil
	local flashOverlayColor = nil
	local legalByFrom = {}
	local currentPos = nil
	local lastMove = nil
	local activeArrow = nil
	local activeBadge = nil
	local userHighlights = {}
	local userArrows = {}
	local userArrowPool = {}
	local flipped = opts.flipped == true
	local blindfold = opts.blindfold == true
	local interactive = true
	local allowPremove = false
	local humanSide = opts.humanSide or Engine.WHITE
	local onPremoveCb = opts.onPremove
	local onSquareIntercept = nil

	local dragFrom = nil
	local dragIsPremove = false
	local rightDragFrom = nil
	local dragStartX, dragStartY = 0, 0
	local dragActive = false
	local suppressNextClick = false

	-- Promotion picker overlay (hidden until a promotion move is clicked).
	local promoOverlay = Instance.new("Frame")
	promoOverlay.Name = "PromotionPicker"
	promoOverlay.Size = UDim2.fromScale(1, 1)
	promoOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	promoOverlay.BackgroundTransparency = 0.45
	promoOverlay.Visible = false
	promoOverlay.ZIndex = 30
	promoOverlay.Parent = boardFrame

	local promoCard = Instance.new("Frame")
	promoCard.Size = UDim2.fromOffset(220, 74)
	promoCard.Position = UDim2.new(0.5, -110, 0.5, -37)
	promoCard.BackgroundColor3 = Win.color3(theme.panelBg)
	promoCard.BorderSizePixel = 0
	promoCard.ZIndex = 31
	promoCard.Parent = promoOverlay

	local promoCorner = Instance.new("UICorner")
	promoCorner.CornerRadius = UDim.new(0, 8)
	promoCorner.Parent = promoCard
	local promoStroke = Instance.new("UIStroke")
	promoStroke.Color = Win.color3(theme.accent)
	promoStroke.Thickness = 1.5
	promoStroke.Parent = promoCard

	local promoButtons = {}
	local promoWidgets = {}
	local pendingPromos = nil
	local promoTypes = { Engine.P_QUEEN, Engine.P_ROOK, Engine.P_BISHOP, Engine.P_KNIGHT }
	for idx = 1, 4 do
		local pbtn = Instance.new("TextButton")
		pbtn.Name = "Promo_" .. PIECE_LABELS[promoTypes[idx]]
		pbtn.Size = UDim2.fromOffset(46, 54)
		pbtn.Position = UDim2.fromOffset(10 + (idx - 1) * 52, 10)
		pbtn.BackgroundColor3 = Win.color3(theme.surfaceBg)
		pbtn.BorderSizePixel = 0
		pbtn.Text = ""
		pbtn.ZIndex = 32
		pbtn.Parent = promoCard
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = pbtn

		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(44, 44)
		holder.Position = UDim2.fromOffset(1, 5)
		holder.BackgroundTransparency = 1
		holder.ZIndex = 33
		holder.Parent = pbtn

		local pWidget = createPieceWidget(holder, 33)
		renderPiece(pWidget, promoTypes[idx], theme, assetLoader)

		pbtn.MouseButton1Click:Connect(function()
			local list = pendingPromos
			promoOverlay.Visible = false
			pendingPromos = nil
			if list then
				for _, m in ipairs(list) do
					if Engine.typeOf(m.promo) == promoTypes[idx] then
						selectedSq = nil
						if onUserMove then onUserMove(m) end
						return
					end
				end
			end
		end)
		promoButtons[idx] = pbtn
		promoWidgets[idx] = pWidget
	end

	local function refreshLegalIndex()
		legalByFrom = {}
		if not currentPos then return end
		local moves = Engine.legalMoves(currentPos)
		for i = 1, #moves do
			local m = moves[i]
			local list = legalByFrom[m.from]
			if not list then
				list = {}
				legalByFrom[m.from] = list
			end
			list[#list + 1] = m
		end
	end

	local view = { assets = assetLoader }

	local function refreshPromoPieces()
		local sign = currentPos and currentPos.side or 1
		for idx = 1, 4 do
			renderPiece(promoWidgets[idx], sign * promoTypes[idx], theme, assetLoader)
		end
	end

	local function sqToGrid(sq)
		local f = sq % 8
		local r = (sq - f) / 8
		local col = flipped and (7 - f) or f
		local row = flipped and r or (7 - r)
		return col, row
	end

	local function gridToSq(col, row)
		if col < 0 or col > 7 or row < 0 or row > 7 then return nil end
		local f = flipped and (7 - col) or col
		local r = flipped and row or (7 - row)
		return r * 8 + f
	end

	local function renderMoveBadge()
		if not activeBadge or activeBadge.sq == nil or not activeBadge.symbol or activeBadge.symbol == "" then
			moveBadgeFrame.Visible = false
			return
		end
		local col, row = sqToGrid(activeBadge.sq)
		moveBadgeFrame.Position = UDim2.fromScale((col + 0.62) / 8, (row + 0.02) / 8)
		moveBadgeFrame.BackgroundColor3 = Win.color3(activeBadge.color or theme.accent)
		badgeLabel.Text = tostring(activeBadge.symbol)
		moveBadgeFrame.Visible = true
	end

	local function canPiecePremoveReach(piece, fromSq, toSq)
		if piece == 0 or fromSq == toSq then return false end
		local side = Engine.colorOf(piece)
		local pt = Engine.typeOf(piece)
		local f1, r1 = fromSq % 8, math.floor(fromSq / 8)
		local f2, r2 = toSq % 8, math.floor(toSq / 8)
		local df, dr = f2 - f1, r2 - r1
		local af, ar = math.abs(df), math.abs(dr)
		if pt == Engine.P_PAWN then
			local dir = (side == Engine.WHITE) and 1 or -1
			local startR = (side == Engine.WHITE) and 1 or 6
			if dr == dir and af <= 1 then return true end
			if r1 == startR and dr == 2 * dir and df == 0 then return true end
			return false
		elseif pt == Engine.P_KNIGHT then
			return (af == 1 and ar == 2) or (af == 2 and ar == 1)
		elseif pt == Engine.P_BISHOP then
			return af == ar and af > 0
		elseif pt == Engine.P_ROOK then
			return (af == 0 or ar == 0) and (af + ar > 0)
		elseif pt == Engine.P_QUEEN then
			return af == ar or af == 0 or ar == 0
		elseif pt == Engine.P_KING then
			if af <= 1 and ar <= 1 then return true end
			return dr == 0 and af == 2 and (r1 == 0 or r1 == 7) and f1 == 4
		end
		return false
	end

	local function getUserArrowWidget(idx)
		local entry = userArrowPool[idx]
		if entry then return entry end
		local shaft = Instance.new("Frame")
		shaft.BorderSizePixel = 0
		shaft.BackgroundTransparency = 0.25
		shaft.ZIndex = 18
		shaft.Parent = userArrowLayer
		if Vector2 and Vector2.new then shaft.AnchorPoint = Vector2.new(0.5, 0.5) end
		local sc = Instance.new("UICorner")
		sc.CornerRadius = UDim.new(1, 0)
		sc.Parent = shaft

		local head = Instance.new("Frame")
		head.Size = UDim2.fromScale(0.04, 0.04)
		head.BorderSizePixel = 0
		head.BackgroundTransparency = 0.25
		head.ZIndex = 18
		head.Parent = userArrowLayer
		if Vector2 and Vector2.new then head.AnchorPoint = Vector2.new(0.5, 0.5) end
		local hc = Instance.new("UICorner")
		hc.CornerRadius = UDim.new(0, 3)
		hc.Parent = head

		entry = { shaft = shaft, head = head }
		userArrowPool[idx] = entry
		return entry
	end

	local function renderUserArrows()
		for i = 1, #userArrows do
			local a = userArrows[i]
			local c1, r1 = sqToGrid(a.from)
			local c2, r2 = sqToGrid(a.to)
			local x1, y1 = (c1 + 0.5) / 8, (r1 + 0.5) / 8
			local x2, y2 = (c2 + 0.5) / 8, (r2 + 0.5) / 8
			local dx, dy = x2 - x1, y2 - y1
			local dist = math.sqrt(dx * dx + dy * dy)
			local w = getUserArrowWidget(i)
			if dist < 0.01 then
				w.shaft.Visible = false
				w.head.Visible = false
			else
				local deg = math.deg(math.atan2(dy, dx))
				local col = Win.color3(a.color or { 78, 186, 114 })
				w.shaft.BackgroundColor3 = col
				w.head.BackgroundColor3 = col
				w.shaft.Size = UDim2.fromScale(math.max(0.02, dist - 0.03), 0.022)
				w.shaft.Position = UDim2.fromScale(x1 + dx * 0.45, y1 + dy * 0.45)
				w.shaft.Rotation = deg
				w.head.Position = UDim2.fromScale(x2 - (dx / dist) * 0.022, y2 - (dy / dist) * 0.022)
				w.head.Rotation = deg + 45
				w.shaft.Visible = true
				w.head.Visible = true
			end
		end
		for i = #userArrows + 1, #userArrowPool do
			userArrowPool[i].shaft.Visible = false
			userArrowPool[i].head.Visible = false
		end
	end

	local function renderArrow()
		if not activeArrow then
			arrowLayer.Visible = false
			return
		end
		local c1, r1 = sqToGrid(activeArrow.from)
		local c2, r2 = sqToGrid(activeArrow.to)
		local x1, y1 = (c1 + 0.5) / 8, (r1 + 0.5) / 8
		local x2, y2 = (c2 + 0.5) / 8, (r2 + 0.5) / 8
		local dx, dy = x2 - x1, y2 - y1
		local dist = math.sqrt(dx * dx + dy * dy)
		if dist < 0.01 then
			arrowLayer.Visible = false
			return
		end
		local deg = math.deg(math.atan2(dy, dx))
		local col = Win.color3(activeArrow.color or theme.accent)
		arrowShaft.BackgroundColor3 = col
		arrowHead.BackgroundColor3 = col
		arrowShaft.Size = UDim2.fromScale(math.max(0.02, dist - 0.03), 0.024)
		arrowShaft.Position = UDim2.fromScale(x1 + dx * 0.45, y1 + dy * 0.45)
		arrowShaft.Rotation = deg
		arrowHead.Position = UDim2.fromScale(x2 - (dx / dist) * 0.022, y2 - (dy / dist) * 0.022)
		arrowHead.Rotation = deg + 45
		arrowLayer.Visible = true
	end

	function view.redraw()
		if not currentPos then return end
		local b = currentPos.board
		local targets = selectedSq and legalByFrom[selectedSq] or nil
		local targetMap = {}
		if targets then
			for i = 1, #targets do
				local m = targets[i]
				local list = targetMap[m.to]
				if not list then
					list = {}
					targetMap[m.to] = list
				end
				list[#list + 1] = m
			end
		end

		local kingSq = Engine.findKing(b, currentPos.side)
		local inCheck = (kingSq ~= -1) and Engine.isSquareAttacked(b, kingSq, -currentPos.side)

		for s = 0, 63 do
			local cell = squares[s]
			local f = s % 8
			local r = (s - f) / 8
			local col, row = sqToGrid(s)
			cell.btn.Position = UDim2.fromScale(col / 8, row / 8)

			local isLight = ((f + r) % 2 == 1)
			local bg = isLight and theme.lightSq or theme.darkSq
			if lastMove and (lastMove.from == s or lastMove.to == s) then
				bg = theme.lastMove
			end
			if queuedPremove and (queuedPremove.from == s or queuedPremove.to == s) then
				bg = theme.premoveSq or { 194, 72, 82 }
			end
			if premoveFrom == s then
				bg = { 218, 120, 126 }
			end
			if hintSquare == s then
				bg = { 70, 175, 235 }
			end
			if selectedSq == s then
				bg = theme.selectSq
			end
			if inCheck and s == kingSq then
				bg = theme.checkSq
			end
			if flashOverlaySq == s and flashOverlayColor then
				bg = flashOverlayColor
			end
			cell.btn.BackgroundColor3 = Win.color3(bg)
			if userHighlights[s] then
				cell.hlOverlay.BackgroundColor3 = Win.color3(userHighlights[s])
				cell.hlOverlay.Visible = true
			else
				cell.hlOverlay.Visible = false
			end

			local p = ((dragActive and dragFrom == s) or blindfold) and 0 or b[s]
			renderPiece(cell.piece, p, theme, assetLoader)

			local tm = (not blindfold) and targetMap[s] or nil
			if tm then
				local isCapture = (b[s] ~= 0) or (tm[1] and tm[1].flag == "e")
				cell.dot.Visible = not isCapture
				cell.ring.Visible = isCapture
				cell.dot.BackgroundColor3 = Win.color3(theme.legalDot)
				cell.ringStroke.Color = Win.color3(theme.captureRing)
			else
				cell.dot.Visible = false
				cell.ring.Visible = false
			end

			-- Coordinate labels on outer bottom rank / left file of current view (hidden during Coord Drill).
			local showCoords = (onSquareIntercept == nil)
			cell.rankLbl.Visible = showCoords and (col == 0)
			cell.rankLbl.Text = tostring(r + 1)
			cell.rankLbl.TextColor3 = Win.color3(isLight and theme.darkSq or theme.lightSq)
			cell.fileLbl.Visible = showCoords and (row == 7)
			cell.fileLbl.Text = FILES[f + 1]
			cell.fileLbl.TextColor3 = Win.color3(isLight and theme.darkSq or theme.lightSq)
		end

		renderArrow()
		renderUserArrows()
		renderMoveBadge()
	end

	local function canMoveNormally()
		if not interactive or not currentPos or promoOverlay.Visible then return false end
		if humanSide ~= 0 and currentPos.side ~= humanSide then return false end
		return true
	end

	local function canPremoveNormally()
		if not allowPremove or not currentPos or promoOverlay.Visible then return false end
		if humanSide == 0 then return false end
		return (not interactive) or (currentPos.side ~= humanSide)
	end

	local function clearUserAnnotationsInternal()
		local had = false
		for _ in pairs(userHighlights) do had = true break end
		if #userArrows > 0 then had = true end
		if had then
			userHighlights = {}
			userArrows = {}
			renderUserArrows()
		end
	end

	local function tryExecuteMove(fromSq, toSq)
		local list = legalByFrom[fromSq]
		if not list then return false end
		local matches = {}
		for i = 1, #list do
			if list[i].to == toSq then
				matches[#matches + 1] = list[i]
			end
		end
		if #matches == 1 then
			selectedSq = nil
			activeArrow = nil
			hintSquare = nil
			view.redraw()
			if onUserMove then onUserMove(matches[1]) end
			return true
		elseif #matches > 1 then
			pendingPromos = matches
			refreshPromoPieces()
			promoOverlay.Visible = true
			return true
		end
		return false
	end

	local function tryQueuePremove(fromSq, toSq)
		if not canPremoveNormally() then return false end
		local p = currentPos.board[fromSq]
		if p == 0 or Engine.colorOf(p) ~= humanSide then return false end
		if not canPiecePremoveReach(p, fromSq, toSq) then return false end
		queuedPremove = { from = fromSq, to = toSq, promo = Engine.P_QUEEN }
		premoveFrom = nil
		if onPremoveCb then onPremoveCb(queuedPremove) end
		view.redraw()
		return true
	end

	local function handleSquareClick(s)
		if suppressNextClick then
			suppressNextClick = false
			return
		end
		clearUserAnnotationsInternal()
		if onSquareIntercept then
			onSquareIntercept(s)
			return
		end
		if canMoveNormally() then
			if selectedSq ~= nil and tryExecuteMove(selectedSq, s) then
				return
			end
			local p = currentPos.board[s]
			if p ~= 0 and Engine.colorOf(p) == currentPos.side and legalByFrom[s] then
				selectedSq = (selectedSq == s) and nil or s
			else
				selectedSq = nil
			end
			view.redraw()
			return
		end

		if canPremoveNormally() then
			if premoveFrom ~= nil and tryQueuePremove(premoveFrom, s) then
				return
			end
			local p = currentPos.board[s]
			if p ~= 0 and Engine.colorOf(p) == humanSide then
				premoveFrom = (premoveFrom == s) and nil or s
			else
				premoveFrom = nil
				if queuedPremove then
					queuedPremove = nil
					if onPremoveCb then onPremoveCb(nil) end
				end
			end
			view.redraw()
		end
	end

	local function canControlSquare(s)
		if onSquareIntercept then return false, false end
		if canMoveNormally() then
			local p = currentPos.board[s]
			return p ~= 0 and Engine.colorOf(p) == currentPos.side and legalByFrom[s] ~= nil, false
		elseif canPremoveNormally() then
			local p = currentPos.board[s]
			return p ~= 0 and Engine.colorOf(p) == humanSide, true
		end
		return false, false
	end

	for s = 0, 63 do
		local btn = Instance.new("TextButton")
		btn.Name = Engine.squareName(s)
		btn.Size = UDim2.fromScale(1 / 8, 1 / 8)
		btn.Text = ""
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Parent = gridFrame

		local pieceWidget = createPieceWidget(btn, 3)

		local hlOverlay = Instance.new("Frame")
		hlOverlay.Name = "UserHighlight"
		hlOverlay.Size = UDim2.fromScale(1, 1)
		hlOverlay.BackgroundTransparency = 0.48
		hlOverlay.BorderSizePixel = 0
		hlOverlay.Visible = false
		hlOverlay.ZIndex = 2
		hlOverlay.Parent = btn

		local dot = Instance.new("Frame")
		dot.Name = "LegalDot"
		dot.Size = UDim2.fromScale(0.28, 0.28)
		dot.Position = UDim2.fromScale(0.36, 0.36)
		dot.BackgroundTransparency = 0.2
		dot.BorderSizePixel = 0
		dot.Visible = false
		dot.ZIndex = 5
		dot.Parent = btn
		local dc = Instance.new("UICorner")
		dc.CornerRadius = UDim.new(1, 0)
		dc.Parent = dot

		local ring = Instance.new("Frame")
		ring.Name = "CaptureRing"
		ring.Size = UDim2.fromScale(0.88, 0.88)
		ring.Position = UDim2.fromScale(0.06, 0.06)
		ring.BackgroundTransparency = 1
		ring.Visible = false
		ring.ZIndex = 5
		ring.Parent = btn
		local rc = Instance.new("UICorner")
		rc.CornerRadius = UDim.new(1, 0)
		rc.Parent = ring
		local rs = Instance.new("UIStroke")
		rs.Thickness = 2.6
		rs.Parent = ring

		local rankLbl = Instance.new("TextLabel")
		rankLbl.Size = UDim2.fromScale(0.26, 0.26)
		rankLbl.Position = UDim2.fromScale(0.04, 0.03)
		rankLbl.BackgroundTransparency = 1
		rankLbl.Font = Enum.Font.GothamBold
		rankLbl.TextScaled = true
		rankLbl.TextXAlignment = Enum.TextXAlignment.Left
		rankLbl.ZIndex = 2
		rankLbl.Parent = btn

		local fileLbl = Instance.new("TextLabel")
		fileLbl.Size = UDim2.fromScale(0.26, 0.26)
		fileLbl.Position = UDim2.fromScale(0.71, 0.72)
		fileLbl.BackgroundTransparency = 1
		fileLbl.Font = Enum.Font.GothamBold
		fileLbl.TextScaled = true
		fileLbl.TextXAlignment = Enum.TextXAlignment.Right
		fileLbl.ZIndex = 2
		fileLbl.Parent = btn

		btn.MouseButton1Click:Connect(function()
			handleSquareClick(s)
		end)

		if btn.InputBegan and Enum and Enum.UserInputType then
			btn.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch then
					local okDrag, isPre = canControlSquare(s)
					if okDrag and input.Position then
						dragFrom = s
						dragIsPremove = isPre
						dragStartX = input.Position.X
						dragStartY = input.Position.Y
						dragActive = false
					end
				elseif Enum.UserInputType.MouseButton2 and input.UserInputType == Enum.UserInputType.MouseButton2 then
					rightDragFrom = s
				end
			end)
		end

		squares[s] = {
			btn = btn,
			piece = pieceWidget,
			hlOverlay = hlOverlay,
			dot = dot,
			ring = ring,
			ringStroke = rs,
			rankLbl = rankLbl,
			fileLbl = fileLbl,
		}
	end

	if UIS and Enum and Enum.UserInputType then
		local function pointerRel(pos)
			local absPos = gridFrame.AbsolutePosition
			local absSize = gridFrame.AbsoluteSize
			if not absPos or not absSize or absSize.X <= 0 or absSize.Y <= 0 then
				return nil, nil
			end
			return (pos.X - absPos.X) / absSize.X, (pos.Y - absPos.Y) / absSize.Y
		end

		local c1 = UIS.InputChanged:Connect(function(input)
			if dragFrom == nil or not currentPos then return end
			if input.UserInputType ~= Enum.UserInputType.MouseMovement
				and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local p = input.Position
			if not p then return end
			local dx, dy = p.X - dragStartX, p.Y - dragStartY
			if not dragActive and (dx * dx + dy * dy) > 36 then
				dragActive = true
				selectedSq = dragFrom
				renderPiece(dragWidget, blindfold and 0 or currentPos.board[dragFrom], theme, assetLoader)
				dragOverlay.Visible = true
				view.redraw()
			end
			if dragActive then
				local rx, ry = pointerRel(p)
				if rx and ry then
					dragOverlay.Position = UDim2.fromScale(rx, ry)
				end
			end
		end)

		local c2 = UIS.InputEnded:Connect(function(input)
			if Enum.UserInputType.MouseButton2 and input.UserInputType == Enum.UserInputType.MouseButton2 and rightDragFrom ~= nil then
				local fromSq = rightDragFrom
				rightDragFrom = nil
				if queuedPremove or premoveFrom then
					queuedPremove = nil
					premoveFrom = nil
					if onPremoveCb then onPremoveCb(nil) end
				end
				local targetSq = fromSq
				if input.Position then
					local rx, ry = pointerRel(input.Position)
					if rx and ry then
						local col = math.floor(rx * 8)
						local row = math.floor(ry * 8)
						targetSq = gridToSq(col, row) or fromSq
					end
				end
				if targetSq == fromSq then
					view.toggleHighlight(fromSq)
				else
					view.toggleUserArrow(fromSq, targetSq)
				end
				return
			end
			if dragFrom == nil then return end
			if input.UserInputType ~= Enum.UserInputType.MouseButton1
				and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local fromSq = dragFrom
			local isPre = dragIsPremove
			local wasDragging = dragActive
			dragFrom = nil
			dragIsPremove = false
			dragActive = false
			dragOverlay.Visible = false
			if wasDragging and input.Position then
				suppressNextClick = true
				local rx, ry = pointerRel(input.Position)
				if rx and ry then
					local col = math.floor(rx * 8)
					local row = math.floor(ry * 8)
					local targetSq = gridToSq(col, row)
					if targetSq ~= nil and targetSq ~= fromSq then
						if isPre then
							if tryQueuePremove(fromSq, targetSq) then return end
						else
							if tryExecuteMove(fromSq, targetSq) then return end
						end
					end
				end
				if isPre then
					premoveFrom = fromSq
				else
					selectedSq = fromSq
				end
				view.redraw()
			end
		end)

		if type(trackFn) == "function" then
			trackFn(c1)
			trackFn(c2)
		end
	end

	-- Warm local getcustomasset PNG cache (sync if already cached, async download if first run).
	assetLoader.warm(function()
		refreshPromoPieces()
		view.redraw()
	end)

	function view.setPosition(pos, last, isFlipped)
		currentPos = pos
		lastMove = last
		if isFlipped ~= nil then flipped = isFlipped end
		selectedSq = nil
		promoOverlay.Visible = false
		pendingPromos = nil
		dragFrom = nil
		dragActive = false
		dragOverlay.Visible = false
		refreshLegalIndex()
		view.redraw()
	end

	function view.setFlipped(f)
		flipped = (f == true)
		view.redraw()
	end

	function view.isFlipped()
		return flipped
	end

	function view.setArrow(fromSq, toSq, color)
		if fromSq == nil or toSq == nil then
			activeArrow = nil
		else
			activeArrow = { from = fromSq, to = toSq, color = color }
		end
		renderArrow()
	end

	function view.clearArrow()
		activeArrow = nil
		renderArrow()
	end

	function view.setMoveBadge(sq, symbol, color)
		if sq == nil or not symbol or symbol == "" then
			activeBadge = nil
		else
			activeBadge = { sq = sq, symbol = symbol, color = color }
		end
		renderMoveBadge()
	end

	function view.clearMoveBadge()
		activeBadge = nil
		renderMoveBadge()
	end

	function view.setInteractive(flag, side, premoveFlag)
		interactive = (flag == true)
		if side ~= nil then humanSide = side end
		if premoveFlag ~= nil then
			allowPremove = (premoveFlag == true)
			if not allowPremove then
				premoveFrom = nil
				queuedPremove = nil
			end
		end
	end

	function view.setPremove(pm)
		queuedPremove = pm
		premoveFrom = nil
		view.redraw()
	end

	function view.getPremove()
		return queuedPremove
	end

	function view.clearPremove()
		queuedPremove = nil
		premoveFrom = nil
		view.redraw()
	end

	function view.setBlindfold(flag)
		blindfold = (flag == true)
		view.redraw()
	end

	function view.isBlindfold()
		return blindfold
	end

	function view.setHintHighlight(sq)
		hintSquare = sq
		view.redraw()
	end

	function view.clearHintHighlight()
		hintSquare = nil
		view.redraw()
	end

	function view.setSquareIntercept(fn)
		onSquareIntercept = fn
		view.redraw()
	end

	function view.flashSquare(sq, color)
		flashOverlaySq = sq
		flashOverlayColor = color
		view.redraw()
	end

	function view.clearFlash()
		flashOverlaySq = nil
		flashOverlayColor = nil
		view.redraw()
	end

	function view.toggleHighlight(sq, color)
		if sq == nil or sq < 0 or sq > 63 then return end
		if userHighlights[sq] then
			userHighlights[sq] = nil
		else
			userHighlights[sq] = color or { 78, 186, 114 }
		end
		view.redraw()
	end

	function view.toggleUserArrow(fromSq, toSq, color)
		if fromSq == nil or toSq == nil or fromSq == toSq then return end
		for i = 1, #userArrows do
			if userArrows[i].from == fromSq and userArrows[i].to == toSq then
				table.remove(userArrows, i)
				renderUserArrows()
				return
			end
		end
		userArrows[#userArrows + 1] = { from = fromSq, to = toSq, color = color or { 78, 186, 114 } }
		renderUserArrows()
	end

	function view.clearAnnotations()
		userHighlights = {}
		userArrows = {}
		hintSquare = nil
		view.redraw()
	end

	function view.getAnnotations()
		return { highlights = userHighlights, arrows = userArrows }
	end

	function view.applyTheme(newTheme)
		theme = newTheme
		boardFrame.BackgroundColor3 = Win.color3(theme.border)
		promoCard.BackgroundColor3 = Win.color3(theme.panelBg)
		promoStroke.Color = Win.color3(theme.accent)
		for idx = 1, 4 do
			promoButtons[idx].BackgroundColor3 = Win.color3(theme.surfaceBg)
		end
		refreshPromoPieces()
		view.redraw()
	end

	view.container = container
	return view
end

return M
end

-- ==========================================================================
-- src.ui.palette
-- ==========================================================================
__CHESS_MODULES["src.ui.palette"] = function(require)
--!optimize 2
-- src/ui/palette.lua
-- ProjectUAI-style Ctrl+K Command Palette ("Find a command") with fuzzy filter,
-- keyboard navigation, dynamic submenus, and inline text-prompt mode.
local Win = require("ui-lib.window")

local M = {}

local function getUIS()
	if type(game) ~= "userdata" and type(game) ~= "table" then return nil end
	local ok, svc = pcall(function() return game:GetService("UserInputService") end)
	return ok and svc or nil
end

local function fuzzyScore(query, text)
	if query == "" then return 1 end
	local q = string.lower(query)
	local t = string.lower(text)
	local exact = t:find(q, 1, true)
	if exact then
		return 1000 - exact
	end
	local qi, score = 1, 0
	local qLen = #q
	for ti = 1, #t do
		if string.byte(t, ti) == string.byte(q, qi) then
			score = score + 10
			qi = qi + 1
			if qi > qLen then return score end
		end
	end
	return nil
end

function M.create(window, opts)
	opts = opts or {}
	local theme = opts.theme
	local getCommands = opts.getCommands or function() return {} end
	local UIS = getUIS()

	local backdrop = Instance.new("TextButton")
	backdrop.Name = "CommandPaletteBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	backdrop.BackgroundTransparency = 0.45
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.Visible = false
	backdrop.ZIndex = 40
	backdrop.Parent = window.root

	local modal = Instance.new("Frame")
	modal.Name = "PaletteModal"
	modal.Size = UDim2.new(0.76, 0, 0, 340)
	modal.Position = UDim2.new(0.12, 0, 0.12, 0)
	modal.BackgroundColor3 = Win.color3(theme.panelBg)
	modal.BorderSizePixel = 0
	modal.ZIndex = 41
	modal.Parent = backdrop

	local modalCorner = Instance.new("UICorner")
	modalCorner.CornerRadius = UDim.new(0, 10)
	modalCorner.Parent = modal
	local modalStroke = Instance.new("UIStroke")
	modalStroke.Color = Win.color3(theme.accent)
	modalStroke.Thickness = 1.5
	modalStroke.Parent = modal

	local searchBox = Instance.new("TextBox")
	searchBox.Name = "QueryInput"
	searchBox.Size = UDim2.new(1, -24, 0, 36)
	searchBox.Position = UDim2.fromOffset(12, 12)
	searchBox.BackgroundColor3 = Win.color3(theme.surfaceBg)
	searchBox.BorderSizePixel = 0
	searchBox.Font = Enum.Font.GothamMedium
	searchBox.TextSize = 13
	searchBox.TextColor3 = Win.color3(theme.text)
	searchBox.PlaceholderColor3 = Win.color3(theme.mutedText)
	searchBox.PlaceholderText = "Find a command (AI Level, Analyze, Flip, Relay, Files, Theme)..."
	searchBox.Text = ""
	searchBox.ClearTextOnFocus = false
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.ZIndex = 42
	searchBox.Parent = modal

	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 6)
	boxCorner.Parent = searchBox
	local boxPad = Instance.new("UIPadding")
	boxPad.PaddingLeft = UDim.new(0, 10)
	boxPad.PaddingRight = UDim.new(0, 10)
	boxPad.Parent = searchBox

	local hintLabel = Instance.new("TextLabel")
	hintLabel.Size = UDim2.new(1, -24, 0, 18)
	hintLabel.Position = UDim2.fromOffset(14, 52)
	hintLabel.BackgroundTransparency = 1
	hintLabel.Font = Enum.Font.Gotham
	hintLabel.TextSize = 11
	hintLabel.TextColor3 = Win.color3(theme.mutedText)
	hintLabel.TextXAlignment = Enum.TextXAlignment.Left
	hintLabel.Text = "Up/Down · Enter to run · Scroll for all commands · Esc to close"
	hintLabel.ZIndex = 42
	hintLabel.Parent = modal

	local listScroll = Instance.new("ScrollingFrame")
	listScroll.Name = "CommandList"
	listScroll.Size = UDim2.new(1, -24, 1, -84)
	listScroll.Position = UDim2.fromOffset(12, 74)
	listScroll.BackgroundTransparency = 1
	listScroll.BorderSizePixel = 0
	listScroll.ScrollBarThickness = 5
	listScroll.CanvasSize = UDim2.fromOffset(0, 0)
	listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listScroll.ZIndex = 42
	listScroll.Parent = modal

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 4)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = listScroll

	local palette = { isOpen = false }
	local filtered = {}
	local selectedIdx = 1
	local rows = {}
	local promptHandler = nil
	local submenuGetter = nil
	local renderList

	local function clearRows()
		for i = 1, #rows do
			rows[i]:Destroy()
		end
		rows = {}
	end

	local function close()
		palette.isOpen = false
		promptHandler = nil
		submenuGetter = nil
		backdrop.Visible = false
		searchBox.PlaceholderText = "Find a command (AI Level, Analyze, Flip, Relay, Files, Theme)..."
		searchBox.Text = ""
	end

	local function executeCommand(cmd)
		if not cmd then return end
		if type(cmd.submenu) == "function" then
			submenuGetter = cmd.submenu
			promptHandler = nil
			selectedIdx = 1
			searchBox.Text = ""
			searchBox.PlaceholderText = cmd.placeholder or ("Filter " .. (cmd.label or "items") .. "...")
			hintLabel.Text = (cmd.label or "Submenu") .. " — Enter to select · Esc to go back"
			renderList()
			pcall(function() searchBox:CaptureFocus() end)
			return
		end
		if type(cmd.prompt) == "table" then
			promptHandler = cmd.prompt
			clearRows()
			searchBox.Text = cmd.prompt.initial or ""
			searchBox.PlaceholderText = cmd.prompt.placeholder or "Enter value and press Enter..."
			hintLabel.Text = (cmd.prompt.title or cmd.label) .. " — Press Enter to confirm, Esc to cancel"
			pcall(function() searchBox:CaptureFocus() end)
			return
		end
		close()
		if type(cmd.run) == "function" then
			cmd.run()
		end
	end

	renderList = function()
		clearRows()
		if promptHandler then return end
		local q = searchBox.Text or ""
		local all = submenuGetter and submenuGetter() or getCommands()
		local scored = {}
		for i = 1, #all do
			local c = all[i]
			local haystack = (c.category or "") .. " " .. (c.label or "") .. " " .. (c.keywords or "")
			local sc = fuzzyScore(q, haystack)
			if sc then
				scored[#scored + 1] = { cmd = c, score = sc, order = i }
			end
		end
		table.sort(scored, function(a, b)
			if a.score ~= b.score then return a.score > b.score end
			return a.order < b.order
		end)
		filtered = {}
		local maxItems = (q == "") and #scored or math.min(40, #scored)
		for i = 1, maxItems do
			filtered[i] = scored[i].cmd
		end
		if selectedIdx > #filtered then selectedIdx = math.max(1, #filtered) end

		for i = 1, #filtered do
			local cmd = filtered[i]
			local row = Instance.new("TextButton")
			row.Size = UDim2.new(1, -6, 0, 32)
			row.BackgroundColor3 = Win.color3(i == selectedIdx and theme.accent or theme.surfaceBg)
			row.BackgroundTransparency = (i == selectedIdx) and 0.2 or 0.1
			row.BorderSizePixel = 0
			row.Text = ""
			row.LayoutOrder = i
			row.ZIndex = 43
			row.Parent = listScroll

			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0, 6)
			rc.Parent = row

			local cat = Instance.new("TextLabel")
			cat.Size = UDim2.fromOffset(92, 32)
			cat.Position = UDim2.fromOffset(10, 0)
			cat.BackgroundTransparency = 1
			cat.Font = Enum.Font.GothamBold
			cat.TextSize = 10
			cat.TextColor3 = Win.color3(theme.mutedText)
			cat.TextXAlignment = Enum.TextXAlignment.Left
			cat.Text = string.upper(cmd.category or "CMD")
			cat.ZIndex = 44
			cat.Parent = row

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -112, 1, 0)
			lbl.Position = UDim2.fromOffset(104, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamMedium
			lbl.TextSize = 12
			lbl.TextColor3 = Win.color3(theme.text)
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Text = cmd.label
			lbl.ZIndex = 44
			lbl.Parent = row

			row.MouseButton1Click:Connect(function()
				executeCommand(cmd)
			end)
			rows[#rows + 1] = row
		end
	end

	function palette.open()
		palette.isOpen = true
		promptHandler = nil
		submenuGetter = nil
		selectedIdx = 1
		backdrop.Visible = true
		searchBox.Text = ""
		searchBox.PlaceholderText = "Find a command (AI Level, Analyze, Flip, Relay, Files, Theme)..."
		hintLabel.Text = "Up/Down · Enter to run · Scroll for all commands · Esc to close"
		renderList()
		pcall(function() searchBox:CaptureFocus() end)
	end

	function palette.openSubmenu(title, getter, placeholder)
		palette.isOpen = true
		promptHandler = nil
		submenuGetter = getter
		selectedIdx = 1
		backdrop.Visible = true
		searchBox.Text = ""
		searchBox.PlaceholderText = placeholder or ("Filter " .. (title or "options") .. "...")
		hintLabel.Text = (title or "Submenu") .. " — Enter to select · Esc to close"
		renderList()
		pcall(function() searchBox:CaptureFocus() end)
	end

	function palette.toggle()
		if palette.isOpen then close() else palette.open() end
	end

	function palette.close()
		close()
	end

	function palette.getFiltered()
		return filtered
	end

	function palette.applyTheme(newTheme)
		theme = newTheme
		modal.BackgroundColor3 = Win.color3(theme.panelBg)
		modalStroke.Color = Win.color3(theme.accent)
		searchBox.BackgroundColor3 = Win.color3(theme.surfaceBg)
		searchBox.TextColor3 = Win.color3(theme.text)
		searchBox.PlaceholderColor3 = Win.color3(theme.mutedText)
		hintLabel.TextColor3 = Win.color3(theme.mutedText)
		if palette.isOpen then renderList() end
	end

	window.track(backdrop.MouseButton1Click:Connect(close))
	window.track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		if palette.isOpen and not promptHandler then
			selectedIdx = 1
			renderList()
		end
	end))
	window.track(searchBox.FocusLost:Connect(function(enterPressed)
		if not palette.isOpen or not enterPressed then return end
		if promptHandler then
			local value = searchBox.Text
			local fn = promptHandler.submit
			close()
			if type(fn) == "function" then fn(value) end
		elseif filtered[selectedIdx] then
			executeCommand(filtered[selectedIdx])
		end
	end))

	if UIS then
		window.track(UIS.InputBegan:Connect(function(input, gameProcessed)
			if not window.alive then return end
			local ctrl = UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
			if ctrl and input.KeyCode == Enum.KeyCode.K then
				palette.toggle()
				return
			end
			if not palette.isOpen then return end
			if input.KeyCode == Enum.KeyCode.Escape then
				if submenuGetter and not promptHandler then
					palette.open()
				else
					close()
				end
			elseif not promptHandler and input.KeyCode == Enum.KeyCode.Down then
				if #filtered > 0 then
					selectedIdx = (selectedIdx % #filtered) + 1
					renderList()
				end
			elseif not promptHandler and input.KeyCode == Enum.KeyCode.Up then
				if #filtered > 0 then
					selectedIdx = ((selectedIdx - 2) % #filtered) + 1
					renderList()
				end
			elseif not gameProcessed and input.KeyCode == Enum.KeyCode.Return then
				if promptHandler then
					local value = searchBox.Text
					local fn = promptHandler.submit
					close()
					if type(fn) == "function" then fn(value) end
				elseif filtered[selectedIdx] then
					executeCommand(filtered[selectedIdx])
				end
			end
		end))
	end

	return palette
end

return M
end

-- ==========================================================================
-- ui-lib.window
-- ==========================================================================
__CHESS_MODULES["ui-lib.window"] = function(require)
--!optimize 2
-- ui-lib/window.lua
-- Lightweight draggable & resizable Roblox ScreenGui window manager.
-- Includes dynamic host checks so the module loads cleanly even off-Roblox.
local M = {}

local function getService(name)
	if type(game) ~= "userdata" and type(game) ~= "table" then return nil end
	local ok, svc = pcall(function() return game:GetService(name) end)
	return ok and svc or nil
end

function M.color3(rgb)
	if typeof and Color3 and Color3.fromRGB then
		return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	end
	return rgb
end

local function resolveGuiParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	local coreGui = getService("CoreGui")
	if coreGui then
		local ok = pcall(function() return coreGui.Name end)
		if ok then return coreGui end
	end
	local players = getService("Players")
	if players and players.LocalPlayer then
		return players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			or players.LocalPlayer:WaitForChild("PlayerGui", 5)
	end
	return nil
end

function M.createWindow(opts)
	opts = opts or {}
	local UIS = getService("UserInputService")
	local Players = getService("Players")
	local parent = opts.parent or resolveGuiParent()
	if not parent then
		return nil, "no Roblox GUI container available"
	end

	local title = opts.title or "Chess Workbench"
	local width = opts.width or 760
	local height = opts.height or 540
	local minW = opts.minWidth or 520
	local minH = opts.minHeight or 380
	local theme = opts.theme

	local connections = {}
	local function track(conn)
		if conn then connections[#connections + 1] = conn end
		return conn
	end

	local screen = Instance.new("ScreenGui")
	screen.Name = opts.name or "ChessRBLX_ScreenGui"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.DisplayOrder = opts.displayOrder or 50

	if type(syn) == "table" and type(syn.protect_gui) == "function" then
		pcall(syn.protect_gui, screen)
	end
	screen.Parent = parent

	local root = Instance.new("Frame")
	root.Name = "Window"
	root.Size = UDim2.fromOffset(width, height)
	root.Position = opts.position or UDim2.new(0.5, -math.floor(width / 2), 0.5, -math.floor(height / 2))
	root.BackgroundColor3 = M.color3(theme.windowBg)
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Parent = screen

	local rootCorner = Instance.new("UICorner")
	rootCorner.CornerRadius = UDim.new(0, 10)
	rootCorner.Parent = root

	local rootStroke = Instance.new("UIStroke")
	rootStroke.Color = M.color3(theme.border)
	rootStroke.Thickness = 1.5
	rootStroke.Parent = root

	-- Title bar (drag handle)
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 38)
	header.BackgroundColor3 = M.color3(theme.panelBg)
	header.BorderSizePixel = 0
	header.Active = true
	header.Parent = root

	local headerDivider = Instance.new("Frame")
	headerDivider.Size = UDim2.new(1, 0, 0, 1)
	headerDivider.Position = UDim2.new(0, 0, 1, -1)
	headerDivider.BackgroundColor3 = M.color3(theme.border)
	headerDivider.BorderSizePixel = 0
	headerDivider.Parent = header

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.BackgroundTransparency = 1
	titleLabel.Position = UDim2.fromOffset(14, 0)
	titleLabel.Size = UDim2.new(1, -240, 1, 0)
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 14
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextColor3 = M.color3(theme.text)
	titleLabel.Text = title
	titleLabel.Parent = header

	local cmdBtn = Instance.new("TextButton")
	cmdBtn.Name = "PaletteButton"
	cmdBtn.Size = UDim2.fromOffset(122, 24)
	cmdBtn.Position = UDim2.new(1, -196, 0.5, -12)
	cmdBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
	cmdBtn.BorderSizePixel = 0
	cmdBtn.Font = Enum.Font.GothamMedium
	cmdBtn.TextSize = 11
	cmdBtn.TextColor3 = M.color3(theme.mutedText)
	cmdBtn.Text = "Commands (Ctrl+K)"
	cmdBtn.AutoButtonColor = true
	cmdBtn.Parent = header
	local cmdCorner = Instance.new("UICorner")
	cmdCorner.CornerRadius = UDim.new(0, 6)
	cmdCorner.Parent = cmdBtn
	local cmdStroke = Instance.new("UIStroke")
	cmdStroke.Color = M.color3(theme.border)
	cmdStroke.Thickness = 1
	cmdStroke.Parent = cmdBtn

	local minBtn = Instance.new("TextButton")
	minBtn.Name = "Minimize"
	minBtn.Size = UDim2.fromOffset(26, 24)
	minBtn.Position = UDim2.new(1, -64, 0.5, -12)
	minBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
	minBtn.BorderSizePixel = 0
	minBtn.Font = Enum.Font.GothamBold
	minBtn.TextSize = 14
	minBtn.TextColor3 = M.color3(theme.text)
	minBtn.Text = "-"
	minBtn.Parent = header
	local minCorner = Instance.new("UICorner")
	minCorner.CornerRadius = UDim.new(0, 6)
	minCorner.Parent = minBtn

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "Close"
	closeBtn.Size = UDim2.fromOffset(26, 24)
	closeBtn.Position = UDim2.new(1, -32, 0.5, -12)
	closeBtn.BackgroundColor3 = Color3.fromRGB(185, 62, 62)
	closeBtn.BorderSizePixel = 0
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 12
	closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeBtn.Text = "X"
	closeBtn.Parent = header
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 6)
	closeCorner.Parent = closeBtn

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Position = UDim2.fromOffset(0, 38)
	body.Size = UDim2.new(1, 0, 1, -38)
	body.BackgroundTransparency = 1
	body.Parent = root

	-- Resize grip (bottom-right)
	local grip = Instance.new("TextButton")
	grip.Name = "ResizeGrip"
	grip.Size = UDim2.fromOffset(18, 18)
	grip.Position = UDim2.new(1, -18, 1, -18)
	grip.BackgroundTransparency = 1
	grip.Text = "//"
	grip.Font = Enum.Font.Code
	grip.TextSize = 12
	grip.TextColor3 = M.color3(theme.mutedText)
	grip.ZIndex = 20
	grip.Parent = root

	-- Drag & Resize interaction
	local dragging, resizing = false, false
	local dragStartMouse, dragStartPos, dragStartSize
	local savedHeight = height
	local minimized = false

	local function clampPosition(x, y, w, h)
		local viewSize = screen.AbsoluteSize
		if viewSize.X <= 0 or viewSize.Y <= 0 then return x, y end
		local maxX = math.max(0, viewSize.X - 60)
		local maxY = math.max(0, viewSize.Y - 40)
		return math.clamp(x, -w + 80, maxX), math.clamp(y, 0, maxY)
	end

	if UIS then
		track(header.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStartMouse = Vector2.new(input.Position.X, input.Position.Y)
				dragStartPos = Vector2.new(root.AbsolutePosition.X, root.AbsolutePosition.Y)
			end
		end))

		track(grip.InputBegan:Connect(function(input)
			if minimized then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				resizing = true
				dragStartMouse = Vector2.new(input.Position.X, input.Position.Y)
				dragStartSize = Vector2.new(root.AbsoluteSize.X, root.AbsoluteSize.Y)
			end
		end))

		track(UIS.InputChanged:Connect(function(input)
			if not dragging and not resizing then return end
			if input.UserInputType ~= Enum.UserInputType.MouseMovement
				and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStartMouse
			if dragging then
				local nx, ny = clampPosition(
					dragStartPos.X + delta.X,
					dragStartPos.Y + delta.Y,
					root.AbsoluteSize.X,
					root.AbsoluteSize.Y
				)
				root.Position = UDim2.fromOffset(nx, ny)
			elseif resizing then
				local view = screen.AbsoluteSize
				local maxW = math.max(minW, view.X - 24)
				local maxH = math.max(minH, view.Y - 24)
				local nw = math.clamp(dragStartSize.X + delta.X, minW, maxW)
				local nh = math.clamp(dragStartSize.Y + delta.Y, minH, maxH)
				savedHeight = nh
				root.Size = UDim2.fromOffset(nw, nh)
			end
		end))

		track(UIS.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
				resizing = false
			end
		end))
	end

	local win = {
		screen = screen,
		root = root,
		header = header,
		body = body,
		titleLabel = titleLabel,
		cmdButton = cmdBtn,
		closeButton = closeBtn,
		alive = true,
	}

	track(minBtn.MouseButton1Click:Connect(function()
		minimized = not minimized
		if minimized then
			savedHeight = root.AbsoluteSize.Y
			body.Visible = false
			grip.Visible = false
			root.Size = UDim2.fromOffset(root.AbsoluteSize.X, 38)
			minBtn.Text = "+"
		else
			body.Visible = true
			grip.Visible = true
			root.Size = UDim2.fromOffset(root.AbsoluteSize.X, math.max(minH, savedHeight))
			minBtn.Text = "-"
		end
	end))

	function win.setTitle(text)
		titleLabel.Text = text
	end

	function win.setVisible(visible)
		screen.Enabled = visible
	end

	function win.toggle()
		screen.Enabled = not screen.Enabled
		return screen.Enabled
	end

	function win.applyTheme(newTheme)
		theme = newTheme
		root.BackgroundColor3 = M.color3(theme.windowBg)
		rootStroke.Color = M.color3(theme.border)
		header.BackgroundColor3 = M.color3(theme.panelBg)
		headerDivider.BackgroundColor3 = M.color3(theme.border)
		titleLabel.TextColor3 = M.color3(theme.text)
		cmdBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
		cmdBtn.TextColor3 = M.color3(theme.mutedText)
		cmdStroke.Color = M.color3(theme.border)
		minBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
		minBtn.TextColor3 = M.color3(theme.text)
		grip.TextColor3 = M.color3(theme.mutedText)
	end

	function win.track(conn)
		return track(conn)
	end

	function win.destroy()
		if not win.alive then return end
		win.alive = false
		for i = 1, #connections do
			pcall(function() connections[i]:Disconnect() end)
		end
		connections = {}
		pcall(function() screen:Destroy() end)
	end

	return win
end

return M
end

-- ==========================================================================
-- bootstrap (init.lua)
-- ==========================================================================
--!optimize 2
-- init.lua
-- Chess.rblx Bootstrap & Embedding SDK.
-- Runs either:
--   1. Bundled inside dist/chess.lua (`loadstring(game:HttpGet(...))()` or LocalScript),
--   2. Directly in standalone Lua/Luau (`require("init").boot(opts)`).
--
-- Supports host embedding via either loader arguments or getgenv().CHESS_RBLX_CONTEXT.
local VERSION = "1.0.0"

local loaderRequire = (__CHESS_REQUIRE ~= nil) and __CHESS_REQUIRE or require
local buildId = (type(__CHESS_BUILD) == "string") and __CHESS_BUILD or ("dev-" .. VERSION)

local Engine = loaderRequire("src.core.engine")
local Mods = loaderRequire("mods.registry")
local Storage = loaderRequire("src.storage.storage")
local Relay = loaderRequire("src.net.relay")

local hostContext = ...

local function getGlobalEnv()
	if type(getgenv) == "function" then
		local ok, env = pcall(getgenv)
		if ok and type(env) == "table" then
			return env
		end
	end
	return _G
end

local function isRobloxClient()
	if type(game) ~= "userdata" and type(game) ~= "table" then
		return false
	end
	local ok, players = pcall(function() return game:GetService("Players") end)
	if not ok or not players then
		return false
	end
	return players.LocalPlayer ~= nil or type(gethui) == "function"
end

local function resolveContext(explicitOpts)
	local env = getGlobalEnv()
	local globalCtx = rawget(env, "CHESS_RBLX_CONTEXT")
	local ctx = {}
	if type(globalCtx) == "table" then
		for k, v in pairs(globalCtx) do ctx[k] = v end
	end
	if type(hostContext) == "table" then
		for k, v in pairs(hostContext) do ctx[k] = v end
	end
	if type(explicitOpts) == "table" then
		for k, v in pairs(explicitOpts) do ctx[k] = v end
	end
	return ctx
end

local SLOT_KEY = "__ChessRBLXClient"

local function boot(explicitOpts)
	local ctx = resolveContext(explicitOpts)
	local env = getGlobalEnv()
	local existing = rawget(env, SLOT_KEY)

	if existing and existing.alive then
		if existing.build == buildId and ctx.reload ~= true then
			if existing.app and existing.app.window then
				if ctx.reuse ~= true then
					existing.app.window.toggle()
				else
					existing.app.window.setVisible(true)
				end
			end
			return existing
		end
		if type(existing.Unload) == "function" then
			pcall(existing.Unload)
		end
	end

	if ctx.mods then
		Mods.applyMods(ctx.mods)
	end

	local vault = Storage.createVault({
		folder = ctx.vaultFolder or "ChessRBLX",
		secret = ctx.vaultSecret or "",
		useLuaIO = ctx.useLuaIO,
	})
	pcall(vault.load)

	local relay = Relay.create(ctx.relayConfig or {})

	local app = nil
	if ctx.headless ~= true and isRobloxClient() then
		local App = loaderRequire("src.ui.app")
		ctx.vault = vault
		ctx.relay = relay
		local mounted, err = App.mount(ctx)
		if mounted then
			app = mounted
		else
			warn("[chess-rblx] GUI mount skipped: " .. tostring(err))
		end
	end

	local sdk = {
		version = VERSION,
		build = buildId,
		alive = true,
		headless = (app == nil),
		Engine = Engine,
		Mods = Mods,
		Storage = Storage,
		Relay = relay,
		Vault = vault,
		App = app,
	}

	function sdk.Search(fenOrPos, opts)
		if app and app.isRelayLocked and app.isRelayLocked() then
			return nil, "Fair Play: Search disabled during active 2P Relay"
		end
		local pos = (type(fenOrPos) == "string") and assert(Engine.fromFEN(fenOrPos)) or (fenOrPos or Engine.initialPosition())
		return Engine.search(pos, opts)
	end

	function sdk.Analyze(fenOrPos, opts)
		if app and app.isRelayLocked and app.isRelayLocked() then
			return nil, "Fair Play: Analysis disabled during active 2P Relay"
		end
		local pos = (type(fenOrPos) == "string") and assert(Engine.fromFEN(fenOrPos)) or (fenOrPos or Engine.initialPosition())
		return Engine.analyze(pos, opts)
	end

	function sdk.DetectOpening(moves, startFEN, uptoPly)
		return Engine.detectOpening(moves, startFEN, uptoPly)
	end

	function sdk.FlipSide()
		if app then app.flipBoard() end
	end

	function sdk.ToggleAnalysis()
		if app then return app.toggleAnalysis() end
		return false
	end

	function sdk.ReviewGame(opts)
		if app then return app.reviewGame(opts) end
		return false
	end

	function sdk.IsRelayLocked()
		return (app and app.isRelayLocked) and app.isRelayLocked() or false
	end

	function sdk.SetPreset(presetId)
		if app then
			app.setPreset(presetId)
		else
			vault.setSetting("preset", Engine.preset(presetId).id)
		end
	end

	function sdk.SetTheme(themeId)
		if app then
			app.setTheme(themeId)
		else
			vault.setSetting("theme", Mods.getTheme(themeId).id)
		end
	end

	function sdk.SetWeights(weightId)
		if app then
			app.setWeights(weightId)
		else
			vault.setSetting("weights", Mods.getWeights(weightId).id)
		end
	end

	function sdk.ImportFEN(fen)
		if app then return app.importFEN(fen) end
		return Engine.fromFEN(fen)
	end

	function sdk.ImportPGN(pgn)
		if app then return app.importPGN(pgn) end
		return Engine.importPGN(pgn)
	end

	function sdk.ExportPGN(game)
		return Engine.exportPGN(game)
	end

	sdk.Puzzles = Engine.Puzzles
	sdk.ListOpenings = Engine.listOpenings

	function sdk.StartPuzzle(idOrIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startPuzzle(idOrIdx) end
		return false, "no-ui"
	end

	function sdk.NextPuzzle()
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.nextPuzzle() end
		return false, "no-ui"
	end

	function sdk.StartPuzzleRush(durationSec)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startPuzzleRush(durationSec) end
		return false, "no-ui"
	end

	function sdk.StartCoordDrill(durationSec, seedSq)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startCoordDrill(durationSec, seedSq) end
		return false, "no-ui"
	end

	function sdk.StartEndgameDrill(idOrIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startEndgameDrill(idOrIdx) end
		return false, "no-ui"
	end

	function sdk.StartMistakeDrills()
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startMistakeDrills() end
		return false, "no-ui"
	end

	function sdk.StartOpeningPractice(uciLine, label, sideToPlay)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startOpeningPractice(uciLine, label, sideToPlay) end
		return false, "no-ui"
	end

	function sdk.ToggleBlindfold(flag)
		if app then return app.toggleBlindfold(flag) end
		return false
	end

	function sdk.Toggle()
		if app and app.window then
			return app.window.toggle()
		end
		return false
	end

	function sdk.Unload()
		if not sdk.alive then return end
		sdk.alive = false
		if app then
			app.unload()
			app = nil
		end
		if rawget(env, SLOT_KEY) == sdk then
			rawset(env, SLOT_KEY, nil)
		end
		if rawget(env, "ChessRBLX") == sdk then
			rawset(env, "ChessRBLX", nil)
		end
	end

	if app then
		local prevOnUnload = ctx.onUnload
		ctx.onUnload = function()
			sdk.alive = false
			if rawget(env, SLOT_KEY) == sdk then
				rawset(env, SLOT_KEY, nil)
			end
			if rawget(env, "ChessRBLX") == sdk then
				rawset(env, "ChessRBLX", nil)
			end
			if type(prevOnUnload) == "function" then
				pcall(prevOnUnload)
			end
		end
	end

	rawset(env, SLOT_KEY, sdk)
	if ctx.exportGlobal ~= false then
		rawset(env, "ChessRBLX", sdk)
	end

	return sdk
end

-- Auto-boot when executed directly (dist/chess.lua loadstring or top-level LocalScript).
-- When required as a Lua library module in headless tests, callers can invoke .boot(opts).
if __CHESS_MODULES ~= nil or (type(hostContext) == "table") or isRobloxClient() then
	return boot()
end

return {
	VERSION = VERSION,
	BUILD = buildId,
	boot = boot,
	Engine = Engine,
	Mods = Mods,
	Storage = Storage,
	Relay = Relay,
}
