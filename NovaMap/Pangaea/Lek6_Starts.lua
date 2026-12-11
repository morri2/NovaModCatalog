function StartPlotSystem()



	local RegionalMethod = 1;

	-- Get Resources setting input by user.
	local AllowInlandSea = Option_allow_inland_sea
	local res = Option_res
	local starts = Option_starts
	--if starts == 7 then
		--starts = 1 + Map.Rand(8, "Random Resources Option - Lua");
	--end

	-- Handle coastal spawns and start bias
	MixedBias = false;
	if Option_mixed_bias == 1 then
		OnlyCoastal = true;
		BalancedCoastal = false;
	end	
	if Option_mixed_bias == 2 then
		BalancedCoastal = false;
		OnlyCoastal = false;
	end
	
	if Option_mixed_bias == 3 then
		OnlyCoastal = true;
		BalancedCoastal = true;
	end
	
	if Option_coast_lux == 1 then
	CoastLux = true
	end

	if Option_coast_lux == 2 then
	CoastLux = false
	end

	if Option_tectonic_mounts == 2 then
		ZonePinches()
		Map.RecalculateAreas()
	end

	print("Creating start plot database.");
	local start_plot_database = AssignStartingPlots.Create()

	     start_plot_database._lek_prioritize_center = true
	     -- _lek_stronger_bias 
	     start_plot_database.centerBias = 20
	     start_plot_database.middleBias = 50
	     -- 
	     start_plot_database._lek_collide_coastals = true
		-- Interacts with CoastLux, makes that option undefined -- however true/false just marks guarantee/random
		-- CoastLux = false
		start_plot_database._lek_coastal_refish = false
	
	if Option_tectonic_mounts == 2 then
		ZoneSets(start_plot_database)
	end

	print("Dividing the map in to Regions.");
	-- Regional Division Method 1: Biggest Landmass
	local args = {
		method = RegionalMethod,
		start_locations = starts,
		resources = res,
		AllowInlandSea = AllowInlandSea,
		CoastLux = CoastLux,
		NoCoastInland = OnlyCoastal,
		BalancedCoastal = BalancedCoastal,
		MixedBias = MixedBias;
		};

	start_plot_database:GenerateRegions(args)




	print("Choosing start locations for civilizations.");
	
	-- takes some time
	start_plot_database:ChooseLocations()
	
	print("Normalizing start locations and assigning them to Players.");
	start_plot_database:BalanceAndAssign(args)

	print("Placing Natural Wonders.");
	local wonders = Option_wonders
	if wonders == 14 then
		wonders = Map.Rand(13, "Number of Wonders To Spawn - Lua");
	elseif wonders == 15 then
		wonders = Map.Rand(3, "") + 3
	elseif wonders == 16 then
		wonders = Map.Rand(5, "") + 2
	else
		wonders = wonders - 1;
	end

	print("########## Wonders ##########");
	print("Natural Wonders To Place: ", wonders);

	local wonderargs = {
		wonderamt = wonders,
	};
	start_plot_database:PlaceNaturalWonders(wonderargs);

	-- local Option_meteors = Map.GetCustomOption(50);
	if Option_meteors == 2 then
		ThrowMeteors(start_plot_database, 1);
	elseif Option_meteors == 3 then
		ThrowMeteors(start_plot_database, 3);
	elseif Option_meteors == 4 then
		ThrowMeteors(start_plot_database, 5);
	elseif Option_meteors == 5 then
		ThrowMeteors(start_plot_database, 7);
	end

	print("Placing Resources and City States.");
	local accept_map = start_plot_database:PlaceResourcesAndCityStates();

	return accept_map
	

end


function PlaceImpactAndRipples2(x, y, betaDistanceData, regionNumber)
	-- local iW, iH = Map.GetGridSize();
	local wrapX = Map:IsWrapX();
	local wrapY = Map:IsWrapY();
	local impact_value = 99;

	-- local ripple_decider = Map.GetCustomOption(6);
	local ripple_values = {97, 95, 92, 88, 83, 77, 70, 62, 51, 41, 30, 18};	
	if ripple_decider == 1 then
		local ripple_values = {97, 95, 92, 89, 69, 57, 24, 15};
	end
	if ripple_decider == 2 then	
		local ripple_values = {97, 95, 92, 88, 83, 77, 70, 62, 51, 41, 30, 18};
	end
	if ripple_decider == 3 then	
		local ripple_values = {99, 98, 97, 89, 88, 83, 77, 70, 62, 51, 41, 30, 18, 12};
	end
	
	--local ripple_values = {99, 99, 99, 99, 99, 99};

	local odd = {{1, 1}, {1, 0}, {1, -1}, {0, -1}, {-1, 0}, {0, 1}};
	local even = {{0, 1}, {1, 0}, {0, -1}, {-1, -1}, {-1, 0}, {-1, 1}};
	local nextX, nextY, plot_adjustments;
	local plot = Map.GetPlot(x, y);

	local impactPlotIndex = y * iW + x + 1;

	-- self.playerCoastalCollisionData[impactPlotIndex] = true
	-- Place Ripples
	for ripple_radius, ripple_value in ipairs(ripple_values) do
		-- Moving clockwise around the ring, the first direction to travel will be Northeast.
		-- This matches the direction-based data in the odd and even tables. Each
		-- subsequent change in direction will correctly match with these tables, too.
		--
		-- Locate the plot within this ripple ring that is due West of the Impact Plot.
		local currentX = x - ripple_radius;
		local currentY = y;
		-- Now loop through the six directions, moving ripple_radius number of times
		-- per direction. At each plot in the ring, add the ripple_value for that ring 
		-- to the plot's entry in the distance data table.
		for direction_index = 1, 6 do
			for plot_to_handle = 1, ripple_radius do
				-- Must account for hex factor.
			 	if currentY / 2 > math.floor(currentY / 2) then -- Current Y is odd. Use odd table.
					plot_adjustments = odd[direction_index];
				else -- Current Y is even. Use plot adjustments from even table.
					plot_adjustments = even[direction_index];
				end
				-- Identify the next plot in the ring.
				nextX = currentX + plot_adjustments[1];
				nextY = currentY + plot_adjustments[2];
				-- Make sure the plot exists
				if wrapX == false and (nextX < 0 or nextX >= iW) then -- X is out of bounds.
					-- Do not add ripple data to this plot.
				elseif wrapY == false and (nextY < 0 or nextY >= iH) then -- Y is out of bounds.
					-- Do not add ripple data to this plot.
				else -- Plot is in bounds, process it.
					-- Handle any world wrap.
					local realX = nextX;
					local realY = nextY;
					if wrapX then
						realX = realX % iW;
					end
					if wrapY then
						realY = realY % iH;
					end
					-- Record ripple data for this plot.
					local ringPlotIndex = realY * iW + realX + 1;

					for region, distanceData in pairs(betaDistanceData) do
						if region ~= regionNumber then
							if distanceData[ringPlotIndex] > 0 then -- This plot is already in range of at least one other civ!
								-- First choose the greater of the two, existing value or current ripple.
								local stronger_value = math.max(distanceData[ringPlotIndex], ripple_value);
								-- Now increase it by 1.2x to reflect that multiple civs are in range of this plot.
								local overlap_value = math.min(97, math.floor(stronger_value * 1.4));
								distanceData[ringPlotIndex] = overlap_value;
							else
								distanceData[ringPlotIndex] = ripple_value;
							end
						end
					end
				end
				currentX, currentY = nextX, nextY;
			end
		end
	end
end

-- a way of applying ripples to an arbitrary graph

function AssignStartingPlots:PlaceImpactAndRipples(x, y)
	-- This function operates upon the "impact and ripple" data overlays. This
	-- is the core version, which operates on start points. Resources and city 
	-- states have their own data layers, using this same design principle.
	-- Execution of this function handles a single start point (x, y).
	--[[ The purpose of the overlay is to strongly discourage placement of new
	     start points near already-placed start points. Each start placed makes
	     an "impact" on the map, and this impact "ripples" outward in rings, each
	     ring weaker in bias than the previous ring. ... Civ4 attempted to adjust
	     the minimum distance between civs according to a formula that factored
	     map size and number of civs in the game, but the formula was chock full 
	     of faulty assumptions, resulting in an accurate calibration rate of less
	     than ten percent. The failure of this approach is the primary reason 
	     that an all-new positioner was written for Civ5. ... Rather than repeat
	     the mistakes of the old system, in part or in whole, I have opted to go 
	     with a flat 9-tile impact crater for all map sizes and number of civs.
	     The new system will place civs at least 9 tiles away from other civs
	     whenever and wherever a reasonable candidate plot exists at this range. 
	     If a start must be found within that range, it will attempt to balance
	     quality of the location against proximity to another civ, with the bias
	     becoming very heavy inside 7 plots, and all but prohibitive inside 5.
	     The only starts that should see any Civs crowding together are those 
	     with impossible conditions such as cramming more than a dozen civs on 
	     to Tiny or Duel sized maps. ... The Impact and Ripple is aimed mostly
	     at assisting with Rectangular Method regional division on islands maps,
	     as the primary method of spacing civs is the Center Bias factor. The 
	     Impact and Ripple is a second layer of protection, for those rare cases
	     when regional shapes are severely distorted, with little to no land in
	     the region center, and the start having to be placed near the edge, and
	     for cases of extremely thin regional dimension.   ]]--
	-- To establish a bias of 9, we Impact the overlay and Ripple outward 8 times.
	-- Value of 0 in a plot means no influence from existing Impacts in that plot.
	-- Value of 99 means an Impact occurred in that plot and it IS a start point.
	-- Values > 0 and < 99 are "ripples", meaning that plot is near a start point.
	-- local iW, iH = Map.GetGridSize();
	local wrapX = Map:IsWrapX();
	local wrapY = Map:IsWrapY();
	local impact_value = 99;

	-- local ripple_decider = Map.GetCustomOption(6);
	local ripple_values = {97, 95, 92, 88, 83, 77, 70, 62, 51, 41, 30, 18};	
	if ripple_decider == 1 then
		local ripple_values = {97, 95, 92, 89, 69, 57, 24, 15};
	end
	if ripple_decider == 2 then	
		local ripple_values = {97, 95, 92, 88, 83, 77, 70, 62, 51, 41, 30, 18};
	end
	if ripple_decider == 3 then	
		local ripple_values = {99, 98, 97, 89, 88, 83, 77, 70, 62, 51, 41, 30, 18, 12};
	end
	
	--local ripple_values = {99, 99, 99, 99, 99, 99};

	local odd = self.firstRingYIsOdd;
	local even = self.firstRingYIsEven;
	local nextX, nextY, plot_adjustments;
	local plot = Map.GetPlot(x, y);

	-- Start points need to impact the resource layers, so let's handle that first.
	self:PlaceResourceImpact(x, y, 1, 0) -- Strategic layer, at impact site only.
	self:PlaceResourceImpact(x, y, 2, 3) -- Luxury layer, set all plots within this civ start as off limits.
	self:PlaceResourceImpact(x, y, 3, 3) -- Bonus layer
	self:PlaceResourceImpact(x, y, 4, 3) -- Fish layer
	if plot:IsCoastalLand(50) then
		if self._lek_collide_coastals then
			self:PlaceResourceImpactCoastalMod(x, y, 5, 3, 4) -- MOD: SAPHT 10 range city state coastal
		else
			self:PlaceResourceImpact(x, y, 5, 5) -- Add CS layer with radius of 6 tiles
		end
	else
		self:PlaceResourceImpact(x, y, 5, 5) -- Add CS layer with radius of 6 tiles
	end

	self:PlaceResourceImpact(x, y, 6, 4) -- Natural Wonders layer, set a minimum distance of 5 plots (4 ripples) away.
	-- Now the main data layer, for start points themselves, and the City State data layer.
	-- Place Impact!
	local impactPlotIndex = y * iW + x + 1;
	self.distanceData[impactPlotIndex] = impact_value;
	self.playerCollisionData[impactPlotIndex] = true;
	self.cityStateData[impactPlotIndex] = 1;

	-- self.playerCoastalCollisionData[impactPlotIndex] = true
	-- Place Ripples
	for ripple_radius, ripple_value in ipairs(ripple_values) do
		-- Moving clockwise around the ring, the first direction to travel will be Northeast.
		-- This matches the direction-based data in the odd and even tables. Each
		-- subsequent change in direction will correctly match with these tables, too.
		--
		-- Locate the plot within this ripple ring that is due West of the Impact Plot.
		local currentX = x - ripple_radius;
		local currentY = y;
		-- Now loop through the six directions, moving ripple_radius number of times
		-- per direction. At each plot in the ring, add the ripple_value for that ring 
		-- to the plot's entry in the distance data table.
		for direction_index = 1, 6 do
			for plot_to_handle = 1, ripple_radius do
				-- Must account for hex factor.
			 	if currentY / 2 > math.floor(currentY / 2) then -- Current Y is odd. Use odd table.
					plot_adjustments = odd[direction_index];
				else -- Current Y is even. Use plot adjustments from even table.
					plot_adjustments = even[direction_index];
				end
				-- Identify the next plot in the ring.
				nextX = currentX + plot_adjustments[1];
				nextY = currentY + plot_adjustments[2];
				-- Make sure the plot exists
				if wrapX == false and (nextX < 0 or nextX >= iW) then -- X is out of bounds.
					-- Do not add ripple data to this plot.
				elseif wrapY == false and (nextY < 0 or nextY >= iH) then -- Y is out of bounds.
					-- Do not add ripple data to this plot.
				else -- Plot is in bounds, process it.
					-- Handle any world wrap.
					local realX = nextX;
					local realY = nextY;
					if wrapX then
						realX = realX % iW;
					end
					if wrapY then
						realY = realY % iH;
					end
					-- Record ripple data for this plot.
					local ringPlotIndex = realY * iW + realX + 1;
					if self.distanceData[ringPlotIndex] > 0 then -- This plot is already in range of at least one other civ!
						-- First choose the greater of the two, existing value or current ripple.
						local stronger_value = math.max(self.distanceData[ringPlotIndex], ripple_value);
						-- Now increase it by 1.2x to reflect that multiple civs are in range of this plot.
						local overlap_value = math.min(97, math.floor(stronger_value * 1.4));
						self.distanceData[ringPlotIndex] = overlap_value;
					else
						self.distanceData[ringPlotIndex] = ripple_value;
					end
					-- Now impact the City State layer if appropriate.
					if ripple_radius <= 6 then
						self.cityStateData[ringPlotIndex] = 1;
					end
				end
				currentX, currentY = nextX, nextY;
			end
		end
	end
end

-- completely reworked spawn calculation to use a formulaic system

function AssignStartingPlots:ChooseLocations(args)

	-- local iW, iH = Map.GetGridSize();

	-- local Option_start_rework = Map.GetCustomOption(26);
	-- local Option_tectonic_mounts = Map.GetCustomOption(45);

	local master_center_x = 0
	local master_center_y = 0

	local biggest_area = Map.FindBiggestArea(false);
	local iBiggestAreaID = biggest_area:GetID();
	

	-- get median of the master volume

	if Option_tectonic_mounts == 2 then

		local real_tiles = 0

		local region_xs = {}
		local region_ys = {}
		

		for region_y = 0, iH - 1 do -- When handling global plot indices, process Y first.
			for region_x = 0, iW - 1 do
				local x = (region_x) % iW; -- Actual coords, adjusted for world wrap, if any.
				local y = (region_y) % iH; --
				local i = y * iW + x + 1;
				local plot = Map.GetPlot(x, y);
				local plotType = plot:GetPlotType();
				-- region_assignments[i] = assignIndex
				if (plotType == PlotTypes.PLOT_LAND or plotType == PlotTypes.PLOT_HILLS) then -- (plot:GetArea() == iBiggestAreaID)
					real_tiles = real_tiles+1
					-- region_assignments[i] = assignIndex+10
					table.insert(region_xs, region_x)
					table.insert(region_ys, region_y)
				end
			end
		end
		
		table.sort(region_xs)
		table.sort(region_ys)


		local Xc = region_xs[math.ceil(real_tiles/2)]
		local Yc = region_ys[math.ceil(real_tiles/2)]

		-- local mass_center_x = Xsum/math.max(1, real_tiles)+iWestX
		-- local mass_center_y = Ysum/math.max(1, real_tiles)+iSouthY

		-- print("MASTER X Center " .. Xc)

		local mass_center_x = Xc
		local mass_center_y = Yc
		
		-- local bullseyeX = iWestX + (iWidth / 2);
		local bullseyeX = mass_center_x
		-- local bullseyeY = iSouthY + (iHeight / 2);
		local bullseyeY = mass_center_y
		if bullseyeY / 2 ~= math.floor(bullseyeY / 2) then -- Y coord is odd, add .5 to X coord for hex-shift.
			bullseyeX = bullseyeX + 0.5;
		end

		master_center_x = bullseyeX
		master_center_y = bullseyeY

		-- print(master_center_x)
		-- print(master_center_y)
		
	end


	if Option_start_rework == 1 then

		print("Map Generation - Choosing Start Locations for Civilizations");
		local args = args or {};
		local mustBeCoast = args.mustBeCoast or false; -- if true, will force all starts on salt water coast if possible
		
		-- Defaults for evaluating potential start plots are assigned in .Create but args
		-- passed in here can override. If args value for a field is nil (no arg) then
		-- these assignments will keep the default values in place.
		self.centerBias = args.centerBias or self.centerBias; -- % of radius from region center to examine first
		self.middleBias = args.middleBias or self.middleBias; -- % of radius from region center to check second
		print(string.format("DEV/SAPHT Center bias %d, %d", self.centerBias, self.middleBias))
		self.minFoodInner = args.minFoodInner or self.minFoodInner;
		self.minProdInner = args.minProdInner or self.minProdInner;
		self.minGoodInner = args.minGoodInner or self.minGoodInner;
		self.minFoodMiddle = args.minFoodMiddle or self.minFoodMiddle;
		self.minProdMiddle = args.minProdMiddle or self.minProdMiddle;
		self.minGoodMiddle = args.minGoodMiddle or self.minGoodMiddle;
		self.minFoodOuter = args.minFoodOuter or self.minFoodOuter;
		self.minProdOuter = args.minProdOuter or self.minProdOuter;
		self.minGoodOuter = args.minGoodOuter or self.minGoodOuter;
		self.maxJunk = args.maxJunk or self.maxJunk;

		-- Measure terrain/plot/feature in regions.
		self:MeasureTerrainInRegions()
		
		-- Determine region type.
		self:DetermineRegionTypes()

		-- Set up list of regions (to be processed in this order).
		--
		-- First, make a list of all average fertility values...
		local regionAssignList = {};
		local averageFertilityListUnsorted = {};
		local averageFertilityListSorted = {}; -- Have to make this a separate table, not merely a pointer to the first table.
		for i, region_data in ipairs(self.regionData) do
			local thisRegionAvgFert = region_data[8];
			table.insert(averageFertilityListUnsorted, {i, thisRegionAvgFert});
			table.insert(averageFertilityListSorted, thisRegionAvgFert);
		end
		-- Now sort the copy low to high.
		table.sort(averageFertilityListSorted);
		-- Finally, match each sorted fertilty value to the matching unsorted region number and record in sequence.
		local iNumRegions = table.maxn(averageFertilityListSorted);
		for region_order = 1, iNumRegions do
			for loop, data_pair in ipairs(averageFertilityListUnsorted) do
				local unsorted_fert = data_pair[2];
				if averageFertilityListSorted[region_order] == unsorted_fert then
					local unsorted_reg_num = data_pair[1];
					table.insert(regionAssignList, unsorted_reg_num);
					-- HAVE TO remove the entry from the table in rare case of ties on fert 
					-- value. Or it will just match this value for a second time, then crash 
					-- when the region it was tied with ends up with nil data.
					table.remove(averageFertilityListUnsorted, loop);
					break
				end
			end
		end

		-- main loop
		-- lets check how many coastal civs are in the game and force that many regions to be coastal
		
		print("<<<<<<<<<<<<<<<<<< START OF REGION MANIPLUATION >>>>>>>>>>>>>>>>>>>>>");
		
		local iNumCoastNeeded = 0;
		local iNumRiverCivs, iNumPriorityCivs = 0, 0;
		local priority_lists = {};
		local res_reg = table.fill(false, self.iNumCivs);
		local reg_still_active = {};
		
		for loop = 1, self.iNumCivs do
			table.insert(reg_still_active, loop);
		end
		
		for loop = 1, self.iNumCivs do
			local playerNum = self.player_ID_list[loop]; -- MP games can have gaps between player numbers, so we cannot assume a sequential set of IDs.
			local player = Players[playerNum];
			local civType = GameInfo.Civilizations[player:GetCivilizationType()].Type;
			print("Player", playerNum, "of Civ Type", civType);
			local bNeedsCoastalStart = CivNeedsCoastalStart(civType);
			-- Roll for coastal start for weak bias civs
			if self.MixedBias and Map.Rand(100, "") >= 60 and CivNeedsPlaceFirstCoastalStart(civType) then
				bNeedsCoastalStart = false;
			end
			if bNeedsCoastalStart == true then
				print("- - - - - - - needs Coastal Start!"); print("-");
				iNumCoastNeeded = iNumCoastNeeded + 1;
			else
				local bNeedsRiverStart = CivNeedsRiverStart(civType)
				if bNeedsRiverStart == true then
					print("- - - - - - - needs River Start!"); print("-");
					iNumRiverCivs = iNumRiverCivs + 1;
				else
					local iNumRegionPriority = GetNumStartRegionPriorityForCiv(civType)
					if iNumRegionPriority > 0 then
						print("- - - - - - - needs Region Priority!"); print("-");
						local table_of_this_civs_priority_needs = GetStartRegionPriorityListForCiv_GetIDs(civType)
						iNumPriorityCivs = iNumPriorityCivs + 1;
						priority_lists[playerNum] = table_of_this_civs_priority_needs;
					end
				end
			end
		end
		
		for regcount = 1, iNumRegions do
			print("Region #", regcount, " Is type: ", self.regionTypes[regcount]);
		end
		
		print("-"); print("-"); print("--- REGION PRIORITY READOUT ---"); print("-");
		local iNumSinglePriority, iNumMultiPriority, iNumNeedFallbackPriority, iNumReserved = 0, 0, 0, 0;
		local single_priority, multi_priority, fallback_priority = {}, {}, {};
		local single_sorted, multi_sorted = {}, {};
		-- Separate priority civs in to two categories: single priority, multiple priority.
		for playerNum, priority_needs in pairs(priority_lists) do
			local len = table.maxn(priority_needs)
			if len == 1 then
				print("Player#", playerNum, "has a single Region Priority of type", priority_needs[1]);
				
				local found_reg = false;
				
				--loop thru all the regions and see if we can find a match
				for regcount = 1, iNumRegions do
					if self.regionTypes[regcount] == priority_needs[1] and found_reg == false then	
						-- this region matches this civ
						
						if res_reg[regcount] == false then
							print("Region match found for player #", playerNum, " Region #:", regcount);
							print("--");
							res_reg[regcount] = true;
							iNumReserved = iNumReserved + 1;
							found_reg = true;
							table.remove(reg_still_active, regcount);
						end
					end
				end
				
				-- if found_reg is still false at this point there are no regions left for this civs type, find the next best
				if found_reg == false then
					local iPriorityType = priority_needs[1];
					local choose_this_region = self:FindFallbackForUnmatchedRegionPriority(iPriorityType, reg_still_active)
					print("Fallback region found for player #", playerNum, " Region #:", choose_this_region);
					res_reg[choose_this_region] = true;
					iNumReserved = iNumReserved + 1;
					table.remove(reg_still_active, choose_this_region);
				end
			else
				print("Player#", playerNum, "has multiple Region Priority, this many types:", len);
				--local priority_data = {playerNum, len};
				--table.insert(multi_priority, priority_data)
				--iNumMultiPriority = iNumMultiPriority + 1;
			end
		end
		-- add extra coastals if balanced coast setting was chosen
		if self.BalancedCoastal then
			iRoll = Map.Rand(100, "Roll for extra coast");
			local iNumCoastStart = iNumCoastNeeded;
			if iNumRegions == 6 then
				if iNumCoastStart == 0 then
					iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 20 and 1 or 0) + (iRoll >= 45 and 1 or 0) + (iRoll >= 95 and 1 or 0);
				end
				if iNumCoastStart == 1 then
					iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 15 and 1 or 0) + (iRoll >= 90 and 1 or 0)
				end
				if iNumCoastStart == 2 then
					iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 90 and 1 or 0)
				end
			end
			
			if iNumRegions == 8 then
				if iNumCoastStart == 0 then
					iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 15 and 1 or 0) + (iRoll >= 35 and 1 or 0) + (iRoll >= 65 and 1 or 0) + (iRoll >= 85 and 1 or 0)
				end
				if iNumCoastStart == 1 then
					iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 10 and 1 or 0) + (iRoll >= 55 and 1 or 0) + (iRoll >= 85 and 1 or 0)
				end
				if iNumCoastStart == 2 then
					iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 35 and 1 or 0) + (iRoll >= 80 and 1 or 0)  + (iRoll >= 95 and 1 or 0)
				end
				if iNumCoastStart == 3 then
					iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 60 and 1 or 0)  + (iRoll >= 90 and 1 or 0)
				end
				if iNumCoastStart == 4 then
					iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 75 and 1 or 0)  + (iRoll >= 95 and 1 or 0)
				end
			end
			
			-- clear out reservations randomly
			local i = 1;
			while iNumRegions - iNumReserved > iNumCoastNeeded and i <= 100 do
			iRoll = Map.Rand(iNumRegions, "Roll region number to clear");
				if res_reg[iRoll] then
					res_reg[iRoll] = false;
					iNumReserved = iNumReserved - 1;
				end
				i = i + 1;
			end
		end
		-- now we have reserved the bias region all civ left must be coastal, so give them the remanining regions
		
		for assignIndex = 1, iNumRegions do
			local currentRegionNumber = regionAssignList[assignIndex];
			local bSuccessFlag = false;
			local bForcedPlacementFlag = false;
			
			print("Region #" .. currentRegionNumber);
			print("Num coastal still needed " .. tostring(iNumCoastNeeded));
			--print(tostring(self.startLocationConditions[currentRegionNumber][1]));

			if res_reg[currentRegionNumber] == false and iNumCoastNeeded > 0 then
				-- not already reserved, can be coastal
				bSuccessFlag, bForcedPlacementFlag = self:FindCoastalStart(currentRegionNumber)
				iNumCoastNeeded = iNumCoastNeeded - 1;
			else
				print("Don't Allow Spawning on Coast: " .. tostring(self.NoCoastInland));

				bSuccessFlag, bForcedPlacementFlag = self:FindStart(currentRegionNumber, self.NoCoastInland)
			end
			
			--Printout for debug only.
			print("- - -");
			print("Start Plot for Region #", currentRegionNumber, " was successful: ", bSuccessFlag);
			print("Start Plot for Region #", currentRegionNumber, " was forced: ", bForcedPlacementFlag);		
		end
		--

		--[[ Printout of start plots. Debug use only.
		print("-");
		print("--- Table of results, New Start Finder ---");
		for loop, startData in ipairs(self.startingPlots) do
			print("-");
			print("Region#", loop, " has start plot at: ", startData[1], startData[2], "with Fertility Rating of ", startData[3]);
		end
		print("-");
		print("--- Table of results, New Start Finder ---");
		print("-");
		]]--
		
		--[[ Printout of Impact and Ripple data.
		print("--- Impact and Ripple ---");
		PrintContentsOfTable(self.distanceData)
		print("-");  ]]--
	else
		-- keep same
			-- local Option_cliffs = Map.GetCustomOption(27);

			print("Map Generation - Choosing Start Locations for Civilizations");
			local args = args or {};
			-- local iW, iH = Map.GetGridSize();
			local mustBeCoast = args.mustBeCoast or false; -- if true, will force all starts on salt water coast if possible
			
			-- Defaults for evaluating potential start plots are assigned in .Create but args
			-- passed in here can override. If args value for a field is nil (no arg) then
			-- these assignments will keep the default values in place.
			self.centerBias = args.centerBias or self.centerBias; -- % of radius from region center to examine first
			self.middleBias = args.middleBias or self.middleBias; -- % of radius from region center to check second
			print(string.format("DEV/SAPHT Center bias %d, %d", self.centerBias, self.middleBias))
			self.minFoodInner = args.minFoodInner or self.minFoodInner;
			self.minProdInner = args.minProdInner or self.minProdInner;
			self.minGoodInner = args.minGoodInner or self.minGoodInner;
			self.minFoodMiddle = args.minFoodMiddle or self.minFoodMiddle;
			self.minProdMiddle = args.minProdMiddle or self.minProdMiddle;
			self.minGoodMiddle = args.minGoodMiddle or self.minGoodMiddle;
			self.minFoodOuter = args.minFoodOuter or self.minFoodOuter;
			self.minProdOuter = args.minProdOuter or self.minProdOuter;
			self.minGoodOuter = args.minGoodOuter or self.minGoodOuter;
			self.maxJunk = args.maxJunk or self.maxJunk;

			-- Measure terrain/plot/feature in regions.
			self:MeasureTerrainInRegions()
			
			-- Determine region type.
			self:DetermineRegionTypes()

			-- Set up list of regions (to be processed in this order).
			--
			-- First, make a list of all average fertility values...
			local regionAssignList = {};
			local averageFertilityListUnsorted = {};
			local averageFertilityListSorted = {}; -- Have to make this a separate table, not merely a pointer to the first table.
			for i, region_data in ipairs(self.regionData) do
				local thisRegionAvgFert = region_data[8];
				table.insert(averageFertilityListUnsorted, {i, thisRegionAvgFert});
				table.insert(averageFertilityListSorted, thisRegionAvgFert);
			end
			-- Now sort the copy low to high.
			table.sort(averageFertilityListSorted);
			-- Finally, match each sorted fertilty value to the matching unsorted region number and record in sequence.
			local iNumRegions = table.maxn(averageFertilityListSorted);
			for region_order = 1, iNumRegions do
				for loop, data_pair in ipairs(averageFertilityListUnsorted) do
					local unsorted_fert = data_pair[2];
					if averageFertilityListSorted[region_order] == unsorted_fert then
						local unsorted_reg_num = data_pair[1];
						table.insert(regionAssignList, unsorted_reg_num);
						-- HAVE TO remove the entry from the table in rare case of ties on fert 
						-- value. Or it will just match this value for a second time, then crash 
						-- when the region it was tied with ends up with nil data.
						table.remove(averageFertilityListUnsorted, loop);
						break
					end
				end
			end

			-- main loop
			-- lets check how many coastal civs are in the game and force that many regions to be coastal
			
			print("<<<<<<<<<<<<<<<<<< START OF REGION MANIPLUATION >>>>>>>>>>>>>>>>>>>>>");
			
			local iNumCoastNeeded = 0;
			local iNumRiverCivs, iNumPriorityCivs = 0, 0;
			local priority_lists = {};
			local res_reg = table.fill(false, self.iNumCivs);
			local reg_still_active = {};
			
			for loop = 1, self.iNumCivs do
				table.insert(reg_still_active, loop);
			end
			
			for loop = 1, self.iNumCivs do
				local playerNum = self.player_ID_list[loop]; -- MP games can have gaps between player numbers, so we cannot assume a sequential set of IDs.
				local player = Players[playerNum];
				local civType = GameInfo.Civilizations[player:GetCivilizationType()].Type;
				print("Player", playerNum, "of Civ Type", civType);
				local bNeedsCoastalStart = CivNeedsCoastalStart(civType);
				-- Roll for coastal start for weak bias civs
				if self.MixedBias and Map.Rand(100, "") >= 60 and CivNeedsPlaceFirstCoastalStart(civType) then
					bNeedsCoastalStart = false;
				end
				if bNeedsCoastalStart == true then
					print("- - - - - - - needs Coastal Start!"); print("-");
					iNumCoastNeeded = iNumCoastNeeded + 1;
				else
					local bNeedsRiverStart = CivNeedsRiverStart(civType)
					if bNeedsRiverStart == true then
						print("- - - - - - - needs River Start!"); print("-");
						iNumRiverCivs = iNumRiverCivs + 1;
					else
						local iNumRegionPriority = GetNumStartRegionPriorityForCiv(civType)
						if iNumRegionPriority > 0 then
							print("- - - - - - - needs Region Priority!"); print("-");
							local table_of_this_civs_priority_needs = GetStartRegionPriorityListForCiv_GetIDs(civType)
							iNumPriorityCivs = iNumPriorityCivs + 1;
							priority_lists[playerNum] = table_of_this_civs_priority_needs;
						end
					end
				end
			end
			
			for regcount = 1, iNumRegions do
				print("Region #", regcount, " Is type: ", self.regionTypes[regcount]);
			end
			
			print("-"); print("-"); print("--- REGION PRIORITY READOUT ---"); print("-");
			local iNumSinglePriority, iNumMultiPriority, iNumNeedFallbackPriority, iNumReserved = 0, 0, 0, 0;
			local single_priority, multi_priority, fallback_priority = {}, {}, {};
			local single_sorted, multi_sorted = {}, {};
			-- Separate priority civs in to two categories: single priority, multiple priority.
			for playerNum, priority_needs in pairs(priority_lists) do
				local len = table.maxn(priority_needs)
				if len == 1 then
					print("Player#", playerNum, "has a single Region Priority of type", priority_needs[1]);
					
					local found_reg = false;
					
					--loop thru all the regions and see if we can find a match
					for regcount = 1, iNumRegions do
						if self.regionTypes[regcount] == priority_needs[1] and found_reg == false then	
							-- this region matches this civ
							
							if res_reg[regcount] == false then
								print("Region match found for player #", playerNum, " Region #:", regcount);
								print("--");
								res_reg[regcount] = true;
								iNumReserved = iNumReserved + 1;
								found_reg = true;
								table.remove(reg_still_active, regcount);
							end
						end
					end
					
					-- if found_reg is still false at this point there are no regions left for this civs type, find the next best
					if found_reg == false then
						local iPriorityType = priority_needs[1];
						local choose_this_region = self:FindFallbackForUnmatchedRegionPriority(iPriorityType, reg_still_active)
						print("Fallback region found for player #", playerNum, " Region #:", choose_this_region);
						res_reg[choose_this_region] = true;
						iNumReserved = iNumReserved + 1;
						table.remove(reg_still_active, choose_this_region);
					end
				else
					print("Player#", playerNum, "has multiple Region Priority, this many types:", len);
					--local priority_data = {playerNum, len};
					--table.insert(multi_priority, priority_data)
					--iNumMultiPriority = iNumMultiPriority + 1;
				end
			end
			-- add extra coastals if balanced coast setting was chosen
			if self.BalancedCoastal then
				iRoll = Map.Rand(100, "Roll for extra coast");
				local iNumCoastStart = iNumCoastNeeded;
				if iNumRegions == 6 then
					if iNumCoastStart == 0 then
						iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 20 and 1 or 0) + (iRoll >= 45 and 1 or 0) + (iRoll >= 95 and 1 or 0);
					end
					if iNumCoastStart == 1 then
						iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 15 and 1 or 0) + (iRoll >= 90 and 1 or 0)
					end
					if iNumCoastStart == 2 then
						iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 90 and 1 or 0)
					end
				end
				
				if iNumRegions == 8 then
					if iNumCoastStart == 0 then
						iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 15 and 1 or 0) + (iRoll >= 35 and 1 or 0) + (iRoll >= 65 and 1 or 0) + (iRoll >= 85 and 1 or 0)
					end
					if iNumCoastStart == 1 then
						iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 10 and 1 or 0) + (iRoll >= 55 and 1 or 0) + (iRoll >= 85 and 1 or 0)
					end
					if iNumCoastStart == 2 then
						iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 35 and 1 or 0) + (iRoll >= 80 and 1 or 0)  + (iRoll >= 95 and 1 or 0)
					end
					if iNumCoastStart == 3 then
						iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 60 and 1 or 0)  + (iRoll >= 90 and 1 or 0)
					end
					if iNumCoastStart == 4 then
						iNumCoastNeeded = iNumCoastNeeded + (iRoll >= 75 and 1 or 0)  + (iRoll >= 95 and 1 or 0)
					end
				end
				
				-- clear out reservations randomly
				local i = 1;
				while iNumRegions - iNumReserved > iNumCoastNeeded and i <= 100 do
				iRoll = Map.Rand(iNumRegions, "Roll region number to clear");
					if res_reg[iRoll] then
						res_reg[iRoll] = false;
						iNumReserved = iNumReserved - 1;
					end
					i = i + 1;
				end
			end
			-- now we have reserved the bias region all civ left must be coastal, so give them the remanining regions
		-- keep same end	

		local impassable_terrain = table.fill(0.0, iW * iH)

		for x = 0, iW-1 do
			for y = 0, iH-1 do
				local i = xy_to_i(x, y, iW, iH)
				local plot_type = Map.GetPlot(x, y):GetPlotType()
				if plot_type == PlotTypes.PLOT_OCEAN or plot_type == PlotTypes.PLOT_MOUNTAIN then
					impassable_terrain[i] = -1.0
				end
			end
		end

		local coastal_assignments = {}
		local betaDistanceData = {}
		local startPlotIndices = {}
		-- local iW, iH = Map.GetGridSize();
		local wrapX = Map:IsWrapX();
		local wrapY = Map:IsWrapY();

		-- initialize bootstrap regions
		for assignIndex = 1, iNumRegions do
			local currentRegionNumber = regionAssignList[assignIndex];
			betaDistanceData[currentRegionNumber] = table.fill(0, iW * iH);
			if res_reg[currentRegionNumber] == false and iNumCoastNeeded > 0 then
				-- not already reserved, can be coastal
				coastal_assignments[currentRegionNumber] = true
				iNumCoastNeeded = iNumCoastNeeded - 1;
			else
				coastal_assignments[currentRegionNumber] = false
			end		
		end

		local bootstrap_iters = 9

		local region_centers = {}

		

		for b_iter = 1, bootstrap_iters do
			-- execute assignment pass
			for assignIndex = 1, iNumRegions do
				local region_number = regionAssignList[assignIndex];
				local isCoastal = coastal_assignments[region_number]

				local region_data_table = self.regionData[region_number];
				local iWestX = region_data_table[1];
				local iSouthY = region_data_table[2];
				local iWidth = region_data_table[3];
				local iHeight = region_data_table[4];
				local iAreaID = region_data_table[5];
				local iMembershipEastX = iWestX + iWidth - 1;
				local iMembershipNorthY = iSouthY + iHeight - 1;
				local terrainCounts = self.regionTerrainCounts[region_number];--
				local region_type = self.regionTypes[region_number];

				local plotScores = {}




				-- NEW ---> base the "rec center" on the actual land center-of-mass, not the stupid rectangle
				-- local real_tiles = 0
				local Xsum = 0
				local Ysum = 0
				local real_tiles = 0

				local region_xs = {}
				local region_ys = {}
				

				for region_y = 0, iHeight - 1 do -- When handling global plot indices, process Y first.
					for region_x = 0, iWidth - 1 do
						local x = (region_x + iWestX) % iW; -- Actual coords, adjusted for world wrap, if any.
						local y = (region_y + iSouthY) % iH; --
						local i = y * iW + x + 1;
						local plot = Map.GetPlot(x, y);
						local plotType = plot:GetPlotType();
						-- region_assignments[i] = assignIndex
						if plotType == PlotTypes.PLOT_LAND or plotType == PlotTypes.PLOT_HILLS then
							Xsum = Xsum+region_x
							Ysum = Ysum+region_y
							real_tiles = real_tiles+1
							-- region_assignments[i] = assignIndex+10
							table.insert(region_xs, region_x)
							table.insert(region_ys, region_y)
						end
					end
				end

				table.sort(region_xs)
				table.sort(region_ys)


				local Xc = region_xs[math.ceil(real_tiles/2)]
				local Yc = region_ys[math.ceil(real_tiles/2)]

				-- local mass_center_x = Xsum/math.max(1, real_tiles)+iWestX
				-- local mass_center_y = Ysum/math.max(1, real_tiles)+iSouthY

				local mass_center_x = Xc+iWestX
				local mass_center_y = Yc+iSouthY
				
				-- local bullseyeX = iWestX + (iWidth / 2);
				local bullseyeX = mass_center_x
				if bullseyeX < iWestX then -- wrapped around: un-wrap it for test purposes.
					bullseyeX = bullseyeX + iW;
				end
				-- local bullseyeY = iSouthY + (iHeight / 2);
				local bullseyeY = mass_center_y
				if bullseyeY < iSouthY then -- wrapped around: un-wrap it for test purposes.
					bullseyeY = bullseyeY + iH;
				end
				if bullseyeY / 2 ~= math.floor(bullseyeY / 2) then -- Y coord is odd, add .5 to X coord for hex-shift.
					bullseyeX = bullseyeX + 0.5;
				end

				region_centers[assignIndex] = {math.floor(bullseyeX % iW), math.floor(bullseyeY % iH)}

				for region_y = 0, iHeight - 1 do -- When handling global plot indices, process Y first.
					for region_x = 0, iWidth - 1 do
						local x = (region_x + iWestX) % iW; -- Actual coords, adjusted for world wrap, if any.
						local y = (region_y + iSouthY) % iH; --
						local i = y * iW + x + 1;
						local plot = Map.GetPlot(x, y);
						local plotType = plot:GetPlotType();

						local plotMult = 1.0;

						--calculate fDistance for center regularization
						
						local adjusted_x = x;
						local adjusted_y = y;
						if y / 2 ~= math.floor(y / 2) then -- Y coord is odd, add .5 to X coord for hex-shift.
							adjusted_x = x + 0.5;
						end
						
						if x < iWestX then -- wrapped around: un-wrap it for test purposes.
							adjusted_x = adjusted_x + iW;
						end
						if y < iSouthY then -- wrapped around: un-wrap it for test purposes.
							adjusted_y = y + iH;
						end
						local fDistance = math.sqrt( (adjusted_x - bullseyeX)^2 + (adjusted_y - bullseyeY)^2 );
						local fMasterDistance = math.sqrt( (adjusted_x - master_center_x)^2 + (adjusted_y - master_center_y)^2 );
						local fMedDistance = math.sqrt( (mass_center_x - master_center_x)^2 + (mass_center_y - master_center_y)^2 );
						fMasterDistance = fMasterDistance/math.max(1e-10, fMedDistance)

						-- if fDistance < 1.0 then
						-- 	region_assignments[i] = assignIndex+20
						-- end
						
						--apply center reg
						local reg_factor = 1
						if Option_start_rework == 2 then
							reg_factor = (0.75-(fDistance/math.max(1, math.min(iWidth, iHeight))))*4;
							reg_factor = 1.0/(1+(math.exp(-reg_factor))^2);
						elseif Option_start_rework == 3 then
							reg_factor = (0.5-(fDistance/math.max(1, math.min(iWidth, iHeight))))*4;
							reg_factor = 1.0/(1+(math.exp(-reg_factor))^2);
						else
							reg_factor = (0.25-(fDistance/math.max(1, math.min(iWidth, iHeight))))*6;
							reg_factor = 1.0/(1+(math.exp(-reg_factor))^2);
						end
						
						
						plotMult = plotMult*reg_factor;

						if (plotType ~= PlotTypes.PLOT_HILLS) and (plotType ~= PlotTypes.PLOT_LAND) then
							plotMult = -1.0;
						end
						if (self.plotDataIsCoastal[i] == true) and (isCoastal ~= true) then
							plotMult = -1.0
						end
						if (plot:IsCoastalLand(50) ~= true) and (isCoastal == true) then
							plotMult = plotMult*0.00001
						end
						if choke_check(i, impassable_terrain) or impassable_check(i, impassable_terrain) then
							plotMult = plotMult*0.00001
						end
						if plotMult > 0.0 then
							if plot:IsRiverSide() then
								plotMult = plotMult*1.3
							elseif plot:IsFreshWater() then
								plotMult = plotMult*1.2
							end
						end
						
						if betaDistanceData[region_number][i] > 0 then
							plotMult = plotMult*(1.0-((betaDistanceData[region_number][i]/100.0))^2)
						end

						if plot:GetArea() ~= iBiggestAreaID then
							plotMult = 0.0
						end

						if plotMult <= 0.0 then
							plotScores[i] = 0.0
						else
							local landScore = 0.0
							local blockingScore = 0.0
							-- reworked EvaluateCanidatePlot
							local isEvenY = true;
							if y / 2 > math.floor(y / 2) then
								isEvenY = false;
							end
							local adjacentMountainCount = 0;
							local foodTotal, prodTotal, goodTotal, junkTotal, riverTotal, coastScore = 0, 0, 0, 0, 0, 0;
							local search_table = {};
							local innerRingScore = 0;
							local result = self:MeasureSinglePlot(x, y, region_type, 0)
							if result[2] then
								innerRingScore = innerRingScore + 4;
								if result[5] then
									innerRingScore = innerRingScore + 4;
								end
							end
							if result[3] then
								goodTotal = goodTotal + 1;
								if result[5] then
									goodTotal = goodTotal + 1;
								end
							end
							if plot:IsRiverSide() or plot:IsFreshWater() then
								riverTotal = riverTotal + 4;
							end
							-- Evaluate First Ring
							if isEvenY then
								search_table = self.firstRingYIsEven;
							else
								search_table = self.firstRingYIsOdd;
							end

							for loop, plot_adjustments in ipairs(search_table) do
								local searchX, searchY;
								if wrapX then
									searchX = (x + plot_adjustments[1]) % iW;
								else
									searchX = x + plot_adjustments[1];
								end
								if wrapY then
									searchY = (y + plot_adjustments[2]) % iH;
								else
									searchY = y + plot_adjustments[2];
								end
								--
								if searchX < 0 or searchX >= iW or searchY < 0 or searchY >= iH then
									-- This plot does not exist. It's off the map edge.
									junkTotal = junkTotal + 1;
								else
									local searchPlot = Map.GetPlot(searchX, searchY);
									local result = self:MeasureSinglePlot(searchX, searchY, region_type, 1)

									if searchPlot:GetPlotType() == PlotTypes.PLOT_MOUNTAIN or searchPlot:IsLake() then
										blockingScore = blockingScore + 4.0
									end

									if result[4] then
										junkTotal = junkTotal + 1;
										if searchPlot:GetPlotType() == PlotTypes.PLOT_MOUNTAIN and adjacentMountainCount == 0 then
											--junkTotal = junkTotal - 1;
											adjacentMountainCount = adjacentMountainCount + 1;
										elseif result[5] then
											junkTotal = junkTotal + 1;
										end

										if searchPlot:GetPlotType() == PlotTypes.PLOT_MOUNTAIN and Option_cliffs and isCoastal == true then
											junkTotal = junkTotal + 20;
										end

									else
										if result[1] then
											foodTotal = foodTotal + 1;
											if result[5] then
												foodTotal = foodTotal + 1;
											end
										end
										if result[2] then
											prodTotal = prodTotal + 1;
											if result[5] then
												prodTotal = prodTotal + 1;
											end
										end
										if result[3] then
											goodTotal = goodTotal + 1;
											if result[5] then
												goodTotal = goodTotal + 1;
											end
										end
										if searchPlot:IsRiverSide() or plot:IsFreshWater() then
											riverTotal = riverTotal + 2;
										end
									end
								end
							end

							if foodTotal < self.minFoodInner then
								goodSoFar = false;
							elseif prodTotal < self.minProdInner then
								goodSoFar = false;
							elseif goodTotal < self.minGoodInner then
								goodSoFar = false;
							end

							local weightedFoodInner = {0, 8, 14, 19, 22, 24, 25};
							local foodResultInner = weightedFoodInner[foodTotal + 1];
							local weightedProdInner = {0, 10, 16, 20, 20, 12, 0};
							local prodResultInner = weightedProdInner[prodTotal + 1];
							local goodResultInner = goodTotal * 2;
							innerRingScore = innerRingScore + foodResultInner + prodResultInner + goodResultInner + riverTotal - (junkTotal * 3);
							
							-- Evaluate Second Ring
							if isEvenY then
								search_table = self.secondRingYIsEven;
							else
								search_table = self.secondRingYIsOdd;
							end

							for loop, plot_adjustments in ipairs(search_table) do
								local searchX, searchY;
								if wrapX then
									searchX = (x + plot_adjustments[1]) % iW;
								else
									searchX = x + plot_adjustments[1];
								end
								if wrapY then
									searchY = (y + plot_adjustments[2]) % iH;
								else
									searchY = y + plot_adjustments[2];
								end
								if searchX < 0 or searchX >= iW or searchY < 0 or searchY >= iH then
									-- This plot does not exist. It's off the map edge.
									junkTotal = junkTotal + 1;
								else
									local result = self:MeasureSinglePlot(searchX, searchY, region_type, 2)
									local searchPlot = Map.GetPlot(searchX, searchY);

									if searchPlot:GetPlotType() == PlotTypes.PLOT_MOUNTAIN or searchPlot:IsLake() then
										blockingScore = blockingScore + 2.0
									end

									if result[4] then
										junkTotal = junkTotal + 1;
										if result[5] then
											junkTotal = junkTotal + 1;
										end
									else
										if result[1] then
											foodTotal = foodTotal + 1;
											if result[5] then
												foodTotal = foodTotal + 1;
											end
										end
										if result[2] then
											prodTotal = prodTotal + 1;
											if result[5] then
												prodTotal = prodTotal + 1;
											end
										end
										if result[3] then
											goodTotal = goodTotal + 1;
											if result[5] then
												goodTotal = goodTotal + 1;
											end
										end
										if searchPlot:IsRiverSide() or plot:IsFreshWater() then
											riverTotal = riverTotal + 2;
										end
									end
								end
							end

							-- Check the results from the second ring against the established targets.
							if foodTotal < self.minFoodMiddle then
								goodSoFar = false;
							-- extra minProd beta-change
							elseif prodTotal < self.minProdMiddle then
								goodSoFar = false;
							elseif goodTotal < self.minGoodMiddle then
								goodSoFar = false;
							end

							-- Update up the "score" for this candidate. Middle ring results weigh significantly.
							local weightedFoodMiddle = {0, 2, 5, 10, 20, 25, 28, 30, 32, 34, 35}; -- 35 for any further values.
							local foodResultMiddle = 35;
							if foodTotal < 10 then
								foodResultMiddle = weightedFoodMiddle[foodTotal + 1];
							end
							local weightedProdMiddle = {0, 10, 20, 25, 30, 35}; -- 35 for any further values.
							local effectiveProdTotal = prodTotal;
							if foodTotal * 2 < prodTotal then
								effectiveProdTotal = math.ceil(foodTotal / 2);
							end
							local prodResultMiddle = 35;
							if effectiveProdTotal < 5 then
								prodResultMiddle = weightedProdMiddle[effectiveProdTotal + 1];
							end
							local goodResultMiddle = goodTotal * 2;
							local middleRingScore = foodResultMiddle + prodResultMiddle + goodResultMiddle + riverTotal - (junkTotal * 3);
							
							-- Evaluate Third Ring
							if isEvenY then
								search_table = self.thirdRingYIsEven;
							else
								search_table = self.thirdRingYIsOdd;
							end

							for loop, plot_adjustments in ipairs(search_table) do
								local searchX, searchY;
								if wrapX then
									searchX = (x + plot_adjustments[1]) % iW;
								else
									searchX = x + plot_adjustments[1];
								end
								if wrapY then
									searchY = (y + plot_adjustments[2]) % iH;
								else
									searchY = y + plot_adjustments[2];
								end
								if searchX < 0 or searchX >= iW or searchY < 0 or searchY >= iH then
									-- This plot does not exist. It's off the map edge.
									junkTotal = junkTotal + 1;
								else
									local result = self:MeasureSinglePlot(searchX, searchY, region_type, 3)
									local searchPlot = Map.GetPlot(searchX, searchY);
									if searchPlot:GetPlotType() == PlotTypes.PLOT_MOUNTAIN or searchPlot:IsLake() then
										blockingScore = blockingScore + 1.0
									end

									if result[4] then
										junkTotal = junkTotal + 1;
										if result[5] then
											junkTotal = junkTotal + 1;
										end
									else
										if result[1] then
											foodTotal = foodTotal + 1;
											if result[5] then
												foodTotal = foodTotal + 1;
											end
										end
										if result[2] then
											prodTotal = prodTotal + 1;
											if result[5] then
												prodTotal = prodTotal + 1;
											end
										end
										if result[3] then
											goodTotal = goodTotal + 1;
											if result[5] then
												goodTotal = goodTotal + 1;
											end
										end
										if searchPlot:IsRiverSide() or plot:IsFreshWater() then
											riverTotal = riverTotal + 2;
										end
									end
								end
							end

							-- Check the results from the third ring against the established targets.
							if foodTotal < self.minFoodOuter then
								goodSoFar = false;
							elseif prodTotal < self.minProdOuter then
								goodSoFar = false;
							elseif goodTotal < self.minGoodOuter then
								goodSoFar = false;
							end
							if junkTotal > self.maxJunk then
								goodSoFar = false;
							end

							-- Tally the final "score" for this candidate.
							local outerRingScore = foodTotal + prodTotal + goodTotal + riverTotal - (junkTotal * 2);
							local finalScore = innerRingScore + middleRingScore + outerRingScore + coastScore;

							if goodSoFar == true then
								landScore = math.max(0, finalScore)
							else
								landScore = math.max(finalScore)*0.7
							end

							local block_factor = (0.75-((blockingScore*1.5)/(math.max(1, math.min(iWidth, iHeight))*8.0)))*4;
							if Option_tectonic_mounts == 2 then
								local center_mult = 2.0*(1.0/(1+(math.exp(-(fMasterDistance-1.0)*1.5))^2));
								block_factor = 10.0*block_factor*center_mult-(fMasterDistance-1.0)*1.5
							end
							local blocking_mult = 1.0/(1+(math.exp(-block_factor))^2);
							-- record final value
							plotScores[i] = plotMult*landScore*blocking_mult
						end
					end
				end

				-- Get Best Scored Index
				local iBest = 0;
				local scoreBest = -1;
				for region_y = 0, iHeight - 1 do -- When handling global plot indices, process Y first.
					for region_x = 0, iWidth - 1 do
						local x = (region_x + iWestX) % iW; -- Actual coords, adjusted for world wrap, if any.
						local y = (region_y + iSouthY) % iH; --
						local i = y * iW + x + 1;

						if plotScores[i] > scoreBest then
							iBest = i
							scoreBest = plotScores[i]
						end
					end
				end
				startPlotIndices[region_number] = iBest;
			end
			-- print("Master Centers " .. master_center_x .. " " .. master_center_y)
			-- region_assignments[xy_to_i(math.ceil(master_center_x), math.ceil(master_center_y), iW, iH)] = 40

			-- dump_map(region_assignments)
			-- execute the bootstrap update
			-- reset
			for assignIndex = 1, iNumRegions do
				local currentRegionNumber = regionAssignList[assignIndex];
				for y = 0, iH - 1 do
					for x = 0, iW - 1 do
						local i = xy_to_i(x, y, iW, iH)
						betaDistanceData[currentRegionNumber][i] = math.ceil(betaDistanceData[currentRegionNumber][i]/7)
					end
				end
				-- betaDistanceData[currentRegionNumber] = table.fill(0, iW * iH);
			end
			-- refill
			for assignIndex = 1, iNumRegions do
				local currentRegionNumber = regionAssignList[assignIndex];
				local i = startPlotIndices[currentRegionNumber];
				local x = (i - 1) % iW;
				local y = (i - x - 1) / iW;
				PlaceImpactAndRipples2(x, y, betaDistanceData, currentRegionNumber);
				print("Center X:" .. region_centers[assignIndex][1])
				PlaceImpactAndRipples2(region_centers[assignIndex][1], region_centers[assignIndex][2], betaDistanceData, currentRegionNumber);
			end
		end

		-- actually perform the placements
		for assignIndex = 1, iNumRegions do
			local currentRegionNumber = regionAssignList[assignIndex];
			local i = startPlotIndices[currentRegionNumber]
			local x = (i - 1) % iW;
			local y = (i - x - 1) / iW;
			self.startingPlots[currentRegionNumber] = {x, y, 1}
			self:PlaceImpactAndRipples(x, y)
		end
	end
end

-- removed region dependencies from land quality measure

function AssignStartingPlots:MeasureSinglePlot(x, y, region_type, distance_from_city)

	-- local Option_start_rework = Map.GetCustomOption(26);

	local data = table.fill(false, 5);
	-- Note that "Food" is not strictly about tile yield.
	-- Different regions get their food in different ways.
	-- Tundra, Jungle, Forest, Desert, Plains regions will 
	-- get Bonus resource support to cover food shortages.
	--
	-- Data table entries hold results; all begin as false:
	-- [1] "Food"
	-- [2] "Prod"
	-- [3] "Good"
	-- [4] "Junk"
	-- [5] "Count Double" (For hills on city plot as production and snow as junk)
	-- local iW, iH = Map.GetGridSize();
	local plot = Map.GetPlot(x, y);
	local plotType = plot:GetPlotType()
	local terrainType = plot:GetTerrainType()
	local featureType = plot:GetFeatureType()
	
	if plotType == PlotTypes.PLOT_MOUNTAIN then -- Mountains are Junk
		data[4] = true;
		return data
	elseif plotType == PlotTypes.PLOT_OCEAN then
		if featureType == FeatureTypes.FEATURE_ICE then -- Icebergs are Junk.
			data[4] = true;
		elseif plot:IsLake() then -- Lakes are Food, not good.
			data[1] = true;
		elseif terrainType == TerrainTypes.TERRAIN_COAST then 
			data[1] = true;
			if self.method == 3 or self.method == 4 then -- Shallow water is Good for Archipelago-type maps.
				data[3] = true;
			end
		end
		-- Other water plots are ignored.
		return data
	end

	if featureType == FeatureTypes.FEATURE_JUNGLE and distance_from_city ~= 0 then -- Jungles are Food except in Grass regions and only Good in Jungle regions.
		if plotType == PlotTypes.PLOT_HILLS then -- Jungle hill count as Prod but not Good.
			data[2] = true;
		end

		data[1] = true; -- Hard BETA change

		-- if region_type ~= 7 then -- Region type is not Grass.
		-- 	data[1] = true;
		-- 	if region_type == 2 then -- Region type is jungle
		-- 		data[3] = true;
		-- 	end
		-- end


		return data
	elseif featureType == FeatureTypes.FEATURE_FOREST and distance_from_city ~= 0 then -- Forests are Prod, Good.
		data[2] = true;
		if plotType == PlotTypes.PLOT_HILLS then
			data[3] = true;
		else
			-- tile under forest is a flat land tile so must be food
			if terrainType ~= TerrainTypes.TERRAIN_TUNDRA then -- must be flat plains or grassland
				data[1] = true;
			end
		end

		return data
	elseif featureType == FeatureTypes.FEATURE_OASIS then -- Oases are Food, Good.
		data[1] = true;
		data[3] = true;
		return data
	elseif featureType == FeatureTypes.FEATURE_FLOOD_PLAINS then -- Flood Plains are Food, Good.
		data[1] = true;
		data[3] = true;
		return data
	elseif featureType == FeatureTypes.FEATURE_MARSH and distance_from_city ~= 0 then -- Marsh are ignored.
		
		-- HARD BETA CHANGE
		

		-- -- marsh is good for wetlands region types
		-- if region_type == 9 then
		-- 	data[3] = true;
		-- else
		-- 	data[4] = true;
		-- end

		return data
	end

	if plotType == PlotTypes.PLOT_HILLS then -- Hills with no features are Prod, Good.
		data[2] = true;
		data[3] = true;
		return data
	end
	
	-- If we have reached this point in the process, the plot is flatlands.
	if terrainType == TerrainTypes.TERRAIN_SNOW then -- Snow are Junk.
		data[4] = true;
		data[5] = true;
		return data
		
	elseif terrainType == TerrainTypes.TERRAIN_DESERT then -- Non-Oasis, non-FloodPlain flat deserts are Junk, except in Desert regions.
		-- if region_type == 4 and Option_start_rework == 1 then
		-- 	data[3] = true;
		-- else
		data[4] = true;  ----- HARD BETA CHANGE
		-- end
		return data

	elseif terrainType == TerrainTypes.TERRAIN_TUNDRA then -- Naked Tundra are Junk, except in Tundra Regions where they are Food

		--HARD BETA CHANGE
		-- if region_type == 1 then
		-- 	data[3] = true;
		-- else
		-- 	data[4] = true;
		-- end
		return data

	elseif terrainType == TerrainTypes.TERRAIN_PLAINS then -- Plains are Good for all region types, but Food in only non-Grassland.
		data[3] = true; -- HARD BETA CHANGE
		-- if region_type == 1 or region_type == 4 or region_type == 5 or region_type == 6 or region_type == 8 then
		-- 	data[1] = true;
		-- end
		return data

	elseif terrainType == TerrainTypes.TERRAIN_GRASS then -- Grass is Food, Good for all region types.
		data[1] = true;
		data[3] = true;
		return data
	end

	-- If we have arrived here, the plot has non-standard terrain.
	print("Encountered non-standard terrain.");
	return data
end

------------------------------------------------------------------------------

-- extended region edge range to add more space for cs

function AssignStartingPlots:ObtainNextSectionInRegion(incoming_west_x, incoming_south_y,
	                         incoming_width, incoming_height, iAreaID, force_it, ignore_collisions)
	--print("ObtainNextSectionInRegion called, for AreaID", iAreaID, "with SW plot at ", incoming_west_x, incoming_south_y, " Width/Height at", incoming_width, incoming_height);
	--[[ This function carves off the outermost plots in a region, checks them for City
	     State Placement eligibility, and returns 7 variables: two plot lists, the 
	     coordinates of the inner portion of the area that was not processed on this 
	     round, and a boolean indicating whether the middle of the region was reached. ]]--
	--[[ If this round does not produce a suitable placement site, another round can be 
	     executed on the remaining unprocessed plots, recursively, until the middle of
	     the region has been reached. If the entire region has no eligible plots, then
	     it is likely that something extreme is going on with the map. Then choose a plot 
	     from the outermost portion of the region at random and hope for the best. ]]--
	--

	local region_edge_range = 0.2
	if Option_cs_placement == 2 then
		region_edge_range = 0.35
	end

	local iW, iH = Map.GetGridSize();
	local reached_middle = false;
	if incoming_width <= 0 or incoming_height <= 0 then -- Nothing to process
		return {}, {}, -1, -1, -1, -1, true;
	end
	if incoming_width < 4 or incoming_height < 4 then
		reached_middle = true;
	end
	local bTaller = false;
	local rows_to_check = math.ceil(region_edge_range * incoming_width);
	if incoming_height > incoming_width then
		bTaller = true;
		rows_to_check = math.ceil(region_edge_range * incoming_height);
	end
	-- Main loop
	local coastal_plots, inland_plots = {}, {};
	for section_y = incoming_south_y, incoming_south_y + incoming_height - 1 do
		for section_x = incoming_west_x, incoming_west_x + incoming_width - 1 do
			if reached_middle then -- Process all plots.
				local x = section_x % iW;
				local y = section_y % iH;
				if self:CanPlaceCityStateAt(x, y, iAreaID, force_it, ignore_collisions) == true then
					local i = y * iW + x + 1;
					if self.plotDataIsCoastal[i] == true then
						table.insert(coastal_plots, i);
					else
						table.insert(inland_plots, i);
					end
				end
			else -- Process only plots near enough to the region edge.
				if bTaller == false then -- Processing leftmost and rightmost columns.
					if section_x < incoming_west_x + rows_to_check or section_x >= incoming_west_x + incoming_width - rows_to_check then
						local x = section_x % iW;
						local y = section_y % iH;
						if self:CanPlaceCityStateAt(x, y, iAreaID, force_it, ignore_collisions) == true then
							local i = y * iW + x + 1;
							if self.plotDataIsCoastal[i] == true then
								table.insert(coastal_plots, i);
							else
								table.insert(inland_plots, i);
							end
						end
					end
				else -- Processing top and bottom rows.
					if section_y < incoming_south_y + rows_to_check or section_y >= incoming_south_y + incoming_height - rows_to_check then
						local x = section_x % iW;
						local y = section_y % iH;
						if self:CanPlaceCityStateAt(x, y, iAreaID, force_it, ignore_collisions) == true then
							local i = y * iW + x + 1;
							if self.plotDataIsCoastal[i] == true then
								table.insert(coastal_plots, i);
							else
								table.insert(inland_plots, i);
							end
						end
					end
				end
			end
		end
	end
	local new_west_x, new_south_y, new_width, new_height;
	if bTaller then
		new_west_x = incoming_west_x + rows_to_check;
		new_south_y = incoming_south_y;
		new_width = incoming_width - (2 * rows_to_check);
		new_height = incoming_height;
	else
		new_west_x = incoming_west_x;
		new_south_y = incoming_south_y + rows_to_check;
		new_width = incoming_width;
		new_height = incoming_height - (2 * rows_to_check);
	end		

	return coastal_plots, inland_plots, new_west_x, new_south_y, new_width, new_height, reached_middle;
end

-- changed to add regional probe 

function AssignStartingPlots:BalanceAndAssign(args)
	-- This function determines what level of Bonus Resource support a location
	-- may need, identifies compatibility with civ-specific biases, and places starts.


	-- added player-region probe



	-- Normalize each start plot location.
	-- local iW, iH = Map.GetGridSize();
	local iNumStarts = table.maxn(self.startingPlots);
	for region_number = 1, iNumStarts do
		self:NormalizeStartLocation(region_number)
	end

	-- Check Game Option for disabling civ-specific biases.
	-- If they are to be disabled, then all civs are simply assigned to start plots at random.
	local bDisableStartBias = Game.GetCustomOption("GAMEOPTION_DISABLE_START_BIAS");
	local bDisableStartBias
	if bDisableStartBias == 1 then
		--print("-"); print("ALERT: Civ Start Biases have been selected to be Disabled!"); print("-");
		local playerList = {};
		for loop = 1, self.iNumCivs do
			local player_ID = self.player_ID_list[loop];
			table.insert(playerList, player_ID);
		end
		local playerListShuffled = GetShuffledCopyOfTable(playerList)
		for region_number, player_ID in ipairs(playerListShuffled) do
			local x = self.startingPlots[region_number][1];
			local y = self.startingPlots[region_number][2];
			local start_plot = Map.GetPlot(x, y)
			local player = Players[player_ID]
			local i = y * iW + x + 1;
			player:SetStartingPlot(start_plot)
		end
		-- If this is a team game (any team has more than one Civ in it) then make 
		-- sure team members start near each other if possible. (This may scramble 
		-- Civ biases in some cases, but there is no cure).
		if self.bTeamGame == true then
			self:NormalizeTeamLocations()
		end
		-- Done with un-biased Civ placement.
		return
	end

	-- If the process reaches here, civ-specific start-location biases are enabled. Handle them now.
	-- Create a randomized list of all regions. As a region gets assigned, we'll remove it from the list.
	local all_regions = {};
	for loop = 1, self.iNumCivs do
		table.insert(all_regions, loop);
	end
	local regions_still_available = GetShuffledCopyOfTable(all_regions)

	local civs_needing_coastal_start = {};
	local civs_priority_coastal_start = {};
	local civs_needing_river_start = {};
	local civs_needing_region_priority = {};
	local civs_needing_region_avoid = {};
	local regions_with_coastal_start = {};
	local regions_with_lake_start = {};
	local regions_with_river_start = {};
	local regions_with_near_river_start = {};
	local civ_status = table.fill(false, GameDefines.MAX_MAJOR_CIVS); -- Have to account for possible gaps in player ID numbers, for MP.
	local region_status = table.fill(false, self.iNumCivs);
	local priority_lists = {};
	local avoid_lists = {};
	local iNumCoastalCivs, iNumRiverCivs, iNumPriorityCivs, iNumAvoidCivs = 0, 0, 0, 0;
	local iNumCoastalCivsRemaining, iNumRiverCivsRemaining, iNumPriorityCivsRemaining, iNumAvoidCivsRemaining = 0, 0, 0, 0;
	
	--print("-"); print("-"); print("--- DEBUG READOUT OF PLAYER START ASSIGNMENTS ---"); print("-");
	
	-- Generate lists of player needs. Each additional need type is subordinate to those
	-- that come before. In other words, each Civ can have only one need type.
	for loop = 1, self.iNumCivs do
		local playerNum = self.player_ID_list[loop]; -- MP games can have gaps between player numbers, so we cannot assume a sequential set of IDs.
		local player = Players[playerNum];
		local civType = GameInfo.Civilizations[player:GetCivilizationType()].Type;
		print("Player", playerNum, "of Civ Type", civType);
		local bNeedsCoastalStart = CivNeedsCoastalStart(civType)
		if args.MixedBias and Map.Rand(100, "") >= 0 and CivNeedsPlaceFirstCoastalStart(civType) then 
			bNeedsCoastalStart = false;
		end
		if bNeedsCoastalStart == true then
			print("- - - - - - - needs Coastal Start!"); print("-");
			iNumCoastalCivs = iNumCoastalCivs + 1;
			iNumCoastalCivsRemaining = iNumCoastalCivsRemaining + 1;
			table.insert(civs_needing_coastal_start, playerNum);
			local bPlaceFirst = CivNeedsPlaceFirstCoastalStart(civType);
			if bPlaceFirst then
				print("- - - - - - - needs to Place First!"); print("-");
				table.insert(civs_priority_coastal_start, playerNum);
			end
		else
			local bNeedsRiverStart = CivNeedsRiverStart(civType)
			if bNeedsRiverStart == true then
				--print("- - - - - - - needs River Start!"); print("-");
				iNumRiverCivs = iNumRiverCivs + 1;
				iNumRiverCivsRemaining = iNumRiverCivsRemaining + 1;
				table.insert(civs_needing_river_start, playerNum);
			else
				local iNumRegionPriority = GetNumStartRegionPriorityForCiv(civType)
				if iNumRegionPriority > 0 then
					--print("- - - - - - - needs Region Priority!"); print("-");
					local table_of_this_civs_priority_needs = GetStartRegionPriorityListForCiv_GetIDs(civType)
					iNumPriorityCivs = iNumPriorityCivs + 1;
					iNumPriorityCivsRemaining = iNumPriorityCivsRemaining + 1;
					table.insert(civs_needing_region_priority, playerNum);
					priority_lists[playerNum] = table_of_this_civs_priority_needs;
				else
					local iNumRegionAvoid = GetNumStartRegionAvoidForCiv(civType)
					if iNumRegionAvoid > 0 then
						--print("- - - - - - - needs Region Avoid!"); print("-");
						local table_of_this_civs_avoid_needs = GetStartRegionAvoidListForCiv_GetIDs(civType)
						iNumAvoidCivs = iNumAvoidCivs + 1;
						iNumAvoidCivsRemaining = iNumAvoidCivsRemaining + 1;
						table.insert(civs_needing_region_avoid, playerNum);
						avoid_lists[playerNum] = table_of_this_civs_avoid_needs;
					end
				end
			end
		end
	end
	
	print("Civs with Coastal Bias:", iNumCoastalCivs);
	print("Civs with River Bias:", iNumRiverCivs);
	print("Civs with Region Priority:", iNumPriorityCivs);
	print("Civs with Region Avoid:", iNumAvoidCivs); print("-");
	
	-- Handle Coastal Start Bias
	if iNumCoastalCivs > 0 then
		-- Generate lists of regions eligible to support a coastal start.
		local iNumRegionsWithCoastalStart, iNumRegionsWithLakeStart, iNumUnassignableCoastStarts = 0, 0, 0;
		for region_number, bAlreadyAssigned in ipairs(region_status) do
			if bAlreadyAssigned == false then
				if self.startLocationConditions[region_number][1] == true then
					print("Region#", region_number, "has a Coastal Start.");
					iNumRegionsWithCoastalStart = iNumRegionsWithCoastalStart + 1;
					table.insert(regions_with_coastal_start, region_number);
				end
			end
		end
		if iNumRegionsWithCoastalStart < iNumCoastalCivs then
			for region_number, bAlreadyAssigned in ipairs(region_status) do
				if bAlreadyAssigned == false then
					if self.startLocationConditions[region_number][2] == true and
					   self.startLocationConditions[region_number][1] == false then
						print("Region#", region_number, "has a Lake Start.");
						iNumRegionsWithLakeStart = iNumRegionsWithLakeStart + 1;
						table.insert(regions_with_lake_start, region_number);
					end
				end
			end
		end
		if iNumRegionsWithCoastalStart + iNumRegionsWithLakeStart < iNumCoastalCivs then
			iNumUnassignableCoastStarts = iNumCoastalCivs - (iNumRegionsWithCoastalStart + iNumRegionsWithLakeStart);
		end
		-- Now assign those with coastal bias to start locations, where possible.
		print("iNumCoastalCivs: " .. iNumCoastalCivs);
		print("iNumUnassignableCoastStarts: " .. iNumUnassignableCoastStarts);
		if iNumCoastalCivs - iNumUnassignableCoastStarts > 0 then
			-- create non-priority coastal start list
			local non_priority_coastal_start = {};
			for loop1, iPlayerNum1 in ipairs(civs_needing_coastal_start) do
				local bAdd = true;
				for loop2, iPlayerNum2 in ipairs(civs_priority_coastal_start) do
					if (iPlayerNum1 == iPlayerNum2) then
						bAdd = false;
					end
				end
				if bAdd then
					table.insert(non_priority_coastal_start, iPlayerNum1);
				end
			end
			
			local shuffled_priority_coastal_start = GetShuffledCopyOfTable(civs_priority_coastal_start);
			local shuffled_non_priority_coastal_start = GetShuffledCopyOfTable(non_priority_coastal_start);
			local shuffled_coastal_civs = {};
			
			-- insert priority coastal starts first
			for loop, iPlayerNum in ipairs(shuffled_priority_coastal_start) do
				table.insert(shuffled_coastal_civs, iPlayerNum);
			end
			
			-- insert non-priority coastal starts second
			for loop, iPlayerNum in ipairs(shuffled_non_priority_coastal_start) do
				table.insert(shuffled_coastal_civs, iPlayerNum);
			end			
			
			for loop, iPlayerNum in ipairs(shuffled_coastal_civs) do
				print("shuffled_coastal_civs[" .. loop .. "]: " .. iPlayerNum);
			end
			
			local shuffled_coastal_regions, shuffled_lake_regions;
			local current_lake_index = 1;
			if iNumRegionsWithCoastalStart > 0 then
				shuffled_coastal_regions = GetShuffledCopyOfTable(regions_with_coastal_start);
			end
			if iNumRegionsWithLakeStart > 0 then
				shuffled_lake_regions = GetShuffledCopyOfTable(regions_with_lake_start);
			end
			for loop, playerNum in ipairs(shuffled_coastal_civs) do
				if loop > iNumCoastalCivs - iNumUnassignableCoastStarts then
					--print("Ran out of Coastal and Lake start locations to assign to Coastal Bias.");
					break
				end
				-- Assign next randomly chosen civ in line to next randomly chosen eligible region.
				if loop <= iNumRegionsWithCoastalStart then
					-- Assign this civ to a region with coastal start.
					local choose_this_region = shuffled_coastal_regions[loop];
					local x = self.startingPlots[choose_this_region][1];
					local y = self.startingPlots[choose_this_region][2];
					local plot = Map.GetPlot(x, y);
					local player = Players[playerNum];
					player:SetStartingPlot(plot);

					--print("Player Number", playerNum, "assigned a COASTAL START BIAS location in Region#", choose_this_region, "at Plot", x, y);
					region_status[choose_this_region] = true;
					civ_status[playerNum + 1] = true;
					iNumCoastalCivsRemaining = iNumCoastalCivsRemaining - 1;
					local a, b, c = IdentifyTableIndex(civs_needing_coastal_start, playerNum)
					if a then
						table.remove(civs_needing_coastal_start, c[1]);
					end
					local a, b, c = IdentifyTableIndex(regions_still_available, choose_this_region)
					if a then
						table.remove(regions_still_available, c[1]);
					end
				else
					-- Out of coastal starts, assign this civ to region with lake start.
					local choose_this_region = shuffled_lake_regions[current_lake_index];
					local x = self.startingPlots[choose_this_region][1];
					local y = self.startingPlots[choose_this_region][2];
					local plot = Map.GetPlot(x, y);
					local player = Players[playerNum];
					player:SetStartingPlot(plot);
					--print("Player Number", playerNum, "with Coastal Bias assigned a fallback Lake location in Region#", choose_this_region, "at Plot", x, y);
					region_status[choose_this_region] = true;
					civ_status[playerNum + 1] = true;
					iNumCoastalCivsRemaining = iNumCoastalCivsRemaining - 1;
					local a, b, c = IdentifyTableIndex(civs_needing_coastal_start, playerNum)
					if a then
						table.remove(civs_needing_coastal_start, c[1]);
					end
					local a, b, c = IdentifyTableIndex(regions_still_available, choose_this_region)
					if a then
						table.remove(regions_still_available, c[1]);
					end
					current_lake_index = current_lake_index + 1;
				end
			end
		--else
			--print("Either no civs required a Coastal Start, or no Coastal Starts were available.");
		end
	end
	
	-- Handle River bias
	if iNumRiverCivs > 0 or iNumCoastalCivsRemaining > 0 then
		-- Generate lists of regions eligible to support a river start.
		local iNumRegionsWithRiverStart, iNumRegionsNearRiverStart, iNumUnassignableRiverStarts = 0, 0, 0;
		for region_number, bAlreadyAssigned in ipairs(region_status) do
			if bAlreadyAssigned == false then
				if self.startLocationConditions[region_number][3] == true then
					iNumRegionsWithRiverStart = iNumRegionsWithRiverStart + 1;
					table.insert(regions_with_river_start, region_number);
				end
			end
		end
		for region_number, bAlreadyAssigned in ipairs(region_status) do
			if bAlreadyAssigned == false then
				if self.startLocationConditions[region_number][4] == true and
				   self.startLocationConditions[region_number][3] == false then
					iNumRegionsNearRiverStart = iNumRegionsNearRiverStart + 1;
					table.insert(regions_with_near_river_start, region_number);
				end
			end
		end
		if iNumRegionsWithRiverStart + iNumRegionsNearRiverStart < iNumRiverCivs then
			iNumUnassignableRiverStarts = iNumRiverCivs - (iNumRegionsWithRiverStart + iNumRegionsNearRiverStart);
		end
		-- Now assign those with river bias to start locations, where possible.
		-- Also handle fallback placement for coastal bias that failed to find a match.
		if iNumRiverCivs - iNumUnassignableRiverStarts > 0 then
			local shuffled_river_civs = GetShuffledCopyOfTable(civs_needing_river_start);
			local shuffled_river_regions, shuffled_near_river_regions;
			if iNumRegionsWithRiverStart > 0 then
				shuffled_river_regions = GetShuffledCopyOfTable(regions_with_river_start);
			end
			if iNumRegionsNearRiverStart > 0 then
				shuffled_near_river_regions = GetShuffledCopyOfTable(regions_with_near_river_start);
			end
			for loop, playerNum in ipairs(shuffled_river_civs) do
				if loop > iNumRiverCivs - iNumUnassignableRiverStarts then
					--print("Ran out of River and Near-River start locations to assign to River Bias.");
					break
				end
				-- Assign next randomly chosen civ in line to next randomly chosen eligible region.
				if loop <= iNumRegionsWithRiverStart then
					-- Assign this civ to a region with river start.
					local choose_this_region = shuffled_river_regions[loop];
					local x = self.startingPlots[choose_this_region][1];
					local y = self.startingPlots[choose_this_region][2];
					local plot = Map.GetPlot(x, y);
					local player = Players[playerNum];
					player:SetStartingPlot(plot);
					--print("Player Number", playerNum, "assigned a RIVER START BIAS location in Region#", choose_this_region, "at Plot", x, y);
					region_status[choose_this_region] = true;
					civ_status[playerNum + 1] = true;
					local a, b, c = IdentifyTableIndex(regions_still_available, choose_this_region)
					if a then
						table.remove(regions_still_available, c[1]);
					end
				else
					-- Assign this civ to a region where a river is near the start.
					local choose_this_region = shuffled_near_river_regions[loop - iNumRegionsWithRiverStart];
					local x = self.startingPlots[choose_this_region][1];
					local y = self.startingPlots[choose_this_region][2];
					local plot = Map.GetPlot(x, y);
					local player = Players[playerNum];
					player:SetStartingPlot(plot);
					--print("Player Number", playerNum, "with River Bias assigned a fallback 'near river' location in Region#", choose_this_region, "at Plot", x, y);
					region_status[choose_this_region] = true;
					civ_status[playerNum + 1] = true;
					local a, b, c = IdentifyTableIndex(regions_still_available, choose_this_region)
					if a then
						table.remove(regions_still_available, c[1]);
					end
				end
			end
		end
		-- Now handle any fallbacks for unassigned coastal bias.
		if iNumCoastalCivsRemaining > 0 and iNumRiverCivs < iNumRegionsWithRiverStart + iNumRegionsNearRiverStart then
			local iNumFallbacksWithRiverStart, iNumFallbacksNearRiverStart = 0, 0;
			local fallbacks_with_river_start, fallbacks_with_near_river_start = {}, {};
			for region_number, bAlreadyAssigned in ipairs(region_status) do
				if bAlreadyAssigned == false then
					if self.startLocationConditions[region_number][3] == true then
						iNumFallbacksWithRiverStart = iNumFallbacksWithRiverStart + 1;
						table.insert(fallbacks_with_river_start, region_number);
					end
				end
			end
			for region_number, bAlreadyAssigned in ipairs(region_status) do
				if bAlreadyAssigned == false then
					if self.startLocationConditions[region_number][4] == true and
					   self.startLocationConditions[region_number][3] == false then
						iNumFallbacksNearRiverStart = iNumFallbacksNearRiverStart + 1;
						table.insert(fallbacks_with_near_river_start, region_number);
					end
				end
			end
			if iNumFallbacksWithRiverStart + iNumFallbacksNearRiverStart > 0 then
			
				local shuffled_coastal_fallback_civs = GetShuffledCopyOfTable(civs_needing_coastal_start);
				local shuffled_river_fallbacks, shuffled_near_river_fallbacks;
				if iNumFallbacksWithRiverStart > 0 then
					shuffled_river_fallbacks = GetShuffledCopyOfTable(fallbacks_with_river_start);
				end
				if iNumFallbacksNearRiverStart > 0 then
					shuffled_near_river_fallbacks = GetShuffledCopyOfTable(fallbacks_with_near_river_start);
				end
				for loop, playerNum in ipairs(shuffled_coastal_fallback_civs) do
					if loop > iNumFallbacksWithRiverStart + iNumFallbacksNearRiverStart then
						--print("Ran out of River and Near-River start locations to assign as fallbacks for Coastal Bias.");
						break
					end
					-- Assign next randomly chosen civ in line to next randomly chosen eligible region.
					if loop <= iNumFallbacksWithRiverStart then
						-- Assign this civ to a region with river start.
						local choose_this_region = shuffled_river_fallbacks[loop];
						local x = self.startingPlots[choose_this_region][1];
						local y = self.startingPlots[choose_this_region][2];
						local plot = Map.GetPlot(x, y);
						local player = Players[playerNum];
						player:SetStartingPlot(plot);
						--print("Player Number", playerNum, "with Coastal Bias assigned a fallback river location in Region#", choose_this_region, "at Plot", x, y);
						region_status[choose_this_region] = true;
						civ_status[playerNum + 1] = true;
						local a, b, c = IdentifyTableIndex(regions_still_available, choose_this_region)
						if a then
							table.remove(regions_still_available, c[1]);
						end
					else
						-- Assign this civ to a region where a river is near the start.
						local choose_this_region = shuffled_near_river_fallbacks[loop - iNumRegionsWithRiverStart];
						local x = self.startingPlots[choose_this_region][1];
						local y = self.startingPlots[choose_this_region][2];
						local plot = Map.GetPlot(x, y);
						local player = Players[playerNum];
						player:SetStartingPlot(plot);
						--print("Player Number", playerNum, "with Coastal Bias assigned a fallback 'near river' location in Region#", choose_this_region, "at Plot", x, y);
						region_status[choose_this_region] = true;
						civ_status[playerNum + 1] = true;
						local a, b, c = IdentifyTableIndex(regions_still_available, choose_this_region)
						if a then
							table.remove(regions_still_available, c[1]);
						end
					end
				end
			end
		end
	end
	
	-- Handle Region Priority
	if iNumPriorityCivs > 0 then
		print("-"); print("-"); print("--- REGION PRIORITY READOUT ---"); print("-");
		local iNumSinglePriority, iNumMultiPriority, iNumNeedFallbackPriority = 0, 0, 0;
		local single_priority, multi_priority, fallback_priority = {}, {}, {};
		local single_sorted, multi_sorted = {}, {};
		-- Separate priority civs in to two categories: single priority, multiple priority.
		for playerNum, priority_needs in pairs(priority_lists) do
			local len = table.maxn(priority_needs)
			if len == 1 then
				print("Player#", playerNum, "has a single Region Priority of type", priority_needs[1]);
				local priority_data = {playerNum, priority_needs[1]};
				table.insert(single_priority, priority_data)
				iNumSinglePriority = iNumSinglePriority + 1;
			else
				print("Player#", playerNum, "has multiple Region Priority, this many types:", len);
				local priority_data = {playerNum, len};
				table.insert(multi_priority, priority_data)
				iNumMultiPriority = iNumMultiPriority + 1;
			end
		end
		-- Single priority civs go first, and will engage fallback methods if no match found.
		if iNumSinglePriority > 0 then
			-- Sort the list so that proper order of execution occurs. (Going to use a blunt method for easy coding.)
			for region_type = 1, 9 do							-- Must expand if new region types are added.
				for loop, data in ipairs(single_priority) do
					if data[2] == region_type then
						--print("Adding Player#", data[1], "to sorted list of single Region Priority.");
						table.insert(single_sorted, data);
					end
				end
			end
			-- Match civs who have a single Region Priority to the region type they need, if possible.
			for loop, data in ipairs(single_sorted) do
				local iPlayerNum = data[1];
				local iPriorityType = data[2];
				print("* Attempting to assign Player#", iPlayerNum, "to a region of Type#", iPriorityType);
				local bFoundCandidate, candidate_regions = false, {};
				for test_loop, region_number in ipairs(regions_still_available) do
					if self.regionTypes[region_number] == iPriorityType then
						table.insert(candidate_regions, region_number);
						bFoundCandidate = true;
						--print("- - Found candidate: Region#", region_number);
					end
				end
				if bFoundCandidate then
					local diceroll = 1 + Map.Rand(table.maxn(candidate_regions), "Choosing from among Candidate Regions for start bias - LUA");
					local choose_this_region = candidate_regions[diceroll];
					local x = self.startingPlots[choose_this_region][1];
					local y = self.startingPlots[choose_this_region][2];
					local plot = Map.GetPlot(x, y);
					local player = Players[iPlayerNum];
					player:SetStartingPlot(plot);
					print("Player Number", iPlayerNum, "with single Region Priority assigned to Region#", choose_this_region, "at Plot", x, y);
					region_status[choose_this_region] = true;
					civ_status[iPlayerNum + 1] = true;
					local a, b, c = IdentifyTableIndex(regions_still_available, choose_this_region)
					if a then
						table.remove(regions_still_available, c[1]);
					end
				else
					table.insert(fallback_priority, data)
					iNumNeedFallbackPriority = iNumNeedFallbackPriority + 1;
					--print("Player Number", iPlayerNum, "with single Region Priority was UNABLE to be matched to its type. Added to fallback list.");
				end
			end
		end
		-- Multiple priority civs go next, with fewest regions of priority going first.
		if iNumMultiPriority > 0 then
			for iNumPriorities = 2, 8 do						-- Must expand if new region types are added.
				for loop, data in ipairs(multi_priority) do
					if data[2] == iNumPriorities then
						--print("Adding Player#", data[1], "to sorted list of multi Region Priority.");
						table.insert(multi_sorted, data);
					end
				end
			end
			-- Match civs who have mulitple Region Priority to one of the region types they need, if possible.
			for loop, data in ipairs(multi_sorted) do
				local iPlayerNum = data[1];
				local iNumPriorityTypes = data[2];
				--print("* Attempting to assign Player#", iPlayerNum, "to one of its Priority Region Types.");
				local bFoundCandidate, candidate_regions = false, {};
				for test_loop, region_number in ipairs(regions_still_available) do
					for inner_loop = 1, iNumPriorityTypes do
						local region_type_to_test = priority_lists[iPlayerNum][inner_loop];
						if self.regionTypes[region_number] == region_type_to_test then
							table.insert(candidate_regions, region_number);
							bFoundCandidate = true;
							--print("- - Found candidate: Region#", region_number);
						end
					end
				end
				if bFoundCandidate then
					local diceroll = 1 + Map.Rand(table.maxn(candidate_regions), "Choosing from among Candidate Regions for start bias - LUA");
					local choose_this_region = candidate_regions[diceroll];
					local x = self.startingPlots[choose_this_region][1];
					local y = self.startingPlots[choose_this_region][2];
					local plot = Map.GetPlot(x, y);
					local player = Players[iPlayerNum];
					player:SetStartingPlot(plot);
					--print("Player Number", iPlayerNum, "with multiple Region Priority assigned to Region#", choose_this_region, "at Plot", x, y);
					region_status[choose_this_region] = true;
					civ_status[iPlayerNum + 1] = true;
					local a, b, c = IdentifyTableIndex(regions_still_available, choose_this_region)
					if a then
						table.remove(regions_still_available, c[1]);
					end
				--else
					--print("Player Number", iPlayerNum, "with multiple Region Priority was unable to be matched.");
				end
			end
		end
		-- Fallbacks are done (if needed) after multiple-region priority is handled. The list is pre-sorted.
		if iNumNeedFallbackPriority > 0 then
			for loop, data in ipairs(fallback_priority) do
				local iPlayerNum = data[1];
				local iPriorityType = data[2];
				print("* Attempting to assign Player#", iPlayerNum, "to a fallback region as similar as possible to Region Type#", iPriorityType);
				local choose_this_region = self:FindFallbackForUnmatchedRegionPriority(iPriorityType, regions_still_available)
				if choose_this_region == -1 then
					--print("FAILED to find fallback region bias for player#", iPlayerNum);
				else
					local x = self.startingPlots[choose_this_region][1];
					local y = self.startingPlots[choose_this_region][2];
					local plot = Map.GetPlot(x, y);
					local player = Players[iPlayerNum];
					player:SetStartingPlot(plot);
					--print("Player Number", iPlayerNum, "with single Region Priority assigned to FALLBACK Region#", choose_this_region, "at Plot", x, y);
					region_status[choose_this_region] = true;
					civ_status[iPlayerNum + 1] = true;
					local a, b, c = IdentifyTableIndex(regions_still_available, choose_this_region)
					if a then
						table.remove(regions_still_available, c[1]);
					end
				end
			end
		end
	end
	
	-- Handle Region Avoid
	if iNumAvoidCivs > 0 then
		--print("-"); print("-"); print("--- REGION AVOID READOUT ---"); print("-");
		local avoid_sorted, avoid_unsorted, avoid_counts = {}, {}, {};
		-- Sort list of civs with Avoid needs, then process in reverse order, so most needs goes first.
		for playerNum, avoid_needs in pairs(avoid_lists) do
			local len = table.maxn(avoid_needs)
			--print("- Player#", playerNum, "has this number of Region Avoid needs:", len);
			local avoid_data = {playerNum, len};
			table.insert(avoid_unsorted, avoid_data)
			table.insert(avoid_counts, len)
		end
		table.sort(avoid_counts)
		for loop, avoid_count in ipairs(avoid_counts) do
			for test_loop, avoid_data in ipairs(avoid_unsorted) do
				if avoid_count == avoid_data[2] then
					table.insert(avoid_sorted, avoid_data[1])
					table.remove(avoid_unsorted, test_loop)
				end
			end
		end
		-- Process the Region Avoid needs.
		for loop = iNumAvoidCivs, 1, -1 do
			local iPlayerNum = avoid_sorted[loop];
			local candidate_regions = {};
			for test_loop, region_number in ipairs(regions_still_available) do
				local bFoundCandidate = true;
				for inner_loop, region_type_to_avoid in ipairs(avoid_lists[iPlayerNum]) do
					if self.regionTypes[region_number] == region_type_to_avoid then
						bFoundCandidate = false;
					end
				end
				if bFoundCandidate == true then
					table.insert(candidate_regions, region_number);
					--print("- - Found candidate: Region#", region_number)
				end
			end
			if table.maxn(candidate_regions) > 0 then
				local diceroll = 1 + Map.Rand(table.maxn(candidate_regions), "Choosing from among Candidate Regions for start bias - LUA");
				local choose_this_region = candidate_regions[diceroll];
				local x = self.startingPlots[choose_this_region][1];
				local y = self.startingPlots[choose_this_region][2];
				local plot = Map.GetPlot(x, y);
				local player = Players[iPlayerNum];
				player:SetStartingPlot(plot);
				--print("Player Number", iPlayerNum, "with Region Avoid assigned to allowed region type in Region#", choose_this_region, "at Plot", x, y);
				region_status[choose_this_region] = true;
				civ_status[iPlayerNum + 1] = true;
				local a, b, c = IdentifyTableIndex(regions_still_available, choose_this_region)
				if a then
					table.remove(regions_still_available, c[1]);
				end
			--else
				--print("Player Number", iPlayerNum, "with Region Avoid was unable to avoid the undesired region types.");
			end
		end
	end
				
	-- Assign remaining civs to start plots.
	local playerList, regionList = {}, {};
	for loop = 1, self.iNumCivs do
		local player_ID = self.player_ID_list[loop];
		if civ_status[player_ID + 1] == false then -- Using C++ player ID, which starts at zero. Add 1 for Lua indexing.
			table.insert(playerList, player_ID);
		end
		if region_status[loop] == false then
			table.insert(regionList, loop);
		end
	end
	local iNumRemainingPlayers = table.maxn(playerList);
	local iNumRemainingRegions = table.maxn(regionList);
	if iNumRemainingPlayers > 0 or iNumRemainingRegions > 0 then
		--print("-"); print("Table of players with no start bias:");
		--PrintContentsOfTable(playerList);
		--print("-"); print("Table of regions still available after bias handling:");
		--PrintContentsOfTable(regionList);
		if iNumRemainingPlayers ~= iNumRemainingRegions then
			print("-"); print("ERROR: Number of civs remaining after handling biases does not match number of regions remaining!"); print("-");
		end
		local playerListShuffled = GetShuffledCopyOfTable(playerList)
		for index, player_ID in ipairs(playerListShuffled) do
			local region_number = regionList[index];
			local x = self.startingPlots[region_number][1];
			local y = self.startingPlots[region_number][2];
			--print("Now placing Player#", player_ID, "in Region#", region_number, "at start plot:", x, y);
			local start_plot = Map.GetPlot(x, y)
			local player = Players[player_ID]
			player:SetStartingPlot(start_plot)
		end
	end

	-- If this is a team game (any team has more than one Civ in it) then make 
	-- sure team members start near each other if possible. (This may scramble 
	-- Civ biases in some cases, but there is no cure).
	if self.bTeamGame == true then
		self:NormalizeTeamLocations()
	end
	--	
end


--BETA adjusting penality for non-areaID stuff

function AssignStartingPlots:MeasureStartPlacementFertilityOfLandmass(iAreaID, iWestX, iEastX, iSouthY, iNorthY, wrapsX, wrapsY)
	-- This function is designed to provide initial data for regional division recursion.
	-- Loop through plots in this landmass and measure Fertility Rating.
	-- Results will include a data table of all plots within the rectangle that includes the entirety of this landmass.
	--
	-- This function will account for any wrapping around the world this landmass may do.
	-- local iW, iH = Map.GetGridSize()
	local xEnd, yEnd; --[[ These coordinates will be used in case of wrapping landmass, 
	                       extending the landmass "off the map", in to imaginary space 
	                       to process it. Modulo math will correct the coordinates for 
	                       accessing the plot data array. ]]--
	if wrapsX then
		xEnd = iEastX + iW;
	else
		xEnd = iEastX;
	end
	if wrapsY then
		yEnd = iNorthY + iH;
	else
		yEnd = iNorthY;
	end
	--
	local areaFertilityTable = {};
	local areaFertilityCount = 0;
	local plotCount = 0;
	for yLoop = iSouthY, yEnd do -- When generating a plot data table incrementally, process Y first so that plots go row by row.
		for xLoop = iWestX, xEnd do
			plotCount = plotCount + 1;
			local x = xLoop % iW;
			local y = yLoop % iH;
			local plot = Map.GetPlot(x, y);
			local thisPlotsArea = plot:GetArea()
			if thisPlotsArea ~= iAreaID then -- This plot is not a member of the landmass, set value to 0
				table.insert(areaFertilityTable, 0);
			else -- This plot is a member, process it.
				local plotFertility = self:MeasureStartPlacementFertilityOfPlot(x, y, true); -- Check for coastal land is enabled.
				table.insert(areaFertilityTable, plotFertility);
				areaFertilityCount = areaFertilityCount + plotFertility;
			end
		end
	end
	
	-- Note: The table accounts for world wrap, so make sure to translate its index correctly.
	-- Plots in the table run from the southwest corner along the bottom row, then upward row by row, per normal plot data indexing.
	return areaFertilityTable, areaFertilityCount, plotCount
end

-- adding Nova support

function AssignStartingPlots:__Init()
	-- Set up data tables that record whether a plot is coastal land and whether a plot is adjacent to coastal land.
	self.plotDataIsCoastal, self.plotDataIsNextToCoast = GenerateNextToCoastalLandDataTables()
	self.plotDataIsThreeFromCoast = GenerateThreeFromCoastTable(self.plotDataIsCoastal, self.plotDataIsNextToCoast)
	--
	-- Set up data for resource ID shortcuts.
	--print("########## Resource ID's ##########");
	local csvids = "";
	for resource_data in GameInfo.Resources() do
		table.insert(self.resources, resource_data);
		local resourceID = resource_data.ID;
		local resourceType = resource_data.Type;
		-- Set up Bonus IDs
		csvids = csvids .. resourceType .. "," .. resourceID .. "\n";
		if resourceType == "RESOURCE_WHEAT" then
			self.wheat_ID = resourceID;
		elseif resourceType == "RESOURCE_COW" then
			self.cow_ID = resourceID;
		elseif resourceType == "RESOURCE_DEER" then
			self.deer_ID = resourceID;
		elseif resourceType == "RESOURCE_BANANA" then
			self.banana_ID = resourceID;
		elseif resourceType == "RESOURCE_FISH" then
			self.fish_ID = resourceID;
		elseif resourceType == "RESOURCE_SHEEP" then
			self.sheep_ID = resourceID;
		elseif resourceType == "RESOURCE_STONE" then
			self.stone_ID = resourceID;
		-- Set up Strategic IDs
		elseif resourceType == "RESOURCE_IRON" then
			self.iron_ID = resourceID;
		elseif resourceType == "RESOURCE_HORSE" then
			self.horse_ID = resourceID;
		elseif resourceType == "RESOURCE_COAL" then
			self.coal_ID = resourceID;
		elseif resourceType == "RESOURCE_OIL" then
			self.oil_ID = resourceID;
		elseif resourceType == "RESOURCE_ALUMINUM" then
			self.aluminum_ID = resourceID;
		elseif resourceType == "RESOURCE_URANIUM" then
			self.uranium_ID = resourceID;
		-- Set up Luxury IDs
		elseif resourceType == "RESOURCE_WHALE" then
			self.whale_ID = resourceID;
		elseif resourceType == "RESOURCE_PEARLS" then
			self.pearls_ID = resourceID;
		elseif resourceType == "RESOURCE_IVORY" then
			self.ivory_ID = resourceID;
		elseif resourceType == "RESOURCE_FUR" then
			self.fur_ID = resourceID;
		elseif resourceType == "RESOURCE_SILK" then
			self.silk_ID = resourceID;
		elseif resourceType == "RESOURCE_DYE" then
			self.dye_ID = resourceID;
		elseif resourceType == "RESOURCE_SPICES" then
			self.spices_ID = resourceID;
		elseif resourceType == "RESOURCE_SUGAR" then
			self.sugar_ID = resourceID;
		elseif resourceType == "RESOURCE_COTTON" then
			self.cotton_ID = resourceID;
		elseif resourceType == "RESOURCE_WINE" then
			self.wine_ID = resourceID;
		elseif resourceType == "RESOURCE_INCENSE" then
			self.incense_ID = resourceID;
		elseif resourceType == "RESOURCE_GOLD" then
			self.gold_ID = resourceID;
		elseif resourceType == "RESOURCE_SILVER" then
			self.silver_ID = resourceID;
		elseif resourceType == "RESOURCE_GEMS" then
			self.gems_ID = resourceID;
		elseif resourceType == "RESOURCE_MARBLE" then
			self.marble_ID = resourceID;
		-- Set up Expansion Pack Luxury IDs
		elseif resourceType == "RESOURCE_COPPER" then
			self.copper_ID = resourceID;
		elseif resourceType == "RESOURCE_SALT" then
			self.salt_ID = resourceID;
		elseif resourceType == "RESOURCE_CITRUS" then
			self.citrus_ID = resourceID;
		elseif resourceType == "RESOURCE_TRUFFLES" then
			self.truffles_ID = resourceID;
		elseif resourceType == "RESOURCE_CRAB" then
			self.crab_ID = resourceID;
		elseif resourceType == "RESOURCE_COCOA" then
			self.cocoa_ID = resourceID;
		elseif resourceType == "RESOURCE_BISON" then
			self.bison_ID = resourceID;
		-- Mod Luxury IDs
		elseif resourceType == "RESOURCE_COFFEE" then	-- MOD.Barathor: New
			self.coffee_ID = resourceID;
		elseif resourceType == "RESOURCE_TEA" then		-- MOD.Barathor: New
			self.tea_ID = resourceID;
		elseif resourceType == "RESOURCE_TOBACCO" then	-- MOD.Barathor: New
			self.tobacco_ID = resourceID;
		elseif resourceType == "RESOURCE_AMBER" then	-- MOD.Barathor: New
			self.amber_ID = resourceID;
		elseif resourceType == "RESOURCE_JADE" then		-- MOD.Barathor: New
			self.jade_ID = resourceID;
		elseif resourceType == "RESOURCE_OLIVE" then	-- MOD.Barathor: New
			self.olives_ID = resourceID;
		elseif resourceType == "RESOURCE_PERFUME" then	-- MOD.Barathor: New
			self.perfume_ID = resourceID;
		elseif resourceType == "RESOURCE_CORAL" then	-- MOD.Barathor: New
			self.coral_ID = resourceID;
		elseif resourceType == "RESOURCE_LAPIS" then	-- MOD.Barathor: New
			self.lapis_ID = resourceID;
		-- Even More Resources for Vox Populi (luxuries)
		elseif resourceType == "RESOURCE_LAVENDER" then	-- MOD.HungryForFood: New
			self.lavender_ID = resourceID;
		elseif resourceType == "RESOURCE_OBSIDIAN" then	-- MOD.HungryForFood: New
			self.obsidian_ID = resourceID;
		elseif resourceType == "RESOURCE_PLATINUM" then	-- MOD.HungryForFood: New
			self.platinum_ID = resourceID;
		elseif resourceType == "RESOURCE_POPPY" then	-- MOD.HungryForFood: New
			self.poppy_ID = resourceID;
		elseif resourceType == "RESOURCE_TIN" then		-- MOD.HungryForFood: New
			self.tin_ID = resourceID;
		-- Even More Resources for Vox Populi (bonus)
		elseif resourceType == "RESOURCE_COCONUT" then	-- MOD.HungryForFood: New
			self.coconut_ID = resourceID;
		elseif resourceType == "RESOURCE_HARDWOOD" then	-- MOD.HungryForFood: New
			self.hardwood_ID = resourceID;
		elseif resourceType == "RESOURCE_LEAD" then		-- MOD.HungryForFood: New
			self.lead_ID = resourceID;
		elseif resourceType == "RESOURCE_MAIZE" then	-- MOD.HungryForFood: New
			self.maize_ID = resourceID;
		elseif resourceType == "RESOURCE_PINEAPPLE" then	-- MOD.HungryForFood: New
			self.pineapple_ID = resourceID;
		elseif resourceType == "RESOURCE_POTATO" then	-- MOD.HungryForFood: New
			self.potato_ID = resourceID;
		elseif resourceType == "RESOURCE_RICE" then	-- MOD.HungryForFood: New
			self.rice_ID = resourceID;
		elseif resourceType == "RESOURCE_RUBBER" then	-- MOD.HungryForFood: New
			self.rubber_ID = resourceID;
		elseif resourceType == "RESOURCE_SULFUR" then	-- MOD.HungryForFood: New
			self.sulfur_ID = resourceID;
		elseif resourceType == "RESOURCE_TITANIUM" then	-- MOD.HungryForFood: New
			self.titanium_ID = resourceID;

		-- nova fields --- might have some redundancy with the above

		elseif resourceType == "RESOURCE_PLATINUM" then	-- MOD.HungryForFood: New
			self.platinum_ID = resourceID;
		elseif resourceType == "RESOURCE_PINEAPPLE" then	-- MOD.HungryForFood: New
			self.pineapple_ID = resourceID;
		elseif resourceType == "RESOURCE_POTATO" then	-- MOD.HungryForFood: New
			self.potato_ID = resourceID;
		elseif resourceType == "RESOURCE_RICE" then	-- MOD.HungryForFood: New
			self.rice_ID = resourceID;
		elseif resourceType == "RESOURCE_SULFUR" then	-- MOD.HungryForFood: New
			self.sulfur_ID = resourceID;
		-- Nova: New Luxuries (10 of 15; the other 5 -- PLATINUM, PINEAPPLE, POTATO,
		-- RICE, SULFUR -- share Type names with fields already resolved above and need no new field)
		elseif resourceType == "RESOURCE_BARLEY" then	-- Nova: New
			self.barley_ID = resourceID;
		elseif resourceType == "RESOURCE_BEER" then	-- Nova: New
			self.beer_ID = resourceID;
		elseif resourceType == "RESOURCE_CAVIAR" then	-- Nova: New
			self.caviar_ID = resourceID;
		elseif resourceType == "RESOURCE_CHEESE" then	-- Nova: New
			self.cheese_ID = resourceID;
		elseif resourceType == "RESOURCE_COGNAC" then	-- Nova: New
			self.cognac_ID = resourceID;
		elseif resourceType == "RESOURCE_FEATHERS" then	-- Nova: New
			self.feathers_ID = resourceID;
		elseif resourceType == "RESOURCE_HONEY" then	-- Nova: New
			self.honey_ID = resourceID;
		elseif resourceType == "RESOURCE_LIMESTONE" then	-- Nova: New
			self.limestone_ID = resourceID;
		elseif resourceType == "RESOURCE_RED_CAVIAR" then	-- Nova: New
			self.red_caviar_ID = resourceID;
		elseif resourceType == "RESOURCE_STEEL" then	-- Nova: New
			self.steel_ID = resourceID;
		end

	end

	if self.coral_ID ~= nil then
		self.bModLuxes = true;
	end

	print("########## Resource ID's ##########");
	print(csvids);
end


-- adding more Nova support:
-- bModLuxes should fail and default to Vanilla then add Nova

