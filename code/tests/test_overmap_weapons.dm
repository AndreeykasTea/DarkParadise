/// Каждое орудие и модуль собираются из своей платы, а плата приходит из РНД или карго.
/datum/unit_test/room_test/overmap_arsenal

/datum/unit_test/room_test/overmap_arsenal/Run()
	var/list/sources = list()
	for(var/datum/design/design as anything in subtypesof(/datum/design))
		sources |= design::build_path
	for(var/datum/supply_packs/pack as anything in subtypesof(/datum/supply_packs/shipworks))
		var/datum/supply_packs/instance = new pack
		TEST_ASSERT(instance.cost >= 7 && length(instance.contains), "[pack] must have a price and contents.")
		sources |= instance.contains
	for(var/machine_type in subtypesof(/obj/machinery/ship_gun) + subtypesof(/obj/machinery/ship_module))
		var/obj/machinery/machine = allocate(machine_type)
		var/obj/machinery/ship_gun/gun = machine
		var/obj/machinery/ship_module/module = machine
		var/board_path = istype(gun) ? gun.board_path : module.board_path
		if(!board_path)
			continue
		var/obj/item/circuitboard/board = board_path
		TEST_ASSERT_EQUAL(board::build_path, machine_type, "[board_path] must build its own machine.")
		TEST_ASSERT(board_path in sources, "[board_path] cannot be obtained.")
		TEST_ASSERT(icon_exists(machine.icon, machine.icon_state), "[machine_type] has no sprite.")
		if(istype(gun) && gun.ammo_type)
			TEST_ASSERT(gun.ammo_type in sources, "Ammunition for [machine_type] cannot be obtained.")

/datum/unit_test/overmap_weapon_hits
	var/list/obj/projectile/shots = list()

/datum/unit_test/overmap_weapon_hits/proc/launch(shot_type, x, y, angle, obj/overmap/entity/firer)
	var/obj/projectile/shot = new shot_type(null)
	SSovermap.launch_sector_projectile(shot, SSovermap.local_sector, x, y, angle, firer, FALSE)
	for(var/datum/overmap_projectile/flying as anything in SSovermap.sector_projectiles)
		if(flying.payload == shot)
			return flying

/datum/unit_test/overmap_weapon_hits/Run()
	var/datum/overmap_sector/sector = SSovermap.local_sector
	TEST_ASSERT_NOTNULL(sector, "The overmap must have a local sector.")
	var/span = OVERMAP_TILE_SPAN * sector.tile_travel
	var/turf/open = sector.get_random_open_turf()
	var/x = open.x * span
	var/y = open.y * span

	// Наведение: ракета доворачивает на приманку, умная — нет.
	var/obj/overmap/decoy/decoy = deploy_overmap_decoy(sector, x + 100, y, null)
	TEST_ASSERT_NOTNULL(decoy, "A decoy must appear on the map.")
	var/datum/overmap_projectile/torpedo = launch(/obj/projectile/bullet/ship_artillery/torpedo, x, y, 0)
	var/datum/overmap_projectile/smart = launch(/obj/projectile/bullet/ship_artillery/smart_missile, x, y, 0)
	torpedo.steer(1)
	smart.steer(1)
	TEST_ASSERT(torpedo.angle > 0 && torpedo.angle < 90, "A torpedo must turn towards a decoy, got [torpedo.angle].")
	TEST_ASSERT_EQUAL(smart.angle, 0, "A smart missile must ignore a weak decoy.")
	// Неконтактный взрыватель.
	torpedo.world_x = x + 98
	TEST_ASSERT(torpedo.steer(0.1), "A missile must detonate at its decoy.")
	TEST_ASSERT(QDELETED(decoy), "The decoy must be gone.")

	// ПРО видит ракету, но не снаряд; перехватчик сбивает её.
	var/obj/overmap/entity/vessel = allocate(/obj/overmap/entity)
	vessel.sector = sector
	var/datum/overmap_projectile/shell = launch(/obj/projectile/bullet/ship_autocannon, x, y, 0)
	TEST_ASSERT_EQUAL(overmap_pd_threat(vessel, x, y, 50), smart, "Point defence must see the missile.")
	var/datum/overmap_projectile/interceptor = launch(/obj/projectile/bullet/ship_missile/interceptor, x, y - 12, 0)
	interceptor.payload.overmap_homing_uid = smart.UID()
	TEST_ASSERT(interceptor.steer(0.1), "An interceptor must detonate at its target.")
	TEST_ASSERT(QDELETED(smart), "The intercepted missile must be gone.")
	TEST_ASSERT_NULL(overmap_pd_threat(vessel, x, y, 50), "Shells are not point defence targets.")

	// Дальность.
	var/datum/overmap_projectile/pulse = launch(/obj/projectile/beam/pulse/ship, x, y, 0)
	TEST_ASSERT_NOT(pulse.pre_advance(1 SECONDS), "A pulse must fly at first.")
	TEST_ASSERT(pulse.pre_advance(10 SECONDS), "A pulse must dissipate at its range.")
	qdel(shell)

	// Щиты: направленный держит свой сектор, квантовый снаряд проходит пузырь.
	var/obj/machinery/ship_module/force_shield/barrier = allocate(/obj/machinery/ship_module/force_shield)
	var/obj/machinery/ship_module/field_booster/booster = allocate(/obj/machinery/ship_module/field_booster)
	for(var/obj/machinery/ship_module/module as anything in list(barrier, booster))
		module.stat &= ~(NOPOWER|BROKEN)
	vessel.ship_modules_cache = list(barrier, booster)
	vessel.ship_modules_until = world.time + 1 MINUTES
	barrier.charge = 100
	barrier.set_facing(0)
	// Снаряд летит на юг — значит, прилетает с севера, в нос.
	TEST_ASSERT_EQUAL(vessel.force_shield_absorb(40, SIMPLIFY_DEGREES(180 + vessel.get_facing())), 0, "The shield must stop a frontal hit.")
	TEST_ASSERT_EQUAL(barrier.charge, 60, "A stopped hit must cost charge.")
	TEST_ASSERT_EQUAL(vessel.force_shield_absorb(40, vessel.get_facing()), 40, "The shield must not cover the stern.")
	TEST_ASSERT_EQUAL(vessel.force_shield_absorb(100, SIMPLIFY_DEGREES(180 + vessel.get_facing())), 40, "Damage past the charge must come through.")
	TEST_ASSERT_EQUAL(vessel.field_boost(), 1 + OVERMAP_FIELD_BOOST, "A field generator must boost the shield.")
	var/obj/machinery/ship_shield_generator/generator = allocate(/obj/machinery/ship_shield_generator)
	generator.stat &= ~(NOPOWER|BROKEN)
	generator.charge = 100
	vessel.shield_generators_cache = list(generator)
	vessel.shield_generators_until = world.time + 1 MINUTES
	var/obj/projectile/ship_quantum/quantum = allocate(/obj/projectile/ship_quantum)
	TEST_ASSERT_NOT(vessel.shield_intercept(quantum, null, 0), "A quantum packet must tunnel through the shield.")
	TEST_ASSERT_EQUAL(generator.charge, 100, "Tunnelling must not drain the shield.")
	var/obj/projectile/ship_em/charge = allocate(/obj/projectile/ship_em)
	vessel.shield_intercept(charge, null, vessel.get_facing())
	TEST_ASSERT_EQUAL(generator.charge, 10, "An electromagnetic charge must hit shields threefold.")

	// Дроны, отражатель, импульс.
	var/obj/machinery/ship_gun/heavy/gravity/gravity = allocate(/obj/machinery/ship_gun/heavy/gravity)
	gravity.stat &= ~(NOPOWER|BROKEN)
	var/obj/projectile/ship_graviton/push = gravity.make_shot()
	gravity.pull = TRUE
	var/obj/projectile/ship_graviton/pull = gravity.make_shot()
	TEST_ASSERT(push.ship_impulse > 0 && pull.ship_impulse < 0, "A gravity cannon must push and pull.")
	qdel(push)
	qdel(pull)
	var/obj/machinery/ship_gun/heavy/emp_burst/burst = allocate(/obj/machinery/ship_gun/heavy/emp_burst)
	var/datum/overmap_projectile/near = launch(/obj/projectile/bullet/ship_artillery/torpedo, vessel.get_world_x() + OVERMAP_EMP_BURST_RANGE / 2, vessel.get_world_y(), 0)
	var/datum/overmap_projectile/far = launch(/obj/projectile/bullet/ship_artillery/torpedo, vessel.get_world_x() + OVERMAP_EMP_BURST_RANGE * 2, vessel.get_world_y(), 0)
	burst.pulse(vessel)
	TEST_ASSERT(QDELETED(near), "An EMP burst must destroy a missile in range.")
	TEST_ASSERT_NOT(QDELETED(far), "An EMP burst must not reach a distant missile.")
	for(var/datum/overmap_projectile/left as anything in SSovermap.sector_projectiles.Copy())
		qdel(left)

/datum/unit_test/room_test/overmap_weapon_effects

/datum/unit_test/room_test/overmap_weapon_effects/Run()
	var/turf/center = run_loc_floor_bottom_left
	var/obj/item/pen/loose = allocate(/obj/item/pen, center)
	for(var/shot_type in list(/obj/projectile/ship_plasma, /obj/projectile/ship_em, /obj/projectile/ship_graviton, /obj/projectile/beam/ship_photon, /obj/projectile/beam/ship_neutron, /obj/projectile/ship_ion))
		var/obj/projectile/shot = new shot_type(center)
		shot.set_angle(0)
		shot.on_hit(loose, 0)
		if(!QDELETED(shot))
			qdel(shot)
	TEST_ASSERT_NOTNULL(locate(/obj/effect/acid/alien/ship_plasma) in center, "Plasma must burn the deck.")
	for(var/obj/effect/acid/burn in center)
		qdel(burn)
	// Болванка проламывает стену, нейтроны конструкцию не трогают.
	var/old_type = center.type
	var/turf/simulated/wall/wall = center.ChangeTurf(/turf/simulated/wall)
	var/obj/machinery/ship_gun/laser/gun = allocate(/obj/machinery/ship_gun/laser, run_loc_floor_top_right)
	for(var/shot_type in list(/obj/projectile/bullet/ship_kinetic, /obj/projectile/beam/ship_neutron))
		wall.damage = 0
		var/obj/projectile/shot = new shot_type(null)
		var/expected = shot.damage * shot.ship_wall_factor
		shot.configure_ship_shot(null, gun)
		var/datum/overmap_projectile/flying = new(shot, SSovermap.local_sector, 0, 0, 0)
		flying.materialize(wall, 0, wall)
		TEST_ASSERT(expected ? wall.damage >= expected : !wall.damage, "[shot_type] dealt [wall.damage] damage to a wall instead of [expected].")
		qdel(flying)
	// Обшивка шаттла держит взрывы, но не корабельные орудия.
	var/turf/simulated/wall/shuttle/hull = center.ChangeTurf(/turf/simulated/wall/shuttle)
	hull.ex_act(EXPLODE_DEVASTATE)
	hull.take_damage(1000)
	TEST_ASSERT(istype(center, /turf/simulated/wall/shuttle), "A shuttle wall must survive explosions.")
	for(var/hit in 1 to 10)
		if(!istype(center, /turf/simulated/wall/shuttle))
			break
		var/obj/projectile/bullet/ship_kinetic/slug = new(null)
		slug.configure_ship_shot(null, gun)
		var/datum/overmap_projectile/flying = new(slug, SSovermap.local_sector, 0, 0, 0)
		flying.materialize(center, 0, center)
		qdel(flying)
	TEST_ASSERT_NOT(istype(center, /turf/simulated/wall/shuttle), "Ship guns must breach a shuttle wall.")
	for(var/obj/item/stack/sheet/mineral/titanium/debris in center)
		qdel(debris)
	center.ChangeTurf(old_type)
	// Излучение не должно достаться следующему тесту.
	SSradiation.processing -= center
	SSradiation.source_names -= center
