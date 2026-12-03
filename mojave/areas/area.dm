// Generic Areas //

/area/ms13
	name = "wasteland"
	icon = 'mojave/icons/turf/areas.dmi'
	icon_state = "wasteland"
	requires_power = FALSE
	power_environ = FALSE
	power_equip = FALSE
	power_light = FALSE
	outdoors = TRUE
	has_gravity = STANDARD_GRAVITY
	// AI EDIT: static_lighting -> area_lighting, DD's real var name for this (see code/modules/lighting/lighting_area.dm)
	area_lighting = AREA_LIGHTING_STATIC
	ambientsounds = GENERIC_AMBIENCE // To Do, Make actual Ambience and Seperate Music Component - Scar 2022
	/// None of SS13's ship hum: MS13's own drone (modules/atmosphere) plays on that channel.
	ambient_buzz = null
	flags_1 = NONE
	var/dissipation_rate = 1 // higher numbers = quicker dissipation, 0.05 is neutral //default indoor rate 2 is outdoors//generic
	/// Whether buildings here get a random power setup at round start (house_power.dm).
	var/house_power = TRUE
	/// A faction's home: no random roundstart locks here.
	var/faction_base = FALSE

/area/ms13/admeme
	house_power = FALSE
	icon_state = "secret"
	requires_power = FALSE

/area/ms13/town
	name = "Abandoned town"
	icon_state = "town"
	requires_power = FALSE
	power_environ = TRUE
	power_equip = TRUE
	power_light = TRUE
	ambientsounds = null
	atmosphere_sound = BUILDING_ATMOSPHERE
	dissipation_rate = 0.18 //not much escapes enclosed rooms

/area/ms13/farmhouse
	name = "Farmhouse"
	icon_state = "farmhouse"
	atmosphere_sound = BUILDING_ATMOSPHERE
	dissipation_rate = 0.18 //not much escapes enclosed rooms
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/powerplant
	house_power = FALSE
	name = "Power Plant"
	icon_state = "powerplant"
	atmosphere_sound = INDUSTRIAL_ATMOSPHERE
	dissipation_rate = 0.18 //not much escapes enclosed rooms
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/factory
	name = "Factory"
	icon_state = "factory"
	atmosphere_sound = INDUSTRIAL_ATMOSPHERE
	dissipation_rate = 0.18 //not much escapes enclosed rooms
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/army_base
	house_power = FALSE
	name = "Army Base"
	icon_state = "army_base"

/area/ms13/army_base/building
	name = "Army Base building"
	icon_state = "army_base_building"
	atmosphere_sound = BUILDING_ATMOSPHERE
	dissipation_rate = 0.18 //not much escapes enclosed rooms
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/underground/vault_atrium_upper
	name = "Vault atrium upper"
	icon_state = "vault_atrium_upper"
	atmosphere_sound = VAULT_ATMOSPHERE
	atmosphere_volume = 150

/area/ms13/underground/vault_atrium_middle
	name = "Vault atrium middle"
	icon_state = "vault_atrium_middle"
	atmosphere_sound = VAULT_ATMOSPHERE
	atmosphere_volume = 150

/area/ms13/underground/vault_atrium_lower
	name = "Vault atrium lower"
	icon_state = "vault_atrium_lower"
	atmosphere_sound = VAULT_ATMOSPHERE
	atmosphere_volume = 150

/area/ms13/underground/vault_outer
	name = "Vault Outer"
	icon_state = "vault_outer"
	atmosphere_sound = CAVE_ATMOSPHERE
	dissipation_rate = 3 //them gotdang firebarrels

/area/ms13/supermarket
	name = "Supermarket"
	icon_state = "supermarket"
	atmosphere_sound = BUILDING_ATMOSPHERE
	dissipation_rate = 0.18 //not much escapes enclosed rooms

/area/ms13/supermarket/basement
	name = "Supermarket Basement"
	icon_state = "supermarket_basement"
	atmosphere_sound = BUNKER_ATMOSPHERE
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/underground/enclave_base
	name = "Enclave Base"
	icon_state = "enclave"
	atmosphere_sound = BUNKER_ATMOSPHERE

/area/ms13/underground/army_bunker
	name = "Army Bunker"
	icon_state = "army_bunker"
	atmosphere_sound = BUNKER_ATMOSPHERE

// SnowCrest Town //

/area/ms13/snowcrest
	faction_base = TRUE
	name = "Snowcrest"
	icon_state = "snowcrest"
	requires_power = FALSE
	power_environ = TRUE
	power_equip = TRUE
	power_light = TRUE
	ambientsounds = null
	atmosphere_sound = COLD_WASTELAND_ATMOSPHERE

/area/ms13/snowcrest/building
	name = "Snowcrest Building"
	icon_state = "snowcrest_building"
	atmosphere_sound = BUILDING_ATMOSPHERE
	dissipation_rate = 0.18
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/snowcrest/republic
	house_power = FALSE
	name = "Snowcrest NCR building"
	icon_state = "snowcrest_ncr"
	atmosphere_sound = INDUSTRIAL_ATMOSPHERE
	dissipation_rate = 0.18
	area_lighting = AREA_LIGHTING_DYNAMIC

// Generic Underground Areas //

/area/ms13/underground
	house_power = FALSE
	requires_power = FALSE
	outdoors = FALSE
	atmosphere_sound = CAVE_ATMOSPHERE
	dissipation_rate = 2 //them gotdang firebarrels
	// Enclosed spaces shouldn't inherit the base /area/ms13's fullbright outdoor daylight - they
	// should actually go dark away from a real light source. Covers every nested underground area
	// (vaults, bunkers, sewers, subway, tunnels, mountain/cave, bos, military_crypt) in one place.
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/underground/mountain
	name = "mountain"
	ambientsounds = null
	icon_state = "mountain"
	sound_environment = SOUND_ENVIRONMENT_CAVE

/area/ms13/underground/mountain/cave
	name = "enclosed cave"
	dissipation_rate = 1 //Prime for sulfur cloud buildup! Keep your mask close!
	icon_state = "cave"
	sound_environment = SOUND_ENVIRONMENT_CAVE

/area/ms13/underground/mountain_bunker
	name = "Mountain Bunker"
	icon_state = "mountain_bunker"

/area/ms13/underground/sewer
	name = "Sewers"
	icon_state = "sewer"
	outdoors = FALSE
	sound_environment = SOUND_ENVIRONMENT_SEWER_PIPE
	atmosphere_sound = SEWER_ATMOSPHERE

/area/ms13/underground/subway
	name = "Subway"
	outdoors = FALSE
	icon_state = "subway"
	sound_environment = SOUND_ENVIRONMENT_HALLWAY
	atmosphere_sound = SEWER_ATMOSPHERE

/area/ms13/underground/underground_town
	name = "Lower Town"
	icon_state = "underground_town"
	outdoors = FALSE

/area/ms13/underground/tunnel
	name = "Tunnel"
	outdoors = FALSE
	icon_state = "tunnels"
	sound_environment = SOUND_ENVIRONMENT_HALLWAY
	atmosphere_sound = SEWER_ATMOSPHERE

/area/ms13/underground/tunnel/maintenance
	name = "Maintenance Passages"
	icon_state = "maintenance"
	atmosphere_sound = SEWER_ATMOSPHERE
	atmosphere_volume = 200

// Forest Areas //

/area/ms13/snow
	name = "Snow"
	icon_state = "snow"
	requires_power = FALSE
	power_environ = FALSE
	power_equip = FALSE
	outdoors = TRUE
	flags_1 = NONE

/area/ms13/snow/deepforest
	name = "Deep Forest"
	icon_state = "deepforest"
	atmosphere_sound = FOREST_ATMOSPHERE

/area/ms13/snow/forest
	name = "Forest"
	icon_state = "forest"
	atmosphere_sound = FOREST_ATMOSPHERE

/area/ms13/snow/lightforest
	name = "Light Forest"
	icon_state = "lightforest"

// Mammoth Areas //

/area/ms13/ncr
	faction_base = TRUE
	house_power = FALSE
	name = "NCR Mainbase"
	icon_state = "NCR"
	requires_power = FALSE
	atmosphere_sound = MILLITARY_ATMOSPHERE
	atmosphere_volume = 150

/area/ms13/ncr/building
	name = "NCR building"
	icon_state = "NCR_building"
	dissipation_rate = 0.18 //not much escapes enclosed rooms
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/underground/bos
	faction_base = TRUE
	name = "BoS"
	icon_state = "brotherhood"

/area/ms13/raiders
	faction_base = TRUE
	house_power = FALSE
	name = "Raider stronghold"
	icon_state = "raiders"
	requires_power = FALSE
	atmosphere_sound = BUILDING_ATMOSPHERE

/area/ms13/raiders/building
	name = "Raider building"
	icon_state = "raiders_building"
	dissipation_rate = 0.18 //not much escapes enclosed rooms
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/tribal_abandoned
	house_power = FALSE
	name = "abandoned Tribal building"
	icon_state = "town"
	atmosphere_sound = BUILDING_ATMOSPHERE
	dissipation_rate = 0.18 //not much escapes enclosed rooms
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/underground/military_crypt
	name = "Abandoned Outpost Bunker"
	icon_state = "military_crypt"
	atmosphere_sound = BUNKER_ATMOSPHERE

// Drought Areas //

/area/ms13/desert
	name = "Desert"
	icon_state = "desert"
	requires_power = FALSE
	power_environ = FALSE
	power_equip = FALSE
	power_light = FALSE
	outdoors = TRUE
	flags_1 = NONE

/area/ms13/legioncamp
	faction_base = TRUE
	house_power = FALSE
	name = "Legion Camp"
	icon_state = "legioncamp"

/area/ms13/legioncamp/building
	name = "Legion Building"
	icon_state = "legion_building"
	outdoors = FALSE
	atmosphere_sound = BUILDING_ATMOSPHERE
	dissipation_rate = 0.18 //not much escapes enclosed rooms
	area_lighting = AREA_LIGHTING_DYNAMIC


/area/ms13/drylanders
	faction_base = TRUE
	house_power = FALSE
	name = "Drylander Camp"
	icon_state = "drylanders"

/area/ms13/drylanders/building
	name = "Drylander Building"
	icon_state = "drylander_building"
	outdoors = FALSE
	atmosphere_sound = BUILDING_ATMOSPHERE
	dissipation_rate = 0.18 //not much escapes enclosed rooms
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/goldman
	faction_base = TRUE
	house_power = FALSE
	name = "Goldman Outpost"
	icon_state = "goldman_outpost"
	requires_power = FALSE
	power_environ = FALSE
	power_equip = FALSE
	power_light = TRUE
	outdoors = TRUE
	atmosphere_volume = 150

/area/ms13/goldman/building
	name = "Goldman Outpost building"
	icon_state = "goldmanbase"
	outdoors = FALSE
	dissipation_rate = 0.18 //not much escapes enclosed rooms
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/water_baron
	faction_base = TRUE
	house_power = FALSE
	name = "The Barony"
	icon_state = "barony"
	ambientsounds = GENERIC_AMBIENCE
	atmosphere_volume = 150

/area/ms13/water_baron/interior
	name = "The Barony building"
	icon_state = "baronyinterior"
	dissipation_rate = 0.18 //not much escapes enclosed rooms
	area_lighting = AREA_LIGHTING_DYNAMIC

// Mall/Eagle Lakes Areas //

// The whole mall tree is indoor retail space - set once here, inherited by every /mall/* shop below.
/area/ms13/mall
	name = "Mall"
	icon_state = "mall"
	atmosphere_sound = BUILDING_ATMOSPHERE
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/mall/convenience
	name = "Convenience Store"
	icon_state = "convenience"

/area/ms13/mall/clothing
	name = "Clothing Store"
	icon_state = "clothing"

/area/ms13/mall/pawnshop
	name = "Pawn Shop"
	icon_state = "pawn"

/area/ms13/mall/food
	name = "Eatery/Takeout"
	icon_state = "food"

/area/ms13/mall/hardware
	name = "Hardware Store"
	icon_state = "hardware"

/area/ms13/mall/trinket
	name = "Trinket/Other Store"
	icon_state = "trinket"

/area/ms13/mall/furniture
	name = "Furniture/Appliance Store"
	icon_state = "furniture"

/area/ms13/mall/cosmetic
	name = "Cosmetic/Health Store"
	icon_state = "health"

/area/ms13/mall/storage
	name = "Storage/Utility"
	icon_state = "storage"

/area/ms13/mall/office
	name = "Office"
	icon_state = "office"

/area/ms13/mall/restroom
	name = "Restroom"
	icon_state = "restroom"

/area/ms13/mall/bank
	name = "Bank"
	icon_state = "bank"

/area/ms13/mall/entertainment
	name = "Entertainment"
	icon_state = "entertainment"

// Combat Test Map

/area/ms13/combattest
	name = "combat arena"
	icon_state = "combatarena_open"
	requires_power = FALSE
	power_environ = TRUE
	power_equip = TRUE
	power_light = TRUE
	// AI EDIT: mood_bonus/mood_message dropped - DD has no mood system yet (see drugs.dm's own #warn about this)

/area/ms13/combattest/building
	name = "combat arena building"
	icon_state = "combatarena_building"
	outdoors = FALSE
	atmosphere_sound = BUILDING_ATMOSPHERE
	area_lighting = AREA_LIGHTING_DYNAMIC

/area/ms13/combattest/tunnels
	name = "combat arena tunnel"
	icon_state = "combatarena_tunnels"
	outdoors = FALSE
	atmosphere_sound = CAVE_ATMOSPHERE
	area_lighting = AREA_LIGHTING_DYNAMIC

/**
 * Which power setup a building here gets at round start: "working", "off", "broken", "box_only" (an unpowered
 * utility box), "none", or null to leave it alone entirely. Faction bases and dungeons can override this.
 */
/area/ms13/proc/house_power_outcome(list/building)
	if(!house_power)
		return null
	return pick_weight(list("working" = 30, "off" = 20, "broken" = 15, "box_only" = 20, "none" = 15))

// Paint these over buildings that should keep whatever power they're mapped with.
/area/ms13/no_house_power
	house_power = FALSE

/area/ms13/town/no_house_power
	house_power = FALSE

/proc/in_faction_base(atom/thing)
	var/area/ms13/here = get_area(thing)
	return istype(here) && here.faction_base
