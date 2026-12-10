#define ICE_WORLD_EDGE 4
#define ICE_WORLD_CLEARING 30
#define ICE_WORLD_ROCK_CHANCE "41"
#define ICE_WORLD_ICE_CHANCE "45"
#define ICE_WORLD_TREE_CHANCE 2.5
#define ICE_WORLD_STONE_CHANCE 1
#define ICE_WORLD_MOB_CHANCE 0.25
#define ICE_WORLD_MOB_CLEARANCE 12
#define ICE_WORLD_LAKES 14
#define ICE_WORLD_LAKE_RADIUS_MIN 3
#define ICE_WORLD_LAKE_RADIUS_MAX 7
#define ICE_WORLD_CAMPS 4
/// С какого расстояния (клеток от центра планеты) подлетающий корабль запускает постройку поверхности.
#define ICE_WORLD_BUILD_RANGE 7

/area/ice_world
	name = "Ice world"
	icon_state = "mining"
	has_gravity = STANDARD_GRAVITY
	sound_environment = SOUND_AREA_LAVALAND
	ambient_buzz = 'sound/ambience/weather/snowstorm/snow5.ogg'
	ambient_buzz_vol = 25
	ambientsounds = list(
		'sound/ambience/icemoon/ambiicemelody1.ogg',
		'sound/ambience/icemoon/ambiicemelody2.ogg',
		'sound/ambience/icemoon/ambiicemelody3.ogg',
		'sound/ambience/icemoon/ambiicesting1.ogg',
		'sound/ambience/icemoon/ambiicesting2.ogg',
	)
	always_unpowered = TRUE
	poweralm = FALSE
	power_environ = FALSE
	power_equip = FALSE
	power_light = FALSE
	outdoors = TRUE
	area_flags = NONE
	holomap_should_draw = FALSE
	static_lighting = FALSE
	base_lighting_alpha = 190
	base_lighting_color = "#cfe2ff"

/turf/simulated/floor/plating/asteroid/snow/ice_world
	baseturf = /turf/simulated/floor/plating/asteroid/snow/ice_world
	turf_type = /turf/simulated/floor/plating/asteroid/snow/ice_world
	slowdown = 1

/turf/simulated/floor/plating/ice/ice_world
	baseturf = /turf/simulated/floor/plating/ice/ice_world
	atmos_mode = ATMOS_MODE_EXPOSED_TO_ENVIRONMENT
	atmos_environment = ENVIRONMENT_COLD
	slowdown = 0

/turf/simulated/floor/plating/ice/ice_world/get_ru_names()
	return alist(
		NOMINATIVE = "лёд",
		GENITIVE = "льда",
		DATIVE = "льду",
		ACCUSATIVE = "лёд",
		INSTRUMENTAL = "льдом",
		PREPOSITIONAL = "льде",
	)

/// Пол заброшенного лагеря: крыша давно прохудилась, внутри так же холодно, как снаружи.
/turf/simulated/floor/plating/ice_world
	icon_state = "platingdmg1"
	baseturf = /turf/simulated/floor/plating/asteroid/snow/ice_world
	atmos_mode = ATMOS_MODE_EXPOSED_TO_ENVIRONMENT
	atmos_environment = ENVIRONMENT_COLD

/// Ледяная глыба: руды в ней нет, зато её видно издалека.
/turf/simulated/mineral/ice_world
	name = "ice block"
	icon = 'icons/turf/walls/ice_block.dmi'
	should_reset_color = FALSE
	environment_type = "snow"
	turf_type = /turf/simulated/floor/plating/asteroid/snow/ice_world
	baseturf = /turf/simulated/floor/plating/asteroid/snow/ice_world
	atmos_mode = ATMOS_MODE_EXPOSED_TO_ENVIRONMENT
	atmos_environment = ENVIRONMENT_COLD
	mine_time = 2 SECONDS

/turf/simulated/mineral/ice_world/get_ru_names()
	return alist(
		NOMINATIVE = "ледяная глыба",
		GENITIVE = "ледяной глыбы",
		DATIVE = "ледяной глыбе",
		ACCUSATIVE = "ледяную глыбу",
		INSTRUMENTAL = "ледяной глыбой",
		PREPOSITIONAL = "ледяной глыбе",
	)

/turf/simulated/mineral/random/ice_world
	icon = 'icons/turf/walls/ice_rock.dmi'
	should_reset_color = FALSE
	environment_type = "snow"
	turf_type = /turf/simulated/floor/plating/asteroid/snow/ice_world
	baseturf = /turf/simulated/floor/plating/asteroid/snow/ice_world
	atmos_mode = ATMOS_MODE_EXPOSED_TO_ENVIRONMENT
	atmos_environment = ENVIRONMENT_COLD
	defer_change = 1
	mineralChance = 18
	mineralSpawnChanceList = list(
		/turf/simulated/mineral/iron/ice_world = 34,
		/turf/simulated/mineral/silver/ice_world = 20,
		/turf/simulated/mineral/titanium/ice_world = 18,
		/turf/simulated/mineral/gold/ice_world = 14,
		/turf/simulated/mineral/diamond/ice_world = 10,
		/turf/simulated/mineral/bscrystal/ice_world = 4,
	)

/turf/simulated/mineral/iron/ice_world
	icon = 'icons/turf/walls/ice_rock.dmi'
	should_reset_color = FALSE
	environment_type = "snow"
	turf_type = /turf/simulated/floor/plating/asteroid/snow/ice_world
	baseturf = /turf/simulated/floor/plating/asteroid/snow/ice_world
	atmos_mode = ATMOS_MODE_EXPOSED_TO_ENVIRONMENT
	atmos_environment = ENVIRONMENT_COLD
	defer_change = 1

/turf/simulated/mineral/silver/ice_world
	icon = 'icons/turf/walls/ice_rock.dmi'
	should_reset_color = FALSE
	environment_type = "snow"
	turf_type = /turf/simulated/floor/plating/asteroid/snow/ice_world
	baseturf = /turf/simulated/floor/plating/asteroid/snow/ice_world
	atmos_mode = ATMOS_MODE_EXPOSED_TO_ENVIRONMENT
	atmos_environment = ENVIRONMENT_COLD
	defer_change = 1

/turf/simulated/mineral/titanium/ice_world
	icon = 'icons/turf/walls/ice_rock.dmi'
	should_reset_color = FALSE
	environment_type = "snow"
	turf_type = /turf/simulated/floor/plating/asteroid/snow/ice_world
	baseturf = /turf/simulated/floor/plating/asteroid/snow/ice_world
	atmos_mode = ATMOS_MODE_EXPOSED_TO_ENVIRONMENT
	atmos_environment = ENVIRONMENT_COLD
	defer_change = 1

/turf/simulated/mineral/gold/ice_world
	icon = 'icons/turf/walls/ice_rock.dmi'
	should_reset_color = FALSE
	environment_type = "snow"
	turf_type = /turf/simulated/floor/plating/asteroid/snow/ice_world
	baseturf = /turf/simulated/floor/plating/asteroid/snow/ice_world
	atmos_mode = ATMOS_MODE_EXPOSED_TO_ENVIRONMENT
	atmos_environment = ENVIRONMENT_COLD
	defer_change = 1

/turf/simulated/mineral/diamond/ice_world
	icon = 'icons/turf/walls/ice_rock.dmi'
	should_reset_color = FALSE
	environment_type = "snow"
	turf_type = /turf/simulated/floor/plating/asteroid/snow/ice_world
	baseturf = /turf/simulated/floor/plating/asteroid/snow/ice_world
	atmos_mode = ATMOS_MODE_EXPOSED_TO_ENVIRONMENT
	atmos_environment = ENVIRONMENT_COLD
	defer_change = 1

/turf/simulated/mineral/bscrystal/ice_world
	icon = 'icons/turf/walls/ice_rock.dmi'
	should_reset_color = FALSE
	environment_type = "snow"
	turf_type = /turf/simulated/floor/plating/asteroid/snow/ice_world
	baseturf = /turf/simulated/floor/plating/asteroid/snow/ice_world
	atmos_mode = ATMOS_MODE_EXPOSED_TO_ENVIRONMENT
	atmos_environment = ENVIRONMENT_COLD
	defer_change = 1

/// Местные медведи не грызутся с остальной фауной планеты.
/mob/living/simple_animal/hostile/bear/polar/ice_world
	faction = list("mining")
	maxHealth = 110
	health = 110
	gold_core_spawnable = NO_SPAWN

/// Ящик полярников: снаряжение для холода и немного находок.
/obj/structure/closet/crate/ice_world_cache
	name = "expedition crate"

/obj/structure/closet/crate/ice_world_cache/get_ru_names()
	return alist(
		NOMINATIVE = "ящик экспедиции",
		GENITIVE = "ящика экспедиции",
		DATIVE = "ящику экспедиции",
		ACCUSATIVE = "ящик экспедиции",
		INSTRUMENTAL = "ящиком экспедиции",
		PREPOSITIONAL = "ящике экспедиции",
	)

/obj/structure/closet/crate/ice_world_cache/populate_contents()
	new /obj/item/clothing/suit/hooded/wintercoat(src)
	new /obj/item/pickaxe(src)
	new /obj/item/storage/firstaid/regular(src)
	if(prob(50))
		new /obj/item/stack/ore/bluespace_crystal(src, rand(1, 2))
	if(prob(30))
		var/board = pickweight(GLOB.ship_salvage_loot)
		new board(src)

/// Буран ледяной планеты: тот же, что на снежных картах, но без сугробов на каждом шагу —
/// они копились бы до конца раунда на уровне, где никого нет.
/datum/weather/snow_storm/ice_world
	probability = 0
	area_type = /area/ice_world
	protected_areas = list()
	snow_per_tick = 0

/datum/weather/snow_storm/ice_world/can_weather_act(mob/living/mob_to_check)
	return ..() && !isanimal(mob_to_check)

/obj/overmap/planet/ice
	name = "ice planet"
	desc = "Промёрзшая планета: снежные равнины, ледяные озёра и бураны. Под снегом — богатые жилы."
	icon_state = "ice"
	map_color = "#bfe3ff"
	surface_area_type = /area/ice_world
	surface_weather = list(/datum/weather/snow_storm/ice_world = 100)
	var/surface_building = FALSE
	var/designation
	/// Места (x, y) погибших полярников: люди создаются отдельно, уже на готовом уровне.
	var/list/casualties = list()

/obj/overmap/planet/ice/Initialize(mapload)
	designation = "[pick("Борей", "Нифльхейм", "Гелиада", "Морана", "Криос")]-[rand(100, 999)]"
	name = "planet [designation]"
	return ..()

/obj/overmap/planet/ice/get_ru_names()
	return alist(
		NOMINATIVE = "планета [designation]",
		GENITIVE = "планеты [designation]",
		DATIVE = "планете [designation]",
		ACCUSATIVE = "планету [designation]",
		INSTRUMENTAL = "планетой [designation]",
		PREPOSITIONAL = "планете [designation]",
	)

/obj/overmap/planet/ice/sky_state()
	return "planet_ice"

/obj/overmap/planet/ice/surface_z()
	return surface_ready ? z_level : null

/obj/overmap/planet/ice/surface_floor_type()
	return /turf/simulated/floor/plating/asteroid/snow/ice_world

/// Уровень поверхности дорогой, поэтому он строится только тогда, когда к планете кто-то подлетел.
/obj/overmap/planet/ice/capture_derelicts(elapsed)
	if(surface_ready)
		return ..()
	if(surface_building || !has_visitor())
		return
	surface_building = TRUE
	INVOKE_ASYNC(src, PROC_REF(generate_surface))

/obj/overmap/planet/ice/proc/has_visitor()
	if(!sector)
		return FALSE
	var/list/center = sky_center()
	for(var/obj/overmap/entity/vessel as anything in SSovermap.vessels)
		if(QDELETED(vessel) || vessel.sector != sector || !vessel.movable || !isturf(vessel.loc) || istype(vessel, /obj/overmap/entity/feature))
			continue
		var/turf/spot = vessel.get_overmap_turf()
		if(spot && sqrt((spot.x - center[1]) ** 2 + (spot.y - center[2]) ** 2) <= ICE_WORLD_BUILD_RANGE)
			return TRUE
	return FALSE

/obj/overmap/planet/ice/proc/generate_surface()
	surface_building = TRUE
	var/level = GLOB.space_manager.add_new_zlevel("Ice world [UID()]", UNAFFECTED, list(BLOCK_TELEPORT))
	apply_terrain(level, terrain_text(), TRUE)
	if(QDELETED(src))
		return
	for(var/list/spot as anything in casualties)
		new /obj/effect/mob_spawn/human/miner(locate(spot[1], spot[2], level))
	z_level = level
	surface_ready = TRUE
	log_world("Overmap: ice planet surface generated on z [z_level].")

/obj/overmap/planet/ice/proc/terrain_text()
	var/rocks = rustg_cnoise_generate(ICE_WORLD_ROCK_CHANCE, "6", "4", "3", "[world.maxx]", "[world.maxy]")
	var/glaciers = rustg_cnoise_generate(ICE_WORLD_ICE_CHANCE, "5", "4", "3", "[world.maxx]", "[world.maxy]")
	var/center_x = round(world.maxx / 2)
	var/center_y = round(world.maxy / 2)
	var/list/lakes = lake_marks(center_x, center_y)
	var/list/camps = camp_marks(center_x, center_y)
	var/floor_path = "/turf/simulated/floor/plating/asteroid/snow/ice_world"
	var/camp_path = "/turf/simulated/floor/plating/ice_world"
	var/area_path = "[surface_area_type]"
	var/list/lines = list(
		"\"a\" = ([floor_path],[area_path])",
		"\"b\" = (/turf/simulated/mineral/random/ice_world,[area_path])",
		"\"c\" = (/turf/simulated/mineral/ice_world,[area_path])",
		"\"d\" = (/obj/structure/flora/tree/pine,[floor_path],[area_path])",
		"\"e\" = (/mob/living/simple_animal/hostile/bear/polar/ice_world,[floor_path],[area_path])",
		"\"f\" = (/turf/simulated/floor/plating/ice/ice_world,[area_path])",
		"\"g\" = (/obj/structure/flora/rock/icy,[floor_path],[area_path])",
		"\"h\" = (/mob/living/simple_animal/hostile/asteroid/basilisk/watcher/icewing,[floor_path],[area_path])",
		"\"i\" = (/mob/living/simple_animal/hostile/asteroid/marrowweaver/frost,[floor_path],[area_path])",
		"\"p\" = ([camp_path],[area_path])",
		"\"w\" = (/turf/simulated/wall/ice,[area_path])",
		"\"l\" = (/obj/structure/closet/crate/ice_world_cache,[camp_path],[area_path])",
		"\"n\" = (/obj/machinery/space_heater,[camp_path],[area_path])",
		"",
		"(1,1,1) = {\"",
	)
	for(var/y in world.maxy to 1 step -1)
		var/list/row = list()
		for(var/x in 1 to world.maxx)
			var/index = world.maxx * (y - 1) + x
			if(camps[index])
				row += camps[index] == "m" ? "p" : camps[index]
				if(camps[index] == "m")
					casualties += list(list(x, y))
				continue
			var/edge = x <= ICE_WORLD_EDGE || y <= ICE_WORLD_EDGE || x > world.maxx - ICE_WORLD_EDGE || y > world.maxy - ICE_WORLD_EDGE
			var/cleared = abs(x - center_x) <= ICE_WORLD_CLEARING && abs(y - center_y) <= ICE_WORLD_CLEARING
			if(lakes[index] && !edge)
				row += "f"
				continue
			if(edge || (!cleared && rocks[index] != "0"))
				row += glaciers[index] != "0" ? "c" : "b"
				continue
			if(cleared)
				row += "a"
				continue
			if(prob(ICE_WORLD_TREE_CHANCE))
				row += "d"
				continue
			if(prob(ICE_WORLD_STONE_CHANCE))
				row += "g"
				continue
			var/near_landing = abs(x - center_x) <= ICE_WORLD_CLEARING + ICE_WORLD_MOB_CLEARANCE && abs(y - center_y) <= ICE_WORLD_CLEARING + ICE_WORLD_MOB_CLEARANCE
			row += (!near_landing && prob(ICE_WORLD_MOB_CHANCE)) ? pick("e", "e", "h", "i") : "a"
		lines += jointext(row, "")
		CHECK_TICK
	lines += "\"}"
	return jointext(lines, "\n")

/// Клетки ледяных озёр: ленивый эллипс с рваным берегом.
/obj/overmap/planet/ice/proc/lake_marks(center_x, center_y)
	var/list/marks = new(world.maxx * world.maxy)
	var/reach = ICE_WORLD_EDGE + ICE_WORLD_LAKE_RADIUS_MAX + 1
	for(var/lake in 1 to ICE_WORLD_LAKES)
		var/lake_x = rand(reach, world.maxx - reach)
		var/lake_y = rand(reach, world.maxy - reach)
		if(abs(lake_x - center_x) <= ICE_WORLD_CLEARING + reach && abs(lake_y - center_y) <= ICE_WORLD_CLEARING + reach)
			continue
		var/radius_x = rand(ICE_WORLD_LAKE_RADIUS_MIN, ICE_WORLD_LAKE_RADIUS_MAX)
		var/radius_y = rand(ICE_WORLD_LAKE_RADIUS_MIN, ICE_WORLD_LAKE_RADIUS_MAX)
		for(var/x in lake_x - radius_x to lake_x + radius_x)
			for(var/y in lake_y - radius_y to lake_y + radius_y)
				if(((x - lake_x) / radius_x) ** 2 + ((y - lake_y) / radius_y) ** 2 <= 1 + rand() * 0.3)
					marks[world.maxx * (y - 1) + x] = TRUE
	return marks

/// Клетки заброшенных лагерей экспедиции: индекс -> символ карты.
/obj/overmap/planet/ice/proc/camp_marks(center_x, center_y)
	var/static/list/plan = list(
		"aaaaaaaaa",
		"awwwwwwwa",
		"awlppmpwa",
		"awppppppa",
		"awnpplpwa",
		"awwwwwwwa",
		"aaaaaaaaa",
	)
	var/list/marks = new(world.maxx * world.maxy)
	var/width = length(plan[1])
	var/height = length(plan)
	for(var/camp in 1 to ICE_WORLD_CAMPS)
		var/left = rand(ICE_WORLD_EDGE + 1, world.maxx - ICE_WORLD_EDGE - width)
		var/bottom = rand(ICE_WORLD_EDGE + 1, world.maxy - ICE_WORLD_EDGE - height)
		if(abs(left - center_x) <= ICE_WORLD_CLEARING + width && abs(bottom - center_y) <= ICE_WORLD_CLEARING + height)
			continue
		for(var/row in 1 to height)
			for(var/column in 1 to width)
				marks[world.maxx * (bottom + height - row - 1) + left + column - 1] = plan[row][column]
	return marks

/obj/overmap/entity/planet_station/ice
	name = "ice planet surface"
	desc = "Поверхность ледяной планеты."
	map_color = "#bfe3ff"

/obj/overmap/entity/planet_station/ice/add_overmap_components()
	AddComponent(/datum/component/overmap_sensors)
	AddComponent(/datum/component/overmap_dock_host, OVERMAP_DOCK_Z_PLANET, null, TRUE, TRUE)

/obj/overmap/entity/planet_station/ice/get_ru_names()
	return alist(
		NOMINATIVE = "поверхность ледяной планеты",
		GENITIVE = "поверхности ледяной планеты",
		DATIVE = "поверхности ледяной планеты",
		ACCUSATIVE = "поверхность ледяной планеты",
		INSTRUMENTAL = "поверхностью ледяной планеты",
		PREPOSITIONAL = "поверхности ледяной планеты",
	)

/// Ледяная планета в диких зонах системы вместе с площадкой для посадки.
/proc/place_overmap_ice_planet(datum/overmap_sector/sector)
	var/obj/overmap/planet/ice/planet = place_overmap_planet(sector, /obj/overmap/planet/ice)
	if(!planet)
		return null
	var/obj/overmap/entity/planet_station/ice/surface = new(pick(planet.footprint_turfs()))
	surface.planet = planet
	surface.movable = FALSE
	surface.halted = TRUE
	planet.outpost = surface
	surface.apply_overmap_identity("Поверхность [planet.designation]", COLOR_WHITE, "event", FALSE, FALSE, null, TRUE)
	sector.add_object(surface, surface.loc)
	return planet

#undef ICE_WORLD_EDGE
#undef ICE_WORLD_CLEARING
#undef ICE_WORLD_ROCK_CHANCE
#undef ICE_WORLD_ICE_CHANCE
#undef ICE_WORLD_TREE_CHANCE
#undef ICE_WORLD_STONE_CHANCE
#undef ICE_WORLD_MOB_CHANCE
#undef ICE_WORLD_MOB_CLEARANCE
#undef ICE_WORLD_LAKES
#undef ICE_WORLD_LAKE_RADIUS_MIN
#undef ICE_WORLD_LAKE_RADIUS_MAX
#undef ICE_WORLD_CAMPS
#undef ICE_WORLD_BUILD_RANGE
