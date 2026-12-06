--!optimize 2
-- tools/eval_features.lua
-- Extracts exact 475-dim sparse features matching src/core/evaluate.lua 1:1,
-- dumps baseline weights, and cleanly patches src/core/evaluate.lua from
-- Stockfish-trained JSON weights.
--
-- Usage:
--   luajit tools/eval_features.lua --dump-baseline
--   luajit tools/eval_features.lua --extract < fens.tsv
--   luajit tools/eval_features.lua --patch-evaluate trained_eval.json
package.path = "./?.lua;./?/init.lua;" .. package.path

local Engine = require("src.core.engine")
local Storage = require("src.storage.storage")

local args = arg or {}
local mode = args[1] or "--help"

local function format1DArray(name, arr, perLine, indent)
	indent = indent or "\t"
	local out = {}
	if name then
		out[#out + 1] = string.format("local %s = {", name)
	else
		out[#out + 1] = "{"
	end
	if perLine == #arr then
		local parts = {}
		for i = 1, #arr do parts[#parts + 1] = tostring(arr[i]) end
		out[#out + 1] = indent .. table.concat(parts, ", ")
	else
		for i = 1, #arr, perLine do
			local row = {}
			for j = i, math.min(i + perLine - 1, #arr) do
				row[#row + 1] = string.format("%3d", arr[j])
			end
			out[#out + 1] = indent .. table.concat(row, ",") .. ","
		end
	end
	out[#out + 1] = "}"
	return table.concat(out, "\n")
end

if mode == "--dump-baseline" then
	local vec = Engine.packWeights(Engine.DEFAULT_WEIGHTS)
	io.write(Storage.encodeJSON({
		id = Engine.DEFAULT_WEIGHTS.id,
		name = Engine.DEFAULT_WEIGHTS.name,
		dim = #vec,
		vec = vec,
	}) .. "\n")
elseif mode == "--extract" then
	while true do
		local line = io.read("*l")
		if not line then break end
		line = line:gsub("\r$", "")
		if line ~= "" then
			local fen, label = line:match("^([^\t]+)\t(.+)$")
			if not fen then fen = line end
			local pos = Engine.fromFEN(fen)
			if pos then
				local sparse = Engine.extractFeatures(pos)
				local items = {}
				for idx, val in pairs(sparse) do
					if math.abs(val) > 1e-9 then
						items[#items + 1] = string.format("%d:%.4g", idx, val)
					end
				end
				table.sort(items)
				if label then
					io.write(label .. "\t" .. table.concat(items, ",") .. "\n")
				else
					io.write(table.concat(items, ",") .. "\n")
				end
			end
		end
	end
elseif mode == "--patch-evaluate" then
	local jsonPath = assert(args[2], "Provide trained weights JSON path")
	local fh = assert(io.open(jsonPath, "rb"))
	local raw = fh:read("*a")
	fh:close()
	local data = assert(Storage.decodeJSON(raw))
	local vec = data.vec or data
	local W = Engine.unpackWeights(vec, "balanced", "Balanced Standard (Stockfish-Tuned)")

	local ef = assert(io.open("src/core/evaluate.lua", "rb"))
	local src = ef:read("*a")
	ef:close()

	local function replaceBlock(pattern, repl)
		local n
		src, n = src:gsub(pattern, repl, 1)
		assert(n == 1, "Failed to replace block matching " .. pattern)
	end

	replaceBlock("local VALUE = %b{}", string.format([[local VALUE = {
	[P_PAWN] = %d,
	[P_KNIGHT] = %d,
	[P_BISHOP] = %d,
	[P_ROOK] = %d,
	[P_QUEEN] = %d,
	[P_KING] = 0,
}]], W.values[1], W.values[2], W.values[3], W.values[4], W.values[5]))

	local pstNames = { "PST_PAWN", "PST_KNIGHT", "PST_BISHOP", "PST_ROOK", "PST_QUEEN", "PST_KING" }
	for t = 1, 6 do
		replaceBlock("local " .. pstNames[t] .. " = %b{}", format1DArray(pstNames[t], W.pst[t], 8))
	end
	replaceBlock("local PST_KING_EG = %b{}", format1DArray("PST_KING_EG", W.kingEndgamePst, 8))
	replaceBlock("local PASSED_PAWN = %b{}", string.format("local PASSED_PAWN = { %s }", table.concat(W.passedPawn, ", ")))

	local scalarFields = {
		"doubledPawn", "isolatedPawn", "bishopPair",
		"rookOpenFile", "rookSemiOpen", "rookSeventh",
		"knightOutpost", "kingShield",
		"mobilityKnight", "mobilityBishop", "mobilityRook", "mobilityQueen",
		"devPenalty", "tempo",
	}
	for _, field in ipairs(scalarFields) do
		replaceBlock("(" .. field .. "%s*=%s*)%-?%d+", "%1" .. tostring(W[field]))
	end

	local wf = assert(io.open("src/core/evaluate.lua", "wb"))
	wf:write(src)
	wf:close()
	print("Patched src/core/evaluate.lua from " .. jsonPath)
else
	print("Usage: tools/eval_features.lua [--dump-baseline | --extract | --patch-evaluate <file.json>]")
end
