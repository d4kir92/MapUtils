local _, MapUtils = ...
local DEFAULT_TINT = "GOLD"
local TINT_ORDER = {"GOLD", "BLUE", "GREEN", "RED", "PURPLE", "GRAY", "DARK", "FADED"}
local TINTS = {
	["GOLD"] = {1, 0.82, 0.25, 0.34, 1, 0.96, 0.82, 0.88},
	["BLUE"] = {0.35, 0.65, 1, 0.34, 0.82, 0.92, 1, 0.88},
	["GREEN"] = {0.35, 0.92, 0.45, 0.34, 0.82, 1, 0.86, 0.88},
	["RED"] = {1, 0.38, 0.38, 0.34, 1, 0.84, 0.84, 0.88},
	["PURPLE"] = {0.75, 0.45, 1, 0.34, 0.92, 0.84, 1, 0.88},
	["GRAY"] = {0.82, 0.82, 0.82, 0.34, 0.96, 0.96, 0.96, 0.88},
	["DARK"] = {0.2, 0.2, 0.2, 0.44, 0.78, 0.78, 0.78, 0.88},
	["FADED"] = {1, 0.9, 0.55, 0.2, 1, 0.96, 0.85, 0.55},
}

local flavor = MapUtils:GetFlavor()
local rawData = {}
local parsedCache = {}

function MapUtils:AddDiscoveryAreas(dataFlavor, mapID, data)
	if dataFlavor ~= flavor then return end
	rawData[mapID] = data
end

function MapUtils:HasDiscoveryAreas()
	return next(rawData) ~= nil
end

function MapUtils:IsDiscoveryAreasEnabled()
	if not MapUtils:HasDiscoveryAreas() then return false end
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("MAPWINDOW") then return false end

	return type(MAUTTAB) == "table" and MAUTTAB["DISCOVERYAREAS"] == true
end

function MapUtils:GetSelectedDiscoveryAreaTint()
	local key = type(MAUTTAB) == "table" and MAUTTAB["DISCOVERYAREATINT"] or DEFAULT_TINT

	return TINTS[key] or TINTS[DEFAULT_TINT]
end

function MapUtils:GetDiscoveryAreaTintChoices()
	local choices = {}
	for _, key in ipairs(TINT_ORDER) do
		local tint = TINTS[key]
		local color = format("%02x%02x%02x", math.floor(tint[1] * 255 + 0.5), math.floor(tint[2] * 255 + 0.5), math.floor(tint[3] * 255 + 0.5))
		tinsert(
			choices,
			{
				["value"] = key,
				["label"] = "|cff" .. color .. MapUtils:Trans("LID_TINT" .. key) .. "|r",
			}
		)
	end

	return choices
end

local function MergeSegments(buckets)
	local segments = {}
	for axis, list in pairs(buckets) do
		table.sort(list)
		local startVal = list[1]
		local prevVal = startVal
		for i = 2, #list do
			local v = list[i]
			if v == prevVal + 1 then
				prevVal = v
			elseif v ~= prevVal then
				tinsert(segments, {axis, startVal, prevVal})
				startVal = v
				prevVal = v
			end
		end

		if startVal ~= nil then tinsert(segments, {axis, startVal, prevVal}) end
	end

	return segments
end

local function AddEdge(buckets, axis, value)
	local b = buckets[axis]
	if b == nil then
		b = {}
		buckets[axis] = b
	end

	tinsert(b, value)
end

local function BuildAreaEdges(runs, cells)
	local hBuckets = {}
	local vBuckets = {}
	for _, run in ipairs(runs) do
		local cy, cx1, cx2 = run[1], run[2], run[3]
		for cx = cx1, cx2 do
			if not cells[(cy - 1) * 4096 + cx] then AddEdge(hBuckets, cy, cx) end
			if not cells[(cy + 1) * 4096 + cx] then AddEdge(hBuckets, cy + 1, cx) end
			if not cells[cy * 4096 + (cx - 1)] then AddEdge(vBuckets, cx, cy) end
			if not cells[cy * 4096 + (cx + 1)] then AddEdge(vBuckets, cx + 1, cy) end
		end
	end

	return MergeSegments(hBuckets), MergeSegments(vBuckets)
end

local function MergeRects(runs)
	local rects = {}
	local active = {}
	local prevCy = nil
	for i = 1, #runs do
		local run = runs[i]
		local cy, cx1, cx2 = run[1], run[2], run[3]
		if prevCy ~= nil and cy ~= prevCy then
			if cy ~= prevCy + 1 then
				wipe(active)
			else
				local nextActive = {}
				for k, rect in pairs(active) do
					if rect[2] == prevCy then nextActive[k] = rect end
				end

				active = nextActive
			end
		end

		prevCy = cy
		local spanKey = cx1 * 4096 + cx2
		local existing = active[spanKey]
		if existing ~= nil and existing[2] == cy - 1 then
			existing[2] = cy
		else
			local rect = {cy, cy, cx1, cx2}
			tinsert(rects, rect)
			active[spanKey] = rect
		end
	end

	return rects
end

local function ParseZoneData(mapID)
	if parsedCache[mapID] ~= nil then return parsedCache[mapID] end
	local raw = rawData[mapID]
	if type(raw) ~= "string" then
		parsedCache[mapID] = false

		return false
	end

	local header, body = string.match(raw, "^([^|]+)|(.+)$")
	if header == nil or body == nil then
		parsedCache[mapID] = false

		return false
	end

	local ox, oy, cw, ch = string.match(header, "^([^,]+),([^,]+),([^,]+),([^,]+)$")
	ox, oy, cw, ch = tonumber(ox), tonumber(oy), tonumber(cw), tonumber(ch)
	if ox == nil or oy == nil or cw == nil or ch == nil or cw <= 0 or ch <= 0 then
		parsedCache[mapID] = false

		return false
	end

	local areas = {}
	local idx = 0
	for entry in string.gmatch(body, "[^;]+") do
		local key, areaID, lx, ly, runsStr = string.match(entry, "^([^=]+)=(%d+)=([^,]+),([^=]+)=(.+)$")
		areaID, lx, ly = tonumber(areaID), tonumber(lx), tonumber(ly)
		if key ~= nil and areaID ~= nil and lx ~= nil and ly ~= nil and runsStr ~= nil then
			local runs = {}
			local cells = {}
			for span in string.gmatch(runsStr, "[^,]+") do
				local cy, cx1, cx2 = string.match(span, "^(%d+):(%d+)%-(%d+)$")
				if cy == nil then
					cy, cx1 = string.match(span, "^(%d+):(%d+)$")
					cx2 = cx1
				end

				cy, cx1, cx2 = tonumber(cy), tonumber(cx1), tonumber(cx2)
				if cy ~= nil and cx1 ~= nil and cx2 ~= nil then
					tinsert(runs, {cy, cx1, cx2})
					for cx = cx1, cx2 do
						cells[cy * 4096 + cx] = true
					end
				end
			end

			if #runs > 0 then
				local rects = MergeRects(runs)
				local hEdges, vEdges = BuildAreaEdges(runs, cells)
				idx = idx + 1
				tinsert(
					areas,
					{
						["index"] = idx,
						["key"] = key,
						["areaID"] = areaID,
						["lx"] = lx,
						["ly"] = ly,
						["rects"] = rects,
						["cells"] = cells,
						["hEdges"] = hEdges,
						["vEdges"] = vEdges,
					}
				)
			end
		end
	end

	local parsed = {
		["ox"] = ox,
		["oy"] = oy,
		["cw"] = cw,
		["ch"] = ch,
		["areas"] = areas,
	}

	parsedCache[mapID] = parsed

	return parsed
end

if WorldMapFrame == nil or C_Map == nil or C_MapExplorationInfo == nil then
	function MapUtils:RefreshDiscoveryAreas()
	end

	return
end

local overlayFrame = nil
local fillPool = {}
local fillCount = 0
local borderPool = {}
local borderCount = 0
local labelPool = {}
local labelCount = 0
local activeParsed = nil
local activeCellOwner = {}
local hoveredArea = nil
local dirty = true
local lastMapID = nil
local lastWidth = 0
local lastHeight = 0
local lastScale = 0
local lastTintKey = nil
local lastCursorX = nil
local lastCursorY = nil
local elapsedTime = 0

local function HideTooltip()
	hoveredArea = nil
	if overlayFrame ~= nil and GameTooltip ~= nil and GameTooltip:IsOwned(overlayFrame) then GameTooltip:Hide() end
end

local function HideAll()
	for i = 1, fillCount do
		fillPool[i]:Hide()
	end

	fillCount = 0
	for i = 1, borderCount do
		borderPool[i]:Hide()
	end

	borderCount = 0
	for i = 1, labelCount do
		labelPool[i]:Hide()
	end

	labelCount = 0
	activeParsed = nil
	wipe(activeCellOwner)
	HideTooltip()
	if overlayFrame ~= nil then overlayFrame:Hide() end
	lastMapID = nil
	lastCursorX = nil
	lastCursorY = nil
end

local function EnsureOverlayFrame(canvas)
	if overlayFrame == nil then
		overlayFrame = CreateFrame("Frame", nil, canvas)
		if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(overlayFrame) end
		overlayFrame:EnableMouse(false)
		overlayFrame:SetAllPoints(canvas)
		overlayFrame:Hide()
	elseif overlayFrame:GetParent() ~= canvas then
		overlayFrame:SetParent(canvas)
		overlayFrame:SetAllPoints(canvas)
	end

	local level = canvas:GetFrameLevel() + 20
	if WorldMapFrame.EnumeratePinsByTemplate ~= nil then
		for pin in WorldMapFrame:EnumeratePinsByTemplate("MapExplorationPinTemplate") do
			if pin:IsShown() then level = math.max(level, pin:GetFrameLevel() + 2) end
		end
	end

	if overlayFrame:GetFrameLevel() ~= level then overlayFrame:SetFrameLevel(level) end

	return overlayFrame
end

local function AcquireFill()
	fillCount = fillCount + 1
	local tex = fillPool[fillCount]
	if tex == nil then
		tex = overlayFrame:CreateTexture(nil, "ARTWORK", nil, 0)
		if tex.SetSnapToPixelGrid ~= nil then tex:SetSnapToPixelGrid(false) end
		fillPool[fillCount] = tex
	end

	return tex
end

local function AcquireBorder()
	borderCount = borderCount + 1
	local tex = borderPool[borderCount]
	if tex == nil then
		tex = overlayFrame:CreateTexture(nil, "ARTWORK", nil, 2)
		if tex.SetSnapToPixelGrid ~= nil then tex:SetSnapToPixelGrid(false) end
		borderPool[borderCount] = tex
	end

	return tex
end

local function AcquireLabel()
	labelCount = labelCount + 1
	local badge = labelPool[labelCount]
	if badge == nil then
		badge = CreateFrame("Frame", nil, overlayFrame)
		badge:EnableMouse(false)
		badge:SetSize(24, 16)
		badge.text = badge:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		badge.text:SetPoint("CENTER")
		badge.text:SetJustifyH("CENTER")
		local fontPath, fontSize = badge.text:GetFont()
		if fontPath ~= nil then badge.text:SetFont(fontPath, math.max(12, fontSize or 13), "OUTLINE") end
		badge.text:SetShadowOffset(1, -1)
		badge.text:SetShadowColor(0, 0, 0, 0.9)
		labelPool[labelCount] = badge
	end

	return badge
end

local function LayoutBorder(tex, borderPx, halfBorder)
	tex:ClearAllPoints()
	tex:SetPoint("TOPLEFT", overlayFrame, "TOPLEFT", tex.bx - halfBorder, -(tex.by - halfBorder))
	if tex.isH then
		tex:SetSize(tex.len + borderPx, borderPx)
	else
		tex:SetSize(borderPx, tex.len + borderPx)
	end
end

local function UpdateScaleOnly(scale)
	lastCursorX = nil
	lastCursorY = nil
	local labelScale = 1 / scale
	local borderPx = math.max(0.2, 1.4 / scale)
	local halfBorder = borderPx * 0.5
	for i = 1, borderCount do
		LayoutBorder(borderPool[i], borderPx, halfBorder)
	end

	for i = 1, labelCount do
		local badge = labelPool[i]
		badge:SetScale(labelScale)
		badge:ClearAllPoints()
		badge:SetPoint("CENTER", overlayFrame, "TOPLEFT", badge.px / labelScale, -badge.py / labelScale)
	end
end

local function DrawCurrentZone(mapID, width, height, scale, tint)
	local parsed = ParseZoneData(mapID)
	if not parsed then return false end
	local explored = {}
	local exploredTextures = C_MapExplorationInfo.GetExploredMapTextures(mapID)
	if exploredTextures ~= nil then
		for _, info in ipairs(exploredTextures) do
			explored[info.offsetX .. ":" .. info.offsetY] = true
		end
	end

	local ox, oy, cw, ch = parsed.ox, parsed.oy, parsed.cw, parsed.ch
	local cellW = cw * width
	local cellH = ch * height
	local originX = ox * width
	local originY = oy * height
	local labelScale = 1 / scale
	local borderPx = math.max(0.2, 1.4 / scale)
	local halfBorder = borderPx * 0.5
	local fillR, fillG, fillB, fillA = tint[1], tint[2], tint[3], tint[4]
	local edgeR, edgeG, edgeB, edgeA = tint[5], tint[6], tint[7], tint[8]
	local drawnAny = false

	for _, area in ipairs(parsed.areas) do
		if not explored[area.key] then
			drawnAny = true
			for cellKey in pairs(area.cells) do
				activeCellOwner[cellKey] = area
			end

			for _, rect in ipairs(area.rects) do
				local cy1, cy2, cx1, cx2 = rect[1], rect[2], rect[3], rect[4]
				local tex = AcquireFill()
				tex:ClearAllPoints()
				tex:SetPoint("TOPLEFT", overlayFrame, "TOPLEFT", originX + cx1 * cellW, -(originY + cy1 * cellH))
				tex:SetSize((cx2 - cx1 + 1) * cellW, (cy2 - cy1 + 1) * cellH)
				tex:SetColorTexture(fillR, fillG, fillB, fillA)
				tex:Show()
			end

			for _, edge in ipairs(area.hEdges) do
				local y, x1, x2 = edge[1], edge[2], edge[3]
				local tex = AcquireBorder()
				tex.isH = true
				tex.bx = originX + x1 * cellW
				tex.by = originY + y * cellH
				tex.len = (x2 - x1 + 1) * cellW
				LayoutBorder(tex, borderPx, halfBorder)
				tex:SetColorTexture(edgeR, edgeG, edgeB, edgeA)
				tex:Show()
			end

			for _, edge in ipairs(area.vEdges) do
				local x, y1, y2 = edge[1], edge[2], edge[3]
				local tex = AcquireBorder()
				tex.isH = false
				tex.bx = originX + x * cellW
				tex.by = originY + y1 * cellH
				tex.len = (y2 - y1 + 1) * cellH
				LayoutBorder(tex, borderPx, halfBorder)
				tex:SetColorTexture(edgeR, edgeG, edgeB, edgeA)
				tex:Show()
			end

			local px = originX + area.lx * cellW
			local py = originY + area.ly * cellH
			local badge = AcquireLabel()
			badge.px, badge.py = px, py
			badge:SetScale(labelScale)
			badge:ClearAllPoints()
			badge:SetPoint("CENTER", overlayFrame, "TOPLEFT", px / labelScale, -py / labelScale)
			badge.text:SetText(tostring(area.index))
			badge.text:SetTextColor(edgeR, edgeG, edgeB, 1)
			badge:Show()
		end
	end

	if drawnAny then activeParsed = parsed end

	return drawnAny
end

local function UpdateOverlay()
	if not WorldMapFrame:IsShown() or not MapUtils:IsDiscoveryAreasEnabled() then
		if overlayFrame ~= nil and overlayFrame:IsShown() then HideAll() end

		return
	end

	local mapID = WorldMapFrame:GetMapID()
	if mapID == nil or rawData[mapID] == nil then
		if overlayFrame ~= nil and overlayFrame:IsShown() then HideAll() end

		return
	end

	local canvas = WorldMapFrame:GetCanvas()
	if canvas == nil then
		HideAll()

		return
	end

	local width, height = canvas:GetWidth(), canvas:GetHeight()
	local scale = MapUtils.GetCanvasScale ~= nil and MapUtils:GetCanvasScale(WorldMapFrame.ScrollContainer) or canvas:GetScale()
	if width == nil or height == nil or scale == nil or MapUtils:IsSecret(width) or MapUtils:IsSecret(height) or MapUtils:IsSecret(scale) or width <= 0 or height <= 0 or scale <= 0 then
		HideAll()

		return
	end

	local tintKey = type(MAUTTAB) == "table" and MAUTTAB["DISCOVERYAREATINT"] or DEFAULT_TINT
	if not dirty and mapID == lastMapID and width == lastWidth and height == lastHeight and tintKey == lastTintKey then
		if activeParsed ~= nil and math.abs(scale - lastScale) > lastScale * 0.08 then
			lastScale = scale
			UpdateScaleOnly(scale)
		end

		return
	end

	dirty = false
	lastMapID = mapID
	lastWidth = width
	lastHeight = height
	lastScale = scale
	lastTintKey = tintKey
	lastCursorX = nil
	lastCursorY = nil

	EnsureOverlayFrame(canvas)
	local prevFill = fillCount
	local prevBorder = borderCount
	local prevLabel = labelCount
	fillCount = 0
	borderCount = 0
	labelCount = 0
	activeParsed = nil
	wipe(activeCellOwner)

	local tint = MapUtils:GetSelectedDiscoveryAreaTint()
	local drawn = DrawCurrentZone(mapID, width, height, scale, tint)

	for i = fillCount + 1, prevFill do
		fillPool[i]:Hide()
	end

	for i = borderCount + 1, prevBorder do
		borderPool[i]:Hide()
	end

	for i = labelCount + 1, prevLabel do
		labelPool[i]:Hide()
	end

	if drawn then
		overlayFrame:Show()
	else
		overlayFrame:Hide()
		HideTooltip()
	end
end

local function IsCursorOnCanvas(scroll, canvas)
	local top = nil
	if GetMouseFoci ~= nil then
		local foci = GetMouseFoci()
		top = foci and foci[1]
	elseif GetMouseFocus ~= nil then
		top = GetMouseFocus()
	end

	if top ~= nil and top ~= scroll and top ~= canvas and top ~= scroll.Child and top ~= WorldMapFrame and not (MapUtils.IsWorldMapCatcher ~= nil and MapUtils:IsWorldMapCatcher(top)) then return false end

	return true
end

local function UpdateHover()
	if overlayFrame == nil or not overlayFrame:IsShown() or activeParsed == nil then
		if hoveredArea ~= nil then HideTooltip() end

		return
	end

	local scroll = WorldMapFrame.ScrollContainer
	if scroll == nil or not scroll:IsMouseOver() then
		lastCursorX = nil
		lastCursorY = nil
		if hoveredArea ~= nil then HideTooltip() end

		return
	end

	if GameTooltip ~= nil and GameTooltip:IsShown() and not GameTooltip:IsOwned(overlayFrame) then
		hoveredArea = nil

		return
	end

	if GetCursorPosition ~= nil then
		local mx, my = GetCursorPosition()
		if mx == lastCursorX and my == lastCursorY then return end
		lastCursorX = mx
		lastCursorY = my
	end

	local canvas = WorldMapFrame:GetCanvas()
	if not IsCursorOnCanvas(scroll, canvas) then
		if hoveredArea ~= nil then HideTooltip() end

		return
	end

	local u, v = nil, nil
	if MapUtils.GetCanvasCursorPosition ~= nil then u, v = MapUtils:GetCanvasCursorPosition(scroll) end
	if u == nil or v == nil or MapUtils:IsSecret(u) or MapUtils:IsSecret(v) then
		if hoveredArea ~= nil then HideTooltip() end

		return
	end

	local cx = math.floor((u - activeParsed.ox) / activeParsed.cw)
	local cy = math.floor((v - activeParsed.oy) / activeParsed.ch)
	local found = activeCellOwner[cy * 4096 + cx]

	if found ~= nil then
		if hoveredArea ~= found then
			hoveredArea = found
			local tint = MapUtils:GetSelectedDiscoveryAreaTint()
			local name = found.areaID ~= nil and C_Map.GetAreaInfo ~= nil and C_Map.GetAreaInfo(found.areaID) or nil
			if type(name) ~= "string" or name == "" or MapUtils:IsSecret(name) then name = tostring(found.areaID) end
			GameTooltip:SetOwner(overlayFrame, "ANCHOR_CURSOR_RIGHT")
			GameTooltip:SetText(format("%d. %s", found.index, name), tint[5], tint[6], tint[7])
			GameTooltip:AddLine(MapUtils:Trans("LID_DISCOVERYAREAHINT"), 0.85, 0.85, 0.85)
			GameTooltip:Show()
		end
	elseif hoveredArea ~= nil then
		HideTooltip()
	end
end

local updater = CreateFrame("Frame", nil, WorldMapFrame)
updater:Hide()
updater:RegisterEvent("MAP_EXPLORATION_UPDATED")
updater:SetScript("OnEvent", MapUtils.ProfileEvent("discoveryareas OnEvent", function()
	dirty = true
	if WorldMapFrame:IsShown() and MapUtils:IsDiscoveryAreasEnabled() then UpdateOverlay() end
end))

local function SyncUpdater()
	local mapID = WorldMapFrame ~= nil and WorldMapFrame.GetMapID ~= nil and WorldMapFrame:GetMapID() or nil
	if WorldMapFrame ~= nil and WorldMapFrame:IsShown() and MapUtils:IsDiscoveryAreasEnabled() and mapID ~= nil and rawData[mapID] ~= nil then
		updater:Show()
	else
		updater:Hide()
		HideAll()
	end
end

updater:SetScript("OnUpdate", MapUtils.Profile("discoveryareas OnUpdate", function(_, elapsed)
	elapsedTime = elapsedTime + elapsed
	if elapsedTime < 0.1 then return end
	elapsedTime = 0
	UpdateOverlay()
	UpdateHover()
end))

function MapUtils:RefreshDiscoveryAreas()
	dirty = true
	elapsedTime = 0.1
	SyncUpdater()
	if WorldMapFrame:IsShown() and MapUtils:IsDiscoveryAreasEnabled() then UpdateOverlay() end
end

if WorldMapFrame.OnMapChanged ~= nil then
	hooksecurefunc(WorldMapFrame, "OnMapChanged", function()
		dirty = true
		HideTooltip()
		SyncUpdater()
		if WorldMapFrame:IsShown() and MapUtils:IsDiscoveryAreasEnabled() then UpdateOverlay() end
	end)
end

WorldMapFrame:HookScript("OnShow", function()
	dirty = true
	elapsedTime = 0.1
	SyncUpdater()
	if MapUtils:IsDiscoveryAreasEnabled() then UpdateOverlay() end
end)

WorldMapFrame:HookScript("OnHide", function()
	updater:Hide()
	HideAll()
end)
