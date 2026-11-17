import type { World } from '../sim/world';
import type { ActionStart, Actor, InputFrame, Player } from '../sim/types';
import { WEAPONS, type MetronomoDef } from '../../data/weapons';
import { T } from '../tuning';
import { hitEnemy } from '../sim/combat';
import { maybeBurst, sign, takeEmpower, type WeaponImpl } from './common';

let def: MetronomoDef = WEAPONS.metronomo;
/** Parametri dell'arma della run (Arrangiamento compreso): si aggiornano a ogni chiamata. */
const use = (w: World): void => {
  def = w.weapon as MetronomoDef;
};

/** Colpisce tutti i nemici lungo il raggio. Ritorna quanti ne ha colpiti. */
function rayHits(w: World, a: Actor, range: number, amount: number, opts: { knock: number; hitstop: number; heavy: boolean; noChord: boolean }): number {
  let hits = 0;
  const dx = a.ws.dx;
  const dy = a.ws.dy;
  for (const e of w.enemies) {
    if (e.dead || e.under) continue;
    const ex = e.x - a.x;
    const ey = e.y - (a.y - 3);
    const along = ex * dx + ey * dy;
    if (along < 0 || along > range + e.def.radius) continue;
    const perp = Math.abs(ex * dy - ey * dx);
    if (perp > e.def.radius + 4) continue;
    hits++;
    hitEnemy(w, e, { amount, src: a.src, dx, dy, knock: opts.knock, hitstop: opts.hitstop, heavy: opts.heavy, combo: 1, kind: 'weapon', depth: 0, noChord: opts.noChord });
  }
  return hits;
}

/** Metronomo: raggio tenuto che a ogni battito emette un impulso, più forte per ogni battito consecutivo. */
export const metronomo: WeaponImpl = {
  control(w: World, p: Player, inp: InputFrame): ActionStart | null {
    use(w);
    const ws = p.ws;
    p.bufAttack = 0;
    if (p.bufSpecial > 0 && ws.cd <= 0) {
      p.bufSpecial = 0;
      return { kind: 'battuta', dx: p.aimX, dy: p.aimY, value: 0 };
    }
    if (inp.attackHeld && !ws.beam) return { kind: 'beamOn', dx: p.aimX, dy: p.aimY, value: 0 };
    if (!inp.attackHeld && ws.beam) return { kind: 'beamOff', dx: p.aimX, dy: p.aimY, value: 0 };
    return null;
  },

  start(w: World, a: Actor, s: ActionStart): void {
    use(w);
    const ws = a.ws;
    if (s.kind === 'beamOn') {
      takeEmpower(w, a);
      ws.beam = true;
      ws.beamTick = 0;
      ws.dx = s.dx;
      ws.dy = s.dy;
      ws.phase = 2;
      w.emit({ type: 'beam', x: a.x, y: a.y, voice: a.src, on: true });
    } else if (s.kind === 'beamOff') {
      ws.beam = false;
      ws.phase = 0;
      if (!w.flags.has('streakKeep')) ws.streak = 0;
      w.emit({ type: 'beam', x: a.x, y: a.y, voice: a.src, on: false });
    } else if (s.kind === 'battuta') {
      const r = def.battutaRadius * w.stats.weaponRange;
      w.emit({ type: 'battuta', x: a.x, y: a.y, r, voice: a.src });
      for (const e of w.enemies) {
        if (e.dead || e.under) continue;
        const dx = e.x - a.x;
        const dy = e.y - a.y;
        const d = Math.hypot(dx, dy);
        if (d > r + e.def.radius) continue;
        hitEnemy(w, e, { amount: def.battutaDamage, src: a.src, dx: d > 0.5 ? dx / d : 0, dy: d > 0.5 ? dy / d : 0, knock: 260, hitstop: 3, heavy: true, combo: 2, kind: 'weapon', depth: 0 });
        if (!e.def.poise && !e.boss) {
          e.state = 'recover';
          e.t = 0;
        }
      }
      if (a.src < 0) ws.cd = def.battutaCooldown;
    }
  },

  tick(w: World, a: Actor): void {
    use(w);
    const ws = a.ws;
    if (ws.cd > 0) ws.cd--;
    if (!ws.beam) return;
    if (a.aimX !== 0 || a.aimY !== 0) {
      ws.dx = a.aimX;
      ws.dy = a.aimY;
    }
    if (Math.abs(ws.dx) > 0.15) a.face = sign(ws.dx);
    const range = def.range * w.stats.beamRange * w.stats.weaponRange;
    ws.beamTick++;
    if (ws.beamTick % def.tickEvery === 0) rayHits(w, a, range, def.tickDamage, { knock: 15, hitstop: 0, heavy: false, noChord: true });
    // Sul battito: impulso. Ogni battito consecutivo lo rende più forte.
    if (w.tick % T.beatTicks === 0) {
      ws.streak = Math.min(def.maxStreak, ws.streak + 1);
      const dmg = def.pulseDamage * (1 + def.pulseGrowth * (ws.streak - 1)) * w.stats.pulseDamage * ws.mult;
      ws.mult = 1;
      const hits = rayHits(w, a, range, dmg, { knock: 160, hitstop: 2, heavy: ws.streak >= def.maxStreak, noChord: false });
      if (hits > 0) maybeBurst(w, a, a.x + ws.dx * 30, a.y + ws.dy * 30);
      w.emit({ type: 'pulse', x: a.x, y: a.y - 3, dx: ws.dx, dy: ws.dy, len: range, voice: a.src, streak: ws.streak });
    }
  },

  moveMult(w: World, a: Actor): number {
    use(w);
    return a.ws.beam ? def.moveMult : 1;
  },

  cancel(w: World, a: Actor): void {
    use(w);
    if (a.ws.beam) w.emit({ type: 'beam', x: a.x, y: a.y, voice: a.src, on: false });
    a.ws.beam = false;
    a.ws.phase = 0;
    if (!w.flags.has('streakKeep')) a.ws.streak = 0;
  },
};
