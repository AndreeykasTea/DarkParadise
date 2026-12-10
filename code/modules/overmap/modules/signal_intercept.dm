#define INTERCEPT_RANGE 14
#define INTERCEPT_CAPTURE_TIME (8 SECONDS)
#define INTERCEPT_CRACK_TIME (25 SECONDS)
/// Дальность (клеток) и время взлома навигационного буя.
#define INTERCEPT_BUOY_RANGE 3
#define INTERCEPT_BUOY_TIME (20 SECONDS)

/// Система перехвата сигналов: пеленгует излучение чужих кораблей (в том числе с выключенным
/// транспондером, по работе двигателей и щитов), опознаёт их по сигнатуре и вносит в базу,
/// вскрывает чужие шифрованные сообщения на пульте связиста.
/obj/machinery/ship_module/signal_intercept
	name = "signal intercept array"
	desc = "Пеленгатор с декодером. Слушает эфир сектора и раскладывает чужие сигналы по источникам."
	icon_state = "intercept"
	active_power_usage = 2500
	board_path = /obj/item/circuitboard/ship_signal_intercept
	/// uid цели -> world.time окончания опознания.
	var/list/captures = list()
	/// id сообщения -> world.time окончания взлома.
	var/list/cracks = list()
	/// uid буя -> world.time окончания взлома.
	var/list/buoy_hacks = list()

/obj/machinery/ship_module/signal_intercept/get_ru_names()
	return alist(
		NOMINATIVE = "система перехвата сигналов",
		GENITIVE = "системы перехвата сигналов",
		DATIVE = "системе перехвата сигналов",
		ACCUSATIVE = "систему перехвата сигналов",
		INSTRUMENTAL = "системой перехвата сигналов",
		PREPOSITIONAL = "системе перехвата сигналов",
	)

/obj/machinery/ship_module/signal_intercept/Destroy()
	captures.Cut()
	cracks.Cut()
	buoy_hacks.Cut()
	return ..()

/// Что излучает корабль и насколько громко (0 — молчит).
/proc/overmap_emission(obj/overmap/entity/contact)
	. = 0
	if(contact.is_overmap_visible())
		. += 1
	if(contact.identity_distress)
		. += 1
	if(contact.flight?.was_burning)
		. += 0.6
	if(contact.shield_fraction() > 0)
		. += 0.4

/obj/machinery/ship_module/signal_intercept/proc/signals()
	. = list()
	var/obj/overmap/entity/vessel = SSovermap.resolve_vessel(src)
	if(!online() || !vessel?.sector || vessel.is_overmap_jammed())
		return
	var/span = OVERMAP_TILE_SPAN * vessel.sector.tile_travel
	for(var/obj/overmap/entity/contact in vessel.sector.objects)
		if(contact == vessel || !isturf(contact.loc) || contact.docked_to)
			continue
		var/emission = overmap_emission(contact)
		if(!emission)
			continue
		var/delta_x = (contact.get_world_x() - vessel.get_world_x()) / span
		var/delta_y = (contact.get_world_y() - vessel.get_world_y()) / span
		var/distance = sqrt(delta_x ** 2 + delta_y ** 2)
		// Громкий источник слышно дальше; ионный газ глушит всё.
		var/reach = INTERCEPT_RANGE * min(emission, 2) * vessel.nebula_sensor_factor()
		if(distance > reach)
			continue
		. += list(list(
			"ref" = contact.UID(),
			"label" = vessel.sensor_pack?.short_knows(contact) ? contact.get_overmap_display_name() : "Источник [copytext(md5(contact.UID()), 1, 5)]",
			"bearing" = round(overmap_bearing(delta_x, delta_y)),
			"range" = round(distance, 0.1),
			"strength" = round(clamp(1 - distance / reach, 0.05, 1), 0.01),
			"transponder" = !!contact.is_overmap_visible(),
			"distress" = !!contact.identity_distress,
			"known" = !!vessel.sensor_pack?.short_knows(contact),
			"capture" = captures[contact.UID()] ? round(1 - (captures[contact.UID()] - world.time) / INTERCEPT_CAPTURE_TIME, 0.01) : null,
		))

/obj/machinery/ship_module/signal_intercept/proc/intercept_data()
	var/list/cracking = list()
	for(var/id in cracks)
		cracking[id] = round(1 - (cracks[id] - world.time) / INTERCEPT_CRACK_TIME, 0.01)
	return list(
		"online" = online(),
		"signals" = signals(),
		"cracking" = cracking,
		"buoys" = buoys(),
	)

/// Буи, до которых дотягивается передатчик: их можно взломать.
/obj/machinery/ship_module/signal_intercept/proc/buoys()
	. = list()
	var/obj/overmap/entity/vessel = SSovermap.resolve_vessel(src)
	if(!online() || !vessel?.sector || vessel.is_overmap_jammed())
		return
	var/list/here = overmap_cell_point(vessel)
	if(!here)
		return
	for(var/obj/overmap/nav_buoy/buoy in vessel.sector.objects)
		if(istype(buoy, /obj/overmap/nav_buoy/ghost))
			continue
		var/list/there = overmap_cell_point(buoy)
		if(!there)
			continue
		var/delta_x = there[1] - here[1]
		var/delta_y = there[2] - here[2]
		var/distance = sqrt(delta_x ** 2 + delta_y ** 2)
		if(distance > INTERCEPT_BUOY_RANGE)
			continue
		var/uid = buoy.UID()
		var/ours = buoy.hacked_by && buoy.hacked_by == vessel.UID()
		. += list(list(
			"ref" = uid,
			"label" = buoy.get_overmap_display_name(),
			"bearing" = round(overmap_bearing(delta_x, delta_y)),
			"range" = round(distance, 0.1),
			"hacking" = buoy_hacks[uid] ? round(1 - (buoy_hacks[uid] - world.time) / INTERCEPT_BUOY_TIME, 0.01) : null,
			"ours" = !!ours,
			"mode" = ours ? buoy.signal_mode : null,
			"minutes" = ours ? CEILING((buoy.hack_expires - world.time) / (1 MINUTES), 1) : 0,
		))

/obj/machinery/ship_module/signal_intercept/proc/buoy_in_reach(uid)
	for(var/list/entry as anything in buoys())
		if(entry["ref"] == uid)
			return locateUID(uid)
	return null

/obj/machinery/ship_module/signal_intercept/proc/intercept_act(action, list/params, mob/user, obj/machinery/overmap_intercom/console)
	switch(action)
		if("capture")
			var/obj/overmap/entity/contact = locateUID(params["ref"])
			if(!istype(contact) || captures[contact.UID()])
				return
			for(var/list/signal as anything in signals())
				if(signal["ref"] == contact.UID())
					captures[contact.UID()] = world.time + INTERCEPT_CAPTURE_TIME
					addtimer(CALLBACK(src, PROC_REF(finish_capture), contact.UID(), user?.real_name), INTERCEPT_CAPTURE_TIME)
					playsound(src, 'sound/machines/terminal_processing.ogg', 30, TRUE)
					return
			to_chat(user, span_warning("Сигнал потерян."))
		if("crack")
			var/id = params["id"]
			if(!id || cracks[id] || !console)
				return
			cracks[id] = world.time + INTERCEPT_CRACK_TIME
			addtimer(CALLBACK(src, PROC_REF(finish_crack), id, console), INTERCEPT_CRACK_TIME)
		if("buoy_hack")
			var/obj/overmap/nav_buoy/buoy = buoy_in_reach(params["ref"])
			if(!buoy || buoy_hacks[buoy.UID()])
				return
			buoy_hacks[buoy.UID()] = world.time + INTERCEPT_BUOY_TIME
			addtimer(CALLBACK(src, PROC_REF(finish_buoy_hack), buoy.UID(), key_name(user)), INTERCEPT_BUOY_TIME)
			playsound(src, 'sound/machines/terminal_processing.ogg', 30, TRUE)
		if("buoy_mode")
			var/obj/overmap/nav_buoy/buoy = buoy_in_reach(params["ref"])
			var/obj/overmap/entity/vessel = SSovermap.resolve_vessel(src)
			if(!buoy || !vessel || buoy.hacked_by != vessel.UID())
				return
			if(!(params["mode"] in list(OVERMAP_BUOY_NORMAL, OVERMAP_BUOY_SILENT, OVERMAP_BUOY_SHIFTED, OVERMAP_BUOY_DISTRESS)))
				return
			buoy.set_signal(params["mode"])
			log_game("[key_name(user)] set the signal of [buoy.get_overmap_display_name()] to [params["mode"]].")

/obj/machinery/ship_module/signal_intercept/proc/finish_buoy_hack(uid, operator)
	if(QDELETED(src))
		return
	buoy_hacks -= uid
	var/obj/overmap/nav_buoy/buoy = buoy_in_reach(uid)
	var/obj/overmap/entity/vessel = SSovermap.resolve_vessel(src)
	if(!buoy || !vessel)
		atom_say("Взлом сорван: связь с буём потеряна.")
		return
	buoy.take_over(vessel)
	log_game("[operator] hacked [buoy.get_overmap_display_name()] from [vessel.get_overmap_display_name()].")
	atom_say("Буй взломан. Режим сигнала меняется с пульта связиста.")

/obj/machinery/ship_module/signal_intercept/proc/finish_capture(uid, operator_name)
	if(QDELETED(src))
		return
	captures -= uid
	var/obj/overmap/entity/contact = locateUID(uid)
	var/obj/overmap/entity/vessel = SSovermap.resolve_vessel(src)
	if(!istype(contact) || QDELETED(contact) || !vessel?.sensor_pack)
		return
	for(var/list/signal as anything in signals())
		if(signal["ref"] == uid)
			vessel.sensor_pack.db_record(contact, "comms", TRUE, operator_name)
			vessel.sensor_pack.add_sensor_journal("Перехват: источник опознан как «[contact.get_overmap_display_name()]».", "scan", contact.loc, contact.get_overmap_display_name())
			vessel.sensor_pack.refresh_sensor_displays()
			atom_say("Источник опознан и внесён в базу.")
			return
	atom_say("Опознание сорвано: сигнал потерян.")

/obj/machinery/ship_module/signal_intercept/proc/finish_crack(id, obj/machinery/overmap_intercom/console)
	if(QDELETED(src))
		return
	cracks -= id
	if(QDELETED(console) || !online())
		return
	console.unlocked_message_ids[id] = TRUE
	console.atom_say("Перехват: сообщение расшифровано.")
	console.refresh_comms_ui()

/obj/overmap/entity/proc/signal_intercept()
	for(var/obj/machinery/ship_module/signal_intercept/intercept as anything in ship_modules(/obj/machinery/ship_module/signal_intercept))
		if(intercept.online())
			return intercept
	return null

/obj/item/circuitboard/ship_signal_intercept
	board_name = "Signal intercept array"
	board_type = "machine"
	greyscale_colors = CIRCUIT_COLOR_SCIENCE
	build_path = /obj/machinery/ship_module/signal_intercept
	origin_tech = "programming=4;magnets=4;bluespace=2"
	req_components = list(/obj/item/stock_parts/scanning_module = 2, /obj/item/stock_parts/micro_laser = 1, /obj/item/stack/cable_coil = 5, /obj/item/stack/sheet/glass = 2)

#undef INTERCEPT_RANGE
#undef INTERCEPT_CAPTURE_TIME
#undef INTERCEPT_CRACK_TIME
#undef INTERCEPT_BUOY_RANGE
#undef INTERCEPT_BUOY_TIME
