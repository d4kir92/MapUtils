local _, MapUtils = ...
local MIN_SCALE = 0.5
local MAX_SCALE = 3
local SCALE_EPSILON = 0.001
local GRIP_SIZE = 20
local CHECK_INTERVAL = 0.25
local frame = nil
local grip = nil
local fader = nil
local foreign = false
local lastScale = 1
local sizing = nil
local edgePanGuarded = false
local combatPending = false
local function Enabled()
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("BATTLEFIELDMAP") then return false end
	return type(MAUTTAB) ~= "table" or MAUTTAB["BATTLEFIELDMAPSCALE"] ~= false
end

local function IsLocked()
	return type(BattlefieldMapOptions) == "table" and BattlefieldMapOptions.locked == true
end

local function IsFinite(value)
	if MapUtils:IsSecret(value) then return false end

	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function IsFinitePositive(value)
	return IsFinite(value) and value > 0
end

local function CheckForeign()
	local s = frame:GetScale()
	if not foreign and IsFinitePositive(s) and math.abs(s - lastScale) > SCALE_EPSILON then foreign = true end
	if foreign then grip:Hide() end

	return foreign
end

local function ToUi()
	local uiScale = UIParent ~= nil and UIParent:GetEffectiveScale() or nil
	local frameScale = frame:GetEffectiveScale()
	if not IsFinitePositive(uiScale) or not IsFinitePositive(frameScale) then return nil end

	return frameScale / uiScale
end

local function GetUnitSize()
	local k = ToUi()
	local s = frame:GetScale()
	local w = frame:GetWidth()
	local h = frame:GetHeight()
	if not IsFinitePositive(k) or not IsFinitePositive(s) or not IsFinitePositive(w) or not IsFinitePositive(h) then return 0, 0 end
	local unitK = k / s

	return w * unitK, h * unitK
end

local function GetMaxScale()
	local left = frame:GetLeft()
	local top = frame:GetTop()
	local w, h = GetUnitSize()
	local k = ToUi()
	local uiWidth = UIParent ~= nil and UIParent:GetWidth() or nil
	if not IsFinite(left) or not IsFinite(top) or w <= 0 or h <= 0 or not IsFinitePositive(k) or not IsFinitePositive(uiWidth) then return MAX_SCALE end
	local maxScale = min(MAX_SCALE, (uiWidth - left * k) / w, top * k / h)
	if not IsFinitePositive(maxScale) then return MIN_SCALE end

	return max(MIN_SCALE, maxScale)
end

local function ClampScale(value)
	local maxScale = GetMaxScale()
	if not IsFinite(value) then value = 1 end

	return max(MIN_SCALE, min(value, maxScale))
end

local function SetScale(value)
	if not IsFinitePositive(value) then return end
	if InCombatLockdown() and frame.IsProtected ~= nil and frame:IsProtected() then
		combatPending = true

		return
	end
	lastScale = value
	local current = frame:GetScale()
	if not IsFinitePositive(current) or math.abs(current - value) > SCALE_EPSILON then frame:SetScale(value) end
end

local function UpdateGrip()
	if foreign or not Enabled() or IsLocked() then
		grip:Hide()

		return
	end

	if not grip:IsShown() then
		MapUtils:RaiseSizeGrip(grip, frame)
		grip:Show()
	end
end

local function GuardGamepadEdgePan()
	if edgePanGuarded or frame == nil then return end
	if MapUtils.IsGamepadUI == nil or not MapUtils:IsGamepadUI() then return end
	local container = frame.ScrollContainer
	if container ~= nil and type(container.CheckForEdgePan) == "function" and container.SetGamepadFocus ~= nil then
		edgePanGuarded = true
		local checkForEdgePan = container.CheckForEdgePan
		container.CheckForEdgePan = function(sel)
			if sel.edgePanDistance ~= nil then return checkForEdgePan(sel) end
		end
	end
end

local function Apply()
	if frame == nil or sizing ~= nil or CheckForeign() then return end
	GuardGamepadEdgePan()
	local scale = 1
	if Enabled() then
		local saved = type(MAUTTAB) == "table" and MAUTTAB["BATTLEFIELDMAPSCALEVALUE"] or nil
		scale = ClampScale(IsFinitePositive(saved) and saved or 1)
	end
	SetScale(scale)
	UpdateGrip()
end

local function StopSizing()
	if sizing == nil then return end
	sizing = nil
	grip:SetScript("OnUpdate", nil)
	grip:SetButtonState("NORMAL")
	MAUTTAB = MAUTTAB or {}
	MapUtils:SV(MAUTTAB, "BATTLEFIELDMAPSCALEVALUE", lastScale)
	Apply()
end

local function OnSizing()
	if sizing == nil then return end
	if InCombatLockdown() and frame.IsProtected ~= nil and frame:IsProtected() then
		StopSizing()

		return
	end
	local x, y = MapUtils:GetCursorUi()
	if not IsFinite(x) or not IsFinite(y) then return end
	local w = sizing.width + x - sizing.x
	local h = sizing.height + sizing.y - y
	SetScale(ClampScale(sizing.scale * max(w / sizing.width, h / sizing.height)))
	MapUtils:ShowScaleGripTooltip(grip)
end

local function StartSizing(_, button)
	if button ~= "LeftButton" or CheckForeign() or (InCombatLockdown() and frame.IsProtected ~= nil and frame:IsProtected()) then return end
	local x, y = MapUtils:GetCursorUi()
	local w, h = GetUnitSize()
	local s = frame:GetScale()
	if not IsFinite(x) or not IsFinite(y) or w <= 0 or h <= 0 or not IsFinitePositive(s) then return end
	sizing = {
		["x"] = x,
		["y"] = y,
		["width"] = w * s,
		["height"] = h * s,
		["scale"] = s
	}

	grip:SetButtonState("PUSHED", true)
	grip:SetScript("OnUpdate", OnSizing)
end

local function Init()
	if frame ~= nil then return true end
	if BattlefieldMapFrame == nil then return false end
	frame = BattlefieldMapFrame
	GuardGamepadEdgePan()

	grip = MapUtils:CreateSizeGrip(frame, GRIP_SIZE)
	grip:SetScript("OnMouseDown", StartSizing)
	grip:SetScript("OnMouseUp", StopSizing)
	grip:SetScript("OnHide", StopSizing)
	MapUtils:SetupScaleGrip(grip, function() return frame:GetScale() end, function()
		if CheckForeign() then return end
		MAUTTAB = MAUTTAB or {}
		MapUtils:SV(MAUTTAB, "BATTLEFIELDMAPSCALEVALUE", 1)
		Apply()
	end)

	frame:HookScript("OnShow", Apply)
	fader = MapUtils:CreateMoveFader(
		frame,
		{
			["isEnabled"] = function() return (MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("BATTLEFIELDMAP")) and type(MAUTTAB) == "table" and MAUTTAB["BATTLEFIELDMAPFADE"] ~= false end,
			["getOpacity"] = function() return MAUTTAB["BATTLEFIELDMAPFADEOPACITY"] end,
			["isBusy"] = function() return sizing ~= nil end
		}
	)

	local watcher = CreateFrame("FRAME", nil, frame)
	watcher.elapsed = 0
	watcher:SetScript(
		"OnUpdate",
		function(self, elapsed)
			self.elapsed = self.elapsed + elapsed
			if self.elapsed < CHECK_INTERVAL then return end
			self.elapsed = 0
			if not foreign and sizing == nil then UpdateGrip() end
		end
	)

	local regen = CreateFrame("FRAME")
	regen:RegisterEvent("PLAYER_REGEN_ENABLED")
	regen:SetScript("OnEvent", function()
		if combatPending then
			combatPending = false
			Apply()
		end
	end)

	if frame:IsShown() then Apply() end

	return true
end

function MapUtils:RefreshBattlefieldMap()
	if frame == nil then return end
	Apply()
	fader:Reset()
end

function MapUtils:PrintBattlefieldFadeDebug()
	if fader ~= nil then fader:Debug("BattlefieldMap") end
end

local loader = CreateFrame("FRAME")
MapUtils:RegisterEvent(loader, "PLAYER_LOGIN")
MapUtils:RegisterEvent(loader, "ADDON_LOADED")
loader:SetScript(
	"OnEvent",
	function(self)
		if Init() then self:UnregisterAllEvents() end
	end
)
