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
