local _, MapUtils = ...
local ProfessionLocations = {
	pinsKey = "PROFESSIONWORLDMAPPINS",
	minimapKey = "PROFESSIONMINIMAPPINS",
	unexploredKey = "PROFESSIONSHOWUNEXPLORED",
	moonwellIcon = "Interface\\Icons\\Spell_Nature_MoonGlow",
	moonwellRing = {0.55, 0.85, 1},
	skillSpells = {
		[197] = 3908,
	},
	skillRankSpells = {
		[197] = {3908, 3909, 3910, 12180, 26790, 51309, 75156, 110426},
	},
	flavorOrder = {
		era = 1,
		forever = 1,
		tbc = 2,
		wrath = 3,
		cata = 4,
		mists = 5,
	},
	skills = nil,
	skillsSignature = nil,
	byMap = nil,
	cache = {},
	locations = {
		{
			skillID = 197,
			labelKey = "LID_MOONWELL",
			icon = "Interface\\Icons\\Spell_Nature_MoonGlow",
			ringColor = {0.55, 0.85, 1},
			points = {
				{1431, 0.4920, 0.3329},
				{1453, 0.2039, 0.5334, maxFlavor = 3, harbor = {0.3544, 0.6569}},
				{1438, 0.5994, 0.3307},
				{1438, 0.3844, 0.3406},
				{1438, 0.6336, 0.5810},
				{1438, 0.5602, 0.6197},
				{1438, 0.4724, 0.6349},
				{1438, 0.4241, 0.6708},
				{1457, 0.3945, 0.8607},
				{1439, 0.3778, 0.4405},
				{1440, 0.5375, 0.4601},
				{1440, 0.6207, 0.5103},
				{1440, 0.5931, 0.5996},
				{1440, 0.6020, 0.7291},
				{1442, 0.3682, 0.0790},
				{1443, 0.6767, 0.0984},
				{1444, 0.3256, 0.4391},
				{1444, 0.5795, 0.4445},
				{1444, 0.6020, 0.4625},
				{1444, 0.8955, 0.4632},
				{1448, 0.3515, 0.5979},
				{1448, 0.3235, 0.6654},
				{1450, 0.4864, 0.3297},
				{1450, 0.5250, 0.4146},
				{1450, 0.4616, 0.4544},
				{1451, 0.4896, 0.3765},
				{1942, 0.1206, 0.2441, minFlavor = 2},
				{1942, 0.1317, 0.2659, minFlavor = 2},
				{1946, 0.8032, 0.6506, minFlavor = 2},
				{1949, 0.3725, 0.6399, minFlavor = 2},
				{1949, 0.3830, 0.6404, minFlavor = 2},
				{1949, 0.6203, 0.3921, minFlavor = 2},
				{1952, 0.4515, 0.2358, minFlavor = 2},
				{115, 0.2939, 0.5567, minFlavor = 3},
			},
		},
	},
}

MapUtils.ProfessionLocations = ProfessionLocations
function ProfessionLocations.GetFlavorRank()
	local flavor = MapUtils.GetFlavor ~= nil and MapUtils:GetFlavor() or nil

	return ProfessionLocations.flavorOrder[flavor] or 1
end

function ProfessionLocations.GetSpellName(spellID)
	if spellID == nil then return nil end
	if C_Spell ~= nil and C_Spell.GetSpellName ~= nil then return C_Spell.GetSpellName(spellID) end
	if GetSpellInfo ~= nil then return GetSpellInfo(spellID) end

	return nil
end

function ProfessionLocations.GetSkillName(skillID)
	local name = ProfessionLocations.GetSpellName(ProfessionLocations.skillSpells[skillID])
	if type(name) == "string" and name ~= "" then return name end

	return MapUtils:Trans("LID_PROFESSIONLOCATIONS")
end

function ProfessionLocations.BuildIndex()
	if ProfessionLocations.byMap ~= nil then return ProfessionLocations.byMap end
	local rank = ProfessionLocations.GetFlavorRank()
	local hasHarbor = (MapUtils.IsForever ~= nil and MapUtils:IsForever()) or rank >= 3
	local byMap = {}
	for _, group in ipairs(ProfessionLocations.locations) do
		for _, point in ipairs(group.points) do
			if (point.minFlavor == nil or rank >= point.minFlavor) and (point.maxFlavor == nil or rank <= point.maxFlavor) then
				local mapID = point[1]
				local list = byMap[mapID]
				if list == nil then
					list = {}
					byMap[mapID] = list
				end

				local px, py = point[2], point[3]
				if hasHarbor and point.harbor ~= nil then px, py = point.harbor[1], point.harbor[2] end
				tinsert(
					list,
					{
						skillID = group.skillID,
						labelKey = group.labelKey,
						icon = group.icon,
						ringColor = group.ringColor,
						mapID = mapID,
						x = px,
						y = py,
					}
				)
			end
		end
	end

	ProfessionLocations.byMap = byMap

	return byMap
end

function ProfessionLocations.ReadSkills()
	local found = {}
	if GetProfessions ~= nil and GetProfessionInfo ~= nil then
		for _, index in pairs({GetProfessions()}) do
			local _, _, _, _, _, _, skillLine = GetProfessionInfo(index)
			if skillLine ~= nil and ProfessionLocations.skillSpells[skillLine] ~= nil then found[skillLine] = true end
		end
	end

	local byName = nil
	local function MatchName(name)
		if type(name) ~= "string" or name == "" then return nil end
		if byName == nil then
			byName = {}
			for skillID, spellID in pairs(ProfessionLocations.skillSpells) do
				local spellName = ProfessionLocations.GetSpellName(spellID)
				if type(spellName) == "string" and spellName ~= "" then byName[spellName] = skillID end
			end
		end

		return byName[name]
	end

	if C_SkillInfo ~= nil and C_SkillInfo.GetNumSkillLines ~= nil and C_SkillInfo.GetSkillLineInfo ~= nil then
		for index = 1, C_SkillInfo.GetNumSkillLines() or 0 do
			local info = C_SkillInfo.GetSkillLineInfo(index)
			if info ~= nil and not info.isHeader and (info.parentSkillLineID == nil or info.parentSkillLineID == 0) then
				local skillID = info.skillLineID ~= nil and ProfessionLocations.skillSpells[info.skillLineID] ~= nil and info.skillLineID or MatchName(info.name)
				if skillID ~= nil then found[skillID] = true end
			end
		end
	elseif GetNumSkillLines ~= nil and GetSkillLineInfo ~= nil then
		for index = 1, GetNumSkillLines() or 0 do
			local name, isHeader = GetSkillLineInfo(index)
			if not isHeader then
				local skillID = MatchName(name)
				if skillID ~= nil then found[skillID] = true end
			end
		end
	end

	if IsPlayerSpell ~= nil then
		for skillID, spellIDs in pairs(ProfessionLocations.skillRankSpells) do
			if not found[skillID] then
				for _, spellID in ipairs(spellIDs) do
					if IsPlayerSpell(spellID) then
						found[skillID] = true
						break
					end
				end
			end
		end
	end

	return found
end

function ProfessionLocations.GetSkills()
	if ProfessionLocations.skills == nil then ProfessionLocations.skills = ProfessionLocations.ReadSkills() end

	return ProfessionLocations.skills
end

function ProfessionLocations.GetSignature(skills)
	local parts = {}
	for skillID in pairs(ProfessionLocations.skillSpells) do
		if skills[skillID] then tinsert(parts, tostring(skillID)) end
	end

	table.sort(parts)

	return table.concat(parts, ",")
end

function MapUtils:HasProfessionLocationSkill(skillID)
	local skills = ProfessionLocations.GetSkills()
	if skillID ~= nil then return skills[skillID] == true end

	return next(skills) ~= nil
end

function MapUtils:ProfessionLocationPinsAvailable()
	return MapUtils:HasProfessionLocationSkill()
end

function MapUtils:ProfessionLocationPinsEnabled(minimap)
	if not MapUtils:ProfessionLocationPinsAvailable() then return false end
	if minimap then return (MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("PROFESSIONLOCATIONS")) and MapUtils:GetConfig(ProfessionLocations.minimapKey, true) == true end

	return MapUtils:IsPinShownOnMap(ProfessionLocations.pinsKey, true)
end

function MapUtils:GetProfessionLocationPins(mapID)
	if mapID == nil or not MapUtils:ProfessionLocationPinsAvailable() then return nil end
	local cached = ProfessionLocations.cache[mapID]
	if cached ~= nil then return cached or nil end
	local items = ProfessionLocations.BuildIndex()[mapID]
	if items == nil then
		ProfessionLocations.cache[mapID] = false

		return nil
	end

	local skills = ProfessionLocations.GetSkills()
	local list = {}
	for _, item in ipairs(items) do
		if skills[item.skillID] then
			local label = MapUtils:Trans(item.labelKey)
			tinsert(
				list,
				{
					kind = "profession",
					x = item.x,
					y = item.y,
					sourceMapID = item.mapID,
					source = item,
					icon = item.icon,
					ringColor = item.ringColor,
					name = label,
					labelKey = item.labelKey,
					skillID = item.skillID,
				}
			)
		end
	end

	if #list == 0 then list = false end
	ProfessionLocations.cache[mapID] = list

	return list or nil
end

function MapUtils:AddProfessionLocationTooltip(entry, mapID)
	GameTooltip:AddLine(entry.name or MapUtils:Trans(entry.labelKey or "LID_MOONWELL"), 1, 1, 1)
	GameTooltip:AddLine(ProfessionLocations.GetSkillName(entry.skillID), 0.6, 0.6, 0.6)
	if entry.sourceMapID ~= nil and entry.sourceMapID ~= mapID and C_Map ~= nil and C_Map.GetMapInfo ~= nil then
		local info = C_Map.GetMapInfo(entry.sourceMapID)
		if info ~= nil and info.name ~= nil and info.name ~= "" then GameTooltip:AddLine(info.name, 1, 0.82, 0) end
	end
end

function MapUtils:RefreshProfessionLocations()
	ProfessionLocations.skills = nil
	ProfessionLocations.skillsSignature = nil
	wipe(ProfessionLocations.cache)
	if MapUtils.RefreshExploredPins ~= nil then
		MapUtils:RefreshExploredPins()
	elseif MapUtils.RefreshPins ~= nil then
		MapUtils:RefreshPins()
	end

	if MapUtils.RefreshPinToggles ~= nil then MapUtils:RefreshPinToggles() end
end

function ProfessionLocations.CheckSkills()
	local skills = ProfessionLocations.ReadSkills()
	local signature = ProfessionLocations.GetSignature(skills)
	if ProfessionLocations.skillsSignature == signature then return end
	local first = ProfessionLocations.skillsSignature == nil
	local hadCache = next(ProfessionLocations.cache) ~= nil
	ProfessionLocations.skills = skills
	ProfessionLocations.skillsSignature = signature
	wipe(ProfessionLocations.cache)
	if first and not hadCache and signature == "" then
		if MapUtils.RefreshPinToggles ~= nil then MapUtils:RefreshPinToggles() end

		return
	end

	if MapUtils.RefreshExploredPins ~= nil then
		MapUtils:RefreshExploredPins()
	elseif MapUtils.RefreshPins ~= nil then
		MapUtils:RefreshPins()
	end

	if MapUtils.RefreshPinToggles ~= nil then MapUtils:RefreshPinToggles() end
end

ProfessionLocations.frame = CreateFrame("Frame")
ProfessionLocations.frame:RegisterEvent("PLAYER_LOGIN")
ProfessionLocations.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
ProfessionLocations.frame:RegisterEvent("SKILL_LINES_CHANGED")
pcall(ProfessionLocations.frame.RegisterEvent, ProfessionLocations.frame, "LEARNED_SPELL_IN_SKILL_LINE")
pcall(ProfessionLocations.frame.RegisterEvent, ProfessionLocations.frame, "LEARNED_SPELL_IN_TAB")
ProfessionLocations.frame:SetScript("OnEvent", MapUtils.ProfileEvent("professionlocations OnEvent", ProfessionLocations.CheckSkills))
MapUtils.ProfileTable("ProfessionLocations", ProfessionLocations)
