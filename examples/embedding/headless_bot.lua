--!optimize 2
-- examples/embedding/headless_bot.lua
-- Example standalone headless engine embedding (works in Roblox ServerScript,
-- standalone Luau, or LuaJIT/Lua CLI without mounting any ScreenGui).
package.path = "./?.lua;./?/init.lua;" .. package.path

local Boot = require("init")

local sdk = Boot.boot({
	headless = true,
	preset = "strong",
	weights = "aggressive",
})

local Engine = sdk.Engine
local pos = Engine.initialPosition()

-- Play 4 half-moves interactively via engine API
for ply = 1, 4 do
	local move, score, nodes, depth = sdk.Search(pos, {
		preset = "casual",
		weights = sdk.Mods.getWeights("aggressive"),
		yieldEvery = 2500,
	})
	if not move then break end
	local san = Engine.toSAN(pos, move)
	Engine.make(pos, move)
	print(string.format("Ply %d: %s (score=%+d, depth=%d, nodes=%d)", ply, san, score, depth, nodes))
end

print("FEN:", Engine.toFEN(pos))
sdk.Unload()
