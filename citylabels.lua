local _, MapUtils = ...
local CityLabels = {
	minScreenW = 160,
	fullScreenW = 260,
	minTerrainAlpha = 0.8,
	aspect = 1.5,
	textColor = {1, 0.92, 0.70},
	flavorOrder = {
		era = 1,
		forever = 1,
		tbc = 2,
		wrath = 3,
		cata = 4,
		mists = 5,
	},
	defaults = {
		[1453] = {
			{name = "Stormwind Harbor", x = 0.160, y = 0.388, r = 0.11, harbor = true},
			{name = "The Dwarven District", x = 0.618, y = 0.358, r = 0.085},
			{name = "Stormwind Keep", x = 0.850, y = 0.415, r = 0.085},
			{name = "Cathedral Square", x = 0.525, y = 0.520, r = 0.085},
			{name = "The Park", x = 0.348, y = 0.608, r = 0.075, maxFlavor = 3},
			{name = "Old Town", x = 0.760, y = 0.598, r = 0.075},
			{name = "The Trade District", x = 0.630, y = 0.702, r = 0.080},
			{name = "The Mage Quarter", x = 0.478, y = 0.815, r = 0.085},
			{name = "Valley of Heroes", areaID = 1617, x = 0.708, y = 0.888, r = 0.075},
		},
		[1454] = {
			{name = "Valley of Wisdom", x = 0.386, y = 0.372, r = 0.090},
			{name = "Valley of Honor", x = 0.735, y = 0.238, r = 0.120},
			{name = "The Drag", x = 0.596, y = 0.432, r = 0.075},
			{name = "Cleft of Shadow", x = 0.475, y = 0.498, r = 0.080},
			{name = "Valley of Strength", x = 0.522, y = 0.682, r = 0.095},
			{name = "Valley of Spirits", x = 0.355, y = 0.822, r = 0.095},
		},
		[1455] = {
			{name = "The Forlorn Cavern", x = 0.495, y = 0.100, r = 0.090},
			{name = "The Mystic Ward", x = 0.264, y = 0.215, r = 0.100},
			{name = "Hall of Explorers", x = 0.708, y = 0.190, r = 0.120},
			{name = "The Great Forge", x = 0.488, y = 0.445, r = 0.100},
			{name = "Tinker Town", x = 0.692, y = 0.488, r = 0.085},
			{name = "Deeprun Tram", areaID = 2257, x = 0.840, y = 0.550, r = 0.075},
			{name = "The Commons", x = 0.286, y = 0.635, r = 0.120},
			{name = "The Military Ward", x = 0.640, y = 0.748, r = 0.110},
			{name = "Gates of Ironforge", areaID = 809, x = 0.175, y = 0.822, r = 0.080},
		},
		[1456] = {
			{name = "Spirit Rise", areaID = 1640, x = 0.252, y = 0.200, r = 0.110},
			{name = "Elder Rise", areaID = 1639, x = 0.768, y = 0.292, r = 0.110},
			{name = "Hunter Rise", areaID = 1641, x = 0.590, y = 0.838, r = 0.110},
		},
		[1457] = {
			{name = "Cenarion Enclave", areaID = 1658, x = 0.354, y = 0.155, r = 0.100},
			{name = "Craftsmen's Terrace", areaID = 1659, x = 0.610, y = 0.165, r = 0.110},
			{name = "The Temple Gardens", areaID = 1661, x = 0.390, y = 0.438, r = 0.120},
			{name = "Warrior's Terrace", areaID = 1660, x = 0.630, y = 0.402, r = 0.100},
			{name = "Tradesmen's Terrace", areaID = 1662, x = 0.634, y = 0.695, r = 0.110},
			{name = "Temple of the Moon", x = 0.392, y = 0.780, r = 0.100},
		},
		[1458] = {
			{name = "Ruins of Lordaeron", areaID = 153, x = 0.662, y = 0.102, r = 0.095},
			{name = "Sewers", x = 0.242, y = 0.285, r = 0.100},
			{name = "War Quarter", x = 0.538, y = 0.265, r = 0.110},
			{name = "Magic Quarter", x = 0.794, y = 0.265, r = 0.110},
			{name = "The Apothecarium", x = 0.528, y = 0.585, r = 0.110},
			{name = "Rogues' Quarter", x = 0.802, y = 0.585, r = 0.110},
		},
		[1947] = {
			{name = "The Crystal Hall", x = 0.360, y = 0.300, r = 0.130},
			{name = "Seat of the Naaru", x = 0.582, y = 0.420, r = 0.110},
			{name = "The Vault of Lights", x = 0.368, y = 0.666, r = 0.130},
			{name = "Trader's Tier", x = 0.592, y = 0.800, r = 0.130},
		},
		[1954] = {
			{name = "Sunfury Spire", x = 0.588, y = 0.312, r = 0.085},
			{name = "Court of the Sun", x = 0.662, y = 0.376, r = 0.085},
			{name = "Farstriders' Square", x = 0.880, y = 0.370, r = 0.095},
			{name = "Murder Row", x = 0.758, y = 0.490, r = 0.075},
			{name = "The Dead Scar", areaID = 3482, x = 0.462, y = 0.548, r = 0.070},
			{name = "The Bazaar", x = 0.622, y = 0.680, r = 0.100},
			{name = "The Royal Exchange", x = 0.868, y = 0.618, r = 0.095},
			{name = "Walk of Elders", x = 0.788, y = 0.805, r = 0.095},
		},
		[1955] = {
			{name = "Aldor Rise", areaID = 3896, x = 0.254, y = 0.358, r = 0.130},
			{name = "Terrace of Light", areaID = 3897, x = 0.554, y = 0.394, r = 0.120},
			{name = "Lower City", areaID = 3899, x = 0.696, y = 0.288, r = 0.160},
			{name = "Scryer's Tier", areaID = 3898, x = 0.412, y = 0.688, r = 0.140},
		},
	},
	cache = {},
	pool = {},
	activeCount = 0,
	revision = 0,
	lastState = nil,
	steps = {0.05, 0.01, 0.002},
	stepIndex = 2,
	selectedCity = nil,
	selectedIndex = nil,
}

MapUtils.CityLabels = CityLabels
function CityLabels.Round3(value)
	value = math.min(math.max(tonumber(value) or 0, 0), 1)

	return math.floor(value * 1000 + 0.5) / 1000
end

function CityLabels.IsEntryForFlavor(entry)
	local flavor = MapUtils.GetFlavor ~= nil and MapUtils:GetFlavor() or nil
	local rank = CityLabels.flavorOrder[flavor] or 1
	if entry.harbor then return flavor == "forever" or rank >= 3 end
	if entry.minFlavor ~= nil and rank < entry.minFlavor then return false end
	if entry.maxFlavor ~= nil and rank > entry.maxFlavor then return false end

	return true
end

function CityLabels.CloneEntry(entry)
	return {
		name = entry.name,
		areaID = entry.areaID,
		x = entry.x,
		y = entry.y,
		r = entry.r or 0.10,
		scale = entry.scale,
		custom = entry.custom == true and true or nil,
		harbor = entry.harbor,
		minFlavor = entry.minFlavor,
		maxFlavor = entry.maxFlavor,
	}
end

function CityLabels.GetSavedTable(create)
	if type(MAUTTAB) ~= "table" then
		if not create then return nil end
		MAUTTAB = {}
	end

	if type(MAUTTAB.CITYLABEL_EDITS) ~= "table" then
		if not create then return nil end
		MAUTTAB.CITYLABEL_EDITS = {}
	end

	return MAUTTAB.CITYLABEL_EDITS
end

function CityLabels.GetEntries(cityID)
	if cityID == nil then return nil end
	local cached = CityLabels.cache[cityID]
	if cached ~= nil then return cached or nil end
	local saved = CityLabels.GetSavedTable(false)
	local custom = saved and saved[cityID]
	if type(custom) == "table" then
		CityLabels.cache[cityID] = custom

		return custom
	end

	local defs = CityLabels.defaults[cityID]
	if defs == nil then
		CityLabels.cache[cityID] = false

		return nil
	end

	local list = {}
	for _, entry in ipairs(defs) do
		if CityLabels.IsEntryForFlavor(entry) then tinsert(list, CityLabels.CloneEntry(entry)) end
	end

	if #list == 0 then list = false end
	CityLabels.cache[cityID] = list

	return list or nil
end

function CityLabels.EnsureEditable(cityID)
	if cityID == nil then return nil end
	local saved = CityLabels.GetSavedTable(true)
	if type(saved[cityID]) ~= "table" then
		local list = {}
		for _, entry in ipairs(CityLabels.GetEntries(cityID) or {}) do
			tinsert(list, CityLabels.CloneEntry(entry))
		end

		saved[cityID] = list
	end

	CityLabels.cache[cityID] = saved[cityID]

	return saved[cityID]
end

function CityLabels.GetDisplayName(entry)
	if entry == nil then return "" end
	if entry.custom ~= true and entry.areaID ~= nil and C_Map ~= nil and C_Map.GetAreaInfo ~= nil then
		local areaName = C_Map.GetAreaInfo(entry.areaID)
		if type(areaName) == "string" and areaName ~= "" then return areaName end
	end

	if type(entry.name) == "string" and entry.name ~= "" then
		if entry.custom == true then return entry.name end

		return MapUtils:TransName(entry.name)
	end

	return ""
end

function MapUtils:GetCityDistrictAtPosition(cityID, x, y)
	if cityID == nil or x == nil or y == nil then return nil end
	local entries = CityLabels.GetEntries(cityID)
	if entries == nil then return nil end
	local best, bestDistSq = nil, nil
	local aspect = CityLabels.aspect
	for _, entry in ipairs(entries) do
		local r = entry.r or 0.10
		local dx = (x - entry.x) * aspect
		local dy = y - entry.y
		local distSq = dx * dx + dy * dy
		if distSq <= r * r and (bestDistSq == nil or distSq < bestDistSq) then
			best = entry
			bestDistSq = distSq
		end
	end

	if best == nil then return nil end

	return CityLabels.GetDisplayName(best)
end

function CityLabels.EnsureOverlay(canvas, level)
	if CityLabels.overlay == nil then
		local overlay = CreateFrame("Frame", nil, canvas)
		if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(overlay) end
		overlay:EnableMouse(false)
		overlay:SetAllPoints(canvas)
		overlay:Hide()
		CityLabels.overlay = overlay
	elseif CityLabels.overlay:GetParent() ~= canvas then
		CityLabels.overlay:SetParent(canvas)
		CityLabels.overlay:SetAllPoints(canvas)
	end

	if level ~= nil and CityLabels.overlay:GetFrameLevel() ~= level then CityLabels.overlay:SetFrameLevel(level) end

	return CityLabels.overlay
end

function CityLabels.EnsureRadiusRing(overlay)
	if CityLabels.radiusRing == nil then
		local ring = CreateFrame("Frame", nil, overlay)
		ring:EnableMouse(false)
		ring.tex = ring:CreateTexture(nil, "ARTWORK")
		ring.tex:SetAllPoints(ring)
		ring.tex:SetTexture("Interface\\AddOns\\MapUtils\\media\\zonemasks\\round")
		ring.tex:SetVertexColor(0.25, 0.9, 1, 0.22)
		ring:Hide()
		CityLabels.radiusRing = ring
	elseif CityLabels.radiusRing:GetParent() ~= overlay then
		CityLabels.radiusRing:SetParent(overlay)
	end

	return CityLabels.radiusRing
end

function CityLabels.CursorToCityPos(state)
	local scroll = WorldMapFrame and WorldMapFrame.ScrollContainer
	if scroll == nil or state == nil or state.width <= 0 or state.height <= 0 then return nil end
	local child = scroll.Child
	if child == nil then return nil end
	local w, h = child:GetSize()
	if w == nil or w <= 0 or h == nil or h <= 0 then return nil end
	local nx, ny = MapUtils:GetCanvasCursorPosition(scroll)
	if nx == nil or ny == nil then return nil end
	local px, py = nx * w, ny * h

	return CityLabels.Round3((px - state.left) / state.width), CityLabels.Round3((py - state.top) / state.height)
end

function CityLabels.OnLabelMouseDown(frame, button)
	if button ~= "LeftButton" or not MapUtils:IsDebug() then return end
	CityLabels.Select(frame.cityID, frame.entryIndex)
	frame.dragging = true
	frame:SetScript(
		"OnUpdate",
		function(self)
			if not self.dragging or not IsMouseButtonDown("LeftButton") or not MapUtils:IsDebug() then
				self.dragging = false
				self:SetScript("OnUpdate", nil)

				return
			end

			local cx, cy = CityLabels.CursorToCityPos(self.cityState)
			if cx == nil or cy == nil then return end
			local list = CityLabels.EnsureEditable(self.cityID)
			local entry = list and list[self.entryIndex]
			if entry == nil or (entry.x == cx and entry.y == cy) then return end
			entry.x, entry.y = cx, cy
			CityLabels.Touch()
		end
	)
end

function CityLabels.OnLabelMouseUp(frame, button)
	if button ~= "LeftButton" then return end
	frame.dragging = false
	frame:SetScript("OnUpdate", nil)
end

function CityLabels.AcquireLabel(overlay)
	CityLabels.activeCount = CityLabels.activeCount + 1
	local idx = CityLabels.activeCount
	local badge = CityLabels.pool[idx]
	if badge == nil then
		badge = CreateFrame("Frame", nil, overlay)
		badge:EnableMouse(false)
		badge:SetSize(120, 24)
		badge.bg = badge:CreateTexture(nil, "BACKGROUND")
		badge.bg:SetAllPoints(badge)
		badge.bg:SetColorTexture(0, 0.4, 0.5, 0.35)
		badge.bg:Hide()
		badge.text = badge:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		badge.text:SetPoint("CENTER")
		badge.text:SetJustifyH("CENTER")
		badge.text:SetWordWrap(true)
		badge.text:SetShadowOffset(1, -1)
		badge.text:SetShadowColor(0, 0, 0, 0.95)
		badge.fontPath = badge.text:GetFont()
		badge:SetScript("OnMouseDown", CityLabels.OnLabelMouseDown)
		badge:SetScript("OnMouseUp", CityLabels.OnLabelMouseUp)
		CityLabels.pool[idx] = badge
	elseif badge:GetParent() ~= overlay then
		badge:SetParent(overlay)
	end

	return badge
end

function CityLabels.ApplyBadgeAlpha(badge, hovered)
	if badge.hovered == hovered then return end
	badge.hovered = hovered
	badge:SetAlpha(hovered and 0 or (badge.baseAlpha or 1))
end

function CityLabels.UpdateHover(force)
	local count = CityLabels.activeCount
	if count <= 0 or (MapUtils.IsDebug ~= nil and MapUtils:IsDebug()) then return end
	local cx, cy = GetCursorPosition()
	if not force and cx == CityLabels.hoverX and cy == CityLabels.hoverY then return end
	CityLabels.hoverX, CityLabels.hoverY = cx, cy
	local scroll = WorldMapFrame and WorldMapFrame.ScrollContainer
	local overMap = scroll ~= nil and scroll.IsMouseOver ~= nil and scroll:IsMouseOver()
	for i = 1, count do
		local badge = CityLabels.pool[i]
		if badge ~= nil then
			local hovered = overMap and badge.IsMouseOver ~= nil and badge:IsMouseOver(4, -4, -4, 4) == true
			CityLabels.ApplyBadgeAlpha(badge, hovered)
		end
	end
end

function CityLabels.OnHoverUpdate(_, elapsed)
	CityLabels.hoverElapsed = (CityLabels.hoverElapsed or 0) + (elapsed or 0)
	if CityLabels.hoverElapsed < 0.05 then return end
	CityLabels.hoverElapsed = 0
	CityLabels.UpdateHover(false)
end

function CityLabels.HideAll()
	for i = 1, CityLabels.activeCount do
		local badge = CityLabels.pool[i]
		if badge ~= nil then
			badge.dragging = false
			badge.hovered = false
			badge:SetScript("OnUpdate", nil)
			badge:Hide()
		end
	end

	CityLabels.activeCount = 0
	CityLabels.hoverX, CityLabels.hoverY = nil, nil
	if CityLabels.radiusRing ~= nil then CityLabels.radiusRing:Hide() end
	if CityLabels.overlay ~= nil then
		CityLabels.overlay:SetScript("OnUpdate", nil)
		CityLabels.overlay:Hide()
	end

	CityLabels.lastState = nil
	if CityLabels.panel ~= nil and (WorldMapFrame == nil or not WorldMapFrame:IsShown() or not (MapUtils.IsDebug ~= nil and MapUtils:IsDebug())) then CityLabels.panel:Hide() end
end

function CityLabels.BuildStateKey(states, scale, debugOn)
	local parts = {tostring(CityLabels.revision), tostring(debugOn), tostring(math.floor((scale or 1) * 100 + 0.5)), tostring(CityLabels.selectedCity or 0), tostring(CityLabels.selectedIndex or 0)}
	for _, s in ipairs(states) do
		tinsert(parts, format("%d:%d:%d:%d:%d:%d:%d", s.cityID, math.floor(s.left + 0.5), math.floor(s.top + 0.5), math.floor(s.width + 0.5), math.floor(s.height + 0.5), math.floor(s.alpha * 100 + 0.5), s.level or 0))
	end

	return table.concat(parts, "|")
end

function MapUtils:UpdateCityLabels(force)
	if WorldMapFrame == nil or not WorldMapFrame:IsShown() or WorldMapFrame.ScrollContainer == nil then
		CityLabels.HideAll()

		return
	end

	local modOn = MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("MAPWINDOW")
	local debugOn = MapUtils.IsDebug ~= nil and MapUtils:IsDebug() == true
	if not modOn and not debugOn then
		CityLabels.HideAll()

		return
	end

	local scroll = WorldMapFrame.ScrollContainer
	local child = scroll.Child
	local scale = MapUtils:GetCanvasScale(scroll)
	if child == nil or scale == nil or scale <= 0 then
		CityLabels.HideAll()

		return
	end

	local states = MapUtils.GetVisibleCityLabelStates ~= nil and MapUtils:GetVisibleCityLabelStates(debugOn) or nil
	if states == nil or #states == 0 then
		CityLabels.HideAll()
		if CityLabels.panel ~= nil then CityLabels.panel:Hide() end

		return
	end

	local stateKey = CityLabels.BuildStateKey(states, scale, debugOn)
	if not force and CityLabels.lastState == stateKey then return end
	CityLabels.lastState = stateKey

	local maxLevel = child:GetFrameLevel() + 20
	for _, s in ipairs(states) do
		if s.level ~= nil and s.level > maxLevel then maxLevel = s.level end
	end

	local overlay = CityLabels.EnsureOverlay(child, maxLevel)
	local prevCount = CityLabels.activeCount
	CityLabels.activeCount = 0
	local labelScale = 1 / scale
	local tr, tg, tb = CityLabels.textColor[1], CityLabels.textColor[2], CityLabels.textColor[3]
	local selectedRingState, selectedRingEntry = nil, nil
	local firstDebugCity = nil
	local overMap = not debugOn and scroll.IsMouseOver ~= nil and scroll:IsMouseOver()

	for _, s in ipairs(states) do
		local screenW = s.width * scale
		local sizeFade = debugOn and 1 or math.max(0, math.min(1, (screenW - CityLabels.minScreenW) / (CityLabels.fullScreenW - CityLabels.minScreenW)))
		local terrainFade = debugOn and 1 or math.max(0, math.min(1, (s.alpha - CityLabels.minTerrainAlpha) / (1 - CityLabels.minTerrainAlpha)))
		local alpha = debugOn and 1 or (terrainFade * sizeFade)
		local entries = alpha > 0.02 and CityLabels.GetEntries(s.cityID) or nil
		if entries ~= nil then
			if debugOn and firstDebugCity == nil then firstDebugCity = s.cityID end
			for idx, entry in ipairs(entries) do
				local badge = CityLabels.AcquireLabel(overlay)
				local display = CityLabels.GetDisplayName(entry)
				local fontSize = math.max(9, math.min(20, math.floor(screenW * 0.0155 * (entry.scale or 1) + 0.5)))
				local wrapW = math.max(60, math.floor(screenW * 0.17 + 0.5))
				if badge.fontSize ~= fontSize and badge.fontPath ~= nil then
					badge.text:SetFont(badge.fontPath, fontSize, "OUTLINE")
					badge.fontSize = fontSize
				end

				badge.text:SetWidth(wrapW)
				if badge.lastText ~= display then
					badge.text:SetText(display)
					badge.lastText = display
				end

				badge.text:SetTextColor(tr, tg, tb, 1)
				local tw = math.max(24, math.min(wrapW, (badge.text:GetStringWidth() or 0) + 10))
				local th = math.max(fontSize + 6, (badge.text:GetStringHeight() or fontSize) + 6)
				badge:SetSize(tw, th)
				badge:SetScale(labelScale)
				local px = s.left + entry.x * s.width
				local py = s.top + entry.y * s.height
				badge:ClearAllPoints()
				badge:SetPoint("CENTER", overlay, "TOPLEFT", px / labelScale, -py / labelScale)
				badge.baseAlpha = alpha
				local hovered = overMap and badge.IsMouseOver ~= nil and badge:IsMouseOver(4, -4, -4, 4) == true
				badge.hovered = hovered
				badge:SetAlpha(hovered and 0 or alpha)
				badge.cityID = s.cityID
				badge.entryIndex = idx
				badge.cityState = s
				if badge.mouseOn ~= debugOn then
					badge:EnableMouse(debugOn)
					badge.mouseOn = debugOn
				end

				if debugOn then
					local isSel = CityLabels.selectedCity == s.cityID and CityLabels.selectedIndex == idx
					if isSel then
						badge.bg:SetColorTexture(1, 0.72, 0.1, 0.45)
						selectedRingState, selectedRingEntry = s, entry
					else
						badge.bg:SetColorTexture(0, 0.45, 0.6, 0.30)
					end

					badge.bg:Show()
				else
					badge.bg:Hide()
				end

				badge:Show()
			end
		end
	end

	for i = CityLabels.activeCount + 1, prevCount do
		local badge = CityLabels.pool[i]
		if badge ~= nil then
			badge.dragging = false
			badge.hovered = false
			badge:SetScript("OnUpdate", nil)
			badge:Hide()
		end
	end

	if CityLabels.activeCount > 0 then
		overlay:Show()
		overlay:SetScript("OnUpdate", not debugOn and CityLabels.OnHoverUpdate or nil)
	else
		overlay:SetScript("OnUpdate", nil)
		overlay:Hide()
	end

	if debugOn and selectedRingState ~= nil and selectedRingEntry ~= nil then
		local ring = CityLabels.EnsureRadiusRing(overlay)
		local r = selectedRingEntry.r or 0.10
		local rx = (r / CityLabels.aspect) * selectedRingState.width
		local ry = r * selectedRingState.height
		local px = selectedRingState.left + selectedRingEntry.x * selectedRingState.width
		local py = selectedRingState.top + selectedRingEntry.y * selectedRingState.height
		ring:ClearAllPoints()
		ring:SetPoint("CENTER", overlay, "TOPLEFT", px, -py)
		ring:SetSize(rx * 2, ry * 2)
		ring:Show()
	elseif CityLabels.radiusRing ~= nil then
		CityLabels.radiusRing:Hide()
	end

	if debugOn and firstDebugCity ~= nil then
		CityLabels.UpdateDebugPanel(firstDebugCity)
	elseif CityLabels.panel ~= nil then
		CityLabels.panel:Hide()
	end
end

function CityLabels.Touch()
	CityLabels.revision = CityLabels.revision + 1
	CityLabels.lastState = nil
	MapUtils:UpdateCityLabels(true)
	if MapUtils.RefreshZoneInfo ~= nil then MapUtils:RefreshZoneInfo() end
end

function CityLabels.Select(cityID, index)
	local entries = CityLabels.GetEntries(cityID)
	if entries == nil or #entries == 0 then
		CityLabels.selectedCity = cityID
		CityLabels.selectedIndex = nil
	else
		CityLabels.selectedCity = cityID
		CityLabels.selectedIndex = math.max(1, math.min(#entries, index or 1))
	end

	CityLabels.Touch()
end

function CityLabels.Nudge(dx, dy)
	local cityID, idx = CityLabels.selectedCity, CityLabels.selectedIndex
	if cityID == nil or idx == nil then return end
	local list = CityLabels.EnsureEditable(cityID)
	local entry = list and list[idx]
	if entry == nil then return end
	local step = CityLabels.steps[CityLabels.stepIndex] or 0.01
	entry.x = CityLabels.Round3(entry.x + dx * step)
	entry.y = CityLabels.Round3(entry.y + dy * step)
	CityLabels.Touch()
end

function CityLabels.Export(cityID)
	local entries = CityLabels.GetEntries(cityID)
	if entries == nil then return "" end
	local lines = {}
	if MapUtils.GetDebugVersionHeader ~= nil then tinsert(lines, MapUtils:GetDebugVersionHeader()) end
	tinsert(lines, format("[%d] = {", cityID))
	for _, entry in ipairs(entries) do
		local parts = {format("name = %q", entry.name or "")}
		if entry.areaID ~= nil then tinsert(parts, format("areaID = %d", entry.areaID)) end
		tinsert(parts, format("x = %.3f", entry.x or 0.5))
		tinsert(parts, format("y = %.3f", entry.y or 0.5))
		tinsert(parts, format("r = %.3f", entry.r or 0.10))
		if entry.scale ~= nil and math.abs(entry.scale - 1) > 0.01 then tinsert(parts, format("scale = %.2f", entry.scale)) end
		if entry.harbor then tinsert(parts, "harbor = true") end
		if entry.minFlavor ~= nil then tinsert(parts, format("minFlavor = %d", entry.minFlavor)) end
		if entry.maxFlavor ~= nil then tinsert(parts, format("maxFlavor = %d", entry.maxFlavor)) end
		tinsert(lines, "\t{" .. table.concat(parts, ", ") .. "},")
	end

	tinsert(lines, "},")

	return table.concat(lines, "\n")
end

function CityLabels.CreateSmallButton(parent, label, w, h, onClick)
	local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	btn:SetSize(w, h)
	btn:SetText(label)
	btn:SetScript("OnClick", onClick)

	return btn
end

function CityLabels.CreateDebugPanel()
	if CityLabels.panel ~= nil then return CityLabels.panel end
	local panel = CreateFrame("Frame", "MapUtilsCityLabelDebugPanel", UIParent, "BackdropTemplate")
	panel:SetSize(232, 248)
	panel:SetFrameStrata("DIALOG")
	panel:SetMovable(true)
	panel:EnableMouse(true)
	panel:RegisterForDrag("LeftButton")
	panel:SetScript("OnDragStart", panel.StartMoving)
	panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
	if panel.SetBackdrop ~= nil then
		panel:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true,
			tileSize = 16,
			edgeSize = 12,
			insets = {left = 3, right = 3, top = 3, bottom = 3},
		})
	end

	if WorldMapFrame ~= nil then
		panel:SetPoint("BOTTOMLEFT", WorldMapFrame, "BOTTOMRIGHT", 8, 0)
	else
		panel:SetPoint("CENTER")
	end

	panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	panel.title:SetPoint("TOPLEFT", 10, -8)
	panel.title:SetText("City Labels Debug")

	panel.cityInfo = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	panel.cityInfo:SetPoint("TOPLEFT", 10, -24)

	panel.prevBtn = CityLabels.CreateSmallButton(panel, "<", 24, 20, function()
		local entries = CityLabels.GetEntries(CityLabels.selectedCity)
		if entries == nil or #entries == 0 then return end
		local nextIdx = (CityLabels.selectedIndex or 1) - 1
		if nextIdx < 1 then nextIdx = #entries end
		CityLabels.Select(CityLabels.selectedCity, nextIdx)
	end)
	panel.prevBtn:SetPoint("TOPLEFT", 10, -40)

	panel.nextBtn = CityLabels.CreateSmallButton(panel, ">", 24, 20, function()
		local entries = CityLabels.GetEntries(CityLabels.selectedCity)
		if entries == nil or #entries == 0 then return end
		local nextIdx = (CityLabels.selectedIndex or 0) + 1
		if nextIdx > #entries then nextIdx = 1 end
		CityLabels.Select(CityLabels.selectedCity, nextIdx)
	end)
	panel.nextBtn:SetPoint("LEFT", panel.prevBtn, "RIGHT", 4, 0)

	panel.indexText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	panel.indexText:SetPoint("LEFT", panel.nextBtn, "RIGHT", 8, 0)

	panel.nameBox = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
	panel.nameBox:SetSize(156, 20)
	panel.nameBox:SetAutoFocus(false)
	panel.nameBox:SetPoint("TOPLEFT", 14, -66)
	local function ApplyName()
		local list = CityLabels.EnsureEditable(CityLabels.selectedCity)
		local entry = list and list[CityLabels.selectedIndex]
		if entry == nil then return end
		local text = strtrim(panel.nameBox:GetText() or "")
		if text ~= "" and text ~= entry.name then
			entry.name = text
			entry.custom = true
			CityLabels.Touch()
		end

		panel.nameBox:ClearFocus()
	end
	panel.nameBox:SetScript("OnEnterPressed", ApplyName)
	panel.nameBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

	panel.applyNameBtn = CityLabels.CreateSmallButton(panel, "OK", 38, 20, ApplyName)
	panel.applyNameBtn:SetPoint("LEFT", panel.nameBox, "RIGHT", 6, 0)

	panel.posText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	panel.posText:SetPoint("TOPLEFT", 10, -92)

	panel.stepBtn = CityLabels.CreateSmallButton(panel, "0.01", 46, 20, function()
		CityLabels.stepIndex = (CityLabels.stepIndex % #CityLabels.steps) + 1
		CityLabels.Touch()
	end)
	panel.stepBtn:SetPoint("TOPRIGHT", -10, -88)

	panel.upBtn = CityLabels.CreateSmallButton(panel, "^", 26, 20, function() CityLabels.Nudge(0, -1) end)
	panel.upBtn:SetPoint("TOPLEFT", 38, -112)
	panel.leftBtn = CityLabels.CreateSmallButton(panel, "<", 26, 20, function() CityLabels.Nudge(-1, 0) end)
	panel.leftBtn:SetPoint("TOPLEFT", 10, -134)
	panel.downBtn = CityLabels.CreateSmallButton(panel, "v", 26, 20, function() CityLabels.Nudge(0, 1) end)
	panel.downBtn:SetPoint("TOPLEFT", 38, -134)
	panel.rightBtn = CityLabels.CreateSmallButton(panel, ">", 26, 20, function() CityLabels.Nudge(1, 0) end)
	panel.rightBtn:SetPoint("TOPLEFT", 66, -134)

	panel.radLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	panel.radLabel:SetPoint("TOPLEFT", 106, -116)
	panel.radMinus = CityLabels.CreateSmallButton(panel, "-", 24, 20, function()
		local list = CityLabels.EnsureEditable(CityLabels.selectedCity)
		local entry = list and list[CityLabels.selectedIndex]
		if entry == nil then return end
		entry.r = math.max(0.03, math.floor(((entry.r or 0.10) - 0.01) * 100 + 0.5) / 100)
		CityLabels.Touch()
	end)
	panel.radMinus:SetPoint("TOPLEFT", 168, -112)
	panel.radPlus = CityLabels.CreateSmallButton(panel, "+", 24, 20, function()
		local list = CityLabels.EnsureEditable(CityLabels.selectedCity)
		local entry = list and list[CityLabels.selectedIndex]
		if entry == nil then return end
		entry.r = math.min(0.35, math.floor(((entry.r or 0.10) + 0.01) * 100 + 0.5) / 100)
		CityLabels.Touch()
	end)
	panel.radPlus:SetPoint("LEFT", panel.radMinus, "RIGHT", 4, 0)

	panel.scaleLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	panel.scaleLabel:SetPoint("TOPLEFT", 106, -140)
	panel.scaleMinus = CityLabels.CreateSmallButton(panel, "-", 24, 20, function()
		local list = CityLabels.EnsureEditable(CityLabels.selectedCity)
		local entry = list and list[CityLabels.selectedIndex]
		if entry == nil then return end
		entry.scale = math.max(0.6, math.floor(((entry.scale or 1) - 0.1) * 10 + 0.5) / 10)
		CityLabels.Touch()
	end)
	panel.scaleMinus:SetPoint("TOPLEFT", 168, -136)
	panel.scalePlus = CityLabels.CreateSmallButton(panel, "+", 24, 20, function()
		local list = CityLabels.EnsureEditable(CityLabels.selectedCity)
		local entry = list and list[CityLabels.selectedIndex]
		if entry == nil then return end
		entry.scale = math.min(1.8, math.floor(((entry.scale or 1) + 0.1) * 10 + 0.5) / 10)
		CityLabels.Touch()
	end)
	panel.scalePlus:SetPoint("LEFT", panel.scaleMinus, "RIGHT", 4, 0)

	panel.addBtn = CityLabels.CreateSmallButton(panel, "Add", 50, 22, function()
		local cityID = CityLabels.selectedCity
		if cityID == nil then return end
		local list = CityLabels.EnsureEditable(cityID)
		tinsert(list, {name = "New District", x = 0.5, y = 0.5, r = 0.10, custom = true})
		CityLabels.Select(cityID, #list)
	end)
	panel.addBtn:SetPoint("TOPLEFT", 10, -172)

	panel.delBtn = CityLabels.CreateSmallButton(panel, "Del", 50, 22, function()
		local cityID, idx = CityLabels.selectedCity, CityLabels.selectedIndex
		if cityID == nil or idx == nil then return end
		local list = CityLabels.EnsureEditable(cityID)
		if list == nil or list[idx] == nil then return end
		tremove(list, idx)
		CityLabels.Select(cityID, math.min(idx, #list))
	end)
	panel.delBtn:SetPoint("LEFT", panel.addBtn, "RIGHT", 4, 0)

	panel.resetBtn = CityLabels.CreateSmallButton(panel, "Reset", 52, 22, function()
		local cityID = CityLabels.selectedCity
		if cityID == nil then return end
		local saved = CityLabels.GetSavedTable(false)
		if saved ~= nil then saved[cityID] = nil end
		CityLabels.cache[cityID] = nil
		CityLabels.Select(cityID, 1)
	end)
	panel.resetBtn:SetPoint("LEFT", panel.delBtn, "RIGHT", 4, 0)

	panel.exportBtn = CityLabels.CreateSmallButton(panel, "Export", 52, 22, function()
		local cityID = CityLabels.selectedCity
		if cityID == nil then return end
		local text = CityLabels.Export(cityID)
		if MapUtils.ShowCopyWindow ~= nil then
			MapUtils:ShowCopyWindow("City Labels " .. tostring(cityID), text)
		else
			MapUtils:INFO(text)
		end
	end)
	panel.exportBtn:SetPoint("LEFT", panel.resetBtn, "RIGHT", 4, 0)

	panel.hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	panel.hint:SetPoint("BOTTOMLEFT", 10, 10)
	panel.hint:SetWidth(212)
	panel.hint:SetJustifyH("LEFT")
	panel.hint:SetText("Left-drag labels on the map to move. Cyan circle = Zone Info hover area.")

	panel:Hide()
	CityLabels.panel = panel

	return panel
end

function CityLabels.UpdateDebugPanel(defaultCityID)
	local panel = CityLabels.CreateDebugPanel()
	local host = WorldMapFrame and WorldMapFrame:GetMapID()
	local cityID = CityLabels.defaults[host] ~= nil and host or CityLabels.selectedCity or defaultCityID
	if cityID == nil or (CityLabels.defaults[cityID] == nil and (CityLabels.GetSavedTable(false) or {})[cityID] == nil) then cityID = defaultCityID end
	local entries = CityLabels.GetEntries(cityID) or {}
	if CityLabels.selectedCity ~= cityID then
		CityLabels.selectedCity = cityID
		CityLabels.selectedIndex = #entries > 0 and 1 or nil
	elseif CityLabels.selectedIndex ~= nil and CityLabels.selectedIndex > #entries then
		CityLabels.selectedIndex = #entries > 0 and #entries or nil
	end

	local info = C_Map ~= nil and C_Map.GetMapInfo ~= nil and C_Map.GetMapInfo(cityID) or nil
	panel.cityInfo:SetText(format("%s (%d)", info and info.name or "City", cityID))
	panel.indexText:SetText(format("%d / %d", CityLabels.selectedIndex or 0, #entries))
	panel.stepBtn:SetText(tostring(CityLabels.steps[CityLabels.stepIndex]))
	local entry = CityLabels.selectedIndex and entries[CityLabels.selectedIndex] or nil
	if entry ~= nil then
		if not panel.nameBox:HasFocus() then panel.nameBox:SetText(entry.name or "") end
		panel.posText:SetText(format("x: %.3f   y: %.3f", entry.x or 0, entry.y or 0))
		panel.radLabel:SetText(format("r: %.2f", entry.r or 0.10))
		panel.scaleLabel:SetText(format("sz: %.1f", entry.scale or 1))
	else
		if not panel.nameBox:HasFocus() then panel.nameBox:SetText("") end
		panel.posText:SetText("x: -   y: -")
		panel.radLabel:SetText("r: -")
		panel.scaleLabel:SetText("sz: -")
	end

	panel:Show()
end

function MapUtils:RefreshCityLabels()
	CityLabels.Touch()
end

MapUtils.ProfileTable("CityLabels", CityLabels)
