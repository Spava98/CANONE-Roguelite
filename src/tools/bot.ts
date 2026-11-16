import type { World } from '../game/sim/world';
import type { InputFrame } from '../game/sim/types';

/**
 * Bot di prova: insegue il nemico più vicino, attacca a portata e scatta via dai pericoli.
 * Usato dalle verifiche automatiche e, più avanti, dalle simulazioni di bilanciamento.
 * Legge solo lo stato del mondo, quindi è deterministico.
 */
export function botInput(w: World): InputFrame {
  const p = w.player;
  let target = null;
  let best = Infinity;
  let danger = false;
  let awayX = 0;
  let awayY = 0;
  for (const e of w.enemies) {
    if (e.dead) continue;
    const d = Math.hypot(e.x - p.x, e.y - p.y);
    // I supporter hanno priorità: uno scudo in meno vale un piccolo giro in più.
    const score = e.def.ai === 'support' ? d * 0.6 : d;
    if (score < best) {
      best = score;
      target = e;
    }
    const striking = (e.state === 'windup' && e.t > e.def.windup - 9) || e.state === 'act';
    if (striking && d < (e.def.slamRadius ?? 46) + 8 && e.def.ai !== 'support' && e.def.ai !== 'shooter') {
      danger = true;
      awayX += p.x - e.x;
      awayY += p.y - e.y;
    }
  }
  for (const pr of w.projectiles) {
    const d = Math.hypot(pr.x - p.x, pr.y - p.y);
    if (d < 16) {
      danger = true;
      awayX += -pr.vy;
      awayY += pr.vx;
    }
  }

  let moveX = 240 - p.x;
  let moveY = 138 - p.y;
  let aimX = 0;
  let aimY = 0;
  let attack = false;
  if (target) {
    const dx = target.x - p.x;
    const dy = target.y - p.y;
    const d = Math.hypot(dx, dy) || 1;
    aimX = dx / d;
    aimY = dy / d;
    attack = d < 34 + target.def.radius;
    if (d > 22) {
      moveX = dx;
      moveY = dy;
    } else {
      moveX = -dy;
      moveY = dx;
    }
  }
  if (danger) {
    moveX = awayX;
    moveY = awayY;
  }
  const m = Math.hypot(moveX, moveY);
  if (m > 1) {
    moveX /= m;
    moveY /= m;
  } else if (m < 4 && !target) {
    moveX = 0;
    moveY = 0;
  }
  return { moveX, moveY, aimX, aimY, attackPressed: false, attackHeld: attack, dashPressed: danger && p.dashCd <= 0 && p.state !== 'dash' };
}
