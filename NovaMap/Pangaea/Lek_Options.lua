local dummyOptionCount = 9

function GetMapScriptInfo()
	local world_age, temperature, rainfall, sea_level, resources = GetCoreMapOptions()
	local mapInfo = {
		Name = "Lekmap v6.3",
		Description = "A map script made for Lekmod based of HB's Mapscript v8.1. Pangaea - Fractal with Beta options by Jacobian",
		IsAdvancedMap = false,
		IconIndex = 0,
		SortIndex = 2,
		SupportsMultiplayer = true,
		CustomOptions = {
			-- 1
			{
				Name = "TXT_KEY_MAP_OPTION_WORLD_AGE", -- 1
				Values = {
					"TXT_KEY_MAP_OPTION_THREE_BILLION_YEARS",
					"TXT_KEY_MAP_OPTION_FOUR_BILLION_YEARS",
					"TXT_KEY_MAP_OPTION_FIVE_BILLION_YEARS",
					"No Mountains",
					"TXT_KEY_MAP_OPTION_RANDOM",
					
				},
				DefaultValue = 2,
				SortPriority = -99,
			},

			-- 2
			{
				Name = "TXT_KEY_MAP_OPTION_TEMPERATURE",	-- 2 add temperature defaults to random
				Values = {
					"TXT_KEY_MAP_OPTION_COOL",
					"TXT_KEY_MAP_OPTION_TEMPERATE",
					"TXT_KEY_MAP_OPTION_HOT",
					"TXT_KEY_MAP_OPTION_RANDOM",
				},
				DefaultValue = 2,
				SortPriority = -98,
			},

			-- 3
			{
				Name = "TXT_KEY_MAP_OPTION_RAINFALL",	-- 3 add rainfall defaults to random
				Values = {
					"TXT_KEY_MAP_OPTION_ARID",
					"TXT_KEY_MAP_OPTION_NORMAL",
					"TXT_KEY_MAP_OPTION_WET",
					"TXT_KEY_MAP_OPTION_RANDOM",
				},
				DefaultValue = 2,
				SortPriority = -97,
			},

			-- 4
			{
				Name = "TXT_KEY_MAP_OPTION_SEA_LEVEL",	-- 4 add sea level defaults to random.
				Values = {
					"TXT_KEY_MAP_OPTION_LOW",
					"TXT_KEY_MAP_OPTION_MEDIUM",
					"TXT_KEY_MAP_OPTION_HIGH",
					"TXT_KEY_MAP_OPTION_RANDOM",
				},
				DefaultValue = 2,
				SortPriority = -96,
			},

			-- 5
			{
				Name = "Start Quality",	-- 5 start quality
				Values = {
					"Legendary Start - Strat Balance",
					"Legendary - Strat Balance + Uranium",
					"TXT_KEY_MAP_OPTION_STRATEGIC_BALANCE",
					"Strategic Balance With Coal",
					"Strategic Balance With Aluminum",
					"Strategic Balance With Coal & Aluminum",
					"TXT_KEY_MAP_OPTION_RANDOM",
				},
				DefaultValue = 2,
				SortPriority = -95,
			},

			-- 6
			{
				Name = "Start Distance",	-- 6 start distance
				Values = {
					"Close",
					"Normal - Old Default",
					"Far",
				},
				DefaultValue = 3,
				SortPriority = -94,
			},

			-- 7
			{
				Name = "Natural Wonders", -- 7 number of natural wonders to spawn
				Values = {
					"0",
					"1",
					"2",
					"3",
					"4",
					"5",
					"6",
					"7",
					"8",
					"9",
					"10",
					"11",
					"12",
					"Random",
					"Default",
					"Between 3-5",
					"Between 2-6",
				},
				DefaultValue = 15,
				SortPriority = -93,
			},

			-- 8
			{
				Name = "Grass Moisture",	-- add setting for grassland moisture (8)
				Values = {
					"Wet",
					"Normal",
					"Dry",
				},

				DefaultValue = 2,
				SortPriority = -92,
			},

			-- 9
			{
				Name = "Rivers",	-- add setting for rivers (9)
				Values = {
					"Sparse",
					"Average",
					"Plentiful",
				},

				DefaultValue = 2,
				SortPriority = -91,
			},

			-- 10
			{
				Name = "Tundra",	-- add setting for tundra (10)
				Values = {
					"Sparse",
					"Average",
					"Plentiful",
				},

				DefaultValue = 2,
				SortPriority = -90,
			},

			{
				Name = "Map Size Modifier",
				Values = {"80%", "100%", "120%", "150%"},
				DefaultValue = 2,
				SortPriority = -100,
			},

			-- 13
			{
				Name = "TXT_KEY_MAP_OPTION_RESOURCES",	-- add setting for resources (13)
				Values = {
					"1 -- Nearly Nothing",
					"2",
					"3",
					"4",
					"5 -- Default",
					"6",
					"7",
					"8",
					"9",
					"10 -- Almost no normal tiles left",
				},

				DefaultValue = 5,
				SortPriority = -87,
			},

			-- 14
			{
				Name = "Balanced Regionals",	-- add setting for removing OP luxes from regional pool (14)
				Values = {
					"Yes",
					"No",
				},

				DefaultValue = 1,
				SortPriority = -90,
			},
			{
				Name = "Coastal Spawns",	-- Can inland civ spawn on the coast (16)
				Values = {
					"Coastal Civs Only",
					"Random",
					"Random+ (~2 coastals)",
				},

				DefaultValue = 2,
				SortPriority = -85,
			},
			{
				Name = "Coastal Luxes",	-- Can coast spawns have non-coastal luxes (17)
				Values = {
					"Guaranteed",
					"Random",
				},

				DefaultValue = 1,
				SortPriority = -84,
			},
			{
				Name = "Inland Sea Spawns",	-- Can coastal civ spawn on inland seas (18)
				Values = {
					"Allowed",
					"Not allowed",
				},

				DefaultValue = 2,
				SortPriority = -83,
			},
			{
				Name = "Fjord Distance",	-- Distance between fjords (19)
				Values = {
					"No fjords -- Default",
					"20 tiles",
					"15 tiles",
					"12 tiles",
					"10 tiles -- Old Default",
					"8 tiles",
					"6 tiles",
				},

				DefaultValue = 1,
				SortPriority = -82,
			},
			{
				Name = "Fjord Length",	-- Length of fjords (20)
				Values = {
					"2 tiles -- Default",
					"3 tiles",
					"4 tiles",
					"5 tiles",
					"6 tiles",
				},

				DefaultValue = 1,
				SortPriority = -81,
			},
			{
				Name = "Mountain Reduction", -- (21)
				Values = {
					"0%",
					"5%",
					"10%",
					"15%",
					"20%",
					"30%",
				},
				DefaultValue = 1,
				SortPriority = -80,
			},
			{
				Name = "Independent Hill Reduction", -- (28)
				Values = {
					"0% - Old Default",
					"5%",
					"10%",
					"20%",
					"30%",
					"40%",
					"50%",
				},
				DefaultValue = 1,
				SortPriority = -80,
			},
			{
				Name = "Isolation Fix", -- (40)
				Values = {
					"5.0 Cutoff (Lower Remake Chance)",
					"7.0 Cutoff (Default)",
					"9.0 Cutoff (Higher Remake Chance)",
				},
				DefaultValue = 2,
				SortPriority = -79,
			},
		}
	};

	-- Reserve single-digit IDs to avoid the pregame option-key prefix collision.
	for index = dummyOptionCount, 1, -1 do
		table.insert(mapInfo.CustomOptions, 1, {
			Name = "Dummy-" .. index,
			Values = {""},
			DefaultValue = 1,
			SortPriority = 9999,
		})
	end

	return mapInfo
end

function DecideGridSize(Option_map_size_mod)
	local majorCivCount = GetPlayerAndTeamInfo()
	
	
	local sizeModifiersPercentage = {0.8, 1.0, 1.2, 1.5}

	local sizesByPlayerCount = {
	    [2]  = {22, 18},
	    [3]  = {30, 24},
	    [4]  = {40, 28},
	    [5]  = {42, 36},
	    [6]  = {46, 40},
	    [7]  = {50, 44},
	    [8]  = {54, 48},
	    [9]  = {58, 52},
	    [10] = {62, 54},
	    [11] = {66, 58},
	    [12] = {70, 62},
	}

	local size = sizesByPlayerCount[math.max(2, math.min(12, majorCivCount))]
	local scale = sizeModifiersPercentage[Option_map_size_mod] or sizeModifiersPercentage[2]
	local xsize = math.floor(size[1] * scale + 0.5)
	local ysize = math.floor(size[2] * scale + 0.5)

	-- We enforce xsize >= 40. If smaller, we set xsize_padding, this should be excluded from generation of land. so we get only more ocean
	local xsize_padding = math.max( 40 - xsize, 0);
	xsize = math.max(xsize, 40);

	return xsize, ysize, xsize_padding
end



function GetMapInitData(worldSize)
	local option_i = dummyOptionCount + 1
	-- Settings read from the map setup menu.
	Option_world_age = Map.GetCustomOption(tostring(option_i)) -- Hills and mountains. 1 = 3 billion years, 2 = 4 billion, 3 = 5 billion, 4 = no mountains, 5 = random.
	option_i = option_i+1
	Option_temp = Map.GetCustomOption(tostring(option_i)) -- Temperature. 1 = cool, 2 = temperate, 3 = hot, 4 = random.
	option_i = option_i+1
	Option_rain = Map.GetCustomOption(tostring(option_i)) -- Rainfall. 1 = arid, 2 = normal, 3 = wet, 4 = random.
	option_i = option_i+1
	Option_sea_level = Map.GetCustomOption(tostring(option_i)) -- Sea level. 1 = low, 2 = medium, 3 = high, 4 = random.
	option_i = option_i+1
	Option_starts = Map.GetCustomOption(tostring(option_i)) -- Start quality. 1 = legendary + strategic balance, 2 = also uranium, 3 = strategic balance, 4 = with coal, 5 = with aluminum, 6 = with both, 7 = Random menu entry.
	option_i = option_i+1
	Option_ripple_decider = Map.GetCustomOption(tostring(option_i)) -- Start spacing. 1 = close, 2 = normal, 3 = far.
	option_i = option_i+1
	Option_wonders = Map.GetCustomOption(tostring(option_i)) -- Wonder count. IDs 1–13 = 0–12 wonders, 14 = random 0–12, 15 = random 3–5, 16 = random 2–6, 17 currently falls through to 16 wonders.
	option_i = option_i+1
	Option_grass_moist = Map.GetCustomOption(tostring(option_i)) -- Grassland moisture. 1 = wet, 2 = normal, 3 = dry.
	option_i = option_i+1
	Option_river_level = Map.GetCustomOption(tostring(option_i)) -- River frequency. 1 = sparse, 2 = average, 3 = plentiful.
	option_i = option_i+1
	Option_tundra_level = Map.GetCustomOption(tostring(option_i)) -- Tundra frequency. 1 = sparse, 2 = average, 3 = plentiful.
	option_i = option_i+1
	local mapSizeModifier = Map.GetCustomOption(tostring(option_i)) -- Scale both grid dimensions. 1 = 80%, 2 = 100%, 3 = 120%, 4 = 150%.
	option_i = option_i+1
	Option_res = Map.GetCustomOption(tostring(option_i)) -- Resource abundance. Presets run from 1 = scarcest to 10 = most abundant, with 5 as the default.
	option_i = option_i+1
	Option_balanced_regionals = Map.GetCustomOption(tostring(option_i)) -- Regional luxury pool. 1 = exclude selected luxuries, 2 = allow the full pool.
	option_i = option_i+1
	Option_mixed_bias = Map.GetCustomOption(tostring(option_i)) -- Coastal starts. 1 = coastal civs only, 2 = random, 3 = balanced coastal allocation (Random+).
	option_i = option_i+1
	Option_coast_lux = Map.GetCustomOption(tostring(option_i)) -- Coastal starting luxuries. 1 = prefer a sea luxury when eligible, 2 = random.
	option_i = option_i+1
	Option_allow_inland_sea = Map.GetCustomOption(tostring(option_i)) -- Inland sea starts. 1 = eligible for coastal starts, 2 = excluded.
	option_i = option_i+1
	Option_fjord_dist = Map.GetCustomOption(tostring(option_i)) -- Fjord spacing. 1 = no fjords, 2–7 = 20, 15, 12, 10, 8, or 6 tiles.
	option_i = option_i+1
	Option_fjord_length = Map.GetCustomOption(tostring(option_i)) -- Fjord length. 1–5 = 2, 3, 4, 5, or 6 tiles.
	option_i = option_i+1
	Option_mountain_mod = Map.GetCustomOption(tostring(option_i)) -- Mountain reduction. 1–6 = 0%, 5%, 10%, 15%, 20%, or 30%.
	option_i = option_i+1
	Option_hill_mod = Map.GetCustomOption(tostring(option_i)) -- Independent hill reduction. 1–7 = 0%, 5%, 10%, 20%, 30%, 40%, or 50%.
	option_i = option_i+1
	Option_isolation_rejection = Map.GetCustomOption(tostring(option_i))+2 -- Isolation cutoff. Menu choices 1–3 become modes 3–5, corresponding to cutoffs 5, 7, and 9.
	option_i = option_i+1
	-- Fixed generation settings.
	Option_island_setting = 1 -- Legacy island count. 1 = no added islands from this pass, higher count presets use value minus 1.
	Option_bay_diffusion = 2 -- Bay shape. 1 uses a grain-3 fractal, 2 uses a grain-5 fractal.
	Option_remove_desert_lux = 2 -- Flat-desert resources. 2 enables cleanup for selected resources.
	Option_coastal_deadzone = 4 -- Coastal resource impact radius. 1–4 map to 4, 5, 6, or 7 hexes.
	Option_flexy_lux = 2 -- Luxury impact radius. 2 varies a 3-hex radius to 2–4, 3 varies it to 2–3, and 4 favors 2 over 3.
	Option_start_rework = 3 -- Start scoring. 1 = legacy placement, 2 and 3 = reworked scoring with different weights toward the region center.
	Option_cliffs = 1 -- Coastal mountains. 1 enables the cliff rules for features and city-state placement.
	Option_no_ice = 2 -- Ice placement. 1 = regular ice, 2 = ice outside shallow coast, 3 = no ice, 4 = fallout instead of ice.
	Option_coast_zone = 1 -- Inland city-state exclusion. 1 = disabled, larger values exclude inland tiles within that many hexes of coastal land.
	Option_lake_fish = 1 -- Lake fish. 1 = normal rules, 2 = allows extra lake fish and trades 1 food for 1 gold on lake fish tiles.
	Option_lux_variety = 2 -- Small-map luxury mix. 1 enables the alternate mix below 6,700 plots, 2 uses the regular mix.
	Option_double_secondary = 1 -- Number of copies of the secondary luxury requested around a start. 1 = one copy.
	Option_errors = 2 -- Generation notifications. 1 = silent, 2 = report success or failure, 3 = also trigger a test error.
	Option_more_coal = 1 -- Coal deposit size. 1 = base quantity, each additional point adds one coal per deposit.
	Option_min_distance = 5 -- Spawn validation spacing. Values other than 1 set the minimum to 5 plus this value.
	Option_prox_cs = 2 -- City-state proximity validation. 1 bypasses the extra city-state proximity check, 2 runs it.
	Option_tectonic_mounts = 2 -- Land generation mode. 1 = legacy handling, 2 = tectonic mountains and pinch processing.
	Option_smart_lux = 2 -- Regional luxury placement. 1 = tiered lists, 2 = flow-based placement.
	Option_reroll_count = 4 -- Map attempt cap. 1–5 = 15, 50, 100, 300, or 99,999 attempts.
	Option_cs_placement = 2 -- City-state placement mode. 2 enables city-state placement during start balancing.
	Option_spawn_validation = 2 -- Spawn validation. 2 runs the additional validation checks.
	Option_meteors = 1 -- Meteor count. 1 = off, 2–5 = 1, 3, 5, or 7 meteors.
	Option_boost_cs = 1 -- City-state start bonuses. 1 = off, 2 = boost eligible city-state starts.
	Option_disable_shallows = 1 -- Shallow-water mode. 1 applies the Lekmod shallows pass, 2 skips it.
	Option_true_sea_level = 3 -- Fine-tune water coverage. 4 is neutral, each step changes the water target by one percentage point.
	Option_pole_random = 1 -- Climate latitude. 1 = normal north–south latitude, 2 = randomized pole axis.
	Option_island_depth_start = 5 -- Lower island depth threshold offset. Uses value minus 1.
	Option_island_depth_end = 3 -- Upper island depth threshold offset. Computed as 2 × (value − 1) + 10.
	Option_island_shallow_offset = 9 -- Island shallows threshold offset. Uses value minus 1.
	Option_island_baseline_rate = 9 -- Base island rate. Each step above 1 increases the rate by 20 percentage points.
	Option_island_condensation_rate = 6 -- Island seed candidate rate. Each step above 1 increases the rate by 10 percentage points.
	Option_island_max_size = 9 -- Maximum island cluster size. Uses twice this value plus 6 tiles.
	Option_fill_fjords = 1 -- Tectonic fjord filling. 1 = off, 2 = fill eligible cuts with tectonic land.

	
	Option_xsize, Option_ysize, Option_xsize_padding = DecideGridSize(mapSizeModifier);

	
	local world = GameInfo.Worlds[worldSize];
	if (world ~= nil) then
		return {
			Width = Option_xsize,
			Height = Option_ysize,
			WrapX = true,
		}; 
	end

end
