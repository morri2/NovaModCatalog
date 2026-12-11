function AssignStartingPlots:CanPlaceCityStateAt(x, y, area_ID, force_it, ignore_collisions)
	-- local Option_cliffs = Map.GetCustomOption(28);
	-- local Option_coast_zone = Map.GetCustomOption(38);
	--Option_tectonic_mounts

	-- local iW, iH = Map.GetGridSize();
	local plot = Map.GetPlot(x, y);
	local area = plot:GetArea()
	local biggest_area = Map.FindBiggestArea(false);
	local iAreaID = biggest_area:GetID();

	if Option_coast_zone ~= 1 then
		if plot:IsCoastalLand(50) == false then
			local coast_dist = GetCoastDistance(x, y)
			if coast_dist ~= -1 and coast_dist <= Option_coast_zone then
				return false
			end
		end
	end

	if Option_tectonic_mounts == 2 then
		local i = xy_to_i(x, y, iW, iH)
		local adj_is = adj_is_cache[i]
		local adj_dead = 0
		local adj2_dead = 0
		for loop, adj_i in ipairs(adj_is) do
			local adj_x, adj_y = i_to_xy(adj_i, iW, iH)
			local adj_plot = Map.GetPlot(adj_x, adj_y)
			if adj_plot == nil then
				adj_dead = adj_dead+1
				adj2_dead = adj2_dead+4
			else
				if adj_plot:GetPlotType() == PlotTypes.PLOT_MOUNTAIN or adj_plot:GetPlotType() == PlotTypes.PLOT_OCEAN then
					adj_dead = adj_dead+1
					adj2_dead = adj2_dead+1
				end

				

			end
		end
		if adj_dead >= 3 then
			return false
		end
	end

	if self.method == 1 then
		if area_ID ~= iAreaID then
			return false
		end
	end

	if area ~= area_ID and area_ID ~= -1 then
		return false
	end
	local plotType = plot:GetPlotType()
	if plotType == PlotTypes.PLOT_OCEAN then
		return false
	end
	if Option_cliffs == 1 then
		if plotType == PlotTypes.PLOT_MOUNTAIN then
			return false
		end
	end
	local terrainType = plot:GetTerrainType()
	if terrainType == TerrainTypes.TERRAIN_SNOW then
		return false
	end
	local featureType = plot:GetFeatureType()
	if featureType == FeatureTypes.FEATURE_OASIS then
		return false
	end
	local plotIndex = y * iW + x + 1;
	if self.cityStateData[plotIndex] > 0 and force_it == false then
		return false
	end
	if self.playerCollisionData[plotIndex] == true and ignore_collisions == false then
		--print("-"); print("City State candidate plot rejected: collided with already-placed civ or City State at", x, y);
		return false
	end
	return true
end

------------------------------------------------------------------------------
-- added functionality to remove flat-desert luxes

function AssignStartingPlots:FixResourceGraphics()

	local rain = Option_rain	-- BETA MOVED THIS OUTSIDE FOR PERFORMANCE
	local remove_desert_lux = Option_remove_desert_lux;
	
	--[[ MOD.Barathor: 
	
		 Hijacked this function and it now fixes many resource types.  Formerly, this function was FixSugarJungles.
		 This function does not adjust terrain types (except when under jungle), so that terrain bands stay intact.
	
		 This allows much greater flexibility when assigning resources to the map. ]]

		 							-- if Option_lake_fish == 2 then
							-- 	if res_plot:IsLake() then
							-- 		Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_FOOD, -1)
							-- 		Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_GOLD, 1)
							-- 	end
							-- end
		 
	-- local iW, iH = Map.GetGridSize()
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			
			local plot = Map.GetPlot(x, y)
			local res_ID = plot:GetResourceType(-1)
			local featureType = plot:GetFeatureType()
			local terrainType = plot:GetTerrainType()
			local plotType = plot:GetPlotType()
			-- local resourceType = plot:GetResourceType();
			
			-- Mined/Quarried Resources

			-- if Option_lake_fish == 2 then
			-- 	if plot:IsLake() and res_ID == GameInfo.Resources.RESOURCE_FISH.ID then
			-- 		Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_FOOD, -1)
			-- 		Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_GOLD, 1)
			-- 	end
			-- end

			if res_ID == self.marble_ID or 
			   res_ID == self.gold_ID or 
			   res_ID == self.silver_ID or 
			   res_ID == self.copper_ID or 
			   res_ID == self.gems_ID or 
			   res_ID == self.salt_ID or 
			   (res_ID == self.lapis_ID and beta_using_lekmod) or 
			   (res_ID == self.jade_ID and beta_using_lekmod) or 
			   (res_ID == self.obsidian_ID and beta_using_lekmod) or
			   (res_ID == self.amber_ID and beta_using_lekmod) or
			   (res_ID == self.platinum_ID and beta_using_nova) or
			   (res_ID == self.sulfur_ID and beta_using_nova) or
			   (res_ID == self.limestone_ID and beta_using_nova) then
			   
				-- If a forest or jungle is present, keep it.  Remove anything else.
				if (featureType ~= FeatureTypes.FEATURE_FOREST) and (featureType ~= FeatureTypes.FEATURE_JUNGLE) then
					plot:SetFeatureType(FeatureTypes.NO_FEATURE, -1)
				end
				-- Always want hills.
				-- plot:SetPlotType(PlotTypes.PLOT_HILLS, false, true)		-- MOD.Barathor: Keep flat mined resources as well.
				
			-- Tree Resources
			elseif res_ID == self.cocoa_ID or 
			       res_ID == self.citrus_ID or 
				   res_ID == self.spices_ID or 
				   res_ID == self.sugar_ID or 
				   res_ID == self.truffles_ID or 
				   res_ID == self.silk_ID or 
				   res_ID == self.dye_ID or 
				   res_ID == self.fur_ID or
				   (red_ID == self.coconut_ID and beta_using_lekmod) or
				   (red_ID == self.rubber_ID and beta_using_lekmod) or
				   (res_ID == self.hardwood_ID and beta_using_lekmod) or
				   res_ID == self.deer_ID or
				   (res_ID == self.pineapple_ID and beta_using_nova) then
				
				if (featureType ~= FeatureTypes.FEATURE_FOREST) then
					plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1)
				elseif (featureType ~= FeatureTypes.FEATURE_JUNGLE) then
					plot:SetFeatureType(FeatureTypes.FEATURE_JUNGLE, -1)
				end
				
				if res_ID == self.fur_ID then
					-- Always want it flat.  The foxes fall into the hills.
					plot:SetPlotType(PlotTypes.PLOT_LAND, false, true)
				end
				
				-- MOD.Barathor: Gets the latitude of the tile to determine jungle eligibility.  Note: I like to use symmetrical latitudes, with an equator the width of two rows, which my map script utilizes.
				local lat = 0
				if (y >= (iH/2)) then
					lat = math.abs((iH/2) - y)/(iH/2)
				else
					lat = math.abs((iH/2) - (y + 1))/(iH/2)
				end
				local AvgJungleRange = 0
				--[[ MOD.Barathor: 
					 Get Rainfall setting to determine appropriate jungle range.
					 Assumed Formula: (jungle percent) / ((jungle percent) * (jungle factor)) = X; Jungle will form from 0.0 to X, decreasing as it gets further.
					 Example: Normal Rainfall: 65 / (65 * 5) = 0.2; Divide by 2 to get the mid range, which we'll use to blend it in.  ]]
				
				if rain == 1 then		
					-- Arid
					AvgJungleRange = 0.08
				elseif rain == 3 then	
					-- Wet
					AvgJungleRange = 0.25
				else					
					-- Normal or Random (Note: I'm currently not sure how to retrieve random, so we'll just use normal for now.)
					AvgJungleRange = 0.12
				end
				
				-- Always want it covered for most tree resources.
				if (featureType == FeatureTypes.FEATURE_MARSH) then
					if res_ID == self.sugar_ID or res_ID == self.spices_ID or res_ID == self.dye_ID or res_ID == self.rubber_ID or res_ID == self.coconut_ID then
						-- Keep it marsh for these resources.
					else
						-- Add some jungle or forest.
						if lat <= AvgJungleRange then
							if res_ID ~= self.deer_ID and res_ID ~= self.fur_ID then
								plot:SetFeatureType(FeatureTypes.FEATURE_JUNGLE, -1)
								plot:SetTerrainType(TerrainTypes.TERRAIN_PLAINS, false, true)
							else
								plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1)
							end
						else
							plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1)
						end	
					end
				else
					-- Add some jungle or forest.
					if lat <= AvgJungleRange then
						if res_ID ~= self.deer_ID and res_ID ~= self.fur_ID then
							plot:SetFeatureType(FeatureTypes.FEATURE_JUNGLE, -1)
							plot:SetTerrainType(TerrainTypes.TERRAIN_PLAINS, false, true)
						else
							plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1)
						end
					else
						plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1)
					end		
				end
				
			-- Open Land Resources
			elseif res_ID == self.incense_ID or 
			       res_ID == self.ivory_ID or 
				   res_ID == self.wine_ID or 
				   res_ID == self.olives_ID or 
				   res_ID == self.coffee_ID or
				   (res_ID == self.tobacco_ID and beta_using_lekmod) or 
				   (res_ID == self.tea_ID and beta_using_lekmod) or 
				   (res_ID == self.perfume_ID and beta_using_lekmod) or 
				   res_ID == self.cotton_ID then
				
				--if res_ID == self.ivory_ID then
					-- Always want it flat.  Other types are fine on hills.
					plot:SetPlotType(PlotTypes.PLOT_LAND, false, true)
				--end				
				
				-- Don't remove flood plains if present for the few that are placed on it, only remove other features, like marsh or any trees.				
				if (featureType ~= FeatureTypes.FEATURE_FLOOD_PLAINS) then	
					plot:SetFeatureType(FeatureTypes.NO_FEATURE, -1)
				end
				
				-- if res_ID == self.incense_ID then
				-- 	-- Because incense is very restricted, it was expanded to look for grass tiles as a final fallback.
				-- 	-- This will help with certain distributions that incense previously didn't work well in, such as assignments to city-states which could be hit or miss.
				-- 	-- Besides jungle placements, this is the only luxury which will change the terrain it's found on.  Plus, plains are mixed in with grass anyway.
				-- 	if terrainType == TerrainTypes.TERRAIN_GRASS then
				-- 		plot:SetTerrainType(TerrainTypes.TERRAIN_PLAINS, false, true)
				-- 	end
				-- 	if terrainType == TerrainTypes.TERRAIN_DESERT and featureType ~= FeatureTypes.FEATURE_FLOOD_PLAINS then
				-- 		print("Naughty Incense Current Check")
				-- 		plot:SetTerrainType(TerrainTypes.TERRAIN_PLAINS, false, true)
				-- 	end
				-- end
			end

			
			featureType = plot:GetFeatureType()
			terrainType = plot:GetTerrainType()
			plotType = plot:GetPlotType()
			if remove_desert_lux == 2 then
				if 	res_ID == self.marble_ID or 
					res_ID == self.gold_ID or 
					res_ID == self.silver_ID or 
					res_ID == self.copper_ID or 
					res_ID == self.gems_ID or 
					res_ID == self.salt_ID or 
					(res_ID == self.lapis_ID and beta_using_lekmod) or 
					(res_ID == self.jade_ID and beta_using_lekmod) or 
					(res_ID == self.obsidian_ID and beta_using_lekmod) or
					(res_ID == self.amber_ID and beta_using_lekmod) or

					res_ID == self.cocoa_ID or 
					res_ID == self.citrus_ID or 
					res_ID == self.spices_ID or 
					res_ID == self.sugar_ID or 
					res_ID == self.truffles_ID or 
					res_ID == self.silk_ID or 
					res_ID == self.dye_ID or 
					res_ID == self.fur_ID or
					(red_ID == self.coconut_ID and beta_using_lekmod) or
					(red_ID == self.rubber_ID and beta_using_lekmod) or
					(res_ID == self.hardwood_ID and beta_using_lekmod) or
					res_ID == self.deer_ID or

					res_ID == self.incense_ID or 
					res_ID == self.ivory_ID or 
					res_ID == self.wine_ID or 
					res_ID == self.olives_ID or 
					(res_ID == self.coffee_ID and beta_using_lekmod) or
					(res_ID == self.tobacco_ID and beta_using_lekmod) or 
					(res_ID == self.tea_ID and beta_using_lekmod) or 
					(res_ID == self.perfume_ID and beta_using_lekmod) or 
					res_ID == self.cotton_ID or
					
					(res_ID == self.beer_ID and beta_using_nova) or
					(res_ID == self.honey_ID and beta_using_nova) or
					(res_ID == self.cognac_ID and beta_using_nova) or
					(res_ID == self.cheese_ID and beta_using_nova) or
					(res_ID == self.rice_ID and beta_using_nova) or
					(res_ID == self.steel_ID and beta_using_nova) or
					(res_ID == self.platinum_ID and beta_using_nova) or
					(res_ID == self.sulfur_ID and beta_using_nova) or
					(res_ID == self.potato_ID and beta_using_nova) or
					(res_ID == self.barley_ID and beta_using_nova) or
					(res_ID == self.pineapple_ID and beta_using_nova) or
					(res_ID == self.limestone_ID and beta_using_nova) or
					(res_ID == self.feathers_ID and beta_using_nova) or
					(res_ID == self.caviar_ID and beta_using_nova) or
					(res_ID == self.red_caviar_ID and beta_using_nova) then

						if terrainType == TerrainTypes.TERRAIN_DESERT and featureType ~= FeatureTypes.FEATURE_FLOOD_PLAINS and plotType ~= PlotTypes.PLOT_HILLS then
							plot:SetTerrainType(TerrainTypes.TERRAIN_PLAINS, false, true)
							-- plot:SetOwner(63, -1)
							-- plot:SetPlotType(PlotTypes.PLOT_MOUNTAIN)
							-- plot:SetFeatureType(FeatureTypes.FEATURE_FALLOUT)
							-- print("HIT BARB")
							-- plot:SetImprovementType(GameInfo.Improvements.IMPROVEMENT_BARBARIAN_CAMP.ID)
							-- Barbarians:DoCampActivationNotice(plot)
							-- local barbPlayer = Players[63]
							-- local barbCity = barbPlayer:InitCity(x, y);
							-- local GDR = barbPlayer:InitUnit(23, x,y);
							-- GDR:DomainCargo();
							-- local gun_unit = barbPlayer:InitUnit(43, x, y);
							-- gun_unit:SetMoves(0);
							-- barbPlayer:InitUnit(43, x, y)
							-- barbPlayer:InitCity(x, y)
							-- for id, player in pairs(Players) do
							-- 	-- Events.GameMessageChat(63, id, "YOUR DESERT LUX IS OURS!!!")
							-- 	player:AddNotification(NotificationTypes.NOTIFICATION_GENERIC, "YOUR LAND IS OURS", "BARB ANNOUNCEMENT")
							-- end
							
						end
				end
			end
		end
	end
	--[[
	-- Sugar could not be made to look good in both jungle and open/marsh at the same time.
	-- Jon and I decided the best workaround would be to turn any Sugar/Jungle in to Marsh.
	local iW, iH = Map.GetGridSize()
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local plot = Map.GetPlot(x, y)
			if plot:GetResourceType(-1) == self.sugar_ID then
				local featureType = plot:GetFeatureType();
				if featureType == FeatureTypes.FEATURE_JUNGLE then
					local plotType = plot:GetPlotType()
					if plotType ~= PlotTypes.PLOT_LAND then
						plot:SetPlotType(PlotTypes.PLOT_LAND, false, true)
					end
					plot:SetFeatureType(FeatureTypes.FEATURE_MARSH, -1)
					plot:SetTerrainType(TerrainTypes.TERRAIN_GRASS, false, true)
					--
					--print("-"); print("Fixed a Sugar/Jungle at plot", x, y);
				end
			end
		end
	end
	--]]
end

-- added smart lux option to place luxes in "real" player territories

function AssignStartingPlots:GenerateLuxuryPlotListsInRegion(region_number, smart_lux, smart_plots)
	-- local iW, iH = Map.GetGridSize();
	-- This function groups a region's plots in to lists, for Luxury resource assignment.
	local region_data_table = self.regionData[region_number];
	local iWestX = region_data_table[1];
	local iSouthY = region_data_table[2];
	local iWidth = region_data_table[3];
	local iHeight = region_data_table[4];
	local iAreaID = region_data_table[5];
	local region_area_object;
	if iAreaID ~= -1 then
		region_area_object = Map.GetArea(iAreaID);
	end

	local region_coast, region_marsh, region_flood_plains, region_tundra_flat_including_forests = {}, {}, {}, {};
	local region_hills_open, region_hills_covered, region_hills_jungle, region_hills_forest = {}, {}, {}, {};
	local region_desert_flat_no_feature, region_plains_flat_no_feature, region_jungle_flat = {}, {}, {};
	local region_forest_flat, region_forest_flat_but_not_tundra = {}, {};
	local region_dry_grass_flat_no_feature, region_fresh_water_grass_flat_no_feature = {}, {};
	local region_dry_plains_flat_no_feature, region_fresh_water_plains_flat_no_feature = {}, {};								-- MOD.Barathor: New
	local region_desert_or_tundra_flat_no_feature, region_grass_flat_no_feature = {}, {};										-- MOD.Barathor: New
	local region_tundra_flat_no_feature, region_tundra_flat_forest = {}, {};													-- MOD.Barathor: New
	local region_hills_open_no_tundra, region_hills_open_no_desert, region_hills_open_no_tundra_no_desert = {}, {}, {};			-- MOD.Barathor: New
	local region_hills_open_no_grass, region_hills_open_no_grass_no_tundra, region_hills_covered_no_tundra = {}, {}, {};		-- MOD.Barathor: New
	local region_hills_covered_no_grass, region_hills_covered_no_grass_no_tundra, region_flat_covered = {}, {}, {};				-- MOD.Barathor: New
	local region_flat_covered_no_grass, region_flat_covered_no_tundra, region_flat_covered_no_grass_no_tundra = {}, {}, {};		-- MOD.Barathor: New
	local region_flat_open, region_flat_open_no_grass_no_plains, region_flat_open_no_tundra_no_desert = {}, {}, {};				-- MOD.Barathor: New
	local region_flat_open_no_desert, region_flat_desert_including_flood, region_hills_open_no_grass_no_plains = {}, {}, {};	-- MOD.Barathor: New

	-- Iterate through the region's plots, building the fifteen lists defined above.
	if smart_lux then
		print("USING SMART LUX")
		for plotLoop, plot in ipairs(smart_plots) do
			local x = plot:GetX()
			local y = plot:GetY()
			local plotIndex = y * iW + x + 1;
			-- local plot = Map.GetPlot(x, y);
			local area_of_plot = plot:GetArea();
			-- get plot info
			local plotType = plot:GetPlotType()
			local terrainType = plot:GetTerrainType()
			local featureType = plot:GetFeatureType()
			--
			if plotType == PlotTypes.PLOT_OCEAN then
				if terrainType == TerrainTypes.TERRAIN_COAST then
					if plot:IsLake() == false then
						if featureType ~= self.feature_atoll and featureType ~= FeatureTypes.FEATURE_ICE then
							if iAreaID == -1 then
								if plot:IsAdjacentToLand() then
									table.insert(region_coast, plotIndex);
								end
							else
								if plot:IsAdjacentToArea(region_area_object) then
									table.insert(region_coast, plotIndex);
								end
							end
						end
					end
				end
			elseif plotType == PlotTypes.PLOT_HILLS and terrainType ~= TerrainTypes.TERRAIN_SNOW then
				if featureType == FeatureTypes.NO_FEATURE then
					table.insert(region_hills_open, plotIndex);
					if terrainType == TerrainTypes.TERRAIN_TUNDRA then								-- MOD.Barathor: New Condition
						table.insert(region_hills_open_no_desert, plotIndex);						-- MOD.Barathor: New
						table.insert(region_hills_open_no_grass, plotIndex);						-- MOD.Barathor: New
						table.insert(region_hills_open_no_grass_no_plains, plotIndex);				-- MOD.Barathor: New
					elseif terrainType == TerrainTypes.TERRAIN_DESERT then
						table.insert(region_hills_open_no_tundra, plotIndex);						-- MOD.Barathor: New
						table.insert(region_hills_open_no_grass, plotIndex);						-- MOD.Barathor: New
						table.insert(region_hills_open_no_grass_no_tundra, plotIndex);				-- MOD.Barathor: New
						table.insert(region_hills_open_no_grass_no_plains, plotIndex);				-- MOD.Barathor: New
					elseif terrainType == TerrainTypes.TERRAIN_PLAINS then
						table.insert(region_hills_open_no_tundra, plotIndex);						-- MOD.Barathor: New
						table.insert(region_hills_open_no_desert, plotIndex);						-- MOD.Barathor: New
						table.insert(region_hills_open_no_grass, plotIndex);						-- MOD.Barathor: New
						table.insert(region_hills_open_no_grass_no_tundra, plotIndex);				-- MOD.Barathor: New
						table.insert(region_hills_open_no_tundra_no_desert, plotIndex);				-- MOD.Barathor: New
					elseif terrainType == TerrainTypes.TERRAIN_GRASS then
						table.insert(region_hills_open_no_tundra, plotIndex);						-- MOD.Barathor: New
						table.insert(region_hills_open_no_desert, plotIndex);						-- MOD.Barathor: New
						table.insert(region_hills_open_no_tundra_no_desert, plotIndex);				-- MOD.Barathor: New
					end
				elseif featureType == FeatureTypes.FEATURE_JUNGLE then		
					table.insert(region_hills_jungle, plotIndex);
					table.insert(region_hills_covered, plotIndex);
					if terrainType == TerrainTypes.TERRAIN_PLAINS then								-- MOD.Barathor: New Condition
						table.insert(region_hills_covered_no_tundra, plotIndex);					-- MOD.Barathor: New
						table.insert(region_hills_covered_no_grass, plotIndex);						-- MOD.Barathor: New
						table.insert(region_hills_covered_no_grass_no_tundra, plotIndex);			-- MOD.Barathor: New
					elseif terrainType == TerrainTypes.TERRAIN_GRASS then
						table.insert(region_hills_covered_no_tundra, plotIndex);					-- MOD.Barathor: New
					end
				elseif featureType == FeatureTypes.FEATURE_FOREST then		
					table.insert(region_hills_forest, plotIndex);
					table.insert(region_hills_covered, plotIndex);
					if terrainType == TerrainTypes.TERRAIN_TUNDRA then
						table.insert(region_hills_covered_no_grass, plotIndex);						-- MOD.Barathor: New
					elseif terrainType == TerrainTypes.TERRAIN_PLAINS then							-- MOD.Barathor: New Condition
						table.insert(region_hills_covered_no_tundra, plotIndex);					-- MOD.Barathor: New
						table.insert(region_hills_covered_no_grass, plotIndex);						-- MOD.Barathor: New
						table.insert(region_hills_covered_no_grass_no_tundra, plotIndex);			-- MOD.Barathor: New
					elseif terrainType == TerrainTypes.TERRAIN_GRASS then							-- MOD.Barathor: New Condition
						table.insert(region_hills_covered_no_tundra, plotIndex);					-- MOD.Barathor: New
					end
				end
			elseif plotType == PlotTypes.PLOT_LAND then
				if featureType == FeatureTypes.NO_FEATURE then
					if terrainType == TerrainTypes.TERRAIN_TUNDRA then
						table.insert(region_tundra_flat_no_feature, plotIndex);						-- MOD.Barathor: New
						table.insert(region_desert_or_tundra_flat_no_feature, plotIndex);			-- MOD.Barathor: New
						table.insert(region_tundra_flat_including_forests, plotIndex);
						table.insert(region_flat_open, plotIndex);									-- MOD.Barathor: New
						table.insert(region_flat_open_no_desert, plotIndex);						-- MOD.Barathor: New
						table.insert(region_flat_open_no_grass_no_plains, plotIndex);				-- MOD.Barathor: New
					elseif terrainType == TerrainTypes.TERRAIN_DESERT then
						table.insert(region_desert_flat_no_feature, plotIndex);
						table.insert(region_desert_or_tundra_flat_no_feature, plotIndex);			-- MOD.Barathor: New
						table.insert(region_flat_open, plotIndex);									-- MOD.Barathor: New
						table.insert(region_flat_open_no_grass_no_plains, plotIndex);				-- MOD.Barathor: New
						table.insert(region_flat_desert_including_flood, plotIndex);				-- MOD.Barathor: New
					elseif terrainType == TerrainTypes.TERRAIN_PLAINS then
						table.insert(region_plains_flat_no_feature, plotIndex);
						table.insert(region_flat_open_no_desert, plotIndex);						-- MOD.Barathor: New
						table.insert(region_flat_open, plotIndex);									-- MOD.Barathor: New
						table.insert(region_flat_open_no_tundra_no_desert, plotIndex);				-- MOD.Barathor: New
						if plot:IsFreshWater() then													-- MOD.Barathor: New Condition -- fresh water check
							table.insert(region_fresh_water_plains_flat_no_feature, plotIndex);		-- MOD.Barathor: New
						else
							table.insert(region_dry_plains_flat_no_feature, plotIndex);				-- MOD.Barathor: New
						end
					elseif terrainType == TerrainTypes.TERRAIN_GRASS then
						table.insert(region_grass_flat_no_feature, plotIndex);						-- MOD.Barathor: New
						table.insert(region_flat_open_no_desert, plotIndex);						-- MOD.Barathor: New
						table.insert(region_flat_open, plotIndex);									-- MOD.Barathor: New
						table.insert(region_flat_open_no_tundra_no_desert, plotIndex);				-- MOD.Barathor: New
						if plot:IsFreshWater() then
							table.insert(region_fresh_water_grass_flat_no_feature, plotIndex);
						else
							table.insert(region_dry_grass_flat_no_feature, plotIndex);
						end
					end
				elseif featureType == FeatureTypes.FEATURE_MARSH then		
					table.insert(region_marsh, plotIndex);
				elseif featureType == FeatureTypes.FEATURE_FLOOD_PLAINS then		
					table.insert(region_flood_plains, plotIndex);
					table.insert(region_flat_desert_including_flood, plotIndex);					-- MOD.Barathor: New
				elseif featureType == FeatureTypes.FEATURE_JUNGLE then		
					table.insert(region_jungle_flat, plotIndex);
					if terrainType == TerrainTypes.TERRAIN_PLAINS then								-- MOD.Barathor: New Condition
						table.insert(region_flat_covered_no_tundra, plotIndex);						-- MOD.Barathor: New
						table.insert(region_flat_covered_no_grass, plotIndex);						-- MOD.Barathor: New
						table.insert(region_flat_covered_no_grass_no_tundra, plotIndex);			-- MOD.Barathor: New
					elseif terrainType == TerrainTypes.TERRAIN_GRASS then
						table.insert(region_flat_covered_no_tundra, plotIndex);						-- MOD.Barathor: New
					end
				elseif featureType == FeatureTypes.FEATURE_FOREST then		
					table.insert(region_forest_flat, plotIndex);
					if terrainType == TerrainTypes.TERRAIN_TUNDRA then
						table.insert(region_tundra_flat_including_forests, plotIndex);

						table.insert(region_tundra_flat_forest, plotIndex);							-- MOD.Barathor: New
						table.insert(region_flat_covered_no_grass, plotIndex);						-- MOD.Barathor: New
					elseif terrainType == TerrainTypes.TERRAIN_PLAINS then
						table.insert(region_forest_flat_but_not_tundra, plotIndex);
						table.insert(region_flat_covered_no_tundra, plotIndex);						-- MOD.Barathor: New
						table.insert(region_flat_covered_no_grass_no_tundra, plotIndex);			-- MOD.Barathor: New
						table.insert(region_flat_covered_no_grass, plotIndex);						-- MOD.Barathor: New
					elseif terrainType == TerrainTypes.TERRAIN_GRASS then
						table.insert(region_forest_flat_but_not_tundra, plotIndex);
						table.insert(region_flat_covered_no_tundra, plotIndex);						-- MOD.Barathor: New
					end
				end
			end
		end
	else
		for region_loop_y = 0, iHeight - 1 do
			for region_loop_x = 0, iWidth - 1 do
				local x = (region_loop_x + iWestX) % iW;
				local y = (region_loop_y + iSouthY) % iH;
				local plotIndex = y * iW + x + 1;
				local plot = Map.GetPlot(x, y);
				local area_of_plot = plot:GetArea();
				-- get plot info
				local plotType = plot:GetPlotType()
				local terrainType = plot:GetTerrainType()
				local featureType = plot:GetFeatureType()
				--
				if plotType == PlotTypes.PLOT_OCEAN then
					if terrainType == TerrainTypes.TERRAIN_COAST then
						if plot:IsLake() == false then
							if featureType ~= self.feature_atoll and featureType ~= FeatureTypes.FEATURE_ICE then
								if iAreaID == -1 then
									if plot:IsAdjacentToLand() then
										table.insert(region_coast, plotIndex);
									end
								else
									if plot:IsAdjacentToArea(region_area_object) then
										table.insert(region_coast, plotIndex);
									end
								end
							end
						end
					end
				elseif plotType == PlotTypes.PLOT_HILLS and terrainType ~= TerrainTypes.TERRAIN_SNOW then
					if featureType == FeatureTypes.NO_FEATURE then
						table.insert(region_hills_open, plotIndex);
						if terrainType == TerrainTypes.TERRAIN_TUNDRA then								-- MOD.Barathor: New Condition
							table.insert(region_hills_open_no_desert, plotIndex);						-- MOD.Barathor: New
							table.insert(region_hills_open_no_grass, plotIndex);						-- MOD.Barathor: New
							table.insert(region_hills_open_no_grass_no_plains, plotIndex);				-- MOD.Barathor: New
						elseif terrainType == TerrainTypes.TERRAIN_DESERT then
							table.insert(region_hills_open_no_tundra, plotIndex);						-- MOD.Barathor: New
							table.insert(region_hills_open_no_grass, plotIndex);						-- MOD.Barathor: New
							table.insert(region_hills_open_no_grass_no_tundra, plotIndex);				-- MOD.Barathor: New
							table.insert(region_hills_open_no_grass_no_plains, plotIndex);				-- MOD.Barathor: New
						elseif terrainType == TerrainTypes.TERRAIN_PLAINS then
							table.insert(region_hills_open_no_tundra, plotIndex);						-- MOD.Barathor: New
							table.insert(region_hills_open_no_desert, plotIndex);						-- MOD.Barathor: New
							table.insert(region_hills_open_no_grass, plotIndex);						-- MOD.Barathor: New
							table.insert(region_hills_open_no_grass_no_tundra, plotIndex);				-- MOD.Barathor: New
							table.insert(region_hills_open_no_tundra_no_desert, plotIndex);				-- MOD.Barathor: New
						elseif terrainType == TerrainTypes.TERRAIN_GRASS then
							table.insert(region_hills_open_no_tundra, plotIndex);						-- MOD.Barathor: New
							table.insert(region_hills_open_no_desert, plotIndex);						-- MOD.Barathor: New
							table.insert(region_hills_open_no_tundra_no_desert, plotIndex);				-- MOD.Barathor: New
						end
					elseif featureType == FeatureTypes.FEATURE_JUNGLE then		
						table.insert(region_hills_jungle, plotIndex);
						table.insert(region_hills_covered, plotIndex);
						if terrainType == TerrainTypes.TERRAIN_PLAINS then								-- MOD.Barathor: New Condition
							table.insert(region_hills_covered_no_tundra, plotIndex);					-- MOD.Barathor: New
							table.insert(region_hills_covered_no_grass, plotIndex);						-- MOD.Barathor: New
							table.insert(region_hills_covered_no_grass_no_tundra, plotIndex);			-- MOD.Barathor: New
						elseif terrainType == TerrainTypes.TERRAIN_GRASS then
							table.insert(region_hills_covered_no_tundra, plotIndex);					-- MOD.Barathor: New
						end
					elseif featureType == FeatureTypes.FEATURE_FOREST then		
						table.insert(region_hills_forest, plotIndex);
						table.insert(region_hills_covered, plotIndex);
						if terrainType == TerrainTypes.TERRAIN_TUNDRA then
							table.insert(region_hills_covered_no_grass, plotIndex);						-- MOD.Barathor: New
						elseif terrainType == TerrainTypes.TERRAIN_PLAINS then							-- MOD.Barathor: New Condition
							table.insert(region_hills_covered_no_tundra, plotIndex);					-- MOD.Barathor: New
							table.insert(region_hills_covered_no_grass, plotIndex);						-- MOD.Barathor: New
							table.insert(region_hills_covered_no_grass_no_tundra, plotIndex);			-- MOD.Barathor: New
						elseif terrainType == TerrainTypes.TERRAIN_GRASS then							-- MOD.Barathor: New Condition
							table.insert(region_hills_covered_no_tundra, plotIndex);					-- MOD.Barathor: New
						end
					end
				elseif plotType == PlotTypes.PLOT_LAND then
					if featureType == FeatureTypes.NO_FEATURE then
						if terrainType == TerrainTypes.TERRAIN_TUNDRA then
							table.insert(region_tundra_flat_no_feature, plotIndex);						-- MOD.Barathor: New
							table.insert(region_desert_or_tundra_flat_no_feature, plotIndex);			-- MOD.Barathor: New
							table.insert(region_tundra_flat_including_forests, plotIndex);
							table.insert(region_flat_open, plotIndex);									-- MOD.Barathor: New
							table.insert(region_flat_open_no_desert, plotIndex);						-- MOD.Barathor: New
							table.insert(region_flat_open_no_grass_no_plains, plotIndex);				-- MOD.Barathor: New
						elseif terrainType == TerrainTypes.TERRAIN_DESERT then
							table.insert(region_desert_flat_no_feature, plotIndex);
							table.insert(region_desert_or_tundra_flat_no_feature, plotIndex);			-- MOD.Barathor: New
							table.insert(region_flat_open, plotIndex);									-- MOD.Barathor: New
							table.insert(region_flat_open_no_grass_no_plains, plotIndex);				-- MOD.Barathor: New
							table.insert(region_flat_desert_including_flood, plotIndex);				-- MOD.Barathor: New
						elseif terrainType == TerrainTypes.TERRAIN_PLAINS then
							table.insert(region_plains_flat_no_feature, plotIndex);
							table.insert(region_flat_open_no_desert, plotIndex);						-- MOD.Barathor: New
							table.insert(region_flat_open, plotIndex);									-- MOD.Barathor: New
							table.insert(region_flat_open_no_tundra_no_desert, plotIndex);				-- MOD.Barathor: New
							if plot:IsFreshWater() then													-- MOD.Barathor: New Condition -- fresh water check
								table.insert(region_fresh_water_plains_flat_no_feature, plotIndex);		-- MOD.Barathor: New
							else
								table.insert(region_dry_plains_flat_no_feature, plotIndex);				-- MOD.Barathor: New
							end
						elseif terrainType == TerrainTypes.TERRAIN_GRASS then
							table.insert(region_grass_flat_no_feature, plotIndex);						-- MOD.Barathor: New
							table.insert(region_flat_open_no_desert, plotIndex);						-- MOD.Barathor: New
							table.insert(region_flat_open, plotIndex);									-- MOD.Barathor: New
							table.insert(region_flat_open_no_tundra_no_desert, plotIndex);				-- MOD.Barathor: New
							if plot:IsFreshWater() then
								table.insert(region_fresh_water_grass_flat_no_feature, plotIndex);
							else
								table.insert(region_dry_grass_flat_no_feature, plotIndex);
							end
						end
					elseif featureType == FeatureTypes.FEATURE_MARSH then		
						table.insert(region_marsh, plotIndex);
					elseif featureType == FeatureTypes.FEATURE_FLOOD_PLAINS then		
						table.insert(region_flood_plains, plotIndex);
						table.insert(region_flat_desert_including_flood, plotIndex);					-- MOD.Barathor: New
					elseif featureType == FeatureTypes.FEATURE_JUNGLE then		
						table.insert(region_jungle_flat, plotIndex);
						if terrainType == TerrainTypes.TERRAIN_PLAINS then								-- MOD.Barathor: New Condition
							table.insert(region_flat_covered_no_tundra, plotIndex);						-- MOD.Barathor: New
							table.insert(region_flat_covered_no_grass, plotIndex);						-- MOD.Barathor: New
							table.insert(region_flat_covered_no_grass_no_tundra, plotIndex);			-- MOD.Barathor: New
						elseif terrainType == TerrainTypes.TERRAIN_GRASS then
							table.insert(region_flat_covered_no_tundra, plotIndex);						-- MOD.Barathor: New
						end
					elseif featureType == FeatureTypes.FEATURE_FOREST then		
						table.insert(region_forest_flat, plotIndex);
						if terrainType == TerrainTypes.TERRAIN_TUNDRA then
							table.insert(region_tundra_flat_including_forests, plotIndex);

							table.insert(region_tundra_flat_forest, plotIndex);							-- MOD.Barathor: New
							table.insert(region_flat_covered_no_grass, plotIndex);						-- MOD.Barathor: New
						elseif terrainType == TerrainTypes.TERRAIN_PLAINS then
							table.insert(region_forest_flat_but_not_tundra, plotIndex);
							table.insert(region_flat_covered_no_tundra, plotIndex);						-- MOD.Barathor: New
							table.insert(region_flat_covered_no_grass_no_tundra, plotIndex);			-- MOD.Barathor: New
							table.insert(region_flat_covered_no_grass, plotIndex);						-- MOD.Barathor: New
						elseif terrainType == TerrainTypes.TERRAIN_GRASS then
							table.insert(region_forest_flat_but_not_tundra, plotIndex);
							table.insert(region_flat_covered_no_tundra, plotIndex);						-- MOD.Barathor: New
						end
					end
				end
			end
		end
	end
	
	-- Luxury Plot Lists
	local results_table = {
	region_coast, -- (Coast next to land)		-- 1
	region_marsh,								-- 2
	region_flood_plains,						-- 3
	region_hills_open,							-- 4
	region_hills_covered,						-- 5
	region_hills_jungle,						-- 6
	region_hills_forest,						-- 7
	region_jungle_flat,							-- 8
	region_forest_flat,							-- 9
	region_desert_flat_no_feature,				-- 10
	region_plains_flat_no_feature,				-- 11			
	region_dry_grass_flat_no_feature,			-- 12
	region_fresh_water_grass_flat_no_feature,	-- 13
	region_tundra_flat_including_forests,		-- 14
	region_forest_flat_but_not_tundra,			-- 15
	region_grass_flat_no_feature,				-- 16	-- MOD.Barathor: New
	region_tundra_flat_no_feature,				-- 17	-- MOD.Barathor: New
	region_dry_plains_flat_no_feature,			-- 18	-- MOD.Barathor: New
	region_fresh_water_plains_flat_no_feature,	-- 19	-- MOD.Barathor: New
	region_desert_or_tundra_flat_no_feature,	-- 20	-- MOD.Barathor: New
	region_tundra_flat_forest,					-- 21	-- MOD.Barathor: New
	region_hills_open_no_tundra,				-- 22	-- MOD.Barathor: New
	region_hills_open_no_desert,				-- 23	-- MOD.Barathor: New
	region_hills_open_no_tundra_no_desert,		-- 24	-- MOD.Barathor: New
	region_hills_open_no_grass,					-- 25	-- MOD.Barathor: New
	region_hills_open_no_grass_no_tundra,		-- 26   -- MOD.Barathor: New
	region_hills_open_no_grass_no_plains,		-- 27   -- MOD.Barathor: New
	region_hills_covered_no_tundra,				-- 28	-- MOD.Barathor: New
	region_hills_covered_no_grass,				-- 29	-- MOD.Barathor: New
	region_hills_covered_no_grass_no_tundra,	-- 30	-- MOD.Barathor: New
	region_flat_covered,						-- 31	-- MOD.Barathor: New
	region_flat_covered_no_grass,				-- 32	-- MOD.Barathor: New
	region_flat_covered_no_tundra,				-- 33	-- MOD.Barathor: New
	region_flat_covered_no_grass_no_tundra,		-- 34	-- MOD.Barathor: New
	region_flat_open,							-- 35	-- MOD.Barathor: New
	region_flat_open_no_grass_no_plains,		-- 36	-- MOD.Barathor: New
	region_flat_open_no_tundra_no_desert,		-- 37	-- MOD.Barathor: New
	region_flat_open_no_desert,					-- 38	-- MOD.Barathor: New
	region_flat_desert_including_flood,			-- 39	-- MOD.Barathor: New
	};
	return results_table
end

-- added smart lux functionality to place luxes in players "real" territory
-- added option to increase secondary copies for SP

function AssignStartingPlots:PlaceLuxuries()

	-- local Option_double_secondary = Map.GetCustomOption(39);
	-- local Option_smart_lux = Map.GetCustomOption(46);

	-- This function is dependent upon AssignLuxuryRoles() and PlaceCityStates() having been executed first.
	-- local iW, iH = Map.GetGridSize();
	-- Place Luxuries at civ start locations.
	local used_randoms_as_secondaries =	table.fill(false, 99);

	for loop, reg_data in ipairs(self.regions_sorted_by_type) do
		local region_number = reg_data[1];
		local this_region_luxury = reg_data[2];
		local x = self.startingPlots[region_number][1];
		local y = self.startingPlots[region_number][2];
		print("-"); print("Attempting to place Luxury#", this_region_luxury, "at start plot", x, y, "in Region#", region_number);
		-- Determine number to place at the start location
		local iNumToPlace = 2;	-- MOD.Barathor: Updated -- original = 1 -- Most times, 2 of the initial type are placed at the start anyway, because of the old fertility checks below.  This will make it consistent.
		if self.start_locations == 1 or self.start_locations == 2 then -- Legendary Start
			iNumToPlace = 3;	-- MOD.Barathor: Updated -- original = 2
		end
		-- MOD.Barathor: Disabled -- These aren't very useful and almost always trigger.  Plus, there's better ways to increase habitability than to assign more luxuries (which is just more gold, in most cases).
		--[[
		if self.regionData[region_number][8] < 2.5 then -- Low fertility per region rectangle plot, add a lux.
			print("-"); print("Region#", region_number, "has low rectangle fertility, giving it an extra Luxury at start plot.");
			iNumToPlace = iNumToPlace + 1;
			self.luxury_low_fert_compensation[this_region_luxury] = self.luxury_low_fert_compensation[this_region_luxury] + 1;
			self.region_low_fert_compensation[region_number] = self.region_low_fert_compensation[region_number] + 1;
		end
		if self.regionData[region_number][6] / self.regionTerrainCounts[region_number][2] < 4 then -- Low fertility per land plot.
			print("-"); print("Region#", region_number, "has low per-plot fertility, giving it an extra Luxury at start plot.");
			iNumToPlace = iNumToPlace + 1;
			self.luxury_low_fert_compensation[this_region_luxury] = self.luxury_low_fert_compensation[this_region_luxury] + 1;
			self.region_low_fert_compensation[region_number] = self.region_low_fert_compensation[region_number] + 1;
		end
		]]--
		-- Obtain plot lists appropriate to this luxury type.
		local primary, secondary, tertiary, quaternary, quinary, senary, luxury_plot_lists, shuf_list;					-- MOD.Barathor: New -- added a quinary and senary list
		primary, secondary, tertiary, quaternary, quinary, senary = self:GetIndicesForLuxuryType(this_region_luxury);	-- MOD.Barathor: New -- added a quinary and senary list

		-- First pass, checking only first two rings with a 50% ratio.
		luxury_plot_lists = self:GenerateLuxuryPlotListsAtCitySite(x, y, 2, false)
		shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[primary])
		local iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumToPlace, 0.5, -1, 0, 0, shuf_list);
		if iNumLeftToPlace > 0 and secondary > 0 then
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[secondary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumLeftToPlace, 0.5, -1, 0, 0, shuf_list);
		end
		if iNumLeftToPlace > 0 and tertiary > 0 then
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[tertiary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumLeftToPlace, 0.5, -1, 0, 0, shuf_list);
		end
		if iNumLeftToPlace > 0 and quaternary > 0 then
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quaternary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumLeftToPlace, 0.5, -1, 0, 0, shuf_list);
		end
		if iNumLeftToPlace > 0 and quinary > 0 then		-- MOD.Barathor: New -- added a quinary list
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quinary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumLeftToPlace, 0.5, -1, 0, 0, shuf_list);
		end
		if iNumLeftToPlace > 0 and senary > 0 then		-- MOD.Barathor: New -- added a senary list
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[senary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumLeftToPlace, 0.5, -1, 0, 0, shuf_list);
		end

		if iNumLeftToPlace > 0 then
			-- Second pass, checking three rings with a 100% ratio.
			luxury_plot_lists = self:GenerateLuxuryPlotListsAtCitySite(x, y, 3, false)
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[primary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumLeftToPlace, 1, -1, 0, 0, shuf_list);
			if iNumLeftToPlace > 0 and secondary > 0 then
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[secondary])
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumLeftToPlace, 1, -1, 0, 0, shuf_list);
			end
			if iNumLeftToPlace > 0 and tertiary > 0 then
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[tertiary])
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumLeftToPlace, 1, -1, 0, 0, shuf_list);
			end
			if iNumLeftToPlace > 0 and quaternary > 0 then
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quaternary])
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumLeftToPlace, 1, -1, 0, 0, shuf_list);
			end
			if iNumLeftToPlace > 0 and quinary > 0 then		-- MOD.Barathor: New -- added a quinary list
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quinary])
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumLeftToPlace, 1, -1, 0, 0, shuf_list);
			end
			if iNumLeftToPlace > 0 and senary > 0 then		-- MOD.Barathor: New -- added a senary list
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[senary])
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(this_region_luxury, 1, iNumLeftToPlace, 1, -1, 0, 0, shuf_list);
			end
		end

		if iNumLeftToPlace > 0 then
			-- If we haven't been able to place all of this lux type at the start, it CAN be placed
			-- in the region somewhere. Subtract remainder from this region's compensation, so that the
			-- regional process, later, will attempt to place this remainder somewhere in the region.
			self.luxury_low_fert_compensation[this_region_luxury] = self.luxury_low_fert_compensation[this_region_luxury] - iNumLeftToPlace;
			self.region_low_fert_compensation[region_number] = self.region_low_fert_compensation[region_number] - iNumLeftToPlace;
		end

		if iNumLeftToPlace > 0 and self.iNumTypesRandom > 0 then
			-- We'll attempt to place one source of a Luxury type assigned to random distribution.
			local randoms_to_place = 1;
			for loop, random_res in ipairs(self.resourceIDs_assigned_to_random) do

				primary, secondary, tertiary, quaternary, quinary, senary = self:GetIndicesForLuxuryType(random_res);	-- MOD.Barathor: New -- added a quinary and senary list
				if randoms_to_place > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[primary])
					randoms_to_place = self:PlaceSpecificNumberOfResources(random_res, 1, 1, 1, -1, 0, 0, shuf_list);
				end
				if randoms_to_place > 0 and secondary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[secondary])
					randoms_to_place = self:PlaceSpecificNumberOfResources(random_res, 1, 1, 1, -1, 0, 0, shuf_list);
				end
				if randoms_to_place > 0 and tertiary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[tertiary])
					randoms_to_place = self:PlaceSpecificNumberOfResources(random_res, 1, 1, 1, -1, 0, 0, shuf_list);
				end
				if randoms_to_place > 0 and quaternary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quaternary])
					randoms_to_place = self:PlaceSpecificNumberOfResources(random_res, 1, 1, 1, -1, 0, 0, shuf_list);
				end
				if randoms_to_place > 0 and quinary > 0 then	-- MOD.Barathor: New -- added a quinary list
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quinary])
					randoms_to_place = self:PlaceSpecificNumberOfResources(random_res, 1, 1, 1, -1, 0, 0, shuf_list);
				end
				if randoms_to_place > 0 and senary > 0 then	-- MOD.Barathor: New -- added a senary list
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[senary])
					randoms_to_place = self:PlaceSpecificNumberOfResources(random_res, 1, 1, 1, -1, 0, 0, shuf_list);
				end
			end
		end
	end
	
	-- Place Luxuries at City States.
	-- Candidates include luxuries exclusive to CS, the lux assigned to this CS's region (if in a region), and the randoms.
	for city_state = 1, self.iNumCityStates do
		-- First check to see if this city state number received a valid start plot.
		if self.city_state_validity_table[city_state] == false then
			-- This one did not! It does not exist on the map nor have valid data, so we will ignore it.
		else
			
			-- OK, it's a valid city state. Process it.
			local region_number = self.city_state_region_assignments[city_state];
			local x = self.cityStatePlots[city_state][1];
			local y = self.cityStatePlots[city_state][2];
			local allowed_luxuries = self:GetListOfAllowableLuxuriesAtCitySite(x, y, 2)
			local lux_possible_for_cs = {}; -- Recorded with ID as key, weighting as data entry
			-- Identify Allowable Luxuries assigned to City States.
			-- If any CS-Only types are eligible, then all combined will have a weighting of 80%
			local cs_only_types = {};
			for loop, res_ID in ipairs(self.resourceIDs_assigned_to_cs) do
				if allowed_luxuries[res_ID] == true then
					table.insert(cs_only_types, res_ID);
				end
			end
			local iNumCSAllowed = table.maxn(cs_only_types);
			if iNumCSAllowed > 0 then
				for loop, res_ID in ipairs(cs_only_types) do
					lux_possible_for_cs[res_ID] = 80 / iNumCSAllowed;
				end
			end
			-- Identify Allowable Random Luxuries and the Regional Luxury if any.
			-- If any random types are eligible (plus the regional type if in a region) these combined carry a 20% weighting.
			if self.iNumTypesRandom > 0 or region_number > 0 then
				local random_types_allowed = {};
				for loop, res_ID in ipairs(self.resourceIDs_assigned_to_random) do
					if allowed_luxuries[res_ID] == true then
						table.insert(random_types_allowed, res_ID);
					end
				end
				local iNumRandAllowed = table.maxn(random_types_allowed);
				local iNumAllowed = iNumRandAllowed;
				--[[
				if region_number > 0 then
					iNumAllowed = iNumAllowed + 1; -- Adding the region type in to the mix with the random types.
					local res_ID = self.region_luxury_assignment[region_number];
					if allowed_luxuries[res_ID] == true then
						lux_possible_for_cs[res_ID] = 25 / iNumAllowed;
					end
				end
				--]]

				if iNumRandAllowed > 0 then
					for loop, res_ID in ipairs(random_types_allowed) do
						lux_possible_for_cs[res_ID] = 20 / iNumAllowed;
					end
				end
			end

			-- If there are no allowable luxury types at this city site, then this city state gets none.
			local iNumAvailableTypes = table.maxn(lux_possible_for_cs);
			if iNumAvailableTypes == 0 then
				print("City State #", city_state, "has poor land, ineligible to receive a Luxury resource.");
			else
				-- Calculate probability thresholds for each allowable luxury type.
				local res_threshold = {};
				local totalWeight, accumulatedWeight = 0, 0;
				for res_ID, this_weight in pairs(lux_possible_for_cs) do
					totalWeight = totalWeight + this_weight;
				end

				-- Choose luxury type.
				local use_this_ID;
				local diceroll = Map.Rand(10000, "Choose resource type - Assign Luxury To City State - Lua");

				for res_ID, this_weight in pairs(lux_possible_for_cs) do
					local threshold = (this_weight + accumulatedWeight) * 10000 / totalWeight;
					if diceroll < threshold then
						use_this_ID = res_ID;
						print("CS Given Lux ID: " .. tostring(use_this_ID));
						break
					end
					accumulatedWeight = accumulatedWeight + this_weight;
				end

				print("-"); print("-"); print("-Assigned Luxury Type", use_this_ID, "to City State#", city_state);
				-- Place luxury.
				local primary, secondary, tertiary, quaternary, quinary, senary, luxury_plot_lists, shuf_list;			-- MOD.Barathor: New -- added a quinary and senary list
 				primary, secondary, tertiary, quaternary, quinary, senary = self:GetIndicesForLuxuryType(use_this_ID);	-- MOD.Barathor: New -- added a quinary and senary list
				luxury_plot_lists = self:GenerateLuxuryPlotListsAtCitySite(x, y, 2, false)
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[primary])
				local iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, 1, 1, 1, -1, 0, 0, shuf_list);
				if iNumLeftToPlace > 0 and secondary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[secondary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, 1, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and tertiary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[tertiary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, 1, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and quaternary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quaternary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, 1, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and quinary > 0 then		-- MOD.Barathor: New -- added a quinary list
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quinary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, 1, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and senary > 0 then		-- MOD.Barathor: New -- added a senary list
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[senary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, 1, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace == 0 then
					print("-"); print("Placed Luxury ID#", use_this_ID, "at City State#", city_state, "in Region#", region_number, "located at Plot", x, y);
				end
			end
		end
	end

	local smart_region_plots = {}
	local region_number_to_loop = {}

	if Option_smart_lux == 2 then
		local player_plots = {}
		local player_is_coastal = {}

		for loop, reg_data in ipairs(self.regions_sorted_by_type) do
			local region_number = reg_data[1];
			region_number_to_loop[region_number] = loop;
			local this_region_luxury = reg_data[2];
			local x = self.startingPlots[region_number][1];
			local y = self.startingPlots[region_number][2];
			local player_plot = Map.GetPlot(x,y)
			table.insert(player_plots, player_plot)
			player_is_coastal[loop] = player_plot:IsCoastalLand(50)
		end

		local cs_plots = {}
		for cs_number = 1, self.iNumCityStates do
			if self.city_state_validity_table[cs_number] == true then
				local data_table = self.cityStatePlots[cs_number];
				local x = data_table[1];
				local y = data_table[2];
				table.insert(cs_plots, Map.GetPlot(x, y))
			end
		end

		local land_graph, total_flow_graph = CalculateFlows(player_plots, 40, true, cs_plots, 4, 0.5)

		-- dump_map(total_flow_graph)
		-- dump_map(land_graph)

		local smart_region_plots_temp = {}
		for loop, reg_data in ipairs(self.regions_sorted_by_type) do
			smart_region_plots[loop] = {}
			smart_region_plots_temp[loop] = {}
		end

		for i, region_num in pairs(land_graph) do
			if region_num ~= 0 then
				if player_is_coastal[region_num] then
					-- local x, y = i_to_xy(i, iW, iH)
					local adj_is = adj_is_cache[i]
					for loop, adj_i in ipairs(adj_is) do
						local adj_x, adj_y = i_to_xy(adj_i, iW, iH)
						local adj_plot = Map.GetPlot(adj_x, adj_y)
						if adj_plot ~= nil then
							if (adj_plot:IsLake() == false) and (adj_plot:GetPlotType() == PlotTypes.PLOT_OCEAN) then
								smart_region_plots_temp[region_num][adj_i] = 1
							end
						end	
					end
				else
					smart_region_plots_temp[region_num][i] = 1
				end
			end
			
		end

		for loop, region in pairs(smart_region_plots_temp) do
			for i, dumby in pairs(region) do
				local x, y = i_to_xy(i, iW, iH)
				table.insert(smart_region_plots[loop], Map.GetPlot(x, y))
			end
		end
		-- dump_map(land_graph)
	end
		
	-- Place Regional Luxuries
	for region_number, res_ID in ipairs(self.region_luxury_assignment) do
		print("-"); print("- - -"); print("Attempting to place regional luxury #", res_ID, "in Region#", region_number);
		local iNumAlreadyPlaced = self.amounts_of_resources_placed[res_ID + 1];
		local assignment_split = self.luxury_assignment_count[res_ID];
		local primary, secondary, tertiary, quaternary, quinary, senary, luxury_plot_lists, shuf_list, iNumLeftToPlace;		-- MOD.Barathor: New -- added a quinary and senary list
		primary, secondary, tertiary, quaternary, quinary, senary = self:GetIndicesForLuxuryType(res_ID);
		if Option_smart_lux == 1 then				-- MOD.Barathor: New -- added a quinary and senary list
			luxury_plot_lists = self:GenerateLuxuryPlotListsInRegion(region_number, false, {})
		else
			if tablelength(smart_region_plots[region_number_to_loop[region_number]]) > 6 then
				luxury_plot_lists = self:GenerateLuxuryPlotListsInRegion(region_number, true, smart_region_plots[region_number_to_loop[region_number]])
			--fallback incase not enough plots
			else
				luxury_plot_lists = self:GenerateLuxuryPlotListsInRegion(region_number, false, {})
			end
		end

		-- Calibrate number of luxuries per region to world size and number of civs
		-- present. The amount of lux per region should be at its highest when the 
		-- number of civs in the game is closest to "default" for that map size.
		local target_list = self:GetRegionLuxuryTargetNumbers()
		local targetNum = target_list[self.iNumCivs] 		-- MOD.Barathor: Updated -- Keep it simple and consistent.  Plus, fertility compensation above is disabled anyway.
		-- local targetNum = math.floor((target_list[self.iNumCivs] + (0.5 * self.luxury_low_fert_compensation[res_ID])) / assignment_split);	-- MOD.Barathor: Disabled
		targetNum = targetNum - self.region_low_fert_compensation[region_number];
		-- Adjust target number according to Resource Setting.
		if self.resource_setting == 1 or self.resource_setting == 2 then --sparse
			targetNum = targetNum - 2;
		elseif self.resource_setting == 3 or self.resource_setting == 4 or self.resource_setting == 5 or self.resource_setting == 6 then --mediocre
			targetNum = targetNum - 1;
		elseif self.resource_setting == 7 then --plenty
			targetNum = targetNum + 1;
		elseif self.resource_setting == 8 or self.resource_setting == 9 or self.resource_setting == 10 then --abundant
			targetNum = targetNum + 2;
		end
		local iNumThisLuxToPlace = math.max(1, targetNum); -- Always place at least one.

		print("-"); print("Target number for Luxury#", res_ID, "with assignment split of", assignment_split, "is", targetNum);
		
		-- Place luxuries.
		shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[primary])
		iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumThisLuxToPlace, 0.25, 2, 1, 3, shuf_list);	-- MOD.Barathor: Updated -- Existing ratio = 0.3, min radius = 0, max radius = 3
		if iNumLeftToPlace > 0 and secondary > 0 then
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[secondary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 0.25, 2, 1, 3, shuf_list);	-- MOD.Barathor: Updated -- Existing ratio = 0.3, min radius = 0, max radius = 3
		end
		if iNumLeftToPlace > 0 and tertiary > 0 then
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[tertiary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 0.25, 2, 1, 3, shuf_list);	-- MOD.Barathor: Updated -- Existing ratio = 0.4, min radius = 0, max radius = 2
		end
		if iNumLeftToPlace > 0 and quaternary > 0 then
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quaternary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 0.25, 2, 0, 3, shuf_list);	-- MOD.Barathor: Updated -- Existing ratio = 0.5, min radius = 0, max radius = 2 
		end
		if iNumLeftToPlace > 0 and quinary > 0 then		-- MOD.Barathor: New -- added a quinary list
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quinary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 0.25, 2, 1, 3, shuf_list);	-- MOD.Barathor: Updated -- Existing ratio = 0.5, min radius = 0, max radius = 2 
		end
		if iNumLeftToPlace > 0 and senary > 0 then		-- MOD.Barathor: New -- added a senary list
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[senary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 0.25, 2, 1, 3, shuf_list);	-- MOD.Barathor: Updated -- Existing ratio = 0.5, min radius = 0, max radius = 2 
		end
		print("-"); print("-"); print("Number of LuxuryID", res_ID, "left to place in Region#", region_number, "is", iNumLeftToPlace);
		
		-- MOD.Barathor: New -- New Fallback loop since some luxuries frequently miss the target total during regionl placement (like silk, dyes, spices, etc.)
					-- This is because some luxuries have only a few indices and don't utilize all four, plus they have strict requirements, like foliage only and on flat land only
					-- When a luxury only uses two or three selective indices, it gets harder to place them all since the first default ratios above are only 0.3 (3 placements for every 10 eligible plots, rounded up)
		if iNumLeftToPlace > 0 then	
			-- Second pass, checking all with a 100% ratio to make sure the target total is reached for this region!
			shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[primary])
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 1, 2, 1, 3, shuf_list);
			if iNumLeftToPlace > 0 and secondary > 0 then
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[secondary])
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 1, 2, 1, 3, shuf_list);
			end
			if iNumLeftToPlace > 0 and tertiary > 0 then
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[tertiary])
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 1, 2, 1, 3, shuf_list);
			end
			if iNumLeftToPlace > 0 and quaternary > 0 then
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quaternary])
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 1, 2, 1, 3, shuf_list);
			end
			if iNumLeftToPlace > 0 and quinary > 0 then		-- MOD.Barathor: New -- added a quinary list
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quinary])
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 1, 2, 1, 3, shuf_list);
			end
			if iNumLeftToPlace > 0 and senary > 0 then		-- MOD.Barathor: New -- added a senary list
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[senary])
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 1, 2, 1, 3, shuf_list);
			end
			print("-"); print("Number of LuxuryID", res_ID, "not placed in Region#", region_number, "is", iNumLeftToPlace);
		end	
	end

	-- Place Random Luxuries
	if self.iNumTypesRandom > 0 then
		print("* *"); print("* iNumTypesRandom = ", self.iNumTypesRandom); print("* *");
		-- This table governs targets for total number of luxuries placed in the world, not
		-- including the "extra types" of Luxuries placed at start locations. These targets
		-- are approximate. An additional random factor is added in based on number of civs.
		-- Any difference between regional and city state luxuries placed, and the target, is
		-- made up for with the number of randomly placed luxuries that get distributed.
		local world_size_data = self:GetWorldLuxuryTargetNumbers()
		local targetLuxForThisWorldSize = world_size_data[1];
		local loopTarget = world_size_data[2];
		local extraLux = Map.Rand(self.iNumCivs, "Luxury Resource Variance - Place Resources LUA");
		local iNumRandomLuxTarget = targetLuxForThisWorldSize + extraLux - self.totalLuxPlacedSoFar;
		print("* *"); print("* targetLuxForThisWorldSize = ", targetLuxForThisWorldSize); print("* *");	-- MOD.Barathor: Test
		print("* *"); print("* random to add to target = ", extraLux); print("* *");					-- MOD.Barathor: Test
		print("* *"); print("* totalLuxPlacedSoFar = ", self.totalLuxPlacedSoFar); print("* *");		-- MOD.Barathor: Test
		print("* *"); print("* iNumRandomLuxTarget = ", iNumRandomLuxTarget); print("* *");				-- MOD.Barathor: Test
		local iNumRandomLuxPlaced, iNumThisLuxToPlace = 0, 0;
		-- This table weights the amount of random luxuries to place, with first-selected getting heavier weighting.
		local random_lux_ratios_table = {
		{1},
		{1, 1},
		{1, 1, 1},
		{1, 1, 1, 1},
		{1, 1, 1, 1, 1},
		{1, 1, 1, 1, 1, 1},
		{1, 1, 1, 1, 1, 1, 1},
		{1, 1, 1, 1, 1, 1, 1, 1} };

		for loop, res_ID in ipairs(self.resourceIDs_assigned_to_random) do
			local primary, secondary, tertiary, quaternary, quinary, senary, luxury_plot_lists, current_list, iNumLeftToPlace;	-- MOD.Barathor: New -- added a quinary and senary list
			primary, secondary, tertiary, quaternary, quinary, senary = self:GetIndicesForLuxuryType(res_ID);					-- MOD.Barathor: New -- added a quinary and senary list
			--if self.iNumTypesRandom > 8 then
				-- local iW, iH = Map.GetGridSize();
				local LandXY = iW * iH;
				local NumRandToAdd = 4;

				if LandXY < 2500 then
					NumRandToAdd = 4;
				elseif LandXY < 6000 then
					NumRandToAdd = 5;
				elseif LandXY < 10000 then
					NumRandToAdd = 6;
				end

				iNumThisLuxToPlace = math.max(NumRandToAdd, math.ceil(iNumRandomLuxTarget / 10));
			--else
			--	local lux_minimum = math.max(3, loopTarget - loop);
			--	local lux_share_of_remaining = math.ceil(iNumRandomLuxTarget * random_lux_ratios_table[self.iNumTypesRandom][loop]);
			--	iNumThisLuxToPlace = math.max(lux_minimum, lux_share_of_remaining);
			--end

			local lux_distance = 3;

			-- Place this luxury type.
			current_list = self.global_luxury_plot_lists[primary];
			iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumThisLuxToPlace, 0.25, 2, lux_distance, 0, current_list);
			if iNumLeftToPlace > 0 and secondary > 0 then
				current_list = self.global_luxury_plot_lists[secondary];
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 0.3, 2, lux_distance, 0, current_list);
			end
			if iNumLeftToPlace > 0 and tertiary > 0 then
				current_list = self.global_luxury_plot_lists[tertiary];
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 0.35, 2, lux_distance, 0, current_list);
			end
			if iNumLeftToPlace > 0 and quaternary > 0 then
				current_list = self.global_luxury_plot_lists[quaternary];
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 0.4, 2, lux_distance, 0, current_list);
			end
			if iNumLeftToPlace > 0 and quinary > 0 then		-- MOD.Barathor: New -- added a quinary list
				current_list = self.global_luxury_plot_lists[quinary];
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 0.5, 2, lux_distance, 0, current_list);
			end
			if iNumLeftToPlace > 0 and senary > 0 then		-- MOD.Barathor: New -- added a senary list
				current_list = self.global_luxury_plot_lists[senary];
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(res_ID, 1, iNumLeftToPlace, 0.75, 2, lux_distance, 0, current_list);
			end
			iNumRandomLuxPlaced = iNumRandomLuxPlaced + iNumThisLuxToPlace - iNumLeftToPlace;
			print("-"); 
			print("Random Luxury ID#:", res_ID);	-- MOD.Barathor: Test
			print("-"); print("Random Luxury Target Number:", iNumThisLuxToPlace);
			print("Random Luxury Target Placed:", iNumThisLuxToPlace - iNumLeftToPlace); print("-");
		end
		print("-"); print("+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+");
		print("+ Random Luxuries Target Number:", iNumRandomLuxTarget);
		print("+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+");
		print("+ Random Luxuries Number Placed:", iNumRandomLuxPlaced);
		print("+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+"); print("-");
	end

	-- For Resource settings other than Sparse, add a second luxury type at start locations.
	-- This second type will be selected from Random types if possible, CS types if necessary, and other regions' types as a final fallback.
	-- Marble is included in the types possible to be placed.
	local placed2ndLux = true;

	if self.resource_setting ~= 1 then

		print("|||||||||||||||||||||||||||||||||||| Secondary Lux Check ||||||||||||||||||||||||||||||||||||");

		local coastal_rotation = 1;
		for region_number = 1, self.iNumCivs do
			local x = self.startingPlots[region_number][1];
			local y = self.startingPlots[region_number][2];

			local cplot = Map.GetPlot(x, y)

			local use_this_ID;
			local candidate_types, iNumTypesAllowed = {}, 0;
			local allowed_luxuries = self:GetListOfAllowableLuxuriesAtCitySite(x, y, 2)
			print("-"); print("--- Eligible Types List for Second Luxury in Region#", region_number, "---");
			-- See if any Random types are eligible.
			for loop, res_ID in ipairs(self.resourceIDs_assigned_to_random) do
				if allowed_luxuries[res_ID] == true and used_randoms_as_secondaries[res_ID] == false then
					print("- Found eligible luxury type:", res_ID);
					iNumTypesAllowed = iNumTypesAllowed + 1;
					table.insert(candidate_types, res_ID);
				end
			end
			-- Check to see if any Special Case luxuries are eligible. Disallow if Strategic Balance resource setting.
			if (self.start_locations ~= 1) and (self.start_locations ~= 2) and (self.start_locations ~= 3) then
				for loop, res_ID in ipairs(self.resourceIDs_assigned_to_special_case) do
					if allowed_luxuries[res_ID] == true and used_randoms_as_secondaries[res_ID] == false then
						print("- Found eligible luxury type:", res_ID);
						iNumTypesAllowed = iNumTypesAllowed + 1;
						table.insert(candidate_types, res_ID);
					end
				end
			end

			-- MOD sapht, force coastals to have 1 fishy lux
			if self._lek_coastal_refish and Map.GetPlot(x, y):IsCoastalLand() then
				iNumTypesAllowed = 0;
				candidate_types = {};
				table.insert(candidate_types, self.whale_ID);
				table.insert(candidate_types, self.pearls_ID);
				table.insert(candidate_types, self.crab_ID);
				if beta_using_lekmod then
					table.insert(candidate_types, self.coral_ID);
				end

				if beta_using_nova then
					table.insert(candidate_types, self.caviar_ID);
					table.insert(candidate_types, self.red_caviar_ID);
				end

				local force_id = coastal_rotation % 4
				coastal_rotation = coastal_rotation + 1
				use_this_ID = candidate_types[force_id];

				print("sapht: forcing a coastal lux rot/id = ", force_id, use_this_ID)
				local diceroll = 1 + Map.Rand(iNumTypesAllowed, "Choosing second luxury type at a start location - LUA");

				iNumTypesAllowed = iNumTypesAllowed + 1;
				-- local diceroll = 1 + Map.Rand(iNumTypesAllowed, "Choosing second luxury type at a start location - LUA");
				-- use_this_ID = candidate_types[diceroll];
			elseif iNumTypesAllowed > 0 then
				local diceroll = 1 + Map.Rand(iNumTypesAllowed, "Choosing second luxury type at a start location - LUA");
				print("sapht: rolling lux dice")
				use_this_ID = candidate_types[diceroll];
			else
				-- See if any City State types are eligible.
				for loop, res_ID in ipairs(self.resourceIDs_assigned_to_cs) do
					if allowed_luxuries[res_ID] == true and used_randoms_as_secondaries[res_ID] == false then
						print("- Found eligible luxury type:", res_ID);
						iNumTypesAllowed = iNumTypesAllowed + 1;
						table.insert(candidate_types, res_ID);
					end
				end
				if iNumTypesAllowed > 0 then
					local diceroll = 1 + Map.Rand(iNumTypesAllowed, "Choosing second luxury type at a start location - LUA");
					use_this_ID = candidate_types[diceroll];
				else
					-- See if anybody else's regional type is eligible.
					local region_lux_ID = self.region_luxury_assignment[region_number];
					for loop, res_ID in ipairs(self.resourceIDs_assigned_to_regions) do
						if res_ID ~= region_lux_ID then
							if allowed_luxuries[res_ID] == true and used_randoms_as_secondaries[res_ID] == false then
								print("- Found eligible luxury type:", res_ID);
								iNumTypesAllowed = iNumTypesAllowed + 1;
								table.insert(candidate_types, res_ID);
							end
						end
					end
					if iNumTypesAllowed > 0 then
						local diceroll = 1 + Map.Rand(iNumTypesAllowed, "Choosing second luxury type at a start location - LUA");
						use_this_ID = candidate_types[diceroll];
					else
						print("-"); print("Failed to place second Luxury type in 2nd ring at start in Region#", region_number, "-- no eligible types!"); print("-");
						placed2ndLux = false;
					end
				end
			end
			print("--- End of Eligible Types list for Second Luxury in Region#", region_number, "---");
			print("Random Res 2 Rings: " .. tostring(use_this_ID));

			if use_this_ID ~= nil then -- Place this luxury type at this start.
				local primary, secondary, tertiary, quaternary, quinary, senary, luxury_plot_lists, shuf_list;			-- MOD.Barathor: New -- added a quinary and senary list
				primary, secondary, tertiary, quaternary, quinary, senary = self:GetIndicesForLuxuryType(use_this_ID);	-- MOD.Barathor: New -- added a quinary and senary list
				luxury_plot_lists = self:GenerateLuxuryPlotListsAtCitySite(x, y, 2, false)
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[primary])
				local iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				if iNumLeftToPlace > 0 and secondary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[secondary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and tertiary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[tertiary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and quaternary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quaternary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and quinary > 0 then		-- MOD.Barathor: New -- added a quinary list
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quinary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and senary > 0 then		-- MOD.Barathor: New -- added a senary list
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[senary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace == 0 then
					print("-"); print("Placed Second Luxury type of ID#", use_this_ID, "for start located at Plot", x, y, " in Region#", region_number);
					used_randoms_as_secondaries[use_this_ID] = true;
					print("Random Res State: " .. tostring(used_randoms_as_secondaries[use_this_ID]));
				end
			end
		end
	end

	-- if we failed to place a 2nd lux within the first 2 rings extend the possible locations to the 3rd ring
	if placed2ndLux == false then
		
		local placed2ndLux = true;

		for region_number = 1, self.iNumCivs do
			local x = self.startingPlots[region_number][1];
			local y = self.startingPlots[region_number][2];
			local use_this_ID;
			local candidate_types, iNumTypesAllowed = {}, 0;
			local allowed_luxuries = self:GetListOfAllowableLuxuriesAtCitySite(x, y, 3)
			print("-"); print("--- Eligible Types List for Second Luxury in Region#", region_number, "---");
			-- See if any Random types are eligible.
			for loop, res_ID in ipairs(self.resourceIDs_assigned_to_random) do
				if allowed_luxuries[res_ID] == true and used_randoms_as_secondaries[res_ID] == false then
					print("- Found eligible luxury type:", res_ID);
					iNumTypesAllowed = iNumTypesAllowed + 1;
					table.insert(candidate_types, res_ID);
				end
			end
			-- Check to see if any Special Case luxuries are eligible. Disallow if Strategic Balance resource setting.
			if (self.start_locations ~= 1) and (self.start_locations ~= 2) and (self.start_locations ~= 3) then
				for loop, res_ID in ipairs(self.resourceIDs_assigned_to_special_case) do
					if allowed_luxuries[res_ID] == true and used_randoms_as_secondaries[res_ID] == false then
						print("- Found eligible luxury type:", res_ID);
						iNumTypesAllowed = iNumTypesAllowed + 1;
						table.insert(candidate_types, res_ID);
					end
				end
			end

			-- MOD sapht, force coastals to have 1 fishy lux
			if self._lek_coastal_refish and Map.GetPlot(x, y):IsCoastalLand() then
				iNumTypesAllowed = 0;
				candidate_types = {};
				table.insert(candidate_types, self.whale_ID);
				table.insert(candidate_types, self.pearls_ID);
				table.insert(candidate_types, self.crab_ID);
				if beta_using_lekmod then
					table.insert(candidate_types, self.coral_ID);
				end
				if beta_using_nova then
					table.insert(candidate_types, self.caviar_ID);
					table.insert(candidate_types, self.red_caviar_ID);
				end
				iNumTypesAllowed = iNumTypesAllowed + 4;
				print("sapht: forcing a coastal lux (2)")
				-- local diceroll = 1 + Map.Rand(iNumTypesAllowed, "Choosing second luxury type at a start location - LUA");
				-- use_this_ID = candidate_types[diceroll];
			end
		
			if iNumTypesAllowed > 0 then
				local diceroll = 1 + Map.Rand(iNumTypesAllowed, "Choosing second luxury type at a start location - LUA");
				use_this_ID = candidate_types[diceroll];
			else
				-- See if any City State types are eligible.
				for loop, res_ID in ipairs(self.resourceIDs_assigned_to_cs) do
					if allowed_luxuries[res_ID] == true and used_randoms_as_secondaries[res_ID] == false then
						print("- Found eligible luxury type:", res_ID);
						iNumTypesAllowed = iNumTypesAllowed + 1;
						table.insert(candidate_types, res_ID);
					end
				end
				if iNumTypesAllowed > 0 then
					local diceroll = 1 + Map.Rand(iNumTypesAllowed, "Choosing second luxury type at a start location - LUA");
					use_this_ID = candidate_types[diceroll];
				else
					-- See if anybody else's regional type is eligible.
					local region_lux_ID = self.region_luxury_assignment[region_number];
					for loop, res_ID in ipairs(self.resourceIDs_assigned_to_regions) do
						if res_ID ~= region_lux_ID then
							if allowed_luxuries[res_ID] == true and used_randoms_as_secondaries[res_ID] == false then
								print("- Found eligible luxury type:", res_ID);
								iNumTypesAllowed = iNumTypesAllowed + 1;
								table.insert(candidate_types, res_ID);
							end
						end
					end
					if iNumTypesAllowed > 0 then
						local diceroll = 1 + Map.Rand(iNumTypesAllowed, "Choosing second luxury type at a start location - LUA");
						use_this_ID = candidate_types[diceroll];
					else
						print("-"); print("Failed to place second Luxury type in 3rd ring at start in Region#", region_number, "-- no eligible types!"); print("-");
						placed2ndLux = false;
					end
				end
			end
			print("--- End of Eligible Types list for Second Luxury in Region#", region_number, "---");

			print("Random Res 3 Rings: " .. tostring(use_this_ID));

			if use_this_ID ~= nil then -- Place this luxury type at this start.
				local primary, secondary, tertiary, quaternary, quinary, senary, luxury_plot_lists, shuf_list;			-- MOD.Barathor: New -- added a quinary and senary list
				primary, secondary, tertiary, quaternary, quinary, senary = self:GetIndicesForLuxuryType(use_this_ID);	-- MOD.Barathor: New -- added a quinary and senary list
				luxury_plot_lists = self:GenerateLuxuryPlotListsAtCitySite(x, y, 3, false)
				shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[primary])
				local iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				if iNumLeftToPlace > 0 and secondary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[secondary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and tertiary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[tertiary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and quaternary > 0 then
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quaternary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and quinary > 0 then		-- MOD.Barathor: New -- added a quinary list
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[quinary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace > 0 and senary > 0 then		-- MOD.Barathor: New -- added a senary list
					shuf_list = GetShuffledCopyOfTable(luxury_plot_lists[senary])
					iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, Option_double_secondary, 1, 1, -1, 0, 0, shuf_list);
				end
				if iNumLeftToPlace == 0 then
					print("-"); print("Placed Second Luxury type of ID#", use_this_ID, "for start located at Plot", x, y, " in Region#", region_number);
					used_randoms_as_secondaries[use_this_ID] = true;
					print("Random Res State: " .. tostring(used_randoms_as_secondaries[random_res]));
				end
			end
		end
	end

--	self:PlaceMarble()
	self.realtotalLuxPlacedSoFar = self.totalLuxPlacedSoFar		-- MOD.Barathor: New -- save the real total of luxuries before it gets corrupted with non-luxury additions which use the luxury placement method
end


-- a bunch of search map search utility functions 

function CalculateFlows(test_plots, pulse_depth, use_CS, CS_plots, CS_mult, impass_mult)

	-- local time = os.clock()
	-- local iW, iH = Map.GetGridSize();	
	local cs_resistance = table.fill(0.0, iW * iH);
	if use_CS then
		for cs_number = 1, tablelength(CS_plots) do
			local x = CS_plots[cs_number]:GetX()
			local y = CS_plots[cs_number]:GetY()
			PlaceImpactAndRipplesGeneric(x, y, cs_resistance, 1, 4*CS_mult)
			PlaceImpactAndRipplesGeneric(x, y, cs_resistance, 2, 2*CS_mult)
			PlaceImpactAndRipplesGeneric(x, y, cs_resistance, 3, 1*CS_mult)
		end
	end


	-- local time = os.clock()
	-- local elapsed_time = 0


	local is_coastal_cache = table.fill(false, iW * iH)
	local plot_type_cache = table.fill(false, iW * iH)
	
	local is_riverW_cache = table.fill(false, iW * iH)
	local is_riverNW_cache = table.fill(false, iW * iH)
	local is_riverNE_cache = table.fill(false, iW * iH)

	local mountain_base_cache = table.fill(0, iW * iH)
	local mountain_base_cache_coast = table.fill(0, iW * iH)
	-- local adj_is_cache = {}

	

	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = xy_to_i(x, y, iW, iH);
			local plot = Map.GetPlot(x,y);
			plot_type_cache[i] = plot:GetPlotType();

			-- treat lakes like mountains
			if plot:IsLake() == true then
				plot_type_cache[i] = PlotTypes.PLOT_MOUNTAIN
			end
			is_coastal_cache[i] = plot:IsCoastalLand(50);
			is_riverW_cache[i] = plot:IsWOfRiver()
			is_riverNW_cache[i] = plot:IsNWOfRiver()
			is_riverNE_cache[i] = plot:IsNEOfRiver()

			mountain_base_cache[i] = mountain_base_cache[i]+cs_resistance[i]
			mountain_base_cache_coast[i] = mountain_base_cache[i]
			-- local adj_is = GetAdjacent(x,y);
			-- adj_is_cache[i] = adj_is;
			local adj_is = adj_is_cache[i]
			for loop2, adj_i in ipairs(adj_is) do
				local adj_x, adj_y = i_to_xy(adj_i, iW, iH);
				-- local adj_plot = Map.GetPlot(adj_x, adj_y);
				if plot_type_cache[adj_i] ~= nil then
					if plot_type_cache[adj_i] == PlotTypes.PLOT_OCEAN then
						if is_coastal_cache[i] == false then  -- inland sea
							mountain_base_cache[i] = mountain_base_cache[i]+20.0*impass_mult
							mountain_base_cache_coast[i] = mountain_base_cache_coast[i]+4.0
						else -- coastal plot
							mountain_base_cache[i] = mountain_base_cache[i]+2.0
						end
					end
					if plot_type_cache[adj_i] == PlotTypes.PLOT_MOUNTAIN then
						mountain_base_cache[i] = mountain_base_cache[i]+20.0*impass_mult
						mountain_base_cache_coast[i] = mountain_base_cache_coast[i]+20.0*impass_mult
					end
				end
			end
		end
	end
	
	-- local player_flow_graphs = {}
	local land_graph = table.fill(-1, iW * iH)
	local flow_graph = table.fill(-1.0, iW * iH)
	local l_to_coastal = {}

	for l = 1, tablelength(test_plots) do
		
		local test_player_plot = test_plots[l]
		l_to_coastal[l] = test_player_plot:IsCoastalLand(50);
		local test_play_i = xy_to_i(test_player_plot:GetX(), test_player_plot:GetY(), iW, iH)
		flow_graph[test_play_i] = 1.0
		land_graph[test_play_i] = l
	end

	for loop = 1, pulse_depth do
		local temp_flow_graph = table.fill(-1.0, iW * iH)
		local temp_land_graph = table.fill(-1.0, iW * iH)
		-- local temp_a_flows = table.fill(-1.0, iW * iH)
		for y = 0, iH - 1 do
			for x = 0, iW - 1 do
				local i = xy_to_i(x, y, iW, iH);
				if flow_graph[i] > 0.0 then
					temp_flow_graph[i] = flow_graph[i]
					temp_land_graph[i] = land_graph[i]
				elseif plot_type_cache[i] == PlotTypes.PLOT_OCEAN or plot_type_cache[i] == PlotTypes.PLOT_MOUNTAIN then
					temp_flow_graph[i] = 0.0
					temp_land_graph[i] = 0
				else
					local a_hit = false
					local a_tot = 0.0
					local a_num = 0

					local a_flow_tot = 0
					local a_flows = {}
					local a_lands = {}
					local a_mountain_base = mountain_base_cache[i]
					local a_mountain_base_coast = mountain_base_cache_coast[i]

					local adj_is = adj_is_cache[i];
					-- northeast clockwise
					for loop2, adj_i in ipairs(adj_is) do
						-- local adj_plot = Map.GetPlot(adj_x, adj_y);
						if is_riverW_cache[adj_i] ~= nil then

							if flow_graph[adj_i] > 0.0 then
								local a_flow = 1.0
								if l_to_coastal[land_graph[adj_i]] then
									a_flow = a_flow+a_mountain_base_coast
								else
									a_flow = a_flow+a_mountain_base
								end
								
								local hasRiver = false
								if loop2 == 2 then
									hasRiver = is_riverW_cache[i]
								elseif loop2 == 3 then
									hasRiver = is_riverNW_cache[i]
								elseif loop2 == 4 then
									hasRiver = is_riverNE_cache[i]
								elseif loop2 == 5 then
									hasRiver = is_riverW_cache[adj_i]
								elseif loop2 == 6 then
									hasRiver = is_riverNW_cache[adj_i]
								elseif loop2 == 1 then
									hasRiver = is_riverNE_cache[adj_i]
								end

								if hasRiver then
									a_flow = a_flow+2.0;
								end

								if plot_type_cache[i] == PlotTypes.PLOT_HILLS then
									a_flow = a_flow+1.0;
								end

							
								
								a_hit = true
								a_tot = a_tot + flow_graph[adj_i]
								a_num = a_num+1
								a_flow_tot = a_flow_tot + 1
								a_flows[a_flow_tot] = a_flow
								a_lands[a_flow_tot] = land_graph[adj_i]
								
							end
						end
					end

					local tot_flow = 0;
					local land_tots = {}
					for loop2 = 1, a_flow_tot do
						tot_flow = tot_flow+(1.0/a_flows[loop2])
						if land_tots[a_lands[loop2]] == nil then
							land_tots[a_lands[loop2]] = 0
						end
						land_tots[a_lands[loop2]] = land_tots[a_lands[loop2]]+(1.0/a_flows[loop2])
					end

					if a_hit then

						local best_land = -1
						local best_flow = -1.0
						for loop2 = 1, a_flow_tot do
							if land_tots[a_lands[loop2]] > best_flow then
								best_flow = land_tots[a_lands[loop2]]
								best_land = a_lands[loop2]
							end
						end

						temp_land_graph[i] = best_land

						if flow_graph[i] <= -1.0*(tot_flow) then
							temp_flow_graph[i] = flow_graph[i]+tot_flow
						else
							temp_flow_graph[i] = 0.99985*a_tot/a_num*0.9998^loop
							-- temp_flow_graph[i] =
						end
						if l_to_coastal[best_land] then
							if is_coastal_cache[i] then
								temp_flow_graph[i] = temp_flow_graph[i]*1.00005*1.0001^loop
							else
								temp_flow_graph[i] = temp_flow_graph[i]*0.99995*0.9999^loop
							end
						end
						temp_flow_graph[i] = temp_flow_graph[i]*1.0
					end
				end
			end
		end
		for y = 0, iH - 1 do
			for x = 0, iW - 1 do
				local i = xy_to_i(x, y, iW, iH);
				flow_graph[i] = temp_flow_graph[i]
				land_graph[i] = temp_land_graph[i]
			end
		end
	end

	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = xy_to_i(x, y, iW, iH);
			if land_graph[i] < 0 then
				land_graph[i] = 0
			end
		end
	end

	local total_flow_graph = table.fill(-1.0, iW * iH)
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = xy_to_i(x, y, iW, iH);
			if land_graph[i] ~= 0 then

				local adj_is = adj_is_cache[i];
				local is_boundary = false
				local boundary_flows = {}
				local total_flows = 0
				local total_blocking = 0

				if plot_type_cache[i] == PlotTypes.PLOT_HILLS then
					total_blocking = total_blocking+1
				end

				for loop2, adj_i in ipairs(adj_is) do
					-- local adj_x, adj_y = i_to_xy(adj_i, iW, iH);
					if land_graph[adj_i] ~= nil then
						if land_graph[adj_i] ~= 0 then
							if land_graph[adj_i] ~= land_graph[i] then
								is_boundary = true

								local boundary_flow = 1.0
								boundary_flow = boundary_flow+cs_resistance[adj_i]
								
								local hasRiver = false
								if loop2 == 2 then
									hasRiver = is_riverW_cache[i]
								elseif loop2 == 3 then
									hasRiver = is_riverNW_cache[i]
								elseif loop2 == 4 then
									hasRiver = is_riverNE_cache[i]
								elseif loop2 == 5 then
									hasRiver = is_riverW_cache[adj_i]
								elseif loop2 == 6 then
									hasRiver = is_riverNW_cache[adj_i]
								elseif loop2 == 1 then
									hasRiver = is_riverNE_cache[adj_i]
								end

								if hasRiver then
									boundary_flow = boundary_flow+2
								end
								-- if plot_type_cache[adj_i] == PlotTypes.PLOT_HILLS then
								-- 	boundary_flow = boundary_flow+1
								-- end
								total_flows = total_flows+1
								boundary_flows[total_flows] = boundary_flow

							end
						else
							total_blocking = total_blocking+2
						end
					end
				end

				-- if math.min(25.0, land_graph_best[i]^2/math.max(1e-12, land_graph_second_best[i]*land_graph_third_best[i])) > 15.0 then
				-- 	total_flow_graph[i] = 2.0
				-- elseif land_graph_best[i] > 0.0 then
				-- 	total_flow_graph[i] = 1.0
				-- else
				-- 	total_flow_graph[i] = 0.0
				-- end
				if is_boundary then
					local total_flow = 0.0
					for loop2 = 1, total_flows do
						total_flow = total_flow + 1.0/(total_blocking+boundary_flows[loop2])
					end
					total_flow_graph[i] = total_flow
				else
					total_flow_graph[i] = 0.0
					-- total_flow_graph[i] = land_graph_best[i]/math.max(1e-12, land_graph_second_best[i]*land_graph_third_best[i])
				end
			end
		end
	end

	-- print(os.clock()-time)
	-- print("FLOW TIME")
	
	return land_graph, total_flow_graph
end

-- all of the rejection sampling stuff is inserted here

function AssignStartingPlots:PlaceResourcesAndCityStates()
	-- suff before isolation
		-- local iW, iH = Map.GetGridSize();	
		
		-- This function controls nearly all resource placement. Only resources
		-- placed during Normalization operations are handled elsewhere.
		--
		-- Luxury resources are placed in relationship to Regions, adapting to the
		-- details of the given map instance, including number of civs and city 
		-- states present. At Jon's direction, Luxuries have been implemented to
		-- be diplomatic widgets for trading, in addition to sources of Happiness.
		--
		-- Strategic and Bonus resources are terrain-adjusted. They will customize
		-- to each map instance. Each terrain type has been measured and has certain 
		-- resource types assigned to it. You can customize resource placement to 
		-- any degree desired by controlling generation of plot groups to feed in
		-- to the process. The default plot groups are terrain-based, but any
		-- criteria you desire could be used to determine plot group membership.
		-- 
		-- If any default methods fail to meet a specific need, don't hesitate to 
		-- replace them with custom methods. I have labored to make this new 
		-- system as accessible and powerful as any ever before offered.



		print("Map Generation - Assigning Luxury Resource Distribution");
		self:AssignLuxuryRoles()

		self:PlaceCityStates()



		-- Generate global plot lists for resource distribution.
		self:GenerateGlobalResourcePlotLists()

		--takes a lot of time
		self:PlaceLuxuries()

		-- Place Strategic and Bonus resources.
		self:PlaceStrategicAndBonusResources()

		self:NormalizeCityStateLocations()	

		-- Fix Sugar graphics
		self:FixResourceGraphics()


		
		-- Necessary to implement placement of Natural Wonders, and possibly other plot-type changes.
		-- This operation must be saved for last, as it invalidates all regional data by resetting Area IDs.
		Map.RecalculateAreas();

		-- local map_output = {};
		-- local iW, iH = Map.GetGridSize();
		-- for y = 0, iH - 1 do
		-- 	for x = 0, iW - 1 do
		-- 		local i = iW * y + x;
		-- 		local plot = Map.GetPlot(x, y);
		-- 		if (plot:GetTerrainType() == TerrainTypes.TERRAIN_DESERT) and (plot:GetFeatureType() ~= FeatureTypes.FEATURE_FLOOD_PLAINS) and (plot:GetResourceType(-1) == self.incense_ID) then
		-- 			map_output[i] = {x, y, 2}
		-- 		elseif plot:GetPlotType() == PlotTypes.PLOT_OCEAN then
		-- 			map_output[i] = {x, y, 0};
		-- 		else
		-- 			map_output[i] = {x, y, 1};
		-- 		end

		-- 	end
		-- end
		-- print("MAP READOUT:");
		-- print(dump(map_output));
		-- print("MAP READOUT OVER");

		-- local Option_boost_cs = Map.GetCustomOption(51);

		for cs_number = 1, self.iNumCityStates do
			if self.city_state_validity_table[cs_number] == true then
				local data_table = self.cityStatePlots[cs_number];
				local x = data_table[1];
				local y = data_table[2];
				local city_state_ID = cs_number + GameDefines.MAX_MAJOR_CIVS - 1
				local cityState = Players[city_state_ID];
				local plot = Map.GetPlot(x, y);
				if plot:GetPlotType() == PlotTypes.PLOT_MOUNTAIN then
					plot:SetPlotType(PlotTypes.PLOT_HILLS, false, true);
				end
				if Option_boost_cs == 2 then
					BoostCS(cityState, x, y);
				end
			else
				local data_table = self.cityStatePlots[cs_number];
				if data_table ~= nil then
					local x = data_table[1];
					local y = data_table[2];
					-- print("WEIRD CS")
					-- print(x .. " " .. y)
					local city_state_ID = cs_number + GameDefines.MAX_MAJOR_CIVS - 1
					local cityState = Players[city_state_ID];
					local plot = Map.GetPlot(x, y);
					if plot:GetPlotType() == PlotTypes.PLOT_MOUNTAIN then
						plot:SetPlotType(PlotTypes.PLOT_HILLS, false, true);
					end
					if Option_boost_cs == 2 then
						BoostCS(cityState, x, y);
					end
				end
			end
		end

	local accept_map = false
	-- local Option_isolation_rejection = Map.GetCustomOption(40)
	
	-- self.iNumCivs, self.iNumCityStates, self.player_ID_list, self.bTeamGame, self.teams_with_major_civs, self.number_civs_per_team = GetPlayerAndTeamInfo()
	if Option_isolation_rejection == 1 or Option_isolation_rejection == 2 then
		accept_map = true
	end
	-- isolation stuff
	if Option_isolation_rejection ~= 1 then

		local player_plots = {}
		local player_coastal_bias = {}
		for l = 1, self.iNumCivs do
			table.insert(player_plots, Players[self.player_ID_list[l]]:GetStartingPlot())
			table.insert(player_coastal_bias, CivNeedsCoastalStart(GameInfo.Civilizations[Players[self.player_ID_list[l]]:GetCivilizationType()].Type))
		end

		local cs_plots = {}
		for cs_number = 1, self.iNumCityStates do
			if self.city_state_validity_table[cs_number] == true then
				local data_table = self.cityStatePlots[cs_number];
				local x = data_table[1];
				local y = data_table[2];
				table.insert(cs_plots, Map.GetPlot(x, y))
			end
		end

		local land_graph, total_flow_graph = CalculateFlows(player_plots, 24, true, cs_plots, 2, 2.0)
		local land_graph_territory, total_flow_graph_territory = CalculateFlows(player_plots, 36, true, cs_plots, 8, 0.5)
		-- local back_flow_plots = {}
		-- for y = 0, iH - 1 do
		-- 	for x = 0, iW - 1 do
		-- 		local i = xy_to_i(x, y, iW, iH);
		-- 		if total_flow_graph[i] > 0 then
		-- 			table.insert(back_flow_plots, Map.GetPlot(x, y))
		-- 		end
		-- 	end
		-- end

		-- local back_trace, total_back_flow_graph = CalculateFlows(back_flow_plots, 32, true, cs_plots, 2)

		-- dump_map(total_flow_graph)
		-- dump_map(back_trace)
		-- dump_map(total_back_flow_graph)

		local flow_from_to = {}
		local flow_first = {}
		local flow_second = {}
		local flow_third = {}
		local land_sums = {}
		for l = 1, self.iNumCivs do
			land_sums[l] = 0
			flow_from_to[l] = {}
			flow_first[l] = 0.0
			flow_second[l] = 0.0
			flow_third[l] = 0.0
			for p = 1, self.iNumCivs do
				flow_from_to[l][p] = 0.0
			end
		end

		
		for y = 0, iH - 1 do
			for x = 0, iW - 1 do
				local i = xy_to_i(x, y, iW, iH);
				if total_flow_graph[i] > 0.0 then
					local adj_is = adj_is_cache[i];
					-- land_sums[land_graph[i]] = land_sums[land_graph[i]]+1
					for loop2, adj_i in ipairs(adj_is) do
						-- local adj_x, adj_y = i_to_xy(adj_i, iW, iH);
						if land_graph[adj_i] ~= nil then
							if land_graph[adj_i] ~= 0 then
								if land_graph[adj_i] ~= land_graph[i] then
									flow_from_to[land_graph[i]][land_graph[adj_i]] = flow_from_to[land_graph[i]][land_graph[adj_i]]+total_flow_graph[i]
									-- print(flow_from_to[land_graph[i]][land_graph[adj_i]])
								end
							end
						end
					end
				end
				if total_flow_graph_territory[i] > -1.0 then
					land_sums[land_graph_territory[i]] = land_sums[land_graph_territory[i]]+1
				end
			end
		end

		

		local worst_ratio = 1.0
		
		if Option_isolation_rejection > 2 then
			for l = 1, self.iNumCivs do
				for p = 1, self.iNumCivs do
					local land_ratio = land_sums[l]/math.max(1, land_sums[p])
					if land_ratio < worst_ratio then
						worst_ratio = land_ratio
					end
				end
			end
		end

		-- local Option_prox_cs = Map.GetCustomOption(44)
		local prox_cs = false
		if Option_prox_cs == 1 then
			prox_cs = true
		else
			-- use a different pulse that doesn't have friction on CS
			local land_graph2, total_flow_graph2 = CalculateFlows(player_plots, 50, false, {}, 0, 0.5)
			local player_hits = {}
			local missed_player = false
			for cs_number = 1, self.iNumCityStates do
				if self.city_state_validity_table[cs_number] == true then
					local data_table = self.cityStatePlots[cs_number];
					local cs_x = data_table[1];
					local cs_y = data_table[2];
					player_hits[land_graph2[xy_to_i(cs_x, cs_y, iW, iH)]] = true
				end
			end
			-- print("PLAYER HITS")
			-- print(dump(player_hits))
			for l = 1, self.iNumCivs do
				if player_hits[l] == nil then
					missed_player = true
				end
			end
			if missed_player == false then
				prox_cs = true
			end
			-- dump_map(land_graph2)
		end


		-- new distance factor
		-- local Option_min_distance = Map.GetCustomOption(43)
		local min_dist = 99
		if Option_min_distance ~= 1 then
			min_dist = 5+Option_min_distance
		end
		local min_acceptable = true
		
		for l = 1, self.iNumCivs do
			for p = 1, self.iNumCivs do

				local player_plot1 = Players[self.player_ID_list[l]]:GetStartingPlot()
				local player_plot2 = Players[self.player_ID_list[p]]:GetStartingPlot()

				local deltaX = math.abs(player_plot1:GetX()-player_plot2:GetX())
				-- wrapping
				if deltaX > math.floor(iW / 2) and Map:IsWrapX() then 
					deltaX = math.floor(iW / 2) - (deltaX % math.floor(iW / 2))
				end

				local deltaY = math.abs(player_plot1:GetY()-player_plot2:GetY())

				local pDistance = math.sqrt( (deltaX)^2 + (deltaY)^2 );

				local iso_factor = (0.75-(pDistance/26.0))*2.8; -- was 3.3
				local iso_factor = 1.0/(1+(math.exp(-iso_factor))^2);

				flow_from_to[l][p] = flow_from_to[l][p]*iso_factor*3.8

				if l ~= p then
					if pDistance < min_dist then
						min_acceptable = false
					end
				end

			end
		end

		local region_adjs = {}
		local topology_thresh = 0.0
		if Option_isolation_rejection == 3 then
			topology_thresh = 5.0
		elseif Option_isolation_rejection == 3 then
			topology_thresh = 5.75
		elseif Option_isolation_rejection == 5 then
			topology_thresh = 6.5
		end

		for l = 1, self.iNumCivs do
			region_adjs[l] = {}
			for p = 1, self.iNumCivs do
				if flow_from_to[l][p] > topology_thresh or l == p then
					region_adjs[l][p] = true
				end

				if flow_from_to[l][p] > flow_first[l] then
					flow_third[l] = flow_second[l]
					flow_second[l] = flow_first[l]
					flow_first[l] = flow_from_to[l][p]
				elseif flow_from_to[l][p] > flow_second[l] then
					flow_third[l] = flow_second[l]
					flow_second[l] = flow_from_to[l][p]
				elseif flow_from_to[l][p] > flow_third[l] then
					flow_third[l] = flow_from_to[l][p]
				end
			end
		end


		local topology_check = true

		if Option_isolation_rejection > 2 then
			for l = 1, self.iNumCivs do
				for p = 1, self.iNumCivs do
					if l ~= p then
						local reg_d = {}
						GraphSuspendedBFS(region_adjs[l], reg_d, region_adjs, 1, p)
						if tablelength(reg_d) < self.iNumCivs-1 then
							topology_check = false
						end
					end
				end
			end
		end
		--- old method

		-- local region_depth_adjs = {}
		-- for l = 1, self.iNumCivs do
		-- 	local reg_d = {}
		-- 	GraphBFS(region_adjs[l], reg_d, region_adjs, 1)
		-- 	region_depth_adjs[l] = reg_d
		-- end
		

		
		-- for l = 1, self.iNumCivs do
		-- 	local far_count = 0
		-- 	if tablelength(region_depth_adjs[l]) < 6 then
		-- 		topology_check = false
		-- 	else
		-- 		for p = 1, self.iNumCivs do
		-- 			if region_depth_adjs[l][p] > 2 then
		-- 				far_count = far_count+1
		-- 			end
		-- 			if region_depth_adjs[l][p] > 3 then
		-- 				topology_check = false
		-- 			end
		-- 		end
		-- 		if far_count > 1 then
		-- 			topology_check = false
		-- 		end
		-- 	end
		-- end
		-- dump_map(land_graph)
		-- print(dump(region_adjs))
		-- print(dump(region_depth_adjs))
		-- print("TOPOLOGY CHECK: " .. tostring(topology_check))
		-- dump_map(total_flow_graph)

		local most_isolated = 1000.0
		local worst_player = 0

		local iso_scores = {}

		for l = 1, self.iNumCivs do
			local isolation_score = flow_first[l]*0.1+flow_second[l]*0.85+flow_third[l]*0.85
			iso_scores[l] = isolation_score
			if isolation_score < most_isolated then
				most_isolated = isolation_score
				worst_player = l
			end
		end

		local iso_thresh = 0.0
		if Option_isolation_rejection == 3 then
			iso_thresh = 5.0
		elseif Option_isolation_rejection == 4 then
			iso_thresh = 7.0
		elseif Option_isolation_rejection == 5 then
			iso_thresh = 9.0
		end

		local iso_check  = most_isolated > iso_thresh


		-- spawn validity check


		local lux_ids = {}
		lux_ids[GameInfo.Resources.RESOURCE_WHALE.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_PEARLS.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_IVORY.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_FUR.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_SILK.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_DYE.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_SPICES.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_SUGAR.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_COTTON.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_WINE.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_INCENSE.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_GOLD.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_SILVER.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_GEMS.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_MARBLE.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_COPPER.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_SALT.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_CITRUS.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_TRUFFLES.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_CRAB.ID] = 0
		lux_ids[GameInfo.Resources.RESOURCE_COCOA.ID] = 0


		if beta_using_lekmod then
			lux_ids[GameInfo.Resources.RESOURCE_COFFEE.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_TEA.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_TOBACCO.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_AMBER.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_JADE.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_OLIVE.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_PERFUME.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_CORAL.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_LAPIS.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_OBSIDIAN.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_COCONUT.ID] = 0
		end

		if beta_using_nova then
			lux_ids[GameInfo.Resources.RESOURCE_BEER.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_HONEY.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_COGNAC.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_CHEESE.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_RICE.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_STEEL.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_PLATINUM.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_SULFUR.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_POTATO.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_BARLEY.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_PINEAPPLE.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_LIMESTONE.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_FEATHERS.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_CAVIAR.ID] = 0
			lux_ids[GameInfo.Resources.RESOURCE_RED_CAVIAR.ID] = 0
		end


		local spawn_validity = true
		if Option_spawn_validation == 2 then
			for player_index, pPlot in ipairs(player_plots) do
				local needs_coast = player_coastal_bias[player_index]
				if pPlot:IsCoastalLand(50) ~= needs_coast then
					spawn_validity = false
				end
				p_i = xy_to_i(pPlot:GetX(), pPlot:GetY(), iW, iH)
				all_rings = {}
				ring1 = {}
				ring2 = {}
				ring3 = {}
				all_rings[p_i] = 1
				ring1[p_i] = 1

				local adj_is1 = adj_is_cache[p_i]
				for loop1, adj_i1 in ipairs(adj_is1) do
					if all_rings[adj_i1] == nil then
						all_rings[adj_i1] = 1
						ring1[adj_i1] = 1
					end
				end

				for adj_i1, dumby in pairs(ring1) do
					local adj_is2 = adj_is_cache[adj_i1]
					for loop2, adj_i2 in ipairs(adj_is2) do
						if all_rings[adj_i2] == nil then
							all_rings[adj_i2] = 1
							ring2[adj_i2] = 1
						end
					end
				end
				for adj_i2, dumby in pairs(ring2) do
					local adj_is3 = adj_is_cache[adj_i2]
					for loop3, adj_i3 in ipairs(adj_is3) do
						if all_rings[adj_i3] == nil then
							all_rings[adj_i3] = 1
							ring3[adj_i3] = 1
						end
					end
				end

				local block_total = 0.0
				local lux_count = 0
				local horse_count = 0
				local iron_count = 0
				local coal_count = 0
				local oil_count = 0

				for i, dumby in pairs(all_rings) do
					local x, y = i_to_xy(i, iW, iH)
					local plot = Map.GetPlot(x, y)
					if plot ~= nil then
						local plotType = plot:GetPlotType()
						local resourceType = plot:GetResourceType()
						if lux_ids[resourceType] ~= nil then
							lux_count = lux_count+1
						elseif resourceType == GameInfo.Resources.RESOURCE_HORSE.ID then
							horse_count = horse_count+1
						elseif resourceType == GameInfo.Resources.RESOURCE_IRON.ID then
							iron_count = iron_count+1
						elseif resourceType == GameInfo.Resources.RESOURCE_COAL.ID then
							coal_count = coal_count+1
						elseif resourceType == GameInfo.Resources.RESOURCE_OIL.ID then
							oil_count = oil_count+1
						end
						--get blocks
						if plot:GetPlotType() == PlotTypes.PLOT_MOUNTAIN then
							if ring1[i] ~= nil then
								block_total = block_total+5.0
							elseif ring2[i] ~= nil then
								block_total = block_total+3.0
							elseif ring3[i] ~= nil then
								block_total = block_total+2.0
							end
						end

						if plot:IsLake() then
							if ring1[i] ~= nil then
								block_total = block_total+4.0
							elseif ring2[i] ~= nil then
								block_total = block_total+2.0
							elseif ring3[i] ~= nil then
								block_total = block_total+1.0
							end
						end

					end
				end

				if block_total > 17.0 then 
					spawn_validity = false
				end
				if lux_count ~= 4 then
					spawn_validity = false
				end
				if horse_count < 1 then
					spawn_validity = false
				end
				if iron_count < 1 then
					spawn_validity = false
				end
				if coal_count < 1 then
					spawn_validity = false
				end
				if oil_count < 2 then
					spawn_validity = false
				end
			end
		end

		local biggest_area = Map.FindBiggestArea(false);
		local iBiggestAreaID = biggest_area:GetID();


		local final_choke_pass = true
		if Option_tectonic_mounts == 2 then
			for y = math.ceil(iH * 2 / 5), math.ceil((iH - 1) * 3 / 5) do
				local entry_count = 0
				for x = 0, iW - 1 do
					local plot = Map.GetPlot(x, y);
					local i = xy_to_i(x, y, iW, iH)
					if plot:GetArea() == iBiggestAreaID and BETA_TECTONIC_LANDS[i] < 1 then
						entry_count = entry_count+1
					end
				end
				if entry_count < 10 then
					final_choke_pass = false
				end
			end

			
			for x =  math.ceil(iW * 2 / 5), math.ceil((iW - 1) * 3 / 5) do
				local entry_count = 0
				for y = 0, iH - 1 do
					local plot = Map.GetPlot(x, y);
					local i = xy_to_i(x, y, iW, iH)
					if plot:GetArea() == iBiggestAreaID and BETA_TECTONIC_LANDS[i] < 1 then
						entry_count = entry_count+1
					end
				end
				if entry_count < 10 then
					final_choke_pass = false
				end
			end
		end

		-- local main_tile_count = 0
		-- local main_horse_count = 0
		-- local islands_map = table.fill(0, iW * iH)
		-- for x = 0, iW-1 do
		-- 	for y = 0, iH - 1 do
		-- 		local plot = Map.GetPlot(x, y);
		-- 		local i = xy_to_i(x, y, iW, iH)
		-- 		local resType = plot:GetResourceType()
		-- 		if plot:GetArea() ~= iBiggestAreaID and plot:GetPlotType() ~= PlotTypes.PLOT_OCEAN then
		-- 			islands_map[i] = 1
		-- 		end
		-- 		-- if plot:GetArea() == iBiggestAreaID and plot:IsCoastalLand(50) then
		-- 		-- 	if plot:GetPlotType() == PlotTypes.PLOT_LAND then
		-- 		-- 		main_tile_count = main_tile_count + 1
		-- 		-- 	end

		-- 		-- 	if plot:GetPlotType() == PlotTypes.PLOT_HILLS then
		-- 		-- 		main_tile_count = main_tile_count + 1
		-- 		-- 		main_horse_count = main_horse_count + 1
		-- 		-- 	end
		-- 		-- end
		-- 		-- if plot:IsNWOfRiver() then
		-- 		-- 	main_tile_count = main_tile_count + 1
		-- 		-- end
		-- 		-- if plot:IsNEOfRiver() then
		-- 		-- 	main_tile_count = main_tile_count + 1
		-- 		-- 	-- lux_ids[resType] = lux_ids[resType]+1
		-- 		-- end
		-- 	end
		-- end

		-- local blob_graph, island_blobs = get_blobs(islands_map)

		-- for loop, blob in ipairs(island_blobs) do
		-- 	local land_count = 0
		-- 	local hill_count = 0
		-- 	for i, dumby in pairs(blob) do
		-- 		local x, y = i_to_xy(i, iW, iH)
		-- 		local plot = Map.GetPlot(x,y)
		-- 		local plotType = plot:GetPlotType()
		-- 		if plotType == PlotTypes.PLOT_LAND then
		-- 			land_count = land_count+1
		-- 		end
		-- 		if plotType == PlotTypes.PLOT_HILLS then
		-- 			land_count = land_count+1
		-- 			hill_count = hill_count+1
		-- 		end
		-- 	end
		-- 	if land_count > 0 then
		-- 		print("ISLAND HILLS " .. hill_count)
		-- 		print("ISLAND TILES " .. land_count)
		-- 	end
		-- end


		-- -- for resType, resCount in pairs(lux_ids) do 
		-- -- 	if resCount > 1 then
		-- -- 		main_tile_count = main_tile_count + resCount-1
		-- -- 	end
		-- -- end

		-- print("MAINLAND TILES " .. main_horse_count/math.max(1, main_tile_count))

	
		-- local fail_data = table.fill(1, 6)
		-- if iso_check == false then
		-- 	print("ISOLATION FAILED")
		-- 	fail_data[1] = 0
		-- end
		-- if min_acceptable == false then
		-- 	print("MIN DISTANCE FAILED")
		-- 	fail_data[2] = 0
		-- end
		-- if prox_cs == false then
		-- 	print("PROXIMAL CS FAILED")
		-- 	fail_data[3] = 0
		-- end
		-- if topology_check == false then
		-- 	print("TOPOLOGY FAILED")
		-- 	fail_data[4] = 0
		-- end
		-- if (worst_ratio > 0.45) == false then
		-- 	print("LAND RATIO FAILED")
		-- 	fail_data[5] = 0
		-- end
		-- if spawn_validity == false then
		-- 	print("SPAWN FAILED")
		-- 	fail_data[6] = 0
		-- end



		-- print("FAIL READOUT:")
		-- print(dump(fail_data))
		-- print("FAIL READOUT OVER")


		if iso_check and min_acceptable and prox_cs and topology_check and worst_ratio > 0.45 and spawn_validity and final_choke_pass then
			accept_map = true
		end
		if Option_isolation_rejection == 2 then
			for id, player in pairs(Players) do
				local iso_output = ""
				for l, iso_score in pairs(iso_scores) do
					iso_output = iso_output .. "Player " .. l .." Isolation Score: " .. iso_score .. "\n"
				end
				-- player:AddNotification(NotificationTypes.NOTIFICATION_GENERIC, "Player " .. worst_player .. " Has the Worst Isolation Score of: " .. most_isolated, "Player Connectivity")
				player:AddNotification(NotificationTypes.NOTIFICATION_GENERIC, iso_output, "Player Connectivity")
			end
		end
	end

	-- Activate for debug only
	-- self:PrintFinalResourceTotalsToLog()

	

	

	return accept_map
	--
end

-- added flexy-lux option

function AssignStartingPlots:PlaceSpecificNumberOfResources(resource_ID, quantity, amount,
	                         ratio, impact_table_number, min_radius, max_radius, plot_list)
	-- This function needs to receive seven numbers and one table.
	--
	-- Resource_ID is the type of resource to place.
	-- Quantity is the in-game quantity of the resource, or 0 if unquantified resource type.
	-- Amount is the number of plots intended to receive an assignment of this resource.
	--
	-- Ratio should be > 0 and <= 1 and is what determines when secondary and tertiary lists 
	-- come in to play. The actual ratio is (AmountOfResource / PlotsInList). For instance, 
	-- if we are assigning Sugar resources to Marsh, then if we are to assign eight Sugar 
	-- resources, but there are only four Marsh plots in the list, a ratio of 1 would assign
	-- a Sugar to every single marsh plot, and then have to return an unplaced value of 4; 
	-- but a ratio of 0.5 would assign only two Sugars to the four marsh plots, and return a 
	-- value of 6. Any ratio less than or equal to 0.25 would assign one Sugar and return
	-- seven, as the ratio results will be rounded up not down, to the nearest integer.
	--
	-- Impact tables: -1 = ignore, 1 = strategic, 2 = luxury, 3 = bonus, 4 = fish
	-- Radius is amount of impact to place on this table when placing a resource.
	--
	-- nil tables are not acceptable but empty tables are fine
	--
	-- The plot lists will be processed sequentially, so randomize them in advance.
	-- 
	
	--print("-"); print("PlaceSpecificResource called. ResID:", resource_ID, "Quantity:", quantity, "Amount:", amount, "Ratio:", ratio);
	

	if plot_list == nil then
		--print("Plot list was nil! -PlaceSpecificNumberOfResources");
		return
	end
	local bCheckImpact = false;
	local impact_table = {};
	if impact_table_number == 1 then
		bCheckImpact = true;
		impact_table = self.strategicData;
	elseif impact_table_number == 2 then
		bCheckImpact = true;
		impact_table = self.luxuryData;
	elseif impact_table_number == 3 then
		bCheckImpact = true;
		impact_table = self.bonusData;
	elseif impact_table_number == 4 then
		bCheckImpact = true;
		impact_table = self.fishData;
	elseif impact_table_number == 8 then
		bCheckImpact = true;
		impact_table = self.seaOilData;
	end
	-- local iW, iH = Map.GetGridSize();
	local iNumLeftToPlace = amount;
	local iNumPlots = table.maxn(plot_list);
	local iNumResources = math.min(amount, math.ceil(ratio * iNumPlots));
	-- Main loop
	for place_resource = 1, iNumResources do
		for loop, plotIndex in ipairs(plot_list) do
			if bCheckImpact == false or impact_table[plotIndex] == 0 then
				local x = (plotIndex - 1) % iW;
				local y = (plotIndex - x - 1) / iW;
				local res_plot = Map.GetPlot(x, y)
				local i = xy_to_i(x, y, iW, iH)
				if res_plot:GetResourceType(-1) == -1 then -- Placing this resource in this plot.
					if Option_tectonic_mounts == 1 then
						res_plot:SetResourceType(resource_ID, quantity);
						self.amounts_of_resources_placed[resource_ID + 1] = self.amounts_of_resources_placed[resource_ID + 1] + quantity;
						--print("-"); print("Placed Resource#", resource_ID, "at Plot", x, y);
						self.totalLuxPlacedSoFar = self.totalLuxPlacedSoFar + 1;
						iNumLeftToPlace = iNumLeftToPlace - 1;
						if bCheckImpact == true then
							local res_addition = 0;
							if max_radius > min_radius then
								res_addition = Map.Rand(1 + (max_radius - min_radius), "Resource Radius - Place Resource LUA");
							end
							local rad = min_radius + res_addition;
							if Option_flexy_lux == 2 and impact_table_number == 2 and rad == 3 then
								rad = 2+Map.Rand(3, "Flexy Lux Radius");
							elseif Option_flexy_lux == 3 and impact_table_number == 2 and rad == 3 then
								rad = 2+Map.Rand(2, "Flexy Lux Radius");
							elseif Option_flexy_lux == 4 and impact_table_number == 2 and rad == 3 then
								rad = 2+math.min(Map.Rand(2, "Flexy Lux Radius"), Map.Rand(2, "Flexy Lux Radius"));
							end
							self:PlaceResourceImpact(x, y, impact_table_number, rad);
							
						end
						break
					else
						if (res_plot:GetPlotType() == PlotTypes.PLOT_OCEAN and BETA_TECTONIC_LANDS[i] > 0) == false then
							res_plot:SetResourceType(resource_ID, quantity);
							self.amounts_of_resources_placed[resource_ID + 1] = self.amounts_of_resources_placed[resource_ID + 1] + quantity;
							--print("-"); print("Placed Resource#", resource_ID, "at Plot", x, y);
							self.totalLuxPlacedSoFar = self.totalLuxPlacedSoFar + 1;
							iNumLeftToPlace = iNumLeftToPlace - 1;
							if bCheckImpact == true then
								local res_addition = 0;
								if max_radius > min_radius then
									res_addition = Map.Rand(1 + (max_radius - min_radius), "Resource Radius - Place Resource LUA");
								end
								local rad = min_radius + res_addition;
								if Option_flexy_lux == 2 and impact_table_number == 2 and rad == 3 then
									rad = 2+Map.Rand(3, "Flexy Lux Radius");
								elseif Option_flexy_lux == 3 and impact_table_number == 2 and rad == 3 then
									rad = 2+Map.Rand(2, "Flexy Lux Radius");
								elseif Option_flexy_lux == 4 and impact_table_number == 2 and rad == 3 then
									rad = 2+math.min(Map.Rand(2, "Flexy Lux Radius"), Map.Rand(2, "Flexy Lux Radius"));
								end
								self:PlaceResourceImpact(x, y, impact_table_number, rad);
								
							end
							break
						end
					end
				end
			end
		end
	end
	return iNumLeftToPlace
end


-- added option to override rejected luxes

function AssignStartingPlots:GetRandomLuxuriesTargetNumber()

	-- local Option_lux_variety = Map.GetCustomOption(38);

	--[[ MOD.Barathor:
		 This data was separated out to allow easy replacement in map scripts.
		 With more luxuries available, this ensures that the total luxuries used each game
		 still match the default game, except for Huge, which really needed a few more anyway! 
	local worldsizes = {							
		[GameInfo.Worlds.WORLDSIZE_DUEL.ID] = 4,
		[GameInfo.Worlds.WORLDSIZE_TINY.ID] = 7,
		[GameInfo.Worlds.WORLDSIZE_SMALL.ID] = 12,
		[GameInfo.Worlds.WORLDSIZE_STANDARD.ID] = 14,
		[GameInfo.Worlds.WORLDSIZE_LARGE.ID] = 16,
		[GameInfo.Worlds.WORLDSIZE_HUGE.ID] = 18,
		}
	local maxRandoms = worldsizes[Map.GetWorldSize()]
	]]

	--HB base number of luxes avaliable on the chosen map X & Y size
	-- max is 30, min 4
	-- local iW, iH = Map.GetGridSize();

	local LandXY = iW * iH
	local maxRandoms = 30
	local baseLuxCount = 4

	if LandXY < 6700 and Option_lux_variety == 1 then
		maxRandoms = (LandXY-720)/((2560-720)/8)+baseLuxCount
	end

	print("@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@ LUX COUNT @@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@");
	print("Random Lux Count: " .. maxRandoms);
	print("@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@");

	return maxRandoms
end

-- tuned fish rates to account for extra islands, surface area, and lake fish

function AssignStartingPlots:PlaceStrategicAndBonusResources()

	-- local Option_lake_fish = Map.GetCustomOption(37)
	-- KEY: {Resource ID, Quantity (0 = unquantified), weighting, minimum radius, maximum radius}
	-- KEY: (frequency (1 per n plots in the list), impact list number, plot list, resource data)
	--
	-- The radius creates a zone around the plot that other resources of that
	-- type will avoid if possible. See ProcessResourceList for impact numbers.
	--
	-- Order of placement matters, so changing the order may affect a later dependency.
	
	-- Adjust amounts, if applicable, based on Resource Setting.
	local uran_amt, horse_amt, oil_amt, iron_amt, coal_amt, alum_amt = self:GetMajorStrategicResourceQuantityValues()
	
	-- Adjust appearance rate per Resource Setting chosen by user.
	local bonus_multiplier = 0.65;

	if self.resource_setting == 1 then -- Near to nothing
		bonus_multiplier = 1;
	elseif self.resource_setting == 2 then -- 
		bonus_multiplier = 0.90;
	elseif self.resource_setting == 3 then -- 
		bonus_multiplier = 0.80;
	elseif self.resource_setting == 4 then -- 
		bonus_multiplier = 0.75;
	elseif self.resource_setting == 6 then -- 
		bonus_multiplier = 0.55;
	elseif self.resource_setting == 7 then -- 
		bonus_multiplier = 0.45;
	elseif self.resource_setting == 8 then -- 
		bonus_multiplier = 0.35;
	elseif self.resource_setting == 9 then -- 
		bonus_multiplier = 0.25;
	elseif self.resource_setting == 10 then -- filled the map full
		bonus_multiplier = 0.15;
	end

	-- Place Strategic resources.
	print("Map Generation - Placing Strategics");
	local resources_to_place = {
	{self.oil_ID, oil_amt, 65, 1, 4},
	{self.uranium_ID, uran_amt, 35, 1, 4} };
	self:ProcessResourceList(7, 1, self.marsh_list, resources_to_place)

	local resources_to_place = {
	{self.oil_ID, oil_amt, 55, 1, 5},
	{self.aluminum_ID, alum_amt, 15, 1, 2},
	{self.iron_ID, iron_amt, 35, 1, 2} };
	self:ProcessResourceList(16, 1, self.tundra_flat_no_feature, resources_to_place)

	local resources_to_place = {
	{self.oil_ID, oil_amt, 65, 1, 5},
	{self.aluminum_ID, alum_amt, 15, 1, 2},
	{self.iron_ID, iron_amt, 20, 1, 2} };
	self:ProcessResourceList(15, 1, self.snow_flat_list, resources_to_place)

	local resources_to_place = {
	{self.oil_ID, oil_amt, 70, 1, 2},
	{self.iron_ID, iron_amt, 30, 1, 2} };
	self:ProcessResourceList(11, 1, self.desert_flat_no_feature, resources_to_place)

	local resources_to_place = {
	{self.iron_ID, iron_amt, 26, 1, 3},
	{self.coal_ID, coal_amt, 35, 1, 3},
	{self.aluminum_ID, alum_amt, 39, 1, 3} };
	self:ProcessResourceList(22, 1, self.hills_list, resources_to_place)

	local resources_to_place = {
	{self.coal_ID, coal_amt, 30, 1, 2},
	{self.uranium_ID, uran_amt, 70, 1, 2} };
	self:ProcessResourceList(33, 1, self.jungle_flat_list, resources_to_place)
	local resources_to_place = {
	{self.coal_ID, coal_amt, 25, 1, 2},
	{self.oil_ID, oil_amt, 25, 1, 5},
	{self.uranium_ID, uran_amt, 50, 10, 0} };
	self:ProcessResourceList(39, 1, self.forest_flat_list, resources_to_place)

	local resources_to_place = {
	{self.horse_ID, horse_amt, 100, 1, 5} };
	self:ProcessResourceList(10, 1, self.dry_grass_flat_no_feature, resources_to_place)
	local resources_to_place = {
	{self.horse_ID, horse_amt, 100, 1, 5} };
	self:ProcessResourceList(10, 1, self.plains_flat_no_feature, resources_to_place)

	self:AddModernMinorStrategicsToCityStates() -- Added spring 2011
	
	self:PlaceSmallQuantitiesOfStrategics(23 * bonus_multiplier, self.land_list);
	
	self:PlaceOilInTheSea();

	
	-- Check for low or missing Strategic resources
	if self.amounts_of_resources_placed[self.iron_ID + 1] < 8 then
		--print("Map has very low iron, adding another.");
		local resources_to_place = { {self.iron_ID, iron_amt, 100, 0, 0} };
		self:ProcessResourceList(99999, 1, self.hills_list, resources_to_place) -- 99999 means one per that many tiles: a single instance.
	end
	if self.amounts_of_resources_placed[self.iron_ID + 1] < 4 * self.iNumCivs then
		--print("Map has very low iron, adding another.");
		local resources_to_place = { {self.iron_ID, iron_amt, 100, 0, 0} };
		self:ProcessResourceList(99999, 1, self.land_list, resources_to_place)
	end
	if self.amounts_of_resources_placed[self.horse_ID + 1] < 4 * self.iNumCivs then
		print("Map has very low horse, adding another.");
		local resources_to_place = { {self.horse_ID, horse_amt, 100, 0, 0} };
		self:ProcessResourceList(99999, 1, self.plains_flat_no_feature, resources_to_place)
		
		--print("Map has very low horse, adding another.");
		local resources_to_place = { {self.horse_ID, horse_amt, 100, 0, 0} };
		self:ProcessResourceList(99999, 1, self.dry_grass_flat_no_feature, resources_to_place)
	end
	if self.amounts_of_resources_placed[self.coal_ID + 1] < 8 then
		--print("Map has very low coal, adding another.");
		local resources_to_place = { {self.coal_ID, coal_amt, 100, 0, 0} };
		self:ProcessResourceList(99999, 1, self.hills_list, resources_to_place)
	end
	if self.amounts_of_resources_placed[self.coal_ID + 1] < 4 * self.iNumCivs then
		--print("Map has very low coal, adding another.");
		local resources_to_place = { {self.coal_ID, coal_amt, 100, 0, 0} };
		self:ProcessResourceList(99999, 1, self.land_list, resources_to_place)
	end
	if self.amounts_of_resources_placed[self.oil_ID + 1] < 4 * self.iNumCivs then
		print("Map has very low oil, adding another.");
		local resources_to_place = { {self.oil_ID, oil_amt, 100, 0, 0} };
		self:ProcessResourceList(99999, 1, self.land_list, resources_to_place)
	end
	if self.amounts_of_resources_placed[self.aluminum_ID + 1] < 4 * self.iNumCivs then
		--print("Map has very low aluminum, adding another.");
		local resources_to_place = { {self.aluminum_ID, alum_amt, 100, 0, 0} };
		self:ProcessResourceList(99999, 1, self.hills_list, resources_to_place)
	end
	
	while self.amounts_of_resources_placed[self.uranium_ID + 1] < 5 * self.iNumCivs do
		print("Map has very low uranium, adding another.");
		local resources_to_place = { {self.uranium_ID, uran_amt, 100, 0, 0} };
		self:ProcessResourceList(99999, 1, self.land_list, resources_to_place)
	end
	
	
	-- Place Bonus Resources
	print("Map Generation - Placing Bonuses");
	
	if self._lek_coastal_refish then


		-- local iW, iH = Map.GetGridSize()
		local plotDataImmediateCoast = {};
		local plotDataNextToImmediateCoast ={};
		local plotDataIsThreeFromMainland = {};

		plotDataImmediateCoast, plotDataNextToImmediateCoast = GenerateMainlandExpandedCoastData();
		plotDataIsThreeFromMainland = GenerateThreeFromMainlandCoast(plotDataImmediateCoast, plotDataNextToImmediateCoast);

		table.fill(self.mainland_coast_list, false, iW * iH);
		table.fill(self.mainland_coast_list_inner, false, iW * iH);
		table.fill(self.mainland_coast_list_second, false, iW * iH);
		table.fill(self.mainland_coast_list_outer, false, iW * iH);

		local temp_list_pangaea = {};
		local temp_list_pangaea_inner = {};
		local temp_list_pangaea_second = {};
		local temp_list_pangaea_outer = {};

		-- create a single combined mainland coast list *and* separate
		for x = 0, iW - 1 do
			for y = 0, iH - 1 do
				local i = iW * y + x + 1;
				local test_plot = Map.GetPlot(x, y)
				if plotDataImmediateCoast[i] == true then
					self.mainland_coast_list[i] = true;
					self.mainland_coast_list_inner[i] = true;
					-- local test_plot = Map.GetPlot(x, y);
					table.insert(temp_list_pangaea, i);
					table.insert(temp_list_pangaea_inner, i);
				elseif plotDataNextToImmediateCoast[i] == true then
					self.mainland_coast_list[i] = true;
					self.mainland_coast_list_second[i] = true;
					-- local test_plot = Map.GetPlot(x, y);
					table.insert(temp_list_pangaea, i);
					table.insert(temp_list_pangaea_second, i);
				elseif plotDataIsThreeFromMainland[i] == true then
					self.mainland_coast_list[i] = true;
					self.mainland_coast_list_outer[i] = true;
					-- local test_plot = Map.GetPlot(x, y);
					table.insert(temp_list_pangaea, i);
					table.insert(temp_list_pangaea_outer, i);
				end
			end
		end

		local fish_coast_inner = GetShuffledCopyOfTable(temp_list_pangaea_inner)
		local fish_coast_second = GetShuffledCopyOfTable(temp_list_pangaea_second)
		local fish_coast_outer = GetShuffledCopyOfTable(temp_list_pangaea_outer)

		if Option_tectonic_mounts == 1 then
			self:PlaceFishMainland(3 * bonus_multiplier, fish_coast_inner);
			self:PlaceFishMainland(8 * bonus_multiplier, fish_coast_second);
			self:PlaceFishMainland(15 * bonus_multiplier, fish_coast_outer);
		else
			self:PlaceFishMainland(3 * bonus_multiplier + (0.15*1.75), fish_coast_inner);
			self:PlaceFishMainland(8 * bonus_multiplier + (0.4*1.75), fish_coast_second);
			self:PlaceFishMainland(15 * bonus_multiplier + (0.75*1.75), fish_coast_outer);
		end

	elseif self.method == 1 then

		-- local iW, iH = Map.GetGridSize()
		local plotDataImmediateCoast = {};
		local plotDataNextToImmediateCoast ={};
		local plotDataIsThreeFromMainland = {};

		plotDataImmediateCoast, plotDataNextToImmediateCoast = GenerateMainlandExpandedCoastData();
		plotDataIsThreeFromMainland = GenerateThreeFromMainlandCoast(plotDataImmediateCoast, plotDataNextToImmediateCoast);

		table.fill(self.mainland_coast_list, false, iW * iH);

		-- create a single combined maniland coast list
		for x = 0, iW - 1 do
			for y = 0, iH - 1 do
				local i = iW * y + x + 1;
				if plotDataImmediateCoast[i] == true or plotDataNextToImmediateCoast[i] == true or plotDataIsThreeFromMainland[i] == true then
					self.mainland_coast_list[i] = true;
				end
			end
		end

		local temp_list_panagaea = {};

		for x = 0, iW - 1 do
			for y = 0, iH - 1 do
				local i = iW * y + x + 1;
				local test_plot = Map.GetPlot(x, y);
				if self.mainland_coast_list[i] == true then	
					table.insert(temp_list_panagaea, i);
				end
			end
		end

		local fish_list_b = {}

		for x = 0, iW - 1 do
			for y = 0, iH - 1 do
				local i = iW * y + x + 1;
				local test_plot = Map.GetPlot(x, y);
				if self.mainland_coast_list[i] == true or (Option_lake_fish == 2 and test_plot:IsLake() == true) then	
					table.insert(fish_list_b, i);
					if((Option_lake_fish == 2 and test_plot:IsLake() == true)) then
						table.insert(fish_list_b, i);
						table.insert(fish_list_b, i);
						table.insert(fish_list_b, i);
						table.insert(fish_list_b, i);
					end
				end
			end
		end

		self.coast_list_panagaea = GetShuffledCopyOfTable(temp_list_panagaea)
		
		-- self:PlaceFishMainland(10 * bonus_multiplier + fish_boost, self.coast_list_panagaea);
		-- print("FISHINESS HERE")
		if Option_tectonic_mounts == 1 then
			self:PlaceFishMainland(10 * bonus_multiplier, GetShuffledCopyOfTable(fish_list_b));
		else
			self:PlaceFishMainland(10 * bonus_multiplier + (0.5*1.75), GetShuffledCopyOfTable(fish_list_b));
		end
	end

	if self._lek_coastal_refish then
		-- place fish around island
		if Option_tectonic_mounts == 1 then
			self:PlaceFish(16 * bonus_multiplier, self.coast_list);
		else
			self:PlaceFish(16 * bonus_multiplier + (0.8*1.75), self.coast_list);
		end
	else
		if Option_tectonic_mounts == 1 then
			self:PlaceFish(8 * bonus_multiplier, self.coast_list);
		else
			self:PlaceFish(8 * bonus_multiplier + (0.4*1.75), self.coast_list);
		end
	end


	self:PlaceSexyBonusAtCivStarts()
	self:AddExtraBonusesToHillsRegions()
	
	local resources_to_place = {
	{self.deer_ID, 1, 100, 1, 2} };
	self:ProcessResourceList(6 * bonus_multiplier, 3, self.extra_deer_list, resources_to_place)

	local resources_to_place = {
	{self.wheat_ID, 1, 100, 1, 2} };
	self:ProcessResourceList(6 * bonus_multiplier, 3, self.desert_wheat_list, resources_to_place)

	local resources_to_place = {
	{self.deer_ID, 1, 100, 1, 2} };
	self:ProcessResourceList(8 * bonus_multiplier, 3, self.tundra_flat_no_feature, resources_to_place)

	local resources_to_place = {
	{self.banana_ID, 1, 100, 1, 2} };
	self:ProcessResourceList(10 * bonus_multiplier, 3, self.banana_list, resources_to_place)

	local resources_to_place = {
	{self.wheat_ID, 1, 100, 1, 3} };
	self:ProcessResourceList(30 * bonus_multiplier, 3, self.plains_flat_no_feature, resources_to_place)

	local resources_to_place = {
	{self.bison_ID, 1, 100, 2, 3} };
	self:ProcessResourceList(15 * bonus_multiplier, 3, self.plains_flat_no_feature, resources_to_place)

	local resources_to_place = {
	{self.cow_ID, 1, 100, 2, 3} };
	self:ProcessResourceList(22 * bonus_multiplier, 3, self.plains_flat_no_feature, resources_to_place)

	local resources_to_place = {
	{self.cow_ID, 1, 100, 2, 3} };
	self:ProcessResourceList(22 * bonus_multiplier, 3, self.grass_flat_no_feature, resources_to_place)

	local resources_to_place = {
	{self.stone_ID, 1, 100, 1, 1} };
	self:ProcessResourceList(20 * bonus_multiplier, 3, self.dry_grass_flat_no_feature, resources_to_place)

	local resources_to_place = {
	{self.bison_ID, 1, 100, 1, 1} };
	self:ProcessResourceList(20 * bonus_multiplier, 3, self.dry_grass_flat_no_feature, resources_to_place)

	local resources_to_place = {
	{self.sheep_ID, 1, 100, 1, 1} };
	self:ProcessResourceList(20 * bonus_multiplier, 3, self.hills_open_list, resources_to_place)

	local resources_to_place = {
	{self.stone_ID, 1, 100, 1, 2} };
	self:ProcessResourceList(10 * bonus_multiplier, 3, self.tundra_flat_no_feature, resources_to_place)

	local resources_to_place = {
	{self.stone_ID, 1, 100, 1, 2} };
	self:ProcessResourceList(16 * bonus_multiplier, 3, self.desert_flat_no_feature, resources_to_place)

	local resources_to_place = {
	{self.deer_ID, 1, 100, 3, 4} };
	self:ProcessResourceList(22 * bonus_multiplier, 3, self.forest_flat_that_are_not_tundra, resources_to_place)
	
	if beta_using_lekmod then
		local resources_to_place = {
		{self.hardwood_ID, 1, 100, 1, 2} };
		self:ProcessResourceList(22 * bonus_multiplier, 3, self.hills_covered_list, resources_to_place)

		local resources_to_place = {
		{self.hardwood_ID, 1, 100, 1, 2} };
		self:ProcessResourceList(22 * bonus_multiplier, 3, self.flat_covered, resources_to_place)

		local resources_to_place = {
		{self.hardwood_ID, 1, 100, 1, 2} };
		self:ProcessResourceList(22 * bonus_multiplier, 3, self.tundra_flat_forest, resources_to_place)

		local resources_to_place = {
		{self.maize_ID, 1, 100, 1, 2} };
		self:ProcessResourceList(35 * bonus_multiplier, 3, self.plains_flat_no_feature, resources_to_place)

	end

end

-- added functionality to make sure fish don't collide with shallows

function AssignStartingPlots:PlaceFishMainland(frequency, plot_list)

	-- local Option_lake_fish = Map.GetCustomOption(37)


	-- This function places fish at members of plot_list. (Sounds fishy to me!)
	if plot_list == nil then
		--print("No fish were placed! -PlaceFish");
		return
	end
	-- local iW, iH = Map.GetGridSize();
	-- local iNumTotalPlots = table.maxn(plot_list);
	local iNumTotalPlots = tablelength(plot_list)
	local iNumFishToPlace = math.ceil(iNumTotalPlots / frequency);
	
	-- Main loop
	local current_index = 1;
	for place_resource = 1, iNumFishToPlace do
		local placed_this_res = false;
		if current_index <= iNumTotalPlots then
			for index_to_check = current_index, iNumTotalPlots do
				if placed_this_res == true then
					break
				else
					current_index = current_index + 1;
				end
				local plotIndex = plot_list[index_to_check];

				if self.fishData[plotIndex] == 0 then
					local x = (plotIndex - 1) % iW;
					local y = (plotIndex - x - 1) / iW;
					local res_plot = Map.GetPlot(x, y)
					--TODO: Check feature (Atoll)
					local featureType = res_plot:GetFeatureType()

					if featureType ~= self.feature_atoll and featureType ~= FeatureTypes.FEATURE_ICE then

						if res_plot:GetResourceType(-1) == -1 then
							-- Placing fish here. First decide impact radius of this fish.
							local fish_radius = Map.Rand(0, "Fish Radius - Place Fish LUA") + 1;
							--if fish_radius > 4 then
							--	fish_radius = 3;
							--end
							if Option_tectonic_mounts == 1 then
								res_plot:SetResourceType(self.fish_ID, 1);
								-- if Option_lake_fish == 2 then
								-- 	if res_plot:IsLake() then
								-- 		Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_FOOD, -1)
								-- 		Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_GOLD, 1)
								-- 	end
								-- end
								self:PlaceResourceImpact(x, y, 4, fish_radius);
								placed_this_res = true;
								self.amounts_of_resources_placed[self.fish_ID + 1] = self.amounts_of_resources_placed[self.fish_ID + 1] + 1;
							else
								if BETA_TECTONIC_LANDS[plotIndex] < 1 then 
									res_plot:SetResourceType(self.fish_ID, 1);
									-- if Option_lake_fish == 2 then
									-- 	if res_plot:IsLake() then
									-- 		Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_FOOD, -1)
									-- 		Game.SetPlotExtraYield(x, y, YieldTypes.YIELD_GOLD, 1)
									-- 	end
									-- end
									self:PlaceResourceImpact(x, y, 4, fish_radius);
									placed_this_res = true;
									self.amounts_of_resources_placed[self.fish_ID + 1] = self.amounts_of_resources_placed[self.fish_ID + 1] + 1;
								end
							end
						end
					end
				end
			end
		end
	end
end

-- added functionality to make sure fish don't collide with shallows

function AssignStartingPlots:PlaceFish(frequency, plot_list)
	-- This function places fish at members of plot_list. (Sounds fishy to me!)
	if plot_list == nil then
		--print("No fish were placed! -PlaceFish");
		return
	end
	local iW, iH = Map.GetGridSize();
	local iNumTotalPlots = table.maxn(plot_list);
	local iNumFishToPlace = math.ceil(iNumTotalPlots / frequency);
	local bMainlandCoast = false;

	-- Main loop
	local current_index = 1;
	for place_resource = 1, iNumFishToPlace do
		local placed_this_res = false;
		if current_index <= iNumTotalPlots then
			for index_to_check = current_index, iNumTotalPlots do
				if placed_this_res == true then
					break
				else
					current_index = current_index + 1;
				end
				local plotIndex = plot_list[index_to_check];
				bMainlandCoast = false;

				if self.method == 1 then
					bMainlandCoast = self.mainland_coast_list[plotIndex];
				end

				if self.fishData[plotIndex] == 0 and bMainlandCoast == false then
					local x = (plotIndex - 1) % iW;
					local y = (plotIndex - x - 1) / iW;
					local res_plot = Map.GetPlot(x, y)
					if res_plot:GetResourceType(-1) == -1 then
						-- Placing fish here. First decide impact radius of this fish.
						local fish_radius = Map.Rand(4, "Fish Radius - Place Fish LUA") + 1;
						--if fish_radius > 4 then
						--	fish_radius = 3;
						--end
						if Option_tectonic_mounts == 1 then
							res_plot:SetResourceType(self.fish_ID, 1);
							self:PlaceResourceImpact(x, y, 4, fish_radius);
							placed_this_res = true;
							self.amounts_of_resources_placed[self.fish_ID + 1] = self.amounts_of_resources_placed[self.fish_ID + 1] + 1;
						else
							if BETA_TECTONIC_LANDS[plotIndex] < 1 then
								res_plot:SetResourceType(self.fish_ID, 1);
								self:PlaceResourceImpact(x, y, 4, fish_radius);
								placed_this_res = true;
								self.amounts_of_resources_placed[self.fish_ID + 1] = self.amounts_of_resources_placed[self.fish_ID + 1] + 1;
							end
						end
					end
				end
			end
		end
	end
end

-- edited for lake fish and shallows

function AssignStartingPlots:AttemptToPlaceBonusResourceAtPlot(x, y, bAllowOasis, Fish_Count)
	-- Returns two booleans. First is true if something was placed. Second true if Oasis placed.
	--print("-"); print("Attempting to place a Bonus at: ", x, y);
	local plot = Map.GetPlot(x, y);
	local maxNumGranary = 4
	local maxFishPlace = Fish_Count
	if plot == nil then
		--print("Placement failed, plot was nil.");
		return false
	end
	if plot:GetResourceType(-1) ~= -1 then
		--print("Plot already had a resource.");
		return false
	end
	local terrainType = plot:GetTerrainType()
	if terrainType == TerrainTypes.TERRAIN_SNOW then
		--print("Plot was arctic land buried beneath endless snow.");
		return false
	end
	local featureType = plot:GetFeatureType()
	if featureType == FeatureTypes.FEATURE_OASIS then
		--print("Plot already had an Oasis.");
		return false
	end
	local plotType = plot:GetPlotType()
	--
	-- Made by EAP
	-- Note: a lot of this code doesn't do anything, yet, lot of it is for if you increase the iNumFoodBonusNeeded above 3 at the end of the iNumFoodBonusNeeded calculations
	-- Here we place possible fish
	if plotType == PlotTypes.PLOT_OCEAN then
		if maxNumGranary > 0 and maxFishPlace > 0 then
			if terrainType == TerrainTypes.TERRAIN_COAST and featureType == FeatureTypes.NO_FEATURE then
				if plot:IsLake() == false or Option_lake_fish == 2 then -- Place Fish
					if Option_tectonic_mounts == 1 then
						plot:SetResourceType(self.fish_ID, 1);
						print("Placed Fish.");
						self.amounts_of_resources_placed[self.fish_ID + 1] = self.amounts_of_resources_placed[self.fish_ID + 1] + 1;
						maxFishPlace = maxFishPlace - 1;
						return true, false, true
					else
						local i = xy_to_i(x, y, iW, iH)
						if BETA_TECTONIC_LANDS[i] < 1 then
							plot:SetResourceType(self.fish_ID, 1);
							print("Placed Fish.");
							self.amounts_of_resources_placed[self.fish_ID + 1] = self.amounts_of_resources_placed[self.fish_ID + 1] + 1;
							maxFishPlace = maxFishPlace - 1;
							return true, false, true
						end
					end
				end
			end
		end
	end
	if featureType == FeatureTypes.FEATURE_JUNGLE then -- Place Banana
		if maxNumGranary > 0 then
		plot:SetResourceType(self.banana_ID, 1);
		print("Placed Banana.");
		self.amounts_of_resources_placed[self.banana_ID + 1] = self.amounts_of_resources_placed[self.banana_ID + 1] + 1;
		maxNumGranary = maxNumGranary - 1;
		return true, false, false
		else
		return false
		end
	elseif featureType == FeatureTypes.FEATURE_FOREST then -- Place Deer
		if maxNumGranary > 0 then
		plot:SetResourceType(self.deer_ID, 1);
		print("Placed Deer.");
		self.amounts_of_resources_placed[self.deer_ID + 1] = self.amounts_of_resources_placed[self.deer_ID + 1] + 1; 
		maxNumGranary = maxNumGranary - 1;
		return true, false, false
		else
		return false
		end
	elseif featureType == FeatureTypes.FEATURE_FOREST and beta_using_lekmod then -- Place Hardwood
		plot:SetResourceType(self.hardwood_ID, 1);
		print("Placed Hardwood.");
		self.amounts_of_resources_placed[self.hardwood_ID + 1] = self.amounts_of_resources_placed[self.hardwood_ID + 1] + 1;
		return true, false, false
	elseif plotType == PlotTypes.PLOT_HILLS and featureType == FeatureTypes.NO_FEATURE and terrainType ~= TerrainTypes.TERRAIN_DESERT then
		-- add a sheep or deer, for deer add forest first
		if maxNumGranary > 0 then
			plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1);
			plot:SetResourceType(self.deer_ID, 1);
			print("Placed Deer xx.");
			self.amounts_of_resources_placed[self.deer_ID + 1] = self.amounts_of_resources_placed[self.deer_ID + 1] + 1;
			maxNumGranary = maxNumGranary - 1;
			return true, false, false
		else
			return false
		end
	-- Sheep or Deer on Hills, if not desert	
	elseif plotType == PlotTypes.PLOT_HILLS and featureType == FeatureTypes.NO_FEATURE and terrainType ~= TerrainTypes.TERRAIN_DESERT and beta_using_lekmod then
		plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1);
		plot:SetResourceType(self.hardwood_ID, 1);
		print("Placed Hardwood.");
		self.amounts_of_resources_placed[self.hardwood_ID + 1] = self.amounts_of_resources_placed[self.hardwood_ID + 1] + 1;
		return true, false, false
	elseif plotType == PlotTypes.PLOT_HILLS and featureType == FeatureTypes.NO_FEATURE and terrainType ~= TerrainTypes.TERRAIN_DESERT then
		plot:SetResourceType(self.sheep_ID, 1);
		print("Placed Sheep xx.");
		self.amounts_of_resources_placed[self.sheep_ID + 1] = self.amounts_of_resources_placed[self.sheep_ID + 1] + 1;
		return true, false, false
		
	-- Flat grassland Bison, Deer or Cow
	elseif plotType == PlotTypes.PLOT_LAND and featureType == FeatureTypes.NO_FEATURE and terrainType == TerrainTypes.TERRAIN_GRASS then
		local placethis = Map.Rand(100, "");
		if placethis < 50 then
			if maxNumGranary > 0 then	
				plot:SetResourceType(self.bison_ID, 1);
				print("Placed Bison.");
				self.amounts_of_resources_placed[self.bison_ID + 1] = self.amounts_of_resources_placed[self.bison_ID + 1] + 1;
				maxNumGranary = maxNumGranary - 1;
				return true, false, false
			else
				return false
			end
		elseif placethis > 50 and placethis < 90 then
			if maxNumGranary > 0 then
				plot:SetResourceType(self.sheep_ID, 1);
				plot:SetPlotType(PlotTypes.PLOT_HILLS, false, true); -- make it a hill
				print("Placed Sheep.");
				self.amounts_of_resources_placed[self.sheep_ID + 1] = self.amounts_of_resources_placed[self.sheep_ID + 1] + 1;
				maxNumGranary = maxNumGranary - 1;
				return true, false, false
			else
				return false
			end
		else
			if maxNumGranary > 0 then	
				plot:SetResourceType(self.stone_ID, 1);
				print("Placed Stone.");
				self.amounts_of_resources_placed[self.stone_ID + 1] = self.amounts_of_resources_placed[self.stone_ID + 1] + 1;
				maxNumGranary = maxNumGranary - 1;
				return true, false, false
			else
				return false
			end
		end
	elseif plotType == PlotTypes.PLOT_LAND and featureType == FeatureTypes.NO_FEATURE and terrainType == TerrainTypes.TERRAIN_GRASS then
		local placethis = Map.Rand(100, "");
		if placethis < 67 then
			if maxNumGranary > 0 then
				plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1);
				plot:SetResourceType(self.deer_ID, 1);
				print("Placed Deer xx.");
				self.amounts_of_resources_placed[self.deer_ID + 1] = self.amounts_of_resources_placed[self.deer_ID + 1] + 1;
				maxNumGranary = maxNumGranary - 1;
				return true, false, false
			else
				return false
			end
		else
			if maxNumGranary > 0 then
				plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1);
				plot:SetResourceType(self.deer_ID, 1);
				plot:SetPlotType(PlotTypes.PLOT_HILLS, false, true); -- make it a hill
				print("Placed Deer xx.");
				self.amounts_of_resources_placed[self.deer_ID + 1] = self.amounts_of_resources_placed[self.deer_ID + 1] + 1;
				maxNumGranary = maxNumGranary - 1;
				return true, false, false
			else
				return false
			end
		end
	elseif plotType == PlotTypes.PLOT_LAND and featureType == FeatureTypes.NO_FEATURE and terrainType == TerrainTypes.TERRAIN_GRASS then
			plot:SetResourceType(self.cow_ID, 1);
			print("Placed Cow.");
			self.amounts_of_resources_placed[self.cow_ID + 1] = self.amounts_of_resources_placed[self.cow_ID + 1] + 1;
		return true, false, false
	
	-- Wheat, Bison, Cow or Hardwood on Flat plains
	elseif plotType == PlotTypes.PLOT_LAND and featureType == FeatureTypes.NO_FEATURE and terrainType == TerrainTypes.TERRAIN_PLAINS then
		local placethis = Map.Rand(100, "");
		if placethis < 75 then
			if maxNumGranary > 0 then
				plot:SetResourceType(self.wheat_ID, 1);
				print("Placed Wheat.");
				self.amounts_of_resources_placed[self.wheat_ID + 1] = self.amounts_of_resources_placed[self.wheat_ID + 1] + 1;
				maxNumGranary = maxNumGranary - 1;
				return true, false, false
			else
				return false
			end
		else
			if maxNumGranary > 0 then
				plot:SetResourceType(self.bison_ID, 1);
				print("Placed Bison.");
				self.amounts_of_resources_placed[self.bison_ID + 1] = self.amounts_of_resources_placed[self.bison_ID + 1] + 1;
				maxNumGranary = maxNumGranary - 1;
				return true, false, false
			else
				return false
			end
		end
	elseif plotType == PlotTypes.PLOT_LAND and featureType == FeatureTypes.NO_FEATURE and terrainType == TerrainTypes.TERRAIN_PLAINS then
		if maxNumGranary > 0 then
			plot:SetResourceType(self.bison_ID, 1);
			print("Placed Bison.");
			self.amounts_of_resources_placed[self.bison_ID + 1] = self.amounts_of_resources_placed[self.bison_ID + 1] + 1;
			maxNumGranary = maxNumGranary - 1;
			return true, false, false
		else
			return false
		end
	-- Place Wheat on Floodplains
	elseif terrainType == TerrainTypes.TERRAIN_DESERT and plotType == PlotTypes.PLOT_LAND and featureType == FeatureTypes.FEATURE_FLOOD_PLAINS then
		-- Place Wheat
		local placethis = Map.Rand(100, "");
		if placethis < 25 then
			plot:SetResourceType(self.wheat_ID, 1);
			print("Placed Wheat.");
			self.amounts_of_resources_placed[self.wheat_ID + 1] = self.amounts_of_resources_placed[self.wheat_ID + 1] + 1;
			return true, false, false
		elseif placethis > 25 and placethis < 75 then
			plot:SetResourceType(self.sheep_ID, 1);
			plot:SetPlotType(PlotTypes.PLOT_HILLS, false, true); -- make it a hill
			plot:SetFeatureType(FeatureTypes.NO_FEATURE, -1);
			print("Placed Sheep.");
			self.amounts_of_resources_placed[self.sheep_ID + 1] = self.amounts_of_resources_placed[self.sheep_ID + 1] + 1;
			maxNumGranary = maxNumGranary - 1;
			return true, false, false
		else
			if maxNumGranary > 0 then	-- we do actually want a limit on stone placed
				plot:SetResourceType(self.stone_ID, 1);
				print("Placed Stone.");
				self.amounts_of_resources_placed[self.stone_ID + 1] = self.amounts_of_resources_placed[self.stone_ID + 1] + 1;
				maxNumGranary = maxNumGranary - 1;
				return true, false, false
			else
				return false
			end
		end
		
		
	elseif plotType == PlotTypes.PLOT_LAND and featureType == FeatureTypes.NO_FEATURE and terrainType == TerrainTypes.TERRAIN_PLAINS then
		plot:SetResourceType(self.cow_ID, 1);
		print("Placed Cow.");
		self.amounts_of_resources_placed[self.cow_ID + 1] = self.amounts_of_resources_placed[self.cow_ID + 1] + 1;
		return true, false, false
	elseif plotType == PlotTypes.PLOT_LAND and featureType == FeatureTypes.NO_FEATURE and terrainType == TerrainTypes.TERRAIN_PLAINS and beta_using_lekmod then
		plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1);
		plot:SetResourceType(self.hardwood_ID, 1);
		print("Placed Hardwood.");
		self.amounts_of_resources_placed[self.hardwood_ID + 1] = self.amounts_of_resources_placed[self.hardwood_ID + 1] + 1;
		return true, false, false
		
	-- Tundra support, does not include granary limit since tundra bad (for now)
	elseif terrainType == TerrainTypes.TERRAIN_TUNDRA and plotType == PlotTypes.PLOT_LAND and featureType == FeatureTypes.NO_FEATURE then -- Place Deer
					--add forest to the location to make it even better
					plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1);
					plot:SetResourceType(self.deer_ID, 1);
					print("Placed Deer.");
					self.amounts_of_resources_placed[self.deer_ID + 1] = self.amounts_of_resources_placed[self.deer_ID + 1] + 1;
					return true, false, false
	elseif terrainType == TerrainTypes.TERRAIN_TUNDRA and plotType == PlotTypes.PLOT_LAND and featureType == FeatureTypes.NO_FEATURE and beta_using_lekmod then -- Place Hardwood
					--add forest to the location to make it even better
					plot:SetFeatureType(FeatureTypes.FEATURE_FOREST, -1);
					plot:SetResourceType(self.hardwood_ID, 1);
					print("Placed Hardwood.");
					self.amounts_of_resources_placed[self.hardwood_ID + 1] = self.amounts_of_resources_placed[self.hardwood_ID + 1] + 1;
					return true, false, false
	-- Place Wheat on Desert
	elseif terrainType == TerrainTypes.TERRAIN_DESERT and plotType == PlotTypes.PLOT_LAND and featureType == FeatureTypes.NO_FEATURE then 
		if plot:IsFreshWater() then
			-- Place Wheat
			plot:SetResourceType(self.wheat_ID, 1);
			print("Placed Wheat.");
			self.amounts_of_resources_placed[self.wheat_ID + 1] = self.amounts_of_resources_placed[self.wheat_ID + 1] + 1;
			return true, false, false
		elseif bAllowOasis then -- Place Oasis
					plot:SetFeatureType(FeatureTypes.FEATURE_OASIS, -1);
					print("Placed Oasis.");
					return true, true, false
		else
					print("Not allowed to place any more Oasis help at this site.");
		end
	end
	
	-- Nothing placed.
	return false, false, false
end

-- bug fix so lakes don't propegate apply this

function AssignStartingPlots:PlaceResourceImpactCoastalMod(x, y, impact_table_number, radius, radiusCoastal)
	-- This function operates upon one of the "impact and ripple" data overlays for resources.
	-- These data layers are a primary way of preventing assignments from clustering too much.
	-- Impact #s - 1 strategic - 2 luxury - 3 bonus - 4 fish - 5 city states - 6 natural wonders - 7 marble - 8 sheep
	-- local iW, iH = Map.GetGridSize();
	local wrapX = Map:IsWrapX();
	local wrapY = Map:IsWrapY();
	local impact_value = 99;
	local odd = self.firstRingYIsOdd;
	local even = self.firstRingYIsEven;
	local nextX, nextY, plot_adjustments;
	-- Place Impact!
	local impactPlotIndex = y * iW + x + 1;

	self.cityStateData[impactPlotIndex] = impact_value;

	if radius == 0 then
		return
	end
	-- Place Ripples

	-- local Option_coastal_deadzone = Map.GetCustomOption(24);
	local radiusCoastal = radiusCoastal
	if Option_coastal_deadzone == 1 then
		radiusCoastal = 4
	elseif Option_coastal_deadzone == 2 then
		radiusCoastal = 5
	elseif Option_coastal_deadzone == 3 then
		radiusCoastal = 6
	else
		radiusCoastal = 7
	end
	-- print("Radius Deadzone: " .. radiusCoastal)

	if radius > 0 and radius < iH / 2 then
		for ripple_radius = 1, radius do
			local ripple_value = radius - ripple_radius + 1;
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

						self.cityStateData[ringPlotIndex] = 1;
					end
					currentX, currentY = nextX, nextY;
				end
			end
		end
	else
		print("Unsupported Radius length of ", radius, " passed to PlaceResourceImpact()");
	end

	if radiusCoastal > 0 and radiusCoastal < iH / 2 then
		for ripple_radius = 1, radiusCoastal do
			local ripple_value = radiusCoastal - ripple_radius + 1;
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
						local plot = Map.GetPlot(realX, realY);
						if plot:IsCoastalLand(50) then
							local ringPlotIndex = realY * iW + realX + 1;

							self.cityStateData[ringPlotIndex] = 1;
							-- 
							-- This is the only call that is proper to this modded function
							self:ExpandCoastalRing(realX, realY, 3)
						end
					end
					currentX, currentY = nextX, nextY;
				end
			end
		end
	else
		print("Unsupported RadiusCoastal length of ", radiusCoastal, " passed to PlaceResourceImpact()");
	end
end

function ThrowMeteors(starting_plots, num_meteors)
	-- local iW, iH = Map.GetGridSize();
	local temp_list_all = {};
	local adj_list = {}
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = y * iW + x + 1;
			local plot = Map.GetPlot(x, y);
			if starting_plots.cityStateData[i] < 1 and plot:GetPlotType() ~= PlotTypes.PLOT_OCEAN and adj_list[i] == nil then 
				-- starting_plots.distanceData[i] < 50 and 
				table.insert(temp_list_all, i);
				local adj_is = adj_is_cache[i]
				for loop, adj_i in ipairs(adj_is) do
					adj_list[adj_i] = 1;
					local adj_is2 = adj_is_cache[adj_i]
					if adj_is2 ~= nil then
						for loop2, adj_i2 in ipairs(adj_is2) do
							adj_list[adj_i2] = 1;
							local adj_is3 = adj_is_cache[adj_i2]
							if adj_is3 ~= nil then
								for loop3, adj_i3 in ipairs(adj_is3) do
									adj_list[adj_i3] = 1;
								end
							end
						end
					end
				end
			end
		end
	end
	local list_all = GetShuffledCopyOfTable(temp_list_all);
	-- print("GOT HERE SMITIN")
	-- print(tablelength(list_all))
	for l = 1, num_meteors do
		i = list_all[l];
		if i ~= nil then
			local x, y = i_to_xy(i, iW, iH);
			local plot = Map.GetPlot(x, y);
			plot:SetPlotType(PlotTypes.PLOT_HILLS)
			plot:SetTerrainType(TerrainTypes.TERRAIN_TUNDRA)
			plot:SetFeatureType(FeatureTypes.FEATURE_FALLOUT)
			plot:SetResourceType(starting_plots.gems_ID, 1)

			starting_plots:PlaceResourceImpact(x, y, 1, 0)					-- Strategic layer
			starting_plots:PlaceResourceImpact(x, y, 2, 0)					-- Luxury layer
			starting_plots:PlaceResourceImpact(x, y, 3, 0)					-- Bonus layer
			starting_plots:PlaceResourceImpact(x, y, 5, 2)					-- City State layer
			starting_plots:PlaceResourceImpact(x, y, 7, 0)					-- Marble layer

			local temp_adj_is = adj_is_cache[i]
			local adj_list_m = GetShuffledCopyOfTable(temp_adj_is)
			local loop_count = 1
			for loop, adj_i in ipairs(adj_list_m) do
				local adj_x, adj_y = i_to_xy(adj_i, iW, iH);
				local adj_plot = Map.GetPlot(adj_x, adj_y);
				if adj_plot ~= nil then
					if adj_plot:GetPlotType() ~= PlotTypes.PLOT_OCEAN then
						adj_plot:SetPlotType(PlotTypes.PLOT_LAND)
						adj_plot:SetTerrainType(TerrainTypes.TERRAIN_TUNDRA)
						if loop_count == 1 then
							adj_plot:SetResourceType(starting_plots.uranium_ID, 2)
							adj_plot:SetFeatureType(FeatureTypes.FEATURE_FALLOUT)

							starting_plots:PlaceResourceImpact(x, y, 1, 0)					-- Strategic layer
							starting_plots:PlaceResourceImpact(x, y, 2, 0)					-- Luxury layer
							starting_plots:PlaceResourceImpact(x, y, 3, 0)					-- Bonus layer
							starting_plots:PlaceResourceImpact(x, y, 7, 0)					-- Marble layer

						elseif loop_count == 2 then
							adj_plot:SetResourceType(starting_plots.oil_ID, 6)
							adj_plot:SetFeatureType(-1)
							
							starting_plots:PlaceResourceImpact(x, y, 1, 0)					-- Strategic layer
							starting_plots:PlaceResourceImpact(x, y, 2, 0)					-- Luxury layer
							starting_plots:PlaceResourceImpact(x, y, 3, 0)					-- Bonus layer
							starting_plots:PlaceResourceImpact(x, y, 7, 0)					-- Marble layer

						else
							-- adj_plot:SetResourceType(-1)
							adj_plot:SetFeatureType(-1)
						end
						loop_count = loop_count+1
					end
				end
			end
			-- print("GET SMITED")
		end
	end
end

function BoostCS(cityState, x, y)
	-- local iW, iH = Map.GetGridSize();
	
	local resources = 0;
	local food_yields = 0;
	local prod_yields = 0;

	local adj_is1 = GetAdjacent(x, y, iW, iH);
	adj_is1 = GetShuffledCopyOfTable(adj_is1);
	for loop, adj_i1 in ipairs(adj_is1) do
		local adjx1, adjy1 = i_to_xy(adj_i1, iW, iH);
		local adj_plot1 = Map.GetPlot(adjx1, adjy1);
		if adj_plot1:GetResourceType() ~= -1 then
			resources = resources+1
		end

		
		food_yields = food_yields+adj_plot1:CalculateBestNatureYield(YieldTypes.YIELD_FOOD, cityState:GetTeam())
		prod_yields = prod_yields+adj_plot1:CalculateBestNatureYield(YieldTypes.YIELD_PRODUCTION, cityState:GetTeam())
	end

	local boost_needed = 0;
	if resources < 3 then
		boost_needed = boost_needed+1;
	end
	if (food_yields < 6) or (prod_yields < 5) or (food_yields+prod_yields < 14) then
		boost_needed = boost_needed+1;
	end

	local cs_trait = cityState:GetMinorCivTrait();
	for loop, adj_i1 in ipairs(adj_is1) do
		local adjx1, adjy1 = i_to_xy(adj_i1, iW, iH);
		local adj_plot1 = Map.GetPlot(adjx1, adjy1);
		local adj_ptype = adj_plot1:GetPlotType();
		local adj_ftype = adj_plot1:GetFeatureType();
		-- print("Resource Type: " .. tostring(adj_plot1:GetResourceType()));
		if boost_needed > 0 and (adj_plot1:GetResourceType() == -1) then
			if cs_trait == MinorCivTraitTypes.MINOR_CIV_TRAIT_CULTURED then
				local imp_canidates = {};
				if adj_ftype == FeatureTypes.FEATURE_FOREST or adj_ftype == FeatureTypes.FEATURE_JUNGLE then
					table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_BRAZILWOOD_CAMP.ID);
				end
				
				if adj_ptype == PlotTypes.PLOT_HILLS then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_TIBET.ID);
					end
					-- table.insert(imp_canidates, 41);
				elseif adj_ptype == PlotTypes.PLOT_MOUNTAIN then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_TIBET.ID);
					end
					-- table.insert(imp_canidates, 41);
				end

				if adj_ptype == PlotTypes.PLOT_OCEAN or adj_ptype == PlotTypes.PLOT_LAND then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_AYER.ID);
					end
				end
				
				if adj_ptype ~= PlotTypes.PLOT_OCEAN and  adj_ptype ~= PlotTypes.PLOT_MOUNTAIN then
					table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_CHATEAU.ID);
				end
				
				if tablelength(imp_canidates) > 0 then
					adj_plot1:SetImprovementType(GetShuffledCopyOfTable(imp_canidates)[1]);
					boost_needed = boost_needed-1;
				end

			elseif cs_trait == MinorCivTraitTypes.MINOR_CIV_TRAIT_MILITARISTIC then
				local imp_canidates = {};
				
				if adj_ptype == PlotTypes.PLOT_HILLS then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_MC_SCOTTISH_CLAN_CASTLE.ID);
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_GOTH.ID);
					end
				elseif adj_ptype == PlotTypes.PLOT_LAND then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_GOTH.ID);
					end
				end

				

				if adj_ptype == PlotTypes.PLOT_OCEAN then
					table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_LANDMARK.ID);
				end
				
				if adj_ptype ~= PlotTypes.PLOT_OCEAN and adj_ptype ~= PlotTypes.PLOT_MOUNTAIN then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_KASBAH.ID);
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_MOTTE.ID);
					end
					if beta_using_nova then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_LANDMARK.ID);
					end
				end
					
				if tablelength(imp_canidates) > 0 then
					adj_plot1:SetImprovementType(GetShuffledCopyOfTable(imp_canidates)[1]);
					boost_needed = boost_needed-1;
				end

			elseif cs_trait == MinorCivTraitTypes.MINOR_CIV_TRAIT_MARITIME then
				local imp_canidates = {};
				
				if adj_ftype == FeatureTypes.FEATURE_MARSH and adj_ptype == PlotTypes.PLOT_LAND then
					table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_POLDER.ID);
				end

				if adj_ptype == PlotTypes.PLOT_LAND then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_TEPE.ID);
					end
					if beta_using_nova then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_TIPI.ID);
					end
				end

				if adj_ptype == PlotTypes.PLOT_OCEAN then
					table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_WATER_POLDER.ID);
				end

				if adj_ptype == PlotTypes.PLOT_HILLS then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_MC_MAORI_PA.ID);
					end
					-- table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_TERRACE_FARM.ID);
				end

				if tablelength(imp_canidates) > 0 then
					adj_plot1:SetImprovementType(GetShuffledCopyOfTable(imp_canidates)[1]);
					boost_needed = boost_needed-1;
				end

			elseif cs_trait == MinorCivTraitTypes.MINOR_CIV_TRAIT_MERCANTILE then
				local imp_canidates = {};
				
				if adj_ftype == FeatureTypes.FEATURE_FOREST or adj_ftype == FeatureTypes.FEATURE_JUNGLE then
					table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_BRAZILWOOD_CAMP.ID);
				end

				if adj_ptype ~= PlotTypes.PLOT_OCEAN and  adj_ptype ~= PlotTypes.PLOT_MOUNTAIN then
					table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_CHATEAU.ID);
				end

				if adj_ptype == PlotTypes.PLOT_HILLS then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_MC_SCOTTISH_CLAN_CASTLE.ID);
					end
				end

				if adj_ptype == PlotTypes.PLOT_LAND or adj_ptype == PlotTypes.PLOT_OCEAN then
					table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_LANDMARK.ID);
				end

					
				if tablelength(imp_canidates) > 0 then
					adj_plot1:SetImprovementType(GetShuffledCopyOfTable(imp_canidates)[1]);
					boost_needed = boost_needed-1;
				end
			
			elseif cs_trait == MinorCivTraitTypes.MINOR_CIV_TRAIT_RELIGIOUS then
				local imp_canidates = {};

				if beta_using_nova then
					table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_LANDMARK.ID);
				end

				if adj_ptype == PlotTypes.PLOT_HILLS then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_TIBET.ID);
					end
					-- table.insert(imp_canidates, 41);
				elseif adj_ptype == PlotTypes.PLOT_MOUNTAIN then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_TIBET.ID);
					end
					-- table.insert(imp_canidates, 41);
				end

				if adj_ptype == PlotTypes.PLOT_HILLS then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_MC_MAORI_PA.ID);
					end
					-- table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_TERRACE_FARM.ID);
				end

				if adj_ptype == PlotTypes.PLOT_LAND then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_TEPE.ID);
					end
					if beta_using_nova then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_TIPI.ID);
					end
				end

				if adj_ptype == PlotTypes.PLOT_OCEAN then
					if beta_using_lekmod then
						table.insert(imp_canidates, GameInfo.Improvements.IMPROVEMENT_AKSUM.ID);
					end
				end
					
				if tablelength(imp_canidates) > 0 then
					adj_plot1:SetImprovementType(GetShuffledCopyOfTable(imp_canidates)[1]);
					boost_needed = boost_needed-1;
				end

			end
		end
	end
end

-- incorporates option for increasing coal nodes

function AssignStartingPlots:GetMajorStrategicResourceQuantityValues()
	-- This function determines quantity per tile for each strategic resource's major deposit size.
	-- Note: scripts that cannot place Oil in the sea need to increase amounts on land to compensate.
	local uran_amt, horse_amt, oil_amt, iron_amt, coal_amt, alum_amt = 2, 4, 7, 6, 7, 8;
	-- Check the resource setting.
	if self.resource_setting == 1 or self.resource_setting == 2 then -- Sparse
		uran_amt, horse_amt, oil_amt, iron_amt, coal_amt, alum_amt = 2, 2, 5, 4, 5, 6;
	elseif self.resource_setting == 3 then -- mediocre
		uran_amt, horse_amt, oil_amt, iron_amt, coal_amt, alum_amt = 2, 3, 6, 5, 6, 7;
	elseif self.resource_setting == 7 then -- plenty
		uran_amt, horse_amt, oil_amt, iron_amt, coal_amt, alum_amt = 2, 5, 8, 7, 8, 9;
	elseif self.resource_setting == 8 or self.resource_setting == 9 or self.resource_setting == 10 then -- Abundant
		uran_amt, horse_amt, oil_amt, iron_amt, coal_amt, alum_amt = 2, 6, 9, 8, 9, 10;
	end
	return uran_amt, horse_amt, oil_amt, iron_amt, coal_amt-1+Option_more_coal, alum_amt
end

-- v44 cache cs starts and then set them at the end

function AssignStartingPlots:PlaceCityStateInRegion(city_state_number, region_number)
	--print("Place City State in Region called for City State", city_state_number, "Region", region_number);
	local iW, iH = Map.GetGridSize();
	local placed_city_state = false;
	local reached_middle = false;
	local region_data_table = self.regionData[region_number];
	local iWestX = region_data_table[1];
	local iSouthY = region_data_table[2];
	local iWidth = region_data_table[3];
	local iHeight = region_data_table[4];
	local iAreaID = region_data_table[5];
	
	local eligible_coastal, eligible_inland = {}, {};
	
	-- Main loop, first pass, unforced
	local x, y;
	local curWX = iWestX;
	local curSY = iSouthY;
	local curWid = iWidth;
	local curHei = iHeight;
	while placed_city_state == false and reached_middle == false do
		-- Send the remaining unprocessed portion of the region to be processed.
		local nextWX, nextSY, nextWid, nextHei;
		eligible_coastal, eligible_inland, nextWX, nextSY, nextWid, nextHei, 
		  reached_middle = self:ObtainNextSectionInRegion(curWX, curSY, curWid, curHei, iAreaID, false, false) -- Don't force it. Yet.
		curWX, curSY, curWid, curHei = nextWX, nextSY, nextWid, nextHei;
		-- Attempt to place city state using the two plot lists received from the last call.
		x, y, placed_city_state = self:PlaceCityState(eligible_coastal, eligible_inland, false, false) -- Don't need to re-check collisions.
	end
	
	-- Disabling all fallback methods of city state placement. Jon has decided that, rather than
	-- force city states in to locations where they cannot even settle, we will discard them instead.
	--
	-- I am leaving the fallback methods in the code, but disabled, in case they are of any use to modders. - BT

	--[[
	if placed_city_state == false then -- Failed with proximity checks in play. Drop the prox check and force it.
		-- Main loop, second pass, forced
		reached_middle = false;
		local curWX = iWestX;
		local curSY = iSouthY;
		local curWid = iWidth;
		local curHei = iHeight;
		while placed_city_state == false and reached_middle == false do
			-- Send the remaining unprocessed portion of the region to be processed.
			local nextWX, nextSY, nextWid, nextHei;
			eligible_coastal, eligible_inland, nextWX, nextSY, nextWid, nextHei, 
			  reached_middle = self:ObtainNextSectionInRegion(curWX, curSY, curWid, curHei, iAreaID, true, false) -- Force it, but not on top of an already placed player.
			curWX, curSY, curWid, curHei = nextWX, nextSY, nextWid, nextHei;
			-- Attempt to place city state using the two plot lists received from the last call.
			x, y, placed_city_state = self:PlaceCityState(eligible_coastal, eligible_inland, false, false) -- Don't need to re-check collisions.
		end
	end

	
	if placed_city_state == false then -- Failed even trying to force it. Now allow the CS to be placed on top of another.
		-- Main loop, third pass, forced with collision checks completely disabled.
		reached_middle = false;
		local curWX = iWestX;
		local curSY = iSouthY;
		local curWid = iWidth;
		local curHei = iHeight;
		while placed_city_state == false and reached_middle == false do
			-- Send the remaining unprocessed portion of the region to be processed.
			local nextWX, nextSY, nextWid, nextHei;
			eligible_coastal, eligible_inland, nextWX, nextSY, nextWid, nextHei, 
			  reached_middle = self:ObtainNextSectionInRegion(curWX, curSY, curWid, curHei, iAreaID, true, true) -- Force it any way you can.
			curWX, curSY, curWid, curHei = nextWX, nextSY, nextWid, nextHei;
			-- Attempt to place city state using the two plot lists received from the last call.
			x, y, placed_city_state = self:PlaceCityState(eligible_coastal, eligible_inland, false, false) -- Don't need to re-check collisions.
		end
	end

	if placed_city_state == false then -- Getting desperate to place this city state.
		local fallback_plots, fallback_scores, best_fallback_plots, best_fallback_score = {}, {}, {}, 99999999;
		for region_loop_y = 0, iHeight - 1 do
			for region_loop_x = 0, iWidth - 1 do
				local x = (region_loop_x + iWestX) % iW;
				local y = (region_loop_y + iSouthY) % iH;
				local plotIndex = y * iW + x + 1;
				local plot = Map.GetPlot(x, y);
				local plotType = plot:GetPlotType()
				local terrainType = plot:GetTerrainType()
				local featureType = plot:GetFeatureType()
				--
				local iPlotScore = 1 + self.cityStateData[plotIndex];
				if self.playerCollisionData[plotIndex] == true then
					iPlotScore = iPlotScore * 1000;
				end
				if plotType == PlotTypes.PLOT_OCEAN then
					iPlotScore = iPlotScore * 10;
				elseif plotType == PlotTypes.PLOT_MOUNTAIN then
					iPlotScore = iPlotScore * 2;
				elseif terrainType == TerrainTypes.TERRAIN_SNOW then
					iPlotScore = iPlotScore * 3;
				end
				table.insert(fallback_plots, plotIndex);
				table.insert(fallback_scores, iPlotScore);
			end
		end
		for loop, iPlotScore in ipairs(fallback_scores) do
			if iPlotScore < best_fallback_score then
				best_fallback_score = iPlotScore;
			end
		end
		for loop, iPlotScore in ipairs(fallback_scores) do
			if iPlotScore == best_fallback_score then
				table.insert(best_fallback_plots, fallback_plots[loop]);
			end
		end
		local iNumFallbackCandidates = table.maxn(best_fallback_plots);
		local selectedPlotIndex;
		if iNumFallbackCandidates > 0 then
			local diceroll = 1 + Map.Rand(iNumFallbackCandidates, "City State Placement fallback plot - Lua");
			selectedPlotIndex = best_fallback_plots[diceroll];
			x = (selectedPlotIndex - 1) % iW;
			y = (selectedPlotIndex - x - 1) / iW;
			placed_city_state = true;
			local plot = Map.GetPlot(x, y);
			local plotType = plot:GetPlotType()
			if plotType == PlotTypes.PLOT_OCEAN or plotType == PlotTypes.PLOT_MOUNTAIN then
				plot:SetPlotType(PlotTypes.PLOT_LAND, false, false)
			end
			plot:SetTerrainType(TerrainTypes.TERRAIN_PLAINS, false, true)
			plot:SetFeatureType(FeatureTypes.NO_FEATURE, -1)
			print("-"); print("Forced placement on emergency fallback plot for City State #", city_state_number); print("-");
		else
			print("ERROR: Can't find any water, mountains, or land in this region. ... Yup, it's bad.");
		end
	end
	]]--

	if placed_city_state == true then
		-- Record and enact the placement.
		self.cityStatePlots[city_state_number] = {x, y, region_number};
		self.city_state_validity_table[city_state_number] = true; -- This is the line that marks a city state as valid to be processed by the rest of the system.
		local city_state_ID = city_state_number + GameDefines.MAX_MAJOR_CIVS - 1;
		local cityState = Players[city_state_ID];
		local cs_start_plot = Map.GetPlot(x, y)
		-- cityState:SetStartingPlot(cs_start_plot)
		cs_starts[city_state_ID] = cs_start_plot
		self:GenerateLuxuryPlotListsAtCitySite(x, y, 1, true) -- Removes Feature Ice from coasts adjacent to the city state's new location
		self:PlaceResourceImpact(x, y, 5, 4) -- City State layer
		self:PlaceResourceImpact(x, y, 2, 3) -- Luxury layer
		self:PlaceResourceImpact(x, y, 1, 0) -- Strategic layer, at start point only.
		self:PlaceResourceImpact(x, y, 3, 3) -- Bonus layer
		self:PlaceResourceImpact(x, y, 4, 3) -- Fish layer
		self:PlaceResourceImpact(x, y, 7, 3) -- Marble layer

		local impactPlotIndex = y * iW + x + 1;
		self.playerCollisionData[impactPlotIndex] = true;
		--print("-"); print("City State", city_state_number, "has been started at Plot", x, y, "in Region#", region_number);
	else
		--print("-"); print("WARNING: Crowding issues for City State #", city_state_number, " - Could not find valid site in Region#", region_number);
		self.iNumCityStatesDiscarded = self.iNumCityStatesDiscarded + 1;
	end
end

--caches CS locations instead of places them so that they can be placed after rerolls since they can't be unset
------------------------------------------------------------------------------
function AssignStartingPlots:PlaceCityStates()
	print("Map Generation - Choosing sites for City States");
	-- This function is dependent on AssignLuxuryRoles() having been executed first.
	-- This is because some city state placements are made in compensation for drawing
	-- the short straw in regard to multiple regions being assigned the same luxury type.

	self:AssignCityStatesToRegionsOrToUninhabited()
	
	--print("-"); print("--- City State Placement Results ---");

	local iW, iH = Map.GetGridSize();
	local iUninhabitedCandidatePlots = table.maxn(self.uninhabited_areas_coastal_plots) + table.maxn(self.uninhabited_areas_inland_plots);
	--print("-"); print("."); print(". NUMBER OF UNINHABITED CS CANDIDATE PLOTS: ", iUninhabitedCandidatePlots); print(".");
	for cs_number, region_number in ipairs(self.city_state_region_assignments) do
		if cs_number <= self.iNumCityStates then -- Make sure it's an active city state before processing.
			if region_number == -1 and iUninhabitedCandidatePlots > 0 then -- Assigned to areas outside of Regions.
				--print("Place City States, place in uninhabited called for City State", cs_number);
				iUninhabitedCandidatePlots = iUninhabitedCandidatePlots - 1;
				local cs_x, cs_y, success;
				cs_x, cs_y, success = self:PlaceCityState(self.uninhabited_areas_coastal_plots, self.uninhabited_areas_inland_plots, true, true)
				--
				-- Disabling fallback methods that remove proximity and collision checks. Jon has decided
				-- that city states that do not fit on the map will simply not be placed, but instead discarded.
				--[[
				if not success then -- Try again, this time with proximity checks disabled.
					cs_x, cs_y, success = self:PlaceCityState(self.uninhabited_areas_coastal_plots, self.uninhabited_areas_inland_plots, false, true)
					if not success then -- Try a third time, this time with all collision checks disabled.
						cs_x, cs_y, success = self:PlaceCityState(self.uninhabited_areas_coastal_plots, self.uninhabited_areas_inland_plots, false, false)
					end
				end
				]]--
				--
				if success == true then
					self.cityStatePlots[cs_number] = {cs_x, cs_y, -1};
					self.city_state_validity_table[cs_number] = true; -- This is the line that marks a city state as valid to be processed by the rest of the system.
					local city_state_ID = cs_number + GameDefines.MAX_MAJOR_CIVS - 1;
					local cityState = Players[city_state_ID];
					local cs_start_plot = Map.GetPlot(cs_x, cs_y)
					-- cityState:SetStartingPlot(cs_start_plot)
					cs_starts[city_state_ID] = cs_start_plot
					self:GenerateLuxuryPlotListsAtCitySite(cs_x, cs_y, 1, true) -- Removes Feature Ice from coasts adjacent to the city state's new location
					self:PlaceResourceImpact(cs_x, cs_y, 5, 3) -- City State layer
					self:PlaceResourceImpact(cs_x, cs_y, 2, 3) -- Luxury layer
					self:PlaceResourceImpact(cs_x, cs_y, 1, 0) -- Strategic layer, at start point only.
					self:PlaceResourceImpact(cs_x, cs_y, 3, 3) -- Bonus layer
					self:PlaceResourceImpact(cs_x, cs_y, 4, 3) -- Fish layer
					self:PlaceResourceImpact(cs_x, cs_y, 7, 3) -- Marble layer

					local impactPlotIndex = cs_y * iW + cs_x + 1;
					self.playerCollisionData[impactPlotIndex] = true;
					--print("-"); print("City State", cs_number, "has been started at Plot", cs_x, cs_y, "in Uninhabited Lands");
				else
					--print("-"); print("WARNING: Crowding issues for City State #", city_state_number, " - Could not find valid site in Uninhabited Lands.", region_number);
					self.iNumCityStatesDiscarded = self.iNumCityStatesDiscarded + 1;
				end
			elseif region_number == -1 and iUninhabitedCandidatePlots <= 0 then -- Assigned to areas outside of Regions, but nowhere there to put them!
				local iRandRegion = 1 + Map.Rand(self.iNumCivs, "Emergency Redirect of CS placement, choosing Region - LUA");
				--print("Place City States, place in uninhabited called for City State", cs_number, "but it has no legal site, so is being put in Region#", iRandRegion);
				self:PlaceCityStateInRegion(cs_number, iRandRegion)
			else -- Assigned to a Region.
				--print("Place City States, place in Region#", region_number, "for City State", cs_number);
				self:PlaceCityStateInRegion(cs_number, region_number)
			end
		end
	end
	
	-- Last chance method to place city states that didn't fit where they were supposed to go.
	if self.iNumCityStatesDiscarded > 0 then
		-- Assemble a global plot list of eligible City State sites that remain.
		local cs_last_chance_plot_list = {};
		for y = 0, iH - 1 do
			for x = 0, iW - 1 do
				if self:CanPlaceCityStateAt(x, y, -1, false, false) == true then
					local i = y * iW + x + 1;
					table.insert(cs_last_chance_plot_list, i);
				end
			end
		end
		local iNumLastChanceCandidates = table.maxn(cs_last_chance_plot_list);
		-- If any eligible sites were found anywhere on the map, place as many of the remaining CS as possible.
		if iNumLastChanceCandidates > 0 then
			print("-"); print("-"); print("ALERT: Some City States failed to be placed due to overcrowding. Attempting 'last chance' placement method.");
			print("Total number of remaining eligible candidate plots:", iNumLastChanceCandidates);
			local last_chance_shuffled = GetShuffledCopyOfTable(cs_last_chance_plot_list)
			local cs_list = {};
			for cs_num = 1, self.iNumCityStates do
				if self.city_state_validity_table[cs_num] == false then
					table.insert(cs_list, cs_num);
					--print("City State #", cs_num, "not yet placed, adding it to 'last chance' list.");
				end
			end
			for loop, cs_number in ipairs(cs_list) do
				local cs_x, cs_y, success;
				cs_x, cs_y, success = self:PlaceCityState(last_chance_shuffled, {}, true, true)
				if success == true then
					self.cityStatePlots[cs_number] = {cs_x, cs_y, -1};
					self.city_state_validity_table[cs_number] = true; -- This is the line that marks a city state as valid to be processed by the rest of the system.
					local city_state_ID = cs_number + GameDefines.MAX_MAJOR_CIVS - 1;
					local cityState = Players[city_state_ID];
					local cs_start_plot = Map.GetPlot(cs_x, cs_y)
					-- cityState:SetStartingPlot(cs_start_plot)
					cs_starts[city_state_ID] = cs_start_plot
					self:GenerateLuxuryPlotListsAtCitySite(cs_x, cs_y, 1, true) -- Removes Feature Ice from coasts adjacent to the city state's new location
					self:PlaceResourceImpact(cs_x, cs_y, 5, 3) -- City State layer
					self:PlaceResourceImpact(cs_x, cs_y, 2, 3) -- Luxury layer
					self:PlaceResourceImpact(cs_x, cs_y, 1, 0) -- Strategic layer, at start point only.
					self:PlaceResourceImpact(cs_x, cs_y, 3, 3) -- Bonus layer
					self:PlaceResourceImpact(cs_x, cs_y, 4, 3) -- Fish layer
					self:PlaceResourceImpact(cs_x, cs_y, 7, 3) -- Marble layer

					local impactPlotIndex = cs_y * iW + cs_x + 1;
					self.playerCollisionData[impactPlotIndex] = true;
					self.iNumCityStatesDiscarded = self.iNumCityStatesDiscarded - 1;
					--print("-"); print("City State", cs_number, "has been RESCUED from the trash bin of history and started at Fallback Plot", cs_x, cs_y);
				else
					--print("-"); print("We have run out of possible 'last chance' sites for unplaced city states!");
					break
				end
			end
			if self.iNumCityStatesDiscarded > 0 then
				print("-"); print("ALERT: No eligible city state sites remain. DISCARDING", self.iNumCityStatesDiscarded, "city states. BYE BYE!"); print("-");
			end
		else
			print("-"); print("-"); print("ALERT: No eligible city state sites remain. DISCARDING", self.iNumCityStatesDiscarded, "city states. BYE BYE!"); print("-");
		end
	end
end

--update options

function AssignStartingPlots:AssignLuxuryToRegion(region_number)
	-- Assigns a luxury type to an individual region.
	local region_type = self.regionTypes[region_number];
	local luxury_candidates;
	local CoastLux = self.CoastLux;
	local BalancedRegionals = Option_balanced_regionals

	if region_type > 0 and region_type < 9 then -- Note: if number of Region Types is modified, this line and the table to which it refers need adjustment.
		luxury_candidates = self.luxury_region_weights[region_type];
	else
		luxury_candidates = self.luxury_fallback_weights; -- Undefined Region, enable all possible luxury types.
	end
	--
	-- Build options list.
	local iNumAvailableTypes = 0;
	local resource_IDs, resource_weights, res_threshold = {}, {}, {};
	local split_cap = self:GetLuxuriesSplitCap() -- New for expansion. Cap no longer set to hardcoded value of 3.
	print(dump(self.luxury_assignment_count))
	for index, resource_options in ipairs(luxury_candidates) do
		local res_ID = resource_options[1];
		if res_ID ~= nil then
			if self.luxury_assignment_count[res_ID] < split_cap then -- This type still eligible.
				local test = TestMembership(self.resourceIDs_assigned_to_regions, res_ID)
				if self.iNumTypesAssignedToRegions < self.iNumMaxAllowedForRegions or test == true then -- Not a new type that would exceed number of allowed types, so continue.

					print("Adding Res ID: " .. res_ID);
					-- print("Coral ID: " .. tostring(self.coral_ID));

					-- Water-based resources need to run a series of permission checks: coastal start in region, not a disallowed regions type, enough water, etc.
					if res_ID == self.whale_ID or res_ID == self.pearls_ID or res_ID == self.crab_ID or (self.bModLuxes and res_ID == self.coral_ID) or (beta_using_nova and (res_ID == self.caviar_ID or res_ID == self.red_caviar_ID)) then
						if not self._lek_coastal_refish then
							if self.startLocationConditions[region_number][1] == true then -- This region's start is along an ocean, so water-based luxuries are allowed.
								-- MOD.Barathor: Start
								-- MOD.Barathor: Base required coastal water total off of the target number of regional luxuries to place.
								local target_list = self:GetRegionLuxuryTargetNumbers()
								local target = target_list[self.iNumCivs]
								local water_needed = 8
								if self.regionTerrainCounts[region_number][8] >= water_needed then -- Enough water available.
									table.insert(resource_IDs, res_ID);
									local adjusted_weight = resource_options[2] / (0.1 + (self.luxury_assignment_count[res_ID]/2)) -- If selected before, for a different region, reduce weight.
									table.insert(resource_weights, adjusted_weight);
									iNumAvailableTypes = iNumAvailableTypes + 1;
								end
							end
						end
					-- Land-based resources are automatically approved if they were in the region's option table.
					--res_ID == self.salt_ID
					elseif BalancedRegionals == 1 and (res_ID == self.salt_ID or res_ID == self.spices_ID or res_ID == self.gems_ID or res_ID == self.obsidian_ID or res_ID == self.marble_ID or res_ID == self.rubber_ID or res_ID == self.perfume_ID) then
						-- No salt to regions please, sorry
					else
						table.insert(resource_IDs, res_ID);
						local adjusted_weight = resource_options[2] / (1 + self.luxury_assignment_count[res_ID])
						table.insert(resource_weights, adjusted_weight);
						iNumAvailableTypes = iNumAvailableTypes + 1;
					end
				end
			end
		end
	end
	
	-- If options list is empty, pick from fallback options. First try to respect water-resources not being assigned to regions without coastal starts.
	if iNumAvailableTypes == 0 then
		for index, resource_options in ipairs(self.luxury_fallback_weights) do
			local res_ID = resource_options[1];
			if self.luxury_assignment_count[res_ID] < 3 then -- This type still eligible.
				local test = TestMembership(self.resourceIDs_assigned_to_regions, res_ID)
				if self.iNumTypesAssignedToRegions < self.iNumMaxAllowedForRegions or test == true then -- Won't exceed allowed types.
					if res_ID == self.whale_ID or res_ID == self.pearls_ID or res_ID == self.crab_ID or (self.bModLuxes and res_ID == self.coral_ID) or (beta_using_nova and (res_ID == self.caviar_ID or res_ID == self.red_caviar_ID)) then
						-- No coastal luxes if we use this option
						if not self._lek_coastal_refish then
							if self.startLocationConditions[region_number][1] == true then -- This region's start is along an ocean, so water-based luxuries are allowed.
								-- MOD.Barathor: Start
								-- MOD.Barathor: Base required coastal water total off of the target number of regional luxuries to place.
								local target_list = self:GetRegionLuxuryTargetNumbers()
								local target = target_list[self.iNumCivs]
								local water_needed = 8
								if self.regionTerrainCounts[region_number][8] >= water_needed then -- Enough water available.
									table.insert(resource_IDs, res_ID);
									local adjusted_weight = resource_options[2] / (1 + self.luxury_assignment_count[res_ID]) --If selected before, for a different region, reduce weight.
									table.insert(resource_weights, adjusted_weight);
									iNumAvailableTypes = iNumAvailableTypes + 1;
								end
							end
						end
					elseif res_ID == self.salt_ID then
					-- No salt to regions please, sorry
					else
						table.insert(resource_IDs, res_ID);
						local adjusted_weight = resource_options[2] / (1 + self.luxury_assignment_count[res_ID])
						table.insert(resource_weights, adjusted_weight);
						iNumAvailableTypes = iNumAvailableTypes + 1;
					end
				end
			end
		end
	end

	-- If we get to here and still need to assign a luxury type, it means we have to force a water-based luxury in to this region, period.
	-- This should be the rarest of the rare emergency assignment cases, unless modifications to the system have tightened things too far.
	if iNumAvailableTypes == 0 then
		print("-"); print("Having to use emergency Luxury assignment process for Region#", region_number);
		print("This likely means a near-maximum number of civs in this game, and problems with not having enough legal Luxury types to spread around.");
		print("If you are modifying luxury types or number of regions allowed to get the same type, check to make sure your changes haven't violated the math so each region can have a legal assignment.");
		for index, resource_options in ipairs(self.luxury_fallback_weights) do
			local res_ID = resource_options[1];
			if self.luxury_assignment_count[res_ID] < 3 then -- This type still eligible.
				local test = TestMembership(self.resourceIDs_assigned_to_regions, res_ID)
				if self.iNumTypesAssignedToRegions < self.iNumMaxAllowedForRegions or test == true then -- Won't exceed allowed types.
					table.insert(resource_IDs, res_ID);
					local adjusted_weight = resource_options[2] / (1 + self.luxury_assignment_count[res_ID])
					table.insert(resource_weights, adjusted_weight);
					iNumAvailableTypes = iNumAvailableTypes + 1;
				end
			end
		end
	end
	if iNumAvailableTypes == 0 then -- Bad mojo!
		print("-"); print("FAILED to assign a Luxury type to Region#", region_number); print("-");
	end

	-- Choose luxury.
	local coast_lux = false;
	local num_coast_lux = 0;
	local totalWeight = 0;
	local coastal_luxes = {};
	for i, this_weight in ipairs(resource_weights) do
		totalWeight = totalWeight + this_weight;
	end
	local accumulatedWeight = 0;
	print("----------------------------------- Regional Luxury Assignment Readout For Region #" .. tostring(region_number) .. "-----------------------------------");
	for index = 1, iNumAvailableTypes do
		local threshold = (resource_weights[index] + accumulatedWeight) * 10000 / totalWeight;
		table.insert(res_threshold, threshold);
		accumulatedWeight = accumulatedWeight + resource_weights[index];
		
		if resource_IDs[index] == self.whale_ID or resource_IDs[index] == self.pearls_ID or resource_IDs[index] == self.crab_ID 
			or (beta_using_lekmod and resource_IDs[index] == self.coral_ID) 
			or (beta_using_nova and (resource_IDs[index] == self.caviar_ID or resource_IDs[index] == self.red_caviar_ID)) then
				coast_lux = true;
				num_coast_lux = num_coast_lux + 1;
				coastal_luxes[resource_IDs[index]] = true;
				table.insert(coastal_luxes, resource_IDs[index]);
		end

		print("Res ID: " .. resource_IDs[index]);
		print("Res Weight: " .. resource_weights[index]);
		print("Threshold: " .. threshold);
	end
	local use_this_ID;

	print("");
	print("");
	print("Coast Start: " .. tostring(self.startLocationConditions[region_number][1]));
	print("Coast Lux: " .. tostring(coast_lux));

	local sea_lux_cahnce = Map.Rand(100, "Chance for sea lux as coastal");

	if sea_lux_cahnce > 0 and CoastLux == false then
		coast_lux = false;
	end

	if self.startLocationConditions[region_number][1] == true and coast_lux == true then
		local diceroll = 1 + Map.Rand(num_coast_lux, "Choose resource type - Assign Luxury To Region - Lua");
		print("----------------------- Coastal Lux Chosen -----------------------");
		print("Num Coastal Luxes: " .. tostring(num_coast_lux));
		print("Diceroll: " .. tostring(diceroll));
		use_this_ID = coastal_luxes[diceroll];
		print("Res ID: " .. tostring(use_this_ID));
	else
		local diceroll = Map.Rand(10000, "Choose resource type - Assign Luxury To Region - Lua");
		print("Res Diceroll: " .. diceroll);
		for index, threshold in ipairs(res_threshold) do
			if diceroll <= threshold then -- Choose this resource type.
				use_this_ID = resource_IDs[index];
				break
			end
		end
	end

	return use_this_ID;
end

function AssignStartingPlots:__InitLuxuryWeights()
	-- Initialize luxury data table. Index == Region Type
	-- Customize this function if the terrain will fall significantly
	-- outside Earth normal, or if region definitions have been modified.
	
	-- Note: The water-based luxuries are set to appear in a region only if that region has its start on the coast.
	-- So the weights shown for those are reduced in practice to the degree that a map has inland starts.
	
	

	if self.bModLuxes == true then

		self.luxury_region_weights[1] = {			-- Tundra
		{self.fur_ID,		40},
		{self.marble_ID,	10},
		{self.silver_ID,	40},
		{self.amber_ID,		40},
		{self.salt_ID,		40},
		{self.gold_ID,		10},
		{self.copper_ID,	10},
		{self.gems_ID,		10},
		{self.jade_ID,		10},
		{self.lapis_ID,		10},
		{self.whale_ID,		10},
		{self.crab_ID,		10},
		{self.pearls_ID,	10},
		{self.obsidian_ID,	10},
		{self.coral_ID,		10},	};

		self.luxury_region_weights[2] = {			-- Jungle
		{self.citrus_ID,	40},
		{self.cocoa_ID,		40},
		{self.spices_ID,	40},
		{self.sugar_ID,		40},
		{self.obsidian_ID,	40},
		{self.coconut_ID,	40},
		{self.rubber_ID,	40},
		{self.truffles_ID,	40},
		{self.silk_ID,		10},
		{self.dye_ID,		10},
		{self.fur_ID,		10},
		{self.whale_ID,		10},
		{self.crab_ID,		10},
		{self.pearls_ID,	10},
		{self.coral_ID,		10},	};
		
		self.luxury_region_weights[3] = {			-- Forest
		{self.truffles_ID,	40},
		{self.marble_ID,	05},
		{self.silk_ID,		10},
		{self.dye_ID,		10},
		{self.fur_ID,		40},
		{self.coconut_ID,	10},
		{self.rubber_ID,	10},
		{self.citrus_ID,	10},
		{self.cocoa_ID,		10},
		{self.spices_ID,	10},
		{self.sugar_ID,		10},
		{self.whale_ID,		10},
		{self.crab_ID,		10},
		{self.pearls_ID,	10},
		{self.coral_ID,		10},	};
		
		self.luxury_region_weights[4] = {			-- Desert
		{self.incense_ID,	40},
		{self.marble_ID,	05},
		{self.salt_ID,		40},
		{self.gold_ID,		40},
		{self.lapis_ID,		40},
		{self.obsidian_ID,	10},
		{self.copper_ID,	10},
		{self.silver_ID,	10},
		{self.amber_ID,		10},
		{self.gems_ID,		10},
		{self.jade_ID,		10},
		{self.whale_ID,		10},
		{self.crab_ID,		10},
		{self.pearls_ID,	10},
		{self.coral_ID,		10},	};
		
		self.luxury_region_weights[5] = {			-- Hills
		{self.gold_ID,		30},
		{self.marble_ID,	15},
		{self.silver_ID,	30},
		{self.copper_ID,	30},
		{self.gems_ID,		30},
		{self.salt_ID,		30},
		{self.jade_ID,		30},
		{self.amber_ID,		30},
		{self.lapis_ID,		30},
		{self.obsidian_ID,	30},
		{self.whale_ID,		10},
		{self.crab_ID,		10},
		{self.pearls_ID,	10},
		{self.coral_ID,		10},	};

		
		self.luxury_region_weights[6] = {			-- Plains
		{self.incense_ID,	40},
		{self.marble_ID,	10},
		{self.ivory_ID,		40},
		{self.wine_ID,		40},
		{self.olives_ID,	40},
		{self.coffee_ID,	40},
		{self.tobacco_ID,	10},
		{self.tea_ID,		10},
		{self.perfume_ID,	40},
		{self.cotton_ID,	10},
		{self.whale_ID,		10},
		{self.crab_ID,		10},
		{self.pearls_ID,	10},
		{self.coral_ID,		10},	};
		
		self.luxury_region_weights[7] = {			-- Grass
		{self.tobacco_ID,	40},
		{self.marble_ID,	10},
		{self.tea_ID,		40},
		{self.cotton_ID,	40},
		{self.perfume_ID,	25},
		{self.ivory_ID,		10},
		{self.wine_ID,		10},
		{self.olives_ID,	25},
		{self.coffee_ID,	25},
		{self.whale_ID,		10},
		{self.crab_ID,		10},
		{self.pearls_ID,	10},
		{self.coral_ID,		10},	};
		
		self.luxury_region_weights[8] = {			-- Hybrid
		{self.gold_ID,		30},
		{self.marble_ID,	15},
		{self.silver_ID,	30},					-- MOD.Barathor: Favor very flexible resources, like resources that are mined or in the water.
		{self.copper_ID,	30},
		{self.gems_ID,		30},
		{self.salt_ID,		30},
		{self.jade_ID,		30},
		{self.amber_ID,		30},
		{self.lapis_ID,		30},
		{self.obsidian_ID,	30},
		{self.coffee_ID,	05},
		{self.coconut_ID,	05},
		{self.rubber_ID,	05},
		{self.tobacco_ID,	05},
		{self.tea_ID,		05},
		{self.perfume_ID,	05},
		{self.cotton_ID,	05},
		{self.ivory_ID,		05},
		{self.wine_ID,		05},
		{self.olives_ID,	05},
		{self.incense_ID,	05},
		{self.truffles_ID,	05},
		{self.silk_ID,		05},
		{self.dye_ID,		05},
		{self.fur_ID,		05},
		{self.citrus_ID,	05},
		{self.cocoa_ID,		05},
		{self.spices_ID,	05},
		{self.sugar_ID,		05},
		{self.whale_ID,		20},
		{self.crab_ID,		20},
		{self.pearls_ID,	20},
		{self.coral_ID,		20},	};

		self.luxury_region_weights[9] = {			-- Wetlands
		{self.tobacco_ID,	40},
		{self.tea_ID,		40},
		{self.perfume_ID,	20},
		{self.cotton_ID,	30},
		{self.olives_ID,	20},
		{self.silver_ID,	20},
		{self.sugar_ID,		20},
		{self.copper_ID,	20},
		{self.coral_ID,		20},
		{self.crab_ID,		25},
		{self.pearls_ID,	25},
		{self.coconut_ID,	30},
		{self.rubber_ID,	05},
		{self.whale_ID,		25},
		{self.cocoa_ID,		10},
		{self.truffles_ID,	05},
		{self.spices_ID,	05},
		{self.gems_ID,		20},	};
		
		self.luxury_fallback_weights = {			-- Random / Fallback
		{self.gold_ID,		10},
		{self.silver_ID,	10},					-- MOD.Barathor: Favor water resources since they work great as randoms and make the coasts more interesting. 
		{self.copper_ID,	10},					--				 Also, slightly favor mined resources for their flexibility.
		{self.gems_ID,		10},
		{self.marble_ID,	05},
		{self.salt_ID,		10},
		{self.jade_ID,		10},
		{self.amber_ID,		10},
		{self.lapis_ID,		10},
		{self.obsidian_ID,	10},
		{self.coffee_ID,	05},
		{self.tobacco_ID,	05},
		{self.tea_ID,		05},
		{self.perfume_ID,	05},
		{self.cotton_ID,	05},
		{self.ivory_ID,		05},
		{self.wine_ID,		05},
		{self.olives_ID,	05},
		{self.incense_ID,	05},
		{self.truffles_ID,	05},
		{self.silk_ID,		05},
		{self.dye_ID,		05},
		{self.fur_ID,		05},
		{self.citrus_ID,	05},
		{self.cocoa_ID,		05},
		{self.spices_ID,	05},
		{self.sugar_ID,		05},
		{self.whale_ID,		30},
		{self.crab_ID,		30},
		{self.pearls_ID,	30},
		{self.coconut_ID,	05},
		{self.rubber_ID,	05},
		{self.coral_ID,		30},	};

		self.luxury_city_state_weights = {			-- City States	
		{self.gold_ID,		05},
		{self.obsidian_ID,	05},
		{self.marble_ID,	05},
		{self.silver_ID,	05},					-- MOD.Barathor: Slightly favor water resources since they're flexible and most city-states are coastal.
		{self.copper_ID,	05},					--				 Also, slightly favor mined resources for their flexibility.
		{self.gems_ID,		05},
		{self.salt_ID,		05},
		{self.jade_ID,		05},
		{self.amber_ID,		05},
		{self.lapis_ID,		05},
		{self.coffee_ID,	05},
		{self.tobacco_ID,	05},
		{self.tea_ID,		05},
		{self.perfume_ID,	05},
		{self.cotton_ID,	05},
		{self.ivory_ID,		05},
		{self.wine_ID,		05},
		{self.olives_ID,	05},
		{self.incense_ID,	05},
		{self.truffles_ID,	05},
		{self.silk_ID,		05},
		{self.dye_ID,		05},
		{self.fur_ID,		05},
		{self.citrus_ID,	05},
		{self.cocoa_ID,		05},
		{self.spices_ID,	05},
		{self.sugar_ID,		05},
		{self.coconut_ID,	05},
		{self.rubber_ID,	05},
		{self.whale_ID,		30},
		{self.crab_ID,		30},
		{self.pearls_ID,	30},
		{self.coral_ID,		30},	};
	else
		self.luxury_region_weights[1] = {			-- Tundra
		{self.fur_ID,		40},
		{self.marble_ID,	10},
		{self.whale_ID,		25},
		{self.crab_ID,		25},
		{self.pearls_ID,	25},
		{self.silver_ID,	25},
		{self.copper_ID,	15},
		{self.salt_ID,		20},
		{self.gems_ID,		05},
		{self.dye_ID,		05},	};

		self.luxury_region_weights[2] = {			-- Jungle
		{self.cocoa_ID,		35},
		{self.citrus_ID,	35},
		{self.spices_ID,	35},
		{self.coconut_ID,	35},
		{self.rubber_ID,	35},
		{self.gems_ID,		25},
		{self.sugar_ID,		20},
		{self.pearls_ID,	25},
		{self.copper_ID,	05},
		{self.truffles_ID,	25},
		{self.crab_ID,		25},
		{self.whale_ID,		25},
		{self.silk_ID,		25},
		{self.dye_ID,		25},	};
		
		self.luxury_region_weights[3] = {			-- Forest
		{self.dye_ID,		10},
		{self.silk_ID,		10},
		{self.truffles_ID,	30},
		{self.coconut_ID,	30},
		{self.rubber_ID,	10},
		{self.fur_ID,		10},
		{self.spices_ID,	10},
		{self.citrus_ID,	05},
		{self.salt_ID,		05},
		{self.copper_ID,	05},
		{self.cocoa_ID,		05},
		{self.crab_ID,		25},
		{self.whale_ID,		25},
		{self.pearls_ID,	25},	};
		
		self.luxury_region_weights[4] = {			-- Desert
		{self.incense_ID,	35},
		{self.salt_ID,		25},
		{self.marble_ID,	05},
		{self.gold_ID,		25},
		{self.copper_ID,	25},
		{self.cotton_ID,	15},
		{self.sugar_ID,		15},
		{self.pearls_ID,	25},
		{self.crab_ID,		25},
		{self.whale_ID,		25},
		{self.citrus_ID,	05},	};
		
		self.luxury_region_weights[5] = {			-- Hills
		{self.gold_ID,		30},
		{self.marble_ID,	15},
		{self.silver_ID,	30},
		{self.copper_ID,	30},
		{self.gems_ID,		30},
		{self.pearls_ID,	25},
		{self.salt_ID,		20},
		{self.crab_ID,		25},
		{self.whale_ID,		25},	};
		
		self.luxury_region_weights[6] = {			-- Plains
		{self.ivory_ID,		35},
		{self.wine_ID,		35},
		{self.marble_ID,	05},
		{self.salt_ID,		05},
		{self.incense_ID,	25},
		{self.spices_ID,	25},
		{self.whale_ID,		25},
		{self.pearls_ID,	25},
		{self.crab_ID,		25},
		{self.truffles_ID,	25},
		{self.rubber_ID,	25},
		{self.gold_ID,		25},	};
		
		self.luxury_region_weights[7] = {			-- Grass
		{self.cotton_ID,	30},
		{self.marble_ID,	10},
		{self.silver_ID,	20},
		{self.sugar_ID,		20},
		{self.copper_ID,	20},
		{self.crab_ID,		25},
		{self.pearls_ID,	25},
		{self.whale_ID,		25},
		{self.cocoa_ID,		25},
		{self.truffles_ID,	05},
		{self.spices_ID,	05},
		{self.gems_ID,		25},	};
		
		self.luxury_region_weights[8] = {			-- Hybrid
		{self.ivory_ID,		15},
		{self.cotton_ID,	15},
		{self.wine_ID,		15},
		{self.marble_ID,	10},
		{self.silver_ID,	10},
		{self.salt_ID,		05},
		{self.copper_ID,	20},
		{self.whale_ID,		25},
		{self.pearls_ID,	25},
		{self.crab_ID,		25},
		{self.truffles_ID,	10},
		{self.cocoa_ID,		10},
		{self.spices_ID,	05},
		{self.sugar_ID,		05},
		{self.citrus_ID,	05},
		{self.incense_ID,	05},
		{self.silk_ID,		05},
		{self.coconut_ID,	10},
		{self.rubber_ID,	10},
		{self.gems_ID,		15},
		{self.gold_ID,		05},	};

		self.luxury_region_weights[9] = {			-- Wetlands
		{self.cotton_ID,	30},
		{self.silver_ID,	20},
		{self.sugar_ID,		20},
		{self.copper_ID,	20},
		{self.crab_ID,		25},
		{self.pearls_ID,	25},
		{self.whale_ID,		25},
		{self.cocoa_ID,		10},
		{self.coconut_ID,	25},
		{self.truffles_ID,	05},
		{self.spices_ID,	05},
		{self.gems_ID,		20},	};
		
		self.luxury_fallback_weights = {			-- Fallbacks, in case of extreme map conditions, or
		{self.whale_ID,		10},					-- for games with oodles of civilizations.
		{self.pearls_ID,	10},
		{self.gold_ID,		10},
		{self.marble_ID,	05},
		{self.silver_ID,	05},					-- This list is also used to assign Disabled and Random types.
		{self.gems_ID,		10},					-- So it's important that this list contain every available luxury type.
		{self.ivory_ID,		05},
		{self.fur_ID,		10},					-- NOTE: Marble affects Wonders, so is handled as a special case, on the side.
		{self.dye_ID,		05},
		{self.spices_ID,	05},
		{self.silk_ID,		05},
		{self.sugar_ID,		05},
		{self.cotton_ID,	05},
		{self.wine_ID,		05},
		{self.incense_ID,	05},
		{self.copper_ID,	05},
		{self.salt_ID,		05},
		{self.citrus_ID,	05},
		{self.truffles_ID,	05},
		{self.cocoa_ID,		05},
		{self.rubber_ID,	05},
		{self.coconut_ID,	05},
		{self.crab_ID,		10},	};

		self.luxury_city_state_weights = {			-- Weights for City States
		{self.whale_ID,		5},					-- Leaning toward types that are used less often by civs.
		{self.pearls_ID,	5},
		{self.gold_ID,		5},
		{self.marble_ID,	5},					-- Recommended that this list also contains every available luxury.
		{self.silver_ID,	5},
		{self.gems_ID,		5},					-- NOTE: Marble affects Wonders, so is handled as a special case, on the side.
		{self.ivory_ID,		5},
		{self.fur_ID,		10},
		{self.dye_ID,		20},
		{self.spices_ID,	20},
		{self.silk_ID,		20},
		{self.sugar_ID,		25},
		{self.cotton_ID,	20},
		{self.wine_ID,		20},
		{self.incense_ID,	25},
		{self.copper_ID,	5},
		{self.salt_ID,		5},
		{self.citrus_ID,	5},
		{self.truffles_ID,	5},
		{self.cocoa_ID,		5},
		{self.crab_ID,		5},	};
	end

	local function AddLux(list, id, weight)
		if list ~= nil and id ~= nil then
			table.insert(list, {id, weight});
		end
	end

	if beta_using_nova then
		AddLux(self.luxury_region_weights[6], self.beer_ID,       30);	-- Plains
		AddLux(self.luxury_region_weights[7], self.beer_ID,       20);	-- Grass
		AddLux(self.luxury_region_weights[3], self.honey_ID,      30);	-- Forest
		AddLux(self.luxury_region_weights[2], self.honey_ID,      15);	-- Jungle
		AddLux(self.luxury_region_weights[6], self.cognac_ID,     35);	-- Plains (grapes, like Wine)
		AddLux(self.luxury_region_weights[7], self.cognac_ID,     15);	-- Grass
		AddLux(self.luxury_region_weights[7], self.cheese_ID,     30);	-- Grass (pasture)
		AddLux(self.luxury_region_weights[6], self.cheese_ID,     15);	-- Plains
		AddLux(self.luxury_region_weights[9], self.rice_ID,       30);	-- Wetlands (paddies)
		AddLux(self.luxury_region_weights[7], self.rice_ID,       15);	-- Grass
		AddLux(self.luxury_region_weights[5], self.steel_ID,      30);	-- Hills (mined)
		AddLux(self.luxury_region_weights[8], self.steel_ID,      15);	-- Hybrid
		AddLux(self.luxury_region_weights[5], self.platinum_ID,   30);	-- Hills (mined)
		AddLux(self.luxury_region_weights[1], self.platinum_ID,   15);	-- Tundra (precious metal, like Silver/Gold)
		-- Nova 11.09.2026: вес серы поднят по просьбе владельца -- выпадала редко (пустыня 30->60,
		-- холмы 20->45, смешанный регион 0->20). Ставится она только на холмы, поэтому в луга и
		-- равнины её не добавляем: там её негде было бы разложить.
		AddLux(self.luxury_region_weights[4], self.sulfur_ID,     60);	-- Desert (volcanic/mined)
		AddLux(self.luxury_region_weights[5], self.sulfur_ID,     45);	-- Hills
		AddLux(self.luxury_region_weights[8], self.sulfur_ID,     20);	-- Hybrid (обычно с холмами)
		AddLux(self.luxury_region_weights[1], self.potato_ID,     25);	-- Tundra (cool-climate crop)
		AddLux(self.luxury_region_weights[6], self.potato_ID,     15);	-- Plains
		AddLux(self.luxury_region_weights[6], self.barley_ID,     30);	-- Plains (dry grain)
		AddLux(self.luxury_region_weights[4], self.barley_ID,     10);	-- Desert
		AddLux(self.luxury_region_weights[7], self.barley_ID,     15);	-- Grass
		AddLux(self.luxury_region_weights[2], self.pineapple_ID,  35);	-- Jungle (tropical fruit)
		AddLux(self.luxury_region_weights[9], self.pineapple_ID,  10);	-- Wetlands
		-- Nova: Limestone must never become a region's exclusive luxury type, so it is deliberately
		-- NOT added to luxury_region_weights here (see also the unconditional limestone_ID skip
		-- clauses added to AssignLuxuryToRegion). It stays in luxury_fallback_weights/
		-- luxury_city_state_weights below, so it is still placed normally as a City-State or
		-- Random luxury -- just never as a region's regional luxury.
		AddLux(self.luxury_region_weights[9], self.feathers_ID,   30);	-- Wetlands (waterfowl)
		AddLux(self.luxury_region_weights[1], self.feathers_ID,   15);	-- Tundra
		AddLux(self.luxury_region_weights[3], self.feathers_ID,   10);	-- Forest
		-- Water luxuries: added to every region table like Whale/Pearls/Crab. Coastal availability
		-- is enforced separately by the coastal-resource check inside AssignLuxuryToRegion.
		for region_type = 1, 9 do
			AddLux(self.luxury_region_weights[region_type], self.caviar_ID,     25);
			AddLux(self.luxury_region_weights[region_type], self.red_caviar_ID, 25);
		end
		-- Fallback weights: per in-file comments, this list should contain every available luxury.
		AddLux(self.luxury_fallback_weights, self.beer_ID,       10);
		AddLux(self.luxury_fallback_weights, self.honey_ID,      10);
		AddLux(self.luxury_fallback_weights, self.cognac_ID,     10);
		AddLux(self.luxury_fallback_weights, self.cheese_ID,     10);
		AddLux(self.luxury_fallback_weights, self.rice_ID,       10);
		AddLux(self.luxury_fallback_weights, self.steel_ID,      10);
		AddLux(self.luxury_fallback_weights, self.platinum_ID,   10);
		AddLux(self.luxury_fallback_weights, self.sulfur_ID,     20);	-- Nova 11.09.2026: было 10
		AddLux(self.luxury_fallback_weights, self.potato_ID,     10);
		AddLux(self.luxury_fallback_weights, self.barley_ID,     10);
		AddLux(self.luxury_fallback_weights, self.pineapple_ID,  10);
		AddLux(self.luxury_fallback_weights, self.limestone_ID,  10);
		AddLux(self.luxury_fallback_weights, self.feathers_ID,   10);
		AddLux(self.luxury_fallback_weights, self.caviar_ID,     10);
		AddLux(self.luxury_fallback_weights, self.red_caviar_ID, 10);
		-- City-State exclusive weights: same rationale, every available luxury should be listed.
		AddLux(self.luxury_city_state_weights, self.beer_ID,       10);
		AddLux(self.luxury_city_state_weights, self.honey_ID,      10);
		AddLux(self.luxury_city_state_weights, self.cognac_ID,     10);
		AddLux(self.luxury_city_state_weights, self.cheese_ID,     10);
		AddLux(self.luxury_city_state_weights, self.rice_ID,       10);
		AddLux(self.luxury_city_state_weights, self.steel_ID,      5);
		AddLux(self.luxury_city_state_weights, self.platinum_ID,   5);
		AddLux(self.luxury_city_state_weights, self.sulfur_ID,     5);
		AddLux(self.luxury_city_state_weights, self.potato_ID,     10);
		AddLux(self.luxury_city_state_weights, self.barley_ID,     10);
		AddLux(self.luxury_city_state_weights, self.pineapple_ID,  10);
		AddLux(self.luxury_city_state_weights, self.limestone_ID,  5);
		AddLux(self.luxury_city_state_weights, self.feathers_ID,   10);
		AddLux(self.luxury_city_state_weights, self.caviar_ID,     5);
		AddLux(self.luxury_city_state_weights, self.red_caviar_ID, 5);
	end
end


-- more nova compatability:

function AssignStartingPlots:GetListOfAllowableLuxuriesAtCitySite(x, y, radius, loc_is_coastal)
	--print("-"); print("- -"); print("Getting list of luxuries allowable at city state site:", x, y, "Radius:", radius);
	local iW, iH = Map.GetGridSize();
	local wrapX = Map:IsWrapX();
	local wrapY = Map:IsWrapY();
	local odd = self.firstRingYIsOdd;
	local even = self.firstRingYIsEven;
	local nextX, nextY, plot_adjustments;
	local allowed_luxuries = table.fill(false, 99);		-- MOD.Barathor: original = 35; updated to hold higher luxury ID's
	local function AllowNewLux(id) if id ~= nil then allowed_luxuries[id] = true end end	-- Nova: nil-guard for our custom luxuries



	for ripple_radius = 1, radius do
		local ripple_value = radius - ripple_radius + 1;
		local currentX = x - ripple_radius;
		local currentY = y;
		for direction_index = 1, 6 do
			for plot_to_handle = 1, ripple_radius do
			 	if currentY / 2 > math.floor(currentY / 2) then
					plot_adjustments = odd[direction_index];
				else
					plot_adjustments = even[direction_index];
				end
				nextX = currentX + plot_adjustments[1];
				nextY = currentY + plot_adjustments[2];
				if wrapX == false and (nextX < 0 or nextX >= iW) then
					-- X is out of bounds.
				elseif wrapY == false and (nextY < 0 or nextY >= iH) then
					-- Y is out of bounds.
				else
					local realX = nextX;
					local realY = nextY;
					if wrapX then
						realX = realX % iW;
					end
					if wrapY then
						realY = realY % iH;
					end
					-- We've arrived at the correct x and y for the current plot.
					local plot = Map.GetPlot(realX, realY);
					local plotType = plot:GetPlotType()
					local terrainType = plot:GetTerrainType()
					local featureType = plot:GetFeatureType()
					local plotIndex = realY * iW + realX + 1;
					-- MOD.Barathor: Start
					--[[ MOD.Barathor: Fixed: Check to make sure this plot doesn't already contain a resource!
						 This corrects a rare bug that occurs and denies some civs their 2nd bonus luxury type, since 
						 it would mark a tile's resource options to "true" when there's already a regional luxury present. ]]
					if plot:GetResourceType(-1) == -1 then	
						-- Check this plot for luxury placement eligibility. Set allowed luxuries to true.
						--[[ MOD.Barathor: Updated all conditions below.  Also added expansion and mod luxuries.
							 This function is used for placing luxuries at city-states and second types at civ starts. ]]
						if plotType == PlotTypes.PLOT_OCEAN then -- Testing for Water Luxury eligibility. This is more involved than land-based.
							if terrainType == TerrainTypes.TERRAIN_COAST then
								if plot:IsLake() == false then
									if featureType ~= self.feature_atoll and featureType ~= FeatureTypes.FEATURE_ICE and loc_is_coastal == true then
										allowed_luxuries[self.whale_ID] = true
										allowed_luxuries[self.pearls_ID] = true
										allowed_luxuries[self.crab_ID] = true
										if self.bModLuxes == true then
											allowed_luxuries[self.coral_ID] = true
										end
										if beta_using_nova then
											AllowNewLux(self.caviar_ID)
											AllowNewLux(self.red_caviar_ID)
										end
									end
								end
							end
						--[[ MOD.Barathor: With my new FixResourceGraphics(), plot and feature type doesn't matter.
							 The only important thing is the terrain type. This greatly increases the flexibility of
							 placing luxuries at city-states and can easily support more diversity in assignments. ]]
						elseif plotType == PlotTypes.PLOT_HILLS or plotType == PlotTypes.PLOT_LAND then
							if terrainType == TerrainTypes.TERRAIN_TUNDRA then
								allowed_luxuries[self.marble_ID] = true
								allowed_luxuries[self.gold_ID] = true
								allowed_luxuries[self.silver_ID] = true
								allowed_luxuries[self.copper_ID] = true	
								allowed_luxuries[self.gems_ID] = true
								allowed_luxuries[self.salt_ID] = true
								
								if self.bModLuxes == true then
									allowed_luxuries[self.jade_ID] = true
									allowed_luxuries[self.amber_ID] = true
									allowed_luxuries[self.lapis_ID] = true
									allowed_luxuries[self.obsidian_ID] = true
								end
								--
								allowed_luxuries[self.fur_ID] = true
								allowed_luxuries[self.dye_ID] = true
								if beta_using_nova then
									AllowNewLux(self.steel_ID)
									AllowNewLux(self.platinum_ID)
									AllowNewLux(self.limestone_ID)
									AllowNewLux(self.potato_ID)
									AllowNewLux(self.feathers_ID)
								end
							elseif terrainType == TerrainTypes.TERRAIN_DESERT then
								allowed_luxuries[self.marble_ID] = true
								allowed_luxuries[self.gold_ID] = true
								allowed_luxuries[self.silver_ID] = true
								allowed_luxuries[self.copper_ID] = true	
								allowed_luxuries[self.gems_ID] = true
								allowed_luxuries[self.salt_ID] = true
								
								if self.bModLuxes == true then
									allowed_luxuries[self.jade_ID] = true
									allowed_luxuries[self.amber_ID] = true
									allowed_luxuries[self.lapis_ID] = true
									allowed_luxuries[self.obsidian_ID] = true
								end
								--
								allowed_luxuries[self.incense_ID] = true
								allowed_luxuries[self.ivory_ID] = true
								if beta_using_nova then
									AllowNewLux(self.steel_ID)
									AllowNewLux(self.platinum_ID)
									AllowNewLux(self.sulfur_ID)
									AllowNewLux(self.limestone_ID)
									AllowNewLux(self.barley_ID)
								end
							elseif terrainType == TerrainTypes.TERRAIN_PLAINS then
								allowed_luxuries[self.marble_ID] = true
								allowed_luxuries[self.gold_ID] = true
								allowed_luxuries[self.silver_ID] = true
								allowed_luxuries[self.copper_ID] = true	
								allowed_luxuries[self.gems_ID] = true
								allowed_luxuries[self.salt_ID] = true
								
								if self.bModLuxes == true then
									allowed_luxuries[self.jade_ID] = true
									allowed_luxuries[self.amber_ID] = true
									allowed_luxuries[self.lapis_ID] = true
									allowed_luxuries[self.obsidian_ID] = true
									allowed_luxuries[self.coconut_ID] = true
									allowed_luxuries[self.rubber_ID] = true
								end

								--
								allowed_luxuries[self.spices_ID] = true
								allowed_luxuries[self.silk_ID] = true
								allowed_luxuries[self.sugar_ID] = true
								allowed_luxuries[self.citrus_ID] = true
								allowed_luxuries[self.truffles_ID] = true
								allowed_luxuries[self.cocoa_ID] = true
								allowed_luxuries[self.fur_ID] = true
								allowed_luxuries[self.dye_ID] = true
								
								--
								allowed_luxuries[self.cotton_ID] = true
								allowed_luxuries[self.wine_ID] = true
								allowed_luxuries[self.ivory_ID] = true
								
								if self.bModLuxes == true then
									allowed_luxuries[self.coffee_ID] = true
									allowed_luxuries[self.tea_ID] = true
									allowed_luxuries[self.tobacco_ID] = true
									allowed_luxuries[self.perfume_ID] = true
									allowed_luxuries[self.olives_ID] = true
									
								end

								allowed_luxuries[self.incense_ID] = true

								if beta_using_nova then
									AllowNewLux(self.steel_ID)
									AllowNewLux(self.platinum_ID)
									AllowNewLux(self.limestone_ID)
									AllowNewLux(self.beer_ID)
									AllowNewLux(self.cognac_ID)
									AllowNewLux(self.cheese_ID)
									AllowNewLux(self.rice_ID)
									AllowNewLux(self.barley_ID)
									AllowNewLux(self.pineapple_ID)
									AllowNewLux(self.potato_ID)
									AllowNewLux(self.honey_ID)
									AllowNewLux(self.feathers_ID)
								end

							elseif terrainType == TerrainTypes.TERRAIN_GRASS then
								allowed_luxuries[self.marble_ID] = true
								allowed_luxuries[self.gold_ID] = true
								allowed_luxuries[self.silver_ID] = true
								allowed_luxuries[self.copper_ID] = true	
								allowed_luxuries[self.gems_ID] = true
								allowed_luxuries[self.salt_ID] = true
								
								if self.bModLuxes == true then
									allowed_luxuries[self.jade_ID] = true
									allowed_luxuries[self.amber_ID] = true
									allowed_luxuries[self.lapis_ID] = true
									allowed_luxuries[self.obsidian_ID] = true
								end

								--
								allowed_luxuries[self.spices_ID] = true
								allowed_luxuries[self.silk_ID] = true
								allowed_luxuries[self.sugar_ID] = true
								allowed_luxuries[self.citrus_ID] = true
								allowed_luxuries[self.truffles_ID] = true
								allowed_luxuries[self.cocoa_ID] = true
								allowed_luxuries[self.fur_ID] = true
								allowed_luxuries[self.dye_ID] = true
								if beta_using_lekmod then
									allowed_luxuries[self.coconut_ID] = true
								end
								--
								allowed_luxuries[self.cotton_ID] = true
								allowed_luxuries[self.wine_ID] = true
								allowed_luxuries[self.ivory_ID] = true
								
								if self.bModLuxes == true then
									allowed_luxuries[self.coffee_ID] = true
									allowed_luxuries[self.tea_ID] = true
									allowed_luxuries[self.tobacco_ID] = true
									allowed_luxuries[self.olives_ID] = true
									allowed_luxuries[self.rubber_ID] = true
								end

								allowed_luxuries[self.incense_ID] = true
								if beta_using_nova then
									AllowNewLux(self.steel_ID)
									AllowNewLux(self.platinum_ID)
									AllowNewLux(self.limestone_ID)
									AllowNewLux(self.beer_ID)
									AllowNewLux(self.cognac_ID)
									AllowNewLux(self.cheese_ID)
									AllowNewLux(self.rice_ID)
									AllowNewLux(self.barley_ID)
									AllowNewLux(self.pineapple_ID)
									AllowNewLux(self.potato_ID)
									AllowNewLux(self.honey_ID)
									AllowNewLux(self.feathers_ID)
								end
							end
						end
					end
					-- MOD.Barathor: End
					currentX, currentY = nextX, nextY;
				end
			end
		end
	end
	return allowed_luxuries
end

-- more nova compatability

function AssignStartingPlots:GetListOfAllowableLuxuriesNearCitySite(x, y, radius, loc_is_coastal)
	--print("-"); print("- -"); print("Getting list of luxuries allowable at city state site:", x, y, "Radius:", radius);
	local iW, iH = Map.GetGridSize();
	local wrapX = Map:IsWrapX();
	local wrapY = Map:IsWrapY();
	local odd = self.firstRingYIsOdd;
	local even = self.firstRingYIsEven;
	local nextX, nextY, plot_adjustments;
	local allowed_luxuries = table.fill(false, 41);
	local function AllowNewLux(id) if id ~= nil then allowed_luxuries[id] = true end end	-- Nova: nil-guard for our custom luxuries
	--print("Radius = ", radius);
	for ripple_radius = 4, radius do
		--print("Ripple Radius = ", ripple_radius);
		local ripple_value = radius - ripple_radius + 1;
		local currentX = x - ripple_radius;
		local currentY = y;
		for direction_index = 1, 6 do
			for plot_to_handle = 1, ripple_radius do
			 	if currentY / 2 > math.floor(currentY / 2) then
					plot_adjustments = odd[direction_index];
				else
					plot_adjustments = even[direction_index];
				end
				nextX = currentX + plot_adjustments[1];
				nextY = currentY + plot_adjustments[2];
				if wrapX == false and (nextX < 0 or nextX >= iW) then
					-- X is out of bounds.
				elseif wrapY == false and (nextY < 0 or nextY >= iH) then
					-- Y is out of bounds.
				else
					local realX = nextX;
					local realY = nextY;
					if wrapX then
						realX = realX % iW;
					end
					if wrapY then
						realY = realY % iH;
					end
					-- We've arrived at the correct x and y for the current plot.
					local plot = Map.GetPlot(realX, realY);
					local plotType = plot:GetPlotType()
					local terrainType = plot:GetTerrainType()
					local featureType = plot:GetFeatureType()
					local plotIndex = realY * iW + realX + 1;
					-- Check this plot for luxury placement eligibility. Set allowed luxuries to true.
					if plotType == PlotTypes.PLOT_OCEAN then -- Testing for Water Luxury eligibility. This is more involved than land-based.
						if terrainType == TerrainTypes.TERRAIN_COAST then
							if plot:IsLake() == false then
								if featureType ~= self.feature_atoll and featureType ~= FeatureTypes.FEATURE_ICE and loc_is_coastal == true then
									allowed_luxuries[self.whale_ID] = true;
									allowed_luxuries[self.pearls_ID] = true;
									allowed_luxuries[self.crab_ID] = true;
									if beta_using_nova then
										AllowNewLux(self.caviar_ID);
										AllowNewLux(self.red_caviar_ID);
									end
									--print("-"); print("Coast Allowed");
								end
							end
						end
					-- Checking for land-based eligibility.
					elseif plotType == PlotTypes.PLOT_HILLS and terrainType ~= TerrainTypes.TERRAIN_SNOW then
						--print("-"); print("Hills Allowed");
						allowed_luxuries[self.gold_ID] = true;
						allowed_luxuries[self.silver_ID] = true;
						allowed_luxuries[self.gems_ID] = true;
						if beta_using_nova then
							AllowNewLux(self.steel_ID);
							AllowNewLux(self.platinum_ID);
						end

						if featureType == FeatureTypes.NO_FEATURE then
							allowed_luxuries[self.marble_ID] = true;
							allowed_luxuries[self.copper_ID] = true;
							if beta_using_nova then
								AllowNewLux(self.limestone_ID);
							end
						end
					elseif plotType == PlotTypes.PLOT_LAND then
						if featureType == FeatureTypes.NO_FEATURE then
							if terrainType == TerrainTypes.TERRAIN_TUNDRA then
								allowed_luxuries[self.fur_ID] = true;
								allowed_luxuries[self.silver_ID] = true;
								allowed_luxuries[self.marble_ID] = true;
								allowed_luxuries[self.salt_ID] = true;
								allowed_luxuries[self.copper_ID] = true;
								if beta_using_nova then
									AllowNewLux(self.potato_ID);
									AllowNewLux(self.feathers_ID);
									AllowNewLux(self.platinum_ID);
								end
								--print("-"); print("Flat No Feature Tundra Allowed");
							elseif terrainType == TerrainTypes.TERRAIN_DESERT then
								allowed_luxuries[self.gold_ID] = true;
								allowed_luxuries[self.marble_ID] = true;
								allowed_luxuries[self.incense_ID] = true;
								allowed_luxuries[self.salt_ID] = true;
								allowed_luxuries[self.copper_ID] = true;
								if beta_using_nova then
									AllowNewLux(self.sulfur_ID);
									AllowNewLux(self.barley_ID);
									AllowNewLux(self.limestone_ID);
								end
								--print("-"); print("Flat No Feature Desert Allowed");
							elseif terrainType == TerrainTypes.TERRAIN_PLAINS then
								allowed_luxuries[self.marble_ID] = true;
								allowed_luxuries[self.ivory_ID] = true;
								allowed_luxuries[self.wine_ID] = true;
								allowed_luxuries[self.incense_ID] = true;
								allowed_luxuries[self.salt_ID] = true;
								if beta_using_nova then
									AllowNewLux(self.beer_ID);
									AllowNewLux(self.cognac_ID);
									AllowNewLux(self.barley_ID);
									AllowNewLux(self.limestone_ID);
								end
								--print("-"); print("Flat No Feature Plains Allowed");
							elseif terrainType == TerrainTypes.TERRAIN_GRASS then
								if plot:IsFreshWater() then
									allowed_luxuries[self.sugar_ID] = true;
									allowed_luxuries[self.cotton_ID] = true;
									allowed_luxuries[self.wine_ID] = true;
									if beta_using_nova then
										AllowNewLux(self.rice_ID);
										AllowNewLux(self.cheese_ID);
									end
									--print("-"); print("Flat No Feature Fresh Grass Allowed");
								else
									allowed_luxuries[self.marble_ID] = true;
									allowed_luxuries[self.ivory_ID] = true;
									allowed_luxuries[self.cotton_ID] = true;
									allowed_luxuries[self.wine_ID] = true;
									if beta_using_nova then
										AllowNewLux(self.beer_ID);
										AllowNewLux(self.cognac_ID);
										AllowNewLux(self.cheese_ID);
									end
									--print("-"); print("Flat No Feature Grass Allowed");
								end
							end
						elseif featureType == FeatureTypes.FEATURE_MARSH then		
							allowed_luxuries[self.dye_ID] = true;
							allowed_luxuries[self.sugar_ID] = true;
							if beta_using_lekmod then
								allowed_luxuries[self.rubber_ID_] = true;
								allowed_luxuries[self.coconut_ID] = true;
							end
							if beta_using_nova then
								AllowNewLux(self.rice_ID);
								AllowNewLux(self.feathers_ID);
							end
							--print("-"); print("Flat Marsh Allowed");
						elseif featureType == FeatureTypes.FEATURE_FLOOD_PLAINS then		
							allowed_luxuries[self.cotton_ID] = true;
							allowed_luxuries[self.incense_ID] = true;
							allowed_luxuries[self.citrus_ID] = true;
							if beta_using_nova then
								AllowNewLux(self.rice_ID);
								AllowNewLux(self.barley_ID);
								AllowNewLux(self.feathers_ID);
							end
							--print("-"); print("Flat Flood Plains Allowed");
						elseif featureType == FeatureTypes.FEATURE_JUNGLE then		
							allowed_luxuries[self.gems_ID] = true;
							allowed_luxuries[self.dye_ID] = true;
							allowed_luxuries[self.spices_ID] = true;
							allowed_luxuries[self.silk_ID] = true;
							allowed_luxuries[self.sugar_ID] = true;
							allowed_luxuries[self.cocoa_ID] = true;
							allowed_luxuries[self.citrus_ID] = true;
							allowed_luxuries[self.truffles_ID] = true;
							if beta_using_lekmod then
								allowed_luxuries[self.rubber_ID] = true;
								allowed_luxuries[self.coconut_ID] = true;
							end
							if beta_using_nova then
								AllowNewLux(self.pineapple_ID);
								AllowNewLux(self.honey_ID);
							end

							--print("-"); print("Flat Jungle Allowed");
						elseif featureType == FeatureTypes.FEATURE_FOREST then		
							allowed_luxuries[self.fur_ID] = true;
							allowed_luxuries[self.dye_ID] = true;
							if beta_using_lekmod then
								allowed_luxuries[self.rubber_ID] = true;
								allowed_luxuries[self.coconut_ID] = true;
							end
							if beta_using_nova then
								AllowNewLux(self.honey_ID)
							end
							--print("-"); print("Flat Forest Allowed");
							if terrainType == TerrainTypes.TERRAIN_TUNDRA then
								allowed_luxuries[self.silver_ID] = true;
								--print("-"); print("Flat Tundra Forest Allowed");
							else
								allowed_luxuries[self.spices_ID] = true;
								allowed_luxuries[self.silk_ID] = true;
								allowed_luxuries[self.citrus_ID] = true;
								allowed_luxuries[self.truffles_ID] = true;
								if beta_using_lekmod then
									allowed_luxuries[self.rubber_ID] = true;
									allowed_luxuries[self.coconut_ID] = true;
								end
								if beta_using_nova then
									AllowNewLux(self.feathers_ID);
								end
								--print("-"); print("Flat Forest No Tundra Allowed");
							end
						end
					end
					currentX, currentY = nextX, nextY;
				end
			end
		end
	end

	--for i, v in pairs(allowed_luxuries) do
		--print("Idx: ", i, v);
	--end
	return allowed_luxuries
end

-- more nova compatability

function AssignStartingPlots:GetIndicesForLuxuryType(resource_ID)
	-- This function will identify up to four of the fifteen "Luxury Plot Lists"
	-- (visually listed on screen directly above this text) that match terrain 
	-- best suitable for this type of luxury.
	--print("-"); print("Obtaining indices for Luxury#", resource_ID);

	local primary, secondary, tertiary, quaternary, quinary, senary = -1, -1, -1, -1, -1, -1;	-- MOD.Barathor: New -- added a quinary and senary list
																								-- MOD.Barathor: Modders, don't forget, if you add or remove indices, make sure you have the correct number of primary, secondary, etc. as well!
	-- MOD.Barathor: New -- All Indices are either updated or new.
	-- Water Luxuries
	if resource_ID == self.whale_ID then
		primary = 1;
	elseif resource_ID == self.pearls_ID then
		primary = 1;
	elseif resource_ID == self.crab_ID then
		primary = 1;
	elseif resource_ID == self.coral_ID then
		primary = 1;
	-- Rock Luxuries
	elseif resource_ID == self.marble_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 27, 24, 36, 37, 5, 31;
	elseif resource_ID == self.gold_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 27, 24, 36, 37, 5, 31;
	elseif resource_ID == self.silver_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 27, 24, 36, 37, 5, 31;
	elseif resource_ID == self.copper_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 27, 24, 36, 37, 5, 31;
	elseif resource_ID == self.gems_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 27, 24, 36, 37, 5, 31;
	elseif resource_ID == self.salt_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 27, 24, 36, 37, 5, 31;
	elseif resource_ID == self.jade_ID then							
		primary, secondary, tertiary, quaternary, quinary, senary = 27, 24, 36, 37, 5, 31;
	elseif resource_ID == self.amber_ID then						
		primary, secondary, tertiary, quaternary, quinary, senary = 27, 24, 36, 37, 5, 31;	
	elseif resource_ID == self.lapis_ID then							
		primary, secondary, tertiary, quaternary, quinary, senary = 27, 24, 36, 37, 5, 31;
	elseif resource_ID == self.obsidian_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 27, 24, 36, 37, 5, 31;
	-- Tree Luxuries
	elseif resource_ID == self.cocoa_ID then						
		primary, secondary, tertiary, quaternary, quinary, senary = 8, 15, 28, 37, 24, 2;
	elseif resource_ID == self.citrus_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 8, 15, 28, 37, 24, 2;
	elseif resource_ID == self.spices_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 8, 15, 28, 37, 24, 2;
	elseif resource_ID == self.sugar_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 8, 15, 28, 37, 24, 2;
	elseif resource_ID == self.truffles_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 15, 8, 28, 37, 24, 2;
	elseif resource_ID == self.rubber_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 8, 15, 28, 37, 24, 2;
	elseif resource_ID == self.coconut_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 8, 15, 28, 37, 24, 2;
	elseif resource_ID == self.silk_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 15, 8, 28, 37, 24, 2;
	elseif resource_ID == self.dye_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 9, 8, 5, 38, 23, 2;
	elseif resource_ID == self.fur_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 21, 15, 7, 38, 23, 2;
	-- Land Luxuries
	elseif resource_ID == self.incense_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 39, 11, 22, 33, 28, 16;
	elseif resource_ID == self.ivory_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 11, 16, 39, 22, 33, 28;
	elseif resource_ID == self.wine_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 11, 16, 33, 24, 28, 2;
	elseif resource_ID == self.olives_ID then						
		primary, secondary, tertiary, quaternary, quinary, senary = 11, 16, 33, 24, 28, 2;
	elseif resource_ID == self.coffee_ID then						
		primary, secondary, tertiary, quaternary, quinary, senary = 11, 16, 33, 24, 28, 2;	
	elseif resource_ID == self.tobacco_ID then						
		primary, secondary, tertiary, quaternary, quinary, senary = 16, 11, 33, 24, 28, 2;
	elseif resource_ID == self.tea_ID then							
		primary, secondary, tertiary, quaternary, quinary, senary = 16, 11, 33, 24, 28, 2;
	elseif resource_ID == self.perfume_ID then						
		primary, secondary, tertiary, quaternary, quinary, senary = 16, 11, 33, 24, 28, 2;
	elseif resource_ID == self.cotton_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 16, 11, 33, 24, 28, 2;
	
	
	elseif resource_ID == self.caviar_ID then
		primary = 1;
	elseif resource_ID == self.red_caviar_ID then
		primary = 1;
	elseif resource_ID == self.beer_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 16, 11, 12, 18, 33, 2;
	elseif resource_ID == self.cognac_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 11, 16, 33, 37, -1, 2;
	elseif resource_ID == self.cheese_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 16, 11, 13, 33, 37, 2;
	elseif resource_ID == self.honey_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 9, 15, 8, -1, 33, 2;
	elseif resource_ID == self.rice_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 13, 19, 3, 2, 12, 18;
	-- MOD: steel/platinum/sulfur are IMPROVEMENT_MINE luxuries -- restricted to hills, desert-free (items #3+#4).
	elseif resource_ID == self.steel_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 24, 23, 5, 7, 6, -1;
	elseif resource_ID == self.platinum_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 24, 23, 5, 7, 6, -1;
	elseif resource_ID == self.sulfur_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 24, 23, 5, 7, 6, -1;
	-- MOD: item #3 -- 20 (desert-or-tundra flat) swapped for desert-free equivalents.
	elseif resource_ID == self.potato_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 17, 18, 14, 21, 16, 11;
	elseif resource_ID == self.barley_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 18, 12, 11, 16, 17, 38;
	elseif resource_ID == self.pineapple_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 8, 15, 33, 37, -1, 2;
	-- MOD: limestone is IMPROVEMENT_QUARRY (not mine) -- item #3 only, desert lists swapped (35 -> 38 = flat open, no desert).
	elseif resource_ID == self.limestone_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 23, 24, 17, 37, 31, 38;
	elseif resource_ID == self.feathers_ID then
		primary, secondary, tertiary, quaternary, quinary, senary = 2, 3, 13, 19, 16, 11;
	end

	--print("Found indices of", primary, secondary, tertiary, quaternary);

	return primary, secondary, tertiary, quaternary, quinary, senary;		-- MOD.Barathor: New -- added a quinary and senary list
end


function AssignStartingPlots:PlaceSexyBonusAtCivStarts()
	-- This function will place a Bonus resource in the third ring around a Civ's start.
	-- The added Bonus is meant to make the start look more sexy, so to speak.
	-- Third-ring resources will take a long time to bring online, but will assist the site in the late game.
	-- Alternatively, it may assist a different city if another city is settled close enough to the capital and takes control of this tile.
	local iW, iH = Map.GetGridSize();
	local wrapX = Map:IsWrapX();
	local wrapY = Map:IsWrapY();
	local odd = self.firstRingYIsOdd;
	local even = self.firstRingYIsEven;
	local nextX, nextY, plot_adjustments;
	
	local bonus_type_associated_with_region_type = {self.deer_ID, self.banana_ID, 
	self.deer_ID, self.wheat_ID, self.maize_ID, self.sheep_ID, self.wheat_ID, self.cow_ID, self.cow_ID, self.wheat_ID, self.hardwood_ID, self.maize_ID,};
	
	for region_number = 1, self.iNumCivs do
		local x = self.startingPlots[region_number][1];
		local y = self.startingPlots[region_number][2];
		local region_type = self.regionTypes[region_number];
		local use_this_ID = bonus_type_associated_with_region_type[region_type];
		local plot_list, fish_list = {}, {};
		-- For notes on how the hex-iteration works, refer to PlaceResourceImpact()
		local ripple_radius = 2;
		local currentX = x - ripple_radius;
		local currentY = y;
		for direction_index = 1, 6 do
			for plot_to_handle = 1, ripple_radius do
			 	if currentY / 2 > math.floor(currentY / 2) then
					plot_adjustments = odd[direction_index];
				else
					plot_adjustments = even[direction_index];
				end
				nextX = currentX + plot_adjustments[1];
				nextY = currentY + plot_adjustments[2];
				if wrapX == false and (nextX < 0 or nextX >= iW) then
					-- X is out of bounds.
				elseif wrapY == false and (nextY < 0 or nextY >= iH) then
					-- Y is out of bounds.
				else
					local realX = nextX;
					local realY = nextY;
					if wrapX then
						realX = realX % iW;
					end
					if wrapY then
						realY = realY % iH;
					end
					-- We've arrived at the correct x and y for the current plot.
					local plot = Map.GetPlot(realX, realY);
					local featureType = plot:GetFeatureType()
					if plot:GetResourceType(-1) == -1 and featureType ~= FeatureTypes.FEATURE_OASIS then -- No resource or Oasis here, safe to proceed.
						local plotType = plot:GetPlotType()
						local terrainType = plot:GetTerrainType()
						local plotIndex = realY * iW + realX + 1;
						-- Now check this plot for eligibility for the applicable Bonus type for this region.
						if use_this_ID == self.deer_ID then
							if featureType == FeatureTypes.FEATURE_FOREST then
								table.insert(plot_list, plotIndex);
							elseif terrainType == TerrainTypes.TERRAIN_TUNDRA and plotType == PlotTypes.PLOT_LAND then
								table.insert(plot_list, plotIndex);
							end
						elseif use_this_ID == self.hardwood_ID and beta_using_lekmod then
							if featureType == FeatureTypes.FEATURE_FOREST then
								table.insert(plot_list, plotIndex);
							elseif terrainType == TerrainTypes.TERRAIN_TUNDRA and plotType == PlotTypes.PLOT_LAND then
								table.insert(plot_list, plotIndex);
							end
						elseif use_this_ID == self.banana_ID then
							if featureType == FeatureTypes.FEATURE_JUNGLE then
								table.insert(plot_list, plotIndex);
							end
						elseif use_this_ID == self.wheat_ID then
							if plotType == PlotTypes.PLOT_LAND then
								if terrainType == TerrainTypes.TERRAIN_PLAINS and featureType == FeatureTypes.NO_FEATURE then
									table.insert(plot_list, plotIndex);
								elseif featureType == FeatureTypes.FEATURE_FLOOD_PLAINS then
									table.insert(plot_list, plotIndex);
								elseif terrainType == TerrainTypes.TERRAIN_DESERT and plot:IsFreshWater() then
									table.insert(plot_list, plotIndex);
								end
							end
						elseif use_this_ID == self.maize_ID and beta_using_lekmod then
							if plotType == PlotTypes.PLOT_LAND then
								if terrainType == TerrainTypes.TERRAIN_PLAINS and featureType == FeatureTypes.NO_FEATURE then
									table.insert(plot_list, plotIndex);
								end
							end
						elseif use_this_ID == self.sheep_ID then
							if plotType == PlotTypes.PLOT_HILLS and featureType == FeatureTypes.NO_FEATURE then
								if terrainType == TerrainTypes.TERRAIN_PLAINS or terrainType == TerrainTypes.TERRAIN_GRASS or terrainType == TerrainTypes.TERRAIN_TUNDRA then
									table.insert(plot_list, plotIndex);
								end
							end
						elseif use_this_ID == self.cow_ID then
							if plotType == PlotTypes.PLOT_LAND then
								if terrainType == TerrainTypes.TERRAIN_GRASS or terrainType == TerrainTypes.TERRAIN_PLAINS then
									if featureType == FeatureTypes.NO_FEATURE then
										table.insert(plot_list, plotIndex);
									end
								end
							end
						end
						if plotType == PlotTypes.PLOT_OCEAN then
							if not plot:IsLake() then
								if featureType ~= self.feature_atoll and featureType ~= FeatureTypes.FEATURE_ICE then
									if terrainType == TerrainTypes.TERRAIN_COAST then
										table.insert(fish_list, plotIndex);
									end
								end
							end
						end
					end
				end
				currentX, currentY = nextX, nextY;
			end
		end
		local iNumCandidates = table.maxn(plot_list);
		if iNumCandidates > 0 then
			--print("Placing 'sexy Bonus' in third ring of start location in Region#", region_number);
			local shuf_list = GetShuffledCopyOfTable(plot_list)
			if use_this_ID ~= nil then
				local iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, 1, 1, 1, -1, 0, 0, shuf_list);
			end
			if iNumCandidates > 1 and use_this_ID == self.sheep_ID then
				-- Hills region, attempt to give them a second Sexy Sheep.
				--print("Placing a second 'sexy Sheep' in third ring of start location in Hills Region#", region_number);
				iNumLeftToPlace = self:PlaceSpecificNumberOfResources(use_this_ID, 1, 1, 1, -1, 0, 0, shuf_list);
			end
		else
			local iFishCandidates = table.maxn(fish_list);
			if iFishCandidates > 0 then
				--print("Placing 'sexy Fish' in third ring of start location in Region#", region_number);
				local shuf_list = GetShuffledCopyOfTable(fish_list)
				local iNumLeftToPlace = self:PlaceSpecificNumberOfResources(self.fish_ID, 1, 1, 1, -1, 0, 0, shuf_list);
			end
		end
	end
end

function AssignStartingPlots:AddExtraBonusesToHillsRegions()
	-- Hills regions are very low on food, yet not deemed by the fertility measurements to be so.
	-- Spreading some food bonus around in these regions will help bring them up closer to par.
	local iW, iH = Map.GetGridSize();
	local wrapX = Map:IsWrapX();
	local wrapY = Map:IsWrapY();
	-- Identify Hills Regions, if any.
	local hills_regions, iNumHillsRegions = {}, 0;
	for region_number = 1, self.iNumCivs do
		if self.regionTypes[region_number] == 5 then
			iNumHillsRegions = iNumHillsRegions + 1;
			table.insert(hills_regions, region_number);
		end
	end
	if iNumHillsRegions == 0 then -- We're done.
		return
	end
	-- Process Hills Regions
	local shuffled_hills_regions = GetShuffledCopyOfTable(hills_regions)
	for loop, region_number in ipairs(shuffled_hills_regions) do
		local iWestX = self.regionData[region_number][1];
		local iSouthY = self.regionData[region_number][2];
		local iWidth = self.regionData[region_number][3];
		local iHeight = self.regionData[region_number][4];
		local iAreaID = self.regionData[region_number][5];
		--
		local terrainCounts = self.regionTerrainCounts[region_number];
		--local totalPlots = terrainCounts[1];
		local areaPlots = terrainCounts[2];
		--local waterCount = terrainCounts[3];
		local flatlandsCount = terrainCounts[4];
		local hillsCount = terrainCounts[5];
		local peaksCount = terrainCounts[6];
		--local lakeCount = terrainCounts[7];
		--local coastCount = terrainCounts[8];
		--local oceanCount = terrainCounts[9];
		--local iceCount = terrainCounts[10];
		local grassCount = terrainCounts[11];
		local plainsCount = terrainCounts[12];
		--local desertCount = terrainCounts[13];
		--local tundraCount = terrainCounts[14];
		--local snowCount = terrainCounts[15];
		--local forestCount = terrainCounts[16];
		--local jungleCount = terrainCounts[17];
		--local marshCount = terrainCounts[18];
		--local riverCount = terrainCounts[19];
		--local floodplainCount = terrainCounts[20];
		--local oasisCount = terrainCounts[21];
		--local coastalLandCount = terrainCounts[22];
		--local nextToCoastCount = terrainCounts[23];
		--
		-- Check how badly infertile the region is by comparing hills and mountains to flat farmlands.
		local hills_ratio = (hillsCount + peaksCount) / areaPlots;
		local farm_ratio = (grassCount + plainsCount) / areaPlots;
		if self.method == 3 then -- Need to ignore water tiles, which are included in areaPlots with this regional division method.
			hills_ratio = (hillsCount + peaksCount) / (hillsCount + peaksCount + flatlandsCount);
			farm_ratio = (grassCount + plainsCount) / (hillsCount + peaksCount + flatlandsCount);
		end
		-- If the infertility quotient is greater than 1, this will increase how
		-- many Bonus get placed, up to a max of double the normal ratio.
		local infertility_quotient = 1 + math.max(0, hills_ratio - farm_ratio);
		
		--print("Infertility Quotient for Hills Region#", region_number, " is:", infertility_quotient);
		
		--
		-- Generate plot lists for the extra Bonus placements.
		local dry_hills, flat_plains, flat_grass, flat_tundra, jungles, forests = {}, {}, {}, {}, {}, {};
		for region_loop_y = 0, iHeight - 1 do
			for region_loop_x = 0, iWidth - 1 do
				local x = (region_loop_x + iWestX) % iW;
				local y = (region_loop_y + iSouthY) % iH;
				local plot = Map.GetPlot(x, y);
				local plotIndex = y * iW + x + 1;
				local area_of_plot = plot:GetArea();
				local plotType = plot:GetPlotType()
				local terrainType = plot:GetTerrainType()
				local featureType = plot:GetFeatureType()
				if plotType == PlotTypes.PLOT_LAND or plotType == PlotTypes.PLOT_HILLS then
					-- Check plot for region membership. Only process this plot if it is a member.
					if (area_of_plot == iAreaID) or (iAreaID == -1) then
						if plot:GetResourceType(-1) == -1 then
							if featureType == FeatureTypes.FEATURE_JUNGLE then
								table.insert(jungles, plotIndex);
							elseif featureType == FeatureTypes.FEATURE_FOREST then
								table.insert(forests, plotIndex);
							elseif featureType == FeatureTypes.FEATURE_FLOOD_PLAINS then
								table.insert(flat_plains, plotIndex);
							elseif featureType == FeatureTypes.NO_FEATURE then
								if plotType == PlotTypes.PLOT_HILLS then
									if (terrainType == TerrainTypes.TERRAIN_GRASS or terrainType == TerrainTypes.TERRAIN_PLAINS or terrainType == TerrainTypes.TERRAIN_TUNDRA) then
										if plot:IsFreshWater() == false then
											table.insert(dry_hills, plotIndex);
										end
									end
								elseif plotType == PlotTypes.PLOT_LAND then
									if terrainType == TerrainTypes.TERRAIN_PLAINS then
										table.insert(flat_plains, plotIndex);
									elseif terrainType == TerrainTypes.TERRAIN_DESERT and plot:IsFreshWater() then
										table.insert(flat_plains, plotIndex);
									elseif terrainType == TerrainTypes.TERRAIN_GRASS then
										table.insert(flat_grass, plotIndex);
									elseif terrainType == TerrainTypes.TERRAIN_TUNDRA then
										table.insert(flat_tundra, plotIndex);
									end
								end
							end
						end
					end
				end
			end
		end
		
		--[[
		print("-"); print("--- Extra-Bonus Plot Counts for Hills Region#", region_number, "---");
		print("- Jungles:", table.maxn(jungles));
		print("- Forests:", table.maxn(forests));
		print("- Tundra:", table.maxn(flat_tundra));
		print("- Plains:", table.maxn(flat_plains));
		print("- Grass:", table.maxn(flat_grass));
		print("- Dry Hills:", table.maxn(dry_hills));
		]]--
		
		-- Now that the plot lists are ready, place the Bonuses.
		if table.maxn(dry_hills) > 0 then
			local resources_to_place = {
			{self.sheep_ID, 1, 100, 1, 1} };
			self:ProcessResourceList(9 / infertility_quotient, 3, dry_hills, resources_to_place)
		end
		if table.maxn(jungles) > 0 then
			local resources_to_place = {
			{self.banana_ID, 1, 100, 1, 2} };
			self:ProcessResourceList(14 / infertility_quotient, 3, jungles, resources_to_place)
		end
		if table.maxn(flat_tundra) > 0 then
			local resources_to_place = {
			{self.deer_ID, 1, 100, 0, 1} };
			self:ProcessResourceList(14 / infertility_quotient, 3, flat_tundra, resources_to_place)
		end
		if table.maxn(flat_tundra) > 0 and beta_using_lekmod then
			local resources_to_place = {
			{self.hardwood_ID, 1, 100, 0, 1} };
			self:ProcessResourceList(14 / infertility_quotient, 3, flat_tundra, resources_to_place)
		end
		if table.maxn(flat_plains) > 0 then
			local resources_to_place = {
			{self.wheat_ID, 1, 100, 0, 2} };
			self:ProcessResourceList(18 / infertility_quotient, 3, flat_plains, resources_to_place)
		end
		if table.maxn(flat_plains) > 0 and beta_using_lekmod then
			local resources_to_place = {
			{self.maize_ID, 1, 100, 0, 2} };
			self:ProcessResourceList(18 / infertility_quotient, 3, flat_plains, resources_to_place)
		end
		if table.maxn(flat_grass) > 0 then
			local resources_to_place = {
			{self.cow_ID, 1, 100, 1, 2} };
			self:ProcessResourceList(20 / infertility_quotient, 3, flat_grass, resources_to_place)
		end
		if table.maxn(forests) > 0 then
			local resources_to_place = {
			{self.deer_ID, 1, 100, 1, 2} };
			self:ProcessResourceList(24 / infertility_quotient, 3, forests, resources_to_place)
		end
		if table.maxn(forests) > 0 and beta_using_lekmod then
			local resources_to_place = {
			{self.hardwood_ID, 1, 100, 1, 2} };
			self:ProcessResourceList(24 / infertility_quotient, 3, forests, resources_to_place)
		end
		
		--
		--print("-"); print("Added extra Bonus resources to Hills Region#", region_number);
		--
	end
end

