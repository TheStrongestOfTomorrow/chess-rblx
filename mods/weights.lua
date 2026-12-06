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
