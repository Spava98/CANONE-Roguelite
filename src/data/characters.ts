import type { Flag, StatMod } from '../game/effects/types';
import type { TimbroId } from './boons';

/**
 * Personaggi giocabili, scelti al Leggio. Ognuno cambia il modo di usare le Voci, non solo i numeri.
 * Nomi e descrizioni: `unlock.char_<id>.name/desc` per quelli da sbloccare, `char.corifea.name/desc` per la Corifea.
 */
export interface CharacterDef {
  id: string;
  /** Sblocco necessario (null: sempre disponibile). */
  unlock: string | null;
  /** Tinta dello sprite (la Corifea ha i colori originali). */
  tint: string | null;
  /** Voci all'inizio della run. */
  voices: number;
  mods?: StatMod[];
  flags?: Flag[];
  /** Dono iniziale di questo Timbro e una Partitura. */
  startTimbro?: TimbroId;
  startPartitura?: boolean;
  /** Danno del rintocco che apre ogni stanza di combattimento (ferisce solo i nemici). */
  roomToll?: number;
  /** Le Voci non copiano la tua mira: puntano da sole al nemico più vicino. */
  voicesAim?: boolean;
}

export const CHARACTERS: CharacterDef[] = [
  { id: 'corifea', unlock: null, tint: null, voices: 1 },
  { id: 'solista', unlock: 'char_solista', tint: '#ff8a7a', voices: 0, mods: [{ stat: 'damage', mul: 2 }] },
  { id: 'gemella', unlock: 'char_gemella', tint: '#c4a6ff', voices: 2, mods: [{ stat: 'maxHp', add: -30 }] },
  { id: 'organista', unlock: 'char_organista', tint: '#fff27a', voices: 1, startTimbro: 'organo', startPartitura: true },
  { id: 'campanaro', unlock: 'char_campanaro', tint: '#e8c890', voices: 1, mods: [{ stat: 'maxHp', add: 25 }], roomToll: 18 },
  { id: 'muta', unlock: 'char_muta', tint: '#9be7ff', voices: 1, voicesAim: true },
];

export const CHARACTER_BY_ID: Record<string, CharacterDef> = Object.fromEntries(CHARACTERS.map((c) => [c.id, c]));
