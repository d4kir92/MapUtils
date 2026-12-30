local _, MapUtils = ...
local LibraryBooks = {
	pinsKey = "LIBRARYBOOKWORLDMAPPINS",
	minimapKey = "LIBRARYBOOKMINIMAPPINS",
	unexploredKey = "LIBRARYBOOKSHOWUNEXPLORED",
	defaults = {
		LIBRARYBOOKWORLDMAPPINS = true,
		LIBRARYBOOKMINIMAPPINS = true,
		LIBRARYBOOKSHOWUNEXPLORED = true
	},
	icon = "Interface\\Icons\\INV_Misc_Book_09",
	cache = {},
	states = {},
	showDelay = 0.2,
	eventDelay = 0.5,
	showRecheck = 30,
}

MapUtils.LibraryBooks = LibraryBooks
function LibraryBooks.Get(key)
	return MapUtils:GetConfig(key, LibraryBooks.defaults[key]) == true
end

function LibraryBooks.Set(key, value)
	MapUtils:SetMapOption(key, value, function() MapUtils:RefreshExploredPins() end)
	MapUtils:SetSharedSetting(key, value)
	if MapUtils.RefreshPinToggles ~= nil then MapUtils:RefreshPinToggles() end
end

function MapUtils:LibraryBookPinsAvailable()
	return MapUtils:IsForever() and type(MapUtils.LIBRARYBOOKS) == "table"
end

function MapUtils:LibraryBookPinsEnabled(minimap, anyMap)
	if not MapUtils:LibraryBookPinsAvailable() then return false end
	if minimap then return (MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("LIBRARYBOOKS")) and LibraryBooks.Get(LibraryBooks.minimapKey) end
	local key = LibraryBooks.pinsKey
	if not MapUtils:IsPinCategoryEnabled(key) then return false end
	if anyMap then return MapUtils:GetPinScopeShown(key, LibraryBooks.defaults[key], false) or MapUtils:GetPinScopeShown(key, LibraryBooks.defaults[key], true) end

	return MapUtils:GetPinScopeShown(key, LibraryBooks.defaults[key], MapUtils:IsPinScopeAzeroth())
end

function MapUtils:RefreshLibraryBooks()
	wipe(LibraryBooks.cache)
	wipe(LibraryBooks.states)
	LibraryBooks.signature = nil
	MapUtils:RefreshExploredPins()
end

function LibraryBooks.GetCachedState(book)
	local entry = LibraryBooks.states[book]
	if entry == nil then
		local state, seen = LibraryBooks.GetState(book)
		entry = {state, seen}
		LibraryBooks.states[book] = entry
	end

	return entry[1], entry[2]
end

function LibraryBooks.IsQuestCompleted(questId)
	if questId == nil then return false end
	if C_QuestLog ~= nil and C_QuestLog.IsQuestFlaggedCompleted ~= nil then
		return C_QuestLog.IsQuestFlaggedCompleted(questId) == true
	end
	if IsQuestFlaggedCompleted ~= nil then
		return IsQuestFlaggedCompleted(questId) == true
	end

	return false
end

function LibraryBooks.GetState(book)
	if LibraryBooks.IsQuestCompleted(book.questId) then return "done", false end
	local api = _G["AzerothCompendiumAPI"]
	if type(api) == "table" and api.GetLibraryBookState ~= nil then
		local state, seen = api.GetLibraryBookState(book.itemId)
		if state == "questflag" then return "done", false end
		if state ~= nil then return state, seen == true end
	end

	local bags = LibraryBooks.GetCount(book.itemId, false)
	if bags > 0 then return "bag", true end
	if LibraryBooks.GetCount(book.itemId, true) > bags then return "bank", true end

	return "missing", false
end

function LibraryBooks.GetCount(itemId, includeBank)
	local getter = C_Item ~= nil and C_Item.GetItemCount or GetItemCount
	if getter == nil then return 0 end

	return tonumber(getter(itemId, includeBank)) or 0
end

function LibraryBooks.GetIcon(book)
	local icon = C_Item ~= nil and C_Item.GetItemIconByID ~= nil and C_Item.GetItemIconByID(book.itemId) or nil

	return icon or LibraryBooks.icon
end

function LibraryBooks.GetName(book)
	local name = C_Item ~= nil and C_Item.GetItemNameByID ~= nil and C_Item.GetItemNameByID(book.itemId) or nil

	return name or book.name
end

function LibraryBooks.GetRect(sourceMapID, mapID, rects)
	local rect = rects[sourceMapID]
	if rect == nil then
		local minX, maxX, minY, maxY = C_Map.GetMapRectOnMap(sourceMapID, mapID)
		if minX == nil or maxX == nil or minY == nil or maxY == nil or maxX <= minX or maxY <= minY then
			rect = false
		else
			rect = {minX, maxX, minY, maxY}
		end

		rects[sourceMapID] = rect
	end

	if not rect then return nil end

	return rect[1], rect[2], rect[3], rect[4]
end

function LibraryBooks.Project(point, mapID, rects)
	if point[1] == mapID then return point[2], point[3] end
	if C_Map == nil or C_Map.GetMapRectOnMap == nil then return nil end
	local minX, maxX, minY, maxY = LibraryBooks.GetRect(point[1], mapID, rects)
	if minX == nil then return nil end
	local x, y = minX + point[2] * (maxX - minX), minY + point[3] * (maxY - minY)
	if x < 0 or x > 1 or y < 0 or y > 1 then return nil end

	return x, y
end

function MapUtils:GetLibraryBookPins(mapID)
	if mapID == nil or not MapUtils:LibraryBookPinsAvailable() then return nil end
	local cached = LibraryBooks.cache[mapID]
	if cached ~= nil then return cached or nil end
	local list, rects = {}, {}
	for _, book in ipairs(MapUtils.LIBRARYBOOKS) do
		local state, seen = LibraryBooks.GetCachedState(book)
		local icon
		if state ~= "done" then
			for _, point in ipairs(book.points) do
				local x, y = LibraryBooks.Project(point, mapID, rects)
				if x ~= nil then
					icon = icon or LibraryBooks.GetIcon(book)
					tinsert(list, {
						kind = "librarybook",
						x = x,
						y = y,
						sourceMapID = point[1],
						source = {
							kind = "librarybook",
							x = point[2],
							y = point[3],
							icon = icon,
							state = state
						},
						icon = icon,
						name = book.name,
						book = book,
						state = state,
						seen = seen or state ~= "missing" and state ~= "questflag"
					})
				end
			end
		end
	end

	if #list == 0 then list = false end
	LibraryBooks.cache[mapID] = list

	return list or nil
end

function MapUtils:AddLibraryBookTooltip(entry)
	local book = entry.book
	GameTooltip:AddLine(LibraryBooks.GetName(book), 1, 1, 1)
	GameTooltip:AddLine(MapUtils:Trans("LID_LIBRARYBOOK"), 0.6, 0.6, 0.6)
	local state = LibraryBooks.GetState(book)
	if state == "bag" then
		GameTooltip:AddLine(MapUtils:Trans("LID_LIBRARYBOOKINBAGS"), 0.4, 1, 0.4)
	elseif state == "bank" then
		GameTooltip:AddLine(MapUtils:Trans("LID_LIBRARYBOOKINBANK"), 0.4, 1, 0.4)
	end

	if book.subzone ~= nil then GameTooltip:AddLine(book.subzone, 1, 0.82, 0) end
	if book.note ~= nil then GameTooltip:AddLine(book.note, 1, 1, 1, true) end
	GameTooltip:AddLine(MapUtils:Trans("LID_LIBRARYBOOKHIDEHINT"), 0.6, 0.6, 0.6, true)
end

function LibraryBooks.GetSignature()
	local parts, states = {}, {}
	for _, book in ipairs(MapUtils.LIBRARYBOOKS) do
		local state, seen = LibraryBooks.GetState(book)
		states[book] = {state, seen}
		tinsert(parts, state .. (seen and "1" or "0"))
	end

	return table.concat(parts), states
end

function LibraryBooks.CheckChanged()
	if not MapUtils:LibraryBookPinsEnabled(false, true) and not MapUtils:LibraryBookPinsEnabled(true) then return end
	local signature, states = LibraryBooks.GetSignature()
	if LibraryBooks.signature == signature then return end
	local first = LibraryBooks.signature == nil
	local hadCache = next(LibraryBooks.cache) ~= nil
	LibraryBooks.signature = signature
	LibraryBooks.states = states
	if first and not hadCache then return end
	wipe(LibraryBooks.cache)
	MapUtils:RefreshExploredPins()
end

function LibraryBooks.ShouldDeferCheck()
	if InCombatLockdown ~= nil and InCombatLockdown() then return true end
	if (WorldMapFrame == nil or not WorldMapFrame:IsShown()) and IsInInstance ~= nil and IsInInstance() then return true end

	return false
end

function LibraryBooks.MarkDirty()
	LibraryBooks.dirty = true
	if LibraryBooks.ShouldDeferCheck() then return end
	if LibraryBooks.checkPending then return end
	LibraryBooks.checkPending = true
	C_Timer.After(
		LibraryBooks.eventDelay,
		function()
			LibraryBooks.checkPending = false
			if LibraryBooks.ShouldDeferCheck() then return end
			LibraryBooks.RunCheck(false)
		end
	)
end

function LibraryBooks.RunCheck(fromShow)
	local now = GetTime()
	local stale = LibraryBooks.signature == nil or fromShow and now - (LibraryBooks.lastCheck or 0) >= LibraryBooks.showRecheck
	if not LibraryBooks.dirty and not stale then return end
	LibraryBooks.dirty = false
	LibraryBooks.lastCheck = now
	LibraryBooks.CheckChanged()
end

function LibraryBooks.OnMapShow()
	if LibraryBooks.showPending then return end
	LibraryBooks.showPending = true
	C_Timer.After(
		LibraryBooks.showDelay,
		function()
			LibraryBooks.showPending = false
			if WorldMapFrame == nil or not WorldMapFrame:IsShown() then return end
			if InCombatLockdown ~= nil and InCombatLockdown() then
				LibraryBooks.dirty = true

				return
			end
			LibraryBooks.RunCheck(true)
		end
	)
end

MapUtils:RegisterSharedSettings({
	["keys"] = {LibraryBooks.pinsKey, LibraryBooks.unexploredKey},
	["getDB"] = function() return MAUTTAB end,
	["get"] = function(key) return LibraryBooks.Get(key) end,
	["set"] = function(key, value) MAUTTAB[key] = value end,
	["onChange"] = function(key, value)
		MapUtils:SetMapOption(key, value, function() MapUtils:RefreshLibraryBooks() end)
		if MapUtils.RefreshPinToggles ~= nil then MapUtils:RefreshPinToggles() end
	end,
})

if MapUtils:LibraryBookPinsAvailable() then
	LibraryBooks.frame = CreateFrame("Frame")
	LibraryBooks.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
	LibraryBooks.frame:RegisterEvent("PLAYER_REGEN_ENABLED")
	LibraryBooks.frame:RegisterEvent("QUEST_TURNED_IN")
	LibraryBooks.frame:RegisterEvent("BAG_UPDATE_DELAYED")
	LibraryBooks.frame:RegisterEvent("BANKFRAME_OPENED")
	LibraryBooks.frame:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
	LibraryBooks.frame:SetScript("OnEvent", MapUtils.ProfileEvent("librarybooks OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			if LibraryBooks.dirty then LibraryBooks.MarkDirty() end

			return
		end

		LibraryBooks.MarkDirty()
	end))
	if WorldMapFrame ~= nil then WorldMapFrame:HookScript("OnShow", function() LibraryBooks.OnMapShow() end) end
end
MapUtils.ProfileTable("LibraryBooks", LibraryBooks)
