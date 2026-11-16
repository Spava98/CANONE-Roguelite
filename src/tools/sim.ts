/**
 * Simulazione headless: `npm run sim -- [numero di run] [prudente]`.
 * Il bot gioca run complete e il report segnala crash, blocchi, durata e frequenza delle reliquie.
 */
import { World } from '../game/sim/world';
import { ALL_RELICS as RELICS } from '../data/relics';
import { WEAPON_IDS, type WeaponId } from '../data/weapons';
import { BIOMES } from '../data/biomes';
import { AGGRESSIVE, CAREFUL, botInput } from './bot';

/** Gira con Node (vite-node): il tsconfig del browser non conosce `process`. */
declare const process: { argv: string[]; exitCode?: number };

const args = process.argv.slice(2).filter((a: string) => a !== '--');
const runs = Number(args.find((a: string) => /^\d+$/.test(a)) ?? 200);
const policy = args.includes('prudente') ? CAREFUL : AGGRESSIVE;
const only = WEAPON_IDS.find((id) => args.includes(id));
const MAX_TICKS = 60 * 60 * 60;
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
}

function playOne(seed: string, weapon: WeaponId): Result {
  const w = new World(seed, { weapon });
  let lastNode = w.node.id;
  let roomTicks = 0;
  let bossReached = false;
  let outcome: Result['outcome'] = 'timeout';
  try {
    for (let i = 0; i < MAX_TICKS; i++) {
      w.step(botInput(w, policy));
      w.events.length = 0;
      if (w.node.kind === 'boss') bossReached = true;
      if (w.phase === 'dead' || w.phase === 'victory') {
        outcome = w.phase;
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
    boons: w.boons.length, kills: w.kills, chords: w.chords, bossReached,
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

console.log(`\nCANONE — simulazione di ${runs} run (${policy === CAREFUL ? 'bot prudente' : 'bot aggressivo'}) in ${secs.toFixed(1)} s\n`);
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

if (count('crash') > 0 || count('stuck') > 0) process.exitCode = 1;
