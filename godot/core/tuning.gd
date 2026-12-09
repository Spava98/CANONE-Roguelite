class_name T
## Parametri di feel, porting di src/game/tuning.ts: i valori devono restare identici.
## Unità della simulazione: pixel logici (arena 480×270), tick (60 al secondo), px/s.
## La vista moltiplica le posizioni per WORLD_SCALE.

## Pixel a schermo per unità di simulazione (480×270 → 1920×1080).
const WORLD_SCALE := 4.0
const STEP := 1.0 / 60.0

# Movimento
static var player_speed := 98.0
static var player_accel := 1700.0
static var attack_move_mult := 0.25

# Dash
static var dash_speed := 320.0
static var dash_ticks := 11
static var dash_cooldown_ticks := 36
static var dash_end_speed_mult := 0.45

# Input
static var buffer_ticks := 7
static var aim_assist_deg := 28.0

# Danno e difesa
static var player_max_hp := 100
static var hurt_invuln_ticks := 50
static var combo_reset_ticks := 26

# Ritmo e Voci
static var beat_ticks := 30
static var echo_delay_beats := 2
static var echo_stagger_beats := 1
static var echo_damage_mult := 0.6
static var chord_window_ticks := 4
static var chord_damage := 22.0
static var chord_radius := 34.0

# Feel
static var hitstop_scale := 1.0
static var shake_scale := 1.0
## Intensità dei lampi (opzione di accessibilità).
static var flash_scale := 1.0
static var flash_ticks := 5
static var knockback_scale := 1.0
static var slowmo_scale := 0.3
static var slowmo_seconds := 0.35
static var master_volume := 0.6


## Valori in forma di dizionario con le chiavi della versione TS (camelCase), per i test di confronto.
static func snapshot() -> Dictionary:
	return {
		"playerSpeed": player_speed, "playerAccel": player_accel, "attackMoveMult": attack_move_mult,
		"dashSpeed": dash_speed, "dashTicks": dash_ticks, "dashCooldownTicks": dash_cooldown_ticks,
		"dashEndSpeedMult": dash_end_speed_mult, "bufferTicks": buffer_ticks, "aimAssistDeg": aim_assist_deg,
		"playerMaxHp": player_max_hp, "hurtInvulnTicks": hurt_invuln_ticks, "comboResetTicks": combo_reset_ticks,
		"beatTicks": beat_ticks, "echoDelayBeats": echo_delay_beats, "echoStaggerBeats": echo_stagger_beats,
		"echoDamageMult": echo_damage_mult, "chordWindowTicks": chord_window_ticks, "chordDamage": chord_damage,
		"chordRadius": chord_radius, "hitstopScale": hitstop_scale, "shakeScale": shake_scale,
		"flashScale": flash_scale, "flashTicks": flash_ticks, "knockbackScale": knockback_scale,
		"slowmoScale": slowmo_scale, "slowmoSeconds": slowmo_seconds, "masterVolume": master_volume,
	}
