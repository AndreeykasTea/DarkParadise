// Снабжение корабельного арсенала: боеприпасы, платы, чертежи РНД и заказы карго.
// Откуда берётся система (карго, РНД или оба пути), задано балансом.

// ——— Боеприпасы ———

/obj/item/ship_ammo/kinetic
	name = "kinetic accelerator slugs"
	desc = "Кассета тяжёлых болванок для кинетического ускорителя."
	icon_state = "box_12.7"
	color = "#c8d4ff"
	rounds = 4
	load_time = 2 SECONDS

/obj/item/ship_ammo/kinetic/get_ru_names()
	return alist(
		NOMINATIVE = "кассета болванок ускорителя",
		GENITIVE = "кассеты болванок ускорителя",
		DATIVE = "кассете болванок ускорителя",
		ACCUSATIVE = "кассету болванок ускорителя",
		INSTRUMENTAL = "кассетой болванок ускорителя",
		PREPOSITIONAL = "кассете болванок ускорителя",
	)

/obj/item/ship_ammo/rockets
	name = "ship rockets"
	desc = "Связка из шести малых неуправляемых ракет."
	icon_state = "70mm-he"
	color = "#ffb080"
	rounds = 6
	load_time = 4 SECONDS

/obj/item/ship_ammo/rockets/get_ru_names()
	return alist(
		NOMINATIVE = "связка корабельных ракет",
		GENITIVE = "связки корабельных ракет",
		DATIVE = "связке корабельных ракет",
		ACCUSATIVE = "связку корабельных ракет",
		INSTRUMENTAL = "связкой корабельных ракет",
		PREPOSITIONAL = "связке корабельных ракет",
	)

/obj/item/ship_ammo/interceptor
	name = "interceptor missiles"
	desc = "Контейнер с тремя ракетами-перехватчиками."
	icon_state = "70mm-he"
	color = "#ffe27a"
	rounds = 3
	load_time = 3 SECONDS

/obj/item/ship_ammo/interceptor/get_ru_names()
	return alist(
		NOMINATIVE = "контейнер перехватчиков",
		GENITIVE = "контейнера перехватчиков",
		DATIVE = "контейнеру перехватчиков",
		ACCUSATIVE = "контейнер перехватчиков",
		INSTRUMENTAL = "контейнером перехватчиков",
		PREPOSITIONAL = "контейнере перехватчиков",
	)

/obj/item/ship_ammo/smart_missile
	name = "smart missile"
	desc = "Ракета с бортовым ИИ. Сама наводится и уходит от ПРО."
	icon_state = "84mm-hedp"
	color = "#7dffa0"
	rounds = 1
	load_time = 5 SECONDS

/obj/item/ship_ammo/smart_missile/get_ru_names()
	return alist(
		NOMINATIVE = "ракета с ИИ",
		GENITIVE = "ракеты с ИИ",
		DATIVE = "ракете с ИИ",
		ACCUSATIVE = "ракету с ИИ",
		INSTRUMENTAL = "ракетой с ИИ",
		PREPOSITIONAL = "ракете с ИИ",
	)

/obj/item/ship_ammo/decoy
	name = "decoy pods"
	desc = "Пара капсул с голопроекторами, имитирующими корабль."
	icon_state = "40mm"
	color = "#7affff"
	rounds = 2
	load_time = 3 SECONDS

/obj/item/ship_ammo/decoy/get_ru_names()
	return alist(
		NOMINATIVE = "контейнер приманок",
		GENITIVE = "контейнера приманок",
		DATIVE = "контейнеру приманок",
		ACCUSATIVE = "контейнер приманок",
		INSTRUMENTAL = "контейнером приманок",
		PREPOSITIONAL = "контейнере приманок",
	)

/obj/item/ship_ammo/drones
	name = "micro-drone rack"
	desc = "Кассета с четырьмя микродронами-перехватчиками."
	icon_state = "ammobox_556"
	color = "#ffd870"
	rounds = 4
	load_time = 3 SECONDS

/obj/item/ship_ammo/drones/get_ru_names()
	return alist(
		NOMINATIVE = "кассета микродронов",
		GENITIVE = "кассеты микродронов",
		DATIVE = "кассете микродронов",
		ACCUSATIVE = "кассету микродронов",
		INSTRUMENTAL = "кассетой микродронов",
		PREPOSITIONAL = "кассете микродронов",
	)

// ——— Платы ———

/obj/item/circuitboard/ship_gun/plasma
	board_name = "Ship plasma cannon"
	build_path = /obj/machinery/ship_gun/energy/plasma
	req_components = list(/obj/item/stock_parts/micro_laser = 3, /obj/item/stock_parts/capacitor = 3, /obj/item/stack/sheet/mineral/plasma = 5, /obj/item/stack/sheet/plasteel = 5)

/obj/item/circuitboard/ship_gun/ion
	board_name = "Ship ion emitter"
	build_path = /obj/machinery/ship_gun/energy/ion
	req_components = list(/obj/item/stock_parts/micro_laser = 2, /obj/item/stock_parts/capacitor = 4, /obj/item/stock_parts/scanning_module = 1, /obj/item/stack/cable_coil = 10)

/obj/item/circuitboard/ship_gun/photon
	board_name = "Ship photon cannon"
	build_path = /obj/machinery/ship_gun/energy/photon
	req_components = list(/obj/item/stock_parts/micro_laser = 4, /obj/item/stock_parts/capacitor = 3, /obj/item/stack/sheet/glass = 10)

/obj/item/circuitboard/ship_gun/pulse
	board_name = "Ship pulse emitter"
	build_path = /obj/machinery/ship_gun/energy/pulse
	req_components = list(/obj/item/stock_parts/micro_laser = 4, /obj/item/stock_parts/capacitor = 4, /obj/item/stack/sheet/plasteel = 10)

/obj/item/circuitboard/ship_gun/quantum
	board_name = "Ship quantum cannon"
	build_path = /obj/machinery/ship_gun/energy/quantum
	req_components = list(/obj/item/stock_parts/micro_laser = 3, /obj/item/stock_parts/capacitor = 4, /obj/item/stock_parts/scanning_module = 3, /obj/item/stack/ore/bluespace_crystal = 1)

/obj/item/circuitboard/ship_gun/emcannon
	board_name = "Ship electromagnetic cannon"
	build_path = /obj/machinery/ship_gun/energy/emcannon
	req_components = list(/obj/item/stock_parts/capacitor = 4, /obj/item/stock_parts/micro_laser = 2, /obj/item/stack/cable_coil = 15)

/obj/item/circuitboard/ship_gun/neutron
	board_name = "Ship neutron emitter"
	build_path = /obj/machinery/ship_gun/energy/neutron
	req_components = list(/obj/item/stock_parts/micro_laser = 4, /obj/item/stock_parts/capacitor = 4, /obj/item/stock_parts/scanning_module = 4, /obj/item/stack/sheet/plasteel = 15)

/obj/item/circuitboard/ship_gun/pd_turret
	board_name = "Ship energy point defense"
	build_path = /obj/machinery/ship_gun/energy/pd_turret
	req_components = list(/obj/item/stock_parts/micro_laser = 3, /obj/item/stock_parts/capacitor = 2, /obj/item/stock_parts/scanning_module = 2)

/obj/item/circuitboard/ship_gun/gravity
	board_name = "Ship gravity cannon"
	build_path = /obj/machinery/ship_gun/heavy/gravity
	req_components = list(/obj/item/stock_parts/capacitor = 4, /obj/item/stock_parts/manipulator = 2, /obj/item/stack/sheet/plasteel = 10)

/obj/item/circuitboard/ship_gun/kinetic
	board_name = "Ship kinetic accelerator"
	build_path = /obj/machinery/ship_gun/heavy/kinetic
	req_components = list(/obj/item/stock_parts/manipulator = 3, /obj/item/stock_parts/capacitor = 2, /obj/item/stack/sheet/plasteel = 8)

/obj/item/circuitboard/ship_gun/rockets
	board_name = "Ship rocket pod"
	build_path = /obj/machinery/ship_gun/heavy/rockets
	req_components = list(/obj/item/stock_parts/manipulator = 2, /obj/item/stock_parts/matter_bin = 2, /obj/item/stack/sheet/plasteel = 8)

/obj/item/circuitboard/ship_gun/interceptor
	board_name = "Ship interceptor launcher"
	build_path = /obj/machinery/ship_gun/heavy/interceptor
	req_components = list(/obj/item/stock_parts/manipulator = 2, /obj/item/stock_parts/scanning_module = 2, /obj/item/stock_parts/matter_bin = 1, /obj/item/stack/sheet/plasteel = 5)

/obj/item/circuitboard/ship_gun/smart_missile
	board_name = "Ship smart missile launcher"
	build_path = /obj/machinery/ship_gun/heavy/smart_missile
	req_components = list(/obj/item/stock_parts/manipulator = 2, /obj/item/stock_parts/scanning_module = 3, /obj/item/stock_parts/capacitor = 2, /obj/item/stack/sheet/plasteel = 10)

/obj/item/circuitboard/ship_gun/defense_turret
	board_name = "Ship defense turret"
	build_path = /obj/machinery/ship_gun/heavy/defense_turret
	req_components = list(/obj/item/stock_parts/manipulator = 2, /obj/item/stock_parts/scanning_module = 1, /obj/item/stock_parts/matter_bin = 2, /obj/item/stack/sheet/plasteel = 5)

/obj/item/circuitboard/ship_gun/emp_burst
	board_name = "Ship EMP generator"
	build_path = /obj/machinery/ship_gun/heavy/emp_burst
	req_components = list(/obj/item/stock_parts/capacitor = 5, /obj/item/stock_parts/micro_laser = 2, /obj/item/stack/cable_coil = 20)

/obj/item/circuitboard/ship_gun/decoy
	board_name = "Ship decoy launcher"
	build_path = /obj/machinery/ship_gun/heavy/decoy
	req_components = list(/obj/item/stock_parts/manipulator = 2, /obj/item/stock_parts/scanning_module = 2, /obj/item/stack/sheet/glass = 5)

/obj/item/circuitboard/ship_drone_bay
	board_name = "Ship micro-drone bay"
	board_type = "machine"
	greyscale_colors = CIRCUIT_COLOR_SECURITY
	build_path = /obj/machinery/ship_module/drone_bay
	req_components = list(/obj/item/stock_parts/manipulator = 3, /obj/item/stock_parts/scanning_module = 2, /obj/item/stock_parts/matter_bin = 2)

/obj/item/circuitboard/ship_force_shield
	board_name = "Ship force shield projector"
	board_type = "machine"
	greyscale_colors = CIRCUIT_COLOR_SECURITY
	build_path = /obj/machinery/ship_module/force_shield
	req_components = list(/obj/item/stock_parts/capacitor = 4, /obj/item/stock_parts/micro_laser = 3, /obj/item/stack/sheet/plasteel = 8)

/obj/item/circuitboard/ship_field_booster
	board_name = "Ship field generator"
	board_type = "machine"
	greyscale_colors = CIRCUIT_COLOR_SECURITY
	build_path = /obj/machinery/ship_module/field_booster
	req_components = list(/obj/item/stock_parts/capacitor = 5, /obj/item/stock_parts/scanning_module = 1, /obj/item/stack/cable_coil = 20)

/obj/item/circuitboard/ship_grav_deflector
	board_name = "Ship gravity emitter"
	board_type = "machine"
	greyscale_colors = CIRCUIT_COLOR_SECURITY
	build_path = /obj/machinery/ship_module/grav_deflector
	req_components = list(/obj/item/stock_parts/capacitor = 4, /obj/item/stock_parts/scanning_module = 2, /obj/item/stock_parts/manipulator = 2, /obj/item/stack/sheet/plasteel = 10)

/obj/item/circuitboard/ship_defense_bay
	board_name = "Ship robotic defense complex"
	board_type = "machine"
	greyscale_colors = CIRCUIT_COLOR_SECURITY
	build_path = /obj/machinery/ship_module/defense_bay
	req_components = list(/obj/item/stock_parts/manipulator = 4, /obj/item/stock_parts/scanning_module = 2, /obj/item/stock_parts/matter_bin = 2, /obj/item/stack/sheet/plasteel = 8)

// ——— Чертежи РНД ———

/datum/design/ship_arsenal
	build_type = IMPRINTER
	materials = list(MAT_GLASS = 1000)
	category = list(CIRCUIT_IMPRINTER_CATEGORY_ENGINEERING)

/datum/design/ship_arsenal/gun_plasma
	name = "Machine Board (Ship plasma cannon)"
	desc = "Плата плазменного орудия."
	id = "ship_arsenal_gun_plasma"
	build_path = /obj/item/circuitboard/ship_gun/plasma
	req_tech = list(RESEARCH_TREE_COMBAT = 4, RESEARCH_TREE_PLASMA = 4)

/datum/design/ship_arsenal/gun_ion
	name = "Machine Board (Ship ion emitter)"
	desc = "Плата ионного излучателя."
	id = "ship_arsenal_gun_ion"
	build_path = /obj/item/circuitboard/ship_gun/ion
	req_tech = list(RESEARCH_TREE_COMBAT = 5, RESEARCH_TREE_MAGNETS = 5)

/datum/design/ship_arsenal/gun_photon
	name = "Machine Board (Ship photon cannon)"
	desc = "Плата фотонной пушки."
	id = "ship_arsenal_gun_photon"
	build_path = /obj/item/circuitboard/ship_gun/photon
	req_tech = list(RESEARCH_TREE_COMBAT = 5, RESEARCH_TREE_POWERSTORAGE = 5)

/datum/design/ship_arsenal/gun_pulse
	name = "Machine Board (Ship pulse emitter)"
	desc = "Плата импульсного излучателя."
	id = "ship_arsenal_gun_pulse"
	build_path = /obj/item/circuitboard/ship_gun/pulse
	req_tech = list(RESEARCH_TREE_COMBAT = 7, RESEARCH_TREE_POWERSTORAGE = 6)

/datum/design/ship_arsenal/gun_quantum
	name = "Machine Board (Ship quantum cannon)"
	desc = "Плата квантовой пушки."
	id = "ship_arsenal_gun_quantum"
	build_path = /obj/item/circuitboard/ship_gun/quantum
	req_tech = list(RESEARCH_TREE_COMBAT = 6, RESEARCH_TREE_BLUESPACE = 7)

/datum/design/ship_arsenal/gun_emcannon
	name = "Machine Board (Ship electromagnetic cannon)"
	desc = "Плата электромагнитной пушки."
	id = "ship_arsenal_gun_emcannon"
	build_path = /obj/item/circuitboard/ship_gun/emcannon
	req_tech = list(RESEARCH_TREE_COMBAT = 4, RESEARCH_TREE_MAGNETS = 4)

/datum/design/ship_arsenal/gun_neutron
	name = "Machine Board (Ship neutron emitter)"
	desc = "Плата нейтронного излучателя."
	id = "ship_arsenal_gun_neutron"
	build_path = /obj/item/circuitboard/ship_gun/neutron
	req_tech = list(RESEARCH_TREE_COMBAT = 8, RESEARCH_TREE_MAGNETS = 8)

/datum/design/ship_arsenal/gun_pd_turret
	name = "Machine Board (Ship energy point defense)"
	desc = "Плата энергетической турели ПРО."
	id = "ship_arsenal_gun_pd_turret"
	build_path = /obj/item/circuitboard/ship_gun/pd_turret
	req_tech = list(RESEARCH_TREE_COMBAT = 4, RESEARCH_TREE_PROGRAMMING = 4)

/datum/design/ship_arsenal/gun_kinetic
	name = "Machine Board (Ship kinetic accelerator)"
	desc = "Плата кинетического ускорителя."
	id = "ship_arsenal_gun_kinetic"
	build_path = /obj/item/circuitboard/ship_gun/kinetic
	req_tech = list(RESEARCH_TREE_COMBAT = 4, RESEARCH_TREE_ENGINEERING = 4)

/datum/design/ship_arsenal/gun_interceptor
	name = "Machine Board (Ship interceptor launcher)"
	desc = "Плата пусковой установки перехватчиков."
	id = "ship_arsenal_gun_interceptor"
	build_path = /obj/item/circuitboard/ship_gun/interceptor
	req_tech = list(RESEARCH_TREE_COMBAT = 4, RESEARCH_TREE_PROGRAMMING = 4)

/datum/design/ship_arsenal/gun_smart_missile
	name = "Machine Board (Ship smart missile launcher)"
	desc = "Плата пусковой установки ракет с ИИ."
	id = "ship_arsenal_gun_smart_missile"
	build_path = /obj/item/circuitboard/ship_gun/smart_missile
	req_tech = list(RESEARCH_TREE_COMBAT = 6, RESEARCH_TREE_PROGRAMMING = 7)

/datum/design/ship_arsenal/gun_emp
	name = "Machine Board (Ship EMP generator)"
	desc = "Плата ЭМИ-генератора."
	id = "ship_arsenal_gun_emp"
	build_path = /obj/item/circuitboard/ship_gun/emp_burst
	req_tech = list(RESEARCH_TREE_MAGNETS = 5, RESEARCH_TREE_POWERSTORAGE = 5)

/datum/design/ship_arsenal/gun_decoy
	name = "Machine Board (Ship decoy launcher)"
	desc = "Плата пусковой установки приманок."
	id = "ship_arsenal_gun_decoy"
	build_path = /obj/item/circuitboard/ship_gun/decoy
	req_tech = list(RESEARCH_TREE_PROGRAMMING = 4, RESEARCH_TREE_MAGNETS = 4)

/datum/design/ship_arsenal/drone_bay
	name = "Machine Board (Ship micro-drone bay)"
	desc = "Плата ангара микродронов."
	id = "ship_arsenal_drone_bay"
	build_path = /obj/item/circuitboard/ship_drone_bay
	req_tech = list(RESEARCH_TREE_PROGRAMMING = 4, RESEARCH_TREE_ENGINEERING = 4)

/datum/design/ship_arsenal/force_shield
	name = "Machine Board (Ship force shield projector)"
	desc = "Плата проектора силового щита."
	id = "ship_arsenal_force_shield"
	build_path = /obj/item/circuitboard/ship_force_shield
	req_tech = list(RESEARCH_TREE_MAGNETS = 5, RESEARCH_TREE_POWERSTORAGE = 5)

/datum/design/ship_arsenal/field_booster
	name = "Machine Board (Ship field generator)"
	desc = "Плата генератора защитного поля."
	id = "ship_arsenal_field_booster"
	build_path = /obj/item/circuitboard/ship_field_booster
	req_tech = list(RESEARCH_TREE_MAGNETS = 5, RESEARCH_TREE_ENGINEERING = 5)

/datum/design/ship_arsenal/grav_deflector
	name = "Machine Board (Ship gravity emitter)"
	desc = "Плата гравитационного излучателя."
	id = "ship_arsenal_grav_deflector"
	build_path = /obj/item/circuitboard/ship_grav_deflector
	req_tech = list(RESEARCH_TREE_MAGNETS = 6, RESEARCH_TREE_BLUESPACE = 4)

/datum/design/ship_arsenal/defense_bay
	name = "Machine Board (Ship robotic defense complex)"
	desc = "Плата роботизированного защитного комплекса."
	id = "ship_arsenal_defense_bay"
	build_path = /obj/item/circuitboard/ship_defense_bay
	req_tech = list(RESEARCH_TREE_PROGRAMMING = 5, RESEARCH_TREE_COMBAT = 4)

/datum/design/ship_arsenal/signal_intercept
	name = "Machine Board (Signal intercept array)"
	desc = "Плата системы перехвата сигналов."
	id = "ship_arsenal_signal_intercept"
	build_path = /obj/item/circuitboard/ship_signal_intercept
	req_tech = list(RESEARCH_TREE_PROGRAMMING = 4, RESEARCH_TREE_MAGNETS = 3)

/datum/design/ship_arsenal/gas_scoop
	name = "Machine Board (Ship gas scoop)"
	desc = "Плата газозаборника."
	id = "ship_arsenal_gas_scoop"
	build_path = /obj/item/circuitboard/ship_gas_scoop
	req_tech = list(RESEARCH_TREE_ENGINEERING = 3, RESEARCH_TREE_PLASMA = 3)

/datum/design/ship_arsenal_ammo
	build_type = PROTOLATHE
	category = list(PROTOLATHE_CATEGORY_WEAPON)

/datum/design/ship_arsenal_ammo/kinetic
	name = "Kinetic Accelerator Slugs"
	desc = "Кассета болванок для кинетического ускорителя."
	id = "ship_arsenal_ammo_kinetic"
	build_path = /obj/item/ship_ammo/kinetic
	materials = list(MAT_METAL = 6000, MAT_TITANIUM = 2000)
	req_tech = list(RESEARCH_TREE_COMBAT = 4)

/datum/design/ship_arsenal_ammo/interceptor
	name = "Interceptor Missiles"
	desc = "Контейнер ракет-перехватчиков."
	id = "ship_arsenal_ammo_interceptor"
	build_path = /obj/item/ship_ammo/interceptor
	materials = list(MAT_METAL = 5000, MAT_PLASMA = 1500, MAT_GLASS = 1000)
	req_tech = list(RESEARCH_TREE_COMBAT = 4, RESEARCH_TREE_PROGRAMMING = 4)

/datum/design/ship_arsenal_ammo/smart_missile
	name = "Smart Missile"
	desc = "Ракета с бортовым ИИ."
	id = "ship_arsenal_ammo_smart_missile"
	build_path = /obj/item/ship_ammo/smart_missile
	materials = list(MAT_METAL = 6000, MAT_PLASMA = 3000, MAT_GOLD = 1000)
	req_tech = list(RESEARCH_TREE_COMBAT = 6, RESEARCH_TREE_PROGRAMMING = 7)

/datum/design/ship_arsenal_ammo/decoy
	name = "Decoy Pods"
	desc = "Контейнер голографических приманок."
	id = "ship_arsenal_ammo_decoy"
	build_path = /obj/item/ship_ammo/decoy
	materials = list(MAT_METAL = 3000, MAT_GLASS = 2000)
	req_tech = list(RESEARCH_TREE_PROGRAMMING = 4, RESEARCH_TREE_MAGNETS = 4)

/datum/design/ship_arsenal_ammo/drones
	name = "Micro-drone Rack"
	desc = "Кассета микродронов-перехватчиков."
	id = "ship_arsenal_ammo_drones"
	build_path = /obj/item/ship_ammo/drones
	materials = list(MAT_METAL = 4000, MAT_GLASS = 1000, MAT_SILVER = 500)
	req_tech = list(RESEARCH_TREE_PROGRAMMING = 4, RESEARCH_TREE_ENGINEERING = 4)

// ——— Заказы карго ———

/datum/supply_packs/shipworks
	name = "HEADER"
	group = SUPPLY_SHIPWORKS
	containertype = /obj/structure/closet/crate/secure/gear
	access = ACCESS_SECURITY
	announce_beacons = list("Security" = list("Head of Security's Desk", "Warden", "Security"))

/datum/supply_packs/shipworks/gun_emcannon
	name = "Электромагнитная пушка"
	contains = list(
		/obj/item/circuitboard/ship_gun/emcannon,
		/obj/item/stock_parts/capacitor,
		/obj/item/stock_parts/capacitor,
		/obj/item/stock_parts/capacitor,
		/obj/item/stock_parts/capacitor,
		/obj/item/stock_parts/micro_laser,
		/obj/item/stock_parts/micro_laser,
	)
	cost = 2400
	containername = "ящик электромагнитной пушки"
	container_ru_names = alist(
		NOMINATIVE = "ящик электромагнитной пушки",
		GENITIVE = "ящика электромагнитной пушки",
		DATIVE = "ящику электромагнитной пушки",
		ACCUSATIVE = "ящик электромагнитной пушки",
		INSTRUMENTAL = "ящиком электромагнитной пушки",
		PREPOSITIONAL = "ящике электромагнитной пушки",
	)

/datum/supply_packs/shipworks/gun_gravity
	name = "Гравитационная пушка"
	contains = list(
		/obj/item/circuitboard/ship_gun/gravity,
		/obj/item/stock_parts/capacitor,
		/obj/item/stock_parts/capacitor,
		/obj/item/stock_parts/capacitor,
		/obj/item/stock_parts/capacitor,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/manipulator,
	)
	cost = 3200
	containername = "ящик гравитационной пушки"
	container_ru_names = alist(
		NOMINATIVE = "ящик гравитационной пушки",
		GENITIVE = "ящика гравитационной пушки",
		DATIVE = "ящику гравитационной пушки",
		ACCUSATIVE = "ящик гравитационной пушки",
		INSTRUMENTAL = "ящиком гравитационной пушки",
		PREPOSITIONAL = "ящике гравитационной пушки",
	)

/datum/supply_packs/shipworks/gun_kinetic
	name = "Кинетический ускоритель"
	contains = list(
		/obj/item/circuitboard/ship_gun/kinetic,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/capacitor,
		/obj/item/stock_parts/capacitor,
		/obj/item/ship_ammo/kinetic,
		/obj/item/ship_ammo/kinetic,
	)
	cost = 2200
	containername = "ящик кинетического ускорителя"
	container_ru_names = alist(
		NOMINATIVE = "ящик кинетического ускорителя",
		GENITIVE = "ящика кинетического ускорителя",
		DATIVE = "ящику кинетического ускорителя",
		ACCUSATIVE = "ящик кинетического ускорителя",
		INSTRUMENTAL = "ящиком кинетического ускорителя",
		PREPOSITIONAL = "ящике кинетического ускорителя",
	)

/datum/supply_packs/shipworks/gun_rockets
	name = "Неуправляемый ракетный комплекс"
	contains = list(
		/obj/item/circuitboard/ship_gun/rockets,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/matter_bin,
		/obj/item/stock_parts/matter_bin,
		/obj/item/ship_ammo/rockets,
		/obj/item/ship_ammo/rockets,
	)
	cost = 2600
	containername = "ящик неуправляемого ракетного комплекса"
	container_ru_names = alist(
		NOMINATIVE = "ящик неуправляемого ракетного комплекса",
		GENITIVE = "ящика неуправляемого ракетного комплекса",
		DATIVE = "ящику неуправляемого ракетного комплекса",
		ACCUSATIVE = "ящик неуправляемого ракетного комплекса",
		INSTRUMENTAL = "ящиком неуправляемого ракетного комплекса",
		PREPOSITIONAL = "ящике неуправляемого ракетного комплекса",
	)

/datum/supply_packs/shipworks/gun_defense
	name = "Оборонительная турель"
	contains = list(
		/obj/item/circuitboard/ship_gun/defense_turret,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/scanning_module,
		/obj/item/stock_parts/matter_bin,
		/obj/item/stock_parts/matter_bin,
		/obj/item/ship_ammo/autocannon,
		/obj/item/ship_ammo/autocannon,
	)
	cost = 1800
	containername = "ящик оборонительной турели"
	container_ru_names = alist(
		NOMINATIVE = "ящик оборонительной турели",
		GENITIVE = "ящика оборонительной турели",
		DATIVE = "ящику оборонительной турели",
		ACCUSATIVE = "ящик оборонительной турели",
		INSTRUMENTAL = "ящиком оборонительной турели",
		PREPOSITIONAL = "ящике оборонительной турели",
	)

/datum/supply_packs/shipworks/gun_decoy
	name = "Пусковая установка приманок"
	contains = list(
		/obj/item/circuitboard/ship_gun/decoy,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/scanning_module,
		/obj/item/stock_parts/scanning_module,
		/obj/item/ship_ammo/decoy,
		/obj/item/ship_ammo/decoy,
	)
	cost = 1500
	containername = "ящик пусковой установки приманок"
	container_ru_names = alist(
		NOMINATIVE = "ящик пусковой установки приманок",
		GENITIVE = "ящика пусковой установки приманок",
		DATIVE = "ящику пусковой установки приманок",
		ACCUSATIVE = "ящик пусковой установки приманок",
		INSTRUMENTAL = "ящиком пусковой установки приманок",
		PREPOSITIONAL = "ящике пусковой установки приманок",
	)

/datum/supply_packs/shipworks/drone_bay
	name = "Ангар микродронов"
	contains = list(
		/obj/item/circuitboard/ship_drone_bay,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/scanning_module,
		/obj/item/stock_parts/scanning_module,
		/obj/item/stock_parts/matter_bin,
		/obj/item/stock_parts/matter_bin,
		/obj/item/ship_ammo/drones,
		/obj/item/ship_ammo/drones,
	)
	cost = 2400
	containername = "ящик ангара микродронов"
	container_ru_names = alist(
		NOMINATIVE = "ящик ангара микродронов",
		GENITIVE = "ящика ангара микродронов",
		DATIVE = "ящику ангара микродронов",
		ACCUSATIVE = "ящик ангара микродронов",
		INSTRUMENTAL = "ящиком ангара микродронов",
		PREPOSITIONAL = "ящике ангара микродронов",
	)

/datum/supply_packs/shipworks/signal_intercept
	name = "Система перехвата сигналов"
	contains = list(
		/obj/item/circuitboard/ship_signal_intercept,
		/obj/item/stock_parts/scanning_module,
		/obj/item/stock_parts/scanning_module,
		/obj/item/stock_parts/micro_laser,
	)
	cost = 1800
	containername = "ящик системы перехвата сигналов"
	container_ru_names = alist(
		NOMINATIVE = "ящик системы перехвата сигналов",
		GENITIVE = "ящика системы перехвата сигналов",
		DATIVE = "ящику системы перехвата сигналов",
		ACCUSATIVE = "ящик системы перехвата сигналов",
		INSTRUMENTAL = "ящиком системы перехвата сигналов",
		PREPOSITIONAL = "ящике системы перехвата сигналов",
	)

/datum/supply_packs/shipworks/gun_laser
	name = "Корабельный лазер"
	contains = list(
		/obj/item/circuitboard/ship_gun/laser,
		/obj/item/stock_parts/micro_laser,
		/obj/item/stock_parts/micro_laser,
		/obj/item/stock_parts/micro_laser,
		/obj/item/stock_parts/micro_laser,
		/obj/item/stock_parts/capacitor,
		/obj/item/stock_parts/capacitor,
	)
	cost = 2000
	containername = "ящик корабельного лазера"
	container_ru_names = alist(
		NOMINATIVE = "ящик корабельного лазера",
		GENITIVE = "ящика корабельного лазера",
		DATIVE = "ящику корабельного лазера",
		ACCUSATIVE = "ящик корабельного лазера",
		INSTRUMENTAL = "ящиком корабельного лазера",
		PREPOSITIONAL = "ящике корабельного лазера",
	)

/datum/supply_packs/shipworks/gun_torpedo
	name = "Торпедный аппарат"
	contains = list(
		/obj/item/circuitboard/ship_gun/torpedo,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/matter_bin,
		/obj/item/stock_parts/matter_bin,
		/obj/item/ship_ammo/torpedo,
		/obj/item/ship_ammo/torpedo,
	)
	cost = 3000
	containername = "ящик торпедного аппарата"
	container_ru_names = alist(
		NOMINATIVE = "ящик торпедного аппарата",
		GENITIVE = "ящика торпедного аппарата",
		DATIVE = "ящику торпедного аппарата",
		ACCUSATIVE = "ящик торпедного аппарата",
		INSTRUMENTAL = "ящиком торпедного аппарата",
		PREPOSITIONAL = "ящике торпедного аппарата",
	)

/datum/supply_packs/shipworks/ammo_autocannon
	name = "Снаряды автопушки"
	contains = list(
		/obj/item/ship_ammo/autocannon,
		/obj/item/ship_ammo/autocannon,
		/obj/item/ship_ammo/autocannon,
		/obj/item/ship_ammo/autocannon,
	)
	cost = 600
	containername = "ящик снарядов автопушки"
	container_ru_names = alist(
		NOMINATIVE = "ящик снарядов автопушки",
		GENITIVE = "ящика снарядов автопушки",
		DATIVE = "ящику снарядов автопушки",
		ACCUSATIVE = "ящик снарядов автопушки",
		INSTRUMENTAL = "ящиком снарядов автопушки",
		PREPOSITIONAL = "ящике снарядов автопушки",
	)

/datum/supply_packs/shipworks/ammo_kinetic
	name = "Болванки кинетического ускорителя"
	contains = list(
		/obj/item/ship_ammo/kinetic,
		/obj/item/ship_ammo/kinetic,
		/obj/item/ship_ammo/kinetic,
		/obj/item/ship_ammo/kinetic,
	)
	cost = 800
	containername = "ящик болванок ускорителя"
	container_ru_names = alist(
		NOMINATIVE = "ящик болванок ускорителя",
		GENITIVE = "ящика болванок ускорителя",
		DATIVE = "ящику болванок ускорителя",
		ACCUSATIVE = "ящик болванок ускорителя",
		INSTRUMENTAL = "ящиком болванок ускорителя",
		PREPOSITIONAL = "ящике болванок ускорителя",
	)

/datum/supply_packs/shipworks/ammo_rockets
	name = "Неуправляемые корабельные ракеты"
	contains = list(
		/obj/item/ship_ammo/rockets,
		/obj/item/ship_ammo/rockets,
		/obj/item/ship_ammo/rockets,
		/obj/item/ship_ammo/rockets,
	)
	cost = 900
	containername = "ящик корабельных ракет"
	container_ru_names = alist(
		NOMINATIVE = "ящик корабельных ракет",
		GENITIVE = "ящика корабельных ракет",
		DATIVE = "ящику корабельных ракет",
		ACCUSATIVE = "ящик корабельных ракет",
		INSTRUMENTAL = "ящиком корабельных ракет",
		PREPOSITIONAL = "ящике корабельных ракет",
	)

/datum/supply_packs/shipworks/ammo_torpedo
	name = "Корабельные торпеды"
	contains = list(
		/obj/item/ship_ammo/torpedo,
		/obj/item/ship_ammo/torpedo,
		/obj/item/ship_ammo/torpedo,
	)
	cost = 1500
	containername = "ящик корабельных торпед"
	container_ru_names = alist(
		NOMINATIVE = "ящик корабельных торпед",
		GENITIVE = "ящика корабельных торпед",
		DATIVE = "ящику корабельных торпед",
		ACCUSATIVE = "ящик корабельных торпед",
		INSTRUMENTAL = "ящиком корабельных торпед",
		PREPOSITIONAL = "ящике корабельных торпед",
	)

/datum/supply_packs/shipworks/ammo_decoy
	name = "Голографические приманки"
	contains = list(
		/obj/item/ship_ammo/decoy,
		/obj/item/ship_ammo/decoy,
		/obj/item/ship_ammo/decoy,
	)
	cost = 700
	containername = "ящик голографических приманок"
	container_ru_names = alist(
		NOMINATIVE = "ящик голографических приманок",
		GENITIVE = "ящика голографических приманок",
		DATIVE = "ящику голографических приманок",
		ACCUSATIVE = "ящик голографических приманок",
		INSTRUMENTAL = "ящиком голографических приманок",
		PREPOSITIONAL = "ящике голографических приманок",
	)

/datum/supply_packs/shipworks/ammo_drones
	name = "Микродроны-перехватчики"
	contains = list(
		/obj/item/ship_ammo/drones,
		/obj/item/ship_ammo/drones,
		/obj/item/ship_ammo/drones,
	)
	cost = 900
	containername = "ящик микродронов"
	container_ru_names = alist(
		NOMINATIVE = "ящик микродронов",
		GENITIVE = "ящика микродронов",
		DATIVE = "ящику микродронов",
		ACCUSATIVE = "ящик микродронов",
		INSTRUMENTAL = "ящиком микродронов",
		PREPOSITIONAL = "ящике микродронов",
	)
