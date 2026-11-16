import { Rng, hashString } from '../../engine/rng';
import { TIMBRO_IDS, type TimbroId } from '../../data/boons';
import { COMBAT_ROOMS } from '../../data/rooms';

export type NodeKind = 'start' | 'combat' | 'shop' | 'fountain' | 'boss';
export type RewardKind = 'relic' | 'boon' | 'notes' | 'heal' | 'none';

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
}

/**
 * Mappa a strati: ogni stanza ha una porta verso ciascuna stanza dello strato successivo,
 * con la ricompensa visibile sopra la porta. Lo strato 0 è l'ingresso, l'ultimo è il boss.
 */
export interface BiomeMap {
  seed: string;
  layers: MapNode[][];
  nodes: MapNode[];
}

const REWARD_WEIGHTS: [RewardKind, number][] = [['boon', 34], ['relic', 30], ['notes', 20], ['heal', 16]];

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

/** Genera la mappa del bioma dal seed. Usa solo lo stream della mappa: le azioni del giocatore non la cambiano. */
export function generateMap(seed: string): BiomeMap {
  const rng = new Rng(hashString(`${seed}::map`));
  const count = 9 + rng.int(3);
  const layers: MapNode[][] = [];
  const nodes: MapNode[] = [];
  const mk = (layer: number, kind: NodeKind, reward: RewardKind, template: string): MapNode => {
    const n: MapNode = {
      id: nodes.length, layer, kind, reward,
      timbro: reward === 'boon' ? rng.pick(TIMBRO_IDS) : null,
      template, mirror: rng.chance(0.5), seed: rng.nextU32(), fountain: false,
      cursed: kind === 'combat' && layer >= 2 && reward !== 'heal' && rng.chance(0.18),
    };
    nodes.push(n);
    return n;
  };

  layers.push([mk(0, 'start', 'boon', 'navata')]);
  for (let l = 1; l < count; l++) {
    if (l === count - 1) {
      const n = mk(l, 'shop', 'none', 'anticamera');
      n.fountain = true;
      layers.push([n]);
    } else if (l % 4 === 0) {
      layers.push([mk(l, 'shop', 'none', 'bottega'), mk(l, 'fountain', 'none', 'fonte')]);
    } else {
      const size = rng.chance(0.45) ? 3 : 2;
      const rewards = drawRewards(rng, size);
      const layer: MapNode[] = [];
      for (const r of rewards) {
        const template = rng.pick(COMBAT_ROOMS);
        layer.push(mk(l, 'combat', r, template));
      }
      layers.push(layer);
    }
  }
  layers.push([mk(count, 'boss', 'none', 'boss')]);
  return { seed, layers, nodes };
}

/** Impronta della mappa per i test di riproducibilità. */
export function mapHash(m: BiomeMap): string {
  return m.layers
    .map((l) => l.map((n) => `${n.id}.${n.kind}.${n.reward}.${n.timbro ?? '-'}.${n.template}.${n.mirror ? 1 : 0}.${n.seed}.${n.fountain ? 1 : 0}.${n.cursed ? 1 : 0}`).join(','))
    .join('|');
}
