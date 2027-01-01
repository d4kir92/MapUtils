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

function Ext.HasCycle(id, parentID)
	local cur = parentID
	local steps = 0
	while cur ~= nil and steps < 32 do
		if cur == id then return true end
		local node = Ext.byID[cur]
		cur = node and node.parent or nil
		steps = steps + 1
	end

	return false
end

function Ext.IsRoot(ext)
	if ext == nil then return false end

	return ext.parent == nil or Ext.byID[ext.parent] == nil
end

function Ext.GetChildren(parentID)
	local list = {}
	for _, id in ipairs(Ext.order) do
		local ext = Ext.byID[id]
		if ext ~= nil and ext.parent == parentID then tinsert(list, ext) end
	end

	return list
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
	local fallbackIcon = (ext.atlas ~= nil and MapUtils.FindAtlas ~= nil and MapUtils:FindAtlas(ext.atlas)) or ext.icon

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
		icon = raw.icon or fallbackIcon,
		data = raw.data,
		raw = raw,
	}
end

function Ext.CallGetPins(ext, mapID, isMinimap)
	local ok, rawList = pcall(ext.getPins, mapID, isMinimap)
	if not ok or type(rawList) ~= "table" then return nil end

	return rawList
end

function Ext.AreAncestorsShown(ext, mapID, isMinimap)
	local cur = ext and ext.parent or nil
	local steps = 0
	while cur ~= nil and steps < 32 do
		local parent = Ext.byID[cur]
		if parent == nil then break end
		if not Ext.IsAvailable(parent) then return false end
		if isMinimap then
			if not MapUtils:IsPinCategoryEnabled(parent.key) or MapUtils:ArePinsHidden() then return false end
			if not MapUtils:GetPinScopeSetting(parent.key, parent.defaultZone, false) then return false end
		elseif not MapUtils:IsPinShownOnMap(parent.key, parent.defaultZone, mapID) then
			return false
		end

		cur = parent.parent
		steps = steps + 1
	end

	return true
end

function Ext.EnableAncestors(ext, azeroth)
	local cur = ext and ext.parent or nil
	local steps = 0
	while cur ~= nil and steps < 32 do
		local parent = Ext.byID[cur]
		if parent == nil then break end
		MAUTTAB = MAUTTAB or {}
		if azeroth and not parent.zoneOnly then
			if not MapUtils:GetPinScopeSetting(parent.key, parent.defaultZone, true) then MapUtils:SetPinAzerothShown(parent.key, parent.defaultZone, true) end
		elseif not MapUtils:GetPinScopeSetting(parent.key, parent.defaultZone, false) then
			MapUtils:KeepPinAzerothState(parent.key, parent.defaultZone)
			MapUtils:SV(MAUTTAB, parent.key, true)
		end

		cur = parent.parent
		steps = steps + 1
	end
end

function Ext.NotifySubtree(ext, visited)
	if ext == nil or visited[ext.id] then return end
	visited[ext.id] = true
	if ext.onChange ~= nil then pcall(ext.onChange, ext.id) end
	for _, child in ipairs(Ext.GetChildren(ext.id)) do
		Ext.NotifySubtree(child, visited)
	end
end

function MapUtils:GetExternalPinCategories()
	local list = {}
	for _, id in ipairs(Ext.order) do
		local ext = Ext.byID[id]
		if ext ~= nil and Ext.IsRoot(ext) then tinsert(list, ext) end
	end

	return list
end

function MapUtils:GetExternalPinMenuNodes(parentID)
	local children = Ext.GetChildren(parentID)
	if #children == 0 then return nil end
	local nodes = {}
	for _, child in ipairs(children) do
		if Ext.IsAvailable(child) then
			local cur = child
			local sub = MapUtils:GetExternalPinMenuNodes(cur.id)
			tinsert(nodes, {
				id = cur.id,
				key = cur.key,
				label = cur.label,
				external = true,
				atlas = cur.atlas,
				file = cur.icon,
				zoneOnly = cur.zoneOnly,
				isGroup = sub ~= nil and #sub > 0,
				getChecked = function(azeroth) return MapUtils:GetPinScopeSetting(cur.key, cur.defaultZone, azeroth == true) end,
				toggle = function(mouseButton)
					local azeroth = mouseButton == "RightButton" and not cur.zoneOnly
					local nextVal = not MapUtils:GetPinScopeSetting(cur.key, cur.defaultZone, azeroth)
					if azeroth then
						MapUtils:SetPinAzerothShown(cur.key, cur.defaultZone, nextVal)
					else
						MapUtils:KeepPinAzerothState(cur.key, cur.defaultZone)
						MAUTTAB = MAUTTAB or {}
						MapUtils:SV(MAUTTAB, cur.key, nextVal)
					end

					if nextVal then Ext.EnableAncestors(cur, azeroth) end
					MapUtils:NotifyExternalPinChange(cur.id)
					if MapUtils.RefreshPinToggleIcons ~= nil then MapUtils:RefreshPinToggleIcons() end
				end,
				children = sub,
			})
		end
	end

	if #nodes == 0 then return nil end

	return nodes
end

function MapUtils:ResetExternalPinChildrenDefaults(parentID)
	MAUTTAB = MAUTTAB or {}
	for _, child in ipairs(Ext.GetChildren(parentID)) do
		MAUTTAB[child.key] = child.defaultZone
		MAUTTAB[child.key .. "_AZEROTH"] = nil
		MapUtils:ResetExternalPinChildrenDefaults(child.id)
	end
end

function MapUtils:GetExternalPinsVersion()
	return Ext.version
end

function MapUtils:IsExternalPinCategoryShown(id, mapID)
	local ext = Ext.byID[id]
	if not Ext.IsAvailable(ext) then return false end
	if not Ext.AreAncestorsShown(ext, mapID, false) then return false end

	return MapUtils:IsPinShownOnMap(ext.key, ext.defaultZone, mapID)
end

function MapUtils:IsExternalPinCategoryShownOnMinimap(id)
	local ext = Ext.byID[id]
	if ext == nil or not ext.minimap or not Ext.IsAvailable(ext) then return false end
	if not Ext.AreAncestorsShown(ext, nil, true) then return false end
	if not MapUtils:IsPinCategoryEnabled(ext.key) or MapUtils:ArePinsHidden() then return false end

	return MapUtils:GetConfig(ext.key .. "_MINIMAP", ext.defaultMinimap) == true and MapUtils:GetPinScopeSetting(ext.key, ext.defaultZone, false)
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
	local oneMap = MapUtils.IsOneMap ~= nil and MapUtils:IsOneMap() and MapUtils.IsZoneDetailMap ~= nil and MapUtils:IsZoneDetailMap(mapID) == true
	local space = oneMap and MapUtils:GetZoneDetailSpace() or 0
	local cacheKey = format("%d:%s:%d:%d:%d", mapID, state, Ext.version, oneMap and 1 or 0, space or 0)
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

	local azeroth = not oneMap and MapUtils:IsAzerothMap(mapID)
	if (oneMap or azeroth) and C_Map ~= nil and C_Map.GetMapRectOnMap ~= nil then
		local targetSpace = oneMap and space or mapID
		local hostLeft, hostRight, hostTop, hostBottom = 0, 1, 0, 1
		if mapID ~= targetSpace then hostLeft, hostRight, hostTop, hostBottom = C_Map.GetMapRectOnMap(mapID, targetSpace) end
		if hostLeft ~= nil and hostRight > hostLeft and hostBottom > hostTop then
			local hostW, hostH = hostRight - hostLeft, hostBottom - hostTop
			local sources = oneMap and MapUtils:GetZoneDetailSources() or MapUtils:GetAzerothPinSources(mapID)
			for _, sourceID in ipairs(sources or {}) do
				if sourceID ~= mapID then Ext.AppendProjectedSource(items, active, sourceID, targetSpace, hostLeft, hostTop, hostW, hostH) end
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
	if MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end
	Ext.NotifySubtree(ext, {})
end

local API = {
	version = 2,
}

local function RegisterInternal(id, def, silent)
	if type(id) ~= "string" or id == "" or type(def) ~= "table" then return false end
	if type(def.label) ~= "string" or def.label == "" then return false end
	local parentID = type(def.parent) == "string" and def.parent ~= "" and def.parent or nil
	if parentID ~= nil and Ext.HasCycle(id, parentID) then parentID = nil end
	local isNew = Ext.byID[id] == nil
	local zoneOnly = def.zoneOnly == true
	local ext = {
		id = id,
		parent = parentID,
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
	if type(def.children) == "table" then
		for _, childDef in ipairs(def.children) do
			if type(childDef) == "table" and type(childDef.id) == "string" and childDef.id ~= "" then
				local childCopy = {}
				for k, v in pairs(childDef) do
					childCopy[k] = v
				end

				childCopy.parent = id
				if childCopy.zoneOnly == nil and zoneOnly then childCopy.zoneOnly = true end
				RegisterInternal(childDef.id, childCopy, true)
			end
		end
	end

	if not silent then
		Ext.BumpVersion()
		if MapUtils.SyncExternalPinToggles ~= nil then
			MapUtils:SyncExternalPinToggles()
		elseif MapUtils.RegisterExternalPinToggle ~= nil and Ext.IsRoot(ext) then
			MapUtils:RegisterExternalPinToggle(ext)
		end

		if MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end
	end

	return true
end

function API.RegisterPinCategory(id, def)
	return RegisterInternal(id, def, false)
end

local function UnregisterInternal(id, silent)
	local ext = Ext.byID[id]
	if ext == nil then return false end
	for _, child in ipairs(Ext.GetChildren(id)) do
		UnregisterInternal(child.id, true)
	end

	Ext.byID[id] = nil
	for index, existingID in ipairs(Ext.order) do
		if existingID == id then
			tremove(Ext.order, index)
			break
		end
	end

	Ext.UnregisterVisibility(ext)
	if not silent then
		Ext.BumpVersion()
		if MapUtils.SyncExternalPinToggles ~= nil then
			MapUtils:SyncExternalPinToggles()
		elseif MapUtils.UnregisterExternalPinToggle ~= nil then
			MapUtils:UnregisterExternalPinToggle(id)
		end

		if MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end
	end

	return true
end

function API.UnregisterPinCategory(id)
	return UnregisterInternal(id, false)
end

function API.IsPinCategoryShown(id, mapID)
	return MapUtils:IsExternalPinCategoryShown(id, mapID)
end

function API.IsPinCategoryShownOnMinimap(id)
	return MapUtils:IsExternalPinCategoryShownOnMinimap(id)
end

function API.SetPinCategoryShown(id, shown, worldScope)
	local ext = Ext.byID[id]
	if ext == nil then return false end
	if worldScope == true and ext.zoneOnly then return false end
	local azeroth = worldScope == true
	local val = shown == true
	if azeroth then
		MapUtils:SetPinAzerothShown(ext.key, ext.defaultZone, val)
	else
		MapUtils:KeepPinAzerothState(ext.key, ext.defaultZone)
		MAUTTAB = MAUTTAB or {}
		MapUtils:SV(MAUTTAB, ext.key, val)
	end

	if val then Ext.EnableAncestors(ext, azeroth) end
	MapUtils:NotifyExternalPinChange(id)
	if MapUtils.RefreshPinToggleIcons ~= nil then MapUtils:RefreshPinToggleIcons() end

	return true
end

function API.GetPinCategoryChildren(id)
	local ids = {}
	for _, child in ipairs(Ext.GetChildren(id)) do
		tinsert(ids, child.id)
	end

	return ids
end

function API.RefreshPinCategory(id)
	if id ~= nil and Ext.byID[id] == nil then return false end
	Ext.BumpVersion()
	if MapUtils.RefreshPinToggles ~= nil then MapUtils:RefreshPinToggles() end
	if MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end

	return true
end

function API.SetMap3DMediaPath(path)
	if MapUtils.SetMap3DMediaPath == nil then return false end
	MapUtils:SetMap3DMediaPath(path)

	return true
end

function API.AddMap3DBlock(dataFlavor, instance, block)
	if MapUtils.AddMap3DBlock == nil then return false end
	MapUtils:AddMap3DBlock(dataFlavor, instance, block)

	return true
end

MapUtils.API = API
_G["MapUtilsAPI"] = API
