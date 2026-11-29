local _, MapUtils = ...
-- Texture resolvers: lets another addon hand MapUtils a replacement file for a game texture it draws
-- (for example a higher-resolution copy of the same picture). A resolver is called as
--   resolver(fileID, kind) -> file[, filter]
-- kind: "art" (world, continent, zone and city map art tiles), "minimap" (outdoor minimap tiles),
-- "interior" (cave and building minimap tiles), "instanceminimap" (tiles of minimap-built dungeon maps).
-- file is a file ID or a path to the same picture (any resolution: MapUtils keeps its texture coordinates);
-- filter optionally overrides the texture filter ("LINEAR", "TRILINEAR", ...). Return nil to keep the game's.
-- fileID can also be a path: MapUtils' own textures go through the same calls (resolvers can ignore those).
-- Results are cached per file, so a resolver should answer the same for the same file.
local resolvers = {}
local cache = {}
local function Lookup(fileID, kind)
	for _, resolver in ipairs(resolvers) do
		local ok, file, filter = pcall(resolver, fileID, kind)
		if not ok then
			geterrorhandler()(file)
		elseif file ~= nil then
			return {file, filter}
		end
	end

	return false
end

function MapUtils:ResolveTexture(fileID, kind, filter)
	if resolvers[1] == nil or fileID == nil then return fileID, filter end
	local byKind = cache[kind]
	if byKind == nil then
		byKind = {}
		cache[kind] = byKind
	end

	local hit = byKind[fileID]
	if hit == nil then
		hit = Lookup(fileID, kind)
		byKind[fileID] = hit
	end

	if hit == false then return fileID, filter end

	return hit[1], hit[2] or filter
end

-- for texture:SetTexture(...) on map art tiles (default wrap, trilinear)
function MapUtils:ResolveArtTexture(fileID)
	local file, filter = MapUtils:ResolveTexture(fileID, "art", "TRILINEAR")

	return file, nil, nil, filter
end

-- (tiles already on the map keep their file until they are drawn again: register at load time)
local function Changed()
	wipe(cache)
end

MapUtilsAPI = MapUtilsAPI or {}
function MapUtilsAPI.RegisterTextureResolver(resolver)
	if type(resolver) ~= "function" then return end
	for _, known in ipairs(resolvers) do
		if known == resolver then return end
	end

	tinsert(resolvers, resolver)
	Changed()
end

function MapUtilsAPI.UnregisterTextureResolver(resolver)
	for index, known in ipairs(resolvers) do
		if known == resolver then
			tremove(resolvers, index)
			Changed()

			return
		end
	end
end
