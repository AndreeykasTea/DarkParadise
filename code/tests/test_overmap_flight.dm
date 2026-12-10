/datum/unit_test/overmap_station_rotation/Run()
	var/obj/overmap/entity/station = SSovermap.station_entity
	if(!station_is_ship())
		return
	var/datum/overmap_bubble/space = station.physical_space
	TEST_ASSERT_NOTNULL(space, "The station ship must own a local space.")
	TEST_ASSERT_NOTNULL(station.flight, "The station ship must be able to fly.")
	TEST_ASSERT_NOT(station.flight.fixed_facing, "The station ship must be able to turn.")
	var/old_facing = station.flight.facing
	station.flight.set_facing(90)
	space.sync_host_region()
	TEST_ASSERT_EQUAL(space.frame_facing(), 90, "The station frame must follow the station heading.")
	var/list/east = space.to_world(space.center_x + 10, space.center_y)
	TEST_ASSERT(abs(east[1] - space.origin_x) < 0.01 && abs(east[2] - (space.origin_y - 10)) < 0.01, "A turned frame must rotate like a hull.")
	var/list/back = space.to_bubble(east[1], east[2])
	TEST_ASSERT(abs(back[1] - space.center_x - 10) < 0.01 && abs(back[2] - space.center_y) < 0.01, "Frame transforms must be inverse to each other.")
	var/list/region = space.ensure_region()
	var/list/corner = space.to_world(space.bounds[3], space.bounds[4])
	TEST_ASSERT(corner[1] >= region[1] - 0.01 && corner[1] <= region[3] + 0.01 && corner[2] >= region[2] - 0.01 && corner[2] <= region[4] + 0.01, "The region must cover the turned bounds.")
	TEST_ASSERT_EQUAL(space.relative_turns(station), 0, "The station must not be turned relative to its own frame.")
	station.flight.set_facing(old_facing)
	space.sync_host_region()
	TEST_ASSERT_EQUAL(space.frame_facing(), old_facing, "Unexpected overmap state.")

/datum/unit_test/overmap_engine_heat/Run()
	TEST_ASSERT_EQUAL(overmap_engine_heat_step(0, 1, FALSE, TRUE, 1 SECONDS), 0, "A normal burn must not heat the engine.")
	TEST_ASSERT_EQUAL(overmap_engine_heat_step(0, 1, TRUE, TRUE, 1 SECONDS), OVERMAP_ENGINE_HEAT_RATE, "Overdrive must heat the engine.")
	TEST_ASSERT_EQUAL(overmap_engine_heat_step(OVERMAP_ENGINE_HEAT_MAX, 1, TRUE, TRUE, 10 SECONDS), OVERMAP_ENGINE_HEAT_MAX, "Heat must be capped.")
	TEST_ASSERT_EQUAL(overmap_engine_heat_step(10, 1, TRUE, FALSE, 1 SECONDS), 10 - OVERMAP_ENGINE_COOL_RATE, "An idle engine must cool down.")
	TEST_ASSERT_EQUAL(overmap_engine_heat_step(1, 1, FALSE, FALSE, 10 SECONDS), 0, "Heat must not go below zero.")
	var/obj/machinery/ship_engine/engine = allocate(/obj/machinery/ship_engine)
	var/normal = engine.get_thrust()
	engine.set_overdrive(TRUE)
	TEST_ASSERT(abs(engine.get_thrust() - normal * OVERMAP_ENGINE_OVERDRIVE_THRUST) < 0.001, "Overdrive must raise thrust.")
	engine.overheated = TRUE
	TEST_ASSERT_NOT(engine.can_burn(), "An overheated engine must not burn.")

/datum/unit_test/overmap_heading_hold/Run()
	var/obj/overmap/entity/vessel = allocate(/obj/overmap/entity)
	var/datum/component/overmap_flight/flight = vessel.AddComponent(/datum/component/overmap_flight)
	TEST_ASSERT_NULL(flight.held_heading(), "No hold must give no heading.")
	flight.set_facing(45)
	flight.set_heading_hold(OVERMAP_HOLD_CURRENT)
	TEST_ASSERT_EQUAL(flight.held_heading(), 45, "Holding the current heading must keep it.")
	flight.set_heading_hold(OVERMAP_HOLD_PROGRADE)
	TEST_ASSERT_NULL(flight.held_heading(), "A stopped ship has no prograde.")
	vessel.speed = list(0, OVERMAP_FROM_DISPLAY(10))
	TEST_ASSERT_EQUAL(round(flight.held_heading()), round(flight.velocity_angle()), "Prograde must follow the velocity.")
	flight.set_heading_hold(OVERMAP_HOLD_RETROGRADE)
	TEST_ASSERT_EQUAL(round(flight.held_heading()), round(SIMPLIFY_DEGREES(flight.velocity_angle() + 180)), "Retrograde must oppose the velocity.")
	flight.set_heading_hold(null)
	TEST_ASSERT_NULL(flight.heading_hold, "Unexpected overmap state.")

/datum/unit_test/overmap_ship_shields/Run()
	var/obj/machinery/ship_shield_generator/first = allocate(/obj/machinery/ship_shield_generator)
	var/obj/machinery/ship_shield_generator/second = allocate(/obj/machinery/ship_shield_generator)
	for(var/obj/machinery/ship_shield_generator/generator as anything in list(first, second))
		generator.stat &= ~(NOPOWER|BROKEN)
		generator.charge = 100
	TEST_ASSERT_EQUAL(first.drain(30), 30, "A generator must give up the charge it has.")
	TEST_ASSERT_EQUAL(first.charge, 70, "Unexpected shield charge.")
	TEST_ASSERT(first.regen_after > world.time, "A hit must delay regeneration.")
	var/obj/overmap/entity/vessel = allocate(/obj/overmap/entity)
	vessel.shield_generators_cache = list(first, second)
	vessel.shield_generators_until = world.time + 1 MINUTES
	TEST_ASSERT_EQUAL(vessel.shield_charge(), 170, "The vessel must sum its generators.")
	TEST_ASSERT_EQUAL(vessel.shield_absorb(150), 0, "Damage must spread over generators.")
	TEST_ASSERT_EQUAL(vessel.shield_absorb(50), 30, "Damage past the shield must come through.")
	first.charge = 30
	var/obj/projectile/beam/ship_laser/beam = allocate(/obj/projectile/beam/ship_laser)
	beam.damage = 40
	TEST_ASSERT_NOT(vessel.shield_intercept(beam, null), "A weak shield must not stop a strong shot.")
	TEST_ASSERT_EQUAL(beam.damage, 20, "A partly blocked shot must lose damage in proportion.")
	first.toggle()
	TEST_ASSERT_EQUAL(first.available_charge(), 0, "A disabled generator must not protect.")

/datum/unit_test/overmap_ship_guns/Run()
	var/obj/machinery/ship_gun/autocannon/gun = allocate(/obj/machinery/ship_gun/autocannon)
	gun.stat &= ~(NOPOWER|BROKEN)
	gun.ammo = 1
	var/obj/projectile/shot = gun.make_shot()
	TEST_ASSERT(istype(shot, /obj/projectile/bullet/ship_autocannon), "The autocannon must fire its own shell.")
	qdel(shot)
	TEST_ASSERT_EQUAL(gun.ammo, 0, "A shot must spend ammunition.")
	TEST_ASSERT_NOT(gun.can_fire(), "An empty gun must not fire.")
	TEST_ASSERT_NULL(gun.make_shot(), "An empty gun must not make shots.")
	var/obj/machinery/ship_gun/laser/laser = allocate(/obj/machinery/ship_gun/laser)
	laser.stat &= ~(NOPOWER|BROKEN)
	TEST_ASSERT(laser.can_fire(), "A laser needs no ammunition.")
	TEST_ASSERT_NOTNULL(laser.GetComponent(/datum/component/ship_weapon), "Ship guns must be overmap weapons.")

/datum/unit_test/overmap_space_environment/Run()
	var/list/clear = overmap_space_color_matrix(0, 0, null, 0)
	TEST_ASSERT_EQUAL(jointext(clear, ","), "1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1,0,0,0,0", "Open space must keep its colours.")
	var/list/void = overmap_space_color_matrix(1, 0, null, 0)
	TEST_ASSERT_EQUAL(void[1] + void[6] + void[11], 0, "A black hole core must be pitch dark.")
	var/list/bright = overmap_space_color_matrix(0, 1, null, 0, list(1, 1, 1))
	TEST_ASSERT(bright[1] > 1 && bright[17] > 0 && bright[20] == 1, "A star must light up empty space.")
	var/list/tinted = overmap_space_color_matrix(0, 0, list(1, 0, 0), 0.5)
	TEST_ASSERT(tinted[1] > tinted[6] && tinted[1] > tinted[11], "A nebula must tint the sky with its colour.")
	TEST_ASSERT(tinted[17] > 0 && !tinted[18] && tinted[20] == 1, "A nebula must fill empty space with its colour.")
	TEST_ASSERT_EQUAL(overmap_body_influence(1, 1, 5), 1, "Influence must be full at the core.")
	TEST_ASSERT_EQUAL(overmap_body_influence(5, 1, 5), 0, "Influence must end at the edge of the well.")

/datum/unit_test/overmap_gun_loader/Run()
	var/obj/machinery/ship_gun_loader/loader = allocate(/obj/machinery/ship_gun_loader)
	var/obj/machinery/ship_gun/autocannon/gun = allocate(/obj/machinery/ship_gun/autocannon)
	loader.stat &= ~(NOPOWER|BROKEN)
	loader.id = "test_battery"
	gun.loader_id = "test_battery"
	gun.ammo = 0
	loader.stock[/obj/item/ship_ammo/autocannon] = 25
	TEST_ASSERT(gun in loader.linked_guns(), "A gun with the same ID must be linked.")
	loader.process()
	TEST_ASSERT_EQUAL(gun.ammo, OVERMAP_LOADER_FEED, "The loader must feed a linked gun.")
	TEST_ASSERT_EQUAL(loader.stock[/obj/item/ship_ammo/autocannon], 25 - OVERMAP_LOADER_FEED, "Fed rounds must leave the stock.")
	gun.loader_id = "other"
	loader.process()
	TEST_ASSERT_EQUAL(gun.ammo, OVERMAP_LOADER_FEED, "An unlinked gun must not be fed.")

/datum/unit_test/overmap_pirate_raider/Run()
	var/datum/map_template/shuttle/template = GLOB.shuttle_templates["pirate_one"]
	TEST_ASSERT_NOTNULL(template, "The pirate raider template must be registered.")
	var/datum/overmap_sector/sector = SSovermap.local_sector
	TEST_ASSERT_NOTNULL(sector, "The overmap must have a local sector.")
	var/datum/overmap_admin_panel/panel = new
	var/obj/overmap/entity/raider = panel.spawn_shuttle_in_hyperspace(template, sector, sector.get_random_open_turf(), null)
	var/obj/overmap/entity/prey = panel.spawn_shuttle_in_hyperspace(template, sector, raider?.get_overmap_turf(), null)
	qdel(panel)
	TEST_ASSERT_NOTNULL(raider, "The raider must spawn in hyperspace.")
	TEST_ASSERT_NOTNULL(prey, "The second ship must spawn in hyperspace.")
	var/datum/component/pirate_ship_ai/brain = raider.AddComponent(/datum/component/pirate_ship_ai, template.name)
	TEST_ASSERT_NOTNULL(brain, "A crewed shuttle must accept the pirate AI.")
	TEST_ASSERT_EQUAL(length(brain.crew), 4, "Every pirate on board must join the crew.")
	TEST_ASSERT_NOTNULL(brain.helm, "The raider helm must be linked.")
	TEST_ASSERT_NOTNULL(brain.sensor_console, "The raider sensor console must be linked.")
	TEST_ASSERT(raider.can_steer(), "The raider engines must drive the ship.")
	TEST_ASSERT_EQUAL(length(raider.ship_weapons()), 4, "The raider must carry its four guns.")
	TEST_ASSERT_NOT(raider.is_overmap_visible(), "Pirates must fly with the transponder silent.")
	brain.process()
	TEST_ASSERT_NOTNULL(brain.helm_post, "The helm must have a post next to it.")
	TEST_ASSERT_NOTNULL(brain.sensor_post, "The sensor console must have a post next to it.")
	TEST_ASSERT_NOTNULL(brain.pilot, "Someone must be sent to the helm.")
	TEST_ASSERT_NOTNULL(brain.radar_operator, "Someone must be sent to the sensors.")
	brain.pilot.forceMove(brain.helm_post)
	brain.radar_operator.forceMove(brain.sensor_post)
	TEST_ASSERT(brain.pilot_ready(), "A pirate at the helm must be able to fly.")
	brain.process()
	TEST_ASSERT(raider.flight.autopilot, "A crewed raider must set off on patrol.")
	prey.set_world_position(raider.get_world_x() + 30, raider.get_world_y())
	TEST_ASSERT(brain.valid_prey(prey), "A shuttle without the pirate AI must be prey.")
	brain.process()
	TEST_ASSERT_EQUAL(brain.target_uid, prey.UID(), "A ship in visual range must become the target.")
	TEST_ASSERT_EQUAL(brain.state, "attack", "A close target must be attacked.")
	TEST_ASSERT(raider.long_sensors_on, "The radar must come on against a target.")
	for(var/mob/living/crewman as anything in brain.crew.Copy())
		qdel(crewman)
	TEST_ASSERT_EQUAL(length(brain.crew), 0, "Dead pirates must leave the crew.")
	brain.process()
	TEST_ASSERT_EQUAL(brain.state, "derelict", "A ship without crew must stand down.")
	TEST_ASSERT_NOT(raider.flight.autopilot, "A derelict raider must stop flying.")
	qdel(brain)

/datum/unit_test/overmap_calibration/Run()
	var/datum/overmap_calibration/tune = new
	var/list/wish = tune.mix(1, 0, 0, 0.5, 0)
	TEST_ASSERT_EQUAL(wish[1], 1, "The forward key must ask for full thrust.")
	TEST_ASSERT_EQUAL(wish[3], 0.5, "The yoke must turn the ship by default.")
	TEST_ASSERT(tune.set_option("invert_turn", TRUE) && tune.set_option("turn_scale", 0.5), "Known options must be accepted.")
	wish = tune.mix(0, 0, 1, 0, 0)
	TEST_ASSERT_EQUAL(wish[3], -0.5, "An inverted and weakened rudder must turn the other way at half strength.")
	tune.set_option("yoke_strafe", TRUE)
	wish = tune.mix(0, 0, 0, 1, 0)
	TEST_ASSERT_EQUAL(wish[2], 1, "A strafing yoke must push the ship sideways.")
	TEST_ASSERT_EQUAL(wish[3], 0, "A strafing yoke must not turn the ship.")
	tune.set_option("keys_swapped", TRUE)
	wish = tune.mix(0, 1, 0, 0, 0)
	TEST_ASSERT_EQUAL(wish[3], -0.5, "Swapped keys must turn the ship with A and D.")
	TEST_ASSERT_EQUAL(tune.shape(0.05), 0, "A tiny deflection must be ignored.")
	TEST_ASSERT_EQUAL(tune.shape(-1), -1, "Full deflection must stay full.")
	TEST_ASSERT_NOT(tune.set_option("bow", 45), "The bow must be one of the four sides.")
	TEST_ASSERT_NOT(tune.set_option("turn_scale", "fast"), "Text must not become a scale.")
	var/obj/overmap/entity/vessel = allocate(/obj/overmap/entity)
	var/datum/component/overmap_flight/flight = vessel.AddComponent(/datum/component/overmap_flight)
	flight.heading_hold = 30
	flight.calibrate(null, "bow", 180)
	TEST_ASSERT_EQUAL(flight.bow_angle, 180, "A chosen bow must take effect at once.")
	TEST_ASSERT_NULL(flight.heading_hold, "A new bow must drop the old held heading.")
	flight.refresh_thrust()
	TEST_ASSERT_EQUAL(flight.bow_angle, 180, "A chosen bow must outlive a thrust refresh.")
	flight.calibrate(null, "reset")
	TEST_ASSERT_EQUAL(flight.bow_angle, vessel.marked_bow(), "A reset must give the bow back to the engines.")

/datum/unit_test/overmap_orbit/Run()
	var/obj/overmap/entity/vessel = allocate(/obj/overmap/entity)
	var/datum/component/overmap_flight/flight = vessel.flight || vessel.AddComponent(/datum/component/overmap_flight)
	flight.autopilot_mode = OVERMAP_AUTOPILOT_ORBIT
	flight.autopilot_x = 5
	flight.autopilot_y = 5
	flight.reset_autopilot_mode()
	TEST_ASSERT_NULL(flight.autopilot_x, "Leaving an orbit must not leave a course into the body.")
	for(var/obj/overmap/planet/planet as anything in GLOB.overmap_planets)
		var/list/center = planet.orbit_center()
		TEST_ASSERT_EQUAL(center[1], planet.x + (planet.footprint - 1) / 2, "An orbit must be built around the middle of [planet].")
		TEST_ASSERT(planet.orbit_minimum() > planet.footprint / 2, "An orbit must stay off the disc of [planet].")

/datum/unit_test/overmap_fire_lock/Run()
	var/obj/overmap/entity/vessel = allocate(/obj/overmap/entity)
	var/obj/machinery/computer/helm/helm = allocate(/obj/machinery/computer/helm)
	var/obj/overmap/entity/linked = helm.vessel
	helm.vessel = vessel
	// Сам корабль целью быть не может: для пульта это потерянный захват
	var/lost_uid = vessel.UID()
	vessel.fire_lock_uid = lost_uid
	helm.fire_target()
	TEST_ASSERT_EQUAL(vessel.fire_lock_uid, lost_uid, "A console without a target must not drop the lock of another one.")
	helm.fire_target_uid = lost_uid
	helm.fire_target()
	TEST_ASSERT_NULL(vessel.fire_lock_uid, "A console must drop its own lost lock.")
	helm.vessel = linked

/datum/unit_test/overmap_panel_memory/Run()
	var/datum/panel_memory/memory = new
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/stranger = allocate(/mob/living/carbon/human)
	pilot.ckey = "panelmemorypilot"
	stranger.ckey = "panelmemorystranger"
	memory.remember(pilot, "post", "\"dock\"")
	memory.remember(pilot, "draft", "\"secret\"")
	TEST_ASSERT_EQUAL(memory.recall(pilot)["post"], "\"dock\"", "The panel must remember its tab.")
	TEST_ASSERT_EQUAL(memory.recall(stranger)["post"], "\"dock\"", "A newcomer must see the panel as it was left.")
	TEST_ASSERT_NULL(memory.recall(stranger)["draft"], "Drafts must stay private.")
	memory.remember(pilot, "post", list("dock"))
	TEST_ASSERT_EQUAL(memory.recall(pilot)["post"], "\"dock\"", "Only text may be remembered.")
	for(var/index in 1 to 100)
		memory.remember(pilot, "junk[index]", "1")
	TEST_ASSERT(length(memory.recall(pilot)) < 50, "The memory must be bounded.")
	pilot.ckey = null
	stranger.ckey = null

/datum/unit_test/shipyard_parts/Run()
	for(var/id, entry in GLOB.shipyard_parts)
		var/datum/shipyard_part/part = entry
		TEST_ASSERT(ispath(part.path_for(NORTH)), "[id]: the part has nothing to build.")
		if(part.preview_icon)
			TEST_ASSERT(part.preview_state in icon_states(part.preview_icon), "[id]: no preview sprite [part.preview_state].")

/datum/unit_test/overmap_free_speed/Run()
	var/datum/overmap_sector/sector = SSovermap.local_sector
	TEST_ASSERT_NOTNULL(sector, "The overmap must have a local sector.")
	var/obj/overmap/entity/vessel = allocate(/obj/overmap/entity, sector.get_turf_at(20, 30))
	var/datum/component/overmap_flight/flight = vessel.AddComponent(/datum/component/overmap_flight)
	vessel.sector = sector
	vessel.movable = TRUE
	vessel.halted = FALSE
	TEST_ASSERT(flight.get_effective_cruise() > vessel.max_speed, "A fresh ship must fly without a speed limit.")
	var/start_x = vessel.x
	vessel.speed = list(OVERMAP_FROM_DISPLAY(5000), 0)
	vessel.process_movement(OVERMAP_FLIGHT_TICK)
	var/expected = round(OVERMAP_FROM_DISPLAY(5000) * OVERMAP_FLIGHT_TICK / sector.tile_travel, 1)
	TEST_ASSERT(expected > 1, "The test speed must cover several cells.")
	TEST_ASSERT_EQUAL(vessel.x - start_x, expected, "A fast ship must cover several cells in one step.")
	vessel.speed = list(OVERMAP_CRUISE_FREE, 0)
	vessel.process_movement(OVERMAP_FLIGHT_TICK)
	TEST_ASSERT_EQUAL(vessel.x, sector.cell_max_x(), "The edge of the system must stop any ship.")
	TEST_ASSERT_EQUAL(vessel.speed[1], 0, "The edge must kill the outward speed.")
