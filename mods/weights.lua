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
