local _, MapUtils = ...
local MIN_SCALE = 0.5
local MAX_SCALE = 2
local SCALE_EPSILON = 0.001
local GRIP_SIZE = 26
local MAP_SIZE = {
	["minWidth"] = 500,
	["minHeight"] = 300,
	["custom"] = false,
	["buttonInner"] = 0.6,
	["footerInset"] = 2,
	["borderLift"] = 500,
	["rimShare"] = 0.65,
	["leftRimShare"] = 0.4,
	["detailsInset"] = 0
}
local frame = WorldMapFrame
local ready = false
local foreign = false
local foreignMove = false
local applying = false
local dragging = false
local originalClampTop
local sizing = nil
local lastScale = 1
local blizzardPoint = nil
local grip = nil
local scrollBarsShifted = false
local shiftedScrollBars = setmetatable({}, {__mode = "k"})
local fader = nil
local fullscreenApplied = false
local fullscreenRestore = nil
local dragRegions = {"BorderFrame", "TitleCanvasSpacerFrame", "MiniBorderFrame"}
function MapUtils:GetCursorUi()
	local x, y = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()

	return x / s, y / s
end
local function IsEnabled(key)
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("MAPWINDOW") then return false end
	return type(MAUTTAB) ~= "table" or MAUTTAB[key] ~= false
end

local function MoveEnabled()
	return not foreignMove and not MapUtils:IsWorldMapByOneForAll() and not MapUtils:IsWorldMapByDaylight() and IsEnabled("WORLDMAPMOVE")
end

local function ScaleEnabled()
	return not MapUtils:IsWorldMapByDaylight() and IsEnabled("WORLDMAPSCALE")
end

local function IsMaximized()
	return frame.IsMaximized ~= nil and frame:IsMaximized() == true
end

local function IsLocked()
	return InCombatLockdown() and frame:IsProtected()
end

local function CheckForeign()
	if foreign then return true end
	if not dragging and frame:IsMovable() then
		foreignMove = true
	end

	if math.abs(frame:GetScale() - lastScale) > SCALE_EPSILON then
		foreign = true
	end

	if foreign and grip ~= nil then grip:Hide() end

	return foreign
end

local function ToUi()
	return frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
end

local function GetPos()
	local left = frame:GetLeft()
	local top = frame:GetTop()
	if left == nil or top == nil then return nil end
	local k = ToUi()

	return left * k, top * k
end

local function SetPos(left, top)
	local k = ToUi()
	if k == nil or k <= 0 then return end
	local x, y = left / k, top / k
	if frame:GetNumPoints() == 1 then
		local point, relativeTo, relativePoint, curX, curY = frame:GetPoint(1)
		if point == "TOPLEFT" and relativeTo == UIParent and relativePoint == "BOTTOMLEFT" and type(curX) == "number" and type(curY) == "number" and not MapUtils:IsSecret(curX) and not MapUtils:IsSecret(curY) and math.abs(curX - x) < 0.01 and math.abs(curY - y) < 0.01 then return end
	end
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
end

local function GetUnitSize()
	local k = ToUi() / frame:GetScale()

	return frame:GetWidth() * k, frame:GetHeight() * k
end

local function GetMaxScale()
	local w, h = GetUnitSize()
	if w <= 0 or h <= 0 then return MAX_SCALE end

	return min(MAX_SCALE, UIParent:GetWidth() / w, UIParent:GetHeight() / h)
end

local function ClampScale(value, maxScale)
	maxScale = maxScale or GetMaxScale()
	if maxScale ~= maxScale or maxScale <= 0 then maxScale = MIN_SCALE end
	maxScale = max(MIN_SCALE, maxScale)
	if type(value) ~= "number" or value ~= value or value <= 0 then value = 1 end

	return max(MIN_SCALE, min(value, maxScale))
end

local function UpdateTopClamp()
	local gap = 0
	if not MapUtils:IsWorldMapFullscreen() and MoveEnabled() and MapUtils.GetSimpleMapTopGap then
		gap = MapUtils:GetSimpleMapTopGap()
	end
	if gap > 0 then
		local left, right, top, bottom = frame:GetClampRectInsets()
		if originalClampTop == nil then originalClampTop = top end
		if top ~= -gap then frame:SetClampRectInsets(left, right, -gap, bottom) end
	elseif originalClampTop ~= nil then
		local left, right, _, bottom = frame:GetClampRectInsets()
		frame:SetClampRectInsets(left, right, originalClampTop, bottom)
		originalClampTop = nil
	end

	return gap * ToUi()
end

local function ClampPos(left, top, topGap)
	local w, h = GetUnitSize()
	local s = frame:GetScale()
	w = w * s
	h = h * s
	left = max(0, min(left, UIParent:GetWidth() - w))
	top = min(UIParent:GetHeight() + (topGap or 0), max(top, h))

	return left, top
end

local function SetScale(value)
	if type(value) ~= "number" or value ~= value or value <= 0 or value == math.huge then return end
	if IsLocked() then
		MAP_SIZE.combatPending = true

		return
	end
	lastScale = value
	if math.abs(frame:GetScale() - value) > SCALE_EPSILON then frame:SetScale(value) end
end

function MAP_SIZE.ClassicUI()
	return ClassicUIForeverAPI ~= nil and ClassicUIForeverAPI.IsOn ~= nil and ClassicUIForeverAPI.IsOn("worldMap") == true
end

function MapUtils:IsGamepadUI()
	return C_InputInterfaceStyle ~= nil and InputUtil ~= nil and InputUtil.IsGamepadUIEnabled ~= nil and InputUtil.IsGamepadUIEnabled() == true
end

function MAP_SIZE.CanResize()
	if MAP_SIZE.ClassicUI() or MapUtils:IsGamepadUI() or MapUtils:IsWorldMapByDaylight() then return false end
	if IsMaximized() then return frame.MiniBorderFrame == nil and not MapUtils:IsWorldMapFullscreen() end

	return frame.minimizedWidth ~= nil and frame.minimizedHeight ~= nil
end

function MAP_SIZE.QuestExtra()
	if frame.QuestLog ~= nil and frame.QuestLog:IsShown() and frame.questLogWidth ~= nil then return frame.questLogWidth end

	return 0
end

function MAP_SIZE.Get()
	local key = IsMaximized() and "WORLDMAPMAXIMIZEDSIZE" or "WORLDMAPSIZE"
	local size = MAUTTAB[key]
	if not ScaleEnabled() or not MAP_SIZE.CanResize() or type(size) ~= "table" or size.w == nil or size.h == nil then return nil end

	return size.w, size.h
end

function MAP_SIZE.Clamp(w, h, left, top)
	local k = ToUi()
	local maxW = (UIParent:GetWidth() - (left or 0)) / k - MAP_SIZE.QuestExtra()
	local maxH = (top or UIParent:GetHeight()) / k

	return max(MAP_SIZE.minWidth, min(w, maxW)), max(MAP_SIZE.minHeight, min(h, maxH))
end

function MAP_SIZE.Set(w, h)
	local width = w + MAP_SIZE.QuestExtra()
	if math.abs(frame:GetWidth() - width) <= SCALE_EPSILON and math.abs(frame:GetHeight() - h) <= SCALE_EPSILON then return false end
	frame:SetSize(width, h)
	MAP_SIZE.LayoutBorder()
	MAP_SIZE.SyncCanvas()

	return true
end

function MAP_SIZE.BorderParts()
	if MAP_SIZE.borderParts ~= nil then return MAP_SIZE.borderParts end
	local parts = {}
	for _, region in ipairs({frame.BorderFrame:GetRegions()}) do
		if region:GetObjectType() == "Texture" then tinsert(parts, region) end
	end
	if MiniBorderLeft ~= nil then tinsert(parts, MiniBorderLeft) end
	if MiniBorderRight ~= nil then tinsert(parts, MiniBorderRight) end
	MAP_SIZE.borderParts = parts

	return parts
end

function MAP_SIZE.CreateBorder()
	if MAP_SIZE.border ~= nil then return MAP_SIZE.border end
	local border = CreateFrame("Frame", nil, frame)
	border:SetAllPoints(frame)
	border.back = CreateFrame("Frame", nil, border)
	border.back:SetAllPoints(frame.ScrollContainer or frame)
	border.bg = border.back:CreateTexture(nil, "BACKGROUND")
	border.bg:SetAllPoints(border.back)
	border.bg:SetColorTexture(0.05, 0.05, 0.05, 0.95)
	if frame.ScrollContainer ~= nil then
		border.headerBg = border.back:CreateTexture(nil, "BACKGROUND")
		border.headerBg:SetPoint("BOTTOMLEFT", frame.ScrollContainer, "TOPLEFT", 0, 0)
		border.headerBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
		border.headerBg:SetColorTexture(0.05, 0.05, 0.05, 0.95)
	end
	if border.headerBg ~= nil and C_Texture.GetAtlasInfo("_UI-Frame-TitleTileBg") ~= nil then
		border.titleBg = border.back:CreateTexture(nil, "BACKGROUND", nil, 1)
		border.titleBg:SetAtlas("_UI-Frame-TitleTileBg", true)
		border.titleBg:SetPoint("TOPLEFT", border.headerBg, "TOPLEFT", 0, -1)
		border.titleBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -25, -3)
	end
	NineSliceUtil.ApplyLayoutByName(border, "ButtonFrameTemplateNoPortrait")
	MAP_SIZE.border = border

	return border
end

function MAP_SIZE.LevelBorder(border)
	local containerLevel = frame.ScrollContainer and frame.ScrollContainer:GetFrameLevel() or frame:GetFrameLevel()
	local strata = frame:GetFrameStrata()
	border:SetFrameStrata(strata)
	border:SetFrameLevel(containerLevel + MAP_SIZE.borderLift)
	border.back:SetFrameStrata(strata)
	border.back:SetFrameLevel(max(0, min(frame:GetFrameLevel(), containerLevel - 1)))
end

function MAP_SIZE.ResolveLayout()
	local close = WorldMapFrameCloseButton
	if close == nil or not frame:IsShown() or IsLocked() or applying or dragging or sizing ~= nil then return end
	local base = MAP_SIZE.resolveBase
	if base == nil then
		if close:GetLeft() ~= nil then return end
		local left, top = GetPos()
		if left == nil then return end
		base = {["left"] = left, ["top"] = top, ["points"] = {}}
		for i = 1, frame:GetNumPoints() do
			tinsert(base.points, {frame:GetPoint(i)})
		end

		MAP_SIZE.resolveBase = base
	end

	MAP_SIZE.resolveToken = (MAP_SIZE.resolveToken or 0) + 1
	local token = MAP_SIZE.resolveToken
	applying = true
	SetPos(base.left + 1, base.top)
	applying = false
	C_Timer.After(0.5, function()
		if token ~= MAP_SIZE.resolveToken then return end
		MAP_SIZE.resolveBase = nil
		if dragging or sizing ~= nil or IsLocked() then return end
		applying = true
		if #base.points == 0 then
			SetPos(base.left, base.top)
		else
			frame:ClearAllPoints()
			for _, point in ipairs(base.points) do
				frame:SetPoint(unpack(point))
			end
		end

		applying = false
	end)
end

function MAP_SIZE.RaiseButtons(custom)
	local border = MAP_SIZE.border
	local cover = custom and border or frame.BorderFrame
	if cover == nil then return end
	local level = cover:GetFrameLevel() + 2
	local arrow = frame.MaximizeMinimizeFrame
	local buttons = {WorldMapFrameCloseButton, arrow}
	if arrow ~= nil then
		tinsert(buttons, arrow.MaximizeButton)
		tinsert(buttons, arrow.MinimizeButton)
	end
	for _, button in pairs(buttons) do
		if button ~= nil and button:GetFrameLevel() < level and not (InCombatLockdown() and button:IsProtected()) then button:SetFrameLevel(level) end
	end
	if MapUtils.LayoutMapMenuButton ~= nil then MapUtils:LayoutMapMenuButton() end
end

function MAP_SIZE.LayoutBorder()
	if MapUtils:IsWorldMapByDaylight() then
		if MAP_SIZE.border ~= nil then MAP_SIZE.border:Hide() end
		if MapUtils.LayoutMapMenuButton ~= nil then MapUtils:LayoutMapMenuButton() end

		return
	end

	if frame.MiniBorderFrame == nil or frame.BorderFrame == nil or NineSliceUtil == nil or NineSliceUtil.GetLayout == nil or NineSliceUtil.GetLayout("ButtonFrameTemplateNoPortrait") == nil then return end
	local custom = MAP_SIZE.CanResize() or MapUtils:IsWorldMapFullscreen()
	if not custom and MAP_SIZE.border == nil then return end
	for _, region in ipairs(MAP_SIZE.BorderParts()) do
		region:SetAlpha(custom and 0 or 1)
	end
	local border = MAP_SIZE.CreateBorder()
	border:SetShown(custom)
	if custom then MAP_SIZE.LevelBorder(border) end
	MAP_SIZE.LayoutCloseButton(custom)
	MAP_SIZE.LayoutFooter(custom)
	MAP_SIZE.RaiseButtons(custom)
	if grip ~= nil then
		grip:ClearAllPoints()
		if custom then
			grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 4)
		else
			grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 2, -2)
		end
	end
end

function MAP_SIZE.LayoutFooter(custom)
	local container = frame.ScrollContainer
	if container == nil or (InCombatLockdown() and container:IsProtected()) then return end
	MAP_SIZE.footerPoints = MAP_SIZE.footerPoints or {}
	local inset = MAP_SIZE.footerInset
	local border = MAP_SIZE.border
	local left = border and border.LeftEdge and border.LeftEdge:GetWidth() * MAP_SIZE.leftRimShare or inset
	local bottom = border and border.BottomEdge and border.BottomEdge:GetHeight() * MAP_SIZE.rimShare or inset
	local targets = {
		["TOPLEFT"] = function(_, y) return max(inset, left), y end,
		["BOTTOMRIGHT"] = function() return -inset, max(inset, bottom) end
	}
	local changed = false
	for i = 1, container:GetNumPoints() do
		local point, relativeTo, relativePoint, x, y = container:GetPoint(i)
		local target = targets[point]
		if target ~= nil then
			local saved = MAP_SIZE.footerPoints[point]
			if custom then
				local tx, ty = target(x, saved and saved[5] or y)
				if saved == nil or x ~= tx or y ~= ty then MAP_SIZE.footerPoints[point] = {point, relativeTo, relativePoint, x, y} end
				if x ~= tx or y ~= ty then
					container:SetPoint(point, relativeTo, relativePoint, tx, ty)
					changed = true
				end
			elseif saved ~= nil then
				local tx, ty = target(x, saved[5])
				if x == tx and y == ty then
					container:SetPoint(unpack(saved))
					changed = true
				end
				MAP_SIZE.footerPoints[point] = nil
			end
		end
	end
	if changed then MAP_SIZE.SyncCanvas() end
end

function MAP_SIZE.LayoutCloseButton(custom)
	local close = WorldMapFrameCloseButton
	if close == nil or (InCombatLockdown() and close:IsProtected()) then return end
	if custom then
		if MAP_SIZE.closePoint == nil then
			local point, relativeTo, relativePoint, x, y = close:GetPoint(1)
			if point == nil then return end
			MAP_SIZE.closePoint = {point, relativeTo, relativePoint, x, y}
		end
		close:ClearAllPoints()
		close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 4, 5)
	elseif MAP_SIZE.closePoint ~= nil then
		local point, relativeTo, _, x, y = close:GetPoint(1)
		if point == "TOPRIGHT" and relativeTo == frame and x == 4 and y == 5 then
			close:ClearAllPoints()
			close:SetPoint(unpack(MAP_SIZE.closePoint))
		end
		MAP_SIZE.closePoint = nil
	end
end

function MAP_SIZE.SyncCanvas()
	if frame.OnFrameSizeChanged == nil or MapUtils:IsGamepadUI() then return end
	MapUtils:InstallCombatPins()
	MAP_SIZE.canvasPending = true
	if not frame:IsVisible() then return end
	local container = frame.ScrollContainer
	if container ~= nil then
		local w, h = container:GetSize()
		if w == nil or h == nil or w <= 0 or h <= 0 then return end
	end

	MAP_SIZE.canvasPending = false
	if MapUtils.smoothZoomTaintFree then
		if MapUtils.SyncCanvasTaintFree ~= nil then MapUtils:SyncCanvasTaintFree(container) end
		MapUtils:LayoutQuestDetails()
		if MapUtils.IsSimpleMapFrameActive ~= nil and MapUtils:IsSimpleMapFrameActive() and MapUtils.RefreshSimpleMapFrame ~= nil then MapUtils:RefreshSimpleMapFrame() end

		return
	end

	frame:OnFrameSizeChanged()
end

function MAP_SIZE.AnchoredSize(container)
	local left, top, right, bottom
	for i = 1, container:GetNumPoints() do
		local point, relativeTo, relativePoint, x, y = container:GetPoint(i)
		if relativeTo == frame and point == relativePoint then
			if point == "TOPLEFT" then left, top = x, y end
			if point == "BOTTOMRIGHT" then right, bottom = x, y end
		end
	end
	if left == nil or right == nil then return 0, 0 end

	return frame:GetWidth() - left + right, frame:GetHeight() + top - bottom
end

function MAP_SIZE.InstallSizeFallback()
	local container = frame.ScrollContainer
	if MapUtils.smoothZoomTaintFree or container == nil or frame.MiniBorderFrame == nil or MAP_SIZE.nativeWidth ~= nil then return end
	MAP_SIZE.nativeWidth, MAP_SIZE.nativeHeight = container.GetWidth, container.GetHeight
	container.GetWidth = function(self)
		local width = MAP_SIZE.nativeWidth(self)
		if width > 0 then return width end
		local anchored = MAP_SIZE.AnchoredSize(self)

		return max(0, anchored)
	end

	container.GetHeight = function(self)
		local height = MAP_SIZE.nativeHeight(self)
		if height > 0 then return height end
		local _, anchored = MAP_SIZE.AnchoredSize(self)

		return max(0, anchored)
	end
end

function MAP_SIZE.CheckCanvas()
	local container = frame.ScrollContainer
	local base = container and container.baseScale
	if base ~= nil and not (base > 0 and base < math.huge) then MAP_SIZE.canvasPending = true end
	if MapUtils.smoothZoomTaintFree and not MAP_SIZE.canvasPending and (MAP_SIZE.custom or MAP_SIZE.maximizedCustom or MapUtils:IsWorldMapFullscreen()) and MapUtils.NeedsCanvasSyncTaintFree ~= nil and MapUtils:NeedsCanvasSyncTaintFree(container) then MAP_SIZE.canvasPending = true end
	if MAP_SIZE.canvasPending then MAP_SIZE.SyncCanvas() end
end

function MAP_SIZE.Apply()
	if not MAP_SIZE.CanResize() then return end
	local maxMode = IsMaximized()
	local w, h = MAP_SIZE.Get()
	if maxMode then
		if not MAP_SIZE.maximizedCustom then
			local fw, fh = frame:GetWidth(), frame:GetHeight()
			if type(fw) == "number" and type(fh) == "number" and fw > 0 and fh > 0 then
				MAP_SIZE.maximizedDefaultW, MAP_SIZE.maximizedDefaultH = fw, fh
			end
		end
		if w ~= nil then
			MAP_SIZE.maximizedCustom = true
			MAP_SIZE.Set(MAP_SIZE.Clamp(w, h))
		elseif MAP_SIZE.maximizedCustom then
			MAP_SIZE.maximizedCustom = false
			if MAP_SIZE.maximizedDefaultW ~= nil and MAP_SIZE.maximizedDefaultH ~= nil then MAP_SIZE.Set(MAP_SIZE.maximizedDefaultW, MAP_SIZE.maximizedDefaultH) end
			MAP_SIZE.LayoutBorder()
		end

		return
	end

	if w ~= nil then
		MAP_SIZE.custom = true
		MAP_SIZE.Set(MAP_SIZE.Clamp(w, h))
	elseif MAP_SIZE.custom then
		MAP_SIZE.custom = false
		MAP_SIZE.Set(frame.minimizedWidth, frame.minimizedHeight)
		MAP_SIZE.LayoutBorder()
	end

	MapUtils:LayoutQuestDetails()
end

function MapUtils:LayoutQuestDetails(inset)
	if inset ~= nil then MAP_SIZE.detailsInset = inset end
	local details = QuestMapFrame and QuestMapFrame.DetailsFrame
	if details == nil or details.ScrollFrame == nil or MAP_SIZE.ClassicUI() then return end
	if InCombatLockdown() and (details:IsProtected() or details.ScrollFrame:IsProtected()) then return end
	local externalSimple = MAP_SIZE.detailsInset == 0 and self:IsSimpleMapFrameByLeatrix()
	local resizeDelta = (MAP_SIZE.custom and not IsMaximized() and MAP_SIZE.CanResize()) and (frame:GetHeight() - frame.minimizedHeight) or 0
	if MAP_SIZE.detailsInset == 0 and resizeDelta == 0 and not MAP_SIZE.detailsModified then return end
	if externalSimple and not (QuestMapFrame ~= nil and QuestMapFrame:IsShown()) then return end
	if MAP_SIZE.detailsHeight == nil then
		local h, sh = details:GetHeight(), details.ScrollFrame:GetHeight()
		if type(h) ~= "number" or type(sh) ~= "number" or MapUtils:AnySecret(h, sh) or h <= 0 or sh <= 0 then return end
		local point, _, _, _, y = details:GetPoint(1)
		if point == "TOPRIGHT" and type(y) == "number" and not MapUtils:IsSecret(y) and y <= -40 then
			h = h + 46
			sh = sh + 46
		end
		MAP_SIZE.detailsHeight, MAP_SIZE.detailsScrollHeight = h, sh
	end
	local effectiveInset = externalSimple and 46 or MAP_SIZE.detailsInset
	local delta = -effectiveInset + resizeDelta
	details:SetHeight(max(1, MAP_SIZE.detailsHeight + delta))
	details.ScrollFrame:SetHeight(max(1, MAP_SIZE.detailsScrollHeight + delta))
	MAP_SIZE.detailsModified = MAP_SIZE.detailsInset ~= 0 or resizeDelta ~= 0
	local bg = details.Bg
	if bg ~= nil then
		if delta ~= 0 or effectiveInset ~= 0 then
			if MAP_SIZE.detailsBg == nil then
				local saved = {["points"] = {}, ["width"] = bg:GetWidth(), ["height"] = bg:GetHeight()}
				for i = 1, bg:GetNumPoints() do
					tinsert(saved.points, {bg:GetPoint(i)})
				end

				MAP_SIZE.detailsBg = saved
			end

			bg:SetPoint("BOTTOMLEFT", details, "BOTTOMLEFT", 0, 0)
			bg:SetPoint("BOTTOMRIGHT", details, "BOTTOMRIGHT", 0, 0)
		elseif MAP_SIZE.detailsBg ~= nil then
			bg:ClearAllPoints()
			for _, point in ipairs(MAP_SIZE.detailsBg.points) do
				bg:SetPoint(unpack(point))
			end

			local w, h = MAP_SIZE.detailsBg.width, MAP_SIZE.detailsBg.height
			if w ~= nil and h ~= nil and w > 0 and h > 0 then bg:SetSize(w, h) end
			MAP_SIZE.detailsBg = nil
		end
	end
end

function MAP_SIZE.StretchQuestBackground(scrollFrame)
	local background = scrollFrame.Background
	local atlas = background:GetAtlas()
	local info = atlas and C_Texture.GetAtlasInfo(atlas)
	local frameHeight = scrollFrame:GetHeight()
	if info == nil or info.height == nil or info.height <= 0 or frameHeight == nil or frameHeight <= 0 then return end
	background:SetHeight(frameHeight)
	background:SetTexCoord(0, 1, 0, math.min(1, frameHeight / info.height))
end

local function NormalizePoint(point, relativeTo, relativePoint, x, y)
	if type(relativeTo) == "number" then return point, frame:GetParent(), point, relativeTo, relativePoint or 0 end

	return point, relativeTo or frame:GetParent(), relativePoint or point, x or 0, y or 0
end

local function GetScrollBars()
	local bars = {}
	local frames = {QuestScrollFrame, QuestMapDetailsScrollFrame}
	if QuestMapFrame ~= nil and QuestMapFrame.MapLegend ~= nil then tinsert(frames, QuestMapFrame.MapLegend.ScrollFrame) end
	for _, scrollFrame in ipairs(frames) do
		if scrollFrame ~= nil and scrollFrame.ScrollBar ~= nil then tinsert(bars, scrollFrame.ScrollBar) end
	end

	return bars
end

local function ShiftScrollBars(shifted)
	if shifted == scrollBarsShifted then return end
	if IsLocked() then
		MAP_SIZE.combatPending = true

		return
	end
	scrollBarsShifted = shifted
	local bars = GetScrollBars()
	local barSet = {}
	for _, bar in ipairs(bars) do
		barSet[bar] = true
	end
	local offset = shifted and GRIP_SIZE or -GRIP_SIZE
	for _, bar in ipairs(bars) do
		if shifted or shiftedScrollBars[bar] then
			local changed = false
			for i = 1, bar:GetNumPoints() do
				local point, relativeTo, relativePoint, x, y = bar:GetPoint(i)
				if point ~= nil and string.find(point, "BOTTOM", 1, true) and (not shifted or not barSet[relativeTo]) then
					bar:SetPoint(point, relativeTo, relativePoint, x, y + offset)
					changed = true
				end
			end
			if shifted then
				shiftedScrollBars[bar] = changed or nil
			else
				shiftedScrollBars[bar] = nil
			end
		end
	end
end

function MAP_SIZE.LayoutToggle(gripShown)
	local toggle = frame.SidePanelToggle
	if toggle == nil or (InCombatLockdown() and toggle:IsProtected()) then return end
	local raise = gripShown == true and frame.QuestLog ~= nil
	if raise then
		local point, relativeTo, relativePoint, x, y = toggle:GetPoint(1)
		if point == nil or MapUtils:IsSecret(point) or MapUtils:IsSecret(relativePoint) or MapUtils:IsSecret(x) or MapUtils:IsSecret(y) then return end
		if MAP_SIZE.togglePoint == nil then MAP_SIZE.togglePoint = {point, relativeTo, relativePoint, x, y} end
		local base = MAP_SIZE.togglePoint
		local targetY = (base[5] or 0) + GRIP_SIZE - 4
		if point ~= base[1] or relativeTo ~= base[2] or relativePoint ~= base[3] or math.abs((x or 0) - (base[4] or 0)) > 0.5 or math.abs((y or 0) - targetY) > 0.5 then
			toggle:ClearAllPoints()
			toggle:SetPoint(base[1], base[2], base[3], base[4], targetY)
		end
	elseif MAP_SIZE.togglePoint ~= nil then
		toggle:ClearAllPoints()
		toggle:SetPoint(unpack(MAP_SIZE.togglePoint))
		MAP_SIZE.togglePoint = nil
	end
end

local function UpdateGrip()
	if grip == nil then return end
	if foreign or not ScaleEnabled() or MapUtils:IsWorldMapFullscreen() or (IsMaximized() and MAP_SIZE.ClassicUI()) then
		grip:Hide()
		ShiftScrollBars(false)
		MAP_SIZE.LayoutToggle(false)

		return
	end

	MapUtils:RaiseSizeGrip(grip, frame)
	grip:Show()
	ShiftScrollBars(true)
	MAP_SIZE.LayoutToggle(true)
end

function MAP_SIZE.CaptureMaximizedDefault(w, h)
	if type(w) ~= "number" or type(h) ~= "number" or MapUtils:IsSecret(w) or MapUtils:IsSecret(h) or w <= 0 or h <= 0 then return end
	MAP_SIZE.maximizedDefaultW, MAP_SIZE.maximizedDefaultH = w, h
end

function MAP_SIZE.CaptureFullscreenRestore()
	if fullscreenApplied then return end
	local points = {}
	for i = 1, frame:GetNumPoints() do
		tinsert(points, {frame:GetPoint(i)})
	end

	local fw, fh = frame:GetWidth(), frame:GetHeight()
	if not MAP_SIZE.maximizedCustom and (MAP_SIZE.maximizedDefaultW == nil or MAP_SIZE.maximizedDefaultH == nil) then
		MAP_SIZE.CaptureMaximizedDefault(fw, fh)
	end

	fullscreenRestore = {
		["width"] = MAP_SIZE.maximizedDefaultW or fw,
		["height"] = MAP_SIZE.maximizedDefaultH or fh,
		["scale"] = frame:GetScale(),
		["points"] = points
	}
	fullscreenApplied = true
end

function MAP_SIZE.RestoreFromFullscreen()
	if not fullscreenApplied then return end
	if not IsMaximized() then
		fullscreenApplied = false
		fullscreenRestore = nil
		return
	end
	if IsLocked() then
		MAP_SIZE.combatPending = true

		return
	end
	local restore = fullscreenRestore
	fullscreenApplied = false
	fullscreenRestore = nil
	if restore == nil then return end
	applying = true
	SetScale(restore.scale or 1)
	local w = MAP_SIZE.maximizedDefaultW or restore.width
	local h = MAP_SIZE.maximizedDefaultH or restore.height
	if type(w) == "number" and type(h) == "number" and not MapUtils:IsSecret(w) and not MapUtils:IsSecret(h) and w > 0 and h > 0 then
		frame:SetSize(w, h)
	end
	MAP_SIZE.maximizedCustom = false
	if restore.points ~= nil and #restore.points > 0 then
		frame:ClearAllPoints()
		for _, point in ipairs(restore.points) do
			frame:SetPoint(unpack(point))
		end
	end
	MAP_SIZE.SyncCanvas()
	applying = false
end

local function Apply()
	if applying or sizing ~= nil or dragging or not frame:IsShown() then return end
	if MapUtils:IsWorldMapFullscreen() then
		if IsLocked() then
			MAP_SIZE.combatPending = true

			return
		end
		MAP_SIZE.CaptureFullscreenRestore()
		applying = true
		local scaleChanged = math.abs(frame:GetScale() - 1) > SCALE_EPSILON
		SetScale(1)
		UpdateTopClamp()
		local k = ToUi()
		if k ~= nil and k > 0 then
			local width, height = UIParent:GetWidth() / k, UIParent:GetHeight() / k
			local sizeChanged = math.abs(frame:GetWidth() - width) > SCALE_EPSILON or math.abs(frame:GetHeight() - height) > SCALE_EPSILON
			if sizeChanged then frame:SetSize(width, height) end
			SetPos(0, UIParent:GetHeight())
			if sizeChanged or scaleChanged then MAP_SIZE.SyncCanvas() end
		end
		applying = false
		UpdateGrip()
		return
	end
	if fullscreenApplied then MAP_SIZE.RestoreFromFullscreen() end
	if MapUtils:IsWorldMapByDaylight() then
		UpdateGrip()

		return
	end
	if not ready then return end
	if IsLocked() then
		MAP_SIZE.combatPending = true

		return
	end
	if CheckForeign() then return end
	applying = true
	local maxMode = IsMaximized()
	local preservePos = foreignMove or MapUtils:IsWorldMapByOneForAll()
	if maxMode and MAP_SIZE.ClassicUI() then
		SetScale(1)
		local topGap = UpdateTopClamp()
		local pos = MAUTTAB["WORLDMAPMAXIMIZEDPOS"]
		if MoveEnabled() and type(pos) == "table" and pos.x ~= nil and pos.y ~= nil then
			SetPos(ClampPos(pos.x, pos.y, topGap))
		end
	else
		local scaleKey = maxMode and "WORLDMAPMAXIMIZEDSCALEVALUE" or "WORLDMAPSCALEVALUE"
		local posKey = maxMode and "WORLDMAPMAXIMIZEDPOS" or "WORLDMAPPOS"
		local scale = 1
		if ScaleEnabled() then scale = ClampScale(MAUTTAB[scaleKey]) end
		local foreignLeft, foreignTop
		if preservePos then foreignLeft, foreignTop = GetPos() end
		SetScale(scale)
		MAP_SIZE.Apply()
		local topGap = UpdateTopClamp()
		local pos = MAUTTAB[posKey]
		if preservePos then
			if foreignLeft ~= nil then SetPos(foreignLeft, foreignTop) end
		elseif MoveEnabled() and type(pos) == "table" and pos.x ~= nil and pos.y ~= nil then
			SetPos(ClampPos(pos.x, pos.y, topGap))
		elseif blizzardPoint ~= nil then
			local point, relativeTo, relativePoint, x, y = unpack(blizzardPoint)
			frame:ClearAllPoints()
			frame:SetPoint(point, relativeTo, relativePoint, x / scale, y / scale)
			local left, top = GetPos()
			if left ~= nil then
				local cl, ct = ClampPos(left, top)
				if cl ~= left or ct ~= top then SetPos(cl, ct) end
			end
		end
	end

	applying = false
	UpdateGrip()
end

local function OnBlizzardPoint(_, ...)
	if applying or sizing ~= nil or dragging then return end
	blizzardPoint = {NormalizePoint(...)}
	if fullscreenApplied and fullscreenRestore ~= nil and IsMaximized() then
		fullscreenRestore.points = {blizzardPoint}
	end
	Apply()
end

function MAP_SIZE.OnDragging()
	local drag = MAP_SIZE.drag
	if drag == nil then return end
	if IsLocked() then
		MAP_SIZE.dragDriver:SetScript("OnUpdate", nil)
		MAP_SIZE.drag = nil
		dragging = false

		return
	end

	local x, y = MapUtils:GetCursorUi()
	SetPos(ClampPos(drag.left + x - drag.x, drag.top + y - drag.y, drag.topGap))
end

local function OnDragStart(region)
	local why = (not ready and "not ready") or (MapUtils:IsWorldMapFullscreen() and "fullscreen") or (IsLocked() and "combat locked") or (CheckForeign() and "foreign scale") or (not MoveEnabled() and "move disabled") or nil
	MAP_SIZE.dragNote = (why or "started") .. " via " .. tostring(region and region.GetDebugName and region:GetDebugName())
	if why then return end
	local left, top = GetPos()
	if left == nil then return end
	local x, y = MapUtils:GetCursorUi()
	MAP_SIZE.drag = {
		["x"] = x,
		["y"] = y,
		["left"] = left,
		["top"] = top,
		["topGap"] = UpdateTopClamp()
	}

	dragging = true
	MAP_SIZE.dragDriver = MAP_SIZE.dragDriver or CreateFrame("Frame")
	MAP_SIZE.dragDriver:SetScript("OnUpdate", MAP_SIZE.OnDragging)
end

local function OnDragStop()
	if not dragging then return end
	if not IsLocked() then MAP_SIZE.OnDragging() end
	MAP_SIZE.dragDriver:SetScript("OnUpdate", nil)
	MAP_SIZE.drag = nil
	dragging = false
	local left, top = GetPos()
	local key = IsMaximized() and "WORLDMAPMAXIMIZEDPOS" or "WORLDMAPPOS"
	if left ~= nil then MapUtils:SV(MAUTTAB, key, {["x"] = left, ["y"] = top}) end
	if not IsLocked() then Apply() end
end

local function GetCursorUi()
	return MapUtils:GetCursorUi()
end

function MAP_SIZE.ShowTooltip()
	if not MAP_SIZE.CanResize() then
		MapUtils:ShowScaleGripTooltip(grip)

		return
	end

	local shift = MapUtils:Trans("LID_SHIFT") .. " + "
	GameTooltip:SetOwner(grip, "ANCHOR_RIGHT")
	GameTooltip:SetText(MapUtils:Trans("LID_WINDOWSIZE", nil, math.floor(frame:GetWidth() - MAP_SIZE.QuestExtra() + 0.5), math.floor(frame:GetHeight() + 0.5)))
	GameTooltip:AddLine(MapUtils:Trans("LID_WIDGETSCALE", nil, math.floor(frame:GetScale() * 100 + 0.5)), 1, 1, 1)
	GameTooltip:AddLine(format("|cffffd100%s|r  %s", MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_DRAGTORESIZE")), 1, 1, 1)
	GameTooltip:AddLine(format("|cffffd100%s|r  %s", shift .. MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_DRAGTOSCALE")), 1, 1, 1)
	GameTooltip:AddLine(format("|cffffd100%s|r  %s", MapUtils:Trans("LID_RIGHTCLICK"), MapUtils:Trans("LID_RESETSIZE")), 1, 1, 1)
	GameTooltip:AddLine(format("|cffffd100%s|r  %s", shift .. MapUtils:Trans("LID_RIGHTCLICK"), MapUtils:Trans("LID_RESETSCALE", nil, 100)), 1, 1, 1)
	GameTooltip:Show()
end

function MAP_SIZE.OnSizing()
	if IsLocked() then
		sizing = nil
		if grip ~= nil then
			grip:SetScript("OnUpdate", nil)
			grip:SetButtonState("NORMAL")
		end

		return
	end

	local x, y = GetCursorUi()
	local k = ToUi()
	local w, h = MAP_SIZE.Clamp(sizing.width + (x - sizing.x) / k, sizing.height + (sizing.y - y) / k, sizing.left, sizing.top)
	applying = true
	if IsMaximized() then
		MAP_SIZE.maximizedCustom = true
	else
		MAP_SIZE.custom = true
	end
	MAP_SIZE.Set(w, h)
	SetPos(sizing.left, sizing.top)
	applying = false
	MAP_SIZE.ShowTooltip()
end

local function OnSizing()
	if sizing == nil then return end
	if IsLocked() then
		sizing = nil
		if grip ~= nil then
			grip:SetScript("OnUpdate", nil)
			grip:SetButtonState("NORMAL")
		end

		return
	end

	if sizing.mode == "size" then return MAP_SIZE.OnSizing() end
	local x, y = GetCursorUi()
	if sizing.width == nil or sizing.height == nil or sizing.width <= 0 or sizing.height <= 0 then return end
	local w = sizing.width + x - sizing.x
	local h = sizing.height + sizing.y - y
	local scale = sizing.scale * max(w / sizing.width, h / sizing.height)
	local unitW, unitH = GetUnitSize()
	if unitW == nil or unitH == nil or unitW <= 0 or unitH <= 0 then return end
	local maxScale = max(MIN_SCALE, min(GetMaxScale(), (UIParent:GetWidth() - sizing.left) / unitW, sizing.top / unitH))
	applying = true
	SetScale(ClampScale(scale, maxScale))
	SetPos(sizing.left, sizing.top)
	applying = false
	MAP_SIZE.ShowTooltip()
end

local function StopSizing()
	if sizing == nil then return end
	local mode = sizing.mode
	sizing = nil
	grip:SetScript("OnUpdate", nil)
	grip:SetButtonState("NORMAL")
	local maxMode = IsMaximized()
	if mode == "size" then
		MapUtils:SV(MAUTTAB, maxMode and "WORLDMAPMAXIMIZEDSIZE" or "WORLDMAPSIZE", {["w"] = frame:GetWidth() - MAP_SIZE.QuestExtra(), ["h"] = frame:GetHeight()})
	else
		MapUtils:SV(MAUTTAB, maxMode and "WORLDMAPMAXIMIZEDSCALEVALUE" or "WORLDMAPSCALEVALUE", lastScale)
	end
	if MoveEnabled() then
		local left, top = GetPos()
		if left ~= nil then MapUtils:SV(MAUTTAB, maxMode and "WORLDMAPMAXIMIZEDPOS" or "WORLDMAPPOS", {["x"] = left, ["y"] = top}) end
	end

	if not IsLocked() then Apply() end
end

local function StartSizing(_, button)
	if button ~= "LeftButton" or IsLocked() or CheckForeign() then return end
	local left, top = GetPos()
	if left == nil then return end
	local x, y = GetCursorUi()
	local w, h = GetUnitSize()
	local s = frame:GetScale()
	sizing = {
		["x"] = x,
		["y"] = y,
		["left"] = left,
		["top"] = top,
		["width"] = w * s,
		["height"] = h * s,
		["scale"] = s
	}

	if not IsShiftKeyDown() and MAP_SIZE.CanResize() then
		sizing.mode = "size"
		sizing.width = frame:GetWidth() - MAP_SIZE.QuestExtra()
		sizing.height = frame:GetHeight()
	end

	grip:SetButtonState("PUSHED", true)
	grip:SetScript("OnUpdate", OnSizing)
end

function MapUtils:ShowScaleGripTooltip(target)
	if target.getScale == nil then return end
	GameTooltip:SetOwner(target, "ANCHOR_RIGHT")
	GameTooltip:SetText(MapUtils:Trans("LID_WIDGETSCALE", nil, math.floor(target.getScale() * 100 + 0.5)))
	GameTooltip:AddLine(format("|cffffd100%s|r  %s", MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_DRAGTOSCALE")), 1, 1, 1)
	GameTooltip:AddLine(format("|cffffd100%s|r  %s", MapUtils:Trans("LID_RIGHTCLICK"), MapUtils:Trans("LID_RESETSCALE", nil, 100)), 1, 1, 1)
	GameTooltip:Show()
end

function MapUtils:SetupScaleGrip(target, getScale, reset)
	target.getScale = getScale
	target:SetScript("OnEnter", function(owner) MapUtils:ShowScaleGripTooltip(owner) end)
	target:SetScript("OnLeave", function(owner) if owner:GetScript("OnUpdate") == nil and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end end)
	target:HookScript("OnMouseUp", function(owner, button)
		if button == "RightButton" then reset() end
		if owner:IsMouseOver() then
			MapUtils:ShowScaleGripTooltip(owner)
		elseif GameTooltip:IsOwned(owner) then
			GameTooltip:Hide()
		end
	end)
end

local function CreateGrip()
	grip = MapUtils:CreateSizeGrip(frame, GRIP_SIZE)
	grip:ClearAllPoints()
	grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 2, -2)
	grip:SetScript("OnMouseDown", StartSizing)
	grip:SetScript("OnHide", StopSizing)
	grip.getScale = function() return frame:GetScale() end
	grip:SetScript("OnEnter", MAP_SIZE.ShowTooltip)
	grip:SetScript("OnLeave", function() if sizing == nil and GameTooltip:IsOwned(grip) then GameTooltip:Hide() end end)
	grip:SetScript("OnMouseUp", function(_, button)
		if button == "RightButton" then
			if not IsLocked() and not CheckForeign() then
				local maxMode = IsMaximized()
				if IsShiftKeyDown() or not MAP_SIZE.CanResize() then
					MapUtils:SV(MAUTTAB, maxMode and "WORLDMAPMAXIMIZEDSCALEVALUE" or "WORLDMAPSCALEVALUE", 1)
				else
					MapUtils:SV(MAUTTAB, maxMode and "WORLDMAPMAXIMIZEDSIZE" or "WORLDMAPSIZE", nil)
				end

				Apply()
			end
		else
			StopSizing()
		end

		if grip:IsMouseOver() then
			MAP_SIZE.ShowTooltip()
		elseif GameTooltip:IsOwned(grip) then
			GameTooltip:Hide()
		end
	end)

	grip:Hide()
end

local function HookDrag(region)
	MAP_SIZE.dragRegions = MAP_SIZE.dragRegions or {}
	if region == nil or region.RegisterForDrag == nil then return end
	local name = tostring(region:GetDebugName())
	if not region:IsMouseEnabled() then
		MAP_SIZE.dragRegions[#MAP_SIZE.dragRegions + 1] = name .. " = no mouse"
		return
	end
	local blizzard = region == WorldMapTitleButton and region:GetScript("OnDragStart") == WorldMapTitleButton_OnDragStart
	if not blizzard and (region:GetScript("OnDragStart") or region:GetScript("OnDragStop")) then
		MAP_SIZE.dragRegions[#MAP_SIZE.dragRegions + 1] = name .. " = foreign drag script"
		foreignMove = true
		return
	end
	MAP_SIZE.dragRegions[#MAP_SIZE.dragRegions + 1] = name .. " = hooked"
	region:RegisterForDrag("LeftButton")
	region:HookScript("OnDragStart", OnDragStart)
	region:HookScript("OnDragStop", OnDragStop)
end

function MapUtils:PrintWorldMapMoveDebug()
	local mover = _G["WorldMapFrameMove"]
	local moverText = mover == nil and "nil" or (mover == MapUtils.worldMapMover and "MapUtils" or "other")
	print("|cff00ccffMapUtils move|r ready", ready, "foreign", foreign, "foreignMove", foreignMove, "dragging", dragging, "moveEnabled", MoveEnabled(), "setting", IsEnabled("WORLDMAPMOVE"), "oneForAll", MapUtils:IsWorldMapByOneForAll())
	print("|cff00ccffMapUtils move|r movable", frame:IsMovable(), "scale", frame:GetScale(), "lastScale", lastScale, "maximized", IsMaximized(), "fullscreen", MapUtils:IsWorldMapFullscreen(), "mover", moverText, "lastDrag", MAP_SIZE.dragNote)
	local w, h = GetUnitSize()
	local s = frame:GetScale()
	local left, top = GetPos()
	print("|cff00ccffMapUtils move|r size", string.format("%.0fx%.0f", frame:GetWidth(), frame:GetHeight()), "onScreen", string.format("%.0fx%.0f", w * s, h * s), "screen", string.format("%.0fx%.0f", UIParent:GetWidth(), UIParent:GetHeight()), "pos", tostring(left), tostring(top), "clamped", frame:IsClampedToScreen(), "insets", frame:GetClampRectInsets())
	for _, line in ipairs(MAP_SIZE.dragRegions or {}) do
		print("|cff00ccffMapUtils move|r region", line)
	end

	local foci = GetMouseFoci and GetMouseFoci() or {GetMouseFocus and GetMouseFocus()}
	for _, focus in ipairs(foci) do
		local ok, name, drag = pcall(function() return tostring(focus:GetDebugName()), focus.GetScript ~= nil and focus:GetScript("OnDragStart") ~= nil end)
		print("|cff00ccffMapUtils move|r mouse", ok and name or "?", "drag", ok and tostring(drag) or "?")
	end
	if MapUtils.GetForeignOverlayDebugInfo ~= nil then print("|cff00ccffMapUtils move|r", MapUtils:GetForeignOverlayDebugInfo()) end
end

function MapUtils:PrintFadeDebug()
	MapUtils:PrintWorldMapMoveDebug()
	if fader ~= nil then fader:Debug("WorldMap") end
	if MapUtils.PrintBattlefieldFadeDebug ~= nil then MapUtils:PrintBattlefieldFadeDebug() end
end

function MapUtils:IsWorldMapByOneForAll()
	return frame ~= nil and frame.ofaMovable == true
end

function MapUtils:IsWorldMapByDaylight()
	local daylight = _G["DaylightUI"]
	if type(daylight) ~= "table" or type(daylight.GetModule) ~= "function" then return false end
	local ok, skins = pcall(daylight.GetModule, daylight, "Skins", true)
	if not ok or type(skins) ~= "table" or skins.enabled ~= true or type(skins.db) ~= "table" then return false end

	return type(skins.db.packs) ~= "table" or skins.db.packs.system ~= false
end

function MapUtils:IsSimpleMapFrameByLeatrix()
	if not MapUtils:IsAddOnActive("Leatrix_Maps") then return false end
	if type(LeaMapsDB) == "table" and LeaMapsDB["SimpleMapFrame"] == "Off" then return false end
	if MapUtils:IsAddOnActive("ElvUI") and type(_G["ElvUI"]) == "table" then
		local elv = _G["ElvUI"][1]
		if type(elv) == "table" and type(elv.private) == "table" and type(elv.private.skins) == "table" and type(elv.private.skins.blizzard) == "table" and elv.private.skins.blizzard.enable and elv.private.skins.blizzard.worldmap then return false end
	end

	return true
end

local NATIVE_BOX = {
	["inset"] = 0.14,
	["fill"] = 0.1,
	["edge"] = 0.45
}
function MapUtils:GetWorldMapBoxSource()
	local arrow = frame.BorderFrame and frame.BorderFrame.MaximizeMinimizeFrame or frame.MaximizeMinimizeFrame
	if arrow == nil then return nil end
	local source = arrow.MaximizeButton
	if source == nil or not source:IsShown() then source = arrow.MinimizeButton or source end

	return source
end

function MapUtils:GetWorldMapBoxGap()
	local source = self:GetWorldMapBoxSource()
	local close = WorldMapFrameCloseButton or frame.BorderFrame and frame.BorderFrame.CloseButton
	if source ~= nil and close ~= nil and close:GetLeft() ~= nil and source:GetRight() ~= nil then return max(0, close:GetLeft() - source:GetRight()) end

	return 2
end

function NATIVE_BOX.Copy(target, texture)
	if texture == nil or not texture:IsShown() or texture:GetAlpha() <= 0 then return false end
	local atlas = texture.GetAtlas ~= nil and texture:GetAtlas() or nil
	if type(atlas) == "string" and atlas ~= "" then
		target:SetAtlas(atlas)
	else
		local file = texture:GetTexture()
		if file == nil then return false end
		target:SetTexture(file)
		target:SetTexCoord(texture:GetTexCoord())
	end

	target:SetVertexColor(texture:GetVertexColor())
	if texture.IsDesaturated ~= nil then target:SetDesaturated(texture:IsDesaturated()) end

	return true
end

function NATIVE_BOX.Layout(button)
	local box = button.mapUtilsBox
	if box == nil then return end
	local w, h = button:GetSize()
	local x, y = 1, 1
	if box.copied then x, y = floor(w * NATIVE_BOX.inset + 0.5), floor(h * NATIVE_BOX.inset + 0.5) end
	box.fill:ClearAllPoints()
	box.fill:SetPoint("TOPLEFT", button, "TOPLEFT", x, -y)
	box.fill:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -x, y)
end

function MapUtils:SetNativeBox(button, on, pressed)
	local box = button.mapUtilsBox
	if box == nil then
		if not on then return end
		box = {}
		box.face = button:CreateTexture(nil, "BACKGROUND")
		box.face:SetAllPoints(button)
		box.fill = button:CreateTexture(nil, "BORDER")
		box.fill:SetColorTexture(NATIVE_BOX.fill, NATIVE_BOX.fill, NATIVE_BOX.fill, 1)
		box.edges = {}
		for _, points in ipairs({{"TOPLEFT", "TOPRIGHT", true}, {"BOTTOMLEFT", "BOTTOMRIGHT", true}, {"TOPLEFT", "BOTTOMLEFT", false}, {"TOPRIGHT", "BOTTOMRIGHT", false}}) do
			local edge = button:CreateTexture(nil, "BORDER", nil, 1)
			edge:SetColorTexture(NATIVE_BOX.edge, NATIVE_BOX.edge, NATIVE_BOX.edge, 1)
			edge:SetPoint(points[1], button, points[1])
			edge:SetPoint(points[2], button, points[2])
			if points[3] then
				edge:SetHeight(1)
			else
				edge:SetWidth(1)
			end

			tinsert(box.edges, edge)
		end

		button.mapUtilsBox = box
		button:HookScript("OnSizeChanged", NATIVE_BOX.Layout)
	end

	box.copied = false
	if on then
		local source = self:GetWorldMapBoxSource()
		local texture = source and (pressed and source:GetPushedTexture() or source:GetNormalTexture())
		box.copied = NATIVE_BOX.Copy(box.face, texture)
		if not box.copied and pressed and source ~= nil then box.copied = NATIVE_BOX.Copy(box.face, source:GetNormalTexture()) end
	end

	box.face:SetShown(on and box.copied)
	box.fill:SetShown(on)
	for _, edge in ipairs(box.edges) do
		edge:SetShown(on and not box.copied)
	end

	NATIVE_BOX.Layout(button)
end

function MapUtils:GetWorldMapMover()
	if MapUtils:IsAddOnActive("OneForAll") then return "OneForAll" end

	return nil
end

function MapUtils:SyncWorldMapMover()
	local take = MoveEnabled() and MapUtils:IsAddOnActive("ClassicUIForever")
	local mover = MapUtils.worldMapMover
	if take and _G["WorldMapFrameMove"] == nil then
		if mover == nil then
			mover = CreateFrame("Frame")
			mover:Hide()
			MapUtils.worldMapMover = mover
		end

		_G["WorldMapFrameMove"] = mover
	elseif not take and mover ~= nil and _G["WorldMapFrameMove"] == mover then
		_G["WorldMapFrameMove"] = nil
	end
end

function MapUtils:RefreshWorldMapFrame()
	MapUtils:SyncWorldMapMover()
	Apply()
	MAP_SIZE.LayoutBorder()
	if MapUtils.IsSimpleMapFrameActive ~= nil and MapUtils:IsSimpleMapFrameActive() and MapUtils.RefreshSimpleMapFrame ~= nil then MapUtils:RefreshSimpleMapFrame() end
	if fader ~= nil then fader:Reset() end
end

function MapUtils:HasWorldMapFullscreen()
	local arrow = frame ~= nil and (frame.BorderFrame and frame.BorderFrame.MaximizeMinimizeFrame or frame.MaximizeMinimizeFrame)

	return arrow ~= nil and arrow.Maximize ~= nil and arrow.Minimize ~= nil and frame.IsMaximized ~= nil and frame.SynchronizeDisplayState ~= nil
end

function MapUtils:IsWorldMapFullscreen()
	return IsMaximized() and MapUtils:HasWorldMapFullscreen() and (MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("MAPWINDOW")) and type(MAUTTAB) == "table" and MAUTTAB["WORLDMAPMAXIMIZEFULLSCREEN"] == true
end

function MapUtils:IsClassicWorldMapSkinned()
	return frame ~= nil and frame.BorderFrame ~= nil and frame.BorderFrame.fcui ~= nil and MapUtils:IsAddOnActive("ClassicUIForever")
end

if frame ~= nil then
	if frame.BlackoutFrame ~= nil then
		frame.BlackoutFrame:SetAlpha(0)
		frame.BlackoutFrame:EnableMouse(false)
	end
	CreateGrip()
	MAP_SIZE.InstallSizeFallback()
	hooksecurefunc(frame, "SetPoint", OnBlizzardPoint)
	if frame.UpdateMaximizedSize ~= nil then
		hooksecurefunc(frame, "UpdateMaximizedSize", function()
			if not applying and sizing == nil and not fullscreenApplied and not MAP_SIZE.maximizedCustom and IsMaximized() then
				MAP_SIZE.CaptureMaximizedDefault(frame:GetWidth(), frame:GetHeight())
			end
			if IsMaximized() then
				Apply()
				MAP_SIZE.LayoutBorder()
			end
		end)
	end
	if frame.SynchronizeDisplayState ~= nil then
		hooksecurefunc(frame, "SynchronizeDisplayState", function()
			if not IsMaximized() then
				fullscreenApplied = false
				fullscreenRestore = nil
			end
			if IsMaximized() then
				MAP_SIZE.maximizedCustom = false
			else
				MAP_SIZE.custom = false
			end
			Apply()
			MAP_SIZE.LayoutBorder()
			C_Timer.After(0, function()
				MAP_SIZE.LayoutBorder()
				MAP_SIZE.ResolveLayout()
			end)
			C_Timer.After(0.1, MAP_SIZE.ResolveLayout)
		end)
	end
	frame:HookScript("OnShow", function()
		MapUtils:InstallCombatPins()
		Apply()
		MAP_SIZE.LayoutBorder()
		MAP_SIZE.CheckCanvas()
		if MAP_SIZE.canvasPending then C_Timer.After(0, MAP_SIZE.CheckCanvas) end
		C_Timer.After(0, MAP_SIZE.ResolveLayout)
		C_Timer.After(0.1, MAP_SIZE.ResolveLayout)
	end)
	if frame.ScrollContainer ~= nil then frame.ScrollContainer:HookScript("OnSizeChanged", MAP_SIZE.CheckCanvas) end
	frame:HookScript("OnSizeChanged", function(_, w, h)
		if not applying and sizing == nil and IsMaximized() and not fullscreenApplied and not MAP_SIZE.maximizedCustom then
			MAP_SIZE.CaptureMaximizedDefault(w, h)
		end
		Apply()
	end)
	if frame.OnFrameSizeChanged ~= nil then hooksecurefunc(frame, "OnFrameSizeChanged", function() MapUtils:LayoutQuestDetails() end) end
	if frame.SidePanelToggle ~= nil then
		for _, button in ipairs({frame.SidePanelToggle.OpenButton, frame.SidePanelToggle.CloseButton}) do
			for _, region in ipairs({button:GetRegions()}) do
				local atlas = region.GetAtlas and region:GetAtlas()
				if type(atlas) == "string" and atlas:find("MapCornerShadow", 1, true) then
					region:SetAlpha(0)
					region:Hide()
				end
			end
		end
	end

	if QuestMapFrame ~= nil then
		QuestMapFrame:HookScript("OnShow", function()
			UpdateGrip()
			if MAP_SIZE.custom and MapUtils:IsSimpleMapFrameByLeatrix() then
				C_Timer.After(0, function() MapUtils:LayoutQuestDetails() end)
			end
		end)
		QuestMapFrame:HookScript("OnHide", UpdateGrip)
	end

	if QuestScrollFrame ~= nil and QuestScrollFrame.ResizeBackground ~= nil and QuestScrollFrame.Background ~= nil then hooksecurefunc(QuestScrollFrame, "ResizeBackground", MAP_SIZE.StretchQuestBackground) end
	fader = MapUtils:CreateMoveFader(
		frame,
		{
			["isEnabled"] = function() return PlayerMovementFrameFader ~= nil or ((MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("MAPWINDOW")) and type(MAUTTAB) == "table" and MAUTTAB["WORLDMAPFADE"] ~= false) end,
			["getOpacity"] = function()
				if (MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("MAPWINDOW")) or type(MAUTTAB) ~= "table" or MAUTTAB["WORLDMAPFADE"] == false then return 100 end

				return MAUTTAB["WORLDMAPFADEOPACITY"]
			end,
			["hookSetAlpha"] = true,
			["isBusy"] = function() return dragging or sizing ~= nil end
		}
	)
	frame:HookScript("OnHide", OnDragStop)
	local loader = CreateFrame("FRAME")
	MapUtils:RegisterEvent(loader, "PLAYER_LOGIN")
	MapUtils:RegisterEvent(loader, "DISPLAY_SIZE_CHANGED")
	MapUtils:RegisterEvent(loader, "UI_SCALE_CHANGED")
	MapUtils:RegisterEvent(loader, "PLAYER_REGEN_ENABLED")
	loader:SetScript(
		"OnEvent",
		function(_, event)
			if event == "PLAYER_REGEN_ENABLED" then
				if ready and MAP_SIZE.combatPending then
					MAP_SIZE.combatPending = nil
					if frame:IsShown() then
						Apply()
						MAP_SIZE.LayoutBorder()
					end
				end

				return
			end

			if event ~= "PLAYER_LOGIN" then
				if ready and frame:IsShown() and MapUtils:IsWorldMapFullscreen() then Apply() end
				return
			end
			MAUTTAB = MAUTTAB or {}
			HookDrag(frame)
			for _, key in ipairs(dragRegions) do
				HookDrag(frame[key])
			end

			if frame.BorderFrame ~= nil then HookDrag(frame.BorderFrame.TitleContainer) end
			HookDrag(WorldMapTitleButton)
			MapUtils:SyncWorldMapMover()
			ready = true
			if frame:IsShown() then Apply() end
		end
	)
end

local WheelZoom = {
	installDelay = 3,
	container = WorldMapFrame and WorldMapFrame.ScrollContainer,
	zoomMethods = {"InstantPanAndZoom", "SetZoomTarget", "ZoomIn", "ZoomOut"},
}
WheelZoom.disabledByBlizzard = WheelZoom.container ~= nil and nop ~= nil and WheelZoom.container:GetScript("OnMouseWheel") == nop
function MapUtils:IsWorldMapWheelZoomAvailable()
	return WheelZoom.disabledByBlizzard == true
end

function WheelZoom.MarkForeign()
	if not WheelZoom.own then WheelZoom.foreignTime = GetTime() end
end

function WheelZoom.Apply()
	local pending = WheelZoom.pending
	WheelZoom.pending = nil
	if MapUtils.smoothZoomTaintFree then return end
	local container = WheelZoom.container
	if pending == nil or not container:IsVisible() or type(container.zoomLevels) ~= "table" or container.zoomLevels[1] == nil then return end
	if WheelZoom.foreignTime ~= nil and WheelZoom.foreignTime >= pending.time then return end
	if math.abs(container:GetCanvasScale() - pending.scale) > SCALE_EPSILON then return end
	local zoomOut, zoomIn = container:GetCurrentZoomRange()
	local target = pending.delta > 0 and zoomIn or zoomOut
	if target == nil or math.abs(target - container:GetCanvasScale()) <= SCALE_EPSILON then return end
	WheelZoom.own = true
	container:InstantPanAndZoom(target, pending.x, pending.y)
	WheelZoom.own = false
end

function MapUtils:GetFollowZoomAnchor(container)
	if MapUtils.GetFollowUnit == nil or container.mapID == nil or C_Map.GetPlayerMapPosition == nil then return nil end
	local unit = MapUtils:GetFollowUnit()
	if unit == nil then return nil end
	local pos = C_Map.GetPlayerMapPosition(container.mapID, unit)
	if pos == nil then return nil end
	local x, y = pos:GetXY()
	if x == nil or y == nil or MapUtils:IsSecret(x) or MapUtils:IsSecret(y) or (x == 0 and y == 0) or x < 0 or x > 1 or y < 0 or y > 1 then return nil end

	return x, y
end

function MapUtils:GetZoomAnchor(container)
	local x, y = MapUtils:GetFollowZoomAnchor(container)
	if x ~= nil then return x, y end

	return container:GetNormalizedCursorPosition()
end

function WheelZoom.OnMouseWheel(container, delta)
	if not IsEnabled("WORLDMAPZOOM") or MapUtils:IsOneMap() or type(container.zoomLevels) ~= "table" or container.zoomLevels[1] == nil then return end
	if WheelZoom.foreignTime == GetTime() then return end
	WheelZoom.userChangedView = true
	local x, y = MapUtils:GetZoomAnchor(container)
	WheelZoom.pending = {
		["delta"] = delta,
		["x"] = x,
		["y"] = y,
		["time"] = GetTime(),
		["scale"] = container:GetCanvasScale(),
	}
	C_Timer.After(0, WheelZoom.Apply)
end

function WheelZoom.Install()
	if WheelZoom.installed or not WheelZoom.disabledByBlizzard then return end
	local container = WheelZoom.container
	if container:GetScript("OnMouseWheel") ~= nop then return end
	WheelZoom.installed = true
	for _, method in ipairs(WheelZoom.zoomMethods) do
		if type(container[method]) == "function" then hooksecurefunc(container, method, MapUtils.Profile("mapframe WheelZoom MarkForeign", WheelZoom.MarkForeign)) end
	end

	container:EnableMouseWheel(true)
	container:HookScript("OnMouseWheel", WheelZoom.OnMouseWheel)
end

if WheelZoom.disabledByBlizzard then
	WheelZoom.loader = CreateFrame("Frame")
	WheelZoom.loader:RegisterEvent("PLAYER_LOGIN")
	WheelZoom.loader:SetScript("OnEvent", function(sel)
		sel:UnregisterAllEvents()
		C_Timer.After(WheelZoom.installDelay, WheelZoom.Install)
	end)
end

local MapLevelZoom = {
	cooldown = 0.3,
	lastSwitch = 0,
	fillShare = 0.9,
}

function MapLevelZoom.OnUpdate(container)
	local snap = MapLevelZoom.snap
	if snap == nil then
		snap = {}
		MapLevelZoom.snap = snap
	end

	snap.mapID = container.mapID
	if not MapUtils.smoothZoomTaintFree then
		snap.scale = container:GetCanvasScale()
		snap.target = container.targetScale

		return
	end

	snap.scale = MapUtils:GetCanvasScale(container)
	snap.target = MapUtils:GetCanvasTargetScale(container)
end

function MapLevelZoom.AtScale(snap, scale)
	return scale ~= nil and snap.target ~= nil and math.abs(snap.scale - scale) <= SCALE_EPSILON and math.abs(snap.target - snap.scale) <= SCALE_EPSILON
end

function MapLevelZoom.ChildAtCursor(container, mapID)
	local x, y = MapUtils:GetZoomAnchor(container)
	if x == nil or y == nil then return nil end
	local info = C_Map.GetMapInfoAtPosition(mapID, x, y)
	if info and info.mapID ~= mapID then return info.mapID end

	return nil
end

function MapLevelZoom.FillsView(container, snap, child, mapID)
	local left, right, top, bottom = C_Map.GetMapRectOnMap(child, mapID)
	if left == nil or right == nil or top == nil or bottom == nil then return false end
	local childWidth, childHeight = container.Child:GetSize()
	local scale = math.max(snap.scale, snap.target or snap.scale)
	if childWidth == nil or childHeight == nil or childWidth <= 0 or childHeight <= 0 or scale <= 0 then return false end
	local viewWidth = container:GetWidth() / scale / childWidth
	local viewHeight = container:GetHeight() / scale / childHeight
	if viewWidth <= 0 or viewHeight <= 0 then return false end

	return math.max((right - left) / viewWidth, (bottom - top) / viewHeight) >= MapLevelZoom.fillShare
end

function MapLevelZoom.Target(container, snap, delta)
	local mapID = snap.mapID
	local info = C_Map.GetMapInfo(mapID)
	if info == nil then return nil end
	if delta < 0 then
		if not MapLevelZoom.AtScale(snap, container:GetScaleForMinZoom()) then return nil end
		if info.parentMapID and info.parentMapID > 0 then return info.parentMapID end

		return nil
	end

	local child = MapLevelZoom.ChildAtCursor(container, mapID)
	if child == nil then return nil end
	if WheelZoom.installed and not IsEnabled("WORLDMAPZOOM") then return child end
	if MapLevelZoom.AtScale(snap, container:GetScaleForMaxZoom()) or MapLevelZoom.FillsView(container, snap, child, mapID) then return child end

	return nil
end

function MapLevelZoom.OnMouseWheel(container, delta)
	if MapUtils:IsGamepadUI() then return end
	local snap = MapLevelZoom.snap
	if snap == nil or snap.mapID == nil or snap.mapID ~= container.mapID or type(container.zoomLevels) ~= "table" or container.zoomLevels[1] == nil then return end
	if not MapUtils:IsOneMap() or InCombatLockdown() then return end
	if MapUtils.IsZoneDetailMap ~= nil and MapUtils:IsZoneDetailMap(container.mapID) then return end
	if delta < 0 and MapUtils.GetZoneDetailCityZone ~= nil and MapUtils:GetZoneDetailCityZone(container.mapID) ~= nil then return end
	if GetTime() - MapLevelZoom.lastSwitch < MapLevelZoom.cooldown then return end
	if MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown() then return end
	local target = MapLevelZoom.Target(container, snap, delta)
	if target == nil or C_Map.GetMapInfo(target) == nil then return end
	WheelZoom.userChangedView = true
	MapLevelZoom.lastSwitch = GetTime()
	WheelZoom.pending = nil
	MapUtils:SetWorldMapID(target)
end

local SmoothZoom = {
	extents = {time = 0},
	extentsInterval = 0.5,
	factor = 1.22,
	spaceZoom = 12,
	zoneZoom = 6,
	maxTilePixels = 1400,
	cityMaxTilePixels = 2400,
	tileFullMargin = 1.15,
	panEdge = 0.3,
	panOpenShare = 0.55,
	worldRoomZoom = 2,
	worldMapID = 947,
	enterArea = 1.5,
	leaveArea = 2.0,
	enterContinentArea = 1.1,
	cityEnterShare = 0.25,
	cityLeaveShare = 0.2,
	cityCoreShare = 0.5,
	cityZoomCoreShare = 0.85,
	zoneEnterCover = 0.95,
	zoneSwitchLead = 0.25,
	zoneSampleGrid = 5,
	leaveContinentArea = 1.8,
	minZoomPick = 1.02,
	checkInterval = 0.1,
	lastCheck = 0,
	speed = 13,
	snapLog = 0.008,
	settleEpsilon = 0.0005,
	centerDuration = 0.6,
	pinZoomRange = 150,
	taintFree = MapUtils:IsForever(),
	nearbyRadii = {0.05, 0.125},
	strataOrder = {"BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP"},
	strataRank = {
		["BACKGROUND"] = 1,
		["LOW"] = 2,
		["MEDIUM"] = 3,
		["HIGH"] = 4,
		["DIALOG"] = 5,
		["FULLSCREEN"] = 6,
		["FULLSCREEN_DIALOG"] = 7,
		["TOOLTIP"] = 8,
	},
}

MapUtils.smoothZoomTaintFree = SmoothZoom.taintFree

function MapUtils:IsOneMap()
	local db = MAUTTAB
	if type(db) ~= "table" then return false end
	local v = db["ONEMAP"]
	if v == nil then
		db["ONEMAP"] = true
		v = true
	end

	return v == true and db["MOD_MAPWINDOW"] ~= false
end

function SmoothZoom.IsTaintFree()
	return SmoothZoom.taintFree
end

function SmoothZoom.GetScale(container)
	if container == nil then return nil end
	if SmoothZoom.taintFree and container.Child ~= nil then return container.Child:GetScale() end

	return container:GetCanvasScale()
end

function SmoothZoom.GetScroll(container)
	if container == nil then return nil, nil end
	if SmoothZoom.taintFree and container.Child ~= nil then
		local scale = container.Child:GetScale()
		local childW, childH = container.Child:GetSize()
		local viewW, viewH = container:GetSize()
		if scale == nil or scale <= 0 or childW == nil or childW <= 0 or childH == nil or childH <= 0 then return nil, nil end

		return (container:GetHorizontalScroll() + viewW * 0.5 / scale) / childW, (container:GetVerticalScroll() + viewH * 0.5 / scale) / childH
	end

	return container:GetCurrentScrollX(), container:GetCurrentScrollY()
end

function MapUtils:GetCanvasScale(container)
	return SmoothZoom.GetScale(container or WheelZoom.container or (WorldMapFrame and WorldMapFrame.ScrollContainer))
end

function MapUtils:GetCanvasTargetScale(container)
	container = container or WheelZoom.container or (WorldMapFrame and WorldMapFrame.ScrollContainer)
	if container == nil then return nil end
	if SmoothZoom.taintFree then return SmoothZoom.anim and SmoothZoom.anim.target or SmoothZoom.GetScale(container) end

	return container.targetScale
end

function MapUtils:GetCanvasScroll(container)
	return SmoothZoom.GetScroll(container or WheelZoom.container or (WorldMapFrame and WorldMapFrame.ScrollContainer))
end

function MapUtils:GetCanvasCursorPosition(container)
	container = container or WheelZoom.container or (WorldMapFrame and WorldMapFrame.ScrollContainer)
	if container == nil then return nil, nil end
	if SmoothZoom.IsTaintFree() then
		local x, y = SmoothZoom.CanvasCursor(container)
		if x == nil or y == nil then return nil, nil end

		return Clamp(x, 0, 1), Clamp(y, 0, 1)
	end

	if container.GetNormalizedCursorPosition ~= nil then return container:GetNormalizedCursorPosition() end

	return nil, nil
end

function SmoothZoom.IsSpace(mapID)
	return mapID ~= nil and MapUtils.IsZoneDetailMap ~= nil and MapUtils:IsZoneDetailMap(mapID)
end

function SmoothZoom.CanSwitch(container)
	if not MapUtils:IsOneMap() or InCombatLockdown() or not SmoothZoom.HasZoomLevels(container) then return false end
	if MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown() then return false end

	return SmoothZoom.IsSpace(container.mapID)
end

function SmoothZoom.GetParent(mapID)
	local info = C_Map.GetMapInfo(mapID)
	local parent = info and info.parentMapID
	if parent == nil or parent <= 0 or not SmoothZoom.IsSpace(parent) then return nil end

	return parent
end

function SmoothZoom.GetFitOnHost(container, mapID)
	local hostLeft, hostRight, hostTop, hostBottom = MapUtils:GetZoneDetailSpaceRect(container.mapID)
	if hostLeft == nil or mapID == nil or hostRight <= hostLeft or hostBottom <= hostTop then return nil end
	local left, right, top, bottom = SmoothZoom.RectOn(mapID, MapUtils:GetZoneDetailSpace(container.mapID))
	local width, height = container.Child:GetSize()
	if left == nil or right <= left or bottom <= top or width == nil or width <= 0 or height == nil or height <= 0 then return nil end

	return math.min(container:GetWidth() / ((right - left) * (hostRight - hostLeft) * width), container:GetHeight() / ((bottom - top) * (hostBottom - hostTop) * height))
end

function SmoothZoom.GetSpaceFit(container)
	return SmoothZoom.GetFitOnHost(container, MapUtils:GetZoneDetailSpace(container.mapID))
end

function SmoothZoom.HasZoomLevels(container)
	return container ~= nil and type(container.zoomLevels) == "table" and container.zoomLevels[1] ~= nil
end

function SmoothZoom.GetBlizzMinScale(container)
	if not SmoothZoom.HasZoomLevels(container) or container.GetScaleForMinZoom == nil then return nil end

	return container:GetScaleForMinZoom()
end

function SmoothZoom.GetBlizzMaxScale(container)
	if not SmoothZoom.HasZoomLevels(container) or container.GetScaleForMaxZoom == nil then return nil end

	return container:GetScaleForMaxZoom()
end

function SmoothZoom.GetFitScale(container)
	if container == nil then return nil end
	local blizzMin = SmoothZoom.GetBlizzMinScale(container)
	if SmoothZoom.taintFree then
		local child = container.Child
		if child ~= nil then
			local childW, childH = child:GetSize()
			local viewW, viewH = container:GetSize()
			if childW ~= nil and childW > 0 and childH ~= nil and childH > 0 and viewW ~= nil and viewW > 0 and viewH ~= nil and viewH > 0 then
				local base = math.min(viewW / childW, viewH / childH)
				local blizzBase = container.baseScale
				if blizzMin ~= nil and blizzMin > 0 and blizzBase ~= nil and blizzBase > 0 and blizzBase < math.huge then return base * (blizzMin / blizzBase) end

				return base
			end
		end
	end

	return blizzMin
end

function SmoothZoom.GetNativeMaxScale(container)
	if container == nil then return nil end
	local blizzMax = SmoothZoom.GetBlizzMaxScale(container)
	if SmoothZoom.taintFree and blizzMax ~= nil and blizzMax > 0 then
		local blizzMin = SmoothZoom.GetBlizzMinScale(container)
		local fit = SmoothZoom.GetFitScale(container)
		if blizzMin ~= nil and blizzMin > 0 and fit ~= nil and fit > 0 then return blizzMax * (fit / blizzMin) end
	end

	return blizzMax
end

function SmoothZoom.GetCityLeaveScale(container)
	local minScale = SmoothZoom.GetFitScale(container)
	if minScale ~= nil and SmoothZoom.IsSpace(container.mapID) then return minScale * math.sqrt(SmoothZoom.cityLeaveShare) end

	return minScale
end

function SmoothZoom.GetMinScale(container)
	local minScale = SmoothZoom.GetFitScale(container)
	if MapUtils.GetZoneDetailCityZone ~= nil and MapUtils:GetZoneDetailCityZone(container.mapID) ~= nil then return SmoothZoom.GetCityLeaveScale(container) end
	if not SmoothZoom.IsSpace(container.mapID) then return minScale end
	local fit = SmoothZoom.GetSpaceFit(container)
	if fit == nil or fit <= 0 then return minScale end
	if minScale == nil then return fit end

	return math.min(minScale, fit)
end

function SmoothZoom.GetTargetTilePixels(mapID)
	local isCity = mapID ~= nil and MapUtils.GetZoneDetailCityZone ~= nil and MapUtils:GetZoneDetailCityZone(mapID) ~= nil
	local target = isCity and SmoothZoom.cityMaxTilePixels or SmoothZoom.maxTilePixels
	if mapID ~= nil and MapUtils.GetZoneDetailTileFullPixels ~= nil then
		local full = MapUtils:GetZoneDetailTileFullPixels(mapID)
		if full ~= nil and full > 0 then target = math.max(target, full * SmoothZoom.tileFullMargin) end
	end

	return target
end

function SmoothZoom.GetDeepestScale(container, x, y)
	local host = container.mapID
	local left, right, top, bottom = MapUtils:GetZoneDetailSpaceRect(host)
	local sx, sy = SmoothZoom.GetScroll(container)
	x, y = x or sx, y or sy
	if left == nil or x == nil or y == nil or right <= left or bottom <= top then return nil end
	local space = MapUtils:GetZoneDetailSpace(host)
	local preferred = MapUtils:GetZoneDetailContinent(host)
	local continent, zone = SmoothZoom.ContinentAt(space, (x - left) / (right - left), (y - top) / (bottom - top), preferred, host)
	if continent == nil then continent = preferred or MapUtils:GetZoneDetailContinents(space)[1] end
	local hostIsCity = MapUtils.GetZoneDetailCityZone ~= nil and MapUtils:GetZoneDetailCityZone(host) ~= nil
	local targetMapID = hostIsCity and x >= 0 and x <= 1 and y >= 0 and y <= 1 and host or (zone ~= nil and zone.mapID) or host
	local perScale = MapUtils.GetZoneDetailTilePixelsPerScale ~= nil and MapUtils:GetZoneDetailTilePixelsPerScale(host, continent)
	if perScale ~= nil and perScale > 0 then return SmoothZoom.GetTargetTilePixels(targetMapID) / perScale end
	local deepest
	local function Raise(value)
		if type(value) == "number" and value > 0 and (deepest == nil or value > deepest) then deepest = value end
	end

	local continentFit = continent and SmoothZoom.GetFitOnHost(container, continent)
	Raise(continentFit and continentFit * SmoothZoom.spaceZoom)
	if zone ~= nil and zone.mapType == Enum.UIMapType.Zone and SmoothZoom.IsSpace(zone.mapID) then
		local zoneFit = SmoothZoom.GetFitOnHost(container, zone.mapID)
		Raise(zoneFit and zoneFit * SmoothZoom.zoneZoom)
	end

	return deepest
end

function SmoothZoom.GetMaxScale(container, x, y)
	local maxScale = SmoothZoom.GetNativeMaxScale(container)
	if not MapUtils:IsOneMap() then return maxScale end
	local mapID = container.mapID
	if SmoothZoom.IsSpace(mapID) then
		local deepest = SmoothZoom.GetDeepestScale(container, x, y)
		if deepest ~= nil then return maxScale ~= nil and math.max(maxScale, deepest) or deepest end
	end
	local perScale = MapUtils.GetZoneDetailTilePixelsPerScale ~= nil and MapUtils:GetZoneDetailTilePixelsPerScale(mapID) or nil
	if perScale ~= nil and perScale > 0 then
		local target = SmoothZoom.GetTargetTilePixels(mapID) / perScale

		return maxScale ~= nil and math.max(maxScale, target) or target
	end
	local info = mapID and C_Map.GetMapInfo(mapID)
	local zone = info and info.mapType == Enum.UIMapType.Zone
	if mapID == 1458 or SmoothZoom.IsSpace(mapID) then
		local zoom = (zone or mapID == 1458) and SmoothZoom.zoneZoom or SmoothZoom.spaceZoom
		local fit = SmoothZoom.GetFitScale(container)
		if fit ~= nil then
			local target = fit * zoom
			maxScale = maxScale ~= nil and math.max(maxScale, target) or target
		end
	end

	return maxScale
end

function SmoothZoom.GetPanRect(mapID)
	return MapUtils:GetZoneDetailSpaceRect(mapID)
end

function SmoothZoom.PanRoom(share, openShare)
	local open = Clamp((1 - share) / (1 - (openShare or SmoothZoom.panOpenShare)), 0, 1)

	return 1 - (1 - open) * (1 - open)
end

function SmoothZoom.PanRange(low, high, half, room)
	local centre, size = (low + high) / 2, (high - low) / 2
	local reach = size >= half and size - half or (half - size) * room
	reach = reach + half * 2 * SmoothZoom.panEdge * room

	return centre - reach, centre + reach
end

function SmoothZoom.GetExtents(container, scale)
	local minX, maxX, minY, maxY = container:CalculateScrollExtentsAtScale(scale)
	if not MapUtils:IsOneMap() or container.mapID == nil or scale <= 0 then return minX, maxX, minY, maxY end
	local left, right, top, bottom = 0, 1, 0, 1
	local space = SmoothZoom.IsSpace(container.mapID)
	if space then left, right, top, bottom = SmoothZoom.GetPanRect(container.mapID) end
	local width, height = container.Child:GetSize()
	if left == nil or width == nil or width <= 0 or height == nil or height <= 0 then return minX, maxX, minY, maxY end
	local viewWidth, viewHeight = container:GetWidth(), container:GetHeight()
	local fit = space and SmoothZoom.GetSpaceFit(container)
	if type(fit) == "number" and fit > 0 then
		local halfWidth, halfHeight = viewWidth / 2 / (scale * width), viewHeight / 2 / (scale * height)
		local roomScale = scale
		local anim = SmoothZoom.anim
		if anim ~= nil and anim.mapID == container.mapID and anim.target ~= nil and anim.target > scale then roomScale = anim.target end
		local shareX, shareY = halfWidth * 2 / (right - left) * scale / roomScale, halfHeight * 2 / (bottom - top) * scale / roomScale
		local roomX, roomY
		if container.mapID == SmoothZoom.worldMapID then
			local minScale = SmoothZoom.GetMinScale(container)
			local open = (minScale ~= nil and minScale > 0 and roomScale ~= nil and roomScale > 0) and Clamp(math.log(roomScale / minScale) / math.log(SmoothZoom.worldRoomZoom), 0, 1) or 1
			roomX = 1 - (1 - open) * (1 - open)
			roomY = roomX
		else
			roomX = SmoothZoom.PanRoom(math.max(shareX, shareY))
			roomY = roomX
		end

		local lowX, highX = SmoothZoom.PanRange(left, right, halfWidth, roomX)
		local lowY, highY = SmoothZoom.PanRange(top, bottom, halfHeight, roomY)
		if container.mapID ~= SmoothZoom.worldMapID then
			local _, centreX, centreY = SmoothZoom.FitView(container, container.mapID)
			if centreX ~= nil then
				lowX, highX = math.min(lowX, centreX), math.max(highX, centreX)
				lowY, highY = math.min(lowY, centreY), math.max(highY, centreY)
			end
		end

		return lowX, highX, lowY, highY
	end
	local scaledWidth, scaledHeight = scale * width, scale * height
	local visibleSize = 10 / container:GetEffectiveScale()
	local visibleWidth = math.min(visibleSize, viewWidth, (right - left) * scaledWidth)
	local visibleHeight = math.min(visibleSize, viewHeight, (bottom - top) * scaledHeight)
	local offsetX = (viewWidth / 2 - visibleWidth) / scaledWidth
	local offsetY = (viewHeight / 2 - visibleHeight) / scaledHeight

	return left - offsetX, right + offsetX, top - offsetY, bottom + offsetY
end

function SmoothZoom.WidenExtents(container)
	if SmoothZoom.IsTaintFree() then return end
	if not MapUtils:IsOneMap() or container.mapID == nil then return end
	local scale = container:GetCanvasScale()
	local width, height = container:GetSize()
	local now = GetTime()
	local cache = SmoothZoom.extents
	if cache.mapID == container.mapID and cache.scale == scale and cache.width == width and cache.height == height and now - cache.time < SmoothZoom.extentsInterval and container.scrollXExtentsMin == cache[1] and container.scrollXExtentsMax == cache[2] and container.scrollYExtentsMin == cache[3] and container.scrollYExtentsMax == cache[4] then return end
	container.scrollXExtentsMin, container.scrollXExtentsMax, container.scrollYExtentsMin, container.scrollYExtentsMax = SmoothZoom.GetExtents(container, scale)
	cache.mapID, cache.scale, cache.width, cache.height, cache.time = container.mapID, scale, width, height, now
	cache[1], cache[2], cache[3], cache[4] = container.scrollXExtentsMin, container.scrollXExtentsMax, container.scrollYExtentsMin, container.scrollYExtentsMax
end

SmoothZoom.layerProxyScroll = {
	["GetCanvasScale"] = function() return SmoothZoom.layerProxyScale end,
	["GetNormalizedZoom"] = function() return SmoothZoom.layerProxyZoom end,
}
SmoothZoom.layerProxyMap = {
	["ScrollContainer"] = SmoothZoom.layerProxyScroll,
	["GetCanvas"] = function() return SmoothZoom.layerProxyCanvas end,
	["GetCanvasScale"] = function() return SmoothZoom.layerProxyScale end,
	["GetCanvasZoomPercent"] = function() return SmoothZoom.layerProxyZoom end,
	["GetGlobalPinScale"] = function() return SmoothZoom.layerProxyGlobalScale end,
	["GetMapID"] = function() return frame ~= nil and frame:GetMapID() or nil end,
}
SmoothZoom.layerProxyPin = {
	["GetMap"] = function() return SmoothZoom.layerProxyMap end,
}

function SmoothZoom.IsCanvasLayerPin(pin)
	if pin == nil or pin.normalizedX ~= nil or pin.normalizedY ~= nil or pin.x ~= nil or pin.y ~= nil then return false end
	local apply = pin.ApplyCurrentScale
	if type(apply) ~= "function" then return false end
	local baseApply = MapCanvasPinMixin and MapCanvasPinMixin.ApplyCurrentScale
	if baseApply ~= nil and apply == baseApply then return false end

	return true
end

SmoothZoom.hookedPins = setmetatable({}, {__mode = "k"})
SmoothZoom.hookedShadowMaps = setmetatable({}, {__mode = "k"})
SmoothZoom.hookedCustomPins = setmetatable({}, {__mode = "k"})
SmoothZoom.customPinState = setmetatable({}, {__mode = "k"})
SmoothZoom.selfScalingPins = setmetatable({}, {__mode = "k"})
SmoothZoom.maxContainerDepth = 6

function SmoothZoom.IsUnderCanvas(obj, canvas)
	if obj == nil or canvas == nil then return false end
	local cur = obj
	for _ = 0, SmoothZoom.maxContainerDepth do
		if cur == canvas then return true end
		cur = cur.GetParent ~= nil and cur:GetParent() or nil
		if cur == nil then return false end
	end

	return false
end

function SmoothZoom.GetAnchorFrameSize(anchorFrame, fallbackFrame)
	if anchorFrame ~= nil and anchorFrame.GetSize ~= nil then
		local w, h = anchorFrame:GetSize()
		if type(w) == "number" and w > 0 and type(h) == "number" and h > 0 then return anchorFrame, w, h end
	end
	if fallbackFrame ~= nil and fallbackFrame ~= anchorFrame and fallbackFrame.GetSize ~= nil then
		local w, h = fallbackFrame:GetSize()
		if type(w) == "number" and w > 0 and type(h) == "number" and h > 0 then return fallbackFrame, w, h end
	end

	return nil, nil, nil
end

function SmoothZoom.GetExternalPinCoords(pin)
	local px, py = pin.normalizedX, pin.normalizedY
	if type(px) == "number" and type(py) == "number" then return px, py end
	px, py = pin.x, pin.y
	if type(px) == "number" and type(py) == "number" then return px, py end
	px, py = pin.mapX, pin.mapY
	if type(px) == "number" and type(py) == "number" then return px, py end
	if type(pin.GetPosition) == "function" then
		local ok, gx, gy = pcall(pin.GetPosition, pin)
		if ok and type(gx) == "number" and type(gy) == "number" then return gx, gy end
	end

	return nil, nil
end

function SmoothZoom.PinIgnoresGlobalScale(pin)
	if pin.ignoreGlobalPinScale == true then return true end
	if pin.IsIgnoringGlobalPinScale ~= nil then
		local ok, ignored = pcall(pin.IsIgnoringGlobalPinScale, pin)
		if ok then return ignored == true end
	end

	return false
end

function SmoothZoom.IsOwnCanvasFrame(obj)
	return obj ~= nil and ((MapUtils.ownCanvasFrames ~= nil and MapUtils.ownCanvasFrames[obj] == true) or obj.canvasScale ~= nil)
end

function SmoothZoom.IsLeaMapsPin(pin)
	return pin ~= nil and pin.isLeaMapsPin == true
end

function SmoothZoom.GetBlizzardCanvasScale(container)
	local blizzScale = frame ~= nil and frame.GetCanvasScale ~= nil and frame:GetCanvasScale() or nil
	if type(blizzScale) == "number" and blizzScale > 0 then return blizzScale end
	blizzScale = SmoothZoom.GetBlizzMinScale(container)
	if type(blizzScale) == "number" and blizzScale > 0 then return blizzScale end

	return 1
end

function SmoothZoom.GetLeaMapsPinCoords(pin)
	local data = pin ~= nil and pin.data or nil
	if type(data) ~= "table" then return nil, nil end
	local x, y = data[2], data[3]
	if type(x) ~= "number" or type(y) ~= "number" then return nil, nil end

	return x / 100, y / 100
end

function SmoothZoom.IsCustomPin(pin, parent, parentW, parentH, canvas)
	if pin == nil or parent == nil or pin.owningMap == frame or SmoothZoom.IsOwnCanvasFrame(pin) or SmoothZoom.selfScalingPins[pin] then return false end
	if pin.IsForbidden ~= nil and pin:IsForbidden() then return false end
	if pin.SetPinSize ~= nil or pin.DrawBlob ~= nil or pin.SetBorderScalar ~= nil or pin.insetIndex ~= nil then return false end
	if type(pin.startScale) == "number" and type(pin.endScale) == "number" then return false end
	if SmoothZoom.IsCanvasLayerPin(pin) then return false end
	if pin.SetScale == nil or pin.GetScale == nil or pin.GetPoint == nil or pin.SetPoint == nil then return false end
	if SmoothZoom.IsLeaMapsPin(pin) then return true end
	if pin.GetObjectType ~= nil then
		local objType = pin:GetObjectType()
		if objType ~= "Frame" and objType ~= "Button" then return false end
	end

	if pin.GetNumPoints ~= nil and pin:GetNumPoints() ~= 1 then return false end
	local point, relTo, relPoint, offX, offY = pin:GetPoint(1)
	if point == nil or relTo == nil or relPoint == nil or type(offX) ~= "number" or type(offY) ~= "number" or MapUtils:AnySecret(offX, offY) then return false end
	if relTo ~= parent and relTo ~= canvas and not SmoothZoom.IsUnderCanvas(relTo, canvas) then return false end
	local refW, refH = parentW, parentH
	if (relTo ~= parent or type(refW) ~= "number" or MapUtils:IsSecret(refW) or refW <= 0 or type(refH) ~= "number" or MapUtils:IsSecret(refH) or refH <= 0) and relTo.GetSize ~= nil then refW, refH = relTo:GetSize() end
	if type(refW) ~= "number" or type(refH) ~= "number" or MapUtils:AnySecret(refW, refH) or refW <= 0 or refH <= 0 then return false end
	if pin.GetSize ~= nil then
		local w, h = pin:GetSize()
		if type(w) ~= "number" or type(h) ~= "number" or MapUtils:AnySecret(w, h) or w < 2 or h < 2 or w > 128 or h > 128 then return false end
		if w >= refW * 0.4 then return false end
		if h >= refH * 0.4 then return false end
	end

	if pin.GetNumRegions ~= nil and pin:GetNumRegions() <= 0 then return false end

	return true
end

function SmoothZoom.CaptureCustomPinAnchor(pin, state, parent, parentW, parentH, decodeScale, canvas)
	if SmoothZoom.IsLeaMapsPin(pin) then
		local px, py = SmoothZoom.GetLeaMapsPinCoords(pin)
		if px ~= nil and py ~= nil then
			local anchorFrame = SmoothZoom.GetAnchorFrameSize(parent, canvas) or parent
			state.point = "CENTER"
			state.relPoint = "TOPLEFT"
			state.normX = px
			state.normY = -py
			state.parent = anchorFrame

			return true
		end
	end

	if pin.GetNumPoints ~= nil and pin:GetNumPoints() ~= 1 then return false end
	local point, relTo, relPoint, offX, offY = pin:GetPoint(1)
	if point == nil or relTo == nil or relPoint == nil or type(offX) ~= "number" or type(offY) ~= "number" or MapUtils:AnySecret(offX, offY) then return false end
	if relTo ~= parent and relTo ~= canvas and not SmoothZoom.IsUnderCanvas(relTo, canvas) then return false end
	local anchorW, anchorH = parentW, parentH
	if (relTo ~= parent or type(anchorW) ~= "number" or MapUtils:IsSecret(anchorW) or anchorW <= 0 or type(anchorH) ~= "number" or MapUtils:IsSecret(anchorH) or anchorH <= 0) and relTo.GetSize ~= nil then anchorW, anchorH = relTo:GetSize() end
	if type(anchorW) ~= "number" or type(anchorH) ~= "number" or MapUtils:AnySecret(anchorW, anchorH) or anchorW <= 0 or anchorH <= 0 then return false end
	if type(decodeScale) ~= "number" or MapUtils:IsSecret(decodeScale) or decodeScale <= 0 then decodeScale = 1 end
	local cx, cy = offX * decodeScale, offY * decodeScale
	local curScale = pin.GetScale ~= nil and pin:GetScale() or nil
	if relPoint == "TOPLEFT" and type(curScale) == "number" and not MapUtils:IsSecret(curScale) and curScale > 0 and math.abs(curScale - decodeScale) > 0.0005 then
		local outA = cx < -anchorW * 0.15 or cx > anchorW * 1.15 or cy > anchorH * 0.15 or cy < -anchorH * 1.15
		if outA then
			local bx, by = offX * curScale, offY * curScale
			if bx >= -anchorW * 0.15 and bx <= anchorW * 1.15 and by <= anchorH * 0.15 and by >= -anchorH * 1.15 then
				cx, cy = bx, by
			end
		end
	end

	state.point = point
	state.relPoint = relPoint
	state.normX = cx / anchorW
	state.normY = cy / anchorH
	state.parent = relTo

	return true
end

function SmoothZoom.HookCustomPin(pin)
	if not SmoothZoom.taintFree or pin == nil or pin.SetScale == nil or SmoothZoom.hookedCustomPins[pin] then return end
	if pin.IsForbidden ~= nil and pin:IsForbidden() then return end
	SmoothZoom.hookedCustomPins[pin] = true
	hooksecurefunc(pin, "SetScale", function(self, newScale)
		if SmoothZoom.rescalingPin or SmoothZoom.selfScalingPins[self] or SmoothZoom.IsOwnCanvasFrame(self) then return end
		if type(newScale) ~= "number" or newScale <= 0 then return end
		local container = WheelZoom.container
		local blizzScale = SmoothZoom.GetBlizzardCanvasScale(container)
		local state = SmoothZoom.customPinState[self]
		local view = SmoothZoom.GetActiveView(container)
		if state ~= nil and not SmoothZoom.IsLeaMapsPin(self) and state.baseScale ~= nil and view ~= nil and state.lastMapID == view.mapID and math.abs(view.scale - blizzScale) > 0.05 and math.abs(newScale - (state.addonScale or 0)) > 0.01 and math.abs(newScale - (state.baseScale / view.scale)) <= 0.01 then
			if state.lastSelfScaleView ~= view.scale then
				state.selfScaleHits = (state.selfScaleHits or 0) + 1
				state.lastSelfScaleView = view.scale
			end

			if (state.selfScaleHits or 0) >= 2 then SmoothZoom.selfScalingPins[self] = true end

			return
		elseif state ~= nil then
			state.selfScaleHits = 0
			state.lastSelfScaleView = nil
		end

		if state == nil then
			state = {}
			SmoothZoom.customPinState[self] = state
		end

		state.sawAddonSetScale = true
		state.addonScale = newScale
		state.baseScale = newScale * blizzScale
		if view ~= nil then state.lastMapID = view.mapID end
		if view == nil then return end
		if InCombatLockdown() and self.IsProtected ~= nil and self:IsProtected() then return end
		SmoothZoom.RescaleSingleExternalPin(container, self, view.scale)
	end)
	if pin.SetSize ~= nil then
		hooksecurefunc(pin, "SetSize", function(self, newW, newH)
			if SmoothZoom.rescalingPin or SmoothZoom.selfScalingPins[self] or SmoothZoom.IsOwnCanvasFrame(self) then return end
			if type(newW) ~= "number" or type(newH) ~= "number" or newW <= 0 or newH <= 0 then return end
			local container = WheelZoom.container
			local state = SmoothZoom.customPinState[self]
			local view = SmoothZoom.GetActiveView(container)
			if state == nil or view == nil then return end
			if not state.sawAddonSetScale and state.lastMapID == view.mapID and state.lastW ~= nil and state.lastViewScale ~= nil and math.abs(view.scale - state.lastViewScale) > 0.05 and math.abs(newW - state.lastW) > 0.25 then
				local prevProd = state.lastW * state.lastViewScale
				local newProd = newW * view.scale
				if prevProd > 0 and math.abs(newProd - prevProd) <= prevProd * 0.03 then
					SmoothZoom.selfScalingPins[self] = true
					local restoreScale = state.addonScale or 1
					if type(restoreScale) == "number" and restoreScale > 0 and math.abs((self:GetScale() or 0) - restoreScale) > 0.0005 and not (InCombatLockdown() and self.IsProtected ~= nil and self:IsProtected()) then
						SmoothZoom.rescalingPin = true
						self:SetScale(restoreScale)
						SmoothZoom.rescalingPin = false
					end

					return
				end
			end

			state.lastW = newW
			state.lastViewScale = view.scale
			state.lastMapID = view.mapID
		end)
	end

	if pin.SetPoint ~= nil then
		hooksecurefunc(pin, "SetPoint", function(self)
			if SmoothZoom.rescalingPin or SmoothZoom.selfScalingPins[self] or SmoothZoom.IsOwnCanvasFrame(self) then return end
			local container = WheelZoom.container
			local state = SmoothZoom.customPinState[self]
			if state == nil then return end
			local parent = self.GetParent ~= nil and self:GetParent() or nil
			local canvas = container ~= nil and container.Child or nil
			if parent == nil or canvas == nil or not SmoothZoom.IsUnderCanvas(parent, canvas) then return end
			local parentW, parentH = parent:GetSize()
			if InCombatLockdown() and self.IsProtected ~= nil and self:IsProtected() then return end
			local addonScale = state.addonScale or 1
			if not SmoothZoom.CaptureCustomPinAnchor(self, state, parent, parentW, parentH, addonScale, canvas) then return end
			local anchorFrame, anchorW, anchorH = SmoothZoom.GetAnchorFrameSize(state.parent, canvas)
			if anchorFrame == nil then return end
			local view = SmoothZoom.GetActiveView(container)
			if view == nil then
				if type(state.addonScale) == "number" and state.addonScale > 0 and math.abs((self:GetScale() or 0) - state.addonScale) > 0.0005 then
					SmoothZoom.rescalingPin = true
					self:SetScale(state.addonScale)
					SmoothZoom.rescalingPin = false
				end

				return
			end

			local pinScale = state.baseScale ~= nil and (state.baseScale / view.scale) or self:GetScale()
			if type(pinScale) ~= "number" or pinScale <= 0 then return end
			local scaleDiff = math.abs((self:GetScale() or 0) - pinScale) > 0.0005
			local tx, ty = (anchorW * state.normX) / pinScale, (anchorH * state.normY) / pinScale
			local _, _, _, offsetX, offsetY = self:GetPoint(1)
			local posDiff = type(offsetX) ~= "number" or type(offsetY) ~= "number" or math.abs(offsetX - tx) > 0.05 or math.abs(offsetY - ty) > 0.05
			if scaleDiff or posDiff then
				SmoothZoom.rescalingPin = true
				if scaleDiff then self:SetScale(pinScale) end
				self:ClearAllPoints()
				self:SetPoint(state.point, anchorFrame, state.relPoint, tx, ty)
				SmoothZoom.rescalingPin = false
			end
		end)
	end
end

function SmoothZoom.RescaleCustomPin(pin, parent, parentW, parentH, scale, container, canvas)
	local state = SmoothZoom.customPinState[pin]
	if state == nil then
		local curScale = pin:GetScale()
		if type(curScale) ~= "number" or curScale <= 0 then return end
		local curW = pin.GetWidth ~= nil and pin:GetWidth() or nil
		local blizzScale = SmoothZoom.GetBlizzardCanvasScale(container)
		state = {
			["addonScale"] = curScale,
			["baseScale"] = curScale * blizzScale,
			["sawAddonSetScale"] = math.abs(curScale - 1) > 0.01,
			["lastW"] = type(curW) == "number" and curW > 0 and curW or nil,
			["lastViewScale"] = blizzScale,
			["lastMapID"] = container ~= nil and container.mapID or nil,
		}
		if not SmoothZoom.CaptureCustomPinAnchor(pin, state, parent, parentW, parentH, curScale, canvas) then return end
		SmoothZoom.customPinState[pin] = state
	elseif state.normX == nil or state.normY == nil or state.parent == nil or (canvas ~= nil and not SmoothZoom.IsUnderCanvas(state.parent, canvas)) then
		if not SmoothZoom.CaptureCustomPinAnchor(pin, state, parent, parentW, parentH, state.addonScale or pin:GetScale() or 1, canvas) then return end
	end

	SmoothZoom.HookCustomPin(pin)
	local pinScale = state.baseScale / scale
	if pinScale <= 0 then return end
	local scaleDiff = math.abs((pin:GetScale() or 0) - pinScale) > 0.0005
	local anchorFrame, anchorW, anchorH = SmoothZoom.GetAnchorFrameSize(state.parent, canvas or parent)
	local hasAnchor = anchorFrame ~= nil and state.normX ~= nil and state.normY ~= nil and state.point ~= nil and state.relPoint ~= nil
	local tx, ty
	local posDiff = false
	if hasAnchor then
		tx, ty = (anchorW * state.normX) / pinScale, (anchorH * state.normY) / pinScale
		if not scaleDiff and pin.GetPoint ~= nil then
			local _, _, _, offsetX, offsetY = pin:GetPoint(1)
			if type(offsetX) == "number" and type(offsetY) == "number" then
				posDiff = math.abs(offsetX - tx) > 0.05 or math.abs(offsetY - ty) > 0.05
			end
		end
	end

	if not scaleDiff and not posDiff then return end
	SmoothZoom.rescalingPin = true
	if scaleDiff then pin:SetScale(pinScale) end
	if hasAnchor then
		pin:ClearAllPoints()
		pin:SetPoint(state.point, anchorFrame, state.relPoint, tx, ty)
	end

	SmoothZoom.rescalingPin = false
end

function SmoothZoom.HookPinScale(pin, isExternal)
	if not SmoothZoom.taintFree or pin == nil or pin.SetScale == nil or SmoothZoom.hookedPins[pin] then return end
	if pin.IsForbidden ~= nil and pin:IsForbidden() then return end
	SmoothZoom.hookedPins[pin] = true
	hooksecurefunc(pin, "SetScale", function(self)
		if SmoothZoom.rescalingPin then return end
		local container = WheelZoom.container
		local view = SmoothZoom.GetActiveView(container)
		if view == nil then return end
		if InCombatLockdown() and self.IsProtected ~= nil and self:IsProtected() then return end
		if type(self.startScale) ~= "number" or type(self.endScale) ~= "number" or self.insetIndex ~= nil then return end
		if isExternal then
			SmoothZoom.RescaleSingleExternalPin(container, self, view.scale)
		else
			SmoothZoom.RescaleSingleBlizzardPin(container, self, view.scale)
		end
	end)
end

function SmoothZoom.HookShadowMap(owner)
	if not SmoothZoom.taintFree or type(owner) ~= "table" or owner == frame or SmoothZoom.hookedShadowMaps[owner] then return end
	if owner.IsForbidden ~= nil and owner:IsForbidden() then return end
	SmoothZoom.hookedShadowMaps[owner] = true
	local function OnShadowPin(_, pin)
		if SmoothZoom.rescalingPin or pin == nil then return end
		if pin.IsForbidden ~= nil and pin:IsForbidden() then return end
		if pin.SetScale ~= nil and not SmoothZoom.hookedPins[pin] then
			SmoothZoom.externalChildCount = nil
			SmoothZoom.HookPinScale(pin, true)
		end

		local container = WheelZoom.container
		local view = SmoothZoom.GetActiveView(container)
		if view == nil then return end
		SmoothZoom.RescaleSingleExternalPin(container, pin, view.scale)
	end

	if type(owner.RegisterPin) == "function" then hooksecurefunc(owner, "RegisterPin", OnShadowPin) end
	if type(owner.ApplyPinPosition) == "function" then hooksecurefunc(owner, "ApplyPinPosition", OnShadowPin) end
end

function SmoothZoom.RescaleCanvasLayerPin(pin, container, canvas, scale, zoomPercent, globalPinScale)
	if math.abs((pin:GetScale() or 1) - 1) > 0.0005 then
		SmoothZoom.rescalingPin = true
		pin:SetScale(1)
		SmoothZoom.rescalingPin = false
	end

	SmoothZoom.layerProxyScroll.zoomLevels = container ~= nil and container.zoomLevels or nil
	SmoothZoom.layerProxyCanvas = canvas
	SmoothZoom.layerProxyScale = scale
	SmoothZoom.layerProxyZoom = zoomPercent
	SmoothZoom.layerProxyGlobalScale = globalPinScale
	pcall(pin.ApplyCurrentScale, SmoothZoom.layerProxyPin)
end

function SmoothZoom.RescalePin(pin, canvas, canvasW, canvasH, scale, zoomPercent, globalPinScale)
	SmoothZoom.HookPinScale(pin)
	local pinScale = (1 / scale) * Lerp(pin.startScale, pin.endScale, Clamp((pin.scaleFactor or 1) * zoomPercent, 0, 1))
	if not (pin.IsIgnoringGlobalPinScale ~= nil and pin:IsIgnoringGlobalPinScale()) then pinScale = pinScale * globalPinScale end
	if pinScale <= 0 or math.abs((pin:GetScale() or 0) - pinScale) <= 0.0005 then return end
	SmoothZoom.rescalingPin = true
	pin:SetScale(pinScale)
	SmoothZoom.rescalingPin = false
	if pin.normalizedX == nil or pin.normalizedY == nil then return end
	local px, py = pin.normalizedX, pin.normalizedY
	if pin.GetNudgeVector ~= nil then
		local nx, ny = pin:GetNudgeVector()
		if nx ~= nil and ny ~= nil then
			local f = (pin.GetNudgeFactor and pin:GetNudgeFactor() or 0) * (pin.GetNudgeTargetFactor and pin:GetNudgeTargetFactor() or 0) * (pin.GetNudgeZoomFactor and pin:GetNudgeZoomFactor() or 0)
			px, py = px + nx * f, py + ny * f
		end
	end

	pin:ClearAllPoints()
	pin:SetPoint("CENTER", canvas, "TOPLEFT", (canvasW * px) / pinScale, -(canvasH * py) / pinScale)
end

SmoothZoom.defaultUnitPinSizes = {
	["player"] = 27,
	["party"] = 11,
	["raid"] = 11 * 0.75,
}
SmoothZoom.hookedUnitPins = setmetatable({}, {__mode = "k"})

function SmoothZoom.GetEffectiveUnitPinScale(pin, scale)
	local container = WheelZoom.container
	if scale == nil or MapUtils:IsSecret(scale) or type(scale) ~= "number" or scale <= 0 then
		scale = container ~= nil and container.Child ~= nil and container.Child:GetScale() or nil
	end
	if scale == nil or MapUtils:IsSecret(scale) or type(scale) ~= "number" or scale <= 0 then return nil end
	local pinScale = pin ~= nil and pin.GetScale ~= nil and pin:GetScale() or 1
	if pinScale == nil or MapUtils:IsSecret(pinScale) or type(pinScale) ~= "number" or pinScale <= 0 then pinScale = 1 end

	return scale * pinScale
end

-- Stable, locale-independent IDs also match the texture filenames.
MapUtils.worldMapArrowStyles = {"Druid", "Hunter", "Mage", "Paladin", "Priest", "Rogue", "Shaman", "Warlock", "Warrior"}
MapUtils.worldMapArrowTextures = {}
for _, style in ipairs(MapUtils.worldMapArrowStyles) do
	MapUtils.worldMapArrowTextures[style] = "Interface\\AddOns\\MapUtils\\media\\arrows\\" .. style .. ".tga"
end

MapUtils.worldMapArrowAtlas = "UI-WorldMapArrow"

function MapUtils:GetWorldMapPlayerArrowSize(baseSize)
	local percent = type(MAUTTAB) == "table" and tonumber(MAUTTAB["WORLDMAPPLAYERSIZE"]) or 100

	return (baseSize or SmoothZoom.defaultUnitPinSizes.player) * math.max(50, math.min(400, percent)) / 100
end

SmoothZoom.appliedArrowTextures = setmetatable({}, {__mode = "k"})
function SmoothZoom.ApplyPlayerArrow(pin)
	if pin.SetPinTexture == nil then return end
	local texture
	if type(MAUTTAB) == "table" and IsEnabled("WORLDMAPPLAYERSTYLE") then
		texture = MapUtils.worldMapArrowTextures[MAUTTAB["WORLDMAPPLAYERSTYLE"]]
	end

	-- Leave Blizzard's texture untouched unless reverting one of our own styles.
	if SmoothZoom.appliedArrowTextures[pin] == texture then return end
	pin:SetPinTexture("player", texture or MapUtils.worldMapArrowAtlas)
	SmoothZoom.appliedArrowTextures[pin] = texture
end

function SmoothZoom.GetUnitPinSize(unit, size, effectiveScale)
	-- Both the zoom pass and Blizzard's SetPinSize hook start from the provider's
	-- unscaled size, so repeated corrections never compound the multiplier.
	if unit == "player" and IsEnabled("WORLDMAPPLAYERSIZE") then size = MapUtils:GetWorldMapPlayerArrowSize(size) end

	return size / effectiveScale
end

function SmoothZoom.HookUnitPin(pin)
	if pin == nil or pin.SetPinSize == nil or SmoothZoom.hookedUnitPins[pin] then return end
	SmoothZoom.hookedUnitPins[pin] = true
	hooksecurefunc(pin, "SetPinSize", function(self, unit, size)
		if SmoothZoom.rescalingUnitPin then return end
		if size == nil or MapUtils:IsSecret(size) or type(size) ~= "number" or size <= 0 then return end
		local effectiveScale = SmoothZoom.GetEffectiveUnitPinScale(self)
		if effectiveScale == nil then return end
		local sizes = self.dataProvider and self.dataProvider.unitPinSizes or SmoothZoom.defaultUnitPinSizes
		local baseSize = unit ~= nil and sizes[unit] or nil
		if baseSize == nil or baseSize <= 0 then return end
		local expected = SmoothZoom.GetUnitPinSize(unit, baseSize, effectiveScale)
		if math.abs(size - expected) > 0.001 then
			SmoothZoom.rescalingUnitPin = true
			self:SetPinSize(unit, expected)
			if self.UpdatePlayerPins ~= nil and (self.IsShown == nil or self:IsShown()) then self:UpdatePlayerPins() end
			SmoothZoom.rescalingUnitPin = false
		end
	end)
	if pin.SetPlayerPingScale ~= nil then
		hooksecurefunc(pin, "SetPlayerPingScale", function(self, pingScale)
			if SmoothZoom.rescalingUnitPin then return end
			if pingScale == nil or MapUtils:IsSecret(pingScale) or type(pingScale) ~= "number" or pingScale <= 0 then return end
			local effectiveScale = SmoothZoom.GetEffectiveUnitPinScale(self)
			if effectiveScale == nil then return end
			local expected = 0.65 / effectiveScale
			if math.abs(pingScale - expected) > 0.001 then
				SmoothZoom.rescalingUnitPin = true
				self:SetPlayerPingScale(expected)
				SmoothZoom.rescalingUnitPin = false
			end
		end)
	end
	if pin.SetScale ~= nil then
		hooksecurefunc(pin, "SetScale", function(self)
			if not SmoothZoom.rescalingUnitPin then
				if SmoothZoom.unitPinAppliedScale ~= nil then SmoothZoom.unitPinAppliedScale[self] = nil end
				SmoothZoom.RescaleUnitPin(self)
			end
		end)
	end
end

function SmoothZoom.RescaleUnitPin(pin, scale)
	if pin == nil or pin.SetPinSize == nil then return end
	SmoothZoom.HookUnitPin(pin)
	local effectiveScale = SmoothZoom.GetEffectiveUnitPinScale(pin, scale)
	if effectiveScale == nil then return end
	SmoothZoom.unitPinAppliedScale = SmoothZoom.unitPinAppliedScale or setmetatable({}, {__mode = "k"})
	local prev = SmoothZoom.unitPinAppliedScale[pin]
	if prev ~= nil and math.abs(prev - effectiveScale) <= 0.0005 then return end
	SmoothZoom.unitPinAppliedScale[pin] = effectiveScale
	SmoothZoom.ApplyPlayerArrow(pin)
	local sizes = pin.dataProvider and pin.dataProvider.unitPinSizes or SmoothZoom.defaultUnitPinSizes
	SmoothZoom.rescalingUnitPin = true
	for unit, size in pairs(sizes) do
		if size > 0 then pin:SetPinSize(unit, SmoothZoom.GetUnitPinSize(unit, size, effectiveScale)) end
	end

	if pin.SetPlayerPingScale ~= nil then pin:SetPlayerPingScale(0.65 / effectiveScale) end
	if pin.UpdatePlayerPins ~= nil and (pin.IsShown == nil or pin:IsShown()) then pin:UpdatePlayerPins() end
	SmoothZoom.rescalingUnitPin = false
end

function SmoothZoom.RescaleUnitPins(container, scale)
	if frame == nil or frame.pinPools == nil then return end
	if scale == nil or MapUtils:IsSecret(scale) or type(scale) ~= "number" or scale <= 0 then
		scale = container ~= nil and container.Child ~= nil and container.Child:GetScale() or nil
	end
	if scale == nil or MapUtils:IsSecret(scale) or type(scale) ~= "number" or scale <= 0 then return end
	local groupPool = frame.pinPools["GroupMembersPinTemplate"]
	if groupPool ~= nil and groupPool.EnumerateActive ~= nil then
		for pin in groupPool:EnumerateActive() do
			SmoothZoom.RescaleUnitPin(pin, scale)
		end

		return
	end

	for _, pool in pairs(frame.pinPools) do
		for pin in pool:EnumerateActive() do
			if pin.SetPinSize ~= nil then SmoothZoom.RescaleUnitPin(pin, scale) end
		end
	end
end

function MapUtils:RefreshWorldMapPlayerArrow()
	-- Invalidate inactive pooled pins too, even if the canvas scale hasn't changed.
	SmoothZoom.unitPinAppliedScale = nil
	SmoothZoom.RescaleUnitPins(WheelZoom.container)
end

function SmoothZoom.StopUnitPinPing()
	if frame == nil or frame.pinPools == nil then return end
	local groupPool = frame.pinPools["GroupMembersPinTemplate"]
	if groupPool ~= nil and groupPool.EnumerateActive ~= nil then
		for pin in groupPool:EnumerateActive() do
			if pin.StopPlayerPing ~= nil then pin:StopPlayerPing() end
		end

		return
	end

	for _, pool in pairs(frame.pinPools) do
		for pin in pool:EnumerateActive() do
			if pin.SetPinSize ~= nil and pin.StopPlayerPing ~= nil then pin:StopPlayerPing() end
		end
	end
end

function SmoothZoom.InstallUnitPinGuard(container)
	if SmoothZoom.unitPinGuardInstalled or container == nil or frame == nil then return end
	SmoothZoom.unitPinGuardInstalled = true
	if container.Child ~= nil and container.Child.SetScale ~= nil then
		hooksecurefunc(container.Child, "SetScale", function(_, scale)
			if SmoothZoom.applyingCView then return end
			local view, _, childW, childH, viewW, viewH = SmoothZoom.GetActiveView(container)
			if view ~= nil and math.abs((scale or 0) - view.scale) > 0.0001 then
				SmoothZoom.ApplyCTransform(container, view.scale, view.x, view.y, childW, childH, viewW, viewH)
				if not SmoothZoom.rescalingUnitPin then SmoothZoom.RescaleUnitPins(container, view.scale) end

				return
			end

			if not SmoothZoom.rescalingUnitPin then SmoothZoom.RescaleUnitPins(container, scale) end
		end)
	end
	if SmoothZoom.taintFree then
		if container.SetHorizontalScroll ~= nil then
			hooksecurefunc(container, "SetHorizontalScroll", function(_, scroll)
				if SmoothZoom.applyingCView then return end
				local view, _, childW, _, viewW = SmoothZoom.GetActiveView(container)
				if view == nil then return end
				local targetH = view.x * childW - (viewW * 0.5) / view.scale
				if math.abs((scroll or 0) - targetH) > 0.05 then
					SmoothZoom.applyingCView = true
					container:SetHorizontalScroll(targetH)
					SmoothZoom.applyingCView = false
				end
			end)
		end

		if container.SetVerticalScroll ~= nil then
			hooksecurefunc(container, "SetVerticalScroll", function(_, scroll)
				if SmoothZoom.applyingCView then return end
				local view, _, _, childH, _, viewH = SmoothZoom.GetActiveView(container)
				if view == nil then return end
				local targetV = view.y * childH - (viewH * 0.5) / view.scale
				if math.abs((scroll or 0) - targetV) > 0.05 then
					SmoothZoom.applyingCView = true
					container:SetVerticalScroll(targetV)
					SmoothZoom.applyingCView = false
				end
			end)
		end

		if frame.AcquirePin ~= nil then
			hooksecurefunc(frame, "AcquirePin", function(_, pinTemplate)
				if SmoothZoom.rescalingCanvasPins or pinTemplate == nil or frame.pinPools == nil then return end
				local pool = frame.pinPools[pinTemplate]
				if pool == nil or pool.EnumerateActive == nil then return end
				local view = SmoothZoom.GetActiveView(container)
				if view == nil then return end
				SmoothZoom.RescalePinPool(container, pool, view.scale)
			end)
		end
	end
	if frame.OnCanvasScaleChanged ~= nil then
		hooksecurefunc(frame, "OnCanvasScaleChanged", function()
			if SmoothZoom.rescalingCanvasPins then return end
			local view, child, childW, childH, viewW, viewH = SmoothZoom.GetActiveView(container)
			if view ~= nil then
				SmoothZoom.rescalingCanvasPins = true
				local curScale = child:GetScale()
				local targetH = view.x * childW - (viewW * 0.5) / view.scale
				local targetV = view.y * childH - (viewH * 0.5) / view.scale
				if math.abs((curScale or 0) - view.scale) > 0.0001 or math.abs((container:GetHorizontalScroll() or 0) - targetH) > 0.05 or math.abs((container:GetVerticalScroll() or 0) - targetV) > 0.05 then
					SmoothZoom.ApplyCTransform(container, view.scale, view.x, view.y, childW, childH, viewW, viewH)
				end

				SmoothZoom.RescaleBlizzardPins(container, view.scale)
				SmoothZoom.rescalingCanvasPins = false

				return
			end

			SmoothZoom.RescaleUnitPins(container)
		end)
	end
	if frame.OnCanvasSizeChanged ~= nil then
		hooksecurefunc(frame, "OnCanvasSizeChanged", function()
			SmoothZoom.RescaleUnitPins(container)
		end)
	end
	if frame.OnMapChanged ~= nil then
		hooksecurefunc(frame, "OnMapChanged", function()
			if SmoothZoom.taintFree and not SmoothZoom.rescalingCanvasPins then
				local view = SmoothZoom.GetActiveView(container)
				if view ~= nil then
					SmoothZoom.rescalingCanvasPins = true
					SmoothZoom.RescaleBlizzardPins(container, view.scale)
					SmoothZoom.rescalingCanvasPins = false

					return
				end
			end

			SmoothZoom.RescaleUnitPins(container)
		end)
	end
	SmoothZoom.RescaleUnitPins(container)
end

SmoothZoom.blobFade = 1
SmoothZoom.blobsFaded = false
function SmoothZoom.SetQuestBlobAlpha(container, alpha)
	local inCombat = InCombatLockdown()
	local function ApplyAlpha(obj)
		if obj == nil or (obj.DrawBlob == nil and obj.SetBorderScalar == nil) then return end
		if obj.IsForbidden ~= nil and obj:IsForbidden() then return end
		if inCombat and obj.IsProtected ~= nil and obj:IsProtected() then return end
		if obj:GetAlpha() ~= alpha then obj:SetAlpha(alpha) end
	end

	if frame ~= nil and frame.pinPools ~= nil then
		for _, pool in pairs(frame.pinPools) do
			for pin in pool:EnumerateActive() do
				ApplyAlpha(pin)
			end
		end
	end

	local canvas = container ~= nil and container.Child or nil
	if canvas ~= nil and canvas.GetChildren ~= nil then
		local children = {canvas:GetChildren()}
		for i = 1, #children do
			ApplyAlpha(children[i])
		end
	end
end

function SmoothZoom.RefreshQuestBlobs(container, force)
	if not SmoothZoom.taintFree or container == nil or container.Child == nil then return end
	if InCombatLockdown() then
		SmoothZoom.blobRefreshDeferred = true

		return
	end

	local scale = container.Child:GetScale()
	local mapID = container.mapID
	if not force and SmoothZoom.blobRefreshScale ~= nil and scale ~= nil and math.abs(SmoothZoom.blobRefreshScale - scale) <= 0.0001 and SmoothZoom.blobRefreshMapID == mapID then return end
	SmoothZoom.blobRefreshDeferred = false
	SmoothZoom.blobRefreshScale = scale
	SmoothZoom.blobRefreshMapID = mapID
	local seen = {}
	local function RefreshObj(obj)
		if obj == nil or seen[obj] or obj.DrawBlob == nil or obj.Refresh == nil then return end
		if obj.IsForbidden ~= nil and obj:IsForbidden() then return end
		if obj.IsProtected ~= nil and obj:IsProtected() then return end
		if obj.IsShown ~= nil and not obj:IsShown() then return end
		seen[obj] = true
		obj:Refresh()
	end

	if frame ~= nil and frame.pinPools ~= nil then
		for _, pool in pairs(frame.pinPools) do
			for pin in pool:EnumerateActive() do
				RefreshObj(pin)
			end
		end
	end

	local children = container.Child.GetChildren ~= nil and {container.Child:GetChildren()} or nil
	if children ~= nil then
		for i = 1, #children do
			RefreshObj(children[i])
		end
	end
end

function SmoothZoom.QueueQuestBlobRefresh(container)
	if not SmoothZoom.taintFree or container == nil or SmoothZoom.blobRefreshPending then return end
	SmoothZoom.blobRefreshPending = true
	C_Timer.After(0, function()
		SmoothZoom.blobRefreshPending = false
		if SmoothZoom.anim ~= nil or SmoothZoom.center ~= nil then return end
		if container.IsShown == nil or container:IsShown() then SmoothZoom.RefreshQuestBlobs(container) end
	end)
end

function SmoothZoom.UpdateQuestBlobs(container, elapsed, zooming)
	if zooming then
		local mapID = container ~= nil and container.mapID or nil
		SmoothZoom.blobNeedsRefresh = true
		if not SmoothZoom.blobsFaded or SmoothZoom.blobMapID ~= mapID then
			SmoothZoom.blobFade = 0
			SmoothZoom.blobsFaded = true
			SmoothZoom.blobMapID = mapID
			SmoothZoom.SetQuestBlobAlpha(container, 0)
		end

		return
	end

	if not SmoothZoom.blobsFaded then
		if SmoothZoom.blobRefreshDeferred and not InCombatLockdown() then SmoothZoom.RefreshQuestBlobs(container, true) end

		return
	end

	local alpha = math.min(1, math.max(0.01, (SmoothZoom.blobFade or 0) + (elapsed or 0) / 0.15))
	local needRefresh = SmoothZoom.blobNeedsRefresh
	SmoothZoom.blobFade = alpha
	SmoothZoom.SetQuestBlobAlpha(container, alpha)
	if needRefresh then
		SmoothZoom.blobNeedsRefresh = false
		SmoothZoom.RefreshQuestBlobs(container, true)
	end

	if alpha >= 1 then
		SmoothZoom.blobsFaded = false
		SmoothZoom.blobMapID = nil
	end
end

function SmoothZoom.RestoreQuestBlobs(container)
	SmoothZoom.blobNeedsRefresh = false
	SmoothZoom.blobRefreshDeferred = false
	SmoothZoom.blobRefreshScale = nil
	SmoothZoom.blobRefreshMapID = nil
	if not SmoothZoom.blobsFaded then return end
	SmoothZoom.blobFade = 1
	SmoothZoom.blobsFaded = false
	SmoothZoom.blobMapID = nil
	SmoothZoom.SetQuestBlobAlpha(container, 1)
end

function SmoothZoom.RescaleExternalPin(pin, parent, parentW, parentH, scale, zoomPercent, globalPinScale, container, canvas, canvasW, canvasH)
	if SmoothZoom.IsCanvasLayerPin(pin) then
		SmoothZoom.RescaleCanvasLayerPin(pin, container, canvas or parent, scale, zoomPercent, globalPinScale)

		return
	end

	SmoothZoom.HookPinScale(pin, true)
	local pinScale = (1 / scale) * Lerp(pin.startScale, pin.endScale, Clamp((pin.scaleFactor or 1) * zoomPercent, 0, 1))
	if not SmoothZoom.PinIgnoresGlobalScale(pin) then pinScale = pinScale * globalPinScale end
	if pinScale <= 0 then return end
	local oldScale = pin:GetScale()
	local scaleDiff = math.abs((oldScale or 0) - pinScale) > 0.0005
	local px, py = SmoothZoom.GetExternalPinCoords(pin)
	local point, relTo, relPoint, offX, offY
	if pin.GetPoint ~= nil and (pin.GetNumPoints == nil or pin:GetNumPoints() == 1) then
		point, relTo, relPoint, offX, offY = pin:GetPoint(1)
	end

	if px ~= nil and py ~= nil then
		if pin.GetNudgeVector ~= nil then
			local nx, ny = pin:GetNudgeVector()
			if nx ~= nil and ny ~= nil then
				local f = (pin.GetNudgeFactor and pin:GetNudgeFactor() or 0) * (pin.GetNudgeTargetFactor and pin:GetNudgeTargetFactor() or 0) * (pin.GetNudgeZoomFactor and pin:GetNudgeZoomFactor() or 0)
				px, py = px + nx * f, py + ny * f
			end
		end

		local anchorFrame, anchorW, anchorH
		if relTo ~= nil and (relTo == canvas or relTo == parent or SmoothZoom.IsUnderCanvas(relTo, canvas)) then
			if relTo == canvas and type(canvasW) == "number" and canvasW > 0 and type(canvasH) == "number" and canvasH > 0 then
				anchorFrame, anchorW, anchorH = canvas, canvasW, canvasH
			elseif relTo == parent and type(parentW) == "number" and parentW > 0 and type(parentH) == "number" and parentH > 0 then
				anchorFrame, anchorW, anchorH = parent, parentW, parentH
			else
				anchorFrame, anchorW, anchorH = SmoothZoom.GetAnchorFrameSize(relTo, canvas or parent)
			end
		elseif type(parentW) == "number" and parentW > 0 and type(parentH) == "number" and parentH > 0 then
			anchorFrame, anchorW, anchorH = parent, parentW, parentH
		elseif canvas ~= nil and type(canvasW) == "number" and canvasW > 0 and type(canvasH) == "number" and canvasH > 0 then
			anchorFrame, anchorW, anchorH = canvas, canvasW, canvasH
		else
			anchorFrame, anchorW, anchorH = SmoothZoom.GetAnchorFrameSize(canvas, parent)
		end

		local tx, ty
		local posDiff = false
		if anchorFrame ~= nil and anchorW ~= nil and anchorH ~= nil then
			tx, ty = (anchorW * px) / pinScale, -(anchorH * py) / pinScale
			if not scaleDiff and point == "CENTER" and relPoint == "TOPLEFT" and relTo == anchorFrame and type(offX) == "number" and type(offY) == "number" then
				posDiff = math.abs(offX - tx) > 0.05 or math.abs(offY - ty) > 0.05
			end
		end

		if not scaleDiff and not posDiff then return end
		SmoothZoom.rescalingPin = true
		if scaleDiff then pin:SetScale(pinScale) end
		if anchorFrame ~= nil and tx ~= nil and ty ~= nil then
			pin:ClearAllPoints()
			pin:SetPoint("CENTER", anchorFrame, "TOPLEFT", tx, ty)
		end

		SmoothZoom.rescalingPin = false

		return
	end

	if not scaleDiff then return end
	SmoothZoom.rescalingPin = true
	pin:SetScale(pinScale)
	if point ~= nil and relTo ~= nil and relPoint ~= nil and type(offX) == "number" and type(offY) == "number" and type(oldScale) == "number" and oldScale > 0 then
		local ratio = oldScale / pinScale
		pin:ClearAllPoints()
		pin:SetPoint(point, relTo, relPoint, offX * ratio, offY * ratio)
	end

	SmoothZoom.rescalingPin = false
end

function SmoothZoom.ScanExternalChildren(canvas, force)
	local numChildren = canvas.GetNumChildren and canvas:GetNumChildren() or 0
	if not force and SmoothZoom.externalCanvas == canvas and SmoothZoom.externalChildCount == numChildren then return end
	SmoothZoom.externalCanvas = canvas
	SmoothZoom.externalChildCount = numChildren
	local pins, customPins, containers, overlays, questieViews = SmoothZoom.externalPins, SmoothZoom.externalCustomPins, SmoothZoom.externalContainers, SmoothZoom.externalOverlays, SmoothZoom.questiePatrolViews
	if pins == nil then
		pins, customPins, containers, overlays, questieViews = {}, {}, {}, {}, {}
		SmoothZoom.externalPins, SmoothZoom.externalCustomPins, SmoothZoom.externalContainers, SmoothZoom.externalOverlays, SmoothZoom.questiePatrolViews = pins, customPins, containers, overlays, questieViews
	else
		wipe(pins)
		wipe(customPins)
		wipe(containers)
		wipe(overlays)
		wipe(questieViews)
	end

	local children = {canvas:GetChildren()}
	for i = 1, #children do
		local child = children[i]
		if child ~= nil and child.owningMap ~= frame and not SmoothZoom.IsOwnCanvasFrame(child) and not (child.IsForbidden ~= nil and child:IsForbidden()) then
			if child.owningMap ~= nil then SmoothZoom.HookShadowMap(child.owningMap) end
			if type(child.waypointRuns) == "table" and type(child.waypointThickness) == "number" then
				questieViews[#questieViews + 1] = child
			elseif type(child.startScale) == "number" and type(child.endScale) == "number" and child.insetIndex == nil then
				pins[#pins + 1] = child
			elseif child.startScale == nil and child.insetIndex == nil and child.SetPinSize == nil and child.DrawBlob == nil and child.SetBorderScalar == nil then
				local objType = child.GetObjectType ~= nil and child:GetObjectType() or nil
				if SmoothZoom.IsLeaMapsPin(child) or objType == nil or objType == "Frame" or objType == "Button" then
					customPins[#customPins + 1] = child
				end
				if objType == "Frame" and child.GetNumChildren ~= nil then
					containers[#containers + 1] = child
				end
				if objType == nil or objType == "Frame" or objType == "Button" then
					local numPts = child.GetNumPoints ~= nil and child:GetNumPoints() or 0
					local w, h = 0, 0
					if child.GetSize ~= nil then w, h = child:GetSize() end
					if numPts >= 2 or (type(w) == "number" and type(h) == "number" and not MapUtils:IsSecret(w) and not MapUtils:IsSecret(h) and (w >= 128 or h >= 128)) then
						overlays[#overlays + 1] = child
					end
				end
			end
		end
	end
end

function SmoothZoom.RescaleContainerChildList(parent, parentW, parentH, scale, zoomPercent, globalPinScale, inCombat, container, canvas, canvasW, canvasH, depth, ...)
	for i = 1, select("#", ...) do
		local pin = select(i, ...)
		if pin ~= nil and pin:IsShown() and pin.owningMap ~= frame and not SmoothZoom.IsOwnCanvasFrame(pin) and not (pin.IsForbidden ~= nil and pin:IsForbidden()) and (not inCombat or pin.IsProtected == nil or not pin:IsProtected()) then
			if type(pin.startScale) == "number" and type(pin.endScale) == "number" and pin.insetIndex == nil then
				SmoothZoom.RescaleExternalPin(pin, parent, parentW, parentH, scale, zoomPercent, globalPinScale, container, canvas, canvasW, canvasH)
			elseif SmoothZoom.IsCanvasLayerPin(pin) then
				SmoothZoom.RescaleCanvasLayerPin(pin, container, canvas or parent, scale, zoomPercent, globalPinScale)
			elseif SmoothZoom.IsCustomPin(pin, parent, parentW, parentH, canvas) then
				SmoothZoom.RescaleCustomPin(pin, parent, parentW, parentH, scale, container, canvas)
			elseif depth < SmoothZoom.maxContainerDepth and not SmoothZoom.hookedCustomPins[pin] and not SmoothZoom.selfScalingPins[pin] and pin.SetPinSize == nil and pin.DrawBlob == nil and pin.SetBorderScalar == nil and pin.insetIndex == nil and pin.GetNumChildren ~= nil and pin:GetNumChildren() > 0 then
				local objType = pin.GetObjectType ~= nil and pin:GetObjectType() or nil
				if objType == nil or objType == "Frame" then
					SmoothZoom.RescaleContainerPins(pin, scale, zoomPercent, globalPinScale, inCombat, container, canvas, canvasW, canvasH, depth + 1)
				end
			end
		end
	end
end

function SmoothZoom.RescaleContainerPins(parent, scale, zoomPercent, globalPinScale, inCombat, container, canvas, canvasW, canvasH, depth)
	if parent.GetChildren == nil then return end
	local parentW, parentH
	if parent.GetSize ~= nil then parentW, parentH = parent:GetSize() end
	SmoothZoom.RescaleContainerChildList(parent, parentW, parentH, scale, zoomPercent, globalPinScale, inCombat, container, canvas, canvasW, canvasH, depth or 1, parent:GetChildren())
end

function SmoothZoom.RescaleExternalPins(canvas, canvasW, canvasH, scale, zoomPercent, globalPinScale, inCombat, container)
	SmoothZoom.ScanExternalChildren(canvas)
	local pins = SmoothZoom.externalPins
	if pins ~= nil then
		for i = 1, #pins do
			local pin = pins[i]
			if pin:IsShown() and (not inCombat or pin.IsProtected == nil or not pin:IsProtected()) and type(pin.startScale) == "number" and type(pin.endScale) == "number" and pin.insetIndex == nil then
				SmoothZoom.RescaleExternalPin(pin, canvas, canvasW, canvasH, scale, zoomPercent, globalPinScale, container, canvas, canvasW, canvasH)
			end
		end
	end

	local customPins = SmoothZoom.externalCustomPins
	if customPins ~= nil then
		for i = 1, #customPins do
			local pin = customPins[i]
			if pin:IsShown() and (not inCombat or pin.IsProtected == nil or not pin:IsProtected()) and SmoothZoom.IsCustomPin(pin, canvas, canvasW, canvasH, canvas) then
				SmoothZoom.RescaleCustomPin(pin, canvas, canvasW, canvasH, scale, container, canvas)
			end
		end
	end

	local containers = SmoothZoom.externalContainers
	if containers ~= nil then
		for i = 1, #containers do
			local externalContainer = containers[i]
			if externalContainer:IsShown() and not SmoothZoom.hookedCustomPins[externalContainer] and not SmoothZoom.selfScalingPins[externalContainer] and not (externalContainer.IsForbidden ~= nil and externalContainer:IsForbidden()) and externalContainer:GetNumChildren() > 0 then
				SmoothZoom.RescaleContainerPins(externalContainer, scale, zoomPercent, globalPinScale, inCombat, container, canvas, canvasW, canvasH, 1)
			end
		end
	end
end

function SmoothZoom.RescaleBlizzardPins(container, scale)
	if frame == nil or frame.pinPools == nil or scale == nil or scale <= 0 then return end
	local canvas = container.Child
	if canvas == nil then return end
	local canvasW, canvasH = canvas:GetSize()
	if canvasW == nil or canvasW <= 0 or canvasH == nil or canvasH <= 0 then return end
	local minScale = SmoothZoom.GetFitScale(container) or scale
	local maxScale = SmoothZoom.GetNativeMaxScale(container) or scale
	local zoomPercent = maxScale > minScale and Clamp((scale - minScale) / (maxScale - minScale), 0, 1) or 0
	local globalPinScale = frame.GetGlobalPinScale and frame:GetGlobalPinScale() or 1
	local inCombat = InCombatLockdown()
	for _, pool in pairs(frame.pinPools) do
		for pin in pool:EnumerateActive() do
			if pin.SetPinSize ~= nil then
				SmoothZoom.RescaleUnitPin(pin, scale)
			elseif (not inCombat or pin.IsProtected == nil or not pin:IsProtected()) and pin.startScale ~= nil and pin.endScale ~= nil and pin.insetIndex == nil then
				if SmoothZoom.IsCanvasLayerPin(pin) then
					SmoothZoom.RescaleCanvasLayerPin(pin, container, canvas, scale, zoomPercent, globalPinScale)
				else
					SmoothZoom.RescalePin(pin, canvas, canvasW, canvasH, scale, zoomPercent, globalPinScale)
				end
			end
		end
	end

	SmoothZoom.RescaleExternalPins(canvas, canvasW, canvasH, scale, zoomPercent, globalPinScale, inCombat, container)
	SmoothZoom.SyncQuestiePatrols(container, true)
end

function SmoothZoom.RescalePinPool(container, pool, scale)
	if frame == nil or container == nil or pool == nil or pool.EnumerateActive == nil or scale == nil or scale <= 0 then return end
	local canvas = container.Child
	if canvas == nil then return end
	local canvasW, canvasH = canvas:GetSize()
	if canvasW == nil or canvasW <= 0 or canvasH == nil or canvasH <= 0 then return end
	local minScale = SmoothZoom.GetFitScale(container) or scale
	local maxScale = SmoothZoom.GetNativeMaxScale(container) or scale
	local zoomPercent = maxScale > minScale and Clamp((scale - minScale) / (maxScale - minScale), 0, 1) or 0
	local globalPinScale = frame.GetGlobalPinScale and frame:GetGlobalPinScale() or 1
	local inCombat = InCombatLockdown()
	for pin in pool:EnumerateActive() do
		if pin.SetPinSize ~= nil then
			SmoothZoom.RescaleUnitPin(pin, scale)
		elseif (not inCombat or pin.IsProtected == nil or not pin:IsProtected()) and pin.startScale ~= nil and pin.endScale ~= nil and pin.insetIndex == nil then
			if SmoothZoom.IsCanvasLayerPin(pin) then
				SmoothZoom.RescaleCanvasLayerPin(pin, container, canvas, scale, zoomPercent, globalPinScale)
			else
				SmoothZoom.RescalePin(pin, canvas, canvasW, canvasH, scale, zoomPercent, globalPinScale)
			end
		end
	end
end

function SmoothZoom.RescaleSingleExternalPin(container, pin, scale)
	if frame == nil or container == nil or pin == nil or scale == nil or scale <= 0 then return end
	local canvas = container.Child
	if canvas == nil then return end
	local canvasW, canvasH = canvas:GetSize()
	if canvasW == nil or canvasW <= 0 or canvasH == nil or canvasH <= 0 then return end
	local parent = pin.GetParent ~= nil and pin:GetParent() or canvas
	if parent == nil or not SmoothZoom.IsUnderCanvas(parent, canvas) then return end
	local parentW, parentH
	if parent.GetSize ~= nil then parentW, parentH = parent:GetSize() end
	if InCombatLockdown() and pin.IsProtected ~= nil and pin:IsProtected() then return end
	if SmoothZoom.IsOwnCanvasFrame(pin) or SmoothZoom.selfScalingPins[pin] then return end
	if SmoothZoom.hookedCustomPins[pin] or SmoothZoom.IsCustomPin(pin, parent, parentW, parentH, canvas) then
		SmoothZoom.RescaleCustomPin(pin, parent, parentW, parentH, scale, container, canvas)

		return
	end

	if type(pin.startScale) ~= "number" or type(pin.endScale) ~= "number" or pin.insetIndex ~= nil then return end
	local minScale = SmoothZoom.GetFitScale(container) or scale
	local maxScale = SmoothZoom.GetNativeMaxScale(container) or scale
	local zoomPercent = maxScale > minScale and Clamp((scale - minScale) / (maxScale - minScale), 0, 1) or 0
	local globalPinScale = frame.GetGlobalPinScale and frame:GetGlobalPinScale() or 1
	SmoothZoom.RescaleExternalPin(pin, parent, parentW, parentH, scale, zoomPercent, globalPinScale, container, canvas, canvasW, canvasH)
end

function SmoothZoom.RescaleSingleBlizzardPin(container, pin, scale)
	if frame == nil or container == nil or pin == nil or scale == nil or scale <= 0 then return end
	local canvas = container.Child
	if canvas == nil then return end
	local canvasW, canvasH = canvas:GetSize()
	if canvasW == nil or canvasW <= 0 or canvasH == nil or canvasH <= 0 then return end
	if InCombatLockdown() and pin.IsProtected ~= nil and pin:IsProtected() then return end
	if pin.startScale == nil or pin.endScale == nil or pin.insetIndex ~= nil then return end
	local minScale = SmoothZoom.GetFitScale(container) or scale
	local maxScale = SmoothZoom.GetNativeMaxScale(container) or scale
	local zoomPercent = maxScale > minScale and Clamp((scale - minScale) / (maxScale - minScale), 0, 1) or 0
	local globalPinScale = frame.GetGlobalPinScale and frame:GetGlobalPinScale() or 1
	if SmoothZoom.IsCanvasLayerPin(pin) then
		SmoothZoom.RescaleCanvasLayerPin(pin, container, canvas, scale, zoomPercent, globalPinScale)
	else
		SmoothZoom.RescalePin(pin, canvas, canvasW, canvasH, scale, zoomPercent, globalPinScale)
	end
end

function SmoothZoom.GetActiveView(container)
	if not SmoothZoom.taintFree or MapUtils.zoneSwitching or container == nil then return nil end
	local view = SmoothZoom.view
	if view == nil then return nil end
	if (not MapUtils:IsOneMap() and not view.resize) or SmoothZoom.IsGamepad() or container.mapID ~= view.mapID then
		SmoothZoom.view = nil

		return nil
	end

	local viewW, viewH = container:GetSize()
	if viewW ~= view.width or viewH ~= view.height then
		SmoothZoom.view = nil

		return nil
	end

	local child = container.Child
	if child == nil then return nil end
	local childW, childH = child:GetSize()
	if childW == nil or childW <= 0 or childH == nil or childH <= 0 then return nil end

	return view, child, childW, childH, viewW, viewH
end

function SmoothZoom.ApplyCTransform(container, scale, x, y, childW, childH, viewW, viewH)
	local prevScale = container.Child:GetScale()
	local scaleChanged = prevScale == nil or math.abs(prevScale - scale) > 0.00001
	local mapChanged = SmoothZoom.blobRefreshMapID ~= container.mapID
	SmoothZoom.applyingCView = true
	if scaleChanged then container.Child:SetScale(scale) end
	if childW ~= nil and childW > 0 and childH ~= nil and childH > 0 then
		local hScroll = x * childW - (viewW * 0.5) / scale
		local vScroll = y * childH - (viewH * 0.5) / scale
		if scaleChanged or math.abs((container:GetHorizontalScroll() or 0) - hScroll) > 0.01 then container:SetHorizontalScroll(hScroll) end
		if scaleChanged or math.abs((container:GetVerticalScroll() or 0) - vScroll) > 0.01 then container:SetVerticalScroll(vScroll) end
	end
	SmoothZoom.applyingCView = false
	if (scaleChanged or mapChanged) and SmoothZoom.anim == nil and SmoothZoom.center == nil then SmoothZoom.QueueQuestBlobRefresh(container) end
end

function SmoothZoom.ApplyCView(container, scale, x, y, childW, childH, viewW, viewH)
	SmoothZoom.ApplyCTransform(container, scale, x, y, childW, childH, viewW, viewH)
	SmoothZoom.RescaleBlizzardPins(container, scale)
end

function SmoothZoom.EnforceView(container)
	local view, child, childW, childH, viewW, viewH = SmoothZoom.GetActiveView(container)
	if view == nil then return false end
	local curScale = child:GetScale()
	local targetH = view.x * childW - (viewW * 0.5) / view.scale
	local targetV = view.y * childH - (viewH * 0.5) / view.scale
	if math.abs((curScale or 0) - view.scale) > 0.0001 or math.abs((container:GetHorizontalScroll() or 0) - targetH) > 0.05 or math.abs((container:GetVerticalScroll() or 0) - targetV) > 0.05 then
		SmoothZoom.ApplyCView(container, view.scale, view.x, view.y, childW, childH, viewW, viewH)
		if MapUtils.RescaleCanvasPins ~= nil then MapUtils:RescaleCanvasPins() end
		if MapUtils.UpdateZoneDetailView ~= nil then MapUtils:UpdateZoneDetailView() end

		return true
	end

	return false
end

function MapUtils:NeedsCanvasSyncTaintFree(container)
	if not SmoothZoom.taintFree or not SmoothZoom.HasZoomLevels(container) or container.mapID == nil or container.Child == nil then return false end
	local viewW, viewH = container:GetSize()
	if viewW == nil or viewW <= 0 or viewH == nil or viewH <= 0 then return false end
	local view = SmoothZoom.view
	if view ~= nil and view.mapID == container.mapID and view.width == viewW and view.height == viewH then return false end
	local fit = SmoothZoom.GetFitScale(container)
	if fit == nil or fit <= 0 then return false end
	local cur = container.Child:GetScale()

	return cur == nil or math.abs(cur - fit) > 0.001
end

function MapUtils:SyncCanvasTaintFree(container)
	if not SmoothZoom.taintFree or container == nil or container.mapID == nil or container.Child == nil then return end
	local childW, childH = container.Child:GetSize()
	local viewW, viewH = container:GetSize()
	if childW == nil or childW <= 0 or childH == nil or childH <= 0 or viewW == nil or viewW <= 0 or viewH == nil or viewH <= 0 then return end
	local fitScale = SmoothZoom.GetFitScale(container)
	if fitScale == nil or fitScale <= 0 then return end
	local scale, x, y = fitScale, 0.5, 0.5
	local prev = SmoothZoom.view
	if prev ~= nil and prev.mapID == container.mapID and prev.width ~= nil and prev.width > 0 and prev.height ~= nil and prev.height > 0 then
		local prevBase = math.min(prev.width / childW, prev.height / childH)
		local blizzMin = SmoothZoom.GetBlizzMinScale(container)
		local blizzBase = container.baseScale
		local prevFit = (blizzMin ~= nil and blizzMin > 0 and blizzBase ~= nil and blizzBase > 0 and blizzBase < math.huge) and (prevBase * (blizzMin / blizzBase)) or prevBase
		if prevFit > 0 and prev.scale > prevFit * 1.001 then
			scale = fitScale * (prev.scale / prevFit)
			x = prev.x or 0.5
			y = prev.y or 0.5
		end
	end

	SmoothZoom.anim = nil
	SmoothZoom.center = nil
	if MapUtils:IsOneMap() then
		SmoothZoom.SetView(container, scale, x, y, scale, x, y)
	else
		local blizzMin = SmoothZoom.GetBlizzMinScale(container)
		SmoothZoom.ApplyCView(container, scale, x, y, childW, childH, viewW, viewH)
		if blizzMin ~= nil and math.abs(scale - blizzMin) > 0.0001 then
			local view = SmoothZoom.viewStore or {}
			SmoothZoom.viewStore = view
			view.mapID, view.scale, view.x, view.y, view.width, view.height, view.resize = container.mapID, scale, x, y, viewW, viewH, true
			SmoothZoom.view = view
		else
			SmoothZoom.view = nil
		end
	end

	if MapUtils.RescaleCanvasPins ~= nil then MapUtils:RescaleCanvasPins(true) end
	if MapUtils.UpdateZoneDetailView ~= nil then MapUtils:UpdateZoneDetailView() end
	if MapUtils.UpdateWorldPinsNow ~= nil then MapUtils:UpdateWorldPinsNow() end
	if MapUtils.UpdateWorldTransportsNow ~= nil then MapUtils:UpdateWorldTransportsNow() end
end

function MapUtils:EnforceSmoothZoomView()
	if WheelZoom.container ~= nil then return SmoothZoom.EnforceView(WheelZoom.container) end

	return false
end

function SmoothZoom.BlizzardOnCanvasScaleChanged(container)
	container:GetMap():OnCanvasScaleChanged()
end

function SmoothZoom.BlizzardSetMapID(map, mapID)
	if map == WorldMapFrame and MapUtils:IsForever() then
		if InCombatLockdown() or C_Map.OpenWorldMap == nil or not map:IsShown() then return end
		C_Map.OpenWorldMap(mapID)

		return
	end

	map:SetMapID(mapID)
end

function SmoothZoom.SetView(container, scale, x, y, targetScale, targetX, targetY, preserveCityScale)
	local minScale = SmoothZoom.GetMinScale(container) or math.min(scale, targetScale)
	local maxScale = SmoothZoom.IsSpace(container.mapID) and math.max(scale, targetScale) or (SmoothZoom.GetMaxScale(container) or math.max(scale, targetScale))
	if preserveCityScale then minScale = math.min(minScale, scale, targetScale) end
	if preserveCityScale or SmoothZoom.IsSpace(container.mapID) then maxScale = math.max(maxScale, scale, targetScale) end
	scale = Clamp(scale, minScale, maxScale)
	targetScale = Clamp(targetScale, minScale, maxScale)
	if SmoothZoom.taintFree then
		local minX, maxX, minY, maxY = SmoothZoom.GetExtents(container, scale)
		x = Clamp(x, minX, maxX)
		y = Clamp(y, minY, maxY)
		local childW, childH = container.Child:GetSize()
		local viewW, viewH = container:GetSize()
		SmoothZoom.ApplyCView(container, scale, x, y, childW, childH, viewW, viewH)
		local view = SmoothZoom.viewStore or {}
		SmoothZoom.viewStore = view
		view.mapID, view.scale, view.x, view.y, view.width, view.height, view.resize = container.mapID, scale, x, y, viewW, viewH, nil
		SmoothZoom.view = view
		if MapUtils.RescaleCanvasPins ~= nil then MapUtils:RescaleCanvasPins() end
		if SmoothZoom.viewMapID ~= container.mapID then
			SmoothZoom.viewMapID = container.mapID
			if MapUtils.UpdateZoneDetailView ~= nil then MapUtils:UpdateZoneDetailView() end
		end

		return
	end

	local prevScale = container.currentScale
	local scaleChanged = prevScale == nil or math.abs(prevScale - scale) > 0.00001 or SmoothZoom.scaleAppliedMapID ~= container.mapID
	container.currentScale = scale
	container.targetScale = targetScale
	container.zoomTarget = targetScale
	if scaleChanged then
		container.Child:SetScale(scale)
		container:CalculateScrollExtents()
		SmoothZoom.scaleAppliedMapID = container.mapID
	end

	SmoothZoom.WidenExtents(container)
	local minX, maxX, minY, maxY = container.scrollXExtentsMin, container.scrollXExtentsMax, container.scrollYExtentsMin, container.scrollYExtentsMax
	x = Clamp(x, minX, maxX)
	y = Clamp(y, minY, maxY)
	if targetScale ~= scale then minX, maxX, minY, maxY = SmoothZoom.GetExtents(container, targetScale) end
	container.currentScrollX, container.currentScrollY = x, y
	container.targetScrollX, container.targetScrollY = Clamp(targetX, minX, maxX), Clamp(targetY, minY, maxY)
	container:SetNormalizedHorizontalScroll(x)
	container:SetNormalizedVerticalScroll(y)
	local animating = SmoothZoom.anim ~= nil or SmoothZoom.center ~= nil
	if scaleChanged or (SmoothZoom.blizzScalePending and not animating) then
		local now = GetTime()
		if animating and now - (SmoothZoom.lastBlizzScaleTime or 0) < 0.033 then
			SmoothZoom.blizzScalePending = true
			if MapUtils.RescaleCanvasPins ~= nil then MapUtils:RescaleCanvasPins() end
		else
			SmoothZoom.lastBlizzScaleTime = now
			SmoothZoom.blizzScalePending = nil
			SmoothZoom.BlizzardOnCanvasScaleChanged(container)
		end
	end

	container:MarkAreaTriggersDirty()
	container:MarkViewRectDirty()
	if SmoothZoom.viewMapID ~= container.mapID then
		SmoothZoom.viewMapID = container.mapID
		if MapUtils.UpdateZoneDetailView ~= nil then MapUtils:UpdateZoneDetailView() end
	end

	if SmoothZoom.onFollowUpdate ~= nil and MapUtils.GetFollowUnit ~= nil and MapUtils:GetFollowUnit() ~= nil then SmoothZoom.onFollowUpdate(container) end
end

function SmoothZoom.Switch(container, target, keepCurrentView)
	local fromLeft, fromRight, fromTop, fromBottom = MapUtils:GetZoneDetailSpaceRect(container.mapID)
	if fromLeft == nil and MapUtils.GetZoneDetailRawRect ~= nil then fromLeft, fromRight, fromTop, fromBottom = MapUtils:GetZoneDetailRawRect(container.mapID) end
	local toLeft, toRight, toTop, toBottom = MapUtils:GetZoneDetailSpaceRect(target)
	if toLeft == nil and MapUtils.GetZoneDetailRawRect ~= nil then toLeft, toRight, toTop, toBottom = MapUtils:GetZoneDetailRawRect(target) end
	local layers = C_Map.GetMapArtLayers(target)
	local layer = layers and layers[1]
	local width = container.Child:GetWidth()
	if fromLeft == nil or toLeft == nil or layer == nil or layer.layerWidth == nil or layer.layerWidth <= 0 or width == nil or width <= 0 then return false end
	local city = MapUtils:GetZoneDetailCityZone(target) ~= nil
	local function mapX(value) return toLeft + (value - fromLeft) / (fromRight - fromLeft) * (toRight - toLeft) end
	local function mapY(value) return toTop + (value - fromTop) / (fromBottom - fromTop) * (toBottom - toTop) end
	local scale = SmoothZoom.GetScale(container)
	local sx, sy = SmoothZoom.GetScroll(container)
	local x, y = sx or 0.5, sy or 0.5
	local targetScale = SmoothZoom.IsTaintFree() and scale or (container.targetScale or scale)
	local targetX, targetY = SmoothZoom.IsTaintFree() and x or (container.targetScrollX or x), SmoothZoom.IsTaintFree() and y or (container.targetScrollY or y)
	if keepCurrentView or SmoothZoom.anim ~= nil then targetScale, targetX, targetY = scale, x, y end
	MapLevelZoom.lastSwitch = GetTime()
	WheelZoom.pending = nil
	WheelZoom.own = true
	MapUtils.zoneSwitching = true
	MapUtils:SetWorldMapID(target)
	MapUtils.zoneSwitching = false
	WheelZoom.own = false
	if container.mapID ~= target then
		if MapUtils.UpdateZoneDetailView ~= nil then MapUtils:UpdateZoneDetailView() end

		return false
	end

	SmoothZoom.pickMapID = target
	SmoothZoom.viewMapID = nil
	local targetWidth = container.Child:GetWidth()
	if targetWidth == nil or targetWidth <= 0 then targetWidth = layer.layerWidth end
	local factor = (fromRight - fromLeft) * width / ((toRight - toLeft) * targetWidth)
	SmoothZoom.SetView(container, scale * factor, mapX(x), mapY(y), targetScale * factor, mapX(targetX), mapY(targetY), city)
	SmoothZoom.StopUnitPinPing()
	SmoothZoom.ShowLoadedArt()
	if MapUtils.UpdateWorldPinsNow ~= nil then MapUtils.UpdateWorldPinsNow() end
	if MapUtils.UpdateWorldTransportsNow ~= nil then MapUtils.UpdateWorldTransportsNow() end

	return true
end

function SmoothZoom.ShowLoadedArt()
	if frame.detailLayerPool ~= nil then
		for layer in frame.detailLayerPool:EnumerateActive() do
			if layer.textureLoadGroup == nil or layer.textureLoadGroup:IsFullyLoaded() then layer:SetAlpha(layer:GetLayerAlpha() * layer:GetGlobalAlpha()) end
		end
	end

	if frame.EnumeratePinsByTemplate ~= nil then
		for pin in frame:EnumeratePinsByTemplate("MapExplorationPinTemplate") do
			if pin.textureLoadGroup == nil or pin.textureLoadGroup:IsFullyLoaded() then pin:SetAlpha(frame:GetGlobalAlpha()) end
		end
	end
end

function SmoothZoom.IsSettled(container)
	if SmoothZoom.anim ~= nil then return false end
	if SmoothZoom.IsTaintFree() then return SmoothZoom.drag == nil end
	if container.mouseButtonInfo and container.mouseButtonInfo.LeftButton and container.mouseButtonInfo.LeftButton.down then return false end
	local scale = container:GetCanvasScale()
	if container.targetScale ~= nil and math.abs(container.targetScale - scale) > scale * SmoothZoom.settleEpsilon then return false end
	local x, y = container:GetCurrentScrollX(), container:GetCurrentScrollY()
	if x == nil or y == nil then return false end
	if container.targetScrollX ~= nil and math.abs(container.targetScrollX - x) > SmoothZoom.settleEpsilon then return false end
	if container.targetScrollY ~= nil and math.abs(container.targetScrollY - y) > SmoothZoom.settleEpsilon then return false end

	return true
end

function SmoothZoom.RectOn(mapID, space)
	if mapID == space then return 0, 1, 0, 1 end

	return C_Map.GetMapRectOnMap(mapID, space)
end

function SmoothZoom.IsPlainZone(mapID)
	if mapID == nil or not SmoothZoom.IsSpace(mapID) then return false end
	if MapUtils.GetZoneDetailCityZone ~= nil and MapUtils:GetZoneDetailCityZone(mapID) ~= nil then return false end
	local info = C_Map.GetMapInfo(mapID)

	return info ~= nil and Enum ~= nil and Enum.UIMapType ~= nil and info.mapType == Enum.UIMapType.Zone
end

function SmoothZoom.SampleZoneCoverage(host, space, continent, l, r, t, b, u, v, viewWidth, viewHeight, x, y, scale)
	local cache = SmoothZoom.zoneCoverage
	if cache ~= nil and cache.host == host and cache.x == x and cache.y == y and cache.scale == scale then return cache.shares end
	local counts, total, grid = {}, 0, SmoothZoom.zoneSampleGrid
	local step = 0.8 / math.max(1, grid - 1)
	for row = 0, grid - 1 do
		local sv = v + (-0.4 + row * step) * viewHeight
		for col = 0, grid - 1 do
			local su = u + (-0.4 + col * step) * viewWidth
			local zone
			if su >= l and su <= r and sv >= t and sv <= b then
				zone = SmoothZoom.ZoneAt(continent, space, su, sv, l, r, t, b)
			else
				local _, other = SmoothZoom.ContinentAt(space, su, sv, continent)
				zone = other
			end

			local id = zone and zone.mapID
			if id ~= nil and not SmoothZoom.IsPlainZone(id) and MapUtils.GetZoneDetailCityZone ~= nil then id = MapUtils:GetZoneDetailCityZone(id) end
			if id ~= nil and SmoothZoom.IsPlainZone(id) then
				counts[id] = (counts[id] or 0) + 1
				total = total + 1
			end
		end
	end

	local shares
	if total > 0 then
		shares = {}
		for id, count in pairs(counts) do
			shares[id] = count / total
		end
	end

	SmoothZoom.zoneCoverage = {
		["host"] = host,
		["x"] = x,
		["y"] = y,
		["scale"] = scale,
		["shares"] = shares,
	}

	return shares
end

function SmoothZoom.PickDominantZone(host, pick, space, continent, l, r, t, b, u, v, viewWidth, viewHeight, x, y, scale, fits)
	if not SmoothZoom.IsPlainZone(pick) then return pick end
	local shares = SmoothZoom.SampleZoneCoverage(host, space, continent, l, r, t, b, u, v, viewWidth, viewHeight, x, y, scale)
	if shares == nil then return pick end
	local best, bestShare = pick, shares[pick] or 0
	for id, share in pairs(shares) do
		if share > bestShare and fits(id, false) then best, bestShare = id, share end
	end

	if best ~= host and SmoothZoom.IsPlainZone(host) then
		local hostShare = shares[host] or 0
		if bestShare - hostShare < SmoothZoom.zoneSwitchLead then return host end
	end

	return best
end

function SmoothZoom.PickMap(container)
	local host = container.mapID
	local left, right, top, bottom = MapUtils:GetZoneDetailSpaceRect(host)
	local scale = SmoothZoom.GetScale(container)
	local x, y = SmoothZoom.GetScroll(container)
	local width, height = container.Child:GetSize()
	if left == nil or x == nil or y == nil or scale <= 0 or width == nil or width <= 0 or height == nil or height <= 0 then return nil end
	local spaceWidth, spaceHeight = right - left, bottom - top
	local u, v = (x - left) / spaceWidth, (y - top) / spaceHeight
	local viewWidth = container:GetWidth() / (scale * width) / spaceWidth
	local viewHeight = container:GetHeight() / (scale * height) / spaceHeight
	local space = MapUtils:GetZoneDetailSpace(host)
	local function Fits(mapID, continent)
		local l, r, t, b = SmoothZoom.RectOn(mapID, space)
		if l == nil or r <= l or b <= t then return false end
		local ratio = (viewWidth / (r - l)) * (viewHeight / (b - t))
		if continent then return ratio <= ((mapID == host or MapUtils:GetZoneDetailContinent(host) == mapID) and SmoothZoom.leaveContinentArea or SmoothZoom.enterContinentArea) end

		return ratio <= ((mapID == host) and SmoothZoom.leaveArea or SmoothZoom.enterArea)
	end

	local pick = space
	if u < 0 or u > 1 or v < 0 or v > 1 then return pick end
	local hostCity = MapUtils.GetZoneDetailCityZone ~= nil and MapUtils:GetZoneDetailCityZone(host) ~= nil
	local minScale = SmoothZoom.GetMinScale(container)
	if not hostCity and minScale ~= nil and scale <= minScale * SmoothZoom.minZoomPick then return pick end
	local cityAtCenter = MapUtils:GetZoneDetailCityAt(space, u, v)
	if cityAtCenter ~= nil and cityAtCenter ~= host and not SmoothZoom.InCityCore(cityAtCenter, space, u, v, SmoothZoom.cityZoomCoreShare) then cityAtCenter = nil end
	local continent, zone
	if cityAtCenter ~= nil then
		continent = MapUtils:GetZoneDetailContinent(cityAtCenter)
		zone = C_Map.GetMapInfo(cityAtCenter)
	else
		continent, zone = SmoothZoom.ContinentAt(space, u, v, MapUtils:GetZoneDetailContinent(host), host)
	end
	if continent == nil or not SmoothZoom.IsSpace(continent) or not Fits(continent, true) then return pick end
	pick = continent
	local l, r, t, b = SmoothZoom.RectOn(continent, space)
	if l == nil or r <= l or b <= t then return pick end
	local cover = (host ~= continent and host ~= space) and 1 or SmoothZoom.zoneEnterCover
	local continentVisible = viewWidth >= (r - l) * cover and viewHeight >= (b - t) * cover
	if zone ~= nil and zone.mapID ~= continent and zone.mapType == Enum.UIMapType.Zone and SmoothZoom.IsSpace(zone.mapID) and not continentVisible and Fits(zone.mapID, false)
		and (MapUtils.GetZoneDetailCityZone == nil or MapUtils:GetZoneDetailCityZone(zone.mapID) == nil) then
		pick = zone.mapID
	end
	if pick == continent and zone ~= nil and not continentVisible and MapUtils.GetZoneDetailCityZone ~= nil then
		local around = MapUtils:GetZoneDetailCityZone(zone.mapID)
		if around ~= nil and SmoothZoom.IsSpace(around) and Fits(around, false) then pick = around end
	end
	local city = zone ~= nil and MapUtils.GetZoneDetailCityZone ~= nil and MapUtils:GetZoneDetailCityZone(zone.mapID) ~= nil and zone.mapID or nil
	if city == nil and pick ~= continent then
		local zl, zr, zt, zb = C_Map.GetMapRectOnMap(pick, space)
		local inner = zl ~= nil and zr > zl and zb > zt and C_Map.GetMapInfoAtPosition(pick, (u - zl) / (zr - zl), (v - zt) / (zb - zt))
		if inner and inner.mapID ~= pick and MapUtils:GetZoneDetailCityZone(inner.mapID) ~= nil and (inner.mapID == host or SmoothZoom.InCityCore(inner.mapID, space, u, v, SmoothZoom.cityZoomCoreShare)) then city = inner.mapID end
	end

	city = cityAtCenter or city or (hostCity and host or nil)
	if city ~= nil and not continentVisible and (city == host or not SmoothZoom.zoomingOut) then
		local cl, cr, ct, cb = C_Map.GetMapRectOnMap(city, space)
		if cl ~= nil and cr > cl and cb > ct and (city == host or (u >= cl and u <= cr and v >= ct and v <= cb)) then
			local cw, ch = cr - cl, cb - ct
			local refW = math.min(viewWidth, viewHeight * cw / ch)
			local refH = math.min(viewHeight, viewWidth * ch / cw)
			local halfWidth, halfHeight = refW / 2, refH / 2
			local overlapWidth = math.min(cr, u + halfWidth) - math.max(cl, u - halfWidth)
			local overlapHeight = math.min(cb, v + halfHeight) - math.max(ct, v - halfHeight)
			local minShare = city == host and SmoothZoom.cityLeaveShare or SmoothZoom.cityEnterShare
			if overlapWidth > 0 and overlapHeight > 0 and overlapWidth * overlapHeight >= refW * refH * minShare then
				if SmoothZoom.IsSpace(city) then return city end
				pick = city
			end
		end
	end

	if pick == continent and not continentVisible then
		for _, radius in ipairs(SmoothZoom.nearbyRadii) do
			for direction = 0, 7 do
				local angle = direction * math.pi / 4
				local sampleX = u + math.cos(angle) * viewWidth * radius
				local sampleY = v + math.sin(angle) * viewHeight * radius
				if sampleX >= l and sampleX <= r and sampleY >= t and sampleY <= b then
					local nearby = SmoothZoom.ZoneAt(continent, space, sampleX, sampleY, l, r, t, b)
					if nearby ~= nil and nearby.mapType == Enum.UIMapType.Zone and SmoothZoom.IsSpace(nearby.mapID) and MapUtils:GetZoneDetailCityZone(nearby.mapID) == nil and Fits(nearby.mapID, false) then
						pick = nearby.mapID
						break
					end
				end
			end

			if pick ~= continent then break end
		end
	end

	if pick ~= space and pick ~= continent then return SmoothZoom.PickDominantZone(host, pick, space, continent, l, r, t, b, u, v, viewWidth, viewHeight, x, y, scale, Fits) end

	return pick
end

function SmoothZoom.InCityCore(city, space, u, v, share)
	local l, r, t, b = SmoothZoom.RectOn(city, space)
	if l == nil or r <= l or b <= t then return false end
	share = share or SmoothZoom.cityCoreShare
	local reachX, reachY = (r - l) * share / 2, (b - t) * share / 2

	return math.abs(u - (l + r) / 2) <= reachX and math.abs(v - (t + b) / 2) <= reachY
end

function SmoothZoom.CityOrZone(info, space, u, v, keep)
	if info == nil or info.mapID == keep or MapUtils.GetZoneDetailCityZone == nil then return info end
	local around = MapUtils:GetZoneDetailCityZone(info.mapID)
	if around == nil or SmoothZoom.InCityCore(info.mapID, space, u, v) then return info end
	local l, r, t, b = SmoothZoom.RectOn(around, space)
	if l == nil or u < l or u > r or v < t or v > b then return nil end

	return C_Map.GetMapInfo(around)
end

function SmoothZoom.ZoneAt(continent, space, u, v, left, right, top, bottom, keep)
	local zone = C_Map.GetMapInfoAtPosition(continent, (u - left) / (right - left), (v - top) / (bottom - top))
	if zone == nil or zone.mapID == continent or not MapUtils.IsMapInside(zone.mapID, continent) then return nil end
	local l, r, t, b = SmoothZoom.RectOn(zone.mapID, space)
	if l ~= nil and u >= l and u <= r and v >= t and v <= b then return SmoothZoom.CityOrZone(zone, space, u, v, keep) end
end

function SmoothZoom.ContinentAt(space, u, v, preferred, keep)
	if MapUtils.GetZoneDetailContinents == nil then return nil end
	local fallback, foundContinent, foundZone
	for _, continent in ipairs(MapUtils:GetZoneDetailContinents(space)) do
		local l, r, t, b = SmoothZoom.RectOn(continent, space)
		if l ~= nil and r > l and b > t and u >= l and u <= r and v >= t and v <= b then
			local zone = SmoothZoom.ZoneAt(continent, space, u, v, l, r, t, b, keep)
			if zone ~= nil and continent == preferred then return continent, zone end
			if zone ~= nil and foundZone == nil then foundContinent, foundZone = continent, zone end
			if fallback == nil or continent == preferred then fallback = continent end
		end
	end

	return foundContinent or fallback, foundZone
end

function SmoothZoom.ClickTarget(host, x, y)
	local left, right, top, bottom = MapUtils:GetZoneDetailSpaceRect(host)
	if left == nil or x == nil or y == nil or right <= left or bottom <= top then return nil end
	local space = MapUtils:GetZoneDetailSpace(host)
	local continent, zone = SmoothZoom.ContinentAt(space, (x - left) / (right - left), (y - top) / (bottom - top), MapUtils:GetZoneDetailContinent(host))
	if continent == nil or zone == nil or zone.mapType ~= Enum.UIMapType.Zone then return nil end
	if host == space and continent ~= space then return continent, continent, space end

	return zone.mapID, continent, space
end

function SmoothZoom.ChildCityAt(host, x, y)
	if x == nil or y == nil or MapUtils.GetZoneDetailCityZone == nil then return nil end
	local info = C_Map.GetMapInfoAtPosition(host, x, y)
	if info == nil or info.mapID == host or MapUtils:GetZoneDetailCityZone(info.mapID) ~= host then return nil end

	return info.mapID
end

function MapUtils:GetOneMapTargetAt(host, x, y)
	if not SmoothZoom.IsSpace(host) then return nil end

	return SmoothZoom.ClickTarget(host, x, y)
end

function SmoothZoom.OnCanvasClick(map, button, x, y)
	if SmoothZoom.IsGamepad() then return false end
	local provider = SmoothZoom.GetWaypointProvider()
	if button == "LeftButton" and (IsControlKeyDown() or (provider ~= nil and provider.toggleActive == true)) then
		if MapUtils:IsOneMap() and not (MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()) then
			local cursorX, cursorY = SmoothZoom.CanvasCursor(map.ScrollContainer)
			local targetMapID, tx, ty, crossZone = SmoothZoom.ResolveWaypointTarget(map.ScrollContainer, cursorX or x, cursorY or y)
			if targetMapID ~= nil and crossZone then
				SmoothZoom.PlaceWaypoint(targetMapID, tx, ty, true)

				return true
			end
		end

		return false
	end
	if button == "RightButton" and MapUtils:IsOneMap() and not (MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()) then
		if SmoothZoom.GlideOut(WheelZoom.container) then
			WheelZoom.userChangedView = true

			return true
		end

		return false
	end
	if button ~= "LeftButton" or not MapUtils:IsOneMap() or MapUtils.GetZoneDetailContinents == nil then return false end
	if MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown() then return false end
	local host = map:GetMapID()
	if not SmoothZoom.IsSpace(host) then return false end
	local cursorX, cursorY = SmoothZoom.CanvasCursor(map.ScrollContainer)
	local target = SmoothZoom.ClickTarget(host, cursorX or x, cursorY or y)
	if target == host then target = SmoothZoom.ChildCityAt(host, cursorX or x, cursorY or y) end
	if target == nil or target == host then return false end
	WheelZoom.userChangedView = true
	SmoothZoom.anim = nil
	MapLevelZoom.lastSwitch = GetTime()
	WheelZoom.pending = nil
	if not SmoothZoom.GlideInto(WheelZoom.container, target) then
		MapUtils:SetWorldMapID(target, map)
		if map:GetMapID() == target then SmoothZoom.CenterOnMap(WheelZoom.container) end
	end

	return true
end

function SmoothZoom.Glide(container, toScale, toX, toY, onDone)
	if container == nil or toScale == nil or toScale <= 0 then return false end
	SmoothZoom.anim = nil
	local sx, sy = SmoothZoom.GetScroll(container)
	SmoothZoom.center = {
		["mapID"] = container.mapID,
		["fromScale"] = SmoothZoom.GetScale(container),
		["toScale"] = toScale,
		["fromX"] = sx or 0.5,
		["fromY"] = sy or 0.5,
		["toX"] = toX,
		["toY"] = toY,
		["time"] = 0,
		["oneMap"] = true,
		["glide"] = true,
		["onDone"] = onDone,
	}
	if not MapUtils:GetConfig("ONEMAPTRANSITIONS", false) then SmoothZoom.StepCenter(container, SmoothZoom.centerDuration) end

	return true
end

function SmoothZoom.FitView(container, target)
	local hostLeft, hostRight, hostTop, hostBottom = MapUtils:GetZoneDetailSpaceRect(container.mapID)
	local space = MapUtils:GetZoneDetailSpace(container.mapID)
	local left, right, top, bottom = SmoothZoom.RectOn(target, space)
	local width, height = container.Child:GetSize()
	if hostLeft == nil or left == nil or hostRight <= hostLeft or hostBottom <= hostTop or width == nil or width <= 0 or height == nil or height <= 0 then return nil end
	local l = hostLeft + left * (hostRight - hostLeft)
	local r = hostLeft + right * (hostRight - hostLeft)
	local t = hostTop + top * (hostBottom - hostTop)
	local b = hostTop + bottom * (hostBottom - hostTop)
	if r <= l or b <= t then return nil end

	return math.min(container:GetWidth() / ((r - l) * width), container:GetHeight() / ((b - t) * height)), (l + r) / 2, (t + b) / 2
end

function SmoothZoom.CenterOnMap(container)
	if container == nil or not SmoothZoom.CanSwitch(container) or MapUtils:GetZoneDetailCityZone(container.mapID) ~= nil then return end
	local scale, x, y = SmoothZoom.FitView(container, container.mapID)
	if scale == nil then return end
	SmoothZoom.anim = nil
	SmoothZoom.center = nil
	SmoothZoom.pickMapID = container.mapID
	SmoothZoom.SetView(container, scale, x, y, scale, x, y)
	SmoothZoom.userMoved = false
	if MapUtils.UpdateWorldPinsNow ~= nil then MapUtils.UpdateWorldPinsNow() end
	if MapUtils.UpdateWorldTransportsNow ~= nil then MapUtils.UpdateWorldTransportsNow() end
end

function SmoothZoom.GlideInto(container, target)
	if not MapUtils:GetConfig("ONEMAPTRANSITIONS", false) then return false end
	if container == nil or not SmoothZoom.CanSwitch(container) then return false end
	local scale, x, y = SmoothZoom.FitView(container, target)
	if scale == nil then return false end

	return SmoothZoom.Glide(
		container,
		scale,
		x,
		y,
		function()
			if not SmoothZoom.Switch(container, target, true) then
				MapLevelZoom.lastSwitch = GetTime()
				MapUtils:SetWorldMapID(target)
			end

			SmoothZoom.userMoved = false
		end
	)
end

function SmoothZoom.GlideOut(container)
	if container == nil or not MapUtils:IsOneMap() or InCombatLockdown() or not SmoothZoom.HasZoomLevels(container) then return false end
	if MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown() then return false end
	local parent = MapUtils.GetZoneDetailCityZone ~= nil and MapUtils:GetZoneDetailCityZone(container.mapID) or nil
	if parent == nil and not SmoothZoom.CanSwitch(container) then return false end
	parent = parent or SmoothZoom.GetParent(container.mapID)
	if parent == nil then return false end
	SmoothZoom.anim = nil
	MapLevelZoom.lastSwitch = GetTime()
	WheelZoom.pending = nil
	if not SmoothZoom.Switch(container, parent, true) then return false end
	SmoothZoom.userMoved = false

	return SmoothZoom.Glide(container, SmoothZoom.GetFitScale(container), 0.5, 0.5)
end

function MapUtils:GlideToMap(mapID, x, y)
	local container = WheelZoom.container
	if frame == nil or container == nil or mapID == nil or IsLocked() then return false end
	if not SmoothZoom.CanSwitch(container) or not SmoothZoom.IsSpace(mapID) then return false end
	if container.mapID == mapID and x == nil then return false end
	SmoothZoom.anim = nil
	SmoothZoom.center = nil
	MapLevelZoom.lastSwitch = GetTime()
	WheelZoom.pending = nil
	if container.mapID ~= mapID and not SmoothZoom.Switch(container, mapID, true) then return false end
	SmoothZoom.userMoved = false
	SmoothZoom.dragMapID = nil
	local minScale = SmoothZoom.GetFitScale(container)
	if minScale == nil or minScale <= 0 then return false end
	if x == nil or y == nil then return SmoothZoom.Glide(container, minScale, 0.5, 0.5) end

	local curScale = SmoothZoom.GetScale(container) or minScale
	return SmoothZoom.Glide(container, math.max(curScale, minScale), x, y)
end

function SmoothZoom.CheckPick(container, finishedDrag)
	if not finishedDrag and GetTime() - SmoothZoom.lastCheck < SmoothZoom.checkInterval then return end
	SmoothZoom.lastCheck = GetTime()
	if not SmoothZoom.CanSwitch(container) or (not finishedDrag and not SmoothZoom.IsSettled(container)) then return end
	if SmoothZoom.pickMapID ~= container.mapID then
		SmoothZoom.pickMapID = container.mapID
		SmoothZoom.userMoved = false
	end

	if not SmoothZoom.userMoved and not finishedDrag then return end
	local pick = SmoothZoom.PickMap(container)
	SmoothZoom.userMoved = false
	if pick ~= nil and pick ~= container.mapID and (SmoothZoom.IsSpace(pick) or MapUtils:GetZoneDetailCityZone(pick) ~= nil) then
		local followUnit = MapUtils.GetFollowUnit ~= nil and MapUtils:GetFollowUnit() or nil
		if followUnit ~= nil then
			local bestMapID = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit(followUnit)
			if bestMapID ~= nil and MapUtils:IsSecret(bestMapID) then bestMapID = nil end
			if pick ~= bestMapID then
				local pos = C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(pick, followUnit)
				local px, py
				if pos ~= nil then px, py = pos:GetXY() end
				if px == nil or py == nil or MapUtils:IsSecret(px) or MapUtils:IsSecret(py) or px < 0 or px > 1 or py < 0 or py > 1 or (px == 0 and py == 0) then return end
			end
		end

		SmoothZoom.Switch(container, pick, finishedDrag)
	end
end

function SmoothZoom.Step(container, elapsed)
	local anim = SmoothZoom.anim
	if anim == nil then return end
	if anim.mapID ~= container.mapID or not container:IsVisible() then
		SmoothZoom.anim = nil

		return
	end

	local scale = anim.scale or SmoothZoom.GetScale(container)
	if scale == nil or scale <= 0 or anim.target == nil or anim.target <= 0 then
		SmoothZoom.anim = nil

		return
	end
	local panning = SmoothZoom.IsTaintFree() and SmoothZoom.drag ~= nil or (SmoothZoom.minDrag ~= nil and SmoothZoom.minDrag.dragged) or (container.mouseButtonInfo and container.mouseButtonInfo.LeftButton and container.mouseButtonInfo.LeftButton.down and container.CanPan ~= nil and container:CanPan()) or false
	if panning then
		local offsetX, offsetY = SmoothZoom.CursorOffset(container)
		if offsetX ~= nil then
			local x, y = SmoothZoom.GetScroll(container)
			if not anim.dragging and x ~= nil and y ~= nil then anim.anchorX, anim.anchorY = x + offsetX / scale, y + offsetY / scale end
			anim.offsetX, anim.offsetY = offsetX, offsetY
		end

		anim.startScale, anim.correctX, anim.correctY = scale, nil, nil
	elseif MapUtils.GetFollowZoomAnchor ~= nil then
		local fx, fy = MapUtils:GetFollowZoomAnchor(container)
		if fx ~= nil and fy ~= nil then
			anim.anchorX, anim.anchorY = fx, fy
			anim.offsetX, anim.offsetY = 0, 0
			anim.correctX, anim.correctY = nil, nil
		end
	end

	anim.dragging = panning
	local share = 1 - math.exp(-(elapsed or 0) * SmoothZoom.speed)
	local nextScale = math.exp(math.log(scale) + (math.log(anim.target) - math.log(scale)) * share)
	if math.abs(math.log(anim.target / nextScale)) < SmoothZoom.snapLog then
		nextScale = anim.target
		SmoothZoom.anim = nil
	end

	anim.startScale = anim.startScale or scale
	anim.scale = nextScale
	local x, y = anim.anchorX - anim.offsetX / nextScale, anim.anchorY - anim.offsetY / nextScale
	if anim.target < anim.startScale and not panning then
		if anim.correctX == nil then
			local minX, maxX, minY, maxY = SmoothZoom.GetExtents(container, anim.target)
			local finalX, finalY = anim.anchorX - anim.offsetX / anim.target, anim.anchorY - anim.offsetY / anim.target
			anim.correctX, anim.correctY = Clamp(finalX, minX, maxX) - finalX, Clamp(finalY, minY, maxY) - finalY
		end

		local progress = Clamp(math.log(nextScale / anim.startScale) / math.log(anim.target / anim.startScale), 0, 1)
		x, y = x + anim.correctX * progress, y + anim.correctY * progress
	end

	SmoothZoom.SetView(container, nextScale, x, y, nextScale, x, y, anim.preserveCityScale)
end

function SmoothZoom.SyncWheelMode(container)
	if SmoothZoom.taintFree then return end
	if container.SetMouseWheelZoomMode == nil or MAP_CANVAS_MOUSE_WHEEL_ZOOM_BEHAVIOR_NONE == nil then return end
	if MapUtils:IsOneMap() and not SmoothZoom.IsGamepad() then
		if container.mouseWheelZoomMode ~= MAP_CANVAS_MOUSE_WHEEL_ZOOM_BEHAVIOR_NONE then
			SmoothZoom.blizzardWheelMode = container.mouseWheelZoomMode
			container:SetMouseWheelZoomMode(MAP_CANVAS_MOUSE_WHEEL_ZOOM_BEHAVIOR_NONE)
		end
	elseif SmoothZoom.blizzardWheelMode ~= nil then
		container:SetMouseWheelZoomMode(SmoothZoom.blizzardWheelMode)
		SmoothZoom.blizzardWheelMode = nil
	end
end

function SmoothZoom.RaiseSidePanelButton(btn, catcherRank, nextStrata, minLevel)
	if btn == nil or (btn.IsForbidden ~= nil and btn:IsForbidden()) then return end
	if InCombatLockdown() and btn.IsProtected ~= nil and btn:IsProtected() then return end
	if nextStrata ~= nil and btn.GetFrameStrata ~= nil and btn.SetFrameStrata ~= nil then
		local btnRank = SmoothZoom.strataRank[btn:GetFrameStrata()]
		if btnRank ~= nil and btnRank <= catcherRank then btn:SetFrameStrata(nextStrata) end

		return
	end

	if minLevel ~= nil and btn.GetFrameLevel ~= nil and btn.SetFrameLevel ~= nil and btn:GetFrameLevel() < minLevel then btn:SetFrameLevel(minLevel) end
end

function SmoothZoom.SyncSidePanelToggle(catcher, targetLevel, want)
	local toggle = frame and frame.SidePanelToggle
	if toggle == nil or (toggle.IsForbidden ~= nil and toggle:IsForbidden()) then return end
	if InCombatLockdown() and toggle.IsProtected ~= nil and toggle:IsProtected() then return end
	if not want then
		local original = SmoothZoom.sidePanelOriginalStrata
		local raised = SmoothZoom.sidePanelRaisedStrata
		if original ~= nil and raised ~= nil then
			if toggle.GetFrameStrata ~= nil and toggle:GetFrameStrata() == raised and toggle.SetFrameStrata ~= nil then toggle:SetFrameStrata(original) end
			for _, btn in ipairs({toggle.OpenButton, toggle.CloseButton}) do
				if btn ~= nil and (btn.IsForbidden == nil or not btn:IsForbidden()) and btn.GetFrameStrata ~= nil and btn:GetFrameStrata() == raised and btn.SetFrameStrata ~= nil then btn:SetFrameStrata(original) end
			end
		end

		SmoothZoom.sidePanelOriginalStrata = nil
		SmoothZoom.sidePanelRaisedStrata = nil

		return
	end

	if catcher == nil or catcher.GetFrameStrata == nil or toggle.GetFrameStrata == nil then return end
	local catcherRank = SmoothZoom.strataRank[catcher:GetFrameStrata()]
	local toggleStrata = toggle:GetFrameStrata()
	local toggleRank = SmoothZoom.strataRank[toggleStrata]
	if catcherRank ~= nil and toggleRank ~= nil and toggleRank > catcherRank then return end
	local nextStrata = catcherRank ~= nil and SmoothZoom.strataOrder[catcherRank + 1] or nil
	if nextStrata ~= nil and toggle.SetFrameStrata ~= nil then
		if SmoothZoom.sidePanelOriginalStrata == nil then SmoothZoom.sidePanelOriginalStrata = toggleStrata end
		SmoothZoom.sidePanelRaisedStrata = nextStrata
		toggle:SetFrameStrata(nextStrata)
		SmoothZoom.RaiseSidePanelButton(toggle.OpenButton, catcherRank, nextStrata, nil)
		SmoothZoom.RaiseSidePanelButton(toggle.CloseButton, catcherRank, nextStrata, nil)

		return
	end

	if targetLevel ~= nil and toggle.GetFrameLevel ~= nil and toggle.SetFrameLevel ~= nil then
		if toggle:GetFrameLevel() <= targetLevel then toggle:SetFrameLevel(targetLevel + 1) end
		local minBtnLevel = targetLevel + 2
		SmoothZoom.RaiseSidePanelButton(toggle.OpenButton, nil, nil, minBtnLevel)
		SmoothZoom.RaiseSidePanelButton(toggle.CloseButton, nil, nil, minBtnLevel)
	end
end

function SmoothZoom.IsPvPReportContext()
	if GetCVarBool ~= nil and not GetCVarBool("enablePVPNotifyAFK") then return false end
	if IsInInstance ~= nil then
		local _, instanceType = IsInInstance()
		if instanceType == "pvp" then return true end
	end
	if IsInActiveWorldPVP ~= nil and IsInActiveWorldPVP() then return true end

	return false
end

function SmoothZoom.SyncCatcherRightPassThrough(catcher)
	if catcher == nil or catcher.SetPassThroughButtons == nil or InCombatLockdown() then return end
	local passRight = SmoothZoom.IsPvPReportContext()
	if SmoothZoom.catcherPassRight == passRight or (SmoothZoom.catcherPassRight == nil and not passRight) then return end
	if passRight then
		catcher:SetPassThroughButtons("RightButton")
		SmoothZoom.rightDown = nil
	else
		catcher:SetPassThroughButtons()
	end
	SmoothZoom.catcherPassRight = passRight
end

function SmoothZoom.IsBlizzardMapFrame(obj, container)
	if obj == nil or obj == frame or obj == container or obj == (container and container.Child) then return true end
	if obj == grip or obj == MAP_SIZE.border or SmoothZoom.IsOwnCanvasFrame(obj) then return true end
	if obj == QuestMapFrame or obj == frame.QuestLog or obj == frame.BorderFrame or obj == frame.BlackoutFrame or obj == frame.TitleCanvasSpacerFrame or obj == frame.NavBar or obj == frame.SidePanelToggle or obj == frame.MiniBorderFrame or obj == frame.NineSlice or obj == frame.TitleContainer or obj == frame.CloseButton or obj == frame.MaximizeMinimizeFrame or obj == frame.PortraitContainer or obj == frame.Bg then return true end
	if obj.owningMap == frame or obj.SetPinSize ~= nil or obj.DrawBlob ~= nil or obj.SetBorderScalar ~= nil or obj.insetIndex ~= nil then return true end

	return false
end

function SmoothZoom.CollectForeignOverlayCandidates(parent, container, cacheKey)
	if parent == nil or parent.GetChildren == nil then return nil end
	local hasCount = parent.GetNumChildren ~= nil
	local num = hasCount and (parent:GetNumChildren() or 0) or nil
	local cache = SmoothZoom[cacheKey]
	if hasCount and cache ~= nil and cache.parent == parent and cache.count == num then return cache.list end
	if cache == nil then
		cache = {
			list = {}
		}
		SmoothZoom[cacheKey] = cache
	else
		wipe(cache.list)
	end

	cache.parent = parent
	cache.count = num
	local list = cache.list
	local children = {parent:GetChildren()}
	for i = 1, #children do
		local obj = children[i]
		if not SmoothZoom.IsBlizzardMapFrame(obj, container) and not (obj.IsForbidden ~= nil and obj:IsForbidden()) then list[#list + 1] = obj end
	end

	return list
end

function SmoothZoom.IsOverlayAboveContainer(obj, contRank, contLevel)
	if contRank ~= nil and obj.GetFrameStrata ~= nil then
		local objStrata = obj:GetFrameStrata()
		local objRank = type(objStrata) == "string" and not MapUtils:IsSecret(objStrata) and SmoothZoom.strataRank[objStrata] or nil
		if objRank ~= nil then
			if objRank < contRank then return false end
			if objRank > contRank then return true end
		end
	end

	if contLevel ~= nil and obj.GetFrameLevel ~= nil then
		local objLevel = obj:GetFrameLevel()
		if type(objLevel) == "number" and not MapUtils:IsSecret(objLevel) and objLevel < contLevel then return false end
	end

	return true
end

function SmoothZoom.GetSafeScreenRect(obj, effScale)
	if obj == nil or obj.GetRect == nil or effScale == nil or effScale <= 0 then return nil end
	local l, b, w, h = obj:GetRect()
	if type(l) ~= "number" or type(b) ~= "number" or type(w) ~= "number" or type(h) ~= "number" then return nil end
	if MapUtils:IsSecret(l) or MapUtils:IsSecret(b) or MapUtils:IsSecret(w) or MapUtils:IsSecret(h) then return nil end
	if w <= 0 or h <= 0 then return nil end

	return l * effScale, b * effScale, (l + w) * effScale, (b + h) * effScale
end

function SmoothZoom.MatchesForeignOverlay(obj, minW, minH, refScale, minInterW, minInterH)
	if obj == nil or (obj.IsForbidden ~= nil and obj:IsForbidden()) or SmoothZoom.IsOwnCanvasFrame(obj) then return false end
	local clickEnabled = obj.IsShown ~= nil and obj:IsShown() and (obj.IsVisible == nil or obj:IsVisible()) and ((obj.IsMouseClickEnabled ~= nil and obj:IsMouseClickEnabled() == true) or (obj.IsMouseClickEnabled == nil and obj.IsMouseEnabled ~= nil and obj:IsMouseEnabled() == true))
	if not clickEnabled or obj.GetSize == nil then return false end
	local bounds = SmoothZoom.overlayBounds
	local contRank = bounds and bounds.contRank or nil
	local contLevel = bounds and bounds.contLevel or nil
	if not SmoothZoom.IsOverlayAboveContainer(obj, contRank, contLevel) then return false end
	local w, h = obj:GetSize()
	if type(w) ~= "number" or type(h) ~= "number" or MapUtils:IsSecret(w) or MapUtils:IsSecret(h) then return false end
	local objScale = obj.GetEffectiveScale ~= nil and obj:GetEffectiveScale() or nil
	if type(objScale) ~= "number" or MapUtils:IsSecret(objScale) or objScale <= 0 then objScale = nil end
	if refScale ~= nil and objScale ~= nil then
		local ratio = objScale / refScale
		w, h = w * ratio, h * ratio
	end

	if w < minW or h < minH then return false end
	local cLeft = bounds and bounds.cLeft or nil
	if cLeft ~= nil and objScale ~= nil then
		local oLeft, oBottom, oRight, oTop = SmoothZoom.GetSafeScreenRect(obj, objScale)
		if oLeft ~= nil then
			local interW = math.min(bounds.cRight, oRight) - math.max(cLeft, oLeft)
			local interH = math.min(bounds.cTop, oTop) - math.max(bounds.cBottom, oBottom)
			if interW < minInterW or interH < minInterH then return false end
		end
	end

	return true
end

function SmoothZoom.CheckForeignOverlayList(list, minW, minH, refScale, minInterW, minInterH)
	if list == nil then return nil end
	for i = 1, #list do
		local obj = list[i]
		if SmoothZoom.MatchesForeignOverlay(obj, minW, minH, refScale, minInterW, minInterH) then return obj end
	end

	return nil
end

function SmoothZoom.HasForeignMouseOverlay(container, forceScan)
	SmoothZoom.foreignOverlayFrame = nil
	if container == nil or container.GetSize == nil then return false end
	local cList = SmoothZoom.CollectForeignOverlayCandidates(container, container, "containerOverlayCache")
	local fList = frame ~= nil and SmoothZoom.CollectForeignOverlayCandidates(frame, container, "frameOverlayCache") or nil
	local overlays = nil
	if container.Child ~= nil then
		local now = GetTime()
		if forceScan or SmoothZoom.externalCanvas ~= container.Child or SmoothZoom.lastExternalOverlayScan == nil or now - SmoothZoom.lastExternalOverlayScan >= 0.2 then
			SmoothZoom.lastExternalOverlayScan = now
			SmoothZoom.ScanExternalChildren(container.Child, forceScan)
		end

		overlays = SmoothZoom.externalOverlays
	end

	if (cList == nil or #cList == 0) and (fList == nil or #fList == 0) and (overlays == nil or #overlays == 0) then return false end
	local cw, ch = container:GetSize()
	if type(cw) ~= "number" or type(ch) ~= "number" or MapUtils:IsSecret(cw) or MapUtils:IsSecret(ch) or cw <= 0 or ch <= 0 then return false end
	local minW, minH = cw * 0.5, ch * 0.5
	local contScale = container.GetEffectiveScale ~= nil and container:GetEffectiveScale() or 1
	if type(contScale) ~= "number" or MapUtils:IsSecret(contScale) or contScale <= 0 then contScale = nil end
	local bounds = SmoothZoom.overlayBounds
	if bounds == nil then
		bounds = {}
		SmoothZoom.overlayBounds = bounds
	end

	local contStrata = container.GetFrameStrata ~= nil and container:GetFrameStrata() or nil
	bounds.contRank = type(contStrata) == "string" and not MapUtils:IsSecret(contStrata) and SmoothZoom.strataRank[contStrata] or nil
	local contLevel = container.GetFrameLevel ~= nil and container:GetFrameLevel() or nil
	bounds.contLevel = type(contLevel) == "number" and not MapUtils:IsSecret(contLevel) and contLevel or nil
	local cLeft, cBottom, cRight, cTop = SmoothZoom.GetSafeScreenRect(container, contScale)
	bounds.cLeft, bounds.cBottom, bounds.cRight, bounds.cTop = cLeft, cBottom, cRight, cTop
	local minInterW = contScale ~= nil and (minW * contScale) or 0
	local minInterH = contScale ~= nil and (minH * contScale) or 0
	local hit = SmoothZoom.CheckForeignOverlayList(cList, minW, minH, contScale, minInterW, minInterH)
	if hit == nil then hit = SmoothZoom.CheckForeignOverlayList(fList, minW, minH, contScale, minInterW, minInterH) end
	if hit == nil and overlays ~= nil and #overlays > 0 and container.Child ~= nil and container.Child.GetSize ~= nil then
		local canvas = container.Child
		local canvasW, canvasH = canvas:GetSize()
		local canvasScale = canvas.GetEffectiveScale ~= nil and canvas:GetEffectiveScale() or nil
		if type(canvasW) == "number" and type(canvasH) == "number" and type(canvasScale) == "number" and not MapUtils:IsSecret(canvasW) and not MapUtils:IsSecret(canvasH) and not MapUtils:IsSecret(canvasScale) and canvasW > 0 and canvasH > 0 and canvasScale > 0 then
			local canvasMinInterW = contScale ~= nil and (math.min(cw * contScale, canvasW * canvasScale) * 0.5) or 1
			local canvasMinInterH = contScale ~= nil and (math.min(ch * contScale, canvasH * canvasScale) * 0.5) or 1
			hit = SmoothZoom.CheckForeignOverlayList(overlays, canvasW * 0.5, canvasH * 0.5, canvasScale, canvasMinInterW, canvasMinInterH)
		end
	end

	if hit ~= nil then
		SmoothZoom.foreignOverlayFrame = hit

		return true
	end

	return false
end

function MapUtils:GetForeignOverlayDebugInfo()
	local catcher = SmoothZoom.catcher
	local catcherState = catcher == nil and "nil" or (catcher:IsShown() and "shown" or "hidden")
	local hit = SmoothZoom.foreignOverlayFrame
	if hit == nil then return format("catcher=%s overlay=none", catcherState) end
	local ok, name, w, h, s, es, st, lv = pcall(function()
		local gw, gh = 0, 0
		if hit.GetSize ~= nil then gw, gh = hit:GetSize() end
		local gs = hit.GetScale ~= nil and hit:GetScale() or 0
		local ges = hit.GetEffectiveScale ~= nil and hit:GetEffectiveScale() or 0
		local glv = hit.GetFrameLevel ~= nil and hit:GetFrameLevel() or 0
		if type(gw) ~= "number" or MapUtils:IsSecret(gw) then gw = 0 end
		if type(gh) ~= "number" or MapUtils:IsSecret(gh) then gh = 0 end
		if type(gs) ~= "number" or MapUtils:IsSecret(gs) then gs = 0 end
		if type(ges) ~= "number" or MapUtils:IsSecret(ges) then ges = 0 end
		if type(glv) ~= "number" or MapUtils:IsSecret(glv) then glv = 0 end

		return tostring(hit.GetDebugName ~= nil and hit:GetDebugName() or hit), gw, gh, gs, ges, tostring(hit.GetFrameStrata ~= nil and hit:GetFrameStrata() or "?"), glv
	end)
	if not ok then return format("catcher=%s overlay=?", catcherState) end

	return format("catcher=%s overlay=%s size=%.0fx%.0f scale=%.3f eff=%.3f %s:%d", catcherState, name, w, h, s, es, st, lv)
end

function SmoothZoom.SyncCatcher(container, throttled)
	if not SmoothZoom.taintFree or container == nil then return end
	local want = MapUtils:IsOneMap() and not SmoothZoom.IsGamepad()
	if not want then
		SmoothZoom.foreignOverlayFrame = nil
		SmoothZoom.foreignOverlayActive = nil
		SmoothZoom.lastForeignOverlayCheck = nil
	else
		local now = GetTime()
		local hasOverlay = SmoothZoom.foreignOverlayActive
		if not throttled or SmoothZoom.lastForeignOverlayCheck == nil or now - SmoothZoom.lastForeignOverlayCheck >= 0.35 then
			SmoothZoom.lastForeignOverlayCheck = now
			hasOverlay = SmoothZoom.HasForeignMouseOverlay(container, not throttled)
			SmoothZoom.foreignOverlayActive = hasOverlay
		end

		if hasOverlay then want = false end
	end
	local catcher = SmoothZoom.catcher
	if not want then
		if catcher ~= nil and catcher:IsShown() then catcher:Hide() end
		SmoothZoom.SyncSidePanelToggle(catcher, nil, false)
		SmoothZoom.drag = nil
		SmoothZoom.rightDown = nil

		return
	end

	if catcher == nil then
		local parent = container.Child or container
		catcher = CreateFrame("Frame", nil, parent)
		if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(catcher) end
		catcher:SetPoint("TOPLEFT", parent, "TOPLEFT", -4000, 4000)
		catcher:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 4000, -4000)
		if catcher.SetMouseClickEnabled ~= nil and catcher.SetMouseMotionEnabled ~= nil then
			catcher:SetMouseClickEnabled(true)
			catcher:SetMouseMotionEnabled(false)
		else
			catcher:EnableMouse(true)
		end

		catcher:EnableMouseWheel(true)
		catcher:SetScript("OnMouseWheel", function(_, delta)
			MapLevelZoom.OnMouseWheel(container, delta)
			SmoothZoom.OnMouseWheel(container, delta)
		end)
		catcher:SetScript("OnMouseDown", function(_, button) SmoothZoom.OnTaintFreeMouseDown(container, button) end)
		catcher:SetScript("OnMouseUp", function(_, button) SmoothZoom.OnTaintFreeMouseUp(container, button) end)
		catcher:SetScript("OnHide", function()
			SmoothZoom.drag = nil
			SmoothZoom.rightDown = nil
		end)
		SmoothZoom.catcher = catcher
	end

	local childLevel = container.Child and container.Child:GetFrameLevel() or container:GetFrameLevel()
	local targetLevel = math.max(childLevel, container:GetFrameLevel() + 1)
	if catcher:GetFrameLevel() ~= targetLevel then catcher:SetFrameLevel(targetLevel) end
	if not catcher:IsShown() then catcher:Show() end
	SmoothZoom.SyncCatcherRightPassThrough(catcher)
	SmoothZoom.SyncSidePanelToggle(catcher, targetLevel, true)
end

function SmoothZoom.IsGamepad()
	return MapUtils:IsGamepadUI()
end

function SmoothZoom.InstallClickHandler()
	if SmoothZoom.IsTaintFree() then return end
	if SmoothZoom.clickHandlerInstalled or frame == nil or frame.AddCanvasClickHandler == nil then return end
	if not MapUtils:IsOneMap() or SmoothZoom.IsGamepad() then return end
	SmoothZoom.clickHandlerInstalled = true
	frame:AddCanvasClickHandler(SmoothZoom.OnCanvasClick, 85)
end

function SmoothZoom.InstallMinDrag(container)
	if SmoothZoom.minDragInstalled or container == nil then return end
	SmoothZoom.minDragInstalled = true
	container:HookScript("OnMouseDown", function(_, button)
		if SmoothZoom.taintFree or SmoothZoom.IsGamepad() or button ~= "LeftButton" or not MapUtils:IsOneMap() then return end
		if IsControlKeyDown() then return end
		local provider = SmoothZoom.GetWaypointProvider()
		if provider ~= nil and provider.toggleActive == true then return end
		if container.CanPan ~= nil and container:CanPan() then return end
		if container.mapID == nil then return end
		local cx, cy = SmoothZoom.ScaledCursorPosition(container)
		SmoothZoom.minDrag = {
			["startX"] = cx,
			["startY"] = cy,
			["lastX"] = cx,
			["lastY"] = cy,
			["dragged"] = false,
			["mapID"] = container.mapID,
		}
	end)
	container:HookScript("OnMouseUp", function(_, button)
		if button == "LeftButton" then SmoothZoom.minDrag = nil end
	end)
	container:HookScript("OnHide", function() SmoothZoom.minDrag = nil end)
end

function SmoothZoom.StepMinDrag(container)
	local drag = SmoothZoom.minDrag
	if drag == nil then return false end
	if not IsMouseButtonDown("LeftButton") or drag.mapID ~= container.mapID or not MapUtils:IsOneMap() or SmoothZoom.IsGamepad() then
		SmoothZoom.minDrag = nil

		return false
	end

	local cx, cy = SmoothZoom.ScaledCursorPosition(container)
	if not drag.dragged then
		local dx, dy = cx - drag.startX, cy - drag.startY
		if dx * dx + dy * dy > 20 then drag.dragged = true end
	end

	if drag.dragged and (cx ~= drag.lastX or cy ~= drag.lastY) then
		local scale = SmoothZoom.GetScale(container)
		local childW, childH = container.Child:GetSize()
		local sx, sy = SmoothZoom.GetScroll(container)
		if scale ~= nil and scale > 0 and childW ~= nil and childW > 0 and childH ~= nil and childH > 0 and sx ~= nil and sy ~= nil then
			local nx = sx + (drag.lastX - cx) / (childW * scale)
			local ny = sy + (cy - drag.lastY) / (childH * scale)
			local city = MapUtils.GetZoneDetailCityZone ~= nil and MapUtils:GetZoneDetailCityZone(container.mapID) ~= nil
			SmoothZoom.SetView(container, scale, nx, ny, scale, nx, ny, city)
		end
	end

	drag.lastX, drag.lastY = cx, cy

	return drag.dragged
end

function SmoothZoom.OnTaintFreeMouseDown(container, button)
	if not SmoothZoom.taintFree or SmoothZoom.IsGamepad() or not MapUtils:IsOneMap() then return end
	local cx, cy = SmoothZoom.ScaledCursorPosition(container)
	if button == "LeftButton" then
		if MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown() then return end
		local provider = SmoothZoom.GetWaypointProvider()
		local waypointAction = IsControlKeyDown() or (provider ~= nil and provider.toggleActive == true)
		SmoothZoom.drag = {
			["startX"] = cx,
			["startY"] = cy,
			["lastX"] = cx,
			["lastY"] = cy,
			["dragged"] = false,
			["mapID"] = container.mapID,
			["waypointAction"] = waypointAction,
		}
	elseif button == "RightButton" then
		SmoothZoom.rightDown = {
			["startX"] = cx,
			["startY"] = cy,
		}
	end
end

function SmoothZoom.OnTaintFreeMouseUp(container, button)
	if not SmoothZoom.taintFree or SmoothZoom.IsGamepad() or not MapUtils:IsOneMap() then return end
	if button == "MiddleButton" then
		if MapUtils.OnCustomMarkerMouseUp ~= nil then MapUtils:OnCustomMarkerMouseUp(container, button) end

		return
	end

	if button == "LeftButton" then
		local drag = SmoothZoom.drag
		SmoothZoom.drag = nil
		if drag == nil or drag.dragged then return end
		local cx, cy = SmoothZoom.CanvasCursor(container)
		if drag.waypointAction or IsControlKeyDown() then
			local targetMapID, tx, ty = SmoothZoom.ResolveWaypointTarget(container, cx, cy)
			if targetMapID ~= nil then
				SmoothZoom.PlaceWaypoint(targetMapID, tx, ty, true)
			elseif drag.waypointAction and MAP_PIN_INVALID_MAP ~= nil and RED_FONT_COLOR ~= nil and UIErrorsFrame ~= nil then
				UIErrorsFrame:AddMessage(MAP_PIN_INVALID_MAP, RED_FONT_COLOR:GetRGBA())
			end

			return
		end

		if cx ~= nil and cy ~= nil and frame ~= nil and frame.ProcessCanvasClickHandlers ~= nil and frame:ProcessCanvasClickHandlers(button, Clamp(cx, 0, 1), Clamp(cy, 0, 1)) then return end
		if IsModifierKeyDown() and SmoothZoom.questieWaypointHover ~= nil and type(SmoothZoom.questieWaypointHover.Click) == "function" then
			local ok, handled = pcall(SmoothZoom.questieWaypointHover.Click, button)
			if ok and handled then return end
		end
		if not SmoothZoom.OnCanvasClick(frame, "LeftButton", cx, cy) and container.mapID ~= nil and cx ~= nil and cy ~= nil and cx >= 0 and cx <= 1 and cy >= 0 and cy <= 1 and C_Map.GetMapInfoAtPosition ~= nil then
			local info = C_Map.GetMapInfoAtPosition(container.mapID, cx, cy)
			if info ~= nil and info.mapID ~= nil and info.mapID ~= container.mapID then MapUtils:SetWorldMapID(info.mapID) end
		end

		return
	end

	if button == "RightButton" then
		local rd = SmoothZoom.rightDown
		SmoothZoom.rightDown = nil
		if rd == nil then return end
		local cx, cy = SmoothZoom.ScaledCursorPosition(container)
		local dx, dy = cx - rd.startX, cy - rd.startY
		if dx * dx + dy * dy > 20 then return end
		if MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown() then
			MapUtils:ToggleInstanceMap()

			return
		end

		local ncx, ncy = SmoothZoom.CanvasCursor(container)
		if not SmoothZoom.IsPvPReportContext() and ncx ~= nil and ncy ~= nil and frame ~= nil and frame.ProcessCanvasClickHandlers ~= nil and frame:ProcessCanvasClickHandlers(button, Clamp(ncx, 0, 1), Clamp(ncy, 0, 1)) then return end
		if IsModifierKeyDown() and SmoothZoom.questieWaypointHover ~= nil and type(SmoothZoom.questieWaypointHover.Click) == "function" then
			local ok, handled = pcall(SmoothZoom.questieWaypointHover.Click, button)
			if ok and handled then return end
		end
		if not SmoothZoom.OnCanvasClick(frame, "RightButton") then
			local info = container.mapID and C_Map.GetMapInfo(container.mapID)
			if info ~= nil and info.parentMapID ~= nil and info.parentMapID > 0 then MapUtils:SetWorldMapID(info.parentMapID) end
		end
	end
end

function SmoothZoom.GetWaypointProvider()
	if SmoothZoom.waypointProviderChecked then return SmoothZoom.waypointProvider end
	if frame == nil or frame.dataProviders == nil then return nil end
	SmoothZoom.waypointProviderChecked = true
	for provider in pairs(frame.dataProviders) do
		if provider.OnWayPointLocationToggleUpdate ~= nil then
			SmoothZoom.waypointProvider = provider
			break
		end

		if type(provider.GetPinTemplate) == "function" then
			local ok, template = pcall(provider.GetPinTemplate, provider)
			if ok and template == "WaypointLocationPinTemplate" then
				SmoothZoom.waypointProvider = provider
				break
			end
		end
	end

	return SmoothZoom.waypointProvider
end

function SmoothZoom.InstallTaintFreeMouse(container)
	if SmoothZoom.taintFreeMouseInstalled or container == nil then return end
	SmoothZoom.taintFreeMouseInstalled = true
	if SmoothZoom.taintFree then
		SmoothZoom.SyncCatcher(container)
		if SmoothZoom.pvpEvents == nil then
			local ev = CreateFrame("Frame")
			pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
			pcall(ev.RegisterEvent, ev, "ZONE_CHANGED_NEW_AREA")
			pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
			pcall(ev.RegisterEvent, ev, "CVAR_UPDATE")
			ev:SetScript("OnEvent", function(_, event, cvar)
				if event == "CVAR_UPDATE" and cvar ~= "enablePVPNotifyAFK" then return end
				SmoothZoom.SyncCatcherRightPassThrough(SmoothZoom.catcher)
			end)
			SmoothZoom.pvpEvents = ev
		end
	end
	container:HookScript("OnHide", function()
		SmoothZoom.drag = nil
		SmoothZoom.rightDown = nil
	end)
end

function SmoothZoom.StepDrag(container)
	local drag = SmoothZoom.drag
	if drag == nil or drag.waypointAction then return false end
	if not IsMouseButtonDown("LeftButton") or drag.mapID ~= container.mapID or not MapUtils:IsOneMap() or SmoothZoom.IsGamepad() then
		SmoothZoom.drag = nil

		return false
	end

	local cx, cy = SmoothZoom.ScaledCursorPosition(container)
	if not drag.dragged then
		local dx, dy = cx - drag.startX, cy - drag.startY
		if dx * dx + dy * dy > 20 then drag.dragged = true end
	end

	if drag.dragged and (cx ~= drag.lastX or cy ~= drag.lastY) then
		local scale = SmoothZoom.GetScale(container)
		local childW, childH = container.Child:GetSize()
		local sx, sy = SmoothZoom.GetScroll(container)
		if scale ~= nil and scale > 0 and childW ~= nil and childW > 0 and childH ~= nil and childH > 0 and sx ~= nil and sy ~= nil then
			local nx = sx + (drag.lastX - cx) / (childW * scale)
			local ny = sy + (cy - drag.lastY) / (childH * scale)
			local city = MapUtils.GetZoneDetailCityZone ~= nil and MapUtils:GetZoneDetailCityZone(container.mapID) ~= nil
			SmoothZoom.SetView(container, scale, nx, ny, scale, nx, ny, city)
		end
	end

	drag.lastX, drag.lastY = cx, cy

	return drag.dragged
end

local WaypointOverlay = {}

function WaypointOverlay.GetBlizzardPin()
	if frame == nil or frame.pinPools == nil then return nil end
	local pool = frame.pinPools["WaypointLocationPinTemplate"]
	if pool == nil or pool.EnumerateActive == nil then return nil end
	for pin in pool:EnumerateActive() do
		return pin
	end

	return nil
end

function WaypointOverlay.Hide()
	local pin = WaypointOverlay.blizzPin
	if pin ~= nil and pin.Icon ~= nil then pin.Icon:SetPoint("CENTER", 0, 0) end
	local overlay = WaypointOverlay.frame
	if overlay ~= nil then
		if overlay.Icon ~= nil then
			overlay.Icon:SetPoint("CENTER", 0, 0)
			overlay.Icon:Hide()
		end

		if overlay:IsShown() then overlay:Hide() end
	end

	WaypointOverlay.blizzPin = nil
	WaypointOverlay.crossZone = false
	WaypointOverlay.crossHost = nil
	WaypointOverlay.crossMapID = nil
end

function WaypointOverlay.ShareWaypoint()
	local link = C_Map ~= nil and C_Map.GetUserWaypointHyperlink ~= nil and C_Map.GetUserWaypointHyperlink() or nil
	if link ~= nil and link ~= "" then
		local inserted = false
		if ChatFrameUtil ~= nil and ChatFrameUtil.InsertLink ~= nil then
			inserted = ChatFrameUtil.InsertLink(link) == true
			if not inserted and ChatFrameUtil.OpenChat ~= nil then ChatFrameUtil.OpenChat(link) end
		elseif ChatEdit_InsertLink ~= nil then
			inserted = ChatEdit_InsertLink(link) == true
			if not inserted and ChatFrame_OpenChat ~= nil then ChatFrame_OpenChat(link) end
		end
	end

	if SOUNDKIT ~= nil and SOUNDKIT.UI_MAP_WAYPOINT_CHAT_SHARE ~= nil then PlaySound(SOUNDKIT.UI_MAP_WAYPOINT_CHAT_SHARE) end
end

function WaypointOverlay.EnsureFrame(container)
	local overlay = WaypointOverlay.frame
	if overlay ~= nil then return overlay end
	local parent = container and (container.Child or container)
	if parent == nil then return nil end
	overlay = CreateFrame("Frame", nil, parent)
	if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(overlay) end
	overlay:EnableMouse(true)
	if overlay.SetMouseClickEnabled ~= nil then overlay:SetMouseClickEnabled(true) end
	local icon = overlay:CreateTexture(nil, "OVERLAY")
	icon:SetSize(30, 30)
	icon:SetPoint("CENTER", 0, 0)
	icon:Hide()
	overlay.Icon = icon
	local highlight = overlay:CreateTexture(nil, "HIGHLIGHT")
	highlight:SetAllPoints(overlay)
	if MapUtils.SetAtlasOrFallback ~= nil then
		MapUtils:SetAtlasOrFallback(highlight, "Waypoint-MapPin-Highlight")
	elseif highlight.SetAtlas ~= nil then
		highlight:SetAtlas("Waypoint-MapPin-Highlight")
	end

	overlay.Highlight = highlight
	overlay:SetScript("OnEnter", function(sel)
		if GameTooltip == nil then return end
		GameTooltip:SetOwner(sel, "ANCHOR_RIGHT", -16, -4)
		if GameTooltip_SetTitle ~= nil and MAP_PIN_SHARING ~= nil then GameTooltip_SetTitle(GameTooltip, MAP_PIN_SHARING) end
		if GameTooltip_AddNormalLine ~= nil and MAP_PIN_SHARING_TOOLTIP ~= nil then GameTooltip_AddNormalLine(GameTooltip, MAP_PIN_SHARING_TOOLTIP) end
		if GameTooltip_AddColoredLine ~= nil and MAP_PIN_REMOVE ~= nil and GREEN_FONT_COLOR ~= nil then GameTooltip_AddColoredLine(GameTooltip, MAP_PIN_REMOVE, GREEN_FONT_COLOR) end
		GameTooltip:Show()
	end)
	overlay:SetScript("OnLeave", function()
		if GameTooltip ~= nil then GameTooltip:Hide() end
	end)
	overlay:SetScript("OnMouseDown", function(sel, button)
		if button ~= "LeftButton" then return end
		if WaypointOverlay.crossZone then
			if sel.Icon ~= nil then sel.Icon:SetPoint("CENTER", 2, -2) end
		else
			local pin = WaypointOverlay.blizzPin
			if pin ~= nil and pin.Icon ~= nil then pin.Icon:SetPoint("CENTER", 2, -2) end
		end
	end)
	overlay:SetScript("OnMouseUp", function(sel, button, upInside)
		if sel.Icon ~= nil then sel.Icon:SetPoint("CENTER", 0, 0) end
		local pin = WaypointOverlay.blizzPin
		if pin ~= nil and pin.Icon ~= nil then pin.Icon:SetPoint("CENTER", 0, 0) end
		if not upInside or button ~= "LeftButton" then return end
		local provider = SmoothZoom.GetWaypointProvider()
		if IsControlKeyDown() or (provider ~= nil and provider.toggleActive == true) then
			if C_Map ~= nil and C_Map.ClearUserWaypoint ~= nil then C_Map.ClearUserWaypoint() end
			if C_SuperTrack ~= nil and C_SuperTrack.SetSuperTrackedUserWaypoint ~= nil then C_SuperTrack.SetSuperTrackedUserWaypoint(false) end
			if SOUNDKIT ~= nil and SOUNDKIT.UI_MAP_WAYPOINT_REMOVE ~= nil then PlaySound(SOUNDKIT.UI_MAP_WAYPOINT_REMOVE) end

			return
		end

		if IsModifiedClick("CHATLINK") then
			WaypointOverlay.ShareWaypoint()

			return
		end

		if C_SuperTrack ~= nil and C_SuperTrack.IsSuperTrackingUserWaypoint ~= nil and C_SuperTrack.SetSuperTrackedUserWaypoint ~= nil then
			local shouldSuperTrack = not C_SuperTrack.IsSuperTrackingUserWaypoint()
			C_SuperTrack.SetSuperTrackedUserWaypoint(shouldSuperTrack)
			if shouldSuperTrack then
				if SOUNDKIT ~= nil and SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_ON ~= nil then PlaySound(SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_ON) end
			else
				if SOUNDKIT ~= nil and SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_OFF ~= nil then PlaySound(SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_OFF) end
			end
		end
	end)
	overlay:SetScript("OnHide", function(sel)
		if sel.Icon ~= nil then sel.Icon:SetPoint("CENTER", 0, 0) end
		local pin = WaypointOverlay.blizzPin
		if pin ~= nil and pin.Icon ~= nil then pin.Icon:SetPoint("CENTER", 0, 0) end
		if GameTooltip ~= nil and GameTooltip:IsOwned(sel) then GameTooltip:Hide() end
	end)
	overlay:Hide()
	WaypointOverlay.frame = overlay

	return overlay
end

function WaypointOverlay.Sync()
	if C_Map == nil or C_Map.GetUserWaypointHyperlink == nil or frame == nil or WheelZoom.container == nil then return end
	if not frame:IsShown() or SmoothZoom.IsGamepad() or (MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()) then
		WaypointOverlay.Hide()

		return
	end

	if C_Map.HasUserWaypoint ~= nil and not C_Map.HasUserWaypoint() then
		if WaypointOverlay.blizzPin ~= nil or (WaypointOverlay.frame ~= nil and WaypointOverlay.frame:IsShown()) then WaypointOverlay.Hide() end

		return
	end

	local blizzPin = WaypointOverlay.GetBlizzardPin()
	if blizzPin ~= nil and blizzPin:IsShown() then
		if (blizzPin:GetAlpha() or 0) <= 0.05 then
			WaypointOverlay.Hide()

			return
		end

		if SmoothZoom.taintFree and SmoothZoom.view ~= nil then SmoothZoom.RescaleSingleBlizzardPin(WheelZoom.container, blizzPin, SmoothZoom.GetScale(WheelZoom.container)) end

		local overlay = WaypointOverlay.EnsureFrame(WheelZoom.container)
		if overlay == nil then return end
		if not WaypointOverlay.passthroughSet and not InCombatLockdown() and overlay.SetPassThroughButtons ~= nil then
			overlay:SetPassThroughButtons("RightButton")
			WaypointOverlay.passthroughSet = true
		end

		if WaypointOverlay.crossZone or WaypointOverlay.blizzPin ~= blizzPin then
			WaypointOverlay.crossZone = false
			WaypointOverlay.crossHost = nil
			WaypointOverlay.crossMapID = nil
			WaypointOverlay.blizzPin = blizzPin
			if overlay.Icon ~= nil then overlay.Icon:Hide() end
			overlay:SetScale(1)
			overlay:ClearAllPoints()
			overlay:SetAllPoints(blizzPin)
		end

		local level = blizzPin:GetFrameLevel() + 1
		if overlay:GetFrameLevel() ~= level then overlay:SetFrameLevel(level) end
		if not overlay:IsShown() then overlay:Show() end

		return
	end

	local container = WheelZoom.container
	local host = container.mapID
	if not MapUtils:IsOneMap() or not SmoothZoom.IsSpace(host) or C_Map.HasUserWaypoint == nil or not C_Map.HasUserWaypoint() or C_Map.GetUserWaypoint == nil then
		WaypointOverlay.Hide()

		return
	end

	if MapUtils.IsWaypointHiddenByQuestGiver ~= nil and MapUtils:IsWaypointHiddenByQuestGiver() then
		WaypointOverlay.Hide()

		return
	end

	local point = C_Map.GetUserWaypoint()
	if point == nil or point.uiMapID == nil or point.position == nil then
		WaypointOverlay.Hide()

		return
	end

	local pos = point.position
	local wx, wy = pos.x, pos.y
	if (wx == nil or wy == nil) and pos.GetXY ~= nil then wx, wy = pos:GetXY() end
	if wx == nil or wy == nil then
		WaypointOverlay.Hide()

		return
	end
	local hx, hy = SmoothZoom.ProjectToHost(host, point.uiMapID, wx, wy)
	local canvas = container.Child
	local scale = SmoothZoom.GetScale(container)
	local canvasW, canvasH = canvas and canvas:GetWidth(), canvas and canvas:GetHeight()
	if hx == nil or hy == nil or scale == nil or scale <= 0 or canvasW == nil or canvasW <= 0 or canvasH == nil or canvasH <= 0 then
		WaypointOverlay.Hide()

		return
	end

	local overlay = WaypointOverlay.EnsureFrame(container)
	if overlay == nil then return end
	if not WaypointOverlay.passthroughSet and not InCombatLockdown() and overlay.SetPassThroughButtons ~= nil then
		overlay:SetPassThroughButtons("RightButton")
		WaypointOverlay.passthroughSet = true
	end

	local tracked = C_SuperTrack ~= nil and C_SuperTrack.IsSuperTrackingUserWaypoint ~= nil and C_SuperTrack.IsSuperTrackingUserWaypoint() == true
	local globalPinScale = frame.GetGlobalPinScale and frame:GetGlobalPinScale() or 1
	local pinScale = (1 / scale) * globalPinScale
	if pinScale <= 0 then
		WaypointOverlay.Hide()

		return
	end

	if (not WaypointOverlay.crossZone or WaypointOverlay.crossTracked ~= tracked) and overlay.Icon ~= nil then
		local atlas = tracked and "Waypoint-MapPin-Tracked" or "Waypoint-MapPin-Untracked"
		if MapUtils.SetAtlasOrFallback ~= nil then
			MapUtils:SetAtlasOrFallback(overlay.Icon, atlas)
		elseif overlay.Icon.SetAtlas ~= nil then
			overlay.Icon:SetAtlas(atlas)
		end

		overlay.Icon:Show()
	end

	if not WaypointOverlay.crossZone or WaypointOverlay.crossHost ~= host or WaypointOverlay.crossMapID ~= point.uiMapID or WaypointOverlay.crossX ~= hx or WaypointOverlay.crossY ~= hy or WaypointOverlay.crossScale ~= pinScale or WaypointOverlay.crossW ~= canvasW or WaypointOverlay.crossH ~= canvasH then
		WaypointOverlay.blizzPin = nil
		WaypointOverlay.crossZone = true
		WaypointOverlay.crossHost = host
		WaypointOverlay.crossMapID = point.uiMapID
		WaypointOverlay.crossX = hx
		WaypointOverlay.crossY = hy
		WaypointOverlay.crossScale = pinScale
		WaypointOverlay.crossW = canvasW
		WaypointOverlay.crossH = canvasH
		overlay:SetSize(30, 30)
		overlay:SetScale(pinScale)
		overlay:ClearAllPoints()
		overlay:SetPoint("CENTER", canvas, "TOPLEFT", (canvasW * hx) / pinScale, -(canvasH * hy) / pinScale)
	end

	WaypointOverlay.crossTracked = tracked
	local level = canvas:GetFrameLevel() + 2500
	if overlay:GetFrameLevel() ~= level then overlay:SetFrameLevel(level) end
	if not overlay:IsShown() then overlay:Show() end
end

function WaypointOverlay.Install()
	if WaypointOverlay.installed or C_Map == nil or C_Map.GetUserWaypointHyperlink == nil or frame == nil or WheelZoom.container == nil then return end
	WaypointOverlay.installed = true
	local events = CreateFrame("Frame")
	pcall(events.RegisterEvent, events, "USER_WAYPOINT_UPDATED")
	pcall(events.RegisterEvent, events, "SUPER_TRACKING_CHANGED")
	pcall(events.RegisterEvent, events, "PLAYER_REGEN_ENABLED")
	pcall(events.RegisterEvent, events, "INPUT_INTERFACE_STYLE_CHANGED")
	events:SetScript("OnEvent", function() WaypointOverlay.Sync() end)
	WaypointOverlay.events = events
	if frame.OnMapChanged ~= nil then hooksecurefunc(frame, "OnMapChanged", WaypointOverlay.Sync) end
end

function SmoothZoom.ProjectToHost(host, sourceMapID, x, y)
	if host == nil or sourceMapID == nil or x == nil or y == nil then return nil end
	if not SmoothZoom.IsSpace(host) then return nil end
	local space = MapUtils:GetZoneDetailSpace(host)
	if space == nil then return nil end
	if SmoothZoom.IsSpace(sourceMapID) and MapUtils:GetZoneDetailSpace(sourceMapID) ~= space then return nil end
	local hostLeft, hostRight, hostTop, hostBottom = MapUtils:GetZoneDetailSpaceRect(host)
	if hostLeft == nil or hostRight <= hostLeft or hostBottom <= hostTop then return nil end
	local sl, sr, st, sb = SmoothZoom.RectOn(sourceMapID, space)
	if sl == nil or sr <= sl or sb <= st then return nil end
	local u = sl + x * (sr - sl)
	local v = st + y * (sb - st)

	return hostLeft + u * (hostRight - hostLeft), hostTop + v * (hostBottom - hostTop)
end

function SmoothZoom.ResolveWaypointTarget(container, cx, cy)
	if container == nil or container.mapID == nil or cx == nil or cy == nil then return nil end
	if C_Map == nil or C_Map.CanSetUserWaypointOnMap == nil or UiMapPoint == nil or UiMapPoint.CreateFromCoordinates == nil then return nil end
	local host = container.mapID
	local insideHost = cx >= 0 and cx <= 1 and cy >= 0 and cy <= 1
	if insideHost and C_Map.CanSetUserWaypointOnMap(host) then return host, cx, cy, false end
	if not MapUtils:IsOneMap() or not SmoothZoom.IsSpace(host) then return nil end
	local hostLeft, hostRight, hostTop, hostBottom = MapUtils:GetZoneDetailSpaceRect(host)
	if hostLeft == nil or hostRight <= hostLeft or hostBottom <= hostTop then return nil end
	local space = MapUtils:GetZoneDetailSpace(host)
	if space == nil then return nil end
	local u = (cx - hostLeft) / (hostRight - hostLeft)
	local v = (cy - hostTop) / (hostBottom - hostTop)
	if u < 0 or u > 1 or v < 0 or v > 1 then return nil end
	local function ProjectCandidate(targetID)
		if targetID == nil or not C_Map.CanSetUserWaypointOnMap(targetID) then return nil end
		local tl, tr, tt, tb = SmoothZoom.RectOn(targetID, space)
		if tl == nil or tr <= tl or tb <= tt then return nil end
		local tx = (u - tl) / (tr - tl)
		local ty = (v - tt) / (tb - tt)
		if tx < 0 or tx > 1 or ty < 0 or ty > 1 then return nil end

		return targetID, tx, ty, targetID ~= host or not insideHost
	end

	local cityAt = MapUtils.GetZoneDetailCityAt ~= nil and MapUtils:GetZoneDetailCityAt(space, u, v) or nil
	if cityAt ~= nil then
		local m, x, y, cross = ProjectCandidate(cityAt)
		if m ~= nil then return m, x, y, cross end
	end

	local continent, zone = SmoothZoom.ContinentAt(space, u, v, MapUtils:GetZoneDetailContinent(host))
	if zone ~= nil then
		local m, x, y, cross = ProjectCandidate(zone.mapID)
		if m ~= nil then return m, x, y, cross end
		local around = MapUtils.GetZoneDetailCityZone ~= nil and MapUtils:GetZoneDetailCityZone(zone.mapID) or nil
		if around ~= nil then
			m, x, y, cross = ProjectCandidate(around)
			if m ~= nil then return m, x, y, cross end
		end
	end

	if continent ~= nil and C_Map.GetMapChildrenInfo ~= nil and Enum ~= nil and Enum.UIMapType ~= nil then
		local children = C_Map.GetMapChildrenInfo(continent, Enum.UIMapType.Zone)
		local bestID, bestX, bestY, bestArea
		for _, child in ipairs(children or {}) do
			local m, x, y = ProjectCandidate(child.mapID)
			if m ~= nil then
				local tl, tr, tt, tb = SmoothZoom.RectOn(m, space)
				local area = (tr - tl) * (tb - tt)
				if bestArea == nil or area < bestArea then bestID, bestX, bestY, bestArea = m, x, y, area end
			end
		end

		if bestID ~= nil then return bestID, bestX, bestY, bestID ~= host or not insideHost end
	end

	if continent ~= nil then
		local m, x, y, cross = ProjectCandidate(continent)
		if m ~= nil then return m, x, y, cross end
	end

	return nil
end

function SmoothZoom.PlaceWaypoint(mapID, x, y, playSound)
	if mapID == nil or x == nil or y == nil or C_Map == nil or C_Map.SetUserWaypoint == nil or UiMapPoint == nil or UiMapPoint.CreateFromCoordinates == nil then return false end
	local ok, wasSet = pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(mapID, x, y))
	if not ok or wasSet == false then return false end
	if C_SuperTrack ~= nil and C_SuperTrack.SetSuperTrackedUserWaypoint ~= nil then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
	if playSound and SOUNDKIT ~= nil and SOUNDKIT.UI_MAP_WAYPOINT_CONTROL_CLICK ~= nil then PlaySound(SOUNDKIT.UI_MAP_WAYPOINT_CONTROL_CLICK) end
	WaypointOverlay.Sync()

	return true
end

function SmoothZoom.OnUpdate(container, elapsed)
	local taintFree = SmoothZoom.taintFree
	if C_InputInterfaceStyle ~= nil and SmoothZoom.IsGamepad() then
		if taintFree then SmoothZoom.SyncCatcher(container) end
		WaypointOverlay.Hide()

		return
	end

	if not MapUtils.combatPinsInstalled then MapUtils:InstallCombatPins() end
	if not taintFree and not SmoothZoom.clickHandlerInstalled then SmoothZoom.InstallClickHandler() end
	if taintFree then
		SmoothZoom.SyncCatcher(container, true)
		if SmoothZoom.view ~= nil then SmoothZoom.EnforceView(container) end
	end

	local panning
	if taintFree then
		panning = SmoothZoom.StepDrag(container)
	else
		panning = SmoothZoom.StepMinDrag(container) or (container.IsPanning ~= nil and container:IsPanning()) or (container.mouseButtonInfo ~= nil and container.mouseButtonInfo.LeftButton ~= nil and container.mouseButtonInfo.LeftButton.down == true and container.CanPan ~= nil and container:CanPan())
	end

	local finishedDrag = not panning and SmoothZoom.dragMapID ~= nil and SmoothZoom.dragMapID == container.mapID
	if panning then
		SmoothZoom.dragMapID = container.mapID
		SmoothZoom.userMoved = true
		WheelZoom.userChangedView = true
		SmoothZoom.zoomingOut = false
	else
		SmoothZoom.dragMapID = nil
	end

	if not taintFree then
		local oneMap = MapUtils:IsOneMap()
		if oneMap then
			if container.mouseWheelZoomMode ~= MAP_CANVAS_MOUSE_WHEEL_ZOOM_BEHAVIOR_NONE then SmoothZoom.SyncWheelMode(container) end
		elseif SmoothZoom.blizzardWheelMode ~= nil then
			SmoothZoom.SyncWheelMode(container)
		end

		if oneMap and container.mapID ~= nil and container.CanPan ~= nil and container:CanPan() then
			local cache = SmoothZoom.extents
			local scale = container:GetCanvasScale()
			if cache.mapID ~= container.mapID or cache.scale ~= scale or GetTime() - cache.time >= SmoothZoom.extentsInterval then SmoothZoom.WidenExtents(container) end
		end
	end

	if SmoothZoom.center ~= nil then
		if panning or SmoothZoom.anim ~= nil then
			SmoothZoom.center = nil
		else
			SmoothZoom.UpdateQuestBlobs(container, elapsed, true)
			SmoothZoom.StepCenter(container, elapsed)
			WaypointOverlay.Sync()

			return
		end
	end

	if SmoothZoom.anim ~= nil then
		SmoothZoom.UpdateQuestBlobs(container, elapsed, true)
		SmoothZoom.Step(container, elapsed)
		WaypointOverlay.Sync()

		return
	end

	if panning or finishedDrag then WaypointOverlay.Sync() end

	SmoothZoom.UpdateQuestBlobs(container, elapsed, false)
	if SmoothZoom.blizzScalePending then
		SmoothZoom.blizzScalePending = nil
		SmoothZoom.lastBlizzScaleTime = GetTime()
		SmoothZoom.BlizzardOnCanvasScaleChanged(container)
	end

	if taintFree and (MapUtils:IsOneMap() or SmoothZoom.view ~= nil) then
		local now = GetTime()
		if now - (SmoothZoom.lastPinRescale or 0) >= 0.5 then
			SmoothZoom.lastPinRescale = now
			SmoothZoom.SyncQuestiePatrols(container, false)
			SmoothZoom.RescaleBlizzardPins(container, SmoothZoom.GetScale(container))
		end
	end

	if finishedDrag or SmoothZoom.userMoved or SmoothZoom.pickMapID ~= container.mapID then SmoothZoom.CheckPick(container, finishedDrag) end
	if SmoothZoom.onFollowUpdate ~= nil and MapUtils.GetFollowUnit ~= nil and MapUtils:GetFollowUnit() ~= nil then SmoothZoom.onFollowUpdate(container) end
end

function SmoothZoom.CursorOffset(container)
	local width, height = container.Child:GetSize()
	local left, bottom, viewWidth, viewHeight = container:GetRect()
	local effective = container:GetEffectiveScale()
	if width == nil or width <= 0 or height == nil or height <= 0 or left == nil or effective == nil or effective <= 0 then return nil end
	local cursorX, cursorY = GetCursorPosition()
	cursorX, cursorY = cursorX / effective, cursorY / effective

	return (cursorX - (left + viewWidth / 2)) / width, ((bottom + viewHeight / 2) - cursorY) / height
end

function SmoothZoom.CursorAnchor(container)
	local scale = SmoothZoom.GetScale(container)
	local scrollX, scrollY = SmoothZoom.GetScroll(container)
	if scrollX == nil or scrollY == nil or scale == nil or scale <= 0 then return nil end
	local playerX, playerY = MapUtils:GetFollowZoomAnchor(container)
	if playerX ~= nil then return playerX, playerY, scale, scrollX, scrollY end
	local offsetX, offsetY = SmoothZoom.CursorOffset(container)
	if offsetX == nil then return nil end

	return scrollX + offsetX / scale, scrollY + offsetY / scale, scale, scrollX, scrollY
end

function SmoothZoom.LeaveCity(container, delta, base)
	if delta >= 0 or not MapUtils:IsOneMap() or InCombatLockdown() or MapUtils.GetZoneDetailCityZone == nil then return false end
	local zone = MapUtils:GetZoneDetailCityZone(container.mapID)
	if zone == nil then return false end
	if base * SmoothZoom.factor ^ delta >= SmoothZoom.GetCityLeaveScale(container) * 1.001 then return false end
	SmoothZoom.anim = nil

	return SmoothZoom.Switch(container, zone)
end

function MapUtils:GetOneMapZoomPercent()
	local container = WheelZoom.container
	if container == nil or not MapUtils:IsOneMap() or not SmoothZoom.IsSpace(container.mapID) then return nil end
	local left, right = MapUtils:GetZoneDetailSpaceRect(container.mapID)
	local width, view = container.Child:GetWidth(), container:GetWidth()
	if left == nil or right <= left or width == nil or width <= 0 or view == nil or view <= 0 then return nil end
	local share = SmoothZoom.GetScale(container) * width * (right - left) / view

	return Clamp(math.log(math.max(share, 1)) / math.log(SmoothZoom.pinZoomRange), 0, 1)
end

function MapUtils:GetZoomDebugText(container)
	container = container or WheelZoom.container or (WorldMapFrame and WorldMapFrame.ScrollContainer)
	if container == nil then return nil end
	local scale = SmoothZoom.GetScale(container)
	if scale == nil or scale <= 0 then return nil end
	local minScale = SmoothZoom.HasZoomLevels(container) and SmoothZoom.GetMinScale(container) or SmoothZoom.GetFitScale(container)
	local zoom = minScale ~= nil and minScale > 0 and (scale / minScale) or 1
	local text = format("Zoom: %.2fx (scale %.3f)", zoom, scale)
	local host = container.mapID
	if not MapUtils:IsOneMap() or not SmoothZoom.IsSpace(host) then return text end
	local left, right, top, bottom = MapUtils:GetZoneDetailSpaceRect(host)
	local x, y = SmoothZoom.GetScroll(container)
	local width, height = container.Child:GetSize()
	if left == nil or x == nil or y == nil or width == nil or width <= 0 or height == nil or height <= 0 then return text end
	local spaceWidth, spaceHeight = right - left, bottom - top
	local u, v = (x - left) / spaceWidth, (y - top) / spaceHeight
	local viewWidth = container:GetWidth() / (scale * width) / spaceWidth
	local viewHeight = container:GetHeight() / (scale * height) / spaceHeight
	local space = MapUtils:GetZoneDetailSpace(host)
	local continent, zone = SmoothZoom.ContinentAt(space, u, v, MapUtils:GetZoneDetailContinent(host))
	local function AreaRatio(id)
		if id == nil then return nil end
		local l, r, t, b = SmoothZoom.RectOn(id, space)
		if l == nil or r <= l or b <= t then return nil end

		return (viewWidth / (r - l)) * (viewHeight / (b - t))
	end

	local cRatio = AreaRatio(continent)
	local zRatio = AreaRatio(zone and zone.mapID)
	if cRatio ~= nil or zRatio ~= nil then
		text = text .. format(" | Area C:%s Z:%s", cRatio and format("%.2f", cRatio) or "-", zRatio and format("%.2f", zRatio) or "-")
	end

	return text
end

function MapUtils:IsSmoothZooming()
	return SmoothZoom.anim ~= nil or SmoothZoom.center ~= nil
end

function SmoothZoom.OnMouseWheel(container, delta)
	if SmoothZoom.IsGamepad() then return end
	if MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown() then return end
	WheelZoom.userChangedView = true
	if not MapUtils:IsOneMap() or not SmoothZoom.HasZoomLevels(container) or container.mapID == nil then return end
	if WheelZoom.installed and (not IsEnabled("WORLDMAPZOOM") or WheelZoom.foreignTime == GetTime()) then return end
	SmoothZoom.userMoved = true
	SmoothZoom.zoomingOut = delta < 0
	if not SmoothZoom.IsTaintFree() then
		local currentX, currentY = container:GetCurrentScrollX(), container:GetCurrentScrollY()
		if currentX ~= nil and currentY ~= nil then
			container.targetScale = container:GetCanvasScale()
			container.zoomTarget = container.targetScale
			container.targetScrollX, container.targetScrollY = currentX, currentY
		end
	end

	local anim = SmoothZoom.anim
	if anim ~= nil and anim.mapID ~= container.mapID then anim = nil end
	local base = anim and anim.target or SmoothZoom.GetScale(container)
	local before = SmoothZoom.GetScale(container)
	if SmoothZoom.LeaveCity(container, delta, base) then base = base * SmoothZoom.GetScale(container) / before end
	local cursorX, cursorY, scale, scrollX, scrollY = SmoothZoom.CursorAnchor(container)
	if cursorX == nil then return end
	local minScale, maxScale = SmoothZoom.GetMinScale(container), SmoothZoom.GetMaxScale(container, cursorX, cursorY)
	if minScale == nil or maxScale == nil or base == nil or base <= 0 then return end
	local city = MapUtils:GetZoneDetailCityZone(container.mapID) ~= nil
	if delta > 0 then maxScale = math.max(maxScale, base) end
	if delta < 0 or city then minScale = math.min(minScale, base) end
	local target = Clamp(base * SmoothZoom.factor ^ delta, minScale, maxScale)
	if target <= 0 then return end
	WheelZoom.pending = nil
	if not SmoothZoom.IsTaintFree() then
		container.targetScale = scale
		container.zoomTarget = scale
		container.targetScrollX, container.targetScrollY = scrollX, scrollY
	end

	SmoothZoom.anim = {
		["mapID"] = container.mapID,
		["target"] = target,
		["preserveCityScale"] = city,
		["anchorX"] = cursorX,
		["anchorY"] = cursorY,
		["offsetX"] = (cursorX - scrollX) * scale,
		["offsetY"] = (cursorY - scrollY) * scale,
		["scale"] = scale,
	}
end

function MapUtils:ForwardWorldMapWheel(delta)
	local container = WheelZoom.container
	if container == nil then return end
	if MapUtils:IsOneMap() then
		MapLevelZoom.OnMouseWheel(container, delta)
		SmoothZoom.OnMouseWheel(container, delta)
	else
		WheelZoom.OnMouseWheel(container, delta)
	end
end

function MapUtils:SetWorldMapID(mapID, map)
	map = map or WorldMapFrame
	if map == nil or mapID == nil then return end
	if SmoothZoom.onUserMapSwitch ~= nil and not WheelZoom.own then SmoothZoom.onUserMapSwitch() end
	SmoothZoom.ownMapSwitch = true
	SmoothZoom.BlizzardSetMapID(map, mapID)
	SmoothZoom.ownMapSwitch = false
end

local CombatPins = {
	waiting = setmetatable({}, {
		__mode = "k"
	}),
	seen = setmetatable({}, {
		__mode = "k"
	}),
}

function CombatPins.IsGamepad()
	return InputUtil ~= nil and InputUtil.IsGamepadUIEnabled ~= nil and InputUtil.IsGamepadUIEnabled() == true
end

function CombatPins.Wait(pin, key, ...)
	local entry = CombatPins.waiting[pin] or {}
	CombatPins.waiting[pin] = entry
	entry[key] = {
		["n"] = select("#", ...),
		...
	}
end

function CombatPins.Done(pin, key)
	local entry = CombatPins.waiting[pin]
	if entry == nil then return end
	entry[key] = nil
	if entry.passthrough == nil and entry.propagation == nil then CombatPins.waiting[pin] = nil end
end

function CombatPins.Passthrough(pin, ...)
	if InCombatLockdown() then return CombatPins.Wait(pin, "passthrough", ...) end
	CombatPins.Done(pin, "passthrough")

	return CombatPins.passthrough(pin, ...)
end

function CombatPins.Propagation(pin, ...)
	if InCombatLockdown() then return CombatPins.Wait(pin, "propagation", ...) end
	CombatPins.Done(pin, "propagation")

	return CombatPins.propagation(pin, ...)
end

function CombatPins.Point(value)
	if type(value) ~= "table" then return end
	local ok, method = pcall(rawget, value, "CheckMouseButtonPassthrough")
	if ok and method == CombatPins.passthrough then value.CheckMouseButtonPassthrough = CombatPins.Passthrough end
	if CombatPins.propagation ~= nil then
		ok, method = pcall(rawget, value, "UpdateMousePropagation")
		if ok and method == CombatPins.propagation then value.UpdateMousePropagation = CombatPins.Propagation end
	end
end

function CombatPins.PointPool(pool)
	if CombatPins.IsGamepad() then return end
	for _, enumerate in ipairs({"EnumerateActive", "EnumerateInactive"}) do
		if type(pool[enumerate]) == "function" then
			local ok, iterator, state, start = pcall(pool[enumerate], pool)
			if ok and iterator then
				for pin in iterator, state, start do
					CombatPins.Point(pin)
				end
			end
		end
	end
end

function CombatPins.ScanPools(force)
	if CombatPins.IsGamepad() then return end
	local now = GetTime()
	if not force and CombatPins.lastScan ~= nil and now - CombatPins.lastScan < 0.25 then return end
	CombatPins.lastScan = now
	for _, pool in pairs(frame.pinPools or {}) do
		if not CombatPins.seen[pool] then
			CombatPins.seen[pool] = true
			CombatPins.PointPool(pool)
		end
	end
end

function CombatPins.Sweep()
	CombatPins.sweepSoon = false
	if CombatPins.IsGamepad() then return end
	CombatPins.Point(MapCanvasPinMixin)
	CombatPins.Point(SuperTrackablePinMixin)
	CombatPins.Point(_G.WaypointLocationPinMixin)
	local queue = {}
	for _, value in pairs(_G) do
		if type(value) == "table" then queue[#queue + 1] = value end
	end

	for _, pool in pairs(frame.pinPools or {}) do
		CombatPins.PointPool(pool)
	end

	CombatPins.queue, CombatPins.queueIndex = queue, 1
	C_Timer.After(0, CombatPins.Step)
end

function CombatPins.Step()
	local queue = CombatPins.queue
	if queue == nil then return end
	local first = CombatPins.queueIndex or 1
	local total = #queue
	local start = debugprofilestop()
	local index = first
	while index <= total do
		local batchEnd = math.min(total, index + 127)
		for i = index, batchEnd do
			local value = queue[i]
			CombatPins.Point(value)
		end

		index = batchEnd + 1
		if debugprofilestop() - start >= 1.5 then break end
	end

	if index > total then
		CombatPins.queue, CombatPins.queueIndex = nil, nil

		return
	end

	CombatPins.queueIndex = index
	C_Timer.After(0, CombatPins.Step)
end

function CombatPins.Flush()
	if InCombatLockdown() then return end
	for pin, entry in pairs(CombatPins.waiting) do
		CombatPins.waiting[pin] = nil
		if (pin.IsForbidden == nil or not pin:IsForbidden()) and (pin.GetMap == nil or pin:GetMap() ~= nil) then
			if entry.passthrough then pcall(CombatPins.passthrough, pin, unpack(entry.passthrough, 1, entry.passthrough.n)) end
			if entry.propagation then pcall(CombatPins.propagation, pin, unpack(entry.propagation, 1, entry.propagation.n)) end
		end
	end
end

function MapUtils:InstallCombatPins()
	if CombatPins.installed or frame == nil or SmoothZoom.taintFree or CombatPins.IsGamepad() then return end
	CombatPins.passthrough = MapCanvasPinMixin and MapCanvasPinMixin.CheckMouseButtonPassthrough
	if type(CombatPins.passthrough) ~= "function" then return end
	local propagation = SuperTrackablePinMixin and SuperTrackablePinMixin.UpdateMousePropagation
	CombatPins.propagation = type(propagation) == "function" and propagation or nil
	CombatPins.installed = true
	MapUtils.combatPinsInstalled = true
	CombatPins.Sweep()
	CombatPins.ScanPools(true)
	frame:HookScript("OnShow", function()
		CombatPins.lastScan = GetTime()
		for _, pool in pairs(frame.pinPools or {}) do
			CombatPins.PointPool(pool)
		end
	end)
	if frame.ScrollContainer ~= nil and frame.ScrollContainer.MarkCanvasDirty ~= nil then
		local scan = MapUtils.Profile("mapframe CombatPins ScanPools", function() CombatPins.ScanPools(false) end)
		hooksecurefunc(frame.ScrollContainer, "MarkCanvasDirty", function()
			if CombatPins.lastScan == nil or GetTime() - CombatPins.lastScan >= 0.25 then scan() end
		end)
	end
	CombatPins.events = CreateFrame("Frame")
	CombatPins.events:RegisterEvent("ADDON_LOADED")
	CombatPins.events:RegisterEvent("PLAYER_REGEN_ENABLED")
	CombatPins.events:SetScript(
		"OnEvent",
		function(_, event)
			if event == "PLAYER_REGEN_ENABLED" then
				CombatPins.Flush()
			elseif not CombatPins.sweepSoon then
				CombatPins.sweepSoon = true
				C_Timer.After(0, CombatPins.Sweep)
			end
		end
	)
end

function SmoothZoom.ScaledCursorPosition(container)
	local x, y = GetCursorPosition()
	local effective = container:GetEffectiveScale()
	if effective == nil or effective <= 0 then return x, y end

	return x / effective, y / effective
end

function SmoothZoom.CanvasCursor(container)
	local child = container and container.Child
	local scale = SmoothZoom.GetScale(container)
	local left, top = child and child:GetLeft(), child and child:GetTop()
	local width, height = child and child:GetWidth(), child and child:GetHeight()
	if scale == nil or scale <= 0 or left == nil or top == nil or width == nil or width <= 0 or height == nil or height <= 0 then return nil end
	local x, y = SmoothZoom.ScaledCursorPosition(container)

	return (x / scale - left) / width, (top - y / scale) / height
end

function MapUtils:GetOneMapCursor()
	return SmoothZoom.CanvasCursor(WorldMapFrame and WorldMapFrame.ScrollContainer)
end

function SmoothZoom.InstallCursorFix()
	local container = WheelZoom.container
	if container == nil or type(container.GetCursorPosition) ~= "function" or MapUtils:IsForever() then return end
	container.GetCursorPosition = SmoothZoom.ScaledCursorPosition
end

function SmoothZoom.FindQuestiePatrolAtCursor(container, scale)
	local qWaypoints = SmoothZoom.questieWaypoints
	local qGeom = SmoothZoom.questieWaypointGeometry
	local qHover = SmoothZoom.questieWaypointHover
	if container == nil or container.mapID == nil or container.Child == nil or scale == nil or scale <= 0 then return nil end
	if qWaypoints == nil or type(qWaypoints.paths) ~= "table" or type(qWaypoints.WorldMapAlpha) ~= "function" then return nil end
	if qGeom == nil or type(qGeom.Nearest) ~= "function" or type(qGeom.Bounds) ~= "function" then return nil end
	if qHover == nil or type(qHover.Radius) ~= "function" then return nil end
	local nx, ny = SmoothZoom.CanvasCursor(container)
	if nx == nil or ny == nil or nx < 0 or nx > 1 or ny < 0 or ny > 1 then return nil end
	local childW, childH = container.Child:GetSize()
	if type(childW) ~= "number" or type(childH) ~= "number" or childW <= 0 or childH <= 0 then return nil end
	local mapID = container.mapID
	local routes = {}
	for path in pairs(qWaypoints.paths) do
		if type(path) == "table" and path.uiMapId == mapID and type(path.points) == "table" then
			local okA, alpha = pcall(qWaypoints.WorldMapAlpha, path)
			if okA and alpha then
				local okH, hl = pcall(qWaypoints.IsHighlighted, path)
				local rank = (type(alpha) == "number" and alpha or 1) + ((okH and hl) and 2 or 0)
				local routeKey = path.route or path
				local best = routes[routeKey]
				if best == nil or rank > best.rank then routes[routeKey] = {["path"] = path, ["rank"] = rank} end
			end
		end
	end

	local cache = SmoothZoom.questiePathCache
	if cache == nil then
		cache = setmetatable({}, {["__mode"] = "k"})
		SmoothZoom.questiePathCache = cache
	end

	local targets = {}
	for _, shown in pairs(routes) do
		local path = shown.path
		local entry = cache[path]
		if entry == nil or entry.w ~= childW or entry.h ~= childH or entry.count ~= #path.points then
			local pts = {}
			for i = 1, #path.points do
				local pt = path.points[i]
				pts[i] = {["x"] = pt.x * childW / 100, ["y"] = pt.y * childH / 100}
			end

			local okB, bounds = pcall(qGeom.Bounds, pts)
			if okB and bounds ~= nil then
				entry = {["path"] = path, ["points"] = pts, ["bounds"] = bounds, ["w"] = childW, ["h"] = childH, ["count"] = #path.points}
				cache[path] = entry
			else
				entry = nil
			end
		end

		if entry ~= nil then targets[#targets + 1] = entry end
	end

	if #targets == 0 then return nil end
	local okR, radius = pcall(qHover.Radius)
	if not okR or type(radius) ~= "number" or radius <= 0 then return nil end
	local okN, nearest = pcall(qGeom.Nearest, targets, nx * childW, ny * childH, radius / scale)
	if not okN or type(nearest) ~= "table" then return nil end

	return nearest.path
end

function SmoothZoom.SyncQuestiePatrols(container, force)
	if not SmoothZoom.taintFree or container == nil or container.Child == nil then return end
	local renderer = SmoothZoom.questieWaypointRenderer
	if renderer == nil or type(renderer.RedrawAll) ~= "function" then return end
	local questie = _G.Questie
	local profile = type(questie) == "table" and type(questie.db) == "table" and questie.db.profile or nil
	if type(profile) ~= "table" or type(profile.waypointWidth) ~= "number" or profile.waypointWidth <= 0 then return end
	local scale = SmoothZoom.GetScale(container)
	if type(scale) ~= "number" or scale <= 0 then return end
	SmoothZoom.ScanExternalChildren(container.Child)
	local views = SmoothZoom.questiePatrolViews
	if views == nil or #views == 0 then return end
	local targetThickness = profile.waypointWidth / scale
	local targetRadius
	if profile.waypointDebugHover and SmoothZoom.questieWaypointHover ~= nil and type(SmoothZoom.questieWaypointHover.Radius) == "function" then
		local ok, r = pcall(SmoothZoom.questieWaypointHover.Radius)
		if ok and type(r) == "number" then targetRadius = r / scale end
	end

	local animating = SmoothZoom.anim ~= nil or SmoothZoom.center ~= nil
	local driftThreshold = (animating and not force) and 0.15 or 0.002
	local needRedraw = false
	for i = 1, #views do
		local view = views[i]
		if view:IsShown() and type(view.waypointThickness) == "number" and view.waypointThickness > 0 and math.abs(view.waypointThickness / targetThickness - 1) > driftThreshold then
			view.waypointThickness = targetThickness
			if targetRadius ~= nil and view.waypointRadius ~= nil then view.waypointRadius = targetRadius end
			needRedraw = true
		end
	end

	if needRedraw then pcall(renderer.RedrawAll) end
end

function SmoothZoom.HandleQuestieHoverSet(origSetHover, on, path, icon)
	if on ~= "map" or SmoothZoom.settingQuestieHover or not SmoothZoom.taintFree or SmoothZoom.catcher == nil or not SmoothZoom.catcher:IsShown() then
		return origSetHover(on, path, icon)
	end

	local container = WheelZoom.container
	local view = SmoothZoom.GetActiveView(container)
	local blizzScale = container ~= nil and SmoothZoom.GetBlizzardCanvasScale(container) or nil
	if view == nil or blizzScale == nil or math.abs(view.scale - blizzScale) <= 0.005 then
		return origSetHover(on, path, icon)
	end

	local foci = GetMouseFoci and GetMouseFoci()
	local top = foci and foci[1] or (GetMouseFocus and GetMouseFocus())
	if top ~= SmoothZoom.catcher and top ~= container then
		return origSetHover(on, path, icon)
	end

	local realPath = SmoothZoom.FindQuestiePatrolAtCursor(container, view.scale)
	SmoothZoom.settingQuestieHover = true
	local ok, err = pcall(origSetHover, on, realPath, realPath and realPath.owner or nil)
	SmoothZoom.settingQuestieHover = nil
	if not ok then error(err, 0) end
end

function SmoothZoom.InstallQuestiePatrolCompat()
	if not SmoothZoom.taintFree or SmoothZoom.questiePatrolCompatInstalled then return end
	local loader = _G.QuestieLoader
	if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then return end
	local okC, qCompat = pcall(loader.ImportModule, loader, "QuestieCompat")
	local okW, qWaypoints = pcall(loader.ImportModule, loader, "QuestieWaypoints")
	local okR, qRenderer = pcall(loader.ImportModule, loader, "WaypointRenderer")
	local okG, qGeom = pcall(loader.ImportModule, loader, "WaypointGeometry")
	local okH, qHover = pcall(loader.ImportModule, loader, "WaypointHover")
	if not (okC or okR or okH) then return end
	SmoothZoom.questiePatrolCompatInstalled = true
	if okW and type(qWaypoints) == "table" then SmoothZoom.questieWaypoints = qWaypoints end
	if okR and type(qRenderer) == "table" then SmoothZoom.questieWaypointRenderer = qRenderer end
	if okG and type(qGeom) == "table" then SmoothZoom.questieWaypointGeometry = qGeom end
	if okH and type(qHover) == "table" then SmoothZoom.questieWaypointHover = qHover end
	if okC and type(qCompat) == "table" and type(qCompat.GetMouseFocus) == "function" then
		local origGetMouseFocus = qCompat.GetMouseFocus
		qCompat.GetMouseFocus = function(...)
			local focus = origGetMouseFocus(...)
			if focus ~= nil and focus == SmoothZoom.catcher and WheelZoom.container ~= nil then return WheelZoom.container end

			return focus
		end
	end

	if okH and type(qHover) == "table" and type(qHover.Set) == "function" then
		local origSetHover = qHover.Set
		qHover.Set = function(on, path, icon) return SmoothZoom.HandleQuestieHoverSet(origSetHover, on, path, icon) end
	end
end

function SmoothZoom.InstallSpokenPlacesDragGuard()
	local places = _G.SpokenPlaces
	local container = WheelZoom.container
	if container == nil or places == nil or type(places.AreaAt) ~= "function" then return end

	local startX, startY, dragged
	local function CheckDrag()
		local x, y = GetCursorPosition()
		local scale = container:GetEffectiveScale()
		local dx, dy = x - startX, y - startY
		dragged = dragged or dx * dx + dy * dy > 20 * scale * scale
		return dragged
	end

	container:HookScript("OnMouseDown", function(_, button)
		if button ~= "LeftButton" then return end
		startX, startY = GetCursorPosition()
		dragged = false
	end)
	container:HookScript("OnUpdate", function()
		if startX == nil then return end
		if IsMouseButtonDown("LeftButton") then
			CheckDrag()
		else
			startX = nil
		end
	end)
	container:HookScript("OnHide", function() startX = nil end)

	local areaAt = places.AreaAt
	places.AreaAt = function(self, ...)
		if SmoothZoom.drag ~= nil and SmoothZoom.drag.dragged then return nil end
		if startX ~= nil and not IsMouseButtonDown("LeftButton") and CheckDrag() then return nil end

		return areaAt(self, ...)
	end
end

function MapUtils:IsWorldMapCatcher(obj)
	return obj ~= nil and obj == SmoothZoom.catcher
end

function MapUtils:GetUnitMapPosition(unit)
	if C_Map == nil or C_Map.GetBestMapForUnit == nil or C_Map.GetPlayerMapPosition == nil then return nil end
	local mapID = C_Map.GetBestMapForUnit(unit)
	if mapID == nil or MapUtils:IsSecret(mapID) then return nil end
	local pos = C_Map.GetPlayerMapPosition(mapID, unit)
	if pos == nil then return nil end
	local x, y = pos:GetXY()
	if x == nil or y == nil or MapUtils:IsSecret(x) or MapUtils:IsSecret(y) or (x == 0 and y == 0) then return nil end

	return mapID, x, y
end

function MapUtils:CenterWorldMapOnUnit(unit, follow)
	local container = WheelZoom.container
	if frame == nil or container == nil or IsLocked() then return false end
	MapUtils:InstallCombatPins()
	if follow and (SmoothZoom.anim ~= nil or SmoothZoom.center ~= nil or WheelZoom.pending ~= nil or IsMouseButtonDown("LeftButton")) then return false end
	local mapID, x, y = MapUtils:GetUnitMapPosition(unit)
	if mapID == nil then return false end
	local shown = frame:GetMapID()
	if follow and shown ~= nil and shown ~= mapID then
		local pos = C_Map.GetPlayerMapPosition(shown, unit)
		local px, py
		if pos ~= nil then px, py = pos:GetXY() end
		if px ~= nil and py ~= nil and not MapUtils:IsSecret(px) and not MapUtils:IsSecret(py) and px >= 0 and px <= 1 and py >= 0 and py <= 1 and (px ~= 0 or py ~= 0) then mapID, x, y = shown, px, py end
	end

	local curX, curY = SmoothZoom.GetScroll(container)
	if follow and shown == mapID and curX ~= nil and curY ~= nil and math.abs(curX - x) < 0.0001 and math.abs(curY - y) < 0.0001 then return true end
	if not follow then WheelZoom.userChangedView = true end
	SmoothZoom.anim = nil
	SmoothZoom.center = nil
	WheelZoom.pending = nil
	local prevZoom
	if follow and shown ~= nil and shown ~= mapID then
		local prevScale = SmoothZoom.GetScale(container)
		local prevMin = SmoothZoom.GetFitScale(container)
		if prevScale ~= nil and prevScale > 0 and prevMin ~= nil and prevMin > 0 then prevZoom = prevScale / prevMin end
	end

	local switched = false
	if frame:GetMapID() ~= mapID and SmoothZoom.CanSwitch(container) and SmoothZoom.IsSpace(mapID) then
		MapLevelZoom.lastSwitch = GetTime()
		switched = SmoothZoom.Switch(container, mapID, true)
	end

	if frame:GetMapID() ~= mapID then
		MapLevelZoom.lastSwitch = GetTime()
		WheelZoom.own = true
		MapUtils:SetWorldMapID(mapID)
		WheelZoom.own = false
		if frame:GetMapID() ~= mapID then return false end
	end

	local scale = SmoothZoom.GetScale(container)
	if follow and not switched and prevZoom ~= nil then
		local minScale = SmoothZoom.GetFitScale(container)
		if minScale ~= nil and minScale > 0 then
			scale = minScale * prevZoom
			local maxScale = SmoothZoom.GetMaxScale(container, x, y)
			local floorScale = SmoothZoom.GetMinScale(container)
			if maxScale ~= nil and maxScale > 0 then scale = math.min(scale, maxScale) end
			if floorScale ~= nil and floorScale > 0 then scale = math.max(scale, floorScale) end
		end
	end

	local fromX, fromY = SmoothZoom.GetScroll(container)
	local center = {
		["mapID"] = mapID,
		["fromScale"] = scale,
		["toScale"] = scale,
		["fromX"] = fromX or 0.5,
		["fromY"] = fromY or 0.5,
		["toX"] = x,
		["toY"] = y,
		["time"] = 0,
	}

	if MapUtils:IsOneMap() and SmoothZoom.HasZoomLevels(container) and SmoothZoom.IsSpace(mapID) then
		SmoothZoom.pickMapID = mapID
		SmoothZoom.userMoved = false
		SmoothZoom.dragMapID = nil
		center.oneMap = true
		if switched then
			center.glide = true
			local fit = SmoothZoom.GetFitScale(container)
			if not follow and fit ~= nil and fit > 0 then center.toScale = math.max(scale, fit) end
		end
	else
		if not SmoothZoom.IsTaintFree() and container.InstantPanAndZoom == nil then return false end
		local minScale = SmoothZoom.GetFitScale(container)
		local maxScale = SmoothZoom.GetNativeMaxScale(container)
		if not follow and minScale ~= nil and maxScale ~= nil and scale <= minScale + SCALE_EPSILON then center.toScale = maxScale end
	end

	local instant = follow == true
	if instant then center.time = SmoothZoom.centerDuration end
	SmoothZoom.center = center
	if instant or not MapLevelZoom.installed or (switched and not MapUtils:GetConfig("ONEMAPTRANSITIONS", false)) then SmoothZoom.StepCenter(container, SmoothZoom.centerDuration) end

	return true
end

function SmoothZoom.StepCenter(container, elapsed)
	local center = SmoothZoom.center
	if center == nil then return end
	if center.mapID ~= container.mapID or not container:IsVisible() then
		SmoothZoom.center = nil

		return
	end

	if center.fromScale == nil or center.fromScale <= 0 or center.toScale == nil or center.toScale <= 0 then
		SmoothZoom.center = nil

		return
	end

	center.time = center.time + (elapsed or 0)
	local t = math.min(center.time / SmoothZoom.centerDuration, 1)
	local share = 1 - (1 - t) ^ 3
	local scale = math.exp(math.log(center.fromScale) + (math.log(center.toScale) - math.log(center.fromScale)) * share)
	local x = center.fromX + (center.toX - center.fromX) * share
	local y = center.fromY + (center.toY - center.fromY) * share
	if t >= 1 then SmoothZoom.center = nil end
	if center.oneMap or SmoothZoom.IsTaintFree() then
		SmoothZoom.SetView(container, scale, x, y, scale, x, y, center.glide)
		if not center.artShown or t >= 1 then
			center.artShown = true
			SmoothZoom.ShowLoadedArt()
		end

		if MapUtils.UpdateWorldPinsNow ~= nil then
			local now = GetTime()
			if t >= 1 or now - (center.lastPinUpdate or 0) >= 0.1 then
				center.lastPinUpdate = now
				MapUtils:UpdateWorldPinsNow()
			end
		end
	else
		WheelZoom.own = true
		container:InstantPanAndZoom(scale, x, y)
		WheelZoom.own = false
	end

	if t >= 1 and center.onDone ~= nil then center.onDone() end
end

function MapLevelZoom.Install()
	local container = WheelZoom.container
	if MapLevelZoom.installed or container == nil then return end
	MapLevelZoom.installed = true
	container:HookScript("OnUpdate", MapUtils.Profile("mapframe MapLevelZoom OnUpdate", MapLevelZoom.OnUpdate))
	container:HookScript("OnMouseWheel", MapLevelZoom.OnMouseWheel)
	container:HookScript("OnUpdate", MapUtils.Profile("mapframe SmoothZoom OnUpdate", SmoothZoom.OnUpdate))
	container:HookScript("OnMouseWheel", SmoothZoom.OnMouseWheel)
	SmoothZoom.InstallMinDrag(container)
	SmoothZoom.InstallTaintFreeMouse(container)
end

local MapView = {}
function MapView.SpaceSpan(mapID)
	if mapID == nil or not MapUtils:IsOneMap() or MapUtils.GetZoneDetailSpace == nil then return nil, nil end
	local space = MapUtils:GetZoneDetailSpace(mapID)
	if space == nil then return nil, nil end
	local left, right
	if MapUtils.GetZoneDetailSpaceRect ~= nil then left, right = MapUtils:GetZoneDetailSpaceRect(mapID) end
	if left == nil and MapUtils.GetZoneDetailRawRect ~= nil then left, right = MapUtils:GetZoneDetailRawRect(mapID) end
	if left == nil or right == nil or right <= left then return nil, nil end

	return space, right - left
end

function MapView.Save(skipIfPending)
	local container = WheelZoom.container
	local mode = MapUtils:GetMapViewMode()
	if mode == "PLAYER" or mode == "CENTERED" or container == nil or container.mapID == nil then
		MapView.saved = nil

		return
	end

	if InCombatLockdown() or IsInInstance() or (MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()) then return end
	if skipIfPending and not WheelZoom.userChangedView and MapView.saved ~= nil then return end

	local scale = SmoothZoom.IsTaintFree() and SmoothZoom.GetScale(container) or (container.targetScale or container:GetCanvasScale() or (container.Child and container.Child:GetScale()))
	local x, y
	if SmoothZoom.IsTaintFree() then
		x, y = SmoothZoom.GetScroll(container)
	else
		x = container:GetCurrentScrollX() or container.targetScrollX
		y = container:GetCurrentScrollY() or container.targetScrollY
	end

	local center = SmoothZoom.center
	if center ~= nil and center.mapID == container.mapID and center.toScale ~= nil and center.toScale > 0 then
		scale = center.toScale
		x = center.toX or x
		y = center.toY or y
	end

	local anim = SmoothZoom.anim
	if anim ~= nil and anim.mapID == container.mapID and anim.target ~= nil and anim.target > 0 then
		scale = anim.target
		x, y = anim.anchorX - anim.offsetX / scale, anim.anchorY - anim.offsetY / scale
	end

	if scale == nil or scale <= 0 or x == nil or y == nil then
		MapView.saved = nil

		return
	end

	if mode == "ZOOM" or mode == "CENTEREDZOOM" then
		local minScale = SmoothZoom.GetFitScale(container)
		if minScale == nil or minScale <= 0 then
			MapView.saved = nil

			return
		end

		local entry = {
			["mapID"] = container.mapID,
			["zoom"] = scale / minScale,
			["x"] = x,
			["y"] = y,
		}
		local space, span = MapView.SpaceSpan(container.mapID)
		local childW = container.Child and container.Child:GetWidth()
		local viewW = container:GetWidth()
		if space ~= nil and span ~= nil and childW ~= nil and childW > 0 and viewW ~= nil and viewW > 0 then
			entry.space = space
			entry.spaceView = viewW / (scale * span * childW)
		end

		MapView.saved = entry

		return
	end

	MapView.saved = {
		["mapID"] = container.mapID,
		["scale"] = scale,
		["x"] = x,
		["y"] = y,
	}
end

MapView.guardTime = 0.5
function MapView.ResolvePlayerMap()
	local mapID = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	if mapID == nil or MapUtils:IsSecret(mapID) then return nil end
	local info = C_Map.GetMapInfo(mapID)
	if info == nil then return nil end
	if Enum ~= nil and Enum.UIMapType ~= nil and C_Map.GetPlayerMapPosition ~= nil and C_Map.GetMapInfoAtPosition ~= nil then
		for _ = 1, 2 do
			if info.mapType ~= Enum.UIMapType.Continent and info.mapType ~= Enum.UIMapType.World then break end
			local pos = C_Map.GetPlayerMapPosition(mapID, "player")
			local px, py
			if pos ~= nil then px, py = pos:GetXY() end
			if px == nil or py == nil or MapUtils:IsSecret(px) or MapUtils:IsSecret(py) or (px == 0 and py == 0) then break end
			local child = C_Map.GetMapInfoAtPosition(mapID, px, py)
			if child == nil or child.mapID == nil or child.mapID == mapID then break end
			local childInfo = C_Map.GetMapInfo(child.mapID)
			if childInfo == nil then break end
			mapID = child.mapID
			info = childInfo
		end
	end

	return mapID
end

function MapView.IsViewAlreadyAt(container, mapID, scale, x, y)
	if container == nil or container.mapID ~= mapID then return false end
	local view = SmoothZoom.view
	local curScale = view ~= nil and view.mapID == mapID and view.scale or SmoothZoom.GetScale(container)
	local curX, curY
	if view ~= nil and view.mapID == mapID then
		curX, curY = view.x, view.y
	else
		curX, curY = SmoothZoom.GetScroll(container)
	end
	if curScale == nil or curX == nil or curY == nil then return false end
	return math.abs(curScale - scale) < 0.0001 and math.abs(curX - x) < 0.0001 and math.abs(curY - y) < 0.0001
end

function MapView.ApplyZoom(container, saved)
	local playerMapID = MapView.ResolvePlayerMap()
	if playerMapID ~= nil and container.mapID ~= playerMapID then
		MapLevelZoom.lastSwitch = GetTime()
		WheelZoom.own = true
		MapUtils:SetWorldMapID(playerMapID)
		WheelZoom.own = false
	end

	local mapID = container.mapID
	local minScale = mapID and SmoothZoom.GetFitScale(container)
	if minScale == nil or minScale <= 0 then return end
	local x, y = 0.5, 0.5
	local hasPlayer = false
	if saved.centered then
		local pos = C_Map.GetPlayerMapPosition(mapID, "player")
		if pos ~= nil then
			local px, py = pos:GetXY()
			if px ~= nil and py ~= nil and not MapUtils:IsSecret(px) and not MapUtils:IsSecret(py) and (px ~= 0 or py ~= 0) then
				x, y = px, py
				hasPlayer = true
			end
		end
	elseif saved.mapID == mapID and saved.x ~= nil and saved.y ~= nil then
		x, y = saved.x, saved.y
	elseif Enum ~= nil and Enum.UIMapType ~= nil then
		local info = C_Map.GetMapInfo(mapID)
		if info ~= nil and (info.mapType == Enum.UIMapType.Continent or info.mapType == Enum.UIMapType.World) then
			local pos = C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(mapID, "player")
			if pos ~= nil then
				local px, py = pos:GetXY()
				if px ~= nil and py ~= nil and not MapUtils:IsSecret(px) and not MapUtils:IsSecret(py) and (px ~= 0 or py ~= 0) then x, y = px, py end
			end
		end
	end

	local scale
	if saved.zoom ~= nil then
		scale = minScale * saved.zoom
		if saved.space ~= nil and saved.spaceView ~= nil and saved.spaceView > 0 then
			local space, span = MapView.SpaceSpan(mapID)
			local childW = container.Child and container.Child:GetWidth()
			local viewW = container:GetWidth()
			if space == saved.space and span ~= nil and childW ~= nil and childW > 0 and viewW ~= nil and viewW > 0 then scale = viewW / (saved.spaceView * span * childW) end
		end

		local maxScale = SmoothZoom.GetMaxScale(container, x, y)
		local floorScale = SmoothZoom.GetMinScale(container)
		if maxScale ~= nil and maxScale > 0 then scale = math.min(scale, maxScale) end
		if floorScale ~= nil and floorScale > 0 then scale = math.max(scale, floorScale) end
	else
		scale = minScale
		if saved.centered and not saved.keepMinZoom and hasPlayer and not MapUtils:IsOneMap() then
			local maxScale = SmoothZoom.GetNativeMaxScale(container)
			if maxScale ~= nil and maxScale > minScale then scale = maxScale end
		end
	end

	if MapView.IsViewAlreadyAt(container, mapID, scale, x, y) then
		SmoothZoom.userMoved = false
		return
	end

	SmoothZoom.pickMapID = mapID
	SmoothZoom.SetView(container, scale, x, y, scale, x, y)
	SmoothZoom.userMoved = false
	if MapUtils.UpdateWorldPinsNow ~= nil then MapUtils.UpdateWorldPinsNow() end
	if MapUtils.UpdateWorldTransportsNow ~= nil then MapUtils.UpdateWorldTransportsNow() end
end

function MapView.Apply()
	local saved = MapView.pending
	local container = WheelZoom.container
	if saved == nil or MapView.applying or not container:IsVisible() then return end
	if GetTime() > MapView.guardUntil or WheelZoom.userChangedView or SmoothZoom.userMoved or InCombatLockdown() then
		MapView.pending = nil

		return
	end

	MapView.applying = true
	SmoothZoom.anim = nil
	SmoothZoom.center = nil
	WheelZoom.pending = nil
	if saved.centered or saved.zoom ~= nil then
		MapView.ApplyZoom(container, saved)
		MapView.applying = false

		return
	end

	if container.mapID ~= saved.mapID then
		MapLevelZoom.lastSwitch = GetTime()
		WheelZoom.own = true
		MapUtils:SetWorldMapID(saved.mapID)
		WheelZoom.own = false
	end

	if container.mapID == saved.mapID then
		if not MapView.IsViewAlreadyAt(container, saved.mapID, saved.scale, saved.x, saved.y) then
			SmoothZoom.pickMapID = saved.mapID
			SmoothZoom.SetView(container, saved.scale, saved.x, saved.y, saved.scale, saved.x, saved.y)
			SmoothZoom.userMoved = false
			if MapUtils.UpdateWorldPinsNow ~= nil then MapUtils.UpdateWorldPinsNow() end
			if MapUtils.UpdateWorldTransportsNow ~= nil then MapUtils.UpdateWorldTransportsNow() end
		else
			SmoothZoom.userMoved = false
		end
	else
		MapView.pending = nil
	end

	MapView.applying = false
end

function MapView.RecordFollowView(container)
	if container == nil or container.mapID == nil or not container:IsVisible() then return end
	if MapView.applying then return end
	if MapView.pending ~= nil then
		if GetTime() <= MapView.guardUntil and not WheelZoom.userChangedView then return end
		MapView.pending = nil
	end

	if InCombatLockdown() or IsInInstance() or (MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()) then return end
	local scale = SmoothZoom.GetScale(container)
	local anim = SmoothZoom.anim
	if anim ~= nil and anim.mapID == container.mapID and anim.target ~= nil and anim.target > 0 then scale = anim.target end
	local minScale = SmoothZoom.GetFitScale(container)
	if scale == nil or scale <= 0 or minScale == nil or minScale <= 0 then return end
	local viewW = container:GetWidth()
	local snap = MapView.followView
	if snap ~= nil and snap.mapID == container.mapID and snap.scale == scale and snap.viewW == viewW then return end
	if snap == nil then
		snap = {}
		MapView.followView = snap
	end

	snap.mapID = container.mapID
	snap.scale = scale
	snap.viewW = viewW
	snap.zoom = scale / minScale
	snap.space = nil
	snap.spaceView = nil
	local space, span = MapView.SpaceSpan(container.mapID)
	local childW = container.Child and container.Child:GetWidth()
	if space ~= nil and span ~= nil and childW ~= nil and childW > 0 and viewW ~= nil and viewW > 0 then
		snap.space = space
		snap.spaceView = viewW / (scale * span * childW)
	end
end

SmoothZoom.onFollowUpdate = MapView.RecordFollowView

function MapView.OnUserMapSwitch()
	if MapView.applying then return end
	WheelZoom.userChangedView = true
	MapView.pending = nil
	SmoothZoom.anim = nil
	SmoothZoom.center = nil
	WheelZoom.pending = nil
end

SmoothZoom.onUserMapSwitch = MapView.OnUserMapSwitch

function MapView.OnExternalOpen(mapID)
	if mapID == nil or MapUtils:IsSecret(mapID) then return end
	if MapView.applying or SmoothZoom.ownMapSwitch or WheelZoom.own then return end
	if MapView.pending ~= nil then
		MapView.pending = nil
		SmoothZoom.anim = nil
		SmoothZoom.center = nil
		WheelZoom.pending = nil
	end
end

function MapView.OnResetZoom()
	local pending = MapView.pending
	if pending ~= nil and not MapView.applying then
		if GetTime() <= MapView.guardUntil and not WheelZoom.userChangedView then
			local container = WheelZoom.container
			local mapID = container and container.mapID
			if pending.centered or pending.zoom ~= nil then
				local playerMapID = MapView.ResolvePlayerMap()
				if mapID == nil or playerMapID == nil or mapID == playerMapID then
					MapView.Apply()
				else
					MapView.pending = nil
				end
			elseif mapID == pending.mapID then
				MapView.Apply()
			end

			return
		end

		MapView.pending = nil
	end

	if MapView.applying or SmoothZoom.ownMapSwitch or WheelZoom.own then return end
	if SmoothZoom.IsGamepad() or InCombatLockdown() or IsInInstance() or (MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()) then return end
	local unit = MapUtils.GetFollowUnit ~= nil and MapUtils:GetFollowUnit() or nil
	local snap = MapView.followView
	local container = WheelZoom.container
	if unit == nil or snap == nil or container == nil or container.mapID == nil or not container:IsVisible() then return end
	local pos = C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(container.mapID, unit)
	local px, py
	if pos ~= nil then px, py = pos:GetXY() end
	if px == nil or py == nil or MapUtils:IsSecret(px) or MapUtils:IsSecret(py) or px < 0 or px > 1 or py < 0 or py > 1 or (px == 0 and py == 0) then return end
	local minScale = SmoothZoom.GetFitScale(container)
	if minScale == nil or minScale <= 0 then return end
	local scale = minScale * snap.zoom
	if snap.space ~= nil and snap.spaceView ~= nil and snap.spaceView > 0 then
		local space, span = MapView.SpaceSpan(container.mapID)
		local childW = container.Child and container.Child:GetWidth()
		local viewW = container:GetWidth()
		if space == snap.space and span ~= nil and childW ~= nil and childW > 0 and viewW ~= nil and viewW > 0 then scale = viewW / (snap.spaceView * span * childW) end
	end

	local maxScale = SmoothZoom.GetMaxScale(container, px, py)
	local floorScale = SmoothZoom.GetMinScale(container)
	if maxScale ~= nil and maxScale > 0 then scale = math.min(scale, maxScale) end
	if floorScale ~= nil and floorScale > 0 then scale = math.max(scale, floorScale) end
	MapView.applying = true
	SmoothZoom.anim = nil
	SmoothZoom.center = nil
	WheelZoom.pending = nil
	SmoothZoom.pickMapID = container.mapID
	SmoothZoom.userMoved = false
	SmoothZoom.SetView(container, scale, px, py, scale, px, py)
	if MapUtils.UpdateWorldPinsNow ~= nil then MapUtils:UpdateWorldPinsNow() end
	if MapUtils.UpdateWorldTransportsNow ~= nil then MapUtils:UpdateWorldTransportsNow() end
	MapView.applying = false
	MapView.RecordFollowView(container)
end

function MapView.Restore()
	local saved = MapView.saved
	MapView.pending = nil
	MapView.followView = nil
	WheelZoom.userChangedView = false
	if SmoothZoom.IsGamepad() then return end
	local mode = MapUtils:GetMapViewMode()
	if mode == "PLAYER" then return end
	if mode == "CENTERED" then
		saved = {["centered"] = true}
	elseif mode == "CENTEREDZOOM" then
		if saved ~= nil and saved.zoom ~= nil then
			saved = {
				["centered"] = true,
				["mapID"] = saved.mapID,
				["zoom"] = saved.zoom,
				["space"] = saved.space,
				["spaceView"] = saved.spaceView,
			}
		else
			saved = {["centered"] = true, ["keepMinZoom"] = true}
		end
	elseif saved == nil or (mode == "ZOOM") ~= (saved.zoom ~= nil) then
		return
	end

	if InCombatLockdown() or IsInInstance() or (saved.zoom == nil and not saved.centered and C_Map.GetMapInfo(saved.mapID) == nil) then return end
	MapView.pending = saved
	MapView.guardUntil = GetTime() + MapView.guardTime
	SmoothZoom.userMoved = false
	MapView.Apply()
	C_Timer.After(0, MapView.Apply)
	C_Timer.After(0.1, MapView.Apply)
end

if frame ~= nil and WheelZoom.container ~= nil then
	WaypointOverlay.Install()
	SmoothZoom.InstallUnitPinGuard(WheelZoom.container)
	frame:HookScript("OnHide", function()
		local hadPending = MapView.pending ~= nil and GetTime() <= MapView.guardUntil
		MapView.pending = nil
		MapView.Save(hadPending)
		MapView.followView = nil
		WheelZoom.userChangedView = false
		SmoothZoom.anim = nil
		SmoothZoom.center = nil
		SmoothZoom.view = nil
		SmoothZoom.drag = nil
		SmoothZoom.rightDown = nil
		SmoothZoom.minDrag = nil
		SmoothZoom.scaleAppliedMapID = nil
		SmoothZoom.lastForeignOverlayCheck = nil
		SmoothZoom.foreignOverlayActive = nil
		SmoothZoom.foreignOverlayFrame = nil
		SmoothZoom.RestoreQuestBlobs(WheelZoom.container)
		WaypointOverlay.Hide()
	end)

	frame:HookScript("OnShow", function()
		if SmoothZoom.taintFree then
			MapLevelZoom.Install()
			SmoothZoom.SyncCatcher(WheelZoom.container)
		end
		MapView.Restore()
		SmoothZoom.RescaleUnitPins(WheelZoom.container)
		WaypointOverlay.Sync()
	end)
	if WheelZoom.container.ResetZoom ~= nil then hooksecurefunc(WheelZoom.container, "ResetZoom", MapView.OnResetZoom) end
	if OpenWorldMap ~= nil then hooksecurefunc("OpenWorldMap", MapView.OnExternalOpen) end
	if OpenQuestLog ~= nil then hooksecurefunc("OpenQuestLog", MapView.OnExternalOpen) end
	if frame.HandleUserActionOpenSelf ~= nil then hooksecurefunc(frame, "HandleUserActionOpenSelf", function(_, mapID) MapView.OnExternalOpen(mapID) end) end
	if frame.HandleUserActionOpenQuestLog ~= nil then hooksecurefunc(frame, "HandleUserActionOpenQuestLog", function(_, mapID) MapView.OnExternalOpen(mapID) end) end
	if C_Map ~= nil and C_Map.OpenWorldMap ~= nil then
		MapView.openEvents = CreateFrame("Frame")
		if pcall(MapView.openEvents.RegisterEvent, MapView.openEvents, "WORLD_MAP_OPEN") then
			MapView.openEvents:SetScript("OnEvent", function(_, _, mapID) MapView.OnExternalOpen(mapID) end)
		end
	end
end

MapLevelZoom.loader = CreateFrame("Frame")
MapLevelZoom.loader:RegisterEvent("PLAYER_LOGIN")
MapLevelZoom.loader:SetScript("OnEvent", function(sel)
	sel:UnregisterAllEvents()
	-- The pin guard can cache a scale before saved variables have loaded.
	if type(MAUTTAB) == "table" and (MAUTTAB["WORLDMAPPLAYERSIZE"] or MAUTTAB["WORLDMAPPLAYERSTYLE"]) then
		MapUtils:RefreshWorldMapPlayerArrow()
	end
	SmoothZoom.InstallCursorFix()
	SmoothZoom.InstallQuestiePatrolCompat()
	SmoothZoom.InstallSpokenPlacesDragGuard()
	C_Timer.After(WheelZoom.installDelay, MapLevelZoom.Install)
	if C_InputInterfaceStyle == nil then MapUtils:InstallCombatPins() end
end)
MapUtils.ProfileTable("SmoothZoom", SmoothZoom)
MapUtils.ProfileTable("MapLevelZoom", MapLevelZoom)
MapUtils.ProfileTable("WheelZoom", WheelZoom)
MapUtils.ProfileTable("CombatPins", CombatPins)
MapUtils.ProfileTable("MapView", MapView)
MapUtils.ProfileTable("WaypointOverlay", WaypointOverlay)
