#define SKY_VIEW_RANGE 6
#define SKY_SCREEN_CENTER 240
/// Половина спрайта тела. Спрайт не должен быть больше 480: BYOND растянет под него экран игрока.
#define SKY_SPRITE_HALF 240
/// Радиус диска тела внутри спрайта parallax_bodies (пиксели).
#define SKY_SPRITE_DISC 150
/// Расстояние от центра экрана до горизонта (пиксели): центр далёкого тела стоит внутри обзора 15x15.
#define SKY_HORIZON 220
/// Видимый радиус тела с угловым радиусом в половину обзора неба (пиксели).
#define SKY_DISC_REACH 300
/// Половина угла обзора неба: угловой размер переводится в пиксели через tan(угол) / tan(это).
#define SKY_HALF_FOV 25
#define SKY_SCALE_MIN 0.12
/// Ограничение масштаба, чтобы не раздувать спрайт сверх нужного для заполнения экрана.
#define SKY_SCALE_MAX 6
#define SKY_FADE_SHARE 0.06
#define SKY_MOVE_TIME (1 SECONDS)
#define SKY_PLANET_RADIUS 1.5
#define SKY_DEFAULT_LIGHT_ANGLE 60
#define SKY_SPRITE_LIGHT_ANGLE 90
#define SKY_MOTION_PARALLAX 0.12
#define SPACE_DUST_RATE 8
#define NEBULA_GAS_MAX_ALPHA 235
#define SPACE_STREAK_SPEED_MIN 12
#define SPACE_STREAK_SPEED_MAX 40

GLOBAL_LIST_EMPTY(overmap_sky_bodies)

/obj/overmap/proc/sky_state()
	return null

/obj/overmap/proc/sky_colour()
	return null

/obj/overmap/proc/sky_overlays()
	return null

/obj/overmap/proc/sky_light_angle()
	return null

/obj/overmap/proc/sky_center()
	return list(x, y)

/obj/overmap/proc/sky_radius()
	return 1

/obj/overmap/proc/sky_core()
	return 0

/obj/overmap/proc/sky_view_range()
	return sky_radius() * SKY_VIEW_RANGE

/obj/overmap/celestial/sky_radius()
	return gravity_radius

/obj/overmap/celestial/sky_core()
	return core_radius

/obj/overmap/celestial/star/sky_state()
	return "star_corona"

/obj/overmap/celestial/star/sky_colour()
	return map_color

/obj/overmap/celestial/star/sky_overlays()
	return list("star_core")

/obj/overmap/celestial/black_hole/sky_state()
	return "black_hole"

/obj/overmap/planet/sky_state()
	return SSmapping.lavaland_theme?.planet_icon_state || "planet"

/obj/overmap/planet/sky_center()
	return list(x + (footprint - 1) / 2, y + (footprint - 1) / 2)

/obj/overmap/planet/sky_radius()
	return footprint * SKY_PLANET_RADIUS

/obj/overmap/planet/sky_core()
	return footprint / 2

/obj/overmap/planet/sky_overlays()
	return list("planet_shadow", "planet_rim")

/obj/overmap/planet/sky_light_angle()
	var/list/center = sky_center()
	var/obj/overmap/celestial/star/nearest
	var/nearest_distance
	for(var/obj/overmap/celestial/star/star in GLOB.overmap_celestials)
		if(star.sector != sector || !isturf(star.loc))
			continue
		var/distance = (star.x - center[1]) ** 2 + (star.y - center[2]) ** 2
		if(!nearest || distance < nearest_distance)
			nearest = star
			nearest_distance = distance
	if(!nearest)
		return SKY_DEFAULT_LIGHT_ANGLE
	return round(delta_to_angle(nearest.x - center[1], nearest.y - center[2]))

/atom/movable/screen/parallax_layer/layer_2/proc/set_star_field(state)
	if(icon_state == state)
		return
	icon_state = state
	update_appearance(UPDATE_OVERLAYS)

/atom/movable/screen/parallax_layer/sky
	icon_state = "sky_pivot"
	blend_mode = BLEND_OVERLAY
	absolute = TRUE
	speed = SKY_MOTION_PARALLAX
	layer = 30
	environment_tinted = FALSE
	var/list/atom/movable/screen/parallax_body/shown = list()
	var/sky_heading = 0

/atom/movable/screen/parallax_layer/sky/Destroy()
	QDEL_LIST_ASSOC_VAL(shown)
	return ..()

/atom/movable/screen/parallax_layer/sky/update_o(new_view)
	return

/atom/movable/screen/parallax_layer/sky/set_ship_facing(angle, time)
	if(angle == sky_heading)
		return
	sky_heading = angle
	animate(src, transform = matrix().Turn(-angle), time = time)

/atom/movable/screen/parallax_layer/sky/clear_ship_drift()
	return

/atom/movable/screen/parallax_layer/sky/proc/show_bodies(datum/overmap_sector/sector, list/point, heading)
	if(!isnull(heading))
		set_ship_facing(heading, 0)
	var/list/seen = list()
	if(sector && point)
		var/span = OVERMAP_TILE_SPAN * (sector.tile_travel || 1)
		for(var/obj/overmap/body as anything in GLOB.overmap_sky_bodies)
			if(body.sector != sector || !isturf(body.loc) || !body.sky_state())
				continue
			var/list/center = body.sky_center()
			var/radius = body.sky_radius()
			var/offset_x = center[1] - point[1] / span
			var/offset_y = center[2] - point[2] / span
			var/distance = sqrt(offset_x ** 2 + offset_y ** 2)
			var/view_range = body.sky_view_range()
			if(distance >= view_range)
				continue
			var/list/projected = overmap_sky_projection(offset_x, offset_y, body.sky_core() || radius / SKY_VIEW_RANGE)
			var/screen_x = projected[1]
			var/screen_y = projected[2]
			var/scale = projected[3]
			var/fade = clamp((view_range - distance) / (view_range * SKY_FADE_SHARE), 0, 1)
			var/key = body.UID()
			var/atom/movable/screen/parallax_body/sprite = shown[key]
			if(!sprite)
				sprite = new
				shown[key] = sprite
				vis_contents += sprite
			sprite.refresh(body)
			// Ближнее тело закрывает дальние.
			sprite.layer = layer + 1 / (1 + distance)
			sprite.place(screen_x, screen_y, scale, fade)
			seen[key] = TRUE
	for(var/key in shown)
		if(seen[key])
			continue
		var/atom/movable/screen/parallax_body/sprite = shown[key]
		shown -= key
		vis_contents -= sprite
		qdel(sprite)

/// Проекция тела на небо: list(экран x, экран y, масштаб спрайта).
/// Тело стоит по настоящему пеленгу (offset — от корабля к телу, в клетках), его угловой
/// радиус — atan(R / d). Далёкое тело — маленький диск у горизонта (края экрана) в своём
/// направлении, по мере сближения диск растёт и наползает к центру, над телом (d < R)
/// заполняет всё небо. Поэтому планета видна в любое окно корабля, а не только у центра.
/proc/overmap_sky_projection(offset_x, offset_y, body_radius)
	var/distance = sqrt(offset_x ** 2 + offset_y ** 2)
	body_radius = max(body_radius, 0.05)
	var/angular = arctan(body_radius / max(distance, 0.01))
	var/disc = SKY_DISC_REACH * tan(min(angular, 80)) / tan(SKY_HALF_FOV)
	// Центр диска: у горизонта для далёкого тела, в центре экрана — когда корабль над ним.
	var/reach = SKY_HORIZON * clamp((distance - body_radius) / max(distance, 0.01), 0, 1)
	var/screen_x = distance ? offset_x / distance * reach : 0
	var/screen_y = distance ? offset_y / distance * reach : 0
	return list(screen_x, screen_y, clamp(disc / SKY_SPRITE_DISC, SKY_SCALE_MIN, SKY_SCALE_MAX))

/atom/movable/screen/parallax_body
	icon = 'icons/effects/parallax_bodies.dmi'
	plane = PLANE_SPACE_PARALLAX
	blend_mode = BLEND_OVERLAY
	appearance_flags = RESET_COLOR | NO_CLIENT_COLOR | KEEP_TOGETHER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	alpha = 0
	var/list/overlay_states
	var/sun_angle
	var/list/placed

/atom/movable/screen/parallax_body/update_overlays()
	. = ..()
	for(var/state in overlay_states)
		var/mutable_appearance/layer_overlay = mutable_appearance(icon, state, appearance_flags = RESET_COLOR)
		if(!isnull(sun_angle))
			layer_overlay.transform = matrix().Turn(sun_angle - SKY_SPRITE_LIGHT_ANGLE)
		. += layer_overlay

/atom/movable/screen/parallax_body/proc/refresh(obj/overmap/body)
	var/state = body.sky_state()
	var/colour = body.sky_colour()
	var/list/overlays_wanted = body.sky_overlays()
	var/angle = body.sky_light_angle()
	if(state == icon_state && colour == color && overlays_wanted ~= overlay_states && angle == sun_angle)
		return
	icon_state = state
	color = colour
	overlay_states = overlays_wanted
	sun_angle = angle
	update_appearance(UPDATE_OVERLAYS)

/atom/movable/screen/parallax_body/proc/place(screen_x, screen_y, scale, fade)
	var/corner = SKY_SCREEN_CENTER - SKY_SPRITE_HALF
	var/list/target = list(round(corner + screen_x), round(corner + screen_y), round(scale, 0.01), round(255 * fade))
	if(placed ~= target)
		return
	placed = target
	// Вблизи тело крупнее своего спрайта: пиксели остаются чёткими, а не размываются.
	if(target[3] > 1)
		appearance_flags |= PIXEL_SCALE
	else
		appearance_flags &= ~PIXEL_SCALE
	animate(src, pixel_w = target[1], pixel_z = target[2], transform = matrix(target[3], 0, 0, 0, target[3], 0), alpha = target[4], time = SKY_MOVE_TIME)

/particles/space_dust
	icon = 'icons/effects/particles/space_dust.dmi'
	icon_state = "dust"
	width = 1200
	height = 1000
	count = 200
	spawning = 0
	lifespan = 4 SECONDS
	fade = 1.5 SECONDS
	fadein = 1 SECONDS
	position = generator(GEN_BOX, list(-100, -40), list(560, 500), UNIFORM_RAND)
	velocity = generator(GEN_CIRCLE, 0, 0.6, NORMAL_RAND)

/atom/movable/screen/parallax_layer/dust
	icon = null
	icon_state = null
	absolute = TRUE
	speed = 0
	layer = 25
	environment_tinted = FALSE
	/// Скорость пыли на экране (пиксели за дс), пусто — пыль клубится на месте
	var/list/flow = list()

/atom/movable/screen/parallax_layer/dust/Initialize(mapload, datum/hud/hud_owner, client/owner, template = FALSE)
	. = ..()
	particles = new /particles/space_dust

/atom/movable/screen/parallax_layer/dust/Destroy()
	QDEL_NULL(particles)
	return ..()

/atom/movable/screen/parallax_layer/dust/update_o(new_view)
	return

/// Пыль летит навстречу кораблю, как и звёзды.
/atom/movable/screen/parallax_layer/dust/set_ship_drift(step_x, step_y, angle, time)
	var/list/wanted = list()
	if(time && (step_x || step_y))
		var/cosine = cos(angle)
		var/sine = sin(angle)
		wanted = list(round((step_y * sine - step_x * cosine) / time), round(-(step_x * sine + step_y * cosine) / time))
	if(wanted ~= flow)
		return
	flow = wanted
	if(!length(flow))
		particles.velocity = generator(GEN_CIRCLE, 0, 0.6, NORMAL_RAND)
		return
	particles.velocity = generator(GEN_BOX, list(flow[1] - 0.6, flow[2] - 0.6), list(flow[1] + 0.6, flow[2] + 0.6), UNIFORM_RAND)

/atom/movable/screen/parallax_layer/dust/clear_ship_drift()
	set_ship_drift(0, 0, 0, 0)

/atom/movable/screen/parallax_layer/dust/wrap_offset()
	return

/atom/movable/screen/parallax_layer/dust/proc/set_haze(colour, strength)
	particles.spawning = round(strength * SPACE_DUST_RATE, 0.1)
	if(colour)
		particles.color = colour

/// Газ туманности вокруг корабля: бесшовная текстура по типу облака, прозрачность — по плотности.
/atom/movable/screen/parallax_layer/nebula_gas
	icon = 'icons/effects/nebula_gas.dmi'
	icon_state = null
	blend_mode = BLEND_OVERLAY
	speed = 0.6
	layer = 5
	alpha = 0
	environment_tinted = FALSE
	var/target_alpha = 0
	var/last_flash = 0
	/// Когда слой последний раз двигался вместе с кораблём.
	var/last_glide = -INFINITY

/atom/movable/screen/parallax_layer/nebula_gas/proc/set_gas(state, density)
	var/wanted = state ? round(NEBULA_GAS_MAX_ALPHA * clamp(density, 0, 1) ** 0.7) : 0
	if(state && state != icon_state)
		icon_state = state
		update_appearance(UPDATE_OVERLAYS)
	if(wanted == target_alpha)
		return
	target_alpha = wanted
	// В полёте прозрачность ведёт glide_to: его анимация сменяет все прочие каждый тик оверкарты.
	if(world.time - last_glide > SKY_MOVE_TIME)
		animate(src, alpha = wanted, time = SKY_MOVE_TIME)

/atom/movable/screen/parallax_layer/nebula_gas/glide_to(matrix/target, time, wrapped)
	last_glide = world.time
	var/step = 255 * time / SKY_MOVE_TIME
	animate(src, transform = target, alpha = alpha + clamp(target_alpha - alpha, -step, step), time = time, flags = wrapped ? ANIMATION_END_NOW : NONE)

/// Вспышка газа при разряде ионной туманности.
/atom/movable/screen/parallax_layer/nebula_gas/proc/flash()
	last_flash = world.time
	animate(src, color = list(2.2, 0, 0, 0, 2.2, 0, 0, 0, 2.6), time = 0.1 SECONDS)
	animate(color = null, time = 0.6 SECONDS)

/atom/movable/screen/parallax_layer/streaks
	icon_state = "streaks"
	speed = 1.6
	layer = 4
	alpha = 0
	environment_tinted = FALSE
	var/streak_angle = 0

/atom/movable/screen/parallax_layer/streaks/set_ship_velocity(speed_x, speed_y)
	var/display_speed = OVERMAP_DISPLAY_SPEED(sqrt(speed_x ** 2 + speed_y ** 2))
	var/strength = clamp((display_speed - SPACE_STREAK_SPEED_MIN) / (SPACE_STREAK_SPEED_MAX - SPACE_STREAK_SPEED_MIN), 0, 1)
	if(strength)
		streak_angle = -arctan(speed_x, speed_y)
	var/target = round(255 * strength)
	if(alpha != target)
		alpha = target

/atom/movable/screen/parallax_layer/streaks/set_ship_drift(step_x, step_y, angle, time)
	var/step = -sqrt(step_x ** 2 + step_y ** 2) * speed
	if(!step && angle == drift_angle)
		return
	var/wrap = PARALLAX_WRAP(drift_x + step)
	var/left = glide_left()
	if(wrap)
		transform = streak_matrix(drift_x - wrap - glide_x * left, drift_angle)
	glide_x = step + glide_x * left
	drift_x += step - wrap
	drift_angle = angle
	start_glide(streak_matrix(drift_x, angle), time, wrap)

/atom/movable/screen/parallax_layer/streaks/clear_ship_drift()
	drift_angle = 0
	alpha = 0

/// Штрихи повёрнуты по скорости корабля, ходьба их не двигает.
/atom/movable/screen/parallax_layer/streaks/wrap_offset()
	offset_x = 0
	offset_y = 0

/atom/movable/screen/parallax_layer/streaks/proc/streak_matrix(offset, angle)
	var/matrix/drifted = matrix()
	drifted.Translate(offset, 0)
	drifted.Turn(streak_angle - angle)
	return drifted

#undef SKY_VIEW_RANGE
#undef SKY_SPRITE_DISC
#undef SKY_HORIZON
#undef SKY_DISC_REACH
#undef SKY_HALF_FOV
#undef SKY_SCREEN_CENTER
#undef SKY_SPRITE_HALF
#undef SKY_SCALE_MIN
#undef SKY_SCALE_MAX
#undef SKY_FADE_SHARE
#undef SKY_MOVE_TIME
#undef SKY_PLANET_RADIUS
#undef SKY_DEFAULT_LIGHT_ANGLE
#undef SKY_SPRITE_LIGHT_ANGLE
#undef SKY_MOTION_PARALLAX
#undef SPACE_DUST_RATE
#undef NEBULA_GAS_MAX_ALPHA
#undef SPACE_STREAK_SPEED_MIN
#undef SPACE_STREAK_SPEED_MAX
