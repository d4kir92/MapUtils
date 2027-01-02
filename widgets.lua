local _, MapUtils = ...
local map = WorldMapFrame
if map == nil or map.ScrollContainer == nil then return end
local Widgets = {
	inset = 14,
	levelOffset = 1000,
}

local Toggles = {
	size = 18,
	gap = 3,
	iconInset = 1,
	menuIcon = 14,
	badgeScale = 0.6,
	badgeCoords = {0, 0.625, 0, 0.625},
	offAlpha = 0.4,
	expandIcon = "Interface\\Buttons\\UI-PlusButton-Up",
	collapseIcon = "Interface\\Buttons\\UI-MinusButton-Up",
	glowTemplate = "ActionButtonSpellAlertTemplate",
	glowScale = 1.4,
	glowColor = {1, 0.82, 0},
	glowThickness = 1,
	glowLayers = {{0, 1}, {1, 0.35}},
	sidebarPad = 3,
	sidebarAlpha = 0.6,
	handleSize = 1.5,
	handleInset = 2,
	handleColor = {1, 0.82, 0, 0.9},
	hoverMargin = 16,
	slideTime = 0.15,
	closeDelay = 0.4,
	buttons = {},
	eye = {
		label = "LID_ALLMAPICONS",
		all = true,
		atlas = {"GM-icon-visible", "socialqueuing-icon-eye"},
		file = "Interface\\Icons\\INV_Misc_Eye_01"
	},
	categories = {
		{
			key = "WORLDMAPPINS",
			label = "LID_PIERS",
			default = true,
			refresh = "RefreshPins",
			atlas = {"TaxiNode_Continent_Neutral"},
			file = "Interface\\Icons\\Spell_Arcane_PortalStormwind"
		},
		{
			key = "VESSELWORLDMAPPINS",
			label = "LID_VESSELS",
			default = true,
			refresh = "RefreshTransports",
			file = "Interface\\AddOns\\MapUtils\\media\\vessel_ship",
			available = function() return MapUtils.TRANSPORTROUTES ~= nil end
		},
		{
			key = "DUNGEONWORLDMAPPINS",
			label = "LID_DUNGEONS",
			default = true,
			shared = true,
			atlas = {"questlog-questtypeicon-dungeon", "Dungeon", "DungeonSkull"},
			file = "Interface\\Icons\\INV_Misc_Bone_Skull_02"
		},
		{
			key = "MEETINGSTONEWORLDMAPPINS",
			label = "LID_MEETINGSTONES",
			default = true,
			shared = true,
			file = "Interface\\AddOns\\MapUtils\\media\\meetingstone"
		},
		{
			key = "SPIRITHEALERWORLDMAPPINS",
			label = "LID_SPIRITHEALERS",
			default = false,
			refresh = "RefreshPins",
			file = "Interface\\AddOns\\MapUtils\\media\\spirithealer",
			available = function() return MapUtils:IsForever() end
		},
		{
			key = "CONVERGENCEWORLDMAPPINS",
			label = "LID_CONVERGENCES",
			default = true,
			refresh = "RefreshPins",
			file = "Interface\\Icons\\Spell_Arcane_Arcane04",
			factionAtlas = {
				Horde = {"MagePortalHorde"},
				Alliance = {"MagePortalAlliance"}
			},
			factionFile = {
				Horde = "Interface\\Icons\\Spell_Nature_Cyclone",
				Alliance = "Interface\\Icons\\Spell_Arcane_Arcane04"
			},
			dynamic = function() return MapUtils:IsForever() end,
			available = function() return MapUtils.ConvergencePinsAvailable ~= nil and MapUtils:ConvergencePinsAvailable() end
		},
		{
			key = "LIBRARYBOOKWORLDMAPPINS",
			label = "LID_LIBRARYBOOKS",
			default = true,
			sync = true,
			file = "Interface\\Icons\\INV_Misc_Book_09",
			available = function() return MapUtils.LibraryBookPinsAvailable ~= nil and MapUtils:LibraryBookPinsAvailable() end
		},
		{
			key = "PROFESSIONWORLDMAPPINS",
			label = "LID_PROFESSIONLOCATIONS",
			default = true,
			refresh = "RefreshProfessionLocations",
			file = "Interface\\Icons\\Spell_Nature_MoonGlow",
			dynamic = true,
			available = function() return MapUtils.ProfessionLocationPinsAvailable ~= nil and MapUtils:ProfessionLocationPinsAvailable() end
		},
		{
			key = "DARKMOONWORLDMAPPINS",
			label = "LID_DARKMOONFAIRE",
			default = true,
			refresh = "RefreshDarkmoonFaire",
			file = "Interface\\Icons\\INV_Misc_Ticket_Darkmoon_01",
			available = function() return MapUtils.RefreshDarkmoonFaire ~= nil end
		},
		{
			key = "NPCSERVICEWORLDMAPPINS",
			label = "LID_NPCSERVICES",
			default = true,
			refresh = "RefreshNpcServices",
			file = "Interface\\Icons\\INV_Misc_Coin_02",
			getSubmenu = function() return MapUtils.GetNpcServiceMenuNodes ~= nil and MapUtils:GetNpcServiceMenuNodes() or nil end,
			resetChildren = function() if MapUtils.ResetNpcServiceDefaults ~= nil then MapUtils:ResetNpcServiceDefaults() end end,
			available = function() return MapUtils.HasNpcServicesData ~= nil and MapUtils:HasNpcServicesData() end
		},
		{
			key = "FLIGHTWORLDMAPPINS",
			label = "LID_FLIGHTPOINTS",
			default = true,
			refresh = "RefreshPins",
			atlas = {"TaxiNode_Neutral"},
			file = "Interface\\TaxiFrame\\UI-Taxi-Icon-Green"
		},
		{
			key = "CROSSINGWORLDMAPPINS",
			label = "LID_ZONECROSSINGS",
			default = true,
			refresh = "RefreshPins",
			atlas = {"CaveUnderground-Down"},
			file = "Interface\\Icons\\INV_Misc_Map_01"
		},
		{
			key = "QUESTGIVERWORLDMAPPINS",
			label = "LID_QUESTGIVERS",
			default = true,
			refresh = "RefreshQuestGivers",
			file = "Interface\\GossipFrame\\AvailableQuestIcon",
			offsetX = -1,
			getSubmenu = function() return MapUtils.GetQuestGiverMenuNodes ~= nil and MapUtils:GetQuestGiverMenuNodes() or nil end,
			resetChildren = function() if MapUtils.ResetQuestGiverTypeDefaults ~= nil then MapUtils:ResetQuestGiverTypeDefaults() end end,
			available = function() return MapUtils.RefreshQuestGivers ~= nil end
		},
		{
			key = "QUESTTURNINWORLDMAPPINS",
			label = "LID_QUESTTURNINS",
			default = true,
			refresh = "RefreshQuestTurnIns",
			file = "Interface\\GossipFrame\\ActiveQuestIcon",
			offsetX = -1,
			available = function() return MapUtils.RefreshQuestTurnIns ~= nil end
		},
		{
			key = "PARTYMEMBERPINS",
			label = "LID_PARTYWIDGET",
			default = true,
			refresh = "RefreshPartyMembers",
			file = "Interface\\GroupFrame\\UI-Group-LeaderIcon",
			available = function() return MapUtils.RefreshPartyMembers ~= nil end
		},
		{
			key = "GUILDMEMBERPINS",
			label = "LID_GUILDMEMBERS",
			default = true,
			guild = true,
			file = "Interface\\Icons\\INV_Shirt_GuildTabard_01",
			available = function() return MapUtils.RefreshGuildMembers ~= nil and MapUtils.SetGuildOption ~= nil end
		},
		{
			key = "FRIENDMEMBERPINS",
			label = "LID_FRIENDMEMBERS",
			default = true,
			refresh = "RefreshFriendMembers",
			file = "Interface\\FriendsFrame\\UI-Toast-FriendOnlineIcon",
			available = function() return MapUtils.RefreshFriendMembers ~= nil end
		},
		{
			key = "COMMUNITYMEMBERPINS",
			label = "LID_COMMUNITYMEMBERS",
			default = true,
			community = true,
			refresh = "RefreshCommunityMembers",
			file = "Interface\\Icons\\UI_Chat",
			available = function() return MapUtils.RefreshCommunityMembers ~= nil end
		},
		{
			key = "CUSTOMMARKERWORLDMAPPINS",
			label = "LID_CUSTOMMARKERS",
			default = true,
			refresh = "RefreshCustomMarkers",
			file = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1",
			available = function() return MapUtils.RefreshCustomMarkers ~= nil end
		},
		{
			key = "TOWNPOIS",
			label = "LID_TOWNS",
			default = false,
			refresh = "RefreshAreaPOIs",
			file = "Interface\\Minimap\\Tracking\\Innkeeper",
			poiIcon = "town",
			factionTint = true,
			available = function() return MapUtils.RefreshAreaPOIs ~= nil end
		},
		{
			key = "CAPITALPOIS",
			label = "LID_CAPITALS",
			default = false,
			refresh = "RefreshAreaPOIs",
			file = "Interface\\Icons\\INV_BannerPVP_02",
			factionFile = {
				Horde = "Interface\\Icons\\INV_BannerPVP_01",
				Alliance = "Interface\\Icons\\INV_BannerPVP_02"
			},
			poiIcon = "capital",
			badge = {
				Horde = "Interface\\TargetingFrame\\UI-PVP-Horde",
				Alliance = "Interface\\TargetingFrame\\UI-PVP-Alliance"
			},
			available = function() return MapUtils.RefreshAreaPOIs ~= nil end
		},
	},
}

local Notify = {
	holdTime = 2,
	fadeTime = 1,
	top = 40,
	minWidth = 40,
	minHeight = 12,
}

local Party = {
	gap = 6,
	rowGap = 12,
	pinSize = 18,
	pinGap = 6,
	interval = 0.5,
	maxMembers = 4,
	offColor = {0.5, 0.5, 0.5},
	sampleClasses = {"PALADIN", "WARRIOR", "PRIEST", "MAGE", "HUNTER"},
	sampleRaces = {{"Dwarf", 3}, {"Human", 2}, {"NightElf", 3}, {"Dwarf", 2}, {"Orc", 3}},
	buttons = {},
}

local Player = {
	size = 24,
	icon = "Interface\\Minimap\\MinimapArrow",
	glow = "Interface\\Buttons\\UI-ActionButton-Border",
	followInterval = 0.02,
	glowScale = 1.5,
	pinGlowScale = 1.9,
	glowColor = {1, 0.82, 0.2},
}

local MapSettings = {
	size = 22,
	gap = 3,
	dotScale = 0.45,
	ringWidth = 2,
	ringColor = {1, 0.82, 0, 1},
	circleMask = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
	blizzardButtonSpace = 52,
	oneMapIcon = "Interface\\Icons\\INV_Misc_Spyglass_02",
	zoneIcon = "Interface\\Icons\\INV_Misc_Map_01",
	allianceCityIcon = "Interface\\Icons\\Spell_Arcane_TeleportStormWind",
	hordeCityIcon = "Interface\\Icons\\Spell_Arcane_TeleportOrgrimmar",
	dotColors = {MAP = {0.85, 0.72, 0.45}, TERRAIN = {0.3, 0.75, 0.25}, RELIEF = {0.25, 0.72, 0.88}},
	styles = {LeftButton = "MAP", RightButton = "TERRAIN", MiddleButton = "MIXED"},
	buttons = {},
}

function Widgets.CreateFrame()
	local container = map.ScrollContainer
	local frame = CreateFrame("Frame", nil, map)
	frame:SetSize(1, 1)
	frame:SetFrameLevel(container:GetFrameLevel() + Widgets.levelOffset)

	return frame
end

function Widgets.SetOutline(text)
	local path, size = text:GetFont()
	if path ~= nil and size ~= nil then text:SetFont(path, size, "OUTLINE") end
	text:SetShadowOffset(1, -1)
	text:SetShadowColor(0, 0, 0, 1)
end

function Widgets.IsEditing()
	return MapUtils.IsMapEditMode ~= nil and MapUtils:IsMapEditMode()
end

function Toggles.IsAvailable(category)
	return category.available == nil or category.available()
end

function Toggles.IsEnabled(category)
	return Toggles.IsAvailable(category) and MapUtils:IsPinCategoryEnabled(category.key)
end

function Toggles.IsOn(category, azeroth)
	if category.guild then return MapUtils:GetGuildPinScopeSetting(azeroth) end

	return MapUtils:GetPinScopeSetting(category.key, category.default, azeroth)
end

function Toggles.IsZoneOnly(category)
	if category.all then return true end

	return category.key ~= nil and not category.guild and MapUtils:IsPinZoneOnly(category.key)
end

function Toggles.HasScope(category, azeroth)
	return not azeroth or not Toggles.IsZoneOnly(category)
end

function Toggles.GetState(category, azeroth)
	if category.all then return not MapUtils:ArePinsHidden() end

	return Toggles.IsOn(category, azeroth)
end

function Toggles.GetLabel(category)
	if category.external then return category.label end

	return MapUtils:Trans(category.label)
end

function Toggles.FindExternalCategory(id)
	for index, category in ipairs(Toggles.categories) do
		if category.external and category.externalID == id then return category, index end
	end

	return nil, nil
end

function Toggles.SyncExternalCategory(target, ext)
	target.key = ext.key
	target.label = ext.label
	target.default = ext.defaultZone
	target.file = ext.icon
	target.atlas = ext.atlas
	target.available = ext.available
	target.external = true
	target.externalID = ext.id
	target.getSubmenu = function() return MapUtils.GetExternalPinMenuNodes ~= nil and MapUtils:GetExternalPinMenuNodes(ext.id) or nil end
	target.resetChildren = function() if MapUtils.ResetExternalPinChildrenDefaults ~= nil then MapUtils:ResetExternalPinChildrenDefaults(ext.id) end end
end

function MapUtils:SyncExternalPinToggles()
	if MapUtils.GetExternalPinCategories == nil then return end
	local roots = MapUtils:GetExternalPinCategories()
	local keep = {}
	for _, ext in ipairs(roots) do
		keep[ext.id] = ext
	end

	for index = #Toggles.categories, 1, -1 do
		local category = Toggles.categories[index]
		if category.external and keep[category.externalID] == nil then
			tremove(Toggles.categories, index)
			for btnIndex, button in ipairs(Toggles.buttons) do
				if button.category == category then
					button:Hide()
					button.category = nil
					tremove(Toggles.buttons, btnIndex)
					Toggles.freeButtons = Toggles.freeButtons or {}
					tinsert(Toggles.freeButtons, button)
					break
				end
			end
		end
	end

	for _, ext in ipairs(roots) do
		local category = Toggles.FindExternalCategory(ext.id)
		if category ~= nil then
			Toggles.SyncExternalCategory(category, ext)
			for _, button in ipairs(Toggles.buttons) do
				if button.category == category then
					button.iconKey = nil
					Toggles.ApplyIcon(button)
					break
				end
			end
		else
			category = {}
			Toggles.SyncExternalCategory(category, ext)
			tinsert(Toggles.categories, category)
			if Toggles.content ~= nil then tinsert(Toggles.buttons, Toggles.CreateButton(category)) end
		end
	end

	Toggles.Layout()
end

function MapUtils:RegisterExternalPinToggle(ext)
	if ext == nil then return end
	local category = Toggles.FindExternalCategory(ext.id)
	if category ~= nil then
		Toggles.SyncExternalCategory(category, ext)
		for _, button in ipairs(Toggles.buttons) do
			if button.category == category then
				button.iconKey = nil
				Toggles.ApplyIcon(button)
				break
			end
		end

		Toggles.Layout()

		return
	end

	category = {}
	Toggles.SyncExternalCategory(category, ext)
	tinsert(Toggles.categories, category)
	if Toggles.content ~= nil then
		tinsert(Toggles.buttons, Toggles.CreateButton(category))
		Toggles.Layout()
	end
end

function MapUtils:UnregisterExternalPinToggle(id)
	local category, index = Toggles.FindExternalCategory(id)
	if category == nil then return end
	tremove(Toggles.categories, index)
	for btnIndex, button in ipairs(Toggles.buttons) do
		if button.category == category then
			button:Hide()
			button.category = nil
			tremove(Toggles.buttons, btnIndex)
			Toggles.freeButtons = Toggles.freeButtons or {}
			tinsert(Toggles.freeButtons, button)
			break
		end
	end

	Toggles.Layout()
end

function Toggles.RefreshCategory(category)
	if category.external then
		if MapUtils.NotifyExternalPinChange ~= nil then MapUtils:NotifyExternalPinChange(category.externalID) end
	elseif category.shared then
		MapUtils:RefreshPins()
		if MapUtils.RefreshInstanceMap ~= nil then MapUtils:RefreshInstanceMap() end
	elseif category.sync then
		MapUtils:RefreshLibraryBooks()
	else
		local refresh = MapUtils[category.refresh]
		if refresh ~= nil then refresh(MapUtils) end
	end
end

function Toggles.Apply(category, azeroth, value)
	if category.guild then
		MapUtils:SetGuildPinScopeShown(azeroth, value)

		return
	end

	if azeroth then
		MapUtils:SetPinAzerothShown(category.key, category.default, value)
		Toggles.RefreshCategory(category)

		return
	end

	MapUtils:KeepPinAzerothState(category.key, category.default)
	if category.shared then
		MapUtils:SetSharedOption(category.key, value)
	elseif category.sync then
		MapUtils.LibraryBooks.Set(category.key, value)
	else
		MapUtils:SetMapOption(category.key, value, function() Toggles.RefreshCategory(category) end)
	end
end

function Toggles.Set(category, azeroth, value)
	Toggles.Apply(category, azeroth, value)
	Notify.Show(Toggles.GetIconMarkup(category) .. Toggles.GetLabel(category), azeroth, value)
	Toggles.Refresh()
end

function Toggles.SetAllHidden(hidden)
	MapUtils:SetPinsHidden(hidden)
	for _, category in ipairs(Toggles.categories) do
		if Toggles.IsEnabled(category) then
			if category.guild then
				MapUtils:RefreshGuildMembers()
			else
				Toggles.RefreshCategory(category)
			end
		end
	end

	Notify.ShowText(Toggles.GetIconMarkup(Toggles.eye) .. MapUtils:Trans(Toggles.eye.label) .. ": " .. Toggles.GetStateText(not hidden))
	Toggles.Refresh()
end

function Toggles.Click(category, mouseButton)
	local azeroth = mouseButton == "RightButton" and not Toggles.IsZoneOnly(category)
	if category.all then
		Toggles.SetAllHidden(not MapUtils:ArePinsHidden())
	else
		Toggles.Set(category, azeroth, not Toggles.IsOn(category, azeroth))
	end
end

function Toggles.GetPlayerFaction()
	local faction = UnitFactionGroup("player")
	if MapUtils:IsSecret(faction) then return nil end

	return faction
end

function Toggles.GetFile(category)
	local faction = Toggles.GetPlayerFaction()
	if faction ~= nil and category.factionFile ~= nil and category.factionFile[faction] ~= nil then return category.factionFile[faction] end

	return category.file or "Interface\\Icons\\INV_Misc_QuestionMark"
end

function Toggles.GetIcon(category)
	local poiIcon = Toggles.GetPOIIcon(category)
	if poiIcon ~= nil and poiIcon.atlas ~= nil then return poiIcon.atlas, true end
	local atlasList = category.atlas
	local faction = Toggles.GetPlayerFaction()
	if faction ~= nil and category.factionAtlas ~= nil and category.factionAtlas[faction] ~= nil then atlasList = category.factionAtlas[faction] end
	if atlasList ~= nil and MapUtils.FindAtlas ~= nil then
		local atlas = MapUtils:FindAtlas(atlasList)
		if atlas ~= nil then return atlas, true end
	end

	return Toggles.GetFile(category), false
end

function Toggles.GetPOIIcon(category)
	if category.poiIcon == nil or MapUtils.AreaPOIs == nil then return nil end

	return MapUtils.AreaPOIs.GetIcon(category.poiIcon)
end

function Toggles.GetPOICoords(category)
	local icon = Toggles.GetPOIIcon(category)
	if icon == nil or icon.file == nil then return nil end

	return icon.file, icon.left, icon.right, icon.top, icon.bottom
end

function Toggles.GetIconMarkup(category)
	local markup = Toggles.GetBaseIconMarkup(category)
	local badge = Toggles.GetBadge(category)
	if badge == nil then return markup end
	local c = Toggles.badgeCoords

	return strtrim(markup) .. format("|T%s:%d:%d:0:0:64:64:%d:%d:%d:%d|t ", badge, Toggles.menuIcon, Toggles.menuIcon, c[1] * 64, c[2] * 64, c[3] * 64, c[4] * 64)
end

function Toggles.GetBaseIconMarkup(category)
	local poiFile, left, right, top, bottom = Toggles.GetPOICoords(category)
	if poiFile ~= nil then return format("|T%s:%d:%d:0:0:1024:1024:%d:%d:%d:%d|t ", poiFile, Toggles.menuIcon, Toggles.menuIcon, math.floor(left * 1024 + 0.5), math.floor(right * 1024 + 0.5), math.floor(top * 1024 + 0.5), math.floor(bottom * 1024 + 0.5)) end
	local icon, isAtlas = Toggles.GetIcon(category)
	if isAtlas then return format("|A:%s:%d:%d|a ", icon, Toggles.menuIcon, Toggles.menuIcon) end

	return format("|T%s:%d:%d|t ", icon, Toggles.menuIcon, Toggles.menuIcon)
end

function Toggles.GetIconTexture(category)
	local poiFile, left, right, top, bottom = Toggles.GetPOICoords(category)
	if poiFile ~= nil then return poiFile, left, right, top, bottom end
	local icon, isAtlas = Toggles.GetIcon(category)
	if isAtlas and C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil then
		local info = C_Texture.GetAtlasInfo(icon)
		local file = info and (info.file or info.filename)
		if file ~= nil then return file, info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord end
	end

	return Toggles.GetFile(category), 0, 1, 0, 1
end

function Toggles.GetStateText(on)
	if on then return "|cff20ff20" .. MapUtils:Trans("LID_STATUSSHOWN") .. "|r" end

	return "|cffff4040" .. MapUtils:Trans("LID_STATUSHIDDEN") .. "|r"
end

function MapUtils:RefreshPinToggles()
	Toggles.Layout()
end

function MapUtils:RefreshPinToggleIcons()
	Toggles.Refresh()
end

function Toggles.GetSubmenuNodes(category)
	if category == nil or category.getSubmenu == nil then return nil end
	local nodes = category.getSubmenu()
	if type(nodes) ~= "table" or #nodes == 0 then return nil end

	return nodes
end

function Toggles.GetNodeLabel(node)
	if node.external then return node.label or "" end

	return MapUtils:Trans(node.label)
end

function Toggles.GetNodeIconMarkup(node)
	if node.atlas ~= nil and MapUtils.FindAtlas ~= nil then
		local atlas = MapUtils:FindAtlas(node.atlas)
		if atlas ~= nil then return format("|A:%s:%d:%d|a ", atlas, Toggles.menuIcon, Toggles.menuIcon) end
	end

	if node.file ~= nil and node.file ~= "" then return format("|T%s:%d:%d|t ", node.file, Toggles.menuIcon, Toggles.menuIcon) end

	return ""
end

function Toggles.BuildSubmenuEntries(nodes)
	if type(nodes) ~= "table" or #nodes == 0 then return nil end
	local entries = {}
	for _, node in ipairs(nodes) do
		local cur = node
		local entry
		if cur.divider then
			entry = {["divider"] = true}
		elseif cur.hint then
			entry = {
				["title"] = true,
				["text"] = Toggles.GetNodeLabel(cur),
			}
		elseif cur.action then
			entry = {
				["text"] = Toggles.GetNodeIconMarkup(cur) .. Toggles.GetNodeLabel(cur),
				["keepOpen"] = true,
				["func"] = function(mouseButton)
					if cur.toggle ~= nil then cur.toggle(mouseButton) end

					return MenuResponse ~= nil and MenuResponse.Refresh or nil
				end,
			}
		else
			local text = Toggles.GetNodeIconMarkup(cur) .. Toggles.GetNodeLabel(cur)
			if cur.external and not cur.zoneOnly and cur.getChecked ~= nil then
				entry = {
					["text"] = text,
					["dual"] = true,
					["keepOpen"] = true,
					["zone"] = function() return cur.getChecked(false) == true end,
					["azeroth"] = function() return cur.getChecked(true) == true end,
					["func"] = function(mouseButton)
						if cur.toggle ~= nil then cur.toggle(mouseButton) end

						return MenuResponse ~= nil and MenuResponse.Refresh or nil
					end,
				}
			else
				entry = {
					["text"] = text,
					["keepOpen"] = true,
					["rightClick"] = cur.rightClick == true,
					["checked"] = function()
						if cur.getState ~= nil then return cur.getState() ~= "none" end
						if cur.getChecked ~= nil then return cur.getChecked(false) == true end

						return false
					end,
					["func"] = function(mouseButton)
						if cur.toggle ~= nil then cur.toggle(mouseButton) end

						return MenuResponse ~= nil and MenuResponse.Refresh or nil
					end,
				}
			end
		end

		if cur.children ~= nil and #cur.children > 0 then entry.children = Toggles.BuildSubmenuEntries(cur.children) end
		tinsert(entries, entry)
	end

	return entries
end

function Toggles.GetMenuEntry(category)
	if Toggles.IsZoneOnly(category) then
		return {
			["text"] = Toggles.GetIconMarkup(category) .. Toggles.GetLabel(category),
			["keepOpen"] = true,
			["checked"] = function() return Toggles.GetState(category, false) end,
			["func"] = function()
				Toggles.Click(category, "LeftButton")

				return MenuResponse ~= nil and MenuResponse.Refresh or nil
			end,
		}
	end

	return {
		["text"] = Toggles.GetIconMarkup(category) .. Toggles.GetLabel(category),
		["dual"] = true,
		["zone"] = function() return Toggles.GetState(category, false) end,
		["azeroth"] = function() return Toggles.GetState(category, true) end,
		["func"] = function(mouseButton) Toggles.Click(category, mouseButton) end,
	}
end

function MapUtils:GetPinToggleEntries()
	local entries = {
		{
			["title"] = true,
			["text"] = format("|cffffd100%s|r %s   |cffffd100%s|r %s", MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_ZONEMAP"), MapUtils:Trans("LID_RIGHTCLICK"), MapUtils:Trans("LID_AZEROTHMAP")),
		},
		Toggles.GetMenuEntry(Toggles.eye),
	}

	for _, category in ipairs(Toggles.categories) do
		if Toggles.IsEnabled(category) then
			local entry = Toggles.GetMenuEntry(category)
			local subNodes = Toggles.GetSubmenuNodes(category)
			if subNodes ~= nil then
				entry.children = Toggles.BuildSubmenuEntries(subNodes)
			elseif category.guild then
				entry.children = {
					{
						["text"] = MapUtils:Trans("LID_GUILDMEMBERZONES"),
						["checked"] = function() return MapUtils:GetConfig("GUILDMEMBERZONES", true) == true end,
						["func"] = function()
							MapUtils:SetGuildOption("GUILDMEMBERZONES", not MapUtils:GetConfig("GUILDMEMBERZONES", true))
						end,
					},
				}
			elseif category.community then
				entry.children = {
					{
						["text"] = MapUtils:Trans("LID_COMMUNITYMEMBERZONES"),
						["checked"] = function() return MapUtils:GetConfig("COMMUNITYMEMBERZONES", true) == true end,
						["func"] = function()
							MapUtils:SV(MAUTTAB, "COMMUNITYMEMBERZONES", not MapUtils:GetConfig("COMMUNITYMEMBERZONES", true))
							MapUtils:RefreshCommunityMembers()
						end,
					},
				}
			end

			tinsert(entries, entry)
		end
	end

	tinsert(entries, {["divider"] = true})
	tinsert(entries, {
		["text"] = MapUtils:Trans("LID_RESETPINTOGGLES"),
		["func"] = Toggles.ResetDefaults,
	})

	return entries
end

function Toggles.ResetDefaults()
	MAUTTAB = MAUTTAB or {}
	for _, category in ipairs(Toggles.categories) do
		if Toggles.IsAvailable(category) then
			if category.guild then
				MAUTTAB["GUILDMEMBERPINS_ZONE"] = nil
				MAUTTAB["GUILDMEMBERPINS_AZEROTH"] = nil
				MapUtils:SetGuildOption("GUILDMEMBERPINS", category.default)
			else
				if category.resetChildren ~= nil then category.resetChildren() end
				MAUTTAB[category.key .. "_AZEROTH"] = nil
				MAUTTAB[category.key] = category.default
				Toggles.Apply(category, false, category.default)
			end
		end
	end

	MapUtils:SetPinsHidden(false)
	Notify.ShowText(MapUtils:Trans("LID_RESETPINTOGGLESDONE"))
	Toggles.Refresh()
end

local Flyout = {
	levels = {},
	rowHeight = 20,
	dividerHeight = 8,
	hintHeight = 16,
	pad = 6,
	minWidth = 155,
	maxWidth = 300,
	closeDelay = 0.25,
	checkOn = "Interface\\Buttons\\UI-CheckBox-Check",
	checkBox = "Interface\\Buttons\\UI-CheckBox-Up",
	boxSize = 15,
	anchorButton = nil,
	openLeft = true,
	closeTimer = nil,
	watcher = nil,
}

Toggles.Flyout = Flyout
function Flyout.IsOpen()
	return Flyout.levels[1] ~= nil and Flyout.levels[1]:IsShown()
end

function Flyout.CloseFrom(startLevel)
	for index = startLevel, #Flyout.levels do
		local panel = Flyout.levels[index]
		if panel ~= nil then
			panel:Hide()
			panel.nodes = nil
			panel.activeRow = nil
		end
	end

	if startLevel <= 1 then
		Flyout.anchorButton = nil
		Flyout.closeTimer = nil
		if Flyout.watcher ~= nil then Flyout.watcher:Hide() end
	end
end

function Flyout.CloseAll()
	Flyout.CloseFrom(1)
end

function Flyout.IsMouseOver()
	if Flyout.anchorButton ~= nil and Flyout.anchorButton:IsShown() and Flyout.anchorButton:IsMouseOver() then return true end
	for _, panel in ipairs(Flyout.levels) do
		if panel ~= nil and panel:IsShown() and panel:IsMouseOver() then return true end
	end

	return false
end

function Flyout.IsCursorNear()
	if not Flyout.IsOpen() then return false end
	if Flyout.IsMouseOver() then return true end
	local cx, cy = GetCursorPosition()
	local margin = 12
	for _, panel in ipairs(Flyout.levels) do
		if panel ~= nil and panel:IsShown() and panel:GetLeft() ~= nil then
			local scale = panel:GetEffectiveScale()
			if scale ~= nil and scale > 0 then
				local x, y = cx / scale, cy / scale
				if x >= panel:GetLeft() - margin and x <= panel:GetRight() + margin and y >= panel:GetBottom() - margin and y <= panel:GetTop() + margin then return true end
			end
		end
	end

	return false
end

function Flyout.UpdateRowVisual(row)
	local node = row.node
	if node == nil then return end
	if node.divider then
		row:EnableMouse(false)
		row.divider:Show()
		row.box1:Hide()
		row.check1:Hide()
		row.box2:Hide()
		row.check2:Hide()
		row.label:Hide()
		row.arrow:Hide()

		return
	end

	row.divider:Hide()
	if node.hint then
		row:EnableMouse(false)
		row.box1:Hide()
		row.check1:Hide()
		row.box2:Hide()
		row.check2:Hide()
		row.arrow:Hide()
		row.label:Show()
		row.label:ClearAllPoints()
		row.label:SetPoint("LEFT", row, "LEFT", 8, 0)
		row.label:SetTextColor(0.68, 0.68, 0.72)

		return
	end

	if node.action then
		row:EnableMouse(true)
		row.box1:Hide()
		row.check1:Hide()
		row.box2:Hide()
		row.check2:Hide()
		row.label:Show()
		row.label:ClearAllPoints()
		row.label:SetPoint("LEFT", row, "LEFT", 8, 0)
		row.label:SetTextColor(1, 0.82, 0)

		return
	end

	row:EnableMouse(true)
	row.box1:Show()
	row.label:Show()
	row.label:SetTextColor(1, 1, 1)
	local isDual = node.external and not node.zoneOnly and node.getChecked ~= nil
	row.box2:SetShown(isDual)
	row.check2:SetShown(isDual)
	if isDual then
		row.check1:SetShown(node.getChecked(false) == true)
		row.check1:SetDesaturated(false)
		row.check1:SetAlpha(1)
		row.check2:SetShown(node.getChecked(true) == true)
	elseif node.getState ~= nil then
		local state = node.getState()
		row.check1:SetShown(state ~= "none")
		row.check1:SetDesaturated(state == "some")
		row.check1:SetAlpha(state == "some" and 0.55 or 1)
	elseif node.getChecked ~= nil then
		row.check1:SetShown(node.getChecked(false) == true)
		row.check1:SetDesaturated(false)
		row.check1:SetAlpha(1)
	else
		row.check1:Hide()
	end

	row.label:ClearAllPoints()
	if isDual then
		row.label:SetPoint("LEFT", row.box2, "RIGHT", 4, 0)
	else
		row.label:SetPoint("LEFT", row.box1, "RIGHT", 4, 0)
	end
end

function Flyout.RefreshAll()
	if not Flyout.IsOpen() then return end
	for _, panel in ipairs(Flyout.levels) do
		if panel ~= nil and panel:IsShown() then
			for _, row in ipairs(panel.rows) do
				if row:IsShown() and row.node ~= nil then Flyout.UpdateRowVisual(row) end
			end
		end
	end
end

local ShowFlyoutLevel

function Flyout.GetPanel(level)
	local panel = Flyout.levels[level]
	if panel ~= nil then return panel end
	panel = CreateFrame("Frame", nil, map)
	panel:SetFrameStrata("FULLSCREEN_DIALOG")
	panel:SetFrameLevel(300 + level * 10)
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	panel.bg = panel:CreateTexture(nil, "BACKGROUND")
	panel.bg:SetAllPoints(panel)
	panel.bg:SetColorTexture(0.06, 0.06, 0.08, 0.96)
	local edges = {
		{"TOPLEFT", "TOPRIGHT", 0, 1},
		{"BOTTOMLEFT", "BOTTOMRIGHT", 0, 1},
		{"TOPLEFT", "BOTTOMLEFT", 1, 0},
		{"TOPRIGHT", "BOTTOMRIGHT", 1, 0},
	}
	for _, edge in ipairs(edges) do
		local line = panel:CreateTexture(nil, "BORDER")
		line:SetPoint(edge[1], panel, edge[1])
		line:SetPoint(edge[2], panel, edge[2])
		if edge[3] > 0 then line:SetWidth(edge[3]) end
		if edge[4] > 0 then line:SetHeight(edge[4]) end
		line:SetColorTexture(0.45, 0.45, 0.5, 0.9)
	end

	panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	panel.title:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -Flyout.pad)
	panel.title:SetJustifyH("LEFT")
	panel.rows = {}
	panel:SetScript("OnEnter", function()
		if GameTooltip ~= nil and Flyout.anchorButton ~= nil and GameTooltip:IsOwned(Flyout.anchorButton) then GameTooltip:Hide() end
		Flyout.closeTimer = Flyout.closeDelay
	end)
	panel:Hide()
	Flyout.levels[level] = panel

	return panel
end

function Flyout.AcquireRow(panel, index)
	local row = panel.rows[index]
	if row ~= nil then return row end
	row = CreateFrame("Button", nil, panel)
	row:SetHeight(Flyout.rowHeight)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.highlight = row:CreateTexture(nil, "HIGHLIGHT")
	row.highlight:SetAllPoints(row)
	row.highlight:SetColorTexture(1, 1, 1, 0.14)
	row.divider = row:CreateTexture(nil, "ARTWORK")
	row.divider:SetHeight(1)
	row.divider:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.divider:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	row.divider:SetColorTexture(0.45, 0.45, 0.5, 0.7)
	row.divider:Hide()
	row.box1 = row:CreateTexture(nil, "ARTWORK", nil, 0)
	row.box1:SetSize(Flyout.boxSize, Flyout.boxSize)
	row.box1:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.box1:SetTexture(Flyout.checkBox)
	row.check1 = row:CreateTexture(nil, "ARTWORK", nil, 1)
	row.check1:SetAllPoints(row.box1)
	row.check1:SetTexture(Flyout.checkOn)
	row.box2 = row:CreateTexture(nil, "ARTWORK", nil, 0)
	row.box2:SetSize(Flyout.boxSize, Flyout.boxSize)
	row.box2:SetPoint("LEFT", row.box1, "RIGHT", 0, 0)
	row.box2:SetTexture(Flyout.checkBox)
	row.check2 = row:CreateTexture(nil, "ARTWORK", nil, 1)
	row.check2:SetAllPoints(row.box2)
	row.check2:SetTexture(Flyout.checkOn)
	row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.label:SetPoint("LEFT", row.box1, "RIGHT", 4, 0)
	row.label:SetJustifyH("LEFT")
	row.arrow = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.arrow:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	row.arrow:SetText(">")
	row:SetScript("OnEnter", function(sel)
		if GameTooltip ~= nil and Flyout.anchorButton ~= nil and GameTooltip:IsOwned(Flyout.anchorButton) then GameTooltip:Hide() end
		Flyout.closeTimer = Flyout.closeDelay
		local node = sel.node
		if node ~= nil and node.children ~= nil and #node.children > 0 then
			ShowFlyoutLevel(sel.level + 1, node.children, sel, nil)
		else
			Flyout.CloseFrom(sel.level + 1)
		end
	end)
	row:SetScript("OnClick", function(sel, mouseButton)
		local node = sel.node
		if node == nil or node.divider or node.hint then return end
		if node.toggle ~= nil then node.toggle(mouseButton) end
		Flyout.RefreshAll()
		Toggles.Refresh()
	end)
	panel.rows[index] = row

	return row
end

ShowFlyoutLevel = function(level, nodes, anchor, headerTitle)
	Flyout.CloseFrom(level + 1)
	if type(nodes) ~= "table" or #nodes == 0 then return end
	local panel = Flyout.GetPanel(level)
	panel.nodes = nodes
	local width = Flyout.minWidth
	local y = -Flyout.pad
	if headerTitle ~= nil and headerTitle ~= "" then
		panel.title:SetText(headerTitle)
		panel.title:Show()
		local tw = (panel.title:GetStringWidth() or 0) + 20
		if tw > width then width = tw end
		y = y - Flyout.rowHeight
	else
		panel.title:Hide()
	end

	for index, node in ipairs(nodes) do
		local row = Flyout.AcquireRow(panel, index)
		row.node = node
		row.level = level
		local height = node.divider and Flyout.dividerHeight or (node.hint and Flyout.hintHeight or Flyout.rowHeight)
		row:SetHeight(height)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", panel, "TOPLEFT", 2, y)
		row:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -2, y)
		local hasChildren = node.children ~= nil and #node.children > 0
		if not node.divider then
			row.label:SetText(node.hint and Toggles.GetNodeLabel(node) or (Toggles.GetNodeIconMarkup(node) .. Toggles.GetNodeLabel(node)))
		end

		row.arrow:SetShown(hasChildren)
		Flyout.UpdateRowVisual(row)
		if not node.divider then
			local leftPad
			if node.hint or node.action then
				leftPad = 8
			else
				local isDual = node.external and not node.zoneOnly and node.getChecked ~= nil
				leftPad = 6 + Flyout.boxSize * (isDual and 2 or 1) + 4
			end

			local rightPad = hasChildren and 22 or 10
			local tw = leftPad + (row.label:GetStringWidth() or 0) + rightPad
			if tw > width then width = tw end
		end

		row:Show()
		y = y - height
	end

	for index = #nodes + 1, #panel.rows do
		panel.rows[index]:Hide()
	end

	if width > Flyout.maxWidth then width = Flyout.maxWidth end
	panel:SetSize(width, math.max(Flyout.rowHeight, -y + Flyout.pad))
	panel:ClearAllPoints()
	local screenW = UIParent ~= nil and UIParent:GetWidth() or 1200
	local uiScale = UIParent ~= nil and UIParent:GetEffectiveScale() or 1
	local openLeft = Flyout.openLeft
	if anchor ~= nil and anchor.GetLeft ~= nil and anchor:GetLeft() ~= nil then
		local aScale = anchor.GetEffectiveScale ~= nil and anchor:GetEffectiveScale() or uiScale
		local pScale = panel.GetEffectiveScale ~= nil and panel:GetEffectiveScale() or uiScale
		local aLeft = anchor:GetLeft() * aScale / uiScale
		local aRight = anchor:GetRight() * aScale / uiScale
		local pWidth = width * pScale / uiScale
		if openLeft then
			if aLeft - pWidth - 6 < 0 then openLeft = false end
		else
			if aRight + pWidth + 6 > screenW then openLeft = true end
		end

		if openLeft then
			panel:SetPoint("TOPRIGHT", anchor, "TOPLEFT", level == 1 and -4 or -2, Flyout.pad)
		else
			panel:SetPoint("TOPLEFT", anchor, "TOPRIGHT", level == 1 and 4 or 2, Flyout.pad)
		end
	end

	panel:Show()
end

function Flyout.EnsureWatcher()
	if Flyout.watcher ~= nil then return end
	local watcher = CreateFrame("Frame", nil, map)
	watcher:Hide()
	watcher:SetScript("OnUpdate", function(_, elapsed)
		if not Flyout.IsOpen() or Widgets.IsEditing() then
			Flyout.CloseAll()

			return
		end

		if Flyout.IsCursorNear() then
			Flyout.closeTimer = Flyout.closeDelay
		else
			Flyout.closeTimer = (Flyout.closeTimer or 0) - elapsed
			if Flyout.closeTimer <= 0 then Flyout.CloseAll() end
		end
	end)
	Flyout.watcher = watcher
	map:HookScript("OnHide", Flyout.CloseAll)
end

function Flyout.OpenForButton(button)
	if Widgets.IsEditing() or button == nil then return end
	local nodes = Toggles.GetSubmenuNodes(button.category)
	if nodes == nil then
		Flyout.CloseAll()

		return
	end

	Flyout.EnsureWatcher()
	Flyout.anchorButton = button
	Flyout.closeTimer = Flyout.closeDelay
	local screenW = UIParent ~= nil and UIParent:GetWidth() or 1200
	local uiScale = UIParent ~= nil and UIParent:GetEffectiveScale() or 1
	local bScale = button.GetEffectiveScale ~= nil and button:GetEffectiveScale() or uiScale
	local bx = button.GetRight ~= nil and button:GetRight() ~= nil and (button:GetRight() * bScale / uiScale) or screenW
	Flyout.openLeft = bx > screenW * 0.5
	ShowFlyoutLevel(1, nodes, button, Toggles.GetLabel(button.category))
	Flyout.watcher:Show()
end

function Toggles.ShowTooltip(button)
	local category = button.category
	local hasSub = Toggles.GetSubmenuNodes(category) ~= nil
	GameTooltip:SetOwner(button, hasSub and "ANCHOR_TOP" or "ANCHOR_LEFT")
	GameTooltip:SetText(Toggles.GetLabel(category))
	if category.all then
		GameTooltip:AddDoubleLine(format("|cffffd100%s|r", MapUtils:Trans("LID_LEFTCLICK")), Toggles.GetStateText(Toggles.GetState(category, false)), 1, 1, 1)
		GameTooltip:Show()

		return
	end

	if Toggles.IsZoneOnly(category) then
		GameTooltip:AddDoubleLine(format("|cffffd100%s|r  %s", MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_ZONEMAP")), Toggles.GetStateText(Toggles.GetState(category, false)), 1, 1, 1)
		GameTooltip:Show()

		return
	end

	GameTooltip:AddDoubleLine(format("|cffffd100%s|r  %s", MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_ZONEMAP")), Toggles.GetStateText(Toggles.GetState(category, false)), 1, 1, 1)
	GameTooltip:AddDoubleLine(format("|cffffd100%s|r  %s", MapUtils:Trans("LID_RIGHTCLICK"), MapUtils:Trans("LID_AZEROTHMAP")), Toggles.GetStateText(Toggles.GetState(category, true)), 1, 1, 1)
	GameTooltip:Show()
end

function Toggles.CreateHalf(button, left)
	local inset = Toggles.iconInset
	local texture = button:CreateTexture(nil, "ARTWORK")
	if left then
		texture:SetPoint("TOPLEFT", button, "TOPLEFT", inset, -inset)
		texture:SetPoint("BOTTOMRIGHT", button, "BOTTOM", 0, inset)
	else
		texture:SetPoint("TOPLEFT", button, "TOP", 0, -inset)
		texture:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -inset, inset)
	end

	return texture
end

function Toggles.CreateGlow(button)
	if DoesTemplateExist ~= nil and DoesTemplateExist(Toggles.glowTemplate) then
		local alert = CreateFrame("Frame", nil, button, Toggles.glowTemplate)
		alert:SetSize(Toggles.size * Toggles.glowScale, Toggles.size * Toggles.glowScale)
		alert:SetPoint("CENTER", button, "CENTER", 0, 0)
		alert:SetFrameLevel(button:GetFrameLevel() + 1)
		alert:EnableMouse(false)
		if alert.ProcLoop ~= nil then
			alert:HookScript("OnShow", function(self) if not self.ProcLoop:IsPlaying() then self.ProcLoop:Play() end end)
			alert:HookScript("OnHide", function(self) self.ProcLoop:Stop() end)
		end

		return alert
	end

	return Toggles.CreateOutline(button)
end

function Toggles.CreateOutline(button)
	local glow = CreateFrame("Frame", nil, button)
	glow:SetAllPoints(button)
	glow:SetFrameLevel(button:GetFrameLevel() + 1)
	glow:EnableMouse(false)
	local color = Toggles.glowColor
	for index, layer in ipairs(Toggles.glowLayers) do
		local offset, alpha = layer[1], layer[2]
		for _, side in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
			local line = glow:CreateTexture(nil, "OVERLAY", nil, index)
			line:SetColorTexture(color[1], color[2], color[3], alpha)
			line:SetBlendMode("ADD")
			if side == "TOP" or side == "BOTTOM" then
				local y = side == "TOP" and offset or -offset
				line:SetPoint(side .. "LEFT", glow, side .. "LEFT", -offset, y)
				line:SetPoint(side .. "RIGHT", glow, side .. "RIGHT", offset, y)
				line:SetHeight(Toggles.glowThickness)
			else
				local x = side == "LEFT" and -offset or offset
				line:SetPoint("TOP" .. side, glow, "TOP" .. side, x, offset)
				line:SetPoint("BOTTOM" .. side, glow, "BOTTOM" .. side, x, -offset)
				line:SetWidth(Toggles.glowThickness)
			end
		end
	end

	return glow
end

function Toggles.GetBadge(category)
	if category.badge == nil then return nil end
	local faction = Toggles.GetPlayerFaction()
	if faction == nil then return nil end

	return category.badge[faction]
end

function Toggles.ApplyBadge(button)
	local file = Toggles.GetBadge(button.category)
	if file == nil then
		if button.badge ~= nil then button.badge:Hide() end

		return
	end
	if button.badge == nil then
		button.badge = button:CreateTexture(nil, "OVERLAY")
		button.badge:SetSize(Toggles.size * Toggles.badgeScale, Toggles.size * Toggles.badgeScale)
		button.badge:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
	end

	button.badge:SetTexture(file)
	button.badge:SetTexCoord(unpack(Toggles.badgeCoords))
	button.badge:Show()
end

function Toggles.ApplyIcon(button)
	local category = button.category
	Toggles.ApplyBadge(button)
	local file, l, r, t, b = Toggles.GetIconTexture(category)
	local key = format("%s|%s|%s|%s|%s", tostring(file), tostring(l), tostring(r), tostring(t), tostring(b))
	if button.iconKey == key then return end
	button.iconKey = key
	if category.offsetX ~= nil then
		local shift = -category.offsetX / (Toggles.size - Toggles.iconInset * 2) * (r - l)
		l, r = l + shift, r + shift
	end

	local middle = l + (r - l) / 2
	for _, part in ipairs({{button.left, l, middle}, {button.right, middle, r}, {button.full, l, r}}) do
		part[1]:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		part[1]:SetTexCoord(part[2], part[3], t, b)
	end
end

function Toggles.CreateButton(category)
	local free = Toggles.freeButtons
	local button = free ~= nil and tremove(free) or nil
	if button ~= nil then
		button.category = category
		button.iconKey = nil
		button.subDot:Hide()
		Toggles.ApplyIcon(button)
		button:Show()

		return button
	end

	button = CreateFrame("Button", nil, Toggles.content)
	button:SetSize(Toggles.size, Toggles.size)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button.category = category
	button.left = Toggles.CreateHalf(button, true)
	button.right = Toggles.CreateHalf(button, false)
	button.full = button:CreateTexture(nil, "ARTWORK")
	button.full:SetPoint("TOPLEFT", button, "TOPLEFT", Toggles.iconInset, -Toggles.iconInset)
	button.full:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -Toggles.iconInset, Toggles.iconInset)
	Toggles.ApplyIcon(button)
	button.glow = Toggles.CreateGlow(button)
	button.subDot = button:CreateTexture(nil, "OVERLAY", nil, 2)
	button.subDot:SetSize(4, 4)
	button.subDot:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
	button.subDot:SetColorTexture(1, 0.82, 0, 0.95)
	button.subDot:Hide()
	button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	button:SetScript("OnClick", function(self, mouseButton)
		Toggles.Click(self.category, mouseButton)
		Toggles.ShowTooltip(self)
		if Toggles.Flyout.IsOpen() then Toggles.Flyout.RefreshAll() end
	end)

	button:SetScript("OnEnter", function(self)
		Toggles.Flyout.OpenForButton(self)
		Toggles.ShowTooltip(self)
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)

	return button
end

function Toggles.GetFactionTint(category)
	if not category.factionTint or UnitFactionGroup == nil then return nil end
	local faction = UnitFactionGroup("player")
	if issecretvalue ~= nil and issecretvalue(faction) then return nil end
	if faction ~= "Alliance" and faction ~= "Horde" then return nil end
	if MapUtils.AreaPOIs ~= nil and MapUtils.AreaPOIs.GetFactionColor ~= nil then
		return MapUtils.AreaPOIs.GetFactionColor(faction)
	end
	if faction == "Horde" then return {1, 0.24, 0.22} end

	return {0.28, 0.62, 1}
end

function Toggles.SetHalf(texture, on, tint)
	if tint ~= nil then
		texture:SetDesaturated(true)
		if on then
			texture:SetVertexColor(tint[1], tint[2], tint[3], 1)
		else
			texture:SetVertexColor(1, 1, 1, 1)
		end
	else
		texture:SetDesaturated(not on)
		texture:SetVertexColor(1, 1, 1, 1)
	end
	texture:SetAlpha(on and 1 or Toggles.offAlpha)
end

function Toggles.Refresh()
	if Toggles.eyeButton == nil then return end
	local list = {Toggles.eyeButton}
	for _, button in ipairs(Toggles.buttons) do
		tinsert(list, button)
	end

	local glow = MapUtils:GetMapEditIconStyle(Toggles.element) == "GLOW"
	for _, button in ipairs(list) do
		local zone, azeroth = Toggles.GetState(button.category, false), Toggles.GetState(button.category, true)
		local whole = glow or Toggles.IsZoneOnly(button.category)
		local tint = Toggles.GetFactionTint(button.category)
		if button.category.poiIcon ~= nil then Toggles.ApplyIcon(button) end
		button.left:SetShown(not whole)
		button.right:SetShown(not whole)
		button.full:SetShown(whole)
		button.glow:SetShown(glow and azeroth)
		if button.badge ~= nil then Toggles.SetHalf(button.badge, zone or azeroth) end
		if button.subDot ~= nil then button.subDot:SetShown(Toggles.GetSubmenuNodes(button.category) ~= nil) end
		if whole then
			Toggles.SetHalf(button.full, zone, tint)
		else
			Toggles.SetHalf(button.left, zone, tint)
			Toggles.SetHalf(button.right, azeroth, tint)
		end
	end

	Toggles.Flyout.RefreshAll()
end

function Toggles.GetStyle()
	return MapUtils:GetMapEditStyle(Toggles.element)
end

function Toggles.IsCollapsed()
	return Toggles.GetStyle() == "COLLAPSE" and MapUtils:GetConfig("TOGGLEWIDGET_COLLAPSED", false) == true
end

function Toggles.ShowCollapseTooltip(button)
	GameTooltip:SetOwner(button, "ANCHOR_LEFT")
	GameTooltip:SetText(MapUtils:Trans(Toggles.IsCollapsed() and "LID_EXPAND" or "LID_COLLAPSE"))
	GameTooltip:Show()
end

function Toggles.CreateCollapseButton()
	local button = CreateFrame("Button", nil, Toggles.content)
	button:SetSize(Toggles.size, Toggles.size)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)
	button.icon:SetSize(Toggles.size - 2, Toggles.size - 2)
	button:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
	button:SetScript("OnClick", function(self)
		MAUTTAB = MAUTTAB or {}
		MapUtils:SV(MAUTTAB, "TOGGLEWIDGET_COLLAPSED", not Toggles.IsCollapsed())
		Toggles.Layout()
		Toggles.ShowCollapseTooltip(self)
	end)

	button:SetScript("OnEnter", Toggles.ShowCollapseTooltip)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)

	return button
end

function Toggles.GetVisibleButtons()
	local list = {}
	local collapsible = Toggles.GetStyle() == "COLLAPSE"
	local expanded = not Toggles.IsCollapsed()
	Toggles.collapseButton:SetShown(collapsible)
	Toggles.collapseButton.icon:SetTexture(expanded and Toggles.collapseIcon or Toggles.expandIcon)
	if collapsible then tinsert(list, Toggles.collapseButton) end
	Toggles.eyeButton:SetShown(expanded)
	if expanded then tinsert(list, Toggles.eyeButton) end
	for _, button in ipairs(Toggles.buttons) do
		local shown = expanded and Toggles.IsEnabled(button.category)
		button:SetShown(shown)
		if shown then tinsert(list, button) end
	end

	return list
end

function Toggles.IsNear()
	if Toggles.Flyout ~= nil and Toggles.Flyout.IsCursorNear() then return true end
	local frame = Toggles.frame
	local left, right, bottom, top = frame:GetLeft(), frame:GetRight(), frame:GetBottom(), frame:GetTop()
	if left == nil then return false end
	local scale = frame:GetEffectiveScale()
	local x, y = GetCursorPosition()
	x, y = x / scale, y / scale
	local margin = Toggles.hoverMargin
	if not Toggles.open then
		local edge = Toggles.edge
		if edge == "RIGHT" then
			left = right - margin
		elseif edge == "LEFT" then
			right = left + margin
		elseif edge == "TOP" then
			bottom = top - margin
		else
			top = bottom + margin
		end
	end

	return x >= left - margin and x <= right + margin and y >= bottom - margin and y <= top + margin
end

function Toggles.ApplySlide()
	local frame, content = Toggles.frame, Toggles.content
	local progress = Toggles.progress
	local dx, dy = 0, 0
	if Toggles.edge ~= nil then
		local hidden = 1 - progress
		if Toggles.edge == "RIGHT" then
			dx = frame:GetWidth() * hidden
		elseif Toggles.edge == "LEFT" then
			dx = -frame:GetWidth() * hidden
		elseif Toggles.edge == "TOP" then
			dy = frame:GetHeight() * hidden
		else
			dy = -frame:GetHeight() * hidden
		end
	end

	content:ClearAllPoints()
	content:SetPoint("TOPLEFT", Toggles.clip, "TOPLEFT", dx, dy)
	content:SetAlpha(progress)
	content:SetShown(progress > 0)
	Toggles.handle:SetShown(Toggles.edge ~= nil and progress < 1)
	Toggles.handle:SetAlpha(1 - progress)
end

function Toggles.OnSlideUpdate(_, elapsed)
	if Toggles.edge == nil then return end
	local near = Widgets.IsEditing() or Toggles.IsNear()
	if near then
		Toggles.open = true
		Toggles.closeTimer = Toggles.closeDelay
	elseif Toggles.open then
		Toggles.closeTimer = (Toggles.closeTimer or 0) - elapsed
		if Toggles.closeTimer <= 0 then Toggles.open = false end
	end

	local target = Toggles.open and 1 or 0
	if Toggles.progress == target then return end
	local step = elapsed / Toggles.slideTime
	if target > Toggles.progress then
		Toggles.progress = math.min(target, Toggles.progress + step)
	else
		Toggles.progress = math.max(target, Toggles.progress - step)
	end

	Toggles.ApplySlide()
end

function Toggles.LayoutHandle(edge)
	local handle, frame = Toggles.handle, Toggles.frame
	handle:ClearAllPoints()
	if edge == nil then return end
	local size, inset = Toggles.handleSize, Toggles.handleInset
	if edge == "LEFT" or edge == "RIGHT" then
		handle:SetPoint("TOP" .. edge, frame, "TOP" .. edge, 0, -inset)
		handle:SetPoint("BOTTOM" .. edge, frame, "BOTTOM" .. edge, 0, inset)
		handle:SetWidth(size)
	else
		handle:SetPoint(edge .. "LEFT", frame, edge .. "LEFT", inset, 0)
		handle:SetPoint(edge .. "RIGHT", frame, edge .. "RIGHT", -inset, 0)
		handle:SetHeight(size)
	end
end

function Toggles.GetAvailableSpan(vertical, sidebar)
	local container = map.ScrollContainer
	local frame = Toggles.frame
	if container == nil or frame == nil then return nil end
	local cw, ch = container:GetWidth(), container:GetHeight()
	if cw == nil or ch == nil or cw <= 0 or ch <= 0 then return nil end
	local cScale = container.GetEffectiveScale ~= nil and container:GetEffectiveScale() or 0
	local fScale = frame.GetEffectiveScale ~= nil and frame:GetEffectiveScale() or 0
	local ratio = cScale > 0 and fScale > 0 and (fScale / cScale) or (frame:GetScale() or 1)
	if ratio <= 0 then ratio = 1 end
	local margin = sidebar and 0 or Widgets.inset
	local point = MapUtils:GetConfig("TOGGLEWIDGET_POINT", nil)
	local span
	if point == nil then
		span = (vertical and ch or cw) - margin * 2
	elseif vertical then
		local y = MapUtils:GetConfig("TOGGLEWIDGET_Y", 1)
		if point:find("TOP", 1, true) ~= nil then
			span = y * ch - margin
		elseif point:find("BOTTOM", 1, true) ~= nil then
			span = (1 - y) * ch - margin
		else
			span = math.min(y, 1 - y) * 2 * ch - margin * 2
		end
	else
		local x = MapUtils:GetConfig("TOGGLEWIDGET_X", 1)
		if point:find("LEFT", 1, true) ~= nil then
			span = (1 - x) * cw - margin
		elseif point:find("RIGHT", 1, true) ~= nil then
			span = x * cw - margin
		else
			span = math.min(x, 1 - x) * 2 * cw - margin * 2
		end
	end

	return span / ratio
end

function Toggles.Layout()
	local frame = Toggles.frame
	if frame == nil then return end
	local sidebar = Toggles.GetStyle() == "SIDEBAR"
	local edge = sidebar and MapUtils:GetMapEditEdge(Toggles.element) or nil
	local vertical = MapUtils:GetMapEditOrientation(Toggles.element) ~= "HORIZONTAL"
	if sidebar then vertical = edge == "LEFT" or edge == "RIGHT" end
	local pad = sidebar and Toggles.sidebarPad or 0
	local list = Toggles.GetVisibleButtons()
	local count = math.max(#list, 1)
	local step = Toggles.size + Toggles.gap
	local avail = Toggles.GetAvailableSpan(vertical, sidebar)
	local perLine = avail ~= nil and math.max(1, math.floor((avail - pad * 2 + Toggles.gap) / step)) or count
	local lines = math.max(1, math.ceil(count / perLine))
	local inLine = math.min(count, perLine)
	local point = MapUtils:GetConfig("TOGGLEWIDGET_POINT", nil)
	local align = MapUtils.GetMapEditAlign ~= nil and MapUtils:GetMapEditAlign(Toggles.element) or Toggles.element.defaultAlign
	local fromRight = vertical and (edge == "RIGHT" or (edge == nil and align == "RIGHT"))
	local fromBottom = not vertical and (edge == "BOTTOM" or (edge == nil and point ~= nil and point:find("BOTTOM", 1, true) ~= nil))
	local anchor = (fromBottom and "BOTTOM" or "TOP") .. (fromRight and "RIGHT" or "LEFT")
	for index, button in ipairs(list) do
		local lineIndex = math.floor((index - 1) / perLine)
		local slotIndex = (index - 1) % perLine
		local col = vertical and lineIndex or slotIndex
		local row = vertical and slotIndex or lineIndex
		local x = pad + col * step
		local y = pad + row * step
		button:ClearAllPoints()
		button:SetPoint(anchor, Toggles.content, anchor, fromRight and -x or x, fromBottom and y or -y)
	end

	local length = inLine * Toggles.size + (inLine - 1) * Toggles.gap + pad * 2
	local depth = lines * Toggles.size + (lines - 1) * Toggles.gap + pad * 2
	if vertical then
		frame:SetSize(depth, length)
	else
		frame:SetSize(length, depth)
	end

	Toggles.content:SetSize(frame:GetSize())
	Toggles.content.bg:SetShown(sidebar)
	Toggles.edge = edge
	if Toggles.clip ~= nil then Toggles.clip:SetScript("OnUpdate", edge ~= nil and Toggles.SlideUpdateFn or nil) end
	Toggles.LayoutHandle(edge)
	if edge == nil or Widgets.IsEditing() then
		Toggles.open = edge ~= nil
		Toggles.progress = 1
	end

	Toggles.ApplySlide()
	frame:SetShown(MapUtils:IsMapEditElementVisible(Toggles.element))
	Toggles.Refresh()
end

function Toggles.SlideUpdateFn(self, elapsed)
	Toggles.OnSlideUpdate(self, elapsed)
end

function Toggles.Create()
	Toggles.frame = Widgets.CreateFrame()
	Toggles.clip = CreateFrame("Frame", nil, Toggles.frame)
	Toggles.clip:SetAllPoints(Toggles.frame)
	if Toggles.clip.SetClipsChildren ~= nil then Toggles.clip:SetClipsChildren(true) end
	Toggles.content = CreateFrame("Frame", nil, Toggles.clip)
	Toggles.content.bg = Toggles.content:CreateTexture(nil, "BACKGROUND")
	Toggles.content.bg:SetAllPoints(Toggles.content)
	Toggles.content.bg:SetColorTexture(0, 0, 0, Toggles.sidebarAlpha)
	Toggles.handle = Toggles.frame:CreateTexture(nil, "OVERLAY")
	Toggles.handle:SetColorTexture(Toggles.handleColor[1], Toggles.handleColor[2], Toggles.handleColor[3], Toggles.handleColor[4])
	Toggles.progress = 1
	Toggles.element = {
		key = "TOGGLEWIDGET",
		title = "LID_TOGGLEWIDGET",
		frame = Toggles.frame,
		defaultPoint = {"TOPRIGHT", -Widgets.inset, -Widgets.inset},
		defaultAlign = "RIGHT",
		defaultOrientation = "VERTICAL",
		defaultEdge = "RIGHT",
		options = {
			orientation = true,
			scale = true,
			styles = true,
			iconStyles = true
		},
		OnLayout = Toggles.Layout,
		OnEditMode = Toggles.Layout,
	}

	Toggles.collapseButton = Toggles.CreateCollapseButton()
	Toggles.eyeButton = Toggles.CreateButton(Toggles.eye)
	if MapUtils.GetExternalPinCategories ~= nil then
		for _, ext in ipairs(MapUtils:GetExternalPinCategories()) do
			if Toggles.FindExternalCategory(ext.id) == nil then
				local category = {}
				Toggles.SyncExternalCategory(category, ext)
				tinsert(Toggles.categories, category)
			end
		end
	end

	for _, category in ipairs(Toggles.categories) do
		local create = category.external or Toggles.IsAvailable(category)
		if not create and category.dynamic then create = type(category.dynamic) ~= "function" or category.dynamic() end
		if create then tinsert(Toggles.buttons, Toggles.CreateButton(category)) end
	end

	MapUtils:RegisterMapEditElement(Toggles.element)
end

function Notify.Render(text)
	local frame = Notify.frame
	local align = MapUtils:GetMapEditAlign(Notify.element)
	local point = align == "CENTER" and "CENTER" or align
	frame.text:ClearAllPoints()
	frame.text:SetPoint(point, frame, point, 0, 0)
	frame.text:SetJustifyH(align)
	frame.text:SetText(text)
	frame:SetSize(math.max(frame.text:GetStringWidth(), Notify.minWidth), math.max(frame.text:GetStringHeight(), Notify.minHeight))
end

function Notify.Show(label, azeroth, value)
	local key = format("LID_NOTIFY%s%s", azeroth and "AZEROTH" or "ZONE", value and "SHOWN" or "HIDDEN")
	Notify.ShowText(MapUtils:Trans(key, nil, label))
end

function Notify.UpdateFn(self, elapsed)
	Notify.OnUpdate(self, elapsed)
end

function Notify.ShowText(text)
	if Notify.frame == nil or Widgets.IsEditing() then return end
	Notify.Render(text)
	Notify.remaining = Notify.holdTime + Notify.fadeTime
	Notify.frame.text:SetAlpha(1)
	Notify.frame:SetScript("OnUpdate", Notify.UpdateFn)
end

function Notify.OnUpdate(_, elapsed)
	if Notify.remaining == nil or Widgets.IsEditing() then
		if Notify.frame ~= nil then Notify.frame:SetScript("OnUpdate", nil) end

		return
	end

	Notify.remaining = Notify.remaining - elapsed
	if Notify.remaining <= 0 then
		Notify.remaining = nil
		Notify.frame.text:SetText("")
		Notify.frame:SetScript("OnUpdate", nil)

		return
	end

	Notify.frame.text:SetAlpha(math.min(1, Notify.remaining / Notify.fadeTime))
end

function Notify.Layout()
	local frame = Notify.frame
	if frame == nil then return end
	if Widgets.IsEditing() then
		Notify.remaining = nil
		frame:SetScript("OnUpdate", nil)
		frame.text:SetAlpha(1)
		Notify.Render(MapUtils:Trans("LID_NOTIFYWIDGET"))
	elseif Notify.remaining == nil then
		frame:SetScript("OnUpdate", nil)
		Notify.Render("")
	end

	frame:SetShown(MapUtils:IsMapEditElementVisible(Notify.element))
end

function Notify.Create()
	local frame = Widgets.CreateFrame()
	Notify.frame = frame
	frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	Notify.element = {
		key = "NOTIFYWIDGET",
		title = "LID_NOTIFYWIDGET",
		frame = frame,
		defaultPoint = {"TOP", 0, -Notify.top},
		defaultAlign = "CENTER",
		options = {
			align = true,
			scale = true
		},
		OnLayout = Notify.Layout,
		OnEditMode = Notify.Layout,
	}

	MapUtils:RegisterMapEditElement(Notify.element)
end

function Party.GetMembers()
	local members = {"player"}
	for i = 1, Party.maxMembers do
		local unit = "party" .. i
		if UnitExists(unit) then tinsert(members, unit) end
	end

	return members
end

function Party.ShowTooltip(button)
	local info = button.info
	if GameTooltip == nil or info == nil or button.unit == nil then return end
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	local c = info.color or {
		r = 1,
		g = 1,
		b = 1
	}

	GameTooltip:SetText(info.name or button.unit, c.r, c.g, c.b)
	if info.taxi then
		GameTooltip:AddLine(MapUtils:Trans("LID_ONTAXIFLIGHT"), 1, 0.82, 0)
	elseif info.ghost then
		GameTooltip:AddLine(MapUtils:Trans("LID_GHOST"), 0.72, 0.72, 0.72)
	elseif info.dead then
		GameTooltip:AddLine(DEAD or "Dead", 1, 0.25, 0.25)
	end

	if info.mapID ~= nil and C_Map ~= nil and C_Map.GetMapInfo ~= nil then
		local mapInfo = C_Map.GetMapInfo(info.mapID)
		if mapInfo ~= nil and mapInfo.name ~= nil then GameTooltip:AddLine(mapInfo.name, 0.85, 0.85, 0.85) end
	end

	Player.AddClickLines(button.unit)
	GameTooltip:Show()
end

function Party.OnClick(button, mouseButton)
	if button.unit == nil then return end
	if mouseButton == "RightButton" then
		MapUtils:SetFollowUnit(Player.followUnit ~= button.unit and button.unit or nil)
		if GameTooltip ~= nil and GameTooltip:IsOwned(button) then Party.ShowTooltip(button) end
	else
		MapUtils:CenterWorldMapOnUnit(button.unit)
	end
end

function Party.RefreshGlow()
	for _, button in ipairs(Party.buttons) do
		Player.SetGlow(button, button:IsShown() and button.unit ~= nil and button.unit == Player.followUnit)
	end
end

function Party.CreateButton()
	local button = CreateFrame("Button", nil, Party.frame)
	if MapUtils.CreatePartyPin ~= nil then
		button.pin = MapUtils:CreatePartyPin(button, Party.pinSize)
		button.pin:EnableMouse(false)
		button.pin:SetPoint("LEFT", button, "LEFT", 0, 0)
	end

	button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	Widgets.SetOutline(button.text)
	if button.pin ~= nil then
		button.text:SetPoint("LEFT", button.pin, "RIGHT", Party.pinGap, 0)
	else
		button.text:SetPoint("CENTER", button, "CENTER", 0, 0)
	end

	Player.CreateGlow(button, button.pin or button, Party.pinSize * Player.pinGlowScale)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:SetScript("OnClick", Party.OnClick)
	button:SetScript("OnEnter", Party.ShowTooltip)
	button:SetScript("OnLeave", function(self) if GameTooltip ~= nil and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)

	return button
end

function Party.GetButton(index)
	if Party.buttons[index] == nil then Party.buttons[index] = Party.CreateButton() end

	return Party.buttons[index]
end

function Party.GetEntry(unit)
	local mapID = MapUtils:GetUnitMapPosition(unit)
	local known = mapID ~= nil
	local info = MapUtils.GetPartyMemberInfo ~= nil and MapUtils:GetPartyMemberInfo(unit) or {}
	local color = info.color
	if color == nil then
		local _, class = UnitClass(unit)
		if class ~= nil and not MapUtils:IsSecret(class) and RAID_CLASS_COLORS ~= nil then color = RAID_CLASS_COLORS[class] end
	end

	if not known or color == nil then
		color = {
			r = Party.offColor[1],
			g = Party.offColor[2],
			b = Party.offColor[3]
		}
	end

	info.known = known
	info.mapID = mapID
	local name = info.name
	if name == nil then
		local raw = UnitName(unit)
		if not MapUtils:IsSecret(raw) and type(raw) == "string" and raw ~= "" then name = raw end
	end

	return name or unit, color, known, info
end

function Party.GetSample()
	local entries = {}
	for index, class in ipairs(Party.sampleClasses) do
		local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] or {
			r = 1,
			g = 1,
			b = 1
		}

		local racePair = Party.sampleRaces[index]
		local name = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class
		local info = {
			name = name,
			class = class,
			color = color,
			race = racePair and racePair[1] or "Human",
			sex = racePair and racePair[2] or 2,
			leader = index == 1,
			taxi = false,
			ghost = false,
			known = true,
			connected = true,
		}
		tinsert(entries, {nil, name, color, false, info})
	end

	return entries
end

function Party.Update(force)
	local frame = Party.frame
	if frame == nil then return end
	local entries = {}
	Player.SyncFollow()
	if Widgets.IsEditing() then
		entries = Party.GetSample()
	else
		for _, unit in ipairs(Party.GetMembers()) do
			local name, color, known, info = Party.GetEntry(unit)
			tinsert(entries, {unit, name, color, known, info})
		end
	end

	local align = MapUtils:GetMapEditAlign(Party.element)
	local vertical = MapUtils:GetMapEditOrientation(Party.element) ~= "HORIZONTAL"
	local keyParts = {align, tostring(vertical)}
	for _, entry in ipairs(entries) do
		local info = entry[5]
		tinsert(keyParts, format("%s:%s:%s:%s:%s:%s:%s:%s:%s", tostring(entry[1]), entry[2], tostring(entry[4]), tostring(info and info.taxi), tostring(info and info.ghost), tostring(info and info.dead), tostring(info and info.leader), tostring(info and info.race), tostring(info and info.sex)))
	end

	local key = table.concat(keyParts, "|")
	if not force and Party.key == key then return end
	Party.key = key
	Party.Layout(entries, align, vertical)
end

function Party.Layout(entries, align, vertical)
	local frame = Party.frame
	local side = align == "CENTER" and "" or align
	local width, height, previous = 0, 0, nil
	for index, button in ipairs(Party.buttons) do
		if index > #entries then button:Hide() end
	end

	for index, entry in ipairs(entries) do
		local button = Party.GetButton(index)
		button.unit = entry[1]
		button.info = entry[5]
		button.text:SetText(entry[2])
		button.text:SetTextColor(entry[3].r, entry[3].g, entry[3].b)
		button:SetEnabled(entry[1] ~= nil)
		if button.pin ~= nil and button.info ~= nil and MapUtils.ApplyPartyPin ~= nil then
			MapUtils:ApplyPartyPin(button.pin, button.info, Party.pinSize, 1)
			button.pin:SetAlpha((button.info.known ~= false and button.info.connected ~= false) and 1 or 0.55)
			button.pin:Show()
		end

		local textW, textH = button.text:GetStringWidth(), button.text:GetStringHeight()
		local w = button.pin ~= nil and (Party.pinSize + Party.pinGap + textW) or textW
		local h = button.pin ~= nil and math.max(Party.pinSize, textH) or textH
		button:SetSize(math.max(w, 1), math.max(h, 1))
		button:ClearAllPoints()
		if vertical then
			if previous == nil then
				button:SetPoint("TOP" .. side, frame, "TOP" .. side, 0, 0)
			else
				button:SetPoint("TOP" .. side, previous, "BOTTOM" .. side, 0, -Party.gap)
			end

			width = math.max(width, w)
			height = height + h + (previous and Party.gap or 0)
		else
			if previous == nil then
				button:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
			else
				button:SetPoint("LEFT", previous, "RIGHT", Party.rowGap, 0)
			end

			width = width + w + (previous and Party.rowGap or 0)
			height = math.max(height, h)
		end

		button:Show()
		previous = button
	end

	frame:SetSize(math.max(width, 1), math.max(height, 1))
	frame:SetShown(#entries > 0 and MapUtils:IsMapEditElementVisible(Party.element))
	Party.RefreshGlow()
end

local PARTY_UNITS = {
	player = true,
	party1 = true,
	party2 = true,
	party3 = true,
	party4 = true,
}
local PARTY_ROSTER_EVENTS = {"GROUP_ROSTER_UPDATE", "PARTY_MEMBERS_CHANGED"}
local PARTY_UNIT_EVENTS = {"UNIT_NAME_UPDATE", "UNIT_FLAGS", "UNIT_AURA", "UNIT_CONNECTION"}
local PARTY_UNIT_PAIRS = {{"player", "party1"}, {"party2", "party3"}, {"party4"}}

function Party.SyncUpdater()
	local events = Party.eventsFrame
	if events == nil then return end
	local active = map:IsShown() and (Widgets.IsEditing() or #Party.GetMembers() > 0)
	events:SetScript("OnUpdate", active and Party.profiledOnUpdate or nil)
end

function Party.SetEvents(active)
	local events = Party.eventsFrame
	if events == nil then return end
	if active == Party.eventsActive then
		Party.SyncUpdater()

		return
	end
	Party.eventsActive = active
	local unitFrames = Party.unitEventFrames
	if active then
		for _, event in ipairs(PARTY_ROSTER_EVENTS) do
			pcall(events.RegisterEvent, events, event)
		end

		if unitFrames ~= nil and unitFrames[1].RegisterUnitEvent ~= nil then
			for _, event in ipairs(PARTY_UNIT_EVENTS) do
				local okAll = true
				for i, pair in ipairs(PARTY_UNIT_PAIRS) do
					local ok
					if pair[2] ~= nil then
						ok = pcall(unitFrames[i].RegisterUnitEvent, unitFrames[i], event, pair[1], pair[2])
					else
						ok = pcall(unitFrames[i].RegisterUnitEvent, unitFrames[i], event, pair[1])
					end
					if not ok then okAll = false end
				end

				if not okAll then pcall(events.RegisterEvent, events, event) end
			end
		else
			for _, event in ipairs(PARTY_UNIT_EVENTS) do
				pcall(events.RegisterEvent, events, event)
			end
		end
	else
		events:UnregisterAllEvents()
		if unitFrames ~= nil then
			for i = 1, #unitFrames do
				unitFrames[i]:UnregisterAllEvents()
			end
		end

		Party.dirty = false
	end

	Party.SyncUpdater()
end

function Party.Create()
	Party.frame = Widgets.CreateFrame()
	Party.element = {
		key = "PARTYWIDGET",
		title = "LID_PARTYWIDGET",
		frame = Party.frame,
		defaultPoint = {"LEFT", Widgets.inset, 0},
		defaultAlign = "LEFT",
		defaultOrientation = "VERTICAL",
		options = {
			align = true,
			orientation = true,
			scale = true
		},
		OnLayout = function()
			Party.SyncUpdater()
			Party.Update(true)
		end,
		OnEditMode = function()
			Party.SyncUpdater()
			Party.Update(true)
		end,
	}

	MapUtils:RegisterMapEditElement(Party.element)
	local events = CreateFrame("Frame", nil, map)
	Party.eventsFrame = events
	Party.eventsActive = false
	Party.dirty = false
	local onPartyEvent = MapUtils.ProfileEvent("widgets party OnEvent", function(_, event, unit)
		if not map:IsShown() then return end
		if event == "GROUP_ROSTER_UPDATE" or event == "PARTY_MEMBERS_CHANGED" then
			Party.SyncUpdater()
			Party.dirty = true
			if #Party.GetMembers() == 0 then Party.Update(true) end
			return
		end

		if MapUtils:IsSecret(unit) or not PARTY_UNITS[unit] then return end
		Party.dirty = true
	end)
	events:SetScript("OnEvent", onPartyEvent)
	Party.unitEventFrames = {}
	for i = 1, #PARTY_UNIT_PAIRS do
		local uf = CreateFrame("Frame", nil, map)
		uf:SetScript("OnEvent", onPartyEvent)
		Party.unitEventFrames[i] = uf
	end

	local elapsed = 0
	Party.profiledOnUpdate = MapUtils.Profile("widgets party OnUpdate", function(_, delta)
		if not map:IsShown() then return end
		elapsed = elapsed + delta
		if not Party.dirty and elapsed < Party.interval then return end
		elapsed = 0
		Party.dirty = false
		Party.Update()
	end)
	if map:IsShown() then Party.SetEvents(true) end
end

function Player.AddClickLines(unit)
	local following = unit ~= nil and Player.followUnit == unit
	local state = following and "|cff20ff20" .. MapUtils:Trans("LID_STATUSON") .. "|r" or "|cffff4040" .. MapUtils:Trans("LID_STATUSOFF") .. "|r"
	GameTooltip:AddLine(" ")
	GameTooltip:AddDoubleLine(format("|cffffd100%s|r", MapUtils:Trans("LID_LEFTCLICK")), MapUtils:Trans("LID_CENTERMAP"), 1, 1, 1, 1, 1, 1)
	GameTooltip:AddDoubleLine(format("|cffffd100%s|r", MapUtils:Trans("LID_RIGHTCLICK")), format("%s: %s", MapUtils:Trans("LID_KEEPCENTERED"), state), 1, 1, 1, 1, 1, 1)
	GameTooltip:AddLine(MapUtils:Trans("LID_KEEPCENTEREDDESC"), 0.7, 0.7, 0.7, true)
end

function Player.ShowTooltip(button)
	GameTooltip:SetOwner(button, "ANCHOR_TOP")
	GameTooltip:SetText(MapUtils:Trans("LID_CENTERONPLAYER"))
	Player.AddClickLines("player")
	GameTooltip:Show()
end

function Player.CreateGlow(button, anchor, size)
	button.glow = button:CreateTexture(nil, "OVERLAY")
	button.glow:SetPoint("CENTER", anchor, "CENTER", 0, 0)
	button.glow:SetSize(size, size)
	button.glow:SetTexture(Player.glow)
	button.glow:SetBlendMode("ADD")
	button.glow:SetVertexColor(Player.glowColor[1], Player.glowColor[2], Player.glowColor[3])
	button.glow:Hide()
	button.pulse = button.glow:CreateAnimationGroup()
	button.pulse:SetLooping("BOUNCE")
	local fade = button.pulse:CreateAnimation("Alpha")
	fade:SetFromAlpha(1)
	fade:SetToAlpha(0.4)
	fade:SetDuration(0.8)
end

function Player.SetGlow(button, shown)
	if button == nil or button.glow == nil or button.glow:IsShown() == shown then return end
	button.glow:SetShown(shown)
	if shown then
		button.pulse:Play()
	else
		button.pulse:Stop()
	end
end

function Player.GetGUID(unit)
	local guid = UnitGUID ~= nil and UnitGUID(unit) or nil
	if guid == nil or MapUtils:IsSecret(guid) then return nil end

	return guid
end

function Player.GetName(unit)
	local name = UnitName ~= nil and UnitName(unit) or nil
	if name == nil or MapUtils:IsSecret(name) or type(name) ~= "string" or name == "" then return nil end

	return name
end

function Player.GetGroupUnits()
	local members = {"player"}
	local isRaid = IsInRaid ~= nil and IsInRaid()
	if isRaid then
		local count = GetNumGroupMembers ~= nil and GetNumGroupMembers() or 0
		if not MapUtils:IsSecret(count) and type(count) == "number" then
			for i = 1, count do
				local unit = "raid" .. i
				if UnitExists(unit) then tinsert(members, unit) end
			end
		end
	else
		for i = 1, Party.maxMembers do
			local unit = "party" .. i
			if UnitExists(unit) then tinsert(members, unit) end
		end
	end

	return members
end

function MapUtils:SetFollowUnit(unit)
	if unit ~= nil and not UnitExists(unit) then unit = nil end
	Player.followUnit = unit
	Player.followGUID = unit ~= nil and Player.GetGUID(unit) or nil
	Player.followName = unit ~= nil and Player.GetName(unit) or nil
	Player.elapsed = Player.followInterval
	if Player.ticker ~= nil then Player.ticker:SetShown(unit ~= nil) end
	Player.SetGlow(Player.button, unit == "player" and Player.frame ~= nil and Player.frame:IsShown())
	Party.RefreshGlow()
end

function MapUtils:GetFollowUnit()
	if Player.followUnit == nil or not map:IsShown() then return nil end

	return Player.followUnit
end

function MapUtils:IsFollowingPlayer()
	return MapUtils:GetFollowUnit() == "player"
end

function Player.SyncFollow()
	local unit = Player.followUnit
	if unit == nil or unit == "player" then return end
	local guid = Player.followGUID
	local fname = Player.followName
	local exists = UnitExists(unit)
	local curGUID = exists and Player.GetGUID(unit) or nil
	local curName = exists and Player.GetName(unit) or nil
	if curGUID ~= nil then
		if guid == nil then
			Player.followGUID = curGUID
			guid = curGUID
		end
		if curGUID == guid then
			if curName ~= nil then Player.followName = curName end
			return
		end
	elseif exists then
		if fname == nil or curName == nil or curName == fname then return end
	end

	local units = Player.GetGroupUnits()
	if guid ~= nil then
		for _, member in ipairs(units) do
			if Player.GetGUID(member) == guid then
				MapUtils:SetFollowUnit(member)

				return
			end
		end
	end

	if fname ~= nil then
		for _, member in ipairs(units) do
			if Player.GetName(member) == fname then
				MapUtils:SetFollowUnit(member)

				return
			end
		end
	end

	MapUtils:SetFollowUnit(nil)
end

function Player.OnClick(_, mouseButton)
	if mouseButton == "RightButton" then
		MapUtils:SetFollowUnit(Player.followUnit ~= "player" and "player" or nil)
		if GameTooltip:IsOwned(Player.button) then Player.ShowTooltip(Player.button) end
	else
		MapUtils:CenterWorldMapOnUnit("player")
	end
end

function Player.OnUpdate(_, delta)
	local unit = MapUtils:GetFollowUnit()
	if unit == nil then return end
	Player.elapsed = (Player.elapsed or 0) + delta
	if Player.elapsed < Player.followInterval then return end
	Player.elapsed = 0
	MapUtils:CenterWorldMapOnUnit(unit, true)
end

function Player.Layout()
	local frame = Player.frame
	if frame == nil then return end
	local visible = MapUtils:IsMapEditElementVisible(Player.element)
	frame:SetSize(Player.size, Player.size)
	frame:SetShown(visible)
	Player.SetGlow(Player.button, visible and Player.followUnit == "player")
end

function Player.Create()
	local frame = Widgets.CreateFrame()
	Player.frame = frame
	local button = CreateFrame("Button", nil, frame)
	button:SetAllPoints(frame)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints(button)
	button.icon:SetTexture(Player.icon)
	button:SetHighlightTexture(Player.icon, "ADD")
	Player.CreateGlow(button, button, Player.size * Player.glowScale)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:SetScript("OnClick", Player.OnClick)
	Player.ticker = CreateFrame("Frame", nil, map)
	Player.ticker:Hide()
	Player.ticker:SetScript("OnUpdate", MapUtils.Profile("widgets follow OnUpdate", Player.OnUpdate))
	button:SetScript("OnEnter", Player.ShowTooltip)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	Player.button = button
	Player.element = {
		key = "PLAYERWIDGET",
		title = "LID_PLAYERWIDGET",
		frame = frame,
		defaultShown = false,
		defaultPoint = {"BOTTOM", 0, Widgets.inset},
		defaultAlign = "CENTER",
		options = {
			scale = true
		},
		OnLayout = Player.Layout,
		OnEditMode = Player.Layout,
	}

	MapUtils:RegisterMapEditElement(Player.element)
end

function MapSettings.GetIcon(button)
	if button.key ~= "CITYMAPSTYLE" then return button.icon end
	if Toggles.GetPlayerFaction() == "Horde" then return MapSettings.hordeCityIcon end

	return button.icon
end

function MapSettings.ShowTooltip(button)
	GameTooltip:SetOwner(button, "ANCHOR_TOP")
	if button.key == nil then
		GameTooltip:SetText(MapUtils:Trans("LID_ONEMAP"))
		GameTooltip:AddDoubleLine(format("|cffffd100%s|r", MapUtils:Trans("LID_LEFTCLICK")), MapUtils:IsOneMap() and "|cff20ff20" .. MapUtils:Trans("LID_STATUSON") .. "|r" or "|cffff4040" .. MapUtils:Trans("LID_STATUSOFF") .. "|r", 1, 1, 1)
	else
		local current = MapUtils:GetMapStyleOption(button.key)
		GameTooltip:SetText(MapUtils:Trans(button.title))
		for _, entry in ipairs({{"LeftButton", "LID_LEFTCLICK"}, {"RightButton", "LID_RIGHTCLICK"}, {"MiddleButton", "LID_MIDDLECLICK"}}) do
			local style = MapSettings.styles[entry[1]]
			local shade = style == current and 0.2 or 1
			GameTooltip:AddDoubleLine(format("|cffffd100%s|r", MapUtils:Trans(entry[2])), MapUtils:Trans("LID_MAPSTYLE" .. style), 1, 1, 1, shade, 1, shade)
		end
	end

	GameTooltip:Show()
end

function MapSettings.OnClick(button, mouseButton)
	if InCombatLockdown() then return end
	if button.key == nil then
		if mouseButton == "LeftButton" then MapUtils:SetOneMapEnabled(not MapUtils:IsOneMap()) end
	else
		local style = MapSettings.styles[mouseButton]
		if style ~= nil then MapUtils:SetMapStyleOption(button.key, style) end
	end

	MapSettings.Refresh()
	if GameTooltip:IsOwned(button) then MapSettings.ShowTooltip(button) end
end

function MapSettings.Mask(owner, anchor, inset)
	if owner.CreateMaskTexture == nil then return nil end
	local mask = owner:CreateMaskTexture()
	mask:SetTexture(MapSettings.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetPoint("TOPLEFT", anchor, "TOPLEFT", inset, -inset)
	mask:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", -inset, inset)

	return mask
end

function MapSettings.Round(owner, anchor, inset, ...)
	local mask = MapSettings.Mask(owner, anchor, inset)
	if mask == nil then return end
	for _, texture in ipairs({...}) do
		texture:AddMaskTexture(mask)
	end
end

function MapSettings.CreateDot(button)
	local size = MapSettings.size * MapSettings.dotScale
	local dot = CreateFrame("Frame", nil, button)
	dot:SetSize(size, size)
	dot:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
	dot:SetFrameLevel(button:GetFrameLevel() + 2)
	dot.border = dot:CreateTexture(nil, "BACKGROUND")
	dot.border:SetAllPoints(dot)
	dot.border:SetColorTexture(0, 0, 0, 1)
	dot.left = dot:CreateTexture(nil, "ARTWORK")
	dot.left:SetPoint("TOPLEFT", dot, "TOPLEFT", 0, 0)
	dot.left:SetPoint("BOTTOMRIGHT", dot, "BOTTOM", 0, 0)
	dot.right = dot:CreateTexture(nil, "ARTWORK")
	dot.right:SetPoint("TOPLEFT", dot, "TOP", 0, 0)
	dot.right:SetPoint("BOTTOMRIGHT", dot, "BOTTOMRIGHT", 0, 0)
	MapSettings.Round(dot, dot, 0, dot.border)
	MapSettings.Round(dot, dot, 1, dot.left, dot.right)

	return dot
end

function MapSettings.CreateButton(key, icon, title)
	local button = CreateFrame("Button", nil, MapSettings.frame)
	button.key, button.icon, button.title = key, icon, title
	button:SetSize(MapSettings.size, MapSettings.size)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
	button.back = button:CreateTexture(nil, "BACKGROUND")
	button.back:SetAllPoints(button)
	button.back:SetColorTexture(0, 0, 0, 0.8)
	button.ring = button:CreateTexture(nil, "BORDER")
	button.ring:SetAllPoints(button)
	button.ring:SetColorTexture(unpack(MapSettings.ringColor))
	button.ring:Hide()
	button.texture = button:CreateTexture(nil, "ARTWORK")
	button.texture:SetPoint("TOPLEFT", button, "TOPLEFT", MapSettings.ringWidth, -MapSettings.ringWidth)
	button.texture:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -MapSettings.ringWidth, MapSettings.ringWidth)
	button.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button.hover = button:CreateTexture(nil, "HIGHLIGHT")
	button.hover:SetAllPoints(button)
	button.hover:SetColorTexture(1, 1, 1, 0.25)
	button.hover:SetBlendMode("ADD")
	MapSettings.Round(button, button, 0, button.back, button.ring, button.hover)
	MapSettings.Round(button, button, MapSettings.ringWidth, button.texture)
	if key ~= nil then button.dot = MapSettings.CreateDot(button) end
	button:SetScript("OnClick", MapSettings.OnClick)
	button:SetScript("OnEnter", MapSettings.ShowTooltip)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	tinsert(MapSettings.buttons, button)

	return button
end

function MapSettings.ApplyState(button)
	button.texture:SetTexture(MapSettings.GetIcon(button))
	if button.key == nil then
		local on = MapUtils:IsOneMap()
		button.texture:SetDesaturated(not on)
		button.texture:SetAlpha(on and 1 or Toggles.offAlpha)
		button.ring:SetShown(on)

		return
	end

	local style = MapUtils:GetMapStyleOption(button.key)
	local left = MapSettings.dotColors[style == "TERRAIN" and "TERRAIN" or (style == "RELIEF" or style == "MIX3D") and "RELIEF" or "MAP"]
	local right = MapSettings.dotColors[style == "MAP" and "MAP" or style == "RELIEF" and "RELIEF" or "TERRAIN"]
	button.dot.left:SetColorTexture(left[1], left[2], left[3], 1)
	button.dot.right:SetColorTexture(right[1], right[2], right[3], 1)
end

function MapSettings.Refresh()
	local frame = MapSettings.frame
	if frame == nil then return end
	local vertical = MapSettings.element ~= nil and MapUtils:GetMapEditOrientation(MapSettings.element) == "VERTICAL"
	local step = MapSettings.size + MapSettings.gap
	for index, button in ipairs(MapSettings.buttons) do
		MapSettings.ApplyState(button)
		button:ClearAllPoints()
		if vertical then
			button:SetPoint("TOP", frame, "TOP", 0, -(index - 1) * step)
		else
			button:SetPoint("LEFT", frame, "LEFT", (index - 1) * step, 0)
		end
	end

	local length = math.max(1, #MapSettings.buttons * step - MapSettings.gap)
	if vertical then
		frame:SetSize(MapSettings.size, length)
	else
		frame:SetSize(length, MapSettings.size)
	end
end

function MapUtils:RefreshMapSettingsWidget()
	MapSettings.Refresh()
end

function MapSettings.Layout()
	local frame = MapSettings.frame
	if frame == nil then return end
	MapSettings.Refresh()
	frame:SetShown(MapUtils:IsMapEditElementVisible(MapSettings.element))
end

function MapSettings.Create()
	MapSettings.frame = Widgets.CreateFrame()
	MapSettings.CreateButton(nil, MapSettings.oneMapIcon, "LID_ONEMAP")
	MapSettings.CreateButton("MAPSTYLE", MapSettings.zoneIcon, "LID_ZONEMAPSTYLE")
	MapSettings.CreateButton("CITYMAPSTYLE", MapSettings.allianceCityIcon, "LID_CITYMAPSTYLE")
	MapSettings.element = {
		key = "MAPSETTINGSWIDGET",
		title = "LID_MAPSETTINGSWIDGET",
		frame = MapSettings.frame,
		defaultPoint = {"TOPLEFT", Widgets.inset + MapSettings.blizzardButtonSpace, -Widgets.inset},
		defaultAlign = "LEFT",
		defaultOrientation = "HORIZONTAL",
		options = {
			orientation = true,
			scale = true
		},
		OnLayout = MapSettings.Layout,
		OnEditMode = MapSettings.Layout,
	}

	MapUtils:RegisterMapEditElement(MapSettings.element)
end

function Widgets.Init()
	if Widgets.ready or MapUtils.RegisterMapEditElement == nil or MapUtils.GetConfig == nil then return end
	Widgets.ready = true
	Toggles.Create()
	Notify.Create()
	Party.Create()
	Player.Create()
	MapSettings.Create()
	map:HookScript("OnShow", function()
		Toggles.Layout()
		MapSettings.Refresh()
		Party.SetEvents(true)
		Party.dirty = false
		Party.Update(true)
	end)
	map:HookScript("OnHide", function()
		Party.SetEvents(false)
	end)
end

Widgets.loader = CreateFrame("Frame")
Widgets.loader:RegisterEvent("PLAYER_LOGIN")
Widgets.loader:SetScript("OnEvent", function(self)
	self:UnregisterAllEvents()
	Widgets.Init()
end)
MapUtils.ProfileTable("Widgets", Widgets)
MapUtils.ProfileTable("Toggles", Toggles)
MapUtils.ProfileTable("Notify", Notify)
MapUtils.ProfileTable("Party", Party)
MapUtils.ProfileTable("Player", Player)
MapUtils.ProfileTable("MapSettings", MapSettings)
