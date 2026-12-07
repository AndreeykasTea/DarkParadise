/datum/unit_test/surgery_branch_tools/Run()
	for(var/proxy_type in subtypesof(/datum/surgery_step/proxy))
		var/datum/surgery_step/proxy/proxy_step = new proxy_type
		var/list/claimed_tools = list()
		var/hand_branches = 0
		var/any_item_branches = 0

		for(var/datum/surgery/branch as anything in proxy_step.branches_init)
			var/datum/surgery_step/first_step = branch.get_surgery_step()
			hand_branches += first_step.accept_hand
			any_item_branches += first_step.accept_any_item

			for(var/tool in first_step.allowed_tools)
				if((tool in claimed_tools) && !(tool in proxy_step.overriding_tools))
					TEST_FAIL("[proxy_type] has two branches starting with [tool], which crashes the surgery when that tool is used.")
				claimed_tools += tool

			qdel(first_step)

		if(hand_branches > 1)
			TEST_FAIL("[proxy_type] has [hand_branches] branches accepting an empty hand, which crashes the surgery.")
		if(any_item_branches > 1)
			TEST_FAIL("[proxy_type] has [any_item_branches] branches accepting any item, which crashes the surgery.")

		qdel(proxy_step)

/datum/unit_test/surgery_tool_previews/Run()
	var/obj/machinery/computer/operating/computer = allocate(/obj/machinery/computer/operating)
	var/datum/surgery/organ_manipulation/organ_surgery = allocate(/datum/surgery/organ_manipulation)
	var/datum/surgery_step/proxy/manipulate_organs/organ_step = allocate(/datum/surgery_step/proxy/manipulate_organs)
	organ_surgery.step_number = organ_surgery.steps.Find(organ_step.type)

	var/list/branch_tools = list()
	for(var/list/preview as anything in computer.get_surgery_tool_previews(organ_step, organ_surgery))
		var/preview_id = preview["id"]
		TEST_ASSERT(!(preview_id in branch_tools), "Duplicate tool preview for [preview_id].")
		branch_tools[preview_id] = preview

	var/list/organ = branch_tools["/obj/item/organ/internal"]
	TEST_ASSERT_NOTNULL(organ, "The transplant branch did not list an organ.")
	TEST_ASSERT_SUBSTRING(organ["icon"], "iVBOR")
	var/list/scalpel = branch_tools["/obj/item/scalpel"]
	TEST_ASSERT_NOTNULL(scalpel, "The branch did not list a scalpel.")
	TEST_ASSERT_EQUAL(scalpel["name"], "Скальпель", "Tool names should use their Russian declension.")
	TEST_ASSERT_NOTNULL(branch_tools["/obj/item/retractor"], "The main branch did not list a retractor.")

	var/datum/surgery/embedded_removal/embedded_surgery = allocate(/datum/surgery/embedded_removal)
	var/datum/surgery_step/remove_object/hand_step = allocate(/datum/surgery_step/remove_object)
	embedded_surgery.step_number = embedded_surgery.steps.Find(hand_step.type)
	var/list/hand_tools = computer.get_surgery_tool_previews(hand_step, embedded_surgery)
	TEST_ASSERT_EQUAL(length(hand_tools), 1, "Extraction should have one empty-hand hint.")
	var/list/hand = hand_tools[1]
	TEST_ASSERT_EQUAL(hand["name"], "Рука", "The empty-hand hint was missing.")
	TEST_ASSERT_NULL(hand["icon"], "The empty-hand hint should be text-only.")

	var/datum/surgery_step/generic/cauterize/alternative_step = allocate(/datum/surgery_step/generic/cauterize)
	var/list/alternative_tools = computer.get_surgery_tool_previews(alternative_step, embedded_surgery, step_offset = 1)
	var/list/alternative_ids = list()
	for(var/list/preview as anything in alternative_tools)
		alternative_ids += preview["id"]
	TEST_ASSERT_EQUAL(length(alternative_ids), 2, "The alternative step should list only the best tools.")
	TEST_ASSERT(("/obj/item/cautery" in alternative_ids), "The alternative step did not list a cautery.")
	TEST_ASSERT(("/obj/item/scalpel/laser" in alternative_ids), "The alternative step did not list a laser scalpel.")
