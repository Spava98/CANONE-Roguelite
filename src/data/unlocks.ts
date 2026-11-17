import type { StatMod } from '../game/effects/types';

/**
 * Sblocchi del Sagrato. Si comprano all'Organo con gli Echi Perduti; i primi dieci arrivano anche gratis,
 * uno per run, dalla scala dei debutti. Nomi e descrizioni in i18n: `unlock.<id>.name` e `.desc`.
 * Si sblocca soprattutto ampiezza (oggetti nel pool, personaggi, Arrangiamenti); il potere permanente ha un tetto basso.
 */

export type UnlockKind = 'character' | 'arrangement' | 'relics' | 'boons' | 'partiture' | 'power' | 'start';

export interface UnlockDef {
  id: string;
  kind: UnlockKind;
  /** Costo in Echi Perduti. */
  cost: number;
  /** Sblocchi richiesti prima di questo. */
  requires?: string[];
  /** Potere permanente (solo `power`). */
  mods?: StatMod[];
}

export const UNLOCKS: UnlockDef[] = [
  // Personaggi (la Corifea è sempre disponibile).
  { id: 'char_solista', kind: 'character', cost: 60 },
  { id: 'char_gemella', kind: 'character', cost: 90 },
  { id: 'char_organista', kind: 'character', cost: 120 },
  { id: 'char_campanaro', kind: 'character', cost: 150, requires: ['char_organista'] },
  { id: 'char_muta', kind: 'character', cost: 200, requires: ['char_solista'] },
  // Arrangiamenti: due varianti per Strumento oltre a quello di base.
  { id: 'arr_diapason_martello', kind: 'arrangement', cost: 80 },
  { id: 'arr_diapason_doppio', kind: 'arrangement', cost: 130, requires: ['arr_diapason_martello'] },
  { id: 'arr_arco_balestra', kind: 'arrangement', cost: 80 },
  { id: 'arr_arco_arpa', kind: 'arrangement', cost: 130, requires: ['arr_arco_balestra'] },
  { id: 'arr_campane_carillon', kind: 'arrangement', cost: 80 },
  { id: 'arr_campane_campanone', kind: 'arrangement', cost: 130, requires: ['arr_campane_carillon'] },
  { id: 'arr_metronomo_pendolo', kind: 'arrangement', cost: 80 },
  { id: 'arr_metronomo_sirena', kind: 'arrangement', cost: 130, requires: ['arr_metronomo_pendolo'] },
  // Oggetti nel pool: le reliquie dei nuovi biomi, i Duetti e le Partiture avanzate.
  { id: 'relics_ottone', kind: 'relics', cost: 40 },
  { id: 'relics_biblioteca', kind: 'relics', cost: 60 },
  { id: 'relics_campanile', kind: 'relics', cost: 80 },
  { id: 'relics_rare_1', kind: 'relics', cost: 100, requires: ['relics_ottone'] },
  { id: 'relics_rare_2', kind: 'relics', cost: 120, requires: ['relics_rare_1'] },
  { id: 'relics_leggendarie', kind: 'relics', cost: 160, requires: ['relics_rare_2'] },
  { id: 'boons_duetti', kind: 'boons', cost: 90 },
  { id: 'partiture_extra', kind: 'partiture', cost: 70 },
  // Potere permanente: in tutto circa +15% (vita, danno, scatto).
  { id: 'power_hp_1', kind: 'power', cost: 50, mods: [{ stat: 'maxHp', add: 5 }] },
  { id: 'power_hp_2', kind: 'power', cost: 100, requires: ['power_hp_1'], mods: [{ stat: 'maxHp', add: 5 }] },
  { id: 'power_hp_3', kind: 'power', cost: 150, requires: ['power_hp_2'], mods: [{ stat: 'maxHp', add: 5 }] },
  { id: 'power_dmg_1', kind: 'power', cost: 60, mods: [{ stat: 'damage', mul: 1.03 }] },
  { id: 'power_dmg_2', kind: 'power', cost: 120, requires: ['power_dmg_1'], mods: [{ stat: 'damage', mul: 1.03 }] },
  { id: 'power_dmg_3', kind: 'power', cost: 180, requires: ['power_dmg_2'], mods: [{ stat: 'damage', mul: 1.03 }] },
  { id: 'power_dash', kind: 'power', cost: 100, mods: [{ stat: 'dashCooldown', mul: 0.95 }] },
  { id: 'start_notes', kind: 'start', cost: 80 },
];

export const UNLOCK_BY_ID: Record<string, UnlockDef> = Object.fromEntries(UNLOCKS.map((u) => [u.id, u]));

/**
 * Scala dei debutti: alla fine di ciascuna delle prime dieci run arriva gratis il gradino successivo
 * (se lo possiedi già, il primo successivo che non hai). Qualunque sia l'esito della run.
 */
export const DEBUT_LADDER: string[] = [
  'relics_ottone', 'char_solista', 'boons_duetti', 'arr_arco_balestra', 'relics_biblioteca',
  'char_gemella', 'arr_diapason_martello', 'partiture_extra', 'relics_campanile', 'char_organista',
];

/** Reliquie dei pacchetti (indici nell'elenco RELICS: le prime 90 sono quelle di base, le 60 di M3 sono a pacchetti). */
export const RELIC_PACKS: Record<string, [number, number]> = {
  relics_ottone: [90, 102],
  relics_biblioteca: [102, 114],
  relics_campanile: [114, 126],
  relics_rare_1: [126, 134],
  relics_rare_2: [134, 142],
  relics_leggendarie: [142, 150],
};

/** Partiture che richiedono `partiture_extra`. */
export const LOCKED_PARTITURE = ['coda', 'tremolo', 'respiro', 'pausa'];

/** Note in più all'inizio della run con `start_notes`. */
export const START_NOTES = 30;
