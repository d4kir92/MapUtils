local _, MapUtils = ...
local WATCH_INTERVAL = 0.05
local MAX_ZOOM = 8
local ARROW_SIZE = 24
local IM = {
	["plan"] = nil,
	["planOverlay"] = nil,
	["btn"] = nil,
	["btnOverlay"] = nil,
	["arrow"] = nil,
	["groupLayer"] = nil,
	["arrowPx"] = nil,
	["arrowPy"] = nil,
	["arrowRot"] = nil,
	["cachedOverlay"] = nil,
	["btnOn"] = nil,
	["tiles"] = {},
	["builtInst"] = nil,
	["activeInst"] = nil,
	["activeFloor"] = nil,
	["activeKey"] = nil,
	["zoom"] = 1,
	["panX"] = 0,
	["panY"] = 0,
	["baseW"] = 0,
	["baseH"] = 0,
	["lastW"] = 0,
	["lastH"] = 0,
	["drag"] = nil,
	["watchFrame"] = nil,
}

local function IsSecret(v)
	return issecretvalue ~= nil and issecretvalue(v) == true
end

local function GetMapData(instID)
	local store = MapUtils.INSTANCEMINIMAP
	if store == nil or store.maps == nil or instID == nil then return nil end
	return store.maps[instID]
end

local function GetViewInstID(instID)
	local mapData = GetMapData(instID)
	return (mapData ~= nil and mapData.inst) or instID
end

local function IsMinimapViewOn(instID)
	local key = GetViewInstID(instID)
	if key == nil or MAUTTAB == nil then return false end
	local views = MAUTTAB["INSTANCEMINIMAPVIEWS"]
	return type(views) == "table" and views[key] == true
end

local function SetMinimapViewOn(instID, enabled)
	local key = GetViewInstID(instID)
	if key == nil then return end
	MAUTTAB = MAUTTAB or {}
	local views = MAUTTAB["INSTANCEMINIMAPVIEWS"]
	if type(views) ~= "table" then
		views = {}
		MAUTTAB["INSTANCEMINIMAPVIEWS"] = views
	end
	if enabled == true then
		views[key] = true
	else
		views[key] = nil
	end
end

local Refresh
local function ExtractArtKey(tex)
	if IsSecret(tex) or type(tex) ~= "string" then return nil end
	if strfind(tex, "[\\/]") == nil then return nil end
	local stem = strmatch(tex, "([^\\/]+)$")
	if stem == nil or stem == "" then return nil end
	stem = gsub(stem, "%.[^%.]+$", "")
	return stem
end

local function GetOverlayArtKey(artTex)
	if artTex == nil then return nil end
	local key = ExtractArtKey(artTex._muTexPath)
	if key ~= nil then return key end
	if artTex.GetTextureFilePath ~= nil then
		key = ExtractArtKey(artTex:GetTextureFilePath())
		if key ~= nil then return key end
	end
	key = ExtractArtKey(artTex:GetTexture())
	if key ~= nil then return key end
	if type(MapUtils.activeInstanceArtKey) == "string" and MapUtils.activeInstanceArtKey ~= "" then
		return MapUtils.activeInstanceArtKey
	end
	return nil
end

local function HookArtTexture(artTex)
	if artTex == nil or artTex._muHooked then return end
	artTex._muHooked = true
	hooksecurefunc(artTex, "SetTexture", function(self, tex)
		self._muTexPath = type(tex) == "string" and tex or nil
		if Refresh ~= nil then Refresh() end
	end)
end

local function MatchOverlayData(artKey)
	local store = MapUtils.INSTANCEMINIMAP
	if store == nil or store.maps == nil or store.art == nil or artKey == nil then return nil, nil end
	local ref = store.art[artKey] or store.art[strlower(artKey)]
	if ref == nil then return nil, nil end
	local mapData = store.maps[ref[1]]
	if mapData == nil then return nil, nil end
	return ref[1], ref[2] or 0
end

local function HookOverlay(child)
	if child == nil then return end
	HookArtTexture(child.art)
	if not child._muShowHooked then
		child._muShowHooked = true
		child:HookScript("OnShow", function()
			if Refresh ~= nil then Refresh() end
		end)
	end
end

local function FindRawOverlay()
	if WorldMapFrame == nil or not WorldMapFrame:IsShown() then return nil, nil end
	local cached = IM.cachedOverlay
	if cached ~= nil then
		if (cached.IsForbidden == nil or not cached:IsForbidden()) and cached.art ~= nil and cached:IsShown() then
			local artKey = GetOverlayArtKey(cached.art)
			if artKey ~= nil then return cached, artKey end
		end

		return nil, nil
	end

	local container = WorldMapFrame.ScrollContainer
	if container == nil then return nil, nil end
	local children = {container:GetChildren()}
	for i = 1, #children do
		local child = children[i]
		if child ~= nil and (child.IsForbidden == nil or not child:IsForbidden()) and child.art ~= nil and child.bg ~= nil and child.credit ~= nil then
			HookOverlay(child)
			IM.cachedOverlay = child
			if child:IsShown() then
				local artKey = GetOverlayArtKey(child.art)
				if artKey ~= nil then return child, artKey end
			end
		end
	end

	return nil, nil
end

local function EnsurePlanArrow(plan)
	local arrowLevel = IM.planOverlay ~= nil and (IM.planOverlay:GetFrameLevel() + 260) or (plan.canvas:GetFrameLevel() + 250)
	local a = IM.arrow
	if a == nil then
		if MapUtils.CreateInstancePosArrow ~= nil then
			a = MapUtils:CreateInstancePosArrow(plan, arrowLevel, ARROW_SIZE)
		else
			a = CreateFrame("Frame", nil, plan)
			a:SetSize(ARROW_SIZE, ARROW_SIZE)
			a:EnableMouse(false)
			a:SetFrameLevel(arrowLevel)
			local tex = a:CreateTexture(nil, "OVERLAY")
			tex:SetAllPoints(a)
			tex:SetTexture("Interface\\Minimap\\MinimapArrow")
			a.tex = tex
			a:Hide()
		end
		IM.arrow = a
	else
		a:SetFrameLevel(arrowLevel)
	end
	return a
end

local function BuildPinProjector(artKey, mapData)
	if artKey == nil or mapData == nil or mapData.w == nil or mapData.h == nil or mapData.w <= 0 or mapData.h <= 0 then
		return nil
	end
	local hasAffine = type(mapData.affine) == "table"
	if not hasAffine and (mapData.wx == nil or mapData.wy == nil or mapData.ps == nil) then
		return nil
	end
	local artTable = MapUtils.INSTANCEPOS ~= nil and MapUtils.INSTANCEPOS.art or nil
	if artTable == nil then return nil end
	local bounds = artTable[artKey] or artTable[strlower(artKey)]
	if bounds == nil then return nil end
	if bounds[3] - bounds[2] <= 0 or bounds[5] - bounds[4] <= 0 or MapUtils.InstanceArtWorld == nil then return nil end
	if hasAffine then
		local m = mapData.affine
		return function(u, v)
			if u == nil or v == nil then return nil, nil end
			local wx, wy = MapUtils:InstanceArtWorld(bounds, u, v)
			return m[1] * wx + m[2] * wy + m[3], m[4] * wx + m[5] * wy + m[6]
		end
	end
	return function(u, v)
		if u == nil or v == nil then return nil, nil end
		local wx, wy = MapUtils:InstanceArtWorld(bounds, u, v)
		return (mapData.wy - wy) * mapData.ps / mapData.w, (mapData.wx - wx) * mapData.ps / mapData.h
	end
end

local function EnsurePlanGroupLayer(plan)
	local groupLevel = (IM.planOverlay ~= nil and (IM.planOverlay:GetFrameLevel() + 260) or (plan.canvas:GetFrameLevel() + 250)) - 1
	local layer = IM.groupLayer
	if layer == nil then
		if MapUtils.CreateInstanceGroupLayer ~= nil then
			layer = MapUtils:CreateInstanceGroupLayer(plan, groupLevel, ARROW_SIZE)
			IM.groupLayer = layer
		end
	else
		layer.level = groupLevel
	end
	return layer
end

local function HidePlanArrow()
	if MapUtils.HideInstancePosArrow ~= nil then
		MapUtils:HideInstancePosArrow(IM.arrow, "MapUtils_Minimap")
	elseif IM.arrow ~= nil then
		IM.arrow:Hide()
	end
	if MapUtils.HideInstanceGroupPins ~= nil then
		MapUtils:HideInstanceGroupPins(IM.groupLayer)
	end
	IM.arrowPx = nil
	IM.arrowPy = nil
	IM.arrowRot = nil
	IM.dotMap = nil
	IM.dotInst = nil
end

local function PlacePlanArrow(mapData)
	if IM.plan == nil or mapData == nil or IM.baseW <= 0 then return end
	local tileScale = (IM.baseW * IM.zoom) / mapData.w
	if IM.arrow ~= nil and IM.arrowPx ~= nil then
		IM.arrow:ClearAllPoints()
		IM.arrow:SetPoint("CENTER", IM.plan.canvas, "TOPLEFT", IM.arrowPx * tileScale, -IM.arrowPy * tileScale)
	end
	if IM.groupLayer ~= nil and MapUtils.LayoutInstanceGroupPlanPins ~= nil then
		MapUtils:LayoutInstanceGroupPlanPins(IM.groupLayer, IM.plan.canvas, tileScale)
	end
end

local function GetCursorOffset()
	if IM.plan == nil then return nil end
	local scale = IM.plan:GetEffectiveScale()
	local cx, cy = IM.plan:GetCenter()
	if scale == nil or scale <= 0 or cx == nil then return nil end
	local mx, my = GetCursorPosition()
	return mx / scale - cx, my / scale - cy
end

local function HasFloorBit(mask, floorIdx)
	if floorIdx == nil or floorIdx <= 0 then return true end
	if mask == nil or mask <= 0 then return false end
	local bitVal = 2 ^ (floorIdx - 1)
	return math.floor(mask / bitVal) % 2 == 1
end

local function ApplyFloorStyling(floorIdx)
	local plan = IM.plan
	if plan == nil then return end
	local showAll = floorIdx == nil or floorIdx <= 0
	for i = 1, #IM.tiles do
		local t = IM.tiles[i]
		local tex = plan.textures[i]
		if tex ~= nil then
			local active = showAll or HasFloorBit(t[6], floorIdx)
			if active then
				tex:SetDrawLayer("ARTWORK", 2)
				tex:SetVertexColor(1, 1, 1, 1)
				tex:SetAlpha(1)
			else
				tex:SetDrawLayer("ARTWORK", 0)
				tex:SetVertexColor(0.6, 0.65, 0.78, 1)
				tex:SetAlpha(0.18)
			end
		end
	end
end

local function ApplyView(mapData)
	local plan = IM.plan
	if plan == nil or mapData == nil or IM.baseW <= 0 or IM.baseH <= 0 then return end
	local cw = IM.baseW * IM.zoom
	local ch = IM.baseH * IM.zoom
	local pw = plan:GetWidth() or 0
	local ph = plan:GetHeight() or 0
	local maxX = math.max(0, (cw - pw) * 0.5)
	local maxY = math.max(0, (ch - ph) * 0.5)
	IM.panX = math.min(maxX, math.max(-maxX, IM.panX))
	IM.panY = math.min(maxY, math.max(-maxY, IM.panY))
	local prevW = plan.canvas:GetWidth() or 0
	local prevH = plan.canvas:GetHeight() or 0
	plan.canvas:SetSize(cw, ch)
	plan.canvas:ClearAllPoints()
	plan.canvas:SetPoint("CENTER", plan, "CENTER", IM.panX, IM.panY)
	local tileScale = cw / mapData.w
	local isAdt = mapData.kind == "adt" or mapData.kind == "adt180"
	for i = 1, #IM.tiles do
		local t = IM.tiles[i]
		local tex = plan.textures[i]
		if tex ~= nil then
			if isAdt then
				tex:SetSize(t[4] * tileScale, t[5] * tileScale)
			else
				tex:SetSize(t[5] * tileScale, t[4] * tileScale)
			end
			tex:ClearAllPoints()
			tex:SetPoint("TOPLEFT", plan.canvas, "TOPLEFT", t[2] * tileScale, -t[3] * tileScale)
		end
	end
	PlacePlanArrow(mapData)
	if IM.planOverlay ~= nil and IM.planOverlay._muPlanShown == true and IM.planOverlay.SyncMinimapPins ~= nil and (math.abs(cw - prevW) > 0.1 or math.abs(ch - prevH) > 0.1) then
		IM.planOverlay.SyncMinimapPins()
	end
end

local function FitFloorView(overlay, mapData, floorIdx)
	local ow = overlay:GetWidth() or 0
	local oh = overlay:GetHeight() or 0
	if ow <= 0 or oh <= 0 or IM.baseW <= 0 or IM.baseH <= 0 then return end
	local box = floorIdx ~= nil and floorIdx > 0 and mapData.floors ~= nil and mapData.floors[floorIdx] or nil
	if box == nil then
		IM.zoom = 1
		IM.panX = 0
		IM.panY = 0
		ApplyView(mapData)
		return
	end
	local bw = math.max(64, (box[3] - box[1]) * 1.15)
	local bh = math.max(64, (box[4] - box[2]) * 1.15)
	local baseScale = IM.baseW / mapData.w
	local zx = ow / (bw * baseScale)
	local zy = oh / (bh * baseScale)
	IM.zoom = math.min(MAX_ZOOM, math.max(1, math.min(zx, zy)))
	local tileScale = (IM.baseW * IM.zoom) / mapData.w
	local cx = (box[1] + box[3]) * 0.5
	local cy = (box[2] + box[4]) * 0.5
	IM.panX = -(cx - mapData.w * 0.5) * tileScale
	IM.panY = -(mapData.h * 0.5 - cy) * tileScale
	ApplyView(mapData)
end

local function LayoutPlan(overlay, mapData, floorIdx, forceFit)
	if IM.plan == nil or mapData == nil then return end
	local ow = overlay:GetWidth() or 0
	local oh = overlay:GetHeight() or 0
	if ow <= 0 or oh <= 0 then return end
	local resized = ow ~= IM.lastW or oh ~= IM.lastH or IM.baseW <= 0
	if not resized and not forceFit then return end
	IM.lastW = ow
	IM.lastH = oh
	local ratio = mapData.h / mapData.w
	local bw = ow
	local bh = ow * ratio
	if bh > oh then
		bh = oh
		bw = oh / ratio
	end
	IM.baseW = bw
	IM.baseH = bh
	if forceFit then
		FitFloorView(overlay, mapData, floorIdx)
	else
		ApplyView(mapData)
	end
end

local function BuildTiles(plan, instID, mapData)
	wipe(IM.tiles)
	local isAdt180 = mapData.kind == "adt180"
	local isAdt = mapData.kind == "adt" or isAdt180
	local idx = 0
	for item in string.gmatch(mapData.tiles, "[^,]+") do
		local fid, col, row, tw, th, mask = strsplit(":", item)
		fid = tonumber(fid)
		col = tonumber(col)
		row = tonumber(row)
		tw = tonumber(tw)
		th = tonumber(th)
		mask = tonumber(mask) or 0
		if fid ~= nil and col ~= nil and row ~= nil and tw ~= nil and th ~= nil then
			idx = idx + 1
			IM.tiles[idx] = {fid, col, row, tw, th, mask}
			local tex = plan.textures[idx]
			if tex == nil then
				tex = plan.canvas:CreateTexture(nil, "ARTWORK")
				plan.textures[idx] = tex
			end
			tex:SetTexture(fid)
			if isAdt180 then
				tex:SetTexCoord(1, 0, 1, 0)
			elseif isAdt then
				tex:SetTexCoord(0, 1, 0, 1)
			else
				tex:SetTexCoord(0, 1, 1, 1, 0, 0, 1, 0)
			end
			tex:Show()
		end
	end
	for i = idx + 1, #plan.textures do
		plan.textures[i]:Hide()
	end
	IM.builtInst = instID
	IM.zoom = 1
	IM.panX = 0
	IM.panY = 0
	IM.drag = nil
	IM.lastW = 0
	IM.lastH = 0
end

local function EnsurePlan(overlay, instID, mapData)
	if IM.plan == nil then
		local p = CreateFrame("Frame", nil, overlay)
		p:SetAllPoints(overlay)
		if p.SetClipsChildren ~= nil then p:SetClipsChildren(true) end
		p:EnableMouse(true)
		p:EnableMouseWheel(true)
		p.bg = p:CreateTexture(nil, "BACKGROUND")
		p.bg:SetAllPoints(p)
		p.bg:SetColorTexture(0, 0, 0, 1)
		p.canvas = CreateFrame("Frame", nil, p)
		p.canvas:SetPoint("CENTER", p, "CENTER", 0, 0)
		p.textures = {}
		local function OnPlanWheel(_, delta)
			local cur = GetMapData(IM.activeInst)
			if cur == nil then return end
			local z = math.min(MAX_ZOOM, math.max(1, IM.zoom * (1.25 ^ delta)))
			if z == IM.zoom then return end
			local dx, dy = GetCursorOffset()
			if dx ~= nil then
				local f = z / IM.zoom
				IM.panX = dx - (dx - IM.panX) * f
				IM.panY = dy - (dy - IM.panY) * f
			end
			IM.zoom = z
			ApplyView(cur)
		end
		p.onWheel = OnPlanWheel
		p:SetScript("OnMouseWheel", OnPlanWheel)
		p:SetScript("OnMouseDown", function(_, button)
			if button ~= "LeftButton" or IM.zoom <= 1 then return end
			local dx, dy = GetCursorOffset()
			if dx ~= nil then IM.drag = {dx, dy, IM.panX, IM.panY} end
		end)
		p:SetScript("OnMouseUp", function(_, button)
			if button == "LeftButton" then IM.drag = nil end
			if button == "RightButton" and MapUtils.ToggleInstanceMap ~= nil then
				MapUtils:ToggleInstanceMap()
			end
		end)
		p:SetScript("OnUpdate", function()
			local d = IM.drag
			if d == nil then return end
			if not IsMouseButtonDown("LeftButton") then
				IM.drag = nil
				return
			end
			local cur = GetMapData(IM.activeInst)
			local dx, dy = GetCursorOffset()
			if dx == nil or cur == nil then return end
			IM.panX = d[3] + dx - d[1]
			IM.panY = d[4] + dy - d[2]
			ApplyView(cur)
		end)
		p:Hide()
		IM.plan = p
		IM.planOverlay = overlay
	elseif IM.planOverlay ~= overlay then
		IM.plan:SetParent(overlay)
		IM.plan:ClearAllPoints()
		IM.plan:SetAllPoints(overlay)
		IM.planOverlay = overlay
		IM.lastW = 0
		IM.lastH = 0
	end
	IM.plan:SetFrameLevel(overlay:GetFrameLevel() + 5)
	IM.plan.canvas:SetFrameLevel(overlay:GetFrameLevel() + 10)
	if IM.builtInst ~= instID then
		BuildTiles(IM.plan, instID, mapData)
	end
	return IM.plan
end

local TOGGLE_ICON = "Interface\\Icons\\INV_Misc_Spyglass_02"
local TOGGLE_TEXCOORD = {0.08, 0.92, 0.08, 0.92}

local function ShowToggleTooltip(btn)
	if GameTooltip == nil then return end
	local on = IsMinimapViewOn(IM.activeInst)
	local title = MapUtils.Trans ~= nil and MapUtils:Trans("LID_MINIMAPVIEW") or "Minimap view"
	local status = MapUtils.Trans ~= nil and MapUtils:Trans(on and "LID_STATUSON" or "LID_STATUSOFF") or (on and "On" or "Off")
	local leftClick = MapUtils.Trans ~= nil and MapUtils:Trans("LID_LEFTCLICK") or "Left-click"
	local action = MapUtils.Trans ~= nil and MapUtils:Trans(on and "LID_MAPVIEW" or "LID_MINIMAPVIEW") or (on and "Map view" or "Minimap view")
	GameTooltip:SetOwner(btn, "ANCHOR_TOP", 0, 6)
	GameTooltip:SetText(title, 1, 0.82, 0)
	if on then
		GameTooltip:AddLine(status, 0.3, 0.9, 0.4)
	else
		GameTooltip:AddLine(status, 0.65, 0.65, 0.65)
	end
	GameTooltip:AddLine(format("|cffffd100%s|r  %s", leftClick, action), 0.85, 0.85, 0.85)
	GameTooltip:Show()
end

local function HideToggleTooltip(btn)
	if GameTooltip ~= nil and GameTooltip:IsOwned(btn) then GameTooltip:Hide() end
end

local function CreateToggleButton(overlay)
	local parent = overlay.toolbar or overlay
	if MapUtils.CreateInstanceRoundButton ~= nil then
		return MapUtils:CreateInstanceRoundButton(parent, {
			["icon"] = TOGGLE_ICON,
			["texCoord"] = TOGGLE_TEXCOORD,
			["onEnter"] = ShowToggleTooltip,
			["onLeave"] = HideToggleTooltip,
		})
	end

	local btn = CreateFrame("Button", nil, parent)
	btn:SetSize(20, 20)
	btn.icon = btn:CreateTexture(nil, "ARTWORK")
	btn.icon:SetAllPoints(btn)
	btn.icon:SetTexture(TOGGLE_ICON)
	btn.icon:SetTexCoord(unpack(TOGGLE_TEXCOORD))
	btn:SetScript("OnEnter", ShowToggleTooltip)
	btn:SetScript("OnLeave", HideToggleTooltip)
	return btn
end

local function UpdateButtonVisual(btn, instID)
	local on = IsMinimapViewOn(instID)
	if btn.SetRingState ~= nil then
		btn:SetRingState(on and "on" or "neutral")
	elseif btn.icon ~= nil then
		btn.icon:SetAlpha(on and 1 or 0.7)
	end
end

local function AttachToggleButton(btn, overlay, minimapOn)
	local toolbarEnabled = overlay == nil or overlay.IsToolbarEnabled == nil or overlay:IsToolbarEnabled() ~= false
	btn:SetShown(toolbarEnabled)
	local toolbar = overlay.toolbar
	if toolbar ~= nil and toolbar.SetExtraButton ~= nil then
		toolbar:SetExtraButton(btn)
		if toolbar.SetCompactMode ~= nil then toolbar:SetCompactMode(minimapOn) end
	elseif toolbarEnabled then
		if btn:GetParent() ~= overlay then btn:SetParent(overlay) end
		btn:ClearAllPoints()
		btn:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMRIGHT", -49, 14)
		btn:SetFrameLevel(overlay:GetFrameLevel() + 305)
	end
end

local function DetachToggleButton(overlay)
	if IM.btn ~= nil then
		HideToggleTooltip(IM.btn)
		IM.btn:Hide()
	end

	local target = overlay or IM.btnOverlay
	if target ~= nil then
		target._muMinimapToggle = nil
		target._muIsMinimapOn = nil
		target._muMinimapLabel = nil
	end
	if target ~= nil and target.toolbar ~= nil then
		if target.toolbar.SetCompactMode ~= nil then
			target.toolbar:SetCompactMode(false)
		elseif target.toolbar.Layout ~= nil then
			target.toolbar:Layout()
		end
	end
end

local function ClearOverlayPlanState(overlay)
	if overlay == nil then return end
	local wasShown = overlay._muPlanShown == true
	overlay._muPlanShown = false
	overlay._muPinCanvas = nil
	overlay._muPinProject = nil
	overlay._muOnWheel = nil
	if wasShown and overlay.SyncMinimapPins ~= nil then overlay.SyncMinimapPins() end
end

local function HideVisuals()
	if not IM.visualsActive and IM.planOverlay == nil and IM.activeInst == nil and IM.activeKey == nil then return end
	IM.visualsActive = false
	ClearOverlayPlanState(IM.planOverlay)
	if IM.plan ~= nil and IM.plan:IsShown() then IM.plan:Hide() end
	if IM.btnAttached then
		DetachToggleButton(IM.planOverlay or IM.btnOverlay)
		IM.btnAttached = false
	end

	HidePlanArrow()
	IM.planOverlay = nil
	IM.activeInst = nil
	IM.activeFloor = nil
	IM.activeKey = nil
	IM.btnOn = nil
	IM.btnCompact = nil
	IM.drag = nil
end

local function UpdatePlayerDot(mapData, instID)
	local wx, wy, _, facing, _, showArrow = MapUtils:GetLiveInstancePosition("MapUtils_Minimap", instID, true)
	if wx == nil then
		if IM.arrow ~= nil and IM.arrow:IsShown() then IM.arrow:Hide() end
		IM.arrowPx = nil
		IM.arrowPy = nil
		return false
	end
	local px, py
	if type(mapData.affine) == "table" then
		local m = mapData.affine
		px = (m[1] * wx + m[2] * wy + m[3]) * mapData.w
		py = (m[4] * wx + m[5] * wy + m[6]) * mapData.h
	else
		px = (mapData.wy - wy) * mapData.ps
		py = (mapData.wx - wx) * mapData.ps
	end
	if px < -48 or px > mapData.w + 48 or py < -48 or py > mapData.h + 48 then
		if IM.arrow ~= nil and IM.arrow:IsShown() then IM.arrow:Hide() end
		IM.arrowPx = nil
		IM.arrowPy = nil
		return false
	end
	local a = EnsurePlanArrow(IM.plan)
	local moved = IM.arrowPx == nil or math.abs(px - IM.arrowPx) > 0.05 or math.abs(py - IM.arrowPy) > 0.05
	IM.arrowPx = px
	IM.arrowPy = py
	local facingAdj = facing
	if facingAdj ~= nil and type(mapData.affine) == "table" then
		local m = mapData.affine
		facingAdj = facingAdj + math.atan2(-m[1] * mapData.w, -m[4] * mapData.h)
	end
	if MapUtils.SetInstancePosArrowState ~= nil then
		MapUtils:SetInstancePosArrowState(a, facingAdj, showArrow)
	elseif facingAdj ~= nil and (IM.arrowRot == nil or math.abs(facingAdj - IM.arrowRot) > 0.005) then
		IM.arrowRot = facingAdj
		a.tex:SetRotation(facingAdj)
	end
	return moved
end

local function UpdatePlayerDotFrame()
	local mapData = IM.dotMap
	if mapData == nil or IM.plan == nil or not IM.plan:IsShown() or IM.baseW <= 0 or mapData.w == nil or mapData.w <= 0 then return end
	if UpdatePlayerDot(mapData, IM.dotInst) and IM.arrow ~= nil and IM.arrowPx ~= nil then
		local tileScale = (IM.baseW * IM.zoom) / mapData.w
		IM.arrow:ClearAllPoints()
		IM.arrow:SetPoint("CENTER", IM.plan.canvas, "TOPLEFT", IM.arrowPx * tileScale, -IM.arrowPy * tileScale)
	end
	if IM.arrow ~= nil and IM.arrowPx ~= nil and not IM.arrow:IsShown() then IM.arrow:Show() end
end

local function UpdatePlanArrow(mapData, instID)
	local playerEnabled = MapUtils:GetConfig("INSTANCEPLAYERPOS", true) ~= false
	local groupEnabled = MapUtils:GetConfig("INSTANCEGROUPPOS", true) ~= false
	local hasCoords = mapData ~= nil and ((mapData.wx ~= nil and mapData.wy ~= nil and mapData.ps ~= nil) or type(mapData.affine) == "table")
	local planShown = IM.plan ~= nil and IM.plan:IsShown() and hasCoords and IM.baseW > 0
	if not planShown then
		HidePlanArrow()
		return
	end
	local realInst = mapData.inst or instID
	if groupEnabled and MapUtils.UpdateInstanceGroupPlanPins ~= nil then
		local layer = EnsurePlanGroupLayer(IM.plan)
		local tileScale = (IM.baseW * IM.zoom) / mapData.w
		MapUtils:UpdateInstanceGroupPlanPins(layer, IM.plan.canvas, mapData, realInst, tileScale, true)
	elseif MapUtils.HideInstanceGroupPins ~= nil then
		MapUtils:HideInstanceGroupPins(IM.groupLayer)
	end
	if not playerEnabled or MapUtils.GetLiveInstancePosition == nil then
		if MapUtils.HideInstancePosArrow ~= nil then
			MapUtils:HideInstancePosArrow(IM.arrow, "MapUtils_Minimap")
		elseif IM.arrow ~= nil then
			IM.arrow:Hide()
		end
		IM.arrowPx = nil
		IM.arrowPy = nil
		IM.arrowRot = nil
		IM.dotMap = nil
		IM.dotInst = nil
		return
	end
	IM.dotMap = mapData
	IM.dotInst = realInst
	if UpdatePlayerDot(mapData, realInst) then PlacePlanArrow(mapData) end
	if IM.arrow ~= nil and IM.arrowPx ~= nil and not IM.arrow:IsShown() then IM.arrow:Show() end
end

local function OverlayIsMinimapOn()
	return IM.activeInst ~= nil and IsMinimapViewOn(IM.activeInst)
end

local function OverlayMinimapLabel()
	return MapUtils.Trans ~= nil and MapUtils:Trans("LID_MINIMAPVIEW") or "Minimap view"
end

local function OverlayMinimapToggle()
	local curInst = IM.activeInst
	if curInst == nil then return end
	SetMinimapViewOn(curInst, not IsMinimapViewOn(curInst))
	if IM.btn ~= nil then UpdateButtonVisual(IM.btn, curInst) end
	IM.activeFloor = nil
	Refresh()
end

local function OverlayOnWheel(delta)
	local plan = IM.plan
	if plan ~= nil and plan.onWheel ~= nil then plan.onWheel(plan, delta) end
end

Refresh = function()
	local overlay, artKey = FindRawOverlay()
	if overlay == nil then
		HideVisuals()
		return
	end
	local instID, floorIdx = MatchOverlayData(artKey)
	local mapData = GetMapData(instID)
	if mapData == nil then
		if IM.visualsActive or IM.activeKey ~= artKey then
			ClearOverlayPlanState(overlay)
			if IM.plan ~= nil and IM.plan:IsShown() then IM.plan:Hide() end
			if IM.btnAttached then
				DetachToggleButton(overlay)
				IM.btnAttached = false
			end
			HidePlanArrow()
			IM.visualsActive = false
			IM.activeInst = nil
			IM.activeFloor = nil
			IM.activeKey = artKey
			IM.btnOn = nil
			IM.btnCompact = nil
			IM.drag = nil
		end

		return
	end

	IM.visualsActive = true
	local floorChanged = IM.activeInst ~= instID or IM.activeFloor ~= floorIdx
	local keyChanged = IM.activeKey ~= artKey
	IM.activeInst = instID
	IM.activeFloor = floorIdx
	IM.activeKey = artKey
	if IM.btn == nil then
		local btn = CreateToggleButton(overlay)
		btn:SetScript("OnClick", function(sel)
			local curInst = IM.activeInst
			SetMinimapViewOn(curInst, not IsMinimapViewOn(curInst))
			UpdateButtonVisual(sel, curInst)
			IM.activeFloor = nil
			Refresh()
			if GameTooltip ~= nil and GameTooltip:IsOwned(sel) then ShowToggleTooltip(sel) end
		end)
		IM.btn = btn
		IM.btnOverlay = overlay
	elseif IM.btnOverlay ~= overlay then
		IM.btnOverlay = overlay
	end
	overlay._muIsMinimapOn = OverlayIsMinimapOn
	overlay._muMinimapLabel = OverlayMinimapLabel
	overlay._muMinimapToggle = OverlayMinimapToggle
	local minimapOn = IsMinimapViewOn(instID)
	local toolbarEnabled = overlay.IsToolbarEnabled == nil or overlay:IsToolbarEnabled() ~= false
	local wasPlanShown = overlay._muPlanShown == true
	local needsDock = overlay.toolbar ~= nil and (IM.btn:GetParent() ~= overlay.toolbar or overlay.toolbar.extraButton ~= IM.btn)
	local compactMode = false
	if minimapOn then
		local plan = EnsurePlan(overlay, instID, mapData)
		local wasHidden = not plan:IsShown()
		overlay._muPlanShown = true
		overlay._muPinCanvas = plan.canvas
		overlay._muOnWheel = OverlayOnWheel
		if floorChanged or keyChanged or wasHidden or overlay._muPinProject == nil then
			overlay._muPinProject = BuildPinProjector(artKey, mapData)
		end
		compactMode = overlay._muPinProject == nil
		plan:Show()
		if floorChanged or keyChanged or wasHidden then
			ApplyFloorStyling(floorIdx)
		end
		LayoutPlan(overlay, mapData, floorIdx, floorChanged or keyChanged or wasHidden)
		UpdatePlanArrow(mapData, instID)
		if (floorChanged or keyChanged or wasHidden or not wasPlanShown) and overlay.SyncMinimapPins ~= nil then
			overlay.SyncMinimapPins()
		end
	else
		ClearOverlayPlanState(overlay)
		if IM.plan ~= nil then
			IM.plan:Hide()
			IM.drag = nil
		end
		HidePlanArrow()
	end
	local btnNeedsLayout = floorChanged or keyChanged or needsDock or (IM.btn:IsShown() ~= toolbarEnabled) or IM.btnOn ~= minimapOn or IM.btnCompact ~= compactMode
	if btnNeedsLayout then
		IM.btnOn = minimapOn
		IM.btnCompact = compactMode
		IM.btnAttached = true
		UpdateButtonVisual(IM.btn, instID)
		AttachToggleButton(IM.btn, overlay, compactMode)
	end
end

function MapUtils:RefreshInstancePosition()
	if MapUtils.SetInstanceGroupPosEnabled ~= nil then
		MapUtils:SetInstanceGroupPosEnabled(MapUtils:GetConfig("INSTANCEGROUPPOS", true) ~= false)
	end
	if MapUtils:GetConfig("INSTANCEPLAYERPOS", true) == false and MapUtils:GetConfig("INSTANCEGROUPPOS", true) == false then
		HidePlanArrow()
		return
	end
	Refresh()
end

local function InstallWatcher()
	if IM.watchFrame ~= nil or WorldMapFrame == nil then return end
	local f = CreateFrame("Frame", nil, WorldMapFrame)
	f.elapsed = 0
	f:SetScript("OnUpdate", function(self, elapsed)
		self.elapsed = self.elapsed + elapsed
		if self.elapsed < WATCH_INTERVAL then
			if IM.dotMap ~= nil then UpdatePlayerDotFrame() end
			return
		end
		self.elapsed = 0
		Refresh()
	end)
	f:SetScript("OnHide", HideVisuals)
	IM.watchFrame = f
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function()
	InstallWatcher()
	Refresh()
end)
