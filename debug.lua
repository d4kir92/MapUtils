local _, MapUtils = ...
local UPDATE_INTERVAL = 0.05
local OFFSET_X = 18
local OFFSET_Y = -8
local debugging = false
local display = nil
local updater = nil
local function CreateDisplay()
	if display ~= nil then return display end
	display = CreateFrame("FRAME", nil, UIParent)
	display:SetFrameStrata("TOOLTIP")
	display:SetSize(1, 1)
	display.text = display:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	display.text:SetPoint("TOPLEFT")
	display.text:SetJustifyH("LEFT")
	local font, size = display.text:GetFont()
	if font ~= nil then display.text:SetFont(font, size, "OUTLINE") end
	display:Hide()

	return display
end

local function GetCursorMapPos()
	if WorldMapFrame == nil then return nil end
	local container = WorldMapFrame.ScrollContainer
	if container == nil or container.GetNormalizedCursorPosition == nil then return nil end
	local x, y = MapUtils:GetCanvasCursorPosition(container)
	if x == nil or y == nil then return nil end
	if x < 0 or x > 1 or y < 0 or y > 1 then return nil end

	return x, y
end

local function Update()
	if display == nil then return end
	if not debugging or WorldMapFrame == nil or WorldMapFrame:IsShown() ~= true then
		display:Hide()

		return
	end

	MapUtils:RefreshDebugPinContext()
	local x, y = GetCursorMapPos()
	if x == nil then
		display:Hide()

		return
	end

	local mapID = WorldMapFrame:GetMapID()
	local hovered = mapID and C_Map.GetMapInfoAtPosition(mapID, x, y)
	local maskMapID = hovered and hovered.mapID or mapID
	local cx, cy = GetCursorPosition()
	local masks = MapUtils:GetMapMaskFilenamesAtCursor(maskMapID, cx, cy)
	local filenames = #masks > 0 and table.concat(masks, "\n") or "-"
	local zoomText = MapUtils.GetZoomDebugText ~= nil and MapUtils:GetZoomDebugText(WorldMapFrame.ScrollContainer)
	local zoomLine = zoomText ~= nil and ("\n" .. zoomText) or ""
	display.text:SetText(format("uiMapID: %s\n%.3f, %.3f%s\nMasks (%s)\n%s", tostring(mapID), x * 100, y * 100, zoomLine, tostring(maskMapID), filenames))
	display:SetSize(display.text:GetStringWidth(), display.text:GetStringHeight())
	local scale = UIParent:GetEffectiveScale()
	display:ClearAllPoints()
	display:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", cx / scale + OFFSET_X, cy / scale + OFFSET_Y)
	display:Show()
end

local function OnUpdate(self, elapsed)
	self.elapsed = self.elapsed + elapsed
	if self.elapsed < UPDATE_INTERVAL then return end
	self.elapsed = 0
	Update()
end

local function GetUpdater()
	if updater ~= nil then return updater end
	if WorldMapFrame == nil then return nil end
	updater = CreateFrame("FRAME", nil, WorldMapFrame)
	updater.elapsed = 0

	return updater
end

function MapUtils:PrintPlayerPosition()
	local mapID = C_Map.GetBestMapForUnit("player")
	if MapUtils:IsSecret(mapID) then mapID = nil end
	local pos = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
	if pos ~= nil then
		local x, y = pos:GetXY()
		if not MapUtils:AnySecret(x, y) and type(x) == "number" and type(y) == "number" then
			MapUtils:INFO(format("uiMapID: %s  %.3f, %.3f", tostring(mapID), x * 100, y * 100))
		else
			MapUtils:INFO(format("uiMapID: %s  secret map position", tostring(mapID)))
		end
	else
		MapUtils:INFO(format("uiMapID: %s  no map position", tostring(mapID)))
	end

	local wy, wx, wz, instanceID = UnitPosition("player")
	if wx ~= nil and not MapUtils:AnySecret(wy, wx, wz, instanceID) then
		MapUtils:INFO(format("World: x %.2f, y %.2f, z %.2f, instanceID %s", wx, wy, wz or 0, tostring(instanceID)))
	else
		MapUtils:INFO("World position not available here")
	end
end

local PinEdit = {
	["tracked"] = {},
	["addEntries"] = {},
	["instanceEntries"] = {},
	["instanceRows"] = {},
	["worldKinds"] = {"pier", "dungeon", "flight", "meetingstone", "spirithealer", "crossing"},
	["instanceKinds"] = {"boss", "item", "entrance", "level"},
	["addKindIndex"] = 1,
	["steps"] = {0.1, 0.01, 0.001},
	["arrows"] = {{"^", 28, 0, 0, -1}, {"<", 0, -22, -1, 0}, {">", 56, -22, 1, 0}, {"v", 28, -44, 0, 1}},
	["patrolMode"] = false,
	["patrolPoint"] = nil,
	["patrolPreview"] = false,
}

function PinEdit.Round3(value)
	value = math.min(math.max(value, 0), 1)

	return math.floor(value * 1000 + 0.5) / 1000
end

function PinEdit.ClonePath(path)
	if type(path) ~= "table" or #path == 0 then return nil end
	local copy = {}
	for i = 1, #path do
		local pt = path[i]
		if type(pt) == "table" and tonumber(pt[1]) ~= nil and tonumber(pt[2]) ~= nil then
			tinsert(copy, {PinEdit.Round3(tonumber(pt[1])), PinEdit.Round3(tonumber(pt[2]))})
		end
	end
	if #copy == 0 then return nil end

	return copy
end

function PinEdit.SamePath(a, b)
	local na = type(a) == "table" and #a or 0
	local nb = type(b) == "table" and #b or 0
	if na ~= nb then return false end
	for i = 1, na do
		if math.abs((a[i][1] or 0) - (b[i][1] or 0)) > 0.0005 or math.abs((a[i][2] or 0) - (b[i][2] or 0)) > 0.0005 then return false end
	end

	return true
end

function PinEdit.FormatPatrol(path, loop, speed)
	if type(path) ~= "table" or #path < 2 then return nil end
	local pts = {}
	for i = 1, #path do
		tinsert(pts, format("{%.3f, %.3f}", path[i][1], path[i][2]))
	end
	local out = "path = {" .. table.concat(pts, ", ") .. "}"
	if loop == true then out = out .. ", loop = true" end
	if type(speed) == "number" and math.abs(speed - 0.015) > 0.0005 then out = out .. format(", speed = %.3f", speed) end

	return out
end

function PinEdit.GetKind(entry)
	return entry.kind or "pier"
end

function PinEdit.GetTable(key)
	if type(MAUTTAB) ~= "table" then return {} end
	if type(MAUTTAB[key]) ~= "table" then MAUTTAB[key] = {} end

	return MAUTTAB[key]
end

function PinEdit.GetKey(mapID, entry)
	return format("%s|%s|%.5f|%.5f%s", PinEdit.GetKind(entry), tostring(mapID), entry.origX, entry.origY, entry.nodeID ~= nil and "|" .. entry.nodeID or "")
end

function PinEdit.Round(value)
	value = math.min(math.max(value, 0), 1)

	return math.floor(value * 100000 + 0.5) / 100000
end

function PinEdit.GetMapName(mapID)
	local info = tonumber(mapID) ~= nil and C_Map.GetMapInfo(tonumber(mapID)) or nil
	if info ~= nil and info.name ~= nil and info.name ~= "" then return info.name end

	return "?"
end

function PinEdit.Describe(entry)
	if entry == nil then return "" end
	if entry.kind == "crossing" then return format("dest %s %s", tostring(entry.destMapID), entry.name or "") end

	return entry.name or (entry.kind == "spirithealer" and MapUtils:Trans("LID_SPIRITHEALER")) or ""
end

function PinEdit.GetDirection(up)
	return up == true and "up" or "down"
end

function PinEdit.FormatEdit(key, edit)
	local kind, mapID, x, y = strsplit("|", key)
	local tracked = PinEdit.tracked[key]
	local text = format("%s [%s] {%s, %s} -> ", kind, mapID, x, y)
	if edit.deleted then
		text = text .. "delete"
	else
		text = text .. format("{%.5f, %.5f", edit.x or edit[1], edit.y or edit[2])
		if edit.up ~= nil then text = text .. ", " .. PinEdit.GetDirection(edit.up) end
		if edit.dest ~= nil then text = text .. ", dest " .. edit.dest end
		for _, field in ipairs({"name", "instance", "target", "faction", "entrance", "pair"}) do
			if edit[field] ~= nil then text = text .. ", " .. field .. " " .. tostring(edit[field]) end
		end
		local patrolStr = PinEdit.FormatPatrol(edit.path, edit.loop, edit.speed)
		if patrolStr ~= nil then
			text = text .. ", " .. patrolStr
		elseif edit.path == false then
			text = text .. ", path = nil"
		end
		text = text .. "}"
	end

	if tracked ~= nil then text = format("%s -- %s", text, PinEdit.Describe(tracked[2])) end

	return text
end

function PinEdit.FormatAdd(record)
	local text = format("%s [%s] add {%.5f, %.5f", record.kind or "crossing", tostring(record.map), record.x, record.y)
	if record.dest ~= nil then text = text .. ", dest " .. tostring(record.dest) end
	if record.kind == nil or record.kind == "crossing" or record.kind == "level" then text = text .. ", " .. PinEdit.GetDirection(record.up) end
	for _, field in ipairs({"name", "instance", "target", "faction", "entrance", "pair"}) do
		if record[field] ~= nil then text = text .. ", " .. field .. " " .. tostring(record[field]) end
	end
	local patrolStr = PinEdit.FormatPatrol(record.path, record.loop, record.speed)
	if patrolStr ~= nil then text = text .. ", " .. patrolStr end
	return text .. "} -- " .. (record.name or PinEdit.GetMapName(record.dest))
end

function PinEdit.Track(mapID, entry)
	if entry.kind == "pier" and entry.destMapID == nil and entry.routes ~= nil and entry.routes[1] ~= nil then entry.destMapID = entry.routes[1].mapID end
	entry.origX = entry.x
	entry.origY = entry.y
	entry.origUp = entry.up
	entry.origDest = entry.destMapID
	entry.origRoutes = entry.routes
	entry.origName = entry.name
	entry.origInstance = entry.instance
	entry.origInstanceMap = entry.instanceMap
	entry.origInstanceMapLevel = entry.instanceMapLevel
	entry.origTarget = entry.target
	entry.origFaction = entry.faction
	entry.origEntrance = entry.entrance
	entry.origPair = entry.pair
	entry.origPath = PinEdit.ClonePath(entry.path)
	entry.origLoop = entry.loop == true
	entry.origSpeed = entry.speed
	local key = PinEdit.GetKey(mapID, entry)
	PinEdit.tracked[key] = {mapID, entry}
	local edit = PinEdit.GetTable("PINEDITS")[key]
	if type(edit) ~= "table" then return end
	entry.x = edit.x or edit[1] or entry.x
	entry.y = edit.y or edit[2] or entry.y
	if edit.up ~= nil then entry.up = edit.up end
	if edit.dest ~= nil then
		entry.destMapID = edit.dest
		entry.name = PinEdit.GetMapName(edit.dest)
	end

	for _, field in ipairs({"name", "instance", "target", "faction", "entrance", "pair"}) do
		if edit[field] ~= nil then entry[field] = edit[field] end
	end
	if edit.path == false then
		entry.path = nil
		entry.loop = false
		entry.speed = nil
	elseif type(edit.path) == "table" then
		entry.path = PinEdit.ClonePath(edit.path)
		entry.loop = edit.loop == true
		entry.speed = tonumber(edit.speed)
	end
	if entry.kind == "pier" and entry.destMapID ~= nil then entry.routes = {{dest = PinEdit.GetMapName(entry.destMapID), mapID = entry.destMapID}} end
	if edit.instance ~= nil then entry.instanceMap, entry.instanceMapLevel = nil, nil end
	entry.deleted = edit.deleted == true
	entry.worldPos = nil
end

function PinEdit.GetAddEntry(record)
	local entry = PinEdit.addEntries[record]
	if entry == nil then
		entry = {tips = {}, routes = {}, added = record}
		PinEdit.addEntries[record] = entry
	end
	entry.kind = record.kind or "crossing"
	entry.pinMapID = type(record.map) == "number" and record.map or nil
	if entry.x ~= record.x or entry.y ~= record.y then entry.worldPos = nil end
	entry.x, entry.y = record.x, record.y
	entry.up = record.up == true
	entry.destMapID = record.dest
	entry.name = record.name or PinEdit.GetMapName(record.dest)
	entry.instance = record.instance
	entry.target = record.target
	entry.faction = record.faction or ((entry.kind == "pier" or entry.kind == "flight") and "Neutral" or nil)
	entry.entrance = record.entrance
	entry.pair = record.pair
	entry.path = PinEdit.ClonePath(record.path)
	entry.loop = record.loop == true
	entry.speed = tonumber(record.speed)
	entry.discoveryKnown = entry.kind == "flight"
	entry.undiscovered = false
	if entry.kind == "pier" and entry.destMapID ~= nil then entry.routes = {{dest = PinEdit.GetMapName(entry.destMapID), mapID = entry.destMapID}} end
	return entry
end

function MapUtils:IsPinEditable(entry)
	return entry ~= nil and entry.x ~= nil and entry.y ~= nil and entry.kind ~= "librarybook"
end

function MapUtils:ApplyPinEdits(mapID, list, enabledKinds)
	local result = {}
	for _, entry in ipairs(list or {}) do
		if entry.origX == nil and entry.added == nil and MapUtils:IsPinEditable(entry) then PinEdit.Track(mapID, entry) end
		if not entry.deleted or debugging then tinsert(result, entry) end
	end
	if type(enabledKinds) ~= "table" then enabledKinds = {crossing = enabledKinds == true} end
	for _, record in ipairs(PinEdit.GetTable("PINADDS")) do
		local kind = record.kind or "crossing"
		if record.map == mapID and (debugging or enabledKinds[kind]) then tinsert(result, PinEdit.GetAddEntry(record)) end
	end
	if #result == 0 then return nil end
	return result
end

function MapUtils:GetDebugInstancePins(info, skipRefresh)
	if info == nil or info.key == nil then return nil end
	local mapKey = "instance:" .. info.key
	PinEdit.instanceMapKey = mapKey
	if PinEdit.instanceRows[mapKey] ~= nil then return PinEdit.instanceRows[mapKey] end
	local entries = {}
	for _, row in ipairs(MapUtils.INSTANCEPINS ~= nil and MapUtils.INSTANCEPINS[info.key] or {}) do
		local entry = PinEdit.instanceEntries[row]
		if entry == nil then
			entry = {
				kind = row[1],
				x = row[2],
				y = row[3],
				target = row[4],
				up = row[1] == "level" and row[5] == true or nil,
				pair = row[1] == "level" and row.pair or nil,
				name = row[1] == "boss" and row[5] or nil,
				path = row[1] == "boss" and PinEdit.ClonePath(row.path) or nil,
				loop = row[1] == "boss" and row.loop == true or false,
				speed = row[1] == "boss" and row.speed or nil,
				row = row,
			}
			PinEdit.instanceEntries[row] = entry
		end
		tinsert(entries, entry)
	end
	local rows = {}
	for _, entry in ipairs(MapUtils:ApplyPinEdits(mapKey, entries, {boss = true, item = true, entrance = true, level = true}) or {}) do
		local row = {}
		for key, value in pairs(entry.row or {}) do row[key] = value end
		row[1], row[2], row[3], row[4] = entry.kind, entry.x, entry.y, entry.target
		if entry.kind == "level" then
			row[5] = entry.up == true or nil
			row.pair = type(entry.pair) == "string" and entry.pair ~= "" and entry.pair or nil
		end
		if entry.kind == "boss" then
			row[5] = entry.name or "Boss"
			if entry.target ~= entry.origTarget then row[7] = nil end
			row.path = entry.path
			row.loop = entry.loop == true
			row.speed = entry.speed
		end
		if entry.kind == "item" and row[4] == nil then row[4] = 134400 end
		if debugging then row.debugEntry, row.debugMapKey = entry, mapKey end
		tinsert(rows, row)
	end
	PinEdit.instanceRows[mapKey] = rows
	if not skipRefresh then PinEdit.Refresh() end
	return rows
end

function MapUtils:ClearDebugInstancePins()
	wipe(PinEdit.instanceRows)
end

function MapUtils:RefreshDebugPinContext()
	local instance = MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()
	if PinEdit.instanceContext == instance then return end
	PinEdit.instanceContext = instance
	PinEdit.addKindIndex = 1
	PinEdit.Refresh()
end
function PinEdit.RefreshPins()
	MapUtils:RefreshPins()
	if MapUtils.RefreshInstanceMap ~= nil then MapUtils:RefreshInstanceMap() end
end
function MapUtils:GetDebugPinAlpha(entry)
	if entry.deleted then return 0.25 end
	if debugging and PinEdit.selected ~= nil and PinEdit.selected ~= entry then return 0.5 end

	return 1
end

function PinEdit.CreateButton(parent, label, width, onClick)
	local button = MapUtils:CreateButton(nil, parent)
	button:SetSize(width, width <= 26 and 22 or 24)
	button:SetText(label)
	button:SetScript("OnClick", onClick)

	return button
end

function PinEdit.CreateInput(parent, label, x, y, onApply, textInput)
	local text = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	text:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 4)
	text:SetText(label)
	local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	box:SetSize(80, 18)
	box:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 22, y)
	box:SetAutoFocus(false)
	box.label = text
	box:SetScript("OnEnterPressed", function(self)
		local input = self:GetText():gsub(",", ".")
		local value = textInput and self:GetText() or tonumber(input)
		self:ClearFocus()
		if value ~= nil and PinEdit.selected ~= nil then
			onApply(PinEdit.selected, value)
		else
			PinEdit.Refresh()
		end
	end)

	box:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
		PinEdit.Refresh()
	end)

	return box
end

function PinEdit.Save(entry)
	if entry.added ~= nil then
		entry.added.x = entry.x
		entry.added.y = entry.y
		entry.added.up = entry.up == true
		entry.added.dest = entry.destMapID
		entry.added.path = PinEdit.ClonePath(entry.path)
		entry.added.loop = entry.loop == true or nil
		entry.added.speed = tonumber(entry.speed)
		for _, field in ipairs({"name", "instance", "target", "faction", "entrance", "pair"}) do
			entry.added[field] = entry[field]
		end

		return
	end

	local edits = PinEdit.GetTable("PINEDITS")
	local key = PinEdit.GetKey(PinEdit.selectedMapID, entry)
	local edit = {}
	local changed = false
	if math.abs(entry.x - entry.origX) > 0.000001 or math.abs(entry.y - entry.origY) > 0.000001 then changed = true end
	if (entry.kind == "crossing" or entry.kind == "level") and (entry.up == true) ~= (entry.origUp == true) then
		edit.up = entry.up == true
		changed = true
	end

	if entry.destMapID ~= entry.origDest then
		edit.dest = entry.destMapID
		changed = true
	end

	for _, field in ipairs({"name", "instance", "target", "faction", "entrance", "pair"}) do
		local original = "orig" .. field:sub(1, 1):upper() .. field:sub(2)
		if entry[field] ~= entry[original] and entry[field] ~= nil then
			edit[field] = entry[field]
			changed = true
		end
	end
	local pathChanged = not PinEdit.SamePath(entry.path, entry.origPath) or (entry.loop == true) ~= (entry.origLoop == true) or entry.speed ~= entry.origSpeed
	if entry.kind == "boss" and pathChanged then
		if type(entry.path) == "table" and #entry.path > 0 then
			edit.path = PinEdit.ClonePath(entry.path)
			edit.loop = entry.loop == true or nil
			edit.speed = tonumber(entry.speed)
		else
			edit.path = false
		end
		changed = true
	end
	if entry.deleted then
		edit.deleted = true
		changed = true
	end

	if not changed then
		edits[key] = nil

		return
	end

	edit.x = entry.x
	edit.y = entry.y
	edits[key] = edit
end

function PinEdit.Update(entry)
	entry.worldPos = nil
	if MapUtils.InvalidateInstancePatrol ~= nil and entry.path ~= nil then MapUtils:InvalidateInstancePatrol(entry.path) end
	if entry.kind == "level" and MapUtils.InvalidateInstanceLevelPairs ~= nil then MapUtils:InvalidateInstanceLevelPairs() end
	PinEdit.Save(entry)
	PinEdit.RefreshPins()
	PinEdit.Refresh()
end

function PinEdit.SetPos(x, y)
	local entry = PinEdit.selected
	if entry == nil then return end
	if entry.kind == "boss" and PinEdit.patrolPoint ~= nil and type(entry.path) == "table" and entry.path[PinEdit.patrolPoint] ~= nil then
		local rx, ry = PinEdit.Round3(x), PinEdit.Round3(y)
		entry.path[PinEdit.patrolPoint][1] = rx
		entry.path[PinEdit.patrolPoint][2] = ry
		if PinEdit.patrolPoint == 1 then
			entry.x = rx
			entry.y = ry
		end
		PinEdit.Update(entry)
		return
	end
	entry.x = PinEdit.Round(x)
	entry.y = PinEdit.Round(y)
	if entry.kind == "boss" and type(entry.path) == "table" and entry.path[1] ~= nil then
		entry.path[1][1] = PinEdit.Round3(entry.x)
		entry.path[1][2] = PinEdit.Round3(entry.y)
	end
	PinEdit.Update(entry)
end

function PinEdit.AddPatrolPoint(u, v)
	local entry = PinEdit.selected
	if entry == nil or entry.kind ~= "boss" then return end
	if type(entry.path) ~= "table" or #entry.path == 0 then
		entry.path = {{PinEdit.Round3(entry.x), PinEdit.Round3(entry.y)}}
	end
	local last = entry.path[#entry.path]
	local nx = u ~= nil and PinEdit.Round3(u) or PinEdit.Round3(math.min(0.98, last[1] + 0.04))
	local ny = v ~= nil and PinEdit.Round3(v) or PinEdit.Round3(last[2])
	tinsert(entry.path, {nx, ny})
	PinEdit.patrolPoint = #entry.path
	PinEdit.Update(entry)
end

function PinEdit.RemovePatrolPoint(index)
	local entry = PinEdit.selected
	if entry == nil or entry.kind ~= "boss" or type(entry.path) ~= "table" or #entry.path == 0 then return end
	local idx = index or PinEdit.patrolPoint or #entry.path
	if idx < 1 or idx > #entry.path then return end
	tremove(entry.path, idx)
	if #entry.path == 0 then
		entry.path = nil
		PinEdit.patrolPoint = nil
	else
		if idx == 1 then
			entry.x = entry.path[1][1]
			entry.y = entry.path[1][2]
		end
		PinEdit.patrolPoint = math.min(idx, #entry.path)
	end
	PinEdit.Update(entry)
end

function PinEdit.ClearPatrol()
	local entry = PinEdit.selected
	if entry == nil or entry.kind ~= "boss" then return end
	entry.path = nil
	entry.loop = false
	entry.speed = nil
	PinEdit.patrolPoint = nil
	PinEdit.patrolMode = false
	PinEdit.patrolPreview = false
	PinEdit.Update(entry)
end

function PinEdit.TogglePatrolLoop()
	local entry = PinEdit.selected
	if entry == nil or entry.kind ~= "boss" then return end
	entry.loop = entry.loop ~= true
	PinEdit.Update(entry)
end

function MapUtils:GetDebugPatrolState()
	if not debugging or PinEdit.selected == nil or PinEdit.selected.kind ~= "boss" then return nil end
	return PinEdit.selected, PinEdit.patrolPoint, not PinEdit.patrolPreview
end

function MapUtils:OnDebugPatrolPointClick(index, button, entry)
	if not debugging or entry == nil then return end
	if PinEdit.selected ~= entry then PinEdit.selected = entry end
	if button == "RightButton" then
		PinEdit.RemovePatrolPoint(index)
		return
	end
	PinEdit.patrolPoint = PinEdit.patrolPoint == index and nil or index
	PinEdit.RefreshPins()
	PinEdit.Refresh()
end

function PinEdit.GetRouteHost()
	if PinEdit.routeHost == nil then
		PinEdit.routeHost = {
			getTarget = function()
				local instID = MapUtils.activeInstanceID
				if instID == nil then return nil end
				local artID = MapUtils.ResolveInstanceArtID ~= nil and MapUtils:ResolveInstanceArtID(MapUtils.activeInstanceArtKey) or tonumber(MapUtils.activeInstanceArtKey)
				return {
					instanceID = instID,
					instanceName = MapUtils.activeInstanceName ~= nil and MapUtils:TransName(MapUtils.activeInstanceName) or tostring(instID),
					art = artID,
				}
			end,
			switchFloor = function(destArt)
				if MapUtils.SelectInstanceMapLevel ~= nil then MapUtils:SelectInstanceMapLevel(destArt) end
			end,
			getBossName = function(npcID)
				local bosses = MapUtils.INSTANCEPININFO and MapUtils.INSTANCEPININFO.bosses
				local b = bosses and bosses[npcID]
				return b ~= nil and MapUtils:TransName(b[1]) or tostring(npcID)
			end,
			getLevelName = function(artID)
				return MapUtils.ResolveInstanceArtKey ~= nil and MapUtils:ResolveInstanceArtKey(artID) or tostring(artID)
			end,
			getSavedStore = function()
				MAUTTAB = MAUTTAB or {}
				return MAUTTAB
			end,
			onChanged = function()
				PinEdit.RefreshPins()
				PinEdit.Refresh()
			end,
		}
	end
	return PinEdit.routeHost
end

function MapUtils:HandleDebugRoutePinClick(pin, button)
	if not debugging or button ~= "LeftButton" or pin == nil or pin.row == nil or MapUtils.InstanceRouteDebug == nil or not MapUtils.InstanceRouteDebug:CanHandleClick() then return false end
	local artID = MapUtils.ResolveInstanceArtID ~= nil and MapUtils:ResolveInstanceArtID(MapUtils.activeInstanceArtKey) or tonumber(MapUtils.activeInstanceArtKey)
	if artID == nil then return false end
	local arg = pin.row[4]
	if pin.row[1] == "level" and arg ~= nil and MapUtils.ResolveInstanceArtID ~= nil then
		arg = MapUtils:ResolveInstanceArtID(arg) or arg
	end
	return MapUtils.InstanceRouteDebug:HandlePinClick(pin.row[1], artID, pin.row[2], pin.row[3], arg, button, nil, nil, pin.row[1] == "level" and pin.row.pair or pin.row.label)
end

function MapUtils:HandleDebugInstanceCanvasClick(artKey, u, v, button)
	if not debugging or button ~= "LeftButton" then return false end
	if MapUtils.InstanceRouteDebug ~= nil and MapUtils.InstanceRouteDebug:CanHandleClick() then
		local artID = MapUtils.ResolveInstanceArtID ~= nil and MapUtils:ResolveInstanceArtID(artKey) or tonumber(artKey)
		if artID ~= nil and MapUtils.InstanceRouteDebug:HandleCanvasClick(artID, u, v, button) then return true end
	end
	if not IsShiftKeyDown() or PinEdit.selected == nil then return false end
	if artKey == nil or PinEdit.selectedMapID ~= ("instance:" .. tostring(artKey)) then return false end
	if PinEdit.selected.kind == "boss" and PinEdit.patrolMode then
		PinEdit.AddPatrolPoint(u, v)
		return true
	end
	PinEdit.SetPos(u, v)
	return true
end

function PinEdit.SetDest(entry, value)
	value = math.floor(value)
	if C_Map.GetMapInfo(value) == nil then
		MapUtils:INFO(format("uiMapID %d is unknown to this client", value))
		PinEdit.Refresh()

		return
	end

	entry.destMapID = value
	entry.name = value == entry.origDest and entry.origName or PinEdit.GetMapName(value)
	if entry.kind == "pier" then entry.routes = {{dest = PinEdit.GetMapName(value), mapID = value}} end
	PinEdit.Update(entry)
end

function PinEdit.ToggleUp()
	local entry = PinEdit.selected
	if entry == nil or (entry.kind ~= "crossing" and entry.kind ~= "level") then return end
	entry.up = entry.up ~= true
	PinEdit.Update(entry)
end

function PinEdit.ShowPairMenu(owner)
	local entry = PinEdit.selected
	if entry == nil or entry.kind ~= "level" then return end
	local letters = {"", "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L"}
	if MapUtils.ShowEntryMenu ~= nil then
		local entries = {}
		for _, letter in ipairs(letters) do
			local label = letter == "" and "Auto" or letter
			tinsert(entries, {
				["text"] = label,
				["radio"] = true,
				["checked"] = function() return (entry.pair or "") == letter end,
				["func"] = function()
					entry.pair = letter ~= "" and letter or nil
					PinEdit.Update(entry)
				end,
			})
		end

		MapUtils:ShowEntryMenu(owner, entries)

		return
	end

	local cur = entry.pair or ""
	local nextIdx = 1
	for i, letter in ipairs(letters) do
		if letter == cur then
			nextIdx = i % #letters + 1
			break
		end
	end
	entry.pair = letters[nextIdx] ~= "" and letters[nextIdx] or nil
	PinEdit.Update(entry)
end

function PinEdit.Reset()
	local entry = PinEdit.selected
	if entry == nil or entry.added ~= nil then return end
	entry.x = entry.origX
	entry.y = entry.origY
	entry.up = entry.origUp
	entry.destMapID = entry.origDest
	entry.instanceMap = entry.origInstanceMap
	entry.instanceMapLevel = entry.origInstanceMapLevel
	entry.name = entry.origName
	for _, field in ipairs({"instance", "target", "faction", "entrance", "pair"}) do
		entry[field] = entry["orig" .. field:sub(1, 1):upper() .. field:sub(2)]
	end
	entry.path = PinEdit.ClonePath(entry.origPath)
	entry.loop = entry.origLoop == true
	entry.speed = entry.origSpeed
	PinEdit.patrolPoint = nil
	PinEdit.patrolMode = false
	if entry.kind == "pier" then entry.routes = entry.origRoutes or entry.routes end
	entry.deleted = false
	PinEdit.Update(entry)
end

function PinEdit.Delete()
	local entry = PinEdit.selected
	if entry == nil then return end
	if entry.added == nil then
		entry.deleted = not entry.deleted
		PinEdit.Update(entry)

		return
	end

	local adds = PinEdit.GetTable("PINADDS")
	for index = #adds, 1, -1 do
		if adds[index] == entry.added then tremove(adds, index) end
	end

	PinEdit.addEntries[entry.added] = nil
	PinEdit.selected = nil
	PinEdit.RefreshPins()
	PinEdit.Refresh()
end

function PinEdit.Add(up, kind)
	local instance = MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()
	local kinds = instance and PinEdit.instanceKinds or PinEdit.worldKinds
	kind = kind or kinds[PinEdit.addKindIndex] or kinds[1]
	local mapID = instance and PinEdit.instanceMapKey or WorldMapFrame:GetMapID()
	if mapID == nil then return end
	local record = {
		["map"] = mapID,
		["kind"] = kind,
		["name"] = kind == "spirithealer" and MapUtils:Trans("LID_SPIRITHEALER") or kind,
		["faction"] = (kind == "pier" or kind == "flight") and "Neutral" or nil,
		["entrance"] = kind == "dungeon" and "dungeon" or nil,
		["target"] = kind == "item" and 134400 or kind == "entrance" and "dungeon" or kind == "level" and mapID:sub(10) or nil,
		["x"] = 0.5,
		["y"] = 0.5,
		["up"] = up == true
	}

	tinsert(PinEdit.GetTable("PINADDS"), record)
	PinEdit.selected = PinEdit.GetAddEntry(record)
	PinEdit.selectedMapID = mapID
	PinEdit.RefreshPins()
	PinEdit.Refresh()
	PinEdit.editor.name:SetFocus()
end

function PinEdit.ResetAll()
	for _, tracked in pairs(PinEdit.tracked) do
		local entry = tracked[2]
		entry.x = entry.origX
		entry.y = entry.origY
		entry.up = entry.origUp
		entry.destMapID = entry.origDest
		entry.instanceMap = entry.origInstanceMap
		entry.instanceMapLevel = entry.origInstanceMapLevel
		entry.name = entry.origName
		for _, field in ipairs({"instance", "target", "faction", "entrance", "pair"}) do
			entry[field] = entry["orig" .. field:sub(1, 1):upper() .. field:sub(2)]
		end
		entry.path = PinEdit.ClonePath(entry.origPath)
		entry.loop = entry.origLoop == true
		entry.speed = entry.origSpeed
		if entry.kind == "pier" then entry.routes = entry.origRoutes or entry.routes end
		entry.deleted = false
		entry.worldPos = nil
	end

	if type(MAUTTAB) == "table" then
		MAUTTAB["PINEDITS"] = {}
		MAUTTAB["PINADDS"] = {}
	end
	if MapUtils.InstanceRouteDebug ~= nil then MapUtils.InstanceRouteDebug:ResetAll(PinEdit.GetRouteHost()) end
	if MapUtils.InvalidateInstanceLevelPairs ~= nil then MapUtils:InvalidateInstanceLevelPairs() end

	wipe(PinEdit.addEntries)
	PinEdit.selected = nil
	PinEdit.patrolPoint = nil
	PinEdit.patrolMode = false
	PinEdit.patrolPreview = false
	PinEdit.RefreshPins()
	PinEdit.Refresh()
end

function PinEdit.CreateWindow(name, width, height)
	local window = MapUtils:CreateUIWindow({
		name = name, parent = WorldMapFrame, width = width, height = height,
		title = "MapUtils Debug", resizable = false, escClose = false,
	})
	window:ClearAllPoints()
	window:SetFrameStrata("DIALOG")
	window.scrollFrame:Hide()
	if window.scrollBar ~= nil then window.scrollBar:Hide() end
	window.TitleText = window.titleBar.Title
	return window
end

function PinEdit.CreateTypeDropdown(parent)
	local modern = not MapUtils:IsForever() and not MapUtils:IsGamepadUI() and MapUtils:CheckTemplates("WowStyle1DropdownTemplate")
	local dropdown = modern and CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate") or MapUtils:CreateButton(nil, parent)
	dropdown:SetSize(160, 24)
	local function Select(index)
		PinEdit.addKindIndex = index
		PinEdit.Refresh()
	end
	if modern then
		dropdown:SetupMenu(function(_, root)
			local instance = MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()
			for index, kind in ipairs(instance and PinEdit.instanceKinds or PinEdit.worldKinds) do
				root:CreateRadio(kind, function() return PinEdit.addKindIndex == index end, function() Select(index) end)
			end
		end)
	else
		dropdown:SetScript("OnClick", function(button)
			local instance = MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()
			local entries = {}
			for index, kind in ipairs(instance and PinEdit.instanceKinds or PinEdit.worldKinds) do
				tinsert(entries, {text = kind, checked = function() return PinEdit.addKindIndex == index end, func = function() Select(index) end})
			end
			MapUtils:ShowContextMenu(button, entries)
		end)
	end
	return dropdown
end

function PinEdit.GetActivePos(entry)
	if entry.kind == "boss" and PinEdit.patrolPoint ~= nil and type(entry.path) == "table" and entry.path[PinEdit.patrolPoint] ~= nil then
		return entry.path[PinEdit.patrolPoint][1], entry.path[PinEdit.patrolPoint][2]
	end
	return entry.x, entry.y
end

function PinEdit.CreateUI()
	if PinEdit.editor ~= nil then return end
	local editor = PinEdit.CreateWindow("MapUtilsDebugPinEditor", 316, 360)
	editor:SetPoint("TOPLEFT", WorldMapFrame, "TOPRIGHT", 8, 0)
	if editor.CloseButton ~= nil then
		editor.CloseButton:HookScript("OnClick", function()
			PinEdit.selected = nil
			PinEdit.patrolPoint = nil
			PinEdit.patrolMode = false
			PinEdit.RefreshPins()
		end)
	end

	editor.TitleText:SetText("MapUtils Debug – Pin")
	editor.info = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	editor.info:SetPoint("TOPLEFT", editor, "TOPLEFT", 12, -32)
	editor.info:SetWidth(292)
	editor.info:SetJustifyH("LEFT")
	editor.info:SetWordWrap(false)
	editor.x = PinEdit.CreateInput(editor, "X", 12, -52, function(entry, value)
		local _, cy = PinEdit.GetActivePos(entry)
		PinEdit.SetPos(value, cy)
	end)
	editor.y = PinEdit.CreateInput(editor, "Y", 158, -52, function(entry, value)
		local cx = PinEdit.GetActivePos(entry)
		PinEdit.SetPos(cx, value)
	end)
	editor.dest = PinEdit.CreateInput(editor, "To", 12, -78, PinEdit.SetDest)
	editor.destName = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	editor.destName:SetPoint("LEFT", editor.dest, "RIGHT", 8, 0)
	editor.destName:SetWidth(174)
	editor.destName:SetJustifyH("LEFT")
	editor.destName:SetWordWrap(false)
	editor.name = PinEdit.CreateInput(editor, "Name", 12, -104, function(entry, value)
		entry.name = value
		PinEdit.Update(entry)
	end, true)
	editor.name:SetWidth(244)
	editor.target = PinEdit.CreateInput(editor, "ID", 12, -130, function(entry, value)
		if entry.kind == "dungeon" or entry.kind == "meetingstone" then
			local id = tonumber(value)
			if id == nil or id <= 0 then return end
			entry.instance = math.floor(id)
			entry.instanceMap, entry.instanceMapLevel = nil, nil
		elseif entry.kind == "boss" or entry.kind == "item" then
			local id = tonumber(value)
			if id == nil or id <= 0 then return end
			entry.target = math.floor(id)
		else
			entry.target = value
		end
		PinEdit.Update(entry)
	end, true)
	editor.faction = PinEdit.CreateButton(editor, "Neutral", 110, function()
		local entry = PinEdit.selected
		if entry == nil then return end
		entry.faction = entry.faction == "Neutral" and "Alliance" or entry.faction == "Alliance" and "Horde" or "Neutral"
		PinEdit.Update(entry)
	end)
	editor.entrance = PinEdit.CreateButton(editor, "Dungeon", 110, function()
		local entry = PinEdit.selected
		if entry == nil then return end
		if entry.kind == "entrance" then
			entry.target = entry.target == "raid" and "dungeon" or "raid"
		else
			local cycle = {dungeon = "raid", raid = "both", both = "path"}
			entry.entrance = cycle[entry.entrance or "dungeon"] or "dungeon"
		end
		PinEdit.Update(entry)
	end)

	editor.nudgeBox = CreateFrame("Frame", nil, editor)
	editor.nudgeBox:SetSize(292, 86)
	for index, step in ipairs(PinEdit.steps) do
		local left = (index - 1) * 98
		local label = editor.nudgeBox:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		label:SetPoint("TOPLEFT", editor.nudgeBox, "TOPLEFT", left, 0)
		label:SetText(tostring(step))
		for _, def in ipairs(PinEdit.arrows) do
			local button = PinEdit.CreateButton(editor.nudgeBox, def[1], 26, function()
				local entry = PinEdit.selected
				if entry ~= nil then
					local cx, cy = PinEdit.GetActivePos(entry)
					PinEdit.SetPos(cx + def[4] * step, cy + def[5] * step)
				end
			end)
			button:SetPoint("TOPLEFT", editor.nudgeBox, "TOPLEFT", left + def[2], -16 + def[3])
		end
	end

	local patrol = CreateFrame("Frame", nil, editor)
	patrol:SetSize(292, 92)
	patrol.div = patrol:CreateTexture(nil, "ARTWORK")
	patrol.div:SetPoint("TOPLEFT", patrol, "TOPLEFT", 0, 0)
	patrol.div:SetPoint("TOPRIGHT", patrol, "TOPRIGHT", 0, 0)
	patrol.div:SetHeight(1)
	patrol.div:SetColorTexture(0.55, 0.48, 0.32, 0.5)
	patrol.status = patrol:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	patrol.status:SetPoint("TOPLEFT", patrol, "TOPLEFT", 0, -6)
	patrol.status:SetWidth(292)
	patrol.status:SetJustifyH("LEFT")
	patrol.status:SetWordWrap(false)
	patrol.editBtn = PinEdit.CreateButton(patrol, "Edit Path", 84, function()
		PinEdit.patrolMode = not PinEdit.patrolMode
		PinEdit.RefreshPins()
		PinEdit.Refresh()
	end)
	patrol.editBtn:SetPoint("TOPLEFT", patrol, "TOPLEFT", 0, -24)
	patrol.addBtn = PinEdit.CreateButton(patrol, "+ Pt", 48, function() PinEdit.AddPatrolPoint() end)
	patrol.addBtn:SetPoint("LEFT", patrol.editBtn, "RIGHT", 4, 0)
	patrol.delBtn = PinEdit.CreateButton(patrol, "- Pt", 48, function() PinEdit.RemovePatrolPoint() end)
	patrol.delBtn:SetPoint("LEFT", patrol.addBtn, "RIGHT", 4, 0)
	patrol.clearBtn = PinEdit.CreateButton(patrol, "Clear", 52, PinEdit.ClearPatrol)
	patrol.clearBtn:SetPoint("LEFT", patrol.delBtn, "RIGHT", 4, 0)
	patrol.pinBtn = PinEdit.CreateButton(patrol, "Pin", 44, function()
		PinEdit.patrolPoint = nil
		PinEdit.RefreshPins()
		PinEdit.Refresh()
	end)
	patrol.pinBtn:SetPoint("LEFT", patrol.clearBtn, "RIGHT", 4, 0)
	patrol.loopBtn = PinEdit.CreateButton(patrol, "Ping-Pong", 84, PinEdit.TogglePatrolLoop)
	patrol.loopBtn:SetPoint("TOPLEFT", patrol, "TOPLEFT", 0, -52)
	patrol.spdLabel = patrol:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	patrol.spdLabel:SetPoint("LEFT", patrol.loopBtn, "RIGHT", 8, 0)
	patrol.spdLabel:SetText("Spd")
	patrol.speed = CreateFrame("EditBox", nil, patrol, "InputBoxTemplate")
	patrol.speed:SetSize(48, 18)
	patrol.speed:SetPoint("LEFT", patrol.spdLabel, "RIGHT", 6, 0)
	patrol.speed:SetAutoFocus(false)
	patrol.speed:SetScript("OnEnterPressed", function(sel)
		local val = tonumber(sel:GetText():gsub(",", "."))
		sel:ClearFocus()
		local entry = PinEdit.selected
		if entry ~= nil and entry.kind == "boss" and val ~= nil and val >= 0.002 and val <= 0.5 then
			entry.speed = math.floor(val * 1000 + 0.5) / 1000
			PinEdit.Update(entry)
		else
			PinEdit.Refresh()
		end
	end)
	patrol.speed:SetScript("OnEscapePressed", function(sel)
		sel:ClearFocus()
		PinEdit.Refresh()
	end)
	patrol.previewBtn = PinEdit.CreateButton(patrol, "Preview", 86, function()
		PinEdit.patrolPreview = not PinEdit.patrolPreview
		PinEdit.RefreshPins()
		PinEdit.Refresh()
	end)
	patrol.previewBtn:SetPoint("LEFT", patrol.speed, "RIGHT", 8, 0)
	patrol.hint = patrol:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	patrol.hint:SetPoint("TOPLEFT", patrol, "TOPLEFT", 0, -78)
	patrol.hint:SetWidth(292)
	patrol.hint:SetJustifyH("LEFT")
	patrol.hint:SetWordWrap(false)
	patrol.hint:SetText("Shift+Click map: add point / move | R-Click dot: remove")
	patrol:Hide()
	editor.patrol = patrol

	editor.reset = PinEdit.CreateButton(editor, "Reset", 66, PinEdit.Reset)
	editor.reset:SetPoint("BOTTOMLEFT", editor, "BOTTOMLEFT", 12, 10)
	editor.delete = PinEdit.CreateButton(editor, "Delete", 66, PinEdit.Delete)
	editor.delete:SetPoint("LEFT", editor.reset, "RIGHT", 6, 0)
	editor.up = PinEdit.CreateButton(editor, "Down", 62, PinEdit.ToggleUp)
	editor.up:SetPoint("LEFT", editor.delete, "RIGHT", 6, 0)
	editor.pair = PinEdit.CreateButton(editor, "Pair: Auto", 80, function(sel) PinEdit.ShowPairMenu(sel) end)
	editor.pair:SetPoint("LEFT", editor.up, "RIGHT", 6, 0)
	editor:Hide()
	PinEdit.editor = editor

	local output = PinEdit.CreateWindow("MapUtilsDebugPinOutput", 500, 248)
	output:SetPoint("TOPLEFT", editor, "BOTTOMLEFT", 0, -8)
	output.scroll = CreateFrame("ScrollFrame", nil, output, "UIPanelScrollFrameTemplate")
	output.scroll:SetPoint("TOPLEFT", output, "TOPLEFT", 12, -32)
	output.scroll:SetPoint("BOTTOMRIGHT", output, "BOTTOMRIGHT", -32, 68)
	output.edit = CreateFrame("EditBox", nil, output.scroll)
	output.edit:SetMultiLine(true)
	output.edit:SetAutoFocus(false)
	output.edit:SetMaxLetters(0)
	output.edit:SetFontObject(ChatFontNormal)
	output.edit:SetWidth(450)
	output.edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	MapUtils:MakeReadOnlyEditBox(output.edit)
	output.scroll:SetScrollChild(output.edit)
	output.scroll:EnableMouse(true)
	output.scroll:SetScript("OnMouseDown", function() output.edit:SetFocus() end)
	output.kind = PinEdit.CreateTypeDropdown(output)
	output.kind:SetPoint("BOTTOMLEFT", output, "BOTTOMLEFT", 12, 38)
	output.add = PinEdit.CreateButton(output, "+ Add pin", 96, function() PinEdit.Add(false) end)
	output.add:SetPoint("LEFT", output.kind, "RIGHT", 6, 0)
	output.addRoute = PinEdit.CreateButton(output, "Routes", 86, function()
		if MapUtils.InstanceRouteDebug == nil then return end
		PinEdit.patrolMode = false
		MapUtils.InstanceRouteDebug:Open(PinEdit.GetRouteHost(), false)
	end)
	output.addRoute:SetPoint("LEFT", output.add, "RIGHT", 6, 0)
	output.select = PinEdit.CreateButton(output, "Select all", 82, function()
		output.edit:SetFocus()
		output.edit:HighlightText()
	end)
	output.select:SetPoint("BOTTOMLEFT", output, "BOTTOMLEFT", 12, 10)
	output.resetAll = PinEdit.CreateButton(output, "Reset all", 82, PinEdit.ResetAll)
	output.resetAll:SetPoint("LEFT", output.select, "RIGHT", 6, 0)
	output.help = PinEdit.CreateButton(output, "Help", 60, function() MapUtils:PrintDebugHelp() end)
	output.help:SetPoint("LEFT", output.resetAll, "RIGHT", 6, 0)
	output.close = PinEdit.CreateButton(output, "Close", 68, function() MapUtils:ToggleDebug() end)
	output.close:SetPoint("BOTTOMRIGHT", output, "BOTTOMRIGHT", -12, 10)
	output:Hide()
	PinEdit.output = output

	if not MapUtils:IsForever() or MapUtils.GetConvergenceReport == nil then return end
	local convergences = PinEdit.CreateWindow("MapUtilsDebugConvergences", 460, 226)
	convergences:SetPoint("TOPRIGHT", WorldMapFrame, "TOPLEFT", -8, 0)
	convergences.scroll = CreateFrame("ScrollFrame", nil, convergences, "UIPanelScrollFrameTemplate")
	convergences.scroll:SetPoint("TOPLEFT", convergences, "TOPLEFT", 12, -32)
	convergences.scroll:SetPoint("BOTTOMRIGHT", convergences, "BOTTOMRIGHT", -32, 42)
	convergences.edit = CreateFrame("EditBox", nil, convergences.scroll)
	convergences.edit:SetMultiLine(true)
	convergences.edit:SetAutoFocus(false)
	convergences.edit:SetMaxLetters(0)
	convergences.edit:SetFontObject(ChatFontNormal)
	convergences.edit:SetWidth(410)
	convergences.edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	MapUtils:MakeReadOnlyEditBox(convergences.edit)
	convergences.scroll:SetScrollChild(convergences.edit)
	convergences.scroll:EnableMouse(true)
	convergences.scroll:SetScript("OnMouseDown", function() convergences.edit:SetFocus() end)
	convergences.select = PinEdit.CreateButton(convergences, "Select all", 82, function()
		convergences.edit:SetFocus()
		convergences.edit:HighlightText()
	end)
	convergences.select:SetPoint("BOTTOMLEFT", convergences, "BOTTOMLEFT", 12, 10)
	convergences.request = PinEdit.CreateButton(convergences, "Ask other players", 140, function() MapUtils:RequestConvergences() end)
	convergences.request:SetPoint("LEFT", convergences.select, "RIGHT", 6, 0)
	convergences:Hide()
	PinEdit.convergences = convergences
end

local FLAVOR_LABELS = {
	forever = "WoW Forever",
	era = "Classic Era",
	tbc = "TBC",
	wrath = "Wrath",
	cata = "Cataclysm",
	mists = "Mists",
}

function MapUtils:GetDebugVersionHeader()
	local flavor = MapUtils.GetFlavor ~= nil and MapUtils:GetFlavor() or nil
	local label = FLAVOR_LABELS[flavor] or (MapUtils.GetWoWBuild ~= nil and MapUtils:GetWoWBuild()) or "Retail"
	local version, build, _, toc = GetBuildInfo()
	local client = version or ""
	if build ~= nil and build ~= "" then client = client ~= "" and (client .. "." .. tostring(build)) or tostring(build) end
	if toc ~= nil then client = client ~= "" and format("%s, toc %d", client, toc) or format("toc %d", toc) end
	local addonVer = MapUtils.GetAddonVersion ~= nil and MapUtils:GetAddonVersion() or nil
	local text = client ~= "" and format("-- %s (%s)", label, client) or format("-- %s", label)
	if addonVer ~= nil and addonVer ~= "" then text = text .. " | MapUtils v" .. tostring(addonVer) end

	return text
end

function PinEdit.RefreshConvergences()
	local convergences = PinEdit.convergences
	if convergences == nil then return end
	if not debugging then
		convergences:Hide()

		return
	end

	local lines = MapUtils:GetConvergenceReport()
	convergences.TitleText:SetText(format("MapUtils Debug – Convergences not in MapUtils (%d)", #lines))
	local outputText = #lines > 0 and (MapUtils:GetDebugVersionHeader() .. "\n" .. table.concat(lines, "\n")) or ""
	if not convergences.edit:HasFocus() then MapUtils:SetReadOnlyText(convergences.edit, outputText) end
	convergences:Show()
end

function MapUtils:RefreshConvergenceDebug()
	PinEdit.RefreshConvergences()
end

function PinEdit.PrimeSources()
	if MapUtils.PrimeDebugPinMap == nil then return end
	local maps = {}
	for key in pairs(PinEdit.GetTable("PINEDITS")) do
		local _, mapID = strsplit("|", key)
		if mapID ~= nil then maps[tonumber(mapID) or mapID] = true end
	end
	for _, record in ipairs(PinEdit.GetTable("PINADDS")) do
		if record.map ~= nil then maps[record.map] = true end
	end
	for mapID in pairs(maps) do
		MapUtils:PrimeDebugPinMap(mapID)
	end
end

function PinEdit.SameField(field, kind, value, original)
	if value == original then return true end
	if field == "entrance" and kind == "dungeon" then return (value == "dungeon" and original == nil) or (value == nil and original == "dungeon") end
	if field == "name" and value ~= nil and MapUtils.TransName ~= nil then return MapUtils:TransName(value) == original end

	return false
end

function PinEdit.IsDifferent(key, edit)
	local tracked = PinEdit.tracked[key]
	if tracked == nil then return false end
	if edit.deleted then return true end
	local entry = tracked[2]
	local x, y = edit.x or edit[1], edit.y or edit[2]
	if x ~= nil and math.abs(x - entry.origX) > 0.000001 then return true end
	if y ~= nil and math.abs(y - entry.origY) > 0.000001 then return true end
	if edit.up ~= nil and (edit.up == true) ~= (entry.origUp == true) then return true end
	if edit.dest ~= nil and edit.dest ~= entry.origDest then return true end
	for _, field in ipairs({"name", "instance", "target", "faction", "entrance", "pair"}) do
		local original = "orig" .. field:sub(1, 1):upper() .. field:sub(2)
		if edit[field] ~= nil and not PinEdit.SameField(field, PinEdit.GetKind(entry), edit[field], entry[original]) then return true end
	end
	if edit.path == false then
		if type(entry.origPath) == "table" and #entry.origPath > 0 then return true end
	elseif type(edit.path) == "table" then
		if not PinEdit.SamePath(edit.path, entry.origPath) or (edit.loop == true) ~= (entry.origLoop == true) or edit.speed ~= entry.origSpeed then return true end
	end
	return false
end

function PinEdit.IsNew(record)
	local kind = record.kind or "crossing"
	for _, tracked in pairs(PinEdit.tracked) do
		local entry = tracked[2]
		if tracked[1] == record.map and PinEdit.GetKind(entry) == kind and math.abs(record.x - entry.origX) <= 0.000001 and math.abs(record.y - entry.origY) <= 0.000001 then
			local same = true
			if kind == "crossing" and ((record.up == true) ~= (entry.origUp == true) or record.dest ~= entry.origDest) then same = false end
			if kind == "pier" and record.dest ~= entry.origDest then same = false end
			for _, field in ipairs({"instance", "target", "faction", "entrance", "pair"}) do
				local original = "orig" .. field:sub(1, 1):upper() .. field:sub(2)
				if record[field] ~= nil and not PinEdit.SameField(field, kind, record[field], entry[original]) then same = false end
			end
			if record.name ~= nil and record.name ~= kind and not PinEdit.SameField("name", kind, record.name, entry.origName) and not (kind == "spirithealer" and entry.origName == nil and record.name == MapUtils:Trans("LID_SPIRITHEALER")) then same = false end
			if same then return false end
		end
	end
	return true
end
function PinEdit.Refresh()
	if PinEdit.editor == nil then return end
	PinEdit.RefreshConvergences()
	if not debugging then
		PinEdit.editor:Hide()
		PinEdit.output:Hide()

		return
	end

	PinEdit.PrimeSources()
	local lines = {}
	for key, edit in pairs(PinEdit.GetTable("PINEDITS")) do
		if type(edit) == "table" and PinEdit.IsDifferent(key, edit) then tinsert(lines, PinEdit.FormatEdit(key, edit)) end
	end

	for _, record in ipairs(PinEdit.GetTable("PINADDS")) do
		if PinEdit.IsNew(record) then tinsert(lines, PinEdit.FormatAdd(record)) end
	end

	table.sort(lines)
	local routeLines = MapUtils.InstanceRouteDebug ~= nil and MapUtils.InstanceRouteDebug:FormatExportLines(PinEdit.GetRouteHost().getBossName) or {}
	if #routeLines > 0 then
		if #lines > 0 then tinsert(lines, "") end
		tinsert(lines, "-- INSTANCEROUTES")
		for _, rline in ipairs(routeLines) do tinsert(lines, rline) end
	end
	PinEdit.output.TitleText:SetText(format("MapUtils Debug – Pin changes (%d)", #lines))
	local outputText = #lines > 0 and (MapUtils:GetDebugVersionHeader() .. "\n" .. table.concat(lines, "\n")) or ""
	if not PinEdit.output.edit:HasFocus() then MapUtils:SetReadOnlyText(PinEdit.output.edit, outputText) end
	local instance = MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()
	if PinEdit.output.addRoute ~= nil then
		local canRoute = instance and MapUtils.activeInstanceID ~= nil
		PinEdit.output.addRoute:SetEnabled(canRoute)
		local hasExisting = canRoute and MapUtils.InstanceRoute ~= nil and #(MapUtils.InstanceRoute:GetRoutes(MapUtils.activeInstanceID)) > 0
		PinEdit.output.addRoute:SetText(hasExisting and "Edit Route" or "Add Route")
	end
	local kinds = instance and PinEdit.instanceKinds or PinEdit.worldKinds
	MapUtils:SetDropdownText(PinEdit.output.kind, kinds[PinEdit.addKindIndex] or kinds[1])
	PinEdit.output:Show()
	local entry = PinEdit.selected
	if entry == nil then
		PinEdit.editor:Hide()

		return
	end

	local editor = PinEdit.editor
	local isCrossing = entry.kind == "crossing"
	local isBoss = entry.kind == "boss"
	if not isBoss then
		PinEdit.patrolPoint = nil
		PinEdit.patrolMode = false
	elseif PinEdit.patrolPoint ~= nil and (type(entry.path) ~= "table" or entry.path[PinEdit.patrolPoint] == nil) then
		PinEdit.patrolPoint = nil
	end
	local suffix = entry.added ~= nil and " (added)" or entry.deleted and " (deleted)" or ""
	local ptTag = (isBoss and PinEdit.patrolPoint ~= nil) and format(" [Pt %d]", PinEdit.patrolPoint) or ""
	editor.info:SetText(format("%s [%s] %s%s%s", PinEdit.GetKind(entry), tostring(PinEdit.selectedMapID), PinEdit.Describe(entry), suffix, ptTag))
	local ax, ay = PinEdit.GetActivePos(entry)
	local posFmt = (isBoss and PinEdit.patrolPoint ~= nil) and "%.3f" or "%.5f"
	if not editor.x:HasFocus() then editor.x:SetText(format(posFmt, ax)) end
	if not editor.y:HasFocus() then editor.y:SetText(format(posFmt, ay)) end

	local yOff = -78
	local showDest = isCrossing or entry.kind == "pier"
	editor.dest:SetShown(showDest)
	editor.dest.label:SetShown(showDest)
	editor.destName:SetShown(showDest)
	if showDest then
		if not editor.dest:HasFocus() then editor.dest:SetText(entry.destMapID ~= nil and tostring(entry.destMapID) or "") end
		editor.destName:SetText(entry.name or "")
		editor.dest.label:ClearAllPoints()
		editor.dest.label:SetPoint("TOPLEFT", editor, "TOPLEFT", 12, yOff - 4)
		editor.dest:ClearAllPoints()
		editor.dest:SetPoint("TOPLEFT", editor, "TOPLEFT", 34, yOff)
		yOff = yOff - 26
	end

	if not editor.name:HasFocus() then editor.name:SetText(PinEdit.Describe(entry)) end
	editor.name.label:ClearAllPoints()
	editor.name.label:SetPoint("TOPLEFT", editor, "TOPLEFT", 12, yOff - 4)
	editor.name:ClearAllPoints()
	editor.name:SetPoint("TOPLEFT", editor, "TOPLEFT", 56, yOff)
	yOff = yOff - 26

	local hasTarget = entry.kind == "dungeon" or entry.kind == "meetingstone" or isBoss or entry.kind == "item" or entry.kind == "level"
	local hasFaction = entry.kind == "pier" or entry.kind == "flight"
	local hasEntrance = entry.kind == "dungeon" or entry.kind == "entrance"
	editor.target:SetShown(hasTarget)
	editor.target.label:SetShown(hasTarget)
	editor.faction:SetShown(hasFaction)
	editor.entrance:SetShown(hasEntrance)
	if hasTarget or hasFaction or hasEntrance then
		if hasTarget then
			if not editor.target:HasFocus() then editor.target:SetText(tostring(entry.instance or entry.target or "")) end
			editor.target.label:SetText(entry.kind == "level" and "To" or "ID")
			editor.target.label:ClearAllPoints()
			editor.target.label:SetPoint("TOPLEFT", editor, "TOPLEFT", 12, yOff - 4)
			editor.target:ClearAllPoints()
			editor.target:SetPoint("TOPLEFT", editor, "TOPLEFT", 34, yOff)
		end
		if hasFaction then
			editor.faction:SetText(entry.faction or "Neutral")
			editor.faction:ClearAllPoints()
			editor.faction:SetPoint("TOPLEFT", editor, "TOPLEFT", hasTarget and 158 or 12, yOff + 2)
		end
		if hasEntrance then
			editor.entrance:SetText(entry.kind == "entrance" and tostring(entry.target or "dungeon") or entry.entrance or "dungeon")
			editor.entrance:ClearAllPoints()
			editor.entrance:SetPoint("TOPLEFT", editor, "TOPLEFT", (hasTarget or hasFaction) and 158 or 12, yOff + 2)
		end
		yOff = yOff - 28
	end

	editor.nudgeBox:ClearAllPoints()
	editor.nudgeBox:SetPoint("TOPLEFT", editor, "TOPLEFT", 12, yOff)
	yOff = yOff - 92

	local patrol = editor.patrol
	patrol:SetShown(isBoss)
	if isBoss then
		local pts = type(entry.path) == "table" and #entry.path or 0
		local modeLabel = entry.loop == true and "Loop" or "Ping-Pong"
		local spd = tonumber(entry.speed) or 0.015
		local statusText = pts > 0 and format("Patrol: %d pts | %s | %.3f%s", pts, modeLabel, spd, PinEdit.patrolPoint ~= nil and format(" | Pt %d", PinEdit.patrolPoint) or "") or "Patrol: none"
		if PinEdit.patrolMode then statusText = "|cff40ff70[ADD PT]|r " .. statusText end
		patrol.status:SetText(statusText)
		patrol.editBtn:SetText(PinEdit.patrolMode and "|cff40ff70Edit Path|r" or "Edit Path")
		patrol.delBtn:SetEnabled(pts > 0)
		patrol.clearBtn:SetEnabled(pts > 0)
		patrol.pinBtn:SetEnabled(PinEdit.patrolPoint ~= nil)
		patrol.loopBtn:SetText(modeLabel)
		if not patrol.speed:HasFocus() then patrol.speed:SetText(format("%.3f", spd)) end
		patrol.previewBtn:SetText(PinEdit.patrolPreview and "|cff40ff70Pause|r" or "Preview")
		patrol.previewBtn:SetEnabled(pts >= 2)
		patrol:ClearAllPoints()
		patrol:SetPoint("TOPLEFT", editor, "TOPLEFT", 12, yOff)
		yOff = yOff - 98
	end

	editor.up:SetShown(isCrossing or entry.kind == "level")
	editor.up:SetText(entry.up == true and "Up" or "Down")
	editor.pair:SetShown(entry.kind == "level")
	if entry.kind == "level" then
		local autoLabel = MapUtils.GetInstanceLevelPairLabel ~= nil and MapUtils:GetInstanceLevelPairLabel(entry.x, entry.y) or nil
		if type(entry.pair) == "string" and entry.pair ~= "" then
			editor.pair:SetText("Pair: " .. entry.pair)
		elseif autoLabel ~= nil then
			editor.pair:SetText(format("Pair: Auto (%s)", autoLabel))
		else
			editor.pair:SetText("Pair: Auto")
		end
	end
	editor.reset:SetEnabled(entry.added == nil)
	editor.delete:SetText(entry.deleted and "Restore" or "Delete")
	editor:SetHeight(-yOff + 42)
	editor:Show()
end

function MapUtils:SelectDebugPin(mapID, entry)
	if not debugging or mapID == nil or not MapUtils:IsPinEditable(entry) then return end
	if entry.origX == nil and entry.added == nil then PinEdit.Track(mapID, entry) end
	PinEdit.CreateUI()
	if PinEdit.selected ~= entry then
		PinEdit.patrolPoint = nil
		PinEdit.patrolMode = false
		PinEdit.patrolPreview = false
	end
	PinEdit.selected = entry
	PinEdit.selectedMapID = mapID
	PinEdit.RefreshPins()
	PinEdit.Refresh()
end

function MapUtils:IsDebug()
	return debugging
end

function MapUtils:ToggleDebug()
	debugging = not debugging
	CreateDisplay()
	local frame = GetUpdater()
	if frame == nil then
		debugging = false
		MapUtils:INFO("No WorldMapFrame, debug mode not available")

		return
	end

	if debugging then
		PinEdit.CreateUI()
		if MapUtils.InstanceRouteDebug ~= nil then MapUtils.InstanceRouteDebug:LoadSaved(PinEdit.GetRouteHost()) end
		PinEdit.Refresh()
		PinEdit.RefreshPins()
		if MapUtils.RefreshCityLabels ~= nil then MapUtils:RefreshCityLabels() end
		frame.elapsed = 0
		frame:SetScript("OnUpdate", OnUpdate)
		MapUtils:INFO("Debug mode on - the cursor shows uiMapID and coordinates while the world map is open, off again after a /reload")
	else
		frame:SetScript("OnUpdate", nil)
		display:Hide()
		PinEdit.selected = nil
		PinEdit.patrolPoint = nil
		PinEdit.patrolMode = false
		PinEdit.patrolPreview = false
		if MapUtils.InstanceRouteDebug ~= nil then MapUtils.InstanceRouteDebug:Close() end
		PinEdit.Refresh()
		PinEdit.RefreshPins()
		if MapUtils.RefreshCityLabels ~= nil then MapUtils:RefreshCityLabels() end
		MapUtils:INFO("Debug mode off")
	end
end
function MapUtils:ToggleDebugMaskWindow()
	if WorldMapFrame == nil then return end
	local window = PinEdit.maskWindow
	if window and window:IsVisible() then
		window:Hide()
		return
	end

	if InCombatLockdown() then
		MapUtils:INFO("Cannot open world map in combat.")

		return
	end

	WorldMapFrame:Show()
	if window == nil then
		window = PinEdit.CreateWindow("MapUtilsDebugMasks", 340, 416)
		PinEdit.maskWindow = window
		window.TitleText:SetText("MapUtils Debug – Masken")
		window:SetPoint("CENTER", WorldMapFrame, "CENTER")

		local function AddCheckbox(parent, text, onClick)
			local checkbox = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
			checkbox:SetSize(22, 22)
			checkbox:SetScript("OnClick", onClick)
			local caption = checkbox:CreateFontString(nil, "ARTWORK", "GameFontNormal")
			caption:SetPoint("LEFT", checkbox, "RIGHT", 4, 0)
			caption:SetText(text)
			return checkbox
		end

		local zones = self:GetDebugMapMaskZones()
		local zoneIDs, rows = {}, {}
		for _, info in ipairs(zones) do tinsert(zoneIDs, info.mapID) end

		local allZones = AddCheckbox(window, "Alle Zonen", function(button)
			self:SetDebugMapMaskGroupsHidden(zoneIDs, not button:GetChecked())
			for _, row in ipairs(rows) do row.checkbox:SetChecked(button:GetChecked()) end
		end)
		allZones:SetPoint("TOPLEFT", 10, -30)
		allZones:SetChecked(#zoneIDs > 0)
		allZones:SetEnabled(#zoneIDs > 0)

		local function RefreshAllZones()
			for _, mapID in ipairs(zoneIDs) do
				if self:IsDebugMapMaskGroupHidden(mapID) then
					allZones:SetChecked(false)
					return
				end
			end

			allZones:SetChecked(#zoneIDs > 0)
		end

		for index, entry in ipairs({{947, "Azeroth"}, {1414, "Kalimdor"}, {1415, "Östliche Königreiche"}, {1945, "Scherbenwelt"}}) do
			local group = entry[1]
			local checkbox = AddCheckbox(window, entry[2], function(button)
				self:SetDebugMapMaskGroupsHidden({group}, not button:GetChecked())
			end)
			checkbox:SetPoint("TOPLEFT", 10 + (index - 1) % 2 * 174, -56 - math.floor((index - 1) / 2) * 24)
			checkbox:SetChecked(not self:IsDebugMapMaskGroupHidden(group))
		end

		local search = CreateFrame("EditBox", nil, window, "InputBoxTemplate")
		search:SetPoint("TOPLEFT", 65, -108)
		search:SetPoint("RIGHT", -14, 0)
		search:SetHeight(22)
		search:SetAutoFocus(false)
		search:SetScript("OnEnterPressed", search.ClearFocus)
		search:SetScript("OnEscapePressed", search.ClearFocus)
		local label = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		label:SetPoint("RIGHT", search, "LEFT", -8, 0)
		label:SetText("Suche")

		local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
		scroll:SetPoint("TOPLEFT", 10, -137)
		scroll:SetPoint("BOTTOMRIGHT", -28, 12)
		local content = CreateFrame("FRAME", nil, scroll)
		content:SetSize(300, 1)
		scroll:SetScrollChild(content)

		for _, info in ipairs(zones) do
			local mapID = info.mapID
			local text = format("%s (%d)", info.name, mapID)
			local checkbox = AddCheckbox(content, text, function(button)
				self:SetDebugMapMaskGroupsHidden({mapID}, not button:GetChecked())
				RefreshAllZones()
			end)
			checkbox:SetChecked(not self:IsDebugMapMaskGroupHidden(mapID))
			tinsert(rows, {checkbox = checkbox, searchText = strlower(text)})
		end

		local fileRows = {}
		local revision
		local function Filter(resetScroll)
			if revision ~= (self.debugMaskFileRevision or 0) then
				revision = self.debugMaskFileRevision or 0
				for _, info in ipairs(self:GetDebugMapMaskFiles()) do
					local file = info.file
					if not fileRows[file] then
						local checkbox = AddCheckbox(content, info.name, function(button)
							self:SetDebugMapMaskFileHidden(file, not button:GetChecked())
						end)
						checkbox:SetChecked(not info.hidden)
						local row = {checkbox = checkbox, searchText = strlower(info.name)}
						fileRows[file] = row
						tinsert(rows, row)
					end
				end
			end

			local query = strlower(strtrim(search:GetText()))
			local count = 0
			for _, row in ipairs(rows) do
				local checkbox = row.checkbox
				if row.searchText:find(query, 1, true) then
					checkbox:ClearAllPoints()
					checkbox:SetPoint("TOPLEFT", 0, -count * 24)
					checkbox:Show()
					count = count + 1
				else
					checkbox:Hide()
				end
			end

			content:SetHeight(math.max(1, count * 24))
			if resetScroll then scroll:SetVerticalScroll(0) end
		end

		search:SetScript("OnTextChanged", function() Filter(true) end)
		window:HookScript("OnShow", function() Filter(false) end)
		window:SetScript("OnUpdate", function()
			if revision ~= (self.debugMaskFileRevision or 0) then Filter(false) end
		end)
		Filter(true)
	end

	window:Show()
end

function MapUtils:PrintDebugHelp()
	self:INFO("MapUtils Debug-Hilfe ([Text] ist optional):")
	self:INFO("/maputils debug help - Diese Hilfe anzeigen")
	self:INFO("/maputils debug masks - Fenster zum Ein- und Ausblenden von Kartengruppen und einzelnen Maskendateien öffnen")
	self:INFO("/maputils debug - Debug-Anzeige ein/aus: Karten-ID, Mauskoordinaten und Pin-Editor")
	self:INFO("Im Debug-Modus: Linksklick auf ein Weltkarten- oder Instanz-Symbol öffnet den Pin-Editor; X/Y eingeben + Enter, Shift+Linksklick auf Instanzkarte zum Versetzen oder Pfeile (0.1 / 0.01 / 0.001), Reset stellt den Originalwert wieder her")
	self:INFO("Boss-Patrouillen: Boss-Pin anklicken -> 'Edit Path' aktivieren -> Shift+Linksklick auf die Karte fügt Wegpunkte hinzu; Punkt-Nr. anklicken zum Auswählen/Verschieben, Rechtsklick auf Punkt löscht ihn; 'Loop/Ping-Pong', 'Spd' und 'Preview' testen die Animation live")
	self:INFO("Pin-Editor: 'Delete' blendet das Symbol aus (im Debug-Modus schwach sichtbar, 'Restore' holt es zurück); bei Zonenübergängen 'To' = Ziel-uiMapID + Enter, 'Up'/'Down' wechselt das Höhlen-Symbol")
	self:INFO("Pin-Änderungen: Im Dropdown die Pin-Art wählen, '+ Add pin' erstellt einen Pin in der Kartenmitte; auch auf Instanzkarten. Pin anklicken, Name/ID/Ziel setzen oder Delete/Restore verwenden. 'Select all' und Strg+C kopiert Änderungen, 'Reset all' verwirft alle; gespeichert in MAUTTAB.PINEDITS / PINADDS")
	self:INFO("Convergences-Fenster (nur WoW Forever, links neben der Weltkarte): listet erfasste Ley Lines / Elemental Convergences, die noch nicht fest in MapUtils sind. 'Ask other players' fragt Gilde, Gruppe und den versteckten Channel MapUtils per Addon-Nachricht, Antworten anderer MapUtils-Nutzer erscheinen in der Liste; 'Select all' und Strg+C kopiert sie")
	self:INFO("/maputils profile - Profiler-Fenster: misst CPU-Zeit pro Funktion/Einstiegspunkt (Start, Reset, Spalten sortierbar); /maputils profile start|stop|report|reset; /maputils layers - Render-Layer")
	self:INFO("/maputils pos - Spielerposition ausgeben")
	self:INFO("/maputils fade - Diagnose zum Ein-/Ausblenden von Weltkarte und Gebietskarte ausgeben")
	self:INFO("/maputils tiles - Diagnose der Minimap-Kacheln (One Map) für die offene Weltkarte ausgeben")
	self:INFO("/maputils transports - Bekannte Fahrpläne von Schiffen, Zeppelinen und Tram mit Quelle, Alter und Position ausgeben")
	self:INFO("/mumute (/maputils mute) - Addon-Nachrichten-Monitor (MapUtils, GuildHelper Guild Map, andere Addons) mit Live-Graph & Send-Mute; /mureport - Bericht kopieren")
	self:INFO("/mappins debug - Karten-, Symbol- und Wegpunktstatus ausgeben")
	self:INFO("/mappins debug <Name> - Nur passende Symbole prüfen, z. B. /mappins debug ratchet")
	self:INFO("Für Symbol-Diagnosen zuerst die betroffene Karte öffnen. Der Namensfilter ignoriert Groß-/Kleinschreibung.")
	self:INFO("/mappins icon - Verfügbare Symbolvarianten prüfen")
	self:INFO("/mappins icon <Atlas oder Texturpfad> - Pier-Symbol testweise ändern")
	self:INFO("/mappins icon reset - Pier-Symbol zurücksetzen")
	self:INFO("/mappins lfg [Text] - Dungeon-Namen, IDs und Levelbereiche abfragen")
	self:INFO("/mappins activities [Text] - Gruppensuche-Aktivitäten und Levelbereiche abfragen")
	self:INFO("/mappins maps [Text] - Karten-Namen und IDs abfragen")
	self:INFO("/mappins entrances - Dungeon-Eingänge aus der Client-API abfragen")
	self:INFO("/mappins [Notiz] - Aktuelle Spielerkoordinaten speichern")
	self:INFO("/mappins list - Gespeicherte Aufnahmen anzeigen")
	self:INFO("/mappins clear - Gespeicherte Aufnahmen löschen")
	self:INFO("Gefilterte Symbol-Diagnosen und Datenabfragen werden gespeichert; /reload oder Ausloggen schreibt sie in SavedVariables/MapUtils.lua.")
	self:INFO("/mapdocks unterstützt dieselben Befehle wie /mappins.")
end

function MapUtils:PrintTaintReport()
	if type(issecurevariable) ~= "function" then return end
	local counts, seen, others = {}, {}, {}
	local function Add(line)
		counts[line] = (counts[line] or 0) + 1
	end

	local function CanAccessTable(tab)
		if type(tab) ~= "table" or MapUtils:IsSecret(tab) then return false end
		if canaccesstable ~= nil then return canaccesstable(tab) == true end
		if issecrettable ~= nil then
			local ok, secret = pcall(issecrettable, tab)
			if ok and secret == true then return false end
		end

		return true
	end

	local function Check(label, tab)
		if not CanAccessTable(tab) or seen[tab] then return end
		if tab.IsForbidden ~= nil and tab:IsForbidden() then return end
		seen[tab] = true
		for key, value in pairs(tab) do
			if type(key) == "string" then
				local ok, secure, owner = pcall(issecurevariable, tab, key)
				if ok and not secure then
					if owner == "MapUtils" then
						Add(label .. "." .. key .. " (" .. type(value) .. ")")
					elseif owner ~= nil then
						others[owner] = (others[owner] or 0) + 1
					end
				end
			end
		end
	end

	local map = WorldMapFrame
	if map ~= nil then
		Check("WorldMapFrame", map)
		Check("WorldMapFrame.ScrollContainer", map.ScrollContainer)
		if map.ScrollContainer ~= nil then
			Check("WorldMapFrame.ScrollContainer.mouseButtonInfo", map.ScrollContainer.mouseButtonInfo)
			if type(map.ScrollContainer.mouseButtonInfo) == "table" then
				Check("WorldMapFrame.ScrollContainer.mouseButtonInfo.LeftButton", map.ScrollContainer.mouseButtonInfo.LeftButton)
				Check("WorldMapFrame.ScrollContainer.mouseButtonInfo.RightButton", map.ScrollContainer.mouseButtonInfo.RightButton)
			end

			Check("WorldMapFrame.ScrollContainer.zoomLevels", map.ScrollContainer.zoomLevels)
		end

		Check("WorldMapFrame.ScrollContainer.Child", map.ScrollContainer and map.ScrollContainer.Child)
		Check("WorldMapFrame.BorderFrame", map.BorderFrame)
		Check("WorldMapFrame.CloseButton", map.CloseButton)
		Check("WorldMapFrame.currentPoIPins", map.currentPoIPins)
		for provider in pairs(map.dataProviders or {}) do
			Check("dataProvider", provider)
		end

		for index, overlay in ipairs(map.overlayFrames or {}) do
			Check("overlayFrame " .. index, overlay)
		end

		for template, pool in pairs(map.pinPools or {}) do
			Check("pool " .. tostring(template), pool)
			if pool.EnumerateActive ~= nil then
				for pin in pool:EnumerateActive() do
					Check("pin " .. tostring(template), pin)
				end
			end
		end
	end

	local bgMap = BattlefieldMapFrame
	if bgMap ~= nil then
		Check("BattlefieldMapFrame", bgMap)
		Check("BattlefieldMapFrame.ScrollContainer", bgMap.ScrollContainer)
		for provider in pairs(bgMap.dataProviders or {}) do
			Check("BattlefieldMap.dataProvider", provider)
		end

		for template, pool in pairs(bgMap.pinPools or {}) do
			Check("BattlefieldMap.pool " .. tostring(template), pool)
			if pool.EnumerateActive ~= nil then
				for pin in pool:EnumerateActive() do
					Check("BattlefieldMap.pin " .. tostring(template), pin)
				end
			end
		end
	end

	if Menu ~= nil and Menu.GetManager ~= nil then
		local okM, mgr = pcall(Menu.GetManager)
		if okM and mgr ~= nil then
			Check("MenuManager", mgr)
			if CanAccessTable(mgr) and CanAccessTable(mgr.openMenu) then Check("MenuManager.openMenu", mgr.openMenu) end
		end
	end

	for name, value in pairs(_G) do
		if type(name) == "string" then
			local ok, secure, owner = pcall(issecurevariable, name)
			if ok and not secure and owner == "MapUtils" and strfind(name, "^MapUtils") == nil and strfind(name, "^MAUT") == nil and strfind(name, "^LID_") == nil and strfind(name, "^BINDING_") == nil and strfind(name, "^SLASH_") == nil then Add("_G." .. name .. " (" .. type(value) .. ")") end
			if type(value) == "table" and (strfind(name, "Mixin$") ~= nil or strfind(name, "Gamepad") ~= nil or strfind(name, "SmartNav") ~= nil or strfind(name, "^QuestMap") ~= nil) then Check(name, value) end
		end
	end

	local function CheckPool(label, pool)
		if pool == nil then return end
		Check(label .. "Pool", pool)
		for _, enumerate in ipairs({"EnumerateActive", "EnumerateInactive"}) do
			if type(pool[enumerate]) == "function" then
				local ok, iter, state, init = pcall(pool[enumerate], pool)
				if ok and iter ~= nil then
					for item in iter, state, init do
						Check(label, item)
					end
				end
			end
		end
	end

	if QuestMapFrame ~= nil then
		Check("QuestMapFrame", QuestMapFrame)
		Check("QuestMapFrame.DetailsFrame", QuestMapFrame.DetailsFrame)
	end

	if QuestScrollFrame ~= nil then
		Check("QuestScrollFrame", QuestScrollFrame)
		CheckPool("QuestLogTitleButton", QuestScrollFrame.titleFramePool)
	end

	Check("UIPanelWindows.WorldMapFrame", UIPanelWindows and UIPanelWindows["WorldMapFrame"])
	if GamepadMode ~= nil then Check("GamepadMode.FrameControlsManager", GamepadMode.FrameControlsManager) end
	if GamepadSharedUtility ~= nil then
		local ibm = GamepadSharedUtility.InputBindingManager
		Check("GamepadSharedUtility.InputBindingManager", ibm)
		if ibm ~= nil then Check("InputBindingManager.bindingSetStack", ibm.bindingSetStack) end
	end
	Check("UISpecialFrames", UISpecialFrames)

	local function CheckEntries(label, tab)
		if not CanAccessTable(tab) then return end
		if tab.IsForbidden ~= nil and tab:IsForbidden() then return end
		for key, value in pairs(tab) do
			local ok, secure, owner = pcall(issecurevariable, tab, key)
			if ok and not secure then
				if owner == "MapUtils" then
					Add(label .. "[" .. tostring(key) .. "] (" .. type(value) .. ")")
				elseif owner ~= nil then
					others[owner] = (others[owner] or 0) + 1
				end
			end
		end
	end

	if ObjectiveTrackerFrame ~= nil then
		Check("ObjectiveTrackerFrame", ObjectiveTrackerFrame)
		Check("ObjectiveTrackerFrame.Header", ObjectiveTrackerFrame.Header)
		CheckEntries("ObjectiveTrackerFrame.topPaddingProviders", ObjectiveTrackerFrame.topPaddingProviders)
		CheckEntries("ObjectiveTrackerFrame.modules", ObjectiveTrackerFrame.modules)
		if type(ObjectiveTrackerFrame.modules) == "table" then
			for index, mod in ipairs(ObjectiveTrackerFrame.modules) do
				local modName = type(mod) == "table" and mod.GetName ~= nil and mod:GetName() or tostring(index)
				Check("ObjectiveTrackerModule." .. tostring(modName), mod)
			end
		end
	end

	if ObjectiveTrackerManager ~= nil then
		Check("ObjectiveTrackerManager", ObjectiveTrackerManager)
		CheckEntries("ObjectiveTrackerManager.containers", ObjectiveTrackerManager.containers)
		CheckEntries("ObjectiveTrackerManager.moduleToContainerMap", ObjectiveTrackerManager.moduleToContainerMap)
		CheckEntries("ObjectiveTrackerManager.questPOIEnabledModules", ObjectiveTrackerManager.questPOIEnabledModules)
	end

	if ScenarioObjectiveTracker ~= nil then
		Check("ScenarioObjectiveTracker", ScenarioObjectiveTracker)
		Check("ScenarioObjectiveTracker.Header", ScenarioObjectiveTracker.Header)
		Check("ScenarioObjectiveTracker.StageBlock", ScenarioObjectiveTracker.StageBlock)
	end

	if QuestObjectiveTracker ~= nil then
		Check("QuestObjectiveTracker", QuestObjectiveTracker)
		Check("QuestObjectiveTracker.Header", QuestObjectiveTracker.Header)
	end

	if EditModeManagerFrame ~= nil then
		Check("EditModeManagerFrame", EditModeManagerFrame)
		CheckEntries("EditModeManagerFrame.registeredSystemFrames", EditModeManagerFrame.registeredSystemFrames)
		local layoutInfo = EditModeManagerFrame.layoutInfo
		if type(layoutInfo) == "table" then
			Check("EditModeManagerFrame.layoutInfo", layoutInfo)
			CheckEntries("EditModeManagerFrame.layoutInfo.layouts", layoutInfo.layouts)
			if type(layoutInfo.layouts) == "table" then
				for index, layout in ipairs(layoutInfo.layouts) do
					Check("EditModeLayout." .. tostring(index), layout)
				end
			end
		end
	end

	local lines = {}
	for line, count in pairs(counts) do
		tinsert(lines, count > 1 and format("%s x%d", line, count) or line)
	end

	table.sort(lines)
	local gamepad = InputUtil ~= nil and InputUtil.IsGamepadUIEnabled ~= nil and InputUtil.IsGamepadUIEnabled()
	local header = {format("MapUtils %s taint report, %s", tostring(MapUtils:GetAddonVersion()), date("%Y-%m-%d %H:%M:%S")), format("build %s | gamepad UI %s | one map %s | map shown %s", tostring(select(4, GetBuildInfo())), tostring(gamepad), tostring(MapUtils.IsOneMap ~= nil and MapUtils:IsOneMap()), tostring(WorldMapFrame ~= nil and WorldMapFrame:IsShown())), format("%d different values tainted by MapUtils", #lines), ""}
	for _, line in ipairs(lines) do
		tinsert(header, line)
	end

	tinsert(header, "")
	for owner, count in pairs(others) do
		tinsert(header, format("other: %s %d", owner, count))
	end

	self:INFO(format("Taint report: %d values tainted by MapUtils", #lines))
	self:ShowCopyWindow("MapUtils taint report", table.concat(header, "\n"))
end

function MapUtils:MakeReadOnlyEditBox(eb)
	eb:SetScript("OnTextChanged", function(sel, userInput)
		if userInput and sel.roText ~= nil and sel:GetText() ~= sel.roText then
			sel:SetText(sel.roText)
			sel:ClearFocus()
		end
	end)
	eb:SetScript("OnKeyDown", function(sel, key)
		if key == "C" and IsControlKeyDown() then
			C_Timer.After(0, function() sel:ClearFocus() end)
		end
	end)
end

function MapUtils:SetReadOnlyText(eb, text)
	eb.roText = text
	eb:SetText(text)
end

function MapUtils:ShowCopyWindow(title, text)
	local win = MapUtils.copyWindow
	if win == nil then
		win = CreateFrame("Frame", "MapUtilsCopyWindow", UIParent, "BasicFrameTemplateWithInset")
		win:SetSize(560, 420)
		win:SetPoint("CENTER")
		win:SetFrameStrata("DIALOG")
		win:SetToplevel(true)
		win:SetMovable(true)
		win:EnableMouse(true)
		win:RegisterForDrag("LeftButton")
		win:SetScript("OnDragStart", win.StartMoving)
		win:SetScript("OnDragStop", win.StopMovingOrSizing)
		win.SF = CreateFrame("ScrollFrame", "MapUtilsCopyWindowScroll", win, "UIPanelScrollFrameTemplate")
		win.SF:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -30)
		win.SF:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -34, 14)
		win.EditBox = CreateFrame("EditBox", "MapUtilsCopyWindowEditBox", win.SF)
		win.EditBox:SetMultiLine(true)
		win.EditBox:SetAutoFocus(false)
		win.EditBox:SetMaxLetters(0)
		win.EditBox:SetFontObject(ChatFontNormal)
		win.EditBox:SetSize(500, 370)
		win.EditBox:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
		MapUtils:MakeReadOnlyEditBox(win.EditBox)
		win.SF:SetScrollChild(win.EditBox)
		win.SF:SetScript("OnMouseDown", function() win.EditBox:SetFocus() end)
		MapUtils.copyWindow = win
	end

	if win.TitleText ~= nil then win.TitleText:SetText(title) end
	MapUtils:SetReadOnlyText(win.EditBox, text)
	win:Show()
	win.EditBox:SetFocus()
	win.EditBox:HighlightText()
end

local InstProbe = {
	["running"] = false,
	["queue"] = {},
	["index"] = 0,
	["wait"] = 0,
	["lines"] = {},
	["saved"] = nil,
	["driver"] = nil,
	["win"] = nil,
	["probeFS"] = nil,
	["probeSB"] = nil,
}

function InstProbe.IsSecret(v)
	return issecretvalue ~= nil and issecretvalue(v) == true
end

function InstProbe.Fmt(v)
	if v == nil then return "nil" end
	if InstProbe.IsSecret(v) then return "<SECRET:" .. type(v) .. ">" end
	local t = type(v)
	if t == "number" then
		if v ~= v then return "nan" end
		if v == math.floor(v) then return tostring(v) end
		return format("%.4f", v)
	elseif t == "boolean" then
		return v and "true" or "false"
	elseif t == "string" then
		local s = gsub(v, "[\r\n]", " ")
		if #s > 80 then s = strsub(s, 1, 77) .. "..." end
		return "\"" .. s .. "\""
	elseif t == "table" then
		if type(v.GetName) == "function" then
			local ok, n = pcall(v.GetName, v)
			if ok and not InstProbe.IsSecret(n) and type(n) == "string" and n ~= "" then return "table:" .. n end
		end
		return tostring(v)
	end
	return tostring(v)
end

function InstProbe.FormatArgs(ok, ...)
	if not ok then return "ERR(" .. InstProbe.Fmt(select(1, ...)) .. ")" end
	local n = select("#", ...)
	if n == 0 then return "(none)" end
	local parts = {}
	for i = 1, n do
		parts[i] = InstProbe.Fmt(select(i, ...))
	end
	return table.concat(parts, ", ")
end

function InstProbe.Call(fn, ...)
	if type(fn) ~= "function" then return "MISSING" end
	return InstProbe.FormatArgs(pcall(fn, ...))
end

function InstProbe.Method(obj, name, ...)
	if obj == nil then return "NO_OBJ" end
	local okGet, fn = pcall(function() return obj[name] end)
	if not okGet then return "ERR_GET(" .. InstProbe.Fmt(fn) .. ")" end
	if type(fn) ~= "function" then return "NO_FN" end
	return InstProbe.FormatArgs(pcall(fn, obj, ...))
end

function InstProbe.Add(line)
	tinsert(InstProbe.lines, line)
end

function InstProbe.ListKeys(tab, filterPat)
	if type(tab) ~= "table" then return "MISSING" end
	local keys = {}
	local ok, err = pcall(function()
		for k, v in pairs(tab) do
			local ks = InstProbe.IsSecret(k) and "<SECRET_KEY>" or tostring(k)
			if filterPat == nil or strfind(strlower(ks), filterPat) ~= nil then
				if InstProbe.IsSecret(v) then
					tinsert(keys, ks .. "=" .. InstProbe.Fmt(v))
				elseif type(v) == "number" or type(v) == "string" or type(v) == "boolean" then
					tinsert(keys, ks .. "=" .. InstProbe.Fmt(v))
				else
					tinsert(keys, ks .. ":" .. type(v))
				end
			end
		end
	end)
	if not ok then return "ERR(" .. InstProbe.Fmt(err) .. ")" end
	table.sort(keys)
	return #keys > 0 and table.concat(keys, ", ") or "(empty)"
end

function InstProbe.EnsureHelpers()
	if InstProbe.probeFS == nil then
		local holder = CreateFrame("Frame", nil, UIParent)
		holder:SetSize(200, 20)
		holder:SetPoint("BOTTOMLEFT", UIParent, "TOPLEFT", 0, 500)
		holder:Hide()
		local fs = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		fs:SetPoint("LEFT")
		local sb = CreateFrame("StatusBar", nil, holder)
		sb:SetSize(200, 10)
		sb:SetPoint("LEFT")
		sb:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
		InstProbe.probeFS = fs
		InstProbe.probeSB = sb
	end
end

function InstProbe.ProbeSecretDistance(d)
	InstProbe.EnsureHelpers()
	local fs = InstProbe.probeFS
	local sb = InstProbe.probeSB
	local parts = {}
	tinsert(parts, "add=" .. InstProbe.Call(function() return d + 0 end))
	tinsert(parts, "cmp=" .. InstProbe.Call(function() return d > 0 end))
	tinsert(parts, "tostr=" .. InstProbe.Call(tostring, d))
	tinsert(parts, "fmt=" .. InstProbe.Call(format, "%.2f", d))
	tinsert(parts, "fs=" .. InstProbe.Call(function()
		fs:SetText(d)
		return fs:GetText(), fs:GetStringWidth(), fs:GetUnboundedStringWidth()
	end))
	tinsert(parts, "sb=" .. InstProbe.Call(function()
		sb:SetMinMaxValues(0, 20000)
		sb:SetValue(d)
		local tex = sb:GetStatusBarTexture()
		return sb:GetValue(), tex and tex:GetWidth(), tex and tex:GetRight()
	end))
	return table.concat(parts, " | ")
end

function InstProbe.CollectStatic()
	local Add = InstProbe.Add
	local Call = InstProbe.Call
	local Method = InstProbe.Method
	Add("=== MapUtils Instance Position API Probe ===")
	Add(format("Time: %s | Addon: %s | Build: %s", date("%Y-%m-%d %H:%M:%S"), tostring(MapUtils:GetAddonVersion()), Call(GetBuildInfo)))
	Add("IsInInstance: " .. Call(IsInInstance))
	Add("GetInstanceInfo: " .. Call(GetInstanceInfo))
	Add("Faction: " .. Call(UnitFactionGroup, "player"))
	local okMap, bestMap = pcall(function() return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") end)
	bestMap = okMap and not InstProbe.IsSecret(bestMap) and bestMap or nil
	Add("BestMap: " .. InstProbe.Fmt(bestMap))
	if bestMap ~= nil and C_Map ~= nil and C_Map.GetMapInfo ~= nil then
		local okInfo, info = pcall(C_Map.GetMapInfo, bestMap)
		if okInfo and type(info) == "table" then
			Add(format("MapInfo(%s): name=%s type=%s parent=%s", tostring(bestMap), InstProbe.Fmt(info.name), InstProbe.Fmt(info.mapType), InstProbe.Fmt(info.parentMapID)))
		end
	end
	Add("WorldMap: shown=" .. Method(WorldMapFrame, "IsShown") .. " mapID=" .. Method(WorldMapFrame, "GetMapID"))
	Add("Zones: zone=" .. Call(GetZoneText) .. " real=" .. Call(GetRealZoneText) .. " sub=" .. Call(GetSubZoneText) .. " mm=" .. Call(GetMinimapZoneText))
	Add("Flags: indoors=" .. Call(IsIndoors) .. " outdoors=" .. Call(IsOutdoors) .. " falling=" .. Call(IsFalling) .. " swim=" .. Call(IsSwimming) .. " mount=" .. Call(IsMounted))
	Add("Screen: w=" .. Call(GetScreenWidth) .. " h=" .. Call(GetScreenHeight) .. " uiScale=" .. Method(UIParent, "GetEffectiveScale") .. " world=" .. Method(WorldFrame, "GetSize") .. " phys=" .. Call(GetPhysicalScreenSize) .. " fov=" .. Call(function()
		if C_CVar ~= nil and C_CVar.GetCVar ~= nil then return C_CVar.GetCVar("cameraFov") end
		if GetCVar ~= nil then return GetCVar("cameraFov") end
		return nil
	end))

	local reg = _G["D4_InstancePos"]
	if type(reg) == "table" then
		local p = reg.pos or {}
		local f = p.fix or {}
		local st = reg.kf or {}
		Add(format("InstancePos: ver=%s avail=%s active=%s phase=%s inst=%s valid=%s conf=%s xyz=(%s,%s,%s) ok=%s rej=%s err=%s", tostring(reg.version), Call(function() return reg.impl and reg.impl.IsAvailable() end), tostring(p.active), tostring(p.phase), tostring(p.instID), tostring(f.valid), tostring(f.confirmed), InstProbe.Fmt(f.x), InstProbe.Fmt(f.y), InstProbe.Fmt(f.zMed), tostring(st.ok), tostring(st.rejects), tostring(st.lastError)))
	else
		Add("InstancePos: reg missing")
	end

	Add("")
	Add("[DIRECT_POS_APIS]")
	Add("UnitPosition(player): " .. Call(UnitPosition, "player"))
	if UnitExists ~= nil and UnitExists("party1") then Add("UnitPosition(party1): " .. Call(UnitPosition, "party1")) end
	if UnitExists ~= nil and UnitExists("target") then Add("UnitPosition(target): " .. Call(UnitPosition, "target")) end
	Add("UnitDistanceSquared(player): " .. Call(UnitDistanceSquared, "player"))
	if UnitExists ~= nil and UnitExists("target") then Add("UnitDistanceSquared(target): " .. Call(UnitDistanceSquared, "target")) end
	if UnitExists ~= nil and UnitExists("party1") then Add("UnitDistanceSquared(party1): " .. Call(UnitDistanceSquared, "party1")) end
	Add("GetPlayerFacing: " .. Call(GetPlayerFacing))
	Add("GetUnitSpeed(player): " .. Call(GetUnitSpeed, "player"))
	Add("GetCameraZoom: " .. Call(GetCameraZoom))
	if C_Map ~= nil then
		local mapsToTest = {bestMap, 1414, 1415, 947}
		for i = 1, #mapsToTest do
			local mid = mapsToTest[i]
			if mid ~= nil then
				Add(format("C_Map.GetPlayerMapPosition(%s): ", tostring(mid)) .. Call(function()
					local pos = C_Map.GetPlayerMapPosition(mid, "player")
					if pos == nil then return nil end
					return pos:GetXY()
				end))
			end
		end
		if bestMap ~= nil and CreateVector2D ~= nil then
			Add("C_Map.GetWorldPosFromMapPos(best,0.5,0.5): " .. Call(C_Map.GetWorldPosFromMapPos, bestMap, CreateVector2D(0.5, 0.5)))
		end
		local instID = select(8, GetInstanceInfo())
		if bestMap ~= nil and instID ~= nil and CreateVector2D ~= nil then
			Add("C_Map.GetMapPosFromWorldPos(inst,0,0,best): " .. Call(C_Map.GetMapPosFromWorldPos, instID, CreateVector2D(0, 0), bestMap))
		end
		Add("C_Map.HasUserWaypoint: " .. Call(C_Map.HasUserWaypoint) .. " CanSet(best): " .. Call(C_Map.CanSetUserWaypointOnMap, bestMap or 1414) .. " CanSet(1414): " .. Call(C_Map.CanSetUserWaypointOnMap, 1414))
	end
	Add("Minimap: zoom=" .. Method(Minimap, "GetZoom") .. "/" .. Method(Minimap, "GetZoomLevels") .. " ping=" .. Method(Minimap, "GetPingPosition"))
	if C_Minimap ~= nil then
		Add("C_Minimap: viewRadius=" .. Call(C_Minimap.GetViewRadius) .. " uiMapID=" .. Call(C_Minimap.GetUiMapID) .. " ground=" .. Call(C_Minimap.GetDrawGroundTextures) .. " hybrid=" .. Call(C_Minimap.ShouldUseHybridMinimap))
	end
	if C_VignetteInfo ~= nil and C_VignetteInfo.GetVignettes ~= nil then
		local okV, vigs = pcall(C_VignetteInfo.GetVignettes)
		if okV and type(vigs) == "table" then
			Add("Vignettes: count=" .. tostring(#vigs))
			for i = 1, math.min(2, #vigs) do
				Add(format("  vig[%d] pos(%s): ", i, tostring(bestMap)) .. Call(function()
					local p = C_VignetteInfo.GetVignettePosition(vigs[i], bestMap or 1414)
					if p == nil then return nil end
					return p:GetXY()
				end))
			end
		else
			Add("Vignettes: " .. InstProbe.Fmt(vigs))
		end
	end

	Add("")
	Add("[QUEST_DISTANCE_APIS]")
	local qids = {}
	local qseen = {}
	if C_QuestLog ~= nil and C_QuestLog.GetNumQuestLogEntries ~= nil and C_QuestLog.GetInfo ~= nil then
		local okN, num = pcall(C_QuestLog.GetNumQuestLogEntries)
		if okN and type(num) == "number" then
			for i = 1, num do
				if #qids >= 5 then break end
				local okI, qi = pcall(C_QuestLog.GetInfo, i)
				if okI and type(qi) == "table" and not qi.isHeader and type(qi.questID) == "number" and qi.questID > 0 and not qseen[qi.questID] then
					qseen[qi.questID] = true
					tinsert(qids, {qi.questID, "log"})
				end
			end
		end
	end
	local sampleQuests = {783, 33, 4641, 788, 2160}
	for i = 1, #sampleQuests do
		local qid = sampleQuests[i]
		if not qseen[qid] then
			qseen[qid] = true
			tinsert(qids, {qid, "world"})
		end
	end
	for i = 1, #qids do
		local qid, tag = qids[i][1], qids[i][2]
		local d1 = C_QuestLog and Call(C_QuestLog.GetDistanceSqToQuest, qid) or "MISSING"
		local d2 = C_TaskQuest and Call(C_TaskQuest.GetDistanceSqToQuest, qid) or "MISSING"
		local wp = C_QuestLog and Call(C_QuestLog.GetNextWaypoint, qid) or "MISSING"
		Add(format("  quest %d (%s): QL.DistSq=%s | TQ.DistSq=%s | NextWP=%s", qid, tag, d1, d2, wp))
	end

	Add("")
	Add("[NAMESPACES_AND_ENUMS]")
	Add("C_Navigation: " .. InstProbe.ListKeys(C_Navigation))
	Add("C_SuperTrack: " .. InstProbe.ListKeys(C_SuperTrack))
	Add("C_Minimap: " .. InstProbe.ListKeys(C_Minimap))
	Add("C_Ping: " .. InstProbe.ListKeys(C_Ping))
	Add("C_Camera: " .. InstProbe.ListKeys(C_Camera))
	Add("Enum.SuperTrackingType: " .. InstProbe.ListKeys(Enum and Enum.SuperTrackingType))
	Add("Enum.SuperTrackingMapPinType: " .. InstProbe.ListKeys(Enum and Enum.SuperTrackingMapPinType))
	Add("Enum.NavigationState: " .. InstProbe.ListKeys(Enum and Enum.NavigationState))

	local matched = {}
	for gName, gVal in pairs(_G) do
		if type(gName) == "string" and strsub(gName, 1, 2) == "C_" and type(gVal) == "table" then
			for fnName, fnVal in pairs(gVal) do
				if type(fnName) == "string" and type(fnVal) == "function" then
					local low = strlower(fnName)
					if strfind(low, "distance") or strfind(low, "worldpos") or strfind(low, "mappos") or strfind(low, "playerpos") or strfind(low, "unitpos") or strfind(low, "coord") or strfind(low, "facing") or strfind(low, "bearing") or strfind(low, "pitch") or strfind(low, "yaw") or strfind(low, "camera") or strfind(low, "screenpos") or strfind(low, "clamped") or strfind(low, "supertrack") or strfind(low, "navig") or strfind(low, "waypoint") then
						tinsert(matched, gName .. "." .. fnName)
					end
				end
			end
		end
	end
	table.sort(matched)
	Add("Scanned C_* APIs (" .. tostring(#matched) .. "): " .. table.concat(matched, ", "))

	Add("")
	Add("[SUPERTRACKED_FRAME_INSPECT]")
	if SuperTrackedFrame ~= nil then
		Add("SuperTrackedFrame keys: " .. InstProbe.ListKeys(SuperTrackedFrame))
	else
		Add("SuperTrackedFrame: nil")
	end
	local okNF, nf = pcall(function() return C_Navigation and C_Navigation.GetFrame and C_Navigation.GetFrame() end)
	if okNF and nf ~= nil then
		Add("navFrame: " .. InstProbe.Fmt(nf) .. " forbidden=" .. Method(nf, "IsForbidden") .. " keys=" .. InstProbe.ListKeys(nf))
	else
		Add("navFrame: " .. InstProbe.Fmt(nf))
	end
end

function InstProbe.ReadNavSnapshot(label)
	local Add = InstProbe.Add
	local Call = InstProbe.Call
	local Method = InstProbe.Method
	Add("-- " .. label .. " --")
	if C_SuperTrack ~= nil then
		Add("  ST: top=" .. Call(C_SuperTrack.GetHighestPrioritySuperTrackingType) .. " any=" .. Call(C_SuperTrack.IsSuperTrackingAnything) .. " isPin=" .. Call(C_SuperTrack.IsSuperTrackingMapPin) .. " pin=" .. Call(C_SuperTrack.GetSuperTrackedMapPin) .. " qid=" .. Call(C_SuperTrack.GetSuperTrackedQuestID) .. " uwp=" .. Call(C_SuperTrack.IsSuperTrackingUserWaypoint))
	end
	if C_Navigation ~= nil then
		local okD, rawD = pcall(C_Navigation.GetDistance)
		local dStr = okD and InstProbe.Fmt(rawD) or ("ERR(" .. InstProbe.Fmt(rawD) .. ")")
		Add("  NAV: dist=" .. dStr .. " state=" .. Call(C_Navigation.GetTargetState) .. " validScreen=" .. Call(C_Navigation.HasValidScreenPosition) .. " clamped=" .. Call(C_Navigation.WasClampedToScreen))
		if okD and InstProbe.IsSecret(rawD) then
			Add("  NAV_SECRET_TEST: " .. InstProbe.ProbeSecretDistance(rawD))
		end
		local okF, nf = pcall(C_Navigation.GetFrame)
		if okF and nf ~= nil then
			Add("  NAV_FRAME: shown=" .. Method(nf, "IsShown") .. " vis=" .. Method(nf, "IsVisible") .. " alpha=" .. Method(nf, "GetAlpha") .. " center=(" .. Method(nf, "GetCenter") .. ") rect=(" .. Method(nf, "GetRect") .. ") pt=(" .. Method(nf, "GetPoint", 1) .. ")")
		else
			Add("  NAV_FRAME: " .. (okF and "nil" or ("ERR(" .. InstProbe.Fmt(nf) .. ")")))
		end
	end
	local stf = SuperTrackedFrame
	if stf ~= nil then
		Add("  STF: shown=" .. Method(stf, "IsShown") .. " alpha=" .. Method(stf, "GetAlpha") .. " targetA=" .. Method(stf, "GetTargetAlpha") .. " isClamped=" .. InstProbe.Fmt(stf.isClamped) .. " clampMode=" .. InstProbe.Fmt(stf.clampMode) .. " center=(" .. Method(stf, "GetCenter") .. ") pt=(" .. Method(stf, "GetPoint", 1) .. ")")
		if stf.Arrow ~= nil then
			Add("  STF.Arrow: shown=" .. Method(stf.Arrow, "IsShown") .. " rot=" .. Method(stf.Arrow, "GetRotation") .. " center=(" .. Method(stf.Arrow, "GetCenter") .. ")")
		end
		if stf.Icon ~= nil then
			Add("  STF.Icon: shown=" .. Method(stf.Icon, "IsShown") .. " atlas=" .. Method(stf.Icon, "GetAtlas") .. " center=(" .. Method(stf.Icon, "GetCenter") .. ")")
		end
		if stf.DistanceText ~= nil then
			Add("  STF.DistText: shown=" .. Method(stf.DistanceText, "IsShown") .. " text=" .. Method(stf.DistanceText, "GetText") .. " w=" .. Method(stf.DistanceText, "GetStringWidth") .. " uw=" .. Method(stf.DistanceText, "GetUnboundedStringWidth"))
		end
	end
	Add("  CAM: facing=" .. Call(GetPlayerFacing) .. " zoom=" .. Call(GetCameraZoom) .. " speed=" .. Call(GetUnitSpeed, "player"))
end

function InstProbe.PickTaxiNodes()
	local nodes = MapUtils.INSTANCEPOS and MapUtils.INSTANCEPOS.nodes
	if type(nodes) ~= "table" then return {} end
	local fBit = 3
	if UnitFactionGroup ~= nil then
		local f = UnitFactionGroup("player")
		if not InstProbe.IsSecret(f) then
			if f == "Alliance" then
				fBit = 1
			elseif f == "Horde" then
				fBit = 2
			end
		end
	end
	local avail = {}
	for id, row in pairs(nodes) do
		if type(row) == "table" and (row[4] == 3 or row[4] == fBit) then
			tinsert(avail, {["id"] = id, ["x"] = row[1], ["y"] = row[2], ["z"] = row[3]})
		end
	end
	if #avail == 0 then return {} end
	local picks = {}
	local seen = {}
	local function PickExtreme(cmp)
		local best = avail[1]
		for i = 2, #avail do
			if cmp(avail[i], best) then best = avail[i] end
		end
		if best ~= nil and not seen[best.id] then
			seen[best.id] = true
			tinsert(picks, best)
		end
	end
	PickExtreme(function(a, b) return a.x < b.x end)
	PickExtreme(function(a, b) return a.x > b.x end)
	PickExtreme(function(a, b) return a.y < b.y end)
	PickExtreme(function(a, b) return a.y > b.y end)
	PickExtreme(function(a, b) return a.z < b.z end)
	PickExtreme(function(a, b) return a.z > b.z end)
	table.sort(avail, function(a, b) return a.id < b.id end)
	for i = 1, #avail do
		if #picks >= 10 then break end
		if not seen[avail[i].id] then
			seen[avail[i].id] = true
			tinsert(picks, avail[i])
		end
	end
	return picks
end

function InstProbe.SaveState()
	local reg = _G["D4_InstancePos"]
	if type(reg) == "table" then
		if reg.pos ~= nil then
			reg.pos.probePaused = true
			reg.pos.blockedUntil = GetTime() + 60
		end
		if reg.impl ~= nil and reg.impl.Stop ~= nil then pcall(reg.impl.Stop) end
	end
	local saved = {
		["top"] = nil,
		["questID"] = nil,
		["pinType"] = nil,
		["pinID"] = nil,
		["uwpTracked"] = false,
		["uwpPoint"] = nil,
		["vignette"] = nil,
	}
	if C_SuperTrack ~= nil then
		local ok, v = pcall(C_SuperTrack.GetHighestPrioritySuperTrackingType)
		if ok then saved.top = v end
		ok, v = pcall(C_SuperTrack.GetSuperTrackedQuestID)
		if ok then saved.questID = v end
		local okP, pt, pid = pcall(C_SuperTrack.GetSuperTrackedMapPin)
		if okP then
			saved.pinType = pt
			saved.pinID = pid
		end
		ok, v = pcall(C_SuperTrack.IsSuperTrackingUserWaypoint)
		if ok then saved.uwpTracked = v == true end
		if C_SuperTrack.GetSuperTrackedVignette ~= nil then
			ok, v = pcall(C_SuperTrack.GetSuperTrackedVignette)
			if ok then saved.vignette = v end
		end
	end
	if C_Map ~= nil and C_Map.HasUserWaypoint ~= nil and C_Map.GetUserWaypoint ~= nil then
		local okH, has = pcall(C_Map.HasUserWaypoint)
		if okH and has then
			local okW, wp = pcall(C_Map.GetUserWaypoint)
			if okW then saved.uwpPoint = wp end
		end
	end
	local stf = SuperTrackedFrame
	local states = Enum and Enum.NavigationState
	if type(stf) == "table" and stf.SetTargetAlphaForState ~= nil and states ~= nil then
		if states.Occluded ~= nil then pcall(stf.SetTargetAlphaForState, stf, states.Occluded, 0.6) end
		if states.InRange ~= nil then pcall(stf.SetTargetAlphaForState, stf, states.InRange, 1.0) end
	end
	InstProbe.saved = saved
end

function InstProbe.ClearSuperTrack()
	if C_SuperTrack == nil then return end
	if C_SuperTrack.ClearAllSuperTracked ~= nil then
		pcall(C_SuperTrack.ClearAllSuperTracked)
	else
		if C_SuperTrack.SetSuperTrackedUserWaypoint ~= nil then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, false) end
		if C_SuperTrack.SetSuperTrackedQuestID ~= nil then pcall(C_SuperTrack.SetSuperTrackedQuestID, 0) end
		if C_SuperTrack.ClearSuperTrackedMapPin ~= nil then pcall(C_SuperTrack.ClearSuperTrackedMapPin) end
	end
end

function InstProbe.RestoreState()
	local saved = InstProbe.saved
	InstProbe.saved = nil
	if saved ~= nil and C_SuperTrack ~= nil then
		if C_SuperTrack.ClearSuperTrackedMapPin ~= nil then pcall(C_SuperTrack.ClearSuperTrackedMapPin) end
		if C_SuperTrack.SetSuperTrackedUserWaypoint ~= nil then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, false) end
		if saved.uwpPoint ~= nil and C_Map ~= nil and C_Map.SetUserWaypoint ~= nil then
			pcall(C_Map.SetUserWaypoint, saved.uwpPoint)
		elseif C_Map ~= nil and C_Map.ClearUserWaypoint ~= nil then
			pcall(C_Map.ClearUserWaypoint)
		end
		if saved.questID ~= nil and saved.questID ~= 0 and C_SuperTrack.SetSuperTrackedQuestID ~= nil then
			pcall(C_SuperTrack.SetSuperTrackedQuestID, saved.questID)
		end
		if saved.pinType ~= nil and saved.pinID ~= nil and C_SuperTrack.SetSuperTrackedMapPin ~= nil then
			pcall(C_SuperTrack.SetSuperTrackedMapPin, saved.pinType, saved.pinID)
		end
		if saved.vignette ~= nil and C_SuperTrack.SetSuperTrackedVignette ~= nil then
			pcall(C_SuperTrack.SetSuperTrackedVignette, saved.vignette)
		end
		if saved.uwpTracked and C_SuperTrack.SetSuperTrackedUserWaypoint ~= nil then
			pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
		end
	end
	local reg = _G["D4_InstancePos"]
	if type(reg) == "table" and reg.pos ~= nil then
		reg.pos.probePaused = false
		reg.pos.blockedUntil = 0
	end
end

function InstProbe.BuildQueue()
	local q = {}
	tinsert(q, {
		["label"] = "Baseline (before changes)",
		["delay"] = 0.05,
		["apply"] = function() return true end,
	})
	local taxiPin = Enum and Enum.SuperTrackingMapPinType and Enum.SuperTrackingMapPinType.TaxiNode or 2
	local picks = InstProbe.PickTaxiNodes()
	for i = 1, #picks do
		local node = picks[i]
		tinsert(q, {
			["label"] = format("TaxiNode %d (%.1f, %.1f, %.1f)", node.id, node.x, node.y, node.z),
			["delay"] = 0.35,
			["apply"] = function()
				if C_SuperTrack == nil or C_SuperTrack.SetSuperTrackedMapPin == nil then return "MISSING" end
				InstProbe.ClearSuperTrack()
				return C_SuperTrack.SetSuperTrackedMapPin(taxiPin, node.id)
			end,
		})
	end

	local areaPoiPin = Enum and Enum.SuperTrackingMapPinType and Enum.SuperTrackingMapPinType.AreaPOI
	if areaPoiPin ~= nil and C_AreaPoiInfo ~= nil and C_AreaPoiInfo.GetAreaPOIForMap ~= nil then
		local poiID, poiMap = nil, nil
		local tryMaps = {C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"), 1414, 1415}
		for i = 1, #tryMaps do
			local mid = tryMaps[i]
			if mid ~= nil and not InstProbe.IsSecret(mid) then
				local ok, list = pcall(C_AreaPoiInfo.GetAreaPOIForMap, mid)
				if ok and type(list) == "table" and list[1] ~= nil then
					poiID = list[1]
					poiMap = mid
					break
				end
			end
		end
		if poiID ~= nil then
			tinsert(q, {
				["label"] = format("AreaPOI %s (map %s)", tostring(poiID), tostring(poiMap)),
				["delay"] = 0.35,
				["apply"] = function()
					InstProbe.ClearSuperTrack()
					return C_SuperTrack.SetSuperTrackedMapPin(areaPoiPin, poiID)
				end,
			})
		end
	end

	if C_QuestLog ~= nil and C_QuestLog.GetNumQuestLogEntries ~= nil and C_QuestLog.GetInfo ~= nil and C_SuperTrack ~= nil and C_SuperTrack.SetSuperTrackedQuestID ~= nil then
		local okN, num = pcall(C_QuestLog.GetNumQuestLogEntries)
		if okN and type(num) == "number" then
			for i = 1, num do
				local okI, qi = pcall(C_QuestLog.GetInfo, i)
				if okI and type(qi) == "table" and not qi.isHeader and type(qi.questID) == "number" and qi.questID > 0 then
					local qid = qi.questID
					tinsert(q, {
						["label"] = format("QuestID %d (%s)", qid, InstProbe.Fmt(qi.title)),
						["delay"] = 0.35,
						["apply"] = function()
							InstProbe.ClearSuperTrack()
							return C_SuperTrack.SetSuperTrackedQuestID(qid)
						end,
					})
					break
				end
			end
		end
	end

	if C_Map ~= nil and C_Map.SetUserWaypoint ~= nil and UiMapPoint ~= nil and UiMapPoint.CreateFromCoordinates ~= nil and C_SuperTrack ~= nil and C_SuperTrack.SetSuperTrackedUserWaypoint ~= nil then
		local wpMap = 1414
		local okBest, bm = pcall(C_Map.GetBestMapForUnit, "player")
		if okBest and bm ~= nil and not InstProbe.IsSecret(bm) and C_Map.CanSetUserWaypointOnMap ~= nil then
			local okCan, can = pcall(C_Map.CanSetUserWaypointOnMap, bm)
			if okCan and can then wpMap = bm end
		end
		tinsert(q, {
			["label"] = format("UserWaypoint (map %d @ 0.5, 0.5)", wpMap),
			["delay"] = 0.35,
			["apply"] = function()
				InstProbe.ClearSuperTrack()
				C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(wpMap, 0.5, 0.5))
				return C_SuperTrack.SetSuperTrackedUserWaypoint(true)
			end,
		})
	end

	if C_VignetteInfo ~= nil and C_VignetteInfo.GetVignettes ~= nil and C_SuperTrack ~= nil and C_SuperTrack.SetSuperTrackedVignette ~= nil then
		local okV, vigs = pcall(C_VignetteInfo.GetVignettes)
		if okV and type(vigs) == "table" and vigs[1] ~= nil then
			local vguid = vigs[1]
			tinsert(q, {
				["label"] = "Vignette " .. InstProbe.Fmt(vguid),
				["delay"] = 0.35,
				["apply"] = function()
					InstProbe.ClearSuperTrack()
					return C_SuperTrack.SetSuperTrackedVignette(vguid)
				end,
			})
		end
	end
	return q
end

function InstProbe.UpdateWindow(statusText, selectAll)
	local win = InstProbe.win
	if win == nil then return end
	if statusText ~= nil and win.Status ~= nil then win.Status:SetText(statusText) end
	local body = table.concat(InstProbe.lines, "\n")
	MapUtils:SetReadOnlyText(win.EditBox, body)
	if selectAll then
		win.EditBox:SetFocus()
		win.EditBox:HighlightText()
	end
end

function InstProbe.SampleNavCompact(tag, t0)
	local okF, nf = pcall(function() return C_Navigation and C_Navigation.GetFrame and C_Navigation.GetFrame() end)
	local cx, cy = "nil", "nil"
	if okF and nf ~= nil then
		local okC, x, y = pcall(nf.GetCenter, nf)
		if okC then
			cx = InstProbe.Fmt(x)
			cy = InstProbe.Fmt(y)
		end
	end
	local cl = C_Navigation and InstProbe.Call(C_Navigation.WasClampedToScreen) or "nil"
	local dt = (GetTime() - t0) * 1000
	return format("%s(%.0fms):(%s,%s,cl=%s)", tag, dt, cx, cy, cl)
end

function InstProbe.StepNext()
	InstProbe.index = InstProbe.index + 1
	local step = InstProbe.queue[InstProbe.index]
	if step == nil then
		InstProbe.running = false
		if InstProbe.driver ~= nil then InstProbe.driver:Hide() end
		InstProbe.RestoreState()
		InstProbe.Add("")
		InstProbe.Add("=== END PROBE ===")
		InstProbe.UpdateWindow(format("Done (%d lines) - Select All + Ctrl+C", #InstProbe.lines), true)
		return
	end
	local setRes = InstProbe.Call(step.apply)
	step.setRes = setRes
	step.t0 = GetTime()
	step.frames = 0
	if InstProbe.index == 2 or InstProbe.index == 3 then
		step.trace = {InstProbe.SampleNavCompact("f0", step.t0)}
	else
		step.trace = nil
	end
	InstProbe.wait = step.delay or 0.35
	InstProbe.UpdateWindow(format("Probing %d/%d: %s", InstProbe.index, #InstProbe.queue, step.label), false)
end

function InstProbe.OnUpdate(_, elapsed)
	if not InstProbe.running then return end
	local step = InstProbe.queue[InstProbe.index]
	if step ~= nil and step.trace ~= nil and step.frames < 4 then
		step.frames = step.frames + 1
		tinsert(step.trace, InstProbe.SampleNavCompact("f" .. tostring(step.frames), step.t0))
	end
	InstProbe.wait = InstProbe.wait - elapsed
	if InstProbe.wait > 0 then return end
	if step ~= nil then
		InstProbe.ReadNavSnapshot(format("%s | set=%s", step.label, tostring(step.setRes)))
		if step.trace ~= nil then InstProbe.Add("  LATENCY: " .. table.concat(step.trace, " -> ")) end
	end
	InstProbe.StepNext()
end

function InstProbe.EnsureWindow()
	if InstProbe.win ~= nil then return InstProbe.win end
	local win = CreateFrame("Frame", "MapUtilsInstProbeWindow", UIParent, "BasicFrameTemplateWithInset")
	win:SetSize(680, 500)
	win:SetPoint("CENTER")
	win:SetFrameStrata("DIALOG")
	win:SetToplevel(true)
	win:SetMovable(true)
	win:EnableMouse(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	if win.TitleText ~= nil then win.TitleText:SetText("MapUtils Instance Position API Probe") end

	local runBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	runBtn:SetSize(96, 22)
	runBtn:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -28)
	runBtn:SetText("Run Probe")
	runBtn:SetScript("OnClick", function() InstProbe.Start(false) end)

	local appBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	appBtn:SetSize(78, 22)
	appBtn:SetPoint("LEFT", runBtn, "RIGHT", 6, 0)
	appBtn:SetText("Append")
	appBtn:SetScript("OnClick", function() InstProbe.Start(true) end)

	local selBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	selBtn:SetSize(86, 22)
	selBtn:SetPoint("LEFT", appBtn, "RIGHT", 6, 0)
	selBtn:SetText("Select All")
	selBtn:SetScript("OnClick", function()
		win.EditBox:SetFocus()
		win.EditBox:HighlightText()
	end)

	local recBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	recBtn:SetSize(96, 22)
	recBtn:SetPoint("LEFT", selBtn, "RIGHT", 6, 0)
	recBtn:SetText("Record 20s")
	recBtn:SetScript("OnClick", function() InstProbe.ToggleRecord() end)

	local status = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	status:SetPoint("LEFT", recBtn, "RIGHT", 10, 0)
	status:SetPoint("RIGHT", win, "RIGHT", -16, 0)
	status:SetJustifyH("LEFT")
	status:SetText("Ready")
	win.Status = status

	win.SF = CreateFrame("ScrollFrame", "MapUtilsInstProbeScroll", win, "UIPanelScrollFrameTemplate")
	win.SF:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -56)
	win.SF:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -34, 14)
	win.EditBox = CreateFrame("EditBox", "MapUtilsInstProbeEditBox", win.SF)
	win.EditBox:SetMultiLine(true)
	win.EditBox:SetAutoFocus(false)
	win.EditBox:SetMaxLetters(0)
	win.EditBox:SetFontObject(ChatFontNormal)
	win.EditBox:SetSize(620, 420)
	win.EditBox:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
	MapUtils:MakeReadOnlyEditBox(win.EditBox)
	win.SF:SetScrollChild(win.EditBox)
	win.SF:SetScript("OnMouseDown", function() win.EditBox:SetFocus() end)

	win:SetScript("OnHide", function()
		if InstProbe.running then
			InstProbe.running = false
			if InstProbe.driver ~= nil then InstProbe.driver:Hide() end
			InstProbe.RestoreState()
		end
	end)

	InstProbe.win = win
	return win
end

function InstProbe.Start(append)
	if InstProbe.recording then InstProbe.StopRecord("aborted by probe") end
	local win = InstProbe.EnsureWindow()
	win:Show()
	if InstProbe.running then
		InstProbe.running = false
		if InstProbe.driver ~= nil then InstProbe.driver:Hide() end
		InstProbe.RestoreState()
	end
	if not append then
		wipe(InstProbe.lines)
	elseif #InstProbe.lines > 0 then
		InstProbe.Add("")
		InstProbe.Add("========================================")
		InstProbe.Add("")
	end
	InstProbe.CollectStatic()
	InstProbe.Add("")
	InstProbe.Add("[ASYNC_SUPERTRACK_PROBES]")
	InstProbe.SaveState()
	InstProbe.queue = InstProbe.BuildQueue()
	InstProbe.index = 0
	InstProbe.running = true
	if InstProbe.driver == nil then
		local drv = CreateFrame("Frame")
		drv:SetScript("OnUpdate", InstProbe.OnUpdate)
		InstProbe.driver = drv
	end
	InstProbe.driver:Show()
	InstProbe.StepNext()
end

function MapUtils:ShowInstancePosProbe()
	InstProbe.Start(false)
end

InstProbe.recDuration = 20

function InstProbe.RecCVar(name)
	local ok, v = pcall(function()
		if C_CVar ~= nil and C_CVar.GetCVar ~= nil then return C_CVar.GetCVar(name) end
		if GetCVar ~= nil then return GetCVar(name) end
		return nil
	end)
	if not ok or InstProbe.IsSecret(v) then return "?" end
	return tostring(v)
end

function InstProbe.RecFlag(fn, ...)
	if type(fn) ~= "function" then return "?" end
	local ok, v = pcall(fn, ...)
	if not ok or InstProbe.IsSecret(v) then return "?" end
	return v and "1" or "0"
end

function InstProbe.RecNum(fn, ...)
	if type(fn) ~= "function" then return -1 end
	local ok, v = pcall(fn, ...)
	if not ok or InstProbe.IsSecret(v) or type(v) ~= "number" or v ~= v then return -1 end
	return v
end

function InstProbe.RecSample(reg, now)
	local diag = reg.kf.diag
	local rec = diag.rec
	if rec == nil or #rec >= 12000 then return end
	local p, kf = reg.pos or {}, reg.kf
	local s = kf.s or {0, 0, 0, 0, 0}
	local dr = kf.dr or {0, 0, 0}
	rec[#rec + 1] = format("%.3f F %.3f %.2f %s %s %s %s %s %s %s %d %s %s %s %.3f %.3f %.3f %.3f %.2f %.2f %.2f", now - (diag.recT0 or now), InstProbe.RecNum(GetCameraZoom), InstProbe.RecNum(GetUnitSpeed, "player"), InstProbe.RecFlag(IsFalling), InstProbe.RecFlag(IsSwimming), InstProbe.RecFlag(IsIndoors), InstProbe.RecFlag(IsMouselooking), InstProbe.RecFlag(IsMouseButtonDown, "LeftButton"), InstProbe.RecFlag(IsMouseButtonDown, "RightButton"), p.moving and "1" or "0", p.phase or -1, kf.on and "1" or "0", kf.confirmed and "1" or "0", kf.camOn and "1" or "0", s[1] or 0, s[2] or 0, s[3] or 0, kf.rms or -1, dr[1] or 0, dr[2] or 0, kf.drTime or 0)
end

function InstProbe.RecUpdate(_, elapsed)
	if not InstProbe.recording then return end
	local reg = _G["D4_InstancePos"]
	local now = GetTime()
	if type(reg) ~= "table" or reg.kf == nil or reg.kf.diag == nil or reg.kf.diag.rec == nil then
		InstProbe.StopRecord("recorder lost")
		return
	end
	if now >= (InstProbe.recEnd or 0) then
		InstProbe.StopRecord("done")
		return
	end
	InstProbe.recNextF = (InstProbe.recNextF or 0) - elapsed
	if InstProbe.recNextF <= 0 then
		InstProbe.recNextF = 0.05
		InstProbe.RecSample(reg, now)
	end
end

function InstProbe.StartRecord()
	local win = InstProbe.EnsureWindow()
	if InstProbe.running then
		InstProbe.running = false
		if InstProbe.driver ~= nil then InstProbe.driver:Hide() end
		InstProbe.RestoreState()
	end
	local reg = _G["D4_InstancePos"]
	wipe(InstProbe.lines)
	if type(reg) ~= "table" or reg.kf == nil or reg.kf.diag == nil or reg.impl == nil then
		InstProbe.Add("InstancePos not loaded")
		win:Show()
		InstProbe.UpdateWindow("Record failed", false)
		return
	end
	local diag = reg.kf.diag
	local okI, instID = pcall(function() return select(8, GetInstanceInfo()) end)
	if not okI or InstProbe.IsSecret(instID) or type(instID) ~= "number" then instID = nil end
	InstProbe.recLeased = false
	if not (reg.pos ~= nil and reg.pos.active) and instID ~= nil and reg.impl.Request ~= nil then
		pcall(reg.impl.Request, "_MapUtilsRecord", instID)
		InstProbe.recLeased = true
	end
	local Add = InstProbe.Add
	local Call = InstProbe.Call
	Add("=== MapUtils Instance Position Recording ===")
	Add(format("Time: %s | Addon: %s | Build: %s", date("%Y-%m-%d %H:%M:%S"), tostring(MapUtils:GetAddonVersion()), Call(GetBuildInfo)))
	Add("GetInstanceInfo: " .. Call(GetInstanceInfo))
	Add(format("InstancePos: ver=%s active=%s phase=%s inst=%s leased=%s", tostring(reg.version), tostring(reg.pos and reg.pos.active), tostring(reg.pos and reg.pos.phase), tostring(reg.pos and reg.pos.instID), tostring(InstProbe.recLeased)))
	Add("CameraMetrics(cx0,cy0,f,w,h,fov): " .. Call(reg.impl.CameraMetrics) .. " fScale=" .. InstProbe.Fmt(reg.kf.fScale))
	Add("Screen: uiScale=" .. InstProbe.Method(UIParent, "GetEffectiveScale") .. " world=" .. InstProbe.Method(WorldFrame, "GetSize") .. " phys=" .. Call(GetPhysicalScreenSize))
	local cvars = {"cameraFov", "cameraDistanceMaxZoomFactor", "cameraSmoothStyle", "cameraSmoothTrackingStyle", "cameraPivot", "cameraPivotDXMax", "cameraPivotDYMin", "cameraIndirectVisibility", "cameraIndirectOffset", "cameraWaterCollision", "cameraHeightIgnoreStandState", "cameraZoomSpeed", "cameraReduceUnexpectedMovement", "cameraTerrainTilt", "cameraBobbing", "test_cameraOverShoulder", "test_cameraDynamicPitch", "test_cameraHeadMovementStrength", "test_cameraTargetFocusEnemyEnable", "CameraKeepCharacterCentered"}
	local cv = {}
	for i = 1, #cvars do cv[i] = cvars[i] .. "=" .. InstProbe.RecCVar(cvars[i]) end
	Add("CVars: " .. table.concat(cv, " "))
	Add("Legend: R t key u v zoom waitFrames stale | C t key u v (clamped) | I t key (invalid) | U t tRef keys (solve input) | D t key (dropped)")
	Add("Legend: S t n mode rms camX camY camZ yaw pitch wyaw zoom rawX rawY rawZ | P t reason x y z vx vy | V t visible pool | K t fScale fov | M t moving | W t wake | L t log")
	Add("Legend: F t zoom speed falling swim indoors mouselook lmb rmb moving phase on confirmed camOn x y z rms drX drY drTime | O t rms yaw pitch wyaw (orientation only)")
	diag.recAnchors = {}
	diag.recT0 = GetTime()
	diag.rec = {}
	InstProbe.recording = true
	InstProbe.recEnd = GetTime() + InstProbe.recDuration
	InstProbe.recNextF = 0
	if InstProbe.recDriver == nil then
		local drv = CreateFrame("Frame")
		drv:SetScript("OnUpdate", InstProbe.RecUpdate)
		InstProbe.recDriver = drv
	end
	InstProbe.recDriver:Show()
	win:Hide()
	MapUtils:INFO(format("Instance position recording started (%ds). Walk the stairs, turn and zoom the camera. /maputils instrec stops early.", InstProbe.recDuration))
end

function InstProbe.StopRecord(reason)
	if not InstProbe.recording then return end
	InstProbe.recording = false
	if InstProbe.recDriver ~= nil then InstProbe.recDriver:Hide() end
	local reg = _G["D4_InstancePos"]
	local rec, anchors = nil, nil
	if type(reg) == "table" and reg.kf ~= nil and reg.kf.diag ~= nil then
		local diag = reg.kf.diag
		rec, anchors = diag.rec, diag.recAnchors
		diag.rec = nil
		diag.recAnchors = nil
	end
	if InstProbe.recLeased and type(reg) == "table" and reg.impl ~= nil and reg.impl.Release ~= nil then pcall(reg.impl.Release, "_MapUtilsRecord") end
	InstProbe.recLeased = false
	local Add = InstProbe.Add
	Add("Stop: " .. tostring(reason))
	Add("")
	Add("[ANCHORS] key kind id x y z")
	if anchors ~= nil then
		local keys = {}
		for k in pairs(anchors) do keys[#keys + 1] = k end
		table.sort(keys)
		for i = 1, #keys do
			local a = anchors[keys[i]]
			Add(format("A %d %d %d %.3f %.3f %.3f", a.key, a.kind, a.id, a.x, a.y, a.z))
		end
	end
	Add("")
	Add("[EVENTS] " .. tostring(rec and #rec or 0))
	if rec ~= nil then
		for i = 1, #rec do Add(rec[i]) end
	end
	Add("")
	Add("=== END RECORDING ===")
	local win = InstProbe.EnsureWindow()
	win:Show()
	InstProbe.UpdateWindow(format("Recording %s (%d lines) - Select All + Ctrl+C", tostring(reason), #InstProbe.lines), true)
	MapUtils:INFO("Instance position recording finished: " .. tostring(reason))
end

function InstProbe.ToggleRecord()
	if InstProbe.recording then
		InstProbe.StopRecord("stopped")
	else
		InstProbe.StartRecord()
	end
end

function MapUtils:ToggleInstancePosRecord()
	InstProbe.ToggleRecord()
end

local InstMon = {
	["win"] = nil,
	["paused"] = false,
	["elapsed"] = 0,
}

function InstMon.GetDiag()
	local reg = _G["D4_InstancePos"]
	if type(reg) ~= "table" then return nil, nil, nil, nil end
	local kf = reg.kf
	local diag = type(kf) == "table" and kf.diag or nil
	return reg, reg.pos, kf, diag
end

function InstMon.BuildReport()
	local reg, pos, kf, diag = InstMon.GetDiag()
	if reg == nil or pos == nil or kf == nil then return "D4_InstancePos not loaded." end
	local now = GetTime()
	local age = kf.seen and kf.seen > 0 and (now - kf.seen) or 999
	local blocked = math.max(0, (pos.blockedUntil or 0) - now)
	local lastReason = diag and diag.lastReason or "?"
	local visState
	if not pos.active then
		visState = "HIDDEN: inactive (open dungeon map to activate)"
	elseif blocked > 0 then
		visState = format("BLOCKED (%.1fs): %s", blocked, lastReason)
	elseif not kf.on then
		visState = "HIDDEN: no fix yet (" .. lastReason .. ")"
	elseif not kf.confirmed then
		visState = format("HIDDEN: unconfirmed ok=%d (%s)", kf.ok or 0, lastReason)
	elseif age > 2.0 or (kf.rejects or 0) >= 8 then
		visState = format("SHOWN (HOLDING age=%.1fs rej=%d: %s)", age, kf.rejects or 0, lastReason)
	else
		visState = format("SHOWN (age=%.2fs, rms=%.2fpx)", age, kf.rms or 0)
	end

	local phaseNames = {[0] = "idle", [1] = "acquiring", [2] = "tracking", [3] = "nap"}
	local obsParts = {}
	if type(kf.obs) == "table" then
		for _, r in pairs(kf.obs) do
			local a = r.a
			local tag = a ~= nil and ((a.kind == 0 and "P" or "T") .. tostring(a.id)) or "?"
			obsParts[#obsParts + 1] = format("%s(%.2fs)", tag, now - (r.t or now))
		end
		table.sort(obsParts)
	end
	local rotParts = {}
	if type(kf.anchors) == "table" then
		for i = 1, math.min(8, #kf.anchors) do
			local a = kf.anchors[i]
			rotParts[#rotParts + 1] = (a.kind == 0 and "P" or "T") .. tostring(a.id)
		end
	end
	local leaseParts = {}
	for k in pairs(reg.leases or {}) do leaseParts[#leaseParts + 1] = tostring(k) end
	local frameMs = diag and diag.lastFrameMs or 0
	local fps = frameMs > 0.1 and (1000 / frameMs) or 0
	local zoom = GetCameraZoom ~= nil and InstProbe.Call(GetCameraZoom) or "nil"
	local s = kf.s or {0, 0, 0, 0, 0}
	local hdgStr = pos.fix and pos.fix.heading ~= nil and format("%.1f", math.deg(pos.fix.heading)) or "-"
	local lines = {
		"=== InstancePos Live Monitor (v" .. tostring(reg.version) .. ") ===",
		"MAP ARROW: " .. visState,
		format("Inst: %s | Phase: %s | Leases: [%s] | Moving: %s | Zoom: %s | FPS: %.0f (%.1fms)", tostring(pos.instID), phaseNames[pos.phase] or tostring(pos.phase), table.concat(leaseParts, ","), tostring(pos.moving), zoom, fps, frameMs),
		format("Pos: (%.1f, %.1f, %.1f) | Vel: (%.1f, %.1f) | Hdg: %s | Age: %.2fs | RMS: %.2fpx", s[1] or 0, s[2] or 0, s[3] or 0, s[4] or 0, s[5] or 0, hdgStr, age, kf.rms or -1),
		format("Cam: on=%s yaw=%.1f pitch=%.1f wyaw=%.2f | ok=%d rej=%d jumps=%d clStreak=%d", tostring(kf.camOn), math.deg(kf.camYaw or 0), math.deg(kf.camPitch or 0), kf.camWyaw or 0, kf.ok or 0, kf.rejects or 0, kf.jumpStrikes or 0, kf.clampedStreak or 0),
		format("Obs (%d): [%s]", #obsParts, table.concat(obsParts, ", ")),
		format("Pool: %d | Rotation (%d): [%s]", kf.pool and #kf.pool or 0, kf.anchors and #kf.anchors or 0, table.concat(rotParts, ",")),
	}
	if diag ~= nil then
		tinsert(lines, format("Last: reason=%s | n=%d mode=%d rms=%.2fpx step=%.1fyd | pin=%s", tostring(diag.lastReason), diag.lastN or 0, diag.lastMode or 0, diag.lastRms or 0, diag.lastDist or 0, tostring(diag.lastPinID)))
		tinsert(lines, format("Reads: hops=%d ok=%d clamped=%d invalid=%d stale=%d blocked=%d", diag.hops or 0, diag.readsOk or 0, diag.readsClamped or 0, diag.readsInvalid or 0, diag.readsStale or 0, diag.readsBlocked or 0))
		tinsert(lines, format("Solves: ok=%d fail=%d jumpRej=%d outranked=%d refused=%d rescans=%d", diag.solvesOk or 0, diag.solvesFail or 0, diag.jumpsRejected or 0, diag.outranked or 0, diag.refused or 0, diag.rescans or 0))
		if kf.lastError ~= nil then tinsert(lines, "LastError: " .. tostring(kf.lastError)) end
		tinsert(lines, "")
		tinsert(lines, "--- Event Log (" .. tostring(#diag.log) .. ") ---")
		for i = 1, #diag.log do
			tinsert(lines, diag.log[i])
		end
	end
	return table.concat(lines, "\n"), visState
end

function InstMon.Refresh()
	local win = InstMon.win
	if win == nil or not win:IsShown() or InstMon.paused then return end
	local text, visState = InstMon.BuildReport()
	if win.Status ~= nil then win.Status:SetText(visState or "") end
	if win.EditBox:HasFocus() ~= true then MapUtils:SetReadOnlyText(win.EditBox, text) end
end

function InstMon.EnsureWindow()
	if InstMon.win ~= nil then return InstMon.win end
	local win = CreateFrame("Frame", "MapUtilsInstMonWindow", UIParent, "BasicFrameTemplateWithInset")
	win:SetSize(520, 520)
	win:SetPoint("RIGHT", UIParent, "RIGHT", -24, 0)
	win:SetFrameStrata("FULLSCREEN_DIALOG")
	win:SetToplevel(true)
	win:SetMovable(true)
	win:EnableMouse(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	if win.TitleText ~= nil then win.TitleText:SetText("MapUtils InstancePos Live Monitor") end

	local pauseBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	pauseBtn:SetSize(82, 22)
	pauseBtn:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -28)
	pauseBtn:SetText("Pause")
	pauseBtn:SetScript("OnClick", function()
		InstMon.paused = not InstMon.paused
		pauseBtn:SetText(InstMon.paused and "Resume" or "Pause")
		if not InstMon.paused then InstMon.Refresh() end
	end)
	win.PauseBtn = pauseBtn

	local clearBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	clearBtn:SetSize(78, 22)
	clearBtn:SetPoint("LEFT", pauseBtn, "RIGHT", 6, 0)
	clearBtn:SetText("Clear")
	clearBtn:SetScript("OnClick", function()
		local _, _, _, diag = InstMon.GetDiag()
		if diag ~= nil then
			wipe(diag.log)
			diag.hops, diag.readsOk, diag.readsClamped, diag.readsInvalid, diag.readsStale, diag.readsBlocked = 0, 0, 0, 0, 0, 0
			diag.solvesOk, diag.solvesFail, diag.jumpsRejected, diag.outranked, diag.refused, diag.rescans = 0, 0, 0, 0, 0, 0
		end
		InstMon.Refresh()
	end)

	local copyBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	copyBtn:SetSize(92, 22)
	copyBtn:SetPoint("LEFT", clearBtn, "RIGHT", 6, 0)
	copyBtn:SetText("Select All")
	copyBtn:SetScript("OnClick", function()
		InstMon.paused = true
		pauseBtn:SetText("Resume")
		local text = InstMon.BuildReport()
		MapUtils:SetReadOnlyText(win.EditBox, text)
		win.EditBox:SetFocus()
		win.EditBox:HighlightText()
	end)

	local status = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	status:SetPoint("TOPLEFT", pauseBtn, "BOTTOMLEFT", 2, -4)
	status:SetPoint("RIGHT", win, "RIGHT", -16, 0)
	status:SetJustifyH("LEFT")
	status:SetText("Waiting...")
	win.Status = status

	win.SF = CreateFrame("ScrollFrame", "MapUtilsInstMonScroll", win, "UIPanelScrollFrameTemplate")
	win.SF:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -70)
	win.SF:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -34, 14)
	win.EditBox = CreateFrame("EditBox", "MapUtilsInstMonEditBox", win.SF)
	win.EditBox:SetMultiLine(true)
	win.EditBox:SetAutoFocus(false)
	win.EditBox:SetMaxLetters(0)
	win.EditBox:SetFontObject(ChatFontNormal)
	win.EditBox:SetSize(460, 420)
	win.EditBox:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
	MapUtils:MakeReadOnlyEditBox(win.EditBox)
	win.SF:SetScrollChild(win.EditBox)
	win.SF:SetScript("OnMouseDown", function() win.EditBox:SetFocus() end)

	win:SetScript("OnUpdate", function(_, elapsed)
		InstMon.elapsed = InstMon.elapsed + elapsed
		if InstMon.elapsed < 0.15 then return end
		InstMon.elapsed = 0
		InstMon.Refresh()
	end)
	win:SetScript("OnShow", function()
		local _, _, _, diag = InstMon.GetDiag()
		if diag ~= nil then diag.logEnabled = true end
		InstMon.paused = false
		pauseBtn:SetText("Pause")
		InstMon.Refresh()
	end)
	win:SetScript("OnHide", function()
		local _, _, _, diag = InstMon.GetDiag()
		if diag ~= nil then diag.logEnabled = false end
	end)

	InstMon.win = win
	return win
end

function MapUtils:ToggleInstancePosMonitor()
	local win = InstMon.EnsureWindow()
	if win:IsShown() then
		win:Hide()
	else
		win:Show()
	end
end
