/datum/asset/spritesheet_batched/surgery_tools
	name = "surgery_tools"

/datum/asset/spritesheet_batched/surgery_tools/create_spritesheets()
	for(var/datum/surgery_step/step as anything in GLOB.surgery_steps)
		for(var/tool_key in step.allowed_tools)
			var/obj/item/tool_type = get_surgery_tool_type(tool_key)
			if(!tool_type || tool_type == /obj/item/organ/external || !tool_type::icon)
				continue
			var/sprite_id = path2assetID(tool_type)
			if(entries[sprite_id])
				continue
			var/datum/universal_icon/preview = tool_type == /obj/item/organ/internal ? uni_icon(tool_type::icon, "innards") : get_display_icon_for(tool_type)
			if(!preview || !icon_exists(preview.icon_file, preview.icon_state))
				continue
			insert_icon(sprite_id, preview)
