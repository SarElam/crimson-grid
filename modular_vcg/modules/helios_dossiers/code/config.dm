// Crimson Grid Addition: Helios Dossiers - config

/// Share of eligible players that get a dossier on the board, in percent
/datum/config_entry/number/helios_dossier_target_percent
	default = 30
	min_val = 0
	max_val = 100

/// Minutes after the round starts before the dossiers are drawn up
/datum/config_entry/number/helios_dossier_delay_minutes
	default = 10
	min_val = 0

/// Payout to every Helios employee for a correct surname
/datum/config_entry/number/helios_dossier_reward_surname
	default = 50
	min_val = 0

/// Payout to every Helios employee for a correct phone number
/datum/config_entry/number/helios_dossier_reward_phone
	default = 75
	min_val = 0

/// Payout to every Helios employee for a correct faction
/datum/config_entry/number/helios_dossier_reward_faction
	default = 125
	min_val = 0

/// Payout to every Helios employee for a correct job within the faction
/datum/config_entry/number/helios_dossier_reward_job
	default = 275
	min_val = 0

/// Payout to every Helios employee for a correct kind of being
/datum/config_entry/number/helios_dossier_reward_splat
	default = 175
	min_val = 0

/// Payout to every Helios employee for a correct clan, tribe or domitor's clan. Never part of the bonus.
/datum/config_entry/number/helios_dossier_reward_subsplat
	default = 500
	min_val = 0

/// Extra percent on the main fields when all of them are correct
/// Payout to every Helios employee for a correct blood type. Vampires do not have this field.
/datum/config_entry/number/helios_dossier_reward_blood
	default = 100
	min_val = 0

/// Payout to every Helios employee for a correct fingerprint
/datum/config_entry/number/helios_dossier_reward_fingerprint
	default = 225
	min_val = 0

/datum/config_entry/number/helios_dossier_bonus_percent
	default = 25
	min_val = 0
