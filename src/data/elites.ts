/** Affisso élite: modifica un nemico normale. Nome nel font pixel: `hud.elite.<id>`. */
export interface EliteDef {
  id: string;
  color: string;
  /** Moltiplicatore di vita (oltre al raddoppio base delle élite). */
  hpMul: number;
  speedMul?: number;
  /** Le ricariche tra un attacco e l'altro durano questa frazione. I telegrafi restano uguali. */
  cooldownMul?: number;
  damageMul?: number;
  /** Rigenera lo scudo: quantità e ogni quanti tick. */
  shieldRegen?: { amount: number; every: number };
  /** Cura sé e gli alleati vicini di questa frazione della vita, ogni quanti tick. */
  heal?: { frac: number; every: number; range: number };
  onDeath?: 'split' | 'explode';
}

export const ELITE_BASE_HP = 2;
export const ELITE_NOTES_MULT = 3;

export const ELITES: EliteDef[] = [
  { id: 'corazzato', color: '#9fb0e0', hpMul: 1.4, shieldRegen: { amount: 25, every: 300 } },
  { id: 'rapido', color: '#6fd6ff', hpMul: 1.2, speedMul: 1.4, cooldownMul: 0.6 },
  { id: 'furioso', color: '#ff5a5a', hpMul: 1.4, damageMul: 1.5 },
  { id: 'gemello', color: '#c4a6ff', hpMul: 1.2, onDeath: 'split' },
  { id: 'esplosivo', color: '#ffb347', hpMul: 1.3, onDeath: 'explode' },
  { id: 'vampiro', color: '#e0566f', hpMul: 1.3, heal: { frac: 0.08, every: 120, range: 80 } },
];

export const ELITE_BY_ID: Record<string, EliteDef> = Object.fromEntries(ELITES.map((e) => [e.id, e]));
