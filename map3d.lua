local _, MapUtils = ...

local Map3D = {
	mediaPath = "Interface\\AddOns\\MapUtils_3D\\media\\map3d\\",
	oceanPath = "Interface\\AddOns\\MapUtils_3D\\media\\map3d\\ocean_tile",
	maelstromPath = "Interface\\AddOns\\MapUtils_3D\\media\\map3d\\maelstrom",
	oceanPad = 3,
	oceanTileScale = 0.44,
	maelstromU = 0.482,
	maelstromV = 0.515,
	maelstromSize = 0.28,
	blocks = {},
	tiers = {},
	hasData = false,
	frame = nil,
	oceanTex = nil,
	oceanTex2 = nil,
	maelstromTex = nil,
	oceanRepX = nil,
	oceanRepY = nil,
	oceanRepX2 = nil,
	oceanRepY2 = nil,
	waterAccum = 0,
	waterStep = 1 / 30,
	waterAnimActive = false,
	pool = {},
	active = {},
	wanted = {},
	intersections = {},
	fallbackWait = {},
	lastCtx = {},
	savedEntries = {},
	state = {},
	lastBaseAlpha = 0,
	lastExplorationGen = -1,
	clockGen = 0,
	clockPending = nil,
	clockInterval = 30,
	removeMask = nil,
	treeFadeStart = 160,
	treeFadeEnd = 290,
	roofFadeStart = 210,
	roofFadeEnd = 340,
	prefetchPerFrame = 4,
	fallbackTimeout = 1.5,
}

local LAYER_OFFSET = {
	["base"] = 0,
	["roofs"] = 1,
	["trees"] = 2,
}

local LAYERS = {"base", "roofs", "trees"}

local TIME_MODES = {
	["STATIC"] = true,
	["SERVER"] = true,
	["LOCAL"] = true,
}

local DAY_NIGHT_KEYS = {
	{0.0, 0.36, 0.44, 0.68, 0.28, 0.24, 0.32, 0.56},
	{4.0, 0.38, 0.46, 0.70, 0.26, 0.26, 0.34, 0.58},
	{5.5, 0.62, 0.54, 0.68, 0.14, 0.48, 0.46, 0.64},
	{7.0, 1.00, 0.76, 0.62, 0.04, 0.86, 0.70, 0.68},
	{8.5, 1.00, 0.94, 0.86, 0.00, 0.96, 0.94, 0.92},
	{10.0, 1.00, 1.00, 1.00, 0.00, 1.00, 1.00, 1.00},
	{12.0, 1.00, 1.00, 1.00, 0.00, 1.00, 1.00, 1.00},
	{16.0, 1.00, 1.00, 1.00, 0.00, 1.00, 1.00, 1.00},
	{17.5, 1.00, 0.88, 0.72, 0.00, 0.94, 0.86, 0.78},
	{19.0, 0.98, 0.66, 0.52, 0.05, 0.76, 0.56, 0.62},
	{20.5, 0.56, 0.48, 0.72, 0.18, 0.42, 0.40, 0.66},
	{22.0, 0.38, 0.46, 0.70, 0.26, 0.26, 0.34, 0.58},
	{24.0, 0.36, 0.44, 0.68, 0.28, 0.24, 0.32, 0.56},
}

local FOG_SHROUD_R = 0.32
local FOG_SHROUD_G = 0.37
local FOG_SHROUD_B = 0.46
local FOG_SHROUD_DESAT = 0.85
local TWO_PI = math.pi * 2

local BLUR_TAPS = {
	{0.000, 0.000, 1.000, ":b:1"},
	{-0.032, 0.000, 0.394, ":b:2"},
	{0.032, 0.000, 0.283, ":b:3"},
	{0.000, -0.032, 0.220, ":b:4"},
	{0.000, 0.032, 0.181, ":b:5"},
	{-0.058, -0.058, 0.089, ":b:6"},
	{0.058, -0.058, 0.081, ":b:7"},
	{-0.058, 0.058, 0.075, ":b:8"},
	{0.058, 0.058, 0.070, ":b:9"},
}

local function Smooth(value, startVal, endVal)
	if endVal <= startVal then return value >= endVal and 1 or 0 end
	local t = math.max(0, math.min(1, (value - startVal) / (endVal - startVal)))

	return t * t * (3 - 2 * t)
end

local function SoftTexture(tex)
	if tex.SetSnapToPixelGrid ~= nil then tex:SetSnapToPixelGrid(false) end
	if tex.SetTexelSnappingBias ~= nil then tex:SetTexelSnappingBias(0) end

	return tex
end

local function IsTextureLoaded(tex)
	if tex == nil then return false end
	if tex.IsObjectLoaded == nil then return true end

	return tex:IsObjectLoaded() == true
end

local function ApplyDesaturation(tex, amount)
	if tex.placedDesat ~= nil and math.abs(tex.placedDesat - amount) <= 0.002 then return end
	tex.placedDesat = amount
	if tex.SetDesaturation ~= nil then
		tex:SetDesaturation(amount)
	elseif tex.SetDesaturated ~= nil then
		tex:SetDesaturated(amount >= 0.5)
	end
end

local function ApplyVertexColor(tex, r, g, b)
	if tex.placedR ~= nil and math.abs(tex.placedR - r) <= 0.002 and math.abs(tex.placedG - g) <= 0.002 and math.abs(tex.placedB - b) <= 0.002 then return end
	tex.placedR, tex.placedG, tex.placedB = r, g, b
	tex:SetVertexColor(r, g, b, 1)
end

local function ReleaseTexture(key, tex)
	tex:Hide()
	if tex.explorationMask ~= nil then
		if Map3D.removeMask ~= nil then
			Map3D.removeMask(tex, tex.explorationMask)
		elseif tex.RemoveMaskTexture ~= nil then
			tex:RemoveMaskTexture(tex.explorationMask)
		end
		tex.explorationMask = nil
	end
	if tex.isCropped then
		tex:SetTexCoord(0, 1, 0, 1)
		tex.isCropped = nil
		tex.placedU0, tex.placedU1, tex.placedV0, tex.placedV1 = nil, nil, nil, nil
	end
	Map3D.active[key] = nil
	tinsert(Map3D.pool, tex)
end

local function ReleaseUnused(wanted)
	for key, tex in pairs(Map3D.active) do
		if wanted == nil or not wanted[key] then ReleaseTexture(key, tex) end
	end
end

local function ReleaseExploredTextures()
	for key, tex in pairs(Map3D.active) do
		if tex.explorationMask ~= nil then ReleaseTexture(key, tex) end
	end
end

local function PrepareBlockCells(block)
	local cells = {}
	for _, layer in ipairs(LAYERS) do
		local tileMap = block[layer]
		if type(tileMap) == "table" then
			local grid = block[layer .. "Grid"] or block.grid or 1
			local list = {}
			for cellIdx, texName in pairs(tileMap) do
				local gx = cellIdx % grid
				local gy = (cellIdx - gx) / grid
				tinsert(list, {
					idx = cellIdx,
					gx = gx,
					gy = gy,
					texName = texName,
					keySuffix = ":" .. (block.id or "") .. ":" .. layer .. ":" .. cellIdx,
				})
			end
			cells[layer] = list
		end
	end
	block._cells = cells
	block._keys = {}
	block._uvCache = setmetatable({}, {__mode = "k"})
end

local function GetBlockUV(block, transform, toWorld, tileSize)
	local cached = block._uvCache[transform]
	if cached ~= nil then return cached end
	local northX = (32 - block.ty0) * tileSize
	local westY = (32 - block.tx0) * tileSize
	local spanYards = block.span * tileSize
	local u1, v1 = toWorld(transform, northX, westY)
	local u2, v2 = toWorld(transform, northX - spanYards, westY - spanYards)
	cached = {
		left = u1 < u2 and u1 or u2,
		right = u1 > u2 and u1 or u2,
		top = v1 < v2 and v1 or v2,
		bottom = v1 > v2 and v1 or v2,
		layers = {},
	}
	block._uvCache[transform] = cached

	return cached
end

local function GetLayerUVs(block, blockUV, layer, transform, toWorld, tileSize)
	local rects = blockUV.layers[layer]
	if rects ~= nil then return rects end
	local cells = block._cells and block._cells[layer]
	if cells == nil then return nil end
	local grid = block[layer .. "Grid"] or block.grid or 1
	local stepAdt = block.span / grid
	local cellYards = stepAdt * tileSize
	local tx0, ty0 = block.tx0, block.ty0
	rects = {}
	for i = 1, #cells do
		local cell = cells[i]
		local northX = (32 - ty0 - cell.gy * stepAdt) * tileSize
		local westY = (32 - tx0 - cell.gx * stepAdt) * tileSize
		local u1, v1 = toWorld(transform, northX, westY)
		local u2, v2 = toWorld(transform, northX - cellYards, westY - cellYards)
		rects[i] = {
			left = u1 < u2 and u1 or u2,
			right = u1 > u2 and u1 or u2,
			top = v1 < v2 and v1 or v2,
			bottom = v1 > v2 and v1 or v2,
		}
	end
	blockUV.layers[layer] = rects

	return rects
end

local function RebuildTiers(instance)
	local list = Map3D.blocks[instance]
	local tiers = {}
	if list ~= nil then
		for i = 1, #list do
			local block = list[i]
			local prio = block.priority or 0
			local bucket = tiers[prio]
			if bucket == nil then
				bucket = {
					minPx = block.minPixels or 0,
					maxPx = block.maxPixels,
					blocks = {},
				}
				tiers[prio] = bucket
			else
				local bMin = block.minPixels or 0
				if bMin < bucket.minPx then bucket.minPx = bMin end
				if bucket.maxPx ~= nil then
					if block.maxPixels == nil then
						bucket.maxPx = nil
					elseif block.maxPixels > bucket.maxPx then
						bucket.maxPx = block.maxPixels
					end
				end
			end
			tinsert(bucket.blocks, block)
		end
	end
	local ordered = {}
	for prio, bucket in pairs(tiers) do
		bucket.prio = prio
		tinsert(ordered, bucket)
	end
	table.sort(ordered, function(a, b) return a.prio < b.prio end)
	Map3D.tiers[instance] = ordered
end

function MapUtils:SetMap3DMediaPath(path)
	if type(path) ~= "string" or path == "" then return end
	if string.sub(path, -1) ~= "\\" and string.sub(path, -1) ~= "/" then path = path .. "\\" end
	Map3D.mediaPath = path
	Map3D.oceanPath = path .. "ocean_tile"
	Map3D.maelstromPath = path .. "maelstrom"
	ReleaseUnused(nil)
	for i = 1, #Map3D.pool do
		Map3D.pool[i].placedPath = nil
	end
	if Map3D.oceanTex ~= nil then Map3D.oceanTex:SetTexture(Map3D.oceanPath, "REPEAT", "REPEAT", "TRILINEAR") end
	if Map3D.oceanTex2 ~= nil then Map3D.oceanTex2:SetTexture(Map3D.oceanPath, "REPEAT", "REPEAT", "TRILINEAR") end
	if Map3D.maelstromTex ~= nil then Map3D.maelstromTex:SetTexture(Map3D.maelstromPath, "CLAMP", "CLAMP", "TRILINEAR") end
end

function MapUtils:GetMap3DMediaPath()
	return Map3D.mediaPath
end

function MapUtils:AddMap3DBlock(dataFlavor, instance, block)
	if block == nil or instance == nil then return end
	if MapUtils.GetRevealFlavor ~= nil and dataFlavor ~= nil and dataFlavor ~= MapUtils:GetRevealFlavor() then return end
	PrepareBlockCells(block)
	local list = Map3D.blocks[instance]
	if list == nil then
		list = {}
		Map3D.blocks[instance] = list
	end

	local replaced = false
	if block.id ~= nil then
		for index = 1, #list do
			if list[index].id == block.id then
				list[index] = block
				replaced = true
				break
			end
		end
	end

	if not replaced then tinsert(list, block) end
	table.sort(list, function(a, b) return (a.priority or 0) < (b.priority or 0) end)
	RebuildTiers(instance)
	Map3D.hasData = true
end

function MapUtils:HasMap3DData()
	return Map3D.hasData == true
end

function MapUtils:IsMap3DSupported()
	if Map3D.hasData then return true end
	if MapUtils.GetRevealFlavor ~= nil and MapUtils:GetRevealFlavor() == "forever" then return true end

	return false
end

function MapUtils:GetMap3DAlpha()
	return Map3D.lastBaseAlpha or 0
end

function MapUtils:IsMap3DFullOpaque()
	return Map3D.hasData == true and (Map3D.lastBaseAlpha or 0) >= 0.999 and Map3D.frame ~= nil and Map3D.frame:IsShown()
end

function MapUtils:GetMap3DTimeMode()
	local db = type(MAUTTAB) == "table" and MAUTTAB or {}
	local mode = db["MAP3DTIMEMODE"]
	if TIME_MODES[mode] then return mode end

	return "STATIC"
end

function MapUtils:SetMap3DTimeMode(mode)
	if not TIME_MODES[mode] then return end
	MAUTTAB = MAUTTAB or {}
	MAUTTAB["MAP3DTIMEMODE"] = mode
	if MapUtils.RefreshMap3DSettings ~= nil then MapUtils:RefreshMap3DSettings() end
	if MapUtils.UpdateZoneDetailView ~= nil then MapUtils:UpdateZoneDetailView() end
end

function MapUtils:GetMap3DStaticTime()
	local db = type(MAUTTAB) == "table" and MAUTTAB or {}
	local hour = tonumber(db["MAP3DSTATICTIME"])
	if hour == nil then return 12 end

	return math.max(0, math.min(24, hour))
end

function MapUtils:SetMap3DStaticTime(hour)
	hour = tonumber(hour)
	if hour == nil then return end
	hour = math.max(0, math.min(24, hour))
	MAUTTAB = MAUTTAB or {}
	MAUTTAB["MAP3DSTATICTIME"] = hour
	if MapUtils.RefreshMap3DSettings ~= nil then MapUtils:RefreshMap3DSettings() end
	if MapUtils.UpdateZoneDetailView ~= nil then MapUtils:UpdateZoneDetailView() end
end

function MapUtils:GetMap3DTimeHour()
	local mode = MapUtils:GetMap3DTimeMode()
	if mode == "SERVER" then
		if GetGameTime ~= nil then
			local h, m = GetGameTime()
			if type(h) == "number" and type(m) == "number" then return (h % 24) + (m % 60) / 60 end
		end

		return 12
	end

	if mode == "LOCAL" then
		if type(date) == "function" then
			local t = date("*t")
			if type(t) == "table" and type(t.hour) == "number" and type(t.min) == "number" then return (t.hour % 24) + (t.min % 60) / 60 end
		end

		return 12
	end

	return MapUtils:GetMap3DStaticTime()
end

function MapUtils:GetMap3DLighting(hour)
	if type(hour) ~= "number" then hour = MapUtils:GetMap3DTimeHour() end
	if hour < 0 or hour > 24 then hour = hour % 24 end
	local keys = DAY_NIGHT_KEYS
	for i = 1, #keys - 1 do
		local a = keys[i]
		local b = keys[i + 1]
		if hour >= a[1] and hour <= b[1] then
			local span = b[1] - a[1]
			local t = span > 0 and (hour - a[1]) / span or 0
			local s = t * t * (3 - 2 * t)
			local u = 1 - s

			return a[2] * u + b[2] * s, a[3] * u + b[3] * s, a[4] * u + b[4] * s, a[5] * u + b[5] * s, a[6] * u + b[6] * s, a[7] * u + b[7] * s, a[8] * u + b[8] * s
		end
	end

	return 1, 1, 1, 0, 1, 1, 1
end

function MapUtils:IsMap3DWaterAnimated()
	return type(MAUTTAB) ~= "table" or MAUTTAB["MAP3DANIMATEWATER"] ~= false
end

function MapUtils:ToggleMap3DWaterAnimation()
	MAUTTAB = MAUTTAB or {}
	MAUTTAB["MAP3DANIMATEWATER"] = not MapUtils:IsMap3DWaterAnimated()
	if MapUtils.RefreshMap3DSettings ~= nil then MapUtils:RefreshMap3DSettings() end
	if MapUtils.UpdateZoneDetailView ~= nil then MapUtils:UpdateZoneDetailView() end
end

function MapUtils:GetMap3DStateKey()
	if not Map3D.hasData then return "" end
	local far, mid, near = MapUtils:GetMap3DBands()
	local f1s, f1e, f2s, f2e = MapUtils:GetMap3DFadeRanges()
	local db = type(MAUTTAB) == "table" and MAUTTAB or {}
	local timeMode = MapUtils:GetMap3DTimeMode()
	local timeMinute = math.floor(MapUtils:GetMap3DTimeHour() * 60 + 0.5)
	local animWater = MapUtils:IsMap3DWaterAnimated() and 1 or 0

	return format("%s:%s:%s:%d:%d:%d:%d:%s:%d:%s:%d:%s:%d:%d", far, mid, near, f1s, f1e, f2s, f2e, db["MAP3DTREES"] or "AUTOFADE", tonumber(db["MAP3DTREEALPHA"]) or 100, db["MAP3DROOFS"] or "AUTOFADE", tonumber(db["MAP3DROOFALPHA"]) or 100, timeMode, timeMinute, animWater)
end

function MapUtils:IsMap3DStyle(style)
	return style == "RELIEF" or style == "MIX3D"
end

function MapUtils:GetMap3DBands()
	local db = type(MAUTTAB) == "table" and MAUTTAB or {}
	local far = db["MAP3DFAR"] or "3D"
	local mid = db["MAP3DMID"] or "3D"
	local near = db["MAP3DNEAR"] or "TERRAIN"

	return far, mid, near
end

function MapUtils:GetMap3DFadeRanges()
	local db = type(MAUTTAB) == "table" and MAUTTAB or {}
	local f1s = tonumber(db["MAP3DFADE1START"]) or 45
	local f1e = math.max(f1s + 10, tonumber(db["MAP3DFADE1END"]) or 110)
	local f2s = math.max(f1e, tonumber(db["MAP3DFADE2START"]) or 260)
	local f2e = math.max(f2s + 10, tonumber(db["MAP3DFADE2END"]) or 480)

	return f1s, f1e, f2s, f2e
end

function MapUtils:GetMap3DTreesMode()
	local db = type(MAUTTAB) == "table" and MAUTTAB or {}

	return db["MAP3DTREES"] or "AUTOFADE"
end

function MapUtils:GetMap3DRoofsMode()
	local db = type(MAUTTAB) == "table" and MAUTTAB or {}

	return db["MAP3DROOFS"] or "AUTOFADE"
end

function MapUtils:GetMap3DWeights(style, tilePixels, zoneStart, zoneEnd)
	if style == "MAP" then return 1, 0, 0 end
	if style == "TERRAIN" then return 0, 0, 1 end
	if style == "RELIEF" then return 0, 1, 0 end
	if style == "MIXED" then
		local s = Smooth(tilePixels, zoneStart or 200, zoneEnd or 500)

		return 1 - s, 0, s
	end

	if style == "MIX3D" then
		local far, mid, near = MapUtils:GetMap3DBands()
		local f1s, f1e, f2s, f2e = MapUtils:GetMap3DFadeRanges()
		local t1 = far == mid and 0 or Smooth(tilePixels, f1s, f1e)
		local t2 = mid == near and 0 or Smooth(tilePixels, f2s, f2e)
		local wFar = (1 - t1) * (1 - t2)
		local wMid = t1 * (1 - t2)
		local wNear = t2
		local wMap, w3D, wTerrain = 0, 0, 0
		if far == "MAP" then
			wMap = wMap + wFar
		elseif far == "3D" then
			w3D = w3D + wFar
		else
			wTerrain = wTerrain + wFar
		end

		if mid == "MAP" then
			wMap = wMap + wMid
		elseif mid == "3D" then
			w3D = w3D + wMid
		else
			wTerrain = wTerrain + wMid
		end

		if near == "MAP" then
			wMap = wMap + wNear
		elseif near == "3D" then
			w3D = w3D + wNear
		else
			wTerrain = wTerrain + wNear
		end

		return wMap, w3D, wTerrain
	end

	return 1, 0, 0
end

function MapUtils:GetMap3DOverlayAlphas(tilePixels)
	local db = type(MAUTTAB) == "table" and MAUTTAB or {}
	local treeMode = db["MAP3DTREES"] or "AUTOFADE"
	local roofMode = db["MAP3DROOFS"] or "AUTOFADE"
	local treeMax = math.max(0, math.min(1, (tonumber(db["MAP3DTREEALPHA"]) or 100) / 100))
	local roofMax = math.max(0, math.min(1, (tonumber(db["MAP3DROOFALPHA"]) or 100) / 100))
	local treeAlpha = 0
	if treeMode == "ON" then
		treeAlpha = treeMax
	elseif treeMode == "AUTOFADE" then
		treeAlpha = treeMax * (1 - Smooth(tilePixels, Map3D.treeFadeStart, Map3D.treeFadeEnd))
	end

	local roofAlpha = 0
	if roofMode == "ON" then
		roofAlpha = roofMax
	elseif roofMode == "AUTOFADE" then
		roofAlpha = roofMax * (1 - Smooth(tilePixels, Map3D.roofFadeStart, Map3D.roofFadeEnd))
	end

	return treeAlpha, roofAlpha
end

function MapUtils:IsMap3DActiveStyle(style)
	if not Map3D.hasData then return false end
	if style == "RELIEF" then return true end
	if style ~= "MIX3D" then return false end
	local far, mid, near = MapUtils:GetMap3DBands()

	return far == "3D" or mid == "3D" or near == "3D"
end

function MapUtils:ToggleMap3DTrees()
	MAUTTAB = MAUTTAB or {}
	if MapUtils:GetMap3DTreesMode() == "OFF" then
		MAUTTAB["MAP3DTREES"] = "AUTOFADE"
	else
		MAUTTAB["MAP3DTREES"] = "OFF"
	end

	if MapUtils.RefreshMap3DSettings ~= nil then MapUtils:RefreshMap3DSettings() end
	if MapUtils.UpdateZoneDetailView ~= nil then MapUtils:UpdateZoneDetailView() end
end

function MapUtils:ToggleMap3DRoofs()
	MAUTTAB = MAUTTAB or {}
	if MapUtils:GetMap3DRoofsMode() == "OFF" then
		MAUTTAB["MAP3DROOFS"] = "AUTOFADE"
	else
		MAUTTAB["MAP3DROOFS"] = "OFF"
	end

	if MapUtils.RefreshMap3DSettings ~= nil then MapUtils:RefreshMap3DSettings() end
	if MapUtils.UpdateZoneDetailView ~= nil then MapUtils:UpdateZoneDetailView() end
end

local function EnsureFrame(container)
	if container == nil then return false end
	local frame = Map3D.frame
	if frame == nil then
		frame = CreateFrame("FRAME", nil, container)
		frame:SetAllPoints(container)
		frame:EnableMouse(false)
		frame:Hide()
		Map3D.frame = frame
	elseif frame:GetParent() ~= container then
		frame:SetParent(container)
		frame:SetAllPoints(container)
	end

	return true
end

function MapUtils:SyncMap3DLevels(container, baseLevel)
	if not Map3D.hasData or not EnsureFrame(container) then return end
	if Map3D.frame:GetFrameLevel() ~= baseLevel then Map3D.frame:SetFrameLevel(baseLevel) end
end

local function StopWaterAnimation()
	Map3D.waterAnimActive = false
	Map3D.waterAccum = 0
	if Map3D.frame ~= nil and Map3D.frame.SetScript ~= nil then Map3D.frame:SetScript("OnUpdate", nil) end
end

local function StepWaterAnimation(force)
	local t = GetTime()
	local ocean = Map3D.oceanTex
	if ocean ~= nil and ocean:IsShown() and Map3D.oceanRepX ~= nil then
		local rx, ry = Map3D.oceanRepX, Map3D.oceanRepY
		local u1 = (t * 0.014 + math.sin(t * 0.25) * 0.008) % 1
		local v1 = (t * 0.009 + math.cos(t * 0.19) * 0.006) % 1
		ocean:SetTexCoord(u1, u1 + rx, v1, v1 + ry)
		local ocean2 = Map3D.oceanTex2
		if ocean2 ~= nil and ocean2:IsShown() and Map3D.oceanRepX2 ~= nil then
			local rx2, ry2 = Map3D.oceanRepX2, Map3D.oceanRepY2
			local u2 = (-t * 0.011 + math.cos(t * 0.21) * 0.007) % 1
			local v2 = (t * 0.013 + math.sin(t * 0.16) * 0.007) % 1
			ocean2:SetTexCoord(u2, u2 + rx2, v2, v2 + ry2)
		end
	end

	local ms = Map3D.maelstromTex
	if ms ~= nil and ms:IsShown() and ms.SetRotation ~= nil then ms:SetRotation(-(t * 0.16) % TWO_PI) end
	if force then Map3D.waterAccum = 0 end
end

local function OnWaterUpdate(_, elapsed)
	Map3D.waterAccum = Map3D.waterAccum + elapsed
	if Map3D.waterAccum < Map3D.waterStep then return end
	Map3D.waterAccum = 0
	StepWaterAnimation(false)
end

local function SyncWaterAnimation(active)
	if active then
		if not Map3D.waterAnimActive and Map3D.frame ~= nil and Map3D.frame.SetScript ~= nil then
			Map3D.waterAnimActive = true
			StepWaterAnimation(true)
			Map3D.frame:SetScript("OnUpdate", OnWaterUpdate)
		end
	elseif Map3D.waterAnimActive then
		StopWaterAnimation()
		if Map3D.oceanTex ~= nil and Map3D.oceanRepX ~= nil then Map3D.oceanTex:SetTexCoord(0, Map3D.oceanRepX, 0, Map3D.oceanRepY) end
		if Map3D.maelstromTex ~= nil and Map3D.maelstromTex.SetRotation ~= nil then Map3D.maelstromTex:SetRotation(0) end
	end
end

function MapUtils:HideMap3D()
	Map3D.lastBaseAlpha = 0
	Map3D.retryPending = nil
	Map3D.hasLastCtx = false
	Map3D.clockGen = Map3D.clockGen + 1
	Map3D.clockPending = nil
	StopWaterAnimation()
	wipe(Map3D.fallbackWait)
	wipe(Map3D.intersections)
	ReleaseUnused(nil)
	if Map3D.oceanTex ~= nil then Map3D.oceanTex:Hide() end
	if Map3D.oceanTex2 ~= nil then Map3D.oceanTex2:Hide() end
	if Map3D.maelstromTex ~= nil then Map3D.maelstromTex:Hide() end
	if Map3D.frame ~= nil then Map3D.frame:Hide() end
end

local function UpdateOcean(container, isWorld, alpha, oceanR, oceanG, oceanB, landDesat)
	if alpha <= 0.001 then
		SyncWaterAnimation(false)
		if Map3D.oceanTex ~= nil and Map3D.oceanTex:IsShown() then Map3D.oceanTex:Hide() end
		if Map3D.oceanTex2 ~= nil and Map3D.oceanTex2:IsShown() then Map3D.oceanTex2:Hide() end
		if Map3D.maelstromTex ~= nil and Map3D.maelstromTex:IsShown() then Map3D.maelstromTex:Hide() end

		return
	end

	local animate = MapUtils:IsMap3DWaterAnimated()
	local refW, refH = container.refWidth, container.refHeight
	local ocean = Map3D.oceanTex
	if ocean == nil then
		ocean = SoftTexture(Map3D.frame:CreateTexture(nil, "BACKGROUND", nil, -8))
		ocean:SetTexture(Map3D.oceanPath, "REPEAT", "REPEAT", "TRILINEAR")
		Map3D.oceanTex = ocean
	end

	if ocean.placedRefW ~= refW or ocean.placedRefH ~= refH then
		ocean.placedRefW, ocean.placedRefH = refW, refH
		local pad = Map3D.oceanPad
		local oceanW, oceanH = refW * (1 + pad * 2), refH * (1 + pad * 2)
		local tile = math.max(1, refH * Map3D.oceanTileScale)
		Map3D.oceanRepX, Map3D.oceanRepY = oceanW / tile, oceanH / tile
		Map3D.oceanRepX2, Map3D.oceanRepY2 = oceanW / (tile * 1.31), oceanH / (tile * 1.31)
		ocean:ClearAllPoints()
		ocean:SetPoint("TOPLEFT", container, "TOPLEFT", -refW * pad, refH * pad)
		ocean:SetSize(oceanW, oceanH)
		if not animate then ocean:SetTexCoord(0, Map3D.oceanRepX, 0, Map3D.oceanRepY) end
	end

	ApplyVertexColor(ocean, oceanR, oceanG, oceanB)
	ApplyDesaturation(ocean, landDesat * 0.6)
	if ocean.placedAlpha == nil or math.abs(ocean.placedAlpha - alpha) > 0.002 then
		ocean.placedAlpha = alpha
		ocean:SetAlpha(alpha)
	end

	if not ocean:IsShown() then ocean:Show() end

	if animate then
		local ocean2 = Map3D.oceanTex2
		if ocean2 == nil then
			ocean2 = SoftTexture(Map3D.frame:CreateTexture(nil, "BACKGROUND", nil, -8))
			ocean2:SetTexture(Map3D.oceanPath, "REPEAT", "REPEAT", "TRILINEAR")
			Map3D.oceanTex2 = ocean2
		end

		if ocean2.placedRefW ~= refW or ocean2.placedRefH ~= refH then
			ocean2.placedRefW, ocean2.placedRefH = refW, refH
			local pad = Map3D.oceanPad
			local oceanW, oceanH = refW * (1 + pad * 2), refH * (1 + pad * 2)
			ocean2:ClearAllPoints()
			ocean2:SetPoint("TOPLEFT", container, "TOPLEFT", -refW * pad, refH * pad)
			ocean2:SetSize(oceanW, oceanH)
		end

		ApplyVertexColor(ocean2, oceanR, oceanG, oceanB)
		ApplyDesaturation(ocean2, landDesat * 0.6)
		local a2 = alpha * 0.40
		if ocean2.placedAlpha == nil or math.abs(ocean2.placedAlpha - a2) > 0.002 then
			ocean2.placedAlpha = a2
			ocean2:SetAlpha(a2)
		end

		if not ocean2:IsShown() then ocean2:Show() end
	elseif Map3D.oceanTex2 ~= nil and Map3D.oceanTex2:IsShown() then
		Map3D.oceanTex2:Hide()
	end

	if isWorld then
		local ms = Map3D.maelstromTex
		if ms == nil then
			ms = SoftTexture(Map3D.frame:CreateTexture(nil, "BACKGROUND", nil, -7))
			ms:SetTexture(Map3D.maelstromPath, "CLAMP", "CLAMP", "TRILINEAR")
			Map3D.maelstromTex = ms
		end

		if ms.placedRefW ~= refW or ms.placedRefH ~= refH then
			ms.placedRefW, ms.placedRefH = refW, refH
			local size = refH * Map3D.maelstromSize
			ms:ClearAllPoints()
			ms:SetPoint("CENTER", container, "TOPLEFT", refW * Map3D.maelstromU, -refH * Map3D.maelstromV)
			ms:SetSize(size, size)
		end

		ApplyVertexColor(ms, oceanR * 0.72 + 0.28, oceanG * 0.78 + 0.22, oceanB * 0.85 + 0.15)
		ApplyDesaturation(ms, landDesat * 0.35)
		if ms.placedAlpha == nil or math.abs(ms.placedAlpha - alpha) > 0.002 then
			ms.placedAlpha = alpha
			ms:SetAlpha(alpha)
		end

		if not ms:IsShown() then ms:Show() end
	elseif Map3D.maelstromTex ~= nil and Map3D.maelstromTex:IsShown() then
		Map3D.maelstromTex:Hide()
	end

	SyncWaterAnimation(animate)
end

local function AcquireTexture()
	local tex = tremove(Map3D.pool)
	if tex == nil then
		tex = SoftTexture(Map3D.frame:CreateTexture(nil, "ARTWORK"))
		tex:SetTexCoord(0, 1, 0, 1)
	end

	return tex
end

local function SaveLastContext(ctx)
	local dst = Map3D.lastCtx
	dst.container = ctx.container
	dst.style = ctx.style
	dst.isWorld = ctx.isWorld
	dst.minU = ctx.minU
	dst.maxU = ctx.maxU
	dst.minV = ctx.minV
	dst.maxV = ctx.maxV
	dst.tileSize = ctx.tileSize
	dst.toWorld = ctx.toWorld
	dst.fogAllowed = ctx.fogAllowed
	dst.revealEnabled = ctx.revealEnabled
	dst.fogTint = ctx.fogTint
	dst.explored = ctx.explored
	dst.explorationGen = ctx.explorationGen
	dst.addMask = ctx.addMask
	dst.removeMask = ctx.removeMask
	local saved = Map3D.savedEntries
	local src = ctx.entries or {}
	local count = #src
	for i = 1, count do
		local s = src[i]
		local e = saved[i]
		if e == nil then
			e = {}
			saved[i] = e
		end
		e.instance = s.instance
		e.sourceID = s.sourceID
		e.continentID = s.continentID
		e.transform = s.transform
		e.tilePixels = s.tilePixels
		e.w3D = s.w3D
	end
	for i = count + 1, #saved do
		saved[i] = nil
	end
	dst.entries = saved
	Map3D.hasLastCtx = true
end

local function ScheduleStreamTick()
	if Map3D.retryPending or C_Timer == nil or C_Timer.After == nil then return end
	Map3D.retryPending = true
	C_Timer.After(0.05, function()
		Map3D.retryPending = nil
		if Map3D.hasLastCtx and Map3D.frame ~= nil and Map3D.frame:IsShown() then MapUtils:UpdateMap3D(Map3D.lastCtx, true) end
	end)
end

local function ScheduleClockTick()
	if Map3D.clockPending or C_Timer == nil or C_Timer.After == nil then return end
	if not Map3D.hasLastCtx or Map3D.frame == nil or not Map3D.frame:IsShown() then return end
	if MapUtils:GetMap3DTimeMode() == "STATIC" then return end
	Map3D.clockPending = true
	local gen = Map3D.clockGen
	C_Timer.After(Map3D.clockInterval, function()
		if gen ~= Map3D.clockGen then return end
		Map3D.clockPending = nil
		if Map3D.hasLastCtx and Map3D.frame ~= nil and Map3D.frame:IsShown() and MapUtils:GetMap3DTimeMode() ~= "STATIC" then
			MapUtils:UpdateMap3D(Map3D.lastCtx, true)
		end
	end)
end

local function GetCellIntersections(key, continentID, left, right, top, bottom, explored)
	local pieces = Map3D.intersections[key]
	if pieces ~= nil and math.abs(pieces.l - left) <= 1e-6 and math.abs(pieces.r - right) <= 1e-6 and math.abs(pieces.t - top) <= 1e-6 and math.abs(pieces.b - bottom) <= 1e-6 then
		return pieces
	end
	pieces = {l = left, r = right, t = top, b = bottom}
	local list = continentID ~= nil and explored ~= nil and explored[continentID] or nil
	if list ~= nil then
		for index = 1, #list do
			local p = list[index]
			local l = left > p[1] and left or p[1]
			local r = right < p[2] and right or p[2]
			local t = top > p[3] and top or p[3]
			local b = bottom < p[4] and bottom or p[4]
			if l < r and t < b then
				tinsert(pieces, {l, r, t, b, p[5], key .. ":e:" .. index})
			end
		end
	end
	Map3D.intersections[key] = pieces

	return pieces
end

local function PlaceCellTexture(wanted, key, fullPath, drawLayer, subLevel, container, refW, refH, left, top, w, h, alpha, r, g, b, desat, u0, u1, v0, v1, mask, addMask, removeMask, inStrict, state)
	local active = Map3D.active
	local tex = active[key]
	if tex == nil and not inStrict and state.prefetchLeft <= 0 then
		state.needTick = true

		return true
	elseif tex == nil then
		if not inStrict then state.prefetchLeft = state.prefetchLeft - 1 end
		tex = AcquireTexture()
		active[key] = tex
	end

	wanted[key] = true
	if tex.placedPath ~= fullPath then
		tex.placedPath = fullPath
		tex:SetTexture(fullPath, "CLAMP", "CLAMP", "TRILINEAR")
	end

	if tex.placedDrawLayer ~= drawLayer or tex.placedSub ~= subLevel then
		tex.placedDrawLayer, tex.placedSub = drawLayer, subLevel
		tex:SetDrawLayer(drawLayer, subLevel)
	end

	if u0 ~= nil then
		if not tex.isCropped or tex.placedU0 == nil or math.abs(tex.placedU0 - u0) > 1e-5 or math.abs(tex.placedU1 - u1) > 1e-5 or math.abs(tex.placedV0 - v0) > 1e-5 or math.abs(tex.placedV1 - v1) > 1e-5 then
			tex.isCropped = true
			tex.placedU0, tex.placedU1, tex.placedV0, tex.placedV1 = u0, u1, v0, v1
			tex:SetTexCoord(u0, u1, v0, v1)
		end
	elseif tex.isCropped then
		tex.isCropped = nil
		tex.placedU0, tex.placedU1, tex.placedV0, tex.placedV1 = nil, nil, nil, nil
		tex:SetTexCoord(0, 1, 0, 1)
	end

	if tex.explorationMask ~= mask then
		if tex.explorationMask ~= nil then
			if removeMask ~= nil then
				removeMask(tex, tex.explorationMask)
			elseif tex.RemoveMaskTexture ~= nil then
				tex:RemoveMaskTexture(tex.explorationMask)
			end
		end
		if mask ~= nil then
			if addMask ~= nil then
				addMask(tex, mask)
			elseif tex.AddMaskTexture ~= nil then
				tex:AddMaskTexture(mask)
			end
		end
		tex.explorationMask = mask
	end

	if tex.placedRefW ~= refW or tex.placedRefH ~= refH or tex.placedKey ~= key then
		tex.placedRefW, tex.placedRefH, tex.placedKey = refW, refH, key
		tex:ClearAllPoints()
		tex:SetPoint("TOPLEFT", container, "TOPLEFT", left * refW, -top * refH)
		tex:SetSize(w, h)
	end

	ApplyVertexColor(tex, r, g, b)
	ApplyDesaturation(tex, desat)
	if tex.placedAlpha == nil or math.abs(tex.placedAlpha - alpha) > 0.002 then
		tex.placedAlpha = alpha
		tex:SetAlpha(alpha)
	end

	if not tex:IsShown() then tex:Show() end
	if inStrict and not IsTextureLoaded(tex) then return false end

	return true
end

local function PlaceExploredPieces(wanted, key, fullPath, subLevel, container, refW, refH, left, right, top, bottom, cellW, cellH, blockAlpha, continentID, ctx, state, vMinU, vMaxU, vMinV, vMaxV, pMinU, pMaxU, pMinV, pMaxV)
	local pieces = GetCellIntersections(key, continentID, left, right, top, bottom, ctx.explored)
	local allLoaded = true
	local landR, landG, landB, landDesat = state.landR, state.landG, state.landB, state.landDesat
	local addMask, removeMask = ctx.addMask, ctx.removeMask
	for pi = 1, #pieces do
		local piece = pieces[pi]
		local pl, pr, pt, pb = piece[1], piece[2], piece[3], piece[4]
		local pStrict = vMinU == nil or (pr >= vMinU and pl <= vMaxU and pb >= vMinV and pt <= vMaxV)
		local pPad = pStrict or (pr >= pMinU and pl <= pMaxU and pb >= pMinV and pt <= pMaxV)
		if pPad then
			local pw = (pr - pl) * refW
			local ph = (pb - pt) * refH
			if pw > 0.5 and ph > 0.5 then
				local u0 = (pl - left) / cellW
				local u1 = (pr - left) / cellW
				local v0 = (pt - top) / cellH
				local v1 = (pb - top) / cellH
				if not PlaceCellTexture(wanted, piece[6], fullPath, "ARTWORK", subLevel, container, refW, refH, pl, pt, pw, ph, blockAlpha, landR, landG, landB, landDesat, u0, u1, v0, v1, piece[5], addMask, removeMask, pStrict, state) then
					allLoaded = false
				end
			end
		end
	end

	return allLoaded
end

local function PlaceBlurredCell(wanted, cell, rect, sourceID, mediaPath, byBlur, container, refW, refH, vMinU, vMaxU, vMinV, vMaxV, pMinU, pMaxU, pMinV, pMaxV, w3D, state, addMask, removeMask)
	local left, right, top, bottom = rect.left, rect.right, rect.top, rect.bottom
	local cellW = right - left
	local cellH = bottom - top
	local cPadX, cPadY = cellW * 0.06, cellH * 0.06
	local inStrict = vMinU == nil or (right + cPadX >= vMinU and left - cPadX <= vMaxU and bottom + cPadY >= vMinV and top - cPadY <= vMaxV)
	local inPad = inStrict or (right + cPadX >= pMinU and left - cPadX <= pMaxU and bottom + cPadY >= pMinV and top - cPadY <= pMaxV)
	if not inPad then return false end
	local w = cellW * refW
	local h = cellH * refH
	if w <= 0.5 or h <= 0.5 then return false end
	local fullPath = cell._fullPath
	if fullPath == nil or cell._mediaPath ~= mediaPath then
		fullPath = mediaPath .. cell.texName
		cell._fullPath = fullPath
		cell._mediaPath = mediaPath
	end
	local tapKeys = byBlur[cell.idx]
	if tapKeys == nil then
		local baseKey = tostring(sourceID) .. cell.keySuffix
		tapKeys = {}
		for ti = 1, #BLUR_TAPS do
			tapKeys[ti] = baseKey .. BLUR_TAPS[ti][4]
		end
		byBlur[cell.idx] = tapKeys
	end
	local fogR, fogG, fogB, fogDesat = state.fogR, state.fogG, state.fogB, state.fogDesat
	for ti = 1, #BLUR_TAPS do
		local tap = BLUR_TAPS[ti]
		PlaceCellTexture(wanted, tapKeys[ti], fullPath, "BACKGROUND", -7 + ti, container, refW, refH, left + tap[1] * cellW, top + tap[2] * cellH, w, h, w3D * tap[3], fogR, fogG, fogB, fogDesat, nil, nil, nil, nil, nil, addMask, removeMask, inStrict, state)
	end

	return true
end

local function PlaceBlurredShroud(wanted, ctx, entry, bucket, pMinU, pMaxU, pMinV, pMaxV, state)
	if bucket == nil or entry.w3D <= 0.001 then return 0 end
	local container = ctx.container
	local refW, refH = container.refWidth, container.refHeight
	local vMinU, vMaxU, vMinV, vMaxV = ctx.minU, ctx.maxU, ctx.minV, ctx.maxV
	local transform, toWorld, tileSize = entry.transform, ctx.toWorld, ctx.tileSize
	local sourceID = entry.sourceID
	local mediaPath = Map3D.mediaPath
	local addMask, removeMask = ctx.addMask, ctx.removeMask
	local w3D = entry.w3D
	local drawn = false
	local blocks = bucket.blocks

	for bi = 1, #blocks do
		local block = blocks[bi]
		local cells = block._cells and block._cells["base"]
		if cells ~= nil and #cells > 0 then
			local blockUV = GetBlockUV(block, transform, toWorld, tileSize)
			local padX = (blockUV.right - blockUV.left) * 0.06
			local padY = (blockUV.bottom - blockUV.top) * 0.06
			if pMinU == nil or (blockUV.right + padX >= pMinU and blockUV.left - padX <= pMaxU and blockUV.bottom + padY >= pMinV and blockUV.top - padY <= pMaxV) then
				local rects = GetLayerUVs(block, blockUV, "base", transform, toWorld, tileSize)
				local bySource = block._keys[sourceID]
				if bySource == nil then
					bySource = {}
					block._keys[sourceID] = bySource
				end
				local byBlur = bySource["blur"]
				if byBlur == nil then
					byBlur = {}
					bySource["blur"] = byBlur
				end
				for i = 1, #cells do
					if PlaceBlurredCell(wanted, cells[i], rects[i], sourceID, mediaPath, byBlur, container, refW, refH, vMinU, vMaxU, vMinV, vMaxV, pMinU, pMaxU, pMinV, pMaxV, w3D, state, addMask, removeMask) then
						drawn = true
					end
				end
			end
		end
	end

	return drawn and w3D or 0
end

local function PlaceBlockLayer(layer, wanted, ctx, entry, block, blockUV, blockAlpha, state)
	local cells = block._cells and block._cells[layer]
	if cells == nil or #cells == 0 or blockAlpha <= 0.001 then return true end
	local rects = GetLayerUVs(block, blockUV, layer, entry.transform, ctx.toWorld, ctx.tileSize)
	if rects == nil then return true end
	local container = ctx.container
	local refW, refH = container.refWidth, container.refHeight
	local subLevel = math.min(7, math.max(-6, (block.priority or 0) * 3 + (LAYER_OFFSET[layer] or 0) - 6))
	local vMinU, vMaxU, vMinV, vMaxV = ctx.minU, ctx.maxU, ctx.minV, ctx.maxV
	local padU = vMinU ~= nil and (vMaxU - vMinU) * 0.12 or 0
	local padV = vMinV ~= nil and (vMaxV - vMinV) * 0.12 or 0
	local pMinU = vMinU ~= nil and (vMinU - padU) or nil
	local pMaxU = vMaxU ~= nil and (vMaxU + padU) or nil
	local pMinV = vMinV ~= nil and (vMinV - padV) or nil
	local pMaxV = vMaxV ~= nil and (vMaxV + padV) or nil
	local allLoaded = true
	local sourceID = entry.sourceID
	local continentID = entry.continentID
	local mediaPath = Map3D.mediaPath
	local bySource = block._keys[sourceID]
	if bySource == nil then
		bySource = {}
		block._keys[sourceID] = bySource
	end
	local byLayer = bySource[layer]
	if byLayer == nil then
		byLayer = {}
		bySource[layer] = byLayer
	end

	local fogMode = state.fogMode
	local drawBasePass = fogMode ~= "SHROUD"
	local baseDrawLayer = fogMode == "NONE" and "ARTWORK" or "BACKGROUND"
	local baseR = fogMode == "NONE" and state.landR or state.fogR
	local baseG = fogMode == "NONE" and state.landG or state.fogG
	local baseB = fogMode == "NONE" and state.landB or state.fogB
	local baseDesat = fogMode == "NONE" and state.landDesat or state.fogDesat
	local baseAlpha = fogMode == "NONE" and blockAlpha or (blockAlpha * state.fogAlphaScale)
	local addMask, removeMask = ctx.addMask, ctx.removeMask

	for i = 1, #cells do
		local r = rects[i]
		local left, right, top, bottom = r.left, r.right, r.top, r.bottom
		local inStrict = vMinU == nil or (right >= vMinU and left <= vMaxU and bottom >= vMinV and top <= vMaxV)
		local inPad = inStrict or (right >= pMinU and left <= pMaxU and bottom >= pMinV and top <= pMaxV)
		if inPad then
			local cellW = right - left
			local cellH = bottom - top
			local w = cellW * refW
			local h = cellH * refH
			if w > 0.5 and h > 0.5 then
				local cell = cells[i]
				local key = byLayer[cell.idx]
				if key == nil then
					key = tostring(sourceID) .. cell.keySuffix
					byLayer[cell.idx] = key
				end

				local fullPath = cell._fullPath
				if fullPath == nil or cell._mediaPath ~= mediaPath then
					fullPath = mediaPath .. cell.texName
					cell._fullPath = fullPath
					cell._mediaPath = mediaPath
				end

				if drawBasePass and not PlaceCellTexture(wanted, key, fullPath, baseDrawLayer, subLevel, container, refW, refH, left, top, w, h, baseAlpha, baseR, baseG, baseB, baseDesat, nil, nil, nil, nil, nil, addMask, removeMask, inStrict, state) then
					allLoaded = false
				end

				if fogMode ~= "NONE" and cellW > 0 and cellH > 0 and not PlaceExploredPieces(wanted, key, fullPath, subLevel, container, refW, refH, left, right, top, bottom, cellW, cellH, blockAlpha, continentID, ctx, state, vMinU, vMaxU, vMinV, vMaxV, pMinU, pMaxU, pMinV, pMaxV) then
					allLoaded = false
				end
			end
		end
	end

	return allLoaded
end

local function UpdateBlock(ctx, entry, block, blockUV, treeAlpha, roofAlpha, wanted, state)
	local minPx = block.minPixels or 0
	if entry.tilePixels < minPx then return 0, true end
	local blockFade = 1
	if block.fadePixels ~= nil and block.fadePixels > minPx then blockFade = Smooth(entry.tilePixels, minPx, block.fadePixels) end
	local bA = entry.w3D * blockFade
	if bA <= 0.001 then return 0, true end
	local rA = bA * roofAlpha
	local tA = bA * treeAlpha
	local loaded = PlaceBlockLayer("base", wanted, ctx, entry, block, blockUV, bA, state)
	if rA > 0.001 then PlaceBlockLayer("roofs", wanted, ctx, entry, block, blockUV, rA, state) end
	if tA > 0.001 then PlaceBlockLayer("trees", wanted, ctx, entry, block, blockUV, tA, state) end

	return bA, loaded
end

local function UpdateBucketBlocks(ctx, entry, list, tp, checkRange, transform, toWorld, tileSize, pMinU, pMaxU, pMinV, pMaxV, treeAlpha, roofAlpha, wanted, state)
	local maxBase = 0
	local hasActive = false
	local activeReady = true
	for i = 1, #list do
		local block = list[i]
		local minPx = block.minPixels or 0
		local maxPx = block.maxPixels
		if not checkRange or (tp >= minPx and (maxPx == nil or tp <= maxPx)) then
			local blockUV = GetBlockUV(block, transform, toWorld, tileSize)
			if pMinU == nil or (blockUV.right >= pMinU and blockUV.left <= pMaxU and blockUV.bottom >= pMinV and blockUV.top <= pMaxV) then
				local bA, loaded = UpdateBlock(ctx, entry, block, blockUV, treeAlpha, roofAlpha, wanted, state)
				if bA > 0.001 then
					hasActive = true
					if bA > maxBase then maxBase = bA end
					if not loaded then activeReady = false end
				end
			end
		end
	end

	return maxBase, hasActive, activeReady
end

function MapUtils:UpdateMap3D(ctx, fromStreamTick)
	if not Map3D.hasData or ctx == nil or ctx.container == nil or not ctx.container:IsShown() or ctx.container.refWidth == nil then
		MapUtils:HideMap3D()

		return
	end

	if not MapUtils:IsMap3DActiveStyle(ctx.style) then
		MapUtils:HideMap3D()

		return
	end

	if not fromStreamTick then SaveLastContext(ctx) end
	Map3D.removeMask = ctx.removeMask
	EnsureFrame(ctx.container)

	local expGen = ctx.explorationGen or 0
	if expGen ~= Map3D.lastExplorationGen then
		Map3D.lastExplorationGen = expGen
		wipe(Map3D.intersections)
		ReleaseExploredTextures()
	end

	local landR, landG, landB, landDesat, oceanR, oceanG, oceanB = MapUtils:GetMap3DLighting()
	local fogMode = "NONE"
	local fogR, fogG, fogB, fogDesat, fogAlphaScale = landR, landG, landB, landDesat, 1
	local fogAllowed = ctx.fogAllowed ~= false and ctx.explored ~= nil
	if fogAllowed then
		local revealEnabled = ctx.revealEnabled ~= false
		local fogTint = ctx.fogTint
		if not revealEnabled then
			fogMode = "SHROUD"
			fogR = landR * FOG_SHROUD_R
			fogG = landG * FOG_SHROUD_G
			fogB = landB * FOG_SHROUD_B
			fogDesat = FOG_SHROUD_DESAT
			fogAlphaScale = 1
		elseif fogTint ~= nil and (fogTint[1] < 0.999 or fogTint[2] < 0.999 or fogTint[3] < 0.999 or fogTint[4] < 0.999 or fogTint[5] == true) then
			fogMode = "TINT"
			fogR = landR * fogTint[1]
			fogG = landG * fogTint[2]
			fogB = landB * fogTint[3]
			fogDesat = fogTint[5] and 1 or math.max(landDesat, 1 - fogTint[4])
			fogAlphaScale = fogTint[4] < 1 and (0.15 + 0.85 * fogTint[4]) or 1
		end
	end

	local wanted = wipe(Map3D.wanted)
	local maxBase = 0
	local now = GetTime()
	local state = Map3D.state
	state.prefetchLeft = Map3D.prefetchPerFrame
	state.needTick = false
	state.fogMode = fogMode
	state.landR, state.landG, state.landB, state.landDesat = landR, landG, landB, landDesat
	state.fogR, state.fogG, state.fogB, state.fogDesat, state.fogAlphaScale = fogR, fogG, fogB, fogDesat, fogAlphaScale

	local vMinU, vMaxU, vMinV, vMaxV = ctx.minU, ctx.maxU, ctx.minV, ctx.maxV
	local padU = vMinU ~= nil and (vMaxU - vMinU) * 0.12 or 0
	local padV = vMinV ~= nil and (vMaxV - vMinV) * 0.12 or 0
	local pMinU = vMinU ~= nil and (vMinU - padU) or nil
	local pMaxU = vMaxU ~= nil and (vMaxU + padU) or nil
	local pMinV = vMinV ~= nil and (vMinV - padV) or nil
	local pMaxV = vMaxV ~= nil and (vMaxV + padV) or nil
	local toWorld, tileSize = ctx.toWorld, ctx.tileSize

	for _, entry in ipairs(ctx.entries or {}) do
		local tiers = Map3D.tiers[entry.instance]
		if tiers ~= nil and entry.w3D > 0.001 then
			local treeAlpha, roofAlpha = MapUtils:GetMap3DOverlayAlphas(entry.tilePixels)
			local tp = entry.tilePixels
			local transform = entry.transform
			local activeReady = true
			local hasActive = false
			local tier0Bucket = nil

			for ti = 1, #tiers do
				local bucket = tiers[ti]
				if bucket.prio == 0 then tier0Bucket = bucket end
				if tp >= bucket.minPx and (bucket.maxPx == nil or tp <= bucket.maxPx) then
					local bMax, bActive, bReady = UpdateBucketBlocks(ctx, entry, bucket.blocks, tp, true, transform, toWorld, tileSize, pMinU, pMaxU, pMinV, pMaxV, treeAlpha, roofAlpha, wanted, state)
					if bActive then hasActive = true end
					if bMax > maxBase then maxBase = bMax end
					if not bReady then activeReady = false end
				end
			end

			if fogMode == "SHROUD" then
				local blurMax = PlaceBlurredShroud(wanted, ctx, entry, tier0Bucket or tiers[1], pMinU, pMaxU, pMinV, pMaxV, state)
				maxBase = math.max(maxBase, blurMax)
			end

			local waitKey = entry.sourceID
			if hasActive and not activeReady then
				local since = Map3D.fallbackWait[waitKey] or now
				Map3D.fallbackWait[waitKey] = since
				if now - since < Map3D.fallbackTimeout then
					state.needTick = true
					if tier0Bucket ~= nil and tier0Bucket.maxPx ~= nil and tp > tier0Bucket.maxPx then
						local bMax = UpdateBucketBlocks(ctx, entry, tier0Bucket.blocks, tp, false, transform, toWorld, tileSize, pMinU, pMaxU, pMinV, pMaxV, treeAlpha, roofAlpha, wanted, state)
						maxBase = math.max(maxBase, bMax)
					end
				end
			else
				Map3D.fallbackWait[waitKey] = nil
			end
		end
	end

	ReleaseUnused(wanted)
	UpdateOcean(ctx.container, ctx.isWorld == true, maxBase, oceanR, oceanG, oceanB, landDesat)
	Map3D.lastBaseAlpha = maxBase
	Map3D.frame:SetAlpha(1)
	Map3D.frame:SetShown(maxBase > 0.001)
	if state.needTick then ScheduleStreamTick() end
	if maxBase > 0.001 and MapUtils:GetMap3DTimeMode() ~= "STATIC" then
		ScheduleClockTick()
	elseif Map3D.clockPending then
		Map3D.clockGen = Map3D.clockGen + 1
		Map3D.clockPending = nil
	end
end
