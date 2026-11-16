import { makeCanvas } from './renderer';

/**
 * Sprite descritto a caratteri: ogni carattere è una voce della palette, '.' è trasparente.
 * Con `mirror` le righe descrivono solo la metà sinistra. Il contorno è generato in automatico.
 */
export interface SpriteDef {
  rows: string[];
  palette: Record<string, string>;
  mirror?: boolean;
  outline?: string;
}

export interface Sprite {
  w: number;
  h: number;
  img: HTMLCanvasElement;
  /** Sagoma bianca per il flash da colpo. */
  flash: HTMLCanvasElement;
  tints: Map<string, HTMLCanvasElement>;
}

function silhouette(src: HTMLCanvasElement, color: string): HTMLCanvasElement {
  const c = makeCanvas(src.width, src.height);
  const g = c.getContext('2d')!;
  g.drawImage(src, 0, 0);
  g.globalCompositeOperation = 'source-in';
  g.fillStyle = color;
  g.fillRect(0, 0, c.width, c.height);
  return c;
}

export function buildSprite(def: SpriteDef): Sprite {
  const rows = def.mirror ? def.rows.map((r) => r + r.split('').reverse().join('')) : def.rows;
  const h = rows.length;
  const w = rows[0].length;
  const img = makeCanvas(w + 2, h + 2);
  const g = img.getContext('2d')!;
  const solid = (x: number, y: number) => x >= 0 && y >= 0 && x < w && y < h && rows[y][x] !== '.';
  g.fillStyle = def.outline ?? '#080a14';
  for (let y = -1; y <= h; y++) {
    for (let x = -1; x <= w; x++) {
      if (solid(x, y)) continue;
      if (solid(x - 1, y) || solid(x + 1, y) || solid(x, y - 1) || solid(x, y + 1)) g.fillRect(x + 1, y + 1, 1, 1);
    }
  }
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const ch = rows[y][x];
      if (ch === '.') continue;
      g.fillStyle = def.palette[ch] ?? '#ff00ff';
      g.fillRect(x + 1, y + 1, 1, 1);
    }
  }
  return { w: img.width, h: img.height, img, flash: silhouette(img, '#ffffff'), tints: new Map() };
}

/** Sagoma monocromatica dello sprite (usata per le Voci e per i lampeggi di avviso). */
export function tinted(sp: Sprite, color: string): HTMLCanvasElement {
  let c = sp.tints.get(color);
  if (!c) {
    c = silhouette(sp.img, color);
    sp.tints.set(color, c);
  }
  return c;
}
