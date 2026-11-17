import type { World } from '../sim/world';
import type { ActionStart, Actor, InputFrame, Player } from '../sim/types';
import { WEAPONS, type DiapasonDef } from '../../data/weapons';
import { T } from '../tuning';
import { swingHits } from '../sim/combat';
import { maybeBurst, sign, takeEmpower, type WeaponImpl } from './common';

let def: DiapasonDef = WEAPONS.diapason;
/** Parametri dell'arma della run (Arrangiamento compreso): si aggiornano a ogni chiamata. */
const use = (w: World): void => {
  def = w.weapon as DiapasonDef;
};

function chainReady(a: Actor): boolean {
  const ws = a.ws;
  if (ws.act !== 'swing') return ws.act === null;
  const s = def.combo[ws.idx];
  return ws.phase === 3 && ws.t >= s.windup + s.active + Math.ceil(s.recovery * 0.6);
}

/** Diapason: combo a tre colpi in mischia; lo speciale è una parata, più ampia se premuta a tempo. */
export const diapason: WeaponImpl = {
  control(w: World, p: Player, inp: InputFrame): ActionStart | null {
    use(w);
    const ws = p.ws;
    if (p.bufSpecial > 0 && ws.cd <= 0 && !(ws.act === 'swing' && ws.phase <= 2)) {
      p.bufSpecial = 0;
      return { kind: 'parry', dx: p.aimX, dy: p.aimY, value: 0 };
    }
    if ((p.bufAttack > 0 || inp.attackHeld) && chainReady(p)) {
      p.bufAttack = 0;
      return { kind: 'swing', dx: p.aimX, dy: p.aimY, value: ws.combo };
    }
    return null;
  },

  start(w: World, a: Actor, s: ActionStart): void {
    use(w);
    const ws = a.ws;
    if (s.kind === 'parry') {
      if (a.src >= 0) return;
      const ph = w.tick % T.beatTicks;
      const onBeat = Math.min(ph, T.beatTicks - ph) <= 4;
      ws.parry = def.parryWindow + w.stats.parryWindow + (onBeat ? def.parryBeatBonus : 0);
      ws.cd = def.parryCooldown;
      w.emit({ type: 'parryStart', x: a.x, y: a.y, voice: a.src });
      return;
    }
    if (s.kind !== 'swing') return;
    const idx = s.value % def.combo.length;
    const sw = def.combo[idx];
    ws.act = 'swing';
    ws.t = 0;
    ws.idx = idx;
    ws.dx = s.dx;
    ws.dy = s.dy;
    ws.phase = 1;
    ws.hitSet.clear();
    ws.combo = (idx + 1) % def.combo.length;
    ws.comboTimer = 0;
    takeEmpower(w, a);
    if (a.src < 0) {
      w.player.vx += s.dx * sw.lunge;
      w.player.vy += s.dy * sw.lunge;
    }
    if (Math.abs(s.dx) > 0.15) a.face = sign(s.dx);
    w.emit({ type: 'swing', x: a.x, y: a.y, dx: s.dx, dy: s.dy, combo: idx, voice: a.src, range: sw.range * w.stats.weaponRange, arc: sw.arc, heavy: idx === (def.combo.length - 1) });
  },

  tick(w: World, a: Actor): void {
    use(w);
    const ws = a.ws;
    if (ws.parry > 0) ws.parry--;
    if (ws.cd > 0) ws.cd--;
    if (ws.act !== 'swing') {
      if (ws.comboTimer > 0 && --ws.comboTimer === 0) ws.combo = 0;
      return;
    }
    const sw = def.combo[ws.idx];
    const t = ws.t;
    if (t < sw.windup) {
      ws.phase = 1;
    } else if (t < sw.windup + sw.active) {
      ws.phase = 2;
      const range = sw.range * w.stats.weaponRange;
      const hits = swingHits(w, a.x, a.y, ws.dx, ws.dy, { ...sw, range }, ws.hitSet, a.src, ws.idx, ws.idx === (def.combo.length - 1), ws.mult);
      if (hits > 0) maybeBurst(w, a, a.x + ws.dx * 18, a.y + ws.dy * 18);
    } else {
      ws.phase = 3;
      if (t >= sw.windup + sw.active + sw.recovery) {
        ws.act = null;
        ws.phase = 0;
        ws.comboTimer = T.comboResetTicks;
        return;
      }
    }
    ws.t++;
  },

  moveMult(w: World, a: Actor): number {
    use(w);
    return a.ws.act === 'swing' ? T.attackMoveMult : 1;
  },

  cancel(w: World, a: Actor): void {
    use(w);
    a.ws.act = null;
    a.ws.phase = 0;
    a.ws.comboTimer = T.comboResetTicks;
  },
};
