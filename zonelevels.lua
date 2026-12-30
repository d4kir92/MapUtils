local _, MapUtils = ...
local zoneLevels = {}
zoneLevels[1411] = {1, 12}
zoneLevels[1412] = {1, 12}
zoneLevels[1413] = {10, 30}
zoneLevels[1416] = {34, 40}
zoneLevels[1417] = {30, 44}
zoneLevels[1418] = {{35, 45}, {50, 54}}
zoneLevels[1419] = {47, 60}
zoneLevels[1420] = {{1, 13}, {53, 60}}
zoneLevels[1421] = {10, 24}
zoneLevels[1422] = {52, 60}
zoneLevels[1423] = {55, 60}
zoneLevels[1424] = {20, 45}
zoneLevels[1425] = {43, 51}
zoneLevels[1426] = {1, 12}
zoneLevels[1427] = {{45, 52}, {60, 60}}
zoneLevels[1428] = {50, 60}
zoneLevels[1429] = {1, 11}
zoneLevels[1430] = {55, 60}
zoneLevels[1431] = {{18, 35}, {42, 45}}
zoneLevels[1432] = {10, 23}
zoneLevels[1433] = {14, 27}
zoneLevels[1434] = {{30, 50}, {60, 60}}
zoneLevels[1435] = {{35, 45}, {50, 60}}
zoneLevels[1436] = {10, 20}
zoneLevels[1437] = {18, 35}
zoneLevels[1438] = {1, 12}
zoneLevels[1439] = {10, 22}
zoneLevels[1440] = {18, 32}
zoneLevels[1441] = {{25, 37}, {41, 47}}
zoneLevels[1442] = {18, 30}
zoneLevels[1443] = {31, 40}
zoneLevels[1444] = {42, 52}
zoneLevels[1445] = {{35, 45}, {60, 60}}
zoneLevels[1446] = {{41, 54}, {60, 60}}
zoneLevels[1447] = {{47, 55}, {60, 60}}
zoneLevels[1448] = {48, 60}
zoneLevels[1449] = {51, 56}
zoneLevels[1450] = {{10, 16}, {55, 60}}
zoneLevels[1451] = {55, 60}
zoneLevels[1452] = {52, 60}
if MapUtils:IsForever() then
	zoneLevels[1416] = {34, 41}
	zoneLevels[1426] = {1, 13}
	zoneLevels[1435] = {{34, 45}, {50, 60}}
	zoneLevels[1441] = {{25, 38}, {41, 47}}
	zoneLevels[1442] = {18, 32}
	zoneLevels[1443] = {31, 45}
	zoneLevels[1445] = {{35, 45}, {53, 53}, {60, 60}}
	zoneLevels[1446] = {{40, 54}, {60, 60}}
	zoneLevels[1447] = {47, 60}
	zoneLevels[1450] = {{10, 20}, {55, 60}}
	zoneLevels[2482] = {55, 60}
	zoneLevels[2521] = {1, 13}
	zoneLevels[2548] = {36, 47}
	zoneLevels[2652] = {38, 45}
end
local zoneFishing = {}
zoneFishing[1411] = "1"
zoneFishing[1412] = "1"
zoneFishing[1413] = "1"
zoneFishing[1416] = "130"
zoneFishing[1417] = "130"
zoneFishing[1420] = "1"
zoneFishing[1421] = "1"
zoneFishing[1422] = "205"
zoneFishing[1423] = "330"
zoneFishing[1424] = "55"
zoneFishing[1425] = "205"
zoneFishing[1426] = "1"
zoneFishing[1428] = "330"
zoneFishing[1429] = "1"
zoneFishing[1430] = "330"
zoneFishing[1431] = "55"
zoneFishing[1432] = "1"
zoneFishing[1433] = "55"
zoneFishing[1434] = "130 (205)"
zoneFishing[1435] = "130"
zoneFishing[1436] = "1"
zoneFishing[1437] = "55"
zoneFishing[1438] = "1"
zoneFishing[1439] = "1"
zoneFishing[1440] = "55"
zoneFishing[1441] = "130"
zoneFishing[1442] = "55"
zoneFishing[1443] = "130"
zoneFishing[1444] = "205 (330)"
zoneFishing[1445] = "130"
zoneFishing[1446] = "205"
zoneFishing[1447] = "205 (330)"
zoneFishing[1448] = "205"
zoneFishing[1449] = "205"
zoneFishing[1450] = "205"
zoneFishing[1451] = "330"
zoneFishing[1452] = "330"
zoneFishing[1453] = "1"
zoneFishing[1454] = "1"
zoneFishing[1455] = "1"
zoneFishing[1456] = "1"
zoneFishing[1457] = "1"
zoneFishing[1458] = "1"
local function GetRangeText(levels)
	if levels[1] == levels[2] then return tostring(levels[1]) end

	return format("%d-%d", levels[1], levels[2])
end

local function FormatLevels(levels)
	if type(levels[1]) == "table" then
		local parts = {}
		for _, range in ipairs(levels) do
			tinsert(parts, format("%s%s|r", MapUtils:GetLevelColorCode(range[1], range[2]), GetRangeText(range)))
		end

		return format("(%s)", table.concat(parts, ", "))
	end

	return format("%s(%s)|r", MapUtils:GetLevelColorCode(levels[1], levels[2]), GetRangeText(levels))
end

local function GetStartLevel(levels)
	if levels == nil then return nil end
	if type(levels[1]) == "table" then return levels[1][1] end

	return levels[1]
end

local ZoneInfo = {
	inset = 14,
	lineSpacing = 2,
	levelOffset = 1000,
	justify = "LEFT",
	levelCache = {},
	nameCache = {},
	titleCache = {},
	lines = {},
	state = {},
	quick = {time = 0},
	quickRecheck = 0.5,
	hoverInterval = 0.05,
	fishingIcon = "|TInterface\\Icons\\Trade_Fishing:14:14:0:-2:64:64:5:59:5:59|t ",
}

function ZoneInfo.CreateText(frame, font)
	local text = frame:CreateFontString(nil, "OVERLAY", font)
	local path, size = text:GetFont()
	if path ~= nil and size ~= nil then text:SetFont(path, size, "OUTLINE") end
	text:SetJustifyH(ZoneInfo.justify)
	text:SetSpacing(ZoneInfo.lineSpacing)
	text:SetShadowOffset(1, -1)
	text:SetShadowColor(0, 0, 0, 1)

	return text
end

function ZoneInfo.ApplyMousePropagation(frame)
	if frame == nil or frame.SetPropagateMouseClicks == nil then return end
	if InCombatLockdown() then
		frame.propagatePending = true

		return
	end

	frame.propagatePending = nil
	frame:SetPropagateMouseClicks(true)
end

function ZoneInfo.Create()
	if ZoneInfo.frame ~= nil then return ZoneInfo.frame end
	local container = WorldMapFrame and WorldMapFrame.ScrollContainer
	if container == nil then return nil end
	local frame = CreateFrame("Frame", nil, WorldMapFrame)
	frame:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", ZoneInfo.inset, ZoneInfo.inset)
	frame:SetSize(1, 1)
	frame:SetFrameLevel(container:GetFrameLevel() + ZoneInfo.levelOffset)
	frame:EnableMouse(false)
	ZoneInfo.ApplyMousePropagation(frame)
	frame:SetScript("OnEnter", ZoneInfo.OnEnter)
	frame:SetScript("OnLeave", ZoneInfo.OnLeave)
	frame.title = ZoneInfo.CreateText(frame, "GameFontNormalLarge")
	frame.text = ZoneInfo.CreateText(frame, "GameFontHighlight")
	frame:Hide()
	ZoneInfo.frame = frame
	ZoneInfo.element = {
		key = "TOOLTIPWIDGET",
		title = "LID_TOOLTIPWIDGET",
		frame = frame,
		defaultPoint = {"BOTTOMLEFT", ZoneInfo.inset, ZoneInfo.inset},
		defaultAlign = "LEFT",
		OnLayout = ZoneInfo.Refresh,
		OnEditMode = ZoneInfo.Refresh,
	}

	if MapUtils.RegisterMapEditElement ~= nil then MapUtils:RegisterMapEditElement(ZoneInfo.element) end

	return frame
end

function ZoneInfo.CursorPosition()
	local container = WorldMapFrame.ScrollContainer
	if container == nil or WorldMapFrame.GetNormalizedCursorPosition == nil or container.GetCanvasScale == nil or container.Child == nil then return nil end
	local scale = MapUtils:GetCanvasScale(container)
	if scale == nil or scale <= 0 or container.Child:GetLeft() == nil or container.Child:GetTop() == nil then return nil end

	return MapUtils:GetCanvasCursorPosition(container)
end

function ZoneInfo.GetZoneName(zoneID)
	if zoneID == nil or C_Map.GetMapInfo == nil then return nil end
	local cached = ZoneInfo.nameCache[zoneID]
	if cached == nil then
		local info = C_Map.GetMapInfo(zoneID)
		cached = info and info.name ~= nil and info.name ~= "" and info.name or false
		ZoneInfo.nameCache[zoneID] = cached
	end

	return cached or nil
end

function ZoneInfo.GetZoneID(mapID, x, y)
	if MapUtils.GetHoveredWorldShortcutMapID ~= nil then
		local shortcutID = MapUtils:GetHoveredWorldShortcutMapID()
		if shortcutID ~= nil then return shortcutID end
	end

	local container = WorldMapFrame.ScrollContainer
	if container == nil or not container:IsMouseOver() or WorldMapFrame.GetNormalizedCursorPosition == nil or C_Map.GetMapInfoAtPosition == nil then return mapID end
	if x == nil or y == nil then x, y = ZoneInfo.CursorPosition() end
	if x == nil or y == nil then return mapID end
	local info = C_Map.GetMapInfoAtPosition(mapID, x, y)
	if info == nil or info.mapID == nil then return mapID end

	return info.mapID
end

function ZoneInfo.GetBlizzardLevels(zoneID)
	if C_Map.GetMapLevels == nil then return nil end
	local cached = ZoneInfo.levelCache[zoneID]
	if cached == nil then
		local ok, minLevel, maxLevel = pcall(C_Map.GetMapLevels, zoneID)
		cached = ok and type(minLevel) == "number" and type(maxLevel) == "number" and minLevel > 0 and maxLevel > 0 and {minLevel, maxLevel} or false
		ZoneInfo.levelCache[zoneID] = cached
	end

	return cached or nil
end

function ZoneInfo.GetTitle(zoneID, levelsOn)
	if zoneID == nil then return nil end
	local name = ZoneInfo.GetZoneName(zoneID)
	if name == nil then return nil end
	if not levelsOn then return name end
	local playerLevel = UnitLevel and UnitLevel("player") or 0
	if ZoneInfo.titleLevel ~= playerLevel then
		ZoneInfo.titleLevel = playerLevel
		wipe(ZoneInfo.titleCache)
	end

	local cached = ZoneInfo.titleCache[zoneID]
	if cached ~= nil then return cached end
	local levels = zoneLevels[zoneID] or ZoneInfo.GetBlizzardLevels(zoneID)
	local title = levels ~= nil and format("%s %s", name, FormatLevels(levels)) or name
	ZoneInfo.titleCache[zoneID] = title

	return title
end

function MapUtils:GetZoneLevelRangeText(zoneID)
	if zoneID == nil then return nil end
	local levels = zoneLevels[zoneID] or ZoneInfo.GetBlizzardLevels(zoneID)
	if levels == nil then return nil end

	return FormatLevels(levels)
end

function ZoneInfo.FindAreaName(mapID, zoneID, x, y)
	if C_MapExplorationInfo == nil or C_MapExplorationInfo.GetExploredAreaIDsAtPosition == nil or C_Map.GetAreaInfo == nil or CreateVector2D == nil then return nil end
	local container = WorldMapFrame.ScrollContainer
	if container == nil or not container:IsMouseOver() or WorldMapFrame.GetNormalizedCursorPosition == nil then return nil end
	if x == nil or y == nil then x, y = ZoneInfo.CursorPosition() end
	if x == nil or y == nil then return nil end
	if zoneID ~= mapID then
		if C_Map.GetMapRectOnMap == nil then return nil end
		local left, right, top, bottom = C_Map.GetMapRectOnMap(zoneID, mapID)
		if left == nil or right == nil or top == nil or bottom == nil or right <= left or bottom <= top then return nil end
		x, y = (x - left) / (right - left), (y - top) / (bottom - top)
	end

	local vec = ZoneInfo.vec2
	if vec == nil then
		vec = CreateVector2D(x, y)
		ZoneInfo.vec2 = vec
	else
		vec:SetXY(x, y)
	end

	local zoneName = ZoneInfo.GetZoneName(zoneID)
	local ok, areaIDs = pcall(C_MapExplorationInfo.GetExploredAreaIDsAtPosition, zoneID, vec)
	if ok and type(areaIDs) == "table" then
		for _, areaID in ipairs(areaIDs) do
			local name = C_Map.GetAreaInfo(areaID)
			if name ~= nil and name ~= "" and name ~= zoneName then return name end
		end
	end

	if MapUtils.GetCityDistrictAtPosition ~= nil then
		local district = MapUtils:GetCityDistrictAtPosition(zoneID, x, y)
		if district ~= nil and district ~= "" and district ~= zoneName then return district end
	end

	return nil
end

function ZoneInfo.GetAreaName(mapID, zoneID, x, y)
	if mapID == nil or zoneID == nil then return nil end
	if x == nil or y == nil then x, y = ZoneInfo.CursorPosition() end
	local qx = x ~= nil and math.floor(x * 500 + 0.5) or -1
	local qy = y ~= nil and math.floor(y * 500 + 0.5) or -1
	if ZoneInfo.areaMapID ~= mapID or ZoneInfo.areaZoneID ~= zoneID or ZoneInfo.areaQX ~= qx or ZoneInfo.areaQY ~= qy then
		ZoneInfo.areaMapID, ZoneInfo.areaZoneID, ZoneInfo.areaQX, ZoneInfo.areaQY = mapID, zoneID, qx, qy
		ZoneInfo.areaName = ZoneInfo.FindAreaName(mapID, zoneID, x, y)
	end

	return ZoneInfo.areaName
end

function ZoneInfo.GetLines(zoneID, recOn, fishingOn, areaName, legacyOn)
	local lines = ZoneInfo.lines
	wipe(lines)
	if areaName ~= nil then tinsert(lines, ZoneInfo.Colorize(areaName, AREA_NAME_FONT_COLOR)) end
	local rec = GetStartLevel(zoneLevels[zoneID])
	if recOn and rec ~= nil then tinsert(lines, MapUtils:Trans("LID_RECOMMENDEDSTARTLEVEL", nil, rec)) end
	local fishing = zoneFishing[zoneID]
	if fishingOn and fishing ~= nil then tinsert(lines, ZoneInfo.fishingIcon .. MapUtils:Trans("LID_FISHINGLEVEL", nil, fishing)) end
	local legacy = legacyOn ~= false and MapUtils.GetLegacyProgressLines ~= nil and MapUtils:GetLegacyProgressLines(zoneID) or nil
	if type(legacy) == "table" then
		for _, line in ipairs(legacy) do
			tinsert(lines, line)
		end
	end

	return lines
end

function ZoneInfo.GetZoneContent(mapID, x, y)
	mapID = mapID or WorldMapFrame:GetMapID()
	local modOn = MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("MAPWINDOW")
	local levelsOn = modOn and MapUtils:GetConfig("ZONELEVELS", true) == true
	local recOn = modOn and MapUtils:GetConfig("ZONERECLEVELS", true) == true
	local fishingOn = modOn and MapUtils:GetConfig("FISHINGLEVELS", true) == true
	local zoneID = mapID and ZoneInfo.GetZoneID(mapID, x, y)
	local areaName = nil
	if mapID ~= nil and x ~= nil and y ~= nil and MapUtils.GetEmbeddedCityAtPosition ~= nil and MapUtils.GetCityDistrictAtPosition ~= nil then
		local cityID, cx, cy = MapUtils:GetEmbeddedCityAtPosition(mapID, x, y)
		if cityID ~= nil then
			local district = MapUtils:GetCityDistrictAtPosition(cityID, cx, cy)
			if district ~= nil and district ~= "" then
				zoneID = cityID
				areaName = district
			end
		end
	end

	local title = ZoneInfo.GetTitle(zoneID, levelsOn)
	if areaName == nil then areaName = zoneID and ZoneInfo.GetAreaName(mapID, zoneID, x, y) end
	local lines = zoneID and ZoneInfo.GetLines(zoneID, recOn, fishingOn, areaName, modOn)
	local body = lines ~= nil and #lines > 0 and table.concat(lines, "\n") or ""

	return title, body, zoneID
end

function ZoneInfo.Colorize(text, color)
	if color == nil or color.WrapTextInColorCode == nil then return text end

	return color:WrapTextInColorCode(text)
end

function ZoneInfo.GetLabelContent()
	local label = ZoneInfo.label
	if label == nil or MAP_AREA_LABEL_TYPE == nil or label.labelInfoByType == nil or label.GetHighestPriorityLabelInfo == nil then return nil end
	local info = label:GetHighestPriorityLabelInfo()
	if info == nil or info == label.labelInfoByType[MAP_AREA_LABEL_TYPE.AREA_NAME] then return nil end
	local name = info.name
	if name == nil or MapUtils:IsSecret(name) or type(name) ~= "string" or name == "" then return nil end
	local description = info.description
	if type(description) == "function" then
		local ok, res = pcall(description)
		description = ok and res or nil
	end
	if MapUtils:IsSecret(description) or type(description) ~= "string" or description == "" then return ZoneInfo.Colorize(name, info.nameColor), "" end

	return ZoneInfo.Colorize(name, info.nameColor), ZoneInfo.Colorize(description, info.descriptionColor)
end

function ZoneInfo.GetSample()
	local levels = {10, 20}
	local title = format("%s %s", MapUtils:Trans("LID_ZONENAMESAMPLE"), FormatLevels(levels))
	local lines = {MapUtils:Trans("LID_RECOMMENDEDSTARTLEVEL", nil, levels[1]), ZoneInfo.fishingIcon .. MapUtils:Trans("LID_FISHINGLEVEL", nil, "75")}
	if MapUtils.GetLegacyProgressLines ~= nil and MapUtils:GetConfig("LEGACYPROGRESS", true) == true then
		tinsert(lines, MapUtils:Trans("LID_LEGACYEXPLORED", nil, 5, 12))
		tinsert(lines, MapUtils:Trans("LID_LEGACYDUNGEONS", nil, 1, 1))
	end

	return title, table.concat(lines, "\n")
end

function ZoneInfo.Refresh()
	ZoneInfo.key = nil
	ZoneInfo.Update()
end

function ZoneInfo.OnEnter(frame)
	local zoneID = ZoneInfo.zoneID
	if zoneID == nil or MapUtils.AddLegacyProgressTooltip == nil then return end
	ZoneInfo.hovered = true
	GameTooltip:SetOwner(frame, "ANCHOR_TOP")
	if MapUtils:AddLegacyProgressTooltip(GameTooltip, zoneID) then
		GameTooltip:Show()
	else
		GameTooltip:Hide()
	end
end

function ZoneInfo.OnLeave(frame)
	ZoneInfo.hovered = false
	if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
	ZoneInfo.Refresh()
end

function ZoneInfo.UpdateMouse(frame, zoneID, modOn)
	local editMode = MapUtils.IsMapEditMode ~= nil and MapUtils:IsMapEditMode()
	local legacyOn = modOn ~= false and MapUtils:GetConfig("LEGACYPROGRESS", true) ~= false
	local canHover = not editMode and legacyOn and zoneID ~= nil and MapUtils.HasLegacyProgress ~= nil and MapUtils:HasLegacyProgress(zoneID)
	ZoneInfo.zoneID = canHover and zoneID or nil
	if InCombatLockdown ~= nil and InCombatLockdown() and frame:IsProtected() then return end
	frame:EnableMouse(canHover == true)
end

function MapUtils:RefreshZoneInfo()
	ZoneInfo.Refresh()
end

function ZoneInfo.Changed(...)
	local state = ZoneInfo.state
	local changed = false
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if state[i] ~= value then
			state[i] = value
			changed = true
		end
	end

	return changed
end

function ZoneInfo.Update()
	local frame = ZoneInfo.frame or ZoneInfo.Create()
	if frame == nil then return end
	if frame.propagatePending and not InCombatLockdown() then ZoneInfo.ApplyMousePropagation(frame) end
	if ZoneInfo.hovered and frame:IsShown() and frame:IsMouseOver() then return end
	ZoneInfo.hovered = false
	local now, cursorX, cursorY = GetTime(), GetCursorPosition()
	local quick = ZoneInfo.quick
	if ZoneInfo.key ~= nil then
		local sameCursor = quick.cursorX == cursorX and quick.cursorY == cursorY
		if not sameCursor and now - quick.time < ZoneInfo.hoverInterval then return end
		if sameCursor and now - quick.time < ZoneInfo.quickRecheck then
			local label = ZoneInfo.label
			local labelInfo = label and label.GetHighestPriorityLabelInfo and label:GetHighestPriorityLabelInfo()
			local curName = labelInfo and labelInfo.name
			if MapUtils:IsSecret(curName) then curName = nil end
			if quick.label == labelInfo and quick.name == curName and quick.mapID == WorldMapFrame:GetMapID() then return end
		end
	end

	local label = ZoneInfo.label
	local labelInfo = label and label.GetHighestPriorityLabelInfo and label:GetHighestPriorityLabelInfo()
	local labelName = labelInfo and labelInfo.name
	if MapUtils:IsSecret(labelName) then labelName = nil end
	local mapID = WorldMapFrame:GetMapID()
	local container = WorldMapFrame.ScrollContainer
	quick.cursorX, quick.cursorY, quick.mapID, quick.label, quick.name, quick.time = cursorX, cursorY, mapID, labelInfo, labelName, now
	local x, y = ZoneInfo.CursorPosition()
	local modOn = MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("MAPWINDOW")
	local shortcutID = MapUtils.GetHoveredWorldShortcutMapID ~= nil and MapUtils:GetHoveredWorldShortcutMapID() or false
	local changed = ZoneInfo.Changed(mapID, container ~= nil and container:IsMouseOver(), x, y, shortcutID, labelInfo or false, labelName or false, MapUtils.IsMapEditMode ~= nil and MapUtils:IsMapEditMode() or false, modOn and MapUtils:GetConfig("ZONELEVELS", true), modOn and MapUtils:GetConfig("ZONERECLEVELS", true), modOn and MapUtils:GetConfig("FISHINGLEVELS", true), modOn and MapUtils:GetConfig("LEGACYPROGRESS", true), MapUtils.GetLegacyProgressVersion ~= nil and MapUtils:GetLegacyProgressVersion() or 0)
	if not changed and ZoneInfo.key ~= nil then return end
	local title, body = ZoneInfo.GetLabelContent()
	local zoneID = nil
	if title == nil then title, body, zoneID = ZoneInfo.GetZoneContent(mapID, x, y) end
	body = body or ""
	ZoneInfo.UpdateMouse(frame, zoneID, modOn)
	if MapUtils.IsMapEditElementVisible ~= nil and not MapUtils:IsMapEditElementVisible(ZoneInfo.element) then
		ZoneInfo.key = nil
		frame:Hide()

		return
	end

	if MapUtils.IsMapEditMode ~= nil and MapUtils:IsMapEditMode() then title, body = ZoneInfo.GetSample() end
	if MapUtils:IsSecret(title) then title = nil end
	if MapUtils:IsSecret(body) then body = "" end
	local align = MapUtils.GetMapEditAlign ~= nil and MapUtils:GetMapEditAlign(ZoneInfo.element) or "LEFT"
	local key = format("%s|%s|%s", tostring(title), body, align)
	if ZoneInfo.key == key then return end
	ZoneInfo.key = key
	if title == nil and body == "" then
		frame:Hide()

		return
	end

	local side = align == "CENTER" and "" or align
	frame.text:SetJustifyH(align)
	frame.text:SetText("")
	frame.text:SetText(body)
	frame.text:ClearAllPoints()
	frame.text:SetPoint("BOTTOM" .. side, frame, "BOTTOM" .. side, 0, 0)
	frame.title:SetText(title or "")
	frame.title:SetJustifyH(align)
	frame.title:ClearAllPoints()
	if body == "" then
		frame.title:SetPoint("BOTTOM" .. side, frame, "BOTTOM" .. side, 0, 0)
	else
		frame.title:SetPoint("BOTTOM" .. side, frame.text, "TOP" .. side, 0, ZoneInfo.lineSpacing)
	end

	local textWidth = body == "" and 0 or frame.text:GetStringWidth()
	local textHeight = body == "" and 0 or frame.text:GetStringHeight() + ZoneInfo.lineSpacing
	frame:SetSize(math.max(frame.title:GetStringWidth(), textWidth, 1), math.max(frame.title:GetStringHeight() + textHeight, 1))
	frame:Show()
end

function ZoneInfo.HideBlizzardText(label)
	if label.Name ~= nil then label.Name:SetAlpha(0) end
	if label.Description ~= nil then label.Description:SetAlpha(0) end
	if label.Texture ~= nil then label.Texture:SetAlpha(0) end
end

function ZoneInfo.HookLabel()
	if ZoneInfo.hooked then return true end
	if WorldMapFrame == nil or WorldMapFrame.dataProviders == nil then return false end
	for provider in pairs(WorldMapFrame.dataProviders) do
		local label = provider.Label
		if label ~= nil and label.EvaluateLabels ~= nil then
			ZoneInfo.label = label
			ZoneInfo.HideBlizzardText(label)
			hooksecurefunc(label, "EvaluateLabels", MapUtils.Profile("zonelevels Update", ZoneInfo.Update))
			ZoneInfo.hooked = true

			return true
		end
	end

	return false
end

if WorldMapFrame ~= nil then
	if WorldMapFrame.OnMapChanged ~= nil then hooksecurefunc(WorldMapFrame, "OnMapChanged", MapUtils.Profile("zonelevels Update", ZoneInfo.Update)) end
	WorldMapFrame:HookScript("OnShow", function()
		ZoneInfo.HookLabel()
		ZoneInfo.Update()
	end)

	if WorldMapFrame.ScrollContainer ~= nil then WorldMapFrame.ScrollContainer:HookScript("OnLeave", ZoneInfo.Update) end
	ZoneInfo.HookLabel()
end
MapUtils.ProfileTable("ZoneInfo", ZoneInfo)
