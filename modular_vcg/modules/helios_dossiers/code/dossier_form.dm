// Crimson Grid Addition: Helios Dossiers - blank dossier forms

/**
 * A blank dossier form of the Helios Overnight Services.
 *
 * Helios employees take blank forms from their filing cabinet to answer requests from other factions.
 * It has the same fields as a dossier on the board, but nothing on it is checked or paid for:
 * it holds whatever its writer put down. Name and photo start empty, a photo from a camera attaches to it.
 * Filling it needs a pen. Once a Helios employee signs it, nobody can change it again.
 * It is a kind of paper, so photocopiers and faxes copy it with all its fields and its photo.
 */
/obj/item/paper/helios_form
	name = "dossier form"
	desc = "Бланк досье «Ночной службы Гелиос». Заполняется ручкой, фото прикрепляется снимком с фотоаппарата."
	/// Answers by field, with the same values the board uses
	var/list/answers = list()
	/// The attached photo
	var/datum/picture/photo
	/// The attached photo as base64 png, kept so the UI does not encode it on every update
	var/photo_base64
	/// Name of the Helios employee who signed the form. A signed form cannot be changed.
	var/signed_by
	/// When it was signed
	var/signed_time

/obj/item/paper/helios_form/Destroy(force)
	photo = null
	return ..()

/obj/item/paper/helios_form/update_icon_state()
	. = ..()
	if(length(answers) || photo)
		icon_state = "[initial(icon_state)]_words"

/obj/item/paper/helios_form/examine(mob/user)
	. = ..()
	if(signed_by)
		. += span_notice("Заверено подписью сотрудника «Гелиоса»: [signed_by].")
	else
		. += span_notice("Щёлкните по бланку фотографией, чтобы прикрепить фото. Заполнять его нужно с ручкой в руке.")

/obj/item/paper/helios_form/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/photo))
		var/obj/item/photo/new_photo = tool
		if(signed_by)
			to_chat(user, span_warning("Бланк уже заверен, менять его нельзя."))
			return ITEM_INTERACT_BLOCKING
		if(!new_photo.picture)
			return ITEM_INTERACT_BLOCKING
		attach_photo(new_photo.picture)
		to_chat(user, span_notice("Вы прикрепляете фото к бланку."))
		qdel(new_photo)
		return ITEM_INTERACT_SUCCESS

	// Ordinary stamps would not show on the form, it is certified by signing instead
	var/list/writing_stats = tool.get_writing_implement_details()
	if(writing_stats && writing_stats["interaction_mode"] == MODE_STAMPING)
		to_chat(user, span_warning("Бланк заверяют не штампом, а подписью сотрудника «Гелиоса»."))
		return ITEM_INTERACT_BLOCKING
	return ..()

/obj/item/paper/helios_form/item_interaction_secondary(mob/living/user, obj/item/tool, list/modifiers)
	var/list/writing_stats = tool.get_writing_implement_details()
	if(writing_stats && writing_stats["interaction_mode"] == MODE_STAMPING)
		to_chat(user, span_warning("Бланк заверяют не штампом, а подписью сотрудника «Гелиоса»."))
		return ITEM_INTERACT_BLOCKING
	return NONE

/// Copies keep every field, the photo and the signature
/obj/item/paper/helios_form/copy(paper_type = /obj/item/paper, atom/location = loc, colored = TRUE, greyscale_override = null)
	// A photocopier hands over a blank sheet of its own, the form takes its place
	if(istype(paper_type, /obj/item/paper))
		var/obj/item/paper/blank_sheet = paper_type
		location = blank_sheet.loc || location
		qdel(blank_sheet)
	var/obj/item/paper/helios_form/new_form = new(location)
	new_form.answers = answers.Copy()
	new_form.photo = photo
	new_form.photo_base64 = photo_base64
	new_form.signed_by = signed_by
	new_form.signed_time = signed_time
	new_form.name = name
	new_form.update_appearance()
	return new_form

/obj/item/paper/helios_form/proc/attach_photo(datum/picture/picture)
	photo = picture
	photo_base64 = isicon(picture.picture_image) ? icon2base64(picture.picture_image) : null
	update_appearance()
	update_static_data_for_all_viewers()

/// The name shows who the dossier is about, once it is known
/obj/item/paper/helios_form/proc/update_form_name()
	var/list/name_parts = list()
	if(answers[HELIOS_FIELD_NAME])
		name_parts += answers[HELIOS_FIELD_NAME]
	if(answers[HELIOS_FIELD_SURNAME] && answers[HELIOS_FIELD_SURNAME] != HELIOS_ANSWER_NONE)
		name_parts += answers[HELIOS_FIELD_SURNAME]
	name = length(name_parts) ? "досье — [jointext(name_parts, " ")]" : initial(name)

/// Whether this user may write on the form now: it is not signed and they hold a pen
/obj/item/paper/helios_form/proc/can_edit(mob/user)
	if(signed_by)
		return FALSE
	var/list/writing_stats = get_viewer_writing_implement_details(user)
	return writing_stats && writing_stats["interaction_mode"] == MODE_WRITING

/obj/item/paper/helios_form/ui_assets(mob/user)
	return list()

/obj/item/paper/helios_form/ui_interact(mob/user, datum/tgui/ui)
	if(!user.client)
		return
	if(resistance_flags & ON_FIRE)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "HeliosDossierForm", name)
		ui.open()

/obj/item/paper/helios_form/ui_static_data(mob/user)
	var/list/data = SShelios_dossiers.get_ui_options()
	data["photo"] = photo_base64
	return data

/obj/item/paper/helios_form/ui_data(mob/user)
	var/list/data = list()
	data["answers"] = answers
	data["can_edit"] = can_edit(user)
	data["can_sign"] = can_edit(user) && user.mind?.assigned_role?.faction == FACTION_HOS
	data["signed_by"] = signed_by
	data["signed_time"] = signed_time
	return data

/obj/item/paper/helios_form/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	var/mob/user = usr
	switch(action)
		if("set_field")
			if(!can_edit(user))
				return TRUE
			helios_set_answer(answers, params["field"], params["value"])
			update_form_name()
			update_appearance()
			return TRUE
		if("sign")
			if(!can_edit(user) || user.mind?.assigned_role?.faction != FACTION_HOS)
				return TRUE
			if(tgui_alert(user, "Заверить бланк подписью? После этого изменить его будет нельзя.", "Заверить досье", list("Заверить", "Отмена")) != "Заверить")
				return TRUE
			if(!can_edit(user))
				return TRUE
			signed_by = user.real_name
			signed_time = round_timestamp()
			log_game("[key_name(user)] signed a Helios dossier form named [name].")
			playsound(src, 'sound/items/handling/standard_stamp.ogg', 50, TRUE)
			to_chat(user, span_notice("Вы ставите подпись и печать «Гелиоса». Теперь бланк не изменить."))
			return TRUE
	return FALSE

/// Helios employees take blank forms from their filing cabinet
/obj/structure/filingcabinet/helios/examine(mob/user)
	. = ..()
	if(user.mind?.assigned_role?.faction == FACTION_HOS)
		. += span_notice("Alt+ЛКМ — взять пустой бланк досье.")

/obj/structure/filingcabinet/helios/click_alt(mob/living/user)
	if(user.mind?.assigned_role?.faction != FACTION_HOS)
		to_chat(user, span_warning("Бланки «Гелиоса» выдают только сотрудникам."))
		return CLICK_ACTION_BLOCKING
	var/obj/item/paper/helios_form/form = new(drop_location())
	user.put_in_hands(form)
	to_chat(user, span_notice("Вы достаёте из картотеки пустой бланк досье."))
	return CLICK_ACTION_SUCCESS
