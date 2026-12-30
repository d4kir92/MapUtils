local _, MapUtils = ...
local Core = MapUtils.Profiler
local Render = {
	countTextures = true,
	stateSampleInterval = 3,
	hitchThreshold = 0.025,
	hitchMax = 20,
	longestMax = 10,
	hitches = {},
	longest = {},
	mapTypeNames = {[0] = "cosmic", [1] = "world", [2] = "continent", [3] = "zone", [4] = "dungeon", [5] = "micro", [6] = "orphan"},
}

function Render.CountCanvasPins()
	local own, blizz = 0, 0
	for _, list in ipairs(MapUtils.CanvasPinLists or {}) do
		for i = 1, #list do
			if list[i]:IsShown() then own = own + 1 end
		end
	end

	if WorldMapFrame ~= nil and WorldMapFrame.pinPools ~= nil then
		for _, pool in pairs(WorldMapFrame.pinPools) do
			if pool.GetNumActive ~= nil then
				blizz = blizz + (pool:GetNumActive() or 0)
			elseif pool.EnumerateActive ~= nil then
				for _ in pool:EnumerateActive() do
					blizz = blizz + 1
				end
			end
		end
	end

	return own, blizz
end

function MapUtils:ToggleProfilerTextureCount()
	Render.countTextures = not Render.countTextures
	MapUtils:INFO("Profiler texture counting " .. (Render.countTextures and "on" or "off"))
end

function Render.GetStateKey()
	if WorldMapFrame == nil or not WorldMapFrame:IsShown() then
		local combat = InCombatLockdown ~= nil and InCombatLockdown() and "combat" or "idle"
		local inInst = IsInInstance ~= nil and select(1, IsInInstance())
		local place = inInst and "inst" or "world"

		return format("map closed (%s/%s)", combat, place)
	end
	local scroll = WorldMapFrame and WorldMapFrame.ScrollContainer
	if scroll == nil then return "map closed (no scroll)" end
	local scale = MapUtils:GetCanvasScale(scroll) or 0
	local sx, sy = MapUtils:GetCanvasScroll(scroll)
	local x, y = sx or 0, sy or 0
	local mapID = WorldMapFrame:GetMapID()
	local last = Render.lastView
	local action = "still"
	if last and last.mapID ~= mapID then
		action = "map switch"
	elseif last and math.abs(scale - last.scale) > last.scale * 0.0005 then
		action = scale > last.scale and "zoom in" or "zoom out"
	elseif last and (math.abs(x - last.x) > 0.0001 or math.abs(y - last.y) > 0.0001) then
		action = "pan"
	end

	Render.lastView = Render.lastView or {}
	Render.lastView.mapID, Render.lastView.scale, Render.lastView.x, Render.lastView.y = mapID, scale, x, y
	local info = mapID and C_Map.GetMapInfo(mapID)
	local mapType = info and Render.mapTypeNames[info.mapType] or "?"
	local minScale = (type(scroll.zoomLevels) == "table" and scroll.zoomLevels[1] ~= nil and scroll.GetScaleForMinZoom) and scroll:GetScaleForMinZoom() or 0
	local zoom = minScale > 0 and scale / minScale or 1
	local level = zoom < 1.5 and "out" or zoom < 4 and "mid" or zoom < 12 and "in" or "max"

	return format("%-10s %-9s zoom %-3s", action, mapType, level)
end

function Render.AddLongest(hitch)
	local list = Render.longest
	if #list >= Render.longestMax and hitch.ms <= list[#list].ms then return end
	tinsert(list, hitch)
	table.sort(list, function(a, b) return a.ms > b.ms end)
	if #list > Render.longestMax then list[#list] = nil end
end

function Render.OnFrame(state, delta, lua, key, prevKey, gcText, top, prevHistory)
	local afterCount = Render.countedLastFrame
	Render.countedLastFrame = false
	local now = GetTime()
	if delta >= Render.hitchThreshold and not afterCount then
		local hitch = {
			at = Core.GetDuration(),
			key = key,
			prev = prevKey,
			ms = delta * 1000,
			lua = lua,
			prevLua = prevHistory and prevHistory.total or 0,
			prevTop = Core.FormatTop(prevHistory and prevHistory.top),
			gc = gcText,
			top = Core.FormatTop(top),
		}
		tinsert(Render.hitches, hitch)
		if #Render.hitches > Render.hitchMax then tremove(Render.hitches, 1) end
		Render.AddLongest(hitch)
	end

	if not key:find("^map closed") and Render.countTextures and (Render.lastStateSample == nil or now - Render.lastStateSample >= Render.stateSampleInterval) then
		Render.lastStateSample = now
		Render.countedLastFrame = true
		if Core ~= nil and Core.MarkSelfCostFrame ~= nil then Core.MarkSelfCostFrame() end
		local results = Render.MeasureLayers(true)
		local textures, masks = 0, 0
		for _, stats in pairs(results) do
			textures, masks = textures + stats.textures, masks + stats.masks
		end

		local ownPins, blizzPins = Render.CountCanvasPins()
		state.textures = (state.textures or 0) + textures
		state.masks = (state.masks or 0) + masks
		state.ownPins = (state.ownPins or 0) + ownPins
		state.blizzPins = (state.blizzPins or 0) + blizzPins
		state.samples = (state.samples or 0) + 1
	end
end

function Render.AddonLines(lines)
	local count = C_AddOns and C_AddOns.GetNumAddOns and C_AddOns.GetNumAddOns() or GetNumAddOns and GetNumAddOns() or 0
	local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	local getInfo = C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
	local header = #lines + 1
	tinsert(lines, "")
	local line = {}
	local loaded = 0
	for index = 1, count do
		local name = getInfo and getInfo(index)
		if name ~= nil and isLoaded and isLoaded(index) then
			loaded = loaded + 1
			local version = Core.GetMetadata(name, "Version")
			tinsert(line, version ~= nil and version ~= "" and name .. " " .. version or name)
			if #line == 6 then
				tinsert(lines, "  " .. table.concat(line, ", "))
				line = {}
			end
		end
	end

	if #line > 0 then tinsert(lines, "  " .. table.concat(line, ", ")) end
	lines[header] = format("Loaded addons (%d):", loaded)
end

function Render.ReportLines(lines)
	tinsert(lines, "")
	tinsert(lines, "Map context: " .. ((WorldMapFrame and WorldMapFrame:IsShown() and WorldMapFrame.ScrollContainer) and Render.BenchContext() or "map closed"))
	tinsert(lines, "tex / masks per state are averaged texture counts (every " .. Render.stateSampleInterval .. " s while the map is open); hitches skip the frame after each count (profiler's own cost)")
	tinsert(lines, "")
	tinsert(lines, format("Hitches >= %d ms (last %d): time, state, frame ms, MapUtils lua ms, memory change (gc = Lua garbage collection ran), top self ms", Render.hitchThreshold * 1000, Render.hitchMax))
	for _, hitch in ipairs(Render.hitches) do
		tinsert(lines, format("  %6.1fs %s %6.1f %6.2f %-11s %s", hitch.at, hitch.key, hitch.ms, hitch.lua, hitch.gc or "", hitch.top))
	end

	tinsert(lines, "")
	tinsert(lines, format("Longest frames (top %d): time, state before -> state, frame ms, MapUtils lua ms, memory change, top self ms; next line: Lua of the frame before", Render.longestMax))
	for _, hitch in ipairs(Render.longest) do
		tinsert(lines, format("  %6.1fs %s -> %s %8.1f %6.2f %-11s %s", hitch.at, hitch.prev or "-", hitch.key, hitch.ms, hitch.lua, hitch.gc or "", hitch.top))
		tinsert(lines, format("          frame before: lua %.2f ms, %s", hitch.prevLua or 0, hitch.prevTop))
	end

	local reasons = {}
	for _, stat in pairs(Core.stats) do
		if stat.label:find("^World pin layout: ") or stat.label:find("^Quest cache rebuild: ") then tinsert(reasons, stat) end
	end

	if #reasons > 0 then
		table.sort(reasons, function(a, b) return a.label < b.label end)
		tinsert(lines, "")
		tinsert(lines, "Rebuild reasons (calls):")
		for _, stat in ipairs(reasons) do
			tinsert(lines, format("  %-48s %7d", stat.label, stat.calls))
		end
	end

	tinsert(lines, "")
	Render.AddonLines(lines)
end

MapUtils:SetupProfiler({
	title = "MapUtils",
	prefix = "MapUtils",
	command = "/maputils profile",
	db = function()
		MAUTTAB = MAUTTAB or {}

		return MAUTTAB
	end,
	headerInfo = function()
		local settings = type(MAUTTAB) == "table" and MAUTTAB or {}
		local zoneStyle = settings["MAPSTYLE"] or "MIXED"

		return format("Flavor: %s | map style %s, city style %s", tostring(MapUtils.GetFlavor and MapUtils:GetFlavor() or "?"), tostring(zoneStyle), tostring(settings["CITYMAPSTYLE"] or zoneStyle))
	end,
	stateKey = Render.GetStateKey,
	stateHeader = "tex / masks / own+blizz pins",
	stateColumns = function(state)
		local samples = state.samples or 0
		if samples == 0 then return "    -     -        -" end

		return format("%5d %5d %4d+%4d", state.textures / samples, state.masks / samples, (state.ownPins or 0) / samples, (state.blizzPins or 0) / samples)
	end,
	onFrame = Render.OnFrame,
	onReset = function()
		wipe(Render.hitches)
		wipe(Render.longest)
		Render.lastView = nil
		Render.lastStateSample = nil
		Render.countedLastFrame = false
	end,
	focus = function() return WorldMapFrame ~= nil and WorldMapFrame:IsShown() end,
	focusLabel = "the map is open",
	idleLabel = "the map is closed",
	reportLines = Render.ReportLines,
	skipLabels = {"SmoothZoom.CanPan"},
	skipMethods = {"ToggleProfilerTextureCount", "RegisterRenderLayer", "ToggleRenderProfiler", "RunRenderBenchmark"},
	buttons = {
		{label = "Layers", width = 90, onClick = function() MapUtils:ToggleRenderProfiler() end},
		{label = "Benchmark", width = 100, onClick = function() MapUtils:RunRenderBenchmark() end},
	},
})

Render.render = {
	layers = {},
	rowHeight = 18,
	faintAlpha = 0.05,
	fpsSamples = {},
	columns = {
		{title = "Layer", width = 190, justify = "LEFT"},
		{title = "Frames", width = 56},
		{title = "Textures", width = 64},
		{title = "Masks", width = 56},
		{title = "Faint", width = 50},
		{title = "Text", width = 44},
		{title = "", width = 70},
	},
}

function MapUtils:RegisterRenderLayer(name, getter)
	local render = Render.render
	for _, layer in ipairs(render.layers) do
		if layer.name == name then
			layer.getter = getter

			return
		end
	end

	tinsert(render.layers, {name = name, getter = getter, enabled = true})
end

function Render.GetLayerFrames(layer)
	local ok, result = pcall(layer.getter)
	if not ok or result == nil then return {} end
	if type(result) ~= "table" or result.GetObjectType ~= nil then return {result} end
	local frames = {}
	for _, frame in pairs(result) do
		if type(frame) == "table" and frame.GetObjectType ~= nil then tinsert(frames, frame) end
	end

	return frames
end

function Render.GetAlpha(region)
	if region.GetEffectiveAlpha ~= nil then return region:GetEffectiveAlpha() end

	return region:GetAlpha()
end

function Render.CountRegion(region, stats)
	if region == nil or (region.IsForbidden ~= nil and region:IsForbidden()) then return end
	local visible = region:IsVisible()
	if MapUtils:IsSecret(visible) or not visible then return end
	local kind = region:GetObjectType()
	if MapUtils:IsSecret(kind) then return end
	if kind == "MaskTexture" then
		stats.masks = stats.masks + 1
	elseif kind == "Texture" or kind == "Line" then
		stats.textures = stats.textures + 1
		local alpha = Render.GetAlpha(region)
		if not MapUtils:IsSecret(alpha) and type(alpha) == "number" and alpha < Render.render.faintAlpha then stats.faint = stats.faint + 1 end
	elseif kind == "FontString" then
		stats.text = stats.text + 1
	end
end

function Render.CountRegions(stats, ...)
	for i = 1, select("#", ...) do
		Render.CountRegion(select(i, ...), stats)
	end
end

function Render.CountChildren(stats, skip, ...)
	for i = 1, select("#", ...) do
		local child = select(i, ...)
		if not skip[child] then Render.CountFrame(child, stats, skip) end
	end
end

function Render.CountFrame(frame, stats, skip)
	if frame == nil or (frame.IsForbidden ~= nil and frame:IsForbidden()) then return end
	local visible = frame:IsVisible()
	if MapUtils:IsSecret(visible) or not visible then return end
	stats.frames = stats.frames + 1
	Render.CountRegions(stats, frame:GetRegions())
	Render.CountChildren(stats, skip, frame:GetChildren())
end

function Render.NewStats()
	return {frames = 0, textures = 0, masks = 0, faint = 0, text = 0}
end

function Render.MeasureLayers(skipCanvas)
	local render = Render.render
	local owner = {}
	local framesOf = {}
	for _, layer in ipairs(render.layers) do
		framesOf[layer] = Render.GetLayerFrames(layer)
		for _, frame in ipairs(framesOf[layer]) do
			owner[frame] = layer
		end
	end

	local results = {}
	for _, layer in ipairs(render.layers) do
		local stats = Render.NewStats()
		for _, frame in ipairs(framesOf[layer]) do
			Render.CountFrame(frame, stats, owner)
		end

		results[layer] = stats
	end

	local canvas = Render.NewStats()
	if not skipCanvas then
		local child = WorldMapFrame and WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
		if child then Render.CountFrame(child, canvas, {}) end
	end

	return results, canvas, owner
end

function Render.SetFrameHidden(frame, hidden)
	if not frame.mapUtilsRenderHooked then
		frame.mapUtilsRenderHooked = true
		frame.mapUtilsWanted = frame:IsShown()
		hooksecurefunc(frame, "Show", function(self)
			if self.mapUtilsRenderGuard then return end
			self.mapUtilsWanted = true
			if self.mapUtilsRenderOff then
				self.mapUtilsRenderGuard = true
				self:Hide()
				self.mapUtilsRenderGuard = false
			end
		end)
		hooksecurefunc(frame, "Hide", function(self)
			if self.mapUtilsRenderGuard then return end
			self.mapUtilsWanted = false
		end)
		hooksecurefunc(frame, "SetShown", function(self, shown)
			if self.mapUtilsRenderGuard then return end
			self.mapUtilsWanted = shown and true or false
			if shown and self.mapUtilsRenderOff then
				self.mapUtilsRenderGuard = true
				self:Hide()
				self.mapUtilsRenderGuard = false
			end
		end)
	end

	if frame.mapUtilsRenderOff == hidden then return end
	frame.mapUtilsRenderOff = hidden
	frame.mapUtilsRenderGuard = true
	if hidden then
		frame.mapUtilsWanted = frame:IsShown()
		frame:Hide()
	elseif frame.mapUtilsWanted then
		frame:Show()
	end

	frame.mapUtilsRenderGuard = false
end

function Render.ApplyLayers()
	for _, layer in ipairs(Render.render.layers) do
		if not layer.enabled or layer.touched then
			for _, frame in ipairs(Render.GetLayerFrames(layer)) do
				Render.SetFrameHidden(frame, not layer.enabled)
			end

			layer.touched = not layer.enabled
		end
	end
end

function Render.ToggleLayer(layer)
	layer.enabled = not layer.enabled
	layer.touched = true
	Render.ApplyLayers()
	wipe(Render.render.fpsSamples)
	Render.RefreshRender()
end

function Render.CreateRenderRow(parent, index)
	local render = Render.render
	local row = CreateFrame("Frame", nil, parent)
	row:SetHeight(render.rowHeight)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(64 + index * render.rowHeight))
	row:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
	row.cells = {}
	local x = 0
	for i, column in ipairs(render.columns) do
		if i < #render.columns then
			local cell = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			cell:SetPoint("LEFT", row, "LEFT", x + 2, 0)
			cell:SetWidth(column.width - 4)
			cell:SetJustifyH(column.justify or "RIGHT")
			cell:SetWordWrap(false)
			row.cells[i] = cell
		else
			row.button = Core.CreateButton(row, "On", column.width - 6, function()
				if row.layer then Render.ToggleLayer(row.layer) end
			end)
			row.button:SetHeight(render.rowHeight)
			row.button:SetPoint("LEFT", row, "LEFT", x + 4, 0)
		end

		x = x + column.width
	end

	return row
end

function Render.CreateRenderUI()
	local render = Render.render
	if render.window ~= nil then return render.window end
	local window = MapUtils:CreateUIWindow({
		name = "MapUtilsRenderProfiler", width = 600, height = 420,
		title = "MapUtils Render Layers", resizable = false,
	})
	window:ClearAllPoints()
	window:SetPoint("CENTER", 0, 0)
	window:SetFrameStrata("DIALOG")
	local content = window.content
	content:SetWidth(math.max(window.contentWidth or 0, 530))
	window.summary = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	window.summary:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -4)
	window.summary:SetPoint("RIGHT", content, "RIGHT", 0, 0)
	window.summary:SetJustifyH("LEFT")
	window.summary:SetSpacing(2)
	local x = 0
	for _, column in ipairs(render.columns) do
		local header = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		header:SetPoint("TOPLEFT", content, "TOPLEFT", x + 2, -64)
		header:SetWidth(column.width - 4)
		header:SetJustifyH(column.justify or "RIGHT")
		header:SetText(column.title)
		x = x + column.width
	end

	window.rows = {}
	local elapsed = 0
	window:HookScript("OnUpdate", function(_, delta)
		local samples = render.fpsSamples
		tinsert(samples, GetFramerate())
		if #samples > 120 then tremove(samples, 1) end
		elapsed = elapsed + delta
		if elapsed < 0.5 then return end
		elapsed = 0
		Core.SavePosition(window)
		Render.ApplyLayers()
		Render.RefreshRender()
	end)
	window:HookScript("OnShow", function()
		wipe(render.fpsSamples)
		Render.RefreshRender()
	end)
	window:HookScript("OnHide", Core.SavePosition)
	Core.RestorePosition(window, "layers")
	render.window = window

	return window
end

function Render.RefreshRender()
	local render = Render.render
	local window = render.window
	if window == nil or not window:IsShown() then return end
	local results, canvas = Render.MeasureLayers()
	local fps = 0
	for _, value in ipairs(render.fpsSamples) do
		fps = fps + value
	end

	fps = #render.fpsSamples > 0 and fps / #render.fpsSamples or GetFramerate()
	local own = Render.NewStats()
	for _, stats in pairs(results) do
		for key, value in pairs(stats) do
			own[key] = own[key] + value
		end
	end

	local mapShown = WorldMapFrame and WorldMapFrame:IsShown()
	window.summary:SetText(format("FPS %.0f (%.1f ms)  |  map %s\nVisible on map canvas: %d frames, %d textures, %d masks (Blizzard + addons)\nMapUtils layers below: %d frames, %d textures, %d masks, %d faint (alpha < %d%%). Off hides the layer for testing.", fps, fps > 0 and 1000 / fps or 0, mapShown and "|cff40ff40open|r" or "|cffff6060closed|r", canvas.frames, canvas.textures, canvas.masks, own.frames, own.textures, own.masks, own.faint, render.faintAlpha * 100))
	for i, layer in ipairs(render.layers) do
		local row = window.rows[i]
		if row == nil then
			row = Render.CreateRenderRow(window.content, i)
			window.rows[i] = row
		end

		local stats = results[layer] or Render.NewStats()
		row.layer = layer
		row.cells[1]:SetText(layer.name)
		row.cells[1]:SetTextColor(layer.enabled and 1 or 0.5, layer.enabled and 1 or 0.5, layer.enabled and 1 or 0.5)
		row.cells[2]:SetText(stats.frames)
		row.cells[3]:SetText(stats.textures)
		row.cells[4]:SetText(stats.masks)
		row.cells[5]:SetText(stats.faint)
		row.cells[6]:SetText(stats.text)
		row.button:SetText(layer.enabled and "On" or "|cffff6060Off|r")
		row:Show()
	end

	window.content:SetHeight(64 + (#render.layers + 2) * render.rowHeight)
	if window.UpdateScroll ~= nil then window:UpdateScroll() end
end

Render.bench = {
	settle = 0.75,
	measure = 2.5,
}

function Render.BenchSetLayers(states)
	for _, layer in ipairs(Render.render.layers) do
		local enabled = states[layer]
		if enabled == nil then enabled = true end
		if layer.enabled ~= enabled then
			layer.enabled = enabled
			layer.touched = true
		end
	end

	Render.ApplyLayers()
end

function Render.BenchContext()
	local scroll = WorldMapFrame and WorldMapFrame.ScrollContainer
	if scroll == nil then return "no scroll" end
	local mapID = WorldMapFrame:GetMapID()
	local info = mapID and C_Map.GetMapInfo(mapID)
	local width, height = scroll:GetSize()
	local ownPins, blizzPins = Render.CountCanvasPins()

	return format("map %s (%s), canvas scale %.3f, view %.0fx%.0f, pins %d own + %d blizz/addons, one map %s, flavor %s, build %s", tostring(mapID), info and info.name or "?", MapUtils:GetCanvasScale(scroll) or 0, width or 0, height or 0, ownPins, blizzPins, tostring(MapUtils.IsOneMap ~= nil and MapUtils:IsOneMap()), tostring(MapUtils.GetFlavor and MapUtils:GetFlavor()), tostring(GetBuildInfo()))
end

function Render.BenchFinish(bench, aborted)
	bench.frame:SetScript("OnUpdate", nil)
	Render.BenchSetLayers(bench.original)
	Render.bench.running = nil
	local lines = {"MapUtils benchmark " .. date("%Y-%m-%d %H:%M:%S"), bench.context}
	if aborted then tinsert(lines, "ABORTED: " .. aborted) end
	local base = bench.results[1]
	for _, result in ipairs(bench.results) do
		local delta = base and result ~= base and format("  (%+.2f ms vs all on)", result.ms - base.ms) or ""
		tinsert(lines, format("%-22s %6.1f fps  %6.2f ms avg  %6.2f ms worst%s", result.name, result.ms > 0 and 1000 / result.ms or 0, result.ms, result.worst, delta))
	end

	tinsert(lines, "Layer counts with all on (frames / textures / masks / faint):")
	for _, layer in ipairs(Render.render.layers) do
		local stats = bench.counts[layer]
		if stats then tinsert(lines, format("  %-20s %4d / %5d / %4d / %4d", layer.name, stats.frames, stats.textures, stats.masks, stats.faint)) end
	end

	local canvas = bench.canvas
	tinsert(lines, format("  %-20s %4d / %5d / %4d / %4d", "whole canvas", canvas.frames, canvas.textures, canvas.masks, canvas.faint))
	local text = table.concat(lines, "\n")
	MapUtils.lastBench = lines
	Render.ShowBenchText(text)
end

function Render.ShowBenchText(text)
	local window = Render.benchWindow
	if window == nil then
		window = MapUtils:CreateUIWindow({
			name = "MapUtilsBenchmark", width = 620, height = 420,
			title = "MapUtils Benchmark", resizable = false,
		})
		window:ClearAllPoints()
		window:SetPoint("CENTER")
		window:SetFrameStrata("DIALOG")
		local content = window.content
		content:SetWidth(math.max(window.contentWidth or 0, 560))
		local hint = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		hint:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -4)
		hint:SetText("Click the text, Ctrl+A, Ctrl+C - or send a screenshot")
		window.edit = CreateFrame("EditBox", nil, content)
		window.edit:SetMultiLine(true)
		window.edit:SetAutoFocus(false)
		window.edit:SetFontObject(ChatFontNormal)
		window.edit:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -22)
		window.edit:SetWidth(560)
		window.edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
		window.edit:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
		window:HookScript("OnHide", Core.SavePosition)
		Core.RestorePosition(window, "bench")
		Render.benchWindow = window
	end

	window.edit:SetText(text)
	window.edit:SetCursorPosition(0)
	local _, lineCount = text:gsub("\n", "")
	window.content:SetHeight(40 + (lineCount + 2) * 15)
	window.edit:SetHeight((lineCount + 2) * 15)
	window:Show()
	if window.UpdateScroll ~= nil then window:UpdateScroll() end
end

function MapUtils:RunRenderBenchmark()
	if Render.bench.running then
		MapUtils:INFO("Benchmark already running")

		return
	end

	if WorldMapFrame == nil or not WorldMapFrame:IsShown() or WorldMapFrame.ScrollContainer == nil then
		MapUtils:INFO("Open the world map first, set the view you want to measure, then run the benchmark again")

		return
	end

	local bench = {
		results = {},
		original = {},
		phases = {},
		context = Render.BenchContext(),
		frame = Render.bench.frame or CreateFrame("Frame"),
	}

	Render.bench.frame = bench.frame
	Render.bench.running = bench
	for _, layer in ipairs(Render.render.layers) do
		bench.original[layer] = layer.enabled
	end

	Render.BenchSetLayers({})
	bench.counts, bench.canvas = Render.MeasureLayers()
	tinsert(bench.phases, {name = "all on", states = {}})
	for _, layer in ipairs(Render.render.layers) do
		local stats = bench.counts[layer]
		if stats and stats.frames > 0 then tinsert(bench.phases, {name = layer.name .. " off", states = {[layer] = false}}) end
	end

	local allOff = {}
	for _, layer in ipairs(Render.render.layers) do
		allOff[layer] = false
	end

	tinsert(bench.phases, {name = "all off", states = allOff})
	tinsert(bench.phases, {name = "all on (again)", states = {}})
	local seconds = #bench.phases * (Render.bench.settle + Render.bench.measure)
	MapUtils:INFO(format("Benchmark started: %d steps, about %d s. Do not move or zoom the map.", #bench.phases, math.ceil(seconds)))
	local index, elapsed, sum, count, worst = 0, 0, 0, 0, 0
	local function NextPhase()
		index = index + 1
		local phase = bench.phases[index]
		if phase == nil then
			Render.BenchFinish(bench)

			return
		end

		Render.BenchSetLayers(phase.states)
		elapsed, sum, count, worst = 0, 0, 0, 0
	end

	NextPhase()
	bench.frame:SetScript("OnUpdate", function(_, delta)
		if not WorldMapFrame:IsShown() then
			Render.BenchFinish(bench, "world map closed")

			return
		end

		elapsed = elapsed + delta
		if elapsed < Render.bench.settle then return end
		sum = sum + delta
		count = count + 1
		worst = math.max(worst, delta)
		if elapsed < Render.bench.settle + Render.bench.measure then return end
		tinsert(bench.results, {name = bench.phases[index].name, ms = count > 0 and sum / count * 1000 or 0, worst = worst * 1000})
		NextPhase()
	end)
end

function MapUtils:ToggleRenderProfiler()
	local window = Render.CreateRenderUI()
	window:SetShown(not window:IsShown())
end
