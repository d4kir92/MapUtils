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
data.art[2981] = {
	"Hyjal Summit",
	{
		{2981, "Hyjal Summit", nil, {["w"] = 1280, ["h"] = 1024, ["kind"] = "adt", ["tiles"] = "7268890:0:0:256:256:0,7268892:256:0:256:256:0,7268950:512:0:256:256:0,7268952:768:0:256:256:0,7268954:1024:0:256:256:0,7268898:0:256:256:256:0,7268900:256:256:256:256:0,7268956:512:256:256:256:0,7268958:768:256:256:256:0,7268960:1024:256:256:256:0,7268906:0:512:256:256:0,7268908:256:512:256:256:0,7268962:512:512:256:256:0,7268964:768:512:256:256:0,7268966:1024:512:256:256:0,7268914:0:768:256:256:0,7268916:256:768:256:256:0,7268968:512:768:256:256:0,7268970:768:768:256:256:0,7268972:1024:768:256:256:0"}},
		{"2981_2", "Dreambound Pinnacle", nil, {["w"] = 1280, ["h"] = 1280, ["kind"] = "adt", ["tiles"] = "7303510:0:0:256:256:0,7303512:256:0:256:256:0,7303570:512:0:256:256:0,7303572:768:0:256:256:0,7303574:1024:0:256:256:0,7303518:0:256:256:256:0,7303520:256:256:256:256:0,7303578:512:256:256:256:0,7303580:768:256:256:256:0,7303582:1024:256:256:256:0,7303622:0:512:256:256:0,7303624:256:512:256:256:0,7303682:512:512:256:256:0,7303684:768:512:256:256:0,7303686:1024:512:256:256:0,7303630:0:768:256:256:0,7303632:256:768:256:256:0,7303690:512:768:256:256:0,7303692:768:768:256:256:0,7303694:1024:768:256:256:0,7303638:0:1024:256:256:0,7303640:256:1024:256:256:0,7303698:512:1024:256:256:0,7303700:768:1024:256:256:0,7303702:1024:1024:256:256:0"}},
	},
}
data.art[3052] = {
	"The Barrow Deeps",
	{
		{3052, nil, nil, {["w"] = 1024, ["h"] = 768, ["kind"] = "adt", ["tiles"] = "7642971:0:0:256:256:0,7642973:256:0:256:256:0,7643021:512:0:256:256:0,7643023:768:0:256:256:0,7642977:0:256:256:256:0,7642979:256:256:256:256:0,7643025:512:256:256:256:0,7643027:768:256:256:256:0,7643055:0:512:256:256:0,7643057:256:512:256:256:0,7643089:512:512:256:256:0,7643091:768:512:256:256:0"}},
	},
}
