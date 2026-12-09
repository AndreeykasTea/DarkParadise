/// Газозаборник: в плазменной туманности набирает плазму и дозаправляет плазменные двигатели корабля.
/obj/machinery/ship_module/gas_scoop
	name = "ship gas scoop"
	desc = "Магнитная воронка с компрессором. В плазменной туманности собирает газ и подаёт его в баки плазменных двигателей корабля."
	icon_state = "gas_scoop"
	active_power_usage = 3000
	board_path = /obj/item/circuitboard/ship_gas_scoop
	/// Собранная, но ещё не разлитая по бакам плазма.
	var/stored = 0
	var/max_stored = 100

/obj/machinery/ship_module/gas_scoop/get_ru_names()
	return alist(
		NOMINATIVE = "корабельный газозаборник",
		GENITIVE = "корабельного газозаборника",
		DATIVE = "корабельному газозаборнику",
		ACCUSATIVE = "корабельный газозаборник",
		INSTRUMENTAL = "корабельным газозаборником",
		PREPOSITIONAL = "корабельном газозаборнике",
	)

/obj/machinery/ship_module/gas_scoop/examine(mob/user)
	. = ..()
	. += span_notice("В буфере: [round(stored)] из [max_stored] единиц плазмы.")

/obj/machinery/ship_module/gas_scoop/proc/collect(amount)
	if(!online())
		return
	stored = min(stored + amount, max_stored)
	var/obj/overmap/entity/vessel = SSovermap.resolve_vessel(src)
	for(var/obj/machinery/ship_engine/plasma/engine in vessel?.engines)
		if(stored <= 0)
			break
		var/room = engine.max_stored_fuel - engine.stored_fuel
		if(room <= 0)
			continue
		var/poured = min(room, stored)
		engine.stored_fuel += poured
		stored -= poured

/obj/item/circuitboard/ship_gas_scoop
	board_name = "Ship gas scoop"
	board_type = "machine"
	greyscale_colors = CIRCUIT_COLOR_ENGINEERING
	build_path = /obj/machinery/ship_module/gas_scoop
	origin_tech = "engineering=3;plasmatech=3"
	req_components = list(/obj/item/stock_parts/manipulator = 2, /obj/item/stock_parts/matter_bin = 2, /obj/item/stack/sheet/plasteel = 2, /obj/item/stack/sheet/metal = 5)
