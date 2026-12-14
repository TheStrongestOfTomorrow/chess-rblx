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

-- Tal Chaos: sacrifices pawns gladly for king-attack activity and dynamic knights/queens.
local talChaos = cloneTable(EV.DEFAULT)
talChaos.id = "tal_chaos"
talChaos.name = "Tal Chaos (King Attack)"
talChaos.values[P_PAWN] = 90
talChaos.values[P_KNIGHT] = 345
talChaos.values[P_BISHOP] = 340
talChaos.values[P_QUEEN] = 955
talChaos.doubledPawn = 8
talChaos.isolatedPawn = 6
talChaos.bishopPair = 36

-- Petrosian Iron Fortress: hyper-solid pawn structure, ultra-safe king, and exchange-loving defense.
local petrosian = cloneTable(EV.DEFAULT)
petrosian.id = "petrosian_fortress"
petrosian.name = "Petrosian Fortress"
petrosian.values[P_PAWN] = 108
petrosian.values[P_ROOK] = 520
petrosian.doubledPawn = 36
petrosian.isolatedPawn = 30
petrosian.bishopPair = 42

-- Morphy Romantic: rewards central dominance, rapid minor-piece development & open initiative.
local romantic = cloneTable(EV.DEFAULT)
romantic.id = "morphy_romantic"
romantic.name = "Morphy Romantic"
romantic.values[P_PAWN] = 92
romantic.values[P_KNIGHT] = 342
romantic.values[P_BISHOP] = 346
romantic.values[P_QUEEN] = 945
romantic.doubledPawn = 10
romantic.isolatedPawn = 8
romantic.bishopPair = 44

-- Iron Endgame: treasures pawns, Rooks, and deep King centralization.
local ironEndgame = cloneTable(EV.DEFAULT)
ironEndgame.id = "iron_endgame"
ironEndgame.name = "Iron Endgame"
ironEndgame.values[P_PAWN] = 122
ironEndgame.values[P_ROOK] = 532
ironEndgame.doubledPawn = 32
ironEndgame.isolatedPawn = 28
ironEndgame.bishopPair = 34
ironEndgame.pst[P_KING] = endgame.pst[P_KING]

return {
	EV.DEFAULT,
	aggressive,
	positional,
	endgame,
	talChaos,
	petrosian,
	romantic,
	ironEndgame,
}
