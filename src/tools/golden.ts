/**
 * Vettori di confronto per il porting Godot (docs/plan/godot-porting.md §3).
 * Calcola con il codice TypeScript i dati che la versione GDScript deve riprodurre identici
 * e li scrive in godot/tests/golden/. Avvio: `npm run golden`.
 */
import { Rng, hashString, makeStreams } from '../engine/rng';
import { T } from '../game/tuning';
import { generateMap, mapHash } from '../game/run/map';
import { planEnemyWaves } from '../game/run/director';
import { BIOMES } from '../data/biomes';
import { World } from '../game/sim/world';
import type { InputFrame } from '../game/sim/types';
import { WEAPON_IDS } from '../data/weapons';
import { RELICS } from '../data/relics';
import { BOONS } from '../data/boons';
import { PARTITURE } from '../data/partiture';
import { applyBoon } from '../game/run/inventory';
import { botInput } from './bot';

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

/** 50 seed × 4 biomi: impronta della mappa (stessa funzione mapHash della versione TS). */
function mapVectors() {
  const out: { seed: string; biome: string; hash: string }[] = [];
  for (let i = 0; i < 50; i++) {
    const seed = `MAP${i.toString(36).toUpperCase()}${(i * 7919) % 1000}`;
    for (const b of BIOMES) out.push({ seed, biome: b.id, hash: mapHash(generateMap(seed, b)) });
  }
  return out;
}

/** Ondate pianificate dal direttore per profondità 0..11, con e senza stanza élite. */
function waveVectors() {
  const out: { seed: string; depth: number; elite: boolean; waves: string[][] }[] = [];
  for (const seed of ['W1', 'W2', 'CANONE', 'K7PQ2MZX']) {
    for (let depth = 0; depth < 12; depth++) {
      for (const elite of [false, true]) {
        const rng = new Rng(hashString(`${seed}::${depth}::${elite}`));
        const waves = planEnemyWaves(depth, rng, elite);
        out.push({ seed, depth, elite, waves: waves.map((wv) => wv.map((e) => (e.elite ? `${e.def.id}+${e.elite}` : e.def.id))) });
      }
    }
  }
  return out;
}

/** Otto direzioni con valori esatti, uguali in GDScript: niente seni e coseni negli input. */
const D = Math.SQRT1_2;
const DIRS: [number, number][] = [[1, 0], [D, D], [0, 1], [-D, D], [-1, 0], [-D, -D], [0, -1], [D, -D]];

/** Input scritti a tempo: lo stesso copione gira anche in tests/test_replay.gd. */
export function scriptedInput(w: World, t: number): InputFrame {
  const m = DIRS[Math.floor(t / 45) % 8];
  const a = DIRS[Math.floor(t / 20) % 8];
  // A stanza libera si sale verso la porta centrale.
  const up = w.cleared && w.phase === 'room';
  return {
    moveX: up ? 0 : m[0], moveY: up ? -1 : m[1], aimX: a[0], aimY: a[1],
    attackPressed: t % 9 === 0, attackHeld: true, dashPressed: t % 70 === 0, interactPressed: t % 30 === 0,
    specialPressed: t % 200 === 0, partituraPressed: t % 600 === 0, aimDist: 60,
    choose: w.phase === 'choice' || w.phase === 'event' ? 0 : -1,
  };
}

/** Run con input a copione: impronta dello stato ogni 60 tick e registro delle offerte. */
function replayVectors() {
  const out: { seed: string; weapon: string; hashes: string[]; offers: string[] }[] = [];
  for (const seed of ['G1', 'CANONE']) {
    for (const weapon of WEAPON_IDS) {
      const w = new World(seed, { weapon });
      const hashes: string[] = [];
      for (let t = 0; t < 3600 && !w.over; t++) {
        w.step(scriptedInput(w, t));
        w.events.length = 0;
        if (t % 60 === 59) hashes.push(w.hash());
      }
      out.push({ seed, weapon, hashes, offers: w.offerLog.slice() });
    }
  }
  return out;
}

/**
 * Una run a copione per ogni reliquia, dono e Partitura (G2): copre effetti, stati, sinergie, fusioni e Dissonanze.
 * L'oggetto si dà al tick 0; arma propria dell'oggetto, altrimenti a rotazione.
 */
const BUILD_TICKS = 900;
function buildVectors() {
  const out: { kind: string; id: string; weapon: string; hashes: string[] }[] = [];
  const run = (kind: string, id: string, weapon: string, give: (w: World) => void) => {
    const w = new World('BUILD', { weapon: weapon as (typeof WEAPON_IDS)[number] });
    give(w);
    const hashes: string[] = [];
    for (let t = 0; t < BUILD_TICKS && !w.over; t++) {
      w.step(scriptedInput(w, t));
      w.events.length = 0;
      if (t % 60 === 59) hashes.push(w.hash());
    }
    out.push({ kind, id, weapon, hashes });
  };
  RELICS.forEach((r, i) => run('relic', r.id, r.weapon ?? WEAPON_IDS[i % WEAPON_IDS.length], (w) => w.addRelic(r.id)));
  BOONS.forEach((b, i) => run('boon', b.id, WEAPON_IDS[i % WEAPON_IDS.length], (w) => applyBoon(w, { id: b.id, rarity: b.duo ? 'duo' : 'rare', level: 1, replaces: null })));
  PARTITURE.forEach((p, i) => run('partitura', p.id, WEAPON_IDS[i % WEAPON_IDS.length], (w) => {
    w.setPartitura(p.id);
    w.player.fiato = 100;
  }));
  return out;
}

/**
 * Run complete giocate dal bot (G3): coprono i quattro biomi, i boss, i mini-boss e il Silenzio.
 * `god`: il giocatore resta invulnerabile, così la run arriva sempre in fondo.
 * Impronta ogni RUN_EVERY tick, più esito, bioma raggiunto e registro delle offerte.
 */
const RUN_EVERY = 600;
const RUN_MAX = 60 * 60 * 60;
function runVectors() {
  const out: { seed: string; weapon: string; god: boolean; hashes: string[]; offers: string[]; ticks: number; phase: string; biome: number }[] = [];
  const play = (seed: string, weapon: (typeof WEAPON_IDS)[number], god: boolean) => {
    const w = new World(seed, { weapon });
    const hashes: string[] = [];
    let t = 0;
    for (; t < RUN_MAX && !w.over && w.phase !== 'victory'; t++) {
      if (god) w.player.invuln = 1e9;
      w.step(botInput(w));
      w.events.length = 0;
      if (t % RUN_EVERY === RUN_EVERY - 1) hashes.push(w.hash());
    }
    out.push({ seed, weapon, god, hashes, offers: w.offerLog.slice(), ticks: t, phase: w.phase, biome: w.biomeIndex });
  };
  for (const weapon of WEAPON_IDS) {
    play('RUN-G3', weapon, true);
    play('RUN-G3', weapon, false);
  }
  return out;
}

write('rng.json', rngVectors());
write('runs.json', runVectors());
write('builds.json', buildVectors());
write('replay.json', replayVectors());
write('maps.json', mapVectors());
write('waves.json', waveVectors());
write('tuning.json', T);
