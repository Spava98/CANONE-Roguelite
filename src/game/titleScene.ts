import { VIEW_H, VIEW_W, makeCanvas } from '../engine/renderer';

/**
 * Scena della schermata iniziale, separata dal gioco: la cattedrale sommersa vista dal fondo della navata.
 * Raggi di luce che filtrano dall'acqua, il rosone che pulsa, bolle e note che salgono, il coro in silhouette
 * che respira e la Corifea davanti, con due Voci che la seguono in ritardo. Nessuno stato di gioco:
 * dipende solo dal tempo, quindi gira anche senza un mondo.
 */
interface Mote {
  x: number;
  y: number;
  v: number;
  ph: number;
  kind: 'bubble' | 'note' | 'dust';
}

const W = VIEW_W;
const H = VIEW_H;
const ROSE = { x: 240, y: 74, r: 30 };

/** Generatore pseudo-casuale locale (la scena non tocca gli stream del gioco). */
function lcg(seed: number): () => number {
  let s = seed >>> 0;
  return () => {
    s = (Math.imul(s, 1664525) + 1013904223) >>> 0;
    return s / 4294967296;
  };
}

export class TitleScene {
  private bg: HTMLCanvasElement;
  private motes: Mote[] = [];
  private rand = lcg(0xc0de);
  private last = 0;

  constructor() {
    this.bg = this.buildBackground();
    for (let i = 0; i < 70; i++) this.motes.push(this.spawn(true));
  }

  private spawn(anywhere: boolean): Mote {
    const r = this.rand();
    const kind: Mote['kind'] = r < 0.45 ? 'bubble' : r < 0.7 ? 'note' : 'dust';
    return {
      x: 20 + this.rand() * (W - 40),
      y: anywhere ? this.rand() * H : H + 4 + this.rand() * 30,
      v: kind === 'bubble' ? 10 + this.rand() * 14 : kind === 'note' ? 6 + this.rand() * 6 : 2 + this.rand() * 3,
      ph: this.rand() * Math.PI * 2,
      kind,
    };
  }

  /** Fondale statico: acqua profonda, navata gotica in prospettiva, rosone, pavimento allagato. */
  private buildBackground(): HTMLCanvasElement {
    const cv = makeCanvas(W, H);
    const c = cv.getContext('2d')!;
    const g = c.createLinearGradient(0, 0, 0, H);
    g.addColorStop(0, '#0e3346');
    g.addColorStop(0.45, '#0a1a33');
    g.addColorStop(1, '#04050c');
    c.fillStyle = g;
    c.fillRect(0, 0, W, H);

    // Archi della navata, dal fondo (piccoli, chiari) verso chi guarda (grandi, scuri).
    const layers = 5;
    for (let k = layers - 1; k >= 0; k--) {
      const t = k / (layers - 1);
      const half = 70 + (1 - t) * 175;
      const top = 30 + t * 34;
      const base = 205 + (1 - t) * 30;
      const shade = Math.round(10 + t * 22);
      c.fillStyle = `rgb(${shade - 4},${shade + 6},${shade + 22})`;
      // Pilastri.
      const pw = 6 + (1 - t) * 14;
      c.fillRect(Math.round(W / 2 - half - pw), top + 20, Math.round(pw), base - top);
      c.fillRect(Math.round(W / 2 + half), top + 20, Math.round(pw), base - top);
      // Arco a sesto acuto.
      c.strokeStyle = `rgb(${shade + 8},${shade + 20},${shade + 40})`;
      c.lineWidth = 2 + (1 - t) * 3;
      c.beginPath();
      c.moveTo(W / 2 - half, top + 40);
      c.quadraticCurveTo(W / 2 - half, top - 8, W / 2, top - 22 + t * 10);
      c.quadraticCurveTo(W / 2 + half, top - 8, W / 2 + half, top + 40);
      c.stroke();
    }

    // Rosone: raggiere e vetri colorati spenti (la luce la aggiunge la scena).
    c.fillStyle = '#081426';
    c.beginPath();
    c.arc(ROSE.x, ROSE.y, ROSE.r + 3, 0, Math.PI * 2);
    c.fill();
    const glass = ['#1d5a6e', '#6e5a1d', '#3a2a6e', '#1d6e4a'];
    for (let i = 0; i < 12; i++) {
      const a0 = (i / 12) * Math.PI * 2;
      const a1 = ((i + 1) / 12) * Math.PI * 2;
      c.fillStyle = glass[i % glass.length];
      c.beginPath();
      c.moveTo(ROSE.x, ROSE.y);
      c.arc(ROSE.x, ROSE.y, ROSE.r, a0 + 0.04, a1 - 0.04);
      c.closePath();
      c.fill();
    }
    c.fillStyle = '#081426';
    c.beginPath();
    c.arc(ROSE.x, ROSE.y, 9, 0, Math.PI * 2);
    c.fill();
    c.fillStyle = '#c9a24a';
    c.beginPath();
    c.arc(ROSE.x, ROSE.y, 5, 0, Math.PI * 2);
    c.fill();

    // Pavimento allagato: linee d'acqua che si allargano verso chi guarda.
    for (let y = 214; y < H; y += 3) {
      const k = (y - 214) / (H - 214);
      c.fillStyle = `rgba(80,150,190,${0.05 + 0.08 * k})`;
      c.fillRect(Math.round(W / 2 - 120 - k * 140), y, Math.round(240 + k * 280), 1);
    }
    return cv;
  }

  draw(c: CanvasRenderingContext2D, now: number): void {
    const t = now / 1000;
    const dt = this.last ? Math.min(0.1, t - this.last) : 0;
    this.last = t;
    c.setTransform(1, 0, 0, 1, 0, 0);
    c.globalAlpha = 1;
    c.globalCompositeOperation = 'source-over';
    c.drawImage(this.bg, 0, 0);

    // Superficie dell'acqua in alto: bande che ondeggiano.
    for (let i = 0; i < 6; i++) {
      const y = 4 + i * 5;
      c.fillStyle = `rgba(150,230,255,${0.05 - i * 0.007})`;
      for (let x = 0; x < W; x += 6) {
        const o = Math.sin(x * 0.05 + t * 1.3 + i) * 2;
        c.fillRect(x, Math.round(y + o), 4, 1);
      }
    }

    // Raggi di luce dall'acqua, attorno al rosone.
    c.globalCompositeOperation = 'lighter';
    for (let i = 0; i < 6; i++) {
      const sway = Math.sin(t * 0.35 + i * 1.7) * 18;
      const x = 70 + i * 68 + sway;
      const a = 0.035 + 0.025 * Math.sin(t * 0.8 + i * 2.1);
      c.fillStyle = `rgba(159,232,255,${Math.max(0, a)})`;
      c.beginPath();
      c.moveTo(x - 6, 0);
      c.lineTo(x + 6, 0);
      c.lineTo(x + 34 + sway * 0.6, H);
      c.lineTo(x - 30 + sway * 0.6, H);
      c.closePath();
      c.fill();
    }
    // Il rosone pulsa a tempo lento.
    const pulse = 0.5 + 0.5 * Math.sin(t * 1.6);
    const glow = c.createRadialGradient(ROSE.x, ROSE.y, 4, ROSE.x, ROSE.y, ROSE.r * 2.6);
    glow.addColorStop(0, `rgba(255,214,140,${0.22 + 0.12 * pulse})`);
    glow.addColorStop(0.4, `rgba(111,214,255,${0.08 + 0.05 * pulse})`);
    glow.addColorStop(1, 'rgba(0,0,0,0)');
    c.fillStyle = glow;
    c.fillRect(ROSE.x - ROSE.r * 3, ROSE.y - ROSE.r * 3, ROSE.r * 6, ROSE.r * 6);
    c.globalCompositeOperation = 'source-over';

    // Bolle, note e pulviscolo che salgono.
    for (const m of this.motes) {
      m.y -= m.v * dt;
      const x = Math.round(m.x + Math.sin(t * 0.9 + m.ph) * (m.kind === 'note' ? 6 : 3));
      const y = Math.round(m.y);
      if (m.kind === 'bubble') {
        c.fillStyle = 'rgba(180,240,255,0.45)';
        c.fillRect(x, y, 2, 2);
        c.fillStyle = 'rgba(255,255,255,0.6)';
        c.fillRect(x, y, 1, 1);
      } else if (m.kind === 'note') {
        // Una croma: testa, gambo, bandierina.
        const a = Math.min(1, Math.max(0, (H - y) / 80)) * Math.min(1, y / 60);
        c.fillStyle = `rgba(255,207,92,${0.55 * a})`;
        c.fillRect(x, y + 4, 3, 2);
        c.fillRect(x + 2, y, 1, 5);
        c.fillRect(x + 3, y + 1, 1, 1);
      } else {
        c.fillStyle = 'rgba(200,220,255,0.25)';
        c.fillRect(x, y, 1, 1);
      }
      if (m.y < -8) Object.assign(m, this.spawn(false));
    }

    this.drawChoir(c, t);

    // Vignetta: i bordi si perdono nel buio dell'acqua.
    const v = c.createRadialGradient(W / 2, H / 2, H * 0.35, W / 2, H / 2, W * 0.62);
    v.addColorStop(0, 'rgba(0,0,0,0)');
    v.addColorStop(1, 'rgba(2,3,8,0.75)');
    c.fillStyle = v;
    c.fillRect(0, 0, W, H);
  }

  /** Il coro in silhouette sui gradini e, davanti, la Corifea con due Voci che la ripetono in ritardo. */
  private drawChoir(c: CanvasRenderingContext2D, t: number): void {
    const singers = [
      { x: 92, y: 222, s: 0.8 }, { x: 132, y: 216, s: 0.85 }, { x: 172, y: 212, s: 0.9 },
      { x: 308, y: 212, s: 0.9 }, { x: 348, y: 216, s: 0.85 }, { x: 388, y: 222, s: 0.8 },
    ];
    singers.forEach((p, i) => {
      const breath = Math.sin(t * 1.6 + i * 0.7) * 1.2;
      this.figure(c, p.x, p.y, p.s, breath, '#03050b', 'rgba(111,214,255,0.35)', 1);
    });
    // Corifea e Voci: la stessa oscillazione, sfasata di "due battute".
    const sway = (k: number) => Math.sin((t - k * 0.9) * 1.2) * 5;
    this.figure(c, 240 + sway(2), 236, 1.05, 0, '#1b3a52', 'rgba(159,232,255,0.5)', 0.22);
    this.figure(c, 240 + sway(1), 236, 1.05, 0, '#1b3a52', 'rgba(159,232,255,0.6)', 0.38);
    this.figure(c, 240 + sway(0), 236, 1.1, Math.sin(t * 1.6) * 1, '#05070f', 'rgba(255,207,92,0.85)', 1);
  }

  /** Una figura incappucciata: cappuccio, spalle, tunica larga in basso; bordo di luce sul lato del rosone. */
  private figure(c: CanvasRenderingContext2D, x: number, y: number, s: number, breath: number, fill: string, rim: string, alpha: number): void {
    c.globalAlpha = alpha;
    const h = 38 * s + breath;
    const w = 14 * s;
    c.fillStyle = fill;
    c.beginPath();
    c.moveTo(x, y - h);
    c.quadraticCurveTo(x + w * 0.55, y - h, x + w * 0.5, y - h * 0.72);
    c.lineTo(x + w, y);
    c.lineTo(x - w, y);
    c.lineTo(x - w * 0.5, y - h * 0.72);
    c.quadraticCurveTo(x - w * 0.55, y - h, x, y - h);
    c.fill();
    c.strokeStyle = rim;
    c.lineWidth = 1;
    c.beginPath();
    c.moveTo(x, y - h);
    c.quadraticCurveTo(x - w * 0.55, y - h, x - w * 0.5, y - h * 0.72);
    c.lineTo(x - w, y);
    c.stroke();
    c.globalAlpha = 1;
  }
}

/** Dimensioni della scena (per i test). */
export const TITLE_SIZE = { w: W, h: H };
