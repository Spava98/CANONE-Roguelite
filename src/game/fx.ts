import { Rng } from '../engine/rng';
import type { AudioEngine } from '../engine/audio';
import { SFX } from '../data/sfx';
import { t } from '../data/i18n';
import { T } from './tuning';
import type { World } from './sim/world';
import type { Music } from './music';

export const VOICE_COLORS = ['#6fd6ff', '#ff9de0', '#9dff9a', '#ffd27a', '#c4a6ff'];
const PLAYER_SPARK = '#fff3c4';
const MAX_PARTICLES = 2500;

export interface Particle { x: number; y: number; vx: number; vy: number; life: number; max: number; size: number; color: string; add: boolean; drag: number }
export interface DamageNumber { x: number; y: number; life: number; max: number; text: string; color: string; scale: number }
export interface Ring { x: number; y: number; r0: number; r1: number; life: number; max: number; color: string }
export interface SwingArc { x: number; y: number; ang: number; range: number; arc: number; life: number; max: number; color: string }
export interface Beam { x1: number; y1: number; x2: number; y2: number; life: number; max: number; color: string }
export interface Ghost { x: number; y: number; face: number; life: number; max: number; color: string }

/**
 * Tutto ciò che è solo presentazione: particelle, numeri, shake, flash, rallentatore, suoni.
 * Consuma gli eventi della simulazione e non la influenza mai (usa un RNG suo).
 */
export class Fx {
  parts: Particle[] = [];
  private pool: Particle[] = [];
  numbers: DamageNumber[] = [];
  rings: Ring[] = [];
  arcs: SwingArc[] = [];
  beams: Beam[] = [];
  ghosts: Ghost[] = [];
  trauma = 0;
  slowmo = 0;
  beatPulse = 0;
  flashA = 0;
  flashColor = '#ffffff';
  banner = '';
  bannerLife = 0;
  bannerMax = 1;
  hpLag = T.playerMaxHp;
  private rng = new Rng(0xc0ffee);

  rand(): number {
    return this.rng.next();
  }

  private addTrauma(v: number): void {
    this.trauma = Math.min(1, this.trauma + v);
  }

  private flash(color: string, a: number): void {
    this.flashColor = color;
    this.flashA = Math.max(this.flashA, a);
  }

  private spawn(x: number, y: number, vx: number, vy: number, life: number, size: number, color: string, add: boolean, drag: number): void {
    if (this.parts.length >= MAX_PARTICLES) return;
    const p = this.pool.pop() ?? ({} as Particle);
    p.x = x; p.y = y; p.vx = vx; p.vy = vy; p.life = life; p.max = life; p.size = size; p.color = color; p.add = add; p.drag = drag;
    this.parts.push(p);
  }

  /** Raffica di particelle. Con `spread` < PI escono in un cono attorno a (dx, dy). */
  private burst(x: number, y: number, n: number, s0: number, s1: number, life: number, color: string, add: boolean, dx = 0, dy = 0, spread = Math.PI): void {
    const base = dx === 0 && dy === 0 ? 0 : Math.atan2(dy, dx);
    for (let i = 0; i < n; i++) {
      const a = base + (this.rand() * 2 - 1) * spread;
      const s = s0 + this.rand() * (s1 - s0);
      this.spawn(x, y, Math.cos(a) * s, Math.sin(a) * s, life * (0.5 + this.rand() * 0.7), this.rand() < 0.3 ? 2 : 1, color, add, 4);
    }
  }

  private setBanner(text: string, life: number): void {
    this.banner = text;
    this.bannerLife = life;
    this.bannerMax = life;
  }

  /** Da chiamare dopo ogni tick di simulazione. */
  consume(w: World, audio: AudioEngine, music: Music): void {
    let activeVoices = 0;
    for (const v of w.voices) if (v.active) activeVoices++;

    for (const ev of w.events) {
      switch (ev.type) {
        case 'beat':
          music.onBeat(ev.n, ev.half, activeVoices, w.enemies.length > 0 ? 1 : 0);
          if (!ev.half) this.beatPulse = 1;
          break;
        case 'swing': {
          const s = w.weapon.combo[ev.combo];
          const mine = ev.voice < 0;
          this.arcs.push({ x: ev.x, y: ev.y, ang: Math.atan2(ev.dy, ev.dx), range: s.range, arc: s.arc, life: 0.14, max: 0.14, color: mine ? '#fff6d8' : VOICE_COLORS[ev.voice % VOICE_COLORS.length] });
          audio.play(ev.combo === w.weapon.combo.length - 1 ? SFX.swingHeavy : SFX.swing, mine ? 1 : 1.3, mine ? 1 : 0.45);
          break;
        }
        case 'hit': {
          const mine = ev.voice < 0;
          const color = mine ? PLAYER_SPARK : VOICE_COLORS[ev.voice % VOICE_COLORS.length];
          this.burst(ev.x, ev.y, ev.heavy ? 12 : 7, 50, ev.heavy ? 240 : 170, 0.28, color, true, ev.dx, ev.dy, 0.7);
          this.numbers.push({
            x: ev.x + (this.rand() * 8 - 4), y: ev.y - 10, life: 0.6, max: 0.6, text: String(ev.damage),
            color: mine ? (ev.heavy ? '#ffcf5c' : '#ffffff') : color, scale: ev.heavy && mine ? 2 : 1,
          });
          this.addTrauma((ev.heavy ? 0.34 : 0.15) * (mine ? 1 : 0.4));
          audio.play(ev.shield ? SFX.shieldHit : ev.heavy ? SFX.hitHeavy : SFX.hit, mine ? 1 : 1.3, mine ? 1 : 0.55);
          music.hitNote(ev.combo, !mine);
          break;
        }
        case 'chord':
          this.rings.push({ x: ev.x, y: ev.y, r0: 4, r1: T.chordRadius + 10, life: 0.32, max: 0.32, color: '#ffcf5c' });
          this.rings.push({ x: ev.x, y: ev.y, r0: 2, r1: T.chordRadius * 0.6, life: 0.22, max: 0.22, color: '#ffffff' });
          this.burst(ev.x, ev.y, 28, 60, 260, 0.45, '#ffcf5c', true);
          this.addTrauma(0.5);
          this.flash('#ffe9a8', 0.16);
          this.numbers.push({ x: ev.x, y: ev.y - 20, life: 0.9, max: 0.9, text: t('banner.chord'), color: '#ffcf5c', scale: 1 });
          music.chordStab();
          break;
        case 'dash': {
          const mine = ev.voice < 0;
          this.burst(ev.x, ev.y + 3, 7, 20, 90, 0.3, mine ? '#9fb0e0' : VOICE_COLORS[ev.voice % VOICE_COLORS.length], false, -ev.dx, -ev.dy, 0.6);
          audio.play(SFX.dash, mine ? 1 : 1.4, mine ? 1 : 0.4);
          break;
        }
        case 'hurt':
          this.addTrauma(0.7);
          this.flash('#ff3050', 0.3);
          this.burst(ev.x, ev.y, 16, 60, 220, 0.4, '#ff5a7a', true);
          audio.play(SFX.hurt);
          break;
        case 'death':
          this.slowmo = 1.3;
          this.addTrauma(1);
          this.burst(ev.x, ev.y, 50, 40, 300, 0.9, '#f1e6c0', true);
          audio.play(SFX.death);
          break;
        case 'enemyDie':
          this.burst(ev.x, ev.y, Math.round(10 + ev.r * 1.6), 40, 200 + ev.r * 8, 0.4, ev.color, true);
          this.burst(ev.x, ev.y, 5, 20, 80, 0.5, '#ffffff', false);
          this.rings.push({ x: ev.x, y: ev.y, r0: ev.r, r1: ev.r * 3 + 6, life: 0.2, max: 0.2, color: ev.color });
          this.addTrauma(0.1 + ev.r * 0.02);
          audio.play(SFX.kill, 1.45 - ev.r * 0.07);
          break;
        case 'windup':
          audio.play(ev.ai === 'slammer' ? SFX.windupHeavy : SFX.windup);
          break;
        case 'lunge':
          audio.play(SFX.lunge);
          break;
        case 'shoot':
          audio.play(SFX.shoot);
          break;
        case 'slam':
          this.rings.push({ x: ev.x, y: ev.y, r0: 6, r1: ev.r + 4, life: 0.26, max: 0.26, color: '#ffb347' });
          this.burst(ev.x, ev.y, 20, 40, 200, 0.4, '#d8b27a', false);
          this.addTrauma(0.45);
          audio.play(SFX.slam);
          break;
        case 'shield':
          this.beams.push({ x1: ev.x, y1: ev.y, x2: ev.tx, y2: ev.ty, life: 0.3, max: 0.3, color: '#7ff0de' });
          audio.play(SFX.shield);
          break;
        case 'spawn':
          this.rings.push({ x: ev.x, y: ev.y, r0: 12, r1: 2, life: 0.18, max: 0.18, color: '#c8d0ff' });
          audio.play(SFX.spawn);
          break;
        case 'projHit':
          this.burst(ev.x, ev.y, ev.deflect ? 6 : 3, 30, 120, 0.2, ev.deflect ? '#ffffff' : '#ff5a7a', true);
          if (ev.deflect) audio.play(SFX.deflect);
          break;
        case 'waveStart':
          this.setBanner(t('banner.wave', { n: ev.wave }), 1.5);
          break;
        case 'waveClear':
          this.slowmo = T.slowmoSeconds;
          this.setBanner(t('banner.clear'), 1.2);
          music.fanfare();
          break;
      }
    }

    // Scie dello scatto: una sagoma per tick, per il giocatore e per ogni Voce.
    const p = w.player;
    if (p.state === 'dash') this.ghosts.push({ x: p.x, y: p.y, face: p.face, life: 0.22, max: 0.22, color: '#f1e6c0' });
    for (let i = 0; i < w.voices.length; i++) {
      const v = w.voices[i];
      if (v.active && v.dashing) this.ghosts.push({ x: v.x, y: v.y, face: v.face, life: 0.18, max: 0.18, color: VOICE_COLORS[i % VOICE_COLORS.length] });
    }
  }

  /** Avanza gli effetti in tempo reale (continuano anche durante l'hitstop). */
  update(dt: number, w: World): void {
    for (let i = this.parts.length - 1; i >= 0; i--) {
      const p = this.parts[i];
      p.life -= dt;
      if (p.life <= 0) {
        this.pool.push(p);
        this.parts[i] = this.parts[this.parts.length - 1];
        this.parts.pop();
        continue;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      const k = Math.max(0, 1 - p.drag * dt);
      p.vx *= k;
      p.vy *= k;
    }
    for (const n of this.numbers) {
      n.life -= dt;
      n.y -= 26 * dt * (n.life / n.max);
    }
    decay(this.numbers, 0);
    decay(this.rings, dt);
    decay(this.arcs, dt);
    decay(this.beams, dt);
    decay(this.ghosts, dt);
    this.trauma = Math.max(0, this.trauma - dt * 1.9);
    this.beatPulse = Math.max(0, this.beatPulse - dt * 4);
    this.flashA = Math.max(0, this.flashA - dt * 1.4);
    if (this.bannerLife > 0) this.bannerLife -= dt;
    if (this.slowmo > 0) this.slowmo -= dt;
    const hp = w.player.hp;
    this.hpLag = this.hpLag > hp ? Math.max(hp, this.hpLag - 45 * dt) : hp;
  }
}

function decay(list: { life: number }[], dt: number): void {
  let n = 0;
  for (const o of list) {
    o.life -= dt;
    if (o.life > 0) list[n++] = o;
  }
  list.length = n;
}
