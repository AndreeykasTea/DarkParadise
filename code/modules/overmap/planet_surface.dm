/// Поверхность планеты, построенная из текста карты (а не из файла): общий код фиолетовой и ледяной планет.
/obj/overmap/planet
	var/z_level
	var/surface_ready = FALSE
	/// Погода поверхности: тип -> вес.
	var/list/surface_weather

/// Кладёт текст карты на уровень target_z. fresh — уровень только что создан и пуст.
/obj/overmap/planet/proc/apply_terrain(target_z, text, fresh)
	if(fresh)
		GLOB.space_manager.add_dirt(target_z)
		var/datum/milla_safe/freeze_z_level/freeze = new
		freeze.invoke_async(target_z)
		UNTIL(freeze.done)
		SSicon_smooth.add_halt_source(src)
	var/datum/parsed_map/parsed = new(text)
	parsed.load(1, 1, target_z, crop_map = TRUE, no_changeturf = fresh)
	if(fresh)
		var/list/mapload_arg = list(TRUE)
		for(var/turf/spot as anything in block(1, 1, target_z, world.maxx, world.maxy, target_z))
			if(!(spot.flags & INITIALIZED))
				SSatoms.InitAtom(spot, mapload_arg)
			for(var/atom/movable/thing as anything in spot)
				if(!(thing.flags & INITIALIZED))
					SSatoms.InitAtom(thing, mapload_arg)
			CHECK_TICK
	require_area_resort()
	if(fresh)
		SSicon_smooth.remove_halt_source(src)
		GLOB.space_manager.remove_dirt(target_z)
	var/list/runs = list()
	if(fresh)
		runs += list(list(locate(1, 1, target_z), locate(world.maxx, world.maxy, target_z)))
	else
		for(var/y in 1 to world.maxy)
			var/turf/run_start
			var/turf/run_end
			for(var/x in 1 to world.maxx)
				var/turf/spot = locate(x, y, target_z)
				if(istype(spot.loc, surface_area_type))
					run_start = run_start || spot
					run_end = spot
					continue
				if(run_start)
					runs += list(list(run_start, run_end))
					run_start = null
			if(run_start)
				runs += list(list(run_start, run_end))
			CHECK_TICK
	var/datum/milla_safe_must_sleep/planet_surface_setup/setup = new
	setup.invoke_async(target_z, runs)
	if(surface_weather)
		SSweather.make_eligible("[target_z]", surface_weather)

/datum/milla_safe_must_sleep/planet_surface_setup/on_run(target_z, list/runs)
	if(SSair?.initialized)
		for(var/list/run as anything in runs)
			SSair.setup_turfs(run[1], run[2])
	set_zlevel_freeze(target_z, FALSE)
