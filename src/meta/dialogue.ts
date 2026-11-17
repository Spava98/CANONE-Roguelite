import { CONVERSATIONS, type Conversation, type DialogueCond } from '../data/dialogue';
import type { Profile } from './profile';
import { LORE } from '../data/lore';

/** Vero se il profilo soddisfa tutte le condizioni presenti. */
export function condHolds(c: DialogueCond | undefined, p: Profile): boolean {
  if (!c) return true;
  const last = p.history[0];
  if (c.minRuns !== undefined && p.runs < c.minRuns) return false;
  if (c.maxRuns !== undefined && p.runs > c.maxRuns) return false;
  if (c.minWins !== undefined && p.wins < c.minWins) return false;
  if (c.lastOutcome !== undefined && last?.outcome !== c.lastOutcome) return false;
  if (c.lastKilledBy !== undefined && (last?.outcome !== 'dead' || last.killedBy !== c.lastKilledBy)) return false;
  if (c.killedBy !== undefined && !p.killedBy[c.killedBy]) return false;
  if (c.bossKilled !== undefined && !p.bossKills[c.bossKilled]) return false;
  if (c.seenBiome !== undefined && !p.seen.biomes.includes(c.seenBiome)) return false;
  if (c.weaponUsed !== undefined && !p.weaponRuns[c.weaponUsed]) return false;
  if (c.unlock !== undefined && !p.unlocks.includes(c.unlock)) return false;
  if (c.after !== undefined && !p.dialogue.seen.includes(c.after)) return false;
  return true;
}

/**
 * La conversazione che un personaggio fa adesso: la più importante tra quelle valide e non ancora dette
 * (a parità di priorità, la prima nell'elenco); se non ce ne sono, una battuta di riserva.
 */
export function pickConversation(npc: string, p: Profile): Conversation | null {
  let best: Conversation | null = null;
  for (const c of CONVERSATIONS) {
    if (c.npc !== npc) continue;
    if (c.once && p.dialogue.seen.includes(c.id)) continue;
    if (!condHolds(c.when, p)) continue;
    if (!best || c.priority > best.priority) best = c;
  }
  return best;
}

/** Segna una conversazione come ascoltata (nuovo profilo). */
export function markHeard(p: Profile, id: string): Profile {
  if (p.dialogue.seen.includes(id)) return p;
  return { ...p, dialogue: { ...p.dialogue, seen: [...p.dialogue.seen, id] } };
}

/** Frammenti di lore nuovi dopo una run: quelli la cui condizione ora è vera. */
export function grantLore(p: Profile): { profile: Profile; found: string[] } {
  const found = LORE.filter((l) => !p.seen.lore.includes(l.id) && condHolds(l.when, p)).map((l) => l.id);
  if (found.length === 0) return { profile: p, found };
  return { profile: { ...p, seen: { ...p.seen, lore: [...p.seen.lore, ...found] } }, found };
}
