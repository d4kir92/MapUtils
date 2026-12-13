local _, MapUtils = ...
MapUtils.INSTANCEDATA = MapUtils.INSTANCEDATA or {["dungeonMaps"] = {}, ["raidMaps"] = {}, ["instanceToMap"] = {}, ["art"] = {}}
local data = MapUtils.INSTANCEDATA
local ATLAS_FOREVER = "Santiago Reyes - Atlas de Azeroth: Forever"
data.art[2959] = {"City of Dalaran", {{2959, "City of Dalaran (1)", ATLAS_FOREVER}, {"2959_2", "City of Dalaran (2)", ATLAS_FOREVER}}}
data.art[2998] = {"Excavation Site: Wetlands", {{2998, nil, ATLAS_FOREVER}}}
data.art[2999] = {"Ruins of Lordaeron", {{2999, nil, ATLAS_FOREVER}}}
data.art[3065] = {"Hall of the Thanes", {{3065, nil, ATLAS_FOREVER}}}
data.art[900001] = {"The Drowned City", {{900001, "The Drowned City", ATLAS_FOREVER}, {"900001_2", "Atal'Byzal", ATLAS_FOREVER}}}
data.art[2970] = data.art[900001]
data.art[900002] = {"Krol'dok Stronghold", {{900002, nil, ATLAS_FOREVER}}}
data.art[3039] = data.art[900002]
data.art[900003] = {"Alcaz Prison", {{900003, "Main Unit", ATLAS_FOREVER}, {"900003_2", "Maximum Security Unit", ATLAS_FOREVER}}}
data.art[2994] = data.art[900003]
data.art[900004] = {"Blackmaw Hold", {{900004, "Blackmaw Grove", ATLAS_FOREVER}, {"900004_2", "Festering Grotto", ATLAS_FOREVER}, {"900004_3", "Depths of the Fallen Grove", ATLAS_FOREVER}, {"900004_4", "Depths of the Elders", ATLAS_FOREVER}, {"900004_5", "Depths of the Burrow", ATLAS_FOREVER}, {"900004_6", "Depths of Forbidden Magic", ATLAS_FOREVER}}}
data.art[2974] = data.art[900004]
data.art[900005] = {"Shaper's Terrace", {{900005, nil, ATLAS_FOREVER}}}
data.art[3001] = data.art[900005]
data.art[2981] = {"Hyjal Summit", {{2981, "Hyjal Summit", ATLAS_FOREVER}, {"2981_3", "The Undergrove", ATLAS_FOREVER}, {"2981_4", "Emerald Antechamber", ATLAS_FOREVER}, {"2981_2", "Dreambound Pinnacle", ATLAS_FOREVER}}}
data.art[3052] = {
	"The Barrow Deeps",
	{
		{3052, nil, nil, {["w"] = 1024, ["h"] = 768, ["kind"] = "adt", ["tiles"] = "7642971:0:0:256:256:0,7642973:256:0:256:256:0,7643021:512:0:256:256:0,7643023:768:0:256:256:0,7642977:0:256:256:256:0,7642979:256:256:256:256:0,7643025:512:256:256:256:0,7643027:768:256:256:256:0,7643055:0:512:256:256:0,7643057:256:512:256:256:0,7643089:512:512:256:256:0,7643091:768:512:256:256:0"}},
	},
}
