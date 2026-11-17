import { makeCanvas } from '../engine/renderer';
import { RELIC_BY_ID, RELIC_RARITY_COLOR } from '../data/relics';
import { BOON_BY_ID, TIMBRO_COLOR, type TimbroId } from '../data/boons';
import { PARTITURA_BY_ID } from '../data/partiture';
import { CATEGORY_MOTIF, ITEM_ART, ITEM_MOTIFS, MATERIALS, type ItemCategory } from '../data/itemArt';

/**
 * Sprite degli oggetti. Ogni oggetto ha un disegno che rappresenta cosa è (dati in `src/data/itemArt.ts`);
 * il contorno ha il colore della rarità (reliquie) o del Timbro (doni). Le categorie (dono, reliquia,
 * Partitura, Note, cura) hanno un disegno proprio, usato sulle porte e per gli oggetti non ancora scelti.
 */

export type IconKind = 'relic' | 'boon' | 'partitura';

/** Lato dello sprite, contorno compreso. */
export const ICON_SIZE = 16;

/** Sprite come matrice di caratteri e palette: puro, quindi verificabile nei test. */
export interface IconData {
  rows: string[];
  palette: Record<string, string>;
}

function shade(hex: string, k: number): string {
  const n = parseInt(hex.slice(1), 16);
  const f = (v: number) => Math.max(0, Math.min(255, Math.round(k >= 0 ? v + (255 - v) * k : v * (1 + k))));
  return `#${((1 << 24) | (f((n >> 16) & 255) << 16) | (f((n >> 8) & 255) << 8) | f(n & 255)).toString(16).slice(1)}`;
}

/** Materiale ricavato da un colore (per le categorie tinte del colore del Timbro). */
function materialOf(hex: string): [string, string, string] {
  return [shade(hex, -0.5), hex, shade(hex, 0.45)];
}

/** Compone lo sprite: disegno centrato in 16x16 con il contorno ('o') attorno alla sagoma. */
function compose(motif: string, main: [string, string, string], accent: [string, string, string], rim: string): IconData {
  const src = ITEM_MOTIFS[motif] ?? ITEM_MOTIFS.reliquary;
  const h = src.length;
  const w = src[0].length;
  const ox = Math.floor((ICON_SIZE - w) / 2);
  const oy = Math.floor((ICON_SIZE - h) / 2);
  const grid: string[][] = Array.from({ length: ICON_SIZE }, () => Array<string>(ICON_SIZE).fill('.'));
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (src[y][x] !== '.') grid[oy + y][ox + x] = src[y][x];
  const solid = (x: number, y: number) => x >= 0 && y >= 0 && x < ICON_SIZE && y < ICON_SIZE && grid[y][x] !== '.' && grid[y][x] !== 'o';
  for (let y = 0; y < ICON_SIZE; y++) {
    for (let x = 0; x < ICON_SIZE; x++) {
      if (grid[y][x] === '.' && (solid(x - 1, y) || solid(x + 1, y) || solid(x, y - 1) || solid(x, y + 1))) grid[y][x] = 'o';
    }
  }
  return {
    rows: grid.map((r) => r.join('')),
    palette: { '1': main[0], '2': main[1], '3': main[2], '4': accent[0], '5': accent[2], w: '#ffffff', k: '#0a0a12', o: rim },
  };
}

/** Sprite di un oggetto singolo. */
export function buildIconData(kind: IconKind, id: string): IconData {
  const key = kind === 'partitura' ? `p:${id}` : id;
  const art = ITEM_ART[key] ?? ['reliquary', 'silver', 'gold'];
  let rim = '#c8d0ff';
  if (kind === 'relic') rim = RELIC_RARITY_COLOR[RELIC_BY_ID[id]?.rarity ?? 'common'];
  else if (kind === 'boon') rim = TIMBRO_COLOR[BOON_BY_ID[id]?.timbro ?? 'ottoni'];
  else rim = PARTITURA_BY_ID[id]?.color ?? '#9be7ff';
  return compose(art[0], MATERIALS[art[1]], MATERIALS[art[2]], rim);
}

/** Sprite di una categoria; `color` tinge il dono col colore del Timbro. */
export function buildCategoryData(cat: ItemCategory, color?: string): IconData {
  const motif = CATEGORY_MOTIF[cat];
  switch (cat) {
    case 'dono': {
      const c = color ?? '#ffcf5c';
      return compose(motif, materialOf(c), MATERIALS.gold, shade(c, 0.6));
    }
    case 'reliquia':
      return compose(motif, MATERIALS.gold, MATERIALS.crystal, '#fff0a0');
    case 'partitura':
      return compose(motif, MATERIALS.wood, MATERIALS.paper, '#9be7ff');
    case 'note':
      return compose(motif, MATERIALS.gold, MATERIALS.gold, '#fff0a0');
    default:
      return compose(motif, MATERIALS.red, MATERIALS.red, '#ffb0c0');
  }
}

const canvasCache = new Map<string, HTMLCanvasElement>();
const urlCache = new Map<string, string>();

function toCanvas(d: IconData): HTMLCanvasElement {
  const cv = makeCanvas(ICON_SIZE, ICON_SIZE);
  const g = cv.getContext('2d')!;
  for (let y = 0; y < ICON_SIZE; y++) {
    for (let x = 0; x < ICON_SIZE; x++) {
      const ch = d.rows[y][x];
      if (ch === '.') continue;
      g.fillStyle = d.palette[ch];
      g.fillRect(x, y, 1, 1);
    }
  }
  return cv;
}

/** Sprite di un oggetto su canvas. */
export function itemIcon(kind: IconKind, id: string): HTMLCanvasElement {
  const key = `${kind}:${id}`;
  let cv = canvasCache.get(key);
  if (!cv) {
    cv = toCanvas(buildIconData(kind, id));
    canvasCache.set(key, cv);
  }
  return cv;
}

/** Sprite di una categoria su canvas (il dono tinto dal Timbro). */
export function categoryIcon(cat: ItemCategory, timbro?: TimbroId): HTMLCanvasElement {
  const key = `cat:${cat}:${timbro ?? ''}`;
  let cv = canvasCache.get(key);
  if (!cv) {
    cv = toCanvas(buildCategoryData(cat, timbro ? TIMBRO_COLOR[timbro] : undefined));
    canvasCache.set(key, cv);
  }
  return cv;
}

/** Sprite come immagine per le schermate HTML (carte, pausa, notifiche). */
export function itemIconUrl(kind: IconKind, id: string): string {
  const key = `${kind}:${id}`;
  let u = urlCache.get(key);
  if (!u) {
    u = itemIcon(kind, id).toDataURL();
    urlCache.set(key, u);
  }
  return u;
}
