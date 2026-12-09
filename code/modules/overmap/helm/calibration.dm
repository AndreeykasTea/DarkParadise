/// Калибровка штурвала: настройки ручного управления, которые хранит сам корабль.
/datum/overmap_calibration
	/// Сторона корпуса, которую считать носом (0, 90, 180, 270). null — определяется по двигателям.
	var/bow
	/// Поворот и ход в обратную сторону.
	var/invert_turn = FALSE
	var/invert_push = FALSE
	/// Штурвал вбок сдвигает корабль, а не поворачивает.
	var/yoke_strafe = FALSE
	/// Клавиши A и D поворачивают, Q и E сдвигают.
	var/keys_swapped = FALSE
	/// Доля полной силы поворота и хода.
	var/turn_scale = 1
	var/push_scale = 1
	/// Свободный ход штурвала.
	var/dead_zone = OVERMAP_YOKE_DEAD_ZONE

/// Меняет одну настройку. FALSE — такой настройки или такого значения не бывает.
/datum/overmap_calibration/proc/set_option(option, value)
	switch(option)
		if("bow")
			if(!isnull(value) && !(value in list(0, 90, 180, 270)))
				return FALSE
			bow = value
		if("invert_turn")
			invert_turn = !!value
		if("invert_push")
			invert_push = !!value
		if("yoke_strafe")
			yoke_strafe = !!value
		if("keys_swapped")
			keys_swapped = !!value
		if("turn_scale")
			if(!isnum(value))
				return FALSE
			turn_scale = clamp(value, OVERMAP_YOKE_SCALE_MIN, 1)
		if("push_scale")
			if(!isnum(value))
				return FALSE
			push_scale = clamp(value, OVERMAP_YOKE_SCALE_MIN, 1)
		if("dead_zone")
			if(!isnum(value))
				return FALSE
			dead_zone = clamp(value, 0, OVERMAP_YOKE_DEAD_ZONE_MAX)
		else
			return FALSE
	return TRUE

/// Ход штурвала с учётом свободного хода: от -1 до 1.
/datum/overmap_calibration/proc/shape(deflection)
	deflection = clamp(deflection, -1, 1)
	if(abs(deflection) <= dead_zone)
		return 0
	return sign(deflection) * (abs(deflection) - dead_zone) / (1 - dead_zone)

/// Что просит пилот клавишами и штурвалом: список из хода, сдвига и поворота, каждый от -1 до 1.
/datum/overmap_calibration/proc/mix(forward, sideways, turning, yoke_turn, yoke_push)
	if(keys_swapped)
		var/keys_turn = sideways
		sideways = turning
		turning = keys_turn
	forward += yoke_push
	if(yoke_strafe)
		sideways += yoke_turn
	else
		turning += yoke_turn
	return list(
		clamp(forward, -1, 1) * push_scale * (invert_push ? -1 : 1),
		clamp(sideways, -1, 1) * push_scale,
		clamp(turning, -1, 1) * turn_scale * (invert_turn ? -1 : 1),
	)

/datum/overmap_calibration/proc/panel_data()
	return list(
		"bow" = bow,
		"invert_turn" = invert_turn,
		"invert_push" = invert_push,
		"yoke_strafe" = yoke_strafe,
		"keys_swapped" = keys_swapped,
		"turn_scale" = turn_scale,
		"push_scale" = push_scale,
		"dead_zone" = dead_zone,
	)

/// Настройка штурвала с панели пилота.
/datum/component/overmap_flight/proc/calibrate(mob/user, option, value)
	var/obj/overmap/entity/vessel = parent
	if(pilot && pilot != user)
		to_chat(user, span_warning("Штурвал настраивает тот, кто ведёт корабль."))
		return
	if(option == "reset")
		calibration = new
	else if(!calibration.set_option(option, value))
		return
	var/new_bow = isnull(calibration.bow) ? vessel.marked_bow() : calibration.bow
	if(new_bow == bow_angle)
		return
	// Прежний курс удержания считался от старого носа.
	bow_angle = new_bow
	heading_hold = null
