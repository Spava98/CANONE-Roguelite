import { makeCanvas } from '../engine/renderer';

/**
 * Sprite dei boss principali, disegnati pixel per pixel: ognuno ha una silhouette sua (un organo con la faccia,
 * una campana, un orologio, una mano che indica...) e pose diverse per l'attesa (due fotogrammi), il caricamento
 * e l'attacco. Dalla seconda fase cambia aspetto (crepe, colori più accesi, parti che si staccano).
 * I mini-boss usano ancora gli sprite piccoli.
 */
export const BOSS_W = 40;
export const BOSS_H = 40;
export type BossPose = 'idle' | 'windup' | 'act';

type Px = (x: number, y: number, w: number, h: number, col: string) => void;
type Drawer = (d: Draw, pose: BossPose, phase: number, f: number) => void;

interface Draw {
  p: Px;
  circle: (cx: number, cy: number, r: number, col: string) => void;
  line: (x0: number, y0: number, x1: number, y1: number, col: string) => void;
}

const glow = (pose: BossPose, a: string, b: string) => (pose === 'windup' ? b : a);

const organaro: Drawer = ({ p, circle }, pose, phase, f) => {
  // Canne a corona sopra la consolle; la tastiera è la bocca, due rosoni gli occhi.
  const pipes = [14, 20, 26, 30, 26, 20, 14];
  pipes.forEach((h, i) => {
    const lit = pose === 'act' && (i + f) % 2 === 0;
    p(5 + i * 4, 22 - h, 3, h, lit ? '#ffe9a8' : glow(pose, '#c9a24a', '#ffdf8a'));
    p(5 + i * 4, 22 - h, 1, h, '#fff2c4');
    p(5 + i * 4, 22 - h, 3, 1, '#2a1a08');
  });
  p(3, 20, 34, 18, '#4a2c14'); p(3, 20, 34, 2, '#6a4220'); p(3, 36, 34, 3, '#2a1808');
  circle(12, 26, 3, glow(pose, '#6fd6ff', '#ffffff')); circle(28, 26, 3, glow(pose, '#6fd6ff', '#ffffff'));
  p(11, 25, 2, 2, '#082030'); p(27, 25, 2, 2, '#082030');
  // Tastiera: i tasti si abbassano quando suona.
  p(7, 31, 26, 4, '#e8dcc0');
  for (let i = 0; i < 8; i++) p(8 + i * 3, 31, 1, pose === 'act' && (i + f) % 3 === 0 ? 4 : 2, '#1a1208');
  if (phase >= 2) { p(3, 36, 34, 3, '#2a6a9a'); p(5 + (f % 2) * 20, 35, 6, 1, '#9fe8ff'); }
};

const acquasantiera: Drawer = ({ p, circle }, pose, phase, f) => {
  // Fonte di pietra su un piede, con lo spirito d'acqua che si alza dalla vasca.
  p(15, 30, 10, 8, '#6a6a7a'); p(11, 37, 18, 2, '#4a4a5a');
  p(4, 22, 32, 9, '#7a7a8a'); p(4, 22, 32, 2, '#9a9aaa'); p(6, 23, 28, 3, phase >= 2 ? '#2a8ac0' : '#3a7aa0');
  const rise = pose === 'windup' ? 6 : pose === 'act' ? 10 : 3 + (f % 2);
  circle(20, 18 - rise, 6, '#5ab0e0'); p(15, 18 - rise, 10, rise + 5, '#5ab0e0'); circle(20, 16 - rise, 4, '#9fe8ff');
  p(18, 15 - rise, 1, 2, '#082030'); p(22, 15 - rise, 1, 2, '#082030');
  // Braccia d'acqua che si aprono quando attacca.
  const arm = pose === 'act' ? 9 : 5;
  p(14 - arm, 20 - rise, arm, 2, '#5ab0e0'); p(26, 20 - rise, arm, 2, '#5ab0e0');
  if (pose === 'act') for (let i = 0; i < 4; i++) p(6 + i * 9, 18 - (f + i) % 3 * 2, 2, 2, '#9fe8ff');
};

const corale: Drawer = ({ p, circle }, pose, phase, f) => {
  // Tre teste incappucciate su una sola veste: il coro come un unico corpo.
  p(6, 18, 28, 21, '#3a2a5a'); p(4, 28, 32, 11, '#3a2a5a'); p(8, 19, 2, 19, '#4e3a76');
  [8, 20, 32].forEach((cx, i) => {
    const up = i === 1 ? 4 : 0;
    circle(cx, 13 - up, 6, '#4e3a76'); circle(cx, 14 - up, 4, '#0e0818');
    const open = pose === 'act' || (pose === 'idle' && (f + i) % 2 === 0);
    p(cx - 1, 15 - up, 2, open ? 3 : 1, '#000000');
    p(cx - 2, 12 - up, 1, 1, '#c4a6ff'); p(cx + 1, 12 - up, 1, 1, '#c4a6ff');
  });
  p(10, 26, 20, 6, '#e8dcc0'); for (let i = 0; i < 4; i++) p(12 + i * 4, 28, 3, 1, '#4a4a5a');
  if (phase >= 2) { p(6, 18, 28, 1, '#ffcf5c'); p(4, 38, 32, 1, '#ffcf5c'); }
};

const fanfara: Drawer = ({ p, circle, line }, pose, phase) => {
  // Un tamburo con le gambe e una grande tromba al posto della testa.
  p(9, 22, 22, 12, '#a02828'); p(9, 22, 22, 2, '#e8dcc0'); p(9, 32, 22, 2, '#e8dcc0');
  for (let i = 0; i < 4; i++) line(10 + i * 6, 24, 13 + i * 6, 31, '#ffcf5c');
  p(12, 34, 4, 5, '#2a2a3a'); p(24, 34, 4, 5, '#2a2a3a');
  const lift = pose === 'windup' ? -4 : pose === 'act' ? -2 : 0;
  p(18, 10 + lift, 4, 12, '#c9a24a');
  circle(20, 8 + lift, pose === 'act' ? 9 : 7, '#e8c860'); circle(20, 8 + lift, pose === 'act' ? 6 : 4, '#5a3a08');
  if (pose === 'act') for (let i = 0; i < 3; i++) p(8 + i * 10, 1, 2, 3, '#fff2c4');
  if (phase >= 2) { p(8, 26, 3, 3, '#ffcf5c'); p(29, 26, 3, 3, '#ffcf5c'); }
};

const ventilabro: Drawer = ({ p }, pose, phase, f) => {
  // Mantice a fisarmonica che si gonfia e si schiaccia; due bocchette come occhi.
  const open = pose === 'windup' ? 6 : pose === 'act' ? -3 : f % 2 ? 2 : 0;
  const top = 10 - open;
  p(6, top, 28, 4, '#6a4220'); p(6, 34, 28, 4, '#6a4220');
  const folds = 5;
  const span = 34 - top - 4;
  for (let i = 0; i < folds; i++) {
    const y = top + 4 + Math.round((i * span) / folds);
    p(8, y, 24, Math.max(1, Math.round(span / folds) - 1), i % 2 ? '#8a2a2a' : '#a03a3a');
  }
  p(14, top + 6, 3, 3, '#0a0a14'); p(23, top + 6, 3, 3, '#0a0a14'); p(15, top + 7, 1, 1, '#9fe8ff'); p(24, top + 7, 1, 1, '#9fe8ff');
  if (pose === 'act') for (let i = 0; i < 3; i++) p(2 + i * 15, 38, 6, 1, '#cfe8ff');
  if (phase >= 2) p(19, top, 2, 28, '#e8dcc0');
};

const ottonaio: Drawer = ({ p, circle }, pose, phase, f) => {
  // Golem di ingranaggi con un martello: gli ingranaggi girano, il martello si alza.
  circle(20, 24, 11, '#8a6a2a'); circle(20, 24, 7, '#c9a24a'); circle(20, 24, 3, '#3a2a10');
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * Math.PI * 2 + f * 0.4;
    p(Math.round(19 + Math.cos(a) * 12), Math.round(23 + Math.sin(a) * 12), 3, 3, '#c9a24a');
  }
  circle(20, 9, 5, '#9a9aaa'); p(17, 8, 2, 2, '#ff8a3d'); p(22, 8, 2, 2, '#ff8a3d');
  p(14, 34, 4, 5, '#5a5a6a'); p(22, 34, 4, 5, '#5a5a6a');
  const up = pose === 'windup' ? -10 : pose === 'act' ? 4 : -4;
  p(31, 16 + up, 2, 14, '#5a3a1a'); p(28, 13 + up, 8, 5, '#7a7a8a');
  if (phase >= 2) { circle(20, 24, 3, '#ff8a3d'); p(15, 20, 2, 2, '#ff5a2a'); }
};

const bibliotecario: Drawer = ({ p, circle }, pose, phase, f) => {
  // Alto e scavato, un libro aperto in una mano e l'indice sulle labbra.
  p(14, 14, 12, 25, '#2a3a4a'); p(12, 26, 16, 13, '#2a3a4a'); p(15, 15, 1, 23, '#3a4e64');
  circle(20, 9, 5, '#c8b8a0'); p(16, 4, 8, 3, '#4a4a5a');
  p(18, 8, 1, 1, '#1a1a2e'); p(22, 8, 1, 1, '#1a1a2e'); p(17, 7, 7, 1, '#6a6a7a');
  // Mano allo zitto: alzata durante il caricamento.
  const shh = pose === 'windup';
  p(24, shh ? 10 : 18, 3, shh ? 8 : 6, '#2a3a4a'); p(24, shh ? 10 : 18, 2, 2, '#c8b8a0'); if (shh) p(21, 11, 2, 1, '#c8b8a0');
  // Libro aperto; le pagine volano quando attacca.
  p(4, 20, 10, 7, '#e8dcc0'); p(8, 20, 2, 7, '#8a2a2a'); p(5, 22, 3, 1, '#6a6a7a'); p(10, 22, 3, 1, '#6a6a7a');
  if (pose === 'act') for (let i = 0; i < 3; i++) p(2 + i * 4, 14 - ((f + i) % 3) * 3, 3, 2, '#f4ecd8');
  if (phase >= 2) { p(14, 14, 12, 1, '#9fe8ff'); p(19, 11, 2, 1, '#9fe8ff'); }
};

const palinsesto: Drawer = ({ p, line }, pose, phase, f) => {
  // Una grande pergamena sospesa, con un volto mezzo cancellato e righe di scrittura che si raschiano.
  const bob = f % 2;
  p(5, 4 + bob, 30, 32, '#e8dcc0'); p(5, 4 + bob, 30, 2, '#c8b890'); p(5, 34 + bob, 30, 2, '#c8b890');
  p(3, 3 + bob, 3, 5, '#a08a60'); p(34, 3 + bob, 3, 5, '#a08a60'); p(3, 32 + bob, 3, 5, '#a08a60'); p(34, 32 + bob, 3, 5, '#a08a60');
  for (let i = 0; i < 7; i++) p(8, 8 + bob + i * 4, i % 2 ? 18 : 24, 1, phase >= 2 && i % 3 === 0 ? '#c8b890' : '#6a5a4a');
  // Il volto: occhi e bocca scritti a inchiostro, metà raschiati.
  p(13, 14 + bob, 4, 2, '#1a1a2e'); p(23, 14 + bob, 4, 2, '#1a1a2e'); p(15, 23 + bob, 10, 2, '#1a1a2e');
  p(20, 12 + bob, 10, 14, 'rgba(232,220,192,0.75)');
  if (pose !== 'idle') line(8, 30 + bob, 32, 8 + bob, pose === 'act' ? '#a02020' : '#6a5a4a');
};

const indice: Drawer = ({ p, circle }, pose, phase) => {
  // Una mano gigante che esce da un polsino e indica.
  p(4, 22, 12, 12, '#e8dcc0'); p(4, 22, 12, 2, '#c8b890'); p(6, 26, 8, 1, '#8a8a9a');
  p(14, 20, 14, 14, '#d8b898'); p(14, 20, 14, 2, '#e8c8a8');
  for (let i = 0; i < 3; i++) p(16 + i * 4, 32, 3, 4, '#c8a888');
  const point = pose === 'windup' ? 2 : pose === 'act' ? 6 : 0;
  p(26, 21, 8 + point, 4, '#d8b898'); p(31 + point, 21, 3, 4, '#e8c8a8'); p(33 + point, 22, 2, 2, '#f4dcc0');
  p(24, 15, 4, 6, '#d8b898');
  if (pose === 'act') circle(38, 23, 2, '#ffcf5c');
  if (phase >= 2) { p(17, 24, 1, 6, '#8a2a2a'); p(20, 23, 1, 7, '#8a2a2a'); }
};

const campanone: Drawer = ({ p, circle }, pose, phase, f) => {
  // La grande campana, con il batacchio come lingua e una faccia severa; oscilla prima di suonare.
  const tilt = pose === 'windup' ? (f % 2 ? 2 : -2) : 0;
  for (let y = 0; y < 26; y++) {
    const half = 6 + Math.floor(y * 0.55) + (y > 20 ? 2 : 0);
    p(20 - half + Math.round((tilt * (26 - y)) / 26), 6 + y, half * 2, 1, y % 6 === 0 ? '#e8c860' : '#c9a24a');
  }
  p(17, 2, 6, 4, '#8a6a2a'); p(6, 31, 28, 2, '#8a6a2a');
  p(14, 16, 3, 2, '#3a2a08'); p(23, 16, 3, 2, '#3a2a08'); p(15, 21, 10, 1, '#3a2a08');
  circle(20 + (pose === 'act' ? (f % 2 ? 4 : -4) : 0), 35, 3, '#5a4a2a');
  if (phase >= 2) { p(26, 10, 1, 8, '#2a1a08'); p(25, 17, 2, 1, '#2a1a08'); p(12, 24, 1, 5, '#2a1a08'); }
};

const orologio: Drawer = ({ p, circle, line }, pose, phase, f) => {
  // Quadrante con numeri, lancette che girano e un pendolo sotto.
  circle(20, 16, 14, '#8a6a2a'); circle(20, 16, 12, '#f4ecd8');
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * Math.PI * 2;
    p(Math.round(20 + Math.cos(a) * 10), Math.round(16 + Math.sin(a) * 10), 1, 1, '#2a2a3a');
  }
  const ha = -Math.PI / 2 + f * 0.8 + (pose === 'act' ? 1.2 : 0);
  const ma = -Math.PI / 2 + f * 2.2 + (pose === 'windup' ? 2 : 0);
  line(20, 16, Math.round(20 + Math.cos(ha) * 6), Math.round(16 + Math.sin(ha) * 6), '#1a1a2e');
  line(20, 16, Math.round(20 + Math.cos(ma) * 10), Math.round(16 + Math.sin(ma) * 10), pose === 'act' ? '#ff5a7a' : '#2a2a3a');
  p(19, 15, 3, 3, '#c9a24a');
  const sw = [-4, -2, 0, 2, 4, 2, 0, -2][(f * 2 + (pose === 'act' ? 1 : 0)) % 8];
  line(20, 30, 20 + sw, 37, '#8a6a2a'); circle(20 + sw, 37, 2, '#c9a24a');
  p(16, 29, 8, 2, '#6a4220');
  if (phase >= 2) { line(12, 8, 18, 14, '#6a5a4a'); line(25, 20, 30, 24, '#6a5a4a'); }
};

const scampanio: Drawer = ({ p, line }, pose, _phase, f) => {
  // Un'impalcatura di legno con cinque campane che oscillano a turno.
  p(3, 6, 34, 3, '#6a4220'); p(4, 9, 2, 30, '#5a3a1a'); p(34, 9, 2, 30, '#5a3a1a'); p(4, 22, 32, 2, '#5a3a1a');
  [[10, 9, 5], [20, 9, 6], [30, 9, 5], [14, 24, 4], [26, 24, 4]].forEach(([cx, y, s], i) => {
    const sw = pose === 'idle' ? ((f + i) % 2 ? 1 : -1) : pose === 'windup' ? (i % 2 ? 2 : -2) : (f % 2 ? 3 : -3);
    line(cx, y, cx + sw, y + 3, '#c8a870');
    for (let k = 0; k < s + 2; k++) p(cx + sw - Math.floor((k + 2) / 2), y + 3 + k, Math.floor((k + 2) / 2) * 2, 1, k % 3 === 0 ? '#e8c860' : '#c9a24a');
  });
};

const silenzio: Drawer = ({ p, circle }, pose, phase, f) => {
  // Una figura di vuoto con il mantello stellato, il volto bianco senza bocca e una corona di note spezzate.
  p(8, 14, 24, 25, '#0a0a18'); p(4, 26, 32, 13, '#0a0a18');
  for (let i = 0; i < 9; i++) p(6 + ((i * 7 + f) % 28), 18 + ((i * 11) % 19), 1, 1, i % 3 ? '#6a6aa0' : '#e8e8ff');
  circle(20, 11, 6, '#e8e8ff'); p(17, 10, 2, 2, '#0a0a18'); p(22, 10, 2, 2, '#0a0a18');
  if (pose !== 'idle') p(16, 9, 8, 1, '#b090ff');
  // Corona: note spezzate che fluttuano.
  for (let i = 0; i < 5; i++) {
    const up = (f + i) % 2;
    p(10 + i * 5, 2 - up, 2, 2, phase >= 3 ? '#ff5a7a' : '#b090ff'); p(11 + i * 5, -1 - up + 3, 1, 1, '#e8e8ff');
  }
  if (pose === 'act') { p(0, 24, 4, 1, '#e8e8ff'); p(36, 24, 4, 1, '#e8e8ff'); }
  if (phase >= 2) p(12, 14, 16, 1, '#e8e8ff');
};

const primaVoce: Drawer = ({ p, circle }, pose, phase, f) => {
  // La Corifea giovane, tutta d'oro: capelli che ondeggiano, braccia aperte quando canta.
  const hair = f % 2;
  p(14, 4, 12, 4, '#ffcf5c'); p(12 + hair, 6, 3, 14, '#ffcf5c'); p(25 - hair, 6, 3, 14, '#ffcf5c');
  circle(20, 10, 5, '#fff6d8'); p(18, 9, 1, 1, '#5a3a08'); p(22, 9, 1, 1, '#5a3a08');
  p(19, 12, 2, pose === 'act' ? 2 : 1, pose === 'act' ? '#8a4a08' : '#e8c890');
  p(14, 16, 12, 12, '#fff2c4'); p(11, 26, 18, 13, '#fff2c4'); p(15, 17, 1, 20, '#ffdf8a');
  const arms = pose === 'act' ? 10 : pose === 'windup' ? 6 : 2;
  p(14 - arms, 18 - (pose === 'act' ? 3 : 0), arms, 2, '#fff2c4'); p(26, 18 - (pose === 'act' ? 3 : 0), arms, 2, '#fff2c4');
  if (phase >= 2) { circle(20, 10, 8, 'rgba(255,207,92,0.25)'); p(11, 38, 18, 1, '#ffcf5c'); }
  if (phase >= 3) { p(20, 16, 1, 22, '#c9962a'); }
};

const DRAWERS: Record<string, Drawer> = {
  organaro, acquasantiera, corale, fanfara, ventilabro, ottonaio, bibliotecario, palinsesto, indice,
  campanone, orologio, scampanio, silenzio, prima_voce: primaVoce,
};

export function hasBossArt(id: string): boolean {
  return id in DRAWERS;
}

const cache = new Map<string, { img: HTMLCanvasElement; flash: HTMLCanvasElement }>();

/** Fotogramma del boss per posa, fase e tempo; con il contorno scuro e la sagoma bianca per il lampo. */
export function bossFrame(id: string, pose: BossPose, phase: number, f: number): { img: HTMLCanvasElement; flash: HTMLCanvasElement } | null {
  const draw = DRAWERS[id];
  if (!draw) return null;
  const frame = ((f % 8) + 8) % 8;
  const ph = Math.max(1, Math.min(3, phase));
  const key = `${id}:${pose}:${ph}:${frame}`;
  const hit = cache.get(key);
  if (hit) return hit;
  const body = makeCanvas(BOSS_W, BOSS_H);
  const g = body.getContext('2d')!;
  const p: Px = (x, y, w, h, col) => {
    g.fillStyle = col;
    g.fillRect(Math.round(x), Math.round(y), Math.max(1, Math.round(w)), Math.max(1, Math.round(h)));
  };
  const d: Draw = {
    p,
    circle: (cx, cy, r, col) => {
      for (let y = -r; y <= r; y++) {
        const hw = Math.round(Math.sqrt(Math.max(0, r * r - y * y)));
        p(cx - hw, cy + y, hw * 2 + 1, 1, col);
      }
    },
    line: (x0, y0, x1, y1, col) => {
      const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1);
      for (let i = 0; i <= n; i++) p(x0 + ((x1 - x0) * i) / n, y0 + ((y1 - y0) * i) / n, 1, 1, col);
    },
  };
  draw(d, pose, ph, frame);
  const out = makeCanvas(BOSS_W + 2, BOSS_H + 2);
  const o = out.getContext('2d')!;
  const data = g.getImageData(0, 0, BOSS_W, BOSS_H).data;
  const solid = (x: number, y: number) => x >= 0 && y >= 0 && x < BOSS_W && y < BOSS_H && data[(y * BOSS_W + x) * 4 + 3] > 60;
  o.fillStyle = '#080a14';
  for (let y = -1; y <= BOSS_H; y++) {
    for (let x = -1; x <= BOSS_W; x++) {
      if (solid(x, y)) continue;
      if (solid(x - 1, y) || solid(x + 1, y) || solid(x, y - 1) || solid(x, y + 1)) o.fillRect(x + 1, y + 1, 1, 1);
    }
  }
  o.drawImage(body, 1, 1);
  const flash = makeCanvas(out.width, out.height);
  const fg = flash.getContext('2d')!;
  fg.drawImage(out, 0, 0);
  fg.globalCompositeOperation = 'source-in';
  fg.fillStyle = '#ffffff';
  fg.fillRect(0, 0, flash.width, flash.height);
  const res = { img: out, flash };
  cache.set(key, res);
  return res;
}
