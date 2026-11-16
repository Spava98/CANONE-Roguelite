import { Renderer, VIEW_H, VIEW_W, makeCanvas } from '../engine/renderer';
import { buildSprite, tinted, type Sprite } from '../engine/sprites';
import { drawText, drawTextShadow } from '../engine/font';
import { Rng, hashString } from '../engine/rng';
import { TAU, clamp, lerp } from '../engine/math';
import { SPRITES } from '../data/sprites';
import type { SwingDef } from '../data/weapons';
import { t } from '../data/i18n';
import { T } from './tuning';
import { ARENA, type Enemy } from './sim/types';
import type { World } from './sim/world';
import { VOICE_COLORS, type Fx } from './fx';

export interface HudInfo {
  fps: number;
}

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

/** Pavimento della Navata Allagata, generato dal seed (solo estetica). */
function buildFloor(seed: string): HTMLCanvasElement {
  const cv = makeCanvas(VIEW_W, VIEW_H);
  const g = cv.getContext('2d')!;
  const r = new Rng(hashString(`${seed}::floor`));
  const aw = ARENA.x1 - ARENA.x0;
  const ah = ARENA.y1 - ARENA.y0;

  // Muri di mattoni.
  g.fillStyle = '#0d1122';
  g.fillRect(0, 0, VIEW_W, VIEW_H);
  g.fillStyle = '#080b17';
  for (let y = 0; y < VIEW_H; y += 8) {
    g.fillRect(0, y, VIEW_W, 1);
    for (let x = (y / 8) % 2 ? 8 : 0; x < VIEW_W; x += 16) g.fillRect(x, y, 1, 8);
  }

  // Lastre.
  const tiles = ['#172039', '#19233f', '#151d35', '#1b2644'];
  for (let ty = ARENA.y0; ty < ARENA.y1; ty += 16) {
    for (let tx = ARENA.x0; tx < ARENA.x1; tx += 16) {
      g.fillStyle = r.pick(tiles);
      g.fillRect(tx, ty, Math.min(16, ARENA.x1 - tx), Math.min(16, ARENA.y1 - ty));
    }
  }
  g.fillStyle = '#0f1529';
  for (let ty = ARENA.y0; ty < ARENA.y1; ty += 16) g.fillRect(ARENA.x0, ty, aw, 1);
  for (let tx = ARENA.x0; tx < ARENA.x1; tx += 16) g.fillRect(tx, ARENA.y0, 1, ah);
  for (let i = 0; i < 260; i++) {
    g.fillStyle = r.chance(0.5) ? '#24305a' : '#111830';
    g.fillRect(Math.floor(r.range(ARENA.x0, ARENA.x1)), Math.floor(r.range(ARENA.y0, ARENA.y1)), 1, 1);
  }

  // Crepe.
  g.strokeStyle = '#0b1021';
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

  // Pozze d'acqua.
  g.save();
  g.beginPath();
  g.rect(ARENA.x0, ARENA.y0, aw, ah);
  g.clip();
  for (let i = 0; i < 8; i++) {
    const x = r.range(ARENA.x0, ARENA.x1);
    const y = r.range(ARENA.y0, ARENA.y1);
    const rx = r.range(14, 42);
    const ry = rx * r.range(0.35, 0.6);
    g.fillStyle = 'rgba(70,160,190,0.13)';
    g.beginPath();
    g.ellipse(x, y, rx, ry, 0, 0, TAU);
    g.fill();
    g.strokeStyle = 'rgba(150,225,245,0.13)';
    g.stroke();
  }
  // Intarsio dorato al centro: il segno del coro.
  g.strokeStyle = 'rgba(255,207,92,0.12)';
  for (const rad of [26, 44, 48]) {
    g.beginPath();
    g.arc(VIEW_W / 2, (ARENA.y0 + ARENA.y1) / 2, rad, 0, TAU);
    g.stroke();
  }
  g.restore();

  // Bordo e ombra del muro superiore.
  const shade = g.createLinearGradient(0, ARENA.y0, 0, ARENA.y0 + 8);
  shade.addColorStop(0, 'rgba(0,0,0,0.45)');
  shade.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = shade;
  g.fillRect(ARENA.x0, ARENA.y0, aw, 8);
  g.fillStyle = '#1c2547';
  g.fillRect(ARENA.x0 - 2, ARENA.y0 - 8, aw + 4, 8);
  g.fillStyle = '#34448a';
  g.fillRect(ARENA.x0 - 2, ARENA.y0 - 8, aw + 4, 1);
  g.strokeStyle = '#2a366a';
  g.strokeRect(ARENA.x0 - 0.5, ARENA.y0 - 0.5, aw + 1, ah + 1);
  return cv;
}

function buildPillar(): HTMLCanvasElement {
  const cv = makeCanvas(24, 36);
  const g = cv.getContext('2d')!;
  g.fillStyle = '#080a14';
  g.fillRect(3, 5, 18, 28);
  g.fillRect(1, 1, 22, 7);
  g.fillRect(1, 29, 22, 7);
  g.fillStyle = '#2c3a68';
  g.fillRect(4, 7, 16, 23);
  g.fillStyle = '#42548f';
  g.fillRect(5, 7, 4, 23);
  g.fillStyle = '#1e2849';
  g.fillRect(16, 7, 4, 23);
  g.fillStyle = '#5567a6';
  g.fillRect(2, 2, 20, 5);
  g.fillStyle = '#7a8cd0';
  g.fillRect(2, 2, 20, 1);
  g.fillStyle = '#1e2849';
  g.fillRect(2, 30, 20, 5);
  return cv;
}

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

/** Angolo del diapason durante il fendente: parte da un lato dell'arco e spazza fino all'altro. */
function swingAngle(base: number, phase: number, t: number, s: SwingDef, idx: number): number {
  const dir = idx % 2 === 0 ? 1 : -1;
  const half = s.arc / 2;
  if (phase === 1) return base - dir * half;
  if (phase === 2) return base + dir * half * (clamp((t - s.windup) / s.active, 0, 1) * 2 - 1);
  if (phase === 3) return base + dir * half;
  return base;
}

interface DrawItem {
  y: number;
  kind: number;
  ref: unknown;
  idx: number;
}

export class GameView {
  private sprites: Record<string, Sprite> = {};
  private floor: HTMLCanvasElement;
  private pillar = buildPillar();
  private vignette = buildVignette();
  private glowWarm = makeGlow(120, 'rgba(255,220,150,0.22)');
  private glowShot = makeGlow(16, 'rgba(255,70,110,0.75)');
  private items: DrawItem[] = [];

  constructor(private r: Renderer, seed: string) {
    for (const id in SPRITES) this.sprites[id] = buildSprite(SPRITES[id]);
    this.floor = buildFloor(seed);
  }

  setSeed(seed: string): void {
    this.floor = buildFloor(seed);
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
    const c = this.r.ctx;
    const mag = fx.trauma * fx.trauma * 7 * T.shakeScale;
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
    this.drawGround(c, w, fx, alpha);
    this.drawEntities(c, w, fx, alpha);
    this.drawProjectiles(c, w, alpha);
    this.drawEffects(c, fx);
    c.restore();

    c.drawImage(this.vignette, 0, 0);
    if (fx.flashA > 0) {
      c.globalAlpha = fx.flashA;
      c.fillStyle = fx.flashColor;
      c.fillRect(0, 0, VIEW_W, VIEW_H);
      c.globalAlpha = 1;
    }
    this.drawHud(c, w, fx, info);
  }

  private drawGround(c: CanvasRenderingContext2D, w: World, fx: Fx, alpha: number): void {
    const p = w.player;
    const px = lerp(p.px, p.x, alpha);
    const py = lerp(p.py, p.y, alpha);

    // Alone caldo attorno alla Corifea, che pulsa a tempo.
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

    // Telegrafi degli attacchi nemici.
    for (const e of w.enemies) {
      if (e.dead) continue;
      const def = e.def;
      const ex = lerp(e.px, e.x, alpha);
      const ey = lerp(e.py, e.y, alpha);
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
      if (e.dead) continue;
      const ex = lerp(e.px, e.x, alpha);
      const ey = lerp(e.py, e.y, alpha) + e.def.radius;
      c.moveTo(ex + e.def.radius + 1, ey);
      c.ellipse(ex, ey, e.def.radius + 1, (e.def.radius + 1) * 0.42, 0, 0, TAU);
    }
    c.moveTo(px + 6, py + 5);
    c.ellipse(px, py + 5, 6, 2.5, 0, 0, TAU);
    c.fill();
  }

  private drawEnemy(c: CanvasRenderingContext2D, w: World, e: Enemy, alpha: number): void {
    const def = e.def;
    const sp = this.sprites[def.sprite];
    let x = lerp(e.px, e.x, alpha);
    const y = lerp(e.py, e.y, alpha);
    let img = sp.img;
    let sx = 1;
    let sy = 1 + Math.sin(w.tick * 0.18 + e.id) * 0.04;
    if (e.state === 'windup') {
      const k = clamp(e.t / def.windup, 0, 1);
      sx = 1 + 0.2 * k;
      sy = 1 - 0.2 * k;
      x += ((e.t & 1) * 2 - 1) * k;
      if (k > 0.55 && (e.t >> 1) % 2 === 0) img = tinted(sp, '#ffe08a');
    } else if (e.state === 'act' && def.ai === 'rusher') {
      sx = 1.28;
      sy = 0.78;
    } else if (e.state === 'act' && def.ai === 'slammer') {
      sx = 1.2;
      sy = 0.8;
    }
    if (e.flash > 0) img = sp.flash;
    const face = e.state === 'idle' ? (w.player.x >= e.x ? 1 : -1) : e.ax >= 0 ? 1 : -1;
    this.blit(c, img, x, y + def.radius, face, sx, sy);

    if (e.shield > 0) {
      c.strokeStyle = 'rgba(127,240,222,0.9)';
      c.fillStyle = 'rgba(127,240,222,0.12)';
      c.beginPath();
      c.arc(x, y - 1, def.radius + 5, 0, TAU);
      c.fill();
      c.stroke();
    }
    if (e.hp < def.hp) {
      const bw = Math.max(10, def.radius * 2 + 4);
      const top = Math.round(y + def.radius - sp.h - 3);
      c.fillStyle = '#05060c';
      c.fillRect(Math.round(x - bw / 2) - 1, top - 1, bw + 2, 3);
      c.fillStyle = def.color;
      c.fillRect(Math.round(x - bw / 2), top, Math.max(1, Math.round(bw * clamp(e.hp / def.hp, 0, 1))), 1);
    }
  }

  private drawEntities(c: CanvasRenderingContext2D, w: World, fx: Fx, alpha: number): void {
    const corifea = this.sprites.corifea;

    // Scie dello scatto, sotto a tutto.
    for (const g of fx.ghosts) {
      c.globalAlpha = 0.45 * (g.life / g.max);
      this.blit(c, tinted(corifea, g.color), g.x, g.y + 5, g.face, 1.15, 0.9);
    }
    c.globalAlpha = 1;

    const items = this.items;
    items.length = 0;
    for (const ob of w.obstacles) items.push({ y: ob.y + ob.r, kind: 0, ref: ob, idx: 0 });
    for (const e of w.enemies) if (!e.dead) items.push({ y: e.y + e.def.radius, kind: 1, ref: e, idx: 0 });
    for (let i = 0; i < w.voices.length; i++) if (w.voices[i].active) items.push({ y: w.voices[i].y + 5, kind: 2, ref: w.voices[i], idx: i });
    items.push({ y: w.player.y + 5, kind: 3, ref: w.player, idx: 0 });
    items.sort((a, b) => a.y - b.y);

    for (const it of items) {
      if (it.kind === 0) {
        const ob = it.ref as { x: number; y: number; r: number };
        c.drawImage(this.pillar, Math.round(ob.x - 12), Math.round(ob.y + ob.r - 34));
      } else if (it.kind === 1) {
        this.drawEnemy(c, w, it.ref as Enemy, alpha);
      } else if (it.kind === 2) {
        const v = w.voices[it.idx];
        const color = VOICE_COLORS[it.idx % VOICE_COLORS.length];
        const x = lerp(v.px, v.x, alpha);
        const y = lerp(v.py, v.y, alpha);
        c.globalAlpha = 0.6;
        this.blit(c, tinted(corifea, color), x, y + 5, v.face, v.dashing ? 1.25 : 1, v.dashing ? 0.8 : 1);
        const s = w.weapon.combo[v.swingIdx];
        const base = Math.atan2(v.aimY, v.aimX);
        this.drawFork(c, x, y - 4, v.phase > 0 ? swingAngle(base, v.phase, s.windup + s.active / 2, s, v.swingIdx) : base, color);
        c.globalAlpha = 1;
      } else {
        const p = w.player;
        if (p.blink > 0 && (p.blink >> 2) % 2 === 0) continue;
        const x = lerp(p.px, p.x, alpha);
        const y = lerp(p.py, p.y, alpha);
        const moving = Math.abs(p.vx) + Math.abs(p.vy) > 20;
        const bob = moving && p.state === 'free' ? Math.sin(w.tick * 0.45) * 0.06 : 0;
        const dash = p.state === 'dash';
        this.blit(c, corifea.img, x, y + 5, p.face, dash ? 1.3 : 1 - bob, dash ? 0.75 : 1 + bob);
        const s = w.weapon.combo[p.swingIdx];
        const base = Math.atan2(p.state === 'attack' ? p.swingDY : p.aimY, p.state === 'attack' ? p.swingDX : p.aimX);
        this.drawFork(c, x, y - 4, swingAngle(base, p.swingPhase, p.stateT, s, p.swingIdx), p.swingPhase === 2 ? '#ffffff' : '#ffcf5c');
      }
    }
  }

  private drawProjectiles(c: CanvasRenderingContext2D, w: World, alpha: number): void {
    c.globalCompositeOperation = 'lighter';
    for (const pr of w.projectiles) {
      c.drawImage(this.glowShot, Math.round(lerp(pr.px, pr.x, alpha) - 8), Math.round(lerp(pr.py, pr.y, alpha) - 8));
    }
    c.globalCompositeOperation = 'source-over';
    for (const pr of w.projectiles) {
      const x = Math.round(lerp(pr.px, pr.x, alpha));
      const y = Math.round(lerp(pr.py, pr.y, alpha));
      c.fillStyle = '#ff5a7a';
      c.fillRect(x - 2, y - 1, 4, 2);
      c.fillRect(x - 1, y - 2, 2, 4);
      c.fillStyle = '#ffffff';
      c.fillRect(x - 1, y - 1, 2, 2);
    }
  }

  private drawEffects(c: CanvasRenderingContext2D, fx: Fx): void {
    c.globalCompositeOperation = 'lighter';
    // Fendenti: mezzelune che svaniscono.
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
    for (const p of fx.parts) {
      if (!p.add) continue;
      c.globalAlpha = p.life / p.max;
      c.fillStyle = p.color;
      c.fillRect(Math.round(p.x), Math.round(p.y), p.size, p.size);
    }
    for (const b of fx.beams) {
      c.globalAlpha = b.life / b.max;
      c.strokeStyle = b.color;
      c.lineWidth = 2;
      c.beginPath();
      c.moveTo(b.x1, b.y1);
      c.lineTo(b.x2, b.y2);
      c.stroke();
    }
    c.lineWidth = 1;
    c.globalCompositeOperation = 'source-over';
    for (const p of fx.parts) {
      if (p.add) continue;
      c.globalAlpha = p.life / p.max;
      c.fillStyle = p.color;
      c.fillRect(Math.round(p.x), Math.round(p.y), p.size, p.size);
    }
    for (const n of fx.numbers) {
      c.globalAlpha = Math.min(1, (n.life / n.max) * 2.5);
      drawTextShadow(c, n.text, n.x, n.y, n.color, n.scale, 1);
    }
    c.globalAlpha = 1;
  }

  private drawHud(c: CanvasRenderingContext2D, w: World, fx: Fx, info: HudInfo): void {
    const p = w.player;

    // Vita, con barra di ritardo che mostra il danno appena subito.
    const bw = 92;
    c.fillStyle = '#05060c';
    c.fillRect(6, 5, bw + 4, 9);
    c.fillStyle = '#2a1420';
    c.fillRect(8, 7, bw, 5);
    c.fillStyle = '#ffffff';
    c.fillRect(8, 7, Math.round(bw * clamp(fx.hpLag / p.maxHp, 0, 1)), 5);
    c.fillStyle = '#e0566f';
    c.fillRect(8, 7, Math.round(bw * clamp(p.hp / p.maxHp, 0, 1)), 5);
    c.fillStyle = '#ff9db0';
    c.fillRect(8, 7, Math.round(bw * clamp(p.hp / p.maxHp, 0, 1)), 1);
    drawTextShadow(c, String(Math.ceil(p.hp)), bw + 14, 7, '#f1e6c0');

    // Ricarica dello scatto.
    const ready = p.dashCd <= 0 && p.state !== 'dash';
    c.fillStyle = '#05060c';
    c.fillRect(6, 15, 30, 4);
    c.fillStyle = ready ? '#6fd6ff' : '#2d5a78';
    c.fillRect(7, 16, Math.round(28 * (ready ? 1 : 1 - p.dashCd / Math.max(1, T.dashCooldownTicks))), 2);

    // Voci attive.
    drawTextShadow(c, t('hud.voices'), 8, 23, '#8c95bd');
    for (let i = 0; i < w.voices.length; i++) {
      c.fillStyle = w.voices[i].active ? VOICE_COLORS[i % VOICE_COLORS.length] : '#2a2f4d';
      c.fillRect(30 + i * 6, 23, 4, 5);
    }

    // Metronomo: quattro tempi, quello corrente acceso.
    const beat = Math.floor(w.tick / T.beatTicks) % 4;
    const phase = (w.tick % T.beatTicks) / T.beatTicks;
    for (let i = 0; i < 4; i++) {
      const on = i === beat;
      const size = on ? 5 + Math.round(fx.beatPulse * 2) : 5;
      c.fillStyle = on ? '#ffcf5c' : '#2a2f4d';
      c.fillRect(Math.round(VIEW_W / 2 - 18 + i * 10 - (size - 5) / 2), Math.round(6 - (size - 5) / 2), size, size);
    }
    c.fillStyle = '#4a5488';
    c.fillRect(VIEW_W / 2 - 18, 14, 35, 1);
    c.fillStyle = '#ffcf5c';
    c.fillRect(Math.round(VIEW_W / 2 - 18 + phase * 34), 13, 2, 3);

    // Statistiche.
    drawTextShadow(c, `${t('hud.wave')} ${w.wave}`, VIEW_W - 8, 6, '#f1e6c0', 1, 2);
    drawTextShadow(c, `${t('hud.kills')} ${w.kills}`, VIEW_W - 8, 14, '#8c95bd', 1, 2);
    drawTextShadow(c, `${t('hud.chords')} ${w.chords}`, VIEW_W - 8, 22, '#ffcf5c', 1, 2);
    drawText(c, `${t('hud.seed')} ${w.seed}`, 8, VIEW_H - 9, '#4a5488');
    drawText(c, `${Math.round(info.fps)} FPS`, VIEW_W - 8, VIEW_H - 9, '#4a5488', 1, 2);
    if (w.stress) drawTextShadow(c, `${t('hud.stress')} ${w.enemies.length}/${w.projectiles.length}`, VIEW_W / 2, 22, '#ff5a7a', 1, 1);

    if (fx.bannerLife > 0) {
      const k = fx.bannerLife / fx.bannerMax;
      c.globalAlpha = Math.min(1, k * 3, (1 - k) * 8 + 0.1);
      drawTextShadow(c, fx.banner, VIEW_W / 2, 52, '#f1e6c0', 3, 1);
      c.globalAlpha = 1;
    }
  }
}
