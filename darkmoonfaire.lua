local _, MapUtils = ...
local Darkmoon = {
	pinsKey = "DARKMOONWORLDMAPPINS",
	minimapKey = "DARKMOONMINIMAPPINS",
	icon = "Interface\\Icons\\INV_Misc_Ticket_Darkmoon_01",
	buffDuration = 7200,
	cooldownOnline = 14400,
	restedResetOffline = 28800,
	saygeSpells = {23735, 23736, 23737, 23738, 23766, 23767, 23768, 23769},
	wheeSpell = 46668,
	ringColors = {
		active = {0.78, 0.35, 1},
		setup = {1, 0.78, 0.2},
		inactive = {0.55, 0.55, 0.6},
	},
	holidaySites = {
		[374] = "elwynn",
		[375] = "mulgore",
		[376] = "terokkar",
		[479] = "island",
	},
	allSites = {
		elwynn = {
			key = "elwynn",
			mapID = 1429,
			x = 0.420,
			y = 0.690,
			fallbackName = "Elwynn Forest",
		},
		mulgore = {
			key = "mulgore",
			mapID = 1412,
			x = 0.370,
			y = 0.380,
			forever = {0.377, 0.446},
			fallbackName = "Mulgore",
		},
		terokkar = {
			key = "terokkar",
			mapID = 1952,
			x = 0.345,
			y = 0.358,
			fallbackName = "Terokkar Forest",
		},
	},
	monthKeys = {
		"MONTH_JANUARY",
		"MONTH_FEBRUARY",
		"MONTH_MARCH",
		"MONTH_APRIL",
		"MONTH_MAY",
		"MONTH_JUNE",
		"MONTH_JULY",
		"MONTH_AUGUST",
		"MONTH_SEPTEMBER",
		"MONTH_OCTOBER",
		"MONTH_NOVEMBER",
		"MONTH_DECEMBER",
	},
	monthFallbacks = {
		"January",
		"February",
		"March",
		"April",
		"May",
		"June",
		"July",
		"August",
		"September",
		"October",
		"November",
		"December",
	},
	threeSiteCycle = {"elwynn", "mulgore", "terokkar"},
	twoSiteParityOffset = 0,
	threeSiteCycleOffset = 0,
	calendarOccurrences = {},
	calendarRequested = false,
	byMap = nil,
	cache = {},
	lastStateSig = nil,
	sessionAnchor = nil,
	sessionInitialized = false,
	ticker = nil,
}

MapUtils.DarkmoonFaire = Darkmoon

function Darkmoon.IsSecret(...)
	if issecretvalue == nil then return false end
	for i = 1, select("#", ...) do
		if issecretvalue(select(i, ...)) then return true end
	end

	return false
end

function Darkmoon.CanAccessTable(tbl)
	if type(tbl) ~= "table" or Darkmoon.IsSecret(tbl) then return false end
	if canaccesstable ~= nil then
		local ok, accessible = pcall(canaccesstable, tbl)
		if not ok or accessible ~= true then return false end
	elseif issecrettable ~= nil then
		local ok, secret = pcall(issecrettable, tbl)
		if not ok or secret == true then return false end
	end

	return true
end

function Darkmoon.GetFlavor()
	return MapUtils.GetFlavor ~= nil and MapUtils:GetFlavor() or "era"
end

function Darkmoon.IsIslandFlavor()
	local flavor = Darkmoon.GetFlavor()

	return flavor == "cata" or flavor == "mists"
end

function Darkmoon.HasTerokkarSite()
	local flavor = Darkmoon.GetFlavor()

	return flavor == "tbc" or flavor == "wrath"
end

function Darkmoon.GetActiveSiteKeys()
	if Darkmoon.HasTerokkarSite() then return Darkmoon.threeSiteCycle end

	return {"elwynn", "mulgore"}
end

function Darkmoon.GetSpellName(spellID)
	if spellID == nil or Darkmoon.IsSecret(spellID) then return nil end
	local name = nil
	if C_Spell ~= nil and C_Spell.GetSpellName ~= nil then
		name = C_Spell.GetSpellName(spellID)
	elseif GetSpellInfo ~= nil then
		name = GetSpellInfo(spellID)
	end
	if type(name) == "string" and not Darkmoon.IsSecret(name) and name ~= "" then return name end

	return nil
end

function Darkmoon.GetZoneName(siteKey)
	local site = Darkmoon.allSites[siteKey]
	if site == nil then return "" end
	if C_Map ~= nil and C_Map.GetMapInfo ~= nil then
		local info = C_Map.GetMapInfo(site.mapID)
		if Darkmoon.CanAccessTable(info) and not Darkmoon.IsSecret(info.name) and type(info.name) == "string" and info.name ~= "" then return info.name end
	end

	return site.fallbackName
end

function Darkmoon.GetMonthName(month)
	if type(CALENDAR_FULLDATE_MONTH_NAMES) == "table" and type(CALENDAR_FULLDATE_MONTH_NAMES[month]) == "string" and CALENDAR_FULLDATE_MONTH_NAMES[month] ~= "" then return CALENDAR_FULLDATE_MONTH_NAMES[month] end
	local key = Darkmoon.monthKeys[month]
	if key ~= nil and type(_G[key]) == "string" and _G[key] ~= "" then return _G[key] end

	return Darkmoon.monthFallbacks[month] or tostring(month)
end

function Darkmoon.MakeEpoch(year, month, day, hour, minute, second)
	return time({
		year = year,
		month = month,
		day = day,
		hour = hour or 0,
		min = minute or 0,
		sec = second or 0,
	})
end

function Darkmoon.GetNowUnix()
	if GetServerTime ~= nil then
		local st = GetServerTime()
		if not Darkmoon.IsSecret(st) and type(st) == "number" and st > 0 then return st end
	end

	return time()
end

function Darkmoon.GetServerNow()
	if C_DateAndTime ~= nil and C_DateAndTime.GetCurrentCalendarTime ~= nil then
		local ok, cal = pcall(C_DateAndTime.GetCurrentCalendarTime)
		if ok and Darkmoon.CanAccessTable(cal) and not Darkmoon.IsSecret(cal.year, cal.month, cal.monthDay) and type(cal.year) == "number" and type(cal.month) == "number" and type(cal.monthDay) == "number" and cal.year >= 1970 and cal.month >= 1 and cal.month <= 12 and cal.monthDay >= 1 then
			local sec = Darkmoon.GetNowUnix() % 60
			local hour = not Darkmoon.IsSecret(cal.hour) and type(cal.hour) == "number" and cal.hour or 0
			local minute = not Darkmoon.IsSecret(cal.minute) and type(cal.minute) == "number" and cal.minute or 0
			local tbl = {
				year = cal.year,
				month = cal.month,
				day = cal.monthDay,
				hour = hour,
				min = minute,
				sec = sec,
			}

			local epoch = Darkmoon.MakeEpoch(tbl.year, tbl.month, tbl.day, tbl.hour, tbl.min, tbl.sec)
			if type(epoch) == "number" then return tbl, epoch end
		end
	end

	local now = Darkmoon.GetNowUnix()
	local tbl = date("*t", now)

	return tbl, now
end

function Darkmoon.NormalizeYearMonth(year, month)
	while month < 1 do
		month = month + 12
		year = year - 1
	end

	while month > 12 do
		month = month - 12
		year = year + 1
	end

	return year, month
end

function Darkmoon.MonthIndex(year, month)
	return year * 12 + month
end

function Darkmoon.ReadCalendarEventTime(t, fallbackYear, fallbackMonth, fallbackDay, fallbackHour, fallbackMinute)
	if not Darkmoon.CanAccessTable(t) then return Darkmoon.MakeEpoch(fallbackYear, fallbackMonth, fallbackDay, fallbackHour, fallbackMinute, 0) end
	local y = not Darkmoon.IsSecret(t.year) and type(t.year) == "number" and t.year >= 1970 and t.year or fallbackYear
	local m = not Darkmoon.IsSecret(t.month) and type(t.month) == "number" and t.month >= 1 and t.month <= 12 and t.month or fallbackMonth
	local d = not Darkmoon.IsSecret(t.monthDay) and type(t.monthDay) == "number" and t.monthDay >= 1 and t.monthDay or fallbackDay
	local h = not Darkmoon.IsSecret(t.hour) and type(t.hour) == "number" and t.hour or fallbackHour
	local min = not Darkmoon.IsSecret(t.minute) and type(t.minute) == "number" and t.minute or fallbackMinute

	return Darkmoon.MakeEpoch(y, m, d, h, min, 0)
end

function Darkmoon.CollectCalendarDay(foundByMonth, offset, monthInfo, day)
	local okNum, numEvents = pcall(C_Calendar.GetNumDayEvents, offset, day)
	if not okNum or Darkmoon.IsSecret(numEvents) or type(numEvents) ~= "number" or numEvents <= 0 then return false end
	local found = false
	for idx = 1, numEvents do
		local okEv, ev = pcall(C_Calendar.GetDayEvent, offset, day, idx)
		local siteKey = nil
		if okEv and Darkmoon.CanAccessTable(ev) then
			local calType = ev.calendarType
			local eventID = ev.eventID
			local seqType = ev.sequenceType
			if not Darkmoon.IsSecret(calType, eventID, seqType) and calType == "HOLIDAY" and eventID ~= nil and seqType ~= "INFO" then
				siteKey = Darkmoon.holidaySites[eventID]
			end
		end
		if siteKey ~= nil then
			local startEpoch = Darkmoon.ReadCalendarEventTime(ev.startTime, monthInfo.year, monthInfo.month, day, 0, 1)
			local endEpoch = Darkmoon.ReadCalendarEventTime(ev.endTime, monthInfo.year, monthInfo.month, day, 23, 59)
			if type(startEpoch) == "number" then
				if type(endEpoch) ~= "number" or endEpoch <= startEpoch then endEpoch = startEpoch + 7 * 86400 end
				local st = date("*t", startEpoch)
				local mKey = Darkmoon.MonthIndex(st.year, st.month)
				local existing = foundByMonth[mKey]
				if existing == nil or startEpoch < existing.openStart then
					local setupStart = nil
					if siteKey ~= "island" and not Darkmoon.IsIslandFlavor() then setupStart = startEpoch - 3 * 86400 end
					foundByMonth[mKey] = {
						year = st.year,
						month = st.month,
						siteKey = siteKey,
						setupStart = setupStart,
						openStart = startEpoch,
						openEnd = endEpoch,
						displayEnd = endEpoch - 60,
						fromCalendar = true,
					}
					found = true
				elseif endEpoch > existing.openEnd then
					existing.openEnd = endEpoch
					existing.displayEnd = endEpoch - 60
				end
			end
		end
	end

	return found
end

function Darkmoon.ScanCalendar()
	if C_Calendar == nil or C_Calendar.GetNumDayEvents == nil or C_Calendar.GetDayEvent == nil or C_Calendar.GetMonthInfo == nil then return false end
	if CalendarFrame ~= nil and CalendarFrame.IsShown ~= nil then
		local shown = CalendarFrame:IsShown()
		if Darkmoon.IsSecret(shown) or shown then return false end
	end
	local foundAny = false
	local foundByMonth = {}
	for _, offset in ipairs({-1, 0, 1}) do
		local okInfo, monthInfo = pcall(C_Calendar.GetMonthInfo, offset)
		if okInfo and Darkmoon.CanAccessTable(monthInfo) and not Darkmoon.IsSecret(monthInfo.year, monthInfo.month, monthInfo.numDays) and type(monthInfo.year) == "number" and type(monthInfo.month) == "number" and type(monthInfo.numDays) == "number" and monthInfo.year >= 1970 and monthInfo.month >= 1 and monthInfo.month <= 12 and monthInfo.numDays > 0 then
			for day = 1, monthInfo.numDays do
				if Darkmoon.CollectCalendarDay(foundByMonth, offset, monthInfo, day) then foundAny = true end
			end
		end
	end

	if not foundAny then return false end
	local changed = false
	for mKey, occ in pairs(foundByMonth) do
		local prev = Darkmoon.calendarOccurrences[mKey]
		if prev == nil or prev.siteKey ~= occ.siteKey or prev.openStart ~= occ.openStart or prev.openEnd ~= occ.openEnd then
			Darkmoon.calendarOccurrences[mKey] = occ
			changed = true
		end

		if (occ.siteKey == "elwynn" or occ.siteKey == "mulgore") and not Darkmoon.HasTerokkarSite() and not Darkmoon.IsIslandFlavor() then
			local expected = (occ.month % 2 == 1) and "elwynn" or "mulgore"
			local parity = expected == occ.siteKey and 0 or 1
			if Darkmoon.twoSiteParityOffset ~= parity then
				Darkmoon.twoSiteParityOffset = parity
				changed = true
			end
		end

		if Darkmoon.HasTerokkarSite() then
			for pos, key in ipairs(Darkmoon.threeSiteCycle) do
				if key == occ.siteKey then
					local base = (occ.year * 12 + occ.month - 1) % 3
					local off = (pos - 1 - base + 3) % 3
					if Darkmoon.threeSiteCycleOffset ~= off then
						Darkmoon.threeSiteCycleOffset = off
						changed = true
					end
					break
				end
			end
		end
	end

	return changed
end

function Darkmoon.ComputeOccurrence(year, month)
	year, month = Darkmoon.NormalizeYearMonth(year, month)
	local calOcc = Darkmoon.calendarOccurrences[Darkmoon.MonthIndex(year, month)]
	if calOcc ~= nil then return calOcc end
	local noonFirst = Darkmoon.MakeEpoch(year, month, 1, 12, 0, 0)
	local wday1 = date("*t", noonFirst).wday
	if Darkmoon.IsIslandFlavor() then
		local firstSunday = 1 + ((1 - wday1 + 7) % 7)
		local openStart = Darkmoon.MakeEpoch(year, month, firstSunday, 0, 1, 0)
		local openEnd = Darkmoon.MakeEpoch(year, month, firstSunday + 7, 0, 0, 0)

		return {
			year = year,
			month = month,
			siteKey = "island",
			setupStart = nil,
			openStart = openStart,
			openEnd = openEnd,
			displayEnd = openEnd - 60,
		}
	end

	local firstFriday = 1 + ((6 - wday1 + 7) % 7)
	local setupStart = Darkmoon.MakeEpoch(year, month, firstFriday, 0, 1, 0)
	local openStart = Darkmoon.MakeEpoch(year, month, firstFriday + 3, 0, 1, 0)
	local openEnd = Darkmoon.MakeEpoch(year, month, firstFriday + 10, 0, 0, 0)
	local siteKey
	if Darkmoon.HasTerokkarSite() then
		local idx = ((year * 12 + month - 1 + Darkmoon.threeSiteCycleOffset) % 3) + 1
		siteKey = Darkmoon.threeSiteCycle[idx]
	else
		siteKey = ((month + Darkmoon.twoSiteParityOffset) % 2 == 1) and "elwynn" or "mulgore"
	end

	return {
		year = year,
		month = month,
		siteKey = siteKey,
		setupStart = setupStart,
		openStart = openStart,
		openEnd = openEnd,
		displayEnd = openEnd - 60,
	}
end

function Darkmoon.MatchesSite(occ, siteKey)
	if occ == nil then return false end

	return occ.siteKey == "island" or occ.siteKey == siteKey
end

function Darkmoon.GetStatus(siteKey, nowTable, nowEpoch)
	if nowTable == nil or nowEpoch == nil then nowTable, nowEpoch = Darkmoon.GetServerNow() end
	local currentAny = nil
	local nextAny = nil
	local nextHere = nil
	local nextOther = nil
	for offset = -1, 4 do
		local occ = Darkmoon.ComputeOccurrence(nowTable.year, nowTable.month + offset)
		local startBound = occ.setupStart or occ.openStart
		if currentAny == nil and nowEpoch >= startBound and nowEpoch < occ.openEnd then currentAny = occ end
		if occ.openEnd > nowEpoch then
			if nextAny == nil then nextAny = occ end
			if Darkmoon.MatchesSite(occ, siteKey) then
				if nextHere == nil then nextHere = occ end
			elseif nextOther == nil then
				nextOther = occ
			end
		end
	end

	local state = "inactive"
	if nextHere ~= nil then
		if nowEpoch >= nextHere.openStart and nowEpoch < nextHere.openEnd then
			state = "active"
		elseif nextHere.setupStart ~= nil and nowEpoch >= nextHere.setupStart and nowEpoch < nextHere.openStart then
			state = "setup"
		end
	end

	return {
		state = state,
		currentAny = currentAny,
		nextAny = nextAny,
		nextHere = nextHere,
		nextOther = nextOther,
		nowTable = nowTable,
		nowEpoch = nowEpoch,
	}
end

function Darkmoon.FormatDate(epoch, refYear)
	local d = date("*t", epoch)
	local monthName = Darkmoon.GetMonthName(d.month)
	if refYear ~= nil and d.year ~= refYear then return format("%d %s %d", d.day, monthName, d.year) end

	return format("%d %s", d.day, monthName)
end

function Darkmoon.FormatDateRange(startEpoch, endEpoch, refYear)
	local s = date("*t", startEpoch)
	local e = date("*t", endEpoch)
	if s.year ~= e.year then return format("%s - %s", Darkmoon.FormatDate(startEpoch, 0), Darkmoon.FormatDate(endEpoch, 0)) end
	if refYear ~= nil and e.year ~= refYear then return format("%s - %s", Darkmoon.FormatDate(startEpoch, s.year), Darkmoon.FormatDate(endEpoch, 0)) end

	return format("%s - %s", Darkmoon.FormatDate(startEpoch, s.year), Darkmoon.FormatDate(endEpoch, e.year))
end

function Darkmoon.FormatDuration(seconds)
	seconds = math.max(0, math.floor(seconds or 0))
	if SecondsToTime ~= nil then
		local noSeconds = seconds >= 3600
		local formatted = SecondsToTime(seconds, noSeconds, false, 2)
		if type(formatted) == "string" and formatted ~= "" then return formatted end
	end

	if seconds >= 86400 then
		local days = math.floor(seconds / 86400)
		local hours = math.floor((seconds % 86400) / 3600)

		return format("%dd %dh", days, hours)
	end

	if seconds >= 3600 then
		local hours = math.floor(seconds / 3600)
		local mins = math.floor((seconds % 3600) / 60)

		return format("%dh %dm", hours, mins)
	end

	if seconds >= 60 then
		local mins = math.floor(seconds / 60)
		local secs = seconds % 60

		return format("%dm %ds", mins, secs)
	end

	return format("%ds", seconds)
end

function Darkmoon.GetStore()
	if type(MAUTTABPC) ~= "table" then MAUTTABPC = {} end
	if type(MAUTTABPC.DARKMOON) ~= "table" then MAUTTABPC.DARKMOON = {} end

	return MAUTTABPC.DARKMOON
end

function Darkmoon.GetActivePlayerBuff()
	local nowGT = GetTime()
	local function ReadSpell(spellID)
		if C_UnitAuras ~= nil and C_UnitAuras.GetPlayerAuraBySpellID ~= nil then
			local aura = C_UnitAuras.GetPlayerAuraBySpellID(spellID)
			if Darkmoon.CanAccessTable(aura) and not Darkmoon.IsSecret(aura.spellId, aura.name, aura.duration, aura.expirationTime) then
				local exp = type(aura.expirationTime) == "number" and aura.expirationTime or 0
				local dur = type(aura.duration) == "number" and aura.duration or 0
				local rem = exp > 0 and math.max(0, exp - nowGT) or 0

				return aura.spellId or spellID, aura.name, dur, rem
			end
		end

		return nil
	end

	if C_UnitAuras ~= nil and C_UnitAuras.GetPlayerAuraBySpellID ~= nil then
		for _, spellID in ipairs(Darkmoon.saygeSpells) do
			local id, name, dur, rem = ReadSpell(spellID)
			if id ~= nil then return id, name, dur, rem, true end
		end

		if Darkmoon.IsIslandFlavor() then
			local id, name, dur, rem = ReadSpell(Darkmoon.wheeSpell)
			if id ~= nil then return id, name, dur, rem, false end
		end

		return nil
	end

	if UnitBuff == nil then return nil end
	local saygeLookup = {}
	for _, spellID in ipairs(Darkmoon.saygeSpells) do
		saygeLookup[spellID] = true
	end

	local whee = Darkmoon.IsIslandFlavor() and Darkmoon.wheeSpell or nil
	for i = 1, 40 do
		local name, _, _, _, dur, exp, _, _, _, spellID = UnitBuff("player", i)
		if name == nil then break end
		if not Darkmoon.IsSecret(name, dur, exp, spellID) and spellID ~= nil and (saygeLookup[spellID] or (whee ~= nil and spellID == whee)) then
			local rem = type(exp) == "number" and exp > 0 and math.max(0, exp - nowGT) or 0

			return spellID, name, type(dur) == "number" and dur or 0, rem, saygeLookup[spellID] == true
		end
	end

	return nil
end

function Darkmoon.FlushOnlineTime()
	local store = Darkmoon.GetStore()
	local nowGT = GetTime()
	local nowUnix = Darkmoon.GetNowUnix()
	if not Darkmoon.sessionInitialized then
		Darkmoon.sessionInitialized = true
		if type(store.cdRemaining) == "number" and store.cdRemaining > 0 and store.wasResting == true and type(store.lastOnlineAt) == "number" then
			local offline = nowUnix - store.lastOnlineAt
			if offline >= Darkmoon.restedResetOffline then store.cdRemaining = 0 end
		end
		Darkmoon.sessionAnchor = nowGT
	elseif Darkmoon.sessionAnchor ~= nil then
		local delta = nowGT - Darkmoon.sessionAnchor
		if delta > 0 and type(store.cdRemaining) == "number" and store.cdRemaining > 0 then
			store.cdRemaining = math.max(0, store.cdRemaining - delta)
		end
		Darkmoon.sessionAnchor = nowGT
	else
		Darkmoon.sessionAnchor = nowGT
	end

	store.lastOnlineAt = nowUnix
	if IsResting ~= nil then
		local resting = IsResting()
		if not Darkmoon.IsSecret(resting) then store.wasResting = resting == true end
	end

	return store
end

function Darkmoon.ScanPlayerBuff()
	local store = Darkmoon.FlushOnlineTime()
	local spellID, name, dur, rem, isSayge = Darkmoon.GetActivePlayerBuff()
	if spellID ~= nil and isSayge then
		local buffDur = (type(dur) == "number" and dur > 0) and dur or Darkmoon.buffDuration
		local elapsed = math.max(0, buffDur - rem)
		local prevRem = type(store.lastBuffRem) == "number" and store.lastBuffRem or nil
		local isFresh = prevRem == nil or rem > prevRem + 60
		if isFresh and rem >= buffDur - 120 then
			store.cdRemaining = math.max(0, Darkmoon.cooldownOnline - elapsed)
		end

		store.lastBuffSpellID = spellID
		store.lastBuffName = name
		store.lastBuffRem = rem
	else
		store.lastBuffRem = 0
	end

	return spellID, name, dur, rem, isSayge, store
end

function Darkmoon.GetCooldownRemaining()
	local store = Darkmoon.FlushOnlineTime()
	local cd = type(store.cdRemaining) == "number" and store.cdRemaining or 0
	if cd < 0 then cd = 0 end

	return cd
end

function Darkmoon.BuildIndex()
	if Darkmoon.byMap ~= nil then return Darkmoon.byMap end
	local isForever = Darkmoon.GetFlavor() == "forever" or (MapUtils.IsForever ~= nil and MapUtils:IsForever())
	local byMap = {}
	for _, key in ipairs(Darkmoon.GetActiveSiteKeys()) do
		local site = Darkmoon.allSites[key]
		if site ~= nil then
			local px, py = site.x, site.y
			if isForever and site.forever ~= nil then px, py = site.forever[1], site.forever[2] end
			byMap[site.mapID] = {
				key = site.key,
				mapID = site.mapID,
				x = px,
				y = py,
				fallbackName = site.fallbackName,
			}
		end
	end

	Darkmoon.byMap = byMap

	return byMap
end

function Darkmoon.GetStateSignature()
	local nowTable, nowEpoch = Darkmoon.GetServerNow()
	local parts = {}
	for _, key in ipairs(Darkmoon.GetActiveSiteKeys()) do
		local st = Darkmoon.GetStatus(key, nowTable, nowEpoch)
		tinsert(parts, key .. ":" .. st.state)
	end

	return table.concat(parts, "|")
end

function MapUtils:DarkmoonFairePinsEnabled(minimap)
	if minimap then return (MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("DARKMOONFAIRE")) and MapUtils:GetConfig(Darkmoon.minimapKey, true) == true end

	return MapUtils:IsPinShownOnMap(Darkmoon.pinsKey, true)
end

function MapUtils:GetDarkmoonFairePins(mapID)
	if mapID == nil then return nil end
	local site = Darkmoon.BuildIndex()[mapID]
	if site == nil then return nil end
	local cached = Darkmoon.cache[mapID]
	if cached ~= nil then return cached end
	local status = Darkmoon.GetStatus(site.key)
	local label = MapUtils:Trans("LID_DARKMOONFAIRE")
	local list = {
		{
			kind = "darkmoonfaire",
			siteKey = site.key,
			x = site.x,
			y = site.y,
			sourceMapID = site.mapID,
			source = site,
			icon = Darkmoon.icon,
			ringColor = Darkmoon.ringColors[status.state] or Darkmoon.ringColors.inactive,
			state = status.state,
			name = label,
		},
	}
	Darkmoon.cache[mapID] = list

	return list
end

function MapUtils:AddDarkmoonFaireTooltip(entry, mapID)
	local siteKey = entry.siteKey
	local status = Darkmoon.GetStatus(siteKey)
	local nowTable, nowEpoch = status.nowTable, status.nowEpoch
	local island = Darkmoon.IsIslandFlavor()
	GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONFAIRE"), 1, 1, 1)
	if island then GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONPORTAL"), 0.6, 0.6, 0.6) end
	local zoneName = Darkmoon.GetZoneName(siteKey)
	if zoneName ~= "" then GameTooltip:AddLine(zoneName, 1, 0.82, 0) end

	if status.state == "active" and status.nextHere ~= nil then
		GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONACTIVE"), 0.25, 1, 0.25)
		GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONDATES", nil, Darkmoon.FormatDateRange(status.nextHere.openStart, status.nextHere.displayEnd, nowTable.year)), 1, 1, 1)
		GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONENDSIN", nil, Darkmoon.FormatDuration(status.nextHere.openEnd - nowEpoch)), 1, 0.82, 0)
		if not island and status.nextOther ~= nil then
			local otherName = Darkmoon.GetZoneName(status.nextOther.siteKey)
			GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONNEXTOTHER", nil, otherName, Darkmoon.FormatDateRange(status.nextOther.openStart, status.nextOther.displayEnd, nowTable.year)), 0.7, 0.7, 0.7)
		end
	elseif status.state == "setup" and status.nextHere ~= nil then
		GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONSETUP"), 1, 0.82, 0)
		GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONOPENSIN", nil, Darkmoon.FormatDuration(status.nextHere.openStart - nowEpoch)), 1, 0.82, 0)
		GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONDATES", nil, Darkmoon.FormatDateRange(status.nextHere.openStart, status.nextHere.displayEnd, nowTable.year)), 1, 1, 1)
		if not island and status.nextOther ~= nil then
			local otherName = Darkmoon.GetZoneName(status.nextOther.siteKey)
			GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONNEXTOTHER", nil, otherName, Darkmoon.FormatDateRange(status.nextOther.openStart, status.nextOther.displayEnd, nowTable.year)), 0.7, 0.7, 0.7)
		end
	else
		GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONINACTIVE"), 1, 0.4, 0.4)
		if status.currentAny ~= nil and not Darkmoon.MatchesSite(status.currentAny, siteKey) then
			local otherName = Darkmoon.GetZoneName(status.currentAny.siteKey)
			if nowEpoch >= status.currentAny.openStart then
				local endsText = MapUtils:Trans("LID_DARKMOONENDSIN", nil, Darkmoon.FormatDuration(status.currentAny.openEnd - nowEpoch))
				GameTooltip:AddLine(format("%s (%s)", MapUtils:Trans("LID_DARKMOONCURRENTLYAT", nil, otherName), endsText), 0.25, 1, 0.25)
			else
				local opensText = MapUtils:Trans("LID_DARKMOONOPENSIN", nil, Darkmoon.FormatDuration(status.currentAny.openStart - nowEpoch))
				GameTooltip:AddLine(format("%s (%s)", MapUtils:Trans("LID_DARKMOONCURRENTLYAT", nil, otherName), opensText), 1, 0.82, 0)
			end
		end

		if status.nextHere ~= nil then
			GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONNEXTHERE", nil, Darkmoon.FormatDateRange(status.nextHere.openStart, status.nextHere.displayEnd, nowTable.year)), 1, 1, 1)
			GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONSTARTSIN", nil, Darkmoon.FormatDuration(status.nextHere.openStart - nowEpoch)), 1, 0.82, 0)
			if status.nextHere.setupStart ~= nil and status.nextHere.setupStart > nowEpoch then
				GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONSETUPSTART", nil, Darkmoon.FormatDate(status.nextHere.setupStart, nowTable.year)), 0.7, 0.7, 0.7)
			end
		end

		if not island and status.currentAny == nil and status.nextOther ~= nil then
			local otherName = Darkmoon.GetZoneName(status.nextOther.siteKey)
			GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONNEXTOTHER", nil, otherName, Darkmoon.FormatDateRange(status.nextOther.openStart, status.nextOther.displayEnd, nowTable.year)), 0.7, 0.7, 0.7)
		end
	end

	local spellID, buffName, _, buffRem = Darkmoon.ScanPlayerBuff()
	local cdRem = Darkmoon.GetCooldownRemaining()
	if not island or spellID ~= nil then
		GameTooltip:AddLine(" ")
		if spellID ~= nil then
			local displayName = type(buffName) == "string" and buffName ~= "" and buffName or Darkmoon.GetSpellName(spellID) or MapUtils:Trans("LID_DARKMOONFAIRE")
			GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONBUFFACTIVE", nil, displayName, Darkmoon.FormatDuration(buffRem)), 0.25, 1, 0.25)
		end

		if not island then
			if cdRem > 0 then
				GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONBUFFCD", nil, Darkmoon.FormatDuration(cdRem)), 1, 0.65, 0.2)
				GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONBUFFRESTEDHINT"), 0.6, 0.6, 0.6)
			else
				GameTooltip:AddLine(MapUtils:Trans("LID_DARKMOONBUFFREADY"), 0.25, 1, 0.25)
			end
		end
	end
end

function MapUtils:RefreshDarkmoonFaire()
	wipe(Darkmoon.cache)
	Darkmoon.lastStateSig = Darkmoon.GetStateSignature()
	if MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end
end

function Darkmoon.CheckStateChange()
	Darkmoon.FlushOnlineTime()
	if (MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("DARKMOONFAIRE")) or (IsInInstance ~= nil and IsInInstance()) then return end
	local sig = Darkmoon.GetStateSignature()
	if Darkmoon.lastStateSig ~= sig then
		Darkmoon.lastStateSig = sig
		wipe(Darkmoon.cache)
		if MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end
	end
end

function Darkmoon.RequestCalendar()
	if Darkmoon.calendarRequested then return end
	if C_Calendar == nil or C_Calendar.OpenCalendar == nil then return end
	if CalendarFrame ~= nil and CalendarFrame.IsShown ~= nil then
		local shown = CalendarFrame:IsShown()
		if Darkmoon.IsSecret(shown) or shown then return end
	end
	Darkmoon.calendarRequested = true
	pcall(C_Calendar.OpenCalendar)
end

function Darkmoon.OnEvent(_, event, unit)
	if event == "UNIT_AURA" and (Darkmoon.IsSecret(unit) or unit ~= "player") then return end
	if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
		Darkmoon.ScanPlayerBuff()
		Darkmoon.RequestCalendar()
		local calChanged = Darkmoon.ScanCalendar()
		local sig = Darkmoon.GetStateSignature()
		if calChanged or (Darkmoon.lastStateSig ~= nil and Darkmoon.lastStateSig ~= sig) then
			MapUtils:RefreshDarkmoonFaire()
		else
			Darkmoon.lastStateSig = sig
		end
		if Darkmoon.ticker == nil and C_Timer ~= nil and C_Timer.NewTicker ~= nil then
			Darkmoon.ticker = C_Timer.NewTicker(60, Darkmoon.CheckStateChange)
		end
	elseif event == "CALENDAR_UPDATE_EVENT_LIST" then
		if Darkmoon.ScanCalendar() then MapUtils:RefreshDarkmoonFaire() end
	elseif event == "UNIT_AURA" then
		Darkmoon.ScanPlayerBuff()
	elseif event == "PLAYER_UPDATE_RESTING" or event == "PLAYER_LOGOUT" then
		Darkmoon.FlushOnlineTime()
	end
end

Darkmoon.frame = CreateFrame("Frame")
Darkmoon.frame:RegisterEvent("PLAYER_LOGIN")
Darkmoon.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
Darkmoon.frame:RegisterEvent("PLAYER_UPDATE_RESTING")
Darkmoon.frame:RegisterEvent("PLAYER_LOGOUT")
if Darkmoon.frame.RegisterUnitEvent ~= nil then
	Darkmoon.frame:RegisterUnitEvent("UNIT_AURA", "player")
else
	Darkmoon.frame:RegisterEvent("UNIT_AURA")
end
pcall(Darkmoon.frame.RegisterEvent, Darkmoon.frame, "CALENDAR_UPDATE_EVENT_LIST")
Darkmoon.frame:SetScript("OnEvent", MapUtils.ProfileEvent("darkmoonfaire OnEvent", Darkmoon.OnEvent))
MapUtils.ProfileTable("DarkmoonFaire", Darkmoon)
