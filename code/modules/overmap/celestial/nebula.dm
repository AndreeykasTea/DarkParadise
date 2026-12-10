/// Граница облака на радаре: плотность, с которой газ уже считается туманностью.
#define NEBULA_EDGE_DENSITY 0.15
/// Пыль: доля скорости, гасимая за секунду при плотности 1.
#define NEBULA_DUST_DRAG 0.04
/// Ионы: с этой плотности начинаются разряды по машинам корабля.
#define NEBULA_ION_DISCHARGE_DENSITY 0.6
#define NEBULA_ION_DISCHARGE_CHANCE 30
/// Ионы: с этой плотности транспондеры не читаются (IFF «молчит»), а связь идёт с помехами.
#define NEBULA_ION_MASK_DENSITY 0.3
/// Плазма: топливо, которое газозаборник набирает за секунду при плотности 1.
#define NEBULA_PLASMA_SCOOP_RATE 6
/// Холод: пожары гасятся в отсеках с давлением ниже этого (пробоины).
#define NEBULA_COLD_BREACH_PRESSURE 40

/// Облако туманности: клетки сектора с плотностью газа 0..1. Плотность в любой точке —
/// гладкая интерполяция между центрами клеток, поэтому край облака мягкий и одинаковый
/// для эффектов, неба и радара.
/datum/nebula_cloud
	var/name = "пылевая туманность"
	var/flavour = OVERMAP_NEBULA_DUST
	var/map_color = "#9a8f7a"
	/// Состояние в icons/effects/nebula_gas.dmi и префикс значка в icons/obj/overmap_nebula.dmi.
	var/gas_state = "dust"
	/// Множитель дальности сенсоров (и заметности корабля) при плотности 1.
	var/sensor_factor = 0.35
	var/datum/overmap_sector/sector
	/// "x,y" (клетки карты) -> плотность.
	var/list/cells = list()
	var/list/obj/effect/overmap_nebula/markers = list()
	/// Контуры для радара (кольца в координатах сектора), строятся один раз.
	var/list/contours
	/// Рисовать облака клеток на карте (у атмосферы планеты рисует сама планета).
	var/show_markers = TRUE

/datum/nebula_cloud/New(datum/overmap_sector/sector)
	src.sector = sector
	LAZYADD(sector.nebula_clouds, src)

/datum/nebula_cloud/Destroy()
	for(var/key in cells)
		LAZYREMOVEASSOC(sector?.nebula_index, key, src)
	LAZYREMOVE(sector?.nebula_clouds, src)
	QDEL_LIST(markers)
	sector = null
	return ..()

/datum/nebula_cloud/proc/cell_density(cell_x, cell_y)
	return cells["[cell_x],[cell_y]"] || 0

/// Плотность газа в мировой точке (тайлы).
/datum/nebula_cloud/proc/density_at(world_x, world_y)
	var/span = OVERMAP_TILE_SPAN * (sector?.tile_travel || 1)
	var/cell_x = world_x / span
	var/cell_y = world_y / span
	var/low_x = FLOOR(cell_x, 1)
	var/low_y = FLOOR(cell_y, 1)
	var/frac_x = cell_x - low_x
	var/frac_y = cell_y - low_y
	// Сглаженная интерполяция: без изломов на границах клеток.
	frac_x = frac_x * frac_x * (3 - 2 * frac_x)
	frac_y = frac_y * frac_y * (3 - 2 * frac_y)
	var/bottom = cell_density(low_x, low_y) * (1 - frac_x) + cell_density(low_x + 1, low_y) * frac_x
	var/top = cell_density(low_x, low_y + 1) * (1 - frac_x) + cell_density(low_x + 1, low_y + 1) * frac_x
	return bottom * (1 - frac_y) + top * frac_y

/// Облако растёт случайным блужданием от start, затем плотность сглаживается по соседям:
/// ядро плотное, края редеют. Возвращает число клеток.
/datum/nebula_cloud/proc/grow(turf/start, cell_count)
	var/list/blob = list()
	var/list/frontier = list(start)
	while(length(frontier) && length(blob) < cell_count)
		var/turf/cursor = pick_n_take(frontier)
		if(blob[cursor] || !nebula_cell_allowed(cursor))
			continue
		blob[cursor] = TRUE
		for(var/direction in GLOB.alldirs)
			var/turf/next = get_step(cursor, direction)
			if(next && !blob[next] && prob((direction in GLOB.cardinal) ? 70 : 35))
				frontier += next
	for(var/turf/cell as anything in blob)
		var/filled = 0
		for(var/turf/near as anything in RANGE_TURFS(1, cell))
			if(blob[near])
				filled++
		var/density = clamp((filled / 9) ** 0.8 + rand(-8, 8) / 100, 0.12, 1)
		set_cell(cell, round(density, 0.01))
	return length(blob)

/datum/nebula_cloud/proc/nebula_cell_allowed(turf/cell)
	if(!sector.in_spawn_area(cell))
		return FALSE
	for(var/datum/nebula_cloud/other as anything in sector.nebula_index?["[cell.x],[cell.y]"])
		if(other != src)
			return FALSE
	for(var/obj/overmap/planet/body as anything in GLOB.overmap_planets)
		if(body.covers_turf(cell))
			return FALSE
	for(var/obj/overmap/celestial/body as anything in GLOB.overmap_celestials)
		if(body.sector == sector && get_dist(body, cell) <= body.core_radius)
			return FALSE
	return TRUE

/datum/nebula_cloud/proc/set_cell(turf/cell, density)
	var/key = "[cell.x],[cell.y]"
	cells[key] = density
	LAZYADDASSOCLIST(sector.nebula_index, key, src)
	if(show_markers)
		markers += new /obj/effect/overmap_nebula(cell, src, density)

/// Контуры облака для радара: изолиния NEBULA_EDGE_DENSITY с шагом 1/8 клетки.
/datum/nebula_cloud/proc/get_contours()
	if(isnull(contours))
		contours = list()
		INVOKE_ASYNC(src, PROC_REF(build_contours))
	return contours

/datum/nebula_cloud/proc/build_contours()
	var/span = OVERMAP_TILE_SPAN * (sector.tile_travel || 1)
	var/list/samples = list()
	for(var/key in cells)
		var/list/coords = splittext(key, ",")
		var/cell_x = text2num(coords[1])
		var/cell_y = text2num(coords[2])
		for(var/ix in cell_x * 8 - 7 to cell_x * 8 + 6)
			for(var/iy in cell_y * 8 - 7 to cell_y * 8 + 6)
				var/sample_key = "[ix],[iy]"
				if(samples[sample_key])
					continue
				if(density_at((ix + 0.5) * span / 8, (iy + 0.5) * span / 8) > NEBULA_EDGE_DENSITY)
					samples[sample_key] = list(ix, iy)
		CHECK_TICK
	if(QDELETED(src))
		return
	contours = overmap_trace_rings(sector, samples)

/// Запись облака для радара — в формате полей опасностей. Туманности картографированы:
/// их форму и тип видно без сканирования.
/datum/nebula_cloud/proc/radar_field()
	var/list/radar_cells = list()
	var/total = 0
	for(var/key in cells)
		var/list/coords = splittext(key, ",")
		radar_cells += list(list(text2num(coords[1]) - sector.origin_x + 1, text2num(coords[2]) - sector.origin_y + 1, 1))
		total += cells[key]
	return list(
		"id" = null,
		"kind" = flavour,
		"density" = round(total / max(length(cells), 1) * 6),
		"cells" = radar_cells,
		"contours" = get_contours(),
		"scanned" = TRUE,
		"visibility" = 1,
	)

/// Эффект облака на корабль внутри, раз в OVERMAP_CELESTIAL_EFFECT_TICK.
/datum/nebula_cloud/proc/affect(obj/overmap/entity/vessel, density)
	return

/// Пылевая: укрытие. Сенсоры слепнут, корабль внутри почти не виден, движение вязнет.
/datum/nebula_cloud/dust

/datum/nebula_cloud/dust/affect(obj/overmap/entity/vessel, density)
	if(!vessel.movable || vessel.halted)
		return
	var/keep = 1 - NEBULA_DUST_DRAG * density
	vessel.speed[1] *= keep
	vessel.speed[2] *= keep

/// Ионная: щиты разряжаются, IFF и связь глохнут, в плотном газе бьют разряды по машинам.
/datum/nebula_cloud/ion
	name = "ионная туманность"
	flavour = OVERMAP_NEBULA_ION
	map_color = "#5fd0ff"
	gas_state = "ion"
	sensor_factor = 0.45

/datum/nebula_cloud/ion/affect(obj/overmap/entity/vessel, density)
	if(vessel.shield_charge() > 0)
		vessel.shield_absorb(OVERMAP_SHIELD_ION_DRAIN * density)
	if(density < NEBULA_ION_DISCHARGE_DENSITY || !prob(NEBULA_ION_DISCHARGE_CHANCE * density))
		return
	var/list/targets = list()
	targets += vessel.helms
	targets += vessel.engines
	targets += vessel.sensor_arrays
	targets += vessel.shield_generators()
	for(var/obj/machinery/target as anything in targets)
		if(QDELETED(target) || !isturf(target.loc))
			targets -= target
	if(!length(targets))
		return
	var/obj/machinery/struck = pick(targets)
	do_sparks(5, TRUE, struck)
	playsound(struck, 'sound/magic/lightningshock.ogg', 50, TRUE)
	struck.visible_message(span_danger("В [struck.declent_ru(ACCUSATIVE)] бьёт разряд из ионного облака!"))
	struck.emp_act(EMP_LIGHT)
	vessel.nebula_flash_at = world.time

/// Плазменная: топливо для газозаборника, но двигатели в ней греются даже без форсажа.
/datum/nebula_cloud/plasma
	name = "плазменная туманность"
	flavour = OVERMAP_NEBULA_PLASMA
	map_color = "#ff7ad9"
	gas_state = "plasma"
	sensor_factor = 0.55

/datum/nebula_cloud/plasma/affect(obj/overmap/entity/vessel, density)
	for(var/obj/machinery/ship_module/gas_scoop/scoop as anything in vessel.gas_scoops())
		scoop.collect(density * NEBULA_PLASMA_SCOOP_RATE)

/// Холодная: остужает двигатели, ускоряет восстановление щитов и гасит пожары в пробитых отсеках.
/datum/nebula_cloud/cold
	name = "холодная туманность"
	flavour = OVERMAP_NEBULA_COLD
	map_color = "#bfe3ff"
	gas_state = "cold"
	sensor_factor = 0.7

/datum/nebula_cloud/cold/affect(obj/overmap/entity/vessel, density)
	if(!length(vessel.hull_turfs) || !length(SSair.hotspots))
		return
	for(var/obj/effect/hotspot/fire as anything in SSair.hotspots)
		var/turf/burning = fire.loc
		if(!vessel.hull_turfs[burning])
			continue
		var/datum/gas_mixture/air = burning.get_readonly_air()
		if(air && air.return_pressure() < NEBULA_COLD_BREACH_PRESSURE)
			qdel(fire)

/// Значок клетки облака на карте оверкарты. Не объект оверкарты: не занимает клетку,
/// не попадает в контакты и сканирование.
/obj/effect/overmap_nebula
	name = "туманность"
	icon = 'icons/obj/overmap_nebula.dmi'
	layer = LOW_OBJ_LAYER
	appearance_flags = RESET_COLOR | PIXEL_SCALE
	var/datum/nebula_cloud/cloud

/obj/effect/overmap_nebula/Initialize(mapload, datum/nebula_cloud/cloud, density)
	. = ..()
	if(!cloud)
		return INITIALIZE_HINT_QDEL
	src.cloud = cloud
	name = cloud.name
	icon_state = "[cloud.gas_state][rand(1, 3)]"
	alpha = round(90 + 165 * density)
	transform = matrix().Scale(1.2 + density * 0.4)

/obj/effect/overmap_nebula/Destroy()
	cloud = null
	return ..()

/// Облака и их плотность в мировой точке: list(облако = плотность).
/datum/overmap_sector/proc/nebula_densities(world_x, world_y)
	. = list()
	if(!length(nebula_index))
		return
	var/span = OVERMAP_TILE_SPAN * (tile_travel || 1)
	var/cell_x = FLOOR(world_x / span, 1)
	var/cell_y = FLOOR(world_y / span, 1)
	for(var/key in list("[cell_x],[cell_y]", "[cell_x + 1],[cell_y]", "[cell_x],[cell_y + 1]", "[cell_x + 1],[cell_y + 1]"))
		for(var/datum/nebula_cloud/cloud as anything in nebula_index[key])
			if(.[cloud])
				continue
			var/density = cloud.density_at(world_x, world_y)
			if(density > 0)
				.[cloud] = min(density, 1)

/obj/overmap/entity/proc/nebula_fields()
	if(nebula_cache_time == world.time)
		return nebula_cache_fields
	nebula_cache_time = world.time
	nebula_cache_factor = 1
	if(!sector || !isturf(get_overmap_turf()))
		nebula_cache_fields = list()
		return nebula_cache_fields
	nebula_cache_fields = sector.nebula_densities(get_world_x(), get_world_y())
	for(var/datum/nebula_cloud/cloud as anything in nebula_cache_fields)
		nebula_cache_factor = min(nebula_cache_factor, 1 - (1 - cloud.sensor_factor) * nebula_cache_fields[cloud])
	return nebula_cache_fields

/obj/overmap/entity/proc/nebula_sensor_factor()
	nebula_fields()
	return nebula_cache_factor

/// Плотность газа данного типа вокруг корабля (0..1).
/obj/overmap/entity/proc/nebula_density(flavour)
	. = 0
	var/list/fields = nebula_fields()
	for(var/datum/nebula_cloud/cloud as anything in fields)
		if(cloud.flavour == flavour)
			. = max(., fields[cloud])

/// Ионный газ глушит транспондер: свой IFF не слышат, чужие не читаются.
/obj/overmap/entity/proc/nebula_iff_masked()
	return nebula_density(OVERMAP_NEBULA_ION) >= NEBULA_ION_MASK_DENSITY

/// Доля помех в связи (0 — чисто).
/obj/overmap/entity/proc/nebula_comms_static()
	var/density = nebula_density(OVERMAP_NEBULA_ION)
	return density >= NEBULA_ION_MASK_DENSITY ? min(density, 0.8) : 0

/// Окружающий нагрев двигателей: плазма греет (>0), холодный газ остужает (<0).
/obj/overmap/entity/proc/nebula_engine_ambient()
	return nebula_density(OVERMAP_NEBULA_PLASMA) - nebula_density(OVERMAP_NEBULA_COLD)

/datum/controller/subsystem/overmap/proc/process_nebulae()
	for(var/obj/overmap/entity/vessel as anything in vessels)
		if(QDELETED(vessel) || !vessel.in_free_flight() || vessel.programmed_mission)
			continue
		var/list/fields = vessel.nebula_fields()
		for(var/datum/nebula_cloud/cloud as anything in fields)
			cloud.affect(vessel, fields[cloud])

/// Туманности системы: несколько облаков в диких зонах.
/proc/spawn_overmap_nebulae(datum/overmap_sector/sector)
	var/static/list/kinds = list(
		/datum/nebula_cloud/dust = 35,
		/datum/nebula_cloud/ion = 25,
		/datum/nebula_cloud/plasma = 20,
		/datum/nebula_cloud/cold = 20,
	)
	var/scale = max(1, sector.size / OVERMAP_SECTOR_WILDERNESS_SIZE)
	for(var/i in 1 to round(rand(OVERMAP_NEBULA_MIN, OVERMAP_NEBULA_MAX) * scale))
		var/turf/start = sector.get_random_open_turf(sector.core_radius ? TRUE : null)
		if(!start)
			continue
		var/cloud_type = pickweight(kinds)
		var/datum/nebula_cloud/cloud = new cloud_type(sector)
		if(cloud.grow(start, round(rand(OVERMAP_NEBULA_CELLS_MIN, OVERMAP_NEBULA_CELLS_MAX) * sqrt(scale))) < 3)
			qdel(cloud)

#undef NEBULA_EDGE_DENSITY
#undef NEBULA_DUST_DRAG
#undef NEBULA_ION_DISCHARGE_DENSITY
#undef NEBULA_ION_DISCHARGE_CHANCE
#undef NEBULA_ION_MASK_DENSITY
#undef NEBULA_PLASMA_SCOOP_RATE
#undef NEBULA_COLD_BREACH_PRESSURE
