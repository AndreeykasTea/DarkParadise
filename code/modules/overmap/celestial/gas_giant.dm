/// Газовый гигант: поверхности нет, сесть нельзя. Верхняя атмосфера — плотная плазменная
/// дымка: газозаборник заправляет двигатели, но сопла греются, а корабль вязнет.
/obj/overmap/planet/gas_giant
	name = "газовый гигант"
	desc = "Огромный шар водорода и плазмы. Поверхности нет — только всё более плотные слои облаков."
	icon_state = "gas_giant"
	map_color = "#c99a64"
	var/datum/nebula_cloud/plasma/gas_giant/atmosphere

/obj/overmap/planet/gas_giant/get_ru_names()
	return alist(
		NOMINATIVE = "газовый гигант",
		GENITIVE = "газового гиганта",
		DATIVE = "газовому гиганту",
		ACCUSATIVE = "газовый гигант",
		INSTRUMENTAL = "газовым гигантом",
		PREPOSITIONAL = "газовом гиганте",
	)

/obj/overmap/planet/gas_giant/Initialize(mapload)
	. = ..()
	name = "[pick("Тарсис", "Кефей", "Ауранос", "Беллатор", "Нерей")] [pick("Б", "В", "Г")]"

/obj/overmap/planet/gas_giant/Destroy()
	QDEL_NULL(atmosphere)
	return ..()

/obj/overmap/planet/gas_giant/sky_state()
	return "planet_gas"

/obj/overmap/planet/gas_giant/surface_z()
	return null

/obj/overmap/planet/gas_giant/pull_drifters()
	return

/// Поверхности нет: упавшее уходит в облака и больше не возвращается.
/obj/overmap/planet/gas_giant/drop_onto_surface(atom/movable/thing, turf/landing)
	for(var/mob/living/victim as anything in thing.get_all_contents_type(/mob/living))
		to_chat(victim, span_userdanger("Вы падаете в облака [declent_ru(GENITIVE)]. Давление раздавливает вас раньше, чем вы успеваете увидеть дно."))
		victim.ghostize(FALSE)
	qdel(thing)

/// Атмосфера: облако плотностью от края (0.3) к центру (1) на всём диске и кольцо дымки вокруг.
/obj/overmap/planet/gas_giant/proc/build_atmosphere()
	atmosphere = new(sector)
	var/list/center = sky_center()
	var/reach = footprint / 2 + 1
	var/turf/middle = locate(round(center[1]), round(center[2]), z)
	if(!middle)
		return
	for(var/turf/cell as anything in RANGE_TURFS(CEILING(reach, 1), middle))
		if(!sector.in_spawn_area(cell))
			continue
		var/distance = sqrt((cell.x - center[1]) ** 2 + (cell.y - center[2]) ** 2)
		if(distance > reach)
			continue
		atmosphere.set_cell(cell, round(clamp(1 - distance / reach, 0.15, 1), 0.01))

/datum/nebula_cloud/plasma/gas_giant
	name = "атмосфера газового гиганта"
	show_markers = FALSE

/datum/nebula_cloud/plasma/gas_giant/affect(obj/overmap/entity/vessel, density)
	. = ..()
	if(!vessel.movable || vessel.halted)
		return
	var/keep = 1 - OVERMAP_GAS_GIANT_DRAG * density
	vessel.speed[1] *= keep
	vessel.speed[2] *= keep

/// Газовый гигант в диких зонах системы.
/proc/place_overmap_gas_giant(datum/overmap_sector/sector)
	var/obj/overmap/planet/gas_giant/giant = place_overmap_planet(sector, /obj/overmap/planet/gas_giant)
	giant?.build_atmosphere()
	return giant

/// Планета в диких зонах системы: свободный участок без объектов и туманностей.
/proc/place_overmap_planet(datum/overmap_sector/sector, planet_type)
	var/footprint = OVERMAP_LAVALAND_FOOTPRINT
	for(var/attempt in 1 to OVERMAP_PLANET_TRIES)
		var/turf/origin = sector.get_random_open_turf(sector.core_radius ? TRUE : null)
		if(!origin)
			return null
		var/turf/far_corner = locate(origin.x + footprint, origin.y + footprint, origin.z)
		if(!sector.in_spawn_area(far_corner))
			continue
		var/clear = TRUE
		for(var/turf/spot as anything in block(locate(origin.x - 1, origin.y - 1, origin.z), far_corner))
			if(sector.turf_occupied(spot) || length(sector.nebula_index?["[spot.x],[spot.y]"]))
				clear = FALSE
				break
		if(!clear)
			continue
		var/obj/overmap/planet/planet = new planet_type(origin)
		sector.add_object(planet, origin)
		return planet
	return null
