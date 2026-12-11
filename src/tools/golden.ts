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
import { newProfile, applyRun, echiFor, exportProfile, migrate, type Profile, type RunResult } from '../meta/profile';
import { grantDebut, shopList, buyUnlock, metaConfig } from '../meta/unlocks';
import { encodeRun, decodeRun, poolOf, isRanked, requiredUnlocks, type RunConfig } from '../meta/runcode';
import { dailyChallenge, weeklyChallenge, challengeScore, resultCode, checkResultCode, weekId } from '../meta/challenges';
import { pickConversation, markHeard, grantLore } from '../meta/dialogue';
import { DEFAULT_KEYS, bindKey, clearSecondary, sanitizeKeys, keyName, type Action } from '../engine/keymap';
import { CHARACTERS } from '../data/characters';
import { ARRANGEMENTS } from '../data/arrangements';
import { HEAT_MODS } from '../data/contrappunto';
import { UNLOCKS } from '../data/unlocks';
import { MUTATORS, mutatorRules } from '../data/mutators';
import { BOSSES } from '../data/bosses';
import { ENEMIES } from '../data/enemies';
import { EVENTS } from '../data/events';
import { HUB_NPCS } from '../data/hub';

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
/** `GOLDEN_ONLY=meta` rigenera solo meta.json (le run complete sono lente). */
const ONLY = (globalThis as { process?: { env: Record<string, string | undefined> } }).process?.env.GOLDEN_ONLY;
const write = (name: string, data: unknown | (() => unknown)) => {
  if (ONLY && !name.startsWith(ONLY)) return;
  if (typeof data === 'function') data = (data as () => unknown)();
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

/**
 * G4: meta (profilo, sblocchi, codici, sfide, dialoghi, tasti). Tutto puro e deterministico:
 * una catena di run finte passa per applyRun, scala dei debutti, lore e dialoghi del Sagrato.
 */
function metaVectors() {
  const rng = new Rng(hashString('canone:meta-golden'));
  const sets = (c: ReturnType<typeof metaConfig>) => ({ ...c, lockedRelics: [...c.lockedRelics].sort(), lockedPartiture: [...c.lockedPartiture].sort() });
  // Codici run
  const configs: RunConfig[] = [];
  for (let i = 0; i < 24; i++) {
    const weapon = rng.pick(WEAPON_IDS);
    const heat: Record<string, number> = {};
    for (const m of HEAT_MODS) if (rng.chance(0.4)) heat[m.id] = rng.int(m.ranks + 1);
    const pool = UNLOCKS.filter(() => rng.chance(0.5)).map((u) => u.id);
    const cfg: RunConfig = { seed: `S${i}${rng.int(99999)}`, character: rng.pick(CHARACTERS).id, weapon, arrangement: rng.pick(ARRANGEMENTS.filter((a) => a.weapon === weapon)).id, heat, pool: poolOf(pool) };
    if (i % 3 === 0) cfg.mutator = rng.pick(MUTATORS).id;
    configs.push(cfg);
  }
  const codes = configs.map((c) => {
    const code = encodeRun(c);
    return { cfg: c, code, decoded: decodeRun(code), required: requiredUnlocks(c), rankedEmpty: isRanked(c, [], false), rankedAll: isRanked(c, UNLOCKS.map((u) => u.id), true) };
  });
  const badCodes = ['', 'C1-ABC-000-0000000000000000-0-ZZ', codes[0].code.slice(0, -1) + (codes[0].code.endsWith('A') ? 'B' : 'A'), codes[1].code.toLowerCase(), `  ${codes[2].code}  `];
  // Sfide
  const dates = [Date.UTC(2026, 11, 9), Date.UTC(2026, 0, 1), Date.UTC(2027, 0, 3), Date.UTC(2024, 11, 30), Date.UTC(2020, 11, 31, 23, 59), Date.UTC(2021, 0, 4), Date.UTC(2026, 10, 17, 12)];
  const challenges = dates.map((t) => {
    const d = new Date(t);
    const daily = dailyChallenge(d);
    const weekly = weeklyChallenge(d);
    return { t: t / 1000, week: weekId(d), daily: { ...daily, code: encodeRun(daily.cfg) }, weekly: { ...weekly, code: encodeRun(weekly.cfg) } };
  });
  // Catena di run
  const bossIds = Object.keys(BOSSES);
  const enemyIds = Object.keys(ENEMIES);
  const results: RunResult[] = [];
  for (let i = 0; i < 26; i++) {
    const outcome = (['dead', 'dead', 'victory', 'abandon'] as const)[rng.int(4)];
    const biomeIndex = outcome === 'victory' ? 4 : rng.int(5);
    const r: RunResult = {
      seed: `R${i}`, weapon: rng.pick(WEAPON_IDS), character: rng.pick(CHARACTERS).id, outcome, biomeIndex,
      biomeIds: BIOMES.slice(0, biomeIndex + 1).map((b) => b.id), roomsCleared: rng.int(40), ticks: 20000 + rng.int(200000),
      kills: rng.int(300), bosses: bossIds.filter(() => rng.chance(0.25)), minibosses: bossIds.filter(() => rng.chance(0.1)),
      killedBy: outcome === 'dead' ? rng.pick([...enemyIds, ...bossIds]) : null, enemies: enemyIds.filter(() => rng.chance(0.3)),
      relics: RELICS.filter(() => rng.chance(0.05)).map((x) => x.id), boons: BOONS.filter(() => rng.chance(0.05)).map((x) => x.id),
      events: EVENTS.filter(() => rng.chance(0.2)).map((x) => x.id),
    };
    if (rng.chance(0.5)) r.heat = rng.int(40);
    if (rng.chance(0.2)) r.loops = rng.int(3);
    if (outcome === 'victory' && rng.chance(0.4)) r.trueEnding = true;
    if (rng.chance(0.15)) r.ranked = false;
    if (i % 5 === 1) r.challenge = { kind: 'daily', id: 'D20261209' };
    if (i % 5 === 3) r.challenge = { kind: 'weekly', id: 'W2026W50' };
    results.push(r);
  }
  // Le prime 3 run: morte subito, per la scala dei debutti e i dialoghi d'esordio.
  results[0] = { ...results[0], outcome: 'dead', biomeIndex: 0, biomeIds: ['navata'], killedBy: 'organaro', bosses: [], minibosses: [], challenge: undefined, ranked: undefined };
  let p: Profile = newProfile(0);
  const chain = results.map((r, i) => {
    const before = p;
    const talk: Record<string, string | null> = {};
    for (const npc of HUB_NPCS) {
      const c = pickConversation(npc.id, p);
      talk[npc.id] = c?.id ?? null;
      if (c && (i + npc.id.length) % 2 === 0) p = markHeard(p, c.id);
    }
    const ap = applyRun(p, r);
    const debut = grantDebut(ap.profile);
    const lore = grantLore(debut.profile);
    p = lore.profile;
    const shop = shopList(p).map((u) => u.id);
    if (shop.length && i % 2 === 0) {
      p = { ...p, echi: p.echi + 200 };
      p = buyUnlock(p, shop[0]) ?? p;
    }
    return {
      result: r, talk, echi: echiFor(r), score: challengeScore(r), resultCode: resultCode('D20261209', challengeScore(r), r.outcome),
      apply: { echi: ap.echi, heatRecord: ap.heatRecord, endings: ap.endings, score: ap.score ?? null, official: ap.official ?? null, best: ap.best ?? null },
      debut: debut.unlocked, lore: lore.found, shop, before: before.unlocks.length, profile: p, meta: sets(metaConfig(p.unlocks)),
    };
  });
  const exported = exportProfile(p);
  // Migrazioni
  const migrations = [{}, { weapon: 'arco' }, { version: 1, echi: -5, runs: 'x', settings: { volume: 0.2, keys: { up: ['KeyP', 'KeyI'] } } }, { version: 2, history: [{ outcome: 'victory', weapon: 'campane' }, { outcome: 'dead', weapon: 'arco' }], wins: 1 }, { version: 3, runs: 4, unlocks: 'no', heat: { velocita: 99, boh: 3 } }].map((raw) => ({ raw, out: migrate(raw) }));
  // Tasti
  const codesList = ['KeyW', 'Digit3', 'Numpad7', 'NumpadAdd', 'ArrowUp', 'ArrowLeft', 'Comma', 'Backquote', 'Space', 'ShiftLeft', 'ShiftRight', 'ControlRight', 'AltLeft', 'CapsLock', 'Backspace', 'PageDown', 'ContextMenu', 'F5', 'Tab', 'MetaLeft'];
  const names = codesList.map((c) => [c, keyName(c), keyName(c, { plain: true }), keyName(c, { space: 'SPAZIO' })]);
  let km = DEFAULT_KEYS;
  const binds: unknown[] = [];
  const acts = Object.keys(DEFAULT_KEYS) as Action[];
  for (let i = 0; i < 30; i++) {
    const a = rng.pick(acts);
    const code = i % 7 === 6 ? null : rng.pick(codesList);
    km = code === null ? clearSecondary(km, a) : bindKey(km, a, code);
    binds.push({ action: a, code, keys: km });
  }
  const sanitize = [null, 5, { up: ['KeyW', 'KeyW', 'Escape', 7, 'KeyX', 'KeyY'] }, { attack: ['KeyW'], dash: [] }, { left: 'KeyA', partitura: ['F3', 'Enter', 'KeyQ'] }].map((raw) => ({ raw, out: sanitizeKeys(raw) }));
  return {
    codes, badCodes: badCodes.map((c) => [c, decodeRun(c) !== null]), challenges, chain, exported, final: p, migrations, names, binds, sanitize,
    resultChecks: [[resultCode('W2026W50', 1234, 'dead'), true], ['D20261209-1-V-00', checkResultCode('D20261209-1-V-00')], [resultCode('D20261209', 99, 'victory').toLowerCase(), true]].map(([c]) => [c, checkResultCode(c as string)]),
  };
}

/**
 * G4: run configurate come dal menu (runWorld in main.ts): Contrappunto, mutatori, personaggi, Arrangiamenti e
 * sblocchi. Il bot gioca invulnerabile; impronta ogni RUN_EVERY tick e registro delle offerte.
 */
const CONFIG_TICKS = 9000;
function configVectors() {
  const maxHeat = Object.fromEntries(HEAT_MODS.map((m) => [m.id, m.ranks]));
  const cfgs: RunConfig[] = [];
  for (const t of [Date.UTC(2026, 11, 9), Date.UTC(2026, 11, 16), Date.UTC(2027, 1, 2)]) {
    cfgs.push(dailyChallenge(new Date(t)).cfg, weeklyChallenge(new Date(t)).cfg);
  }
  for (const m of MUTATORS) cfgs.push({ seed: `MUT${m.id.toUpperCase().slice(0, 8)}`, character: 'corifea', weapon: 'diapason', arrangement: 'diapason_base', heat: {}, pool: [], mutator: m.id });
  CHARACTERS.forEach((c, i) => {
    const weapon = WEAPON_IDS[i % WEAPON_IDS.length];
    const arrs = ARRANGEMENTS.filter((a) => a.weapon === weapon);
    cfgs.push({ seed: `PG${i}`, character: c.id, weapon, arrangement: arrs[(i + 1) % arrs.length].id, heat: { corazza: 2, ferocia: 1 }, pool: poolOf(UNLOCKS.map((u) => u.id)) });
  });
  cfgs.push({ seed: 'MAXHEAT', character: 'corifea', weapon: 'arco', arrangement: 'arco_base', heat: maxHeat, pool: [] });
  return cfgs.map((cfg) => {
    const w = new World(cfg.seed, { weapon: cfg.weapon, unlocks: cfg.pool, character: cfg.character, arrangement: cfg.arrangement, heat: cfg.heat, rules: mutatorRules(cfg.mutator), trueFinal: false });
    const hashes: string[] = [];
    for (let t = 0; t < CONFIG_TICKS && w.phase !== 'victory'; t++) {
      w.player.invuln = 1e9;
      w.step(botInput(w));
      w.events.length = 0;
      if (t % RUN_EVERY === RUN_EVERY - 1) hashes.push(w.hash());
    }
    return { cfg, hashes, offers: w.offerLog.slice(), result: w.runResult('dead') };
  });
}

write('meta.json', metaVectors);
write('configs.json', configVectors);
write('rng.json', rngVectors);
write('runs.json', runVectors);
write('builds.json', buildVectors);
write('replay.json', replayVectors);
write('maps.json', mapVectors);
write('waves.json', waveVectors);
write('tuning.json', T);
