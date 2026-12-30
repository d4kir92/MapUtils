local _, MapUtils = ...
local NavWidget = {
	["width"] = 276,
	["maxPreview"] = 3,
	["linePool"] = {},
	["previewRows"] = {},
}

MapUtils.NavWidget = NavWidget

local LEG_ICONS = {
	["flight"] = "Interface\\Icons\\Ability_Mount_Gryphon_01",
	["ship"] = "Interface\\Icons\\INV_Misc_Map_01",
	["zeppelin"] = "Interface\\Icons\\INV_Misc_EngGizmos_20",
	["tram"] = "Interface\\Icons\\INV_Misc_Gear_01",
	["portal"] = "Interface\\Icons\\Spell_Arcane_PortalStormWind",
	["crossing"] = "Interface\\Icons\\INV_Boots_05",
	["walk"] = "Interface\\Icons\\Ability_Tracking",
}

local LEG_COLORS = {
	["flight"] = {1, 0.82, 0.15, 0.9},
	["ship"] = {0.55, 0.65, 1, 0.9},
	["zeppelin"] = {0.75, 0.55, 1, 0.9},
	["tram"] = {0.65, 0.85, 0.95, 0.9},
	["portal"] = {0.85, 0.45, 1, 0.9},
	["crossing"] = {0.35, 0.92, 0.82, 0.9},
	["walk"] = {0.25, 0.85, 1, 0.9},
}

local function GetNavPalette()
	if MapUtils.GetUIPalette ~= nil then
		local design = MapUtils.GetDesign ~= nil and MapUtils:GetDesign() or nil
		local ok, pal = pcall(MapUtils.GetUIPalette, MapUtils, design)
		if ok and type(pal) == "table" then return pal end
	end

	return {
		["windowBg"] = {0.07, 0.08, 0.11, 0.94},
		["cardBg"] = {0.11, 0.12, 0.16, 0.92},
		["cardBorder"] = {0.28, 0.30, 0.38, 0.9},
		["accent"] = {0.82, 0.66, 0.25, 1},
		["text"] = {0.95, 0.95, 0.97, 1},
		["muted"] = {0.68, 0.70, 0.76, 1},
	}
end

local function SetColorTexture(tex, color)
	if tex == nil or color == nil then return end
	if tex.SetColorTexture ~= nil then
		tex:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
	else
		tex:SetTexture("Interface\\Buttons\\WHITE8X8")
		tex:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
	end
end

local function FormatLegAction(leg)
	if leg == nil then return "" end
	local kind = leg.kind
	local prefixKey = "LID_NAV_LEG_WALK"
	if kind == "flight" then
		prefixKey = "LID_NAV_LEG_FLIGHT"
	elseif kind == "ship" then
		prefixKey = "LID_NAV_LEG_SHIP"
	elseif kind == "zeppelin" then
		prefixKey = "LID_NAV_LEG_ZEPPELIN"
	elseif kind == "tram" then
		prefixKey = "LID_NAV_LEG_TRAM"
	elseif kind == "portal" then
		prefixKey = "LID_NAV_LEG_PORTAL"
	elseif kind == "crossing" then
		prefixKey = "LID_NAV_LEG_CROSSING"
	end

	local prefix = MapUtils:Trans(prefixKey)
	if prefix == prefixKey then prefix = kind or "" end

	return prefix .. ": " .. (leg.label or "")
end

function NavWidget:IsEnabled()
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("NAVIGATION") then return false end

	return MapUtils:GetConfig("NAVENABLED", false) == true
end

function NavWidget:IsMapOverlayEnabled()
	return self:IsEnabled() and MapUtils:GetConfig("NAVMAPROUTE", true) == true
end

function NavWidget:SyncOptions()
	if MapUtils.NavSetOption == nil or not self:IsEnabled() then return end
	local state = MapUtils.NavGetState ~= nil and MapUtils:NavGetState() or nil
	if state ~= nil and state.owner ~= nil and state.owner ~= "MapUtils" then return end
	MapUtils:NavSetOption("highlightTaxi", MapUtils:GetConfig("NAVHIGHLIGHTTAXI", true) == true)
	MapUtils:NavSetOption("autoFly", MapUtils:GetConfig("NAVAUTOFLY", false) == true)
end

function NavWidget:SavePosition()
	if self.frame == nil then return end
	local point, _, relPoint, x, y = self.frame:GetPoint()
	if point == nil then return end
	MAUTTAB = MAUTTAB or {}
	MAUTTAB["NAVPOS"] = {point, relPoint or point, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5)}
end

function NavWidget:RestorePosition()
	if self.frame == nil then return end
	self.frame:ClearAllPoints()
	local saved = type(MAUTTAB) == "table" and MAUTTAB["NAVPOS"] or nil
	if type(saved) == "table" and saved[1] ~= nil then
		self.frame:SetPoint(saved[1], UIParent, saved[2] or saved[1], saved[3] or 0, saved[4] or 0)
	else
		self.frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -24, -220)
	end
end

local function CreateActionButton(parent, text, width, onClick, tooltipKey)
	local btn = CreateFrame("Button", nil, parent)
	btn:SetSize(width, 18)
	local bg = btn:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(btn)
	btn.bg = bg
	local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
	fs:SetText(text)
	btn.label = fs
	btn:SetScript("OnClick", onClick)
	btn:SetScript("OnEnter", function(self)
		SetColorTexture(self.bg, {0.30, 0.34, 0.44, 0.9})
		if tooltipKey ~= nil and GameTooltip ~= nil then
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(MapUtils:Trans(tooltipKey), 1, 1, 1)
			GameTooltip:Show()
		end
	end)

	btn:SetScript("OnLeave", function(self)
		SetColorTexture(self.bg, {0.18, 0.20, 0.27, 0.85})
		if GameTooltip ~= nil then GameTooltip:Hide() end
	end)

	SetColorTexture(bg, {0.18, 0.20, 0.27, 0.85})

	return btn
end

function NavWidget:ApplyTheme()
	if self.frame == nil then return end
	local p = GetNavPalette()
	SetColorTexture(self.frame.bg, p.windowBg)
	SetColorTexture(self.frame.borderTop, p.cardBorder)
	SetColorTexture(self.frame.borderBottom, p.cardBorder)
	SetColorTexture(self.frame.borderLeft, p.cardBorder)
	SetColorTexture(self.frame.borderRight, p.cardBorder)
	SetColorTexture(self.frame.activeCardBg, p.cardBg)
	if self.frame.title ~= nil then self.frame.title:SetTextColor(p.accent[1], p.accent[2], p.accent[3]) end
	if self.frame.eta ~= nil then self.frame.eta:SetTextColor(p.muted[1], p.muted[2], p.muted[3]) end
	if self.frame.activeText ~= nil then self.frame.activeText:SetTextColor(p.text[1], p.text[2], p.text[3]) end
	for _, row in ipairs(self.previewRows) do
		row.text:SetTextColor(p.muted[1], p.muted[2], p.muted[3])
	end
end

function NavWidget:EnsureFrame()
	if self.frame ~= nil or CreateFrame == nil then return self.frame end
	local f = CreateFrame("Frame", "MapUtilsNavWidget", UIParent)
	f:SetSize(self.width, 96)
	f:SetFrameStrata("MEDIUM")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(frame)
		if InCombatLockdown ~= nil and InCombatLockdown() then return end
		frame:StartMoving()
	end)

	f:SetScript("OnDragStop", function(frame)
		frame:StopMovingOrSizing()
		NavWidget:SavePosition()
	end)

	f.bg = f:CreateTexture(nil, "BACKGROUND")
	f.bg:SetAllPoints(f)
	f.borderTop = f:CreateTexture(nil, "BORDER")
	f.borderTop:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.borderTop:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	f.borderTop:SetHeight(1)
	f.borderBottom = f:CreateTexture(nil, "BORDER")
	f.borderBottom:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.borderBottom:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	f.borderBottom:SetHeight(1)
	f.borderLeft = f:CreateTexture(nil, "BORDER")
	f.borderLeft:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.borderLeft:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.borderLeft:SetWidth(1)
	f.borderRight = f:CreateTexture(nil, "BORDER")
	f.borderRight:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	f.borderRight:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	f.borderRight:SetWidth(1)

	f.closeBtn = CreateActionButton(f, "X", 18, function()
		MapUtils:NavStop()
	end, "LID_NAV_STOP")

	f.closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)

	f.skipBtn = CreateActionButton(f, ">>", 22, function()
		MapUtils:NavSkipLeg()
	end, "LID_NAV_SKIP")

	f.skipBtn:SetPoint("RIGHT", f.closeBtn, "LEFT", -3, 0)

	f.recalcBtn = CreateActionButton(f, "R", 18, function()
		MapUtils:NavRecalculate()
	end, "LID_NAV_RECALC")

	f.recalcBtn:SetPoint("RIGHT", f.skipBtn, "LEFT", -3, 0)

	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -7)
	f.title:SetPoint("RIGHT", f.recalcBtn, "LEFT", -6, 0)
	f.title:SetJustifyH("LEFT")
	f.title:SetWordWrap(false)

	f.eta = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.eta:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -2)
	f.eta:SetJustifyH("LEFT")

	local card = CreateFrame("Frame", nil, f)
	card:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -38)
	card:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -38)
	card:SetHeight(30)
	f.activeCard = card
	f.activeCardBg = card:CreateTexture(nil, "BACKGROUND")
	f.activeCardBg:SetAllPoints(card)
	f.activeIcon = card:CreateTexture(nil, "ARTWORK")
	f.activeIcon:SetSize(20, 20)
	f.activeIcon:SetPoint("LEFT", card, "LEFT", 5, 0)
	f.activeIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.activeText = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.activeText:SetPoint("LEFT", f.activeIcon, "RIGHT", 6, 0)
	f.activeText:SetPoint("RIGHT", card, "RIGHT", -5, 0)
	f.activeText:SetJustifyH("LEFT")
	f.activeText:SetWordWrap(true)

	self.previewRows = {}
	for i = 1, self.maxPreview do
		local row = {}
		local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetPoint("TOPLEFT", card, "BOTTOMLEFT", 4, -4 - (i - 1) * 15)
		fs:SetPoint("TOPRIGHT", card, "BOTTOMRIGHT", -4, -4 - (i - 1) * 15)
		fs:SetJustifyH("LEFT")
		fs:SetWordWrap(false)
		fs:Hide()
		row.text = fs
		self.previewRows[i] = row
	end

	f.hintBar = CreateFrame("Frame", nil, f)
	f.hintBar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 6, 6)
	f.hintBar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
	f.hintBar:SetHeight(24)
	f.hintBg = f.hintBar:CreateTexture(nil, "BACKGROUND")
	f.hintBg:SetAllPoints(f.hintBar)
	SetColorTexture(f.hintBg, {0.32, 0.22, 0.05, 0.85})
	f.hintText = f.hintBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.hintText:SetPoint("LEFT", f.hintBar, "LEFT", 6, 0)
	f.hintText:SetPoint("RIGHT", f.hintBar, "RIGHT", -6, 0)
	f.hintText:SetJustifyH("LEFT")
	f.hintText:SetTextColor(1, 0.84, 0.35)
	f.hintText:SetWordWrap(true)
	f.hintBar:Hide()

	self.frame = f
	self:RestorePosition()
	self:ApplyTheme()
	f:Hide()

	return f
end

function NavWidget:RefreshUI()
	local state = MapUtils.NavGetState ~= nil and MapUtils:NavGetState() or nil
	if state == nil or not self:IsEnabled() or state.owner == "AzerothCompendium" then
		if self.frame ~= nil then self.frame:Hide() end
		self:UpdateMapOverlay()

		return
	end

	local f = self:EnsureFrame()
	if f == nil then return end
	local legs = state.legs or {}
	local idx = state.legIndex or 1
	local curLeg = legs[idx]
	if curLeg == nil then
		f:Hide()
		self:UpdateMapOverlay()

		return
	end

	f.title:SetText(state.title or MapUtils:Trans("LID_NAV_TITLE"))
	local remEta = 0
	for i = idx, #legs do
		remEta = remEta + (legs[i].eta or 0)
	end

	f.eta:SetText(format("%d/%d  •  ~%s", idx, #legs, MapUtils:NavFormatEta(remEta)))
	f.activeIcon:SetTexture(LEG_ICONS[curLeg.kind] or LEG_ICONS.walk)
	f.activeText:SetText(FormatLegAction(curLeg))

	local shownPreview = 0
	for i = 1, self.maxPreview do
		local nextLeg = legs[idx + i]
		local row = self.previewRows[i]
		if nextLeg ~= nil then
			shownPreview = shownPreview + 1
			row.text:SetText(format("%d. %s", idx + i, FormatLegAction(nextLeg)))
			row.text:Show()
		else
			row.text:Hide()
		end
	end

	local height = 74 + shownPreview * 15
	if state.needsFlightScan == true then
		f.hintText:SetText(MapUtils:Trans("LID_NAV_FLIGHTSCANHINT"))
		f.hintBar:Show()
		height = height + 30
	else
		f.hintBar:Hide()
	end

	f:SetHeight(height)
	f:Show()
	self:UpdateMapOverlay()
end

function NavWidget:EnsureMapOverlay()
	if self.overlay ~= nil then return self.overlay end
	if WorldMapFrame == nil or WorldMapFrame.GetCanvas == nil or CreateFrame == nil then return nil end
	local canvas = WorldMapFrame:GetCanvas()
	if canvas == nil then return nil end
	local ov = CreateFrame("Frame", nil, canvas)
	ov:SetAllPoints(canvas)
	ov:SetFrameLevel((canvas:GetFrameLevel() or 10) + 180)
	ov:EnableMouse(false)
	ov.goalPin = CreateFrame("Frame", nil, ov)
	ov.goalPin:SetSize(22, 22)
	ov.goalPin:EnableMouse(false)
	ov.goalPin.ring = ov.goalPin:CreateTexture(nil, "OVERLAY")
	ov.goalPin.ring:SetAllPoints(ov.goalPin)
	ov.goalPin.ring:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	ov.goalPin.ring:SetVertexColor(0.25, 1, 0.45, 0.95)
	ov.goalPin.ring:SetBlendMode("ADD")
	ov.goalPin.icon = ov.goalPin:CreateTexture(nil, "ARTWORK")
	ov.goalPin.icon:SetSize(14, 14)
	ov.goalPin.icon:SetPoint("CENTER", ov.goalPin, "CENTER", 0, 0)
	ov.goalPin.icon:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
	ov.goalPin.icon:SetVertexColor(0.3, 1, 0.5, 1)
	ov.goalPin:Hide()
	if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(ov) end
	local elapsed = 0
	ov:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + (dt or 0)
		if elapsed < 0.15 then return end
		elapsed = 0
		NavWidget:CheckOverlayDirty()
	end)

	self.overlay = ov

	return ov
end

function NavWidget:GetTrueCanvasScale()
	local scale = nil
	if MapUtils.GetCanvasScale ~= nil and WorldMapFrame ~= nil and WorldMapFrame.ScrollContainer ~= nil then
		local ok, s = pcall(MapUtils.GetCanvasScale, MapUtils, WorldMapFrame.ScrollContainer)
		if ok and type(s) == "number" and s > 0 then scale = s end
	end

	if scale == nil and self.overlay ~= nil and WorldMapFrame ~= nil and self.overlay.GetEffectiveScale ~= nil and WorldMapFrame.GetEffectiveScale ~= nil then
		local okO, os = pcall(self.overlay.GetEffectiveScale, self.overlay)
		local okM, ms = pcall(WorldMapFrame.GetEffectiveScale, WorldMapFrame)
		if okO and okM and type(os) == "number" and type(ms) == "number" and ms > 0 and os > 0 then
			scale = os / ms
		end
	end

	if scale == nil and WorldMapFrame ~= nil and WorldMapFrame.GetCanvasScale ~= nil then
		scale = WorldMapFrame:GetCanvasScale()
	end

	return math.max(scale or 1, 0.25)
end

function NavWidget:CheckOverlayDirty()
	if not self:IsMapOverlayEnabled() or WorldMapFrame == nil or not WorldMapFrame:IsShown() then return end
	if MapUtils.NavGetState == nil or MapUtils:NavGetState() == nil then return end
	local scale = self:GetTrueCanvasScale()
	local cid, wx, wy = nil, nil, nil
	if MapUtils.NavGetPlayerCoords ~= nil then cid, wx, wy = MapUtils:NavGetPlayerCoords() end
	local moved = false
	if cid ~= self.lastOverlayCid or wx == nil or self.lastOverlayWx == nil then
		moved = wx ~= self.lastOverlayWx or wy ~= self.lastOverlayWy
	else
		local dx = wx - self.lastOverlayWx
		local dy = wy - self.lastOverlayWy
		moved = (dx * dx + dy * dy) >= 2.25
	end

	local zoomChanged = self.lastOverlayScale == nil or math.abs(scale - self.lastOverlayScale) > 0.015
	if moved or zoomChanged then self:UpdateMapOverlay() end
end

function NavWidget:AcquireLine(ov, index)
	local line = self.linePool[index]
	if line == nil and ov.CreateLine ~= nil then
		line = ov:CreateLine(nil, "OVERLAY")
		self.linePool[index] = line
	end

	return line
end

function NavWidget:UpdateMapOverlay()
	if self.overlay == nil and (not self:IsMapOverlayEnabled() or MapUtils.NavGetState == nil or MapUtils:NavGetState() == nil) then return end
	local ov = self:EnsureMapOverlay()
	if ov == nil then return end
	for _, line in ipairs(self.linePool) do
		line:Hide()
	end

	if not self:IsMapOverlayEnabled() or WorldMapFrame == nil or not WorldMapFrame:IsShown() then
		ov:Hide()

		return
	end

	local mapID = WorldMapFrame:GetMapID()
	local segments = mapID ~= nil and MapUtils.NavGetMapSegments ~= nil and MapUtils:NavGetMapSegments(mapID) or nil
	if segments == nil or #segments == 0 then
		ov:Hide()

		return
	end

	local w = ov:GetWidth() or 0
	local h = ov:GetHeight() or 0
	if w <= 0 or h <= 0 then
		ov:Hide()

		return
	end

	local scale = self:GetTrueCanvasScale()
	local thickness = math.max(0.12, 2.8 / scale)
	local cid, pwx, pwy = nil, nil, nil
	if MapUtils.NavGetPlayerCoords ~= nil then cid, pwx, pwy = MapUtils:NavGetPlayerCoords() end
	self.lastOverlayScale = scale
	self.lastOverlayCid = cid
	self.lastOverlayWx = pwx
	self.lastOverlayWy = pwy
	local drawn = 0
	for _, seg in ipairs(segments) do
		drawn = drawn + 1
		local line = self:AcquireLine(ov, drawn)
		if line ~= nil then
			local col = LEG_COLORS[seg.kind] or LEG_COLORS.walk
			line:SetColorTexture(col[1], col[2], col[3], seg.active and col[4] or (col[4] * 0.55))
			line:SetThickness(seg.active and thickness or (thickness * 0.75))
			line:SetStartPoint("TOPLEFT", ov, seg.x1 * w, -seg.y1 * h)
			line:SetEndPoint("TOPLEFT", ov, seg.x2 * w, -seg.y2 * h)
			line:Show()
		end
	end

	ov:SetShown(drawn > 0)
	if ov.goalPin ~= nil then
		local state = MapUtils.NavGetState ~= nil and MapUtils:NavGetState() or nil
		local target = state ~= nil and state.target or nil
		local gx, gy = nil, nil
		if target ~= nil and target.continentID ~= nil and target.wx ~= nil and target.wy ~= nil and MapUtils.NavWorldToMap ~= nil then
			gx, gy = MapUtils:NavWorldToMap(target.continentID, target.wx, target.wy, mapID)
		end

		if drawn > 0 and gx ~= nil and gy ~= nil and gx >= 0 and gx <= 1 and gy >= 0 and gy <= 1 then
			local invScale = 1 / scale
			ov.goalPin:SetScale(invScale)
			ov.goalPin:ClearAllPoints()
			ov.goalPin:SetPoint("CENTER", ov, "TOPLEFT", gx * w / invScale, -gy * h / invScale)
			ov.goalPin:Show()
		else
			ov.goalPin:Hide()
		end
	end
end

function MapUtils:StartNavRoute(mapID, x, y, label)
	if not NavWidget:IsEnabled() or MapUtils.NavStart == nil then return false end
	if mapID == nil or x == nil or y == nil then return false end
	NavWidget:SyncOptions()

	return MapUtils:NavStart({
		["mapID"] = mapID,
		["x"] = x,
		["y"] = y,
		["label"] = label,
	}, {
		["owner"] = "MapUtils",
		["title"] = label,
	})
end

function MapUtils:StopNavRoute()
	if MapUtils.NavStop == nil then return end
	local st = MapUtils.NavGetState ~= nil and MapUtils:NavGetState() or nil
	if st ~= nil and st.owner == "MapUtils" then MapUtils:NavStop() end
end

function MapUtils:RefreshNavWidget()
	if not NavWidget:IsEnabled() then MapUtils:StopNavRoute() end
	NavWidget:SyncOptions()
	NavWidget:ApplyTheme()
	NavWidget:RefreshUI()
end

function NavWidget:Init()
	if self.initialized then return end
	self.initialized = true
	if MapUtils.NavRegisterDB ~= nil then
		MapUtils:NavRegisterDB(function()
			MAUTTABPC = MAUTTABPC or {}

			return MAUTTABPC
		end)
	end

	if MapUtils.NavRegisterCallback ~= nil then
		MapUtils:NavRegisterCallback(function()
			NavWidget:RefreshUI()
		end)
	end

	if WorldMapFrame ~= nil and hooksecurefunc ~= nil then
		if WorldMapFrame.SetMapID ~= nil then
			hooksecurefunc(WorldMapFrame, "SetMapID", function()
				NavWidget:UpdateMapOverlay()
			end)
		end

		WorldMapFrame:HookScript("OnShow", function()
			NavWidget:UpdateMapOverlay()
		end)

		WorldMapFrame:HookScript("OnHide", function()
			if NavWidget.overlay ~= nil then NavWidget.overlay:Hide() end
		end)
	end

	self:SyncOptions()
end

local initFrame = CreateFrame ~= nil and CreateFrame("Frame") or nil
if initFrame ~= nil then
	initFrame:RegisterEvent("PLAYER_LOGIN")
	initFrame:SetScript("OnEvent", function(self)
		self:UnregisterEvent("PLAYER_LOGIN")
		NavWidget:Init()
	end)
end
