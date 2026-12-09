// Энергетические орудия: питаются от сети корабля, боезапаса не требуют.

#define PLASMA_BURN_DEPTH 3
#define PLASMA_ACID_POWER 220
#define PLASMA_ACID_VOLUME 30
#define ION_FRAGMENTS 3
#define ION_FRAGMENT_SPREAD 30
/// Доза от прямого попадания нейтронного луча и от каждой пройденной им преграды.
#define NEUTRON_HIT_DOSE 12
#define NEUTRON_PATH_DOSE 2

/obj/machinery/ship_gun/energy
	icon = 'icons/obj/machines/ship_guns.dmi'
	fire_echo = null
	fire_sound = 'sound/weapons/laser3.ogg'
	board_path = null

// ——— Плазменное орудие ———

/obj/machinery/ship_gun/energy/plasma
	name = "ship plasma cannon"
	desc = "Выбрасывает сгусток раскалённой плазмы. В месте попадания плазма прожигает обшивку на несколько клеток вглубь."
	icon_state = "plasma"
	projectile_type = /obj/projectile/ship_plasma
	fire_sound = 'sound/weapons/marauder.ogg'
	fire_delay = 4 SECONDS
	turret = TRUE
	arc = 120
	power_per_shot = 8000
	board_path = /obj/item/circuitboard/ship_gun/plasma
	weapon_kind = "plasma"

/obj/machinery/ship_gun/energy/plasma/get_ru_names()
	return alist(
		NOMINATIVE = "корабельное плазменное орудие",
		GENITIVE = "корабельного плазменного орудия",
		DATIVE = "корабельному плазменному орудию",
		ACCUSATIVE = "корабельное плазменное орудие",
		INSTRUMENTAL = "корабельным плазменным орудием",
		PREPOSITIONAL = "корабельном плазменном орудии",
	)

/obj/projectile/ship_plasma
	name = "plasma bolt"
	icon = 'icons/obj/weapons/guns/projectiles.dmi'
	icon_state = "plasma_heavy"
	damage = 40
	damage_type = BURN
	armour_penetration = 30
	overmap_velocity = 70
	overmap_radar_visible = TRUE
	overmap_impact_sound = 'sound/weapons/sear.ogg'
	ship_shield_factor = 1.2

/obj/projectile/ship_plasma/on_hit(atom/target, blocked = 0, hit_zone)
	. = ..()
	var/turf/spot = get_turf(target)
	if(!spot)
		return
	// Прожиг идёт по линии полёта: плазма растекается по обшивке и проедает её.
	for(var/depth in 0 to PLASMA_BURN_DEPTH - 1)
		var/turf/burn = locate(spot.x + round(sin(Angle) * depth), spot.y + round(cos(Angle) * depth), spot.z)
		if(!burn || isspaceturf(burn) || (locate(/obj/effect/acid/alien/ship_plasma) in burn))
			continue
		new /obj/effect/acid/alien/ship_plasma(burn, PLASMA_ACID_POWER, PLASMA_ACID_VOLUME)

/// Кислота ксеноморфов, только раскалённая: плавит быстрее, светится и поджигает газ вокруг.
/obj/effect/acid/alien/ship_plasma
	name = "molten plasma"
	desc = "Раскалённая плазма въедается в металл."
	color = "#ff8a3c"
	light_range = 2
	light_power = 1.5
	light_color = "#ff8a3c"
	target_strength = 12

/obj/effect/acid/alien/ship_plasma/get_ru_names()
	return alist(
		NOMINATIVE = "расплавленная плазма",
		GENITIVE = "расплавленной плазмы",
		DATIVE = "расплавленной плазме",
		ACCUSATIVE = "расплавленную плазму",
		INSTRUMENTAL = "расплавленной плазмой",
		PREPOSITIONAL = "расплавленной плазме",
	)

/obj/effect/acid/alien/ship_plasma/process()
	. = ..()
	if(. && target && prob(25))
		target.hotspot_expose(1000, 100)

// ——— Ионный излучатель ———

/obj/machinery/ship_gun/energy/ion
	name = "ship ion emitter"
	desc = "Ионный заряд прошибает обшивку и внутри корабля разлетается на три осколка, выжигающих электронику."
	icon_state = "ion"
	projectile_type = /obj/projectile/ship_ion
	fire_sound = 'sound/weapons/ionrifle.ogg'
	fire_delay = 5 SECONDS
	arc = 60
	power_per_shot = 7000
	board_path = /obj/item/circuitboard/ship_gun/ion
	weapon_kind = "ion"

/obj/machinery/ship_gun/energy/ion/get_ru_names()
	return alist(
		NOMINATIVE = "корабельный ионный излучатель",
		GENITIVE = "корабельного ионного излучателя",
		DATIVE = "корабельному ионному излучателю",
		ACCUSATIVE = "корабельный ионный излучатель",
		INSTRUMENTAL = "корабельным ионным излучателем",
		PREPOSITIONAL = "корабельном ионном излучателе",
	)

/obj/projectile/ship_ion
	name = "ion charge"
	icon = 'icons/obj/weapons/guns/projectiles.dmi'
	icon_state = "ion"
	damage = 25
	damage_type = BURN
	overmap_velocity = 100
	overmap_radar_visible = TRUE
	overmap_impact_sound = 'sound/weapons/ionrifle.ogg'
	ship_shield_factor = 0.7
	var/fragmented = FALSE

/obj/projectile/ship_ion/on_hit(atom/target, blocked = 0, hit_zone)
	. = ..()
	if(fragmented)
		return
	fragmented = TRUE
	var/turf/spot = get_turf(target)
	if(!spot)
		return
	// Обшивку пробивает насквозь, осколки разлетаются уже внутри.
	if(iswallturf(spot) && !(spot.resistance_flags & INDESTRUCTIBLE))
		spot.ex_act(EXPLODE_HEAVY)
	var/turf/inside = locate(spot.x + round(sin(Angle)), spot.y + round(cos(Angle)), spot.z) || spot
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(empulse), spot, 0, 1, FALSE, "ship ion emitter")
	for(var/index in 1 to ION_FRAGMENTS)
		var/obj/projectile/ion/ship_fragment/fragment = new(inside)
		fragment.firer = firer
		fragment.firer_source_atom = src
		fragment.fire(Angle + (index - 2) * ION_FRAGMENT_SPREAD + rand(-6, 6))
	qdel(src)

/obj/projectile/ion/ship_fragment
	name = "ion fragment"
	damage = 12
	range = 7

// ——— Фотонная пушка ———

/obj/machinery/ship_gun/energy/photon
	name = "ship photon cannon"
	desc = "Сгусток света проходит сквозь переборки, обжигая и ослепляя всех на пути."
	icon_state = "photon"
	projectile_type = /obj/projectile/beam/ship_photon
	fire_sound = 'sound/weapons/lasercannonfire.ogg'
	fire_delay = 6 SECONDS
	arc = 45
	power_per_shot = 10000
	board_path = /obj/item/circuitboard/ship_gun/photon
	weapon_kind = "photon"

/obj/machinery/ship_gun/energy/photon/get_ru_names()
	return alist(
		NOMINATIVE = "корабельная фотонная пушка",
		GENITIVE = "корабельной фотонной пушки",
		DATIVE = "корабельной фотонной пушке",
		ACCUSATIVE = "корабельную фотонную пушку",
		INSTRUMENTAL = "корабельной фотонной пушкой",
		PREPOSITIONAL = "корабельной фотонной пушке",
	)

/obj/projectile/beam/ship_photon
	name = "photon burst"
	icon_state = "u_laser"
	damage = 35
	damage_type = BURN
	forcedodge = 5
	overmap_velocity = 150
	overmap_radar_visible = TRUE
	overmap_deflectable = FALSE
	overmap_impact_sound = 'sound/weapons/sear.ogg'
	light_range = 3
	light_color = "#fff6c8"

/obj/projectile/beam/ship_photon/on_hit(atom/target, blocked = 0, hit_zone)
	. = ..()
	if(!isliving(target))
		return
	var/mob/living/victim = target
	victim.flash_eyes(2, TRUE)
	victim.adjust_fire_stacks(2)
	victim.IgniteMob()

// ——— Импульсный излучатель ———

/obj/machinery/ship_gun/energy/pulse
	name = "ship pulse emitter"
	desc = "Импульс разносит переборки вокруг места попадания. Бьёт только вблизи: заряд быстро рассеивается."
	icon_state = "pulse"
	projectile_type = /obj/projectile/beam/pulse/ship
	fire_sound = 'sound/weapons/pulse.ogg'
	fire_delay = 5 SECONDS
	arc = 60
	power_per_shot = 12000
	board_path = /obj/item/circuitboard/ship_gun/pulse
	weapon_kind = "pulse"

/obj/machinery/ship_gun/energy/pulse/get_ru_names()
	return alist(
		NOMINATIVE = "корабельный импульсный излучатель",
		GENITIVE = "корабельного импульсного излучателя",
		DATIVE = "корабельному импульсному излучателю",
		ACCUSATIVE = "корабельный импульсный излучатель",
		INSTRUMENTAL = "корабельным импульсным излучателем",
		PREPOSITIONAL = "корабельном импульсном излучателе",
	)

/obj/projectile/beam/pulse/ship
	name = "ship pulse"
	icon_state = "pulse1_bl"
	damage = 50
	overmap_velocity = 150
	overmap_range = 360
	overmap_radar_visible = TRUE
	overmap_deflectable = FALSE

/obj/projectile/beam/pulse/ship/on_hit(atom/target, blocked = 0, hit_zone)
	. = ..()
	var/turf/spot = get_turf(target)
	if(!spot)
		return
	for(var/turf/simulated/wall/wall in orange(1, spot))
		wall.ex_act(EXPLODE_LIGHT)

// ——— Квантовая пушка ———

/obj/machinery/ship_gun/energy/quantum
	name = "ship quantum cannon"
	desc = "Снаряд туннелирует сквозь щит и проявляется уже за ним, но точка проявления плавает."
	icon_state = "quantum"
	projectile_type = /obj/projectile/ship_quantum
	fire_sound = 'sound/weapons/emitter2.ogg'
	fire_delay = 9 SECONDS
	arc = 30
	power_per_shot = 15000
	board_path = /obj/item/circuitboard/ship_gun/quantum
	weapon_kind = "quantum"

/obj/machinery/ship_gun/energy/quantum/get_ru_names()
	return alist(
		NOMINATIVE = "корабельная квантовая пушка",
		GENITIVE = "корабельной квантовой пушки",
		DATIVE = "корабельной квантовой пушке",
		ACCUSATIVE = "корабельную квантовую пушку",
		INSTRUMENTAL = "корабельной квантовой пушкой",
		PREPOSITIONAL = "корабельной квантовой пушке",
	)

/obj/projectile/ship_quantum
	name = "quantum packet"
	icon = 'icons/obj/weapons/guns/projectiles.dmi'
	icon_state = "bluespace"
	damage = 60
	damage_type = BURN
	overmap_velocity = 140
	overmap_radar_visible = TRUE
	overmap_deflectable = FALSE
	overmap_spread = 3
	ship_shield_bypass = TRUE
	overmap_impact_sound = 'sound/effects/phasein.ogg'

/obj/projectile/ship_quantum/on_hit(atom/target, blocked = 0, hit_zone)
	. = ..()
	var/turf/spot = get_turf(target)
	if(!spot)
		return
	var/turf/blast = locate(spot.x + rand(-2, 2), spot.y + rand(-2, 2), spot.z) || spot
	explosion(blast, devastation_range = 0, heavy_impact_range = 1, light_impact_range = 2, flash_range = 2, adminlog = TRUE, cause = "ship quantum cannon")

// ——— Электромагнитная пушка ———

/obj/machinery/ship_gun/energy/emcannon
	name = "ship electromagnetic cannon"
	desc = "Электромагнитный заряд втрое сильнее бьёт по щитам и выжигает электронику в месте попадания."
	icon_state = "emcannon"
	projectile_type = /obj/projectile/ship_em
	fire_sound = 'sound/weapons/zapbang.ogg'
	fire_delay = 4 SECONDS
	arc = 60
	power_per_shot = 6000
	board_path = /obj/item/circuitboard/ship_gun/emcannon
	weapon_kind = "emcannon"

/obj/machinery/ship_gun/energy/emcannon/get_ru_names()
	return alist(
		NOMINATIVE = "корабельная электромагнитная пушка",
		GENITIVE = "корабельной электромагнитной пушки",
		DATIVE = "корабельной электромагнитной пушке",
		ACCUSATIVE = "корабельную электромагнитную пушку",
		INSTRUMENTAL = "корабельной электромагнитной пушкой",
		PREPOSITIONAL = "корабельной электромагнитной пушке",
	)

/obj/projectile/ship_em
	name = "electromagnetic charge"
	icon = 'icons/obj/weapons/guns/projectiles.dmi'
	icon_state = "pulse0_bl"
	color = "#9fe0ff"
	damage = 30
	damage_type = BURN
	overmap_velocity = 120
	overmap_radar_visible = TRUE
	overmap_impact_sound = 'sound/effects/empulse.ogg'
	ship_shield_factor = 3

/obj/projectile/ship_em/on_hit(atom/target, blocked = 0, hit_zone)
	. = ..()
	var/turf/spot = get_turf(target)
	if(spot)
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(empulse), spot, 1, 2, FALSE, "ship electromagnetic cannon")

// ——— Нейтронный излучатель ———

/obj/machinery/ship_gun/energy/neutron
	name = "ship neutron emitter"
	desc = "Поток нейтронов проходит корабль насквозь, не задевая конструкцию, но облучая всех на пути."
	icon_state = "neutron"
	projectile_type = /obj/projectile/beam/ship_neutron
	fire_sound = 'sound/weapons/emitter.ogg'
	fire_delay = 12 SECONDS
	arc = 30
	power_per_shot = 20000
	board_path = /obj/item/circuitboard/ship_gun/neutron
	weapon_kind = "neutron"

/obj/machinery/ship_gun/energy/neutron/get_ru_names()
	return alist(
		NOMINATIVE = "корабельный нейтронный излучатель",
		GENITIVE = "корабельного нейтронного излучателя",
		DATIVE = "корабельному нейтронному излучателю",
		ACCUSATIVE = "корабельный нейтронный излучатель",
		INSTRUMENTAL = "корабельным нейтронным излучателем",
		PREPOSITIONAL = "корабельном нейтронном излучателе",
	)

/obj/projectile/beam/ship_neutron
	name = "neutron stream"
	icon_state = "xray"
	damage = 10
	damage_type = TOX
	forcedodge = -1
	overmap_velocity = 160
	overmap_radar_visible = TRUE
	overmap_deflectable = FALSE
	ship_shield_factor = 0.1

/obj/projectile/beam/ship_neutron/on_hit(atom/target, blocked = 0, hit_zone)
	. = ..()
	radiation_pulse(get_turf(target), isliving(target) ? NEUTRON_HIT_DOSE : NEUTRON_PATH_DOSE)

// ——— Энергетическая турель ПРО ———

/obj/machinery/ship_gun/energy/pd_turret
	name = "ship energy point defense"
	desc = "Скорострельная лазерная турель. В автоматическом режиме сбивает ракеты и торпеды на подлёте, тратя энергию."
	icon_state = "pd_energy"
	projectile_type = /obj/projectile/beam/ship_laser/light
	turret = TRUE
	arc = 360
	burst = 2
	burst_delay = 0.15 SECONDS
	fire_delay = 1.5 SECONDS
	power_per_shot = 1500
	pd_role = SHIP_PD_ENERGY
	pd_range = 90
	pd_chance = 70
	pd_delay = 0.6 SECONDS
	board_path = /obj/item/circuitboard/ship_gun/pd_turret
	weapon_kind = "pd"

/obj/machinery/ship_gun/energy/pd_turret/get_ru_names()
	return alist(
		NOMINATIVE = "энергетическая турель ПРО",
		GENITIVE = "энергетической турели ПРО",
		DATIVE = "энергетической турели ПРО",
		ACCUSATIVE = "энергетическую турель ПРО",
		INSTRUMENTAL = "энергетической турелью ПРО",
		PREPOSITIONAL = "энергетической турели ПРО",
	)

/obj/projectile/beam/ship_laser/light
	name = "light ship laser"
	damage = 15

#undef PLASMA_BURN_DEPTH
#undef PLASMA_ACID_POWER
#undef PLASMA_ACID_VOLUME
#undef ION_FRAGMENTS
#undef ION_FRAGMENT_SPREAD
#undef NEUTRON_HIT_DOSE
#undef NEUTRON_PATH_DOSE
