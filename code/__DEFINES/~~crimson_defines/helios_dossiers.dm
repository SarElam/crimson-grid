// Crimson Grid Addition: Helios Dossiers - investigation board for the Helios Overnight Services
// Used by modular_vcg/modules/helios_dossiers

// Dossier answer fields
/// First name. Only blank dossier forms ask it, the board already knows it
#define HELIOS_FIELD_NAME "name"
#define HELIOS_FIELD_SURNAME "surname"
#define HELIOS_FIELD_PHONE "phone"
#define HELIOS_FIELD_FACTION "faction"
/// Job within the faction
#define HELIOS_FIELD_JOB "job"
#define HELIOS_FIELD_SPLAT "splat"
/// Blood type. Vampires have none on the board: their blood passes as AB+ to keep the Masquerade.
#define HELIOS_FIELD_BLOOD "blood"
/// Fingerprint hash as the forensics kit prints it
#define HELIOS_FIELD_FINGERPRINT "fingerprint"
/// Clan for vampires, tribe for garou, the domitor's clan for ghouls. Paid on its own, never part of the bonus.
#define HELIOS_FIELD_SUBSPLAT "subsplat"

/// Answer value for "no faction", "no surname" and "no phone"
#define HELIOS_ANSWER_NONE "none"

/// Longest text a player may type into a dossier field
#define HELIOS_DOSSIER_MAX_TEXT 64
