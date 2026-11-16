import { describe, expect, it } from 'vitest';
import { generateMap, mapHash } from '../src/game/run/map';
import { ROOMS } from '../src/data/rooms';

const SEEDS = Array.from({ length: 60 }, (_, i) => `MAPPA${i}`);

describe('mappa del bioma', () => {
  it('stesso seed, stessa mappa', () => {
    expect(mapHash(generateMap('CANONE'))).toBe(mapHash(generateMap('CANONE')));
  });

  it('seed diversi danno mappe diverse', () => {
    const hashes = new Set(SEEDS.map((s) => mapHash(generateMap(s))));
    expect(hashes.size).toBe(SEEDS.length);
  });

  it('ogni mappa porta al boss, ha 9–11 stanze prima e almeno un negozio', () => {
    for (const s of SEEDS) {
      const m = generateMap(s);
      const last = m.layers[m.layers.length - 1];
      expect(last.length).toBe(1);
      expect(last[0].kind).toBe('boss');
      expect(m.layers.length - 1).toBeGreaterThanOrEqual(9);
      expect(m.layers.length - 1).toBeLessThanOrEqual(11);
      for (const layer of m.layers) expect(layer.length).toBeGreaterThan(0);
      expect(m.nodes.some((n) => n.kind === 'shop')).toBe(true);
      for (const n of m.nodes) expect(ROOMS[n.template]).toBeDefined();
    }
  });

  it('le ricompense di uno stesso strato sono diverse tra loro', () => {
    for (const s of SEEDS) {
      for (const layer of generateMap(s).layers) {
        const combat = layer.filter((n) => n.kind === 'combat').map((n) => n.reward);
        expect(new Set(combat).size).toBe(combat.length);
      }
    }
  });
});
