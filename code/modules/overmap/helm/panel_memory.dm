/// Сколько настроек пульт помнит за одним человеком и какой они длины.
#define PANEL_MEMORY_KEYS 16
#define PANEL_MEMORY_KEY_LENGTH 32
#define PANEL_MEMORY_LENGTH 2048
/// Настройки с этой приставкой личные: следующему за пультом они не достаются.
#define PANEL_MEMORY_PRIVATE "draft"
/// Под этим ключом лежит последнее состояние панели — для того, кто сел за пульт впервые.
#define PANEL_MEMORY_LAST "*"

/// Память пульта: вкладки, масштаб и прочие настройки панели, пережившие закрытие окна.
/datum/panel_memory
	/// ckey → «настройка → JSON».
	var/list/saved = list()

/// Запоминает настройку. Значение — JSON, который сервер не разбирает.
/datum/panel_memory/proc/remember(mob/user, key, value)
	if(!user?.ckey || !istext(key) || !istext(value))
		return
	if(!key || length(key) > PANEL_MEMORY_KEY_LENGTH || length(value) > PANEL_MEMORY_LENGTH)
		return
	var/list/owners = findtext(key, PANEL_MEMORY_PRIVATE) == 1 ? list(user.ckey) : list(user.ckey, PANEL_MEMORY_LAST)
	for(var/owner in owners)
		var/list/settings = saved[owner]
		if(!settings)
			settings = list()
			saved[owner] = settings
		if((key in settings) || length(settings) < PANEL_MEMORY_KEYS)
			settings[key] = value

/datum/panel_memory/proc/recall(mob/user)
	return saved[user?.ckey] || saved[PANEL_MEMORY_LAST]

/obj/machinery/computer/helm
	var/datum/panel_memory/panel_memory = new

/obj/machinery/computer/helm/ui_static_data(mob/user)
	. = ..()
	.["panel_memory"] = panel_memory.recall(user)

/obj/machinery/computer/sensors
	var/datum/panel_memory/panel_memory = new

/obj/machinery/computer/sensors/ui_static_data(mob/user)
	. = ..()
	.["panel_memory"] = panel_memory.recall(user)

/obj/machinery/overmap_intercom/console
	var/datum/panel_memory/panel_memory = new

/obj/machinery/overmap_intercom/console/ui_static_data(mob/user)
	. = ..()
	.["panel_memory"] = panel_memory.recall(user)

#undef PANEL_MEMORY_KEYS
#undef PANEL_MEMORY_KEY_LENGTH
#undef PANEL_MEMORY_LENGTH
#undef PANEL_MEMORY_PRIVATE
#undef PANEL_MEMORY_LAST
