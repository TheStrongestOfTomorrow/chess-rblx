--!optimize 2
-- Chess.rblx 1.0.0 -- Pure-Luau Chess Engine & Interactive ScreenGui Workbench
-- Build: 1.0.0-9473b948dbee
-- Generated deterministically by tools/bundle.lua. Do not edit manually.
-- 18 modules, 125490 bytes of source.
--
--   mods.registry                  1997 bytes  bf008b4f5f670200
--   mods.themes                    3712 bytes  26b65f7844b4e200
--   mods.weights                   2055 bytes  5ff2ea781232b800
--   src.core.bit32                 1554 bytes  5fa1c8c07f256400
--   src.core.board                10480 bytes  596dc390c00f1600
--   src.core.engine                3351 bytes  4152f8f02587a8e0
--   src.core.evaluate              4428 bytes  7ad24ea8c6aa2c00
--   src.core.fen                   7345 bytes  528ddbe0169e0c00
--   src.core.moves                 5604 bytes  15541a77ced84b80
--   src.core.search                7123 bytes  16d5db1018be9400
--   src.core.zobrist               2304 bytes  75d47fd0ce9ac800
--   src.net.relay                  4517 bytes  a4e99260553d8400
--   src.storage.storage           10146 bytes  8046bb68092cd400
--   src.ui.app                    20570 bytes  87c3b3202db39c00
--   src.ui.assets                  6062 bytes  c824addf04ced800
--   src.ui.board                  14659 bytes  5864fc3831b79c00
--   src.ui.palette                 9655 bytes  80aa37e0f91b4c00
--   ui-lib.window                  9928 bytes  b85994a0f8b90800

local __CHESS_BUILD = "1.0.0-9473b948dbee"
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
-- src.core.engine
-- ==========================================================================
__CHESS_MODULES["src.core.engine"] = function(require)
--!optimize 2
-- src/core/engine.lua
-- Public engine facade: ties together board, moves, search, FEN/PGN, evaluation,
-- difficulty/ELO presets, and Perft verification. Pure Luau/Lua.
local B = require("src.core.board")
local Mv = require("src.core.moves")
local SR = require("src.core.search")
local FEN = require("src.core.fen")
local EV = require("src.core.evaluate")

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

M.PRESETS = {
	{ id = "beginner",     label = "Beginner (~800)",      depth = 2, time = 0.40 },
	{ id = "casual",       label = "Casual (~1200)",       depth = 3, time = 0.70 },
	{ id = "intermediate", label = "Intermediate (~1500)", depth = 4, time = 1.00 },
	{ id = "strong",       label = "Strong (~1800)",       depth = 5, time = 1.25 },
	{ id = "expert",       label = "Expert (~2100)",       depth = 6, time = 1.60 },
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

function M.gameStatus(pos)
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
	return inCheck and "check" or "ongoing", nil
end

function M.search(pos, opts)
	opts = opts or {}
	local p = M.preset(opts.preset or M.DEFAULT_PRESET)
	return SR.search(pos, {
		timeLimit = opts.timeLimit or p.time,
		maxDepth = opts.maxDepth or p.depth,
		yield = opts.yield,
		clock = opts.clock,
		weights = opts.weights,
		ttSize = opts.ttSize,
		yieldEvery = opts.yieldEvery or 2500,
		frameBudget = opts.frameBudget,
	})
end

function M.bestMove(pos, opts)
	return M.search(pos, opts)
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
		local san = FEN.toSAN(pos, m)
		local prev = B.applyMove(pos, m)
		local n = M.perft(pos, depth - 1)
		B.unmake(pos, m, prev)
		total = total + n
		lines[#lines + 1] = san .. ": " .. tostring(n)
	end
	return total, lines
end

return M
end

-- ==========================================================================
-- src.core.evaluate
-- ==========================================================================
__CHESS_MODULES["src.core.evaluate"] = function(require)
--!optimize 2
-- src/core/evaluate.lua
-- Material + Piece-Square Table (PST) evaluation with moddable weights.
-- Positive scores favour WHITE (in centipawns). Pure Luau/Lua.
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
	[P_BISHOP] = 330,
	[P_ROOK] = 500,
	[P_QUEEN] = 900,
	[P_KING] = 0,
}

-- PST tables are ordered in standard FEN visual layout:
-- indices 1..8 = rank 8 (a8..h8), ..., indices 57..64 = rank 1 (a1..h1).
-- For White on square s (a1=0..h8=63), flip rank via bit.bxor(s, 56).
-- For Black on square s, mirror vertically back to White perspective = s itself.
local PST_PAWN = {
	 0,  0,  0,  0,  0,  0,  0,  0,
	50, 50, 50, 50, 50, 50, 50, 50,
	10, 10, 20, 30, 30, 20, 10, 10,
	 5,  5, 10, 25, 25, 10,  5,  5,
	 0,  0,  0, 20, 20,  0,  0,  0,
	 5, -5,-10,  0,  0,-10, -5,  5,
	 5, 10, 10,-20,-20, 10, 10,  5,
	 0,  0,  0,  0,  0,  0,  0,  0,
}
local PST_KNIGHT = {
	-50,-40,-30,-30,-30,-30,-40,-50,
	-40,-20,  0,  0,  0,  0,-20,-40,
	-30,  0, 10, 15, 15, 10,  0,-30,
	-30,  5, 15, 20, 20, 15,  5,-30,
	-30,  0, 15, 20, 20, 15,  0,-30,
	-30,  5, 10, 15, 15, 10,  5,-30,
	-40,-20,  0,  5,  5,  0,-20,-40,
	-50,-40,-30,-30,-30,-30,-40,-50,
}
local PST_BISHOP = {
	-20,-10,-10,-10,-10,-10,-10,-20,
	-10,  0,  0,  0,  0,  0,  0,-10,
	-10,  0,  5, 10, 10,  5,  0,-10,
	-10,  5,  5, 10, 10,  5,  5,-10,
	-10,  0, 10, 10, 10, 10,  0,-10,
	-10, 10, 10, 10, 10, 10, 10,-10,
	-10,  5,  0,  0,  0,  0,  5,-10,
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
	  0,  0,  5,  5,  5,  5,  0, -5,
	-10,  5,  5,  5,  5,  5,  0,-10,
	-10,  0,  5,  0,  0,  0,  0,-10,
	-20,-10,-10, -5, -5,-10,-10,-20,
}
local PST_KING = {
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-20,-30,-30,-40,-40,-30,-30,-20,
	-10,-20,-20,-20,-20,-20,-20,-10,
	 20, 20,  0,  0,  0,  0, 20, 20,
	 20, 30, 10,  0,  0, 10, 30, 20,
}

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
	doubledPawn = 20,
	isolatedPawn = 15,
	bishopPair = 25,
}

local function evaluate(pos, weights)
	local W = weights or DEFAULT
	local values, pst = W.values, W.pst
	local b, score = pos.board, 0
	local wp = tableCreate(8, 0)
	local bp = tableCreate(8, 0)
	if #wp < 8 then
		for i = 1, 8 do wp[i] = 0; bp[i] = 0 end
	end
	local wBishops, bBishops = 0, 0

	for s = 0, 63 do
		local p = b[s]
		if p ~= 0 then
			local t, isWhite = B.typeOf(p), (p > 0)
			local idx = isWhite and bit.bxor(s, 56) or s
			local v = values[t] + pst[t][idx + 1]
			if isWhite then
				score = score + v
				if t == P_BISHOP then wBishops = wBishops + 1 end
			else
				score = score - v
				if t == P_BISHOP then bBishops = bBishops + 1 end
			end
			if t == P_PAWN then
				local f = (s % 8) + 1
				if isWhite then wp[f] = wp[f] + 1 else bp[f] = bp[f] + 1 end
			end
		end
	end

	local bpBonus = W.bishopPair or 0
	if wBishops >= 2 then score = score + bpBonus end
	if bBishops >= 2 then score = score - bpBonus end

	local dw, iw = W.doubledPawn or 20, W.isolatedPawn or 15
	for f = 1, 8 do
		if wp[f] > 1 then score = score - (wp[f] - 1) * dw end
		if bp[f] > 1 then score = score + (bp[f] - 1) * dw end
		local wl = (f > 1) and wp[f - 1] or 0
		local wr = (f < 8) and wp[f + 1] or 0
		if wp[f] > 0 and wl == 0 and wr == 0 then score = score - iw end
		local bl = (f > 1) and bp[f - 1] or 0
		local br = (f < 8) and bp[f + 1] or 0
		if bp[f] > 0 and bl == 0 and br == 0 then score = score + iw end
	end
	return score
end

local M = {}
M.DEFAULT = DEFAULT
M.evaluate = evaluate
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
-- src.core.search
-- ==========================================================================
__CHESS_MODULES["src.core.search"] = function(require)
--!optimize 2
-- src/core/search.lua
-- Iterative-deepening negamax with alpha-beta pruning, quiescence search,
-- Zobrist transposition table, MVV-LVA + killer + history move ordering,
-- and cooperative os.clock() / task.wait() frame yielding every 2,500 nodes.
-- Pure Luau/Lua (no Roblox API dependencies; dynamic task.wait fallback).
local B = require("src.core.board")
local Mv = require("src.core.moves")
local EV = require("src.core.evaluate")
local Zob = require("src.core.zobrist")

local tableCreate = table.create or function(n)
	return {}
end

local MATE, INF = 1000000, 2000000

local function defaultYield()
	if type(task) == "table" and type(task.wait) == "function" then
		task.wait()
	end
end

local function moveKey(m)
	return m.from * 64 + m.to + m.promo * 4096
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

local function orderMoves(moves, ttKey, ply, killers, history, VALUES)
	local kt = killers[ply]
	local k1 = kt and kt[1] or -1
	local k2 = kt and kt[2] or -1
	for i = 1, #moves do
		local m = moves[i]
		local mk = moveKey(m)
		local s = 0
		if mk == ttKey then
			s = 1000000
		elseif m.cap ~= 0 then
			local victim = B.typeOf(m.cap)
			local att = B.typeOf(m.piece)
			s = 100000 + (VALUES[victim] or 0) * 16 - (VALUES[att] or 0)
		elseif mk == k1 or mk == k2 then
			s = 90000
		else
			local hp = history[m.piece]
			s = hp and hp[m.to] or 0
		end
		if m.promo ~= 0 then
			s = s + 800 + (VALUES[B.typeOf(m.promo)] or 0)
		end
		m.score = s
	end
	table.sort(moves, function(a, b) return a.score > b.score end)
end

local function search(pos, opts)
	opts = opts or {}
	local timeLimit = opts.timeLimit or 1.0
	local maxDepth = opts.maxDepth or 6
	local yieldFn = opts.yield or defaultYield
	local getTime = opts.clock or os.clock
	local weights = opts.weights
	local VALUES = (weights and weights.values) or EV.DEFAULT.values
	local TT_SIZE = opts.ttSize or 65536
	local mask = TT_SIZE - 1
	local yieldEvery = opts.yieldEvery or 2500
	local frameBudget = opts.frameBudget
	if frameBudget == nil then frameBudget = 0.008 end

	local now0 = getTime()
	local ctx = {
		tt = {},
		killers = {},
		history = {},
		nodes = 0,
		timeUp = false,
		start = now0,
		lastYield = now0,
		timeLimit = timeLimit,
		mask = mask,
	}

	local function maybeYield()
		ctx.nodes = ctx.nodes + 1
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
		if not inCheck then
			local stand = (pos.side == 1) and EV.evaluate(pos, weights) or -EV.evaluate(pos, weights)
			if stand >= beta then return beta end
			if stand > alpha then alpha = stand end
		end
		local moves = inCheck and Mv.legal(pos) or genCaptures(pos, pos.side)
		if #moves == 0 then
			return inCheck and (-MATE + ply) or alpha
		end
		orderMoves(moves, -1, ply, ctx.killers, ctx.history, VALUES)
		local legalSeen = 0
		for i = 1, #moves do
			local m = moves[i]
			local prev = B.applyMove(pos, m)
			local moverSide = -pos.side
			local ksq = (B.typeOf(m.piece) == B.P_KING) and m.to or B.findKing(pos.board, moverSide)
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
		if inCheck and legalSeen == 0 then
			return -MATE + ply
		end
		return alpha
	end

	local function negamax(depth, alpha, beta, ply)
		maybeYield()
		if ctx.timeUp then return alpha end
		if pos.halfmove >= 100 then return 0 end

		local key = pos.key
		local idx = Zob.index(key, ctx.mask)
		local entry = ctx.tt[idx]
		local ttMove = nil
		if entry and Zob.equal(entry.key, key) then
			ttMove = entry.move
			if entry.depth >= depth then
				if entry.flag == 0 then return entry.value end
				if entry.flag == 1 and entry.value > alpha then alpha = entry.value end
				if entry.flag == 2 and entry.value < beta then beta = entry.value end
				if alpha >= beta then return entry.value end
			end
		end

		if depth <= 0 then
			return quiesce(alpha, beta, ply)
		end

		local inCheck = B.isSquareAttacked(pos.board, B.findKing(pos.board, pos.side), -pos.side)
		local moves = Mv.legal(pos)
		if #moves == 0 then
			return inCheck and (-MATE + ply) or 0
		end

		orderMoves(moves, ttMove and moveKey(ttMove) or -1, ply, ctx.killers, ctx.history, VALUES)
		local best, alphaOrig, bestMove = -INF, alpha, nil
		for i = 1, #moves do
			local m = moves[i]
			local prev = B.applyMove(pos, m)
			local sc = -negamax(depth - 1, -beta, -alpha, ply + 1)
			B.unmake(pos, m, prev)
			if ctx.timeUp then return alpha end
			if sc > best then
				best = sc
				bestMove = m
			end
			if sc > alpha then alpha = sc end
			if alpha >= beta then
				if m.cap == 0 then
					local kt = ctx.killers[ply]
					ctx.killers[ply] = { moveKey(m), kt and kt[1] or -1 }
					local hp = ctx.history[m.piece]
					if not hp then
						hp = {}
						ctx.history[m.piece] = hp
					end
					hp[m.to] = (hp[m.to] or 0) + depth * depth
				end
				break
			end
		end

		local flag = (best <= alphaOrig) and 2 or (best >= beta and 1 or 0)
		ctx.tt[idx] = {
			key = { lo = key.lo, hi = key.hi },
			depth = depth,
			flag = flag,
			value = best,
			move = bestMove,
		}
		return best
	end

	local first = Mv.legal(pos)
	if #first == 0 then
		local inCheck = B.isSquareAttacked(pos.board, B.findKing(pos.board, pos.side), -pos.side)
		return nil, inCheck and -MATE or 0, 0, 0
	end

	local bestMove, bestScore, depthReached = first[1], 0, 0
	for depth = 1, maxDepth do
		if ctx.timeUp then break end
		local moves = Mv.legal(pos)
		if #moves == 0 then break end
		orderMoves(moves, bestMove and moveKey(bestMove) or -1, 0, ctx.killers, ctx.history, VALUES)
		local bestVal, localBest, a = -INF, nil, -INF
		for i = 1, #moves do
			local m = moves[i]
			local prev = B.applyMove(pos, m)
			local sc = -negamax(depth - 1, -INF, -a, 1)
			B.unmake(pos, m, prev)
			if ctx.timeUp then break end
			if sc > bestVal then
				bestVal = sc
				localBest = m
			end
			if sc > a then a = sc end
		end
		if not ctx.timeUp and localBest then
			bestMove, bestScore, depthReached = localBest, bestVal, depth
		end
		-- Stop early if a forced mate was already found.
		if bestScore >= MATE - 100 or bestScore <= -MATE + 100 then
			break
		end
	end
	return bestMove, bestScore, ctx.nodes, depthReached
end

local M = {}
M.search = search
M.moveKey = moveKey
M.genCaptures = genCaptures
M.orderMoves = orderMoves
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

return M
end

-- ==========================================================================
-- src.net.relay
-- ==========================================================================
__CHESS_MODULES["src.net.relay"] = function(require)
--!optimize 2
-- src/net/relay.lua
-- Optional HTTP relay adapter (sendMove / pollMove) for 2-player matches.
-- Works with Roblox HttpService, executor request() / http_request(), or
-- injected custom transport functions for standalone tests.
local Storage = require("src.storage.storage")

local M = {}

local function resolveTransport(customHttp)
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
	local roomId = opts.roomId or "default"
	local playerId = opts.playerId or "player1"
	local transport = resolveTransport(opts.transport)

	local adapter = {
		enabled = (baseUrl ~= "" and transport ~= nil),
		baseUrl = baseUrl,
		roomId = roomId,
		playerId = playerId,
		lastPly = 0,
	}

	function adapter.configure(cfg)
		if cfg.baseUrl ~= nil then baseUrl = (cfg.baseUrl):gsub("/+$", ""); adapter.baseUrl = baseUrl end
		if cfg.roomId ~= nil then roomId = cfg.roomId; adapter.roomId = roomId end
		if cfg.playerId ~= nil then playerId = cfg.playerId; adapter.playerId = playerId end
		if cfg.transport ~= nil then transport = resolveTransport(cfg.transport) end
		adapter.enabled = (baseUrl ~= "" and transport ~= nil)
	end

	function adapter.sendMove(payload)
		if not adapter.enabled then
			return false, "relay not configured"
		end
		local body = Storage.encodeJSON({
			roomId = roomId,
			playerId = playerId,
			ply = payload.ply or 0,
			uci = payload.uci or "",
			san = payload.san or "",
			fen = payload.fen or "",
		})
		local ok, status, resBody = transport({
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
		local url = string.format("%s/rooms/%s/moves?after=%d&player=%s", baseUrl, roomId, since, playerId)
		local ok, status, resBody = transport({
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
			if data.ply then adapter.lastPly = data.ply end
			return data
		end
		if type(data) == "table" and type(data.moves) == "table" and #data.moves > 0 then
			local mv = data.moves[1]
			if mv.ply and mv.ply > adapter.lastPly then
				adapter.lastPly = mv.ply
			end
			return mv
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
-- Optional encrypted/local persistence vault for PGN history & settings.
-- Automatically adapts to Roblox executor file APIs (writefile/readfile),
-- standard Lua io.open (when enabled), or an in-memory fallback.
local bit = require("src.core.bit32")

local M = {}

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_REV = {}
for i = 1, 64 do
	B64_REV[string.sub(B64, i, i)] = i - 1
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

function M.createVault(opts)
	opts = opts or {}
	local folder = opts.folder or "ChessRBLX"
	local file = opts.file or (folder .. "/vault.dat")
	local secret = opts.secret or ""
	local memoryStore = {}

	local writeFn = rawget(_G, "writefile")
	local readFn = rawget(_G, "readfile")
	local isfileFn = rawget(_G, "isfile")
	local makefolderFn = rawget(_G, "makefolder")
	local isfolderFn = rawget(_G, "isfolder")

	if type(getgenv) == "function" then
		local ok, g = pcall(getgenv)
		if ok and type(g) == "table" then
			writeFn = writeFn or g.writefile
			readFn = readFn or g.readfile
			isfileFn = isfileFn or g.isfile
			makefolderFn = makefolderFn or g.makefolder
			isfolderFn = isfolderFn or g.isfolder
		end
	end

	local backend = "memory"
	if type(writeFn) == "function" and type(readFn) == "function" then
		backend = "executor_fs"
	elseif opts.useLuaIO and type(io) == "table" and type(io.open) == "function" then
		backend = "lua_io"
	end

	local vault = {
		backend = backend,
		data = {
			settings = {
				preset = "intermediate",
				theme = "slate_dark",
				weights = "balanced",
				flipped = false,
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
		if backend == "executor_fs" then
			if type(makefolderFn) == "function" and (type(isfolderFn) ~= "function" or not isfolderFn(folder)) then
				pcall(makefolderFn, folder)
			end
			local ok, err = pcall(writeFn, file, sealed)
			return ok, err
		elseif backend == "lua_io" then
			local fh, err = io.open(file, "wb")
			if not fh then return false, err end
			fh:write(sealed)
			fh:close()
			return true
		else
			memoryStore[file] = sealed
			return true
		end
	end

	function vault.load()
		local raw
		if backend == "executor_fs" then
			if type(isfileFn) == "function" and not isfileFn(file) then
				return false, "no saved vault"
			end
			local ok, res = pcall(readFn, file)
			if not ok or type(res) ~= "string" then return false, "read failed" end
			raw = res
		elseif backend == "lua_io" then
			local fh = io.open(file, "rb")
			if not fh then return false, "no saved vault" end
			raw = fh:read("*a")
			fh:close()
		else
			raw = memoryStore[file]
			if not raw then return false, "empty memory vault" end
		end
		local plain, derr = M.decrypt(raw, secret)
		if not plain then return false, derr end
		local parsed, jerr = M.decodeJSON(plain)
		if not parsed or type(parsed) ~= "table" then return false, jerr or "corrupt vault" end
		vault.data.settings = parsed.settings or vault.data.settings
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
-- Main ScreenGui chess workbench orchestrating the board, AI engine,
-- Command Palette, custom themes/PST mods, encrypted vault, and 2P HTTP relay.
local Engine = require("src.core.engine")
local Win = require("ui-lib.window")
local BoardUI = require("src.ui.board")
local PaletteUI = require("src.ui.palette")
local Mods = require("mods.registry")
local Storage = require("src.storage.storage")
local Relay = require("src.net.relay")

local M = {}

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

	local relay = context.relay or Relay.create(context.relayConfig or {})
	local currentTheme = Mods.getTheme(context.theme or vault.getSetting("theme", "slate_dark"))
	local currentWeights = Mods.getWeights(context.weights or vault.getSetting("weights", "balanced"))
	local currentPreset = context.preset or vault.getSetting("preset", Engine.DEFAULT_PRESET)
	local flipped = (context.flipped ~= nil) and context.flipped or vault.getSetting("flipped", false)
	local twoPlayerMode = context.twoPlayer == true
	local humanSide = context.humanSide or Engine.WHITE

	local win, err = Win.createWindow({
		title = "Chess.rblx — Luau Workbench",
		width = context.width or 780,
		height = context.height or 540,
		theme = currentTheme,
	})
	if not win then
		return nil, err
	end

	-- Main split layout inside window.body
	local leftPane = Instance.new("Frame")
	leftPane.Name = "BoardPane"
	leftPane.Size = UDim2.new(0.64, -14, 1, -20)
	leftPane.Position = UDim2.fromOffset(12, 10)
	leftPane.BackgroundTransparency = 1
	leftPane.Parent = win.body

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
	statusTitle.Size = UDim2.new(1, 0, 0, 22)
	statusTitle.BackgroundTransparency = 1
	statusTitle.Font = Enum.Font.GothamBold
	statusTitle.TextSize = 14
	statusTitle.TextXAlignment = Enum.TextXAlignment.Left
	statusTitle.TextColor3 = Win.color3(currentTheme.text)
	statusTitle.Text = "White to move"
	statusTitle.Parent = rightPane

	local metaLabel = Instance.new("TextLabel")
	metaLabel.Size = UDim2.new(1, 0, 0, 34)
	metaLabel.Position = UDim2.fromOffset(0, 24)
	metaLabel.BackgroundTransparency = 1
	metaLabel.Font = Enum.Font.Gotham
	metaLabel.TextSize = 11
	metaLabel.TextWrapped = true
	metaLabel.TextXAlignment = Enum.TextXAlignment.Left
	metaLabel.TextYAlignment = Enum.TextYAlignment.Top
	metaLabel.TextColor3 = Win.color3(currentTheme.mutedText)
	metaLabel.Parent = rightPane

	local toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.new(1, 0, 0, 22)
	toastLabel.Position = UDim2.fromOffset(0, 58)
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
	moveScroll.Size = UDim2.new(1, 0, 1, -168)
	moveScroll.Position = UDim2.fromOffset(0, 86)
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

	local btnGrid = Instance.new("Frame")
	btnGrid.Size = UDim2.new(1, 0, 0, 74)
	btnGrid.Position = UDim2.new(0, 0, 1, -74)
	btnGrid.BackgroundTransparency = 1
	btnGrid.Parent = rightPane

	local btnLayout = Instance.new("UIGridLayout")
	btnLayout.CellSize = UDim2.new(0.48, 0, 0, 32)
	btnLayout.CellPadding = UDim2.new(0.04, 0, 0, 8)
	btnLayout.Parent = btnGrid

	local actionButtons = {}
	local function makeButton(label, onClick)
		local b = Instance.new("TextButton")
		b.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 12
		b.TextColor3 = Win.color3(currentTheme.text)
		b.Text = label
		b.Parent = btnGrid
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
	local lastTelemetry = { score = 0, depth = 0, nodes = 0 }
	local searchToken = 0
	local botThinking = false
	local boardView

	local app = {
		window = win,
		vault = vault,
		relay = relay,
		alive = true,
	}

	local function notify(msg)
		toastLabel.Text = msg
	end

	local function updateSidebar()
		local status, result = Engine.gameStatus(pos)
		local sideName = (pos.side == Engine.WHITE) and "White" or "Black"
		if status == "checkmate" then
			statusTitle.Text = "Checkmate (" .. tostring(result) .. ")"
		elseif status == "stalemate" then
			statusTitle.Text = "Stalemate (1/2-1/2)"
		elseif status == "fifty-move" then
			statusTitle.Text = "Draw: 50-move rule"
		elseif botThinking then
			statusTitle.Text = sideName .. " thinking..."
		elseif status == "check" then
			statusTitle.Text = sideName .. " in check!"
		else
			statusTitle.Text = sideName .. " to move"
		end

		local presetObj = Engine.preset(currentPreset)
		local modeLabel = twoPlayerMode and "2P Relay" or ("Bot: " .. presetObj.label)
		metaLabel.Text = string.format(
			"%s | PST: %s\nEval %+d cp | d%d (%d nodes)",
			modeLabel,
			currentWeights.name or currentWeights.id,
			lastTelemetry.score or 0,
			lastTelemetry.depth or 0,
			lastTelemetry.nodes or 0
		)

		if #sanLog == 0 then
			moveText.Text = "(No moves yet)"
		else
			local lines = {}
			for i = 1, #sanLog, 2 do
				local n = math.floor((i - 1) / 2) + 1
				local w = sanLog[i] or ""
				local bl = sanLog[i + 1]
				lines[#lines + 1] = bl and string.format("%d. %s %s", n, w, bl) or string.format("%d. %s", n, w)
			end
			moveText.Text = table.concat(lines, "\n")
		end
	end

	local function syncBoard()
		local last = historyMoves[#historyMoves]
		local allowInput = not botThinking and (twoPlayerMode or pos.side == humanSide)
		local activeSide = twoPlayerMode and 0 or humanSide
		boardView.setInteractive(allowInput, activeSide)
		boardView.setPosition(pos, last, flipped)
		updateSidebar()
	end

	local function commitMove(move)
		local san = Engine.toSAN(pos, move)
		local prev = Engine.applyMove(pos, move)
		historyMoves[#historyMoves + 1] = move
		historyStates[#historyStates + 1] = prev
		sanLog[#sanLog + 1] = san

		local status, result = Engine.gameStatus(pos)
		if type(context.hooks) == "table" and type(context.hooks.onMove) == "function" then
			pcall(context.hooks.onMove, { san = san, uci = Engine.toUCI(move), fen = Engine.toFEN(pos), status = status })
		end
		if result then
			vault.recordGame({
				pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = result }),
				result = result,
				preset = currentPreset,
				fen = Engine.toFEN(pos),
			})
			if type(context.hooks) == "table" and type(context.hooks.onGameOver) == "function" then
				pcall(context.hooks.onGameOver, result)
			end
		end
		syncBoard()
		return san, result
	end

	local function triggerBotMove(force)
		if not app.alive then return end
		if not force and twoPlayerMode then return end
		local status = Engine.gameStatus(pos)
		if status == "checkmate" or status == "stalemate" or status == "fifty-move" then return end
		if not force and pos.side == humanSide then return end

		searchToken = searchToken + 1
		local myToken = searchToken
		botThinking = true
		syncBoard()

		spawnTask(function()
			local best, score, nodes, depth = Engine.search(pos, {
				preset = currentPreset,
				weights = currentWeights,
				yield = function() waitFrame(0) end,
				yieldEvery = 2500,
			})
			if not app.alive or myToken ~= searchToken then
				return
			end
			botThinking = false
			lastTelemetry = { score = score or 0, depth = depth or 0, nodes = nodes or 0 }
			if best then
				local san = commitMove(best)
				notify(string.format("Bot played %s (d%d, %d nodes)", san, depth or 0, nodes or 0))
			else
				syncBoard()
			end
		end)
	end

	local function onUserMove(move)
		if botThinking then return end
		local san, result = commitMove(move)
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
		elseif not result and not twoPlayerMode then
			triggerBotMove()
		end
	end

	boardView = BoardUI.create(leftPane, {
		theme = currentTheme,
		flipped = flipped,
		humanSide = humanSide,
		assetBaseUrl = context.assetBaseUrl,
		assetCacheDir = context.assetCacheDir,
		disableCustomAssets = context.disableCustomAssets,
		assets = context.assets,
		onMove = onUserMove,
	})

	function app.newGame()
		searchToken = searchToken + 1
		botThinking = false
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog = {}, {}, {}
		lastTelemetry = { score = 0, depth = 0, nodes = 0 }
		syncBoard()
		notify("Started new game")
		if not twoPlayerMode and pos.side ~= humanSide then
			triggerBotMove()
		end
	end

	function app.undo()
		if botThinking then
			searchToken = searchToken + 1
			botThinking = false
		end
		local steps = (not twoPlayerMode and pos.side == humanSide and #historyMoves >= 2) and 2 or 1
		if #historyMoves == 0 then
			notify("Nothing to undo")
			return
		end
		for _ = 1, math.min(steps, #historyMoves) do
			local m = table.remove(historyMoves)
			local prev = table.remove(historyStates)
			table.remove(sanLog)
			Engine.unmake(pos, m, prev)
		end
		syncBoard()
		notify("Undid move")
	end

	function app.flipBoard()
		flipped = not flipped
		vault.setSetting("flipped", flipped)
		boardView.setFlipped(flipped)
		notify(flipped and "Board flipped (Black bottom)" or "Board flipped (White bottom)")
	end

	function app.setPreset(presetId)
		local p = Engine.preset(presetId)
		currentPreset = p.id
		vault.setSetting("preset", currentPreset)
		updateSidebar()
		notify("Difficulty: " .. p.label)
	end

	function app.setTheme(themeId)
		currentTheme = Mods.getTheme(themeId)
		vault.setSetting("theme", currentTheme.id)
		win.applyTheme(currentTheme)
		boardView.applyTheme(currentTheme)
		rightPane.BackgroundColor3 = Win.color3(currentTheme.panelBg)
		sideStroke.Color = Win.color3(currentTheme.border)
		statusTitle.TextColor3 = Win.color3(currentTheme.text)
		metaLabel.TextColor3 = Win.color3(currentTheme.mutedText)
		toastLabel.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		toastLabel.TextColor3 = Win.color3(currentTheme.accent)
		moveScroll.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		moveText.TextColor3 = Win.color3(currentTheme.text)
		for _, item in ipairs(actionButtons) do
			item.btn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
			item.btn.TextColor3 = Win.color3(currentTheme.text)
			item.stroke.Color = Win.color3(currentTheme.border)
		end
		if app.palette then app.palette.applyTheme(currentTheme) end
		notify("Theme: " .. currentTheme.name)
	end

	function app.setWeights(weightId)
		currentWeights = Mods.getWeights(weightId)
		vault.setSetting("weights", currentWeights.id)
		updateSidebar()
		notify("PST Profile: " .. (currentWeights.name or currentWeights.id))
	end

	function app.importFEN(fen)
		local parsed, ferr = Engine.fromFEN(fen)
		if not parsed then
			notify("Invalid FEN: " .. tostring(ferr))
			return false
		end
		searchToken = searchToken + 1
		botThinking = false
		pos = parsed
		startFEN = fen
		historyMoves, historyStates, sanLog = {}, {}, {}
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
		botThinking = false
		pos = parsed.startFEN and Engine.fromFEN(parsed.startFEN) or Engine.initialPosition()
		startFEN = parsed.startFEN
		historyMoves, historyStates, sanLog = {}, {}, {}
		for i = 1, #parsed.moves do
			local m = parsed.moves[i]
			sanLog[#sanLog + 1] = Engine.toSAN(pos, m)
			historyStates[#historyStates + 1] = Engine.applyMove(pos, m)
			historyMoves[#historyMoves + 1] = m
		end
		syncBoard()
		notify("Imported PGN (" .. tostring(#historyMoves) .. " plies)")
		return true
	end

	function app.unload()
		if not app.alive then return end
		app.alive = false
		searchToken = searchToken + 1
		botThinking = false
		pcall(vault.save)
		win.destroy()
		if type(context.onUnload) == "function" then
			pcall(context.onUnload)
		end
		if type(context.hooks) == "table" and type(context.hooks.onUnload) == "function" then
			pcall(context.hooks.onUnload)
		end
	end

	makeButton("New Game", app.newGame)
	makeButton("Undo", app.undo)
	makeButton("Flip Board", app.flipBoard)
	makeButton("Hint / AI Move", function()
		if botThinking then return end
		triggerBotMove(true)
	end)

	local function buildCommands()
		local cmds = {
			{ category = "Game", label = "New Game", keywords = "reset restart", run = app.newGame },
			{ category = "Game", label = "Flip Board", keywords = "rotate orientation", run = app.flipBoard },
			{ category = "Game", label = "Undo Last Move", keywords = "takeback", run = app.undo },
			{
				category = "Game",
				label = "Swap Player Side (White / Black)",
				keywords = "color play black white",
				run = function()
					humanSide = -humanSide
					flipped = (humanSide == Engine.BLACK)
					syncBoard()
					notify(humanSide == Engine.WHITE and "Playing as White" or "Playing as Black")
					if not twoPlayerMode and pos.side ~= humanSide then triggerBotMove() end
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
				category = "Vault",
				label = "Save Current Game to Vault",
				keywords = "persist save history",
				run = function()
					local _, res = Engine.gameStatus(pos)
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
				category = "Relay",
				label = twoPlayerMode and "Switch to Bot Mode" or "Switch to 2-Player Relay Mode",
				keywords = "multiplayer http network",
				run = function()
					twoPlayerMode = not twoPlayerMode
					syncBoard()
					notify(twoPlayerMode and "Mode: 2-Player HTTP Relay" or "Mode: Player vs Bot")
				end,
			},
			{
				category = "Relay",
				label = "Configure Relay Server URL...",
				keywords = "http url room",
				prompt = {
					title = "Enter HTTP Relay base URL",
					initial = relay.baseUrl,
					placeholder = "https://your-relay.example.com",
					submit = function(url)
						relay.configure({ baseUrl = url })
						notify(relay.enabled and ("Relay connected: " .. url) or "Relay URL saved (no HTTP transport)")
					end,
				},
			},
			{
				category = "Relay",
				label = "Poll Opponent Move from Relay",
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
			cmds[#cmds + 1] = {
				category = "AI ELO",
				label = "Difficulty: " .. preset.label,
				keywords = "elo bot ai depth " .. preset.id,
				run = function() app.setPreset(preset.id) end,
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

	syncBoard()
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
-- Interactive 8x8 Roblox chess board view rendering real piece PNG images
-- (via src/ui/assets.lua getcustomasset cache or theme rbxassetid:// overrides)
-- inside ImageLabel elements, with a clean styled circular badge fallback
-- ("K", "Q", "R", "B", "N", "P") for standard Studio LocalScripts.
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

	local squares = {}
	local selectedSq = nil
	local legalByFrom = {}
	local currentPos = nil
	local lastMove = nil
	local flipped = opts.flipped == true
	local interactive = true
	local humanSide = opts.humanSide or Engine.WHITE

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
			if selectedSq == s then
				bg = theme.selectSq
			end
			if inCheck and s == kingSq then
				bg = theme.checkSq
			end
			cell.btn.BackgroundColor3 = Win.color3(bg)

			local p = b[s]
			renderPiece(cell.piece, p, theme, assetLoader)

			local tm = targetMap[s]
			if tm then
				local isCapture = (p ~= 0) or (tm[1] and tm[1].flag == "e")
				cell.dot.Visible = not isCapture
				cell.ring.Visible = isCapture
				cell.dot.BackgroundColor3 = Win.color3(theme.legalDot)
				cell.ringStroke.Color = Win.color3(theme.captureRing)
			else
				cell.dot.Visible = false
				cell.ring.Visible = false
			end

			-- Coordinate labels on outer bottom rank / left file of current view.
			cell.rankLbl.Visible = (col == 0)
			cell.rankLbl.Text = tostring(r + 1)
			cell.rankLbl.TextColor3 = Win.color3(isLight and theme.darkSq or theme.lightSq)
			cell.fileLbl.Visible = (row == 7)
			cell.fileLbl.Text = FILES[f + 1]
			cell.fileLbl.TextColor3 = Win.color3(isLight and theme.darkSq or theme.lightSq)
		end
	end

	local function handleSquareClick(s)
		if not interactive or not currentPos or promoOverlay.Visible then return end
		if humanSide ~= 0 and currentPos.side ~= humanSide then return end

		if selectedSq ~= nil then
			local list = legalByFrom[selectedSq]
			if list then
				local matches = {}
				for i = 1, #list do
					if list[i].to == s then
						matches[#matches + 1] = list[i]
					end
				end
				if #matches == 1 then
					selectedSq = nil
					view.redraw()
					if onUserMove then onUserMove(matches[1]) end
					return
				elseif #matches > 1 then
					-- Promotion choice
					pendingPromos = matches
					refreshPromoPieces()
					promoOverlay.Visible = true
					return
				end
			end
		end

		local p = currentPos.board[s]
		if p ~= 0 and Engine.colorOf(p) == currentPos.side and legalByFrom[s] then
			selectedSq = (selectedSq == s) and nil or s
		else
			selectedSq = nil
		end
		view.redraw()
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

		squares[s] = {
			btn = btn,
			piece = pieceWidget,
			dot = dot,
			ring = ring,
			ringStroke = rs,
			rankLbl = rankLbl,
			fileLbl = fileLbl,
		}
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

	function view.setInteractive(flag, side)
		interactive = (flag == true)
		if side ~= nil then humanSide = side end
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
-- keyboard navigation, and inline text-prompt mode for FEN / PGN / Relay URLs.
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
	modal.Size = UDim2.new(0.76, 0, 0, 320)
	modal.Position = UDim2.new(0.12, 0, 0.14, 0)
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
	searchBox.PlaceholderText = "Find a command (ELO preset, Flip, Import FEN, Theme, Unload)..."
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
	hintLabel.Text = "Up/Down to navigate · Enter to run · Esc to close"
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

	local function clearRows()
		for i = 1, #rows do
			rows[i]:Destroy()
		end
		rows = {}
	end

	local function close()
		palette.isOpen = false
		promptHandler = nil
		backdrop.Visible = false
		searchBox.PlaceholderText = "Find a command (ELO preset, Flip, Import FEN, Theme, Unload)..."
		searchBox.Text = ""
	end

	local function executeCommand(cmd)
		if not cmd then return end
		if type(cmd.prompt) == "table" then
			-- Switch into inline text prompt mode for FEN/PGN/URL input.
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

	local function renderList()
		clearRows()
		if promptHandler then return end
		local q = searchBox.Text or ""
		local all = getCommands()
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
		for i = 1, math.min(24, #scored) do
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
		selectedIdx = 1
		backdrop.Visible = true
		searchBox.Text = ""
		hintLabel.Text = "Up/Down to navigate · Enter to run · Esc to close"
		renderList()
		pcall(function() searchBox:CaptureFocus() end)
	end

	function palette.toggle()
		if palette.isOpen then close() else palette.open() end
	end

	function palette.close()
		close()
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
				close()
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
		local pos = (type(fenOrPos) == "string") and assert(Engine.fromFEN(fenOrPos)) or (fenOrPos or Engine.initialPosition())
		return Engine.search(pos, opts)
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
