import type { World } from '../sim/world';
import type { BoonOption } from '../sim/types';
import type { Rng } from '../../engine/rng';
import { DISSONANCES, FUSIONS, RELICS, RELIC_BY_ID } from '../../data/relics';
import { BOONS, BOON_BY_ID, MAX_BOON_LEVEL, boonPower, type BoonRarity, type TimbroId } from '../../data/boons';
import { ECONOMY } from '../../data/economy';
import type { ActiveSource } from '../effects/bus';
import type { Modifiers } from '../effects/types';

function makeSource(id: string, kind: 'relic' | 'boon', power: number, m: Modifiers): ActiveSource {
  const reactions = m.reactions ?? [];
  return {
    id, kind, power,
    mods: m.mods ?? [],
    reactions,
    counters: reactions.map(() => 0),
    flags: m.flags ?? [],
    dashStrike: m.dashStrike ?? null,
  };
}

/** Ricostruisce le fonti attive (reliquie + doni), le regole speciali e le statistiche. */
export function rebuildSources(w: World): void {
  const sources: ActiveSource[] = [];
  for (const id of w.relics) sources.push(makeSource(id, 'relic', 1, RELIC_BY_ID[id]));
  for (const b of w.boons) sources.push(makeSource(b.id, 'boon', boonPower(b.rarity, b.level), BOON_BY_ID[b.id]));
  // Potere permanente del Sagrato: una fonte in più, sempre attiva.
  if (w.baseMods.length > 0 || w.baseFlags.length > 0) sources.push(makeSource('meta', 'relic', 1, { mods: w.baseMods, flags: w.baseFlags }));
  w.sources = sources;
  w.flags = new Set(sources.flatMap((s) => s.flags));
  w.timbri = new Set(w.boons.filter((b) => !BOON_BY_ID[b.id].duo).map((b) => BOON_BY_ID[b.id].timbro)).size;
  w.dashStrike = null;
  for (const s of sources) {
    if (s.dashStrike) w.dashStrike = { damage: s.dashStrike.damage * s.power, effects: s.dashStrike.effects, power: s.power };
  }
  w.refreshStats();
}

export { planEliteWave } from './director';

/**
 * Estrae una reliquia non posseduta. Le leggendarie diventano più probabili in profondità.
 * Con `force` la rarità è fissata (eventi, stanze élite e segrete).
 */
export function pickRelic(w: World, rng: Rng, exclude: readonly string[] = [], force?: 'common' | 'rare' | 'legendary'): string | null {
  const avail = RELICS.filter((r) => !w.relics.includes(r.id) && !exclude.includes(r.id) && !w.meta.lockedRelics.has(r.id) && (!r.weapon || r.weapon === w.weapon.id));
  if (avail.length === 0) return null;
  const W = ECONOMY.relicWeights;
  const leg = W.legendary + W.legendaryPerLayer * w.depth;
  const roll = rng.next() * (W.common + W.rare + leg);
  const rarity = force ?? (roll < W.common ? 'common' : roll < W.common + W.rare ? 'rare' : 'legendary');
  const list = avail.filter((r) => r.rarity === rarity);
  return rng.pick(list.length > 0 ? list : avail).id;
}

function rollRarity(rng: Rng, layer: number): BoonRarity {
  const B = ECONOMY.boonRarity;
  const epic = B.epic + B.epicPerLayer * layer;
  const rare = epic + B.rare + B.rarePerLayer * layer;
  const r = rng.next();
  if (r < epic) return 'epic';
  if (r < rare) return 'rare';
  return 'common';
}

/**
 * Tre doni tra cui scegliere. Un dono già posseduto ricompare come potenziamento;
 * uno nuovo in uno slot occupato indica quale dono sostituisce.
 */
export function boonOptions(w: World, timbro: TimbroId, rng: Rng): BoonOption[] {
  const cands: BoonOption[] = [];
  for (const b of BOONS) {
    if (b.duo || b.timbro !== timbro) continue;
    // La rarità si estrae sempre, così le opzioni non dipendono dall'ordine in cui si scartano.
    const rarity = rollRarity(rng, w.depth);
    const owned = w.boons.find((o) => o.id === b.id);
    if (owned) {
      if (owned.level < MAX_BOON_LEVEL) cands.push({ id: b.id, rarity: owned.rarity, level: owned.level + 1, replaces: null });
      continue;
    }
    const slotOwner = b.slot ? w.boons.find((o) => BOON_BY_ID[o.id].slot === b.slot) : undefined;
    cands.push({ id: b.id, rarity, level: 1, replaces: slotOwner ? slotOwner.id : null });
  }
  for (let i = cands.length - 1; i > 0; i--) {
    const j = rng.int(i + 1);
    [cands[i], cands[j]] = [cands[j], cands[i]];
  }
  // Spartito strappato: due sole opzioni, ma mai comuni.
  const two = w.flags.has('twoBoonOptions');
  const options = cands.slice(0, two ? 2 : 3).map((o) => (two && o.rarity === 'common' ? { ...o, rarity: 'rare' as BoonRarity } : o));

  // Duetti: se possiedi doni di entrambi i Timbri di un Duetto, a volte ne compare uno.
  const ownedTimbri = new Set(w.boons.filter((o) => !BOON_BY_ID[o.id].duo).map((o) => BOON_BY_ID[o.id].timbro));
  const duos: BoonOption[] = [];
  for (const b of BOONS) {
    if (!b.duo || !w.meta.duets || !b.duo.includes(timbro) || !ownedTimbri.has(b.duo[0]) || !ownedTimbri.has(b.duo[1])) continue;
    const owned = w.boons.find((o) => o.id === b.id);
    if (owned) {
      if (owned.level < MAX_BOON_LEVEL) duos.push({ id: b.id, rarity: 'duo', level: owned.level + 1, replaces: null });
    } else {
      duos.push({ id: b.id, rarity: 'duo', level: 1, replaces: null });
    }
  }
  const roll = rng.next();
  const pickIdx = rng.int(Math.max(1, duos.length));
  if (duos.length > 0 && options.length > 0 && roll < DUO_CHANCE) options[options.length - 1] = duos[pickIdx];
  return options;
}

/** Probabilità che un Duetto disponibile sostituisca l'ultima opzione. */
export const DUO_CHANCE = 0.4;

/** Una Dissonanza non ancora posseduta. */
export function pickDissonance(w: World, rng: Rng): string | null {
  const avail = DISSONANCES.filter((d) => !w.relics.includes(d.id));
  return avail.length > 0 ? rng.pick(avail).id : null;
}

/** Fonde le coppie di reliquie complete. Ritorna le fusioni avvenute. */
export function applyFusions(w: World): { into: string; from: [string, string] }[] {
  const done: { into: string; from: [string, string] }[] = [];
  for (const f of FUSIONS) {
    if (w.relics.includes(f.into) || !f.from.every((id) => w.relics.includes(id))) continue;
    w.relics = w.relics.filter((id) => !f.from.includes(id));
    w.relics.push(f.into);
    done.push(f);
  }
  if (done.length > 0) rebuildSources(w);
  return done;
}

export function applyBoon(w: World, opt: BoonOption): void {
  w.boonsTaken.add(opt.id);
  if (opt.replaces) w.boons = w.boons.filter((b) => b.id !== opt.replaces);
  const owned = w.boons.find((b) => b.id === opt.id);
  if (owned) {
    owned.level = opt.level;
    owned.rarity = opt.rarity;
  } else {
    w.boons.push({ id: opt.id, rarity: opt.rarity, level: opt.level });
  }
  rebuildSources(w);
}
