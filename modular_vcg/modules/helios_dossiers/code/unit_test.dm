// Crimson Grid Addition: Helios Dossiers - unit test
#if defined(UNIT_TESTS) || defined(SPACEMAN_DMM)

/// Fails the test when the two values differ. Local so this file does not depend on where the shared test macros are defined.
#define HELIOS_TEST_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return TEST_FAIL("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs]. [message]"); \
	} \
} while (FALSE)

/// Helios dossier payouts: the bonus covers the main fields only, the clan, tribe or domitor's clan is always paid on its own
/datum/unit_test/helios_dossier_reward

/datum/unit_test/helios_dossier_reward/Run()
	var/list/all_main_correct = list(
		HELIOS_FIELD_SURNAME = TRUE,
		HELIOS_FIELD_PHONE = TRUE,
		HELIOS_FIELD_FACTION = TRUE,
		HELIOS_FIELD_JOB = TRUE,
		HELIOS_FIELD_SPLAT = TRUE,
		HELIOS_FIELD_FINGERPRINT = TRUE,
		HELIOS_FIELD_SUBSPLAT = FALSE,
	)
	// 50 + 75 + 125 + 275 + 175 + 225 = 925, +25% = 1156.25, rounded down. A wrong clan does not cost the bonus.
	HELIOS_TEST_EQUAL(helios_dossier_reward(all_main_correct), 1156, "a fully correct vampire dossier with a wrong clan")

	var/list/with_clan = all_main_correct.Copy()
	with_clan[HELIOS_FIELD_SUBSPLAT] = TRUE
	HELIOS_TEST_EQUAL(helios_dossier_reward(with_clan), 1656, "a fully correct vampire dossier with the right clan")

	// The fingerprint is a main field now: a wrong one costs the bonus like any other
	var/list/wrong_fingerprint = with_clan.Copy()
	wrong_fingerprint[HELIOS_FIELD_FINGERPRINT] = FALSE
	HELIOS_TEST_EQUAL(helios_dossier_reward(wrong_fingerprint), 1200, "a wrong fingerprint drops the bonus but keeps the clan")

	var/list/wrong_phone = with_clan.Copy()
	wrong_phone[HELIOS_FIELD_PHONE] = FALSE
	HELIOS_TEST_EQUAL(helios_dossier_reward(wrong_phone), 1350, "one wrong main field drops the bonus but keeps the clan")

	// A human has a blood type but no clan, tribe or domitor field: 925 + 100 = 1025, +25% = 1281.25, rounded down
	var/list/human_dossier = list(
		HELIOS_FIELD_SURNAME = TRUE,
		HELIOS_FIELD_PHONE = TRUE,
		HELIOS_FIELD_FACTION = TRUE,
		HELIOS_FIELD_JOB = TRUE,
		HELIOS_FIELD_SPLAT = TRUE,
		HELIOS_FIELD_BLOOD = TRUE,
		HELIOS_FIELD_FINGERPRINT = TRUE,
	)
	HELIOS_TEST_EQUAL(helios_dossier_reward(human_dossier), 1281, "a fully correct human dossier")

	// A ghoul has both a blood type and the domitor's clan
	var/list/ghoul_dossier = human_dossier.Copy()
	ghoul_dossier[HELIOS_FIELD_SUBSPLAT] = TRUE
	HELIOS_TEST_EQUAL(helios_dossier_reward(ghoul_dossier), 1781, "a fully correct ghoul dossier")

	var/list/wrong_blood = ghoul_dossier.Copy()
	wrong_blood[HELIOS_FIELD_BLOOD] = FALSE
	HELIOS_TEST_EQUAL(helios_dossier_reward(wrong_blood), 1425, "a wrong blood type drops the bonus")

	var/list/only_clan = list(
		HELIOS_FIELD_SURNAME = FALSE,
		HELIOS_FIELD_PHONE = FALSE,
		HELIOS_FIELD_FACTION = FALSE,
		HELIOS_FIELD_JOB = FALSE,
		HELIOS_FIELD_SPLAT = FALSE,
		HELIOS_FIELD_FINGERPRINT = FALSE,
		HELIOS_FIELD_SUBSPLAT = TRUE,
	)
	HELIOS_TEST_EQUAL(helios_dossier_reward(only_clan), 500, "the clan is never multiplied by the bonus")

	HELIOS_TEST_EQUAL(helios_normalize_text("  Ёлкин  "), helios_normalize_text("елкин"), "surnames compare without case, spaces or ё")
	HELIOS_TEST_EQUAL(helios_phone_digits("415-123 4567"), "4151234567", "phone numbers compare by digits")
	HELIOS_TEST_EQUAL(helios_fingerprint_text(" AB12 cd34 "), "ab12cd34", "fingerprints compare without case or spaces")

/// Helios dossier forms: answers follow the board's rules and a copy keeps everything
/datum/unit_test/helios_dossier_form

/datum/unit_test/helios_dossier_form/Run()
	var/obj/item/paper/helios_form/form = allocate(/obj/item/paper/helios_form)
	helios_set_answer(form.answers, HELIOS_FIELD_NAME, "Марко")
	helios_set_answer(form.answers, HELIOS_FIELD_BLOOD, "A+")
	helios_set_answer(form.answers, HELIOS_FIELD_BLOOD, "Z-")
	HELIOS_TEST_EQUAL(form.answers[HELIOS_FIELD_BLOOD], "A+", "an unknown blood type is ignored")
	helios_set_answer(form.answers, HELIOS_FIELD_SPLAT, SPLAT_KINDRED)
	HELIOS_TEST_EQUAL(form.answers[HELIOS_FIELD_BLOOD], null, "picking a vampire clears the blood type")
	form.signed_by = "Доран Вейл"

	var/obj/item/paper/helios_form/form_copy = form.copy()
	HELIOS_TEST_EQUAL(form_copy.answers[HELIOS_FIELD_NAME], "Марко", "a copy keeps the answers")
	HELIOS_TEST_EQUAL(form_copy.signed_by, "Доран Вейл", "a copy keeps the signature")
	form_copy.answers[HELIOS_FIELD_NAME] = "Анна"
	HELIOS_TEST_EQUAL(form.answers[HELIOS_FIELD_NAME], "Марко", "a copy does not share answers with the original")
	qdel(form_copy)

#undef HELIOS_TEST_EQUAL

#endif
