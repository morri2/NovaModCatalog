local maxAttempts = 100
local minimumStartDistance = 7

-------------------------------------------------------------------------------------------

local function ResetMapAttempt()
	nextRiverID = 0
	_rivers = {}

	-- Plot and terrain generation replace both layers on the next attempt.
	for _, plot in Plots() do
		plot:SetFeatureType(FeatureTypes.NO_FEATURE)
		plot:SetResourceType(-1, -1)
		plot:SetImprovementType(-1)
		plot:SetNWOfRiver(false)
		plot:SetNEOfRiver(false)
		plot:SetWOfRiver(false)
	end
end

-------------------------------------------------------------------------------------------

local function GenerateMapCandidate()
	-- Generate a map candidate without committing starts
	GeneratePlotTypes()
	GenerateTerrain()
	Map.RecalculateAreas()
	AddRivers()
	AddLakes()
	AddFeatures()
	Map.RecalculateAreas()

	-- Check Major Civs Start
	local database, args = ChooseStartPlots()
	for region = 1, database.iNumCivs do
		local start = database.startingPlots[region]
		if not start or start[1] == nil or start[2] == nil then
			-- StartPlotSystem requires coordinates for every region.
			return nil, "missing start in region " .. region
		end
	end
	database.pendingStartingPlots = {}
	StartPlotSystem(database, args)
	return database
end

local function FinishUpMapCandidate(database)
	-- Final steps after approval
	for _, assignment in ipairs(database.pendingStartingPlots) do
		assignment[1]:SetStartingPlot(assignment[2])
	end
	database.pendingStartingPlots = nil
	if database.bTeamGame then database:NormalizeTeamLocations() end
	AddGoodies()
	DetermineContinents()
end

-------------------------------------------------------------------------------------------

local function CheckCandidate(database)
	-- Check Starts Distance >= 7
	local closest
	for region = 1, database.iNumCivs do
		local start = database.startingPlots[region]
		for otherRegion = region + 1, database.iNumCivs do
			local other = database.startingPlots[otherRegion]
			local distance = Map.PlotDistance(start[1], start[2], other[1], other[2])
			closest = math.min(closest or distance, distance)
		end
	end
	if closest and closest < minimumStartDistance then
		return "closest starts are " .. closest .. " tiles apart"
	end

	-- At least half the requested city-states must be placed.
	local placed = 0
	for index = 1, database.iNumCityStates do
		if database.city_state_validity_table[index] then placed = placed + 1 end
	end
	local required = math.ceil(database.iNumCityStates / 2)
	if placed < required then
		return string.format("placed %d city-states, target %d of %d requested", placed, required, database.iNumCityStates)
	end
end

-------------------------------------------------------------------------------------------

-- Entry Point, generates map candidates and checks if they hold up.
function GenerateMap()
	for attempt = 1, maxAttempts do
		Log("Generating map candidate", attempt, "/", maxAttempts)
		local database, failure = GenerateMapCandidate()
		if database then failure = CheckCandidate(database) end

		if not failure then
			-- We found a good one!
			FinishUpMapCandidate(database)
			Log("Accepted map on attempt", attempt)
			return
		else
			-- Log failure
			Log("Failure: Rejected candidate " .. attempt .. " - " .. failure)
			ResetMapAttempt()
		end
	end

	-- Last chance map (make a final map with no retries)
	Log("Attempt limit reached. Generating one final map without spacing or city-state checks.")
	local database, failure = GenerateMapCandidate()
	if not database then error("Final map is missing a major start: " .. failure) end
	FinishUpMapCandidate(database)
end
