import type { World } from '../sim/world';
import type { EventOption, Outcome } from '../../data/events';
import { RELIC_BY_ID } from '../../data/relics';
import { TIMBRO_IDS } from '../../data/boons';
import { PARTITURE } from '../../data/partiture';
import { healPlayer, addNotes } from '../sim/combat';
import { pickDissonance, pickRelic, planEliteWave, rebuildSources } from './inventory';

/** Le reliquie che si possono cedere (non le Dissonanze). */
function giveableRelics(w: World): string[] {
  return w.relics.filter((id) => RELIC_BY_ID[id].rarity !== 'dissonance');
}

/** Un'opzione è sceglibile se puoi pagarne il costo. */
export function eventOptionValid(w: World, opt: EventOption): boolean {
  const c = opt.cost;
  if (!c) return true;
  if (c.notes !== undefined && w.notes < c.notes) return false;
  if (c.hp !== undefined && w.player.hp <= c.hp) return false;
  if (c.relic && giveableRelics(w).length === 0) return false;
  return true;
}

export function payCost(w: World, opt: EventOption): void {
  const c = opt.cost;
  if (!c) return;
  if (c.notes) w.notes -= c.notes;
  if (c.hp) w.player.hp = Math.max(1, w.player.hp - c.hp);
}

/** Una Partitura diversa da quella in mano. */
export function pickPartitura(w: World): string {
  const avail = PARTITURE.filter((p) => p.id !== w.partitura && !w.meta.lockedPartiture.has(p.id));
  return w.lootRng.pick(avail).id;
}

/** Applica le conseguenze di una scelta. Tutto il caso passa dallo stream del bottino della stanza. */
export function applyOutcomes(w: World, list: readonly Outcome[]): void {
  const rng = w.lootRng;
  const p = w.player;
  for (const o of list) {
    switch (o.kind) {
      case 'healFrac':
        healPlayer(w, p.maxHp * o.frac);
        break;
      case 'damage':
        p.hp = Math.max(1, p.hp - o.amount);
        break;
      case 'maxHp':
        w.maxHpBonus += o.amount;
        w.refreshStats();
        break;
      case 'notes':
        addNotes(w, o.amount);
        break;
      case 'relic': {
        const id = pickRelic(w, rng, [], o.rarity);
        if (id) w.addRelic(id);
        break;
      }
      case 'dissonance': {
        const id = pickDissonance(w, rng);
        if (id) w.addRelic(id);
        break;
      }
      case 'removeDissonance': {
        const id = w.relics.find((r) => RELIC_BY_ID[r].rarity === 'dissonance');
        if (id) {
          w.relics = w.relics.filter((r) => r !== id);
          rebuildSources(w);
          w.emit({ type: 'relicLost', relic: id });
        }
        break;
      }
      case 'boon':
        w.openChoice(rng.pick(TIMBRO_IDS), o.rarity === 'epic' ? 2 : o.rarity === 'rare' ? 1 : 0);
        break;
      case 'partitura':
        w.setPartitura(pickPartitura(w));
        break;
      case 'loseRelic': {
        const pool = giveableRelics(w);
        if (pool.length > 0) {
          const id = rng.pick(pool);
          w.relics = w.relics.filter((r) => r !== id);
          rebuildSources(w);
          w.emit({ type: 'relicLost', relic: id });
        }
        break;
      }
      case 'fight':
        w.cleared = false;
        w.roomWaves = [planEliteWave(w.depth, rng)];
        w.roomWaveIdx = 0;
        w.roomWaveTimer = 0;
        w.fightReward = o.reward;
        break;
      case 'gamble':
        applyOutcomes(w, rng.chance(o.chance) ? o.win : o.lose);
        break;
    }
  }
}
