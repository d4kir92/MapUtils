local _, MapUtils = ...

local Map3D = {
	mediaPath = "Interface\\AddOns\\MapUtils\\media\\map3d\\",
	seaPath = "Interface\\AddOns\\MapUtils\\media\\sea",
	roundMaskPath = "Interface\\AddOns\\MapUtils\\media\\zonemasks\\round",
	blocks = {},
	hasData = false,
	frame = nil,
	pool = {},
	active = {},
	wanted = {},
	backdrops = {},
	wantedBackdrops = {},
	lastBaseAlpha = 0,
	treeFadeStart = 160,
	treeFadeEnd = 290,
	roofFadeStart = 210,
	roofFadeEnd = 340,
}

local LAYER_OFFSET = {
	["base"] = 0,
	["roofs"] = 1,
	["trees"] = 2,
}

local function Smooth(value, startVal, endVal)
	if endVal <= startVal then return value >= endVal and 1 or 0 end
	local t = math.max(0, math.min(1, (value - startVal) / (endVal - startVal)))

	return t * t * (3 - 2 * t)
end

function MapUtils:AddMap3DBlock(dataFlavor, instance, block)
	if block == nil or instance == nil then return end
	if MapUtils.GetRevealFlavor ~= nil and dataFlavor ~= nil and dataFlavor ~= MapUtils:GetRevealFlavor() then return end
	local list = Map3D.blocks[instance]
	if list == nil then
		list = {}
		Map3D.blocks[instance] = list
	end

	tinsert(list, block)
	table.sort(list, function(a, b) return (a.priority or 0) < (b.priority or 0) end)
	Map3D.hasData = true
end

function MapUtils:HasMap3DData()
	return Map3D.hasData == true
end

function MapUtils:GetMap3DAlpha()
	return Map3D.lastBaseAlpha or 0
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
	if MapUtils.RefreshZoneDetail ~= nil then MapUtils:RefreshZoneDetail() end
end

function MapUtils:ToggleMap3DRoofs()
	MAUTTAB = MAUTTAB or {}
	if MapUtils:GetMap3DRoofsMode() == "OFF" then
		MAUTTAB["MAP3DROOFS"] = "AUTOFADE"
	else
		MAUTTAB["MAP3DROOFS"] = "OFF"
	end

	if MapUtils.RefreshMap3DSettings ~= nil then MapUtils:RefreshMap3DSettings() end
	if MapUtils.RefreshZoneDetail ~= nil then MapUtils:RefreshZoneDetail() end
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

local function ReleaseUnused(wanted, wantedBackdrops)
	for key, tex in pairs(Map3D.active) do
		if wanted == nil or not wanted[key] then
			tex:Hide()
			Map3D.active[key] = nil
			tinsert(Map3D.pool, tex)
		end
	end

	for key, entry in pairs(Map3D.backdrops) do
		if wantedBackdrops == nil or not wantedBackdrops[key] then entry.tex:Hide() end
	end
end

function MapUtils:HideMap3D()
	Map3D.lastBaseAlpha = 0
	ReleaseUnused(nil, nil)
	if Map3D.frame ~= nil then Map3D.frame:Hide() end
end

local function PlaceBlockBackdrop(wantedBackdrops, container, transform, toWorld, tileSize, sourceID, block, blockAlpha)
	local bd = block.backdrop
	if bd == nil or blockAlpha <= 0.001 then return end
	local northX = (32 - bd.ty0) * tileSize
	local westY = (32 - bd.tx0) * tileSize
	local u1, v1 = toWorld(transform, northX, westY)
	local u2, v2 = toWorld(transform, northX - bd.spanY * tileSize, westY - bd.spanX * tileSize)
	local left, right = math.min(u1, u2), math.max(u1, u2)
	local top, bottom = math.min(v1, v2), math.max(v1, v2)
	local w = (right - left) * container.refWidth
	local h = (bottom - top) * container.refHeight
	if w <= 0.5 or h <= 0.5 then return end
	local key = sourceID .. ":" .. block.id
	wantedBackdrops[key] = true
	local entry = Map3D.backdrops[key]
	if entry == nil then
		local tex = Map3D.frame:CreateTexture(nil, "ARTWORK", nil, -8)
		tex:SetTexture(Map3D.seaPath, "REPEAT", "REPEAT", "TRILINEAR")
		local tile = bd.tile or 2
		tex:SetTexCoord(0, tile, 0, tile)
		local mask = Map3D.frame.CreateMaskTexture ~= nil and Map3D.frame:CreateMaskTexture() or nil
		if mask ~= nil then
			mask:SetTexture(Map3D.roundMaskPath, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mask:SetAllPoints(tex)
			tex:AddMaskTexture(mask)
		end

		entry = {["tex"] = tex, ["mask"] = mask}
		Map3D.backdrops[key] = entry
	end

	local c = bd.color
	if c ~= nil then
		entry.tex:SetVertexColor(c[1], c[2], c[3])
	else
		entry.tex:SetVertexColor(1, 1, 1)
	end

	entry.tex:ClearAllPoints()
	entry.tex:SetPoint("TOPLEFT", container, "TOPLEFT", left * container.refWidth, -top * container.refHeight)
	entry.tex:SetSize(w, h)
	entry.tex:SetAlpha(blockAlpha)
	entry.tex:Show()
end

local function AcquireTexture()
	local tex = tremove(Map3D.pool)
	if tex == nil then
		tex = Map3D.frame:CreateTexture(nil, "ARTWORK")
		tex:SetTexCoord(0, 1, 0, 1)
	end

	return tex
end

local function PlaceBlockLayer(layer, wanted, container, transform, toWorld, tileSize, sourceID, block, blockAlpha)
	local tileMap = block[layer]
	if tileMap == nil or blockAlpha <= 0.001 then return end
	local grid = block.grid or 1
	local cellYards = (block.span / grid) * tileSize
	local subLevel = math.min(7, math.max(-8, ((block.priority or 1) - 1) * 3 + (LAYER_OFFSET[layer] or 0) - 6))
	for cellIdx, texName in pairs(tileMap) do
		local gx = cellIdx % grid
		local gy = (cellIdx - gx) / grid
		local northX = (32 - block.ty0 - gy * (block.span / grid)) * tileSize
		local westY = (32 - block.tx0 - gx * (block.span / grid)) * tileSize
		local u1, v1 = toWorld(transform, northX, westY)
		local u2, v2 = toWorld(transform, northX - cellYards, westY - cellYards)
		local left, right = math.min(u1, u2), math.max(u1, u2)
		local top, bottom = math.min(v1, v2), math.max(v1, v2)
		local w = (right - left) * container.refWidth
		local h = (bottom - top) * container.refHeight
		if w > 0.5 and h > 0.5 then
			local key = sourceID .. ":" .. block.id .. ":" .. layer .. ":" .. cellIdx
			wanted[key] = true
			local tex = Map3D.active[key]
			if tex == nil then
				tex = AcquireTexture()
				tex:SetTexture(Map3D.mediaPath .. texName, "CLAMP", "CLAMP", "LINEAR")
				Map3D.active[key] = tex
			end

			tex:SetDrawLayer("ARTWORK", subLevel)
			tex:ClearAllPoints()
			tex:SetPoint("TOPLEFT", container, "TOPLEFT", left * container.refWidth, -top * container.refHeight)
			tex:SetSize(w, h)
			tex:SetAlpha(blockAlpha)
			tex:Show()
		end
	end
end

local function UpdateBlock(ctx, entry, block, treeAlpha, roofAlpha, wanted, wantedBackdrops)
	local minPx = block.minPixels or 0
	if entry.tilePixels < minPx then return 0 end
	local blockFade = 1
	if block.fadePixels ~= nil and block.fadePixels > minPx then blockFade = Smooth(entry.tilePixels, minPx, block.fadePixels) end
	local bA = entry.w3D * blockFade
	if bA <= 0.001 then return 0 end
	local rA = bA * roofAlpha
	local tA = bA * treeAlpha
	PlaceBlockBackdrop(wantedBackdrops, ctx.container, entry.transform, ctx.toWorld, ctx.tileSize, entry.sourceID, block, bA)
	PlaceBlockLayer("base", wanted, ctx.container, entry.transform, ctx.toWorld, ctx.tileSize, entry.sourceID, block, bA)
	if rA > 0.001 then PlaceBlockLayer("roofs", wanted, ctx.container, entry.transform, ctx.toWorld, ctx.tileSize, entry.sourceID, block, rA) end
	if tA > 0.001 then PlaceBlockLayer("trees", wanted, ctx.container, entry.transform, ctx.toWorld, ctx.tileSize, entry.sourceID, block, tA) end

	return bA
end

function MapUtils:UpdateMap3D(ctx)
	if not Map3D.hasData or ctx == nil or ctx.container == nil or not ctx.container:IsShown() or ctx.container.refWidth == nil then
		MapUtils:HideMap3D()

		return
	end

	if not MapUtils:IsMap3DActiveStyle(ctx.style) then
		MapUtils:HideMap3D()

		return
	end

	EnsureFrame(ctx.container)
	local wanted = wipe(Map3D.wanted)
	local wantedBackdrops = wipe(Map3D.wantedBackdrops)
	local maxBase = 0
	for _, entry in ipairs(ctx.entries or {}) do
		local blocks = Map3D.blocks[entry.instance]
		if blocks ~= nil and entry.w3D > 0.001 then
			local treeAlpha, roofAlpha = MapUtils:GetMap3DOverlayAlphas(entry.tilePixels)
			for _, block in ipairs(blocks) do
				local bA = UpdateBlock(ctx, entry, block, treeAlpha, roofAlpha, wanted, wantedBackdrops)
				if bA > maxBase then maxBase = bA end
			end
		end
	end

	ReleaseUnused(wanted, wantedBackdrops)
	Map3D.lastBaseAlpha = maxBase
	Map3D.frame:SetAlpha(1)
	Map3D.frame:SetShown(maxBase > 0.001)
end
