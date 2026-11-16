import { describe, expect, it } from 'vitest';
import { Rng, hashString, makeStreams } from '../src/engine/rng';

describe('rng', () => {
  it('stesso seed, stessa sequenza', () => {
    const a = new Rng(hashString('CANONE'));
    const b = new Rng(hashString('CANONE'));
    for (let i = 0; i < 1000; i++) expect(a.nextU32()).toBe(b.nextU32());
  });

  it('seed diversi divergono', () => {
    const a = new Rng(hashString('A'));
    const b = new Rng(hashString('B'));
    let same = 0;
    for (let i = 0; i < 100; i++) if (a.nextU32() === b.nextU32()) same++;
    expect(same).toBeLessThan(3);
  });

  it('next() resta in [0,1) ed è ragionevolmente uniforme', () => {
    const r = new Rng(12345);
    const buckets = new Array(10).fill(0);
    for (let i = 0; i < 20000; i++) {
      const v = r.next();
      expect(v).toBeGreaterThanOrEqual(0);
      expect(v).toBeLessThan(1);
      buckets[Math.floor(v * 10)]++;
    }
    for (const b of buckets) expect(Math.abs(b - 2000)).toBeLessThan(250);
  });

  it('gli stream sono indipendenti: consumarne uno non sposta gli altri', () => {
    const s1 = makeStreams('SEED');
    const s2 = makeStreams('SEED');
    for (let i = 0; i < 500; i++) s1.combat.next();
    for (let i = 0; i < 50; i++) expect(s1.loot.nextU32()).toBe(s2.loot.nextU32());
    expect(s1.map.nextU32()).toBe(s2.map.nextU32());
  });
});
