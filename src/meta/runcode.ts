import { hashString } from '../engine/rng';
import { CHARACTERS } from '../data/characters';
import { ARRANGEMENTS, ARRANGEMENT_BY_ID, baseArrangement } from '../data/arrangements';
import { WEAPON_IDS, type WeaponId } from '../data/weapons';
import { UNLOCKS } from '../data/unlocks';
import { HEAT_MODS, clampHeat, heatLevel, type Heat } from '../data/contrappunto';
import { MUTATORS } from '../data/mutators';

/**
 * Codici seed condivisibili: tutto ciò che decide una run (seed, personaggio, Strumento, Arrangiamento,
 * Contrappunto e sblocchi che cambiano il pool) in una stringa breve, con impronta contro gli errori di copia.
 * Formato: `C1-<SEED>-<personaggio><Strumento><Arrangiamento>-<16 gradi>-<pool base36>[-M<mutatore>]-<impronta>`.
 */
export interface RunConfig {
  seed: string;
  character: string;
  weapon: WeaponId;
  arrangement: string;
  heat: Heat;
  /** Sblocchi che cambiano il contenuto della run (reliquie, Duetti, Partiture, potere, Note iniziali). */
  pool: string[];
  /** Mutatore della sfida settimanale. */
  mutator?: string;
}

const VERSION = 'C1';

/** Gli sblocchi che contano per riprodurre una run, in ordine fisso (un bit ciascuno). */
export const POOL_UNLOCKS: string[] = UNLOCKS.filter((u) => u.kind !== 'character' && u.kind !== 'arrangement').map((u) => u.id);

const weaponArrangements = (w: WeaponId) => ARRANGEMENTS.filter((a) => a.weapon === w).map((a) => a.id);
const check = (body: string): string => (hashString(`canone:${body}`) % 1296).toString(36).toUpperCase().padStart(2, '0');

export function encodeRun(c: RunConfig): string {
  const ci = Math.max(0, CHARACTERS.findIndex((x) => x.id === c.character));
  const wi = Math.max(0, WEAPON_IDS.indexOf(c.weapon));
  const ai = Math.max(0, weaponArrangements(c.weapon).indexOf(c.arrangement));
  const heat = HEAT_MODS.map((m) => Math.min(m.ranks, c.heat[m.id] ?? 0)).join('');
  let bits = 0;
  POOL_UNLOCKS.forEach((id, i) => {
    if (c.pool.includes(id)) bits |= 1 << i;
  });
  const mi = c.mutator ? MUTATORS.findIndex((m) => m.id === c.mutator) : -1;
  const body = `${VERSION}-${c.seed}-${ci.toString(36)}${wi}${ai}-${heat}-${bits.toString(36).toUpperCase()}${mi >= 0 ? `-M${mi.toString(36).toUpperCase()}` : ''}`;
  return `${body}-${check(body)}`;
}

/** Legge un codice; null se non è un codice valido (formato o impronta). */
export function decodeRun(text: string): RunConfig | null {
  const s = text.trim().toUpperCase().replace(/\s+/g, '');
  const m = /^(C1-([A-Z0-9]{1,16})-([0-9A-Z])(\d)(\d)-(\d{16})-([0-9A-Z]{1,4})(?:-M([0-9A-Z]))?)-([0-9A-Z]{2})$/.exec(s);
  if (!m || check(m[1]) !== m[9]) return null;
  const character = CHARACTERS[parseInt(m[3], 36)]?.id;
  const weapon = WEAPON_IDS[Number(m[4])];
  if (!character || !weapon) return null;
  const arrangement = weaponArrangements(weapon)[Number(m[5])] ?? baseArrangement(weapon);
  const heat: Heat = {};
  HEAT_MODS.forEach((h, i) => {
    heat[h.id] = Number(m[6][i]);
  });
  const bits = parseInt(m[7], 36);
  const pool = POOL_UNLOCKS.filter((_, i) => (bits >> i) & 1);
  const cfg: RunConfig = { seed: m[2], character, weapon, arrangement, heat: clampHeat(heat), pool };
  if (m[8] !== undefined) {
    const mut = MUTATORS[parseInt(m[8], 36)];
    if (!mut) return null;
    cfg.mutator = mut.id;
  }
  return cfg;
}

/** Sblocchi che servono per giocare questa configurazione. */
export function requiredUnlocks(c: RunConfig): string[] {
  const out: string[] = [];
  const ch = CHARACTERS.find((x) => x.id === c.character);
  if (ch?.unlock) out.push(ch.unlock);
  const arr = ARRANGEMENT_BY_ID[c.arrangement];
  if (arr?.unlock) out.push(arr.unlock);
  return [...out, ...c.pool];
}

/** Una run da codice vale per il profilo solo se usa contenuti già tuoi (e il Contrappunto, se è già aperto). */
export function isRanked(c: RunConfig, unlocks: readonly string[], heatOpen: boolean): boolean {
  return requiredUnlocks(c).every((u) => unlocks.includes(u)) && (heatOpen || heatLevel(c.heat) === 0);
}

/** Il pool di un profilo: gli sblocchi che cambiano il contenuto della run. */
export function poolOf(unlocks: readonly string[]): string[] {
  return POOL_UNLOCKS.filter((id) => unlocks.includes(id));
}
