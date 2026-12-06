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
