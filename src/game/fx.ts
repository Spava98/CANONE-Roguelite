import { BOSSES } from '../data/bosses';
import { Rng } from '../engine/rng';
import type { AudioEngine } from '../engine/audio';
import { SFX } from '../data/sfx';
import { STATUSES } from '../data/statuses';
import { PARTITURA_BY_ID } from '../data/partiture';
import { t } from '../data/i18n';
import { T } from './tuning';
import type { World } from './sim/world';
import type { Music } from './music';
import { Passage } from './passage';

export const VOICE_COLORS = ['#6fd6ff', '#ff9de0', '#9dff9a', '#ffd27a', '#c4a6ff'];
const PLAYER_SPARK = '#fff3c4';
const MAX_PARTICLES = 2500;
const MAX_NUMBERS = 48;
const MAX_RINGS = 60;

export interface Particle { x: number; y: number; vx: number; vy: number; life: number; max: number; size: number; color: string; add: boolean; drag: number }
export interface DamageNumber { x: number; y: number; life: number; max: number; text: string; color: string; scale: number }
export interface Ring { x: number; y: number; r0: number; r1: number; life: number; max: number; color: string }
export interface SwingArc { x: number; y: number; ang: number; range: number; arc: number; life: number; max: number; color: string }
export interface Beam { x1: number; y1: number; x2: number; y2: number; life: number; max: number; color: string }
export interface Ghost { x: number; y: number; face: number; life: number; max: number; color: string }
export interface Bolt { pts: number[]; life: number; max: number }
export interface Pulse { x: number; y: number; dx: number; dy: number; len: number; life: number; max: number; color: string; width: number }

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
  bolts: Bolt[] = [];
  pulses: Pulse[] = [];
  private bellSounds = 0;
  trauma = 0;
  slowmo = 0;
  beatPulse = 0;
  flashA = 0;
  flashColor = '#ffffff';
  /** Dissolvenza in apertura di stanza (1 = nero). */
  fade = 0;
  banner = '';
  bannerColor = '#f1e6c0';
  bannerLife = 0;
  bannerMax = 1;
  hpLag = T.playerMaxHp;
  /** Discesa da un piano all'altro (tiene ferma la simulazione mentre scorre). */
  passage = new Passage();
  private rng = new Rng(0xc0ffee);

  rand(): number {
    return this.rng.next();
  }

  private addTrauma(v: number): void {
    this.trauma = Math.min(1, this.trauma + v * T.shakeScale);
  }

  private flash(color: string, a: number): void {
    this.flashColor = color;
    this.flashA = Math.max(this.flashA, a * T.flashScale);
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

  private setBanner(text: string, life: number, color = '#f1e6c0'): void {
    this.banner = text;
    this.bannerColor = color;
    this.bannerLife = life;
    this.bannerMax = life;
  }

  private popup(x: number, y: number, text: string, color: string, life = 0.8): void {
    this.numbers.push({ x, y, life, max: life, text, color, scale: 1 });
  }

  /** Svuota gli effetti residui (cambio di stanza). */
  private clearAll(): void {
    for (const p of this.parts) this.pool.push(p);
    this.parts.length = 0;
    this.numbers.length = 0;
    this.rings.length = 0;
    this.arcs.length = 0;
    this.beams.length = 0;
    this.ghosts.length = 0;
    this.bolts.length = 0;
    this.pulses.length = 0;
  }

  /** Da chiamare dopo ogni tick di simulazione. */
  consume(w: World, audio: AudioEngine, music: Music): void {
    let activeVoices = 0;
    for (const v of w.voices) if (v.active) activeVoices++;

    for (const ev of w.events) {
      switch (ev.type) {
        case 'beat':
          music.setContext(w.biome.id, w.boss && !w.boss.dead ? w.boss.boss?.phase ?? 1 : 0);
          music.onBeat(ev.n, ev.half, activeVoices, w.boss ? 2 : w.cleared ? 0 : 1);
          if (!ev.half) this.beatPulse = 1;
          break;
        case 'swing': {
          const mine = ev.voice < 0;
          this.arcs.push({ x: ev.x, y: ev.y, ang: Math.atan2(ev.dy, ev.dx), range: ev.range, arc: ev.arc, life: 0.14, max: 0.14, color: mine ? '#fff6d8' : VOICE_COLORS[ev.voice % VOICE_COLORS.length] });
          audio.play(ev.heavy ? SFX.swingHeavy : SFX.swing, mine ? 1 : 1.3, mine ? 1 : 0.45);
          break;
        }
        case 'parryStart':
          this.rings.push({ x: ev.x, y: ev.y - 3, r0: 14, r1: 8, life: 0.15, max: 0.15, color: '#ffffff' });
          audio.play(SFX.parryStart);
          break;
        case 'parry':
          this.flash('#ffffff', 0.35);
          this.addTrauma(0.4);
          this.rings.push({ x: ev.x, y: ev.y - 3, r0: 6, r1: 40, life: 0.3, max: 0.3, color: '#ffffff' });
          this.burst(ev.x, ev.y - 3, 24, 60, 240, 0.4, '#ffffff', true);
          this.popup(ev.x, ev.y - 22, t('banner.parry'), '#ffffff', 0.8);
          audio.play(SFX.parry);
          break;
        case 'fire': {
          const mine = ev.voice < 0;
          const col = mine ? '#d8ffd0' : VOICE_COLORS[ev.voice % VOICE_COLORS.length];
          this.burst(ev.x + ev.dx * 8, ev.y - 3 + ev.dy * 8, 4 + Math.round(ev.charge * 8), 30, 120, 0.25, col, true, ev.dx, ev.dy, 0.4);
          audio.play(SFX.bow, mine ? 1 + ev.charge * 0.3 : 1.4, mine ? 1 : 0.45);
          if (mine && ev.charge >= 0.95) this.addTrauma(0.12);
          break;
        }
        case 'detonate':
          if (ev.count > 0) {
            this.addTrauma(0.2 + ev.count * 0.05);
            audio.play(SFX.boom, 1.2);
          }
          break;
        case 'bellPlace':
          this.rings.push({ x: ev.x, y: ev.y, r0: 2, r1: 12, life: 0.2, max: 0.2, color: '#ffd27a' });
          audio.play(SFX.bellPlace);
          break;
        case 'bellRing': {
          const mine = ev.voice < 0;
          const col = mine ? '#ffd27a' : VOICE_COLORS[ev.voice % VOICE_COLORS.length];
          this.rings.push({ x: ev.x, y: ev.y, r0: 3, r1: ev.r, life: 0.22, max: 0.22, color: col });
          if (this.bellSounds < 3) {
            this.bellSounds++;
            audio.play(SFX.bell, mine ? 1 : 1.5 + ev.voice * 0.25, mine ? 0.9 : 0.4);
          }
          this.addTrauma(mine ? 0.06 : 0.02);
          break;
        }
        case 'beam':
          if (ev.on) audio.play(SFX.beamOn, ev.voice < 0 ? 1 : 1.3, ev.voice < 0 ? 1 : 0.4);
          break;
        case 'pulse': {
          const mine = ev.voice < 0;
          const col = mine ? (ev.streak >= 4 ? '#ffffff' : '#6fd6ff') : VOICE_COLORS[ev.voice % VOICE_COLORS.length];
          this.pulses.push({ x: ev.x, y: ev.y, dx: ev.dx, dy: ev.dy, len: ev.len, life: 0.18, max: 0.18, color: col, width: 1 + ev.streak });
          audio.play(SFX.pulse, 0.8 + ev.streak * 0.15, mine ? 1 : 0.45);
          if (mine) this.addTrauma(0.05 * ev.streak);
          break;
        }
        case 'battuta':
          this.rings.push({ x: ev.x, y: ev.y, r0: 4, r1: ev.r, life: 0.25, max: 0.25, color: ev.voice < 0 ? '#6fd6ff' : VOICE_COLORS[ev.voice % VOICE_COLORS.length] });
          this.burst(ev.x, ev.y, 16, 60, 200, 0.3, '#bff4ff', true);
          this.addTrauma(ev.voice < 0 ? 0.35 : 0.1);
          audio.play(SFX.slam, ev.voice < 0 ? 1.3 : 1.6, ev.voice < 0 ? 0.8 : 0.35);
          break;
        case 'hit': {
          if (ev.kind === 'status') {
            this.numbers.push({ x: ev.x + (this.rand() * 8 - 4), y: ev.y - 8, life: 0.45, max: 0.45, text: String(ev.damage), color: '#ffab6b', scale: 1 });
            this.burst(ev.x, ev.y - 3, 2, 10, 40, 0.3, '#ff8a3d', true, 0, -1, 0.6);
            if (ev.kill) audio.play(SFX.kill, 1.3);
            break;
          }
          const mine = ev.voice < 0;
          const direct = ev.kind === 'weapon' || ev.kind === 'dash';
          const color = mine ? PLAYER_SPARK : VOICE_COLORS[ev.voice % VOICE_COLORS.length];
          this.burst(ev.x, ev.y, ev.heavy ? 12 : direct ? 7 : 4, 50, ev.heavy ? 240 : 170, 0.28, color, true, ev.dx, ev.dy, 0.7);
          const numColor = ev.crit ? '#ff6b6b' : ev.kind === 'chord' ? '#ffcf5c' : !mine ? color : ev.heavy ? '#ffcf5c' : direct ? '#ffffff' : '#c8d0ff';
          this.numbers.push({
            x: ev.x + (this.rand() * 8 - 4), y: ev.y - 10, life: 0.6, max: 0.6, text: String(ev.damage),
            color: numColor, scale: (ev.heavy && mine) || ev.crit ? 2 : 1,
          });
          if (ev.crit) this.popup(ev.x, ev.y - 22, t('banner.crit'), '#ff6b6b', 0.6);
          if (ev.onBeat) this.popup(ev.x, ev.y - 22, t('banner.onbeat'), '#9dff9a', 0.6);
          this.addTrauma((ev.heavy ? 0.34 : direct ? 0.15 : 0.06) * (mine ? 1 : 0.4));
          if (direct || ev.kind === 'reflect') {
            audio.play(ev.shield ? SFX.shieldHit : ev.heavy ? SFX.hitHeavy : SFX.hit, mine ? 1 : 1.3, mine ? 1 : 0.55);
            music.hitNote(ev.combo, !mine);
          }
          break;
        }
        case 'chord':
          this.rings.push({ x: ev.x, y: ev.y, r0: 4, r1: ev.r + 10, life: 0.32, max: 0.32, color: '#ffcf5c' });
          this.rings.push({ x: ev.x, y: ev.y, r0: 2, r1: ev.r * 0.6, life: 0.22, max: 0.22, color: '#ffffff' });
          this.burst(ev.x, ev.y, 28, 60, 260, 0.45, '#ffcf5c', true);
          this.addTrauma(0.5);
          this.flash('#ffe9a8', 0.16);
          this.popup(ev.x, ev.y - 20, t('banner.chord'), '#ffcf5c', 0.9);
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
          this.numbers.push({ x: ev.x, y: ev.y - 14, life: 0.8, max: 0.8, text: `-${ev.damage}`, color: '#ff5a7a', scale: 1 });
          audio.play(SFX.hurt);
          break;
        case 'death':
          this.slowmo = 1.3;
          this.addTrauma(1);
          this.burst(ev.x, ev.y, 50, 40, 300, 0.9, '#f1e6c0', true);
          audio.play(SFX.death);
          break;
        case 'enemyDie':
          if (ev.boss) {
            this.slowmo = 1.6;
            this.addTrauma(1);
            this.flash('#ffffff', 0.6);
            this.burst(ev.x, ev.y, 120, 40, 360, 1.2, ev.color, true);
            this.burst(ev.x, ev.y, 60, 20, 200, 1.4, '#ffcf5c', true);
            for (let i = 0; i < 4; i++) this.rings.push({ x: ev.x, y: ev.y, r0: 10 + i * 10, r1: 80 + i * 40, life: 0.5 + i * 0.15, max: 0.5 + i * 0.15, color: i % 2 ? '#ffcf5c' : '#7fb0ff' });
            audio.play(SFX.bossPhase, 1.5);
            break;
          }
          this.burst(ev.x, ev.y, Math.round(10 + ev.r * 1.6), 40, 200 + ev.r * 8, 0.4, ev.color, true);
          this.burst(ev.x, ev.y, 5, 20, 80, 0.5, '#ffffff', false);
          this.rings.push({ x: ev.x, y: ev.y, r0: ev.r, r1: ev.r * 3 + 6, life: 0.2, max: 0.2, color: ev.color });
          this.addTrauma(0.1 + ev.r * 0.02);
          audio.play(SFX.kill, 1.45 - ev.r * 0.07);
          break;
        case 'windup':
          audio.play(ev.ai === 'slammer' || ev.ai === 'boss' ? SFX.windupHeavy : SFX.windup);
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
          this.burst(ev.x, ev.y, ev.deflect ? 6 : 3, 30, 120, 0.2, ev.reflect ? '#ffcf5c' : ev.deflect ? '#ffffff' : '#ff5a7a', true);
          if (ev.reflect && ev.deflect) audio.play(SFX.reflect);
          else if (ev.deflect) audio.play(SFX.deflect);
          break;
        case 'status':
          this.burst(ev.x, ev.y - 4, 3, 20, 60, 0.25, STATUSES[ev.status].color, true, 0, -1, 1);
          if (ev.status === 'burn') audio.play(SFX.burn);
          break;
        case 'partitura': {
          this.flash(PARTITURA_BY_ID[ev.id]?.color ?? '#ffffff', 0.35);
          this.setBanner(t(`hud.partitura.${ev.id}`), 1.2, PARTITURA_BY_ID[ev.id]?.color ?? '#ffffff');
          for (let i = 0; i < 3; i++) this.rings.push({ x: ev.x, y: ev.y, r0: 6, r1: 40 + i * 20, life: 0.3 + i * 0.1, max: 0.3 + i * 0.1, color: PARTITURA_BY_ID[ev.id]?.color ?? '#ffffff' });
          this.addTrauma(0.3);
          audio.play(SFX.choose, 0.8);
          audio.play(SFX.bossPhase, 2);
          break;
        }
        case 'eventOpen':
          audio.play(SFX.relic, 0.7);
          break;
        case 'eventDone':
          audio.play(SFX.choose);
          break;
        case 'secretOpen':
          this.rings.push({ x: ev.x, y: ev.y, r0: 4, r1: 40, life: 0.4, max: 0.4, color: '#ffcf5c' });
          this.burst(ev.x, ev.y, 30, 30, 160, 0.6, '#d8c38a', false);
          this.setBanner(t('banner.secret'), 1.4, '#ffcf5c');
          this.addTrauma(0.5);
          audio.play(SFX.doors, 1.3);
          break;
        case 'fusion':
          this.flash('#ffffff', 0.3);
          this.setBanner(t('toast.fusion').toUpperCase(), 1.4, '#ffffff');
          audio.play(SFX.relic, 1.3);
          audio.play(SFX.choose);
          break;
        case 'reaction':
          this.popup(ev.x, ev.y - 26, t(`banner.reaction.${ev.id}`), ev.color, 0.9);
          this.rings.push({ x: ev.x, y: ev.y, r0: 4, r1: 30, life: 0.3, max: 0.3, color: ev.color });
          this.burst(ev.x, ev.y, 18, 40, 180, 0.4, ev.color, true);
          this.addTrauma(0.2);
          audio.play(SFX.charge, 0.8);
          break;
        case 'lightning':
          this.bolts.push({ pts: ev.pts.slice(), life: 0.2, max: 0.2 });
          for (let i = 2; i < ev.pts.length; i += 2) this.burst(ev.pts[i], ev.pts[i + 1], 6, 30, 140, 0.25, '#fff27a', true);
          this.addTrauma(0.14);
          this.flash('#fff6c0', 0.06);
          audio.play(SFX.zap);
          break;
        case 'explode':
          this.rings.push({ x: ev.x, y: ev.y, r0: 3, r1: ev.r, life: 0.24, max: 0.24, color: '#ffcf5c' });
          this.burst(ev.x, ev.y, 18, 40, 200, 0.4, '#ffb347', true);
          this.addTrauma(0.25);
          audio.play(SFX.boom);
          break;
        case 'pickup':
          if (ev.kind === 'note') {
            audio.play(SFX.note, 1 + this.rand() * 0.25);
          } else if (ev.kind === 'relic') {
            this.burst(ev.x, ev.y, 30, 40, 180, 0.6, '#ffcf5c', true);
            this.rings.push({ x: ev.x, y: ev.y, r0: 4, r1: 40, life: 0.4, max: 0.4, color: '#ffcf5c' });
            audio.play(SFX.relic);
          } else if (ev.kind === 'pile') {
            this.burst(ev.x, ev.y, 20, 30, 140, 0.5, '#ffd27a', true);
            this.popup(ev.x, ev.y - 12, `+${ev.value}`, '#ffd27a');
            audio.play(SFX.coins);
          } else if (ev.kind === 'score') {
            this.burst(ev.x, ev.y, 24, 40, 160, 0.5, '#9be7ff', true);
            audio.play(SFX.relic, 1.2);
          } else if (ev.kind === 'boon') {
            this.burst(ev.x, ev.y, 24, 40, 160, 0.5, '#ffffff', true);
          }
          break;
        case 'heal':
          this.burst(ev.x, ev.y, 16, 20, 90, 0.6, '#9dff9a', true, 0, -1, 1.2);
          this.popup(ev.x, ev.y - 16, `+${ev.amount}`, '#9dff9a');
          audio.play(SFX.heal);
          break;
        case 'roomEnter':
          this.clearAll();
          this.fade = 1;
          if (ev.kind === 'shop') this.setBanner(t('banner.shop'), 1.4, '#ffd27a');
          else if (ev.kind === 'fountain') this.setBanner(t('banner.fountain'), 1.4, '#6fd6ff');
          else if ((ev.kind === 'boss' || ev.kind === 'miniboss') && w.boss?.boss) this.setBanner(t(BOSSES[w.boss.boss.id].hudKey), 2.2, ev.kind === 'boss' ? '#7fb0ff' : '#c89aff');
          break;
        case 'roomClear':
          this.slowmo = T.slowmoSeconds;
          this.setBanner(t('banner.clear'), 1.2);
          music.fanfare();
          audio.play(SFX.doors);
          break;
        case 'choiceOpen':
          audio.play(SFX.relic, 0.8);
          break;
        case 'choiceMade':
          audio.play(SFX.choose);
          this.flash('#ffffff', 0.12);
          break;
        case 'buy':
          this.burst(ev.x, ev.y, 16, 30, 140, 0.5, '#ffd27a', true);
          audio.play(SFX.buy);
          break;
        case 'denied':
          this.popup(ev.x, ev.y - 22, t('banner.denied'), '#ff6b6b');
          audio.play(SFX.denied);
          break;
        case 'fountain':
          this.burst(ev.x, ev.y, 40, 30, 160, 0.8, '#6fd6ff', true, 0, -1, 0.8);
          audio.play(SFX.water);
          break;
        case 'hazardWarn':
          if (ev.kind === 'pipe') audio.play(SFX.pipeWarn);
          break;
        case 'hazardHit':
          this.rings.push({ x: ev.x, y: ev.y, r0: 2, r1: ev.r + 6, life: 0.25, max: 0.25, color: ev.kind === 'emerge' ? '#7fd6b0' : ev.kind === 'pipe' ? '#c9b37a' : '#ffb347' });
          this.burst(ev.x, ev.y, 14, 40, 190, 0.4, ev.kind === 'emerge' ? '#bff4ff' : '#d8c38a', false, 0, -1, 1.2);
          this.addTrauma(ev.kind === 'pipe' ? 0.22 : 0.3);
          audio.play(ev.kind === 'pipe' ? SFX.pipe : ev.kind === 'emerge' ? SFX.splash : SFX.slam);
          break;
        case 'waveWarn':
          audio.play(SFX.waveWarn);
          break;
        case 'waveGo':
          this.addTrauma(0.2);
          audio.play(SFX.wave);
          break;
        case 'submerge':
        case 'emerge':
          this.burst(ev.x, ev.y, 12, 20, 110, 0.4, '#bff4ff', true, 0, -1, 1);
          audio.play(SFX.splash, ev.type === 'emerge' ? 1 : 0.8);
          break;
        case 'summon':
          this.rings.push({ x: ev.x, y: ev.y, r0: 4, r1: 26, life: 0.3, max: 0.3, color: '#9a6fd0' });
          audio.play(SFX.spawn, 0.8);
          break;
        case 'bossPhase':
          this.slowmo = 1.1;
          this.flash('#6fd6ff', 0.5);
          this.addTrauma(1);
          if (ev.banner) this.setBanner(t(ev.banner), 2.2, '#6fd6ff');
          for (let i = 0; i < 3; i++) this.rings.push({ x: ev.x, y: ev.y, r0: 10, r1: 120 + i * 60, life: 0.6 + i * 0.2, max: 0.6 + i * 0.2, color: '#6fd6ff' });
          audio.play(SFX.bossPhase);
          break;
        case 'organ':
          this.rings.push({ x: ev.x, y: ev.y - 10, r0: 4, r1: 18, life: 0.25, max: 0.25, color: ev.tuned ? '#fff0a0' : '#ffb85c' });
          audio.play(SFX.pulse, ev.tuned ? 0.9 : 0.6);
          break;
        case 'steal':
          this.popup(ev.x, ev.y - 16, t('banner.steal'), '#b090ff', 0.9);
          this.rings.push({ x: ev.x, y: ev.y, r0: 18, r1: 4, life: 0.3, max: 0.3, color: '#b090ff' });
          audio.play(SFX.denied, 0.8);
          break;
        case 'voiceFree':
          this.popup(ev.x, ev.y - 16, t('banner.free'), '#f1e6c0', 0.9);
          this.rings.push({ x: ev.x, y: ev.y, r0: 4, r1: 26, life: 0.35, max: 0.35, color: '#f1e6c0' });
          audio.play(SFX.relic, 0.6);
          break;
        case 'toll':
          this.addTrauma(0.25);
          audio.play(SFX.bell, 0.9);
          break;
        case 'pitOpen':
          this.addTrauma(0.3);
          this.burst(ev.x, ev.y, 14, 20, 90, 0.5, '#4a4440', false);
          audio.play(SFX.slam, 0.7);
          break;
        case 'countdown':
          if (ev.win) this.setBanner(t('banner.countdownWin'), 1.4, '#ffcf5c');
          else this.setBanner(t('banner.countdownLost'), 1.6, '#ff5a7a');
          break;
        case 'tune':
          this.popup(ev.x, ev.y - 30, t('banner.tune'), '#fff0a0', 0.8);
          this.rings.push({ x: ev.x, y: ev.y - 10, r0: 20, r1: 6, life: 0.3, max: 0.3, color: '#fff0a0' });
          audio.play(SFX.parry, 0.7);
          break;
        case 'biome':
          // Il nome del bioma nuovo compare nella discesa, non serve il cartello.
          this.passage.arrive(ev.biome);
          audio.play(SFX.bell, 0.6);
          break;
        case 'victory':
          this.setBanner(t('banner.victory'), 3, '#ffcf5c');
          music.fanfare();
          break;
        case 'charged':
          this.rings.push({ x: ev.x, y: ev.y, r0: 16, r1: 4, life: 0.25, max: 0.25, color: '#ffffff' });
          audio.play(SFX.charge);
          break;
      }
    }

    // Scie dello scatto: una sagoma per tick, per il giocatore e per ogni Voce.
    const p = w.player;
    if (p.state === 'dash') this.ghosts.push({ x: p.x, y: p.y, face: p.face, life: 0.22, max: 0.22, color: w.dashStrike ? '#ffab6b' : '#f1e6c0' });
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
    // Scenario peggiore (build enormi nell'endless): si tengono i numeri e gli anelli più recenti.
    if (this.numbers.length > MAX_NUMBERS) this.numbers.splice(0, this.numbers.length - MAX_NUMBERS);
    decay(this.rings, dt);
    if (this.rings.length > MAX_RINGS) this.rings.splice(0, this.rings.length - MAX_RINGS);
    decay(this.arcs, dt);
    decay(this.beams, dt);
    decay(this.ghosts, dt);
    decay(this.bolts, dt);
    decay(this.pulses, dt);
    this.bellSounds = 0;
    this.trauma = Math.max(0, this.trauma - dt * 1.9);
    this.beatPulse = Math.max(0, this.beatPulse - dt * 4);
    this.flashA = Math.max(0, this.flashA - dt * 1.4);
    this.fade = Math.max(0, this.fade - dt * 3);
    this.passage.update(dt);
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
