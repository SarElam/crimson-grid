// Crimson Grid Addition: Helios Dossiers - the board in the Helios office

/obj/structure/helios_dossier_board
	name = "dossier board"
	desc = "Пробковая доска «Ночной службы Гелиос». На ней приколоты фотографии людей, по которым компания собирает сведения."
	icon = 'modular_vcg/modules/helios_dossiers/icons/dossier_board.dmi'
	icon_state = "helios_board"
	density = FALSE
	anchored = TRUE
	max_integrity = 150

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/helios_dossier_board, 32)

/obj/structure/helios_dossier_board/Initialize(mapload)
	. = ..()
	SShelios_dossiers.boards += src
	update_appearance(UPDATE_ICON)
	if(mapload)
		find_and_mount_on_atom()

/obj/structure/helios_dossier_board/Destroy()
	SShelios_dossiers.boards -= src
	return ..()

/obj/structure/helios_dossier_board/examine(mob/user)
	. = ..()
	if(!SShelios_dossiers.drawn_up)
		. += span_notice("Доска пока пуста.")
		return
	var/open_count = 0
	for(var/datum/helios_dossier/dossier as anything in SShelios_dossiers.dossiers)
		if(!dossier.submitted)
			open_count++
	. += span_notice("Открытых досье: [open_count] из [length(SShelios_dossiers.dossiers)].")

/obj/structure/helios_dossier_board/update_overlays()
	. = ..()
	var/open_count = 0
	for(var/datum/helios_dossier/dossier as anything in SShelios_dossiers.dossiers)
		if(!dossier.submitted)
			open_count++
	// More open dossiers, more photos and string on the board
	if(open_count)
		. += "helios_notices_[clamp(open_count, 1, 5)]"

/// Only Helios employees may fill in and send dossiers, anyone may look
/obj/structure/helios_dossier_board/proc/can_edit(mob/user)
	return user?.mind?.assigned_role?.faction == FACTION_HOS

/obj/structure/helios_dossier_board/ui_state(mob/user)
	return GLOB.physical_state

/obj/structure/helios_dossier_board/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "HeliosDossierBoard", declent_ru(NOMINATIVE))
		ui.open()

/obj/structure/helios_dossier_board/ui_static_data(mob/user)
	var/list/data = SShelios_dossiers.get_ui_options()
	var/list/photos = list()
	for(var/datum/helios_dossier/dossier as anything in SShelios_dossiers.dossiers)
		photos["[dossier.id]"] = dossier.photo
	data["photos"] = photos
	return data

/obj/structure/helios_dossier_board/ui_data(mob/user)
	var/list/data = list()
	data["drawn_up"] = SShelios_dossiers.drawn_up
	data["can_edit"] = can_edit(user)
	var/list/dossiers = list()
	for(var/datum/helios_dossier/dossier as anything in SShelios_dossiers.dossiers)
		dossiers += list(list(
			"id" = dossier.id,
			"first_name" = dossier.first_name,
			"answers" = dossier.answers,
			"submitted" = dossier.submitted,
			"submitted_by" = dossier.submitted_by,
			"payout" = dossier.payout,
		))
	data["dossiers"] = dossiers
	return data

/// Turns key = label into a list the UI dropdowns take
/proc/helios_options_to_ui(list/options)
	var/list/ui_options = list()
	for(var/key in options)
		ui_options += list(list("value" = key, "label" = options[key]))
	return ui_options

/obj/structure/helios_dossier_board/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/mob/user = usr
	if(!can_edit(user))
		to_chat(user, span_warning("Заполнять досье могут только сотрудники «Гелиоса»."))
		return TRUE

	var/datum/helios_dossier/dossier = SShelios_dossiers.get_dossier(params["id"])
	if(!dossier)
		return TRUE
	if(dossier.submitted)
		to_chat(user, span_warning("Это досье уже закрыто."))
		return TRUE

	switch(action)
		if("set_field")
			helios_set_answer(dossier.answers, params["field"], params["value"])
			return TRUE
		if("submit")
			if(tgui_alert(user, "Отправить досье на [dossier.first_name]? После отправки ничего изменить нельзя.", "Закрыть дело", list("Отправить", "Отмена")) != "Отправить")
				return TRUE
			// The dossier may have been sent by someone else while the alert was open
			if(dossier.submitted || !can_edit(user) || !user.can_perform_action(src, NEED_DEXTERITY))
				return TRUE
			if(SShelios_dossiers.submit(dossier, user))
				playsound(src, 'sound/items/handling/paper_pickup.ogg', 40, TRUE)
				to_chat(user, span_notice("Дело закрыто. Каждому сотруднику «Гелиоса» перечислено [MONEY_SYMBOL][dossier.payout]."))
			return TRUE

/// Writes one answer of a dossier or a dossier form, checked against what the field allows
/proc/helios_set_answer(list/answers, field, value)
	if(isnull(value))
		answers -= field
		return
	value = trim("[value]", HELIOS_DOSSIER_MAX_TEXT)
	switch(field)
		if(HELIOS_FIELD_NAME, HELIOS_FIELD_SURNAME, HELIOS_FIELD_PHONE, HELIOS_FIELD_FINGERPRINT)
			if(!length(value))
				answers -= field
				return
			answers[field] = value
		if(HELIOS_FIELD_SPLAT)
			if(!(value in GLOB.helios_dossier_splats))
				return
			if(answers[field] != value)
				// A clan picked for a vampire or ghoul means nothing for a garou
				answers -= HELIOS_FIELD_SUBSPLAT
			// The board does not ask a vampire's blood type, so a hidden answer must not count
			if(value == SPLAT_KINDRED)
				answers -= HELIOS_FIELD_BLOOD
			answers[field] = value
		if(HELIOS_FIELD_FACTION)
			if(value != HELIOS_ANSWER_NONE && !SShelios_dossiers.faction_options[value])
				return
			if(answers[field] != value)
				// Jobs differ per faction, a job picked for another faction no longer fits
				answers -= HELIOS_FIELD_JOB
			answers[field] = value
		if(HELIOS_FIELD_JOB)
			var/faction_answer = answers[HELIOS_FIELD_FACTION]
			if(!faction_answer || !LAZYACCESS(SShelios_dossiers.job_options[faction_answer], value))
				return
			answers[field] = value
		if(HELIOS_FIELD_SUBSPLAT)
			if(!SShelios_dossiers.clan_options[value] && !SShelios_dossiers.tribe_options[value])
				return
			answers[field] = value
		if(HELIOS_FIELD_BLOOD)
			if(!(value in GLOB.helios_dossier_blood_types))
				return
			answers[field] = value

/// The Helios filing cabinet. It starts empty and every dossier the board closes is filed here.
/obj/structure/filingcabinet/helios
	desc = "Картотека «Ночной службы Гелиос». Сюда подшивают закрытые досье."

/obj/structure/filingcabinet/helios/Initialize(mapload)
	. = ..()
	SShelios_dossiers.cabinets += src

/obj/structure/filingcabinet/helios/Destroy()
	SShelios_dossiers.cabinets -= src
	return ..()
