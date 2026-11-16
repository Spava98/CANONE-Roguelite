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

export interface WeaponDef {
  id: string;
  nameKey: string;
  combo: SwingDef[];
}

const deg = (d: number) => (d * Math.PI) / 180;

export const WEAPONS: Record<string, WeaponDef> = {
  diapason: {
    id: 'diapason',
    nameKey: 'weapon.diapason',
    // Cadenza a tempo (battito = 30 tick): tenendo premuto i colpi partono ai tick 0, 15, 30
    // e la combo si chiude in 60 tick, cioè 2 battiti: lo stesso ritardo della prima Voce.
    // Il concatenamento scatta al 60% del recupero (vedi player.ts).
    combo: [
      { windup: 3, active: 4, recovery: 13, range: 30, arc: deg(125), damage: 12, lunge: 130, knockback: 150, hitstop: 3, shake: 0.18 },
      { windup: 3, active: 4, recovery: 13, range: 30, arc: deg(125), damage: 12, lunge: 130, knockback: 150, hitstop: 3, shake: 0.18 },
      { windup: 6, active: 5, recovery: 31, range: 38, arc: deg(160), damage: 28, lunge: 220, knockback: 340, hitstop: 5, shake: 0.4 },
    ],
  },
};
