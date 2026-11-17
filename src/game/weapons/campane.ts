import type { World } from '../sim/world';
import type { ActionStart, Actor, InputFrame, Player } from '../sim/types';
import { ARENA } from '../sim/types';
import { WEAPONS, type CampaneDef } from '../../data/weapons';
import { clamp } from '../../engine/math';
import { collideArena, hitEnemy } from '../sim/combat';
import { maybeBurst, takeEmpower, type WeaponImpl } from './common';

let def: CampaneDef = WEAPONS.campane;
/** Parametri dell'arma della run (Arrangiamento compreso): si aggiornano a ogni chiamata. */
const use = (w: World): void => {
  def = w.weapon as CampaneDef;
};

/** Fa suonare tutte le campane e un piccolo anello attorno all'attore. */
function ring(w: World, a: Actor): void {
  const st = w.stats;
  const radius = def.bellRadius * st.bellRadius * st.weaponRange;
  const dmg = def.bellDamage * st.bellDamage * a.ws.mult;
  let hitAny = false;
  const strikeAt = (x: number, y: number, r: number, amount: number) => {
    for (const e of w.enemies) {
      if (e.dead || e.under) continue;
      const dx = e.x - x;
      const dy = e.y - y;
      const d = Math.hypot(dx, dy);
      if (d > r + e.def.radius) continue;
      hitAny = true;
      hitEnemy(w, e, { amount, src: a.src, dx: d > 0.5 ? dx / d : 0, dy: d > 0.5 ? dy / d : 0, knock: 120, hitstop: 2, heavy: false, combo: 1, kind: 'weapon', depth: 0 });
    }
  };
  for (const b of w.bells) {
    b.ring = 14;
    w.emit({ type: 'bellRing', x: b.x, y: b.y, r: radius, voice: a.src });
    strikeAt(b.x, b.y, radius, dmg);
  }
  const selfR = def.selfRadius * st.weaponRange;
  w.emit({ type: 'bellRing', x: a.x, y: a.y, r: selfR, voice: a.src });
  strikeAt(a.x, a.y, selfR, def.selfDamage * a.ws.mult);
  if (hitAny) maybeBurst(w, a, a.x, a.y);
}

/** Campane: lo speciale posa una campana dove miri; l'attacco le percuote tutte. Le Voci le ri-percuotono. */
export const campane: WeaponImpl = {
  control(w: World, p: Player, inp: InputFrame): ActionStart | null {
    use(w);
    const ws = p.ws;
    if (p.bufSpecial > 0 && ws.cd <= 0) {
      p.bufSpecial = 0;
      return { kind: 'place', dx: p.aimX, dy: p.aimY, value: clamp(inp.aimDist, def.placeMin, def.placeMax) };
    }
    if (ws.act === null && (p.bufAttack > 0 || inp.attackHeld)) {
      p.bufAttack = 0;
      return { kind: 'strike', dx: p.aimX, dy: p.aimY, value: 0 };
    }
    return null;
  },

  start(w: World, a: Actor, s: ActionStart): void {
    use(w);
    const ws = a.ws;
    if (s.kind === 'place') {
      // Solo il giocatore posa campane: le Voci si limitano a farle suonare.
      if (a.src >= 0) return;
      const bell = { x: a.x + s.dx * s.value, y: a.y + s.dy * s.value, ring: 0 };
      bell.x = clamp(bell.x, ARENA.x0 + 8, ARENA.x1 - 8);
      bell.y = clamp(bell.y, ARENA.y0 + 8, ARENA.y1 - 8);
      collideArena(w, bell, 5);
      w.bells.push(bell);
      const max = Math.max(1, def.maxBells + w.stats.bellMax);
      while (w.bells.length > max) w.bells.shift();
      ws.cd = def.placeCooldown;
      w.emit({ type: 'bellPlace', x: bell.x, y: bell.y });
      return;
    }
    if (s.kind === 'strike') {
      takeEmpower(w, a);
      ws.act = 'strike';
      ws.t = 0;
      ws.phase = 1;
      ws.dx = s.dx;
      ws.dy = s.dy;
    }
  },

  tick(w: World, a: Actor): void {
    use(w);
    const ws = a.ws;
    if (ws.cd > 0) ws.cd--;
    if (ws.act !== 'strike') return;
    if (ws.t === def.strikeWindup) ring(w, a);
    ws.phase = ws.t < def.strikeWindup ? 1 : ws.t < def.strikeWindup + 3 ? 2 : 3;
    ws.t++;
    if (ws.t >= def.strikeTotal) {
      ws.act = null;
      ws.phase = 0;
    }
  },

  moveMult(w: World, a: Actor): number {
    use(w);
    return a.ws.act === 'strike' ? def.moveMult : 1;
  },

  cancel(w: World, a: Actor): void {
    use(w);
    a.ws.act = null;
    a.ws.phase = 0;
  },
};
