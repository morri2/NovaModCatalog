-- nested function to allow in-game error reporting

function GenMap()

	local accept_map = false
	local attempts = 0

	-- local iW, iH = Map.GetGridSize();
	local attempt_cap = 15
	-- local Option_tectonic_mounts = Map.GetCustomOption(45)
	-- local Option_reroll_count = Map.GetCustomOption(47)

	if Option_reroll_count == 2 then
		attempt_cap = 50
	elseif Option_reroll_count == 3 then
		attempt_cap = 100
	elseif Option_reroll_count == 4 then
		attempt_cap = 300
	elseif Option_reroll_count == 5 then
		attempt_cap = 99999
	end

	local time = os.clock()
	local elapsed_time = 0

	while accept_map == false and attempts < attempt_cap do
		attempts = attempts + 1
		print("Generating Map");
		-- This is the core map generation function.
		-- Every step in this process carries dependencies upon earlier steps.
		-- There isn't any way to change the order of operations without breaking dependencies,
		-- although it would be possible to repair and reorganize certain dependencies with enough work.
		
		-- Plot types are the core layer of the map, determining land or sea, determining flatland, hills or mountains.


		--reset globals across other function
		-- AssignStartingPlots = {};
		-- FeatureGenerator = {};
		-- TerrainGenerator = {};
		nextRiverID = 0;
		_rivers = {};

		--wipe map

		coast_cache = {};
		
		has_cached_coast = false;

		cs_starts = {}


		for y = 0, iH - 1 do
			for x = 0, iW - 1 do
				local plot = Map.GetPlot(x, y);
				plot:SetFeatureType(FeatureTypes.NO_FEATURE);
				plot:SetResourceType(-1, -1);
				plot:SetImprovementType(-1);
				plot:SetNWOfRiver(false);
				plot:SetNEOfRiver(false);
				plot:SetWOfRiver(false);
			end
		end


		
		-- FractalWorld = {};


		GeneratePlotTypes();


		-- print("GOT HERE 1")
		
		-- Terrain covers climate: grassland, plains, desert, tundra, snow.
		-- dump_map();
		GenerateTerrain();
		

		
		-- print("GOT HERE 2")
		
		
		-- Each body of water, area of mountains, or area of hills+flatlands is independently grouped and tagged.
		Map.RecalculateAreas();


		
		-- print("GOT HERE 3")

		
		-- River generation is affected by plot types, originating from highlands and preferring to traverse lowlands.
		AddRivers();

		

		-- print("GOT HERE 4")
		
		-- Lakes would interfere with rivers, causing them to stop and not reach the ocean, if placed any sooner.
		
		
		AddLakes();

		

		-- print("GOT HERE 5")
		
		-- Features depend on plot types, terrain types, rivers and lakes to help determine their placement.
		-- dump_map();
		
		AddFeatures();
		

		-- print("GOT HERE 6")

		-- Feature Ice is impassable and therefore requires another area recalculation.
		Map.RecalculateAreas();


		-- print("GOT HERE 7")

		-- Assign Starting Plots, Place Natural Wonders, and Distribute Resources.
		-- This system was designed and programmed for Civ5 by Bob Thomas.
		-- Starting plots are wholly dependent on all the previous elements being in place.
		-- Natural Wonders are dependent on civ starts being in place, to keep them far enough away.
		-- Resources are dependent on start locations, Natural Wonders, as well as plots, terrain, rivers, lakes and features.
		--
		-- This system relies on Area-based data and cannot tolerate an AreaID recalculation during its operations.
		-- Due to plot changes from Natural Wonders and possibly other source, another recalculation is done as the final action of the system.
		accept_map = StartPlotSystem();

		-- if accept_map then
		-- 	print("MAP SUCCESS: 1")
		-- else
		-- 	print("MAP SUCCESS: 0")
		-- end

		-- accept_map = false



		-- if accept_map == false and attempts < attempt_cap then
		-- 	for cs_number = 1, iNumCityStates do
		-- 		local city_state_ID = cs_number + GameDefines.MAX_MAJOR_CIVS - 1
		-- 		local cityState = Players[city_state_ID];
		-- 		-- print("CS NAME:")
		-- 		-- print(cityState:GetName())
		-- 		if cityState ~= nil then
		-- 			cityState:SetStartingPlot(Map.GetPlot(cs_number-1,0));
		-- 		end
		-- 	end
		-- end
	end


	

	-- dump_map(smooth_impassable_cache)
	-- dump_map(BETA_TECTONIC_LANDS)
	local elapsed_time = os.clock()-time

	-- janky way to deal with unfit cs - make a mountain at plot 00

	-- for cs_number = 1, iNumCityStates do
	-- 	Map.GetPlot(cs_number-1,0):SetPlotType(PlotTypes.PLOT_MOUNTAIN);
	-- end
	for city_state_ID, cs_start_plot in pairs(cs_starts) do
		local cityState = Players[city_state_ID];
		cityState:SetStartingPlot(cs_start_plot)
	end

	--for good measure
	Map.RecalculateAreas();


	-- local Option_lake_fish = Map.GetCustomOption(37)
	-- local beta_buff_luxes = Map.GetCustomOption(45)
	-- local Option_meteors = Map.GetCustomOption(26);
	
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			
			local plot = Map.GetPlot(x, y)
			local res_ID = plot:GetResourceType(-1)
			local featureType = plot:GetFeatureType()
			local terrainType = plot:GetTerrainType()
			local plotType = plot:GetPlotType()
			-- local resourceType = plot:GetResourceType();
			
			-- Mined/Quarried Resources
			if Option_lake_fish == 2 then
				if plot:IsLake() and res_ID == GameInfo.Resources.RESOURCE_FISH.ID then
					Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_FOOD, -1)
					Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_GOLD, 1)
				end
			end

			-- if beta_buff_luxes == 2 then
			-- 	if res_ID == GameInfo.Resources.RESOURCE_TRUFFLES.ID or res_ID == GameInfo.Resources.RESOURCE_INCENSE.ID then
			-- 		Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_GOLD, 1)
			-- 	end
			-- end

			-- if Option_meteors == 2 then
			-- 	if res_ID == GameInfo.Resources.RESOURCE_GEMS.ID and terrainType == TerrainTypes.TERRAIN_TUNDRA and plotType == PlotTypes.PLOT_HILLS then
			-- 		Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_GOLD, -1)
			-- 		Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_SCIENCE, 2)
			-- 	end
			-- end	
		end
	end


	if accept_map then
		for id, player in pairs(Players) do
			player:AddNotification(NotificationTypes.NOTIFICATION_TRADE_ROUTE, "The map was made " .. tostring(attempts) .. " times across " .. string.format("%.3f", elapsed_time) .. " seconds. (" .. string.format("%.4f", elapsed_time/attempts) .. " Seconds/Map)", "Remakes")
		end
	else
		for id, player in pairs(Players) do
			player:AddNotification(NotificationTypes.NOTIFICATION_TRADE_ROUTE_BROKEN, "The map was made the Maximum (" .. attempt_cap .. ") number of times - using the last map made.", "Remakes Failed")
		end
	end

	-- Goodies depend on not colliding with resources or Natural Wonders, or being placed too near to start plots.
	AddGoodies();

	-- Continental artwork selection must wait until Areas are finalized, so it gets handled last.
	DetermineContinents();

	-- local Option_errors = Map.GetCustomOption(41)
	if Option_errors == 3 then
		local bad_var = {}
		if bad_var > 5 then
			print("THIS SHOULD NEVER WORK")
		end
	end
	-- dump_map();
end

function GenerateMap()

	beta_using_lekmod = false
	if GameInfo.Resources.RESOURCE_CORAL ~= nil then
		beta_using_lekmod = true
	end

	beta_using_nova = false

	if GameInfo.Resources.RESOURCE_BEER ~= nil then
		beta_using_nova = true
	end


	-- local option_count = 54


	
	iW, iH = Map.GetGridSize();


	if Option_pole_random == 2 then
		beta_lat_transform = {}
		-- beta_test_lat = {}
		--test polls:
		local pX, pY, pZ = 0.0, 0.0, 0.0
		for dumby = 0, 10000 do
			pX = pX + Map.Rand(2.0, "Gaussian")
			pY = pY + Map.Rand(2.0, "Gaussian")
			pZ = pZ + Map.Rand(2.0, "Gaussian")
		end
		
		pX, pY, pZ = pX - 5000, pY - 5000, pZ - 5000

		local vl = math.sqrt((pX^2)+(pY^2)+(pZ^2))
		pX, pY, pZ = pX/vl, pY/vl, pZ/vl

		for x = 0, iW - 1 do
			for y = 0, iH - 1 do 
				-- local i = y * self.iWidth + x;
				local i = xy_to_i(x, y, iW, iH)

				--ranges from -1 to 1 when buffer factor = 1.0
				local scale_factor = 1.333
				local old_lat = ((iH - 1) / 2 - y) / ((iH - 1) / 2)
				-- beta_test_lat[i] = old_lat
				local lat = scale_factor*old_lat;
				local long = ((iW - 1) / 2 - x) / ((iW - 1) / 2);

				local lat_new = new_lat(lat, long, pX, pY, pZ)

				--forward:
				-- x = R(lambda - lambda0)
				-- y = Rln(tan(1/4*pi+1/2*rho))

				beta_lat_transform[i] = math.abs(lat_new)

			end
		end
	end

	-- dump_map(beta_lat_transform)

	-- -- make these globals for performance
	-- Option_flexy_lux = Map.GetCustomOption(25); -- trying this outside for performance
	-- Option_no_ice = Map.GetCustomOption(29);
	-- Option_bay_diffusion =  Map.GetCustomOption(22);
	-- ripple_decider = Map.GetCustomOption(6);
	-- Option_cliffs = Map.GetCustomOption(27);
	-- Option_coast_zone = Map.GetCustomOption(36);
	-- Option_coastal_deadzone = Map.GetCustomOption(24);
	-- Option_more_coal = Map.GetCustomOption(42);
	-- Option_cs_placement = Map.GetCustomOption(48);

	-- Option_tectonic_mounts = Map.GetCustomOption(45);
	-- Option_spawn_validation = Map.GetCustomOption(49);

	-- Option_lake_fish = Map.GetCustomOption(37)

	-- Option_disable_shallows = Map.GetCustomOption(52);


	ripple_decider = Option_ripple_decider




	

	wrapX = Map:IsWrapX();
	wrapY = Map:IsWrapY();

	adj_is_cache = {}

	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = xy_to_i(x, y, iW, iH);
			local adj_is = GetAdjacent(x, y);
			adj_is_cache[i] = adj_is;
		end
	end

	-- local Option_errors = Map.GetCustomOption(41)
	-- test a gen loop
	 local status, err = xpcall(GenMap, debug.traceback)
	 if status == false then
		print(err)
		if Option_errors ~= 1 then
			for id, player in pairs(Players) do
				player:AddNotification(NotificationTypes.NOTIFICATION_SPY_WAS_KILLED, err, "Error Report - Please Screenshot and Send to the Devs.")
			end
		end
	else
		if Option_errors ~= 1 then
			for id, player in pairs(Players) do
				player:AddNotification(NotificationTypes.NOTIFICATION_SPY_RIG_ELECTION_SUCCESS, "The map completed generation. You are good to play. Thank you for playing Lekmap!", "The Map Script Completed Successfully")
			end
		end
	end
end

