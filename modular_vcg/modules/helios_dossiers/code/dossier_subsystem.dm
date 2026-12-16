// Crimson Grid Addition: Helios Dossiers - draws up the dossiers and pays for them

/// Kinds of being the board lists, splat id = label
GLOBAL_LIST_INIT(helios_dossier_splats, list(
	SPLAT_NONE = "Человек",
	SPLAT_GHOUL = "Гуль",
	SPLAT_KINFOLK = "Родич",
	SPLAT_KINDRED = "Сородич",
	SPLAT_GAROU = "Гару",
	SPLAT_CORAX = "Коракс",
))

/// Blood types the board lists
GLOBAL_LIST_INIT(helios_dossier_blood_types, list("O+", "O-", "A+", "A-", "B+", "B-", "AB+", "AB-"))

SUBSYSTEM_DEF(helios_dossiers)
	name = "Helios Dossiers"
	wait = 30 SECONDS
	runlevels = RUNLEVEL_GAME
	ss_flags = SS_NO_INIT

	/// Whether this round's dossiers have been drawn up
	var/drawn_up = FALSE
	/// All dossiers of the round, in board order
	var/list/datum/helios_dossier/dossiers = list()
	/// Departments the board lists, typepath as text = label
	var/list/faction_options = list()
	/// Jobs the board lists under each faction: faction value = list(job typepath as text = label)
	var/list/job_options = list()
	/// Vampire clans the board lists, typepath as text = label
	var/list/clan_options = list()
	/// Garou tribes the board lists, typepath as text = label
	var/list/tribe_options = list()
	/// Every dossier board in the world
	var/list/obj/structure/helios_dossier_board/boards = list()
	/// Helios filing cabinets, where closed dossiers are filed
	var/list/obj/structure/filingcabinet/helios/cabinets = list()

/datum/controller/subsystem/helios_dossiers/Recover()
	drawn_up = SShelios_dossiers.drawn_up
	dossiers = SShelios_dossiers.dossiers
	faction_options = SShelios_dossiers.faction_options
	job_options = SShelios_dossiers.job_options
	clan_options = SShelios_dossiers.clan_options
	tribe_options = SShelios_dossiers.tribe_options
	boards = SShelios_dossiers.boards
	cabinets = SShelios_dossiers.cabinets

/datum/controller/subsystem/helios_dossiers/fire(resumed)
	if(drawn_up)
		can_fire = FALSE
		return
	if(world.time - SSticker.round_start_time < CONFIG_GET(number/helios_dossier_delay_minutes) MINUTES)
		return
	draw_up()
	can_fire = FALSE

/// Picks the targets and makes their dossiers. Runs once a round.
/datum/controller/subsystem/helios_dossiers/proc/draw_up()
	if(drawn_up)
		return
	drawn_up = TRUE
	build_options()

	var/list/candidates = list()
	for(var/mob/living/carbon/human/candidate in GLOB.alive_player_list)
		if(candidate.stat == DEAD || !candidate.client || candidate.client.is_afk())
			continue
		if(!candidate.mind || candidate.mind.assigned_role?.faction == FACTION_HOS)
			continue
		candidates += candidate

	var/wanted = CEILING(length(candidates) * CONFIG_GET(number/helios_dossier_target_percent) / 100, 1)
	shuffle_inplace(candidates)
	for(var/mob/living/carbon/human/candidate as anything in candidates)
		if(length(dossiers) >= wanted)
			break
		var/datum/helios_dossier/dossier = new
		if(!dossier.snapshot(candidate, faction_options, job_options))
			qdel(dossier)
			continue
		dossier.id = length(dossiers) + 1
		dossiers += dossier

	log_game("Helios dossiers drawn up: [length(dossiers)] of [length(candidates)] eligible players.")
	update_boards(static_too = TRUE)

/// The dropdown choices and constants that the board and the blank forms send to their UI
/datum/controller/subsystem/helios_dossiers/proc/get_ui_options()
	ensure_options()
	var/list/data = list()
	data["splat_options"] = helios_options_to_ui(GLOB.helios_dossier_splats)
	var/list/blood_options = list()
	for(var/blood_name in GLOB.helios_dossier_blood_types)
		blood_options += list(list("value" = blood_name, "label" = blood_name))
	data["blood_options"] = blood_options
	data["faction_options"] = helios_options_to_ui(faction_options)
	var/list/ui_job_options = list()
	for(var/faction_key in job_options)
		ui_job_options[faction_key] = helios_options_to_ui(job_options[faction_key])
	data["job_options"] = ui_job_options
	data["clan_options"] = helios_options_to_ui(clan_options)
	data["tribe_options"] = helios_options_to_ui(tribe_options)
	data["splat_kindred"] = SPLAT_KINDRED
	data["splat_ghoul"] = SPLAT_GHOUL
	data["splat_garou"] = SPLAT_GAROU
	data["answer_none"] = HELIOS_ANSWER_NONE
	return data

/// Builds the dropdown choices if nobody has yet. Blank forms can be filled before the board draws up its dossiers.
/datum/controller/subsystem/helios_dossiers/proc/ensure_options()
	if(!length(faction_options))
		build_options()

/// Fills the dropdown choices for faction, job, clan and tribe
/datum/controller/subsystem/helios_dossiers/proc/build_options()
	faction_options = list()
	job_options = list()
	job_options[HELIOS_ANSWER_NONE] = list()
	for(var/datum/job_department/department as anything in SSjob.joinable_departments)
		if(istype(department, /datum/job_department/hos))
			continue
		// Citizens and jobs without a department go under "no faction"
		var/faction_key = HELIOS_ANSWER_NONE
		if(!istype(department, /datum/job_department/citizen) && !istype(department, /datum/job_department/undefined))
			faction_key = "[department.type]"
			faction_options[faction_key] = department_name_ru(department.department_name)
		var/list/jobs = job_options[faction_key] || list()
		for(var/datum/job/job as anything in department.department_jobs)
			jobs["[job.type]"] = job_title_ru(job.title)
		job_options[faction_key] = jobs

	clan_options = list()
	for(var/clan_type in valid_subtypesof(/datum/subsplat/vampire_clan))
		var/datum/subsplat/vampire_clan/clan = GLOB.vampire_clans[clan_type]
		if(clan)
			clan_options["[clan_type]"] = clan.get_display_name()

	tribe_options = list()
	for(var/tribe_type in valid_subtypesof(/datum/subsplat/werewolf/tribe/garou))
		var/datum/subsplat/werewolf/tribe/tribe = GLOB.fera_tribes[tribe_type]
		if(tribe)
			tribe_options["[tribe_type]"] = tribe.get_display_name()

/datum/controller/subsystem/helios_dossiers/proc/get_dossier(id)
	for(var/datum/helios_dossier/dossier as anything in dossiers)
		if("[dossier.id]" == "[id]")
			return dossier
	return null

/**
 * Sends a dossier. It locks first, so a second click or a second employee cannot send it again,
 * then pays every Helios employee.
 */
/datum/controller/subsystem/helios_dossiers/proc/submit(datum/helios_dossier/dossier, mob/user)
	if(!dossier || dossier.submitted)
		return FALSE
	dossier.submitted = TRUE
	dossier.submitted_by = user.real_name

	var/list/results = dossier.check_answers()
	dossier.payout = helios_dossier_reward(results)

	var/list/result_text = list()
	for(var/field in results)
		result_text += "[field]=[results[field] ? "ok" : "wrong"]"
	log_game("[key_name(user)] sent Helios dossier #[dossier.id] on [dossier.target_name]: [jointext(result_text, ", ")]. Payout per employee: [dossier.payout].")

	var/paid = pay_employees(dossier.payout)
	log_econ("[dossier.payout] [MONEY_NAME] were paid to [paid] Helios employees for dossier #[dossier.id].")

	file_dossier(dossier)
	update_boards()
	return TRUE

/// Puts a paper copy of a closed dossier, with the answers the employees gave, into every Helios filing cabinet
/datum/controller/subsystem/helios_dossiers/proc/file_dossier(datum/helios_dossier/dossier)
	for(var/obj/structure/filingcabinet/helios/cabinet as anything in cabinets)
		var/obj/item/paper/copy = dossier.make_paper()
		copy.forceMove(cabinet)

/// Pays every Helios employee and returns how many were paid
/datum/controller/subsystem/helios_dossiers/proc/pay_employees(amount)
	if(amount <= 0)
		return 0
	var/paid = 0
	for(var/datum/job/job as anything in SSjob.all_occupations)
		if(job.faction != FACTION_HOS)
			continue
		for(var/datum/bank_account/account as anything in SSeconomy.bank_accounts_by_job[job.type])
			account.adjust_money(amount, "Ночная служба «Гелиос»: досье")
			account.bank_card_talk("Ночная служба «Гелиос» перевела [MONEY_SYMBOL][amount] за закрытое досье. На счёте теперь [MONEY_SYMBOL][account.account_balance].")
			paid++
	return paid

/datum/controller/subsystem/helios_dossiers/proc/update_boards(static_too = FALSE)
	for(var/obj/structure/helios_dossier_board/board as anything in boards)
		board.update_appearance(UPDATE_ICON)
		if(static_too)
			board.update_static_data_for_all_viewers()
		else
			SStgui.update_uis(board)
