local addonName, D4 = ...
local VERSION = 34
local ENABLED = true
local AREAPOI_PIN = Enum and Enum.SuperTrackingMapPinType and Enum.SuperTrackingMapPinType.AreaPOI or 0
local TAXI_PIN = Enum and Enum.SuperTrackingMapPinType and Enum.SuperTrackingMapPinType.TaxiNode or 2
local TRACK = Enum and Enum.SuperTrackingType or {}
local ARROW_SIZE = 24
local POS_MAX_AGE = 5.0
local GROUP_PREFIX = "D4InstPos"
local GROUP_LEASE = "_D4GroupShare"
local TEX_POINTER = "Interface\\AddOns\\" .. addonName .. "\\shared\\InstanceMap\\player_pointer.blp"
local KF = {
	["vcap"] = 40,
	["rotation"] = 6,
	["bootMin"] = 3,
	["obsAge"] = 0.14,
	["bootAge"] = 0.40,
	["maxPxRms"] = 1.8,
	["confirmPx"] = 0.8,
	["confirmAfter"] = 2,
	["maxJump"] = 80,
	["jumpStrikes"] = 3,
	["loseAfter"] = 8,
	["refuseAfter"] = 3,
	["silentAfter"] = 10,
	["napAfter"] = 1.0,
	["napPing"] = 0.20,
	["napShiftPx"] = 1.5,
	["doubt"] = 8,
	["tickActive"] = 0,
	["tickNap"] = 0.15,
	["arrowDelay"] = 0.5,
	["headingSpeed"] = 1.2,
	["headingMaxAge"] = 2.5,
	["extrapolate"] = 0.12,
	["deadReckon"] = 2.5,
	["ratePrior"] = 2000,
	["clampedFresh"] = 0.6,
	["clampedHold"] = 3.0,
	["clampedRms"] = 0.5,
	["orbitStillW"] = 0.2,
	["orbitMoveW"] = 0.02,
	["orbitRateW"] = 50,
	["gainR0"] = 0.25,
	["covPx"] = 0.03,
	["weakCov"] = 9.0,
	["covCap"] = 3.0,
	["snapStill"] = 1.0,
	["snapStillAge"] = 0.8,
	["snapMove"] = 1.5,
	["oriRms"] = 4.0,
	["oriFresh"] = 0.6,
	["drMax"] = 20.0,
	["headHold"] = 10.0,
	["backRatio"] = 0.75,
	["drAfter"] = 0.4,
	["snapRest"] = 0.2,
	["scanStale"] = 0.25,
	["scanClip"] = 60,
	["weakGate"] = 8.0,
	["weakStrikes"] = 6,
	["junkCov"] = 400,
	["camSwing"] = 1.0,
	["dispTau"] = 0.12,
	["dispSnap"] = 12,
	["faceTau"] = 0.06,
	["sideMargin"] = 0.042,
	["bootCov"] = 50,
	["clampedWin"] = 0.07,
	["orbitPitchW"] = 2000,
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
		["pauseReason"] = nil,
		["markerHidden"] = false,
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
		["s"] = {0, 0, 0, 0, 0, 0},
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
		["trail"] = {},
		["headingT"] = 0,
		["lastZoom"] = nil,
		["rescanRejects"] = 0,
		["rescanWraps"] = 0,
		["saved"] = nil,
		["lastError"] = nil,
	}
end
local ST = reg.kf
if ST.diag == nil then
	ST.diag = {
		["logEnabled"] = false,
		["log"] = {},
		["lastReason"] = "init",
		["lastN"] = 0,
		["lastMode"] = 0,
		["lastRms"] = 0,
		["lastDist"] = 0,
		["lastFrameMs"] = 0,
		["hops"] = 0,
		["readsOk"] = 0,
		["readsClamped"] = 0,
		["readsInvalid"] = 0,
		["readsStale"] = 0,
		["readsBlocked"] = 0,
		["solvesOk"] = 0,
		["solvesFail"] = 0,
		["jumpsRejected"] = 0,
		["outranked"] = 0,
		["refused"] = 0,
		["rescans"] = 0,
		["lastPinID"] = nil,
		["lastPinActual"] = nil,
		["lastTopType"] = nil,
	}
end
local DIAG = ST.diag

local function DiagLog(msg)
	local rec = DIAG.rec
	if rec ~= nil and #rec < 12000 then rec[#rec + 1] = format("%.3f L %s", GetTime() - (DIAG.recT0 or 0), msg) end
	if not DIAG.logEnabled then return end
	local log = DIAG.log
	local t = GetTime()
	log[#log + 1] = format("[%.2f] %s", t % 1000, msg)
	if #log > 120 then table.remove(log, 1) end
end
local core = {
	["A"] = {},
	["M"] = {},
	["aug"] = {},
	["g"] = {0, 0, 0, 0, 0, 0, 0},
	["ju"] = {0, 0, 0, 0, 0, 0, 0},
	["jv"] = {0, 0, 0, 0, 0, 0, 0},
	["p"] = {0, 0, 0, 0, 0, 0, 0},
	["pTry"] = {0, 0, 0, 0, 0, 0, 0},
	["dp"] = {0, 0, 0, 0, 0, 0, 0},
	["pCov"] = {0, 0, 0, 0, 0, 0, 0},
	["covG"] = {{0, 0, 0, 0, 0, 0, 0}, {0, 0, 0, 0, 0, 0, 0}, {0, 0, 0, 0, 0, 0, 0}},
	["covX"] = {{0, 0, 0, 0, 0, 0, 0}, {0, 0, 0, 0, 0, 0, 0}, {0, 0, 0, 0, 0, 0, 0}},
	["covOut"] = {0, 0, 0, 0, 0, 0},
	["obsList"] = {},
	["cList"] = {},
	["visList"] = {},
	["ids"] = {},
	["idsFor"] = nil,
	["markerAlpha"] = {
		["Occluded"] = 0.6,
		["InRange"] = 1.0,
	},
}
for i = 1, 49 do
	core.A[i] = 0
	core.M[i] = 0
end
for i = 1, 56 do core.aug[i] = 0 end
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

function core.Rec(fmtStr, ...)
	local rec = DIAG.rec
	if rec == nil or #rec >= 12000 then return end
	rec[#rec + 1] = format("%.3f ", GetTime() - (DIAG.recT0 or 0)) .. format(fmtStr, ...)
end

function core.RecAnchor(a)
	local anchors = DIAG.recAnchors
	if DIAG.rec == nil or anchors == nil or a == nil then return end
	anchors[a.key] = a
end

function core.RecClamped(a, u, v)
	if DIAG.rec == nil then return end
	core.RecAnchor(a)
	core.Rec("C %d %.4f %.4f", a.key, u or -1, v or -1)
end

function core.DefaultEdgeK(w, f, v)
	local inset = (type(v) == "number" and v > 0 and v < 40) and v or 12.3077
	local hfovHalf = math.atan((w * 0.5) / f)
	local span = math.max(0.5, math.pi - hfovHalf + math.rad(2.0))
	return (w * 0.5 - inset) / span
end

function core.EdgeLearn(a, u, v, now, cx0, w, h, f, fov)
	local key = format("%.1f:%.1f:%s", w, h, tostring(fov))
	if ST.edgeKey ~= key then
		ST.edgeKey = key
		ST.edgeK, ST.edgeN, ST.edgeBad = nil, 0, 0
	end
	local camAge = now - (ST.camT or 0)
	if not ST.camOn or not ST.confirmed or (ST.rms or 9) > 0.5 or POS.moving or math.abs(ST.camWyaw or 0) > 0.6 or camAge > 0.15 then return end
	local yawNow = ST.camYaw + (ST.camWyaw or 0) * camAge
	local az = core.CamAzimuth(ST.camX, ST.camY, ST.camZ, yawNow, ST.camPitch, a)
	if math.abs(az) < math.rad(70) then return end
	local den = (az >= 0 and math.pi or -math.pi) - az
	if math.abs(den) < 0.3 then return end
	local k = (u - cx0) / den
	local baseK = core.DefaultEdgeK(w, f, v)
	if k <= 0 or math.abs(k - baseK) > baseK * 0.08 then return end
	if ST.edgeK == nil or (ST.edgeN or 0) == 0 then
		ST.edgeK, ST.edgeN, ST.edgeBad = k, 1, 0
	elseif math.abs(k - ST.edgeK) <= ST.edgeK * 0.008 then
		ST.edgeN = ST.edgeN + 1
		ST.edgeK = ST.edgeK + (k - ST.edgeK) / math.min(ST.edgeN, 50)
		ST.edgeBad = math.max(0, (ST.edgeBad or 0) - 1)
		if ST.edgeN == 3 then core.Rec("E %.5f", ST.edgeK) end
	else
		ST.edgeBad = (ST.edgeBad or 0) + 1
		if ST.edgeBad > 4 and ST.edgeBad > ST.edgeN then ST.edgeK, ST.edgeN, ST.edgeBad = k, 1, 0 end
	end
end

function core.AddEdgeProbes(list, pool)
	if ST.edgeProbe == nil then ST.edgeProbe = {} end
	wipe(ST.edgeProbe)
	if (ST.edgeN or 0) >= 3 or POS.moving or not ST.confirmed or not ST.camOn then return end
	local picked = 0
	for i = 1, #pool do
		if picked >= 2 then break end
		local a = pool[i]
		local az = core.CamAzimuth(ST.camX, ST.camY, ST.camZ, ST.camYaw, ST.camPitch, a)
		local aa = math.abs(az)
		if aa > math.rad(100) and aa < math.rad(160) and (picked == 0 or (az > 0) ~= (ST.edgeProbeSide == true)) then
			list[#list + 1] = a
			ST.edgeProbe[a.key] = true
			ST.edgeProbeSide = az > 0
			picked = picked + 1
		end
	end
end

function core.ClampedOK(now)
	return ST.on and ST.confirmed and ST.camYaw ~= nil and (now - (ST.camT or 0) < KF.clampedHold or now - (ST.t or 0) < KF.drMax)
end

function core.PlayerPrior(now)
	local s = ST.s
	local dr = ST.dr
	local dtS = math.max(0, math.min(KF.drAfter, now - (ST.t or now)))
	if dr ~= nil and (dr[1] ~= 0 or dr[2] ~= 0) then return s[1] + s[4] * dtS + dr[1], s[2] + s[5] * dtS + dr[2], s[3] + dr[3] end
	return s[1] + s[4] * dtS, s[2] + s[5] * dtS, s[3]
end

function core.ClampedErr(r, cx, cy, cz, yaw, pitch, cx0, cy0, f)
	local cp, sp = math.cos(pitch), math.sin(pitch)
	local cya, sya = math.cos(yaw), math.sin(yaw)
	local a = r.a
	local dx, dy, dz = a.x - cx, a.y - cy, a.z - cz
	local df = dx * cp * cya + dy * cp * sya + dz * sp
	local dr = dx * sya - dy * cya
	if r.kind == "B" then
		local az = math.atan2(dr, df)
		if math.abs(az) < math.rad(60) then return nil end
		return cx0 + r.k * ((az >= 0 and math.pi or -math.pi) - az) - r.u
	end
	if df <= 5 then return nil end
	local inv = f / df
	local su = dr * inv
	local sv = (-dx * sp * cya - dy * sp * sya + dz * cp) * inv
	local mx, my = r.u - cx0, r.v - cy0
	if su * mx + sv * my <= 0 then return nil end
	return (su * my - sv * mx) / math.max(1, math.sqrt(su * su + sv * sv))
end

function core.ScanCost(rs, k, px, py, pz, dist, yaw, pitch, cx0, cy0, f, wyaw, tMid, clip)
	local cUse = clip or KF.scanClip
	local c2 = cUse * cUse
	local wy = wyaw or 0
	local cp = math.cos(pitch)
	local sp = math.sin(pitch)
	local cost, inl = 0, 0
	local cx, cy, cz
	if wy == 0 then
		cx, cy, cz = px - dist * cp * math.cos(yaw), py - dist * cp * math.sin(yaw), pz - dist * sp
	end
	for i = 1, k do
		local r = rs[i]
		local y = wy ~= 0 and (yaw + wy * (r.t - tMid)) or yaw
		if wy ~= 0 then
			cx, cy, cz = px - dist * cp * math.cos(y), py - dist * cp * math.sin(y), pz - dist * sp
		end
		local e = core.ClampedErr(r, cx, cy, cz, y, pitch, cx0, cy0, f)
		if e ~= nil and e * e < c2 then
			cost = cost + e * e
			inl = inl + 1
		else
			cost = cost + c2
		end
	end
	return cost, inl
end

function core.ScanYaw(now, maxAge, cx0, cy0, f)
	local rs, k = core.scanList, 0
	for _, r in pairs(ST.cobs) do
		if now - r.t <= maxAge then
			k = k + 1
			rs[k] = r
		end
	end
	if k < 4 then return nil end
	for i = 2, k do
		local cur = rs[i]
		local j = i - 1
		while j >= 1 and rs[j].t < cur.t do
			rs[j + 1] = rs[j]
			j = j - 1
		end
		rs[j + 1] = cur
	end
	if k > 8 then k = 8 end
	local tTop = rs[1].t
	local recent = 0
	for i = 1, k do
		if tTop - rs[i].t <= KF.clampedWin then
			recent = recent + 1
		else
			break
		end
	end
	if recent >= 5 then k = recent end
	local tMid = (rs[1].t + rs[k].t) * 0.5
	local px, py, pz = core.PlayerPrior(now)
	local dist = math.max(1, core.GetCameraZoomSafe() - (ST.camE or 0))
	local p0 = ST.refPitch or ST.camPitch or -0.3
	local coarseClip = KF.scanClip * 2.5
	local bestC, bestY, bestP = 1e18, nil, p0
	for pi = -1, 1 do
		local pitch = math.max(-1.45, math.min(1.2, p0 + pi * 0.15))
		for yi = 0, 71 do
			local yaw = yi * math.pi / 36
			local c = core.ScanCost(rs, k, px, py, pz, dist, yaw, pitch, cx0, cy0, f, 0, tMid, coarseClip)
			if c < bestC then bestC, bestY, bestP = c, yaw, pitch end
		end
	end
	local y0, bestWy = bestY, 0
	bestC = 1e18
	local rates = {0, -2.5, 2.5, -5.0, 5.0}
	for ri = 1, #rates do
		local wy = rates[ri]
		for yi = -5, 5 do
			local yaw = y0 + yi * math.pi / 180
			local c = core.ScanCost(rs, k, px, py, pz, dist, yaw, bestP, cx0, cy0, f, wy, tMid, KF.scanClip)
			if c < bestC then bestC, bestY, bestWy = c, yaw, wy end
		end
	end
	local _, inl = core.ScanCost(rs, k, px, py, pz, dist, bestY, bestP, cx0, cy0, f, bestWy, tMid, KF.scanClip)
	local yawTop = bestY + bestWy * (tTop - tMid)
	return yawTop, bestP, inl, px, py, pz, dist, bestWy, tTop
end
core.scanList = {}

function core.AddClampedObs(a, u, v, now)
	if ST.cobs == nil then ST.cobs = {} end
	ST.cobs[a.key] = nil
	if u == nil then return false end
	local cx0, _, f, w, h, fov = core.CameraMetrics()
	if cx0 == nil then return false end
	local sidePad = math.max(40, w * KF.sideMargin)
	if u <= sidePad or u >= w - sidePad then return false end
	local kind = nil
	local kUse = nil
	if v >= -2 and v <= 40 then
		core.EdgeLearn(a, u, v, now, cx0, w, h, f, fov)
		kind = "B"
		kUse = (ST.edgeN or 0) >= 3 and ST.edgeK or core.DefaultEdgeK(w, f, v)
	elseif v >= h - 40 and v <= h + 2 then
		kind = "T"
	end
	if kind == nil or not core.ClampedOK(now) then return false end
	local r = {}
	ST.cobs[a.key] = r
	r.a, r.u, r.v, r.t, r.kind, r.k = a, u, v, now, kind, kUse
	r.zoom = core.GetCameraZoomSafe()
	return true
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

function core.SolveN(A, g, n, out)
	local aug = core.aug
	local cols = n + 1
	for r = 0, n - 1 do
		local ra = r * n
		local rg = r * cols
		for c = 1, n do
			aug[rg + c] = A[ra + c]
		end
		aug[rg + cols] = g[r + 1]
	end
	for c = 1, n do
		local pivRow, pivAbs = c, math.abs(aug[(c - 1) * cols + c])
		for r = c + 1, n do
			local v = math.abs(aug[(r - 1) * cols + c])
			if v > pivAbs then
				pivRow = r
				pivAbs = v
			end
		end
		if pivAbs < 1e-16 then return false end
		if pivRow ~= c then
			local r1, r2 = (c - 1) * cols, (pivRow - 1) * cols
			for k = 1, cols do
				aug[r1 + k], aug[r2 + k] = aug[r2 + k], aug[r1 + k]
			end
		end
		local r1 = (c - 1) * cols
		local piv = aug[r1 + c]
		for r = 1, n do
			if r ~= c then
				local r2 = (r - 1) * cols
				local fac = aug[r2 + c] / piv
				if fac ~= 0 then
					for k = c, cols do
						aug[r2 + k] = aug[r2 + k] - fac * aug[r1 + k]
					end
				end
			end
		end
	end
	for i = 1, n do
		local v = aug[(i - 1) * cols + cols] / aug[(i - 1) * cols + i]
		if v ~= v or math.abs(v) > 1e12 then return false end
		out[i] = v
	end
	return true
end

function core.CVarNumber(name, default)
	local raw = nil
	if C_CVar ~= nil and C_CVar.GetCVar ~= nil then
		local ok, v = pcall(C_CVar.GetCVar, name)
		if ok then raw = v end
	elseif GetCVar ~= nil then
		local ok, v = pcall(GetCVar, name)
		if ok then raw = v end
	end
	return tonumber(raw) or default
end

function core.GetCameraFov()
	local raw = nil
	if C_CVar ~= nil and C_CVar.GetCVar ~= nil then
		local ok, v = pcall(C_CVar.GetCVar, "cameraFov")
		if ok then raw = v end
	elseif GetCVar ~= nil then
		local ok, v = pcall(GetCVar, "cameraFov")
		if ok then raw = v end
	end
	local fov = tonumber(raw)
	if fov == nil or fov < 40 or fov > 120 then fov = 90 end
	return fov
end

function core.SafeScale(frame)
	if frame == nil or frame.GetEffectiveScale == nil then return nil end
	local ok, s = pcall(frame.GetEffectiveScale, frame)
	if not ok or IsSecret(s) or type(s) ~= "number" or s ~= s or s <= 0 then return nil end
	return s
end

function core.ViewRect()
	local uiScale = core.SafeScale(UIParent)
	if uiScale ~= nil and WorldFrame ~= nil and WorldFrame.GetLeft ~= nil and WorldFrame.GetBottom ~= nil and WorldFrame.GetWidth ~= nil and WorldFrame.GetHeight ~= nil then
		local wfScale = core.SafeScale(WorldFrame)
		if wfScale ~= nil then
			local okL, left = pcall(WorldFrame.GetLeft, WorldFrame)
			local okB, bottom = pcall(WorldFrame.GetBottom, WorldFrame)
			local okW, w = pcall(WorldFrame.GetWidth, WorldFrame)
			local okH, h = pcall(WorldFrame.GetHeight, WorldFrame)
			if okL and okB and okW and okH and not IsSecret(left) and not IsSecret(bottom) and not IsSecret(w) and not IsSecret(h) and type(left) == "number" and type(bottom) == "number" and type(w) == "number" and type(h) == "number" and left == left and bottom == bottom and w == w and h == h and w > 10 and h > 10 then
				local ratio = wfScale / uiScale
				local vw, vh = w * ratio, h * ratio
				if vw > 10 and vh > 10 then return left * ratio, bottom * ratio, vw, vh, uiScale end
			end
		end
	end
	if GetScreenWidth == nil or GetScreenHeight == nil then return nil end
	local w, h = GetScreenWidth(), GetScreenHeight()
	if IsSecret(w) or IsSecret(h) or type(w) ~= "number" or type(h) ~= "number" or w ~= w or h ~= h or w <= 10 or h <= 10 then return nil end
	return 0, 0, w, h, uiScale
end

function core.CameraMetrics()
	local _, _, w, h = core.ViewRect()
	if w == nil then return nil end
	local fov = core.GetCameraFov()
	local fKey = format("%.2f:%s", w / h, tostring(fov))
	local f = nil
	if ST.fScale ~= nil and ST.fScaleFov == fKey then
		f = h * ST.fScale
	else
		local vfovRad = math.rad(fov * 0.6)
		f = h / (2 * math.tan(vfovRad * 0.5))
	end
	return w * 0.5, h * 0.5, f, w, h, fov
end

function core.GetCameraZoomSafe()
	if GetCameraZoom == nil then return 0 end
	local ok, z = pcall(GetCameraZoom)
	if not ok or IsSecret(z) or type(z) ~= "number" or z ~= z or z < 0 then return 0 end
	return z
end

function core.ProjectPoint(cx, cy, cz, yaw, pitch, cx0, cy0, f, x, y, z)
	local cp, sp = math.cos(pitch), math.sin(pitch)
	local cya, sya = math.cos(yaw), math.sin(yaw)
	local dx, dy, dz = x - cx, y - cy, z - cz
	local df = dx * cp * cya + dy * cp * sya + dz * sp
	if df <= 5 then return nil, nil, df end
	local dr = dx * sya - dy * cya
	local du = -dx * sp * cya - dy * sp * sya + dz * cp
	return cx0 + f * dr / df, cy0 + f * du / df, df
end

function core.EvalCost(list, n, p, cx0, cy0, fUse, tRef, mode, prior)
	local cx, cy, cz, yaw0, pitch0 = p[1], p[2], p[3], p[4], p[5]
	local wyaw = (mode == 1 or mode == 3) and p[6] or 0
	local wpitch = mode == 3 and p[7] or 0
	local cost = 0
	for i = 1, n do
		local r = list[i]
		local a = r.a
		local dt = r.t - tRef
		local yaw = wyaw ~= 0 and (yaw0 + wyaw * dt) or yaw0
		local pitch = wpitch ~= 0 and (pitch0 + wpitch * dt) or pitch0
		local cp, sp = math.cos(pitch), math.sin(pitch)
		local cya, sya = math.cos(yaw), math.sin(yaw)
		local fx, fy, fz = cp * cya, cp * sya, sp
		local rx, ry = sya, -cya
		local ux, uy, uz = -sp * cya, -sp * sya, cp
		local dx, dy, dz = a.x - cx - (r.ox or 0), a.y - cy - (r.oy or 0), a.z - cz - (r.oz or 0)
		local df = dx * fx + dy * fy + dz * fz
		local kind = r.kind
		if kind == nil then
			if df <= 5 then return nil end
			local inv = fUse / df
			local eu = (cx0 + (dx * rx + dy * ry) * inv) - r.u
			local ev = (cy0 + (dx * ux + dy * uy + dz * uz) * inv) - r.v
			cost = cost + eu * eu + ev * ev
		elseif kind == "B" then
			local az = math.atan2(dx * rx + dy * ry, df)
			local e = cx0 + r.k * ((az >= 0 and math.pi or -math.pi) - az) - r.u
			cost = cost + e * e
		elseif df > 5 then
			local inv = fUse / df
			local su = (dx * rx + dy * ry) * inv
			local sv = (dx * ux + dy * uy + dz * uz) * inv
			local mx, my = r.u - cx0, r.v - cy0
			local e = (su * my - sv * mx) / math.max(1, math.sqrt(su * su + sv * sv))
			cost = cost + e * e
		end
	end
	if prior ~= nil then
		local wx, wz = prior.wxy, prior.wz
		local dpx, dpy, dpz = cx - prior.x, cy - prior.y, cz - prior.z
		cost = cost + wx * (dpx * dpx + dpy * dpy) + wz * dpz * dpz
		if prior.w5 ~= nil then
			local dp5 = p[5] - prior.v5
			cost = cost + prior.w5 * dp5 * dp5
		end
		if prior.w6 ~= nil and (mode == 1 or mode == 3) then
			local dw = p[6] - prior.v6
			cost = cost + prior.w6 * dw * dw
		end
	end
	return cost
end

function core.CamAzimuth(cx, cy, cz, yaw, pitch, a)
	local cp, sp = math.cos(pitch), math.sin(pitch)
	local cya, sya = math.cos(yaw), math.sin(yaw)
	local dx, dy, dz = a.x - cx, a.y - cy, a.z - cz
	local df = dx * cp * cya + dy * cp * sya + dz * sp
	local dr = dx * sya - dy * cya
	local du = -dx * sp * cya - dy * sp * sya + dz * cp
	return math.atan2(dr, df), df, dr, du
end

function core.Components(list, n)
	local c = 0
	for i = 1, n do c = c + (list[i].kind ~= nil and 1 or 2) end
	return c
end

function core.AccumNormal(list, n, p, cx0, cy0, fUse, tRef, mode, prior)
	local dim = mode == 3 and 7 or ((mode == 1 or mode == 2) and 6 or 5)
	local A, g, ju, jv = core.A, core.g, core.ju, core.jv
	for i = 1, dim * dim do A[i] = 0 end
	for i = 1, dim do g[i] = 0 end
	local cx, cy, cz, yaw0, pitch0 = p[1], p[2], p[3], p[4], p[5]
	local wyaw = (mode == 1 or mode == 3) and p[6] or 0
	local wpitch = mode == 3 and p[7] or 0
	local cost = 0
	for i = 1, n do
		local r = list[i]
		local a = r.a
		local dt = r.t - tRef
		local yaw = wyaw ~= 0 and (yaw0 + wyaw * dt) or yaw0
		local pitch = wpitch ~= 0 and (pitch0 + wpitch * dt) or pitch0
		local cp, sp = math.cos(pitch), math.sin(pitch)
		local cya, sya = math.cos(yaw), math.sin(yaw)
		local fx, fy, fz = cp * cya, cp * sya, sp
		local rx, ry = sya, -cya
		local ux, uy, uz = -sp * cya, -sp * sya, cp
		local dx, dy, dz = a.x - cx - (r.ox or 0), a.y - cy - (r.oy or 0), a.z - cz - (r.oz or 0)
		local df = dx * fx + dy * fy + dz * fz
		local kind = r.kind
		if kind == nil and df <= 5 then return nil end
		if kind == "B" or df > 5 then
			local dr = dx * rx + dy * ry
			local du = dx * ux + dy * uy + dz * uz
			local eu, ev
			if kind == "B" then
				local q = math.max(dr * dr + df * df, 1e-6)
				local az = math.atan2(dr, df)
				local kq = -r.k / q
				eu = cx0 + r.k * ((az >= 0 and math.pi or -math.pi) - az) - r.u
				ev = 0
				ju[1] = kq * (dr * fx - df * rx)
				ju[2] = kq * (dr * fy - df * ry)
				ju[3] = kq * (dr * fz)
				ju[4] = kq * (df * (dx * cya + dy * sya) + cp * dr * dr)
				ju[5] = kq * (-dr * du)
				for d = 1, 5 do jv[d] = 0 end
				ju[6], jv[6], ju[7], jv[7] = 0, 0, 0, 0
				if mode == 1 or mode == 3 then
					ju[6] = ju[4] * dt
					if mode == 3 then ju[7] = ju[5] * dt end
				end
				cost = cost + eu * eu
			else
				local inv = 1 / df
				local su = fUse * dr * inv
				local sv = fUse * du * inv
				local drYaw = cp * df - sp * du
				ju[1] = (-fUse * rx + su * fx) * inv
				ju[2] = (-fUse * ry + su * fy) * inv
				ju[3] = (su * fz) * inv
				ju[4] = (fUse * drYaw + su * cp * dr) * inv
				ju[5] = (-su * du) * inv
				jv[1] = (-fUse * ux + sv * fx) * inv
				jv[2] = (-fUse * uy + sv * fy) * inv
				jv[3] = (-fUse * uz + sv * fz) * inv
				jv[4] = (fUse * sp * dr + sv * cp * dr) * inv
				jv[5] = (-fUse * df - sv * du) * inv
				if mode == 1 or mode == 3 then
					ju[6] = ju[4] * dt
					jv[6] = jv[4] * dt
					if mode == 3 then
						ju[7] = ju[5] * dt
						jv[7] = jv[5] * dt
					end
				elseif mode == 2 then
					ju[6] = dr * inv
					jv[6] = du * inv
				end
				if kind == "T" then
					local mx, my = r.u - cx0, r.v - cy0
					local ns = 1 / math.max(1, math.sqrt(su * su + sv * sv))
					eu = (su * my - sv * mx) * ns
					ev = 0
					for d = 1, dim do
						ju[d] = (ju[d] * my - jv[d] * mx) * ns
						jv[d] = 0
					end
					cost = cost + eu * eu
				else
					eu = (cx0 + su) - r.u
					ev = (cy0 + sv) - r.v
					cost = cost + eu * eu + ev * ev
				end
			end
			for aIdx = 1, dim do
				local jua, jva = ju[aIdx], jv[aIdx]
				g[aIdx] = g[aIdx] - (jua * eu + jva * ev)
				local row = (aIdx - 1) * dim
				for bIdx = aIdx, dim do
					A[row + bIdx] = A[row + bIdx] + jua * ju[bIdx] + jva * jv[bIdx]
				end
			end
		end
	end
	for aIdx = 1, dim do
		local row = (aIdx - 1) * dim
		for bIdx = 1, aIdx - 1 do
			A[row + bIdx] = A[(bIdx - 1) * dim + aIdx]
		end
	end
	if prior ~= nil then
		local wx, wz = prior.wxy, prior.wz
		A[1] = A[1] + wx
		A[dim + 2] = A[dim + 2] + wx
		A[2 * dim + 3] = A[2 * dim + 3] + wz
		g[1] = g[1] - wx * (cx - prior.x)
		g[2] = g[2] - wx * (cy - prior.y)
		g[3] = g[3] - wz * (cz - prior.z)
		local dpx, dpy, dpz = cx - prior.x, cy - prior.y, cz - prior.z
		cost = cost + wx * (dpx * dpx + dpy * dpy) + wz * dpz * dpz
		if prior.w5 ~= nil then
			local dp5 = p[5] - prior.v5
			A[4 * dim + 5] = A[4 * dim + 5] + prior.w5
			g[5] = g[5] - prior.w5 * dp5
			cost = cost + prior.w5 * dp5 * dp5
		end
		if prior.w6 ~= nil and (mode == 1 or mode == 3) then
			local dw = p[6] - prior.v6
			A[5 * dim + 6] = A[5 * dim + 6] + prior.w6
			g[6] = g[6] - prior.w6 * dw
			cost = cost + prior.w6 * dw * dw
		end
	end
	return cost
end

function core.FitPnP(list, n, cx, cy, cz, yaw, pitch, cx0, cy0, fInit, tRef, mode, p6Init, prior, p7Init)
	local dim = mode == 3 and 7 or ((mode == 1 or mode == 2) and 6 or 5)
	local p, pTry, dp, A, M, g = core.p, core.pTry, core.dp, core.A, core.M, core.g
	p[1], p[2], p[3], p[4], p[5] = cx, cy, cz, yaw, pitch
	p[6] = mode == 2 and fInit or ((mode == 1 or mode == 3) and (p6Init or 0) or 0)
	p[7] = mode == 3 and (p7Init or 0) or 0
	local fCur = mode == 2 and p[6] or fInit
	local cost = core.AccumNormal(list, n, p, cx0, cy0, fCur, tRef, mode, prior)
	if cost == nil then return nil end
	local lam = 1e-2
	for _ = 1, 30 do
		local moved = false
		for _ = 1, 10 do
			for i = 1, dim * dim do M[i] = A[i] end
			for d = 1, dim do
				local idx = (d - 1) * dim + d
				M[idx] = M[idx] + lam * math.max(A[idx], 1e-6)
			end
			if core.SolveN(M, g, dim, dp) then
				for d = 1, dim do pTry[d] = p[d] + dp[d] end
				if dim < 6 then pTry[6] = 0 end
				if dim < 7 then pTry[7] = 0 end
				local fTry = mode == 2 and pTry[6] or fInit
				local okRange = math.abs(pTry[5]) < 1.54 and fTry > 100 and fTry < 10000 and (mode ~= 1 or math.abs(pTry[6]) < 12) and (mode ~= 3 or (math.abs(pTry[6]) < 12 and math.abs(pTry[7]) < 6))
				local nc = okRange and core.EvalCost(list, n, pTry, cx0, cy0, fTry, tRef, mode, prior) or nil
				if nc ~= nil and nc < cost then
					local stepMag = dp[1] * dp[1] + dp[2] * dp[2] + dp[3] * dp[3] + 1e4 * (dp[4] * dp[4] + dp[5] * dp[5])
					for d = 1, dim do p[d] = pTry[d] end
					fCur = fTry
					cost = nc
					lam = math.max(lam * 0.25, 1e-8)
					moved = stepMag > 1e-6
					break
				end
			end
			lam = lam * 8
			if lam > 1e10 then break end
		end
		if not moved then break end
		cost = core.AccumNormal(list, n, p, cx0, cy0, fCur, tRef, mode, prior)
		if cost == nil then return nil end
	end
	if math.abs(p[1]) > 25000 or math.abs(p[2]) > 25000 or math.abs(p[3]) > 6000 then return nil end
	local pixCost = core.EvalCost(list, n, p, cx0, cy0, fCur, tRef, mode, nil)
	if pixCost == nil then return nil end
	local rms = math.sqrt(pixCost / core.Components(list, n))
	return p[1], p[2], p[3], p[4], p[5], rms, p[6], p[7]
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

function core.GetPlayerSpeedSafe()
	if GetUnitSpeed ~= nil then
		local ok, s, runSpd, _, swimSpd = pcall(GetUnitSpeed, "player")
		if ok and not IsSecret(s) and type(s) == "number" and s == s and s >= 0 then
			local ref = nil
			local swimming = false
			if IsSwimming ~= nil then
				local okSw, sw = pcall(IsSwimming)
				if okSw and not IsSecret(sw) and sw == true then swimming = true end
			end
			local cand = swimming and swimSpd or runSpd
			if not IsSecret(cand) and type(cand) == "number" and cand == cand and cand > 0.5 then ref = cand end
			return s, ref
		end
	end
	return POS.moving and 7 or 0, nil
end

function core.InInstanceBounds(instID, x, y)
	if instID == nil then return true end
	if ST.instBoxID ~= instID then
		ST.instBoxID = instID
		local minX, maxX, minY, maxY = 1e18, -1e18, 1e18, -1e18
		local found = false
		local sources = {reg.calib ~= nil and reg.calib.art or nil, reg.data ~= nil and reg.data.art or nil}
		for i = 1, 2 do
			local art = sources[i]
			if art ~= nil then
				for _, b in pairs(art) do
					if type(b) == "table" and b[1] == instID and type(b[5]) == "number" then
						minX = math.min(minX, b[2], b[3])
						maxX = math.max(maxX, b[2], b[3])
						minY = math.min(minY, b[4], b[5])
						maxY = math.max(maxY, b[4], b[5])
						found = true
					end
				end
			end
		end
		ST.instBox = found and {minX - 250, maxX + 250, minY - 250, maxY + 250} or false
	end
	local box = ST.instBox
	if not box then return true end
	return x >= box[1] and x <= box[2] and y >= box[3] and y <= box[4]
end

function core.BuildPool()
	local pool = ST.pool
	if pool == nil then
		pool = {}
		ST.pool = pool
	else
		wipe(pool)
	end
	if reg.data == nil then return end
	local own = core.FactionBit()
	local cx, cy = core.Center(POS.instID)
	local buckets = {}
	for i = 1, 16 do buckets[i] = {} end
	local function AddAnchor(kind, id, x, y, z)
		local key = kind * 100000 + id
		if ST.refused[key] then return end
		local ang = math.atan2(y - cy, x - cx)
		local b = math.floor(((ang + math.pi) / (2 * math.pi)) * 16) % 16 + 1
		local list = buckets[b]
		list[#list + 1] = {
			["key"] = key,
			["kind"] = kind,
			["id"] = id,
			["x"] = x,
			["y"] = y,
			["z"] = z,
			["az"] = ang,
			["misses"] = 0,
		}
	end
	local nodes = reg.data.nodes
	if type(nodes) == "table" then
		local ids = core.ids
		if core.idsFor ~= nodes then
			wipe(ids)
			for id in pairs(nodes) do ids[#ids + 1] = id end
			table.sort(ids)
			core.idsFor = nodes
		end
		for i = 1, #ids do
			local id = ids[i]
			local node = nodes[id]
			local nf = node[4] or 3
			if nf == 3 or nf == own then AddAnchor(TAXI_PIN, id, node[1], node[2], node[3]) end
		end
	end
	local pois = reg.data.pois
	if type(pois) == "table" then
		local pids = core.poiIds
		if pids == nil then
			pids = {}
			core.poiIds = pids
		end
		if core.poiIdsFor ~= pois then
			wipe(pids)
			for id in pairs(pois) do pids[#pids + 1] = id end
			table.sort(pids)
			core.poiIdsFor = pois
		end
		for i = 1, #pids do
			local id = pids[i]
			local p = pois[id]
			AddAnchor(AREAPOI_PIN, id, p[1], p[2], p[3])
		end
	end
	local order = {1, 9, 5, 13, 3, 11, 7, 15, 2, 10, 6, 14, 4, 12, 8, 16}
	local idx = 1
	local added = true
	while added do
		added = false
		for oi = 1, 16 do
			local b = buckets[order[oi]]
			if b[idx] ~= nil then
				pool[#pool + 1] = b[idx]
				added = true
			end
		end
		idx = idx + 1
	end
end

function core.SameAnchorSet(a, b)
	if a == nil or b == nil or #a ~= #b or #a == 0 then return false end
	for i = 1, #a do
		local k = a[i].key
		local found = false
		for j = 1, #b do
			if b[j].key == k then
				found = true
				break
			end
		end
		if not found then return false end
	end
	return true
end

function core.BuildRescanList(pool)
	local list = {}
	if pool == nil or #pool == 0 then return list end
	if ST.camYaw == nil then
		for i = 1, #pool do list[i] = pool[i] end
		return list
	end
	local rx, ry, rz
	if ST.on then
		rx, ry, rz = ST.s[1], ST.s[2], ST.s[3]
	else
		rx, ry, rz = core.Center(POS.instID)
	end
	local camYaw = ST.camYaw
	local fwd, secBest, rest = {}, {}, {}
	for i = 1, #pool do
		local a = pool[i]
		local dx, dy, dz = a.x - rx, a.y - ry, a.z - rz
		local dh = math.sqrt(dx * dx + dy * dy)
		local el = dz / math.max(1, dh)
		local az = math.atan2(dy, dx)
		local da = math.abs(math.atan2(math.sin(az - camYaw), math.cos(az - camYaw)))
		local sec = math.floor(((az + math.pi) / (2 * math.pi)) * 16) % 16 + 1
		local curBest = secBest[sec]
		if curBest == nil or el < curBest.el then
			secBest[sec] = {["a"] = a, ["el"] = el}
		end
		if da <= 1.40 then
			fwd[#fwd + 1] = {["a"] = a, ["el"] = el, ["da"] = da}
		else
			rest[#rest + 1] = a
		end
	end
	table.sort(fwd, function(a, b)
		if math.abs(a.el - b.el) > 0.015 then return a.el < b.el end
		return a.da < b.da
	end)
	local secList = {}
	local order = {1, 9, 5, 13, 3, 11, 7, 15, 2, 10, 6, 14, 4, 12, 8, 16}
	for i = 1, 16 do
		local item = secBest[order[i]]
		if item ~= nil then secList[#secList + 1] = item.a end
	end
	local seen = {}
	local fi, si = 1, 1
	while fi <= #fwd or si <= #secList do
		local added = 0
		while fi <= #fwd and added < 3 do
			local a = fwd[fi].a
			fi = fi + 1
			if not seen[a.key] then
				seen[a.key] = true
				list[#list + 1] = a
				added = added + 1
			end
		end
		local sAdded = 0
		while si <= #secList and sAdded < 2 do
			local a = secList[si]
			si = si + 1
			if not seen[a.key] then
				seen[a.key] = true
				list[#list + 1] = a
				sAdded = sAdded + 1
			end
		end
	end
	for i = 1, #rest do
		local a = rest[i]
		if not seen[a.key] then
			seen[a.key] = true
			list[#list + 1] = a
		end
	end
	return list
end

function core.ChooseVisible(now)
	local pool = ST.pool
	if pool == nil or #pool == 0 then core.BuildPool() end
	pool = ST.pool
	local prevAnchors = ST.anchors
	local list = {}
	ST.selectT = now or GetTime()
	ST.selectYaw = ST.camYaw
	ST.selectPitch = ST.camPitch
	ST.needReselect = false
	if pool == nil or #pool == 0 then
		ST.anchors = list
		ST.cur = 0
		return
	end
	if not ST.camOn then
		ST.anchors = core.BuildRescanList(pool)
		ST.cur = 0
		return
	end
	local cx0, cy0, f, w, h = core.CameraMetrics()
	if cx0 == nil then
		ST.anchors = core.BuildRescanList(pool)
		ST.cur = 0
		return
	end
	local vis = core.visList
	wipe(vis)
	local marginU, marginV = w * 0.435, h * 0.46
	for i = 1, #pool do
		local a = pool[i]
		local pu, pv, df = core.ProjectPoint(ST.camX, ST.camY, ST.camZ, ST.camYaw, ST.camPitch, cx0, cy0, f, a.x, a.y, a.z)
		if pu ~= nil and math.abs(pu - cx0) < marginU and math.abs(pv - cy0) < marginV then
			vis[#vis + 1] = {
				["a"] = a,
				["u"] = pu,
				["v"] = pv,
				["df"] = df,
				["taken"] = false,
			}
		end
	end
	core.Rec("V %d %d", #vis, #pool)
	if #vis >= KF.bootMin then
		local topSafe = h * 0.90
		local function TakeExtreme(cmp, pred)
			local best = nil
			for i = 1, #vis do
				local c = vis[i]
				if not c.taken and (pred == nil or pred(c)) and (best == nil or cmp(c, best)) then best = c end
			end
			if best == nil and pred ~= nil then
				for i = 1, #vis do
					local c = vis[i]
					if not c.taken and (best == nil or cmp(c, best)) then best = c end
				end
			end
			if best ~= nil then
				best.taken = true
				list[#list + 1] = best.a
			end
		end
		local function BelowTop(c) return c.v < topSafe end
		TakeExtreme(function(a, b) return a.df < b.df end)
		TakeExtreme(function(a, b) return a.v < b.v end)
		TakeExtreme(function(a, b) return a.u < b.u end, BelowTop)
		TakeExtreme(function(a, b) return a.u > b.u end, BelowTop)
		TakeExtreme(function(a, b) return a.v < b.v end)
		TakeExtreme(function(a, b) return a.v > b.v end, BelowTop)
		for i = 1, #vis do
			if #list >= KF.rotation then break end
			if not vis[i].taken then
				vis[i].taken = true
				list[#list + 1] = vis[i].a
			end
		end
		core.AddEdgeProbes(list, pool)
		if core.SameAnchorSet(prevAnchors, list) then return end
		ST.anchors = list
		ST.cur = 0
		return
	end
	local seen = {}
	for i = 1, #vis do
		list[#list + 1] = vis[i].a
		seen[vis[i].a.key] = true
	end
	local fallback = core.BuildRescanList(pool)
	for i = 1, #fallback do
		if not seen[fallback[i].key] then list[#list + 1] = fallback[i] end
	end
	ST.anchors = list
	ST.cur = 0
end

function core.PrioritizeNear(targetA)
	if ST.camOn or ST.pool == nil or #ST.pool == 0 then return end
	local cx, cy, cz
	if ST.on then
		cx, cy, cz = ST.s[1], ST.s[2], ST.s[3]
	else
		cx, cy, cz = core.Center(POS.instID)
	end
	local baseAz = math.atan2(targetA.y - cy, targetA.x - cx)
	local near, far = {}, {}
	for i = 1, #ST.pool do
		local a = ST.pool[i]
		if a.key ~= targetA.key then
			local dx, dy, dz = a.x - cx, a.y - cy, a.z - cz
			local az = math.atan2(dy, dx)
			local da = math.atan2(math.sin(az - baseAz), math.cos(az - baseAz))
			if math.abs(da) <= 1.35 then
				local dh = math.sqrt(dx * dx + dy * dy)
				near[#near + 1] = {["a"] = a, ["el"] = dz / math.max(1, dh), ["da"] = da, ["dh"] = dh, ["taken"] = false}
			else
				far[#far + 1] = a
			end
		end
	end
	if #near < KF.bootMin - 1 then return end
	local list = {}
	local function Take(cmp)
		local best = nil
		for i = 1, #near do
			local c = near[i]
			if not c.taken and (best == nil or cmp(c, best)) then best = c end
		end
		if best ~= nil then
			best.taken = true
			list[#list + 1] = best.a
		end
	end
	Take(function(a, b) return a.dh < b.dh end)
	Take(function(a, b) return a.el < b.el end)
	Take(function(a, b) return a.da < b.da end)
	Take(function(a, b) return a.da > b.da end)
	Take(function(a, b) return a.el < b.el end)
	Take(function(a, b) return a.dh < b.dh end)
	list[#list + 1] = targetA
	table.sort(near, function(a, b)
		if math.abs(a.el - b.el) > 0.015 then return a.el < b.el end
		return math.abs(a.da) < math.abs(b.da)
	end)
	for i = 1, #near do
		if not near[i].taken then list[#list + 1] = near[i].a end
	end
	for i = 1, #far do list[#list + 1] = far[i] end
	ST.anchors = list
	ST.cur = 0
end

function core.Std()
	if not ST.on then return 999 end
	return math.max(0.2, (ST.rms or 0) * 1.5)
end

function core.UpdateHeading(now)
	local trail = ST.trail
	if trail == nil then
		trail = {}
		ST.trail = trail
	end
	if not POS.moving then
		if #trail > 0 then wipe(trail) end
		return
	end
	if (ST.rms or 0) > 0.70 then return end
	local s = ST.s
	local n = #trail
	if n == 0 or now - trail[n][1] >= 0.015 then
		trail[n + 1] = {now, s[1], s[2]}
		n = n + 1
	else
		trail[n][1], trail[n][2], trail[n][3] = now, s[1], s[2]
	end
	while #trail > 1 and (now - trail[1][1] > 0.70 or #trail > 32) do
		table.remove(trail, 1)
	end
	n = #trail
	if n < 2 then return end
	local f = POS.fix
	local ref = nil
	local refDx, refDy, refDist, refDt = 0, 0, 0, 0
	for i = n - 1, 1, -1 do
		local p = trail[i]
		local dx = s[1] - p[2]
		local dy = s[2] - p[3]
		local dist = math.sqrt(dx * dx + dy * dy)
		local dt = now - p[1]
		if dist >= 1.8 or (dt >= 0.30 and dist >= 0.9) then
			ref, refDx, refDy, refDist, refDt = p, dx, dy, dist, dt
			break
		end
	end
	local needSeed = f.heading == nil or (f.headingTime or 0) < (POS.motionSince or 0) or (now - (f.headingTime or 0)) > 1.0
	if ref == nil and needSeed then
		local p = trail[1]
		local dx = s[1] - p[2]
		local dy = s[2] - p[3]
		local dist = math.sqrt(dx * dx + dy * dy)
		local dt = now - p[1]
		if dist >= 0.7 and dt >= 0.08 then
			ref, refDx, refDy, refDist, refDt = p, dx, dy, dist, dt
		end
	end
	if ref == nil or refDt <= 0.001 then return end
	if (refDist / refDt) < KF.headingSpeed then return end
	local raw = math.atan2(refDy, refDx)
	local hDt = math.max(0.001, math.min(0.5, now - (ST.headingT or now)))
	ST.headingT = now
	if needSeed then
		f.heading = raw
	else
		local diff = math.atan2(math.sin(raw - f.heading), math.cos(raw - f.heading))
		local ad = math.abs(diff)
		local blend = math.min(1, math.max(0, (ad - 0.15) / 0.40))
		local tau = 0.30 * (1 - blend) + 0.07 * blend
		local a = hDt / (tau + hDt)
		f.heading = math.atan2(math.sin(f.heading + a * diff), math.cos(f.heading + a * diff))
	end
	f.headingTime = now
end

function core.Publish(now)
	local f, s = POS.fix, ST.s
	f.valid = ST.on
	f.confirmed = ST.on and ST.confirmed
	f.x, f.y, f.z, f.zMed = s[1], s[2], s[3], s[3]
	f.vx, f.vy = s[4], s[5]
	f.time = ST.seen
	f.residual = ST.rms or 0
	f.count = ST.ok
	core.UpdateHeading(now)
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
	ST.camOn = false
	ST.confirmed = false
	ST.ok = 0
	ST.rejects = 0
	ST.jumpStrikes = 0
	ST.rms = 999
	ST.burstCount = 0
	ST.obs = ST.obs or {}
	wipe(ST.obs)
	ST.boot = ST.boot or {}
	wipe(ST.boot)
	ST.trail = ST.trail or {}
	wipe(ST.trail)
	ST.headingT = 0
	ST.lastZoom = nil
	ST.camE = 0
	ST.bootCov = nil
	ST.refPitch = nil
	if ST.dr ~= nil then ST.dr[1], ST.dr[2], ST.dr[3] = 0, 0, 0 end
	ST.drTime = 0
	ST.rescanRejects = 0
	ST.rescanWraps = 0
	POS.phase = 1
	POS.fix.valid = false
	POS.fix.confirmed = false
	POS.fix.headingTime = 0
	ST.still = now
end

function core.ReadScreen()
	if C_Navigation == nil or C_Navigation.GetFrame == nil then return nil, nil, false, true end
	local okV, valid = pcall(C_Navigation.HasValidScreenPosition)
	if not okV or IsSecret(valid) then return nil, nil, false, true end
	if not valid then return nil, nil, false, false end
	local okC, clamped = pcall(C_Navigation.WasClampedToScreen)
	if not okC or IsSecret(clamped) then return nil, nil, false, true end
	local okF, nf = pcall(C_Navigation.GetFrame)
	if not okF or nf == nil then
		if clamped then return nil, nil, true, false end
		return nil, nil, false, true
	end
	local okP, u, v = pcall(nf.GetCenter, nf)
	if not okP or IsSecret(u) or IsSecret(v) then
		if clamped then return nil, nil, true, false end
		return nil, nil, false, true
	end
	if type(u) ~= "number" or type(v) ~= "number" or u ~= u or v ~= v then return nil, nil, clamped == true, false end
	local viewL, viewB, _, _, uiScale = core.ViewRect()
	if uiScale ~= nil then
		local nfScale = core.SafeScale(nf)
		if nfScale ~= nil then
			local ratio = nfScale / uiScale
			u, v = u * ratio, v * ratio
		end
	end
	if viewL ~= nil then u, v = u - viewL, v - viewB end
	return u, v, clamped == true, false
end

function core.PinState(a)
	local st = C_SuperTrack
	if st.GetHighestPrioritySuperTrackingType ~= nil then
		local ok, top = pcall(st.GetHighestPrioritySuperTrackingType)
		if ok and top ~= nil and top ~= (TRACK.MapPin or 6) then return "outranked" end
	end
	if st.GetSuperTrackedMapPin ~= nil then
		local ok, kind, id = pcall(st.GetSuperTrackedMapPin)
		if ok and id ~= nil and (kind ~= a.kind or id ~= a.id) then return "refused" end
	end
	return "ok"
end

function core.Refuse(a, now)
	ST.refused[a.key] = true
	if ST.obs ~= nil then ST.obs[a.key] = nil end
	core.BuildPool()
	core.ChooseVisible(now)
	if #ST.pool < KF.bootMin then
		wipe(ST.refused)
		POS.blockedUntil = now + 3
		core.BuildPool()
		core.ChooseVisible(now)
	end
end

function core.Hop(now)
	local anchors = ST.anchors
	if anchors == nil or #anchors == 0 then
		core.ChooseVisible(now)
		anchors = ST.anchors
		if anchors == nil or #anchors == 0 then return false end
	end
	ST.prev = anchors[ST.cur]
	ST.cur = ST.cur % #anchors + 1
	local a = anchors[ST.cur]
	local bu, bv, bcl = core.ReadScreen()
	ST.beforeU, ST.beforeV, ST.beforeClamped = bu, bv, bcl
	ST.used[a.key] = true
	ST.hopAt = now
	ST.waitFrames = 0
	DIAG.hops = DIAG.hops + 1
	DIAG.lastPinID = (a.kind == AREAPOI_PIN and "P" or "T") .. tostring(a.id)
	if not pcall(C_SuperTrack.SetSuperTrackedMapPin, a.kind, a.id) then
		POS.blockedUntil = now + 2
		DIAG.lastReason = "set_pin_err"
		DiagLog("HOP ERR pin=" .. DIAG.lastPinID)
		return false
	end
	local state = core.PinState(a)
	if state == "outranked" then
		POS.blockedUntil = now + 1.5
		DIAG.outranked = DIAG.outranked + 1
		local okT, top = pcall(C_SuperTrack.GetHighestPrioritySuperTrackingType)
		DIAG.lastTopType = okT and top or nil
		DIAG.lastReason = "outranked(top=" .. tostring(DIAG.lastTopType) .. ")"
		DiagLog("HOP OUTRANKED pin=" .. tostring(a.id) .. " top=" .. tostring(DIAG.lastTopType))
		return false
	elseif state == "refused" then
		DIAG.refused = DIAG.refused + 1
		local okP, _, pid = pcall(C_SuperTrack.GetSuperTrackedMapPin)
		DIAG.lastPinActual = okP and pid or nil
		DIAG.lastReason = "refused(want=" .. tostring(a.id) .. ",got=" .. tostring(DIAG.lastPinActual) .. ")"
		DiagLog("HOP REFUSED want=" .. tostring(a.id) .. " got=" .. tostring(DIAG.lastPinActual))
		core.Refuse(a, now)
		return false
	end
	ST.waiting = true
	return true
end

function core.MergeDeadReckon()
	local dr = ST.dr
	if dr == nil then return 0, 0, 0 end
	if dr[1] == 0 and dr[2] == 0 and dr[3] == 0 then return 0, 0, 0 end
	local mx, my, mz = 0, 0, 0
	if ST.on then
		local s = ST.s
		mx, my, mz = dr[1], dr[2], dr[3]
		s[1], s[2], s[3] = s[1] + mx, s[2] + my, s[3] + mz
		ST.drMergedT = GetTime()
	end
	dr[1], dr[2], dr[3] = 0, 0, 0
	ST.drTime = 0
	return mx, my, mz
end

function core.RightButtonDown()
	if IsMouseButtonDown == nil then return false end
	local ok, down = pcall(IsMouseButtonDown, "RightButton")
	return ok and not IsSecret(down) and down == true
end

function core.LeftButtonDown()
	if IsMouseButtonDown == nil then return false end
	local ok, down = pcall(IsMouseButtonDown, "LeftButton")
	return ok and not IsSecret(down) and down == true
end

function core.Mouselooking()
	if IsMouselooking == nil then return false end
	local ok, on = pcall(IsMouselooking)
	return ok and not IsSecret(on) and on == true
end

-- character facing (GetPlayerFacing is nil in instances): the right button or mouselook turns the
-- character with the camera; a left-button drag orbits the camera alone; with no button the camera
-- keeps its offset to the character, so keyboard turning shows up as a camera yaw change
function core.UpdateFacing(now)
	local last = ST.faceT or now
	ST.faceT = now
	local lmb = core.LeftButtonDown()
	local rmb = core.RightButtonDown()
	-- mouselook is on for any camera drag in the world and off for clicks on the UI
	local turns = rmb
	if IsMouselooking ~= nil then turns = core.Mouselooking() and (rmb or not lmb) end
	if lmb and not turns and ST.headYaw ~= nil then ST.headT = now end
	local oriAge = now - (ST.camT or 0)
	if ST.camYaw == nil or oriAge >= KF.oriFresh then return end
	local cam = ST.camYaw + (ST.camWyaw or 0) * math.min(oriAge, 0.12)
	if turns then
		ST.headYaw, ST.headT, ST.camOff = cam, now, 0
	elseif lmb then
		if ST.headYaw ~= nil then ST.camOff = math.atan2(math.sin(cam - ST.headYaw), math.cos(cam - ST.headYaw)) end
	elseif ST.camOff ~= nil then
		-- camera styles other than "never adjust" swing the camera back behind a moving character
		if ST.camSwing and POS.moving then ST.camOff = ST.camOff * math.exp(-math.max(0, math.min(0.5, now - last)) / KF.camSwing) end
		ST.headYaw, ST.headT = cam - ST.camOff, now
	end
end

function core.Facing(now)
	if ST.headYaw == nil or now - (ST.headT or 0) > KF.headingMaxAge then return nil end
	return ST.headYaw
end

-- map display: the dot follows the estimate with a short exponential glide (predicted along the
-- velocity, so a running dot does not trail behind); jumps above dispSnap are taken at once
function core.SmoothDisplay(now, x, y, z, face)
	local d = ST.disp
	if d == nil then
		d = {}
		ST.disp = d
	end
	local dt = now - (d.t or 0)
	if d.x == nil or dt > 0.5 or dt < 0 or d.inst ~= POS.instID then
		d.x, d.y, d.z, d.f, d.t, d.inst = x, y, z, face, now, POS.instID
		return x, y, z, face
	end
	if dt == 0 then return d.x, d.y, d.z, d.f end
	local vx, vy = 0, 0
	if POS.moving and (ST.drTime or 0) > 0 then
		if now - (ST.drVT or 0) < 0.25 then vx, vy = ST.drVx or 0, ST.drVy or 0 end
	elseif POS.moving then
		vx, vy = ST.s[4] or 0, ST.s[5] or 0
		local vm = math.sqrt(vx * vx + vy * vy)
		if vm > 15 then vx, vy = vx * 15 / vm, vy * 15 / vm end
	end
	local ex, ey, ez = d.x + vx * dt - x, d.y + vy * dt - y, (d.z or z) - z
	if ex * ex + ey * ey > KF.dispSnap * KF.dispSnap then ex, ey, ez = 0, 0, 0 end
	local k = math.exp(-dt / KF.dispTau)
	d.x, d.y, d.z = x + ex * k, y + ey * k, z + ez * k
	if face == nil or d.f == nil then
		d.f = face
	else
		local df = math.atan2(math.sin(d.f - face), math.cos(d.f - face))
		d.f = face + df * math.exp(-dt / KF.faceTau)
	end
	d.t = now
	return d.x, d.y, d.z, d.f
end

function core.DeadReckon(now)
	local dr = ST.dr
	if dr == nil then
		dr = {0, 0, 0}
		ST.dr = dr
	end
	local last = ST.drT or now
	ST.drT = now
	local oriAge = now - (ST.camT or 0)
	local rmb = core.RightButtonDown()
	-- the character faces the camera while the right button is held; a left-button camera turn
	-- leaves the character heading alone (see core.UpdateFacing)
	core.UpdateFacing(now)
	if not ST.on or not ST.confirmed or not POS.moving then return end
	local blind = now - (ST.t or now)
	if blind <= KF.drAfter then return end
	local step = math.min(0.1, math.max(0, now - last))
	if step <= 0 then return end
	local spd, refSpd = core.GetPlayerSpeedSafe()
	if spd <= 0 then return end
	local dirX, dirY = nil, nil
	local sign = (refSpd ~= nil and spd < KF.backRatio * refSpd) and -1 or 1
	local capped = (ST.drTime or 0) >= KF.drMax
	if not capped and ST.camYaw ~= nil and oriAge < KF.oriFresh and rmb then
		local yaw = ST.camYaw + (ST.camWyaw or 0) * math.min(oriAge, 0.3)
		dirX, dirY = sign * math.cos(yaw), sign * math.sin(yaw)
	elseif not capped and ST.headYaw ~= nil and ST.headT > (ST.t or 0) and now - ST.headT < KF.headHold then
		dirX, dirY = sign * math.cos(ST.headYaw), sign * math.sin(ST.headYaw)
	elseif blind <= KF.deadReckon then
		local s = ST.s
		local vm = math.sqrt(s[4] * s[4] + s[5] * s[5])
		if vm > 1.0 then
			dirX, dirY = s[4] / vm, s[5] / vm
		elseif POS.fix.heading ~= nil then
			dirX, dirY = math.cos(POS.fix.heading), math.sin(POS.fix.heading)
		end
	end
	if dirX == nil then return end
	ST.drVx, ST.drVy, ST.drVT = dirX * spd, dirY * spd, now
	dr[1] = dr[1] + dirX * spd * step
	dr[2] = dr[2] + dirY * spd * step
	ST.drTime = (ST.drTime or 0) + step
end

function core.AcceptOrientation(yaw, pitch, wyaw, rms, now, keepRefPitch)
	if ST.camYaw == nil or pitch < -1.45 or pitch > 1.2 or math.abs(wyaw or 0) > 11.5 then return false end
	local dtc = math.max(0, math.min(0.5, now - (ST.camT or now)))
	local pred = ST.camYaw + (ST.camWyaw or 0) * dtc
	local dy = math.atan2(math.sin(yaw - pred), math.cos(yaw - pred))
	if math.abs(dy) > 1.2 and ST.scanT ~= now and now - (ST.camT or 0) < 0.5 then return false end
	ST.camYaw, ST.camPitch, ST.camWyaw, ST.camT = yaw, pitch, wyaw or 0, now
	if (not keepRefPitch and rms <= 2.5) or ST.refPitch == nil then ST.refPitch = pitch end
	DIAG.lastReason = format("orient(%.1fpx)", rms)
	core.Rec("O %.3f %.5f %.5f %.4f", rms, yaw, pitch, wyaw or 0)
	return true
end

function core.CollisionUpdate(px, py, pz, fx, fy, fz, zoom, rms, cov, covTr, now, drx, dry, drz, wyaw)
	local camE = ST.camE or 0
	local spd = core.GetPlayerSpeedSafe()
	local camStill = math.abs(wyaw or 0) <= 0.15 and math.abs(ST.camWyaw or 0) <= 0.25
	local still = not POS.moving and spd < 0.1 and camStill and now - (POS.motionSince or now) >= KF.snapStillAge and now - (ST.drMergedT or 0) > 1.5
	local good = ST.on and ST.confirmed and cov ~= nil and covTr < 1.0 and rms < 0.35 and (still or (ST.camOn and now - (ST.t or now) < 0.4))
	if good then
		local s = ST.s
		local dtE = math.min(0.4, now - (ST.t or now))
		local dtp = POS.moving and dtE or 0
		local ix = px - camE * fx - (s[1] + (drx or 0) + s[4] * dtp)
		local iy = py - camE * fy - (s[2] + (dry or 0) + s[5] * dtp)
		local iz = pz - camE * fz - (s[3] + (drz or 0) + (s[6] or 0) * dtp)
		local along = ix * fx + iy * fy + iz * fz
		local qx, qy, qz = ix - along * fx, iy - along * fy, iz - along * fz
		local perp = math.sqrt(qx * qx + qy * qy + qz * qz)
		if perp < 0.25 * math.abs(along) + 0.5 then
			if still and along > KF.snapStill then
				camE = camE + along
			elseif along < -(KF.snapMove + spd * dtE) and camE > 0 then
				local before = camE
				camE = camE + along
				if camE < 0.5 * KF.snapMove or camE < KF.snapRest * before then camE = 0 end
			end
		end
	end
	local ref = ST.camERef
	if camE > 0 and POS.moving and spd > 1 and good then
		local ex, ey = px - camE * fx, py - camE * fy
		if ref == nil or now - ref[1] > 1.0 then
			ST.camERef = {now, ex, ey}
		elseif now - ref[1] >= 0.25 then
			local dtR = now - ref[1]
			local prog = math.sqrt((ex - ref[2]) ^ 2 + (ey - ref[3]) ^ 2)
			local deficit = spd * dtR - prog
			if deficit > 0.25 * spd * dtR then
				camE = camE - deficit / math.max(0.3, math.sqrt(fx * fx + fy * fy))
			end
			ref[1], ref[2], ref[3] = now, px - math.max(0, camE) * fx, py - math.max(0, camE) * fy
		end
	else
		ST.camERef = nil
	end
	camE = math.max(0, math.min(camE, zoom - 0.5))
	if math.abs(camE - (ST.camE or 0)) > 0.05 then core.Rec("Z %.2f", camE) end
	ST.camE = camE
	return camE
end

function core.AcceptPose(cx, cy, cz, yaw, pitch, wyaw, rms, n, now)
	local zoom = core.GetCameraZoomSafe()
	local cp, sp = math.cos(pitch), math.sin(pitch)
	local cya, sya = math.cos(yaw), math.sin(yaw)
	local px = cx + zoom * cp * cya
	local py = cy + zoom * cp * sya
	local pz = cz + zoom * sp
	local cov = ST.poseCov
	ST.poseCov = nil
	local covTr = cov ~= nil and (cov[1] + cov[4] + cov[6]) or -1
	local weak = cov ~= nil and covTr > KF.weakCov
	local drUsed = ST.drTime or 0
	local dr = ST.dr
	local drx = dr ~= nil and dr[1] or 0
	local dry = dr ~= nil and dr[2] or 0
	local drz = dr ~= nil and dr[3] or 0
	local hasDr = drx ~= 0 or dry ~= 0 or drz ~= 0
	local camE = core.CollisionUpdate(px, py, pz, cp * cya, cp * sya, sp, zoom, rms, cov, covTr, now, drx, dry, drz, wyaw)
	if camE > 0 then
		px = px - camE * cp * cya
		py = py - camE * cp * sya
		pz = pz - camE * sp
	end
	core.Rec("S %d %d %.3f %.3f %.3f %.3f %.5f %.5f %.4f %.3f %.3f %.3f %.3f %.2f %.2f", n, DIAG.lastMode or 0, rms, cx, cy, cz, yaw, pitch, wyaw or 0, zoom, px, py, pz, covTr, camE)
	if not core.InInstanceBounds(POS.instID, px, py) then
		DIAG.jumpsRejected = DIAG.jumpsRejected + 1
		DIAG.lastReason = format("out_of_bounds(%.0f,%.0f)", px, py)
		DiagLog(format("REJECT OOB n=%d rms=%.2fpx pos=(%.1f,%.1f,%.1f)", n, rms, px, py, pz))
		if not ST.camOn then
			ST.rescanRejects = (ST.rescanRejects or 0) + 1
			if ST.rescanRejects >= 4 then
				ST.rescanRejects = 0
				wipe(ST.obs)
				core.ChooseVisible(now)
			end
		end
		return false
	end
	local wasCamOn = ST.camOn
	local s = ST.s
	if not ST.on then
		local goodBoot = cov == nil or covTr <= KF.bootCov
		ST.bootCov = (cov ~= nil and covTr >= 0) and covTr or 1e9
		ST.camX, ST.camY, ST.camZ = cx, cy, cz
		ST.camYaw, ST.camPitch = yaw, pitch
		ST.refPitch = pitch
		ST.camWyaw = wyaw or 0
		ST.camT = now
		ST.camOn = true
		s[1], s[2], s[3], s[4], s[5], s[6] = px, py, pz, 0, 0, 0
		ST.on = true
		ST.t = now
		ST.seen = now
		ST.rms = rms
		ST.ok = goodBoot and 1 or 0
		ST.rejects = 0
		ST.jumpStrikes = 0
		ST.jumpX, ST.jumpY, ST.jumpT = nil, nil, 0
		if ST.trail ~= nil then wipe(ST.trail) end
		ST.headingT = 0
		ST.confirmed = goodBoot and ((n >= 5 and rms <= KF.confirmPx) or (not POS.moving and n >= 4 and rms <= KF.confirmPx))
		POS.phase = 2
		DIAG.solvesOk = DIAG.solvesOk + 1
		DIAG.lastReason = "ok_first"
		DIAG.lastN = n
		DIAG.lastRms = rms
		DIAG.lastDist = 0
		DiagLog(format("FIRST FIX n=%d rms=%.2fpx pos=(%.1f,%.1f,%.1f) yaw=%.1f pitch=%.1f conf=%s", n, rms, px, py, pz, math.deg(yaw), math.deg(pitch), tostring(ST.confirmed)))
		core.Rec("P ok_first %.3f %.3f %.3f 0 0", s[1], s[2], s[3])
		core.ChooseVisible(now)
		core.Publish(now)
		return true
	end
	local dt = math.max(now - ST.t, 0.001)
	local spd = core.GetPlayerSpeedSafe()
	local dx, dy, dz = px - (s[1] + drx), py - (s[2] + dry), pz - (s[3] + drz)
	local dist = math.sqrt(dx * dx + dy * dy)
	if not ST.confirmed and cov ~= nil and (covTr > KF.junkCov or (covTr > KF.weakCov and covTr > (ST.bootCov or 1e9) * 2)) then
		DIAG.lastReason = format("boot_weak(cov=%.0f)", covTr)
		core.AcceptOrientation(yaw, pitch, wyaw, rms, now)
		return false
	end
	if ST.confirmed and cov ~= nil and covTr > KF.junkCov then
		DIAG.lastReason = format("orient_weak(cov=%.0f)", covTr)
		core.AcceptOrientation(yaw, pitch, wyaw, rms, now)
		return false
	end
	if ST.confirmed and not wasCamOn and n < 4 and (dist > 12 or POS.moving) then
		DIAG.jumpsRejected = DIAG.jumpsRejected + 1
		DIAG.lastReason = format("n3_rescan(%.0fyd)", dist)
		DiagLog(format("REJECT N3RESCAN dist=%.1fyd rms=%.2fpx mov=%s", dist, rms, tostring(POS.moving)))
		return false
	end
	if ST.confirmed and weak then
		local gate = KF.weakGate + 2 * drUsed + spd * math.min(dt, 0.5)
		if math.sqrt(dist * dist + dz * dz) > gate then
			local coherentW = ST.weakX ~= nil and now - (ST.weakT or 0) < 1.0 and math.sqrt((px - ST.weakX) ^ 2 + (py - ST.weakY) ^ 2) < 6
			ST.weakN = coherentW and (ST.weakN or 0) + 1 or 1
			ST.weakX, ST.weakY, ST.weakT = px, py, now
			if ST.weakN < KF.weakStrikes then
				DIAG.jumpsRejected = DIAG.jumpsRejected + 1
				DIAG.lastReason = format("weak_jump(%.0fyd,cov=%.0f)", dist, covTr)
				DiagLog(format("REJECT WEAK n=%d dist=%.1fyd gate=%.1fyd cov=%.1f", n, dist, gate, covTr))
				core.AcceptOrientation(yaw, pitch, wyaw, rms, now)
				return false
			end
		end
	end
	ST.weakN = 0
	local spinningStill = ST.confirmed and not POS.moving and spd < 0.1 and not hasDr and (math.abs(wyaw or 0) > 0.20 or math.abs(ST.camWyaw or 0) > 0.40 or core.LeftButtonDown() or core.RightButtonDown() or core.Mouselooking())
	local maxStep = math.max(50, (spd + 15) * dt)
	local isTeleport = false
	if ST.confirmed and math.sqrt(dist * dist + dz * dz) > maxStep then
		DIAG.jumpsRejected = DIAG.jumpsRejected + 1
		local cleanTeleport = not weak and not spinningStill and ((n >= 5 and rms <= 1.0) or (n >= 4 and rms <= 0.5))
		if not cleanTeleport then
			DIAG.lastReason = format("jump_noisy(%.0fyd,rms=%.2f)", dist, rms)
			DiagLog(format("REJECT JUMP noisy n=%d dist=%.1fyd max=%.1fyd rms=%.2fpx", n, dist, maxStep, rms))
			if not wasCamOn then
				ST.rescanRejects = (ST.rescanRejects or 0) + 1
				if ST.rescanRejects >= 4 then
					ST.rescanRejects = 0
					wipe(ST.obs)
					core.ChooseVisible(now)
				end
			end
			return false
		end
		local coherent = ST.jumpX ~= nil and (now - (ST.jumpT or 0)) < 1.5 and math.sqrt((px - ST.jumpX) ^ 2 + (py - ST.jumpY) ^ 2) < 25
		if coherent then
			ST.jumpStrikes = (ST.jumpStrikes or 0) + 1
		else
			ST.jumpStrikes = 1
			ST.jumpX, ST.jumpY = px, py
		end
		ST.jumpT = now
		if ST.jumpStrikes < KF.jumpStrikes then
			DIAG.lastReason = format("jump_strike%d(%.0fyd)", ST.jumpStrikes, dist)
			DiagLog(format("REJECT JUMP strike=%d/%d n=%d dist=%.1fyd max=%.1fyd rms=%.2fpx", ST.jumpStrikes, KF.jumpStrikes, n, dist, maxStep, rms))
			return false
		end
		ST.jumpStrikes = 0
		ST.jumpX, ST.jumpY = nil, nil
		isTeleport = true
	else
		ST.jumpStrikes = 0
		ST.jumpX, ST.jumpY = nil, nil
	end
	local recovering = not wasCamOn or dt > 0.8
	local fastSpin = not isTeleport and not (recovering and n >= 4 and rms <= 1.2) and (math.abs(wyaw or 0) > 2.2 or (rms > 0.60 and math.abs(wyaw or 0) > 0.40))
	local noisyStep = not isTeleport and not recovering and rms > 0.55 and dist > 2.0
	local damped = fastSpin or noisyStep
	if ST.confirmed and not isTeleport and not POS.moving and spd < 0.1 and not hasDr and (spinningStill or damped or weak) then
		if core.AcceptOrientation(yaw, pitch, wyaw, rms, now) then
			local distCam = math.max(1, zoom - (ST.camE or 0))
			ST.camX = s[1] - distCam * cp * cya
			ST.camY = s[2] - distCam * cp * sya
			ST.camZ = s[3] - distCam * sp
			ST.camOn = true
			ST.t = now
			ST.seen = now
			ST.rejects = 0
			core.Publish(now)
			local yawDiff = math.abs(math.atan2(math.sin(yaw - (ST.selectYaw or yaw)), math.cos(yaw - (ST.selectYaw or yaw))))
			local pitchDiff = math.abs(pitch - (ST.selectPitch or pitch))
			local selectAge = now - (ST.selectT or 0)
			if not wasCamOn or ST.needReselect or ((yawDiff > 0.12 or pitchDiff > 0.10) and selectAge > 0.20) or selectAge > 2.0 then core.ChooseVisible(now) end
		end
		return false
	end
	local mdx, mdy, mdz = core.MergeDeadReckon()
	local merged = mdx ~= 0 or mdy ~= 0 or mdz ~= 0
	dx, dy, dz = px - s[1], py - s[2], pz - s[3]
	ST.camYaw, ST.camPitch = yaw, pitch
	ST.camWyaw = wyaw or 0
	ST.camT = now
	ST.camOn = true
	if damped and ST.confirmed then
		local cap = math.max(2.5, (spd + 3) * dt)
		local gx, gy, gz = core.GainStep(dx, dy, dz, 0.30, cov)
		local gm = math.sqrt(gx * gx + gy * gy)
		local stepD = gm > cap and (cap / gm) or 1.0
		local nx = s[1] + stepD * gx
		local ny = s[2] + stepD * gy
		local nz = s[3] + stepD * gz
		if POS.moving then
			local vx = (nx - s[1] + mdx) / dt
			local vy = (ny - s[2] + mdy) / dt
			local sp2 = math.sqrt(vx * vx + vy * vy)
			if sp2 > KF.vcap then
				vx = vx * KF.vcap / sp2
				vy = vy * KF.vcap / sp2
			end
			local aVel = math.min(0.40, dt / (0.35 + dt))
			s[4] = s[4] + aVel * (vx - s[4])
			s[5] = s[5] + aVel * (vy - s[5])
		else
			s[4], s[5], s[6] = 0, 0, 0
		end
		s[1], s[2], s[3] = nx, ny, nz
		if rms <= 1.0 and n >= 5 and not weak then
			ST.camX, ST.camY, ST.camZ = cx, cy, cz
		else
			ST.camX = s[1] - zoom * cp * cya
			ST.camY = s[2] - zoom * cp * sya
			ST.camZ = s[3] - zoom * sp
		end
	else
		ST.camX, ST.camY, ST.camZ = cx, cy, cz
		if isTeleport then
			s[1], s[2], s[3], s[4], s[5], s[6] = px, py, pz, 0, 0, 0
			if ST.trail ~= nil then wipe(ST.trail) end
			ST.headingT = 0
		elseif POS.moving and (drUsed > 1.5 or dt > 1.5) and not weak and rms <= 0.6 and n >= 5 then
			s[1], s[2], s[3] = px, py, pz
		elseif POS.moving then
			local tauPos = (recovering or dist > 15) and 0.03 or 0.06
			local alpha = math.min(0.85, dt / (tauPos + dt))
			local stepCap = math.max(3.5, (spd + 5) * math.min(dt, 4.0) * 1.5)
			local dtp = (recovering or cov == nil) and 0 or math.min(dt, 0.5)
			if merged then dtp = math.min(dt, KF.drAfter) end
			local bx, by, bz = s[1] + s[4] * dtp, s[2] + s[5] * dtp, s[3] + (s[6] or 0) * dtp
			local gx, gy, gz = core.GainStep(px - bx, py - by, pz - bz, alpha, cov)
			local gm = math.sqrt(gx * gx + gy * gy)
			local scale = (gm > stepCap and gm > 0.01) and (stepCap / gm) or 1.0
			local nx = bx + scale * gx
			local ny = by + scale * gy
			local nz = bz + scale * gz
			local vzNew = (nz - s[3] + mdz) / dt
			local vx = (nx - s[1] + mdx) / dt
			local vy = (ny - s[2] + mdy) / dt
			local sp2 = math.sqrt(vx * vx + vy * vy)
			local vlim = spd > 0 and math.min(KF.vcap, spd * 1.02 + 0.2) or KF.vcap
			if sp2 > vlim then
				vx = vx * vlim / sp2
				vy = vy * vlim / sp2
			end
			s[1], s[2], s[3] = nx, ny, nz
			local aVel = math.min(0.60, dt / (0.25 + dt))
			s[4] = s[4] + aVel * (vx - s[4])
			s[5] = s[5] + aVel * (vy - s[5])
			local vzLim = math.max(2, spd)
			s[6] = (s[6] or 0) + aVel * (math.max(-vzLim, math.min(vzLim, vzNew)) - (s[6] or 0))
			if weak and spd > 0.5 then
				local vm = math.sqrt(s[4] * s[4] + s[5] * s[5])
				if vm > 0.5 * spd then
					local k = 1 + 0.5 * (spd - vm) / vm
					s[4], s[5] = s[4] * k, s[5] * k
				end
			end
		else
			local tauPos = dist > 2.5 and 0.04 or 0.12
			local alpha = math.min(0.65, dt / (tauPos + dt))
			local gx, gy, gz = alpha * dx, alpha * dy, alpha * dz
			s[1] = s[1] + gx
			s[2] = s[2] + gy
			s[3] = s[3] + gz
			s[4], s[5], s[6] = 0, 0, 0
		end
	end
	if not ST.confirmed then
		local goodBoot = cov == nil or covTr <= KF.bootCov
		if cov ~= nil and covTr >= 0 and covTr < (ST.bootCov or 1e9) then ST.bootCov = covTr end
		if dist > 20 then
			s[1], s[2], s[3], s[4], s[5], s[6] = px, py, pz, 0, 0, 0
			ST.camX, ST.camY, ST.camZ = cx, cy, cz
			ST.ok = goodBoot and 1 or 0
		elseif goodBoot and not fastSpin then
			ST.ok = ST.ok + 1
			if ST.ok >= KF.confirmAfter or (n >= 5 and rms <= KF.confirmPx) then ST.confirmed = true end
		end
	else
		ST.ok = ST.ok + 1
	end
	ST.t = now
	ST.seen = now
	ST.rms = rms
	ST.rejects = 0
	ST.rescanRejects = 0
	ST.rescanWraps = 0
	DIAG.solvesOk = DIAG.solvesOk + 1
	DIAG.lastReason = damped and "ok_spin_damped" or (isTeleport and "ok_teleport" or "ok")
	DIAG.lastN = n
	DIAG.lastRms = rms
	DIAG.lastDist = dist
	core.Publish(now)
	core.Rec("P %s %.3f %.3f %.3f %.2f %.2f", DIAG.lastReason, s[1], s[2], s[3], s[4], s[5])
	local hdgStr = POS.fix.heading ~= nil and format("%.1f", math.deg(POS.fix.heading)) or "-"
	DiagLog(format("SOLVE %s n=%d rms=%.2fpx pos=(%.1f,%.1f,%.1f) d=%.1fyd yaw=%.1f wy=%.2f hdg=%s mov=%s", damped and "SPIN" or (isTeleport and "TP" or "OK"), n, rms, s[1], s[2], s[3], dist, math.deg(yaw), wyaw or 0, hdgStr, tostring(POS.moving)))
	local yawDiff = math.abs(math.atan2(math.sin(yaw - (ST.selectYaw or yaw)), math.cos(yaw - (ST.selectYaw or yaw))))
	local pitchDiff = math.abs(pitch - (ST.selectPitch or pitch))
	local selectAge = now - (ST.selectT or 0)
	local wantReselect = not wasCamOn or ST.needReselect or ((ST.anchors == nil or #ST.anchors < KF.rotation) and selectAge > 0.35) or ((yawDiff > 0.12 or pitchDiff > 0.10) and selectAge > 0.20) or selectAge > 2.0
	if wantReselect then core.ChooseVisible(now) end
	return true
end

function core.FreshCount(now)
	local maxAge = POS.moving and 0.18 or KF.bootAge
	local c = 0
	for _, r in pairs(ST.obs) do
		if now - r.t <= maxAge then c = c + 1 end
	end
	return c
end

function core.AddClampedToList(list, n, now, maxAge, cx0, cy0, f)
	local m = 0
	local cobs = ST.cobs
	if cobs == nil or not core.ClampedOK(now) then return 0 end
	local dtc = math.max(0, math.min(0.5, now - (ST.camT or now)))
	local yawP = ST.camYaw + (ST.camWyaw or 0) * dtc
	local pitchP = ST.camPitch
	local pX, pY, pZ = ST.camX + ST.s[4] * dtc, ST.camY + ST.s[5] * dtc, ST.camZ
	local scanned = false
	local cMaxAge = (POS.moving or math.abs(ST.camWyaw or 0) > 0.25) and math.min(maxAge, 0.14) or maxAge
	if n <= 1 and now - (ST.camT or 0) > KF.scanStale then
		local sy, sp, inl, px, py, pz, dist, swy, tTop = core.ScanYaw(now, cMaxAge, cx0, cy0, f)
		if sy ~= nil and inl >= 4 then
			local cp = math.cos(sp)
			yawP, pitchP = sy, sp
			pX, pY, pZ = px - dist * cp * math.cos(sy), py - dist * cp * math.sin(sy), pz - dist * math.sin(sp)
			ST.scanYaw, ST.scanPitch, ST.scanWyaw, ST.scanT = sy, sp, swy or 0, now
			ST.camWyaw = swy or 0
			scanned = tTop or now
		end
	end
	local cList, cCount = core.cList, 0
	for key, r in pairs(cobs) do
		if now - r.t > cMaxAge or ST.obs[key] ~= nil then
			cobs[key] = nil
		else
			local yUse = scanned and (yawP + (ST.scanWyaw or 0) * (r.t - scanned)) or yawP
			local az, df, dr, du = core.CamAzimuth(pX, pY, pZ, yUse, pitchP, r.a)
			local ok = false
			if r.kind == "B" then
				ok = math.abs(az) > math.rad(70)
			elseif df > 5 and math.abs(az) < math.rad(55) then
				ok = dr * (r.u - cx0) + du * (r.v - cy0) > 0
			end
			if ok and scanned then
				local e = core.ClampedErr(r, pX, pY, pZ, yUse, pitchP, cx0, cy0, f)
				ok = e ~= nil and math.abs(e) < KF.scanClip
			end
			if ok then
				cCount = cCount + 1
				cList[cCount] = r
			end
		end
	end
	for i = 2, cCount do
		local cur = cList[i]
		local j = i - 1
		while j >= 1 and cList[j].t < cur.t do
			cList[j + 1] = cList[j]
			j = j - 1
		end
		cList[j + 1] = cur
	end
	local cap = 12
	if n <= 1 and cCount >= 6 and math.abs(ST.camWyaw or 0) > 1.0 then
		local tTop = cList[1].t
		local recent = 0
		for i = 1, cCount do
			if tTop - cList[i].t <= KF.clampedWin then
				recent = recent + 1
			else
				break
			end
		end
		cap = recent >= 6 and math.min(recent, 10) or (recent >= 4 and 6 or 8)
	end
	m = math.min(cCount, cap)
	for i = 1, m do list[n + i] = cList[i] end
	for i = cCount + 1, #cList do cList[i] = nil end
	return m
end

function core.SetObsOffsets(list, n, tRef)
	local zRef = core.GetCameraZoomSafe()
	local vx, vy = 0, 0
	if ST.on and POS.moving then vx, vy = ST.s[4], ST.s[5] end
	local yaw0, pitch0, wy = ST.camYaw, ST.camPitch, ST.camWyaw or 0
	local cp, sp = 0, 0
	if pitch0 ~= nil then cp, sp = math.cos(pitch0), math.sin(pitch0) end
	for i = 1, n do
		local r = list[i]
		local dt = r.t - tRef
		local ox, oy, oz = vx * dt, vy * dt, 0
		local dzm = (r.zoom or zRef) - zRef
		if yaw0 ~= nil and pitch0 ~= nil and math.abs(dzm) > 0.01 then
			local yaw = yaw0 + wy * math.max(-0.5, math.min(0.5, r.t - (ST.camT or r.t)))
			ox = ox - dzm * cp * math.cos(yaw)
			oy = oy - dzm * cp * math.sin(yaw)
			oz = oz - dzm * sp
		end
		r.ox, r.oy, r.oz = ox, oy, oz
	end
end

function core.PoseCov(list, n, cx, cy, cz, yaw, pitch, wyaw, wpitch, rms, cx0, cy0, f, tRef, mode)
	if list == nil or n == nil or n < 1 or cx == nil then return nil end
	if mode == 2 then mode = 0 end
	local p = core.pCov
	p[1], p[2], p[3], p[4], p[5], p[6], p[7] = cx, cy, cz, yaw, pitch, wyaw or 0, wpitch or 0
	if core.AccumNormal(list, n, p, cx0, cy0, f, tRef, mode, nil) == nil then return nil end
	local dim = mode == 3 and 7 or (mode == 1 and 6 or 5)
	local A = core.A
	for d = 1, dim do
		local idx = (d - 1) * dim + d
		A[idx] = A[idx] + 1e-6
	end
	local zoom = core.GetCameraZoomSafe()
	local cp, sp = math.cos(pitch), math.sin(pitch)
	local cya, sya = math.cos(yaw), math.sin(yaw)
	local G, X = core.covG, core.covX
	for k = 1, 3 do
		local row = G[k]
		for d = 1, dim do row[d] = 0 end
		row[k] = 1
	end
	G[1][4], G[2][4] = -zoom * cp * sya, zoom * cp * cya
	G[1][5], G[2][5], G[3][5] = -zoom * sp * cya, -zoom * sp * sya, zoom * cp
	for k = 1, 3 do
		if not core.SolveN(A, G[k], dim, X[k]) then return nil end
	end
	local sig = math.max(rms or 0, KF.covPx)
	local s2 = sig * sig
	local function Dot(a, b)
		local acc = 0
		for d = 1, dim do acc = acc + a[d] * b[d] end
		return acc
	end
	local out = core.covOut
	out[1], out[2], out[3] = s2 * Dot(G[1], X[1]), s2 * Dot(G[1], X[2]), s2 * Dot(G[1], X[3])
	out[4], out[5], out[6] = s2 * Dot(G[2], X[2]), s2 * Dot(G[2], X[3]), s2 * Dot(G[3], X[3])
	return out
end

function core.GainStep(dx, dy, dz, alpha, cov)
	if cov == nil or alpha <= 0 then return alpha * dx, alpha * dy, alpha * dz end
	if alpha > 0.98 then alpha = 0.98 end
	local tr = cov[1] + cov[4] + cov[6]
	local cs = tr > KF.covCap and (KF.covCap / tr) or 1
	local r0 = KF.gainR0
	local q = r0 * alpha / (1 - alpha)
	local a11, a12, a13 = cs * cov[1] + q + r0, cs * cov[2], cs * cov[3]
	local a22, a23, a33 = cs * cov[4] + q + r0, cs * cov[5], cs * cov[6] + q + r0
	local c11 = a22 * a33 - a23 * a23
	local c12 = a13 * a23 - a12 * a33
	local c13 = a12 * a23 - a13 * a22
	local det = a11 * c11 + a12 * c12 + a13 * c13
	if det ~= det or det <= 1e-12 then return alpha * dx, alpha * dy, alpha * dz end
	local c22 = a11 * a33 - a13 * a13
	local c23 = a12 * a13 - a11 * a23
	local c33 = a11 * a22 - a12 * a12
	local k = q / det
	return k * (c11 * dx + c12 * dy + c13 * dz), k * (c12 * dx + c22 * dy + c23 * dz), k * (c13 * dx + c23 * dy + c33 * dz)
end

function core.IsAllB(list, count)
	for i = 1, count do
		if list[i].kind ~= "B" then return false end
	end
	return count > 0
end

function core.FitOrbit(list, n, yaw, pitch, cx0, cy0, f, tRef, now)
	local dist = math.max(1, core.GetCameraZoomSafe() - (ST.camE or 0))
	local px, py, pz = core.PlayerPrior(tRef)
	local wxy = POS.moving and KF.orbitMoveW or KF.orbitStillW
	local rateW = ST.scanT == now and 0 or KF.orbitRateW
	local prior = {["wxy"] = wxy, ["wz"] = wxy * 2, ["w6"] = rateW, ["v6"] = ST.camWyaw or 0}
	if core.IsAllB(list, n) then
		local refP = ST.refPitch or pitch
		pitch = refP
		prior.w5 = KF.orbitPitchW
		prior.v5 = refP
	else
		prior.w5 = 15
		prior.v5 = pitch
	end
	local wyaw = ST.camWyaw or 0
	local cx, cy, cz, rms
	for _ = 1, 3 do
		local cp = math.cos(pitch)
		prior.x = px - dist * cp * math.cos(yaw)
		prior.y = py - dist * cp * math.sin(yaw)
		prior.z = pz - dist * math.sin(pitch)
		local tx, ty, tz, tyaw, tpitch, trms, tw = core.FitPnP(list, n, cx or prior.x, cy or prior.y, cz or prior.z, yaw, pitch, cx0, cy0, f, tRef, 1, wyaw, prior)
		if tx == nil then return nil end
		cx, cy, cz, yaw, pitch, rms, wyaw = tx, ty, tz, tyaw, tpitch, trms, tw
	end
	return cx, cy, cz, yaw, pitch, rms, wyaw
end

function core.Solve(now)
	local cx0, cy0, f, w, h, fov = core.CameraMetrics()
	if cx0 == nil then return false end
	local maxAge = ST.camOn and KF.obsAge or (POS.moving and 0.18 or KF.bootAge)
	local list, n, tRef = core.obsList, 0, 0
	for id, r in pairs(ST.obs) do
		if now - r.t > maxAge then
			ST.obs[id] = nil
		else
			n = n + 1
			list[n] = r
			if r.t > tRef then tRef = r.t end
		end
	end
	if n > KF.rotation then
		for i = 2, n do
			local cur = list[i]
			local j = i - 1
			while j >= 1 and list[j].t < cur.t do
				list[j + 1] = list[j]
				j = j - 1
			end
			list[j + 1] = cur
		end
		for i = KF.rotation + 1, n do
			ST.obs[list[i].a.key] = nil
			list[i] = nil
		end
		n = KF.rotation
	end
	if n >= 5 and (ST.camOn or POS.moving) then
		local k = 0
		for i = 1, n do
			if tRef - list[i].t <= 0.095 then k = k + 1 end
		end
		if k >= 5 and k < n then
			local wIdx = 0
			for i = 1, n do
				if tRef - list[i].t <= 0.095 then
					wIdx = wIdx + 1
					list[wIdx] = list[i]
				end
			end
			n = wIdx
		end
	end
	local m = core.AddClampedToList(list, n, now, maxAge, cx0, cy0, f)
	for i = n + 1, n + m do
		if list[i].t > tRef then tRef = list[i].t end
	end
	core.SetObsOffsets(list, n + m, tRef)
	local ne = n + math.floor(m / 2)
	local enough = n >= 2 or (m >= 4 and n + m >= 6)
	if not enough or (n < KF.bootMin and not ST.camOn and m < 4) then
		DIAG.lastReason = "too_few_obs(n=" .. tostring(n) .. ",m=" .. tostring(m) .. ")"
		DIAG.lastN = n
		return false
	end
	if DIAG.rec ~= nil then
		local keys = {}
		for i = 1, n + m do keys[i] = (list[i].kind or "") .. tostring(list[i].a.key) end
		core.Rec("U %.3f %s", tRef - (DIAG.recT0 or 0), table.concat(keys, ","))
	end
	local rotating = POS.moving or math.abs(ST.camWyaw or 0) > 0.05
	local solveMode = (rotating and ne >= 5) and 3 or ((rotating and ne >= 4) and 1 or 0)
	DIAG.lastMode = solveMode
	local limit = ne >= 4 and KF.maxPxRms or 1.2
	if n <= 1 then limit = math.min(limit, KF.clampedRms) end
	local cx, cy, cz, yaw, pitch, rms, wyaw
	local wpitch, covList, covN, covMode = 0, list, n + m, solveMode
	local scanned = ST.scanT == now and n <= 1 and m >= 4
	if (ST.camOn or m >= 4) and (now - (ST.camT or 0) < 3.0 or scanned) then
		local dtCam = math.max(0, math.min(0.5, tRef - (ST.camT or tRef)))
		local yawPred = ST.camYaw + (ST.camWyaw or 0) * dtCam
		if scanned then yawPred = ST.scanYaw end
		local predX = ST.camX + ST.s[4] * dtCam
		local predY = ST.camY + ST.s[5] * dtCam
		local predZ = ST.camZ
		local prior = nil
		if ne <= 2 then
			prior = {
				["x"] = predX,
				["y"] = predY,
				["z"] = predZ,
				["wxy"] = 0.5,
				["wz"] = 1.0,
			}
		elseif ST.confirmed and dtCam < 1.0 then
			if ne >= 5 then
				prior = {
					["x"] = predX,
					["y"] = predY,
					["z"] = predZ,
					["wxy"] = 0.002,
					["wz"] = 0.01,
				}
			elseif ne == 4 then
				prior = {
					["x"] = predX,
					["y"] = predY,
					["z"] = predZ,
					["wxy"] = 0.02,
					["wz"] = 0.08,
				}
			else
				prior = {
					["x"] = predX,
					["y"] = predY,
					["z"] = predZ,
					["wxy"] = 0.08,
					["wz"] = 0.25,
				}
			end
		end
		if solveMode == 0 and rotating and m > 0 and ST.confirmed then
			solveMode = 1
			DIAG.lastMode = 1
			prior = prior or {["x"] = predX, ["y"] = predY, ["z"] = predZ, ["wxy"] = 0, ["wz"] = 0}
			prior.w6, prior.v6 = KF.ratePrior, ST.camWyaw or 0
		end
		if n <= 1 and m >= 4 and ST.on then
			solveMode = 1
			DIAG.lastMode = 1
			local pInit = scanned and ST.scanPitch or ST.camPitch
			cx, cy, cz, yaw, pitch, rms, wyaw = core.FitOrbit(list, n + m, yawPred, pInit, cx0, cy0, f, tRef, now)
			local oriLim = KF.oriRms + 2.0 * math.min(math.abs(wyaw or 0), 5.0)
			if (cx == nil or rms > oriLim) and m > 5 then
				local tx, _, _, tyaw, tpitch, trms, tw = core.FitOrbit(list, n + 5, yawPred, pInit, cx0, cy0, f, tRef, now)
				local tryLim = KF.oriRms + 2.0 * math.min(math.abs(tw or 0), 5.0)
				if tx ~= nil and trms <= tryLim then
					core.AcceptOrientation(tyaw, tpitch, tw, trms, now, n == 0 and core.IsAllB(list, 5))
					return false
				end
			end
		else
			cx, cy, cz, yaw, pitch, rms, wyaw, wpitch = core.FitPnP(list, n + m, predX, predY, predZ, yawPred, ST.camPitch, cx0, cy0, f, tRef, solveMode, ST.camWyaw or 0, prior)
		end
		covMode = solveMode
	end
	if (cx == nil or rms > limit) and n >= 4 and solveMode == 0 then
		local x0, y0, z0 = ST.camOn and ST.camX or core.Center(POS.instID), ST.camOn and ST.camY or select(2, core.Center(POS.instID)), ST.camOn and ST.camZ or select(3, core.Center(POS.instID))
		if cx ~= nil then x0, y0, z0 = cx, cy, cz end
		local yInit, pInit = yaw or ST.camYaw or 0, pitch or ST.camPitch or -0.2
		local tryMode = n >= 5 and 3 or 1
		local tx, ty, tz, tyaw, tpitch, trms, tw, twp = core.FitPnP(list, n, x0, y0, z0, yInit, pInit, cx0, cy0, f, tRef, tryMode, 0, nil)
		if tx ~= nil and trms < (rms or 1e18) then
			cx, cy, cz, yaw, pitch, rms, wyaw = tx, ty, tz, tyaw, tpitch, trms, tw
			solveMode = tryMode
			wpitch, covList, covN, covMode = twp or 0, list, n, tryMode
		end
	end
	local oriLim = KF.oriRms + 2.0 * math.min(math.abs(wyaw or 0), 5.0)
	if cx ~= nil and n <= 1 and m >= 4 and rms <= oriLim and ST.on then
		local onlyB = n == 0 and core.IsAllB(list, m)
		if rms > limit or onlyB then
			core.AcceptOrientation(yaw, pitch, wyaw, rms, now, onlyB)
			return false
		end
	end
	if cx == nil or rms > limit then
		if n < KF.bootMin then
			core.Rec("X %d %d %d %.3f %.2f", n, m, solveMode, rms or -1, limit)
			ST.rejects = ST.rejects + 1
			return false
		end
		local x0, y0, z0
		if ST.on then
			x0, y0, z0 = ST.s[1], ST.s[2], ST.s[3]
		else
			x0, y0, z0 = core.Center(POS.instID)
		end
		local bestC, bestD = list[1], 1e18
		for i = 1, n do
			local du = list[i].u - cx0
			local dv = list[i].v - cy0
			local d2 = du * du + dv * dv
			if d2 < bestD then
				bestD = d2
				bestC = list[i]
			end
		end
		local ba = bestC.a
		local ddx, ddy, ddz = ba.x - x0, ba.y - y0, ba.z - z0
		local yaw0 = math.atan2(ddy, ddx)
		local pitch0 = math.atan2(ddz, math.sqrt(ddx * ddx + ddy * ddy)) - math.atan2(bestC.v - cy0, f)
		if pitch0 > 1.3 then pitch0 = 1.3 end
		if pitch0 < -1.3 then pitch0 = -1.3 end
		local offsets = {0, 1.0, -1.0, 3.14159}
		local restartMode = (not ST.camOn and solveMode == 3) and 1 or solveMode
		local restartPrior = ST.confirmed and {
			["x"] = x0,
			["y"] = y0,
			["z"] = z0,
			["wxy"] = 0.01,
			["wz"] = 0.05,
		} or nil
		local bestRms = 1e18
		for oi = 1, #offsets do
			local tx, ty, tz, tyaw, tpitch, trms, tw, twp = core.FitPnP(list, n, x0, y0, z0, yaw0 + offsets[oi], pitch0, cx0, cy0, f, tRef, restartMode, 0, restartPrior)
			if tx ~= nil and trms < bestRms then
				cx, cy, cz, yaw, pitch, rms, wyaw = tx, ty, tz, tyaw, tpitch, trms, tw
				solveMode = restartMode
				wpitch, covList, covN, covMode = twp or 0, list, n, restartMode
				bestRms = trms
				if bestRms <= 1.0 then break end
			end
		end
		if (cx == nil or rms > limit) and restartPrior ~= nil and n >= 5 then
			local freeMode = POS.moving and 1 or 0
			for oi = 1, #offsets do
				local tx, ty, tz, tyaw, tpitch, trms, tw = core.FitPnP(list, n, x0, y0, z0, yaw0 + offsets[oi], pitch0, cx0, cy0, f, tRef, freeMode, 0, nil)
				if tx ~= nil and trms < bestRms then
					cx, cy, cz, yaw, pitch, rms, wyaw = tx, ty, tz, tyaw, tpitch, trms, tw
					solveMode = freeMode
					wpitch, covList, covN, covMode = 0, list, n, freeMode
					bestRms = trms
					if bestRms <= 1.0 then break end
				end
			end
		end
	end
	if (cx == nil or rms > limit) and n >= 4 and not POS.moving and math.abs(ST.camWyaw or 0) <= 0.10 and not core.LeftButtonDown() and not core.RightButtonDown() and not core.Mouselooking() then
		local fx0, fy0, fz0 = cx or (ST.camOn and ST.camX) or core.Center(POS.instID), cy or (ST.camOn and ST.camY) or select(2, core.Center(POS.instID)), cz or (ST.camOn and ST.camZ) or select(3, core.Center(POS.instID))
		local fyaw0, fpitch0 = yaw or ST.camYaw or 0, pitch or ST.camPitch or -0.2
		local fx, fy, fz, fyaw, fpitch, frms, fNew = core.FitPnP(list, n, fx0, fy0, fz0, fyaw0, fpitch0, cx0, cy0, f, tRef, 2, f, nil)
		if fx ~= nil and frms < 0.5 and fNew > h * 0.3 and fNew < h * 4.0 then
			ST.fScale = fNew / h
			ST.fScaleFov = format("%.2f:%s", w / h, tostring(fov))
			core.Rec("K %.6f %s", ST.fScale, tostring(fov))
			cx, cy, cz, yaw, pitch, rms, wyaw = fx, fy, fz, fyaw, fpitch, frms, 0
			wpitch, covList, covN, covMode = 0, list, n, 0
		end
	end
	if (cx == nil or rms > limit) and n >= 4 then
		local bestRms, dropIdx = 1e18, nil
		local bx, by, bz, byaw, bpitch, bwyaw = nil, nil, nil, nil, nil, 0
		local sub = {}
		local subMode = n >= 5 and 1 or 0
		for drop = 1, n do
			local k = 0
			for i = 1, n do
				if i ~= drop then
					k = k + 1
					sub[k] = list[i]
				end
			end
			local sx, sy, sz, syaw, spitch, srms, sw
			if cx ~= nil then
				sx, sy, sz, syaw, spitch, srms, sw = core.FitPnP(sub, k, cx, cy, cz, yaw, pitch, cx0, cy0, f, tRef, subMode, wyaw or 0, nil)
			end
			if sx ~= nil and srms < bestRms then
				bx, by, bz, byaw, bpitch, bestRms, bwyaw, dropIdx = sx, sy, sz, syaw, spitch, srms, sw, drop
			end
		end
		if bx ~= nil and bestRms <= limit then
			core.Rec("D %d", list[dropIdx].a.key)
			ST.obs[list[dropIdx].a.key] = nil
			cx, cy, cz, yaw, pitch, rms, wyaw = bx, by, bz, byaw, bpitch, bestRms, bwyaw
			wpitch, covList, covN, covMode = 0, sub, n - 1, subMode
			n = n - 1
		end
	end
	if cx == nil or rms > limit then
		ST.rejects = ST.rejects + 1
		DIAG.solvesFail = DIAG.solvesFail + 1
		DIAG.lastN = n
		DIAG.lastRms = rms or -1
		DIAG.lastReason = cx == nil and format("fit_nil(n=%d)", n) or format("high_rms(%.1fpx>%.1f,n=%d)", rms, limit, n)
		DiagLog(format("SOLVE FAIL %s mode=%d rej=%d/%d mov=%s", DIAG.lastReason, solveMode, ST.rejects, KF.loseAfter, tostring(POS.moving)))
		if ST.rejects >= KF.loseAfter then
			ST.rejects = 0
			ST.camOn = false
			wipe(ST.obs)
			DIAG.rescans = DIAG.rescans + 1
			DiagLog("RESCAN due to rejects=" .. tostring(KF.loseAfter))
			core.ChooseVisible(now)
		end
		return false
	end
	ST.poseCov = core.PoseCov(covList, covN, cx, cy, cz, yaw, pitch, (covMode == 1 or covMode == 3) and wyaw or 0, covMode == 3 and wpitch or 0, rms, cx0, cy0, f, tRef, covMode)
	return core.AcceptPose(cx, cy, cz, yaw, pitch, (solveMode == 1 or solveMode == 3) and wyaw or 0, rms, n + math.floor(m / 2), now)
end

function core.Wake(now)
	core.Rec("W")
	POS.phase = 2
	ST.waiting = false
	ST.still = now
	ST.burstCount = 0
end

function core.Nap(now)
	if now < ST.napNext then return end
	ST.napNext = now + KF.napPing
	ST.napCount = (ST.napCount or 0) + 1
	local a = ST.napAnchor
	if POS.moving or a == nil or core.PinState(a) ~= "ok" then
		core.Wake(now)
		return
	end
	local u, v, clamped, blocked = core.ReadScreen()
	if blocked then
		POS.blockedUntil = now + 2
		return
	end
	local zoom = core.GetCameraZoomSafe()
	if clamped or u == nil or math.abs(u - ST.napU) > KF.napShiftPx or math.abs(v - ST.napV) > KF.napShiftPx or math.abs(zoom - (ST.napZoom or zoom)) > 0.05 then
		core.Wake(now)
		return
	end
	if ST.napCount % 5 == 0 then
		core.Wake(now)
		return
	end
	ST.seen = now
	core.Publish(now)
end

function core.Step(now)
	if POS.phase == 3 then
		core.Nap(now)
		return
	end
	if ST.waiting then
		ST.waitFrames = (ST.waitFrames or 0) + 1
		local a = ST.anchors[ST.cur]
		if a == nil then
			ST.waiting = false
			return
		end
		local u, v, clamped, blocked = core.ReadScreen()
		if blocked then
			DIAG.readsBlocked = DIAG.readsBlocked + 1
			DIAG.lastReason = "read_blocked"
			DiagLog("READ BLOCKED pin=" .. tostring(a.id))
			POS.blockedUntil = now + 2
			ST.waiting = false
			return
		end
		if not clamped and u == nil then
			if ST.waitFrames < 3 and (now - ST.hopAt) < 0.12 then return end
			DIAG.readsInvalid = DIAG.readsInvalid + 1
			core.Rec("I %d", a.key)
			ST.waiting = false
			ST.silent = ST.silent + 1
			local state = core.PinState(a)
			if state == "outranked" then
				DIAG.outranked = DIAG.outranked + 1
				DIAG.lastReason = "read_outranked"
				DiagLog("READ OUTRANKED pin=" .. tostring(a.id))
				POS.blockedUntil = now + 1.5
				return
			end
			DIAG.lastReason = "invalid_screen(pin=" .. tostring(a.id) .. ")"
			DiagLog(format("READ INVALID pin=%s state=%s wf=%d dt=%.0fms", tostring(a.id), tostring(state), ST.waitFrames, (now - ST.hopAt) * 1000))
			a.misses = (a.misses or 0) + 1
			if state == "refused" or a.misses >= KF.refuseAfter then core.Refuse(a, now) end
			if ST.silent >= KF.silentAfter then
				ST.silent = 0
				POS.blockedUntil = now + 2
			end
			core.Hop(now)
			return
		end
		local sameAsBefore = u ~= nil and ST.beforeU ~= nil and clamped == (ST.beforeClamped == true) and math.abs(u - ST.beforeU) < 0.005 and math.abs(v - ST.beforeV) < 0.005
		if sameAsBefore and ST.waitFrames < 2 then return end
		if sameAsBefore then
			DIAG.readsStale = DIAG.readsStale + 1
			DIAG.lastReason = format("stale_read(pin=%s,wf=%d,dt=%.0fms)", tostring(a.id), ST.waitFrames, (now - ST.hopAt) * 1000)
			DiagLog(format("READ STALE pin=%s prev=%s wf=%d dt=%.0fms uv=(%.1f,%.1f)", tostring(a.id), tostring(ST.prev and ST.prev.id), ST.waitFrames, (now - ST.hopAt) * 1000, u, v))
		end
		ST.waiting = false
		ST.silent = 0
		a.misses = 0
		local edgeBent = false
		if not clamped and u ~= nil then
			local _, _, _, sw = core.CameraMetrics()
			if sw ~= nil then
				local pad = math.max(40, sw * KF.sideMargin)
				if u < pad or u > sw - pad then edgeBent = true end
			end
		end
		if not clamped and not edgeBent then
			DIAG.readsOk = DIAG.readsOk + 1
			ST.clampedStreak = 0
			local curZoom = core.GetCameraZoomSafe()
			core.RecAnchor(a)
			core.Rec("R %d %.4f %.4f %.3f %d %d", a.key, u, v, curZoom, ST.waitFrames, sameAsBefore and 1 or 0)
			if ST.lastZoom ~= nil and math.abs(curZoom - ST.lastZoom) > 1.2 then
				wipe(ST.obs)
				if ST.cobs ~= nil then wipe(ST.cobs) end
				ST.burstCount = 0
			end
			ST.lastZoom = curZoom
			local firstHit = not ST.camOn and next(ST.obs) == nil
			if ST.cobs ~= nil then ST.cobs[a.key] = nil end
			local r = ST.obs[a.key]
			if r == nil then
				r = {}
				ST.obs[a.key] = r
			end
			r.a, r.u, r.v, r.t, r.zoom = a, u, v, now, curZoom
			ST.burstCount = (ST.burstCount or 0) + 1
			if firstHit then core.PrioritizeNear(a) end
			local trigger = ST.camOn and math.min(#ST.anchors, 5) or 4
			local bootReady = not ST.camOn and ST.burstCount < trigger and core.FreshCount(now) >= KF.bootMin
			if ST.burstCount >= trigger or bootReady or (not ST.camOn and (not ST.confirmed or not POS.moving) and ST.burstCount == 3) then
				if ST.burstCount >= trigger then ST.burstCount = 0 end
				core.Solve(now)
			end
			local spinning = math.abs(ST.camWyaw or 0) > 0.08 or core.LeftButtonDown() or core.RightButtonDown() or core.Mouselooking()
			if spinning then ST.still = now end
			if ST.confirmed and ST.camOn and not POS.moving and not spinning and now - ST.still >= KF.napAfter then
				POS.phase = 3
				ST.napAnchor = a
				ST.napU = u
				ST.napV = v
				ST.napZoom = core.GetCameraZoomSafe()
				ST.napNext = now + KF.napPing
				DIAG.lastReason = "nap"
				DiagLog("ENTER NAP pin=" .. tostring(DIAG.lastPinID))
				return
			end
		else
			DIAG.readsClamped = DIAG.readsClamped + 1
			core.RecClamped(a, u, v)
			ST.obs[a.key] = nil
			local usable = not sameAsBefore and core.AddClampedObs(a, u, v, now)
			local probe = ST.edgeProbe ~= nil and ST.edgeProbe[a.key] == true
			local solved = false
			if usable then
				ST.burstCount = (ST.burstCount or 0) + 1
				if ST.burstCount >= math.max(3, math.min(#ST.anchors, 5)) then
					ST.burstCount = 0
					solved = core.Solve(now)
				end
			end
			local fresh = usable and ST.on and (solved or now - (ST.t or 0) < KF.clampedFresh)
			if solved then
				ST.clampedStreak = 0
			elseif not probe and not fresh then
				ST.clampedStreak = (ST.clampedStreak or 0) + 1
			end
			if ST.clampedStreak >= 6 then DIAG.lastReason = format("clamped_streak(%d)", ST.clampedStreak) end
			if fresh or probe then
				DIAG.readsOk = DIAG.readsOk + 1
			elseif ST.camOn then
				ST.needReselect = true
				if ST.clampedStreak >= 4 then
					ST.camOn = false
					ST.clampedStreak = 0
					DIAG.rescans = DIAG.rescans + 1
					DiagLog("RESCAN clampedStreak=4")
					core.ChooseVisible(now)
				elseif ST.clampedStreak == 2 then
					local dtCam = now - (ST.camT or now)
					ST.camYaw = ST.camYaw + (ST.camWyaw or 0) * math.max(-0.5, math.min(0.5, dtCam))
					ST.camT = now
					core.ChooseVisible(now)
				end
			elseif ST.on and ST.camYaw ~= nil and ST.clampedStreak >= 48 then
				ST.clampedStreak = 0
				ST.rescanWraps = (ST.rescanWraps or 0) + 1
				if ST.rescanWraps % 2 == 1 then ST.cur = 0 end
			end
		end
	end
	if now < POS.blockedUntil then return end
	core.Hop(now)
end

function core.GetPauseReason()
	local qmf = QuestMapFrame
	if qmf == nil or qmf.IsVisible == nil or not qmf:IsVisible() then return nil end
	local details = qmf.DetailsFrame
	if details ~= nil and details.IsVisible ~= nil and details:IsVisible() then return "questdetails" end
	if qmf.IsMouseOver ~= nil and qmf:IsMouseOver() then return "questlog" end
	return nil
end

function core.ClearSuperTrack()
	local st = C_SuperTrack
	if st == nil then return end
	if st.ClearAllSuperTracked ~= nil then
		pcall(st.ClearAllSuperTracked)
	else
		if st.SetSuperTrackedUserWaypoint ~= nil then pcall(st.SetSuperTrackedUserWaypoint, false) end
		if st.SetSuperTrackedQuestID ~= nil then pcall(st.SetSuperTrackedQuestID, 0) end
	end
end

function core.EnterPause(reason)
	local prev = POS.pauseReason
	POS.pauseReason = reason
	ST.waiting = false
	ST.waitFrames = 0
	if reason == "questlog" and (prev == nil or ST.saved ~= nil) then
		core.Restore()
		if POS.markerHidden then core.Marker(true) end
	end
end

function core.ExitPause(now)
	POS.pauseReason = nil
	if ST.saved == nil then core.Save() end
	core.ClearSuperTrack()
	core.Marker(false)
	wipe(ST.obs)
	if ST.cobs ~= nil then wipe(ST.cobs) end
	ST.burstCount = 0
	ST.waiting = false
	ST.waitFrames = 0
	ST.silent = 0
	ST.clampedStreak = 0
	ST.prev = nil
	if POS.phase == 3 then core.Wake(now) end
end

function core.Tick(_, elapsed)
	DIAG.lastFrameMs = elapsed * 1000
	POS.elapsed = (POS.elapsed or 0) + elapsed
	local tick = (POS.pauseReason ~= nil and POS.stopAt == 0) and 0.05 or ((POS.phase == 3 and POS.stopAt == 0) and KF.tickNap or KF.tickActive)
	if tick > 0 and POS.elapsed < tick then return end
	POS.elapsed = 0
	local now = GetTime()
	if POS.stopAt > 0 then
		if now >= POS.stopAt then impl.Stop() end
		return
	end
	local pauseReason = core.GetPauseReason()
	if pauseReason ~= nil then
		if POS.pauseReason ~= pauseReason then core.EnterPause(pauseReason) end
		return
	elseif POS.pauseReason ~= nil then
		core.ExitPause(now)
	end
	pcall(core.DeadReckon, now)
	if now < POS.blockedUntil then return end
	local ok, err = pcall(core.Step, now)
	if not ok then
		POS.blockedUntil = now + 1.5
		ST.lastError = tostring(err)
	end
end

function core.Started(now)
	if POS.moving then return end
	core.Rec("M 1")
	POS.moving = true
	POS.moveStart = now
	POS.motionSince = now
	if POS.active and POS.phase == 3 then core.Wake(now) end
end

function core.Stopped(now)
	if not POS.moving then return end
	core.Rec("M 0")
	POS.moving = false
	POS.moveStart = 0
	POS.motionSince = now
	ST.still = now
	ST.s[4], ST.s[5], ST.s[6] = 0, 0, 0
	if ST.trail ~= nil then wipe(ST.trail) end
	ST.headingT = 0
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
			if kind ~= nil and id ~= nil and ST.used[kind * 100000 + id] then return nil end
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
		if ok and kind ~= nil and id ~= nil and ST.used[kind * 100000 + id] then pcall(st.ClearSuperTrackedMapPin) end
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
	POS.markerHidden = not show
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

function impl.CameraMetrics()
	return core.CameraMetrics()
end

function impl.IsAvailable()
	return ENABLED and C_SuperTrack ~= nil and C_SuperTrack.SetSuperTrackedMapPin ~= nil and C_Navigation ~= nil and C_Navigation.GetFrame ~= nil and C_Navigation.HasValidScreenPosition ~= nil and C_Navigation.WasClampedToScreen ~= nil and reg.data ~= nil
end

function impl.Start(instID)
	if not impl.IsAvailable() or instID == nil or POS.probePaused == true then return false end
	if POS.active and POS.instID == instID then return true end
	if POS.active then impl.Stop() end
	if ST.refusedInst ~= instID then
		wipe(ST.refused)
		ST.refusedInst = instID
	end
	POS.instID = instID
	core.BuildPool()
	if ST.pool == nil or #ST.pool < KF.bootMin then
		POS.instID = nil
		return false
	end
	EnsureFrames()
	local pauseReason = core.GetPauseReason()
	POS.pauseReason = pauseReason
	if pauseReason == nil then
		core.Save()
		core.ClearSuperTrack()
		core.Marker(false)
	else
		ST.saved = nil
		POS.markerHidden = false
	end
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
	-- the camera sits behind the character after a loading screen
	ST.headYaw, ST.headT, ST.camOff, ST.disp = nil, 0, 0, nil
	ST.camSwing = core.CVarNumber("cameraSmoothStyle", 0) ~= 0
	core.Restart(now)
	core.ChooseVisible(now)
	ST.prev = nil
	ST.waiting = false
	ST.waitFrames = 0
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
	POS.pauseReason = nil
	if reg.driver ~= nil then reg.driver:Hide() end
	ST.on = false
	ST.camOn = false
	ST.napAnchor = nil
	ST.waiting = false
	if ST.trail ~= nil then wipe(ST.trail) end
	ST.headingT = 0
	ST.lastZoom = nil
	ST.headYaw, ST.headT, ST.camOff, ST.disp = nil, 0, nil, nil
	POS.fix.valid = false
	POS.fix.confirmed = false
	POS.fix.headingTime = 0
	if core.GetPauseReason() ~= "questdetails" then
		core.Restore()
	else
		ST.saved = nil
	end
	if POS.markerHidden then core.Marker(true) end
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
	if not POS.active or not ST.on or not ST.confirmed then return nil end
	local now = GetTime()
	local s = ST.s
	local ahead = 0
	if POS.moving and ST.camOn and ST.rejects == 0 then ahead = math.max(0, math.min(now - ST.t, KF.extrapolate)) end
	if POS.moving and now - ST.t > KF.extrapolate then ahead = math.min(now - ST.t, KF.drAfter) end
	local dr = ST.dr
	local ox, oy, oz = 0, 0, 0
	if dr ~= nil then ox, oy, oz = dr[1], dr[2], dr[3] end
	local std = core.Std() + (ST.drTime or 0) * 1.0
	return s[1] + s[4] * ahead + ox, s[2] + s[5] * ahead + oy, s[3] + oz, POS.fix.heading, now - ST.seen, std, POS.phase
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

function impl.GetFloorBand(artKey)
	if artKey == nil then return nil end
	local key = ExtractArtKey(artKey)
	if key == nil then return nil end
	local store = reg.data
	if store == nil or store.floors == nil then return nil end
	return store.floors[key]
end

function impl.EvalFloorBand(band, wx, wy, wz, padXY, padZ)
	local boxes = band[5]
	if boxes ~= nil then
		local inside = false
		local bestVol = 1e30
		local bestDist2 = 1e30
		for i = 1, #boxes do
			local b = boxes[i]
			if wx ~= nil and wy ~= nil and wx >= b[1] - padXY and wx <= b[2] + padXY and wy >= b[3] - padXY and wy <= b[4] + padXY and (wz == nil or (wz >= b[5] - padZ and wz <= b[6] + padZ)) then
				local v = math.max(1, b[2] - b[1]) * math.max(1, b[4] - b[3]) * math.max(1, b[6] - b[5])
				if not inside or v < bestVol then
					inside = true
					bestVol = v
				end
			elseif not inside then
				local dx = 0
				local dy = 0
				if wx ~= nil then
					if wx < b[1] then
						dx = b[1] - wx
					elseif wx > b[2] then
						dx = wx - b[2]
					end
				end
				if wy ~= nil then
					if wy < b[3] then
						dy = b[3] - wy
					elseif wy > b[4] then
						dy = wy - b[4]
					end
				end
				local dz = 0
				if wz ~= nil then
					if wz < b[5] then
						dz = b[5] - wz
					elseif wz > b[6] then
						dz = wz - b[6]
					end
				end
				local d2 = dx * dx + dy * dy + dz * dz
				if d2 < bestDist2 then bestDist2 = d2 end
			end
		end
		if inside then return true, bestVol, 0 end
		return false, 1e30, bestDist2
	end
	if wz == nil then return false, 1e30, 1e30 end
	if wz >= band[2] - padZ and wz <= band[3] + padZ then
		return true, 1e12, math.abs(wz - (band[2] + band[3]) * 0.5)
	end
	local dz = wz < band[2] and (band[2] - wz) or (wz - band[3])
	return false, 1e30, dz * dz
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
		local nx, ny, nz = UnitPosition("player")
		if not IsSecret(nx) and not IsSecret(ny) and type(nx) == "number" and type(ny) == "number" then
			impl.Release(ownerKey)
			wx, wy, age = nx, ny, 0
			if not IsSecret(nz) and type(nz) == "number" then wz = nz end
		end
	end
	if wx == nil then
		usedTrilateration = true
		impl.Request(ownerKey, curInst)
		local fx, fy, fz, fhead, fage = impl.Get()
		if fx ~= nil then
			wx, wy, wz, heading, age = fx, fy, fz, fhead, fage
		end
	end
	if wx == nil then return nil end
	local liveFacing = nil
	if GetPlayerFacing ~= nil then
		local f = GetPlayerFacing()
		if not IsSecret(f) and type(f) == "number" then liveFacing = f end
	end
	local camFacing = nil
	if usedTrilateration and liveFacing == nil then
		core.UpdateFacing(now)
		camFacing = core.Facing(now)
	end
	local facing = liveFacing or camFacing
	if facing == nil then facing = heading end
	if usedTrilateration then wx, wy, wz, facing = core.SmoothDisplay(now, wx, wy, wz or 0, facing) end
	local movedLongEnough = POS.moving == true and (POS.moveStart or 0) > 0 and (now - POS.moveStart) >= KF.arrowDelay
	local showArrow = false
	if movedLongEnough and facing ~= nil then
		if liveFacing ~= nil or camFacing ~= nil then
			showArrow = true
		elseif usedTrilateration then
			local ht = POS.fix.headingTime or 0
			if ht > 0 and ht >= POS.motionSince and (now - ht) <= KF.headingMaxAge and (age == nil or age <= 1.5) then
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
	local wx, wy, wz, facing, age, showArrow = impl.GetLive(GROUP_LEASE, curInst, true)
	if wx == nil or wy == nil or (age ~= nil and age > 25.0) then return end
	local isRaid = grp.IsRaidSize()
	local minGap = isRaid and 2.5 or 1.2
	local idleGap = isRaid and 10.0 or 6.0
	local dt = now - (GROUP.lastSendTime or 0)
	if dt < minGap then return end
	local moving = showArrow == true and (age == nil or age <= POS_MAX_AGE)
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
	local watchGap = grp.IsRaidSize() and 15 or 10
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
		local ttl = grp.IsRaidSize() and 60 or 45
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
		pcall(gf.RegisterEvent, gf, "PLAYER_REGEN_ENABLED")
		reg.groupFrame = gf
	end
	reg.groupFrame:SetScript("OnEvent", function(_, event, ...)
		if event == "CHAT_MSG_ADDON" then
			grp.OnAddonMessage(...)
		elseif event == "PLAYER_REGEN_ENABLED" then
			GROUP.lastWatchSent = 0
			GROUP.sendBackoff = 0
			local now = GetTime()
			if (GROUP.watchUntil or 0) > now then
				GROUP.forceSend = true
				grp.ShareTick(now)
			end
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
	local staleAge = grp.IsRaidSize() and 35 or 25
	local dropAge = 180
	for key, peer in pairs(GROUP.peers) do
		local age = now - (peer.time or 0)
		local unit = grp.FindUnit(peer.sender) or grp.FindUnit(peer.name)
		local uName, uClass, uDead, uLeader, uOnline, uRace, uSex, uFaction, uTaxi, uGhost = grp.GetUnitMeta(unit, peer.name, peer.class, peer.race, peer.sex)
		if age > dropAge or (age > staleAge and (unit == nil or not uOnline)) then
			GROUP.peers[key] = nil
		elseif peer.instID == instID and not grpSeen[key] then
			if uOnline and not grpSeen[strlower(uName or key)] then
				local ix = peer.targetX
				local iy = peer.targetY
				if peer.lerpDur > 0 then
					local f = math.min(1, math.max(0, (now - peer.lerpStart) / peer.lerpDur))
					ix = peer.prevX + (peer.targetX - peer.prevX) * f
					iy = peer.prevY + (peer.targetY - peer.prevY) * f
				end
				local isStale = age > staleAge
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
				row.moving = not isStale and peer.moving == true
				row.dead = uDead
				row.leader = uLeader
				row.stale = isStale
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
	return POS.active == true and POS.pauseReason == nil
end

function D4:GetInstancePositionPauseReason()
	if POS.active ~= true then return nil, nil end
	return POS.pauseReason, POS.instID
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

function D4:FindBestInstanceLevelForPosition(levels, margin)
	if type(levels) ~= "table" or #levels == 0 then return nil, nil end
	local curInst = GetCurrentInstanceID()
	if curInst == nil then return nil, nil end
	local wx, wy, wz = nil, nil, nil
	if UnitPosition ~= nil then
		local nx, ny, nz = UnitPosition("player")
		if not IsSecret(nx) and not IsSecret(ny) and type(nx) == "number" and type(ny) == "number" then
			wx, wy = nx, ny
			if not IsSecret(nz) and type(nz) == "number" then wz = nz end
		end
	end
	if wx == nil then
		wx, wy, wz = reg.impl.Get()
	end
	if wx == nil or wy == nil then return nil, nil end
	local m = margin or 0
	local getBand = reg.impl and reg.impl.GetFloorBand
	local evalBand = reg.impl and reg.impl.EvalFloorBand
	local bestIdx, bestInside, bestVol, bestDist = nil, false, 1e30, 1e30
	local anyBandlessInArt = false
	if getBand ~= nil and evalBand ~= nil then
		for i = 1, #levels do
			local level = levels[i]
			local artKey = type(level) == "table" and (level.file or level.key) or nil
			local band = artKey ~= nil and getBand(artKey) or nil
			if band ~= nil and band[1] == curInst then
				local inside, vol, dist = evalBand(band, wx, wy, wz, 0, 0)
				local better = bestIdx == nil
				if not better and inside ~= bestInside then
					better = inside
				elseif not better and inside then
					better = vol < bestVol or (vol == bestVol and dist < bestDist)
				elseif not better then
					better = dist < bestDist
				end
				if better then
					bestIdx, bestInside, bestVol, bestDist = i, inside, vol, dist
				end
			elseif artKey ~= nil and not anyBandlessInArt then
				local bounds = reg.impl.GetArtBounds(artKey)
				if bounds ~= nil and bounds[1] == curInst then
					local u, v = D4:InstanceArtUV(bounds, wx, wy)
					if u >= -m and u <= 1 + m and v >= -m and v <= 1 + m then anyBandlessInArt = true end
				end
			end
		end
		if bestIdx ~= nil and (bestInside or (not anyBandlessInArt and bestDist <= 3600)) then
			return levels[bestIdx], bestIdx
		end
	end
	local artIdx, artStrict, artCenterDist = nil, false, 1e30
	for i = 1, #levels do
		local level = levels[i]
		local artKey = type(level) == "table" and (level.file or level.key) or nil
		local bounds = artKey ~= nil and reg.impl.GetArtBounds(artKey) or nil
		if bounds ~= nil and bounds[1] == curInst then
			local u, v = D4:InstanceArtUV(bounds, wx, wy)
			if u >= -m and u <= 1 + m and v >= -m and v <= 1 + m then
				local strict = u >= 0 and u <= 1 and v >= 0 and v <= 1
				local du, dv = u - 0.5, v - 0.5
				local centerDist = du * du + dv * dv
				if artIdx == nil or (strict ~= artStrict and strict) or (strict == artStrict and centerDist < artCenterDist) then
					artIdx, artStrict, artCenterDist = i, strict, centerDist
				end
			end
		end
	end
	if artIdx ~= nil then return levels[artIdx], artIdx end
	return nil, nil
end

function D4:GetLiveInstancePosition(ownerKey, instID, enabled)
	return reg.impl.GetLive(ownerKey, instID, enabled)
end

function D4:GetDefaultInstanceFloorIndex(levels)
	if type(levels) ~= "table" or #levels == 0 then return 1 end
	local getBand = reg.impl and reg.impl.GetFloorBand
	if getBand == nil then return 1 end
	for i = 1, #levels do
		local level = levels[i]
		local band = level ~= nil and getBand(level.file or level.key) or nil
		if band ~= nil and band[4] == true then return i end
	end
	return 1
end

function D4:FindInstanceFloorForPosition(levels, curIndex, wx, wy, wz, hyst)
	if type(levels) ~= "table" or #levels < 2 or type(wz) ~= "number" then return nil end
	local getBand = reg.impl and reg.impl.GetFloorBand
	local evalBand = reg.impl and reg.impl.EvalFloorBand
	if getBand == nil or evalBand == nil then return nil end
	local instID = nil
	local matched = 0
	for i = 1, #levels do
		local level = levels[i]
		local band = level ~= nil and getBand(level.file or level.key) or nil
		if band ~= nil then
			if instID == nil then instID = band[1] end
			if band[1] == instID then matched = matched + 1 end
		end
	end
	if instID == nil or matched < 2 then return nil end
	local bestIdx, bestInside, bestVol, bestDist = nil, false, 1e30, 1e30
	for i = 1, #levels do
		local level = levels[i]
		local band = level ~= nil and getBand(level.file or level.key) or nil
		if band ~= nil and band[1] == instID then
			local inside, vol, dist = evalBand(band, wx, wy, wz, 0, 0)
			local better = bestIdx == nil
			if not better then
				if inside ~= bestInside then
					better = inside
				elseif inside then
					if vol ~= bestVol then
						better = vol < bestVol
					else
						better = dist < bestDist
					end
				else
					better = dist < bestDist
				end
			end
			if better then
				bestIdx, bestInside, bestVol, bestDist = i, inside, vol, dist
			end
		end
	end
	if bestIdx == nil then return nil end
	local padZ = hyst or 2.0
	if curIndex ~= nil and bestIdx ~= curIndex and levels[curIndex] ~= nil then
		local curBand = getBand(levels[curIndex].file or levels[curIndex].key)
		if curBand ~= nil and curBand[1] == instID then
			local curInside, curVol = evalBand(curBand, wx, wy, wz, padZ * 1.5, padZ)
			if curInside and not (bestInside and bestVol < curVol * 0.5) then
				return curIndex
			end
		end
	end
	return bestIdx
end

local FLOOR_TRANSITION_MIN_RADIUS = 18
local FLOOR_TRANSITION_MAX_RADIUS = 40
local FLOOR_TRANSITION_SPAN_RATIO = 0.08
local FLOOR_TRANSITION_ESCAPE_DIST = 45

local function FloorLevelPinID(level)
	if type(level) ~= "table" then return nil end
	local key = ExtractArtKey(level.file or level.key)
	if key ~= nil then
		local base, sub = strmatch(key, "^(%d+)_(%d+)$")
		if base ~= nil then return tonumber(base) * 1000 + tonumber(sub) end
		local num = tonumber(key)
		if num ~= nil then return num end
	end
	if type(level.id) == "number" then return level.id end
	if type(level.key) == "number" then return level.key end
	return nil
end

local function FloorTransitionRadius(bounds)
	if type(bounds) ~= "table" then return FLOOR_TRANSITION_MIN_RADIUS end
	local spanX = math.abs((bounds[3] or 0) - (bounds[2] or 0))
	local spanY = math.abs((bounds[5] or 0) - (bounds[4] or 0))
	local span = math.min(spanX, spanY)
	if span <= 0 then return FLOOR_TRANSITION_MIN_RADIUS end
	return math.max(FLOOR_TRANSITION_MIN_RADIUS, math.min(FLOOR_TRANSITION_MAX_RADIUS, span * FLOOR_TRANSITION_SPAN_RATIO))
end

local function IsNearFloorTransition(pins, srcPinID, dstPinID, bounds, wx, wy)
	local rows = pins[srcPinID]
	if type(rows) ~= "table" or type(bounds) ~= "table" then return false end
	local radius = FloorTransitionRadius(bounds)
	local maxD2 = radius * radius
	for i = 1, #rows do
		local row = rows[i]
		if type(row) == "table" and row[1] == "level" and row[4] == dstPinID and type(row[2]) == "number" and type(row[3]) == "number" then
			local tx, ty = D4:InstanceArtWorld(bounds, row[2], row[3])
			if tx ~= nil and ty ~= nil then
				local dx = wx - tx
				local dy = wy - ty
				if dx * dx + dy * dy <= maxD2 then return true end
			end
		end
	end
	return false
end

local function FloorHasAnyTransition(pins, levels, pinID)
	local rows = pins[pinID]
	if type(rows) == "table" then
		for i = 1, #rows do
			local row = rows[i]
			if type(row) == "table" and row[1] == "level" then return true end
		end
	end
	for i = 1, #levels do
		local otherID = FloorLevelPinID(levels[i])
		if otherID ~= nil and otherID ~= pinID then
			local otherRows = pins[otherID]
			if type(otherRows) == "table" then
				for j = 1, #otherRows do
					local row = otherRows[j]
					if type(row) == "table" and row[1] == "level" and row[4] == pinID then return true end
				end
			end
		end
	end
	return false
end

function D4:CanAutoSwitchInstanceFloor(levels, fromIndex, toIndex, wx, wy, wz)
	if type(levels) ~= "table" or fromIndex == nil or toIndex == nil or fromIndex == toIndex then return true end
	local pins = D4.INSTANCEMAPPINS
	if type(pins) ~= "table" then return true end
	local fromLevel = levels[fromIndex]
	local toLevel = levels[toIndex]
	local fromPinID = FloorLevelPinID(fromLevel)
	local toPinID = FloorLevelPinID(toLevel)
	if fromPinID == nil or toPinID == nil then return true end
	if not FloorHasAnyTransition(pins, levels, fromPinID) then return true end
	local getBounds = reg.impl and reg.impl.GetArtBounds
	if getBounds == nil then return true end
	local fromBounds = getBounds(fromLevel.file or fromLevel.key)
	if IsNearFloorTransition(pins, fromPinID, toPinID, fromBounds, wx, wy) then return true end
	local toBounds = getBounds(toLevel.file or toLevel.key)
	if IsNearFloorTransition(pins, toPinID, fromPinID, toBounds, wx, wy) then return true end
	local getBand = reg.impl and reg.impl.GetFloorBand
	local evalBand = reg.impl and reg.impl.EvalFloorBand
	if getBand ~= nil and evalBand ~= nil and wz ~= nil then
		local fromBand = getBand(fromLevel.file or fromLevel.key)
		local toBand = getBand(toLevel.file or toLevel.key)
		if fromBand ~= nil and toBand ~= nil then
			local fromInside, _, fromDist2 = evalBand(fromBand, wx, wy, wz, 0, 0)
			local toInside = evalBand(toBand, wx, wy, wz, 0, 0)
			if not fromInside and toInside and fromDist2 >= FLOOR_TRANSITION_ESCAPE_DIST * FLOOR_TRANSITION_ESCAPE_DIST then
				return true
			end
		end
	end
	return false
end

function D4:ResetInstanceAutoFloor(state)
	if type(state) ~= "table" then return end
	state.instID = nil
	state.lastAuto = nil
	state.manual = false
	state.cand = nil
	state.candSince = nil
end

function D4:MarkInstanceFloorManual(state)
	if type(state) ~= "table" then return end
	state.manual = true
	state.cand = nil
	state.candSince = nil
end

function D4:UpdateInstanceAutoFloor(state, levels, curIndex, ownerKey, enabled)
	if type(state) ~= "table" or type(levels) ~= "table" or #levels < 2 or enabled == false then return nil end
	local getBand = reg.impl and reg.impl.GetFloorBand
	if getBand == nil then return nil end
	local instID = nil
	local matched = 0
	for i = 1, #levels do
		local level = levels[i]
		local band = level ~= nil and getBand(level.file or level.key) or nil
		if band ~= nil then
			if instID == nil then instID = band[1] end
			if band[1] == instID then matched = matched + 1 end
		end
	end
	if instID == nil or matched < 2 then return nil end
	if GetCurrentInstanceID() ~= instID then
		if state.instID ~= nil then D4:ResetInstanceAutoFloor(state) end
		return nil
	end
	if state.instID ~= instID then
		D4:ResetInstanceAutoFloor(state)
		state.instID = instID
	end
	local wx, wy, wz = reg.impl.GetLive(ownerKey, instID, enabled)
	if wx == nil or wy == nil or wz == nil then return nil end
	local phys = D4:FindInstanceFloorForPosition(levels, state.lastAuto or curIndex, wx, wy, wz, 2.0)
	if phys == nil then return nil end
	local now = GetTime()
	if state.lastAuto == nil then
		state.lastAuto = phys
		state.cand = nil
		state.candSince = nil
		if not state.manual and phys ~= curIndex then return phys end
		return nil
	end
	if phys == state.lastAuto then
		state.cand = nil
		state.candSince = nil
		if not state.manual and phys ~= curIndex then return phys end
		return nil
	end
	if not D4:CanAutoSwitchInstanceFloor(levels, state.lastAuto, phys, wx, wy, wz) then
		state.cand = nil
		state.candSince = nil
		return nil
	end
	if state.cand ~= phys then
		state.cand = phys
		state.candSince = now
		return nil
	end
	if (now - (state.candSince or now)) < 0.6 then return nil end
	state.lastAuto = phys
	state.manual = false
	state.cand = nil
	state.candSince = nil
	if phys ~= curIndex then return phys end
	return nil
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
		if pin._d4Rot == nil or math.abs(math.atan2(math.sin(row.facing - pin._d4Rot), math.cos(row.facing - pin._d4Rot))) > 0.01 then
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
	pin:SetAlpha(row.stale == true and 0.65 or 1)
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
		arrow._d4U = nil
		arrow._d4V = nil
		arrow._d4Rot = nil
		return false
	end
	local dx = bounds[3] - bounds[2]
	local dy = bounds[5] - bounds[4]
	local aw = artTex:GetWidth() or 0
	local ah = artTex:GetHeight() or 0
	if dx <= 0 or dy <= 0 or aw <= 0 or ah <= 0 then
		if arrow:IsShown() then arrow:Hide() end
		arrow._d4U = nil
		arrow._d4V = nil
		return false
	end
	local u, v = D4:InstanceArtUV(bounds, wx, wy)
	if facing ~= nil and bounds[6] ~= nil then facing = facing + D4:InstanceArtFacingOffset(bounds, aw, ah) end
	if u < -0.06 or u > 1.06 or v < -0.06 or v > 1.06 then
		if arrow:IsShown() then arrow:Hide() end
		arrow._d4X = nil
		arrow._d4Y = nil
		arrow._d4U = nil
		arrow._d4V = nil
		arrow._d4Rot = nil
		return false
	end
	arrow._d4U = u
	arrow._d4V = v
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
	return true, u, v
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

function grp.NormName(name)
	if type(name) ~= "string" or name == "" then return nil end
	local short = strmatch(name, "^([^%-]+)") or name
	return strlower(short)
end

function D4:FindInstanceMemberPoint(arrow, layer, member)
	if member == nil then return nil end
	if member.isPlayer then
		if arrow ~= nil and arrow:IsShown() and arrow._d4X ~= nil then return arrow._d4X, arrow._d4Y end
		return nil
	end
	if layer == nil then return nil end
	local target = grp.NormName(member.name)
	if target == nil then return nil end
	for i = 1, layer.activeCount or 0 do
		local pin = layer.pins[i]
		if pin ~= nil and pin:IsShown() and pin._d4X ~= nil and grp.NormName(pin._d4Name) == target then return pin._d4X, pin._d4Y end
	end
	return nil
end

function D4:IsSameInstanceMember(a, b)
	if a == nil or b == nil then return false end
	if a.isPlayer or b.isPlayer then return a.isPlayer == b.isPlayer end
	local na, nb = grp.NormName(a.name), grp.NormName(b.name)
	return na ~= nil and na == nb
end

local function ShowGroupListRowTooltip(row)
	local member = row.member
	if member == nil then return end
	local host = row._d4List.host
	local following = host.isFollowing(member)
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(member.name or "", row.r or 1, row.g or 1, row.b or 1)
	if row.hasPos then
		GameTooltip:AddLine(D4:Trans("LID_MAPCENTERMEMBER"), 0.25, 1, 0.25)
	else
		local key = member.key or grp.NormName(member.name)
		local textKey = "LID_MAPNOPOSITION"
		if member.isPlayer then
			textKey = "LID_MAPNOPOSITIONSELF"
		elseif key ~= nil and GROUP.peers[key] ~= nil then
			textKey = "LID_MAPNOPOSITIONELSEWHERE"
		end
		GameTooltip:AddLine(D4:Trans(textKey), 0.65, 0.65, 0.65, true)
	end
	GameTooltip:AddLine(D4:Trans(following and "LID_MAPUNFOLLOWMEMBER" or "LID_MAPFOLLOWMEMBER"), 0.25, 1, 0.25)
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
		else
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

local function GetGroupListSide(parent)
	local top, bottom = parent:GetTop(), parent:GetBottom()
	local screen = UIParent ~= nil and UIParent:GetHeight() or nil
	if top == nil or bottom == nil or screen == nil or screen <= 0 then return "LEFT" end
	local center = (top + bottom) * 0.5 * parent:GetEffectiveScale() / UIParent:GetEffectiveScale()
	if center >= screen * 2 / 3 then return "TOPLEFT" end
	if center <= screen / 3 then return "BOTTOMLEFT" end
	return "LEFT"
end

local function AnchorGroupList(list)
	local parent = list:GetParent()
	local side = GetGroupListSide(parent)
	local pill = side == "BOTTOMLEFT" and parent.creditPill ~= nil and parent.creditPill:IsShown() and parent.creditPill or nil
	local key = pill ~= nil and "PILL" or side
	if list.anchorKey == key then return end
	list.anchorKey = key
	list:ClearAllPoints()
	if pill ~= nil then
		list:SetPoint("BOTTOMLEFT", pill, "TOPLEFT", -4, 4)
	elseif side == "TOPLEFT" then
		list:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, -6)
	elseif side == "BOTTOMLEFT" then
		list:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 6, 6)
	else
		list:SetPoint("LEFT", parent, "LEFT", 6, 0)
	end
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
		local following = host.isFollowing(member)
		if row.hasPos then
			row.name:SetTextColor(row.r, row.g, row.b)
			row:SetAlpha(1)
		elseif following then
			row.name:SetTextColor(row.r, row.g, row.b)
			row:SetAlpha(0.85)
		else
			row.name:SetTextColor(0.55, 0.55, 0.55)
			row:SetAlpha(0.55)
		end
		if row.pin.portrait and row.pin.portrait.SetDesaturated then row.pin.portrait:SetDesaturated(not row.hasPos or member.dead == true) end
		if following then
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
	AnchorGroupList(list)
	list:Show()
end

function D4:CreateInstanceGroupList(parent, level, host)
	local list = CreateFrame("Frame", nil, parent)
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
	local hasAffine = type(mapData.affine) == "table"
	if not hasAffine and (mapData.wx == nil or mapData.wy == nil or mapData.ps == nil) then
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
	local facingOffset = hasAffine and math.atan2(-mapData.affine[1] * mapData.w, -mapData.affine[4] * mapData.h) or 0
	for i = 1, count do
		local row = grpScratch[i]
		local px, py
		if hasAffine then
			local m = mapData.affine
			px = (m[1] * row.x + m[2] * row.y + m[3]) * mapData.w
			py = (m[4] * row.x + m[5] * row.y + m[6]) * mapData.h
		else
			px = (mapData.wy - row.y) * mapData.ps
			py = (mapData.wx - row.x) * mapData.ps
		end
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
			local rowFacing = row.facing
			if rowFacing ~= nil and facingOffset ~= 0 then row.facing = rowFacing + facingOffset end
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
	if POS.pauseReason ~= nil then pName = pName .. "(paused:" .. POS.pauseReason .. ")" end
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
