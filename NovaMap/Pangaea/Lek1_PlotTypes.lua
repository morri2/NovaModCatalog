------------------------------------------------------------------------------
------------------------------------------------------------------------------

------------------------------------------------------------------------------
-- START OF FRACTAL PANGAEA CREATION CODE
------------------------------------------------------------------------------
PangaeaFractalWorld = {};

------------------------------------------------------------------------------
function PangaeaFractalWorld.Create(fracXExp, fracYExp)
	local gridWidth, gridHeight = Map.GetGridSize();
	
	local data = {
		InitFractal = FractalWorld.InitFractal,
		ShiftPlotTypes = FractalWorld.ShiftPlotTypes,
		ShiftPlotTypesBy = FractalWorld.ShiftPlotTypesBy,
		DetermineXShift = FractalWorld.DetermineXShift,
		DetermineYShift = FractalWorld.DetermineYShift,
		GenerateCenterRift = FractalWorld.GenerateCenterRift,
		GeneratePlotTypes = PangaeaFractalWorld.GeneratePlotTypes,	-- Custom method
		
		iFlags = Map.GetFractalFlags(),
		
		fracXExp = fracXExp,
		fracYExp = fracYExp,
		
		iNumPlotsX = gridWidth,
		iNumPlotsY = gridHeight,
		plotTypes = table.fill(PlotTypes.PLOT_OCEAN, gridWidth * gridHeight)
	};
		
	return data;
end


function FractalWorld:InitFractal(args)
	if(args == nil) then args = {}; end
	
	print("=============== USING NQ PANGAEA FRACTAL ===============");

	--local continent_grain = args.continent_grain or 2;
	local continent_grain = 1;
	--local rift_grain = args.rift_grain or -1; -- Default no rifts. Set grain to between 1 and 3 to add rifts. - Bob
	local rift_grain = 1;
	--local invert_heights = args.invert_heights or false;
	local invert_heights = false;
	--local polar = args.polar or true;
	local polar = true;
	local ridge_flags = args.ridge_flags or self.iFlags;
	
	local fracFlags = {};
	
	if(invert_heights) then
		fracFlags.FRAC_INVERT_HEIGHTS = true;
	end
	
	if(polar) then
		fracFlags.FRAC_POLAR = true;
	end
	
	if(rift_grain > 0 and rift_grain < 4) then
		self.riftsFrac = Fractal.Create((self.iNumPlotsX), self.iNumPlotsY, rift_grain, {}, self.fracXExp, self.fracYExp);
		self.continentsFrac = Fractal.CreateRifts((self.iNumPlotsX * 1.1), self.iNumPlotsY, continent_grain, fracFlags, self.riftsFrac, self.fracXExp, self.fracYExp);
	else
		self.continentsFrac = Fractal.Create(self.iNumPlotsX, self.iNumPlotsY, continent_grain, fracFlags, self.fracXExp, self.fracYExp);	
	end

	-- Use Brian's tectonics method to weave ridgelines in to the continental fractal.
	-- Without fractal variation, the tectonics come out too regular.
	--
	--[[ "The principle of the RidgeBuilder code is a modified Voronoi diagram. I 
	added some minor randomness and the slope might be a little tricky. It was 
	intended as a 'whole world' modifier to the fractal class. You can modify 
	the number of plates, but that is about it." ]]-- Brian Wade - May 23, 2009
	--
	local WorldSizeTypes = {};
	for row in GameInfo.Worlds() do
		WorldSizeTypes[row.Type] = row.ID;
	end
	local sizekey = Map.GetWorldSize();
	local sizevalues = {
		[WorldSizeTypes.WORLDSIZE_DUEL]     = 4,
		[WorldSizeTypes.WORLDSIZE_TINY]     = 8,
		[WorldSizeTypes.WORLDSIZE_SMALL]    = 8,
		[WorldSizeTypes.WORLDSIZE_STANDARD] = 20,
		[WorldSizeTypes.WORLDSIZE_LARGE]    = 24,
		[WorldSizeTypes.WORLDSIZE_HUGE]		= 32
	}
	--
	local numPlates = sizevalues[sizekey] or 4
	-- Blend a bit of ridge into the fractal.
	-- This will do things like roughen the coastlines and build inland seas. - Brian
	self.continentsFrac:BuildRidges(numPlates, ridge_flags, 1, 4);
end
-------------------------------------------------------------------------------------------
function FractalWorld:ShiftPlotTypes()
	local stripRadius = self.stripRadius;
	local shift_x = 0; 
	local shift_y = 0;

	shift_x = self:DetermineXShift();	
	shift_y = self:DetermineYShift();
	
	print("X Shift: " .. shift_x)
	print("Y Shift: " .. shift_y)

	if Option_tectonic_mounts == 2 then
		ShiftPlotTypesByGeneric(shift_x, shift_y, BETA_TECTONIC_LANDS)
	end

	self:ShiftPlotTypesBy(shift_x, shift_y);
end
-------------------------------------------------------------------------------------------	

-- bug fix
function FractalWorld:ShiftPlotTypesBy(xshift, yshift)
	if(xshift > 0 or yshift > 0) then
		-- local iWH = self.iNumPlotsX * self.iNumPlotsY
		local buf = {};
		-- for i = 1, iWH + 1 do
		-- 	buf[i] = self.plotTypes[i];
		-- end

		for iDestY = 0, self.iNumPlotsY do
			for iDestX = 0, self.iNumPlotsX do
				local i = self.iNumPlotsX * iDestY + iDestX + 1;
				buf[i] = self.plotTypes[i];
			end
		end
		
		for iDestY = 0, self.iNumPlotsY do
			for iDestX = 0, self.iNumPlotsX do
				local iDestI = self.iNumPlotsX * iDestY + iDestX + 1;
				local iSourceX = (iDestX + xshift) % self.iNumPlotsX;
				local iSourceY = (iDestY + yshift) % self.iNumPlotsY;
				local iSourceI = self.iNumPlotsX * iSourceY + iSourceX + 1;
				self.plotTypes[iDestI] = buf[iSourceI]
			end
		end
	end
end

function ShiftPlotTypesByGeneric(xshift, yshift, graph)
	if(xshift > 0 or yshift > 0) then

		local buf = {};
		for iDestY = 0, iH do
			for iDestX = 0, iW do
				local i = iW * iDestY + iDestX + 1;
				buf[i] = graph[i];
			end
		end
		
		for iDestY = 0, iH do
			for iDestX = 0, iW do
				local iDestI = iW * iDestY + iDestX + 1;
				local iSourceX = (iDestX + xshift) % iW;
				local iSourceY = (iDestY + yshift) % iH;
				
				local iSourceI = iW * iSourceY + iSourceX + 1
				graph[iDestI] = buf[iSourceI]
			end
		end
	end
end

function choke_check(i, map)
	local adj_is = adj_is_cache[i]
	local toggle = -1
	local toggles = 0
	for loop2, adj_i in ipairs(adj_is) do
		if map[adj_i] ~= nil then
			local toggle_value = 1
			if map[adj_i] == -1 then
				toggle_value = 0
			end
			if toggle ~= toggle_value then
				toggles = toggles + 1
				toggle = toggle_value
			end
		end
	end
	return (toggles >= 4)
end

function impassable_check(i, map)
	local adj_is = adj_is_cache[i]
	local count = 0
	for loop2, adj_i in ipairs(adj_is) do
		if map[adj_i] ~= nil then
			local toggle_value = 1
			if map[adj_i] == -1 then
				count = count+1
			end
		end
	end
	return (count >= 4)
end

function get_blobs(map)
	local blob_to_region = {}
	local blob_count = {}
	local blob_graph = table.fill(0, iW * iH)
	local blob_number = 1

	--function PlotDFS(x, y, plot_list, comp_list, comp_val)

	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = xy_to_i(x, y, iW, iH);
			if map[i] == nil then
				print("MAP GOT A NIL?? "..i)
			else
				if map[i] > 0 then
					if blob_graph[i] == 0 then
						blob_to_region[blob_number] = map[i]
						local blob_fill = {}
						PlotDFS(i, blob_fill, map, map[i])
						blob_count[blob_number] = tablelength(blob_fill)
						for l = 1, table.maxn(blob_fill) do
							if blob_fill[l] ~= nil then
								blob_graph[l] = blob_number
							end
						end
						blob_number = blob_number+1
					end
				end
			end
		end
	end

	local blobs = {}
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = xy_to_i(x, y, iW, iH);
			if blob_graph[i] > 0 then
				if blobs[blob_graph[i]] == nil then
					blobs[blob_graph[i]] = {}
				end
				blobs[blob_graph[i]][i] = true
			end
		end
	end

	return blob_graph, blobs
end



------ v 44 overides for bug fixes --------

-- fixed bad name
function AdjacentToSaltWater(x, y)
	-- Checks a plot (x, y) to see if it is any type of land adjacent to at least one body of salt water.
	local plot = Map.GetPlot(x, y);
	local plotType = plot:GetPlotType()
	if plotType ~= PlotTypes.PLOT_OCEAN then -- This plot is land, process it.
		-- Check all adjacent plots to see if any of those are salt water.
		local directions = { DirectionTypes.DIRECTION_NORTHEAST,
		                     DirectionTypes.DIRECTION_EAST,
		                     DirectionTypes.DIRECTION_SOUTHEAST,
		                     DirectionTypes.DIRECTION_SOUTHWEST,
		                     DirectionTypes.DIRECTION_WEST,
		                     DirectionTypes.DIRECTION_NORTHWEST };
		-- 
		for loop, current_direction in ipairs(directions) do
			local testPlot = Map.PlotDirection(x, y, current_direction);
			if testPlot ~= nil then
				local plot_type = testPlot:GetPlotType()
				if plot_type == PlotTypes.PLOT_OCEAN then -- Adjacent plot is water! Check if ocean or lake.
					if testPlot:IsLake() == false then -- Adjacent plot is salt water!
						return true
					end
				end
			end
		end
	end
	-- Current plot is itself water, or else no salt water found among adjacent plots.
	return false
end

-- fixed skipping lake

function GenerateNextToCoastalLandDataTables()
	-- Set up data table for IsCoastal
	local plotDataIsCoastal = GenerateCoastalLandDataTable()

	-- Set up data table for IsNextToCoast
	local iW, iH = Map.GetGridSize();
	local plotDataIsNextToCoast = {};
	table.fill(plotDataIsNextToCoast, false, iW * iH);
	-- When generating a plot data table incrementally, process Y first so that plots go row by row.
	-- Keeping plot data table indices consistent with the main plot database could save you enormous grief.
	-- In this case, accessing an existing table by plot index, it doesn't matter.
	for x = 0, iW - 1 do
		for y = 0, iH - 1 do
			local i = iW * y + x + 1;
			local plot = Map.GetPlot(x, y);
			-- v44 fix here
			if plotDataIsCoastal[i] == false and (not plot:IsWater() or (plot:IsWater() and plot:IsFreshWater())) then -- plot is not itself on the coast or in the water.
				-- So we will check all adjacent plots to see if any of those are on the coast.
				local NEPlot = Map.PlotDirection(x, y, DirectionTypes.DIRECTION_NORTHEAST);
				local EPlot = Map.PlotDirection(x, y, DirectionTypes.DIRECTION_EAST);
				local SEPlot = Map.PlotDirection(x, y, DirectionTypes.DIRECTION_SOUTHEAST);
				local SWPlot = Map.PlotDirection(x, y, DirectionTypes.DIRECTION_SOUTHWEST);
				local WPlot = Map.PlotDirection(x, y, DirectionTypes.DIRECTION_WEST);
				local NWPlot = Map.PlotDirection(x, y, DirectionTypes.DIRECTION_NORTHWEST);
				-- 
				-- Check plot to northeast of current plot. This operation accounts for map edge and world wrap.
				if NEPlot ~= nil then
					local adjX = NEPlot:GetX();
					local adjY = NEPlot:GetY();
					local adjI = iW * adjY + adjX + 1;
					if plotDataIsCoastal[adjI] == true then
						-- The current loop plot is not itself on the coast but is next to a plot that is on the coast.
						plotDataIsNextToCoast[i] = true;
					end
				end
				-- Check plot to east of current plot.
				if EPlot ~= nil then
					local adjX = EPlot:GetX();
					local adjY = EPlot:GetY();
					local adjI = iW * adjY + adjX + 1;
					if plotDataIsCoastal[adjI] == true then
						plotDataIsNextToCoast[i] = true;
					end
				end
				-- Check plot to southeast of current plot.
				if SEPlot ~= nil then
					local adjX = SEPlot:GetX();
					local adjY = SEPlot:GetY();
					local adjI = iW * adjY + adjX + 1;
					if plotDataIsCoastal[adjI] == true then
						plotDataIsNextToCoast[i] = true;
					end
				end
				-- Check plot to southwest of current plot.
				if SWPlot ~= nil then
					local adjX = SWPlot:GetX();
					local adjY = SWPlot:GetY();
					local adjI = iW * adjY + adjX + 1;
					if plotDataIsCoastal[adjI] == true then
						plotDataIsNextToCoast[i] = true;
					end
				end
				-- Check plot to west of current plot.
				if WPlot ~= nil then
					local adjX = WPlot:GetX();
					local adjY = WPlot:GetY();
					local adjI = iW * adjY + adjX + 1;
					if plotDataIsCoastal[adjI] == true then
						plotDataIsNextToCoast[i] = true;
					end
				end
				-- Check plot to northwest of current plot.
				if NWPlot ~= nil then
					local adjX = NWPlot:GetX();
					local adjY = NWPlot:GetY();
					local adjI = iW * adjY + adjX + 1;
					if plotDataIsCoastal[adjI] == true then
						plotDataIsNextToCoast[i] = true;
					end
				end
			end
		end
	end
	
	-- returns table, table
	return plotDataIsCoastal, plotDataIsNextToCoast
end


-- designed to work the the tectonic rework
------------------------------------------------------------------------------
function PangaeaFractalWorld:GeneratePlotTypes(args)

	-- local iW, iH = Map.GetGridSize();
	-- region_assignments = table.fill(-1, iW * iH)

	if(args == nil) then args = {}; end

	-- local Option_tectonic_mounts = Map.GetCustomOption(45)
	local allcomplete = false;

	while allcomplete == false do

		local sea_level_low = 64;
		local sea_level_normal = 67;
		local sea_level_high = 70;
		local world_age_old = 3;
		local world_age_normal = 4;
		local world_age_new = 5;
		--
		local extra_mountains = 6;
		local grain_amount = 0;
		local adjust_plates = 1.3;
		local shift_plot_types = true;
		local tectonic_islands = true;
		local hills_ridge_flags = self.iFlags;
		local peaks_ridge_flags = self.iFlags;
		local has_center_rift = true;
		local adjadj = 1.2;
		local xshift = 0;
		local yshift = 0;
		local yshiftamt = 0;
		local xshiftamt = 0;
		local xstart, xend = 0,0;
		local ystart, yend = 0,0;

		-- local Option_true_sea_level = Map.GetCustomOption(53)
		local sea_level = Option_sea_level
		if sea_level == 4 then
			sea_level = 1 + Map.Rand(3, "Random Sea Level - Lua");
		end
		local world_age = Option_world_age
		if world_age == 5 then
			world_age = 1 + Map.Rand(3, "Random World Age - Lua");
		end

		-- Set Sea Level according to user selection.
		local water_percent = sea_level_normal;
		local fjorddistmodif = Option_fjord_dist;		-- Small effect added based on fjord settings
		local fjordlengthmodif = Option_fjord_length;

		local Option_mountain_mod = Option_mountain_mod;
		-- local Option_hill_mod = Map.GetCustomOption(28);
		local hill_prob = 100
		if Option_hill_mod == 2 then
			hill_prob = 95
		elseif Option_hill_mod == 3 then
			hill_prob = 90
		elseif Option_hill_mod == 4 then
			hill_prob = 80
		elseif Option_hill_mod == 5 then
			hill_prob = 70
		elseif Option_hill_mod == 6 then
			hill_prob = 60
		elseif Option_hill_mod == 7 then
			hill_prob = 50
		end

		local fjordmodif = (fjorddistmodif - 1) * (fjordlengthmodif + 1);
		if sea_level == 1 then -- Low Sea Level
			water_percent = sea_level_low
		elseif sea_level == 3 then -- High Sea Level
			water_percent = sea_level_high
		else -- Normal Sea Level
		
		end
		water_percent = water_percent - math.floor(fjordmodif / 10);

		-- increase water to account for peninsulas
		if Option_tectonic_mounts == 2 then
			water_percent = water_percent+4
		end

		water_percent = water_percent + Option_true_sea_level-4
		
		-- Set values for hills and mountains according to World Age chosen by user.
		local adjustment = world_age_normal;
		if world_age == 4 then -- No Moutains
			adjustment = world_age_old;
			adjust_plates = adjust_plates * 0.5;
		elseif world_age == 3 then -- 5 Billion Years
			adjustment = world_age_old;
			adjust_plates = adjust_plates * 0.5;
		elseif world_age == 1 then -- 3 Billion Years
			adjustment = world_age_new;
			adjust_plates = adjust_plates * 1;
		else -- 4 Billion Years
		end
		-- Apply adjustment to hills and peaks settings.
		local hillsBottom1 = 26 - (adjustment * adjadj);
		local hillsTop1 = 26 + (adjustment * adjadj);
		local hillsBottom2 = 72 - (adjustment * adjadj);
		local hillsTop2 = 72 + (adjustment * adjadj);
		local hillsClumps = 1 + (adjustment * adjadj);
		local hillsNearMountains = 91 - (adjustment * 2) - extra_mountains;
		local mountains = 95 - adjustment - extra_mountains;
	
		if world_age == 4 then
			mountains = 300 - adjustment - extra_mountains;
		end

		-- Hills and Mountains handled differently according to map size - Bob
		local WorldSizeTypes = {};
		for row in GameInfo.Worlds() do
			WorldSizeTypes[row.Type] = row.ID;
		end
		local sizekey = Map.GetWorldSize();
		-- Fractal Grains
		local sizevalues = {
			[WorldSizeTypes.WORLDSIZE_DUEL]     = 3,
			[WorldSizeTypes.WORLDSIZE_TINY]     = 3,
			[WorldSizeTypes.WORLDSIZE_SMALL]    = 3,
			[WorldSizeTypes.WORLDSIZE_STANDARD] = 3,
			[WorldSizeTypes.WORLDSIZE_LARGE]    = 3,
			[WorldSizeTypes.WORLDSIZE_HUGE]		= 3
		};
		local grain = sizevalues[sizekey] or 3;
		-- Tectonics Plate Counts
		local platevalues = {
			[WorldSizeTypes.WORLDSIZE_DUEL]		= 100,
			[WorldSizeTypes.WORLDSIZE_TINY]     = 100,
			[WorldSizeTypes.WORLDSIZE_SMALL]    = 100,
			[WorldSizeTypes.WORLDSIZE_STANDARD] = 100,
			[WorldSizeTypes.WORLDSIZE_LARGE]    = 100,
			[WorldSizeTypes.WORLDSIZE_HUGE]     = 100
		};
		local numPlates = platevalues[sizekey] or 5;
		-- Add in any plate count modifications passed in from the map script. - Bob
		numPlates = numPlates * adjust_plates;

		-- Generate continental fractal layer and examine the largest landmass. Reject
		-- the result until the largest landmass occupies 90% or more of the total land.
		local bMapOK = false;
		while bMapOK == false do
			local done = false;
			local iAttempts = 0;
			local iWaterThreshold, biggest_area, iNumTotalLandTiles, iNumBiggestAreaTiles, iBiggestID;
			while done == false do
				local grain_dice = Map.Rand(7, "Continental Grain roll - LUA Pangaea");
				if grain_dice < 4 then
					grain_dice = 1;
				else
					grain_dice = 2;
				end
				local rift_dice = Map.Rand(3, "Rift Grain roll - LUA Pangaea");
				if rift_dice < 1 then
					rift_dice = -1;
				end

				rift_dice = -1;
				grain_dice = 7;
				-- grain_dice = 7;

				self.continentsFrac = nil;
				self:InitFractal{continent_grain = grain_dice, rift_grain = rift_dice};
				iWaterThreshold = self.continentsFrac:GetHeight(water_percent);
		
				iNumTotalLandTiles = 0;
				for x = 0, self.iNumPlotsX - 1 do
					for y = 0, self.iNumPlotsY - 1 do
						local i = y * self.iNumPlotsX + x + 1;
						local val = self.continentsFrac:GetHeight(x, y);
						if(val <= iWaterThreshold) then
							self.plotTypes[i] = PlotTypes.PLOT_OCEAN;
						else
							self.plotTypes[i] = PlotTypes.PLOT_LAND;
							iNumTotalLandTiles = iNumTotalLandTiles + 1;
						end
					end
				end

				SetPlotTypes(self.plotTypes);
				Map.RecalculateAreas();
		
				biggest_area = Map.FindBiggestArea(false);
				iNumBiggestAreaTiles = biggest_area:GetNumTiles();
				-- Now test the biggest landmass to see if it is large enough.
				if iNumBiggestAreaTiles >= iNumTotalLandTiles * 1 then
					done = true;
					iBiggestID = biggest_area:GetID();
				end
				iAttempts = iAttempts + 1;

				--[[--Printout for debug use only
				print("-"); print("--- Pangaea landmass generation, Attempt#", iAttempts, "---");
				print("- This attempt successful: ", done);
				print("- Total Land Plots in world:", iNumTotalLandTiles);
				print("- Land Plots belonging to biggest landmass:", iNumBiggestAreaTiles);
				print("- Percentage of land belonging to Pangaea: ", 100 * iNumBiggestAreaTiles / iNumTotalLandTiles);
				print("- Continent Grain for this attempt: ", grain_dice);
				print("- Rift Grain for this attempt: ", rift_dice);
				print("- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -");
				print(".");--]]
		
			end

			-- Generate fractals to govern hills and mountains
			self.hillsFrac = Fractal.Create(self.iNumPlotsX, self.iNumPlotsY, grain, self.iFlags, self.fracXExp, self.fracYExp);
			self.mountainsFrac = Fractal.Create(self.iNumPlotsX, self.iNumPlotsY, grain, self.iFlags, self.fracXExp, self.fracYExp);
			self.hillsFrac:BuildRidges(numPlates, hills_ridge_flags, 1, 2);
			self.mountainsFrac:BuildRidges((numPlates * 2) / 3, peaks_ridge_flags, 6, 1);
			-- if Option_mountain_mod ~= 1 then
			-- 	self.mountainsFrac:BuildRidges((numPlates * 2) / 3, peaks_ridge_flags, 4, 4);
			-- else
			-- 	self.mountainsFrac:BuildRidges((numPlates * 2) / 3, peaks_ridge_flags, 6, 1);
			-- end
			-- 
			-- Get height values
			local iHillsBottom1 = self.hillsFrac:GetHeight(hillsBottom1);
			local iHillsTop1 = self.hillsFrac:GetHeight(hillsTop1);
			local iHillsBottom2 = self.hillsFrac:GetHeight(hillsBottom2);
			local iHillsTop2 = self.hillsFrac:GetHeight(hillsTop2);
			local iHillsClumps = self.mountainsFrac:GetHeight(hillsClumps);
			local iHillsNearMountains = 0;
			local iMountainThreshold = 0;

			-- 0, 2, 5, 8, 10, 20, 30, 40, 50
			if Option_mountain_mod == 1 then
				iHillsNearMountains = self.mountainsFrac:GetHeight(hillsNearMountains);
				iMountainThreshold = self.mountainsFrac:GetHeight(mountains);
			elseif Option_mountain_mod == 2 then
				iHillsNearMountains = self.mountainsFrac:GetHeight(math.floor((100+hillsNearMountains*19)/20));
				iMountainThreshold = self.mountainsFrac:GetHeight(math.floor((100+mountains*19)/20));
			elseif Option_mountain_mod == 3 then
				iHillsNearMountains = self.mountainsFrac:GetHeight(math.floor((100+hillsNearMountains*9)/10));
				iMountainThreshold = self.mountainsFrac:GetHeight(math.floor((100+mountains*9)/10));
			elseif Option_mountain_mod == 4 then
				iHillsNearMountains = self.mountainsFrac:GetHeight(math.floor((300+hillsNearMountains*17)/20));
				iMountainThreshold = self.mountainsFrac:GetHeight(math.floor((300+mountains*17)/20));
			elseif Option_mountain_mod == 5 then
				iHillsNearMountains = self.mountainsFrac:GetHeight(math.floor((200+hillsNearMountains*8)/10));
				iMountainThreshold = self.mountainsFrac:GetHeight(math.floor((200+mountains*8)/10));
			elseif Option_mountain_mod == 6 then
				iHillsNearMountains = self.mountainsFrac:GetHeight(math.floor((300+hillsNearMountains*7)/10));
				iMountainThreshold = self.mountainsFrac:GetHeight(math.floor((300+mountains*7)/10));
			-- elseif Option_mountain_mod == 6 then
			-- 	iHillsNearMountains = self.mountainsFrac:GetHeight(math.floor((400+hillsNearMountains*6)/10));
			-- 	iMountainThreshold = self.mountainsFrac:GetHeight(math.floor((400+mountains*6)/10));
			-- elseif Option_mountain_mod == 7 then
			-- 	iHillsNearMountains = self.mountainsFrac:GetHeight(math.floor((500+hillsNearMountains*5)/10));
			-- 	iMountainThreshold = self.mountainsFrac:GetHeight(math.floor((500+mountains*5)/10));
			end
			local iPassThreshold = self.hillsFrac:GetHeight(hillsNearMountains);
			-- Get height values for tectonic islands
			
			local iMountain100 = self.mountainsFrac:GetHeight(100);
			local iMountain99 = self.mountainsFrac:GetHeight(99);
			local iMountain97 = self.mountainsFrac:GetHeight(97);
			local iMountain95 = self.mountainsFrac:GetHeight(95);

			local iShallow = self.mountainsFrac:GetHeight(93);

			local lower_thresh_offset = Option_island_depth_start-1
			local upper_thresh_offset = 2*(Option_island_depth_end-1)+10
			local shallow_thresh_offset = Option_island_shallow_offset-1

			local iWaterThresholdIslands1 = self.continentsFrac:GetHeight(water_percent-lower_thresh_offset);
			local iWaterThresholdIslands2 = self.continentsFrac:GetHeight(water_percent-upper_thresh_offset);
			local iWaterShallow = self.continentsFrac:GetHeight(water_percent-upper_thresh_offset-shallow_thresh_offset);

			local i_lower_seed = 0

			local baseline_island_rate = (Option_island_baseline_rate-1)*20.0/100.0  --
			local island_seed_canidates = (Option_island_condensation_rate-1)*10.0/100.0
			local island_grow_canidates = 1.0/island_seed_canidates

			if Option_tectonic_mounts == 2 then
				iMountain100 = self.mountainsFrac:GetHeight(100-math.floor((100-94)*island_grow_canidates*baseline_island_rate));
				iMountain99 = self.mountainsFrac:GetHeight(100-math.floor((100-85)*island_grow_canidates*baseline_island_rate));
				-- iMountain97 = self.mountainsFrac:GetHeight(82);
				iMountain95 = self.mountainsFrac:GetHeight(100-math.floor((100-68)*island_grow_canidates*baseline_island_rate));
				iShallow = self.mountainsFrac:GetHeight(100-math.floor((100-54)*island_grow_canidates*baseline_island_rate));
				i_lower_seed = self.mountainsFrac:GetHeight(100-math.floor((100-54)*island_seed_canidates*baseline_island_rate))
			end







			-- dump_map(self.mountainsFrac)

			-- dump_map(self.mountainsFrac, iHillsNearMountains, iMountainThreshold)

			-- Because we haven't yet shifted the plot types, we will not be able to take advantage 
			-- of having water and flatland plots already set. We still have to generate all data
			-- for hills and mountains, too, then shift everything, then set plots one more time.


			--create a global that tracks tectonic land

			print("DIMENSIONS")
			print("X: "..iW)
			print("Y: "..iH)

			local BETA_TECTONIC_LANDS_TEMP = table.fill(-1, iW * iH)
			if Option_tectonic_mounts == 2 then
				BETA_TECTONIC_LANDS = table.fill(-1, iW * iH)
			end

			if Option_tectonic_mounts == 2 then
				for x = 0, self.iNumPlotsX - 1 do
					for y = 0, self.iNumPlotsY - 1 do
			
						local i = y * self.iNumPlotsX + x + 1;
						local val = self.continentsFrac:GetHeight(x, y);
						local mountainVal = self.mountainsFrac:GetHeight(x, y);

						if (mountainVal >= i_lower_seed) and (val >= iWaterThresholdIslands2) and (val >= iWaterThresholdIslands1) == false then
							BETA_TECTONIC_LANDS_TEMP[i] = 1
						end

					end
				end
			end

			for x = 0, self.iNumPlotsX - 1 do
				for y = 0, self.iNumPlotsY - 1 do
		
					local i = y * self.iNumPlotsX + x + 1;
					local val = self.continentsFrac:GetHeight(x, y);
					local mountainVal = self.mountainsFrac:GetHeight(x, y);
					local hillVal = self.hillsFrac:GetHeight(x, y);

					local is_tectonic_canidate = false
					if Option_tectonic_mounts == 2 then
						if BETA_TECTONIC_LANDS_TEMP[i] == 1 then
							is_tectonic_canidate = true
						end
						local adj_is = adj_is_cache[i]
						for loop2, adj_i in ipairs(adj_is) do
							if BETA_TECTONIC_LANDS_TEMP[adj_i] == 1 then
								is_tectonic_canidate = true
							end
						end
					end
	
					if(val <= iWaterThreshold) then
						self.plotTypes[i] = PlotTypes.PLOT_OCEAN;
				
						if tectonic_islands then -- Build islands in oceans along tectonic ridge lines - Brian
							if Option_tectonic_mounts == 1 then
								if (mountainVal == iMountain100) then -- Isolated peak in the ocean
									self.plotTypes[i] = PlotTypes.PLOT_MOUNTAIN;
								elseif (mountainVal == iMountain99) then
									self.plotTypes[i] = PlotTypes.PLOT_HILLS;
								elseif (mountainVal == iMountain97) or (mountainVal == iMountain95) then
									self.plotTypes[i] = PlotTypes.PLOT_LAND;
								end
							else
								if (mountainVal >= iMountain100) and (val >= iWaterThresholdIslands2) and (val >= iWaterThresholdIslands1) == false and is_tectonic_canidate then -- Isolated peak in the ocean
									self.plotTypes[i] = PlotTypes.PLOT_MOUNTAIN;
									BETA_TECTONIC_LANDS[i] = 1
								elseif (mountainVal >= iMountain99) and (val >= iWaterThresholdIslands2) and (val >= iWaterThresholdIslands1) == false and is_tectonic_canidate then
									self.plotTypes[i] = PlotTypes.PLOT_HILLS;
									BETA_TECTONIC_LANDS[i] = 1
								elseif (mountainVal >= iMountain95) and (val >= iWaterThresholdIslands2) and (val >= iWaterThresholdIslands1) == false and is_tectonic_canidate then
									self.plotTypes[i] = PlotTypes.PLOT_LAND;
									BETA_TECTONIC_LANDS[i] = 1
								elseif (mountainVal >= iShallow) and (val >= iWaterShallow) and (val >= iWaterThreshold) == false and is_tectonic_canidate then
									local iIsShallows = Map.Rand(100, "Shallows Chance")
									if iIsShallows > 85 then
										BETA_TECTONIC_LANDS[i] = 3
									end
								end
							end
						end
					
					else
						if Option_tectonic_mounts == 2 then
							BETA_TECTONIC_LANDS[i] = 0
						end
						if (mountainVal >= iMountainThreshold) then
							if (hillVal >= iPassThreshold) then -- Mountain Pass though the ridgeline - Brian
								self.plotTypes[i] = PlotTypes.PLOT_HILLS;
							else -- Mountain
								-- set some randomness to mountains next to each other
								local iIsMount = Map.Rand(100, "Mountain Spawn Chance");
								--print("-"); print("Mountain Spawn Chance: ", iIsMount);
								local iIsMountAdj = 48 - adjustment;
								if iIsMount >= iIsMountAdj then
									self.plotTypes[i] = PlotTypes.PLOT_MOUNTAIN;
								else
									-- set some randomness to hills or flat land next to the mountain
									local iIsHill = Map.Rand(100, "Hill Spawn Chance");
									--print("-"); print("Mountain Spawn Chance: ", iIsMount);
									local iIsHillAdj = 30 - adjustment;
									if iIsHill >= iIsHillAdj then
										self.plotTypes[i] = PlotTypes.PLOT_HILLS;
									else
										self.plotTypes[i] = PlotTypes.PLOT_LAND;
									end
								end
							end
						elseif (mountainVal >= iHillsNearMountains) then
							self.plotTypes[i] = PlotTypes.PLOT_HILLS; -- Foot hills - Bob
						else
							local iHillChance = Map.Rand(100, "Beta Hill Roll")
							if (((hillVal >= iHillsBottom1 and hillVal <= iHillsTop1) or (hillVal >= iHillsBottom2 and hillVal <= iHillsTop2))) and (iHillChance < hill_prob) then
								self.plotTypes[i] = PlotTypes.PLOT_HILLS;
							else
								self.plotTypes[i] = PlotTypes.PLOT_LAND;
							end
						end
					end
				end
			end


			self:ShiftPlotTypes();

			-- dump_map(self.plotTypes)
			-- dump_map(BETA_TECTONIC_LANDS)

			if Option_tectonic_mounts == 2 then
			
				local blob_graph, blobs = get_blobs(BETA_TECTONIC_LANDS)

				local blob_islands = {}
				-- local blob_connectors = {}

				

				for loop, blob in ipairs(blobs) do

					blob_islands[loop] = true
					local blob_connectors = {}
					local blob_depths = {}
					local blob_size = tablelength(blob)
					for i, dumby in pairs(blob) do

						--- new pass to restore hills to small islands
						if self.plotTypes[i] == PlotTypes.PLOT_LAND then
							local hill_restore = Map.Rand(blob_size*3+9, "Hill Restore")
							if hill_restore < 3 then
								self.plotTypes[i] = PlotTypes.PLOT_HILLS
							end
						end

						adj_is = adj_is_cache[i]
						for loop2, adj_i in ipairs(adj_is) do
							if BETA_TECTONIC_LANDS[adj_i] == 0 then
								blob_islands[loop] = false
								blob_connectors[i] = true
								-- BETA_TECTONIC_LANDS[i] = 2
								-- if choke_check(i, BETA_TECTONIC_LANDS) then
								-- 	BETA_TECTONIC_LANDS[i] = 3
								-- end
							end
						end
					end

					if blob_islands[loop] == false then
						local blob_depths = {}
						PlotBFS(blob_connectors, blob_depths, BETA_TECTONIC_LANDS, 1, 1)
						local total_plots = tablelength(blob_depths)
						local max_depth = 0
						local depth_plots = {}
						for i, depth in pairs(blob_depths) do
							if depth_plots[depth] == nil then
								depth_plots[depth] = {}
								if depth > max_depth then
									max_depth = depth
								end
							end
							depth_plots[depth][i] = true
						end

						local sever_plots = {}
						local severed = false
						local remaining_plots = total_plots
						for depth = 1, max_depth do
							remaining_plots = remaining_plots - tablelength(depth_plots[depth])
							if remaining_plots >= 5 and (severed == false) then
								local sever_depth = true
								for i, dumby in pairs(depth_plots[depth]) do
									if choke_check(i, BETA_TECTONIC_LANDS) == false then
										sever_depth = false
									end
								end

								if sever_depth then
									severed = true
									sever_plots = depth_plots[depth]
								end
							end
						end

						for i, dumby in pairs(sever_plots) do
							BETA_TECTONIC_LANDS[i] = 2
						end
					end
				end
			end

			local max_blob_size = 2*Option_island_max_size+6

			if Option_tectonic_mounts == 2 then
			
				local blob_graph, blobs = get_blobs(BETA_TECTONIC_LANDS)

				local blob_islands = {}
				-- local blob_connectors = {}


				for loop, blob in ipairs(blobs) do
					local blob_size = tablelength(blob)
					if blob_size > max_blob_size then
						for i, dumby in pairs(blob) do
							self.plotTypes[i] = PlotTypes.PLOT_OCEAN
							BETA_TECTONIC_LANDS[i] = -1
						end
					end
				end
			end

			-- dump_map(BETA_TECTONIC_LANDS)

			-- for i, vals in pairs(BETA_TECTONIC_LANDS) do
			-- 	self.plotTypes[i] = PlotTypes.PLOT_OCEAN
			-- 	local adj_is = adj_is_cache[i]
			-- 	if adj_is_cache[i] == nil then
			-- 		print("NIL i??? " .. i)
			-- 	else
			-- 		for loop, adj_i in ipairs(adj_is) do
			-- 			if self.plotTypes[adj_i] == PlotTypes.PLOT_MOUNTAIN then
			-- 				self.plotTypes[adj_i] = PlotTypes.PLOT_HILLS
			-- 			end
			-- 		end
			-- 	end
			-- end
			-- dump_map(blob_graph)

			-- SetPlotTypes(self.plotTypes);
			-- Map.RecalculateAreas();


			-- dump_map()
	
			--#####################
		    --Option_tectonic_mounts == 2 
			if false then
				bMapOK = true
			else

				
				--check landmass
				-- local iW, iH = Map.GetGridSize();
				local bfland = false;
				local startcol = 0;
				local cont = 0;
				local bprev = false;
				local biggest = 0;
				local mainstart = 0;
				local mainend = 0;
				local cencol = 0;
				local colshift = 0;
				local landincol = 0;
				local chkstart = 0;
				local chkend = 0;
				local chokepoint = 16;
				if Option_tectonic_mounts == 2 then
					chokepoint = 16;
				end
				local bXChkFail = false;
				local bYChkFail = false;
				local bLastLand = false;
				local contlandincol = 0;
				local xcen = 0;
				local ycen = 0;

				--check y choke points
				print("-----------------------------------");
				print("Checking Y Chokes");
				print("-----------------------------------");

				local valid_xs_from = 1
				local valid_xs_to = iW

				if Option_tectonic_mounts == 2 then
					valid_xs_from = math.ceil(iW * 1 / 4)
					valid_xs_to = math.ceil(iW * 3 / 4)
				end

				for x = valid_xs_from, valid_xs_to do
					bfland = false;
					landincol = 0;
			
					for y = 2, iH-2  do
						local i = iW * y + x + 1;
						--print("Plot Location = ", i);
						local tec_check = true
						if Option_tectonic_mounts == 2 then
							if BETA_TECTONIC_LANDS[i] > 0 then
								tec_check = false
							end
						end

						if self.plotTypes[i] ~= PlotTypes.PLOT_OCEAN and tec_check then
							landincol = landincol + 1;
							bfland = true;
						end
					end
			
					if bfland == false then
						--print("No Land Found in Col: ", x);
						bprev = false;
						if cont > biggest then
							biggest = cont;
							mainstart = startcol;
							mainend = x-1;
						end
						cont = 0;
						startcol = 0;
					else
						--print("Land Found In Col: ", x, "Qty: ", landincol);
						if startcol == 0 then
							startcol = x;
						end
						bprev = true;
						cont = cont + 1;	
					end
				end
			
				xstart = mainstart;
				xend = mainend;

				chkstart = mainstart + 8;
				chkend = mainend -  8;

				local landincol_prev1 = chokepoint;
				local landincol_prev2 = chokepoint;

				for x = math.max(0, chkstart), math.min(chkend, iW-1) do
					landincol = 0;
					contlandincol = 0;
					for y = 2, iH-2  do
						local i = iW * y + x + 1;
						--print("Plot Location = ", i);
						local tec_check = true
						if Option_tectonic_mounts == 2 then
							if BETA_TECTONIC_LANDS[i] > 0 then
								tec_check = false
							end
						end

						if self.plotTypes[i] ~= PlotTypes.PLOT_OCEAN and tec_check then
						
							if bLastLand == true then
								landincol = landincol + 1;
								bLastLand = true;
							else
								landincol = 1;
								bLastLand = true;
							end
						else
							if contlandincol < landincol then
								contlandincol = landincol;
							end
							bLastLand = false;
							landincol = 0;
						end
					end

					--print("Checking Col:", x, "Continuous Land In Col: ", contlandincol);

					if landincol_prev1 + landincol_prev2 + contlandincol < 3 * chokepoint then
						--print("Choke Point in Col: ", x);
						bXChkFail = true;
					end
					landincol_prev2 = contlandincol;
					landincol_prev1 = landincol_prev2;
				end



				--check x choke points
				print("-----------------------------------");
				print("Checking X Chokes");
				print("-----------------------------------");
				startcol = 0;
				cont = 0;
				biggest = 0;

				local valid_ys_from = 1
				local valid_ys_to = iH-2

				if Option_tectonic_mounts == 2 then
					valid_ys_from = math.ceil((iH-2) * 1 / 3)
					valid_ys_to = math.ceil((iH-2) * 2 / 3)
				end
				
				for y = valid_ys_from, valid_ys_to do
					bfland = false;
					landincol = 0;
			
					for x = 1, iW-2  do
						local i = xy_to_i(x, y, iW, iH);
						--print("Plot Location = ", i);
						local tec_check = true
						if Option_tectonic_mounts == 2 then
							if BETA_TECTONIC_LANDS[i] > 0 then
								tec_check = false
							end
						end

						if self.plotTypes[i] ~= PlotTypes.PLOT_OCEAN and tec_check then
							landincol = landincol + 1;
							bfland = true;
						end
					end
			
					if bfland == false then
						--print("No Land Found in Row: ", y);
						bprev = false;
						if cont > biggest then
							biggest = cont;
							mainstart = startcol;
							mainend = y-1;
						end
						cont = 0;
						startcol = 0;
					else
						--print("Land Found In Row: ", y, "Qty: ", landincol);
						if startcol == 0 then
							startcol = y;
						end
						bprev = true;
						cont = cont + 1;	
					end
				end
		
				ystart = mainstart;
				yend = mainend;

				chkstart = mainstart + 5;
				chkend = mainend -  5;
				--print("-----");
				--print("Mainland Start Row: ", chkstart);
				--print("Mainland End Row: ", chkend);
				--print("-----");
				for y = math.max(0, chkstart), math.min(iH-1, chkend) do
					landincol = 0;
					contlandincol = 0;
					for x = 1, iW-2  do
						local i = xy_to_i(x, y, iW, iH);
						--print("Plot Location = ", i);
						local tec_check = true
						if Option_tectonic_mounts == 2 then
							if BETA_TECTONIC_LANDS[i] > 0 then
								tec_check = false
							end
						end

						if self.plotTypes[i] ~= PlotTypes.PLOT_OCEAN and tec_check then
							if bLastLand == true then
								landincol = landincol + 1;
								bLastLand = true;
							else
								landincol = 1;
								bLastLand = true;
							end
						else
							if contlandincol < landincol then
								contlandincol = landincol;
							end
							bLastLand = false;
							landincol = 0;
						end
					end

					--print("Checking Col:", y, "Continuous Land In Col: ", contlandincol);

					if contlandincol < chokepoint then
						--print("Choke Point in Row: ", y);
						bYChkFail = true;
					end
				end



				if bXChkFail == true then
					print("X Check: False");
				else
					print("X Check: True");
				end

				if bYChkFail == true then
					print("Y Check: False");
				else
					print("Y Check: True");
				end

				if (bXChkFail == true or bYChkFail == true) then
					print("##############################################");
					print("Map No Good");
					print("##############################################");
					bMapOK = false;
				else
					print("##############################################");
					print("Map Passes");
					print("##############################################");
					bMapOK = true;
				
					cencol = xstart + ((xend - xstart) / 2);
					colshift = (iW/2)-cencol;
					print("Pangaea X Starts At Col: ", xstart, " And Edns At Col: ", xend);
					print("Center X of Lanmass is at Col: ", cencol, "Shift Need: ", colshift);
					xshiftamt = math.ceil(colshift);
					print("Actual Integer Shift Applied: ", xshiftamt);
					if xshiftamt > 0 then
						xshift = 1;
					elseif xshiftamt < 0 then
						xshift = 2;
					else
						xshift = 0;
					end

					print("##############################################");
					cencol = ystart + ((yend - ystart) / 2);
					colshift = (iH/2)-cencol;
					print("Pangaea Y Starts At Col: ", ystart, " And Edns At Col: ", yend);
					print("Center Y of Lanmass is at Col: ", cencol, "Shift Need: ", colshift);
					yshiftamt = math.ceil(colshift);
					print("Actual Integer Shift Applied: ", yshiftamt);
					print("##############################################");
					if yshiftamt > 0 then
						yshift = 1;
					elseif yshiftamt < 0 then
						yshift = 2;
					else
						yshift = 0;
					end
				end

			
			end

		end

		-- dump_map(self.plotTypes)
		--####################################################
		--clear area around pangaea
		if Option_tectonic_mounts == 1 then
			-- local iW, iH = Map.GetGridSize();
			for x = 0, xstart - 1 do --clear west side of map
				for y = 0, iH  do
					destPlotIndex = iW * y + x + 1;
					self.plotTypes[destPlotIndex] = PlotTypes.PLOT_OCEAN;
				end
			end


			for x = xend + 1, iW  do --clear east side of map
				for y = 0, iH  do
					destPlotIndex = iW * y + x + 1;
					self.plotTypes[destPlotIndex] = PlotTypes.PLOT_OCEAN;
				end
			end

			for y = 0, ystart - 1 do --clear south side of map
				for x = 0, iW  do
					destPlotIndex = iW * y + x + 1;
					self.plotTypes[destPlotIndex] = PlotTypes.PLOT_OCEAN;
				end
			end
		
			for y = yend + 1, iH  do --clear north side of map
				for x = 0, iW  do
					destPlotIndex = iW * y + x + 1;
					self.plotTypes[destPlotIndex] = PlotTypes.PLOT_OCEAN;
				end
			end

			--map generated now shift to center
			-- x shift first
			if xshift == 1 then --shift east
				print("-----------------------------------");
				print("Shifting East........");
				print("-----------------------------------");

				for x = iW, 0, -1 do
					for y = iH, 0, -1 do
						local destPlotIndex = iW * y + x + 1;
						local sourcePlotIndex = destPlotIndex - math.abs(xshiftamt);
						--print("Moving Plot: ", sourcePlotIndex, "To Location: ",destPlotIndex );
						self.plotTypes[destPlotIndex] = self.plotTypes[sourcePlotIndex]
					end	
				end
			elseif xshift == 2 then --shift west
				print("-----------------------------------");
				print("Shifting West........");
				print("-----------------------------------");

				for x = 0, iW do
					for y = 0, iH do
						local destPlotIndex = iW * y + x + 1;
						local sourcePlotIndex = destPlotIndex + math.abs(xshiftamt);
						--print("Moving Plot: ", sourcePlotIndex, "To Location: ",destPlotIndex );
						self.plotTypes[destPlotIndex] = self.plotTypes[sourcePlotIndex]
					end	
				end

			else
				--no shift
			end

			-- now shift y
			if yshift == 1 then --shift north
				print("-----------------------------------");
				print("Shifting North........");
				print("-----------------------------------");

				for y = iH, 0, -1 do
					for x = iW, 0, -1 do
						local destPlotIndex = iW * y + x + 1;
						local sourcePlotIndex = destPlotIndex - iW * (math.abs(yshiftamt));
						--print("Moving Plot: ", sourcePlotIndex, "To Location: ",destPlotIndex );
						self.plotTypes[destPlotIndex] = self.plotTypes[sourcePlotIndex]
					end	
				end
			
				local i = math.abs(yshiftamt);
				for y = 0, i do
					for x = 0, iW do
						destPlotIndex = iW * y + x + 1;
						self.plotTypes[destPlotIndex] = PlotTypes.PLOT_OCEAN;
					end
				end

			elseif yshift == 2 then --shift south
				print("-----------------------------------");
				print("Shifting South........");
				print("-----------------------------------");

				for y = 0, iH do
					for x = 0, iW do
						local destPlotIndex = iW * y + x + 1;
						local sourcePlotIndex = destPlotIndex + iW * (math.abs(yshiftamt));
						--print("Moving Plot: ", sourcePlotIndex, "To Location: ",destPlotIndex );
						self.plotTypes[destPlotIndex] = self.plotTypes[sourcePlotIndex]
					end	
				end
			
				local i = math.abs(yshiftamt);
				for y = iH-i, iH do
					for x = 0, iW do
						destPlotIndex = iW * y + x + 1;
						self.plotTypes[destPlotIndex] = PlotTypes.PLOT_OCEAN;
					end
				end

			else
				--no shift
			end
		else
			-- local iW, iH = Map.GetGridSize();
			for y = 0, iH-1  do
				local i_left = iW * y + 1 + 1;
				local i_right = iW * y + (iW-1)+1;
				self.plotTypes[i_left] = PlotTypes.PLOT_OCEAN;
				self.plotTypes[i_right] = PlotTypes.PLOT_OCEAN;
			end
			for x = 0, iW-1  do
				local i_top = iW * (iH-1) + x + 1;
				local i_bottom = iW * (1) + x + 1;
				self.plotTypes[i_top] = PlotTypes.PLOT_OCEAN;
				self.plotTypes[i_bottom] = PlotTypes.PLOT_OCEAN;
			end
		end

		-- dump_map(self.plotTypes)

		

		--Fjordgenerator by t0m:
		fjord_distance_setting = Option_fjord_dist;
		if fjord_distance_setting ~= 1 then
			if fjord_distance_setting == 2 then
				fjord_d = 20;
			elseif fjord_distance_setting == 3 then
				fjord_d = 15;
			elseif fjord_distance_setting == 4 then
				fjord_d = 12;
			elseif fjord_distance_setting == 5 then
				fjord_d = 10;
			elseif fjord_distance_setting == 6 then
				fjord_d = 8;
			else
				fjord_d = 6;
			end
		
			fjord_length_setting = Option_fjord_length;
			if fjord_length_setting == 1 then
				fjord_l = 2;
			elseif fjord_length_setting == 2 then
				fjord_l = 3;
			elseif fjord_length_setting == 3 then
				fjord_l = 4;
			elseif fjord_length_setting == 4 then
				fjord_l = 5;
			else
				fjord_l = 6;
			end

			
			y = 9;
			k = 0;
			while (k == 0) -- Starts from bottom left going up. Fjordmaking towards right
			do
				x = 6;
				i = 0;
				while (i == 0)
				do
					local PlotIndex = iW * y + x + 1;
					if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN then
						if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN and Option_tectonic_mounts == 2 and Option_fill_fjords == 2 then
							BETA_TECTONIC_LANDS[PlotIndex] = 3
						end
						self.plotTypes[PlotIndex] = PlotTypes.PLOT_OCEAN;
						j = 1;
						while (j < fjord_l - 1 + Map.Rand(3, ""))
						do
							local rdm = Map.Rand(4, "")
							if (y % 2 == 0) then --even, either y increases or decreases, or x increases
								if rdm == 0 then
									y = y + 1;
								elseif rdm == 1 then
									y = y - 1;
								else
									x = x + 1;
								end
							else --odd, x increases by 1 and y increases or decreases by 1
								x = x + 1;
								if rdm == 0 then
									y = y + 1;
								elseif rdm == 1 then
									y = y - 1;
								end
							end
							if x > iW - 18 then
								i = 1;
							end
							local PlotIndex = iW * y + x + 1;
							if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN and Option_tectonic_mounts == 2 and Option_fill_fjords == 2 then
								BETA_TECTONIC_LANDS[PlotIndex] = 3
							end
							self.plotTypes[PlotIndex] = PlotTypes.PLOT_OCEAN;
							j = j + 1;
						end
						i = 1;
					else
						x = x + 1;
						if x > iW - 18 then
							i = 1;
						end
					end
				end
				y = y + fjord_d - 2 + Map.Rand(5, "");
				if y > iH - 9 then
					k = 1;
				end
				i = 0;
			end
			y = 9;
			k = 0;
			while (k == 0)	-- Starts from bottom right going up. Fjordmaking towards left
			do
				x = iW - 6;
				i = 0;
				while (i == 0)
				do
					local PlotIndex = iW * y + x + 1;
					if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN then
						if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN and Option_tectonic_mounts == 2 and Option_fill_fjords == 2 then
							BETA_TECTONIC_LANDS[PlotIndex] = 3
						end
						self.plotTypes[PlotIndex] = PlotTypes.PLOT_OCEAN;
						j = 1;
						while (j < fjord_l - 1 + Map.Rand(3, ""))
						do
							local rdm = Map.Rand(4, "")
							if (y % 2 == 0) then
								x = x - 1;
								if rdm == 0 then
									y = y + 1;
								elseif rdm == 1 then
									y = y - 1;
								end
							else
								if rdm == 0 then
									y = y + 1;
								elseif rdm == 1 then
									y = y - 1;
								else
									x = x - 1;
								end
							end
							if x < 18 then
								i = 1;
							end
							local PlotIndex = iW * y + x + 1;
							if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN and Option_tectonic_mounts == 2 and Option_fill_fjords == 2 then
								BETA_TECTONIC_LANDS[PlotIndex] = 3
							end
							self.plotTypes[PlotIndex] = PlotTypes.PLOT_OCEAN;
							j = j + 1;
						end
						i = 1;
					else
						x = x - 1;
						if x < 18 then
							i = 1;
						end
					end
				end
				y = y + fjord_d - 2 + Map.Rand(5, "");
				if y > iH - 9 then
					k = 1;
				end
				i = 0;
			end
			x = 10;
			k = 0;
			while (k == 0) -- Starts from top left going right. Fjordmaking downwards.
			do
				y = iH - 6;
				i = 0;
				while (i == 0)
				do
					local PlotIndex = iW * y + x + 1;
					if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN then
						if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN and Option_tectonic_mounts == 2 and Option_fill_fjords == 2 then
							BETA_TECTONIC_LANDS[PlotIndex] = 3
						end
						self.plotTypes[PlotIndex] = PlotTypes.PLOT_OCEAN;
						j = 1;
						while (j < fjord_l - 1 + Map.Rand(3, ""))
						do
							local rdm = Map.Rand(10, "")
							if (y % 2 == 0) then
								if rdm < 4 then
									y = y - 1;
								elseif rdm > 5 then
									y = y - 1;
									x = x - 1;
								elseif rdm == 4 then
									x = x - 1;
								else
									x = x + 1;
								end
							else
								if rdm < 4 then
									y = y - 1;
								elseif rdm > 5 then
									y = y - 1;
									x = x + 1;
								elseif rdm == 4 then
									x = x - 1;
								else
									x = x + 1;
								end
							end
							if y < 3 then
								i = 1;
							end
							local PlotIndex = iW * y + x + 1;
							if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN and Option_tectonic_mounts == 2 and Option_fill_fjords == 2 then
								BETA_TECTONIC_LANDS[PlotIndex] = 3
							end
							self.plotTypes[PlotIndex] = PlotTypes.PLOT_OCEAN;
							j = j + 1;
						end
						i = 1;
					else
						y = y - 1;
						if y < 10 then
							i = 1;
						end
					end
				end
				x = x + fjord_d - 2 + Map.Rand(5, "");
				if x > iW - 10 then
					k = 1;
				end
				i = 0;
			end
			x = 10;
			k = 0;
			while (k == 0) -- Starts from bottom left going right. Fjordmaking upwards.
			do
				y = 6;
				i = 0;
				while (i == 0)
				do
					local PlotIndex = iW * y + x + 1;
					if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN then
						if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN and Option_tectonic_mounts == 2 and Option_fill_fjords == 2 then
							BETA_TECTONIC_LANDS[PlotIndex] = 3
						end
						self.plotTypes[PlotIndex] = PlotTypes.PLOT_OCEAN;
						j = 1;
						while (j < fjord_l - 1 + Map.Rand(3, ""))
						do
							local rdm = Map.Rand(10, "")
							if (y % 2 == 0) then
								if rdm < 4 then
									y = y + 1;
								elseif rdm > 5 then
									y = y + 1;
									x = x - 1;
								elseif rdm == 4 then
									x = x - 1;
								else
									x = x + 1;
								end
							else --odd, x increases by 1 and y increases or decreases by 1
								if rdm < 4 then
									y = y + 1;
								elseif rdm > 5 then
									y = y + 1;
									x = x + 1;
								elseif rdm == 4 then
									x = x - 1;
								else
									x = x + 1;
								end
							end
							if y > iH - 9 then
								i = 1;
							end
							local PlotIndex = iW * y + x + 1;
							if self.plotTypes[PlotIndex] ~= PlotTypes.PLOT_OCEAN and Option_tectonic_mounts == 2 and Option_fill_fjords == 2 then
								BETA_TECTONIC_LANDS[PlotIndex] = 3
							end
							self.plotTypes[PlotIndex] = PlotTypes.PLOT_OCEAN;
							j = j + 1;
						end
						i = 1;
					else
						y = y + 1;
						if y > iH - 9 then
							i = 1;
						end
					end
				end
				x = x + fjord_d - 2 + Map.Rand(5, "");
				if x > iW - 10 then
					k = 1;
				end
				i = 0;
			end
		end --fjord-process ends
		
		--#####################
		--add bays to the outter edge of the biggest landmass
		--[[
		local baysdone = false;
		local iW, iH = Map.GetGridSize();

		while baysdone == false do
			local x = Map.Rand(iW, "");
			local y = 6 + Map.Rand((iH-12), "");
			local plot = Map.GetPlot(x, y);

			if plot:IsCoastalLand() then
				--add a bay here



				print("----"); print("Bay Added"); print("----");
				baysdone = true;
			end
		end
		--]]
		--#####################


		-- Create islands. Try to make more useful islands than the default code.
		-- pick a random tile and check if it is ocean, if it is check tiles around it
		-- to see how big an island we can make, then make an island from size 1 up to the biggest we can make

		-- Hex Adjustment tables. These tables direct plot by plot scans in a radius 
		-- around a center hex, starting to Northeast, moving clockwise.
		local islandQty = {
			[WorldSizeTypes.WORLDSIZE_DUEL]		= 5,
			[WorldSizeTypes.WORLDSIZE_TINY]     = 16,
			[WorldSizeTypes.WORLDSIZE_SMALL]    = 24,
			[WorldSizeTypes.WORLDSIZE_STANDARD] = 32,
			[WorldSizeTypes.WORLDSIZE_LARGE]    = 52,
			[WorldSizeTypes.WORLDSIZE_HUGE]		= 77
		}

		local firstRingYIsEven = {{0, 1}, {1, 0}, {0, -1}, {-1, -1}, {-1, 0}, {-1, 1}};

		local secondRingYIsEven = {
		{1, 2}, {1, 1}, {2, 0}, {1, -1}, {1, -2}, {0, -2},
		{-1, -2}, {-2, -1}, {-2, 0}, {-2, 1}, {-1, 2}, {0, 2}
		};

		local thirdRingYIsEven = {
		{1, 3}, {2, 2}, {2, 1}, {3, 0}, {2, -1}, {2, -2},
		{1, -3}, {0, -3}, {-1, -3}, {-2, -3}, {-2, -2}, {-3, -1},
		{-3, 0}, {-3, 1}, {-2, 2}, {-2, 3}, {-1, 3}, {0, 3}
		};

		local firstRingYIsOdd = {{1, 1}, {1, 0}, {1, -1}, {0, -1}, {-1, 0}, {0, 1}};

		local secondRingYIsOdd = {		
		{1, 2}, {2, 1}, {2, 0}, {2, -1}, {1, -2}, {0, -2},
		{-1, -2}, {-1, -1}, {-2, 0}, {-1, 1}, {-1, 2}, {0, 2}
		};

		local thirdRingYIsOdd = {		
		{2, 3}, {2, 2}, {3, 1}, {3, 0}, {3, -1}, {2, -2},
		{2, -3}, {1, -3}, {0, -3}, {-1, -3}, {-2, -2}, {-2, -1},
		{-3, 0}, {-2, 1}, {-2, 2}, {-1, 3}, {0, 3}, {1, 3}
		};

		-- Direction types table, another method of handling hex adjustments, in combination with Map.PlotDirection()
		local direction_types = {
			DirectionTypes.DIRECTION_NORTHEAST,
			DirectionTypes.DIRECTION_EAST,
			DirectionTypes.DIRECTION_SOUTHEAST,
			DirectionTypes.DIRECTION_SOUTHWEST,
			DirectionTypes.DIRECTION_WEST,
			DirectionTypes.DIRECTION_NORTHWEST
			};


		plotTypesTwo = self.plotTypes;

		-- local iW, iH = Map.GetGridSize();
		local islMax = islandQty[sizekey] or 24;
		local mapSize = iW * iH;
		local islCount = 0;
		local islLandInRing = 0;
		local goodX = 0;
		local goodY = 0;

		local wrapX = Map:IsWrapX();
		local wrapY = false; --Map:IsWrapY();
		local nextX, nextY, plot_adjustments;
		local odd = firstRingYIsOdd;
		local even = firstRingYIsEven;
		local failedattemps = 0;
		local bIslandsFailure = false;

		local minIslandSize = 1;
		local maxIslandSize = 5;

		local escapeRedo = 500;
		local redoMap = false;

		print("######### Creating Islands #########");

		islandSetting = Option_island_setting
		
		if islandSetting < 26 then	
			islCount = Option_island_setting - 1;
		elseif islandSetting == 26 then
			islCount = Map.Rand(5, "") + 6
		elseif islandSetting == 27 then
			islCount = Map.Rand(5, "") + 8
		else
			islCount = Map.Rand(5, "") + 10
		end
		

		

		-- MOD.EAP: Island Nerf
		maxIslandSize = 3;
		


		while islCount > 0 and escapeRedo > 0 do

			local islLandInRing = 0;
			local startingPlot = 0;
			local landX = 0;
			local landY = 0;
			local landPlot = 0;

			--pick random location
			local x = Map.Rand(iW, "");
			local y = 3 + Map.Rand((iH-6), "");	
			local plotIndex = y * iW + x + 1;

			local radius = Map.Rand(4, "");
			--print("----------------------------------------------------------------------------------------");
			--print("Count: ", islCount);
			--print ("Radius: ", radius);
			--print("X=", x);
			--print("Y=", y);		
		
			--print("--------");
			--print("Random Plot Is: ", plotIndex);

			--check if random location is ocean
			if self.plotTypes[plotIndex] == PlotTypes.PLOT_OCEAN then
				
				startingPlot = plotIndex;

				--print("Location is Ocean");
				local radiuschk = 5;
	
				for ripple_radius = 1, radiuschk do
					local ripple_value = radiuschk - ripple_radius + 1;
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
								--local plot = Map.GetPlot(realX, realY);
								local plotIndex = realY * iW + realX + 1;
	
								--print("--------");
								--print("Plot Is: ", plotIndex);
	
								-- Check this plot for land.

								if self.plotTypes[plotIndex] == PlotTypes.PLOT_LAND then
									islLandInRing = ripple_radius;
									
									landPlot = plotIndex;

									landX = realX;
									landY = realY;

									--print("PlotID: " .. tostring(plotIndex));
									--print("RealX: " .. tostring(realX));
									--print("RealY: " .. tostring(realY));
									break;
								end

								currentX, currentY = nextX, nextY;
							end
						end

						if islLandInRing ~= 0 then
							break;
						end
					end
	
					if islLandInRing ~= 0 then
						break;
					end

				end


				if islLandInRing ~= 0 then

					--print("We hit land, check if it is the Mainland");

					local biggest_area = Map.FindBiggestArea(false);
					local biggest_ID = biggest_area:GetID();
					local plotCheck = Map.GetPlot(landX, landY);
					local plotArea = plotCheck:Area();
					local iAreaID = plotArea:GetID();
					local pullBack = 3;
					if _lek_islands_nerfed then
						pullBack = 3;
					end

					-- pull back the radius by 2 to 3 tiles and as long as island will be a radius of 2 then plunk it in da water init bruv!

--					if iAreaID == biggest_ID then
						if plotTypesTwo[landPlot] == PlotTypes.PLOT_LAND then

							-- create us an island
							islLandInRing = islLandInRing - pullBack;

							--self.plotTypes[startingPlot] = PlotTypes.PLOT_LAND

							if islLandInRing > minIslandSize and islLandInRing < maxIslandSize then

								local islThresh = 0;
								local landvarDefault = 10;

								local locationRnd = Map.Rand(100, "");

								-- MOD.EAP: Nerf island hill count, less towards outer, more towards inner
								local hill_thresh = 70;
								local inner_hill_thresh = 50;

								if (locationRnd > inner_hill_thresh) then
									self.plotTypes[startingPlot] = PlotTypes.PLOT_LAND;
								else
									self.plotTypes[startingPlot] = PlotTypes.PLOT_HILLS;
								end

								for ripple_radius = 1, islLandInRing do
									local ripple_value = islLandInRing - ripple_radius + 1;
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
												--local plot = Map.GetPlot(realX, realY);
												local plotIndex = realY * iW + realX + 1;
											
												-- MOD.EAP: Nerf island size	
												--local thisislandvar = Map.Rand(60, "") + landvarDefault; -- 10
										
												local thisislandvar = Map.Rand(30, "") + landvarDefault; -- x + 10 = 40 ~ 33~ smaller islands
											

												-- closer we get to outer edge increase chance of ocean.
												if _lek_islands_nerfed then
													if ripple_radius == 1  then --100%
														islThresh = Map.Rand(50, "") + thisislandvar;
													elseif ripple_radius == 2 then -- 57% to 74%
														islThresh = Map.Rand(45, "") + (thisislandvar / 1.25);
													elseif ripple_radius == 3 then --40% to 57%
														islThresh = Map.Rand(37, "") + (thisislandvar / 1.5);
													else --30% to 50%
														islThresh = Map.Rand(30, "") + (thisislandvar / 2);
													end
												else
													if ripple_radius == 1  then --100%
														islThresh = Map.Rand(50, "") + thisislandvar;
													elseif ripple_radius == 2 then -- 57% to 74%
														islThresh = Map.Rand(45, "") + (thisislandvar / 1.25);
													elseif ripple_radius == 3 then --40% to 57%
														islThresh = Map.Rand(37, "") + (thisislandvar / 1.5);
													else --30% to 50%
														islThresh = Map.Rand(30, "") + (thisislandvar / 2);
													end
												end

												local islRand = Map.Rand(100, "");
												local islHill = Map.Rand(100, "");

												--print("Rand: ", islRand, "Thresh: ", islThresh);

												if islRand > islThresh then
													self.plotTypes[plotIndex] = PlotTypes.PLOT_OCEAN
													landvarDefault = landvarDefault + 5;
												else
													if islHill <= hill_thresh then
														self.plotTypes[plotIndex] = PlotTypes.PLOT_LAND
													else
														self.plotTypes[plotIndex] = PlotTypes.PLOT_HILLS
													end
												end

												currentX, currentY = nextX, nextY;
											end
										end
									end
								end
								islCount = islCount -1;
							end
--						end
					end
				end
			end
			
			escapeRedo = escapeRedo - 1;

		end

		-- make sure islands were created
		if escapeRedo == 0 then
			--oh boy something went wrong, regen a new map
			redoMap = true
		end

		print("######### Finished Islands #########");
		-- dump_map(self.plotTypes)
		-- local iW, iH = Map.GetGridSize();
		local centerX = iW / 2;
		local centerY = iH / 2;
		local fracFlags = {FRAC_POLAR = true};
		-- local Option_bay_diffusion =  Map.GetCustomOption(22);
		local baysFrac = nil;
		local iBaysThreshold = nil;
		
		-- local lakesFrac = nil;
		-- local iLakesThreshold = nil;
		-- local iLandThreshold = nil;

		if Option_bay_diffusion == 1 then
			baysFrac = Fractal.Create(iW, iH, 3, fracFlags, -1, -1);
			iBaysThreshold = baysFrac:GetHeight(96);
		else
			-- lakesFrac = Fractal.Create(iW, iH, 5, fracFlags, 7, 7);
			baysFrac = Fractal.Create(iW, iH, 5, fracFlags, 7, 7);
			-- iLandThreshold = self.continentsFrac:GetHeight(math.min(100, water_percent));
			iBaysThreshold = baysFrac:GetHeight(96);
			-- iLakesThreshold = lakesFrac:GetHeight(96);
		end
		

		-- local baysFrac = Fractal.Create(iW, iH, 3, fracFlags, -1, -1);

		-- dump_map(baysFrac);
		 --lakes lavel size
		local axis_list = {0.87, 0.81, 0.75};
		local axis_multiplier = axis_list[sea_level];
		local cohesion_list = {0.36, 0.33, 0.30};
		local cohesion_multiplier = cohesion_list[sea_level];
		majorAxis = centerX * cohesion_multiplier;
		minorAxis = centerY * cohesion_multiplier;
		majorAxisSquared = majorAxis * majorAxis;
		minorAxisSquared = minorAxis * minorAxis;
		for y = 0, iH - 1 do
			for x = 0, iW - 1 do
				local deltaX = x - centerX;
				local deltaY = y - centerY;
				local deltaXSquared = deltaX * deltaX;
				local deltaYSquared = deltaY * deltaY;
				local d = deltaXSquared/majorAxisSquared + deltaYSquared/minorAxisSquared;
				if d > 1 then
					local i = y * iW + x + 1;
					local baysVal = baysFrac:GetHeight(x, y);
					-- if Option_bay_diffusion == 1 then
						if baysVal >= iBaysThreshold then
							self.plotTypes[i] = PlotTypes.PLOT_OCEAN;
							-- local plot = Map.GetPlot(x,y);
							-- plot:SetImprovementType(GameInfo.Improvements.IMPROVEMENT_PONTOON_BRIDGE.ID);
						end
					-- else
					-- 	-- local landsVal = self.continentsFrac:GetHeight(x,y);
					-- 	local lakesVal = lakesFrac:GetHeight(x,y);
					-- 	-- if baysVal-landsVal >= iBaysThreshold-iLandThreshold then
					-- 	-- 	self.plotTypes[i] = PlotTypes.PLOT_OCEAN;
					-- 	-- end
					-- 	if lakesVal >= iLakesThreshold then
					-- 		self.plotTypes[i] = PlotTypes.PLOT_OCEAN;
					-- 	end
					-- end
				end
			end
		end
		
		if Option_tectonic_mounts == 2 then
			allcomplete = true
		else
		--check to make sure map has not failed
			local iNumLandTilesInUse = 0;
			-- local iW, iH = Map.GetGridSize();
			local iPercent = (iW * iH) * 0.30;

			for y = 0, iH - 1 do
				for x = 0, iW - 1 do
					local i = iW * y + x + 1;
					if self.plotTypes[i] ~= PlotTypes.PLOT_OCEAN then
						iNumLandTilesInUse = iNumLandTilesInUse + 1;
					end
				end
			end

			print("######### Map Failure Check #########");
			print("30% Of Map Area: ", iPercent);
			print("Map Land Tiles: ", iNumLandTilesInUse);

			if iNumLandTilesInUse >= iPercent then
				allcomplete = true;
				print("######### Map Pass #########");
			else
				print("######### Map Failure #########");
			end
		end
	end
	-- dump_map(self.plotTypes)
	
	return self.plotTypes;
end

-- actually performs the pinch
function PinchTectonics()
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			i = xy_to_i(x, y, iW, iH)
			if BETA_TECTONIC_LANDS[i] == 2 then
				plot = Map.GetPlot(x, y)
				plot:SetPlotType(PlotTypes.PLOT_OCEAN)
				local adj_is = adj_is_cache[i]
				for loop, adj_i in ipairs(adj_is) do
					local adj_x, adj_y = i_to_xy(adj_i, iW, iH)
					local adj_plot = Map.GetPlot(adj_x, adj_y)
					if adj_plot ~= nil then
						if adj_plot:GetPlotType() == PlotTypes.PLOT_MOUNTAIN then
							adj_plot:SetPlotType(PlotTypes.PLOT_HILLS)
						end
					end
				end
			end 
		end
	end
	Map.RecalculateAreas()
end
------------------------------------------------------------------------------
function GeneratePlotTypes()
	-- Plot generation customized to ensure enough land belongs to the Pangaea.
	print("Generating Plot Types (Lua Pangaea) ...");
	
	local fractal_world = PangaeaFractalWorld.Create();

	local plotTypes = fractal_world:GeneratePlotTypes();
	-- dump_map(fractal_world);
	
	SetPlotTypes(plotTypes);
	-- dump_map()
	if Option_tectonic_mounts == 2 then
		PinchTectonics();
	end
	GenerateCoasts();
end
------------------------------------------------------------------------------
-- function that severs tectonic pensinsulas that are too thin and adds all the shallows

function ZonePinches()
	local blocking_map = {}
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = xy_to_i(x, y, iW, iH)
			local plot = Map.GetPlot(x, y)
			local ptype = plot:GetPlotType()
			if ptype == PlotTypes.PLOT_OCEAN then
				blocking_map[i] = -1
			elseif ptype == PlotTypes.PLOT_MOUNTAIN then
				blocking_map[i] = 1
			else
				blocking_map[i] = 0
			end
		end
	end

	-- gets blob mountain ranges
	-- local converts = {}
	local blob_graph, blobs = get_blobs(blocking_map)

	for loop, blob in ipairs(blobs) do
		if tablelength(blob) > 1 then
			local coastal_check = false
			local inland_check = false
			local convert_canidates = {}
			for i, dumby in pairs(blob) do
				local x, y = i_to_xy(i, iW, iH)
				local plot = Map.GetPlot(x, y)
				if plot:IsCoastalLand(50) then
					coastal_check = true
					convert_canidates[i] = true
				else
					inland_check = true
				end
			end
			if inland_check and coastal_check then
				for i, dumby in pairs(convert_canidates) do
					local x, y = i_to_xy(i, iW, iH)
					local plot = Map.GetPlot(x, y)
					plot:SetPlotType(PlotTypes.PLOT_OCEAN)
					BETA_TECTONIC_LANDS[i] = 4
				end
			end
		end
	end

	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = xy_to_i(x, y, iW, iH)
			local plot = Map.GetPlot(x, y)
			if BETA_TECTONIC_LANDS[i] > 0 and plot:GetPlotType() == PlotTypes.PLOT_OCEAN and beta_using_lekmod and plot:GetTerrainType() == TerrainTypes.TERRAIN_COAST then
				local adj_is = adj_is_cache[i]
				local land_adjacent = false
				for loop, adj_i in ipairs(adj_is) do
					local adj_x, adj_y = i_to_xy(adj_i, iW, iH)
					local adj_plot = Map.GetPlot(adj_x, adj_y)
					if adj_plot ~= nil then
						if adj_plot:GetPlotType() ~= PlotTypes.PLOT_OCEAN then
							land_adjacent = true
						end
					end
				end
				if land_adjacent and Option_disable_shallows ~= 2 and beta_using_lekmod then
					if Option_disable_shallows == 1 then
						plot:SetFeatureType(FeatureTypes.FEATURE_SHALLOWS)
					else
						plot:SetImprovementType(GameInfo.Improvements.IMPROVEMENT_PONTOON_BRIDGE.ID)
					end
				end
			end
		end
	end

	-- remove shallows that go no anywhere
	for dumby = 0, 3 do
		for y = 0, iH - 1 do
			for x = 0, iW - 1 do
				local i = xy_to_i(x, y, iW, iH)
				local plot = Map.GetPlot(x, y)
				if BETA_TECTONIC_LANDS[i] > 0 and plot:GetPlotType() == PlotTypes.PLOT_OCEAN and beta_using_lekmod and plot:GetTerrainType() == TerrainTypes.TERRAIN_COAST then
					if plot:GetFeatureType() == FeatureTypes.FEATURE_SHALLOWS then
						local adj_is = adj_is_cache[i]
						local goes_somewhere = false
						local first_occurence = -1
						local loop_round = -1
						for loop, adj_i in ipairs(adj_is) do
							loop_round = loop_round+1
							local adj_x, adj_y = i_to_xy(adj_i, iW, iH)
							local adj_plot = Map.GetPlot(adj_x, adj_y)
							if adj_plot ~= nil then
								if (adj_plot:GetPlotType() ~= PlotTypes.PLOT_OCEAN) or (adj_plot:GetFeatureType() == FeatureTypes.FEATURE_SHALLOWS ) then
									if first_occurence == -1 then
										first_occurence = loop_round
									else
										if 3 - math.abs(loop_round-first_occurence-3) > 1 then
											goes_somewhere = true
										end
									end
								end
							end
						end
						if goes_somewhere == false then
							if Option_disable_shallows == 1 then
								plot:SetFeatureType(FeatureTypes.NO_FEATURE)
							end
						end
					end
				end
			end
		end
	end
end

-- places shallow resource impacts

function ZoneSets(asp)
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = xy_to_i(x, y, iW, iH)
			local plot = Map.GetPlot(x, y)
			if BETA_TECTONIC_LANDS[i] > 0 and plot:GetPlotType() == PlotTypes.PLOT_OCEAN then
				asp:PlaceResourceImpact(x, y, 1, 0)
				asp:PlaceResourceImpact(x, y, 2, 0)
				asp:PlaceResourceImpact(x, y, 3, 0)
				asp:PlaceResourceImpact(x, y, 4, 0)
				asp:PlaceResourceImpact(x, y, 5, 0)
				asp:PlaceResourceImpact(x, y, 6, 0)
				asp:PlaceResourceImpact(x, y, 7, 0)
				asp:PlaceResourceImpact(x, y, 8, 0)
			end
		end
	end
end

------------------------------------------------------------------------------
