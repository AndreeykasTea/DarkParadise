#define OP_COMPUTER_COOLDOWN 60

/obj/machinery/computer/operating
	name = "operating computer"
	desc = "Высокотехнологичный медицинский компьютер, используемый для контролирования процесса хиругических операций."
	icon_keyboard = "med_key"
	icon_screen = "crew"
	circuit = /obj/item/circuitboard/operating
	light_color = LIGHT_COLOR_BLUE
	var/obj/machinery/optable/table
	var/verbose = TRUE //general speaker toggle
	var/oxyAlarm = 30 //oxy damage at which the computer will beep
	var/choice = FALSE //just for going into and out of the options menu
	var/healthAnnounce = TRUE //healther announcer toggle
	var/crit = TRUE //crit beeping toggle
	var/nextTick = OP_COMPUTER_COOLDOWN
	var/healthAlarm = 50
	var/oxy = TRUE //oxygen beeping toggle
	/// Who is on the Operating Table connected to the respective Operating Computer?
	/// Only used to see if it changed from the previous occupant. If you want any actual information
	/// about the mob - use `table.patient` instead.
	var/mob/living/carbon/currentPatient
	var/patientStatusHolder //Hold the last instance of table.patient.status. When table.patient.status no longer matches this variable, the computer should tell the doctor

/obj/machinery/computer/operating/get_ru_names()
	return alist(
		NOMINATIVE = "операционный компьютер",
		GENITIVE = "операционного компьютера",
		DATIVE = "операционному компьютеру",
		ACCUSATIVE = "операционный компьютер",
		INSTRUMENTAL = "операционным компьютером",
		PREPOSITIONAL = "операционном компьютере",
	)

/obj/machinery/computer/operating/Initialize(mapload)
	. = ..()
	for(dir in list(NORTH,EAST,SOUTH,WEST))
		table = locate(/obj/machinery/optable, get_step(src, dir))
		if(table)
			table.computer = src
			break

/obj/machinery/computer/operating/Destroy()
	if(table)
		table.computer = null
		table = null
	if(currentPatient)
		currentPatient = null
	return ..()

/obj/machinery/computer/operating/attack_ai(mob/user)
	add_fingerprint(user)
	if(stat & (BROKEN|NOPOWER))
		return
	ui_interact(user)

/obj/machinery/computer/operating/attack_hand(mob/user)
	if(..(user))
		return

	if(stat & (NOPOWER|BROKEN))
		return

	add_fingerprint(user)
	ui_interact(user)

/obj/machinery/computer/operating/ui_interact(mob/user, datum/tgui/ui = null)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "OperatingComputer", DECLENT_RU_CAP(src, NOMINATIVE))
		ui.open()

/obj/machinery/computer/operating/ui_data(mob/user)
	var/list/data = list()
	var/mob/living/carbon/occupant
	if(table)
		occupant = table.patient
	data["hasOccupant"] = occupant ? 1 : 0
	var/occupantData[0]

	if(occupant)
		occupantData["name"] = occupant.name
		occupantData["stat"] = occupant.stat
		occupantData["health"] = occupant.health
		occupantData["maxHealth"] = occupant.maxHealth
		occupantData["minHealth"] = HEALTH_THRESHOLD_DEAD
		occupantData["bruteLoss"] = occupant.getBruteLoss()
		occupantData["oxyLoss"] = occupant.getOxyLoss()
		occupantData["toxLoss"] = occupant.getToxLoss()
		occupantData["fireLoss"] = occupant.getFireLoss()
		occupantData["paralysis"] = occupant.AmountParalyzed()
		occupantData["hasBlood"] = 0
		occupantData["bodyTemperature"] = occupant.bodytemperature
		occupantData["maxTemp"] = 1000 // If you get a burning vox armalis into the sleeper, congratulations
		// Because we can put simple_animals in here, we need to do something tricky to get things working nice
		occupantData["temperatureSuitability"] = 0 // 0 is the baseline
		if(ishuman(occupant) && occupant.dna.species)
			var/datum/species/sp = occupant.dna.species
			if(occupant.bodytemperature < sp.cold_level_3)
				occupantData["temperatureSuitability"] = -3
			else if(occupant.bodytemperature < sp.cold_level_2)
				occupantData["temperatureSuitability"] = -2
			else if(occupant.bodytemperature < sp.cold_level_1)
				occupantData["temperatureSuitability"] = -1
			else if(occupant.bodytemperature > sp.heat_level_3)
				occupantData["temperatureSuitability"] = 3
			else if(occupant.bodytemperature > sp.heat_level_2)
				occupantData["temperatureSuitability"] = 2
			else if(occupant.bodytemperature > sp.heat_level_1)
				occupantData["temperatureSuitability"] = 1
		else if(isanimal(occupant))
			var/mob/living/simple_animal/silly = occupant
			var/datum/component/animal_temperature/temp = silly.GetComponent(/datum/component/animal_temperature)
			if(silly.bodytemperature < temp?.minbodytemp)
				occupantData["temperatureSuitability"] = -3
			else if(silly.bodytemperature > temp?.maxbodytemp)
				occupantData["temperatureSuitability"] = 3
		// Blast you, imperial measurement system
		occupantData["btCelsius"] = occupant.bodytemperature - T0C
		occupantData["btFaren"] = ((occupant.bodytemperature - T0C) * (9.0/5.0))+ 32

		if(ishuman(occupant) && !HAS_TRAIT(occupant, TRAIT_NO_BLOOD))
			var/mob/living/carbon/human/H = occupant
			occupantData["pulse"] = occupant.get_pulse(GETPULSE_TOOL)
			occupantData["hasBlood"] = 1
			occupantData["bloodLevel"] = round(occupant.blood_volume)
			occupantData["bloodMax"] = H.max_blood
			occupantData["bloodPercent"] = round(100*(occupant.blood_volume/H.max_blood), 0.01) //copy pasta ends here

			occupantData["bloodType"] = occupant.dna.blood_type
		if(length(occupant.surgeries))
			occupantData["inSurgery"] = 1
			occupantData["surgeries"] = list()
			for(var/datum/surgery/procedure in occupant.surgeries)
				var/datum/surgery_step/surgery_step = procedure.get_surgery_step()
				var/list/surgery_desc = list("[capitalize(surgery_step.get_step_information(procedure))]")
				var/list/alternative_tools = list()
				if(surgery_step.repeatable)
					var/datum/surgery_step/next = procedure.get_surgery_next_step()
					if(next)
						surgery_desc += " или [capitalize(next.get_step_information(procedure))]"
						alternative_tools = get_surgery_tool_previews(next, procedure, step_offset = 1)
						qdel(next)
				var/obj/item/organ/organ
				if(ishuman(occupant))
					var/mob/living/carbon/human/H = occupant
					organ = H.bodyparts_by_name[procedure.location]
				occupantData["surgeries"] += list(list(
					"bodypartName" = capitalize(organ?.declent_ru(NOMINATIVE) || procedure.location),
					"surgeryName" = capitalize(procedure.name),
					"stepName" = surgery_desc.Join(""),
					"tools" = get_surgery_tool_previews(surgery_step, procedure),
					"alternativeTools" = alternative_tools
				))
				qdel(surgery_step)

	data["occupant"] = occupantData
	data["verbose"] = verbose
	data["oxyAlarm"] = oxyAlarm
	data["choice"] = choice
	data["health"] = healthAnnounce
	data["crit"] = crit
	data["healthAlarm"] = healthAlarm
	data["oxy"] = oxy

	return data

/obj/machinery/computer/operating/proc/get_surgery_tool_previews(datum/surgery_step/step, datum/surgery/procedure, step_offset = 0)
	var/list/previews_by_id = list()
	var/datum/surgery_step/proxy/proxy_step = step
	if(istype(proxy_step))
		for(var/datum/surgery/branch as anything in proxy_step.branches_init)
			var/datum/surgery_step/branch_step = branch.get_surgery_step()
			add_surgery_tool_previews(branch_step, previews_by_id)
			qdel(branch_step)
		if(procedure.step_number + step_offset < length(procedure.steps))
			var/datum/surgery_step/next_step = procedure.get_surgery_step(step_offset + 1)
			add_surgery_tool_previews(next_step, previews_by_id)
			qdel(next_step)
	else
		add_surgery_tool_previews(step, previews_by_id)

	var/list/previews = list()
	for(var/preview_id in previews_by_id)
		previews += list(previews_by_id[preview_id])
	return previews

/obj/machinery/computer/operating/proc/add_surgery_tool_previews(datum/surgery_step/step, list/previews_by_id)
	if(step.accept_hand)
		previews_by_id["hand"] = list("id" = "hand", "name" = "Рука", "icon" = null)
	if(!length(step.allowed_tools))
		return

	var/static/list/tool_types = list(
		TOOL_BONEGEL = /obj/item/bonegel,
		TOOL_BONESET = /obj/item/bonesetter,
		TOOL_CAUTERY = /obj/item/cautery,
		TOOL_CROWBAR = /obj/item/crowbar,
		TOOL_DRILL = /obj/item/surgicaldrill,
		TOOL_FIXOVEIN = /obj/item/FixOVein,
		TOOL_HEMOSTAT = /obj/item/hemostat,
		TOOL_MULTITOOL = /obj/item/multitool,
		TOOL_RETRACTOR = /obj/item/retractor,
		TOOL_SAW = /obj/item/circular_saw,
		TOOL_SCALPEL = /obj/item/scalpel,
		TOOL_SCREWDRIVER = /obj/item/screwdriver,
		TOOL_WELDER = /obj/item/weldingtool,
		TOOL_WIRECUTTER = /obj/item/wirecutters,
		TOOL_WRENCH = /obj/item/wrench,
	)

	var/best_chance = 0
	for(var/tool_key in step.allowed_tools)
		best_chance = max(best_chance, step.allowed_tools[tool_key])

	for(var/tool_key in step.allowed_tools)
		if(step.allowed_tools[tool_key] != best_chance)
			continue
		var/obj/item/tool_type = ispath(tool_key, /obj/item) ? tool_key : tool_types[tool_key]
		if(tool_type && !previews_by_id[tool_type])
			previews_by_id[tool_type] = get_surgery_tool_preview(tool_type)

/obj/machinery/computer/operating/proc/get_surgery_tool_preview(obj/item/tool_type)
	var/static/list/preview_cache = list()
	if(preview_cache[tool_type])
		return preview_cache[tool_type]

	var/datum/universal_icon/preview_icon
	var/tool_name = tool_type::name
	if(tool_type == /obj/item/organ/internal)
		tool_name = "орган"
		preview_icon = uni_icon(tool_type::icon, "innards")
	else if(tool_type == /obj/item/organ/external)
		tool_name = "конечность"
	else
		if(tool_type != tool_type::abstract_type)
			var/obj/item/sample = new tool_type(null)
			if(!QDELETED(sample))
				tool_name = sample.declent_ru(NOMINATIVE)
				qdel(sample)
		if(tool_type::icon)
			preview_icon = get_display_icon_for(tool_type)

	var/encoded_icon
	if(preview_icon && icon_exists(preview_icon.icon_file, preview_icon.icon_state))
		encoded_icon = icon2base64(preview_icon.to_icon())

	var/list/tool_preview = list(
		"id" = "[tool_type]",
		"name" = capitalize(tool_name),
		"icon" = encoded_icon,
	)
	preview_cache[tool_type] = tool_preview
	return tool_preview

/obj/machinery/computer/operating/ui_act(action, params)
	if(..())
		return
	if(stat & (NOPOWER|BROKEN))
		return

	if((usr.contents.Find(src) || (in_range(src, usr) && isturf(src.loc))) || (issilicon(usr)))
		usr.set_machine(src)

	. = TRUE
	switch(action)
		if("verboseOn")
			verbose = TRUE
		if("verboseOff")
			verbose = FALSE
		if("healthOn")
			healthAnnounce = TRUE
		if("healthOff")
			healthAnnounce = FALSE
		if("critOn")
			crit = TRUE
		if("critOff")
			crit = FALSE
		if("oxyOn")
			oxy = TRUE
		if("oxyOff")
			oxy = FALSE
		if("oxy_adj")
			oxyAlarm = clamp(text2num(params["new"]), -100, 100)
		if("choiceOn")
			choice = TRUE
		if("choiceOff")
			choice = FALSE
		if("health_adj")
			healthAlarm = clamp(text2num(params["new"]), -100, 100)
		else
			return FALSE

/obj/machinery/computer/operating/process()
	if(!table) //Does this Operating Computer have an Operating Table connected to it?
		return
	if(!verbose) //Are the speakers on?
		return
	if(!table.patient) //Is there a patient on the table?
		currentPatient = null
		return
	var/patientStatus // Tell the computer what to say based on the status of the patient on the table.
	var/isNewPatient = (table.patient != currentPatient) //Is this a new Patient?

	if(table.patient.stat == DEAD || HAS_TRAIT(table.patient, TRAIT_FAKEDEATH))
		patientStatus = "зафиксирована смерть"
	else if(table.patient.stat == CONSCIOUS)
		patientStatus = "в сознании"
	else if(table.patient.stat == UNCONSCIOUS)
		patientStatus = "без сознания"

	if(isNewPatient)
		atom_say("Обнаружен новый пациент, загрузка показаний.", use_tts = FALSE)
		var/blood_type_msg
		if(ishuman(table.patient))
			blood_type_msg = table.patient.dna.blood_type
		else
			blood_type_msg = "\[ОШИБКА: НЕИЗВЕСТНО\]"
		atom_say("[table.patient], группа крови [blood_type_msg], [patientStatus].", use_tts = FALSE)
		SStgui.update_uis(src)
		patientStatusHolder = table.patient.stat
		currentPatient = table.patient

	if(nextTick < world.time)
		nextTick=world.time + OP_COMPUTER_COOLDOWN
		if(crit && table.patient.health <= -50)
			playsound(src.loc, 'sound/machines/defib_success.ogg', 50, FALSE)
		if(oxy && table.patient.getOxyLoss()>oxyAlarm)
			playsound(src.loc, 'sound/machines/defib_saftyoff.ogg', 50, FALSE)
		if(healthAnnounce && table.patient.health <= healthAlarm)
			atom_say("Оценка здоровья пациента: [round(table.patient.health)] %.", use_tts = FALSE)
		if(table.patient.stat != patientStatusHolder)
			atom_say("Состояние пациента: [patientStatus].", use_tts = FALSE)
			patientStatusHolder = table.patient.stat

/obj/machinery/computer/operating/old_frame
	icon = 'icons/obj/machines/computer3.dmi'
	icon_screen = "med_oldframe"
	icon_state = "frame-med"
	icon_keyboard = "kb5"

#undef OP_COMPUTER_COOLDOWN
