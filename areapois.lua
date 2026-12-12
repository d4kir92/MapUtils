local _, MapUtils = ...
local flavor = MapUtils:GetFlavor()
if flavor ~= "era" and flavor ~= "tbc" and flavor ~= "forever" then return end
if C_AreaPoiInfo == nil or C_AreaPoiInfo.GetAreaPOIInfo == nil then return end
local AreaPOIs = {
	template = "AreaPOIPinTemplate",
	towns = {
		[4] = true,
		[6] = true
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
		[1961] = true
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
		[2076] = "Alliance"
	},
	icons = {},
	captured = {},
	maps = {},
	hooked = {}
}

MapUtils.AreaPOIs = AreaPOIs
function AreaPOIs.GetID(pin)
	if pin.areaPoiID ~= nil then return pin.areaPoiID end
	if type(pin.poiInfo) == "table" and pin.poiInfo.areaPoiID ~= nil then return pin.poiInfo.areaPoiID end
	if pin.GetAreaPOIID ~= nil then return pin:GetAreaPOIID() end

	return nil
end

function AreaPOIs.GetKind(mapID, pin)
	local id = AreaPOIs.GetID(pin)
	if id == nil then return nil end
	if AreaPOIs.capitals[id] then return "capital" end
	local info = mapID and C_AreaPoiInfo.GetAreaPOIInfo(mapID, id)
	if info == nil and type(pin.poiInfo) == "table" and pin.poiInfo.areaPoiID == id then info = pin.poiInfo end
	if info ~= nil and AreaPOIs.towns[info.textureIndex] == true then return "town" end

	return nil
end

function AreaPOIs.GetFaction(mapID, pin)
	local id = AreaPOIs.GetID(pin)
	if id == nil or (issecretvalue ~= nil and issecretvalue(id)) then return nil end
	local faction = AreaPOIs.factions[id]
	if faction ~= nil then return faction end
	local info = mapID and C_AreaPoiInfo.GetAreaPOIInfo(mapID, id)
	if info == nil and type(pin.poiInfo) == "table" and pin.poiInfo.areaPoiID == id then info = pin.poiInfo end
	if info ~= nil and info.factionID ~= nil and (issecretvalue == nil or not issecretvalue(info.factionID)) then
		if info.factionID == 469 then return "Alliance" end
		if info.factionID == 67 then return "Horde" end
	end

	return nil
end

function AreaPOIs.IsOppositeFaction(mapID, pin)
	local faction = AreaPOIs.GetFaction(mapID, pin)
	if faction == nil then return false end
	local playerFaction = UnitFactionGroup("player")
	if issecretvalue ~= nil and issecretvalue(playerFaction) then return false end
	if playerFaction ~= "Alliance" and playerFaction ~= "Horde" then return false end

	return faction ~= playerFaction
end

function AreaPOIs.IsHidden(mapID, pin, kind)
	if kind == "capital" then
		if not MapUtils:IsPinShownOnMap("CAPITALPOIS", false, mapID) then return true end

		return AreaPOIs.IsOppositeFaction(mapID, pin) and MapUtils:GetConfig("CAPITALPOISOPPOSITEFACTION", false) ~= true
	end

	if kind == "town" then
		if not MapUtils:IsPinShownOnMap("TOWNPOIS", false, mapID) then return true end

		return AreaPOIs.IsOppositeFaction(mapID, pin) and MapUtils:GetConfig("TOWNPOISOPPOSITEFACTION", false) ~= true
	end

	return false
end

function AreaPOIs.GetIcon(kind)
	if AreaPOIs.icons[kind] ~= nil then return AreaPOIs.icons[kind] end
	local saved = type(MAUTTAB) == "table" and type(MAUTTAB["POIICONS"]) == "table" and MAUTTAB["POIICONS"][kind] or nil
	if type(saved) == "table" then AreaPOIs.icons[kind] = saved end

	return AreaPOIs.icons[kind]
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
	if kind == nil or AreaPOIs.captured[kind] then return end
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
	if AreaPOIs.IsHidden(mapID, pin, kind) then pin:Hide() end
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
		pin:SetShown(not AreaPOIs.IsHidden(mapID, pin, kind))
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

function AreaPOIs.Report()
	local map = _G["WorldMapFrame"]
	if map == nil or map.pinPools == nil then return end
	local mapID = map:GetMapID()
	MapUtils:INFO(format("map %s | TOWNPOIS %s | CAPITALPOIS %s | hooked %s", tostring(mapID), tostring(MapUtils:GetConfig("TOWNPOIS", false)), tostring(MapUtils:GetConfig("CAPITALPOIS", false)), tostring(AreaPOIs.hooked[map] == true)))
	for template, pool in pairs(map.pinPools) do
		if pool.EnumerateActive ~= nil then
			for pin in pool:EnumerateActive() do
				local id = AreaPOIs.GetID(pin)
				if id ~= nil or type(pin.name) == "string" then
					local info = id and mapID and C_AreaPoiInfo.GetAreaPOIInfo(mapID, id)
					local index = info and info.textureIndex or pin.poiInfo and pin.poiInfo.textureIndex
					MapUtils:INFO(format("%s | %s | id %s | textureIndex %s | atlas %s | shown %s | alpha %.2f | hidden %s | hook %s", tostring(template), tostring(pin.name), tostring(id), tostring(index), tostring(info and info.atlasName), tostring(pin:IsShown()), pin:GetAlpha(), tostring(template == AreaPOIs.template and AreaPOIs.IsHidden(mapID, pin, AreaPOIs.GetKind(mapID, pin))), tostring(AreaPOIs.hooked[pin] == true)))
				end
			end
		end
	end
end

function MapUtils:RefreshAreaPOIs()
	AreaPOIs.InstallAll()
	for _, map in ipairs(AreaPOIs.maps) do
		AreaPOIs.Apply(map)
	end
end

AreaPOIs.loader = CreateFrame("FRAME")
AreaPOIs.loader:RegisterEvent("PLAYER_LOGIN")
AreaPOIs.loader:RegisterEvent("ADDON_LOADED")
AreaPOIs.loader:SetScript("OnEvent", AreaPOIs.InstallAll)
