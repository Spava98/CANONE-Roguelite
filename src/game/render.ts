import { HUB_NPCS, HUB_PORTAL, HUB_SPAWN } from '../data/hub';
import { npcFrame } from './npcArt';
import { eventFrame } from './eventArt';
import { bossFrame } from './bossArt';
import { categoryIcon, itemIcon } from './itemIcons';
import type { ItemCategory } from '../data/itemArt';
import { ap } from './sim/boss';
import { PIT_WARN, chimeWarn, organWarn } from './sim/environment';
import { Renderer, VIEW_H, VIEW_W, makeCanvas } from '../engine/renderer';
import { buildSprite, tinted, type Sprite } from '../engine/sprites';
import { drawPassage } from './passage';
import { drawText, drawTextShadow, textWidth } from '../engine/font';
import { Rng, hashString } from '../engine/rng';
import { TAU, clamp, lerp } from '../engine/math';
import { SPRITES } from '../data/sprites';
import { type SwingDef, type DiapasonDef, type ArcoDef, type MetronomoDef } from '../data/weapons';
import { TIMBRO_COLOR } from '../data/boons';
import { BOSSES } from '../data/bosses';
import { STATUSES, STATUS_IDS } from '../data/statuses';
import { PARTITURA_BY_ID } from '../data/partiture';
import { t } from '../data/i18n';
import { T } from './tuning';
import { ARENA, CENTER, type Actor, type Enemy, type Pedestal } from './sim/types';
import type { World } from './sim/world';
import type { MapNode } from './run/map';
import { VOICE_COLORS, type Fx } from './fx';

/** Tetti di disegno per lo scenario peggiore (endless profondo): proiettili con alone, fulmini per frame. */
const GLOW_BUDGET = 350;
const BOLT_BUDGET = 18;
const BOLT_FULL = [['#fff27a', 2], ['#ffffff', 1]] as const;
const BOLT_FAST = [['#fff27a', 2]] as const;

export interface HudInfo {
  fps: number;
  pad: boolean;
  /** Echi Perduti del profilo (HUD del Sagrato). */
  echi?: number;
  /** Modalità sviluppo (`?debug`): seed e FPS a schermo. */
  debug?: boolean;
  /** Nomi dei tasti scelti nei Comandi (font dell'HUD). */
  keys?: { interact: string; partitura: string };
}

/** Icone 7x7 disegnate da codice. */
const ICONS: Record<string, string[]> = {
  relic: ['...#...', '..###..', '.#####.', '#######', '.#####.', '..###..', '...#...'],
  boon: ['..###..', '.#####.', '#######', '#######', '#######', '.#####.', '..###..'],
  notes: ['...##..', '...#.#.', '...#...', '...#...', '.###...', '####...', '.##....'],
  heal: ['.##.##.', '#######', '#######', '#######', '.#####.', '..###..', '...#...'],
  shop: ['.#####.', '#.....#', '#.###.#', '#.#...#', '#.###.#', '#...#.#', '.#####.'],
  fountain: ['...#...', '..###..', '..###..', '.#####.', '.#####.', '#######', '.#####.'],
  boss: ['.#####.', '#######', '##.#.##', '#######', '.#####.', '.#.#.#.', '.......'],
  reroll: ['..###..', '.#...#.', '#.....#', '#..#..#', '....###', '.#...#.', '..###..'],
  note: ['.##', '.#.', '.#.', '##.', '##.'],
  score: ['#######', '#.....#', '#.###.#', '#.....#', '#.###.#', '#.....#', '#######'],
  event: ['.#####.', '##...##', '.....##', '...###.', '...#...', '.......', '...#...'],
  flame: ['.#.', '##.', '###', '.#.'],
  dash: ['..#..', '...#.', '#####', '...#.', '..#..'],
  breath: ['###..', '...#.', '####.', '.....', '##.#.'],
};

function makeGlow(size: number, color: string): HTMLCanvasElement {
  const c = makeCanvas(size, size);
  const g = c.getContext('2d')!;
  const grad = g.createRadialGradient(size / 2, size / 2, 0, size / 2, size / 2, size / 2);
  grad.addColorStop(0, color);
  grad.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = grad;
  g.fillRect(0, 0, size, size);
  return c;
}

function buildPillar(stone: readonly string[]): HTMLCanvasElement {
  const [body, light, dark, cap, capHi] = stone;
  const cv = makeCanvas(24, 36);
  const g = cv.getContext('2d')!;
  g.fillStyle = '#080a14';
  g.fillRect(3, 5, 18, 28);
  g.fillRect(1, 1, 22, 7);
  g.fillRect(1, 29, 22, 7);
  g.fillStyle = body;
  g.fillRect(4, 7, 16, 23);
  g.fillStyle = light;
  g.fillRect(5, 7, 4, 23);
  g.fillStyle = dark;
  g.fillRect(16, 7, 4, 23);
  g.fillStyle = cap;
  g.fillRect(2, 2, 20, 5);
  g.fillStyle = capHi;
  g.fillRect(2, 2, 20, 1);
  g.fillStyle = dark;
  g.fillRect(2, 30, 20, 5);
  return cv;
}

/** Campana del Campanile, appesa a una trave. */
function buildChime(): HTMLCanvasElement {
  const cv = makeCanvas(22, 26);
  const g = cv.getContext('2d')!;
  g.fillStyle = '#3a2a18';
  g.fillRect(2, 0, 18, 3);
  g.fillStyle = '#1a1008';
  g.fillRect(10, 3, 2, 3);
  const rows = [6, 8, 10, 12, 12, 14, 14, 16, 16, 18, 18, 20];
  rows.forEach((wdt, i) => {
    g.fillStyle = '#1a1008';
    g.fillRect(11 - wdt / 2 - 1, 6 + i, wdt + 2, 1);
    g.fillStyle = i > 9 ? '#8a6a40' : '#c8a070';
    g.fillRect(11 - wdt / 2, 6 + i, wdt, 1);
    g.fillStyle = '#f0d8a0';
    g.fillRect(11 - wdt / 2 + 1, 6 + i, 1, 1);
  });
  g.fillStyle = '#1a1008';
  g.fillRect(9, 18, 4, 4);
  return cv;
}

/** Canna d'organo: tre tubi d'ottone di altezze diverse con le bocche scure. */
function buildOrgan(): HTMLCanvasElement {
  const cv = makeCanvas(20, 34);
  const g = cv.getContext('2d')!;
  const tubes: [number, number][] = [[1, 22], [7, 32], [13, 26]];
  for (const [x, h] of tubes) {
    const y = 34 - h;
    g.fillStyle = '#1a1008';
    g.fillRect(x - 1, y - 1, 7, h + 1);
    g.fillStyle = '#a8742a';
    g.fillRect(x, y, 5, h);
    g.fillStyle = '#ffd27a';
    g.fillRect(x + 1, y, 1, h);
    g.fillStyle = '#6a4418';
    g.fillRect(x + 4, y, 1, h);
    g.fillStyle = '#1a1008';
    g.fillRect(x + 1, y + Math.round(h * 0.55), 3, 2);
  }
  g.fillStyle = '#5a3e18';
  g.fillRect(0, 30, 20, 4);
  return cv;
}

/** Bordo rosso della vita bassa. */
function buildLowHpVignette(): HTMLCanvasElement {
  const cv = makeCanvas(VIEW_W, VIEW_H);
  const g = cv.getContext('2d')!;
  const grad = g.createRadialGradient(VIEW_W / 2, VIEW_H / 2, 80, VIEW_W / 2, VIEW_H / 2, 280);
  grad.addColorStop(0, 'rgba(220,30,60,0)');
  grad.addColorStop(1, 'rgba(220,30,60,0.65)');
  g.fillStyle = grad;
  g.fillRect(0, 0, VIEW_W, VIEW_H);
  return cv;
}

/** Sotto questa frazione di vita l'HUD avverte (bordo rosso, barra che lampeggia). */
export const LOW_HP = 0.25;

function buildVignette(): HTMLCanvasElement {
  const cv = makeCanvas(VIEW_W, VIEW_H);
  const g = cv.getContext('2d')!;
  const grad = g.createRadialGradient(VIEW_W / 2, VIEW_H / 2, 90, VIEW_W / 2, VIEW_H / 2, 300);
  grad.addColorStop(0, 'rgba(3,4,10,0)');
  grad.addColorStop(1, 'rgba(3,4,10,0.72)');
  g.fillStyle = grad;
  g.fillRect(0, 0, VIEW_W, VIEW_H);
  return cv;
}

/** Schiarisce (k>0) o scurisce (k<0) un colore #rrggbb. */
function shadeHex(hex: string, k: number): string {
  const n = parseInt(hex.slice(1), 16);
  const f = (v: number) => Math.max(0, Math.min(255, Math.round(k >= 0 ? v + (255 - v) * k : v * (1 + k))));
  const r = f((n >> 16) & 255), g = f((n >> 8) & 255), b = f(n & 255);
  return `#${((1 << 24) | (r << 16) | (g << 8) | b).toString(16).slice(1)}`;
}

/** Pavimento della stanza: lastre, crepe e pozze dal layout, variazioni dal seed (solo estetica). */
function buildFloor(w: World): HTMLCanvasElement {
  const cv = makeCanvas(VIEW_W, VIEW_H);
  const g = cv.getContext('2d')!;
  const r = new Rng(hashString(`${w.seed}::floor::${w.node.id}`));
  const aw = ARENA.x1 - ARENA.x0;
  const ah = ARENA.y1 - ARENA.y0;
  const boss = w.node.kind === 'boss';
  const special = w.node.kind === 'shop' || w.node.kind === 'fountain';
  const P = w.biome.palette;

  g.fillStyle = P.bg;
  g.fillRect(0, 0, VIEW_W, VIEW_H);
  g.fillStyle = P.brick;
  for (let y = 0; y < VIEW_H; y += 8) {
    g.fillRect(0, y, VIEW_W, 1);
    for (let x = (y / 8) % 2 ? 8 : 0; x < VIEW_W; x += 16) g.fillRect(x, y, 1, 8);
  }

  const tiles = boss ? P.tiles.map((c) => shadeHex(c, -0.12)) : special ? P.tiles.map((c) => shadeHex(c, 0.1)) : P.tiles;
  for (let ty = ARENA.y0; ty < ARENA.y1; ty += 16) {
    for (let tx = ARENA.x0; tx < ARENA.x1; tx += 16) {
      g.fillStyle = r.pick(tiles);
      g.fillRect(tx, ty, Math.min(16, ARENA.x1 - tx), Math.min(16, ARENA.y1 - ty));
    }
  }
  g.fillStyle = P.grid;
  for (let ty = ARENA.y0; ty < ARENA.y1; ty += 16) g.fillRect(ARENA.x0, ty, aw, 1);
  for (let tx = ARENA.x0; tx < ARENA.x1; tx += 16) g.fillRect(tx, ARENA.y0, 1, ah);
  for (let i = 0; i < 260; i++) {
    g.fillStyle = r.chance(0.5) ? P.speck[0] : P.speck[1];
    g.fillRect(Math.floor(r.range(ARENA.x0, ARENA.x1)), Math.floor(r.range(ARENA.y0, ARENA.y1)), 1, 1);
  }
  g.strokeStyle = P.crack;
  g.lineWidth = 1;
  for (let i = 0; i < 12; i++) {
    let x = r.range(ARENA.x0 + 10, ARENA.x1 - 10);
    let y = r.range(ARENA.y0 + 10, ARENA.y1 - 10);
    g.beginPath();
    g.moveTo(x, y);
    for (let k = 0; k < 4; k++) {
      x += r.range(-7, 7);
      y += r.range(-5, 5);
      g.lineTo(x, y);
    }
    g.stroke();
  }

  g.save();
  g.beginPath();
  g.rect(ARENA.x0, ARENA.y0, aw, ah);
  g.clip();
  for (const pool of w.pools) {
    g.fillStyle = P.pool;
    g.beginPath();
    g.ellipse(pool.x, pool.y, pool.rx, pool.ry, 0, 0, TAU);
    g.fill();
    g.strokeStyle = P.poolEdge;
    g.stroke();
  }
  if (boss || w.node.kind === 'start') {
    g.strokeStyle = boss ? 'rgba(127,176,255,0.16)' : 'rgba(255,207,92,0.12)';
    for (const rad of [26, 44, 48, boss ? 90 : 0]) {
      if (!rad) continue;
      g.beginPath();
      g.arc(CENTER.x, CENTER.y, rad, 0, TAU);
      g.stroke();
    }
  }
  g.restore();

  const shade = g.createLinearGradient(0, ARENA.y0, 0, ARENA.y0 + 8);
  shade.addColorStop(0, 'rgba(0,0,0,0.45)');
  shade.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = shade;
  g.fillRect(ARENA.x0, ARENA.y0, aw, 8);
  g.fillStyle = P.wall;
  g.fillRect(ARENA.x0 - 2, ARENA.y0 - 8, aw + 4, 8);
  g.fillStyle = P.wallTop;
  g.fillRect(ARENA.x0 - 2, ARENA.y0 - 8, aw + 4, 1);
  g.strokeStyle = P.border;
  g.strokeRect(ARENA.x0 - 0.5, ARENA.y0 - 0.5, aw + 1, ah + 1);
  // Varco d'ingresso in basso.
  g.fillStyle = '#05060c';
  g.fillRect(CENTER.x - 12, ARENA.y1, 24, 4);
  return cv;
}

/** Angolo del diapason durante il fendente: parte da un lato dell'arco e spazza fino all'altro. */
function swingAngle(base: number, phase: number, t: number, s: SwingDef, idx: number): number {
  const dir = idx % 2 === 0 ? 1 : -1;
  const half = s.arc / 2;
  if (phase === 1) return base - dir * half;
  if (phase === 2) return base + dir * half * (clamp((t - s.windup) / s.active, 0, 1) * 2 - 1);
  if (phase === 3) return base + dir * half;
  return base;
}

/** Categoria della ricompensa di una stanza, disegnata sulla porta (null: icona di servizio). */
function nodeCategory(n: MapNode): ItemCategory | null {
  if (n.kind !== 'combat' && n.kind !== 'start') return null;
  switch (n.reward) {
    case 'relic': return 'reliquia';
    case 'boon': return 'dono';
    case 'notes': return 'note';
    case 'heal': return 'cura';
    case 'partitura': return 'partitura';
    default: return null;
  }
}

function nodeIcon(n: MapNode): { icon: string; color: string } {
  if (n.kind === 'shop') return { icon: 'shop', color: '#ffd27a' };
  if (n.kind === 'fountain') return { icon: 'fountain', color: '#6fd6ff' };
  if (n.kind === 'boss') return { icon: 'boss', color: '#ff5a7a' };
  if (n.kind === 'miniboss') return { icon: 'boss', color: '#c89aff' };
  if (n.kind === 'event') return { icon: 'event', color: '#c8d0ff' };
  switch (n.reward) {
    case 'relic': return { icon: 'relic', color: '#ffcf5c' };
    case 'boon': return { icon: 'boon', color: TIMBRO_COLOR[n.timbro ?? 'ottoni'] };
    case 'notes': return { icon: 'notes', color: '#ffd27a' };
    case 'heal': return { icon: 'heal', color: '#ff6b81' };
    case 'partitura': return { icon: 'score', color: '#9be7ff' };
    default: return { icon: 'relic', color: '#8c95bd' };
  }
}

/** Tasto per interagire da mostrare nei prompt: quello scelto, o Y col gamepad. */
const interactKey = (info: HudInfo): string => (info.pad ? 'Y' : info.keys?.interact ?? 'E');

const mapIconCache = new Map<string, HTMLCanvasElement>();

/** Icona di una stanza per la mappa della run (stesse icone delle porte), con l'ombra. */
export function mapNodeIcon(n: MapNode): HTMLCanvasElement {
  const { icon, color } = nodeIcon(n);
  const key = `${icon}|${color}`;
  let c = mapIconCache.get(key);
  if (c) return c;
  const rows = ICONS[icon] ?? ICONS.relic;
  c = makeCanvas(rows[0].length + 1, rows.length + 1);
  const g = c.getContext('2d')!;
  for (const [col, off] of [['#05060c', 1], [color, 0]] as const) {
    g.fillStyle = col;
    for (let y = 0; y < rows.length; y++) for (let x = 0; x < rows[0].length; x++) if (rows[y][x] === '#') g.fillRect(x + off, y + off, 1, 1);
  }
  mapIconCache.set(key, c);
  return c;
}

interface DrawItem {
  y: number;
  kind: number;
  idx: number;
}

export class GameView {
  private sprites: Record<string, Sprite> = {};
  private floor: HTMLCanvasElement | null = null;
  private floorKey = '';
  private pillars = new Map<string, HTMLCanvasElement>();
  private organ = buildOrgan();
  /** Intensità dello scuotimento scelta nelle opzioni (0–1). */
  shakeScale = 1;
  /** Telegrafi marcati (accessibilità): aree d'attacco più piene e bordi doppi. */
  boldTelegraphs = false;
  private chime = buildChime();
  private vignette = buildVignette();
  private lowHpVignette = buildLowHpVignette();
  /** Informazioni dell'HUD del frame in corso (anche per i prompt disegnati con le entità). */
  private info: HudInfo = { fps: 0, pad: false };
  /** Scatto pronto al frame precedente, e lampo della barra quando torna pronto. */
  private dashWasReady = true;
  private dashFlash = 0;
  private glowWarm = makeGlow(120, 'rgba(255,220,150,0.22)');
  private glowShot = makeGlow(16, 'rgba(255,70,110,0.75)');
  private glowGold = makeGlow(16, 'rgba(255,207,92,0.8)');
  private glowSoft = makeGlow(40, 'rgba(255,255,255,0.35)');
  private iconCache = new Map<string, HTMLCanvasElement>();
  private items: DrawItem[] = [];

  constructor(private r: Renderer) {
    for (const id in SPRITES) this.sprites[id] = buildSprite(SPRITES[id]);
  }

  private icon(name: string, color: string): HTMLCanvasElement {
    const key = `${name}|${color}`;
    let c = this.iconCache.get(key);
    if (c) return c;
    const rows = ICONS[name] ?? ICONS.relic;
    const w = rows[0].length;
    const h = rows.length;
    c = makeCanvas(w + 1, h + 1);
    const g = c.getContext('2d')!;
    for (const [col, off] of [['#05060c', 1], [color, 0]] as const) {
      g.fillStyle = col;
      for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (rows[y][x] === '#') g.fillRect(x + off, y + off, 1, 1);
    }
    this.iconCache.set(key, c);
    return c;
  }

  /** Barra sottile dell'HUD (alta 3 pixel) con il bordo scuro. */
  private drawBar(c: CanvasRenderingContext2D, x: number, y: number, wid: number, k: number, color: string): void {
    c.fillStyle = '#05060c';
    c.fillRect(x - 1, y - 1, wid + 2, 5);
    c.fillStyle = '#1a2440';
    c.fillRect(x, y, wid, 3);
    c.fillStyle = color;
    c.fillRect(x, y, Math.round(wid * clamp(k, 0, 1)), 3);
  }

  /** Icona unica di un oggetto, centrata. */
  private drawItem(c: CanvasRenderingContext2D, img: HTMLCanvasElement, cx: number, cy: number): void {
    c.drawImage(img, Math.round(cx - img.width / 2), Math.round(cy - img.height / 2));
  }

  private drawIcon(c: CanvasRenderingContext2D, name: string, color: string, cx: number, cy: number): void {
    const img = this.icon(name, color);
    c.drawImage(img, Math.round(cx - (img.width - 1) / 2), Math.round(cy - (img.height - 1) / 2));
  }

  private blit(c: CanvasRenderingContext2D, img: HTMLCanvasElement, x: number, footY: number, face: number, sx: number, sy: number): void {
    if (face === 1 && sx === 1 && sy === 1) {
      c.drawImage(img, Math.round(x - img.width / 2), Math.round(footY - img.height + 1));
      return;
    }
    c.save();
    c.translate(Math.round(x), Math.round(footY + 1));
    c.scale(face * sx, sy);
    c.drawImage(img, -img.width / 2, -img.height);
    c.restore();
  }

  private drawFork(c: CanvasRenderingContext2D, x: number, y: number, ang: number, color: string): void {
    const cx = Math.cos(ang);
    const cy = Math.sin(ang);
    const px = -cy * 1.5;
    const py = cx * 1.5;
    c.strokeStyle = color;
    c.lineWidth = 1;
    c.beginPath();
    c.moveTo(x + cx * 4, y + cy * 4);
    c.lineTo(x + cx * 9, y + cy * 9);
    c.moveTo(x + cx * 8 + px, y + cy * 8 + py);
    c.lineTo(x + cx * 14 + px, y + cy * 14 + py);
    c.moveTo(x + cx * 8 - px, y + cy * 8 - py);
    c.lineTo(x + cx * 14 - px, y + cy * 14 - py);
    c.stroke();
  }

  draw(w: World, fx: Fx, alpha: number, info: HudInfo): void {
    this.info = info;
    const key = `${w.seed}:${w.layoutVersion}`;
    if (key !== this.floorKey || !this.floor) {
      this.floor = buildFloor(w);
      this.floorKey = key;
    }
    const c = this.r.ctx;
    const mag = fx.trauma * fx.trauma * 7 * this.shakeScale;
    const sx = Math.round((fx.rand() * 2 - 1) * mag);
    const sy = Math.round((fx.rand() * 2 - 1) * mag);

    c.setTransform(1, 0, 0, 1, 0, 0);
    c.globalAlpha = 1;
    c.globalCompositeOperation = 'source-over';
    c.fillStyle = '#05060c';
    c.fillRect(0, 0, VIEW_W, VIEW_H);
    c.save();
    c.translate(sx, sy);
    c.drawImage(this.floor, 0, 0);
    this.drawSilences(c, w);
    this.drawPitsAndTolls(c, w);
    this.drawWater(c, w);
    this.drawDoors(c, w);
    this.drawGround(c, w, fx, alpha);
    this.drawProps(c, w, info);
    if (w.mode === 'hub') this.drawPortal(c, w);
    this.drawEntities(c, w, fx, alpha);
    this.drawProjectiles(c, w, alpha);
    this.drawBeams(c, w, alpha);
    this.drawWaves(c, w);
    this.drawEffects(c, fx);
    c.restore();

    if (w.freeze > 0) {
      c.fillStyle = 'rgba(160,190,255,0.16)';
      c.fillRect(0, 0, VIEW_W, VIEW_H);
    }
    c.drawImage(this.vignette, 0, 0);
    if (fx.flashA > 0) {
      c.globalAlpha = fx.flashA;
      c.fillStyle = fx.flashColor;
      c.fillRect(0, 0, VIEW_W, VIEW_H);
      c.globalAlpha = 1;
    }
    this.drawHud(c, w, fx, info);
    if (fx.fade > 0) {
      c.globalAlpha = fx.fade;
      c.fillStyle = '#05060c';
      c.fillRect(0, 0, VIEW_W, VIEW_H);
      c.globalAlpha = 1;
    }
    if (fx.passage.stage) {
      const hero = this.heroSprite(w);
      drawPassage(c, fx.passage, {
        hero: hero.img,
        voices: w.voices.map((_, i) => tinted(hero, VOICE_COLORS[i % VOICE_COLORS.length])),
        x: lerp(w.player.px, w.player.x, alpha),
        y: lerp(w.player.py, w.player.y, alpha),
        loop: w.loop,
      });
    }
  }

  /** Sprite del personaggio giocato (le Voci sono sue copie). */
  private heroSprite(w: World): Sprite {
    return this.sprites[`char_${w.character}`] ?? this.sprites.corifea;
  }

  /** Correnti animate e allagamento della seconda fase del boss. */
  private drawWater(c: CanvasRenderingContext2D, w: World): void {
    if (w.flooded) {
      c.fillStyle = 'rgba(60,140,200,0.12)';
      c.fillRect(ARENA.x0, ARENA.y0, ARENA.x1 - ARENA.x0, ARENA.y1 - ARENA.y0);
      c.fillStyle = 'rgba(160,220,255,0.10)';
      for (let y = ARENA.y0 + 6; y < ARENA.y1; y += 12) {
        const off = ((w.tick * 0.4 + y * 3) % 40) - 20;
        for (let x = ARENA.x0 + off; x < ARENA.x1; x += 40) c.fillRect(Math.round(x), y, 10, 1);
      }
    }
    for (const cur of w.currents) {
      c.save();
      c.beginPath();
      c.rect(cur.x, cur.y, cur.w, cur.h);
      c.clip();
      c.fillStyle = 'rgba(80,170,220,0.10)';
      c.fillRect(cur.x, cur.y, cur.w, cur.h);
      const step = 14;
      const off = ((w.tick * cur.strength) / 60) % step;
      const px = -cur.dy;
      const py = cur.dx;
      c.strokeStyle = 'rgba(170,230,255,0.32)';
      c.lineWidth = 1;
      c.beginPath();
      for (let gy = cur.y + step / 2; gy < cur.y + cur.h + step; gy += step) {
        for (let gx = cur.x + step / 2; gx < cur.x + cur.w + step; gx += step) {
          const bx = gx + cur.dx * (off - step / 2);
          const by = gy + cur.dy * (off - step / 2);
          c.moveTo(bx - cur.dx * 3 + px * 3, by - cur.dy * 3 + py * 3);
          c.lineTo(bx, by);
          c.lineTo(bx - cur.dx * 3 - px * 3, by - cur.dy * 3 - py * 3);
        }
      }
      c.stroke();
      c.restore();
    }
  }

  /** Porte sul muro in alto, con la ricompensa della stanza successiva. */
  private drawDoors(c: CanvasRenderingContext2D, w: World): void {
    const open = w.cleared && w.mode === 'run';
    for (const d of w.doors) {
      const n = w.map.nodes[d.nodeId];
      const { icon, color } = nodeIcon(n);
      const x = Math.round(d.x);
      c.fillStyle = '#05060c';
      c.fillRect(x - 12, 9, 24, ARENA.y0 - 9 + 1);
      if (open) {
        const pulse = 0.55 + 0.25 * Math.sin(w.tick * 0.12);
        c.globalAlpha = pulse;
        c.fillStyle = color;
        c.fillRect(x - 10, 11, 20, ARENA.y0 - 11);
        c.globalAlpha = 1;
        c.globalCompositeOperation = 'lighter';
        c.globalAlpha = 0.5 * pulse;
        c.drawImage(this.glowSoft, x - 20, 0);
        c.globalAlpha = 1;
        c.globalCompositeOperation = 'source-over';
      } else {
        c.fillStyle = '#0a0d1a';
        c.fillRect(x - 10, 11, 20, ARENA.y0 - 11);
        c.fillStyle = '#34448a';
        for (let bx = x - 8; bx <= x + 8; bx += 4) c.fillRect(bx, 11, 1, ARENA.y0 - 11);
      }
      c.fillStyle = n.cursed ? '#b05cff' : '#5567a6';
      c.fillRect(x - 12, 9, 24, 2);
      if (n.cursed) {
        c.fillRect(x - 12, 9, 2, ARENA.y0 - 9);
        c.fillRect(x + 10, 9, 2, ARENA.y0 - 9);
      }
      c.globalAlpha = open ? 1 : 0.45;
      const cat = nodeCategory(n);
      if (cat) this.drawItem(c, categoryIcon(cat, cat === 'dono' ? n.timbro ?? undefined : undefined), x, 8);
      else this.drawIcon(c, icon, color, x, 4);
      if (n.cursed) this.drawIcon(c, 'boss', '#b05cff', x + 10, 4);
      if (n.elite) this.drawIcon(c, 'boss', '#ff5a5a', x - 10, 4);
      c.globalAlpha = 1;
    }
  }

  private drawGround(c: CanvasRenderingContext2D, w: World, fx: Fx, alpha: number): void {
    const p = w.player;
    const px = lerp(p.px, p.x, alpha);
    const py = lerp(p.py, p.y, alpha);

    c.globalCompositeOperation = 'lighter';
    c.globalAlpha = 0.7 + 0.3 * fx.beatPulse;
    c.drawImage(this.glowWarm, Math.round(px - 60), Math.round(py - 60));
    c.globalAlpha = 1;
    c.globalCompositeOperation = 'source-over';

    // Segnali di comparsa.
    c.lineWidth = 1;
    for (const s of w.spawns) {
      if (s.t > 45) continue;
      c.strokeStyle = s.def.color;
      c.globalAlpha = 0.35 + 0.5 * (1 - s.t / 45);
      c.beginPath();
      c.arc(s.x, s.y, 3 + s.t * 0.35, 0, TAU);
      c.stroke();
      c.fillStyle = s.def.color;
      c.fillRect(Math.round(s.x) - 1, Math.round(s.y) - 1, 2, 2);
    }
    c.globalAlpha = 1;

    // Attacchi ad area telegrafati.
    for (const h of w.hazards) {
      const col = h.kind === 'emerge' ? '127,214,176' : h.kind === 'pipe' ? '201,179,122' : '255,170,60';
      if (h.t < h.warn) {
        const k = clamp(h.t / h.warn, 0, 1);
        if (this.boldTelegraphs) {
          // Bordo esterno scuro e pieno più denso: si legge su qualunque pavimento.
          c.strokeStyle = 'rgba(0,0,0,0.85)';
          c.lineWidth = 3;
          c.beginPath();
          c.arc(h.x, h.y, h.r + 1, 0, TAU);
          c.stroke();
          c.lineWidth = 1;
          c.fillStyle = `rgba(${col},0.18)`;
          c.beginPath();
          c.arc(h.x, h.y, h.r, 0, TAU);
          c.fill();
        }
        c.fillStyle = `rgba(${col},${0.08 + 0.14 * k})`;
        c.beginPath();
        c.arc(h.x, h.y, h.r, 0, TAU);
        c.fill();
        c.fillStyle = `rgba(${col},${0.15 + 0.25 * k})`;
        c.beginPath();
        c.arc(h.x, h.y, Math.max(0.5, h.r * k), 0, TAU);
        c.fill();
        c.strokeStyle = `rgba(${col},${0.5 + 0.5 * k})`;
        c.beginPath();
        c.arc(h.x, h.y, h.r, 0, TAU);
        c.stroke();
      } else {
        c.fillStyle = `rgba(${col},0.6)`;
        c.beginPath();
        c.arc(h.x, h.y, h.r, 0, TAU);
        c.fill();
        if (h.kind === 'pipe') {
          const hgt = 30 * (1 - (h.t - h.warn) / Math.max(1, h.act));
          c.fillStyle = '#8a7440';
          c.fillRect(Math.round(h.x - 5), Math.round(h.y - hgt - 6), 10, Math.round(hgt + 6));
          c.fillStyle = '#c9b37a';
          c.fillRect(Math.round(h.x - 4), Math.round(h.y - hgt - 6), 3, Math.round(hgt + 6));
          c.fillStyle = '#fff2c4';
          c.fillRect(Math.round(h.x - 5), Math.round(h.y - hgt - 8), 10, 2);
        }
      }
    }

    // Zone persistenti del giocatore (Nota tenuta).
    for (const z of w.zones) {
      const k = 1 - z.t / z.dur;
      const pulse = 0.5 + 0.5 * Math.sin(z.t * 0.4);
      c.fillStyle = `rgba(255,207,92,${0.08 + 0.08 * pulse * k})`;
      c.beginPath();
      c.arc(z.x, z.y, z.r, 0, TAU);
      c.fill();
      c.strokeStyle = `rgba(255,207,92,${0.3 + 0.4 * k})`;
      c.beginPath();
      c.arc(z.x, z.y, z.r, 0, TAU);
      c.stroke();
    }

    // Telegrafi degli attacchi nemici.
    for (const e of w.enemies) {
      if (e.dead) continue;
      const def = e.def;
      const ex = lerp(e.px, e.x, alpha);
      const ey = lerp(e.py, e.y, alpha);
      if (def.ai === 'diver' && e.under) {
        // Increspature dove nuota l'Annegato.
        const ph = (w.tick * 0.08 + e.id) % 1;
        c.strokeStyle = `rgba(190,240,255,${0.5 * (1 - ph)})`;
        c.beginPath();
        c.ellipse(ex, ey, 4 + ph * 8, 2 + ph * 3, 0, 0, TAU);
        c.stroke();
        c.strokeStyle = 'rgba(127,214,176,0.5)';
        c.beginPath();
        c.ellipse(ex, ey, 3, 1.5, 0, 0, TAU);
        c.stroke();
        continue;
      }
      if (e.boss) {
        this.drawBossTelegraph(c, w, e, ex, ey);
        continue;
      }
      if (e.state === 'windup') {
        const k = clamp(e.t / def.windup, 0, 1);
        if (def.ai === 'rusher') {
          const len = (def.lungeSpeed! * def.act) / 60;
          c.strokeStyle = `rgba(255,80,110,${0.14 + 0.2 * k})`;
          c.lineWidth = def.radius * 2 + 2;
          c.beginPath();
          c.moveTo(ex, ey);
          c.lineTo(ex + e.ax * len, ey + e.ay * len);
          c.stroke();
          c.strokeStyle = `rgba(255,140,160,${0.4 + 0.6 * k})`;
          c.lineWidth = 1;
          c.beginPath();
          c.moveTo(ex, ey);
          c.lineTo(ex + e.ax * len * k, ey + e.ay * len * k);
          c.stroke();
        } else if (def.ai === 'shooter') {
          c.strokeStyle = `rgba(200,140,255,${0.15 + 0.65 * k})`;
          c.lineWidth = 1;
          c.beginPath();
          c.moveTo(ex, ey);
          c.lineTo(ex + e.ax * 240, ey + e.ay * 240);
          c.stroke();
        } else if (def.ai === 'slammer') {
          const rad = def.slamRadius!;
          c.fillStyle = 'rgba(255,170,60,0.10)';
          c.beginPath();
          c.arc(ex, ey, rad, 0, TAU);
          c.fill();
          c.fillStyle = `rgba(255,170,60,${0.12 + 0.22 * k})`;
          c.beginPath();
          c.arc(ex, ey, rad * k, 0, TAU);
          c.fill();
          c.strokeStyle = `rgba(255,190,90,${0.5 + 0.5 * k})`;
          c.lineWidth = 1;
          c.beginPath();
          c.arc(ex, ey, rad, 0, TAU);
          c.stroke();
        } else if (def.ai === 'support') {
          const tg = w.enemies.find((o) => o.id === e.targetId);
          if (tg) {
            c.strokeStyle = `rgba(127,240,222,${0.2 + 0.5 * k})`;
            c.lineWidth = 1;
            c.beginPath();
            c.moveTo(ex, ey);
            c.lineTo(tg.x, tg.y);
            c.stroke();
          }
        } else if (def.ai === 'spawner') {
          c.strokeStyle = `rgba(154,111,208,${0.3 + 0.6 * k})`;
          c.lineWidth = 1;
          c.beginPath();
          c.arc(ex, ey, 6 + 14 * (1 - k), 0, TAU);
          c.stroke();
        }
      } else if (def.ai === 'slammer' && e.state === 'act') {
        c.fillStyle = 'rgba(255,220,150,0.35)';
        c.beginPath();
        c.arc(ex, ey, def.slamRadius!, 0, TAU);
        c.fill();
      }
    }

    // Anelli (Accordi, schianti, morti).
    c.lineWidth = 2;
    for (const ring of fx.rings) {
      const k = 1 - ring.life / ring.max;
      c.globalAlpha = 1 - k;
      c.strokeStyle = ring.color;
      c.beginPath();
      c.arc(ring.x, ring.y, Math.max(0.5, lerp(ring.r0, ring.r1, k)), 0, TAU);
      c.stroke();
    }
    c.globalAlpha = 1;
    c.lineWidth = 1;

    // Ombre.
    c.fillStyle = 'rgba(0,0,0,0.38)';
    c.beginPath();
    for (const e of w.enemies) {
      if (e.dead || e.under) continue;
      const ex = lerp(e.px, e.x, alpha);
      const ey = lerp(e.py, e.y, alpha) + e.def.radius;
      c.moveTo(ex + e.def.radius + 1, ey);
      c.ellipse(ex, ey, e.def.radius + 1, (e.def.radius + 1) * 0.42, 0, 0, TAU);
    }
    c.moveTo(px + 6, py + 5);
    c.ellipse(px, py + 5, 6, 2.5, 0, 0, TAU);
    c.fill();
  }

  /** Personaggio del Sagrato: sprite, nome e tasto per parlare quando sei vicino. */
  /** Posizioni recenti della Corifea nel Sagrato: l'Eco le ripete due battute dopo. */
  private hubTrail: { x: number; y: number; face: number }[] = [];

  private drawNpc(c: CanvasRenderingContext2D, w: World, id: string): void {
    const n = HUB_NPCS.find((x) => x.id === id);
    if (!n) return;
    const face = w.player.x >= n.x ? 1 : -1;
    if (id === 'eco') {
      this.drawEco(c, w, n.x, n.y);
    } else {
      // Il Maestro dirige un gesto per battito; gli altri hanno un'animazione d'attesa più rapida.
      const f = id === 'maestro' ? Math.floor(w.tick / T.beatTicks) : Math.floor(w.tick / 12);
      const img = npcFrame(n.sprite, f);
      const sp = this.sprites[n.sprite];
      if (img) this.blit(c, img, n.x, n.y + 6, face, 1, 1);
      else if (sp) this.blit(c, sp.img, n.x, n.y + 5, face, 1, 1);
    }
    drawTextShadow(c, t(`hud.npc.${id}`), n.x, n.y - 30, n.color, 1, 1);
    if (w.nearNpc() === id) this.drawPrompt(c, interactKey(this.info), n.x, n.y - 38);
  }

  /**
   * L'Eco: copia traslucida della Corifea che ripete i tuoi movimenti due battute dopo, in piccolo,
   * attorno al suo posto, con una scia di fantasmi.
   */
  private drawEco(c: CanvasRenderingContext2D, w: World, x: number, y: number): void {
    const p = w.player;
    this.hubTrail.push({ x: p.x, y: p.y, face: p.face });
    const delay = T.beatTicks * 2;
    if (this.hubTrail.length > delay + 12) this.hubTrail.shift();
    const sp = this.sprites.corifea ?? this.sprites.npc_eco;
    if (!sp) return;
    const echo = (back: number, alpha: number) => {
      const s = this.hubTrail[Math.max(0, this.hubTrail.length - 1 - delay - back)];
      if (!s) return;
      const ox = clamp((s.x - HUB_SPAWN.x) * 0.12, -10, 10);
      const oy = clamp((s.y - HUB_SPAWN.y) * 0.08, -5, 5);
      c.globalAlpha = alpha;
      this.blit(c, tinted(sp, '#bfe8ff'), x + ox, y + 5 + oy, s.face, 1, 1);
    };
    echo(10, 0.12);
    echo(5, 0.22);
    echo(0, 0.5 + 0.15 * Math.sin(w.tick * 0.07));
    c.globalAlpha = 1;
  }

  /** Il Portale del Sagrato: un arco di luce che pulsa a tempo. */
  private drawPortal(c: CanvasRenderingContext2D, w: World): void {
    const { x, y } = HUB_PORTAL;
    const k = 0.5 + 0.5 * Math.sin(w.tick * 0.08);
    c.globalCompositeOperation = 'lighter';
    c.globalAlpha = 0.35 + 0.25 * k;
    c.drawImage(this.glowSoft, x - 20, y - 20);
    c.globalAlpha = 1;
    c.strokeStyle = `rgba(150,220,255,${0.4 + 0.4 * k})`;
    c.lineWidth = 2;
    c.beginPath();
    c.ellipse(x, y, 14, 18, 0, 0, TAU);
    c.stroke();
    c.lineWidth = 1;
    for (let i = 0; i < 3; i++) {
      c.beginPath();
      c.ellipse(x, y, 4 + ((w.tick * 0.3 + i * 4) % 12), 6 + ((w.tick * 0.3 + i * 4) % 12) * 1.2, 0, 0, TAU);
      c.stroke();
    }
    c.globalCompositeOperation = 'source-over';
    drawTextShadow(c, t('hud.portal'), x, y + 22, '#9be7ff', 1, 1);
    if (w.nearPortal()) this.drawPrompt(c, interactKey(this.info), x, y - 26);
  }

  /** Campana: oscilla e si illumina nel battito prima del rintocco. */
  private drawChime(c: CanvasRenderingContext2D, w: World, idx: number): void {
    const ch = w.chimes[idx];
    if (!ch) return;
    const k = w.cleared ? 0 : chimeWarn(w, ch);
    const sway = Math.round(Math.sin(w.tick * 0.5) * 2 * k);
    c.drawImage(this.chime, Math.round(ch.x - 11 + sway), Math.round(ch.y - 18));
    if (k <= 0) return;
    c.strokeStyle = `rgba(240,216,160,${0.15 + 0.5 * k})`;
    c.lineWidth = 1;
    c.beginPath();
    c.arc(ch.x, ch.y, 10 + 8 * k, 0, TAU);
    c.stroke();
  }

  /** Buche (crepe di avviso, poi il vuoto) e anelli d'urto dei rintocchi. */
  private drawPitsAndTolls(c: CanvasRenderingContext2D, w: World): void {
    for (const pt of w.pits) {
      const left = pt.opensAt - w.tick;
      if (left > PIT_WARN) continue;
      if (left > 0) {
        const k = 1 - left / PIT_WARN;
        c.strokeStyle = `rgba(20,14,10,${0.3 + 0.6 * k})`;
        c.lineWidth = 1;
        c.beginPath();
        for (let i = 0; i < 6; i++) {
          const a = (i / 6) * TAU + pt.x;
          c.moveTo(pt.x, pt.y);
          c.lineTo(pt.x + Math.cos(a) * pt.r * k, pt.y + Math.sin(a) * pt.r * k);
        }
        c.stroke();
        c.strokeStyle = `rgba(255,140,90,${0.2 + 0.4 * k})`;
        c.beginPath();
        c.arc(pt.x, pt.y, pt.r, 0, TAU);
        c.stroke();
      } else {
        c.fillStyle = '#020204';
        c.beginPath();
        c.ellipse(pt.x, pt.y, pt.r, pt.r * 0.8, 0, 0, TAU);
        c.fill();
        c.strokeStyle = '#4a4440';
        c.lineWidth = 2;
        c.stroke();
      }
    }
    c.lineWidth = 1;
    for (const r of w.tolls) {
      if (r.r >= r.max) continue;
      const a = 1 - r.r / r.max;
      c.strokeStyle = `rgba(240,200,140,${0.25 + 0.55 * a})`;
      c.lineWidth = r.width * 0.6;
      c.beginPath();
      c.arc(r.x, r.y, r.r, 0, TAU);
      c.stroke();
      c.strokeStyle = `rgba(255,255,230,${0.4 * a})`;
      c.lineWidth = 1;
      c.stroke();
    }
  }

  /** Zone di silenzio: macchie scure con bordo tratteggiato; le intermittenti spente restano solo come contorno. */
  private drawSilences(c: CanvasRenderingContext2D, w: World): void {
    if (w.silences.length === 0 && !w.enemies.some((e) => e.def.silenceAura)) return;
    c.save();
    c.lineWidth = 1;
    for (const s of w.silences) {
      if (w.tick >= s.until) continue;
      const on = w.silenceOn(s);
      const pending = w.tick < s.from;
      c.setLineDash([3, 3]);
      c.lineDashOffset = -(w.tick >> 2);
      if (on) {
        c.fillStyle = 'rgba(14,10,24,0.45)';
        c.beginPath();
        c.arc(s.x, s.y, s.r, 0, TAU);
        c.fill();
      }
      const k = pending ? 1 - (s.from - w.tick) / 40 : 1;
      c.strokeStyle = on ? 'rgba(190,160,255,0.55)' : pending ? `rgba(255,120,160,${0.2 + 0.5 * clamp(k, 0, 1)})` : 'rgba(190,160,255,0.18)';
      c.beginPath();
      c.arc(s.x, s.y, s.r, 0, TAU);
      c.stroke();
    }
    for (const e of w.enemies) {
      const a = e.def.silenceAura;
      if (!a || e.dead) continue;
      c.fillStyle = 'rgba(14,10,24,0.3)';
      c.strokeStyle = 'rgba(190,160,255,0.35)';
      c.beginPath();
      c.arc(e.x, e.y, a, 0, TAU);
      c.fill();
      c.stroke();
    }
    c.restore();
  }

  /** Canna d'organo con il telegrafo della salva: si illumina e mostra le direzioni di tiro nel battito prima. */
  private drawOrgan(c: CanvasRenderingContext2D, w: World, idx: number): void {
    const o = w.organs[idx];
    if (!o) return;
    const k = w.cleared ? 0 : organWarn(w, o);
    c.drawImage(this.organ, Math.round(o.x - 10), Math.round(o.y + 8 - 34));
    if (k <= 0) return;
    const color = o.tuned ? '255,240,160' : '255,140,90';
    c.globalCompositeOperation = 'lighter';
    c.fillStyle = `rgba(${color},${0.15 + 0.45 * k})`;
    c.fillRect(Math.round(o.x - 10), Math.round(o.y - 26), 20, 34);
    c.globalCompositeOperation = 'source-over';
    let angles: number[];
    const aimT = o.tuned ? null : w.player;
    const aim = aimT ? Math.atan2(aimT.y - o.y, aimT.x - o.x) : -Math.PI / 2;
    if (o.pattern === 'croce') angles = [0, 1, 2, 3].map((i) => (o.salvo % 2 === 1 ? Math.PI / 4 : 0) + (i * Math.PI) / 2);
    else if (o.pattern === 'anello') angles = Array.from({ length: 8 }, (_, i) => (o.salvo % 2) * (Math.PI / 8) + (i * Math.PI) / 4);
    else if (o.pattern === 'mira') angles = o.tuned ? [] : [-0.22, 0, 0.22].map((d) => aim + d);
    else angles = o.tuned ? [] : [-0.6, -0.3, 0, 0.3, 0.6].map((d) => aim + d);
    c.strokeStyle = `rgba(${color},${0.2 + 0.5 * k})`;
    c.lineWidth = 1;
    c.beginPath();
    for (const a of angles) {
      c.moveTo(o.x + Math.cos(a) * 12, o.y + Math.sin(a) * 12);
      c.lineTo(o.x + Math.cos(a) * (12 + 22 * k), o.y + Math.sin(a) * (12 + 22 * k));
    }
    c.stroke();
  }

  private drawBossTelegraph(c: CanvasRenderingContext2D, w: World, e: Enemy, ex: number, ey: number): void {
    const b = e.boss!;
    // Raggio rotante: linea sottile durante il telegrafo, fascio pieno quando spazza.
    if (b.beam) {
      const x1 = ex + Math.cos(b.beam.ang) * b.beam.len;
      const y1 = ey + Math.sin(b.beam.ang) * b.beam.len;
      if (b.beam.on) {
        c.globalCompositeOperation = 'lighter';
        for (const [wdt, col] of [[9, 'rgba(255,90,122,0.25)'], [5, 'rgba(255,150,170,0.55)'], [2, 'rgba(255,240,245,0.95)']] as const) {
          c.strokeStyle = col;
          c.lineWidth = wdt;
          c.beginPath();
          c.moveTo(ex, ey);
          c.lineTo(x1, y1);
          c.stroke();
        }
        c.globalCompositeOperation = 'source-over';
      } else {
        c.strokeStyle = `rgba(255,90,122,${0.25 + 0.5 * ((w.tick >> 2) % 2)})`;
        c.lineWidth = 1;
        c.beginPath();
        c.moveTo(ex, ey);
        c.lineTo(x1, y1);
        c.stroke();
      }
      c.lineWidth = 1;
    }
    if (!b.attack || e.state !== 'windup') return;
    const A = BOSSES[b.id].attacks[b.attack];
    if (A.verb === 'wall') {
      // Il bordo da cui partirà il muro lampeggia.
      const x = b.side > 0 ? ARENA.x0 : ARENA.x1 - 4;
      c.fillStyle = `rgba(255,90,122,${0.2 + 0.4 * ((w.tick >> 3) % 2)})`;
      c.fillRect(x, ARENA.y0, 4, ARENA.y1 - ARENA.y0);
    } else if (A.verb === 'orbit') {
      c.strokeStyle = `rgba(255,207,92,${0.3 + 0.4 * clamp(b.at / A.windup, 0, 1)})`;
      c.beginPath();
      c.arc(ex, ey, ap(A, 'radius'), 0, TAU);
      c.stroke();
    } else if (A.verb === 'homing') {
      c.strokeStyle = 'rgba(200,180,255,0.5)';
      c.beginPath();
      c.arc(ex, ey, 10 + (b.at % 20), 0, TAU);
      c.stroke();
    }
    const wind = A.verb === 'charge' && b.rep > 0 ? ap(A, 'gap') : A.windup;
    const k = clamp(b.at / wind, 0, 1);
    c.lineWidth = 1;
    if (A.verb === 'charge') {
      const len = (ap(A, 'speed') * ap(A, 'ticks')) / 60;
      c.strokeStyle = `rgba(255,80,110,${0.14 + 0.3 * k})`;
      c.lineWidth = e.def.radius * 2;
      c.beginPath();
      c.moveTo(ex, ey);
      c.lineTo(ex + b.aimX * len * k, ey + b.aimY * len * k);
      c.stroke();
      c.lineWidth = 1;
    } else if (A.verb === 'fan') {
      const n = ap(A, 'bullets');
      const spread = ap(A, 'spread');
      const base = Math.atan2(b.aimY, b.aimX);
      c.strokeStyle = `rgba(255,90,122,${0.15 + 0.6 * k})`;
      c.beginPath();
      for (let i = 0; i < n; i++) {
        const a = base - spread / 2 + (i / (n - 1)) * spread;
        c.moveTo(ex, ey);
        c.lineTo(ex + Math.cos(a) * 90 * k, ey + Math.sin(a) * 90 * k);
      }
      c.stroke();
    } else if (A.verb === 'spiral') {
      c.strokeStyle = `rgba(255,90,122,${0.2 + 0.6 * k})`;
      c.beginPath();
      const arms = Math.max(1, ap(A, 'arms'));
      for (let i = 0; i < arms; i++) {
        const a = b.angle + (i / arms) * TAU;
        c.moveTo(ex, ey);
        c.lineTo(ex + Math.cos(a) * 120, ey + Math.sin(a) * 120);
      }
      c.stroke();
    } else if (A.verb === 'pull') {
      c.strokeStyle = 'rgba(160,220,255,0.35)';
      c.beginPath();
      for (let i = 0; i < 12; i++) {
        const a = (i / 12) * TAU + w.tick * 0.02;
        const r0 = 120 - ((w.tick * 2 + i * 10) % 100);
        c.moveTo(ex + Math.cos(a) * r0, ey + Math.sin(a) * r0);
        c.lineTo(ex + Math.cos(a) * (r0 - 8), ey + Math.sin(a) * (r0 - 8));
      }
      c.stroke();
    }
  }

  /** Raccoglibili, piedistalli del negozio e fonte. */
  private drawProps(c: CanvasRenderingContext2D, w: World, info: HudInfo): void {
    const p = w.player;
    const bob = Math.round(Math.sin(w.tick * 0.08) * 1.5);
    const key = interactKey(info);

    const f = w.fountain;
    if (f) {
      c.fillStyle = '#080a14';
      c.beginPath();
      c.ellipse(f.x, f.y + 1, 18, 8, 0, 0, TAU);
      c.fill();
      c.fillStyle = '#42548f';
      c.beginPath();
      c.ellipse(f.x, f.y, 17, 7, 0, 0, TAU);
      c.fill();
      c.fillStyle = f.used ? '#1a2440' : '#2f8fc0';
      c.beginPath();
      c.ellipse(f.x, f.y, 13, 5, 0, 0, TAU);
      c.fill();
      if (!f.used) {
        c.fillStyle = 'rgba(200,240,255,0.6)';
        c.fillRect(Math.round(f.x - 6 + Math.sin(w.tick * 0.07) * 4), Math.round(f.y - 1), 4, 1);
        c.fillRect(Math.round(f.x + 2 + Math.cos(w.tick * 0.05) * 3), Math.round(f.y + 1), 3, 1);
        c.globalCompositeOperation = 'lighter';
        c.globalAlpha = 0.5;
        c.drawImage(this.glowSoft, Math.round(f.x - 20), Math.round(f.y - 24));
        c.globalAlpha = 1;
        c.globalCompositeOperation = 'source-over';
        if (Math.hypot(p.x - f.x, p.y - f.y) < 22) this.drawPrompt(c, key, f.x, f.y - 16);
      }
    }

    for (const ped of w.pedestals) this.drawPedestal(c, w, ped, bob, key);

    const al = w.altar;
    const scene = al && w.node.event ? eventFrame(w.node.event, Math.floor(w.tick / 8), al.used) : null;
    if (al && scene) {
      // Scena dell'evento al posto dell'altare: un alone tenue finché la scelta è da fare.
      const x = Math.round(al.x);
      const y = Math.round(al.y);
      if (!al.used) {
        c.globalCompositeOperation = 'lighter';
        c.globalAlpha = 0.25 + 0.15 * Math.sin(w.tick * 0.08);
        c.drawImage(this.glowSoft, x - 20, y - 30);
        c.globalAlpha = 1;
        c.globalCompositeOperation = 'source-over';
      }
      c.drawImage(scene, x - Math.floor(scene.width / 2), y + 10 - scene.height);
      if (!al.used && Math.hypot(p.x - al.x, p.y - al.y) < 22) this.drawPrompt(c, key, x, y - scene.height + 4 + bob);
    } else if (al) {
      const x = Math.round(al.x);
      const y = Math.round(al.y);
      c.fillStyle = '#080a14';
      c.fillRect(x - 11, y - 6, 22, 14);
      c.fillStyle = '#42548f';
      c.fillRect(x - 10, y - 5, 20, 12);
      c.fillStyle = '#5567a6';
      c.fillRect(x - 10, y - 5, 20, 2);
      if (!al.used) {
        c.globalCompositeOperation = 'lighter';
        c.globalAlpha = 0.6 + 0.3 * Math.sin(w.tick * 0.1);
        c.drawImage(this.glowSoft, x - 20, y - 28);
        c.globalAlpha = 1;
        c.globalCompositeOperation = 'source-over';
        this.drawIcon(c, 'event', '#c8d0ff', x, y - 13 + bob);
        if (Math.hypot(p.x - al.x, p.y - al.y) < 22) this.drawPrompt(c, key, x, y - 24 + bob);
      }
    }

    const cr = w.crack;
    if (cr) {
      const x = cr.side < 0 ? ARENA.x0 - 4 : ARENA.x1 + 4;
      const y = Math.round(cr.y);
      if (cr.open) {
        c.fillStyle = '#05060c';
        c.fillRect(x - 4, y - 9, 8, 18);
        c.globalCompositeOperation = 'lighter';
        c.globalAlpha = 0.5 + 0.3 * Math.sin(w.tick * 0.15);
        c.drawImage(this.glowGold, x - 8, y - 8);
        c.globalAlpha = 1;
        c.globalCompositeOperation = 'source-over';
      } else {
        c.strokeStyle = '#05060c';
        c.beginPath();
        c.moveTo(x, y - 8);
        c.lineTo(x - 2, y - 3);
        c.lineTo(x + 1, y);
        c.lineTo(x - 1, y + 4);
        c.lineTo(x + 1, y + 8);
        c.stroke();
        if (w.cleared && Math.abs(p.x - cr.x) < 22 && Math.abs(p.y - cr.y) < 18) this.drawPrompt(c, key, cr.x - cr.side * 14, y - 10);
      }
    }

    for (const b of w.bells) {
      const x = Math.round(b.x);
      const y = Math.round(b.y);
      if (b.ring > 0) {
        c.globalCompositeOperation = 'lighter';
        c.globalAlpha = b.ring / 14;
        c.drawImage(this.glowGold, x - 8, y - 12);
        c.globalAlpha = 1;
        c.globalCompositeOperation = 'source-over';
      }
      const sway = b.ring > 0 ? Math.round(Math.sin(b.ring * 1.3) * 1.5) : 0;
      c.fillStyle = '#05060c';
      c.fillRect(x - 4 + sway, y - 9, 9, 10);
      c.fillStyle = '#8a7440';
      c.fillRect(x - 3 + sway, y - 8, 7, 8);
      c.fillStyle = '#ffd27a';
      c.fillRect(x - 2 + sway, y - 8, 5, 7);
      c.fillRect(x - 4 + sway, y - 1, 9, 1);
      c.fillStyle = '#fff2c4';
      c.fillRect(x - 1 + sway, y - 7, 1, 4);
      c.fillStyle = '#5a4a28';
      c.fillRect(x + sway, y, 1, 2);
    }

    for (const pk of w.pickups) {
      const x = Math.round(pk.x);
      const y = Math.round(pk.y);
      switch (pk.kind) {
        case 'note':
          c.globalCompositeOperation = 'lighter';
          c.globalAlpha = 0.6;
          c.drawImage(this.glowGold, x - 8, y - 8);
          c.globalAlpha = 1;
          c.globalCompositeOperation = 'source-over';
          this.drawIcon(c, 'note', '#ffd27a', x, y);
          break;
        case 'pile':
          this.drawItem(c, categoryIcon('note'), x, y + bob);
          break;
        case 'relic': {
          c.globalCompositeOperation = 'lighter';
          c.drawImage(this.glowSoft, x - 20, y - 20 + bob);
          c.globalCompositeOperation = 'source-over';
          this.drawItem(c, itemIcon('relic', pk.relic ?? ''), x, y + bob);
          break;
        }
        case 'boon': {
          c.globalCompositeOperation = 'lighter';
          c.globalAlpha = 0.7 + 0.3 * Math.sin(w.tick * 0.15);
          c.drawImage(this.glowSoft, x - 20, y - 20 + bob);
          c.globalAlpha = 1;
          c.globalCompositeOperation = 'source-over';
          this.drawItem(c, categoryIcon('dono', pk.timbro ?? 'ottoni'), x, y + bob);
          break;
        }
        case 'heal':
          this.drawIcon(c, 'heal', '#ff6b81', x, y + bob);
          break;
        case 'score': {
          c.globalCompositeOperation = 'lighter';
          c.drawImage(this.glowSoft, x - 20, y - 20 + bob);
          c.globalCompositeOperation = 'source-over';
          this.drawItem(c, itemIcon('partitura', pk.relic ?? ''), x, y + bob);
          break;
        }
      }
    }
  }

  private drawPedestal(c: CanvasRenderingContext2D, w: World, ped: Pedestal, bob: number, key: string): void {
    const x = Math.round(ped.x);
    const y = Math.round(ped.y);
    c.fillStyle = '#080a14';
    c.fillRect(x - 9, y + 2, 18, 8);
    c.fillStyle = '#42548f';
    c.fillRect(x - 8, y + 2, 16, 6);
    c.fillStyle = '#5567a6';
    c.fillRect(x - 8, y + 2, 16, 1);
    if (ped.sold) {
      drawText(c, t('hud.sold'), x, y + 12, '#4a5488', 1, 1);
      return;
    }
    let icon = 'heal';
    let color = '#ff6b81';
    let item: HTMLCanvasElement | null = null;
    if (ped.kind === 'relic') {
      item = itemIcon('relic', ped.relic ?? '');
    } else if (ped.kind === 'boon') {
      item = categoryIcon('dono', ped.timbro ?? 'ottoni');
    } else if (ped.kind === 'reroll') {
      icon = 'reroll';
      color = '#c8d0ff';
    }
    c.globalCompositeOperation = 'lighter';
    c.globalAlpha = 0.5;
    c.drawImage(this.glowSoft, x - 20, y - 26 + bob);
    c.globalAlpha = 1;
    c.globalCompositeOperation = 'source-over';
    if (item) this.drawItem(c, item, x, y - 7 + bob);
    else this.drawIcon(c, icon, color, x, y - 6 + bob);
    const afford = w.notes >= ped.price;
    drawTextShadow(c, String(ped.price), x, y + 12, afford ? '#ffd27a' : '#ff6b6b', 1, 1);
    if (Math.hypot(w.player.x - ped.x, w.player.y - ped.y) < 16) this.drawPrompt(c, key, x, y - 20 + bob);
  }

  private drawPrompt(c: CanvasRenderingContext2D, key: string, x: number, y: number): void {
    c.fillStyle = '#05060c';
    c.fillRect(Math.round(x - 4), Math.round(y - 4), 9, 9);
    c.strokeStyle = '#f1e6c0';
    c.strokeRect(Math.round(x - 4) + 0.5, Math.round(y - 4) + 0.5, 8, 8);
    drawText(c, key, x + 1, y - 2, '#f1e6c0', 1, 1);
  }

  /** Lo Strumento in mano a un attore (giocatore o Voce). */
  private drawWeapon(c: CanvasRenderingContext2D, w: World, a: Actor, x: number, y: number, color: string, player: boolean): void {
    const ws = a.ws;
    const aimAng = Math.atan2(a.aimY, a.aimX);
    const hy = y - 4;
    switch (w.weapon.id) {
      case 'diapason': {
        if (ws.act === 'swing') {
          const s = (w.weapon as DiapasonDef).combo[ws.idx];
          this.drawFork(c, x, hy, swingAngle(Math.atan2(ws.dy, ws.dx), ws.phase, ws.t, s, ws.idx), ws.phase === 2 ? '#ffffff' : color);
        } else {
          this.drawFork(c, x, hy, aimAng, color);
        }
        if (player && ws.parry > 0) {
          c.strokeStyle = 'rgba(255,255,255,0.85)';
          c.beginPath();
          c.arc(x, hy + 1, 9, 0, TAU);
          c.stroke();
        }
        break;
      }
      case 'arco': {
        const k = ws.charging ? clamp(ws.charge / (w.weapon as ArcoDef).chargeTicks, 0, 1) : 0;
        const cx = Math.cos(aimAng);
        const cy = Math.sin(aimAng);
        const bx = x + cx * 6;
        const by = hy + cy * 6;
        c.strokeStyle = color;
        c.lineWidth = 1;
        c.beginPath();
        c.arc(bx - cx * 3, by - cy * 3, 6, aimAng - 1.1, aimAng + 1.1);
        c.stroke();
        const e1x = bx - cx * 3 + Math.cos(aimAng - 1.1) * 6;
        const e1y = by - cy * 3 + Math.sin(aimAng - 1.1) * 6;
        const e2x = bx - cx * 3 + Math.cos(aimAng + 1.1) * 6;
        const e2y = by - cy * 3 + Math.sin(aimAng + 1.1) * 6;
        const pull = 1 + k * 5;
        c.strokeStyle = '#f1e6c0';
        c.beginPath();
        c.moveTo(e1x, e1y);
        c.lineTo(bx - cx * pull, by - cy * pull);
        c.lineTo(e2x, e2y);
        c.stroke();
        if (ws.charging) {
          const full = k >= 0.95;
          c.strokeStyle = full && (w.tick >> 2) % 2 === 0 ? '#ffffff' : color;
          c.beginPath();
          c.arc(x, y + 1, 10, -Math.PI / 2, -Math.PI / 2 + TAU * k);
          c.stroke();
        }
        break;
      }
      case 'campane': {
        const swingBack = ws.act === 'strike' ? (ws.phase === 1 ? -0.9 : ws.phase === 2 ? 0.6 : 0.3) : 0;
        const ang = aimAng + swingBack * (a.face || 1);
        const hx = x + Math.cos(ang) * 10;
        const hy2 = hy + Math.sin(ang) * 10;
        c.strokeStyle = '#c9b37a';
        c.beginPath();
        c.moveTo(x + Math.cos(ang) * 3, hy + Math.sin(ang) * 3);
        c.lineTo(hx, hy2);
        c.stroke();
        c.fillStyle = ws.phase === 2 ? '#ffffff' : color;
        c.fillRect(Math.round(hx - 2), Math.round(hy2 - 2), 4, 4);
        break;
      }
      case 'metronomo': {
        const ang = ws.beam ? Math.atan2(ws.dy, ws.dx) : aimAng;
        c.strokeStyle = '#c8d0ff';
        c.beginPath();
        c.moveTo(x + Math.cos(ang) * 3, hy + Math.sin(ang) * 3);
        c.lineTo(x + Math.cos(ang) * 11, hy + Math.sin(ang) * 11);
        c.stroke();
        c.fillStyle = ws.beam ? '#ffffff' : color;
        c.fillRect(Math.round(x + Math.cos(ang) * 11) - 1, Math.round(hy + Math.sin(ang) * 11) - 1, 3, 3);
        break;
      }
    }
  }

  /** Raggi del Metronomo, del giocatore e delle Voci. */
  private drawBeams(c: CanvasRenderingContext2D, w: World, alpha: number): void {
    if (w.weapon.id !== 'metronomo') return;
    const range = (w.weapon as MetronomoDef).range * w.stats.beamRange * w.stats.weaponRange;
    const actors: [Actor, number, number, string][] = [];
    const p = w.player;
    if (p.ws.beam) actors.push([p, lerp(p.px, p.x, alpha), lerp(p.py, p.y, alpha), '#6fd6ff']);
    w.voices.forEach((v, i) => {
      if (v.active && v.ws.beam) actors.push([v, lerp(v.px, v.x, alpha), lerp(v.py, v.y, alpha), VOICE_COLORS[i % VOICE_COLORS.length]]);
    });
    if (actors.length === 0) return;
    const beat = (w.tick % T.beatTicks) / T.beatTicks;
    c.globalCompositeOperation = 'lighter';
    for (const [a, x, y, col] of actors) {
      const dx = a.ws.dx;
      const dy = a.ws.dy;
      const sx = x + dx * 8;
      const sy = y - 3 + dy * 8;
      c.globalAlpha = a.src < 0 ? 0.55 + 0.35 * (1 - beat) : 0.35;
      c.strokeStyle = col;
      c.lineWidth = 1 + Math.min(3, a.ws.streak) * 0.5;
      c.beginPath();
      c.moveTo(sx, sy);
      c.lineTo(x + dx * range, y - 3 + dy * range);
      c.stroke();
      c.globalAlpha = 0.5;
      c.drawImage(this.glowSoft, Math.round(x + dx * range - 20), Math.round(y - 3 + dy * range - 20));
    }
    c.globalAlpha = 1;
    c.lineWidth = 1;
    c.globalCompositeOperation = 'source-over';
  }

  private drawEnemy(c: CanvasRenderingContext2D, w: World, e: Enemy, alpha: number): void {
    const def = e.def;
    const sp = this.sprites[def.sprite];
    let x = lerp(e.px, e.x, alpha);
    const y = lerp(e.py, e.y, alpha);
    let img = sp.img;
    let sx = 1;
    let sy = 1 + Math.sin(w.tick * 0.18 + e.id) * 0.04;
    const windupLen = e.boss ? 30 : def.windup;
    if (e.state === 'windup') {
      const k = clamp(e.t / windupLen, 0, 1);
      sx = 1 + 0.2 * k;
      sy = 1 - 0.2 * k;
      x += ((e.t & 1) * 2 - 1) * k;
      if (k > 0.55 && (e.t >> 1) % 2 === 0) img = tinted(sp, '#ffe08a');
    } else if (e.state === 'act' && (def.ai === 'rusher' || def.ai === 'slammer')) {
      sx = def.ai === 'rusher' ? 1.28 : 1.2;
      sy = def.ai === 'rusher' ? 0.78 : 0.8;
    } else if (def.ai === 'diver' && e.state === 'act') {
      sx = 0.8;
      sy = 1.3;
    }
    // Boss principali: sprite grandi con pose (attesa, caricamento, attacco) e aspetto per fase.
    const art = e.boss ? bossFrame(e.boss.id, e.state === 'windup' ? 'windup' : e.state === 'act' ? 'act' : 'idle', e.boss.phase, Math.floor(w.tick / 10)) : null;
    if (art) {
      img = art.img;
      // I boss grandi si deformano meno.
      sx = 1 + (sx - 1) * 0.5;
      sy = 1 + (sy - 1) * 0.5;
      if (e.boss?.transition) img = (w.tick >> 2) % 2 ? art.flash : art.img;
      if (e.flash > 0) img = art.flash;
    } else {
      if (e.boss?.transition) img = (w.tick >> 2) % 2 ? tinted(sp, '#6fd6ff') : sp.img;
      if (e.flash > 0) img = sp.flash;
    }
    const face = e.boss ? 1 : e.state === 'idle' ? (w.player.x >= e.x ? 1 : -1) : e.ax >= 0 ? 1 : -1;
    if (e.elite) {
      // Contorno nel colore dell'affisso.
      const outline = tinted(sp, e.elite.color);
      for (const [ox, oy] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) this.blit(c, outline, x + ox, y + def.radius + oy, face, sx, sy);
    }
    this.blit(c, img, x, y + def.radius, face, sx, sy);

    if (e.shield > 0) {
      c.strokeStyle = 'rgba(127,240,222,0.9)';
      c.fillStyle = 'rgba(127,240,222,0.12)';
      c.beginPath();
      c.arc(x, y - 1, def.radius + 5, 0, TAU);
      c.fill();
      c.stroke();
    }
    if (e.boss) return;
    const top = Math.round(y + def.radius - sp.h - 3);
    if (e.elite) drawTextShadow(c, t(`hud.elite.${e.elite.id}`), x, top - 14, e.elite.color, 1, 1);
    if (e.hp < e.maxHp) {
      const bw = Math.max(10, def.radius * 2 + 4);
      c.fillStyle = '#05060c';
      c.fillRect(Math.round(x - bw / 2) - 1, top - 1, bw + 2, 3);
      c.fillStyle = def.color;
      c.fillRect(Math.round(x - bw / 2), top, Math.max(1, Math.round(bw * clamp(e.hp / e.maxHp, 0, 1))), 1);
    }
    // Stati: un'icona per stato con i cumuli; la Carica a pallini, lo Stordimento a stelline.
    let ix = Math.round(x - 6);
    for (const id of STATUS_IDS) {
      const st = e.status[id];
      if (st.stacks <= 0) continue;
      const col = STATUSES[id].color;
      if (id === 'burn') {
        this.drawIcon(c, 'flame', col, ix + 1, top - 5);
        drawText(c, String(st.stacks), ix + 4, top - 7, '#ffab6b');
        ix += st.stacks >= 10 ? 12 : 8;
      } else if (id === 'charge') {
        for (let i = 0; i < st.stacks; i++) {
          c.fillStyle = '#05060c';
          c.fillRect(ix + i * 3, top - 6, 3, 3);
          c.fillStyle = col;
          c.fillRect(ix + i * 3, top - 6, 2, 2);
        }
        ix += st.stacks * 3 + 2;
      } else if (id === 'stun') {
        const a = w.tick * 0.2;
        for (let k = 0; k < 3; k++) {
          const ang = a + (k * Math.PI * 2) / 3;
          c.fillStyle = col;
          c.fillRect(Math.round(x + Math.cos(ang) * 6), Math.round(top - 8 + Math.sin(ang) * 2), 1, 1);
        }
      } else {
        c.fillStyle = '#05060c';
        c.fillRect(ix - 1, top - 7, 5, 5);
        c.fillStyle = col;
        c.fillRect(ix, top - 6, 3, 3);
        if (st.stacks > 1) {
          drawText(c, String(st.stacks), ix + 5, top - 7, col);
          ix += st.stacks >= 10 ? 13 : 9;
        } else {
          ix += 5;
        }
      }
    }
    if (e.stuck > 0) {
      this.drawIcon(c, 'note', '#d8ffd0', ix + 1, top - 5);
      drawText(c, String(e.stuck), ix + 4, top - 7, '#d8ffd0');
    }
  }

  private drawEntities(c: CanvasRenderingContext2D, w: World, fx: Fx, alpha: number): void {
    const corifea = this.heroSprite(w);
    for (const g of fx.ghosts) {
      c.globalAlpha = 0.45 * (g.life / g.max);
      this.blit(c, tinted(corifea, g.color), g.x, g.y + 5, g.face, 1.15, 0.9);
    }
    c.globalAlpha = 1;

    const items = this.items;
    items.length = 0;
    w.obstacles.forEach((ob, i) => items.push({ y: ob.y + ob.r, kind: 0, idx: i }));
    w.enemies.forEach((e, i) => {
      if (!e.dead && !e.under) items.push({ y: e.y + e.def.radius, kind: 1, idx: i });
    });
    w.voices.forEach((v, i) => {
      if (v.active) items.push({ y: v.y + 5, kind: 2, idx: i });
    });
    items.push({ y: w.player.y + 5, kind: 3, idx: 0 });
    items.sort((a, b) => a.y - b.y);

    for (const it of items) {
      if (it.kind === 0) {
        const ob = w.obstacles[it.idx];
        if (ob.organ !== undefined) {
          this.drawOrgan(c, w, ob.organ);
          continue;
        }
        if (ob.chime !== undefined) {
          this.drawChime(c, w, ob.chime);
          continue;
        }
        if (ob.npc !== undefined) {
          this.drawNpc(c, w, ob.npc);
          continue;
        }
        const s = ob.r / 9;
        const pw = Math.round(24 * s);
        const ph = Math.round(36 * s);
        let pillar = this.pillars.get(w.biome.id);
        if (!pillar) {
          pillar = buildPillar(w.biome.palette.stone);
          this.pillars.set(w.biome.id, pillar);
        }
        c.drawImage(pillar, Math.round(ob.x - pw / 2), Math.round(ob.y + ob.r - ph + 2 * s), pw, ph);
      } else if (it.kind === 1) {
        const en = w.enemies[it.idx];
        this.drawEnemy(c, w, en, alpha);
        if (en.stolen >= 0) {
          // Il ladro porta la Voce rubata: un anello del suo colore.
          c.strokeStyle = VOICE_COLORS[en.stolen % VOICE_COLORS.length];
          c.lineWidth = 1;
          c.beginPath();
          c.arc(lerp(en.px, en.x, alpha), lerp(en.py, en.y, alpha), en.def.radius + 4 + Math.sin(w.tick * 0.3), 0, TAU);
          c.stroke();
        }
      } else if (it.kind === 2) {
        const v = w.voices[it.idx];
        const color = VOICE_COLORS[it.idx % VOICE_COLORS.length];
        const x = lerp(v.px, v.x, alpha);
        const y = lerp(v.py, v.y, alpha);
        c.globalAlpha = v.muted ? 0.22 : 0.6;
        this.blit(c, tinted(corifea, v.muted ? '#6a6a7a' : color), x, y + 5, v.face, v.dashing ? 1.25 : 1, v.dashing ? 0.8 : 1);
        this.drawWeapon(c, w, v, x, y, color, false);
        c.globalAlpha = 1;
      } else {
        const p = w.player;
        if (p.blink > 0 && (p.blink >> 2) % 2 === 0) continue;
        const x = lerp(p.px, p.x, alpha);
        const y = lerp(p.py, p.y, alpha);
        const moving = Math.abs(p.vx) + Math.abs(p.vy) > 20;
        const bob = moving && p.state === 'free' ? Math.sin(w.tick * 0.45) * 0.06 : 0;
        const dash = p.state === 'dash';
        const charged = w.flags.has('fermata') && p.stillTicks >= T.beatTicks;
        const me = corifea;
        const img = charged && (w.tick >> 3) % 2 === 0 ? tinted(me, '#ffffff') : me.img;
        this.blit(c, img, x, y + 5, p.face, dash ? 1.3 : 1 - bob, dash ? 0.75 : 1 + bob);
        this.drawWeapon(c, w, p, x, y, p.nextMult > 1 ? '#ff9de0' : w.weapon.color, true);
      }
    }
  }

  private drawProjectiles(c: CanvasRenderingContext2D, w: World, alpha: number): void {
    c.globalCompositeOperation = 'lighter';
    // Alone luminoso: al massimo GLOW_BUDGET proiettili per frame (oltre, a schermo pieno, non si nota e costa caro).
    const every = Math.max(1, Math.ceil(w.projectiles.length / GLOW_BUDGET));
    for (let i = 0; i < w.projectiles.length; i += every) {
      const pr = w.projectiles[i];
      c.drawImage(pr.friendly ? this.glowGold : this.glowShot, Math.round(lerp(pr.px, pr.x, alpha) - 8), Math.round(lerp(pr.py, pr.y, alpha) - 8));
    }
    c.globalCompositeOperation = 'source-over';
    // Raggruppati per colore: tre cambi di stato in tutto invece di tre per proiettile (endless con mille colpi).
    for (const friendly of [true, false]) {
      c.fillStyle = friendly ? '#ffcf5c' : '#ff5a7a';
      for (const pr of w.projectiles) {
        if (pr.friendly !== friendly) continue;
        const x = Math.round(lerp(pr.px, pr.x, alpha));
        const y = Math.round(lerp(pr.py, pr.y, alpha));
        c.fillRect(x - 2, y - 1, 4, 2);
        c.fillRect(x - 1, y - 2, 2, 4);
      }
    }
    c.fillStyle = '#ffffff';
    for (const pr of w.projectiles) c.fillRect(Math.round(lerp(pr.px, pr.x, alpha)) - 1, Math.round(lerp(pr.py, pr.y, alpha)) - 1, 2, 2);
  }

  /** Particelle di un tipo (additive o no): trasparenza a 8 livelli, stato del canvas cambiato solo quando serve. */
  private drawParts(c: CanvasRenderingContext2D, fx: Fx, add: boolean): void {
    let a = -1;
    let col = '';
    for (const p of fx.parts) {
      if (p.add !== add) continue;
      const q = Math.ceil((p.life / p.max) * 8) / 8;
      if (q !== a) {
        a = q;
        c.globalAlpha = q;
      }
      if (p.color !== col) {
        col = p.color;
        c.fillStyle = col;
      }
      c.fillRect(Math.round(p.x), Math.round(p.y), p.size, p.size);
    }
  }

  private drawWaves(c: CanvasRenderingContext2D, w: World): void {
    const h = ARENA.y1 - ARENA.y0;
    for (const wv of w.waves) {
      if (wv.t < wv.warn) {
        const k = wv.t / wv.warn;
        const x = wv.dir > 0 ? ARENA.x0 : ARENA.x1;
        const pulse = 0.4 + 0.5 * Math.abs(Math.sin(wv.t * 0.3));
        c.fillStyle = `rgba(190,240,255,${pulse * (0.4 + 0.6 * k)})`;
        c.fillRect(wv.dir > 0 ? x : x - 4, ARENA.y0, 4, h);
        c.strokeStyle = `rgba(190,240,255,${0.3 + 0.5 * k})`;
        c.beginPath();
        for (let y = ARENA.y0 + 12; y < ARENA.y1; y += 24) {
          const ax = x + wv.dir * (8 + 10 * k);
          c.moveTo(ax - wv.dir * 4, y - 4);
          c.lineTo(ax, y);
          c.lineTo(ax - wv.dir * 4, y + 4);
        }
        c.stroke();
        continue;
      }
      const x0 = Math.round(wv.pos - wv.width / 2);
      c.fillStyle = 'rgba(120,200,240,0.35)';
      c.fillRect(x0, ARENA.y0, wv.width, h);
      c.fillStyle = 'rgba(220,250,255,0.85)';
      c.fillRect(wv.dir > 0 ? x0 + wv.width - 2 : x0, ARENA.y0, 2, h);
      c.fillStyle = 'rgba(255,255,255,0.7)';
      for (let y = ARENA.y0 + ((w.tick * 3) % 9); y < ARENA.y1; y += 9) c.fillRect(wv.dir > 0 ? x0 + wv.width : x0 - 2, y, 2, 2);
    }
  }

  private drawEffects(c: CanvasRenderingContext2D, fx: Fx): void {
    c.globalCompositeOperation = 'lighter';
    for (const a of fx.arcs) {
      const k = a.life / a.max;
      c.globalAlpha = 0.75 * k;
      c.fillStyle = a.color;
      c.beginPath();
      c.arc(a.x, a.y, a.range, a.ang - a.arc / 2, a.ang + a.arc / 2);
      c.arc(a.x, a.y, a.range * (0.5 + 0.2 * (1 - k)), a.ang + a.arc / 2, a.ang - a.arc / 2, true);
      c.closePath();
      c.fill();
    }
    this.drawParts(c, fx, true);
    for (const b of fx.beams) {
      c.globalAlpha = b.life / b.max;
      c.strokeStyle = b.color;
      c.lineWidth = 2;
      c.beginPath();
      c.moveTo(b.x1, b.y1);
      c.lineTo(b.x2, b.y2);
      c.stroke();
    }
    for (const pu of fx.pulses) {
      c.globalAlpha = pu.life / pu.max;
      c.strokeStyle = pu.color;
      c.lineWidth = pu.width;
      c.beginPath();
      c.moveTo(pu.x + pu.dx * 8, pu.y + pu.dy * 8);
      c.lineTo(pu.x + pu.dx * pu.len, pu.y + pu.dy * pu.len);
      c.stroke();
    }
    c.lineWidth = 1;
    // Fulmini: spezzate che tremolano a ogni frame. Con molte catene insieme si disegnano le più recenti, in una passata.
    const many = fx.bolts.length > BOLT_BUDGET;
    for (let bi = Math.max(0, fx.bolts.length - BOLT_BUDGET); bi < fx.bolts.length; bi++) {
      const b = fx.bolts[bi];
      c.globalAlpha = b.life / b.max;
      for (const [col, wdt] of many ? BOLT_FAST : BOLT_FULL) {
        c.strokeStyle = col;
        c.lineWidth = wdt;
        c.beginPath();
        c.moveTo(b.pts[0], b.pts[1]);
        for (let i = 2; i < b.pts.length; i += 2) {
          const x0 = b.pts[i - 2];
          const y0 = b.pts[i - 1];
          const x1 = b.pts[i];
          const y1 = b.pts[i + 1];
          for (let s = 1; s <= 4; s++) {
            const k = s / 4;
            const j = s === 4 ? 0 : (fx.rand() * 2 - 1) * 5;
            c.lineTo(lerp(x0, x1, k) + j, lerp(y0, y1, k) + j);
          }
        }
        c.stroke();
      }
    }
    c.lineWidth = 1;
    c.globalCompositeOperation = 'source-over';
    this.drawParts(c, fx, false);
    for (const n of fx.numbers) {
      c.globalAlpha = Math.min(1, (n.life / n.max) * 2.5);
      drawTextShadow(c, n.text, n.x, n.y, n.color, n.scale, 1);
    }
    c.globalAlpha = 1;
  }

  private drawHud(c: CanvasRenderingContext2D, w: World, fx: Fx, info: HudInfo): void {
    if (w.mode === 'hub') {
      drawTextShadow(c, t('hud.biome.sagrato'), VIEW_W - 8, 4, '#f1e6c0', 1, 2);
      drawTextShadow(c, `${t('hud.echi')} ${info.echi ?? 0}`, 8, 4, '#c4a6ff');
      drawTextShadow(c, t(info.pad ? 'hud.hub.pad' : 'hud.hub.keys', { interact: info.keys?.interact ?? 'E' }), VIEW_W / 2, VIEW_H - 10, '#8c95bd', 1, 1);
      return;
    }
    const p = w.player;

    // Vita bassa: bordo rosso che pulsa a tempo, sotto l'HUD.
    const lowHp = p.hp > 0 && p.hp / p.maxHp <= LOW_HP;
    if (lowHp) {
      const k = 0.5 + 0.5 * Math.sin((w.tick / T.beatTicks) * TAU);
      c.globalAlpha = (0.35 + 0.35 * k) * (0.4 + 0.6 * T.flashScale);
      c.drawImage(this.lowHpVignette, 0, 0);
      c.globalAlpha = 1;
    }

    // Vita, con barra di ritardo che mostra il danno appena subito.
    const bw = 92;
    c.fillStyle = '#05060c';
    c.fillRect(6, 3, bw + 4, 9);
    c.fillStyle = '#2a1420';
    c.fillRect(8, 5, bw, 5);
    c.fillStyle = '#ffffff';
    c.fillRect(8, 5, Math.round(bw * clamp(fx.hpLag / p.maxHp, 0, 1)), 5);
    c.fillStyle = lowHp && (w.tick >> 4) % 2 ? '#ff2a4a' : '#e0566f';
    c.fillRect(8, 5, Math.round(bw * clamp(p.hp / p.maxHp, 0, 1)), 5);
    c.fillStyle = '#ff9db0';
    c.fillRect(8, 5, Math.round(bw * clamp(p.hp / p.maxHp, 0, 1)), 1);
    drawTextShadow(c, `${Math.ceil(p.hp)}/${p.maxHp}`, bw + 14, 5, lowHp ? '#ff5a7a' : '#f1e6c0');

    // Seconda riga: scatto e Fiato, ognuno con la sua icona.
    const ready = p.dashCd <= 0 && p.state !== 'dash';
    if (ready && !this.dashWasReady) this.dashFlash = 10;
    this.dashWasReady = ready;
    this.drawIcon(c, 'dash', ready ? '#6fd6ff' : '#2d5a78', 9, 16);
    this.drawBar(c, 14, 15, 30, ready ? 1 : 1 - p.dashCd / Math.max(1, w.stats.dashCooldown), ready ? '#6fd6ff' : '#2d5a78');
    if (this.dashFlash > 0) {
      c.globalAlpha = this.dashFlash / 10;
      c.fillStyle = '#ffffff';
      c.fillRect(13, 14, 32, 5);
      c.globalAlpha = 1;
      this.dashFlash--;
    }
    const part = w.partitura ? PARTITURA_BY_ID[w.partitura] : null;
    const cost = part ? part.cost * w.stats.partituraCost : 100;
    const scoreReady = part !== null && p.fiato >= cost;
    const fiatoCol = scoreReady ? (w.tick >> 3) % 2 ? '#ffffff' : '#9be7ff' : '#4a86b0';
    this.drawIcon(c, 'breath', scoreReady ? '#9be7ff' : '#4a86b0', 53, 16);
    this.drawBar(c, 58, 15, 30, p.fiato / 100, fiatoCol);
    if (part) {
      c.fillStyle = '#f1e6c0';
      c.fillRect(58 + Math.round(30 * clamp(cost / 100, 0, 1)), 14, 1, 5);
      this.drawIcon(c, 'score', part.color, 150, 7);
      drawTextShadow(c, t(`hud.partitura.${part.id}`), 157, 5, scoreReady ? part.color : '#6b7299');
      if (scoreReady) drawTextShadow(c, info.pad ? 'LB' : info.keys?.partitura ?? 'Q', 145, 13, '#ffffff', 1, 1);
    }

    // Partiture attive: affiancate, ognuna con la durata che resta.
    if (w.buffs.length > 0) {
      const list = w.buffs.map((b) => {
        const kind = b.kind === 'damage' ? 'crescendo' : b.kind === 'unison' ? 'unisono' : b.kind === 'voice' ? 'coda' : 'tremolo';
        const def = PARTITURA_BY_ID[kind];
        const label = t(`hud.partitura.${kind}`);
        return { label, color: def.color, k: b.t / ((def.buff?.beats ?? 4) * T.beatTicks), wid: textWidth(label) };
      });
      let x = VIEW_W / 2 - (list.reduce((a, b) => a + b.wid, 0) + 10 * (list.length - 1)) / 2;
      for (const b of list) {
        drawTextShadow(c, b.label, x, 30, b.color);
        c.fillStyle = '#1a2440';
        c.fillRect(Math.round(x), 37, b.wid, 1);
        c.fillStyle = b.color;
        c.fillRect(Math.round(x), 37, Math.round(b.wid * clamp(b.k, 0, 1)), 1);
        x += b.wid + 10;
      }
    }

    // Terza riga: Note e Voci.
    this.drawIcon(c, 'note', '#ffd27a', 9, 25);
    drawTextShadow(c, String(w.notes), 14, 23, '#ffd27a');
    drawTextShadow(c, t('hud.voices'), 40, 23, '#8c95bd');
    for (let i = 0; i < w.voices.length; i++) {
      c.fillStyle = w.voices[i].active ? VOICE_COLORS[i % VOICE_COLORS.length] : '#2a2f4d';
      c.fillRect(42 + t('hud.voices').length * 4 + i * 6, 23, 4, 5);
    }

    // Inventario compatto: una riga di doni e una di reliquie; oltre lo spazio, "+N" (l'elenco completo è nella pausa).
    // Si fa trasparente quando la Corifea ci passa sotto.
    const PER_ROW = 12;
    const STEP = 14;
    const INV_Y = 31;
    const near = p.x < 4 + PER_ROW * STEP + 12 && p.y < INV_Y + 2 * STEP + 18;
    c.globalAlpha = near ? 0.3 : 1;
    const row = (ids: string[], kind: 'boon' | 'relic', y: number, levels?: number[]) => {
      const fits = ids.length > PER_ROW ? PER_ROW - 1 : ids.length;
      for (let i = 0; i < fits; i++) {
        const gx = 4 + i * STEP;
        c.drawImage(itemIcon(kind, ids[i]), gx, y);
        for (let l = 1; l < (levels?.[i] ?? 1); l++) {
          c.fillStyle = '#ffffff';
          c.fillRect(gx + 12, y + 13 - l * 2, 2, 1);
        }
      }
      if (fits < ids.length) drawTextShadow(c, `+${ids.length - fits}`, 4 + fits * STEP + 1, y + 4, '#f1e6c0');
    };
    row(w.boons.map((b) => b.id), 'boon', INV_Y, w.boons.map((b) => b.level));
    row(w.relics, 'relic', w.boons.length > 0 ? INV_Y + STEP : INV_Y);
    c.globalAlpha = 1;

    // Statistiche.
    drawTextShadow(c, `${t(`hud.biome.${w.biome.id}`)}  ${t('hud.room')} ${w.node.layer + 1}/${w.totalRooms}`, VIEW_W - 8, 4, '#f1e6c0', 1, 2);
    drawTextShadow(c, `${t('hud.kills')} ${w.kills}`, VIEW_W - 8, 12, '#8c95bd', 1, 2);
    drawTextShadow(c, `${t('hud.chords')} ${w.chords}`, VIEW_W - 8, 20, '#ffcf5c', 1, 2);
    if (w.countdown > 0 && !w.cleared) {
      const secs = Math.ceil(w.countdown / 60);
      drawTextShadow(c, `${t('hud.countdown')} ${secs}`, VIEW_W / 2, 18, secs <= 10 ? '#ff5a7a' : '#f1e6c0', 2, 1);
    }

    // Barra del boss.
    const boss = w.boss;
    if (boss && !boss.dead) {
      const bwid = 200;
      const x0 = VIEW_W / 2 - bwid / 2;
      const bdef = BOSSES[boss.boss?.id ?? 'organaro'];
      drawTextShadow(c, t(bdef.hudKey), VIEW_W / 2, 2, '#c8d8ff', 1, 1);
      c.fillStyle = '#05060c';
      c.fillRect(x0 - 2, 9, bwid + 4, 6);
      c.fillStyle = '#1a2440';
      c.fillRect(x0, 10, bwid, 4);
      c.fillStyle = (boss.boss?.phase ?? 1) > 1 ? '#6fd6ff' : bdef.mini ? '#c89aff' : '#7fb0ff';
      c.fillRect(x0, 10, Math.round(bwid * clamp(boss.hp / boss.maxHp, 0, 1)), 4);
      c.fillStyle = '#f1e6c0';
      for (const ph of bdef.phases.slice(1)) c.fillRect(Math.round(x0 + bwid * ph.at), 9, 1, 6);
    }

    // Metronomo in basso al centro.
    const beat = Math.floor(w.tick / T.beatTicks) % 4;
    const phase = (w.tick % T.beatTicks) / T.beatTicks;
    const my = VIEW_H - 11;
    for (let i = 0; i < 4; i++) {
      const on = i === beat;
      const size = on ? 5 + Math.round(fx.beatPulse * 2) : 5;
      c.fillStyle = on ? '#ffcf5c' : '#2a2f4d';
      c.fillRect(Math.round(VIEW_W / 2 - 18 + i * 10 - (size - 5) / 2), Math.round(my - (size - 5) / 2), size, size);
    }
    c.fillStyle = '#4a5488';
    c.fillRect(VIEW_W / 2 - 18, my + 7, 35, 1);
    c.fillStyle = '#ffcf5c';
    c.fillRect(Math.round(VIEW_W / 2 - 18 + phase * 34), my + 6, 2, 3);

    if (info.debug) {
      drawText(c, `${t('hud.seed')} ${w.seed}`, 8, VIEW_H - 9, '#4a5488');
      drawText(c, `${Math.round(info.fps)} FPS`, VIEW_W - 8, VIEW_H - 9, '#4a5488', 1, 2);
    }
    if (w.stress) drawTextShadow(c, `${t('hud.stress')} ${w.enemies.length}/${w.projectiles.length}`, VIEW_W / 2, 30, '#ff5a7a', 1, 1);

    if (fx.bannerLife > 0) {
      const k = fx.bannerLife / fx.bannerMax;
      c.globalAlpha = Math.min(1, k * 3, (1 - k) * 8 + 0.1);
      drawTextShadow(c, fx.banner, VIEW_W / 2, 52, fx.bannerColor, 3, 1);
      c.globalAlpha = 1;
    }
  }
}
