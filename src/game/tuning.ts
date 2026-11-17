/**
 * Parametri di feel modificabili dal vivo (pannello F1). Unità: pixel, tick (60 al secondo), px/s.
 * Tutto ciò che influenza la simulazione passa da qui, così il tuning non richiede di toccare la logica.
 */
export const T = {
  // Movimento
  playerSpeed: 98,
  playerAccel: 1700,
  attackMoveMult: 0.25,

  // Dash
  dashSpeed: 320,
  dashTicks: 11,
  dashCooldownTicks: 36,
  dashEndSpeedMult: 0.45,

  // Input
  bufferTicks: 7,
  aimAssistDeg: 28,

  // Danno e difesa
  playerMaxHp: 100,
  hurtInvulnTicks: 50,
  comboResetTicks: 26,

  // Ritmo e Voci
  beatTicks: 30,
  echoDelayBeats: 2,
  echoStaggerBeats: 1,
  echoDamageMult: 0.6,
  chordWindowTicks: 4,
  chordDamage: 22,
  chordRadius: 34,

  // Feel
  hitstopScale: 1,
  shakeScale: 1,
  /** Intensità dei lampi (opzione di accessibilità). */
  flashScale: 1,
  flashTicks: 5,
  knockbackScale: 1,
  slowmoScale: 0.3,
  slowmoSeconds: 0.35,
  masterVolume: 0.6,
};

export type TuningKey = keyof typeof T;

/** Metadati per il pannello: gruppo, minimo, massimo, passo. */
export const TUNING_META: Record<TuningKey, [group: string, min: number, max: number, step: number]> = {
  playerSpeed: ['Movimento', 40, 200, 1],
  playerAccel: ['Movimento', 200, 4000, 50],
  attackMoveMult: ['Movimento', 0, 1, 0.05],
  dashSpeed: ['Dash', 100, 600, 5],
  dashTicks: ['Dash', 4, 30, 1],
  dashCooldownTicks: ['Dash', 0, 120, 1],
  dashEndSpeedMult: ['Dash', 0, 1, 0.05],
  bufferTicks: ['Input', 0, 20, 1],
  aimAssistDeg: ['Input', 0, 90, 1],
  playerMaxHp: ['Difesa', 20, 300, 5],
  hurtInvulnTicks: ['Difesa', 0, 120, 1],
  comboResetTicks: ['Difesa', 5, 90, 1],
  beatTicks: ['Voci', 15, 60, 1],
  echoDelayBeats: ['Voci', 1, 8, 1],
  echoStaggerBeats: ['Voci', 1, 4, 1],
  echoDamageMult: ['Voci', 0, 2, 0.05],
  chordWindowTicks: ['Voci', 0, 15, 1],
  chordDamage: ['Voci', 0, 100, 1],
  chordRadius: ['Voci', 0, 100, 1],
  hitstopScale: ['Feel', 0, 3, 0.1],
  shakeScale: ['Feel', 0, 3, 0.1],
  flashScale: ['Feel', 0, 1, 0.05],
  flashTicks: ['Feel', 0, 15, 1],
  knockbackScale: ['Feel', 0, 3, 0.1],
  slowmoScale: ['Feel', 0.05, 1, 0.05],
  slowmoSeconds: ['Feel', 0, 1.5, 0.05],
  masterVolume: ['Feel', 0, 1, 0.05],
};
