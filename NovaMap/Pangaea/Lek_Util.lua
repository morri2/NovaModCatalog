--map helper functions
function i_to_xy(i, iW, iH)
	local x = (i - 1) % iW
	return x, (i - x - 1) / iW
end
function xy_to_i(x, y, iW, iH)
	return y * iW + x + 1
end
function tablelength(T)
  local count = 0
  for _ in pairs(T) do count = count + 1 end
  return count
end

-- full map print functionality

function dump(o)
   if type(o) == 'table' then
      local s = '{ '
      for k,v in pairs(o) do
         if type(k) ~= 'number' then k = '"'..k..'"' end
         s = s .. ''..k..': ' .. dump(v) .. ', '
      end
      return s .. '}'
   else
      return tostring(o)
   end
end

function dump_map(graph)
	local map_output = {};
	-- local iW, iH = Map.GetGridSize();
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = iW * y + x+1;
			local plot = Map.GetPlot(x, y);

			map_output[i] = {x, y, graph[i]}

		end
	end
	print("MAP READOUT:");
	print(dump(map_output));
	print("MAP READOUT OVER");
end

function GetAdjacent(x, y)
	local radius = 1;
	-- local iW, iH = Map.GetGridSize();

	local impact_value = 99;
	local odd = {{1, 1}, {1, 0}, {1, -1}, {0, -1}, {-1, 0}, {0, 1}};
	local even = {{0, 1}, {1, 0}, {0, -1}, {-1, -1}, {-1, 0}, {-1, 1}};
	local nextX, nextY, plot_adjustments;
	-- Place Ripples
	local ripple_value = radius - 1 + 1;
	-- Moving clockwise around the ring, the first direction to travel will be Northeast.
	-- This matches the direction-based data in the odd and even tables. Each
	-- subsequent change in direction will correctly match with these tables, too.
	--
	-- Locate the plot within this ripple ring that is due West of the Impact Plot.
	local currentX = x - 1;
	local currentY = y;
	-- Now loop through the six directions, moving ripple_radius number of times
	-- per direction. At each plot in the ring, add the ripple_value for that ring 
	-- to the plot's entry in the distance data table.
	local adj_indices = {};
	for direction_index = 1, 6 do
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
			adj_indices[direction_index] = -1;
		elseif wrapY == false and (nextY < 0 or nextY >= iH) then -- Y is out of bounds.
			adj_indices[direction_index] = -1;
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
			adj_indices[direction_index] = realY * iW + realX + 1;
		end
		currentX, currentY = nextX, nextY;
	end
	return adj_indices;
end

function LakeCheck(x, y)
	-- local iW, iH = Map.GetGridSize();
	local adj_is1 = GetAdjacent(x,y);
	for loop, adj_i1 in ipairs(adj_is1) do
		local adjx1, adjy1 = i_to_xy(adj_i1, iW, iH);
		local adj_plot1 = Map.GetPlot(adjx1, adjy1);
		if adj_plot1:IsLake() == true then
			return true
		end
	end
	return false
end



function GetCoastDistance(x, y)
	-- local iW, iH = Map.GetGridSize();
	if has_cached_coast == false then
		CacheCoast()
	end
	local i = xy_to_i(x, y, iW, iH);
	if coast_cache[i] ~= nil then
		return coast_cache[i]
	else
		return -1
	end
end


function CacheCoast()
	local coast_adj = {};
	-- local iW, iH = Map.GetGridSize();
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = iW * y + x + 1;
			local plot = Map.GetPlot(x, y);
			if plot:IsCoastalLand(50) then
				coast_cache[i] = 0;
				local adj_is1 = adj_is_cache[i]
				for loop, adj_i1 in ipairs(adj_is1) do
					if(adj_i1 ~= -1) then
						-- coast_adj[adj_i1] = 1
						local adjx1, adjy1 = i_to_xy(adj_i1, iW, iH);
						local adj_plot1 = Map.GetPlot(adjx1, adjy1);
						if adj_plot1 ~= nil then
							if (adj_plot1:IsCoastalLand(50) ~= true) and (adj_plot1:GetPlotType() ~= PlotTypes.PLOT_OCEAN) then
								coast_adj[adj_i1] = 1;
							end
						else
							coast_adj[adj_i1] = 1;
						end
					end
				end
			end
		end
	end
	local loop_depth = 1
	while tablelength(coast_adj) > 0 and loop_depth < 100 do
		local coast_adj_temp = {}
		for i, dumby in pairs(coast_adj) do
			coast_cache[i] = loop_depth
			-- local x, y = i_to_xy(i, iW, iH)
			local adj_is1 = adj_is_cache[i]
			for loop, adj_i1 in ipairs(adj_is1) do
				if (coast_cache[adj_i1] == nil) and (coast_adj[adj_i1] == nil) then
					coast_adj_temp[adj_i1] = 1;
				end
			end
		end
		coast_adj = {}
		for i, dumby in pairs(coast_adj_temp) do
			coast_adj[i] = 1
		end
		loop_depth = loop_depth+1
	end
	has_cached_coast = true
end

function PlaceImpactAndRipplesGeneric(x, y, rippleData, radius, impact_value)
	-- local iW, iH = Map.GetGridSize();
	local wrapX = Map:IsWrapX();
	local wrapY = Map:IsWrapY();
	-- local impact_value = 99;
	local ripple_values = table.fill(impact_value, radius)


	local odd = {{1, 1}, {1, 0}, {1, -1}, {0, -1}, {-1, 0}, {0, 1}};
	local even = {{0, 1}, {1, 0}, {0, -1}, {-1, -1}, {-1, 0}, {-1, 1}};
	local nextX, nextY, plot_adjustments;
	local plot = Map.GetPlot(x, y);

	local impactPlotIndex = y * iW + x + 1;

	rippleData[impactPlotIndex] = impact_value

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

					-- for region, distanceData in pairs(betaDistanceData) do
					-- 	if region ~= regionNumber then
					if rippleData[ringPlotIndex] > 0 then -- This plot is already in range of at least one other civ!
						-- First choose the greater of the two, existing value or current ripple.
						local stronger_value = math.max(rippleData[ringPlotIndex], ripple_value);
						-- Now increase it by 1.2x to reflect that multiple civs are in range of this plot.
						local overlap_value = math.min(97, math.floor(stronger_value * 1.4));
						rippleData[ringPlotIndex] = overlap_value;
					else
						rippleData[ringPlotIndex] = ripple_value;
					end
					-- 	end
					-- end
				end
				currentX, currentY = nextX, nextY;
			end
		end
	end
end

-- bug fixes

function GraphBFS(current_list, node_list, graph, depth)
	local next_list = {}
	-- print("SAMPLE DUMP")
	for node, dumby in pairs(current_list) do
		if node_list[node] == nil then
			node_list[node] = depth
			for new_node, dumby in pairs(graph[node]) do
				next_list[new_node] = true
			end
		end
	end
	-- print(dump(next_list))
	if tablelength(next_list) > 0 then
		GraphBFS(next_list, node_list, graph, depth+1)
	end
end

function GraphSuspendedBFS(current_list, node_list, graph, depth, suspend_val)
	local next_list = {}
	-- print("SAMPLE DUMP")
	for node, dumby in pairs(current_list) do
		if node ~= suspend_val then
			if node_list[node] == nil then
				node_list[node] = depth
				for new_node, dumby in pairs(graph[node]) do
					if new_node ~= suspend_val then
						next_list[new_node] = true
					end
				end
			end
		end
	end
	-- print(dump(next_list))
	if tablelength(next_list) > 0 then
		GraphSuspendedBFS(next_list, node_list, graph, depth+1, suspend_val)
	end
end


function PlotBFS(i_list, plot_list, comp_list, comp_val, depth)
	local next_is = {}
	for i, dumby in pairs(i_list) do
		if plot_list[i] == nil then
			plot_list[i] = depth
			local adj_is = adj_is_cache[i]
			for loop2, adj_i in ipairs(adj_is) do
				if comp_list[adj_i] ~= nil then
					if comp_list[adj_i] == comp_val then
						next_is[adj_i] = true
					end
				end
			end
		end
	end
	if tablelength(next_is) > 0 then
		 PlotBFS(next_is, plot_list, comp_list, comp_val, depth+1)
	end
end

function PlotDFS(i, plot_list, comp_list, comp_val)
	-- local iW, iH = Map.GetGridSize();
	if plot_list[i] ~= nil then
		return
	end
	plot_list[i] = 1
	local adj_is = adj_is_cache[i]
	for loop2, adj_i in ipairs(adj_is) do
		if comp_list[adj_i] ~= nil then
			if comp_list[adj_i] == comp_val then
				PlotDFS(adj_i, plot_list, comp_list, comp_val)
			end
		end
	end
end

-- function used to determine "real" land of players at various point in the script
