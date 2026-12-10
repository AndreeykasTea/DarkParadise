/// Пульт связиста: та же секторная связь, что у настенной панели, плюс транспондер,
/// база контактов и перехват чужих сигналов. Ставится на мостик как обычная консоль.
/obj/machinery/overmap_intercom/console
	name = "ship comms console"
	desc = "Пульт связиста: секторная связь, шифры, транспондер и база контактов корабля."
	icon = 'icons/obj/machines/ship_consoles.dmi'
	icon_state = "comms"
	density = TRUE
	layer = BELOW_OBJ_LAYER
	idle_power_usage = 120
	active_power_usage = 300
	var/datum/panel_memory/panel_memory = new

/obj/machinery/overmap_intercom/console/get_ru_names()
	return alist(
		NOMINATIVE = "пульт связиста",
		GENITIVE = "пульта связиста",
		DATIVE = "пульту связиста",
		ACCUSATIVE = "пульт связиста",
		INSTRUMENTAL = "пультом связиста",
		PREPOSITIONAL = "пульте связиста",
	)

/obj/machinery/overmap_intercom/console/Initialize(mapload)
	. = ..()
	update_icon()

/// Консоль стоит на полу, а не висит на стене.
/obj/machinery/overmap_intercom/console/snap_to_wall()
	pixel_x = 0
	pixel_y = 0

/obj/machinery/overmap_intercom/console/shuttleRotate(rotation, params)
	setDir(angle2dir(rotation + dir2angle(dir)))

/obj/machinery/overmap_intercom/console/power_change(forced)
	. = ..()
	update_icon()

/obj/machinery/overmap_intercom/console/update_overlays()
	. = ..()
	if(stat & NOPOWER)
		return
	if(stat & BROKEN)
		. += "comms_broken"
		return
	. += "comms_screen"
	. += emissive_appearance(icon, "comms_lightmask", src)

/obj/machinery/overmap_intercom/console/ui_interact(mob/user, datum/tgui/ui = null)
	if(stat & (NOPOWER|BROKEN))
		return
	if(!vessel)
		link_vessel()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "OvermapComms", name)
		ui.open()

/obj/machinery/overmap_intercom/console/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/namespaced/bridge_fonts))

/obj/machinery/overmap_intercom/console/ui_data(mob/user)
	var/list/data = ..()
	var/obj/machinery/transponder/beacon = vessel?.transponder
	data["transponder"] = beacon && !(beacon.stat & (NOPOWER|BROKEN)) ? beacon.transponder_data() : null
	data["has_transponder"] = !!beacon
	data["contact_db"] = vessel?.sensor_pack?.db_entries() || list()
	data["iff_masked"] = !!vessel?.nebula_iff_masked()
	var/obj/machinery/ship_module/signal_intercept/intercept = vessel?.signal_intercept()
	data["intercept"] = intercept?.intercept_data()
	return data

/obj/machinery/overmap_intercom/console/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(action == "panel_memory")
		if(ui?.status == UI_INTERACTIVE)
			panel_memory.remember(usr, params["key"], params["value"])
		return FALSE
	if(copytext(action, 1, 4) == "tx_")
		if(ui?.status != UI_INTERACTIVE || (stat & (NOPOWER|BROKEN)))
			return TRUE
		var/obj/machinery/transponder/beacon = vessel?.transponder
		if(!beacon || (beacon.stat & (NOPOWER|BROKEN)))
			to_chat(usr, span_warning("Транспондер не отвечает."))
			return TRUE
		beacon.handle_action(copytext(action, 4), params, usr)
		return TRUE
	if(action == "db_forget")
		if(ui?.status != UI_INTERACTIVE)
			return TRUE
		vessel?.sensor_pack?.db_forget(params["ref"])
		return TRUE
	if(copytext(action, 1, 5) == "int_")
		if(ui?.status != UI_INTERACTIVE || (stat & (NOPOWER|BROKEN)))
			return TRUE
		var/obj/machinery/ship_module/signal_intercept/intercept = vessel?.signal_intercept()
		if(!intercept)
			to_chat(usr, span_warning("На борту нет системы перехвата сигналов."))
			return TRUE
		intercept.intercept_act(copytext(action, 5), params, usr, src)
		return TRUE
	return ..()
