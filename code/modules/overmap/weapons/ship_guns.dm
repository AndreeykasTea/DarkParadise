#define SHIP_GUN_SHAKE_RANGE 3
#define SHIP_GUN_TURN_TIME (0.15 SECONDS)

GLOBAL_LIST_EMPTY(ship_guns)

/obj/machinery/ship_gun
	name = "ship gun"
	desc = "Корабельное орудие. Управляется со штурвала или с консоли наводчика."
	icon = 'icons/obj/machines/ship_guns.dmi'
	icon_state = "autocannon"
	// Картинка 64×64, основание орудия — на своей клетке, стволы выходят за неё.
	pixel_w = -16
	pixel_z = -16
	anchored = TRUE
	density = TRUE
	max_integrity = 300
	use_power = NO_POWER_USE
	resistance_flags = FIRE_PROOF
	var/projectile_type = /obj/projectile/bullet/ship_autocannon
	var/fire_sound = 'sound/weapons/gunshots/gunshot_mg.ogg'
	var/fire_echo = 'sound/effects/explosion_distant.ogg'
	var/fire_shake = 1
	var/turret = FALSE
	var/fire_delay = 2 SECONDS
	var/burst = 1
	var/burst_delay = 0
	var/arc = 90
	var/ammo_type
	var/ammo = 0
	var/max_ammo = 0
	var/ammo_per_shot = 1
	var/point_defense = FALSE
	var/board_path
	var/weapon_kind = "autocannon"
	var/loader_id
	/// Энергия из сети на выстрел (Вт·тик). 0 — орудие питания не требует.
	var/power_per_shot = 0
	/// Роль в автоматической обороне: SHIP_PD_* или null.
	var/pd_role
	/// Радиус обороны, мировых единиц.
	var/pd_range = OVERMAP_PD_RANGE
	/// Шанс сбить угрозу одним залпом, в процентах.
	var/pd_chance = OVERMAP_PD_CHANCE
	/// Пауза между залпами обороны.
	var/pd_delay = 1 SECONDS
	var/pd_next = 0
	/// Цель самонаведения для следующего снаряда (её задаёт оборона).
	var/pending_homing_uid
	/// Срабатывает на месте, без снаряда.
	var/instant_discharge = FALSE

/obj/machinery/ship_gun/Initialize(mapload)
	if(point_defense && !pd_role)
		pd_role = SHIP_PD_GUN
	// Обороне нужна реакция быстрее обычного шага машин: ракета пролетает зону за секунду.
	if(pd_role)
		subsystem_type = /datum/controller/subsystem/processing/fastprocess
	if(power_per_shot && use_power == NO_POWER_USE)
		use_power = IDLE_POWER_USE
	. = ..()
	if(board_path)
		component_parts = list(new board_path(src))
		var/obj/item/circuitboard/board = component_parts[1]
		for(var/part_type, count in board.req_components)
			if(ispath(part_type, /obj/item/stack))
				component_parts += new part_type(src, count)
			else
				for(var/index in 1 to count)
					component_parts += new part_type(src)
	if(mapload && max_ammo)
		ammo = max_ammo
	AddComponent(/datum/component/ship_weapon, arc = arc, automatic = pd_role && pd_role != SHIP_PD_GUN)
	GLOB.ship_guns += src

/obj/machinery/ship_gun/Destroy()
	GLOB.ship_guns -= src
	return ..()

/obj/machinery/ship_gun/multitool_act(mob/living/user, obj/item/tool)
	. = TRUE
	if(!max_ammo)
		balloon_alert(user, "нечего заряжать")
		return
	var/new_id = tgui_input_text(user, "ID зарядника, от которого орудие будет получать боезапас", "Привязка к заряднику", loader_id, max_length = MAX_NAME_LEN)
	if(isnull(new_id) || QDELETED(src) || !user.Adjacent(src))
		return
	loader_id = new_id || null
	balloon_alert(user, loader_id ? "привязано" : "привязка снята")

/obj/machinery/ship_gun/shuttleRotate(rotation, params)
	. = ..()
	if(turret)
		transform = matrix()
	SEND_SIGNAL(src, COMSIG_OVERMAP_WEAPON_ROTATED, rotation)

/obj/machinery/ship_gun/examine(mob/user)
	. = ..()
	if(max_ammo)
		. += span_notice("Боезапас: [ammo]/[max_ammo].")
		. += span_notice(loader_id ? "Привязано к заряднику «[loader_id]»." : "Мультитулом можно привязать к заряднику по ID.")

/obj/machinery/ship_gun/proc/can_fire()
	if((stat & BROKEN) || !anchored || panel_open)
		return FALSE
	if(max_ammo && ammo < ammo_per_shot)
		return FALSE
	return has_power()

/// Хватает ли орудию питания на выстрел.
/obj/machinery/ship_gun/proc/has_power()
	if(!power_per_shot)
		return TRUE
	var/area/source = power_area()
	// Сигнал о смене питания приходит только машинам самого отсека, поэтому наружные орудия спрашивают её сами.
	if(source && source != get_area(src))
		return source.powered(power_channel)
	return !(stat & NOPOWER)

/// Отсек, который питает орудие: снаружи корпуса — ближайший за обшивкой.
/obj/machinery/ship_gun/proc/power_area()
	var/area/own = get_area(src)
	if(!isspacearea(own))
		return own
	for(var/turf/near as anything in RANGE_TURFS(1, src))
		var/area/hull = near.loc
		if(!isspacearea(hull))
			return hull
	return own

/// Списывает цену выстрела: боезапас и энергию.
/obj/machinery/ship_gun/proc/pay_shot(rounds = ammo_per_shot)
	if(max_ammo)
		ammo = max(ammo - rounds, 0)
	if(power_per_shot)
		var/area/source = power_area()
		source?.use_power(power_per_shot, power_channel)

/obj/machinery/ship_gun/proc/gain_rounds(ammo_path, count)
	. = clamp(count, 0, max_ammo - ammo)
	ammo += .

/obj/machinery/ship_gun/proc/make_shot()
	if(!can_fire())
		playsound(src, 'sound/weapons/empty.ogg', 40, TRUE)
		return null
	pay_shot()
	var/obj/projectile/shot = new projectile_type(null)
	if(pending_homing_uid)
		shot.overmap_homing_uid = pending_homing_uid
		pending_homing_uid = null
	return shot

/obj/machinery/ship_gun/proc/fire_effects(hull_angle)
	playsound(src, fire_sound, 75, TRUE, extrarange = 8)
	if(fire_echo)
		playsound(src, fire_echo, 35, TRUE, extrarange = 16)
	if(turret)
		face_hull_angle(hull_angle)
	var/obj/effect/temp_visual/dir_setting/firing_effect/flash = new(get_turf(src), angle2dir(hull_angle))
	flash.pixel_w = round(sin(hull_angle) * 12)
	flash.pixel_z = round(cos(hull_angle) * 12)
	for(var/mob/living/nearby in range(SHIP_GUN_SHAKE_RANGE, src))
		shake_camera(nearby, 1, fire_shake)

/// Башня берёт ближайшую сторону света, остаток доворачивается матрицей.
/obj/machinery/ship_gun/proc/face_hull_angle(hull_angle)
	setDir(angle2dir_cardinal(hull_angle))
	animate(src, transform = matrix().Turn(hull_angle - dir2angle(dir)), time = SHIP_GUN_TURN_TIME)

/obj/machinery/ship_gun/item_interaction(mob/living/user, obj/item/used, list/modifiers)
	if(!ammo_type || !istype(used, ammo_type))
		return ..()
	var/obj/item/ship_ammo/pack = used
	if(ammo >= max_ammo)
		balloon_alert(user, "заряжено полностью")
		return ITEM_INTERACT_BLOCKING
	if(!do_after(user, pack.load_time, src))
		return ITEM_INTERACT_BLOCKING
	if(QDELETED(pack) || ammo >= max_ammo)
		return ITEM_INTERACT_BLOCKING
	gain_rounds(pack.type, pack.rounds)
	playsound(src, 'sound/weapons/gun_interactions/rifle_load.ogg', 50, TRUE)
	balloon_alert(user, "заряжено")
	qdel(pack)
	return ITEM_INTERACT_SUCCESS

/obj/machinery/ship_gun/wrench_act(mob/living/user, obj/item/tool)
	. = TRUE
	default_unfasten_wrench(user, tool)

/obj/machinery/ship_gun/screwdriver_act(mob/living/user, obj/item/tool)
	if(anchored)
		return default_deconstruction_screwdriver(user, icon_state, icon_state, tool)
	if(tool.use_tool(src, user, volume = tool.tool_volume))
		setDir(turn(dir, -90))
		SEND_SIGNAL(src, COMSIG_OVERMAP_WEAPON_ROTATED, 0, dir)
	return TRUE

/obj/machinery/ship_gun/crowbar_act(mob/living/user, obj/item/tool)
	return default_deconstruction_crowbar(user, tool)

/obj/machinery/ship_gun/process()
	if(!pd_role || world.time < pd_next || !can_fire())
		return
	var/datum/component/ship_weapon/weapon = GetComponent(/datum/component/ship_weapon)
	var/obj/overmap/entity/vessel = weapon?.host()
	if(!weapon?.automatic || !vessel?.sector || vessel.is_jumping())
		return
	var/list/point = weapon.world_position(vessel)
	if(!point)
		return
	if(pd_engage(weapon, vessel, point))
		pd_next = world.time + pd_delay

/// Один залп автоматической обороны. TRUE — орудие отработало.
/obj/machinery/ship_gun/proc/pd_engage(datum/component/ship_weapon/weapon, obj/overmap/entity/vessel, list/point)
	var/datum/overmap_projectile/threat = overmap_pd_threat(vessel, point[1], point[2], pd_range)
	if(!threat)
		return FALSE
	pay_shot(pd_role == SHIP_PD_GUN ? OVERMAP_PD_AMMO : ammo_per_shot)
	fire_effects(weapon.hull_angle(vessel, delta_to_angle(threat.world_x - point[1], threat.world_y - point[2])))
	if(prob(pd_chance - threat.payload.overmap_pd_evasion))
		SSovermap.show_sector_explosion(threat.sector, threat.world_x, threat.world_y)
		qdel(threat)
	return TRUE

/obj/overmap/entity/proc/friendly_vessel(obj/overmap/entity/other)
	return other && (other == src || other == docked_to || other == docked_ship || other.docked_to == src || other.docked_ship == src)

/obj/machinery/ship_gun/autocannon
	name = "ship autocannon"
	desc = "Скорострельная кинетическая турель с круговым обстрелом. В автоматическом режиме сбивает торпеды, подлетающие к кораблю."
	fire_sound = 'sound/weapons/gunshots/gunshot_strong.ogg'
	turret = TRUE
	burst = 4
	burst_delay = 0.12 SECONDS
	fire_delay = 1.5 SECONDS
	arc = 360
	ammo_type = /obj/item/ship_ammo/autocannon
	max_ammo = 90
	pd_role = SHIP_PD_GUN
	pd_delay = 2 SECONDS
	board_path = /obj/item/circuitboard/ship_gun/autocannon

/obj/machinery/ship_gun/autocannon/fire_effects(hull_angle)
	. = ..()
	playsound(src, SFX_CASING_DROP, 30, TRUE)

/obj/machinery/ship_gun/autocannon/get_ru_names()
	return alist(
		NOMINATIVE = "корабельная автопушка",
		GENITIVE = "корабельной автопушки",
		DATIVE = "корабельной автопушке",
		ACCUSATIVE = "корабельную автопушку",
		INSTRUMENTAL = "корабельной автопушкой",
		PREPOSITIONAL = "корабельной автопушке",
	)

/obj/machinery/ship_gun/laser
	name = "ship laser"
	desc = "Энергетическое орудие без боезапаса. Хорошо пробивает щиты."
	icon_state = "laser"
	projectile_type = /obj/projectile/beam/ship_laser
	fire_sound = 'sound/overmap/laser_cannon_fire.ogg'
	fire_echo = null
	fire_delay = 2.5 SECONDS
	power_per_shot = 4000
	board_path = /obj/item/circuitboard/ship_gun/laser
	weapon_kind = "laser"

/obj/machinery/ship_gun/laser/get_ru_names()
	return alist(
		NOMINATIVE = "корабельный лазер",
		GENITIVE = "корабельного лазера",
		DATIVE = "корабельному лазеру",
		ACCUSATIVE = "корабельный лазер",
		INSTRUMENTAL = "корабельным лазером",
		PREPOSITIONAL = "корабельном лазере",
	)

/obj/machinery/ship_gun/railgun
	name = "ship railgun"
	desc = "Электромагнитное орудие. Болванка прошивает несколько переборок и почти не замечает щитов, но перезаряжается долго."
	icon_state = "railgun"
	projectile_type = /obj/projectile/bullet/ship_railgun
	fire_sound = 'sound/overmap/railgun_fire.ogg'
	fire_shake = 3
	fire_delay = 8 SECONDS
	arc = 30
	ammo_type = /obj/item/ship_ammo/railgun
	max_ammo = 6
	board_path = /obj/item/circuitboard/ship_gun/railgun
	weapon_kind = "railgun"
	var/shrapnel_ammo = 0

/obj/machinery/ship_gun/railgun/gain_rounds(ammo_path, count)
	. = ..()
	if(ispath(ammo_path, /obj/item/ship_ammo/railgun/shrapnel))
		shrapnel_ammo += .

/obj/machinery/ship_gun/railgun/make_shot()
	var/shrapnel = shrapnel_ammo > 0
	. = ..()
	if(!. || !shrapnel)
		return
	shrapnel_ammo--
	qdel(.)
	return new /obj/projectile/bullet/ship_railgun/shrapnel(null)

/obj/machinery/ship_gun/railgun/examine(mob/user)
	. = ..()
	if(shrapnel_ammo)
		. += span_notice("Из них шрапнельных: [shrapnel_ammo].")

/obj/machinery/ship_gun/railgun/get_ru_names()
	return alist(
		NOMINATIVE = "корабельный рельсотрон",
		GENITIVE = "корабельного рельсотрона",
		DATIVE = "корабельному рельсотрону",
		ACCUSATIVE = "корабельный рельсотрон",
		INSTRUMENTAL = "корабельным рельсотроном",
		PREPOSITIONAL = "корабельном рельсотроне",
	)

/obj/machinery/ship_gun/torpedo
	name = "torpedo launcher"
	desc = "Пусковая труба для корабельных торпед. Торпеда летит медленно и может быть сбита, зато взрыв проламывает корпус."
	icon_state = "torpedo_tube"
	projectile_type = /obj/projectile/bullet/ship_artillery/torpedo
	fire_sound = 'sound/weapons/rocketlaunch.ogg'
	fire_shake = 2
	fire_delay = 6 SECONDS
	arc = 60
	ammo_type = /obj/item/ship_ammo/torpedo
	max_ammo = 2
	board_path = /obj/item/circuitboard/ship_gun/torpedo
	weapon_kind = "torpedo"

/obj/machinery/ship_gun/torpedo/get_ru_names()
	return alist(
		NOMINATIVE = "торпедный аппарат",
		GENITIVE = "торпедного аппарата",
		DATIVE = "торпедному аппарату",
		ACCUSATIVE = "торпедный аппарат",
		INSTRUMENTAL = "торпедным аппаратом",
		PREPOSITIONAL = "торпедном аппарате",
	)

/obj/projectile/bullet/ship_autocannon
	name = "autocannon shell"
	icon_state = "gaussstrong"
	color = "#ffc070"
	damage = 30
	armour_penetration = 20
	overmap_velocity = 110
	overmap_radar_visible = TRUE
	overmap_impact_sound = 'sound/effects/explosioncreak1.ogg'

/obj/projectile/beam/ship_laser
	name = "ship laser"
	icon_state = "heavylaser"
	damage = 45
	armour_penetration = 10
	overmap_velocity = 120
	overmap_radar_visible = TRUE
	overmap_impact_sound = 'sound/weapons/sear.ogg'
	ship_shield_factor = 1.5

/obj/projectile/bullet/ship_railgun
	name = "railgun slug"
	icon_state = "gauss"
	damage = 90
	armour_penetration = 60
	overmap_velocity = 160
	overmap_radar_visible = TRUE
	overmap_impact_sound = 'sound/effects/meteorimpact.ogg'
	ship_penetrations = 4
	ship_penetration_decay = 0.8
	ship_shield_factor = 0.5
	ship_shield_pierce = TRUE

/obj/projectile/bullet/ship_railgun/shrapnel
	name = "railgun shrapnel slug"
	damage = 60
	ship_penetrations = 1
	ship_shield_factor = 1
	ship_shield_pierce = FALSE

/obj/projectile/bullet/ship_railgun/shrapnel/on_hit(atom/target, blocked = 0, hit_zone)
	. = ..()
	if(ship_piercing)
		return
	var/turf/spot = get_turf(target)
	if(!spot)
		return
	for(var/index in 1 to OVERMAP_RAILGUN_SHRAPNEL_COUNT)
		var/obj/projectile/shrapnel/fragment = new(spot)
		fragment.firer = firer
		fragment.firer_source_atom = src
		fragment.fire(index * 360 / OVERMAP_RAILGUN_SHRAPNEL_COUNT + rand(-10, 10))

/obj/projectile/bullet/ship_artillery/torpedo
	name = "ship torpedo"
	icon = 'icons/obj/weapons/ammo.dmi'
	icon_state = "84mm-he"
	damage = 150
	overmap_velocity = 25
	ship_penetrations = 0
	// Торпеда доворачивает на захваченную цель, но легко уходит на приманку.
	overmap_turn_rate = 12
	overmap_interceptable = TRUE

/obj/projectile/bullet/ship_artillery/torpedo/detonate(turf/spot)
	if(detonated || !spot)
		return
	detonated = TRUE
	explosion(spot, devastation_range = 1, heavy_impact_range = 3, light_impact_range = 5, flash_range = 4, adminlog = TRUE, cause = "ship torpedo")
	qdel(src)

/obj/item/ship_ammo
	name = "ship ammunition"
	desc = "Боеприпасы для корабельного орудия."
	icon = 'icons/obj/weapons/ammo.dmi'
	icon_state = "ammobox_338"
	w_class = WEIGHT_CLASS_BULKY
	var/rounds = 1
	var/load_time = 2 SECONDS

/obj/item/ship_ammo/autocannon
	name = "autocannon ammo box"
	desc = "Короб с лентой снарядов для корабельной автопушки."
	rounds = 30

/obj/item/ship_ammo/autocannon/get_ru_names()
	return alist(
		NOMINATIVE = "короб снарядов автопушки",
		GENITIVE = "короба снарядов автопушки",
		DATIVE = "коробу снарядов автопушки",
		ACCUSATIVE = "короб снарядов автопушки",
		INSTRUMENTAL = "коробом снарядов автопушки",
		PREPOSITIONAL = "коробе снарядов автопушки",
	)

/obj/item/ship_ammo/railgun
	name = "railgun slugs"
	desc = "Кассета вольфрамовых болванок для рельсотрона."
	icon_state = "box_12.7"
	rounds = 3

/obj/item/ship_ammo/railgun/shrapnel
	name = "railgun shrapnel slugs"
	desc = "Кассета болванок с осколочной рубашкой. Не пробивает щиты, зато после последней переборки разлетается шрапнелью."
	color = "#ffb27a"

/obj/item/ship_ammo/railgun/shrapnel/get_ru_names()
	return alist(
		NOMINATIVE = "кассета шрапнельных болванок",
		GENITIVE = "кассеты шрапнельных болванок",
		DATIVE = "кассете шрапнельных болванок",
		ACCUSATIVE = "кассету шрапнельных болванок",
		INSTRUMENTAL = "кассетой шрапнельных болванок",
		PREPOSITIONAL = "кассете шрапнельных болванок",
	)

/obj/item/ship_ammo/railgun/get_ru_names()
	return alist(
		NOMINATIVE = "кассета болванок рельсотрона",
		GENITIVE = "кассеты болванок рельсотрона",
		DATIVE = "кассете болванок рельсотрона",
		ACCUSATIVE = "кассету болванок рельсотрона",
		INSTRUMENTAL = "кассетой болванок рельсотрона",
		PREPOSITIONAL = "кассете болванок рельсотрона",
	)

/obj/item/ship_ammo/torpedo
	name = "ship torpedo"
	desc = "Корабельная торпеда. Тяжёлая — заряжать долго."
	icon_state = "84mm-he"
	w_class = WEIGHT_CLASS_HUGE
	load_time = 5 SECONDS

/obj/item/ship_ammo/torpedo/get_ru_names()
	return alist(
		NOMINATIVE = "корабельная торпеда",
		GENITIVE = "корабельной торпеды",
		DATIVE = "корабельной торпеде",
		ACCUSATIVE = "корабельную торпеду",
		INSTRUMENTAL = "корабельной торпедой",
		PREPOSITIONAL = "корабельной торпеде",
	)

/obj/item/circuitboard/ship_gun
	board_name = "Ship gun"
	board_type = "machine"
	greyscale_colors = CIRCUIT_COLOR_SECURITY

/obj/item/circuitboard/ship_gun/autocannon
	board_name = "Ship autocannon"
	build_path = /obj/machinery/ship_gun/autocannon
	req_components = list(/obj/item/stock_parts/manipulator = 2, /obj/item/stock_parts/matter_bin = 2, /obj/item/stack/sheet/plasteel = 5)

/obj/item/circuitboard/ship_gun/laser
	board_name = "Ship laser"
	build_path = /obj/machinery/ship_gun/laser
	req_components = list(/obj/item/stock_parts/micro_laser = 4, /obj/item/stock_parts/capacitor = 2, /obj/item/stack/cable_coil = 10)

/obj/item/circuitboard/ship_gun/railgun
	board_name = "Ship railgun"
	build_path = /obj/machinery/ship_gun/railgun
	req_components = list(/obj/item/stock_parts/capacitor = 4, /obj/item/stock_parts/manipulator = 2, /obj/item/stack/sheet/plasteel = 10)

/obj/item/circuitboard/ship_gun/torpedo
	board_name = "Torpedo launcher"
	build_path = /obj/machinery/ship_gun/torpedo
	req_components = list(/obj/item/stock_parts/manipulator = 2, /obj/item/stock_parts/matter_bin = 2, /obj/item/stack/sheet/plasteel = 10)

/datum/design/ship_gun_autocannon
	name = "Machine Board (Ship Autocannon)"
	desc = "Плата корабельной автопушки."
	id = "ship_gun_autocannon"
	build_type = IMPRINTER
	build_path = /obj/item/circuitboard/ship_gun/autocannon
	materials = list(MAT_GLASS = 1000)
	req_tech = list(RESEARCH_TREE_COMBAT = 3, RESEARCH_TREE_ENGINEERING = 3)
	category = list(CIRCUIT_IMPRINTER_CATEGORY_ENGINEERING)

/datum/design/ship_gun_autocannon/railgun
	name = "Machine Board (Ship Railgun)"
	desc = "Плата корабельного рельсотрона."
	id = "ship_gun_railgun"
	build_path = /obj/item/circuitboard/ship_gun/railgun
	req_tech = list(RESEARCH_TREE_COMBAT = 5, RESEARCH_TREE_MAGNETS = 5)

/datum/design/ship_gun_autocannon/torpedo
	name = "Machine Board (Torpedo Launcher)"
	desc = "Плата торпедного аппарата."
	id = "ship_gun_torpedo"
	build_path = /obj/item/circuitboard/ship_gun/torpedo
	req_tech = list(RESEARCH_TREE_COMBAT = 5, RESEARCH_TREE_ENGINEERING = 4)

/datum/design/ship_ammo_autocannon
	name = "Autocannon Ammo Box"
	desc = "Короб снарядов для корабельной автопушки."
	id = "ship_ammo_autocannon"
	build_type = PROTOLATHE
	build_path = /obj/item/ship_ammo/autocannon
	materials = list(MAT_METAL = 6000)
	req_tech = list(RESEARCH_TREE_COMBAT = 3)
	category = list(PROTOLATHE_CATEGORY_WEAPON)

/datum/design/ship_ammo_autocannon/railgun
	name = "Railgun Slugs"
	desc = "Кассета болванок для рельсотрона."
	id = "ship_ammo_railgun"
	build_path = /obj/item/ship_ammo/railgun
	materials = list(MAT_METAL = 4000, MAT_TITANIUM = 3000)
	req_tech = list(RESEARCH_TREE_COMBAT = 5)

/datum/design/ship_ammo_autocannon/railgun_shrapnel
	name = "Railgun Shrapnel Slugs"
	desc = "Кассета шрапнельных болванок для рельсотрона."
	id = "ship_ammo_railgun_shrapnel"
	build_path = /obj/item/ship_ammo/railgun/shrapnel
	materials = list(MAT_METAL = 5000, MAT_TITANIUM = 2000)
	req_tech = list(RESEARCH_TREE_COMBAT = 5)

/datum/design/ship_ammo_autocannon/torpedo
	name = "Ship Torpedo"
	desc = "Корабельная торпеда."
	id = "ship_ammo_torpedo"
	build_path = /obj/item/ship_ammo/torpedo
	materials = list(MAT_METAL = 8000, MAT_PLASMA = 4000)
	req_tech = list(RESEARCH_TREE_COMBAT = 5, RESEARCH_TREE_MATERIALS = 4)

#undef SHIP_GUN_SHAKE_RANGE
#undef SHIP_GUN_TURN_TIME
