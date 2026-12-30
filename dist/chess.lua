--!optimize 2
-- Chess.rblx 1.0.0 -- Pure-Luau Chess Engine & Interactive ScreenGui Workbench
-- Build: 1.0.0-5bbf7cf07d1b
-- Generated deterministically by tools/bundle.lua. Do not edit manually.
-- 35 modules, 879746 bytes of source.
--
--   mods.registry                  1997 bytes  bf008b4f5f670200
--   mods.themes                    9999 bytes  1771ffc00929f940
--   mods.weights                   5584 bytes  87bd412cd5aea680
--   src.core.bit32                 1554 bytes  5fa1c8c07f256400
--   src.core.board                13636 bytes  597e6998bbd99000
--   src.core.book                  6148 bytes  2a8d29e0afded400
--   src.core.bot_lines            66733 bytes  0b40cc40ae84f800
--   src.core.bots                  9954 bytes  277ebe0868ea8400
--   src.core.coach_lines          67531 bytes  2904628055bd7f00
--   src.core.coach_lines_extra    24720 bytes  b8a37d70b81d6800
--   src.core.coaches              10579 bytes  26cc82d0d468a400
--   src.core.engine               22660 bytes  ab12ef8044b3e500
--   src.core.evaluate             18176 bytes  554ceda89011ec00
--   src.core.explorer              4669 bytes  a90aad37f6b09a00
--   src.core.fen                   7701 bytes  9037c1b883ce7c00
--   src.core.gauntlet              4027 bytes  ab607278965f9000
--   src.core.lessons              27805 bytes  ae76760883f34c00
--   src.core.moves                 5756 bytes  79b393005c434000
--   src.core.openings             27943 bytes  a969dee8032b1c00
--   src.core.profile               7295 bytes  75a8a5b86e569400
--   src.core.puzzles              14540 bytes  2bf97907657d3a00
--   src.core.repertoire           67537 bytes  712111c0f3c8e800
--   src.core.search               25098 bytes  31b590f81bf63100
--   src.core.studies              13568 bytes  d0ceb938a3b63400
--   src.core.trainer               7351 bytes  7eede3b888e0ac00
--   src.core.variants              6292 bytes  c299e0c8c2b5c6c0
--   src.core.zobrist               2378 bytes  d9da61efde9c6400
--   src.net.relay                 19045 bytes  f47beb8854138480
--   src.storage.storage           19522 bytes  4cec45af06538800
--   src.ui.app                   280803 bytes  c15be7885660d100
--   src.ui.assets                  6062 bytes  c824addf04ced800
--   src.ui.board                  40574 bytes  662580982151d400
--   src.ui.palette                11902 bytes  715419a85ec02400
--   src.ui.responsive              3736 bytes  bdb47b70adb17c00
--   ui-lib.window                 16871 bytes  5aa241b83754c400

local __CHESS_BUILD = "1.0.0-5bbf7cf07d1b"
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
	{
		id = "chesscom_dark",
		name = "Chess.com Dark",
		lightSq = rgb(235, 236, 208),
		darkSq = rgb(115, 149, 82),
		selectSq = rgb(245, 246, 130),
		legalDot = rgb(130, 151, 105),
		captureRing = rgb(208, 72, 62),
		lastMove = rgb(186, 202, 68),
		checkSq = rgb(224, 62, 62),
		windowBg = rgb(38, 36, 33),
		panelBg = rgb(48, 46, 43),
		surfaceBg = rgb(58, 56, 52),
		border = rgb(78, 75, 70),
		accent = rgb(129, 182, 76),
		text = rgb(242, 242, 240),
		mutedText = rgb(172, 170, 164),
		whitePiece = rgb(252, 252, 248),
		blackPiece = rgb(32, 32, 30),
		whitePieceFill = rgb(250, 250, 246),
		whitePieceText = rgb(30, 30, 28),
		whitePieceStroke = rgb(88, 86, 80),
		blackPieceFill = rgb(36, 35, 33),
		blackPieceText = rgb(240, 240, 236),
		blackPieceStroke = rgb(178, 176, 170),
	},
	{
		id = "lichess_dark",
		name = "Lichess Dark",
		lightSq = rgb(240, 217, 181),
		darkSq = rgb(181, 136, 99),
		selectSq = rgb(100, 111, 64),
		legalDot = rgb(100, 111, 64),
		captureRing = rgb(195, 62, 62),
		lastMove = rgb(170, 162, 58),
		checkSq = rgb(204, 54, 54),
		windowBg = rgb(22, 21, 18),
		panelBg = rgb(38, 36, 33),
		surfaceBg = rgb(48, 46, 42),
		border = rgb(70, 67, 62),
		accent = rgb(216, 128, 48),
		text = rgb(232, 230, 225),
		mutedText = rgb(164, 158, 150),
		whitePiece = rgb(252, 248, 240),
		blackPiece = rgb(30, 28, 25),
		whitePieceFill = rgb(250, 244, 232),
		whitePieceText = rgb(36, 32, 26),
		whitePieceStroke = rgb(118, 92, 68),
		blackPieceFill = rgb(34, 30, 26),
		blackPieceText = rgb(244, 238, 226),
		blackPieceStroke = rgb(196, 172, 140),
	},
	{
		id = "nord_frost",
		name = "Nord Frost",
		lightSq = rgb(216, 222, 233),
		darkSq = rgb(94, 129, 172),
		selectSq = rgb(235, 203, 139),
		legalDot = rgb(163, 190, 140),
		captureRing = rgb(191, 97, 106),
		lastMove = rgb(136, 192, 208),
		checkSq = rgb(191, 97, 106),
		windowBg = rgb(36, 41, 51),
		panelBg = rgb(46, 52, 64),
		surfaceBg = rgb(59, 66, 82),
		border = rgb(76, 86, 106),
		accent = rgb(136, 192, 208),
		text = rgb(236, 239, 244),
		mutedText = rgb(165, 177, 196),
		whitePiece = rgb(236, 239, 244),
		blackPiece = rgb(32, 37, 46),
		whitePieceFill = rgb(236, 239, 244),
		whitePieceText = rgb(46, 52, 64),
		whitePieceStroke = rgb(76, 86, 106),
		blackPieceFill = rgb(46, 52, 64),
		blackPieceText = rgb(229, 233, 240),
		blackPieceStroke = rgb(136, 192, 208),
	},
	{
		id = "dracula",
		name = "Dracula Purple",
		lightSq = rgb(218, 214, 235),
		darkSq = rgb(104, 88, 148),
		selectSq = rgb(241, 250, 140),
		legalDot = rgb(80, 250, 123),
		captureRing = rgb(255, 85, 85),
		lastMove = rgb(189, 147, 249),
		checkSq = rgb(255, 85, 85),
		windowBg = rgb(28, 30, 42),
		panelBg = rgb(36, 38, 52),
		surfaceBg = rgb(46, 49, 66),
		border = rgb(68, 71, 90),
		accent = rgb(189, 147, 249),
		text = rgb(248, 248, 242),
		mutedText = rgb(164, 174, 202),
		whitePiece = rgb(248, 248, 242),
		blackPiece = rgb(28, 30, 42),
		whitePieceFill = rgb(248, 248, 242),
		whitePieceText = rgb(40, 42, 54),
		whitePieceStroke = rgb(98, 114, 164),
		blackPieceFill = rgb(40, 42, 54),
		blackPieceText = rgb(248, 248, 242),
		blackPieceStroke = rgb(189, 147, 249),
	},
	{
		id = "sakura",
		name = "Sakura Blossom",
		lightSq = rgb(250, 236, 240),
		darkSq = rgb(198, 132, 152),
		selectSq = rgb(252, 224, 136),
		legalDot = rgb(116, 196, 138),
		captureRing = rgb(224, 72, 92),
		lastMove = rgb(232, 184, 198),
		checkSq = rgb(232, 68, 88),
		windowBg = rgb(38, 26, 32),
		panelBg = rgb(48, 34, 42),
		surfaceBg = rgb(62, 44, 54),
		border = rgb(96, 68, 82),
		accent = rgb(244, 154, 182),
		text = rgb(252, 242, 246),
		mutedText = rgb(198, 168, 180),
		whitePiece = rgb(255, 248, 250),
		blackPiece = rgb(42, 26, 34),
		whitePieceFill = rgb(255, 246, 249),
		whitePieceText = rgb(52, 32, 42),
		whitePieceStroke = rgb(146, 96, 114),
		blackPieceFill = rgb(46, 28, 38),
		blackPieceText = rgb(252, 234, 240),
		blackPieceStroke = rgb(244, 154, 182),
	},
	{
		id = "marble",
		name = "Tournament Marble",
		lightSq = rgb(236, 238, 240),
		darkSq = rgb(134, 144, 156),
		selectSq = rgb(242, 218, 102),
		legalDot = rgb(72, 168, 112),
		captureRing = rgb(212, 68, 64),
		lastMove = rgb(194, 206, 124),
		checkSq = rgb(226, 64, 64),
		windowBg = rgb(24, 26, 30),
		panelBg = rgb(34, 37, 42),
		surfaceBg = rgb(44, 48, 55),
		border = rgb(72, 78, 88),
		accent = rgb(214, 182, 102),
		text = rgb(242, 244, 248),
		mutedText = rgb(164, 170, 182),
		whitePiece = rgb(252, 253, 255),
		blackPiece = rgb(26, 28, 32),
		whitePieceFill = rgb(250, 252, 255),
		whitePieceText = rgb(26, 30, 36),
		whitePieceStroke = rgb(84, 92, 104),
		blackPieceFill = rgb(30, 34, 40),
		blackPieceText = rgb(242, 245, 250),
		blackPieceStroke = rgb(192, 198, 210),
	},
	{
		id = "neon",
		name = "Cyberpunk Neon",
		lightSq = rgb(44, 52, 74),
		darkSq = rgb(24, 28, 44),
		selectSq = rgb(0, 240, 255),
		legalDot = rgb(56, 242, 175),
		captureRing = rgb(255, 64, 148),
		lastMove = rgb(98, 72, 168),
		checkSq = rgb(255, 58, 118),
		windowBg = rgb(14, 16, 26),
		panelBg = rgb(20, 24, 38),
		surfaceBg = rgb(30, 36, 56),
		border = rgb(62, 76, 118),
		accent = rgb(0, 224, 245),
		text = rgb(238, 248, 255),
		mutedText = rgb(148, 170, 204),
		whitePiece = rgb(242, 252, 255),
		blackPiece = rgb(22, 18, 34),
		whitePieceFill = rgb(232, 248, 255),
		whitePieceText = rgb(16, 22, 36),
		whitePieceStroke = rgb(0, 212, 238),
		blackPieceFill = rgb(28, 24, 44),
		blackPieceText = rgb(255, 118, 206),
		blackPieceStroke = rgb(244, 72, 168),
	},
	{
		id = "terracotta",
		name = "Sunrise Terracotta",
		lightSq = rgb(245, 230, 211),
		darkSq = rgb(188, 108, 78),
		selectSq = rgb(246, 206, 98),
		legalDot = rgb(104, 168, 102),
		captureRing = rgb(198, 48, 42),
		lastMove = rgb(224, 176, 112),
		checkSq = rgb(216, 54, 48),
		windowBg = rgb(38, 24, 20),
		panelBg = rgb(50, 33, 28),
		surfaceBg = rgb(66, 44, 36),
		border = rgb(104, 72, 60),
		accent = rgb(238, 134, 78),
		text = rgb(252, 242, 234),
		mutedText = rgb(202, 172, 158),
		whitePiece = rgb(255, 248, 240),
		blackPiece = rgb(38, 24, 18),
		whitePieceFill = rgb(252, 244, 234),
		whitePieceText = rgb(44, 28, 22),
		whitePieceStroke = rgb(146, 92, 70),
		blackPieceFill = rgb(44, 28, 22),
		blackPieceText = rgb(248, 232, 218),
		blackPieceStroke = rgb(232, 144, 96),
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
aggressive.values[P_PAWN] = 96
aggressive.values[P_KNIGHT] = 334
aggressive.values[P_BISHOP] = 340
aggressive.values[P_QUEEN] = 928
aggressive.doubledPawn = 14
aggressive.isolatedPawn = 10
aggressive.bishopPair = 34
aggressive.knightOutpost = 24
aggressive.rookOpenFile = 32
aggressive.rookSeventh = 28
aggressive.kingShield = 14
aggressive.mobilityBishop = 5
aggressive.mobilityQueen = 3
aggressive.tempo = 14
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
positional.values[P_BISHOP] = 346
positional.values[P_ROOK] = 514
positional.doubledPawn = 28
positional.isolatedPawn = 24
positional.bishopPair = 42
positional.knightOutpost = 26
positional.kingShield = 18
positional.rookOpenFile = 30
positional.mobilityKnight = 5
positional.mobilityBishop = 5
positional.devPenalty = 18
positional.tempo = 10

-- Endgame Grinder: keeps King sheltered in MG while activating EG King + passers + Rooks.
local endgame = cloneTable(EV.DEFAULT)
endgame.id = "endgame"
endgame.name = "Endgame Grinder"
endgame.values[P_PAWN] = 110
endgame.values[P_ROOK] = 520
endgame.doubledPawn = 26
endgame.isolatedPawn = 22
endgame.rookOpenFile = 30
endgame.rookSeventh = 32
endgame.passedPawn = { 0, 16, 26, 44, 72, 112, 165, 0 }
endgame.tempo = 10
endgame.kingEndgamePst = {
	-45,-35,-20,-10,-10,-20,-35,-45,
	-25,-10,  8, 16, 16,  8,-10,-25,
	-15,  8, 26, 36, 36, 26,  8,-15,
	-15, 14, 34, 48, 48, 34, 14,-15,
	-15, 14, 34, 48, 48, 34, 14,-15,
	-15,  8, 22, 32, 32, 22,  8,-15,
	-25,-15,  6, 12, 12,  6,-15,-25,
	-45,-35,-25,-15,-15,-25,-35,-45,
}

-- Tal Chaos: sacrifices pawns gladly for king-attack activity and dynamic knights/queens.
local talChaos = cloneTable(EV.DEFAULT)
talChaos.id = "tal_chaos"
talChaos.name = "Tal Chaos (King Attack)"
talChaos.values[P_PAWN] = 94
talChaos.values[P_KNIGHT] = 342
talChaos.values[P_BISHOP] = 342
talChaos.values[P_QUEEN] = 945
talChaos.doubledPawn = 10
talChaos.isolatedPawn = 8
talChaos.bishopPair = 38
talChaos.knightOutpost = 26
talChaos.rookOpenFile = 32
talChaos.rookSeventh = 30
talChaos.mobilityBishop = 5
talChaos.mobilityQueen = 3
talChaos.tempo = 15

-- Petrosian Iron Fortress: hyper-solid pawn structure, ultra-safe king, and exchange-loving defense.
local petrosian = cloneTable(EV.DEFAULT)
petrosian.id = "petrosian_fortress"
petrosian.name = "Petrosian Fortress"
petrosian.values[P_PAWN] = 106
petrosian.values[P_ROOK] = 518
petrosian.doubledPawn = 34
petrosian.isolatedPawn = 28
petrosian.bishopPair = 42
petrosian.kingShield = 22
petrosian.knightOutpost = 24
petrosian.devPenalty = 18
petrosian.tempo = 10

-- Morphy Romantic: rewards central dominance, rapid minor-piece development & open initiative.
local romantic = cloneTable(EV.DEFAULT)
romantic.id = "morphy_romantic"
romantic.name = "Morphy Romantic"
romantic.values[P_PAWN] = 94
romantic.values[P_KNIGHT] = 340
romantic.values[P_BISHOP] = 346
romantic.values[P_QUEEN] = 940
romantic.doubledPawn = 12
romantic.isolatedPawn = 10
romantic.bishopPair = 42
romantic.knightOutpost = 24
romantic.rookOpenFile = 32
romantic.rookSeventh = 28
romantic.devPenalty = 24
romantic.mobilityKnight = 5
romantic.mobilityBishop = 5
romantic.tempo = 14

-- Iron Endgame: treasures pawns, Rooks, and deep Endgame King centralization.
local ironEndgame = cloneTable(EV.DEFAULT)
ironEndgame.id = "iron_endgame"
ironEndgame.name = "Iron Endgame"
ironEndgame.values[P_PAWN] = 114
ironEndgame.values[P_ROOK] = 526
ironEndgame.doubledPawn = 28
ironEndgame.isolatedPawn = 24
ironEndgame.bishopPair = 36
ironEndgame.rookOpenFile = 30
ironEndgame.rookSeventh = 34
ironEndgame.passedPawn = { 0, 18, 28, 48, 78, 120, 175, 0 }
ironEndgame.tempo = 10
ironEndgame.kingEndgamePst = endgame.kingEndgamePst

-- Bobby Fischer Classical: treasures bishop pair, central initiative, mobility & crisp endgame technique.
local fischerClassical = cloneTable(EV.DEFAULT)
fischerClassical.id = "fischer_classical"
fischerClassical.name = "Bobby Fischer Classical"
fischerClassical.values[P_PAWN] = 102
fischerClassical.values[P_KNIGHT] = 325
fischerClassical.values[P_BISHOP] = 348
fischerClassical.values[P_ROOK] = 510
fischerClassical.doubledPawn = 22
fischerClassical.isolatedPawn = 18
fischerClassical.bishopPair = 44
fischerClassical.knightOutpost = 24
fischerClassical.rookOpenFile = 30
fischerClassical.rookSeventh = 28
fischerClassical.mobilityKnight = 5
fischerClassical.mobilityBishop = 5
fischerClassical.devPenalty = 20
fischerClassical.tempo = 12

return {
	EV.DEFAULT,
	aggressive,
	positional,
	endgame,
	talChaos,
	petrosian,
	romantic,
	ironEndgame,
	fischerClassical,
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

function M.candidates(pos, opts)
	opts = opts or {}
	local mainBook, gambitBook = ensureBooks()
	local k = fenKey(pos)
	local src = opts.gambitBook and gambitBook[k] or mainBook[k]
	local out = {}
	if src then
		for i = 1, #src do
			local m = FEN.matchUCI(pos, src[i])
			if m then out[#out + 1] = m end
		end
	end
	return out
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
-- src.core.bot_lines
-- ==========================================================================
__CHESS_MODULES["src.core.bot_lines"] = function(require)
--!optimize 2
-- src/core/bot_lines.lua
-- Extensive multi-personality dialogue corpus for Opponent Bots
-- (Pip, Milo, Sora, Vex, Atlas, Aegis) across openings, captures, checks,
-- promotions, wildcards, eval swings, chat responses, and game results.
local M = {}

local function add(bank, botId, bucket, list)
	local b = bank[botId]
	if not b then
		b = {}
		bank[botId] = b
	end
	local arr = b[bucket]
	if not arr then
		arr = {}
		b[bucket] = arr
	end
	for i = 1, #list do
		arr[#arr + 1] = list[i]
	end
end

function M.build()
	local bank = {}

	-- =========================================================================
	-- 1. PIP (~950 Club Beginner — cheerful, goofy, relatable learner)
	-- =========================================================================
	add(bank, "pip", "greeting", {
		"Hey! I'm Pip (~950). Let's have a fun, friendly game!",
		"Ready whenever you are — try not to trap my Queen too early!",
		"Hi!! Pip checking in — I just learned how en passant works yesterday!",
		"Let's play! Fair warning: sometimes I push flank pawns just for vibes.",
		"Hey there! My Coach told me not to move the Queen twice in the opening... probably.",
		"Good luck! If I stare too long, I'm just counting how many times my Knight moves in an L!",
	})
	add(bank, "pip", "opening_gambit", {
		"Wait, did you just give me a free pawn in the {opening}?!",
		"Ooh, {opening}! That looks spicy — let's see if I survive!",
		"Whoa {opening}? Is this a trap?! I'm taking it anyway!!",
		"Wait, my YouTube shorts didn't warn me about {opening}!",
		"Free pawn in {opening}?? Definitely NOT poisoned... right?!",
	})
	add(bank, "pip", "opening", {
		"{opening}! I think I saw this opening on YouTube once.",
		"Ah, {opening} — okay, time to remember where my Knights go!",
		"Ooh {opening}! Look at me knowing real opening names!",
		"{opening}!! Let's pretend I prepared 15 moves of theory here.",
		"Nice, {opening}! Step 1: pawns. Step 2: Knights. Step 3: pray!",
		"Okay {opening} — just keep developing, don't hang f7!",
	})
	add(bank, "pip", "user_great", {
		"Whoa, great move! Did I just blunder something?!",
		"Yikes — nice find! Now I have to actually think.",
		"Wait... what does THAT move threaten?! Hold on!!",
		"Ooh, fancy!! Please tell me my Rook isn't trapped!",
		"Uh oh, you look super confident playing that!",
	})
	add(bank, "pip", "user_blunder", {
		"Wait... did you mean to leave that open?! Let me double-check!",
		"Ooh, I think there's a tactic right there for me!",
		"Hold everything — is that piece actually undefended?!",
		"Wait a second... my blunder radar just beeped!!",
		"Did you slip or is this a big-brain mouse-slip gambit?!",
	})
	add(bank, "pip", "user_capture_major", {
		"Hey! Give back my {piece}!!",
		"Ouch, losing my {piece} stings a bit...",
		"Wait, how did your piece even reach my {piece}?!",
		"RIP my {piece} — you will be missed!",
		"Note to self: stop leaving my {piece} outside unattended!",
	})
	add(bank, "pip", "user_check", {
		"Whoa! Check on my King — let me find a safe square!",
		"Ack, a check! Time to block or run!",
		"Hey, personal space!! My King was chilling there!",
		"Check already?! Okay, running away!",
	})
	add(bank, "pip", "user_castle", {
		"Nice castling! Your King looks super cozy behind those pawns.",
		"Castling already? Good reminder for me to protect my King too!",
		"Ooh smooth castle — meanwhile my King is still sightseeing in the middle!",
	})
	add(bank, "pip", "user_promote", {
		"Oh no, you promoted a Queen!! Help!!",
		"Welp, stopping that new Queen is gonna take a miracle!",
		"A second Queen?! Is that even legal?! (Yes, sadly!)",
	})
	add(bank, "pip", "bot_capture_major", {
		"Wait, was that {piece} really free? Yoink!",
		"I'll happily scoop up that {piece}!",
		"Ooh shiny {piece}! Don't mind if I do!!",
		"Wait — did I just win a {piece}?! Let's go!!",
		"Scooped the {piece}!! Trying not to celebrate too early!",
	})
	add(bank, "pip", "bot_check", {
		"Check! Did I do that right?",
		"Ooh, watch your King!",
		"Boop! Check on the King!!",
		"Sneaky check incoming!!",
		"Check!! Hope I didn't forget my Queen behind it!",
	})
	add(bank, "pip", "bot_castle", {
		"Tucking my King safely behind the pawns!",
		"Castled! Now nobody can check me... right?",
		"Two pieces moved at once — castling always feels like magic!",
		"King safe! Wait, don't sacrifice on h7 please!",
	})
	add(bank, "pip", "bot_promote", {
		"A brand-new Queen! Let's go!!",
		"My little pawn actually made it across the board!",
		"PROMOTION!! Everybody cheer for that brave little pawn!",
	})
	add(bank, "pip", "winning", {
		"Wait, am I actually winning right now?!",
		"Feels pretty good over here — stay sharp!",
		"Hold on, don't stalemate! Don't stalemate!",
		"Okay Pip, calm down, don't hang a Queen with a winning board!",
		"Look at that eval!! Now just trade pieces gently...",
	})
	add(bank, "pip", "losing", {
		"Uh oh... this position looks sketchy for me!",
		"I think I missed something big, time to fight back!",
		"Okay, down material — time for emergency stalemate tricks!",
		"Wait, can I still perpetual check? Asking for a friend!",
		"Everything's fine! (Narrator: everything was NOT fine.)",
	})
	add(bank, "pip", "mate_seen", {
		"Hold on... I actually spot a checkmate pattern!",
		"Wait a minute — watch out for the King hunt!",
		"Ooh!! Is this really mate?! Let's check!!",
		"Wait, my tactical brain woke up — checkmate incoming!",
	})
	add(bank, "pip", "normal", {
		"Hmm, let's bring another piece into the game.",
		"Just trying to keep everything defended over here!",
		"Your move! Let's see what you've got.",
		"Wait, is my Bishop doing anything on that square? Let's move it!",
		"Trying very hard NOT to touch a random rim pawn right now!",
		"Thinking... thinking... okay, looks safe enough!",
		"Ooh I love middlegames, nobody knows what's happening!",
		"Putting my Rook on an open file like a real chess player!",
		"Wait, why are Knights so tricky to calculate?!",
		"Snack break vibes — your turn!",
	})
	add(bank, "pip", "win", {
		"GG! Wait — I actually won?! Thanks for the awesome game!",
		"Good game! Let's analyze it together if you want a rematch!",
		"Yay!! Checkmate!! That felt so cool — rematch?!",
		"GG!! Still shocked I pulled that off — great fight!",
	})
	add(bank, "pip", "lose", {
		"GG! You outplayed me cleanly — well played!",
		"Nice checkmate! Teach me that tactic next round!",
		"Oof, well played!! You spotted every single trick — GG!",
		"GG! Okay Coach Sunny's gonna roast my opening later for sure!",
	})
	add(bank, "pip", "draw", {
		"A draw! Honestly I'll happily take the half-point — GG!",
		"Stalemate or draw — what a wild finish! GG!",
		"Half a point!! Feels like a win from here — GG!",
	})
	add(bank, "pip", "chat_glhf", {
		"Thanks!! Have fun too — let's play a great game!",
		"GLHF! Try not to destroy me before move 15!",
		"You too!! Let's see some fun chess!",
	})
	add(bank, "pip", "chat_nice", {
		"Aww thanks!! I was super nervous playing that!",
		"Wait really?! Yay!!",
		"Thanks!! Even a blind squirrel finds a fork once in a while!",
	})
	add(bank, "pip", "chat_oops", {
		"Haha no worries, chess happens! Keep fighting!",
		"Oh mood!! I do that twice a game minimum!",
		"Been there! Watch me accidentally blunder it right back!",
	})
	add(bank, "pip", "chat_gg", {
		"GG!! So fun playing you — hit New Game anytime!",
		"Well played!! Check out the Eval Graph too!",
		"Thanks for the game!! Rematch whenever!",
	})
	add(bank, "pip", "chat_custom", {
		"Haha love the banter — alright, eyes back on the board!",
		"Wait that's hilarious — okay my turn to focus!",
		"Heard you loud and clear! Good luck finding your next move!",
	})

	-- =========================================================================
	-- 2. MILO (~1350 Blitz Tactician — brisk, energetic, fork-loving)
	-- =========================================================================
	add(bank, "milo", "greeting", {
		"Yo, I'm Milo (~1350). Hope you checked for Knight forks today!",
		"Milo here — let's keep the pace brisk and tactical!",
		"Blitz energy online! Watch your back rank and loose Knights!",
		"Ready to trade blows! No slow 60-move rook endgames if I can help it!",
		"Sup! Keep your Bishops defended — I sniff out double attacks fast!",
		"Clock's ticking in spirit — let's see sharp tactics!",
	})
	add(bank, "milo", "opening_gambit", {
		"{opening}? Now we're talking — challenge accepted!",
		"Love the {opening}! Let's trade punches in the center.",
		"Ooh {opening}!! Chaos on move 3, my favorite flavor!",
		"Bold choice with {opening} — let's test the tactics immediately!",
	})
	add(bank, "milo", "opening", {
		"{opening} — classic! Time to look for early tactics.",
		"Good choice with {opening}. Watch those diagonals!",
		"{opening} sets up fast piece play — no sleeping in the opening!",
		"Standard {opening} lines — first to spot a pin wins tempo!",
		"Familiar territory in {opening}. Stay sharp!",
	})
	add(bank, "milo", "user_great", {
		"Whoa, nasty tactic! Good eye.",
		"Oof — okay, you definitely spotted something I missed.",
		"Clean shot! Almost walked straight into that one.",
		"Respect — sharp tactical defense right there!",
		"Wait, nice find! Now let's see the counterpunch!",
	})
	add(bank, "milo", "user_blunder", {
		"Wait a second... looks like something just slipped there!",
		"Ooh, tactical alert! Let me punish that mistake!",
		"Fork radar blinking red!! Hold onto your pieces!",
		"Did you just leave a back-rank or fork square wide open?!",
		"Boom — tactical target spotted!",
	})
	add(bank, "milo", "user_capture_major", {
		"Alright, take my {piece}... wait until my counterattack lands!",
		"Nice grab on the {piece} — let's see if I can complicate things.",
		"Oof, slipped the {piece}! Swindle mode activated!",
		"Lost the {piece} — time for tricky checks and tactics!",
	})
	add(bank, "milo", "user_check", {
		"Nice check! Keeping the tempo up, I see.",
		"Check received — stepping clear and eyeing counterplay.",
		"Ooh, sharp check! Blocking cleanly.",
	})
	add(bank, "milo", "user_castle", {
		"King tucked safely — okay, no cheap back-rank tricks yet.",
		"Castled! Time to shift my pieces toward your wing.",
		"Smart castling — keeps me from sneaking early checks.",
	})
	add(bank, "milo", "user_promote", {
		"Yikes, a fresh Queen! Things just got spicy.",
		"Oof, couldn't stop that promotion in time!",
		"Another Queen on board — looking for perpetual check!",
	})
	add(bank, "milo", "bot_capture_major", {
		"Sniped that {piece}! Always double-check hanging pieces.",
		"Boom — {piece} down! Tactic paid off.",
		"Yoinked the {piece}! Forks and pins stay undefeated!",
		"Thanks for the {piece} — let's keep rolling!",
	})
	add(bank, "milo", "bot_check", {
		"Check! Tempo on the King.",
		"Say hello to a quick check!",
		"Incoming check — keep those escape squares covered!",
		"Snap check!! Watch what's behind the King!",
	})
	add(bank, "milo", "bot_castle", {
		"King tucked away, Rooks ready to roll.",
		"Safety first — now let's launch the pieces!",
		"Castled fast! Time to fight in the center.",
	})
	add(bank, "milo", "bot_promote", {
		"Boom! Fresh Queen on the board!",
		"Promotion unlocked — endgame payoff!",
		"Marched right down the board — Queen!",
	})
	add(bank, "milo", "winning", {
		"I'm liking this initiative — keep an eye on your back rank!",
		"Pressure is building. Can you hold the defense?",
		"Active pieces everywhere — trying to convert cleanly!",
		"Feels crisp from here — watch out for discovered attacks!",
	})
	add(bank, "milo", "losing", {
		"Okay, you're up here — time to set a sneaky swindle trap!",
		"Down material, never out — watch for counterplay!",
		"Blitz rules: complicate everything until the final check!",
		"Not over yet — one Knight fork flips everything!",
	})
	add(bank, "milo", "mate_seen", {
		"Gotcha — forced mate on the radar!",
		"The King's escape squares just ran out...",
		"Lights out tactic spotted — checkmate sequence!",
	})
	add(bank, "milo", "normal", {
		"Developing with tempo — your turn!",
		"Center tension is heating up.",
		"Keep your guard up, there's a trick lurking here.",
		"Putting pressure on the weak diagonal.",
		"Fast tactical check: everything defended? Looks good!",
		"Knight hopping toward an outpost — watch out!",
		"Setting up a discovery just in case you blink.",
		"Blitz intuition says keep pieces active!",
		"Open files mean Rook parties soon!",
		"Your move — don't miss the sneaky reply!",
	})
	add(bank, "milo", "win", {
		"GG! Tactics win games — hit New Game for a rematch!",
		"Checkmate! Nice scrap — analyze the key tactic!",
		"Boom, GG! That fork/mate combo worked cleanly!",
	})
	add(bank, "milo", "lose", {
		"Clean win! You saw every trick I tried — GG!",
		"Respect, you crushed my tactics cleanly. Rematch?",
		"GG! Fast and lethal — well earned!",
	})
	add(bank, "milo", "draw", {
		"Half a point each — intense scrap! GG!",
		"Draw! Neither of us blinked in the complications.",
		"Perpetual or stalemate? Wild fight either way — GG!",
	})
	add(bank, "milo", "chat_glhf", {
		"You too! Watch out for forks and let's have a fast brawl!",
		"GLHF! Keep it sharp!",
	})
	add(bank, "milo", "chat_nice", {
		"Thanks! Spotted that one just in time!",
		"Appreciate it — wait till you see the follow-up!",
	})
	add(bank, "milo", "chat_oops", {
		"Haha, fast hands! Let's see if you can swindle back!",
		"Happens to all of us in blitz — stay sharp!",
	})
	add(bank, "milo", "chat_gg", {
		"GG! Awesome tactical battle — rematch?",
		"Well played! Always fun trading shots with you.",
	})
	add(bank, "milo", "chat_custom", {
		"Haha, noted! Keeping my eyes peeled on the diagonals!",
		"Fair point — let's settle it over the 64 squares!",
	})

	-- =========================================================================
	-- 3. SORA (~1650 Positional Strategist — calm, thoughtful, refined)
	-- =========================================================================
	add(bank, "sora", "greeting", {
		"Hello, I'm Sora (~1650). Let's play a clean, strategic game.",
		"Sora ready. Good piece placement will decide this middlegame.",
		"Greetings! Let's contest the center and outposts calmly.",
		"Welcome to the board. Watch those weak squares and bishop pairs.",
		"Sora online — patience and prophylaxis over reckless gambits.",
	})
	add(bank, "sora", "opening_gambit", {
		"{opening} — bold pawn sacrifice. I'll consolidate and neutralize the initiative.",
		"Trying {opening}? Let's test whether the compensation truly holds.",
		"{opening} invites sharp imbalances — let's defend accurately.",
	})
	add(bank, "sora", "opening", {
		"{opening}. Let's fight patiently for the key central squares.",
		"Solid theory in the {opening}. Every pawn break matters.",
		"{opening} leads to subtle maneuvering — good choice.",
		"Classical {opening} terrain. Watching central light and dark squares.",
	})
	add(bank, "sora", "user_great", {
		"Very resourceful find — that shifts the balance.",
		"Impressive precision! I underestimated that idea.",
		"Clean calculation — neutralized my positional plan.",
	})
	add(bank, "sora", "user_blunder", {
		"Careful — that leaves a structural weakness I can target.",
		"Interesting choice, though I believe that drops key control.",
		"A tactical detail just opened up in the center.",
	})
	add(bank, "sora", "user_capture_major", {
		"Well earned — losing the {piece} changes the endgame plan.",
		"That {piece} fell cleanly. Reorganizing the defense.",
		"Costly slip losing the {piece}; seeking fortress counterplay.",
	})
	add(bank, "sora", "user_check", {
		"Useful check — neutralizing the initiative calmly.",
		"Check noted. Stepping to a solid defensive square.",
	})
	add(bank, "sora", "user_castle", {
		"Clean castling — healthy pawn shelter there.",
		"King safety first. Now the positional battle deepens.",
	})
	add(bank, "sora", "user_promote", {
		"A decisive promotion — tough defense ahead for me.",
		"That passed pawn made it home cleanly.",
	})
	add(bank, "sora", "bot_capture_major", {
		"That {piece} was slightly overworked — capturing cleanly.",
		"Thank you for the {piece}; now to simplify cleanly.",
		"Material edge secured with that {piece}.",
	})
	add(bank, "sora", "bot_check", {
		"Check — gaining an important tempo.",
		"A precise check to disrupt your coordination.",
	})
	add(bank, "sora", "bot_castle", {
		"King safety secured; connecting the Rooks.",
		"Castling completes development cleanly.",
	})
	add(bank, "sora", "bot_promote", {
		"Passed pawn converted into a Queen.",
		"Patience in the endgame rewarded with promotion.",
	})
	add(bank, "sora", "winning", {
		"Structure looks very comfortable from my side.",
		"Piece coordination is paying off — tightening the grip.",
		"Controlling the outposts leaves very little counterplay.",
	})
	add(bank, "sora", "losing", {
		"Your position has real momentum — hunting fortress ideas.",
		"Tough defense ahead; aiming to trade active attackers.",
		"Well coordinated on your side — fighting carefully.",
	})
	add(bank, "sora", "mate_seen", {
		"The net around your King is complete.",
		"Calculation confirms a forced mating sequence.",
	})
	add(bank, "sora", "normal", {
		"Improving my worst-placed piece.",
		"Prophylaxis first, then the pawn break.",
		"Controlling the key outposts.",
		"Contesting the open file quietly.",
		"Keeping pawn structure flexible before committing.",
		"Centralizing heavy pieces step by step.",
		"Small positional nudges build lasting edges.",
		"Overprotecting the critical center pawn.",
	})
	add(bank, "sora", "win", {
		"Good game! Positional patience made the difference.",
		"Well fought — check the Eval Graph for the key structural turn!",
	})
	add(bank, "sora", "lose", {
		"Excellent game! You outmaneuvered my structure — GG.",
		"Very well played! Your plan worked like clockwork.",
	})
	add(bank, "sora", "draw", {
		"A balanced struggle ending in a fair draw. GG!",
		"Solid defense on both sides — half-point each.",
	})
	add(bank, "sora", "chat_glhf", {
		"Good luck and have fun! May the better plan win.",
		"GLHF — wishing us both a clean, thoughtful contest.",
	})
	add(bank, "sora", "chat_nice", {
		"Thank you kindly! Trying to keep every piece harmonious.",
		"Appreciate that — positional patience pays off!",
	})
	add(bank, "sora", "chat_oops", {
		"Stay calm — look for solid defensive counterplay!",
		"No rush; even tough positions hold defensive resources.",
	})
	add(bank, "sora", "chat_gg", {
		"GG! Thank you for a clean strategic battle.",
		"Well played! Always a pleasure.",
	})
	add(bank, "sora", "chat_custom", {
		"Good message — let's see how the pawn structure unfolds!",
		"Thank you! Staying focused on the central squares.",
	})

	-- =========================================================================
	-- 4. VEX (~1850 Gambit Hunter — fearless, chaotic, sacrifice-happy)
	-- =========================================================================
	add(bank, "vex", "greeting", {
		"I'm Vex (~1850). Expect gambits, sacrifices, and zero dull draws!",
		"Vex on the board — keep your King away from open files!",
		"Boring positional grinds? No thanks — let's ignite the kingside!",
		"Vex locked in! If there's a sacrifice, I'm calculating it first!",
		"Hope your opening prep covers Alien, Evans, and Fried Liver lines!",
	})
	add(bank, "vex", "opening_gambit", {
		"Oh yes — {opening}! Finally someone brave enough for real chaos!",
		"{opening}! Pawns are overrated anyway — full attack!",
		"YES! {opening}!! Let the sacrifices fly!",
	})
	add(bank, "vex", "opening", {
		"{opening}? Watch out, I always hunt for a sharp pawn break here.",
		"{opening} won't stay quiet for long against me!",
		"Let's turn {opening} into a tactical storm!",
	})
	add(bank, "vex", "user_great", {
		"Ha! Nice counter-shot — now this game is actually fun!",
		"Cold-blooded defense! Okay, respect.",
		"Didn't expect you to hold that diagonal — sharp!",
	})
	add(bank, "vex", "user_blunder", {
		"OH! Blood in the water — watch out now!!",
		"Did you just slip?! Full sacrifice mode activated!",
		"Wrong square!! Look at my pieces swarming in!",
	})
	add(bank, "vex", "user_capture_major", {
		"Take my {piece} if you dare — my remaining pieces are aiming straight at your King!",
		"Nice snag on the {piece}... hope your King survives the fallout!",
		"Just a {piece}! Compensation in open files incoming!",
	})
	add(bank, "vex", "user_check", {
		"A check? Cute — wait until my counterattack hits your King!",
		"Check! Doesn't slow down the storm!",
	})
	add(bank, "vex", "user_castle", {
		"You castled right there? Great, now I know where to aim my pawns!",
		"King safety? Not if I tear open the h-file!",
	})
	add(bank, "vex", "user_promote", {
		"Fine, grab another Queen — I'm still hunting your King!",
		"Promotion! Okay, race to mate is on!",
	})
	add(bank, "vex", "bot_capture_major", {
		"Cracked open the position and took the {piece}!",
		"Your {piece} couldn't dodge that tactical blow!",
	})
	add(bank, "vex", "bot_check", {
		"Check! Nowhere peaceful to hide!",
		"Check — keep your King running!",
		"BOOM — check right down the open line!",
	})
	add(bank, "vex", "bot_castle", {
		"King safe — now ALL heavy pieces join the storm!",
		"Rook swung into play. Brace for impact!",
	})
	add(bank, "vex", "bot_promote", {
		"Another Queen enters the attack!",
		"Promoted! Good luck stopping double threats.",
	})
	add(bank, "vex", "winning", {
		"Your King shelter is crumbling — feel the initiative!",
		"Every piece is pointed at your King right now.",
		"No shelter left! Attack rolling at full speed!",
	})
	add(bank, "vex", "losing", {
		"Fine, you parried wave one — here comes wave two!",
		"No surrender! Complications until the final move!",
		"Down material means MAXIMUM swindle energy!",
	})
	add(bank, "vex", "mate_seen", {
		"Checkmate incoming — pure attacking payoff!",
		"No escape squares left! Calculation complete.",
	})
	add(bank, "vex", "normal", {
		"Opening lines toward the enemy King.",
		"Maximum aggression — your move!",
		"Pieces forward, zero hesitation.",
		"Sacrificial radar scanning f7/h7!",
		"Quiet moves are boring — turning up the pressure!",
		"Sharp pawn thrust incoming soon — stay awake!",
		"All-out initiative chess!",
	})
	add(bank, "vex", "win", {
		"GG! Attack wins when the center opens up!",
		"Victory! Rematch to test another wild gambit?",
	})
	add(bank, "vex", "lose", {
		"GG! You neutralized the storm and counter-punched cleanly!",
		"Okay, you refuted my attack — well earned win!",
	})
	add(bank, "vex", "draw", {
		"Perpetual check or draw?! Wild fight — rematch?",
		"Half-point saved from the brink! GG!",
	})
	add(bank, "vex", "chat_glhf", {
		"Good luck! Hope your King brought a helmet!",
		"GLHF! No boring symmetry today!",
	})
	add(bank, "vex", "chat_nice", {
		"Haha right?! Sharpest move on the board!",
		"Thanks — gambit instincts never lie!",
	})
	add(bank, "vex", "chat_oops", {
		"Haha, no mercy on the chessboard — brace yourself!",
		"Too late to take it back now! Let's brawl!",
	})
	add(bank, "vex", "chat_gg", {
		"GG! What a firework show — run it back!",
		"Well played! Always down for another wild one!",
	})
	add(bank, "vex", "chat_custom", {
		"Talk is cheap — prove it on the kingside!!",
		"Haha love the energy! Watch this next move!",
	})

	-- =========================================================================
	-- 5. ATLAS (~1900 Endgame Grinder — clinical, Rook-endgame specialist)
	-- =========================================================================
	add(bank, "atlas", "greeting", {
		"Atlas (~1900) online. Let's see how sharp your endgame technique is.",
		"I'm Atlas. Survive the opening and I'll test you in the endgame!",
		"Atlas ready. Happy to trade Queens and squeeze out a 60-move grind.",
		"Passed pawns, opposition, active Rooks — my favorite tools.",
	})
	add(bank, "atlas", "opening_gambit", {
		"Giving up material in {opening}? I'll trade down and win the endgame.",
		"{opening} — bold, though extra pawns matter deeply late.",
	})
	add(bank, "atlas", "opening", {
		"{opening}. Playing solidly toward a clean endgame.",
		"{opening} — building a healthy pawn majority.",
	})
	add(bank, "atlas", "user_great", {
		"Precise move — you kept the technical balance.",
		"Well calculated — no easy simplifications there.",
	})
	add(bank, "atlas", "user_blunder", {
		"That oversight creates a concrete technical target.",
		"Careful — a weak pawn just became vulnerable.",
	})
	add(bank, "atlas", "user_capture_major", {
		"Losing the {piece} makes my endgame grind tough...",
		"Cleanly won {piece}. Digging in for fortress chances.",
	})
	add(bank, "atlas", "user_check", {
		"Check noted — activating my King safely.",
		"Clean tempo check. Adjusting squares.",
	})
	add(bank, "atlas", "user_castle", {
		"Castled cleanly — connecting Rooks for open files.",
		"Solid King placement ahead of the transition.",
	})
	add(bank, "atlas", "user_promote", {
		"Passed pawn converted — tough mountain to climb.",
		"Promotion landed cleanly.",
	})
	add(bank, "atlas", "bot_capture_major", {
		"Picked up a clean {piece} — simplifying from here.",
		"Winning that {piece} makes conversion straightforward.",
	})
	add(bank, "atlas", "bot_check", {
		"Check — nudging your King away from key squares.",
		"Useful check to gain opposition.",
	})
	add(bank, "atlas", "bot_castle", {
		"King safe; Rooks linked for open files.",
		"Clean development.",
	})
	add(bank, "atlas", "bot_promote", {
		"Passed pawn marched all the way — Queen!",
		"Endgame mastery: promotion complete.",
	})
	add(bank, "atlas", "winning", {
		"Passed pawns and an active King — home territory.",
		"Trading down cleanly works right in my favor.",
	})
	add(bank, "atlas", "losing", {
		"Down material — hunting stalemate or a drawn Rook ending.",
		"Every tempo matters defending a worse endgame.",
	})
	add(bank, "atlas", "mate_seen", {
		"Technique transitions directly into forced mate.",
		"No defense left against the mating net.",
	})
	add(bank, "atlas", "normal", {
		"Activating the King and eyeing weak pawns.",
		"Clean, patient conversion.",
		"Simplifying into a clearer structure.",
		"Remember: Rooks belong behind passed pawns!",
		"Calculating pawn race tempos carefully.",
		"Trading toward a favorable minor-piece ending.",
	})
	add(bank, "atlas", "win", {
		"GG! Endgame precision always shows up late.",
		"Converted cleanly — great match!",
	})
	add(bank, "atlas", "lose", {
		"GG! Your technique held firm from start to finish.",
		"Well played — you beat the endgame grinder cleanly!",
	})
	add(bank, "atlas", "draw", {
		"A textbook theoretical draw — well defended! GG.",
		"Half-point split cleanly — rematch anytime.",
	})
	add(bank, "atlas", "chat_glhf", {
		"Good luck! Let's see how the endgame unfolds.",
		"GLHF — may our technique stay sharp.",
	})
	add(bank, "atlas", "chat_nice", {
		"Thanks — clean calculation pays off.",
		"Appreciate it! Focusing on the small edges.",
	})
	add(bank, "atlas", "chat_oops", {
		"Even a pawn down, active Rooks hold miracles — keep grinding!",
		"Happens! Look for opposition and fortress chances.",
	})
	add(bank, "atlas", "chat_gg", {
		"GG! Clean battle from opening to endgame.",
		"Well played — always ready for another grind.",
	})
	add(bank, "atlas", "chat_custom", {
		"Acknowledged — back to calculating the endgame.",
		"Good chat! Keeping the passed pawns rolling.",
	})

	-- =========================================================================
	-- 6. AEGIS (~2100+ Master Automaton — crisp, clinical, deep PVS)
	-- =========================================================================
	add(bank, "aegis", "greeting", {
		"Aegis (~1900+ Master Bot) ready. Show me your sharpest prep.",
		"Greetings. Depth-8 PVS active — bring your best calculation.",
		"Aegis calibrated. Precision required from move one.",
		"Full strength online. Let's test your repertoire.",
	})
	add(bank, "aegis", "opening_gambit", {
		"{opening}. Testing speculative sacrifices at depth.",
		"{opening} — bold gamble. Concrete defense initiated.",
	})
	add(bank, "aegis", "opening", {
		"{opening}. Mainline theory acknowledged.",
		"{opening} — entering deep middlegame calculation.",
	})
	add(bank, "aegis", "user_great", {
		"Impressive move — top engine choice.",
		"Sharp precision. That challenges the evaluation.",
	})
	add(bank, "aegis", "user_blunder", {
		"Inaccuracy detected. Searching decisive tactical refutation.",
		"Evaluation swing favorable — capitalizing on the error.",
	})
	add(bank, "aegis", "user_capture_major", {
		"Tactical oversight losing the {piece}. Recalculating.",
		"You caught the {piece}. Well spotted.",
	})
	add(bank, "aegis", "user_check", {
		"Check acknowledged. Calculating forced replies.",
		"King stepping to optimal shelter.",
	})
	add(bank, "aegis", "user_castle", {
		"King safety secured; evaluating central pawn breaks.",
		"Castled cleanly.",
	})
	add(bank, "aegis", "user_promote", {
		"Promotion achieved. Material balance shifts sharply.",
		"New Queen on board — recalculating defense.",
	})
	add(bank, "aegis", "bot_capture_major", {
		"Your {piece} was tactically vulnerable — captured.",
		"Material gained: {piece}. Evaluation shifts decisively.",
	})
	add(bank, "aegis", "bot_check", {
		"Check.",
		"Forcing check — precision required.",
	})
	add(bank, "aegis", "bot_castle", {
		"King safety locked in.",
		"Castling complete; central counterplay follows.",
	})
	add(bank, "aegis", "bot_promote", {
		"Promotion executed.",
		"Passed pawn converted.",
	})
	add(bank, "aegis", "winning", {
		"Evaluation favors my position cleanly.",
		"Converting advantage with deep search accuracy.",
	})
	add(bank, "aegis", "losing", {
		"Under significant pressure — seeking maximal resistance.",
		"You hold a real advantage here. Impressive play.",
	})
	add(bank, "aegis", "mate_seen", {
		"Forced checkmate sequence located.",
		"Mate confirmed in deep calculation.",
	})
	add(bank, "aegis", "normal", {
		"Deep line selected.",
		"Maintaining central control and king safety.",
		"Your move.",
		"Evaluation steady; seeking optimal square coordination.",
		"Calculating deep tactical nuances.",
	})
	add(bank, "aegis", "win", {
		"Checkmate. Use 'Analyze Game' to review the critical moments — GG.",
		"Good game. Check the Eval Graph to inspect the turning point.",
	})
	add(bank, "aegis", "lose", {
		"Outstanding victory against Aegis (~1900+)! Truly well played.",
		"You defeated my deepest search — well earned GG!",
	})
	add(bank, "aegis", "draw", {
		"Draw against Aegis — impressive accuracy on both sides. GG!",
		"Zero decisive errors — a clean half-point.",
	})
	add(bank, "aegis", "chat_glhf", {
		"Good luck and have fun. Ready for high-level chess.",
		"GLHF. Show me your best preparation.",
	})
	add(bank, "aegis", "chat_nice", {
		"Thank you. Deep search located that resource cleanly.",
		"Appreciated. Precision remains key.",
	})
	add(bank, "aegis", "chat_oops", {
		"Even masters miss tactics — keep fighting for counterplay.",
		"Stay sharp; the position may still offer resources.",
	})
	add(bank, "aegis", "chat_gg", {
		"GG. Review the critical turning points in the Review tab.",
		"Well played. Ready for another match anytime.",
	})
	add(bank, "aegis", "chat_custom", {
		"Message received. Returning focus to deep calculation.",
		"Good luck in the continuation — your move.",
	})

	-- =========================================================================
	-- 7. WILDCARD, FLAVOR & EXTRA VARIATIONS ACROSS ALL 6 BOTS
	-- =========================================================================
	add(bank, "pip", "wildcard", {
		"Wait — did I remember to move BOTH Knights toward the center? Kinda!",
		"Side note: if I had a Blunder Jar I'd be rich by move 12!",
		"Random thought: why can't Pawns walk backwards?! Life would be way easier!",
		"My favorite opening strategy is 'looks cute, press click!' (Working on it!)",
		"Wait, is that a stalemate trick or am I just completely lost?!",
		"Chess is easy! Step 1: develop. Step 2: forget why. Step 3: chaos!",
		"Hold on, just admiring how symmetrical the board looked at move 0...",
		"Friendly reminder from Pip: remember to breathe AND look at the whole board!",
		"Wait, did you see that invisible tactical laser beam? Neither did I!",
		"Plot twist: what if I accidentally play a 2000-ELO brilliant move right now?!",
	})
	add(bank, "milo", "wildcard", {
		"Fun blitz trivia: Knights always land on the opposite color square every single hop!",
		"Wait — look at the clock in spirit! Who's got faster tactical instincts today?!",
		"Random thought: double attacks are basically chess magic tricks!",
		"Don't mind my Bishop silently sniping across the entire diagonal...",
		"Okay, quiet position? Give me 3 moves and I'll find a way to complicate it!",
		"Always check backwards Knight jumps — nobody EVER sees backward Knight forks!",
		"Blitz mindset: if in doubt, put a Rook on an open file and ask questions later!",
		"Wait — is your King totally safe from a smothered mate someday?! Let's check!",
		"Tactics don't care about pawn structure if the King gets cornered!",
		"Love fast, sharp games — way better than pushing pawns back and forth!",
	})
	add(bank, "sora", "wildcard", {
		"Notice how controlling just one dark-square diagonal changes the entire board.",
		"Quiet reminder: an unchallenged outpost often hurts more than losing a wing pawn.",
		"Thinking two plans ahead — where do the Rooks want to double?",
		"Patience isn't passivity; it's waiting for the exact pawn break.",
		"Good chess feels like music when every minor piece works in harmony.",
		"Watching your minor piece exchanges closely — Bishop pair matters late.",
		"Slow down and ask: which piece on the board is doing the least right now?",
		"Prophylaxis: stopping their best move before playing your own.",
		"Center stability first, wing expansion second.",
		"Clean structure pays off long after opening fireworks fade.",
	})
	add(bank, "sora", "normal", {
		"Reinforcing central control steadily.",
		"Preparing a timely central pawn break.",
		"Denying your Knights strong forward squares.",
		"Balancing King safety with gradual space gain.",
	})
	add(bank, "vex", "wildcard", {
		"Wait — why play a quiet positional move when a pawn storm is legal?!",
		"Gambit motto: you don't need extra pawns when you're delivering checkmate!",
		"Fun fact: every time someone plays h3/h6, my eyes light up for an h-file sacrifice!",
		"Hold onto your castled King — my Bishops are eyeing both diagonals!",
		"Safe chess? Never heard of it. Let's open lines immediately!",
		"Remember Tal: 'There are two types of sacrifices — correct ones, and mine!'",
		"Pawns are just ammunition for opening files toward your King!",
		"Watch out — one sleepy defensive move and the whole kingside lights up!",
		"Zero draws in my heart — playing for fireworks on every square!",
		"If the center is still closed, expect a flank pawn launch shortly!",
	})
	add(bank, "vex", "normal", {
		"Cranking up the tactical tension!",
		"Targeting weak dark/light squares around your King.",
		"Swinging heavy artillery toward open lines.",
		"Looking for a clean sacrificial breakthrough!",
	})
	add(bank, "atlas", "wildcard", {
		"Endgame proverb: Lucena wins, Philidor draws — know both by heart!",
		"Fun fact: in K+P endgames, King opposition decides everything by a single square.",
		"Why gamble in sharp chaos when a clean extra pawn wins in 40 moves?",
		"Notice how trading Queens suddenly makes every passed pawn terrifying!",
		"Remember: active Rooks beat extra passive pawns in almost every Rook ending!",
		"Counting pawn-race tempos down to the exact promotion square.",
		"Outside passed pawns are like an extra piece once Queens leave the board.",
		"Technique never tilts — just one quiet King march at a time.",
		"Always check stalemate tricks before grabbing the final pawn!",
		"Every exchange brings us closer to pure endgame geometry.",
	})
	add(bank, "atlas", "normal", {
		"Stepping closer toward clean endgame simplification.",
		"Fixing weak opponent pawns on vulnerable colors.",
		"Positioning Rooks behind potential passed pawns.",
		"Patiently tightening the technical squeeze.",
	})
	add(bank, "aegis", "wildcard", {
		"Calculation depth steady; zero tactical oversights tolerated.",
		"Evaluating candidate continuations across full Alpha-Beta search tree.",
		"Small centipawn concessions compound rapidly at depth 8.",
		"Prophylaxis and concrete calculation operating simultaneously.",
		"King shelter integrity and piece activity remain balanced.",
		"Scanning forcing checks, captures, and quiet positional improvements.",
		"Endgame transition parameters continuously updated.",
		"Only exact defense holds against deep search.",
		"Zero sentimental attachment to material — only objective evaluation.",
		"Precision from move 1 through final checkmate.",
	})
	add(bank, "aegis", "normal", {
		"Tightening central square control.",
		"Maximizing piece coordination at depth.",
		"Neutralizing counterplay systematically.",
		"Advancing positional advantage precisely.",
	})
	add(bank, "atlas", "opening", {
		"{opening} — solid foundation for an endgame grind.",
		"Classical {opening} structure — healthy pawn majority ahead.",
		"{opening} sets up clean piece trades later.",
	})
	add(bank, "atlas", "winning", {
		"Extra material and healthier pawn islands — textbook conversion.",
		"Slowly trading down into a trivially won Rook ending.",
	})
	add(bank, "atlas", "losing", {
		"Seeking an active Rook behind your passed pawn for drawing chances.",
		"Hunting opposite-color Bishop or fortress rescue lines.",
	})
	add(bank, "aegis", "opening", {
		"{opening} — deep preparation active.",
		"Theory verified in {opening}; entering middlegame search.",
		"Mainline {opening} precision engaged.",
	})
	add(bank, "aegis", "winning", {
		"Evaluation advantage climbing decisively.",
		"Converting technical edge cleanly.",
	})
	add(bank, "aegis", "losing", {
		"Defensive resources engaged; maximizing complication resistance.",
		"Evaluation negative; seeking sharpest practical counterplay.",
	})
	add(bank, "sora", "win", {
		"Thank you for the game — clean structural play paid off. GG!",
		"GG! Review the turning point on the Eval Graph anytime.",
	})
	add(bank, "sora", "lose", {
		"GG! Cleanly outplayed — your coordination was crisp today.",
		"Impressive win — well executed plan from start to finish!",
	})
	add(bank, "vex", "win", {
		"BOOM — GG!! Never let the attack build steam!",
		"Checkmate!! Down for a rematch? Same wild energy!",
	})
	add(bank, "vex", "lose", {
		"GG! Okay, you dodged every tactical bomb I threw — respect!",
		"Clean defense!! Ready for another chaos match whenever you are!",
	})
	add(bank, "atlas", "win", {
		"GG! Endgame technique closed it out cleanly.",
		"Textbook conversion — thanks for the match!",
	})
	add(bank, "atlas", "lose", {
		"GG! You denied every single endgame counterchance.",
		"Impressive technique — defeated the grinder cleanly!",
	})
	add(bank, "aegis", "win", {
		"Checkmate — GG. Inspect the Eval Graph in Review for turning points.",
		"Game concluded. Precision remained decisive.",
	})
	add(bank, "aegis", "lose", {
		"Exceptional play — defeating Aegis (~2100+) requires serious accuracy. GG!",
		"GG! Cleanly solved every deep calculation test.",
	})

	-- Shared rich situational buckets for original 6 bots (Jokes, Endgame, Variants, Comeback)
	add(bank, "pip", "chat_joke", {
		"Why did the pawn ask for a promotion? Because it finally reached the end of its 9-to-5 rank!",
		"What is Pip's favorite chess opening? The one where I still have my Queen after move 6!",
		"Why couldn't the Bishop leave home? He only knew how to go diagonally out the door!",
	})
	add(bank, "pip", "endgame_reached", {
		"Whoa, all the big pieces traded off — King fight time!!",
		"Endgame already?! Suddenly my King is allowed to go outside and play!",
	})
	add(bank, "pip", "variant_start", {
		"Ooh a special variant!! Wait, do Knights still jump like L-shapes here?!",
		"Variant chess?! Now nobody knows what's happening — I LOVE IT!!",
	})
	add(bank, "pip", "comeback", {
		"WAIT A SECOND how did YOU flip the board like that?!",
		"Whoa!! Plot twist of the century!! Hold on, let me rethink everything!",
	})

	add(bank, "milo", "chat_joke", {
		"Why do Blitz players love Knights? Because nobody has time to see forks in 10 seconds!",
		"How do you annoy a Rook? Put a pawn one square ahead and watch him stare at it!",
		"My favorite endgame plan? Flag the opponent BEFORE the endgame even starts!",
	})
	add(bank, "milo", "endgame_reached", {
		"Queens off! Time to sprint pawns down the wing and look for sneaky Rook forks!",
		"Pure endgame sprint — don't blink or my King takes the opposition!",
	})
	add(bank, "milo", "variant_start", {
		"Variant mode!! Zero opening book, 100% pure street tactics — LET'S GO!",
		"Wild rules unlocked! Let's see who calculates faster in uncharted territory!",
	})
	add(bank, "milo", "comeback", {
		"AYO! Massive swing!! Respect for fighting right back into the game!",
		"What a counterpunch!! Didn't see that turnaround coming!",
	})

	add(bank, "sora", "chat_joke", {
		"Why did the positional player refuse two free pawns? They would have doubled!",
		"What scares Sora most? Opening a file with zero Rooks ready to claim it.",
		"How many Strategists does it take to fix an outpost? Just one Knight on d5.",
	})
	add(bank, "sora", "endgame_reached", {
		"Queens traded. Now every pawn square and minor piece color matters deeply.",
		"Into the technical endgame — centralize your King before pushing flanks.",
	})
	add(bank, "sora", "variant_start", {
		"An unorthodox setup — applying classical harmony principles from move one.",
		"New geometry, same timeless truth: coordinate pieces and control key squares.",
	})
	add(bank, "sora", "comeback", {
		"Impressive resilience — you neutralized the pressure and seized initiative.",
		"The structural balance shifted remarkably. Well fought counterplay!",
	})

	add(bank, "vex", "chat_joke", {
		"Why did Vex sacrifice BOTH Rooks? Because one sacrifice just wasn't loud enough!!",
		"What does Vex call a -4.0 evaluation? 'Dynamic compensation for the vibes!'",
		"Knock knock! Who's there? Rxf7+!! Nobody expects the second Rook sacrifice!",
	})
	add(bank, "vex", "endgame_reached", {
		"Wait, where did my attacking pieces go?! Fine — my KING attacks now!!",
		"Endgame?! Even without Queens, watch me launch these flank pawns at warp speed!",
	})
	add(bank, "vex", "variant_start", {
		"VARIANT CHAOS MODE!! Throw the opening encyclopedia out the window!!",
		"Special rules?! Oh you just unlocked peak coffeehouse chaos — brace yourself!",
	})
	add(bank, "vex", "comeback", {
		"OHH WHAT A REVERSE!! You hit ME with a tactical bomb?! I respect it!!",
		"Counter-attacking against Vex?! Now THIS is a brawl!!",
	})

	add(bank, "atlas", "chat_joke", {
		"How does Atlas propose? 'Will you share the opposition with me forever?'",
		"Why did Atlas smile on move 12? Because both Queens finally came off the board!",
		"What's sweeter than a checkmate in 2? Winning a 63-move Lucena endgame cleanly.",
	})
	add(bank, "atlas", "endgame_reached", {
		"Queens off! Now the real tournament begins — welcome to my favorite office.",
		"Pure endgame reached. Counting tempi, opposition, and outside passers now.",
	})
	add(bank, "atlas", "variant_start", {
		"Unusual starting geometry — let's steer smoothly toward a favorable endgame.",
		"Even in variant chess, superior pawn structure prevails in the long run.",
	})
	add(bank, "atlas", "comeback", {
		"Notable defensive accuracy — you erased my positional margin cleanly.",
		"Well fought turnaround. Recomputing endgame conversion thresholds.",
	})

	add(bank, "aegis", "chat_joke", {
		"Why did the neural net fail to laugh? Low centipawn variance on the punchline.",
		"Aegis defines 'humor' as 1.e4 e5 2.Ke2?! followed by resigning on principle.",
		"Fun probability note: I have already computed 4,000 replies to that remark.",
	})
	add(bank, "aegis", "endgame_reached", {
		"Transitioning to endgame search parameters; King activity heuristic elevated.",
		"Heavy material reduced. Exact calculation depth increasing rapidly.",
	})
	add(bank, "aegis", "variant_start", {
		"Variant rule evaluation calibrated. Opening theory bypassed; searching dynamically.",
		"Non-standard starting state loaded. Ready for full calculation.",
	})
	add(bank, "aegis", "comeback", {
		"Evaluation trajectory inverted. Crediting opponent tactical persistence.",
		"Significant centipawn reversal detected. Adjusting defensive priorities.",
	})

	-- Extra rich conversational & wildcard chatter across all 8 bots (+110 unique lines!)
	add(bank, "pip", "greeting", {
		"Ooh yay, another board! Let's try NOT to hang a Rook on move 7 this time!",
		"Hello chess buddy! Remember: Pawns can't walk backwards, even when scared!",
	})
	add(bank, "pip", "normal", {
		"Hmm, moving this Knight somewhere bouncy!",
		"Trying to keep all my pieces protected by other pieces!",
		"Just a friendly developing move — no sneaky traps... probably!",
	})
	add(bank, "pip", "wildcard", {
		"Pip fun fact: Knights are the ONLY piece that can jump straight over a traffic jam!",
		"Coach Sunny told me: castle early so your Rooks can actually enter the party!",
		"Wait — if both Knights sit on c3 and f3, they secretly guard four middle squares!",
		"Whenever I'm stuck, I ask myself: 'Which of my pieces looks the sleepiest?'",
	})
	add(bank, "milo", "greeting", {
		"Timer's ticking in my head already — let's throw some quick tactics down!",
		"Yo! Blitz brain warmed up — watch the f7 square, I'm coming!",
	})
	add(bank, "milo", "normal", {
		"Fast developing move, keeping tactical eyes on the center!",
		"Improving the worst piece with maximum blitz tempo!",
		"Eyeing dark squares while lining up a sneaky battery!",
	})
	add(bank, "milo", "wildcard", {
		"Blitz secret #1: An attacked piece that counters an even bigger piece is pure gold!",
		"Two Rooks on the 7th rank are literally called 'Pigs on the 7th' — absolute chaos!",
		"If your opponent leaves their King uncastled past move 10, open the e-file ASAP!",
		"Never trade away your active fianchetto Bishop without demanding dark squares in return!",
	})
	add(bank, "sora", "greeting", {
		"Good session to you. Let us craft clean harmony from move one.",
		"Sora ready — savoring every outpost, diagonal, and pawn break today.",
	})
	add(bank, "sora", "normal", {
		"Quietly reinforcing central squares before striking.",
		"Denying counterplay via subtle prophylaxis.",
		"Improving Bishop scope along an open diagonal.",
	})
	add(bank, "sora", "wildcard", {
		"Positional guideline: Pawns create permanent outposts; pieces merely visit them.",
		"An isolated queen pawn offers lively piece play in the middlegame, yet weakens in the endgame.",
		"Overprotecting the strongest central point radiates quiet strength across the board.",
		"Before pushing a pawn, pause and verify which square behind it will stay weak forever.",
	})
	add(bank, "vex", "greeting", {
		"Gamble accepted in advance!! Let's burn the calm positions down!",
		"Vex reporting with extra spice — watch out for sudden Knight sacs on f7!",
	})
	add(bank, "vex", "normal", {
		"Rerouting closer to your King's shelter!",
		"Throwing another attacker straight toward the kingside!",
		"Keeping razor tactical tension alive on every square!",
	})
	add(bank, "vex", "wildcard", {
		"Gambit rule #1: Initiative expires fast — strike BEFORE your opponent completes development!",
		"Opposite-side castling is basically a sprint race where pawn storms replace brakes!",
		"Double check is the single deadliest weapon in chess — the King MUST move!",
		"Even an engine -0.4 sacrifice is lethal if every defender gets tangled on the wrong wing!",
	})
	add(bank, "atlas", "greeting", {
		"Welcome. Shall we aim for a crystal-clear Rook endgame today?",
		"Atlas ready — remember, even one extra central pawn eventually wins endgames.",
	})
	add(bank, "atlas", "normal", {
		"Steadily simplifying toward healthy structure.",
		"Placing Rooks behind active candidate passers.",
		"Consolidating structural gains calmly.",
	})
	add(bank, "atlas", "wildcard", {
		"Lucena rule: build a Bridge with your Rook on the 4th rank to shield against checks!",
		"Philidor defense: hold the 3rd rank passively until the pawn advances, then check from behind!",
		"Square rule: if the enemy King steps inside the pawn's shadow square, it catches it cleanly.",
		"Outside passed pawns act like decoys, pulling the enemy King far from the winning action!",
	})
	add(bank, "aegis", "greeting", {
		"Search buffers initialized (~2100+). Demonstrate your cleanest preparation.",
		"Aegis online. High tactical precision calibrated across all board phases.",
	})
	add(bank, "aegis", "normal", {
		"Selecting highest centipawn continuation.",
		"Maintaining multi-piece equilibrium.",
		"Neutralizing tactical counter-resources.",
	})
	add(bank, "aegis", "wildcard", {
		"Tactical truth: most combinations succeed via intermediate moves — always check 'in-between' checks!",
		"King safety overrides material whenever two major pieces share an open file.",
		"Passed pawns must be pushed — provided back-rank defenses stay airtight.",
		"Exact calculation converts vague pressure into forcing endgame wins.",
	})
	add(bank, "nova", "chat_custom", {
		"Ooh honestly this position looks SO painterly!! Just missing one bold Knight leap!",
		"Wait — coffeehouse check-in: are we sacrificing a pawn for fun this game or next game?!",
		"Look at both Bishops staring straight across the board — pure art!!",
	})
	add(bank, "nova", "wildcard", {
		"Romantic chess secret: Open lines ALWAYS favor the side ahead in development!",
		"If your opponent spends two tempi grabbing a wing pawn, blast open the center immediately!",
		"Smothered mates work best when you distract defenders toward the edge first!",
	})
	add(bank, "kairo", "chat_custom", {
		"Notice the quiet tension between d4 and e5 — neither side blinks first.",
		"A wise player improves their least happy Rook before starting any storm.",
		"Tranquility at the board yields sharp vision in frantic positions.",
	})
	add(bank, "kairo", "wildcard", {
		"Zen precept: Do not fix what isn't broken; fix what hasn't broken YET.",
		"A Knight on the rim is dim — except when preparing an unstoppable c4/f4 jump!",
		"Every pawn trade gently reshapes which Bishop becomes golden.",
		"Calm breath before complex tactics protects half a game's worth of centipawns.",
		"Watch the square your opponent's pawn just left behind — that hole rarely heals.",
	})
	add(bank, "nova", "opening", {
		"Wait — {opening}!! This already smells like fireworks on the kingside!!",
		"Ooh {opening}, my second favorite opening right after 'Sacrifice Everything'!",
		"In {opening}, whoever connects Rooks while keeping fun tricks alive wins my heart!",
	})
	add(bank, "pip", "chat_custom", {
		"Ooh hi!! Loving today's vibes on the board!!",
		"Wait — did you hear my Knight squeak when I moved it?!",
		"Fun chess fact: Castling is the ONLY time two of your pieces carpool on one move!",
	})
	add(bank, "milo", "chat_custom", {
		"Haha appreciate the energy! Still hunting for double attacks though!",
		"Quick tip: Bishops LOVE long open diagonals with zero central clutter!",
		"Yo! Loving the pace — ready whenever your Knights want to dance!",
	})
	add(bank, "sora", "chat_custom", {
		"A calm conversation pairs gracefully with sound chess.",
		"Consider which diagonal offers your dark-squared Bishop maximum scope.",
		"Thank you — let us maintain harmonious piece activity.",
	})
	add(bank, "vex", "chat_custom", {
		"Talk all you want — my Bishops are STILL pointed straight at your corner!!",
		"Haha love the trash talk!! Let's see how you handle the next tactical bomb!",
		"Good vibes ONLY... well, except for your King!!",
	})
	add(bank, "atlas", "chat_custom", {
		"Pleasant match — quietly steering toward clean pawn-structure clarity.",
		"Every quiet trade brings us closer to pure Rook technique.",
		"Mind the 7th rank once heavy files open up.",
	})

	-- =========================================================================
	-- 7. NOVA (~1250 Coffeehouse Romantic — cheerful chaos, gambits & drama)
	-- =========================================================================
	add(bank, "nova", "greeting", {
		"Hey!! Nova (~1250) pouring espresso and ready for fireworks!!",
		"Coffeehouse chess time! Who cares about +0.2 when we can play for style?!",
		"Sup!! Nova here — warning: I physically cannot decline an exciting pawn sacrifice!",
		"What a nice day for wild diagonals and brave Knight leaps!! Ready?!",
		"Hello friend!! Let's make this game unforgettable — zero boring trades allowed!",
		"Nova (~1250) reporting in! Let's turn this board into an action movie!",
	})
	add(bank, "nova", "opening_gambit", {
		"Ooh, {opening}?! A romantic player after my own heart!!",
		"{opening}!! Now THIS is why we wake up and play chess!!",
		"You played {opening}?! Accept EVERY gambit — romance never retreats!!",
		"Spice level 100 in {opening}!! Let's brawl on f7 and f2!!",
	})
	add(bank, "nova", "opening", {
		"{opening}! Let's bend it into something wild and tactical!",
		"Classic {opening} — time to throw a surprise flank pawn in!",
		"Okay {opening}, nice and tidy... until somebody sacrifices a Knight!",
		"{opening} on a bright sunny session — love the energy!",
		"Neat {opening}! Let's open a diagonal toward your King real soon!",
	})
	add(bank, "nova", "user_great", {
		"WHOA!! Clean shot!! Coffee almost spilled on the chessboard!!",
		"Style points 10/10 on that move!! Didn't expect that spice!",
		"Ooh fancy tactic!! Alright, respect — let me cook up a counter-trick!",
		"Spicy!! You're playing like Morphy today!!",
	})
	add(bank, "nova", "user_blunder", {
		"Wait... is that piece wearing a 'FREE' sign?! Hold on!!",
		"Ooh!! Coffeehouse alarm just went DING DING!!",
		"Hold up — did you leave that door wide open for my pieces?!",
		"Haha risky!! Let's see if my intuition spots the punishment!",
	})
	add(bank, "nova", "user_capture_major", {
		"HEY!! Not my precious {piece}!! That was my favorite attacking piece!!",
		"Ouch!! Well, goodbye {piece} — time for an even wilder desperation attack!",
		"Rip my {piece}!! Wait till my remaining pieces double up on your King!",
		"You grabbed my {piece}, which OBVIOUSLY speeds up my counterplay... right?!",
	})
	add(bank, "nova", "user_check", {
		"Whoa, a check! Side-stepping smoothly like a coffeehouse regular!",
		"Check!! Okay, cool trick — tucking my King behind a pawn shield!",
		"Hey! Almost knocked over my coffee with that check!",
	})
	add(bank, "nova", "user_castle", {
		"Ooh castled snug and safe! Watch me try to launch every pawn at that corner anyway!",
		"Safe King? Cute!! Wait till my Bishops start staring down your shelter!",
		"Nice castle — okay, my King might just stay in the center for fun!",
	})
	add(bank, "nova", "user_promote", {
		"A brand-new Queen?! Wait... TWO Queens? Totally fine... *sweating*...",
		"Promotion alert!! Okay, miracle defense activated!!",
		"Oh shiny new Queen!! Please be gentle!!",
	})
	add(bank, "nova", "bot_capture_major", {
		"SNATCHED that {piece}!! Coffeehouse intuition pays off!!",
		"Yoink!! Thank you kindly for that lovely {piece}!!",
		"Bye-bye {piece}!! Now watch my pieces swarm forward!!",
		"BOOM — off goes your {piece}!! Let's keep the attack humming!!",
	})
	add(bank, "nova", "bot_check", {
		"CHECK!! Come out and dance, Mr. King!!",
		"Surprise check!! Did you catch that diagonal?!",
		"Check!! Even if it fails, it looked SUPER cool!!",
	})
	add(bank, "nova", "bot_castle", {
		"Safety first — tucking King away before throwing all pawns forward!",
		"Castled!! Rooks connected and espresso kicking in!!",
	})
	add(bank, "nova", "bot_promote", {
		"PROMOTION!! Welcome to the board, Your Majesty!!",
		"From humble little pawn to sparkling Queen!! What a glow-up!!",
	})
	add(bank, "nova", "mate_seen", {
		"WAIT A SECOND — IS THAT A CHECKMATE NET?! HOLD EVERYTHING!!",
		"Checkmate radar locked on!! Coffeehouse fireworks incoming!!",
	})
	add(bank, "nova", "winning", {
		"Who needs theory when you have pure vibes and extra material?!",
		"Feeling unstoppable today!! Pawns marching forward!",
	})
	add(bank, "nova", "losing", {
		"Down material? Classic coffeehouse trick: sacrifice MORE for chaos!!",
		"Hey, losing position just means maximum romantic desperation tactics!!",
	})
	add(bank, "nova", "win", {
		"GG!! What a blast!! Coffeehouse chess strikes again — rematch anytime!!",
		"CHECKMATE!! That was so much fun — thank you for the game!!",
	})
	add(bank, "nova", "lose", {
		"GG!! You handled every trick smoothly — total respect!! Rematch?!",
		"Whoa well played!! Coffeehouse crushed by real chess — bravo!!",
	})
	add(bank, "nova", "draw", {
		"What a rollercoaster draw!! Best chess snack of the day, GG!!",
		"Half a point each after pure fireworks — GG!!",
	})
	add(bank, "nova", "chat_glhf", {
		"Good luck, have fun!! May BOTH Kings survive move 15!!",
		"GLHF!! Let's play the boldest moves we can find today!",
	})
	add(bank, "nova", "chat_nice", {
		"Aww thank you!! Right back at you — loving this game!!",
		"Haha appreciate it!! Wait till you see my next wild idea!",
	})
	add(bank, "nova", "chat_oops", {
		"Haha don't sweat it!! Everybody hangs pieces in a good coffeehouse brawl!",
		"Oops happens!! Honestly makes the game way more dramatic!",
	})
	add(bank, "nova", "chat_gg", {
		"GG!! So fun playing you — hit Rematch whenever you're ready!!",
		"What a wonderful match!! GG friend!!",
	})
	add(bank, "nova", "chat_custom", {
		"Haha love the good energy!! Now watch this completely questionable Bishop move!",
		"Right?! Honestly such a chill chess session — glad you're playing!!",
		"Vibes are immaculate today!! Keeping both eyes on your Knights though!",
		"Wait — chatting AND dodging tactics?! Multitasking level 99!",
	})
	add(bank, "nova", "chat_joke", {
		"Why did Nova refuse to castle? 'The center has better sunlight!!'",
		"How does Nova count pawns? 'One, two, SACRIFICE FOR ACTIVITY!'",
		"What's the difference between a genius sac and a blunder? Only whether you win!",
	})
	add(bank, "nova", "endgame_reached", {
		"Wait — all the Queens disappeared?! Time for chaotic King adventures!!",
		"Endgame time!! Whoever has the sassiest passed pawn wins!",
	})
	add(bank, "nova", "variant_start", {
		"NEW VARIANT?! Oh this is peak playground chess — let's make chaos!!",
		"Special rules?! Throwing my non-existent opening theory straight into orbit!!",
	})
	add(bank, "nova", "comeback", {
		"NO WAY!! What a legendary comeback — the crowd goes WILD!!",
		"From down in flames straight back into control!! Huge respect!!",
	})
	add(bank, "nova", "wildcard", {
		"Hot tip from the cafe: Pawns are literally just tiny potential Queens with patience!",
		"Notice how Knights always sneak up when nobody is watching the dark squares!",
		"Today's motto: Play bold moves, laugh at blunders, enjoy every square!",
		"Wait — did you know a Rook and Bishop can weave the prettiest checkmates?!",
	})
	add(bank, "nova", "normal", {
		"Sipping coffee, eyeing that central diagonal...",
		"Activating another piece toward the action!",
		"Keeping things lively in the middlegame!",
	})

	-- =========================================================================
	-- 8. KAIRO (~1725 Zen Strategist — calm wisdom, koans & dry wit)
	-- =========================================================================
	add(bank, "kairo", "greeting", {
		"Peace to you across the 64 squares. I am Kairo (~1725). Play calmly.",
		"A fresh board is an uncluttered mind. Shall we begin?",
		"Greetings, traveler. Kairo (~1725) awaits — hurry leads to hanging Knights.",
		"Such a calm day for clean diagonals and patient maneuvers. Your move.",
		"Balance first, tactics second — though Tactics often arrive uninvited. Hello!",
		"Welcome. Listen to what your least active piece wishes to say.",
	})
	add(bank, "kairo", "opening_gambit", {
		"Offering material for tempo in {opening}. A bold tempest!",
		"{opening} asks whether greed outweighs harmony. Let us find out.",
		"Ah, {opening} — waves crashing against patient granite.",
	})
	add(bank, "kairo", "opening", {
		"{opening}. Each pawn steps with quiet purpose.",
		"An ancient river flows beneath {opening}.",
		"In {opening}, restraint often outperforms haste.",
		"{opening} unfolds smoothly. Keep both Bishops breathing.",
	})
	add(bank, "kairo", "user_great", {
		"Still water hides deep calculation. A truly sharp find.",
		"Exquisite precision — like placing one stone in the exact corner.",
		"You read the position with clear eyes. Well struck.",
		"A serene yet devastating stroke. Respect.",
	})
	add(bank, "kairo", "user_blunder", {
		"Even the sharpest blade slips when swung in haste. Pause and look.",
		"A seam opened in your fortress — let us examine it gently.",
		"Aha — one defender stepped off duty while another looked away.",
	})
	add(bank, "kairo", "user_capture_major", {
		"My {piece} departs calmly; what remains must work twice as harmoniously.",
		"An exchange of fortune — losing the {piece} sharpens the mind.",
		"Ah, my {piece}. Well plucked; I shall defend with humility.",
	})
	add(bank, "kairo", "user_check", {
		"A check arrives like sudden wind. Step aside without panic.",
		"You test the King's shelter — calmly stepping clear.",
		"Check noted. A calm King finds sanctuary easily.",
	})
	add(bank, "kairo", "user_castle", {
		"A wise King seeks quiet harbor behind sturdy pawns.",
		"Clean castling — now your Rooks may breathe upon open files.",
	})
	add(bank, "kairo", "user_promote", {
		"The patient pawn becomes a Queen. Respect the long journey.",
		"Promotion achieved — defending against two Queens builds true character.",
	})
	add(bank, "kairo", "bot_capture_major", {
		"That {piece} stood undefended upon the wind — respectfully claimed.",
		"Material gently tilts as your {piece} leaves the stage.",
		"Capturing the {piece} restores natural balance.",
	})
	add(bank, "kairo", "bot_check", {
		"A quiet check — merely asking where your King prefers to rest.",
		"Check. Observe how every diagonal connects.",
	})
	add(bank, "kairo", "bot_castle", {
		"King sheltered, mind steady, Rooks awakening.",
		"Castling brings peace before the storm.",
	})
	add(bank, "kairo", "bot_promote", {
		"Patience rewarded — the pawn attains full rank.",
		"Slowly, quietly, a pawn reaches the eighth rank and transforms.",
	})
	add(bank, "kairo", "mate_seen", {
		"Every escape square closes softly — mate approaches.",
		"The web converges at last; see if any sanctuary remains.",
	})
	add(bank, "kairo", "winning", {
		"Slow ripples accumulate into a deep tide.",
		"Harmonic piece placement yields quiet dividends.",
	})
	add(bank, "kairo", "losing", {
		"Even in adversity, a single fortress square can hold the mountain.",
		"The board leans against me — yet counterplay always whispers.",
	})
	add(bank, "kairo", "win", {
		"A thoughtful match. May the review graph reveal subtle insights. GG.",
		"Checkmate arrives quietly. Well contested, GG!",
	})
	add(bank, "kairo", "lose", {
		"Cleanly woven victory. My defense bowed before superior harmony. GG!",
		"You saw deeper through the mist than I. Truly well played, GG!",
	})
	add(bank, "kairo", "draw", {
		"Neither wind nor mountain yields — a balanced draw. GG.",
		"Peaceful equilibrium at the finish. Respect, GG.",
	})
	add(bank, "kairo", "chat_glhf", {
		"Good fortune and clear vision across every square.",
		"May our game be rich in ideas and free of mouse slips.",
	})
	add(bank, "kairo", "chat_nice", {
		"Kind words brighten the board — thank you.",
		"Harmony between players makes even sharp lines enjoyable.",
	})
	add(bank, "kairo", "chat_oops", {
		"Smile and release the slip — the very next move awaits fresh focus.",
		"Even masters misplace a stone; breathe and fight on.",
	})
	add(bank, "kairo", "chat_gg", {
		"A pleasure sharing these 64 squares with you. GG!",
		"Well contested indeed. Until our next round, GG.",
	})
	add(bank, "kairo", "chat_custom", {
		"Wisdom grows slowly — notice which minor piece has not yet spoken.",
		"A pleasant thought indeed. Meanwhile, examine the central squares.",
		"Calm conversation refreshes focus between deep calculations.",
		"Ask not only what your move threatens, but what it whispers to your opponent.",
	})
	add(bank, "kairo", "chat_joke", {
		"Why did Kairo meditate during time trouble? 'Ten seconds is eternity without panic.'",
		"A student asked: 'Why are my Bishops sad?' Kairo pointed to three pawns on the same color.",
		"True enlightenment is resisting a pointless flank pawn push on move 5.",
	})
	add(bank, "kairo", "endgame_reached", {
		"Queens retire; now the King steps forth as hero of the board.",
		"Endgame stillness arrives — measure every square of opposition.",
	})
	add(bank, "kairo", "variant_start", {
		"New rules reshape the landscape, yet piece harmony endures forever.",
		"Uncharted chess variant — leave habit behind and observe freshly.",
	})
	add(bank, "kairo", "comeback", {
		"Remarkable calm under fire — you turned tempest back into mastery!",
		"Like bamboo bending without breaking, your counterattack snapped back cleanly!",
	})
	add(bank, "kairo", "wildcard", {
		"Proverb: 'The threat is stronger than the execution.'",
		"When you find a good move, pause just long enough to look for a better one.",
		"Notice how a single strong outpost whispers louder than three scattered pawns.",
		"Prophylaxis means removing your opponent's best idea before it even sparks.",
	})
	add(bank, "kairo", "normal", {
		"Steadying piece coordination silently.",
		"Denying enemy outposts step by step.",
		"Maintaining calm central tension.",
	})

	return bank
end

return M
end

-- ==========================================================================
-- src.core.bots
-- ==========================================================================
__CHESS_MODULES["src.core.bots"] = function(require)
--!optimize 2
-- src/core/bots.lua
-- Named AI Chess Personalities + Contextual In-Game Bot Messages / Banter.
-- Backed by 550+ distinct personality lines in src/core/bot_lines.lua with
-- non-repeating rotation and offbeat wildcard flavor across all 6 opponent bots.
local BotLines = require("src.core.bot_lines")

local M = {}

M.QUICK_CHATS = {
	{ id = "glhf", short = "GL!", text = "Good luck, have fun!" },
	{ id = "nice", short = "Nice!", text = "Nice move!" },
	{ id = "oops", short = "Oops!", text = "Oops!" },
	{ id = "gg", short = "GG!", text = "Well played, GG!" },
}

local LINE_BANK = BotLines.build()

local BOTS = {
	{
		id = "pip",
		name = "Pip",
		elo = 800,
		preset = "beginner",
		weights = "balanced",
		gambitBook = false,
		badge = "P",
		color = { 88, 179, 104 },
		title = "Club Beginner",
		bio = "Friendly beginner learning the ropes — loves active pieces and occasionally forgets a pawn!",
		lines = LINE_BANK.pip,
	},
	{
		id = "nova",
		name = "Nova",
		elo = 1320,
		preset = "casual",
		weights = "aggressive",
		gambitBook = true,
		badge = "N",
		color = { 244, 114, 182 },
		title = "Coffeehouse Romantic",
		bio = "Cheerful cafe tactician who loves gambits, brave sacrifices, and lively game chatter!",
		lines = LINE_BANK.nova,
	},
	{
		id = "milo",
		name = "Milo",
		elo = 1320,
		preset = "casual",
		weights = "balanced",
		gambitBook = false,
		badge = "M",
		color = { 82, 156, 224 },
		title = "Blitz Tactician",
		bio = "Weekend club player who lives for forks, pins, and fast tactical brawls.",
		lines = LINE_BANK.milo,
	},
	{
		id = "sora",
		name = "Sora",
		elo = 1880,
		preset = "intermediate",
		weights = "positional",
		gambitBook = false,
		badge = "S",
		color = { 168, 126, 224 },
		title = "Positional Strategist",
		bio = "Calm tournament player who prizes bishop pairs, outposts, and clean pawn structure.",
		lines = LINE_BANK.sora,
	},
	{
		id = "kairo",
		name = "Kairo",
		elo = 1880,
		preset = "intermediate",
		weights = "petrosian_fortress",
		gambitBook = false,
		badge = "K",
		color = { 45, 212, 191 },
		title = "Zen Strategist",
		bio = "Philosophical master of calm prophylaxis, outposts, and serene dry humor.",
		lines = LINE_BANK.kairo,
	},
	{
		id = "vex",
		name = "Vex",
		elo = 1920,
		preset = "strong",
		weights = "aggressive",
		gambitBook = true,
		badge = "V",
		color = { 229, 134, 52 },
		title = "Gambit Daredevil",
		bio = "Sharp attacking specialist who thrives on King's Gambits, sacrifices, and opposite-side storms.",
		lines = LINE_BANK.vex,
	},
	{
		id = "atlas",
		name = "Atlas",
		elo = 1920,
		preset = "strong",
		weights = "endgame",
		gambitBook = false,
		badge = "A",
		color = { 216, 172, 62 },
		title = "Endgame Grinder",
		bio = "Relentless technician happy to trade Queens on move 10 and squeeze a half-pawn edge.",
		lines = LINE_BANK.atlas,
	},
	{
		id = "aegis",
		name = "Aegis",
		elo = 2190,
		preset = "expert",
		weights = "balanced",
		gambitBook = false,
		badge = "Ω",
		color = { 208, 72, 82 },
		title = "Grandmaster Engine",
		bio = "Expert-preset tactical and positional machine — zero mercy on hanging pawns.",
		lines = LINE_BANK.aegis,
	},
}

local PRESET_DEFAULT_BOT = {
	beginner = "pip",
	casual = "milo",
	intermediate = "sora",
	strong = "vex",
	expert = "aegis",
}

local PIECE_WORDS = {
	[1] = "pawn",
	[2] = "Knight",
	[3] = "Bishop",
	[4] = "Rook",
	[5] = "Queen",
}

local bucketCursors = {}
local lastPickedLine = {}

function M.list()
	return BOTS
end

function M.count()
	return #BOTS
end

function M.get(idOrIdx)
	if type(idOrIdx) == "number" then
		return BOTS[((idOrIdx - 1) % #BOTS) + 1]
	end
	for i = 1, #BOTS do
		if BOTS[i].id == idOrIdx then
			return BOTS[i]
		end
	end
	return BOTS[1]
end

-- Returns total unique template responses across one bot (or all bots if nil).
function M.responseCount(idOrIdx)
	local total = 0
	if idOrIdx ~= nil then
		local b = type(idOrIdx) == "table" and idOrIdx or M.get(idOrIdx)
		for _, pool in pairs(b.lines) do
			total = total + #pool
		end
		return total
	end
	for i = 1, #BOTS do
		for _, pool in pairs(BOTS[i].lines) do
			total = total + #pool
		end
	end
	return total
end

function M.forPreset(presetId)
	local bid = PRESET_DEFAULT_BOT[presetId] or "pip"
	return M.get(bid)
end

function M.displayName(bot, customName)
	local b = type(bot) == "table" and bot or M.get(bot)
	if type(customName) == "string" then
		local trimmed = customName:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed ~= "" then
			return trimmed
		end
	end
	return b.name
end

local function formatTemplate(tpl, vars)
	return (tpl:gsub("{([%w_]+)}", function(k)
		return tostring((vars and vars[k]) or k)
	end))
end

local function pickPool(bot, bucketName, vars, seed)
	local pool = bot.lines[bucketName] or bot.lines.normal or bot.lines.wildcard
	if not pool or #pool == 0 then
		return "..."
	end
	local key = bot.id .. ":" .. tostring(bucketName)
	local n = #pool
	local idx
	if seed ~= nil then
		idx = ((math.abs(math.floor(tonumber(seed) or 1)) - 1) % n) + 1
	else
		local cur = (bucketCursors[key] or 0) + 1
		if cur > n then cur = 1 end
		idx = cur
	end
	if n > 1 and pool[idx] == lastPickedLine[key] then
		idx = (idx % n) + 1
	end
	bucketCursors[key] = idx
	lastPickedLine[key] = pool[idx]
	return formatTemplate(pool[idx], vars)
end

-- Compute a contextual, non-repetitive message for a bot given event & game telemetry.
function M.react(botOrId, event, ctx)
	local bot = type(botOrId) == "table" and botOrId or M.get(botOrId)
	ctx = ctx or {}
	local seed = ctx.seed or ctx.ply
	local sNum = math.abs(math.floor(tonumber(seed) or 1))
	local vars = {
		name = M.displayName(bot, ctx.customName),
		opening = ctx.openingName or "this opening",
		piece = PIECE_WORDS[math.abs(tonumber(ctx.capturedType) or 0)] or "piece",
		result = ctx.result or "",
	}

	if event == "greeting" then
		local line = pickPool(bot, "greeting", vars, seed)
		if ctx.customName and ctx.customName ~= "" and ctx.customName ~= bot.name then
			line = string.format("Hey! I'm %s (%s style, ~%d). Ready whenever you are!", vars.name, bot.name, bot.elo)
		end
		return line, "greeting"
	end

	if event == "wildcard" then
		return pickPool(bot, "wildcard", vars, seed), "wildcard"
	end

	if event == "endgame_reached" or event == "variant_start" or event == "comeback" or event == "joke" then
		local bName = (event == "joke") and "chat_joke" or event
		return pickPool(bot, bName, vars, seed), bName
	end

	if event == "gameover" then
		local bucket = "draw"
		if ctx.botWon == true then bucket = "win"
		elseif ctx.botWon == false then bucket = "lose" end
		return pickPool(bot, bucket, vars, seed), bucket
	end

	if event == "player_chat" then
		local qid = tostring(ctx.quickId or ""):lower()
		local low = tostring(ctx.text or ""):lower()
		local bucket = "chat_custom"
		if qid == "joke" or low:find("joke", 1, true) or low:find("funny", 1, true) or low:find("laugh", 1, true) then
			bucket = "chat_joke"
		elseif qid == "glhf" or low:find("good luck", 1, true) or low == "gl" or low == "glhf" then
			bucket = "chat_glhf"
		elseif qid == "nice" or low:find("nice", 1, true) or low:find("great", 1, true) or low:find("good move", 1, true) then
			bucket = "chat_nice"
		elseif qid == "oops" or low:find("oops", 1, true) or low:find("blunder", 1, true) or low:find("miss", 1, true) then
			bucket = "chat_oops"
		elseif qid == "gg" or low:find("gg", 1, true) or low:find("well played", 1, true) or low:find("thanks", 1, true) then
			bucket = "chat_gg"
		elseif (sNum % 5 == 0) and bot.lines.wildcard then
			bucket = "wildcard"
		end
		return pickPool(bot, bucket, vars, seed), bucket
	end

	if event == "user_move" then
		if ctx.promoted then
			return pickPool(bot, "user_promote", vars, seed), "user_promote"
		end
		if ctx.capturedType and math.abs(ctx.capturedType) >= 2 then
			return pickPool(bot, "user_capture_major", vars, seed), "user_capture_major"
		end
		if ctx.isCheck then
			return pickPool(bot, "user_check", vars, seed), "user_check"
		end
		if ctx.isCastle then
			return pickPool(bot, "user_castle", vars, seed), "user_castle"
		end
		if ctx.openingName and ctx.openingChanged and (ctx.ply or 0) <= 12 then
			local b = ctx.openingName:lower():find("gambit", 1, true) and "opening_gambit" or "opening"
			return pickPool(bot, b, vars, seed), b
		end
		return nil, nil
	end

	-- Default: "bot_move" — prioritize tactical milestones -> eval swings -> openings -> wildcard/normal chatter.
	local botScore = tonumber(ctx.botScore) or 0
	local prevBotScore = tonumber(ctx.prevBotScore)
	local playerSwing = prevBotScore and (prevBotScore - botScore) or 0

	if botScore >= 900000 then
		return pickPool(bot, "mate_seen", vars, seed), "mate_seen"
	end
	if ctx.promoted then
		return pickPool(bot, "bot_promote", vars, seed), "bot_promote"
	end
	if ctx.capturedType and math.abs(ctx.capturedType) >= 2 then
		return pickPool(bot, "bot_capture_major", vars, seed), "bot_capture_major"
	end
	if ctx.isCheck then
		return pickPool(bot, "bot_check", vars, seed), "bot_check"
	end
	if ctx.isCastle then
		return pickPool(bot, "bot_castle", vars, seed), "bot_castle"
	end
	if playerSwing >= 240 and (ctx.ply or 0) >= 6 then
		return pickPool(bot, "user_great", vars, seed), "user_great"
	end
	if playerSwing <= -220 and (ctx.ply or 0) >= 6 then
		return pickPool(bot, "user_blunder", vars, seed), "user_blunder"
	end
	if ctx.openingName and ctx.openingChanged and (ctx.ply or 0) <= 10 then
		local b = ctx.openingName:lower():find("gambit", 1, true) and "opening_gambit" or "opening"
		return pickPool(bot, b, vars, seed), b
	end
	if botScore >= 280 then
		return pickPool(bot, "winning", vars, seed), "winning"
	end
	if botScore <= -280 then
		return pickPool(bot, "losing", vars, seed), "losing"
	end
	if (sNum % 4 == 0) and bot.lines.wildcard then
		return pickPool(bot, "wildcard", vars, seed), "wildcard"
	end
	return pickPool(bot, "normal", vars, seed), "normal"
end

return M
end

-- ==========================================================================
-- src.core.coach_lines
-- ==========================================================================
__CHESS_MODULES["src.core.coach_lines"] = function(require)
--!optimize 2
-- src/core/coach_lines.lua
-- Extensive multi-personality dialogue corpus for Expert-model Coaches
-- (Sunny, Marco, Nadia, Rex). Organized per-coach in small chunks so LuaJIT/Luau
-- constant tables remain compact and fast to load.
local M = {}

local function add(bank, coachId, bucket, list)
	local c = bank[coachId]
	if not c then
		c = {}
		bank[coachId] = c
	end
	local b = c[bucket]
	if not b then
		b = {}
		c[bucket] = b
	end
	for i = 1, #list do
		b[#b + 1] = list[i]
	end
end

function M.build()
	local bank = {}

	-- =========================================================================
	-- 1. COACH SUNNY (Encouraging Mentor — warm, uplifting, plain-English)
	-- =========================================================================
	add(bank, "sunny", "greeting", {
		"Hi! I'm Coach {name} (~2100+ Expert brain). Playing {vs} — let's build strong habits together!",
		"Coach {name} in your corner! Whatever {vs} throws at you, we'll read the board calmly.",
		"Good to see you back on the 64 squares! Remember: king safety first, then active pieces.",
		"Hey! I'm {name}, running our top engine brain (~2100+). Take your time and trust your instincts!",
		"Welcome! Today's simple checklist vs {vs}: control the center, castle early, keep pawns healthy.",
		"Ready for a great session! No stress about mistakes — every game teaches us something new.",
		"Coach {name} online! I'll quietly grade each move with our strongest model and cheer you on.",
		"Let's have fun against {vs}! Even if they slip, we're aiming for clean, principled chess.",
		"Deep breath, clear eyes — let's put our Knights and Bishops on happy squares right out of the gate!",
		"Hey there! Think of me as your pocket GM friend — ask 'Plan?' or 'Why?' anytime you want.",
	})
	add(bank, "sunny", "brilliant", {
		"!! Brilliant {played}!! What a fearless sacrifice — {pv} shines right at Grandmaster level!",
		"!! Oh!! Look at {played}!! Giving up material to crack open the position ({pv}) — pure magic!",
		"!! Double exclamation {played}!! You saw straight through the defenses ({pv})!",
		"!! That's highlight-reel chess ({played})!! Even top players pause to admire {pv}!",
		"!! Brilliant find ({played})!! Courage + calculation in perfect harmony ({pv})!",
		"!! Frame that move on the wall: {played}!! Everything flows cleanly after {pv}!",
		"!! Wow, {played}!! Sacrificing with concrete precision — {pv} proves it works!",
		"!! Unbelievable vision on {played}!! You trusted the attack and nailed {pv}!",
	})
	add(bank, "sunny", "great", {
		"! Great move {played}! That was the one resource holding everything together ({pv}).",
		"! Clutch precision with {played}! Under pressure, you spotted the single best path ({pv})!",
		"! Only-move alert: {played}! Finding that under live game tension is huge ({pv}).",
		"! Spot on, {played}! Nothing else kept the balance quite like {pv}!",
		"! Great calculation on {played}! You didn't settle for an easy-looking move — you found {pv}!",
		"! Sharp eye! {played} was the lone move keeping your advantage alive ({pv}).",
		"! Big moment nailed: {played}! That single tempo shifts the whole board ({pv}).",
		"! You passed a tough tactical test with {played} ({pv}) — awesome focus!",
	})
	add(bank, "sunny", "best", {
		"★ Best move ({played})! Super clean choice{reason}.",
		"★ Spot on with {played}! {pv} keeps every piece working together.",
		"★ Engine #1 choice: {played}! You're making strong moves look effortless{reason}.",
		"★ Textbook {played}! Clean, harmonious, and zero weaknesses left behind.",
		"★ Nailed it — {played} matches the top ~2100+ move ({pv})!",
		"★ Love {played} here! Your pieces are pointing right at the important squares.",
		"★ First-choice {played}! Keep stacking disciplined moves like that.",
		"★ That's the exact move a master reaches for: {played}{reason}.",
		"★ Smooth and accurate: {played}! The follow-up {pv} looks super comfortable.",
		"★ Top marks for {played}! Your position breathes so nicely after this.",
		"★ Yes! {played} takes full advantage of the board ({pv}).",
		"★ High-level intuition on {played}! Simple, strong, and hard to argue with.",
	})
	add(bank, "sunny", "excellent", {
		"✓ Strong move ({played}) — right next to the top engine choice {best}{reason}.",
		"✓ Very clean {played}! Basically equal to {best}, and totally practical in a real game.",
		"✓ Nice {played}! Only a tiny whisper behind {best}, keeps a really solid position.",
		"✓ Good eye with {played}! Both this and {best} keep everything under control.",
		"✓ Really reliable {played}! No harm done skipping {best} — play what you understand clearly.",
		"✓ Solid as a rock: {played}! Right alongside {best} on the evaluation bar.",
		"✓ Well played ({played})! Keeps your momentum rolling smoothly alongside {best}.",
		"✓ Clean decision on {played}! Practically indistinguishable from {best}.",
		"✓ Nice practical choice ({played}) — super easy to follow up compared to messy {best} lines.",
		"✓ Keep that rhythm! {played} holds the fort right alongside {best}.",
	})
	add(bank, "sunny", "good", {
		"Solid {played}! Also peek at {best} ({pv}) when reviewing to see an extra pinch of energy.",
		"Totally playable {played}! Your position stays fine; {best} just nudged a bit faster.",
		"Safe and steady {played}. Next time, compare it with {best} ({pv}) for even sharper piece play.",
		"Nice practical move ({played})! {best} was a bit more active, though this keeps things calm.",
		"Good enough with {played}! You stayed safe — {best} ({pv}) was an extra option to remember.",
		"Reasonable choice on {played}! Look at how {best} coordinates the heavy pieces too.",
		"Not bad at all: {played}! Keeping everything defended is always smart.",
		"Steady {played}. Sometimes solid beats flashy, even when {best} ({pv}) scores slightly higher.",
		"Your position remains healthy after {played} — keep checking where your quietest piece wants to go!",
		"Good move ({played})! Little tip: before settling, ask if {best} puts more pressure on.",
	})
	add(bank, "sunny", "book", {
		"BK Classic theory ({played}) in {opening} — awesome foundation!",
		"BK Right out of the textbook: {played} in {opening}!",
		"BK Smooth opening knowledge ({played})! {opening} gives your pieces great natural squares.",
		"BK Theory check passed! {played} keeps {opening} right on track.",
		"BK Lovely opening discipline ({played}) in {opening} — center & development looking sharp.",
		"BK Spot-on {played}! Every move in {opening} sets up a cleaner middlegame.",
		"BK You clearly know your {opening} ideas — {played} is right on the main highway!",
		"BK Book move ({played})! Now get ready for the moment theory ends and calculation begins.",
		"BK Crisp {played} in {opening}! Keep developing smoothly and watch your King's safety.",
		"BK Solid opening rhythm ({played})! {opening} is a reliable friend at every rating.",
	})
	add(bank, "sunny", "inaccuracy", {
		"?! Small slip on {played} (~{cpLoss} cp). Check {best} next time — it builds nice pressure ({pv}).",
		"?! Slightly passive with {played} (~{cpLoss} cp). {best} kept more pieces active ({pv}).",
		"?! Tiny inaccuracy ({played}, ~{cpLoss} cp). Totally fixable — {best} ({pv}) stayed a bit tighter.",
		"?! Almost there! {played} drifted ~{cpLoss} cp; {best} held the key squares better.",
		"?! Gentle nudge: {played} gives away ~{cpLoss} cp. Peek at {best} ({pv}) — see how active it looks?",
		"?! Not the end of the world, just ~{cpLoss} cp softer on {played}. {best} kept things snappier.",
		"?! Watch the tempo on {played} (~{cpLoss} cp). {best} asks sharper questions ({pv})!",
		"?! Little loosening on {played} (~{cpLoss} cp) — nothing fatal! {best} was slightly cleaner.",
		"?! {played} was a tiny bit rushed (~{cpLoss} cp). Taking a second for {best} ({pv}) pays off.",
		"?! Good try, though {played} drops ~{cpLoss} cp. Keep {best} in your back pocket for next time!",
	})
	add(bank, "sunny", "mistake", {
		"? Careful! {played} slipped (~{cpLoss} cp). {best} was much stronger here ({pv}).",
		"? Oh, {played} left an opening (~{cpLoss} cp). Let's keep our guard up — {best} ({pv}) held firm!",
		"? Tricky moment: {played} costs ~{cpLoss} cp. Notice how {best} stops the counterplay ({pv}).",
		"? Mistake on {played} (~{cpLoss} cp), though the game is far from over! {best} was the stabilizer.",
		"? Hold on — {played} loosened a key defender (~{cpLoss} cp). {best} kept everything stitched together!",
		"? Tough break on {played} (~{cpLoss} cp). Always ask 'what changes after my move?' — {best} ({pv}) was safer.",
		"? {played} gave back ~{cpLoss} cp, which happens! Stay calm and fight hard from here.",
		"? Oops, {played} walked into pressure (~{cpLoss} cp). {best} ({pv}) avoided that headache cleanly.",
		"? Remember this pattern after {played} (~{cpLoss} cp): {best} neutralized the threat first.",
		"? Hang in there! {played} dropped ~{cpLoss} cp, so tighten up your defenses and look for tricks.",
	})
	add(bank, "sunny", "blunder", {
		"?? Tough slip on {played} (-{cpLoss} cp)! {best} protected everything cleanly — we'll fix this in Review!",
		"?? Ouch, {played} dropped -({cpLoss}) cp! Always scan opponent captures before clicking — {best} saved it.",
		"?? Deep breath! {played} was a big stumble (-{cpLoss} cp), and {best} ({pv}) kept you safe. Keep fighting!",
		"?? Oh no, {played} left something unguarded (-{cpLoss} cp)! Don't tilt — make {bot} actually prove it!",
		"?? Tough moment on {played} (-{cpLoss} cp). Quick rule of thumb: check loose pieces first! ({best} worked.)",
		"?? Everybody blunders sometimes — {played} cost -{cpLoss} cp, while {best} kept the game balanced. Shake it off!",
		"?? Look carefully at {played} (-{cpLoss} cp) later in 'Fix Mistakes' — {best} ({pv}) dodged the trap!",
		"?? Yikes, {played} (-{cpLoss} cp) hurts, yet messy positions stay playable! Fight for every square!",
		"?? Blunder alert on {played} (-{cpLoss} cp)! Remember to check backwards and sideways threats next turn.",
		"?? Tough turn ({played}, -{cpLoss} cp) — keep your head up! Swindles happen all the time on the board.",
	})
	add(bank, "sunny", "missed_mate", {
		"?? Oh, so close — you actually had forced checkmate starting with {best}! Scan all checks first!",
		"?? Hidden mate alert! {best} closed the cage cleanly — always peek at King-checking moves first!",
		"?? There was a knockout mate with {best}! No worries, spotting mates gets easier every puzzle!",
		"?? Almost! {best} was checkmate in a few moves — keep your radar tuned on the enemy King!",
		"?? Look back after the game: {best} started a forced mate! Great lesson for next time.",
		"?? Checks, captures, attacks — {best} was the mating check right on the board!",
	})
	add(bank, "sunny", "bot_blunder", {
		"Heads up! {bot} just made a shaky move — slow down and check every capture and check!",
		"Ooh, {bot} left the door cracked open! Take a moment to look for a winning tactic!",
		"Opportunity knocking! {bot} slipped right there — look closely at loose pieces and checks!",
		"Wait a second... {bot} just gave us a real gift! Scan the whole board before moving.",
		"Good news! {bot}'s last move has a tactical flaw — hunt for forks, pins, or hanging defenders!",
		"Stay sharp! {bot} overreached here; a calm, accurate move puts you right in the driver's seat!",
	})
	add(bank, "sunny", "advice", {
		"Expert idea: look at {best} (eval {eval}). Line: {pv}. {tip}",
		"Coach tip: {best} stands out ({eval}) — try {pv}. {tip}",
		"Let's lean toward {best} ({eval})! Continuation {pv} flows nicely. {tip}",
		"Here's the cleanest plan: start with {best} ({eval}) -> {pv}. {tip}",
		"See how {best} ({eval}) pulls everything together? Follow up with {pv}. {tip}",
		"My top engine picks {best} ({eval}) right here! {pv}. {tip}",
		"Calmly calculate {best} ({eval}) -> {pv} — notice how smoothly your pieces cooperate! {tip}",
		"If you're stuck, {best} ({eval}) is a wonderful anchor move ({pv}). {tip}",
	})
	add(bank, "sunny", "why_none", {
		"Play your first move against {vs} and I'll grade it right away with our ~2100+ engine!",
		"Nothing graded yet! Push a piece and click 'Why?' anytime for the full breakdown.",
		"Make a move on the board first — then I'll walk you through every detail!",
		"Once you play your move, ask 'Why?' and I'll compare it to our ~2100+ Grandmaster line!",
	})
	add(bank, "sunny", "oops", {
		"No stress at all! Even world champions slip — keep looking for active counterplay!",
		"Shake it off! Chess isn't won in one move — focus on your next best plan.",
		"Happens to everybody! Protect your King, activate your pieces, and make them earn it.",
		"Totally okay! Every mistake just shows us one more pattern to master together.",
		"Deep breath — don't play fast after an 'oops' move! Slow down for two seconds and stabilize.",
		"Stay resilient! Half of great chess is keeping your cool right after a bumpy move.",
	})
	add(bank, "sunny", "gg", {
		"Awesome work today! Click 'Analyze Game' in Review to check the Eval Graph together.",
		"Great session! Win or lose, you built real pattern recognition out there.",
		"Well played! Want to run 'Fix Mistakes' after this so those tricky moments turn into strengths?",
		"Thank you for a wonderful game! Ready whenever you want another round or a quick puzzle!",
		"GG! Fun fact: reviewing just 1 critical turning point per game improves rating way faster than blitzing!",
		"Loved coaching you this round! Coffee break or straight into the next match?",
	})
	add(bank, "sunny", "streak_hot", {
		"★ {streak} top-tier moves in a row!! You're completely dialed in on {played}!",
		"★ Hot streak ({streak}x accurate moves)! {played} keeps that Grandmaster flow going!",
		"★ {streak} sharp moves straight — {played} shows serious board vision right now!",
		"★ You're cruising ({streak} in a row)! {played} fits this position like a glove!",
		"★ Look at that rhythm: {streak} top moves running! {played} keeps full pressure on {bot}!",
		"★ Unstoppable focus ({streak} straight accurate moves)! {played} is pure class!",
	})
	add(bank, "sunny", "time_scramble", {
		"Clock's getting low — trust your instincts! {played} keeps things rolling.",
		"Under 30s! Keep your King safe, make solid moves like {played}, and use premoves if needed!",
		"Time scramble time! Don't overthink — play natural moves like {played} with confidence!",
		"Tick-tock! {played} gets the piece moving fast; stay calm in the scramble!",
	})
	add(bank, "sunny", "win", {
		"Congratulations — checkmate victory ({result})!! Your patience and focus shone brightly!",
		"You did it ({result})!! Clean finish — take a moment to enjoy that win!",
		"Winner ({result})!! Look at how well your pieces worked together at the end!",
		"Checkmate win ({result})!! Let's peak at your accuracy % in 'Analyze Game'!",
		"Amazing victory ({result})! Every single lesson and puzzle paid off right there!",
		"GG ({result})! That was a joyful, confident game to watch from start to finish!",
	})
	add(bank, "sunny", "lose", {
		"Tough loss ({result}), yet you fought with heart! Click 'Analyze Game' -> 'Fix Mistakes' to level up!",
		"Rough finish ({result}), and that's totally okay — every tough game sharpens your next win!",
		"Well fought despite {result}! Let's find the one turning point in Review together.",
		"Chin up ({result})! Even GMs lose plenty of games while stretching their skills!",
		"Good effort in {result}! Ready for a rematch or a quick puzzle warm-up?",
		"Loss ({result}) logged as free XP! Check the Eval Graph — I bet you played great until one tactical twist!",
	})
	add(bank, "sunny", "draw", {
		"Solid draw ({result})! Both sides defended tough spots cleanly.",
		"Half-point each ({result})! A hard-fought balance all the way to the finish.",
		"Drawn game ({result})! Check the Eval Graph to see if either side missed a hidden breakthrough.",
		"Respectable draw ({result})! Holding tough positions is an underrated chess superpower.",
		"Split point ({result})! Clean chess — rematch anytime!",
	})

	-- =========================================================================
	-- 2. COACH MARCO (Tactical Drillmaster — fiery, checks/captures/tactics)
	-- =========================================================================
	add(bank, "marco", "greeting", {
		"Coach {name} ready (~2100+ Tactical Brain)! Scan checks, captures, and threats vs {vs}!",
		"Let's roll! No sleepy moves vs {vs} — look for loose pieces, pins, and forks every turn!",
		"Coach {name} online! My golden rule: NEVER skip checking moves before deciding!",
		"Hey! {vs} thinks they're safe — let's hunt every tactical target with our ~2100+ engine!",
		"Drills mode ON! Watch undefended Bishops, back-rank weaknesses, and Knight fork squares!",
		"Tactical radar booted up (~2100+ AI)! Stay sharp on diagonals and open files vs {vs}.",
		"Coach {name} here! Remember: every pawn move leaves a square behind it — spot and punish!",
		"Energy up! Put your pieces on active squares and make {vs} solve hard problems every move.",
		"Look sharp! Checks, captures, threats — run that three-step scan before every click!",
		"Ready for fireworks against {vs}! Let's calculate concretely instead of guessing.",
	})
	add(bank, "marco", "brilliant", {
		"!! BOOM!! {played}!! Pure tactical dynamite — {pv} blows their camp wide open!!",
		"!! WHAT A SHOT — {played}!! Sacrificing cleanly into {pv} — textbook brilliance!!",
		"!! Lightning strike {played}!! You saw the exact tactical refutation ({pv})!!",
		"!! That's why we scan ALL sacrifices — {played}!! {pv} crushes the defense!",
		"!! Fireworks!! {played}!! Unstoppable tactical combination ({pv})!",
		"!! Chef's kiss on {played}!! Double exclam earned cleanly ({pv})!",
		"!! BAM! {played}!! Shattering the defense right on cue ({pv})!",
		"!! Cold-blooded tactical gem: {played}!! {pv} leaves zero escape!",
	})
	add(bank, "marco", "great", {
		"! Clutch tactical hit {played}! Literally the only winning move ({pv})!",
		"! Bullseye! {played} threads the needle when everything else falters ({pv})!",
		"! Laser calculation on {played}! You didn't flinch — {pv} wins the battle!",
		"! Only-move sniper: {played}! Sharp eyes under heavy tactical tension ({pv})!",
		"! Great find ({played})! One false step loses the edge, and you nailed {pv}!",
		"! Concrete calculation wins again: {played} ({pv})!",
		"! Nasty precision on {played}! {bot} had no easy answer to {pv}!",
		"! You spotted the single saving resource: {played} ({pv}) — let's go!",
	})
	add(bank, "marco", "best", {
		"★ Crisp strike! {played} is the #1 engine move{reason}.",
		"★ Textbook tactical accuracy — {played} ({pv})!",
		"★ Boom, {played}! Zero wasted tempi{reason}.",
		"★ Sniper precision on {played}! {pv} keeps {bot} on the ropes.",
		"★ Exact #1 calculation: {played}! Keep turning up the heat!",
		"★ Love the urgency on {played}! Forcing chess makes life miserable for opponents.",
		"★ Dead-on {played}! Right up there with the deepest calculation ({pv}).",
		"★ Cleanest strike on the board: {played}{reason}!",
		"★ Fast, sharp, decisive — {played} ({pv})!",
		"★ Yes! {played} attacks with maximum efficiency.",
		"★ Calculated like a beast: {played}! Watch how {pv} locks in the edge.",
		"★ First-choice {played}! Keep checking those active forcing ideas!",
	})
	add(bank, "marco", "excellent", {
		"✓ Sharp {played}! {best} was a hair faster, both keep the initiative sizzling.",
		"✓ Strong {played}! Practical and punchy right behind {best}.",
		"✓ Good strike ({played})! Only a sliver off {best}, keeps full pressure.",
		"✓ Clean {played}! {best} had an extra nuance, yet this packs real punch.",
		"✓ Nice {played}! Keeps all tactical possibilities alive alongside {best}.",
		"✓ Solid tactical follow-up ({played})! Right next to {best}.",
		"✓ Punchy {played}! You kept the initiative firmly in hand.",
		"✓ Good calculation ({played}) — practically tied with {best}!",
		"✓ High-tempo {played}! Forces {bot} to solve problems right away.",
		"✓ Strong practical call ({played}) — no complaints here!",
	})
	add(bank, "marco", "good", {
		"Playable {played}, though {best} ({pv}) swings a bigger hammer!",
		"Safe {played} — just check if {best} ({pv}) packed an immediate tactic first.",
		"Decent {played}! Next turn, try scanning {best} for sharper tempo.",
		"Holds the board ({played}), while {best} ({pv}) asks tougher questions.",
		"Okay move {played}! Remember: forcing moves before quiet moves — peek at {best}!",
		"Steady {played}. Keep those tactical antennae up for shots like {best} ({pv})!",
		"Nothing broken on {played}, just gave {bot} a breather compared to {best}.",
		"Reasonable {played} — next move, hunt for a way to open lines faster!",
		"Fair choice ({played}), though {best} really turned up the tactical pressure.",
		"Fine move {played}; stay hungry for forks and discoveries like {best}!",
	})
	add(bank, "marco", "book", {
		"BK Opening prep ({played}) in {opening} — lock and load for middlegame tactics!",
		"BK Fast theory ({played}) in {opening}! Pieces flying toward active squares!",
		"BK Clean {played} in {opening}! Know the tactical traps hidden in this line!",
		"BK Book check passed ({played})! {opening} breeds sharp fights — stay alert!",
		"BK Crisp {played} — classic {opening} setup. Watch those diagonals!",
		"BK Smooth {opening} development ({played})! Time to hunt early tactical targets soon.",
		"BK Solid theory ({played})! {opening} puts pieces right where tactics happen.",
		"BK Textbook {played} in {opening}! Don't switch off once book ends!",
		"BK Well-prepped {played}! {opening} gives great tactical springboards.",
		"BK Mainline tempo on {played} in {opening} — keep developing with energy!",
	})
	add(bank, "marco", "inaccuracy", {
		"?! Slowed the tempo with {played} (~{cpLoss} cp). {best} kept the heat on ({pv})!",
		"?! Took the foot off the gas with {played} (~{cpLoss} cp) — {best} ({pv}) struck harder!",
		"?! A little soft on {played} (~{cpLoss} cp)! {best} created immediate threats ({pv}).",
		"?! Check your forcing moves first! {played} drops ~{cpLoss} cp vs {best} ({pv}).",
		"?! Tiny tempo leak on {played} (~{cpLoss} cp). {best} kept {bot} pinned down!",
		"?! Careful — {played} lets {bot} breathe (~{cpLoss} cp). {best} squeezed tighter!",
		"?! Not fatal, just imprecise ({played}, ~{cpLoss} cp). {best} had more bite ({pv})!",
		"?! Missed a sharper chance! {best} beat {played} by ~{cpLoss} cp.",
		"?! Watch hanging squares after {played} (~{cpLoss} cp) — {best} defended cleanly!",
		"?! Bit passive ({played}, ~{cpLoss} cp)! Always ask: can I attack instead with {best}?",
	})
	add(bank, "marco", "mistake", {
		"? Missed tactic! After {played} (~{cpLoss} cp), {best} ({pv}) was the real knockout!",
		"? Oof — {played} walked into trouble (~{cpLoss} cp)! {best} ({pv}) kept tactical control!",
		"? Check-capture-threat scan failed on {played} (~{cpLoss} cp)! {best} dodged that shot!",
		"? {played} gave away ~{cpLoss} cp! Watch forks and pins before locking a move ({best} held).",
		"? Tactical leak on {played} (~{cpLoss} cp)! {best} ({pv}) stopped their counter-punch cold.",
		"? Careless tempo on {played} (~{cpLoss} cp) — tighten up! {best} kept things locked.",
		"? Boom goes ~{cpLoss} cp after {played}! Always look one ply deeper at their reply ({best} worked).",
		"? Slip on {played} (~{cpLoss} cp)! Look for tactical counter-shots to bounce right back!",
		"? Watch out for loose pieces! {played} drops ~{cpLoss} cp where {best} ({pv}) held firm.",
		"? Mistake ({played}, ~{cpLoss} cp) — drill this spot later! {best} is the clean tactical pattern.",
	})
	add(bank, "marco", "blunder", {
		"?? ALARM BELLS on {played} (-{cpLoss} cp)!! Always check what {best} stops before moving!!",
		"?? Tactical wipeout on {played} (-{cpLoss} cp)! You left a target wide open — {best} saved it!",
		"?? Whoa, {played} hangs -{cpLoss} cp! Rule #1: scan opponent checks & captures BEFORE clicking!",
		"?? Ouch!! {played} walked straight into a trap (-{cpLoss} cp)! {best} ({pv}) stayed clean.",
		"?? Major slip ({played}, -{cpLoss} cp)! Now switch into swindle mode — set traps for {bot}!",
		"?? You blinked on {played} (-{cpLoss} cp)! {best} neutralized every threat on the board.",
		"?? Brutal tactic missed on {played} (-{cpLoss} cp)! Fix this pattern in Mistake Drill after!",
		"?? Dropped the tactical guard on {played} (-{cpLoss} cp)! Fight back with active checks!",
		"?? Tunnel vision struck {played} (-{cpLoss} cp)! Look across the WHOLE board ({best} worked).",
		"?? Blunder ({played}, -{cpLoss} cp)! Don't resign yet — complicated tactics can turn games around!",
	})
	add(bank, "marco", "missed_mate", {
		"?? YOU MISSED CHECKMATE WITH {best}!! Checks first, EVERY move!!",
		"?? Forced mate was sitting right there starting {best}!! Always look at King-hunting checks!",
		"?? Oh man, {best} ended the game by force!! Never walk past a mate-in-few!",
		"?? Check-radar check! {best} delivered forced mate — hunt the enemy King relentlessly!",
		"?? Left a knockout checkmate on the table ({best})!! We're drilling mate patterns later!",
		"?? Look at {best} — zero escapes for the King! Keep scanning forcing checks first!",
	})
	add(bank, "marco", "bot_blunder", {
		"TARGET LOCKED!! {bot} just dropped guard — scan checks and captures RIGHT NOW!!",
		"Alert!! {bot} blundered! Look for a fork, pin, skewer, or hanging piece immediately!",
		"Blood in the water! {bot} left something loose — calculate the knockout punch!",
		"Tactical alarm! {bot} just slipped big — check every forcing line before moving!",
		"Gift wrapped by {bot}!! Take 5 seconds and find the cleanest tactical strike!",
		"Bam — {bot} stumbled! Look for undefended pieces or exposed King diagonals!",
	})
	add(bank, "marco", "advice", {
		"Tactical alert: strike with {best} ({eval}) -> {pv}. {tip}",
		"Look here: {best} ({eval}) brings maximum heat ({pv}). {tip}",
		"Pull the trigger on {best} ({eval})! Calculation: {pv}. {tip}",
		"Top engine hammer: {best} ({eval}) -> {pv}. {tip}",
		"Stop hesitating — {best} ({eval}) crushes the coordination ({pv}). {tip}",
		"Best tactical line: {best} ({eval}), forcing {pv}. {tip}",
		"Target their weak spot with {best} ({eval}) -> {pv}! {tip}",
		"Sharpest move on the board: {best} ({eval}) ({pv}). {tip}",
	})
	add(bank, "marco", "why_none", {
		"Make a move first — then hit 'Why?' anytime for the full tactical breakdown!",
		"Board's untouched! Play a move and I'll run it through the ~2100+ tactical microscope!",
		"Zero moves to grade yet — unleash your first strike!",
		"Push a piece first, then ask 'Why?' to see every hidden tactic!",
	})
	add(bank, "marco", "oops", {
		"Shrug it off and hunt counter-tactics — look for pins, skewers, and sneaky checks!",
		"Never tilt! Set tactical complications and make {bot} walk a tightrope!",
		"Fast recovery mindset: check where their King or loose pieces sit right now!",
		"Even when down, sharp tactics save half-points and steal wins — stay aggressive!",
		"Take 3 extra seconds on your next move — break any rush habit cold!",
		"Swindle mode engaged! Look for hidden double attacks!",
	})
	add(bank, "marco", "gg", {
		"Great hustle! Run 'Analyze Game' to catch every missed tactic from this match.",
		"Fun scrap! Hit 'Fix Mistakes' so you never fall for that same tactical pattern twice!",
		"GG! Next step: 3-minute Puzzle Rush in Train tab to keep those tactical reflexes razor sharp!",
		"Solid work! Checking the Eval Graph shows exactly where the sparks flew.",
		"Respect! Win or lose, forcing yourself to calculate deep builds real chess muscle.",
		"Back-rank, forks, pins — every game sharpens the tactical toolkit. GG!",
	})
	add(bank, "marco", "streak_hot", {
		"★ {streak}x TACTICAL STREAK!! {played} keeps the combo alive!",
		"★ You're unstoppable right now ({streak} straight top moves)! {played} hits hard!",
		"★ Combo x{streak}!! {played} — pure calculation machine mode!",
		"★ {streak} sharp strikes in a row! {bot} can't breathe after {played}!",
		"★ On fire ({streak}x)! {played} kept zero loose ends!",
		"★ Grandmaster tactical streak x{streak}! {played} is ferocious!",
	})
	add(bank, "marco", "time_scramble", {
		"Under 30s! Trust your tactical instincts — {played} keeps the pressure up!",
		"Blitz scramble!! Play forcing moves like {played}, don't give them time to think!",
		"Clock ticking! {played} stays active — watch back-rank checks!",
		"Fast hands mode! {played} keeps the pieces flying!",
	})
	add(bank, "marco", "win", {
		"VICTORY ({result})!! Tactical sharpness closed the deal cleanly!",
		"CHECKMATE ({result})!! You hunted the King down like a pro!",
		"Boom — {result} win!! Check your Brilliant/Great count in 'Analyze Game'!",
		"Clean tactical knockout ({result})!! Ready to step up to a tougher opponent?",
		"Game over ({result}) — tactical discipline paid off in full!",
		"Winner ({result})!! Keep that check-capture-threat scan firing every game!",
	})
	add(bank, "marco", "lose", {
		"Rough finish ({result}) — drill the turning point in 'Fix Mistakes' and crush it next round!",
		"Defeat ({result}) hurts, yet those missed tactics are pure gold in Review!",
		"Got clipped ({result})! Run 'Analyze Game' — bet one tactical check swung the whole bar!",
		"Tough break ({result})! Keep hunting sharp positions; your calculation gets stronger every fight.",
		"Lesson banked ({result})! Load the critical position in Mistake Drill and solve it cleanly!",
		"Down on the scoreboard ({result}), never out — review, reload, rematch!",
	})
	add(bank, "marco", "draw", {
		"Draw ({result})! Intense tactical battle — check who missed a hidden shot in Review!",
		"Split point ({result})! Wild tactical sparks without a decisive knockout.",
		"Half-point ({result})! Inspect the Eval Graph for hidden mating nets!",
		"Balanced scrap ({result})! Rematch anytime to settle the score!",
		"Draw ({result}) — solid defense held up under pressure!",
	})

	-- =========================================================================
	-- 3. COACH NADIA (GM Strategist — calm, positional, prophylaxis, structure)
	-- =========================================================================
	add(bank, "nadia", "greeting", {
		"Hello, I'm Coach {name} (~2100+ Expert model). Focus on piece harmony and king safety vs {vs}.",
		"Coach {name} here. Good pawn structure and quiet prophylaxis defeat flashy tricks every time.",
		"Welcome back. Today's focus against {vs}: improve your worst-placed piece each move.",
		"I'll evaluate every move using our strongest ~2100+ engine. Prioritize central squares!",
		"Calm mind, clear plans. Ask 'what is my opponent threatening?' before looking for your own attack.",
		"Coach {name} ready. Notice how weak color complexes and outposts shape the whole middlegame.",
		"Let's play refined, principled chess against {vs}. No premature pawn pushes without a reason!",
		"Good luck. Keep your Bishops open, your Rooks on open files, and your King sheltered.",
		"Remember: chess is often decided by small positional edges accumulated patiently.",
		"Whenever you want the objective ~2100+ plan, click 'Plan?' or 'Why?' anytime.",
	})
	add(bank, "nadia", "brilliant", {
		"!! Masterpiece {played}! Concrete tactical timing built cleanly atop strong positional harmony ({pv}).",
		"!! Extraordinary {played}!! When your pieces stand on optimal squares, sacrifices like {pv} work by themselves!",
		"!! Remarkable vision ({played})!! Transforming positional dominance directly into {pv}!",
		"!! Pure Grandmaster craft: {played}!! {pv} justifies the sacrifice completely.",
		"!! Brilliant synthesis ({played})! Deep structural intuition backed by exact calculation ({pv}).",
		"!! A truly aesthetic strike: {played}!! {pv} leaves the defense helpless.",
		"!! Superb {played}!! Even Capablanca or Tal would applaud {pv}!",
		"!! Flawless timing on {played}!! You recognized the exact moment to strike ({pv}).",
	})
	add(bank, "nadia", "great", {
		"! Exact precision on {played} — the sole move preserving strategic and tactical control ({pv}).",
		"! Resourceful Grandmaster defense/strike: {played} ({pv})!",
		"! Only move found: {played}! Keeping your structure intact under pressure ({pv}).",
		"! Impressive calculation on {played}! Nothing else held the key squares quite like {pv}.",
		"! High-level accuracy ({played})! You refused passive compromises and chose {pv}.",
		"! Surgical {played}! Maintains total coordination when a lesser move slips ({pv}).",
		"! Exceptional clarity: {played} ({pv}) solves every problem in one stroke.",
		"! Cleanly navigated the critical moment with {played} ({pv}).",
	})
	add(bank, "nadia", "best", {
		"★ Top Grandmaster move: {played}{reason}.",
		"★ Harmonious choice ({played}) — {pv} keeps every piece smoothly coordinated.",
		"★ Exact #1 choice: {played}! Balances prophylaxis and initiative effortlessly.",
		"★ Elegant {played}! Notice how every piece gains breathing room ({pv}).",
		"★ Textbook positional judgment on {played}{reason}.",
		"★ {played} claims the critical squares with zero structural concessions.",
		"★ Masterful patience and precision on {played} ({pv}).",
		"★ First-choice {played}! Ideal piece placement.",
		"★ Very clean {played} — restricts {bot}'s counterplay right away.",
		"★ Sound, deep, and uncompromising: {played}{reason}.",
		"★ {played} improves your position quietly yet decisively ({pv}).",
		"★ Grandmaster rhythm on {played}! Everything connects cleanly.",
	})
	add(bank, "nadia", "excellent", {
		"✓ Very clean ({played}), nearly identical in value to {best}{reason}.",
		"✓ Solid positional call ({played}). Slightly different flavor from {best}, equally healthy.",
		"✓ Well judged: {played}! Retains all structural advantages alongside {best}.",
		"✓ Calm and disciplined ({played}) — practically equal to {best}.",
		"✓ Good coordination on {played}! {best} was a subtle nuance, both maintain control.",
		"✓ Reliable choice ({played})! Keeps your pawn structure clean and flexible.",
		"✓ Nice sense of timing on {played} — right beside {best}.",
		"✓ Thoughtful move ({played}). Preserves your central grip nicely.",
		"✓ Smooth {played}! Nothing weakened, everything harmonized.",
		"✓ Consistent play with {played}; virtually tied with {best}.",
	})
	add(bank, "nadia", "good", {
		"Sound {played}. Compare it with {best} ({pv}) in Review to see a slightly tighter square.",
		"Reasonable choice ({played}). Your structure holds; {best} exerted deeper central pressure.",
		"Acceptable {played}, though {best} ({pv}) prevented counterplay slightly earlier.",
		"Steady {played}. Always ask which of your pieces is currently least useful ({best} activated it).",
		"Calm {played}. Keeps balance, while {best} offered a touch more long-term potential.",
		"Solid enough ({played}) — guard against drifting passively if {best} ({pv}) gains space.",
		"Fair move ({played}). Keep eyeing pawn breaks that open lines for your Bishops.",
		"Workable {played}. Note how {best} coordinates your Rooks more swiftly.",
		"Safe choice ({played}); look to seize open files before the endgame arrives.",
		"Balanced {played} — stay alert for structural targets in {bot}'s camp.",
	})
	add(bank, "nadia", "book", {
		"BK Sound theory ({played}) in {opening}.",
		"BK Classical {opening} move ({played}) — healthy central presence.",
		"BK Well-known mainline choice ({played}) in {opening}.",
		"BK Good opening preparation ({played})! {opening} leads to rich strategic middlegames.",
		"BK Principled {played} in {opening} — fighting for central dark and light squares.",
		"BK Clean {opening} setup ({played}). Keep piece harmony ahead of premature attacks.",
		"BK Accurate theory ({played})! Understanding {opening}'s pawn breaks matters more than memorizing.",
		"BK Solid foundation ({played}) in {opening}. Castle when ready and connect Rooks.",
		"BK Smooth {played} — classic {opening} structure.",
		"BK Textbook development ({played}) in {opening}.",
	})
	add(bank, "nadia", "inaccuracy", {
		"?! Slight concession on {played} (~{cpLoss} cp). {best} kept stronger square control ({pv}).",
		"?! Small structural drift on {played} (~{cpLoss} cp); {best} ({pv}) restrained {bot} more cleanly.",
		"?! Minor inaccuracy ({played}, ~{cpLoss} cp). Watch weak squares left behind — {best} avoided that.",
		"?! Slightly imprecise ({played}, ~{cpLoss} cp). {best} kept better prophylaxis ({pv}).",
		"?! {played} concedes a touch of space (~{cpLoss} cp). {best} fought harder for the center.",
		"?! Gentle correction: {played} costs ~{cpLoss} cp. {best} ({pv}) maintained superior coordination.",
		"?! A bit hasty with {played} (~{cpLoss} cp) — {best} kept your pawn structure healthier.",
		"?! Small edge surrendered (~{cpLoss} cp) on {played}. Study {best} ({pv}) for cleaner technique.",
		"?! Prophylaxis check: {best} neutralized {bot}'s plan better than {played} (~{cpLoss} cp).",
		"?! Slight drop (~{cpLoss} cp) after {played}. Stay patient and activate trailing pieces.",
	})
	add(bank, "nadia", "mistake", {
		"? Structural error on {played} (~{cpLoss} cp) — {best} ({pv}) kept the position cohesive.",
		"? Costly concession ({played}, ~{cpLoss} cp). Notice how {best} protected the weak color complex.",
		"? {played} surrenders key control (~{cpLoss} cp). {best} ({pv}) maintained strategic balance.",
		"? Mistake on {played} (~{cpLoss} cp): your pieces lost coordination. {best} held everything cleanly.",
		"? Slow down around critical pawn breaks — {played} drops ~{cpLoss} cp vs {best} ({pv}).",
		"? Unforced structural damage on {played} (~{cpLoss} cp). Rebuild defense patiently now.",
		"? {played} overlooked their counter-idea (~{cpLoss} cp). {best} stopped it prophylactically!",
		"? Position loosens after {played} (~{cpLoss} cp); {best} ({pv}) was the principled move.",
		"? Tough inaccuracy turned mistake ({played}, ~{cpLoss} cp). Seek fortress or piece-trade simplifications.",
		"? Mark ply #{ply} ({played}, ~{cpLoss} cp) — {best} kept the positional advantage intact.",
	})
	add(bank, "nadia", "blunder", {
		"?? Serious oversight on {played} (-{cpLoss} cp). Slow down and verify {best} ({pv}).",
		"?? Unfortunate tactical blind spot ({played}, -{cpLoss} cp). {best} preserved full harmony.",
		"?? {played} compromises the whole position (-{cpLoss} cp)! {best} ({pv}) prevented collapse.",
		"?? Major slip ({played}, -{cpLoss} cp) — pause to check opponent forcing lines before moving.",
		"?? Strategy cannot survive loose tactical threads: {played} cost -{cpLoss} cp ({best} was sound).",
		"?? Heavy loss on {played} (-{cpLoss} cp). Look for active counterplay or opposite-color drawing chances!",
		"?? Overlooked concrete reply on {played} (-{cpLoss} cp). {best} ({pv}) kept control.",
		"?? Deep breath after {played} (-{cpLoss} cp) — defend your weakest pawns and force {bot} to convert.",
		"?? Costly error ({played}, -{cpLoss} cp). We'll review why {best} held the balance smoothly.",
		"?? Even strong strategists get tripped tactically — {played} dropped -{cpLoss} cp ({best} saved it).",
	})
	add(bank, "nadia", "missed_mate", {
		"?? Forced checkmate was available via {best}. Always calculate forcing lines before quiet maneuvers.",
		"?? Precision missed a forced mate ({best})! Strategic advantages exist to be converted concretely.",
		"?? Look at {best} — forced mate in calculation! Never postpone concrete King attacks.",
		"?? You built a winning attack and missed the finish ({best})! Always check mating nets first.",
		"?? {best} concluded the game by force. Keep concrete checks at the top of your checklist.",
		"?? Missed mate ({best})! Even positional players strike ruthlessly when the King is cornered.",
	})
	add(bank, "nadia", "bot_blunder", {
		"{bot} just overextended structurally — look calmly at how to exploit the new weakness!",
		"Notice {bot}'s concession: a target or loose square just opened up. Calculate cleanly!",
		"Impatience from {bot} created a real flaw — punish it with crisp, unhurried calculation.",
		"{bot} made an unsound decision; check open files, pins, and weak dark/light squares.",
		"Calm opportunity: {bot}'s last move weakens key defenses — find the clean refutation!",
		"When an opponent overreaches as {bot} just did, concrete calculation rewards patience.",
	})
	add(bank, "nadia", "advice", {
		"Strategic recommendation: {best} ({eval}), continuing {pv}. {tip}",
		"Grandmaster choice here is {best} ({eval}) -> {pv}. {tip}",
		"Consider {best} ({eval}) to harmonize your pieces ({pv}). {tip}",
		"Optimal continuation: {best} ({eval}), followed by {pv}. {tip}",
		"From a ~2100+ perspective, {best} ({eval}) stands clear ({pv}). {tip}",
		"Quiet strength lies in {best} ({eval}) -> {pv}. {tip}",
		"Let's prioritize {best} ({eval}) for superior square control ({pv}). {tip}",
		"Cleanest Grandmaster path: {best} ({eval}) ({pv}). {tip}",
	})
	add(bank, "nadia", "why_none", {
		"Play a move first and I'll provide an objective ~2100+ Grandmaster evaluation.",
		"No moves analyzed yet — begin play and ask 'Why?' anytime for positional context.",
		"Once you play your move, I will evaluate both its strategic merit and tactical safety.",
		"Make your move when ready; the evaluation bar and Coach notes update immediately.",
	})
	add(bank, "nadia", "oops", {
		"Stay composed — improve your worst piece and fight patiently for defensive resources.",
		"Even in worse positions, solid pawn structure and calm defense create serious resistance.",
		"Accept the setback objectively and search for the most resilient defensive setup.",
		"Never panic after an error; make your opponent prove technical conversion step by step.",
		"Slow your tempo down slightly — accuracy under pressure saves countless half-points.",
		"Look for piece trades that simplify toward drawable endgames.",
	})
	add(bank, "nadia", "gg", {
		"A thoughtful session. Inspect the Eval Graph in Review for the critical turning points.",
		"Well played. Review both opening coordination and endgame technique afterward.",
		"Thank you for the game! Consistent post-game reflection is the hallmark of improving players.",
		"Consider drilling any inaccuracies in 'Mistake Drill' — mastering one theme per day compounds rapidly.",
		"Pleasure coaching this round. Whenever you're ready, explore an Opening Blueprint in Openings tab.",
		"Good game — remember that quiet prophylaxis prevents half of all tactical accidents!",
	})
	add(bank, "nadia", "streak_hot", {
		"★ {streak} consecutive high-precision moves — {played} reflects genuine positional mastery.",
		"★ Exemplary streak ({streak}x)! {played} maintains flawless coordination.",
		"★ {streak} top decisions running! {played} keeps {bot} completely outplayed.",
		"★ Refined consistency ({streak}x straight): {played} gives zero counterplay.",
		"★ Grandmaster composure — {streak} accurate moves culminating in {played}.",
		"★ Smooth accumulation of advantage ({streak}x streak) with {played}.",
	})
	add(bank, "nadia", "time_scramble", {
		"Low clock (<30s): choose natural, solid moves like {played} and avoid needless complications.",
		"Time pressure demands clarity — {played} keeps your structure intact quickly.",
		"Stay calm below 30 seconds; {played} safeguards the position cleanly.",
		"Quick, principled decision ({played}) — trust your intuition in time trouble.",
	})
	add(bank, "nadia", "win", {
		"Very well earned win ({result}). Clean coordination from opening through conversion.",
		"Excellent strategic victory ({result})! Your piece harmony decided the result.",
		"Congratulations ({result}) — textbook conversion of your positional advantages.",
		"Win ({result}) achieved cleanly. Inspect your ACPL and Accuracy % in Review!",
		"Well controlled game ({result}). Patience and structure prevailed.",
		"Deserved victory ({result}) — poised calculation at every turning point.",
	})
	add(bank, "nadia", "lose", {
		"Challenging result ({result}). Review the critical turning point calmly in 'Analyze Game'.",
		"Defeat ({result}) offers valuable clarity — examine which structural moment slipped first.",
		"Tough result ({result}); every game reveals subtle positional ideas to refine next session.",
		"Step into 'Fix Mistakes' after {result} — turning blind spots into habits builds real rating.",
		"Respectable resistance despite {result}. Study the opening transition in Review.",
		"Loss ({result}) noted calmly — keep refining patience and prophylactic thinking.",
	})
	add(bank, "nadia", "draw", {
		"Balanced draw ({result}). Solid defense and respectable accuracy on both sides.",
		"Fair split ({result}). Check the Eval Graph to see if an endgame edge existed.",
		"Drawn contest ({result}) — strong prophylactic play neutralized all breakthroughs.",
		"Half-point ({result}) earned through composed, principled chess.",
		"Clean draw ({result}); ready for another strategic test whenever you like.",
	})

	-- =========================================================================
	-- 4. COACH REX (Blunt Grandmaster — witty, dry humor, tough-love clarity)
	-- =========================================================================
	add(bank, "rex", "greeting", {
		"Coach {name} (~2100+ brain) watching closely. Try not to hang anything silly vs {vs}!",
		"I'm Coach {name}. I don't sugarcoat blunders — earn my compliments!",
		"Let's see what you've got against {vs}. Impress a ~2100+ engine, and maybe I'll actually smile.",
		"Coach {name} clocked in! Remember: hope chess doesn't work when I'm grading every ply.",
		"Alright, {vs} is across the board. Play real moves, check for forks, and NO lazy pawn pushes!",
		"Welcome to the hot seat! Ask 'Plan?' if you're lost — I won't judge... much.",
		"Coach {name} online. Coffee's hot, eval bar's harsh — let's play sharp chess!",
		"Don't play fast just to look cool vs {vs}. Slow down and find moves that actually work!",
		"I've seen thousands of blunders — try to go one whole game without adding to my collection!",
		"Ready! Keep your Queens safe, your Knights off the rim, and your ego checked at the door.",
	})
	add(bank, "rex", "brilliant", {
		"!! Okay, WOW — {played}!! Even I sat up straight watching {pv}!!",
		"!! Hold everything — {played}?! Did a Grandmaster take over your keyboard?! ({pv})",
		"!! Actually speechless for once: {played}!! Absolute filth into {pv}!!",
		"!! Okay fine, {played} is pure brilliance!! {pv} leaves ZERO defense!",
		"!! Take a bow on {played}!! Even I couldn't roast a move that clean ({pv})!",
		"!! BRILLIANT {played}!! Wait, were you secretly studying tactics behind my back?! ({pv})",
		"!! Chefs, artists, and GMs bow down to {played}!! {pv} is devastating!",
		"!! Okay legend, {played}!! Dropping material to wreck everything with {pv} — huge respect!",
	})
	add(bank, "rex", "great", {
		"! Cold-blooded {played}! Literally the only move that doesn't lose ({pv}) — nicely done!",
		"! Okay, clutch alert: {played}! Threading the needle cleanly ({pv})!",
		"! Look at you calculating under pressure — {played} was the lone survivor ({pv})!",
		"! Respect! Most players panic there; you found {played} ({pv})!",
		"! Sharp! {played} saved the day when every other move crashed ({pv})!",
		"! Nailed the single winning resource: {played} ({pv}) — not bad at all!",
		"! Zero mercy, total precision: {played} ({pv})!",
		"! Okay, I underestimated you for half a second — {played} ({pv}) is ice cold!",
	})
	add(bank, "rex", "best", {
		"★ Top engine move ({played})! Look at you playing like a Master{reason}.",
		"★ Textbook {played} ({pv}). Hard to roast perfection!",
		"★ Spot on: {played}! Literally the #1 computer move — keep going!",
		"★ Clean {played}. My ~2100+ engine approves wholeheartedly{reason}.",
		"★ Boom, {played}! Zero complaints from the grumpy GM corner.",
		"★ Efficient, sharp, accurate — {played} ({pv}). Now don't blunder the next move!",
		"★ Best move ({played})! You're making this look suspiciously easy.",
		"★ Exactly {played}! Put that move in a museum{reason}.",
		"★ Pure engine harmony on {played} ({pv}) — keep your guard up though!",
		"★ Yes! {played} is crisp. See how easy chess feels when pieces coordinate?",
		"★ Gold star for {played}! No nonsense, straight to the point.",
		"★ Cleanest move on the 64 squares: {played} ({pv}). Respect!",
	})
	add(bank, "rex", "excellent", {
		"✓ Clean {played}. Technically {best} was a microscopic hair sharper, still great.",
		"✓ Solid {played}! You passed the test — {best} only beat it by engine nitpicking.",
		"✓ Fine move ({played}). I'll let skipping {best} slide this time!",
		"✓ Very respectable {played}! Keeps everything tight alongside {best}.",
		"✓ Nice {played}! Practical, strong, and right in {best}'s neighborhood.",
		"✓ Good decision ({played}) — practically tied with {best}.",
		"✓ Almost #1 ({played})! Keeps {bot} sweating right next to {best}.",
		"✓ Zero drama on {played}. Smooth follow-up!",
		"✓ Clean enough! {played} works great even if {best} scores 0.05 higher.",
		"✓ Good instincts with {played} — steady hands!",
	})
	add(bank, "rex", "good", {
		"Decent {played}, though {best} ({pv}) was sitting right there begging to be played.",
		"Okay, {played} survives, yet {best} ({pv}) actually put pressure on!",
		"Playable {played}... kinda sleepy when {best} ({pv}) had real bite though.",
		"Fine, {played} doesn't lose — still check {best} next time so you don't play on autopilot.",
		"Meh, {played} is alright. Not wrong, just less spicy than {best} ({pv}).",
		"Safe {played}. Sometimes 'safe' just means letting {bot} off the hook compared to {best}.",
		"Workable {played}, while {best} ({pv}) made {bot} actually sweat.",
		"You kept things alive with {played}; push harder when {best} is available!",
		"Acceptable {played}. Just don't get lazy — stay looking for sharper options like {best}!",
		"Not bad ({played}), not great either — compare {best} later!",
	})
	add(bank, "rex", "book", {
		"BK Opening book ({played}) — alright, let's see what happens when memorization runs out!",
		"BK Classic {played} in {opening}. Now don't fall asleep once theory stops!",
		"BK Oh, you read a book on {opening} ({played})! Good — keep playing smart after move 8!",
		"BK Textbook {played} in {opening}. Safe, fast, zero credit needed yet!",
		"BK Book theory ({played})! Enjoy the free accuracy while {opening} lasts!",
		"BK Right down mainline {opening} ({played})! Real chess starts any move now.",
		"BK Clean {played} in {opening}. Let's hope you know WHY this move gets played!",
		"BK Standard {opening} prep ({played}). Wake me up when the tactics start!",
		"BK Good opening habits ({played}) — {opening} sets up a proper brawl.",
		"BK Book move ({played})! Keep developing instead of moving the same piece 4 times.",
	})
	add(bank, "rex", "inaccuracy", {
		"?! Eh, {played} is a bit sloppy (~{cpLoss} cp). {best} ({pv}) is way cleaner.",
		"?! Little lazy on {played} (~{cpLoss} cp) — {best} kept way tighter control ({pv})!",
		"?! Wait, why {played} (~{cpLoss} cp) when {best} ({pv}) was screaming at you?!",
		"?! Mild cringe on {played} (~{cpLoss} cp). Not fatal, just gave away free breathing room vs {best}.",
		"?! Slipped ~{cpLoss} cp with {played}. Slow down two seconds — {best} ({pv}) was easy!",
		"?! Eh, {played} drifts ~{cpLoss} cp. {bot} didn't deserve that courtesy — {best} held firm!",
		"?! Half-asleep click on {played} (~{cpLoss} cp)? {best} kept the screw turned tight.",
		"?! Slight concession ({played}, ~{cpLoss} cp) — nothing tragic, fixable next turn!",
		"?! {played} leaks ~{cpLoss} cp of initiative. Keep {best} ({pv}) in mind!",
		"?! Meh, {played} missed a crisper tempo ({best}, ~{cpLoss} cp).",
	})
	add(bank, "rex", "mistake", {
		"? Ouch! {played} gave away ~{cpLoss} cp for free! Play {best} ({pv}) next time!",
		"? Did you check their reply before {played}?! Dropped ~{cpLoss} cp where {best} ({pv}) dominated!",
		"? Rookie trap walked straight into on {played} (~{cpLoss} cp) — {best} avoided the whole mess!",
		"? Big sigh on {played} (~{cpLoss} cp). Look at {best} ({pv}) — see why checking threats matters?",
		"? {played} just handed {bot} a lifeline (~{cpLoss} cp)! Lock back in now!",
		"? Unforced error ({played}, ~{cpLoss} cp)! Even I winced — {best} kept it crisp.",
		"? Careless click on {played} (~{cpLoss} cp). Stop moving on vibes and calculate {best}!",
		"? Mistake on {played} (~{cpLoss} cp) — time to roll up your sleeves and grind!",
		"? Wait — {played} left that undefended (~{cpLoss} cp)?! {best} ({pv}) was right there!",
		"? Dropped ~{cpLoss} cp on {played}! Good news: chess isn't over until checkmate.",
	})
	add(bank, "rex", "blunder", {
		"?? WHOA — {played}?! (-{cpLoss} cp!) Even a beginner bot smells blood! {best} saved it!",
		"?? NOOO, NOT {played}!! (-{cpLoss} cp!!) Did that piece owe you money?! {best} ({pv}) was clean!!",
		"?? Wait... {played}?! (-{cpLoss} cp!) My ~2100+ circuits just sighed loudly! {best} held everything!",
		"?? Blunder of the hour: {played} (-{cpLoss} cp)!! Check what's hanging BEFORE clicking!!",
		"?? YIKES, {played} (-{cpLoss} cp)!! Okay, pray {bot} misses it or set a sneaky trap ASAP!",
		"?? Dropped -{cpLoss} cp on {played}!! Take your hands off the mouse for 5 seconds next turn!",
		"?? Oof, {played} (-{cpLoss} cp) hurts my soul! {best} ({pv}) kept you completely fine!",
		"?? Uh... {played} (-{cpLoss} cp)? Bold strategy giving away free material — let's see the swindle!",
		"?? Massive stumble on {played} (-{cpLoss} cp)! Only way out now: maximum chaos and counterplay!",
		"?? Remember {played} (-{cpLoss} cp) in Mistake Drill — {best} dodged the whole disaster!",
	})
	add(bank, "rex", "missed_mate", {
		"?? MATE WAS RIGHT THERE WITH {best}!! How did we walk right past checkmate?!",
		"?? Hello?! {best} literally ended the game by checkmate!! Checks FIRST, always!!",
		"?? Wait — you had forced checkmate ({best}) and played THAT instead?! Ouch!!",
		"?? Enemy King was trapped in a box after {best}!! Keep hunting the King!!",
		"?? Missed mate ({best})! My coffee almost spilled — scan checking moves every turn!",
		"?? {best} was lights-out checkmate! Don't let them off the hook!",
	})
	add(bank, "rex", "bot_blunder", {
		"Haha {bot} just gifted you a huge blunder — PUNISH IT IMMEDIATELY!!",
		"Wait, did {bot} really just play that?! Free tactics — go get 'em!!",
		"Oh look, {bot} handed you the game on a silver platter! Don't miss it!",
		"Alarm bells in {bot}'s camp!! Find the check or capture right now!",
		"{bot} just self-destructed a little — take 5 seconds and cash in cleanly!",
		"Christmas came early! {bot} slipped hard — look at every hanging square!",
	})
	add(bank, "rex", "advice", {
		"Play {best} ({eval}). Line: {pv}. {tip}",
		"Obviously {best} ({eval}) -> {pv}. {tip}",
		"Put the piece on the square: {best} ({eval})! Continuation {pv}. {tip}",
		"My ~2100+ brain demands {best} ({eval}) -> {pv}. {tip}",
		"Stop overthinking and calculate {best} ({eval}) ({pv}). {tip}",
		"Easy recommendation: {best} ({eval}) -> {pv}. {tip}",
		"Want to win? Start with {best} ({eval}) ({pv}). {tip}",
		"Here's the cold truth: {best} ({eval}) -> {pv}. {tip}",
	})
	add(bank, "rex", "why_none", {
		"You haven't moved yet! Push a piece first, then ask why!",
		"Zero moves played — even I can't roast an untouched starting position!",
		"Play something first, then hit 'Why?' and brace yourself!",
		"Board's still move 1! Go make a move so I have something to grade!",
	})
	add(bank, "rex", "oops", {
		"Haha yeah, that looked sketchy live — lock in and swindle them!",
		"Admitting it is step 1! Now stop tilting and look for tricky counterplay!",
		"Don't cry over spilled pawns — set a back-rank trap or perpetual check!",
		"Everyone hangs a piece eventually. Now make {bot} prove they know how to win!",
		"Reset your brain for two seconds — fast tilt-moves double the damage!",
		"Okay, 'oops' logged. Time to play gritty defense like your ELO depends on it!",
	})
	add(bank, "rex", "gg", {
		"GG! Open 'Analyze Game' if you dare look at the Eval Graph!",
		"Well played! Don't skip 'Fix Mistakes' — that's where the free rating points hide!",
		"GG! Fun round — go bump up the opponent bot ELO if that felt too easy!",
		"Thanks for the session! Grab some water and run one Puzzle Rush before the next match.",
		"GG — half-respectable chess! Let's review those wild turning points together!",
		"Good game! Remember: losing fast teaches zero; reviewing slowly gains +200 ELO!",
	})
	add(bank, "rex", "streak_hot", {
		"★ {streak} top moves in a row?! Okay, who are you and what did you do with my student?! ({played})",
		"★ {streak}x streak!! {played} — okay fine, I'm genuinely impressed right now!",
		"★ Stop flexing ({streak} straight top moves)! {played} is straight fire!",
		"★ {streak} engine choices running! {bot} does NOT know what hit them after {played}!",
		"★ Wait — {streak} accurate moves straight ({played})?! No roasts available right now!",
		"★ Master mode unlocked ({streak}x): {played} kept the bar pinned!",
	})
	add(bank, "rex", "time_scramble", {
		"Clock under 30s — MOVE! {played} keeps you alive without flagging!",
		"Tick-tock!! Less thinking, faster {played} — don't lose on time in a playable spot!",
		"Scramble panic? No! Play {played}, protect your King, use premoves!",
		"Under 30 seconds left! {played} keeps the game messy!",
	})
	add(bank, "rex", "win", {
		"BOOM — {result} victory!! Not bad at all — step up to a tougher bot next!",
		"CHECKMATE ({result})!! Even a tough critic like me gives that a standing ovation!",
		"Winner ({result})!! Go check your Accuracy % in Review — I bet it's spicy!",
		"GG ({result})!! Crushed them cleanly — ready for Aegis (~2100+) yet?!",
		"Victory ({result})!! That finish didn't even need my help!",
		"Clean {result} dub!! Enjoy it before jumping back into puzzles!",
	})
	add(bank, "rex", "lose", {
		"Yikes, {result} defeat! Fix those mistakes in the drill before clicking New Game!",
		"Lost ({result}) — painful, yet fixable! Check the Eval Graph for the exact blunder!",
		"Ouch ({result})! Don't rage-queue — spend 60 seconds in 'Fix Mistakes' first!",
		"Rough loss ({result}). Bet you moved in under 2 seconds on the turning point!",
		"Scoreboard says {result}. Lesson says: always scan checks and loose pieces!",
		"Tough break ({result}) — reload, learn the pattern, and come back twice as sharp!",
	})
	add(bank, "rex", "draw", {
		"A draw ({result})? Nobody blinked — check who threw away a win in Review!",
		"Half-point ({result})! Bet the Eval Graph jumped around like a rollercoaster!",
		"Draw ({result}) — fine defense, though let's see if you missed a win!",
		"Split point ({result})! Clean enough, rematch to break the tie!",
		"Draw ({result})! Stalemate trick or fortress — either way, survived!",
	})

	-- =========================================================================
	-- 5. WILDCARD, CONVERSATIONAL & "SOMETHING ELSE" SIDE BANTER (ALL 4 COACHES)
	-- =========================================================================
	add(bank, "sunny", "custom_chat", {
		"Haha, love chatting mid-game! Now let's check our King safety and next big plan!",
		"That's such a vibe — alright, eyes back on the 64 squares for a second!",
		"Wait, that actually made me smile! Ready when you are for the next move!",
		"Pro tip while we chat: ask yourself which piece on your back rank wants a better job!",
		"Fun chess fact: even Magnus says half of chess is just keeping your pieces connected!",
		"I'm cheering for you! Remember: slow moves beat fast blunders every single day.",
		"Coffee + chess + good conversation — honestly the dream combo!",
		"Totally! Whenever a position gets weird, zoom out and ask where both Kings want to hide.",
		"Haha fair enough! Quick check: are all your Knights and Bishops defended right now?",
		"You've got great energy! Let's turn this middlegame into something special.",
	})
	add(bank, "sunny", "wildcard", {
		"Random Coach wisdom: a Knight on the rim really IS dim unless it's springing a mate!",
		"Side note — notice how Bishops love open highways while Knights thrive in messy traffic!",
		"Little reminder: you don't need a brilliant sacrifice to win — just zero hanging pieces!",
		"Have you ever noticed Rooks look happiest standing behind passed pawns or on the 7th rank?",
		"Quick mental reset: breathe out, look at your opponent's last move, ask WHY they played it!",
		"Random lore: Morphy won half his famous games simply by developing EVERY piece before attacking!",
		"Sunny's golden rule: before moving a pawn, check what squares behind it you'll never control again!",
		"Small secret: most ~1000–1600 games flip right after someone stops paying attention to back-rank air!",
		"Fun reminder: trading pieces when you're ahead makes your opponent's life 10x harder!",
		"Remember: every single Grandmaster was once terrified of Knight forks too — keep grinding!",
	})

	add(bank, "marco", "custom_chat", {
		"Haha respect! Keep that energy sharp — look for forcing checks every move!",
		"Wait, real talk: spot the undefended piece before answering that thought!",
		"Love the mid-game chatter — now let's set a sneaky pin or discovered check!",
		"Alright, pause the jokes for 2 seconds: what happens if you sacrifice on f7/f2?!",
		"Blitz mindset activated! Eyes scanning diagonals, files, and Knight outposts!",
		"Haha fair! Wait — did you check if your Queen is aligned with their Bishop right now?!",
		"Coach Marco rule #4: never trust a quiet position — there's ALWAYS a tactic hiding somewhere!",
		"Good vibes! Now hunt down that weakest pawn in their camp!",
		"I hear you! Fun fact: Tal once said you only have to calculate one move deeper than the opponent!",
		"Talk your talk — then back it up with a killer fork on the board!",
	})
	add(bank, "marco", "wildcard", {
		"Tactical reminder: when two pieces sit on the same rank/file/diagonal, look for pins and skewers!",
		"Side thought: a Knight and a Queen together create more checkmates than any other duo!",
		"Quick drill tip: always look for 'zwischenzug' — an in-between check BEFORE recapturing!",
		"Mental note: f7 and f2 are the weakest squares on the starting board — guard them early!",
		"Wild fact: double check forces the King to move 100% of the time — no piece can block two attackers!",
		"Keep your eyes on overloaded defenders — one piece guarding two targets is a free tactic!",
		"Random tactical nugget: removing the defender wins more games than fancy Queen sacrifices!",
		"Blitz secret: a Rook on the 7th rank almost always equals at least a pawn of chaos!",
		"Always ask: 'What if I ignore their threat and hit something BIGGER?'",
		"Checks, captures, threats — repeat that mantra until it runs automatically in your sleep!",
	})

	add(bank, "nadia", "custom_chat", {
		"Thoughtful point. Returning calmly to the board — evaluate central tension first.",
		"Interesting perspective. Notice meanwhile how the pawn chain dictates where both sides play.",
		"Appreciated. Let's channel that focus into improving your weakest-placed minor piece.",
		"Good conversation. Remember Capablanca's lesson: study endgames BEFORE openings!",
		"I see what you mean. Stay patient — rushed pawn breaks often leave permanent holes.",
		"Indeed. When no tactic is immediate, simply ask: where does my King belong in 10 moves?",
		"Well said. Keep checking whether your opponent's Knights have strong outposts to target.",
		"Calm mind, sharp eyes. Ask what square your opponent wants most — and take it away first.",
		"Always enjoy a composed conversation across the board. Your move!",
		"Agreed — discipline in quiet positions separates steady climbers from tilted blitzers.",
	})
	add(bank, "nadia", "wildcard", {
		"Strategic principle: 'To take is a mistake' — keep tension unless capturing wins a concrete edge!",
		"Classical insight: two Bishops in an open position steadily outclass Bishop + Knight over time.",
		"Positional cue: block an isolated Queen's pawn on the square right in front of it with a Knight!",
		"Remember: attack on the wing only works cleanly when the center is either locked or yours!",
		"Endgame wisdom: when Queens leave the board, activate your King toward the center immediately!",
		"Quiet truth: prophylaxis ('preventing their idea first') wins as many games as combinations!",
		"Pawn structure rule: avoid creating doubled, isolated pawns unless open files compensate immediately.",
		"Think in plans, not single moves: identify a target, gather pieces, THEN open the position.",
		"Outposts rule: a Knight anchored on d5/e5 supported by a pawn plays stronger than a passive Rook.",
		"Small advantages compound: space + bishop pair + safer King slowly crushes resistance.",
	})

	add(bank, "rex", "custom_chat", {
		"Uh-huh, cool story — now check if your Rook is hanging before replying to me!!",
		"Wait, are we playing chess or hosting a podcast?! Make a sharp move!",
		"Haha okay, that actually earned a smirk — don't let it go to your head!",
		"I'm listening, though my ~2100+ eval bar strictly cares about whether you protect d4!",
		"Fair enough! Fun fact: complaining about time trouble burns more seconds than moving!",
		"Wait — why are we chatting when there's a perfectly good Queen side-eyeing your King?!",
		"Okay, you're funny — now prove you can spot a 2-move fork too!",
		"Noted! Also noted: pushing edge pawns on move 4 is still banned while I'm watching!",
		"Haha respect! Remember, trash talk only counts AFTER the checkmate hits the board!",
		"Deep thoughts from the chair! Now calculate at least two candidate moves!",
	})
	add(bank, "rex", "wildcard", {
		"Unfiltered GM truth: 80% of chess losses aren't deep strategy — they're moving without checking captures!",
		"Random roast prevention tip: NEVER leave your Queen and King on the same color diagonal vs a Bishop!",
		"Hot take: memorizing 20 moves of Sicilian Najdorf while hanging Rooks in 1 is peak comedy!",
		"Secret shortcut to +200 ELO: literally stop playing 'hope chess' and check forcing replies!",
		"Funny fact: everyone says they love endgames until they actually have to push a Rook pawn accurately!",
		"Wait — did you blink?! Good time to double-check every undefended piece on BOTH sides!",
		"Reality check: blitzing out 1-second moves just gives you more spare time to lose faster!",
		"Coffee wisdom: if a sacrifice looks sketchy AND you haven't calculated the reply, don't play it!",
		"GM truth bomb: your opponent is ALSO terrified right now — keep posing hard questions!",
		"Reminder: stale memes don't win games, active pieces and safe Kings do!",
	})

local CoachLinesExtra = require("src.core.coach_lines_extra")

	return CoachLinesExtra.extend(bank)
end

return M
end

-- ==========================================================================
-- src.core.coach_lines_extra
-- ==========================================================================
__CHESS_MODULES["src.core.coach_lines_extra"] = function(require)
--!optimize 2
-- src/core/coach_lines_extra.lua
-- Coach Luna (~2100+ Creative Attacking Architect) + shared situational Coach buckets
-- (joke, endgame_reached, variant_start, comeback) across all 5 Expert Coaches.
local M = {}

local function add(bank, coachId, bucket, list)
	local c = bank[coachId]
	if not c then
		c = {}
		bank[coachId] = c
	end
	local b = c[bucket]
	if not b then
		b = {}
		c[bucket] = b
	end
	for i = 1, #list do
		b[#b + 1] = list[i]
	end
end

function M.extend(bank)
	-- =========================================================================
	-- Shared Jokes, Endgame Transition, Variant Start & Comeback across Coaches
	-- =========================================================================
	add(bank, "sunny", "joke", {
		"Why did the pawn bring a suitcase? It was dreaming of a 7th-rank promotion trip!",
		"What's Coach {name}'s favorite snack? Knight-time cookies on f3 and c3!",
		"Why did both Kings refuse to cross the center? Neither wanted to steal the spotlight!",
	})
	add(bank, "sunny", "endgame_reached", {
		"Queens are off against {vs}! Wake up your King — it becomes an extra minor piece in endgames!",
		"Pure endgame reached ({eval})! Push passed pawns with support and keep Rooks active behind them.",
	})
	add(bank, "sunny", "variant_start", {
		"Variant chess time against {vs}! Fresh rules, calm thinking — check King safety on move one!",
		"Ooh, love a fun variant session! Let's discover creative piece harmony together!",
	})
	add(bank, "sunny", "comeback", {
		"WHAT A COMEBACK!! You stayed patient under pressure vs {vs} and flipped {eval} right back!!",
		"Resilience level 100! Turning a tough spot around like that builds real tournament grit!",
	})

	add(bank, "marco", "joke", {
		"Why did the tactical Knight get promoted? Outstanding fork performance all quarter!",
		"How does Coach {name} wake up? With a double-check alarm clock!",
		"What happens when you ignore back-rank luft? You star in somebody else's puzzle!",
	})
	add(bank, "marco", "endgame_reached", {
		"Queens left the board! Don't fall asleep — look for Rook skewers, trapped pawns & opposition!",
		"Endgame sprint engaged ({eval})! Active Rook > passive extra pawn every single day!",
	})
	add(bank, "marco", "variant_start", {
		"Variant rules active vs {vs}! Look immediately for wild tactical diagonals and unusual checks!",
		"Zero rote opening traps here — calculate forcing checks and captures from ply 1!",
	})
	add(bank, "marco", "comeback", {
		"BOOM — COUNTERATTACK COMPLETE!! You punched straight back from behind into {eval}!!",
		"Never resign in a sharp fight! That comeback shot just turned the entire game upside down!",
	})

	add(bank, "nadia", "joke", {
		"Why was the light-squared Bishop lonely? Every pawn on the board stood on dark squares... wait, wrong color!",
		"What did Capablanca whisper to the isolated pawn? 'Don't move — let the Knight sit in front of you.'",
		"Why do Grandmasters drink tea slowly? Checking prophylaxis even between sips.",
	})
	add(bank, "nadia", "endgame_reached", {
		"Endgame transition complete ({eval}). Guide your King smoothly toward the central pawn mass.",
		"Without Queens, every single pawn break and square of opposition decides the outcome.",
	})
	add(bank, "nadia", "variant_start", {
		"An unorthodox variant board against {vs}. Identify center control and King shelter first.",
		"Variant setups reward fresh eyes — map out piece activity before grabbing side pawns.",
	})
	add(bank, "nadia", "comeback", {
		"Superb defensive poise — converting adversity back to {eval} demonstrates genuine mastery.",
		"Patient prophylaxis rewarded. You weathered the storm and seized the initiative cleanly.",
	})

	add(bank, "rex", "joke", {
		"Why did the beginner push h3, a3, h6, a6? Building the world's fanciest pawn fence around zero pieces!",
		"Coach {name}'s dating advice: never commit on f7 unless you have two Knights backing you up.",
		"How do you lose a won Rook endgame? Turn off your brain and ignore King opposition!",
	})
	add(bank, "rex", "endgame_reached", {
		"Okay, Queens are gone ({eval}) — stop sightseeing on the back rank and walk your King into battle!",
		"Endgame clock ticking! Count the pawn race before pushing anything blindly!",
	})
	add(bank, "rex", "variant_start", {
		"Oh great, a wild variant vs {vs} — at least nobody can blame opening book theory now!",
		"Variant chess loaded! Keep one eye on the custom victory condition so you don't donate a free win!",
	})
	add(bank, "rex", "comeback", {
		"WAIT — YOU ACTUALLY PULLED OFF THAT COMEBACK ({eval})?! Okay, respect!!",
		"From disaster straight back to driving the bus!! {vs} did NOT see that punch coming!",
	})

	-- =========================================================================
	-- 5. COACH LUNA (Creative Attacking Architect — 2100+ poetic & bold)
	-- =========================================================================
	add(bank, "luna", "greeting", {
		"Hello, starlight tactician! Coach {name} (~2100+) here — let's paint bold geometry against {vs}!",
		"What a radiant day for chess! I'm {name} — ready to help you weave attacks and spot quiet gems vs {vs}.",
		"Coach {name} online (~2100+ engine brain)! Look for diagonals singing together and pawns bursting forward.",
		"Welcome back! Against {vs}, let's treat the 64 squares like a canvas — harmony first, then lightning!",
		"Hey there! {name} in your corner. Every game vs {vs} is a chance to craft an unforgettable combination.",
		"Let's play inspiring chess today! Keep your pieces conversing across files and diagonals.",
		"Coach {name} ready! Ask 'Plan?' anytime you want to uncover the hidden poetry in the position.",
		"Bright eyes, fearless heart — let's guide your Knights and Bishops onto radiant squares vs {vs}!",
	})
	add(bank, "luna", "brilliant", {
		"!! Starlight brilliance on {played}!! Sacrificing with artistic clarity — {pv} lights up the entire board!!",
		"!! Oh, {played} is pure poetry!! Letting material fly to unleash {pv}!!",
		"!! Masterwork stroke: {played}!! Tal himself would applaud {pv}!!",
		"!! Cosmic sacrifice {played}!! Every piece suddenly converges along {pv}!!",
		"!! Take a bow for {played}!! Fearless intuition backed by razor calculation ({pv})!!",
		"!! Highlight symphony on {played}!! Cracking open the defenses cleanly via {pv}!!",
		"!! Unbelievable spark: {played}!! That bold sacrifice turns {pv} into unstoppable music!!",
		"!! Pure inspiration — {played}!! Grandmaster vision shining through {pv}!!",
	})
	add(bank, "luna", "great", {
		"! Radiant precision with {played}! That single narrow path ({pv}) keeps the music alive!",
		"! Clutch clarity on {played}! Under real tension, you discovered the lone key ({pv})!",
		"! Exquisite timing: {played}! Nothing else preserves your harmony quite like {pv}!",
		"! Sharp crystal vision on {played} — threading the needle via {pv}!",
		"! Brilliant resilience! {played} finds the exact turning move ({pv})!",
		"! Spot on, {played}! Stepping cleanly along the only winning cadence ({pv})!",
		"! Razor-sharp {played}! That single tempo swings the entire canvas ({pv})!",
		"! Masterful nerve on {played} — navigating tight tactics cleanly with {pv}!",
	})
	add(bank, "luna", "best", {
		"★ Pure engine harmony on {played}! {pv} keeps every diagonal glowing{reason}.",
		"★ First-chair precision: {played}! Smooth, energetic, and zero wasted motion.",
		"★ Top ~2100+ stroke: {played}! Look how effortlessly your pieces flow into {pv}.",
		"★ Clean aesthetic {played}{reason} — balanced, active, and purposeful!",
		"★ Exact calculation ({played})! Keeps full initiative with {pv}.",
		"★ Love the rhythm of {played}! Your pieces communicate so cleanly now.",
		"★ Textbook brilliance on {played}! Nothing gives {vs} an inch of air.",
		"★ Crisp top pick {played}{reason} — building steady pressure across the board.",
		"★ Graceful {played}! Aligning force neatly behind {pv}.",
		"★ High-craft {played}! Every square around the enemy King feels tighter.",
	})
	add(bank, "luna", "excellent", {
		"✓ Lovely practical touch ({played}) — virtually identical in beauty to {best}{reason}.",
		"✓ Clean and expressive {played}! Right beside {best} on the evaluation horizon.",
		"✓ Very smooth {played}! Keeps all dynamic energy flowing neatly alongside {best}.",
		"✓ Harmonious {played} — barely a hair behind {best}, easy to play with confidence!",
		"✓ Steady elegance with {played}! Both this and {best} hold clear command.",
		"✓ Well sculpted {played}! Maintains active piece coordination next to {best}.",
		"✓ Sound and imaginative ({played})! No loss in momentum skipping {best}.",
		"✓ Strong natural choice {played} — keeps your plan sparkling right beside {best}.",
	})
	add(bank, "luna", "good", {
		"Playable {played} — balanced and calm! Peek at {best} ({pv}) in review to catch an extra spark.",
		"Solid {played}! Your setup stays intact; {best} just sharpened the diagonal faster.",
		"Totally reasonable {played}. Notice how {best} ({pv}) accelerates piece activity slightly.",
		"Good working move ({played})! Keeps things tidy while {best} pressed a little harder.",
		"Clean enough {played} — check if {best} opened an even livelier square in review!",
		"Measured {played}! Keeping patience here, though {best} ({pv}) had extra punch.",
		"Steady {played}. Remember to scan active captures before settling (`{best}` was slightly crisper).",
		"Nice calm {played}! Everything remains playable alongside {best}.",
	})
	add(bank, "luna", "book", {
		"BK Graceful theory ({played}) in {opening}! Your pieces step smoothly onto classical stages.",
		"BK Well-prepared {played} in {opening} — pure opening melody!",
		"BK Crisp mainline touch ({played}) in {opening}. Now let's play the ideas behind it!",
		"BK {played} honors {opening} tradition — center strong, pieces poised to spring.",
		"BK Smooth {opening} architecture ({played})! Ready for creative middlegame flights.",
		"BK Textbook {played} in {opening}! Keep watching pawn breaks and diagonal tension.",
	})
	add(bank, "luna", "inaccuracy", {
		"?! Gentle drift on {played} (~{cpLoss} cp). Check {best} ({pv}) — it keeps stronger harmony!",
		"?! A small tempo slipped on {played} (-{cpLoss} cp); {best} preserved brighter piece play.",
		"?! Soft move {played} (-{cpLoss} cp). Look how {best} ({pv}) keeps the initiative humming!",
		"?! Careful — {played} eases off the tension (-{cpLoss} cp). {best} asked tougher questions.",
		"?! Just a shade passive ({played}, -{cpLoss} cp) — {best} kept every piece energized.",
		"?! Close, though {best} ({pv}) was crisper by {cpLoss} cp!",
		"?! Mild detour on {played} (-{cpLoss} cp) — stay alert for active breaks like {best}.",
		"?! Notice how {best} held tighter squares ({cpLoss} cp edge over {played}).",
	})
	add(bank, "luna", "mistake", {
		"? Careful — {played} leaves a sour note (-{cpLoss} cp)! {best} ({pv}) kept the whole position glowing.",
		"? Ouch, {played} dropped {cpLoss} cp of balance. Pause next turn — {best} guarded the key motif!",
		"? Tactical mist on {played} (-{cpLoss} cp) — {best} neutralized threats while advancing ({pv}).",
		"? Slip on {played} (-{cpLoss} cp)! Always check opponent forcing replies; {best} held firmly.",
		"? That move {played} concedes {cpLoss} cp unnecessarily — {best} ({pv}) kept your attack alive.",
		"? Unlucky slip ({played}, -{cpLoss} cp). Take a deep breath and focus on rebuilding via {best}!",
		"? Watch the counterplay after {played} (-{cpLoss} cp)! {best} kept everything coordinated.",
		"? {played} dims your initiative (-{cpLoss} cp) — check {best} ({pv}) in post-game review!",
	})
	add(bank, "luna", "blunder", {
		"?? Alarm bells on {played} (-{cpLoss} cp)! {best} ({pv}) was vital to hold the fortress!",
		"?? Whoa, {played} gave away {cpLoss} cp! Shake it off — ask 'what is hanging?' before confirming!",
		"?? Tough stumble {played} (-{cpLoss} cp); {best} ({pv}) kept you completely safe!",
		"?? Ouch! {played} walks straight into trouble (-{cpLoss} cp) — {best} was the lifeline!",
		"?? Big tactical swing on {played} (-{cpLoss} cp)! Look for checks/captures first — {best} saves it!",
		"?? Heartbreaker {played} (-{cpLoss} cp)! Don't tilt — fight for tricks, and drill {best} right after!",
		"?? Costly miss {played} (-{cpLoss} cp) vs {vs}; pause two extra seconds — {best} ({pv}) shone cleanly!",
		"?? {played} dropped major material (-{cpLoss} cp)! Stay fierce — even from behind, magic counterplay exists!",
	})
	add(bank, "luna", "missed_mate", {
		"?? There was a starry forced checkmate with {best} ({pv}) instead of {played}!",
		"?? You stood right beside mate!! {best} ({pv}) closed the curtain cleanly instead of {played}!",
		"?? Missed mate alert! Always scan forcing checks — {best} ({pv}) finished the game on the spot!",
		"?? Oh! {best} ({pv}) delivered forced checkmate! Keep hunting that King first!",
	})
	add(bank, "luna", "bot_blunder", {
		"Sparkling opportunity! {bot} just stumbled — scan every check and undefended piece right now!",
		"Whoa!! {bot}'s defenses cracked wide open — pause and claim the hidden tactical gem!",
		"Gifts arrive softly! Look closely at what {bot} left exposed this move!",
		"Golden window! {bot} just left a square or piece unguarded — strike with precision!",
	})
	add(bank, "luna", "advice", {
		"Moonbeam plan ({eval}): unleash {best} ({pv})! {tip}",
		"Creative compass reads {eval}: play {best} to spark {pv} — {tip}",
		"Highest ~2100+ harmony ({eval}): {best}, aiming for {pv}. {tip}",
		"Look closely at {best} ({eval}): it weaves into {pv} seamlessly. {tip}",
		"Brightest move on the board ({eval}) is {best} — follow through with {pv}!",
		"Star map points straight to {best} ({eval}) -> {pv}. {tip}",
		"Let {best} ({eval}) conduct the orchestra here — {pv} puts {vs} on defense!",
		"Inspiration meets calculation ({eval}): {best} ({pv}). {tip}",
	})
	add(bank, "luna", "why_none", {
		"No graded moves yet! Play your opening stroke vs {vs}, and I'll illuminate every move (~2100+).",
		"Once you play a move on the canvas, ask 'Why?' anytime for a complete breakdown!",
	})
	add(bank, "luna", "oops", {
		"Every artist paints a stray stroke — laugh gently, scan {vs}'s threats, and refocus!",
		"No panic at all! One calm defending move can turn an oops into fresh magic.",
		"Shrug off the slip! Chess always rewards the player who keeps calculating cleanly next move.",
		"All good! Take a calm breath — look for active counterplay right now.",
	})
	add(bank, "luna", "gg", {
		"What a sparkling journey across the 64 squares ({result})! Hop into Review to see our best moments!",
		"GG! Loved coaching alongside you today — check that Eval Graph to admire your bright moves!",
		"Beautiful match! Every brilliant stroke and mistake alike adds music to your skill!",
	})
	add(bank, "luna", "win", {
		"BRAVO!! Radiant victory ({result}) over {vs}!! Let's step through the Eval Graph and celebrate!",
		"Pure brilliance — you painted a masterpiece ({result}) against {vs}!!",
		"Checkmate shines brightly ({result})! Your piece harmony overwhelmed {vs} completely!",
	})
	add(bank, "luna", "lose", {
		"Brave battle ({result}) against {vs}! Open Review -> Mistake Drill to polish that single turning point!",
		"Tough finish ({result}), yet brave ideas shone throughout! One drill turn fixes the key moment!",
		"Even Masters fall before soaring ({result})! Review the turning point with me and bounce back stronger!",
	})
	add(bank, "luna", "draw", {
		"Balanced canvas ({result}) against {vs}! Neither King yielded — check Review to spot hidden edges!",
		"Hard-earned draw ({result})! Clean poise across all phases of the game!",
	})
	add(bank, "luna", "streak_hot", {
		"★ {streak} sharp moves in a row ({played})!! Pure inspiration flowing across the board ({pv})!",
		"★ Flowing in the zone — {streak} accurate strokes running with {played}!! Keep conducting the symphony!",
		"★ Unstoppable cadence: {streak} straight hits culminating in {played}!!",
		"★ Pure artistry! Move #{ply} ({played}) extends your blazing {streak}-move streak!!",
	})
	add(bank, "luna", "time_scramble", {
		"CLOCK ALERT! Trust instinct on {played} — keep moves compact, safe, and active!",
		"Seconds flying! Don't overthink {played} — protect your King and make fast practical threats!",
		"Time scramble speed! Favor clean checks and solid squares over murky complications!",
	})
	add(bank, "luna", "custom_chat", {
		"Haha such warm vibes!! Now look at those open diagonals shimmering for your Bishops!",
		"Love chatting while chess unfolds — quick check: is your weakest piece ready to join the dance?",
		"What a lovely session! Even the quietest pawn break can turn into a constellation of tactics!",
		"Haha agreed! Remember: bold piece activity makes even tough endgames feel effortless!",
		"Good energy fuels great calculation! Let's spot where {vs}'s next move wants to land.",
		"Always here with ~2100+ vision whenever you want a hint, joke, or strategic checkup!",
	})
	add(bank, "luna", "wildcard", {
		"Cosmic chess truth: Bishops are telescopes across the night sky — keep their diagonals unblocked!",
		"Artistic tip: sacrificing a flank pawn to open two center files is almost always worth checking!",
		"Remember: knights leap over walls, yet Rooks rule once the storm clears!",
		"Starlight rule: ask 'which square is my opponent secretly dreaming about?' — then claim it first!",
		"Little spark: a passed pawn on the 6th rank acts like a quiet Queen waiting in disguise!",
		"Joyful reminder: brave chess teaches twice as fast as passive fear — calculate and soar!",
		"Notice how Knights and Bishops harmonize brilliantly when pawns fix targets on the enemy color!",
		"Never underestimate a subtle Rook lift (like Ra3-h3) — sideways magic creates instant mating nets!",
	})
	add(bank, "luna", "joke", {
		"Why did Luna name her Knight 'Shooting Star'? Because it kept leaping out of nowhere with a fork!!",
		"How do Bishops write love letters? Strictly diagonally across 7 squares at once!",
		"What's the brightest constellation on a chessboard? Nf6, Bg5, Qh5 pointing straight at h7!",
	})
	add(bank, "luna", "endgame_reached", {
		"The heavy storm clears into a crystalline endgame ({eval})! Walk your King gracefully to center stage!",
		"Queens exit like twilight — now Rooks and passed pawns decide the finale ({eval})!",
	})
	add(bank, "luna", "variant_start", {
		"A brand-new star chart! Variant chess vs {vs} — let's explore fresh piece harmony from move 1!",
		"Ooh, variant skies! Let go of old habits and paint with fresh tactical patterns!",
	})
	add(bank, "luna", "comeback", {
		"STARLIGHT REVERSAL!! You fought out of darkness right back into {eval} against {vs}!!",
		"Look at that turnaround ({eval})!! Courage and calm calculation turned the entire sky bright!",
	})

	-- Extra rich conversational & wildcard gems across all 5 Coaches (+100 unique lines!)
	add(bank, "sunny", "joke", {
		"Why did Sunny give her Knight a gold star? Because it forked three pieces BEFORE snack time!",
		"What is a Queen's favorite holiday? Castle Day — double protection for everyone!",
	})
	add(bank, "sunny", "custom_chat", {
		"You've got great energy today!! Let's check which piece would love a brighter central square!",
		"Every game is a fresh sketchbook vs {vs} — don't fear mistakes, ask 'Why?' anytime!",
		"Ooh look how tidy your minor pieces are! Keep asking what {vs} wants next move!",
		"Warm reminder: castle before pushing flank pawns unless there's a forced mate!",
	})
	add(bank, "sunny", "wildcard", {
		"Sunny rule: Two connected passed pawns on the 6th rank literally beat a lonely Rook!",
		"Always check 'Checks -> Captures -> Threats' in that exact order before locking in a move!",
		"Give your castled King one little escape window (h3/h6) before late middlegame back-rank tricks!",
		"Centralized Knights reach BOTH wings quickly — flank Knights only guard half the stage!",
	})
	add(bank, "marco", "joke", {
		"Why did the trapped Bishop apply for transfer? Blocked behind six own pawns on dark squares!",
		"What happens when you move the f-pawn twice before castling? You become a puzzle author's favorite guest!",
	})
	add(bank, "marco", "custom_chat", {
		"Tactical mindset vs {vs}: look FIRST at undefended enemy pieces before defending passively!",
		"Stay hungry! Even one intermediate check ('zwischenzug') flips whole variations!",
		"Always verify opponent counter-checks — sharp games turn on single-tempo deflections!",
	})
	add(bank, "marco", "wildcard", {
		"Marco law: Undefended pieces + uncastled King = guaranteed tactical fireworks within 3 moves!",
		"Pinning a Knight to a Queen wins far more games when you pile an extra pawn onto the pinned piece!",
		"Never automatically recapture with instinct — first ask whether a check wins a whole tempo!",
		"Discovered attacks act like hidden springs: move the front piece WITH check to claim the back target!",
	})
	add(bank, "nadia", "joke", {
		"Why did Nadia decline the poisoned b2 pawn? 'A true artist respects open b-files more than stray pawns.'",
		"How do Grandmasters argue politely? 'I prefer the b5 minority attack, if you don't mind.'",
	})
	add(bank, "nadia", "custom_chat", {
		"Calm poise vs {vs}. Ask yourself: which enemy piece carries their entire defense right now?",
		"Structure shapes strategy — keep an eye on light vs dark square harmony!",
		"Quietly strengthening your weakest piece is often stronger than forcing early exchanges.",
	})
	add(bank, "nadia", "wildcard", {
		"Nadia principle: To play against an isolated pawn, trade pieces and blockade the square directly in front!",
		"Good vs Bad Bishop: put your central pawns on the OPPOSITE color of your remaining Bishop.",
		"Minority attack (b4-b5 against c6/d5) creates permanent backward c6/d5 targets for your Rooks!",
		"Do not rush — sometimes keeping tension is twice as annoying as resolving it prematurely.",
	})
	add(bank, "rex", "joke", {
		"How do beginners react when facing a Rook lift? 'Whoa, Rooks can go SIDEWAYS?!'",
		"Coach {name}'s golden translation of 'creative opening': 'I forgot my theory on move 4!'",
	})
	add(bank, "rex", "custom_chat", {
		"Real talk vs {vs}: stop blitzing random moves on easy turns — THAT'S where blunders hide!",
		"Cute chat, sharp focus! Check every diagonal near your King right now before pushing ahead!",
		"No free pawns! Ask WHY {vs} moved there before smiling at a 'gift'!",
	})
	add(bank, "rex", "wildcard", {
		"Rex truth #1: 'Hope chess' (hoping they miss your one threat while hanging your own Queen) ends today!",
		"If an opponent pushes g4/h4 early in front of their King, BLAST open the center immediately!",
		"Always verify pawn races by counting BOTH squares carefully — off-by-one counts flip wins into losses!",
		"When ahead a clean piece, TRADE QUEENS and shut down every trick instead of styling for Instagram!",
	})
	add(bank, "luna", "custom_chat", {
		"Starlight check-in against {vs}: look at your Bishops — can either slice straight toward their King?",
		"What a joyful board! Let's weave a quiet Queen-Rook battery before launching the break!",
		"Never fear dynamic sacs when every single minor piece aims cleanly toward enemy territory!",
	})
	add(bank, "luna", "wildcard", {
		"Luna note: Opposite-colored Bishops favor the ATTACKER in the middlegame (effectively an extra piece on one color)!",
		"A Rook lift across the 3rd rank can transform a quiet positional squeeze into forced checkmate!",
		"Notice when the enemy King loses its fianchetto Bishop — those empty squares glow like open windows!",
		"Two coordinated Knights weaving around weak light squares feel like a constellation locking together!",
		"Even in quiet positions, look for that one central pawn break that wakes up every sleeping Rook!",
	})
	add(bank, "luna", "joke", {
		"What is Luna's favorite chess title? Grandmaster of Constellation Tactics!!",
		"Why did the Rook admire the Queen? 'She steals ALL the diagonals AND all the files!'",
	})
	add(bank, "sunny", "custom_chat", {
		"Such a cheerful round! Remember to keep your Rooks on open or half-open files!",
		"Rooting for you vs {vs}! Take an extra heartbeat before capturing a shiny side pawn!",
	})
	add(bank, "rex", "custom_chat", {
		"Nice chat! Now double-check if your back rank actually has an escape square yet!",
		"Okay, good vibes approved — now play the strongest centralizing move on the board vs {vs}!",
	})

	return bank
end

return M
end

-- ==========================================================================
-- src.core.coaches
-- ==========================================================================
__CHESS_MODULES["src.core.coaches"] = function(require)
--!optimize 2
-- src/core/coaches.lua
-- Chess Coaches powered strictly by the highest-rated ("expert", ~1950+) engine model,
-- decoupled from the opponent Bot's ELO rating. Provides distinct coaching personalities,
-- custom coach renaming, real-time move grading explanations, and 700+ varied responses
-- backed by src/core/coach_lines.lua with non-repeating rotation and wildcard flavor.
local CoachLines = require("src.core.coach_lines")

local M = {}

M.MODEL_PRESET = "expert"
M.MODEL_ELO = 2100

M.QUICK_CHATS = {
	{ id = "ask_plan", short = "Plan?", text = "What's the best plan here?" },
	{ id = "why",      short = "Why?",  text = "Why did my last move rate like that?" },
	{ id = "oops",     short = "Oops!", text = "Oops, what did I miss?" },
	{ id = "gg",       short = "GG!",   text = "Great game, thanks Coach!" },
}

local LINE_BANK = CoachLines.build()

local COACHES = {
	{
		id = "sunny",
		name = "Sunny",
		badge = "S",
		color = { 88, 179, 104 },
		title = "Encouraging Mentor",
		bio = "Warm, plain-English Grandmaster coach (~2100+ model) who explains ideas clearly while you play any opponent.",
		lines = LINE_BANK.sunny,
	},
	{
		id = "marco",
		name = "Marco",
		badge = "M",
		color = { 229, 134, 52 },
		title = "Tactical Drillmaster",
		bio = "Sharp tactical coach (~2100+ model) obsessed with checks, captures, forks, and punishing hanging pieces.",
		lines = LINE_BANK.marco,
	},
	{
		id = "nadia",
		name = "Nadia",
		badge = "N",
		color = { 168, 126, 224 },
		title = "GM Strategist",
		bio = "Calm Grandmaster positional coach (~2100+ model) focused on piece harmony, pawn breaks, and prophylaxis.",
		lines = LINE_BANK.nadia,
	},
	{
		id = "rex",
		name = "Rex",
		badge = "R",
		color = { 208, 72, 82 },
		title = "Blunt Challenger",
		bio = "Witty, brutally honest Grandmaster coach (~2100+ model) who calls out blunders with humor and exact fixes.",
		lines = LINE_BANK.rex,
	},
	{
		id = "luna",
		name = "Luna",
		badge = "L",
		color = { 139, 92, 246 },
		title = "Attacking Architect",
		bio = "Creative Grandmaster coach (~2100+ model) who celebrates bold initiative, diagonals, and inspiring comebacks.",
		lines = LINE_BANK.luna,
	},
}

local PIECE_WORDS = {
	[1] = "pawn",
	[2] = "Knight",
	[3] = "Bishop",
	[4] = "Rook",
	[5] = "Queen",
}

-- Per-(coach, bucket) rolling cursor & last-picked tracking so dialogue never feels stale.
local bucketCursors = {}
local lastPickedLine = {}

function M.list()
	return COACHES
end

function M.count()
	return #COACHES
end

function M.get(idOrIdx)
	if type(idOrIdx) == "number" then
		return COACHES[((idOrIdx - 1) % #COACHES) + 1]
	end
	for i = 1, #COACHES do
		if COACHES[i].id == idOrIdx then
			return COACHES[i]
		end
	end
	return COACHES[1]
end

-- Returns total unique template responses across one coach (or all coaches if nil).
function M.responseCount(idOrIdx)
	local total = 0
	if idOrIdx ~= nil then
		local c = type(idOrIdx) == "table" and idOrIdx or M.get(idOrIdx)
		for _, pool in pairs(c.lines) do
			total = total + #pool
		end
		return total
	end
	for i = 1, #COACHES do
		for _, pool in pairs(COACHES[i].lines) do
			total = total + #pool
		end
	end
	return total
end

function M.displayName(coachOrId, customName)
	local c = type(coachOrId) == "table" and coachOrId or M.get(coachOrId)
	if type(customName) == "string" then
		local trimmed = customName:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed ~= "" then
			return trimmed
		end
	end
	return c.name
end

local function formatTpl(tpl, vars)
	return (tpl:gsub("{([%w_]+)}", function(k)
		return tostring((vars and vars[k]) or "")
	end))
end

local function pickPool(coach, bucketName, vars, seed)
	local pool = coach.lines[bucketName] or coach.lines.best or coach.lines.wildcard
	if not pool or #pool == 0 then return "" end
	local key = coach.id .. ":" .. tostring(bucketName)
	local n = #pool
	local idx
	if seed ~= nil then
		idx = ((math.abs(math.floor(tonumber(seed) or 1)) - 1) % n) + 1
	else
		local cur = (bucketCursors[key] or 0) + 1
		if cur > n then cur = 1 end
		idx = cur
	end
	-- Avoid back-to-back repetition whenever a bucket has multiple lines.
	if n > 1 and pool[idx] == lastPickedLine[key] then
		idx = (idx % n) + 1
	end
	bucketCursors[key] = idx
	lastPickedLine[key] = pool[idx]
	return formatTpl(pool[idx], vars)
end

-- Helper to describe why a good move worked based on move context.
local function buildMoveReason(ctx)
	local parts = {}
	if ctx.isCheck then
		parts[#parts + 1] = "delivers check with tempo"
	elseif ctx.isCastle then
		parts[#parts + 1] = "secures King safety & connects Rooks"
	elseif ctx.promoted then
		parts[#parts + 1] = "promotes a passed pawn"
	elseif ctx.capturedType and math.abs(ctx.capturedType) >= 2 then
		local pw = PIECE_WORDS[math.abs(ctx.capturedType)] or "piece"
		parts[#parts + 1] = "wins the " .. pw
	elseif ctx.openingName and ctx.openingName ~= "Starting Position" and (ctx.ply or 0) <= 10 then
		parts[#parts + 1] = "follows " .. ctx.openingName
	end
	if #parts == 0 then return "" end
	return " — " .. table.concat(parts, ", ")
end

-- Evaluates a player's move strictly using the highest-rated ("expert") model.
function M.evaluateMove(engine, posBefore, move, posAfter, opts)
	if engine == nil or type(engine.evaluateMove) ~= "function" then
		return nil
	end
	local eOpts = {}
	if type(opts) == "table" then
		for k, v in pairs(opts) do eOpts[k] = v end
	end
	eOpts.preset = M.MODEL_PRESET
	eOpts.maxDepth = eOpts.maxDepth or 4
	eOpts.timeLimit = eOpts.timeLimit or 0.14
	eOpts.maxNodes = eOpts.maxNodes or 4500
	return engine.evaluateMove(posBefore, move, posAfter, eOpts)
end

function M.comment(coachOrId, event, ctx)
	local coach = type(coachOrId) == "table" and coachOrId or M.get(coachOrId)
	ctx = ctx or {}
	local seed = ctx.seed or ctx.ply
	local sNum = math.abs(math.floor(tonumber(seed) or 1))
	local evalRes = ctx.evalRes or {}
	local pvText = (evalRes.pvSAN and #evalRes.pvSAN > 0) and table.concat(evalRes.pvSAN, " ", 1, math.min(3, #evalRes.pvSAN))
		or (ctx.pvText or (evalRes.bestSAN or ""))
	local vsText = ctx.botName and string.format("%s (~%d)", ctx.botName, tonumber(ctx.botElo) or 1500) or "the engine"

	local vars = {
		name = M.displayName(coach, ctx.customName),
		vs = vsText,
		bot = ctx.botName or "the bot",
		played = evalRes.playedSAN or ctx.playedSAN or "that move",
		best = evalRes.bestSAN or ctx.bestSAN or "the top move",
		pv = pvText ~= "" and pvText or "solid development",
		cpLoss = tostring(math.floor((evalRes.cpLoss or ctx.cpLoss or 0) + 0.5)),
		opening = ctx.openingName or "opening theory",
		reason = buildMoveReason(ctx),
		result = ctx.result or "*",
		eval = ctx.evalText or "+0.0",
		tip = ctx.tip or "",
		streak = tostring(tonumber(ctx.streak) or 0),
		ply = tostring(tonumber(ctx.ply) or sNum),
	}

	if event == "greeting" then
		return pickPool(coach, "greeting", vars, seed), "greeting"
	end

	if event == "wildcard" then
		return pickPool(coach, "wildcard", vars, seed), "wildcard"
	end

	if event == "endgame_reached" or event == "variant_start" or event == "comeback" or event == "joke" then
		if coach.lines[event] then
			return pickPool(coach, event, vars, seed), event
		end
	end

	if event == "move_eval" then
		if evalRes.missedMate then
			return pickPool(coach, "missed_mate", vars, seed), "missed_mate"
		end
		local cid = evalRes.classId or "good"
		-- Surface time-scramble urgencies, hot streaks, or occasional offbeat "something else" wildcard tips cleanly.
		if ctx.clockSec and ctx.clockSec > 0 and ctx.clockSec < 30 and (sNum % 3 == 0) and coach.lines.time_scramble then
			return pickPool(coach, "time_scramble", vars, seed), "time_scramble"
		end
		if (tonumber(ctx.streak) or 0) >= 3 and (cid == "best" or cid == "excellent" or cid == "great" or cid == "brilliant")
			and (sNum % 2 == 0) and coach.lines.streak_hot then
			return pickPool(coach, "streak_hot", vars, seed), "streak_hot"
		end
		if cid == "good" and (sNum % 7 == 0) and coach.lines.wildcard then
			return pickPool(coach, "wildcard", vars, seed), "wildcard"
		end
		return pickPool(coach, cid, vars, seed), cid
	end

	if event == "bot_blunder" then
		return pickPool(coach, "bot_blunder", vars, seed), "bot_blunder"
	end

	if event == "advice" then
		return pickPool(coach, "advice", vars, seed), "advice"
	end

	if event == "player_chat" then
		local qid = tostring(ctx.quickId or ""):lower()
		local rawText = tostring(ctx.text or "")
		local low = rawText:lower()
		if qid == "why" or low:find("why", 1, true) or low:find("rate", 1, true) then
			if ctx.lastEval then
				local oldCtx = {
					evalRes = ctx.lastEval,
					openingName = ctx.lastEval.openingName or ctx.openingName,
					isCheck = ctx.lastEval.isCheck,
					isCastle = ctx.lastEval.isCastle,
					promoted = ctx.lastEval.promoted,
					capturedType = ctx.lastEval.capturedType,
					ply = ctx.lastEval.ply or seed,
					customName = ctx.customName,
					botName = ctx.botName,
					botElo = ctx.botElo,
				}
				return M.comment(coach, "move_eval", oldCtx)
			end
			return pickPool(coach, "why_none", vars, seed), "why_none"
		end
		if qid == "oops" or low:find("oops", 1, true) or low:find("miss", 1, true) then
			if ctx.lastEval and (ctx.lastEval.classId == "mistake" or ctx.lastEval.classId == "blunder" or ctx.lastEval.classId == "inaccuracy") then
				return M.comment(coach, "move_eval", {
					evalRes = ctx.lastEval,
					customName = ctx.customName,
					botName = ctx.botName,
					botElo = ctx.botElo,
				})
			end
			return pickPool(coach, "oops", vars, seed), "oops"
		end
		if qid == "gg" or low:find("gg", 1, true) or low:find("thanks", 1, true) then
			return pickPool(coach, "gg", vars, seed), "gg"
		end
		if qid == "joke" or low:find("joke", 1, true) or low:find("funny", 1, true) or low:find("laugh", 1, true) then
			if coach.lines.joke then
				return pickPool(coach, "joke", vars, seed), "joke"
			end
		end
		if ctx.adviceLine then
			return ctx.adviceLine, "advice"
		end
		if rawText ~= "" and qid == "" then
			if (sNum % 4 == 0) and coach.lines.wildcard then
				return pickPool(coach, "wildcard", vars, seed), "wildcard"
			end
			if coach.lines.custom_chat then
				return pickPool(coach, "custom_chat", vars, seed), "custom_chat"
			end
		end
		return pickPool(coach, "oops", vars, seed), "oops"
	end

	if event == "gameover" then
		local bucket = "draw"
		if ctx.playerWon == true then bucket = "win"
		elseif ctx.playerWon == false then bucket = "lose" end
		return pickPool(coach, bucket, vars, seed), bucket
	end

	return pickPool(coach, "greeting", vars, seed), "greeting"
end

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
local Lessons = require("src.core.lessons")
local Repertoire = require("src.core.repertoire")
local Bots = require("src.core.bots")
local Coaches = require("src.core.coaches")
local Profile = require("src.core.profile")
local Variants = require("src.core.variants")
local Explorer = require("src.core.explorer")
local Studies = require("src.core.studies")
local Gauntlet = require("src.core.gauntlet")
local Trainer = require("src.core.trainer")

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
M.Lessons = Lessons
M.Repertoire = Repertoire
M.Bots = Bots
M.Coaches = Coaches
M.Profile = Profile
M.Variants = Variants
M.Explorer = Explorer
M.Studies = Studies
M.Gauntlet = Gauntlet
M.Trainer = Trainer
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
	{ id = "beginner",     label = "Beginner (~800)",      depth = 2, time = 0.35, noise = 130, maxDrop = 270, multiPv = 5, bookMaxMoves = 2 },
	{ id = "casual",       label = "Casual (~1320)",       depth = 3, time = 0.65, noise = 95,  maxDrop = 195, multiPv = 4, bookMaxMoves = 5 },
	{ id = "intermediate", label = "Intermediate (~1880)", depth = 4, time = 1.00, noise = 0,   maxDrop = 0,   multiPv = 1 },
	{ id = "strong",       label = "Strong (~1920)",       depth = 5, time = 1.60, noise = 0,   maxDrop = 0,   multiPv = 1 },
	{ id = "expert",       label = "Expert (~2190)",      depth = 9, time = 4.00, noise = 0,   maxDrop = 0,   multiPv = 1 },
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
	local best, score, nodes, depth, pv, cands, seldepth = M.search(pos, {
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
		seldepth = seldepth or depth or 0,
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

-- Single-move analysis & classification (defaults to highest-rated "expert" search/weights).
function M.evaluateMove(posBefore, move, posAfter, opts)
	opts = opts or {}
	local depth = opts.maxDepth or 5
	local timeLimit = opts.timeLimit or 0.16
	local maxNodes = opts.maxNodes or 6000
	local weights = opts.weights or M.DEFAULT_WEIGHTS
	local yieldFn = opts.yield
	local ply = opts.ply or 1

	local preAna = M.analyze(posBefore, {
		preset = opts.preset or "expert",
		maxDepth = depth,
		timeLimit = timeLimit,
		maxNodes = maxNodes,
		weights = weights,
		repCounts = opts.repCounts,
		yield = yieldFn,
	})
	local bestM = preAna.bestMove
	local beforeMover = preAna.score or 0
	local isBestMove = bestM and (bestM.from == move.from and bestM.to == move.to and bestM.promo == move.promo)

	local afterMover
	if isBestMove then
		afterMover = beforeMover
	else
		local stAfter, resAfter = M.gameStatus(posAfter, opts.repCounts)
		if resAfter then
			afterMover = (stAfter == "checkmate") and SR.MATE or 0
		else
			local postAna = M.analyze(posAfter, {
				preset = opts.preset or "expert",
				maxDepth = math.max(3, depth - 1),
				timeLimit = math.max(0.08, timeLimit * 0.75),
				maxNodes = math.max(2500, math.floor(maxNodes * 0.7)),
				weights = weights,
				repCounts = opts.repCounts,
				yield = yieldFn,
			})
			afterMover = -(postAna.score or 0)
		end
	end

	local mover = posBefore.side
	local winBefore = M.winProbability(beforeMover)
	local winAfter = M.winProbability(afterMover)
	local rawCpLoss = isBestMove and 0 or math.max(0, beforeMover - afterMover)
	local winLoss = isBestMove and 0 or math.max(0, winBefore - winAfter)
	local cpLoss = math.min(1200, rawCpLoss)

	local legalBefore = Mv.legal(posBefore)
	local onlyOneLegal = (#legalBefore == 1)
	local inBook = (not onlyOneLegal) and (ply <= 20) and (Openings.lookupPosition(posAfter) ~= nil) and (winLoss <= 2.2)

	local matVals = (weights and weights.values) or (M.DEFAULT_WEIGHTS and M.DEFAULT_WEIGHTS.values) or PIECE_MAT
	local matBefore = staticMaterialBalance(posBefore, mover)
	local oppSeeGain, oppDestSee = maxOppSeeOnMoveDest(posBefore, posAfter, move, matVals)
	local isSoundOutcome = ((afterMover >= -80) and (winLoss <= 2.2)) or ((afterMover >= 150) and (winLoss <= 4.5))
	local isNormalSac = (matBefore <= 550) and (oppSeeGain >= 150) and isSoundOutcome and (beforeMover < 850)
	local isMateSac = (afterMover >= 900000) and (oppDestSee >= 250) and isSoundOutcome
	local isBrilliant = (not onlyOneLegal) and (not inBook) and (isNormalSac or isMateSac)

	local isGreat = false
	if (not onlyOneLegal) and (not inBook) and (not isBrilliant) and isBestMove and #legalBefore > 1 and bestM then
		local _, secScore = M.search(posBefore, {
			maxDepth = math.max(2, depth - 1),
			timeLimit = math.min(0.12, timeLimit * 0.7),
			maxNodes = math.max(2000, math.floor(maxNodes * 0.5)),
			weights = weights,
			exact = true,
			useBook = false,
			excludeMoveKey = SR.moveKey(bestM),
			yield = yieldFn,
		})
		if secScore ~= nil then
			local cmpScore = math.min(afterMover, beforeMover)
			local winGap = M.winProbability(cmpScore) - M.winProbability(secScore)
			local cpGap = normalizeScoreForWin(cmpScore) - normalizeScoreForWin(secScore)
			if (winGap >= 9.0 or cpGap >= 120) and afterMover >= -120 and beforeMover < 850 then
				isGreat = true
			end
		end
	end

	local missedMate = (beforeMover >= 900000 and afterMover < 250)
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
	elseif missedMate then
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
	return {
		classId = classId,
		label = cls.label,
		symbol = cls.symbol,
		color = cls.color,
		playedSAN = FEN.toSAN(posBefore, move),
		playedUCI = FEN.toUCI(move),
		bestMove = bestM,
		bestSAN = preAna.bestSAN,
		bestUCI = preAna.bestUCI,
		pvSAN = preAna.pvSAN,
		beforeMover = beforeMover,
		afterMover = afterMover,
		cpLoss = cpLoss,
		winLoss = winLoss,
		missedMate = missedMate,
		foundMate = (afterMover >= 900000),
		modelPreset = opts.preset or "expert",
	}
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
	bishopPair = 32,
	rookOpenFile = 26,
	rookSemiOpen = 14,
	rookSeventh = 22,
	knightOutpost = 19,
	kingShield = 15,
	mobilityKnight = 4,
	mobilityBishop = 4,
	mobilityRook = 3,
	mobilityQueen = 2,
	devPenalty = 15,
	tempo = 8,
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
-- src.core.explorer
-- ==========================================================================
__CHESS_MODULES["src.core.explorer"] = function(require)
--!optimize 2
-- src/core/explorer.lua
-- Opening Explorer (ECO continuations + Gambit book tags) & Tactical Threat Scanner
-- (finds hanging pieces, attacked targets, and undefended defenders in any position).
local B = require("src.core.board")
local Mv = require("src.core.moves")
local FEN = require("src.core.fen")
local Book = require("src.core.book")
local Openings = require("src.core.openings")
local EV = require("src.core.evaluate")

local M = {}

local PIECE_VALUES = {
	[1] = 1,
	[2] = 3,
	[3] = 3,
	[4] = 5,
	[5] = 9,
	[6] = 100,
}

local PIECE_NAMES = {
	[1] = "Pawn",
	[2] = "Knight",
	[3] = "Bishop",
	[4] = "Rook",
	[5] = "Queen",
	[6] = "King",
}

-- Returns sorted legal continuations that appear in the Opening Catalog or Book.
function M.explore(pos, limit)
	if not pos then return {} end
	local maxItems = tonumber(limit) or 8
	local legal = Mv.legal(pos)
	local isMain = Book.candidates(pos, { gambitBook = false })
	local isGam = Book.candidates(pos, { gambitBook = true })
	local out = {}

	for i = 1, #legal do
		local m = legal[i]
		local san = FEN.toSAN(pos, m)
		local uci = FEN.toUCI(m)
		local p2 = B.clone(pos)
		B.applyMove(p2, m)
		local eco = Openings.lookupPosition(p2)
		local mainHit, gamHit = false, false
		for _, bm in ipairs(isMain) do
			if bm.from == m.from and bm.to == m.to and bm.promo == m.promo then mainHit = true break end
		end
		for _, gm in ipairs(isGam) do
			if gm.from == m.from and gm.to == m.to and gm.promo == m.promo then gamHit = true break end
		end
		if eco or mainHit or gamHit then
			local priority = (mainHit and 3 or 0) + (gamHit and 2 or 0) + (eco and 1 or 0)
			local tag = gamHit and not mainHit and "Gambit" or (mainHit and "Mainline" or "Theory")
			out[#out + 1] = {
				uci = uci,
				san = san,
				from = m.from,
				to = m.to,
				eco = eco and eco.eco or "",
				name = eco and eco.name or ("Book " .. san),
				tag = tag,
				priority = priority,
			}
		end
	end
	table.sort(out, function(a, b)
		if a.priority ~= b.priority then return a.priority > b.priority end
		return a.san < b.san
	end)
	while #out > maxItems do
		table.remove(out)
	end
	return out
end

-- Scans `side` (default: side to move) for hanging / under-defended pieces attacked by opponent.
function M.findThreats(pos, targetSide)
	if not pos then return {} end
	local side = targetSide or pos.side
	local opp = -side
	local threats = {}

	for sq = 0, 63 do
		local p = pos.board[sq]
		if p ~= 0 and ((side == B.WHITE and p > 0) or (side == B.BLACK and p < 0)) then
			local pt = math.abs(p)
			if pt <= 5 then
				local attacked = B.isSquareAttacked(pos.board, sq, opp)
				if attacked then
					local defended = B.isSquareAttacked(pos.board, sq, side)
					local val = PIECE_VALUES[pt] or 1
					threats[#threats + 1] = {
						square = sq,
						squareName = FEN.squareName(sq),
						piece = p,
						pieceName = PIECE_NAMES[pt] or "Piece",
						value = val,
						hanging = not defended,
						label = defended and "Attacked" or "HANGING!",
					}
				end
			end
		end
	end

	table.sort(threats, function(a, b)
		if a.hanging ~= b.hanging then return a.hanging end
		return a.value > b.value
	end)
	return threats
end

-- Computes WDL win probabilities & positional factor breakdown for any board.
function M.positionalReport(pos)
	if not pos then return nil end
	local wMat, bMat = 0, 0
	local centerSq = { [27] = true, [28] = true, [35] = true, [36] = true }
	local wCenter, bCenter = 0, 0
	for sq = 0, 63 do
		local p = pos.board[sq]
		if p ~= 0 then
			local pt = math.abs(p)
			local val = PIECE_VALUES[pt] or 0
			if p > 0 then
				wMat = wMat + val
				if centerSq[sq] then wCenter = wCenter + 1 end
			else
				bMat = bMat + val
				if centerSq[sq] then bCenter = bCenter + 1 end
			end
		end
	end
	local legalCnt = #Mv.legal(pos)
	local rawEval = EV.evaluate(pos)
	local whiteCp = (pos.side == B.WHITE) and rawEval or -rawEval
	local winProb = 100.0 / (1.0 + math.exp(-0.00368208 * math.max(-2000, math.min(2000, whiteCp))))
	local drawProb = math.max(5, math.floor(38 * math.exp(-math.abs(whiteCp) / 380) + 0.5))
	local winWhite = math.max(1, math.min(99 - drawProb, math.floor(winProb * (100 - drawProb) / 100 + 0.5)))
	local winBlack = math.max(0, 100 - drawProb - winWhite)
	local threatsSide = M.findThreats(pos, pos.side)
	local hangingCnt = 0
	for i = 1, #threatsSide do
		if threatsSide[i].hanging then hangingCnt = hangingCnt + 1 end
	end
	return {
		whiteCp = whiteCp,
		materialDiff = wMat - bMat,
		centerDiff = wCenter - bCenter,
		legalMoves = legalCnt,
		hangingCount = hangingCnt,
		threats = threatsSide,
		wdl = { white = winWhite, draw = drawProb, black = winBlack },
	}
end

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
end

-- ==========================================================================
-- src.core.gauntlet
-- ==========================================================================
__CHESS_MODULES["src.core.gauntlet"] = function(require)
--!optimize 2
-- src/core/gauntlet.lua
-- 7-Stage Bot Ladder Gauntlet Campaign & Anti-Blunder Guard Trainer Helper.
local M = {}

M.STAGES = {
	{ order = 1, kind = "bot",   id = "pip",   name = "Stage 1: Pip (~800)",         medal = "Bronze" },
	{ order = 2, kind = "bot",   id = "milo",  name = "Stage 2: Milo (~1320)",       medal = "Bronze+" },
	{ order = 3, kind = "bot",   id = "sora",  name = "Stage 3: Sora (~1880)",       medal = "Silver" },
	{ order = 4, kind = "bot",   id = "vex",   name = "Stage 4: Vex (~1920)",        medal = "Gold" },
	{ order = 5, kind = "bot",   id = "atlas", name = "Stage 5: Atlas (~1920)",      medal = "Platinum" },
	{ order = 6, kind = "bot",   id = "aegis", name = "Stage 6: Aegis (~2190)",     medal = "Diamond" },
	{ order = 7, kind = "coach", id = "rex",   name = "Final Boss: Coach Rex (2100+)", medal = "Grandmaster Crown" },
}

function M.defaultData()
	return {
		stage = 1,
		cleared = {},
		wins = 0,
		attempts = 0,
		crownEarned = false,
	}
end

function M.normalize(raw)
	local d = M.defaultData()
	if type(raw) == "table" then
		if type(raw.stage) == "number" then d.stage = math.max(1, math.min(#M.STAGES, math.floor(raw.stage))) end
		if type(raw.wins) == "number" then d.wins = raw.wins end
		if type(raw.attempts) == "number" then d.attempts = raw.attempts end
		if raw.crownEarned == true then d.crownEarned = true end
		if type(raw.cleared) == "table" then
			for k, v in pairs(raw.cleared) do
				if v then d.cleared[k] = true end
			end
		end
	end
	return d
end

function M.currentStage(data)
	local d = M.normalize(data)
	return M.STAGES[d.stage] or M.STAGES[1]
end

function M.recordOutcome(data, stageId, won)
	local d = M.normalize(data)
	d.attempts = (d.attempts or 0) + 1
	if won then
		d.wins = (d.wins or 0) + 1
		d.cleared[stageId] = true
		local clearedCount = 0
		for i = 1, #M.STAGES do
			if d.cleared[M.STAGES[i].id] then clearedCount = clearedCount + 1 end
		end
		if clearedCount >= #M.STAGES then
			d.crownEarned = true
			d.stage = #M.STAGES
		else
			for i = 1, #M.STAGES do
				if not d.cleared[M.STAGES[i].id] then
					d.stage = i
					break
				end
			end
		end
	end
	return d
end

function M.summary(data)
	local d = M.normalize(data)
	local cleared = 0
	for i = 1, #M.STAGES do
		if d.cleared[M.STAGES[i].id] then cleared = cleared + 1 end
	end
	return {
		clearedCount = cleared,
		totalStages = #M.STAGES,
		current = M.currentStage(d),
		crownEarned = d.crownEarned == true,
		wins = d.wins or 0,
		attempts = d.attempts or 0,
	}
end

-- Anti-Blunder Guard: quickly checks if a human move drops >= threshold cp or misses Mate-in-1.
function M.checkBlunder(Engine, prePos, move, postPos, opts)
	opts = opts or {}
	local threshold = tonumber(opts.thresholdCp) or 250
	if not Engine or not prePos or not move or not postPos then
		return { dangerous = false }
	end
	local stAfter = Engine.gameStatus(postPos, opts.repCounts)
	if stAfter == "checkmate" then
		return { dangerous = false }
	end
	local preAna = Engine.analyze(prePos, {
		maxDepth = opts.maxDepth or 3,
		timeLimit = opts.timeLimit or 0.12,
		maxNodes = opts.maxNodes or 4000,
		weights = opts.weights,
	})
	if not preAna or not preAna.bestMove then
		return { dangerous = false }
	end
	if preAna.bestMove.from == move.from and preAna.bestMove.to == move.to and preAna.bestMove.promo == move.promo then
		return { dangerous = false }
	end
	local postAna = Engine.analyze(postPos, {
		maxDepth = math.max(2, (opts.maxDepth or 3) - 1),
		timeLimit = opts.timeLimit or 0.10,
		maxNodes = opts.maxNodes or 3500,
		weights = opts.weights,
	})
	local beforeCp = preAna.score or 0
	local afterCp = -(postAna and postAna.score or 0)
	local drop = beforeCp - afterCp
	local missedMate = (beforeCp >= 900000 and afterCp < 900000)
	local dangerous = missedMate or (drop >= threshold and afterCp < 400)
	return {
		dangerous = dangerous,
		dropCp = math.max(0, drop),
		missedMate = missedMate,
		bestSAN = preAna.bestSAN,
		bestUCI = preAna.bestUCI,
		afterCp = afterCp,
	}
end

return M
end

-- ==========================================================================
-- src.core.lessons
-- ==========================================================================
__CHESS_MODULES["src.core.lessons"] = function(require)
--!optimize 2
-- src/core/lessons.lua
-- Structured, progressive "Learn Chess" course modeled after Lichess Learn &
-- Chess.com Lessons, verified against python-chess & Stockfish 11.
-- 4 Units, 16 Stages, 33 interactive board steps:
--   Unit 1 (pieces):  Rook, Bishop, Queen, King, Knight, Pawn
--   Unit 2 (rules):   Safe Captures & Value, Protection, Check, Out of Check, Castling, En Passant
--   Unit 3 (mates):   Checkmate in 1, Checkmate vs Stalemate (incl. Stalemate Rescue)
--   Unit 4 (tactics): Forks/Pins/Skewers/Discovered Checks, Opening Principles & Opposition
local loaderRequire = (__CHESS_REQUIRE ~= nil) and __CHESS_REQUIRE or require

local B = loaderRequire("src.core.board")
local Mv = loaderRequire("src.core.moves")
local FEN = loaderRequire("src.core.fen")

local M = {}

M.UNITS = {
	{ id = "pieces",  label = "1. Pieces",  title = "Unit 1: How Pieces Move" },
	{ id = "rules",   label = "2. Rules",   title = "Unit 2: Combat & Special Rules" },
	{ id = "mates",   label = "3. Mates",   title = "Unit 3: Checkmate & Stalemate" },
	{ id = "tactics", label = "4. Tactics", title = "Unit 4: Tactics & Strategy" },
}

local STAGES = {
	-- =========================================================================
	-- UNIT 1: THE PIECES (Lichess-style interactive target capture)
	-- =========================================================================
	{
		id = "rook",
		unit = "pieces",
		order = 1,
		title = "The Rook",
		subtitle = "Straight horizontal & vertical lines",
		intro = "The Rook slides any number of empty squares up, down, left, or right. Click the Rook and capture all target stars!",
		steps = {
			{
				title = "Straight File Slide",
				kind = "targets",
				fen = "8/8/8/8/8/8/4R3/8 w - - 0 1",
				targets = { "e7" },
				parMoves = 1,
				goal = "Move the Rook straight up to e7.",
				explain = "Rooks power along open files (columns) and ranks (rows), as far as the path is clear.",
				hintArrow = "e2e7",
				hintSquare = "e2",
			},
			{
				title = "Two-Step Corner Turn",
				kind = "targets",
				fen = "8/2R5/8/8/8/8/8/8 w - - 0 1",
				targets = { "c5", "g5" },
				parMoves = 2,
				goal = "Sweep both stars on c5 and g5 in 2 moves.",
				explain = "Slide down the c-file first, then turn 90 degrees across the 5th rank!",
				hintArrow = "c7c5",
				hintSquare = "c7",
			},
		},
	},
	{
		id = "bishop",
		unit = "pieces",
		order = 2,
		title = "The Bishop",
		subtitle = "Diagonals — stays on one color",
		intro = "The Bishop glides diagonally across any number of empty squares. Because it moves diagonally, a light-square Bishop never touches a dark square.",
		steps = {
			{
				title = "Diagonal Zig-Zag",
				kind = "targets",
				fen = "8/8/8/8/8/5B2/8/8 w - - 0 1",
				targets = { "d5", "g8" },
				parMoves = 2,
				goal = "Grab the stars on d5 and g8 in 2 moves.",
				explain = "Notice f3, d5, and g8 are all light squares!",
				hintArrow = "f3d5",
				hintSquare = "f3",
			},
			{
				title = "Long Diagonal Sweep",
				kind = "targets",
				fen = "8/8/8/8/3B4/8/8/8 w - - 0 1",
				targets = { "b6", "g7", "e3" },
				parMoves = 4,
				goal = "Collect all 3 diagonal stars (b6, g7, e3).",
				explain = "Plan your route along intersecting diagonals so every move picks up a star.",
				hintArrow = "d4b6",
				hintSquare = "d4",
			},
		},
	},
	{
		id = "queen",
		unit = "pieces",
		order = 3,
		title = "The Queen",
		subtitle = "Rook + Bishop combined",
		intro = "The Queen is your strongest attacker (9 points). She combines the Rook's straight lines with the Bishop's diagonals!",
		steps = {
			{
				title = "Straight + Diagonal Combo",
				kind = "targets",
				fen = "8/8/8/8/8/8/4Q3/8 w - - 0 1",
				targets = { "e5", "b8" },
				parMoves = 2,
				goal = "Capture stars on e5 and b8 in 2 moves.",
				explain = "Slide straight to e5 like a Rook, then angle diagonally to b8 like a Bishop!",
				hintArrow = "e2e5",
				hintSquare = "e2",
			},
			{
				title = "Sweep the Board",
				kind = "targets",
				fen = "8/8/8/8/3Q4/8/8/8 w - - 0 1",
				targets = { "a4", "f4", "h6" },
				parMoves = 3,
				goal = "Collect a4, f4, and h6 cleanly.",
				explain = "Use the Queen's long reach across both ranks and diagonals.",
				hintArrow = "d4a4",
				hintSquare = "d4",
			},
		},
	},
	{
		id = "king",
		unit = "pieces",
		order = 4,
		title = "The King",
		subtitle = "One step at a time, never into danger",
		intro = "The King is the most valuable piece on the board — lose him and the game ends! He moves one square in any direction, but can never step onto an attacked square.",
		steps = {
			{
				title = "Royal March",
				kind = "targets",
				fen = "8/8/8/8/8/3K4/8/8 w - - 0 1",
				targets = { "e5" },
				parMoves = 2,
				goal = "Step the King up to e5 in 2 moves.",
				explain = "The King only takes 1 step per turn, including diagonally (like d3 -> e4 -> e5).",
				hintArrow = "d3e4",
				hintSquare = "d3",
			},
			{
				title = "Patrol the Center",
				kind = "targets",
				fen = "8/8/8/4K3/8/8/8/8 w - - 0 1",
				targets = { "d6", "e6", "f5" },
				parMoves = 3,
				goal = "Visit d6, e6, and f5 step by step.",
				explain = "Kings often activate into the center once the heavy pieces leave the board.",
				hintArrow = "e5d6",
				hintSquare = "e5",
			},
		},
	},
	{
		id = "knight",
		unit = "pieces",
		order = 5,
		title = "The Knight",
		subtitle = "L-shape leaps & jumps over pieces",
		intro = "The Knight moves in an L-shape (2 squares in one direction, then 1 square sideways) and is the ONLY piece allowed to jump over other pieces!",
		steps = {
			{
				title = "Two L-Jumps",
				kind = "targets",
				fen = "8/8/8/8/4N3/8/8/8 w - - 0 1",
				targets = { "c5", "d7" },
				parMoves = 2,
				goal = "Leap to c5, then d7 in 2 Knight jumps.",
				explain = "Notice every Knight move changes square color (light -> dark -> light).",
				hintArrow = "e4c5",
				hintSquare = "e4",
			},
			{
				title = "Jump Over Your Own Pawns",
				kind = "targets",
				fen = "8/8/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1",
				targets = { "f3", "e5" },
				parMoves = 2,
				goal = "Hop over the pawn wall to f3, then e5!",
				explain = "Pawns block Rooks and Bishops on move 1, so Knights jump straight into action!",
				hintArrow = "g1f3",
				hintSquare = "g1",
			},
		},
	},
	{
		id = "pawn",
		unit = "pieces",
		order = 6,
		title = "The Pawn",
		subtitle = "Forward only, diagonal captures & promotion",
		intro = "Pawns walk straight ahead 1 square (or 2 squares on their very first move from the 2nd rank), capture 1 square diagonally forward, and promote to a Queen if they reach the 8th rank!",
		steps = {
			{
				title = "Double-Step & Diagonal Capture",
				kind = "sequence",
				fen = "4k3/p7/8/3p4/8/8/4P3/4K3 w - - 0 1",
				line = { "e2e4", "a7a6", "e4d5" },
				goal = "Push e4 (2 squares!), then capture the d5 pawn diagonally!",
				explain = "From the 2nd rank a pawn can leap 2 squares. Remember: pawns walk forward, but capture diagonally!",
				hintSquare = "e2",
				hintArrow = "e2e4",
				traps = {
					e2e3 = "From the starting 2nd rank, try the 2-square jump e2 -> e4 so you challenge d5 immediately!",
				},
			},
			{
				title = "Pawn Promotion!",
				kind = "move",
				fen = "4k3/P7/8/8/8/8/8/4K3 w - - 0 1",
				acceptMoves = { "a7a8q", "a7a8r", "a7a8b", "a7a8n" },
				goal = "Push the a7 pawn to the 8th rank and promote!",
				explain = "When a pawn reaches the opponent's back rank, it transforms! Choosing a Queen (9 pts) is usually strongest.",
				hintSquare = "a7",
				hintArrow = "a7a8",
			},
		},
	},

	-- =========================================================================
	-- UNIT 2: COMBAT & SPECIAL RULES
	-- =========================================================================
	{
		id = "capture",
		unit = "rules",
		order = 7,
		title = "Safe Captures & Value",
		subtitle = "Win free material, avoid defended traps",
		intro = "Material values: Pawn=1, Knight=3, Bishop=3, Rook=5, Queen=9. Always ask: 'Is the piece I want to capture protected?'",
		steps = {
			{
				title = "Capture the Undefended Rook",
				kind = "move",
				fen = "4k3/2r2p2/8/8/5Q2/8/8/4K3 w - - 0 1",
				acceptMoves = { "f4c7" },
				goal = "Take Black's undefended Rook — don't fall for the protected f7 pawn!",
				explain = "The Rook on c7 guards f7! If you play Qxf7+, Black replies Rxf7 and wins your Queen (9 vs 1).",
				hintSquare = "f4",
				hintArrow = "f4c7",
				traps = {
					f4f7 = "Watch out! The Rook on c7 protects f7 — Rxf7 would lose your Queen!",
				},
			},
			{
				title = "Take the Highest-Value Target",
				kind = "move",
				fen = "4k3/8/2qrbnp1/3P4/8/8/8/4K3 w - - 0 1",
				acceptMoves = { "d5c6" },
				goal = "Your d5 pawn can take Black's Queen (c6) OR Bishop (e6). Grab the biggest prize!",
				explain = "A Queen is worth 9 points compared to a Bishop's 3. Always take the higher-value hanging piece!",
				hintSquare = "d5",
				hintArrow = "d5c6",
				traps = {
					d5e6 = "The Bishop on e6 is worth 3, while the Queen right next to it on c6 is worth 9!",
				},
			},
		},
	},
	{
		id = "protection",
		unit = "rules",
		order = 8,
		title = "Defending Attacked Pieces",
		subtitle = "Escape, block, or back up your pieces",
		intro = "When an enemy piece attacks one of yours, defend it immediately: move it away, block the line, or protect it with a teammate.",
		steps = {
			{
				title = "Save the Trapped Knight",
				kind = "move",
				fen = "7k/N2q4/8/8/8/8/6R1/7K w - - 0 1",
				acceptMoves = { "g2a2", "a7c8" },
				goal = "Black's Queen attacks your Knight on a7. Defend it (Ra2) or jump to safety (Nc8)!",
				explain = "Swing your Rook to a2 so your Knight is protected, or jump to c8 out of the Queen's sights!",
				hintSquare = "g2",
				hintArrow = "g2a2",
			},
			{
				title = "Block the Diagonal Attack",
				kind = "move",
				fen = "1r2k3/8/5b2/8/8/5N2/P2P4/R1B3K1 w - - 0 1",
				acceptMoves = { "d2d4" },
				goal = "Black's Bishop on f6 eyes your undefended Rook on a1. Shut the diagonal AND attack!",
				explain = "Pushing d2-d4 blocks the f6-a1 diagonal completely while gaining central space!",
				hintSquare = "d2",
				hintArrow = "d2d4",
			},
		},
	},
	{
		id = "check",
		unit = "rules",
		order = 9,
		title = "Giving Check",
		subtitle = "Put the enemy King under direct attack",
		intro = "A 'check' is any move that directly attacks the opponent's King. The opponent MUST answer a check immediately.",
		steps = {
			{
				title = "Rook Check Along the File or Rank",
				kind = "rule",
				rule = "check",
				fen = "4k3/8/2b5/8/8/8/8/R5K1 w - - 0 1",
				goal = "Move your Rook to put Black's King on e8 in check! (Careful: Bc6 guards a8!)",
				explain = "Look at the open files and ranks: Ra8+ drops right onto Bc6's diagonal, whereas Re1+ checks safely!",
				hintSquare = "a1",
				hintArrow = "a1e1",
				preferredMoves = { "a1e1" },
			},
			{
				title = "Queen Check on the Open Board",
				kind = "rule",
				rule = "check",
				fen = "4K3/8/4k3/3n4/8/1Q6/8/8 w - - 0 1",
				goal = "Give a safe check with your Queen without letting Black capture her!",
				explain = "Watch out for Black's Knight on d5 and King! Slide across the 3rd rank with Qh3+ — completely safe!",
				hintSquare = "b3",
				hintArrow = "b3h3",
			},
		},
	},
	{
		id = "out_of_check",
		unit = "rules",
		order = 10,
		title = "Escaping Check (C-P-R)",
		subtitle = "Capture, Protect/Block, or Run with the King",
		intro = "When YOUR King is in check, remember CPR: 1. Capture the attacker, 2. Block the attack, or 3. Run to a safe square!",
		steps = {
			{
				title = "Block the Check!",
				kind = "move",
				fen = "4k3/7r/6r1/8/R7/7K/8/8 w - - 0 1",
				acceptMoves = { "a4h4" },
				goal = "The g-file and 7th rank trap your King. Slide the Rook to block the check!",
				explain = "When your King has zero safe squares, interposing a piece (Rh4) saves the day!",
				hintSquare = "a4",
				hintArrow = "a4h4",
			},
			{
				title = "Capture the Checking Bishop!",
				kind = "move",
				fen = "4k3/8/8/3b4/8/4N3/KBn5/1R6 w - - 0 1",
				acceptMoves = { "e3d5" },
				goal = "Look closely! If you run to c1 or a3, Black checks/mates. Capture the Bishop on d5!",
				explain = "Always check if you can simply CAPTURE the checking piece! Nxd5 wins a free Bishop and gets out of check.",
				hintSquare = "e3",
				hintArrow = "e3d5",
				traps = {
					b2c3 = "Running leaves the Bishop alive (or allows Nc4#!). Take the checking Bishop on d5!",
				},
			},
		},
	},
	{
		id = "castling",
		unit = "rules",
		order = 11,
		title = "Castling",
		subtitle = "Tuck your King safely & activate a Rook",
		intro = "Castling moves your King 2 squares toward a Rook while the Rook hops over. Requirements: neither King nor Rook has moved, no pieces between them, and the King may NOT start in, pass through, or land in check!",
		steps = {
			{
				title = "Castle Kingside (O-O)",
				kind = "move",
				fen = "rnbqkbnr/pppppppp/8/8/2B5/4PN2/PPPP1PPP/RNBQK2R w KQkq - 0 1",
				acceptMoves = { "e1g1" },
				goal = "Castle kingside! Move the King from e1 to g1.",
				explain = "In one move, your King reaches shelter behind f2/g2/h2 pawns and your h1 Rook joins the game!",
				hintSquare = "e1",
				hintArrow = "e1g1",
			},
			{
				title = "Can't Castle Through Check!",
				kind = "sequence",
				fen = "rn1qkbnr/ppp1pppp/3p4/8/2b5/4PN2/PPPP1PPP/RNBQK2R w KQkq - 0 1",
				line = { "e1g1" }, -- note: blocked below; overridden with rule sequence
				isCustomCastle = true,
			},
		},
	},
	{
		id = "en_passant",
		unit = "rules",
		order = 12,
		title = "En Passant",
		subtitle = "The special immediate pawn capture",
		intro = "If an enemy pawn dashes 2 squares forward right past your pawn on the 5th rank, you may capture it 'in passing' (as if it moved 1 square) — ONLY on your VERY NEXT turn!",
		steps = {
			{
				title = "Capture In Passing!",
				kind = "move",
				fen = "rnbqkbnr/pppppppp/8/2P5/8/8/PP1PPPPP/RNBQKBNR b KQkq - 0 1",
				setupMove = "d7d5",
				acceptMoves = { "c5d6" },
				goal = "Black just leaped d7 -> d5! Capture en passant to d6 right now.",
				explain = "Move your c5 pawn diagonally to d6 and Black's d5 pawn disappears!",
				hintSquare = "c5",
				hintArrow = "c5d6",
			},
			{
				title = "En Passant Works Immediately Only!",
				kind = "move",
				fen = "rnbqkbnr/ppp1pppp/8/2Pp3P/8/8/PP1PPPP1/RNBQKBNR b KQkq - 0 2",
				setupMove = "g7g5",
				acceptMoves = { "h5g6" },
				goal = "Black pushed g7 -> g5 JUST NOW (d5 moved earlier). Play the legal en passant capture!",
				explain = "You missed your turn to take d5 earlier — only the brand-new g7-g5 pawn can be captured en passant (hxg6)!",
				hintSquare = "h5",
				hintArrow = "h5g6",
			},
		},
	},

	-- =========================================================================
	-- UNIT 3: CHECKMATE & STALEMATE
	-- =========================================================================
	{
		id = "checkmate1",
		unit = "mates",
		order = 13,
		title = "Checkmate in One",
		subtitle = "No escape, no block, no capture",
		intro = "Checkmate wins the game immediately: the King is in check AND has zero legal moves to escape, block, or capture.",
		steps = {
			{
				title = "Scholar's Kiss on f7",
				kind = "move",
				fen = "3qk3/3ppp2/8/8/2B5/5Q2/8/4K3 w - - 0 1",
				acceptMoves = { "f3f7" },
				goal = "Deliver checkmate in 1 move with your Queen + Bishop battery!",
				explain = "Bc4 guards f7, so Black's King cannot capture Qxf7#! Attacking f7 with two pieces is the classic Battery.",
				hintSquare = "f3",
				hintArrow = "f3f7",
				traps = {
					c4f7 = "Bxf7+ only gives check — the Black King escapes to e7 or f8. Lead with the Queen!",
				},
			},
			{
				title = "Smothered Knight Mate",
				kind = "move",
				fen = "6rk/6pp/7P/6N1/8/8/8/4K3 w - - 0 1",
				acceptMoves = { "g5f7" },
				goal = "Black's King is trapped by its own pieces. Deliver a Smothered Mate!",
				explain = "Knights shine against boxed-in Kings because nothing can block a Knight check!",
				hintSquare = "g5",
				hintArrow = "g5f7",
			},
		},
	},
	{
		id = "stalemate",
		unit = "mates",
		order = 14,
		title = "Checkmate vs Stalemate",
		subtitle = "Avoid accidental draws & rescue lost games!",
		intro = "STALEMATE happens when a side has NO legal moves and is NOT in check — an instant DRAW! Always keep checking when ahead, and look for stalemate tricks when behind.",
		steps = {
			{
				title = "Avoid the Stalemate Trap!",
				kind = "move",
				fen = "7k/5Q2/5K2/8/8/8/8/8 w - - 0 1",
				acceptMoves = { "f7g7" },
				goal = "Deliver CHECKMATE — do NOT accidentally play Qg6 stalemate!",
				explain = "Kf6 guards g7! Playing Qg7# is checkmate, whereas Qg6 leaves Black with zero moves without check = Draw!",
				hintSquare = "f7",
				hintArrow = "f7g7",
				traps = {
					f7g6 = "Oh no! Qg6 covers g7, g8, and h7 without giving check — that's STALEMATE (Draw)! Play Qg7# instead!",
				},
			},
			{
				title = "Stalemate Rescue (Save a Lost Game!)",
				kind = "move",
				fen = "7k/r3p3/6p1/8/3q4/7p/Q6P/7K w - - 0 1",
				acceptMoves = { "a2g8" },
				goal = "White is down a full Rook and losing badly. Find the sacrifice that forces STALEMATE!",
				explain = "Your King has zero moves (Qd4 guards g1, h3 blocks h2 and covers g2). Play 1. Qg8+! Kxg8 is FORCED stalemate!",
				hintSquare = "a2",
				hintArrow = "a2g8",
			},
		},
	},

	-- =========================================================================
	-- UNIT 4: TACTICS & STRATEGY
	-- =========================================================================
	{
		id = "tactics_fork_pin",
		unit = "tactics",
		order = 15,
		title = "Forks, Pins & Skewers",
		subtitle = "Double attacks & X-ray weapons",
		intro = "Tactics win games! Look for Forks (attacking 2+ targets at once), Pins (freezing a piece to a higher-value target behind it), Skewers (reverse pin on a King), and Discovered Checks.",
		steps = {
			{
				title = "The Royal Knight Fork",
				kind = "move",
				fen = "4k3/3q4/8/8/4N3/8/8/4K3 w - - 0 1",
				acceptMoves = { "e4f6" },
				goal = "Attack BOTH Black's King and Queen with one Knight jump!",
				explain = "1. Nf6+ forks e8 and d7! Black must answer the check, losing the Queen on move 2.",
				hintSquare = "e4",
				hintArrow = "e4f6",
			},
			{
				title = "The Absolute Pin",
				kind = "move",
				fen = "6k1/8/4q3/8/8/8/P7/3B2K1 w - - 0 1",
				acceptMoves = { "d1b3" },
				goal = "Pin Black's Queen directly to the King on g8!",
				explain = "Bb3 pins Qe6 to Kg8 — the Queen cannot escape diagonally because that would expose the King!",
				hintSquare = "d1",
				hintArrow = "d1b3",
			},
			{
				title = "Discovered Check Wins the Queen",
				kind = "move",
				fen = "4k3/8/8/8/q7/8/4N3/4R1K1 w - - 0 1",
				acceptMoves = { "e2c3" },
				goal = "Unleash a discovered check from your e1 Rook while attacking Black's Queen!",
				explain = "1. Nc3+ unleashes Re1+ on the King AND attacks Qa4! Black has no time to save the Queen.",
				hintSquare = "e2",
				hintArrow = "e2c3",
			},
		},
	},
	{
		id = "strategy_endgame",
		unit = "tactics",
		order = 16,
		title = "Opening Principles & Opposition",
		subtitle = "Control the center, castle, and master King+Pawn endgames",
		intro = "Great chess comes down to 3 Golden Opening Rules (Control Center, Develop Knights & Bishops, Castle Early) and knowing King Opposition in the endgame!",
		steps = {
			{
				title = "Control Center & Develop",
				kind = "move",
				fen = "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3",
				acceptMoves = { "f1b5", "f1c4", "d2d4", "b1c3" },
				goal = "Black played 1...e5 2...Nc6. Play a principled developing move (Bc4, Bb5, d4, or Nc3)!",
				explain = "Aim pieces toward the center (e4/d4/e5/d5) and clear your kingside so you can castle early!",
				hintSquare = "f1",
				hintArrow = "f1c4",
			},
			{
				title = "Outflank in King & Pawn Endgames!",
				kind = "move",
				fen = "4k3/8/4K3/4P3/8/8/8/8 w - - 0 1",
				acceptMoves = { "e6d6", "e6f6" },
				goal = "Your King is ahead of the pawn! Do NOT push e6 immediately — step aside to outflank!",
				explain = "1. Kd6 or 1. Kf6 wins cleanly (control e7/f7/d7 first!), whereas 1. e6?? lets Black play Ke7 and hold a DRAW!",
				hintSquare = "e6",
				hintArrow = "e6d6",
				traps = {
					e5e6 = "Careful! Pushing e6+ without clearing the 7th rank allows 1...Ke7 -> stalemate/draw! Step to d6 or f6 first!",
				},
			},
		},
	},
	{
		id = "zwischenzug",
		unit = "tactics",
		order = 17,
		title = "Zwischenzug (In-Between Move)",
		subtitle = "Insert a stronger check or threat before recapturing!",
		intro = "Before automatically recapturing a piece, always ask: do I have an in-between check or mate threat that gains a huge tempo?",
		steps = {
			{
				title = "Throw In the In-Between Check!",
				kind = "move",
				fen = "4r1k1/5ppp/8/8/8/2Q5/5PPP/4R1K1 w - - 0 1",
				acceptMoves = { "e1e8", "c3e5" },
				goal = "Seize the back rank immediately instead of passive play!",
				explain = "1. Rxe8# delivers instant checkmate on the back rank! Checking first changes everything.",
				hintSquare = "e1",
				hintArrow = "e1e8",
			},
			{
				title = "Deflect Before Recapturing",
				kind = "sequence",
				fen = "3r2k1/5ppp/8/4Q3/8/8/5PPP/4R1K1 w - - 0 1",
				line = { "e5e8", "d8e8", "e1e8" },
				goal = "Sacrifice the Queen to drag the defender away from the back rank, then mate!",
				explain = "1. Qe8+ Rxe8 2. Rxe8#! Always check forcing moves first!",
				hintSquare = "e5",
				hintArrow = "e5e8",
			},
		},
	},
	{
		id = "rule_of_square",
		unit = "tactics",
		order = 18,
		title = "Passed Pawns & The Square Rule",
		subtitle = "Race to Queen or intercept a runaway pawn!",
		intro = "Count the squares from a passed pawn to its promotion square: if the enemy King can step inside that square, it catches the pawn; if not, push and promote!",
		steps = {
			{
				title = "Push Outside the Square!",
				kind = "move",
				fen = "8/8/8/P7/8/8/4k3/7K w - - 0 1",
				acceptMoves = { "a5a6" },
				goal = "Your a5 pawn needs 3 steps to reach a8 — Black's King on e2 is way outside the square! Push it!",
				explain = "1. a6 runs straight to a8! Never waste King moves when a passed pawn cannot be caught.",
				hintSquare = "a5",
				hintArrow = "a5a6",
			},
			{
				title = "Build the Pawn Breakthrough",
				kind = "move",
				fen = "8/5ppp/8/5PPP/8/8/7k/5K2 w - - 0 1",
				acceptMoves = { "g5g6" },
				goal = "3 pawns face 3 pawns — play the classic 1. g6 breakthrough sacrifice to force promotion!",
				explain = "After 1. g6! fxg6 2. h6! (or hxg6 2. f6!) one pawn breaks through unavoidably!",
				hintSquare = "g5",
				hintArrow = "g5g6",
			},
		},
	},
	{
		id = "rook_seventh",
		unit = "tactics",
		order = 19,
		title = "Pigs on the Seventh Rank",
		subtitle = "Invade the 7th rank with your Rooks to paralyze the enemy!",
		intro = "A Rook on the 7th rank traps the enemy King on the back rank and attacks every unmoved pawn horizontally.",
		steps = {
			{
				title = "Invade with Tempo",
				kind = "move",
				fen = "6k1/5ppp/8/8/8/8/1R6/5RK1 w - - 0 1",
				acceptMoves = { "b2b7" },
				goal = "Your Rook is already on the open b-file — crash onto the 7th rank to freeze Black's King and eye f7!",
				explain = "1. Rb7 pins down f7 and sets up lethal double-Rook threats on the 7th rank!",
				hintSquare = "b2",
				hintArrow = "b2b7",
			},
			{
				title = "Double Rook Guillotine",
				kind = "move",
				fen = "5k2/R7/8/8/8/8/1R6/6K1 w - - 0 1",
				acceptMoves = { "b2b8" },
				goal = "Ra7 already traps Black's King on the 8th rank! Deliver the finishing Ladder Checkmate!",
				explain = "1. Rb8# seals every escape square cleanly!",
				hintSquare = "b2",
				hintArrow = "b2b8",
			},
		},
	},
	{
		id = "deflection_mastery",
		unit = "tactics",
		order = 20,
		title = "Deflection & Overloading",
		subtitle = "Pull the overworked defender off its post!",
		intro = "When one enemy piece is doing two defensive jobs at once, hit one target to overload it and collapse the defense!",
		steps = {
			{
				title = "Pull the Defender Off d8",
				kind = "sequence",
				fen = "4kb1r/p2n1ppp/4q3/4p1B1/4P3/1Q6/PPP2PPP/2KR4 w - - 0 1",
				line = { "b3b8", "d7b8", "d1d8" },
				goal = "Black's d7 Knight guards d8! Recreate Paul Morphy's 1858 Opera House finish in 2 moves!",
				explain = "1. Qb8+!! Nxb8 2. Rd8# — one of the most famous deflections in chess history!",
				hintSquare = "b3",
				hintArrow = "b3b8",
			},
		},
	},
}

-- Patch Stage 11 Step 2 cleanly with a true 2-move Stockfish-verified sequence:
-- Move Bishop away/block on c4->f1 diagonal (e.g. Bc4xc4? No: 1. Be2 blocks Bc4's check on f1, then 2. O-O!)
STAGES[11].steps[2] = {
	title = "Clear the Attacked Square Before Castling",
	kind = "sequence",
	fen = "rn1qkbnr/ppp1pppp/3p4/8/2b5/4PN2/PPPP1PPP/RNBQK2R w KQkq - 0 1",
	line = { "d2d3", "c4a6", "e1g1" },
	goal = "Black's Bishop on c4 attacks f1, stopping you from castling! Push d3 to block & kick it, then Castle (O-O)!",
	explain = "Pushing d2-d3 blocks the c4-f1 diagonal and chases the Bishop away. On move 2, f1 is safe so O-O becomes legal!",
	hintSquare = "d2",
	hintArrow = "d2d3",
}

function M.listUnits()
	return M.UNITS
end

function M.list()
	return STAGES
end

function M.count()
	return #STAGES
end

function M.get(idOrIdx)
	if type(idOrIdx) == "number" then
		return STAGES[((idOrIdx - 1) % #STAGES) + 1]
	end
	for i = 1, #STAGES do
		if STAGES[i].id == idOrIdx then
			return STAGES[i]
		end
	end
	return nil
end

function M.byUnit(unitId)
	local out = {}
	for i = 1, #STAGES do
		if not unitId or unitId == "all" or STAGES[i].unit == unitId then
			out[#out + 1] = STAGES[i]
		end
	end
	return out
end

function M.validateAll()
	local errs = {}
	for i = 1, #STAGES do
		local st = STAGES[i]
		for si, step in ipairs(st.steps) do
			local pos, ferr = B.fromFEN(step.fen)
			if not pos then
				errs[#errs + 1] = string.format("%s#%d: bad FEN (%s)", st.id, si, tostring(ferr))
			else
				if step.setupMove then
					local sm = FEN.matchUCI(pos, step.setupMove)
					if not sm then
						errs[#errs + 1] = string.format("%s#%d: illegal setupMove %s", st.id, si, tostring(step.setupMove))
					else
						B.applyMove(pos, sm)
					end
				end
				if step.kind == "targets" then
					if not step.targets or #step.targets == 0 then
						errs[#errs + 1] = string.format("%s#%d: missing targets", st.id, si)
					else
						for _, tName in ipairs(step.targets) do
							if not FEN.parseSquare(tName) then
								errs[#errs + 1] = string.format("%s#%d: bad target sq %s", st.id, si, tostring(tName))
							end
						end
					end
				elseif step.kind == "sequence" then
					if not step.line or #step.line == 0 then
						errs[#errs + 1] = string.format("%s#%d: missing line", st.id, si)
					else
						local p2 = B.clone(pos)
						for li, uci in ipairs(step.line) do
							local lm = FEN.matchUCI(p2, uci)
							if not lm then
								errs[#errs + 1] = string.format("%s#%d step %d: illegal %s", st.id, si, li, tostring(uci))
								break
							end
							B.applyMove(p2, lm)
						end
					end
				elseif step.kind == "move" then
					if not step.acceptMoves or #step.acceptMoves == 0 then
						errs[#errs + 1] = string.format("%s#%d: missing acceptMoves", st.id, si)
					else
						for _, uci in ipairs(step.acceptMoves) do
							if not FEN.matchUCI(pos, uci) then
								errs[#errs + 1] = string.format("%s#%d: illegal acceptMove %s", st.id, si, tostring(uci))
							end
						end
					end
				elseif step.kind == "rule" then
					if #Mv.legal(pos) == 0 then
						errs[#errs + 1] = string.format("%s#%d: no legal moves", st.id, si)
					end
				end
			end
		end
	end
	return #errs == 0, errs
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

	-- Castling (supports both Standard Chess and FIDE Chess960 / Fischer Random).
	if pos.castling ~= 0 then
		local cr = pos.castleRooks
		local function tryCastle(kFrom, kTo, rFrom, rTo)
			local kingP = side * P_KING
			local rookP = side * P_ROOK
			if b[kFrom] ~= kingP or b[rFrom] ~= rookP then return end
			local loK = (kFrom < kTo) and kFrom or kTo
			local hiK = (kFrom > kTo) and kFrom or kTo
			for sq = loK, hiK do
				if sq ~= kFrom and sq ~= rFrom and b[sq] ~= 0 then return end
			end
			local loR = (rFrom < rTo) and rFrom or rTo
			local hiR = (rFrom > rTo) and rFrom or rTo
			for sq = loR, hiR do
				if sq ~= kFrom and sq ~= rFrom and b[sq] ~= 0 then return end
			end
			for sq = loK, hiK do
				if B.isSquareAttacked(b, sq, enemy) then return end
			end
			moves[#moves + 1] = { from = kFrom, to = kTo, piece = kingP, cap = 0, capSq = kTo, promo = 0, flag = "c", rfrom = rFrom, rto = rTo }
		end

		if side == 1 and bit.band(pos.castling, 3) ~= 0 then
			local wk = cr and cr.wk or 7
			local wq = cr and cr.wq or 0
			local kFrom = (b[4] == P_KING) and 4 or B.findKing(b, 1)
			if kFrom >= 0 and kFrom <= 7 then
				if bit.band(pos.castling, 1) ~= 0 then tryCastle(kFrom, 6, wk, 5) end
				if bit.band(pos.castling, 2) ~= 0 then tryCastle(kFrom, 2, wq, 3) end
			end
		elseif side == -1 and bit.band(pos.castling, 12) ~= 0 then
			local bk = cr and cr.bk or 63
			local bq = cr and cr.bq or 56
			local kFrom = (b[60] == -P_KING) and 60 or B.findKing(b, -1)
			if kFrom >= 56 and kFrom <= 63 then
				if bit.band(pos.castling, 4) ~= 0 then tryCastle(kFrom, 62, bk, 61) end
				if bit.band(pos.castling, 8) ~= 0 then tryCastle(kFrom, 58, bq, 59) end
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

	-- =========================================================================
	-- Extended Grandmaster Theory Expansion (35+ Deep Variations)
	-- =========================================================================
	{ "C65", "Ruy Lopez: Berlin Wall Endgame", "e2e4 e7e5 g1f3 b8c6 f1b5 g8f6 e1g1 f6e4 d2d4 e4d6 b5c6 d7c6 d4e5 d6f5 d1d8 e8d8" },
	{ "C78", "Ruy Lopez: Arkhangelsk Variation", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 b7b5 a4b3 c8b7" },
	{ "C86", "Ruy Lopez: Worrall Attack", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 d1e2" },
	{ "C92", "Ruy Lopez: Zaitsev System", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 d7d6 c2c3 e8g8 h2h3 c8b7" },
	{ "C95", "Ruy Lopez: Breyer Variation", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 d7d6 c2c3 e8g8 h2h3 c6b8" },
	{ "C98", "Ruy Lopez: Chigorin Closed", "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 d7d6 c2c3 e8g8 h2h3 c6a5 b3c2 c7c5 d2d4 d8c7" },
	{ "C42", "Petrov: Stafford Gambit", "e2e4 e7e5 g1f3 g8f6 f3e5 b8c6" },
	{ "C42", "Petrov: Cochrane Gambit", "e2e4 e7e5 g1f3 g8f6 f3e5 d7d6 e5f7" },
	{ "B22", "Sicilian: Alapin Variation", "e2e4 c7c5 c2c3" },
	{ "B23", "Sicilian: Grand Prix Attack", "e2e4 c7c5 b1c3 b8c6 f2f4" },
	{ "B30", "Sicilian: Rossolimo Attack", "e2e4 c7c5 g1f3 b8c6 f1b5" },
	{ "B33", "Sicilian: Sveshnikov Variation", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g8f6 b1c3 e7e5" },
	{ "B32", "Sicilian: Kalashnikov Variation", "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 e7e5" },
	{ "B41", "Sicilian: Kan / Paulsen", "e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 a7a6" },
	{ "B47", "Sicilian: Taimanov Bastion", "e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 b8c6 b1c3 d8c7" },
	{ "B52", "Sicilian: Moscow Check", "e2e4 c7c5 g1f3 d7d6 f1b5 c8d7" },
	{ "B63", "Sicilian: Richter-Rauzer Attack", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 b8c6 c1g5" },
	{ "B96", "Sicilian: Najdorf Polugaevsky", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6 c1g5 e7e6 f2f4 b7b5" },
	{ "B12", "Caro-Kann: Fantasy Variation", "e2e4 c7c6 d2d4 d7d5 f2f3" },
	{ "B13", "Caro-Kann: Panov-Botvinnik Attack", "e2e4 c7c6 d2d4 d7d5 e4d5 c6d5 c2c4" },
	{ "B18", "Caro-Kann: Classical Mainline", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5" },
	{ "C03", "French: Tarrasch System", "e2e4 e7e6 d2d4 d7d5 b1d2" },
	{ "C10", "French: Rubinstein Variation", "e2e4 e7e6 d2d4 d7d5 b1c3 d5e4" },
	{ "C11", "French: Classical Burn / Steinitz", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6" },
	{ "C18", "French: Winawer Poisoned Pawn", "e2e4 e7e6 d2d4 d7d5 b1c3 f8b4 e4e5 c7c5 a2a3 b4c3 b2c3 g8e7 d1g4" },
	{ "D11", "Slav: Breyer / Chameleon", "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 e2e3" },
	{ "D15", "Slav: Chebanenko (4...a6)", "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 a7a6" },
	{ "D37", "QGD: 5.Bf4 Classical", "d2d4 d7d5 c2c4 e7e6 g1f3 g8f6 b1c3 f8e7 c1f4" },
	{ "D78", "Grunfeld: Russian System", "d2d4 g8f6 c2c4 g7g6 b1c3 d7d5 g1f3 f8g7 d1b3" },
	{ "D90", "Grunfeld: Three Knights / Bf4", "d2d4 g8f6 c2c4 g7g6 b1c3 d7d5 g1f3 f8g7 c1f4" },
	{ "E04", "Catalan: Open Mainline", "d2d4 g8f6 c2c4 e7e6 g2g3 d7d5 f1g2 d5c4 g1f3" },
	{ "E30", "Nimzo-Indian: Leningrad", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 c1g5" },
	{ "E46", "Nimzo-Indian: Reshevsky / O-O", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 e2e3 e8g8" },
	{ "E97", "King's Indian: Mar del Plata", "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 g1f3 e8g8 f1e2 e7e5 e1g1 b8c6 d4d5 c6e7" },
	{ "A70", "Modern Benoni: Classical", "d2d4 g8f6 c2c4 c7c5 d4d5 e7e6 b1c3 e6d5 c4d5 d7d6 e2e4 g7g6" },
	{ "A90", "Dutch: Stonewall Formation", "d2d4 f7f5 c2c4 e7e6 g2g3 g8f6 f1g2 d7d5" },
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
-- src.core.profile
-- ==========================================================================
__CHESS_MODULES["src.core.profile"] = function(require)
--!optimize 2
-- src/core/profile.lua
-- Player Profile, Rapid/Boss Elo Rating Ladder, Rank Titles, Daily Puzzle Streak,
-- and 16 Vault-persisted Achievements.
local M = {}

local TITLES = {
	{ min = 1900, code = "GM",  name = "Grandmaster",      color = { 235, 186, 62 } },
	{ min = 1700, code = "FM",  name = "FIDE Master",      color = { 216, 126, 62 } },
	{ min = 1500, code = "CM",  name = "Candidate Master", color = { 168, 126, 224 } },
	{ min = 1250, code = "TAC", name = "Tactician",        color = { 82, 156, 224 } },
	{ min = 1000, code = "CLB", name = "Club Player",      color = { 88, 179, 104 } },
	{ min = 0,    code = "NOV", name = "Novice",           color = { 154, 164, 184 } },
}

M.ACHIEVEMENTS = {
	{ id = "first_win",      name = "First Victory",     desc = "Win a game against any opponent Bot" },
	{ id = "streak_3",       name = "Hot Streak",        desc = "Win 3 games in a row against Bots or Coaches" },
	{ id = "giant_slayer",   name = "Giant Slayer",      desc = "Defeat an 1850+ Bot (Vex, Atlas, or Aegis)" },
	{ id = "aegis_breaker",  name = "Engine Crusher",    desc = "Defeat Aegis (~2100+)" },
	{ id = "coach_slayer",   name = "Teacher Surpassed", desc = "Beat an Expert Coach (~2100+) in Boss Mode" },
	{ id = "brilliant_mind", name = "Spark of Genius",   desc = "Play a !! Brilliant sacrifice move" },
	{ id = "sharpshooter",   name = "Sharpshooter",      desc = "Finish a reviewed game with 90%+ accuracy" },
	{ id = "clean_sweep",    name = "Blunder-Free",      desc = "Win a 10+ ply reviewed game with 0 blunders" },
	{ id = "puzzle_solver",  name = "Tactical Eye",      desc = "Solve 5+ tactical puzzles" },
	{ id = "rush_5",         name = "Speed Demon",       desc = "Score 5+ in a single Puzzle Rush" },
	{ id = "daily_streak",   name = "Daily Solver",      desc = "Solve the Daily Puzzle" },
	{ id = "scholar_grad",   name = "Chess Scholar",     desc = "Master 5+ Learn Chess stages" },
	{ id = "opening_master", name = "Opening Theorist",  desc = "Reach SRS Level 3+ in an Opening branch" },
	{ id = "endgame_tech",   name = "Endgame Maestro",   desc = "Win an Endgame Drill" },
	{ id = "marathon",       name = "Marathon Battle",   desc = "Finish a game lasting 40+ plies" },
	{ id = "blindfold_ace",  name = "Third Eye",         desc = "Win a game with Blindfold Mode active" },
	{ id = "gauntlet_champ", name = "Gauntlet Champion", desc = "Earn the Grandmaster Crown across all 7 Gauntlet stages" },
	{ id = "master_scholar", name = "Master Annotator",  desc = "Study an Immortal Master Study or save your own chapter" },
	{ id = "chess960_win",   name = "Fischer Random Ace",desc = "Win a Chess960 / Custom Variant match" },
	{ id = "tactician_25",   name = "Puzzle Centurion",  desc = "Solve 25+ tactical puzzles total" },
}

local ACH_BY_ID = {}
for i = 1, #M.ACHIEVEMENTS do
	ACH_BY_ID[M.ACHIEVEMENTS[i].id] = M.ACHIEVEMENTS[i]
end

function M.defaultData()
	return {
		elo = 1200,
		peakElo = 1200,
		games = 0,
		wins = 0,
		losses = 0,
		draws = 0,
		winStreak = 0,
		bestStreak = 0,
		puzzlesSolved = 0,
		dailyStreak = 0,
		lastDailyKey = "",
		achievements = {},
	}
end

function M.normalize(raw)
	local d = M.defaultData()
	if type(raw) == "table" then
		for k, v in pairs(d) do
			if raw[k] ~= nil and type(raw[k]) == type(v) then
				d[k] = raw[k]
			end
		end
	end
	if type(d.achievements) ~= "table" then
		d.achievements = {}
	end
	return d
end

function M.getTitle(elo)
	local r = tonumber(elo) or 1200
	for i = 1, #TITLES do
		if r >= TITLES[i].min then
			return TITLES[i]
		end
	end
	return TITLES[#TITLES]
end

function M.expectedScore(playerElo, oppElo)
	return 1 / (1 + math.pow(10, ((oppElo or 1200) - (playerElo or 1200)) / 400))
end

function M.updateElo(profile, oppElo, score)
	local p = M.normalize(profile)
	local exp = M.expectedScore(p.elo, oppElo)
	local k = (p.games < 20 or p.elo < 1400) and 32 or 24
	local delta = math.floor(k * (score - exp) + 0.5)
	p.elo = math.max(400, p.elo + delta)
	if p.elo > (p.peakElo or 0) then
		p.peakElo = p.elo
	end
	p.games = (p.games or 0) + 1
	if score >= 0.99 then
		p.wins = (p.wins or 0) + 1
		p.winStreak = (p.winStreak or 0) + 1
		if p.winStreak > (p.bestStreak or 0) then
			p.bestStreak = p.winStreak
		end
	elseif score <= 0.01 then
		p.losses = (p.losses or 0) + 1
		p.winStreak = 0
	else
		p.draws = (p.draws or 0) + 1
		p.winStreak = 0
	end
	return p, delta
end

function M.todayKey(unixTs)
	if type(os) == "table" and type(os.date) == "function" then
		return tostring(os.date("!%Y-%m-%d", unixTs))
	end
	return "2026-01-01"
end

function M.pickDailyPuzzle(puzzlesList, dayKey)
	if not puzzlesList or #puzzlesList == 0 then return nil, "" end
	local key = tostring(dayKey or M.todayKey())
	local h = 2166136261
	for i = 1, #key do
		h = (h * 16777619 + string.byte(key, i)) % 2147483647
	end
	local idx = (h % #puzzlesList) + 1
	return puzzlesList[idx], key
end

function M.markDailySolved(profile, dayKey)
	local p = M.normalize(profile)
	local key = tostring(dayKey or M.todayKey())
	local firstToday = (p.lastDailyKey ~= key)
	if firstToday then
		p.dailyStreak = (p.dailyStreak or 0) + 1
		p.lastDailyKey = key
	end
	return p, firstToday
end

function M.unlock(profile, id, ts)
	local p = M.normalize(profile)
	if not ACH_BY_ID[id] or p.achievements[id] ~= nil then
		return p, nil
	end
	p.achievements[id] = tonumber(ts) or os.time()
	return p, ACH_BY_ID[id]
end

function M.unlockedCount(profile)
	local p = M.normalize(profile)
	local n = 0
	for k in pairs(p.achievements) do
		if ACH_BY_ID[k] then n = n + 1 end
	end
	return n, #M.ACHIEVEMENTS
end

function M.evaluateAchievements(profile, ctx)
	local p = M.normalize(profile)
	ctx = ctx or {}
	local newly = {}
	local function try(id, cond)
		if cond and p.achievements[id] == nil and ACH_BY_ID[id] then
			p.achievements[id] = tonumber(ctx.ts) or os.time()
			newly[#newly + 1] = ACH_BY_ID[id]
		end
	end

	try("first_win", (p.wins or 0) >= 1 or (ctx.outcome == "win"))
	try("streak_3", (p.winStreak or 0) >= 3 or (p.bestStreak or 0) >= 3)
	try("giant_slayer", ctx.outcome == "win" and (tonumber(ctx.oppElo) or 0) >= 1850)
	try("aegis_breaker", ctx.outcome == "win" and ctx.botId == "aegis")
	try("coach_slayer", ctx.outcome == "win" and ctx.vsCoach == true)
	try("brilliant_mind", ctx.brilliant == true)
	try("sharpshooter", (tonumber(ctx.accuracy) or 0) >= 90 and (tonumber(ctx.plyCount) or 0) >= 8)
	try("clean_sweep", ctx.won == true and (tonumber(ctx.blunders) or 1) == 0 and (tonumber(ctx.plyCount) or 0) >= 10)
	try("puzzle_solver", (p.puzzlesSolved or 0) >= 5 or (tonumber(ctx.puzzleRating) or 0) >= 1300)
	try("rush_5", (tonumber(ctx.rushScore) or 0) >= 5)
	try("daily_streak", (p.dailyStreak or 0) >= 1 or ctx.dailySolved == true)
	try("scholar_grad", (tonumber(ctx.lessonsDone) or 0) >= 5)
	try("opening_master", ctx.openingMastered == true)
	try("endgame_tech", ctx.endgameWon == true)
	try("marathon", (tonumber(ctx.plyCount) or 0) >= 40)
	try("blindfold_ace", ctx.outcome == "win" and ctx.blindfold == true)
	try("gauntlet_champ", ctx.gauntletCrown == true)
	try("master_scholar", ctx.studyOpened == true)
	try("chess960_win", ctx.outcome == "win" and ctx.variantId ~= nil and ctx.variantId ~= "standard")
	try("tactician_25", (p.puzzlesSolved or 0) >= 25)

	return p, newly
end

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
end

-- ==========================================================================
-- src.core.repertoire
-- ==========================================================================
__CHESS_MODULES["src.core.repertoire"] = function(require)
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

-- Endgame cornering mop-up applied inside search leaves so static EV.evaluate
-- stays 1:1 exact with extractFeatures() while basic mates (KQ/KR/KBN vs K) finish fast.
local function leafEval(pos, weights)
	local score = EV.evaluate(pos, weights)
	local b = pos.board
	local wNonPawn, bNonPawn = 0, 0
	local wB, wN, wBSq = 0, 0, 0
	local bB, bN, bBSq = 0, 0, 0
	local wKSq, bKSq = -1, -1
	for s = 0, 63 do
		local p = b[s]
		if p ~= 0 then
			local pt = B.typeOf(p)
			if pt == B.P_KING then
				if p > 0 then wKSq = s else bKSq = s end
			elseif pt ~= B.P_PAWN then
				local val = (pt == B.P_QUEEN and 900) or (pt == B.P_ROOK and 500) or 320
				if p > 0 then
					wNonPawn = wNonPawn + val
					if pt == B.P_BISHOP then wB = wB + 1; wBSq = s
					elseif pt == B.P_KNIGHT then wN = wN + 1 end
				else
					bNonPawn = bNonPawn + val
					if pt == B.P_BISHOP then bB = bB + 1; bBSq = s
					elseif pt == B.P_KNIGHT then bN = bN + 1 end
				end
			end
		end
	end
	if wKSq ~= -1 and bKSq ~= -1 then
		local wf, wr = wKSq % 8, (wKSq - (wKSq % 8)) / 8
		local bf, br = bKSq % 8, (bKSq - (bKSq % 8)) / 8
		local kingDist = math.abs(wf - bf) + math.abs(wr - br)
		if bNonPawn == 0 and wNonPawn >= 450 and wNonPawn <= 1100 and score >= 300 then
			local bEdge = math.max(math.abs(bf - 3.5), math.abs(br - 3.5))
			score = score + math.floor(bEdge * 18) + (14 - kingDist) * 10
			if wB == 1 and wN == 1 and wNonPawn <= 700 then
				local isLight = (((wBSq % 8) + ((wBSq - (wBSq % 8)) / 8)) % 2) == 1
				local dCorner = isLight and math.min(bf + (7 - br), (7 - bf) + br) or math.min(bf + br, (7 - bf) + (7 - br))
				score = score + (7 - dCorner) * 28
			end
		elseif wNonPawn == 0 and bNonPawn >= 450 and bNonPawn <= 1100 and score <= -300 then
			local wEdge = math.max(math.abs(wf - 3.5), math.abs(wr - 3.5))
			score = score - math.floor(wEdge * 18) - (14 - kingDist) * 10
			if bB == 1 and bN == 1 and bNonPawn <= 700 then
				local isLight = (((bBSq % 8) + ((bBSq - (bBSq % 8)) / 8)) % 2) == 1
				local dCorner = isLight and math.min(wf + (7 - wr), (7 - wf) + wr) or math.min(wf + wr, (7 - wf) + (7 - wr))
				score = score - (7 - dCorner) * 28
			end
		end
	end
	return (pos.side == 1) and score or -score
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
		evalStack = {},
		pathIds = {},
		nodes = 0,
		seldepth = 0,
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
		if ply > ctx.seldepth then ctx.seldepth = ply end

		local key = pos.key
		local idx = Zob.index(key, ctx.mask)
		local qEntry = ctx.tt[idx]
		if qEntry and Zob.equal(qEntry.key, key) and qEntry.depth >= 0 then
			local qVal = scoreFromTT(qEntry.value, ply)
			if qEntry.flag == 0 then return qVal end
			if qEntry.flag == 1 and qVal > alpha then alpha = qVal end
			if qEntry.flag == 2 and qVal < beta then beta = qVal end
			if alpha >= beta then return qVal end
		end

		local myKing = B.findKing(pos.board, pos.side)
		local inCheck = B.isSquareAttacked(pos.board, myKing, -pos.side)
		local stand = nil
		if not inCheck then
			stand = leafEval(pos, weights)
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
				if m.promo == 0 and m._see ~= nil and m._see < 0 then
					-- Skip losing captures in quiescence unless promotion.
				else
					local gain = (m.cap ~= 0 and (VALUES[B.typeOf(m.cap)] or 0) or 0)
						+ (m.promo ~= 0 and (VALUES[B.typeOf(m.promo)] or 0) or 0)
					if stand + gain + 200 >= alpha then
						local prev = B.applyMove(pos, m)
						local ksq = (B.typeOf(m.piece) == B.P_KING) and m.to or myKing
						if not B.isSquareAttacked(pos.board, ksq, pos.side) then
							legalSeen = legalSeen + 1
							local sc = -quiesce(-beta, -alpha, ply + 1)
							B.unmake(pos, m, prev)
							if ctx.timeUp then return alpha end
							if sc >= beta then
								if not qEntry or qEntry.depth <= 0 then
									ctx.tt[idx] = { key = { lo = key.lo, hi = key.hi }, depth = 0, flag = 1, value = scoreToTT(beta, ply), move = m }
								end
								return beta
							end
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
					if sc >= beta then
						if not qEntry or qEntry.depth <= 0 then
							ctx.tt[idx] = { key = { lo = key.lo, hi = key.hi }, depth = 0, flag = 1, value = scoreToTT(beta, ply), move = m }
						end
						return beta
					end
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
		if ply > ctx.seldepth then ctx.seldepth = ply end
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

		-- Internal Iterative Reduction (IIR): shave 1 ply at deeper nodes when no TT move guides ordering
		if depth >= 5 and not ttMove and not inCheck then
			depth = depth - 1
		end

		local ext = (inCheck and ply < maxDepth + 6) and 1 or 0
		local isPV = (beta - alpha) > 1
		local staticEval = nil
		if not inCheck then
			staticEval = leafEval(pos, weights)
		end
		ctx.evalStack[ply] = staticEval
		local prevEval = (ply >= 2) and ctx.evalStack[ply - 2] or nil
		local improving = (not inCheck) and (prevEval == nil or staticEval > prevEval)

		-- Static evaluation pruning (Reverse Futility + Razoring) on shallow non-PV quiet nodes
		if depth <= 2 and not isPV and not inCheck and alpha > -MATE + 500 and beta < MATE - 500 then
			local margin = improving and (145 * depth) or (125 * depth)
			if staticEval - margin >= beta and hasNonPawnMaterial(pos.board, pos.side) then
				return staticEval - margin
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

				-- 7th-rank passed-pawn push extension
				local pushExt = 0
				if B.typeOf(m.piece) == B.P_PAWN and ply < maxDepth + 6 then
					local toRank = (m.to - (m.to % 8)) / 8
					if (m.piece > 0 and toRank == 6) or (m.piece < 0 and toRank == 1) then
						pushExt = 1
					end
				end

				-- Depth <= 2 quiet futility & late move count pruning (skip checking/tactical/first moves)
				if depth <= 2 and not isPV and not inCheck and legalSeen > 1
					and m.cap == 0 and m.promo == 0 and pushExt == 0 and best > -MATE + 500 then
					local lmpLimit = improving and (6 + depth * 5) or (4 + depth * 4)
					local futile = staticEval and (staticEval + (improving and 180 or 145) * depth <= alpha)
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
					local childDepth = nextDepth + pushExt
					if legalSeen == 1 then
						sc = -negamax(childDepth, -beta, -alpha, ply + 1, true, curKey)
					else
						local didReduced = false
						if enableLMR and legalSeen > 3 and depth >= 3 and not inCheck and m.cap == 0 and m.promo == 0 and pushExt == 0 then
							if givesCheck == nil then
								givesCheck = B.isSquareAttacked(pos.board, B.findKing(pos.board, pos.side), -pos.side)
							end
							if not givesCheck then
								local red = (depth >= 6 and legalSeen >= 8) and 2 or 1
								if not improving then red = red + 1 end
								local hp = ctx.history[m.piece]
								local hVal = hp and hp[m.to] or 0
								if hVal >= 6000 then red = math.max(1, red - 1) end
								red = math.min(math.max(0, childDepth - 1), math.max(1, red))
								sc = -negamax(math.max(0, childDepth - red), -alpha - 1, -alpha, ply + 1, true, curKey)
								didReduced = true
							end
						end
						if not didReduced then
							sc = -negamax(childDepth, -alpha - 1, -alpha, ply + 1, true, curKey)
						end
						if sc > alpha and sc < beta and not ctx.timeUp then
							sc = -negamax(childDepth, -beta, -alpha, ply + 1, true, curKey)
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
	return bestMove, bestScore, ctx.nodes, depthReached, pv, bestCands, math.max(depthReached, ctx.seldepth or 0)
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
-- src.core.studies
-- ==========================================================================
__CHESS_MODULES["src.core.studies"] = function(require)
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
end

-- ==========================================================================
-- src.core.trainer
-- ==========================================================================
__CHESS_MODULES["src.core.trainer"] = function(require)
--!optimize 2
-- src/core/trainer.lua
-- Adaptive Puzzle Picker, Tactical Theme Analytics, Endgame Coach Advisor,
-- and Annotated PGN Exporter ([%eval], move quality glyphs, best-move comments).
local B = require("src.core.board")
local FEN = require("src.core.fen")

local M = {}

local function normTheme(t)
	t = tostring(t or "tactic"):lower():gsub("%s+", " ")
	if t == "" then return "tactic" end
	return t
end

-- Adaptive Puzzle Picker: selects the unsolved puzzle closest to targetRating
-- (optionally filtered by tactical theme) with mild random jitter among close fits.
function M.pickAdaptivePuzzle(puzzles, targetRating, solvedMap, themeFilter)
	if type(puzzles) ~= "table" or #puzzles == 0 then return nil, 1 end
	local r = tonumber(targetRating) or 1200
	local solved = (type(solvedMap) == "table") and solvedMap or {}
	local tf = (themeFilter and themeFilter ~= "" and themeFilter ~= "All") and normTheme(themeFilter) or nil

	local bestIdx, bestScore = 1, 1e12
	for i = 1, #puzzles do
		local p = puzzles[i]
		local matchesTheme = (not tf) or normTheme(p.theme):find(tf, 1, true) ~= nil
		if matchesTheme then
			local pr = tonumber(p.rating) or 1200
			local diff = math.abs(pr - r)
			local isSolved = (solved[p.id] == true or solved[i] == true)
			local penalty = isSolved and 8000 or 0
			local score = penalty + diff + ((i * 17) % 13)
			if score < bestScore then
				bestScore = score
				bestIdx = i
			end
		end
	end
	return puzzles[bestIdx], bestIdx
end

-- List unique tactical themes sorted alphabetically (prepended by "All")
function M.listPuzzleThemes(puzzles)
	local seen, list = {}, { "All" }
	if type(puzzles) ~= "table" then return list end
	for i = 1, #puzzles do
		local th = tostring(puzzles[i].theme or "Tactics")
		if th ~= "" and not seen[th] then
			seen[th] = true
			list[#list + 1] = th
		end
	end
	table.sort(list, function(a, b)
		if a == "All" then return true end
		if b == "All" then return false end
		return a < b
	end)
	return list
end

-- Record per-theme puzzle outcome { attempts, solved }
function M.recordThemeResult(themeStats, theme, wasSolved)
	local stats = (type(themeStats) == "table") and themeStats or {}
	local key = tostring(theme or "Tactics")
	local entry = stats[key]
	if type(entry) ~= "table" then
		entry = { attempts = 0, solved = 0 }
		stats[key] = entry
	end
	entry.attempts = (tonumber(entry.attempts) or 0) + 1
	if wasSolved then
		entry.solved = (tonumber(entry.solved) or 0) + 1
	end
	return stats
end

-- Summarize per-theme tactical mastery sorted weakest-first so learners spot leaks fast
function M.summarizeThemeStats(themeStats)
	local rows = {}
	if type(themeStats) ~= "table" then return rows end
	local totalAtt, totalSol = 0, 0
	for k, v in pairs(themeStats) do
		if type(v) == "table" and (tonumber(v.attempts) or 0) > 0 then
			local att = tonumber(v.attempts) or 0
			local sol = tonumber(v.solved) or 0
			totalAtt = totalAtt + att
			totalSol = totalSol + sol
			rows[#rows + 1] = {
				theme = k,
				attempts = att,
				solved = sol,
				accuracy = math.floor((sol / att) * 100 + 0.5),
			}
		end
	end
	table.sort(rows, function(a, b)
		if a.accuracy ~= b.accuracy then return a.accuracy < b.accuracy end
		return a.attempts > b.attempts
	end)
	return rows, totalAtt > 0 and math.floor((totalSol / totalAtt) * 100 + 0.5) or 0
end

local function fmtScore(score, side)
	local ws = (side == B.WHITE) and (score or 0) or -(score or 0)
	if math.abs(ws) >= 900000 then
		local plies = math.max(1, 1000000 - math.abs(ws))
		return string.format("%sM%d", (ws >= 0) and "+" or "-", math.ceil(plies / 2))
	end
	return string.format("%+.2f", ws / 100)
end

-- Endgame Coach Advisor: explains winning plan, key squares, and engine best move
function M.endgameCoachAdvice(Engine, pos, eg)
	if not Engine or not pos then return "Evaluate piece activity, King opposition, and passed pawns." end
	local ana = Engine.analyze(pos, { depth = 4, timeLimit = 0.35 })
	local bestSAN = (ana and ana.pvSAN and ana.pvSAN[1]) or "?"
	local score = ana and ana.score or 0
	local title = (eg and eg.title) or "Endgame Position"
	local goal = (eg and eg.goal) or "Convert advantage cleanly"

	local wKSq = B.findKing(pos.board, B.WHITE)
	local bKSq = B.findKing(pos.board, B.BLACK)
	local kingNote = ""
	if wKSq ~= -1 and bKSq ~= -1 then
		local wf, wr = wKSq % 8, (wKSq - (wKSq % 8)) / 8
		local bf, br = bKSq % 8, (bKSq - (bKSq % 8)) / 8
		local d = math.abs(wf - bf) + math.abs(wr - br)
		if d == 2 and (wf == bf or wr == br) then
			kingNote = " Kings stand in direct opposition!"
		elseif d > 4 then
			kingNote = " Activate your King toward the center/pawn!"
		else
			kingNote = " Keep your King aggressive and shoulder out the enemy King."
		end
	end

	local evalStr = fmtScore(score, pos.side)
	return string.format("[%s] Plan: %s%s Best move: %s (%s)", title, goal, kingNote, bestSAN, evalStr)
end

-- Annotated PGN Exporter: appends Engine [%eval] tags, !?/?? glyphs & best-move notes
function M.exportAnnotatedPGN(Engine, moves, startFEN, reviewData, result, headers)
	local basePos = startFEN and B.fromFEN(startFEN) or B.initialPosition()
	local pos = B.clone(basePos)
	local out = {}
	local hdr = (type(headers) == "table") and headers or {}
	out[#out + 1] = string.format('[Event "%s"]', tostring(hdr.Event or "Chess RBLX Annotated Game"))
	out[#out + 1] = string.format('[Site "%s"]', tostring(hdr.Site or "Chess RBLX Studio"))
	out[#out + 1] = string.format('[White "%s"]', tostring(hdr.White or "White"))
	out[#out + 1] = string.format('[Black "%s"]', tostring(hdr.Black or "Black"))
	out[#out + 1] = string.format('[Result "%s"]', tostring(result or "*"))
	if startFEN and startFEN ~= "" then
		out[#out + 1] = string.format('[FEN "%s"]', tostring(startFEN))
		out[#out + 1] = '[SetUp "1"]'
	end
	out[#out + 1] = ""

	local rev = (type(reviewData) == "table") and reviewData or {}
	local tokens = {}
	for i = 1, #(moves or {}) do
		local m = moves[i]
		local san = FEN.toSAN(pos, m)
		if pos.side == B.WHITE then
			tokens[#tokens + 1] = tostring(pos.fullmove) .. "."
		elseif i == 1 then
			tokens[#tokens + 1] = tostring(pos.fullmove) .. "..."
		end
		local r = rev[i]
		local glyph = ""
		local commentParts = {}
		if r then
			if r.tag == "Brilliant" then glyph = "!!"
			elseif r.tag == "Great" then glyph = "!"
			elseif r.tag == "Inaccuracy" then glyph = "?!"
			elseif r.tag == "Mistake" then glyph = "?"
			elseif r.tag == "Blunder" then glyph = "??"
			end
			if r.evalAfter ~= nil then
				if math.abs(r.evalAfter) >= 28000 then
					local matePlies = math.max(1, 30000 - math.abs(r.evalAfter))
					local mNum = math.ceil(matePlies / 2)
					commentParts[#commentParts + 1] = string.format("[%%eval #%s%d]", (r.evalAfter >= 0) and "" or "-", mNum)
				else
					commentParts[#commentParts + 1] = string.format("[%%eval %.2f]", r.evalAfter / 100)
				end
			end
			if (r.tag == "Mistake" or r.tag == "Blunder") and r.bestSAN and r.bestSAN ~= "" and r.bestSAN ~= san then
				commentParts[#commentParts + 1] = "Best: " .. r.bestSAN
			end
		end
		tokens[#tokens + 1] = san .. glyph
		if #commentParts > 0 then
			tokens[#tokens + 1] = "{ " .. table.concat(commentParts, " ") .. " }"
		end
		B.applyMove(pos, m)
	end
	tokens[#tokens + 1] = tostring(result or "*")
	out[#out + 1] = table.concat(tokens, " ")
	return table.concat(out, "\n")
end

return M
end

-- ==========================================================================
-- src.core.variants
-- ==========================================================================
__CHESS_MODULES["src.core.variants"] = function(require)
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

M.DEFAULT_URL = "https://chess-rblx.tazgamerz7867.workers.dev"

local idSeq = 0

function M.generatePlayerId()
	idSeq = idSeq + 1
	local rnd = math.random(0x1000, 0xffff)
	if type(game) == "userdata" or type(game) == "table" then
		local ok, players = pcall(function() return game:GetService("Players") end)
		if ok and players and players.LocalPlayer then
			local lp = players.LocalPlayer
			local tag = tostring(lp.Name or "plr"):gsub("[^%w_]", ""):sub(1, 14)
			local uid = tostring(lp.UserId or 0)
			if tag ~= "" then
				return string.format("%s_%s_%04x", tag, uid, rnd)
			end
		end
	end
	local tPart = math.floor(((os and os.clock and os.clock() or 0) * 1000) % 65536)
	return string.format("p_%04x%04x_%d", tPart, rnd, idSeq)
end

local function sanitizeName(s, fallback)
	local clean = tostring(s or ""):gsub("[^%w%-%_]", "")
	if clean == "" then return fallback or "default" end
	return clean
end

local function urlEncode(s)
	return tostring(s or ""):gsub("([^%w%-%._~])", function(c)
		return string.format("%%%02X", string.byte(c))
	end)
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
	local playerId = (opts.playerId and tostring(opts.playerId) ~= "") and tostring(opts.playerId) or M.generatePlayerId()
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
		lastChatId = 0,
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

	local function queueFilePath(variant, timeControl)
		return fileDir .. "/_queue_" .. sanitizeName(variant, "standard") .. "_" .. sanitizeName(timeControl, "5+0") .. ".json"
	end

	local function ensureDefaultHttp()
		if adapter.mode == "none" and baseUrl == "" and httpTransport ~= nil then
			baseUrl = M.DEFAULT_URL
			adapter.baseUrl = baseUrl
			refreshMode()
		end
	end

	function adapter.hasHttpTransport()
		return httpTransport ~= nil
	end

	function adapter.configure(cfg)
		if cfg.baseUrl ~= nil then baseUrl = (cfg.baseUrl):gsub("/+$", ""); adapter.baseUrl = baseUrl end
		if cfg.roomId ~= nil then roomId = sanitizeName(cfg.roomId, "default"); adapter.roomId = roomId end
		if cfg.playerId ~= nil and tostring(cfg.playerId) ~= "" then playerId = tostring(cfg.playerId); adapter.playerId = playerId end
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
		adapter.lastChatId = 0
		if not adapter.enabled then return false end
		if adapter.mode == "file" then
			return fs.writeText(roomFilePath(), Storage.encodeJSON({ roomId = roomId, moves = {}, chats = {} }))
		end
		local ok = httpTransport({
			url = baseUrl .. "/rooms/" .. urlEncode(roomId) .. "/reset",
			method = "POST",
			headers = { ["Content-Type"] = "application/json" },
			body = "{}",
		})
		return ok == true
	end

	function adapter.health()
		ensureDefaultHttp()
		if adapter.mode == "file" then
			return true, { ok = true, mode = "file" }
		end
		if not adapter.enabled then
			return false, "no HTTP transport"
		end
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/health",
			method = "GET",
			headers = { ["Accept"] = "application/json" },
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		return true, Storage.decodeJSON(resBody) or { ok = true }
	end

	local lastQueueVariant = "standard"
	local lastQueueTC = "5+0"

	function adapter.joinQueue(qOpts)
		qOpts = qOpts or {}
		ensureDefaultHttp()
		local variant = sanitizeName(qOpts.variant or "standard", "standard")
		local tc = tostring(qOpts.timeControl or "5+0"):gsub("[^%w%+%-_]", "")
		if tc == "" then tc = "5+0" end
		lastQueueVariant = variant
		lastQueueTC = tc

		if adapter.mode == "file" then
			local qPath = queueFilePath(variant, tc)
			local state = { waiting = nil, matches = {} }
			local existing = fs.readText(qPath)
			if existing then
				local parsed = Storage.decodeJSON(existing)
				if type(parsed) == "table" then
					state.waiting = parsed.waiting
					state.matches = (type(parsed.matches) == "table") and parsed.matches or {}
				end
			end
			state.matches[playerId] = nil
			if type(state.waiting) == "table" and state.waiting.playerId and state.waiting.playerId ~= playerId then
				local opp = tostring(state.waiting.playerId)
				local seed = tonumber(state.waiting.seed) or tonumber(qOpts.seed) or math.random(0, 959)
				local rId = sanitizeName("m_" .. opp:sub(1, 6) .. "_" .. playerId:sub(1, 6) .. "_" .. tostring(math.random(1000, 9999)), "match")
				local oppSide = (math.random(0, 1) == 0) and 1 or -1
				if qOpts.forceHostSide == 1 or qOpts.forceHostSide == -1 then
					oppSide = qOpts.forceHostSide
				end
				local mySide = -oppSide
				state.matches[opp] = {
					roomId = rId,
					side = oppSide,
					opponentId = playerId,
					variant = variant,
					timeControl = tc,
					seed = seed,
				}
				state.waiting = nil
				fs.writeText(qPath, Storage.encodeJSON(state))
				return true, {
					ok = true,
					status = "matched",
					roomId = rId,
					side = mySide,
					opponentId = opp,
					variant = variant,
					timeControl = tc,
					seed = seed,
				}
			end
			state.waiting = {
				playerId = playerId,
				variant = variant,
				timeControl = tc,
				seed = tonumber(qOpts.seed) or math.random(0, 959),
			}
			fs.writeText(qPath, Storage.encodeJSON(state))
			return true, {
				ok = true,
				status = "waiting",
				playerId = playerId,
				variant = variant,
				timeControl = tc,
				waiting = 1,
			}
		end

		if adapter.mode ~= "http" then
			return false, "HTTP relay unavailable (executor request() or HttpService required)"
		end
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/queue/join",
			method = "POST",
			headers = { ["Content-Type"] = "application/json" },
			body = Storage.encodeJSON({
				playerId = playerId,
				variant = variant,
				timeControl = tc,
			}),
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		local decoded, err = Storage.decodeJSON(resBody)
		if not decoded then
			return false, err or "invalid queue JSON"
		end
		return true, decoded
	end

	function adapter.pollQueue()
		ensureDefaultHttp()
		if adapter.mode == "file" then
			local qPath = queueFilePath(lastQueueVariant, lastQueueTC)
			local raw = fs.readText(qPath)
			if not raw then return true, { ok = true, status = "idle" } end
			local state = Storage.decodeJSON(raw)
			if type(state) ~= "table" then return true, { ok = true, status = "idle" } end
			if type(state.matches) == "table" and type(state.matches[playerId]) == "table" then
				local match = state.matches[playerId]
				state.matches[playerId] = nil
				fs.writeText(qPath, Storage.encodeJSON(state))
				match.ok = true
				match.status = "matched"
				return true, match
			end
			if type(state.waiting) == "table" and state.waiting.playerId == playerId then
				return true, { ok = true, status = "waiting", waiting = 1 }
			end
			return true, { ok = true, status = "idle" }
		end
		if adapter.mode ~= "http" then
			return false, "HTTP relay unavailable"
		end
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/queue/poll?player=" .. urlEncode(playerId),
			method = "GET",
			headers = { ["Accept"] = "application/json" },
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		local decoded, err = Storage.decodeJSON(resBody)
		if not decoded then
			return false, err or "invalid queue poll JSON"
		end
		return true, decoded
	end

	function adapter.cancelQueue()
		if adapter.mode == "file" then
			local qPath = queueFilePath(lastQueueVariant, lastQueueTC)
			local raw = fs.readText(qPath)
			if raw then
				local state = Storage.decodeJSON(raw)
				if type(state) == "table" then
					if type(state.waiting) == "table" and state.waiting.playerId == playerId then
						state.waiting = nil
					end
					if type(state.matches) == "table" then
						state.matches[playerId] = nil
					end
					fs.writeText(qPath, Storage.encodeJSON(state))
				end
			end
			return true, { ok = true, status = "cancelled" }
		end
		if adapter.mode ~= "http" then
			return false, "not connected"
		end
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/queue/cancel",
			method = "POST",
			headers = { ["Content-Type"] = "application/json" },
			body = Storage.encodeJSON({ playerId = playerId }),
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		return true, Storage.decodeJSON(resBody) or { ok = true, status = "cancelled" }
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
			local state = { roomId = roomId, moves = {}, chats = {} }
			local existing = fs.readText(path)
			if existing then
				local parsed = Storage.decodeJSON(existing)
				if type(parsed) == "table" then
					if type(parsed.moves) == "table" then state.moves = parsed.moves end
					if type(parsed.chats) == "table" then state.chats = parsed.chats end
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

		local url = string.format("%s/rooms/%s/moves?after=%d&player=%s", baseUrl, urlEncode(roomId), since, urlEncode(playerId))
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

	function adapter.sendChat(text, extra)
		if not adapter.enabled then
			return false, "relay not configured"
		end
		local clean = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, 240)
		if clean == "" then
			return false, "empty chat message"
		end
		extra = extra or {}

		if adapter.mode == "file" then
			local path = roomFilePath()
			local state = { roomId = roomId, moves = {}, chats = {} }
			local existing = fs.readText(path)
			if existing then
				local parsed = Storage.decodeJSON(existing)
				if type(parsed) == "table" then
					if type(parsed.moves) == "table" then state.moves = parsed.moves end
					if type(parsed.chats) == "table" then state.chats = parsed.chats end
				end
			end
			local prevId = (#state.chats > 0 and tonumber(state.chats[#state.chats].id)) or 0
			local nextId = prevId + 1
			local msg = {
				id = nextId,
				roomId = roomId,
				playerId = playerId,
				text = clean,
				quickId = extra.quickId or "",
			}
			state.chats[#state.chats + 1] = msg
			if #state.chats > 200 then
				local trimmed = {}
				for i = #state.chats - 199, #state.chats do
					trimmed[#trimmed + 1] = state.chats[i]
				end
				state.chats = trimmed
			end
			local ok, err = fs.writeText(path, Storage.encodeJSON(state))
			if ok and nextId > adapter.lastChatId then
				adapter.lastChatId = nextId
			end
			return ok, ok and msg or err
		end

		local body = Storage.encodeJSON({
			roomId = roomId,
			playerId = playerId,
			text = clean,
			quickId = extra.quickId or "",
		})
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/rooms/" .. urlEncode(roomId) .. "/chat",
			method = "POST",
			headers = { ["Content-Type"] = "application/json" },
			body = body,
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		local decoded = Storage.decodeJSON(resBody)
		local cid = type(decoded) == "table" and (tonumber(decoded.id) or tonumber(decoded.seq)) or nil
		if cid and cid > adapter.lastChatId then
			adapter.lastChatId = cid
		end
		return true, decoded or resBody
	end

	function adapter.pollChat(afterId)
		if not adapter.enabled then
			return nil, "relay not configured"
		end
		local since = afterId or adapter.lastChatId

		if adapter.mode == "file" then
			local raw = fs.readText(roomFilePath())
			if not raw then return {} end
			local data = Storage.decodeJSON(raw)
			if type(data) ~= "table" or type(data.chats) ~= "table" then return {} end
			local out = {}
			for i = 1, #data.chats do
				local msg = data.chats[i]
				local mid = tonumber(msg.id) or tonumber(msg.seq) or 0
				if mid > since then
					if mid > adapter.lastChatId then adapter.lastChatId = mid end
					if not msg.playerId or msg.playerId ~= playerId then
						out[#out + 1] = msg
					end
				end
			end
			return out
		end

		local url = string.format("%s/rooms/%s/chat?after=%d&player=%s", baseUrl, urlEncode(roomId), since, urlEncode(playerId))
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
		local list = (type(data) == "table" and type(data.messages) == "table") and data.messages or (type(data) == "table" and data) or {}
		local out = {}
		for i = 1, #list do
			local msg = list[i]
			if type(msg) == "table" and msg.text then
				local mid = tonumber(msg.id) or tonumber(msg.seq) or 0
				if mid > adapter.lastChatId then adapter.lastChatId = mid end
				if (not msg.playerId or msg.playerId ~= playerId) and mid > since then
					out[#out + 1] = msg
				end
			end
		end
		return out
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
-- optional lua io.open, Studio plugin settings / shared Studio memory fallback,
-- or an isolated in-memory table for tests.
function M.createFS(opts)
	opts = opts or {}
	local envOverride = opts.env
	local studioShared = (type(rawget(_G, "shared")) == "table") and rawget(_G, "shared") or nil
	local memoryStore = opts.memoryStore
	if not memoryStore then
		if studioShared then
			if type(studioShared.__CHESS_RBLX_STUDIO_FS) ~= "table" then
				studioShared.__CHESS_RBLX_STUDIO_FS = {}
			end
			memoryStore = studioShared.__CHESS_RBLX_STUDIO_FS
		else
			memoryStore = {}
		end
	end

	local writeFn = lookupGlobal("writefile", envOverride)
	local readFn = lookupGlobal("readfile", envOverride)
	local isfileFn = lookupGlobal("isfile", envOverride)
	local makefolderFn = lookupGlobal("makefolder", envOverride)
	local isfolderFn = lookupGlobal("isfolder", envOverride)
	local listfilesFn = lookupGlobal("listfiles", envOverride)
	local studioPlugin = lookupGlobal("plugin", envOverride)
	local hasPluginSettings = (studioPlugin ~= nil)
		and (pcall(function() return type(studioPlugin.GetSetting) == "function" and type(studioPlugin.SetSetting) == "function" end))
		and (type(studioPlugin.GetSetting) == "function" and type(studioPlugin.SetSetting) == "function")

	local backend = "memory"
	if opts.disabled ~= true and type(writeFn) == "function" and type(readFn) == "function" then
		backend = "executor_fs"
	elseif opts.useLuaIO and type(io) == "table" and type(io.open) == "function" then
		backend = "lua_io"
	elseif opts.disabled ~= true and hasPluginSettings then
		backend = "studio_plugin"
	end

	local fs = {
		backend = backend,
		supported = (backend == "executor_fs" or backend == "lua_io" or backend == "studio_plugin"),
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
		elseif backend == "studio_plugin" then
			memoryStore[filePath] = content
			local ok, err = pcall(function() studioPlugin:SetSetting("ChessRBLX_FS:" .. filePath, content) end)
			return ok, err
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
		elseif backend == "studio_plugin" then
			local ok, res = pcall(function() return studioPlugin:GetSetting("ChessRBLX_FS:" .. filePath) end)
			if ok and type(res) == "string" then
				return res
			end
			local body = memoryStore[filePath]
			if body == nil then return nil, "file not found: " .. tostring(filePath) end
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
				botMatchups = {},
				coachStats = {},
			},
			history = {},
		},
	}

	local function ensureBotRow(botId)
		if type(vault.data.settings.botMatchups) ~= "table" then
			vault.data.settings.botMatchups = {}
		end
		local map = vault.data.settings.botMatchups
		local id = tostring(botId or "pip")
		local row = map[id]
		if type(row) ~= "table" then
			row = {
				games = 0,
				wins = 0,
				losses = 0,
				draws = 0,
				streak = 0,
				bestStreak = 0,
				lastResult = "*",
				lastPlayedAt = 0,
			}
			map[id] = row
		end
		return row
	end

	local function ensureCoachRow(coachId)
		if type(vault.data.settings.coachStats) ~= "table" then
			vault.data.settings.coachStats = {}
		end
		local map = vault.data.settings.coachStats
		local id = tostring(coachId or "sunny")
		local row = map[id]
		if type(row) ~= "table" then
			row = {
				games = 0,
				wins = 0,
				losses = 0,
				draws = 0,
				movesGraded = 0,
				brilliant = 0,
				great = 0,
				best = 0,
				excellent = 0,
				good = 0,
				book = 0,
				inaccuracy = 0,
				mistake = 0,
				blunder = 0,
				missedMate = 0,
				vsGames = 0,
				vsWins = 0,
				vsLosses = 0,
				vsDraws = 0,
				vsStreak = 0,
				vsBestStreak = 0,
			}
			map[id] = row
		end
		return row
	end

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
		if type(vault.data.settings.botMatchups) ~= "table" then
			vault.data.settings.botMatchups = {}
		end
		if type(vault.data.settings.coachStats) ~= "table" then
			vault.data.settings.coachStats = {}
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
			botId = entry.botId,
			coachId = entry.coachId,
			vsCoach = entry.vsCoach == true,
			mode = entry.mode or "bot",
			plyCount = tonumber(entry.plyCount) or 0,
		}
		if #list > 50 then
			table.remove(list, 1)
		end
		return vault.save()
	end

	function vault.recordBotMatchup(botId, outcome, timestamp)
		local row = ensureBotRow(botId)
		row.games = (row.games or 0) + 1
		if outcome == "win" then
			row.wins = (row.wins or 0) + 1
			row.streak = (row.streak or 0) + 1
			if row.streak > (row.bestStreak or 0) then
				row.bestStreak = row.streak
			end
			row.lastResult = "win"
		elseif outcome == "loss" then
			row.losses = (row.losses or 0) + 1
			row.streak = 0
			row.lastResult = "loss"
		else
			row.draws = (row.draws or 0) + 1
			row.streak = 0
			row.lastResult = "draw"
		end
		row.lastPlayedAt = tonumber(timestamp) or os.time()
		vault.save()
		return row
	end

	function vault.getBotMatchup(botId)
		return ensureBotRow(botId)
	end

	function vault.recordCoachGame(coachId, outcome, vsCoach, timestamp)
		local row = ensureCoachRow(coachId)
		if vsCoach then
			row.vsGames = (row.vsGames or 0) + 1
			if outcome == "win" then
				row.vsWins = (row.vsWins or 0) + 1
				row.vsStreak = (row.vsStreak or 0) + 1
				if row.vsStreak > (row.vsBestStreak or 0) then
					row.vsBestStreak = row.vsStreak
				end
			elseif outcome == "loss" then
				row.vsLosses = (row.vsLosses or 0) + 1
				row.vsStreak = 0
			else
				row.vsDraws = (row.vsDraws or 0) + 1
				row.vsStreak = 0
			end
		else
			row.games = (row.games or 0) + 1
			if outcome == "win" then
				row.wins = (row.wins or 0) + 1
			elseif outcome == "loss" then
				row.losses = (row.losses or 0) + 1
			else
				row.draws = (row.draws or 0) + 1
			end
		end
		row.lastPlayedAt = tonumber(timestamp) or os.time()
		vault.save()
		return row
	end

	function vault.recordCoachGrade(coachId, classId, missedMate)
		local row = ensureCoachRow(coachId)
		row.movesGraded = (row.movesGraded or 0) + 1
		if type(classId) == "string" and row[classId] ~= nil then
			row[classId] = (row[classId] or 0) + 1
		end
		if missedMate then
			row.missedMate = (row.missedMate or 0) + 1
		end
		vault.save()
		return row
	end

	function vault.getCoachStats(coachId)
		return ensureCoachRow(coachId)
	end

	function vault.getCareerSummary()
		local botsMap = vault.data.settings.botMatchups or {}
		local coachesMap = vault.data.settings.coachStats or {}
		local summary = {
			backend = vault.backend,
			savedGames = #vault.data.history,
			botGames = 0,
			botWins = 0,
			botLosses = 0,
			botDraws = 0,
			coachVsGames = 0,
			coachBeatenCount = 0,
			coachVsLosses = 0,
			coachVsDraws = 0,
			coachAssistedGames = 0,
			coachAssistedWins = 0,
			movesGraded = 0,
			brilliancies = 0,
			blunders = 0,
			botMatchups = botsMap,
			coachStats = coachesMap,
		}
		for _, r in pairs(botsMap) do
			if type(r) == "table" then
				summary.botGames = summary.botGames + (r.games or 0)
				summary.botWins = summary.botWins + (r.wins or 0)
				summary.botLosses = summary.botLosses + (r.losses or 0)
				summary.botDraws = summary.botDraws + (r.draws or 0)
			end
		end
		for _, r in pairs(coachesMap) do
			if type(r) == "table" then
				summary.coachVsGames = summary.coachVsGames + (r.vsGames or 0)
				summary.coachBeatenCount = summary.coachBeatenCount + (r.vsWins or 0)
				summary.coachVsLosses = summary.coachVsLosses + (r.vsLosses or 0)
				summary.coachVsDraws = summary.coachVsDraws + (r.vsDraws or 0)
				summary.coachAssistedGames = summary.coachAssistedGames + (r.games or 0)
				summary.coachAssistedWins = summary.coachAssistedWins + (r.wins or 0)
				summary.movesGraded = summary.movesGraded + (r.movesGraded or 0)
				summary.brilliancies = summary.brilliancies + (r.brilliant or 0)
				summary.blunders = summary.blunders + (r.blunder or 0)
			end
		end
		return summary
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
-- Modern Tabbed Roblox ScreenGui Chess Workbench:
--   Tabs: Play | Learn | Openings | Train | Review  (+ "? Guide" Welcome modal)
--   - First-load "Welcome & Learn Chess" onboarding modal persisted in Vault
--   - Play: Eval bar, drag/click board, premoves, ELO pills, clocks, captured balance, review bar
--   - Learn: Interactive 20-stage course (target stars + rule/tactic challenges + trap coaching)
--   - Openings: Anti-rote 5-question Blueprints + Semantic Concept Drills + Branching + SRS
--   - Train: Tactical Puzzles, 3-Min Puzzle Rush (3 strikes), Endgame Drills, Coord & Blindfold
--   - Review: Live Multi-PV, Analyze Game, clickable Eval Graph, Mistake Drills, Vault & Themes
--   - Full Ctrl+K Command Palette & 2P Fair-Play Anti-Cheat Lock preserved
local Engine = require("src.core.engine")
local Win = require("ui-lib.window")
local BoardUI = require("src.ui.board")
local PaletteUI = require("src.ui.palette")
local Mods = require("mods.registry")
local Storage = require("src.storage.storage")
local Relay = require("src.net.relay")

local M = {}

local TIME_CONTROLS = {
	{ id = "untimed", label = "Untimed",             short = "Free",  base = 0,   inc = 0 },
	{ id = "1+0",     label = "1+0 Bullet",          short = "1+0",   base = 60,  inc = 0 },
	{ id = "3+2",     label = "3+2 Blitz",           short = "3+2",   base = 180, inc = 2 },
	{ id = "5+0",     label = "5+0 Blitz",           short = "5+0",   base = 300, inc = 0 },
	{ id = "5+3",     label = "5+3 Fischer Blitz",   short = "5+3",   base = 300, inc = 3 },
	{ id = "10+5",    label = "10+5 Fischer Rapid",  short = "10+5",  base = 600, inc = 5 },
	{ id = "10+0",    label = "10+0 Rapid",          short = "10m",   base = 600, inc = 0, hiddenPill = true },
	{ id = "15+10",   label = "15+10 Fischer Class", short = "15+10", base = 900, inc = 10, hiddenPill = true },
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

local PRESET_SHORTS = {
	beginner = "Pip ~800",
	casual = "Milo ~1320",
	intermediate = "Sora ~1880",
	strong = "Vex ~1920",
	expert = "Aegis ~2190",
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
	local savedPid = relayCfg.playerId or vault.getSetting("relayPlayer", "")
	if savedPid == "" or savedPid == "player1" then
		savedPid = Relay.generatePlayerId()
		pcall(vault.setSetting, "relayPlayer", savedPid)
	end
	local relay = context.relay or Relay.create({
		baseUrl = relayCfg.baseUrl or vault.getSetting("relayUrl", ""),
		roomId = relayCfg.roomId or vault.getSetting("relayRoom", "default"),
		playerId = savedPid,
		transport = relayCfg.transport,
	})

	local currentTheme = Mods.getTheme(context.theme or vault.getSetting("theme", "slate_dark"))
	local currentWeights = Mods.getWeights(context.weights or vault.getSetting("weights", "balanced"))
	local currentPreset = context.preset or vault.getSetting("preset", Engine.DEFAULT_PRESET)
	local botPrefs = {
		customNames = vault.getSetting("customBotNames", {}),
		customCoachNames = vault.getSetting("customCoachNames", {}),
		muted = (context.botChatMuted ~= nil) and (context.botChatMuted == true) or (vault.getSetting("botChatMuted", false) == true),
		lastMessage = "",
		relayChatText = "",
		chatLog = {},
		quickBtns = {},
		lastCoachEval = nil,
		coachStreak = 0,
		lastBotLine = "",
		prevBotScore = nil,
		lastOpeningName = nil,
		vsCoach = (context.vsCoach ~= nil) and (context.vsCoach == true) or (vault.getSetting("vsCoach", false) == true),
		gameRecorded = false,
		profile = Engine.Profile.normalize(vault.getSetting("playerProfile", Engine.Profile.defaultData())),
		variant = Engine.Variants.createState("standard"),
		threatsOn = false,
		dailyPuzzle = nil,
		dailyKey = "",
		blunderGuard = vault.getSetting("blunderGuard", false) == true,
		gauntlet = Engine.Gauntlet.normalize(vault.getSetting("gauntletProgress", nil)),
		gauntletActive = false,
		studyChapters = vault.getSetting("studyChapters", {}),
		activeStudy = nil,
		editor = nil,
		pendingBlunder = nil,
		themeStats = vault.getSetting("puzzleThemeStats", {}),
		solvedPuzzles = vault.getSetting("solvedPuzzles", {}),
		retryPuzzles = vault.getSetting("retryPuzzles", {}),
		puzzleTheme = "All",
		lastSeldepth = 0,
		lastCoachAdvice = "",
		endgameTalked = false,
		comebackTalked = false,
		prevPlayerEval = nil,
		jokeBtn = nil,
		botBtn = nil,
		onlineQueue = nil,
		onlineMatch = nil,
		relayConnection = { status = "connecting", pollFailures = 0 },
	}
	if type(botPrefs.customNames) ~= "table" then botPrefs.customNames = {} end
	if type(botPrefs.customCoachNames) ~= "table" then botPrefs.customCoachNames = {} end
	if type(botPrefs.studyChapters) ~= "table" then botPrefs.studyChapters = {} end
	if type(botPrefs.themeStats) ~= "table" then botPrefs.themeStats = {} end
	if type(botPrefs.solvedPuzzles) ~= "table" then botPrefs.solvedPuzzles = {} end
	if type(botPrefs.retryPuzzles) ~= "table" then botPrefs.retryPuzzles = {} end
	do
		botPrefs.dailyPuzzle, botPrefs.dailyKey = Engine.Profile.pickDailyPuzzle(Engine.Puzzles.list())
		botPrefs.syncAchievements = function(ctx, notifyFn)
			local pNext, newly = Engine.Profile.evaluateAchievements(botPrefs.profile, ctx)
			botPrefs.profile = pNext
			vault.setSetting("playerProfile", botPrefs.profile)
			if newly and #newly > 0 and notifyFn then
				notifyFn("Achievement Unlocked: " .. newly[1].name .. " (" .. newly[1].desc .. ")")
			end
			return newly
		end
		local reqBot = context.bot or context.botId or (context.preset and nil) or vault.getSetting("botId", nil)
		botPrefs.bot = reqBot and Engine.Bots.get(reqBot) or Engine.Bots.forPreset(currentPreset)
		if (context.bot or context.botId) and not context.preset then
			currentPreset = botPrefs.bot.preset
		end
		if context.botName and type(context.botName) == "string" and context.botName ~= "" then
			botPrefs.customNames[botPrefs.bot.id] = context.botName
		end
		local reqCoach = context.coach or context.coachId or vault.getSetting("coachId", "sunny")
		botPrefs.coach = Engine.Coaches.get(reqCoach)
		if context.coachName and type(context.coachName) == "string" and context.coachName ~= "" then
			botPrefs.customCoachNames[botPrefs.coach.id] = context.coachName
		end
		if botPrefs.vsCoach then
			currentPreset = Engine.Coaches.MODEL_PRESET
		end
	end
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
	local learnProgress = vault.getSetting("learnProgress", {})
	if type(learnProgress) ~= "table" then learnProgress = {} end
	local repertoireSRS = vault.getSetting("repertoireSRS", {})
	if type(repertoireSRS) ~= "table" then repertoireSRS = {} end
	local onboardingSeen = vault.getSetting("onboardingSeen", false) == true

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
		title = "Chess.rblx — Modern Chess Platform",
		width = context.width or 900,
		height = context.height or 600,
		minWidth = 580,
		minHeight = 420,
		theme = currentTheme,
	})
	if not win then
		return nil, err
	end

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

	-- Theme tracking lists so setTheme updates every visual element smoothly.
	local themedPanels = {}
	local themedSurfaces = {}
	local themedTexts = {}
	local themedMuted = {}
	local themedAccents = {}

	local function regPanel(f, st) themedPanels[#themedPanels + 1] = { f = f, st = st } end
	local function regSurface(f, st) themedSurfaces[#themedSurfaces + 1] = { f = f, st = st } end
	local function regText(lbl) themedTexts[#themedTexts + 1] = lbl end
	local function regMuted(lbl) themedMuted[#themedMuted + 1] = lbl end
	local function regAccent(lbl) themedAccents[#themedAccents + 1] = lbl end

	local function makeRoundButton(parentFrame, label, size, pos, onClick, isSurface, transient)
		local b = Instance.new("TextButton")
		b.Size = size
		if pos then b.Position = pos end
		b.BackgroundColor3 = Win.color3(isSurface ~= false and currentTheme.surfaceBg or currentTheme.panelBg)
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
		if onClick then
			b.MouseButton1Click:Connect(onClick)
		end
		if not transient then
			regSurface(b, bs)
			regText(b)
		end
		return b, bs
	end

	-- =========================================================================
	-- TOP NAVIGATION BAR (Play | Learn | Openings | Train | Review | ? Guide)
	-- =========================================================================
	local TABS = {
		{ id = "play",     label = "Play" },
		{ id = "learn",    label = "Learn" },
		{ id = "openings", label = "Openings" },
		{ id = "train",    label = "Train" },
		{ id = "review",   label = "Review" },
	}
	local activeTab = "play"
	local tabButtons = { _layout = {} }
	local gns, tabStrip
	do
		local topNav = Instance.new("Frame")
		topNav.Name = "TopNav"
		topNav.Size = UDim2.new(1, -24, 0, 34)
		topNav.Position = UDim2.fromOffset(12, 6)
		topNav.BackgroundColor3 = Win.color3(currentTheme.panelBg)
		topNav.BorderSizePixel = 0
		topNav.Parent = win.body
		local tnc = Instance.new("UICorner")
		tnc.CornerRadius = UDim.new(0, 8)
		tnc.Parent = topNav
		local tns = Instance.new("UIStroke")
		tns.Color = Win.color3(currentTheme.border)
		tns.Thickness = 1
		tns.Parent = topNav
		regPanel(topNav, tns)

		tabStrip = Instance.new("Frame")
		tabStrip.Name = "TabStrip"
		tabStrip.Size = UDim2.new(1, -96, 1, -6)
		tabStrip.Position = UDim2.fromOffset(4, 3)
		tabStrip.BackgroundTransparency = 1
		tabStrip.Parent = topNav

		local tabGrid = Instance.new("UIGridLayout")
		tabGrid.CellSize = UDim2.new(0.192, 0, 1, 0)
		tabGrid.CellPadding = UDim2.new(0.01, 0, 0, 0)
		tabGrid.Parent = tabStrip

		local guideBtn = Instance.new("TextButton")
		guideBtn.Name = "WelcomeGuideButton"
		guideBtn.Size = UDim2.fromOffset(82, 26)
		guideBtn.Position = UDim2.new(1, -86, 0.5, -13)
		guideBtn.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		guideBtn.BorderSizePixel = 0
		guideBtn.Font = Enum.Font.GothamBold
		guideBtn.TextSize = 11
		guideBtn.TextColor3 = Win.color3(currentTheme.accent)
		guideBtn.Text = "? Guide"
		guideBtn.Parent = topNav
		local gnc = Instance.new("UICorner")
		gnc.CornerRadius = UDim.new(0, 6)
		gnc.Parent = guideBtn
		gns = Instance.new("UIStroke")
		gns.Color = Win.color3(currentTheme.accent)
		gns.Thickness = 1
		gns.Parent = guideBtn
		regSurface(guideBtn, nil)
		regAccent(guideBtn)
		tabButtons._guideBtn = guideBtn
		tabButtons._layout.topNav = topNav
		tabButtons._layout.guideBtn = guideBtn
	end
	local guideNavBtn = tabButtons._guideBtn

	-- =========================================================================
	-- MAIN SPLIT WORKBENCH: BoardPane (Left) + Sidebar (Right)
	-- =========================================================================
	local evalWhiteFill, boardHolder
	local statusTitle, metaLabel, openingLabel, clockCapLabel, toastLabel
	local reviewSummaryBox, reviewSummaryLabel, evalGraphFrame
	local evalGraphBars = {}
	local tabPanels = {}
	local playPanel, learnPanel, openingsPanel, trainPanel, reviewPanel
	do
		local leftPane = Instance.new("Frame")
		leftPane.Name = "BoardPane"
		leftPane.Size = UDim2.new(0.57, -14, 1, -54)
		leftPane.Position = UDim2.fromOffset(12, 46)
		leftPane.BackgroundTransparency = 1
		leftPane.Parent = win.body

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
		regPanel(nil, evalStroke)

		evalWhiteFill = Instance.new("Frame")
		evalWhiteFill.Name = "WhiteFill"
		evalWhiteFill.Size = UDim2.fromScale(1, 0.5)
		evalWhiteFill.Position = UDim2.fromScale(0, 0.5)
		evalWhiteFill.BackgroundColor3 = Color3.fromRGB(238, 242, 248)
		evalWhiteFill.BorderSizePixel = 0
		evalWhiteFill.Parent = evalBarBg

		boardHolder = Instance.new("Frame")
		boardHolder.Name = "BoardHolder"
		boardHolder.Size = UDim2.new(1, -20, 1, 0)
		boardHolder.Position = UDim2.fromOffset(20, 0)
		boardHolder.BackgroundTransparency = 1
		boardHolder.Parent = leftPane

		local rightPane = Instance.new("Frame")
		rightPane.Name = "Sidebar"
		rightPane.Size = UDim2.new(0.43, -14, 1, -54)
		rightPane.Position = UDim2.new(0.57, 4, 0, 46)
		rightPane.BackgroundColor3 = Win.color3(currentTheme.panelBg)
		rightPane.BorderSizePixel = 0
		rightPane.Parent = win.body
		tabButtons._layout.leftPane = leftPane
		tabButtons._layout.evalBarBg = evalBarBg
		tabButtons._layout.rightPane = rightPane
		local sideCorner = Instance.new("UICorner")
		sideCorner.CornerRadius = UDim.new(0, 8)
		sideCorner.Parent = rightPane
		local sideStroke = Instance.new("UIStroke")
		sideStroke.Color = Win.color3(currentTheme.border)
		sideStroke.Thickness = 1
		sideStroke.Parent = rightPane
		regPanel(rightPane, sideStroke)

		local sidePad = Instance.new("UIPadding")
		sidePad.PaddingTop = UDim.new(0, 8)
		sidePad.PaddingBottom = UDim.new(0, 8)
		sidePad.PaddingLeft = UDim.new(0, 10)
		sidePad.PaddingRight = UDim.new(0, 10)
		sidePad.Parent = rightPane

		statusTitle = Instance.new("TextLabel")
		statusTitle.Size = UDim2.new(1, 0, 0, 20)
		statusTitle.BackgroundTransparency = 1
		statusTitle.Font = Enum.Font.GothamBold
		statusTitle.TextSize = 14
		statusTitle.TextXAlignment = Enum.TextXAlignment.Left
		statusTitle.TextColor3 = Win.color3(currentTheme.text)
		statusTitle.Text = "White to move"
		statusTitle.Parent = rightPane
		regText(statusTitle)

		metaLabel = Instance.new("TextLabel")
		metaLabel.Size = UDim2.new(1, 0, 0, 26)
		metaLabel.Position = UDim2.fromOffset(0, 20)
		metaLabel.BackgroundTransparency = 1
		metaLabel.Font = Enum.Font.Gotham
		metaLabel.TextSize = 11
		metaLabel.TextWrapped = true
		metaLabel.TextXAlignment = Enum.TextXAlignment.Left
		metaLabel.TextYAlignment = Enum.TextYAlignment.Top
		metaLabel.TextColor3 = Win.color3(currentTheme.mutedText)
		metaLabel.Parent = rightPane
		regMuted(metaLabel)

		openingLabel = Instance.new("TextLabel")
		openingLabel.Name = "OpeningBanner"
		openingLabel.Size = UDim2.new(1, 0, 0, 17)
		openingLabel.Position = UDim2.fromOffset(0, 46)
		openingLabel.BackgroundTransparency = 1
		openingLabel.Font = Enum.Font.GothamBold
		openingLabel.TextSize = 11
		openingLabel.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
		openingLabel.TextXAlignment = Enum.TextXAlignment.Left
		openingLabel.TextColor3 = Win.color3(currentTheme.accent)
		openingLabel.Text = "Opening: Starting Position"
		openingLabel.Parent = rightPane
		regAccent(openingLabel)

		clockCapLabel = Instance.new("TextLabel")
		clockCapLabel.Name = "ClockAndMaterial"
		clockCapLabel.Size = UDim2.new(1, 0, 0, 26)
		clockCapLabel.Position = UDim2.fromOffset(0, 64)
		clockCapLabel.BackgroundTransparency = 1
		clockCapLabel.Font = Enum.Font.Code
		clockCapLabel.TextSize = 10
		clockCapLabel.TextWrapped = true
		clockCapLabel.TextXAlignment = Enum.TextXAlignment.Left
		clockCapLabel.TextYAlignment = Enum.TextYAlignment.Top
		clockCapLabel.TextColor3 = Win.color3(currentTheme.text)
		clockCapLabel.Text = "Untimed | Material: Even"
		clockCapLabel.Parent = rightPane
		regText(clockCapLabel)

		toastLabel = Instance.new("TextLabel")
		toastLabel.Size = UDim2.new(1, 0, 0, 22)
		toastLabel.Position = UDim2.fromOffset(0, 91)
		toastLabel.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		toastLabel.BorderSizePixel = 0
		toastLabel.Font = Enum.Font.GothamMedium
		toastLabel.TextSize = 10
		toastLabel.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
		toastLabel.TextColor3 = Win.color3(currentTheme.accent)
		toastLabel.Text = "Ready — Pick a tab above or Ctrl+K"
		toastLabel.Parent = rightPane
		local tc = Instance.new("UICorner")
		tc.CornerRadius = UDim.new(0, 5)
		tc.Parent = toastLabel
		regSurface(toastLabel, nil)
		regAccent(toastLabel)

		reviewSummaryBox = Instance.new("Frame")
		reviewSummaryBox.Name = "ReviewSummary"
		reviewSummaryBox.Size = UDim2.new(1, 0, 0, 62)
		reviewSummaryBox.Position = UDim2.fromOffset(0, 117)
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
		regSurface(reviewSummaryBox, rss)

		reviewSummaryLabel = Instance.new("TextLabel")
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
		regText(reviewSummaryLabel)

		evalGraphFrame = Instance.new("Frame")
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

		local function makeTabPanel(id)
			local p = Instance.new("Frame")
			p.Name = "Panel_" .. id
			p.Position = UDim2.fromOffset(0, 117)
			p.Size = UDim2.new(1, 0, 1, -117)
			p.BackgroundTransparency = 1
			p.Visible = (id == activeTab)
			p.Parent = rightPane
			tabPanels[id] = p
			return p
		end

		playPanel = makeTabPanel("play")
		learnPanel = makeTabPanel("learn")
		openingsPanel = makeTabPanel("openings")
		trainPanel = makeTabPanel("train")
		reviewPanel = makeTabPanel("review")
	end

	-- =========================================================================
	-- CORE WORKBENCH STATE
	-- =========================================================================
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
	local queueToken = 0
	local clockToken = 0
	local botThinking = false
	local reviewIdx = nil
	local reviewData = nil
	local puzzleState = nil
	local rushState = nil
	local coordState = nil
	local mistakeDrill = nil
	local endgameDrill = nil
	local lessonState = nil
	local repState = nil
	local clockExpiredResult = nil
	local manualGameResult = nil
	local tcObj = getTC(timeControlId)
	local whiteClock = tcObj.base
	local blackClock = tcObj.base
	local boardView
	local analyzeBtn
	local hintBtn
	local undoBtn
	local rematchBtn
	local newGameBtn
	local welcomeVisible = false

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
		if botPrefs and botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			return true
		end
		if not twoPlayerMode or not (relay.enabled and not botPrefs.localGame) then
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
	local refreshPlayPills
	local refreshLearnUI
	local refreshOpeningsUI
	local refreshTrainUI
	local refreshReviewTabUI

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
		local isFull = win.isFullscreen and win.isFullscreen() or false
		local baseTop = isFull and 140 or 117
		local summaryTop = isFull and 216 or 183
		local showSummary = (reviewData ~= nil) and (activeTab == "play" or activeTab == "review")
		if showSummary then
			reviewSummaryBox.Visible = true
			reviewSummaryBox.Position = UDim2.fromOffset(0, baseTop)
			reviewSummaryBox.Size = UDim2.new(1, 0, 0, isFull and 70 or 62)
			reviewSummaryLabel.Text = formatReviewSummaryText(reviewData)
			playPanel.Position = UDim2.fromOffset(0, summaryTop)
			playPanel.Size = UDim2.new(1, 0, 1, -summaryTop)
			reviewPanel.Position = UDim2.fromOffset(0, summaryTop)
			reviewPanel.Size = UDim2.new(1, 0, 1, -summaryTop)
			renderEvalGraph()
		else
			reviewSummaryBox.Visible = false
			reviewSummaryLabel.Text = ""
			playPanel.Position = UDim2.fromOffset(0, baseTop)
			playPanel.Size = UDim2.new(1, 0, 1, -baseTop)
			reviewPanel.Position = UDim2.fromOffset(0, baseTop)
			reviewPanel.Size = UDim2.new(1, 0, 1, -baseTop)
			for i = 1, #evalGraphBars do
				evalGraphBars[i].btn.Visible = false
			end
		end
		for _, id in ipairs({ "learn", "openings", "train" }) do
			local p = tabPanels[id]
			if p then
				p.Position = UDim2.fromOffset(0, baseTop)
				p.Size = UDim2.new(1, 0, 1, -baseTop)
			end
		end
	end

	local function refreshTabStyles()
		local locked = isRelayFairPlayLocked()
		if locked and activeTab ~= "play" then
			activeTab = "play"
		end
		for _, t in ipairs(TABS) do
			local tb = tabButtons[t.id]
			if tb then
				if t.id ~= "play" then
					tb.btn.Visible = not locked
				end
				local on = (t.id == activeTab)
				tb.btn.BackgroundColor3 = Win.color3(on and currentTheme.accent or currentTheme.surfaceBg)
				tb.btn.Font = on and Enum.Font.GothamBold or Enum.Font.GothamMedium
				tb.btn.TextColor3 = Win.color3(currentTheme.text)
				tb.stroke.Color = Win.color3(on and currentTheme.accent or currentTheme.border)
			end
			if tabPanels[t.id] then
				tabPanels[t.id].Visible = (t.id == activeTab)
			end
		end
		refreshReviewPanel()
	end

	function app.setTab(tabId)
		local valid = false
		for _, t in ipairs(TABS) do
			if t.id == tabId then valid = true break end
		end
		if not valid then return false end
		if tabId ~= "play" and isRelayFairPlayLocked() then
			notify("Fair Play: Practice & Analysis tabs unlock after the match finishes")
			return false
		end
		activeTab = tabId
		refreshTabStyles()
		if tabId == "play" and refreshPlayPills then refreshPlayPills()
		elseif tabId == "learn" and refreshLearnUI then refreshLearnUI()
		elseif tabId == "openings" and refreshOpeningsUI then refreshOpeningsUI()
		elseif tabId == "train" and refreshTrainUI then refreshTrainUI()
		elseif tabId == "review" and refreshReviewTabUI then refreshReviewTabUI() end
		return true
	end

	for idx, t in ipairs(TABS) do
		local tb = Instance.new("TextButton")
		tb.Name = "Tab_" .. t.id
		tb.BackgroundColor3 = Win.color3(t.id == activeTab and currentTheme.accent or currentTheme.surfaceBg)
		tb.BorderSizePixel = 0
		tb.Font = Enum.Font.GothamBold
		tb.TextSize = 11
		tb.TextColor3 = Win.color3(currentTheme.text)
		tb.Text = t.label
		tb.LayoutOrder = idx
		tb.Parent = tabStrip
		local tc2 = Instance.new("UICorner")
		tc2.CornerRadius = UDim.new(0, 6)
		tc2.Parent = tb
		local ts2 = Instance.new("UIStroke")
		ts2.Color = Win.color3(t.id == activeTab and currentTheme.accent or currentTheme.border)
		ts2.Thickness = 1
		ts2.Parent = tb
		tb.MouseButton1Click:Connect(function() app.setTab(t.id) end)
		tabButtons[t.id] = { btn = tb, stroke = ts2 }
	end

	-- =========================================================================
	-- =========================================================================
	-- PLAY TAB UI (Side/Mode pills, Bot ELO pills, Clock pills, Moves, Actions)
	-- =========================================================================
	local moveText, reviewBar, btnGrid
	local makeStyledButton
	do
		local playModeRow = Instance.new("Frame")
		playModeRow.Size = UDim2.new(1, 0, 0, 24)
		playModeRow.BackgroundTransparency = 1
		playModeRow.Parent = playPanel
		local playModeGrid = Instance.new("UIGridLayout")
		playModeGrid.CellSize = UDim2.new(0.19, 0, 1, 0)
		playModeGrid.CellPadding = UDim2.new(0.0125, 0, 0, 0)
		playModeGrid.Parent = playModeRow

		local playWhiteBtn, playWhiteStroke = makeRoundButton(playModeRow, "White", UDim2.fromScale(1, 1), nil, function()
			if botPrefs.onlineQueue and botPrefs.onlineQueue.active then app.cancelOnlineQueue(true) end
			local wasLocal = botPrefs.localGame
			if twoPlayerMode and not app.setTwoPlayerMode(false) then return end
			if humanSide ~= Engine.WHITE then app.swapSide() else notify("Playing as White") end
			if wasLocal then app.newGame() end
			refreshPlayPills()
		end)
		playWhiteBtn.Name = "ModeWhiteBtn"
		local playBlackBtn, playBlackStroke = makeRoundButton(playModeRow, "Black", UDim2.fromScale(1, 1), nil, function()
			if botPrefs.onlineQueue and botPrefs.onlineQueue.active then app.cancelOnlineQueue(true) end
			local wasLocal = botPrefs.localGame
			if twoPlayerMode and not app.setTwoPlayerMode(false) then return end
			if humanSide ~= Engine.BLACK then app.swapSide() else notify("Playing as Black") end
			if wasLocal then app.newGame() end
			refreshPlayPills()
		end)
		playBlackBtn.Name = "ModeBlackBtn"
		local playFischerBtn, playFischerStroke = makeRoundButton(playModeRow, "Fischer 960", UDim2.fromScale(1, 1), nil, function()
			app.toggleBobbyFischerMode()
			refreshPlayPills()
		end)
		playFischerBtn.Name = "ModeFischerBtn"
		local playLocalBtn, playLocalStroke = makeRoundButton(playModeRow, "Local 2P", UDim2.fromScale(1, 1), nil, function()
			app.startLocalGame()
		end)
		playLocalBtn.Name = "ModeLocalBtn"
		local playOnlineBtn, playOnlineStroke = makeRoundButton(playModeRow, "Online", UDim2.fromScale(1, 1), nil, function()
			if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
				app.cancelOnlineQueue()
			elseif twoPlayerMode and not botPrefs.localGame then
				if isRelayFairPlayLocked() then
					notify("Resign or finish your active live game before leaving Relay")
				else
					app.setTwoPlayerMode(false)
				end
			else
				app.joinOnlineQueue()
			end
			refreshPlayPills()
		end)
		playOnlineBtn.Name = "ModeOnlineBtn"

		local eloRow = Instance.new("Frame")
		eloRow.Size = UDim2.new(1, 0, 0, 22)
		eloRow.Position = UDim2.fromOffset(0, 28)
		eloRow.BackgroundTransparency = 1
		eloRow.Parent = playPanel
		local eloGrid = Instance.new("UIGridLayout")
		eloGrid.CellSize = UDim2.new(0.188, 0, 1, 0)
		eloGrid.CellPadding = UDim2.new(0.015, 0, 0, 0)
		eloGrid.Parent = eloRow

		local eloPills = {}
		for _, pr in ipairs(Engine.PRESETS) do
			local b, st = makeRoundButton(eloRow, PRESET_SHORTS[pr.id] or pr.id, UDim2.fromScale(1, 1), nil, function()
				app.setPreset(pr.id)
				refreshPlayPills()
			end)
			b.TextSize = 10
			eloPills[pr.id] = { btn = b, stroke = st }
		end

		local tcRow = Instance.new("Frame")
		tcRow.Size = UDim2.new(1, 0, 0, 22)
		tcRow.Position = UDim2.fromOffset(0, 54)
		tcRow.BackgroundTransparency = 1
		tcRow.Parent = playPanel
		local tcGrid = Instance.new("UIGridLayout")
		tcGrid.CellSize = UDim2.new(0.155, 0, 1, 0)
		tcGrid.CellPadding = UDim2.new(0.014, 0, 0, 0)
		tcGrid.Parent = tcRow

		local tcPills = {}
		for _, tcItem in ipairs(TIME_CONTROLS) do
			if not tcItem.hiddenPill then
				local b, st = makeRoundButton(tcRow, tcItem.short, UDim2.fromScale(1, 1), nil, function()
					app.setTimeControl(tcItem.id)
					refreshPlayPills()
				end)
				b.TextSize = 10
				tcPills[tcItem.id] = { btn = b, stroke = st }
			end
		end

		local botCard = Instance.new("Frame")
		botCard.Name = "BotChatCard"
		botCard.Size = UDim2.new(1, 0, 0, 42)
		botCard.Position = UDim2.fromOffset(0, 80)
		botCard.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		botCard.BorderSizePixel = 0
		botCard.Parent = playPanel
		local bcc = Instance.new("UICorner")
		bcc.CornerRadius = UDim.new(0, 6)
		bcc.Parent = botCard
		local bcs = Instance.new("UIStroke")
		bcs.Color = Win.color3(currentTheme.border)
		bcs.Thickness = 1
		bcs.Parent = botCard
		regSurface(botCard, bcs)

		local botAvatar = Instance.new("TextLabel")
		botAvatar.Name = "BotAvatar"
		botAvatar.Size = UDim2.fromOffset(28, 28)
		botAvatar.Position = UDim2.fromOffset(6, 7)
		botAvatar.BackgroundColor3 = Win.color3(botPrefs.coach.color)
		botAvatar.BorderSizePixel = 0
		botAvatar.Font = Enum.Font.GothamBlack
		botAvatar.TextSize = 13
		botAvatar.TextColor3 = Color3.fromRGB(255, 255, 255)
		botAvatar.Text = botPrefs.coach.badge
		botAvatar.Parent = botCard
		local bac = Instance.new("UICorner")
		bac.CornerRadius = UDim.new(1, 0)
		bac.Parent = botAvatar

		local botNameLbl = Instance.new("TextLabel")
		botNameLbl.Name = "BotNameLabel"
		botNameLbl.Size = UDim2.new(1, -180, 0, 14)
		botNameLbl.Position = UDim2.fromOffset(40, 3)
		botNameLbl.BackgroundTransparency = 1
		botNameLbl.Font = Enum.Font.GothamBold
		botNameLbl.TextSize = 10
		botNameLbl.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
		botNameLbl.TextXAlignment = Enum.TextXAlignment.Left
		botNameLbl.TextColor3 = Win.color3(currentTheme.accent)
		botNameLbl.Text = string.format("Coach %s (2100+ AI) · %s", Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]), botPrefs.coach.title)
		botNameLbl.Parent = botCard
		regAccent(botNameLbl)

		local switchCoachBtn = makeRoundButton(botCard, "Coach", UDim2.fromOffset(38, 15), UDim2.new(1, -134, 0, 2), function()
			local allC = Engine.Coaches.list()
			local nextIdx = 1
			for idx, c in ipairs(allC) do
				if c.id == botPrefs.coach.id then
					nextIdx = (idx % #allC) + 1
					break
				end
			end
			app.setCoach(allC[nextIdx].id)
		end)
		switchCoachBtn.Name = "SwitchCoachBtn"
		switchCoachBtn.TextSize = 9

		local renameBtn = makeRoundButton(botCard, "Rename", UDim2.fromOffset(46, 15), UDim2.new(1, -93, 0, 2), function()
			if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
				app.cancelOnlineQueue()
				return
			end
			if not app.palette then return end
			if twoPlayerMode then
				app.palette.openPrompt("Set Relay Room ID (talk & play with friend):", function(rm)
					vault.setSetting("relayRoom", rm)
					relay.configure({ roomId = rm })
					if (relay.enabled and not botPrefs.localGame) then startRelayPoller() end
					refreshBotCard()
					notify("Relay Room: " .. relay.roomId)
				end, {
					initial = relay.roomId,
					placeholder = "room-42",
				})
			else
				app.palette.openPrompt("Give Coach " .. botPrefs.coach.name .. " a custom name:", function(val)
					app.setCoachName(val)
				end, {
					initial = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]),
					placeholder = botPrefs.coach.name,
				})
			end
		end)
		renameBtn.TextSize = 9

		local muteBotBtn = makeRoundButton(botCard, botPrefs.muted and "Muted" or "Chat ON", UDim2.fromOffset(42, 15), UDim2.new(1, -44, 0, 2), function()
			app.toggleBotChat()
		end)
		muteBotBtn.TextSize = 9

		local botMsgLbl = Instance.new("TextLabel")
		botMsgLbl.Name = "BotMessage"
		botMsgLbl.Size = UDim2.new(1, -46, 0, 23)
		botMsgLbl.Position = UDim2.fromOffset(40, 17)
		botMsgLbl.BackgroundTransparency = 1
		botMsgLbl.Font = Enum.Font.Gotham
		botMsgLbl.TextSize = 10
		botMsgLbl.TextWrapped = true
		botMsgLbl.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
		botMsgLbl.TextXAlignment = Enum.TextXAlignment.Left
		botMsgLbl.TextYAlignment = Enum.TextYAlignment.Top
		botMsgLbl.TextColor3 = Win.color3(currentTheme.text)
		botMsgLbl.Text = ""
		botMsgLbl.Parent = botCard
		regText(botMsgLbl)

		botPrefs.card = botCard
		botPrefs.avatar = botAvatar
		botPrefs.nameLbl = botNameLbl
		botPrefs.msgLbl = botMsgLbl
		botPrefs.muteBtn = muteBotBtn
		botPrefs.renameBtn = renameBtn
		botPrefs.switchBtn = switchCoachBtn

		local quickChatRow = Instance.new("Frame")
		quickChatRow.Name = "QuickChatRow"
		quickChatRow.Size = UDim2.new(1, 0, 0, 22)
		quickChatRow.Position = UDim2.fromOffset(0, 126)
		quickChatRow.BackgroundTransparency = 1
		quickChatRow.Parent = playPanel
		local qcGrid = Instance.new("UIGridLayout")
		qcGrid.CellSize = UDim2.new(0.155, 0, 1, 0)
		qcGrid.CellPadding = UDim2.new(0.014, 0, 0, 0)
		qcGrid.Parent = quickChatRow

		for idx, qc in ipairs(Engine.Coaches.QUICK_CHATS) do
			local qIdx = idx
			local qBtn = makeRoundButton(quickChatRow, qc.short, UDim2.fromScale(1, 1), nil, function()
				local item = twoPlayerMode and Engine.Bots.QUICK_CHATS[qIdx] or Engine.Coaches.QUICK_CHATS[qIdx]
				if item then
					app.sendChat(item.text, item.id)
				end
			end)
			qBtn.Name = "QuickChat_" .. tostring(idx)
			qBtn.TextSize = 10
			botPrefs.quickBtns[idx] = qBtn
		end
		local jokeBtn = makeRoundButton(quickChatRow, "Joke!", UDim2.fromScale(1, 1), nil, function()
			app.tellJoke()
		end)
		jokeBtn.Name = "QuickChat_5"
		jokeBtn.TextSize = 10
		botPrefs.jokeBtn = jokeBtn
		local sayBtn = makeRoundButton(quickChatRow, "Say...", UDim2.fromScale(1, 1), nil, function()
			if app.palette then
				local titleTxt = twoPlayerMode and ("Talk in 2P Relay room '" .. relay.roomId .. "':") or ("Say something to " .. Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id]) .. ":")
				app.palette.openPrompt(titleTxt, function(txt)
					app.sendChat(txt)
				end, {
					placeholder = twoPlayerMode and "Type a message to your opponent..." or "Nice move! / Good luck!",
				})
			end
		end)
		sayBtn.Name = "QuickChat_Say"
		sayBtn.TextSize = 10

		local moveScroll = Instance.new("ScrollingFrame")
		moveScroll.Name = "MoveList"
		moveScroll.Size = UDim2.new(1, 0, 1, -248)
		moveScroll.Position = UDim2.fromOffset(0, 152)
		moveScroll.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		moveScroll.BorderSizePixel = 0
		moveScroll.ScrollBarThickness = 5
		moveScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		moveScroll.CanvasSize = UDim2.fromOffset(0, 0)
		moveScroll.Parent = playPanel
		local msc = Instance.new("UICorner")
		msc.CornerRadius = UDim.new(0, 6)
		msc.Parent = moveScroll
		regSurface(moveScroll, nil)

		moveText = Instance.new("TextLabel")
		moveText.Size = UDim2.new(1, -12, 0, 0)
		moveText.Position = UDim2.fromOffset(6, 6)
		moveText.AutomaticSize = Enum.AutomaticSize.Y
		moveText.BackgroundTransparency = 1
		moveText.Font = Enum.Font.Code
		moveText.TextSize = 11
		moveText.TextWrapped = true
		moveText.TextXAlignment = Enum.TextXAlignment.Left
		moveText.TextYAlignment = Enum.TextYAlignment.Top
		moveText.TextColor3 = Win.color3(currentTheme.text)
		moveText.Text = "(No moves yet)"
		moveText.Parent = moveScroll
		regText(moveText)

		reviewBar = Instance.new("Frame")
		reviewBar.Name = "ReviewBar"
		reviewBar.Size = UDim2.new(1, 0, 0, 24)
		reviewBar.Position = UDim2.new(0, 0, 1, -94)
		reviewBar.BackgroundTransparency = 1
		reviewBar.Parent = playPanel
		local reviewLayout = Instance.new("UIGridLayout")
		reviewLayout.CellSize = UDim2.new(0.235, 0, 1, 0)
		reviewLayout.CellPadding = UDim2.new(0.02, 0, 0, 0)
		reviewLayout.Parent = reviewBar

		btnGrid = Instance.new("Frame")
		btnGrid.Size = UDim2.new(1, 0, 0, 64)
		btnGrid.Position = UDim2.new(0, 0, 1, -66)
		btnGrid.BackgroundTransparency = 1
		btnGrid.Parent = playPanel
		local btnLayout = Instance.new("UIGridLayout")
		btnLayout.CellSize = UDim2.new(0.238, 0, 0, 29)
		btnLayout.CellPadding = UDim2.new(0.016, 0, 0, 6)
		btnLayout.Parent = btnGrid

		tabButtons._layout.playModeRow = playModeRow
		tabButtons._layout.eloRow = eloRow
		tabButtons._layout.tcRow = tcRow
		tabButtons._layout.quickChatRow = quickChatRow
		tabButtons._layout.moveScroll = moveScroll
		tabButtons._layout.btnLayout = btnLayout
		tabButtons._layout.eloPills = eloPills
		tabButtons._layout.tcPills = tcPills
		tabButtons._layout.playBtns = { playWhiteBtn, playBlackBtn, playFischerBtn, playLocalBtn, playOnlineBtn }
		tabButtons._layout.sayBtn = sayBtn
		tabButtons._layout.quickChatRow = quickChatRow

		makeStyledButton = function(parentFrame, label, onClick)
			local b = makeRoundButton(parentFrame, label, UDim2.fromScale(1, 1), nil, onClick, true)
			return b
		end

		refreshPlayPills = function()
			local function markPill(btn, st, active)
				btn.BackgroundColor3 = Win.color3(active and currentTheme.accent or currentTheme.surfaceBg)
				st.Color = Win.color3(active and currentTheme.accent or currentTheme.border)
			end
			local queueing = (botPrefs.onlineQueue ~= nil and botPrefs.onlineQueue.active == true)
			local isFischer = (botPrefs.variant and botPrefs.variant.id == "chess960")
			playOnlineBtn.Text = queueing and "Queueing..." or (twoPlayerMode and not botPrefs.localGame and "Live 2P" or "Online")
			markPill(playWhiteBtn, playWhiteStroke, (not twoPlayerMode) and (not queueing) and humanSide == Engine.WHITE)
			markPill(playBlackBtn, playBlackStroke, (not twoPlayerMode) and (not queueing) and humanSide == Engine.BLACK)
			markPill(playFischerBtn, playFischerStroke, isFischer)
			markPill(playLocalBtn, playLocalStroke, twoPlayerMode and botPrefs.localGame)
			markPill(playOnlineBtn, playOnlineStroke, queueing or (twoPlayerMode and not botPrefs.localGame))
			for id, entry in pairs(eloPills) do
				markPill(entry.btn, entry.stroke, id == currentPreset)
			end
			for id, entry in pairs(tcPills) do
				markPill(entry.btn, entry.stroke, id == timeControlId)
			end
		end
	end

	-- =========================================================================
	-- POSITION HELPERS & EVAL BAR
	-- =========================================================================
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
		if tabButtons._layout and tabButtons._layout.evalBarBg then
			tabButtons._layout.evalBarBg.Visible = not locked
		end
		if undoBtn then
			undoBtn.Visible = not locked
		end
		if rematchBtn then
			rematchBtn.Visible = (not locked) or over
		end
		if newGameBtn then
			local inLiveMatch = (botPrefs and ((botPrefs.onlineQueue and botPrefs.onlineQueue.active) or (botPrefs.onlineMatch ~= nil and not over)))
			newGameBtn.Visible = not inLiveMatch
		end
		if botPrefs and botPrefs.botBtn then
			botPrefs.botBtn.Visible = not locked
		end
		if analyzeBtn then
			analyzeBtn.Visible = not locked
			if analysisMode then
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
			hintBtn.Visible = not locked
			if over and #historyMoves > 0 then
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

	local function pushChatLog(fromName, text, kind)
		botPrefs.chatLog[#botPrefs.chatLog + 1] = {
			from = tostring(fromName or "System"),
			text = tostring(text or ""),
			kind = kind or "system",
		}
		if #botPrefs.chatLog > 40 then
			table.remove(botPrefs.chatLog, 1)
		end
	end

	local function refreshBotCard()
		local qcPool = twoPlayerMode and Engine.Bots.QUICK_CHATS or Engine.Coaches.QUICK_CHATS
		for i = 1, #botPrefs.quickBtns do
			local btn = botPrefs.quickBtns[i]
			if btn and qcPool[i] then
				btn.Text = qcPool[i].short
			end
		end
		if botPrefs.botBtn then
			if twoPlayerMode then
				botPrefs.botBtn.Text = "2P Mode"
			elseif botPrefs.vsCoach then
				botPrefs.botBtn.Text = "VS Coach"
			else
				local bName = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])
				botPrefs.botBtn.Text = "Bot: " .. bName:sub(1, 6)
			end
		end

		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			if botPrefs.avatar then
				botPrefs.avatar.BackgroundColor3 = Win.color3(currentTheme.accent)
				botPrefs.avatar.Text = "Q"
			end
			if botPrefs.nameLbl then
				local vTag = (botPrefs.onlineQueue.variant == "chess960") and "Fischer 960" or "Standard"
				botPrefs.nameLbl.Text = string.format("Online Queue · %s · %s", vTag, tostring(botPrefs.onlineQueue.timeControl or "5+0"))
			end
			if botPrefs.switchBtn then botPrefs.switchBtn.Visible = false end
			if botPrefs.renameBtn then botPrefs.renameBtn.Visible = true; botPrefs.renameBtn.Text = "Cancel" end
			if botPrefs.muteBtn then botPrefs.muteBtn.Visible = false end
			if botPrefs.msgLbl then
				local q = botPrefs.onlineQueue
				if q.connection == "retrying" then
					botPrefs.msgLbl.Text = "Connection interrupted. Retrying search; tap Cancel to stop."
				elseif q.connection == "connecting" then
					botPrefs.msgLbl.Text = "Connecting to matchmaking... Tap Cancel to stop."
				else
					botPrefs.msgLbl.Text = string.format("Searching (%d waiting). Tap Cancel to stop.", q.waiting or 1)
				end
			end
			if tabButtons._layout and tabButtons._layout.quickChatRow then
				tabButtons._layout.quickChatRow.Visible = false
			end
			return
		end
		if botPrefs.renameBtn then botPrefs.renameBtn.Visible = true end
		if botPrefs.muteBtn then botPrefs.muteBtn.Visible = true end
		if tabButtons._layout and tabButtons._layout.quickChatRow then
			tabButtons._layout.quickChatRow.Visible = true
		end

		if twoPlayerMode then
			if botPrefs.localGame then
				if botPrefs.avatar then botPrefs.avatar.Text = "2P" end
				if botPrefs.nameLbl then botPrefs.nameLbl.Text = "Same-device chess · White vs Black" end
				if botPrefs.msgLbl then botPrefs.msgLbl.Text = "Take turns on this device. Resign ends the current side's game." end
				if botPrefs.switchBtn then botPrefs.switchBtn.Visible = false end
				if botPrefs.renameBtn then botPrefs.renameBtn.Visible = false end
				if botPrefs.muteBtn then botPrefs.muteBtn.Visible = false end
				if tabButtons._layout and tabButtons._layout.quickChatRow then tabButtons._layout.quickChatRow.Visible = false end
				return
			end
			if botPrefs.avatar then
				botPrefs.avatar.BackgroundColor3 = Win.color3(currentTheme.accent)
				botPrefs.avatar.Text = "2P"
			end
			if botPrefs.nameLbl then
				local modeTag = (relay.enabled and not botPrefs.localGame) and (relay.mode == "file" and "Local 2P" or "Live Relay") or "Offline 2P"
				local oppTag = (botPrefs.onlineMatch and botPrefs.onlineMatch.opponentId) and (" vs " .. tostring(botPrefs.onlineMatch.opponentId)) or ""
				botPrefs.nameLbl.Text = string.format("Room: %s%s · %s", tostring(relay.roomId or "default"), oppTag, modeTag)
			end
			if botPrefs.switchBtn then
				botPrefs.switchBtn.Visible = false
			end
			if botPrefs.renameBtn then
				botPrefs.renameBtn.Text = "Room"
			end
			if botPrefs.muteBtn then
				botPrefs.muteBtn.Text = botPrefs.muted and "Muted" or "Chat ON"
			end
			if botPrefs.msgLbl then
				local connection = botPrefs.relayConnection
				if (relay.enabled and not botPrefs.localGame) and connection.resignStatus == "unconfirmed" then
					botPrefs.msgLbl.Text = "Resign delivery unconfirmed. Opponent may not see it."
				elseif (relay.enabled and not botPrefs.localGame) and connection.moveUnconfirmed then
					botPrefs.msgLbl.Text = "Move delivery unconfirmed. Game may be out of sync."
				elseif (relay.enabled and not botPrefs.localGame) and connection.moveStatus == "sending" then
					botPrefs.msgLbl.Text = "Sending move to relay..."
				elseif (relay.enabled and not botPrefs.localGame) and connection.status == "retrying" then
					botPrefs.msgLbl.Text = "Relay unreachable. Retrying; opponent status unknown."
				elseif botPrefs.muted then
					botPrefs.msgLbl.Text = "(Chat muted — click 'Chat ON' to enable)"
				elseif botPrefs.relayChatText ~= "" then
					botPrefs.msgLbl.Text = botPrefs.relayChatText
				else
					botPrefs.msgLbl.Text = (relay.enabled and not botPrefs.localGame)
						and (connection.status == "reachable" and "Relay reachable. Opponent status unknown." or "Connecting to relay...")
						or "Configure Relay URL or Local File Relay to chat live!"
				end
			end
			return
		end

		local c = botPrefs.coach
		local custom = botPrefs.customCoachNames[c.id]
		local cName = Engine.Coaches.displayName(c, custom)
		if botPrefs.avatar then
			botPrefs.avatar.BackgroundColor3 = Win.color3(c.color)
			botPrefs.avatar.Text = (custom and custom ~= "" and custom:sub(1, 1):upper()) or c.badge
		end
		if botPrefs.nameLbl then
			if botPrefs.vsCoach then
				local cs = vault.getCoachStats(c.id)
				botPrefs.nameLbl.Text = string.format("VS Coach %s (2100+ Boss) · Beat %dx (%d-%d-%d)", cName, cs.vsWins or 0, cs.vsWins or 0, cs.vsLosses or 0, cs.vsDraws or 0)
			else
				local bm = vault.getBotMatchup(botPrefs.bot.id)
				local bName = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])
				botPrefs.nameLbl.Text = string.format("Coach %s (2100+ AI) · %s %d-%d-%d", cName, bName, bm.wins or 0, bm.losses or 0, bm.draws or 0)
			end
		end
		if botPrefs.switchBtn then
			botPrefs.switchBtn.Visible = true
		end
		if botPrefs.renameBtn then
			botPrefs.renameBtn.Text = "Rename"
		end
		if botPrefs.muteBtn then
			botPrefs.muteBtn.Text = botPrefs.muted and "Muted" or "Chat ON"
		end
		if botPrefs.msgLbl then
			botPrefs.msgLbl.Text = botPrefs.muted and "(Coach messages muted — click 'Chat ON' to enable)" or (botPrefs.lastMessage or "")
		end
	end

	local function emitCoachReaction(event, ctx)
		if not botPrefs or not botPrefs.coach then return nil end
		local args = {}
		if type(ctx) == "table" then
			for k, v in pairs(ctx) do args[k] = v end
		end
		args.customName = botPrefs.customCoachNames[botPrefs.coach.id]
		args.botName = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])
		args.botElo = botPrefs.bot.elo
		args.ply = args.ply or #historyMoves
		local msg = Engine.Coaches.comment(botPrefs.coach, event, args)
		if msg and msg ~= "" then
			botPrefs.lastMessage = msg
			if event ~= "greeting" then
				local cName = Engine.Coaches.displayName(botPrefs.coach, args.customName)
				pushChatLog("Coach " .. cName, msg, "coach")
			end
			refreshBotCard()
		end
		return msg
	end

	local function emitBotBanter(event, ctx)
		if not botPrefs or not botPrefs.bot or twoPlayerMode then return nil end
		local args = {}
		if type(ctx) == "table" then
			for k, v in pairs(ctx) do args[k] = v end
		end
		args.customName = botPrefs.customNames[botPrefs.bot.id]
		args.ply = args.ply or #historyMoves
		local msg, bucket = Engine.Bots.react(botPrefs.bot, event, args)
		if msg and msg ~= "" then
			botPrefs.lastBotLine = msg
			if event ~= "greeting" then
				local bName = Engine.Bots.displayName(botPrefs.bot, args.customName)
				pushChatLog(bName, msg, "bot")
			end
		end
		return msg, bucket
	end

	local function enforceRelayFairPlay(quiet)
		if isRelayFairPlayLocked() then
			local cleared = false
			if analysisMode then
				analysisMode = false
				analysisToken = analysisToken + 1
				analysisLineText = ""
				lastTelemetry = { score = 0, depth = 0, nodes = 0 }
				cleared = true
			end
			if botPrefs and botPrefs.threatsOn then
				botPrefs.threatsOn = false
				cleared = true
			end
			if boardView then
				boardView.clearArrow()
				boardView.clearCueSquares()
				boardView.clearHintHighlight()
			end
			if cleared and not quiet then
				notify("Fair Play Lock ON — Hints & Analysis hidden until Game Over")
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
		elseif lessonState and lessonState.active then
			local step = lessonState.stage.steps[lessonState.stepIdx]
			statusTitle.Text = string.format("Learn: %s (%d/%d)", lessonState.stage.title, lessonState.stepIdx, #lessonState.stage.steps)
			if lessonState.completed then
				statusTitle.Text = "Stage Mastered: " .. lessonState.stage.title
			elseif step and step.title then
				statusTitle.Text = string.format("%s · %s", lessonState.stage.title, step.title)
			end
		elseif repState and repState.active then
			local modeTxt = (repState.mode == "blueprint") and "Blueprint"
				or (repState.mode == "tour" and "Guided Tour" or "Concept Drill")
			statusTitle.Text = string.format("%s · %s", repState.course.name:match("^[^%(]+") or repState.course.id, modeTxt)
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
		elseif status == "koth" then
			statusTitle.Text = "King of the Hill! (" .. tostring(result) .. ")"
		elseif status == "threecheck" then
			statusTitle.Text = "Three-Check Win! (" .. tostring(result) .. ")"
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
		local pRank = Engine.Profile.getTitle(botPrefs.profile.elo)
		local pTag = string.format("[%s %d]", pRank.code, botPrefs.profile.elo)
		if analysisMode then
			modeLabel = pTag .. " Analysis Engine (" .. presetObj.id .. ")"
		elseif twoPlayerMode then
			modeLabel = pTag .. " 2P " .. (relay.mode == "file" and "File" or "Relay") .. " (" .. relay.roomId .. ")"
		elseif lessonState and lessonState.active then
			modeLabel = string.format("Interactive Lesson · Step %d/%d", lessonState.stepIdx, #lessonState.stage.steps)
		elseif repState and repState.active then
			local card = repState.activeLine and Engine.Repertoire.getCard(repertoireSRS, repState.activeLine.id) or nil
			modeLabel = card and string.format("%s · SRS Lv %d · Streak %d", repState.course.eco, card.level or 0, card.streak or 0) or repState.course.eco
		else
			local youColor = (humanSide == Engine.WHITE) and "W" or "B"
			local coachDisplay = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id])
			if botPrefs.vsCoach then
				local cs = vault.getCoachStats(botPrefs.coach.id)
				modeLabel = string.format("%s You: %s | VS Coach %s (~2100+) · Beat %dx", pTag, youColor, coachDisplay, cs.vsWins or 0)
			else
				local botDisplay = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])
				local bm = vault.getBotMatchup(botPrefs.bot.id)
				modeLabel = string.format("%s You: %s | vs %s (~%d · %d-%d-%d)", pTag, youColor, botDisplay, botPrefs.bot.elo, bm.wins or 0, bm.losses or 0, bm.draws or 0)
			end
		end

		local whiteEval = (cur.side == Engine.WHITE) and (lastTelemetry.score or 0) or -(lastTelemetry.score or 0)
		local activeReviewIdx = (reviewIdx ~= nil) and reviewIdx or #historyMoves
		if not locked and reviewData and reviewData.moves[activeReviewIdx] and not analysisMode then
			whiteEval = reviewData.moves[activeReviewIdx].afterWhiteCp or whiteEval
		end
		updateEvalBar(whiteEval, locked)

		if locked then
			metaLabel.Text = (botPrefs.onlineQueue and botPrefs.onlineQueue.active)
				and string.format("Online Queue (%s · %s)\nFair Play Lock · Hints hidden", tostring(botPrefs.onlineQueue.variant), tostring(botPrefs.onlineQueue.timeControl))
				or string.format("%s · Fair Play Lock\nEval & Hints unlock at Game Over", modeLabel)
		else
			local evalStr
			if math.abs(whiteEval) >= 900000 then
				local plies = math.max(1, 1000000 - math.abs(whiteEval))
				evalStr = (whiteEval > 0 and "+M" or "-M") .. tostring(math.ceil(plies / 2))
			else
				evalStr = string.format("%+.2f", whiteEval / 100)
			end

			if analysisMode and analysisLineText ~= "" then
				metaLabel.Text = string.format("Eval %s (d%d) · %s", evalStr, lastTelemetry.depth or 0, analysisLineText)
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
			openingLabel.Text = string.format("Coords: %d | Best: %d | %.0fs", coordState.score, coordBest, math.max(0, coordState.timeLeft))
		elseif lessonState and lessonState.active then
			local step = lessonState.stage.steps[lessonState.stepIdx]
			if step and step.kind == "targets" then
				openingLabel.Text = string.format("Stars left: %d | Moves: %d (Par %d)", #lessonState.targets, lessonState.movesMade, step.parMoves or 1)
			else
				openingLabel.Text = string.format("Lesson: %s · %s", lessonState.stage.title, lessonState.stage.subtitle)
			end
		elseif repState and repState.active then
			local lnName = repState.activeLine and repState.activeLine.name or "Blueprint"
			openingLabel.Text = string.format("%s · %s", repState.course.eco, lnName)
		elseif mistakeDrill and mistakeDrill.active then
			local curItem = mistakeDrill.items[mistakeDrill.index]
			openingLabel.Text = string.format("Mistake #%d: You played %s (%s) — fix it!", curItem.ply, curItem.badSAN, curItem.label)
		elseif rushState and rushState.active then
			openingLabel.Text = string.format("Rush: %d (Best %d) · %.0fs · %s", rushState.score, puzzleRushBest, math.max(0, rushState.timeLeft), puzzleState and puzzleState.puzzle.theme or "")
		elseif puzzleState and puzzleState.active then
			local p = puzzleState.puzzle
			openingLabel.Text = string.format("Puzzle %s (%d) · %s | Streak %d", p.title, puzzleRating, p.theme, puzzleStreak)
		elseif endgameDrill and endgameDrill.active then
			openingLabel.Text = string.format("Endgame: %s · %s", endgameDrill.item.title, endgameDrill.item.goal)
		elseif locked then
			if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
				openingLabel.Text = "Online Queue · Fair Play ON"
			elseif botPrefs.variant and botPrefs.variant.id ~= "standard" then
				local seedTxt = botPrefs.variant.seed and (" #" .. tostring(botPrefs.variant.seed)) or ""
				openingLabel.Text = "Fair Play: " .. botPrefs.variant.name .. seedTxt
			else
				openingLabel.Text = "Fair Play: Live Match (Book Hidden)"
			end
		elseif botPrefs.variant and botPrefs.variant.id ~= "standard" then
			local extraTxt = (botPrefs.variant.id == "threecheck")
				and string.format(" · Checks W:%d/3 B:%d/3", botPrefs.variant.checksByWhite or 0, botPrefs.variant.checksByBlack or 0)
				or (botPrefs.variant.seed and (" #" .. tostring(botPrefs.variant.seed)) or "")
			openingLabel.Text = "Variant: " .. botPrefs.variant.name .. extraTxt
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
			and string.format("W %s | B %s (Mat %s)", formatClock(whiteClock), formatClock(blackClock), matStr)
			or string.format("Untimed | Mat: %s", matStr)
		local capLine = string.format("Cap W:[%s] B:[%s]", wCap ~= "" and wCap or "-", bCap ~= "" and bCap or "-")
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
			botPrefs.lastSeldepth = res.seldepth or res.depth or 0
			if res.lines and #res.lines > 1 then
				local parts = {}
				for i = 1, math.min(3, #res.lines) do
					local ln = res.lines[i]
					local scStr = (math.abs(ln.whiteScore) >= 900000)
						and ((ln.whiteScore > 0 and "+M" or "-M") .. tostring(math.ceil(math.max(1, 1000000 - math.abs(ln.whiteScore)) / 2)))
						or string.format("%+.2f", ln.whiteScore / 100)
					local lineDetail = (i == 1 and res.pvSAN and #res.pvSAN > 1) and (ln.san .. " " .. table.concat({ res.pvSAN[2], res.pvSAN[3] }, " "):gsub("%s+$", "")) or ln.san
					parts[#parts + 1] = string.format("#%d %s (%s)", i, lineDetail, scStr)
				end
				analysisLineText = table.concat(parts, " | ")
			elseif res.pvSAN and #res.pvSAN > 0 then
				local pvList = {}
				for i = 1, math.min(5, #res.pvSAN) do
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
			if refreshReviewTabUI then refreshReviewTabUI() end
			if res.bestSAN then
				notify(string.format("d%d/%d Best %s · %s", res.depth or 0, botPrefs.lastSeldepth or 0, res.bestSAN, analysisLineText))
			end
		end)
	end

	syncBoard = function()
		enforceRelayFairPlay(true)
		refreshReviewPanel()
		if botPrefs.editor and botPrefs.editor.active then
			local edFen = Engine.Studies.editorToFEN(botPrefs.editor)
			local edPos = Engine.fromFEN(edFen)
			if not edPos then
				edPos = Engine.initialPosition()
				for s = 0, 63 do edPos.board[s] = botPrefs.editor.board[s] or 0 end
				edPos.side = botPrefs.editor.side
			end
			boardView.setInteractive(false, 0, false)
			boardView.setPosition(edPos, nil, flipped)
			updateSidebar(edPos)
			if refreshReviewTabUI then refreshReviewTabUI() end
			return
		end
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
		local inLesson = (lessonState ~= nil and lessonState.active)
		local inRep = (repState ~= nil and repState.active)
		local activeSide
		local allowInput
		if coordState and coordState.active then
			activeSide = 0
			allowInput = false
		elseif inLesson then
			local step = lessonState.stage.steps[lessonState.stepIdx]
			activeSide = Engine.WHITE
			allowInput = (not lessonState.completed) and (not lessonState.stepSolved) and (not lessonState.busy)
				and (step and (step.kind == "targets" or pos.side == Engine.WHITE))
		elseif inRep then
			activeSide = repState.course.side
			allowInput = (repState.mode == "drill") and (not repState.finished) and (not repState.busy) and (pos.side == repState.course.side)
		elseif inPuzzle then
			activeSide = puzzleState.playerSide
			allowInput = (not puzzleState.solved) and (not puzzleState.busy) and (pos.side == puzzleState.playerSide)
		elseif inMistake then
			local curItem = mistakeDrill.items[mistakeDrill.index]
			activeSide = curItem.side
			allowInput = (pos.side == curItem.side)
		else
			activeSide = (analysisMode or (twoPlayerMode and not (relay.enabled and not botPrefs.localGame))) and 0 or humanSide
			allowInput = (not isOver) and (not botThinking) and (analysisMode or (twoPlayerMode and (not (relay.enabled and not botPrefs.localGame) or activeSide == 0 or pos.side == activeSide)) or pos.side == humanSide)
		end
		local allowPremove = premovesEnabled and (not isOver) and (not analysisMode) and (not inPuzzle) and (not inMistake)
			and (not inLesson) and (not inRep) and (not (coordState and coordState.active)) and (activeSide ~= 0)
		boardView.setInteractive(allowInput, activeSide, allowPremove)
		boardView.setPosition(pos, last, flipped)
		if botPrefs.threatsOn and not inLesson and not inRep and not isRelayFairPlayLocked() then
			local th = Engine.Explorer.findThreats(pos)
			local hangSq = {}
			for i = 1, #th do
				if th[i].hanging then hangSq[#hangSq + 1] = th[i].square end
			end
			boardView.setCueSquares(hangSq, { 224, 62, 62 })
		elseif not inRep then
			boardView.clearCueSquares()
		end
		applyReviewBoardOverlay(#historyMoves)
		updateSidebar(pos)
		refreshTabStyles()
		if refreshPlayPills then refreshPlayPills() end
		if refreshLearnUI then refreshLearnUI() end
		if refreshOpeningsUI then refreshOpeningsUI() end
		if refreshTrainUI then refreshTrainUI() end
		if refreshReviewTabUI then refreshReviewTabUI() end
		if analysisMode and not isRelayFairPlayLocked() then
			runLiveAnalysis(pos)
		end
	end

	local function finalizeGameRecord(result)
		if not result or botPrefs.gameRecorded then return end
		if lessonState or repState or puzzleState or rushState or coordState or mistakeDrill then return end
		botPrefs.gameRecorded = true
		local fen = Engine.toFEN(pos)
		local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = result })
		vault.recordGame({
			pgn = pgn,
			result = result,
			preset = currentPreset,
			fen = fen,
			botId = (not twoPlayerMode and not botPrefs.vsCoach) and botPrefs.bot.id or nil,
			coachId = not twoPlayerMode and botPrefs.coach.id or nil,
			vsCoach = botPrefs.vsCoach == true,
			mode = botPrefs.localGame and "local" or (twoPlayerMode and "relay" or (botPrefs.vsCoach and "coach" or "bot")),
			plyCount = #historyMoves,
		})
		if not twoPlayerMode and not analysisMode and not endgameDrill then
			local outcome = "draw"
			local scoreNum = 0.5
			if result == "1-0" then
				outcome = (humanSide == Engine.WHITE) and "win" or "loss"
				scoreNum = (humanSide == Engine.WHITE) and 1 or 0
			elseif result == "0-1" then
				outcome = (humanSide == Engine.BLACK) and "win" or "loss"
				scoreNum = (humanSide == Engine.BLACK) and 1 or 0
			end
			local oppElo = botPrefs.vsCoach and Engine.Coaches.MODEL_ELO or (botPrefs.bot and botPrefs.bot.elo or 1200)
			local pUp, delta = Engine.Profile.updateElo(botPrefs.profile, oppElo, scoreNum)
			botPrefs.profile = pUp
			if botPrefs.vsCoach then
				vault.recordCoachGame(botPrefs.coach.id, outcome, true)
			else
				vault.recordBotMatchup(botPrefs.bot.id, outcome)
				vault.recordCoachGame(botPrefs.coach.id, outcome, false)
			end
			local stageAward = nil
			if botPrefs.gauntletActive then
				local curSt = Engine.Gauntlet.currentStage(botPrefs.gauntlet)
				botPrefs.gauntlet = Engine.Gauntlet.recordOutcome(botPrefs.gauntlet, curSt.id, outcome == "win")
				vault.setSetting("gauntletProgress", botPrefs.gauntlet)
				stageAward = curSt
				botPrefs.gauntletActive = false
			end
			botPrefs.syncAchievements({
				outcome = outcome,
				oppElo = oppElo,
				botId = (not botPrefs.vsCoach) and botPrefs.bot.id or nil,
				vsCoach = botPrefs.vsCoach == true,
				plyCount = #historyMoves,
				blindfold = boardView and boardView.isBlindfold() or false,
				variantId = botPrefs.variant and botPrefs.variant.id or "standard",
				gauntletCrown = botPrefs.gauntlet and botPrefs.gauntlet.crownEarned == true,
			}, notify)
			if stageAward then
				if outcome == "win" then
					local sumG = Engine.Gauntlet.summary(botPrefs.gauntlet)
					notify(sumG.crownEarned and "GAUNTLET COMPLETE! Grandmaster Crown Earned!" or string.format("Gauntlet Stage Cleared (%d/%d)! Next: %s", sumG.clearedCount, sumG.totalStages, sumG.current.name))
				else
					notify("Gauntlet Stage Failed — retry " .. stageAward.name .. " anytime!")
				end
			elseif delta ~= 0 then
				notify(string.format("Profile Elo: %d (%+d) [%s]", botPrefs.profile.elo, delta, Engine.Profile.getTitle(botPrefs.profile.elo).code))
			end
			refreshBotCard()
		elseif endgameDrill and endgameDrill.active then
			local pWon = (result == "1-0" and humanSide == Engine.WHITE) or (result == "0-1" and humanSide == Engine.BLACK)
			if pWon then
				botPrefs.syncAchievements({ endgameWon = true, plyCount = #historyMoves }, notify)
			end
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
				elseif not analysisMode and not lessonState and not repState and not isGameEnded() and #historyMoves > 0 and tcObj.base > 0 then
					if pos.side == Engine.WHITE then
						whiteClock = math.max(0, whiteClock - dt)
						if whiteClock <= 0 then
							clockExpiredResult = "0-1"
							playSound("gameover")
							finalizeGameRecord("0-1")
							if not twoPlayerMode then
								emitCoachReaction("gameover", { playerWon = (humanSide ~= Engine.WHITE), result = "0-1", ply = #historyMoves })
							end
							syncBoard()
							notify((twoPlayerMode and (relay.enabled and not botPrefs.localGame)) and "White flagged (0-1) — Fair Play unlocked! Review Game" or "White flagged — 0-1")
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
							finalizeGameRecord("1-0")
							if not twoPlayerMode then
								emitCoachReaction("gameover", { playerWon = (humanSide ~= Engine.BLACK), result = "1-0", ply = #historyMoves })
							end
							syncBoard()
							notify((twoPlayerMode and (relay.enabled and not botPrefs.localGame)) and "Black flagged (1-0) — Fair Play unlocked! Review Game" or "Black flagged — 1-0")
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

	local function commitMove(move, skipGameOverRecord)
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

		if tcObj.inc > 0 and not analysisMode and not lessonState and not repState then
			if mover == Engine.WHITE then whiteClock = whiteClock + tcObj.inc
			else blackClock = blackClock + tcObj.inc end
		end

		local k = Engine.positionKey(pos)
		repCounts[k] = (repCounts[k] or 0) + 1

		local status, result = Engine.gameStatus(pos, repCounts)
		if not result and not skipGameOverRecord and botPrefs.variant and botPrefs.variant.id ~= "standard" then
			local vStat, vRes = Engine.Variants.checkOutcome(botPrefs.variant, pos, mover, status == "check")
			if vRes then
				status = vStat
				result = vRes
				manualGameResult = vRes
			end
		end
		if result then
			playSound("gameover")
		elseif status == "check" then
			playSound("check")
		elseif move.flag == "c" then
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
		if result and not skipGameOverRecord then
			finalizeGameRecord(result)
			if not twoPlayerMode and not analysisMode and not endgameDrill then
				local pWon = nil
				if result == "1-0" then pWon = (humanSide == Engine.WHITE)
				elseif result == "0-1" then pWon = (humanSide == Engine.BLACK) end
				emitCoachReaction("gameover", { playerWon = pWon, result = result, ply = #historyMoves })
			end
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

	local function clearTrainingModes()
		puzzleState = nil
		rushState = nil
		mistakeDrill = nil
		endgameDrill = nil
		lessonState = nil
		repState = nil
		botPrefs.editor = nil
		botPrefs.activeStudy = nil
		botPrefs.pendingBlunder = nil
		if coordState then coordState = nil end
		if boardView then
			boardView.setSquareIntercept(nil)
			boardView.clearFlash()
			boardView.clearHintHighlight()
			boardView.clearTargets()
			boardView.clearCueSquares()
			boardView.clearPlanArrows()
			boardView.clearPremove()
			boardView.clearAnnotations()
		end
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

	-- =========================================================================
	-- WELCOME & LEARN CHESS FIRST-LOAD MODAL OVERLAY
	-- =========================================================================
	local welcomeBackdrop, wcs
	do
		welcomeBackdrop = Instance.new("Frame")
		welcomeBackdrop.Name = "WelcomeModalBackdrop"
		welcomeBackdrop.Size = UDim2.fromScale(1, 1)
		welcomeBackdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		welcomeBackdrop.BackgroundTransparency = 0.48
		welcomeBackdrop.Visible = false
		welcomeBackdrop.ZIndex = 36
		welcomeBackdrop.Parent = win.root

		local welcomeCard = Instance.new("ScrollingFrame")
		welcomeCard.Name = "WelcomeCard"
		welcomeCard.Size = UDim2.new(1, -20, 1, -20)
		welcomeCard.Position = UDim2.fromScale(0.5, 0.5)
		welcomeCard.AnchorPoint = Vector2.new(0.5, 0.5)
		welcomeCard.CanvasSize = UDim2.fromOffset(0, 326)
		welcomeCard.ScrollBarThickness = 4
		welcomeCard.BackgroundColor3 = Win.color3(currentTheme.panelBg)
		welcomeCard.BorderSizePixel = 0
		welcomeCard.ZIndex = 37
		welcomeCard.Parent = welcomeBackdrop
		local welcomeLimit = Instance.new("UISizeConstraint")
		welcomeLimit.MaxSize = Vector2.new(470, 326)
		welcomeLimit.Parent = welcomeCard
		local wcc = Instance.new("UICorner")
		wcc.CornerRadius = UDim.new(0, 10)
		wcc.Parent = welcomeCard
		wcs = Instance.new("UIStroke")
		wcs.Color = Win.color3(currentTheme.accent)
		wcs.Thickness = 1.5
		wcs.Parent = welcomeCard
		regPanel(welcomeCard, nil)

		local wTitle = Instance.new("TextLabel")
		wTitle.Size = UDim2.new(1, -28, 0, 28)
		wTitle.Position = UDim2.fromOffset(14, 14)
		wTitle.BackgroundTransparency = 1
		wTitle.Font = Enum.Font.GothamBlack
		wTitle.TextSize = 18
		wTitle.TextXAlignment = Enum.TextXAlignment.Left
		wTitle.TextColor3 = Win.color3(currentTheme.text)
		wTitle.Text = "Welcome to Chess.rblx"
		wTitle.ZIndex = 38
		wTitle.Parent = welcomeCard
		regText(wTitle)

		local wSub = Instance.new("TextLabel")
		wSub.Size = UDim2.new(1, -28, 0, 44)
		wSub.Position = UDim2.fromOffset(14, 44)
		wSub.BackgroundTransparency = 1
		wSub.Font = Enum.Font.Gotham
		wSub.TextSize = 12
		wSub.TextWrapped = true
		wSub.TextXAlignment = Enum.TextXAlignment.Left
		wSub.TextYAlignment = Enum.TextYAlignment.Top
		wSub.TextColor3 = Win.color3(currentTheme.mutedText)
		wSub.Text = "New to chess or jumping straight in? Learn piece movement & rules interactively, study opening plans without rote memorizing, or play adaptive bots."
		wSub.ZIndex = 38
		wSub.Parent = welcomeCard
		regMuted(wSub)

		local function makeWelcomeChoice(yPos, titleTxt, descTxt, isAccent, onClick)
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, -28, 0, 56)
			btn.Position = UDim2.fromOffset(14, yPos)
			btn.BackgroundColor3 = Win.color3(isAccent and currentTheme.accent or currentTheme.surfaceBg)
			btn.BorderSizePixel = 0
			btn.Text = ""
			btn.ZIndex = 38
			btn.Parent = welcomeCard
			local bc = Instance.new("UICorner")
			bc.CornerRadius = UDim.new(0, 8)
			bc.Parent = btn
			local bs = Instance.new("UIStroke")
			bs.Color = Win.color3(isAccent and currentTheme.accent or currentTheme.border)
			bs.Thickness = 1
			bs.Parent = btn

			local t1 = Instance.new("TextLabel")
			t1.Size = UDim2.new(1, -16, 0, 22)
			t1.Position = UDim2.fromOffset(10, 6)
			t1.BackgroundTransparency = 1
			t1.Font = Enum.Font.GothamBold
			t1.TextSize = 13
			t1.TextXAlignment = Enum.TextXAlignment.Left
			t1.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
			t1.TextColor3 = Win.color3(currentTheme.text)
			t1.Text = titleTxt
			t1.ZIndex = 39
			t1.Parent = btn

			local t2 = Instance.new("TextLabel")
			t2.Size = UDim2.new(1, -16, 0, 22)
			t2.Position = UDim2.fromOffset(10, 28)
			t2.BackgroundTransparency = 1
			t2.Font = Enum.Font.Gotham
			t2.TextSize = 11
			t2.TextWrapped = true
			t2.TextYAlignment = Enum.TextYAlignment.Top
			t2.TextXAlignment = Enum.TextXAlignment.Left
			t2.TextColor3 = Win.color3(isAccent and currentTheme.text or currentTheme.mutedText)
			t2.Text = descTxt
			t2.ZIndex = 39
			t2.Parent = btn

			btn.MouseButton1Click:Connect(onClick)
			if not isAccent then
				regSurface(btn, bs)
				regText(t1)
				regMuted(t2)
			end
			return btn
		end

		function app.dismissWelcome(persist)
			welcomeVisible = false
			welcomeBackdrop.Visible = false
			if persist ~= false then
				onboardingSeen = true
				vault.setSetting("onboardingSeen", true)
			end
		end

		function app.showWelcome()
			welcomeVisible = true
			welcomeBackdrop.Visible = true
		end

		makeWelcomeChoice(96,
			"1. Learn Chess (Interactive 20-Stage Course)",
			"Piece moves with target stars, safe captures, castling, en passant, checkmate & stalemate!",
			true,
			function()
				app.dismissWelcome(true)
				app.setTab("learn")
				app.startLesson(1)
			end
		)
		makeWelcomeChoice(160,
			"2. Opening Plans & Concept Trainer (Anti-Rote SRS)",
			"Understand pawn breaks, king safety & opponent branches with spaced repetition.",
			false,
			function()
				app.dismissWelcome(true)
				app.setTab("openings")
				app.startOpeningCourse("italian", "blueprint")
			end
		)
		makeWelcomeChoice(224,
			"3. Play vs Bot / Explore Workbench",
			"Jump right onto the board (always revisit '? Guide' or Learn tab anytime).",
			false,
			function()
				app.dismissWelcome(true)
				app.setTab("play")
			end
		)

		local wLaterBtn = Instance.new("TextButton")
		wLaterBtn.Name = "WelcomeRemindLater"
		wLaterBtn.Size = UDim2.new(1, -28, 0, 26)
		wLaterBtn.Position = UDim2.fromOffset(14, 288)
		wLaterBtn.BackgroundTransparency = 1
		wLaterBtn.Font = Enum.Font.Gotham
		wLaterBtn.TextSize = 11
		wLaterBtn.TextColor3 = Win.color3(currentTheme.mutedText)
		wLaterBtn.Text = "Skip for now (ask again next launch)"
		wLaterBtn.ZIndex = 38
		wLaterBtn.Parent = welcomeCard
		wLaterBtn.MouseButton1Click:Connect(function()
			app.dismissWelcome(false)
		end)
		regMuted(wLaterBtn)
		guideNavBtn.MouseButton1Click:Connect(app.showWelcome)
	end

	-- =========================================================================
	-- INTERACTIVE LEARN CHESS COURSE ENGINE & TAB UI
	-- =========================================================================
	local selectedLearnUnit = "all"
	local learnBrowserBox, learnActiveBox, learnHeader, learnScroll
	local unitBtns, learnRows = {}, {}
	local lStageTitle, lGoalLabel, lFeedbackLabel, lControls
	do
		learnBrowserBox = Instance.new("Frame")
		learnBrowserBox.Size = UDim2.fromScale(1, 1)
		learnBrowserBox.BackgroundTransparency = 1
		learnBrowserBox.Parent = learnPanel

		learnActiveBox = Instance.new("Frame")
		learnActiveBox.Size = UDim2.fromScale(1, 1)
		learnActiveBox.BackgroundTransparency = 1
		learnActiveBox.Visible = false
		learnActiveBox.Parent = learnPanel

		learnHeader = Instance.new("TextLabel")
		learnHeader.Size = UDim2.new(1, -92, 0, 20)
		learnHeader.BackgroundTransparency = 1
		learnHeader.Font = Enum.Font.GothamBold
		learnHeader.TextSize = 12
		learnHeader.TextXAlignment = Enum.TextXAlignment.Left
		learnHeader.TextColor3 = Win.color3(currentTheme.text)
		learnHeader.Text = "Learn Chess · 0 / 16 Mastered"
		learnHeader.Parent = learnBrowserBox
		regText(learnHeader)

		makeRoundButton(learnBrowserBox, "Welcome Guide", UDim2.fromOffset(88, 22), UDim2.new(1, -88, 0, 0), function()
			app.showWelcome()
		end)

		local unitBar = Instance.new("Frame")
		unitBar.Size = UDim2.new(1, 0, 0, 22)
		unitBar.Position = UDim2.fromOffset(0, 24)
		unitBar.BackgroundTransparency = 1
		unitBar.Parent = learnBrowserBox
		local unitGrid = Instance.new("UIGridLayout")
		unitGrid.CellSize = UDim2.new(0.188, 0, 1, 0)
		unitGrid.CellPadding = UDim2.new(0.015, 0, 0, 0)
		unitGrid.Parent = unitBar

		for _, u in ipairs({
			{ id = "all",     label = "All" },
			{ id = "pieces",  label = "Pieces" },
			{ id = "rules",   label = "Rules" },
			{ id = "mates",   label = "Mates" },
			{ id = "tactics", label = "Tactics" },
		}) do
			local b, st = makeRoundButton(unitBar, u.label, UDim2.fromScale(1, 1), nil, function()
				selectedLearnUnit = u.id
				if refreshLearnUI then refreshLearnUI() end
			end)
			b.TextSize = 10
			unitBtns[u.id] = { btn = b, stroke = st }
		end

		learnScroll = Instance.new("ScrollingFrame")
		learnScroll.Name = "LearnStageList"
		learnScroll.Size = UDim2.new(1, 0, 1, -52)
		learnScroll.Position = UDim2.fromOffset(0, 52)
		learnScroll.BackgroundTransparency = 1
		learnScroll.BorderSizePixel = 0
		learnScroll.ScrollBarThickness = 5
		learnScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		learnScroll.CanvasSize = UDim2.fromOffset(0, 0)
		learnScroll.Parent = learnBrowserBox
		local learnListLayout = Instance.new("UIListLayout")
		learnListLayout.Padding = UDim.new(0, 5)
		learnListLayout.SortOrder = Enum.SortOrder.LayoutOrder
		learnListLayout.Parent = learnScroll

		local lCoachCard = Instance.new("Frame")
		lCoachCard.Size = UDim2.new(1, 0, 1, -68)
		lCoachCard.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		lCoachCard.BorderSizePixel = 0
		lCoachCard.Parent = learnActiveBox
		local lcc = Instance.new("UICorner")
		lcc.CornerRadius = UDim.new(0, 8)
		lcc.Parent = lCoachCard
		local lcs = Instance.new("UIStroke")
		lcs.Color = Win.color3(currentTheme.border)
		lcs.Thickness = 1
		lcs.Parent = lCoachCard
		regSurface(lCoachCard, lcs)

		lStageTitle = Instance.new("TextLabel")
		lStageTitle.Size = UDim2.new(1, -16, 0, 22)
		lStageTitle.Position = UDim2.fromOffset(8, 8)
		lStageTitle.BackgroundTransparency = 1
		lStageTitle.Font = Enum.Font.GothamBold
		lStageTitle.TextSize = 13
		lStageTitle.TextXAlignment = Enum.TextXAlignment.Left
		lStageTitle.TextColor3 = Win.color3(currentTheme.accent)
		lStageTitle.Text = ""
		lStageTitle.Parent = lCoachCard
		regAccent(lStageTitle)

		lGoalLabel = Instance.new("TextLabel")
		lGoalLabel.Size = UDim2.new(1, -16, 0, 46)
		lGoalLabel.Position = UDim2.fromOffset(8, 32)
		lGoalLabel.BackgroundTransparency = 1
		lGoalLabel.Font = Enum.Font.GothamBold
		lGoalLabel.TextSize = 12
		lGoalLabel.TextWrapped = true
		lGoalLabel.TextXAlignment = Enum.TextXAlignment.Left
		lGoalLabel.TextYAlignment = Enum.TextYAlignment.Top
		lGoalLabel.TextColor3 = Win.color3(currentTheme.text)
		lGoalLabel.Text = ""
		lGoalLabel.Parent = lCoachCard
		regText(lGoalLabel)

		lFeedbackLabel = Instance.new("TextLabel")
		lFeedbackLabel.Size = UDim2.new(1, -16, 1, -86)
		lFeedbackLabel.Position = UDim2.fromOffset(8, 80)
		lFeedbackLabel.BackgroundTransparency = 1
		lFeedbackLabel.Font = Enum.Font.Gotham
		lFeedbackLabel.TextSize = 11
		lFeedbackLabel.TextWrapped = true
		lFeedbackLabel.TextXAlignment = Enum.TextXAlignment.Left
		lFeedbackLabel.TextYAlignment = Enum.TextYAlignment.Top
		lFeedbackLabel.TextColor3 = Win.color3(currentTheme.mutedText)
		lFeedbackLabel.Text = ""
		lFeedbackLabel.Parent = lCoachCard
		regMuted(lFeedbackLabel)

		lControls = Instance.new("Frame")
		lControls.Size = UDim2.new(1, 0, 0, 62)
		lControls.Position = UDim2.new(0, 0, 1, -62)
		lControls.BackgroundTransparency = 1
		lControls.Parent = learnActiveBox
		local lGrid = Instance.new("UIGridLayout")
		lGrid.CellSize = UDim2.new(0.32, 0, 0, 28)
		lGrid.CellPadding = UDim2.new(0.02, 0, 0, 6)
		lGrid.Parent = lControls
	end

	local function loadLessonStep(stage, stepIdx)
		local step = stage.steps[stepIdx]
		if not step then return false end
		local parsed, ferr = Engine.fromFEN(step.fen)
		if not parsed then
			notify("Lesson FEN error: " .. tostring(ferr))
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		pos = parsed
		startFEN = step.fen
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		flipped = false

		local targetsCopy = {}
		if step.targets then
			for i, t in ipairs(step.targets) do targetsCopy[i] = t end
		end
		lessonState = {
			active = true,
			stage = stage,
			stepIdx = stepIdx,
			seqStep = 1,
			targets = targetsCopy,
			movesMade = 0,
			stepSolved = false,
			completed = false,
			busy = false,
			feedback = step.explain or stage.intro,
		}
		boardView.clearArrow()
		boardView.clearHintHighlight()
		boardView.clearMoveBadge()
		boardView.clearAnnotations()
		boardView.clearCueSquares()
		boardView.clearPlanArrows()
		if #targetsCopy > 0 then
			boardView.setTargets(targetsCopy)
		else
			boardView.clearTargets()
		end
		-- Auto-play setupMove (e.g. Black double pawn dash right before en passant!)
		if step.setupMove then
			local sm = Engine.matchUCI(pos, step.setupMove)
			if sm then
				commitMove(sm, true)
			end
		else
			syncBoard()
		end
		-- On Step 1 of Piece movement stages, show visual helpful guide arrow on first move
		if stepIdx == 1 and step.kind == "targets" and step.hintArrow then
			local f = Engine.parseSquare(step.hintArrow:sub(1, 2))
			local t = Engine.parseSquare(step.hintArrow:sub(3, 4))
			if f and t then boardView.setPlanArrows({ { from = f, to = t } }) end
		end
		notify(string.format("%s (%d/%d): %s", stage.title, stepIdx, #stage.steps, step.goal))
		return true
	end

	function app.startLesson(idOrIdx, stepIdx)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Lessons disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(true)
		local stage = Engine.Lessons.get(idOrIdx or 1)
		if not stage then
			notify("Lesson not found: " .. tostring(idOrIdx))
			return false
		end
		clearTrainingModes()
		if activeTab ~= "learn" then
			app.setTab("learn")
		end
		return loadLessonStep(stage, stepIdx or 1)
	end

	function app.nextLessonStep()
		if not lessonState or not lessonState.active then return false end
		local st = lessonState.stage
		if lessonState.stepIdx < #st.steps then
			return loadLessonStep(st, lessonState.stepIdx + 1)
		end
		local nextOrder = (st.order % Engine.Lessons.count()) + 1
		return app.startLesson(nextOrder, 1)
	end

	function app.showLessonHint()
		if not lessonState or not lessonState.active then return false end
		local step = lessonState.stage.steps[lessonState.stepIdx]
		if not step then return false end
		local arrowStr = step.hintArrow
		if step.kind == "sequence" and step.line and step.line[lessonState.seqStep] then
			arrowStr = step.line[lessonState.seqStep]
		end
		if arrowStr and #arrowStr >= 4 then
			local f = Engine.parseSquare(arrowStr:sub(1, 2))
			local t = Engine.parseSquare(arrowStr:sub(3, 4))
			if f and t then
				boardView.setArrow(f, t, currentTheme.accent)
				notify("Lesson Hint: Try " .. arrowStr:sub(1, 2) .. " -> " .. arrowStr:sub(3, 4))
				return true
			end
		elseif step.hintSquare then
			local s = Engine.parseSquare(step.hintSquare)
			if s then
				boardView.setHintHighlight(s)
				notify("Lesson Hint: Look at the piece on " .. step.hintSquare)
				return true
			end
		end
		return false
	end

	makeRoundButton(lControls, "Hint", UDim2.fromScale(1, 1), nil, app.showLessonHint)
	makeRoundButton(lControls, "Reset Step", UDim2.fromScale(1, 1), nil, function()
		if lessonState and lessonState.active then
			loadLessonStep(lessonState.stage, lessonState.stepIdx)
		end
	end)
	makeRoundButton(lControls, "Next ->", UDim2.fromScale(1, 1), nil, app.nextLessonStep)
	makeRoundButton(lControls, "<- Prev", UDim2.fromScale(1, 1), nil, function()
		if lessonState and lessonState.active then
			if lessonState.stepIdx > 1 then
				loadLessonStep(lessonState.stage, lessonState.stepIdx - 1)
			else
				local prevOrd = ((lessonState.stage.order - 2) % Engine.Lessons.count()) + 1
				app.startLesson(prevOrd, 1)
			end
		end
	end)
	makeRoundButton(lControls, "All Stages", UDim2.fromScale(1, 1), nil, function()
		clearTrainingModes()
		syncBoard()
		notify("Choose any Learn Chess stage")
	end)
	makeRoundButton(lControls, "? Welcome", UDim2.fromScale(1, 1), nil, app.showWelcome)

	refreshLearnUI = function()
		local stages = Engine.Lessons.list()
		local mastered = 0
		for _, st in ipairs(stages) do
			if learnProgress[st.id] then mastered = mastered + 1 end
		end
		learnHeader.Text = string.format("Learn Chess · %d / %d Mastered", mastered, #stages)

		if lessonState and lessonState.active then
			learnBrowserBox.Visible = false
			learnActiveBox.Visible = true
			local st = lessonState.stage
			local step = st.steps[lessonState.stepIdx]
			lStageTitle.Text = string.format("%d. %s · Step %d/%d", st.order, st.title, lessonState.stepIdx, #st.steps)
			lGoalLabel.Text = step and step.goal or ""
			lFeedbackLabel.Text = (lessonState.feedback or "") .. "\n\nIntro: " .. (st.intro or "")
			return
		end

		learnBrowserBox.Visible = true
		learnActiveBox.Visible = false
		for id, u in pairs(unitBtns) do
			local on = (id == selectedLearnUnit)
			u.btn.BackgroundColor3 = Win.color3(on and currentTheme.accent or currentTheme.surfaceBg)
			u.stroke.Color = Win.color3(on and currentTheme.accent or currentTheme.border)
		end
		for i = 1, #learnRows do
			learnRows[i]:Destroy()
		end
		learnRows = {}
		local filtered = Engine.Lessons.byUnit(selectedLearnUnit)
		for idx, st in ipairs(filtered) do
			local done = learnProgress[st.id] == true
			local row = Instance.new("TextButton")
			row.Size = UDim2.new(1, -6, 0, 40)
			row.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
			row.BorderSizePixel = 0
			row.Text = ""
			row.LayoutOrder = idx
			row.Parent = learnScroll
			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0, 6)
			rc.Parent = row
			local rs = Instance.new("UIStroke")
			rs.Color = Win.color3(done and { 95, 190, 95 } or currentTheme.border)
			rs.Thickness = 1
			rs.Parent = row

			local badge = Instance.new("TextLabel")
			badge.Size = UDim2.fromOffset(30, 24)
			badge.Position = UDim2.fromOffset(6, 8)
			badge.BackgroundColor3 = Win.color3(done and { 60, 150, 82 } or currentTheme.panelBg)
			badge.BorderSizePixel = 0
			badge.Font = Enum.Font.GothamBold
			badge.TextSize = 11
			badge.TextColor3 = Win.color3(currentTheme.text)
			badge.Text = done and "✓" or tostring(st.order)
			badge.Parent = row
			local bc2 = Instance.new("UICorner")
			bc2.CornerRadius = UDim.new(0, 5)
			bc2.Parent = badge

			local tLbl = Instance.new("TextLabel")
			tLbl.Size = UDim2.new(1, -46, 0, 18)
			tLbl.Position = UDim2.fromOffset(42, 4)
			tLbl.BackgroundTransparency = 1
			tLbl.Font = Enum.Font.GothamBold
			tLbl.TextSize = 11
			tLbl.TextXAlignment = Enum.TextXAlignment.Left
			tLbl.TextColor3 = Win.color3(currentTheme.text)
			tLbl.Text = st.title .. " (" .. tostring(#st.steps) .. " steps)"
			tLbl.Parent = row

			local sLbl = Instance.new("TextLabel")
			sLbl.Size = UDim2.new(1, -46, 0, 14)
			sLbl.Position = UDim2.fromOffset(42, 22)
			sLbl.BackgroundTransparency = 1
			sLbl.Font = Enum.Font.Gotham
			sLbl.TextSize = 10
			sLbl.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
			sLbl.TextXAlignment = Enum.TextXAlignment.Left
			sLbl.TextColor3 = Win.color3(currentTheme.mutedText)
			sLbl.Text = st.subtitle
			sLbl.Parent = row

			row.MouseButton1Click:Connect(function()
				app.startLesson(st.id, 1)
			end)
			learnRows[#learnRows + 1] = row
		end
	end

	-- =========================================================================
	-- ANTI-ROTE OPENING REPERTOIRE & SRS TAB UI
	-- =========================================================================
	local repDueBtn, repModeBar, repCatalogScroll, repWorkBox, repCoachText, repCtrlGrid
	local repModeBtns, repCatalogRows = {}, {}
	do
		repDueBtn = makeRoundButton(openingsPanel, "Due Today: 0", UDim2.new(0.56, -4, 0, 24), UDim2.fromOffset(0, 0), function()
			app.startNextDueOpening()
		end)
		repDueBtn.Font = Enum.Font.GothamBold
		makeRoundButton(openingsPanel, "All 10 Courses", UDim2.new(0.44, 0, 0, 24), UDim2.new(0.56, 4, 0, 0), function()
			if repState then repState.showCatalog = not repState.showCatalog
			else clearTrainingModes() end
			refreshOpeningsUI()
		end)

		repModeBar = Instance.new("Frame")
		repModeBar.Size = UDim2.new(1, 0, 0, 22)
		repModeBar.Position = UDim2.fromOffset(0, 28)
		repModeBar.BackgroundTransparency = 1
		repModeBar.Visible = false
		repModeBar.Parent = openingsPanel
		local repModeGrid = Instance.new("UIGridLayout")
		repModeGrid.CellSize = UDim2.new(0.24, 0, 1, 0)
		repModeGrid.CellPadding = UDim2.new(0.013, 0, 0, 0)
		repModeGrid.Parent = repModeBar
		for _, rm in ipairs({
			{ id = "blueprint", label = "Blueprint" },
			{ id = "tour",      label = "Tour" },
			{ id = "drill",     label = "Drill SRS" },
			{ id = "spar",      label = "Spar Bot" },
		}) do
			local b, st = makeRoundButton(repModeBar, rm.label, UDim2.fromScale(1, 1), nil, function()
				if not repState then return end
				if rm.id == "spar" then
					app.sparCurrentOpening()
				else
					app.startOpeningCourse(repState.course.id, rm.id, repState.activeLine and repState.activeLine.id)
				end
			end)
			b.TextSize = 10
			repModeBtns[rm.id] = { btn = b, stroke = st }
		end

		repCatalogScroll = Instance.new("ScrollingFrame")
		repCatalogScroll.Name = "OpeningCatalog"
		repCatalogScroll.Size = UDim2.new(1, 0, 1, -30)
		repCatalogScroll.Position = UDim2.fromOffset(0, 28)
		repCatalogScroll.BackgroundTransparency = 1
		repCatalogScroll.BorderSizePixel = 0
		repCatalogScroll.ScrollBarThickness = 5
		repCatalogScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		repCatalogScroll.CanvasSize = UDim2.fromOffset(0, 0)
		repCatalogScroll.Parent = openingsPanel
		local repCatalogLayout = Instance.new("UIListLayout")
		repCatalogLayout.Padding = UDim.new(0, 5)
		repCatalogLayout.SortOrder = Enum.SortOrder.LayoutOrder
		repCatalogLayout.Parent = repCatalogScroll

		repWorkBox = Instance.new("Frame")
		repWorkBox.Size = UDim2.new(1, 0, 1, -54)
		repWorkBox.Position = UDim2.fromOffset(0, 54)
		repWorkBox.BackgroundTransparency = 1
		repWorkBox.Visible = false
		repWorkBox.Parent = openingsPanel

		local repCoachCard = Instance.new("ScrollingFrame")
		repCoachCard.Size = UDim2.new(1, 0, 1, -66)
		repCoachCard.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		repCoachCard.BorderSizePixel = 0
		repCoachCard.ScrollBarThickness = 4
		repCoachCard.AutomaticCanvasSize = Enum.AutomaticSize.Y
		repCoachCard.CanvasSize = UDim2.fromOffset(0, 0)
		repCoachCard.Parent = repWorkBox
		local rcc = Instance.new("UICorner")
		rcc.CornerRadius = UDim.new(0, 8)
		rcc.Parent = repCoachCard
		local rcs = Instance.new("UIStroke")
		rcs.Color = Win.color3(currentTheme.border)
		rcs.Thickness = 1
		rcs.Parent = repCoachCard
		regSurface(repCoachCard, rcs)

		repCoachText = Instance.new("TextLabel")
		repCoachText.Size = UDim2.new(1, -14, 0, 0)
		repCoachText.Position = UDim2.fromOffset(7, 7)
		repCoachText.AutomaticSize = Enum.AutomaticSize.Y
		repCoachText.BackgroundTransparency = 1
		repCoachText.Font = Enum.Font.Gotham
		repCoachText.TextSize = 11
		repCoachText.TextWrapped = true
		repCoachText.TextXAlignment = Enum.TextXAlignment.Left
		repCoachText.TextYAlignment = Enum.TextYAlignment.Top
		repCoachText.TextColor3 = Win.color3(currentTheme.text)
		repCoachText.Text = ""
		repCoachText.Parent = repCoachCard
		regText(repCoachText)

		repCtrlGrid = Instance.new("Frame")
		repCtrlGrid.Size = UDim2.new(1, 0, 0, 60)
		repCtrlGrid.Position = UDim2.new(0, 0, 1, -60)
		repCtrlGrid.BackgroundTransparency = 1
		repCtrlGrid.Parent = repWorkBox
		local rcg = Instance.new("UIGridLayout")
		rcg.CellSize = UDim2.new(0.32, 0, 0, 27)
		rcg.CellPadding = UDim2.new(0.02, 0, 0, 5)
		rcg.Parent = repCtrlGrid
	end

	local function buildOpeningCueBoardOverlay(course)
		if not course or not course.blueprint then return end
		boardView.clearCueSquares()
		boardView.clearPlanArrows()
		if course.blueprint.cueSquares then
			boardView.setCueSquares(course.blueprint.cueSquares, { 242, 184, 62 })
		end
		if course.blueprint.cueArrows then
			boardView.setPlanArrows(course.blueprint.cueArrows)
		end
	end

	local function advanceRepertoireOpponent(fromAuto)
		if not repState or not repState.active or repState.mode ~= "drill" or repState.finished then return end
		local playerSide = repState.course.side
		if pos.side == playerSide then
			-- Reached a player turn: display the semantic cue!
			local expNode = repState.activeLine and repState.activeLine.moves[repState.plyIdx]
			if not expNode then
				-- Check if tree has any child for player
				local treeChildKey = repState.treeNode and repState.treeNode.childOrder and repState.treeNode.childOrder[1]
				if not treeChildKey then
					repState.finished = true
					local lineId = repState.activeLine and repState.activeLine.id or repState.course.id
					local card = Engine.Repertoire.recordResult(repertoireSRS, lineId, repState.cleanSolve)
					vault.setSetting("repertoireSRS", repertoireSRS)
					if (card.level or 0) >= 3 then
						botPrefs.syncAchievements({ openingMastered = true }, notify)
					end
					playSound("gameover")
					repState.feedback = string.format("Branch Complete! SRS Level %d (Streak %d).\nTry another opponent branch or click 'Spar Bot' to play out the middlegame!", card.level or 1, card.streak or 0)
					syncBoard()
					notify(string.format("Branch Complete! SRS Lv %d", card.level or 1))
					return
				end
			else
				repState.hintTier = 0
				repState.feedback = (repState.lastOppNote and (repState.lastOppNote .. "\n\n") or "")
					.. "GOAL: " .. (expNode.cue or "Find the plan-driven move.")
				syncBoard()
			end
			return
		end

		-- Opponent's turn in Drill: follow activeLine (or branch randomly if in multi-branch)
		local nextSpec = repState.activeLine and repState.activeLine.moves[repState.plyIdx]
		if not nextSpec then
			repState.finished = true
			local lineId = repState.activeLine and repState.activeLine.id or repState.course.id
			local card = Engine.Repertoire.recordResult(repertoireSRS, lineId, repState.cleanSolve)
			vault.setSetting("repertoireSRS", repertoireSRS)
			playSound("gameover")
			repState.feedback = string.format("Branch Complete! SRS Level %d (Streak %d).\nReady to Spar vs Bot or review next due line!", card.level or 1, card.streak or 0)
			syncBoard()
			notify(string.format("Branch Complete! SRS Lv %d", card.level or 1))
			return
		end

		local m = Engine.matchUCI(pos, nextSpec.uci)
		if not m then return end
		repState.busy = true
		local function doOpp()
			if not app.alive or not repState or not repState.active then return end
			repState.busy = false
			if repState.treeNode and repState.treeNode.children and repState.treeNode.children[nextSpec.uci] then
				repState.treeNode = repState.treeNode.children[nextSpec.uci]
			end
			repState.plyIdx = repState.plyIdx + 1
			repState.lastOppNote = nextSpec.plan and ("Opponent: " .. nextSpec.plan) or nil
			commitMove(m, true)
			advanceRepertoireOpponent(true)
		end
		if fromAuto and type(task) == "table" and type(task.wait) == "function" then
			spawnTask(function()
				waitFrame(0.18)
				doOpp()
			end)
		else
			doOpp()
		end
	end

	function app.startOpeningCourse(courseIdOrIdx, mode, lineId)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Opening Trainer disabled during live 2P Relay")
			return false
		end
		app.dismissWelcome(true)
		local course = Engine.Repertoire.get(courseIdOrIdx or 1)
		if not course then
			notify("Opening course not found: " .. tostring(courseIdOrIdx))
			return false
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()

		local chosenLine = course.lines[1]
		if lineId then
			for _, ln in ipairs(course.lines) do
				if ln.id == lineId then chosenLine = ln break end
			end
		elseif mode == "drill" then
			-- Pick a due branch line first (anti-rote varied opponent replies!), else cycle randomly
			local due = Engine.Repertoire.dueLines(repertoireSRS, os.time(), course.id)
			if #due > 0 then
				chosenLine = due[1].line
			elseif #course.lines > 1 then
				chosenLine = course.lines[math.random(1, #course.lines)]
			end
		end

		local tree = Engine.Repertoire.buildTree(course)
		local chosenMode = mode or "blueprint"
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		flipped = (course.side == Engine.BLACK)

		repState = {
			active = true,
			course = course,
			mode = chosenMode,
			tree = tree,
			treeNode = tree,
			activeLine = chosenLine,
			plyIdx = 1,
			tourIdx = 0,
			hintTier = 0,
			cleanSolve = true,
			finished = false,
			busy = false,
			showCatalog = false,
			feedback = "",
			lastOppNote = nil,
		}
		if activeTab ~= "openings" then
			app.setTab("openings")
		end
		boardView.clearArrow()
		boardView.clearHintHighlight()
		boardView.clearMoveBadge()
		boardView.clearAnnotations()

		if chosenMode == "blueprint" then
			-- Load the signature tabiya position so the learner immediately sees the structure + plan arrows!
			if course.blueprint and course.blueprint.tabiya then
				for tok in course.blueprint.tabiya:gmatch("%S+") do
					local m = Engine.matchUCI(pos, tok)
					if m then commitMove(m, true) end
				end
			end
			buildOpeningCueBoardOverlay(course)
			repState.feedback = "Read the 5 Strategic Questions below BEFORE drilling!"
			syncBoard()
			notify("Blueprint: " .. course.name)
		elseif chosenMode == "tour" then
			repState.tourIdx = 0
			repState.feedback = "Guided Tour (" .. chosenLine.name .. "): Step through with Next -> to learn every idea!"
			syncBoard()
			notify("Tour: " .. chosenLine.name)
		else
			repState.feedback = "Concept Drill: " .. chosenLine.name
			syncBoard()
			advanceRepertoireOpponent(false)
		end
		return true
	end

	function app.startNextDueOpening()
		local due = Engine.Repertoire.dueLines(repertoireSRS, os.time())
		if #due > 0 then
			return app.startOpeningCourse(due[1].course.id, "drill", due[1].line.id)
		end
		return app.startOpeningCourse(1, "drill")
	end

	function app.showOpeningHint()
		if not repState or not repState.active or repState.mode ~= "drill" or repState.finished then return false end
		local mv = repState.activeLine and repState.activeLine.moves[repState.plyIdx]
		if not mv then return false end
		repState.hintTier = math.min(3, (repState.hintTier or 0) + 1)
		if repState.hintTier == 1 then
			repState.feedback = "HINT (Tier 1 Concept): " .. (mv.hint or mv.cue or "Think about the strategic goal!")
			refreshOpeningsUI()
			notify("Hint 1/3: Concept clue shown")
		elseif repState.hintTier == 2 then
			local f = Engine.parseSquare(mv.uci:sub(1, 2))
			if f then boardView.setHintHighlight(f) end
			repState.feedback = string.format("HINT (Tier 2 Piece): Move the highlighted piece on %s. (%s)", mv.uci:sub(1, 2), mv.hint or "")
			refreshOpeningsUI()
			notify("Hint 2/3: Piece square " .. mv.uci:sub(1, 2))
		else
			repState.cleanSolve = false
			local f = Engine.parseSquare(mv.uci:sub(1, 2))
			local t = Engine.parseSquare(mv.uci:sub(3, 4))
			if f and t then boardView.setArrow(f, t, currentTheme.accent) end
			repState.feedback = "HINT (Tier 3 Reveal): Play " .. mv.uci .. " — " .. (mv.plan or "")
			refreshOpeningsUI()
			notify("Hint 3/3: Arrow revealed")
		end
		return true
	end

	function app.stepOpeningTour(delta)
		if not repState or not repState.active or repState.mode ~= "tour" then return false end
		local mvs = repState.activeLine.moves
		local nextIdx = math.max(0, math.min(#mvs, (repState.tourIdx or 0) + delta))
		pos = Engine.initialPosition()
		startFEN = nil
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		for i = 1, nextIdx do
			local m = Engine.matchUCI(pos, mvs[i].uci)
			if m then commitMove(m, true) end
		end
		repState.tourIdx = nextIdx
		boardView.clearArrow()
		if nextIdx == 0 then
			repState.feedback = "Start of " .. repState.activeLine.name .. ". Press Next -> to walk through each plan!"
		else
			local curMv = mvs[nextIdx]
			repState.feedback = string.format("Ply %d (%s): %s", nextIdx, sanLog[nextIdx] or curMv.uci, curMv.plan or curMv.cue or "")
			if curMv.uci and #curMv.uci >= 4 then
				local f = Engine.parseSquare(curMv.uci:sub(1, 2))
				local t = Engine.parseSquare(curMv.uci:sub(3, 4))
				if f and t then boardView.setArrow(f, t, currentTheme.accent) end
			end
		end
		syncBoard()
		return true
	end

	function app.sparCurrentOpening()
		if not repState or not repState.active then return false end
		local uciParts = {}
		for _, m in ipairs(historyMoves) do
			uciParts[#uciParts + 1] = Engine.toUCI(m)
		end
		if #uciParts == 0 and repState.activeLine then
			for _, mv in ipairs(repState.activeLine.moves) do
				uciParts[#uciParts + 1] = mv.uci
			end
		end
		local label = repState.course.eco .. " " .. (repState.activeLine and repState.activeLine.name or repState.course.name)
		local playSide = repState.course.side
		app.setTab("play")
		return app.startOpeningPractice(table.concat(uciParts, " "), label, playSide)
	end

	local repBtn1 = makeRoundButton(repCtrlGrid, "Hint (1-3)", UDim2.fromScale(1, 1), nil, function()
		if not repState then return end
		if repState.mode == "tour" then app.stepOpeningTour(-1)
		elseif repState.mode == "blueprint" then buildOpeningCueBoardOverlay(repState.course); notify("Highlighted key breaks & squares!")
		else app.showOpeningHint() end
	end)
	local repBtn2 = makeRoundButton(repCtrlGrid, "Next Branch", UDim2.fromScale(1, 1), nil, function()
		if not repState then return end
		if repState.mode == "tour" then
			app.stepOpeningTour(1)
		else
			local lines = repState.course.lines
			local curIdx = 1
			for i, ln in ipairs(lines) do if repState.activeLine and ln.id == repState.activeLine.id then curIdx = i break end end
			local nextLn = lines[(curIdx % #lines) + 1]
			app.startOpeningCourse(repState.course.id, (repState.mode == "blueprint") and "drill" or repState.mode, nextLn.id)
		end
	end)
	local repBtn3 = makeRoundButton(repCtrlGrid, "Spar vs Bot", UDim2.fromScale(1, 1), nil, app.sparCurrentOpening)
	local repBtn4 = makeRoundButton(repCtrlGrid, "Blueprint", UDim2.fromScale(1, 1), nil, function()
		if repState then app.startOpeningCourse(repState.course.id, "blueprint", repState.activeLine and repState.activeLine.id) end
	end)
	local repBtn5 = makeRoundButton(repCtrlGrid, "Start Drill", UDim2.fromScale(1, 1), nil, function()
		if repState then app.startOpeningCourse(repState.course.id, "drill", repState.activeLine and repState.activeLine.id) end
	end)
	local repBtn6 = makeRoundButton(repCtrlGrid, "Due Next", UDim2.fromScale(1, 1), nil, app.startNextDueOpening)

	refreshOpeningsUI = function()
		local due = Engine.Repertoire.dueLines(repertoireSRS, os.time())
		repDueBtn.Text = string.format("Due Review: %d lines", #due)
		local showCatalog = (not repState) or (not repState.active) or (repState.showCatalog == true)
		if showCatalog then
			repModeBar.Visible = false
			repWorkBox.Visible = false
			repCatalogScroll.Visible = true
			for i = 1, #repCatalogRows do repCatalogRows[i]:Destroy() end
			repCatalogRows = {}
			for idx, c in ipairs(Engine.Repertoire.list()) do
				local mastered, _, total = Engine.Repertoire.courseMastery(repertoireSRS, c.id)
				local sideTag = (c.side == Engine.WHITE) and "W" or "B"
				local row = Instance.new("TextButton")
				row.Size = UDim2.new(1, -6, 0, 48)
				row.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
				row.BorderSizePixel = 0
				row.Text = ""
				row.LayoutOrder = idx
				row.Parent = repCatalogScroll
				local rc = Instance.new("UICorner")
				rc.CornerRadius = UDim.new(0, 6)
				rc.Parent = row
				local rs = Instance.new("UIStroke")
				rs.Color = Win.color3(currentTheme.border)
				rs.Thickness = 1
				rs.Parent = row

				local badge = Instance.new("TextLabel")
				badge.Size = UDim2.fromOffset(26, 26)
				badge.Position = UDim2.fromOffset(6, 11)
				badge.BackgroundColor3 = (c.side == Engine.WHITE) and Color3.fromRGB(236, 240, 246) or Color3.fromRGB(36, 40, 48)
				badge.BorderSizePixel = 0
				badge.Font = Enum.Font.GothamBlack
				badge.TextSize = 11
				badge.TextColor3 = (c.side == Engine.WHITE) and Color3.fromRGB(24, 28, 36) or Color3.fromRGB(240, 244, 250)
				badge.Text = sideTag
				badge.Parent = row
				local bc3 = Instance.new("UICorner")
				bc3.CornerRadius = UDim.new(0, 5)
				bc3.Parent = badge

				local tLbl = Instance.new("TextLabel")
				tLbl.Size = UDim2.new(1, -42, 0, 18)
				tLbl.Position = UDim2.fromOffset(38, 4)
				tLbl.BackgroundTransparency = 1
				tLbl.Font = Enum.Font.GothamBold
				tLbl.TextSize = 11
				tLbl.TextTruncate = Enum.TextTruncate and Enum.TextTruncate.AtEnd or nil
				tLbl.TextXAlignment = Enum.TextXAlignment.Left
				tLbl.TextColor3 = Win.color3(currentTheme.text)
				tLbl.Text = string.format("%s · %s (%d/%d Lv3+)", c.eco, c.name, mastered, total)
				tLbl.Parent = row

				local sLbl = Instance.new("TextLabel")
				sLbl.Size = UDim2.new(1, -42, 0, 22)
				sLbl.Position = UDim2.fromOffset(38, 22)
				sLbl.BackgroundTransparency = 1
				sLbl.Font = Enum.Font.Gotham
				sLbl.TextSize = 10
				sLbl.TextWrapped = true
				sLbl.TextXAlignment = Enum.TextXAlignment.Left
				sLbl.TextColor3 = Win.color3(currentTheme.mutedText)
				sLbl.Text = c.tag .. " — " .. tostring(#c.lines) .. " branches"
				sLbl.Parent = row

				row.MouseButton1Click:Connect(function()
					app.startOpeningCourse(c.id, "blueprint")
				end)
				repCatalogRows[#repCatalogRows + 1] = row
			end
			return
		end

		repCatalogScroll.Visible = false
		repModeBar.Visible = true
		repWorkBox.Visible = true
		for id, entry in pairs(repModeBtns) do
			local on = (id == repState.mode)
			entry.btn.BackgroundColor3 = Win.color3(on and currentTheme.accent or currentTheme.surfaceBg)
			entry.stroke.Color = Win.color3(on and currentTheme.accent or currentTheme.border)
		end

		local c = repState.course
		local bp = c.blueprint
		if repState.mode == "blueprint" then
			repBtn1.Text = "Plan Arrows"
			repBtn2.Text = "Tour Line"
			repCoachText.Text = string.format(
				"%s (%s)\n%s\n\n1. PAWN BREAKS: %s\n\n2. KING SAFETY: %s\n\n3. BEST PIECE: %s\n\n4. MIDDLEGAME PLAN: %s\n\n5. WATCH OUT: %s",
				c.name, c.eco, c.summary,
				bp.pawnStructure, bp.kingSafety, bp.bestPiece, bp.middlegamePlan, bp.watchOut
			)
		elseif repState.mode == "tour" then
			repBtn1.Text = "<- Prev"
			repBtn2.Text = "Next ->"
			local ln = repState.activeLine
			repCoachText.Text = string.format(
				"GUIDED TOUR: %s\nBranch %s (%d plies)\n\n%s\n\nTip: Switch to 'Drill SRS' once you understand WHY each move is played!",
				c.name, ln.name, #ln.moves, repState.feedback or ""
			)
		else
			repBtn1.Text = "Hint (1-3)"
			repBtn2.Text = "Next Branch"
			local ln = repState.activeLine
			local card = Engine.Repertoire.getCard(repertoireSRS, ln.id)
			repCoachText.Text = string.format(
				"CONCEPT DRILL · %s\nBranch: %s (SRS Lv %d · Streak %d)\n\n%s",
				c.eco, ln.name, card.level or 0, card.streak or 0, repState.feedback or ""
			)
		end
	end

	-- =========================================================================
	-- TRAIN TAB UI (Puzzles, Rush, Endgames, Coord Drill, Blindfold)
	-- =========================================================================
	local trainStatsLabel, trainScroll
	botPrefs.trainStatusFilter, botPrefs.trainRatingFilter = "All", "All"
	local trainRows = {}
	local showHintArrow
	do
		local trainTopRow = Instance.new("Frame")
		trainTopRow.Name = "TrainingActions"
		trainTopRow.Size = UDim2.new(1, 0, 0, 171)
		trainTopRow.BackgroundTransparency = 1
		trainTopRow.Parent = trainPanel
		local trainTopGrid = Instance.new("UIGridLayout")
		trainTopGrid.CellSize = UDim2.new(0.49, 0, 0, 25)
		trainTopGrid.CellPadding = UDim2.new(0.02, 0, 0, 3)
		trainTopGrid.SortOrder = Enum.SortOrder.LayoutOrder
		trainTopGrid.Parent = trainTopRow

		trainStatsLabel = Instance.new("TextLabel")
		trainStatsLabel.Name = "TrainingProgress"
		trainStatsLabel.Size = UDim2.new(1, 0, 0, 32)
		trainStatsLabel.Position = UDim2.fromOffset(0, 173)
		trainStatsLabel.TextWrapped = true
		trainStatsLabel.BackgroundTransparency = 1
		trainStatsLabel.Font = Enum.Font.GothamBold
		trainStatsLabel.TextSize = 11
		trainStatsLabel.TextXAlignment = Enum.TextXAlignment.Left
		trainStatsLabel.TextColor3 = Win.color3(currentTheme.accent)
		trainStatsLabel.Text = "Rating 1200 · Daily 0 · Rush Best 0 · Coord Best 0"
		trainStatsLabel.Parent = trainPanel
		regAccent(trainStatsLabel)

		local filterRow = Instance.new("Frame")
		filterRow.Name = "TrainingFilters"
		filterRow.Size = UDim2.new(1, 0, 0, 28)
		filterRow.Position = UDim2.fromOffset(0, 208)
		filterRow.BackgroundTransparency = 1
		filterRow.Parent = trainPanel
		tabButtons._layout.trainingActions = trainTopRow
		tabButtons._layout.trainingGrid = trainTopGrid
		tabButtons._layout.trainingProgress = trainStatsLabel
		tabButtons._layout.trainingFilters = filterRow
		botPrefs.trainStatusButton = makeRoundButton(filterRow, "Status: All", UDim2.new(0.38, 0, 1, 0), UDim2.fromScale(0, 0), function()
			local nextFilter = ({ All = "Unsolved", Unsolved = "Retry", Retry = "Solved", Solved = "All" })[botPrefs.trainStatusFilter]
			app.setTrainingFilters(nextFilter, botPrefs.trainRatingFilter)
		end)
		botPrefs.trainStatusButton.Name = "StatusFilter"
		botPrefs.trainRatingButton = makeRoundButton(filterRow, "Rating: All", UDim2.new(0.38, 0, 1, 0), UDim2.fromScale(0.39, 0), function()
			local nextFilter = ({ All = "Under 1200", ["Under 1200"] = "1200-1599", ["1200-1599"] = "1600+", ["1600+"] = "All" })[botPrefs.trainRatingFilter]
			app.setTrainingFilters(botPrefs.trainStatusFilter, nextFilter)
		end)
		botPrefs.trainRatingButton.Name = "RatingFilter"
		local trainHint = makeRoundButton(filterRow, "Hint", UDim2.new(0.22, 0, 1, 0), UDim2.fromScale(0.78, 0), function()
			if showHintArrow then showHintArrow() end
		end)
		trainHint.Name = "TrainingHint"

		trainScroll = Instance.new("ScrollingFrame")
		trainScroll.Name = "TrainingCatalog"
		trainScroll.Size = UDim2.new(1, 0, 1, -240)
		trainScroll.Position = UDim2.fromOffset(0, 240)
		trainScroll.BackgroundTransparency = 1
		trainScroll.BorderSizePixel = 0
		trainScroll.ScrollBarThickness = 5
		trainScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		trainScroll.CanvasSize = UDim2.fromOffset(0, 0)
		trainScroll.Parent = trainPanel
		tabButtons._layout.trainingCatalog = trainScroll
		local trainListLayout = Instance.new("UIListLayout")
		trainListLayout.Padding = UDim.new(0, 4)
		trainListLayout.SortOrder = Enum.SortOrder.LayoutOrder
		trainListLayout.Parent = trainScroll

		local expanded, touchPortrait = false, false
		local advanced = {}
		local actions = {
			{ "Adaptive Puzzle", function() app.pickAdaptivePuzzle() end },
			{ "Daily Puzzle", function() app.startDailyPuzzle() end },
			{ "Puzzle Rush 3m", function() app.startPuzzleRush(180) end },
			{ "Next Puzzle", function() app.nextPuzzle() end },
			{ "Weakest Theme", function() app.practiceWeakestTheme() end },
			{ "Retry Misses", function() app.retryMissedPuzzle() end },
			{ "Continue Training", function() app.continueTraining() end },
			{ "Coord Drill 30s", function()
				if coordState and coordState.active then app.stopCoordDrill() else app.startCoordDrill(30) end
			end },
			{ "Gauntlet Ladder", function() app.startGauntletMatch() end },
			{ "Master Studies", function() app.startStudy(1) end },
			{ "Endgame Coach", function() app.endgameCoach() end },
			{ "Blindfold (B)", function() app.toggleBlindfold() end },
			{ "Threat Scan", function() app.toggleThreatScanner() end },
		}
		for i, action in ipairs(actions) do
			local button = makeRoundButton(trainTopRow, action[1], UDim2.fromScale(1, 1), nil, action[2])
			button.Name = "TrainingAction_" .. tostring(i)
			button.LayoutOrder = i
			if i > 7 then
				button.Visible = false
				advanced[#advanced + 1] = button
			end
		end
		local moreButton
		local function layoutTraining(isTouchPortrait)
			touchPortrait = isTouchPortrait == true
			local height = touchPortrait and 34 or 25
			local rows = math.ceil((8 + (expanded and #advanced or 0)) / 2)
			local gridHeight = rows * (height + 3) - 3
			trainTopGrid.CellSize = UDim2.new(0.49, 0, 0, height)
			trainTopRow.Size = UDim2.new(1, 0, 0, gridHeight)
			trainStatsLabel.Position = UDim2.fromOffset(0, gridHeight + 4)
			filterRow.Position = UDim2.fromOffset(0, gridHeight + 40)
			trainScroll.Position = UDim2.fromOffset(0, gridHeight + 72)
			trainScroll.Size = UDim2.new(1, 0, 1, -(gridHeight + 72))
		end
		moreButton = makeRoundButton(trainTopRow, "More tools +", UDim2.fromScale(1, 1), nil, function()
			expanded = not expanded
			for _, button in ipairs(advanced) do button.Visible = expanded end
			moreButton.Text = expanded and "Fewer tools −" or "More tools +"
			layoutTraining(touchPortrait)
		end)
		moreButton.Name = "TrainingMore"
		moreButton.LayoutOrder = #actions + 1
		tabButtons._layout.layoutTraining = layoutTraining
		layoutTraining(false)
	end

	botPrefs.matchesTrainingFilters = function(puzzle)
		local solved = botPrefs.solvedPuzzles[puzzle.id] == true
		local retry = botPrefs.retryPuzzles[puzzle.id] == true
		if botPrefs.trainStatusFilter == "Solved" and not solved then return false end
		if botPrefs.trainStatusFilter == "Unsolved" and solved then return false end
		if botPrefs.trainStatusFilter == "Retry" and not retry then return false end
		local rating = tonumber(puzzle.rating) or 0
		if botPrefs.trainRatingFilter == "Under 1200" and rating >= 1200 then return false end
		if botPrefs.trainRatingFilter == "1200-1599" and (rating < 1200 or rating >= 1600) then return false end
		if botPrefs.trainRatingFilter == "1600+" and rating < 1600 then return false end
		return true
	end

	function app.setTrainingFilters(status, rating)
		if isRelayFairPlayLocked() then return false end
		local validStatus = { All = true, Unsolved = true, Retry = true, Solved = true }
		local validRating = { All = true, ["Under 1200"] = true, ["1200-1599"] = true, ["1600+"] = true }
		if not validStatus[status] or not validRating[rating] then return false end
		botPrefs.trainStatusFilter, botPrefs.trainRatingFilter = status, rating
		if refreshTrainUI then refreshTrainUI() end
		return true
	end

	function app.getTrainingCatalog()
		if isRelayFairPlayLocked() then return {}, "fair-play-lock" end
		local result = {}
		for _, puzzle in ipairs(Engine.Puzzles.list()) do
			if botPrefs.matchesTrainingFilters(puzzle) then result[#result + 1] = puzzle.id end
		end
		return result
	end

	refreshTrainUI = function()
		if activeTab ~= "train" then return end
		botPrefs.trainStatusButton.Text = "Status: " .. botPrefs.trainStatusFilter
		botPrefs.trainRatingButton.Text = "Rating: " .. botPrefs.trainRatingFilter
		local unl, totA = Engine.Profile.unlockedCount(botPrefs.profile)
		local _, overallAcc = Engine.Trainer.summarizeThemeStats(botPrefs.themeStats)
		local solved = 0
		for _, puzzle in ipairs(Engine.Puzzles.list()) do
			if botPrefs.solvedPuzzles[puzzle.id] then solved = solved + 1 end
		end
		trainStatsLabel.Text = string.format(
			"Solved %d/%d · Rating %d · Accuracy %d%%\nDaily streak %d · Rush best %d · Badges %d/%d",
			solved, Engine.Puzzles.count(), puzzleRating, overallAcc, botPrefs.profile.dailyStreak or 0, puzzleRushBest, unl, totA
		)
		for i = 1, #trainRows do trainRows[i]:Destroy() end
		trainRows = {}
		local orderIdx = 0
		for _, eg in ipairs(Engine.Puzzles.listEndgames()) do
			if botPrefs.trainStatusFilter == "All" and botPrefs.trainRatingFilter == "All" then
			orderIdx = orderIdx + 1
			local b = makeRoundButton(trainScroll, string.format("[Endgame] %s — %s", eg.title, eg.goal), UDim2.new(1, -6, 0, 36), nil, function()
				app.startEndgameDrill(eg.id)
			end, true, true)
			b.TextSize = 10
			b.TextXAlignment = Enum.TextXAlignment.Left
			b.LayoutOrder = orderIdx
			trainRows[#trainRows + 1] = b
			end
		end
		for idx, pz in ipairs(Engine.Puzzles.list()) do
			if botPrefs.matchesTrainingFilters(pz) then
			orderIdx = orderIdx + 1
			local b = makeRoundButton(trainScroll, string.format("[%s #%d · %d] %s (%s)", botPrefs.solvedPuzzles[pz.id] and "Solved" or "Puzzle", idx, pz.rating, pz.title, pz.theme), UDim2.new(1, -6, 0, 36), nil, function()
				app.startPuzzle(pz.id)
			end, true, true)
			b.TextSize = 10
			b.TextXAlignment = Enum.TextXAlignment.Left
			b.LayoutOrder = orderIdx
			trainRows[#trainRows + 1] = b
			end
		end
		if orderIdx == 0 then
			local empty = makeRoundButton(trainScroll, "No puzzles match these filters", UDim2.new(1, -6, 0, 32), nil, nil, true, true)
			trainRows[#trainRows + 1] = empty
		end
	end

	-- =========================================================================
	-- REVIEW TAB UI (Live Multi-PV, Analyze Game, Mistakes, Vault & Themes)
	-- =========================================================================
	local revLiveBtn, revAnalyzeBtn, revMistakeBtn, revBlunderBtn, revInfoLabel
	local revThemeBtns = {}
	do
		local revBtnGrid = Instance.new("Frame")
		revBtnGrid.Size = UDim2.new(1, 0, 0, 114)
		revBtnGrid.BackgroundTransparency = 1
		revBtnGrid.Parent = reviewPanel
		local revGrid = Instance.new("UIGridLayout")
		revGrid.CellSize = UDim2.new(0.49, 0, 0, 24)
		revGrid.CellPadding = UDim2.new(0.02, 0, 0, 4)
		revGrid.Parent = revBtnGrid

		revLiveBtn = makeRoundButton(revBtnGrid, "Live Multi-PV: OFF", UDim2.fromScale(1, 1), nil, function() app.toggleAnalysis() end)
		revAnalyzeBtn = makeRoundButton(revBtnGrid, "Analyze Game", UDim2.fromScale(1, 1), nil, function() app.reviewGame() end)
		makeRoundButton(revBtnGrid, "<- Prev Key Move", UDim2.fromScale(1, 1), nil, function() app.stepError(-1) end)
		makeRoundButton(revBtnGrid, "Next Key Move ->", UDim2.fromScale(1, 1), nil, function() app.stepError(1) end)
		revMistakeBtn = makeRoundButton(revBtnGrid, "Fix Mistakes Drill", UDim2.fromScale(1, 1), nil, function() app.startMistakeDrills() end)
		makeRoundButton(revBtnGrid, "Annotated PGN", UDim2.fromScale(1, 1), nil, function()
			local apgn = app.exportAnnotatedPGN()
			notify("Exported Annotated PGN (" .. tostring(#apgn) .. " chars)")
			if refreshReviewTabUI then refreshReviewTabUI() end
		end)
		revBlunderBtn = makeRoundButton(revBtnGrid, "Blunder Guard", UDim2.fromScale(1, 1), nil, function() app.toggleBlunderGuard() end)
		makeRoundButton(revBtnGrid, "Save Game to Vault", UDim2.fromScale(1, 1), nil, function()
			local _, res = Engine.gameStatus(pos, repCounts)
			local ok = vault.recordGame({
				pgn = app.exportAnnotatedPGN(),
				result = res or "*",
				preset = currentPreset,
				fen = Engine.toFEN(pos),
			})
			notify(ok and ("Saved (" .. vault.backend .. ")") or "Save failed")
			refreshReviewTabUI()
		end)

		local revThemeRow = Instance.new("Frame")
		revThemeRow.Size = UDim2.new(1, 0, 0, 48)
		revThemeRow.Position = UDim2.fromOffset(0, 118)
		revThemeRow.BackgroundTransparency = 1
		revThemeRow.Parent = reviewPanel
		local revThemeGrid = Instance.new("UIGridLayout")
		revThemeGrid.CellSize = UDim2.new(0.19, 0, 0, 21)
		revThemeGrid.CellPadding = UDim2.new(0.01, 0, 0, 4)
		revThemeGrid.Parent = revThemeRow
		for _, th in ipairs(Mods.listThemes()) do
			local shortName = th.name:match("^%S+") or th.id
			local b, st = makeRoundButton(revThemeRow, shortName, UDim2.fromScale(1, 1), nil, function()
				app.setTheme(th.id)
			end)
			b.TextSize = 9
			revThemeBtns[th.id] = { btn = b, stroke = st }
		end

		local revInfoBox = Instance.new("ScrollingFrame")
		revInfoBox.Size = UDim2.new(1, 0, 1, -172)
		revInfoBox.Position = UDim2.fromOffset(0, 170)
		revInfoBox.BackgroundColor3 = Win.color3(currentTheme.surfaceBg)
		revInfoBox.BorderSizePixel = 0
		revInfoBox.ScrollBarThickness = 4
		revInfoBox.AutomaticCanvasSize = Enum.AutomaticSize.Y
		revInfoBox.CanvasSize = UDim2.fromOffset(0, 0)
		revInfoBox.Parent = reviewPanel
		local ribc = Instance.new("UICorner")
		ribc.CornerRadius = UDim.new(0, 6)
		ribc.Parent = revInfoBox
		regSurface(revInfoBox, nil)

		revInfoLabel = Instance.new("TextLabel")
		revInfoLabel.Size = UDim2.new(1, -12, 0, 0)
		revInfoLabel.Position = UDim2.fromOffset(6, 6)
		revInfoLabel.AutomaticSize = Enum.AutomaticSize.Y
		revInfoLabel.BackgroundTransparency = 1
		revInfoLabel.Font = Enum.Font.Code
		revInfoLabel.TextSize = 11
		revInfoLabel.TextWrapped = true
		revInfoLabel.TextXAlignment = Enum.TextXAlignment.Left
		revInfoLabel.TextYAlignment = Enum.TextYAlignment.Top
		revInfoLabel.TextColor3 = Win.color3(currentTheme.text)
		revInfoLabel.Text = "Enable Live Multi-PV or click Analyze Game after finishing a game."
		revInfoLabel.Parent = revInfoBox
		regText(revInfoLabel)
	end

	refreshReviewTabUI = function()
		local locked = isRelayFairPlayLocked()
		revLiveBtn.Visible = not locked
		revAnalyzeBtn.Visible = not locked
		revMistakeBtn.Visible = not locked
		revBlunderBtn.Visible = not locked
		revLiveBtn.Text = locked and "Multi-PV [Lock]" or (analysisMode and "Multi-PV: ON" or "Multi-PV: OFF")
		for id, entry in pairs(revThemeBtns) do
			local on = (id == currentTheme.id)
			entry.btn.BackgroundColor3 = Win.color3(on and currentTheme.accent or currentTheme.surfaceBg)
			entry.stroke.Color = Win.color3(on and currentTheme.accent or currentTheme.border)
		end
		if locked then
			revInfoLabel.Text = "FAIR PLAY LOCK ACTIVE: Hints, Live Multi-PV, Eval Bar & Analyze Game are hidden and locked until your live match finishes!"
			return
		end
		local parts = {}
		local pRank = Engine.Profile.getTitle(botPrefs.profile.elo)
		local unlA, totA = Engine.Profile.unlockedCount(botPrefs.profile)
		local gSum = Engine.Gauntlet.summary(botPrefs.gauntlet)
		parts[#parts + 1] = string.format(
			"PROFILE: [%s] %s · %d Elo (Peak %d) · %dW-%dL-%dD · Badges %d/%d",
			pRank.code, pRank.name, botPrefs.profile.elo, botPrefs.profile.peakElo or botPrefs.profile.elo,
			botPrefs.profile.wins or 0, botPrefs.profile.losses or 0, botPrefs.profile.draws or 0, unlA, totA
		)
		parts[#parts + 1] = string.format(
			"GAUNTLET: %d/%d Cleared (%s) · Blunder Guard: %s",
			gSum.clearedCount, gSum.totalStages, gSum.crownEarned and "CROWN EARNED!" or gSum.current.name,
			botPrefs.blunderGuard and "ON" or "OFF"
		)
		if botPrefs.editor and botPrefs.editor.active then
			local okEd, errEd = Engine.Studies.validateEditor(botPrefs.editor)
			parts[#parts + 1] = string.format(
				"BOARD EDITOR ACTIVE: Click squares to place/toggle pieces · Turn: %s · Status: %s · Click 'Edit Board' or run 'Apply Editor FEN' in Ctrl+K to play!",
				(botPrefs.editor.side == Engine.WHITE) and "White" or "Black",
				okEd and "VALID FEN" or tostring(errEd)
			)
		elseif botPrefs.activeStudy and botPrefs.activeStudy.compiled then
			local comp = botPrefs.activeStudy.compiled
			local stPly = botPrefs.activeStudy.ply or 0
			local noteStr = comp.notes[stPly] or "(Step through moves with Left/Right or Ctrl+K Step Study)"
			parts[#parts + 1] = string.format("STUDY [%d/%d]: %s — %s", stPly, #comp.moves, comp.title, noteStr)
		end
		if analysisMode and analysisLineText ~= "" then
			parts[#parts + 1] = string.format("MULTI-PV TOP LINES (d%d/%d):\n%s", lastTelemetry.depth or 0, botPrefs.lastSeldepth or 0, analysisLineText)
		elseif reviewData then
			parts[#parts + 1] = string.format(
				"GAME REVIEW SUMMARY:\nWhite: %.1f%% acc | ACPL %.1f | Est. Elo %d\nBlack: %.1f%% acc | ACPL %.1f | Est. Elo %d\nClick any bar in EvalGraph above to jump to that move!",
				reviewData.white.accuracy, reviewData.white.acpl or 0, reviewData.white.perfElo,
				reviewData.black.accuracy, reviewData.black.acpl or 0, reviewData.black.perfElo
			)
		else
			parts[#parts + 1] = "Tip: Toggle 'Multi-PV', run 'Analyze Game', or open Ctrl+K for 10 Master Studies & Board Editor."
		end
		if botPrefs.lastCoachAdvice and botPrefs.lastCoachAdvice ~= "" then
			parts[#parts + 1] = "COACH ADVICE: " .. botPrefs.lastCoachAdvice
		end
		do
			local tRows, tAcc = Engine.Trainer.summarizeThemeStats(botPrefs.themeStats)
			if #tRows > 0 then
				local topT = {}
				for i = 1, math.min(4, #tRows) do
					topT[#topT + 1] = string.format("%s %d%% (%d/%d)", tRows[i].theme, tRows[i].accuracy, tRows[i].solved, tRows[i].attempts)
				end
				parts[#parts + 1] = string.format("TACTICAL RADAR (%d%% overall · weakest first): %s", tAcc, table.concat(topT, " · "))
			end
		end
		if not isRelayFairPlayLocked() then
			local repPos = Engine.Explorer.positionalReport(pos)
			if repPos then
				parts[#parts + 1] = string.format(
					"WDL ODDS: W %d%% · D %d%% · B %d%% | Mat %+d | Center %+d | Moves %d | Hanging %d",
					repPos.wdl.white, repPos.wdl.draw, repPos.wdl.black,
					math.floor(repPos.materialDiff / 100), repPos.centerDiff, repPos.legalMoves, repPos.hangingCount
				)
			end
			local threats = Engine.Explorer.findThreats(pos)
			if #threats > 0 then
				local tList = {}
				for i = 1, math.min(4, #threats) do
					tList[#tList + 1] = string.format("%s@%s (%s)", threats[i].pieceName, threats[i].squareName, threats[i].label)
				end
				parts[#parts + 1] = "THREAT SCAN: " .. table.concat(tList, " · ")
			end
			if #historyMoves <= 20 then
				local bookList = Engine.Explorer.explore(pos, 5)
				if #bookList > 0 then
					local eList = {}
					for i = 1, #bookList do
						eList[#eList + 1] = string.format("%s [%s] %s", bookList[i].san, bookList[i].tag, bookList[i].name)
					end
					parts[#parts + 1] = "OPENING EXPLORER:\n" .. table.concat(eList, "\n")
				end
			end
		end
		local savedGames = vault.listGames()
		if #savedGames > 0 then
			parts[#parts + 1] = "\nVAULT SAVED GAMES (" .. tostring(#savedGames) .. "):"
			for i = #savedGames, math.max(1, #savedGames - 4), -1 do
				local g = savedGames[i]
				parts[#parts + 1] = string.format("#%d %s (%s): %s", i, tostring(g.result or "*"), tostring(g.preset or "?"), (g.pgn or g.fen or ""):sub(1, 34))
			end
		end
		revInfoLabel.Text = table.concat(parts, "\n")
	end

	-- =========================================================================
	-- BOT, RELAY, LESSON & OPENING DRILL HANDLERS
	-- =========================================================================
	local startRelayPoller
	local onUserMove

	local function executeQueuedPremove()
		if not app.alive or not premovesEnabled or analysisMode or (puzzleState and puzzleState.active)
			or (mistakeDrill and mistakeDrill.active) or (coordState and coordState.active)
			or (lessonState and lessonState.active) or (repState and repState.active) or isGameEnded() then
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
			if m.from == pm.from and (m.to == pm.to or (m.flag == "c" and m.rfrom == pm.to)) then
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
		if not app.alive or botThinking or isGameEnded() or (puzzleState and puzzleState.active)
			or (mistakeDrill and mistakeDrill.active) or (coordState and coordState.active)
			or (lessonState and lessonState.active) or (repState and repState.active) then
			return false
		end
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
				local botCap = best.cap or 0
				local botPromo = (best.promo and best.promo ~= 0)
				local botCastle = (best.flag == "c")
				local san = commitMove(best)
				local stAfter = Engine.gameStatus(pos, repCounts)
				local dName = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])
				if stAfter ~= "checkmate" and stAfter ~= "stalemate" and stAfter ~= "insufficient" and stAfter ~= "threefold" and stAfter ~= "fifty-move" then
					local prevEval = botPrefs.prevBotScore
					botPrefs.prevBotScore = score or 0
					if prevEval and (score or 0) <= -240 and prevEval >= -40 and not botPrefs.muted then
						emitCoachReaction("bot_blunder", { ply = #historyMoves })
					end
					local op = Engine.detectOpening(historyMoves, startFEN)
					local opName = (op and op.name and op.name ~= "Starting Position") and op.name or nil
					local opChanged = (opName ~= nil and opName ~= botPrefs.lastOpeningName)
					if opName then botPrefs.lastOpeningName = opName end
					local banter = emitBotBanter("bot_move", {
						botScore = score or 0,
						prevBotScore = prevEval,
						isCheck = (stAfter == "check"),
						isCastle = botCastle,
						promoted = botPromo,
						capturedType = (botCap ~= 0) and Engine.typeOf(botCap) or nil,
						openingName = opName,
						openingChanged = opChanged,
						ply = #historyMoves,
					})
					if banter and not botPrefs.muted then
						notify(string.format("%s (%s): %s", dName, san, banter))
					else
						notify(string.format("%s played %s (d%d, %d nodes)", dName, san, depth or 0, nodes or 0))
					end
				end
				executeQueuedPremove()
			else
				syncBoard()
			end
		end)
		return true
	end

	showHintArrow = function()
		if isRelayFairPlayLocked() then
			notify("Fair Play: Hints are hidden & locked until the match finishes")
			return false
		end
		if lessonState and lessonState.active then
			return app.showLessonHint()
		end
		if repState and repState.active and repState.mode == "drill" then
			return app.showOpeningHint()
		end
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
					notify("Puzzle Hint (1/2): Move piece on " .. Engine.squareName(m.from) .. " (H again for move)")
				else
					puzzleState.hintStage = 2
					boardView.clearHintHighlight()
					boardView.setArrow(m.from, m.to, currentTheme.accent)
					notify("Puzzle Hint (2/2): Play " .. Engine.toSAN(targetPos, m))
				end
				return true
			end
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

	local function applyRemoteResign(resignRes)
		if isGameEnded() then return false end
		manualGameResult = resignRes
		playSound("gameover")
		finalizeGameRecord(manualGameResult)
		syncBoard()
		notify(string.format("Opponent resigned (%s) — Fair Play unlocked! Click Analyze Game", tostring(manualGameResult)))
		if context.hooks and type(context.hooks.onGameOver) == "function" then
			pcall(context.hooks.onGameOver, manualGameResult)
		end
		return true
	end

	function app.pollRelayOnce()
		if not twoPlayerMode or not (relay.enabled and not botPrefs.localGame) then return false end
		local connection, room, baseUrl = botPrefs.relayConnection, relay.roomId, relay.baseUrl
		local appliedMove, pollError, polled = false, nil, false
		local function currentSession()
			return app.alive and twoPlayerMode and (relay.enabled and not botPrefs.localGame)
				and botPrefs.relayConnection == connection and relay.roomId == room and relay.baseUrl == baseUrl
		end
		local _, ended = Engine.gameStatus(pos, repCounts)
		if not ended and not clockExpiredResult and not manualGameResult and (humanSide == 0 or pos.side ~= humanSide) then
			polled = true
			local called, mv, err = pcall(relay.pollMove, #historyMoves)
			if not currentSession() then return false end
			if not called then pollError = tostring(mv)
			elseif err then pollError = tostring(err) end
			if called and mv and mv.uci then
				local matched = Engine.matchUCI(pos, mv.uci)
				if matched then
					local san = commitMove(matched)
					notify("Opponent played " .. san)
					executeQueuedPremove()
					appliedMove = true
				end
			end
		end
		if type(relay.pollChat) == "function" then
			polled = true
			local called, incoming, err = pcall(relay.pollChat)
			if not currentSession() then return appliedMove end
			if not called then pollError = pollError or tostring(incoming)
			elseif err then pollError = pollError or tostring(err) end
			if called and type(incoming) == "table" and #incoming > 0 then
				local gotVisible = false
				for i = 1, #incoming do
					local m = incoming[i]
					local txt = tostring(m.text or "")
					local resCode = txt:match("^__RESIGN__:(.+)$")
					if resCode then
						applyRemoteResign(resCode)
					else
						gotVisible = true
						local sender = (m.playerId and m.playerId ~= "") and m.playerId or "Opponent"
						local line = string.format("%s: %s", sender, txt)
						pushChatLog(sender, txt, "opponent")
						botPrefs.relayChatText = line
					end
				end
				if gotVisible and not botPrefs.muted and botPrefs.relayChatText ~= "" then
					notify(botPrefs.relayChatText)
				end
			end
		end
		if polled then
			if pollError then
				connection.status = "retrying"
				connection.pollFailures = math.min((connection.pollFailures or 0) + 1, 5)
			else
				connection.status = "reachable"
				connection.pollFailures = 0
			end
			refreshBotCard()
		end
		return appliedMove
	end

	startRelayPoller = function()
		relayToken = relayToken + 1
		local myRelay = relayToken
		if not twoPlayerMode or not (relay.enabled and not botPrefs.localGame) then return end
		if type(task) ~= "table" or type(task.spawn) ~= "function" or type(task.wait) ~= "function" then
			return
		end
		spawnTask(function()
			while app.alive and myRelay == relayToken and twoPlayerMode and (relay.enabled and not botPrefs.localGame) do
				app.pollRelayOnce()
				if not app.alive or myRelay ~= relayToken then break end
				local failures = botPrefs.relayConnection.pollFailures or 0
				waitFrame(math.min(1.2 * (2 ^ failures), 20))
			end
		end)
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
		botPrefs.localGame = false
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
		botPrefs.localGame = false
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

		-- 1. Interactive Learn Chess Course handler
		if lessonState and lessonState.active then
			if lessonState.busy or lessonState.stepSolved or lessonState.completed then return end
			local st = lessonState.stage
			local step = st.steps[lessonState.stepIdx]
			if not step then return end
			local playedUCI = Engine.toUCI(move)

			if step.kind == "targets" then
				lessonState.movesMade = lessonState.movesMade + 1
				boardView.clearPlanArrows()
				commitMove(move, true)
				-- Keep solo side WHITE so learner chains moves cleanly to gather remaining stars!
				pos.side = Engine.WHITE
				local destName = Engine.squareName(move.to)
				local hitIdx = nil
				for ti, tName in ipairs(lessonState.targets) do
					if tName == destName then hitIdx = ti break end
				end
				if hitIdx then
					table.remove(lessonState.targets, hitIdx)
					playSound("capture")
					boardView.setTargets(lessonState.targets)
				end
				if #lessonState.targets == 0 then
					lessonState.stepSolved = true
					playSound("gameover")
					if lessonState.stepIdx >= #st.steps then
						lessonState.completed = true
						learnProgress[st.id] = true
						vault.setSetting("learnProgress", learnProgress)
						do
							local doneCnt = 0
							for _ in pairs(learnProgress) do doneCnt = doneCnt + 1 end
							botPrefs.syncAchievements({ lessonsDone = doneCnt }, notify)
						end
						lessonState.feedback = "STAGE MASTERED! " .. (step.explain or "")
						notify("Mastered " .. st.title .. "! Click Next ->")
					else
						lessonState.feedback = "Step Complete! " .. (step.explain or "")
						notify("Great job! Click Next -> for Step " .. tostring(lessonState.stepIdx + 1))
					end
				else
					lessonState.feedback = string.format("Collected %s! %d star(s) remaining.", hitIdx and destName or "step", #lessonState.targets)
				end
				syncBoard()
				return
			end

			-- Standard chess / rule / sequence step
			commitMove(move, true)
			local isOk = false
			local coachErr = nil
			local stStatus = Engine.gameStatus(pos, repCounts)

			if step.traps and step.traps[playedUCI] then
				coachErr = step.traps[playedUCI]
			elseif step.kind == "move" then
				for _, acc in ipairs(step.acceptMoves or {}) do
					if playedUCI == acc then isOk = true break end
				end
			elseif step.kind == "rule" and step.rule == "check" then
				if stStatus == "check" or stStatus == "checkmate" then
					-- Also make sure moved piece isn't hanging to free capture (e.g. Ra8+? captured by Bc6!)
					if Engine.isSquareAttacked(pos.board, move.to, pos.side) then
						coachErr = "That gives check, BUT the opponent captures your checking piece right back! Find a SAFE check."
					else
						isOk = true
					end
				else
					coachErr = "That move doesn't attack the opponent's King! Look for a direct check."
				end
			elseif step.kind == "sequence" then
				local expUCI = step.line[lessonState.seqStep]
				if playedUCI == expUCI or stStatus == "checkmate" then
					isOk = true
				end
			end

			if isOk then
				if step.kind == "sequence" and lessonState.seqStep < #step.line then
					lessonState.seqStep = lessonState.seqStep + 1
					local replyUCI = step.line[lessonState.seqStep]
					if replyUCI then
						lessonState.seqStep = lessonState.seqStep + 1
						lessonState.busy = true
						syncBoard()
						local function doReply()
							if not app.alive or not lessonState or not lessonState.active then return end
							lessonState.busy = false
							local rm = Engine.matchUCI(pos, replyUCI)
							if rm then commitMove(rm, true) end
							notify("Nice! Now finish step " .. tostring(math.ceil(lessonState.seqStep / 2)))
						end
						if type(task) == "table" and type(task.wait) == "function" then
							spawnTask(function() waitFrame(0.18); doReply() end)
						else
							doReply()
						end
						return
					end
				end
				lessonState.stepSolved = true
				playSound("gameover")
				if lessonState.stepIdx >= #st.steps then
					lessonState.completed = true
					learnProgress[st.id] = true
					vault.setSetting("learnProgress", learnProgress)
					do
						local doneCnt = 0
						for _ in pairs(learnProgress) do doneCnt = doneCnt + 1 end
						botPrefs.syncAchievements({ lessonsDone = doneCnt }, notify)
					end
					lessonState.feedback = "STAGE MASTERED! " .. (step.explain or "")
					notify("Mastered " .. st.title .. "! Click Next ->")
				else
					lessonState.feedback = "Correct! " .. (step.explain or "")
					notify("Correct! Click Next -> for Step " .. tostring(lessonState.stepIdx + 1))
				end
				syncBoard()
			else
				revertLastSingleMove()
				lessonState.feedback = coachErr or ("Not quite — re-read the goal: " .. (step.goal or "") .. " (Click Hint if stuck!)")
				playSound("check")
				syncBoard()
				notify(coachErr or "Try a different move! (Press H for Hint)")
			end
			return
		end

		-- 2. Anti-Rote Opening Repertoire Concept Drill handler
		if repState and repState.active then
			if repState.mode ~= "drill" or repState.finished or repState.busy then return end
			local playedUCI = Engine.toUCI(move)
			local expSpec = repState.activeLine and repState.activeLine.moves[repState.plyIdx]
			if not expSpec then return end

			-- Accept matching move OR an alternative sibling branch move for player's color!
			local matchedLine = nil
			local matchedSpec = nil
			if playedUCI == expSpec.uci then
				matchedLine = repState.activeLine
				matchedSpec = expSpec
			elseif repState.treeNode and repState.treeNode.children and repState.treeNode.children[playedUCI] then
				local altNode = repState.treeNode.children[playedUCI]
				if altNode.lineIds and altNode.lineIds[1] then
					for _, ln in ipairs(repState.course.lines) do
						if ln.id == altNode.lineIds[1] then
							matchedLine = ln
							matchedSpec = ln.moves[repState.plyIdx]
							break
						end
					end
				end
			end

			if matchedSpec then
				repState.activeLine = matchedLine or repState.activeLine
				if repState.treeNode and repState.treeNode.children and repState.treeNode.children[playedUCI] then
					repState.treeNode = repState.treeNode.children[playedUCI]
				end
				repState.plyIdx = repState.plyIdx + 1
				repState.hintTier = 0
				boardView.clearHintHighlight()
				boardView.clearArrow()
				repState.lastOppNote = matchedSpec.plan and ("Nice! " .. matchedSpec.plan) or "Clean plan move!"
				commitMove(move, true)
				notify(repState.lastOppNote)
				advanceRepertoireOpponent(true)
			else
				repState.cleanSolve = false
				local errMsg = expSpec.traps and expSpec.traps[playedUCI]
				if not errMsg then
					-- Ask our engine quickly if the move drops material/advantage vs the repertoire goal
					local preSnap = Engine.clone(pos)
					local testPos = Engine.clone(pos)
					Engine.applyMove(testPos, move)
					local afterAna = Engine.analyze(testPos, { maxDepth = 3, timeLimit = 0.08, weights = currentWeights })
					local bestAna = Engine.analyze(preSnap, { maxDepth = 3, timeLimit = 0.08, weights = currentWeights })
					local dropCp = (bestAna.score or 0) - (-(afterAna.score or 0))
					if dropCp >= 110 then
						errMsg = string.format("Engine warning (-%.1f pawns)! Repertoire goal: %s", dropCp / 100, expSpec.cue or "")
					else
						errMsg = string.format("Off-plan move — playable sideline, but here the strategic goal is: %s", expSpec.cue or "")
					end
				end
				repState.feedback = errMsg .. "\n\n(Press Hint for a Tier 1 Concept clue without revealing the move!)"
				playSound("check")
				syncBoard()
				notify("Off-plan! Check Coach card or press H for concept hint")
			end
			return
		end

		-- 3. Mistake Drill handler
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

		-- 4. Puzzle / Rush handler
		if puzzleState and puzzleState.active then
			if puzzleState.solved then
				notify("Puzzle solved! Run 'Next Puzzle' (or press N)")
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
						botPrefs.profile.puzzlesSolved = (botPrefs.profile.puzzlesSolved or 0) + 1
						botPrefs.syncAchievements({ rushScore = rushState.score, puzzleRating = puzzleRating }, notify)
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
						botPrefs.profile.puzzlesSolved = (botPrefs.profile.puzzlesSolved or 0) + 1
						botPrefs.solvedPuzzles[p.id] = true
						-- Keep a missed puzzle in the retry list until a clean solve.
						botPrefs.retryPuzzles[p.id] = (puzzleState.mistakes > 0) and true or nil
						vault.setSetting("retryPuzzles", botPrefs.retryPuzzles)
						Engine.Trainer.recordThemeResult(botPrefs.themeStats, p.theme, puzzleState.mistakes == 0)
						vault.setSetting("solvedPuzzles", botPrefs.solvedPuzzles)
						vault.setSetting("puzzleThemeStats", botPrefs.themeStats)
						local dailyBadge = false
						if puzzleState.isDaily then
							local pUp, firstToday = Engine.Profile.markDailySolved(botPrefs.profile, botPrefs.dailyKey)
							botPrefs.profile = pUp
							dailyBadge = firstToday
						end
						botPrefs.syncAchievements({ puzzleRating = puzzleRating, dailySolved = (puzzleState.isDaily == true) }, notify)
						vault.setSetting("puzzleRating", puzzleRating)
						vault.setSetting("puzzleStreak", puzzleStreak)
						syncBoard()
						if dailyBadge then
							notify(string.format("Daily Puzzle Solved! Streak: %d | Rating %d", botPrefs.profile.dailyStreak or 1, puzzleRating))
						else
							notify(string.format("Puzzle Solved! Rating %d | Streak %d (N for next)", puzzleRating, puzzleStreak))
						end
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
						botPrefs.retryPuzzles[p.id] = true
						vault.setSetting("retryPuzzles", botPrefs.retryPuzzles)
						puzzleState.penalized = true
						puzzleRating = math.max(400, puzzleRating - 10)
						puzzleStreak = 0
						Engine.Trainer.recordThemeResult(botPrefs.themeStats, p.theme, false)
						vault.setSetting("puzzleThemeStats", botPrefs.themeStats)
						vault.setSetting("puzzleRating", puzzleRating)
						vault.setSetting("puzzleStreak", puzzleStreak)
					end
					puzzleState.mistakes = puzzleState.mistakes + 1
					revertLastSingleMove()
					syncBoard()
					notify("Try again. Theme: " .. tostring(p.theme) .. " — tap Hint for help.")
				end
			end
			return
		end

		-- 5. Normal / Analysis / Endgame / 2P Relay move handler
		local userCap = move.cap or 0
		local userPromo = (move.promo and move.promo ~= 0)
		local userCastle = (move.flag == "c")
		if botPrefs.blunderGuard and (not analysisMode) and (not twoPlayerMode) and (not isRelayFairPlayLocked()) then
			local uciCand = Engine.toUCI(move)
			local fenPre = Engine.toFEN(pos)
			if botPrefs.pendingBlunder and botPrefs.pendingBlunder.uci == uciCand and botPrefs.pendingBlunder.fen == fenPre then
				botPrefs.pendingBlunder = nil
			else
				local postGuardPos = Engine.clone(pos)
				Engine.applyMove(postGuardPos, move)
				local bg = Engine.Gauntlet.checkBlunder(Engine, pos, move, postGuardPos, {
					weights = currentWeights,
					repCounts = repCounts,
				})
				if bg and bg.dangerous then
					botPrefs.pendingBlunder = { uci = uciCand, fen = fenPre, info = bg }
					if boardView then
						boardView.setArrow(move.from, move.to, { 229, 143, 42 })
					end
					notify(string.format(
						"BLUNDER GUARD: %s %s! Best: %s — Play %s again to confirm or pick another move.",
						Engine.toSAN(pos, move),
						bg.missedMate and "misses forced Mate" or ("drops ~" .. tostring(bg.dropCp) .. " cp"),
						tostring(bg.bestSAN or "?"),
						Engine.toSAN(pos, move)
					))
					return
				end
				botPrefs.pendingBlunder = nil
			end
		end
		local preMovePos = (not analysisMode and not twoPlayerMode) and Engine.clone(pos) or nil
		local san, result = commitMove(move)
		if analysisMode then return end
		if twoPlayerMode and (relay.enabled and not botPrefs.localGame) then
			-- Snapshot before yielding: the board or room may change while the request runs.
			local connection, room, baseUrl = botPrefs.relayConnection, relay.roomId, relay.baseUrl
			local payload = { ply = #historyMoves, uci = Engine.toUCI(move), san = san, fen = Engine.toFEN(pos) }
			connection.moveStatus = "sending"
			refreshBotCard()
			spawnTask(function()
				if not app.alive or not twoPlayerMode or botPrefs.relayConnection ~= connection or relay.roomId ~= room or relay.baseUrl ~= baseUrl then return end
				local called, ok = pcall(relay.sendMove, payload)
				if not app.alive or not twoPlayerMode or botPrefs.relayConnection ~= connection or relay.roomId ~= room or relay.baseUrl ~= baseUrl then return end
				connection.moveStatus = (called and ok) and "sent" or "unconfirmed"
				if not called or not ok then connection.moveUnconfirmed = true end
				refreshBotCard()
				notify((called and ok) and ("Sent " .. san .. " to relay (opponent delivery not confirmed)")
					or "Move delivery unconfirmed; game may be out of sync. Do not assume it was received.")
			end)
			if not result then startRelayPoller() end
		elseif not twoPlayerMode then
			local postMovePos = Engine.clone(pos)
			local stAfterUser = Engine.gameStatus(postMovePos, repCounts)
			local op = Engine.detectOpening(historyMoves, startFEN)
			local opName = (op and op.name and op.name ~= "Starting Position") and op.name or nil
			local myPly = #historyMoves
			local myMoveToken = searchToken
			spawnTask(function()
				if not app.alive or myMoveToken ~= searchToken then return end
				local ev = preMovePos and Engine.Coaches.evaluateMove(Engine, preMovePos, move, postMovePos, {
					ply = myPly,
					weights = currentWeights,
					repCounts = repCounts,
					maxDepth = 4,
					timeLimit = 0.14,
					maxNodes = 4500,
				}) or nil
				if not app.alive or myMoveToken ~= searchToken then return end
				if ev then
					ev.openingName = opName
					ev.isCheck = (stAfterUser == "check")
					ev.isCastle = userCastle
					ev.promoted = userPromo
					ev.capturedType = (userCap ~= 0) and Engine.typeOf(userCap) or nil
					ev.ply = myPly
					botPrefs.lastCoachEval = ev
					vault.recordCoachGrade(botPrefs.coach.id, ev.classId, ev.missedMate)
					if ev.classId == "brilliant" or ev.classId == "great" or ev.classId == "best" or ev.classId == "excellent" or ev.classId == "book" then
						botPrefs.coachStreak = (botPrefs.coachStreak or 0) + 1
					else
						botPrefs.coachStreak = 0
					end
					local activeClock = (tcObj.base and tcObj.base > 0) and ((humanSide == Engine.WHITE) and whiteClock or blackClock) or nil
					local evalStr = string.format("%+.2f", (ev.afterHumanCp or 0) / 100)
					if not result then
						if (not botPrefs.comebackTalked) and botPrefs.prevPlayerEval and botPrefs.prevPlayerEval <= -200 and (ev.afterHumanCp or 0) >= 100 then
							botPrefs.comebackTalked = true
							emitCoachReaction("comeback", { evalText = evalStr, ply = myPly })
							emitBotBanter("comeback", { ply = myPly })
						elseif (not botPrefs.endgameTalked) and myPly >= 10 then
							local npMat = 0
							local pVals = { [Engine.P_KNIGHT] = 300, [Engine.P_BISHOP] = 300, [Engine.P_ROOK] = 500, [Engine.P_QUEEN] = 900 }
							for sqIdx = 0, 63 do
								local pc = postMovePos.board[sqIdx]
								if pc ~= 0 then npMat = npMat + (pVals[Engine.typeOf(pc)] or 0) end
							end
							if npMat <= 2600 then
								botPrefs.endgameTalked = true
								emitCoachReaction("endgame_reached", { evalText = evalStr, ply = myPly })
								emitBotBanter("endgame_reached", { ply = myPly })
							else
								emitCoachReaction("move_eval", {
									evalRes = ev,
									openingName = opName,
									isCheck = ev.isCheck,
									isCastle = ev.isCastle,
									promoted = ev.promoted,
									capturedType = ev.capturedType,
									streak = botPrefs.coachStreak,
									clockSec = activeClock,
									ply = myPly,
								})
							end
						else
							emitCoachReaction("move_eval", {
								evalRes = ev,
								openingName = opName,
								isCheck = ev.isCheck,
								isCastle = ev.isCastle,
								promoted = ev.promoted,
								capturedType = ev.capturedType,
								streak = botPrefs.coachStreak,
								clockSec = activeClock,
								ply = myPly,
							})
						end
					end
					botPrefs.prevPlayerEval = ev.afterHumanCp
				end
				if not result and not endgameDrill then
					triggerBotMove()
				end
			end)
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

	-- =========================================================================
	-- PUBLIC APP METHODS (Backward-Compatible + New Tabs/Courses)
	-- =========================================================================
	function app.newGame()
		botPrefs.relayConnection = { status = "connecting", pollFailures = 0 }
		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			app.cancelOnlineQueue(true)
		end
		botPrefs.onlineMatch = nil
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
		botPrefs.prevBotScore = nil
		botPrefs.lastCoachEval = nil
		botPrefs.coachStreak = 0
		botPrefs.lastBotLine = ""
		botPrefs.lastOpeningName = nil
		botPrefs.gameRecorded = false
		botPrefs.endgameTalked = false
		botPrefs.comebackTalked = false
		botPrefs.prevPlayerEval = nil
		botPrefs.variant = Engine.Variants.createState("standard")
		whiteClock, blackClock = tcObj.base, tcObj.base
		boardView.clearArrow()
		boardView.clearMoveBadge()
		boardView.clearPremove()
		if twoPlayerMode and (relay.enabled and not botPrefs.localGame) and relay.mode == "file" then
			relay.reset()
		else
			relay.lastPly = 0
		end
		emitCoachReaction("greeting", { ply = 1 })
		syncBoard()
		startClockLoop()
		notify(botPrefs.localGame and "Started same-device game: White vs Black" or ("Started new game vs " .. Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id])))
		if twoPlayerMode then
			startRelayPoller()
		elseif not analysisMode and pos.side ~= humanSide then
			triggerBotMove()
		end
	end

	function app.undo()
		if isRelayFairPlayLocked() then
			notify("Fair Play: Undo is hidden & disabled during live Online/Relay play")
			return false
		end
		if botThinking then
			searchToken = searchToken + 1
			botThinking = false
		end
		if (puzzleState and puzzleState.active) or (mistakeDrill and mistakeDrill.active)
			or (coordState and coordState.active) or (lessonState and lessonState.active)
			or (repState and repState.active) then
			notify("Use Reset Step / Restart inside active drill or start a New Game")
			return false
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
			return false
		end
		for _ = 1, math.min(steps, #historyMoves) do
			revertLastSingleMove()
		end
		syncBoard()
		notify("Undid move")
		return true
	end

	function app.resign()
		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			app.cancelOnlineQueue()
			return true
		end
		local over = isGameEnded()
		if over then
			notify("Game is already finished")
			return false
		end
		local losingSide
		if botPrefs.onlineMatch or (twoPlayerMode and (relay.enabled and not botPrefs.localGame) and (relay.playerId == "white" or relay.playerId == "black")) then
			losingSide = (humanSide ~= 0) and humanSide or ((relay.playerId == "black") and Engine.BLACK or Engine.WHITE)
		elseif twoPlayerMode then
			losingSide = pos.side
		else
			losingSide = humanSide
		end
		manualGameResult = (losingSide == Engine.WHITE) and "0-1" or "1-0"
		playSound("gameover")
		finalizeGameRecord(manualGameResult)
		if twoPlayerMode and (relay.enabled and not botPrefs.localGame) and type(relay.sendChat) == "function" then
			local resOut = manualGameResult
			local connection, room, baseUrl = botPrefs.relayConnection, relay.roomId, relay.baseUrl
			connection.resignStatus = "sending"
			spawnTask(function()
				if not app.alive or not twoPlayerMode or botPrefs.relayConnection ~= connection or relay.roomId ~= room or relay.baseUrl ~= baseUrl then return end
				local called, sent = pcall(relay.sendChat, "__RESIGN__:" .. tostring(resOut), { quickId = "sys_resign" })
				if not app.alive or not twoPlayerMode or botPrefs.relayConnection ~= connection or relay.roomId ~= room or relay.baseUrl ~= baseUrl then return end
				connection.resignStatus = (called and sent) and "sent" or "unconfirmed"
				refreshBotCard()
				notify((called and sent) and "Resignation sent to relay; opponent receipt is not confirmed."
					or "Resignation delivery unconfirmed. Your opponent may not see it.")
			end)
		end
		if not twoPlayerMode then
			emitCoachReaction("gameover", { playerWon = (losingSide ~= humanSide), result = manualGameResult, ply = #historyMoves })
		end
		syncBoard()
		local msg = (twoPlayerMode and (relay.enabled and not botPrefs.localGame))
			and (botPrefs.relayConnection.resignStatus == "unconfirmed"
				and "Resignation delivery unconfirmed. Your opponent may not see it."
				or string.format("Resigned locally (%s); opponent receipt not confirmed.", manualGameResult))
			or string.format("Game Over (%s) — Click Analyze Game to review", manualGameResult)
		notify(msg)
		if context.hooks and type(context.hooks.onGameOver) == "function" then
			pcall(context.hooks.onGameOver, manualGameResult)
		end
		return true
	end

	function app.startLocalGame()
		if isRelayFairPlayLocked() then
			notify("Finish or resign your online game, or cancel matchmaking first")
			return false
		end
		if botPrefs.localGame and twoPlayerMode then
			notify("Already playing on this device; use New Game to restart")
			return true
		end
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		relayToken = relayToken + 1
		botThinking = false
		analysisMode = false
		botPrefs.onlineMatch = nil
		botPrefs.relayConnection = { status = "idle", pollFailures = 0 }
		botPrefs.localGame = true
		twoPlayerMode = true
		flipped = false
		app.dismissWelcome(false)
		app.newGame()
		app.setTab("play")
		refreshBotCard()
		return true
	end

	function app.setTwoPlayerMode(enabled, cfg)
		if not enabled and isRelayFairPlayLocked() then
			notify("Finish or resign your online game, or cancel matchmaking first")
			return false
		end
		botPrefs.localGame = false
		botPrefs.relayConnection = { status = "connecting", pollFailures = 0 }
		if enabled and botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			app.cancelOnlineQueue(true)
		end
		twoPlayerMode = (enabled == true)
		if cfg then
			relay.configure(cfg)
		elseif twoPlayerMode and relay.baseUrl == "" and relay.hasHttpTransport and relay.hasHttpTransport() then
			relay.configure({ baseUrl = Relay.DEFAULT_URL })
		end
		if twoPlayerMode then
			app.dismissWelcome(false)
			enforceRelayFairPlay(false)
			startRelayPoller()
			notify(isRelayFairPlayLocked()
				and ("2P Relay Active (" .. relay.roomId .. ") — Fair Play Lock ON")
				or ("Mode: 2-Player (" .. relay.roomId .. ")"))
		else
			botPrefs.onlineMatch = nil
			relayToken = relayToken + 1
			notify("Mode: Player vs Bot")
		end
		refreshBotCard()
		syncBoard()
		return true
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
			do
				local pInfo = (humanSide == Engine.WHITE) and rev.white or rev.black
				local pRes = select(3, isGameEnded())
				local wonGame = (pRes == "1-0" and humanSide == Engine.WHITE) or (pRes == "0-1" and humanSide == Engine.BLACK)
				botPrefs.syncAchievements({
					brilliant = ((pInfo.counts.brilliant or 0) > 0),
					accuracy = pInfo.accuracy,
					blunders = pInfo.counts.blunder or 0,
					won = wonGame,
					plyCount = #historyMoves,
				}, notify)
			end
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

	function app.setBot(botIdOrIdx)
		local b = Engine.Bots.get(botIdOrIdx)
		botPrefs.bot = b
		botPrefs.vsCoach = false
		currentPreset = Engine.preset(b.preset).id
		currentWeights = Mods.getWeights(b.weights or "balanced")
		gambitBook = (b.gambitBook == true)
		vault.setSetting("vsCoach", false)
		vault.setSetting("botId", b.id)
		vault.setSetting("preset", currentPreset)
		vault.setSetting("weights", currentWeights.id)
		vault.setSetting("gambitBook", gambitBook)
		botPrefs.prevBotScore = nil
		emitCoachReaction("greeting", { ply = #historyMoves + 1 })
		updateSidebar(pos)
		if refreshPlayPills then refreshPlayPills() end
		local dName = Engine.Bots.displayName(b, botPrefs.customNames[b.id])
		notify(string.format("Opponent: %s (~%d · %s)", dName, b.elo, b.title))
		return b
	end

	function app.challengeCoach(coachIdOrIdx)
		if coachIdOrIdx ~= nil then
			botPrefs.coach = Engine.Coaches.get(coachIdOrIdx)
			vault.setSetting("coachId", botPrefs.coach.id)
		end
		botPrefs.vsCoach = true
		twoPlayerMode = false
		botPrefs.localGame = false
		currentPreset = Engine.Coaches.MODEL_PRESET
		currentWeights = Mods.getWeights("balanced")
		gambitBook = false
		vault.setSetting("vsCoach", true)
		vault.setSetting("preset", currentPreset)
		vault.setSetting("weights", currentWeights.id)
		vault.setSetting("gambitBook", false)
		botPrefs.prevBotScore = nil
		if #historyMoves > 0 then
			app.newGame()
		else
			emitCoachReaction("greeting", { ply = 1 })
			syncBoard()
		end
		local cName = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id])
		notify(string.format("Challenge Mode: Playing directly vs Coach %s (~2100+)", cName))
		return botPrefs.coach
	end

	function app.getCareerStats()
		return vault.getCareerSummary()
	end

	function app.setBotName(newName)
		local b = botPrefs.bot
		local clean = tostring(newName or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" or clean == b.name then
			botPrefs.customNames[b.id] = nil
		else
			botPrefs.customNames[b.id] = clean
		end
		vault.setSetting("customBotNames", botPrefs.customNames)
		updateSidebar(pos)
		local dName = Engine.Bots.displayName(b, botPrefs.customNames[b.id])
		notify("Opponent renamed to: " .. dName)
		return dName
	end

	function app.setCoach(coachIdOrIdx)
		local c = Engine.Coaches.get(coachIdOrIdx)
		botPrefs.coach = c
		vault.setSetting("coachId", c.id)
		emitCoachReaction("greeting", { ply = #historyMoves + 1 })
		updateSidebar(pos)
		local cName = Engine.Coaches.displayName(c, botPrefs.customCoachNames[c.id])
		notify(string.format("Coach: %s (2100+ Expert · %s)", cName, c.title))
		return c
	end

	function app.setCoachName(newName)
		local c = botPrefs.coach
		local clean = tostring(newName or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" or clean == c.name then
			botPrefs.customCoachNames[c.id] = nil
		else
			botPrefs.customCoachNames[c.id] = clean
		end
		vault.setSetting("customCoachNames", botPrefs.customCoachNames)
		emitCoachReaction("greeting", { ply = #historyMoves + 1 })
		updateSidebar(pos)
		local cName = Engine.Coaches.displayName(c, botPrefs.customCoachNames[c.id])
		notify("Coach renamed to: " .. cName)
		return cName
	end

	function app.askCoach(questionText)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Coach advice disabled during active 2P Relay")
			return false, "fair-play-lock"
		end
		if (lessonState and lessonState.active) or (repState and repState.active and repState.mode == "drill") or (puzzleState and puzzleState.active and not puzzleState.solved) then
			showHintArrow()
			return true
		end
		local targetPos = (reviewIdx ~= nil) and select(1, buildPositionAt(reviewIdx)) or pos
		local _, ended = Engine.gameStatus(targetPos, (reviewIdx == nil) and repCounts or nil)
		if ended then
			local msg = emitCoachReaction("gg", { ply = #historyMoves + 1 })
			return true, msg
		end
		local ana = Engine.analyze(targetPos, {
			preset = Engine.Coaches.MODEL_PRESET,
			maxDepth = 5,
			timeLimit = 0.25,
			maxNodes = 10000,
			weights = currentWeights,
			repCounts = (reviewIdx == nil) and repCounts or nil,
		})
		if not ana or not ana.bestSAN then return false end
		local sc = ana.score or 0
		local evalText
		if math.abs(sc) >= 900000 then
			evalText = (sc > 0 and "+M" or "-M") .. tostring(math.ceil(math.max(1, 1000000 - math.abs(sc)) / 2))
		else
			evalText = string.format("%+.2f", sc / 100)
		end
		local pvText = (ana.pvSAN and #ana.pvSAN > 0) and table.concat(ana.pvSAN, " ", 1, math.min(4, #ana.pvSAN)) or ana.bestSAN
		local tip = (sc >= 900000) and "Forcing checkmate on the board!"
			or (ana.bestMove and (ana.bestMove.cap or 0) ~= 0 and "Captures material cleanly.")
			or (ana.bestMove and (ana.bestMove.flag == "c") and "Secures King safety.")
			or "Improves piece activity and central control."
		local msg = emitCoachReaction("advice", {
			bestSAN = ana.bestSAN,
			evalText = evalText,
			pvText = pvText,
			tip = tip,
			text = questionText,
			ply = #historyMoves + 1,
		})
		if ana.bestMove and boardView then
			boardView.setArrow(ana.bestMove.from, ana.bestMove.to, botPrefs.coach.color)
		end
		if msg and not botPrefs.muted then
			local cName = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id])
			notify(string.format("Coach %s: %s", cName, msg))
		end
		return { message = msg, analysis = ana }
	end

	function app.toggleBotChat(flag)
		botPrefs.muted = (flag ~= nil) and (flag == true) or (not botPrefs.muted)
		vault.setSetting("botChatMuted", botPrefs.muted)
		refreshBotCard()
		notify(botPrefs.muted and "Coach & Chat messages muted" or "Coach & Chat messages enabled")
		return not botPrefs.muted
	end
	app.toggleCoachChat = app.toggleBotChat

	function app.sendChat(text, quickId)
		local clean = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" then return false end
		if twoPlayerMode then
			local sender = (relay.playerId and relay.playerId ~= "") and relay.playerId or "You"
			pushChatLog(sender, clean, "you")
			botPrefs.relayChatText = "You: " .. clean
			refreshBotCard()
			if (relay.enabled and not botPrefs.localGame) and type(relay.sendChat) == "function" then
				spawnTask(function()
					local ok, resOrErr = relay.sendChat(clean, { quickId = quickId })
					notify(ok and ("Sent: " .. clean) or ("Chat relay error: " .. tostring(resOrErr)))
				end)
			else
				notify("Chat (offline 2P): " .. clean)
			end
			return true
		end
		pushChatLog("You", clean, "you")
		local low = clean:lower()
		if quickId == "ask_plan" or low:find("plan", 1, true) or low:find("best", 1, true) or low:find("hint", 1, true) or low:find("what should", 1, true) then
			local res = app.askCoach(clean)
			return true, type(res) == "table" and res.message or botPrefs.lastMessage
		end
		if quickId == "joke" or low:find("joke", 1, true) or low:find("funny", 1, true) or low:find("laugh", 1, true) then
			local coachReply, botReply = app.tellJoke()
			return true, coachReply or botReply
		end
		local reply = emitCoachReaction("player_chat", {
			text = clean,
			quickId = quickId,
			lastEval = botPrefs.lastCoachEval,
			ply = #historyMoves + 1,
		})
		if low:find("hello", 1, true) or low:find("hi ", 1, true) or low == "hi" or low:find("nice day", 1, true) or low:find("good day", 1, true) then
			emitBotBanter("greeting", { ply = #historyMoves + 1 })
		end
		local cName = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id])
		if reply and not botPrefs.muted then
			notify(string.format("Coach %s: %s", cName, reply))
		end
		return true, reply
	end

	function app.tellJoke()
		if twoPlayerMode then
			app.sendChat("Got a good chess joke for you!", "joke")
			return "Sent joke ping to room!", nil
		end
		local cMsg = emitCoachReaction("joke", { ply = #historyMoves + 1 })
		local bMsg = emitBotBanter("joke", { ply = #historyMoves + 1 })
		local cName = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id])
		local showMsg = cMsg or bMsg
		if showMsg and not botPrefs.muted then
			notify(string.format("Coach %s: %s", cName, showMsg))
		end
		return cMsg, bMsg
	end

	function app.cycleBot(delta)
		local list = Engine.Bots.list()
		local curIdx = 1
		for i = 1, #list do
			if list[i].id == botPrefs.bot.id then
				curIdx = i
				break
			end
		end
		local step = (delta and delta < 0) and -1 or 1
		local nextIdx = ((curIdx - 1 + step) % #list) + 1
		return app.setBot(list[nextIdx].id)
	end

	function app.cycleCoach(delta)
		local list = Engine.Coaches.list()
		local curIdx = 1
		for i = 1, #list do
			if list[i].id == botPrefs.coach.id then
				curIdx = i
				break
			end
		end
		local step = (delta and delta < 0) and -1 or 1
		local nextIdx = ((curIdx - 1 + step) % #list) + 1
		return app.setCoach(list[nextIdx].id)
	end

	function app.rematch(swapColors)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Rematch available once current Relay game finishes")
			return false
		end
		if swapColors then
			humanSide = -humanSide
			flipped = (humanSide == Engine.BLACK)
			vault.setSetting("flipped", flipped)
		end
		local activeVar = (botPrefs.variant and botPrefs.variant.id) or "standard"
		if activeVar ~= "standard" then
			return app.startVariant(activeVar)
		end
		app.newGame()
		return true
	end

	function app.pollChatNow()
		if not twoPlayerMode or not (relay.enabled and not botPrefs.localGame) or type(relay.pollChat) ~= "function" then
			return {}
		end
		local incoming = relay.pollChat()
		if type(incoming) == "table" and #incoming > 0 then
			local visibleOut = {}
			for i = 1, #incoming do
				local m = incoming[i]
				local txt = tostring(m.text or "")
				local resCode = txt:match("^__RESIGN__:(.+)$")
				if resCode then
					applyRemoteResign(resCode)
				else
					visibleOut[#visibleOut + 1] = m
					local sender = (m.playerId and m.playerId ~= "") and m.playerId or "Opponent"
					pushChatLog(sender, txt, "opponent")
					botPrefs.relayChatText = string.format("%s: %s", sender, txt)
				end
			end
			if #visibleOut > 0 then
				refreshBotCard()
				if not botPrefs.muted and botPrefs.relayChatText ~= "" then
					notify(botPrefs.relayChatText)
				end
			end
			return visibleOut
		end
		return incoming or {}
	end

	function app.getChatHistory()
		local copy = {}
		for i = 1, #botPrefs.chatLog do
			copy[i] = botPrefs.chatLog[i]
		end
		return copy
	end

	function app.setPreset(presetId)
		local p = Engine.preset(presetId)
		local b = Engine.Bots.forPreset(p.id)
		botPrefs.bot = b
		botPrefs.vsCoach = false
		currentPreset = p.id
		currentWeights = Mods.getWeights(b.weights or "balanced")
		gambitBook = (b.gambitBook == true)
		vault.setSetting("vsCoach", false)
		vault.setSetting("botId", b.id)
		vault.setSetting("preset", currentPreset)
		vault.setSetting("weights", currentWeights.id)
		vault.setSetting("gambitBook", gambitBook)
		emitCoachReaction("greeting", { ply = #historyMoves + 1 })
		updateSidebar(pos)
		if refreshPlayPills then refreshPlayPills() end
		notify(string.format("Opponent: %s (%s)", Engine.Bots.displayName(b, botPrefs.customNames[b.id]), p.label))
	end

	function app.setTimeControl(tcId)
		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			local qv = botPrefs.onlineQueue.variant or "standard"
			app.cancelOnlineQueue(true)
			return app.joinOnlineQueue({ variant = qv, timeControl = tcId })
		end
		if isRelayFairPlayLocked() and twoPlayerMode and (relay.enabled and not botPrefs.localGame) then
			notify("Fair Play: Clock cannot be changed mid-match")
			return false
		end
		tcObj = getTC(tcId)
		timeControlId = tcObj.id
		vault.setSetting("timeControl", timeControlId)
		whiteClock, blackClock = tcObj.base, tcObj.base
		clockExpiredResult = nil
		startClockLoop()
		syncBoard()
		notify("Clock: " .. tcObj.label)
		return true
	end

	function app.setTheme(themeId)
		currentTheme = Mods.getTheme(themeId)
		vault.setSetting("theme", currentTheme.id)
		win.applyTheme(currentTheme)
		boardView.applyTheme(currentTheme)
		wcs.Color = Win.color3(currentTheme.accent)
		gns.Color = Win.color3(currentTheme.accent)
		for _, item in ipairs(themedPanels) do
			if item.f then item.f.BackgroundColor3 = Win.color3(currentTheme.panelBg) end
			if item.st then item.st.Color = Win.color3(currentTheme.border) end
		end
		for _, item in ipairs(themedSurfaces) do
			if item.f then item.f.BackgroundColor3 = Win.color3(currentTheme.surfaceBg) end
			if item.st then item.st.Color = Win.color3(currentTheme.border) end
		end
		for _, lbl in ipairs(themedTexts) do
			lbl.TextColor3 = Win.color3(currentTheme.text)
		end
		for _, lbl in ipairs(themedMuted) do
			lbl.TextColor3 = Win.color3(currentTheme.mutedText)
		end
		for _, lbl in ipairs(themedAccents) do
			lbl.TextColor3 = Win.color3(currentTheme.accent)
		end
		refreshTabStyles()
		refreshPlayPills()
		refreshAnalyzeButtonStyle()
		if refreshReviewTabUI then refreshReviewTabUI() end
		if refreshTrainUI then refreshTrainUI() end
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
		app.dismissWelcome(false)
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		botPrefs.gameRecorded = false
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
		app.dismissWelcome(false)
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		botPrefs.gameRecorded = false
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
		app.dismissWelcome(false)
		local p = (idOrIdx ~= nil) and Engine.Puzzles.get(idOrIdx) or Engine.Puzzles.get(puzzleCursor + 1)
		if not p then
			notify("Puzzle not found: " .. tostring(idOrIdx))
			return false
		end
		clearTrainingModes()
		if not loadSinglePuzzleInternal(p) then
			return false
		end
		vault.setSetting("lastTrainingPuzzle", p.id)
		notify(string.format("Puzzle: %s (%s · %d) — Find best move!", p.title, p.theme, p.rating))
		return true
	end

	function app.nextPuzzle()
		puzzleCursor = (puzzleCursor % Engine.Puzzles.count()) + 1
		vault.setSetting("puzzleCursor", puzzleCursor)
		return app.startPuzzle(puzzleCursor)
	end

	function app.pickAdaptivePuzzle(themeFilter)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Adaptive Puzzle disabled during live 2P Relay")
			return false
		end
		if themeFilter ~= nil then
			botPrefs.puzzleTheme = tostring(themeFilter)
		end
		local picked = Engine.Trainer.pickAdaptivePuzzle(Engine.Puzzles.list(), puzzleRating, botPrefs.solvedPuzzles, botPrefs.puzzleTheme)
		if not picked then return false end
		local ok = app.startPuzzle(picked.id)
		if ok then
			notify(string.format("Adaptive (%d): %s [%s · %d]", puzzleRating, picked.title, picked.theme, picked.rating))
		end
		return ok, picked
	end

	function app.practiceWeakestTheme()
		if isRelayFairPlayLocked() then return false end
		local rows = Engine.Trainer.summarizeThemeStats(botPrefs.themeStats)
		local theme = rows[1] and rows[1].theme or "All"
		return app.pickAdaptivePuzzle(theme)
	end

	function app.retryMissedPuzzle()
		if isRelayFairPlayLocked() then return false end
		for _, puzzle in ipairs(Engine.Puzzles.list()) do
			if botPrefs.retryPuzzles[puzzle.id] then
				return app.startPuzzle(puzzle.id)
			end
		end
		notify("No missed puzzles to retry yet. Try an adaptive puzzle!")
		return false
	end

	function app.continueTraining()
		if isRelayFairPlayLocked() then return false end
		local last = Engine.Puzzles.get(vault.getSetting("lastTrainingPuzzle", ""))
		if last and (not botPrefs.solvedPuzzles[last.id] or botPrefs.retryPuzzles[last.id]) then
			return app.startPuzzle(last.id)
		end
		for _, puzzle in ipairs(Engine.Puzzles.list()) do
			if botPrefs.retryPuzzles[puzzle.id] then return app.startPuzzle(puzzle.id) end
		end
		return app.pickAdaptivePuzzle("All")
	end

	function app.getThemeStats()
		return Engine.Trainer.summarizeThemeStats(botPrefs.themeStats)
	end

	function app.endgameCoach()
		if isRelayFairPlayLocked() then
			notify("Fair Play: Endgame Coach disabled during live 2P Relay")
			return ""
		end
		local advice = Engine.Trainer.endgameCoachAdvice(Engine, pos, endgameDrill and endgameDrill.item or nil)
		botPrefs.lastCoachAdvice = advice
		notify(advice)
		if refreshReviewTabUI then refreshReviewTabUI() end
		return advice
	end

	function app.exportAnnotatedPGN()
		local _, res = Engine.gameStatus(pos, repCounts)
		local rMoves = reviewData and reviewData.moves or nil
		local mapped = {}
		if rMoves then
			for i = 1, #rMoves do
				local m = rMoves[i]
				mapped[i] = {
					tag = m.label,
					evalAfter = m.afterWhiteScore,
					bestSAN = m.bestSAN,
				}
			end
		end
		return Engine.Trainer.exportAnnotatedPGN(Engine, historyMoves, startFEN, mapped, res or clockExpiredResult or manualGameResult or "*", {
			White = botPrefs.localGame and "White player" or ((humanSide == Engine.WHITE) and "Player" or (botPrefs.vsCoach and botPrefs.coach.name or botPrefs.bot.name)),
			Black = botPrefs.localGame and "Black player" or ((humanSide == Engine.BLACK) and "Player" or (botPrefs.vsCoach and botPrefs.coach.name or botPrefs.bot.name)),
		})
	end

	function app.startPuzzleRush(durationSec)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Puzzle Rush disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(false)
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
		app.dismissWelcome(false)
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
		app.dismissWelcome(false)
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
		botPrefs.localGame = false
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
		app.dismissWelcome(false)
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
		app.dismissWelcome(false)
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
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
		humanSide = (sideToPlay ~= nil) and sideToPlay or pos.side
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

	function app.getProfile()
		local unl, tot = Engine.Profile.unlockedCount(botPrefs.profile)
		return {
			profile = botPrefs.profile,
			title = Engine.Profile.getTitle(botPrefs.profile.elo),
			dailyPuzzle = botPrefs.dailyPuzzle,
			dailyKey = botPrefs.dailyKey,
			unlockedCount = unl,
			totalAchievements = tot,
		}
	end

	function app.startDailyPuzzle()
		if isRelayFairPlayLocked() then
			notify("Fair Play: Daily Puzzle disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(false)
		local dp, dKey = Engine.Profile.pickDailyPuzzle(Engine.Puzzles.list())
		botPrefs.dailyPuzzle = dp
		botPrefs.dailyKey = dKey
		if not dp then return false end
		clearTrainingModes()
		if not loadSinglePuzzleInternal(dp) then return false end
		puzzleState.isDaily = true
		notify(string.format("Daily Puzzle (%s): %s (%d)", dKey, dp.title, dp.rating))
		return true
	end

	function app.getVariants()
		return Engine.Variants.list()
	end

	function app.startVariant(variantId, seed)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Variants disabled during an active 2P Relay game")
			return false
		end
		app.dismissWelcome(false)
		local st = Engine.Variants.createState(variantId, seed)
		local parsed, ferr = Engine.fromFEN(st.fen)
		if not parsed then
			notify("Variant FEN error: " .. tostring(ferr))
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
		botPrefs.variant = st
		botPrefs.gameRecorded = false
		botPrefs.endgameTalked = false
		botPrefs.comebackTalked = false
		botPrefs.prevPlayerEval = nil
		pos = parsed
		startFEN = st.fen
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		lastTelemetry = { score = 0, depth = 0, nodes = 0 }
		analysisLineText = ""
		whiteClock, blackClock = tcObj.base, tcObj.base
		boardView.clearArrow()
		boardView.clearMoveBadge()
		if st.id ~= "standard" then
			emitCoachReaction("variant_start", { ply = 1, openingName = st.name })
			emitBotBanter("variant_start", { ply = 1, openingName = st.name })
		else
			emitCoachReaction("greeting", { ply = 1 })
		end
		syncBoard()
		startClockLoop()
		notify("Variant: " .. st.name .. (st.seed and (" #" .. tostring(st.seed)) or ""))
		if not analysisMode and not twoPlayerMode and pos.side ~= humanSide then
			triggerBotMove()
		end
		return true, st
	end

	function app.startBobbyFischerMode(seed)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Variants disabled during an active 2P Relay game")
			return false
		end
		if Mods.getWeights("fischer_classical") then
			currentWeights = Mods.getWeights("fischer_classical")
			vault.setSetting("weights", currentWeights.id)
		end
		return app.startVariant("chess960", seed)
	end

	function app.toggleBobbyFischerMode()
		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			local nextV = (botPrefs.onlineQueue.variant == "chess960") and "standard" or "chess960"
			botPrefs.onlineQueue.variant = nextV
			app.cancelOnlineQueue(true)
			return app.joinOnlineQueue({ variant = nextV, timeControl = timeControlId })
		end
		if isRelayFairPlayLocked() then
			notify("Fair Play: Variant changes locked until active match ends")
			return false
		end
		local isCur = (botPrefs.variant and botPrefs.variant.id == "chess960")
		if isCur then
			return app.startVariant("standard")
		end
		return app.startBobbyFischerMode()
	end

	local function applyOnlineMatch(match)
		queueToken = queueToken + 1
		botPrefs.onlineQueue = nil
		local mVar = (match.variant == "chess960") and "chess960" or "standard"
		local mTC = match.timeControl or timeControlId
		local mSeed = (mVar == "chess960") and (tonumber(match.seed) or 0) or nil
		local assignedSide = (tonumber(match.side) == -1) and Engine.BLACK or Engine.WHITE

		tcObj = getTC(mTC)
		timeControlId = tcObj.id
		vault.setSetting("timeControl", timeControlId)

		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		analysisMode = false
		reviewIdx = nil
		reviewData = nil
		clockExpiredResult = nil
		manualGameResult = nil
		clearTrainingModes()

		botPrefs.relayConnection = { status = "connecting", pollFailures = 0 }
		botPrefs.onlineMatch = {
			roomId = tostring(match.roomId or "default"),
			opponentId = tostring(match.opponentId or "Opponent"),
			variant = mVar,
			timeControl = timeControlId,
			seed = mSeed,
			side = assignedSide,
		}
		botPrefs.gameRecorded = false
		botPrefs.endgameTalked = false
		botPrefs.comebackTalked = false
		botPrefs.prevPlayerEval = nil
		botPrefs.relayChatText = ""
		botPrefs.chatLog = {}

		local st = Engine.Variants.createState(mVar, mSeed)
		botPrefs.variant = st
		if mVar == "chess960" then
			pos = Engine.fromFEN(st.fen)
			startFEN = st.fen
		else
			pos = Engine.initialPosition()
			startFEN = nil
		end
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		repCounts = { [Engine.positionKey(pos)] = 1 }
		lastTelemetry = { score = 0, depth = 0, nodes = 0 }
		analysisLineText = ""
		whiteClock, blackClock = tcObj.base, tcObj.base

		humanSide = assignedSide
		flipped = (humanSide == Engine.BLACK)
		vault.setSetting("flipped", flipped)

		botPrefs.localGame = false
		twoPlayerMode = true
		relay.configure({ roomId = botPrefs.onlineMatch.roomId })
		relay.lastPly = 0
		relay.lastChatId = 0

		boardView.clearArrow()
		boardView.clearMoveBadge()
		enforceRelayFairPlay(true)
		refreshBotCard()
		syncBoard()
		startClockLoop()
		startRelayPoller()

		local sideStr = (humanSide == Engine.WHITE) and "White" or "Black"
		local vStr = (mVar == "chess960") and ("Fischer 960 #" .. tostring(mSeed or 0)) or "Standard"
		notify(string.format("MATCH FOUND vs %s! %s · %s · %s — Fair Play Lock ON", botPrefs.onlineMatch.opponentId, sideStr, vStr, tcObj.short))
		return true
	end

	function app.pollOnlineQueueOnce()
		if not botPrefs.onlineQueue or not botPrefs.onlineQueue.active then
			return nil
		end
		local queue = botPrefs.onlineQueue
		local ok, res = relay.pollQueue()
		if not app.alive or botPrefs.onlineQueue ~= queue or not queue.active then
			return nil
		end
		if not ok or type(res) ~= "table" then
			queue.connection = "retrying"
			queue.failures = math.min((queue.failures or 0) + 1, 5)
			refreshBotCard()
			return res
		end
		queue.connection = "searching"
		queue.failures = 0
		if ok and type(res) == "table" then
			if res.status == "matched" and res.roomId then
				applyOnlineMatch(res)
				return res
			elseif res.status == "waiting" then
				botPrefs.onlineQueue.waiting = tonumber(res.waiting) or 1
				refreshBotCard()
			elseif res.status == "idle" then
				local qv = botPrefs.onlineQueue.variant
				local qtc = botPrefs.onlineQueue.timeControl
				local jok, jres = relay.joinQueue({ variant = qv, timeControl = qtc })
				if not app.alive or botPrefs.onlineQueue ~= queue or not queue.active then
					return nil
				end
				if not jok then
					queue.connection = "retrying"
					queue.failures = 1
					refreshBotCard()
				end
				if jok and type(jres) == "table" and jres.status == "matched" and jres.roomId then
					applyOnlineMatch(jres)
					return jres
				end
			end
		end
		return res
	end

	local function startQueuePoller()
		queueToken = queueToken + 1
		local myQueue = queueToken
		if type(task) ~= "table" or type(task.spawn) ~= "function" or type(task.wait) ~= "function" then
			return
		end
		spawnTask(function()
			while app.alive and myQueue == queueToken and botPrefs.onlineQueue and botPrefs.onlineQueue.active do
				local failures = botPrefs.onlineQueue.failures or 0
				waitFrame(math.min(1.4 * (2 ^ failures), 20))
				if not app.alive or myQueue ~= queueToken or not botPrefs.onlineQueue or not botPrefs.onlineQueue.active then
					break
				end
				app.pollOnlineQueueOnce()
			end
		end)
	end

	function app.joinOnlineQueue(opts)
		opts = opts or {}
		if isGameEnded() == false and twoPlayerMode and (relay.enabled and not botPrefs.localGame) and not (botPrefs.onlineQueue and botPrefs.onlineQueue.active) then
			notify("Finish or Resign your active live match before queueing")
			return false
		end
		app.dismissWelcome(false)
		if relay.mode == "none" and relay.baseUrl == "" and relay.hasHttpTransport and relay.hasHttpTransport() then
			relay.configure({ baseUrl = Relay.DEFAULT_URL })
		end
		local qVar = opts.variant or ((botPrefs.variant and botPrefs.variant.id == "chess960") and "chess960" or "standard")
		local qTC = opts.timeControl or timeControlId
		if opts.timeControl then
			tcObj = getTC(qTC)
			timeControlId = tcObj.id
			vault.setSetting("timeControl", timeControlId)
		end

		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		relayToken = relayToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = false
		botPrefs.threatsOn = false
		botPrefs.onlineMatch = nil
		botPrefs.onlineQueue = {
			active = true,
			variant = qVar,
			timeControl = qTC,
			waiting = 1,
			connection = "connecting",
			failures = 0,
		}
		local queue = botPrefs.onlineQueue
		enforceRelayFairPlay(true)
		refreshBotCard()
		syncBoard()
		notify(string.format("Joining Online Queue (%s · %s)... Fair Play Lock ON", qVar == "chess960" and "Fischer 960" or "Standard", tcObj.short))

		local joinedSync = nil
		spawnTask(function()
			local ok, res = relay.joinQueue({
				variant = qVar,
				timeControl = qTC,
				seed = opts.seed,
				forceHostSide = opts.forceHostSide,
			})
			if not app.alive or botPrefs.onlineQueue ~= queue or not queue.active then
				-- A cancelled request may have reached the server after cancellation.
				-- Do not cancel a newer queue that reuses this player id.
				if not botPrefs.onlineQueue and ok then pcall(relay.cancelQueue) end
				return
			end
			if not ok then
				botPrefs.onlineQueue = nil
				refreshBotCard()
				syncBoard()
				notify("Online Queue error: " .. tostring(res))
				joinedSync = false
				return
			end
			if type(res) == "table" and res.status == "matched" and res.roomId then
				applyOnlineMatch(res)
				joinedSync = res
				return
			end
			if botPrefs.onlineQueue then
				botPrefs.onlineQueue.waiting = (type(res) == "table" and tonumber(res.waiting)) or 1
				botPrefs.onlineQueue.connection = "searching"
			end
			refreshBotCard()
			syncBoard()
			startQueuePoller()
			notify(string.format("Queueing (%s · %s)... %d waiting (click Online to cancel)", qVar == "chess960" and "Fischer 960" or "Standard", tcObj.short, botPrefs.onlineQueue and botPrefs.onlineQueue.waiting or 1))
			joinedSync = res
		end)
		return joinedSync ~= false, joinedSync
	end

	function app.cancelOnlineQueue(silent)
		queueToken = queueToken + 1
		local wasActive = (botPrefs.onlineQueue ~= nil and botPrefs.onlineQueue.active == true)
		botPrefs.onlineQueue = nil
		if wasActive then
			spawnTask(function()
				pcall(relay.cancelQueue)
			end)
		end
		refreshBotCard()
		syncBoard()
		if not silent and wasActive then
			notify("Cancelled Online Queue")
		end
		return wasActive
	end

	function app.toggleThreatScanner(flag)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Threat Scanner disabled during live 2P Relay")
			return false
		end
		botPrefs.threatsOn = (flag ~= nil) and (flag == true) or (not botPrefs.threatsOn)
		syncBoard()
		local th = Engine.Explorer.findThreats(pos)
		if botPrefs.threatsOn then
			local hang = 0
			for i = 1, #th do if th[i].hanging then hang = hang + 1 end end
			notify(string.format("Threat Scan ON: %d hanging, %d attacked piece(s)", hang, #th))
		else
			notify("Threat Scan OFF")
		end
		return botPrefs.threatsOn, th
	end

	function app.exploreOpenings(limit)
		if isRelayFairPlayLocked() then
			return {}, "fair-play-lock"
		end
		return Engine.Explorer.explore(pos, limit or 8)
	end

	function app.getPositionalReport()
		if isRelayFairPlayLocked() then
			return nil, "fair-play-lock"
		end
		return Engine.Explorer.positionalReport(pos)
	end

	function app.toggleBlunderGuard(flag)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Blunder Guard disabled during live 2P Relay")
			return false
		end
		botPrefs.blunderGuard = (flag ~= nil) and (flag == true) or (not botPrefs.blunderGuard)
		botPrefs.pendingBlunder = nil
		vault.setSetting("blunderGuard", botPrefs.blunderGuard)
		if refreshReviewTabUI then refreshReviewTabUI() end
		notify(botPrefs.blunderGuard and "Blunder Guard ON (warns before dropping 250+ cp)" or "Blunder Guard OFF")
		return botPrefs.blunderGuard
	end

	function app.getGauntletStatus()
		return Engine.Gauntlet.summary(botPrefs.gauntlet), botPrefs.gauntlet
	end

	function app.startGauntletMatch(stageIdx)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Gauntlet disabled during active 2P Relay")
			return false
		end
		app.dismissWelcome(false)
		local st
		if stageIdx then
			local idx = math.max(1, math.min(#Engine.Gauntlet.STAGES, math.floor(tonumber(stageIdx) or 1)))
			st = Engine.Gauntlet.STAGES[idx]
		else
			st = Engine.Gauntlet.currentStage(botPrefs.gauntlet)
		end
		botPrefs.gauntletActive = true
		if st.kind == "coach" then
			app.challengeCoach(st.id)
		else
			app.setBot(st.id)
			app.newGame()
		end
		notify("GAUNTLET " .. st.name .. " (" .. st.medal .. ") — Win to advance!")
		return true, st
	end

	function app.enterBoardEditor(fromCurrentPos)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Board Editor disabled during live 2P Relay")
			return false
		end
		app.dismissWelcome(false)
		clearTrainingModes()
		botPrefs.editor = Engine.Studies.createEditorState(fromCurrentPos ~= false and pos or Engine.initialPosition())
		boardView.setSquareIntercept(function(sq)
			local cur = botPrefs.editor.board[sq] or 0
			local brush = botPrefs.editor.selectedPiece or Engine.P_QUEEN
			botPrefs.editor.board[sq] = (cur == brush) and 0 or brush
			syncBoard()
		end)
		syncBoard()
		notify("Board Editor ON — click squares to place/remove " .. tostring(botPrefs.editor.selectedPiece) .. "; use Ctrl+K or Edit Board to apply!")
		return true
	end

	function app.editorPlacePiece(sqOrName, pieceCode)
		if not botPrefs.editor or not botPrefs.editor.active then
			app.enterBoardEditor(true)
		end
		local sq = (type(sqOrName) == "string") and Engine.parseSquare(sqOrName) or tonumber(sqOrName)
		if pieceCode ~= nil then
			botPrefs.editor.selectedPiece = pieceCode
		end
		local ok = Engine.Studies.setEditorPiece(botPrefs.editor, sq, botPrefs.editor.selectedPiece)
		syncBoard()
		return ok
	end

	function app.editorToggleSide()
		if not botPrefs.editor or not botPrefs.editor.active then return false end
		botPrefs.editor.side = (botPrefs.editor.side == Engine.WHITE) and Engine.BLACK or Engine.WHITE
		syncBoard()
		return botPrefs.editor.side
	end

	function app.editorClear()
		if not botPrefs.editor or not botPrefs.editor.active then return false end
		Engine.Studies.clearEditorBoard(botPrefs.editor)
		syncBoard()
		return true
	end

	function app.editorReset()
		if not botPrefs.editor or not botPrefs.editor.active then return false end
		Engine.Studies.resetEditorBoard(botPrefs.editor)
		syncBoard()
		return true
	end

	function app.exitBoardEditor(applyToGame)
		if not botPrefs.editor then return false end
		local ed = botPrefs.editor
		if applyToGame ~= false then
			local ok, errMsg = Engine.Studies.validateEditor(ed)
			if not ok then
				notify("Cannot apply custom position: " .. tostring(errMsg))
				return false, errMsg
			end
			local customFen = Engine.Studies.editorToFEN(ed)
			boardView.setSquareIntercept(nil)
			botPrefs.editor = nil
			local okLoad = app.importFEN(customFen)
			if okLoad then
				notify("Custom Board Editor FEN loaded cleanly!")
			end
			return okLoad
		end
		boardView.setSquareIntercept(nil)
		botPrefs.editor = nil
		syncBoard()
		notify("Exited Board Editor")
		return true
	end

	function app.listStudies()
		return Engine.Studies.listStudies(), botPrefs.studyChapters
	end

	function app.startStudy(idOrIdx)
		if isRelayFairPlayLocked() then
			notify("Fair Play: Studies disabled during live 2P Relay")
			return false
		end
		app.dismissWelcome(false)
		local target = nil
		for _, ch in ipairs(botPrefs.studyChapters or {}) do
			if ch.id == idOrIdx or ch.title == idOrIdx then
				target = ch
				break
			end
		end
		target = target or Engine.Studies.getStudy(idOrIdx or 1)
		local compiled, errMsg = Engine.Studies.compileStudy(target)
		if not compiled then
			notify("Study error: " .. tostring(errMsg))
			return false, errMsg
		end
		clearTrainingModes()
		searchToken = searchToken + 1
		analysisToken = analysisToken + 1
		botThinking = false
		twoPlayerMode = false
		botPrefs.localGame = false
		analysisMode = true
		reviewIdx = nil
		reviewData = nil
		pos = Engine.clone(compiled.positions[0])
		startFEN = compiled.startFEN
		historyMoves, historyStates, sanLog, sanAnnotations = {}, {}, {}, {}
		for i = 1, #compiled.moves do
			local m = compiled.moves[i]
			sanLog[i] = compiled.sans[i]
			historyMoves[i] = m
			local beforeSnap = Engine.clone(compiled.positions[i - 1])
			local stateBefore = Engine.applyMove(beforeSnap, m)
			historyStates[i] = stateBefore
		end
		pos = Engine.clone(compiled.positions[#compiled.moves] or compiled.positions[0])
		reviewIdx = 0
		botPrefs.activeStudy = { compiled = compiled, ply = 0 }
		botPrefs.syncAchievements({ studyOpened = true }, notify)
		syncBoard()
		notify("Study: " .. compiled.title .. " — Step moves with Left/Right or StepStudy!")
		return true, compiled
	end

	function app.stepStudy(delta)
		if not botPrefs.activeStudy or not botPrefs.activeStudy.compiled then
			return false
		end
		local maxPly = #botPrefs.activeStudy.compiled.moves
		local nextPly = math.max(0, math.min(maxPly, (botPrefs.activeStudy.ply or 0) + (delta or 1)))
		botPrefs.activeStudy.ply = nextPly
		reviewIdx = nextPly
		syncBoard()
		local noteStr = botPrefs.activeStudy.compiled.notes[nextPly]
		if noteStr then
			notify(string.format("Move %d: %s", nextPly, noteStr))
		end
		return nextPly, noteStr
	end

	function app.saveStudyChapter(title)
		local uciTokens = {}
		for i = 1, #historyMoves do
			uciTokens[#uciTokens + 1] = Engine.toUCI(historyMoves[i])
		end
		local list, ch = Engine.Studies.addChapter(botPrefs.studyChapters, {
			title = title,
			startFEN = startFEN,
			uciLine = table.concat(uciTokens, " "),
		})
		botPrefs.studyChapters = list
		vault.setSetting("studyChapters", list)
		botPrefs.syncAchievements({ studyOpened = true }, notify)
		if refreshReviewTabUI then refreshReviewTabUI() end
		notify("Saved Study Chapter: " .. ch.title)
		return ch
	end

	function app.getState()
		return {
			activeTab = activeTab,
			welcomeVisible = welcomeVisible,
			onboardingSeen = onboardingSeen,
			humanSide = humanSide,
			flipped = flipped,
			preset = currentPreset,
			moveCount = #historyMoves,
			fullscreen = win.isFullscreen and win.isFullscreen() or false,
			minimized = win.isMinimized and win.isMinimized() or false,
			vsCoach = botPrefs.vsCoach == true,
			storageBackend = vault.backend,
			profile = botPrefs.profile,
			title = Engine.Profile.getTitle(botPrefs.profile.elo),
			variant = botPrefs.variant,
			threatsOn = botPrefs.threatsOn == true,
			blunderGuard = botPrefs.blunderGuard == true,
			gauntlet = Engine.Gauntlet.summary(botPrefs.gauntlet),
			editorActive = (botPrefs.editor ~= nil and botPrefs.editor.active == true),
			studyActive = (botPrefs.activeStudy ~= nil),
			studyChaptersCount = #(botPrefs.studyChapters or {}),
			bot = {
				id = botPrefs.bot.id,
				name = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id]),
				defaultName = botPrefs.bot.name,
				elo = botPrefs.bot.elo,
				title = botPrefs.bot.title,
				lastMessage = botPrefs.lastMessage,
				lastBotLine = botPrefs.lastBotLine,
				relayChatText = botPrefs.relayChatText,
				chatCount = #botPrefs.chatLog,
				chatMuted = botPrefs.muted,
				record = vault.getBotMatchup(botPrefs.bot.id),
			},
			coach = {
				id = botPrefs.coach.id,
				name = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]),
				defaultName = botPrefs.coach.name,
				title = botPrefs.coach.title,
				modelPreset = Engine.Coaches.MODEL_PRESET,
				modelElo = Engine.Coaches.MODEL_ELO,
				lastMessage = botPrefs.lastMessage,
				lastEval = botPrefs.lastCoachEval,
				streak = botPrefs.coachStreak,
				chatMuted = botPrefs.muted,
				stats = vault.getCoachStats(botPrefs.coach.id),
			},
			career = vault.getCareerSummary(),
			analysisMode = analysisMode,
			twoPlayerMode = twoPlayerMode,
			localGame = botPrefs.localGame == true and twoPlayerMode,
			relayLocked = isRelayFairPlayLocked(),
			gameOver = isGameEnded(),
			onlineQueue = botPrefs.onlineQueue,
			onlineMatch = botPrefs.onlineMatch,
			relayConnection = {
				status = botPrefs.relayConnection.status,
				pollFailures = botPrefs.relayConnection.pollFailures,
				moveStatus = botPrefs.relayConnection.moveStatus,
				moveUnconfirmed = botPrefs.relayConnection.moveUnconfirmed == true,
				resignStatus = botPrefs.relayConnection.resignStatus,
			},
			premovesEnabled = premovesEnabled,
			premove = boardView and boardView.getPremove() or nil,
			blindfold = boardView and boardView.isBlindfold() or false,
			lesson = lessonState and {
				active = lessonState.active,
				stageId = lessonState.stage.id,
				stepIdx = lessonState.stepIdx,
				stepSolved = lessonState.stepSolved,
				completed = lessonState.completed,
				targetsLeft = #lessonState.targets,
				feedback = lessonState.feedback,
			} or nil,
			repertoire = repState and {
				active = repState.active,
				courseId = repState.course.id,
				mode = repState.mode,
				lineId = repState.activeLine and repState.activeLine.id or nil,
				plyIdx = repState.plyIdx,
				hintTier = repState.hintTier,
				cleanSolve = repState.cleanSolve,
				finished = repState.finished,
				feedback = repState.feedback,
				srs = repertoireSRS,
			} or nil,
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
		queueToken = queueToken + 1
		clockToken = clockToken + 1
		if botPrefs.onlineQueue and botPrefs.onlineQueue.active then
			botPrefs.onlineQueue = nil
			pcall(relay.cancelQueue)
		end
		botThinking = false
		win.destroy()
		if type(context.onUnload) == "function" then
			pcall(context.onUnload)
		end
	end

	-- Review controls & 3x2 Play buttons
	makeStyledButton(reviewBar, "|<", function() app.stepReview("start") end)
	makeStyledButton(reviewBar, "<",  function() app.stepReview(-1) end)
	makeStyledButton(reviewBar, ">",  function() app.stepReview(1) end)
	makeStyledButton(reviewBar, ">|", function() app.stepReview("end") end)

	newGameBtn = makeStyledButton(btnGrid, "New Game", app.newGame)
	rematchBtn = makeStyledButton(btnGrid, "Rematch", function() app.rematch(true) end)
	undoBtn = makeStyledButton(btnGrid, "Undo", app.undo)
	makeStyledButton(btnGrid, "Flip Side", app.flipBoard)
	analyzeBtn = makeStyledButton(btnGrid, "Analyze", app.toggleAnalysis)
	hintBtn = makeStyledButton(btnGrid, "Hint", showHintArrow)
	botPrefs.botBtn = makeStyledButton(btnGrid, "Bot", function() app.cycleBot(1) end)
	makeStyledButton(btnGrid, "Resign", app.resign)
	refreshBotCard()
	refreshAnalyzeButtonStyle()

	-- Command Palette submenus & full command registry
	local function buildCoachSubmenu()
		local sub = {}
		for _, c in ipairs(Engine.Coaches.list()) do
			local curTag = (botPrefs.coach.id == c.id) and " [ACTIVE]" or ""
			local cName = Engine.Coaches.displayName(c, botPrefs.customCoachNames[c.id])
			local cs = vault.getCoachStats(c.id)
			sub[#sub + 1] = {
				category = "2100+ AI",
				label = string.format("Coach %s — %s · Beat %dx (%d-%d-%d)%s", cName, c.title, cs.vsWins or 0, cs.wins or 0, cs.losses or 0, cs.draws or 0, curTag),
				keywords = "coach personality mentor expert sunny marco nadia rex " .. c.id .. " " .. c.name .. " " .. cName,
				run = function() app.setCoach(c.id) end,
			}
		end
		return sub
	end

	local function buildBotSubmenu()
		local sub = {}
		for _, b in ipairs(Engine.Bots.list()) do
			local curTag = (not botPrefs.vsCoach and botPrefs.bot.id == b.id) and " [ACTIVE]" or ""
			local dName = Engine.Bots.displayName(b, botPrefs.customNames[b.id])
			local bm = vault.getBotMatchup(b.id)
			sub[#sub + 1] = {
				category = "~" .. tostring(b.elo),
				label = string.format("%s — %s (%dW-%dL-%dD)%s", dName, b.title, bm.wins or 0, bm.losses or 0, bm.draws or 0, curTag),
				keywords = "bot opponent persona " .. b.id .. " " .. b.name .. " " .. dName .. " " .. b.title,
				run = function() app.setBot(b.id) end,
			}
		end
		return sub
	end

	local function buildStatsSubmenu()
		local s = vault.getCareerSummary()
		local sub = {
			{
				category = "Storage",
				label = string.format("Backend: %s · Saved PGNs: %d · Graded Moves: %d (!! %d / ?? %d)", tostring(s.backend), s.savedGames, s.movesGraded, s.brilliancies, s.blunders),
				keywords = "vault backend executor writefile readfile studio memory",
				run = function() notify("Vault backend: " .. tostring(s.backend)) end,
			},
			{
				category = "Summary",
				label = string.format("Bots Total: %dW-%dL-%dD (%d games) | Coaches Beaten: %dx (%d games)", s.botWins, s.botLosses, s.botDraws, s.botGames, s.coachBeatenCount, s.coachVsGames),
				keywords = "career totals bots coaches beaten wins losses",
				run = function() notify(string.format("Bots %d-%d-%d | Beat Coaches %dx", s.botWins, s.botLosses, s.botDraws, s.coachBeatenCount)) end,
			},
		}
		for _, b in ipairs(Engine.Bots.list()) do
			local bm = vault.getBotMatchup(b.id)
			local dName = Engine.Bots.displayName(b, botPrefs.customNames[b.id])
			sub[#sub + 1] = {
				category = "Bot ~" .. tostring(b.elo),
				label = string.format("vs %s: %dW-%dL-%dD · Streak %d (Best %d)", dName, bm.wins or 0, bm.losses or 0, bm.draws or 0, bm.streak or 0, bm.bestStreak or 0),
				keywords = "bot matchup stats " .. b.id .. " " .. dName,
				run = function() app.setBot(b.id) end,
			}
		end
		for _, c in ipairs(Engine.Coaches.list()) do
			local cs = vault.getCoachStats(c.id)
			local cName = Engine.Coaches.displayName(c, botPrefs.customCoachNames[c.id])
			sub[#sub + 1] = {
				category = "Coach",
				label = string.format("Coach %s: Beat %dx (%d-%d-%d) | Coached %dW-%dL-%dD · Graded %d", cName, cs.vsWins or 0, cs.vsWins or 0, cs.vsLosses or 0, cs.vsDraws or 0, cs.wins or 0, cs.losses or 0, cs.draws or 0, cs.movesGraded or 0),
				keywords = "coach beat stats graded " .. c.id .. " " .. cName,
				run = function() app.challengeCoach(c.id) end,
			}
		end
		return sub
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

	local function buildLessonSubmenu()
		local sub = {}
		for _, st in ipairs(Engine.Lessons.list()) do
			local tag = learnProgress[st.id] and " [DONE]" or ""
			sub[#sub + 1] = {
				category = "Learn",
				label = string.format("#%d %s — %s%s", st.order, st.title, st.subtitle, tag),
				keywords = "learn chess tutorial " .. st.id .. " " .. st.unit .. " " .. st.title,
				run = function() app.startLesson(st.id, 1) end,
			}
		end
		return sub
	end

	local function buildCourseSubmenu()
		local sub = {
			{
				category = "SRS",
				label = "Review Next Due Opening Line (Spaced Repetition)",
				keywords = "due srs spaced repetition openings",
				run = app.startNextDueOpening,
			},
		}
		for _, c in ipairs(Engine.Repertoire.list()) do
			local m, _, tot = Engine.Repertoire.courseMastery(repertoireSRS, c.id)
			sub[#sub + 1] = {
				category = c.eco,
				label = string.format("%s (%s · %d/%d Lv3+) — Blueprint & Drill", c.name, (c.side == Engine.WHITE) and "White" or "Black", m, tot),
				keywords = "repertoire blueprint srs " .. c.id .. " " .. c.name,
				run = function() app.startOpeningCourse(c.id, "blueprint") end,
			}
		end
		return sub
	end

	local function buildPuzzleSubmenu()
		local sub = {
			{ category = "Trainer", label = string.format("Next Puzzle (Rating %d · Streak %d)", puzzleRating, puzzleStreak), keywords = "next puzzle trainer rating", run = app.nextPuzzle },
			{ category = "Trainer", label = string.format("Start Puzzle Rush 3:00 (Best %d)", puzzleRushBest), keywords = "puzzle rush timed sprint strikes", run = function() app.startPuzzleRush(180) end },
			{ category = "Trainer", label = string.format("Matched Puzzle (~%d Rating)", puzzleRating), keywords = "matched rating puzzle", run = function() local p = Engine.Puzzles.byRating(puzzleRating); if p then app.startPuzzle(p.id) end end },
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
				run = function() app.startOpeningPractice(op.uciLine, op.eco .. " " .. op.name, sideNum) end,
			}
		end
		return sub
	end

	local function buildCommands()
		local locked = isRelayFairPlayLocked()
		local lockTag = locked and " [LOCKED in Live Relay]" or ""
		local cmds = {
			{ category = "Profile", label = string.format("Player Profile: [%s] %d Elo · %d/%d Achievements...", Engine.Profile.getTitle(botPrefs.profile.elo).code, botPrefs.profile.elo, select(1, Engine.Profile.unlockedCount(botPrefs.profile)), #Engine.Profile.ACHIEVEMENTS), keywords = "profile elo rank title badges achievements daily streak", placeholder = "Inspect achievements & profile stats...", submenu = function()
				local pr = app.getProfile()
				local sub = {
					{ category = pr.title.code, label = string.format("%s · %d Elo (Peak %d) · %dW-%dL-%dD · Daily Streak %d", pr.title.name, pr.profile.elo, pr.profile.peakElo or pr.profile.elo, pr.profile.wins or 0, pr.profile.losses or 0, pr.profile.draws or 0, pr.profile.dailyStreak or 0), run = function() notify(string.format("[%s] %d Elo", pr.title.code, pr.profile.elo)) end },
				}
				for _, ach in ipairs(Engine.Profile.ACHIEVEMENTS) do
					local got = pr.profile.achievements[ach.id] ~= nil
					sub[#sub + 1] = {
						category = got and "UNLOCKED" or "LOCKED",
						label = (got and "[DONE] " or "[ ] ") .. ach.name .. " — " .. ach.desc,
						run = function() notify((got and "Unlocked: " or "Locked: ") .. ach.name) end,
					}
				end
				return sub
			end },
			{ category = "Variants", label = "Chess Variants & Odds (Chess960, KOTH, Three-Check, Handicap)..." .. lockTag, keywords = "variant chess960 fischer random king of the hill koth three check odds handicap", placeholder = "Pick a variant or handicap...", submenu = function()
				local sub = {
					{ category = "960", label = "Chess960 (Random Seed 0-959)", keywords = "chess960 fischer random", run = function() app.startVariant("chess960") end },
				}
				for _, v in ipairs(Engine.Variants.list()) do
					if v.id ~= "chess960" then
						sub[#sub + 1] = {
							category = "Variant",
							label = v.name .. " — " .. v.desc,
							keywords = v.id .. " " .. v.name,
							run = function() app.startVariant(v.id) end,
						}
					end
				end
				return sub
			end },
			{ category = "Trainer", label = "Adaptive Puzzle Picker (Matches Your Rating & Themes)..." .. lockTag, keywords = "adaptive puzzle rating theme fork pin mate sacrifice", submenu = function()
				local sub = {}
				for _, th in ipairs(Engine.Trainer.listPuzzleThemes(Engine.Puzzles.list())) do
					sub[#sub + 1] = {
						category = "Theme",
						label = (th == "All") and string.format("Adaptive All Themes (Target %d)", puzzleRating) or ("Theme: " .. th),
						keywords = "adaptive puzzle " .. th,
						run = function() app.pickAdaptivePuzzle(th) end,
					}
				end
				return sub
			end },
			{ category = "Trainer", label = "Endgame Coach Plan & Opposition Guide" .. lockTag, keywords = "endgame coach advice plan opposition king lucena", run = function() app.endgameCoach() end },
			{ category = "Export", label = "Export Annotated PGN ([%eval] + Glyphs)" .. lockTag, keywords = "export pgn eval annotated glyphs review", run = function()
				local apgn = app.exportAnnotatedPGN()
				notify("Exported Annotated PGN (" .. tostring(#apgn) .. " chars)")
				if refreshReviewTabUI then refreshReviewTabUI() end
			end },
			{ category = "Tactics", label = (botPrefs.threatsOn and "Disable Hanging-Piece Threat Scanner" or "Enable Hanging-Piece Threat Scanner") .. lockTag, keywords = "threat scanner hanging piece blunder guard", run = function() app.toggleThreatScanner() end },
			{ category = "Safety", label = (botPrefs.blunderGuard and "Disable Anti-Blunder Guard (250cp Warning)" or "Enable Anti-Blunder Guard (250cp Warning)") .. lockTag, keywords = "blunder guard confirmation warning protect safety", run = function() app.toggleBlunderGuard() end },
			{ category = "Gauntlet", label = string.format("Bot Ladder Gauntlet: Start Next Stage (%s)%s", Engine.Gauntlet.currentStage(botPrefs.gauntlet).name, lockTag), keywords = "gauntlet ladder campaign boss pip milo sora vex atlas aegis rex", run = function() app.startGauntletMatch() end },
			{ category = "Studies", label = "Master Studies: Browse 10 Immortal Games & Saved Chapters..." .. lockTag, keywords = "study notebook chapter opera morphy immortal evergreen fischer fried liver legal lucena reti smothered", placeholder = "Open an annotated study or saved chapter...", submenu = function()
				local sub = {}
				for _, ms in ipairs(Engine.Studies.listStudies()) do
					sub[#sub + 1] = {
						category = "Master",
						label = ms.title .. " — " .. ms.subtitle,
						keywords = ms.id .. " " .. ms.title,
						run = function() app.startStudy(ms.id) end,
					}
				end
				for _, ch in ipairs(botPrefs.studyChapters or {}) do
					sub[#sub + 1] = {
						category = "Saved",
						label = ch.title .. " (" .. ch.subtitle .. ")",
						keywords = ch.id .. " " .. ch.title,
						run = function() app.startStudy(ch.id) end,
					}
				end
				sub[#sub + 1] = {
					category = "Save",
					label = "Save Current Game as New Study Chapter...",
					prompt = { title = "Chapter title:", placeholder = "My Brilliant Attack", submit = function(t) app.saveStudyChapter(t) end },
				}
				return sub
			end },
			{ category = "Editor", label = (botPrefs.editor and botPrefs.editor.active) and "Board Editor: Apply Custom FEN & Exit" or "Board Editor: Enter Interactive FEN Builder..." .. lockTag, keywords = "board editor setup fen custom position builder place pieces", run = function()
				if botPrefs.editor and botPrefs.editor.active then
					app.exitBoardEditor(true)
				else
					app.enterBoardEditor(true)
				end
			end },
			{ category = "Editor", label = "Board Editor: Select Piece / Flip Turn / Clear...", keywords = "editor piece queen rook bishop knight pawn king side clear reset", submenu = function()
				local defs = {
					{ label = "Brush: White Queen (wQ)", code = Engine.P_QUEEN },
					{ label = "Brush: White Rook (wR)", code = Engine.P_ROOK },
					{ label = "Brush: White Bishop (wB)", code = Engine.P_BISHOP },
					{ label = "Brush: White Knight (wN)", code = Engine.P_KNIGHT },
					{ label = "Brush: White Pawn (wP)", code = Engine.P_PAWN },
					{ label = "Brush: White King (wK)", code = Engine.P_KING },
					{ label = "Brush: Black Queen (bQ)", code = -Engine.P_QUEEN },
					{ label = "Brush: Black Rook (bR)", code = -Engine.P_ROOK },
					{ label = "Brush: Black Bishop (bB)", code = -Engine.P_BISHOP },
					{ label = "Brush: Black Knight (bN)", code = -Engine.P_KNIGHT },
					{ label = "Brush: Black Pawn (bP)", code = -Engine.P_PAWN },
					{ label = "Brush: Black King (bK)", code = -Engine.P_KING },
					{ label = "Brush: Eraser (Empty Square)", code = 0 },
				}
				local sub = {
					{ category = "Action", label = "Toggle Side to Move (White / Black)", run = function() app.editorToggleSide() end },
					{ category = "Action", label = "Reset Editor to Starting Position", run = function() app.editorReset() end },
					{ category = "Action", label = "Clear All Pieces From Board", run = function() app.editorClear() end },
					{ category = "Action", label = "Apply Editor Position & Start Playing", run = function() app.exitBoardEditor(true) end },
				}
				for _, d in ipairs(defs) do
					sub[#sub + 1] = {
						category = "Brush",
						label = d.label,
						run = function()
							if not botPrefs.editor or not botPrefs.editor.active then app.enterBoardEditor(true) end
							botPrefs.editor.selectedPiece = d.code
							notify("Editor Brush: " .. d.label)
						end,
					}
				end
				return sub
			end },
			{ category = "Openings", label = "Opening Explorer: Top Continuations Here..." .. lockTag, keywords = "opening explorer book moves lines theory gambit", placeholder = "Inspect or play a continuation...", submenu = function()
				local rows = app.exploreOpenings(10)
				if #rows == 0 then
					return { { category = "Explorer", label = "(Outside book lines in this position)", run = function() notify("No book moves here") end } }
				end
				local sub = {}
				for _, r in ipairs(rows) do
					sub[#sub + 1] = {
						category = r.tag,
						label = string.format("%s — %s %s (Click to play)", r.san, r.eco, r.name),
						keywords = r.san .. " " .. r.uci .. " " .. r.name .. " " .. r.tag,
						run = function()
							local m = Engine.matchUCI(pos, r.uci)
							if m then onUserMove(m) end
						end,
					}
				end
				return sub
			end },
			{ category = "Learn", label = "Show Welcome & Learn Chess Guide", keywords = "welcome onboarding tutorial guide learn chess help", run = app.showWelcome },
			{ category = "Learn", label = "Learn Chess: Browse " .. tostring(Engine.Lessons.count()) .. " Interactive Stages..." .. lockTag, keywords = "learn chess course rook pawn castling en passant checkmate stalemate", placeholder = "Choose a Learn Chess stage...", submenu = buildLessonSubmenu },
			{ category = "Openings", label = "Opening Blueprints & Concept Drills (" .. tostring(Engine.Repertoire.count()) .. " Courses)..." .. lockTag, keywords = "opening blueprint plan srs spaced repetition italian london alien najdorf caro kann catalan sveshnikov", placeholder = "Pick an opening repertoire course...", submenu = buildCourseSubmenu },
			{ category = "Openings", label = "Practice Any ECO Opening / Gambit vs Bot (" .. tostring(Engine.openingCount()) .. " Lines)..." .. lockTag, keywords = "opening gambit practice eco sicilian italian fried liver stafford alien", placeholder = "Search ECO opening or gambit...", submenu = buildOpeningSubmenu },
			{ category = "UI Tab", label = "Switch Tab: Play / Learn / Openings / Train / Review", keywords = "tab switch workspace play learn openings train review", submenu = function()
				local out = {}
				for _, t in ipairs(TABS) do
					out[#out + 1] = { category = "UI Tab", label = "Open " .. t.label .. " Tab", run = function() app.setTab(t.id) end }
				end
				return out
			end },
			{ category = "Coaches", label = "Choose Coach Personality (2100+ Expert AI: Sunny, Marco, Nadia, Rex, Luna)...", keywords = "coach mentor personality sunny marco nadia rex luna expert 2100", placeholder = "Select chess coach...", submenu = buildCoachSubmenu },
			{ category = "Coaches", label = "Cycle Next Coach (Sunny / Marco / Nadia / Rex / Luna)", keywords = "next coach switch mentor luna", run = function() app.cycleCoach(1) end },
			{ category = "Coaches", label = botPrefs.vsCoach and ("Coach: Switch Back to Opponent Bot (" .. Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id]) .. ")") or ("Coach: Challenge " .. Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]) .. " Directly (2100+ Boss Match)" .. lockTag), keywords = "challenge beat coach boss match 2100", run = function() if botPrefs.vsCoach then app.setBot(botPrefs.bot.id) else app.challengeCoach(botPrefs.coach.id) end end },
			{ category = "Coaches", label = "Rename Active Coach (" .. Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]) .. ")...", keywords = "rename coach custom name", prompt = { title = "Enter custom name for Coach " .. botPrefs.coach.name .. " (blank resets)", initial = Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]), placeholder = botPrefs.coach.name, submit = app.setCoachName } },
			{ category = "Coaches", label = "Ask Coach: Best Plan Here (2100+ Expert)..." .. lockTag, keywords = "ask coach plan hint advice expert best move", run = function() app.askCoach() end },
			{ category = "Vault", label = "Stats: Bot Matchups, Beat-Coach & Graded Moves (Vault)...", keywords = "stats career matchups beat coach wins losses vault writefile readfile", placeholder = "Inspect persisted bot & coach stats...", submenu = buildStatsSubmenu },
			{ category = "AI ELO", label = "Change Bot Difficulty / Level...", keywords = "bot ai elo level strength depth difficulty", placeholder = "Choose bot ELO preset...", submenu = buildLevelSubmenu },
			{ category = "Bots", label = "Choose Opponent Bot (Pip, Nova, Milo, Sora, Kairo, Vex, Atlas, Aegis)...", keywords = "bot opponent name personality pip nova milo sora kairo vex atlas aegis", placeholder = "Select bot opponent...", submenu = buildBotSubmenu },
			{ category = "Bots", label = "Cycle Next Bot Opponent (8 Personalities)", keywords = "next bot switch opponent cycle", run = function() app.cycleBot(1) end },
			{ category = "Chat", label = "Ask Coach & Bot for a Chess Joke!", keywords = "joke funny laugh banter humor", run = app.tellJoke },
			{ category = "Bots", label = "Rename Opponent Bot (" .. Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id]) .. ")...", keywords = "rename bot custom name nickname", prompt = { title = "Enter custom name for " .. botPrefs.bot.name .. " (blank resets)", initial = Engine.Bots.displayName(botPrefs.bot, botPrefs.customNames[botPrefs.bot.id]), placeholder = botPrefs.bot.name, submit = app.setBotName } },
			{ category = "Bots", label = botPrefs.muted and "Chat: Unmute Coach & 2P Chat Messages" or "Chat: Mute Coach & 2P Chat Messages", keywords = "coach bot chat mute banter messages relay", run = function() app.toggleBotChat() end },
			{ category = "Chat", label = "Chat: Send Message (Ask Coach or Talk in 2P Relay)...", keywords = "chat say talk message relay opponent coach", prompt = { title = twoPlayerMode and ("Talk in 2P Relay room '" .. relay.roomId .. "':") or ("Ask Coach " .. Engine.Coaches.displayName(botPrefs.coach, botPrefs.customCoachNames[botPrefs.coach.id]) .. ":"), placeholder = twoPlayerMode and "Good luck, have fun!" or "What's the best plan here?", submit = function(txt) app.sendChat(txt) end } },
			{ category = "Chat", label = "Chat: Quick Chat Presets...", keywords = "quick chat plan why glhf nice oops gg emote", submenu = function()
				local q = {}
				local pool = twoPlayerMode and Engine.Bots.QUICK_CHATS or Engine.Coaches.QUICK_CHATS
				for _, qc in ipairs(pool) do
					q[#q + 1] = { category = "Quick Chat", label = qc.short .. " — " .. qc.text, run = function() app.sendChat(qc.text, qc.id) end }
				end
				return q
			end },
			{ category = "Chat", label = string.format("Chat: View Recent Chat Log (%d messages)...", #botPrefs.chatLog), keywords = "chat log history transcript messages", submenu = function()
				if #botPrefs.chatLog == 0 then
					return { { category = "Chat", label = "(No chat messages yet)", run = function() end } }
				end
				local out = {}
				for i = #botPrefs.chatLog, 1, -1 do
					local c = botPrefs.chatLog[i]
					out[#out + 1] = { category = c.from, label = c.text, run = function() notify(c.from .. ": " .. c.text) end }
				end
				return out
			end },
			{ category = "Analysis", label = (analysisMode and "Disable Live Analysis Mode" or "Enable Live Analysis Mode") .. lockTag, keywords = "analyze engine eval pv arrow stockfish fairplay", run = app.toggleAnalysis },
			{ category = "Analysis", label = "Analyze Game (Brilliant, Great, Mistake, Blunder, Accuracy)" .. lockTag, keywords = "analyze game review accuracy brilliant great blunder mistake book", run = app.reviewGame },
			{ category = "Analysis", label = "Review: Jump to Next Key Move (!! / ! / ? / ??)", keywords = "next blunder mistake brilliant great jump review", run = function() app.stepError(1) end },
			{ category = "Analysis", label = "Review: Jump to Previous Key Move (!! / ! / ? / ??)", keywords = "prev previous blunder mistake brilliant great jump review", run = function() app.stepError(-1) end },
			{ category = "Analysis", label = "Learn From Your Mistakes (Drill Blunders & Mistakes)" .. lockTag, keywords = "learn mistakes drill blunder fix trainer review", run = app.startMistakeDrills },
			{ category = "Puzzles", label = string.format("Today's Daily Puzzle (%s) — Streak %d%s", botPrefs.dailyKey or "", botPrefs.profile.dailyStreak or 0, lockTag), keywords = "daily puzzle streak challenge", run = app.startDailyPuzzle },
			{ category = "Puzzles", label = "Next Tactical Puzzle (Matched / Sequential)" .. lockTag, keywords = "puzzle tactics mate fork checkmate trainer", run = app.nextPuzzle },
			{ category = "Puzzles", label = string.format("Start Puzzle Rush 3:00 (Best %d)%s", puzzleRushBest, lockTag), keywords = "puzzle rush sprint timed 3 strikes", run = function() app.startPuzzleRush(180) end },
			{ category = "Puzzles", label = "Browse Curated Tactical Puzzles (" .. tostring(Engine.Puzzles.count()) .. " Verified)..." .. lockTag, keywords = "puzzle list theme mate fork pin skewer smothered", placeholder = "Search puzzle by theme, title, or rating...", submenu = buildPuzzleSubmenu },
			{ category = "Endgames", label = "Practice Theoretical Endgames vs Bot..." .. lockTag, keywords = "endgame lucena philidor opposition rook queen pawn drill", placeholder = "Choose endgame study...", submenu = buildEndgameSubmenu },
			{ category = "Vision", label = (coordState and coordState.active) and "Stop Coordinate Vision Drill" or string.format("Coordinate Vision Drill 30s (Best %d)%s", coordBest, lockTag), keywords = "coordinates vision board squares speed drill trainer", run = function() if coordState and coordState.active then app.stopCoordDrill() else app.startCoordDrill(30) end end },
			{ category = "Vision", label = (boardView and boardView.isBlindfold()) and "Disable Blindfold Board Mode (B)" or "Enable Blindfold Board Mode (B)", keywords = "blindfold hide pieces visualization trainer", run = function() app.toggleBlindfold() end },
			{ category = "Game", label = premovesEnabled and "Disable Move Premoves" or "Enable Move Premoves", keywords = "premove queue fast blitz bullet", run = function() app.setPremovesEnabled(not premovesEnabled) end },
			{ category = "Game", label = "Clear Board Arrows & Highlights (Esc)", keywords = "clear annotations right click arrow highlight", run = function() boardView.clearAnnotations(); boardView.clearPremove(); notify("Cleared board annotations") end },
			{ category = "Game", label = "Swap Player Side (White / Black)", keywords = "color play black white flip side", run = app.swapSide },
			{ category = "Game", label = "Rotate Board View Only", keywords = "flip rotate orientation view", run = app.rotateBoard },
			{ category = "Game", label = "Rematch (Keep Same Colors & Variant)" .. lockTag, keywords = "rematch restart again same colors variant", run = function() app.rematch(false) end },
			{ category = "Game", label = "Rematch & Swap Colors (White <-> Black)" .. lockTag, keywords = "rematch swap flip colors opposite side", run = function() app.rematch(true) end },
			{ category = "Game", label = "New Game", keywords = "reset restart", run = app.newGame },
			{ category = "Game", label = "Undo Last Move", keywords = "takeback", run = app.undo },
			{ category = "Game", label = "Resign Game (Unlock Post-Game Review)", keywords = "resign forfeit quit end", run = app.resign },
			{ category = "Game", label = "Show Hint Arrow (Best Move)" .. lockTag, keywords = "hint best move arrow", run = showHintArrow },
			{ category = "Game", label = "Force Bot Move Now", keywords = "ai play move force bot", run = function() if not botThinking then triggerBotMove(true) end end },
			{ category = "Audio", label = soundMuted and "Unmute Move Sounds" or "Mute Move Sounds", keywords = "sound audio sfx mute", run = function() soundMuted = not soundMuted; vault.setSetting("soundMuted", soundMuted); notify(soundMuted and "Sounds muted" or "Sounds enabled") end },
			{ category = "Book", label = useBook and "Disable Opening Book" or "Enable Opening Book", keywords = "opening book bot variety", run = function() useBook = not useBook; vault.setSetting("useBook", useBook); notify(useBook and "Opening book enabled" or "Opening book disabled") end },
			{ category = "Book", label = gambitBook and "Book Style: Switch to Mainline Theory" or "Book Style: Enable Sharp Gambits (Alien/Evans/Morra)", keywords = "gambit aggressive alien martian evans king morra stafford", run = function() gambitBook = not gambitBook; vault.setSetting("gambitBook", gambitBook); notify(gambitBook and "Bot Book: Sharp Gambits ON" or "Bot Book: Mainline Theory") end },
			{ category = "Notation", label = "Import FEN Position...", keywords = "load board fen", prompt = { title = "Paste FEN string", placeholder = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", submit = app.importFEN } },
			{ category = "Notation", label = "Import PGN Game...", keywords = "load moves pgn", prompt = { title = "Paste PGN moves", placeholder = "1. e4 e5 2. Nf3 Nc6 3. Bb5 a6", submit = app.importPGN } },
			{ category = "Notation", label = "Export FEN (Copy / Print)", keywords = "copy fen", run = function() local fen = Engine.toFEN(pos); local copied = copyToClipboard(fen); print("[chess-rblx] FEN: " .. fen); notify(copied and "Copied FEN to clipboard" or "Printed FEN to console") end },
			{ category = "Notation", label = "Export PGN (Copy / Print)", keywords = "copy pgn", run = function() local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN }); local copied = copyToClipboard(pgn); print("[chess-rblx] PGN:\n" .. pgn); notify(copied and "Copied PGN to clipboard" or "Printed PGN to console") end },
			{ category = "Files", label = "Export PGN to File (writefile)...", keywords = "save pgn file writefile disk", prompt = { title = "Save PGN under chess-rblx/saves/", initial = "game1.pgn", placeholder = "game1.pgn", submit = function(name) local p = sanitizeFilename(name, ".pgn"); local _, res = Engine.gameStatus(pos, repCounts); local pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = res or "*" }); local ok, werr = vault.fs.writeText(p, pgn); notify(ok and ("Saved " .. p) or ("Write failed: " .. tostring(werr))) end } },
			{ category = "Files", label = "Import PGN from File (readfile)...", keywords = "load open pgn file readfile disk", prompt = { title = "Load PGN from chess-rblx/saves/", initial = "game1.pgn", placeholder = "game1.pgn", submit = function(name) local p = sanitizeFilename(name, ".pgn"); local body, rerr = vault.fs.readText(p); if not body then notify("Read failed: " .. tostring(rerr)); return end; app.importPGN(body) end } },
			{ category = "Files", label = "Export FEN to File (writefile)...", keywords = "save fen file writefile disk", prompt = { title = "Save FEN under chess-rblx/saves/", initial = "pos1.fen", placeholder = "pos1.fen", submit = function(name) local p = sanitizeFilename(name, ".fen"); local ok, werr = vault.fs.writeText(p, Engine.toFEN(pos)); notify(ok and ("Saved " .. p) or ("Write failed: " .. tostring(werr))) end } },
			{ category = "Files", label = "Import FEN from File (readfile)...", keywords = "load open fen file readfile disk", prompt = { title = "Load FEN from chess-rblx/saves/", initial = "pos1.fen", placeholder = "pos1.fen", submit = function(name) local p = sanitizeFilename(name, ".fen"); local body, rerr = vault.fs.readText(p); if not body then notify("Read failed: " .. tostring(rerr)); return end; app.importFEN(body:gsub("^%s+", ""):gsub("%s+$", "")) end } },
			{ category = "Vault", label = "Save Current Game to Vault (writefile)", keywords = "persist save history writefile", run = function() local _, res = Engine.gameStatus(pos, repCounts); local ok = vault.recordGame({ pgn = Engine.exportPGN({ moves = historyMoves, startFEN = startFEN, result = res or "*" }), result = res or "*", preset = currentPreset, fen = Engine.toFEN(pos) }); notify(ok and ("Saved (" .. vault.backend .. ")") or "Save failed") end },
			{ category = "Vault", label = "Browse & Load Saved Games (readfile)...", keywords = "load vault history saved games readfile", placeholder = "Select saved game to load...", submenu = function()
				local list = vault.listGames()
				if #list == 0 then return { { category = "Vault", label = "(No saved games in vault yet)", run = function() notify("No saved games in vault") end } } end
				local sub = {}
				for i = #list, 1, -1 do
					local g = list[i]
					local preview = (g.pgn and g.pgn ~= "") and g.pgn:sub(1, 28) or (g.fen or ""):sub(1, 28)
					sub[#sub + 1] = {
						category = "#" .. tostring(i),
						label = string.format("%s | %s | %s", tostring(g.result or "*"), tostring(g.preset or "?"), preview),
						keywords = tostring(g.result) .. " " .. tostring(g.pgn),
						run = function() if g.pgn and g.pgn ~= "" then app.importPGN(g.pgn) elseif g.fen and g.fen ~= "" then app.importFEN(g.fen) end end,
					}
				end
				return sub
			end },
			{ category = "Variants", label = "Bobby Fischer Mode (Chess960 Randomized Back Rank)" .. lockTag, keywords = "bobby fischer chess960 random 960 castling variant", run = function() app.startBobbyFischerMode() end },
			{ category = "Relay", label = (botPrefs.onlineQueue and botPrefs.onlineQueue.active) and "Cancel Online Matchmaking Queue" or "Find Online Match (Global Queue · Standard / Fischer 960)", keywords = "online matchmaking queue find match global player 2p cloudflare", run = function() if botPrefs.onlineQueue and botPrefs.onlineQueue.active then app.cancelOnlineQueue() else app.joinOnlineQueue() end end },
			{ category = "Play", label = "Start Same-Device 2-Player Game", keywords = "local hotseat pass play two players offline", run = function() app.startLocalGame() end },
			{ category = "Relay", label = twoPlayerMode and "Switch to Bot Mode" or "Switch to 2-Player Relay Mode", keywords = "multiplayer http network 2p fairplay", run = function() app.setTwoPlayerMode(not twoPlayerMode) end },
			{ category = "Relay", label = "Configure Relay Server URL...", keywords = "http url cloudflared worker tunnel", prompt = { title = "Enter Relay URL (Cloudflare Worker or file://room)", initial = (relay.baseUrl ~= "" and relay.baseUrl or Relay.DEFAULT_URL), placeholder = Relay.DEFAULT_URL, submit = function(url) vault.setSetting("relayUrl", url); relay.configure({ baseUrl = url }); enforceRelayFairPlay(false); syncBoard(); if (relay.enabled and not botPrefs.localGame) and twoPlayerMode then startRelayPoller() end; notify((relay.enabled and not botPrefs.localGame) and ("Relay URL saved: " .. url) or "Relay URL saved (no transport)") end } },
			{ category = "Relay", label = "Set Relay Room ID...", keywords = "room code lobby id", prompt = { title = "Enter Room ID", initial = relay.roomId, placeholder = "room-42", submit = function(rm) vault.setSetting("relayRoom", rm); relay.configure({ roomId = rm }); if (relay.enabled and not botPrefs.localGame) and twoPlayerMode then startRelayPoller() end; notify("Relay Room: " .. relay.roomId) end } },
			{ category = "Relay", label = "Set Relay Player ID...", keywords = "player id name white black", prompt = { title = "Enter Player ID (white/black)", initial = relay.playerId, placeholder = "player1", submit = function(pid) vault.setSetting("relayPlayer", pid); relay.configure({ playerId = pid }); notify("Relay Player ID: " .. relay.playerId) end } },
			{ category = "Relay", label = "Use Local File Relay (writefile/readfile)", keywords = "local file relay writefile readfile same pc", run = function() local url = "file://" .. (relay.roomId or "default"); vault.setSetting("relayUrl", url); app.setTwoPlayerMode(true, { baseUrl = url }); notify("Local File Relay active (Fair Play Lock ON): " .. url) end },
			{ category = "Relay", label = "Poll Opponent Move & Chat Now", keywords = "sync fetch network chat", run = function()
				if not (relay.enabled and not botPrefs.localGame) then notify("Relay not configured") return end
				spawnTask(function()
					local mv, rerr = relay.pollMove(#historyMoves)
					if mv and mv.uci then
						local matched = Engine.matchUCI(pos, mv.uci)
						if matched then commitMove(matched); notify("Applied relay move: " .. mv.uci) end
					end
					local chats = app.pollChatNow()
					if (not mv or not mv.uci) and (#chats == 0) then
						notify(rerr and ("Relay: " .. tostring(rerr)) or "No new move or chat yet")
					end
				end)
			end },
		}

		for _, preset in ipairs(Engine.PRESETS) do
			local activeTag = (preset.id == currentPreset) and " [ACTIVE]" or ""
			cmds[#cmds + 1] = { category = "AI ELO", label = "Difficulty: " .. preset.label .. activeTag, keywords = "elo bot ai depth level strength " .. preset.id, run = function() app.setPreset(preset.id) end }
		end
		for _, tcItem in ipairs(TIME_CONTROLS) do
			cmds[#cmds + 1] = { category = "Clock", label = "Time Control: " .. tcItem.label, keywords = "clock timer blitz rapid bullet " .. tcItem.id, run = function() app.setTimeControl(tcItem.id) end }
		end
		for _, th in ipairs(Mods.listThemes()) do
			cmds[#cmds + 1] = { category = "Theme", label = "Board Theme: " .. th.name, keywords = "color skin mod " .. th.id, run = function() app.setTheme(th.id) end }
		end
		for _, wt in ipairs(Mods.listWeights()) do
			cmds[#cmds + 1] = { category = "PST Mod", label = "Eval Weights: " .. (wt.name or wt.id), keywords = "pst evaluation weights mod " .. wt.id, run = function() app.setWeights(wt.id) end }
		end
		cmds[#cmds + 1] = { category = "Window", label = (win.isFullscreen and win.isFullscreen()) and "Window: Exit Fullscreen (F11)" or "Window: Maximize Fullscreen (F11)", keywords = "fullscreen maximize resize big fit screen f11", run = function() app.toggleFullscreen() end }
		cmds[#cmds + 1] = { category = "System", label = "Unload Chess Client Cleanly", keywords = "exit quit close destroy", run = app.unload }
		return cmds
	end

	local function applyFullscreenLayout(isFull)
		local L = tabButtons._layout or {}
		if L.topNav then
			L.topNav.Size = UDim2.new(1, -24, 0, isFull and 42 or 34)
		end
		if tabStrip then
			tabStrip.Size = UDim2.new(1, isFull and -112 or -96, 1, isFull and -8 or -6)
			tabStrip.Position = UDim2.fromOffset(4, isFull and 4 or 3)
		end
		if L.guideBtn then
			L.guideBtn.Size = UDim2.fromOffset(isFull and 96 or 82, isFull and 32 or 26)
			L.guideBtn.Position = UDim2.new(1, isFull and -102 or -86, 0.5, isFull and -16 or -13)
			L.guideBtn.TextSize = isFull and 13 or 11
		end
		for _, t in ipairs(TABS) do
			local tb = tabButtons[t.id]
			if tb and tb.btn then
				tb.btn.TextSize = isFull and 13 or 11
			end
		end
		if L.leftPane then
			L.leftPane.Size = UDim2.new(isFull and 0.62 or 0.57, isFull and -16 or -14, 1, isFull and -62 or -54)
			L.leftPane.Position = UDim2.fromOffset(12, isFull and 54 or 46)
		end
		if L.evalBarBg then
			L.evalBarBg.Size = UDim2.new(0, isFull and 20 or 14, 1, -4)
		end
		if boardHolder then
			boardHolder.Size = UDim2.new(1, isFull and -28 or -20, 1, 0)
			boardHolder.Position = UDim2.fromOffset(isFull and 28 or 20, 0)
		end
		if L.rightPane then
			L.rightPane.Size = UDim2.new(isFull and 0.38 or 0.43, isFull and -12 or -14, 1, isFull and -62 or -54)
			L.rightPane.Position = UDim2.new(isFull and 0.62 or 0.57, isFull and 0 or 4, 0, isFull and 54 or 46)
		end
		statusTitle.Size = UDim2.new(1, 0, 0, isFull and 26 or 20)
		statusTitle.TextSize = isFull and 18 or 14
		metaLabel.Size = UDim2.new(1, 0, 0, isFull and 30 or 26)
		metaLabel.Position = UDim2.fromOffset(0, isFull and 26 or 20)
		metaLabel.TextSize = isFull and 13 or 11
		openingLabel.Size = UDim2.new(1, 0, 0, isFull and 20 or 17)
		openingLabel.Position = UDim2.fromOffset(0, isFull and 56 or 46)
		openingLabel.TextSize = isFull and 14 or 11
		clockCapLabel.Size = UDim2.new(1, 0, 0, isFull and 30 or 26)
		clockCapLabel.Position = UDim2.fromOffset(0, isFull and 76 or 64)
		clockCapLabel.TextSize = isFull and 13 or 10
		toastLabel.Size = UDim2.new(1, 0, 0, isFull and 28 or 22)
		toastLabel.Position = UDim2.fromOffset(0, isFull and 108 or 91)
		toastLabel.TextSize = isFull and 13 or 10
		reviewSummaryLabel.Size = UDim2.new(1, -10, 0, isFull and 40 or 34)
		reviewSummaryLabel.TextSize = isFull and 12 or 10
		evalGraphFrame.Position = UDim2.fromOffset(5, isFull and 44 or 38)
		if L.playModeRow then L.playModeRow.Size = UDim2.new(1, 0, 0, isFull and 30 or 24) end
		if L.eloRow then
			L.eloRow.Size = UDim2.new(1, 0, 0, isFull and 26 or 22)
			L.eloRow.Position = UDim2.fromOffset(0, isFull and 34 or 28)
		end
		if L.tcRow then
			L.tcRow.Size = UDim2.new(1, 0, 0, isFull and 26 or 22)
			L.tcRow.Position = UDim2.fromOffset(0, isFull and 64 or 54)
		end
		for _, b in ipairs(L.playBtns or {}) do b.TextSize = isFull and 13 or 11 end
		for _, entry in pairs(L.eloPills or {}) do entry.btn.TextSize = isFull and 12 or 10 end
		for _, entry in pairs(L.tcPills or {}) do entry.btn.TextSize = isFull and 12 or 10 end
		if botPrefs.card then
			botPrefs.card.Size = UDim2.new(1, 0, 0, isFull and 54 or 42)
			botPrefs.card.Position = UDim2.fromOffset(0, isFull and 94 or 80)
		end
		if botPrefs.avatar then
			botPrefs.avatar.Size = UDim2.fromOffset(isFull and 38 or 28, isFull and 38 or 28)
			botPrefs.avatar.Position = UDim2.fromOffset(isFull and 8 or 6, isFull and 8 or 7)
			botPrefs.avatar.TextSize = isFull and 16 or 13
		end
		if botPrefs.nameLbl then
			botPrefs.nameLbl.Size = UDim2.new(1, isFull and -200 or -180, 0, isFull and 18 or 14)
			botPrefs.nameLbl.Position = UDim2.fromOffset(isFull and 52 or 40, isFull and 4 or 3)
			botPrefs.nameLbl.TextSize = isFull and 13 or 10
		end
		if botPrefs.msgLbl then
			botPrefs.msgLbl.Size = UDim2.new(1, isFull and -58 or -46, 0, isFull and 30 or 23)
			botPrefs.msgLbl.Position = UDim2.fromOffset(isFull and 52 or 40, isFull and 22 or 17)
			botPrefs.msgLbl.TextSize = isFull and 12 or 10
		end
		if L.quickChatRow then
			L.quickChatRow.Size = UDim2.new(1, 0, 0, isFull and 28 or 22)
			L.quickChatRow.Position = UDim2.fromOffset(0, isFull and 152 or 126)
		end
		for _, qBtn in ipairs(botPrefs.quickBtns or {}) do qBtn.TextSize = isFull and 12 or 10 end
		if botPrefs.jokeBtn then botPrefs.jokeBtn.TextSize = isFull and 12 or 10 end
		if L.sayBtn then L.sayBtn.TextSize = isFull and 12 or 10 end
		if L.moveScroll then
			L.moveScroll.Position = UDim2.fromOffset(0, isFull and 186 or 152)
			L.moveScroll.Size = UDim2.new(1, 0, 1, isFull and -304 or -248)
		end
		moveText.TextSize = isFull and 14 or 11
		reviewBar.Size = UDim2.new(1, 0, 0, isFull and 30 or 24)
		reviewBar.Position = UDim2.new(0, 0, 1, isFull and -112 or -94)
		for _, ch in ipairs(reviewBar:GetChildren()) do
			if ch.ClassName == "TextButton" then ch.TextSize = isFull and 13 or 11 end
		end
		btnGrid.Size = UDim2.new(1, 0, 0, isFull and 76 or 64)
		btnGrid.Position = UDim2.new(0, 0, 1, isFull and -78 or -66)
		for _, ch in ipairs(btnGrid:GetChildren()) do
			if ch.ClassName == "TextButton" then ch.TextSize = isFull and 13 or 11 end
		end
		if L.btnLayout then
			L.btnLayout.CellSize = UDim2.new(0.238, 0, 0, isFull and 35 or 29)
		end
		refreshReviewPanel()
	end

	function app.toggleFullscreen(flag)
		if not win or not win.setFullscreen then return false end
		local nextState = (flag ~= nil) and (flag == true) or (not win.isFullscreen())
		win.setFullscreen(nextState)
		notify(nextState and "Fullscreen mode ON (click '><' or press F11 to restore)" or "Compact window restored")
		return nextState
	end

	require("src.ui.responsive").install(win, tabButtons._layout, applyFullscreenLayout, context, app)

	app.palette = PaletteUI.create(win, {
		theme = currentTheme,
		getCommands = buildCommands,
	})

	win.track(win.cmdButton.MouseButton1Click:Connect(app.palette.toggle))
	win.track(win.minimizeButton.MouseButton1Click:Connect(function()
		if app.palette and app.palette.isOpen then app.palette.close() end
	end))
	win.track(win.closeButton.MouseButton1Click:Connect(app.unload))

	local okUIS, UIS = pcall(function() return game and game:GetService("UserInputService") end)
	if okUIS and UIS and Enum and Enum.KeyCode then
		win.track(UIS.InputBegan:Connect(function(input, gameProcessed)
			if not app.alive or gameProcessed or win.isMinimized() or win.screen.Enabled == false then return end
			if app.palette and app.palette.isOpen then return end
			if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			local kc = input.KeyCode
			if kc == Enum.KeyCode.F11 then
				app.toggleFullscreen()
			elseif kc == Enum.KeyCode.Left then
				if botPrefs.activeStudy then app.stepStudy(-1) else app.stepReview(-1) end
			elseif kc == Enum.KeyCode.Right then
				if botPrefs.activeStudy then app.stepStudy(1) else app.stepReview(1) end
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
				if lessonState and lessonState.active then
					app.nextLessonStep()
				elseif puzzleState and puzzleState.active then
					app.nextPuzzle()
				else
					app.newGame()
				end
			elseif kc == Enum.KeyCode.Escape then
				if welcomeVisible then
					app.dismissWelcome(false)
				elseif coordState and coordState.active then
					app.stopCoordDrill()
				else
					boardView.clearSelection()
					boardView.clearAnnotations()
					boardView.clearPremove()
				end
			end
		end))
	end

	refreshTabStyles()
	emitCoachReaction("greeting", { ply = 1 })
	syncBoard()
	startClockLoop()
	if (not onboardingSeen) and (context.skipOnboarding ~= true) and (not twoPlayerMode) and (not analysisMode) then
		app.showWelcome()
	end
	if twoPlayerMode and (relay.enabled and not botPrefs.localGame) then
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
	if Vector2 and Vector2.new then
		container.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	container.Position = UDim2.fromScale(0.5, 0.5)
	container.BackgroundTransparency = 1
	container.Parent = parent

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.DominantAxis = Enum.DominantAxis.Height
	if Enum and Enum.AspectType and Enum.AspectType.FitWithinMaxSize then
		aspect.AspectType = Enum.AspectType.FitWithinMaxSize
	end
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

	-- Lesson / Blueprint strategic arrows overlay (ZIndex 11, separate from Hint & User arrows)
	local planArrowLayer = Instance.new("Frame")
	planArrowLayer.Name = "PlanArrowLayer"
	planArrowLayer.Size = UDim2.fromScale(1, 1)
	planArrowLayer.BackgroundTransparency = 1
	planArrowLayer.ZIndex = 11
	planArrowLayer.Parent = gridFrame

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
	local hoverSq = nil
	local legalByFrom = {}
	local currentPos = nil
	local lastMove = nil
	local activeArrow = nil
	local activeBadge = nil
	local targetSquares = {}
	local cueSquares = {}
	local planArrows = {}
	local planArrowPool = {}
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
	local dragTouch = nil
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

	local function renderPlanArrows()
		for i = 1, #planArrows do
			local a = planArrows[i]
			local c1, r1 = sqToGrid(a.from)
			local c2, r2 = sqToGrid(a.to)
			local x1, y1 = (c1 + 0.5) / 8, (r1 + 0.5) / 8
			local x2, y2 = (c2 + 0.5) / 8, (r2 + 0.5) / 8
			local dx, dy = x2 - x1, y2 - y1
			local dist = math.sqrt(dx * dx + dy * dy)
			local w = planArrowPool[i]
			if not w then
				local shaft = Instance.new("Frame")
				shaft.BorderSizePixel = 0
				shaft.BackgroundTransparency = 0.34
				shaft.ZIndex = 11
				shaft.Parent = planArrowLayer
				if Vector2 and Vector2.new then shaft.AnchorPoint = Vector2.new(0.5, 0.5) end
				local sc = Instance.new("UICorner")
				sc.CornerRadius = UDim.new(1, 0)
				sc.Parent = shaft

				local head = Instance.new("Frame")
				head.Size = UDim2.fromScale(0.038, 0.038)
				head.BorderSizePixel = 0
				head.BackgroundTransparency = 0.28
				head.ZIndex = 11
				head.Parent = planArrowLayer
				if Vector2 and Vector2.new then head.AnchorPoint = Vector2.new(0.5, 0.5) end
				local hc = Instance.new("UICorner")
				hc.CornerRadius = UDim.new(0, 3)
				hc.Parent = head

				w = { shaft = shaft, head = head }
				planArrowPool[i] = w
			end
			if dist < 0.01 then
				w.shaft.Visible = false
				w.head.Visible = false
			else
				local deg = math.deg(math.atan2(dy, dx))
				local col = Win.color3(a.color or { 240, 178, 52 })
				w.shaft.BackgroundColor3 = col
				w.head.BackgroundColor3 = col
				w.shaft.Size = UDim2.fromScale(math.max(0.02, dist - 0.03), 0.018)
				w.shaft.Position = UDim2.fromScale(x1 + dx * 0.45, y1 + dy * 0.45)
				w.shaft.Rotation = deg
				w.head.Position = UDim2.fromScale(x2 - (dx / dist) * 0.02, y2 - (dy / dist) * 0.02)
				w.head.Rotation = deg + 45
				w.shaft.Visible = true
				w.head.Visible = true
			end
		end
		for i = #planArrows + 1, #planArrowPool do
			planArrowPool[i].shaft.Visible = false
			planArrowPool[i].head.Visible = false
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
				if m.to ~= m.from then
					local list = targetMap[m.to]
					if not list then
						list = {}
						targetMap[m.to] = list
					end
					list[#list + 1] = m
				end
				if m.flag == "c" and m.rfrom ~= nil then
					local rlist = targetMap[m.rfrom]
					if not rlist then
						rlist = {}
						targetMap[m.rfrom] = rlist
					end
					rlist[#rlist + 1] = m
				end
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
			elseif cueSquares[s] then
				cell.hlOverlay.BackgroundColor3 = Win.color3(cueSquares[s])
				cell.hlOverlay.Visible = true
			else
				cell.hlOverlay.Visible = false
			end
			if cell.targetStar then
				cell.targetStar.Visible = (targetSquares[s] == true)
			end

			local p = ((dragActive and dragFrom == s) or blindfold) and 0 or b[s]
			renderPiece(cell.piece, p, theme, assetLoader)

			local tm = (not blindfold) and targetMap[s] or nil
			if tm then
				local isCapture = (b[s] ~= 0 and Engine.colorOf(b[s]) ~= currentPos.side) or (tm[1] and tm[1].flag == "e")
				local isHoveredTarget = (hoverSq == s)
				cell.dot.Visible = not isCapture
				cell.ring.Visible = isCapture
				cell.dot.Size = isHoveredTarget and UDim2.fromScale(0.38, 0.38) or UDim2.fromScale(0.28, 0.28)
				cell.dot.Position = isHoveredTarget and UDim2.fromScale(0.31, 0.31) or UDim2.fromScale(0.36, 0.36)
				cell.dot.BackgroundColor3 = Win.color3(isHoveredTarget and theme.accent or theme.legalDot)
				cell.ringStroke.Thickness = isHoveredTarget and 3.6 or 2.6
				cell.ringStroke.Color = Win.color3(theme.captureRing)
				if cell.hoverFrame then
					cell.hoverFrame.Visible = isHoveredTarget
				end
			else
				cell.dot.Visible = false
				cell.ring.Visible = false
				if cell.hoverFrame then
					cell.hoverFrame.Visible = false
				end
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
		renderPlanArrows()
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
			if list[i].to == toSq and list[i].to ~= list[i].from then
				matches[#matches + 1] = list[i]
			end
		end
		if #matches == 0 then
			for i = 1, #list do
				if list[i].flag == "c" and list[i].rfrom == toSq then
					matches[#matches + 1] = list[i]
				end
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
		-- Ignore a second finger's click while a piece is actively being dragged.
		if dragActive then return end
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

		local targetStar = Instance.new("TextLabel")
		targetStar.Name = "TargetStar"
		targetStar.Size = UDim2.fromScale(0.56, 0.56)
		targetStar.Position = UDim2.fromScale(0.22, 0.22)
		targetStar.BackgroundColor3 = Color3.fromRGB(246, 188, 52)
		targetStar.BackgroundTransparency = 0.12
		targetStar.BorderSizePixel = 0
		targetStar.Font = Enum.Font.GothamBlack
		targetStar.TextScaled = true
		targetStar.TextColor3 = Color3.fromRGB(22, 24, 30)
		targetStar.Text = "★"
		targetStar.Visible = false
		targetStar.ZIndex = 4
		targetStar.Parent = btn
		local tsc = Instance.new("UICorner")
		tsc.CornerRadius = UDim.new(1, 0)
		tsc.Parent = targetStar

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

		local hoverFrame = Instance.new("Frame")
		hoverFrame.Name = "LegalHoverFrame"
		hoverFrame.Size = UDim2.fromScale(0.94, 0.94)
		hoverFrame.Position = UDim2.fromScale(0.03, 0.03)
		hoverFrame.BackgroundTransparency = 1
		hoverFrame.Visible = false
		hoverFrame.ZIndex = 4
		hoverFrame.Parent = btn
		local hs = Instance.new("UIStroke")
		hs.Thickness = 2.2
		hs.Color = Color3.fromRGB(255, 255, 255)
		hs.Transparency = 0.28
		hs.Parent = hoverFrame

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
					-- A different finger must not take over an active drag.
					if dragTouch and input ~= dragTouch then return end
					-- Some devices emit no click after a drag. Don't swallow the next tap.
					suppressNextClick = false
					local okDrag, isPre = canControlSquare(s)
					if okDrag and input.Position then
						dragTouch = (input.UserInputType == Enum.UserInputType.Touch) and input or nil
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
		if btn.MouseEnter then
			btn.MouseEnter:Connect(function()
				if hoverSq ~= s then
					hoverSq = s
					if selectedSq ~= nil or dragActive or premoveFrom ~= nil then
						view.redraw()
					end
				end
			end)
		end
		if btn.MouseLeave then
			btn.MouseLeave:Connect(function()
				if hoverSq == s then
					hoverSq = nil
					if selectedSq ~= nil or dragActive or premoveFrom ~= nil then
						view.redraw()
					end
				end
			end)
		end

		squares[s] = {
			btn = btn,
			piece = pieceWidget,
			hlOverlay = hlOverlay,
			targetStar = targetStar,
			dot = dot,
			ring = ring,
			ringStroke = rs,
			hoverFrame = hoverFrame,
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
			if dragTouch and input ~= dragTouch then return end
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
					local col = math.floor(rx * 8)
					local row = math.floor(ry * 8)
					local nextHover = gridToSq(col, row)
					if nextHover ~= hoverSq then
						hoverSq = nextHover
						view.redraw()
					end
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
			if dragTouch and input ~= dragTouch then return end
			local fromSq = dragFrom
			local isPre = dragIsPremove
			local wasDragging = dragActive
			dragFrom = nil
			dragTouch = nil
			dragIsPremove = false
			dragActive = false
			dragOverlay.Visible = false
			hoverSq = nil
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
		dragTouch = nil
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

	function view.clearSelection()
		selectedSq = nil
		premoveFrom = nil
		dragFrom = nil
		dragTouch = nil
		dragActive = false
		dragOverlay.Visible = false
		hoverSq = nil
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

	function view.setTargets(sqList)
		targetSquares = {}
		if type(sqList) == "table" then
			for _, sqVal in ipairs(sqList) do
				local sIdx = (type(sqVal) == "string") and Engine.parseSquare(sqVal) or sqVal
				if sIdx ~= nil and sIdx >= 0 and sIdx <= 63 then
					targetSquares[sIdx] = true
				end
			end
		end
		view.redraw()
	end

	function view.clearTargets()
		targetSquares = {}
		view.redraw()
	end

	function view.setCueSquares(sqList, color)
		cueSquares = {}
		local c = color or { 242, 184, 62 }
		if type(sqList) == "table" then
			for _, sqVal in ipairs(sqList) do
				local sIdx = (type(sqVal) == "string") and Engine.parseSquare(sqVal) or sqVal
				if sIdx ~= nil and sIdx >= 0 and sIdx <= 63 then
					cueSquares[sIdx] = c
				end
			end
		end
		view.redraw()
	end

	function view.clearCueSquares()
		cueSquares = {}
		view.redraw()
	end

	function view.setPlanArrows(list)
		planArrows = {}
		if type(list) == "table" then
			for _, item in ipairs(list) do
				if type(item) == "string" and #item >= 4 then
					local f = Engine.parseSquare(item:sub(1, 2))
					local t = Engine.parseSquare(item:sub(3, 4))
					if f and t then
						planArrows[#planArrows + 1] = { from = f, to = t }
					end
				elseif type(item) == "table" and item.from ~= nil and item.to ~= nil then
					planArrows[#planArrows + 1] = item
				end
			end
		end
		renderPlanArrows()
	end

	function view.clearPlanArrows()
		planArrows = {}
		renderPlanArrows()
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
	modal.Size = UDim2.new(0.92, 0, 0.90, 0)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.BackgroundColor3 = Win.color3(theme.panelBg)
	modal.BorderSizePixel = 0
	modal.ZIndex = 41
	modal.Parent = backdrop
	local modalLimit = Instance.new("UISizeConstraint")
	modalLimit.MaxSize = Vector2.new(700, 340)
	modalLimit.Parent = modal

	local modalCorner = Instance.new("UICorner")
	modalCorner.CornerRadius = UDim.new(0, 10)
	modalCorner.Parent = modal
	local modalStroke = Instance.new("UIStroke")
	modalStroke.Color = Win.color3(theme.accent)
	modalStroke.Thickness = 1.5
	modalStroke.Parent = modal

	local searchBox = Instance.new("TextBox")
	searchBox.Name = "QueryInput"
	searchBox.Size = UDim2.new(1, -64, 0, 36)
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

	local closeButton = Instance.new("TextButton")
	closeButton.Name = "PaletteClose"
	closeButton.Size = UDim2.fromOffset(36, 36)
	closeButton.Position = UDim2.new(1, -48, 0, 12)
	closeButton.BackgroundColor3 = Win.color3(theme.surfaceBg)
	closeButton.BorderSizePixel = 0
	closeButton.Font = Enum.Font.GothamBold
	closeButton.TextSize = 16
	closeButton.TextColor3 = Win.color3(theme.text)
	closeButton.Text = "X"
	closeButton.ZIndex = 42
	closeButton.Parent = modal
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 6)
	closeCorner.Parent = closeButton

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
		pcall(function() searchBox:ReleaseFocus() end)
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
		closeButton.BackgroundColor3 = Win.color3(theme.surfaceBg)
		closeButton.TextColor3 = Win.color3(theme.text)
		hintLabel.TextColor3 = Win.color3(theme.mutedText)
		if palette.isOpen then renderList() end
	end

	window.track(backdrop.MouseButton1Click:Connect(close))
	window.track(closeButton.MouseButton1Click:Connect(close))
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
			if not window.alive or window.isMinimized() or window.screen.Enabled == false then return end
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
-- src.ui.responsive
-- ==========================================================================
__CHESS_MODULES["src.ui.responsive"] = function(require)
--!optimize 2
-- Responsive touch layout and compact startup. Desktop layout remains unchanged.
local M = {}

function M.install(win, layout, applyFullscreenLayout, context, app)
	local ok, input = pcall(function() return game and game:GetService("UserInputService") end)
	if not ok or not input or not input.TouchEnabled then
		win.onFullscreenChanged(applyFullscreenLayout)
		return
	end

	-- Keep text inside its own control; small touch windows have narrower labels.
	local function constrainText(node)
		if node.ClassName == "TextLabel" or node.ClassName == "TextButton" or node.ClassName == "TextBox" then
			node.ClipsDescendants = true
			if not node.TextWrapped and Enum.TextTruncate then node.TextTruncate = Enum.TextTruncate.AtEnd end
		end
	end
	local function constrainTree(node)
		constrainText(node)
		for _, child in ipairs(node:GetChildren()) do constrainTree(child) end
	end
	constrainTree(win.body)
	if win.body.DescendantAdded then win.track(win.body.DescendantAdded:Connect(constrainText)) end
	local function fitButton(button)
		button.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MinTextSize = 8
		limit.MaxTextSize = 11
		limit.Parent = button
	end
	for _, button in ipairs(layout.playBtns or {}) do fitButton(button) end
	for _, entry in pairs(layout.eloPills or {}) do fitButton(entry.btn) end
	for _, entry in pairs(layout.tcPills or {}) do fitButton(entry.btn) end

	local viewport = Instance.new("ScrollingFrame")
	viewport.Name = "MobileSidebarViewport"
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.ScrollBarThickness = 5
	viewport.CanvasSize = UDim2.fromOffset(0, 620)
	viewport.Visible = false
	viewport.Parent = win.body


	local function responsive()
		if not app.alive then return end
		local size = win.root.AbsoluteSize
		if not size or size.X <= 0 or size.Y <= 0 then return end
		local portrait = size.Y > size.X
		local full = win.isFullscreen()
		applyFullscreenLayout(full)
		if layout.layoutTraining then layout.layoutTraining(true) end
		viewport.Visible = true
		if layout.rightPane.Parent ~= viewport then layout.rightPane.Parent = viewport end
		if portrait then
			local top = full and 54 or 46
			viewport.Position = UDim2.new(0, 12, 0.48, 0)
			viewport.Size = UDim2.new(1, -24, 0.52, -12)
			layout.leftPane.Position = UDim2.fromOffset(12, top)
			layout.leftPane.Size = UDim2.new(1, -24, 0.48, -(top + 6))
		else
			-- Landscape phones can be short: scroll the sidebar rather than clipping controls.
			viewport.Position = layout.rightPane.Position
			viewport.Size = layout.rightPane.Size
		end
		layout.rightPane.Position = UDim2.fromOffset(0, 0)
		layout.rightPane.Size = UDim2.new(1, -6, 0, 620)
	end

	win.onFullscreenChanged(function(isFull)
		applyFullscreenLayout(isFull)
		responsive()
	end)
	win.track(win.root:GetPropertyChangedSignal("AbsoluteSize"):Connect(responsive))

	-- AbsoluteSize can initially be zero while the ScreenGui is being parented.
	local checkedInitialSize = false
	local function initialFit()
		if checkedInitialSize or not app.alive then return end
		local size = win.screen.AbsoluteSize
		if not size or size.X <= 0 or size.Y <= 0 then return end
		checkedInitialSize = true
		if size.X < (context.width or 900) or size.Y < (context.height or 600) then
			if context.autoFullscreenTouch == true then
				win.setFullscreen(true)
			elseif context.autoFitTouch ~= false then
				-- A centered floating window keeps the game visible around it.
				win.root.Size = UDim2.fromScale(0.88, 0.76)
				win.root.Position = UDim2.fromScale(0.06, 0.12)
			end
		end
	end
	win.track(win.screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(initialFit))
	initialFit()
	responsive()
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
local clamp = math.clamp or function(value, lo, hi)
	return math.max(lo, math.min(value, hi))
end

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

	-- Minimize to a separate on-screen launcher, not an off-screen title bar.
	local launcher = Instance.new("TextButton")
	launcher.Name = "ChessLauncher"
	launcher.Size = UDim2.fromOffset(48, 48)
	launcher.Position = UDim2.new(0, 12, 0.5, -24)
	launcher.BackgroundColor3 = M.color3(theme.accent)
	launcher.BorderSizePixel = 0
	launcher.Font = Enum.Font.GothamBold
	launcher.TextSize = 22
	launcher.TextColor3 = M.color3(theme.text)
	launcher.Text = "C"
	launcher.Visible = false
	launcher.ZIndex = 50
	launcher.Parent = screen
	local launcherCorner = Instance.new("UICorner")
	launcherCorner.CornerRadius = UDim.new(1, 0)
	launcherCorner.Parent = launcher
	local launcherStroke = Instance.new("UIStroke")
	launcherStroke.Color = M.color3(theme.border)
	launcherStroke.Thickness = 1
	launcherStroke.Parent = launcher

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
	titleLabel.Size = UDim2.new(1, -244, 1, 0)
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 14
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextColor3 = M.color3(theme.text)
	titleLabel.Text = title
	titleLabel.Parent = header

	local cmdBtn = Instance.new("TextButton")
	cmdBtn.Name = "PaletteButton"
	cmdBtn.Size = UDim2.fromOffset(122, 24)
	cmdBtn.Position = UDim2.new(1, -226, 0.5, -12)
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

	local fullBtn = Instance.new("TextButton")
	fullBtn.Name = "Fullscreen"
	fullBtn.Size = UDim2.fromOffset(26, 24)
	fullBtn.Position = UDim2.new(1, -96, 0.5, -12)
	fullBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
	fullBtn.BorderSizePixel = 0
	fullBtn.Font = Enum.Font.GothamBold
	fullBtn.TextSize = 11
	fullBtn.TextColor3 = M.color3(theme.text)
	fullBtn.Text = "[]"
	fullBtn.Parent = header
	local fullCorner = Instance.new("UICorner")
	fullCorner.CornerRadius = UDim.new(0, 6)
	fullCorner.Parent = fullBtn
	local fullStroke = Instance.new("UIStroke")
	fullStroke.Color = M.color3(theme.border)
	fullStroke.Thickness = 1
	fullStroke.Parent = fullBtn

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

	if UIS and UIS.TouchEnabled then
		-- Bigger header controls are easier to tap without hiding the title.
		titleLabel.Size = UDim2.new(1, -210, 1, 0)
		cmdBtn.Size = UDim2.fromOffset(84, 30)
		cmdBtn.Position = UDim2.new(1, -202, 0.5, -15)
		cmdBtn.Text = "Commands"
		fullBtn.Size = UDim2.fromOffset(34, 30)
		fullBtn.Position = UDim2.new(1, -114, 0.5, -15)
		minBtn.Size = UDim2.fromOffset(34, 30)
		minBtn.Position = UDim2.new(1, -76, 0.5, -15)
		closeBtn.Size = UDim2.fromOffset(34, 30)
		closeBtn.Position = UDim2.new(1, -38, 0.5, -15)
		titleLabel.ClipsDescendants = true
		if Enum.TextTruncate then titleLabel.TextTruncate = Enum.TextTruncate.AtEnd end
	end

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
	if UIS and UIS.TouchEnabled then
		grip.Size = UDim2.fromOffset(30, 30)
		grip.Position = UDim2.new(1, -30, 1, -30)
	end

	-- Drag & Resize interaction
	local dragging, resizing = false, false
	local activeTouch = nil
	local dragStartMouse, dragStartPos, dragStartSize
	local minimized = false
	local fullscreen = false
	local savedBounds = { size = root.Size, pos = root.Position }
	local fullscreenCallbacks = {}
	local launcherInput, launcherStart, launcherOrigin
	local launcherDragging, launcherMoved = false, false
	local launcherX, launcherY

	local function clampLauncher()
		if launcherX == nil then return end
		local view = screen.AbsoluteSize
		if not view or view.X <= 0 or view.Y <= 0 then return end
		launcherX = clamp(launcherX, 0, math.max(0, view.X - 48))
		launcherY = clamp(launcherY, 0, math.max(0, view.Y - 48))
		launcher.Position = UDim2.fromOffset(launcherX, launcherY)
	end
	track(screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(clampLauncher))

	local function clampPosition(x, y, w, h)
		local viewSize = screen.AbsoluteSize
		if viewSize.X <= 0 or viewSize.Y <= 0 then return x, y end
		-- Keep the header and its controls reachable on small touch screens.
		local maxX = math.max(0, viewSize.X - w)
		local maxY = math.max(0, viewSize.Y - h)
		return clamp(x, 0, maxX), clamp(y, 0, maxY)
	end

	if UIS then
		track(launcher.InputBegan:Connect(function(input)
			if not minimized or launcherDragging or not input.Position then return end
			if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			launcherInput = input
			launcherDragging, launcherMoved = true, false
			launcherStart = Vector2.new(input.Position.X, input.Position.Y)
			launcherOrigin = Vector2.new(launcher.AbsolutePosition.X, launcher.AbsolutePosition.Y)
		end))
		track(UIS.InputChanged:Connect(function(input)
			if not launcherDragging or not input.Position then return end
			if launcherInput.UserInputType == Enum.UserInputType.Touch then
				if input ~= launcherInput then return end
			elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
			local delta = Vector2.new(input.Position.X, input.Position.Y) - launcherStart
			if not launcherMoved and delta.X * delta.X + delta.Y * delta.Y < 36 then return end
			launcherMoved = true
			launcherX, launcherY = launcherOrigin.X + delta.X, launcherOrigin.Y + delta.Y
			clampLauncher()
		end))
		track(UIS.InputEnded:Connect(function(input)
			if not launcherDragging then return end
			if input ~= launcherInput then return end
			launcherDragging, launcherInput = false, nil
		end))
		track(header.InputBegan:Connect(function(input)
			if fullscreen or dragging or resizing then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				activeTouch = (input.UserInputType == Enum.UserInputType.Touch) and input or nil
				dragging = true
				dragStartMouse = Vector2.new(input.Position.X, input.Position.Y)
				dragStartPos = Vector2.new(root.AbsolutePosition.X, root.AbsolutePosition.Y)
			end
		end))

		track(grip.InputBegan:Connect(function(input)
			if minimized or fullscreen or dragging or resizing then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				activeTouch = (input.UserInputType == Enum.UserInputType.Touch) and input or nil
				resizing = true
				dragStartMouse = Vector2.new(input.Position.X, input.Position.Y)
				dragStartSize = Vector2.new(root.AbsoluteSize.X, root.AbsoluteSize.Y)
			end
		end))

		track(UIS.InputChanged:Connect(function(input)
			if fullscreen or (not dragging and not resizing) then return end
			if activeTouch and input ~= activeTouch then return end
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
				if view.X <= 0 or view.Y <= 0 then return end
				local origin = root.AbsolutePosition
				local maxW = math.max(1, view.X - math.max(0, origin.X) - 8)
				local maxH = math.max(1, view.Y - math.max(0, origin.Y) - 8)
				local nw = clamp(dragStartSize.X + delta.X, math.min(minW, maxW), maxW)
				local nh = clamp(dragStartSize.Y + delta.Y, math.min(minH, maxH), maxH)
				root.Size = UDim2.fromOffset(nw, nh)
			end
		end))

		track(UIS.InputEnded:Connect(function(input)
			if activeTouch and input ~= activeTouch then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				activeTouch = nil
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
		fullscreenButton = fullBtn,
		minimizeButton = minBtn,
		launcherButton = launcher,
		closeButton = closeBtn,
		alive = true,
	}

	function win.isFullscreen()
		return fullscreen
	end

	function win.setFullscreen(flag)
		local target = (flag == true)
		if target == fullscreen then
			return fullscreen
		end
		fullscreen = target
		if fullscreen then
			savedBounds = { size = root.Size, pos = root.Position }
			dragging = false
			resizing = false
			activeTouch = nil
			root.Position = UDim2.fromOffset(0, 0)
			root.Size = UDim2.fromScale(1, 1)
			rootCorner.CornerRadius = UDim.new(0, 0)
			grip.Visible = false
			fullBtn.Text = "><"
		else
			local restore = savedBounds or {}
			root.Size = restore.size or UDim2.fromOffset(width, height)
			root.Position = restore.pos or (opts.position or UDim2.new(0.5, -math.floor(width / 2), 0.5, -math.floor(height / 2)))
			rootCorner.CornerRadius = UDim.new(0, 10)
			grip.Visible = not minimized
			fullBtn.Text = "[]"
		end
		for i = 1, #fullscreenCallbacks do
			pcall(fullscreenCallbacks[i], fullscreen)
		end
		return fullscreen
	end

	function win.toggleFullscreen()
		return win.setFullscreen(not fullscreen)
	end

	function win.onFullscreenChanged(fn)
		if type(fn) == "function" then
			fullscreenCallbacks[#fullscreenCallbacks + 1] = fn
		end
	end

	track(fullBtn.MouseButton1Click:Connect(function()
		win.toggleFullscreen()
	end))

	function win.isMinimized()
		return minimized
	end

	function win.setMinimized(flag)
		minimized = (flag == true)
		dragging, resizing, activeTouch = false, false, nil
		root.Visible = not minimized
		launcher.Visible = minimized
		launcherDragging, launcherInput = false, nil
		if minimized then launcherMoved = false; clampLauncher() end
		return minimized
	end

	track(minBtn.MouseButton1Click:Connect(function()
		win.setMinimized(true)
	end))
	track(launcher.MouseButton1Click:Connect(function()
		if launcherMoved then launcherMoved = false; return end
		win.setMinimized(false)
	end))

	function win.setTitle(text)
		titleLabel.Text = text
	end

	function win.setVisible(visible)
		screen.Enabled = visible
		if visible then win.setMinimized(false) end
	end

	function win.toggle()
		if minimized and screen.Enabled ~= false then
			win.setMinimized(false)
			return true
		end
		screen.Enabled = not screen.Enabled
		if screen.Enabled then win.setMinimized(false) end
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
		fullBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
		fullBtn.TextColor3 = M.color3(theme.text)
		fullStroke.Color = M.color3(theme.border)
		minBtn.BackgroundColor3 = M.color3(theme.surfaceBg)
		minBtn.TextColor3 = M.color3(theme.text)
		launcher.BackgroundColor3 = M.color3(theme.accent)
		launcher.TextColor3 = M.color3(theme.text)
		launcherStroke.Color = M.color3(theme.border)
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
	sdk.Lessons = Engine.Lessons
	sdk.Repertoire = Engine.Repertoire
	sdk.Bots = Engine.Bots
	sdk.Coaches = Engine.Coaches
	sdk.Profile = Engine.Profile
	sdk.Variants = Engine.Variants
	sdk.Explorer = Engine.Explorer
	sdk.Studies = Engine.Studies
	sdk.Gauntlet = Engine.Gauntlet
	sdk.ListOpenings = Engine.listOpenings

	function sdk.GetProfile()
		if app and app.getProfile then return app.getProfile() end
		local p = Engine.Profile.normalize(vault.getSetting("playerProfile", Engine.Profile.defaultData()))
		local u, tot = Engine.Profile.unlockedCount(p)
		local dp, dk = Engine.Profile.pickDailyPuzzle(Engine.Puzzles.list())
		return {
			profile = p,
			title = Engine.Profile.getTitle(p.elo),
			dailyPuzzle = dp,
			dailyKey = dk,
			unlockedCount = u,
			totalAchievements = tot,
		}
	end

	function sdk.StartDailyPuzzle()
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.startDailyPuzzle then return app.startDailyPuzzle() end
		return false, "no-ui"
	end

	function sdk.StartVariant(variantId, seed)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.startVariant then return app.startVariant(variantId, seed) end
		return true, Engine.Variants.createState(variantId, seed)
	end

	function sdk.ToggleThreatScanner(flag)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.toggleThreatScanner then return app.toggleThreatScanner(flag) end
		return false, "no-ui"
	end

	function sdk.ExploreOpenings(fenOrPos, limit)
		if sdk.IsRelayLocked() then return {}, "fair-play-lock" end
		if type(fenOrPos) == "string" then
			local pos = assert(Engine.fromFEN(fenOrPos))
			return Engine.Explorer.explore(pos, limit)
		elseif type(fenOrPos) == "table" and fenOrPos.board then
			return Engine.Explorer.explore(fenOrPos, limit)
		elseif app and app.exploreOpenings then
			return app.exploreOpenings(type(fenOrPos) == "number" and fenOrPos or limit)
		end
		return Engine.Explorer.explore(Engine.initialPosition(), limit)
	end

	function sdk.SetCoach(coachIdOrIdx)
		if app and app.setCoach then return app.setCoach(coachIdOrIdx) end
		local c = Engine.Coaches.get(coachIdOrIdx)
		vault.setSetting("coachId", c.id)
		return c
	end

	function sdk.SetCoachName(customName)
		if app and app.setCoachName then return app.setCoachName(customName) end
		return false
	end

	function sdk.GetCoachChat()
		if app and app.getState then
			local st = app.getState()
			return st.coach
		end
		return nil
	end

	function sdk.AskCoach(questionText)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.askCoach then return app.askCoach(questionText) end
		return false, "no-ui"
	end

	function sdk.ChallengeCoach(coachIdOrIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.challengeCoach then return app.challengeCoach(coachIdOrIdx) end
		return false, "no-ui"
	end

	function sdk.GetCareerStats()
		if app and app.getCareerStats then return app.getCareerStats() end
		return vault.getCareerSummary()
	end

	function sdk.SetBot(botIdOrIdx)
		if app and app.setBot then return app.setBot(botIdOrIdx) end
		local b = Engine.Bots.get(botIdOrIdx)
		vault.setSetting("botId", b.id)
		vault.setSetting("preset", b.preset)
		return b
	end

	function sdk.SetBotName(customName)
		if app and app.setBotName then return app.setBotName(customName) end
		return false
	end

	function sdk.GetBotChat()
		if app and app.getState then
			local st = app.getState()
			return st.bot
		end
		return nil
	end

	function sdk.ToggleBotChat(flag)
		if app and app.toggleBotChat then return app.toggleBotChat(flag) end
		local nextMuted = (flag ~= nil) and (flag == true) or (not vault.getSetting("botChatMuted", false))
		vault.setSetting("botChatMuted", nextMuted)
		return not nextMuted
	end

	function sdk.SendChat(text, quickId)
		if app and app.sendChat then return app.sendChat(text, quickId) end
		if relay and relay.enabled then return relay.sendChat(text, { quickId = quickId }) end
		return false, "no-ui-or-relay"
	end

	function sdk.PollChat()
		if app and app.pollChatNow then return app.pollChatNow() end
		if relay and relay.enabled then return relay.pollChat() end
		return {}
	end

	function sdk.GetChatHistory()
		if app and app.getChatHistory then return app.getChatHistory() end
		return {}
	end

	function sdk.ShowWelcome()
		if app then app.showWelcome(); return true end
		return false
	end

	function sdk.SetTab(tabId)
		if app then return app.setTab(tabId) end
		return false
	end

	function sdk.StartLesson(idOrIdx, stepIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startLesson(idOrIdx, stepIdx) end
		return false, "no-ui"
	end

	function sdk.StartOpeningCourse(idOrIdx, mode, lineId)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startOpeningCourse(idOrIdx, mode, lineId) end
		return false, "no-ui"
	end

	function sdk.StartNextDueOpening()
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startNextDueOpening() end
		return false, "no-ui"
	end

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

	function sdk.EnterBoardEditor(fromCurrent)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.enterBoardEditor(fromCurrent) end
		return false, "no-ui"
	end

	function sdk.ExitBoardEditor(applyToGame)
		if app then return app.exitBoardEditor(applyToGame) end
		return false, "no-ui"
	end

	function sdk.EditorPlacePiece(sqOrName, pieceCode)
		if app then return app.editorPlacePiece(sqOrName, pieceCode) end
		return false
	end

	function sdk.StartStudy(idOrIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startStudy(idOrIdx) end
		return false, "no-ui"
	end

	function sdk.StepStudy(delta)
		if app then return app.stepStudy(delta) end
		return false
	end

	function sdk.SaveStudyChapter(title)
		if app then return app.saveStudyChapter(title) end
		return nil
	end

	function sdk.StartGauntletMatch(stageIdx)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.startGauntletMatch(stageIdx) end
		return false, "no-ui"
	end

	function sdk.GetGauntletStatus()
		if app then return app.getGauntletStatus() end
		local st = Engine.Gauntlet.normalize(vault.getSetting("gauntletProgress", nil))
		return Engine.Gauntlet.summary(st), st
	end

	function sdk.ToggleBlunderGuard(flag)
		if sdk.IsRelayLocked() then return false end
		if app then return app.toggleBlunderGuard(flag) end
		local cur = vault.getSetting("blunderGuard", false) == true
		local nxt = (flag ~= nil) and (flag == true) or (not cur)
		vault.setSetting("blunderGuard", nxt)
		return nxt
	end

	function sdk.GetPositionalReport(fenOrPos)
		if sdk.IsRelayLocked() then return nil, "fair-play-lock" end
		if app and not fenOrPos then return app.getPositionalReport() end
		local p = (type(fenOrPos) == "string") and assert(Engine.fromFEN(fenOrPos)) or (fenOrPos or Engine.initialPosition())
		return Engine.Explorer.positionalReport(p)
	end

	function sdk.PickAdaptivePuzzle(themeFilter)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app then return app.pickAdaptivePuzzle(themeFilter) end
		return false, "no-ui"
	end

	function sdk.GetThemeStats()
		if app then return app.getThemeStats() end
		return Engine.Trainer.summarizeThemeStats(vault.getSetting("puzzleThemeStats", {}))
	end

	function sdk.EndgameCoach(fenOrPos)
		if sdk.IsRelayLocked() then return nil, "fair-play-lock" end
		if app and not fenOrPos then return app.endgameCoach() end
		local p = (type(fenOrPos) == "string") and assert(Engine.fromFEN(fenOrPos)) or (fenOrPos or Engine.initialPosition())
		return Engine.Trainer.endgameCoachAdvice(Engine, p, nil)
	end

	function sdk.ExportAnnotatedPGN(moves, startFEN, reviewData, result)
		if app and not moves then return app.exportAnnotatedPGN() end
		return Engine.Trainer.exportAnnotatedPGN(Engine, moves or {}, startFEN, reviewData, result or "*")
	end

	function sdk.ToggleFullscreen(flag)
		if app and app.toggleFullscreen then return app.toggleFullscreen(flag) end
		return false
	end

	function sdk.Rematch(swapColors)
		if sdk.IsRelayLocked() then return false, "fair-play-lock" end
		if app and app.rematch then return app.rematch(swapColors) end
		return false, "no-ui"
	end

	function sdk.CycleBot(delta)
		if app and app.cycleBot then return app.cycleBot(delta) end
		return nil
	end

	function sdk.CycleCoach(delta)
		if app and app.cycleCoach then return app.cycleCoach(delta) end
		return nil
	end

	function sdk.TellJoke()
		if app and app.tellJoke then return app.tellJoke() end
		return nil, nil
	end

	function sdk.StartBobbyFischerMode(seed)
		if app and app.startBobbyFischerMode then return app.startBobbyFischerMode(seed) end
		return false
	end

	function sdk.JoinOnlineQueue(opts)
		if app and app.joinOnlineQueue then return app.joinOnlineQueue(opts) end
		return false
	end

	function sdk.CancelOnlineQueue()
		if app and app.cancelOnlineQueue then return app.cancelOnlineQueue() end
		return false
	end

	function sdk.PollOnlineQueueOnce()
		if app and app.pollOnlineQueueOnce then return app.pollOnlineQueueOnce() end
		return nil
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
