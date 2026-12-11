# OverrideSource XML table inventory

454 tables across 23 XML files.
Based on declared XML columns and reference attributes where available. [inferred] indicates operation field names only. Classification uses field and table names only.
Categories are inferred from headers. A mapping can also describe an object's features.
A Type column without a declared uniqueness constraint does not establish a unique object identity.


## Object and lookup definitions with declared unique Type (97)

| Table | XML headers |
| --- | --- |
| `AICityStrategies` | ID, Type, CheckTriggerTurnCount, MinimumNumTurnsExecuted, WeightThreshold, NoMinorCivs, Permanent, TechPrereq, TechObsolete, Advisor, AdvisorCounsel, AdvisorCounselImportance |
| `AIEconomicStrategies` | ID, Type, NoMinorCivs, CheckTriggerTurnCount, MinimumNumTurnsExecuted, WeightThreshold, FirstTurnExecuted, TechPrereq, TechObsolete, Advisor, AdvisorCounsel, AdvisorCounselImportance |
| `AIGrandStrategies` | ID, Type |
| `AIMilitaryStrategies` | ID, Type, NoMinorCivs, OnlyMinorCivs, UpdateCitySpecializations, CheckTriggerTurnCount, FirstTurnExecuted, MinimumNumTurnsExecuted, WeightThreshold, TechObsolete, TechPrereq, Advisor, AdvisorCounsel, AdvisorCounselImportance |
| `AnimationCategories` | ID, Type, DefaultTo, BaseID |
| `AnimationPaths` | ID, Type, MissionPath |
| `ArtStyleTypes` | ID, Type |
| `Attitudes` | ID, Type, Description |
| `Automates` | ID, Type, Description, Help, DisabledHelp, HotKey, HotKeyAlt, HotKeyPriority, HotKeyPriorityAlt, OrderPriority, AltDown, AltDownAlt, ShiftDown, ShiftDownAlt, CtrlDown, CtrlDownAlt, Visible, ConfirmCommand, Automate, Command, IconIndex, IconAtlas |
| `Beliefs` | ID, Type, Description, ShortDescription, Pantheon, Founder, Follower, Enhancer, Reformation, RequiresPeace, ConvertsBarbarians, FaithPurchaseAllGreatPeople, MinPopulation, MinFollowers, MaxDistance, CityGrowthModifier, FaithFromKills, FaithFromDyingUnits, RiverHappiness, HappinessPerCity, HappinessPerFollowingCity, HappinessPerXPeacefulForeignFollowers, PlotCultureCostModifier, CityRangeStrikeModifier, CombatModifierEnemyCities, CombatModifierFriendlyCities, FriendlyHealChange, CityStateFriendshipModifier, LandBarbarianConversionPercent, WonderProductionModifier, PlayerHappiness, PlayerCultureModifier, GoldPerFollowingCity, GoldPerXFollowers, GoldPerFirstCityConversion, SciencePerOtherReligionFollower, SpreadDistanceModifier, SpreadStrengthModifier, ProphetStrengthModifier, ProphetCostModifier, MissionaryStrengthModifier, MissionaryCostModifier, FriendlyCityStateSpreadModifier, GreatPersonExpendedFaith, CityStateMinimumInfluence, CityStateInfluenceModifier, OtherReligionPressureErosion, SpyPressure, InquisitorPressureRetention, FaithBuildingTourism, ObsoleteEra, ResourceRevealed, SpreadModifierDoublingTech, MissionaryExtraSpreads, ExtraTradeRoutes, FaithPerForeignTradeRoute, SpreadModifierOwnedCities, SpreadModifierUnownedCities, GoldenAgeTurns, NumFreeSettlers, CityStateFollowingReligionDecayMod, CityStateFollowingReligionRecoveryMod |
| `BuildingClasses` | ID, Type, Description, DefaultBuilding -> Buildings(Type), MaxGlobalInstances, MaxTeamInstances, MaxPlayerInstances, ExtraPlayerInstances, NoLimit, Monument |
| `Buildings` | ID, Type, Description, Civilopedia, Strategy, Help, ThemingBonusHelp, Quote, GoldMaintenance, Sellable, MutuallyExclusiveGroup, TeamShare, Water, River, FreshWater, Lake, Mountain, NearbyMountainRequired, Hill, Flat, FoundsReligion, IsReligious, BorderObstacle, PlayerBorderObstacle, Capital, GoldenAge, MapCentering, NeverCapture, NukeImmune, AllowsWaterRoutes, ExtraLuxuries, DiplomaticVoting, AffectSpiesNow, NullifyInfluenceModifier, Cost, FaithCost, GoldCost, LeagueCost, UnlockedByBelief, UnlockedByLeague, HolyCity, NumCityCostMod, HurryCostModifier, MinAreaSize, ConquestProb, CitiesPrereq, LevelPrereq, CultureRateModifier, GlobalCultureRateModifier, GreatPeopleRateModifier, GlobalGreatPeopleRateModifier, GreatGeneralRateModifier, GreatPersonExpendGold, GoldenAgeModifier, UnitUpgradeCostMod, Experience, GlobalExperience, FoodKept, Airlift, AirModifier, NukeModifier, NukeExplosionRand, HealRateChange, Happiness, UnmoddedHappiness, UnhappinessModifier, HappinessPerCity, HappinessPerXPolicies, CityCountUnhappinessMod, NoOccupiedUnhappiness, WorkerSpeedModifier, MilitaryProductionModifier, SpaceProductionModifier, GlobalSpaceProductionModifier, BuildingProductionModifier, WonderProductionModifier, CityConnectionTradeRouteModifier, CapturePlunderModifier, PolicyCostModifier, PlotCultureCostModifier, GlobalPlotCultureCostModifier, PlotBuyCostModifier, GlobalPlotBuyCostModifier, GlobalPopulationChange, TechShare, FreeTechs, FreePolicies, FreeGreatPeople, MedianTechPercentChange, Gold, AllowsRangeStrike, Espionage, AllowsFoodTradeRoutes, AllowsProductionTradeRoutes, Defense, ExtraCityHitPoints, GlobalDefenseMod, MinorFriendshipChange, VictoryPoints, ExtraMissionarySpreads, ReligiousPressureModifier, EspionageModifier, GlobalEspionageModifier, ExtraSpies, SpyRankChange, InstantSpyRankChange, TradeRouteRecipientBonus, TradeRouteTargetBonus, NumTradeRouteBonus, LandmarksTourismPercent, InstantMilitaryIncrease, GreatWorksTourismModifier, XBuiltTriggersIdeologyChoice, TradeRouteSeaDistanceModifier, TradeRouteSeaGoldBonus, TradeRouteLandDistanceModifier, TradeRouteLandGoldBonus, CityStateTradeRouteProductionModifier, GreatScientistBeakerModifier, BuildingClass, ArtDefineTag, NearbyTerrainRequired, ProhibitedCityTerrain, VictoryPrereq, FreeStartEra, MaxStartEra, ObsoleteTech, EnhancedYieldTech, TechEnhancedTourism, FreeBuilding, FreeBuildingThisCity, FreePromotion, TrainedFreePromotion, FreePromotionRemoved, ReplacementBuildingClass, PrereqTech, PolicyBranchType, SpecialistType, SpecialistCount, GreatWorkSlotType, FreeGreatWork, GreatWorkCount, SpecialistExtraCulture, GreatPeopleRateChange, ExtraLeagueVotes, CityWall, DisplayPosition, PortraitIndex, WonderSplashImage, WonderSplashAnchor, WonderSplashAudio, IconAtlas, ArtInfoCulturalVariation, ArtInfoEraVariation, ArtInfoRandomVariation, CityStateTradeRouteGoldModifier, FreeFlatFaith, LocalPopulationChange, MaliTreasury, TourismPerMountain, GarrisonStrengthBonus, GarrisonMaintenceFree, FreeGreatWorkCount, ExcessGrowth, MilitaryProductionMod, GreatWorkHappiness, GreatWorkMilitaryProductionModifier, FirstPurchaseDiscount |
| `Builds` | ID, Type, Description, Help, DisabledHelp, Recommendation, HotKey, HotKeyAlt, HotKeyPriority, HotKeyPriorityAlt, OrderPriority, AltDown, AltDownAlt, ShiftDown, ShiftDownAlt, CtrlDown, CtrlDownAlt, Time, Cost, CostIncreasePerImprovement, Kill, Repair, RemoveRoute, Water, CanBeEmbarked, PrereqTech, ImprovementType, RouteType, EntityEvent, IconIndex, IconAtlas, ShowInPedia, ShowInTechTree, SpecificCivRequired, CivilizationType, RemoveWaterCrossing |
| `Calendars` | ID, Type, Description |
| `CitySizes` | ID, Type |
| `CitySpecializations` | ID, Type, YieldType -> Yields(Type), Subtype, MustBeCoastal, IsWonder, IsDefault, IsOperationUnitProvider |
| `CivilianAttackPriorities` | ID, Type |
| `Civilizations` | ID, Type, Description, Civilopedia, CivilopediaTag, Strategy, Playable, AIPlayable, ShortDescription, Adjective, DefaultPlayerColor, ArtDefineTag, ArtStyleType, ArtStyleSuffix, ArtStylePrefix, DerivativeCiv, PortraitIndex, IconAtlas, AlphaIconAtlas, IconString, MapImage, DawnOfManQuote, DawnOfManImage, DawnOfManAudio, PackageID, SoundtrackTag |
| `Climates` | ID, Type, Description, DesertPercentChange, JungleLatitude, HillRange, MountainPercent, SnowLatitudeChange, TundraLatitudeChange, GrassLatitudeChange, DesertBottomLatitudeChange, DesertTopLatitudeChange, IceLatitude, RandIceLatitude |
| `Colors` | ID, Type, Red, Green, Blue, Alpha |
| `Commands` | ID, Type, Description, Help, DisabledHelp, HotKey, HotKeyAlt, HotKeyPriority, HotKeyPriorityAlt, OrderPriority, AltDown, AltDownAlt, ShiftDown, ShiftDownAlt, CtrlDown, CtrlDownAlt, Visible, All, ConfirmCommand, Automate, IconIndex, IconAtlas |
| `Concepts` | ID, Type, Topic, Description, Summary, AdvisorQuestion, Advisor, CivilopediaPage, CivilopediaPageText, CivilopediaHeaderType, InsertAfter, InsertBefore |
| `Contacts` | ID, Type |
| `Controls` | ID, Type, Description, Help, DisabledHelp, Button, HotKey, HotKeyAlt, HotKeyPriority, HotKeyPriorityAlt, AltDown, AltDownAlt, ShiftDown, ShiftDownAlt, CtrlDown, CtrlDownAlt |
| `Cursors` | ID, Type, CursorPath |
| `DenialInfos` | ID, Type, Description |
| `Domains` | ID, Type, Description |
| `EmphasizeInfos` | ID, Type, Description, Strategy, AvoidGrowth, GreatPeople |
| `EntityEvents` | ID, Type, UpdateFormation |
| `Eras` | ID, Type, Description, ShortDescription, Abbreviation, ArtPrefix, Strategy, NoGoodies, NoBarbUnits, NoReligion, FirstSoundtrackFirst, ResearchAgreementCost, EmbarkedUnitDefense, StartingUnitMultiplier, StartingDefenseUnits, StartingWorkerUnits, StartingExploreUnits, StartingGold, StartingCulture, FreePopulation, LaterEraBuildingConstructMod, StartPercent, BuildingMaintenancePercent, GrowthPercent, TrainPercent, ConstructPercent, CreatePercent, ResearchPercent, BuildPercent, ImprovementPercent, GreatPeoplePercent, CulturePercent, TradeRouteFoodBonusTimes100, TradeRouteProductionBonusTimes100, EventChancePerTurn, SpiesGrantedForPlayer, SpiesGrantedForEveryone, FaithCostMultiplier, DiploEmphasisReligion, DiploEmphasisLatePolicies, LeaguePercent, WarmongerPercent, SoundtrackSpace, CityBombardEffectTag, AudioUnitVictoryScript, AudioUnitDefeatScript, CityArtType |
| `FakeFeatures` | ID, Type, Description, Civilopedia, ArtDefineTag, StartingLocationWeight, Movement, SeeThrough, Defense, InfluenceCost, AppearanceProbability, DisappearanceProbability, Growth, GrowthTerrainType, TurnDamage, YieldNotAdditive, NoCoast, NoRiver, NoAdjacent, RequiresFlatlands, RequiresRiver, AddsFreshWater, Impassable, NoCity, NoImprovement, VisibleAlways, NukeImmune, NaturalWonder, Rough, WorldSoundscapeAudioScript, EffectType, EffectProbability, EffectTypeTag, AdvancedStartRemoveCost, PortraitIndex, IconAtlas |
| `Features` | ID, Type, Description, Civilopedia, Help, ArtDefineTag, StartingLocationWeight, Movement, SeeThrough, Defense, InfluenceCost, AppearanceProbability, DisappearanceProbability, Growth, GrowthTerrainType, TurnDamage, AdjacentUnitFreePromotion, FirstFinderGold, InBorderHappiness, OccurrenceFrequency, YieldNotAdditive, NoCoast, NoRiver, NoAdjacent, RequiresFlatlands, RequiresRiver, AddsFreshWater, Impassable, NoCity, NoImprovement, VisibleAlways, NukeImmune, NaturalWonder, Rough, WorldSoundscapeAudioScript, EffectType, EffectProbability, EffectTypeTag, AdvancedStartRemoveCost, PortraitIndex, IconAtlas |
| `Flavors` | ID, Type |
| `GameOptions` | ID, Type, Description, Help, Default, Visible, SupportsSinglePlayer, SupportsMultiplayer, NoDestructiveRecaptureTurns, NoDestructiveRecaptureObsoleteEra |
| `GameSpeeds` | ID, Type, Description, Help, DealDuration, GrowthPercent, TrainPercent, ConstructPercent, CreatePercent, ResearchPercent, GoldPercent, GoldGiftMod, BuildPercent, ImprovementPercent, GreatPeoplePercent, CulturePercent, FaithPercent, BarbPercent, FeatureProductionPercent, UnitDiscoverPercent, UnitHurryPercent, UnitTradePercent, GoldenAgePercent, HurryPercent, InflationPercent, InflationOffset, ReligiousPressureAdjacentCity, VictoryDelayPercent, MinorCivElectionFreqMod, OpinionDurationPercent, SpyRatePercent, PeaceDealDuration, RelationshipDuration, LeaguePercent, PortraitIndex, IconAtlas |
| `GoodyHuts` | ID, Type, Description, ChooseDescription, Sound, Gold, NumGoldRandRolls, GoldRandAmount, MapOffset, MapRange, MapProb, Experience, Healing, DamagePrereq, Population, Culture, Faith, ProphetPercent, RevealNearbyBarbariansRange, Tech, RevealUnknownResource, UpgradeUnit, PantheonFaith, Bad, UnitClass, BarbarianUnitClass, BarbarianUnitProb, MinBarbarians, FoodMin, FoodMax, FaithMin, FaithMax, BeforeTurn, AfterTurn, TileGrowths, RandomImprovement, CityStateInfluence, FreePromotion, IsOncePerGame, IncreasePerPop, ExcludeUnitClass, ReligionFaith |
| `GreatWorkArtifactClasses` | ID, Type, Value |
| `GreatWorkClasses` | ID, Type, SlotType |
| `GreatWorkSlots` | ID, Type, SlotsToolTipText, EmptyToolTipText, FilledIcon, EmptyIcon |
| `GreatWorks` | ID, Type, Description, GreatWorkClassType, ArtifactClassType, EraType, Image, Audio, Quote, ArchaeologyOnly |
| `HandicapInfos` | ID, Type, Description, Help, StartingLocPercent, AdvancedStartPointsMod, StartingPolicyPoints, HappinessDefault, ExtraHappinessPerLuxury, NumCitiesUnhappinessMod, PopulationUnhappinessMod, Gold, GoldFreeUnits, ProductionFreeUnits, ProductionFreeUnitsPerCity, ProductionFreeUnitsPopulationPercent, RouteCostPercent, UnitCostPercent, BuildingCostPercent, ResearchPercent, PolicyPercent, ImprovementCostPercent, CityProductionNumOptionsConsidered, TechNumOptionsConsidered, PolicyNumOptionsConsidered, InflationPercent, FreeCulturePerTurn, AttitudeChange, NoTechTradeModifier, TechTradeKnownModifier, BarbCampGold, BarbSpawnMod, BarbarianBonus, AIBarbarianBonus, EarliestBarbarianReleaseTurn, BarbarianLandTargetRange, BarbarianSeaTargetRange, StartingDefenseUnits, StartingWorkerUnits, StartingExploreUnits, AIStartingUnitMultiplier, AIStartingDefenseUnits, AIStartingWorkerUnits, AIStartingExploreUnits, AIDeclareWarProb, AIWorkRateModifier, AIUnhappinessPercent, AIGrowthPercent, AITrainPercent, AIWorldTrainPercent, AIConstructPercent, AIWorldConstructPercent, AICreatePercent, AIWorldCreatePercent, AIBuildingCostPercent, AIUnitCostPercent, AIUnitSupplyPercent, AIUnitUpgradePercent, AIInflationPercent, AIPerEraModifier, AIAdvancedStartPercent, AIFreeXP, AIFreeXPPercent, PortraitIndex, IconAtlas |
| `HurryInfos` | ID, Type, Description, PolicyPrereq, GoldPerProduction, ProductionPerPopulation, GoldPerBeaker, GoldPerCulture |
| `Improvements` | ID, Type, Description, Civilopedia, Help, ArtDefineTag, WorldSoundscapeAudioScript, ImprovementPillage, ImprovementUpgrade, SpecificCivRequired, CivilizationType, HillsMakesValid, FreshWaterMakesValid, RiverSideMakesValid, NoFreshWater, RequiresFlatlands, RequiresFlatlandsOrFreshWater, RequiresFeature, RequiresImprovement, RemovesResource, PromptWhenComplete, Coastal, WaterAdjacencyMakesValid, Water, DestroyedWhenPillaged, DisplacePillager, BuildableOnResources, BarbarianCamp, Goody, Permanent, OutsideBorders, InAdjacentFriendly, IgnoreOwnership, OnlyCityStateTerritory, GraphicalOnly, CreatedByGreatPerson, NoTwoAdjacent, AdjacentLuxury, AllowsWalkWater, ActsAsRoute, ActsAsRouteTech -> Technologies(Type), ActsAsRailroadTech -> Technologies(Type), StackedDomainDefensePenalty, AllowsSailLand, CultureAdjacentSameType, TilesPerGoody, GoodyRange, FeatureGrowth, UpgradeTime, RiverSideUpgradeMod, CoastalLandUpgradeMod, HillsUpgradeMod, FreshWaterUpgradeMod, DefenseModifier, DefenseModifierGlobal, NearbyEnemyDamage, PillageGold, ResourceExtractionMod, LuxuryCopiesSiphonedFromMinor, GoldMaintenance, CultureBombRadius, CultureBombRadiusNeutral, RequiresXAdjacentLand, AdjacentCityMakesValid, FreshWaterSource, PortraitIndex, IconAtlas, IconString |
| `InterfaceModes` | ID, Type, Description, Help, DisabledHelp, CursorType, Mission, HotKey, HotKeyAlt, HotKeyPriority, HotKeyPriorityAlt, OrderPriority, AltDown, AltDownAlt, ShiftDown, ShiftDownAlt, CtrlDown, CtrlDownAlt, Visible, GotoPlot, HighlightPlot, SelectType, SelectAll, IconIndex, IconAtlas |
| `InvisibleInfos` | ID, Type, Description |
| `Leaders` | ID, Type, Description, Civilopedia, CivilopediaTag, ArtDefineTag, VictoryCompetitiveness, WonderCompetitiveness, MinorCivCompetitiveness, Boldness, DiploBalance, WarmongerHate, WorkAgainstWillingness, WorkWithWillingness, DenounceWillingness, DoFWillingness, Loyalty, Neediness, Forgiveness, Chattiness, Meanness, PortraitIndex, IconAtlas, PackageID |
| `LeagueNames` | ID, Type, NameKey |
| `LeagueProjectRewards` | ID, Type, Description, Help, Building, Happiness, FreeSocialPolicies, CultureBonusTurns, TourismBonusTurns, GoldenAgePoints, CityStateInfluenceBoost, BaseBeakersTurnsToCount, FreeUnitClass |
| `LeagueProjects` | ID, Type, Description, Help, ProjectSplashImage, Process, CostPerPlayer, RewardTier1, RewardTier2, RewardTier3, PortraitIndex, IconAtlas |
| `LeagueSpecialSessions` | ID, Type, Description, Help, SessionSplashImage, EraTrigger, ImmediateProposal, RecurringProposal, TurnsBetweenSessions, CivDelegates, HostDelegates, CityStateDelegates, UnitedNations |
| `MPProposals` | ID, Type, Description |
| `MajorCivApproachTypes` | ID, Type |
| `MinorCivApproachTypes` | ID, Type |
| `MinorCivTraits` | ID, Type, Description, TraitIcon, TraitTitleIcon, BackgroundImage |
| `MinorCivilizations` | ID, Type, Description, Civilopedia, ShortDescription, Adjective, ArtDefineTag, DefaultPlayerColor, ArtStyleType, ArtStyleSuffix, ArtStylePrefix, MinorCivTrait |
| `Minor_Civ_Personalities` | ID, Type, Description -> Language_en_US(Tag), Help -> Language_en_US(Tag), FriendshipDropPerTurn, GlobalQuestRandTurnsMultiplier, PersonalQuestRandTurnsMultiplier, BullyScoreModifier, BlocksKillCityStateQuest, HostileOnlyBullyQuestTarget, AIGiftWeightModifier, Disabled, FriendshipDecayModifierPercent, FriendshipRecoveryModifierPercent, SharedReligionDecayRecoveryModifierPercent, DifferentReligionDecayRecoveryModifierPercent, QuestInfluenceModifierPercent, StripPersonalityBonusesIfAttackedMinor, FirstMeetGoldModifier, OtherMeetGoldModifier, TradeRouteGoldModifierPercent, GoldGiftInfluenceModifierPercent, TributeGoldModifierPercent, NoGifts, BlocksPledgeToProtect, BlocksTribute, BlocksQuests, BlocksWarDeclarationPenalty, NeverAlliedWarSupport, UnitSpawnModifierPercent, SpawnNavalUnits, RequiredMinorCivTrait -> MinorCivTraits(Type), ForbiddenMinorCivTrait -> MinorCivTraits(Type), RequiresCoastal, MaxGlobalCount, MaxGlobalCountDivisor, TransformsAtEra -> Eras(Type), ReligionSpreadInfluenceBurst, IgnoreBulliedForGoldQuest |
| `Missions` | ID, Type, Description, Help, DisabledHelp, HotKey, HotKeyAlt, HotKeyPriority, HotKeyPriorityAlt, OrderPriority, AltDown, AltDownAlt, ShiftDown, ShiftDownAlt, CtrlDown, CtrlDownAlt, Visible, Waypoint, Time, Target, Build, Sound, EntityEventType, IconIndex, IconAtlas |
| `Months` | ID, Type, Description |
| `MultiUnitFormations` | ID, Type, Description, Name, RequiresNavalUnitConsistency |
| `MultiUnitPositions` | ID, Type, Description, Name |
| `MultiplayerOptions` | ID, Type, Description, Help, Default |
| `PlayerColors` | ID, Type, PrimaryColor, SecondaryColor, TextColor |
| `PlayerOptions` | ID, Type, Description, Help, Default |
| `Policies` | ID, Type, Description, Civilopedia, Strategy, Help, PolicyBranchType, NumExtraBranches, CultureCost, GridX, GridY, Level, PolicyCostModifier, CulturePerCity, CulturePerWonder, CultureWonderMultiplier, CulturePerTechResearched, CultureImprovementChange, CultureFromKills, CultureFromBarbarianKills, GoldFromKills, EmbarkedExtraMoves, AttackBonusTurns, GoldenAgeTurns, GoldenAgeMeterMod, GoldenAgeDurationMod, NumFreeTechs, NumFreePolicies, NumFreeGreatPeople, MedianTechPercentChange, StrategicResourceMod, WonderProductionModifier, BuildingProductionModifier, GreatPeopleRateModifier, GreatGeneralRateModifier, GreatAdmiralRateModifier, GreatWriterRateModifier, GreatArtistRateModifier, GreatMusicianRateModifier, GreatMerchantRateModifier, GreatScientistRateModifier, DomesticGreatGeneralRateModifier, ExtraHappiness, ExtraHappinessPerCity, UnhappinessMod, CityCountUnhappinessMod, OccupiedPopulationUnhappinessMod, CapitalUnhappinessMod, FreeExperience, WorkerSpeedModifier, AllFeatureProduction, ImprovementCostModifier, ImprovementUpgradeRateModifier, SpecialistProductionModifier, SpecialistUpgradeModifier, MilitaryProductionModifier, BaseFreeUnits, BaseFreeMilitaryUnits, FreeUnitsPopulationPercent, FreeMilitaryUnitsPopulationPercent, HappinessPerGarrisonedUnit, CulturePerGarrisonedUnit, HappinessPerTradeRoute, HappinessPerXPopulation, ExtraHappinessPerLuxury, UnhappinessFromUnitsMod, NumExtraBuilders, PlotGoldCostMod, PlotCultureCostModifier, PlotCultureExponentModifier, NumCitiesPolicyCostDiscount, GarrisonedCityRangeStrikeModifier, UnitPurchaseCostModifier, BuildingPurchaseCostModifier, CityConnectionTradeRouteGoldModifier, TradeMissionGoldModifier, FaithCostModifier, CulturalPlunderMultiplier, StealTechSlowerModifier, StealTechFasterModifier, CatchSpiesModifier, GoldPerUnit, GoldPerMilitaryUnit, RouteGoldMaintenanceMod, BuildingGoldMaintenanceMod, UnitGoldMaintenanceMod, UnitSupplyMod, UnitUpgradeCostMod, CityStrengthMod, CityGrowthMod, CapitalGrowthMod, SettlerProductionModifier, CapitalSettlerProductionModifier, NewCityExtraPopulation, FreeFoodBox, HappyPerMilitaryUnit, MilitaryFoodProduction, HappinessToCulture, HappinessToScience, NumCitiesFreeCultureBuilding, NumCitiesFreeFoodBuilding, HalfSpecialistUnhappiness, HalfMoreSpecialistUnhappiness, HalfSpecialistFood, MaxConscript, UnitSightRangeChange, WoundedUnitDamageMod, BarbarianCombatBonus, AlwaysSeeBarbCamps, RevealAllCapitals, FreeSpecialist, ExpModifier, ExpInBorderModifier, MinorQuestFriendshipMod, MinorGoldFriendshipMod, MinorFriendshipMinimum, MinorFriendshipDecayMod, OtherPlayersMinorFriendshipDecayMod, CityStateUnitFrequencyModifier, CommonFoeTourismModifier, LessHappyTourismModifier, SharedIdeologyTourismModifier, LandTradeRouteGoldChange, SeaTradeRouteGoldChange, SharedIdeologyTradeGoldChange, RiggingElectionModifier, MilitaryUnitGiftExtraInfluence, ProtectedMinorPerTurnInfluence, AfraidMinorPerTurnInfluence, MinorBullyScoreModifier, CityStateTradeChange, ThemingBonusMultiplier, InternalTradeRouteYieldModifier, SharedReligionTourismModifier, TradeRouteTourismModifier, OpenBordersTourismModifier, MinorGreatPeopleAllies, MinorScienceAllies, MinorResourceBonus, GarrisonFreeMaintenance, GoldenAgeCultureBonusDisabled, SecondReligionPantheon, AddReformationBelief, EnablesSSPartHurry, EnablesSSPartPurchase, AbleToAnnexCityStates, OneShot, IncludesOneShotFreeUnits, WeLoveTheKing, FreeBuildingOnConquest, TechPrereq, PortraitIndex, IconAtlas, IconAtlasAchieved, ExtraTourismPerGreatWork, NumCitiesResearchCostDiscount, ScienceFromKills, ProductionFromGarrison, MinorMilitaryNumExtraUnitsToGift, CityStateBonusModifier, NumCitiesFreeAestheticsSchools, NumCitiesFreePietyGardens, TourismPerWonder, InternalTradeRouteGoldChange, ExtraTerritoryClaim, IdeologyPressureUnhappinessModifier, SpreadModifierOwnedCities, SpreadModifierUnownedCities, TourismPerCity, NumExtraSpies, NumExtraLeagueVotes, NumTradeRouteBonus, GlobalMoveChange, GlobalMoveChangeFriendly, GlobalMoveChangeEnemy, MinorBullyInfluenceReward, MinorBullyNoPenalty |
| `PolicyBranchTypes` | ID, Type, Description, Civilopedia, Strategy, Help, Title, EraPrereq, FreePolicy, FreeFinishingPolicy, FirstAdopterFreePolicies, SecondAdopterFreePolicies, PurchaseByLevel, LockedWithoutReligion, AIMutuallyExclusive, AIDelayNoReligion, AIDelayNoCulture, AIDelayNoCityStates, AIDelayNoScience |
| `Processes` | ID, Type, Description, Help, Strategy, TechPrereq, PortraitIndex, IconAtlas |
| `Projects` | ID, Type, Description, Civilopedia, Strategy, Help, Requirements, MaxGlobalInstances, MaxTeamInstances, Cost, NukeInterception, CultureBranchesRequired, TechShare, VictoryDelayPercent, Spaceship, Religious, AllowsNukes, MovieDefineTag, VictoryPrereq, TechPrereq, EveryoneSpecialUnit, CreateSound, AnyonePrereqProject, PortraitIndex, IconAtlas |
| `Regions` | ID, Type, Description |
| `Religions` | ID, Type, Description, Civilopedia, EarliestFoundDate, PortraitIndex, IconAtlas, IconString |
| `ReplayDataSets` | ID, Type, Name, Description |
| `ResolutionDecisions` | ID, Type, Description |
| `Resolutions` | ID, Type, Description, Help, VoterDecision, ProposerDecision, TechPrereqAnyMember, AutomaticProposal, UniqueType, NoProposalByPlayer, QuorumPercent, LeadersVoteBonusOnFail, DiplomaticVictory, ChangeLeagueHost, OneTimeGold, OneTimeGoldPercent, RaiseCityStateInfluenceToNeutral, LeagueProjectEnabled, GoldPerTurn, ResourceQuantity, EmbargoCityStates, EmbargoPlayer, NoResourceHappiness, UnitMaintenanceGoldPercent, MemberDiscoveredTechMod, CulturePerWonder, CulturePerNaturalWonder, NoTrainingNuclearWeapons, VotesForFollowingReligion, HolyCityTourism, ReligionSpreadStrengthMod, VotesForFollowingIdeology, OtherIdeologyRebellionMod, ArtsyGreatPersonRateMod, ScienceyGreatPersonRateMod, GreatPersonTileImprovementCulture, LandmarkCulture |
| `ResourceClasses` | ID, Type, UniqueRange |
| `Resources` | ID, Type, Description, Civilopedia, Help, ResourceClassType, ArtDefineTag, AltArtDefineTag, ArtDefineTagHeavy, AltArtDefineTagHeavy, TechReveal, PolicyReveal, TechCityTrade, TechObsolete, AIStopTradingEra, CivilizationType, Happiness, WonderProductionMod, WonderProductionModObsoleteEra, StartingResourceQuantity, AITradeModifier, AIObjective, PlacementOrder, ConstAppearance, MinAreaSize, MinLatitude, MaxLatitude, RandApp1, RandApp2, RandApp3, RandApp4, Player, TilesPer, MinLandPercent, Unique, GroupRange, GroupRand, ResourceUsage, PresentOnAllValidPlots, Area, Hills, Flatlands, NoRiverSide, Normalize, OnlyMinorCivs, IconString, PortraitIndex, IconAtlas, AmountMinor, AmountMajor, NoRegional, Special |
| `Routes` | ID, Type, Description, AdvancedStartCost, Value, Movement, FlatMovement, GoldMaintenance, Industrial, PortraitIndex, IconAtlas, Civilopedia |
| `SeaLevels` | ID, Type, Description, SeaLevelChange |
| `Seasons` | ID, Type, Description |
| `SmallAwards` | ID, Type, Description, Civilopedia, Notification, TeamNotification, NumVictoryPoints, NumCities, CityPopulation |
| `SpecialUnits` | ID, Type, Description, Valid, CityLoad |
| `Specialists` | ID, Type, Description, Help, Civilopedia, Strategy, GreatPeopleTitle, PortraitIndex, IconAtlas, Visible, Cost, Experience, GreatPeopleRateChange, CulturePerTurn, GreatPeopleUnitClass, IconString, GreatPersonIconString |
| `TacticalMoves` | ID, Type, OperationsCanRecruit, DominanceZoneMove, OffenseFlavorWeight, DefenseFlavorWeight, Priority |
| `Technologies` | ID, Type, Description, Civilopedia, Help, AIWeight, AITradeModifier, Cost, AdvancedStartCost, Era, FirstFreeUnitClass, FeatureProductionModifier, UnitFortificationModifier, UnitBaseHealModifier, WorkerSpeedModifier, FirstFreeTechs, EmbarkedMoveChange, EmbarkedSightChange, InternationalTradeRoutesChange, InfluenceSpreadModifier, ExtraVotesPerDiplomat, EndsGame, AllowsEmbarking, AllowsDefensiveEmbarking, EmbarkedAllWaterPassage, AllowsBarbarianBoats, Repeat, Trade, Disable, DisableTechSteal, GoodyTech, ExtraWaterSeeFrom, MapCentering, MapVisible, MapTrading, TechTrading, GoldTrading, AllowEmbassyTradingAllowed, OpenBordersTradingAllowed, DefensivePactTradingAllowed, ResearchAgreementTradingAllowed, TradeAgreementTradingAllowed, PermanentAllianceTradingAllowed, BridgeBuilding, WaterWork, TriggersArchaeologicalSites, AllowsWorldCongress, GridX, GridY, Quote, PortraitIndex, ScenarioTechButton, IconAtlas, AudioIntro, AudioIntroHeader, PolicyDiscountPercent, AllowsEmbarkingCivilian, AdditionalDelegates |
| `Terrains` | ID, Type, Description, Civilopedia, ArtDefineTag, Water, Impassable, Found, FoundCoast, FoundFreshWater, Movement, SeeFrom, SeeThrough, BuildModifier, Defense, InfluenceCost, Button, WorldSoundscapeAudioScript, GraphicalOnly, PortraitIndex, EffectTypeTag, IconAtlas |
| `TradeConnections` | ID, Type |
| `Trades` | ID, Type, Description, InitialPercent, AIWeightPercent |
| `Traits` | ID, Type, Description, ShortDescription, LevelExperienceModifier, GreatPeopleRateModifier, GreatScientistRateModifier, GreatGeneralRateModifier, GreatGeneralExtraBonus, GreatPersonGiftInfluence, MaxGlobalBuildingProductionModifier, MaxTeamBuildingProductionModifier, MaxPlayerBuildingProductionModifier, CityUnhappinessModifier, PopulationUnhappinessModifier, CityStateBonusModifier, CityStateFriendshipModifier, CityStateCombatModifier, LandBarbarianConversionPercent, LandBarbarianConversionExtraUnits, SeaBarbarianConversionPercent, LandUnitMaintenanceModifier, NavalUnitMaintenanceModifier, CapitalBuildingModifier, PlotBuyCostModifier, PlotCultureCostModifier, CultureFromKills, FaithFromKills, CityCultureBonus, CapitalThemingBonusModifier, PolicyCostModifier, CityConnectionTradeRouteChange, WonderProductionModifier, PlunderModifier, ImprovementMaintenanceModifier, GoldenAgeDurationModifier, GoldenAgeMoveChange, GoldenAgeCombatModifier, GoldenAgeTourismModifier, GoldenAgeGreatArtistRateModifier, GoldenAgeGreatMusicianRateModifier, GoldenAgeGreatWriterRateModifier, ExtraEmbarkMoves, NaturalWonderFirstFinderGold, NaturalWonderSubsequentFinderGold, NaturalWonderYieldModifier, NaturalWonderHappinessModifier, NearbyImprovementCombatBonus, NearbyImprovementBonusRange, CultureBuildingYieldChange, CombatBonusVsHigherTech, CombatBonusVsLargerCiv, RazeSpeedModifier, DOFGreatPersonModifier, LuxuryHappinessRetention, ExtraSpies, UnresearchedTechBonusFromKills, ExtraFoundedCityTerritoryClaimRange, FreeSocialPoliciesPerEra, NumTradeRoutesModifier, TradeRouteResourceModifier, UniqueLuxuryCities, UniqueLuxuryQuantity, WorkerSpeedModifier, AfraidMinorPerTurnInfluence, LandTradeRouteRangeBonus, TradeReligionModifier, TradeBuildingModifier, FightWellDamaged, MoveFriendlyWoodsAsRoad, FasterAlongRiver, FasterInHills, EmbarkedAllWater, EmbarkedToLandFlatCost, NoHillsImprovementMaintenance, TechBoostFromCapitalScienceBuildings, StaysAliveZeroCities, FaithFromUnimprovedForest, BonusReligiousBelief, AbleToAnnexCityStates, CrossesMountainsAfterGreatGeneral, MayaCalendarBonuses, NoAnnexing, TechFromCityConquer, UniqueLuxuryRequiresNewArea, RiverTradeRoad, AngerFreeIntrusionOfCityStates, FreeUnit, FreeUnitPrereqTech, CombatBonusImprovement, FreeBuilding, FreeBuildingOnConquest, YieldSettleUnit -> Units(Type), ObsoleteTech, PrereqTech, TradePartnerYieldFlatBonusPerEra, SeaTradeRoutesArePlunderImmune, ExtraHappinessPerLuxury, HappinessPerReligion, SciencePerGreatPersonBorn, FreeBuildingPrereqTech, CapitalFreeBuildingPrereqTech, FreeCapitalBuilding, NaturalWonderFirstFinderFaith, NaturalWonderSubsequentFinderFaith, NumTradeRouteBonus, MinorFriendshipMinimum, GreatEngineerRateModifier, GreatMerchantRateModifier, MinorBullyModifier, InternationalRouteGrowthModifier, LocalHappinessPerCity, GlobalHappinessPerCity, InternalTradeRouteYieldModifier, UnhappinessModifierForPuppetedCities, NumExtraLeagueVotes, FaithCostModifier, IdeologyPressureUnhappinessModifier, ForeignRelgionPressureModifier, SelfReligiousPressureModifier, HalfMoreSpecialistUnhappiness, ReligionEnhanceReformation, LandTradeRouteYieldBonus, FriendlyLandsCitizenMoveChange, CiviliansEmbarkOneMove, FirstProphetCostMod, EmbarkedUnitsFullStrength, CityStateUnitGiftExtraExperience, GreatGeneralSiegeBonus |
| `TurnTimers` | ID, Type, Description, BaseTime, CityResource, UnitResource, FirstTurnMultiplier |
| `UnitAIInfos` | ID, Type, Description |
| `UnitClasses` | ID, Type, Description, MaxGlobalInstances, MaxTeamInstances, MaxPlayerInstances, InstanceCostModifier, DefaultUnit -> Units(Type) |
| `UnitCombatInfos` | ID, Type, Description |
| `UnitPromotions` | ID, Type, Description, Help, DisabledHelp, Button, PortraitIndex, IconAtlas, HotKey, HotKeyAlt, HotKeyPriority, HotKeyPriorityAlt, OrderPriority, AltDown, AltDownAlt, ShiftDown, ShiftDownAlt, CtrlDown, CtrlDownAlt, Sound, CannotBeChosen, LostWithUpgrade, NotWithUpgrade, InstaHeal, Leader, Blitz, Amphib, River, EnemyRoute, RivalTerritory, MustSetUpToRangedAttack, RangedSupportFire, CanMoveAfterAttacking, AlwaysHeal, HealOutsideFriendly, HillsDoubleMove, RoughTerrainEndsTurn, IgnoreTerrainCost, HoveringUnit, FlatMovementCost, CanMoveImpassable, NoCapture, OnlyDefensive, NoDefensiveBonus, NukeImmune, HiddenNationality, AlwaysHostile, NoRevealMap, Recon, CanMoveAllTerrain, FreePillageMoves, AirSweepCapable, AllowsEmbarkation, EmbarkedAllWater, HealIfDestroyExcludesBarbarians, RangeAttackIgnoreLOS, CityAttackOnly, CaptureDefeatedEnemy, HealOnPillage, IgnoreGreatGeneralBenefit, IgnoreZOC, HasPostCombatPromotions, PostCombatPromotionsExclusive, RangedAttackModifier, InterceptionCombatModifier, InterceptionDefenseDamageModifier, AirSweepCombatModifier, ExtraAttacks, ExtraNavalMovement, VisibilityChange, MovesChange, MoveDiscountChange, RangeChange, InterceptChanceChange, NumInterceptionChange, EvasionChange, CargoChange, EnemyHealChange, NeutralHealChange, FriendlyHealChange, SameTileHealChange, AdjacentTileHealChange, EnemyDamageChance, NeutralDamageChance, EnemyDamage, NeutralDamage, CombatPercent, CityAttack, CityMovementPenalty, CityDefense, RangedDefenseMod, HillsAttack, HillsDefense, OpenAttack, OpenRangedAttackMod, OpenDefense, RoughAttack, RoughRangedAttackMod, RoughDefense, AttackFortifiedMod, AttackWoundedMod, FlankAttackModifier, NearbyEnemyCombatMod, NearbyEnemyCombatRange, UpgradeDiscount, ExperiencePercent, AdjacentMod, AttackMod, DefenseMod, DropRange, GreatGeneral, GreatAdmiral, GreatGeneralModifier, GreatGeneralReceivesMovement, GreatGeneralCombatModifier, FriendlyLandsModifier, FriendlyLandsAttackModifier, OutsideFriendlyLandsModifier, HPHealedIfDestroyEnemy, ExtraWithdrawal, EmbarkExtraVisibility, EmbarkDefenseModifier, CapitalDefenseModifier, CapitalDefenseFalloff, CityAttackPlunderModifier, ReligiousStrengthLossRivalTerritory, TradeMissionInfluenceModifier, TradeMissionGoldModifier, GoldenAgeValueFromKills, Sapper, HeavyCharge, LayerAnimationPath, TechPrereq, Invisible, SeeInvisible, PediaType, PediaEntry, GreatGeneralOnOrAdjacentConfersMovement, EmbarkedUnitReceivesMovement, LandUnitReceivesMovement, HeavyChargeDownhill, GiveDomain -> Domains(Type), CombatDifferentIdeology, PillageChange, PillageXPChange, PillageHealChange, NearbyWaterCombatModifier, AttackExtraMoves, KillRefreshMove, KillRefreshAttack, NoFortifyVsRanged |
| `Units` | ID, Type, Description, Civilopedia, Strategy, Help, Requirements, Combat, RangedCombat, Cost, FaithCost, RequiresFaithPurchaseEnabled, PurchaseOnly, MoveAfterPurchase, Moves, Immobile, Range, BaseSightRange, Class -> UnitClasses(Type), Special, Capture, CombatClass -> UnitCombatInfos(Type), Domain -> Domains(Type), CivilianAttackPriority, DefaultUnitAI, Food, NoBadGoodies, RivalTerritory, MilitarySupport, MilitaryProduction, Pillage, PillagePrereqTech, Found, FoundAbroad, CultureBombRadius, GoldenAgeTurns, FreePolicies, OneShotTourism, OneShotTourismPercentOthers, IgnoreBuildingDefense, PrereqResources, Mechanized, Suicide, CaptureWhileEmbarked, PrereqTech, ObsoleteTech, GoodyHutUpgradeUnitClass -> UnitClasses(Type), HurryCostModifier, AdvancedStartCost, MinAreaSize, AirInterceptRange, AirUnitCap, NukeDamageLevel, WorkRate, NumFreeTechs, BaseBeakersTurnsToCount, BaseCultureTurnsToCount, RushBuilding, BaseHurry, HurryMultiplier, BaseGold, NumGoldPerEra, SpreadReligion, RemoveHeresy, ReligionSpreads, ReligiousStrength, FoundReligion, RequiresEnhancedReligion, ProhibitsSpread, CanBuyCityState, CombatLimit, RangeAttackOnlyInDomain, RangeAttackIgnoreLOS, Trade, NumExoticGoods, Submerge, PolicyType -> Policies(Type), AnyIdeologyUnlock, RangedCombatLimit, XPValueAttack, XPValueDefense, SpecialCargo -> SpecialUnits(Type), DomainCargo -> Domains(Type), Conscription, ExtraMaintenanceCost, NoMaintenance, Unhappiness, UnitArtInfo, UnitArtInfoCulturalVariation, UnitArtInfoEraVariation, ProjectPrereq -> Projects(Type), SpaceshipProject -> Projects(Type), LeaderPromotion, LeaderExperience, DontShowYields, ShowInPedia, MoveRate, UnitFlagIconOffset, PortraitIndex, IconAtlas -> IconTextureAtlases(Atlas), UnitFlagAtlas -> IconTextureAtlases(Atlas), PopulationReq, SettlerCostModifier, LocalPopChange |
| `Victories` | ID, Type, Description, VictoryStatement, VictoryBackground, Civilopedia, WinsGame, TargetScore, EndScore, Conquest, Influential, DiploVote, Permanent, ReligionInAllCities, FindAllNaturalWonders, PopulationPercentLead, LandPercent, MinLandPercent, NumCultureCities, TotalCultureRatio, VictoryDelayTurns, VictoryMovie, CityCulture, Audio |
| `VoteSources` | ID, Type, Description, PopupText, SecretaryGeneralText, VoteInterval, FreeSpecialist, Policy |
| `Votes` | ID, Type, Description, PopulationThreshold, MinVoters, CityVoting, CivVoting, SecretaryGeneral, Victory, FreeTrade, NoNukes, DefensivePact, OpenBorders, ForcePeace, ForceNoTrade, ForceWar, AssignCity |
| `Worlds` | ID, Type, Description, Help, DefaultPlayers, DefaultMinorCivs, FogTilesPerBarbarianCamp, NumNaturalWonders, UnitNameModifier, TargetNumCities, NumFreeBuildingResources, BuildingClassPrereqModifier, MaxConscriptModifier, GridWidth, GridHeight, MaxActiveReligions, TerrainGrainChange, FeatureGrainChange, ResearchPercent, NumCitiesUnhappinessPercent, NumCitiesPolicyCostMod, NumCitiesTechCostMod, AdvancedStartPointsMod, EstimatedNumCities, PortraitIndex, IconAtlas |
| `Yields` | ID, Type, Description, IconString, HillsChange, MountainChange, LakeChange, CityChange, PopulationChangeOffset, PopulationChangeDivisor, MinCity, MinCityOnHillsAdjust, GoldenAgeYield, GoldenAgeYieldThreshold, GoldenAgeYieldMod, PlayerGoldenAgeYieldMod, PuppetYieldMod, AIWeightPercent |

## Object features and relationship values (253)

| Table | XML headers |
| --- | --- |
| `AICityStrategy_Flavors` | AICityStrategyType, FlavorType, Flavor |
| `AICityStrategy_PersonalityFlavorThresholdMods` | AICityStrategyType, FlavorType, Flavor |
| `AIEconomicStrategy_City_Flavors` | AIEconomicStrategyType, FlavorType, Flavor |
| `AIEconomicStrategy_PersonalityFlavorThresholdMods` | AIEconomicStrategyType, FlavorType, Flavor |
| `AIEconomicStrategy_Player_Flavors` | AIEconomicStrategyType, FlavorType, Flavor |
| `AIGrandStrategy_FlavorMods` | AIGrandStrategyType, FlavorType, Flavor |
| `AIGrandStrategy_Flavors` | AIGrandStrategyType, FlavorType, Flavor |
| `AIGrandStrategy_Yields` | AIGrandStrategyType, YieldType -> Yields(Type), Yield |
| `AIMilitaryStrategy_City_Flavors` | AIMilitaryStrategyType, FlavorType, Flavor |
| `AIMilitaryStrategy_PersonalityFlavorThresholdMods` | AIMilitaryStrategyType, FlavorType, Flavor |
| `AIMilitaryStrategy_Player_Flavors` | AIMilitaryStrategyType, FlavorType, Flavor |
| `AnimationPath_Entries` | AnimationPathType, Category, Operator, Parameter |
| `Belief_BuildingClassHappiness` | BeliefType -> Beliefs(Type), BuildingClassType -> BuildingClasses(Type), Happiness |
| `Belief_BuildingClassTourism` | BeliefType -> Beliefs(Type), BuildingClassType -> BuildingClasses(Type), Tourism |
| `Belief_BuildingClassYieldChanges` | BeliefType -> Beliefs(Type), BuildingClassType -> BuildingClasses(Type), YieldType -> Yields(Type), YieldChange |
| `Belief_CityYieldChanges` | BeliefType -> Beliefs(Type), YieldType -> Yields(Type), Yield |
| `Belief_FeatureYieldChanges` | BeliefType -> Beliefs(Type), FeatureType, YieldType -> Yields(Type), Yield |
| `Belief_HolyCityYieldChanges` | BeliefType -> Beliefs(Type), YieldType -> Yields(Type), Yield |
| `Belief_ImprovementYieldChanges` | BeliefType -> Beliefs(Type), ImprovementType, YieldType -> Yields(Type), Yield |
| `Belief_IncomingTradeConnectionYieldChanges` | BeliefType -> Beliefs(Type), TradeConnectionType -> TradeConnections(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldTimes100 |
| `Belief_MaxYieldModifierPerFollower` | BeliefType -> Beliefs(Type), YieldType -> Yields(Type), Max |
| `Belief_PlayerYieldModifier` | BeliefType -> Beliefs(Type), YieldType -> Yields(Type), PlayerYieldModifier |
| `Belief_ResourceHappiness` | BeliefType -> Beliefs(Type), ResourceType, HappinessChange |
| `Belief_ResourceQuantityModifiers` | BeliefType -> Beliefs(Type), ResourceType, ResourceQuantityModifier |
| `Belief_ResourceYieldChanges` | BeliefType -> Beliefs(Type), ResourceType, YieldType -> Yields(Type), Yield |
| `Belief_TerrainYieldChanges` | BeliefType -> Beliefs(Type), TerrainType, YieldType -> Yields(Type), Yield |
| `Belief_TradeConnectionOriginYieldChanges` | BeliefType -> Beliefs(Type), TradeConnectionType -> TradeConnections(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldTimes100 |
| `Belief_YieldChangeAnySpecialist` | BeliefType -> Beliefs(Type), YieldType -> Yields(Type), Yield |
| `Belief_YieldChangeNaturalWonder` | BeliefType -> Beliefs(Type), YieldType -> Yields(Type), Yield |
| `Belief_YieldChangePerFollowingCity` | BeliefType -> Beliefs(Type), YieldType -> Yields(Type), YieldPerFollowingCity, YieldPerForeignCity |
| `Belief_YieldChangePerXFollowers` | BeliefType -> Beliefs(Type), YieldType -> Yields(Type), YieldPerXFollowers, YieldPerXForeignFollowers |
| `Belief_YieldChangeTradeRoute` | BeliefType -> Beliefs(Type), YieldType -> Yields(Type), Yield |
| `Belief_YieldModifierNaturalWonder` | BeliefType -> Beliefs(Type), YieldType -> Yields(Type), Yield |
| `Beliefs_BuildingPurchaseFaithGold` | BeliefType -> Beliefs(Type), BuildingClassType -> BuildingClasses(Type), Cost, YieldType -> Yields(Type), IncrementalCostPerCity |
| `BuildFeatures` | BuildType, FeatureType, PrereqTech, Time, Production, Cost, Remove, Food |
| `Build_TechTimeChanges` | BuildType -> Builds(Type), TechType -> Technologies(Type), TimeChange |
| `BuildingClass_VictoryThresholds` | BuildingClassType -> BuildingClasses(Type), VictoryType -> Victories(Type), Threshold |
| `Building_AreaYieldModifiers` | BuildingType -> Buildings(Type), YieldType -> Yields(Type), Yield |
| `Building_BuildingClassHappiness` | BuildingType -> Buildings(Type), BuildingClassType -> BuildingClasses(Type), Happiness |
| `Building_BuildingClassYieldChanges` | BuildingType -> Buildings(Type), BuildingClassType -> BuildingClasses(Type), YieldType -> Yields(Type), YieldChange |
| `Building_DifferentLandMassYieldChanges` | BuildingType -> Buildings(Type), YieldType -> Yields(Type), Yield |
| `Building_DomainFreeExperiencePerGreatWork` | BuildingType -> Buildings(Type), DomainType -> Domains(Type), Experience |
| `Building_DomainFreeExperiences` | BuildingType -> Buildings(Type), DomainType -> Domains(Type), Experience |
| `Building_DomainProductionModifiers` | BuildingType, DomainType, Modifier |
| `Building_EraEnhancedYieldChanges` | BuildingType -> Buildings(Type), EraType -> Eras(Type), YieldType -> Yields(Type), Yield |
| `Building_FeatureYieldChanges` | BuildingType, FeatureType, YieldType -> Yields(Type), Yield |
| `Building_Flavors` | BuildingType, FlavorType, Flavor |
| `Building_FreeSpecialistCounts` | BuildingType, SpecialistType, Count |
| `Building_FreeUnits` | BuildingType, UnitType, NumUnits |
| `Building_GarrisonYieldChanges` | BuildingType -> Buildings(Type), YieldType -> Yields(Type), Yield |
| `Building_GlobalYieldModifiers` | BuildingType, YieldType -> Yields(Type), Yield |
| `Building_GreatPersonExpendedYields` | BuildingType -> Buildings(Type), YieldType -> Yields(Type), Yield |
| `Building_GreatWorkYieldChanges` | BuildingType -> Buildings(Type), GreatWorkClassType -> GreatWorkClasses(Type), YieldType -> Yields(Type), YieldChange, HoldingYield |
| `Building_HurryModifiers` | BuildingType, HurryType, HurryCostModifier |
| `Building_ImprovementYieldChanges` | BuildingType -> Buildings(Type), ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Building_ImprovementYieldChangesGlobal` | BuildingType -> Buildings(Type), ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Building_IncomingTradeConnectionYieldChanges` | BuildingType -> Buildings(Type), TradeConnectionType -> TradeConnections(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldTimes100 |
| `Building_LakePlotYieldChanges` | BuildingType, YieldType -> Yields(Type), Yield |
| `Building_LocalResourceYieldChanges` | BuildingType -> Buildings(Type), ResourceType -> Resources(Type), YieldType -> Yields(Type), Yield |
| `Building_NearbyTerrainFreeYields` | BuildingType -> Buildings(Type), TerrainType -> Terrains(Type), YieldType -> Yields(Type), Radius, MinTerrainRequired, RequiresOwner, Yield |
| `Building_PrereqBuildingClasses` | BuildingType, BuildingClassType -> BuildingClasses(Type), NumBuildingNeeded |
| `Building_ResourceClassYieldChanges` | BuildingType -> Buildings(Type), ResourceClassType -> ResourceClasses(Type), YieldType -> Yields(Type), Yield |
| `Building_ResourceCultureChanges` | BuildingType, ResourceType, CultureChange |
| `Building_ResourceFaithChanges` | BuildingType, ResourceType, FaithChange |
| `Building_ResourceQuantity` | BuildingType, ResourceType, Quantity |
| `Building_ResourceQuantityRequirements` | BuildingType, ResourceType, Cost |
| `Building_ResourceYieldChanges` | BuildingType, ResourceType, YieldType -> Yields(Type), Yield |
| `Building_ResourceYieldChangesGlobal` | BuildingType -> Buildings(Type), ResourceType -> Resources(Type), YieldType -> Yields(Type), Yield |
| `Building_ResourceYieldModifiers` | BuildingType, ResourceType, YieldType -> Yields(Type), Yield |
| `Building_RiverPlotYieldChanges` | BuildingType, YieldType -> Yields(Type), Yield |
| `Building_SameLandMassYieldChanges` | BuildingType -> Buildings(Type), YieldType -> Yields(Type), Yield |
| `Building_SeaPlotYieldChanges` | BuildingType -> Buildings(Type), YieldType -> Yields(Type), Yield |
| `Building_SeaResourceYieldChanges` | BuildingType -> Buildings(Type), YieldType -> Yields(Type), Yield |
| `Building_SpecialistYieldChanges` | BuildingType -> Buildings(Type), SpecialistType -> Specialists(Type), YieldType -> Yields(Type), Yield |
| `Building_TechEnhancedYieldChanges` | BuildingType -> Buildings(Type), YieldType -> Yields(Type), Yield |
| `Building_TerrainYieldChanges` | BuildingType, TerrainType, YieldType -> Yields(Type), Yield |
| `Building_ThemingBonuses` | BuildingType, Description, Bonus, SameEra, UniqueEras, MustBeArt, MustBeArtifact, MustBeEqualArtArtifact, RequiresOwner, RequiresAnyButOwner, RequiresSamePlayer, RequiresUniquePlayers, AIPriority |
| `Building_TradeConnectionDestinationYieldChanges` | BuildingType -> Buildings(Type), TradeConnectionType -> TradeConnections(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldTimes100 |
| `Building_TradeConnectionOriginYieldChanges` | BuildingType -> Buildings(Type), TradeConnectionType -> TradeConnections(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldTimes100 |
| `Building_UnitCombatExtraProduction` | BuildingType -> Buildings(Type), UnitCombatType -> UnitCombatInfos(Type), ExtraProduction |
| `Building_UnitCombatFreeExperiences` | BuildingType, UnitCombatType -> UnitCombatInfos(Type), Experience |
| `Building_UnitCombatProductionCostModifiers` | BuildingType -> Buildings(Type), UnitCombatType -> UnitCombatInfos(Type), CostModifier |
| `Building_UnitCombatProductionModifiers` | BuildingType, UnitCombatType -> UnitCombatInfos(Type), Modifier |
| `Building_YieldChanges` | BuildingType, YieldType -> Yields(Type), Yield |
| `Building_YieldChangesPerPop` | BuildingType, YieldType -> Yields(Type), Yield |
| `Building_YieldChangesPerReligion` | BuildingType, YieldType -> Yields(Type), Yield |
| `Building_YieldModifiers` | BuildingType, YieldType -> Yields(Type), Yield |
| `CitySpecialization_Flavors` | CitySpecializationType, FlavorType, Flavor |
| `CitySpecialization_TargetYields` | CitySpecializationType, YieldType -> Yields(Type), Yield |
| `Civilization_CityNames` | CivilizationType, CityName |
| `Civilization_FreeUnits` | CivilizationType, UnitClassType, UnitAIType, Count |
| `Civilization_SpyNames` | CivilizationType, SpyName |
| `Civilization_Start_Along_Ocean` | CivilizationType, StartAlongOcean |
| `Civilization_Start_Along_River` | CivilizationType, StartAlongRiver |
| `Civilization_Start_Place_First_Along_Ocean` | CivilizationType, PlaceFirst |
| `EmphasizeInfo_Yields` | EmphasizeType, YieldType -> Yields(Type), Yield |
| `Era_CitySoundscapes` | EraType, CitySizeType, SoundscapeScript |
| `Era_NewEraVOs` | EraType, VOScript |
| `Era_Soundtracks` | EraType, SoundTrack |
| `Feature_HillsYieldChanges` | FeatureType, YieldType -> Yields(Type), Yield |
| `Feature_MountainYieldChanges` | FeatureType, YieldType -> Yields(Type), Yield |
| `Feature_RiverYieldChanges` | FeatureType, YieldType -> Yields(Type), Yield |
| `Feature_YieldChanges` | FeatureType, YieldType -> Yields(Type), Yield |
| `GameSpeed_Turns` | GameSpeedType, MonthIncrement, TurnsPerIncrement |
| `GreatWorkClasses_Yields` | GreatWorkClassType -> GreatWorkClasses(Type), YieldType -> Yields(Type), Yield |
| `HistoricRankings` | ID, HistoricLeader, LeaderQuote, LeaderScore |
| `Improvement_AdjacencyYield` | ImprovementType -> Improvements(Type), OtherImprovementType -> Improvements(Type), Amount, YieldType -> Yields(Type), Yield |
| `Improvement_AdjacencyYieldCivilization` | ImprovementType -> Improvements(Type), OtherImprovementType -> Improvements(Type), CivilizationType -> Civilizations(Type), Amount, YieldType -> Yields(Type), Yield |
| `Improvement_AdjacentCityYields` | ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Improvement_AdjacentMountainYieldChanges` | ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Improvement_CoastalLandYields` | ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Improvement_EraYieldChanges` | ImprovementType -> Improvements(Type), EraType -> Eras(Type), YieldType -> Yields(Type), Yield |
| `Improvement_Flavors` | ImprovementType -> Improvements(Type), FlavorType, Flavor |
| `Improvement_FreshWaterYields` | ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Improvement_HillsYields` | ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Improvement_PrereqNatureYields` | ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Improvement_ResourceType_Yields` | ImprovementType -> Improvements(Type), ResourceType -> Resources(Type), YieldType -> Yields(Type), Yield |
| `Improvement_ResourceTypes` | ImprovementType -> Improvements(Type), ResourceType -> Resources(Type), ResourceMakesValid, ResourceTrade, DiscoveryRand, QuantityRequirement |
| `Improvement_RiverSideYields` | ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Improvement_RouteYieldChanges` | ImprovementType -> Improvements(Type), RouteType -> Routes(Type), YieldType -> Yields(Type), Yield |
| `Improvement_TechFreshWaterYieldChanges` | ImprovementType -> Improvements(Type), TechType -> Technologies(Type), YieldType -> Yields(Type), Yield |
| `Improvement_TechNoFreshWaterYieldChanges` | ImprovementType -> Improvements(Type), TechType -> Technologies(Type), YieldType -> Yields(Type), Yield |
| `Improvement_TechYieldChanges` | ImprovementType -> Improvements(Type), TechType -> Technologies(Type), YieldType -> Yields(Type), Yield |
| `Improvement_YieldPerEra` | ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Improvement_Yields` | ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Leader_Flavors` | LeaderType, FlavorType, Flavor |
| `Leader_MajorCivApproachBiases` | LeaderType, MajorCivApproachType, Bias |
| `Leader_MinorCivApproachBiases` | LeaderType, MinorCivApproachType, Bias |
| `MinorCivTraits_Status` | Type, StatusIcon, PositiveStatusMeter, NegativeStatusMeter, StatusMeterIconAtlasIndex |
| `MinorCivilization_CityNames` | MinorCivType, CityName |
| `MinorCivilization_Flavors` | MinorCivType, FlavorType, Flavor |
| `Minor_Civ_Personality_Flavors` | ID, PersonalityType -> Minor_Civ_Personalities(Type), FlavorType -> Flavors(Type), Flavor |
| `Minor_Civ_Personality_QuestWeights` | ID, PersonalityType -> Minor_Civ_Personalities(Type), QuestType, WeightMultiplier |
| `MultiUnitFormation_SlotEntries` | MultiUnitFormationType, PrimaryUnitType, SecondaryUnitType, MultiUnitPositionType, RequiredSlot |
| `Notifications` | ID, NotificationType, Welcomeness, Urgent |
| `Policy_BuildingClassCultureChanges` | PolicyType, BuildingClassType -> BuildingClasses(Type), CultureChange |
| `Policy_BuildingClassHappiness` | PolicyType, BuildingClassType -> BuildingClasses(Type), Happiness |
| `Policy_BuildingClassProductionModifiers` | PolicyType, BuildingClassType -> BuildingClasses(Type), ProductionModifier |
| `Policy_BuildingClassYieldChanges` | PolicyType -> Policies(Type), BuildingClassType -> BuildingClasses(Type), YieldType -> Yields(Type), YieldChange |
| `Policy_BuildingClassYieldModifiers` | PolicyType -> Policies(Type), BuildingClassType -> BuildingClasses(Type), YieldType -> Yields(Type), YieldMod |
| `Policy_CapitalYieldChanges` | PolicyType -> Policies(Type), YieldType -> Yields(Type), Yield |
| `Policy_CapitalYieldModifiers` | PolicyType -> Policies(Type), YieldType -> Yields(Type), Yield |
| `Policy_CapitalYieldPerPopChanges` | PolicyType -> Policies(Type), YieldType -> Yields(Type), Yield |
| `Policy_CityStateRelationshipYieldBonus` | PolicyType -> Policies(Type), EraType -> Eras(Type), YieldType -> Yields(Type), FriendYieldBonusTimes100, AllyYieldBonusTimes100 |
| `Policy_CityYieldChanges` | PolicyType -> Policies(Type), YieldType -> Yields(Type), Yield |
| `Policy_CoastalCityYieldChanges` | PolicyType -> Policies(Type), YieldType -> Yields(Type), Yield |
| `Policy_FeatureYieldChanges` | PolicyType -> Policies(Type), FeatureType -> Features(Type), YieldType -> Yields(Type), YieldChange, Unimproved, NoResource |
| `Policy_Flavors` | PolicyType -> Policies(Type), FlavorType, Flavor |
| `Policy_FreeItems` | PolicyType, SetType, MinItems, MaxItems |
| `Policy_FreeUnitClasses` | PolicyType, UnitClassType, Count |
| `Policy_GreatPersonImprovement_Adjacency_YieldBonus` | PolicyType -> Policies(Type), ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield |
| `Policy_GreatWorkYieldChanges` | PolicyType, YieldType -> Yields(Type), Yield |
| `Policy_HurryModifiers` | PolicyType, HurryType, HurryCostModifier |
| `Policy_ImprovementCultureChanges` | PolicyType, ImprovementType, CultureChange |
| `Policy_ImprovementYieldChanges` | PolicyType, ImprovementType, YieldType -> Yields(Type), Yield |
| `Policy_ResourceClassYieldChanges` | PolicyType -> Policies(Type), ResourceClassType, YieldType -> Yields(Type), YieldChange |
| `Policy_ResourceQuantity` | PolicyType -> Policies(Type), ResourceType -> Resources(Type), Quantity |
| `Policy_ResourceYieldChanges` | PolicyType -> Policies(Type), ResourceType -> Resources(Type), YieldType -> Yields(Type), YieldChange |
| `Policy_SpecialistExtraYields` | PolicyType, YieldType -> Yields(Type), Yield |
| `Policy_TerrainYieldChanges` | PolicyType -> Policies(Type), TerrainType -> Terrains(Type), YieldType -> Yields(Type), YieldChange, Unimproved, NoResource, ExcludeLakes |
| `Policy_TourismOnUnitCreation` | PolicyType, UnitClassType, Tourism |
| `Policy_TradeRouteYieldChanges` | PolicyType -> Policies(Type), TradeConnectionType -> TradeConnections(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldTimes100, CityStateOnly |
| `Policy_TradeRouteYieldModifiers` | PolicyType -> Policies(Type), TradeConnectionType -> TradeConnections(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldModifier |
| `Policy_UnitCombatFreeExperiences` | PolicyType, UnitCombatType -> UnitCombatInfos(Type), FreeExperience |
| `Policy_UnitCombatProductionModifiers` | PolicyType, UnitCombatType -> UnitCombatInfos(Type), ProductionModifier |
| `Policy_YieldFromKills` | PolicyType -> Policies(Type), YieldType -> Yields(Type), Yield, Max |
| `Policy_YieldModifiers` | PolicyType, YieldType -> Yields(Type), Yield |
| `Process_Flavors` | ProcessType, FlavorType, Flavor |
| `Process_ProductionYields` | ProcessType, YieldType -> Yields(Type), Yield |
| `Project_Flavors` | ProjectType, FlavorType, Flavor |
| `Project_Prereqs` | ProjectType -> Projects(Type), PrereqProjectType -> Projects(Type), AmountNeeded |
| `Project_ResourceQuantityRequirements` | ProjectType -> Projects(Type), ResourceType -> Resources(Type), Quantity |
| `Project_VictoryThresholds` | ProjectType -> Projects(Type), VictoryType -> Victories(Type), Threshold, MinThreshold |
| `Resource_BuildingProductionCostModifiersLocal` | ResourceType -> Resources(Type), RequiredEra -> Eras(Type), ObsoleteEra -> Eras(Type), CostModifier |
| `Resource_Flavors` | ResourceType, FlavorType, Flavor |
| `Resource_QuantityTypes` | ResourceType, Quantity |
| `Resource_TradeConnectionYieldBonus` | ResourceType -> Resources(Type), TradeConnectionType -> TradeConnections(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldTimes100 |
| `Resource_UnitCombatProductionCostModifiersLocal` | ResourceType -> Resources(Type), UnitCombatType -> UnitCombatInfos(Type), RequiredEra -> Eras(Type), ObsoleteEra -> Eras(Type), CostModifier |
| `Resource_YieldChanges` | ResourceType, YieldType -> Yields(Type), Yield |
| `Route_ResourceQuantityRequirements` | RouteType, ResourceType, Cost |
| `Route_TechMovementChanges` | RouteType, TechType, MovementChange |
| `Route_Yields` | RouteType, YieldType -> Yields(Type), Yield |
| `SpecialUnit_ProductionTraits` | SpecialUnitType, TraitType, Trait |
| `SpecialistFlavors` | SpecialistType, FlavorType, Flavor |
| `SpecialistYields` | SpecialistType, YieldType -> Yields(Type), Yield |
| `Technology_DomainExtraMoves` | TechType, DomainType, Moves |
| `Technology_Flavors` | TechType, FlavorType, Flavor |
| `Technology_TradeRouteDomainExtraRange` | TechType, DomainType, Range |
| `Terrain_HillsYieldChanges` | TerrainType, YieldType -> Yields(Type), Yield |
| `Terrain_MountainYieldChanges` | TerrainType, YieldType -> Yields(Type), Yield |
| `Terrain_RiverYieldChanges` | TerrainType, YieldType -> Yields(Type), Yield |
| `Terrain_Yields` | TerrainType, YieldType -> Yields(Type), Yield |
| `TradeConnections_BaseYieldEraBonus` | TradeConnectionType -> TradeConnections(Type), EraType -> Eras(Type), YieldType -> Yields(Type), OriginBonus, DestinationBonus |
| `TradeConnections_DomainYieldModifiers` | TradeConnectionType -> TradeConnections(Type), DomainType -> Yields(Type), YieldType -> Yields(Type), Modifier |
| `TradeConnections_Yields` | TradeConnectionType -> TradeConnections(Type), YieldType -> Yields(Type), OriginBaseValue, DestinationBaseValue |
| `Trait_AnySpecificSpecialistYieldChanges` | TraitType, SpecialistType, YieldType -> Yields(Type), Yield |
| `Trait_BuildCompleteTileClaimRange` | TraitType -> Traits(Type), ImprovementType -> Improvements(Type), ClaimRange, Steal |
| `Trait_BuildImprovementBuildTimeOverride` | TraitType -> Traits(Type), BuildType -> Builds(Type), Time, ResourceClassRequired -> ResourceClasses(Type) |
| `Trait_BuildingClassHappinessChanges` | TraitType, BuildingClassType -> BuildingClasses(Type), Happiness, GlobalHappiness |
| `Trait_BuildingClassProductionModifiers` | TraitType -> Traits(Type), BuildingClassType -> BuildingClasses(Type), ProductionModifier |
| `Trait_BuildingClassYieldChanges` | TraitType, BuildingClassType -> BuildingClasses(Type), YieldType -> Yields(Type), Yield |
| `Trait_BuildingCostOverride` | TraitType -> Traits(Type), BuildingType -> Buildings(Type), YieldType -> Yields(Type), Cost |
| `Trait_CapitalEraYieldChange` | TraitType -> Traits(Type), EraType -> Eras(Type), YieldType -> Yields(Type), YieldChange |
| `Trait_CapitalTechYieldChange` | TraitType -> Traits(Type), TechType -> Technologies(Type), YieldType -> Yields(Type), YieldChange |
| `Trait_CapitalYieldChange` | TraitType -> Traits(Type), YieldType -> Yields(Type), Yield |
| `Trait_CityEraYieldChange` | TraitType -> Traits(Type), EraType -> Eras(Type), YieldType -> Yields(Type), YieldChange |
| `Trait_CityTechYieldChange` | TraitType -> Traits(Type), TechType -> Technologies(Type), YieldType -> Yields(Type), YieldChange |
| `Trait_CityYieldChange` | TraitType -> Traits(Type), YieldType -> Yields(Type), Yield |
| `Trait_ExtraYieldThresholds` | TraitType -> Traits(Type), YieldType -> Yields(Type), Yield |
| `Trait_FeatureYieldChanges` | TraitType, FeatureType, YieldType -> Yields(Type), Yield, AllowImprovement |
| `Trait_FreeResourceCities` | TraitType -> Traits(Type), ResourceType -> Resources(Type), ResourceQuantity, TechType -> Technologies(Type), NumCities, City, Found, Tech, UniqueArea, ClaimPlot, ResourceGroup, Priority, CycleGroup |
| `Trait_FreeResourceCityYieldChanges` | TraitType -> Traits(Type), YieldType -> Yields(Type), Yield |
| `Trait_FreeResourceFirstXCities` | TraitType, ResourceType, ResourceQuantity, NumCities |
| `Trait_GoldenAgeYieldModifiers` | TraitType -> Traits(Type), YieldType -> Yields(Type), YieldModifier |
| `Trait_GoldenAgeYieldThresholdBonus` | TraitType -> Traits(Type), ThresholdYield -> Yields(Type), ThresholdAmount, RwdYield -> Yields(Type), RwdAmount |
| `Trait_GreatWorkYieldChanges` | TraitType -> Traits(Type), GreatWorkClassType -> GreatWorkClasses(Type), YieldType -> Yields(Type), YieldChange |
| `Trait_ImprovementYieldChanges` | TraitType -> Traits(Type), ImprovementType -> Improvements(Type), YieldType -> Yields(Type), Yield, FreshWaterYield, NonFreshWaterYield |
| `Trait_IncomingTradeConnectionYieldChange` | TraitType -> Traits(Type), TradeConnectionType -> TradeConnections(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldTimes100 |
| `Trait_MaintenanceModifierUnitCombats` | TraitType, UnitCombatType -> UnitCombatInfos(Type), MaintenanceModifier |
| `Trait_MovesChangeUnitCombats` | TraitType, UnitCombatType -> UnitCombatInfos(Type), MovesChange |
| `Trait_PuppetYieldModifiers` | TraitType, YieldType -> Yields(Type), Yield |
| `Trait_ResourceClassYieldChange` | TraitType, ResourceClassType, YieldType -> Yields(Type), Yield |
| `Trait_ResourceQuantityModifiers` | TraitType, ResourceType, ResourceQuantityModifier |
| `Trait_ResourceYieldChanges` | TraitType, ResourceType, YieldType -> Yields(Type), Yield |
| `Trait_RouteMovementChanges` | TraitType -> Traits(Type), RouteType -> Routes(Type), MovementChange |
| `Trait_SpecialistYieldChanges` | TraitType, SpecialistType, YieldType -> Yields(Type), Yield |
| `Trait_TerrainYieldChanges` | TraitType, TerrainType, YieldType -> Yields(Type), Yield |
| `Trait_Terrains` | TraitType, TerrainType, StrategicResourceQuantityModifier |
| `Trait_TradeConnectionYieldChange` | TraitType -> Traits(Type), TradeConnectionType -> TradeConnections(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldTimes100 |
| `Trait_TradeConnectionYieldModifier` | TraitType -> Traits(Type), TradeConnectionType -> TradeConnections(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldModifier |
| `Trait_UnitCombatWorkRateChange` | TraitType -> Traits(Type), UnitCombatType -> UnitCombatInfos(Type), WorkRateChange |
| `Trait_YieldChanges` | TraitType -> Traits(Type), YieldType -> Yields(Type), Yield |
| `Trait_YieldChangesIncomingTradeRoute` | TraitType -> Traits(Type), YieldType -> Yields(Type), Yield |
| `Trait_YieldChangesNaturalWonder` | TraitType -> Traits(Type), YieldType -> Yields(Type), Yield |
| `Trait_YieldChangesPerTradePartner` | TraitType -> Traits(Type), DomainType -> Domains(Type), YieldType -> Yields(Type), YieldTimes100, EraIncreaseTimes100 |
| `Trait_YieldFromKills` | TraitType -> Traits(Type), YieldType -> Yields(Type), Yield, Max |
| `Trait_YieldModifiers` | TraitType -> Traits(Type), YieldType -> Yields(Type), Yield |
| `UnitGameplay2DScripts` | UnitType -> Units(Type), SelectionSound, FirstSelectionSound |
| `UnitPromotions_Domains` | PromotionType -> UnitPromotions(Type), DomainType -> Domains(Type), Modifier, Attack, Defense, PediaType |
| `UnitPromotions_Features` | PromotionType -> UnitPromotions(Type), FeatureType -> Features(Type), Attack, Defense, DoubleMove, Impassable, PassableTech -> Technologies(Type), PediaType |
| `UnitPromotions_Terrains` | PromotionType -> UnitPromotions(Type), TerrainType -> Terrains(Type), Attack, Defense, DoubleMove, Impassable, PassableTech -> Technologies(Type), PediaType |
| `UnitPromotions_UnitClasses` | PromotionType -> UnitPromotions(Type), UnitClassType -> UnitClasses(Type), Modifier, Attack, Defense, PediaType |
| `UnitPromotions_UnitCombatMods` | PromotionType -> UnitPromotions(Type), UnitCombatType -> UnitCombatInfos(Type), Modifier, Attack, Defense, PediaType |
| `UnitPromotions_YieldFromKills` | PromotionType -> UnitPromotions(Type), YieldType -> Yields(Type), Yield, Max |
| `UnitPromotions_YieldsFromFollowerConversion` | PromotionType -> UnitPromotions(Type), Yield -> Yields(Type), Amount, OnlyMajority, OnlyOnce |
| `Unit_EraStrengthChanges` | UnitType -> Units(Type), EraType -> Eras(Type), StrengthChange, RangedStrengthChange, MovesChange, StartingExperienceChange |
| `Unit_Flavors` | UnitType -> Units(Type), FlavorType -> Flavors(Type), Flavor |
| `Unit_ProductionModifierBuildings` | UnitType -> Units(Type), BuildingType -> Buildings(Type), ProductionModifier |
| `Unit_ProductionTraits` | UnitType -> Units(Type), TraitType -> Traits(Type), Trait |
| `Unit_ResourceQuantityRequirements` | UnitType -> Units(Type), ResourceType -> Resources(Type), Cost |
| `Unit_UniqueNames` | UnitType -> Units(Type), UniqueName, GreatWorkType |
| `Unit_YieldFromKills` | UnitType -> Units(Type), YieldType -> Yields(Type), Yield, Max |
| `VictoryPointAwards` | VictoryType -> Victories(Type), VictoryPoints |

## Two-object mappings (61)

| Table | XML headers |
| --- | --- |
| `Belief_BuildingClassFaithPurchase` | BeliefType -> Beliefs(Type), BuildingClassType -> BuildingClasses(Type) |
| `Belief_EraFaithUnitPurchase` | BeliefType -> Beliefs(Type), EraType |
| `Building_ClassesNeededInCity` | BuildingType -> Buildings(Type), BuildingClassType -> BuildingClasses(Type) |
| `Building_LocalResourceAnds` | BuildingType, ResourceType |
| `Building_LocalResourceOrs` | BuildingType, ResourceType |
| `Building_LockedBuildingClasses` | BuildingType, BuildingClassType -> BuildingClasses(Type) |
| `Building_TechAndPrereqs` | BuildingType -> Buildings(Type), TechType -> Technologies(Type) |
| `Civilization_DisableTechs` | CivilizationType, TechType |
| `Civilization_Dummy_Policies` | Type, PolicyType -> Policies(Type) |
| `Civilization_FreeBuildingClasses` | CivilizationType, BuildingClassType -> BuildingClasses(Type) |
| `Civilization_FreePolicies` | CivilizationType, PolicyType |
| `Civilization_FreeTechs` | CivilizationType, TechType |
| `Civilization_Leaders` | CivilizationType, LeaderheadType |
| `Civilization_Religions` | CivilizationType, ReligionType |
| `Civilization_Start_Region_Avoid` | CivilizationType, RegionType |
| `Civilization_Start_Region_Priority` | CivilizationType, RegionType |
| `Concepts_RelatedConcept` | ConceptType, RelatedConcept |
| `EntityEvent_AnimationPaths` | EntityEventType, AnimationPathType |
| `Feature_TerrainBooleans` | FeatureType, TerrainType |
| `HandicapInfo_AIFreeTechs` | HandicapType, TechType |
| `HandicapInfo_FreeTechs` | HandicapType, TechType |
| `HandicapInfo_Goodies` | HandicapType, GoodyType |
| `Improvement_ValidFeatures` | ImprovementType, FeatureType |
| `Improvement_ValidImprovements` | ImprovementType -> Improvements(Type), PrereqImprovement -> Improvements(Type) |
| `Improvement_ValidTerrains` | ImprovementType -> Improvements(Type), TerrainType -> Terrains(Type) |
| `Leader_Traits` | LeaderType, TraitType |
| `PolicyBranch_Disables` | PolicyBranchType, PolicyBranchDisable |
| `Policy_Disables` | PolicyType, PolicyDisable |
| `Policy_FreePromotions` | PolicyType, PromotionType |
| `Policy_PrereqORPolicies` | PolicyType, PrereqPolicy |
| `Policy_PrereqPolicies` | PolicyType, PrereqPolicy |
| `Policy_ValidSpecialists` | PolicyType, SpecialistType |
| `Resource_FeatureBooleans` | ResourceType, FeatureType |
| `Resource_FeatureTerrainBooleans` | ResourceType, TerrainType |
| `Resource_TerrainBooleans` | ResourceType, TerrainType |
| `SpecialUnit_CarrierUnitAI` | SpecialUnitType, UnitAIType |
| `Technology_FreePromotions` | TechType, PromotionType |
| `Technology_ORPrereqTechs` | TechType, PrereqTech |
| `Technology_PrereqTechs` | TechType, PrereqTech |
| `Trait_BanUnitMissions` | TraitType -> Traits(Type), MissionType -> Missions(Type) |
| `Trait_BuildingClassRequiredTerrainRemoval` | TraitType, BuildingClassType -> BuildingClasses(Type) |
| `Trait_EmbarkAllowMissions` | TraitType -> Traits(Type), MissionType -> Missions(Type) |
| `Trait_FreePromotions` | TraitType, PromotionType |
| `Trait_NoBuildImprovement` | TraitType, ImprovementType |
| `Trait_NoTrain` | TraitType, UnitClassType |
| `Trait_UnitClassForceCapitalSpawn` | TraitType, UnitClassType |
| `UnitPromotions_CivilianUnitType` | PromotionType -> UnitPromotions(Type), UnitType -> Units(Type) |
| `UnitPromotions_KillYieldValidEras` | PromotionType -> UnitPromotions(Type), EraType -> Eras(Type) |
| `UnitPromotions_PostCombatRandomPromotion` | PromotionType -> UnitPromotions(Type), NewPromotion -> UnitPromotions(Type) |
| `UnitPromotions_PromotionPrereqOrs` | PromotionType -> UnitPromotions(Type), PrerequisitePromotion -> UnitPromotions(Type) |
| `UnitPromotions_UnitCombats` | PromotionType -> UnitPromotions(Type), UnitCombatType -> UnitCombatInfos(Type), PediaType |
| `Unit_AITypes` | UnitType -> Units(Type), UnitAIType -> UnitAIInfos(Type) |
| `Unit_BuildingClassRequireds` | UnitType -> Units(Type), BuildingClassType -> BuildingClasses(Type) |
| `Unit_Buildings` | UnitType -> Units(Type), BuildingType -> Buildings(Type) |
| `Unit_Builds` | UnitType -> Units(Type), BuildType -> Builds(Type) |
| `Unit_ClassUpgrades` | UnitType -> Units(Type), UnitClassType -> UnitClasses(Type) |
| `Unit_FreePromotions` | UnitType -> Units(Type), PromotionType -> UnitPromotions(Type) |
| `Unit_GreatPersons` | UnitType -> Units(Type), GreatPersonType |
| `Unit_NotAITypes` | UnitType -> Units(Type), UnitAIType -> UnitAIInfos(Type) |
| `Unit_TechTypes` | UnitType -> Units(Type), TechType -> Technologies(Type) |
| `Vote_DiploVotes` | VoteType, DiploVoteType |

## Mappings with three object roles (7)

| Table | XML headers |
| --- | --- |
| `Civilization_BuildingClassOverrides` | CivilizationType, BuildingClassType, BuildingType |
| `Civilization_UnitClassOverrides` | CivilizationType, UnitClassType, UnitType |
| `Policy_FreePromotionUnitCombats` | PolicyType, PromotionType, UnitCombatType -> UnitCombatInfos(Type) |
| `Trait_FreePromotionUnitCombats` | TraitType -> Traits(Type), UnitCombatType -> UnitCombatInfos(Type), PromotionType -> UnitPromotions(Type) |
| `Trait_UnitCombatBuilds` | TraitType -> Traits(Type), UnitCombatType -> UnitCombatInfos(Type), BuildType -> Builds(Type) |
| `UnitPromotions_UnitCombatPromotionConversion` | PromotionType -> UnitPromotions(Type), UnitCombatType -> UnitCombatInfos(Type), ToPromotion -> UnitPromotions(Type) |
| `Unit_FreePromotionEras` | UnitType -> Units(Type), EraType -> Eras(Type), PromotionType -> UnitPromotions(Type) |

## Standalone or cross-object rules (5)

| Table | XML headers |
| --- | --- |
| `Diplomacy_Responses` | LeaderType, ResponseType, Response, Bias |
| `Global_Dummy_Buildings` | BuildingType -> Buildings(Type), CivilizationType -> Civilizations(Type), TechType -> Technologies(Type), PolicyType -> Policies(Type), PolicyBranchFinished -> PolicyBranchTypes(Type), PolicyBranchChosen -> PolicyBranchTypes(Type), IsCapitalOnly, RequiresGoldenAge |
| `Natural_Wonder_Placement` | ID, NaturalWonderType, EligibilityMethodNumber, OccurrenceFrequency, RequireBiggestLandmass, AvoidBiggestLandmass, RequireFreshWater, AvoidFreshWater, LandBased, RequireLandAdjacentToOcean, AvoidLandAdjacentToOcean, RequireLandOnePlotInland, AvoidLandOnePlotInland, RequireLandTwoOrMorePlotsInland, AvoidLandTwoOrMorePlotsInland, CoreTileCanBeAnyPlotType, CoreTileCanBeFlatland, CoreTileCanBeHills, CoreTileCanBeMountain, CoreTileCanBeOcean, CoreTileCanBeAnyTerrainType, CoreTileCanBeGrass, CoreTileCanBePlains, CoreTileCanBeDesert, CoreTileCanBeTundra, CoreTileCanBeSnow, CoreTileCanBeShallowWater, CoreTileCanBeDeepWater, CoreTileCanBeAnyFeatureType, CoreTileCanBeNoFeature, CoreTileCanBeForest, CoreTileCanBeJungle, CoreTileCanBeOasis, CoreTileCanBeFloodPlains, CoreTileCanBeMarsh, CoreTileCanBeIce, CoreTileCanBeAtoll, AdjacentTilesCareAboutPlotTypes, AdjacentTilesAvoidAnyland, AdjacentTilesRequireFlatland, RequiredNumberOfAdjacentFlatland, AdjacentTilesRequireHills, RequiredNumberOfAdjacentHills, AdjacentTilesRequireMountain, RequiredNumberOfAdjacentMountain, AdjacentTilesRequireHillsPlusMountains, RequiredNumberOfAdjacentHillsPlusMountains, AdjacentTilesRequireOcean, RequiredNumberOfAdjacentOcean, AdjacentTilesAvoidFlatland, MaximumAllowedAdjacentFlatland, AdjacentTilesAvoidHills, MaximumAllowedAdjacentHills, AdjacentTilesAvoidMountain, MaximumAllowedAdjacentMountain, AdjacentTilesAvoidHillsPlusMountains, MaximumAllowedAdjacentHillsPlusMountains, AdjacentTilesAvoidOcean, MaximumAllowedAdjacentOcean, AdjacentTilesCareAboutTerrainTypes, AdjacentTilesRequireGrass, RequiredNumberOfAdjacentGrass, AdjacentTilesRequirePlains, RequiredNumberOfAdjacentPlains, AdjacentTilesRequireDesert, RequiredNumberOfAdjacentDesert, AdjacentTilesRequireTundra, RequiredNumberOfAdjacentTundra, AdjacentTilesRequireSnow, RequiredNumberOfAdjacentSnow, AdjacentTilesRequireShallowWater, RequiredNumberOfAdjacentShallowWater, AdjacentTilesRequireDeepWater, RequiredNumberOfAdjacentDeepWater, AdjacentTilesAvoidGrass, MaximumAllowedAdjacentGrass, AdjacentTilesAvoidPlains, MaximumAllowedAdjacentPlains, AdjacentTilesAvoidDesert, MaximumAllowedAdjacentDesert, AdjacentTilesAvoidTundra, MaximumAllowedAdjacentTundra, AdjacentTilesAvoidSnow, MaximumAllowedAdjacentSnow, AdjacentTilesAvoidShallowWater, MaximumAllowedAdjacentShallowWater, AdjacentTilesAvoidDeepWater, MaximumAllowedAdjacentDeepWater, AdjacentTilesCareAboutFeatureTypes, AdjacentTilesRequireNoFeature, RequiredNumberOfAdjacentNoFeature, AdjacentTilesRequireForest, RequiredNumberOfAdjacentForest, AdjacentTilesRequireJungle, RequiredNumberOfAdjacentJungle, AdjacentTilesRequireOasis, RequiredNumberOfAdjacentOasis, AdjacentTilesRequireFloodPlains, RequiredNumberOfAdjacentFloodPlains, AdjacentTilesRequireMarsh, RequiredNumberOfAdjacentMarsh, AdjacentTilesRequireIce, RequiredNumberOfAdjacentIce, AdjacentTilesRequireAtoll, RequiredNumberOfAdjacentAtoll, AdjacentTilesAvoidNoFeature, MaximumAllowedAdjacentNoFeature, AdjacentTilesAvoidForest, MaximumAllowedAdjacentForest, AdjacentTilesAvoidJungle, MaximumAllowedAdjacentJungle, AdjacentTilesAvoidOasis, MaximumAllowedAdjacentOasis, AdjacentTilesAvoidFloodPlains, MaximumAllowedAdjacentFloodPlains, AdjacentTilesAvoidMarsh, MaximumAllowedAdjacentMarsh, AdjacentTilesAvoidIce, MaximumAllowedAdjacentIce, AdjacentTilesAvoidAtoll, MaximumAllowedAdjacentAtoll, TileChangesMethodNumber, ChangeCoreTileToMountain, ChangeCoreTileToFlatland, ChangeCoreTileTerrainToGrass, ChangeCoreTileTerrainToPlains, SetAdjacentTilesToShallowWater |
| `Tourism_InfluenceCombatMod` | ID, MinInfluencePercent, MaxInfluencePercent, MinCombatBonus, MaxCombatBonus, IdeologyRequired |
| `WorldWonderYieldChanges` | TraitType -> Traits(Type), BeliefType -> Beliefs(Type), PolicyType -> Policies(Type), BuildingType -> Buildings(Type), YieldType -> Yields(Type), Yield |

## Global settings and lookups (2)

| Table | XML headers |
| --- | --- |
| `Defines` | Name, Value |
| `PostDefines` | Name, Key, Table |

## Localization (7)

| Table | XML headers |
| --- | --- |
| `Language_ES_ES` | *Inferred* no column headers observed |
| `Language_FR_FR` | *Inferred* no column headers observed |
| `Language_PL_PL` | *Inferred* no column headers observed |
| `Language_RU_RU` | *Inferred* no column headers observed |
| `Language_ZH_Hant_HK` | *Inferred* no column headers observed |
| `Language_de_DE` | *Inferred* no column headers observed |
| `Language_en_US` | *Inferred* Gender, Plurality, Tag, Text |

## Art, audio, and UI support (22)

| Table | XML headers |
| --- | --- |
| `ArtDefine_LandmarkTypes` | *Inferred* FriendlyName, LandmarkType, Type |
| `ArtDefine_Landmarks` | *Inferred* Era, ImprovementType, LayoutHandler, Model, ResourceType, Scale, State, Tech, TerrainContour |
| `ArtDefine_StrategicView` | *Inferred* Asset, StrategicViewType, TileType |
| `ArtDefine_UnitInfoMemberInfos` | *Inferred* NumMembers, UnitInfoType, UnitMemberInfoType |
| `ArtDefine_UnitInfos` | *Inferred* DamageStates, Formation, IconAtlas, PortraitIndex, Type |
| `ArtDefine_UnitMemberCombatWeapons` | *Inferred* AreaDamageDelay, ContinuousFire, HitEffect, HitEffectScale, HitRadius, ID, Index, IsDropped, MissTargetSlopRadius, ProjectileChildEffectScale, ProjectileSpeed, SubIndex, TargetGround, UnitMemberType, VisKillStrengthMax, VisKillStrengthMin, WaitForEffectCompletion, WeaponTypeSoundOverrideTag, WeaponTypeTag |
| `ArtDefine_UnitMemberCombats` | *Inferred* AttackAltitude, AttackRadius, EnableActions, HasCollisionAttack, HasIndependentWeaponFacing, HasLeftRightAttack, HasLongRangedAttack, HasOpponentTracking, HasRefaceAfterCombat, HasShortRangedAttack, HasStationaryMelee, LastToDie, MoveRadius, MoveRate, OnlyTurnInMovementActions, PitchRateMax, PitchRateMin, RangedAttackRadius, ReformBeforeCombat, RushAttackFormation, ShortMoveRadius, ShortMoveRate, TargetHeight, TargetRadius, TurnFacingRateMax, TurnFacingRateMin, TurnRateMax, TurnRateMin, UnitMemberType |
| `ArtDefine_UnitMemberInfos` | *Inferred* Domain, MaterialTypeSoundOverrideTag, MaterialTypeTag, Model, Scale, Type, ZOffset |
| `Audio_2DSounds` | *Inferred* DontPlay, DontPlayMoreThan, DontTriggerDuplicates, DontTriggerDuplicatesOnUnits, DryLevel, IsMusic, Looping, MaxLeftPan, MaxRightPan, MaxTimeDelay, MaxTimeMustNotPlayAgain, MaxVolume, MinLeftPan, MinRightPan, MinTimeDelay, MinTimeMustNotPlayAgain, MinVolume, OnlyTriggerOnUnitRuns, PercentChanceOfPlaying, PitchChangeDown, PitchChangeUp, Priority, ScriptID, SoundID, SoundType, StartFromRandomPosition, TaperSoundtrackVolume, WetLevel |
| `Audio_3DSounds` | *Inferred* no column headers observed |
| `Audio_ScriptTypes` | *Inferred* ScriptType, Value |
| `Audio_SoundLoadTypes` | *Inferred* SoundLoadType, Value |
| `Audio_SoundScapeElementScripts` | *Inferred* no column headers observed |
| `Audio_SoundScapeElements` | *Inferred* no column headers observed |
| `Audio_SoundScapes` | *Inferred* no column headers observed |
| `Audio_SoundTypes` | *Inferred* SoundType |
| `Audio_Sounds` | *Inferred* DontCache, FileName, Filename, LoadType, OnlyLoadOneVariationEachTime, SoundID |
| `Audio_SpeakerChannels` | *Inferred* SpeakerChannel, Value |
| `IconFontMapping` | IconName, IconMapping, IconFontTexture |
| `IconFontTextures` | IconFontTexture, IconFontTextureFile |
| `IconTextureAtlases` | Atlas, IconSize, Filename, IconsPerRow, IconsPerColumn |
| `MovementRates` | Type, NumHexes, TotalTime, EaseIn, EaseOut, IndividualOffset, RowOffset, CurveRoll, PathSubdivision |
