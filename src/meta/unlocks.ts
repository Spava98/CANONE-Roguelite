import { DEBUT_LADDER, LOCKED_PARTITURE, RELIC_PACKS, START_NOTES, UNLOCKS, UNLOCK_BY_ID, type UnlockDef } from '../data/unlocks';
import { RELICS } from '../data/relics';
import type { StatMod } from '../game/effects/types';
import type { Profile } from './profile';

/** Cosa comporta un insieme di sblocchi per una run. */
export interface MetaConfig {
  /** Reliquie fuori dal pool. */
  lockedRelics: Set<string>;
  /** Partiture fuori dal pool. */
  lockedPartiture: Set<string>;
  /** I Duetti possono comparire. */
  duets: boolean;
  /** Potere permanente. */
  mods: StatMod[];
  /** Note iniziali in più. */
  startNotes: number;
}

/** Configurazione senza limiti: test, simulazioni e debug giocano con tutto sbloccato. */
export function allUnlocked(): MetaConfig {
  return { lockedRelics: new Set(), lockedPartiture: new Set(), duets: true, mods: [], startNotes: 0 };
}

export function metaConfig(unlocks: readonly string[]): MetaConfig {
  const has = new Set(unlocks);
  const lockedRelics = new Set<string>();
  for (const [pack, [a, b]] of Object.entries(RELIC_PACKS)) {
    if (has.has(pack)) continue;
    for (const r of RELICS.slice(a, b)) lockedRelics.add(r.id);
  }
  const mods: StatMod[] = [];
  for (const id of has) {
    const u = UNLOCK_BY_ID[id];
    if (u?.kind === 'power' && u.mods) mods.push(...u.mods);
  }
  return {
    lockedRelics,
    lockedPartiture: has.has('partiture_extra') ? new Set() : new Set(LOCKED_PARTITURE),
    duets: has.has('boons_duetti'),
    mods,
    startNotes: has.has('start_notes') ? START_NOTES : 0,
  };
}

/** Si può comprare: non posseduto, prerequisiti presenti. */
export function available(p: Profile, u: UnlockDef): boolean {
  return !p.unlocks.includes(u.id) && (u.requires ?? []).every((r) => p.unlocks.includes(r));
}

/** Sblocchi in vendita all'Organo, dal meno caro. */
export function shopList(p: Profile): UnlockDef[] {
  return UNLOCKS.filter((u) => available(p, u)).sort((a, b) => a.cost - b.cost);
}

/** Compra uno sblocco con gli Echi; null se non si può. */
export function buyUnlock(p: Profile, id: string): Profile | null {
  const u = UNLOCK_BY_ID[id];
  if (!u || !available(p, u) || p.echi < u.cost) return null;
  return { ...p, echi: p.echi - u.cost, unlocks: [...p.unlocks, u.id] };
}

/** Gradino della scala dei debutti dopo una run: lo sblocco garantito (o null dopo la decima run). */
export function grantDebut(p: Profile): { profile: Profile; unlocked: string | null } {
  if (p.debut >= DEBUT_LADDER.length) return { profile: p, unlocked: null };
  // Il primo gradino non ancora posseduto (qualcuno può essere già stato comprato all'Organo).
  for (let i = p.debut; i < DEBUT_LADDER.length; i++) {
    const id = DEBUT_LADDER[i];
    if (!p.unlocks.includes(id)) return { profile: { ...p, debut: i + 1, unlocks: [...p.unlocks, id] }, unlocked: id };
  }
  // Tutta la scala già posseduta: si chiude con lo sblocco disponibile meno caro, se c'è.
  const extra = shopList(p)[0];
  return { profile: { ...p, debut: DEBUT_LADDER.length, unlocks: extra ? [...p.unlocks, extra.id] : p.unlocks }, unlocked: extra?.id ?? null };
}
