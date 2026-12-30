local _, MapUtils = ...
MapUtils.INSTANCEPINS = MapUtils.INSTANCEPINS or {}
MapUtils.INSTANCEARTHEIGHTS = MapUtils.INSTANCEARTHEIGHTS or {}
local info = MapUtils.INSTANCEPININFO or {}
local keys = info.keys or {}
local raids = info.raids or {}
local bosses = info.bosses or {}
local bossSides = info.bossSides or {}
local quests = info.quests or {}
local npcs = info.npcs or {}
local playerFaction = UnitFactionGroup and UnitFactionGroup("player")
if issecretvalue ~= nil and issecretvalue(playerFaction) then playerFaction = nil end
local playerSide = playerFaction == "Alliance" and 1 or playerFaction == "Horde" and 2 or nil
local function IsParked(x, y)
	local column = (x - 0.05) / 0.075
	local row = (y - 0.08) / 0.11
	return column > -0.01 and column < 7.01 and row > -0.01 and abs(column - floor(column + 0.5)) < 0.01 and abs(row - floor(row + 0.5)) < 0.01
end

local function BuildRow(art, entry)
	local kind, x, y, arg = entry[1], entry[2], entry[3], entry[4]
	if kind == "entrance" then return {"entrance", x, y, raids[art] and "raid" or nil} end
	if kind == "item" then
		if not arg then return nil end
		local row = {"item", x, y, arg}
		if entry.hint ~= nil and entry.hint ~= "" then row.hint = entry.hint end
		return row
	end
	if kind == "level" then
		local key = arg and keys[arg]
		if key == nil then return nil end
		local row = entry[5] == true and {"level", x, y, key, true} or {"level", x, y, key}
		if type(entry.pair) == "string" and entry.pair ~= "" then row.pair = entry.pair end
		return row
	end

	if kind == "queststart" or kind == "questend" then
		if arg == nil then return nil end
		local quest = quests[arg] or {}
		local row = kind == "queststart" and quest[2] ~= nil and {kind, x, y, arg, quest[1], quest[2]} or {kind, x, y, arg, quest[1]}
		if entry.hint ~= nil and entry.hint ~= "" then row.hint = entry.hint end
		return row
	end

	if kind == "npc" then
		if arg == nil then return nil end
		local npc = npcs[arg]
		local row = {"npc", x, y, arg, npc and npc[1] or ("NPC " .. tostring(arg))}
		if npc ~= nil then
			if type(npc[2]) == "table" then row.starts = npc[2] end
			if type(npc[3]) == "table" then row.ends = npc[3] end
		end
		if entry.hint ~= nil and entry.hint ~= "" then row.hint = entry.hint end
		if type(entry.path) == "table" and #entry.path >= 2 then
			row.path = entry.path
			row.loop = entry.loop == true
			row.speed = entry.speed
		end
		return row
	end

	if kind == "marker" or kind == "objective" then
		if arg == nil or arg == "" then return nil end
		local icon = arg
		if type(icon) == "string" and strfind(icon, "^Interface\\AddOns\\AzerothCompendium\\") ~= nil and _G.AzerothCompendiumAPI == nil then
			icon = "Interface\\Icons\\Ability_Hunter_Pet_WindSerpent"
		end
		local row = {kind, x, y, icon}
		if entry.label ~= nil and entry.label ~= "" then row.label = entry.label end
		if entry.tip ~= nil and entry.tip ~= "" then row.tip = entry.tip end
		if entry.hint ~= nil and entry.hint ~= "" then row.hint = entry.hint end
		if entry.quest ~= nil then
			row.quest = entry.quest
			local qid = type(entry.quest) == "number" and entry.quest or (type(entry.quest) == "table" and entry.quest[1] or nil)
			if qid ~= nil and quests[qid] ~= nil and quests[qid][1] ~= nil then row.questName = quests[qid][1] end
		end
		return row
	end

	if kind == "boss" then
		local boss = arg and bosses[arg]
		if boss == nil then return nil end
		if bossSides[arg] ~= nil and playerSide ~= nil and bossSides[arg] ~= playerSide then return nil end
		if boss[5] ~= nil then MapUtils:AddName("deDE", boss[1], boss[5]) end
		local row = {"boss", x, y, arg, boss[1], boss[2], boss[3], boss[4]}
		if entry.hint ~= nil and entry.hint ~= "" then row.hint = entry.hint end
		if type(entry.path) == "table" and #entry.path >= 2 then
			row.path = entry.path
			row.loop = entry.loop == true
			row.speed = entry.speed
		end
		return row
	end

	return nil
end

for art, entries in pairs(MapUtils.INSTANCEMAPPINS or {}) do
	local key = keys[art]
	if key ~= nil then
		local rows = {}
		for _, entry in ipairs(entries) do
			if not IsParked(entry[2], entry[3]) then
				local row = BuildRow(art, entry)
				if row ~= nil then
					if type(entry.minimap) == "table" then row.minimap = entry.minimap end
					tinsert(rows, row)
				end
			end
		end

		if #rows > 0 then MapUtils.INSTANCEPINS[key] = rows end
	end
end

for key, height in pairs(info.heights or {}) do
	MapUtils.INSTANCEARTHEIGHTS[key] = height
end
