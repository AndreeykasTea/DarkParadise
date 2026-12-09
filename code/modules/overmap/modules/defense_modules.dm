// Модули обороны корабля: рой дронов, направленный щит, усилитель поля, гравитационный отражатель
// и отсек охранных роботов.

#define GUARD_SCAN_DELAY (5 SECONDS)
#define GUARD_CALM_TIME (60 SECONDS)
#define GUARD_REBUILD_TIME (30 SECONDS)
#define FORCE_SHIELD_REGEN_DELAY (4 SECONDS)

// ——— Микродронные перехватчики ———

/obj/machinery/ship_module/drone_bay
	name = "ship micro-drone bay"
	desc = "Ангар с роем микродронов. Подлетающий к кораблю снаряд встречает дрон и гибнет вместе с ним."
	icon_state = "drone_bay"
	active_power_usage = 1500
	board_path = /obj/item/circuitboard/ship_drone_bay
	var/drones = 0
	var/max_drones = 12

/obj/machinery/ship_module/drone_bay/get_ru_names()
	return alist(
		NOMINATIVE = "ангар микродронов",
		GENITIVE = "ангара микродронов",
		DATIVE = "ангару микродронов",
		ACCUSATIVE = "ангар микродронов",
		INSTRUMENTAL = "ангаром микродронов",
		PREPOSITIONAL = "ангаре микродронов",
	)

/obj/machinery/ship_module/drone_bay/Initialize(mapload)
	. = ..()
	GLOB.ship_drone_bays += src
	if(mapload)
		drones = max_drones

/obj/machinery/ship_module/drone_bay/Destroy()
	GLOB.ship_drone_bays -= src
	return ..()

/obj/machinery/ship_module/drone_bay/examine(mob/user)
	. = ..()
	. += span_notice("Дронов готово: [drones] из [max_drones].")

/obj/machinery/ship_module/drone_bay/module_status()
	return "дроны [drones]/[max_drones]"

/obj/machinery/ship_module/drone_bay/item_interaction(mob/living/user, obj/item/used, list/modifiers)
	if(!istype(used, /obj/item/ship_ammo/drones))
		return ..()
	var/obj/item/ship_ammo/drones/pack = used
	if(drones >= max_drones)
		balloon_alert(user, "ангар полон")
		return ITEM_INTERACT_BLOCKING
	if(!do_after(user, pack.load_time, src) || QDELETED(pack) || drones >= max_drones)
		return ITEM_INTERACT_BLOCKING
	drones = min(drones + pack.rounds, max_drones)
	playsound(src, 'sound/weapons/gun_interactions/rifle_load.ogg', 50, TRUE)
	balloon_alert(user, "дроны загружены")
	qdel(pack)
	return ITEM_INTERACT_SUCCESS

// ——— Силовой энергетический щит ———

/obj/machinery/ship_module/force_shield
	name = "ship force shield projector"
	desc = "Проектор направленного щита: держит куда больше урона, чем щит-пузырь, но только с одной стороны корабля."
	icon_state = "force_shield"
	active_power_usage = 5000
	board_path = /obj/item/circuitboard/ship_force_shield
	var/charge = 0
	var/max_charge = 1200
	var/regen_rate = 25
	var/regen_after = 0
	/// Ширина сектора в градусах.
	var/arc = 120
	/// Куда развёрнут щит, в осях корпуса: 0 — нос, 90 — правый борт.
	var/facing = 0

/obj/machinery/ship_module/force_shield/get_ru_names()
	return alist(
		NOMINATIVE = "проектор силового щита",
		GENITIVE = "проектора силового щита",
		DATIVE = "проектору силового щита",
		ACCUSATIVE = "проектор силового щита",
		INSTRUMENTAL = "проектором силового щита",
		PREPOSITIONAL = "проекторе силового щита",
	)

/obj/machinery/ship_module/force_shield/process()
	if(!online())
		charge = max(charge - max_charge * OVERMAP_SHIELD_DECAY * SSMACHINES_DT, 0)
		return
	if(world.time >= regen_after)
		charge = min(charge + regen_rate * SSMACHINES_DT, max_charge)

/// Забирает на себя урон в пределах заряда и возвращает, сколько забрал.
/obj/machinery/ship_module/force_shield/proc/absorb(amount)
	var/taken = min(amount, charge)
	if(taken <= 0)
		return 0
	charge -= taken
	regen_after = world.time + FORCE_SHIELD_REGEN_DELAY
	if(charge <= 0)
		playsound(src, 'sound/machines/engine_alert1.ogg', 50, TRUE)
		visible_message(span_warning("[DECLENT_RU_CAP(src, NOMINATIVE)] теряет поле!"))
	return taken

/obj/machinery/ship_module/force_shield/proc/side_name()
	switch(facing)
		if(0)
			return "нос"
		if(90)
			return "правый борт"
		if(180)
			return "корма"
		if(270)
			return "левый борт"
	return "[facing]°"

/obj/machinery/ship_module/force_shield/examine(mob/user)
	. = ..()
	. += span_notice("Заряд: [round(charge)] из [max_charge]. Прикрывает: [side_name()]. Мультитулом щит поворачивают.")

/obj/machinery/ship_module/force_shield/module_status()
	return "[side_name()] · [round(charge / max_charge * 100)] %"

/obj/machinery/ship_module/force_shield/proc/set_facing(angle)
	facing = SIMPLIFY_DEGREES(angle)
	playsound(src, 'sound/machines/terminal_select.ogg', 30, TRUE)

/obj/machinery/ship_module/force_shield/multitool_act(mob/living/user, obj/item/tool)
	. = TRUE
	set_facing(facing + 90)
	balloon_alert(user, side_name())

// ——— Генератор защитного поля ———

/obj/machinery/ship_module/field_booster
	name = "ship field generator"
	desc = "Тороидальный усилитель. Поднимает ёмкость и скорость восстановления корабельного щита."
	icon_state = "field_booster"
	active_power_usage = 4000
	board_path = /obj/item/circuitboard/ship_field_booster

/obj/machinery/ship_module/field_booster/get_ru_names()
	return alist(
		NOMINATIVE = "генератор защитного поля",
		GENITIVE = "генератора защитного поля",
		DATIVE = "генератору защитного поля",
		ACCUSATIVE = "генератор защитного поля",
		INSTRUMENTAL = "генератором защитного поля",
		PREPOSITIONAL = "генераторе защитного поля",
	)

/obj/machinery/ship_module/field_booster/module_status()
	return "щит +[round(OVERMAP_FIELD_BOOST * 100)] %"

// ——— Гравитационный излучатель ———

/obj/machinery/ship_module/grav_deflector
	name = "ship gravity emitter"
	desc = "Создаёт вокруг корабля гравитационную линзу: снаряды и ракеты сносит мимо. На лучи не действует."
	icon_state = "grav_deflector"
	active_power_usage = 8000
	board_path = /obj/item/circuitboard/ship_grav_deflector

/obj/machinery/ship_module/grav_deflector/get_ru_names()
	return alist(
		NOMINATIVE = "гравитационный излучатель",
		GENITIVE = "гравитационного излучателя",
		DATIVE = "гравитационному излучателю",
		ACCUSATIVE = "гравитационный излучатель",
		INSTRUMENTAL = "гравитационным излучателем",
		PREPOSITIONAL = "гравитационном излучателе",
	)

/obj/machinery/ship_module/grav_deflector/Initialize(mapload)
	. = ..()
	GLOB.ship_deflectors += src

/obj/machinery/ship_module/grav_deflector/Destroy()
	GLOB.ship_deflectors -= src
	return ..()

// ——— Роботизированный защитный комплекс ———

/obj/machinery/ship_module/defense_bay
	name = "ship robotic defense complex"
	desc = "Отсек с охранными роботами. При абордаже выпускает их навстречу нападающим, а после боя забирает обратно."
	icon_state = "defense_bay"
	active_power_usage = 2000
	board_path = /obj/item/circuitboard/ship_defense_bay
	var/list/mob/living/simple_animal/hostile/hivebot/ship_guard/guards = list()
	var/max_guards = 3
	var/next_scan = 0
	var/calm_since = 0
	/// Уничтоженного робота комплекс собирает заново не сразу.
	var/rebuild_until = 0

/obj/machinery/ship_module/defense_bay/get_ru_names()
	return alist(
		NOMINATIVE = "роботизированный защитный комплекс",
		GENITIVE = "роботизированного защитного комплекса",
		DATIVE = "роботизированному защитному комплексу",
		ACCUSATIVE = "роботизированный защитный комплекс",
		INSTRUMENTAL = "роботизированным защитным комплексом",
		PREPOSITIONAL = "роботизированном защитном комплексе",
	)

/obj/machinery/ship_module/defense_bay/Destroy()
	recall()
	return ..()

/obj/machinery/ship_module/defense_bay/module_status()
	return length(guards) ? "роботы в бою: [length(guards)]" : "дежурит"

/obj/machinery/ship_module/defense_bay/process()
	if(world.time < next_scan)
		return
	next_scan = world.time + GUARD_SCAN_DELAY
	if(!online())
		recall()
		return
	var/list/intruders = find_intruders()
	if(length(intruders))
		calm_since = 0
		deploy(intruders)
		return
	if(!length(guards))
		return
	if(!calm_since)
		calm_since = world.time
	else if(world.time - calm_since >= GUARD_CALM_TIME)
		recall()

/// Враги на борту: агрессивные существа и бойцы чужих фракций.
/obj/machinery/ship_module/defense_bay/proc/find_intruders()
	. = list()
	var/obj/overmap/entity/vessel = guarded()
	if(!vessel)
		return
	for(var/mob/living/suspect as anything in GLOB.alive_mob_list)
		if(!isliving(suspect) || suspect.stat == DEAD || faction_check(suspect.faction, list("neutral", "silicon")))
			continue
		if(!ishuman(suspect) && !istype(suspect, /mob/living/simple_animal/hostile))
			continue
		var/turf/spot = get_turf(suspect)
		// Станция огромна: комплекс охраняет свою палубу поблизости, а не весь уровень.
		if(!spot || spot.z != z || get_dist(spot, src) > 60 || isspaceturf(spot))
			continue
		if(SSovermap.resolve_vessel(suspect) == vessel)
			. += suspect

/obj/machinery/ship_module/defense_bay/proc/deploy(list/intruders)
	if(length(guards) < max_guards && world.time >= rebuild_until)
		if(!length(guards))
			playsound(src, 'sound/machines/engine_alert1.ogg', 60, TRUE)
			atom_say("Обнаружено вторжение. Охранный комплекс развёрнут.")
			log_game("[src] deployed guards at [AREACOORD(src)].")
		while(length(guards) < max_guards)
			var/mob/living/simple_animal/hostile/hivebot/ship_guard/guard = new(get_turf(src))
			guards += guard
			RegisterSignal(guard, COMSIG_QDELETING, PROC_REF(on_guard_lost))
	for(var/mob/living/simple_animal/hostile/guard as anything in guards)
		if(!guard.target)
			guard.GiveTarget(get_closest_atom(/mob/living, intruders, guard))

/obj/machinery/ship_module/defense_bay/proc/on_guard_lost(datum/source)
	SIGNAL_HANDLER
	guards -= source
	rebuild_until = world.time + GUARD_REBUILD_TIME

/obj/machinery/ship_module/defense_bay/proc/recall()
	calm_since = 0
	for(var/mob/living/guard as anything in guards)
		UnregisterSignal(guard, COMSIG_QDELETING)
		do_sparks(3, TRUE, guard)
		qdel(guard)
	guards.Cut()

/mob/living/simple_animal/hostile/hivebot/ship_guard
	name = "security robot"
	desc = "Охранный робот корабельного защитного комплекса."
	icon_state = "SecBot"
	icon_living = "SecBot"
	icon_dead = "SecBot"
	color = "#9fd0ff"
	health = 60
	maxHealth = 60
	ranged = TRUE
	retreat_distance = 2
	minimum_distance = 2
	projectiletype = /obj/projectile/beam/laser
	projectilesound = 'sound/weapons/laser.ogg'
	faction = list("neutral", "silicon")
	gold_core_spawnable = NO_SPAWN
	loot = list(/obj/effect/decal/cleanable/blood/gibs/robot)

/mob/living/simple_animal/hostile/hivebot/ship_guard/get_ru_names()
	return alist(
		NOMINATIVE = "охранный робот",
		GENITIVE = "охранного робота",
		DATIVE = "охранному роботу",
		ACCUSATIVE = "охранного робота",
		INSTRUMENTAL = "охранным роботом",
		PREPOSITIONAL = "охранном роботе",
	)

#undef GUARD_SCAN_DELAY
#undef GUARD_CALM_TIME
#undef GUARD_REBUILD_TIME
#undef FORCE_SHIELD_REGEN_DELAY
