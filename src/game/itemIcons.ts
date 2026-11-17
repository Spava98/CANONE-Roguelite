import { hashString, Rng } from '../engine/rng';
import { makeCanvas } from '../engine/renderer';
import { RELIC_BY_ID, RELIC_RARITY_COLOR, type RelicRarity } from '../data/relics';
import { BOON_BY_ID, TIMBRO_COLOR, type TimbroId } from '../data/boons';
import { PARTITURA_BY_ID } from '../data/partiture';
import { STATUSES, type StatusId } from '../data/statuses';
import type { EffectDef, Modifiers, StatId } from './effects/types';

/**
 * Icone degli oggetti, tutte generate dai dati: il simbolo centrale dice cosa fa l'oggetto
 * (dal primo effetto o modificatore), la cornice dice che tipo di oggetto è e quanto è raro,
 * i dettagli dello sfondo vengono dall'id e rendono ogni icona unica.
 */

/** Simboli 7x7: '#' pieno. */
export const GLYPHS: Record<string, string[]> = {
  sword: ['......#', '.....#.', '#...#..', '.#.#...', '..#....', '.#.#...', '#...#..'],
  heart: ['.##.##.', '#######', '#######', '#######', '.#####.', '..###..', '...#...'],
  shield: ['#######', '#.....#', '#.###.#', '#.###.#', '.#.#.#.', '..#.#..', '...#...'],
  echo: ['#......', '.#..#..', '..#..#.', '..#..#.', '..#..#.', '.#..#..', '#......'],
  chord: ['.....##', '.....##', '...##..', '...##..', '.##....', '.##....', '.......'],
  flame: ['...#...', '..##...', '..###..', '.#####.', '.##.##.', '.#...#.', '..###..'],
  bolt: ['....##.', '...##..', '..##...', '.#####.', '...##..', '..##...', '.##....'],
  drop: ['...#...', '...#...', '..###..', '.#####.', '.#####.', '.#####.', '..###..'],
  bubble: ['.##....', '#..#...', '#..#.#.', '.##.#.#', '.....#.', '..##...', '..##...'],
  star: ['...#...', '...#...', '#######', '.#####.', '..###..', '.##.##.', '#.....#'],
  target: ['.#####.', '#.....#', '#.###.#', '#.#.#.#', '#.###.#', '#.....#', '.#####.'],
  crack: ['#..#...', '.#..#..', '..##..#', '...#.#.', '..#.#..', '.#...#.', '#.....#'],
  burst: ['#..#..#', '.#.#.#.', '..###..', '#######', '..###..', '.#.#.#.', '#..#..#'],
  ring: ['..###..', '.#...#.', '#.....#', '#..#..#', '#.....#', '.#...#.', '..###..'],
  arrow: ['...#...', '....#..', '.....#.', '#######', '.....#.', '....#..', '...#...'],
  coin: ['..###..', '.#####.', '##.#.##', '##.#.##', '##.#.##', '.#####.', '..###..'],
  hourglass: ['#######', '.#...#.', '..#.#..', '...#...', '..#.#..', '.#.#.#.', '#######'],
  fist: ['...#...', '..###..', '.#####.', '...#...', '...#...', '...#...', '...#...'],
  wave: ['.......', '.##....', '#..#..#', '....##.', '.##....', '#..#..#', '....##.'],
  snow: ['.#...#.', '..#.#..', '#..#..#', '.##.##.', '#..#..#', '..#.#..', '.#...#.'],
  hammer: ['.#####.', '.#####.', '.#####.', '...#...', '...#...', '...#...', '...#...'],
  eye: ['.......', '..###..', '.#...#.', '#..#..#', '.#...#.', '..###..', '.......'],
  metronome: ['...#...', '..#.#..', '..#.#..', '.#.#.#.', '.#..##.', '#.....#', '#######'],
  bell: ['...#...', '..###..', '.#####.', '.#####.', '.#####.', '#######', '...#...'],
  scroll: ['.######', '#.....#', '.#.##.#', '.#....#', '.#.##.#', '.#.....', '..#####'],
  spores: ['#..#..#', '.......', '..#.#..', '#..#..#', '..#.#..', '.......', '#..#..#'],
  mask: ['#######', '#.#.#.#', '#######', '#.....#', '.#...#.', '..###..', '.......'],
  stack: ['..###..', '.......', '.#####.', '.......', '#######', '.......', '#######'],
  rune: ['#.....#', '.#...#.', '..#.#..', '...#...', '..#.#..', '.#.#.#.', '#..#..#'],
  bow: ['##.....', '#.#....', '#..#..#', '#...##.', '#..#.#.', '#.#....', '##.....'],
  wing: ['#......', '##.....', '###....', '####...', '#####..', '.#####.', '..#####'],
  // Emblemi dei Timbri (doni a terra, porte, piedistalli).
  ottoni: ['#......', '##.....', '#.#####', '#.#...#', '#.#####', '##.....', '#......'],
  organo: ['.#.....', '.#.#...', '.#.#.#.', '##.#.#.', '##.##.#', '#######', '#######'],
  archi: ['..##...', '.#..#..', '.#.....', '..##...', '....#..', '.#..#..', '..##...'],
  legni: ['.....##', '....###', '...###.', '..###..', '.###...', '.#.....', '#......'],
  percussioni: ['#.....#', '.#...#.', '#######', '#.....#', '#######', '#.....#', '#######'],
  coro: ['..###..', '.#...#.', '#.#.#.#', '#.....#', '#.###.#', '.#...#.', '..###..'],
};

const C = {
  damage: '#ff6b6b', defense: '#8fd6ff', echo: '#c4a6ff', chord: '#ffcf5c', economy: '#ffd27a',
  move: '#9dff9a', heal: '#ff6b81', time: '#d8e0ff', rule: '#f1e6c0', bell: '#e8c890', wind: '#9be7ff',
};

const STAT_GLYPH: Record<StatId, [string, string]> = {
  damage: ['sword', C.damage], damageFlat: ['sword', C.damage], echoDamage: ['echo', C.echo], voices: ['echo', C.echo],
  echoDelayBeats: ['echo', C.echo], heavyDamage: ['hammer', C.damage], onBeatDamage: ['metronome', C.chord],
  critChance: ['eye', C.damage], critMult: ['eye', C.damage], speed: ['wing', C.move], dashCooldown: ['arrow', C.move],
  maxHp: ['heart', C.heal], damageTaken: ['shield', C.defense], chordDamage: ['chord', C.chord], chordRadius: ['chord', C.chord],
  chordWindow: ['chord', C.chord], notesGain: ['coin', C.economy], shopPrice: ['coin', C.economy],
  burnDamage: ['flame', STATUSES.burn.color], statusDuration: ['hourglass', C.time], chainDamage: ['bolt', STATUSES.charge.color],
  chainJumps: ['bolt', STATUSES.charge.color], bleedDamage: ['drop', STATUSES.bleed.color], poisonDamage: ['bubble', STATUSES.poison.color],
  poisonMax: ['bubble', STATUSES.poison.color], stunDuration: ['star', STATUSES.stun.color], reactionDamage: ['burst', C.damage],
  enemyProjSpeed: ['shield', C.defense], statusStacks: ['stack', C.rule], parryWindow: ['shield', C.chord], enemySpeed: ['hourglass', C.time],
  playerDamage: ['mask', C.echo], weaponRange: ['arrow', C.damage], chargeSpeed: ['bow', C.move], arrowPierce: ['bow', C.damage],
  detonateDamage: ['burst', C.damage], bellMax: ['bell', C.bell], bellRadius: ['bell', C.bell], bellDamage: ['bell', C.bell],
  beamRange: ['wave', C.wind], pulseDamage: ['wave', C.wind], fiatoGain: ['wave', C.wind], partituraCost: ['scroll', C.wind],
};

const STATUS_GLYPH: Record<StatusId, string> = {
  burn: 'flame', charge: 'bolt', bleed: 'drop', poison: 'bubble', stun: 'star', wet: 'drop', mark: 'target', frail: 'crack',
};

function effectGlyph(e: EffectDef): [string, string] {
  switch (e.do) {
    case 'explode': return ['burst', C.damage];
    case 'strike': return ['sword', C.damage];
    case 'spread': return ['spores', STATUSES[e.status].color];
    case 'status': return [STATUS_GLYPH[e.status], STATUSES[e.status].color];
    case 'chain': return ['bolt', STATUSES.charge.color];
    case 'heal': return ['heart', C.heal];
    case 'resetDash': return ['arrow', C.move];
    case 'notes': return ['coin', C.economy];
    case 'delay': return e.effects[0] ? effectGlyph(e.effects[0]) : ['hourglass', C.time];
    case 'nova': return ['ring', C.chord];
    case 'empower': return ['fist', C.damage];
    case 'fiato': return ['wave', C.wind];
    case 'shot': return ['arrow', C.chord];
    case 'freeze': return ['snow', C.defense];
    case 'chordAt': return ['chord', C.chord];
    case 'zone': return ['ring', e.status ? STATUSES[e.status].color : C.wind];
  }
}

/** Le statistiche in cui un valore più basso è un vantaggio. */
const LOWER_IS_BETTER = new Set<StatId>(['damageTaken', 'dashCooldown', 'shopPrice', 'enemyProjSpeed', 'enemySpeed', 'partituraCost']);

/** Simboli in ordine di importanza: prima le reazioni (cambiano il gioco), poi i modificatori, poi le regole. */
function glyphsOf(m: Modifiers): [string, string][] {
  const out: [string, string][] = [];
  for (const r of m.reactions ?? []) for (const e of r.effects) out.push(effectGlyph(e));
  if (m.dashStrike) out.push(['arrow', C.damage]);
  for (const mod of m.mods ?? []) {
    const g = STAT_GLYPH[mod.stat];
    // Un moltiplicatore sotto 1 su una statistica "buona" è un malus: il colore lo segnala.
    const bad = mod.mul !== undefined && mod.mul < 1 && !LOWER_IS_BETTER.has(mod.stat);
    out.push([g[0], bad ? '#b05cff' : g[1]]);
  }
  if ((m.flags?.length ?? 0) > 0) out.push(['rune', C.rule]);
  if (out.length === 0) out.push(['rune', C.rule]);
  return out;
}

export type IconKind = 'relic' | 'boon' | 'partitura' | 'timbro';

/** Icona come matrice di caratteri e palette: pura, quindi verificabile nei test. */
export interface IconData {
  rows: string[];
  palette: Record<string, string>;
}

export const ICON_SIZE = 13;
const S = ICON_SIZE;

const PARTITURA_GLYPH: Record<string, string> = {
  crescendo: 'fist', unisono: 'echo', fermata: 'hourglass', fortissimo: 'burst',
  coda: 'chord', tremolo: 'wave', respiro: 'heart', pausa: 'snow',
};

function shade(hex: string, k: number): string {
  const n = parseInt(hex.slice(1), 16);
  const f = (v: number) => Math.max(0, Math.min(255, Math.round(k >= 0 ? v + (255 - v) * k : v * (1 + k))));
  return `#${((1 << 24) | (f((n >> 16) & 255) << 16) | (f((n >> 8) & 255) << 8) | f(n & 255)).toString(16).slice(1)}`;
}

/**
 * Compone un'icona 13x13. Codici: 'f' cornice, 'F' luce della cornice, 'b' sfondo,
 * 'd' trama dello sfondo, 's' scintille, 'g' simbolo, 'p' segno secondario, '.' vuoto.
 */
export function buildIconData(kind: IconKind, id: string): IconData {
  const rng = new Rng(hashString(`icon::${kind}::${id}`));
  const grid: string[][] = Array.from({ length: S }, () => Array<string>(S).fill('b'));
  let frame = '#c8d0ff';
  let glyph = 'rune';
  let glyphColor = C.rule;
  let pip: string | null = null;
  let shape: 'square' | 'round' | 'scroll' | 'jagged' | 'double' | 'star' = 'square';
  let level = 0;

  if (kind === 'relic') {
    const r = RELIC_BY_ID[id];
    const rarity: RelicRarity = r?.rarity ?? 'common';
    frame = RELIC_RARITY_COLOR[rarity];
    const gl = glyphsOf(r ?? {});
    [glyph, glyphColor] = gl[0];
    const second = gl.find((g) => g[0] !== glyph);
    pip = second ? second[1] : null;
    shape = rarity === 'dissonance' ? 'jagged' : rarity === 'fusion' ? 'double' : rarity === 'unique' ? 'star' : 'square';
    level = rarity === 'rare' ? 1 : rarity === 'legendary' ? 2 : 0;
  } else if (kind === 'boon') {
    const b = BOON_BY_ID[id];
    frame = TIMBRO_COLOR[b?.timbro ?? 'ottoni'];
    const gl = glyphsOf(b ?? {});
    [glyph, glyphColor] = gl[0];
    const second = gl.find((g) => g[0] !== glyph);
    pip = b?.duo ? TIMBRO_COLOR[b.duo[1]] : second ? second[1] : null;
    shape = 'round';
  } else if (kind === 'partitura') {
    frame = PARTITURA_BY_ID[id]?.color ?? '#9be7ff';
    glyph = PARTITURA_GLYPH[id] ?? 'scroll';
    glyphColor = '#ffffff';
    shape = 'scroll';
  } else {
    frame = TIMBRO_COLOR[id as TimbroId] ?? '#ffffff';
    glyph = id;
    glyphColor = frame;
    shape = 'round';
  }

  // Sfondo: una delle otto trame, scelta dall'id.
  const pattern = rng.int(8);
  for (let y = 1; y < S - 1; y++) {
    for (let x = 1; x < S - 1; x++) {
      const on =
        pattern === 0 ? (x + y) % 4 === 0 :
        pattern === 1 ? (x - y + 13) % 4 === 0 :
        pattern === 2 ? x % 3 === 0 && y % 3 === 0 :
        pattern === 3 ? (x * y) % 5 === 1 :
        pattern === 4 ? y % 3 === 1 && x % 2 === 0 :
        pattern === 5 ? x % 3 === 1 && y % 2 === 0 :
        pattern === 6 ? (x + 2 * y) % 5 === 0 :
        (x ^ y) % 5 === 2;
      if (on) grid[y][x] = 'd';
    }
  }
  // Scintille: tre o quattro pixel attorno al simbolo, in posizioni scelte dall'id.
  const ringPts: [number, number][] = [];
  for (let y = 1; y < S - 1; y++) for (let x = 1; x < S - 1; x++) if (x < 3 || x > 9 || y < 3 || y > 9) ringPts.push([x, y]);
  const nSpark = 3 + rng.int(2);
  for (let i = 0; i < nSpark; i++) {
    const [x, y] = ringPts[rng.int(ringPts.length)];
    grid[y][x] = 's';
  }

  // Cornice.
  for (let i = 0; i < S; i++) {
    grid[0][i] = grid[S - 1][i] = 'f';
    grid[i][0] = grid[i][S - 1] = 'f';
  }
  for (let i = 1; i < S - 1; i++) grid[0][i] = 'F';
  if (shape === 'round') {
    const cut: [number, number][] = [[0, 0], [1, 0], [0, 1], [S - 1, 0], [S - 2, 0], [S - 1, 1], [0, S - 1], [1, S - 1], [0, S - 2], [S - 1, S - 1], [S - 2, S - 1], [S - 1, S - 2]];
    for (const [x, y] of cut) grid[y][x] = '.';
    for (const [x, y] of [[1, 1], [S - 2, 1], [1, S - 2], [S - 2, S - 2]] as [number, number][]) grid[y][x] = 'f';
  } else if (shape === 'scroll') {
    for (let y = 0; y < S; y++) {
      grid[y][1] = 'F';
      grid[y][S - 2] = 'F';
    }
  } else if (shape === 'jagged') {
    for (let i = 1; i < S - 1; i += 2) {
      grid[0][i] = '.';
      grid[S - 1][i] = '.';
    }
  } else if (shape === 'double') {
    for (let i = 2; i < S - 2; i++) {
      grid[2][i] = grid[S - 3][i] = 'F';
      grid[i][2] = grid[i][S - 3] = 'F';
    }
  } else if (shape === 'star') {
    for (const [x, y] of [[0, 0], [S - 1, 0], [0, S - 1], [S - 1, S - 1], [1, 1], [S - 2, 1], [1, S - 2], [S - 2, S - 2]] as [number, number][]) grid[y][x] = 'F';
  }
  // Rarità delle reliquie: pallini sul lato alto.
  for (let i = 0; i < level; i++) grid[1][5 + i * 2] = 'F';

  // Simbolo al centro.
  const g = GLYPHS[glyph] ?? GLYPHS.rune;
  for (let y = 0; y < 7; y++) for (let x = 0; x < 7; x++) if (g[y][x] === '#') grid[3 + y][3 + x] = 'g';
  // Segno secondario: un 2x2 in basso a destra con il colore del secondo effetto.
  if (pip) for (const [x, y] of [[10, 10], [11, 10], [10, 11], [11, 11]] as [number, number][]) grid[y][x] = 'p';

  const tones = [-0.82, -0.78, -0.86, -0.74];
  const bg = shade(frame, tones[rng.int(tones.length)]);
  return {
    rows: grid.map((r) => r.join('')),
    palette: { f: frame, F: shade(frame, 0.45), b: bg, d: shade(frame, -0.62), s: shade(frame, 0.2), g: glyphColor, p: pip ?? glyphColor },
  };
}

const canvasCache = new Map<string, HTMLCanvasElement>();
const urlCache = new Map<string, string>();

/** Icona su canvas con contorno scuro (1 px attorno), per il gioco. */
export function itemIcon(kind: IconKind, id: string): HTMLCanvasElement {
  const key = `${kind}:${id}`;
  let cv = canvasCache.get(key);
  if (cv) return cv;
  const d = buildIconData(kind, id);
  cv = makeCanvas(S + 2, S + 2);
  const g = cv.getContext('2d')!;
  const solid = (x: number, y: number) => x >= 0 && y >= 0 && x < S && y < S && d.rows[y][x] !== '.';
  g.fillStyle = '#05060c';
  for (let y = -1; y <= S; y++) {
    for (let x = -1; x <= S; x++) {
      if (!solid(x, y) && (solid(x - 1, y) || solid(x + 1, y) || solid(x, y - 1) || solid(x, y + 1))) g.fillRect(x + 1, y + 1, 1, 1);
    }
  }
  for (let y = 0; y < S; y++) {
    for (let x = 0; x < S; x++) {
      const ch = d.rows[y][x];
      if (ch === '.') continue;
      g.fillStyle = d.palette[ch];
      g.fillRect(x + 1, y + 1, 1, 1);
    }
  }
  canvasCache.set(key, cv);
  return cv;
}

/** Icona come immagine per le schermate HTML (carte, pausa). */
export function itemIconUrl(kind: IconKind, id: string): string {
  const key = `${kind}:${id}`;
  let u = urlCache.get(key);
  if (!u) {
    u = itemIcon(kind, id).toDataURL();
    urlCache.set(key, u);
  }
  return u;
}

/** Simbolo e colore principali di un oggetto (inventario compatto dell'HUD). */
export function itemGlyph(kind: 'relic' | 'boon', id: string): { glyph: string; color: string } {
  const m: Modifiers | undefined = kind === 'relic' ? RELIC_BY_ID[id] : BOON_BY_ID[id];
  const [glyph, color] = glyphsOf(m ?? {})[0];
  return { glyph, color };
}
