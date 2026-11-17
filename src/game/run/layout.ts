import { ROOMS } from '../../data/rooms';
import { CENTER, type Current, type Obstacle, type Organ, type Pool, type Silence, type Chime } from '../sim/types';

export interface Layout {
  obstacles: Obstacle[];
  pools: Pool[];
  currents: Current[];
  waveEvery: number;
  reward: { x: number; y: number };
  organs: Organ[];
  silences: Silence[];
  chimes: Chime[];
  crumble: number;
  countdown: number;
}

export const CHIME_RADIUS = 9;

export const ORGAN_RADIUS = 8;

/** Costruisce colonne, pozze e correnti di una stanza dal template, eventualmente specchiato. */
export function buildLayout(id: string, mirror: boolean): Layout {
  const t = ROOMS[id];
  const mx = (x: number) => (mirror ? 2 * CENTER.x - x : x);
  const organs: Organ[] = (t.organs ?? []).map(([x, y, pattern, every, offset]) => ({
    x: mx(x), y, pattern, every, offset, nextFire: 0, salvo: 0, tuned: false,
  }));
  const chimes: Chime[] = (t.chimes ?? []).map(([x, y, every, offset]) => ({ x: mx(x), y, every, offset, nextToll: 0 }));
  return {
    organs,
    chimes,
    crumble: t.crumble ?? 0,
    countdown: t.countdown ?? 0,
    silences: (t.silence ?? []).map(([x, y, r, period, offset]) => ({ x: mx(x), y, r, period, offset, from: 0, until: Infinity })),
    obstacles: [
      ...t.pillars.map(([x, y, r]) => ({ x: mx(x), y, r })),
      ...organs.map((o, i) => ({ x: o.x, y: o.y, r: ORGAN_RADIUS, organ: i })),
      ...chimes.map((c, i) => ({ x: c.x, y: c.y, r: CHIME_RADIUS, chime: i })),
    ],
    pools: t.pools.map(([x, y, rx, ry]) => ({ x: mx(x), y, rx, ry })),
    currents: t.currents.map(([x, y, w, h, dx, dy, s]) => ({
      x: mirror ? 2 * CENTER.x - x - w : x, y, w, h, dx: mirror ? -dx : dx, dy, strength: s,
    })),
    waveEvery: t.waveEvery ?? 0,
    reward: t.reward ? { x: mx(t.reward[0]), y: t.reward[1] } : { x: CENTER.x, y: CENTER.y },
  };
}
