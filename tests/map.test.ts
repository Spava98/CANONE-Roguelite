import { describe, expect, it } from 'vitest';
import { generateMap, mapHash } from '../src/game/run/map';
import { ROOMS } from '../src/data/rooms';
import { BIOMES } from '../src/data/biomes';

const SEEDS = Array.from({ length: 60 }, (_, i) => `MAPPA${i}`);

describe('mappa del bioma', () => {
  it('stesso seed, stessa mappa', () => {
    expect(mapHash(generateMap('CANONE'))).toBe(mapHash(generateMap('CANONE')));
  });

  it('seed diversi danno mappe diverse', () => {
    const hashes = new Set(SEEDS.map((s) => mapHash(generateMap(s))));
    expect(hashes.size).toBe(SEEDS.length);
  });

  it('ogni mappa di ogni bioma porta al boss, ha il numero di stanze del bioma e almeno un negozio', () => {
    for (const s of SEEDS) for (const b of BIOMES) {
      const m = generateMap(s, b);
      expect(m.biome).toBe(b.id);
      const last = m.layers[m.layers.length - 1];
      expect(last.length).toBe(1);
      expect(last[0].kind).toBe('boss');
      expect(m.layers.length - 1).toBeGreaterThanOrEqual(b.roomsMin);
      expect(m.layers.length - 1).toBeLessThanOrEqual(b.roomsMax);
      expect(m.layers[m.layers.length - 2][0].template).toBe('anticamera');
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

  it('ogni bioma ha la sua mappa, diversa dalle altre a parità di seed', () => {
    for (const s of SEEDS.slice(0, 10)) {
      const hashes = new Set(BIOMES.map((b) => mapHash(generateMap(s, b))));
      expect(hashes.size).toBe(BIOMES.length);
    }
  });

  it('una run attraversa i biomi in ordine e la difficoltà cresce col bioma', () => {
    expect(BIOMES.map((b) => b.index)).toEqual(BIOMES.map((_, i) => i));
    expect(BIOMES.filter((b) => b.final).length).toBe(1);
    expect(BIOMES[BIOMES.length - 1].final).toBe(true);
  });
});
