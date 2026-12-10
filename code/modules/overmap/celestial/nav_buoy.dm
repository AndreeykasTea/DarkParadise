#define BUOY_HACK_LIFETIME (15 MINUTES)
/// Ближе этого (клеток) экипаж видит глазами, есть ли здесь буй на самом деле.
#define BUOY_VISUAL_RANGE 1.5
#define BUOY_GHOST_MIN 4
#define BUOY_GHOST_MAX 9
#define BUOY_GHOST_CHECK (2 SECONDS)

/// Объект не виден кораблю viewer, хотя и стоит на карте: взломанный буй, ложный маяк.
/obj/overmap/proc/chart_hidden_from(obj/overmap/entity/viewer)
	return FALSE

/// Объект подаёт сигнал бедствия (настоящий или нет).
/obj/overmap/proc/shows_distress()
	return FALSE

/obj/overmap/entity/shows_distress()
	return identity_distress

/obj/overmap/nav_buoy
	var/signal_mode = OVERMAP_BUOY_NORMAL
	/// UID корабля, который взломал буй: он видит настоящую обстановку и меняет режим.
	var/hacked_by
	var/hack_expires = 0
	var/reset_timer
	var/obj/overmap/nav_buoy/ghost/ghost

/obj/overmap/nav_buoy/Destroy()
	QDEL_NULL(ghost)
	if(reset_timer)
		deltimer(reset_timer)
		reset_timer = null
	return ..()

/obj/overmap/nav_buoy/proc/in_visual_range(obj/overmap/entity/viewer)
	var/list/here = overmap_cell_point(src)
	var/list/there = overmap_cell_point(viewer)
	return here && there && sqrt((here[1] - there[1]) ** 2 + (here[2] - there[2]) ** 2) <= BUOY_VISUAL_RANGE

/obj/overmap/nav_buoy/chart_hidden_from(obj/overmap/entity/viewer)
	if(signal_mode != OVERMAP_BUOY_SILENT && signal_mode != OVERMAP_BUOY_SHIFTED)
		return FALSE
	if(!viewer || viewer.UID() == hacked_by)
		return FALSE
	return !in_visual_range(viewer)

/obj/overmap/nav_buoy/shows_distress()
	return signal_mode == OVERMAP_BUOY_DISTRESS

/// Взлом удался: vessel теперь хозяин сигнала на BUOY_HACK_LIFETIME.
/obj/overmap/nav_buoy/proc/take_over(obj/overmap/entity/vessel)
	reset_signal()
	hacked_by = vessel.UID()
	hack_expires = world.time + BUOY_HACK_LIFETIME
	reset_timer = addtimer(CALLBACK(src, PROC_REF(reset_signal)), BUOY_HACK_LIFETIME, TIMER_STOPPABLE)

/// Буй перезагружается и снова передаёт правду.
/obj/overmap/nav_buoy/proc/reset_signal()
	if(reset_timer)
		deltimer(reset_timer)
		reset_timer = null
	hacked_by = null
	hack_expires = 0
	set_signal(OVERMAP_BUOY_NORMAL)

/obj/overmap/nav_buoy/proc/set_signal(new_mode)
	if(signal_mode == new_mode)
		return
	signal_mode = new_mode
	QDEL_NULL(ghost)
	if(!sector)
		return
	if(signal_mode == OVERMAP_BUOY_SHIFTED)
		var/turf/spot = sector.get_turf_near(loc, BUOY_GHOST_MIN, BUOY_GHOST_MAX)
		ghost = new(spot)
		ghost.designation = designation
		ghost.hacked_by = hacked_by
		sector.add_object(ghost, spot)
	if(signal_mode == OVERMAP_BUOY_DISTRESS)
		announce_sensor_event("Сигнал бедствия: [get_overmap_display_name()]", "distress")

/// Ложный маяк: передаёт позывной взломанного буя из пустого места.
/obj/overmap/nav_buoy/ghost
	/// UID кораблей, которые уже поняли, что маяка здесь нет.
	var/list/seen_through = list()

/obj/overmap/nav_buoy/ghost/Initialize(mapload)
	. = ..()
	addtimer(CALLBACK(src, PROC_REF(check_visitors)), BUOY_GHOST_CHECK, TIMER_LOOP)

/obj/overmap/nav_buoy/ghost/chart_hidden_from(obj/overmap/entity/viewer)
	if(!viewer)
		return FALSE
	var/uid = viewer.UID()
	return uid == hacked_by || seen_through[uid] || in_visual_range(viewer)

/obj/overmap/nav_buoy/ghost/proc/check_visitors()
	if(!sector)
		return
	for(var/obj/overmap/entity/vessel as anything in SSovermap.vessels)
		if(QDELETED(vessel) || vessel.sector != sector)
			continue
		var/uid = vessel.UID()
		if(uid == hacked_by || seen_through[uid] || !in_visual_range(vessel))
			continue
		seen_through[uid] = TRUE
		var/text = "Буя [designation] здесь нет: его сигнал подделан."
		vessel.add_sensor_journal(text, "iff_lost", loc, get_overmap_display_name(), "bad")
		SEND_SIGNAL(vessel, COMSIG_OVERMAP_NOTICE, text, OVERMAP_NOTICE_DANGER, OVERMAP_NOTICE_FROM_SENSORS)

#undef BUOY_HACK_LIFETIME
#undef BUOY_VISUAL_RANGE
#undef BUOY_GHOST_MIN
#undef BUOY_GHOST_MAX
#undef BUOY_GHOST_CHECK
