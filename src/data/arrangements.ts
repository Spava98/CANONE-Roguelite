import type { Flag } from '../game/effects/types';
import { WEAPONS, type ArcoDef, type CampaneDef, type DiapasonDef, type MetronomoDef, type SwingDef, type WeaponDef, type WeaponId } from './weapons';

/**
 * Arrangiamenti: tre versioni per Strumento (quella di base e due varianti da sbloccare).
 * Una variante cambia i parametri dell'arma e può aggiungere regole (flag). Nomi: `arr.<id>.name/desc`
 * per le versioni di base, `unlock.arr_<id>.name/desc` per le varianti.
 */
export interface ArrangementDef {
  id: string;
  weapon: WeaponId;
  /** Sblocco necessario (null: versione di base). */
  unlock: string | null;
  /** Parametri dell'arma a partire da quelli di base. */
  make: (base: WeaponDef) => WeaponDef;
  flags?: Flag[];
}

const deg = (d: number) => (d * Math.PI) / 180;
const same = (b: WeaponDef): WeaponDef => b;

export const ARRANGEMENTS: ArrangementDef[] = [
  { id: 'diapason_base', weapon: 'diapason', unlock: null, make: same },
  {
    id: 'diapason_martello', weapon: 'diapason', unlock: 'arr_diapason_martello',
    // Più lento e pesante: ogni colpo arriva più tardi ma spacca di più, più largo.
    make: (b) => {
      const d = b as DiapasonDef;
      return { ...d, combo: d.combo.map((s) => ({ ...s, windup: s.windup + 3, recovery: s.recovery + 5, damage: Math.round(s.damage * 1.55), range: s.range + 6, arc: s.arc * 1.15, knockback: s.knockback * 1.3, hitstop: s.hitstop + 1, shake: s.shake * 1.3 })) };
    },
  },
  {
    id: 'diapason_doppio', weapon: 'diapason', unlock: 'arr_diapason_doppio',
    // Quattro colpi rapidissimi; la parata dura meno.
    make: (b) => {
      const d = b as DiapasonDef;
      const quick: SwingDef = { windup: 2, active: 3, recovery: 8, range: 26, arc: deg(110), damage: 9, lunge: 110, knockback: 100, hitstop: 2, shake: 0.12 };
      const last: SwingDef = { windup: 4, active: 4, recovery: 18, range: 30, arc: deg(140), damage: 20, lunge: 160, knockback: 220, hitstop: 4, shake: 0.3 };
      return { ...d, combo: [quick, quick, quick, last], parryWindow: 5 };
    },
  },
  { id: 'arco_base', weapon: 'arco', unlock: null, make: same },
  {
    id: 'arco_balestra', weapon: 'arco', unlock: 'arr_arco_balestra',
    // Niente carica: dardi rapidi e uguali.
    make: (b) => ({ ...(b as ArcoDef), chargeTicks: 6, minDamage: 13, maxDamage: 16, minSpeed: 360, maxSpeed: 380, fullPierce: 0, recovery: 9 }),
  },
  {
    id: 'arco_arpa', weapon: 'arco', unlock: 'arr_arco_arpa', flags: ['arrowSplit'],
    // Carica un po' più lunga, ma ogni freccia carica si apre in tre.
    make: (b) => ({ ...(b as ArcoDef), chargeTicks: 36, maxDamage: 40 }),
  },
  { id: 'campane_base', weapon: 'campane', unlock: null, make: same },
  {
    id: 'campane_carillon', weapon: 'campane', unlock: 'arr_campane_carillon',
    make: (b) => ({ ...(b as CampaneDef), maxBells: 5, bellDamage: 3.5, bellRadius: 20, selfDamage: 4 }),
  },
  {
    id: 'campane_campanone', weapon: 'campane', unlock: 'arr_campane_campanone',
    make: (b) => ({ ...(b as CampaneDef), maxBells: 1, bellDamage: 16, bellRadius: 40, strikeTotal: 40, placeCooldown: 40 }),
  },
  { id: 'metronomo_base', weapon: 'metronomo', unlock: null, make: same },
  {
    id: 'metronomo_pendolo', weapon: 'metronomo', unlock: 'arr_metronomo_pendolo',
    // Raggio più corto, impulsi più forti.
    make: (b) => ({ ...(b as MetronomoDef), range: 85, tickDamage: 3, pulseDamage: 9 }),
  },
  {
    id: 'metronomo_sirena', weapon: 'metronomo', unlock: 'arr_metronomo_sirena',
    // Raggio cortissimo che cresce in fretta e più a lungo.
    make: (b) => ({ ...(b as MetronomoDef), range: 65, tickDamage: 3, pulseDamage: 9, pulseGrowth: 0.8, maxStreak: 6 }),
  },
];

export const ARRANGEMENT_BY_ID: Record<string, ArrangementDef> = Object.fromEntries(ARRANGEMENTS.map((a) => [a.id, a]));

/** Versione di base di uno Strumento. */
export const baseArrangement = (w: WeaponId): string => `${w}_base`;

/** L'arma della run: parametri di base trasformati dall'Arrangiamento (che deve essere dello stesso Strumento). */
export function arrangedWeapon(weapon: WeaponId, arrangement?: string | null): WeaponDef {
  const a = arrangement ? ARRANGEMENT_BY_ID[arrangement] : undefined;
  const base = WEAPONS[weapon] as WeaponDef;
  return a && a.weapon === weapon ? a.make(base) : base;
}
