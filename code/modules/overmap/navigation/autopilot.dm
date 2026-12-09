/datum/component/overmap_flight/proc/navigation_speed_limited()
	return autopilot && !isnull(navigation_world_x)

/datum/component/overmap_flight/proc/clear_navigation()
	navigation?.reset()
	navigation_world_x = null
	navigation_world_y = null
	navigation_facing = null
	navigation_host = null
	navigation_arrival_range = OVERMAP_AUTOPILOT_ARRIVE_RANGE
	navigation_ignore_collisions = FALSE
	navigation_known_obstacles_only = TRUE
	navigation_pass_through = FALSE
	navigation_next_point = null
	navigation_rails = FALSE
	rail_speed = 0

/datum/component/overmap_flight/proc/navigate_world(world_x, world_y, heading, obj/overmap/entity/host, arrival_range = OVERMAP_AUTOPILOT_ARRIVE_RANGE, ignore_collisions = FALSE, known_obstacles_only = TRUE, pass_through = FALSE, list/next_point, rails = FALSE)
	if(!autopilot)
		release_pilot()
		held_brake = FALSE
		engines_state = TRUE
		autopilot = TRUE
	route.Cut()
	route_started = FALSE
	navigation_world_x = world_x
	navigation_world_y = world_y
	navigation_facing = heading
	navigation_host = host
	navigation_arrival_range = arrival_range
	navigation_ignore_collisions = ignore_collisions
	navigation_known_obstacles_only = known_obstacles_only
	navigation_pass_through = pass_through
	navigation_next_point = next_point
	navigation_rails = rails
	var/obj/overmap/entity/vessel = parent
	if(vessel.sector)
		var/span = OVERMAP_TILE_SPAN * vessel.sector.tile_travel
		autopilot_x = world_x / span - vessel.sector.origin_x + 1
		autopilot_y = world_y / span - vessel.sector.origin_y + 1

/datum/component/overmap_flight/proc/process_navigation(elapsed)
	var/obj/overmap/entity/vessel = parent
	if(held_brake || !can_steer() || !vessel.sector)
		return
	var/goal_x = navigation_world_x
	var/goal_y = navigation_world_y
	// Скорость цели: автопилот подстраивается под неё, а не тормозит до нуля.
	var/carry_x = 0
	var/carry_y = 0
	if(isnull(goal_x) || isnull(goal_y))
		var/list/moving_goal = target_goal()
		if(moving_goal)
			goal_x = moving_goal[1]
			goal_y = moving_goal[2]
			carry_x = moving_goal[3]
			carry_y = moving_goal[4]
		else if(autopilot_mode == OVERMAP_AUTOPILOT_HOLD && hold_point)
			goal_x = hold_point[1]
			goal_y = hold_point[2]
		else
			if(isnull(autopilot_x) || isnull(autopilot_y))
				brake(elapsed)
				return
			var/span = OVERMAP_TILE_SPAN * vessel.sector.tile_travel
			goal_x = (vessel.sector.origin_x + autopilot_x - 1) * span
			goal_y = (vessel.sector.origin_y + autopilot_y - 1) * span
	if(!navigation)
		navigation = new(src)
	var/list/waypoint = navigation.waypoint(goal_x, goal_y, navigation_host)
	if(!waypoint && navigation.planning && !navigation.blocked)
		waypoint = list(goal_x, goal_y)
	if(!waypoint)
		autopilot_status = "Проход перекрыт: ожидание"
		brake(elapsed)
		return
	var/dx = waypoint[1] - vessel.get_world_x()
	var/dy = waypoint[2] - vessel.get_world_y()
	var/distance = sqrt(dx ** 2 + dy ** 2)
	var/final_leg = abs(waypoint[1] - goal_x) + abs(waypoint[2] - goal_y) < 0.1
	var/arrival_range = navigation_arrival_range
	var/passed = navigation_next_point && distance <= arrival_range * OVERMAP_AUTOPILOT_PASS_SLACK && dx * (goal_x - navigation_next_point[1]) + dy * (goal_y - navigation_next_point[2]) >= 0
	if(final_leg && navigation_pass_through && (distance <= arrival_range || passed))
		finish_navigation()
		return
	var/relative_speed = sqrt((vessel.speed[1] * OVERMAP_TILE_SPAN - carry_x) ** 2 + (vessel.speed[2] * OVERMAP_TILE_SPAN - carry_y) ** 2)
	if(final_leg && distance <= arrival_range && relative_speed <= OVERMAP_AUTOPILOT_ARRIVE_SPEED)
		if(autopilot_endless())
			match_navigation_velocity(carry_x, carry_y, elapsed)
			autopilot_status = autopilot_mode == OVERMAP_AUTOPILOT_HOLD ? "Удерживает позицию" : "Сопровождает цель"
			return
		if(carry_x || carry_y)
			// Цель ещё движется: держимся рядом, пока она не остановится.
			match_navigation_velocity(carry_x, carry_y, elapsed)
			autopilot_status = "Сопровождает цель"
			return
		if(!isnull(navigation_facing) && abs(closer_angle_difference(facing, navigation_facing)) > 2)
			brake(elapsed)
			return navigation_facing
		finish_navigation()
		return
	var/accel = engine_thrust / inertial_mass() / burn_delay * OVERMAP_TILE_SPAN * OVERMAP_AUTOPILOT_ACCEL_MARGIN
	var/safe_speed = sqrt(2 * accel * (max(distance - 0.5, 0) + navigation_carry(final_leg, goal_x, goal_y)))
	var/wanted_speed = min(get_effective_cruise() * OVERMAP_TILE_SPAN, safe_speed)
	var/lateral = distance ? abs(vessel.speed[1] * dy - vessel.speed[2] * dx) / distance * OVERMAP_TILE_SPAN : 0
	if(lateral && final_leg && !navigation_pass_through)
		wanted_speed = min(wanted_speed, accel * distance / lateral)
	var/hold_orientation = !isnull(navigation_facing) && distance <= max(64, vessel.hull_radius * 4)
	var/list/host_region = navigation_host?.physical_space?.region
	if(!isnull(navigation_facing) && host_region)
		var/gap_x = max(host_region[1] - vessel.get_world_x(), vessel.get_world_x() - host_region[3], 0)
		var/gap_y = max(host_region[2] - vessel.get_world_y(), vessel.get_world_y() - host_region[4], 0)
		hold_orientation ||= max(gap_x, gap_y) <= max(64, vessel.hull_radius * 4)
	if(!isnull(navigation_facing))
		var/heading_error = abs(closer_angle_difference(facing, hold_orientation ? navigation_facing : delta_to_angle(dx, dy) - current_bow()))
		wanted_speed *= max(0, cos(heading_error)) ** 2
	var/aim = match_navigation_velocity((distance ? dx / distance * wanted_speed : 0) + carry_x, (distance ? dy / distance * wanted_speed : 0) + carry_y, elapsed)
	if(navigation.force_passage)
		autopilot_status = "Аварийный проход без коллизии"
	else if(length(navigation.path) > 1)
		autopilot_status = "Обходит препятствие"
	else if(autopilot_mode == OVERMAP_AUTOPILOT_ORBIT)
		autopilot_status = "На орбите"
	else if(autopilot_mode == OVERMAP_AUTOPILOT_HOLD)
		autopilot_status = "Возвращается в точку удержания"
	else if(carry_x || carry_y)
		autopilot_status = "Перехват с упреждением"
	else
		autopilot_status = length(route) ? "Идёт по маршруту ([length(route) + 1] точ.)" : "Идёт к цели"
	if(hold_orientation)
		return navigation_facing
	if(!isnull(navigation_facing) && distance > max(arrival_range * 2, 3))
		return delta_to_angle(dx, dy) - current_bow()
	return final_leg && !isnull(navigation_facing) ? navigation_facing : aim

/datum/component/overmap_flight/proc/match_navigation_velocity(wanted_x, wanted_y, elapsed)
	var/obj/overmap/entity/vessel = parent
	var/wanted_speed = sqrt(wanted_x ** 2 + wanted_y ** 2)
	var/limit = get_effective_cruise() * OVERMAP_TILE_SPAN
	if(wanted_speed > limit)
		wanted_x *= limit / wanted_speed
		wanted_y *= limit / wanted_speed
	var/error_x = wanted_x - vessel.speed[1] * OVERMAP_TILE_SPAN
	var/error_y = wanted_y - vessel.speed[2] * OVERMAP_TILE_SPAN
	var/error = sqrt(error_x ** 2 + error_y ** 2)
	var/heading
	if(sqrt(wanted_x ** 2 + wanted_y ** 2) > OVERMAP_AUTOPILOT_TURN_ERROR)
		heading = delta_to_angle(wanted_x, wanted_y) - current_bow()
	else if(error > OVERMAP_AUTOPILOT_TURN_ERROR)
		heading = delta_to_angle(error_x, error_y) - current_bow()
	if(error <= OVERMAP_AUTOPILOT_DEADBAND)
		return heading
	var/accel = engine_thrust / inertial_mass() / burn_delay * OVERMAP_TILE_SPAN
	var/effort = accel ? min(1, error / max(accel * elapsed, 0.001)) : 1
	push(error_x / error * effort, error_y / error * effort, elapsed)
	return heading

/datum/component/overmap_flight/proc/navigation_carry(final_leg, goal_x, goal_y)
	var/obj/overmap/entity/vessel = parent
	var/list/here = list(vessel.get_world_x(), vessel.get_world_y())
	if(!final_leg)
		return navigation.corner_carry(here)
	if(!navigation_pass_through)
		return 0
	if(!navigation_next_point)
		return OVERMAP_AUTOPILOT_PASS_CARRY
	return overmap_corner_carry(here, list(goal_x, goal_y), navigation_next_point, sqrt((navigation_next_point[1] - goal_x) ** 2 + (navigation_next_point[2] - goal_y) ** 2))

/datum/component/overmap_flight/proc/finish_navigation()
	var/obj/overmap/entity/vessel = parent
	navigation.reset()
	if(navigation_pass_through && isnull(navigation_world_x) && advance_route())
		return
	if(navigation_pass_through)
		navigation_world_x = null
		navigation_world_y = null
		navigation_next_point = null
		autopilot_x = null
		autopilot_y = null
		notify_arrival()
		return
	// Остаток скорости ниже порога прибытия гасится, а не обнуляется скачком с крейсерской.
	vessel.speed[1] = 0
	vessel.speed[2] = 0
	rail_speed = 0
	if(!isnull(navigation_facing))
		set_facing(navigation_facing)
	angular_velocity = 0
	autopilot = FALSE
	vessel.refresh_heading_overlay()
	notify_arrival()

/datum/component/overmap_flight/proc/slow_rail(elapsed, accel)
	var/obj/overmap/entity/vessel = parent
	var/current = vessel.get_speed() * OVERMAP_TILE_SPAN
	rail_speed = max(0, min(rail_speed, current) - accel * elapsed)
	if(!current)
		return
	vessel.speed[1] *= rail_speed / current
	vessel.speed[2] *= rail_speed / current

/datum/component/overmap_flight/proc/process_rail(elapsed)
	var/obj/overmap/entity/vessel = parent
	var/cruise = get_effective_cruise() * OVERMAP_TILE_SPAN
	var/accel = cruise / OVERMAP_RAIL_RAMP_TIME
	if(isnull(navigation_world_x) || isnull(navigation_world_y) || !vessel.sector)
		slow_rail(elapsed, accel)
		return
	if(!navigation)
		navigation = new(src)
	var/list/waypoint = navigation.waypoint(navigation_world_x, navigation_world_y, navigation_host)
	if(!waypoint)
		autopilot_status = "Прокладывает маршрут"
		slow_rail(elapsed, accel)
		return
	var/dx = waypoint[1] - vessel.get_world_x()
	var/dy = waypoint[2] - vessel.get_world_y()
	var/distance = sqrt(dx ** 2 + dy ** 2)
	var/final_leg = abs(waypoint[1] - navigation_world_x) + abs(waypoint[2] - navigation_world_y) < 0.1
	if(final_leg && distance <= OVERMAP_RAIL_SNAP)
		finish_navigation()
		return
	if(!distance)
		return
	rail_speed = min(cruise, rail_speed + accel * elapsed, sqrt(2 * accel * (distance + navigation_carry(final_leg, navigation_world_x, navigation_world_y))))
	var/travel = min(distance, rail_speed * elapsed)
	vessel.speed[1] = dx / distance * travel / elapsed / OVERMAP_TILE_SPAN
	vessel.speed[2] = dy / distance * travel / elapsed / OVERMAP_TILE_SPAN
	burn_sides |= NORTH
	note_burn(NORTH, rail_speed)
	autopilot_status = "Идёт по маршруту"
	return delta_to_angle(dx, dy) - current_bow()
