local addonName, D4 = ...
local VERSION = 7
local ENABLED = false
local TAXI_PIN = Enum and Enum.SuperTrackingMapPinType and Enum.SuperTrackingMapPinType.TaxiNode or 2
local TRACK = Enum and Enum.SuperTrackingType or {}
local ARROW_SIZE = 24
local POS_MAX_AGE = 3.0
local GROUP_PREFIX = "D4InstPos"
local GROUP_LEASE = "_D4GroupShare"
local TEX_POINTER = "Interface\\AddOns\\" .. addonName .. "\\shared\\InstanceMap\\player_pointer.blp"
local KF = {
	["noise"] = 0.8,
	["accel"] = 6,
	["climb"] = 1.2,
	["creep"] = 0.05,
	["gate"] = 16,
	["fresh"] = 2.5,
	["vmax"] = 14,
	["vcap"] = 40,
	["runSpeed"] = 7,
	["answerWait"] = 0.6,
	["settleMin"] = 0.08,
	["settleMax"] = 0.4,
	["settleInit"] = 0.2,
	["hopFast"] = 0.03,
	["hopIdle"] = 0.12,
	["rotation"] = 6,
	["bootMin"] = 5,
	["bootAge"] = 2.5,
	["bootRes"] = 6,
	["confirmAfter"] = 3,
	["confirmStd"] = 4,
	["dropStd"] = 30,
	["loseAfter"] = 4,
	["refuseAfter"] = 2,
	["silentAfter"] = 8,
	["napAfter"] = 1.5,
	["napPing"] = 1.0,
	["napRotate"] = 3,
	["doubt"] = 2,
	["tickActive"] = 0.02,
	["tickNap"] = 0.25,
	["arrowDelay"] = 0.5,
	["headingSpeed"] = 1.2,
	["headingMaxAge"] = 2.5,
	["extrapolate"] = 0.25,
}
local reg = _G["D4_InstancePos"]
if reg == nil then
	reg = {
		["version"] = 0,
		["data"] = nil,
		["leases"] = {},
		["driver"] = nil,
		["motionFrame"] = nil,
		["groupFrame"] = nil,
		["groupTicker"] = nil,
	}
	_G["D4_InstancePos"] = reg
end
if reg.pos == nil then
	reg.pos = {
		["active"] = false,
		["instID"] = nil,
		["phase"] = 0,
		["moving"] = false,
		["moveStart"] = 0,
		["motionSince"] = 0,
		["blockedUntil"] = 0,
		["stopAt"] = 0,
		["elapsed"] = 0,
		["fix"] = {
			["valid"] = false,
			["confirmed"] = false,
			["x"] = 0,
			["y"] = 0,
			["z"] = 0,
			["zMed"] = 0,
			["vx"] = 0,
			["vy"] = 0,
			["heading"] = nil,
			["headingTime"] = 0,
			["time"] = 0,
			["residual"] = 999,
			["count"] = 0,
		},
	}
end
local POS = reg.pos
if reg.group == nil then
	reg.group = {
		["peers"] = {},
		["roster"] = {},
		["rosterDirty"] = true,
		["watchUntil"] = 0,
		["lastWatchSent"] = 0,
		["lastWatchInst"] = nil,
		["lastSendTime"] = 0,
		["lastSendInst"] = nil,
		["lastSendX"] = nil,
		["lastSendY"] = nil,
		["lastSendZ"] = nil,
		["lastSendFacing"] = nil,
		["lastSendMoving"] = nil,
		["forceSend"] = false,
		["sendBackoff"] = 0,
		["shareEnabled"] = true,
		["elapsed"] = 0,
	}
end
local GROUP = reg.group
if reg.kf == nil then
	reg.kf = {
		["s"] = {0, 0, 0, 0, 0},
		["P"] = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0},
		["on"] = false,
		["t"] = 0,
		["seen"] = 0,
		["ok"] = 0,
		["confirmed"] = false,
		["rejects"] = 0,
		["silent"] = 0,
		["anchors"] = {},
		["cur"] = 0,
		["prev"] = nil,
		["hopAt"] = 0,
		["nextHop"] = 0,
		["waiting"] = false,
		["before"] = nil,
		["boot"] = {},
		["refused"] = {},
		["refusedInst"] = nil,
		["used"] = {},
		["last"] = {},
		["still"] = 0,
		["napNext"] = 0,
		["saved"] = nil,
		["lastError"] = nil,
	}
end
local ST = reg.kf
local core = {
	["aug"] = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0},
	["m9"] = {0, 0, 0, 0, 0, 0, 0, 0, 0},
	["b3"] = {0, 0, 0},
	["inv9"] = {0, 0, 0, 0, 0, 0, 0, 0, 0},
	["J9"] = {0, 0, 0, 0, 0, 0, 0, 0, 0},
	["ph"] = {0, 0, 0, 0, 0},
	["cand"] = {},
	["bootList"] = {},
	["ids"] = {},
	["idsFor"] = nil,
	["markerAlpha"] = {
		["Occluded"] = 0.6,
		["InRange"] = 1.0,
	},
}
local impl = {}

local function IsSecret(v)
	return issecretvalue ~= nil and issecretvalue(v) == true
end

local function GetPlayerMovingKnown()
	if GetUnitSpeed == nil then return nil end
	local s = GetUnitSpeed("player")
	if IsSecret(s) or type(s) ~= "number" then return nil end
	return s > 0
end

local function GetCurrentInstanceID()
	if IsInInstance == nil or GetInstanceInfo == nil then return nil end
	local inInst = IsInInstance()
	if not inInst then return nil end
	local instID = select(8, GetInstanceInfo())
	if IsSecret(instID) or type(instID) ~= "number" or instID <= 0 then return nil end
	return instID
end

local function ExtractArtKey(artKey)
	if artKey == nil then return nil end
	local s = tostring(artKey)
	if strfind(s, "[\\/]") ~= nil then
		s = strmatch(s, "([^\\/]+)$") or s
	end
	s = gsub(s, "%.[^%.]+$", "")
	return s
end

function core.Solve3(m, b)
	local g = core.aug
	for r = 0, 2 do
		g[r * 4 + 1] = m[r * 3 + 1]
		g[r * 4 + 2] = m[r * 3 + 2]
		g[r * 4 + 3] = m[r * 3 + 3]
		g[r * 4 + 4] = b[r + 1]
	end
	for c = 1, 3 do
		local pivRow, pivAbs = c, math.abs(g[(c - 1) * 4 + c])
		for r = c + 1, 3 do
			local v = math.abs(g[(r - 1) * 4 + c])
			if v > pivAbs then
				pivRow = r
				pivAbs = v
			end
		end
		if pivAbs < 1e-12 then return nil end
		if pivRow ~= c then
			for k = 1, 4 do
				local i, j = (c - 1) * 4 + k, (pivRow - 1) * 4 + k
				g[i], g[j] = g[j], g[i]
			end
		end
		local piv = g[(c - 1) * 4 + c]
		for r = 1, 3 do
			if r ~= c then
				local f = g[(r - 1) * 4 + c] / piv
				if f ~= 0 then
					for k = c, 4 do
						g[(r - 1) * 4 + k] = g[(r - 1) * 4 + k] - f * g[(c - 1) * 4 + k]
					end
				end
			end
		end
	end
	local x, y, z = g[4] / g[1], g[8] / g[6], g[12] / g[11]
	if x ~= x or y ~= y or z ~= z then return nil end
	return x, y, z
end

function core.Invert3(m, out)
	local b = core.b3
	for col = 1, 3 do
		b[1], b[2], b[3] = 0, 0, 0
		b[col] = 1
		local x, y, z = core.Solve3(m, b)
		if x == nil then return false end
		out[col] = x
		out[3 + col] = y
		out[6 + col] = z
	end
	return true
end

function core.Span(x, y, z, a)
	local dx, dy, dz = x - a.x, y - a.y, z - a.z
	return math.sqrt(dx * dx + dy * dy + dz * dz), dx, dy, dz
end

function core.Normal(list, n, x, y, z)
	local m, b = core.m9, core.b3
	for i = 1, 9 do m[i] = 0 end
	b[1], b[2], b[3] = 0, 0, 0
	local cost = 0
	for i = 1, n do
		local r = list[i]
		local len, dx, dy, dz = core.Span(x, y, z, r.a)
		if len > 1e-6 then
			local jx, jy, jz = dx / len, dy / len, dz / len
			local e = len - r.d
			cost = cost + e * e
			m[1] = m[1] + jx * jx
			m[2] = m[2] + jx * jy
			m[3] = m[3] + jx * jz
			m[5] = m[5] + jy * jy
			m[6] = m[6] + jy * jz
			m[9] = m[9] + jz * jz
			b[1] = b[1] - jx * e
			b[2] = b[2] - jy * e
			b[3] = b[3] - jz * e
		end
	end
	m[4], m[7], m[8] = m[2], m[3], m[6]
	return cost
end

function core.Cost(list, n, x, y, z)
	local cost = 0
	for i = 1, n do
		local e = core.Span(x, y, z, list[i].a) - list[i].d
		cost = cost + e * e
	end
	return cost
end

function core.Fit(list, n, x, y, z)
	local lambda = 1e-3
	local m, b = core.m9, core.b3
	local cost = core.Normal(list, n, x, y, z)
	for _ = 1, 40 do
		local d1, d5, d9 = m[1], m[5], m[9]
		local g1, g2, g3 = b[1], b[2], b[3]
		local tr = (d1 + d5 + d9) / 3
		local moved = false
		for _ = 1, 10 do
			m[1], m[5], m[9] = d1 + lambda * tr, d5 + lambda * tr, d9 + lambda * tr
			b[1], b[2], b[3] = g1, g2, g3
			local sx, sy, sz = core.Solve3(m, b)
			if sx == nil then return nil end
			local nx, ny, nz = x + sx, y + sy, z + sz
			local nc = core.Cost(list, n, nx, ny, nz)
			if nc < cost then
				x, y, z = nx, ny, nz
				lambda = math.max(lambda * 0.2, 1e-7)
				moved = sx * sx + sy * sy + sz * sz > 1e-6
				break
			end
			lambda = lambda * 8
			if lambda > 1e8 then break end
		end
		if not moved then break end
		cost = core.Normal(list, n, x, y, z)
	end
	return x, y, z, math.sqrt(core.Cost(list, n, x, y, z) / n)
end

function core.FactionBit()
	if UnitFactionGroup == nil then return 3 end
	local f = UnitFactionGroup("player")
	if f == "Alliance" then return 1 end
	if f == "Horde" then return 2 end
	return 3
end

function core.Center(instID)
	local last = ST.last[instID]
	if last ~= nil then return last[1], last[2], last[3] end
	local sx, sy, n = 0, 0, 0
	local sources = {reg.calib ~= nil and reg.calib.art or nil, reg.data ~= nil and reg.data.art or nil}
	for i = 1, 2 do
		local art = sources[i]
		if art ~= nil then
			for _, b in pairs(art) do
				if type(b) == "table" and b[1] == instID and type(b[5]) == "number" then
					sx = sx + (b[2] + b[3]) * 0.5
					sy = sy + (b[4] + b[5]) * 0.5
					n = n + 1
				end
			end
		end
	end
	if n == 0 then return 0, 0, 0 end
	return sx / n, sy / n, 0
end

function core.Choose(px, py, pz)
	local list = {}
	ST.anchors = list
	ST.cur = 0
	local nodes = reg.data ~= nil and reg.data.nodes or nil
	if nodes == nil then return end
	local ids = core.ids
	if core.idsFor ~= nodes then
		wipe(ids)
		for id in pairs(nodes) do ids[#ids + 1] = id end
		table.sort(ids)
		core.idsFor = nodes
	end
	local own = core.FactionBit()
	local cand, n = core.cand, 0
	for pass = 1, 2 do
		if pass == 1 or n < KF.rotation then
			for i = 1, #ids do
				local id = ids[i]
				local node = nodes[id]
				local nf = node[4] or 3
				local mine = nf == 3 or nf == own
				if not ST.refused[id] and (pass == 1) == mine then
					local dx, dy, dz = px - node[1], py - node[2], pz - node[3]
					local len = math.sqrt(dx * dx + dy * dy + dz * dz)
					if len > 1 then
						n = n + 1
						local c = cand[n]
						if c == nil then
							c = {}
							cand[n] = c
						end
						c.id, c.x, c.y, c.z = id, node[1], node[2], node[3]
						c.ux, c.uy, c.uz = dx / len, dy / len, dz / len
						c.taken = false
					end
				end
			end
		end
	end
	local J, inv = core.J9, core.inv9
	for i = 1, 9 do J[i] = 0 end
	J[1], J[5], J[9] = 0.02, 0.02, 0.02
	for _ = 1, math.min(KF.rotation, n) do
		if not core.Invert3(J, inv) then break end
		local pick, gain = nil, -1
		for i = 1, n do
			local c = cand[i]
			if not c.taken then
				local ux, uy, uz = c.ux, c.uy, c.uz
				local g = ux * (inv[1] * ux + inv[2] * uy + inv[3] * uz) + uy * (inv[4] * ux + inv[5] * uy + inv[6] * uz) + uz * (inv[7] * ux + inv[8] * uy + inv[9] * uz)
				if g > gain then
					pick = c
					gain = g
				end
			end
		end
		if pick == nil then break end
		pick.taken = true
		local ux, uy, uz = pick.ux, pick.uy, pick.uz
		J[1] = J[1] + ux * ux
		J[2] = J[2] + ux * uy
		J[3] = J[3] + ux * uz
		J[5] = J[5] + uy * uy
		J[6] = J[6] + uy * uz
		J[9] = J[9] + uz * uz
		J[4], J[7], J[8] = J[2], J[3], J[6]
		list[#list + 1] = {
			["id"] = pick.id,
			["x"] = pick.x,
			["y"] = pick.y,
			["z"] = pick.z,
			["misses"] = 0,
		}
	end
end

function core.Std()
	local P = ST.P
	return math.sqrt(math.max(0, P[1] + P[7]))
end

function core.Predict(now)
	local dt = now - ST.t
	if dt <= 0 then return end
	ST.t = now
	local s, P = ST.s, ST.P
	if POS.moving then
		s[1] = s[1] + s[4] * dt
		s[2] = s[2] + s[5] * dt
		for j = 1, 5 do
			P[j] = P[j] + dt * P[15 + j]
			P[5 + j] = P[5 + j] + dt * P[20 + j]
		end
		for i = 0, 4 do
			local r = i * 5
			P[r + 1] = P[r + 1] + dt * P[r + 4]
			P[r + 2] = P[r + 2] + dt * P[r + 5]
		end
		local q = KF.accel * KF.accel
		local q2, q3 = q * dt * dt * 0.5, q * dt * dt * dt / 3
		P[1] = P[1] + q3
		P[4] = P[4] + q2
		P[16] = P[16] + q2
		P[19] = P[19] + q * dt
		P[7] = P[7] + q3
		P[10] = P[10] + q2
		P[22] = P[22] + q2
		P[25] = P[25] + q * dt
	end
	local c = KF.creep * KF.creep * dt
	P[1] = P[1] + c
	P[7] = P[7] + c
	P[13] = P[13] + KF.climb * KF.climb * dt
end

function core.Innov(a, v)
	local s, P, ph = ST.s, ST.P, core.ph
	local r, dx, dy, dz = core.Span(s[1], s[2], s[3], a)
	if r < 1e-6 then return nil end
	local hx, hy, hz = dx / r, dy / r, dz / r
	for i = 1, 5 do
		local o = (i - 1) * 5
		ph[i] = P[o + 1] * hx + P[o + 2] * hy + P[o + 3] * hz
	end
	return v - r, hx * ph[1] + hy * ph[2] + hz * ph[3] + KF.noise * KF.noise
end

function core.Apply(e, S)
	local s, P, ph = ST.s, ST.P, core.ph
	for i = 1, 5 do
		local k = ph[i] / S
		s[i] = s[i] + k * e
		local o = (i - 1) * 5
		for j = 1, 5 do
			P[o + j] = P[o + j] - k * ph[j]
		end
	end
	if not POS.moving then
		s[4], s[5] = 0, 0
		return
	end
	local speed = math.sqrt(s[4] * s[4] + s[5] * s[5])
	if speed > KF.vcap then
		s[4] = s[4] * KF.vcap / speed
		s[5] = s[5] * KF.vcap / speed
	end
end

function core.StillVelocity()
	local s, P = ST.s, ST.P
	s[4], s[5] = 0, 0
	for k = 1, 5 do
		P[(k - 1) * 5 + 4] = 0
		P[(k - 1) * 5 + 5] = 0
		P[15 + k] = 0
		P[20 + k] = 0
	end
end

function core.Publish(now)
	local f, s = POS.fix, ST.s
	f.valid = ST.on
	f.confirmed = ST.on and ST.confirmed
	f.x, f.y, f.z, f.zMed = s[1], s[2], s[3], s[3]
	f.vx, f.vy = s[4], s[5]
	f.time = ST.seen
	f.residual = core.Std()
	f.count = ST.ok
	if POS.moving and math.sqrt(s[4] * s[4] + s[5] * s[5]) >= KF.headingSpeed then
		f.heading = math.atan2(s[5], s[4])
		f.headingTime = now
	end
	if ST.confirmed and POS.instID ~= nil then
		local last = ST.last[POS.instID]
		if last == nil then
			last = {}
			ST.last[POS.instID] = last
		end
		last[1], last[2], last[3] = s[1], s[2], s[3]
	end
end

function core.Restart(now)
	ST.on = false
	ST.confirmed = false
	ST.ok = 0
	ST.rejects = 0
	wipe(ST.boot)
	POS.phase = 1
	POS.fix.valid = false
	POS.fix.confirmed = false
	POS.fix.headingTime = 0
	ST.still = now
end

function core.Seed(list, n, x, y, z, rms, now)
	core.Normal(list, n, x, y, z)
	local cov = core.inv9
	if not core.Invert3(core.m9, cov) then return false end
	local s, P = ST.s, ST.P
	local sig = math.max(rms, KF.noise)
	local sig2 = sig * sig
	for i = 1, 25 do P[i] = 0 end
	for r = 1, 3 do
		for c = 1, 3 do
			P[(r - 1) * 5 + c] = cov[(r - 1) * 3 + c] * sig2
		end
	end
	s[1], s[2], s[3], s[4], s[5] = x, y, z, 0, 0
	if POS.moving then
		P[19] = KF.runSpeed * KF.runSpeed
		P[25] = KF.runSpeed * KF.runSpeed
	end
	ST.on = true
	ST.t = now
	ST.seen = now
	ST.ok = 0
	ST.rejects = 0
	ST.confirmed = false
	POS.phase = 2
	wipe(ST.boot)
	core.Choose(x, y, z)
	core.Publish(now)
	return true
end

function core.TryBoot(now)
	local list, n = core.bootList, 0
	local oldest, oldestT = nil, now
	for id, r in pairs(ST.boot) do
		if now - r.t > KF.bootAge then
			ST.boot[id] = nil
		else
			n = n + 1
			list[n] = r
			if r.t < oldestT then
				oldest = id
				oldestT = r.t
			end
		end
	end
	if n < KF.bootMin then return false end
	local cx, cy, cz = core.Center(POS.instID)
	local x, y, z, rms = core.Fit(list, n, cx, cy, cz)
	if x == nil then return false end
	while rms > KF.bootRes and n > KF.bootMin do
		local worst, worstErr = 1, -1
		for i = 1, n do
			local e = math.abs(core.Span(x, y, z, list[i].a) - list[i].d)
			if e > worstErr then
				worst = i
				worstErr = e
			end
		end
		ST.boot[list[worst].a.id] = nil
		list[worst] = list[n]
		n = n - 1
		x, y, z, rms = core.Fit(list, n, x, y, z)
		if x == nil then return false end
	end
	if rms > KF.bootRes then
		if oldest ~= nil then ST.boot[oldest] = nil end
		return false
	end
	return core.Seed(list, n, x, y, z, rms, now)
end

function core.Read()
	local ok, d = pcall(C_Navigation.GetDistance)
	if not ok or IsSecret(d) then return nil, true end
	if type(d) ~= "number" or d <= 0 then return nil, false end
	return d, false
end

function core.PinState(a)
	local st = C_SuperTrack
	if st.GetHighestPrioritySuperTrackingType ~= nil then
		local ok, top = pcall(st.GetHighestPrioritySuperTrackingType)
		if ok and top ~= nil and top ~= (TRACK.MapPin or 6) then return "outranked" end
	end
	if st.GetSuperTrackedMapPin ~= nil then
		local ok, kind, id = pcall(st.GetSuperTrackedMapPin)
		if ok and id ~= nil and (kind ~= TAXI_PIN or id ~= a.id) then return "refused" end
	end
	return "ok"
end

function core.Hop(now)
	local n = #ST.anchors
	if n == 0 then return false end
	ST.prev = ST.anchors[ST.cur]
	ST.cur = ST.cur % n + 1
	local a = ST.anchors[ST.cur]
	ST.before = core.Read()
	ST.used[a.id] = true
	ST.hopAt = now
	ST.nextHop = now + KF.hopFast
	if not pcall(C_SuperTrack.SetSuperTrackedMapPin, TAXI_PIN, a.id) then
		POS.blockedUntil = now + 2
		return false
	end
	local state = core.PinState(a)
	if state == "outranked" then
		POS.blockedUntil = now + 1.5
		return false
	elseif state == "refused" then
		core.Refuse(a, now)
		return false
	end
	ST.waiting = true
	return true
end

function core.Refuse(a, now)
	ST.refused[a.id] = true
	ST.boot[a.id] = nil
	local s = ST.s
	if ST.on then
		core.Choose(s[1], s[2], s[3])
	else
		core.Choose(core.Center(POS.instID))
	end
	if #ST.anchors < 4 then
		wipe(ST.refused)
		POS.blockedUntil = now + 3
		if ST.on then
			core.Choose(s[1], s[2], s[3])
		else
			core.Choose(core.Center(POS.instID))
		end
	end
end

function core.Settle()
	local lag = ST.lag
	if lag == nil then return KF.settleInit end
	return math.max(KF.settleMin, math.min(KF.settleMax, 2 * lag + 0.04))
end

function core.Judge(a, v, now)
	local waited = now - ST.hopAt
	if v == nil then
		if waited >= KF.answerWait then return "miss" end
		return nil
	end
	local fresh = ST.before == nil or math.abs(v - ST.before) > KF.fresh + KF.vmax * waited
	if fresh and ST.before ~= nil then
		ST.lag = ST.lag == nil and waited or ST.lag + 0.2 * (waited - ST.lag)
	end
	local settled = waited >= core.Settle()
	if not ST.on then
		if fresh or settled then return "take" end
		return nil
	end
	core.Predict(now)
	local gate = KF.gate
	local eA, sA = core.Innov(a, v)
	if eA == nil then return "miss" end
	local fitsA = eA * eA / sA <= gate
	local fitsB = false
	local b = ST.prev
	if b ~= nil and b ~= a then
		local eB, sB = core.Innov(b, v)
		fitsB = eB ~= nil and eB * eB / sB <= gate
	end
	if fitsA then
		if fresh or not fitsB or settled then return "take" end
		return nil
	end
	if fitsB and waited < KF.answerWait then return nil end
	if fresh or settled then return "skip" end
	return nil
end

function core.Take(a, v, now)
	ST.silent = 0
	a.misses = 0
	if not ST.on then
		local r = ST.boot[a.id]
		if r == nil then
			r = {}
			ST.boot[a.id] = r
		end
		r.a, r.d, r.t = a, v, now
		core.TryBoot(now)
		return
	end
	local e, S = core.Innov(a, v)
	if e == nil then return end
	if e * e / S > KF.gate then
		core.Reject(now)
		return
	end
	core.Apply(e, S)
	ST.seen = now
	ST.rejects = 0
	ST.ok = ST.ok + 1
	if not ST.confirmed and ST.ok >= KF.confirmAfter and core.Std() <= KF.confirmStd then ST.confirmed = true end
	if core.Std() > KF.dropStd then
		core.Restart(now)
		return
	end
	core.Publish(now)
end

function core.Reject(now)
	ST.rejects = ST.rejects + 1
	if ST.rejects >= KF.loseAfter then core.Restart(now) end
end

function core.Miss(a, now)
	ST.silent = ST.silent + 1
	local state = core.PinState(a)
	if state == "outranked" then
		POS.blockedUntil = now + 1.5
		return
	end
	a.misses = a.misses + 1
	if state == "refused" or a.misses >= KF.refuseAfter then core.Refuse(a, now) end
	if ST.silent >= KF.silentAfter then
		ST.silent = 0
		POS.blockedUntil = now + 2
	end
end

function core.Wake(now)
	POS.phase = 2
	ST.napCheck = false
	ST.waiting = false
	ST.nextHop = now
	ST.still = now
end

function core.Nap(now)
	if now < ST.napNext then return end
	ST.napNext = now + KF.napPing
	ST.napCount = (ST.napCount or 0) + 1
	if ST.napCount % KF.napRotate ~= 0 then
		local a = ST.anchors[ST.cur]
		if a ~= nil and core.PinState(a) == "ok" then
			local v, blocked = core.Read()
			if blocked then
				POS.blockedUntil = now + 3
				return
			end
			if v ~= nil then
				core.Predict(now)
				local e, S = core.Innov(a, v)
				if e ~= nil and e * e / S <= KF.gate then
					core.Apply(e, S)
					ST.seen = now
					core.Publish(now)
					return
				end
				core.Reject(now)
			end
		end
		if POS.phase == 3 then core.Wake(now) end
		return
	end
	ST.napCheck = true
	POS.phase = 2
	ST.waiting = false
	ST.nextHop = now
end

function core.Step(now)
	if POS.phase == 3 then
		core.Nap(now)
		return
	end
	for _ = 1, 3 do
		if ST.waiting then
			local v, blocked = core.Read()
			if blocked then
				POS.blockedUntil = now + 3
				return
			end
			local a = ST.anchors[ST.cur]
			if a == nil then
				ST.waiting = false
				return
			end
			local verdict = core.Judge(a, v, now)
			if verdict == nil then return end
			ST.waiting = false
			if verdict == "take" then
				core.Take(a, v, now)
			elseif verdict == "skip" then
				core.Reject(now)
			else
				core.Miss(a, now)
			end
			local fast = POS.moving or not ST.confirmed or ST.rejects > 0
			ST.nextHop = ST.hopAt + (fast and KF.hopFast or KF.hopIdle)
			if ST.napCheck then
				ST.napCheck = false
				if verdict ~= "take" then ST.still = now end
			end
			if ST.confirmed and not POS.moving and now - ST.still >= KF.napAfter and core.Std() <= KF.confirmStd then
				POS.phase = 3
				ST.napNext = now + KF.napPing
				return
			end
		end
		if now < ST.nextHop or now < POS.blockedUntil then return end
		if not core.Hop(now) then return end
	end
end

function core.Tick(_, elapsed)
	POS.elapsed = (POS.elapsed or 0) + elapsed
	local tick = (POS.phase == 3 and POS.stopAt == 0) and KF.tickNap or KF.tickActive
	if POS.elapsed < tick then return end
	POS.elapsed = 0
	local now = GetTime()
	if POS.stopAt > 0 then
		if now >= POS.stopAt then impl.Stop() end
		return
	end
	if now < POS.blockedUntil then return end
	local ok, err = pcall(core.Step, now)
	if not ok then
		POS.blockedUntil = now + 1.5
		ST.lastError = tostring(err)
	end
end

function core.Started(now)
	if POS.moving then return end
	if ST.on then core.Predict(now) end
	POS.moving = true
	POS.moveStart = now
	POS.motionSince = now
	if ST.on then
		local v2 = KF.runSpeed * KF.runSpeed
		ST.P[19] = math.max(ST.P[19], v2)
		ST.P[25] = math.max(ST.P[25], v2)
	end
	if POS.active and POS.phase == 3 then core.Wake(now) end
end

function core.Stopped(now)
	if not POS.moving then return end
	if ST.on then core.Predict(now) end
	POS.moving = false
	POS.moveStart = 0
	POS.motionSince = now
	ST.still = now
	if ST.on then core.StillVelocity() end
end

core.trackers = {
	{
		["kind"] = TRACK.Quest or 0,
		["get"] = function(st)
			local q = st.GetSuperTrackedQuestID()
			if q ~= nil and q ~= 0 then return q end
		end,
		["set"] = function(st, a) st.SetSuperTrackedQuestID(a) end,
	},
	{
		["kind"] = TRACK.UserWaypoint or 1,
		["get"] = function(st)
			if st.IsSuperTrackingUserWaypoint() == true then return true end
		end,
		["set"] = function(st) st.SetSuperTrackedUserWaypoint(true) end,
	},
	{
		["kind"] = TRACK.Content or 4,
		["get"] = function(st) return st.GetSuperTrackedContent() end,
		["set"] = function(st, a, b) st.SetSuperTrackedContent(a, b) end,
	},
	{
		["kind"] = TRACK.Vignette or 7,
		["get"] = function(st) return st.GetSuperTrackedVignette() end,
		["set"] = function(st, a) st.SetSuperTrackedVignette(a) end,
	},
	{
		["kind"] = TRACK.MapPin or 6,
		["get"] = function(st)
			local kind, id = st.GetSuperTrackedMapPin()
			if kind == TAXI_PIN and ST.used[id] then return nil end
			return kind, id
		end,
		["set"] = function(st, a, b) st.SetSuperTrackedMapPin(a, b) end,
	},
}

function core.Save()
	local st = C_SuperTrack
	local saved = {
		["top"] = nil,
		["items"] = {},
	}
	ST.saved = saved
	if st == nil then return end
	if st.GetHighestPrioritySuperTrackingType ~= nil then
		local ok, top = pcall(st.GetHighestPrioritySuperTrackingType)
		if ok then saved.top = top end
	end
	for i = 1, #core.trackers do
		local t = core.trackers[i]
		local ok, a, b = pcall(t.get, st)
		if ok and a ~= nil then saved.items[#saved.items + 1] = {t, a, b} end
	end
end

function core.Reapply(item)
	local st = C_SuperTrack
	local t = item[1]
	local ok, a, b = pcall(t.get, st)
	if ok and a == item[2] and b == item[3] then return end
	pcall(t.set, st, item[2], item[3])
end

function core.Restore()
	local st = C_SuperTrack
	if st == nil then return end
	if st.GetSuperTrackedMapPin ~= nil and st.ClearSuperTrackedMapPin ~= nil then
		local ok, kind, id = pcall(st.GetSuperTrackedMapPin)
		if ok and kind == TAXI_PIN and ST.used[id] then pcall(st.ClearSuperTrackedMapPin) end
	end
	local saved = ST.saved
	ST.saved = nil
	if saved == nil then return end
	local last = nil
	for i = 1, #saved.items do
		local item = saved.items[i]
		if item[1].kind == saved.top then
			last = item
		else
			core.Reapply(item)
		end
	end
	if last ~= nil then core.Reapply(last) end
end

function core.Marker(show)
	local frame = SuperTrackedFrame
	local states = Enum and Enum.NavigationState
	if type(frame) ~= "table" or frame.SetTargetAlphaForState == nil or states == nil then return end
	for name, alpha in pairs(core.markerAlpha) do
		if states[name] ~= nil then pcall(frame.SetTargetAlphaForState, frame, states[name], show and alpha or 0) end
	end
end

local function BindMotionScript(mf)
	mf:SetScript("OnEvent", function(_, event)
		local now = GetTime()
		if event == "PLAYER_STARTED_MOVING" then
			core.Started(now)
		elseif event == "PLAYER_STOPPED_MOVING" then
			core.Stopped(now)
		elseif event == "PLAYER_ENTERING_WORLD" then
			if GetCurrentInstanceID() == nil then
				wipe(reg.leases)
				GROUP.watchUntil = 0
				GROUP.lastWatchInst = nil
				GROUP.lastSendInst = nil
				wipe(GROUP.peers)
				GROUP.rosterDirty = true
				if reg.groupTicker ~= nil then reg.groupTicker:Hide() end
				impl.Stop()
			elseif POS.active and POS.phase == 3 then
				ST.napNext = now
			end
		elseif POS.active and POS.phase == 3 then
			ST.napNext = now
		end
	end)
end

local function EnsureMotionFrame()
	if reg.motionFrame == nil then
		if CreateFrame == nil then return end
		local mf = CreateFrame("Frame")
		mf:RegisterEvent("PLAYER_STARTED_MOVING")
		mf:RegisterEvent("PLAYER_STOPPED_MOVING")
		mf:RegisterEvent("PLAYER_ENTERING_WORLD")
		mf:RegisterEvent("ZONE_CHANGED_INDOORS")
		mf:RegisterEvent("ZONE_CHANGED")
		BindMotionScript(mf)
		reg.motionFrame = mf
	end
end

local function EnsureFrames()
	if reg.driver == nil then
		local drv = CreateFrame("Frame")
		drv:Hide()
		reg.driver = drv
	end
	reg.driver:SetScript("OnUpdate", core.Tick)
	EnsureMotionFrame()
end

function impl.IsAvailable()
	return ENABLED and C_SuperTrack ~= nil and C_SuperTrack.SetSuperTrackedMapPin ~= nil and C_Navigation ~= nil and C_Navigation.GetDistance ~= nil and reg.data ~= nil
end

function impl.Start(instID)
	if not impl.IsAvailable() or instID == nil then return false end
	if POS.active and POS.instID == instID then return true end
	if POS.active then impl.Stop() end
	if ST.refusedInst ~= instID then
		wipe(ST.refused)
		ST.refusedInst = instID
	end
	POS.instID = instID
	core.Choose(core.Center(instID))
	if #ST.anchors < 4 then
		POS.instID = nil
		return false
	end
	EnsureFrames()
	core.Save()
	core.Marker(false)
	local now = GetTime()
	POS.active = true
	POS.blockedUntil = 0
	POS.stopAt = 0
	POS.elapsed = 0
	local knownMoving = GetPlayerMovingKnown()
	if knownMoving ~= nil then
		POS.moving = knownMoving
		if knownMoving then
			if (POS.moveStart or 0) == 0 then POS.moveStart = now end
		else
			POS.moveStart = 0
		end
	end
	POS.motionSince = now
	core.Restart(now)
	ST.prev = nil
	ST.waiting = false
	ST.nextHop = now
	ST.silent = 0
	ST.lastError = nil
	reg.driver:Show()
	return true
end

function impl.Stop()
	POS.stopAt = 0
	if not POS.active then return end
	POS.active = false
	POS.instID = nil
	POS.phase = 0
	if reg.driver ~= nil then reg.driver:Hide() end
	ST.on = false
	ST.waiting = false
	POS.fix.valid = false
	POS.fix.confirmed = false
	POS.fix.headingTime = 0
	core.Restore()
	core.Marker(true)
end

function impl.Request(ownerKey, instID)
	if ownerKey == nil or instID == nil then return false end
	if not impl.IsAvailable() then return false end
	reg.leases[ownerKey] = instID
	POS.stopAt = 0
	return impl.Start(instID)
end

function impl.Release(ownerKey)
	if ownerKey == nil or reg.leases[ownerKey] == nil then return end
	reg.leases[ownerKey] = nil
	local nextInst = nil
	for _, id in pairs(reg.leases) do
		nextInst = id
		break
	end
	if nextInst == nil then
		if POS.active and GetCurrentInstanceID() == POS.instID then
			POS.stopAt = GetTime() + 0.2
		else
			impl.Stop()
		end
	elseif POS.instID ~= nextInst then
		POS.stopAt = 0
		impl.Start(nextInst)
	end
end

function impl.Get()
	if not POS.active or not ST.on or not ST.confirmed or ST.rejects >= KF.doubt then return nil end
	local now = GetTime()
	local s = ST.s
	local ahead = 0
	if POS.moving then ahead = math.max(0, math.min(now - ST.t, KF.extrapolate)) end
	return s[1] + s[4] * ahead, s[2] + s[5] * ahead, s[3], POS.fix.heading, now - ST.seen, core.Std(), POS.phase
end

function impl.GetArtBounds(artKey)
	if artKey == nil then return nil end
	local key = ExtractArtKey(artKey)
	if key == nil then return nil end
	local calibrated = reg.calib ~= nil and reg.calib.art[key] or nil
	if calibrated ~= nil then return calibrated end
	local store = reg.data
	if store == nil or store.art == nil then return nil end
	return store.art[key]
end

function impl.GetLive(ownerKey, instID, enabled)
	local curInst = GetCurrentInstanceID()
	if not ENABLED or curInst == nil or instID == nil or curInst ~= instID or enabled == false then
		impl.Release(ownerKey)
		return nil
	end
	EnsureMotionFrame()
	local now = GetTime()
	local knownMoving = GetPlayerMovingKnown()
	if knownMoving == true then
		core.Started(now)
	elseif knownMoving == false and POS.moving and (now - (POS.moveStart or 0)) > 0.2 then
		core.Stopped(now)
	end
	local wx, wy, wz, heading, age
	local usedTrilateration = false
	if UnitPosition ~= nil then
		local nx, ny = UnitPosition("player")
		if not IsSecret(nx) and not IsSecret(ny) and type(nx) == "number" and type(ny) == "number" then
			impl.Release(ownerKey)
			wx, wy, age = nx, ny, 0
		end
	end
	if wx == nil then
		usedTrilateration = true
		impl.Request(ownerKey, curInst)
		local fx, fy, fz, fhead, fage = impl.Get()
		if fx ~= nil and fage ~= nil and fage <= POS_MAX_AGE then
			wx, wy, wz, heading, age = fx, fy, fz, fhead, fage
		end
	end
	if wx == nil then return nil end
	local liveFacing = nil
	if GetPlayerFacing ~= nil then
		local f = GetPlayerFacing()
		if not IsSecret(f) and type(f) == "number" then liveFacing = f end
	end
	local facing = liveFacing
	if facing == nil then facing = heading end
	local movedLongEnough = POS.moving == true and (POS.moveStart or 0) > 0 and (now - POS.moveStart) >= KF.arrowDelay
	local showArrow = false
	if movedLongEnough and facing ~= nil then
		if liveFacing ~= nil then
			showArrow = true
		elseif usedTrilateration then
			local ht = POS.fix.headingTime or 0
			if ht > 0 and ht >= POS.motionSince and (now - ht) <= KF.headingMaxAge then
				showArrow = true
			end
		end
	end
	return wx, wy, wz, facing, age, showArrow
end

local grp = {}

function grp.GetChannel()
	if LE_PARTY_CATEGORY_INSTANCE ~= nil and IsInGroup ~= nil and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	if IsInRaid ~= nil and IsInRaid() then return "RAID" end
	if IsInGroup ~= nil and IsInGroup() then return "PARTY" end
	return nil
end

function grp.IsRaidSize()
	if GetNumGroupMembers == nil then return false end
	local n = GetNumGroupMembers()
	if IsSecret(n) or type(n) ~= "number" then return false end
	return n > 5
end

function grp.IsChatLocked()
	if C_ChatInfo ~= nil and C_ChatInfo.InChatMessagingLockdown ~= nil then
		local ok, locked = pcall(C_ChatInfo.InChatMessagingLockdown)
		if ok and locked == true then return true end
	end
	return false
end

function grp.Send(msg, now)
	if msg == nil or now < (GROUP.sendBackoff or 0) then return false end
	if C_ChatInfo == nil or C_ChatInfo.SendAddonMessage == nil then return false end
	if grp.IsChatLocked() then return false end
	local ch = grp.GetChannel()
	if ch == nil then return false end
	local ok, res = pcall(C_ChatInfo.SendAddonMessage, GROUP_PREFIX, msg, ch)
	if not ok or (type(res) == "number" and res ~= 0) then
		GROUP.sendBackoff = now + 2.5
		return false
	end
	return true
end

function grp.IsSelfSender(sender)
	if type(sender) ~= "string" or sender == "" then return true end
	if D4.GetPlayerCharacterKey ~= nil then
		local key, ownName = D4:GetPlayerCharacterKey()
		if key ~= nil and (sender == key or sender == ownName) then return true end
	end
	if UnitFullName ~= nil then
		local name, realm = UnitFullName("player")
		if not IsSecret(name) and not IsSecret(realm) and type(name) == "string" and name ~= "" and (sender == name or (type(realm) == "string" and realm ~= "" and sender == name .. "-" .. realm)) then
			return true
		end
	end
	if UnitName ~= nil then
		local first, second = UnitName("player", true)
		if not IsSecret(first) and type(first) == "string" and first ~= "" then
			if sender == first then return true end
			if not IsSecret(second) and type(second) == "string" and second ~= "" and (sender == first .. " " .. second or sender == first .. "-" .. second) then
				return true
			end
		end
	end
	return false
end

function grp.RebuildRoster()
	GROUP.rosterDirty = false
	local r = GROUP.roster
	wipe(r)
	if grp.GetChannel() == nil then return end
	local isRaid = IsInRaid ~= nil and IsInRaid()
	local count = isRaid and (GetNumGroupMembers ~= nil and GetNumGroupMembers() or 0) or 4
	if IsSecret(count) or type(count) ~= "number" or count <= 0 then return end
	local prefix = isRaid and "raid" or "party"
	for i = 1, count do
		local unit = prefix .. i
		if (UnitExists == nil or UnitExists(unit)) and (UnitIsUnit == nil or not UnitIsUnit(unit, "player")) then
			if UnitFullName ~= nil then
				local fn, fr = UnitFullName(unit)
				if not IsSecret(fn) and type(fn) == "string" and fn ~= "" then
					r[strlower(fn)] = unit
					if not IsSecret(fr) and type(fr) == "string" and fr ~= "" then
						r[strlower(fn .. "-" .. fr)] = unit
					end
				end
			end
			if UnitName ~= nil then
				local n1, n2 = UnitName(unit, true)
				if not IsSecret(n1) and type(n1) == "string" and n1 ~= "" then
					r[strlower(n1)] = unit
					if not IsSecret(n2) and type(n2) == "string" and n2 ~= "" then
						r[strlower(n1 .. " " .. n2)] = unit
						r[strlower(n1 .. "-" .. n2)] = unit
					end
				end
			end
		end
	end
end

function grp.FindUnit(sender)
	if GROUP.rosterDirty then grp.RebuildRoster() end
	if type(sender) ~= "string" or sender == "" then return nil end
	local r = GROUP.roster
	local u = r[strlower(sender)]
	if u ~= nil then return u end
	local short = strmatch(sender, "^([^%-]+)")
	if short ~= nil and short ~= "" then return r[strlower(short)] end
	return nil
end

grp.style = {
	["mask"] = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
	["crownAtlas"] = "UI-HUD-UnitFrame-Player-Group-LeaderIcon",
	["crownTex"] = "Interface\\GroupFrame\\UI-Group-LeaderIcon",
	["deadMark"] = "Interface\\RaidFrame\\ReadyCheck-NotReady",
	["taxiHorde"] = 132268,
	["taxiAlliance"] = 132239,
	["raceAliases"] = {
		["scourge"] = "undead",
		["highmountaintauren"] = "highmountain",
		["lightforgeddraenei"] = "lightforged",
		["zandalaritroll"] = "zandalari",
		["harronir"] = "haranir",
		["earthendwarf"] = "earthen",
	},
}

function grp.HasAtlas(name)
	return name ~= nil and C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo(name) ~= nil
end

function grp.GetCrownMarkup()
	if CreateAtlasMarkup ~= nil and grp.HasAtlas(grp.style.crownAtlas) then
		return CreateAtlasMarkup(grp.style.crownAtlas, 14, 14) .. " "
	end
	return "|T" .. grp.style.crownTex .. ":12:12:0:0|t "
end

function grp.GetRaceAtlas(race, sex)
	if type(race) ~= "string" or race == "" then return nil end
	local r = strlower(race)
	local gender = sex == 3 and "female" or "male"
	local alias = grp.style.raceAliases[r]
	local candidates = alias ~= nil and {r, alias} or {r}
	for i = 1, #candidates do
		local suffix = candidates[i] .. "-" .. gender
		local a128 = "raceicon128-" .. suffix
		if grp.HasAtlas(a128) then return a128 end
		local a64 = "raceicon-" .. suffix
		if grp.HasAtlas(a64) then return a64 end
	end
	return nil
end

function grp.GetTaxiIcon(faction)
	if faction == "Horde" then return grp.style.taxiHorde end
	if faction == "Alliance" then return grp.style.taxiAlliance end
	if UnitFactionGroup ~= nil then
		local pf = UnitFactionGroup("player")
		if pf == "Horde" then return grp.style.taxiHorde end
		if pf == "Alliance" then return grp.style.taxiAlliance end
	end
	return nil
end

function grp.GetUnitMeta(unit, fallbackName, fallbackClass, fallbackRace, fallbackSex)
	local name = fallbackName
	local class = fallbackClass
	local race = fallbackRace
	local sex = fallbackSex
	local faction = nil
	local taxi = false
	local ghost = false
	local dead = false
	local leader = false
	local online = true
	if unit ~= nil then
		if UnitIsConnected ~= nil then
			local c = UnitIsConnected(unit)
			if not IsSecret(c) and c == false then online = false end
		end
		if UnitName ~= nil then
			local un = UnitName(unit)
			if not IsSecret(un) and type(un) == "string" and un ~= "" then name = un end
		end
		if UnitClass ~= nil then
			local _, uc = UnitClass(unit)
			if not IsSecret(uc) and type(uc) == "string" and uc ~= "" then class = uc end
		end
		if UnitRace ~= nil then
			local _, ur = UnitRace(unit)
			if not IsSecret(ur) and type(ur) == "string" and ur ~= "" then race = ur end
		end
		if UnitSex ~= nil then
			local us = UnitSex(unit)
			if not IsSecret(us) and type(us) == "number" then sex = us end
		end
		if UnitFactionGroup ~= nil then
			local uf = UnitFactionGroup(unit)
			if not IsSecret(uf) and type(uf) == "string" and uf ~= "" then faction = uf end
		end
		if UnitOnTaxi ~= nil then
			local ut = UnitOnTaxi(unit)
			if not IsSecret(ut) and (ut == true or ut == 1) then taxi = true end
		end
		if UnitIsGhost ~= nil then
			local ug = UnitIsGhost(unit)
			if not IsSecret(ug) and (ug == true or ug == 1) then ghost = true end
		end
		if UnitIsDeadOrGhost ~= nil then
			local d = UnitIsDeadOrGhost(unit)
			if not IsSecret(d) and d == true then dead = true end
		end
		if UnitIsGroupLeader ~= nil then
			local l = UnitIsGroupLeader(unit)
			if not IsSecret(l) and l == true then leader = true end
		end
	end
	return name, class, dead, leader, online, race, sex, faction, taxi, ghost
end

function grp.GetClassRGB(class, dead, ghost)
	if ghost then return 0.55, 0.55, 0.55 end
	if class == nil or class == "" then return 0.75, 0.85, 1 end
	if D4.GetClassColor ~= nil then
		local r, g, b = D4:GetClassColor(class)
		if r ~= nil and g ~= nil and b ~= nil then return r, g, b end
	end
	local tab = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
	local c = tab ~= nil and tab[class] or nil
	if c ~= nil then return c.r or 1, c.g or 1, c.b or 1 end
	return 0.75, 0.85, 1
end

function grp.StopSharing()
	GROUP.watchUntil = 0
	GROUP.forceSend = false
	impl.Release(GROUP_LEASE)
	if reg.groupTicker ~= nil then reg.groupTicker:Hide() end
end

function grp.ShareTick(now)
	if GROUP.shareEnabled == false or grp.GetChannel() == nil then
		grp.StopSharing()
		return
	end
	local curInst = GetCurrentInstanceID()
	if curInst == nil or now >= (GROUP.watchUntil or 0) then
		grp.StopSharing()
		return
	end
	local wx, wy, wz, facing, _, showArrow = impl.GetLive(GROUP_LEASE, curInst, true)
	if wx == nil or wy == nil then return end
	local isRaid = grp.IsRaidSize()
	local minGap = isRaid and 2.5 or 1.2
	local idleGap = isRaid and 10.0 or 6.0
	local dt = now - (GROUP.lastSendTime or 0)
	if dt < minGap then return end
	local moving = showArrow == true
	local shouldSend = GROUP.forceSend or GROUP.lastSendInst ~= curInst or dt >= idleGap or GROUP.lastSendMoving ~= moving
	if not shouldSend and GROUP.lastSendX ~= nil and GROUP.lastSendY ~= nil then
		local dx = wx - GROUP.lastSendX
		local dy = wy - GROUP.lastSendY
		if (dx * dx + dy * dy) >= 4 then
			shouldSend = true
		elseif moving and facing ~= nil and (GROUP.lastSendFacing == nil or math.abs(facing - GROUP.lastSendFacing) >= 0.35) then
			shouldSend = true
		end
	elseif not shouldSend then
		shouldSend = true
	end
	if not shouldSend then return end
	local classToken = ""
	if UnitClass ~= nil then
		local _, c = UnitClass("player")
		if not IsSecret(c) and type(c) == "string" then classToken = c end
	end
	local raceToken = ""
	if UnitRace ~= nil then
		local _, r = UnitRace("player")
		if not IsSecret(r) and type(r) == "string" then raceToken = r end
	end
	local sexNum = 2
	if UnitSex ~= nil then
		local s = UnitSex("player")
		if not IsSecret(s) and type(s) == "number" then sexNum = s end
	end
	local faceStr = (moving and facing ~= nil) and format("%.2f", facing) or ""
	local payload = format("P:%d:%.1f:%.1f:%.1f:%s:%d:%s:%s:%d", curInst, wx, wy, wz or 0, faceStr, moving and 1 or 0, classToken, raceToken, sexNum)
	if grp.Send(payload, now) then
		GROUP.lastSendTime = now
		GROUP.lastSendInst = curInst
		GROUP.lastSendX = wx
		GROUP.lastSendY = wy
		GROUP.lastSendZ = wz or 0
		GROUP.lastSendFacing = moving and facing or nil
		GROUP.lastSendMoving = moving
		GROUP.forceSend = false
	end
end

function grp.EnsureTicker()
	if reg.groupTicker == nil then
		if CreateFrame == nil then return nil end
		local t = CreateFrame("Frame")
		t:Hide()
		reg.groupTicker = t
	end
	reg.groupTicker:SetScript("OnUpdate", function(_, elapsed)
		GROUP.elapsed = (GROUP.elapsed or 0) + elapsed
		if GROUP.elapsed < 0.3 then return end
		GROUP.elapsed = 0
		grp.ShareTick(GetTime())
	end)
	return reg.groupTicker
end

function grp.NotifyWatch(instID)
	if instID == nil or grp.GetChannel() == nil then return end
	local curInst = GetCurrentInstanceID()
	if curInst == nil or curInst ~= instID then return end
	local now = GetTime()
	local watchGap = grp.IsRaidSize() and 12 or 8
	if (GROUP.lastWatchInst ~= instID or (now - (GROUP.lastWatchSent or 0)) >= watchGap) and grp.Send("W:" .. tostring(instID), now) then
		GROUP.lastWatchSent = now
		GROUP.lastWatchInst = instID
	end
end

function grp.OnAddonMessage(prefix, msg, dist, sender)
	if IsSecret(prefix) or IsSecret(msg) or IsSecret(dist) or IsSecret(sender) then return end
	if prefix ~= GROUP_PREFIX then return end
	if dist ~= "PARTY" and dist ~= "RAID" and dist ~= "INSTANCE_CHAT" then return end
	if type(msg) ~= "string" or type(sender) ~= "string" or msg == "" or #msg > 160 then return end
	if grp.IsSelfSender(sender) then return end
	local now = GetTime()
	local tag = strsub(msg, 1, 2)
	if tag == "W:" then
		if GROUP.shareEnabled == false then return end
		local reqInst = tonumber(strsub(msg, 3))
		local curInst = GetCurrentInstanceID()
		if reqInst == nil or curInst == nil or reqInst ~= curInst then return end
		local ttl = grp.IsRaidSize() and 22 or 15
		if (now + ttl) > (GROUP.watchUntil or 0) then GROUP.watchUntil = now + ttl end
		GROUP.forceSend = true
		local ticker = grp.EnsureTicker()
		if ticker ~= nil and not ticker:IsShown() then ticker:Show() end
		grp.ShareTick(now)
	elseif tag == "P:" then
		local _, instStr, xStr, yStr, zStr, faceStr, movStr, clsStr, raceStr, sexStr = strsplit(":", msg)
		local instID = tonumber(instStr)
		local x = tonumber(xStr)
		local y = tonumber(yStr)
		if instID == nil or x == nil or y == nil or x ~= x or y ~= y then return end
		local z = tonumber(zStr) or 0
		local facing = (faceStr ~= nil and faceStr ~= "") and tonumber(faceStr) or nil
		local moving = movStr == "1"
		local sex = tonumber(sexStr)
		local short = strmatch(sender, "^([^%-]+)") or sender
		local key = strlower(short)
		local peer = GROUP.peers[key]
		if peer == nil then
			peer = {
				["key"] = key,
				["sender"] = sender,
				["name"] = short,
				["class"] = clsStr or "",
				["race"] = raceStr or "",
				["sex"] = sex,
				["instID"] = instID,
				["prevX"] = x,
				["prevY"] = y,
				["targetX"] = x,
				["targetY"] = y,
				["z"] = z,
				["lerpStart"] = now,
				["lerpDur"] = 0,
				["facing"] = facing,
				["moving"] = moving,
				["time"] = now,
			}
			GROUP.peers[key] = peer
		else
			local curX = peer.targetX
			local curY = peer.targetY
			if peer.lerpDur > 0 then
				local f = math.min(1, math.max(0, (now - peer.lerpStart) / peer.lerpDur))
				curX = peer.prevX + (peer.targetX - peer.prevX) * f
				curY = peer.prevY + (peer.targetY - peer.prevY) * f
			end
			local dt = now - (peer.time or now)
			local dx = x - curX
			local dy = y - curY
			if peer.instID == instID and (dx * dx + dy * dy) < 1600 and dt > 0.05 and dt < 12 then
				peer.prevX = curX
				peer.prevY = curY
				peer.lerpStart = now
				peer.lerpDur = math.min(0.6, math.max(0.18, dt * 0.45))
			else
				peer.prevX = x
				peer.prevY = y
				peer.lerpStart = now
				peer.lerpDur = 0
			end
			peer.sender = sender
			peer.name = short
			if clsStr ~= nil and clsStr ~= "" then peer.class = clsStr end
			if raceStr ~= nil and raceStr ~= "" then peer.race = raceStr end
			if sex ~= nil then peer.sex = sex end
			peer.instID = instID
			peer.targetX = x
			peer.targetY = y
			peer.z = z
			peer.facing = facing
			peer.moving = moving
			peer.time = now
		end
	end
end

function grp.EnsureEventFrame()
	if C_ChatInfo ~= nil and C_ChatInfo.RegisterAddonMessagePrefix ~= nil then
		pcall(C_ChatInfo.RegisterAddonMessagePrefix, GROUP_PREFIX)
	end
	if reg.groupFrame == nil then
		if CreateFrame == nil then return nil end
		local gf = CreateFrame("Frame")
		pcall(gf.RegisterEvent, gf, "CHAT_MSG_ADDON")
		pcall(gf.RegisterEvent, gf, "GROUP_ROSTER_UPDATE")
		pcall(gf.RegisterEvent, gf, "PLAYER_ENTERING_WORLD")
		reg.groupFrame = gf
	end
	reg.groupFrame:SetScript("OnEvent", function(_, event, ...)
		if event == "CHAT_MSG_ADDON" then
			grp.OnAddonMessage(...)
		elseif event == "GROUP_ROSTER_UPDATE" then
			GROUP.rosterDirty = true
			if grp.GetChannel() == nil then
				wipe(GROUP.peers)
				grp.StopSharing()
			end
		elseif event == "PLAYER_ENTERING_WORLD" then
			GROUP.rosterDirty = true
			if GetCurrentInstanceID() == nil or grp.GetChannel() == nil then
				wipe(GROUP.peers)
				grp.StopSharing()
			end
		end
	end)
	return reg.groupFrame
end

local grpScratch = {}
local grpSeen = {}

function impl.SetGroupShareEnabled(enabled)
	GROUP.shareEnabled = enabled ~= false
	if GROUP.shareEnabled == false then
		grp.StopSharing()
	end
end

function grp.CollectDirect(instID, out)
	if UnitPosition == nil then return 0 end
	local isRaid = IsInRaid ~= nil and IsInRaid()
	local count = isRaid and (GetNumGroupMembers ~= nil and GetNumGroupMembers() or 0) or 4
	if IsSecret(count) or type(count) ~= "number" or count <= 0 then return 0 end
	local prefix = isRaid and "raid" or "party"
	local n = 0
	for i = 1, count do
		local unit = prefix .. i
		local validUnit = (UnitExists == nil or UnitExists(unit)) and (UnitIsUnit == nil or not UnitIsUnit(unit, "player"))
		if validUnit then
			local nx, ny, nz, uInst = UnitPosition(unit)
			local validPos = not IsSecret(nx) and not IsSecret(ny) and type(nx) == "number" and type(ny) == "number" and (uInst == nil or IsSecret(uInst) or uInst == instID)
			if validPos then
				local uName, uClass, uDead, uLeader, uOnline, uRace, uSex, uFaction, uTaxi, uGhost = grp.GetUnitMeta(unit, unit, "")
				if uOnline then
					local key = strlower(uName or unit)
					grpSeen[key] = true
					n = n + 1
					local row = out[n]
					if row == nil then
						row = {}
						out[n] = row
					end
					row.key = key
					row.name = uName
					row.class = uClass
					row.race = uRace
					row.sex = uSex
					row.faction = uFaction
					row.taxi = uTaxi
					row.ghost = uGhost
					row.x = nx
					row.y = ny
					row.z = (not IsSecret(nz) and type(nz) == "number") and nz or 0
					row.facing = nil
					row.moving = false
					row.dead = uDead
					row.leader = uLeader
				end
			end
		end
	end
	return n
end

function impl.CollectGroupMembers(instID, out)
	if not ENABLED or instID == nil or grp.GetChannel() == nil then return 0 end
	local now = GetTime()
	wipe(grpSeen)
	local n = grp.CollectDirect(instID, out)
	local maxAge = grp.IsRaidSize() and 30 or 20
	for key, peer in pairs(GROUP.peers) do
		if (now - (peer.time or 0)) > maxAge then
			GROUP.peers[key] = nil
		elseif peer.instID == instID and not grpSeen[key] then
			local unit = grp.FindUnit(peer.sender) or grp.FindUnit(peer.name)
			local uName, uClass, uDead, uLeader, uOnline, uRace, uSex, uFaction, uTaxi, uGhost = grp.GetUnitMeta(unit, peer.name, peer.class, peer.race, peer.sex)
			if uOnline and not grpSeen[strlower(uName or key)] then
				local ix = peer.targetX
				local iy = peer.targetY
				if peer.lerpDur > 0 then
					local f = math.min(1, math.max(0, (now - peer.lerpStart) / peer.lerpDur))
					ix = peer.prevX + (peer.targetX - peer.prevX) * f
					iy = peer.prevY + (peer.targetY - peer.prevY) * f
				end
				n = n + 1
				local row = out[n]
				if row == nil then
					row = {}
					out[n] = row
				end
				row.key = key
				row.name = uName
				row.class = uClass
				row.race = uRace
				row.sex = uSex
				row.faction = uFaction
				row.taxi = uTaxi
				row.ghost = uGhost
				row.x = ix
				row.y = iy
				row.z = peer.z or 0
				row.facing = peer.facing
				row.moving = peer.moving == true
				row.dead = uDead
				row.leader = uLeader
			end
		end
	end
	return n
end

function impl.NotifyGroupWatch(instID)
	if not ENABLED then return end
	grp.EnsureEventFrame()
	grp.NotifyWatch(instID)
end

if reg.calib == nil then
	reg.calib = {
		["on"] = false,
		["instID"] = nil,
		["store"] = nil,
		["points"] = {},
		["art"] = {},
	}
end
local CALIB = reg.calib
local CALIB_LEASE = "_D4Calibrate"

function impl.StopCalibration()
	CALIB.on = false
	CALIB.instID = nil
	impl.Release(CALIB_LEASE)
end

function impl.IsCalibrating()
	if CALIB.on ~= true then return false end
	if CALIB.instID ~= nil and CALIB.instID == GetCurrentInstanceID() then return true end
	impl.StopCalibration()
	return false
end

function impl.StartCalibration(store)
	local instID = GetCurrentInstanceID()
	if instID == nil then return false, "notinstance" end
	if not impl.IsAvailable() then return false, "unavailable" end
	CALIB.on = true
	CALIB.instID = instID
	CALIB.store = type(store) == "table" and store or nil
	wipe(CALIB.points)
	impl.GetLive(CALIB_LEASE, instID, true)
	return true
end

local function FitCalibAxis(pts, wi, ti)
	local n = #pts
	local st, sw, stt, stw = 0, 0, 0, 0
	local tMin, tMax = 1, 0
	for i = 1, n do
		local t = pts[i][ti]
		local w = pts[i][wi]
		st = st + t
		sw = sw + w
		stt = stt + t * t
		stw = stw + t * w
		if t < tMin then tMin = t end
		if t > tMax then tMax = t end
	end
	if n < 2 or (tMax - tMin) < 0.15 then return nil end
	local den = n * stt - st * st
	if math.abs(den) < 1e-9 then return nil end
	local slope = (n * stw - st * sw) / den
	local intercept = (sw - slope * st) / n
	local maxErr = 0
	for i = 1, n do
		local err = math.abs(intercept + slope * pts[i][ti] - pts[i][wi])
		if err > maxErr then maxErr = err end
	end
	return intercept, slope, maxErr
end

function impl.AddCalibrationPoint(artKey, u, v)
	if not impl.IsCalibrating() then return nil, "inactive" end
	local key = ExtractArtKey(artKey)
	if key == nil or u == nil or v == nil then return nil, "noart" end
	if u < 0 or u > 1 or v < 0 or v > 1 then return nil, "outside" end
	if POS.moving then return nil, "moving" end
	local wx, wy = impl.GetLive(CALIB_LEASE, CALIB.instID, true)
	if wx == nil then return nil, "nofix" end
	local pts = CALIB.points[key]
	if pts == nil then
		pts = {}
		CALIB.points[key] = pts
	end
	pts[#pts + 1] = {wx, wy, u, v}
	local result = {
		["key"] = key,
		["count"] = #pts,
		["wx"] = wx,
		["wy"] = wy,
	}
	local xMax, xSlope, xErr = FitCalibAxis(pts, 1, 4)
	local yMax, ySlope, yErr = FitCalibAxis(pts, 2, 3)
	if xMax == nil or yMax == nil then return result end
	if xSlope >= 0 or ySlope >= 0 then
		result.flipped = true
		return result
	end
	local bounds = {CALIB.instID, xMax + xSlope, xMax, yMax + ySlope, yMax}
	CALIB.art[key] = bounds
	result.bounds = bounds
	result.err = math.max(xErr, yErr)
	local store = CALIB.store
	if store ~= nil then
		if type(store.INSTCALIB) ~= "table" then store.INSTCALIB = {} end
		local saved = {
			["bounds"] = bounds,
			["points"] = {},
		}
		for i = 1, #pts do
			saved.points[i] = {pts[i][1], pts[i][2], pts[i][3], pts[i][4]}
		end
		store.INSTCALIB[key] = saved
	end
	return result
end

if reg.version < VERSION then
	reg.version = VERSION
	reg.impl = impl
	if POS.moveStart == nil then POS.moveStart = 0 end
	if POS.fix.headingTime == nil then POS.fix.headingTime = 0 end
	if reg.driver ~= nil then reg.driver:SetScript("OnUpdate", core.Tick) end
	if reg.motionFrame ~= nil then
		BindMotionScript(reg.motionFrame)
	else
		EnsureMotionFrame()
	end
	grp.EnsureEventFrame()
	if reg.groupTicker ~= nil then grp.EnsureTicker() end
end

function D4:SetInstanceGroupPosEnabled(enabled)
	reg.impl.SetGroupShareEnabled(enabled)
end

function D4:RegisterInstancePosData(data)
	if type(data) == "table" then reg.data = data end
end

function D4:IsInstancePositionAvailable()
	return reg.impl.IsAvailable()
end

function D4:IsInstancePositionScanning()
	return POS.active == true
end

function D4:RequestInstancePosition(ownerKey, instID)
	return reg.impl.Request(ownerKey, instID)
end

function D4:ReleaseInstancePosition(ownerKey)
	reg.impl.Release(ownerKey)
end

function D4:GetInstancePosition()
	return reg.impl.Get()
end

function D4:GetInstanceArtBounds(artKey)
	return reg.impl.GetArtBounds(artKey)
end

function D4:IsInstancePositionInArt(artKey, margin)
	local bounds = reg.impl.GetArtBounds(artKey)
	if bounds == nil or bounds[1] ~= GetCurrentInstanceID() then return false end
	local wx, wy = reg.impl.Get()
	if wx == nil then return false end
	local u, v = D4:InstanceArtUV(bounds, wx, wy)
	local m = margin or 0
	return u >= -m and u <= 1 + m and v >= -m and v <= 1 + m
end

function D4:GetLiveInstancePosition(ownerKey, instID, enabled)
	return reg.impl.GetLive(ownerKey, instID, enabled)
end

local playerRow = {}

if reg.pinScale == nil then
	reg.pinScale = {
		["stores"] = {},
		["value"] = nil,
	}
end

local PIN_SCALE_MIN, PIN_SCALE_MAX, PIN_SCALE_BASE, PIN_SCALE_VERSION = 0.5, 2.5, 1.6, 2

function D4:RegisterInstancePinScale(getStore)
	if type(getStore) ~= "function" then return end
	tinsert(reg.pinScale.stores, getStore)
	reg.pinScale.value = nil
end

function D4:GetInstancePinScale()
	local ps = reg.pinScale
	if ps.value ~= nil then return ps.value end
	local best, stamp, found = 1, -1, false
	for i = 1, #ps.stores do
		local store = ps.stores[i]()
		if type(store) == "table" then
			found = true
			if store["INSTANCEPINSCALE_V"] ~= PIN_SCALE_VERSION then
				local old = tonumber(store["INSTANCEPINSCALE"])
				if old ~= nil then store["INSTANCEPINSCALE"] = math.floor(old / PIN_SCALE_BASE * 100 + 0.5) / 100 end
				store["INSTANCEPINSCALE_V"] = PIN_SCALE_VERSION
			end
			local v = tonumber(store["INSTANCEPINSCALE"])
			local t = tonumber(store["INSTANCEPINSCALE_T"]) or 0
			if v ~= nil and t > stamp then best, stamp = v, t end
		end
	end
	best = math.min(PIN_SCALE_MAX, math.max(PIN_SCALE_MIN, best))
	if found then ps.value = best end
	return best
end

function D4:SetInstancePinScale(value)
	local v = math.min(PIN_SCALE_MAX, math.max(PIN_SCALE_MIN, tonumber(value) or 1))
	local stamp = time()
	for i = 1, #reg.pinScale.stores do
		local store = reg.pinScale.stores[i]()
		if type(store) == "table" then
			store["INSTANCEPINSCALE"] = v
			store["INSTANCEPINSCALE_T"] = stamp
			store["INSTANCEPINSCALE_V"] = PIN_SCALE_VERSION
		end
	end
	reg.pinScale.value = v
end

function D4:GetInstancePinSize()
	return D4:GetInstancePinScale() * PIN_SCALE_BASE
end

local function LayoutPortraitPin(pin, sz)
	if pin._d4Size == sz then return end
	pin._d4Size = sz
	local thinRing = pin._d4Thin
	local ringInset = thinRing and 0 or math.max(1, sz * 0.055)
	local innerInset = thinRing and 1 or math.max(2.6, sz * 0.16)
	local iconPad = math.max(0.8, (sz - sz * 0.32) * 0.085)
	local markInset = math.max(1, sz * 0.05)
	local ptrSize = sz * 2.1
	pin:SetSize(sz, sz)
	pin.pointer:SetSize(ptrSize, ptrSize)
	pin.ring:ClearAllPoints()
	pin.ring:SetPoint("TOPLEFT", pin, "TOPLEFT", ringInset, -ringInset)
	pin.ring:SetPoint("BOTTOMRIGHT", pin, "BOTTOMRIGHT", -ringInset, ringInset)
	pin.innerBg:ClearAllPoints()
	pin.innerBg:SetPoint("TOPLEFT", pin, "TOPLEFT", innerInset, -innerInset)
	pin.innerBg:SetPoint("BOTTOMRIGHT", pin, "BOTTOMRIGHT", -innerInset, innerInset)
	pin.icon:ClearAllPoints()
	pin.icon:SetPoint("TOPLEFT", pin.innerBg, "TOPLEFT", -iconPad, iconPad)
	pin.icon:SetPoint("BOTTOMRIGHT", pin.innerBg, "BOTTOMRIGHT", iconPad, -iconPad)
	pin.deadMark:ClearAllPoints()
	pin.deadMark:SetPoint("TOPLEFT", pin.innerBg, "TOPLEFT", markInset, -markInset)
	pin.deadMark:SetPoint("BOTTOMRIGHT", pin.innerBg, "BOTTOMRIGHT", -markInset, markInset)
	pin.crown:SetSize(sz * 0.58, sz * 0.58)
	pin.crown:ClearAllPoints()
	pin.crown:SetPoint("BOTTOM", pin, "TOP", 0, -sz * 0.24)
end

local function ScalePortraitPin(pin)
	if pin == nil or pin._d4BaseSize == nil then return end
	local owner = pin._d4Layer or pin
	local getter = owner._d4ScaleGetter
	local scale = getter ~= nil and tonumber(getter()) or nil
	if scale == nil then
		scale = D4:GetInstancePinSize()
	else
		scale = math.min(8, math.max(0.1, scale))
	end
	LayoutPortraitPin(pin, pin._d4BaseSize * scale)
end

function D4:SetInstancePinScaleGetter(target, getter)
	if type(target) ~= "table" then return end
	target._d4ScaleGetter = type(getter) == "function" and getter or nil
	if target.pins ~= nil then
		for i = 1, #target.pins do
			ScalePortraitPin(target.pins[i])
		end
	else
		ScalePortraitPin(target)
	end
end

local function BuildPortraitPin(parent, level, sz, enableMouse, thinRing)
	local pin = CreateFrame("Frame", nil, parent)
	pin:EnableMouse(enableMouse == true)
	if enableMouse == true and pin.SetMouseClickEnabled ~= nil then pcall(pin.SetMouseClickEnabled, pin, false) end
	if level ~= nil then pin:SetFrameLevel(level) end
	local pointer = pin:CreateTexture(nil, "BACKGROUND", nil, -1)
	pointer:SetPoint("CENTER", pin, "CENTER", 0, 0)
	pointer:SetTexture(TEX_POINTER)
	pointer:Hide()
	local outer = pin:CreateTexture(nil, "BACKGROUND", nil, 0)
	outer:SetAllPoints(pin)
	outer:SetTexture(grp.style.mask)
	outer:SetVertexColor(0, 0, 0, 0.92)
	if thinRing then outer:Hide() end
	local ring = pin:CreateTexture(nil, "BACKGROUND", nil, 1)
	ring:SetTexture(grp.style.mask)
	local innerBg = pin:CreateTexture(nil, "BORDER", nil, 0)
	innerBg:SetTexture(grp.style.mask)
	innerBg:SetVertexColor(0.06, 0.06, 0.08, 1)
	local mask = pin:CreateMaskTexture()
	mask:SetTexture(grp.style.mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(innerBg)
	local portrait = pin:CreateTexture(nil, "ARTWORK", nil, 0)
	portrait:SetAllPoints(innerBg)
	portrait:AddMaskTexture(mask)
	portrait:Hide()
	local icon = pin:CreateTexture(nil, "ARTWORK", nil, 0)
	icon:AddMaskTexture(mask)
	icon:Hide()
	local fallback = pin:CreateTexture(nil, "ARTWORK", nil, 0)
	fallback:SetAllPoints(innerBg)
	fallback:SetTexture(grp.style.mask)
	fallback:AddMaskTexture(mask)
	fallback:Hide()
	local deadMark = pin:CreateTexture(nil, "OVERLAY", nil, 1)
	deadMark:SetTexture(grp.style.deadMark)
	deadMark:Hide()
	local crown = pin:CreateTexture(nil, "OVERLAY", nil, 2)
	if crown.SetAtlas ~= nil and grp.HasAtlas(grp.style.crownAtlas) then
		crown:SetAtlas(grp.style.crownAtlas)
	else
		crown:SetTexture(grp.style.crownTex)
	end
	crown:Hide()
	pin.pointer = pointer
	pin.outer = outer
	pin.ring = ring
	pin.innerBg = innerBg
	pin.mask = mask
	pin.portrait = portrait
	pin.icon = icon
	pin.fallback = fallback
	pin.deadMark = deadMark
	pin.crown = crown
	pin.circle = ring
	pin.tex = pointer
	pin._d4Thin = thinRing == true
	pin._d4BaseSize = sz
	ScalePortraitPin(pin)
	pin:Hide()
	return pin
end

local function ApplyPortraitPin(pin, row)
	local isGhost = row.ghost == true
	local isDead = row.dead == true and not isGhost
	local r, g, b = grp.GetClassRGB(row.class, isDead, isGhost)
	if pin._d4R ~= r or pin._d4G ~= g or pin._d4B ~= b then
		pin._d4R = r
		pin._d4G = g
		pin._d4B = b
		pin.ring:SetVertexColor(r, g, b, 1)
		pin.pointer:SetVertexColor(r, g, b, 1)
	end
	local taxiIcon = row.taxi and grp.GetTaxiIcon(row.faction) or nil
	if taxiIcon ~= nil then
		if pin._d4Tex ~= taxiIcon then
			pin._d4Tex = taxiIcon
			pin.icon:SetTexture(taxiIcon)
		end
		if pin.icon.SetDesaturated ~= nil then pin.icon:SetDesaturated(false) end
		pin.icon:SetVertexColor(1, 1, 1, 1)
		pin.icon:Show()
		pin.portrait:Hide()
		pin.fallback:Hide()
		pin.deadMark:Hide()
	else
		local atlas = grp.GetRaceAtlas(row.race, row.sex)
		if atlas ~= nil and pin.portrait.SetAtlas ~= nil then
			if pin._d4Atlas ~= atlas then
				pin._d4Atlas = atlas
				pcall(pin.portrait.SetAtlas, pin.portrait, atlas)
			end
			if pin.portrait.SetDesaturated ~= nil then pin.portrait:SetDesaturated(isGhost or isDead) end
			if isGhost then
				pin.portrait:SetVertexColor(0.75, 0.75, 0.75, 1)
			elseif isDead then
				pin.portrait:SetVertexColor(0.65, 0.65, 0.65, 1)
			else
				pin.portrait:SetVertexColor(1, 1, 1, 1)
			end
			pin.portrait:Show()
			pin.icon:Hide()
			pin.fallback:Hide()
		else
			pin.fallback:SetVertexColor(r, g, b, isDead and 0.65 or 1)
			pin.fallback:Show()
			pin.portrait:Hide()
			pin.icon:Hide()
		end
		pin.deadMark:SetShown(isDead)
	end
	pin.crown:SetShown(row.leader == true)
	local wantPointer = row.moving == true and row.facing ~= nil and not isDead and not isGhost
	if wantPointer then
		if pin._d4Rot == nil or math.abs(row.facing - pin._d4Rot) > 0.005 then
			pin._d4Rot = row.facing
			pin.pointer:SetRotation(row.facing)
		end
		if not pin.pointer:IsShown() then pin.pointer:Show() end
	else
		if pin.pointer:IsShown() then pin.pointer:Hide() end
		pin._d4Rot = nil
	end
	pin._d4Name = row.name
	pin._d4Class = row.class
	pin._d4Dead = isDead
	pin._d4Ghost = isGhost
	pin._d4Leader = row.leader == true
end

function D4:InstanceArtUV(bounds, wx, wy)
	local m = bounds[6]
	if type(m) == "table" then return m[1] * wx + m[2] * wy + m[3], m[4] * wx + m[5] * wy + m[6] end
	if m == 1 then return (bounds[3] - wx) / (bounds[3] - bounds[2]), (wy - bounds[4]) / (bounds[5] - bounds[4]) end
	return (bounds[5] - wy) / (bounds[5] - bounds[4]), (bounds[3] - wx) / (bounds[3] - bounds[2])
end

function D4:InstanceArtWorld(bounds, u, v)
	local m = bounds[6]
	if type(m) == "table" then
		local det = m[1] * m[5] - m[2] * m[4]
		local du, dv = u - m[3], v - m[6]
		return (m[5] * du - m[2] * dv) / det, (m[1] * dv - m[4] * du) / det
	end
	if m == 1 then return bounds[3] - u * (bounds[3] - bounds[2]), bounds[4] + v * (bounds[5] - bounds[4]) end
	return bounds[3] - v * (bounds[3] - bounds[2]), bounds[5] - u * (bounds[5] - bounds[4])
end

function D4:InstanceArtFacingOffset(bounds, aw, ah)
	local m = bounds[6]
	if type(m) == "table" then return math.atan2(-m[1] * (aw or 1), -m[4] * (ah or 1)) end
	if m == 1 then return math.pi * 0.5 end
	return 0
end

function D4:CreateInstancePosArrow(parent, level, size)
	local a = BuildPortraitPin(parent, level, (size or ARROW_SIZE) * 0.588, false, true)
	D4:SetInstancePosArrowState(a, nil, false)
	return a
end

function D4:SetInstancePosArrowState(arrow, facing, showArrow)
	if arrow == nil then return end
	ScalePortraitPin(arrow)
	local uName, uClass, uDead, uLeader, _, uRace, uSex, uFaction, uTaxi, uGhost = grp.GetUnitMeta("player", "", "")
	playerRow.name = uName
	playerRow.class = uClass
	playerRow.race = uRace
	playerRow.sex = uSex
	playerRow.faction = uFaction
	playerRow.taxi = uTaxi
	playerRow.ghost = uGhost
	playerRow.dead = uDead
	playerRow.leader = uLeader
	playerRow.facing = facing
	playerRow.moving = showArrow == true
	ApplyPortraitPin(arrow, playerRow)
end

function D4:HideInstancePosArrow(arrow, ownerKey)
	if arrow ~= nil then
		if arrow:IsShown() then arrow:Hide() end
		if arrow.pointer ~= nil and arrow.pointer:IsShown() then arrow.pointer:Hide() end
		arrow._d4X = nil
		arrow._d4Y = nil
		arrow._d4Rot = nil
	end
	if ownerKey ~= nil then reg.impl.Release(ownerKey) end
end

function D4:UpdateInstancePosArrow(arrow, artTex, artKey, ownerKey, enabled)
	if arrow == nil or artTex == nil or enabled == false then
		D4:HideInstancePosArrow(arrow, ownerKey)
		return false
	end
	local bounds = reg.impl.GetArtBounds(artKey)
	if bounds == nil then
		D4:HideInstancePosArrow(arrow, ownerKey)
		return false
	end
	local wx, wy, _, facing, _, showArrow = reg.impl.GetLive(ownerKey, bounds[1], enabled)
	if wx == nil then
		if arrow:IsShown() then arrow:Hide() end
		arrow._d4X = nil
		arrow._d4Y = nil
		arrow._d4Rot = nil
		return false
	end
	local dx = bounds[3] - bounds[2]
	local dy = bounds[5] - bounds[4]
	local aw = artTex:GetWidth() or 0
	local ah = artTex:GetHeight() or 0
	if dx <= 0 or dy <= 0 or aw <= 0 or ah <= 0 then
		if arrow:IsShown() then arrow:Hide() end
		return false
	end
	local u, v = D4:InstanceArtUV(bounds, wx, wy)
	if facing ~= nil and bounds[6] ~= nil then facing = facing + D4:InstanceArtFacingOffset(bounds, aw, ah) end
	if u < -0.06 or u > 1.06 or v < -0.06 or v > 1.06 then
		if arrow:IsShown() then arrow:Hide() end
		arrow._d4X = nil
		arrow._d4Y = nil
		arrow._d4Rot = nil
		return false
	end
	local ax = u * aw
	local ay = -v * ah
	if arrow._d4X == nil or math.abs(ax - arrow._d4X) > 0.05 or math.abs(ay - arrow._d4Y) > 0.05 then
		arrow._d4X = ax
		arrow._d4Y = ay
		arrow:ClearAllPoints()
		arrow:SetPoint("CENTER", artTex, "TOPLEFT", ax, ay)
	end
	D4:SetInstancePosArrowState(arrow, facing, showArrow)
	if not arrow:IsShown() then arrow:Show() end
	return true
end

local function ShowGroupPinTooltip(pin)
	if GameTooltip == nil or pin == nil or pin._d4Layer == nil then return end
	local layer = pin._d4Layer
	GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
	local px = pin._d4X
	local py = pin._d4Y
	local shown = 0
	local function AddMemberLine(p)
		if p == nil or p._d4Name == nil or p._d4Name == "" then return end
		local r, g, b = grp.GetClassRGB(p._d4Class, p._d4Dead, p._d4Ghost)
		local text = p._d4Name
		if p._d4Leader then text = grp.GetCrownMarkup() .. text end
		if p._d4Ghost or p._d4Dead then text = text .. " (" .. (DEAD or "Dead") .. ")" end
		if shown == 0 then
			GameTooltip:SetText(text, r, g, b)
		else
			GameTooltip:AddLine(text, r, g, b)
		end
		shown = shown + 1
	end
	AddMemberLine(pin)
	if px ~= nil and py ~= nil then
		for i = 1, layer.activeCount or 0 do
			local other = layer.pins[i]
			if other ~= nil and other ~= pin and other:IsShown() and other._d4X ~= nil and other._d4Y ~= nil then
				local dx = other._d4X - px
				local dy = other._d4Y - py
				if (dx * dx + dy * dy) <= 256 then
					AddMemberLine(other)
				end
			end
		end
	end
	if shown > 0 then GameTooltip:Show() end
end

local function HideGroupPinTooltip(pin)
	if GameTooltip ~= nil and GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
end

local function AcquireGroupPin(layer, index)
	local pin = layer.pins[index]
	if pin ~= nil then
		if layer.level ~= nil and pin:GetFrameLevel() ~= layer.level then pin:SetFrameLevel(layer.level) end
		return pin
	end
	pin = BuildPortraitPin(layer.parent, layer.level, layer.size or 14, true, true)
	pin._d4Layer = layer
	pin:SetScript("OnEnter", ShowGroupPinTooltip)
	pin:SetScript("OnLeave", HideGroupPinTooltip)
	layer.pins[index] = pin
	return pin
end

local function ApplyGroupPinVisual(pin, row)
	ScalePortraitPin(pin)
	ApplyPortraitPin(pin, row)
end

function D4:CreateInstanceGroupLayer(parent, level, size)
	local sz = size ~= nil and size * 0.588 or 14
	return {
		["parent"] = parent,
		["level"] = level,
		["size"] = sz,
		["pins"] = {},
		["activeCount"] = 0,
	}
end

function D4:CreateInstancePortraitPin(parent, level, size)
	local pin = BuildPortraitPin(parent, level, size or 18, false, true)
	LayoutPortraitPin(pin, size or 18)
	return pin
end

function D4:ApplyInstancePortraitPin(pin, row)
	if pin == nil or row == nil then return end
	row.moving = false
	ApplyPortraitPin(pin, row)
end

function D4:GetInstanceGroupMembers(out)
	wipe(out)
	local units = {"player"}
	local isRaid = IsInRaid ~= nil and IsInRaid()
	local count = grp.GetChannel() == nil and 0 or (isRaid and (GetNumGroupMembers ~= nil and GetNumGroupMembers() or 0) or 4)
	if IsSecret(count) or type(count) ~= "number" then count = 0 end
	local prefix = isRaid and "raid" or "party"
	for i = 1, count do
		local unit = prefix .. i
		if (UnitExists == nil or UnitExists(unit)) and (UnitIsUnit == nil or not UnitIsUnit(unit, "player")) then tinsert(units, unit) end
	end
	for _, unit in ipairs(units) do
		local uName, uClass, uDead, uLeader, uOnline, uRace, uSex, uFaction, uTaxi, uGhost = grp.GetUnitMeta(unit, unit, "")
		tinsert(out, {
			["unit"] = unit,
			["isPlayer"] = unit == "player",
			["name"] = uName,
			["class"] = uClass,
			["dead"] = uDead,
			["leader"] = uLeader,
			["online"] = uOnline,
			["race"] = uRace,
			["sex"] = uSex,
			["faction"] = uFaction,
			["taxi"] = uTaxi,
			["ghost"] = uGhost,
		})
	end
	return #out
end

function D4:FindInstanceMemberPoint(arrow, layer, member)
	if member == nil then return nil end
	if member.isPlayer then
		if arrow ~= nil and arrow:IsShown() and arrow._d4X ~= nil then return arrow._d4X, arrow._d4Y end
		return nil
	end
	if layer == nil then return nil end
	for i = 1, layer.activeCount or 0 do
		local pin = layer.pins[i]
		if pin ~= nil and pin:IsShown() and pin._d4X ~= nil and pin._d4Name == member.name then return pin._d4X, pin._d4Y end
	end
	return nil
end

function D4:IsSameInstanceMember(a, b)
	if a == nil or b == nil then return false end
	if a.isPlayer or b.isPlayer then return a.isPlayer == b.isPlayer end
	return a.name == b.name
end

local function ShowGroupListRowTooltip(row)
	local member = row.member
	if member == nil then return end
	local host = row._d4List.host
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(member.name or "", row.r or 1, row.g or 1, row.b or 1)
	if row.hasPos then
		GameTooltip:AddLine(D4:Trans("LID_MAPCENTERMEMBER"), 0.25, 1, 0.25)
		GameTooltip:AddLine(D4:Trans(host.isFollowing(member) and "LID_MAPUNFOLLOWMEMBER" or "LID_MAPFOLLOWMEMBER"), 0.25, 1, 0.25)
	else
		local key = member.key or (member.name and strlower(member.name))
		local textKey = "LID_MAPNOPOSITION"
		if member.isPlayer then
			textKey = "LID_MAPNOPOSITIONSELF"
		elseif key ~= nil and GROUP.peers[key] ~= nil then
			textKey = "LID_MAPNOPOSITIONELSEWHERE"
		end
		GameTooltip:AddLine(D4:Trans(textKey), 0.65, 0.65, 0.65, true)
	end
	GameTooltip:Show()
end

local function HideGroupListRowTooltip(row)
	if GameTooltip ~= nil and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end

local function OnGroupListRowClick(row, button)
	local list = row._d4List
	local host = list.host
	if button == "RightButton" then
		if host.isFollowing(row.member) then
			host.setFollowing(nil)
		elseif row.hasPos then
			host.setFollowing(row.member)
		end
	else
		host.centerOn(row.member)
	end
	list:Update(true)
	if GameTooltip:IsOwned(row) then ShowGroupListRowTooltip(row) end
end

local function CreateGroupListRow(list)
	local row = CreateFrame("Button", nil, list)
	row._d4List = list
	row:SetHeight(20)
	row.bg = row:CreateTexture(nil, "BACKGROUND")
	row.bg:SetAllPoints()
	row.bg:SetColorTexture(0, 0, 0, 0.45)
	row:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
	row.pin = D4:CreateInstancePortraitPin(row, nil, 16)
	row.pin:SetPoint("LEFT", row, "LEFT", 3, 0)
	row.pin:Show()
	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.name:SetPoint("LEFT", row.pin, "RIGHT", 4, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:SetScript("OnClick", OnGroupListRowClick)
	row:SetScript("OnEnter", ShowGroupListRowTooltip)
	row:SetScript("OnLeave", HideGroupListRowTooltip)
	return row
end

local function UpdateGroupList(list, force)
	if not ENABLED then
		list:Hide()
		return
	end
	local now = GetTime()
	if not force and list.updatedAt ~= nil and now - list.updatedAt < 0.5 then return end
	list.updatedAt = now
	local host = list.host
	local count = D4:GetInstanceGroupMembers(list.members)
	if count < 1 then
		list:Hide()
		return
	end
	local width = 0
	for index, member in ipairs(list.members) do
		local row = list.rows[index]
		if row == nil then
			row = CreateGroupListRow(list)
			row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(index - 1) * 22)
			list.rows[index] = row
		end
		row.member = member
		row.hasPos = host.findPoint(member) ~= nil
		local color = member.class and (C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(member.class) or RAID_CLASS_COLORS and RAID_CLASS_COLORS[member.class])
		row.r, row.g, row.b = 1, 1, 1
		if color then row.r, row.g, row.b = color.r, color.g, color.b end
		D4:ApplyInstancePortraitPin(row.pin, member)
		row.name:SetText(member.name or "")
		if row.hasPos then
			row.name:SetTextColor(row.r, row.g, row.b)
			row:SetAlpha(1)
		else
			row.name:SetTextColor(0.55, 0.55, 0.55)
			row:SetAlpha(0.55)
		end
		if row.pin.portrait and row.pin.portrait.SetDesaturated then row.pin.portrait:SetDesaturated(not row.hasPos or member.dead == true) end
		if host.isFollowing(member) then
			row.bg:SetColorTexture(0.55, 0.42, 0.05, 0.7)
		else
			row.bg:SetColorTexture(0, 0, 0, 0.45)
		end
		width = math.max(width, math.ceil(row.name:GetStringWidth()) + 30)
		row:Show()
	end
	for index = count + 1, #list.rows do
		list.rows[index]:Hide()
	end
	for index = 1, count do
		list.rows[index]:SetWidth(width)
	end
	list:SetSize(width, count * 22 - 2)
	list:Show()
end

function D4:CreateInstanceGroupList(parent, level, host)
	local list = CreateFrame("Frame", nil, parent)
	list:SetPoint("LEFT", parent, "LEFT", 6, 0)
	list:SetSize(1, 1)
	if level ~= nil then list:SetFrameLevel(level) end
	list.host = host
	list.rows = {}
	list.members = {}
	list.Update = UpdateGroupList
	return list
end

function D4:HideInstanceGroupPins(layer)
	if layer == nil then return end
	for i = 1, #layer.pins do
		local pin = layer.pins[i]
		if pin ~= nil then
			HideGroupPinTooltip(pin)
			if pin:IsShown() then pin:Hide() end
			pin._d4X = nil
			pin._d4Y = nil
			pin._d4Px = nil
			pin._d4Py = nil
			pin._d4Rot = nil
		end
	end
	layer.activeCount = 0
end

function D4:UpdateInstanceGroupPins(layer, artTex, artKey, enabled)
	if layer == nil or artTex == nil or enabled == false then
		D4:HideInstanceGroupPins(layer)
		return 0
	end
	local bounds = reg.impl.GetArtBounds(artKey)
	if bounds == nil then
		D4:HideInstanceGroupPins(layer)
		return 0
	end
	local instID = bounds[1]
	reg.impl.NotifyGroupWatch(instID)
	local count = reg.impl.CollectGroupMembers(instID, grpScratch)
	if count == 0 then
		D4:HideInstanceGroupPins(layer)
		return 0
	end
	local dx = bounds[3] - bounds[2]
	local dy = bounds[5] - bounds[4]
	local aw = artTex:GetWidth() or 0
	local ah = artTex:GetHeight() or 0
	if dx <= 0 or dy <= 0 or aw <= 0 or ah <= 0 then
		D4:HideInstanceGroupPins(layer)
		return 0
	end
	local shown = 0
	for i = 1, count do
		local row = grpScratch[i]
		local u, v = D4:InstanceArtUV(bounds, row.x, row.y)
		if u >= -0.06 and u <= 1.06 and v >= -0.06 and v <= 1.06 then
			shown = shown + 1
			local pin = AcquireGroupPin(layer, shown)
			local ax = u * aw
			local ay = -v * ah
			if pin._d4X == nil or math.abs(ax - pin._d4X) > 0.05 or math.abs(ay - pin._d4Y) > 0.05 then
				pin._d4X = ax
				pin._d4Y = ay
				pin:ClearAllPoints()
				pin:SetPoint("CENTER", artTex, "TOPLEFT", ax, ay)
			end
			local rowFacing = row.facing
			if rowFacing ~= nil and bounds[6] ~= nil then row.facing = rowFacing + D4:InstanceArtFacingOffset(bounds, aw, ah) end
			ApplyGroupPinVisual(pin, row)
			row.facing = rowFacing
			if not pin:IsShown() then pin:Show() end
		end
	end
	for i = shown + 1, #layer.pins do
		local pin = layer.pins[i]
		if pin ~= nil then
			HideGroupPinTooltip(pin)
			if pin:IsShown() then pin:Hide() end
			pin._d4X = nil
			pin._d4Y = nil
		end
	end
	layer.activeCount = shown
	return shown
end

function D4:LayoutInstanceGroupPlanPins(layer, canvas, tileScale)
	if layer == nil or canvas == nil or tileScale == nil or tileScale <= 0 then return end
	for i = 1, layer.activeCount or 0 do
		local pin = layer.pins[i]
		if pin ~= nil and pin:IsShown() and pin._d4Px ~= nil and pin._d4Py ~= nil then
			local ax = pin._d4Px * tileScale
			local ay = -pin._d4Py * tileScale
			if pin._d4X == nil or math.abs(ax - pin._d4X) > 0.05 or math.abs(ay - pin._d4Y) > 0.05 then
				pin._d4X = ax
				pin._d4Y = ay
				pin:ClearAllPoints()
				pin:SetPoint("CENTER", canvas, "TOPLEFT", ax, ay)
			end
		end
	end
end

function D4:UpdateInstanceGroupPlanPins(layer, canvas, mapData, instID, tileScale, enabled)
	if layer == nil or canvas == nil or mapData == nil or instID == nil or tileScale == nil or tileScale <= 0 or enabled == false then
		D4:HideInstanceGroupPins(layer)
		return 0
	end
	if mapData.wx == nil or mapData.wy == nil or mapData.ps == nil then
		D4:HideInstanceGroupPins(layer)
		return 0
	end
	reg.impl.NotifyGroupWatch(instID)
	local count = reg.impl.CollectGroupMembers(instID, grpScratch)
	if count == 0 then
		D4:HideInstanceGroupPins(layer)
		return 0
	end
	local shown = 0
	for i = 1, count do
		local row = grpScratch[i]
		local px = (mapData.wy - row.y) * mapData.ps
		local py = (mapData.wx - row.x) * mapData.ps
		if px >= -48 and px <= (mapData.w + 48) and py >= -48 and py <= (mapData.h + 48) then
			shown = shown + 1
			local pin = AcquireGroupPin(layer, shown)
			pin._d4Px = px
			pin._d4Py = py
			local ax = px * tileScale
			local ay = -py * tileScale
			if pin._d4X == nil or math.abs(ax - pin._d4X) > 0.05 or math.abs(ay - pin._d4Y) > 0.05 then
				pin._d4X = ax
				pin._d4Y = ay
				pin:ClearAllPoints()
				pin:SetPoint("CENTER", canvas, "TOPLEFT", ax, ay)
			end
			ApplyGroupPinVisual(pin, row)
			if not pin:IsShown() then pin:Show() end
		end
	end
	for i = shown + 1, #layer.pins do
		local pin = layer.pins[i]
		if pin ~= nil then
			HideGroupPinTooltip(pin)
			if pin:IsShown() then pin:Hide() end
			pin._d4X = nil
			pin._d4Y = nil
			pin._d4Px = nil
			pin._d4Py = nil
		end
	end
	layer.activeCount = shown
	return shown
end

function D4:PrintInstancePositionStatus()
	local avail = reg.impl.IsAvailable()
	local phaseNames = {[0] = "idle", [1] = "acquiring", [2] = "tracking", [3] = "sleeping"}
	local pName = phaseNames[POS.phase] or tostring(POS.phase)
	local leaseList = {}
	for k in pairs(reg.leases) do leaseList[#leaseList + 1] = k end
	local peerCount = 0
	for _ in pairs(GROUP.peers) do peerCount = peerCount + 1 end
	local watchLeft = math.max(0, (GROUP.watchUntil or 0) - GetTime())
	local f = POS.fix
	if f.valid then
		self:INFO(format("InstancePos: avail=%s active=%s phase=%s inst=%s leases=[%s] xyz=(%.1f, %.1f, %.1f) res=%.2f confirmed=%s groupShare=%s peers=%d watch=%.0fs", tostring(avail), tostring(POS.active), pName, tostring(POS.instID), table.concat(leaseList, ","), f.x, f.y, f.zMed, f.residual, tostring(f.confirmed), tostring(GROUP.shareEnabled ~= false), peerCount, watchLeft))
	else
		self:INFO(format("InstancePos: avail=%s active=%s phase=%s inst=%s leases=[%s] (no fix) groupShare=%s peers=%d watch=%.0fs", tostring(avail), tostring(POS.active), pName, tostring(POS.instID), table.concat(leaseList, ","), tostring(GROUP.shareEnabled ~= false), peerCount, watchLeft))
	end
	local ids = {}
	for i = 1, #ST.anchors do ids[i] = tostring(ST.anchors[i].id) end
	self:INFO(format("InstancePos: anchors=[%s] std=%.2f ok=%d rejects=%d", table.concat(ids, ","), core.Std(), ST.ok, ST.rejects))
	if ST.lastError ~= nil then self:INFO("InstancePos error: " .. ST.lastError) end
end

function D4:IsInstanceCalibrating()
	return reg.impl.IsCalibrating ~= nil and reg.impl.IsCalibrating()
end

function D4:ToggleInstanceCalibration(store)
	local api = reg.impl
	if api.StartCalibration == nil then return end
	if api.IsCalibrating() then
		api.StopCalibration()
		self:INFO("InstanceCalib: off")
		return
	end
	local ok, reason = api.StartCalibration(store)
	if not ok then
		self:INFO("InstanceCalib: cannot start (" .. tostring(reason) .. ")")
		return
	end
	self:INFO(format("InstanceCalib: on (inst=%s). Stand still, open the dungeon map and Shift+Left-click exactly where you stand. Repeat at 3+ spots far apart (different corners).", tostring(select(8, GetInstanceInfo()))))
end

function D4:AddInstanceCalibrationPoint(artKey, u, v)
	local api = reg.impl
	if api.AddCalibrationPoint == nil then return end
	local result, reason = api.AddCalibrationPoint(artKey, u, v)
	if result == nil then
		self:INFO("InstanceCalib: point skipped (" .. tostring(reason) .. ")")
		return
	end
	self:INFO(format("InstanceCalib: point %d on %s world=(%.1f, %.1f) map=(%.3f, %.3f)", result.count, result.key, result.wx, result.wy, u, v))
	if result.flipped then
		self:INFO("InstanceCalib: map orientation does not match, check the clicked spots")
	elseif result.bounds ~= nil then
		local b = result.bounds
		self:INFO(format("InstanceCalib: [\"%s\"] = {%d, %.2f, %.2f, %.2f, %.2f} maxErr=%.1f yd", result.key, b[1], b[2], b[3], b[4], b[5], result.err or 0))
	else
		self:INFO("InstanceCalib: need more points spread across the map")
	end
end
