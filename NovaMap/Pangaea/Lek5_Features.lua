function AddFeatures()

	-- Get Rainfall setting input by user.
	local rain = Option_rain
	if rain == 4 then
		rain = 1 + Map.Rand(3, "Random Rainfall - Lua");
	end
	
	local args = {rainfall = rain}
	local featuregen = FeatureGenerator.Create(args);

	-- False parameter removes mountains from coastlines.
	-- local Option_cliffs = Map.GetCustomOption(27);
	if Option_cliffs == 1 then
		featuregen:AddFeatures(false);
	else
		featuregen:AddFeatures(true);
	end
end
------------------------------------------------------------------------------

--overwrite the option

function FeatureGenerator.Create(args)
	--[[ Civ4's truncated "Climate" setting has been abandoned. Civ5 has returned to 
	Civ3-style map options for World Age, Temperature, and Rainfall. Control over the 
	terrain has been removed from the XML.  - Bob Thomas, March 2010  ]]--
	--
	-- Sea Level and World Age map options affect only plot generation.
	-- Temperature map options affect only terrain generation.
	-- Rainfall map options affect only feature generation.
	--	
	local grassMoist = Option_grass_moist

	local args = args or {};
	local rainfall = args.rainfall or 2; -- Default is Normal rainfall.
	local jungle_grain = args.jungle_grain or 5;
	local forest_grain = args.forest_grain or 6;
	local clump_grain = args.clump_grain or 10;
	local iJungleChange = args.iJungleChange or 20;
	local iForestChange = args.iForestChange or 7;
	local iClumpChange = args.iClumpChange or 5;
	local iJungleFactor = args.iJungleFactor or 7;
	local iAridFactor = args.iAridFactor or 6;
	local iWetFactor = args.iWetFactor or 2;
	local fMarshChange = args.fMarshChange or 1.5;
	local fOasisChange = args.fOasisChange or 1.5;
	local fracXExp = args.fracXExp or -1;
	local fracYExp = args.fracYExp or -1;
	
	-- Set feature traits.
	local iJunglePercent = args.iJunglePercent or 42;

	if grassMoist == 1 then
		iJunglePercent = iJunglePercent - 5;
	elseif grassMoist == 3 then
		iJunglePercent = iJunglePercent + 5;
	end

	local iForestPercent = args.iForestPercent or 20;
	local iClumpHeight = args.iClumpHeight or 75;
	local fMarshPercent = args.fMarshPercent or 8;
	local iOasisPercent = args.iOasisPercent or 25;

	-- if MapShape == 3 then
	-- 	iForestPercent = iForestPercent + 6;
	-- 	iJunglePercent = iJunglePercent + 3;
	-- 	fMarshPercent = fMarshPercent + 1;
	-- end

	-- Adjust foliage amounts according to user's Rainfall selection. (Which must be passed in by the map script.)
	if rainfall == 1 then -- Rainfall is sparse, climate is Arid.
		iJunglePercent = iJunglePercent - iJungleChange;
		iJungleFactor = iAridFactor;
		iForestPercent = iForestPercent - iForestChange;
		iClumpHeight = iClumpHeight - iClumpChange;
		fMarshPercent = fMarshPercent / fMarshChange;
		iOasisPercent = iOasisPercent / fOasisChange;
	elseif rainfall == 3 then -- Rainfall is abundant, climate is Wet.
		iJunglePercent = iJunglePercent + iJungleChange;
		iJungleFactor = iWetFactor;
		iForestPercent = iForestPercent + iForestChange;
		iClumpHeight = iClumpHeight + iClumpChange;
		fMarshPercent = fMarshPercent * fMarshChange;
		iOasisPercent = iOasisPercent * fOasisChange;
	else -- Rainfall is Normal.
	end

	--[[ Activate printout for debugging only.
	print("-"); print("--- Rainfall Readout ---");
	print("- Rainfall Setting:", rainfall);
	print("- Jungle Percentage:", iJunglePercent);
	print("- Loose Forest %:", iForestPercent);
	print("- Clump Forest %:", 100 - iClumpHeight);
	print("- Marsh Percentage:", fMarshPercent);
	print("- Oasis Percentage:", iOasisPercent);
	print("- - - - - - - - - - - - - - -");
	]]--

	local gridWidth, gridHeight = Map.GetGridSize();
	local world_info = GameInfo.Worlds[Map.GetWorldSize()];
	jungle_grain = jungle_grain + world_info.FeatureGrainChange;
	forest_grain = forest_grain + world_info.FeatureGrainChange;

	-- create instance data
	local instance = {
	
		-- methods
		__initFractals		= FeatureGenerator.__initFractals,
		__initFeatureTypes	= FeatureGenerator.__initFeatureTypes,
		AddFeatures			= FeatureGenerator.AddFeatures,
		GetLatitudeAtPlot	= FeatureGenerator.GetLatitudeAtPlot,
		AddFeaturesAtPlot	= FeatureGenerator.AddFeaturesAtPlot,
		AddOasisAtPlot		= FeatureGenerator.AddOasisAtPlot,
		AddIceAtPlot		= FeatureGenerator.AddIceAtPlot,
		AddMarshAtPlot		= FeatureGenerator.AddMarshAtPlot,
		AddJunglesAtPlot	= FeatureGenerator.AddJunglesAtPlot,
		AddForestsAtPlot	= FeatureGenerator.AddForestsAtPlot,
		AddAtolls			= FeatureGenerator.AddAtolls,
		AdjustTerrainTypes	= FeatureGenerator.AdjustTerrainTypes,
		
		-- members
		iGridW = gridWidth,
		iGridH = gridHeight,
		
		iJunglePercent = iJunglePercent,
		iJungleFactor = iJungleFactor,
		iForestPercent = iForestPercent,
		iClumpHeight = iClumpHeight,
		fMarshPercent = fMarshPercent,
		iOasisPercent = iOasisPercent,
	
		jungle_grain = jungle_grain,
		forest_grain = forest_grain,
		clump_grain = clump_grain,
		
		fractalFlags = Map.GetFractalFlags(),
		fracXExp = fracXExp,
		fracYExp = fracYExp,
	};

	-- initialize instance data
	instance:__initFractals()
	instance:__initFeatureTypes()
	
	return instance;
end

function FeatureGenerator:AddIceAtPlot(plot, iX, iY, lat)
	-- local Option_no_ice = Map.GetCustomOption(31);
	if(plot:CanHaveFeature(self.featureIce)) then
		if Map.IsWrapX() and (iY == 0 or iY == self.iGridH - 1) then
			if Option_no_ice == 1 then
				plot:SetFeatureType(self.featureIce, -1)
			elseif Option_no_ice == 2 and plot:GetTerrainType() ~= TerrainTypes.TERRAIN_COAST then
				plot:SetFeatureType(self.featureIce, -1)
			elseif Option_no_ice == 4 then
				plot:SetFeatureType(FeatureTypes.FEATURE_FALLOUT, -1)
			end
		else
			local rand = Map.Rand(200, "Add Ice Lua")/100.0;

			if(rand < 8 * (lat - 0.875)) then
				if Option_no_ice == 1 then
					plot:SetFeatureType(self.featureIce, -1)
				elseif Option_no_ice == 2 and plot:GetTerrainType() ~= TerrainTypes.TERRAIN_COAST then
					plot:SetFeatureType(self.featureIce, -1)
				elseif Option_no_ice == 4 then
					plot:SetFeatureType(FeatureTypes.FEATURE_FALLOUT, -1)
				end
			elseif(rand < 4 * (lat - 0.75)) then
				if Option_no_ice == 1 then
					plot:SetFeatureType(self.featureIce, -1)
				elseif Option_no_ice == 2 and plot:GetTerrainType() ~= TerrainTypes.TERRAIN_COAST then
					plot:SetFeatureType(self.featureIce, -1)
				elseif Option_no_ice == 4 then
					plot:SetFeatureType(FeatureTypes.FEATURE_FALLOUT, -1)
				end
			end
		end
	end
end

function FeatureGenerator:AddFeaturesAtPlot(iX, iY)
	-- adds any appropriate features at the plot (iX, iY) where (0,0) is in the SW
	-- local lat = self:GetLatitudeAtPlot(iX, iY);
	local lat = 0
	if Option_pole_random == 1 then
		lat = self:GetLatitudeAtPlot(iX,iY);
	else
		lat = beta_lat_transform[xy_to_i(iX, iY, iW, iH)]
	end
	
	local plot = Map.GetPlot(iX, iY);

	if plot:CanHaveFeature(self.featureFloodPlains) then
		-- All desert plots along river are set to flood plains.
		plot:SetFeatureType(self.featureFloodPlains, -1)
	end
	
	if (plot:GetFeatureType() == FeatureTypes.NO_FEATURE) then
		self:AddOasisAtPlot(plot, iX, iY, lat);
	end

	if (plot:GetFeatureType() == FeatureTypes.NO_FEATURE) then
		self:AddIceAtPlot(plot, iX, iY, lat);
	end

	if (plot:GetFeatureType() == FeatureTypes.NO_FEATURE) then
		self:AddMarshAtPlot(plot, iX, iY, lat);
	end
		
	if (plot:GetFeatureType() == FeatureTypes.NO_FEATURE) then
		self:AddJunglesAtPlot(plot, iX, iY, lat);
	end
	
	if (plot:GetFeatureType() == FeatureTypes.NO_FEATURE) then
		self:AddForestsAtPlot(plot, iX, iY, lat);
	end
		
end

