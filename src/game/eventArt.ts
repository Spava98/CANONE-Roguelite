import { makeCanvas } from '../engine/renderer';

/**
 * Le scene degli eventi (stanze "?"): al posto dell'altare generico, ogni evento ha il suo quadro animato,
 * che cambia dopo la scelta (l'organista suona, lo specchio si incrina, il pozzo si spegne...).
 * Otto fotogrammi per stato; ancorati in basso al centro, sul punto dell'altare.
 */
export const EVENT_W = 44;
export const EVENT_H = 36;
export const EVENT_FRAMES = 8;

type Px = (x: number, y: number, w: number, h: number, col: string) => void;
type Drawer = (p: Px, f: number, used: boolean) => void;

const GROUND = EVENT_H - 1;

function line(p: Px, x0: number, y0: number, x1: number, y1: number, col: string): void {
  const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1);
  for (let i = 0; i <= n; i++) p(Math.round(x0 + ((x1 - x0) * i) / n), Math.round(y0 + ((y1 - y0) * i) / n), 1, 1, col);
}

/** Una croma che sale (note che escono da una scena). */
function note(p: Px, x: number, y: number, col: string): void {
  p(x, y + 3, 2, 2, col);
  p(x + 1, y, 1, 4, col);
  p(x + 2, y, 1, 1, col);
}

const organista: Drawer = (p, f, used) => {
  // Organetto portativo: cassa di legno e canne dorate di altezze diverse.
  p(22, 24, 16, 9, '#6a4220'); p(22, 24, 16, 1, '#8a5a2a'); p(23, 26, 14, 2, '#e8dcc0'); p(24, 26, 1, 2, '#2a1a10'); p(28, 26, 1, 2, '#2a1a10'); p(32, 26, 1, 2, '#2a1a10');
  [10, 13, 16, 12, 9].forEach((h, i) => { p(24 + i * 3, 24 - h, 2, h, '#c9a24a'); p(24 + i * 3, 24 - h, 1, h, '#ffdf8a'); p(24 + i * 3, 24 - h, 2, 1, '#1a1208'); });
  // Vecchio seduto sullo sgabello, occhi chiusi, capelli bianchi.
  p(10, 29, 9, 2, '#4a2c14'); p(11, 31, 1, 4, '#4a2c14'); p(17, 31, 1, 4, '#4a2c14');
  p(11, 19, 8, 10, '#3a3a52'); p(12, 20, 1, 8, '#4a4a66');
  p(12, 12, 6, 7, '#e8c8a0'); p(11, 11, 8, 2, '#f4f4fa'); p(11, 12, 1, 4, '#f4f4fa'); p(15, 15, 2, 1, '#6a5a4a'); p(13, 17, 4, 2, '#f4f4fa');
  // Mani sui tasti: si muovono quando suona (dopo la scelta) e sfiorano i tasti prima.
  const hop = used ? f % 2 : (f >> 2) % 2;
  p(19, 22, 4, 2, '#3a3a52'); p(22 + hop, 25 - hop, 2, 1, '#e8c8a0'); p(26 - hop, 25 - (1 - hop), 2, 1, '#e8c8a0');
  if (used) for (let i = 0; i < 3; i++) note(p, 27 + i * 5, 10 - ((f * 2 + i * 5) % 10), i % 2 ? '#ffcf5c' : '#9fe8ff');
};

const fonte: Drawer = (p, f, used) => {
  // Vasca di pietra con il bordo e l'acqua (torbida prima, limpida dopo).
  p(6, 22, 32, 11, '#5a5a6a'); p(6, 22, 32, 2, '#7a7a8a'); p(8, 33, 28, 2, '#3a3a4a');
  const water = used ? '#3a8ac0' : '#2a4a2a';
  p(9, 24, 26, 6, water); p(9, 24, 26, 1, used ? '#9fe8ff' : '#4a7a3a');
  // Colonnina centrale con lo zampillo.
  p(20, 12, 4, 12, '#6a6a7a'); p(19, 11, 6, 2, '#8a8a9a');
  const jet = used ? '#9fe8ff' : '#6a9a4a';
  p(21, 7 - (f % 2), 2, 4, jet); p(19 + (f % 3), 9, 1, 2, jet); p(24 - (f % 3), 9, 1, 2, jet);
  // Bolle che vengono a galla e scoppiano.
  if (!used) {
    const b = [[12, 27], [28, 26], [17, 28], [31, 28]];
    b.forEach(([x, y], i) => { if ((f + i * 2) % 8 < 4) p(x, y - ((f + i * 2) % 4), 2, 2, '#8ac06a'); });
  } else p(11 + (f % 6) * 4, 25, 2, 1, '#ffffff');
};

const spartito: Drawer = (p, f, used) => {
  const bob = [0, 0, 1, 1, 2, 2, 1, 1][f];
  // Ganci a terra.
  p(4, 31, 4, 3, '#4a4a5a'); p(36, 31, 4, 3, '#4a4a5a');
  if (!used) {
    // Spartito sospeso, con il pentagramma e il sigillo rosso.
    p(13, 6 + bob, 18, 14, '#f4ecd8'); p(13, 6 + bob, 18, 1, '#c8bca0');
    for (let i = 0; i < 5; i++) p(15, 9 + bob + i * 2, 14, 1, '#4a4a5a');
    p(18, 10 + bob, 2, 2, '#1a1a24'); p(23, 12 + bob, 2, 2, '#1a1a24'); p(26, 9 + bob, 2, 2, '#1a1a24');
    p(20, 18 + bob, 4, 3, '#a02020'); p(21, 19 + bob, 2, 1, '#e04848');
    // Catene tese dagli angoli ai ganci, maglie che tintinnano.
    for (let i = 0; i < 6; i++) {
      const s = (f + i) % 2;
      p(13 - i * 1.6, 19 + bob + i * 2, 2, 1 + s, '#9a9aaa');
      p(30 + i * 1.6, 19 + bob + i * 2, 2, 1 + s, '#9a9aaa');
    }
  } else {
    // Catene spezzate che penzolano, brandelli a terra.
    for (let i = 0; i < 3; i++) { p(5 + (i % 2), 28 - i * 2, 2, 1, '#9a9aaa'); p(37 - (i % 2), 28 - i * 2, 2, 1, '#9a9aaa'); }
    p(16, 31, 5, 3, '#f4ecd8'); p(24, 32, 4, 2, '#f4ecd8'); p(21, 30, 3, 1, '#a02020');
  }
};

const coro: Drawer = (p, f, used) => {
  // Tre cantori incappucciati: aprono la bocca a turno, senza suono. Dopo la scelta si inchinano.
  for (let i = 0; i < 3; i++) {
    const x = 6 + i * 12;
    const bow = used ? 3 : 0;
    p(x, 16 + bow, 9, 18 - bow, '#3a3048'); p(x + 1, 17 + bow, 1, 16 - bow, '#4a4060');
    p(x + 1, 9 + bow, 7, 8, '#4a4060'); p(x + 2, 11 + bow, 5, 5, '#1a1424');
    const open = !used && Math.floor(f / 2) % 3 === i;
    p(x + 4, 14 + bow, 1, open ? 2 : 1, open ? '#000000' : '#6a5a7a');
    p(x + 3, 12 + bow, 1, 1, '#c4a6ff'); p(x + 5, 12 + bow, 1, 1, '#c4a6ff');
    p(x + 1, 22 + bow, 7, 3, '#e8dcc0');
  }
};

const scommessa: Drawer = (p, f, used) => {
  // Tamburo con i dadi; il giocatore incappucciato dietro, monete sparse.
  p(10, 22, 24, 11, '#8a2a2a'); p(10, 22, 24, 2, '#e8dcc0'); for (let i = 0; i < 4; i++) line(p, 11 + i * 6, 24, 14 + i * 6, 32, '#c9a24a');
  p(14, 6, 16, 16, '#2a2a3a'); p(16, 8, 12, 9, '#14141c'); p(19, 11, 1, 1, '#ffcf5c'); p(24, 11, 1, 1, '#ffcf5c'); p(20, 14, 4, 1, '#e8c8a0');
  p(12, 17, 4, 3, '#e8c8a0'); p(28, 17, 4, 3, '#e8c8a0');
  const hop = used ? 0 : [0, 2, 4, 2, 0, 1, 2, 1][f];
  p(16, 19 - hop, 3, 3, '#f4f4fa'); p(17, 20 - hop, 1, 1, '#1a1a24');
  p(24, 19 - (used ? 0 : 4 - hop), 3, 3, '#f4f4fa'); p(25, 20 - (used ? 0 : 4 - hop), 1, 1, '#a02020');
  p(6, 32, 2, 1, '#ffcf5c'); p(36, 31, 2, 1, '#ffcf5c'); p(38, 33, 2, 1, '#e8c860');
};

const specchio: Drawer = (p, f, used) => {
  // Specchio ovale con la cornice dorata; dentro, la Corifea riflessa al contrario e in ritardo.
  p(13, 2, 18, 30, '#c9a24a'); p(14, 1, 16, 1, '#c9a24a'); p(15, 3, 14, 28, '#05050c');
  p(18, 32, 8, 3, '#8a6a2a');
  const sway = [0, 1, 2, 1, 0, -1, -2, -1][(f + 3) % 8];
  p(20 + sway, 10, 4, 4, '#2a3a5a'); p(19 + sway, 14, 6, 9, '#2a3a5a'); p(20 + sway, 23, 4, 5, '#1a2a4a');
  p(21 + sway, 11, 1, 1, '#9fe8ff');
  if (used) { line(p, 18, 5, 25, 16, '#e8e8ff'); line(p, 25, 16, 20, 28, '#e8e8ff'); line(p, 25, 16, 28, 22, '#e8e8ff'); }
  else p(16, 4 + (f % 4) * 6, 1, 3, 'rgba(200,220,255,0.35)');
};

const mercante: Drawer = (p, f, used) => {
  // Figura di fumo che ondeggia, lanterna su un'asta, merce che fluttua.
  const w = [0, 1, 1, 0, -1, -1, 0, 0][f];
  const smoke = used ? '#2a2438' : '#3a2e52';
  p(12 + w, 8, 10, 8, smoke); p(11, 15, 12, 10, smoke); p(10 - w, 24, 14, 10, smoke); p(13 + w, 6, 7, 3, smoke);
  p(15 + w, 10, 1, 1, '#ffcf5c'); p(18 + w, 10, 1, 1, '#ffcf5c');
  p(26, 6, 1, 28, '#5a4a3a'); p(24, 4, 5, 2, '#5a4a3a');
  p(25, 6, 3, 4, used ? '#6a5a3a' : '#ffcf5c'); p(25, 6, 3, 1, '#3a2a1a');
  if (!used) [[32, 12, '#c4a6ff'], [36, 18, '#9dff9a'], [33, 24, '#ff8a7a']].forEach(([x, y, col], i) => p(x as number, (y as number) + [0, 1, 2, 1][(f + i) % 4], 3, 3, col as string));
};

const pozzo: Drawer = (p, f, used) => {
  // Pozzo di pietra con la tettoia; sul fondo, monete che brillano.
  p(8, 18, 28, 15, '#6a6a7a'); for (let i = 0; i < 4; i++) p(8 + i * 7, 18 + (i % 2) * 5, 6, 1, '#4a4a5a');
  p(10, 16, 24, 4, '#0a0a14');
  p(9, 2, 1, 16, '#5a3a1a'); p(34, 2, 1, 16, '#5a3a1a'); p(6, 1, 32, 3, '#8a3a2a'); p(6, 1, 32, 1, '#aa5a3a');
  p(21, 4, 1, 10, '#c8a870'); p(19, 13, 5, 3, '#5a3a1a');
  if (!used) [[13, 17], [18, 18], [26, 17], [30, 18]].forEach(([x, y], i) => p(x, y, 1, 1, (f + i * 3) % 8 < 3 ? '#ffffff' : '#ffcf5c'));
};

const cantore: Drawer = (p, f, used) => {
  // Colonna spezzata; il cantore ferito appoggiato, il respiro che alza il petto, gocce d'inchiostro.
  p(28, 8, 8, 27, '#5a5a6a'); p(28, 8, 8, 2, '#7a7a8a'); p(30, 6, 3, 2, '#5a5a6a');
  const br = used ? 0 : [0, 0, 1, 1][f % 4];
  if (used) {
    // In piedi, bendato.
    p(16, 10, 8, 24, '#2a4a7a'); p(17, 4, 6, 7, '#e8c8a0'); p(16, 3, 8, 2, '#3a2a1a'); p(16, 16, 8, 2, '#f4f4fa');
  } else {
    p(12, 18 - br, 14, 9 + br, '#2a4a7a'); p(10, 27, 16, 7, '#1a3a6a'); p(22, 12, 6, 7, '#e8c8a0'); p(21, 11, 8, 2, '#3a2a1a');
    p(17, 20 - br, 3, 2, '#1a1a3a');
    const d = f % 8;
    p(18, 22 + d, 1, 2, '#1a1a4a'); if (d > 4) p(17, 33, 3, 1, '#1a1a4a');
  }
};

const metronomo: Drawer = (p, f, used) => {
  // Cassa a piramide incrinata; il pendolo oscilla fuori tempo (o si ferma, dopo).
  for (let y = 0; y < 26; y++) { const w = 6 + Math.floor(y * 0.6); p(22 - w, 8 + y, w * 2, 1, y % 5 === 0 ? '#8a5a2a' : '#6a4220'); }
  p(14, 33, 16, 2, '#4a2c14');
  line(p, 18, 14, 21, 22, '#1a120a'); line(p, 21, 22, 19, 28, '#1a120a');
  const angles = used ? [0, 0, 0, 0, 0, 0, 0, 0] : [-0.5, -0.2, 0.35, 0.6, 0.1, -0.45, 0.5, -0.1];
  const a = angles[f];
  const bx = 22 + Math.sin(a) * 18;
  const by = 30 - Math.cos(a) * 18;
  line(p, 22, 30, Math.round(bx), Math.round(by), '#c9c9d8');
  p(Math.round(22 + Math.sin(a) * 11) - 1, Math.round(30 - Math.cos(a) * 11) - 1, 3, 2, '#ffcf5c');
  // Ingranaggi sparsi a terra.
  p(4, 31, 3, 3, '#9a9aaa'); p(5, 32, 1, 1, '#4a4a5a'); p(37, 32, 4, 2, '#9a9aaa');
};

const DRAWERS: Record<string, Drawer> = {
  organista_cieco: organista,
  fonte_torbida: fonte,
  spartito_proibito: spartito,
  coro_dei_muti: coro,
  scommessa,
  specchio_nero: specchio,
  mercante_d_ombre: mercante,
  pozzo_dei_desideri: pozzo,
  cantore_ferito: cantore,
  metronomo_infranto: metronomo,
};

export function hasEventArt(id: string): boolean {
  return id in DRAWERS;
}

const cache = new Map<string, HTMLCanvasElement>();

/** Fotogramma della scena di un evento, con il contorno scuro. */
export function eventFrame(id: string, f: number, used: boolean): HTMLCanvasElement | null {
  const draw = DRAWERS[id];
  if (!draw) return null;
  const frame = ((f % EVENT_FRAMES) + EVENT_FRAMES) % EVENT_FRAMES;
  const key = `${id}:${frame}:${used ? 1 : 0}`;
  const hit = cache.get(key);
  if (hit) return hit;
  const body = makeCanvas(EVENT_W, EVENT_H);
  const g = body.getContext('2d')!;
  draw((x, y, w, h, col) => {
    g.fillStyle = col;
    g.fillRect(Math.round(x), Math.round(y), Math.max(1, Math.round(w)), Math.max(1, Math.round(h)));
  }, frame, used);
  const out = makeCanvas(EVENT_W + 2, EVENT_H + 2);
  const o = out.getContext('2d')!;
  const data = g.getImageData(0, 0, EVENT_W, EVENT_H).data;
  const solid = (x: number, y: number) => x >= 0 && y >= 0 && x < EVENT_W && y < EVENT_H && data[(y * EVENT_W + x) * 4 + 3] > 40;
  o.fillStyle = '#080a14';
  for (let y = -1; y <= EVENT_H; y++) {
    for (let x = -1; x <= EVENT_W; x++) {
      if (solid(x, y)) continue;
      if (solid(x - 1, y) || solid(x + 1, y) || solid(x, y - 1) || solid(x, y + 1)) o.fillRect(x + 1, y + 1, 1, 1);
    }
  }
  o.drawImage(body, 1, 1);
  cache.set(key, out);
  return out;
}

export { GROUND as EVENT_GROUND };
