/// Цель автопилота с упреждением: list(x, y, скорость x, скорость y) в мировых единицах.
/// Сопровождение ведёт к точке встречи, орбита — к точке на окружности впереди по ходу.
/datum/component/overmap_flight/proc/target_goal()
	var/obj/overmap/entity/vessel = parent
	var/obj/overmap/target = autopilot_mode == OVERMAP_AUTOPILOT_ORBIT ? orbit_target : navigation_target
	if(QDELETED(target) || target.sector != vessel.sector || !isturf(target.loc))
		return null
	var/span = OVERMAP_TILE_SPAN * vessel.sector.tile_travel
	var/list/center = target.orbit_center()
	var/center_x = center[1] * span
	var/center_y = center[2] * span
	var/target_vx = target.speed[1] * OVERMAP_TILE_SPAN
	var/target_vy = target.speed[2] * OVERMAP_TILE_SPAN
	var/dx = vessel.get_world_x() - center_x
	var/dy = vessel.get_world_y() - center_y
	var/distance = sqrt(dx ** 2 + dy ** 2)
	if(autopilot_mode == OVERMAP_AUTOPILOT_ORBIT)
		var/radius = max(orbit_radius * span, vessel.hull_radius * 3)
		var/angle = distance ? delta_to_angle(dx, dy) : 0
		// Точка на окружности чуть впереди по ходу орбиты: корабль всё время её догоняет.
		angle += orbit_direction * OVERMAP_AUTOPILOT_ORBIT_LEAD
		return list(center_x + sin(angle) * radius, center_y + cos(angle) * radius, target_vx, target_vy)
	var/obj/overmap/entity/contact = target
	var/standoff = vessel.hull_radius + (istype(contact) ? contact.hull_radius : 0) + 12
	// Время до встречи — столько же цель пролетит вперёд.
	var/cruise = get_effective_cruise() * OVERMAP_TILE_SPAN
	var/accel = engine_thrust / inertial_mass() / burn_delay * OVERMAP_TILE_SPAN * OVERMAP_AUTOPILOT_ACCEL_MARGIN
	var/approach = accel > 0 ? overmap_travel_time(distance, min(vessel.get_speed() * OVERMAP_TILE_SPAN, cruise), cruise, accel) : OVERMAP_AUTOPILOT_LEAD_MAX
	var/lead = min(approach, OVERMAP_AUTOPILOT_LEAD_MAX)
	var/meet_x = center_x + target_vx * lead
	var/meet_y = center_y + target_vy * lead
	var/goal_x = meet_x + (distance ? dx / distance : 0) * standoff
	var/goal_y = meet_y + (distance ? dy / distance : 1) * standoff
	var/list/extent = istype(contact) ? contact.physical_space?.navigation_extent : null
	if(extent)
		var/margin = vessel.hull_radius + 4
		goal_x = clamp(vessel.get_world_x(), extent[1] - margin, extent[3] + margin)
		goal_y = clamp(vessel.get_world_y(), extent[2] - margin, extent[4] + margin)
	return list(goal_x, goal_y, target_vx, target_vy)

/// Автопилот без конечной точки: удержание и орбита не завершаются сами.
/datum/component/overmap_flight/proc/autopilot_endless()
	return autopilot_mode == OVERMAP_AUTOPILOT_HOLD || autopilot_mode == OVERMAP_AUTOPILOT_ORBIT || (autopilot_mode == OVERMAP_AUTOPILOT_FOLLOW && !QDELETED(navigation_target))

/datum/component/overmap_flight/proc/start_hold()
	var/obj/overmap/entity/vessel = parent
	if(!vessel.sector)
		return FALSE
	route.Cut()
	navigation_target = null
	orbit_target = null
	autopilot_mode = OVERMAP_AUTOPILOT_HOLD
	hold_point = list(vessel.get_world_x(), vessel.get_world_y())
	var/span = OVERMAP_TILE_SPAN * vessel.sector.tile_travel
	set_autopilot(TRUE, hold_point[1] / span - vessel.sector.origin_x + 1, hold_point[2] / span - vessel.sector.origin_y + 1)
	autopilot_status = "Удерживает позицию"
	return TRUE

/datum/component/overmap_flight/proc/start_orbit(obj/overmap/target, radius_cells)
	var/obj/overmap/entity/vessel = parent
	if(QDELETED(target) || target == vessel || target.sector != vessel.sector)
		return FALSE
	route.Cut()
	navigation_target = null
	hold_point = null
	orbit_target = target
	autopilot_mode = OVERMAP_AUTOPILOT_ORBIT
	orbit_radius = clamp(radius_cells || OVERMAP_AUTOPILOT_ORBIT_DEFAULT, target.orbit_minimum(), OVERMAP_AUTOPILOT_ORBIT_MAX)
	var/list/center = target.orbit_center()
	set_autopilot(TRUE, center[1] - vessel.sector.origin_x + 1, center[2] - vessel.sector.origin_y + 1)
	autopilot_status = "Выходит на орбиту"
	return TRUE

/datum/component/overmap_flight/proc/reset_autopilot_mode()
	// Курс на орбите — центр самого тела: лететь туда в обычном режиме нельзя.
	if(autopilot_mode == OVERMAP_AUTOPILOT_ORBIT)
		autopilot_x = null
		autopilot_y = null
	autopilot_mode = OVERMAP_AUTOPILOT_GOTO
	hold_point = null
	orbit_target = null

/// Центр, вокруг которого строится орбита: list(клетка x, клетка y), можно дробные.
/obj/overmap/proc/orbit_center()
	return list(x + position[1], y + position[2])

/obj/overmap/planet/orbit_center()
	return sky_center()

/// Наименьший радиус орбиты, клетки: не ближе опасной зоны тела и не над диском планеты.
/obj/overmap/proc/orbit_minimum()
	return 1

/obj/overmap/celestial/orbit_minimum()
	return hazard_radius + 1

/obj/overmap/planet/orbit_minimum()
	return footprint / 2 + 1

/// Время в пути до цели автопилота, секунды: разгон до крейсерской, полёт, торможение.
/obj/overmap/entity/proc/autopilot_eta()
	var/datum/component/overmap_flight/nav = flight
	if(!nav || !nav.autopilot || isnull(nav.autopilot_x) || isnull(nav.autopilot_y) || !sector || nav.autopilot_endless())
		return 0
	var/span = OVERMAP_TILE_SPAN * (sector.tile_travel || 1)
	var/total = 0
	var/from_x = get_world_x()
	var/from_y = get_world_y()
	var/list/legs = list(list(nav.autopilot_x, nav.autopilot_y)) + nav.route
	for(var/list/leg as anything in legs)
		var/to_x = (sector.origin_x + leg[1] - 1) * span
		var/to_y = (sector.origin_y + leg[2] - 1) * span
		total += sqrt((to_x - from_x) ** 2 + (to_y - from_y) ** 2)
		from_x = to_x
		from_y = to_y
	var/accel = nav.engine_thrust / nav.inertial_mass() / nav.burn_delay * OVERMAP_TILE_SPAN * OVERMAP_AUTOPILOT_ACCEL_MARGIN
	return round(overmap_travel_time(total, get_speed() * OVERMAP_TILE_SPAN, nav.get_effective_cruise() * OVERMAP_TILE_SPAN, accel) / (1 SECONDS))

/// Время пути distance при старте со скоростью start, потолке cruise и ускорении accel
/// с полной остановкой в конце. Единицы — мировые и децисекунды.
/proc/overmap_travel_time(distance, start, cruise, accel)
	if(distance <= 0)
		return 0
	if(accel <= 0)
		return start > 0 ? distance / start : 0
	cruise = max(cruise, start)
	var/rise = (cruise ** 2 - start ** 2) / (2 * accel)
	var/fall = cruise ** 2 / (2 * accel)
	if(rise + fall <= distance)
		return (cruise - start) / accel + (distance - rise - fall) / cruise + cruise / accel
	// Не успевает выйти на крейсерскую: разгон до пика и сразу торможение.
	var/peak = sqrt((2 * accel * distance + start ** 2) / 2)
	return max(peak - start, 0) / accel + peak / accel

/// Цена клетки для прокладки: туманности, опасные зоны, колодцы. null — клетки нет.
/datum/overmap_sector/proc/route_cell_cost(cell_x, cell_y, list/bodies)
	. = 1
	var/turf/spot = locate(cell_x, cell_y, z_level)
	if(!spot)
		return null
	var/span = OVERMAP_TILE_SPAN * (tile_travel || 1)
	var/list/clouds = nebula_densities(cell_x * span, cell_y * span)
	for(var/datum/nebula_cloud/cloud as anything in clouds)
		. += clouds[cloud] * OVERMAP_ROUTE_NEBULA_COST
	for(var/obj/overmap/feature/hazard/hazard in spot)
		. += OVERMAP_ROUTE_HAZARD_COST
	for(var/obj/overmap/celestial/body as anything in bodies)
		var/distance = sqrt((cell_x - body.x) ** 2 + (cell_y - body.y) ** 2)
		if(distance < body.hazard_radius + 0.5)
			. += OVERMAP_ROUTE_DANGER_COST
		else if(distance < body.gravity_radius)
			. += OVERMAP_ROUTE_GRAVITY_COST

/datum/overmap_sector/proc/route_celestials()
	. = list()
	for(var/obj/overmap/celestial/body in objects)
		if(isturf(body.loc) && body.hazard_radius >= 0.5)
			. += body

/// Маршрут по клеткам в обход опасностей (A*). Возвращает до max_points точек в координатах сектора
/// (последняя — сама цель) или null, если пути нет. Считается долго и уступает тик, поэтому спит.
/datum/overmap_sector/proc/plan_safe_route(start_x, start_y, goal_x, goal_y, max_points = OVERMAP_ROUTE_MAX_POINTS)
	start_x = clamp(round(start_x, 1), 1, size)
	start_y = clamp(round(start_y, 1), 1, size)
	goal_x = clamp(round(goal_x, 1), 1, size)
	goal_y = clamp(round(goal_y, 1), 1, size)
	var/list/costs = new /list(size * size)
	var/list/bodies = route_celestials()
	for(var/cy in 1 to size)
		for(var/cx in 1 to size)
			var/cost = route_cell_cost(origin_x + cx - 1, origin_y + cy - 1, bodies)
			costs[(cy - 1) * size + cx] = isnull(cost) ? -1 : cost
		CHECK_TICK
	// Старт и цель на выбор пути не влияют: в них корабль окажется в любом случае.
	costs[(start_y - 1) * size + start_x] = 1
	costs[(goal_y - 1) * size + goal_x] = 1
	var/list/best = new /list(size * size)
	var/list/came = new /list(size * size)
	var/list/heap = list()
	var/start_key = (start_y - 1) * size + start_x
	best[start_key] = 0
	overmap_nav_heap_push(heap, list(start_x, start_y, 0, 0))
	var/static/list/steps = list(list(1, 0, 1), list(-1, 0, 1), list(0, 1, 1), list(0, -1, 1), list(1, 1, 1.414), list(1, -1, 1.414), list(-1, 1, 1.414), list(-1, -1, 1.414))
	var/found = FALSE
	while(length(heap))
		CHECK_TICK
		var/list/node = overmap_nav_heap_pop(heap)
		var/node_x = node[1]
		var/node_y = node[2]
		if(node_x == goal_x && node_y == goal_y)
			found = TRUE
			break
		var/key = (node_y - 1) * size + node_x
		if(node[3] > best[key])
			continue
		for(var/list/step as anything in steps)
			var/next_x = node_x + step[1]
			var/next_y = node_y + step[2]
			if(next_x < 1 || next_y < 1 || next_x > size || next_y > size)
				continue
			var/next_key = (next_y - 1) * size + next_x
			var/cell_cost = costs[next_key]
			if(cell_cost < 0)
				continue
			var/total = node[3] + step[3] * cell_cost
			if(!isnull(best[next_key]) && best[next_key] <= total)
				continue
			best[next_key] = total
			came[next_key] = key
			overmap_nav_heap_push(heap, list(next_x, next_y, total, total + sqrt((goal_x - next_x) ** 2 + (goal_y - next_y) ** 2)))
	if(!found)
		return null
	var/list/path = list()
	var/key = (goal_y - 1) * size + goal_x
	while(key && key != start_key)
		path.Insert(1, list(list(((key - 1) % size) + 1, round((key - 1) / size) + 1)))
		key = came[key]
	return simplify_route(start_x, start_y, path, costs, best, max_points)

/// Спрямление: точку пути можно пропустить, если прямая до следующей обходится не дороже
/// самого пути. best — цена пути от старта до каждой клетки.
/datum/overmap_sector/proc/simplify_route(start_x, start_y, list/path, list/costs, list/best, max_points)
	var/list/points = list()
	var/list/anchor = list(start_x, start_y)
	var/index = 1
	while(index <= length(path))
		var/furthest = index
		for(var/probe in index + 1 to length(path))
			var/list/ahead = path[probe]
			var/spent = best[(ahead[2] - 1) * size + ahead[1]] - best[(anchor[2] - 1) * size + anchor[1]]
			if(route_segment_cost(anchor, ahead, costs) > spent * 1.01)
				break
			furthest = probe
		points += list(path[furthest])
		anchor = path[furthest]
		index = furthest + 1
	if(length(points) > max_points)
		// Ближние точки важнее: по ним корабль уходит от опасностей прямо сейчас. Последняя — цель.
		points.Cut(max_points, length(points))
	return points

/// Цена прямого отрезка между клетками. INFINITY, если по нему не пройти.
/datum/overmap_sector/proc/route_segment_cost(list/from, list/to_point, list/costs)
	. = 0
	var/delta_x = to_point[1] - from[1]
	var/delta_y = to_point[2] - from[2]
	var/steps = max(abs(delta_x), abs(delta_y)) * 2
	if(!steps)
		return
	var/piece = sqrt(delta_x ** 2 + delta_y ** 2) / steps
	for(var/i in 1 to steps)
		var/cost = costs[(round(from[2] + delta_y * i / steps, 1) - 1) * size + round(from[1] + delta_x * i / steps, 1)]
		if(cost < 0)
			return INFINITY
		. += cost * piece

/// Ведёт автопилот к цели. Курс ставится сразу напрямик, а обход опасностей считается в фоне
/// и заменяет его, когда готов.
/obj/overmap/entity/proc/plot_autopilot(dest_x, dest_y, engage = flight?.autopilot)
	if(!flight || !sector)
		return FALSE
	flight.route.Cut()
	flight.set_autopilot(engage, dest_x, dest_y)
	flight.route_request++
	if(flight.avoid_hazards)
		INVOKE_ASYNC(src, PROC_REF(plot_detour), flight.route_request)
	return TRUE

/// Фоновый расчёт обхода. Устаревший результат — пока считали, цель сменили — отбрасывается.
/obj/overmap/entity/proc/plot_detour(request)
	var/datum/overmap_sector/plotted = sector
	var/turf/here = get_overmap_turf()
	if(!here)
		return
	var/dest_x = flight.autopilot_x
	var/dest_y = flight.autopilot_y
	var/list/points = plotted.plan_safe_route(plotted.coord_x(here), plotted.coord_y(here), dest_x, dest_y)
	// Одна точка — это и есть прямой курс.
	if(length(points) < 2 || QDELETED(src) || QDELETED(flight) || sector != plotted)
		return
	if(flight.route_request != request || flight.autopilot_x != dest_x || flight.autopilot_y != dest_y)
		return
	if(flight.autopilot_mode != OVERMAP_AUTOPILOT_GOTO || flight.navigation_target || length(flight.route) || !isnull(flight.navigation_world_x))
		return
	// Последняя точка маршрута — точная цель, а не центр клетки.
	points[length(points)] = list(dest_x, dest_y)
	var/list/first = points[1]
	flight.set_autopilot(flight.autopilot, first[1], first[2])
	flight.route_started = TRUE
	for(var/i in 2 to length(points))
		var/list/point = points[i]
		flight.route += list(point.Copy())
	flight.sync_route_leg()
