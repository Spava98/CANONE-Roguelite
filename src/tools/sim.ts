/**
 * Simulazione headless: `npm run sim -- [numero di run] [prudente] [grado=N] [endless]`.
 * `grado=N`: Contrappunto di livello N, gradi distribuiti a giro sui 16 modificatori.
 * `endless`: dopo la vittoria il bot sceglie Da capo finché muore (al massimo 3 giri).
 * Il bot gioca run complete e il report segnala crash, blocchi, durata e frequenza delle reliquie.
 */
import { World } from '../game/sim/world';
import { ALL_RELICS as RELICS } from '../data/relics';
import { WEAPON_IDS, type WeaponId } from '../data/weapons';
import { BIOMES } from '../data/biomes';
import { AGGRESSIVE, CAREFUL, botInput } from './bot';
import { HEAT_MODS, type Heat } from '../data/contrappunto';
import { RELIC_BY_ID } from '../data/relics';
import { BOONS } from '../data/boons';
import { Rng, hashString } from '../engine/rng';
import { rebuildSources } from '../game/run/inventory';

/** Gira con Node (vite-node): il tsconfig del browser non conosce `process`. */
declare const process: { argv: string[]; exitCode?: number };
declare function require(id: string): { writeFileSync(path: string, data: string): void };

const args = process.argv.slice(2).filter((a: string) => a !== '--');
const runs = Number(args.find((a: string) => /^\d+$/.test(a)) ?? 200);
const policy = args.includes('prudente') ? CAREFUL : AGGRESSIVE;
const only = WEAPON_IDS.find((id) => args.includes(id));
const grade = Number(args.find((a: string) => a.startsWith('grado='))?.slice(6) ?? 0);
const endless = args.includes('endless');
/** `forte[=N]`: il bot parte con N reliquie leggendarie (8 se non indicato) (verifica: i gradi alti si battono solo con build forti). */
const strongArg = args.find((a: string) => a === 'forte' || a.startsWith('forte='));
const strong = strongArg ? Number(strongArg.split('=')[1] ?? 8) : 0;
const MAX_LOOPS = 3;
const MAX_TICKS = 60 * 60 * 60 * (endless ? 3 : 1);

/** Contrappunto di livello `n`: un grado per volta, a giro su tutti i modificatori. */
function heatForLevel(n: number): Heat {
  const h: Heat = {};
  let left = n;
  while (left > 0) {
    let placed = false;
    for (const m of HEAT_MODS) {
      if (left === 0) break;
      if ((h[m.id] ?? 0) < m.ranks) {
        h[m.id] = (h[m.id] ?? 0) + 1;
        left--;
        placed = true;
      }
    }
    if (!placed) break;
  }
  return h;
}
/** `heat=corazza:5,ferocia:2`: gradi scelti a mano (misura dei singoli modificatori). */
const manual = args.find((a: string) => a.startsWith('heat='))?.slice(5);
const HEAT: Heat = manual ? Object.fromEntries(manual.split(',').map((kv: string) => [kv.split(':')[0], Number(kv.split(':')[1])])) : heatForLevel(grade);
const ROOM_LIMIT = 60 * 60 * 4;

interface Result {
  seed: string;
  weapon: WeaponId;
  outcome: 'victory' | 'dead' | 'stuck' | 'timeout' | 'crash';
  ticks: number;
  layer: number;
  biome: number;
  rooms: number;
  relics: string[];
  boons: number;
  kills: number;
  chords: number;
  bossReached: boolean;
  where: string;
  legendary: number;
  damage: number;
  loops: number;
  /** Bioma in cui è stato preso ogni oggetto (telemetria: il win-rate atteso dipende da dove lo prendi). */
  relicAt: Record<string, number>;
  boonAt: Record<string, number>;
  /** Scontri con i boss: id, battuto o no, durata in tick, vita persa. */
  fights: { id: string; won: boolean; ticks: number; dmg: number }[];
}

function playOne(seed: string, weapon: WeaponId): Result {
  const w = new World(seed, { weapon, heat: HEAT });
  if (strong) {
    const rng = new Rng(hashString(`${seed}:forte`));
    const pool = RELICS.filter((r) => r.rarity === 'legendary');
    while (w.relics.length < strong) {
      const id = rng.pick(pool).id;
      if (!w.relics.includes(id)) w.relics.push(id);
    }
    rebuildSources(w);
    w.player.hp = w.player.maxHp;
  }
  let lastNode = w.node.id;
  let roomTicks = 0;
  let bossReached = false;
  const relicAt: Record<string, number> = {};
  const boonAt: Record<string, number> = {};
  let nRelics = -1;
  let nBoons = -1;
  const fights: Result['fights'] = [];
  let fight: { id: string; t0: number; hp0: number; e: unknown } | null = null;
  let outcome: Result['outcome'] = 'timeout';
  try {
    for (let i = 0; i < MAX_TICKS; i++) {
      w.step(botInput(w, policy));
      w.events.length = 0;
      if (w.relics.length !== nRelics) {
        nRelics = w.relics.length;
        for (const id of w.relics) if (relicAt[id] === undefined) relicAt[id] = w.biomeIndex;
      }
      if (w.boons.length !== nBoons || i % 60 === 0) {
        nBoons = w.boons.length;
        for (const b of w.boons) if (boonAt[b.id] === undefined) boonAt[b.id] = w.biomeIndex;
      }
      if (w.node.kind === 'boss') bossReached = true;
      // Scontri con i boss: inizio quando compare, fine quando muore (o muori tu).
      if (w.boss && !w.boss.dead && (!fight || fight.e !== w.boss)) fight = { id: w.boss.boss!.id, t0: w.tick, hp0: w.player.hp, e: w.boss };
      if (fight && ((fight.e as { dead: boolean }).dead || w.phase === 'dead')) {
        fights.push({ id: fight.id, won: w.phase !== 'dead', ticks: w.tick - fight.t0, dmg: Math.max(0, fight.hp0 - w.player.hp) });
        fight = null;
      }
      if (w.phase === 'victory' && endless && w.loop < MAX_LOOPS) {
        w.startLoop();
        lastNode = w.node.id;
        roomTicks = 0;
        continue;
      }
      if (w.phase === 'dead' || w.phase === 'victory') {
        outcome = w.phase === 'dead' && w.loop > 0 ? 'victory' : w.phase;
        break;
      }
      if (w.node.id !== lastNode) {
        lastNode = w.node.id;
        roomTicks = 0;
      } else if (++roomTicks > ROOM_LIMIT) {
        outcome = 'stuck';
        break;
      }
    }
  } catch (err) {
    console.error(`[crash] ${seed}:`, err);
    outcome = 'crash';
  }
  return {
    seed, weapon, outcome, ticks: w.tick, layer: w.node.layer, biome: w.biomeIndex, rooms: w.roomsCleared, relics: w.relics.slice(),
    boons: w.boons.length, kills: w.kills, chords: w.chords, bossReached, loops: w.loop, relicAt, boonAt, fights,
    legendary: w.relics.filter((id) => RELIC_BY_ID[id]?.rarity === 'legendary' || RELIC_BY_ID[id]?.rarity === 'unique').length, damage: w.stats.damage,
    where: `${w.node.kind}/${w.node.template} nemici=${w.enemies.length} pulita=${w.cleared} pos=${w.player.x.toFixed(0)},${w.player.y.toFixed(0)}`,
  };
}

const t0 = performance.now();
const results: Result[] = [];
for (let i = 0; i < runs; i++) results.push(playOne(`SIM${i}`, only ?? WEAPON_IDS[i % WEAPON_IDS.length]));
const secs = (performance.now() - t0) / 1000;

const count = (o: Result['outcome']) => results.filter((r) => r.outcome === o).length;
const avg = (f: (r: Result) => number) => results.reduce((a, r) => a + f(r), 0) / Math.max(1, results.length);
const pct = (n: number) => `${((100 * n) / Math.max(1, results.length)).toFixed(1)}%`;

console.log(`\nCANONE — simulazione di ${runs} run (${policy === CAREFUL ? 'bot prudente' : 'bot aggressivo'}, Contrappunto ${manual ?? grade}${endless ? ', endless' : ''}${strong ? `, build forte (${strong} leggendarie)` : ''}) in ${secs.toFixed(1)} s\n`);
console.log(`vittorie   ${count('victory')} (${pct(count('victory'))})`);
console.log(`morti      ${count('dead')} (${pct(count('dead'))})`);
console.log(`bloccate   ${count('stuck')}`);
console.log(`tempo max  ${count('timeout')}`);
console.log(`crash      ${count('crash')}`);
console.log(`boss raggiunto ${pct(results.filter((r) => r.bossReached).length)}`);
console.log(`durata media   ${(avg((r) => r.ticks) / 3600).toFixed(1)} min di gioco`);
const wins = results.filter((r) => r.outcome === 'victory');
if (wins.length) console.log(`durata vittorie ${(wins.reduce((a, r) => a + r.ticks, 0) / wins.length / 3600).toFixed(1)} min`);
console.log(`strato medio   ${avg((r) => r.layer).toFixed(1)}`);
console.log(`bioma raggiunto ${BIOMES.map((b) => `${b.id} ${pct(results.filter((r) => r.biome >= b.index).length)}`).join('  ')}`);
console.log(`stanze pulite  ${avg((r) => r.rooms).toFixed(1)}  reliquie ${avg((r) => r.relics.length).toFixed(1)}  doni ${avg((r) => r.boons).toFixed(1)}`);
console.log(`uccisioni      ${avg((r) => r.kills).toFixed(0)}  Accordi ${avg((r) => r.chords).toFixed(0)}`);
// Forza della build: chi vince ai gradi alti deve avere build più forti di chi muore.
const strength = (rs: Result[]) => rs.length
  ? `leggendarie ${(rs.reduce((a, r) => a + r.legendary, 0) / rs.length).toFixed(1)}  reliquie ${(rs.reduce((a, r) => a + r.relics.length, 0) / rs.length).toFixed(1)}  doni ${(rs.reduce((a, r) => a + r.boons, 0) / rs.length).toFixed(1)}  danno ×${(rs.reduce((a, r) => a + r.damage, 0) / rs.length).toFixed(2)}`
  : '-';
const deadAtBoss = results.filter((r) => r.outcome === 'dead' && r.biome >= 3);
console.log(`build vittorie ${strength(results.filter((r) => r.outcome === 'victory'))}`);
console.log(`build morti (bioma 4+) ${strength(deadAtBoss)}`);
if (endless) console.log(`giri endless   media ${avg((r) => r.loops).toFixed(2)}  massimo ${Math.max(0, ...results.map((r) => r.loops))}`);

for (const id of WEAPON_IDS) {
  const rs = results.filter((r) => r.weapon === id);
  if (rs.length === 0) continue;
  const v = rs.filter((r) => r.outcome === 'victory').length;
  const dur = rs.filter((r) => r.outcome === 'victory').reduce((a, r) => a + r.ticks, 0) / Math.max(1, v) / 3600;
  const biome = rs.reduce((a, r) => a + r.biome, 0) / rs.length;
  console.log(`  ${id.padEnd(10)} vittorie ${String(v).padStart(4)}/${rs.length} (${((100 * v) / rs.length).toFixed(0)}%)  bioma medio ${biome.toFixed(1)}  durata vittorie ${dur.toFixed(1)} min`);
}

const deathsAt = new Map<string, number>();
for (const r of results) if (r.outcome === 'dead') { const k = `${r.biome}.${r.layer}`; deathsAt.set(k, (deathsAt.get(k) ?? 0) + 1); }
console.log(`morti per bioma.strato ${[...deathsAt.entries()].sort((a, b) => parseFloat(a[0]) - parseFloat(b[0])).map(([l, n]) => `${l}:${n}`).join(' ')}`);

for (const r of results.filter((x) => x.outcome === 'stuck' || x.outcome === 'timeout' || x.outcome === 'crash').slice(0, 8)) {
  console.log(`  ${r.outcome} ${r.seed} bioma ${r.biome} strato ${r.layer} ${r.where}`);
}

const taken = new Map<string, number>();
const won = new Map<string, number>();
for (const r of results) {
  for (const id of r.relics) {
    taken.set(id, (taken.get(id) ?? 0) + 1);
    if (r.outcome === 'victory') won.set(id, (won.get(id) ?? 0) + 1);
  }
}
console.log('\nreliquie (prese / vittorie con la reliquia):');
const rows = RELICS.map((rel) => [rel.id, taken.get(rel.id) ?? 0, won.get(rel.id) ?? 0] as const).sort((a, b) => b[1] - a[1]);
for (const [id, n, v] of rows) console.log(`  ${id.padEnd(22)} ${String(n).padStart(4)}  ${n ? `${((100 * v) / n).toFixed(0)}%` : '-'}`);

// ---------------- Boss (`bossi`): quante volte raggiunto, battuto, durata dello scontro ----------------
if (args.includes('bossi')) {
  const all = results.flatMap((r) => r.fights);
  const ids = [...new Set(all.map((f) => f.id))];
  const rows = ids.map((id) => {
    const fs = all.filter((f) => f.id === id);
    const won = fs.filter((f) => f.won);
    return { id, n: fs.length, rate: won.length / fs.length, secs: won.reduce((a, f) => a + f.ticks, 0) / Math.max(1, won.length) / 60, dmg: fs.reduce((a, f) => a + f.dmg, 0) / fs.length };
  }).sort((a, b) => a.rate - b.rate);
  console.log('\nboss (scontri, battuto, durata media delle vittorie, vita persa media):');
  for (const r of rows) console.log(`  ${r.id.padEnd(14)} ${String(r.n).padStart(4)}  ${(r.rate * 100).toFixed(0).padStart(3)}%  ${r.secs.toFixed(0).padStart(4)} s  ${r.dmg.toFixed(0).padStart(4)}`);
}

// ---------------- Telemetria (`telemetria`, facoltativo `out=file.md`) ----------------
if (args.includes('telemetria')) {
  // Win-rate di chi ha raggiunto ciascun bioma: è l'atteso per un oggetto preso lì.
  const reachOf = (rs: Result[]) => BIOMES.map((b) => {
    const reached = rs.filter((r) => r.biome >= b.index);
    return reached.filter((r) => r.outcome === 'victory').length / Math.max(1, reached.length);
  });
  const reachWin = reachOf(results);
  // Le reliquie di uno Strumento si confrontano con le run di quello Strumento (altrimenti misurano lo Strumento).
  const reachByWeapon = Object.fromEntries(WEAPON_IDS.map((wid) => [wid, reachOf(results.filter((r) => r.weapon === wid))]));
  const reachFor = (id: string, b: number) => {
    const wid = RELIC_BY_ID[id]?.weapon;
    return wid ? reachByWeapon[wid][b] : reachWin[b];
  };
  const MIN_N = 30;
  const LIMIT = 0.12;
  type Row = { id: string; kind: string; n: number; runs: number; actual: number; expected: number; delta: number; flag: string };
  const table = (kind: string, ids: string[], at: (r: Result) => Record<string, number>): Row[] =>
    ids.map((id) => {
      const rs = results.filter((r) => at(r)[id] !== undefined);
      const actual = rs.filter((r) => r.outcome === 'victory').length / Math.max(1, rs.length);
      const expected = rs.reduce((a, r) => a + reachFor(id, at(r)[id]), 0) / Math.max(1, rs.length);
      const delta = actual - expected;
      const flag = rs.length === 0 ? 'mai vista' : rs.length < MIN_N ? '' : delta > LIMIT ? 'FORTE' : delta < -LIMIT ? 'DEBOLE' : '';
      return { id, kind, n: rs.length, runs: results.length, actual, expected, delta, flag };
    });
  const calibrate = (rows: Row[]): Row[] => {
    const big = rows.filter((r) => r.n >= MIN_N);
    const bias = big.reduce((a, r) => a + r.delta * r.n, 0) / Math.max(1, big.reduce((a, r) => a + r.n, 0));
    return rows.map((r) => {
      const delta = r.delta - bias;
      const flag = r.n === 0 ? 'mai vista' : r.n < MIN_N ? '' : delta > LIMIT ? 'FORTE' : delta < -LIMIT ? 'DEBOLE' : '';
      return { ...r, expected: r.expected + bias, delta, flag };
    });
  };
  const relicRows = calibrate(table('reliquia', RELICS.map((r) => r.id), (r) => r.relicAt));
  const boonRows = calibrate(table('dono', BOONS.map((b) => b.id), (r) => r.boonAt));
  const pctS = (x: number) => `${(x * 100).toFixed(0)}%`;
  const fmt = (r: Row) => `| ${r.id} | ${r.kind} | ${r.n} (${pctS(r.n / r.runs)}) | ${pctS(r.actual)} | ${pctS(r.expected)} | ${r.delta >= 0 ? '+' : ''}${(r.delta * 100).toFixed(0)} | ${r.flag} |`;
  const flagged = [...relicRows, ...boonRows].filter((r) => r.flag).sort((a, b) => b.delta - a.delta);
  const lines = [
    `# Telemetria — ${results.length} run, bot ${policy === CAREFUL ? 'prudente' : 'aggressivo'}, Contrappunto ${manual ?? grade}`,
    '',
    `Vittorie ${pctS(count('victory') / results.length)}. Win-rate di chi raggiunge il bioma: ${BIOMES.map((b, i) => `${b.id} ${pctS(reachWin[i])}`).join(', ')}.`,
    `Soglia: almeno ${MIN_N} run con l'oggetto e scarto dall'atteso oltre ±${LIMIT * 100} punti. L'atteso è il win-rate di chi raggiunge il bioma in cui l'oggetto è stato preso, più lo scarto medio di tutti gli oggetti dello stesso tipo (chi raccoglie è già sopravvissuto un po' di più).`,
    '',
    '| Oggetto | Tipo | Run con l\'oggetto | Vittorie | Attese | Scarto | Esito |',
    '|---|---|---|---|---|---|---|',
    ...flagged.map(fmt),
    '',
    '## Tutti gli oggetti',
    '',
    '| Oggetto | Tipo | Run con l\'oggetto | Vittorie | Attese | Scarto | Esito |',
    '|---|---|---|---|---|---|---|',
    ...[...relicRows, ...boonRows].sort((a, b) => b.delta - a.delta).map(fmt),
  ];
  console.log(`\ntelemetria: ${flagged.length} oggetti fuori soglia o mai visti`);
  for (const r of flagged) console.log(`  ${r.flag.padEnd(9)} ${r.kind.padEnd(9)} ${r.id.padEnd(24)} n=${r.n} vittorie ${pctS(r.actual)} attese ${pctS(r.expected)}`);
  const out = args.find((a: string) => a.startsWith('out='))?.slice(4);
  if (out) require('fs').writeFileSync(out, lines.join('\n') + '\n');
}

if (count('crash') > 0 || count('stuck') > 0) process.exitCode = 1;
