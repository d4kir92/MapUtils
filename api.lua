local _, MapUtils = ...
local Ext = {
	order = {},
	byID = {},
	version = 0,
	worldCache = {},
	minimapCache = {},
}

MapUtils.ExternalPins = Ext
function Ext.BuildAtlasList(def)
	if type(def.atlas) == "table" then return def.atlas end
	if type(def.atlas) == "string" and def.atlas ~= "" then return {def.atlas} end
	if type(def.icon) == "string" and def.icon ~= "" and not string.find(def.icon, "\\", 1, true) and not string.find(def.icon, "/", 1, true) then return {def.icon} end

	return nil
end

function Ext.IsAvailable(ext)
	if ext == nil then return false end
	if ext.available == nil then return true end
	local ok, result = pcall(ext.available)

	return ok and result == true
end

function Ext.BumpVersion()
	Ext.version = Ext.version + 1
	wipe(Ext.worldCache)
	wipe(Ext.minimapCache)
end

function Ext.RegisterVisibility(ext)
	local pv = MapUtils.PinVisibility
	if pv == nil then return end
	pv.zoneOnly[ext.key] = ext.zoneOnly and true or nil
	if ext.zoneOnly then
		pv.azerothDefaults[ext.key] = nil
	else
		pv.azerothDefaults[ext.key] = ext.defaultWorld
	end

	pv.kindKeys[ext.kind] = ext.key
	pv.moduleKeys[ext.key] = "MAPICONS"
	if ext.pinSize ~= nil then pv.sizeDefaults[ext.key] = ext.pinSize end
end

function Ext.UnregisterVisibility(ext)
	local pv = MapUtils.PinVisibility
	if pv == nil or ext == nil then return end
	pv.zoneOnly[ext.key] = nil
	pv.azerothDefaults[ext.key] = nil
	pv.kindKeys[ext.kind] = nil
	pv.moduleKeys[ext.key] = nil
	pv.sizeDefaults[ext.key] = nil
end

function Ext.BuildEntry(ext, raw, sourceMapID)
	if type(raw) ~= "table" then return nil end
	local x, y = tonumber(raw.x), tonumber(raw.y)
	if x == nil or y == nil then return nil end

	return {
		kind = ext.kind,
		ext = ext,
		id = raw.id,
		x = x,
		y = y,
		sourceMapID = sourceMapID,
		pinMapID = sourceMapID,
		name = raw.name or ext.label,
		subtitle = raw.subtitle,
		lines = raw.lines,
		icon = raw.icon or ext.icon,
		data = raw.data,
		raw = raw,
	}
end

function Ext.CallGetPins(ext, mapID, isMinimap)
	local ok, rawList = pcall(ext.getPins, mapID, isMinimap)
	if not ok or type(rawList) ~= "table" then return nil end

	return rawList
end

function MapUtils:GetExternalPinCategories()
	local list = {}
	for _, id in ipairs(Ext.order) do
		local ext = Ext.byID[id]
		if ext ~= nil then tinsert(list, ext) end
	end

	return list
end

function MapUtils:GetExternalPinsVersion()
	return Ext.version
end

function MapUtils:IsExternalPinCategoryShown(id, mapID)
	local ext = Ext.byID[id]
	if not Ext.IsAvailable(ext) then return false end

	return MapUtils:IsPinShownOnMap(ext.key, ext.defaultZone, mapID)
end

function MapUtils:IsExternalPinCategoryShownOnMinimap(id)
	local ext = Ext.byID[id]
	if ext == nil or not ext.minimap or not Ext.IsAvailable(ext) then return false end
	if not MapUtils:IsPinCategoryEnabled(ext.key) or MapUtils:ArePinsHidden() then return false end

	return MapUtils:GetPinScopeSetting(ext.key, ext.defaultZone, false)
end

function MapUtils:GetExternalWorldState(mapID)
	local parts = {}
	for _, id in ipairs(Ext.order) do
		local ext = Ext.byID[id]
		if ext ~= nil and ext.getPins ~= nil and MapUtils:IsExternalPinCategoryShown(id, mapID) then tinsert(parts, id) end
	end

	return table.concat(parts, "\031")
end

function MapUtils:GetExternalMinimapState()
	local parts = {}
	for _, id in ipairs(Ext.order) do
		local ext = Ext.byID[id]
		if ext ~= nil and ext.getPins ~= nil and MapUtils:IsExternalPinCategoryShownOnMinimap(id) then tinsert(parts, id) end
	end

	return table.concat(parts, "\031")
end

function Ext.AppendProjectedSource(items, active, sourceID, space, hostLeft, hostTop, hostW, hostH)
	local left, right, top, bottom = C_Map.GetMapRectOnMap(sourceID, space)
	if left == nil or right <= left or bottom <= top then return end
	local w, h = right - left, bottom - top
	for _, ext in ipairs(active) do
		local rawList = Ext.CallGetPins(ext, sourceID, false)
		for _, raw in ipairs(rawList or {}) do
			local entry = Ext.BuildEntry(ext, raw, sourceID)
			if entry ~= nil then
				local u = left + entry.x * w
				local v = top + entry.y * h
				tinsert(items, {
					entry = entry,
					mapID = sourceID,
					x = (u - hostLeft) / hostW,
					y = (v - hostTop) / hostH,
				})
			end
		end
	end
end

function MapUtils:GetExternalWorldItems(mapID)
	if mapID == nil or #Ext.order == 0 then return nil end
	local state = MapUtils:GetExternalWorldState(mapID)
	if state == "" then return nil end
	local cacheKey = format("%d:%s:%d", mapID, state, Ext.version)
	local cached = Ext.worldCache[cacheKey]
	if cached ~= nil then return cached or nil end

	local active = {}
	for _, id in ipairs(Ext.order) do
		local ext = Ext.byID[id]
		if ext ~= nil and ext.getPins ~= nil and MapUtils:IsExternalPinCategoryShown(id, mapID) then tinsert(active, ext) end
	end

	if #active == 0 then
		Ext.worldCache[cacheKey] = false

		return nil
	end

	local items = {}
	for _, ext in ipairs(active) do
		for _, raw in ipairs(Ext.CallGetPins(ext, mapID, false) or {}) do
			local entry = Ext.BuildEntry(ext, raw, mapID)
			if entry ~= nil then tinsert(items, {entry = entry, mapID = mapID, x = entry.x, y = entry.y}) end
		end
	end

	local oneMap = MapUtils.IsOneMap ~= nil and MapUtils:IsOneMap() and MapUtils.IsZoneDetailMap ~= nil and MapUtils:IsZoneDetailMap(mapID) == true
	local azeroth = not oneMap and MapUtils:IsAzerothMap(mapID)
	if (oneMap or azeroth) and C_Map ~= nil and C_Map.GetMapRectOnMap ~= nil then
		local space = oneMap and MapUtils:GetZoneDetailSpace() or mapID
		local hostLeft, hostRight, hostTop, hostBottom = 0, 1, 0, 1
		if mapID ~= space then hostLeft, hostRight, hostTop, hostBottom = C_Map.GetMapRectOnMap(mapID, space) end
		if hostLeft ~= nil and hostRight > hostLeft and hostBottom > hostTop then
			local hostW, hostH = hostRight - hostLeft, hostBottom - hostTop
			local sources = oneMap and MapUtils:GetZoneDetailSources() or MapUtils:GetAzerothPinSources(mapID)
			for _, sourceID in ipairs(sources or {}) do
				if sourceID ~= mapID then Ext.AppendProjectedSource(items, active, sourceID, space, hostLeft, hostTop, hostW, hostH) end
			end
		end
	end

	if #items == 0 then
		Ext.worldCache[cacheKey] = false

		return nil
	end

	Ext.worldCache[cacheKey] = items

	return items
end

function MapUtils:GetExternalMinimapPins(mapID)
	if mapID == nil or #Ext.order == 0 then return nil end
	local state = MapUtils:GetExternalMinimapState()
	if state == "" then return nil end
	local cacheKey = format("%d:%s:%d", mapID, state, Ext.version)
	local cached = Ext.minimapCache[cacheKey]
	if cached ~= nil then return cached or nil end

	local list = {}
	for _, id in ipairs(Ext.order) do
		local ext = Ext.byID[id]
		if ext ~= nil and ext.getPins ~= nil and MapUtils:IsExternalPinCategoryShownOnMinimap(id) then
			local rawList = Ext.CallGetPins(ext, mapID, true)
			if rawList ~= nil then
				for _, raw in ipairs(rawList) do
					local entry = Ext.BuildEntry(ext, raw, mapID)
					if entry ~= nil then tinsert(list, entry) end
				end
			end
		end
	end

	if #list == 0 then
		Ext.minimapCache[cacheKey] = false

		return nil
	end

	Ext.minimapCache[cacheKey] = list

	return list
end

function MapUtils:AddExternalPinTooltip(entry, mapID)
	local ext = entry.ext
	if ext ~= nil and ext.onTooltip ~= nil then
		pcall(ext.onTooltip, GameTooltip, entry, mapID)

		return
	end

	GameTooltip:AddLine(entry.name or (ext and ext.label) or "", 1, 1, 1)
	if entry.subtitle ~= nil and entry.subtitle ~= "" then GameTooltip:AddLine(entry.subtitle, 0.6, 0.6, 0.6) end
	if type(entry.lines) == "table" then
		for _, line in ipairs(entry.lines) do
			if type(line) == "table" then
				GameTooltip:AddLine(line[1], line[2], line[3], line[4], line[5])
			elseif type(line) == "string" then
				GameTooltip:AddLine(line, 1, 0.82, 0)
			end
		end
	end
end

function MapUtils:NotifyExternalPinChange(id)
	local ext = Ext.byID[id]
	if ext == nil then return end
	Ext.BumpVersion()
	if ext.getPins ~= nil and MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end
	if ext.onChange ~= nil then pcall(ext.onChange, id) end
end

local API = {
	version = 1,
}

function API.RegisterPinCategory(id, def)
	if type(id) ~= "string" or id == "" or type(def) ~= "table" then return false end
	if type(def.label) ~= "string" or def.label == "" then return false end
	local isNew = Ext.byID[id] == nil
	local zoneOnly = def.zoneOnly == true
	local ext = {
		id = id,
		key = "EXT_" .. id,
		kind = "ext:" .. id,
		label = def.label,
		icon = def.icon,
		atlas = Ext.BuildAtlasList(def),
		zoneOnly = zoneOnly,
		defaultZone = def.defaultZone ~= false,
		defaultWorld = not zoneOnly and def.defaultWorld == true or false,
		minimap = def.minimap == true or def.defaultMinimap ~= nil,
		defaultMinimap = def.defaultMinimap ~= false,
		pinSize = tonumber(def.pinSize),
		available = type(def.available) == "function" and def.available or nil,
		onChange = type(def.onChange) == "function" and def.onChange or nil,
		getPins = type(def.getPins) == "function" and def.getPins or nil,
		onTooltip = type(def.onTooltip) == "function" and def.onTooltip or nil,
		onClick = type(def.onClick) == "function" and def.onClick or nil,
		getClickHints = type(def.getClickHints) == "function" and def.getClickHints or nil,
	}

	Ext.byID[id] = ext
	if isNew then tinsert(Ext.order, id) end
	Ext.RegisterVisibility(ext)
	Ext.BumpVersion()
	if MapUtils.RegisterExternalPinToggle ~= nil then MapUtils:RegisterExternalPinToggle(ext) end
	if ext.getPins ~= nil and MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end

	return true
end

function API.UnregisterPinCategory(id)
	local ext = Ext.byID[id]
	if ext == nil then return false end
	Ext.byID[id] = nil
	for index, existingID in ipairs(Ext.order) do
		if existingID == id then
			tremove(Ext.order, index)
			break
		end
	end

	Ext.UnregisterVisibility(ext)
	Ext.BumpVersion()
	if MapUtils.UnregisterExternalPinToggle ~= nil then MapUtils:UnregisterExternalPinToggle(id) end
	if ext.getPins ~= nil and MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end

	return true
end

function API.IsPinCategoryShown(id, mapID)
	return MapUtils:IsExternalPinCategoryShown(id, mapID)
end

function API.IsPinCategoryShownOnMinimap(id)
	return MapUtils:IsExternalPinCategoryShownOnMinimap(id)
end

function API.RefreshPinCategory(id)
	if id ~= nil and Ext.byID[id] == nil then return false end
	Ext.BumpVersion()
	if MapUtils.RefreshPinToggles ~= nil then MapUtils:RefreshPinToggles() end
	if MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end

	return true
end

MapUtils.API = API
_G["MapUtilsAPI"] = API
