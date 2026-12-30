local _, MapUtils = ...
local flavor = MapUtils:GetFlavor()
if flavor == nil then return end

local IS_CLASSIC_ICONS = flavor == "era" or flavor == "forever" or flavor == "tbc"
local TOWN_ICON_INDEX = IS_CLASSIC_ICONS and 4 or 5
local VILLAGE_ICON_INDEX = IS_CLASSIC_ICONS and 6 or 7
local CAPITAL_ICON_INDEX = IS_CLASSIC_ICONS and 5 or 6
local POI_ICONS_TEX = "Interface\\Minimap\\POIIcons"
local FACTION_CODES = {
	["A"] = "Alliance",
	["H"] = "Horde",
	["N"] = "Neutral",
}
local FACTION_COLORS = {
	["Alliance"] = {0.28, 0.62, 1},
	["Horde"] = {1, 0.24, 0.22},
	["Neutral"] = {1, 1, 1},
}
local TOWN_ICON_SPEC = {
	file = POI_ICONS_TEX,
	poiIndex = TOWN_ICON_INDEX,
}
local CAPITAL_ICON_SPEC = {
	file = POI_ICONS_TEX,
	poiIndex = CAPITAL_ICON_INDEX,
}

local AreaPOIs = {
	template = "AreaPOIPinTemplate",
	townIconIndex = TOWN_ICON_INDEX,
	capitalIconIndex = CAPITAL_ICON_INDEX,
	towns = {
		[TOWN_ICON_INDEX] = true,
		[VILLAGE_ICON_INDEX] = true,
	},
	capitals = {
		[8] = true,
		[16] = true,
		[18] = true,
		[29] = true,
		[33] = true,
		[38] = true,
		[1704] = true,
		[1785] = true,
		[1961] = true,
		[2317] = true,
	},
	factions = {
		[1] = "Alliance",
		[2] = "Horde",
		[3] = "Alliance",
		[4] = "Horde",
		[5] = "Alliance",
		[7] = "Alliance",
		[8] = "Alliance",
		[9] = "Alliance",
		[10] = "Alliance",
		[11] = "Alliance",
		[13] = "Alliance",
		[15] = "Alliance",
		[16] = "Alliance",
		[17] = "Horde",
		[18] = "Horde",
		[19] = "Alliance",
		[22] = "Alliance",
		[23] = "Horde",
		[24] = "Alliance",
		[25] = "Horde",
		[26] = "Horde",
		[28] = "Horde",
		[29] = "Horde",
		[30] = "Horde",
		[31] = "Horde",
		[32] = "Horde",
		[33] = "Horde",
		[34] = "Horde",
		[35] = "Horde",
		[36] = "Alliance",
		[37] = "Alliance",
		[38] = "Alliance",
		[41] = "Horde",
		[42] = "Alliance",
		[44] = "Alliance",
		[45] = "Alliance",
		[46] = "Horde",
		[701] = "Horde",
		[788] = "Horde",
		[790] = "Horde",
		[791] = "Alliance",
		[792] = "Alliance",
		[795] = "Horde",
		[796] = "Alliance",
		[798] = "Alliance",
		[799] = "Alliance",
		[1469] = "Horde",
		[1471] = "Horde",
		[1507] = "Horde",
		[1683] = "Horde",
		[1704] = "Horde",
		[1705] = "Horde",
		[1709] = "Horde",
		[1714] = "Alliance",
		[1715] = "Horde",
		[1720] = "Horde",
		[1784] = "Alliance",
		[1785] = "Alliance",
		[1940] = "Alliance",
		[2034] = "Alliance",
		[2058] = "Horde",
		[2060] = "Alliance",
		[2061] = "Alliance",
		[2063] = "Horde",
		[2064] = "Horde",
		[2065] = "Alliance",
		[2066] = "Alliance",
		[2067] = "Horde",
		[2069] = "Alliance",
		[2073] = "Horde",
		[2074] = "Alliance",
		[2075] = "Horde",
		[2076] = "Alliance",
	},
	data = nil,
	coveredPOIs = {},
	icons = {},
	captured = {},
	maps = {},
	hooked = setmetatable({}, {__mode = "k"}),
	pinCache = {},
	pinCacheKey = nil,
}

MapUtils.AreaPOIs = AreaPOIs

local function GetPOITextureCoordsSafe(index)
	if C_Minimap ~= nil and C_Minimap.GetPOITextureCoords ~= nil then
		return C_Minimap.GetPOITextureCoords(index)
	end
	if GetPOITextureCoords ~= nil then
		return GetPOITextureCoords(index)
	end
	return nil
end

local function GetPlayerFaction()
	if UnitFactionGroup == nil then return nil end
	local pf = UnitFactionGroup("player")
	if issecretvalue ~= nil and issecretvalue(pf) then return nil end
	if pf ~= "Alliance" and pf ~= "Horde" then return nil end
	return pf
end

function MapUtils:GetTownData()
	return AreaPOIs.data
end

function MapUtils:SetTownData(dataFlavor, data)
	if dataFlavor ~= flavor or type(data) ~= "table" then return end
	AreaPOIs.data = data
	wipe(AreaPOIs.coveredPOIs)
	wipe(AreaPOIs.pinCache)
	AreaPOIs.pinCacheKey = nil
	for _, list in pairs(data) do
		for _, row in ipairs(list) do
			local faction = FACTION_CODES[row[3]]
			local mode = row[4]
			local poiID = row[7]
			if type(poiID) == "number" and poiID > 0 then
				AreaPOIs.coveredPOIs[poiID] = mode
				if mode == "c" then AreaPOIs.capitals[poiID] = true end
				if faction ~= nil and faction ~= "Neutral" then
					AreaPOIs.factions[poiID] = faction
				end
			end
		end
	end
end

function AreaPOIs.IsExtendedTownsEnabled()
	return MapUtils:GetConfig("TOWNPOISEXTENDED", false) == true
end

function AreaPOIs.IsOppositeTownsEnabled()
	return MapUtils:GetConfig("TOWNPOISOPPOSITEFACTION", false) == true
end

function AreaPOIs.IsOppositeCapitalsEnabled()
	return MapUtils:GetConfig("CAPITALPOISOPPOSITEFACTION", false) == true
end

function AreaPOIs.GetFactionColor(faction)
	return FACTION_COLORS[faction] or FACTION_COLORS["Neutral"]
end

function AreaPOIs.GetLocalizedName(areaID, fallback)
	if type(areaID) == "number" and areaID > 0 and C_Map ~= nil and C_Map.GetAreaInfo ~= nil then
		local ok, name = pcall(C_Map.GetAreaInfo, areaID)
		if ok and (issecretvalue == nil or not issecretvalue(name)) and type(name) == "string" and name ~= "" then
			return name
		end
	end
	return fallback
end

function AreaPOIs.GetID(pin)
	local id = nil
	if pin.areaPoiID ~= nil then
		id = pin.areaPoiID
	elseif type(pin.poiInfo) == "table" and pin.poiInfo.areaPoiID ~= nil then
		id = pin.poiInfo.areaPoiID
	elseif pin.GetAreaPOIID ~= nil then
		id = pin:GetAreaPOIID()
	end

	if id ~= nil and issecretvalue ~= nil and issecretvalue(id) then return nil end

	return id
end

function AreaPOIs.GetKind(mapID, pin)
	local id = AreaPOIs.GetID(pin)
	if id == nil then return nil end
	if AreaPOIs.capitals[id] then return "capital" end
	if AreaPOIs.coveredPOIs[id] == "t" or AreaPOIs.coveredPOIs[id] == "e" then return "town" end
	local info = mapID and C_AreaPoiInfo ~= nil and C_AreaPoiInfo.GetAreaPOIInfo ~= nil and C_AreaPoiInfo.GetAreaPOIInfo(mapID, id) or nil
	if info == nil and type(pin.poiInfo) == "table" and (issecretvalue == nil or not issecretvalue(pin.poiInfo.areaPoiID)) and pin.poiInfo.areaPoiID == id then info = pin.poiInfo end
	if info ~= nil and info.textureIndex ~= nil and (issecretvalue == nil or not issecretvalue(info.textureIndex)) and AreaPOIs.towns[info.textureIndex] == true then return "town" end

	return nil
end

function AreaPOIs.GetFaction(mapID, pin)
	local id = AreaPOIs.GetID(pin)
	if id == nil or (issecretvalue ~= nil and issecretvalue(id)) then return nil end
	local faction = AreaPOIs.factions[id]
	if faction ~= nil then return faction end
	local info = mapID and C_AreaPoiInfo ~= nil and C_AreaPoiInfo.GetAreaPOIInfo ~= nil and C_AreaPoiInfo.GetAreaPOIInfo(mapID, id) or nil
	if info == nil and type(pin.poiInfo) == "table" and (issecretvalue == nil or not issecretvalue(pin.poiInfo.areaPoiID)) and pin.poiInfo.areaPoiID == id then info = pin.poiInfo end
	if info ~= nil and info.factionID ~= nil and (issecretvalue == nil or not issecretvalue(info.factionID)) then
		if info.factionID == 469 then return "Alliance" end
		if info.factionID == 67 then return "Horde" end
	end

	return nil
end

function AreaPOIs.IsOppositeFaction(mapID, pin)
	local faction = AreaPOIs.GetFaction(mapID, pin)
	if faction == nil then return false end
	local playerFaction = GetPlayerFaction()
	if playerFaction == nil then return false end

	return faction ~= playerFaction
end

function AreaPOIs.IsCoveredByCustomPin(mapID, pin, kind)
	if AreaPOIs.data == nil then return false end
	local id = AreaPOIs.GetID(pin)
	if id == nil or AreaPOIs.coveredPOIs[id] == nil then return false end
	if kind == "capital" then return MapUtils:IsPinShownOnMap("CAPITALPOIS", false, mapID) end
	if kind == "town" then
		if not MapUtils:IsPinShownOnMap("TOWNPOIS", false, mapID) then return false end
		if AreaPOIs.IsExtendedTownsEnabled() then return true end
		return MapUtils.IsAzerothMap ~= nil and MapUtils:IsAzerothMap(mapID)
	end
	return false
end

function AreaPOIs.IsHidden(mapID, pin, kind)
	if kind == "capital" then
		if not MapUtils:IsPinShownOnMap("CAPITALPOIS", false, mapID) then return true end
		if AreaPOIs.IsCoveredByCustomPin(mapID, pin, kind) then return true end

		return AreaPOIs.IsOppositeFaction(mapID, pin) and not AreaPOIs.IsOppositeCapitalsEnabled()
	end

	if kind == "town" then
		if not MapUtils:IsPinShownOnMap("TOWNPOIS", false, mapID) then return true end
		if AreaPOIs.IsCoveredByCustomPin(mapID, pin, kind) then return true end

		return AreaPOIs.IsOppositeFaction(mapID, pin) and not AreaPOIs.IsOppositeTownsEnabled()
	end

	return false
end

function AreaPOIs.ApplyNativeTint(mapID, pin, kind)
	local tex = pin.Texture or pin.texture
	if tex == nil then return end
	local colorByFaction = (kind == "town" and AreaPOIs.IsOppositeTownsEnabled()) or (kind == "capital" and AreaPOIs.IsOppositeCapitalsEnabled())
	if colorByFaction then
		local faction = AreaPOIs.GetFaction(mapID, pin) or "Neutral"
		local c = AreaPOIs.GetFactionColor(faction)
		if tex.SetDesaturated ~= nil then tex:SetDesaturated(true) end
		if tex.SetVertexColor ~= nil then tex:SetVertexColor(c[1], c[2], c[3], 1) end
		AreaPOIs.tinted = AreaPOIs.tinted or setmetatable({}, {__mode = "k"})
		AreaPOIs.tinted[pin] = true
	else
		if tex.SetDesaturated ~= nil then tex:SetDesaturated(false) end
		if tex.SetVertexColor ~= nil then tex:SetVertexColor(1, 1, 1, 1) end
		if AreaPOIs.tinted ~= nil then AreaPOIs.tinted[pin] = nil end
	end
end

function AreaPOIs.ResetNativeTint(pin)
	if AreaPOIs.tinted == nil or not AreaPOIs.tinted[pin] then return end
	AreaPOIs.tinted[pin] = nil
	local tex = pin.Texture or pin.texture
	if tex == nil then return end
	if tex.SetDesaturated ~= nil then tex:SetDesaturated(false) end
	if tex.SetVertexColor ~= nil then tex:SetVertexColor(1, 1, 1, 1) end
end

function AreaPOIs.GetIcon(kind)
	if AreaPOIs.icons[kind] ~= nil then return AreaPOIs.icons[kind] end
	local idx = kind == "town" and TOWN_ICON_INDEX or (kind == "capital" and CAPITAL_ICON_INDEX or nil)
	if idx ~= nil then
		local left, right, top, bottom = GetPOITextureCoordsSafe(idx)
		if left ~= nil and right ~= nil and top ~= nil and bottom ~= nil then
			local icon = {file = POI_ICONS_TEX, left = left, right = right, top = top, bottom = bottom}
			AreaPOIs.icons[kind] = icon
			return icon
		end
	end
	local saved = type(MAUTTAB) == "table" and type(MAUTTAB["POIICONS"]) == "table" and MAUTTAB["POIICONS"][kind] or nil
	if type(saved) == "table" then
		AreaPOIs.icons[kind] = saved
		return saved
	end

	return nil
end

function AreaPOIs.ReadIcon(texture)
	if texture == nil then return nil end
	local atlas = texture.GetAtlas and texture:GetAtlas()
	if type(atlas) == "string" and atlas ~= "" then return {atlas = atlas} end
	local file = texture:GetTexture()
	if file == nil then return nil end
	local left, top, _, bottom, right = texture:GetTexCoord()
	if left == nil then return nil end

	return {file = file, left = left, right = right, top = top, bottom = bottom}
end

function AreaPOIs.Capture(pin, kind)
	if kind == nil or AreaPOIs.captured[kind] or AreaPOIs.GetIcon(kind) ~= nil then return end
	local icon = AreaPOIs.ReadIcon(pin.Texture or pin.texture)
	if icon == nil then return end
	AreaPOIs.captured[kind] = true
	AreaPOIs.icons[kind] = icon
	if type(MAUTTAB) == "table" then
		MAUTTAB["POIICONS"] = type(MAUTTAB["POIICONS"]) == "table" and MAUTTAB["POIICONS"] or {}
		MAUTTAB["POIICONS"][kind] = icon
	end

	if MapUtils.RefreshPinToggleIcons ~= nil then MapUtils:RefreshPinToggleIcons() end
end

function AreaPOIs.OnPinShow(pin)
	local map = pin.GetMap and pin:GetMap()
	if map == nil or map.GetMapID == nil then return end
	local mapID = map:GetMapID()
	local kind = AreaPOIs.GetKind(mapID, pin)
	AreaPOIs.Capture(pin, kind)
	if kind == "town" or kind == "capital" then
		if AreaPOIs.IsHidden(mapID, pin, kind) then
			AreaPOIs.hiddenPins = AreaPOIs.hiddenPins or setmetatable({}, {__mode = "k"})
			AreaPOIs.hiddenPins[pin] = true
			pin:Hide()
		else
			if AreaPOIs.hiddenPins ~= nil then AreaPOIs.hiddenPins[pin] = nil end
			AreaPOIs.ApplyNativeTint(mapID, pin, kind)
		end
	else
		if AreaPOIs.hiddenPins ~= nil then AreaPOIs.hiddenPins[pin] = nil end
		AreaPOIs.ResetNativeTint(pin)
	end
end

function AreaPOIs.Apply(map)
	if map == nil or map.EnumeratePinsByTemplate == nil then return end
	local mapID = map:GetMapID()
	for pin in map:EnumeratePinsByTemplate(AreaPOIs.template) do
		if not AreaPOIs.hooked[pin] then
			AreaPOIs.hooked[pin] = true
			pin:HookScript("OnShow", AreaPOIs.OnPinShow)
		end

		local kind = AreaPOIs.GetKind(mapID, pin)
		AreaPOIs.Capture(pin, kind)
		if kind == "town" or kind == "capital" then
			local hidden = AreaPOIs.IsHidden(mapID, pin, kind)
			AreaPOIs.hiddenPins = AreaPOIs.hiddenPins or setmetatable({}, {__mode = "k"})
			if hidden then
				AreaPOIs.hiddenPins[pin] = true
				pin:Hide()
			else
				AreaPOIs.hiddenPins[pin] = nil
				pin:Show()
				AreaPOIs.ApplyNativeTint(mapID, pin, kind)
			end
		else
			if AreaPOIs.hiddenPins ~= nil and AreaPOIs.hiddenPins[pin] then
				AreaPOIs.hiddenPins[pin] = nil
				pin:Show()
			end

			AreaPOIs.ResetNativeTint(pin)
		end
	end
end

function AreaPOIs.GetTemplate(provider)
	local ok, template = pcall(provider.GetPinTemplate, provider)
	if ok then return template end

	return nil
end

function AreaPOIs.Install(map)
	if map == nil or AreaPOIs.hooked[map] or type(map.dataProviders) ~= "table" then return end
	for provider in pairs(map.dataProviders) do
		if type(provider) == "table" and provider.GetPinTemplate ~= nil and provider.RefreshAllData ~= nil and AreaPOIs.GetTemplate(provider) == AreaPOIs.template then
			AreaPOIs.hooked[map] = true
			tinsert(AreaPOIs.maps, map)
			hooksecurefunc(
				provider,
				"RefreshAllData",
				function()
					AreaPOIs.Apply(map)
				end
			)

			AreaPOIs.Apply(map)

			return
		end
	end
end

function AreaPOIs.InstallAll()
	AreaPOIs.Install(_G["WorldMapFrame"])
	AreaPOIs.Install(_G["BattlefieldMapFrame"])
end

function MapUtils:GetAreaPoiWorldState(mapID)
	if AreaPOIs.data == nil then return "" end
	local townsOn = MapUtils:IsPinShownOnMap("TOWNPOIS", false, mapID)
	local capitalsOn = MapUtils:IsPinShownOnMap("CAPITALPOIS", false, mapID)
	if not townsOn and not capitalsOn then return "" end
	local ext = AreaPOIs.IsExtendedTownsEnabled()
	local townOpp = AreaPOIs.IsOppositeTownsEnabled()
	local capOpp = AreaPOIs.IsOppositeCapitalsEnabled()
	local pf = GetPlayerFaction() or ""
	return format("%s:%s:%s:%s:%s:%s", townsOn and "1" or "0", ext and "1" or "0", townOpp and "1" or "0", capitalsOn and "1" or "0", capOpp and "1" or "0", pf)
end

function MapUtils:GetTownPins(mapID, townsOn, capitalsOn, projected)
	if AreaPOIs.data == nil or mapID == nil then return nil end
	if not townsOn and not capitalsOn then return nil end
	local rows = AreaPOIs.data[mapID]
	if rows == nil or #rows == 0 then return nil end

	local ext = AreaPOIs.IsExtendedTownsEnabled()
	local townOpp = AreaPOIs.IsOppositeTownsEnabled()
	local capOpp = AreaPOIs.IsOppositeCapitalsEnabled()
	local playerFaction = GetPlayerFaction()
	local cacheKey = format("%s:%s:%s:%s:%s:%s:%s", townsOn and "1" or "0", capitalsOn and "1" or "0", projected and "1" or "0", ext and "1" or "0", townOpp and "1" or "0", capOpp and "1" or "0", playerFaction or "")
	if AreaPOIs.pinCacheKey ~= cacheKey then
		wipe(AreaPOIs.pinCache)
		AreaPOIs.pinCacheKey = cacheKey
	end
	local cached = AreaPOIs.pinCache[mapID]
	if cached ~= nil then return cached ~= false and cached or nil end

	local list = nil
	for _, row in ipairs(rows) do
		local mode = row[4]
		local include = false
		local kind = nil
		local oppAllowed = false
		if mode == "c" then
			if capitalsOn then
				include = true
				kind = "capital"
				oppAllowed = capOpp
			end
		elseif mode == "t" then
			if townsOn and (ext or projected) then
				include = true
				kind = "town"
				oppAllowed = townOpp
			end
		elseif mode == "e" then
			if townsOn and ext then
				include = true
				kind = "town"
				oppAllowed = townOpp
			end
		end

		if include then
			local faction = FACTION_CODES[row[3]] or "Neutral"
			local isOpposite = playerFaction ~= nil and faction ~= "Neutral" and faction ~= playerFaction
			if not isOpposite or oppAllowed then
				list = list or {}
				tinsert(
					list,
					{
						x = row[1],
						y = row[2],
						faction = faction,
						oppositeFaction = isOpposite,
						kind = kind,
						mode = mode,
						name = AreaPOIs.GetLocalizedName(row[6], row[5]),
						areaID = row[6],
						poiID = row[7],
						sourceMapID = mapID,
						icon = kind == "capital" and CAPITAL_ICON_SPEC or TOWN_ICON_SPEC,
						factionColor = oppAllowed and AreaPOIs.GetFactionColor(faction) or nil,
					}
				)
			end
		end
	end

	AreaPOIs.pinCache[mapID] = list or false
	return list
end

function MapUtils:AddTownTooltip(entry)
	if entry == nil or GameTooltip == nil then return end
	local name = AreaPOIs.GetLocalizedName(entry.areaID, entry.name) or entry.name or ""
	GameTooltip:AddLine(name, 1, 1, 1)
	local subtitleKey = entry.kind == "capital" and "LID_CAPITALCITY" or "LID_TOWN"
	GameTooltip:AddLine(MapUtils:Trans(subtitleKey), 0.6, 0.6, 0.6)
	if entry.factionColor ~= nil or entry.oppositeFaction or entry.faction == "Neutral" then
		if entry.faction == "Alliance" then
			GameTooltip:AddLine(FACTION_ALLIANCE or "Alliance", 0.29, 0.59, 1)
		elseif entry.faction == "Horde" then
			GameTooltip:AddLine(FACTION_HORDE or "Horde", 1, 0.25, 0.25)
		elseif entry.faction == "Neutral" then
			GameTooltip:AddLine(FACTION_STANDING_LABEL4 or "Neutral", 0.85, 0.85, 0.85)
		end
	end
end

function AreaPOIs.Report()
	local map = _G["WorldMapFrame"]
	if map == nil or map.pinPools == nil then return end
	local mapID = map:GetMapID()
	MapUtils:INFO(format("map %s | TOWNPOIS %s | EXT %s | CAPITALPOIS %s | hooked %s", tostring(mapID), tostring(MapUtils:GetConfig("TOWNPOIS", false)), tostring(AreaPOIs.IsExtendedTownsEnabled()), tostring(MapUtils:GetConfig("CAPITALPOIS", false)), tostring(AreaPOIs.hooked[map] == true)))
	for template, pool in pairs(map.pinPools) do
		if pool.EnumerateActive ~= nil then
			for pin in pool:EnumerateActive() do
				local id = AreaPOIs.GetID(pin)
				if id ~= nil or type(pin.name) == "string" then
					local info = id and mapID and C_AreaPoiInfo ~= nil and C_AreaPoiInfo.GetAreaPOIInfo ~= nil and C_AreaPoiInfo.GetAreaPOIInfo(mapID, id) or nil
					local index = info and info.textureIndex or pin.poiInfo and pin.poiInfo.textureIndex
					MapUtils:INFO(format("%s | %s | id %s | textureIndex %s | atlas %s | shown %s | alpha %.2f | hidden %s | hook %s", tostring(template), tostring(pin.name), tostring(id), tostring(index), tostring(info and info.atlasName), tostring(pin:IsShown()), pin:GetAlpha(), tostring(template == AreaPOIs.template and AreaPOIs.IsHidden(mapID, pin, AreaPOIs.GetKind(mapID, pin))), tostring(AreaPOIs.hooked[pin] == true)))
				end
			end
		end
	end
end

function MapUtils:RefreshAreaPOIs()
	wipe(AreaPOIs.pinCache)
	AreaPOIs.pinCacheKey = nil
	AreaPOIs.InstallAll()
	for _, map in ipairs(AreaPOIs.maps) do
		AreaPOIs.Apply(map)
	end
	if MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end
end

AreaPOIs.loader = CreateFrame("FRAME")
AreaPOIs.loader:RegisterEvent("PLAYER_LOGIN")
AreaPOIs.loader:RegisterEvent("ADDON_LOADED")
AreaPOIs.loader:SetScript("OnEvent", AreaPOIs.InstallAll)
