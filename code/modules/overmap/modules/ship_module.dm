GLOBAL_LIST_EMPTY(ship_modules)

/// Корабельный модуль: машина, работающая на корабль целиком (газозаборник, щиты, излучатели и т.п.).
/// Собирается из платы, привязывается к кораблю по месту установки.
/obj/machinery/ship_module
	name = "ship module"
	desc = "Корабельный модуль."
	icon = 'icons/obj/machines/ship_modules.dmi'
	icon_state = "module"
	anchored = TRUE
	density = TRUE
	max_integrity = 200
	idle_power_usage = 100
	active_power_usage = 2000
	resistance_flags = FIRE_PROOF
	var/active = TRUE
	/// Плата, из которой модуль собран (и разбирается).
	var/board_path

/obj/machinery/ship_module/Initialize(mapload)
	. = ..()
	GLOB.ship_modules += src
	if(board_path)
		create_board_parts(board_path)
	update_icon(UPDATE_ICON_STATE)

/obj/machinery/ship_module/Destroy()
	GLOB.ship_modules -= src
	var/obj/overmap/entity/vessel = SSovermap?.resolve_vessel(src)
	vessel?.ship_modules_until = 0
	return ..()

/obj/machinery/ship_module/proc/online()
	return active && anchored && !(stat & (NOPOWER|BROKEN))

/obj/machinery/ship_module/update_icon_state()
	icon_state = "[initial(icon_state)][online() ? "_on" : ""]"

/obj/machinery/ship_module/power_change()
	. = ..()
	update_icon(UPDATE_ICON_STATE)

/obj/machinery/ship_module/attack_hand(mob/user)
	if(..())
		return TRUE
	if(stat & (NOPOWER|BROKEN))
		return
	active = !active
	to_chat(user, span_notice("Вы [active ? "включаете" : "выключаете"] [declent_ru(ACCUSATIVE)]."))
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	update_use_power(active ? ACTIVE_POWER_USE : IDLE_POWER_USE)
	update_icon(UPDATE_ICON_STATE)
	return TRUE

/obj/machinery/ship_module/wrench_act(mob/living/user, obj/item/tool)
	. = TRUE
	if(default_unfasten_wrench(user, tool))
		update_icon(UPDATE_ICON_STATE)

/obj/machinery/ship_module/screwdriver_act(mob/living/user, obj/item/tool)
	return default_deconstruction_screwdriver(user, icon_state, icon_state, tool)

/obj/machinery/ship_module/crowbar_act(mob/living/user, obj/item/tool)
	return default_deconstruction_crowbar(user, tool)

/// Модули корабля данного типа (кэш на OVERMAP_SHIELD_CACHE_TIME).
/obj/overmap/entity/proc/ship_modules(module_type = /obj/machinery/ship_module)
	if(world.time >= ship_modules_until || !ship_modules_cache)
		ship_modules_until = world.time + OVERMAP_SHIELD_CACHE_TIME
		ship_modules_cache = list()
		for(var/obj/machinery/ship_module/module as anything in GLOB.ship_modules)
			if(SSovermap.resolve_vessel(module) == src)
				ship_modules_cache += module
	. = list()
	for(var/obj/machinery/ship_module/module as anything in ship_modules_cache)
		if(istype(module, module_type))
			. += module

/obj/overmap/entity/proc/gas_scoops()
	return ship_modules(/obj/machinery/ship_module/gas_scoop)
