// Каркас корабельного вооружения: поведение снаряда задаётся его полями и хуками,
// а не ветками istype в общем коде полёта.

GLOBAL_LIST_EMPTY(ship_deflectors)
GLOBAL_LIST_EMPTY(ship_drone_bays)
GLOBAL_LIST_EMPTY(overmap_decoys)

/obj/projectile
	/// Наведение: поворот на оверкарте, градусов в секунду. 0 — неуправляемый снаряд.
	var/overmap_turn_rate = 0
	/// UID цели наведения: корабль, приманка или чужой снаряд.
	var/overmap_homing_uid
	/// Дальность полёта по оверкарте в мировых единицах. 0 — до края системы.
	var/overmap_range = 0
	/// Снаряд можно сбить средствами ПРО (ракеты, торпеды).
	var/overmap_interceptable = FALSE
	/// Шанс уклониться от ПРО, в процентах.
	var/overmap_pd_evasion = 0
	/// Порог стойкости к приманкам: приманка сильнее порога уводит снаряд на себя.
	var/overmap_decoy_resist = 0
	/// Потеряв цель, снаряд сам ищет новую среди угрожающих стрелку кораблей.
	var/overmap_retarget = FALSE
	/// Гравитационные отражатели и дроны могут работать по снаряду (не по лучам).
	var/overmap_deflectable = TRUE
	/// Импульс, передаваемый кораблю при попадании, мировых единиц в секунду. Отрицательный — притягивает.
	var/ship_impulse = 0
	/// Снаряд проходит щит-пузырь, не тратя его заряд.
	var/ship_shield_bypass = FALSE
	/// Случайный разброс при выстреле, градусы.
	var/overmap_spread = 0
	/// Снаряд уже проверен дронами-перехватчиками этого корабля.
	var/list/overmap_screened_by

/// Снаряд выпущен по точке на расстоянии distance мировых единиц.
/obj/projectile/proc/ship_aimed(distance)
	return

/// Снаряд исчерпал дальность на оверкарте в точке (x, y).
/obj/projectile/proc/overmap_expire(datum/overmap_sector/sector, x, y)
	return

/// Дальность, наведение, отклонение и дроны. TRUE — снаряд исчез.
/datum/overmap_projectile/proc/pre_advance(elapsed)
	var/seconds = elapsed / (1 SECONDS)
	if(payload.overmap_range)
		travelled += payload.overmap_velocity * seconds
		if(travelled >= payload.overmap_range)
			payload.overmap_expire(sector, world_x, world_y)
			qdel(src)
			return TRUE
	if(payload.overmap_turn_rate && steer(seconds))
		return TRUE
	if(!payload.overmap_deflectable)
		return FALSE
	if(length(GLOB.ship_deflectors))
		deflect(seconds)
	if(length(GLOB.ship_drone_bays) && drone_screen())
		return TRUE
	return FALSE

/datum/overmap_projectile/proc/homing_point()
	var/datum/target = locateUID(payload.overmap_homing_uid)
	if(QDELETED(target))
		return null
	if(istype(target, /datum/overmap_projectile))
		var/datum/overmap_projectile/threat = target
		return threat.sector == sector ? list(threat.world_x, threat.world_y, threat) : null
	if(istype(target, /obj/overmap/decoy))
		var/obj/overmap/decoy/decoy = target
		return decoy.sector == sector ? list(decoy.world_x, decoy.world_y, decoy) : null
	if(istype(target, /obj/overmap/entity))
		var/obj/overmap/entity/vessel = target
		if(vessel.sector != sector || !isturf(vessel.loc))
			return null
		return list(vessel.get_world_x(), vessel.get_world_y(), vessel)
	return null

/datum/overmap_projectile/proc/steer(seconds)
	lure_to_decoys()
	var/list/aim = homing_point()
	if(!aim && payload.overmap_retarget)
		reacquire()
		aim = homing_point()
	if(!aim)
		return FALSE
	var/delta_x = aim[1] - world_x
	var/delta_y = aim[2] - world_y
	var/turn = payload.overmap_turn_rate * seconds
	angle = SIMPLIFY_DEGREES(angle + clamp(closer_angle_difference(angle, delta_to_angle(delta_x, delta_y)), -turn, turn))
	var/atom/target = aim[3]
	if(istype(target, /obj/overmap/entity))
		return FALSE
	// Перехватчик и приманка подрываются неконтактным взрывателем. За тик снаряд пролетает больше
	// радиуса взрывателя, поэтому смотрим на ближайшую точку отрезка, а не только на его начало.
	var/along = clamp(delta_x * sin(angle) + delta_y * cos(angle), 0, payload.overmap_velocity * seconds)
	if((delta_x - sin(angle) * along) ** 2 + (delta_y - cos(angle) * along) ** 2 <= OVERMAP_PROXIMITY_FUSE ** 2)
		SSovermap.show_sector_explosion(sector, aim[1], aim[2])
		qdel(target)
		qdel(src)
		return TRUE
	return FALSE

/// Голографическая приманка сильнее порога снаряда уводит его на себя.
/datum/overmap_projectile/proc/lure_to_decoys()
	for(var/obj/overmap/decoy/decoy as anything in GLOB.overmap_decoys)
		if(decoy.sector != sector || decoy.strength <= payload.overmap_decoy_resist)
			continue
		if(payload.overmap_firer_vessel?.friendly_vessel(locateUID(decoy.owner_uid)))
			continue
		if(payload.overmap_homing_uid == decoy.UID())
			return
		if((decoy.world_x - world_x) ** 2 + (decoy.world_y - world_y) ** 2 > OVERMAP_DECOY_LURE_RANGE ** 2)
			continue
		payload.overmap_homing_uid = decoy.UID()
		return

/// Умная ракета: ближайший корабль, угрожающий стрелку.
/datum/overmap_projectile/proc/reacquire()
	var/obj/overmap/entity/firer = payload.overmap_firer_vessel
	payload.overmap_homing_uid = null
	if(QDELETED(firer))
		return
	var/best_distance = OVERMAP_SMART_SEEK_RANGE ** 2
	for(var/obj/overmap/entity/other as anything in SSovermap.flying_vessels)
		if(other.sector != sector || firer.friendly_vessel(other) || !other.threatens(firer))
			continue
		var/distance = (other.get_world_x() - world_x) ** 2 + (other.get_world_y() - world_y) ** 2
		if(distance < best_distance)
			best_distance = distance
			payload.overmap_homing_uid = other.UID()

/// Гравитационный отражатель гнёт курс снаряда прочь от защищаемого корабля.
/datum/overmap_projectile/proc/deflect(seconds)
	for(var/obj/machinery/ship_module/grav_deflector/field as anything in GLOB.ship_deflectors)
		var/obj/overmap/entity/vessel = field.guarded()
		if(!vessel || vessel.sector != sector || vessel.friendly_vessel(payload.overmap_firer_vessel))
			continue
		var/delta_x = world_x - vessel.get_world_x()
		var/delta_y = world_y - vessel.get_world_y()
		var/reach = vessel.hull_radius + OVERMAP_DEFLECT_RANGE
		var/distance = sqrt(delta_x ** 2 + delta_y ** 2)
		if(!distance || distance > reach)
			continue
		var/bend = OVERMAP_DEFLECT_RATE * seconds * (1 - distance / reach)
		angle = SIMPLIFY_DEGREES(angle + clamp(closer_angle_difference(angle, delta_to_angle(delta_x, delta_y)), -bend, bend))

/// Рой дронов-перехватчиков встречает снаряд один раз на подлёте к кораблю.
/datum/overmap_projectile/proc/drone_screen()
	for(var/obj/machinery/ship_module/drone_bay/bay as anything in GLOB.ship_drone_bays)
		var/obj/overmap/entity/vessel = bay.guarded()
		if(!vessel || !bay.drones || vessel.sector != sector || vessel.friendly_vessel(payload.overmap_firer_vessel))
			continue
		if(vessel.UID() in payload.overmap_screened_by)
			continue
		var/reach = vessel.hull_radius + OVERMAP_DRONE_RANGE
		if((world_x - vessel.get_world_x()) ** 2 + (world_y - vessel.get_world_y()) ** 2 > reach ** 2)
			continue
		LAZYADD(payload.overmap_screened_by, vessel.UID())
		bay.drones--
		bay.update_icon(UPDATE_ICON_STATE)
		SSovermap.show_sector_explosion(sector, world_x, world_y)
		if(prob(OVERMAP_DRONE_KILL_CHANCE - payload.overmap_pd_evasion))
			qdel(src)
			return TRUE
	return FALSE

/// Угроза ПРО: сбиваемый вражеский снаряд в радиусе range от точки.
/proc/overmap_pd_threat(obj/overmap/entity/vessel, x, y, range, skip_chased = FALSE)
	var/best_distance = range ** 2
	for(var/datum/overmap_projectile/threat as anything in SSovermap.sector_projectiles)
		if(threat.sector != vessel.sector || QDELETED(threat.payload) || !threat.payload.overmap_interceptable)
			continue
		if(vessel.friendly_vessel(threat.payload.overmap_firer_vessel))
			continue
		if(skip_chased && threat.chased_until > world.time)
			continue
		var/distance = (threat.world_x - x) ** 2 + (threat.world_y - y) ** 2
		if(distance <= best_distance)
			best_distance = distance
			. = threat

/// Корабль держит victim на прицеле: захват сенсорами или пиратский рейд.
/obj/overmap/entity/proc/threatens(obj/overmap/entity/victim)
	if(!victim || friendly_vessel(victim))
		return FALSE
	if(sensor_pack?.locked_uid == victim.UID())
		return TRUE
	var/datum/component/pirate_ship_ai/raider = GetComponent(/datum/component/pirate_ship_ai)
	return raider?.target_uid == victim.UID()

/// Цель самонаведения для залпа: захват наводчика или сенсоров.
/obj/overmap/entity/proc/weapon_lock_uid()
	var/obj/overmap/entity/target = locateUID(fire_lock_uid)
	if(istype(target) && !QDELETED(target) && target.sector == sector && isturf(target.loc))
		return fire_lock_uid
	fire_lock_uid = null
	return sensor_pack?.locked_uid

/// Толчок от попадания: лёгкий корабль сносит сильнее тяжёлого.
/obj/overmap/entity/proc/take_impulse(angle, strength)
	var/obj/overmap/entity/body = docked_ship || src
	if(!body.flight || !islist(body.speed))
		return
	var/mass = max(1, body.hull_radius / OVERMAP_IMPULSE_MASS_RADIUS)
	var/delta = strength / mass / OVERMAP_TILE_SPAN / (1 SECONDS)
	body.speed[1] += sin(angle) * delta
	body.speed[2] += cos(angle) * delta

/// Направленные силовые щиты берут удар на себя, если он пришёл в их сектор.
/obj/overmap/entity/proc/force_shield_absorb(amount, world_angle)
	. = amount
	if(isnull(world_angle))
		return
	// Откуда пришёл снаряд, в осях корпуса: 0 — нос.
	var/incoming = SIMPLIFY_DEGREES(world_angle + 180 - get_facing())
	for(var/obj/machinery/ship_module/force_shield/barrier as anything in ship_modules(/obj/machinery/ship_module/force_shield))
		if(. <= 0)
			return 0
		if(!barrier.online() || abs(closer_angle_difference(barrier.facing, incoming)) > barrier.arc / 2)
			continue
		. -= barrier.absorb(.)

/// Множитель ёмкости и восстановления щита от генераторов защитного поля.
/obj/overmap/entity/proc/field_boost()
	. = 1
	for(var/obj/machinery/ship_module/field_booster/booster as anything in ship_modules(/obj/machinery/ship_module/field_booster))
		if(booster.online())
			. += OVERMAP_FIELD_BOOST
	return min(., OVERMAP_FIELD_BOOST_MAX)

/// Короткая вспышка на оверкарте (без корабля под ней).
/datum/controller/subsystem/overmap/proc/show_sector_effect(datum/overmap_sector/sector, x, y, effect_icon, effect_state, duration, offset = 0)
	var/obj/projectile/visual = new(null)
	visual.icon = effect_icon
	visual.icon_state = effect_state
	visual.pixel_w = -offset
	visual.pixel_z = -offset
	visual.overmap_effect_until = world.time + duration
	launch_sector_projectile(visual, sector, x, y, 0)
