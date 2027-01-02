local AddonName, MapUtils = ...
local map = WorldMapFrame
if map == nil then return end
local MapMenu = {
	circle = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
	circleSize = 14,
	navSize = 20,
	navGap = 8,
	buttonShift = 5,
	filterShift = 25,
	cogAtlas = "QuestLog-icon-setting",
	cogTexture = "Interface\\Buttons\\UI-OptionsButton",
	daylightDim = 0.78,
	daylightIcon = 0.55,
	boxTexture = "Interface\\Buttons\\UI-CheckBox-Up",
	checkTexture = "Interface\\Buttons\\UI-CheckBox-Check",
	boxSize = 18,
	offColor = {
		r = 0.5,
		g = 0.5,
		b = 0.5
	},
}

function MapMenu.Circle(color)
	local size = MapMenu.circleSize

	return format("|T%s:%d:%d:0:0:64:64:0:64:0:64:%d:%d:%d|t ", MapMenu.circle, size, size, color.r * 255, color.g * 255, color.b * 255)
end

function MapMenu.AddParty(entries)
	local first = true
	for i = 1, 4 do
		local unit = "party" .. i
		if UnitExists(unit) then
			if first then
				tinsert(entries, {["divider"] = true})
				first = false
			end

			local _, class = UnitClass(unit)
			if MapUtils:IsSecret(class) then class = nil end
			local name = UnitName(unit)
			if MapUtils:IsSecret(name) or type(name) ~= "string" or name == "" then name = unit end
			local color = class and RAID_CLASS_COLORS[class] or MapMenu.offColor
			tinsert(entries, {
				["text"] = MapMenu.Circle(color) .. name,
				["disabled"] = MapUtils:GetUnitMapPosition(unit) == nil,
				["func"] = function() MapUtils:CenterWorldMapOnUnit(unit) end,
			})
		end
	end
end

function MapMenu.AddPinToggles(entries)
	if MapUtils.GetPinToggleEntries == nil then return end
	local toggles = MapUtils:GetPinToggleEntries()
	if #toggles == 0 then return end
	tinsert(entries, {["divider"] = true})
	for _, entry in ipairs(toggles) do
		tinsert(entries, entry)
	end
end

function MapMenu.AddDiscoveryAreas(entries)
	if MapUtils.HasDiscoveryAreas == nil or not MapUtils:HasDiscoveryAreas() then return end
	local tintChoices = MapUtils.GetDiscoveryAreaTintChoices ~= nil and MapUtils:GetDiscoveryAreaTintChoices() or nil
	local children = nil
	if tintChoices ~= nil then
		children = {}
		for _, choice in ipairs(tintChoices) do
			local value = choice.value
			tinsert(children, {
				["text"] = choice.label,
				["radio"] = true,
				["keepOpen"] = true,
				["checked"] = function() return (type(MAUTTAB) == "table" and MAUTTAB["DISCOVERYAREATINT"] or "GOLD") == value end,
				["func"] = function()
					if type(MAUTTAB) ~= "table" then MAUTTAB = {} end
					MAUTTAB["DISCOVERYAREATINT"] = value
					if MapUtils.RefreshDiscoveryAreas ~= nil then MapUtils:RefreshDiscoveryAreas() end

					return MenuResponse ~= nil and MenuResponse.Refresh or nil
				end,
			})
		end
	end

	tinsert(entries, {
		["text"] = MapUtils:Trans("LID_DISCOVERYAREAS"),
		["keepOpen"] = true,
		["checked"] = function() return MapUtils.IsDiscoveryAreasEnabled ~= nil and MapUtils:IsDiscoveryAreasEnabled() end,
		["func"] = function()
			if type(MAUTTAB) ~= "table" then MAUTTAB = {} end
			MAUTTAB["DISCOVERYAREAS"] = MAUTTAB["DISCOVERYAREAS"] ~= true
			if MapUtils.RefreshDiscoveryAreas ~= nil then MapUtils:RefreshDiscoveryAreas() end

			return MenuResponse ~= nil and MenuResponse.Refresh or nil
		end,
		["children"] = children,
	})
end

function MapMenu.AddMap3DToggles(entries)
	if MapUtils.HasMap3DData == nil or not MapUtils:HasMap3DData() then return end
	if MapUtils.IsMap3DActiveStyle == nil or not MapUtils:IsMap3DActiveStyle(MapUtils:GetMapStyleOption("MAPSTYLE")) then return end
	tinsert(entries, {
		["text"] = MapUtils:Trans("LID_MAP3DTREES"),
		["keepOpen"] = true,
		["checked"] = function() return MapUtils:GetMap3DTreesMode() ~= "OFF" end,
		["func"] = function()
			MapUtils:ToggleMap3DTrees()

			return MenuResponse ~= nil and MenuResponse.Refresh or nil
		end,
	})
	tinsert(entries, {
		["text"] = MapUtils:Trans("LID_MAP3DROOFS"),
		["keepOpen"] = true,
		["checked"] = function() return MapUtils:GetMap3DRoofsMode() ~= "OFF" end,
		["func"] = function()
			MapUtils:ToggleMap3DRoofs()

			return MenuResponse ~= nil and MenuResponse.Refresh or nil
		end,
	})
	if MapUtils.IsMap3DWaterAnimated ~= nil then
		tinsert(entries, {
			["text"] = MapUtils:Trans("LID_MAP3DANIMATEWATER"),
			["keepOpen"] = true,
			["checked"] = function() return MapUtils:IsMap3DWaterAnimated() end,
			["func"] = function()
				MapUtils:ToggleMap3DWaterAnimation()

				return MenuResponse ~= nil and MenuResponse.Refresh or nil
			end,
		})
	end
	if MapUtils.GetMap3DTimeMode ~= nil then
		local timeChildren = {}
		for _, modeEntry in ipairs({
			{"STATIC", "LID_MAP3DTIMESTATIC"},
			{"SERVER", "LID_MAP3DTIMESERVER"},
			{"LOCAL", "LID_MAP3DTIMELOCAL"},
		}) do
			local modeVal = modeEntry[1]
			tinsert(timeChildren, {
				["text"] = MapUtils:Trans(modeEntry[2]),
				["radio"] = true,
				["keepOpen"] = true,
				["checked"] = function() return MapUtils:GetMap3DTimeMode() == modeVal end,
				["func"] = function()
					MapUtils:SetMap3DTimeMode(modeVal)

					return MenuResponse ~= nil and MenuResponse.Refresh or nil
				end,
			})
		end
		tinsert(timeChildren, {["divider"] = true})
		for _, preset in ipairs({
			{6, "LID_MAP3DTIMEDAWN"},
			{12, "LID_MAP3DTIMENOON"},
			{19, "LID_MAP3DTIMESUNSET"},
			{0, "LID_MAP3DTIMEMIDNIGHT"},
		}) do
			local presetHour = preset[1]
			tinsert(timeChildren, {
				["text"] = MapUtils:Trans(preset[2]),
				["radio"] = true,
				["keepOpen"] = true,
				["checked"] = function() return MapUtils:GetMap3DTimeMode() == "STATIC" and MapUtils:GetMap3DStaticTime() == presetHour end,
				["func"] = function()
					MAUTTAB = MAUTTAB or {}
					MAUTTAB["MAP3DTIMEMODE"] = "STATIC"
					MapUtils:SetMap3DStaticTime(presetHour)

					return MenuResponse ~= nil and MenuResponse.Refresh or nil
				end,
			})
		end
		tinsert(entries, {
			["text"] = MapUtils:Trans("LID_MAP3DTIMEMODE"),
			["children"] = timeChildren,
		})
	end
end

function MapMenu.GetEntries()
	local isInstanceMap = MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()
	local entries = {
		{
			["text"] = MapUtils:Trans("LID_EDITMODE"),
			["checked"] = function() return MapUtils.IsMapEditMode ~= nil and MapUtils:IsMapEditMode() end,
			["func"] = function() if MapUtils.SetMapEditMode ~= nil then MapUtils:SetMapEditMode(not MapUtils:IsMapEditMode()) end end,
		},
		{
			["text"] = MapUtils:Trans("LID_EDITMODEGRID"),
			["checked"] = function() return MapUtils.IsMapEditGrid ~= nil and MapUtils:IsMapEditGrid() end,
			["func"] = function() if MapUtils.SetMapEditGrid ~= nil then MapUtils:SetMapEditGrid(not MapUtils:IsMapEditGrid()) end end,
		},
	}

	if not isInstanceMap then
		MapMenu.AddDiscoveryAreas(entries)
		MapMenu.AddMap3DToggles(entries)
	end
	if MapUtils.ToggleIgnoredQuestsWindow ~= nil then
		local ignoredCount = MapUtils.GetIgnoredQuestCount ~= nil and MapUtils:GetIgnoredQuestCount() or 0
		local ignoredText = ignoredCount > 0 and format("%s (%d)", MapUtils:Trans("LID_IGNOREDQUESTS"), ignoredCount) or MapUtils:Trans("LID_IGNOREDQUESTS")
		tinsert(entries, {
			["text"] = ignoredText,
			["func"] = function() MapUtils:ToggleIgnoredQuestsWindow() end,
		})
	end

	tinsert(entries, {
		["text"] = MapUtils:Trans("LID_OPENSETTINGS"),
		["func"] = function() MapUtils:ToggleSettings() end,
	})

	if isInstanceMap and MapUtils.GetInstanceMapMenuEntries ~= nil then
		local instEntries = MapUtils:GetInstanceMapMenuEntries()
		if instEntries ~= nil and #instEntries > 0 then
			tinsert(entries, {["divider"] = true})
			for _, entry in ipairs(instEntries) do
				tinsert(entries, entry)
			end
		end
	else
		MapMenu.AddPinToggles(entries)
		MapMenu.AddParty(entries)
	end

	return entries
end

function MapMenu.InitDual(button, entry)
	local previous = nil
	for _, getter in ipairs({entry.zone, entry.azeroth}) do
		local box = button:AttachTexture()
		box:SetTexture(MapMenu.boxTexture)
		box:SetDrawLayer("ARTWORK", 0)
		box:SetSize(MapMenu.boxSize, MapMenu.boxSize)
		if previous == nil then
			box:SetPoint("LEFT", button, "LEFT", 0, 0)
		else
			box:SetPoint("LEFT", previous, "RIGHT", 0, 0)
		end

		if getter() then
			local check = button:AttachTexture()
			check:SetTexture(MapMenu.checkTexture)
			check:SetDrawLayer("ARTWORK", 1)
			check:SetAllPoints(box)
		end

		previous = box
	end

	if button.fontString ~= nil then
		button.fontString:ClearAllPoints()
		button.fontString:SetPoint("LEFT", previous, "RIGHT", 2, 0)
	end

	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
end

function MapMenu.ResetDual(button)
	button:RegisterForClicks("LeftButtonUp")
end

function MapMenu.AddModernDual(root, entry)
	local element = root:CreateButton(entry.text, function(_, inputData)
		entry.func(inputData and inputData.buttonName or "LeftButton")

		return MenuResponse ~= nil and MenuResponse.Refresh or nil
	end)

	element:AddInitializer(function(button) MapMenu.InitDual(button, entry) end)
	if element.AddResetter ~= nil then element:AddResetter(MapMenu.ResetDual) end

	return element
end

function MapMenu.GetDualText(entry)
	local parts = {}
	for _, getter in ipairs({entry.zone, entry.azeroth}) do
		tinsert(parts, format("|T%s:%d:%d|t", getter() and MapMenu.checkTexture or MapMenu.boxTexture, MapMenu.boxSize, MapMenu.boxSize))
	end

	return table.concat(parts) .. " " .. entry.text
end

function MapMenu.AddModernEntry(root, entry)
	if entry.divider then
		root:CreateDivider()

		return
	end

	if entry.title then
		root:CreateTitle(entry.text)

		return
	end

	local element = nil
	if entry.dual then
		element = MapMenu.AddModernDual(root, entry)
	elseif entry.checked ~= nil and entry.radio then
		element = root:CreateRadio(entry.text, entry.checked, entry.func)
	elseif entry.checked ~= nil then
		if entry.rightClick then
			element = root:CreateCheckbox(entry.text, entry.checked, function(_, inputData)
				return entry.func(inputData and inputData.buttonName or "LeftButton")
			end)
			element:AddInitializer(function(button) button:RegisterForClicks("LeftButtonUp", "RightButtonUp") end)
			if element.AddResetter ~= nil then element:AddResetter(MapMenu.ResetDual) end
		else
			element = root:CreateCheckbox(entry.text, entry.checked, entry.func)
		end
	else
		element = root:CreateButton(entry.text, entry.func)
	end

	if element ~= nil then
		if entry.disabled and element.SetEnabled ~= nil then element:SetEnabled(false) end
		if entry.children ~= nil then
			for _, child in ipairs(entry.children) do
				MapMenu.AddModernEntry(element, child)
			end
		end
	end
end

function MapMenu.Show(owner)
	MapUtils:ShowEntryMenu(owner, MapMenu.GetEntries())
end

function MapMenu.PrepareCustomEntries(entries)
	for _, entry in ipairs(entries) do
		if entry.dual and entry.getText == nil then entry.getText = MapMenu.GetDualText end
		if entry.children ~= nil then MapMenu.PrepareCustomEntries(entry.children) end
	end
end

function MapUtils:ShowEntryMenu(owner, entries)
	if MapUtils:IsGamepadUI() or MapUtils:IsForever() then
		MapMenu.PrepareCustomEntries(entries)
		MapUtils:ShowCustomContextMenu(owner, entries)

		return
	end

	if MenuUtil ~= nil and MenuUtil.CreateContextMenu ~= nil then
		MenuUtil.CreateContextMenu(owner, function(_, root)
			for _, entry in ipairs(entries) do
				MapMenu.AddModernEntry(root, entry)
			end
		end)

		return
	end

	if UIDropDownMenu_Initialize == nil or ToggleDropDownMenu == nil then return end
	if MapMenu.dropdown == nil then MapMenu.dropdown = CreateFrame("Frame", AddonName .. "MapMenu", UIParent, "UIDropDownMenuTemplate") end
	UIDropDownMenu_Initialize(MapMenu.dropdown, function(_, level, children)
		for _, entry in ipairs(children or entries) do
			local info = UIDropDownMenu_CreateInfo()
			info.notCheckable = entry.checked == nil
			if entry.checked ~= nil then
				info.checked = entry.checked()
				info.isNotRadio = not entry.radio
			end

			if entry.divider then
				info.text = ""
				info.disabled = true
			elseif entry.title then
				info.text = entry.text
				info.isTitle = true
				info.notCheckable = true
			elseif entry.dual then
				info.text = MapMenu.GetDualText(entry)
				info.notCheckable = true
				info.keepShownOnClick = true
				info.func = function() entry.func(GetMouseButtonClicked ~= nil and GetMouseButtonClicked() or "LeftButton") end
				info.hasArrow = entry.children ~= nil
				info.menuList = entry.children
			else
				info.text = entry.text
				info.func = entry.rightClick and function() entry.func(GetMouseButtonClicked ~= nil and GetMouseButtonClicked() or "LeftButton") end or entry.func
				info.disabled = entry.disabled
				info.keepShownOnClick = entry.keepOpen == true
				info.hasArrow = entry.children ~= nil
				info.menuList = entry.children
			end

			UIDropDownMenu_AddButton(info, level)
		end
	end, "MENU")

	ToggleDropDownMenu(1, nil, MapMenu.dropdown, owner, 0, 0)
end

local function SameOffset(a, b)
	return type(a) == "number" and type(b) == "number" and not MapUtils:AnySecret(a, b) and math.abs(a - b) < 0.5
end

function MapMenu.ApplyNavOffset(nav)
	if InCombatLockdown() and nav:IsProtected() then
		MapMenu.pendingLayout = true

		return
	end

	for index = 1, nav:GetNumPoints() do
		local point, relativeFrame, relativePoint, x, y = nav:GetPoint(index)
		if point == "BOTTOMRIGHT" or point == "TOPRIGHT" or point == "RIGHT" then
			if type(x) ~= "number" or MapUtils:IsSecret(x) then return end
			if relativeFrame ~= MapMenu.navAnchorFrame or not SameOffset(x, MapMenu.navWrittenX) then
				MapMenu.navRightOffset = x
				MapMenu.navAnchorFrame = relativeFrame
			end

			local targetX = (MapMenu.navRightOffset or x) - MapMenu.navSize - MapMenu.navGap
			if not SameOffset(x, targetX) then
				nav:SetPoint(point, relativeFrame, relativePoint, targetX, y)
				local _, _, _, actualX = nav:GetPoint(index)
				MapMenu.navWrittenX = type(actualX) == "number" and not MapUtils:IsSecret(actualX) and actualX or targetX
			else
				MapMenu.navWrittenX = x
			end

			return
		end
	end
end

function MapMenu.ApplyFilterOffset()
	local filter = map.WorldMapTrackingOptionsButton
	if filter == nil or filter:GetNumPoints() ~= 1 then return end
	if InCombatLockdown() and filter:IsProtected() then
		MapMenu.pendingLayout = true

		return
	end

	local point, relativeFrame, relativePoint, x, y = filter:GetPoint(1)
	if type(x) ~= "number" or MapUtils:IsSecret(x) then return end
	if relativeFrame ~= MapMenu.filterAnchorFrame or not SameOffset(x, MapMenu.filterWrittenX) then
		MapMenu.filterOffset = x
		MapMenu.filterAnchorFrame = relativeFrame
	end

	local targetX = (MapMenu.filterOffset or x) + MapMenu.filterShift
	if not SameOffset(x, targetX) then
		filter:SetPoint(point, relativeFrame, relativePoint, targetX, y)
		local _, _, _, actualX = filter:GetPoint(1)
		MapMenu.filterWrittenX = type(actualX) == "number" and not MapUtils:IsSecret(actualX) and actualX or targetX
	else
		MapMenu.filterWrittenX = x
	end
end

function MapMenu.RestoreFilter()
	local filter = map.WorldMapTrackingOptionsButton
	if MapMenu.filterOffset == nil or filter == nil or filter:GetNumPoints() ~= 1 then return end
	if InCombatLockdown() and filter:IsProtected() then
		MapMenu.pendingLayout = true

		return
	end

	local point, relativeFrame, relativePoint, _, y = filter:GetPoint(1)
	filter:SetPoint(point, relativeFrame, relativePoint, MapMenu.filterOffset, y)
	MapMenu.filterOffset = nil
	MapMenu.filterWrittenX = nil
	MapMenu.filterAnchorFrame = nil
end

function MapMenu.ReserveNav()
	local nav = map.NavBar
	local button = MapMenu.button
	if not MapMenu.daylightLayout or MapMenu.reserving or nav == nil or button == nil then return end
	if InCombatLockdown() and nav:IsProtected() then
		MapMenu.pendingLayout = true

		return
	end

	if map.QuestLog ~= nil and map.QuestLog:IsShown() then return end
	local gap = MapUtils:GetWorldMapBoxGap()
	local reserve = button:GetWidth() + MapMenu.navGap + gap
	for index = 1, nav:GetNumPoints() do
		local point, relativeFrame, relativePoint, x, y = nav:GetPoint(index)
		if point == "BOTTOMRIGHT" then
			if type(x) ~= "number" or MapUtils:IsSecret(x) then return end
			if relativeFrame ~= MapMenu.navReservedFrame or not SameOffset(x, MapMenu.navReservedX) then
				MapMenu.navBaseX = x
				MapMenu.navReservedFrame = relativeFrame
			end

			local targetX = (MapMenu.navBaseX or x) - reserve
			if not SameOffset(x, targetX) then
				MapMenu.reserving = true
				nav:SetPoint(point, relativeFrame, relativePoint, targetX, y)
				MapMenu.reserving = false
				local _, _, _, actualX = nav:GetPoint(index)
				MapMenu.navReservedX = type(actualX) == "number" and not MapUtils:IsSecret(actualX) and actualX or targetX
			else
				MapMenu.navReservedX = x
			end

			return
		end
	end
end

function MapMenu.SetDaylightLook(on)
	local button, icon = MapMenu.button, MapMenu.icon
	if button == nil or icon == nil or MapMenu.daylightLook == on then return end
	MapMenu.daylightLook = on
	icon:SetDesaturated(on)
	local shade = on and MapMenu.daylightDim or 1
	icon:SetVertexColor(shade, shade, shade)
	local highlight = button:GetHighlightTexture()
	if highlight ~= nil then highlight:SetAlpha(on and 0 or 1) end
	MapMenu.wash:SetShown(on)
	if not on then MapUtils:SetNativeBox(button, false) end
	if MapMenu.LayoutIcon ~= nil then MapMenu.LayoutIcon(button, button:GetSize()) end
end

function MapMenu.ScheduleLeatrixLayout()
	if MapMenu.leatrixQueued then return end
	MapMenu.leatrixQueued = true
	C_Timer.After(0, function()
		MapMenu.leatrixQueued = nil
		if map:IsShown() then MapUtils:LayoutMapMenuButton() end
	end)
end

function MapMenu.HookLeatrixTitleButton(child)
	if child == nil then return end
	MapMenu.leatrixHooked = MapMenu.leatrixHooked or setmetatable({}, {__mode = "k"})
	if not MapMenu.leatrixHooked[child] then
		MapMenu.leatrixHooked[child] = true
		child:HookScript("OnShow", MapMenu.ScheduleLeatrixLayout)
		child:HookScript("OnHide", MapMenu.ScheduleLeatrixLayout)
		hooksecurefunc(child, "SetPoint", MapMenu.ScheduleLeatrixLayout)
	end

	for _, region in ipairs({child:GetRegions()}) do
		if region ~= nil and (region.IsForbidden == nil or not region:IsForbidden()) and region:IsObjectType("FontString") and not MapMenu.leatrixHooked[region] then
			MapMenu.leatrixHooked[region] = true
			hooksecurefunc(region, "SetText", MapMenu.ScheduleLeatrixLayout)
		end
	end
end

function MapMenu.FindLeatrixTitleButton()
	local container = map.ScrollContainer
	if container == nil then return nil end
	local leftmost, leftmostX, fallback = nil, nil, nil
	for _, child in ipairs({container:GetChildren()}) do
		if child ~= MapMenu.button and (child.IsForbidden == nil or not child:IsForbidden()) and (child.inTitle or child.glyphCoords ~= nil) then
			MapMenu.HookLeatrixTitleButton(child)
			local fading = child.fadeOut ~= nil and child.fadeOut.IsPlaying ~= nil and child.fadeOut:IsPlaying()
			if child.inTitle and child:IsShown() and not fading then
				local left = child:GetLeft()
				if type(left) == "number" and not MapUtils:IsSecret(left) then
					if leftmostX == nil or left < leftmostX then
						leftmost = child
						leftmostX = left
					end
				else
					fallback = child
				end
			end
		end
	end

	return leftmost or fallback
end

function MapMenu.GetLeatrixButtonLabelGap(anchor)
	if anchor == nil then return 0 end
	local gap = 0
	for _, region in ipairs({anchor:GetRegions()}) do
		if region ~= nil and (region.IsForbidden == nil or not region:IsForbidden()) and region:IsObjectType("FontString") and region:IsShown() then
			local text = region:GetText()
			if type(text) == "string" and not MapUtils:IsSecret(text) and text ~= "" then
				local width = region:GetStringWidth()
				if type(width) == "number" and not MapUtils:IsSecret(width) and width > 0 then
					gap = math.max(gap, math.ceil(width) + 10)
				end
			end
		end
	end

	return gap
end

function MapMenu.LayoutLeatrixSimple(button)
	MapMenu.RestoreFilter()
	local container = map.ScrollContainer
	local border = map.BorderFrame
	local maxButton = border and border.MaximizeMinimizeFrame or map.MaximizeMinimizeFrame
	local closeButton = border and border.CloseButton or WorldMapFrameCloseButton
	local leftmost = MapMenu.FindLeatrixTitleButton()
	local styleSource = leftmost or (maxButton ~= nil and maxButton:IsVisible() and maxButton) or closeButton
	local size = MapMenu.navSize
	if styleSource ~= nil then
		local h = styleSource:GetHeight()
		if type(h) == "number" and not MapUtils:IsSecret(h) and h >= 16 and h <= 24 then size = h end
	end

	button:SetSize(size, size)
	local strata = "HIGH"
	local level = 2010
	if styleSource ~= nil then
		local s = styleSource:GetFrameStrata()
		if type(s) == "string" and not MapUtils:IsSecret(s) and s ~= "" then strata = s end
		local l = styleSource:GetFrameLevel()
		if type(l) == "number" and not MapUtils:IsSecret(l) then level = l + 1 end
	end

	MapMenu.leatrixStrata = true
	if button:GetFrameStrata() ~= strata then button:SetFrameStrata(strata) end
	button:SetFrameLevel(math.min(9500, level))
	if leftmost ~= nil then
		local labelGap = MapMenu.GetLeatrixButtonLabelGap(leftmost)
		button:SetPoint("RIGHT", leftmost, "LEFT", -6 - labelGap, 0)

		return
	end

	local anchor = (maxButton ~= nil and maxButton:IsVisible() and maxButton) or (closeButton ~= nil and closeButton:IsVisible() and closeButton) or nil
	if anchor ~= nil then
		local dx = -10
		if QuestMapFrame ~= nil and QuestMapFrame:IsShown() and container ~= nil then
			local right, aLeft = container:GetRight(), anchor:GetLeft()
			local cScale, aScale, bScale = container:GetEffectiveScale(), anchor:GetEffectiveScale(), button:GetEffectiveScale()
			if type(right) == "number" and type(aLeft) == "number" and type(cScale) == "number" and type(aScale) == "number" and type(bScale) == "number" and not MapUtils:AnySecret(right, aLeft, cScale, aScale, bScale) and bScale > 0 then
				local d = (right * cScale - aLeft * aScale) / bScale - 4
				if d < dx then dx = d end
			else
				button:SetPoint("BOTTOMRIGHT", container, "TOPRIGHT", -4, 1)

				return
			end
		end

		button:SetPoint("RIGHT", anchor, "LEFT", dx, 0)

		return
	end

	if container ~= nil then button:SetPoint("BOTTOMRIGHT", container, "TOPRIGHT", -4, 1) end
end

function MapUtils:LayoutMapMenuButton()
	if self.IsSimpleMapFrameActive ~= nil and self:IsSimpleMapFrameActive() then return end
	local button = MapMenu.button
	if button == nil then return end
	local nav = map.NavBar
	button:ClearAllPoints()
	MapMenu.daylightLayout = false
	if MapUtils.IsWorldMapByDaylight ~= nil and MapUtils:IsWorldMapByDaylight() and map.BorderFrame ~= nil then
		if MapMenu.leatrixStrata then
			MapMenu.leatrixStrata = nil
			local parentStrata = map:GetFrameStrata()
			if type(parentStrata) == "string" and not MapUtils:IsSecret(parentStrata) then button:SetFrameStrata(parentStrata) end
		end
		local arrow = map.BorderFrame.MaximizeMinimizeFrame
		local anchor = (MapUtils.GetWorldMapBoxSource ~= nil and MapUtils:GetWorldMapBoxSource()) or arrow or map.BorderFrame.CloseButton
		if anchor ~= nil then
			MapMenu.RestoreFilter()
			button:SetSize(anchor:GetSize())
			button:SetPoint("RIGHT", anchor, "LEFT", -MapUtils:GetWorldMapBoxGap(), 0)
			button:SetFrameLevel(anchor:GetFrameLevel() + 1)
			MapMenu.SetDaylightLook(true)
			MapUtils:SetNativeBox(button, true, MapMenu.pressed)
			MapMenu.daylightLayout = true
			MapMenu.ReserveNav()

			return
		end
	end
	MapMenu.SetDaylightLook(false)
	if nav ~= nil and MapUtils.IsSimpleMapFrameByLeatrix ~= nil and MapUtils:IsSimpleMapFrameByLeatrix() then
		MapMenu.LayoutLeatrixSimple(button)

		return
	end
	if MapMenu.leatrixStrata then
		MapMenu.leatrixStrata = nil
		local parentStrata = map:GetFrameStrata()
		if type(parentStrata) == "string" and not MapUtils:IsSecret(parentStrata) then button:SetFrameStrata(parentStrata) end
	end
	if MapUtils:IsClassicWorldMapSkinned() then
		local arrow = map.BorderFrame.MaximizeMinimizeFrame
		local anchor = arrow or map.BorderFrame.CloseButton
		if anchor ~= nil then
			button:SetSize(MapMenu.navSize, MapMenu.navSize)
			button:SetPoint("RIGHT", anchor, "LEFT", 2, 0)
			button:SetFrameLevel(anchor:GetFrameLevel() + 1)

			return
		end
	end
	if nav ~= nil then
		button:SetSize(MapMenu.navSize, MapMenu.navSize)
		button:SetPoint("LEFT", nav, "RIGHT", MapMenu.navGap + MapMenu.buttonShift, -3)
		MapMenu.ApplyNavOffset(nav)
		MapMenu.ApplyFilterOffset()

		button:SetFrameLevel(nav:GetFrameLevel() + 5)

		return
	end

	local border = map.BorderFrame
	local arrow = border and border.MaximizeMinimizeFrame or map.MaximizeMinimizeFrame
	if map.MiniBorderFrame ~= nil then
		local visible = MapUtils.GetWorldMapBoxSource ~= nil and MapUtils:GetWorldMapBoxSource() or arrow
		local close = WorldMapFrameCloseButton
		if visible ~= nil and close ~= nil then
			local w, h = close:GetSize()
			local inner = 0.6
			local pad = w * (1 - inner) / 2
			local spacing = 4
			if close:GetLeft() ~= nil and visible:GetRight() ~= nil then spacing = math.max(0, close:GetLeft() - visible:GetRight() + pad * 2) end
			button:SetSize(w * inner, h * inner)
			button:SetPoint("RIGHT", visible, "LEFT", pad - spacing, 0)
			button:SetFrameLevel(visible:GetFrameLevel())

			return
		end
	end
	local anchor = arrow or (border and border.CloseButton) or WorldMapFrameCloseButton or MapMenu.anchor
	if anchor == nil then return end
	button:SetSize(anchor:GetSize())
	button:SetPoint("RIGHT", anchor, "LEFT", -2, 0)
	button:SetFrameLevel(anchor:GetFrameLevel())
end

function MapMenu.Create()
	local border = map.BorderFrame
	local arrow = border and border.MaximizeMinimizeFrame or map.MaximizeMinimizeFrame
	local parent = map
	if map.NavBar == nil then
		parent = arrow or border
		MapMenu.anchor = arrow or (border and border.CloseButton) or WorldMapFrameCloseButton
		if parent == nil or MapMenu.anchor == nil then return end
	end

	local button = CreateFrame("Button", nil, parent)
	MapMenu.button = button
	MapUtils.MapMenuButton = button
	MapUtils:LayoutMapMenuButton()
	local icon = button:CreateTexture(nil, "ARTWORK")
	MapMenu.icon = icon
	MapMenu.wash = button:CreateTexture(nil, "HIGHLIGHT")
	MapMenu.wash:SetColorTexture(1, 1, 1, 0.08)
	MapMenu.wash:SetAllPoints(button)
	MapMenu.wash:Hide()
	if map.NavBar ~= nil then hooksecurefunc(map.NavBar, "SetPoint", MapMenu.ReserveNav) end
	if MapUtils:AtlasExists(MapMenu.cogAtlas) then
		icon:SetAtlas(MapMenu.cogAtlas)
	else
		icon:SetTexture(MapMenu.cogTexture)
	end

	local function LayoutIcon(self, width, height)
		local share = MapMenu.daylightLook and MapMenu.daylightIcon or 0.7
		icon:ClearAllPoints()
		icon:SetPoint("CENTER", self, "CENTER", 0, 0)
		icon:SetSize(width * share, height * share)
	end

	MapMenu.LayoutIcon = LayoutIcon
	button:SetScript("OnSizeChanged", LayoutIcon)
	LayoutIcon(button, button:GetSize())
	button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
	local function SetPressed(down)
		MapMenu.pressed = down
		icon:SetPoint("CENTER", button, "CENTER", down and 1 or 0, down and -1 or 0)
		if MapMenu.daylightLook then MapUtils:SetNativeBox(button, true, down) end
	end

	button:SetScript("OnMouseDown", function() SetPressed(true) end)
	button:SetScript("OnMouseUp", function() SetPressed(false) end)
	button:SetScript("OnEnter", function(self)
		if MapMenu.daylightLook then icon:SetVertexColor(1, 1, 1) end
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:SetText(MapUtils:Trans("LID_MAPMENU"))
		GameTooltip:Show()
	end)

	button:SetScript("OnLeave", function()
		if MapMenu.daylightLook then icon:SetVertexColor(MapMenu.daylightDim, MapMenu.daylightDim, MapMenu.daylightDim) end
		GameTooltip:Hide()
	end)
	button:SetScript("OnClick", function(self)
		GameTooltip:Hide()
		if MapUtils.HideUIHelpTip ~= nil then MapUtils:HideUIHelpTip("MapUtilsEditMode") end
		MapMenu.Show(self)
	end)

	map:HookScript("OnShow", function()
		if type(MAUTTAB) ~= "table" or MAUTTAB["PRESETSHOWN"] ~= true or MAUTTAB["EDITMODETIPSHOWN"] == true then return end
		if MAUTTAB["SHAREPROMPTSHOWN"] ~= true then return end
		if MapUtils.ShowUIHelpTip == nil then return end
		C_Timer.After(0.25, function()
			if not map:IsShown() or not button:IsVisible() then return end
			if MAUTTAB["EDITMODETIPSHOWN"] == true then return end
			if MapUtils.IsMapEditMode ~= nil and MapUtils:IsMapEditMode() then return end
			MapUtils:ShowUIHelpTip({
				["key"] = "MapUtilsEditMode",
				["target"] = button,
				["db"] = MAUTTAB,
				["dbKey"] = "EDITMODETIPSHOWN",
				["title"] = "LID_EDITMODETIPTITLE",
				["text"] = "LID_EDITMODETIPTEXT",
				["actionLabel"] = "LID_TRYEDITMODE",
				["point"] = "BOTTOM",
				["width"] = 270,
				["onAction"] = function()
					if MapUtils.SetMapEditMode ~= nil then MapUtils:SetMapEditMode(true) end
				end,
			})
		end)
	end)
end

MapMenu.Create()
MapUtils.ProfileTable("MapMenu", MapMenu)

local QuestMenu = {
	maxPreview = 12,
	dialogWidth = 340,
	strataOrder = {
		BACKGROUND = 1,
		LOW = 2,
		MEDIUM = 3,
		HIGH = 4,
		DIALOG = 5,
		FULLSCREEN = 6,
		FULLSCREEN_DIALOG = 7,
		TOOLTIP = 8,
	},
}

function QuestMenu.IsAvailable()
	return C_QuestLog ~= nil and C_QuestLog.GetNumQuestLogEntries ~= nil and C_QuestLog.GetInfo ~= nil and C_QuestLog.AddQuestWatch ~= nil and C_QuestLog.RemoveQuestWatch ~= nil
end

function QuestMenu.GetQuestCounts()
	local numQuests = select(2, C_QuestLog.GetNumQuestLogEntries())
	local maxQuests = Constants and Constants.QuestLogConsts and Constants.QuestLogConsts.MAXIMUM_NUM_QUESTS_LOG_CAN_ACCEPT
	if maxQuests == nil and C_QuestLog.GetMaxNumQuestsCanAccept ~= nil then maxQuests = C_QuestLog.GetMaxNumQuestsCanAccept() end
	if maxQuests == nil then maxQuests = MAX_QUESTS end

	return numQuests, maxQuests
end

function QuestMenu.IsRealQuest(info)
	if info == nil or info.isHeader or info.isHidden or info.isBounty or info.isTask then return false end
	local questID = info.questID

	return not MapUtils:IsSecret(questID) and type(questID) == "number" and questID > 0
end

function QuestMenu.IsGreyQuest(info)
	if not QuestMenu.IsRealQuest(info) then return false end
	if C_PlayerInfo ~= nil and C_PlayerInfo.GetContentDifficultyQuestForPlayer ~= nil and Enum ~= nil and Enum.RelativeContentDifficulty ~= nil and Enum.RelativeContentDifficulty.Trivial ~= nil then
		local difficulty = C_PlayerInfo.GetContentDifficultyQuestForPlayer(info.questID)
		if type(difficulty) == "number" and not MapUtils:IsSecret(difficulty) then return difficulty == Enum.RelativeContentDifficulty.Trivial end
	end

	local level = info.difficultyLevel or info.level
	if type(level) == "number" and level > 0 and GetQuestDifficultyColor ~= nil and QuestDifficultyColors ~= nil and QuestDifficultyColors.trivial ~= nil then
		return GetQuestDifficultyColor(level) == QuestDifficultyColors.trivial
	end

	if C_QuestLog.IsQuestTrivial ~= nil then
		local trivial = C_QuestLog.IsQuestTrivial(info.questID)
		if type(trivial) == "boolean" then return trivial end
	end

	return false
end

function QuestMenu.CanAbandon(questID)
	if C_QuestLog.CanAbandonQuest ~= nil then return C_QuestLog.CanAbandonQuest(questID) == true end

	return true
end

function QuestMenu.GetPlayerZone()
	local playerMapID = C_Map ~= nil and C_Map.GetBestMapForUnit ~= nil and C_Map.GetBestMapForUnit("player") or nil
	if MapUtils:IsSecret(playerMapID) or type(playerMapID) ~= "number" or playerMapID <= 0 then playerMapID = nil end
	local mapInfo = playerMapID ~= nil and C_Map.GetMapInfo ~= nil and C_Map.GetMapInfo(playerMapID) or nil
	local zoneName = mapInfo and mapInfo.name or (GetRealZoneText ~= nil and GetRealZoneText()) or nil
	if MapUtils:IsSecret(zoneName) or zoneName == "" then zoneName = nil end

	return playerMapID, zoneName
end

function QuestMenu.GetViewedZone()
	if C_Map == nil or C_Map.GetMapInfo == nil then return nil, nil end
	local viewedMapID = map.GetMapID ~= nil and map:GetMapID() or nil
	if MapUtils:IsSecret(viewedMapID) or type(viewedMapID) ~= "number" or viewedMapID <= 0 then return nil, nil end
	local info = C_Map.GetMapInfo(viewedMapID)
	if info == nil or info.mapType == nil or info.mapType < 3 then return nil, nil end

	return viewedMapID, info.name
end

function QuestMenu.IsComplete(questID)
	if C_QuestLog.ReadyForTurnIn ~= nil and C_QuestLog.ReadyForTurnIn(questID) == true then return true end
	if C_QuestLog.IsComplete ~= nil and C_QuestLog.IsComplete(questID) == true then return true end

	return false
end

function QuestMenu.GetLogQuests()
	local list = {}
	local byID = {}
	local header = nil
	local count = C_QuestLog.GetNumQuestLogEntries() or 0
	for index = 1, count do
		local info = C_QuestLog.GetInfo(index)
		if info ~= nil then
			if info.isHeader then
				header = info.title
			elseif QuestMenu.IsRealQuest(info) then
				local entry = {
					questID = info.questID,
					title = info.title or tostring(info.questID),
					level = (type(info.level) == "number" and info.level) or (type(info.difficultyLevel) == "number" and info.difficultyLevel) or 0,
					header = header,
					isOnMap = info.isOnMap == true,
					grey = QuestMenu.IsGreyQuest(info),
					canAbandon = QuestMenu.CanAbandon(info.questID),
					complete = QuestMenu.IsComplete(info.questID),
				}
				tinsert(list, entry)
				byID[info.questID] = entry
			end
		end
	end

	return list, byID
end

function QuestMenu.GetWatchedList()
	local list = {}
	local set = {}
	if C_QuestLog.GetNumQuestWatches == nil or C_QuestLog.GetQuestIDForQuestWatchIndex == nil then return list, set end
	local count = C_QuestLog.GetNumQuestWatches() or 0
	for index = 1, count do
		local questID = C_QuestLog.GetQuestIDForQuestWatchIndex(index)
		if not MapUtils:IsSecret(questID) and type(questID) == "number" and questID > 0 and not set[questID] then
			set[questID] = true
			tinsert(list, questID)
		end
	end

	return list, set
end

function QuestMenu.IsWatched(questID)
	if C_QuestLog.GetQuestWatchType ~= nil then return C_QuestLog.GetQuestWatchType(questID) ~= nil end
	local _, set = QuestMenu.GetWatchedList()

	return set[questID] == true
end

function QuestMenu.ClearUnkeptSuperTrack(keepSet)
	if C_SuperTrack == nil or C_SuperTrack.GetSuperTrackedQuestID == nil or C_SuperTrack.SetSuperTrackedQuestID == nil then return end
	local superID = C_SuperTrack.GetSuperTrackedQuestID()
	if not MapUtils:IsSecret(superID) and type(superID) == "number" and superID > 0 and (keepSet == nil or not keepSet[superID]) then
		C_SuperTrack.SetSuperTrackedQuestID(0)
	end
end

function QuestMenu.CollectZoneQuests(targetMapID, zoneName, isViewed, isPlayerZone)
	local keepSet = {}
	local ordered = {}
	local mapSet = {}
	if targetMapID ~= nil and C_QuestLog.GetQuestsOnMap ~= nil then
		for _, poi in ipairs(C_QuestLog.GetQuestsOnMap(targetMapID) or {}) do
			local questID = poi and poi.questID
			if not MapUtils:IsSecret(questID) and type(questID) == "number" and questID > 0 then
				mapSet[questID] = true
			end
		end
	end

	local realZone = isPlayerZone and GetRealZoneText ~= nil and GetRealZoneText() or nil
	local subZone = isPlayerZone and GetZoneText ~= nil and GetZoneText() or nil
	local list, byID = QuestMenu.GetLogQuests()
	for _, entry in ipairs(list) do
		local matchesHeader = entry.header ~= nil and ((zoneName ~= nil and entry.header == zoneName) or (realZone ~= nil and entry.header == realZone) or (subZone ~= nil and entry.header == subZone))
		if (matchesHeader or mapSet[entry.questID] or (isViewed and entry.isOnMap)) and not keepSet[entry.questID] then
			keepSet[entry.questID] = true
			tinsert(ordered, entry.questID)
		end
	end

	for questID in pairs(mapSet) do
		if not keepSet[questID] and byID[questID] == nil and (C_QuestLog.IsOnQuest == nil or C_QuestLog.IsOnQuest(questID)) and (C_QuestLog.IsQuestTask == nil or not C_QuestLog.IsQuestTask(questID)) and (C_QuestLog.IsQuestBounty == nil or not C_QuestLog.IsQuestBounty(questID)) then
			keepSet[questID] = true
			tinsert(ordered, questID)
		end
	end

	return ordered, keepSet
end

function QuestMenu.FocusZone(targetMapID, zoneName, isViewed, isPlayerZone)
	if targetMapID == nil and zoneName == nil then return end
	local ordered, keepSet = QuestMenu.CollectZoneQuests(targetMapID, zoneName, isViewed, isPlayerZone)
	local watched = QuestMenu.GetWatchedList()
	for _, questID in ipairs(watched) do
		if not keepSet[questID] then
			C_QuestLog.RemoveQuestWatch(questID)
		end
	end

	for _, questID in ipairs(ordered) do
		if not QuestMenu.IsWatched(questID) then
			C_QuestLog.AddQuestWatch(questID)
		end
	end

	QuestMenu.ClearUnkeptSuperTrack(keepSet)
end

function QuestMenu.GetQuestInstanceKind(questID)
	if MapUtils.GetQuestInstanceKind ~= nil then
		return MapUtils:GetQuestInstanceKind(questID, nil, true)
	elseif C_QuestLog.GetQuestTagInfo ~= nil then
		local tag = C_QuestLog.GetQuestTagInfo(questID)
		local tagID = tag and tag.tagID
		if tagID ~= nil and not MapUtils:IsSecret(tagID) then
			if tagID == 62 or tagID == 88 or tagID == 89 then
				return 2
			elseif tagID == 81 or tagID == 85 then
				return 1
			end
		end
	end

	return nil
end

function QuestMenu.CollectDungeonQuests(list)
	local dungeons = {}
	for _, entry in ipairs(list or QuestMenu.GetLogQuests()) do
		if QuestMenu.GetQuestInstanceKind(entry.questID) == 1 then
			tinsert(dungeons, entry)
		end
	end

	table.sort(dungeons, function(a, b)
		if a.level ~= b.level then return a.level < b.level end
		if a.title ~= b.title then return a.title < b.title end

		return a.questID < b.questID
	end)

	return dungeons
end

function QuestMenu.FocusDungeons()
	local dungeons = QuestMenu.CollectDungeonQuests()
	local limit = (type(MAX_QUEST_WATCHES) == "number" and MAX_QUEST_WATCHES > 0) and math.min(#dungeons, MAX_QUEST_WATCHES) or #dungeons
	local keepSet = {}
	for index = 1, limit do
		keepSet[dungeons[index].questID] = true
	end

	local watched = QuestMenu.GetWatchedList()
	for _, questID in ipairs(watched) do
		if not keepSet[questID] then
			C_QuestLog.RemoveQuestWatch(questID)
		end
	end

	for index = limit, 1, -1 do
		local questID = dungeons[index].questID
		if not QuestMenu.IsWatched(questID) then
			C_QuestLog.AddQuestWatch(questID)
		end
	end

	QuestMenu.ClearUnkeptSuperTrack(keepSet)
end

function QuestMenu.FocusAll()
	local list = QuestMenu.GetLogQuests()
	table.sort(list, function(a, b)
		if a.level ~= b.level then return a.level < b.level end
		if a.title ~= b.title then return a.title < b.title end

		return a.questID < b.questID
	end)

	local watched = QuestMenu.GetWatchedList()
	for _, questID in ipairs(watched) do
		C_QuestLog.RemoveQuestWatch(questID)
	end

	local limit = (type(MAX_QUEST_WATCHES) == "number" and MAX_QUEST_WATCHES > 0) and math.min(#list, MAX_QUEST_WATCHES) or #list
	for index = limit, 1, -1 do
		C_QuestLog.AddQuestWatch(list[index].questID)
	end
end

function QuestMenu.UnfocusAll()
	local watched = QuestMenu.GetWatchedList()
	for _, questID in ipairs(watched) do
		C_QuestLog.RemoveQuestWatch(questID)
	end

	QuestMenu.ClearUnkeptSuperTrack(nil)
end

function QuestMenu.CollectGreyQuests()
	local grey = {}
	for _, entry in ipairs(QuestMenu.GetLogQuests()) do
		if entry.grey and entry.canAbandon then
			tinsert(grey, entry)
		end
	end

	return grey
end

function QuestMenu.AbandonQuests(entries)
	if C_QuestLog.SetSelectedQuest == nil or C_QuestLog.SetAbandonQuest == nil or C_QuestLog.AbandonQuest == nil then return end
	local before = C_QuestLog.GetSelectedQuest ~= nil and C_QuestLog.GetSelectedQuest() or nil
	if MapUtils:IsSecret(before) then before = nil end
	local abandoned = {}
	local removed = 0
	for _, entry in ipairs(entries or {}) do
		local questID = entry.questID
		if type(questID) == "number" and questID > 0 and (C_QuestLog.IsOnQuest == nil or C_QuestLog.IsOnQuest(questID)) and QuestMenu.CanAbandon(questID) then
			C_QuestLog.SetSelectedQuest(questID)
			C_QuestLog.SetAbandonQuest()
			C_QuestLog.AbandonQuest()
			abandoned[questID] = true
			removed = removed + 1
		end
	end

	if type(before) == "number" and before > 0 and not abandoned[before] and (C_QuestLog.IsOnQuest == nil or C_QuestLog.IsOnQuest(before)) then
		C_QuestLog.SetSelectedQuest(before)
	end

	if removed > 0 and PlaySound ~= nil and SOUNDKIT ~= nil and SOUNDKIT.IG_QUEST_LOG_ABANDON_QUEST ~= nil then
		PlaySound(SOUNDKIT.IG_QUEST_LOG_ABANDON_QUEST)
	end
end

function QuestMenu.CreateConfirmDialog()
	if QuestMenu.dialog ~= nil then return QuestMenu.dialog end
	local dialog = MapUtils:CreateUIWindowFrame("MapUtilsAbandonGreyDialog", UIParent)
	dialog:SetSize(QuestMenu.dialogWidth, 160)
	dialog:SetPoint("CENTER")
	dialog:SetFrameStrata("FULLSCREEN_DIALOG")
	dialog:SetToplevel(true)
	dialog:EnableMouse(true)
	dialog:SetMovable(true)
	dialog:SetClampedToScreen(true)
	dialog:RegisterForDrag("LeftButton")
	dialog:SetScript("OnDragStart", dialog.StartMoving)
	dialog:SetScript("OnDragStop", dialog.StopMovingOrSizing)
	dialog.title = dialog.TitleText
	if dialog.title == nil then
		dialog.title = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		dialog.title:SetPoint("TOP", 0, -6)
	end

	if dialog.CloseButton ~= nil then dialog.CloseButton:SetScript("OnClick", function() dialog:Hide() end) end
	dialog.message = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	dialog.message:SetPoint("TOPLEFT", 16, -34)
	dialog.message:SetPoint("TOPRIGHT", -16, -34)
	dialog.message:SetJustifyH("LEFT")
	dialog.message:SetWordWrap(true)
	dialog.list = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	dialog.list:SetPoint("TOPLEFT", dialog.message, "BOTTOMLEFT", 0, -10)
	dialog.list:SetPoint("TOPRIGHT", dialog.message, "BOTTOMRIGHT", 0, -10)
	dialog.list:SetJustifyH("LEFT")
	dialog.list:SetWordWrap(true)
	local buttonWidth = math.floor((QuestMenu.dialogWidth - 40) / 2)
	dialog.confirmButton = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
	dialog.confirmButton:SetSize(buttonWidth, 22)
	dialog.confirmButton:SetPoint("BOTTOMLEFT", 16, 12)
	dialog.confirmButton:SetText(YES or "Yes")
	dialog.confirmButton:SetScript("OnClick", function()
		local pending = dialog.pending
		dialog:Hide()
		QuestMenu.AbandonQuests(pending)
	end)

	dialog.cancelButton = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
	dialog.cancelButton:SetSize(buttonWidth, 22)
	dialog.cancelButton:SetPoint("BOTTOMRIGHT", -16, 12)
	dialog.cancelButton:SetText(NO or "No")
	dialog.cancelButton:SetScript("OnClick", function() dialog:Hide() end)
	dialog:SetScript("OnHide", function(self) self.pending = nil end)
	dialog:Hide()
	QuestMenu.dialog = dialog

	return dialog
end

function QuestMenu.OpenAbandonGreyConfirm()
	local grey = QuestMenu.CollectGreyQuests()
	if #grey == 0 then return end
	local dialog = QuestMenu.CreateConfirmDialog()
	dialog.pending = grey
	dialog.title:SetText(MapUtils:Trans("LID_QUESTMENUABANDONGREYTITLE"))
	if #grey == 1 then
		dialog.message:SetText(MapUtils:Trans("LID_QUESTMENUABANDONGREYCONFIRMONE"))
	else
		dialog.message:SetFormattedText(MapUtils:Trans("LID_QUESTMENUABANDONGREYCONFIRM"), #grey)
	end

	local groups = {}
	local groupByHeader = {}
	for _, entry in ipairs(grey) do
		local key = entry.header or ""
		local group = groupByHeader[key]
		if group == nil then
			group = {
				header = entry.header,
				items = {},
			}
			groupByHeader[key] = group
			tinsert(groups, group)
		end

		tinsert(group.items, entry)
	end

	local lines = {}
	local shown = 0
	for _, group in ipairs(groups) do
		if shown >= QuestMenu.maxPreview then break end
		if group.header ~= nil and group.header ~= "" then
			tinsert(lines, "|cffffd100" .. group.header .. "|r")
		end

		local prefix = (group.header ~= nil and group.header ~= "") and "  |cffaaaaaa- " or "|cffaaaaaa- "
		local completeTag = " |cff40ff40(" .. (COMPLETE or "Complete") .. ")|r"
		local incompleteTag = " |cff888888(" .. (INCOMPLETE or "Incomplete") .. ")|r"
		for _, entry in ipairs(group.items) do
			if shown >= QuestMenu.maxPreview then break end
			local levelTag = (entry.level ~= nil and entry.level > 0) and format("[%d] ", entry.level) or ""
			tinsert(lines, prefix .. levelTag .. entry.title .. "|r" .. (entry.complete and completeTag or incompleteTag))
			shown = shown + 1
		end
	end

	if #grey > shown then
		tinsert(lines, format("|cff888888... (+%d)|r", #grey - shown))
	end

	dialog.list:SetText(table.concat(lines, "\n"))
	local textHeight = math.ceil((dialog.message:GetStringHeight() or 28) + (dialog.list:GetStringHeight() or 16))
	dialog:SetHeight(math.max(132, textHeight + 96))
	dialog:Show()
	dialog:Raise()
end

function QuestMenu.GetAutoTrackConfig()
	if type(MAUTTABPC) ~= "table" then MAUTTABPC = {} end
	if type(MAUTTABPC.QUESTAUTOTRACK) ~= "table" then
		MAUTTABPC.QUESTAUTOTRACK = {
			enabled = false,
			currentZone = false,
			all = false,
			categories = {},
		}
	end

	local cfg = MAUTTABPC.QUESTAUTOTRACK
	if type(cfg.categories) ~= "table" then cfg.categories = {} end

	return cfg
end

function QuestMenu.GetLogCategories(list)
	local categories = {}
	local byName = {}
	for _, entry in ipairs(list or QuestMenu.GetLogQuests()) do
		if entry.header ~= nil and entry.header ~= "" then
			local cat = byName[entry.header]
			if cat == nil then
				cat = {
					name = entry.header,
					count = 0,
				}
				byName[entry.header] = cat
				tinsert(categories, cat)
			end

			cat.count = cat.count + 1
		end
	end

	return categories
end

function QuestMenu.IsAllCategoriesChecked(cfg, categories)
	if cfg.all then return true end
	if #categories == 0 then return false end
	for _, cat in ipairs(categories) do
		if not cfg.categories[cat.name] then return false end
	end

	return true
end

function QuestMenu.ApplyAutoTrack(force)
	if not QuestMenu.IsAvailable() then return end
	local cfg = QuestMenu.GetAutoTrackConfig()
	if not cfg.enabled then return end
	if InCombatLockdown() then
		QuestMenu.pendingAutoTrack = true
		QuestMenu.pendingAutoForce = QuestMenu.pendingAutoForce or force

		return
	end
	local list = QuestMenu.GetLogQuests()
	local playerMapID, playerZoneName = QuestMenu.GetPlayerZone()
	local currentZoneSet = nil
	if cfg.currentZone and (playerMapID ~= nil or playerZoneName ~= nil) then
		local viewedMapID = QuestMenu.GetViewedZone()
		local _, zoneSet = QuestMenu.CollectZoneQuests(playerMapID, playerZoneName, playerMapID ~= nil and playerMapID == viewedMapID, true)
		currentZoneSet = zoneSet
	end

	local keepSet = {}
	local ordered = {}
	for _, entry in ipairs(list) do
		local keep = cfg.all or (entry.header ~= nil and cfg.categories[entry.header] == true) or (currentZoneSet ~= nil and currentZoneSet[entry.questID] == true)
		if keep and not keepSet[entry.questID] then
			keepSet[entry.questID] = true
			tinsert(ordered, entry)
		end
	end

	if currentZoneSet ~= nil then
		for questID in pairs(currentZoneSet) do
			if not keepSet[questID] then
				keepSet[questID] = true
				tinsert(ordered, {
					questID = questID,
					title = "",
					level = 0,
					header = playerZoneName,
				})
			end
		end
	end

	table.sort(ordered, function(a, b)
		local aCurr = (currentZoneSet ~= nil and currentZoneSet[a.questID] == true) or (playerZoneName ~= nil and a.header == playerZoneName)
		local bCurr = (currentZoneSet ~= nil and currentZoneSet[b.questID] == true) or (playerZoneName ~= nil and b.header == playerZoneName)
		if aCurr ~= bCurr then return aCurr end
		local aHeader, bHeader = a.header or "", b.header or ""
		if aHeader ~= bHeader then return aHeader < bHeader end
		if a.level ~= b.level then return a.level < b.level end
		if a.title ~= b.title then return a.title < b.title end

		return a.questID < b.questID
	end)

	local limit = (type(MAX_QUEST_WATCHES) == "number" and MAX_QUEST_WATCHES > 0) and math.min(#ordered, MAX_QUEST_WATCHES) or #ordered
	local targetSet = {}
	local keyParts = {}
	for index = 1, limit do
		local qid = ordered[index].questID
		targetSet[qid] = true
		keyParts[index] = tostring(qid)
	end

	local orderKey = table.concat(keyParts, ",")
	local watched = QuestMenu.GetWatchedList()
	if not force and not QuestMenu.watchDirty and QuestMenu.lastAutoOrderKey == orderKey and #watched == limit then return end
	local matches = #watched == limit
	if matches and limit > 0 then
		local forward, reverse = true, true
		for index = 1, limit do
			local qid = ordered[index].questID
			if watched[index] ~= qid then forward = false end
			if watched[limit - index + 1] ~= qid then reverse = false end
			if not forward and not reverse then
				matches = false
				break
			end
		end
	end

	if matches then
		QuestMenu.lastAutoOrderKey = orderKey
		QuestMenu.watchDirty = false
		QuestMenu.ClearUnkeptSuperTrack(targetSet)

		return
	end

	QuestMenu.applying = true
	pcall(function()
		for _, questID in ipairs(watched) do
			C_QuestLog.RemoveQuestWatch(questID)
		end

		for index = limit, 1, -1 do
			C_QuestLog.AddQuestWatch(ordered[index].questID)
		end
	end)
	QuestMenu.applying = false
	QuestMenu.lastAutoOrderKey = orderKey
	QuestMenu.watchDirty = false
	QuestMenu.ClearUnkeptSuperTrack(targetSet)
end

function QuestMenu.ScheduleAutoTrack(delay, force)
	local cfg = QuestMenu.GetAutoTrackConfig()
	if not cfg.enabled then return end
	if force then QuestMenu.autoForce = true end
	if QuestMenu.autoPending then return end
	QuestMenu.autoPending = true
	C_Timer.After(delay or 0.1, function()
		local runForce = QuestMenu.autoForce == true
		QuestMenu.autoPending = false
		QuestMenu.autoForce = false
		QuestMenu.ApplyAutoTrack(runForce)
	end)
end

function QuestMenu.GetAutoTrackSummary(cfg, categories)
	local parts = {}
	if cfg.currentZone then tinsert(parts, MapUtils:Trans("LID_QUESTMENUAUTOTRACKCURRENT")) end
	if QuestMenu.IsAllCategoriesChecked(cfg, categories) then
		tinsert(parts, MapUtils:Trans("LID_QUESTMENUAUTOTRACKALL"))
	else
		for _, cat in ipairs(categories) do
			if cfg.categories[cat.name] then tinsert(parts, cat.name) end
		end
	end

	if #parts == 0 then return MapUtils:Trans("LID_QUESTMENUAUTOTRACKNONE") end

	return table.concat(parts, ", ")
end

function QuestMenu.ToggleAutoCategory(name)
	local state = QuestMenu.GetAutoTrackConfig()
	local wasChecked = state.enabled and (state.all or state.categories[name] == true)
	if wasChecked then
		if state.all then
			state.all = false
			wipe(state.categories)
			for _, other in ipairs(QuestMenu.GetLogCategories()) do
				if other.name ~= name then state.categories[other.name] = true end
			end
		else
			state.categories[name] = nil
		end
	else
		state.enabled = true
		state.categories[name] = true
	end

	QuestMenu.ApplyAutoTrack(true)
end

function QuestMenu.BuildAutoTrackChildren(list, playerZoneName)
	local categories = QuestMenu.GetLogCategories(list)
	local refresh = MenuResponse ~= nil and MenuResponse.Refresh or nil
	local currentLabel = playerZoneName ~= nil and format(MapUtils:Trans("LID_QUESTMENUAUTOTRACKCURRENTNAMED"), playerZoneName) or MapUtils:Trans("LID_QUESTMENUAUTOTRACKCURRENT")
	local children = {
		{
			["text"] = currentLabel,
			["keepOpen"] = true,
			["checked"] = function()
				local state = QuestMenu.GetAutoTrackConfig()

				return state.enabled and state.currentZone == true
			end,
			["func"] = function()
				local state = QuestMenu.GetAutoTrackConfig()
				if state.enabled and state.currentZone then
					state.currentZone = false
				else
					state.enabled = true
					state.currentZone = true
				end

				QuestMenu.ApplyAutoTrack(true)

				return refresh
			end,
		},
		{
			["text"] = MapUtils:Trans("LID_QUESTMENUAUTOTRACKALL"),
			["keepOpen"] = true,
			["checked"] = function()
				local state = QuestMenu.GetAutoTrackConfig()

				return state.enabled and QuestMenu.IsAllCategoriesChecked(state, QuestMenu.GetLogCategories())
			end,
			["func"] = function()
				local state = QuestMenu.GetAutoTrackConfig()
				local cats = QuestMenu.GetLogCategories()
				if state.enabled and QuestMenu.IsAllCategoriesChecked(state, cats) then
					state.all = false
					wipe(state.categories)
				else
					state.enabled = true
					state.all = true
					for _, cat in ipairs(cats) do
						state.categories[cat.name] = true
					end
				end

				QuestMenu.ApplyAutoTrack(true)

				return refresh
			end,
		},
	}

	if #categories > 0 then
		tinsert(children, {["divider"] = true})
		for _, cat in ipairs(categories) do
			local name = cat.name
			tinsert(children, {
				["text"] = format("%s (%d)", name, cat.count),
				["keepOpen"] = true,
				["checked"] = function()
					local state = QuestMenu.GetAutoTrackConfig()

					return state.enabled and (state.all or state.categories[name] == true)
				end,
				["func"] = function()
					QuestMenu.ToggleAutoCategory(name)

					return refresh
				end,
			})
		end
	end

	return children
end

function QuestMenu.GetEntries()
	local numQuests, maxQuests = QuestMenu.GetQuestCounts()
	local watched = QuestMenu.GetWatchedList()
	local list = QuestMenu.GetLogQuests()
	local grey = {}
	local dungeons = {}
	for _, entry in ipairs(list) do
		if entry.grey and entry.canAbandon then tinsert(grey, entry) end
		if QuestMenu.GetQuestInstanceKind(entry.questID) == 1 then tinsert(dungeons, entry) end
	end

	local playerMapID, playerZoneName = QuestMenu.GetPlayerZone()
	local viewedMapID, viewedZoneName = QuestMenu.GetViewedZone()
	local playerZoneText = playerZoneName ~= nil and format(MapUtils:Trans("LID_QUESTMENUTRACKPLAYERZONE"), playerZoneName) or MapUtils:Trans("LID_QUESTMENUTRACKPLAYERZONECURRENT")
	local viewedZoneText = viewedZoneName ~= nil and format(MapUtils:Trans("LID_QUESTMENUTRACKVIEWEDZONE"), viewedZoneName) or MapUtils:Trans("LID_QUESTMENUTRACKVIEWEDZONECURRENT")
	local titleText = (numQuests ~= nil and maxQuests ~= nil) and format("%s (%d/%d)", QUESTS_LABEL or "Quests", numQuests, maxQuests) or (QUESTS_LABEL or "Quests")
	local hasQuests = (numQuests or 0) > 0
	local entries = {
		{
			["title"] = true,
			["text"] = titleText,
		},
		{
			["text"] = MapUtils:Trans("LID_QUESTMENUAUTOTRACK"),
			["keepOpen"] = true,
			["checked"] = function() return QuestMenu.GetAutoTrackConfig().enabled == true end,
			["func"] = function()
				local state = QuestMenu.GetAutoTrackConfig()
				state.enabled = not state.enabled
				if state.enabled then QuestMenu.ApplyAutoTrack(true) end

				return MenuResponse ~= nil and MenuResponse.Refresh or nil
			end,
			["children"] = QuestMenu.BuildAutoTrackChildren(list, playerZoneName),
		},
		{
			["divider"] = true,
		},
		{
			["text"] = playerZoneText,
			["disabled"] = not hasQuests or (playerMapID == nil and playerZoneName == nil),
			["func"] = function() QuestMenu.FocusZone(playerMapID, playerZoneName, playerMapID ~= nil and playerMapID == viewedMapID, true) end,
		},
		{
			["text"] = viewedZoneText,
			["disabled"] = not hasQuests or viewedMapID == nil,
			["func"] = function() QuestMenu.FocusZone(viewedMapID, viewedZoneName, true, viewedMapID ~= nil and viewedMapID == playerMapID) end,
		},
		{
			["text"] = format(MapUtils:Trans("LID_QUESTMENUTRACKDUNGEONS"), #dungeons),
			["disabled"] = #dungeons == 0,
			["func"] = QuestMenu.FocusDungeons,
		},
		{
			["text"] = MapUtils:Trans("LID_QUESTMENUTRACKALL"),
			["disabled"] = not hasQuests,
			["func"] = QuestMenu.FocusAll,
		},
		{
			["text"] = MapUtils:Trans("LID_QUESTMENUUNTRACKALL"),
			["disabled"] = #watched == 0,
			["func"] = QuestMenu.UnfocusAll,
		},
		{
			["divider"] = true,
		},
		{
			["text"] = format(MapUtils:Trans("LID_QUESTMENUABANDONGREY"), #grey),
			["disabled"] = #grey == 0,
			["func"] = QuestMenu.OpenAbandonGreyConfirm,
		},
	}

	return entries
end

function QuestMenu.GetInstanceCounts(list)
	local dungeonCount, raidCount = 0, 0
	for _, entry in ipairs(list) do
		local kind = QuestMenu.GetQuestInstanceKind(entry.questID)
		if kind == 1 then
			dungeonCount = dungeonCount + 1
		elseif kind == 2 then
			raidCount = raidCount + 1
		end
	end

	return dungeonCount, raidCount
end

function QuestMenu.ShowTooltip(owner)
	local numQuests, maxQuests = QuestMenu.GetQuestCounts()
	local watched = QuestMenu.GetWatchedList()
	local list = QuestMenu.GetLogQuests()
	local dungeonCount, raidCount = QuestMenu.GetInstanceCounts(list)
	local greyCount = 0
	for _, entry in ipairs(list) do
		if entry.grey and entry.canAbandon then greyCount = greyCount + 1 end
	end

	GameTooltip:SetOwner(owner, "ANCHOR_BOTTOM")
	if numQuests ~= nil and maxQuests ~= nil then
		GameTooltip:SetText(format("%s: %d/%d", QUESTS_LABEL or "Quests", numQuests, maxQuests))
	else
		GameTooltip:SetText(QUESTS_LABEL or "Quests")
	end

	GameTooltip:AddLine(format(MapUtils:Trans("LID_QUESTMENUTRACKEDCOUNT"), #watched), 1, 1, 1)
	if dungeonCount > 0 then
		GameTooltip:AddLine(format(MapUtils:Trans("LID_QUESTMENUDUNGEONCOUNT"), dungeonCount), 0.4, 0.88, 1)
	else
		GameTooltip:AddLine(format(MapUtils:Trans("LID_QUESTMENUDUNGEONCOUNT"), 0), 0.65, 0.65, 0.65)
	end

	if raidCount > 0 then
		GameTooltip:AddLine(format(MapUtils:Trans("LID_QUESTMENURAIDCOUNT"), raidCount), 0.3, 0.85, 0.21)
	else
		GameTooltip:AddLine(format(MapUtils:Trans("LID_QUESTMENURAIDCOUNT"), 0), 0.65, 0.65, 0.65)
	end

	if greyCount > 0 then
		GameTooltip:AddLine(format(MapUtils:Trans("LID_QUESTMENUGREYCOUNT"), greyCount), 0.65, 0.65, 0.65)
	end

	local autoCfg = QuestMenu.GetAutoTrackConfig()
	if autoCfg.enabled then
		GameTooltip:AddLine(format(MapUtils:Trans("LID_QUESTMENUAUTOTRACKSTATUS"), QuestMenu.GetAutoTrackSummary(autoCfg, QuestMenu.GetLogCategories(list))), 1, 0.82, 0, true)
	end

	GameTooltip:AddLine(MapUtils:Trans("LID_QUESTMENURIGHTCLICK"), 0.2, 1, 0.2)
	GameTooltip:Show()
end

function MapUtils:BindQuestCountMenu(button)
	if button == nil or not QuestMenu.IsAvailable() then return end
	button:EnableMouse(true)
	button:RegisterForClicks("RightButtonUp")
	if button.SetPassThroughButtons ~= nil then
		if InCombatLockdown() then
			QuestMenu.pendingPassThrough = QuestMenu.pendingPassThrough or {}
			QuestMenu.pendingPassThrough[button] = true
		else
			button:SetPassThroughButtons("LeftButton")
			if QuestMenu.pendingPassThrough ~= nil then QuestMenu.pendingPassThrough[button] = nil end
		end
	end

	button:SetScript("OnEnter", function(btn) QuestMenu.ShowTooltip(btn) end)
	button:SetScript("OnLeave", function(btn) if GameTooltip:IsOwned(btn) then GameTooltip:Hide() end end)
	button:SetScript("OnClick", function(btn)
		if GameTooltip:IsOwned(btn) then GameTooltip:Hide() end
		MapUtils:ShowEntryMenu(btn, QuestMenu.GetEntries())
	end)
end

function MapUtils:RaiseQuestCountButton(button, minLevel)
	if button == nil then return end
	local bestStrata = map:GetFrameStrata() or "MEDIUM"
	local bestRank = QuestMenu.strataOrder[bestStrata] or 3
	local bestLevel = minLevel or (map:GetFrameLevel() or 1)
	local frames = {
		map,
		map.BorderFrame,
		map.MiniBorderFrame,
		map.TitleCanvasSpacerFrame,
		QuestMapFrame,
		QuestMapFrame and QuestMapFrame.QuestsFrame,
		QuestScrollFrame,
		QuestScrollFrame and QuestScrollFrame.SettingsDropdown,
		QuestScrollFrame and QuestScrollFrame.SearchBox,
		QuestLogCount,
	}
	for _, other in ipairs(frames) do
		if other ~= nil and (other.IsForbidden == nil or not other:IsForbidden()) and other.IsObjectType ~= nil and other:IsObjectType("Frame") and other:IsShown() then
			local strata = other:GetFrameStrata()
			local rank = strata ~= nil and not MapUtils:IsSecret(strata) and QuestMenu.strataOrder[strata] or 0
			if rank > bestRank then
				bestRank = rank
				bestStrata = strata
				bestLevel = (other:GetFrameLevel() or 1) + 10
			elseif rank == bestRank then
				local lvl = (other:GetFrameLevel() or 1) + 10
				if lvl > bestLevel then bestLevel = lvl end
			end
		end
	end

	if button:GetFrameStrata() ~= bestStrata then button:SetFrameStrata(bestStrata) end
	button:SetFrameLevel(math.min(9500, bestLevel))
end

function QuestMenu.SyncBlizzardButton()
	if QuestMenu.blizzButton == nil then return end
	local simpleActive = MapUtils.IsSimpleMapFrameActive ~= nil and MapUtils:IsSimpleMapFrameActive()
	local countObj = QuestLogCount
	local visible
	if countObj ~= nil and countObj:IsObjectType("Frame") then
		visible = not simpleActive
	else
		visible = not simpleActive and countObj ~= nil and countObj:IsShown()
	end

	QuestMenu.blizzButton:SetShown(visible)
	if visible then MapUtils:RaiseQuestCountButton(QuestMenu.blizzButton) end
end

function QuestMenu.AttachBlizzard()
	if QuestMenu.blizzButton ~= nil or not QuestMenu.IsAvailable() then return end
	local countObj = QuestLogCount
	if countObj == nil then return end
	local isFrame = countObj:IsObjectType("Frame")
	local parent = isFrame and countObj or countObj:GetParent()
	if parent == nil then return end
	local button = CreateFrame("Button", nil, parent)
	button:SetPoint("TOPLEFT", countObj, "TOPLEFT", -4, 4)
	button:SetPoint("BOTTOMRIGHT", countObj, "BOTTOMRIGHT", 4, -4)
	MapUtils:BindQuestCountMenu(button)
	QuestMenu.blizzButton = button
	if isFrame then
		countObj:HookScript("OnShow", function()
			QuestMenu.SyncBlizzardButton()
			C_Timer.After(0, QuestMenu.SyncBlizzardButton)
		end)
	end

	QuestMenu.SyncBlizzardButton()
end

function MapUtils:RefreshQuestCountMenu()
	QuestMenu.AttachBlizzard()
	QuestMenu.SyncBlizzardButton()
	C_Timer.After(0, QuestMenu.SyncBlizzardButton)
end

if map.SynchronizeDisplayState ~= nil then
	hooksecurefunc(map, "SynchronizeDisplayState", function()
		MapUtils:LayoutMapMenuButton()
		if MapUtils.IsSimpleMapFrameByLeatrix ~= nil and MapUtils:IsSimpleMapFrameByLeatrix() then MapMenu.ScheduleLeatrixLayout() end
		if QuestMenu.IsAvailable() then MapUtils:RefreshQuestCountMenu() end
	end)
end

map:HookScript("OnShow", function()
	if MapUtils.IsSimpleMapFrameByLeatrix ~= nil and MapUtils:IsSimpleMapFrameByLeatrix() then
		MapUtils:LayoutMapMenuButton()
		MapMenu.ScheduleLeatrixLayout()
	end
end)

if map.OnMapChanged ~= nil then
	hooksecurefunc(map, "OnMapChanged", function()
		if MapUtils.IsSimpleMapFrameByLeatrix ~= nil and MapUtils:IsSimpleMapFrameByLeatrix() then MapMenu.ScheduleLeatrixLayout() end
	end)
end

if map.OnFrameSizeChanged ~= nil then
	hooksecurefunc(map, "OnFrameSizeChanged", function()
		if MapUtils.IsSimpleMapFrameByLeatrix ~= nil and MapUtils:IsSimpleMapFrameByLeatrix() then MapMenu.ScheduleLeatrixLayout() end
	end)
end

if QuestMapFrame ~= nil then
	QuestMapFrame:HookScript("OnShow", function()
		if MapUtils.IsSimpleMapFrameByLeatrix ~= nil and MapUtils:IsSimpleMapFrameByLeatrix() then MapMenu.ScheduleLeatrixLayout() end
	end)
	QuestMapFrame:HookScript("OnHide", function()
		if MapUtils.IsSimpleMapFrameByLeatrix ~= nil and MapUtils:IsSimpleMapFrameByLeatrix() then MapMenu.ScheduleLeatrixLayout() end
	end)
end

local mapMenuRegenFrame = CreateFrame("Frame")
mapMenuRegenFrame:RegisterEvent("PLAYER_LOGIN")
mapMenuRegenFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
mapMenuRegenFrame:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		MapUtils:LayoutMapMenuButton()

		return
	end
	if MapMenu.pendingLayout then
		MapMenu.pendingLayout = nil
		MapUtils:LayoutMapMenuButton()
	end
end)

if QuestMenu.IsAvailable() then
	QuestMenu.AttachBlizzard()
	map:HookScript("OnShow", function() MapUtils:RefreshQuestCountMenu() end)
	map:HookScript("OnHide", function() if QuestMenu.dialog ~= nil and QuestMenu.dialog:IsShown() then QuestMenu.dialog:Hide() end end)
	if QuestMapFrame ~= nil then
		QuestMapFrame:HookScript("OnShow", function() MapUtils:RefreshQuestCountMenu() end)
		QuestMapFrame:HookScript("OnHide", function() MapUtils:RefreshQuestCountMenu() end)
	end

	QuestMenu.watchDirty = true
	local autoFrame = CreateFrame("Frame")
	for _, event in ipairs({"PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "QUEST_WATCH_LIST_CHANGED", "PLAYER_REGEN_ENABLED"}) do
		pcall(autoFrame.RegisterEvent, autoFrame, event)
	end

	autoFrame:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			if QuestMenu.pendingPassThrough ~= nil then
				for btn in pairs(QuestMenu.pendingPassThrough) do
					if btn.SetPassThroughButtons ~= nil then btn:SetPassThroughButtons("LeftButton") end
				end

				wipe(QuestMenu.pendingPassThrough)
			end

			if QuestMenu.pendingAutoTrack then
				local force = QuestMenu.pendingAutoForce
				QuestMenu.pendingAutoTrack = nil
				QuestMenu.pendingAutoForce = nil
				QuestMenu.ApplyAutoTrack(force)
			end

			return
		end

		if event == "QUEST_WATCH_LIST_CHANGED" then
			if QuestMenu.applying then return end
			QuestMenu.watchDirty = true
			if GetTime() - (QuestMenu.lastAcceptTime or 0) <= 2 then QuestMenu.ScheduleAutoTrack(0.05, true) end

			return
		end

		if event == "QUEST_ACCEPTED" then
			QuestMenu.lastAcceptTime = GetTime()
			QuestMenu.watchDirty = true
			QuestMenu.ScheduleAutoTrack(0.15, true)

			return
		end

		if event == "PLAYER_ENTERING_WORLD" then
			QuestMenu.watchDirty = true
			QuestMenu.ScheduleAutoTrack(0.2, true)

			return
		end

		QuestMenu.ScheduleAutoTrack(0.05, false)
	end)
end

MapUtils.ProfileTable("QuestMenu", QuestMenu)
