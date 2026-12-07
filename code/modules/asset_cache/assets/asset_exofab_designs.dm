/datum/asset/spritesheet_batched/exofab_designs
	name = "exofab_designs"

/datum/asset/spritesheet_batched/exofab_designs/create_spritesheets()
	for(var/datum/design/design_path as anything in subtypesof(/datum/design))
		if(!(design_path::build_type & (MECHFAB | PODFAB)) || !ispath(design_path::build_path, /atom))
			continue

		var/atom/part_path = design_path::build_path
		var/sprite_id = path2assetID(part_path)
		if(entries[sprite_id] || !part_path::icon)
			continue

		var/datum/universal_icon/preview = get_display_icon_for(part_path)
		if(!preview || !icon_exists(preview.icon_file, preview.icon_state))
			continue

		insert_icon(sprite_id, preview)
