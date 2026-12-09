/**
 * Vettori di confronto per il porting Godot (docs/plan/godot-porting.md §3).
 * Calcola con il codice TypeScript i dati che la versione GDScript deve riprodurre identici
 * e li scrive in godot/tests/golden/. Avvio: `npm run golden`.
 */
import { Rng, hashString, makeStreams } from '../engine/rng';
import { T } from '../game/tuning';

// Come in sim.ts: niente @types/node, si dichiara solo quello che serve. I percorsi partono dalla radice (npm run).
declare function require(id: 'node:fs'): {
  mkdirSync(path: string, opts: { recursive: boolean }): void;
  writeFileSync(path: string, data: string): void;
};
const { mkdirSync, writeFileSync } = require('node:fs');
const outDir = 'godot/tests/golden';

/** Bit IEEE 754 di un double, in esadecimale: i parser JSON non garantiscono l'arrotondamento esatto dei decimali. */
const f64 = (v: number): string => {
  const dv = new DataView(new ArrayBuffer(8));
  dv.setFloat64(0, v, true);
  return Array.from(new Uint8Array(dv.buffer), (b) => b.toString(16).padStart(2, '0')).join('');
};

const SEEDS = ['', 'A', 'CANONE', 'K7PQ2MZX', 'ABCDEFGHJKLMNPQR', 'seed::map', 'Corifèa', 'DAILY-2026-12-09'];
const STREAMS = ['map', 'loot', 'spawn', 'event', 'combat'] as const;

function rngVectors() {
  const hashes = SEEDS.map((s) => ({ s, h: hashString(s) }));

  const sequences = SEEDS.map((s) => {
    const r = new Rng(hashString(s));
    return { s, u32: Array.from({ length: 32 }, () => r.nextU32()) };
  });

  const streams = SEEDS.map((s) => {
    const st = makeStreams(s);
    const out: Record<string, number[]> = {};
    for (const name of STREAMS) out[name] = Array.from({ length: 8 }, () => st[name].nextU32());
    return { s, streams: out };
  });

  // Derivati: stessi passi dello stesso generatore, alternati, per controllare anche l'ordine dei consumi.
  const derived = SEEDS.map((s) => {
    const r = new Rng(hashString(s));
    const steps: { int7: number; range: string; chance: boolean; next: string }[] = [];
    for (let i = 0; i < 16; i++) steps.push({ int7: r.int(7), range: f64(r.range(-3, 5)), chance: r.chance(0.3), next: f64(r.next()) });
    return { s, steps, state: r.getState().map((v) => v >>> 0) };
  });

  return { hashes, sequences, streams, derived };
}

mkdirSync(outDir, { recursive: true });
const write = (name: string, data: unknown) => {
  writeFileSync(`${outDir}/${name}`, JSON.stringify(data, null, 1) + '\n');
  console.log(`scritto godot/tests/golden/${name}`);
};

write('rng.json', rngVectors());
write('tuning.json', T);
