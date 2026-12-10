/// Пульсар: вращающаяся нейтронная звезда. Два узких луча обметают систему; попавший
/// под луч корабль получает импульс излучения и электромагнитный удар.
/obj/overmap/celestial/pulsar
	name = "pulsar"
	desc = "Нейтронная звезда с двумя узкими лучами излучения. Лучи вращаются и бьют по всему, что встретят."
	icon_state = "pulsar"
	overmap_kind = OVERMAP_KIND_PULSAR
	map_color = "#9fd4ff"
	core_radius = 0.5
	hazard_radius = 1.5
	gravity_radius = 5
	gravity_strength = 4.5e-4
	/// Курс первого луча, градусы. Второй — напротив.
	var/beam_angle = 0
	/// Скорость вращения лучей, градусы в секунду.
	var/beam_speed = 18
	/// Длина и полуширина лучей (клетки, градусы).
	var/beam_length = 14
	var/beam_width = 5
	/// uid корабля -> world.time следующего возможного удара.
	var/list/beam_hits = list()

/obj/overmap/celestial/pulsar/get_ru_names()
	return alist(
		NOMINATIVE = "пульсар",
		GENITIVE = "пульсара",
		DATIVE = "пульсару",
		ACCUSATIVE = "пульсар",
		INSTRUMENTAL = "пульсаром",
		PREPOSITIONAL = "пульсаре",
	)

/obj/overmap/celestial/pulsar/Initialize(mapload)
	. = ..()
	beam_angle = rand(0, 359)
	beam_speed *= pick(-1, 1)

/obj/overmap/celestial/pulsar/Destroy()
	beam_hits.Cut()
	return ..()

/obj/overmap/celestial/pulsar/sky_state()
	return "star_corona"

/obj/overmap/celestial/pulsar/sky_colour()
	return map_color

/obj/overmap/celestial/pulsar/sky_overlays()
	return list("star_core")

/obj/overmap/celestial/pulsar/process_gravity(elapsed)
	. = ..()
	beam_angle = SIMPLIFY_DEGREES(beam_angle + beam_speed * elapsed / (1 SECONDS))
	if(!sector || !isturf(loc))
		return
	var/span = span()
	for(var/obj/overmap/entity/vessel in sector.objects)
		if(!affects(vessel))
			continue
		var/delta_x = vessel.get_world_x() - x * span
		var/delta_y = vessel.get_world_y() - y * span
		var/distance = sqrt(delta_x ** 2 + delta_y ** 2) / span
		if(distance > beam_length || distance < core_radius)
			continue
		var/bearing = delta_to_angle(delta_x, delta_y)
		var/off = min(abs(closer_angle_difference(bearing, beam_angle)), abs(closer_angle_difference(bearing, beam_angle + 180)))
		// Луч расходится: дальше от звезды он шире.
		if(off > beam_width + distance * 0.3)
			continue
		var/uid = vessel.UID()
		if(world.time < beam_hits[uid])
			continue
		beam_hits[uid] = world.time + OVERMAP_PULSAR_HIT_COOLDOWN
		INVOKE_ASYNC(src, PROC_REF(beam_strike), vessel, distance)

/obj/overmap/celestial/pulsar/proc/beam_strike(obj/overmap/entity/vessel, distance)
	var/text = "Луч пульсара «[get_overmap_display_name()]» прошёл по кораблю!"
	SEND_SIGNAL(vessel, COMSIG_OVERMAP_NOTICE, text, OVERMAP_NOTICE_DANGER, OVERMAP_NOTICE_FROM_SENSORS)
	vessel.shuttle_visible_message(span_danger(text))
	vessel.play_shuttle_sound('sound/magic/lightningshock.ogg', 50)
	if(vessel.shield_absorb(OVERMAP_SHIELD_CORONA_COST))
		return
	var/turf/spot = overmap_vessel_structure_turf(vessel)
	if(!spot)
		return
	var/strength = clamp(1 - distance / beam_length, 0.2, 1)
	radiation_pulse(spot, round(3 + strength * 4), 0.3)
	empulse(spot, 0, round(1 + strength * 3), FALSE, "overmap pulsar beam")
	vessel.flicker_shuttle_lights()

/obj/overmap/celestial/pulsar/radar_beam()
	return list(round(beam_angle), beam_width, beam_length, beam_speed)

/// Данные луча для радара: list(курс, полуширина, длина, скорость) или null.
/obj/overmap/celestial/proc/radar_beam()
	return null

/// Комета: летит по вытянутой орбите вокруг центра системы. Ядро — каменная опасность,
/// хвост (против направления на центр) — шлейф газа, в котором работает газозаборник
/// и прячутся корабли.
/obj/overmap/celestial/comet
	name = "comet"
	desc = "Ледяное ядро с длинным хвостом газа и пыли."
	icon_state = "comet"
	overmap_kind = OVERMAP_KIND_COMET
	map_color = "#d8f0ff"
	core_radius = 0.3
	hazard_radius = 0.8
	gravity_radius = 1.2
	gravity_strength = 0
	/// Параметры орбиты: большая полуось (клетки), эксцентриситет, наклон оси, период.
	var/semi_major = 22
	var/eccentricity = 0.55
	var/orbit_tilt = 0
	var/orbit_period = 40 MINUTES
	var/orbit_phase = 0
	/// Хвост: длина в клетках.
	var/tail_length = 5

/obj/overmap/celestial/comet/get_ru_names()
	return alist(
		NOMINATIVE = "комета",
		GENITIVE = "кометы",
		DATIVE = "комете",
		ACCUSATIVE = "комету",
		INSTRUMENTAL = "кометой",
		PREPOSITIONAL = "комете",
	)

/obj/overmap/celestial/comet/Initialize(mapload)
	. = ..()
	orbit_tilt = rand(0, 359)
	orbit_phase = rand(0, 999) / 1000

/obj/overmap/celestial/comet/sky_state()
	return "star_core"

/obj/overmap/celestial/comet/sky_colour()
	return map_color

/// Положение на орбите в доле периода phase: list(клетка x, клетка y) относительно сектора.
/obj/overmap/celestial/comet/proc/orbit_point(phase)
	var/turf/center = sector.core_turf()
	// Средняя аномалия -> эксцентрическая (две итерации Кеплера достаточно для вида).
	var/mean = phase * 360
	var/anomaly = mean
	for(var/i in 1 to 3)
		anomaly = mean + TODEGREES(eccentricity * sin(anomaly))
	var/semi_minor = semi_major * sqrt(1 - eccentricity ** 2)
	var/orbit_x = semi_major * (cos(anomaly) - eccentricity)
	var/orbit_y = semi_minor * sin(anomaly)
	return list(center.x + orbit_x * cos(orbit_tilt) - orbit_y * sin(orbit_tilt), center.y + orbit_x * sin(orbit_tilt) + orbit_y * cos(orbit_tilt))

/obj/overmap/celestial/comet/process_gravity(elapsed)
	if(!sector || !isturf(loc))
		return
	orbit_phase += elapsed / orbit_period
	orbit_phase -= FLOOR(orbit_phase, 1)
	var/list/point = orbit_point(orbit_phase)
	point[1] = clamp(point[1], sector.cell_min_x(), sector.cell_max_x())
	point[2] = clamp(point[2], sector.cell_min_y(), sector.cell_max_y())
	var/turf/cell = locate(round(point[1]), round(point[2]), z)
	if(cell && cell != loc)
		forceMove(cell)
	if(cell)
		position = list(point[1] - cell.x, point[2] - cell.y)
	tail_effects(elapsed)
	return ..()

/// Направление хвоста: от центра системы (там звезда системы).
/obj/overmap/celestial/comet/proc/tail_angle()
	var/turf/center = sector.core_turf()
	return delta_to_angle(x + position[1] - center.x, y + position[2] - center.y)

/obj/overmap/celestial/comet/proc/tail_effects(elapsed)
	var/span = span()
	var/angle = tail_angle()
	for(var/obj/overmap/entity/vessel in sector.objects)
		if(!affects(vessel))
			continue
		var/delta_x = vessel.get_world_x() / span - (x + position[1])
		var/delta_y = vessel.get_world_y() / span - (y + position[2])
		var/distance = sqrt(delta_x ** 2 + delta_y ** 2)
		if(distance > tail_length || distance < hazard_radius)
			continue
		if(abs(closer_angle_difference(delta_to_angle(delta_x, delta_y), angle)) > 20)
			continue
		var/density = 1 - distance / tail_length
		for(var/obj/machinery/ship_module/gas_scoop/scoop as anything in vessel.gas_scoops())
			scoop.collect(density * OVERMAP_COMET_SCOOP_RATE * elapsed / (1 SECONDS))

/obj/overmap/celestial/comet/affect_vessel(obj/overmap/entity/vessel, zone)
	var/turf/spot = overmap_vessel_structure_turf(vessel)
	if(spot && zone >= OVERMAP_CELESTIAL_ZONE_HAZARD)
		explosion(spot, devastation_range = 0, heavy_impact_range = 1, light_impact_range = 2, adminlog = FALSE, cause = "overmap comet debris")

/obj/overmap/celestial/comet/consume_vessel(obj/overmap/entity/vessel)
	return

/obj/overmap/celestial/comet/radar_beam()
	return list(round(tail_angle()), 20, tail_length, 0)

/// Червоточина: пара горловин внутри системы. Корабль, вошедший в одну, выходит из другой
/// с той же скоростью. Нестабильна: через время схлопывается и открывается в другом месте.
/obj/overmap/celestial/wormhole
	name = "wormhole"
	desc = "Устье пространственного туннеля. Ведёт в другую точку системы."
	icon_state = "wormhole"
	overmap_kind = OVERMAP_KIND_WORMHOLE
	map_color = "#b48cff"
	core_radius = 0.4
	hazard_radius = 0.6
	gravity_radius = 2
	gravity_strength = 1.5e-4
	var/obj/overmap/celestial/wormhole/partner
	/// uid корабля -> world.time, до которого он не может снова войти.
	var/list/recent = list()

/obj/overmap/celestial/wormhole/get_ru_names()
	return alist(
		NOMINATIVE = "червоточина",
		GENITIVE = "червоточины",
		DATIVE = "червоточине",
		ACCUSATIVE = "червоточину",
		INSTRUMENTAL = "червоточиной",
		PREPOSITIONAL = "червоточине",
	)

/obj/overmap/celestial/wormhole/Destroy()
	if(partner?.partner == src)
		partner.partner = null
	partner = null
	recent.Cut()
	return ..()

/obj/overmap/celestial/wormhole/sky_state()
	return "black_hole"

/obj/overmap/celestial/wormhole/sky_colour()
	return map_color

/obj/overmap/celestial/wormhole/zone_warning(zone)
	if(zone == OVERMAP_CELESTIAL_ZONE_GRAVITY)
		return "Сенсоры: корабль у горловины червоточины «[get_overmap_display_name()]»."
	return null

/obj/overmap/celestial/wormhole/process_effects()
	return

/obj/overmap/celestial/wormhole/process_gravity(elapsed)
	. = ..()
	if(!partner || !sector || !isturf(loc) || !isturf(partner.loc))
		return
	var/span = span()
	for(var/obj/overmap/entity/vessel in sector.objects)
		if(!affects(vessel) || vessel.docked_ship)
			continue
		var/uid = vessel.UID()
		if(world.time < recent[uid])
			continue
		var/delta_x = vessel.get_world_x() - x * span
		var/delta_y = vessel.get_world_y() - y * span
		if(sqrt(delta_x ** 2 + delta_y ** 2) > core_radius * span)
			continue
		transit(vessel)

/obj/overmap/celestial/wormhole/proc/transit(obj/overmap/entity/vessel)
	var/span = span()
	var/speed = vessel.get_speed()
	var/out_x = speed ? vessel.speed[1] / speed : 0
	var/out_y = speed ? vessel.speed[2] / speed : 1
	partner.recent[vessel.UID()] = world.time + OVERMAP_WORMHOLE_REENTRY
	recent[vessel.UID()] = world.time + OVERMAP_WORMHOLE_REENTRY
	// Выход — на полторы клетки по курсу от горловины-партнёра, чтобы не войти обратно.
	var/list/exit = sector.clamp_world((partner.x + out_x * 1.5) * span, (partner.y + out_y * 1.5) * span)
	vessel.set_world_position(exit[1], exit[2])
	vessel.remember_pose()
	vessel.local_space = null
	QDEL_NULL(vessel.terrain_view)
	QDEL_LIST_ASSOC_VAL(vessel.neighbor_proxies)
	vessel.nearby_ships = list()
	vessel.radar_epoch++
	vessel.play_shuttle_sound('sound/effects/hyperspace_end.ogg')
	vessel.shake_shuttle(6, 2)
	vessel.shuttle_visible_message(span_warning("Пространство за бортом сминается и разворачивается заново."))
	vessel.add_sensor_journal("Проход через червоточину «[get_overmap_display_name()]».", "portal", partner.loc, get_overmap_display_name())
	SSovermap.process_space_environment()

/// Навигационный буй: картографированный маяк. Виден всем, служит ориентиром автопилоту.
/obj/overmap/nav_buoy
	name = "navigation buoy"
	desc = "Автоматический маяк. Передаёт свои координаты на всех открытых частотах."
	icon_state = "buoy"
	overmap_kind = OVERMAP_KIND_BUOY
	map_color = "#7dffb0"
	visible_without_scanner = TRUE
	var/designation
	var/signal_mode = OVERMAP_BUOY_NORMAL
	/// UID корабля, который взломал буй: он видит настоящую обстановку и меняет режим.
	var/hacked_by
	var/hack_expires = 0
	var/reset_timer
	var/obj/overmap/nav_buoy/ghost/ghost

/obj/overmap/nav_buoy/get_ru_names()
	return alist(
		NOMINATIVE = "навигационный буй",
		GENITIVE = "навигационного буя",
		DATIVE = "навигационному бую",
		ACCUSATIVE = "навигационный буй",
		INSTRUMENTAL = "навигационным буем",
		PREPOSITIONAL = "навигационном буе",
	)

/obj/overmap/nav_buoy/get_overmap_display_name()
	return "Буй [designation]"

/// Объекты системы, кроме звёзд и туманностей: пульсар, комета, червоточины, буи, пояс астероидов.
/proc/spawn_overmap_space_objects(datum/overmap_sector/sector)
	if(prob(OVERMAP_PULSAR_CHANCE))
		place_overmap_celestial(sector, /obj/overmap/celestial/pulsar)
	if(sector.core_radius && prob(OVERMAP_COMET_CHANCE))
		var/obj/overmap/celestial/comet/comet = new(sector.core_turf())
		sector.add_object(comet, sector.core_turf())
		comet.semi_major = round(sector.size * 0.36)
		comet.process_gravity(0)
	if(prob(OVERMAP_WORMHOLE_CHANCE))
		spawn_overmap_wormholes(sector)
	for(var/obj/overmap/celestial/star/star in sector.objects)
		if(prob(OVERMAP_ASTEROID_BELT_CHANCE))
			var/radius = CEILING(star.gravity_radius, 1) + 2
			overmap_hazard_paint_ring(/obj/overmap/feature/hazard/asteroid, sector, star.loc, radius, round(radius * 3))
	spawn_overmap_buoys(sector)

/proc/spawn_overmap_wormholes(datum/overmap_sector/sector)
	if(QDELETED(sector))
		return
	var/obj/overmap/celestial/wormhole/first = place_overmap_celestial(sector, /obj/overmap/celestial/wormhole)
	var/obj/overmap/celestial/wormhole/second = place_overmap_celestial(sector, /obj/overmap/celestial/wormhole)
	if(!first || !second || get_dist(first, second) < OVERMAP_WORMHOLE_MIN_SPAN)
		qdel(first)
		qdel(second)
		// Места не нашлось — попробуем позже, иначе врат не будет до конца раунда.
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(spawn_overmap_wormholes), sector), OVERMAP_WORMHOLE_REOPEN)
		return
	first.partner = second
	second.partner = first
	second.designation = first.designation
	var/lifetime = rand(OVERMAP_WORMHOLE_LIFE_MIN, OVERMAP_WORMHOLE_LIFE_MAX)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(collapse_overmap_wormholes), first, second, sector), lifetime)

/proc/collapse_overmap_wormholes(obj/overmap/celestial/wormhole/first, obj/overmap/celestial/wormhole/second, datum/overmap_sector/sector)
	for(var/obj/overmap/celestial/wormhole/mouth as anything in list(first, second))
		if(QDELETED(mouth))
			continue
		mouth.sector?.remove_object(mouth)
		qdel(mouth)
	if(QDELETED(sector))
		return
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(spawn_overmap_wormholes), sector), OVERMAP_WORMHOLE_REOPEN)

/// Буи: кольцо вокруг обжитого ядра системы по сторонам света.
/proc/spawn_overmap_buoys(datum/overmap_sector/sector)
	if(!sector.core_radius)
		return
	var/turf/center = sector.core_turf()
	var/static/list/sides = list("С" = 0, "В" = 90, "Ю" = 180, "З" = 270)
	for(var/side in sides)
		var/angle = sides[side]
		var/turf/spot = sector.get_nearest_open_turf(sector.coord_x(center) + round(sin(angle) * (sector.core_radius + 2)), sector.coord_y(center) + round(cos(angle) * (sector.core_radius + 2)))
		if(!spot)
			continue
		var/obj/overmap/nav_buoy/buoy = new(spot)
		buoy.designation = "[side]-[rand(10, 99)]"
		sector.add_object(buoy, spot)

/obj/overmap/celestial/comet/warn_doom(obj/overmap/entity/vessel, remaining)
	return
