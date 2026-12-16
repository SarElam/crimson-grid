// Crimson Grid Addition: Helios Dossiers - a single dossier and how it is scored

/**
 * A dossier on one player for the Helios Overnight Services board.
 *
 * The correct answers are copied off the target when the dossier is drawn up and never change after that,
 * so a target that changes phones or faction later does not move the answer.
 * The fingerprint comes from the target's locked manifest record, written when the character spawned.
 */
/datum/helios_dossier
	/// Number shown on the board, unique within the round
	var/id
	/// First name, the only part of the name the board shows
	var/first_name
	/// base64 png of the target's front photo from the manifest
	var/photo
	/// Weakref to the target, for logs only
	var/datum/weakref/target_ref
	/// Target's real name, for logs only
	var/target_name

	// Correct answers

	/// Normalized surname, or HELIOS_ANSWER_NONE
	var/true_surname
	/// Digits of every phone number the target owned, or an empty list
	var/list/true_phones
	/// Department typepath as text, or HELIOS_ANSWER_NONE
	var/true_faction
	/// Job typepath as text
	var/true_job
	/// Splat id, SPLAT_NONE for humans
	var/true_splat
	/// Clan, tribe or the domitor's clan typepath as text, or null when the target has none of them
	var/true_subsplat
	/// Lowercase fingerprint hash, the same string the forensics kit prints
	var/true_fingerprint
	/// Blood type name like "A+", or null for vampires
	var/true_blood

	// Shared draft, every Helios employee edits the same one

	/// Draft answers by field
	var/list/answers = list()

	// Result

	/// Set once the dossier is sent, after that nothing can change
	var/submitted = FALSE
	/// Payout to each employee, kept to show on the board
	var/payout = 0
	/// Who sent the dossier, for the board and logs
	var/submitted_by

/datum/helios_dossier/Destroy(force)
	target_ref = null
	return ..()

/**
 * Copies the answers off a target. Returns FALSE when the target cannot be put on the board,
 * like when they have no manifest record or a faction the board does not list.
 */
/datum/helios_dossier/proc/snapshot(mob/living/carbon/human/target, list/faction_options, list/job_options)
	if(!istype(target) || !target.mind)
		return FALSE

	var/datum/record/locked/locked_record = find_record(target.real_name, locked_only = TRUE)
	if(!locked_record || locked_record.mind_ref?.resolve() != target.mind || !locked_record.fingerprint)
		return FALSE
	var/datum/record/crew/crew_record = find_record(target.real_name)
	if(!crew_record)
		return FALSE

	var/list/name_parts = helios_split_name(target.real_name)
	if(!length(name_parts))
		return FALSE

	true_splat = helios_get_splat_answer(target)
	if(!true_splat)
		return FALSE

	true_faction = helios_get_faction_answer(target, faction_options)
	if(!true_faction)
		return FALSE

	// The job has to be one the board offers under that faction, or the field could not be answered
	var/datum/job/job = target.mind.assigned_role
	if(!job || !LAZYACCESS(job_options[true_faction], "[job.type]"))
		return FALSE
	true_job = "[job.type]"

	// Every vampire, garou and ghoul on the board has this field, so it cannot hint at what the target is
	switch(true_splat)
		if(SPLAT_KINDRED)
			var/datum/subsplat/clan = target.get_clan()
			if(!clan)
				return FALSE
			true_subsplat = "[clan.type]"
		if(SPLAT_GAROU)
			var/datum/subsplat/tribe = target.get_our_tribe()
			if(!tribe)
				return FALSE
			true_subsplat = "[tribe.type]"
		if(SPLAT_GHOUL)
			var/datum/subsplat/domitor_clan = helios_get_domitor_clan(target)
			if(!domitor_clan)
				return FALSE
			true_subsplat = "[domitor_clan.type]"

	first_name = name_parts[1]
	true_surname = length(name_parts) > 1 ? helios_normalize_text(jointext(name_parts.Copy(2), " ")) : HELIOS_ANSWER_NONE
	true_phones = helios_get_phone_numbers(target)

	// Vampire blood passes for AB+ in the medical records, so the board does not ask it of them
	if(true_splat != SPLAT_KINDRED)
		var/datum/blood_type/blood = target.get_bloodtype()
		if(!istype(blood, /datum/blood_type/human) || !(blood.name in GLOB.helios_dossier_blood_types))
			return FALSE
		true_blood = blood.name
	true_fingerprint = helios_fingerprint_text(locked_record.fingerprint)

	var/obj/item/photo/front_photo = crew_record.get_front_photo()
	if(istype(front_photo) && front_photo.picture && isicon(front_photo.picture.picture_image))
		photo = icon2base64(front_photo.picture.picture_image)

	target_ref = WEAKREF(target)
	target_name = target.real_name
	return TRUE

/// Returns field = TRUE/FALSE for every field that counts on this dossier.
/datum/helios_dossier/proc/check_answers()
	var/list/results = list()

	var/surname_answer = answers[HELIOS_FIELD_SURNAME]
	results[HELIOS_FIELD_SURNAME] = !isnull(surname_answer) && helios_normalize_text(surname_answer) == true_surname

	var/phone_answer = answers[HELIOS_FIELD_PHONE]
	if(phone_answer == HELIOS_ANSWER_NONE)
		results[HELIOS_FIELD_PHONE] = !length(true_phones)
	else
		var/phone_digits = helios_phone_digits(phone_answer)
		results[HELIOS_FIELD_PHONE] = !!(length(phone_digits) && (phone_digits in true_phones))

	results[HELIOS_FIELD_FACTION] = answers[HELIOS_FIELD_FACTION] == true_faction
	results[HELIOS_FIELD_JOB] = answers[HELIOS_FIELD_JOB] == true_job

	var/splat_correct = answers[HELIOS_FIELD_SPLAT] == true_splat
	results[HELIOS_FIELD_SPLAT] = splat_correct

	// Blood type counts only when the target has one the board asks for, which is everyone but vampires
	if(true_blood)
		results[HELIOS_FIELD_BLOOD] = answers[HELIOS_FIELD_BLOOD] == true_blood

	var/fingerprint_answer = answers[HELIOS_FIELD_FINGERPRINT]
	results[HELIOS_FIELD_FINGERPRINT] = !isnull(fingerprint_answer) && helios_fingerprint_text(fingerprint_answer) == true_fingerprint

	// Clan, tribe or domitor's clan only counts when the target has one, and needs the right kind of being picked too
	if(true_subsplat)
		results[HELIOS_FIELD_SUBSPLAT] = splat_correct && answers[HELIOS_FIELD_SUBSPLAT] == true_subsplat

	return results

/**
 * A paper copy of the closed dossier for the Helios filing cabinet.
 * It holds what the employees wrote, not the correct answers, so it is only as good as their work.
 */
/datum/helios_dossier/proc/make_paper()
	var/obj/item/paper/copy = new
	var/list/rows = list()
	rows += helios_paper_row("Имя", html_encode(first_name))
	rows += helios_paper_row("Фамилия", helios_paper_text(answers[HELIOS_FIELD_SURNAME], "нет фамилии"))
	rows += helios_paper_row("Телефон", helios_paper_text(answers[HELIOS_FIELD_PHONE], "нет телефона"))

	var/faction_answer = answers[HELIOS_FIELD_FACTION]
	var/faction_label = faction_answer == HELIOS_ANSWER_NONE ? "без фракции" : SShelios_dossiers.faction_options[faction_answer]
	rows += helios_paper_row("Фракция", faction_label || "—")
	rows += helios_paper_row("Должность", LAZYACCESS(SShelios_dossiers.job_options[faction_answer], answers[HELIOS_FIELD_JOB]) || "—")

	var/splat_answer = answers[HELIOS_FIELD_SPLAT]
	rows += helios_paper_row("Вид", GLOB.helios_dossier_splats[splat_answer] || "—")
	if(splat_answer != SPLAT_KINDRED)
		rows += helios_paper_row("Группа крови", answers[HELIOS_FIELD_BLOOD] || "—")
	switch(splat_answer)
		if(SPLAT_KINDRED)
			rows += helios_paper_row("Клан", SShelios_dossiers.clan_options[answers[HELIOS_FIELD_SUBSPLAT]] || "—")
		if(SPLAT_GHOUL)
			rows += helios_paper_row("Клан домитора", SShelios_dossiers.clan_options[answers[HELIOS_FIELD_SUBSPLAT]] || "—")
		if(SPLAT_GAROU)
			rows += helios_paper_row("Племя", SShelios_dossiers.tribe_options[answers[HELIOS_FIELD_SUBSPLAT]] || "—")
	rows += helios_paper_row("Отпечатки", "<span style='font-family:monospace;font-size:11px;'>[helios_paper_text(answers[HELIOS_FIELD_FINGERPRINT])]</span>")

	var/rows_text = jointext(rows, "")
	// Black and silver, like the Helios site
	var/text = {"<div style='background:#000;color:#c0c0c0;font-family:Georgia,serif;padding:18px 16px;border:1px solid #3a3a3a;text-align:center;'>
<div style='font-size:30px;color:#e8e8e8;'>&#9788;</div>
<div style='font-size:10px;letter-spacing:5px;color:#7d7d7d;'>НОЧНАЯ СЛУЖБА</div>
<div style='font-size:24px;letter-spacing:10px;color:#e6e6e6;margin:2px 0 6px;'>ГЕЛИОС</div>
<div style='font-size:11px;letter-spacing:6px;color:#8c8c8c;'>&#10022; ДОСЬЕ №[id] &#10022;</div>
<div style='height:1px;background:#4a4a4a;margin:12px 20px;'></div>
<table style='width:100%;border-collapse:collapse;text-align:left;font-size:13px;'>[rows_text]</table>
<div style='height:1px;background:#4a4a4a;margin:12px 20px;'></div>
<div style='font-size:11px;color:#7d7d7d;'>Закрыто: [round_timestamp()] &middot; Отправил: [html_encode(submitted_by)]</div>
<div style='font-size:11px;font-style:italic;color:#5a5a5a;margin-top:8px;'>Сведения внесены сотрудниками. Компания не ручается за их точность.</div>
<div style='font-size:9px;letter-spacing:4px;color:#3e3e3e;margin-top:10px;'>МЫ ЗНАЛИ, ЧТО ВЫ ПРИДЁТЕ</div>
</div>"}

	// Styles are cut from paper unless the text is marked as trusted. It is: every typed answer above is html_encode()d
	copy.add_raw_text(text, advanced_html = TRUE)
	copy.name = "досье №[id] — [first_name]"
	copy.update_appearance()
	return copy

/// One label and value row of the paper dossier
/proc/helios_paper_row(label, value)
	return "<tr><td style='padding:5px 8px 5px 0;color:#7d7d7d;font-size:11px;letter-spacing:2px;border-bottom:1px dotted #2e2e2e;width:38%;text-transform:uppercase;'>[label]</td><td style='padding:5px 0;color:#e6e6e6;border-bottom:1px dotted #2e2e2e;'>[value]</td></tr>"

/**
 * Works out what each Helios employee gets for a dossier.
 *
 * field_results: field = TRUE/FALSE, as check_answers() returns it.
 * The bonus covers every field except the clan, tribe or domitor's clan. That one is paid on its own,
 * and a wrong or empty answer there never costs the bonus.
 */
/proc/helios_dossier_reward(list/field_results)
	var/main_total = 0
	var/all_main_correct = TRUE
	for(var/field in field_results)
		if(field == HELIOS_FIELD_SUBSPLAT)
			continue
		if(field_results[field])
			main_total += helios_dossier_field_reward(field)
		else
			all_main_correct = FALSE

	if(all_main_correct && main_total)
		main_total += main_total * CONFIG_GET(number/helios_dossier_bonus_percent) / 100

	var/total = FLOOR(main_total, 1)
	if(field_results[HELIOS_FIELD_SUBSPLAT])
		total += helios_dossier_field_reward(HELIOS_FIELD_SUBSPLAT)
	return total

/// Payout for one correct field
/proc/helios_dossier_field_reward(field)
	switch(field)
		if(HELIOS_FIELD_SURNAME)
			return CONFIG_GET(number/helios_dossier_reward_surname)
		if(HELIOS_FIELD_PHONE)
			return CONFIG_GET(number/helios_dossier_reward_phone)
		if(HELIOS_FIELD_FACTION)
			return CONFIG_GET(number/helios_dossier_reward_faction)
		if(HELIOS_FIELD_JOB)
			return CONFIG_GET(number/helios_dossier_reward_job)
		if(HELIOS_FIELD_SPLAT)
			return CONFIG_GET(number/helios_dossier_reward_splat)
		if(HELIOS_FIELD_SUBSPLAT)
			return CONFIG_GET(number/helios_dossier_reward_subsplat)
		if(HELIOS_FIELD_FINGERPRINT)
			return CONFIG_GET(number/helios_dossier_reward_fingerprint)
		if(HELIOS_FIELD_BLOOD)
			return CONFIG_GET(number/helios_dossier_reward_blood)
	return 0

// Helpers

/// Splits a name into words, dropping empty ones
/proc/helios_split_name(full_name)
	var/list/name_parts = splittext(trim("[full_name]"), " ")
	name_parts -= ""
	return name_parts

/// The splat id the board expects, or null when the target is something the board does not list
/proc/helios_get_splat_answer(mob/living/target)
	var/datum/splat/primary_splat = target.get_primary_splat()
	if(!primary_splat)
		return SPLAT_NONE
	if(primary_splat.id in GLOB.helios_dossier_splats)
		return primary_splat.id
	return null

/// The department the board expects as text, HELIOS_ANSWER_NONE for citizens, or null when the board does not list it
/proc/helios_get_faction_answer(mob/living/target, list/faction_options)
	var/datum/job/job = target.mind?.assigned_role
	var/department_type = LAZYACCESS(job?.departments_list, 1)
	if(!department_type || ispath(department_type, /datum/job_department/citizen) || ispath(department_type, /datum/job_department/undefined))
		return HELIOS_ANSWER_NONE
	if(faction_options["[department_type]"])
		return "[department_type]"
	return null

/// Digits of every phone number owned by the target
/proc/helios_get_phone_numbers(mob/living/target)
	var/list/numbers = list()
	for(var/obj/item/smartphone/phone as anything in GLOB.phones_list)
		if(phone.owner_weakref?.resolve() != target)
			continue
		var/digits = helios_phone_digits(phone.sim_card?.phone_number)
		if(length(digits))
			numbers |= digits
	return numbers

/// A typed answer as it goes on paper: escaped, or a dash when empty
/proc/helios_paper_text(answer, none_text)
	if(isnull(answer) || answer == "")
		return "—"
	if(none_text && answer == HELIOS_ANSWER_NONE)
		return none_text
	return html_encode(answer)

/// Keeps only the digits of a phone number, so "415-123 4567" and "4151234567" match
/proc/helios_phone_digits(text)
	var/static/regex/not_digits = regex(@"[^0-9]", "g")
	return not_digits.Replace("[text]", "")

/// Fingerprint as the board compares it: lowercase, no spaces
/proc/helios_fingerprint_text(text)
	var/static/regex/whitespace = regex(@"\s", "g")
	return LOWER_TEXT(whitespace.Replace("[text]", ""))

/**
 * The clan of a ghoul's domitor.
 * A ghoul made in the round keeps a link to the vampire who made them.
 * A ghoul who joined from the lobby has no domitor in the world, only the clan picked in their character setup,
 * which is read only while it is still the same character.
 */
/proc/helios_get_domitor_clan(mob/living/carbon/human/target)
	var/datum/splat/vampire/ghoul/ghoul = get_ghoul_splat(target)
	if(!ghoul)
		return null
	var/mob/living/domitor = ghoul.domitor?.resolve()
	if(domitor)
		return domitor.get_clan()

	var/datum/preferences/prefs = target.client?.prefs
	if(!prefs)
		return null
	if(prefs.read_preference(/datum/preference/name/real_name) != target.real_name)
		return null
	if(!ispath(prefs.read_preference(/datum/preference/choiced/splats), /datum/splat/vampire/ghoul))
		return null
	return get_vampire_clan(prefs.read_preference(/datum/preference/choiced/subsplat/vampire_clan))

/// Text as the board compares it: trimmed, single spaces, lowercase, ё read as е
/proc/helios_normalize_text(text)
	var/static/regex/spaces = regex(@"\s+", "g")
	var/static/list/cyrillic_upper = list(
		"А" = "а", "Б" = "б", "В" = "в", "Г" = "г", "Д" = "д", "Е" = "е", "Ё" = "е", "Ж" = "ж", "З" = "з",
		"И" = "и", "Й" = "й", "К" = "к", "Л" = "л", "М" = "м", "Н" = "н", "О" = "о", "П" = "п", "Р" = "р",
		"С" = "с", "Т" = "т", "У" = "у", "Ф" = "ф", "Х" = "х", "Ц" = "ц", "Ч" = "ч", "Ш" = "ш", "Щ" = "щ",
		"Ъ" = "ъ", "Ы" = "ы", "Ь" = "ь", "Э" = "э", "Ю" = "ю", "Я" = "я", "ё" = "е",
	)
	var/normalized = spaces.Replace(trim("[text]"), " ")
	normalized = LOWER_TEXT(normalized)
	for(var/letter in cyrillic_upper)
		normalized = replacetextEx(normalized, letter, cyrillic_upper[letter])
	return normalized
