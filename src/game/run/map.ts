import { Rng, hashString } from '../../engine/rng';
import { TIMBRO_IDS, type TimbroId } from '../../data/boons';
import { BIOMES, type BiomeDef } from '../../data/biomes';
import { EVENTS } from '../../data/events';

export type NodeKind = 'start' | 'combat' | 'shop' | 'fountain' | 'boss' | 'miniboss' | 'event' | 'secret';
export type RewardKind = 'relic' | 'boon' | 'notes' | 'heal' | 'partitura' | 'none';

/** Una stanza della mappa. Il contenuto (ondate, ricompense) dipende solo dal suo `seed`. */
export interface MapNode {
  id: number;
  layer: number;
  kind: NodeKind;
  reward: RewardKind;
  /** Timbro del dono, se la ricompensa è un dono. */
  timbro: TimbroId | null;
  template: string;
  mirror: boolean;
  seed: number;
  /** La stanza ha anche una fonte (anticamera prima del boss). */
  fountain: boolean;
  /** Porta maledetta: ricompensa doppia, ma entrando ricevi una Dissonanza. */
  cursed: boolean;
  /** Stanza élite: nemici con affissi e ricompensa migliore. */
  elite: boolean;
  /** Evento della stanza, se è una stanza evento. */
  event: string | null;
  /** Stanza segreta nascosta dietro una crepa (-1 se non c'è). */
  secretId: number;
  /** Boss o mini-boss della stanza. */
  boss: string | null;
}

/**
 * Mappa a strati: ogni stanza ha una porta verso ciascuna stanza dello strato successivo,
 * con la ricompensa visibile sopra la porta. Lo strato 0 è l'ingresso, l'ultimo è il boss.
 */
export interface BiomeMap {
  seed: string;
  biome: BiomeDef['id'];
  layers: MapNode[][];
  nodes: MapNode[];
}

const REWARD_WEIGHTS: [RewardKind, number][] = [['boon', 34], ['relic', 30], ['notes', 18], ['heal', 14], ['partitura', 9]];

/** Ricompense diverse tra loro per uno stesso strato, estratte senza ripetizione. */
function drawRewards(rng: Rng, n: number): RewardKind[] {
  const bag = REWARD_WEIGHTS.slice();
  const out: RewardKind[] = [];
  for (let i = 0; i < n && bag.length > 0; i++) {
    let total = 0;
    for (const [, wgt] of bag) total += wgt;
    let r = rng.next() * total;
    let k = 0;
    for (; k < bag.length - 1; k++) {
      r -= bag[k][1];
      if (r < 0) break;
    }
    out.push(bag[k][0]);
    bag.splice(k, 1);
  }
  return out;
}

/**
 * Genera la mappa di un bioma dal seed. Usa solo lo stream della mappa: le azioni del giocatore non la cambiano.
 * Strato 0 ingresso, a metà un nodo di riposo (bottega o fonte), poi l'anticamera e il boss.
 */
export function generateMap(seed: string, biome: BiomeDef = BIOMES[0]): BiomeMap {
  const rng = new Rng(hashString(biome.index === 0 ? `${seed}::map` : `${seed}::map::${biome.id}`));
  const count = biome.roomsMin + rng.int(biome.roomsMax - biome.roomsMin + 1);
  const rest = Math.floor(count / 2);
  const layers: MapNode[][] = [];
  const nodes: MapNode[] = [];
  const mk = (layer: number, kind: NodeKind, reward: RewardKind, template: string): MapNode => {
    const n: MapNode = {
      id: nodes.length, layer, kind, reward,
      timbro: reward === 'boon' ? rng.pick(TIMBRO_IDS) : null,
      template, mirror: rng.chance(0.5), seed: rng.nextU32(), fountain: false,
      cursed: kind === 'combat' && layer >= 2 && reward !== 'heal' && rng.chance(0.18),
      elite: false, event: null, secretId: -1, boss: null,
    };
    n.elite = kind === 'combat' && !n.cursed && layer >= 3 && rng.chance(0.2);
    nodes.push(n);
    return n;
  };

  layers.push([mk(0, 'start', 'boon', biome.rooms[0])]);
  for (let l = 1; l < count; l++) {
    if (l === count - 1) {
      const n = mk(l, 'shop', 'none', 'anticamera');
      n.fountain = true;
      layers.push([n]);
    } else if (l === rest - 1 && count >= 5 && biome.minibosses.length > 0) {
      // Mini-boss a metà bioma, subito prima del riposo.
      const n = mk(l, 'miniboss', 'relic', biome.bossRoom);
      n.boss = rng.pick(biome.minibosses);
      layers.push([n]);
    } else if (l === rest && count >= 5) {
      layers.push([mk(l, 'shop', 'none', 'bottega'), mk(l, 'fountain', 'none', 'fonte')]);
    } else {
      const size = rng.chance(0.45) ? 3 : 2;
      const rewards = drawRewards(rng, size);
      const layer: MapNode[] = [];
      for (const r of rewards) {
        const template = rng.pick(biome.rooms);
        layer.push(mk(l, 'combat', r, template));
      }
      // Al più un evento per strato, al posto di una stanza di combattimento.
      if (l >= 2 && rng.chance(0.3)) {
        const n = layer[rng.int(layer.length)];
        n.kind = 'event';
        n.reward = 'none';
        n.template = 'evento';
        n.cursed = false;
        n.elite = false;
        n.event = rng.pick(EVENTS).id;
      }
      // Stanza segreta: una crepa nel muro di una stanza di combattimento.
      if (l >= 2 && l <= count - 3 && rng.chance(0.35)) {
        const host = layer.find((n) => n.kind === 'combat');
        if (host) {
          const sec: MapNode = {
            id: nodes.length, layer: l, kind: 'secret', reward: 'relic', timbro: null, template: 'segreta',
            mirror: false, seed: rng.nextU32(), fountain: false, cursed: false, elite: false, event: null, secretId: -1, boss: null,
          };
          nodes.push(sec);
          host.secretId = sec.id;
        }
      }
      layers.push(layer);
    }
  }
  const bossNode = mk(count, 'boss', 'none', biome.bossRoom);
  bossNode.boss = rng.pick(biome.bosses);
  layers.push([bossNode]);
  return { seed, biome: biome.id, layers, nodes };
}

/** Impronta della mappa per i test di riproducibilità. */
export function mapHash(m: BiomeMap): string {
  return m.layers
    .map((l) => l.map((n) => `${n.id}.${n.kind}.${n.reward}.${n.timbro ?? '-'}.${n.template}.${n.mirror ? 1 : 0}.${n.seed}.${n.fountain ? 1 : 0}.${n.cursed ? 1 : 0}.${n.elite ? 1 : 0}.${n.event ?? '-'}.${n.secretId}.${n.boss ?? '-'}`).join(','))
    .join('|');
}
