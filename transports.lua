local _, MapUtils = ...
local Transport = {
	media = "Interface\\AddOns\\MapUtils\\media\\",
	icons = {
		ship = "vessel_ship",
		zeppelin = "vessel_zeppelin",
		tram = "vessel_tram"
	},
	rects = {
		[0] = {44688.53, 29795.11, 32601.04, 9894.93},
		[1] = {44878.66, 29916.10, 8723.96, 14824.53}
	},
	codes = {
		era = "e",
		forever = "f",
		tbc = "t",
		wrath = "w",
		cata = "c",
		mists = "m"
	},
	decoded = {},
	worldPins = {},
	minimapPins = {},
	pending = {},
	announce = {},
	lastAnnounce = {},
	lastTriggers = {},
	samples = {},
	sampleCount = 0,
	evalFore = {},
	evalSide = {},
	cands = {},
	received = {},
	queryGap = 180,
	staleQueryGap = 300,
	maxAge = 30 * 86400,
	selfPriority = 15 * 60,
	futureTolerance = 5,
	driftAge = 2 * 3600,
	announceGap = 60,
	perMessage = 10,
	maxPerSender = 60,
	iconSize = 22,
	worldVesselScale = 1.45,
	world3DVesselScale = 1.75,
	minimapIconSize = 18,
	sprite3DCols = 8,
	sprite3DRows = 4,
	sprite3DTurns = 32,
	sprite3DLean = math.cos(math.rad(26)),
	sprite3DSheets = {
		vessel_ship = "vessel_ship_3d",
		vessel_ship_elf = "vessel_ship_elf_3d",
		vessel_zeppelin = "vessel_zeppelin_3d",
		vessel_airship_alliance = "vessel_airship_alliance_3d",
		vessel_airship_horde = "vessel_airship_horde_3d"
	},
	worldYards = {
		vessel_ship = 132,
		vessel_ship_elf = 122,
		vessel_zeppelin = 98,
		vessel_airship_alliance = 114,
		vessel_airship_horde = 114
	},
	dockRadius = 150,
	dockTolerance = 15,
	interval = 0.05,
	worldInterval = 0.25,
	idleInterval = 0.5,
	triggerInterval = 0.5,
	triggerCooldown = 25,
	windowMax = 7.0,
	windowMin = 3.5,
	minSamples = 8,
	maxGap = 2.5,
	maxStepSpeed = 80,
	minNetDist = 35,
	minShipArc = 68,
	minShipSpeed = 14.0,
	safePlayerSpeed = 19.5,
	minExcessDist = 18,
	ambiguityGap = 10,
	ambiguityCap = 22,
	zoneMatchMaxAge = 45,
	zonePreRadius = 140,
	zonePostRadius = 110,
	hullLimits = {
		ship = {
			search = 46,
			maxFore = 38,
			maxSide = 30,
			foreSpan = 58,
			sideSpan = 30
		},
		zeppelin = {
			search = 44,
			maxFore = 36,
			maxSide = 30,
			foreSpan = 52,
			sideSpan = 30
		},
		tram = {
			search = 22,
			maxFore = 22,
			maxSide = 16,
			foreSpan = 32,
			sideSpan = 16
		}
	},
	logLimit = 5000
}

MapUtils.Transport = Transport
function Transport.GetRoutes()
	return MapUtils.TRANSPORTROUTES or {}
end

function Transport.IsSecret(...)
	return MapUtils.Comm ~= nil and MapUtils.Comm.IsSecret(...)
end

function Transport.GetCode()
	return Transport.codes[MapUtils:GetFlavor() or ""] or "x"
end

function Transport.Now()
	if Transport.clockOffset ~= nil then return GetTime() + Transport.clockOffset end

	return GetServerTime()
end

function Transport.CalibrateClock()
	local frame = CreateFrame("FRAME")
	local last = GetServerTime()
	frame:SetScript(
		"OnUpdate",
		function(self)
			local now = GetServerTime()
			if now ~= last then
				Transport.clockOffset = now - GetTime()
				self:SetScript("OnUpdate", nil)
			end
		end
	)
end

function Transport.Decode(route)
	local d = {
		rtt = route.rtt,
		x = {},
		y = {},
		dx = {},
		dy = {},
		dt = {},
		dir = {},
		ddir = {},
		offset = {
			[0] = 0
		},
		inst = {},
		wx = {},
		wy = {},
		segLen = {},
		segSpd = {},
		bounds = {},
		plat = {},
		trig = {},
		zoning = {},
		jump = {},
		rawp = {}
	}

	local x, y, t, dir = 0, 0, 0, 0
	for i, packed in ipairs(route.points) do
		local f1, f2, f3, _, f5, f6, f7, f8, f9 = strsplit(":", packed)
		local dx, dy, dt, ddir = tonumber(f1) or 0, tonumber(f2) or 0, tonumber(f3) or 0, math.rad(tonumber(f5) or 0)
		x, y, t, dir = x + dx, y + dy, t + dt, dir + ddir
		d.x[i], d.y[i], d.offset[i], d.dir[i] = x, y, t, dir
		d.dx[i], d.dy[i], d.dt[i], d.ddir[i] = dx, dy, dt, ddir
		local flag = f6
		for k = 1, 4 do
			if flag == nil then break end
			local kind = flag:sub(1, 4)
			if kind == "plat" then
				local number = tonumber(flag:sub(5))
				if number ~= nil then d.plat[number] = i end
			elseif kind == "trig" then
				local number = tonumber(flag:sub(5))
				if number ~= 0 then d.trig[#d.trig + 1] = i end
			elseif kind == "zone" then
				d.zoning[i] = true
			elseif kind == "jump" then
				d.jump[i] = true
			elseif kind == "rawp" then
				d.rawp[i] = true
			end

			if k == 1 then
				flag = f7
			elseif k == 2 then
				flag = f8
			elseif k == 3 then
				flag = f9
			end
		end

		local inst, wx, wy = Transport.ToWorld(route, d, i, x, y)
		d.inst[i], d.wx[i], d.wy[i] = inst, wx, wy
		if i > 1 and not d.jump[i] and not d.zoning[i] and inst == d.inst[i - 1] and dt > 0 then
			local px, py = d.wx[i - 1], d.wy[i - 1]
			local segLen = math.sqrt((wx - px) ^ 2 + (wy - py) ^ 2)
			local segSpd = segLen / dt
			d.segLen[i], d.segSpd[i] = segLen, segSpd
			if segSpd >= 6 then
				local b = d.bounds[inst]
				if b == nil then
					d.bounds[inst] = {math.min(wx, px), math.max(wx, px), math.min(wy, py), math.max(wy, py)}
				else
					b[1] = math.min(b[1], wx, px)
					b[2] = math.max(b[2], wx, px)
					b[3] = math.min(b[3], wy, py)
					b[4] = math.max(b[4], wy, py)
				end
			end
		else
			d.segLen[i], d.segSpd[i] = 0, 0
		end
	end

	d.count = #route.points
	d.offset[d.count] = route.rtt

	return d
end

function Transport.DecodeNext()
	local queue = Transport.decodeQueue
	if queue == nil then return end
	local id = tremove(queue)
	local route = id ~= nil and Transport.GetRoutes()[id] or nil
	if route ~= nil and Transport.decoded[id] == nil then Transport.decoded[id] = Transport.Decode(route) end
	if #queue == 0 then
		Transport.decodeQueue = nil

		return
	end

	C_Timer.After(0, Transport.DecodeNext)
end

function Transport.IsPausedInstance()
	if GetInstanceInfo == nil then return false end
	local _, instanceType = GetInstanceInfo()

	return instanceType == "party" or instanceType == "raid" or instanceType == "arena" or instanceType == "pvp"
end

function Transport.SyncInstanceState()
	if Transport.IsPausedInstance() then
		if Transport.triggerTicker ~= nil then
			Transport.triggerTicker:Cancel()
			Transport.triggerTicker = nil
		end

		Transport.ClearSamples()
		if Transport.minimapUpdater ~= nil then Transport.minimapUpdater:Hide() end
		Transport.HideFrom(Transport.minimapPins, 1)
		Transport.minimapIdle = true
	else
		if Transport.triggerTicker == nil and Transport.profiledCheckTriggers ~= nil and C_Timer ~= nil and C_Timer.NewTicker ~= nil then
			Transport.triggerTicker = C_Timer.NewTicker(Transport.triggerInterval, Transport.profiledCheckTriggers)
		end

		if Transport.minimapUpdater ~= nil then
			Transport.minimapUpdater.elapsed = Transport.idleInterval
			Transport.minimapUpdater:Show()
		end
	end
end

function Transport.Init()
	local queue = {}
	for id in pairs(Transport.GetRoutes()) do
		tinsert(queue, id)
	end

	if #queue == 0 then return end
	Transport.decodeQueue = queue
	C_Timer.After(0, Transport.DecodeNext)
	Transport.CalibrateClock()
	Transport.profiledCheckTriggers = MapUtils.Profile("transports CheckTriggers", Transport.CheckTriggers)
	if MapUtils.Comm ~= nil then MapUtils.Comm.Register("T", Transport.OnMessage) end
	C_Timer.After(25 + math.random() * 25, function() Transport.Query(true) end)
	Transport.CreateUpdaters()
	Transport.SyncInstanceState()
end

function Transport.GetStore()
	if type(MAUTTAB) ~= "table" then return nil end
	local cache = Transport.storeCache
	if cache ~= nil and cache.db == MAUTTAB and cache.sync == MAUTTAB.TRANSPORTSYNC and cache.sync ~= nil and cache.sync[cache.flavor] == cache.store then return cache.store end
	if type(MAUTTAB.TRANSPORTSYNC) ~= "table" then MAUTTAB.TRANSPORTSYNC = {} end
	local flavor = MapUtils:GetFlavor() or "unknown"
	if type(MAUTTAB.TRANSPORTSYNC[flavor]) ~= "table" then MAUTTAB.TRANSPORTSYNC[flavor] = {} end
	Transport.storeCache = {db = MAUTTAB, sync = MAUTTAB.TRANSPORTSYNC, flavor = flavor, store = MAUTTAB.TRANSPORTSYNC[flavor]}

	return MAUTTAB.TRANSPORTSYNC[flavor]
end

function Transport.GetBuild()
	local _, build = GetBuildInfo()

	return tostring(build or "")
end

function Transport.GetKnown(id, store, now)
	store = store or Transport.GetStore()
	local known = store ~= nil and store[id] or nil
	if type(known) ~= "table" or type(known.p) ~= "number" or type(known.t) ~= "number" then return nil end
	now = now or Transport.Now()
	if now - known.t > Transport.maxAge then return nil end
	if known.b == nil then known.b = Transport.GetBuild() end

	return known
end

function Transport.IsOutdated(known)
	return known ~= nil and known.b ~= Transport.GetBuild()
end

function Transport.GetWarning(known)
	if known == nil then return nil end
	if Transport.IsOutdated(known) then return MapUtils:Trans("LID_VESSELOUTDATED") end
	if Transport.Now() - known.t > Transport.driftAge then return format(MapUtils:Trans("LID_VESSELDRIFT"), math.floor(Transport.driftAge / 3600)) end

	return nil
end

function Transport.GetCycle(id, routes, store, now)
	routes = routes or Transport.GetRoutes()
	now = now or Transport.Now()
	local route, known = routes[id], Transport.GetKnown(id, store, now)
	if route == nil or known == nil then return nil end

	return (now - known.p) % route.rtt
end

function Transport.FindIndex(d, cycle)
	local start = d.hint or 1
	if start > d.count or start > 1 and d.offset[start - 1] > cycle then start = 1 end
	for i = start, d.count do
		if d.offset[i] > cycle then
			d.hint = i

			return i
		end
	end

	d.hint = d.count

	return d.count
end

function Transport.ToWorld(route, d, index, x, y)
	if d.rawp[index] then return route.raw, x, y end
	if route.coords >= 0 then return route.coords, x, y end
	local instance = x < 0.5 and 1 or 0
	local rect = Transport.rects[instance]

	return instance, rect[3] - rect[1] * x, rect[4] - rect[2] * y
end

function Transport.GetPosition(id, routes, store, now)
	routes = routes or Transport.GetRoutes()
	local route, d = routes[id], Transport.decoded[id]
	local cycle = Transport.GetCycle(id, routes, store, now)
	if cycle == nil or d == nil then return nil end
	local index = Transport.FindIndex(d, cycle)
	if d.jump[index] then return nil end
	local x, y, angle, zoning = d.x[index], d.y[index], d.dir[index], false
	if index > 1 then
		local f = d.dt[index] > 0 and math.min(1, math.max(0, (cycle - d.offset[index - 1]) / d.dt[index])) or 1
		x = d.x[index - 1] + d.dx[index] * f
		y = d.y[index - 1] + d.dy[index] * f
		angle = d.dir[index - 1] + d.ddir[index] * f
		zoning = d.zoning[index] == true
	end

	local instance, wx, wy = Transport.ToWorld(route, d, index, x, y)
	local rem = d.offset[index] - cycle

	return instance, wx, wy, angle, zoning, rem
end

function Transport.GetPlatformWorld(kind, number)
	Transport.platformWorld = Transport.platformWorld or {}
	local key = kind .. number
	if Transport.platformWorld[key] == nil then
		local instance, pos = nil, nil
		if MapUtils.GetTransportPlatformWorldPos ~= nil then instance, pos = MapUtils:GetTransportPlatformWorldPos(kind, number) end
		Transport.platformWorld[key] = instance ~= nil and {instance, pos.y, pos.x} or false
	end

	return Transport.platformWorld[key] or nil
end

function Transport.GetWorldMapPosition(id, routes, store, now)
	routes = routes or Transport.GetRoutes()
	local instance, wx, wy, angle, zoning, rem = Transport.GetPosition(id, routes, store, now)
	local route, d = routes[id], Transport.decoded[id]
	if instance == nil or route.kind ~= "tram" or d.plat[1] == nil or d.plat[2] == nil then return instance, wx, wy, angle, zoning, rem end
	local from, to = Transport.GetPlatformWorld(route.kind, 1), Transport.GetPlatformWorld(route.kind, 2)
	local x1, x2 = d.x[d.plat[1]], d.x[d.plat[2]]
	if from == nil or to == nil or from[1] ~= to[1] or x1 == x2 then return nil end
	local f = math.min(1, math.max(0, (wx - x1) / (x2 - x1)))

	return from[1], from[2] + (to[2] - from[2]) * f, from[3] + (to[3] - from[3]) * f, 0, false, rem
end

function Transport.GetPlatformTimes(id)
	local route, d = Transport.GetRoutes()[id], Transport.decoded[id]
	local cycle = Transport.GetCycle(id)
	if cycle == nil or d == nil then return nil end
	local index = Transport.FindIndex(d, cycle)
	local list = {}
	for number, pointIndex in pairs(d.plat) do
		local docked = pointIndex == index
		local wait = docked and d.offset[pointIndex] - cycle or d.offset[pointIndex - 1] - cycle
		if wait < 0 then wait = wait + route.rtt end
		tinsert(
			list,
			{
				number = number,
				name = route.platforms[number],
				docked = docked,
				wait = wait,
				stay = d.offset[pointIndex] - d.offset[pointIndex - 1]
			}
		)
	end

	table.sort(list, function(a, b) return a.number < b.number end)

	return list
end

function Transport.FormatTime(seconds)
	seconds = math.max(0, math.floor(seconds))

	return format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

function Transport.FormatAge(seconds)
	seconds = math.max(60, math.floor(seconds))
	if SecondsToTime ~= nil then return SecondsToTime(seconds, true) end

	return format("%d min", math.floor(seconds / 60))
end

function Transport.ShortName(name)
	local translated = MapUtils:TransName(name) or name or "?"

	return (strsplit(",", translated))
end

function Transport.GetStatusText(entry, prefix)
	local name = prefix or Transport.ShortName(entry.name)
	if entry.docked then return format(entry.wait <= 30 and "|cffff4040%s|r" or "|cffffd100%s|r", format(MapUtils:Trans("LID_VESSELDOCKED"), name, Transport.FormatTime(entry.wait))) end

	return format("|cff4cff4c%s|r", format(MapUtils:Trans("LID_VESSELARRIVESDEPARTS"), name, Transport.FormatTime(entry.wait), Transport.FormatTime(entry.wait + entry.stay)))
end

function Transport.AddStatusLine(tooltip, entry, prefix)
	tooltip:AddLine(Transport.GetStatusText(entry, prefix))
end

function Transport.AddSourceLine(tooltip, id)
	local known = Transport.GetKnown(id)
	if known == nil then return end
	local age = Transport.FormatAge(Transport.Now() - known.t)
	if known.s == "self" then
		tooltip:AddLine(format(MapUtils:Trans("LID_VESSELSOURCESELF"), age), 0.6, 0.6, 0.6)
	else
		tooltip:AddLine(format(MapUtils:Trans("LID_VESSELSOURCE"), tostring(known.s), age), 0.6, 0.6, 0.6)
	end

	local warning = Transport.GetWarning(known)
	if warning ~= nil then tooltip:AddLine(warning, 1, 0.6, 0.2, true) end
end

function Transport.FillTooltip(tooltip, id)
	local route = Transport.GetRoutes()[id]
	if route == nil then return end
	tooltip:AddLine(MapUtils:TransName(route.vessel) or route.vessel, 1, 1, 1)
	local names = {}
	for number = 1, #route.platforms do
		tinsert(names, Transport.ShortName(route.platforms[number]))
	end

	tooltip:AddLine(table.concat(names, " - "), 0.6, 0.6, 0.6)
	for _, entry in ipairs(Transport.GetPlatformTimes(id) or {}) do
		Transport.AddStatusLine(tooltip, entry)
	end

	Transport.AddSourceLine(tooltip, id)
end

function Transport.RefreshTooltip(pin)
	if pin.routeID == nil or not GameTooltip:IsOwned(pin) then return end
	GameTooltip:ClearLines()
	Transport.FillTooltip(GameTooltip, pin.routeID)
	GameTooltip:Show()
	pin.tooltipTime = GetTime()
end

function Transport.OnPinEnter(pin)
	GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
	Transport.RefreshTooltip(pin)
end

function Transport.OnPinLeave(pin)
	if GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
end

function Transport.AcquirePin(list, index, parent)
	local pin = list[index]
	if pin == nil then
		pin = CreateFrame("FRAME", nil, parent)
		if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(pin) end
		pin.texture = pin:CreateTexture(nil, "OVERLAY")
		pin.texture:SetAllPoints(pin)
		if pin.texture.SetSnapToPixelGrid ~= nil then pin.texture:SetSnapToPixelGrid(false) end
		if pin.texture.SetTexelSnappingBias ~= nil then pin.texture:SetTexelSnappingBias(0) end
		pin.shadow = pin:CreateTexture(nil, "OVERLAY", nil, -1)
		pin.shadow:SetVertexColor(0, 0, 0, 1)
		if pin.shadow.SetSnapToPixelGrid ~= nil then pin.shadow:SetSnapToPixelGrid(false) end
		if pin.shadow.SetTexelSnappingBias ~= nil then pin.shadow:SetTexelSnappingBias(0) end
		pin.shadow:Hide()
		pin.outline = {}
		for i = 1, 8 do
			local texture = pin:CreateTexture(nil, "OVERLAY", nil, -1)
			texture:SetVertexColor(0, 0, 0, 1)
			if texture.SetSnapToPixelGrid ~= nil then texture:SetSnapToPixelGrid(false) end
			if texture.SetTexelSnappingBias ~= nil then texture:SetTexelSnappingBias(0) end
			pin.outline[i] = texture
		end

		pin:EnableMouse(true)
		pin:SetScript("OnEnter", Transport.OnPinEnter)
		pin:SetScript("OnLeave", Transport.OnPinLeave)
		pin:SetScript("OnHide", Transport.OnPinLeave)
		list[index] = pin
	end

	return pin
end

function Transport.Is3DModeActive()
	if MapUtils.HasMap3DData == nil or not MapUtils:HasMap3DData() then return false end
	if MapUtils.GetMap3DAlpha == nil or MapUtils:GetMap3DAlpha() <= 0.1 then return false end

	return true
end

function Transport.ApplySprite3DHeading(tex, angle)
	local turns = Transport.sprite3DTurns
	local cols = Transport.sprite3DCols
	local rows = Transport.sprite3DRows
	local lean = Transport.sprite3DLean
	local t = (angle / (2 * math.pi) * turns) % turns
	local cell = math.floor(t + 0.5) % turns
	local delta = ((t - cell + turns / 2) % turns - turns / 2) * (2 * math.pi / turns)
	local gx = cell % cols
	local gy = (cell - gx) / cols
	local cu = (gx + 0.5) / cols
	local cv = (gy + 0.5) / rows
	local c = math.cos(delta) * 0.5
	local s = math.sin(delta) * 0.5
	local a = s / lean
	local b = s * lean
	tex:SetTexCoord(
		cu + (-c + a) / cols, cv + (-b - c) / rows,
		cu + (-c - a) / cols, cv + (-b + c) / rows,
		cu + (c + a) / cols, cv + (b - c) / rows,
		cu + (c - a) / cols, cv + (b + c) / rows
	)
end

function Transport.ShowPin(pin, id, route, size, angle, zoning, physicalHeight, keepPoints, isWorldMap)
	local routeChanged = pin.routeID ~= id
	pin.routeID = id
	local iconKey = route.icon or Transport.icons[route.kind] or Transport.icons.ship
	local sheet3D = isWorldMap and route.kind ~= "tram" and Transport.Is3DModeActive() and Transport.sprite3DSheets[iconKey] or nil
	local use3D = sheet3D ~= nil
	local isRealistic = route.kind ~= "tram"
	local iconPath
	if use3D then
		local basePath = MapUtils.GetMap3DMediaPath ~= nil and MapUtils:GetMap3DMediaPath() or "Interface\\AddOns\\MapUtils_3D\\media\\map3d\\"
		iconPath = basePath .. "vessels\\" .. sheet3D
	else
		iconPath = Transport.media .. iconKey
	end

	local iconChanged = pin.icon ~= iconPath or pin.is3DSprite ~= use3D
	if iconChanged then
		pin.texture:SetTexture(iconPath, "CLAMP", "CLAMP", "TRILINEAR")
		if use3D then
			pin.texture:SetRotation(0)
			pin.shadow:SetTexture(iconPath, "CLAMP", "CLAMP", "TRILINEAR")
			pin.shadow:SetRotation(0)
			for _, texture in ipairs(pin.outline) do
				texture:Hide()
			end
		elseif isRealistic then
			pin.texture:SetTexCoord(0, 1, 0, 1)
			pin.shadow:SetTexture(iconPath, "CLAMP", "CLAMP", "TRILINEAR")
			pin.shadow:SetTexCoord(0, 1, 0, 1)
			for _, texture in ipairs(pin.outline) do
				texture:Hide()
			end
		else
			pin.texture:SetTexCoord(0, 1, 0, 1)
			pin.shadow:Hide()
			for _, texture in ipairs(pin.outline) do
				texture:SetTexture(iconPath)
				texture:SetTexCoord(0, 1, 0, 1)
				texture:Show()
			end
		end

		pin.icon = iconPath
		pin.is3DSprite = use3D
		pin.isRealistic = isRealistic
		pin.rotation = nil
	end

	pin.isFlying = route.kind == "zeppelin"
	if physicalHeight == nil then physicalHeight = select(2, GetPhysicalScreenSize()) end
	local effective = pin:GetEffectiveScale()
	local step = (physicalHeight ~= nil and physicalHeight > 0 and effective > 0) and 768 / physicalHeight / effective or 1
	if iconChanged or pin.layoutSize ~= size or pin.layoutStep == nil or math.abs(pin.layoutStep - step) > step * 0.01 then
		pin.layoutSize, pin.layoutStep = size, step
		pin:SetSize(size, size)
		if use3D then
			local shadowScale = pin.isFlying and 0.84 or 0.96
			local sx = pin.isFlying and size * 0.19 or size * 0.05
			local sy = pin.isFlying and -size * 0.30 or -size * 0.07
			pin.shadow:ClearAllPoints()
			pin.shadow:SetPoint("CENTER", pin, "CENTER", sx, sy)
			pin.shadow:SetSize(size * shadowScale, size * shadowScale)
			pin.shadow:SetAlpha(pin.isFlying and 0.28 or 0.24)
			pin.shadow:Show()
		elseif isRealistic then
			local sx = pin.isFlying and size * 0.14 or size * 0.06
			local sy = pin.isFlying and -size * 0.18 or -size * 0.07
			pin.shadow:ClearAllPoints()
			pin.shadow:SetPoint("CENTER", pin, "CENTER", sx, sy)
			pin.shadow:SetSize(size * (pin.isFlying and 0.90 or 0.98), size * (pin.isFlying and 0.90 or 0.98))
			pin.shadow:SetAlpha(pin.isFlying and 0.30 or 0.32)
			pin.shadow:Show()
		else
			pin.shadow:Hide()
			for i, texture in ipairs(pin.outline) do
				local outlineAngle = (i - 1) * math.pi / 4
				texture:ClearAllPoints()
				texture:SetPoint("CENTER", pin, "CENTER", math.floor(math.cos(outlineAngle) + 0.5) * step, math.floor(math.sin(outlineAngle) + 0.5) * step)
				texture:SetSize(size, size)
			end
		end
	end

	local rotation = route.kind == "tram" and 0 or angle or 0
	if iconChanged or pin.rotation == nil or math.abs(pin.rotation - rotation) > 0.002 then
		pin.rotation = rotation
		if use3D then
			Transport.ApplySprite3DHeading(pin.texture, rotation)
			Transport.ApplySprite3DHeading(pin.shadow, rotation)
		else
			pin.texture:SetRotation(rotation)
			if isRealistic then
				pin.shadow:SetRotation(rotation)
			else
				for _, texture in ipairs(pin.outline) do
					texture:SetRotation(rotation)
				end
			end
		end
	end

	local alpha = zoning and 0.45 or 1
	if pin.shownAlpha ~= alpha then
		pin.shownAlpha = alpha
		pin:SetAlpha(alpha)
	end

	if not keepPoints then pin:ClearAllPoints() end
	if not pin:IsShown() then pin:Show() end
	if GameTooltip:IsOwned(pin) and (routeChanged or GetTime() - (pin.tooltipTime or 0) >= 1) then Transport.RefreshTooltip(pin) end
end

function Transport.HideFrom(list, first)
	for i = first, #list do
		list[i]:Hide()
		list[i].routeID = nil
		list[i].lastX = nil
		list[i].lastY = nil
		list[i].animMoving = false
	end
end

function Transport.Enabled(worldMap)
	if worldMap then return MapUtils:IsPinShownOnMap("VESSELWORLDMAPPINS", true) end

	return (MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("PIERS")) and MapUtils:GetConfig("VESSELMINIMAPPINS", true) == true
end

function Transport.GetCanvas()
	if WorldMapFrame == nil then return nil end
	if WorldMapFrame.GetCanvas ~= nil then return WorldMapFrame:GetCanvas() end
	if WorldMapFrame.ScrollContainer == nil then return nil end

	return WorldMapFrame.ScrollContainer.Child
end

function Transport.GetOneMapProjections(mapID)
	if MapUtils.IsOneMap == nil or not MapUtils:IsOneMap() or MapUtils.IsZoneDetailMap == nil or not MapUtils:IsZoneDetailMap(mapID) then return nil end
	local space = MapUtils:GetZoneDetailSpace(mapID)
	local continents = MapUtils:GetZoneDetailContinents(space)
	Transport.oneMapProjectionCache = Transport.oneMapProjectionCache or {}
	local cached = Transport.oneMapProjectionCache[mapID]
	if cached ~= nil and cached.space == space and cached.continentCount == #continents then return cached.list or nil end
	local minX, maxX, minY, maxY = MapUtils:GetZoneDetailRawRect(mapID)
	if minX == nil then return nil end
	local hostL, hostR, hostT, hostB = 0, 1, 0, 1
	if mapID ~= space then hostL, hostR, hostT, hostB = C_Map.GetMapRectOnMap(mapID, space) end
	if hostL == nil or hostR <= hostL or hostB <= hostT then return nil end
	local list = {}
	for _, continentID in ipairs(continents) do
		local rect = MapUtils.GetMapRect(continentID)
		local l, r, t, b = 0, 1, 0, 1
		if continentID ~= space then l, r, t, b = C_Map.GetMapRectOnMap(continentID, space) end
		if rect ~= nil and l ~= nil and r > l and b > t then
			tinsert(
				list,
				{
					rect = rect,
					ox = (l - hostL) / (hostR - hostL),
					oy = (t - hostT) / (hostB - hostT),
					sx = (r - l) / (hostR - hostL),
					sy = (b - t) / (hostB - hostT)
				}
			)
		end
	end

	for _, extra in ipairs(Transport.GetOtherInstanceZones(space)) do
		local l, r, t, b = C_Map.GetMapRectOnMap(extra.mapID, space)
		if l ~= nil and r > l and b > t then
			tinsert(
				list,
				{
					rect = extra.rect,
					ox = (l - hostL) / (hostR - hostL),
					oy = (t - hostT) / (hostB - hostT),
					sx = (r - l) / (hostR - hostL),
					sy = (b - t) / (hostB - hostT)
				}
			)
		end
	end

	list.minX, list.maxX, list.minY, list.maxY = minX, maxX, minY, maxY
	Transport.oneMapProjectionCache[mapID] = {space = space, continentCount = #continents, list = list}

	return list
end

function Transport.GetOtherInstanceZones(space)
	Transport.otherZones = Transport.otherZones or {}
	if Transport.otherZones[space] ~= nil then return Transport.otherZones[space] end
	local list, instances = {}, {}
	for _, continentID in ipairs(MapUtils:GetZoneDetailContinents(space)) do
		local rect = MapUtils.GetMapRect(continentID)
		if rect ~= nil then instances[rect.continentID] = true end
	end

	for _, continentID in ipairs(MapUtils:GetZoneDetailContinents(space)) do
		for _, child in ipairs(C_Map.GetMapChildrenInfo(continentID, Enum.UIMapType.Zone, false) or {}) do
			local rect = MapUtils.GetMapRect(child.mapID)
			if rect ~= nil and rect.continentID ~= nil and not instances[rect.continentID] then
				tinsert(
					list,
					{
						mapID = child.mapID,
						rect = rect
					}
				)
			end
		end
	end

	Transport.otherZones[space] = list

	return list
end

function Transport.GetProjections(mapID)
	local list = Transport.GetOneMapProjections(mapID)
	if list ~= nil and #list > 0 then return list end
	Transport.projectionCache = Transport.projectionCache or {}
	if Transport.projectionCache[mapID] ~= nil then return Transport.projectionCache[mapID] end
	local rect = MapUtils.GetMapRect(mapID)
	if rect == nil then return nil end
	local projections = {
		{
			rect = rect,
			ox = 0,
			oy = 0,
			sx = 1,
			sy = 1
		},
		minX = 0,
		maxX = 1,
		minY = 0,
		maxY = 1
	}

	for _, child in ipairs(C_Map.GetMapChildrenInfo(mapID, Enum.UIMapType.Zone, false) or {}) do
		local childRect = MapUtils.GetMapRect(child.mapID)
		if childRect ~= nil and childRect.continentID ~= nil and childRect.continentID ~= rect.continentID then
			local l, r, t, b = C_Map.GetMapRectOnMap(child.mapID, mapID)
			if l ~= nil and r > l and b > t then
				tinsert(
					projections,
					{
						rect = childRect,
						ox = l,
						oy = t,
						sx = r - l,
						sy = b - t
					}
				)
			end
		end
	end

	Transport.projectionCache[mapID] = projections

	return projections
end

function Transport.Project(projections, instance, wx, wy)
	for _, p in ipairs(projections) do
		if p.rect.continentID == instance then
			local cx, cy = (wx - p.rect[1].y) / p.rect[2].y, (wy - p.rect[1].x) / p.rect[2].x
			if cx >= 0 and cx <= 1 and cy >= 0 and cy <= 1 then
				local mx, my = p.ox + cx * p.sx, p.oy + cy * p.sy
				if mx >= projections.minX and mx <= projections.maxX and my >= projections.minY and my <= projections.maxY then return mx, my end
			end
		end
	end

	return nil
end

function Transport.GetViewport(canvas, w, h)
	local scroll = WorldMapFrame.ScrollContainer
	if scroll == nil or MapUtils.GetCanvasScroll == nil then return nil end
	local x, y = MapUtils:GetCanvasScroll(scroll)
	local canvasScale = canvas:GetEffectiveScale()
	if x == nil or y == nil or canvasScale == nil or canvasScale <= 0 then return nil end
	local ratio = scroll:GetEffectiveScale() / canvasScale
	local margin = 32 + Transport.iconSize

	return x, y, (scroll:GetWidth() / 2 + margin) * ratio / w, (scroll:GetHeight() / 2 + margin) * ratio / h
end

function Transport.SetupPinMotion(pin, id, route, routes, store, now, projections, w, h, px, py, angle, rem)
	pin.animMoving = false
	if rem == nil or rem <= 0.01 then return end
	local sampleDt = math.min(rem * 0.5, 0.25)
	local inst2, wx2, wy2, angle2 = Transport.GetWorldMapPosition(id, routes, store, now + sampleDt)
	if inst2 == nil then return end
	local mx2, my2 = Transport.Project(projections, inst2, wx2, wy2)
	if mx2 == nil then return end
	local vx = (w * mx2 - px) / sampleDt
	local vy = (-h * my2 - py) / sampleDt
	local rot0 = route.kind == "tram" and 0 or angle or 0
	local vrot = (route.kind == "tram" or angle == nil or angle2 == nil) and 0 or ((angle2 - angle) / sampleDt)
	if math.abs(vx) < 0.0001 and math.abs(vy) < 0.0001 and math.abs(vrot) < 0.0001 then return end
	pin.animT0 = GetTime()
	pin.animMaxDt = rem
	pin.animX0, pin.animY0 = px, py
	pin.animVX, pin.animVY = vx, vy
	pin.animRot0, pin.animVRot = rot0, vrot
	pin.animMoving = true
end

function Transport.ApplyPinRotation(pin, rot)
	if pin.rotation ~= nil and math.abs(pin.rotation - rot) <= 0.002 then return end
	pin.rotation = rot
	if pin.is3DSprite then
		Transport.ApplySprite3DHeading(pin.texture, rot)
		Transport.ApplySprite3DHeading(pin.shadow, rot)
	else
		pin.texture:SetRotation(rot)
		if pin.isRealistic then
			pin.shadow:SetRotation(rot)
		else
			local outline = pin.outline
			for j = 1, #outline do
				outline[j]:SetRotation(rot)
			end
		end
	end
end

function Transport.StepWorld()
	local shown = Transport.worldShown or 0
	if shown == 0 or (Transport.worldMoving or 0) == 0 then return end
	local canvas = Transport.worldCanvas
	if canvas == nil or WorldMapFrame == nil or WorldMapFrame:GetMapID() ~= Transport.worldMapID then return end
	local now = GetTime()
	local pins = Transport.worldPins
	for i = 1, shown do
		local pin = pins[i]
		if pin ~= nil and pin:IsShown() and pin.animMoving == true then
			local dt = now - pin.animT0
			if dt > 0 then
				if dt > pin.animMaxDt then dt = pin.animMaxDt end
				local px = pin.animX0 + pin.animVX * dt
				local py = pin.animY0 + pin.animVY * dt
				pin.lastX, pin.lastY = px, py
				if pin.basePoint ~= nil then pin.baseX, pin.baseY = px, py end
				if pin.animVRot ~= 0 then Transport.ApplyPinRotation(pin, pin.animRot0 + pin.animVRot * dt) end
				local factor = pin.rescaleFactor or 1
				pin:SetPoint("CENTER", canvas, "TOPLEFT", px / factor, py / factor)
			end
		end
	end
end

function Transport.GetWorldPinSize(route, baseSize, projections, instance, w, h, use3D)
	if route.kind == "tram" then return baseSize end
	local size = baseSize * (use3D and Transport.world3DVesselScale or Transport.worldVesselScale)
	if not use3D then return size end
	local iconKey = route.icon or Transport.icons[route.kind] or Transport.icons.ship
	local yards = Transport.worldYards[iconKey]
	if yards ~= nil and projections ~= nil then
		for _, p in ipairs(projections) do
			if p.rect.continentID == instance and p.rect[2].y ~= nil and p.rect[2].y ~= 0 then
				local pxPerYard = math.abs(w * p.sx / p.rect[2].y)
				local realSize = yards * pxPerYard
				if realSize > size then size = realSize end
				break
			end
		end
	end

	return size
end

function Transport.UpdateWorld()
	local shown = 0
	local movingCount = 0
	local minRem = nil
	local canvas = WorldMapFrame ~= nil and WorldMapFrame:IsShown() and Transport.GetCanvas() or nil
	local scale = canvas ~= nil and canvas:GetScale() or nil
	local mapID = canvas ~= nil and WorldMapFrame:GetMapID() or nil
	local projections = scale ~= nil and scale > 0 and Transport.Enabled(true) and MapUtils.GetMapRect ~= nil and Transport.GetProjections(mapID) or nil
	if projections ~= nil then
		local w, h = canvas:GetWidth(), canvas:GetHeight()
		if w ~= nil and h ~= nil and w > 0 and h > 0 then
			local baseSize = Transport.iconSize / scale * MapUtils:GetPinSizeFactor("VESSELWORLDMAPPINS")
			local use3D = Transport.Is3DModeActive()
			local viewX, viewY, halfU, halfV = Transport.GetViewport(canvas, w, h)
			local routes = Transport.GetRoutes()
			local store = Transport.GetStore()
			local now = Transport.Now()
			local level = canvas:GetFrameLevel() + 2100
			local _, physicalHeight = GetPhysicalScreenSize()
			for id, route in pairs(routes) do
				local instance, wx, wy, angle, zoning, rem = Transport.GetWorldMapPosition(id, routes, store, now)
				local mx, my = nil, nil
				if instance ~= nil then mx, my = Transport.Project(projections, instance, wx, wy) end
				if mx ~= nil and viewX ~= nil and (math.abs(mx - viewX) > halfU or math.abs(my - viewY) > halfV) then mx = nil end
				if mx ~= nil then
					shown = shown + 1
					local pin = Transport.AcquirePin(Transport.worldPins, shown, canvas)
					local px, py = w * mx, -h * my
					local size = Transport.GetWorldPinSize(route, baseSize, projections, instance, w, h, use3D)
					local needsScale = not pin:IsShown() or pin.canvasScale ~= scale or pin.canvasMapID ~= mapID or pin.rescaleFactor ~= 1
					if needsScale and MapUtils.SetCanvasPinScale ~= nil then MapUtils:SetCanvasPinScale(pin, scale) end
					Transport.ShowPin(pin, id, route, size, angle, zoning, physicalHeight, true, true)
					if pin:GetFrameLevel() ~= level then pin:SetFrameLevel(level) end
					if needsScale then pin:ClearAllPoints() end
					pin.lastX, pin.lastY = px, py
					if pin.basePoint ~= nil then pin.baseX, pin.baseY = px, py end
					pin:SetPoint("CENTER", canvas, "TOPLEFT", px, py)
					Transport.SetupPinMotion(pin, id, route, routes, store, now, projections, w, h, px, py, angle, rem)
					if pin.animMoving then movingCount = movingCount + 1 end
					if rem ~= nil and rem > 0 and (minRem == nil or rem < minRem) then minRem = rem end
				end
			end
		end
	end

	Transport.HideFrom(Transport.worldPins, shown + 1)
	Transport.worldShown = shown
	Transport.worldMoving = movingCount
	Transport.worldCanvas = canvas
	Transport.worldMapID = mapID
	Transport.worldIdle = shown == 0
	Transport.worldSlow = mapID ~= nil and MapUtils.IsPinScopeAzeroth ~= nil and MapUtils:IsPinScopeAzeroth(mapID) or false
	local baseInterval = (Transport.worldIdle or Transport.worldSlow) and Transport.idleInterval or Transport.worldInterval
	Transport.nextWorldInterval = minRem ~= nil and math.max(0.05, math.min(baseInterval, minRem)) or baseInterval
end

function Transport.GetWorldInterval()
	return Transport.nextWorldInterval or ((Transport.worldIdle or Transport.worldSlow) and Transport.idleInterval or Transport.worldInterval)
end

function Transport.GetMinimapFacing()
	if MapUtils:GetCVar("rotateMinimap") ~= "1" or GetPlayerFacing == nil then return 0 end
	local facing = GetPlayerFacing()
	if facing == nil or Transport.IsSecret(facing) then return 0 end

	return facing
end

function Transport.UpdateMinimap()
	local shown = 0
	local yards = Transport.Enabled(false) and MapUtils.GetMinimapYards ~= nil and MapUtils.GetMinimapYards() or nil
	local u1, u2, _, instance = UnitPosition("player")
	if yards ~= nil and yards > 0 and u1 ~= nil and not Transport.IsSecret(u1, u2, instance) then
		local width = Minimap:GetWidth()
		local scale = width / yards
		local radius = width / 2
		local facing = Transport.GetMinimapFacing()
		local cosF, sinF = math.cos(facing), math.sin(facing)
		local routes = Transport.GetRoutes()
		local store = Transport.GetStore()
		local now = Transport.Now()
		local level = Minimap:GetFrameLevel() + 12
		local iconSize = Transport.minimapIconSize * MapUtils:GetPinMinimapSizeFactor("VESSELWORLDMAPPINS")
		for id, route in pairs(routes) do
			local vesselInstance, wx, wy, angle, zoning = Transport.GetPosition(id, routes, store, now)
			if vesselInstance ~= nil and vesselInstance == instance then
				local dx, dy = wy - u1, wx - u2
				local sx = -(dy * cosF - dx * sinF) * scale
				local sy = (dx * cosF + dy * sinF) * scale
				if sx * sx + sy * sy <= radius * radius then
					shown = shown + 1
					local pin = Transport.AcquirePin(Transport.minimapPins, shown, Minimap)
					Transport.ShowPin(pin, id, route, iconSize, angle - facing, zoning)
					if pin:GetFrameLevel() ~= level then pin:SetFrameLevel(level) end
					pin:SetPoint("CENTER", Minimap, "CENTER", sx, sy)
				end
			end
		end
	end

	Transport.HideFrom(Transport.minimapPins, shown + 1)
	Transport.minimapIdle = shown == 0
end

function Transport.GetMinimapInterval()
	return Transport.minimapIdle and Transport.idleInterval or Transport.interval
end

function Transport.CreateUpdater(parent, callback, getInterval, onStep)
	local updater = CreateFrame("FRAME", nil, parent)
	updater.elapsed = 0
	updater:SetScript(
		"OnUpdate",
		function(self, elapsed)
			self.elapsed = self.elapsed + elapsed
			if self.elapsed < (getInterval ~= nil and getInterval() or Transport.interval) then
				if onStep ~= nil then onStep() end

				return
			end

			self.elapsed = 0
			callback()
		end
	)

	return updater
end

function Transport.CreateUpdaters()
	if WorldMapFrame ~= nil then
		MapUtils.CanvasPinLists = MapUtils.CanvasPinLists or {}
		tinsert(MapUtils.CanvasPinLists, Transport.worldPins)
		MapUtils.CanvasPinUpdaters = MapUtils.CanvasPinUpdaters or {}
		tinsert(MapUtils.CanvasPinUpdaters, Transport.UpdateWorld)
		MapUtils.UpdateWorldTransportsNow = Transport.UpdateWorld
		Transport.CreateUpdater(WorldMapFrame, MapUtils.Profile("transports UpdateWorld", Transport.UpdateWorld), Transport.GetWorldInterval, Transport.StepWorld)
		WorldMapFrame:HookScript(
			"OnShow",
			function()
				Transport.Query(false)
				Transport.UpdateWorld()
			end
		)
		WorldMapFrame:HookScript(
			"OnHide",
			function()
				Transport.worldShown = 0
				Transport.HideFrom(Transport.worldPins, 1)
			end
		)
	end

	if Minimap ~= nil then Transport.minimapUpdater = Transport.CreateUpdater(Minimap, MapUtils.Profile("transports UpdateMinimap", Transport.UpdateMinimap), Transport.GetMinimapInterval) end
end

function MapUtils:RefreshTransports()
	if Transport.oneMapProjectionCache ~= nil then wipe(Transport.oneMapProjectionCache) end
	Transport.UpdateWorld()
	Transport.UpdateMinimap()
end

function Transport.GetCurrentZone()
	local mapID = C_Map.GetBestMapForUnit("player")
	if Transport.IsSecret(mapID) then return nil end
	if mapID == 1414 or mapID == 1415 then return nil end
	if mapID == nil or mapID == 0 then mapID = select(8, GetInstanceInfo()) end

	return mapID
end

function Transport.ClearSamples()
	Transport.sampleCount = 0
end

function Transport.PushSample(now, wx, wy, instance, speed)
	local samples, count = Transport.samples, Transport.sampleCount
	local drop = 0
	while drop < count and now - samples[drop + 1].t > Transport.windowMax do
		drop = drop + 1
	end

	if drop > 0 then
		for i = 1, count - drop do
			local dst, src = samples[i], samples[i + drop]
			dst.t, dst.x, dst.y, dst.inst, dst.spd = src.t, src.x, src.y, src.inst, src.spd
		end

		count = count - drop
	end

	count = count + 1
	local slot = samples[count]
	if slot == nil then
		slot = {}
		samples[count] = slot
	end

	slot.t, slot.x, slot.y, slot.inst, slot.spd = now, wx, wy, instance, speed
	Transport.sampleCount = count
end

function Transport.SampleRoute(d, cycle)
	local c = cycle % d.rtt
	local lo, hi = 1, d.count
	while lo < hi do
		local mid = math.floor((lo + hi) * 0.5)
		if d.offset[mid] > c then
			hi = mid
		else
			lo = mid + 1
		end
	end

	if lo <= 1 or d.jump[lo] or d.zoning[lo] or d.inst[lo] ~= d.inst[lo - 1] or d.dt[lo] <= 0 then return nil end
	local dt = d.dt[lo]
	local f = math.min(1, math.max(0, (c - d.offset[lo - 1]) / dt))
	local ax, ay = d.wx[lo - 1], d.wy[lo - 1]
	local dx, dy = d.wx[lo] - ax, d.wy[lo] - ay

	return d.inst[lo], ax + dx * f, ay + dy * f, dx / dt, dy / dt, d.segSpd[lo], d.dir[lo - 1] + d.ddir[lo] * f
end

function Transport.EvaluateCandidate(route, d, phase0)
	local lim = Transport.hullLimits[route.kind] or Transport.hullLimits.ship
	local samples, n = Transport.samples, Transport.sampleCount
	local inst = samples[n].inst
	local phase = phase0
	for _ = 1, 2 do
		local num, den = 0, 0
		for k = 1, n do
			local s = samples[k]
			local pInst, px, py, vx, vy = Transport.SampleRoute(d, s.t - phase)
			if pInst ~= inst then return nil end
			num = num + (s.x - px) * vx + (s.y - py) * vy
			den = den + vx * vx + vy * vy
		end

		if den < 10 then return nil end
		local dp = -num / den
		if dp > 2.5 then
			dp = 2.5
		elseif dp < -2.5 then
			dp = -2.5
		end

		phase = phase + dp
	end

	local fores, sides = Transport.evalFore, Transport.evalSide
	local shipArc, playerAlong, excessDist, speedSamples = 0, 0, 0, 0
	local minFore, maxFore = math.huge, -math.huge
	local minSide, maxSide = math.huge, -math.huge
	local sumFore, sumSide = 0, 0
	local prevPx, prevPy, prevS = nil, nil, nil
	for k = 1, n do
		local s = samples[k]
		local pInst, px, py, vx, vy, spd, dir = Transport.SampleRoute(d, s.t - phase)
		if pInst ~= inst then return nil end
		local rx, ry = s.x - px, s.y - py
		local ux, uy
		if spd >= 4 then
			ux, uy = vx / spd, vy / spd
		else
			ux, uy = math.sin(dir), math.cos(dir)
		end

		local fore = rx * ux + ry * uy
		local side = rx * uy - ry * ux
		if math.abs(fore) > lim.maxFore or math.abs(side) > lim.maxSide then return nil end
		if fore < minFore then minFore = fore end
		if fore > maxFore then maxFore = fore end
		if side < minSide then minSide = side end
		if side > maxSide then maxSide = side end
		sumFore = sumFore + fore
		sumSide = sumSide + side
		fores[k] = fore
		sides[k] = side
		if prevS ~= nil then
			local dsx, dsy = px - prevPx, py - prevPy
			local seg = math.sqrt(dsx * dsx + dsy * dsy)
			shipArc = shipArc + seg
			if seg > 0.1 then playerAlong = playerAlong + ((s.x - prevS.x) * dsx + (s.y - prevS.y) * dsy) / seg end
			local dt = s.t - prevS.t
			if s.spd ~= nil and prevS.spd ~= nil and dt > 0 then
				local wStep = math.sqrt((s.x - prevS.x) ^ 2 + (s.y - prevS.y) ^ 2)
				excessDist = excessDist + wStep - math.max(s.spd, prevS.spd) * dt
				speedSamples = speedSamples + 1
			end
		end

		prevPx, prevPy, prevS = px, py, s
	end

	local span = samples[n].t - samples[1].t
	if span <= 0 then return nil end
	local shipAvgSpd = shipArc / span
	local playerAvgAlong = playerAlong / span
	local foreSpan = maxFore - minFore
	local sideSpan = maxSide - minSide
	if shipArc < Transport.minShipArc or shipAvgSpd < Transport.minShipSpeed then return nil end
	if foreSpan > lim.foreSpan or sideSpan > lim.sideSpan then return nil end
	if playerAvgAlong < Transport.safePlayerSpeed and (speedSamples < n - 2 or excessDist < Transport.minExcessDist) then return nil end

	local meanF, meanS = sumFore / n, sumSide / n
	local sq = 0
	for k = 1, n do
		local df, ds = fores[k] - meanF, sides[k] - meanS
		sq = sq + df * df + ds * ds
	end

	local score = math.sqrt(sq / n) + 0.35 * math.abs(meanS)

	return score, (samples[n].t - phase) % d.rtt
end

function Transport.MatchRoute(route, d)
	local last = Transport.samples[Transport.sampleCount]
	local b = d.bounds[last.inst]
	if b == nil then return nil end
	local lim = Transport.hullLimits[route.kind] or Transport.hullLimits.ship
	local lx, ly = last.x, last.y
	if lx < b[1] - lim.search or lx > b[2] + lim.search or ly < b[3] - lim.search or ly > b[4] + lim.search then return nil end
	local cands, candCount = Transport.cands, 0
	local inRun, runBestDist, runBestCycle = false, math.huge, 0
	for i = 2, d.count do
		if d.segLen[i] <= 0 or d.segSpd[i] < 6 or d.inst[i] ~= last.inst then
			if inRun then
				candCount = candCount + 1
				cands[candCount] = runBestCycle
				inRun, runBestDist = false, math.huge
			end
		else
			local ax, ay = d.wx[i - 1], d.wy[i - 1]
			local vx, vy = d.wx[i] - ax, d.wy[i] - ay
			local len2 = vx * vx + vy * vy
			local u = ((lx - ax) * vx + (ly - ay) * vy) / len2
			if u < 0 then
				u = 0
			elseif u > 1 then
				u = 1
			end

			local dist = math.sqrt((lx - (ax + vx * u)) ^ 2 + (ly - (ay + vy * u)) ^ 2)
			if dist <= lim.search then
				if not inRun or dist < runBestDist then
					inRun = true
					runBestDist = dist
					runBestCycle = d.offset[i - 1] + u * d.dt[i]
				end
			elseif inRun then
				candCount = candCount + 1
				cands[candCount] = runBestCycle
				inRun, runBestDist = false, math.huge
			end
		end
	end

	if inRun then
		candCount = candCount + 1
		cands[candCount] = runBestCycle
	end

	local bestScore, bestCycle = nil, nil
	for i = 1, candCount do
		local score, cycle = Transport.EvaluateCandidate(route, d, last.t - cands[i])
		if score ~= nil and (bestScore == nil or score < bestScore) then bestScore, bestCycle = score, cycle end
	end

	return bestScore, bestCycle
end

function Transport.GetLog()
	if type(MAUTTAB) ~= "table" or type(MAUTTAB.TRANSPORTLOG) ~= "table" or not MAUTTAB.TRANSPORTLOG.on then return nil end
	local flavor = MapUtils:GetFlavor() or "unknown"
	if type(MAUTTAB.TRANSPORTLOG[flavor]) ~= "table" then MAUTTAB.TRANSPORTLOG[flavor] = {} end

	return MAUTTAB.TRANSPORTLOG[flavor]
end

function Transport.NearestTrigger(instance, wx, wy)
	local bestID, bestIndex, bestDistance = 0, 0, math.huge
	for id, route in pairs(Transport.GetRoutes()) do
		local d = Transport.decoded[id]
		if d ~= nil then
			for _, index in ipairs(d.trig) do
				local ti, tx, ty = Transport.ToWorld(route, d, index, d.x[index], d.y[index])
				local distance = ti == instance and math.sqrt((wx - tx) ^ 2 + (wy - ty) ^ 2) or math.huge
				if distance < bestDistance then bestID, bestIndex, bestDistance = id, index, distance end
			end
		end
	end

	return bestID, bestIndex, bestDistance
end

function Transport.Record()
	local log = Transport.GetLog()
	if log == nil then return end
	local u1, u2, _, instance = UnitPosition("player")
	if u1 == nil or Transport.IsSecret(u1, u2, instance) then return end
	if UnitOnTaxi("player") then return end
	local id, index, distance = Transport.NearestTrigger(instance, u2, u1)
	if #log >= Transport.logLimit then table.remove(log, 1) end
	tinsert(log, format("%d:%.1f:%.1f:%d:%s:%d:%d:%.0f:%s", GetServerTime(), u2, u1, instance, tostring(Transport.GetCurrentZone() or 0), id, index, math.min(distance, 99999), IsSwimming() and "s" or "-"))
end

function MapUtils:ToggleTransportLog()
	if type(MAUTTAB) ~= "table" then return end
	if type(MAUTTAB.TRANSPORTLOG) ~= "table" then MAUTTAB.TRANSPORTLOG = {} end
	MAUTTAB.TRANSPORTLOG.on = not MAUTTAB.TRANSPORTLOG.on
	local log = MAUTTAB.TRANSPORTLOG[MapUtils:GetFlavor() or "unknown"]
	MapUtils:INFO(format("Transport log %s (%d entries, saved on /reload or logout)", MAUTTAB.TRANSPORTLOG.on and "ON" or "OFF", type(log) == "table" and #log or 0))
end

function MapUtils:ClearTransportLog()
	if type(MAUTTAB) ~= "table" then return end
	if type(MAUTTAB.TRANSPORTLOG) ~= "table" then MAUTTAB.TRANSPORTLOG = {} end
	local flavor = MapUtils:GetFlavor() or "unknown"
	local log = MAUTTAB.TRANSPORTLOG[flavor]
	local count = type(log) == "table" and #log or 0
	MAUTTAB.TRANSPORTLOG[flavor] = {}
	MapUtils:INFO(format("Transport log cleared (%d entries removed, log is %s)", count, MAUTTAB.TRANSPORTLOG.on and "ON" or "OFF"))
end

local function FindRouteZoneMatch(d, prevPos, instance, wx, wy)
	local bestCycle, bestErr = nil, nil
	for i = 2, d.count do
		if d.zoning[i] and d.inst[i - 1] == prevPos.inst and d.inst[i] == instance then
			local preDist = math.sqrt((prevPos.x - d.wx[i - 1]) ^ 2 + (prevPos.y - d.wy[i - 1]) ^ 2)
			local postDist = math.sqrt((wx - d.wx[i]) ^ 2 + (wy - d.wy[i]) ^ 2)
			if preDist <= Transport.zonePreRadius and postDist <= Transport.zonePostRadius then
				local err = preDist + postDist
				if bestErr == nil or err < bestErr then bestCycle, bestErr = d.offset[i], err end
			end
		end
	end

	return bestCycle, bestErr
end

function Transport.MatchZoneTransition(prevPos, now, instance, wx, wy)
	if prevPos == nil or prevPos.inst == instance or now - prevPos.t > Transport.zoneMatchMaxAge then return end
	if IsSwimming() or UnitOnTaxi("player") or (IsFlying ~= nil and IsFlying()) then return end
	local bestID, bestCycle, bestErr, secondErr = nil, nil, nil, nil
	for id in pairs(Transport.GetRoutes()) do
		local d = Transport.decoded[id]
		if d ~= nil then
			local cycle, err = FindRouteZoneMatch(d, prevPos, instance, wx, wy)
			if err ~= nil then
				if bestErr == nil or err < bestErr then
					secondErr = bestErr
					bestID, bestCycle, bestErr = id, cycle, err
				elseif secondErr == nil or err < secondErr then
					secondErr = err
				end
			end
		end
	end

	if bestID == nil or (secondErr ~= nil and secondErr < bestErr + 40) then return end
	local prev = Transport.lastTriggers[bestID]
	if prev ~= nil and now - prev.t < Transport.triggerCooldown then return end
	Transport.Observe(bestID, bestCycle)
	Transport.lastTriggers[bestID] = {
		t = now,
		score = 99
	}
end

function Transport.CheckZoneTransition()
	if Transport.IsPausedInstance() then return end
	local u1, u2, _, instance = UnitPosition("player")
	if u1 == nil or Transport.IsSecret(u1, u2, instance) then return end
	local now, wx, wy = GetTime(), u2, u1
	local prevPos = Transport.lastWorldPos
	Transport.MatchZoneTransition(prevPos, now, instance, wx, wy)
	Transport.lastWorldPos = {
		t = now,
		inst = instance,
		x = wx,
		y = wy
	}
end

function Transport.CheckTriggers()
	Transport.Record()
	local _, instanceType = GetInstanceInfo()
	if instanceType == "party" or instanceType == "raid" then
		Transport.ClearSamples()

		return
	end

	local u1, u2, _, instance = UnitPosition("player")
	if u1 == nil or Transport.IsSecret(u1, u2, instance) then
		Transport.ClearSamples()

		return
	end

	if IsSwimming() or UnitOnTaxi("player") or (IsFlying ~= nil and IsFlying()) then
		Transport.ClearSamples()

		return
	end

	local speed = GetUnitSpeed ~= nil and GetUnitSpeed("player") or nil
	if speed ~= nil and (Transport.IsSecret(speed) or type(speed) ~= "number") then speed = nil end
	local now, wx, wy = GetTime(), u2, u1
	local prevPos = Transport.lastWorldPos
	if prevPos ~= nil and prevPos.inst ~= instance then Transport.MatchZoneTransition(prevPos, now, instance, wx, wy) end
	if prevPos == nil then
		Transport.lastWorldPos = {
			t = now,
			inst = instance,
			x = wx,
			y = wy
		}
	else
		prevPos.t, prevPos.inst, prevPos.x, prevPos.y = now, instance, wx, wy
	end
	if Transport.sampleCount > 0 then
		local prev = Transport.samples[Transport.sampleCount]
		local dt = now - prev.t
		if prev.inst ~= instance or dt <= 0 or dt > Transport.maxGap then
			Transport.ClearSamples()
		else
			local step = math.sqrt((wx - prev.x) ^ 2 + (wy - prev.y) ^ 2)
			if step > Transport.maxStepSpeed * dt + 10 then Transport.ClearSamples() end
		end
	end

	Transport.PushSample(now, wx, wy, instance, speed)
	local count = Transport.sampleCount
	if count < Transport.minSamples then return end
	local first, last = Transport.samples[1], Transport.samples[count]
	if last.t - first.t < Transport.windowMin then return end
	local netDist = math.sqrt((last.x - first.x) ^ 2 + (last.y - first.y) ^ 2)
	if netDist < Transport.minNetDist then return end
	local bestID, bestScore, bestCycle, secondScore = nil, nil, nil, nil
	for id, route in pairs(Transport.GetRoutes()) do
		local d = Transport.decoded[id]
		if d ~= nil then
			local score, cycle = Transport.MatchRoute(route, d)
			if score ~= nil then
				if bestScore == nil or score < bestScore then
					secondScore = bestScore
					bestID, bestScore, bestCycle = id, score, cycle
				elseif secondScore == nil or score < secondScore then
					secondScore = score
				end
			end
		end
	end

	if bestID == nil then return end
	if secondScore ~= nil and secondScore < bestScore + Transport.ambiguityGap and secondScore < Transport.ambiguityCap then return end
	local prev = Transport.lastTriggers[bestID]
	if prev ~= nil and now - prev.t < Transport.triggerCooldown and (now - prev.t < 3 or bestScore >= prev.score * 0.5 or prev.score - bestScore < 2) then return end

	Transport.Observe(bestID, bestCycle)
	Transport.lastTriggers[bestID] = {
		t = now,
		score = bestScore
	}
end

function Transport.Observe(id, cycle)
	local route, store = Transport.GetRoutes()[id], Transport.GetStore()
	if route == nil or store == nil then return end
	local now = Transport.Now()
	store[id] = {
		p = (now - cycle) % route.rtt,
		t = now,
		s = "self",
		b = Transport.GetBuild()
	}

	Transport.QueueAnnounce(id)
end

function Transport.SyncEnabled()
	return MapUtils.Comm ~= nil and MapUtils.Comm.IsEnabled()
end

function Transport.Encode(id, allowRelay)
	local known = Transport.GetKnown(id)
	if known == nil or Transport.IsOutdated(known) then return nil end
	if known.s ~= "self" and not allowRelay then return nil end

	return format("%d,%d,%d", id, math.floor(known.p * 1000 + 0.5), math.floor(known.t))
end

function Transport.SendData(ids, dist, target, allowRelay)
	if not Transport.SyncEnabled() then return end
	local parts = {}
	for _, id in ipairs(ids) do
		local encoded = Transport.Encode(id, allowRelay)
		if encoded ~= nil then tinsert(parts, encoded) end
		if #parts >= Transport.perMessage then
			MapUtils.Comm.Send("T", "!" .. Transport.GetCode() .. table.concat(parts, ";"), dist, target)
			wipe(parts)
		end
	end

	if #parts > 0 then MapUtils.Comm.Send("T", "!" .. Transport.GetCode() .. table.concat(parts, ";"), dist, target) end
end

function Transport.IsStale(known)
	return Transport.IsOutdated(known) or Transport.Now() - known.t > Transport.driftAge
end

function Transport.GetWanted()
	local missing, stale = {}, {}
	for id in pairs(Transport.GetRoutes()) do
		local known = Transport.GetKnown(id)
		if known == nil then
			tinsert(missing, id)
		elseif Transport.IsStale(known) then
			tinsert(stale, id)
		end
	end

	table.sort(missing)
	table.sort(stale)

	return missing, stale
end

function Transport.Query(force)
	if not Transport.SyncEnabled() then return end
	local now = GetTime()
	if not force and Transport.lastQuery ~= nil and now - Transport.lastQuery < Transport.queryGap then return end
	local missing, stale = Transport.GetWanted()
	if #stale > 0 and not force and Transport.lastStaleQuery ~= nil and now - Transport.lastStaleQuery < Transport.staleQueryGap then wipe(stale) end
	if #missing == 0 and #stale == 0 then return end
	Transport.lastQuery = now
	local body = table.concat(missing, ",")
	if #stale > 0 then
		Transport.lastStaleQuery = now
		body = body .. "|" .. table.concat(stale, ",")
	end

	MapUtils.Comm.Send("T", "?" .. Transport.GetCode() .. body, "ALL")
end

function Transport.QueueAnnounce(id)
	if Transport.lastAnnounce[id] ~= nil and GetTime() - Transport.lastAnnounce[id] < Transport.announceGap then return end
	Transport.announce[id] = true
	if Transport.announceTimer == nil then Transport.announceTimer = C_Timer.NewTimer(5 + math.random() * 10, Transport.FlushAnnounce) end
end

function Transport.FlushAnnounce()
	Transport.announceTimer = nil
	local ids = {}
	for id in pairs(Transport.announce) do
		tinsert(ids, id)
		Transport.lastAnnounce[id] = GetTime()
	end

	wipe(Transport.announce)
	if #ids > 0 then Transport.SendData(ids, "ALL") end
end

function Transport.FlushReply(key)
	local pending = Transport.pending[key]
	Transport.pending[key] = nil
	if pending == nil then return end
	local ids = {}
	for id in pairs(pending.ids) do
		tinsert(ids, id)
	end

	table.sort(ids)
	if #ids > 0 then Transport.SendData(ids, pending.dist, pending.target, true) end
end

function Transport.OnQuery(body, chatType)
	if not Transport.SyncEnabled() then return end
	local dist, target = MapUtils.Comm.GetReplyTarget(chatType)
	if dist == nil then return end
	local key = dist .. tostring(target or "")
	local pending = Transport.pending[key] or {
		dist = dist,
		target = target,
		ids = {}
	}

	local priority = 3
	local count = 0
	local missingText, staleText = body:match("^([^|]*)|?(.*)$")
	for _, part in ipairs({{missingText or "", false}, {staleText or "", true}}) do
		for idText in part[1]:gmatch("%d+") do
			local id = tonumber(idText)
			local known = id ~= nil and Transport.GetKnown(id) or nil
			count = count + 1
			if count > 32 then break end
			if known ~= nil and not Transport.IsOutdated(known) then
				local isFresh = not Transport.IsStale(known)
				local isSelf = known.s == "self"
				if isFresh or (not part[2] and isSelf) then
					pending.ids[id] = true
					local p = (isSelf and isFresh) and 1 or (isFresh and 2 or 3)
					if p < priority then priority = p end
				end
			end
		end
	end

	if next(pending.ids) == nil then return end
	Transport.pending[key] = pending
	if pending.timer == nil then
		local baseDelay = priority == 1 and 0.5 or (priority == 2 and 2.5 or 5.0)
		local spread = priority == 1 and 1.5 or (priority == 2 and 3.0 or 4.0)
		pending.timer = C_Timer.NewTimer(baseDelay + math.random() * spread, function() Transport.FlushReply(key) end)
	end
end

function Transport.Suppress(id, t)
	local known = Transport.GetKnown(id)
	if known ~= nil and t + 1 < known.t then return end
	for _, pending in pairs(Transport.pending) do
		pending.ids[id] = nil
	end

	Transport.announce[id] = nil
end

function Transport.AllowSender(sender)
	local now = GetTime()
	local entry = Transport.received[sender]
	if entry == nil or now - entry.start > 60 then
		entry = {
			start = now,
			count = 0
		}

		Transport.received[sender] = entry
	end

	entry.count = entry.count + 1

	return entry.count <= Transport.maxPerSender
end

function Transport.OnData(body, sender)
	local store = Transport.GetStore()
	if store == nil then return end
	local now = Transport.Now()
	for part in body:gmatch("[^;]+") do
		if not Transport.AllowSender(sender) then return end
		local idText, phaseText, timeText = part:match("^(%d+),(%d+),(%d+)$")
		local id, phase, observed = tonumber(idText), tonumber(phaseText), tonumber(timeText)
		local route = id ~= nil and Transport.GetRoutes()[id] or nil
		if route ~= nil and phase ~= nil and observed ~= nil then
			phase = phase / 1000
			if phase >= 0 and phase < route.rtt and observed <= now + Transport.futureTolerance and now - observed < Transport.maxAge then
				Transport.Suppress(id, observed)
				local known = Transport.GetKnown(id)
				local ownFresh = known ~= nil and known.s == "self" and not Transport.IsOutdated(known) and observed - known.t < Transport.selfPriority
				if not ownFresh and (known == nil or observed > known.t + 1) then
					store[id] = {
						p = phase,
						t = observed,
						s = sender,
						b = Transport.GetBuild()
					}
				end
			end
		end
	end
end

function Transport.OnMessage(payload, sender, chatType)
	local kind, code, body = payload:sub(1, 1), payload:sub(2, 2), payload:sub(3)
	if code ~= Transport.GetCode() then return end
	if kind == "?" then
		Transport.OnQuery(body, chatType)
	elseif kind == "!" then
		Transport.OnData(body, sender)
	end
end

function Transport.FindPierRoutes(instance, u1, u2, kind)
	local candidates = {}
	local best = nil
	for id, route in pairs(Transport.GetRoutes()) do
		local d = Transport.decoded[id]
		if d ~= nil and route.kind == kind then
			for number, pointIndex in pairs(d.plat) do
				local pointInstance, wx, wy = Transport.ToWorld(route, d, pointIndex, d.x[pointIndex], d.y[pointIndex])
				local distance = pointInstance == instance and math.sqrt((wx - u2) ^ 2 + (wy - u1) ^ 2) or nil
				if distance ~= nil and distance < Transport.dockRadius then
					tinsert(
						candidates,
						{
							id = id,
							number = number,
							distance = distance
						}
					)

					if best == nil or distance < best then best = distance end
				end
			end
		end
	end

	local list = {}
	for _, candidate in ipairs(candidates) do
		if candidate.distance <= best + Transport.dockTolerance then tinsert(list, candidate) end
	end

	table.sort(list, function(a, b) return a.id < b.id end)

	return list
end

function Transport.FindPlatformRoutes(kind, number)
	local list = {}
	for id, route in pairs(Transport.GetRoutes()) do
		local d = Transport.decoded[id]
		if d ~= nil and route.kind == kind and d.plat[number] ~= nil then
			tinsert(
				list,
				{
					id = id,
					number = number
				}
			)
		end
	end

	table.sort(list, function(a, b) return a.id < b.id end)

	return list
end

function MapUtils:GetTransportPlatformLines(kind, number)
	return Transport.GetCandidateLines(Transport.FindPlatformRoutes(kind, number))
end

function MapUtils:GetTransportPierLines(instance, u1, u2, kind)
	if instance == nil or u1 == nil or u2 == nil then return {} end

	return Transport.GetCandidateLines(Transport.FindPierRoutes(instance, u1, u2, kind or "ship"))
end

function Transport.GetCandidateLines(candidates)
	local lines = {}
	local warnings, warned = {}, {}
	for _, candidate in ipairs(candidates) do
		local route = Transport.GetRoutes()[candidate.id]
		local vessel = MapUtils:TransName(route.vessel) or route.vessel
		local times = Transport.GetPlatformTimes(candidate.id)
		local warning = times ~= nil and Transport.GetWarning(Transport.GetKnown(candidate.id)) or nil
		if warning ~= nil and not warned[warning] then
			warned[warning] = true
			tinsert(warnings, warning)
		end
		if times == nil then
			tinsert(lines, format("|cff999999%s|r", format(MapUtils:Trans("LID_VESSELUNKNOWN"), vessel)))
		else
			for _, entry in ipairs(times) do
				if entry.number == candidate.number then tinsert(lines, Transport.GetStatusText(entry, vessel)) end
			end
		end
	end

	for _, warning in ipairs(warnings) do
		tinsert(lines, format("|cffff9933%s|r", warning))
	end

	return lines
end

function MapUtils:PrintTransports()
	local ids = {}
	for id in pairs(Transport.GetRoutes()) do
		tinsert(ids, id)
	end

	table.sort(ids)
	MapUtils:INFO(format("Transports: %d routes, flavor %s, clock %s, channel %s", #ids, tostring(MapUtils:GetFlavor()), Transport.clockOffset ~= nil and "synced" or "pending", tostring(MapUtils.Comm and MapUtils.Comm.GetChannelNumber() or "none")))
	for _, id in ipairs(ids) do
		local route = Transport.GetRoutes()[id]
		local known = Transport.GetKnown(id)
		if known == nil then
			MapUtils:INFO(format("[%d] %s: unknown", id, route.vessel))
		else
			local instance, wx, wy = Transport.GetPosition(id)
			MapUtils:INFO(format("[%d] %s: %s, %s ago, cycle %.1f/%.1f, pos %s %.0f %.0f", id, route.vessel, tostring(known.s), Transport.FormatAge(Transport.Now() - known.t), Transport.GetCycle(id) or -1, route.rtt, tostring(instance), wx or 0, wy or 0))
		end
	end
end

Transport.loader = CreateFrame("FRAME")
Transport.loader:RegisterEvent("PLAYER_LOGIN")
Transport.loader:RegisterEvent("PLAYER_ENTERING_WORLD")
Transport.loader:SetScript("OnEvent", MapUtils.ProfileEvent("transports OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		if not Transport.initialized then
			Transport.initialized = true
			Transport.Init()
		end
	elseif Transport.initialized then
		Transport.SyncInstanceState()
		Transport.CheckZoneTransition()
	end
end))
