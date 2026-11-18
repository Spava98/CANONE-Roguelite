import { BIOMES } from '../data/biomes';
import { t } from '../data/i18n';
import { drawTextShadow } from '../engine/font';
import { VIEW_H, VIEW_W } from '../engine/renderer';

/**
 * Passaggio tra un piano e l'altro: la stanza si chiude sul personaggio, la Corifea scende nel pozzo
 * tra le pareti che cambiano colore dal bioma lasciato a quello nuovo, poi la stanza nuova si apre.
 * È solo presentazione: mentre il passaggio tiene, il ciclo principale non fa avanzare la simulazione
 * (come la pausa), quindi run, seed e bot non cambiano.
 */
export const PASSAGE_TIMES = { out: 0.9, mid: 2.4, in: 0.75 } as const;

export type PassageStage = 'out' | 'cross' | 'mid' | 'in';

export class Passage {
  stage: PassageStage | null = null;
  t = 0;
  from = '';
  to = '';

  /** La stanza si chiude: il bioma cambierà al prossimo passo della simulazione. */
  begin(from: string): void {
    this.stage = 'out';
    this.t = 0;
    this.from = from;
  }

  /** Il bioma è cambiato (dopo la chiusura, o da solo: un nuovo giro del Da capo). */
  arrive(to: string, from?: string): void {
    if (this.stage !== 'out' && this.stage !== 'cross') this.from = from ?? to;
    this.to = to;
    this.stage = 'mid';
    this.t = 0;
  }

  /** Vero quando la simulazione deve restare ferma. */
  holds(): boolean {
    return this.stage === 'out' || this.stage === 'mid';
  }

  update(dt: number): void {
    if (!this.stage) return;
    this.t += dt;
    if (this.stage === 'out' && this.t >= PASSAGE_TIMES.out) {
      this.stage = 'cross';
      this.t = 0;
    } else if (this.stage === 'mid' && this.t >= PASSAGE_TIMES.mid) {
      this.stage = 'in';
      this.t = 0;
    } else if (this.stage === 'in' && this.t >= PASSAGE_TIMES.in) {
      this.stage = null;
    } else if (this.stage === 'cross' && this.t > 1) {
      // Il bioma non è cambiato (run finita nel frattempo): si riapre comunque.
      this.stage = 'in';
      this.t = 0;
    }
  }

  clear(): void {
    this.stage = null;
  }
}

const DARK = '#05060c';
const smooth = (k: number) => k * k * (3 - 2 * k);
const clamp01 = (k: number) => Math.max(0, Math.min(1, k));

function hexMix(a: string, b: string, k: number): string {
  const pa = parseInt(a.slice(1), 16);
  const pb = parseInt(b.slice(1), 16);
  const ch = (s: number) => Math.round(((pa >> s) & 255) * (1 - k) + ((pb >> s) & 255) * k);
  return `rgb(${ch(16)},${ch(8)},${ch(0)})`;
}

/** Pseudo-caso fisso per indice (solo disegno). */
const h1 = (i: number) => {
  const x = Math.sin(i * 127.1 + 311.7) * 43758.5453;
  return x - Math.floor(x);
};

export interface PassageArt {
  /** Sprite del personaggio giocato. */
  hero: HTMLCanvasElement;
  /** Sagome colorate delle Voci, nell'ordine dei colori. */
  voices: HTMLCanvasElement[];
  /** Posizione a schermo del personaggio (centro della chiusura). */
  x: number;
  y: number;
  /** Giro del Da capo (0 nella prima discesa). */
  loop: number;
}

/** Nero con un foro circolare (chiusura sul personaggio e apertura della stanza nuova). */
function iris(c: CanvasRenderingContext2D, x: number, y: number, r: number, rim: string): void {
  c.fillStyle = DARK;
  c.beginPath();
  c.rect(0, 0, VIEW_W, VIEW_H);
  if (r > 0.5) c.arc(x, y, r, 0, Math.PI * 2, true);
  c.fill();
  if (r > 0.5) {
    c.strokeStyle = rim;
    c.globalAlpha = 0.7;
    c.lineWidth = 2;
    c.beginPath();
    c.arc(x, y, r, 0, Math.PI * 2);
    c.stroke();
    c.globalAlpha = 1;
  }
}

export function drawPassage(c: CanvasRenderingContext2D, p: Passage, art: PassageArt): void {
  if (!p.stage) return;
  c.setTransform(1, 0, 0, 1, 0, 0);
  const maxR = Math.hypot(VIEW_W, VIEW_H);
  const from = BIOMES.find((b) => b.id === p.from) ?? BIOMES[0];
  const to = BIOMES.find((b) => b.id === p.to) ?? from;
  if (p.stage === 'out') {
    const k = smooth(clamp01(p.t / PASSAGE_TIMES.out));
    iris(c, art.x, art.y, (1 - k) * maxR * 0.75, from.palette.stone[4]);
    return;
  }
  if (p.stage === 'cross') {
    c.fillStyle = DARK;
    c.fillRect(0, 0, VIEW_W, VIEW_H);
    return;
  }
  if (p.stage === 'in') {
    const k = smooth(clamp01(p.t / PASSAGE_TIMES.in));
    iris(c, art.x, art.y, k * maxR * 0.75, to.palette.stone[4]);
    return;
  }
  drawShaft(c, p, art, from, to);
}

type Biome = (typeof BIOMES)[number];

/** La discesa: pozzo di pietra che scorre verso l'alto, bolle e note che salgono, la Corifea che cade con le sue Voci. */
function drawShaft(c: CanvasRenderingContext2D, p: Passage, art: PassageArt, from: Biome, to: Biome): void {
  const T = PASSAGE_TIMES.mid;
  const k = clamp01(p.t / T);
  const blend = smooth(clamp01((k - 0.2) / 0.6));
  c.fillStyle = hexMix(from.palette.bg, to.palette.bg, blend);
  c.fillRect(0, 0, VIEW_W, VIEW_H);

  // Raggi di luce dall'alto che si spengono scendendo.
  c.globalCompositeOperation = 'lighter';
  c.globalAlpha = 0.1 * (1 - k);
  c.fillStyle = from.palette.stone[4];
  for (let i = 0; i < 4; i++) {
    const x0 = VIEW_W * (0.36 + i * 0.08);
    c.beginPath();
    c.moveTo(x0, 0);
    c.lineTo(x0 + 14, 0);
    c.lineTo(x0 + 40, VIEW_H);
    c.lineTo(x0 + 18, VIEW_H);
    c.fill();
  }
  c.globalAlpha = 1;
  c.globalCompositeOperation = 'source-over';

  // Pareti del pozzo: file di blocchi che salgono (la camera scende); più in basso, più colore del bioma nuovo.
  const speed = 150;
  const scroll = p.t * speed;
  const rowH = 14;
  const wallW = 118;
  for (let side = 0; side < 2; side++) {
    const x0 = side === 0 ? 0 : VIEW_W - wallW;
    for (let r = -1; r < VIEW_H / rowH + 2; r++) {
      const y = Math.round(r * rowH - (scroll % rowH));
      const row = Math.floor((scroll + y) / rowH + 0.5);
      const depth = clamp01((scroll + y) / (T * speed + VIEW_H));
      const mix = smooth(clamp01((depth - 0.2) / 0.5));
      const off = row % 2 === 0 ? 0 : 16;
      for (let bx = -off; bx < wallW; bx += 32) {
        const shade = h1(row * 7 + bx + side * 101) > 0.5 ? 1 : 0;
        c.fillStyle = hexMix(from.palette.stone[shade], to.palette.stone[shade], mix);
        const left = Math.max(x0, x0 + bx + 1);
        const right = Math.min(x0 + wallW, x0 + bx + 31);
        if (right > left) c.fillRect(left, y + 1, right - left, rowH - 2);
      }
    }
    // Bordo interno illuminato.
    c.fillStyle = hexMix(from.palette.stone[3], to.palette.stone[3], blend);
    c.fillRect(side === 0 ? wallW : VIEW_W - wallW - 2, 0, 2, VIEW_H);
  }

  // Bolle e note che salgono veloci.
  const accent = hexMix(from.palette.stone[4], to.palette.stone[4], blend);
  for (let i = 0; i < 44; i++) {
    const vx = wallW + 6 + h1(i) * (VIEW_W - 2 * wallW - 12);
    const sp = 120 + h1(i + 50) * 220;
    const vy = VIEW_H + 10 - ((p.t * sp + h1(i + 99) * (VIEW_H + 20)) % (VIEW_H + 20));
    const x = Math.round(vx + Math.sin(p.t * 3 + i) * 3);
    const y = Math.round(vy);
    if (i % 5 === 0) {
      // Nota: testa, gambo e bandiera.
      c.fillStyle = accent;
      c.globalAlpha = 0.75;
      c.fillRect(x, y, 3, 2);
      c.fillRect(x + 2, y - 5, 1, 5);
      c.fillRect(x + 3, y - 5, 2, 1);
    } else {
      c.fillStyle = '#cfe8ff';
      c.globalAlpha = 0.25 + h1(i + 7) * 0.35;
      const s = h1(i + 13) > 0.7 ? 2 : 1;
      c.fillRect(x, y, s, s);
    }
  }
  c.globalAlpha = 1;

  // La Corifea che scende, con le Voci sopra che ripetono il suo ondeggiare in ritardo.
  const cx = VIEW_W / 2;
  const cy = VIEW_H * 0.46;
  const sway = (tt: number) => Math.sin(tt * 2.6) * 6;
  const prev = c.imageSmoothingEnabled;
  c.imageSmoothingEnabled = false;
  art.voices.forEach((img, i) => {
    const lag = (i + 1) * 0.45;
    c.globalAlpha = Math.max(0.15, 0.5 - i * 0.08);
    // Ogni Voce una figura più in alto, staccata dalla precedente.
    const top = cy - art.hero.height - (i + 1) * (img.height * 2 + 6);
    c.drawImage(img, Math.round(cx + sway(p.t - lag) - img.width), Math.round(top), img.width * 2, img.height * 2);
  });
  c.globalAlpha = 1;
  const hero = art.hero;
  // Scia sopra la testa: sta cadendo.
  c.fillStyle = '#ffffff';
  for (let i = 0; i < 5; i++) {
    c.globalAlpha = 0.3 - i * 0.05;
    const wdt = Math.max(1, 10 - 2 * i);
    c.fillRect(Math.round(cx + sway(p.t - 0.06 * (i + 1)) - wdt / 2), Math.round(cy - hero.height - 6 - i * 5), wdt, 2);
  }
  c.globalAlpha = 1;
  c.drawImage(hero, Math.round(cx + sway(p.t) - hero.width), Math.round(cy - hero.height), hero.width * 2, hero.height * 2);
  c.imageSmoothingEnabled = prev;

  // Nomi: il bioma lasciato sale e si spegne, quello nuovo compare sotto la Corifea.
  if (from.id !== to.id && k < 0.5) {
    c.globalAlpha = clamp01(1 - k * 2.2);
    drawTextShadow(c, t(`hud.biome.${from.id}`), VIEW_W / 2, 26 - k * 40, '#8c95bd', 2, 1);
  }
  const ink = clamp01((k - 0.35) / 0.25);
  if (ink > 0) {
    c.globalAlpha = ink;
    const idx = BIOMES.indexOf(to);
    const sub = art.loop > 0 ? t('encore.loop', { n: art.loop }).toUpperCase() : t('passage.floor', { n: idx + 1, of: BIOMES.length });
    drawTextShadow(c, sub, VIEW_W / 2, VIEW_H * 0.74, '#c4cae6', 1, 1);
    drawTextShadow(c, t(`hud.biome.${to.id}`), VIEW_W / 2, VIEW_H * 0.74 + 12, to.palette.stone[4], 3, 1);
  }
  c.globalAlpha = 1;

  // Ingresso dal nero e uscita verso il nero.
  const veil = Math.max(clamp01(1 - p.t / 0.3), clamp01((p.t - (T - 0.35)) / 0.35));
  if (veil > 0) {
    c.globalAlpha = veil;
    c.fillStyle = DARK;
    c.fillRect(0, 0, VIEW_W, VIEW_H);
    c.globalAlpha = 1;
  }
}
