// Кинетика, ракеты и средства обороны: гравитационная пушка, ускоритель, ракетные комплексы,
// перехватчики, оборонительная турель, ЭМИ-генератор и пусковая установка приманок.

#define GRAVITY_IMPULSE 420
#define GRAVITY_THROW_RANGE 3

/obj/machinery/ship_gun/heavy
	icon = 'icons/obj/machines/ship_guns.dmi'
	board_path = null

// ——— Гравитационная пушка ———

/obj/machinery/ship_gun/heavy/gravity
	name = "ship gravity cannon"
	desc = "Гравитационный заряд толкает или притягивает корабль-цель, а внутри него швыряет всё незакреплённое. Режим переключается мультитулом."
	icon_state = "gravity"
	projectile_type = /obj/projectile/ship_graviton
	fire_sound = 'sound/effects/gravhit.ogg'
	fire_delay = 6 SECONDS
	arc = 60
	power_per_shot = 9000
	board_path = /obj/item/circuitboard/ship_gun/gravity
	weapon_kind = "gravity"
	/// Притягивать цель вместо того, чтобы отталкивать.
	var/pull = FALSE

/obj/machinery/ship_gun/heavy/gravity/get_ru_names()
	return alist(
		NOMINATIVE = "корабельная гравитационная пушка",
		GENITIVE = "корабельной гравитационной пушки",
		DATIVE = "корабельной гравитационной пушке",
		ACCUSATIVE = "корабельную гравитационную пушку",
		INSTRUMENTAL = "корабельной гравитационной пушкой",
		PREPOSITIONAL = "корабельной гравитационной пушке",
	)

/obj/machinery/ship_gun/heavy/gravity/examine(mob/user)
	. = ..()
	. += span_notice("Режим: [pull ? "притяжение" : "отталкивание"].")

/obj/machinery/ship_gun/heavy/gravity/multitool_act(mob/living/user, obj/item/tool)
	. = TRUE
	pull = !pull
	balloon_alert(user, pull ? "притяжение" : "отталкивание")

/obj/machinery/ship_gun/heavy/gravity/make_shot()
	var/obj/projectile/ship_graviton/shot = ..()
	if(shot)
		shot.pull = pull
		shot.ship_impulse = pull ? -GRAVITY_IMPULSE : GRAVITY_IMPULSE
	return shot

/obj/projectile/ship_graviton
	name = "graviton"
	icon = 'icons/obj/weapons/guns/projectiles.dmi'
	icon_state = "kinetic_blast"
	color = "#b98cff"
	damage = 10
	overmap_velocity = 110
	overmap_radar_visible = TRUE
	overmap_deflectable = FALSE
	overmap_impact_sound = 'sound/effects/gravhit.ogg'
	ship_shield_factor = 0.5
	var/pull = FALSE

/obj/projectile/ship_graviton/on_hit(atom/target, blocked = 0, hit_zone)
	. = ..()
	var/turf/spot = get_turf(target)
	if(!spot)
		return
	for(var/atom/movable/thing in range(GRAVITY_THROW_RANGE, spot))
		if(thing.anchored || thing == src || (!isobj(thing) && !isliving(thing)))
			continue
		var/direction = pull ? get_dir(thing, spot) : get_dir(spot, thing)
		if(!direction)
			direction = angle2dir(Angle)
		thing.throw_at(get_ranged_target_turf(thing, direction, GRAVITY_THROW_RANGE + 1), GRAVITY_THROW_RANGE + 1, 2)

// ——— Кинетический ускоритель ———

/obj/machinery/ship_gun/heavy/kinetic
	name = "ship kinetic accelerator"
	desc = "Разгоняет тяжёлую болванку. Пробивает пару переборок и сбивает цель с курса."
	icon_state = "kinetic"
	projectile_type = /obj/projectile/bullet/ship_kinetic
	fire_sound = 'sound/overmap/railgun_fire.ogg'
	fire_shake = 2
	fire_delay = 5 SECONDS
	arc = 45
	ammo_type = /obj/item/ship_ammo/kinetic
	max_ammo = 8
	power_per_shot = 3000
	board_path = /obj/item/circuitboard/ship_gun/kinetic
	weapon_kind = "kinetic"

/obj/machinery/ship_gun/heavy/kinetic/get_ru_names()
	return alist(
		NOMINATIVE = "корабельный кинетический ускоритель",
		GENITIVE = "корабельного кинетического ускорителя",
		DATIVE = "корабельному кинетическому ускорителю",
		ACCUSATIVE = "корабельный кинетический ускоритель",
		INSTRUMENTAL = "корабельным кинетическим ускорителем",
		PREPOSITIONAL = "корабельном кинетическом ускорителе",
	)

/obj/projectile/bullet/ship_kinetic
	name = "kinetic slug"
	icon_state = "gaussstrong"
	color = "#e0e8ff"
	damage = 70
	armour_penetration = 40
	overmap_velocity = 170
	overmap_radar_visible = TRUE
	overmap_impact_sound = 'sound/effects/meteorimpact.ogg'
	ship_penetrations = 2
	ship_penetration_decay = 0.7
	ship_impulse = 260

// ——— Неуправляемый ракетный комплекс ———

/obj/machinery/ship_gun/heavy/rockets
	name = "ship rocket pod"
	desc = "Залп из шести малых неуправляемых ракет. Каждая рвётся при попадании."
	icon_state = "rockets"
	projectile_type = /obj/projectile/bullet/ship_artillery/rocket
	fire_sound = 'sound/weapons/rocketlaunch.ogg'
	fire_delay = 8 SECONDS
	burst = 6
	burst_delay = 0.15 SECONDS
	arc = 60
	ammo_type = /obj/item/ship_ammo/rockets
	max_ammo = 12
	board_path = /obj/item/circuitboard/ship_gun/rockets
	weapon_kind = "rockets"

/obj/machinery/ship_gun/heavy/rockets/get_ru_names()
	return alist(
		NOMINATIVE = "корабельный ракетный комплекс",
		GENITIVE = "корабельного ракетного комплекса",
		DATIVE = "корабельному ракетному комплексу",
		ACCUSATIVE = "корабельный ракетный комплекс",
		INSTRUMENTAL = "корабельным ракетным комплексом",
		PREPOSITIONAL = "корабельном ракетном комплексе",
	)

/obj/projectile/bullet/ship_artillery/rocket
	name = "ship rocket"
	icon = 'icons/obj/weapons/ammo.dmi'
	icon_state = "84mm-he"
	damage = 35
	overmap_velocity = 80
	overmap_spread = 5
	overmap_interceptable = TRUE
	ship_penetrations = 0

/obj/projectile/bullet/ship_artillery/rocket/detonate(turf/spot)
	if(detonated || !spot)
		return
	detonated = TRUE
	explosion(spot, devastation_range = 0, heavy_impact_range = 0, light_impact_range = 2, flash_range = 1, adminlog = TRUE, cause = "ship rocket")
	qdel(src)

// ——— Ракеты-перехватчики ———

/obj/machinery/ship_gun/heavy/interceptor
	name = "ship interceptor launcher"
	desc = "Пусковая установка самонаводящихся перехватчиков. Работает только по ракетам и торпедам."
	icon_state = "interceptor"
	projectile_type = /obj/projectile/bullet/ship_missile/interceptor
	fire_sound = 'sound/weapons/rocketlaunch.ogg'
	fire_delay = 1 SECONDS
	turret = TRUE
	arc = 360
	ammo_type = /obj/item/ship_ammo/interceptor
	max_ammo = 9
	pd_role = SHIP_PD_MISSILE
	pd_range = 600
	pd_delay = 1 SECONDS
	board_path = /obj/item/circuitboard/ship_gun/interceptor
	weapon_kind = "interceptor"

/obj/machinery/ship_gun/heavy/interceptor/get_ru_names()
	return alist(
		NOMINATIVE = "пусковая установка перехватчиков",
		GENITIVE = "пусковой установки перехватчиков",
		DATIVE = "пусковой установке перехватчиков",
		ACCUSATIVE = "пусковую установку перехватчиков",
		INSTRUMENTAL = "пусковой установкой перехватчиков",
		PREPOSITIONAL = "пусковой установке перехватчиков",
	)

/obj/machinery/ship_gun/heavy/interceptor/pd_engage(datum/component/ship_weapon/weapon, obj/overmap/entity/vessel, list/point)
	var/datum/overmap_projectile/threat = overmap_pd_threat(vessel, point[1], point[2], pd_range, TRUE)
	if(!threat)
		return FALSE
	pending_homing_uid = threat.UID()
	if(!weapon.fire_at(vessel, threat.world_x, threat.world_y, FALSE))
		pending_homing_uid = null
		return FALSE
	threat.chased_until = world.time + 6 SECONDS
	return TRUE

/obj/projectile/bullet/ship_missile
	name = "ship missile"
	icon = 'icons/obj/weapons/ammo.dmi'
	icon_state = "84mm-he"
	damage = 30
	overmap_velocity = 120
	overmap_radar_visible = TRUE
	overmap_impact_sound = 'sound/effects/explosion1.ogg'

/obj/projectile/bullet/ship_missile/interceptor
	name = "interceptor"
	color = "#ffe27a"
	damage = 15
	overmap_velocity = 150
	overmap_turn_rate = 240
	overmap_range = 900
	overmap_decoy_resist = 100

// ——— Ракеты с ИИ ———

/obj/machinery/ship_gun/heavy/smart_missile
	name = "ship smart missile launcher"
	desc = "Ракеты с бортовым ИИ: уклоняются от ПРО, не ведутся на слабые приманки и сами ищут новую цель."
	icon_state = "smart_missile"
	projectile_type = /obj/projectile/bullet/ship_artillery/smart_missile
	fire_sound = 'sound/weapons/rocketlaunch.ogg'
	fire_shake = 2
	fire_delay = 6 SECONDS
	arc = 120
	ammo_type = /obj/item/ship_ammo/smart_missile
	max_ammo = 4
	board_path = /obj/item/circuitboard/ship_gun/smart_missile
	weapon_kind = "smart_missile"

/obj/machinery/ship_gun/heavy/smart_missile/get_ru_names()
	return alist(
		NOMINATIVE = "пусковая установка ракет с ИИ",
		GENITIVE = "пусковой установки ракет с ИИ",
		DATIVE = "пусковой установке ракет с ИИ",
		ACCUSATIVE = "пусковую установку ракет с ИИ",
		INSTRUMENTAL = "пусковой установкой ракет с ИИ",
		PREPOSITIONAL = "пусковой установке ракет с ИИ",
	)

/obj/projectile/bullet/ship_artillery/smart_missile
	name = "smart missile"
	icon = 'icons/obj/weapons/ammo.dmi'
	icon_state = "84mm-he"
	color = "#7dffa0"
	damage = 90
	overmap_velocity = 60
	overmap_turn_rate = 70
	overmap_retarget = TRUE
	overmap_decoy_resist = 70
	overmap_pd_evasion = 40
	overmap_interceptable = TRUE
	ship_penetrations = 0

/obj/projectile/bullet/ship_artillery/smart_missile/detonate(turf/spot)
	if(detonated || !spot)
		return
	detonated = TRUE
	explosion(spot, devastation_range = 0, heavy_impact_range = 1, light_impact_range = 3, flash_range = 2, adminlog = TRUE, cause = "ship smart missile")
	qdel(src)

// ——— Автоматическая оборонительная турель ———

/obj/machinery/ship_gun/heavy/defense_turret
	name = "ship defense turret"
	desc = "Спаренная турель. Сама открывает огонь по подам и малым кораблям, взявшим корабль на прицел."
	icon_state = "defense_turret"
	projectile_type = /obj/projectile/bullet/ship_autocannon
	fire_sound = 'sound/weapons/gunshots/gunshot_strong.ogg'
	turret = TRUE
	arc = 360
	burst = 3
	burst_delay = 0.12 SECONDS
	fire_delay = 2 SECONDS
	ammo_type = /obj/item/ship_ammo/autocannon
	max_ammo = 90
	pd_role = SHIP_PD_CRAFT
	pd_range = 300
	pd_delay = 2 SECONDS
	board_path = /obj/item/circuitboard/ship_gun/defense_turret
	weapon_kind = "defense"

/obj/machinery/ship_gun/heavy/defense_turret/get_ru_names()
	return alist(
		NOMINATIVE = "оборонительная турель",
		GENITIVE = "оборонительной турели",
		DATIVE = "оборонительной турели",
		ACCUSATIVE = "оборонительную турель",
		INSTRUMENTAL = "оборонительной турелью",
		PREPOSITIONAL = "оборонительной турели",
	)

/obj/machinery/ship_gun/heavy/defense_turret/pd_engage(datum/component/ship_weapon/weapon, obj/overmap/entity/vessel, list/point)
	var/obj/overmap/entity/best
	var/best_distance = pd_range ** 2
	for(var/obj/overmap/entity/other as anything in SSovermap.flying_vessels)
		if(other.sector != vessel.sector || !(other.overmap_pod || other.hull_radius <= OVERMAP_SMALL_CRAFT_RADIUS))
			continue
		if(!other.threatens(vessel))
			continue
		var/distance = (other.get_world_x() - point[1]) ** 2 + (other.get_world_y() - point[2]) ** 2
		if(distance < best_distance)
			best = other
			best_distance = distance
	return best && weapon.fire_at(vessel, best.get_world_x(), best.get_world_y(), FALSE)

// ——— ЭМИ-генератор ———

/obj/machinery/ship_gun/heavy/emp_burst
	name = "ship EMP generator"
	desc = "Выбрасывает электромагнитный импульс вокруг корабля: глушит ракеты, гасит приманки, бьёт по щитам и электронике ближних кораблей."
	icon_state = "emp_burst"
	fire_sound = 'sound/effects/empulse.ogg'
	fire_delay = 30 SECONDS
	turret = TRUE
	arc = 360
	power_per_shot = 25000
	board_path = /obj/item/circuitboard/ship_gun/emp_burst
	weapon_kind = "emp"

/obj/machinery/ship_gun/heavy/emp_burst/get_ru_names()
	return alist(
		NOMINATIVE = "корабельный ЭМИ-генератор",
		GENITIVE = "корабельного ЭМИ-генератора",
		DATIVE = "корабельному ЭМИ-генератору",
		ACCUSATIVE = "корабельный ЭМИ-генератор",
		INSTRUMENTAL = "корабельным ЭМИ-генератором",
		PREPOSITIONAL = "корабельном ЭМИ-генераторе",
	)

/// Импульс не летит: генератор срабатывает сразу, снаряда нет.
/obj/machinery/ship_gun/heavy/emp_burst/make_shot()
	var/obj/overmap/entity/vessel = SSovermap.resolve_vessel(src)
	if(!can_fire() || !vessel?.sector)
		return ..()
	pay_shot()
	pulse(vessel)
	return null

/obj/machinery/ship_gun/heavy/emp_burst/proc/pulse(obj/overmap/entity/vessel)
	playsound(src, fire_sound, 80, TRUE, extrarange = 10)
	var/center_x = vessel.get_world_x()
	var/center_y = vessel.get_world_y()
	var/reach = vessel.hull_radius + OVERMAP_EMP_BURST_RANGE
	var/obj/effect/temp_visual/emp/pulse/prototype = /obj/effect/temp_visual/emp/pulse
	SSovermap.show_sector_effect(vessel.sector, center_x, center_y, initial(prototype.icon), initial(prototype.icon_state), initial(prototype.duration))
	for(var/datum/overmap_projectile/threat as anything in SSovermap.sector_projectiles.Copy())
		if(threat.sector != vessel.sector || QDELETED(threat.payload) || !threat.payload.overmap_interceptable || vessel.friendly_vessel(threat.payload.overmap_firer_vessel))
			continue
		if((threat.world_x - center_x) ** 2 + (threat.world_y - center_y) ** 2 <= reach ** 2)
			qdel(threat)
	for(var/obj/overmap/decoy/decoy as anything in GLOB.overmap_decoys.Copy())
		if(decoy.sector == vessel.sector && (decoy.world_x - center_x) ** 2 + (decoy.world_y - center_y) ** 2 <= reach ** 2)
			qdel(decoy)
	for(var/obj/overmap/entity/other as anything in SSovermap.flying_vessels)
		if(other.sector != vessel.sector || vessel.friendly_vessel(other) || istype(other, /obj/overmap/entity/virtual_structure))
			continue
		var/distance = sqrt((other.get_world_x() - center_x) ** 2 + (other.get_world_y() - center_y) ** 2)
		if(distance > reach + other.hull_radius)
			continue
		if(other.shield_absorb(OVERMAP_EMP_BURST_SHIELD) < OVERMAP_EMP_BURST_SHIELD)
			other.flash_shield_halo()
		if(length(other.hull_turfs))
			for(var/index in 1 to 3)
				INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(empulse), pick(other.hull_turfs), 1, 2, FALSE, "ship EMP generator")
	log_game("[src] fired an EMP burst from [vessel.get_overmap_display_name()] at [AREACOORD(src)].")

// ——— Голографические приманки ———

/obj/machinery/ship_gun/heavy/decoy
	name = "ship decoy launcher"
	desc = "Выстреливает капсулу-голопроектор. В точке выброса она изображает корабль: чужие сенсоры видят контакт, торпеды и ракеты уходят на него."
	icon_state = "decoy"
	projectile_type = /obj/projectile/ship_decoy_pod
	fire_sound = 'sound/weapons/grenadelaunch.ogg'
	fire_delay = 4 SECONDS
	arc = 180
	ammo_type = /obj/item/ship_ammo/decoy
	max_ammo = 4
	board_path = /obj/item/circuitboard/ship_gun/decoy
	weapon_kind = "decoy"

/obj/machinery/ship_gun/heavy/decoy/get_ru_names()
	return alist(
		NOMINATIVE = "пусковая установка приманок",
		GENITIVE = "пусковой установки приманок",
		DATIVE = "пусковой установке приманок",
		ACCUSATIVE = "пусковую установку приманок",
		INSTRUMENTAL = "пусковой установкой приманок",
		PREPOSITIONAL = "пусковой установке приманок",
	)

/obj/projectile/ship_decoy_pod
	name = "decoy pod"
	icon = 'icons/obj/weapons/ammo.dmi'
	icon_state = "84mm-he"
	color = "#7affff"
	damage = 0
	nodamage = TRUE
	overmap_velocity = 90
	overmap_range = OVERMAP_DECOY_MAX_RANGE

/obj/projectile/ship_decoy_pod/ship_aimed(distance)
	overmap_range = clamp(distance, 60, OVERMAP_DECOY_MAX_RANGE)

/obj/projectile/ship_decoy_pod/overmap_expire(datum/overmap_sector/sector, x, y)
	deploy_overmap_decoy(sector, x, y, overmap_firer_vessel)

/proc/deploy_overmap_decoy(datum/overmap_sector/sector, x, y, obj/overmap/entity/owner)
	var/turf/spot = sector?.turf_at_world(x, y)
	if(!spot)
		return null
	var/obj/overmap/decoy/decoy = new(spot)
	sector.add_object(decoy, spot)
	decoy.place(x, y, owner)
	return decoy

/// Голографическая приманка: для чужих сенсоров — корабль, для ракет — цель.
/obj/overmap/decoy
	name = "holographic decoy"
	desc = "Голопроектор с имитатором сигнатур корабля."
	icon_state = "ship"
	overmap_kind = OVERMAP_KIND_SHUTTLE
	map_color = "#9fe8ff"
	sensor_ir = 45
	sensor_em = 35
	sensor_mass = 40
	scan_mass = 200
	var/world_x = 0
	var/world_y = 0
	/// Сила обмана: ракета ведётся на приманку, если её порог ниже.
	var/strength = 50
	var/owner_uid

/obj/overmap/decoy/get_ru_names()
	return alist(
		NOMINATIVE = "голографическая приманка",
		GENITIVE = "голографической приманки",
		DATIVE = "голографической приманке",
		ACCUSATIVE = "голографическую приманку",
		INSTRUMENTAL = "голографической приманкой",
		PREPOSITIONAL = "голографической приманке",
	)

/obj/overmap/decoy/Initialize(mapload)
	. = ..()
	GLOB.overmap_decoys += src
	addtimer(CALLBACK(src, PROC_REF(fade)), OVERMAP_DECOY_LIFETIME)

/obj/overmap/decoy/Destroy()
	GLOB.overmap_decoys -= src
	sector?.remove_object(src)
	return ..()

/obj/overmap/decoy/proc/place(x, y, obj/overmap/entity/owner)
	world_x = x
	world_y = y
	owner_uid = owner?.UID()
	var/span = OVERMAP_TILE_SPAN * (sector?.tile_travel || 1)
	position = list(x / span - loc.x, y / span - loc.y)
	// Свой корабль знает, где его приманки.
	owner?.sensor_pack?.db_record(src, "manual", FALSE)

/obj/overmap/decoy/proc/fade()
	if(QDELETED(src))
		return
	qdel(src)

#undef GRAVITY_IMPULSE
#undef GRAVITY_THROW_RANGE
