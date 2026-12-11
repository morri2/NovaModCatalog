------------------------------------------------------------------------------
--	FILE:	 Lekmapv2.2.lua (Modified Pangaea_Plus.lua)
--	AUTHOR:  Original Bob Thomas, Changes HellBlazer, lek10, EnormousApplePie, Cirra, Meota, t0mtezuma
--	PURPOSE: Global map script - Simulates a Pan-Earth Supercontinent, with
--           numerous tectonic island chains.
------------------------------------------------------------------------------
--	Copyright (c) 2011 Firaxis Games, Inc. All rights reserved.
------------------------------------------------------------------------------


-- :2863 using Hax function if coastal
-- :9291 call to expand coastal plots

include("HBMapGenerator");
include("HBFractalWorld");
include("HBFeatureGenerator");
include("HBTerrainGenerator");
include("IslandMaker");
include("MultilayeredFractal");
------------------------------------------------------------------------------
include("Lek_Util");

------------------------------------------------------------------------------
include("Lek_Options");
include("Lek1_PlotTypes");
include("Lek2_Terrain");
include("Lek3_Rivers");
-- Step 4 uses AddLakes from HBMapGenerator.
include("Lek5_Features");
include("Lek6_Starts");
include("Lek7_Resources");
include("Lek0_MapGen");
------------------------------------------------------------------------------
