local _, MapUtils = ...
local WORLD = 947
local ZEPHRAS = 2521
local CONTINENTS = {1414, 1415, 1945}
local SPACE_OF = {
	[1414] = WORLD,
	[1415] = WORLD,
	[1945] = 1945
}
local STANDALONE_ZONES = {
	[ZEPHRAS] = true
}
if MapUtils.GetFlavor ~= nil and MapUtils:GetFlavor() == "forever" then
	tinsert(CONTINENTS, ZEPHRAS)
	SPACE_OF[ZEPHRAS] = ZEPHRAS
end
local MODE_OFF = "OFF"
local MODE_AREAS = "AREAS"
local MODE_FULL = "FULL"
local SAMPLE_STEPS = 9
local FRAME_LEVEL_OFFSET = 5
local NO_TINT = {1, 1, 1, 1}
local MASK_PATH = "Interface\\AddOns\\MapUtils\\media\\zonemasks\\"
local EDGE_PATH = MASK_PATH .. "edge"
local TERRAIN_FADE_START = 200
local TERRAIN_FADE_DEFAULT_END = 500
local TERRAIN_FADE_END = 800
local ROUND_PATH = MASK_PATH .. "round"
local TILE_SHIFTS = {
	["tbc"] = {
		[1414530] = {165.6, 0}
	}
}
local ART_SHIFTS = {
	["tbc"] = {
		[1943] = -0.061,
		[1947] = -0.235,
		[1950] = -0.0761
	}
}
local CITY_MAPS = {
	[1453] = true,
	[1454] = true,
	[1455] = true,
	[1456] = true,
	[1457] = true,
	[1458] = true,
	[1947] = true,
	[1954] = true,
	[1955] = true
}
local CITY_ZONES = {
	[1453] = 1429,
	[1454] = 1411,
	[1455] = 1426,
	[1456] = 1412,
	[1457] = 1438,
	[1458] = 1420,
	[1947] = 1943,
	[1954] = 1941,
	[1955] = 1952
}
local UNDERGROUND = {
	[1455] = {"ironforge-detail", -4350, -600},
	[1458] = {"undercity-detail", 2124, 924}
}
local HIGHLIGHT_CLIP = {
	[1941] = true,
	[1942] = true,
	[1957] = true
}
local CITY_RING = {0.5, 0.75, 1}
local CITY_RING_STEPS = 16
local container = nil
local zones = {}
local cities = {}
local hiddenMaskGroups = {}
local maskFiles = {}

local function IsMapMaskGroupHidden(group)
	return hiddenMaskGroups[group] == true
end
local mapMasks = setmetatable({}, {__mode = "k"})

local function IsMapMaskHidden(mask)
	return IsMapMaskGroupHidden(mask.mapMaskGroup) or maskFiles[mask.mapMaskFile] == true
end

local function SyncMapMask(texture, masks, mask)
	local attached = not IsMapMaskHidden(mask)
	if attached == masks[mask] then return end
	if attached then
		texture:AddMaskTexture(mask)
	else
		texture:RemoveMaskTexture(mask)
	end

	masks[mask] = attached
end

local function SetMapMaskTexture(mask, file, wrap)
	local wasHidden = IsMapMaskHidden(mask)
	mask.mapMaskFile = file
	if maskFiles[file] == nil then
		maskFiles[file] = false
		MapUtils.debugMaskFileRevision = (MapUtils.debugMaskFileRevision or 0) + 1
	end

	mask:SetTexture(file, wrap, wrap)
	if wasHidden == IsMapMaskHidden(mask) then return end
	for texture, masks in pairs(mapMasks) do
		if masks[mask] ~= nil then SyncMapMask(texture, masks, mask) end
	end
end

local function AddMapMask(texture, mask)
	local masks = mapMasks[texture]
	if masks == nil then
		masks = {}
		mapMasks[texture] = masks
	end

	if masks[mask] == nil then masks[mask] = false end
	SyncMapMask(texture, masks, mask)
end

local function RemoveMapMask(texture, mask)
	local masks = mapMasks[texture]
	if masks == nil then return end
	if masks[mask] then texture:RemoveMaskTexture(mask) end
	masks[mask] = nil
end

function MapUtils:IsDebugMapMaskGroupHidden(group)
	return IsMapMaskGroupHidden(group)
end

function MapUtils:SetDebugMapMaskGroupsHidden(groups, hidden)
	local changed = {}
	for _, group in ipairs(groups) do
		hiddenMaskGroups[group] = hidden and true or nil
		changed[group] = true
	end

	for texture, masks in pairs(mapMasks) do
		for mask in pairs(masks) do
			if changed[mask.mapMaskGroup] then SyncMapMask(texture, masks, mask) end
		end
	end
end

function MapUtils:SetDebugMapMaskFileHidden(file, hidden)
	maskFiles[file] = hidden
	for texture, masks in pairs(mapMasks) do
		for mask in pairs(masks) do
			if mask.mapMaskFile == file then SyncMapMask(texture, masks, mask) end
		end
	end
end

local unders = {}
local masks = {}
local hooked = false
local preload = {}
local base = {
	["continents"] = {},
	["world"] = {},
	["worldText"] = {},
	["extra"] = {},
	["extraData"] = {}
}

base.fade = {
	["detail"] = 1,
	["continent"] = 0,
	["continentRange"] = {1.05, 1.1},
	["detailRange"] = {1.6, 2.6},
	["round"] = 50
}

local function NewArt(mapID)
	base.artCount = (base.artCount or 0) + 1
	local frame = CreateFrame("FRAME", nil, container)
	frame:SetAlpha(base.fade.detail)
	local edge = frame:CreateMaskTexture()
	edge.mapMaskGroup = mapID
	SetMapMaskTexture(edge, EDGE_PATH, "CLAMPTOBLACKADDITIVE")
	edge:SetAllPoints(frame)

	return {
		["frame"] = frame,
		["edge"] = edge,
		["textures"] = {},
		["count"] = 0
	}
end

local function GetZone(mapID)
	local zone = zones[mapID]
	if zone == nil then
		zone = NewArt(mapID)
		zones[mapID] = zone
	end

	return zone
end

local function GetUnder(mapID)
	local under = unders[mapID]
	if under == nil then
		under = NewArt(mapID)
		unders[mapID] = under
	end

	return under
end

local function GetCity(mapID)
	local city = cities[mapID]
	if city == nil then
		city = NewArt(mapID)
		city.mask = city.frame:CreateMaskTexture()
		city.mask.mapMaskGroup = mapID
		city.maskPath = CITY_MAPS[mapID] and MASK_PATH .. "city_" .. mapID or ROUND_PATH
		SetMapMaskTexture(city.mask, city.maskPath, "CLAMPTOBLACKADDITIVE")
		city.mask:SetAllPoints(city.frame)
		city.masked = true
		cities[mapID] = city
	end

	return city
end

local function ClearZone(zone)
	for i = 1, zone.count do
		local texture = zone.textures[i]
		texture.cullWanted = false
		texture.culled = false
		texture:Hide()
	end

	zone.count = 0
	zone.frame:Hide()
end

local function ClearAll()
	for _, zone in pairs(zones) do
		ClearZone(zone)
	end

	for _, under in pairs(unders) do
		ClearZone(under)
	end

	for _, city in pairs(cities) do
		ClearZone(city)
	end

	if container then container:Hide() end
end

local function AcquireTexture(zone)
	zone.count = zone.count + 1
	local texture = zone.textures[zone.count]
	if texture == nil then
		texture = zone.frame:CreateTexture(nil, "ARTWORK")
		zone.textures[zone.count] = texture
		AddMapMask(texture, zone.edge)
		if zone.masked then AddMapMask(texture, zone.mask) end
		if zone.hmasked then AddMapMask(texture, zone.hmask) end
	end

	return texture
end

local function GetFileSize(pixels)
	local size = 16
	while size < pixels do
		size = size * 2
	end

	return size
end

local function GetTileSize(total, tile, index, count)
	if index < count then return tile, tile end
	local pixels = total % tile
	if pixels == 0 then pixels = tile end

	return pixels, GetFileSize(pixels)
end

local function PlaceTile(zone, fileID, x, y, pixelWidth, pixelHeight, fileWidth, fileHeight, drawLayer, tint)
	local texture = AcquireTexture(zone)
	texture:SetDrawLayer(drawLayer, 0)
	texture:SetTexture(fileID, nil, nil, "TRILINEAR")
	texture:SetTexCoord(0, pixelWidth / fileWidth, 0, pixelHeight / fileHeight)
	texture:SetSize(pixelWidth * zone.scaleX, pixelHeight * zone.scaleY)
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", zone.frame, "TOPLEFT", x * zone.scaleX, -y * zone.scaleY)
	texture:SetDesaturated(tint[5] == true)
	texture:SetVertexColor(tint[1], tint[2], tint[3], tint[4])
	texture.cullWanted = true
	texture.culled = false
	texture:Show()
end

local function DrawBase(zone, mapID, layer)
	local files = C_Map.GetMapArtLayerTextures(mapID, 1)
	if files == nil then return end
	local cols = math.ceil(layer.layerWidth / layer.tileWidth)
	local rows = math.ceil(layer.layerHeight / layer.tileHeight)
	for row = 1, rows do
		local pixelHeight, fileHeight = GetTileSize(layer.layerHeight, layer.tileHeight, row, rows)
		for col = 1, cols do
			local fileID = files[(row - 1) * cols + col]
			if fileID ~= nil then
				local pixelWidth, fileWidth = GetTileSize(layer.layerWidth, layer.tileWidth, col, cols)
				PlaceTile(zone, fileID, layer.tileWidth * (col - 1), layer.tileHeight * (row - 1), pixelWidth, pixelHeight, fileWidth, fileHeight, "BACKGROUND", NO_TINT)
			end
		end
	end
end

local function DrawOverlays(zone, mapID, layer)
	local artID = C_Map.GetMapArtID(mapID)
	local overlays = artID and MapUtils.GetRevealOverlays and MapUtils:GetRevealOverlays(artID)
	if overlays == nil then return end
	local explored = {}
	local exploredTextures = C_MapExplorationInfo.GetExploredMapTextures(mapID)
	if exploredTextures ~= nil then
		for _, info in ipairs(exploredTextures) do
			explored[info.offsetX .. ":" .. info.offsetY] = true
		end
	end

	local tint = MapUtils.GetRevealTint and MapUtils:GetRevealTint(mapID)
	for _, overlay in ipairs(overlays) do
		local isExplored = explored[overlay.offsetX .. ":" .. overlay.offsetY] == true
		local overlayTint = isExplored and NO_TINT or tint
		if overlayTint ~= nil then
			local wide = math.ceil(overlay.width / layer.tileWidth)
			local tall = math.ceil(overlay.height / layer.tileHeight)
			for row = 1, tall do
				local pixelHeight, fileHeight = GetTileSize(overlay.height, layer.tileHeight, row, tall)
				for col = 1, wide do
					local fileID = overlay.files[(row - 1) * wide + col]
					if fileID ~= nil then
						local pixelWidth, fileWidth = GetTileSize(overlay.width, layer.tileWidth, col, wide)
						PlaceTile(zone, fileID, overlay.offsetX + layer.tileWidth * (col - 1), overlay.offsetY + layer.tileHeight * (row - 1), pixelWidth, pixelHeight, fileWidth, fileHeight, "ARTWORK", overlayTint)
					end
				end
			end
		end
	end
end

local function GetMaskName(fileID)
	local flavor = MapUtils.GetRevealFlavor ~= nil and MapUtils:GetRevealFlavor()
	local files = flavor and MapUtils.ZONEMASKFILES and MapUtils.ZONEMASKFILES[flavor]
	local name = files and files[fileID]
	if name ~= nil then return name or nil end
	if MapUtils.ZONEMASKS and MapUtils.ZONEMASKS[fileID] then return tostring(fileID) end

	return nil
end

local function RectOn(mapID, space)
	if mapID == space then return 0, 1, 0, 1 end

	return C_Map.GetMapRectOnMap(mapID, space)
end

local function FindHighlight(continentID, mapID, left, right, top, bottom)
	for i = 0, SAMPLE_STEPS * SAMPLE_STEPS - 1 do
		local step = (i % 2 == 0) and (i / 2) or (SAMPLE_STEPS * SAMPLE_STEPS - 1 - (i - 1) / 2)
		local x = left + (right - left) * ((step % SAMPLE_STEPS) + 0.5) / SAMPLE_STEPS
		local y = top + (bottom - top) * (math.floor(step / SAMPLE_STEPS) + 0.5) / SAMPLE_STEPS
		local info = C_Map.GetMapInfoAtPosition(continentID, x, y)
		if info ~= nil and (info.mapID == mapID or (MapUtils.IsMapInside ~= nil and MapUtils.IsMapInside(info.mapID, mapID))) then
			local fileDataID, _, texPercentageX, texPercentageY, textureX, textureY, scrollChildX, scrollChildY = C_Map.GetMapHighlightInfoAtPosition(continentID, x, y)
			local file = fileDataID and GetMaskName(fileDataID)
			if file and textureX > 0 and textureY > 0 and texPercentageX > 0 and texPercentageY > 0 then
				return {
					["file"] = file,
					["x"] = scrollChildX,
					["y"] = scrollChildY,
					["width"] = textureX / texPercentageX,
					["height"] = textureY / texPercentageY
				}
			end

			return false
		end
	end

	return false
end

local function GetHighlight(continentID, mapID, left, right, top, bottom)
	local key = continentID .. ":" .. mapID
	if masks[key] == nil then masks[key] = FindHighlight(continentID, mapID, left, right, top, bottom) end

	return masks[key]
end

local function SetMasked(zone, masked)
	if zone.masked == masked then return end
	zone.masked = masked
	for i = 1, #zone.textures do
		if masked then
			AddMapMask(zone.textures[i], zone.mask)
		else
			RemoveMapMask(zone.textures[i], zone.mask)
		end
	end
end

local function SetHighlightMasked(zone, masked)
	if zone.hmasked == masked then return end
	zone.hmasked = masked
	for i = 1, #zone.textures do
		if masked then
			AddMapMask(zone.textures[i], zone.hmask)
		else
			RemoveMapMask(zone.textures[i], zone.hmask)
		end
	end
end

local function ApplyMask(zone, highlight, left, top, width, height)
	if zone.hmask == nil then zone.hmask = zone.frame:CreateMaskTexture() end
	SetHighlightMasked(zone, true)
	zone.hmask.mapMaskGroup = zone.edge.mapMaskGroup
	zone.highlightPath = MASK_PATH .. highlight.file
	SetMapMaskTexture(zone.hmask, zone.highlightPath, "CLAMPTOBLACKADDITIVE")
	zone.hmask:SetSize(highlight.width * width, highlight.height * height)
	zone.hmask:ClearAllPoints()
	zone.hmask:SetPoint("TOPLEFT", zone.frame, "TOPLEFT", (highlight.x - left) * width, -(highlight.y - top) * height)
end

local function GetArtMask(mapID)
	local flavor = MapUtils.GetRevealFlavor ~= nil and MapUtils:GetRevealFlavor()
	local list = flavor and MapUtils.ZONEARTMASKS and MapUtils.ZONEARTMASKS[flavor]
	local artID = list and C_Map.GetMapArtID(mapID)

	return artID and list[artID] or nil
end

local function ArtRect(mapID, space)
	local left, right, top, bottom = RectOn(mapID, space)
	if left == nil then return nil end
	local flavorShifts = ART_SHIFTS[MapUtils:GetFlavor() or ""]
	local shift = flavorShifts and flavorShifts[mapID] and flavorShifts[mapID] * (bottom - top) or 0

	return left, right, top + shift, bottom + shift, shift
end

local function DrawZone(continentID, continentRect, mapID, mode, width, height)
	local left, right, top, bottom, shift = ArtRect(mapID, container.space)
	if left == nil or right <= left or bottom <= top then return end
	local layers = C_Map.GetMapArtLayers(mapID)
	local layer = layers and layers[1]
	if layer == nil or layer.layerWidth == nil or layer.layerWidth <= 0 or layer.layerHeight <= 0 then return end
	local zone = GetZone(mapID)
	zone.continent = base.continents[continentID]
	local frameWidth = (right - left) * width
	local frameHeight = (bottom - top) * height
	zone.scaleX = frameWidth / layer.layerWidth
	zone.scaleY = frameHeight / layer.layerHeight
	zone.frame:ClearAllPoints()
	zone.frame:SetPoint("TOPLEFT", container, "TOPLEFT", left * width, -top * height)
	zone.frame:SetSize(frameWidth, frameHeight)
	local standalone = mapID == continentID and STANDALONE_ZONES[mapID] == true
	local highlight = false
	local artMask = not standalone and mode == MODE_FULL and GetArtMask(mapID)
	if not standalone and mode == MODE_FULL and (not artMask or HIGHLIGHT_CLIP[mapID]) then
		local l, r, t, b = C_Map.GetMapRectOnMap(mapID, continentID)
		if l ~= nil and r > l and b > t then highlight = GetHighlight(continentID, mapID, l, r, t, b) end
	end

	if artMask then
		if zone.mask == nil then zone.mask = zone.frame:CreateMaskTexture() end
		zone.mask.mapMaskGroup = mapID
		SetMasked(zone, true)
		zone.maskPath = MASK_PATH .. artMask
		SetMapMaskTexture(zone.mask, zone.maskPath, "CLAMPTOBLACKADDITIVE")
		zone.mask:ClearAllPoints()
		zone.mask:SetAllPoints(zone.frame)
	else
		SetMasked(zone, false)
	end

	if not highlight then
		SetHighlightMasked(zone, false)
	else
		local continentWidth, continentHeight = continentRect[2] - continentRect[1], continentRect[4] - continentRect[3]
		ApplyMask(
			zone,
			{
				["file"] = highlight.file,
				["x"] = continentRect[1] + highlight.x * continentWidth,
				["y"] = continentRect[3] + highlight.y * continentHeight + shift,
				["width"] = highlight.width * continentWidth,
				["height"] = highlight.height * continentHeight
			},
			left,
			top,
			width,
			height
		)
	end

	if artMask or highlight then
		DrawBase(zone, mapID, layer)
		local geometry = base.continents[continentID] and base.continents[continentID].maskGeometry
		if geometry ~= nil then
			local under = GetUnder(mapID)
			under.continent = zone.continent
			if under.mask == nil then under.mask = under.frame:CreateMaskTexture() end
			under.mask.mapMaskGroup = WORLD
			under.maskPath = geometry[1]
			SetMapMaskTexture(under.mask, under.maskPath, "CLAMPTOBLACKADDITIVE")
			under.mask:SetSize(geometry[2], geometry[3])
			under.mask:ClearAllPoints()
			under.mask:SetPoint("TOPLEFT", container, "TOPLEFT", geometry[4], geometry[5])
			SetMasked(under, true)
			under.scaleX, under.scaleY = zone.scaleX, zone.scaleY
			under.frame:ClearAllPoints()
			under.frame:SetAllPoints(zone.frame)
			DrawBase(under, mapID, layer)
			under.frame:Show()
		end
	end

	DrawOverlays(zone, mapID, layer)
	zone.frame:Show()
end

local insideCache = {}
local function IsInside(mapID, ancestorID)
	if mapID == nil or ancestorID == nil then return false end
	local cached = insideCache[mapID]
	if cached ~= nil and cached[ancestorID] ~= nil then return cached[ancestorID] end
	local info = C_Map.GetMapInfo(mapID)
	if info == nil then return false end
	local result = false
	local guard = 0
	while info ~= nil and info.parentMapID ~= nil and info.parentMapID > 0 and guard < 10 do
		if info.parentMapID == ancestorID then
			result = true
			break
		end

		info = C_Map.GetMapInfo(info.parentMapID)
		guard = guard + 1
	end

	if cached == nil then
		cached = {}
		insideCache[mapID] = cached
	end

	cached[ancestorID] = result

	return result
end

MapUtils.IsMapInside = IsInside
local function HasArt(mapID)
	local zone = zones[mapID]

	return zone ~= nil and zone.count > 0
end

local function GetContinent(mapID)
	for _, continentID in ipairs(CONTINENTS) do
		if mapID == continentID or IsInside(mapID, continentID) then return continentID end
	end

	return nil
end

function MapUtils:GetDebugMapMaskFiles()
	local files = {}
	local function Add(file)
		if file == nil or files[file] then return end
		local name = type(file) == "number" and tostring(file) or file:match("[^\\]+$") .. ".blp"
		files[file] = {file = file, name = name, hidden = maskFiles[file] == true}
	end

	Add(EDGE_PATH)
	Add(ROUND_PATH)
	for file in pairs(maskFiles) do Add(file) end
	for mapID in pairs(CITY_MAPS) do Add(MASK_PATH .. "city_" .. mapID) end
	local flavor = self.GetRevealFlavor and self:GetRevealFlavor()
	for fileID in pairs(self.ZONEMASKS or {}) do
		local name = GetMaskName(fileID)
		if name then Add(MASK_PATH .. name) end
	end

	for _, name in pairs(self.ZONEMASKFILES and self.ZONEMASKFILES[flavor] or {}) do
		if name then Add(MASK_PATH .. name) end
	end

	for _, name in pairs(self.ZONEARTMASKS and self.ZONEARTMASKS[flavor] or {}) do
		Add(MASK_PATH .. name)
	end

	local list = {}
	for _, entry in pairs(files) do tinsert(list, entry) end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

function MapUtils:GetDebugMapMaskZones()
	local list, seen = {}, {}
	local function Add(info)
		if info == nil or seen[info.mapID] then return end
		seen[info.mapID] = true
		tinsert(list, info)
	end

	for _, continentID in ipairs(CONTINENTS) do
		for _, info in ipairs(C_Map.GetMapChildrenInfo(continentID, Enum.UIMapType.Zone, true) or {}) do
			Add(info)
		end
	end

	for mapID in pairs(CITY_MAPS) do
		Add(C_Map.GetMapInfo(mapID))
	end

	table.sort(list, function(a, b)
		if a.name == b.name then return a.mapID < b.mapID end
		return a.name < b.name
	end)
	return list
end

function MapUtils:GetMapMaskFilename(mapID)
	if mapID == nil then return nil end
	if CITY_MAPS[mapID] then return "city_" .. mapID .. ".blp" end

	local artMask = GetArtMask(mapID)
	if artMask then return artMask .. ".blp" end

	local continentID = GetContinent(mapID)
	if continentID == nil then return nil end
	local left, right, top, bottom = C_Map.GetMapRectOnMap(mapID, continentID)
	if left == nil or right <= left or bottom <= top then return nil end

	local highlight = GetHighlight(continentID, mapID, left, right, top, bottom)
	return highlight and (highlight.file .. ".blp") or nil
end

function MapUtils:GetMapMaskFilenamesAtCursor(mapID, cursorX, cursorY)
	local files, seen = {}, {}
	local function ContainsCursor(region, scale)
		local left, bottom, width, height = region:GetRect()
		local x, y = cursorX / scale, cursorY / scale
		return left ~= nil and x >= left and x <= left + width and y >= bottom and y <= bottom + height
	end

	local function AddMask(path, region, scale)
		if IsMapMaskHidden(region) then return end
		local name = path:match("[^\\]+$") .. ".blp"
		if not seen[name] and ContainsCursor(region, scale) then
			seen[name] = true
			tinsert(files, name)
		end
	end

	if container and container:IsVisible() then
		for _, group in ipairs({cities, zones, unders}) do
			for _, art in pairs(group) do
				local scale = art.frame:GetEffectiveScale()
				if art.count > 0 and art.frame:IsVisible() and ContainsCursor(art.frame, scale) then
					if art.masked then AddMask(art.maskPath, art.mask, scale) end
					if art.hmasked then AddMask(art.highlightPath, art.hmask, scale) end
					AddMask(EDGE_PATH, art.edge, scale)
				end
			end
		end

		local scale = container:GetEffectiveScale()
		for _, entry in pairs(base.continents) do
			if entry.drawn and entry.pool[1] and entry.pool[1]:IsVisible() and ContainsCursor(entry.edge, scale) then
				if entry.maskGeometry then AddMask(entry.maskGeometry[1], entry.mask, scale) end
				AddMask(EDGE_PATH, entry.edge, scale)
			end
		end
	end

	if #files == 0 and not IsMapMaskGroupHidden(mapID) then
		local file = self:GetMapMaskFilename(mapID)
		if file and not maskFiles[MASK_PATH .. file:sub(1, -5)] then tinsert(files, file) end
	end

	table.sort(files)
	return files
end

local function GetSpace(mapID)
	if mapID == WORLD then return WORLD end
	local continentID = mapID and GetContinent(mapID)

	return continentID and SPACE_OF[continentID]
end

local function GetStyle(mapID)
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("MAPWINDOW") then return "MAP" end
	if type(MAUTTAB) ~= "table" then return "MIXED" end
	local zoneStyle = MAUTTAB["MAPSTYLE"] or "MIXED"
	if MapUtils.IsMap3DStyle ~= nil and MapUtils:IsMap3DStyle(zoneStyle) and (MapUtils.HasMap3DData == nil or not MapUtils:HasMap3DData()) then zoneStyle = "MIXED" end
	local cityStyle = MAUTTAB["CITYMAPSTYLE"] or zoneStyle
	if MapUtils.IsMap3DStyle ~= nil and MapUtils:IsMap3DStyle(cityStyle) and (MapUtils.HasMap3DData == nil or not MapUtils:HasMap3DData()) then cityStyle = "MIXED" end
	if mapID == nil or cityStyle == zoneStyle then return zoneStyle end
	if CITY_MAPS[mapID] and cityStyle == "MIXED" and MapUtils.IsMap3DStyle ~= nil and MapUtils:IsMap3DStyle(zoneStyle) then return zoneStyle end

	return CITY_MAPS[mapID] and cityStyle or zoneStyle
end

local function MigrateTerrainFadeDefaults()
	if type(MAUTTAB) ~= "table" or MAUTTAB["TERRAINFADE_DEFAULTS_V3"] == true then return end
	if MAUTTAB["ZONETERRAINFADESTART"] == 100 and MAUTTAB["ZONETERRAINFADEEND"] == 600 or MAUTTAB["ZONETERRAINFADESTART"] == 200 and MAUTTAB["ZONETERRAINFADEEND"] == 350 then
		MAUTTAB["ZONETERRAINFADESTART"] = TERRAIN_FADE_START
		MAUTTAB["ZONETERRAINFADEEND"] = TERRAIN_FADE_DEFAULT_END
	end

	if MAUTTAB["CITYTERRAINFADESTART"] == 100 and MAUTTAB["CITYTERRAINFADEEND"] == 600 or MAUTTAB["CITYTERRAINFADESTART"] == 200 and MAUTTAB["CITYTERRAINFADEEND"] == 350 then
		MAUTTAB["CITYTERRAINFADESTART"] = TERRAIN_FADE_START
		MAUTTAB["CITYTERRAINFADEEND"] = TERRAIN_FADE_DEFAULT_END
	end

	MAUTTAB["TERRAINFADE_DEFAULTS_V3"] = true
end

function MapUtils:GetCityTerrainFadeMode()
	local settings = type(MAUTTAB) == "table" and MAUTTAB or {}
	MigrateTerrainFadeDefaults()
	local mode = settings["CITYTERRAINFADEMODE"]
	if mode == "MAP" or mode == "CUSTOM" then return mode end
	local zoneStart = tonumber(settings["ZONETERRAINFADESTART"]) or TERRAIN_FADE_START
	local zoneEnd = tonumber(settings["ZONETERRAINFADEEND"]) or TERRAIN_FADE_DEFAULT_END
	local cityStart = tonumber(settings["CITYTERRAINFADESTART"]) or TERRAIN_FADE_START
	local cityEnd = tonumber(settings["CITYTERRAINFADEEND"]) or TERRAIN_FADE_DEFAULT_END
	if cityStart ~= zoneStart or cityEnd ~= zoneEnd then return "CUSTOM" end

	return "MAP"
end

function MapUtils:GetTerrainFadeThresholds(city, raw)
	local settings = type(MAUTTAB) == "table" and MAUTTAB or {}
	MigrateTerrainFadeDefaults()
	if city and not raw and MapUtils:GetCityTerrainFadeMode() ~= "CUSTOM" then city = false end
	local prefix = city and "CITYTERRAINFADE" or "ZONETERRAINFADE"
	local start = tonumber(settings[prefix .. "START"]) or TERRAIN_FADE_START
	local finish = tonumber(settings[prefix .. "END"]) or TERRAIN_FADE_DEFAULT_END

	return start, math.max(start + 10, finish)
end

local function GetEmbeddedCityStyle(mapID)
	if not mapID then return nil end
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("MAPWINDOW") then return nil end
	local zoneStyle = GetStyle()
	local style = type(MAUTTAB) == "table" and MAUTTAB["CITYMAPSTYLE"] or zoneStyle
	if style == "MIXED" and MapUtils.IsMap3DStyle ~= nil and MapUtils:IsMap3DStyle(zoneStyle) then return nil end
	if style == zoneStyle then
		if style ~= "MIXED" then return nil end
		local zoneStart, zoneEnd = MapUtils:GetTerrainFadeThresholds(false)
		local cityStart, cityEnd = MapUtils:GetTerrainFadeThresholds(true)
		if zoneStart == cityStart and zoneEnd == cityEnd then return nil end
	end
	if CITY_MAPS[mapID] then return MapUtils:IsOneMap() and style or nil end
	local info = C_Map.GetMapInfo(mapID)
	if info and info.mapType == Enum.UIMapType.Zone or MapUtils:IsOneMap() and GetSpace(mapID) then return style end
end

local function GetMode(mapID)
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("MAPWINDOW") then return MODE_OFF end
	if MapUtils.IsOneMap and MapUtils:IsOneMap() then return MODE_FULL end

	return GetStyle(mapID) == "MAP" and not GetEmbeddedCityStyle(mapID) and not (MapUtils.IsMinimapInteriorsEnabled and MapUtils:IsMinimapInteriorsEnabled()) and MODE_OFF or MODE_AREAS
end

local rectCache = {}
local function ComputeSpaceRect(mapID)
	local space = GetSpace(mapID)
	if space == nil then return nil end
	if mapID == space then return 0, 1, 0, 1 end
	local info = C_Map.GetMapInfo(mapID)
	if info == nil then return nil end
	local continentID = GetContinent(mapID)
	if continentID == nil or (mapID ~= continentID and info.mapType ~= Enum.UIMapType.Zone) then return nil end
	local left, right, top, bottom = C_Map.GetMapRectOnMap(mapID, space)
	if left == nil or right <= left or bottom <= top then return nil end
	local width, height = right - left, bottom - top

	return -left / width, (1 - left) / width, -top / height, (1 - top) / height
end

local function RawSpaceRect(mapID)
	if mapID == nil then return nil end
	local cached = rectCache[mapID]
	if cached == nil then
		local left, right, top, bottom = ComputeSpaceRect(mapID)
		cached = left ~= nil and {left, right, top, bottom} or false
		rectCache[mapID] = cached
	end

	if cached == false then return nil end

	return cached[1], cached[2], cached[3], cached[4]
end

local function GetSpaceRect(mapID)
	if container == nil or container.built == nil or GetSpace(mapID) ~= container.space then return nil end
	if mapID ~= WORLD then
		local continentID = GetContinent(mapID)
		local entry = continentID and base.continents[continentID]
		if not entry or not entry.drawn then return nil end
		local city = cities[mapID]
		if mapID ~= continentID and not HasArt(mapID) and (city == nil or city.count == 0) then return nil end
	end

	return RawSpaceRect(mapID)
end

function MapUtils:IsZoneDetailMap(mapID)
	if not MapUtils:IsOneMap() or mapID == nil or container == nil or container.built == nil then return false end
	local cache = base.detailMapCache
	if cache == nil then
		cache = {}
		base.detailMapCache = cache
	end

	local cached = cache[mapID]
	if cached ~= nil then return cached end
	cached = GetSpaceRect(mapID) ~= nil
	cache[mapID] = cached

	return cached
end

local function DrawnRect(width, height, left, right, top, bottom)
	if left == nil or bottom <= top or container == nil or container.refWidth == nil or container.refHeight == nil or width == nil or width <= 0 or height == nil or height <= 0 then return left, right, top, bottom end
	local span = container.refHeight * (right - left) * width / (container.refWidth * height)
	local drawnTop = 0.5 - (0.5 - top) / (bottom - top) * span

	return left, right, drawnTop, drawnTop + span
end

local layerSizes = {}
local function LayerSize(mapID)
	local size = layerSizes[mapID]
	if size == nil then
		local layers = C_Map.GetMapArtLayers(mapID)
		local layer = layers and layers[1]
		size = layer and layer.layerWidth and layer.layerWidth > 0 and layer.layerHeight and layer.layerHeight > 0 and {layer.layerWidth, layer.layerHeight} or false
		layerSizes[mapID] = size
	end

	if not size then return nil end

	return size[1], size[2]
end

function MapUtils:GetZoneDetailSpaceRect(mapID)
	if not MapUtils:IsOneMap() or mapID == nil or container == nil or container.built == nil then return nil end
	local cache = base.spaceRectCache
	if cache == nil then
		cache = {}
		base.spaceRectCache = cache
	end

	local cached = cache[mapID]
	if cached == nil then
		local width, height = LayerSize(mapID)
		local left, right, top, bottom = DrawnRect(width, height, GetSpaceRect(mapID))
		cached = left ~= nil and {left, right, top, bottom} or false
		cache[mapID] = cached
	end

	if not cached then return nil end

	return cached[1], cached[2], cached[3], cached[4]
end

function MapUtils:GetZoneDetailSpace(mapID)
	return GetSpace(mapID) or (mapID == nil and container ~= nil and container.space) or WORLD
end

function MapUtils:GetZoneDetailContinent(mapID)
	return GetContinent(mapID)
end

function MapUtils:GetZoneDetailContinents(space)
	base.continentsCache = base.continentsCache or {}
	local cached = base.continentsCache[space]
	if cached ~= nil then return cached end
	local list = {}
	for _, continentID in ipairs(CONTINENTS) do
		local entry = base.continents[continentID]
		if SPACE_OF[continentID] == space and entry ~= nil and entry.drawn then tinsert(list, continentID) end
	end

	base.continentsCache[space] = list

	return list
end

function MapUtils:GetZoneDetailRawRect(mapID)
	return RawSpaceRect(mapID)
end

function MapUtils:GetZoneDetailCityAt(space, x, y)
	if container == nil or container.space ~= space then return nil end
	local best, bestArea
	for mapID, city in pairs(cities) do
		if city.count > 0 then
			local left, right, top, bottom = C_Map.GetMapRectOnMap(mapID, space)
			if left ~= nil and x >= left and x <= right and y >= top and y <= bottom then
				local area = (right - left) * (bottom - top)
				if area > 0 and (bestArea == nil or area < bestArea) then
					best, bestArea = mapID, area
				end
			end
		end
	end

	return best
end

function MapUtils:GetZoneDetailCityZone(mapID)
	local mode = GetMode(mapID)
	if mode ~= MODE_AREAS and mode ~= MODE_FULL or container == nil or container.built == nil or mapID == nil then return nil end
	container.cityZones = container.cityZones or {}
	local cached = container.cityZones[mapID]
	if cached ~= nil then return cached or nil end
	if HasArt(mapID) then
		container.cityZones[mapID] = false

		return nil
	end

	local info = C_Map.GetMapInfo(mapID)
	local continentID = info and info.mapType == Enum.UIMapType.Zone and GetContinent(mapID)
	local entry = continentID and base.continents[continentID]
	if not entry or not entry.drawn or mapID == continentID then
		container.cityZones[mapID] = false

		return nil
	end

	local known = CITY_ZONES[mapID]
	if known ~= nil and HasArt(known) then
		container.cityZones[mapID] = known

		return known
	end

	if info.parentMapID ~= nil and info.parentMapID ~= continentID and HasArt(info.parentMapID) then
		container.cityZones[mapID] = info.parentMapID

		return info.parentMapID
	end

	local left, right, top, bottom = C_Map.GetMapRectOnMap(mapID, continentID)
	if left == nil then
		container.cityZones[mapID] = false

		return nil
	end

	local x, y = (left + right) / 2, (top + bottom) / 2
	local votes, best = {}, nil
	for _, radius in ipairs(CITY_RING) do
		for step = 0, CITY_RING_STEPS - 1 do
			local angle = step * 2 * math.pi / CITY_RING_STEPS
			local at = C_Map.GetMapInfoAtPosition(continentID, x + math.cos(angle) * radius * (right - left) / 2, y + math.sin(angle) * radius * (bottom - top) / 2)
			if at ~= nil and at.mapID ~= mapID and HasArt(at.mapID) then
				votes[at.mapID] = (votes[at.mapID] or 0) + 1
				if best == nil or votes[at.mapID] > votes[best] then best = at.mapID end
			end
		end
	end

	if best ~= nil then
		container.cityZones[mapID] = best

		return best
	end

	local bestArea = nil
	local children = C_Map.GetMapChildrenInfo(continentID, Enum.UIMapType.Zone, false)
	for _, child in ipairs(children or {}) do
		if child.mapID ~= mapID and HasArt(child.mapID) then
			local l, r, t, b = C_Map.GetMapRectOnMap(child.mapID, continentID)
			if l ~= nil and x >= l and x <= r and y >= t and y <= b then
				local area = (r - l) * (b - t)
				if bestArea == nil or area < bestArea then best, bestArea = child.mapID, area end
			end
		end
	end

	container.cityZones[mapID] = best or false

	return best
end

function MapUtils:IsZoneDetailArtFull()
	if container == nil or not container:IsShown() or container.built ~= MODE_FULL or container.cityMode then return true end

	return base.fade.detail >= 1
end

function MapUtils:GetZoneDetailSources()
	if base.sourcesCache ~= nil then return base.sourcesCache end
	local sources = {}
	for _, continentID in ipairs(CONTINENTS) do
		local entry = base.continents[continentID]
		if entry ~= nil and entry.drawn then
			tinsert(sources, continentID)
			local children = C_Map.GetMapChildrenInfo(continentID, Enum.UIMapType.Zone, true)
			if children ~= nil then
				for _, child in ipairs(children) do
					tinsert(sources, child.mapID)
				end
			end
		end
	end

	base.sourcesCache = sources

	return sources
end

base.worldArtOrig = setmetatable({}, {__mode = "k"})

function MapUtils:HasAzerothNoText()
	return MapUtils.GetFlavor ~= nil and MapUtils:GetFlavor() == "forever" and MapUtils.WORLDARTEDITS ~= nil
end

function MapUtils:IsAzerothNoTextEnabled()
	if not MapUtils:HasAzerothNoText() then return false end

	return MapUtils:GetConfig("WORLDMAPAZEROTHNOTEXT", true) == true
end

function base.ResolveWorldArtFile(fileID, mapID, forceEdits)
	if not forceEdits and mapID == WORLD and not MapUtils:IsAzerothNoTextEnabled() then return fileID end
	local edits = MapUtils.WORLDARTEDITS
	if edits ~= nil and fileID ~= nil then
		local replacement = edits[fileID]
		if replacement ~= nil then return replacement end
	end

	return fileID
end

function base.ReplaceWorldArtTexture(texture, edits, useEdits, validOrig)
	if texture == nil then return end
	local fileID = texture.GetTextureFileID ~= nil and texture:GetTextureFileID() or texture:GetTexture()
	if issecretvalue ~= nil and issecretvalue(fileID) then return end
	if useEdits then
		if fileID ~= nil then
			local replacement = edits[fileID]
			if replacement ~= nil then
				base.worldArtOrig[texture] = fileID
				texture:SetTexture(replacement, nil, nil, "TRILINEAR")
			end
		end

		return
	end

	local orig = base.worldArtOrig[texture]
	if orig ~= nil then
		base.worldArtOrig[texture] = nil
		if validOrig ~= nil and validOrig[orig] and fileID ~= orig then texture:SetTexture(orig, nil, nil, "TRILINEAR") end
	end
end

function base.ApplyBlizzardWorldArtEdits()
	local edits = MapUtils.WORLDARTEDITS
	if edits == nil or WorldMapFrame == nil or WorldMapFrame.detailLayerPool == nil then return end
	local mapID = WorldMapFrame:GetMapID()
	local useEdits = mapID ~= WORLD or MapUtils:IsAzerothNoTextEnabled()
	local validOrig = nil
	if not useEdits and C_Map ~= nil and C_Map.GetMapArtLayerTextures ~= nil then
		local files = C_Map.GetMapArtLayerTextures(mapID, 1)
		if type(files) == "table" then
			validOrig = {}
			for _, id in ipairs(files) do
				validOrig[id] = true
			end
		end
	end

	for layer in WorldMapFrame.detailLayerPool:EnumerateActive() do
		if layer.detailTilePool ~= nil then
			for texture in layer.detailTilePool:EnumerateActive() do
				base.ReplaceWorldArtTexture(texture, edits, useEdits, validOrig)
			end
		else
			local regions = {layer:GetRegions()}
			for i = 1, #regions do
				local region = regions[i]
				if region ~= nil and region:GetObjectType() == "Texture" then base.ReplaceWorldArtTexture(region, edits, useEdits, validOrig) end
			end
		end
	end
end

local function PreloadTexture(tex)
	if tex and not preload.files[tex] then
		preload.files[tex] = true
		local texture = preload.frame:CreateTexture(nil, "BACKGROUND")
		texture:SetSize(1, 1)
		texture:SetPoint("TOPLEFT")
		texture:SetTexture(tex, nil, nil, "TRILINEAR")
		texture:SetAlpha(0.01)
		tinsert(preload.textures, texture)
	end
end

local function PreloadMap(mapID)
	local files = C_Map.GetMapArtLayerTextures(mapID, 1)
	if files == nil then return end
	local preloadRawWorld = mapID == WORLD and not MapUtils:IsAzerothNoTextEnabled() and MapUtils.WORLDARTEDITS ~= nil
	for _, fileID in ipairs(files) do
		PreloadTexture(base.ResolveWorldArtFile(fileID, mapID, true))
		if preloadRawWorld and MapUtils.WORLDARTEDITS[fileID] ~= nil then PreloadTexture(fileID) end
	end
end

function preload.Start(parent)
	preload.done = true
	preload.frame = CreateFrame("FRAME", nil, parent)
	if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(preload.frame) end
	preload.frame:SetSize(1, 1)
	preload.frame:SetPoint("TOPLEFT")
	preload.frame:EnableMouse(false)
	preload.files = {}
	preload.textures = {}
	local queue = {WORLD}
	for _, continentID in ipairs(CONTINENTS) do
		if SPACE_OF[continentID] == continentID or MapUtils.WORLDARTEDITS ~= nil then tinsert(queue, continentID) end
		for _, child in ipairs(C_Map.GetMapChildrenInfo(continentID, Enum.UIMapType.Zone, false) or {}) do
			tinsert(queue, child.mapID)
		end
	end

	preload.queue, preload.index = queue, 0
end

function preload.Step(count)
	local queue = preload.queue
	if queue == nil then return true end
	for _ = 1, count do
		preload.index = preload.index + 1
		local mapID = queue[preload.index]
		if mapID == nil then
			preload.queue = nil
			preload.Watch()

			return true
		end

		PreloadMap(mapID)
	end

	return false
end

function preload.Prewarm()
	if preload.done then return end
	if InCombatLockdown() or WorldMapFrame == nil or WorldMapFrame.ScrollContainer == nil then
		C_Timer.After(5, preload.Prewarm)

		return
	end

	preload.Start(UIParent)
	preload.frame:SetScript("OnUpdate", function() preload.Step(2) end)
end

local function Preload()
	if not preload.done then preload.Start(WorldMapFrame.ScrollContainer) end
	local finished = false
	repeat
		finished = preload.Step(50)
	until finished
end

function preload.Watch()
	local started, elapsed = GetTime(), 0
	preload.frame:SetScript("OnUpdate", function(self, delta)
		elapsed = elapsed + delta
		if elapsed < 0.25 then return end
		elapsed = 0
		local loaded = true
		local textures = preload.textures
		if textures ~= nil then
			for i = 1, #textures do
				local region = textures[i]
				if region ~= nil and region.IsObjectLoaded and not region:IsObjectLoaded() then
					loaded = false
					break
				end
			end
		end

		if not preload.keep and (loaded or GetTime() - started > 10) then
			self:SetScript("OnUpdate", nil)
			self:Hide()
		end
	end)
end

local function DrawTileLayer(pool, mapID, offsetX, offsetY, scale, drawLayer, mask, edge, scaleY, subLevel, rawEditedOnly)
	scaleY = scaleY or scale
	local layers = C_Map.GetMapArtLayers(mapID)
	local layer = layers and layers[1]
	local files = C_Map.GetMapArtLayerTextures(mapID, 1)
	if layer == nil or files == nil then return false end
	local edits = rawEditedOnly and MapUtils.WORLDARTEDITS or nil
	local cols = math.ceil(layer.layerWidth / layer.tileWidth)
	local rows = math.ceil(layer.layerHeight / layer.tileHeight)
	for row = 1, rows do
		local pixelHeight, fileHeight = GetTileSize(layer.layerHeight, layer.tileHeight, row, rows)
		for col = 1, cols do
			local fileID = files[(row - 1) * cols + col]
			if fileID ~= nil and (not rawEditedOnly or (edits ~= nil and edits[fileID] ~= nil)) then
				local pixelWidth, fileWidth = GetTileSize(layer.layerWidth, layer.tileWidth, col, cols)
				local index = (row - 1) * cols + col
				local texture = pool[index]
				if texture == nil then
					texture = container:CreateTexture(nil, drawLayer, nil, subLevel)
					if mask ~= nil then AddMapMask(texture, mask) end
					if edge ~= nil then AddMapMask(texture, edge) end
					pool[index] = texture
				end

				local tex = rawEditedOnly and fileID or base.ResolveWorldArtFile(fileID, mapID, true)
				texture:SetTexture(tex, nil, nil, "TRILINEAR")
				texture:SetTexCoord(0, pixelWidth / fileWidth, 0, pixelHeight / fileHeight)
				texture:SetSize(pixelWidth * scale, pixelHeight * scaleY)
				texture:ClearAllPoints()
				texture:SetPoint("TOPLEFT", container, "TOPLEFT", offsetX + layer.tileWidth * (col - 1) * scale, -(offsetY + layer.tileHeight * (row - 1) * scaleY))
				texture.used = true
			end
		end
	end

	return true
end

local function DrawCity(mapID, width, height)
	local left, right, top, bottom = ArtRect(mapID, container.space)
	if left == nil or right <= left or bottom <= top then return end
	local layers = C_Map.GetMapArtLayers(mapID)
	local layer = layers and layers[1]
	if layer == nil or layer.layerWidth == nil or layer.layerWidth <= 0 or layer.layerHeight <= 0 then return end
	local city = GetCity(mapID)
	local frameWidth = (right - left) * width
	local frameHeight = (bottom - top) * height
	city.scaleX = frameWidth / layer.layerWidth
	city.scaleY = frameHeight / layer.layerHeight
	city.frame:ClearAllPoints()
	city.frame:SetPoint("TOPLEFT", container, "TOPLEFT", left * width, -top * height)
	city.frame:SetSize(frameWidth, frameHeight)
	city.bounds = {left, right, top, bottom}
	DrawBase(city, mapID, layer)
	city.frame:Hide()
end

local function DrawContinent(continentID, refWidth, refHeight)
	local entry = base.continents[continentID]
	if entry == nil then
		entry = {
			["pool"] = {}
		}

		base.continents[continentID] = entry
	end

	entry.drawn = false
	if MapUtils.ZONEMASKS == nil then return nil end
	local space = container.space
	local left, right, top, bottom = RectOn(continentID, space)
	if left == nil or right <= left or bottom <= top then return nil end
	local own = continentID == space
	local highlight = not own and FindHighlight(space, continentID, left, right, top, bottom)
	local layers = C_Map.GetMapArtLayers(continentID)
	local layer = layers and layers[1]
	if (not own and not highlight) or layer == nil or layer.layerWidth == nil or layer.layerWidth <= 0 then return nil end
	entry.maskGeometry = nil
	if highlight then
		if entry.mask == nil then entry.mask = container:CreateMaskTexture() end
		entry.mask.mapMaskGroup = WORLD
		SetMapMaskTexture(entry.mask, MASK_PATH .. highlight.file, "CLAMPTOBLACKADDITIVE")
		entry.mask:SetSize(highlight.width * refWidth, highlight.height * refHeight)
		entry.mask:ClearAllPoints()
		entry.mask:SetPoint("TOPLEFT", container, "TOPLEFT", highlight.x * refWidth, -highlight.y * refHeight)
		entry.maskGeometry = {MASK_PATH .. highlight.file, highlight.width * refWidth, highlight.height * refHeight, highlight.x * refWidth, -highlight.y * refHeight}
	end

	if entry.edge == nil then
		entry.edge = container:CreateMaskTexture()
		SetMapMaskTexture(entry.edge, EDGE_PATH, "CLAMPTOBLACKADDITIVE")
	end

	entry.edge.mapMaskGroup = continentID
	entry.edge:SetSize((right - left) * refWidth, (bottom - top) * refHeight)
	entry.edge:ClearAllPoints()
	entry.edge:SetPoint("TOPLEFT", container, "TOPLEFT", left * refWidth, -top * refHeight)
	if own and not DrawTileLayer(entry.pool, continentID, left * refWidth, top * refHeight, (right - left) * refWidth / layer.layerWidth, "BORDER", nil, entry.edge) then return nil end
	if not own and layer.layerHeight ~= nil and layer.layerHeight > 0 then DrawTileLayer(entry.pool, continentID, left * refWidth, top * refHeight, (right - left) * refWidth / layer.layerWidth, "BORDER", entry.mask, entry.edge, (bottom - top) * refHeight / layer.layerHeight) end
	entry.drawn = true

	return {left, right, top, bottom}
end

base.seaArt = {
	["path"] = "Interface\\AddOns\\MapUtils\\media\\sea",
	["edge"] = MASK_PATH .. "worldedge",
	["pad"] = 3,
	["tile"] = 0.5
}

function base.WorldEdge(width, height)
	local edge = base.worldEdge
	if edge == nil then
		edge = container:CreateMaskTexture()
		edge.mapMaskGroup = WORLD
		SetMapMaskTexture(edge, base.seaArt.edge, "CLAMPTOBLACKADDITIVE")
		base.worldEdge = edge
	end

	edge:SetSize(width, height)
	edge:ClearAllPoints()
	edge:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)

	return edge
end

function base.DrawSea(width, height)
	local art = base.seaArt
	local sea = base.world.sea
	if sea == nil then
		sea = container:CreateTexture(nil, "BACKGROUND", nil, -8)
		sea:SetTexture(art.path, "REPEAT", "REPEAT", "TRILINEAR")
		base.world.sea = sea
	end

	local tile = height * art.tile
	local seaWidth, seaHeight = width * (1 + art.pad * 2), height * (1 + art.pad * 2)
	sea:SetSize(seaWidth, seaHeight)
	sea:ClearAllPoints()
	sea:SetPoint("TOPLEFT", container, "TOPLEFT", -width * art.pad, height * art.pad)
	sea:SetTexCoord(0, seaWidth / tile, 0, seaHeight / tile)
	sea.used = true
end

local function ShowBase(shown)
	base.shown = shown
	if base.cull.hiddenBy3D then return end
	for continentID, entry in pairs(base.continents) do
		local visible = shown and entry.drawn and (continentID == container.space or base.fade.continent > 0)
		for _, texture in pairs(entry.pool) do
			base.cull.SetWanted(texture, visible and texture.used == true)
		end
	end

	for _, texture in pairs(base.world) do
		base.cull.SetWanted(texture, shown and texture.used == true)
	end

	local worldTextVisible = shown and base.fade.continent < 1
	for _, texture in pairs(base.worldText) do
		base.cull.SetWanted(texture, worldTextVisible and texture.used == true)
	end

	for _, texture in pairs(base.extra) do
		base.cull.SetWanted(texture, shown and texture.used == true)
	end

	for _, list in ipairs({unders, zones}) do
		for _, art in pairs(list) do
			base.cull.SetWanted(art.frame, shown and art.count > 0)
		end
	end
end

base.cull = {
	margin = 16,
	view = {},
	version = 0,
	marginShare = 0.25,
	interval = 0.1,
	hideDelay = 0.3,
	switchWindow = 0.6,
	minZonePixels = 12,
	viewRect = {},
	lists = {unders, zones, cities}
}

function base.cull.Apply(region, active, view, isTexture)
	if active then
		base.cull.Set(region, not base.cull.InView(region, view), isTexture)
	elseif region.culled then
		base.cull.Set(region, false, isTexture)
	end
end

function base.cull.Want(region, shown)
	if region.cullGuard then return end
	region.cullWanted = shown and true or false
	if shown and region.culled then
		region.cullGuard = true
		region:Hide()
		region.cullGuard = false
	end
end

function base.cull.OnShow(region)
	base.cull.Want(region, true)
end

function base.cull.OnHide(region)
	base.cull.Want(region, false)
end

function base.cull.Track(region)
	if region.cullHooked then return end
	region.cullHooked = true
	region.cullWanted = region:IsShown()
	hooksecurefunc(region, "Show", base.cull.OnShow)
	hooksecurefunc(region, "Hide", base.cull.OnHide)
	hooksecurefunc(region, "SetShown", base.cull.Want)
end

function base.Changed(store, ...)
	local changed = false
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if store[i] ~= value then
			store[i] = value
			changed = true
		end
	end

	return changed
end

function base.cull.SetWanted(region, shown)
	shown = shown and true or false
	if region.culled then
		region.cullWanted = shown

		return
	end

	if region:IsShown() ~= shown then region:SetShown(shown) end
end

function base.cull.Set(region, culled, isTexture)
	if not culled then
		region.cullAt = nil
		if not region.culled then return end
	end

	if isTexture then
		if region.cullWanted == nil then region.cullWanted = region:IsShown() end
	else
		base.cull.Track(region)
	end

	if region.culled == culled then return end
	if culled then
		local now = GetTime()
		region.cullAt = region.cullAt or now
		if now < (base.cull.switchUntil or 0) and now - region.cullAt < base.cull.hideDelay then
			base.cull.pending = true

			return
		end
	end

	region.culled = culled
	region.cullGuard = true
	if culled then
		region:Hide()
	elseif region.cullWanted then
		region:Show()
	end

	region.cullGuard = false
end

function base.cull.GetRect(region, view)
	if region.cullKey ~= view.key then
		local left, bottom, width, height = region:GetRect()
		if left == nil or width == nil or width <= 0 then return nil end
		local l, b = left - view.originX, bottom - view.originY
		region.cullKey, region.cullL, region.cullB, region.cullR, region.cullT = view.key, l, b, l + width, b + height
	end

	return region.cullL + view.originX, region.cullB + view.originY, region.cullR - region.cullL, region.cullT - region.cullB
end

function base.cull.InView(region, view)
	if region.cullKey ~= view.key then
		local left, bottom, width, height = region:GetRect()
		if left == nil or width == nil or width <= 0 then return true end
		local l, b = left - view.originX, bottom - view.originY
		region.cullKey, region.cullL, region.cullB, region.cullR, region.cullT = view.key, l, b, l + width, b + height
	end

	return region.cullL < view.localRight and region.cullR > view.localLeft and region.cullB < view.localTop and region.cullT > view.localBottom
end

function base.cull.Contains(region, view)
	if region.cullKey ~= view.key then
		local left, bottom, width, height = region:GetRect()
		if left == nil or width == nil or width <= 0 then return false end
		local l, b = left - view.originX, bottom - view.originY
		region.cullKey, region.cullL, region.cullB, region.cullR, region.cullT = view.key, l, b, l + width, b + height
	end

	return region.cullL >= view.localLeft and region.cullR <= view.localRight and region.cullB >= view.localBottom and region.cullT <= view.localTop
end

function base.cull.CullTextures(art, active, view, viewKey, originX, originY, vLeft, vRight, vBottom, vTop)
	local Set = base.cull.Set
	local textures = art.textures
	if not active or base.cull.Contains(art.frame, view) then
		if art.anyCulled ~= false then
			for i = 1, art.count do
				local texture = textures[i]
				if texture and texture.culled then Set(texture, false, true) end
			end

			art.anyCulled = false
		end

		return
	end

	local anyCulled = false
	for i = 1, art.count do
		local texture = textures[i]
		if texture then
			if texture.cullKey ~= viewKey then
				local tl, tb, tw, th = texture:GetRect()
				if tl ~= nil and tw ~= nil and tw > 0 then
					local l, b = tl - originX, tb - originY
					texture.cullKey, texture.cullL, texture.cullB, texture.cullR, texture.cullT = viewKey, l, b, l + tw, b + th
				end
			end

			local wantCull = false
			if texture.cullKey == viewKey then
				wantCull = not (texture.cullL < vRight and texture.cullR > vLeft and texture.cullB < vTop and texture.cullT > vBottom)
			end

			if wantCull ~= (texture.culled == true) then Set(texture, wantCull, true) end
			if texture.culled then anyCulled = true end
		end
	end

	art.anyCulled = anyCulled
end

function base.cull.SetHiddenBy3D(hidden)
	local cull = base.cull
	if cull.hiddenBy3D == hidden then return end
	cull.hiddenBy3D = hidden
	if hidden then
		for _, entry in pairs(base.continents) do
			for _, texture in pairs(entry.pool) do
				texture:Hide()
			end
		end

		for _, texture in pairs(base.world) do
			texture:Hide()
		end

		for _, texture in pairs(base.worldText) do
			texture:Hide()
		end

		for _, texture in pairs(base.extra) do
			texture:Hide()
		end

		for _, list in ipairs(cull.lists) do
			for _, art in pairs(list) do
				art.frame.cullGuard = true
				art.frame:Hide()
				art.frame.cullGuard = false
			end
		end
	else
		cull.dirty = true
		base.fade.appliedDetail = nil
		base.fade.appliedContinent = nil
		if base.shown ~= nil then ShowBase(base.shown) end
		for _, list in ipairs(cull.lists) do
			for _, art in pairs(list) do
				if art.frame.cullWanted and not art.frame.culled then
					art.frame.cullGuard = true
					art.frame:Show()
					art.frame.cullGuard = false
				end
			end
		end
		base.fade.Apply()
	end
end

function base.cull.Run()
	local cull = base.cull
	if container == nil then return end
	if not WorldMapFrame:IsVisible() then
		cull.dirty = true

		return
	end

	local scroll = WorldMapFrame.ScrollContainer
	local active = container:IsShown() and container.built ~= nil
	local coveredBy3D = active and container.built == MODE_FULL and not container.cityMode and MapUtils.IsMap3DFullOpaque ~= nil and MapUtils:IsMap3DFullOpaque()
	if coveredBy3D then
		cull.SetHiddenBy3D(true)

		return
	elseif cull.hiddenBy3D then
		cull.SetHiddenBy3D(false)
	end
	local changed, effective
	local zooming = MapUtils.IsSmoothZooming ~= nil and MapUtils:IsSmoothZooming()
	if active then
		local scale = MapUtils:GetCanvasScale(scroll) or 0
		local width, height = scroll:GetSize()
		local sx, sy = MapUtils:GetCanvasScroll(scroll)
		local x, y = sx or 0, sy or 0
		effective = container:GetEffectiveScale()
		changed = base.Changed(cull.view, true, width, height, container.signature)
		if not changed then
			local lastScale = cull.lastScale
			if lastScale == nil or (not zooming and scale ~= lastScale) or math.abs(scale - lastScale) >= lastScale * 0.04 then changed = true end
		end

		local threshold = cull.margin
		if changed or cull.x == nil or math.abs(x - cull.x) * scroll.Child:GetWidth() * scale >= threshold or math.abs(y - cull.y) * scroll.Child:GetHeight() * scale >= threshold then
			changed = true
			cull.x, cull.y, cull.lastScale = x, y, scale
		end
	else
		changed = base.Changed(cull.view, false, 0, 0, nil)
		cull.lastScale = nil
	end

	if changed then cull.version = cull.version + 1 end
	local now = GetTime()
	local interval = zooming and (cull.interval * 2) or cull.interval
	local due = cull.lastRun == nil or now - cull.lastRun >= interval
	local detailed = cull.dirty or not active and changed or (cull.version ~= cull.textureVersion or cull.pending) and due
	if not changed and not detailed then return end
	cull.dirty = false
	if detailed then cull.pending, cull.textureVersion, cull.lastRun = false, cull.version, now end
	local view
	local vLeft, vRight, vBottom, vTop, originX, originY, viewKey
	if active then
		local left, bottom, width, height = scroll:GetRect()
		if left == nil or effective == nil or effective <= 0 then
			active = false
		else
			local margin = math.max(cull.margin, math.max(width, height) * cull.marginShare)
			local ratio = scroll:GetEffectiveScale() / effective
			cull.rectState = cull.rectState or {}
			if base.Changed(cull.rectState, cull.layoutVersion or 0) then cull.rectVersion = (cull.rectVersion or 0) + 1 end
			view = cull.viewRect
			originX = container:GetLeft() or 0
			originY = container:GetBottom() or 0
			viewKey = cull.rectVersion or 0
			view.left = (left - margin) * ratio
			view.right = (left + width + margin) * ratio
			view.bottom = (bottom - margin) * ratio
			view.top = (bottom + height + margin) * ratio
			view.originX = originX
			view.originY = originY
			view.localLeft = view.left - originX
			view.localRight = view.right - originX
			view.localBottom = view.bottom - originY
			view.localTop = view.top - originY
			view.key = viewKey
			vLeft, vRight, vBottom, vTop = view.localLeft, view.localRight, view.localBottom, view.localTop
		end
	end

	local Apply = cull.Apply
	local Set = cull.Set
	local full = active and container.built == MODE_FULL
	for index, list in ipairs(cull.lists) do
		for _, art in pairs(list) do
			local artFrame = art.frame
			local wasCulled = artFrame.culled
			local continent = full and index < 3 and art.continent
			if continent and continent.drawn and artFrame:GetWidth() * effective < cull.minZonePixels then
				Set(artFrame, true)
			else
				Apply(artFrame, active, view)
			end
			if not artFrame.culled and (detailed or wasCulled) then
				cull.CullTextures(art, active, view, viewKey, originX, originY, vLeft, vRight, vBottom, vTop)
			end
		end
	end
end

local function GetCityHostRect(mapID)
	if MapUtils:GetZoneDetailCityZone(mapID) == nil then return nil end

	return RawSpaceRect(mapID)
end

local function Build(mode, space)
	base.cull.layoutVersion = (base.cull.layoutVersion or 0) + 1
	base.sourcesCache = nil
	base.continentsCache = nil
	base.detailMapCache = nil
	base.spaceRectCache = nil
	base.syncedCityLevel = nil
	base.blizzardArtDirty = true
	Preload()
	ClearAll()
	for _, list in ipairs({unders, zones, cities}) do
		for _, art in pairs(list) do
			art.anyCulled = nil
		end
	end
	for _, entry in pairs(base.continents) do
		entry.drawn = false
		for _, texture in pairs(entry.pool) do
			texture.used = nil
			texture:Hide()
		end
	end

	for _, texture in pairs(base.world) do
		texture.used = nil
		texture:Hide()
	end

	for _, texture in pairs(base.worldText) do
		texture.used = nil
		texture:Hide()
	end

	for _, texture in pairs(base.extra) do
		texture.used = nil
		texture:Hide()
	end

	container.built = mode
	container.space = space
	container.cityZones = {}
	local layers = C_Map.GetMapArtLayers(space)
	local layer = layers and layers[1]
	if layer == nil or layer.layerWidth == nil or layer.layerWidth <= 0 then return false end
	local refWidth, refHeight = layer.layerWidth, layer.layerHeight
	container.refWidth = refWidth
	container.refHeight = refHeight
	container:SetSize(refWidth, refHeight)
	if mode == MODE_FULL and space == WORLD then
		local worldEdge = base.WorldEdge(refWidth, refHeight)
		DrawTileLayer(base.world, WORLD, 0, 0, 1, "BACKGROUND", nil, worldEdge)
		if not MapUtils:IsAzerothNoTextEnabled() and MapUtils.WORLDARTEDITS ~= nil then
			DrawTileLayer(base.worldText, WORLD, 0, 0, 1, "BACKGROUND", nil, worldEdge, nil, 1, true)
		end
		base.DrawSea(refWidth, refHeight)
	end
	for _, continentID in ipairs(CONTINENTS) do
		local continentRect = SPACE_OF[continentID] == space and DrawContinent(continentID, refWidth, refHeight)
		if mode == MODE_AREAS and SPACE_OF[continentID] == space and not continentRect then
			local entry = base.continents[continentID]
			entry.drawn = true
			entry.maskGeometry = nil
		end

		if continentRect and mode == MODE_FULL then
			base.DrawExtraArt(continentID)
			if STANDALONE_ZONES[continentID] then
				DrawZone(continentID, continentRect, continentID, mode, refWidth, refHeight)
			else
				local children = C_Map.GetMapChildrenInfo(continentID, Enum.UIMapType.Zone, false)
				if children ~= nil then
					for _, info in ipairs(children) do
						DrawZone(continentID, continentRect, info.mapID, mode, refWidth, refHeight)
					end
				end

				local all = C_Map.GetMapChildrenInfo(continentID, Enum.UIMapType.Zone, true)
				for _, info in ipairs(all or {}) do
					if not HasArt(info.mapID) then DrawCity(info.mapID, refWidth, refHeight) end
				end
			end
		end

		if SPACE_OF[continentID] == space and base.continents[continentID].drawn and (mode == MODE_FULL or GetEmbeddedCityStyle(WorldMapFrame:GetMapID())) then
			for mapID in pairs(CITY_MAPS) do
				if GetContinent(mapID) == continentID and (cities[mapID] == nil or cities[mapID].count == 0) then DrawCity(mapID, refWidth, refHeight) end
			end
		end
	end

	base.detailMapCache = nil
	base.spaceRectCache = nil

	return true
end

local function GetHostRect(mapID)
	if container.built == MODE_AREAS then return RawSpaceRect(mapID) end
	if container.cityMode then return GetCityHostRect(mapID) end

	return GetSpaceRect(mapID)
end

local function Layout(mapID, width, height)
	local left, right, top = DrawnRect(width, height, GetHostRect(mapID))
	if left == nil or container.refWidth == nil then return false end
	local scale = (right - left) * width / container.refWidth
	if scale <= 0 then return false end
	container:SetScale(scale)
	container:ClearAllPoints()
	container:SetPoint("TOPLEFT", WorldMapFrame.ScrollContainer.Child, "TOPLEFT", left * width / scale, -top * height / scale)

	return true
end

local MinimapLayer
local function SyncBlizzardArt()
	local mapID = WorldMapFrame:GetMapID()
	local cityDetail = MinimapLayer.cityDetailHost ~= nil and MinimapLayer.cityDetailHost == mapID
	local embeddedStyle = GetEmbeddedCityStyle(mapID)
	local hide = cityDetail or container ~= nil and container:IsShown() and container.built == MODE_FULL and (not container.cityMode or embeddedStyle ~= nil)
	local terrainLevel = MinimapLayer.frame and MinimapLayer.frame:GetFrameLevel()
	if container and container:IsShown() and not hide and MinimapLayer.frame then
		local level = container:GetFrameLevel() + 4
		for pin in WorldMapFrame:EnumeratePinsByTemplate("MapExplorationPinTemplate") do
			level = math.max(level, pin:GetFrameLevel() + 1)
		end

		if MapUtils.SyncMap3DLevels ~= nil then MapUtils:SyncMap3DLevels(container, level) end
		local terrainTarget = level + 1
		if MinimapLayer.frame:GetFrameLevel() ~= terrainTarget then MinimapLayer.frame:SetFrameLevel(terrainTarget) end
		terrainLevel = terrainTarget
	end

	local interiorBase = terrainLevel
	if terrainLevel and embeddedStyle then
		local cityLevel = terrainLevel + 1
		if base.syncedCityLevel ~= cityLevel then
			base.syncedCityLevel = cityLevel
			for cityID, city in pairs(cities) do
				if CITY_MAPS[cityID] and city.frame:GetFrameLevel() ~= cityLevel then city.frame:SetFrameLevel(cityLevel) end
				if city.terrain and city.terrain:GetFrameLevel() ~= cityLevel + 1 then city.terrain:SetFrameLevel(cityLevel + 1) end
			end
		end

		interiorBase = cityLevel + 1
	end

	if interiorBase then
		if MinimapLayer.caveFrame and MinimapLayer.caveFrame:GetFrameLevel() ~= interiorBase + 1 then MinimapLayer.caveFrame:SetFrameLevel(interiorBase + 1) end
		if MinimapLayer.buildingFrame and MinimapLayer.buildingFrame:GetFrameLevel() ~= interiorBase + 2 then MinimapLayer.buildingFrame:SetFrameLevel(interiorBase + 2) end
	end

	if container == nil then return end
	if not hide and not container.blizzardHidden then
		if base.blizzardArtDirty then
			base.blizzardArtDirty = false
			base.ApplyBlizzardWorldArtEdits()
		end

		return
	end
	if hide == container.blizzardHidden and not base.blizzardArtDirty then return end
	base.blizzardArtDirty = false
	container.blizzardHidden = hide
	if WorldMapFrame.detailLayerPool ~= nil then
		for layer in WorldMapFrame.detailLayerPool:EnumerateActive() do
			if layer:IsShown() == hide then layer:SetShown(not hide) end
		end
	end

	if not hide then base.ApplyBlizzardWorldArtEdits() end

	for pin in WorldMapFrame:EnumeratePinsByTemplate("MapExplorationPinTemplate") do
		if pin:IsShown() == hide then pin:SetShown(not hide) end
	end
end

Build = MapUtils.Profile("ZoneDetail.Build", Build)
Layout = MapUtils.Profile("ZoneDetail.Layout", Layout)
ShowBase = MapUtils.Profile("ZoneDetail.ShowBase", ShowBase)
SyncBlizzardArt = MapUtils.Profile("ZoneDetail.SyncBlizzardArt", SyncBlizzardArt)
function base.ApplyLevels(level, embedded)
	if MinimapLayer.frame == nil then
		MinimapLayer.frame = CreateFrame("FRAME", nil, container)
		MinimapLayer.frame:SetAllPoints(container)
		MinimapLayer.frame:SetAlpha(0)
		MinimapLayer.alpha = 0
		base.levelKey = nil
	end

	if MinimapLayer.caveFrame == nil then
		MinimapLayer.caveFrame = CreateFrame("FRAME", nil, container)
		MinimapLayer.caveFrame:SetAllPoints(container)
		MinimapLayer.caveFrame:EnableMouse(false)
		MinimapLayer.caveFrame:Hide()
		base.levelKey = nil
	end

	if MinimapLayer.buildingFrame == nil then
		MinimapLayer.buildingFrame = CreateFrame("FRAME", nil, container)
		MinimapLayer.buildingFrame:SetAllPoints(container)
		MinimapLayer.buildingFrame:EnableMouse(false)
		MinimapLayer.buildingFrame:Hide()
		base.levelKey = nil
	end

	MinimapLayer.frame:Show()
	local key = format("%d:%d:%s:%s", level, base.artCount or 0, tostring(embedded), tostring(container.blizzardHidden))
	if key == base.levelKey then return end
	base.levelKey = key
	base.syncedCityLevel = nil
	container:SetFrameLevel(level)
	for _, under in pairs(unders) do
		under.frame:SetFrameLevel(level + 1)
	end

	for _, zone in pairs(zones) do
		zone.frame:SetFrameLevel(level + 2)
	end

	if MapUtils.SyncMap3DLevels ~= nil then MapUtils:SyncMap3DLevels(container, level + 4) end
	MinimapLayer.frame:SetFrameLevel(level + 5)
	for _, city in pairs(cities) do
		city.frame:SetFrameLevel(level + 3)
	end

	local interiorBase = embedded and level + 7 or level + 5
	MinimapLayer.caveFrame:SetFrameLevel(interiorBase + 1)
	MinimapLayer.buildingFrame:SetFrameLevel(interiorBase + 2)
end

base.ApplyLevels = MapUtils.Profile("ZoneDetail.ApplyLevels", base.ApplyLevels)
function base.fade.Smooth(value, range)
	local t = math.max(0, math.min(1, (value - range[1]) / (range[2] - range[1])))

	return t * t * (3 - 2 * t)
end

function base.fade.Fill(space, mapID, hostLeft, hostRight, hostTop, hostBottom, viewWidth, viewHeight)
	local left, right, top, bottom = RectOn(mapID, space)
	if left == nil or right <= left or bottom <= top then return nil end

	return math.min((right - left) * (hostRight - hostLeft) / viewWidth, (bottom - top) * (hostBottom - hostTop) / viewHeight)
end

function base.fade.Targets()
	if container == nil or not container:IsShown() or container.built ~= MODE_FULL or container.cityMode then return 1, 0 end
	local host = WorldMapFrame:GetMapID()
	local hostLeft, hostRight, hostTop, hostBottom = GetSpaceRect(host)
	local scroll = WorldMapFrame.ScrollContainer
	local scale = MapUtils:GetCanvasScale(scroll)
	local width, height = scroll.Child:GetSize()
	local x, y = MapUtils:GetCanvasScroll(scroll)
	if hostLeft == nil or hostRight <= hostLeft or hostBottom <= hostTop or x == nil or y == nil or scale == nil or scale <= 0 or width == nil or width <= 0 or height == nil or height <= 0 then return 1, 0 end
	local viewWidth, viewHeight = scroll:GetWidth() / (scale * width), scroll:GetHeight() / (scale * height)
	if viewWidth <= 0 or viewHeight <= 0 then return 1, 0 end
	local space = container.space
	local u, v = (x - hostLeft) / (hostRight - hostLeft), (y - hostTop) / (hostBottom - hostTop)
	local continentID = GetContinent(host)
	for _, id in ipairs(CONTINENTS) do
		local entry = base.continents[id]
		local left, right, top, bottom = RectOn(id, space)
		if SPACE_OF[id] == space and entry and entry.drawn and left ~= nil and u >= left and u <= right and v >= top and v <= bottom then
			continentID = id
			break
		end
	end

	local fade = base.fade
	local spaceFill = fade.Fill(space, space, hostLeft, hostRight, hostTop, hostBottom, viewWidth, viewHeight) or 1
	local continentFill = continentID and fade.Fill(space, continentID, hostLeft, hostRight, hostTop, hostBottom, viewWidth, viewHeight) or spaceFill
	local continent = space == WORLD and fade.Smooth(spaceFill, fade.continentRange) or 1
	local detail = STANDALONE_ZONES[space] and 1 or fade.Smooth(continentFill, fade.detailRange)

	return math.floor(detail * fade.round + 0.5) / fade.round, math.floor(continent * fade.round + 0.5) / fade.round
end

function base.fade.Apply()
	local fade = base.fade
	if container == nil or fade.appliedDetail == fade.detail and fade.appliedContinent == fade.continent then return end
	local continentShown = (fade.appliedContinent or 0) > 0
	local worldTextShown = fade.appliedContinent == nil or fade.appliedContinent < 1
	fade.appliedDetail, fade.appliedContinent = fade.detail, fade.continent
	for _, list in ipairs({unders, zones, cities}) do
		for _, art in pairs(list) do
			art.frame:SetAlpha(fade.detail)
		end
	end

	for _, texture in pairs(base.extra) do
		texture:SetAlpha(fade.detail)
	end

	if MinimapLayer.frame ~= nil and MinimapLayer.alpha ~= nil then MinimapLayer.frame:SetAlpha(MinimapLayer.alpha * fade.detail) end
	if MinimapLayer.caveFrame ~= nil and MinimapLayer.caveAlpha ~= nil then MinimapLayer.caveFrame:SetAlpha(MinimapLayer.caveAlpha * fade.detail) end
	if MinimapLayer.buildingFrame ~= nil and MinimapLayer.buildingAlpha ~= nil then MinimapLayer.buildingFrame:SetAlpha(MinimapLayer.buildingAlpha * fade.detail) end
	for _, city in pairs(MinimapLayer.cityOverlays or {}) do
		if city.terrain then city.terrain:SetAlpha((MinimapLayer.cityAlpha or 0) * fade.detail) end
	end

	local worldTextAlpha = 1 - fade.continent
	for _, texture in pairs(base.worldText) do
		texture:SetAlpha(worldTextAlpha)
	end

	for continentID, entry in pairs(base.continents) do
		if continentID ~= container.space then
			for _, texture in pairs(entry.pool) do
				texture:SetAlpha(fade.continent)
			end
		end
	end

	if (continentShown ~= (fade.continent > 0) or worldTextShown ~= (fade.continent < 1)) and base.shown ~= nil then ShowBase(base.shown) end
	if base.UpdateWorldShortcut ~= nil then base.UpdateWorldShortcut() end
end

function base.fade.Update()
	base.fade.detail, base.fade.continent = base.fade.Targets()
	base.fade.Apply()
end

base.fade.Update = MapUtils.Profile("ZoneDetail.Fade", base.fade.Update)

local function Update(force)
	if container == nil then return end
	local mapID = WorldMapFrame:GetMapID()
	local mode = GetMode(mapID)
	local child = WorldMapFrame.ScrollContainer.Child
	local width, height = child:GetWidth(), child:GetHeight()
	if mode ~= MODE_AREAS and mode ~= MODE_FULL or width == nil or width <= 0 or height == nil or height <= 0 or RawSpaceRect(mapID) == nil then
		container.signature = nil
		container:Hide()

		return
	end

	local space = GetSpace(mapID)
	if force or container.built ~= mode or container.space ~= space then
		base.cull.hiddenBy3D = false
		container.signature = nil
		if not Build(mode, space) then return end
		base.fade.appliedDetail = nil
		base.fade.appliedContinent = nil
		MinimapLayer.explorationSignature = nil
		MinimapLayer.HideAll()
	end

	container.cityMode = mode == MODE_FULL and GetSpaceRect(mapID) == nil
	if container.cityMode and GetCityHostRect(mapID) == nil then
		container.signature = nil
		container.cityMode = false
		container:Hide()

		return
	end

	ShowBase(mode == MODE_FULL and (not container.cityMode or GetEmbeddedCityStyle(mapID) ~= nil))

	local signature = format("%s:%.1f:%.1f", tostring(mapID), width, height)
	if signature ~= container.signature then
		container.signature = signature
		if not Layout(mapID, width, height) then
			container:Hide()

			return
		end
	end

	base.ApplyLevels(child:GetFrameLevel() + FRAME_LEVEL_OFFSET, GetEmbeddedCityStyle(mapID) ~= nil)
	container:Show()
	MinimapLayer.signature = nil
	base.cull.dirty = true
	base.cull.switchUntil = GetTime() + base.cull.switchWindow
	if MapUtils.zoneSwitching then return end
	base.fade.Update()
	MinimapLayer.Update()
	local cull = base.cull.RunProfiled or base.cull.Run
	cull()
end

function MapUtils:TogglePreloadVisible()
	preload.keep = not preload.keep
	if preload.frame then preload.frame:SetShown(preload.keep) end
	MapUtils:INFO("Texture preload " .. (preload.keep and "always visible" or "hidden after loading"))
end

function MapUtils:UpdateZoneDetailView()
	if container == nil or MinimapLayer.frame == nil then return end
	base.fade.Update()
	base.UpdateWorldShortcut()
	MinimapLayer.Update()
	MinimapLayer.UpdateCityDetail(true)
	SyncBlizzardArt()
	if MapUtils.UpdateCityLabels ~= nil then MapUtils:UpdateCityLabels() end
	local cull = base.cull.RunProfiled or base.cull.Run
	cull()
end

function MapUtils:RefreshZoneDetail()
	base.blizzardArtDirty = true
	base.syncedCityLevel = nil
	Update(true)
	if container ~= nil then MinimapLayer.UpdateCityDetail(true) end
	SyncBlizzardArt()
	base.UpdateWorldShortcut()
	if MapUtils.UpdateCityLabels ~= nil then MapUtils:UpdateCityLabels(true) end
end

MinimapLayer = {
	tile = 1600 / 3,
	instances = {
		[1414] = 1,
		[1415] = 0,
		[1945] = 530,
		[ZEPHRAS] = 2991
	},
	data = {},
	parsed = {},
	sources = {},
	debugInfo = {},
	scratch = {wanted = {}, caves = {}, buildings = {}, overlayIDs = {}, map3d = {}, empty = {}},
	corners = {{-1, -1}, {1, -1}, {-1, 1}, {1, 1}},
	tintState = {},
	transforms = {},
	samplePoints = {{0.25, 0.25}, {0.75, 0.25}, {0.25, 0.75}, {0.75, 0.75}, {0.5, 0.5}, {0.5, 0.9}, {0.9, 0.5}, {0.1, 0.5}, {0.5, 0.1}, {0.9, 0.9}, {0.1, 0.9}},
	masks = {},
	waterMasks = {},
	explorationMasks = {},
	explored = {},
	active = {},
	pools = {},
	maxAlpha = 1,
	maxTiles = 100,
	refWidth = 1002,
	refAspect = 1.5,
	desaturation = 0.35,
	tint = {1, 0.93, 0.8},
	terrainMaxTiles = 400,
	lodData = {},
	lodParsed = {},
	lodPath = "Interface\\AddOns\\MapUtils\\media\\minimaplod\\",
	coarse = {},
	placeCache = {},
	cityState = {},
	viewState = {},
	coarseMaxPixels = 24,
	swapTimeout = 0.5,
	coarsePath = "Interface\\AddOns\\MapUtils\\media\\minimapcoarse\\",
	caveTemplateData = {},
	caveTemplates = nil,
	caveData = {},
	caveParsed = {},
	caveActive = {},
	cavePools = {},
	cavePlaceCache = {},
	caveIntersections = {},
	caveFadeStart = 420,
	caveFadeEnd = 680,
	caveAlpha = 0,
	buildingTemplateData = {},
	buildingTemplates = nil,
	buildingData = {},
	buildingParsed = {},
	buildingActive = {},
	buildingPools = {},
	buildingPlaceCache = {},
	buildingIntersections = {},
	buildingFadeStart = 420,
	buildingFadeEnd = 680,
	buildingAlpha = 0
}

MinimapLayer.interiorLayers = {
	["cave"] = {
		["prefix"] = "c",
		["frameKey"] = "caveFrame",
		["alphaKey"] = "caveAlpha",
		["fadeStartKey"] = "caveFadeStart",
		["fadeEndKey"] = "caveFadeEnd",
		["templateDataKey"] = "caveTemplateData",
		["templatesKey"] = "caveTemplates",
		["dataKey"] = "caveData",
		["parsedKey"] = "caveParsed",
		["activeKey"] = "caveActive",
		["poolsKey"] = "cavePools",
		["placeCacheKey"] = "cavePlaceCache",
		["intersectionsKey"] = "caveIntersections"
	},
	["building"] = {
		["prefix"] = "b",
		["frameKey"] = "buildingFrame",
		["alphaKey"] = "buildingAlpha",
		["fadeStartKey"] = "buildingFadeStart",
		["fadeEndKey"] = "buildingFadeEnd",
		["templateDataKey"] = "buildingTemplateData",
		["templatesKey"] = "buildingTemplates",
		["dataKey"] = "buildingData",
		["parsedKey"] = "buildingParsed",
		["activeKey"] = "buildingActive",
		["poolsKey"] = "buildingPools",
		["placeCacheKey"] = "buildingPlaceCache",
		["intersectionsKey"] = "buildingIntersections"
	}
}

function MapUtils:AddMinimapCaveTemplates(dataFlavor, data)
	if MapUtils.GetRevealFlavor == nil or dataFlavor ~= MapUtils:GetRevealFlavor() then return end
	tinsert(MinimapLayer.caveTemplateData, data)
	MinimapLayer.caveTemplates = nil
end

function MapUtils:AddMinimapCaves(dataFlavor, instance, data)
	if MapUtils.GetRevealFlavor == nil or dataFlavor ~= MapUtils:GetRevealFlavor() then return end
	MinimapLayer.caveData[instance] = MinimapLayer.caveData[instance] or {}
	tinsert(MinimapLayer.caveData[instance], data)
	MinimapLayer.caveParsed[instance] = nil
end

function MapUtils:HasMinimapCaves()
	return next(MinimapLayer.caveData) ~= nil
end

function MapUtils:IsMinimapCavesEnabled()
	if not MapUtils:HasMinimapCaves() then return false end
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("MAPWINDOW") then return false end
	if type(MAUTTAB) == "table" and MAUTTAB["WORLDMAPCAVES"] == false then return false end

	return true
end

function MapUtils:AddMinimapBuildingTemplates(dataFlavor, data)
	if MapUtils.GetRevealFlavor == nil or dataFlavor ~= MapUtils:GetRevealFlavor() then return end
	tinsert(MinimapLayer.buildingTemplateData, data)
	MinimapLayer.buildingTemplates = nil
end

function MapUtils:AddMinimapBuildings(dataFlavor, instance, data)
	if MapUtils.GetRevealFlavor == nil or dataFlavor ~= MapUtils:GetRevealFlavor() then return end
	MinimapLayer.buildingData[instance] = MinimapLayer.buildingData[instance] or {}
	tinsert(MinimapLayer.buildingData[instance], data)
	MinimapLayer.buildingParsed[instance] = nil
end

function MapUtils:HasMinimapBuildings()
	return next(MinimapLayer.buildingData) ~= nil
end

function MapUtils:IsMinimapBuildingsEnabled()
	if not MapUtils:HasMinimapBuildings() then return false end
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("MAPWINDOW") then return false end
	if type(MAUTTAB) == "table" and MAUTTAB["WORLDMAPBUILDINGS"] == false then return false end

	return true
end

function MapUtils:IsMinimapInteriorsEnabled()
	return MapUtils:IsMinimapCavesEnabled() or MapUtils:IsMinimapBuildingsEnabled()
end

function MinimapLayer.GetInteriorTemplates(spec)
	local cached = MinimapLayer[spec.templatesKey]
	if cached ~= nil then return cached end
	local templates = {}
	for _, chunk in ipairs(MinimapLayer[spec.templateDataKey]) do
		for entry in string.gmatch(chunk, "[^;]+") do
			local idText, tileText = string.match(entry, "^(%d+)=(.+)$")
			local wmoID = idText and tonumber(idText)
			if wmoID ~= nil and tileText ~= nil then
				local list = {}
				for item in string.gmatch(tileText, "[^,]+") do
					local fid, lx0, ly0, wYds, hYds, zBucket = strsplit(":", item)
					fid, lx0, ly0, wYds, hYds = tonumber(fid), tonumber(lx0), tonumber(ly0), tonumber(wYds), tonumber(hYds)
					zBucket = tonumber(zBucket) or 0
					if fid ~= nil and lx0 ~= nil and ly0 ~= nil and wYds ~= nil and hYds ~= nil then
						tinsert(list, {fid, lx0, ly0, wYds, hYds, zBucket})
					end
				end

				if #list > 0 then templates[wmoID] = list end
			end
		end
	end

	MinimapLayer[spec.templatesKey] = templates

	return templates
end

function MinimapLayer.GetCaveTemplates()
	return MinimapLayer.GetInteriorTemplates(MinimapLayer.interiorLayers.cave)
end

function MinimapLayer.GetInteriors(spec, instance)
	local parsed = MinimapLayer[spec.parsedKey]
	if parsed[instance] ~= nil then return parsed[instance] or nil end
	local chunks = MinimapLayer[spec.dataKey][instance]
	if chunks == nil then
		parsed[instance] = false

		return nil
	end

	if type(chunks) == "string" then chunks = {chunks} end
	local list = {}
	local idx = 0
	for _, data in ipairs(chunks) do
		for entry in string.gmatch(data, "[^;]+") do
			local wmoID, ox, oy, ry, sc, minWx, maxWx, minWy, maxWy = strsplit(":", entry)
			wmoID, ox, oy, ry, sc = tonumber(wmoID), tonumber(ox), tonumber(oy), tonumber(ry), tonumber(sc)
			minWx, maxWx, minWy, maxWy = tonumber(minWx), tonumber(maxWx), tonumber(minWy), tonumber(maxWy)
			if wmoID ~= nil and ox ~= nil and oy ~= nil and ry ~= nil and sc ~= nil and minWx ~= nil and maxWx ~= nil and minWy ~= nil and maxWy ~= nil then
				idx = idx + 1
				local rad = math.rad(ry)
				tinsert(list, {wmoID, ox, oy, math.cos(rad) * sc, math.sin(rad) * sc, minWx, maxWx, minWy, maxWy, idx})
			end
		end
	end

	parsed[instance] = list

	return list
end

function MinimapLayer.GetCaves(instance)
	return MinimapLayer.GetInteriors(MinimapLayer.interiorLayers.cave, instance)
end

function MinimapLayer.ReleaseInterior(spec, key)
	local active = MinimapLayer[spec.activeKey]
	local texture = active[key]
	if texture == nil then return end
	texture:Hide()
	if texture.explorationMask then
		RemoveMapMask(texture, texture.explorationMask)
		texture.explorationMask = nil
	end
	active[key] = nil
	tinsert(MinimapLayer[spec.poolsKey][texture.continentID], texture)
end

function MinimapLayer.ReleaseCave(key)
	MinimapLayer.ReleaseInterior(MinimapLayer.interiorLayers.cave, key)
end

function MinimapLayer.HideInterior(spec)
	for key in pairs(MinimapLayer[spec.activeKey]) do
		MinimapLayer.ReleaseInterior(spec, key)
	end

	wipe(MinimapLayer[spec.placeCacheKey])
	MinimapLayer[spec.alphaKey] = 0
	local frame = MinimapLayer[spec.frameKey]
	if frame ~= nil then
		frame:SetAlpha(0)
		frame:Hide()
	end
end

function MinimapLayer.HideCaves()
	MinimapLayer.HideInterior(MinimapLayer.interiorLayers.cave)
end

function MinimapLayer.HideBuildings()
	MinimapLayer.HideInterior(MinimapLayer.interiorLayers.building)
end

function MinimapLayer.AcquireInterior(spec, continentID, mask)
	local pools = MinimapLayer[spec.poolsKey]
	local pool = pools[continentID]
	if pool == nil then
		pool = {}
		pools[continentID] = pool
	end

	local texture = tremove(pool)
	if texture == nil then
		texture = MinimapLayer[spec.frameKey]:CreateTexture(nil, "ARTWORK")
		if texture.SetSnapToPixelGrid ~= nil then texture:SetSnapToPixelGrid(false) end
		if texture.SetTexelSnappingBias ~= nil then texture:SetTexelSnappingBias(0) end
		texture.continentID = continentID
		if texture.SetDesaturation ~= nil then texture:SetDesaturation(MinimapLayer.desaturation) end
	end

	if texture.mask ~= mask then
		if texture.mask ~= nil then RemoveMapMask(texture, texture.mask) end
		if mask ~= nil then AddMapMask(texture, mask) end
		texture.mask = mask
	end

	return texture
end

function MinimapLayer.GetViewNorm(scroll)
	if scroll == nil then return 1 end
	local viewW, viewH = scroll:GetSize()
	if viewW == nil or viewH == nil or viewW <= 0 or viewH <= 0 then return 1 end
	local fitW = math.min(viewW, viewH * MinimapLayer.refAspect)
	if fitW <= 0 then return 1 end

	return MinimapLayer.refWidth / fitW
end

function MinimapLayer.GetMaxTiles(scroll)
	if scroll == nil then return MinimapLayer.maxTiles end
	local viewW, viewH = scroll:GetSize()
	if viewW == nil or viewH == nil or viewW <= 0 or viewH <= 0 then return MinimapLayer.maxTiles end
	local aspect = viewW / viewH
	local extra = math.max(1, aspect / MinimapLayer.refAspect, MinimapLayer.refAspect / aspect)

	return math.min(MinimapLayer.terrainMaxTiles, math.ceil(MinimapLayer.maxTiles * extra))
end

function MinimapLayer.GetInteriorShare(spec, tilePixels, host, tileU, spaceWidth, width, scrollContainer, viewNorm)
	local start, finish = MinimapLayer[spec.fadeStartKey], MinimapLayer[spec.fadeEndKey]
	if container.built == MODE_AREAS or container.cityMode then
		viewNorm = viewNorm or MinimapLayer.GetViewNorm(scrollContainer)
		local hasZoomLevels = type(scrollContainer.zoomLevels) == "table" and scrollContainer.zoomLevels[1] ~= nil
		if CITY_MAPS[host] and hasZoomLevels and scrollContainer.GetScaleForMinZoom then
			local minScale = scrollContainer:GetScaleForMinZoom()
			if minScale and minScale > 0 then
				local minTilePixels = tileU * spaceWidth * width * minScale * viewNorm
				if minTilePixels > start * 0.9 then
					start = math.max(start, minTilePixels * 1.15)
					finish = math.max(finish, start + 180)
				end
			end
		end

		local hostInfo = C_Map.GetMapInfo(host)
		if hostInfo and hostInfo.mapType >= Enum.UIMapType.Zone and hasZoomLevels and scrollContainer.GetScaleForMaxZoom then
			local maxScale = scrollContainer:GetScaleForMaxZoom()
			if maxScale and maxScale > 0 then
				local maxTilePixels = tileU * spaceWidth * width * maxScale * viewNorm
				if maxTilePixels < finish then
					finish = math.max(220, maxTilePixels * 0.92)
					start = math.max(140, math.min(start, finish * 0.62))
				end
			end
		end
	end

	return MinimapLayer.GetTerrainShare(tilePixels, start, finish)
end

function MinimapLayer.GetCaveShare(tilePixels, host, tileU, spaceWidth, width, scrollContainer)
	return MinimapLayer.GetInteriorShare(MinimapLayer.interiorLayers.cave, tilePixels, host, tileU, spaceWidth, width, scrollContainer)
end

function MinimapLayer.PlaceInteriorTile(spec, wanted, key, continentID, mask, fileID, zBucket, U00, V00, au, av, bu, bv, det, left, right, top, bottom, fogTint, showUnexplored)
	local active = MinimapLayer[spec.activeKey]
	local intersections = MinimapLayer[spec.intersectionsKey]
	local function EvalUV(U, V)
		local dU, dV = U - U00, V - V00

		return (bv * dU - av * dV) / det, (-bu * dU + au * dV) / det
	end

	if showUnexplored then
		wanted[key] = true
		if not active[key] then
			local texture = MinimapLayer.AcquireInterior(spec, continentID, mask)
			texture:SetDrawLayer("ARTWORK", zBucket - 8)
			local desaturation = 1 - (1 - MinimapLayer.desaturation) * fogTint[4]
			texture:SetDesaturation(fogTint[5] and 1 or desaturation)
			texture:SetVertexColor(fogTint[1] * MinimapLayer.tint[1], fogTint[2] * MinimapLayer.tint[2], fogTint[3] * MinimapLayer.tint[3], 1)
			texture:SetTexture(fileID, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE", "LINEAR")
			local ulx, uly = EvalUV(left, top)
			local llx, lly = EvalUV(left, bottom)
			local urx, ury = EvalUV(right, top)
			local lrx, lry = EvalUV(right, bottom)
			texture:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
			texture:ClearAllPoints()
			texture:SetPoint("TOPLEFT", container, "TOPLEFT", left * container.refWidth, -top * container.refHeight)
			texture:SetSize((right - left) * container.refWidth, (bottom - top) * container.refHeight)
			texture:Show()
			active[key] = texture
		end
	end

	local pieces = intersections[key]
	if not pieces then
		pieces = {}
		intersections[key] = pieces
		for index, piece in ipairs(MinimapLayer.explored[continentID] or {}) do
			local l, r = math.max(left, piece[1]), math.min(right, piece[2])
			local t, b = math.max(top, piece[3]), math.min(bottom, piece[4])
			if l < r and t < b then tinsert(pieces, {l, r, t, b, piece[5], key .. ":" .. index}) end
		end
	end

	for _, piece in ipairs(pieces) do
		local l, r, t, b, explorationMask, pieceKey = unpack(piece)
		wanted[pieceKey] = true
		if not active[pieceKey] then
			local texture = MinimapLayer.AcquireInterior(spec, continentID, mask)
			texture:SetDrawLayer("ARTWORK", zBucket)
			texture:SetDesaturation(MinimapLayer.desaturation)
			texture:SetVertexColor(unpack(MinimapLayer.tint))
			texture:SetTexture(fileID, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE", "LINEAR")
			local ulx, uly = EvalUV(l, t)
			local llx, lly = EvalUV(l, b)
			local urx, ury = EvalUV(r, t)
			local lrx, lry = EvalUV(r, b)
			texture:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
			texture:ClearAllPoints()
			texture:SetPoint("TOPLEFT", container, "TOPLEFT", l * container.refWidth, -t * container.refHeight)
			texture:SetSize((r - l) * container.refWidth, (b - t) * container.refHeight)
			AddMapMask(texture, explorationMask)
			texture.explorationMask = explorationMask
			texture:Show()
			active[pieceKey] = texture
		end
	end
end

function MinimapLayer.CollectVisibleInteriorTiles(c, tiles, minX, maxX, minY, maxY)
	local ox, oy, cs, sn = c[2], c[3], c[4], c[5]
	local visIdx = {}
	local subParts = {}
	for ti = 1, #tiles do
		local t = tiles[ti]
		local lx0, ly0 = t[2], t[3]
		local lx1, ly1 = lx0 + t[4], ly0 + t[5]
		local wx00, wy00 = ox - (cs * lx0 - sn * ly1), oy - (sn * lx0 + cs * ly1)
		local wx10, wy10 = ox - (cs * lx1 - sn * ly1), oy - (sn * lx1 + cs * ly1)
		local wx01, wy01 = ox - (cs * lx0 - sn * ly0), oy - (sn * lx0 + cs * ly0)
		local wx11, wy11 = wx10 + wx01 - wx00, wy10 + wy01 - wy00
		if math.max(wx00, wx10, wx01, wx11) >= minX and math.min(wx00, wx10, wx01, wx11) <= maxX and math.max(wy00, wy10, wy01, wy11) >= minY and math.min(wy00, wy10, wy01, wy11) <= maxY then
			tinsert(visIdx, ti)
			tinsert(subParts, tostring(ti))
		end
	end

	return visIdx, subParts
end

function MinimapLayer.PlaceInterior(spec, wanted, source, continentID, mask, transform, minX, maxX, minY, maxY, fogTint, showUnexplored, tintKey)
	local items = MinimapLayer.GetInteriors(spec, source.instance)
	if items == nil or #items == 0 then return 0 end
	local templates = MinimapLayer.GetInteriorTemplates(spec)
	local visible = {}
	local idParts = {}
	local tileCount = 0
	for i = 1, #items do
		local c = items[i]
		local tiles = c[7] >= minX and c[6] <= maxX and c[9] >= minY and c[8] <= maxY and templates[c[1]] or nil
		if tiles ~= nil then
			if #tiles <= 16 then
				tinsert(visible, {c, tiles, nil})
				tinsert(idParts, tostring(c[10]))
				tileCount = tileCount + #tiles
			else
				local visIdx, subParts = MinimapLayer.CollectVisibleInteriorTiles(c, tiles, minX, maxX, minY, maxY)
				if #visIdx > 0 then
					tinsert(visible, {c, tiles, visIdx})
					tinsert(idParts, c[10] .. "(" .. table.concat(subParts, ",") .. ")")
					tileCount = tileCount + #visIdx
				end
			end
		end
	end

	if #visible == 0 then return 0 end
	local cacheKey = format("%s:%s:%s", table.concat(idParts, ","), tostring(showUnexplored), tintKey)
	local placeCache = MinimapLayer[spec.placeCacheKey]
	local active = MinimapLayer[spec.activeKey]
	local cached = placeCache[source.id]
	local reuse = cached ~= nil and cached.key == cacheKey
	if reuse then
		for key in pairs(cached.wanted) do
			if not active[key] then
				reuse = false
				break
			end
		end
	end

	local sourceWanted = reuse and cached.wanted or {}
	if not reuse then
		local prefix = spec.prefix
		for i = 1, #visible do
			local entry = visible[i]
			local c, tiles, visIdx = entry[1], entry[2], entry[3]
			local ox, oy, cs, sn, placeIdx = c[2], c[3], c[4], c[5], c[10]
			local n = visIdx and #visIdx or #tiles
			for j = 1, n do
				local ti = visIdx and visIdx[j] or j
				local t = tiles[ti]
				local lx0, ly0, wYds, hYds = t[2], t[3], t[4], t[5]
				local lx1, ly1 = lx0 + wYds, ly0 + hYds
				local U00, V00 = MinimapLayer.ToWorld(transform, ox - (cs * lx0 - sn * ly1), oy - (sn * lx0 + cs * ly1))
				local U10, V10 = MinimapLayer.ToWorld(transform, ox - (cs * lx1 - sn * ly1), oy - (sn * lx1 + cs * ly1))
				local U01, V01 = MinimapLayer.ToWorld(transform, ox - (cs * lx0 - sn * ly0), oy - (sn * lx0 + cs * ly0))
				local U11, V11 = U10 + U01 - U00, V10 + V01 - V00
				local au, av = U10 - U00, U01 - U00
				local bu, bv = V10 - V00, V01 - V00
				local det = au * bv - av * bu
				if math.abs(det) > 1e-12 then
					local left = math.min(U00, U10, U01, U11)
					local right = math.max(U00, U10, U01, U11)
					local top = math.min(V00, V10, V01, V11)
					local bottom = math.max(V00, V10, V01, V11)
					if right > left and bottom > top then
						local key = format("%s:%d:%d:%d", prefix, source.id, placeIdx, ti)
						MinimapLayer.PlaceInteriorTile(spec, sourceWanted, key, continentID, mask, t[1], t[6], U00, V00, au, av, bu, bv, det, left, right, top, bottom, fogTint, showUnexplored)
					end
				end
			end
		end

		placeCache[source.id] = {
			["key"] = cacheKey,
			["wanted"] = sourceWanted
		}
	end

	for key in pairs(sourceWanted) do
		wanted[key] = true
	end

	return tileCount
end

function MinimapLayer.PlaceCaves(wanted, source, continentID, mask, transform, minX, maxX, minY, maxY, fogTint, showUnexplored, tintKey)
	return MinimapLayer.PlaceInterior(MinimapLayer.interiorLayers.cave, wanted, source, continentID, mask, transform, minX, maxX, minY, maxY, fogTint, showUnexplored, tintKey)
end

function MinimapLayer.PlaceBuildings(wanted, source, continentID, mask, transform, minX, maxX, minY, maxY, fogTint, showUnexplored, tintKey)
	return MinimapLayer.PlaceInterior(MinimapLayer.interiorLayers.building, wanted, source, continentID, mask, transform, minX, maxX, minY, maxY, fogTint, showUnexplored, tintKey)
end

function MapUtils:AddMinimapCoarse(dataFlavor, instance, name)
	if MapUtils.GetRevealFlavor == nil or dataFlavor ~= MapUtils:GetRevealFlavor() then return end
	MinimapLayer.coarse[instance] = name
end

function MapUtils:AddMinimapTiles(dataFlavor, instance, data)
	if MapUtils.GetRevealFlavor == nil or dataFlavor ~= MapUtils:GetRevealFlavor() then return end
	MinimapLayer.data[instance] = data
end

function MinimapLayer.GetTiles(instance)
	if MinimapLayer.parsed[instance] ~= nil then return MinimapLayer.parsed[instance] end
	local data = MinimapLayer.data[instance]
	if data == nil then return nil end
	local tiles = {}
	for key, fileID in string.gmatch(data, "(%d+)=(%d+)") do
		tiles[tonumber(key)] = tonumber(fileID)
	end

	MinimapLayer.parsed[instance] = tiles

	return tiles
end

function MinimapLayer.GetSources(continentID)
	local list = MinimapLayer.sources[continentID]
	if list ~= nil then return list end
	list = {}
	MinimapLayer.sources[continentID] = list
	local instance = MinimapLayer.instances[continentID]
	if instance == nil then return list end
	tinsert(
		list,
		{
			["id"] = continentID,
			["continentID"] = continentID,
			["instance"] = instance,
			["mapID"] = continentID
		}
	)

	if C_Map.GetWorldPosFromMapPos == nil or CreateVector2D == nil then return list end
	local extra = {}
	for _, child in ipairs(C_Map.GetMapChildrenInfo(continentID, Enum.UIMapType.Zone, false) or {}) do
		local childInstance = C_Map.GetWorldPosFromMapPos(child.mapID, CreateVector2D(0.5, 0.5))
		if childInstance ~= nil and childInstance ~= instance and MinimapLayer.data[childInstance] ~= nil then
			local source = extra[childInstance]
			if source == nil then
				source = {
					["id"] = continentID * 100000 + childInstance,
					["continentID"] = continentID,
					["instance"] = childInstance,
					["mapID"] = child.mapID,
					["bounds"] = {}
				}

				extra[childInstance] = source
				tinsert(list, source)
			end

			local bounds = source.bounds
			for _, corner in ipairs({{0, 0}, {1, 1}}) do
				local _, position = C_Map.GetWorldPosFromMapPos(child.mapID, CreateVector2D(corner[1], corner[2]))
				if position ~= nil then
					local yardX, yardY = position:GetXY()
					bounds[1], bounds[2] = math.min(bounds[1] or yardX, yardX), math.max(bounds[2] or yardX, yardX)
					bounds[3], bounds[4] = math.min(bounds[3] or yardY, yardY), math.max(bounds[4] or yardY, yardY)
				end
			end
		end
	end

	return list
end

function MinimapLayer.GetTransform(source)
	local transform = MinimapLayer.transforms[source.id]
	if transform ~= nil then return transform or nil end
	MinimapLayer.transforms[source.id] = false
	if C_Map.GetWorldPosFromMapPos == nil or CreateVector2D == nil then return nil end
	local left, right, top, bottom = RectOn(source.mapID, SPACE_OF[source.continentID])
	if left == nil or right <= left or bottom <= top then return nil end
	local points = {}
	for _, point in ipairs(MinimapLayer.samplePoints) do
		local instance, position = C_Map.GetWorldPosFromMapPos(source.mapID, CreateVector2D(point[1], point[2]))
		if position ~= nil and instance == source.instance then
			local count = #points
			local usable = count < 2
			if count == 2 then usable = (points[2][5] - points[1][5]) * (point[2] - points[1][6]) - (points[2][6] - points[1][6]) * (point[1] - points[1][5]) ~= 0 end
			if usable then
				local yardX, yardY = position:GetXY()
				tinsert(points, {yardX, yardY, left + point[1] * (right - left), top + point[2] * (bottom - top), point[1], point[2]})
				if #points == 3 then break end
			end
		end
	end

	if #points < 3 then return nil end
	local dX1, dY1 = points[2][1] - points[1][1], points[2][2] - points[1][2]
	local dX2, dY2 = points[3][1] - points[1][1], points[3][2] - points[1][2]
	local denominator = dX1 * dY2 - dY1 * dX2
	if denominator == 0 then return nil end
	local du1, du2 = points[2][3] - points[1][3], points[3][3] - points[1][3]
	local dv1, dv2 = points[2][4] - points[1][4], points[3][4] - points[1][4]
	local a, b = (du1 * dY2 - dY1 * du2) / denominator, (dX1 * du2 - du1 * dX2) / denominator
	local c, d = (dv1 * dY2 - dY1 * dv2) / denominator, (dX1 * dv2 - dv1 * dX2) / denominator
	transform = {points[1][3] - a * points[1][1] - b * points[1][2], points[1][4] - c * points[1][1] - d * points[1][2], a, b, c, d}
	local flavorShifts = TILE_SHIFTS[MapUtils:GetFlavor() or ""]
	local shift = flavorShifts and flavorShifts[source.id]
	if shift ~= nil then
		transform[1] = transform[1] + a * shift[1] + b * shift[2]
		transform[2] = transform[2] + c * shift[1] + d * shift[2]
	end
	local det = a * d - b * c
	if det == 0 then return nil end
	transform[7] = det
	MinimapLayer.transforms[source.id] = transform

	return transform
end

function MinimapLayer.ToWorld(transform, x, y)
	return transform[1] + transform[3] * x + transform[4] * y, transform[2] + transform[5] * x + transform[6] * y
end

function MinimapLayer.ToYards(transform, u, v)
	local du, dv = u - transform[1], v - transform[2]

	return (transform[6] * du - transform[4] * dv) / transform[7], (transform[3] * dv - transform[5] * du) / transform[7]
end

function MinimapLayer.GetMask(continentID)
	local geometry = base.continents[continentID] and base.continents[continentID].maskGeometry
	if geometry == nil then return nil end
	local mask = MinimapLayer.masks[continentID]
	if mask == nil then
		mask = MinimapLayer.frame:CreateMaskTexture()
		MinimapLayer.masks[continentID] = mask
	end

	mask.mapMaskGroup = WORLD
	SetMapMaskTexture(mask, geometry[1], "CLAMPTOBLACKADDITIVE")
	mask:SetSize(geometry[2], geometry[3])
	mask:ClearAllPoints()
	mask:SetPoint("TOPLEFT", container, "TOPLEFT", geometry[4], geometry[5])

	return mask
end

function MinimapLayer.Release(key)
	local texture = MinimapLayer.active[key]
	texture:Hide()
	if texture.explorationMask then
		RemoveMapMask(texture, texture.explorationMask)
		texture.explorationMask = nil
	end
	MinimapLayer.active[key] = nil
	tinsert(MinimapLayer.pools[texture.continentID], texture)
end

function MinimapLayer.HideAll()
	for key in pairs(MinimapLayer.active) do
		MinimapLayer.Release(key)
	end

	wipe(MinimapLayer.placeCache)
	MinimapLayer.HideCaves()
	MinimapLayer.HideBuildings()
	if MapUtils.HideMap3D ~= nil then MapUtils:HideMap3D() end
	MinimapLayer.alpha, MinimapLayer.cityAlpha = 0, 0
	if MinimapLayer.frame ~= nil then MinimapLayer.frame:SetAlpha(0) end
	for _, city in pairs(cities) do
		if city.terrain ~= nil then city.terrain:SetAlpha(0) end
	end

	MinimapLayer.signature = nil
end

function MinimapLayer.Acquire(continentID, mask, parent)
	local pool = MinimapLayer.pools[continentID]
	if pool == nil then
		pool = {}
		MinimapLayer.pools[continentID] = pool
	end

	local texture = tremove(pool)
	if texture == nil then
		texture = MinimapLayer.frame:CreateTexture(nil, "ARTWORK")
		if texture.SetSnapToPixelGrid ~= nil then texture:SetSnapToPixelGrid(false) end
		if texture.SetTexelSnappingBias ~= nil then texture:SetTexelSnappingBias(0) end
		texture.continentID = continentID
		if texture.SetDesaturation ~= nil then texture:SetDesaturation(MinimapLayer.desaturation) end
	end

	texture:SetParent(parent or MinimapLayer.frame)
	if texture.mask ~= mask then
		if texture.mask ~= nil then RemoveMapMask(texture, texture.mask) end
		if mask ~= nil then AddMapMask(texture, mask) end
		texture.mask = mask
	end

	return texture
end

function MinimapLayer.CollectExploration(continentID, mapID, usedMasks)
	local left, right, top, bottom
	if container.built == MODE_FULL then
		left, right, top, bottom = ArtRect(mapID, container.space)
	else
		left, right, top, bottom = RectOn(mapID, container.space)
	end

	local layers = C_Map.GetMapArtLayers(mapID)
	local layer = layers and layers[1]
	if left == nil or right <= left or bottom <= top or not layer or layer.layerWidth <= 0 or layer.layerHeight <= 0 then return end
	local sx, sy = (right - left) / layer.layerWidth, (bottom - top) / layer.layerHeight
	local explored = C_MapExplorationInfo.GetExploredMapTextures(mapID)
	local pieces = MinimapLayer.explored[continentID]
	for _, info in ipairs(explored or {}) do
		local cols, rows = math.ceil(info.textureWidth / layer.tileWidth), math.ceil(info.textureHeight / layer.tileHeight)
		for row = 1, rows do
			local height, fileHeight = GetTileSize(info.textureHeight, layer.tileHeight, row, rows)
			for col = 1, cols do
				local fileID = info.fileDataIDs[(row - 1) * cols + col]
				if fileID and fileID > 0 then
					local width, fileWidth = GetTileSize(info.textureWidth, layer.tileWidth, col, cols)
					local x = left + (info.offsetX + (col - 1) * layer.tileWidth) * sx
					local y = top + (info.offsetY + (row - 1) * layer.tileHeight) * sy
					local index = #usedMasks + 1
					local mask = MinimapLayer.explorationMasks[index]
					if not mask then
						mask = MinimapLayer.frame:CreateMaskTexture()
						MinimapLayer.explorationMasks[index] = mask
					end

					mask.mapMaskGroup = mapID
					SetMapMaskTexture(mask, fileID, "CLAMP")
					mask:ClearAllPoints()
					mask:SetPoint("TOPLEFT", container, "TOPLEFT", x * container.refWidth, -y * container.refHeight)
					mask:SetSize(fileWidth * sx * container.refWidth, fileHeight * sy * container.refHeight)
					tinsert(usedMasks, mask)
					tinsert(pieces, {x, x + width * sx, y, y + height * sy, mask})
				end
			end
		end
	end
end

function MinimapLayer.UpdateExploration(host)
	local signature = container.built == MODE_AREAS and host or container.space
	if MinimapLayer.explorationSignature == signature then return end
	for _, pieces in pairs(MinimapLayer.intersections or {}) do
		for _, piece in ipairs(pieces) do
			if MinimapLayer.active[piece[6]] then MinimapLayer.Release(piece[6]) end
		end
	end

	for _, pieces in pairs(MinimapLayer.caveIntersections or {}) do
		for _, piece in ipairs(pieces) do
			if MinimapLayer.caveActive[piece[6]] then MinimapLayer.ReleaseCave(piece[6]) end
		end
	end

	for _, pieces in pairs(MinimapLayer.buildingIntersections or {}) do
		for _, piece in ipairs(pieces) do
			if MinimapLayer.buildingActive[piece[6]] then MinimapLayer.ReleaseInterior(MinimapLayer.interiorLayers.building, piece[6]) end
		end
	end

	wipe(MinimapLayer.placeCache)
	wipe(MinimapLayer.cavePlaceCache)
	wipe(MinimapLayer.buildingPlaceCache)
	MinimapLayer.signature = nil
	MinimapLayer.explorationSignature = signature
	MinimapLayer.explorationGen = (MinimapLayer.explorationGen or 0) + 1
	MinimapLayer.intersections = {}
	MinimapLayer.caveIntersections = {}
	MinimapLayer.buildingIntersections = {}
	local hostInfo = C_Map.GetMapInfo(host)
	local singleZone = container.built == MODE_AREAS and hostInfo and hostInfo.mapType == Enum.UIMapType.Zone
	local usedMasks = {}
	for _, continentID in ipairs(CONTINENTS) do
		MinimapLayer.explored[continentID] = {}
		local entry = base.continents[continentID]
		if entry and entry.drawn and (container.built == MODE_FULL or host == WORLD or GetContinent(host) == continentID) then
			if singleZone then
				if GetContinent(host) == continentID then MinimapLayer.CollectExploration(continentID, host, usedMasks) end
			elseif STANDALONE_ZONES[continentID] then
				MinimapLayer.CollectExploration(continentID, continentID, usedMasks)
			else
				for _, info in ipairs(C_Map.GetMapChildrenInfo(continentID, Enum.UIMapType.Zone, false) or {}) do
					MinimapLayer.CollectExploration(continentID, info.mapID, usedMasks)
				end
			end
		end
	end
end

function MinimapLayer.GetTintKey(fogTint)
	local state = MinimapLayer.tintState
	if state.key == nil or state[1] ~= fogTint[1] or state[2] ~= fogTint[2] or state[3] ~= fogTint[3] or state[4] ~= fogTint[4] or state[5] ~= fogTint[5] then
		state[1], state[2], state[3], state[4], state[5] = fogTint[1], fogTint[2], fogTint[3], fogTint[4], fogTint[5]
		state.key = format("%.3f,%.3f,%.3f,%.3f,%s", fogTint[1], fogTint[2], fogTint[3], fogTint[4], tostring(fogTint[5]))
	end

	return state.key
end

function MinimapLayer.Place(wanted, key, continentID, mask, transform, northX, westY, size, source, fogTint, fadedLOD, tileX, tileY, city)
	local u1, v1 = MinimapLayer.ToWorld(transform, northX, westY)
	local u2, v2 = MinimapLayer.ToWorld(transform, northX - size, westY - size)
	local left, right = math.min(u1, u2), math.max(u1, u2)
	local top, bottom = math.min(v1, v2), math.max(v1, v2)
	local width, height = right - left, bottom - top
	wanted[key] = true
	if not MinimapLayer.active[key] then
		local texture = MinimapLayer.Acquire(continentID, mask, city and city.terrain)
		local keyText = tostring(key)
		texture:SetDrawLayer("ARTWORK", keyText:find("^coarse") and -3 or keyText:find("^%-") and -2 or -1)
		local desaturation = 1 - (1 - MinimapLayer.desaturation) * fogTint[4]
		texture:SetDesaturation(fogTint[5] and 1 or desaturation)
		texture:SetVertexColor(fogTint[1] * MinimapLayer.tint[1], fogTint[2] * MinimapLayer.tint[2], fogTint[3] * MinimapLayer.tint[3], 1)
		local group = fadedLOD and fadedLOD.group
		local name = group and fadedLOD.pieces[math.floor(tileX / group) * 64 + math.floor(tileY / group)]
		if name then
			local x, y = tileX % group, tileY % group
			texture:SetTexture(MinimapLayer.lodPath .. name, nil, nil, "LINEAR")
			texture:SetTexCoord(x / group, (x + 1) / group, y / group, (y + 1) / group)
		else
			texture:SetTexture(source, "CLAMP", "CLAMP", "LINEAR")
			texture:SetTexCoord(0, 1, 0, 1)
		end
		texture:ClearAllPoints()
		texture:SetPoint("TOPLEFT", container, "TOPLEFT", left * container.refWidth, -top * container.refHeight)
		texture:SetSize(width * container.refWidth, height * container.refHeight)
		texture:Show()
		MinimapLayer.active[key] = texture
	end

	if not city then
		for mapID, overlay in pairs(MinimapLayer.cityOverlays) do
			local l, r, t, b = unpack(overlay.bounds)
			if left < r and right > l and top < b and bottom > t then
				MinimapLayer.Place(wanted, key .. ":city:" .. mapID, continentID, overlay.mask, transform, northX, westY, size, source, fogTint, fadedLOD, tileX, tileY, overlay)
			end
		end
	end

	local pieces = MinimapLayer.intersections[key]
	if not pieces then
		pieces = {}
		MinimapLayer.intersections[key] = pieces
		for index, piece in ipairs(MinimapLayer.explored[continentID]) do
			local l, r = math.max(left, piece[1]), math.min(right, piece[2])
			local t, b = math.max(top, piece[3]), math.min(bottom, piece[4])
			if l < r and t < b then
				tinsert(pieces, {l, r, t, b, piece[5], key .. ":" .. index})
			end
		end
	end

	for _, piece in ipairs(pieces) do
		local l, r, t, b, explorationMask, pieceKey = unpack(piece)
		wanted[pieceKey] = true
		if not MinimapLayer.active[pieceKey] then
			local texture = MinimapLayer.Acquire(continentID, mask, city and city.terrain)
			texture:SetDrawLayer("ARTWORK", 0)
			texture:SetDesaturation(MinimapLayer.desaturation)
			texture:SetVertexColor(unpack(MinimapLayer.tint))
			texture:SetTexture(source, "CLAMP", "CLAMP", "LINEAR")
			texture:SetTexCoord((l - left) / width, (r - left) / width, (t - top) / height, (b - top) / height)
			texture:ClearAllPoints()
			texture:SetPoint("TOPLEFT", container, "TOPLEFT", l * container.refWidth, -t * container.refHeight)
			texture:SetSize((r - l) * container.refWidth, (b - t) * container.refHeight)
			AddMapMask(texture, explorationMask)
			texture.explorationMask = explorationMask
			texture:Show()
			MinimapLayer.active[pieceKey] = texture
		end
	end
end

function MinimapLayer.GetWaterMask(source, tileX, tileY, transform)
	local lod = MinimapLayer.GetLOD(source.instance)
	if lod == nil then return nil end
	local col, row = math.floor(tileX / lod.group), math.floor(tileY / lod.group)
	local name = lod.masks[col * 64 + row]
	if name == nil then return nil end
	local key = source.id * 4096 + col * 64 + row
	local mask = MinimapLayer.waterMasks[key]
	if mask == nil then
		mask = MinimapLayer.frame:CreateMaskTexture()
		mask.mapMaskGroup = source.continentID
		SetMapMaskTexture(mask, MinimapLayer.lodPath .. name, "CLAMP")
		local size = lod.group * MinimapLayer.tile
		local northX, westY = (32 - row * lod.group) * MinimapLayer.tile, (32 - col * lod.group) * MinimapLayer.tile
		local u1, v1 = MinimapLayer.ToWorld(transform, northX, westY)
		local u2, v2 = MinimapLayer.ToWorld(transform, northX - size, westY - size)
		mask:SetPoint("TOPLEFT", container, "TOPLEFT", math.min(u1, u2) * container.refWidth, -math.min(v1, v2) * container.refHeight)
		mask:SetSize(math.abs(u2 - u1) * container.refWidth, math.abs(v2 - v1) * container.refHeight)
		MinimapLayer.waterMasks[key] = mask
	end

	return mask
end

function MinimapLayer.GetLOD(instance)
	if MinimapLayer.lodParsed[instance] ~= nil then return MinimapLayer.lodParsed[instance] or nil end
	local data = MinimapLayer.lodData[instance]
	if data == nil then
		MinimapLayer.lodParsed[instance] = false

		return nil
	end

	local pieces, waterMasks = {}, {}
	for key, name, mask in string.gmatch(data.pieces, "(%d+)=([%w_]+)/([%w_]+)") do
		pieces[tonumber(key)] = name
		waterMasks[tonumber(key)] = mask
	end

	MinimapLayer.lodParsed[instance] = {
		["group"] = data.group,
		["pieces"] = pieces,
		["masks"] = waterMasks
	}

	return MinimapLayer.lodParsed[instance]
end

function MapUtils:AddExtraZoneArt(dataFlavor, continentID, region, layerWidth, layerHeight, files, mask)
	if MapUtils.GetRevealFlavor == nil or dataFlavor ~= MapUtils:GetRevealFlavor() then return end
	local list = base.extraData[continentID]
	if list == nil then
		list = {}
		base.extraData[continentID] = list
	end

	tinsert(
		list,
		{
			["region"] = region,
			["layer"] = {
				["layerWidth"] = layerWidth,
				["layerHeight"] = layerHeight,
				["tileWidth"] = 256,
				["tileHeight"] = 256
			},
			["files"] = files,
			["mask"] = mask
		}
	)
end

function base.DrawExtraArt(continentID)
	local entry = base.continents[continentID]
	local list = base.extraData[continentID]
	if entry == nil or entry.mask == nil or list == nil then return end
	local source = MinimapLayer.GetSources(continentID)[1]
	local transform = source and MinimapLayer.GetTransform(source)
	if transform == nil then return end
	for index, art in ipairs(list) do
		base.DrawExtraTiles(continentID, index, art, entry, transform)
	end
end

function base.DrawExtraTiles(continentID, index, art, entry, transform)
	do
		local minX, maxX, minY, maxY = unpack(art.region)
		local u1, v1 = MinimapLayer.ToWorld(transform, maxX, maxY)
		local u2, v2 = MinimapLayer.ToWorld(transform, minX, minY)
		local left, top = math.min(u1, u2) * container.refWidth, math.min(v1, v2) * container.refHeight
		local width, height = math.abs(u2 - u1) * container.refWidth, math.abs(v2 - v1) * container.refHeight
		local edgeKey = continentID .. ":" .. index
		base.extraEdges = base.extraEdges or {}
		local edge = base.extraEdges[edgeKey]
		if edge == nil then
			edge = container:CreateMaskTexture()
			edge.mapMaskGroup = continentID
			SetMapMaskTexture(edge, art.mask and MASK_PATH .. art.mask or EDGE_PATH, "CLAMPTOBLACKADDITIVE")
			base.extraEdges[edgeKey] = edge
		end

		edge:ClearAllPoints()
		edge:SetPoint("TOPLEFT", container, "TOPLEFT", left, -top)
		edge:SetSize(width, height)
		local layer = art.layer
		local scaleX, scaleY = width / layer.layerWidth, height / layer.layerHeight
		local cols = math.ceil(layer.layerWidth / layer.tileWidth)
		local rows = math.ceil(layer.layerHeight / layer.tileHeight)
		for row = 1, rows do
			local pixelHeight, fileHeight = GetTileSize(layer.layerHeight, layer.tileHeight, row, rows)
			for col = 1, cols do
				local fileID = art.files[(row - 1) * cols + col]
				if fileID ~= nil then
					local pixelWidth, fileWidth = GetTileSize(layer.layerWidth, layer.tileWidth, col, cols)
					local key = edgeKey .. ":" .. row .. ":" .. col
					local texture = base.extra[key]
					if texture == nil then
						texture = container:CreateTexture(nil, "ARTWORK")
						if not art.mask then AddMapMask(texture, entry.mask) end
						AddMapMask(texture, edge)
						base.extra[key] = texture
					end

					texture:SetTexture(fileID, nil, nil, "TRILINEAR")
					texture:SetTexCoord(0, pixelWidth / fileWidth, 0, pixelHeight / fileHeight)
					texture:SetSize(pixelWidth * scaleX, pixelHeight * scaleY)
					texture:ClearAllPoints()
					texture:SetPoint("TOPLEFT", container, "TOPLEFT", left + layer.tileWidth * (col - 1) * scaleX, -(top + layer.tileHeight * (row - 1) * scaleY))
					texture.used = true
				end
			end
		end
	end
end

function MapUtils:AddMinimapLOD(dataFlavor, instance, group, data)
	if MapUtils.GetRevealFlavor == nil or dataFlavor ~= MapUtils:GetRevealFlavor() then return end
	MinimapLayer.lodData[instance] = {
		["group"] = group,
		["pieces"] = data
	}
end

function MinimapLayer.ShowCityDetail(mapID, detail, host, width, height, level)
	local child = WorldMapFrame.ScrollContainer.Child
	local frame = detail.frame
	if frame == nil then
		frame = CreateFrame("FRAME", nil, child)
		if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(frame) end
		frame:EnableMouse(false)
		frame.texture = frame:CreateTexture(nil, "ARTWORK")
		frame.texture:SetTexture("Interface\\AddOns\\MapUtils\\media\\" .. detail[1], nil, nil, "TRILINEAR")
		frame.texture:SetAllPoints(frame)
		frame.texture:SetDesaturation(MinimapLayer.desaturation)
		frame.texture:SetVertexColor(unpack(MinimapLayer.tint))
		detail.frame = frame
	end

	local continentID = GetContinent(mapID)
	local source = continentID and SPACE_OF[continentID] == container.space and MinimapLayer.GetSources(continentID)[1]
	local transform = source and MinimapLayer.GetTransform(source)
	local point, _, _, offsetX, offsetY = container:GetPoint(1)
	if transform and point and container.refWidth then
		local containerScale = container:GetScale()
		local key = format("%s:%.6f:%.3f:%.3f:%s", tostring(container.space), containerScale, offsetX, offsetY, tostring(container.refWidth))
		if frame.placement ~= key then
			local u1, v1 = MinimapLayer.ToWorld(transform, detail[2], detail[3])
			local u2, v2 = MinimapLayer.ToWorld(transform, detail[2] - 1024, detail[3] - 1024)
			local left, top = math.min(u1, u2) * container.refWidth, math.min(v1, v2) * container.refHeight
			frame:ClearAllPoints()
			frame:SetPoint("TOPLEFT", child, "TOPLEFT", (offsetX + left) * containerScale, (offsetY - top) * containerScale)
			frame:SetSize(math.abs(u2 - u1) * container.refWidth * containerScale, math.abs(v2 - v1) * container.refHeight * containerScale)
			frame.placement = key
			frame.host, frame.width, frame.height = host, width, height
		end
	elseif frame.placement ~= nil or frame.host ~= host or frame.width ~= width or frame.height ~= height then
		frame.placement = nil
		local firstInstance, first = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(0, 0))
		local lastInstance, last = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(1, 1))
		if first == nil or last == nil or firstInstance ~= 0 or lastInstance ~= 0 then return false end
		local north, west = first:GetXY()
		local south, east = last:GetXY()
		if north <= south or west <= east then return false end

		local left, right, top, bottom = 0, 1, 0, 1
		if host ~= mapID then
			local hostLeft, hostRight, hostTop, hostBottom = RawSpaceRect(host)
			local cityLeft, cityRight, cityTop, cityBottom = ArtRect(mapID, container.space)
			if hostLeft == nil or cityLeft == nil then return false end
			left, right = hostLeft + cityLeft * (hostRight - hostLeft), hostLeft + cityRight * (hostRight - hostLeft)
			top, bottom = hostTop + cityTop * (hostBottom - hostTop), hostTop + cityBottom * (hostBottom - hostTop)
		end

		local scaleX = (right - left) * width / (west - east)
		local scaleY = (bottom - top) * height / (north - south)
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", child, "TOPLEFT", left * width + (west - detail[3]) * scaleX, -top * height - (north - detail[2]) * scaleY)
		frame:SetSize(1024 * scaleX, 1024 * scaleY)
		frame.host, frame.width, frame.height = host, width, height
	end

	frame:SetFrameLevel(level or child:GetFrameLevel() + FRAME_LEVEL_OFFSET + 8)

	return true
end

function MinimapLayer.GetTerrainShare(tilePixels, start, finish)
	return (tilePixels - start) / (finish - start)
end

function MinimapLayer.UpdateCityDetail(force)
	local host = WorldMapFrame:GetMapID()
	local scroll = WorldMapFrame.ScrollContainer
	local flavor = MapUtils:GetFlavor()
	local supported = flavor == "era" or flavor == "tbc" or flavor == "forever"
	local width, height = scroll.Child:GetSize()
	local world = container:IsShown() and container.built == MODE_FULL and not container.cityMode
	local cityStart, cityEnd = MapUtils:GetTerrainFadeThresholds(true)
	local viewNorm = MinimapLayer.GetViewNorm(scroll)
	local terrainFrame = MinimapLayer.frame
	local scale = MapUtils:GetCanvasScale(scroll) or 0
	local changed = base.Changed(MinimapLayer.cityState, host, scale, width or 0, height or 0, viewNorm, world, container:IsShown(), GetEmbeddedCityStyle(host) or false, cityStart or 0, cityEnd or 0, terrainFrame and terrainFrame:GetAlpha() or 0, container.signature or false)
	if not force and not changed then return end
	local embeddedStyle = GetEmbeddedCityStyle(host)
	local hidden3D = base.cull.hiddenBy3D == true
	for mapID, city in pairs(cities) do
		local embedded = embeddedStyle ~= nil and CITY_MAPS[mapID] == true and container:IsShown()
		city.frame:SetShown((not hidden3D and world or embedded) and city.count > 0)
		if city.terrain then city.terrain:SetShown(embedded and embeddedStyle ~= "MAP" and not UNDERGROUND[mapID]) end
	end

	local prevCityDetailHost = MinimapLayer.cityDetailHost
	MinimapLayer.cityDetailHost = nil
	for mapID, detail in pairs(UNDERGROUND) do
		local city = cities[mapID]
		local alpha = 0
		local onCityMap = host == mapID
		local embedded = embeddedStyle and city and city.frame:IsShown()
		local detailStyle = GetStyle(mapID)
		local canShow = supported and detailStyle ~= "MAP" and width ~= nil and height ~= nil and width > 0 and height > 0 and (onCityMap or embedded or world and city and city.count > 0)
		local level = embedded and city.frame:GetFrameLevel() + 4
		if canShow and MinimapLayer.ShowCityDetail(mapID, detail, host, width, height, level) then
			local mask = (embedded or world and not onCityMap) and city and city.masked and city.mask or nil
			if detail.frame.cityMask ~= mask then
				if detail.frame.cityMask then RemoveMapMask(detail.frame.texture, detail.frame.cityMask) end
				if mask then AddMapMask(detail.frame.texture, mask) end
				detail.frame.cityMask = mask
			end

			if detailStyle == "TERRAIN" then
				alpha = MinimapLayer.maxAlpha
			elseif onCityMap or embedded then
				local tilePixels = detail.frame:GetWidth() * MinimapLayer.tile / 1024 * scale * viewNorm
				alpha = MinimapLayer.maxAlpha * math.max(0, math.min(1, MinimapLayer.GetTerrainShare(tilePixels, cityStart, cityEnd)))
			elseif terrainFrame then
				alpha = terrainFrame:GetAlpha()
			end
		end

		if detail.frame then
			detail.frame:SetAlpha(alpha)
			detail.frame:SetShown(alpha > 0)
		end

		if onCityMap and alpha >= MinimapLayer.maxAlpha then MinimapLayer.cityDetailHost = host end
	end

	if MinimapLayer.cityDetailHost ~= prevCityDetailHost then base.blizzardArtDirty = true end
end

function MinimapLayer.PadRange(x0, x1, y0, y1, count, maxLimit)
	if count > maxLimit then return x0, x1, y0, y1, count end
	local px0, px1 = math.max(0, x0 - 1), math.min(63, x1 + 1)
	local py0, py1 = math.max(0, y0 - 1), math.min(63, y1 + 1)
	local padded = (px1 - px0 + 1) * (py1 - py0 + 1)
	if padded <= maxLimit then return px0, px1, py0, py1, padded end

	return x0, x1, y0, y1, count
end

function MinimapLayer.Update()
	if container == nil or MinimapLayer.frame == nil then return end
	local host = WorldMapFrame:GetMapID()
	local embeddedStyle = GetEmbeddedCityStyle(host)
	local style = GetStyle(not embeddedStyle and host or nil)
	local cityTerrain = embeddedStyle and embeddedStyle ~= "MAP"
	local cavesOn = MapUtils:IsMinimapCavesEnabled()
	local buildingsOn = MapUtils:IsMinimapBuildingsEnabled()
	local underground = UNDERGROUND[host] and not MapUtils:IsOneMap()
	if underground or not container:IsShown() or container.refWidth == nil or style == "MAP" and not cityTerrain and not cavesOn and not buildingsOn then
		if MinimapLayer.signature ~= nil or next(MinimapLayer.active) ~= nil or next(MinimapLayer.caveActive) ~= nil or next(MinimapLayer.buildingActive) ~= nil then MinimapLayer.HideAll() end

		return
	end

	local terrain = style == "TERRAIN"
	local is3DStyle = MapUtils.IsMap3DStyle ~= nil and MapUtils:IsMap3DStyle(style)
	local map3dKey = MapUtils.GetMap3DStateKey ~= nil and MapUtils:GetMap3DStateKey() or ""
	local zoneStart, zoneEnd = MapUtils:GetTerrainFadeThresholds(not embeddedStyle and CITY_MAPS[host])
	local cityStart, cityEnd = MapUtils:GetTerrainFadeThresholds(true)
	local fogTint = MapUtils:GetSelectedRevealTint()
	local revealEnabled = (type(MAUTTAB) ~= "table" or MAUTTAB["REVEALMAP"] ~= false) or (MapUtils.IsRevealedByLeatrix ~= nil and MapUtils:IsRevealedByLeatrix())
	local showUnexplored = style ~= "MAP" or revealEnabled
	local map3dFogAllowed = not (container.built == MODE_AREAS and CITY_MAPS[host])
	local map3dNeedsFog = map3dFogAllowed and (not revealEnabled or fogTint[1] < 0.999 or fogTint[2] < 0.999 or fogTint[3] < 0.999 or fogTint[4] < 0.999 or fogTint[5] == true)
	local scrollContainer = WorldMapFrame.ScrollContainer
	local hostLeft, hostRight, hostTop, hostBottom = GetHostRect(host)
	local scale = MapUtils:GetCanvasScale(scrollContainer)
	local x, y = MapUtils:GetCanvasScroll(scrollContainer)
	local width, height = scrollContainer.Child:GetSize()
	if hostLeft == nil or x == nil or y == nil or scale == nil or scale <= 0 or width == nil or width <= 0 or height == nil or height <= 0 then return end
	local viewNorm = MinimapLayer.GetViewNorm(scrollContainer)
	local mixedMaxTiles = MinimapLayer.GetMaxTiles(scrollContainer)
	local changed = base.Changed(MinimapLayer.viewState, host, style, embeddedStyle or false, zoneStart, zoneEnd, cityStart, cityEnd, scale, x, y, scrollContainer:GetWidth() or 0, scrollContainer:GetHeight() or 0, viewNorm, mixedMaxTiles, cavesOn, buildingsOn, showUnexplored, revealEnabled, map3dFogAllowed, fogTint[1], fogTint[2], fogTint[3], fogTint[4], fogTint[5] == true, map3dKey)
	if not changed and MinimapLayer.signature ~= nil then return end
	MinimapLayer.signature = true
	local didExploration = false
	local spaceWidth, spaceHeight = hostRight - hostLeft, hostBottom - hostTop
	local centerU, centerV = (x - hostLeft) / spaceWidth, (y - hostTop) / spaceHeight
	local halfU = scrollContainer:GetWidth() / (2 * scale * width) / spaceWidth
	local halfV = scrollContainer:GetHeight() / (2 * scale * height) / spaceHeight
	local scratch = MinimapLayer.scratch
	local wanted, wantedCaves, wantedBuildings, map3dEntries = wipe(scratch.wanted), wipe(scratch.caves), wipe(scratch.buildings), wipe(scratch.map3d)
	local alpha = 0
	local cityAlpha = 0
	local caveAlpha = 0
	local buildingAlpha = 0
	MinimapLayer.cityOverlays = wipe(MinimapLayer.cityOverlays or {})
	if cityTerrain then
		for mapID, city in pairs(cities) do
			if CITY_MAPS[mapID] and not UNDERGROUND[mapID] and city.count > 0 then
				if not city.terrain then
					city.terrain = CreateFrame("FRAME", nil, city.frame)
					city.terrain:SetAlpha(0)
					base.syncedCityLevel = nil
				end
				MinimapLayer.cityOverlays[mapID] = city
			end
		end
	end

	local overlayIDs = wipe(scratch.overlayIDs)
	for mapID in pairs(MinimapLayer.cityOverlays) do
		tinsert(overlayIDs, mapID)
	end

	table.sort(overlayIDs)
	local overlayKey = #overlayIDs == 0 and "" or table.concat(overlayIDs, ",")
	local tintKey = MinimapLayer.GetTintKey(fogTint)
	for _, continentID in ipairs(CONTINENTS) do
		local entry = base.continents[continentID]
		for _, source in ipairs(entry and entry.drawn and MinimapLayer.GetSources(continentID) or scratch.empty) do
			local transform = MinimapLayer.GetTransform(source)
			local tiles = transform and MinimapLayer.GetTiles(source.instance)
			local info = MinimapLayer.debugInfo[source.id]
			if info == nil then
				info = {}
				MinimapLayer.debugInfo[source.id] = info
			else
				wipe(info)
			end

			info.transform, info.tiles = transform ~= nil, tiles ~= nil
			if tiles then
				local tileU = math.abs(transform[4]) * MinimapLayer.tile
				local rawTilePixels = tileU * spaceWidth * width * scale
				local tilePixels = rawTilePixels * viewNorm
				local share, w3D = 0, 0
				if is3DStyle and MapUtils.GetMap3DWeights ~= nil then
					local _, d3, wT = MapUtils:GetMap3DWeights(style, tilePixels, zoneStart, zoneEnd)
					w3D = d3
					share = wT
				else
					share = terrain and 1 or style ~= "MAP" and MinimapLayer.GetTerrainShare(tilePixels, zoneStart, zoneEnd) or 0
				end
				if w3D > 0.001 then
					if map3dNeedsFog and not didExploration then
						didExploration = true
						MinimapLayer.UpdateExploration(host)
					end
					local eff3D = math.min(1, w3D / math.max(0.001, 1 - share))
					local pool = scratch.map3dPool
					if pool == nil then
						pool = {}
						scratch.map3dPool = pool
					end
					local idx = #map3dEntries + 1
					local item = pool[idx]
					if item == nil then
						item = {}
						pool[idx] = item
					end
					item.instance = source.instance
					item.sourceID = source.id
					item.continentID = continentID
					item.transform = transform
					item.tilePixels = tilePixels
					item.w3D = eff3D
					map3dEntries[idx] = item
				end
				local cityShare = embeddedStyle == "TERRAIN" and 1 or cityTerrain and MinimapLayer.GetTerrainShare(tilePixels, cityStart, cityEnd) or 0
				local caveShare = cavesOn and MinimapLayer.GetInteriorShare(MinimapLayer.interiorLayers.cave, tilePixels, host, tileU, spaceWidth, width, scrollContainer, viewNorm) or 0
				local buildingShare = buildingsOn and MinimapLayer.GetInteriorShare(MinimapLayer.interiorLayers.building, tilePixels, host, tileU, spaceWidth, width, scrollContainer, viewNorm) or 0
				info.tilePixels, info.share, info.caveShare, info.buildingShare = tilePixels, share, caveShare, buildingShare
				if share > 0 or cityShare > 0 or caveShare > 0 or buildingShare > 0 then
					if not didExploration then
						didExploration = true
						MinimapLayer.UpdateExploration(host)
					end
					local minX, maxX, minY, maxY
					for _, corner in ipairs(MinimapLayer.corners) do
						local yardX, yardY = MinimapLayer.ToYards(transform, centerU + corner[1] * halfU, centerV + corner[2] * halfV)
						minX, maxX = math.min(minX or yardX, yardX), math.max(maxX or yardX, yardX)
						minY, maxY = math.min(minY or yardY, yardY), math.max(maxY or yardY, yardY)
					end

					local bounds = source.bounds
					if bounds ~= nil and bounds[1] ~= nil and bounds[3] ~= nil then
						minX, maxX = math.max(minX, bounds[1]), math.min(maxX, bounds[2])
						minY, maxY = math.max(minY, bounds[3]), math.min(maxY, bounds[4])
					end

					local mask = MinimapLayer.GetMask(continentID)
					if caveShare > 0 and minX <= maxX and minY <= maxY then
						info.caves = MinimapLayer.PlaceCaves(wantedCaves, source, continentID, mask, transform, minX, maxX, minY, maxY, fogTint, showUnexplored, tintKey)
						if info.caves > 0 then caveAlpha = math.max(caveAlpha, MinimapLayer.maxAlpha * math.min(1, caveShare)) end
					end

					if buildingShare > 0 and minX <= maxX and minY <= maxY then
						info.buildings = MinimapLayer.PlaceBuildings(wantedBuildings, source, continentID, mask, transform, minX, maxX, minY, maxY, fogTint, showUnexplored, tintKey)
						if info.buildings > 0 then buildingAlpha = math.max(buildingAlpha, MinimapLayer.maxAlpha * math.min(1, buildingShare)) end
					end

					if share > 0 or cityShare > 0 then
						local x0, x1 = math.max(0, math.floor(32 - maxY / MinimapLayer.tile)), math.min(63, math.floor(32 - minY / MinimapLayer.tile))
						local y0, y1 = math.max(0, math.floor(32 - maxX / MinimapLayer.tile)), math.min(63, math.floor(32 - minX / MinimapLayer.tile))
						local count = (x1 - x0 + 1) * (y1 - y0 + 1)
						local terrainFull = terrain or (is3DStyle and share >= 0.99)
						local useTerrain = terrainFull or embeddedStyle == "TERRAIN"
						local maxLimit = useTerrain and MinimapLayer.terrainMaxTiles or mixedMaxTiles
						if minX <= maxX and minY <= maxY and x1 >= x0 and y1 >= y0 then x0, x1, y0, y1, count = MinimapLayer.PadRange(x0, x1, y0, y1, count, maxLimit) end
						info.x0, info.x1, info.y0, info.y1, info.count = x0, x1, y0, y1, count
						local lod = useTerrain and count > MinimapLayer.terrainMaxTiles and MinimapLayer.GetLOD(source.instance)
						local coarse = useTerrain and rawTilePixels <= MinimapLayer.coarseMaxPixels and MinimapLayer.coarse[source.instance]
						if coarse then lod = nil end
						if minX <= maxX and minY <= maxY and x1 >= x0 and y1 >= y0 and (count <= maxLimit or lod or coarse) then
							if terrainFull or count <= mixedMaxTiles then alpha = math.max(alpha, MinimapLayer.maxAlpha * math.min(1, share)) end
							if embeddedStyle == "TERRAIN" or count <= mixedMaxTiles then cityAlpha = math.max(cityAlpha, MinimapLayer.maxAlpha * math.min(1, cityShare)) end
							info.drawn = coarse and "coarse" or lod and "lod" or "tiles"
							local cached = MinimapLayer.placeCache[source.id]
							local reuse = cached ~= nil and cached.drawn == info.drawn and cached.x0 == x0 and cached.x1 == x1 and cached.y0 == y0 and cached.y1 == y1 and cached.overlayKey == overlayKey and cached.tintKey == tintKey
							if reuse then
								for key in pairs(cached.wanted) do
									if not MinimapLayer.active[key] then
										reuse = false
										break
									end
								end
							end

							local sourceWanted = reuse and cached.wanted or {}
							if reuse then
								MinimapLayer.cacheHits = (MinimapLayer.cacheHits or 0) + 1
							elseif coarse then
								local size = 64 * MinimapLayer.tile
								MinimapLayer.Place(sourceWanted, "coarse:" .. source.id, continentID, mask, transform, 32 * MinimapLayer.tile, 32 * MinimapLayer.tile, size, MinimapLayer.coarsePath .. coarse, fogTint)
							elseif lod then
								local group = lod.group
								for col = math.floor(x0 / group), math.floor(x1 / group) do
									for row = math.floor(y0 / group), math.floor(y1 / group) do
										local name = lod.pieces[col * 64 + row]
										if name ~= nil then
											local key = -(source.id * 4096 + col * 64 + row)
											local northX, westY = (32 - row * group) * MinimapLayer.tile, (32 - col * group) * MinimapLayer.tile
											MinimapLayer.Place(sourceWanted, key, continentID, mask, transform, northX, westY, group * MinimapLayer.tile, MinimapLayer.lodPath .. name, fogTint)
										end
									end
								end
							else
								local fadedLOD = fogTint[4] < 1 and MinimapLayer.GetLOD(source.instance)
								for tileX = x0, x1 do
									for tileY = y0, y1 do
										local fileID = tiles[tileX * 64 + tileY]
										if fileID ~= nil then
											local key = source.id * 4096 + tileX * 64 + tileY
											local tileMask = MinimapLayer.GetWaterMask(source, tileX, tileY, transform) or mask
											MinimapLayer.Place(sourceWanted, key, continentID, tileMask, transform, (32 - tileY) * MinimapLayer.tile, (32 - tileX) * MinimapLayer.tile, MinimapLayer.tile, fileID, fogTint, fadedLOD, tileX, tileY)
										end
									end
								end
							end

							if not reuse then
								MinimapLayer.placeCache[source.id] = {
									["drawn"] = info.drawn,
									["x0"] = x0,
									["x1"] = x1,
									["y0"] = y0,
									["y1"] = y1,
									["overlayKey"] = overlayKey,
									["tintKey"] = tintKey,
									["wanted"] = sourceWanted
								}
							end

							for key in pairs(sourceWanted) do
								wanted[key] = true
							end
						end
					end
				end
			end
		end
	end

	local ready = true
	for key in pairs(wanted) do
		local texture = MinimapLayer.active[key]
		if texture and texture.IsObjectLoaded and not texture:IsObjectLoaded() then
			ready = false
			break
		end
	end

	local now = GetTime()
	if ready or MinimapLayer.waitSince and now - MinimapLayer.waitSince > MinimapLayer.swapTimeout then
		MinimapLayer.waitSince = nil
		if now < (base.cull.switchUntil or 0) then
			MinimapLayer.releaseAfter = base.cull.switchUntil
		else
			MinimapLayer.releaseAfter = nil
			for key in pairs(MinimapLayer.active) do
				if not wanted[key] then MinimapLayer.Release(key) end
			end

			for key in pairs(MinimapLayer.caveActive) do
				if not wantedCaves[key] then MinimapLayer.ReleaseCave(key) end
			end

			for key in pairs(MinimapLayer.buildingActive) do
				if not wantedBuildings[key] then MinimapLayer.ReleaseInterior(MinimapLayer.interiorLayers.building, key) end
			end
		end
	else
		MinimapLayer.waitSince = MinimapLayer.waitSince or now
		MinimapLayer.signature = nil
	end

	MinimapLayer.alpha, MinimapLayer.cityAlpha, MinimapLayer.caveAlpha, MinimapLayer.buildingAlpha = alpha, cityAlpha, caveAlpha, buildingAlpha
	MinimapLayer.frame:SetAlpha(alpha * base.fade.detail)
	if MinimapLayer.caveFrame ~= nil then
		local finalCaveAlpha = caveAlpha * base.fade.detail
		MinimapLayer.caveFrame:SetAlpha(finalCaveAlpha)
		MinimapLayer.caveFrame:SetShown(finalCaveAlpha > 0)
	end
	if MinimapLayer.buildingFrame ~= nil then
		local finalBuildingAlpha = buildingAlpha * base.fade.detail
		MinimapLayer.buildingFrame:SetAlpha(finalBuildingAlpha)
		MinimapLayer.buildingFrame:SetShown(finalBuildingAlpha > 0)
	end
	for _, city in pairs(MinimapLayer.cityOverlays) do
		city.terrain:SetAlpha(cityAlpha * base.fade.detail)
	end
	if MapUtils.UpdateMap3D ~= nil then
		local ctx = scratch.map3dCtx
		if ctx == nil then
			ctx = {}
			scratch.map3dCtx = ctx
		end
		ctx.container = container
		ctx.style = style
		ctx.isWorld = container.space == WORLD
		ctx.minU = centerU - halfU - 0.05
		ctx.maxU = centerU + halfU + 0.05
		ctx.minV = centerV - halfV - 0.05
		ctx.maxV = centerV + halfV + 0.05
		ctx.tileSize = MinimapLayer.tile
		ctx.toWorld = MinimapLayer.ToWorld
		ctx.entries = map3dEntries
		ctx.fogAllowed = map3dFogAllowed
		ctx.revealEnabled = revealEnabled
		ctx.fogTint = fogTint
		ctx.explored = MinimapLayer.explored
		ctx.explorationGen = MinimapLayer.explorationGen or 0
		ctx.addMask = AddMapMask
		ctx.removeMask = RemoveMapMask
		MapUtils:UpdateMap3D(ctx)
	end
end

function MinimapLayer.GetCityTerrainAlpha(cityID, host)
	if GetStyle(cityID) == "MAP" then return 0 end
	local detail = UNDERGROUND[cityID]
	if detail ~= nil then
		if detail.frame ~= nil and detail.frame:IsShown() then return math.min(1, detail.frame:GetAlpha() / MinimapLayer.maxAlpha) end

		return 0
	end

	if container == nil or not container:IsShown() then return 0 end
	local city = cities[cityID]
	if GetEmbeddedCityStyle(host or WorldMapFrame and WorldMapFrame:GetMapID()) ~= nil then
		if city ~= nil and city.terrain ~= nil and city.terrain:IsShown() then return math.min(1, city.terrain:GetAlpha() / MinimapLayer.maxAlpha) end

		return 0
	end

	if MinimapLayer.frame ~= nil and MinimapLayer.frame:IsShown() then
		local baseAlpha = math.min(1, MinimapLayer.frame:GetAlpha() / MinimapLayer.maxAlpha)
		local map3dAlpha = MapUtils.GetMap3DAlpha ~= nil and MapUtils:GetMap3DAlpha() or 0

		return math.max(baseAlpha, map3dAlpha)
	end

	return 0
end

function MinimapLayer.GetCityLabelLevel(cityID, fallback)
	local level = fallback or 0
	if MinimapLayer.frame ~= nil then level = math.max(level, MinimapLayer.frame:GetFrameLevel()) end
	if MinimapLayer.caveFrame ~= nil then level = math.max(level, MinimapLayer.caveFrame:GetFrameLevel()) end
	if MinimapLayer.buildingFrame ~= nil then level = math.max(level, MinimapLayer.buildingFrame:GetFrameLevel()) end
	local detail = UNDERGROUND[cityID]
	if detail ~= nil and detail.frame ~= nil then level = math.max(level, detail.frame:GetFrameLevel()) end
	local city = cities[cityID]
	if city ~= nil then
		level = math.max(level, city.frame:GetFrameLevel())
		if city.terrain ~= nil then level = math.max(level, city.terrain:GetFrameLevel()) end
	end

	return level + 5
end

function MapUtils:GetVisibleCityLabelStates(includeMapMode)
	local states = MinimapLayer.cityLabelStates
	if states == nil then
		states = {}
		MinimapLayer.cityLabelStates = states
	else
		wipe(states)
	end

	if WorldMapFrame == nil or WorldMapFrame.ScrollContainer == nil or WorldMapFrame.ScrollContainer.Child == nil then return states end
	local host = WorldMapFrame:GetMapID()
	local child = WorldMapFrame.ScrollContainer.Child
	local width, height = child:GetSize()
	if host == nil or width == nil or width <= 0 or height == nil or height <= 0 then return states end
	local baseLevel = child:GetFrameLevel() + 20
	if CITY_MAPS[host] then
		local alpha = MinimapLayer.GetCityTerrainAlpha(host, host)
		if includeMapMode or alpha > 0.02 then
			tinsert(states, {cityID = host, left = 0, top = 0, width = width, height = height, alpha = alpha, level = MinimapLayer.GetCityLabelLevel(host, baseLevel)})
		end

		return states
	end

	if container == nil or not container:IsShown() then return states end
	local hostLeft, hostRight, hostTop, hostBottom = DrawnRect(width, height, GetHostRect(host))
	if hostLeft == nil or hostRight <= hostLeft or hostBottom <= hostTop then return states end
	local hostW, hostH = hostRight - hostLeft, hostBottom - hostTop
	for cityID, city in pairs(cities) do
		if CITY_MAPS[cityID] and city.bounds ~= nil and city.frame:IsShown() then
			local alpha = MinimapLayer.GetCityTerrainAlpha(cityID, host)
			if includeMapMode or alpha > 0.02 then
				local b = city.bounds
				local u0, u1 = hostLeft + b[1] * hostW, hostLeft + b[2] * hostW
				local v0, v1 = hostTop + b[3] * hostH, hostTop + b[4] * hostH
				if u1 > u0 and v1 > v0 then
					tinsert(states, {cityID = cityID, left = u0 * width, top = v0 * height, width = (u1 - u0) * width, height = (v1 - v0) * height, alpha = alpha, level = MinimapLayer.GetCityLabelLevel(cityID, baseLevel)})
				end
			end
		end
	end

	return states
end

function MapUtils:GetEmbeddedCityAtPosition(host, x, y)
	if host == nil or x == nil or y == nil or CITY_MAPS[host] or container == nil or not container:IsShown() then return nil end
	local child = WorldMapFrame and WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
	local width, height = child and child:GetWidth(), child and child:GetHeight()
	local hostLeft, hostRight, hostTop, hostBottom = DrawnRect(width, height, GetHostRect(host))
	if hostLeft == nil or hostRight <= hostLeft or hostBottom <= hostTop then return nil end
	local hostW, hostH = hostRight - hostLeft, hostBottom - hostTop
	local sx, sy = (x - hostLeft) / hostW, (y - hostTop) / hostH
	for cityID, city in pairs(cities) do
		if CITY_MAPS[cityID] and city.bounds ~= nil and city.frame:IsShown() then
			local b = city.bounds
			if sx >= b[1] and sx <= b[2] and sy >= b[3] and sy <= b[4] and b[2] > b[1] and b[4] > b[3] then
				return cityID, (sx - b[1]) / (b[2] - b[1]), (sy - b[3]) / (b[4] - b[3])
			end
		end
	end

	return nil
end

function MapUtils:GetZoneDetailTilePixelsPerScale(mapID, continentID)
	if container == nil or container.refWidth == nil then return nil end
	local scroll = WorldMapFrame and WorldMapFrame.ScrollContainer
	local viewNorm = MinimapLayer.GetViewNorm(scroll)
	local detail = UNDERGROUND[mapID]
	if detail and detail.frame and detail.frame.host == mapID then return detail.frame:GetWidth() * MinimapLayer.tile / 1024 * viewNorm end
	local left, right = GetSpaceRect(mapID)
	if left == nil then left, right = GetHostRect(mapID) end
	if left == nil or right <= left then return nil end
	continentID = continentID or GetContinent(mapID)
	local entry = continentID and base.continents[continentID]
	if not entry or not entry.drawn then return nil end
	local source = MinimapLayer.GetSources(continentID)[1]
	local transform = source and MinimapLayer.GetTransform(source)
	if transform == nil then return nil end
	local width = scroll and scroll.Child and scroll.Child:GetWidth()
	if width == nil or width <= 0 then return nil end

	return math.abs(transform[4]) * MinimapLayer.tile * (right - left) * width * viewNorm
end

function MapUtils:GetZoneDetailTileFullPixels(mapID)
	local style = GetStyle(mapID)
	local _, finish = MapUtils:GetTerrainFadeThresholds(CITY_MAPS[mapID])
	if GetEmbeddedCityStyle(mapID) == "MIXED" then
		local _, zoneEnd = MapUtils:GetTerrainFadeThresholds(false)
		local _, cityEnd = MapUtils:GetTerrainFadeThresholds(true)
		finish = math.max(GetStyle() == "MIXED" and zoneEnd or 0, cityEnd)
	elseif style == "MIX3D" and MapUtils.GetMap3DFadeRanges ~= nil then
		local _, _, _, f2e = MapUtils:GetMap3DFadeRanges()
		finish = math.max(finish, f2e)
	elseif style ~= "MIXED" then
		finish = style == "MAP" and MapUtils:IsMinimapInteriorsEnabled() and math.max(MinimapLayer.caveFadeEnd, MinimapLayer.buildingFadeEnd) or TERRAIN_FADE_END
	end

	if MapUtils:IsMinimapInteriorsEnabled() then finish = math.max(finish, MinimapLayer.caveFadeEnd, MinimapLayer.buildingFadeEnd) end

	return finish
end

function MapUtils:PrintMinimapTileDebug()
	local host = WorldMapFrame and WorldMapFrame:GetMapID()
	local scrollContainer = WorldMapFrame and WorldMapFrame.ScrollContainer
	local style = GetStyle(host)
	MinimapLayer.debugLines = {}
	MinimapLayer.DebugLine(format("Tiles: host %s, flavor %s, style %s, mode %s, space %s", tostring(host), tostring(MapUtils.GetRevealFlavor and MapUtils:GetRevealFlavor()), tostring(style), GetMode(host), tostring(container and container.space)))
	if container == nil then return end
	MinimapLayer.DebugLine(format("container shown %s, cityMode %s, hostRect %s, scale %s, frame alpha %s", tostring(container:IsShown()), tostring(container.cityMode), tostring(GetSpaceRect(host) ~= nil), scrollContainer and format("%.3f", MapUtils:GetCanvasScale(scrollContainer) or 0) or "?", MinimapLayer.frame and format("%.2f", MinimapLayer.frame:GetAlpha()) or "?"))
	for _, continentID in ipairs(CONTINENTS) do
		local entry = base.continents[continentID]
		if entry ~= nil and entry.drawn then
			local geometry = entry.maskGeometry
			MinimapLayer.DebugLine(format("continent %s mask %s", tostring(continentID), geometry and format("%s size %.1f x %.1f at %.1f, %.1f (ref %s x %s)", tostring(geometry[1]):match("[^\\]+$") or "?", geometry[2], geometry[3], geometry[4], geometry[5], tostring(container.refWidth), tostring(container.refHeight)) or "none"))
			for _, source in ipairs(MinimapLayer.GetSources(continentID)) do
				local info = MinimapLayer.debugInfo[source.id] or {}
				local samples = {}
				for _, point in ipairs(MinimapLayer.samplePoints) do
					local instance = C_Map.GetWorldPosFromMapPos(source.mapID, CreateVector2D(point[1], point[2]))
					tinsert(samples, tostring(instance))
				end

				MinimapLayer.DebugLine(format("source %s: map %s instance %s data %s, transform %s, px/tile %s, share %s, %s, drawn %s", tostring(source.id), tostring(source.mapID), tostring(source.instance), tostring(MinimapLayer.data[source.instance] ~= nil), tostring(info.transform), info.tilePixels and format("%.1f", info.tilePixels) or "-", info.share and format("%.2f", info.share) or "-", info.x0 and format("x %d-%d y %d-%d (%d)", info.x0, info.x1, info.y0, info.y1, info.count) or "no range", tostring(info.drawn or false)))
				MinimapLayer.DebugLine("  sample instances: " .. table.concat(samples, ","))
				local transform = MinimapLayer.transforms[source.id]
				if transform then MinimapLayer.DebugLine(format("  transform %.6g %.6g %.6g %.6g %.6g %.6g", transform[1], transform[2], transform[3], transform[4], transform[5], transform[6])) end
			end

			for _, child in ipairs(C_Map.GetMapChildrenInfo(continentID, Enum.UIMapType.Zone, false) or {}) do
				local childInstance, topLeft = C_Map.GetWorldPosFromMapPos(child.mapID, CreateVector2D(0, 0))
				local _, bottomRight = C_Map.GetWorldPosFromMapPos(child.mapID, CreateVector2D(1, 1))
				if childInstance ~= nil and childInstance ~= MinimapLayer.instances[continentID] and topLeft ~= nil and bottomRight ~= nil then
					local rects = {}
					for _, space in ipairs({continentID, SPACE_OF[continentID]}) do
						local left, right, top, bottom = RectOn(child.mapID, space)
						tinsert(rects, format("on %s %s", tostring(space), left and format("%.5f %.5f %.5f %.5f", left, right, top, bottom) or "nil"))
					end

					MinimapLayer.DebugLine(format("  child %d %s instance %s world %.1f %.1f / %.1f %.1f, %s", child.mapID, tostring(child.name), tostring(childInstance), topLeft.x, topLeft.y, bottomRight.x, bottomRight.y, table.concat(rects, ", ")))
				end
			end
		end
	end

	local active = 0
	for _ in pairs(MinimapLayer.active) do
		active = active + 1
	end

	local activeCaves = 0
	for _ in pairs(MinimapLayer.caveActive) do
		activeCaves = activeCaves + 1
	end

	local activeBuildings = 0
	for _ in pairs(MinimapLayer.buildingActive) do
		activeBuildings = activeBuildings + 1
	end

	local left, right, top, bottom = GetSpaceRect(host)
	MinimapLayer.DebugLine(format("active textures %d, cave textures %d (alpha %.2f), building textures %d (alpha %.2f), spaceRect %s, maxZoom %s, view %s", active, activeCaves, MinimapLayer.caveAlpha or 0, activeBuildings, MinimapLayer.buildingAlpha or 0, left and format("%.4f %.4f %.4f %.4f", left, right, top, bottom) or "nil", scrollContainer and type(scrollContainer.zoomLevels) == "table" and scrollContainer.zoomLevels[1] ~= nil and scrollContainer.GetScaleForMaxZoom and format("%.3f", scrollContainer:GetScaleForMaxZoom()) or "?", scrollContainer and format("%.0fx%.0f", scrollContainer:GetWidth(), scrollContainer:GetHeight()) or "?"))
	if type(MAUTTAB) == "table" then MAUTTAB["TILEDEBUG"] = MinimapLayer.debugLines end
end

function MinimapLayer.DebugLine(text)
	tinsert(MinimapLayer.debugLines, text)
	MapUtils:INFO(text)
end

function base.SetBlizzardHighlightHidden(hidden)
	if base.blizzardHighlightHidden == hidden then return end
	base.blizzardHighlightHidden = hidden
	for pin in WorldMapFrame:EnumeratePinsByTemplate("MapHighlightPinTemplate") do
		pin:SetAlpha(hidden and 0 or 1)
	end
end

function base.HideHover()
	if base.hover ~= nil then
		base.hover.texture:Hide()
		base.hover.target = nil
		base.hover.parent = nil
		base.hover.fileDataID = nil
	end
end

function MapUtils:GetOneMapHoverColor()
	local color = MapUtils:GetConfig("ONEMAPHOVERCOLOR", nil)
	if type(color) ~= "table" then return 1, 1, 1, 1 end

	return color.r or 1, color.g or 1, color.b or 1, color.a or 1
end

function MapUtils:RefreshOneMapHover()
	if base.hover ~= nil then base.hover.x = nil end
	base.HideHover()
end

function base.GetHoverLevel()
	local cacheKey = base.levelKey
	local cityLevel = base.syncedCityLevel
	if base.hoverLevel ~= nil and base.hoverLevelKey == cacheKey and base.hoverLevelCity == cityLevel then return base.hoverLevel end
	local level = MinimapLayer.frame and MinimapLayer.frame:GetFrameLevel() or container:GetFrameLevel() + 4
	if MinimapLayer.caveFrame then level = math.max(level, MinimapLayer.caveFrame:GetFrameLevel()) end
	if MinimapLayer.buildingFrame then level = math.max(level, MinimapLayer.buildingFrame:GetFrameLevel()) end
	for _, city in pairs(cities) do
		level = math.max(level, city.frame:GetFrameLevel())
		if city.terrain then level = math.max(level, city.terrain:GetFrameLevel()) end
	end

	for _, detail in pairs(UNDERGROUND) do
		if type(detail) == "table" and detail.frame then level = math.max(level, detail.frame:GetFrameLevel()) end
	end

	base.hoverLevel = level + 1
	base.hoverLevelKey = cacheKey
	base.hoverLevelCity = cityLevel

	return base.hoverLevel
end

function base.UpdateHover()
	local active = container ~= nil and container:IsShown() and container.built == MODE_FULL and container.space ~= nil and container.refWidth ~= nil
	base.SetBlizzardHighlightHidden(active)
	if not active or not MapUtils:GetConfig("ONEMAPHOVER", false) or not WorldMapFrame.ScrollContainer:IsMouseOver() or MapUtils.GetOneMapTargetAt == nil or MapUtils.GetOneMapCursor == nil or (MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()) then return base.HideHover() end
	local host = WorldMapFrame:GetMapID()
	local x, y = MapUtils:GetOneMapCursor()
	if x == nil or y == nil then return base.HideHover() end
	local hover = base.hover
	if hover ~= nil and hover.host == host and hover.x == x and hover.y == y and hover.space == container.space then return end
	if hover == nil then
		hover = {}
		hover.frame = CreateFrame("FRAME", nil, container)
		hover.frame:SetAllPoints(container)
		hover.texture = hover.frame:CreateTexture(nil, "ARTWORK")
		hover.texture:SetBlendMode("ADD")
		hover.texture:Hide()
		base.hover = hover
	end

	hover.host, hover.x, hover.y, hover.space = host, x, y, container.space
	local target, continent, space = MapUtils:GetOneMapTargetAt(host, x, y)
	if target == nil or target == host or space ~= container.space then return base.HideHover() end
	local left, right, top, bottom = MapUtils:GetZoneDetailSpaceRect(host)
	if left == nil or right <= left or bottom <= top then return base.HideHover() end
	local parent = target == continent and space or continent
	local pl, pr, pt, pb = RectOn(parent, space)
	if pl == nil or pr <= pl or pb <= pt then return base.HideHover() end
	local u, v = (x - left) / (right - left), (y - top) / (bottom - top)
	local fileDataID, _, texPercentageX, texPercentageY, textureX, textureY, scrollChildX, scrollChildY = C_Map.GetMapHighlightInfoAtPosition(parent, (u - pl) / (pr - pl), (v - pt) / (pb - pt))
	if fileDataID == nil or fileDataID <= 0 or textureX == nil or textureX <= 0 or textureY <= 0 then return base.HideHover() end
	local shift = 0
	if target ~= continent then shift = select(5, ArtRect(target, space)) or 0 end
	local texture = hover.texture
	local level = base.GetHoverLevel()
	if hover.frame:GetFrameLevel() ~= level then hover.frame:SetFrameLevel(level) end
	if hover.target == target and hover.parent == parent and hover.fileDataID == fileDataID and texture:IsShown() then return end
	hover.target, hover.parent, hover.fileDataID = target, parent, fileDataID
	local refWidth, refHeight = container.refWidth, container.refHeight
	texture:SetTexture(fileDataID, nil, nil, "TRILINEAR")
	texture:SetTexCoord(0, texPercentageX, 0, texPercentageY)
	texture:SetVertexColor(MapUtils:GetOneMapHoverColor())
	texture:SetSize(textureX * (pr - pl) * refWidth, textureY * (pb - pt) * refHeight)
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", container, "TOPLEFT", (pl + scrollChildX * (pr - pl)) * refWidth, -(pt + scrollChildY * (pb - pt) + shift) * refHeight)
	texture:Show()
end

function MapUtils:HasZephrasShortcut()
	return MapUtils.GetFlavor ~= nil and MapUtils:GetFlavor() == "forever" and MapUtils.WORLDARTZEPHRAS ~= nil
end

function MapUtils:IsZephrasShortcutShown()
	if not MapUtils:HasZephrasShortcut() then return false end
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("MAPWINDOW") then return false end

	return MapUtils:GetConfig("WORLDMAPZEPHRAS", false) == true
end

function base.ClearWorldShortcutHover(btn, refresh)
	if btn == nil then return end
	local wasHovered = btn.hovered == true
	btn.hovered = false
	if GameTooltip ~= nil and GameTooltip:IsOwned(btn) then GameTooltip:Hide() end
	if refresh and wasHovered and MapUtils.RefreshZoneInfo ~= nil then MapUtils:RefreshZoneInfo() end
end

function base.EnsureWorldShortcut()
	if base.worldShortcut ~= nil then return base.worldShortcut end
	if MapUtils.GetFlavor == nil or MapUtils:GetFlavor() ~= "forever" or MapUtils.WORLDARTZEPHRAS == nil then return nil end
	if WorldMapFrame == nil or WorldMapFrame.ScrollContainer == nil or WorldMapFrame.ScrollContainer.Child == nil then return nil end
	if C_Map == nil or C_Map.GetMapInfo == nil or C_Map.GetMapInfo(ZEPHRAS) == nil then return nil end
	local child = WorldMapFrame.ScrollContainer.Child
	local btn = CreateFrame("Button", nil, child)
	if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(btn) end
	btn.mapID = ZEPHRAS
	btn.u = 0.476
	btn.v = 0.242
	btn.sizeRatio = 116 / 668
	btn.wheelEnabled = false
	btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	btn:EnableMouseWheel(false)
	local icon = btn:CreateTexture(nil, "ARTWORK")
	icon:SetAllPoints(btn)
	icon:SetTexture(MapUtils.WORLDARTZEPHRAS, "CLAMP", "CLAMP", "TRILINEAR")
	btn.icon = icon
	local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
	highlight:SetAllPoints(btn)
	highlight:SetTexture(MapUtils.WORLDARTZEPHRAS, "CLAMP", "CLAMP", "TRILINEAR")
	highlight:SetBlendMode("ADD")
	highlight:SetVertexColor(1, 0.9, 0.55, 0.42)
	btn.highlight = highlight
	btn:SetScript("OnEnter", function(sel)
		sel.hovered = true
		if MapUtils.RefreshZoneInfo ~= nil then MapUtils:RefreshZoneInfo() end
		if GameTooltip ~= nil then
			local info = C_Map.GetMapInfo(sel.mapID)
			local title = info and info.name or "Zephras Isle"
			GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
			GameTooltip:SetText(title, 1, 0.82, 0)
			if MapUtils.GetZoneLevelRangeText ~= nil then
				local lvl = MapUtils:GetZoneLevelRangeText(sel.mapID)
				if lvl ~= nil and lvl ~= "" then GameTooltip:AddLine(lvl, 1, 1, 1) end
			end
			if MapUtils.Trans ~= nil then GameTooltip:AddLine(MapUtils:Trans("LID_CLICKTOOPENMAP"), 0.5, 1, 0.5) end
			GameTooltip:Show()
		end
	end)
	btn:SetScript("OnLeave", function(sel) base.ClearWorldShortcutHover(sel, true) end)
	btn:SetScript("OnMouseWheel", function(_, delta)
		if MapUtils.ForwardWorldMapWheel ~= nil then MapUtils:ForwardWorldMapWheel(delta) end
	end)
	btn:SetScript("OnClick", function(sel, button)
		if InCombatLockdown ~= nil and InCombatLockdown() then return end
		if MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown() then return end
		if button == "LeftButton" then
			if IsControlKeyDown ~= nil and IsControlKeyDown() then return end
			base.ClearWorldShortcutHover(sel, false)
			if MapUtils.SetWorldMapID ~= nil then MapUtils:SetWorldMapID(sel.mapID) end
		elseif button == "RightButton" then
			local parentSource = WorldMapFrame ~= nil and WorldMapFrame:GetMapID() or WORLD
			local info = C_Map.GetMapInfo(parentSource)
			if info ~= nil and info.parentMapID ~= nil and info.parentMapID > 0 and MapUtils.SetWorldMapID ~= nil then MapUtils:SetWorldMapID(info.parentMapID) end
		end
	end)
	btn:SetScript("OnHide", function(sel) base.ClearWorldShortcutHover(sel, true) end)
	btn:Hide()
	base.worldShortcut = btn

	return btn
end

function base.UpdateWorldShortcut()
	if not MapUtils:IsZephrasShortcutShown() or WorldMapFrame == nil or not WorldMapFrame:IsShown() or (MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()) then
		if base.worldShortcut ~= nil and base.worldShortcut:IsShown() then base.worldShortcut:Hide() end

		return
	end

	local btn = base.EnsureWorldShortcut()
	if btn == nil then return end

	local child = WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
	local width, height = child and child:GetWidth(), child and child:GetHeight()
	if width == nil or width <= 0 or height == nil or height <= 0 then
		if btn:IsShown() then btn:Hide() end

		return
	end

	local host = WorldMapFrame:GetMapID()
	local fullWorld = container ~= nil and container:IsShown() and container.built == MODE_FULL and container.space == WORLD
	local left, right, top, bottom, alpha
	if fullWorld then
		left, right, top, bottom = DrawnRect(width, height, GetSpaceRect(host))
		alpha = 1 - (base.fade.continent or 0)
	elseif host == WORLD then
		left, right, top, bottom = 0, 1, 0, 1
		alpha = 1
	end

	if left == nil or right <= left or bottom <= top or alpha == nil or alpha <= 0.02 then
		if btn:IsShown() then btn:Hide() end

		return
	end

	local cx = (left + btn.u * (right - left)) * width
	local cy = (top + btn.v * (bottom - top)) * height
	local size = btn.sizeRatio * (bottom - top) * height
	local level = child:GetFrameLevel() + FRAME_LEVEL_OFFSET + 12
	if container ~= nil and container:IsShown() then level = math.max(level, container:GetFrameLevel() + 12) end
	if btn.lastX ~= cx or btn.lastY ~= cy or btn.lastSize ~= size then
		btn.lastX, btn.lastY, btn.lastSize = cx, cy, size
		btn:SetSize(size, size)
		btn:SetHitRectInsets(size * 0.14, size * 0.14, size * 0.08, size * 0.08)
		btn:ClearAllPoints()
		btn:SetPoint("CENTER", child, "TOPLEFT", cx, -cy)
	end

	if btn:GetFrameLevel() ~= level then btn:SetFrameLevel(level) end
	btn:SetAlpha(alpha)
	local wantMouse = alpha >= 0.25
	local wantWheel = wantMouse and MapUtils.IsOneMap ~= nil and MapUtils:IsOneMap() == true
	if btn.mouseEnabled ~= wantMouse then
		btn.mouseEnabled = wantMouse
		btn:EnableMouse(wantMouse)
		if not wantMouse then base.ClearWorldShortcutHover(btn, true) end
	end

	if btn.wheelEnabled ~= wantWheel then
		btn.wheelEnabled = wantWheel
		btn:EnableMouseWheel(wantWheel)
	end

	if not btn:IsShown() then btn:Show() end
end

function MapUtils:GetHoveredWorldShortcutMapID()
	local shortcut = base.worldShortcut
	if shortcut ~= nil and shortcut.hovered and shortcut:IsShown() then return shortcut.mapID end

	return nil
end

base.viewWatch = {state = {}, recheck = 1.0}
function base.ViewChanged()
	local watch = base.viewWatch
	local scroll = WorldMapFrame.ScrollContainer
	local now = GetTime()
	local x, y = MapUtils:GetCanvasScroll(scroll)
	local width, height = scroll:GetSize()
	local changed = base.Changed(watch.state, WorldMapFrame:GetMapID(), MapUtils:GetCanvasScale(scroll) or 0, x or 0, y or 0, width or 0, height or 0, container ~= nil and container:IsShown() or false, container ~= nil and container.signature or false, container ~= nil and container.built or false, MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown() or false)
	if changed then
		watch.lastRun = now

		return true, true
	end

	if watch.lastRun == nil or now - watch.lastRun >= watch.recheck then
		watch.lastRun = now

		return false, true
	end

	return false, false
end

local function Install()
	if hooked then return true end
	if WorldMapFrame == nil or WorldMapFrame.ScrollContainer == nil or WorldMapFrame.ScrollContainer.Child == nil then return false end
	hooked = true
	local child = WorldMapFrame.ScrollContainer.Child
	container = CreateFrame("FRAME", nil, child)
	if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(container) end
	container:EnableMouse(false)
	container:Hide()
	local function Refresh()
		base.blizzardArtDirty = true
		base.blizzardHighlightHidden = nil
		Update(false)
		if not MapUtils.zoneSwitching then MinimapLayer.UpdateCityDetail(true) end
		SyncBlizzardArt()
		base.UpdateWorldShortcut()
		if MapUtils.UpdateCityLabels ~= nil then MapUtils:UpdateCityLabels() end
	end

	local function OnChildSizeChanged(_, width, height)
		local lastWidth, lastHeight = MinimapLayer.childWidth, MinimapLayer.childHeight
		if width == nil or height == nil then return end
		if lastWidth ~= nil and lastHeight ~= nil and math.abs(width - lastWidth) <= lastWidth * 0.01 and math.abs(height - lastHeight) <= lastHeight * 0.01 then return end
		MinimapLayer.childWidth, MinimapLayer.childHeight = width, height
		Refresh()
	end

	base.cull.RunProfiled = MapUtils.Profile("ZoneDetail.Cull", base.cull.Run)
	base.UpdateHoverProfiled = MapUtils.Profile("ZoneDetail.Hover", base.UpdateHover)
	MapUtils:RegisterRenderLayer("Zone art", function() return container end)
	MapUtils:RegisterRenderLayer("Zone art: zones", function()
		local frames = {}
		for _, zone in pairs(zones) do
			tinsert(frames, zone.frame)
		end

		return frames
	end)
	MapUtils:RegisterRenderLayer("Zone art: underground", function()
		local frames = {}
		for _, under in pairs(unders) do
			tinsert(frames, under.frame)
		end

		return frames
	end)
	MapUtils:RegisterRenderLayer("Terrain tiles", function()
		local frames = {MinimapLayer.frame}
		for _, city in pairs(cities) do
			if city.terrain then tinsert(frames, city.terrain) end
		end

		return frames
	end)
	MapUtils:RegisterRenderLayer("Cave minimaps", function() return MinimapLayer.caveFrame end)
	MapUtils:RegisterRenderLayer("Building minimaps", function() return MinimapLayer.buildingFrame end)
	MapUtils:RegisterRenderLayer("City art", function()
		local frames = {}
		for _, city in pairs(cities) do
			tinsert(frames, city.frame)
		end

		for _, detail in pairs(UNDERGROUND) do
			if detail.frame then tinsert(frames, detail.frame) end
		end

		return frames
	end)
	MapUtils:RegisterRenderLayer("Texture preload", function() return preload.frame end)
	hooksecurefunc(WorldMapFrame, "OnMapChanged", MapUtils.Profile("zonedetail Refresh", Refresh))
	if WorldMapFrame.RefreshDetailLayers ~= nil then
		hooksecurefunc(WorldMapFrame, "RefreshDetailLayers", function()
			base.blizzardArtDirty = true
			SyncBlizzardArt()
		end)
	end

	WorldMapFrame:HookScript("OnShow", MapUtils.Profile("zonedetail Refresh", Refresh))
	WorldMapFrame:HookScript("OnHide", function()
		base.UpdateWorldShortcut()
		if MapUtils.UpdateCityLabels ~= nil then MapUtils:UpdateCityLabels(true) end
	end)
	child:HookScript("OnSizeChanged", MapUtils.Profile("zonedetail size changed", OnChildSizeChanged))
	WorldMapFrame.ScrollContainer:HookScript(
		"OnUpdate",
		MapUtils.Profile("zonedetail OnUpdate", function()
			if MapUtils.EnforceSmoothZoomView ~= nil then MapUtils:EnforceSmoothZoomView() end
			local viewChanged = base.ViewChanged()
			local releaseDue = MinimapLayer.releaseAfter ~= nil and GetTime() >= MinimapLayer.releaseAfter
			if releaseDue then
				MinimapLayer.releaseAfter = nil
				MinimapLayer.signature = nil
			end

			if viewChanged or MinimapLayer.waitSince ~= nil or releaseDue then
				base.fade.Update()
				base.UpdateWorldShortcut()
				MinimapLayer.Update()
				MinimapLayer.UpdateCityDetail()
				if MapUtils.UpdateCityLabels ~= nil then MapUtils:UpdateCityLabels() end
			end

			if base.blizzardArtDirty then SyncBlizzardArt() end

			local cull = base.cull
			if viewChanged or cull.dirty or cull.pending or cull.version ~= cull.textureVersion then cull.RunProfiled() end
			local cursorX, cursorY = GetCursorPosition()
			if viewChanged or cursorX ~= base.cursorX or cursorY ~= base.cursorY then
				local now = GetTime()
				if viewChanged or now - (base.lastHoverTime or 0) >= 0.04 then
					base.cursorX, base.cursorY, base.lastHoverTime = cursorX, cursorY, now
					base.UpdateHoverProfiled()
				end
			end
		end)
	)

	return true
end

local loader = CreateFrame("FRAME")
MapUtils:RegisterEvent(loader, "PLAYER_LOGIN")
MapUtils:RegisterEvent(loader, "ADDON_LOADED")
MapUtils:RegisterEvent(loader, "MAP_EXPLORATION_UPDATED")
loader:SetScript(
	"OnEvent",
	function(self, event)
		if event == "MAP_EXPLORATION_UPDATED" then
			if container then
				container.built = nil
				if WorldMapFrame ~= nil and WorldMapFrame:IsShown() and not loader.explorePending then
					loader.explorePending = true
					C_Timer.After(0.15, function()
						loader.explorePending = nil
						if container and WorldMapFrame ~= nil and WorldMapFrame:IsShown() then MapUtils:RefreshZoneDetail() end
					end)
				end
			end

			return
		end

		Install()
		if event == "PLAYER_LOGIN" then C_Timer.After(5, MapUtils.Profile("ZoneDetail.Prewarm", preload.Prewarm)) end
	end
)
MapUtils.ProfileTable("MinimapLayer", MinimapLayer)
