/datum/overmap_sector
	var/name = "Local space"
	var/id = "local"
	var/size = OVERMAP_DEFAULT_SIZE
	var/z_level = 0
	var/origin_x = 1
	var/origin_y = 1
	var/datum/turf_reservation/reservation
	var/access_flags = OVERMAP_ACCESS_PUBLIC

	var/sector_kind = OVERMAP_SECTOR_KIND_STATION

	var/ruin_spawn_weight = 0

	var/list/hazard_clusters
	var/hazard_spawn_weight = 0
	var/list/obj/overmap/objects = list()
	var/area/overmap/map_area

	var/tile_travel = 1
	/// Звёзды, чёрные дыры и туманности генерируются в этом секторе.
	var/spawns_celestials = FALSE
	/// Радиус обжитого ядра (клеток от центра): дальше — дикие зоны, звёзды и дикие руины.
	var/core_radius = 0
	/// Облака туманностей сектора.
	var/list/datum/nebula_cloud/nebula_clouds
	/// "x,y" клетки -> list(облака), для быстрого поиска плотности газа.
	var/list/nebula_index

	var/list/datum/overmap_sector_message/comms_messages = list()
	var/list/hazard_shapes
	var/parallax_stars = "layer2"
	var/list/parallax_tint
	var/engine_dampening = FALSE
	var/centcom_blackout = FALSE

/datum/overmap_sector/New(sector_id, sector_name, sector_size, sector_access)
	if(sector_id)
		id = sector_id
	if(sector_name)
		name = sector_name
	if(sector_size)
		size = sector_size
	if(!isnull(sector_access))
		access_flags = sector_access
	build_map()

/datum/overmap_sector/Destroy()
	QDEL_LIST(nebula_clouds)
	for(var/obj/overmap/overmap_object as anything in objects)
		qdel(overmap_object)
	objects.Cut()
	QDEL_LIST(comms_messages)
	map_area = null
	QDEL_NULL(reservation)
	return ..()

/datum/overmap_sector/proc/add_comms_message(datum/overmap_sector_message/message)
	if(!message)
		return
	comms_messages += message
	while(length(comms_messages) > OVERMAP_COMMS_MAX_MESSAGES)
		var/datum/overmap_sector_message/old = comms_messages[1]
		comms_messages.Cut(1, 2)
		qdel(old)
	for(var/obj/machinery/overmap_intercom/panel as anything in GLOB.overmap_intercoms)
		if(QDELETED(panel))
			continue
		if(panel.get_comms_sector() != src)
			continue
		panel.on_sector_message(message)

/datum/overmap_sector/proc/build_map()
	var/span = size + OVERMAP_VIEW_PAD
	reservation = SSmapping.request_turf_block_reservation(span, span, 1, turf_type_override = /turf/space, noisy = FALSE)
	var/turf/bottom_left
	if(reservation && length(reservation.bottom_left_turfs))
		bottom_left = reservation.bottom_left_turfs[1]
	if(!bottom_left)
		CRASH("Overmap: failed to reserve a [span]x[span] block for sector [id].")
	origin_x = bottom_left.x
	origin_y = bottom_left.y
	z_level = bottom_left.z

	map_area = new /area/overmap
	map_area.name = "Overmap - [name]"
	map_area.overmap_size = size
	map_area.overmap_origin_x = origin_x
	map_area.overmap_origin_y = origin_y

	var/max_x = origin_x + span - 1
	var/max_y = origin_y + span - 1
	for(var/turf/old_turf as anything in block(locate(origin_x, origin_y, z_level), locate(max_x, max_y, z_level)))
		var/area/old_area = get_area(old_turf)
		var/local_x = old_turf.x - origin_x + 1
		var/local_y = old_turf.y - origin_y + 1
		var/in_map = local_x <= size && local_y <= size
		var/is_rim = in_map && (local_x == 1 || local_y == 1 || local_x == size || local_y == size)
		var/turf/new_turf
		if(!in_map)
			new_turf = old_turf.ChangeTurf(/turf/simulated/floor/indestructible/hyperspace, FALSE, FALSE, CHANGETURF_IGNORE_AIR)
		else if(is_rim)
			new_turf = old_turf.ChangeTurf(/turf/simulated/floor/indestructible/overmap/edge, FALSE, FALSE, CHANGETURF_IGNORE_AIR)
		else
			new_turf = old_turf.ChangeTurf(/turf/simulated/floor/indestructible/overmap, FALSE, FALSE, CHANGETURF_IGNORE_AIR)
		new_turf.change_area(old_area, map_area)
		new_turf.name = "[local_x]-[local_y]"
		if(in_map && istype(new_turf, /turf/simulated/floor/indestructible/overmap))
			var/turf/simulated/floor/indestructible/overmap/map_turf = new_turf
			map_turf.add_edge_numbers()
		CHECK_TICK

/datum/overmap_sector/proc/locate_local(local_x, local_y)
	return locate(origin_x + local_x - 1, origin_y + local_y - 1, z_level)

/datum/overmap_sector/proc/coord_x(turf/spot)
	if(!spot)
		return 0
	return spot.x - origin_x + 1

/datum/overmap_sector/proc/coord_y(turf/spot)
	if(!spot)
		return 0
	return spot.y - origin_y + 1

/datum/overmap_sector/proc/contains_turf(turf/spot)
	if(!spot || spot.z != z_level)
		return FALSE
	return spot.x >= origin_x && spot.x <= reserved_max_x() && spot.y >= origin_y && spot.y <= reserved_max_y()

/datum/overmap_sector/proc/reserved_max_x()
	return origin_x + size + OVERMAP_VIEW_PAD - 1

/datum/overmap_sector/proc/reserved_max_y()
	return origin_y + size + OVERMAP_VIEW_PAD - 1

/// Клетки, по которым могут ходить объекты: весь сектор без обода. Единственное определение
/// границ сектора — остальные (мировые координаты, зона генерации) выводятся отсюда.
/datum/overmap_sector/proc/cell_min_x()
	return origin_x + 1

/datum/overmap_sector/proc/cell_max_x()
	return origin_x + size - 2

/datum/overmap_sector/proc/cell_min_y()
	return origin_y + 1

/datum/overmap_sector/proc/cell_max_y()
	return origin_y + size - 2

/datum/overmap_sector/proc/contains_cell(cell_x, cell_y)
	return cell_x >= cell_min_x() && cell_x <= cell_max_x() && cell_y >= cell_min_y() && cell_y <= cell_max_y()

/// Клетка годится для генерации (звёзды, опасности, точки появления): не ближе OVERMAP_EDGE к ободу.
/datum/overmap_sector/proc/in_spawn_area(turf/spot)
	if(!spot || spot.z != z_level)
		return FALSE
	return spot.x >= origin_x + OVERMAP_EDGE && spot.x <= origin_x + size - OVERMAP_EDGE - 1 \
		&& spot.y >= origin_y + OVERMAP_EDGE && spot.y <= origin_y + size - OVERMAP_EDGE - 1

/datum/overmap_sector/proc/spawn_area_turfs()
	return block(locate(origin_x + OVERMAP_EDGE, origin_y + OVERMAP_EDGE, z_level), locate(origin_x + size - OVERMAP_EDGE - 1, origin_y + size - OVERMAP_EDGE - 1, z_level))

/// Центр системы (клетка): вокруг него — обжитое ядро.
/datum/overmap_sector/proc/core_turf()
	return locate_local(round(size / 2) + 1, round(size / 2) + 1)

/// Расстояние клетки от центра системы, в клетках.
/datum/overmap_sector/proc/core_distance(turf/spot)
	var/turf/center = core_turf()
	if(!spot || !center)
		return 0
	return sqrt((spot.x - center.x) ** 2 + (spot.y - center.y) ** 2)

/// Клетка в диких зонах (за ядром) — там звёзды, туманности и дикие руины.
/datum/overmap_sector/proc/in_wilds(turf/spot)
	return core_distance(spot) > core_radius

/datum/overmap_sector/proc/turf_occupied(turf/open_turf)
	if(!open_turf)
		return TRUE
	if(locate(/obj/overmap) in open_turf)
		return TRUE
	for(var/obj/overmap/planet/planet as anything in objects)
		if(istype(planet) && planet.covers_turf(open_turf))
			return TRUE
	for(var/obj/overmap/celestial/body as anything in GLOB.overmap_celestials)
		if(body.sector == src && body.covers_turf(open_turf))
			return TRUE
	return FALSE

/datum/overmap_sector/proc/get_centered_footprint_origin(footprint)
	var/local_x = 1 + round((size - footprint) / 2)
	var/local_y = 1 + round((size - footprint) / 2)
	local_x = clamp(local_x, OVERMAP_EDGE + 1, size - OVERMAP_EDGE - footprint + 1)
	local_y = clamp(local_y, OVERMAP_EDGE + 1, size - OVERMAP_EDGE - footprint + 1)
	return locate_local(local_x, local_y)

/datum/overmap_sector/proc/get_turf_near(turf/anchor, min_dist, max_dist, obj/overmap/planet/avoid_planet)
	if(!anchor)
		return get_random_open_turf()
	var/list/candidates = list()
	for(var/turf/open_turf as anything in spawn_area_turfs())
		if(turf_occupied(open_turf))
			continue
		if(avoid_planet?.covers_turf(open_turf))
			continue
		var/dist = max(abs(open_turf.x - anchor.x), abs(open_turf.y - anchor.y))
		if(dist >= min_dist && dist <= max_dist)
			candidates += open_turf
	if(length(candidates))
		return pick(candidates)
	return get_random_open_turf()

/// Свободная клетка зоны генерации. wilds: TRUE — только дикие зоны, FALSE — только ядро, null — любая.
/datum/overmap_sector/proc/get_random_open_turf(wilds = null)
	var/list/candidates = list()
	for(var/turf/open_turf as anything in spawn_area_turfs())
		if(!isnull(wilds) && in_wilds(open_turf) != wilds)
			continue
		if(turf_occupied(open_turf))
			continue
		candidates += open_turf
	if(!length(candidates))
		if(!isnull(wilds))
			return get_random_open_turf()
		return locate(rand(origin_x + OVERMAP_EDGE, origin_x + size - OVERMAP_EDGE - 1), rand(origin_y + OVERMAP_EDGE, origin_y + size - OVERMAP_EDGE - 1), z_level)
	return pick(candidates)

/datum/overmap_sector/proc/get_edge_band_turf(min_inset = 2, max_inset = 3)
	var/low_x = origin_x + OVERMAP_EDGE
	var/low_y = origin_y + OVERMAP_EDGE
	var/high_x = origin_x + size - OVERMAP_EDGE - 1
	var/high_y = origin_y + size - OVERMAP_EDGE - 1
	var/list/candidates = list()
	for(var/turf/open_turf as anything in spawn_area_turfs())
		if(turf_occupied(open_turf))
			continue
		if(locate(/obj/overmap/entity/hyperrelay) in range(1, open_turf))
			continue
		var/edge_dist = min(open_turf.x - low_x, high_x - open_turf.x, open_turf.y - low_y, high_y - open_turf.y)
		if(edge_dist < min_inset || edge_dist > max_inset)
			continue
		candidates += open_turf
	if(length(candidates))
		return pick(candidates)
	return get_random_open_turf()

/datum/overmap_sector/proc/get_turf_at(coord_x, coord_y)
	coord_x = clamp(coord_x, 1, size)
	coord_y = clamp(coord_y, 1, size)
	return locate_local(coord_x, coord_y)

/datum/overmap_sector/proc/get_nearest_open_turf(want_x, want_y)
	var/turf/start = get_turf_at(want_x, want_y)
	if(start && !turf_occupied(start))
		return start
	var/turf/best
	var/best_dist = INFINITY
	for(var/turf/open_turf as anything in get_map_turfs())
		if(turf_occupied(open_turf))
			continue
		var/dist = max(abs(coord_x(open_turf) - want_x), abs(coord_y(open_turf) - want_y))
		if(dist >= best_dist)
			continue
		best_dist = dist
		best = open_turf
	return best || start

/datum/overmap_sector/proc/add_object(obj/overmap/overmap_object, turf/target)
	if(istype(overmap_object, /obj/overmap/feature/hazard))
		hazard_clusters = null
		hazard_shapes = null
	overmap_object.sector = src
	objects |= overmap_object
	if(target)
		overmap_object.forceMove(target)
	if(istype(overmap_object, /obj/overmap/entity))
		var/obj/overmap/entity/token = overmap_object
		SSovermap?.ensure_host_space(token)

/datum/overmap_sector/proc/remove_object(obj/overmap/overmap_object)
	if(istype(overmap_object, /obj/overmap/feature/hazard))
		hazard_clusters = null
		hazard_shapes = null
	objects -= overmap_object
	if(overmap_object.sector == src)
		overmap_object.sector = null

/// Мировые координаты (тайлы) края сектора: list(min_x, min_y, max_x, max_y) — внешние края крайних клеток.
/datum/overmap_sector/proc/world_bounds()
	var/span = OVERMAP_TILE_SPAN * tile_travel
	return list((cell_min_x() - OVERMAP_TILE_EDGE) * span, (cell_min_y() - OVERMAP_TILE_EDGE) * span, (cell_max_x() + OVERMAP_TILE_EDGE) * span, (cell_max_y() + OVERMAP_TILE_EDGE) * span)

/datum/overmap_sector/proc/contains_world(world_x, world_y, margin = 0)
	var/list/edges = world_bounds()
	return world_x >= edges[1] - margin && world_x < edges[3] + margin && world_y >= edges[2] - margin && world_y < edges[4] + margin

/// Точка, перенесённая внутрь сектора (за край системы ничего не уходит — там нет телепортов).
/datum/overmap_sector/proc/clamp_world(world_x, world_y)
	var/list/edges = world_bounds()
	var/span = OVERMAP_TILE_SPAN * tile_travel
	var/inset = span * OVERMAP_MOVE_RESOLUTION
	return list(clamp(world_x, edges[1] + inset, edges[3] - inset), clamp(world_y, edges[2] + inset, edges[4] - inset))

/// Насколько глубоко точка зашла в пограничную полосу: 0 — внутри системы, 1 — у самого края.
/// Второй и третий элементы — направление «наружу» (единичный вектор по ближайшему краю).
/datum/overmap_sector/proc/border_depth(world_x, world_y)
	var/list/edges = world_bounds()
	var/band = OVERMAP_BORDER_DEPTH * OVERMAP_TILE_SPAN * tile_travel
	var/list/gaps = list(world_x - edges[1], world_y - edges[2], edges[3] - world_x, edges[4] - world_y)
	var/nearest = 1
	for(var/i in 2 to 4)
		if(gaps[i] < gaps[nearest])
			nearest = i
	var/depth = clamp(1 - gaps[nearest] / band, 0, 1)
	var/static/list/outward = list(list(-1, 0), list(0, -1), list(1, 0), list(0, 1))
	var/list/out_dir = outward[nearest]
	return list(depth, out_dir[1], out_dir[2])

/datum/overmap_sector/proc/turf_at_world(world_x, world_y)
	var/span = OVERMAP_TILE_SPAN * tile_travel
	return locate(round(world_x / span, 1), round(world_y / span, 1), z_level)

/datum/overmap_sector/proc/get_map_turfs()
	return block(locate_local(1, 1), locate_local(size, size))

/datum/overmap_sector/proc/populate_roundstart()
	return

/datum/overmap_sector/proc/can_spawn_static_hazards()
	return sector_kind != OVERMAP_SECTOR_KIND_SERVICE

/// Звёздная система станции — одно непрерывное пространство: в центре станция и Лаваленд,
/// вокруг — дикие зоны со звёздами, туманностями, опасностями и руинами. Краёв-телепортов нет,
/// у границы системы растёт сопротивление (OVERMAP_BORDER_DEPTH).
/datum/overmap_sector/station
	id = OVERMAP_SECTOR_ID_STATION
	name = "Эпсилон Лукусты"
	size = OVERMAP_SYSTEM_SIZE
	tile_travel = OVERMAP_SYSTEM_TILE_TRAVEL
	core_radius = OVERMAP_SYSTEM_CORE_RADIUS
	spawns_celestials = TRUE
	ruin_spawn_weight = 1.3
	hazard_spawn_weight = 1

/datum/overmap_sector/station/populate_roundstart()
	spawn_overmap_celestials(src)
	if(can_spawn_static_hazards())
		spawn_static_overmap_hazards(src)
	SSovermap.spawn_derelicts(src)
	SSovermap.spawn_overmap_ruins(src)

/datum/overmap_sector/service
	id = OVERMAP_SECTOR_ID_SERVICE
	name = "Дальний космос Эпсилон Лукусты"
	size = OVERMAP_SECTOR_SERVICE_SIZE
	sector_kind = OVERMAP_SECTOR_KIND_SERVICE
	access_flags = OVERMAP_ACCESS_CENTCOM | OVERMAP_ACCESS_SYNDICATE
	parallax_stars = "stars_rich"
	parallax_tint = list(0.7, 0.8, 1.1)

/// Дикие секторы вне системы станции (неизвестный сектор за горизонтом событий).
/datum/overmap_sector/wilderness
	size = OVERMAP_SECTOR_WILDERNESS_SIZE
	sector_kind = OVERMAP_SECTOR_KIND_WILDERNESS
	spawns_celestials = TRUE
	ruin_spawn_weight = 2
	hazard_spawn_weight = 1
	tile_travel = OVERMAP_SYSTEM_TILE_TRAVEL
	parallax_stars = "stars_sparse"
	parallax_tint = list(1.2, 0.55, 0.9)

/datum/overmap_sector/wilderness/populate_roundstart()
	spawn_overmap_celestials(src)
	spawn_static_overmap_hazards(src)
	SSovermap.spawn_overmap_ruins(src)
