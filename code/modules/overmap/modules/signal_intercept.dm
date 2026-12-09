#define INTERCEPT_RANGE 14
#define INTERCEPT_CAPTURE_TIME (8 SECONDS)
#define INTERCEPT_CRACK_TIME (25 SECONDS)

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
	)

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
