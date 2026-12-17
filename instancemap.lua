local _, MapUtils = ...
local MEDIA_PATH = "Interface\\AddOns\\MapUtils\\media\\"
local PIN_TOGGLE_KEYS = {
	["boss"] = "BOSSPINS",
	["item"] = "QUESTITEMPINS",
	["quest"] = "QUESTPINS",
	["entrance"] = "ENTRANCEPINS",
	["level"] = "LEVELPINS",
}

function MapUtils:IsInstanceMapEnabled()
	return not MapUtils.nativeInstanceMaps and MapUtils:GetConfig("SHOWINSTANCEMAPS", true) ~= false
end

local compendium = _G["AzerothCompendiumAPI"]
if type(compendium) == "table" and compendium.ShowInstanceMap ~= nil then
	function MapUtils:ShowInstanceMap(instances, level)
		return compendium.ShowInstanceMap(instances, level)
	end

	function MapUtils:IsInstanceMapShown()
		return compendium.IsInstanceMapShown()
	end

	function MapUtils:ToggleInstanceMap()
		if not compendium.ToggleInstanceMap() then MapUtils:INFO("No own map for this instance") end
	end

	function MapUtils:RefreshInstanceMap()
		if MapUtils.ClearDebugInstancePins ~= nil then MapUtils:ClearDebugInstancePins() end
		if compendium.RefreshInstanceMap ~= nil then compendium.RefreshInstanceMap() end
	end

	function MapUtils:GetInstanceMapMenuEntries()
		if compendium.GetInstanceMapMenuEntries ~= nil then return compendium.GetInstanceMapMenuEntries() end
		return nil
	end

	if compendium.SetInstanceMapDebugHook ~= nil then
		local function ResolveArtKey(info)
			if info == nil then return nil end
			if info.file ~= nil then
				local stem = strmatch(tostring(info.file), "([^\\/]+)$")
				if stem ~= nil and stem ~= "" then return gsub(stem, "%.[^%.]+$", "") end
			end
			return info.key ~= nil and tostring(info.key) or nil
		end
		compendium.SetInstanceMapDebugHook({
			["isDebug"] = function() return MapUtils.IsDebug ~= nil and MapUtils:IsDebug() end,
			["getPins"] = function(info)
				local key = ResolveArtKey(info)
				MapUtils.activeInstanceArtKey = key
				if key == nil or MapUtils.GetDebugInstancePins == nil then return nil end
				return MapUtils:GetDebugInstancePins({["key"] = key})
			end,
			["onPinClick"] = function(pin, button)
				if button == "LeftButton" and MapUtils.IsDebug ~= nil and MapUtils:IsDebug() and pin.row ~= nil and pin.row.debugEntry ~= nil then
					MapUtils:SelectDebugPin(pin.row.debugMapKey, pin.row.debugEntry)
					return true
				end
				return false
			end,
			["onCanvasClick"] = function(info, u, v, button)
				if MapUtils.HandleDebugInstanceCanvasClick ~= nil then return MapUtils:HandleDebugInstanceCanvasClick(ResolveArtKey(info), u, v, button) end
				return false
			end,
			["getPinAlpha"] = function(row)
				if row ~= nil and row.debugEntry ~= nil and MapUtils.GetDebugPinAlpha ~= nil then return MapUtils:GetDebugPinAlpha(row.debugEntry) end
				return nil
			end,
			["getPatrolDebug"] = function()
				if MapUtils.GetDebugPatrolState ~= nil then return MapUtils:GetDebugPatrolState() end
				return nil
			end,
			["onPatrolPointClick"] = function(index, button, entry)
				if MapUtils.OnDebugPatrolPointClick ~= nil then MapUtils:OnDebugPatrolPointClick(index, button, entry) end
			end,
		})
	end

	return
end

local art = {}
local function AddArt(instanceMapID, instanceName, levels)
	art[instanceMapID] = {}
	for i, level in ipairs(levels) do
		local mm = level[4]
		art[instanceMapID][i] = {
			["file"] = MEDIA_PATH .. level[1],
			["key"] = tostring(level[1]),
			["instance"] = instanceName,
			["name"] = level[2],
			["source"] = level[3],
			["minimap"] = mm,
			["width"] = mm ~= nil and mm.w or 1024,
			["height"] = mm ~= nil and mm.h or (MapUtils.INSTANCEARTHEIGHTS ~= nil and MapUtils.INSTANCEARTHEIGHTS[tostring(level[1])] or 683),
			["fileWidth"] = mm ~= nil and mm.w or 1024,
			["fileHeight"] = mm ~= nil and mm.h or 1024,
			["zoom"] = 1,
		}
	end
end

for instanceMapID, entry in pairs(MapUtils.INSTANCEDATA ~= nil and MapUtils.INSTANCEDATA.art or {}) do
	AddArt(instanceMapID, entry[1], entry[2])
end

local function GetLevelLabel(levels, level)
	local instanceName = MapUtils:TransName(level.instance)
	if level.name == nil then return instanceName end
	for _, other in ipairs(levels) do
		if other.instance ~= level.instance then return instanceName .. " - " .. MapUtils:TransName(level.name) end
	end

	return MapUtils:TransName(level.name)
end

local CreateInstancePins = MapUtils.CreateInstancePins
function MapUtils:CreateInstancePins(parent, options)
	local onEnter = options.onEnter
	local getLevel = options.getLevel
	options.getLevel = function(row)
		local level = getLevel ~= nil and getLevel(row) or nil
		return level or (MapUtils:IsDebug() and 1 or nil)
	end
	options.onEnter = function(pin)
		if not pin.hoverHooked then
			pin.hoverHooked = true
			pin:HookScript("OnLeave", function(button) MapUtils:HidePinHighlight(button) end)
			pin:HookScript("OnHide", function(button) MapUtils:HidePinHighlight(button) end)
		end
		MapUtils:ShowPinHighlight(pin)
		if onEnter ~= nil then onEnter(pin) end
	end
	local onMouseUp = options.onMouseUp
	options.onMouseUp = function(pin, button)
		if button == "LeftButton" and MapUtils:IsDebug() and pin.row ~= nil and pin.row.debugEntry ~= nil then
			MapUtils:SelectDebugPin(pin.row.debugMapKey, pin.row.debugEntry)
		elseif onMouseUp ~= nil then
			onMouseUp(pin, button)
		end
	end
	local set = CreateInstancePins(self, parent, options)
	local update = set.Update
	set.Update = function(pinSet, ...)
		update(pinSet, ...)
		for _, pin in ipairs(pinSet.pins) do
			if pin.row ~= nil and pin.row.debugEntry ~= nil then pin:SetAlpha(MapUtils:GetDebugPinAlpha(pin.row.debugEntry)) end
			pin.highlight:SetAlpha(0)
		end
	end
	return set
end
local instanceMap = MapUtils:CreateInstanceMap(
	{
		["media"] = MEDIA_PATH,
		["isDisabled"] = function() return not MapUtils:IsInstanceMapEnabled() end,
		["getLevels"] = function(instanceMapID) return art[instanceMapID] end,
		["getLabel"] = GetLevelLabel,
		["getLevelsTitle"] = function() return MapUtils:Trans("LID_MAPLEVELS") end,
		["getLevelPanelPos"] = function() return MapUtils:GetConfig("INSTANCEMAPLEVELPOS", nil) end,
		["setLevelPanelPos"] = function(pos) MapUtils:SetMapOption("INSTANCEMAPLEVELPOS", pos) end,
		["getLevelPanelCollapsed"] = function() return MapUtils:GetConfig("INSTANCEMAPLEVELCOLLAPSED", false) end,
		["setLevelPanelCollapsed"] = function(collapsed) MapUtils:SetMapOption("INSTANCEMAPLEVELCOLLAPSED", collapsed) end,
		["getToolbarPos"] = function() return MapUtils:GetConfig("INSTANCEMAPTOOLBARPOS", nil) end,
		["setToolbarPos"] = function(pos) MapUtils:SetMapOption("INSTANCEMAPTOOLBARPOS", pos) end,
		["isToolbarEnabled"] = function() return MapUtils:GetConfig("INSTANCEMAPTOOLBAR", true) ~= false end,
		["setToolbarEnabled"] = function(enabled) MapUtils:SetSharedOption("INSTANCEMAPTOOLBAR", enabled) end,
		["isGroupListEnabled"] = function() return MapUtils:GetConfig("INSTANCEMAPGROUPLIST", true) ~= false end,
		["setGroupListEnabled"] = function(enabled) MapUtils:SetSharedOption("INSTANCEMAPGROUPLIST", enabled) end,
		["hasExternalMenuButton"] = function() return true end,
		["getLevelUseNav"] = function() return MapUtils:GetConfig("INSTANCEMAPLEVELNAV", false) == true end,
		["setLevelUseNav"] = function(useNav) MapUtils:SetMapOption("INSTANCEMAPLEVELNAV", useNav == true) end,
		["getLevelToNavTooltip"] = function() return MapUtils:Trans("LID_MAPLEVELSTONAV") end,
		["getLevelToWidgetLabel"] = function() return MapUtils:Trans("LID_MAPLEVELSTOWIDGET") end,
		["getLevelToNavConfirm"] = function() return MapUtils:Trans("LID_MAPLEVELSTONAVCONFIRM") end,
		["getLevelToWidgetConfirm"] = function() return MapUtils:Trans("LID_MAPLEVELSTOWIDGETCONFIRM") end,
		["getPins"] = function(info)
			MapUtils.activeInstanceArtKey = info ~= nil and info.key or nil
			return MapUtils:GetDebugInstancePins(info)
		end,
		["onCanvasClick"] = function(info, u, v, button)
			if MapUtils.HandleDebugInstanceCanvasClick ~= nil then return MapUtils:HandleDebugInstanceCanvasClick(info ~= nil and info.key or nil, u, v, button) end
			return false
		end,
		["getPatrolDebug"] = function()
			if MapUtils.GetDebugPatrolState ~= nil then return MapUtils:GetDebugPatrolState() end
			return nil
		end,
		["onPatrolPointClick"] = function(index, button, entry)
			if MapUtils.OnDebugPatrolPointClick ~= nil then MapUtils:OnDebugPatrolPointClick(index, button, entry) end
		end,
		["getBossName"] = function(row) return MapUtils:TransName(row[5]) end,
		["getLevelHint"] = function() return format("|cffffd100%s|r  %s", MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_SHOWDESTMAP")) end,
		["getCredit"] = function(level) return level.source and format(MapUtils:Trans("LID_MAPSOURCE"), level.source) or nil end,
		["getEntranceText"] = function(row) return MapUtils:Trans(row[4] == "raid" and "LID_RAIDENTRANCE" or "LID_DUNGEONENTRANCE") end,
		["isQuestPinVisible"] = function(row) return MapUtils:IsDebug() or MapUtils:IsInstanceQuestPinVisible(row) end,
		["isItemPinVisible"] = function(row) return MapUtils:IsDebug() or MapUtils:IsInstanceItemPinVisible(row[4]) end,
		["isMarkerPinVisible"] = function(row) return MapUtils:IsDebug() or MapUtils:IsInstanceMarkerPinVisible(row) end,
		["getQuestKindText"] = function(row) return MapUtils:Trans(row[1] == "queststart" and "LID_MAPPINQUESTSTART" or "LID_MAPPINQUESTEND") end,
		["isPinEnabled"] = function(kind) return MapUtils:IsDebug() or MapUtils:GetConfig("INSTANCEPINS_" .. strupper(kind), true) ~= false end,
		["isPatrolEnabled"] = function() return MapUtils:GetConfig("INSTANCEPINS_PATROL", true) ~= false end,
		["isPlayerPosEnabled"] = function() return MapUtils:GetConfig("INSTANCEPLAYERPOS", true) ~= false end,
		["isGroupPosEnabled"] = function() return MapUtils:GetConfig("INSTANCEGROUPPOS", true) ~= false end,
		["setPinEnabled"] = function(kind, enabled) MapUtils:SetSharedOption("INSTANCEPINS_" .. strupper(kind), enabled) end,
		["setPatrolEnabled"] = function(enabled) MapUtils:SetSharedOption("INSTANCEPINS_PATROL", enabled) end,
		["getBossScale"] = function() return tonumber(MapUtils:GetConfig("INSTANCEPINS_BOSSSCALE", 1)) or 1 end,
		["setBossScale"] = function(value) MapUtils:SetMapOption("INSTANCEPINS_BOSSSCALE", value) end,
		["getBossScaleText"] = function(percent) return format(MapUtils:Trans("LID_BOSSPINSCALE"), percent) end,
		["getToggleText"] = function(kind, enabled) return MapUtils:Trans("LID_" .. (enabled and "HIDE" or "SHOW") .. PIN_TOGGLE_KEYS[kind]) end,
		["getPatrolToggleText"] = function(enabled) return MapUtils:Trans(enabled and "LID_PAUSEPATROLBOSSES" or "LID_PLAYPATROLBOSSES") end,
	}
)

function MapUtils:ShowInstanceMap(instances, level)
	return instanceMap:Show(instances, level)
end

function MapUtils:IsInstanceMapShown()
	return instanceMap:IsShown()
end

function MapUtils:RefreshInstanceMap()
	if MapUtils.ClearDebugInstancePins ~= nil then MapUtils:ClearDebugInstancePins() end
	instanceMap:Invalidate()
end

function MapUtils:ToggleInstanceMap()
	if not instanceMap:Toggle() then MapUtils:INFO("No own map for this instance") end
end

function MapUtils:GetInstanceMapMenuEntries()
	return instanceMap:GetMenuEntries()
end
