#define DERELICT_MINES_MIN 3
#define DERELICT_MINES_MAX 6
/// Ближе этого (тайлов) к ящику мину не кладут: добыча не должна взорваться вместе с нашедшим.
#define DERELICT_MINE_CLEARANCE 2
#define DERELICT_TURN_TRIES 12

/// Платы и боезапас кораблей: находки на брошенных кораблях и в экспедиционных ящиках.
GLOBAL_LIST_INIT(ship_salvage_loot, list(
	/obj/item/circuitboard/ship_gun/kinetic = 10,
	/obj/item/circuitboard/ship_gun/rockets = 10,
	/obj/item/circuitboard/ship_gun/decoy = 10,
	/obj/item/circuitboard/ship_gun/autocannon = 8,
	/obj/item/circuitboard/ship_gun/pd_turret = 8,
	/obj/item/circuitboard/ship_gas_scoop = 8,
	/obj/item/circuitboard/ship_signal_intercept = 6,
	/obj/item/circuitboard/ship_field_booster = 6,
	/obj/item/circuitboard/ship_gun/ion = 4,
	/obj/item/circuitboard/ship_gun/photon = 4,
	/obj/item/circuitboard/ship_force_shield = 3,
	/obj/item/circuitboard/ship_gun/quantum = 1,
))

/datum/map_template/ruin/space
	/// Шаблон — корабль: может дрейфовать по системе как брошенный.
	var/derelict = FALSE

/datum/map_template/ruin/space/intact_empty_ship
	derelict = TRUE

/datum/map_template/ruin/space/mech_transport
	derelict = TRUE

/datum/map_template/ruin/space/onehalf
	derelict = TRUE

/datum/map_template/ruin/space/blood_ship
	derelict = TRUE

/datum/map_template/ruin/space/way_home
	derelict = TRUE

/datum/controller/subsystem/overmap
	/// Дрейфующие брошенные корабли.
	var/list/obj/overmap/entity/feature/ruin/derelict/derelicts = list()

/datum/overmap_feature/ruin/derelict
	id = "derelict"
	name = "Брошенный корабль"
	token_type = /obj/overmap/entity/feature/ruin/derelict
	scatter_small = FALSE

/// Брошенный корабль: медленно дрейфует в диких зонах, обходит другие объекты и обжитое ядро.
/// На борту — добыча, а иногда и мины.
/obj/overmap/entity/feature/ruin/derelict
	name = "брошенный корабль"
	desc = "Корабль без хода и без ответа на запросы. Его медленно несёт по системе."
	movable = TRUE
	map_color = "#b0a48a"
	var/mined = FALSE

/obj/overmap/entity/feature/ruin/derelict/get_ru_names()
	return alist(
		NOMINATIVE = "брошенный корабль",
		GENITIVE = "брошенного корабля",
		DATIVE = "брошенному кораблю",
		ACCUSATIVE = "брошенный корабль",
		INSTRUMENTAL = "брошенным кораблём",
		PREPOSITIONAL = "брошенном корабле",
	)

/obj/overmap/entity/feature/ruin/derelict/Initialize(mapload)
	. = ..()
	SSovermap.derelicts += src

/obj/overmap/entity/feature/ruin/derelict/Destroy()
	SSovermap?.derelicts -= src
	return ..()

/obj/overmap/entity/feature/ruin/derelict/proc/start_drift()
	var/drift = OVERMAP_FROM_DISPLAY(rand(OVERMAP_DERELICT_SPEED_MIN * 10, OVERMAP_DERELICT_SPEED_MAX * 10) / 10)
	set_drift(rand(0, 359), drift)
	check_course()

/obj/overmap/entity/feature/ruin/derelict/proc/set_drift(angle, drift)
	speed = list(sin(angle) * drift, cos(angle) * drift)

/// Клетка, в которую занесёт корабль, если лететь по курсу angle.
/obj/overmap/entity/feature/ruin/derelict/proc/cell_ahead(angle)
	return locate(round(x + position[1] + sin(angle), 1), round(y + position[2] + cos(angle), 1), z)

/obj/overmap/entity/feature/ruin/derelict/proc/can_drift_into(turf/cell)
	if(!cell || cell == loc)
		return !!cell
	if(!sector.in_spawn_area(cell) || (sector.core_radius && !sector.in_wilds(cell)))
		return FALSE
	for(var/obj/overmap/thing in cell)
		// Корабли с экипажем разойдутся с нами сами, остальное с места не сдвинется.
		if(!istype(thing, /obj/overmap/entity/shuttle) && !istype(thing, /obj/overmap/entity/pod))
			return FALSE
	for(var/obj/overmap/planet/planet as anything in GLOB.overmap_planets)
		if(planet.sector == sector && planet.covers_turf(cell))
			return FALSE
	for(var/obj/overmap/celestial/body as anything in GLOB.overmap_celestials)
		if(body.sector == sector && get_dist(body, cell) <= body.hazard_radius + 1)
			return FALSE
	return TRUE

/// Впереди препятствие — корабль «разворачивает» на свободный курс.
/obj/overmap/entity/feature/ruin/derelict/proc/check_course()
	if(!isturf(loc) || !sector)
		return
	var/drift = sqrt(speed[1] ** 2 + speed[2] ** 2)
	if(!drift)
		return
	var/angle = delta_to_angle(speed[1], speed[2])
	if(can_drift_into(cell_ahead(angle)))
		return
	for(var/attempt in 1 to DERELICT_TURN_TRIES)
		// Сначала пробуем свернуть, и только потом — развернуться.
		var/turned = angle + pick(-1, 1) * rand(30, 60 + attempt * 10)
		if(can_drift_into(cell_ahead(turned)))
			set_drift(turned, drift)
			return
	// Идти некуда: стоим носом назад до следующей проверки, чтобы не заехать в препятствие.
	position = list(0, 0)
	set_drift(angle + 180, drift)

/// Пол на борту: сюда можно положить добычу или мину.
/obj/overmap/entity/feature/ruin/derelict/proc/deck_turfs()
	. = list()
	var/list/bounds = length(landing_region?.placed_ruins) ? landing_region.placed_ruins[1] : null
	if(!bounds)
		return
	for(var/turf/simulated/floor/spot in block(locate(bounds[1], bounds[2], landing_region.space_z), locate(bounds[3], bounds[4], landing_region.space_z)))
		if(istype(spot, /turf/simulated/floor/plating/asteroid) || isspacearea(get_area(spot)))
			continue
		var/blocked = FALSE
		for(var/obj/thing in spot)
			if(thing.density)
				blocked = TRUE
				break
		if(!blocked)
			. += spot

/obj/overmap/entity/feature/ruin/derelict/proc/stock(with_mines)
	var/list/turf/deck = deck_turfs()
	if(!length(deck))
		return
	var/turf/hold = pick_n_take(deck)
	new /obj/structure/closet/crate/ship_salvage(hold)
	if(!with_mines)
		return
	mined = TRUE
	for(var/turf/spot as anything in deck.Copy())
		if(get_dist(spot, hold) <= DERELICT_MINE_CLEARANCE)
			deck -= spot
	for(var/count in 1 to rand(DERELICT_MINES_MIN, DERELICT_MINES_MAX))
		if(!length(deck))
			break
		new /obj/effect/mine/explosive(pick_n_take(deck))
	// Заминированный корабль — приманка: он ещё и зовёт на помощь.
	if(prob(OVERMAP_DERELICT_BAIT_CHANCE))
		identity_distress = TRUE

/obj/structure/closet/crate/ship_salvage
	name = "ship parts crate"

/obj/structure/closet/crate/ship_salvage/get_ru_names()
	return alist(
		NOMINATIVE = "ящик корабельных запчастей",
		GENITIVE = "ящика корабельных запчастей",
		DATIVE = "ящику корабельных запчастей",
		ACCUSATIVE = "ящик корабельных запчастей",
		INSTRUMENTAL = "ящиком корабельных запчастей",
		PREPOSITIONAL = "ящике корабельных запчастей",
	)

/obj/structure/closet/crate/ship_salvage/populate_contents()
	for(var/find in 1 to 2)
		var/board = pickweight(GLOB.ship_salvage_loot)
		new board(src)
	new /obj/item/stack/sheet/plasteel(src, rand(5, 15))
	if(prob(50))
		new /obj/item/stack/sheet/mineral/titanium(src, rand(5, 15))

/// Брошенные корабли системы. Ставятся до остальных руин: места для них мало, и оно нужно в первую очередь.
/datum/controller/subsystem/overmap/proc/spawn_derelicts(datum/overmap_sector/sector)
	#ifdef SKIP_SPACE_LEVELS
	return
	#endif
	if(!sector || CONFIG_GET(flag/disable_space_ruins) || (SSmapping.map_datum.disables & DISABLE_SPACE_RUINS))
		return
	var/list/hulls = list()
	for(var/name, ruin_entry in GLOB.space_ruins_templates)
		var/datum/map_template/ruin/space/ruin = ruin_entry
		if(istype(ruin) && ruin.derelict && !ruin.unpickable && !ruin.loaded)
			hulls += ruin
	for(var/count in 1 to rand(OVERMAP_DERELICTS_MIN, OVERMAP_DERELICTS_MAX))
		if(!length(hulls))
			return
		spawn_derelict(sector, pick_n_take(hulls), prob(OVERMAP_DERELICT_MINED_CHANCE))

/datum/controller/subsystem/overmap/proc/spawn_derelict(datum/overmap_sector/sector, datum/map_template/ruin/space/hull, mined)
	var/datum/overmap_feature/ruin/derelict/site = place_overmap_ruin_site(sector, hull, FALSE, TRUE, /datum/overmap_feature/ruin/derelict)
	if(!site)
		return null
	var/obj/overmap/entity/feature/ruin/derelict/hulk = site.tokens[1]
	hulk.stock(mined)
	hulk.start_drift()
	return hulk

/datum/controller/subsystem/overmap/proc/process_derelicts(elapsed)
	for(var/obj/overmap/entity/feature/ruin/derelict/hulk as anything in derelicts)
		if(!QDELETED(hulk))
			hulk.process_movement(elapsed)

#undef DERELICT_MINES_MIN
#undef DERELICT_MINES_MAX
#undef DERELICT_MINE_CLEARANCE
#undef DERELICT_TURN_TRIES
