/// return_ordered_turfs() отдаёт турфы прямоугольника порта в одном и том же порядке
/// при любом повороте: от этого порядка зависит, какой турф шаттла куда переносится.
/datum/unit_test/room_test/shuttle_ordered_turfs
	var/obj/docking_port/port

/datum/unit_test/room_test/shuttle_ordered_turfs/Destroy()
	qdel(port, TRUE)
	port = null
	return ..()

/datum/unit_test/room_test/shuttle_ordered_turfs/Run()
	port = new(null)
	port.width = 4
	port.height = 3
	port.dwidth = 1
	port.dheight = 1
	var/turf/origin = run_loc_floor_bottom_left
	var/area/room = get_area(origin)
	// Сдвиг тайла (dx, dy) прямоугольника при повороте порта: x += a*rx + b*ry, y += c*rx + d*ry.
	var/list/rotations = list(
		"[NORTH]" = list(1, 0, 0, 1),
		"[SOUTH]" = list(-1, 0, 0, -1),
		"[EAST]" = list(0, 1, -1, 0),
		"[WEST]" = list(0, -1, 1, 0),
	)
	for(var/dir in GLOB.cardinal)
		var/list/m = rotations["[dir]"]
		for(var/use_area in list(FALSE, TRUE))
			var/list/got = port.return_ordered_turfs(origin.x, origin.y, origin.z, dir, use_area ? room : null)
			TEST_ASSERT_EQUAL(length(got), port.width * port.height, "wrong turf count for dir [dir]")
			var/i = 0
			for(var/dx in 0 to port.width - 1)
				for(var/dy in 0 to port.height - 1)
					i++
					var/rx = dx - port.dwidth
					var/ry = dy - port.dheight
					var/turf/expected = locate(origin.x + m[1] * rx + m[2] * ry, origin.y + m[3] * rx + m[4] * ry, origin.z)
					if(use_area && get_area(expected) != room)
						expected = null
					if(got[i] != expected)
						return TEST_FAIL("dir [dir], area [use_area]: tile [i] is [got[i]] instead of [expected]")

	// Тайлы за краем карты — null, длина списка не меняется.
	var/list/edge = port.return_ordered_turfs(1, 1, origin.z, NORTH)
	TEST_ASSERT_EQUAL(length(edge), port.width * port.height, "edge turf count")
	TEST_ASSERT_NULL(edge[1], "tile outside the map is not null")
	TEST_ASSERT_EQUAL(edge[port.height + 2], locate(1, 1, origin.z), "edge tile order")
