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
	maelstromTex = nil,
	pool = {},
	active = {},
	wanted = {},
	fallbackWait = {},
	lastCtx = {},
	savedEntries = {},
	state = {},
	lastBaseAlpha = 0,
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

local function ReleaseUnused(wanted)
	for key, tex in pairs(Map3D.active) do
		if wanted == nil or not wanted[key] then
			tex:Hide()
			Map3D.active[key] = nil
			tinsert(Map3D.pool, tex)
		end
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

function MapUtils:GetMap3DStateKey()
	if not Map3D.hasData then return "" end
	local far, mid, near = MapUtils:GetMap3DBands()
	local f1s, f1e, f2s, f2e = MapUtils:GetMap3DFadeRanges()
	local db = type(MAUTTAB) == "table" and MAUTTAB or {}

	return format("%s:%s:%s:%d:%d:%d:%d:%s:%d:%s:%d", far, mid, near, f1s, f1e, f2s, f2e, db["MAP3DTREES"] or "AUTOFADE", tonumber(db["MAP3DTREEALPHA"]) or 100, db["MAP3DROOFS"] or "AUTOFADE", tonumber(db["MAP3DROOFALPHA"]) or 100)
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

function MapUtils:HideMap3D()
	Map3D.lastBaseAlpha = 0
	Map3D.retryPending = nil
	Map3D.hasLastCtx = false
	wipe(Map3D.fallbackWait)
	ReleaseUnused(nil)
	if Map3D.oceanTex ~= nil then Map3D.oceanTex:Hide() end
	if Map3D.maelstromTex ~= nil then Map3D.maelstromTex:Hide() end
	if Map3D.frame ~= nil then Map3D.frame:Hide() end
end

local function UpdateOcean(container, isWorld, alpha)
	if alpha <= 0.001 then
		if Map3D.oceanTex ~= nil and Map3D.oceanTex:IsShown() then Map3D.oceanTex:Hide() end
		if Map3D.maelstromTex ~= nil and Map3D.maelstromTex:IsShown() then Map3D.maelstromTex:Hide() end

		return
	end

	local refW, refH = container.refWidth, container.refHeight
	local ocean = Map3D.oceanTex
	if ocean == nil then
		ocean = SoftTexture(Map3D.frame:CreateTexture(nil, "ARTWORK", nil, -8))
		ocean:SetTexture(Map3D.oceanPath, "REPEAT", "REPEAT", "TRILINEAR")
		Map3D.oceanTex = ocean
	end

	if ocean.placedRefW ~= refW or ocean.placedRefH ~= refH then
		ocean.placedRefW, ocean.placedRefH = refW, refH
		local pad = Map3D.oceanPad
		local oceanW, oceanH = refW * (1 + pad * 2), refH * (1 + pad * 2)
		local tile = math.max(1, refH * Map3D.oceanTileScale)
		ocean:ClearAllPoints()
		ocean:SetPoint("TOPLEFT", container, "TOPLEFT", -refW * pad, refH * pad)
		ocean:SetSize(oceanW, oceanH)
		ocean:SetTexCoord(0, oceanW / tile, 0, oceanH / tile)
	end

	if ocean.placedAlpha == nil or math.abs(ocean.placedAlpha - alpha) > 0.002 then
		ocean.placedAlpha = alpha
		ocean:SetAlpha(alpha)
	end

	if not ocean:IsShown() then ocean:Show() end

	if isWorld then
		local ms = Map3D.maelstromTex
		if ms == nil then
			ms = SoftTexture(Map3D.frame:CreateTexture(nil, "ARTWORK", nil, -7))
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

		if ms.placedAlpha == nil or math.abs(ms.placedAlpha - alpha) > 0.002 then
			ms.placedAlpha = alpha
			ms:SetAlpha(alpha)
		end

		if not ms:IsShown() then ms:Show() end
	elseif Map3D.maelstromTex ~= nil and Map3D.maelstromTex:IsShown() then
		Map3D.maelstromTex:Hide()
	end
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
	local mediaPath = Map3D.mediaPath
	local active = Map3D.active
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

	for i = 1, #cells do
		local r = rects[i]
		local left, right, top, bottom = r.left, r.right, r.top, r.bottom
		local inStrict = vMinU == nil or (right >= vMinU and left <= vMaxU and bottom >= vMinV and top <= vMaxV)
		local inPad = inStrict or (right >= pMinU and left <= pMaxU and bottom >= pMinV and top <= pMaxV)
		if inPad then
			local w = (right - left) * refW
			local h = (bottom - top) * refH
			if w > 0.5 and h > 0.5 then
				local cell = cells[i]
				local key = byLayer[cell.idx]
				if key == nil then
					key = tostring(sourceID) .. cell.keySuffix
					byLayer[cell.idx] = key
				end
				local tex = active[key]
				if tex == nil and not inStrict and state.prefetchLeft <= 0 then
					state.needTick = true
				elseif tex == nil then
					if not inStrict then state.prefetchLeft = state.prefetchLeft - 1 end
					tex = AcquireTexture()
					active[key] = tex
				end

				if tex ~= nil then
					wanted[key] = true
					local fullPath = cell._fullPath
					if fullPath == nil or cell._mediaPath ~= mediaPath then
						fullPath = mediaPath .. cell.texName
						cell._fullPath = fullPath
						cell._mediaPath = mediaPath
					end
					if tex.placedPath ~= fullPath then
						tex.placedPath = fullPath
						tex:SetTexture(fullPath, "CLAMP", "CLAMP", "TRILINEAR")
					end

					if tex.placedSub ~= subLevel then
						tex.placedSub = subLevel
						tex:SetDrawLayer("ARTWORK", subLevel)
					end

					if tex.placedRefW ~= refW or tex.placedRefH ~= refH or tex.placedKey ~= key then
						tex.placedRefW, tex.placedRefH, tex.placedKey = refW, refH, key
						tex:ClearAllPoints()
						tex:SetPoint("TOPLEFT", container, "TOPLEFT", left * refW, -top * refH)
						tex:SetSize(w, h)
					end

					if tex.placedAlpha == nil or math.abs(tex.placedAlpha - blockAlpha) > 0.002 then
						tex.placedAlpha = blockAlpha
						tex:SetAlpha(blockAlpha)
					end

					if not tex:IsShown() then tex:Show() end
					if inStrict and not IsTextureLoaded(tex) then allLoaded = false end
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
	EnsureFrame(ctx.container)
	local wanted = wipe(Map3D.wanted)
	local maxBase = 0
	local now = GetTime()
	local state = Map3D.state
	state.prefetchLeft = Map3D.prefetchPerFrame
	state.needTick = false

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
					local list = bucket.blocks
					for i = 1, #list do
						local block = list[i]
						local minPx = block.minPixels or 0
						local maxPx = block.maxPixels
						if tp >= minPx and (maxPx == nil or tp <= maxPx) then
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
				end
			end

			local waitKey = entry.sourceID
			if hasActive and not activeReady then
				local since = Map3D.fallbackWait[waitKey] or now
				Map3D.fallbackWait[waitKey] = since
				if now - since < Map3D.fallbackTimeout then
					state.needTick = true
					if tier0Bucket ~= nil and tier0Bucket.maxPx ~= nil and tp > tier0Bucket.maxPx then
						local list = tier0Bucket.blocks
						for i = 1, #list do
							local block = list[i]
							local blockUV = GetBlockUV(block, transform, toWorld, tileSize)
							if pMinU == nil or (blockUV.right >= pMinU and blockUV.left <= pMaxU and blockUV.bottom >= pMinV and blockUV.top <= pMaxV) then
								local bA = UpdateBlock(ctx, entry, block, blockUV, treeAlpha, roofAlpha, wanted, state)
								if bA > maxBase then maxBase = bA end
							end
						end
					end
				end
			else
				Map3D.fallbackWait[waitKey] = nil
			end
		end
	end

	ReleaseUnused(wanted)
	UpdateOcean(ctx.container, ctx.isWorld == true, maxBase)
	Map3D.lastBaseAlpha = maxBase
	Map3D.frame:SetAlpha(1)
	Map3D.frame:SetShown(maxBase > 0.001)
	if state.needTick then ScheduleStreamTick() end
end
