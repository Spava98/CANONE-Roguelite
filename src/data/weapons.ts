/** Un colpo di una combo in mischia. Tempi in tick (60/s), angoli in radianti. */
export interface SwingDef {
  windup: number;
  active: number;
  recovery: number;
  range: number;
  arc: number;
  damage: number;
  /** Impulso in avanti all'inizio del colpo (px/s). */
  lunge: number;
  knockback: number;
  hitstop: number;
  shake: number;
}

export type WeaponId = 'diapason' | 'arco' | 'campane' | 'metronomo';
export const WEAPON_IDS: WeaponId[] = ['diapason', 'arco', 'campane', 'metronomo'];

interface WeaponBase {
  id: WeaponId;
  nameKey: string;
  descKey: string;
  color: string;
}

/** Diapason: combo in mischia a tre colpi; lo speciale è una parata, più ampia se a tempo. */
export interface DiapasonDef extends WeaponBase {
  id: 'diapason';
  combo: SwingDef[];
  parryWindow: number;
  parryBeatBonus: number;
  parryCooldown: number;
}

/** Arco: tieni premuto per caricare, rilascia per scoccare; le note restano conficcate e lo speciale le fa detonare. */
export interface ArcoDef extends WeaponBase {
  id: 'arco';
  chargeTicks: number;
  minDamage: number;
  maxDamage: number;
  minSpeed: number;
  maxSpeed: number;
  fullPierce: number;
  recovery: number;
  stuckMax: number;
  detonatePerNote: number;
  detonateCooldown: number;
  chargeMoveMult: number;
}

/** Campane: lo speciale posa una campana, l'attacco le percuote tutte insieme. */
export interface CampaneDef extends WeaponBase {
  id: 'campane';
  maxBells: number;
  placeMin: number;
  placeMax: number;
  placeCooldown: number;
  strikeWindup: number;
  strikeTotal: number;
  bellRadius: number;
  bellDamage: number;
  selfRadius: number;
  selfDamage: number;
  moveMult: number;
}

/** Metronomo: raggio tenuto che a ogni battito emette un impulso, più forte a ogni battito consecutivo. */
export interface MetronomoDef extends WeaponBase {
  id: 'metronomo';
  range: number;
  tickEvery: number;
  tickDamage: number;
  pulseDamage: number;
  pulseGrowth: number;
  maxStreak: number;
  moveMult: number;
  battutaRadius: number;
  battutaDamage: number;
  battutaCooldown: number;
}

export type WeaponDef = DiapasonDef | ArcoDef | CampaneDef | MetronomoDef;

const deg = (d: number) => (d * Math.PI) / 180;

export const WEAPONS = {
  diapason: {
    id: 'diapason', nameKey: 'weapon.diapason', descKey: 'weapon.diapason.desc', color: '#ffcf5c',
    // Cadenza a tempo (battito = 30 tick): tenendo premuto i colpi partono ai tick 0, 15, 30
    // e la combo si chiude in 60 tick, cioè 2 battiti: lo stesso ritardo della prima Voce.
    combo: [
      { windup: 3, active: 4, recovery: 13, range: 30, arc: deg(125), damage: 19, lunge: 130, knockback: 150, hitstop: 3, shake: 0.18 },
      { windup: 3, active: 4, recovery: 13, range: 30, arc: deg(125), damage: 19, lunge: 130, knockback: 150, hitstop: 3, shake: 0.18 },
      { windup: 6, active: 5, recovery: 31, range: 38, arc: deg(160), damage: 42, lunge: 220, knockback: 340, hitstop: 5, shake: 0.4 },
    ],
    parryWindow: 8,
    parryBeatBonus: 6,
    parryCooldown: 40,
  } satisfies DiapasonDef,
  arco: {
    id: 'arco', nameKey: 'weapon.arco', descKey: 'weapon.arco.desc', color: '#9dff9a',
    chargeTicks: 30, minDamage: 10, maxDamage: 48, minSpeed: 240, maxSpeed: 400, fullPierce: 2, recovery: 8,
    stuckMax: 12, detonatePerNote: 9, detonateCooldown: 30, chargeMoveMult: 0.7,
  } satisfies ArcoDef,
  campane: {
    id: 'campane', nameKey: 'weapon.campane', descKey: 'weapon.campane.desc', color: '#ffd27a',
    maxBells: 3, placeMin: 18, placeMax: 90, placeCooldown: 24, strikeWindup: 5, strikeTotal: 30,
    bellRadius: 26, bellDamage: 5, selfRadius: 24, selfDamage: 5, moveMult: 0.5,
  } satisfies CampaneDef,
  metronomo: {
    id: 'metronomo', nameKey: 'weapon.metronomo', descKey: 'weapon.metronomo.desc', color: '#6fd6ff',
    range: 120, tickEvery: 10, tickDamage: 2, pulseDamage: 7, pulseGrowth: 0.25, maxStreak: 4, moveMult: 0.45,
    battutaRadius: 40, battutaDamage: 8, battutaCooldown: 90,
  } satisfies MetronomoDef,
};
