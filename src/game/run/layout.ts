import { ROOMS } from '../../data/rooms';
import { CENTER, type Current, type Obstacle, type Pool } from '../sim/types';

export interface Layout {
  obstacles: Obstacle[];
  pools: Pool[];
  currents: Current[];
  waveEvery: number;
  reward: { x: number; y: number };
}

/** Costruisce colonne, pozze e correnti di una stanza dal template, eventualmente specchiato. */
export function buildLayout(id: string, mirror: boolean): Layout {
  const t = ROOMS[id];
  const mx = (x: number) => (mirror ? 2 * CENTER.x - x : x);
  return {
    obstacles: t.pillars.map(([x, y, r]) => ({ x: mx(x), y, r })),
    pools: t.pools.map(([x, y, rx, ry]) => ({ x: mx(x), y, rx, ry })),
    currents: t.currents.map(([x, y, w, h, dx, dy, s]) => ({
      x: mirror ? 2 * CENTER.x - x - w : x, y, w, h, dx: mirror ? -dx : dx, dy, strength: s,
    })),
    waveEvery: t.waveEvery ?? 0,
    reward: t.reward ? { x: mx(t.reward[0]), y: t.reward[1] } : { x: CENTER.x, y: CENTER.y },
  };
}
