import { pushOutOfPits } from './environment';
import type { World } from './world';
import type { Enemy, Projectile } from './types';
import { ARENA, PLAYER_R } from './types';
import type { SwingDef } from '../../data/weapons';
import type { HitKind } from '../effects/types';
import { T } from '../tuning';
import { TAU, angDiff, clamp } from '../../engine/math';
import { conditionalDamageMul, fire, runEffects } from '../effects/bus';
import { DIFFICULTY } from '../../data/difficulty';
import { STATUSES } from '../../data/statuses';
import { ELITE_NOTES_MULT } from '../../data/elites';
import { addHazard } from './environment';

/** Tiene un cerchio dentro l'arena e fuori dagli ostacoli. */
export function collideArena(w: World, o: { x: number; y: number }, r: number): void {
  if (w.pits.length > 0) pushOutOfPits(w, o, r);
  o.x = clamp(o.x, ARENA.x0 + r, ARENA.x1 - r);
  o.y = clamp(o.y, ARENA.y0 + r, ARENA.y1 - r);
  for (const ob of w.obstacles) {
    const dx = o.x - ob.x;
    const dy = o.y - ob.y;
    const min = r + ob.r;
    const d2 = dx * dx + dy * dy;
    if (d2 < min * min) {
      const d = Math.sqrt(d2) || 0.01;
      o.x = ob.x + (dx / d) * min;
      o.y = ob.y + (dy / d) * min;
    }
  }
}

export interface HitOpts {
  amount: number;
  /** -1 giocatore, 0..n Voce. */
  src: number;
  dx: number;
  dy: number;
  knock: number;
  hitstop: number;
  heavy: boolean;
  combo: number;
  kind: HitKind;
  /** Profondità di catena dell'evento che ha causato il colpo. */
  depth: number;
  /** Moltiplicatore extra del colpo (Ancia spezzata, Corona, parata). */
  mult?: number;
  /** Il colpo non conta per gli Accordi (es. le punture continue del Metronomo). */
  noChord?: boolean;
}

export interface ShotOpts {
  x: number;
  y: number;
  vx: number;
  vy: number;
  damage: number;
  r?: number;
  life?: number;
  friendly?: boolean;
  src?: number;
  kind?: HitKind;
  pierce?: number;
  stick?: boolean;
  burst?: boolean;
  bounce?: boolean;
  /** Ricerca del giocatore: rotazione per tick e durata in tick. */
  home?: number;
  homeT?: number;
}

/** Crea un proiettile: nemico per default, del giocatore con `friendly`. */
export function addShot(w: World, o: ShotOpts): Projectile {
  const pr: Projectile = {
    x: o.x, y: o.y, px: o.x, py: o.y, vx: o.vx, vy: o.vy, r: o.r ?? 3, damage: o.damage, life: o.life ?? 360,
    bounce: o.bounce ?? false, friendly: o.friendly ?? false, src: o.src ?? -1, kind: o.kind ?? 'effect',
    pierce: o.pierce ?? 0, stick: o.stick ?? false, burst: o.burst ?? false, hitIds: null, dead: false,
    ...(o.home ? { home: o.home, homeT: o.homeT ?? 120 } : {}),
  };
  // I proiettili nemici risentono di Sordina di gomma e Stonatura.
  if (!pr.friendly && !pr.bounce) {
    pr.vx *= w.stats.enemyProjSpeed * w.rules.projSpeed;
    pr.vy *= w.stats.enemyProjSpeed * w.rules.projSpeed;
  }
  w.projectiles.push(pr);
  return pr;
}

function dropNotes(w: World, x: number, y: number, n: number): void {
  for (let i = 0; i < n; i++) {
    const a = w.rng.combat.range(0, TAU);
    const s = w.rng.combat.range(40, 110);
    w.pickups.push({ kind: 'note', x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, value: 1, relic: null, timbro: null, t: 0, dead: false });
  }
}

function killEnemy(w: World, e: Enemy, src: number, depth: number): void {
  e.dead = true;
  if (e.stolen >= 0) {
    const v = w.voices[e.stolen];
    if (v && v.stolenBy === e.id) v.stolenBy = 0;
    w.emit({ type: 'voiceFree', x: e.x, y: e.y, voice: e.stolen });
    e.stolen = -1;
  }
  w.kills++;
  w.roomKills++;
  w.emit({ type: 'enemyDie', x: e.x, y: e.y, r: e.def.radius, color: e.def.color, boss: e.boss !== null });
  if (!e.summoned && e.def.notes > 0) dropNotes(w, e.x, e.y, e.def.notes * (e.elite ? ELITE_NOTES_MULT : 1));
  if (e.elite?.onDeath === 'split') {
    for (const off of [-8, 8]) w.spawns.push({ def: e.def, x: e.x + off, y: e.y, t: 6, depth: w.depth, parentId: 0, elite: null, hpMul: 0.4 });
  } else if (e.elite?.onDeath === 'explode') {
    addHazard(w, 'slam', e.x, e.y, 36, 40, 6, 18);
  }
  if (e.parentId) {
    for (const o of w.enemies) {
      if (o.id === e.parentId) {
        o.children = Math.max(0, o.children - 1);
        break;
      }
    }
  }
  if (e.boss) w.onBossDeath(e);
  fire(w, 'kill', { x: e.x, y: e.y, target: e, src, depth });
}

/**
 * Applica un colpo a un nemico. I colpi diretti (fendente, scatto) passano per tutti i moltiplicatori
 * della build; se giocatore e Voce colpiscono lo stesso nemico entro la finestra, scatta l'Accordo.
 */
export function hitEnemy(w: World, e: Enemy, o: HitOpts): void {
  if (e.dead || e.under) return;
  const st = w.stats;
  let dmg = o.amount;
  let crit = false;
  let onBeat = false;
  const direct = o.kind === 'weapon' || o.kind === 'dash';
  if (o.kind !== 'status') dmg *= conditionalDamageMul(w, e, o.kind, o.heavy, o.src);
  if (direct) {
    // Sanguinamento: ogni colpo diretto infligge danno extra per cumulo.
    if (e.status.bleed.stacks > 0) dmg += e.status.bleed.stacks * (STATUSES.bleed.bonusOnHit ?? 0) * st.bleedDamage;
    dmg *= st.damage;
    if (o.src >= 0) dmg *= st.echoDamage * w.rules.voiceDamage;
    // Gesto muto e simili riducono il tuo danno a favore delle Voci; ma se nessuna Voce può suonare
    // (rubata o nel silenzio) o la stanza è in stallo, torni a colpire tu: nessuna stanza resta senza via d'uscita.
    else if (st.playerDamage >= 1 || !(w.roomTired || w.voices.every((v) => v.stolenBy || v.muted))) dmg *= st.playerDamage;
    // Ostinato rosso: colpi consecutivi sullo stesso nemico, +10% ciascuno fino a +60%.
    if (o.src < 0 && w.flags.has('focus')) {
      const p = w.player;
      if (p.focusId === e.id) p.focusStreak = Math.min(6, p.focusStreak + 1);
      else {
        p.focusId = e.id;
        p.focusStreak = 0;
      }
      dmg *= 1 + 0.1 * p.focusStreak;
    }
    if (o.heavy) dmg *= st.heavyDamage;
    if (o.mult) dmg *= o.mult;
    if (o.src < 0 && o.kind === 'weapon' && st.onBeatDamage !== 1) {
      const ph = w.tick % T.beatTicks;
      if (Math.min(ph, T.beatTicks - ph) <= 4) {
        dmg *= st.onBeatDamage;
        onBeat = true;
      }
    }
    const staccato = o.src < 0 && w.flags.has('staccato') && w.player.moveIdle >= T.beatTicks;
    if (staccato || (st.critChance > 0 && w.rng.combat.chance(st.critChance))) {
      dmg *= st.critMult;
      crit = true;
    }
  }
  if (e.status.frail.stacks > 0) dmg *= 1 + e.status.frail.stacks * (STATUSES.frail.damageTakenPerStack ?? 0);
  // Crescendo: +50% a tutti i tuoi danni finché dura.
  if (o.kind !== 'status' && o.kind !== 'wave' && w.hasBuff('damage')) dmg *= 1.5;
  let shieldHit = false;
  if (e.shield > 0) {
    const absorbed = Math.min(e.shield, dmg);
    e.shield -= absorbed;
    dmg -= absorbed;
    shieldHit = true;
  }
  e.hp -= dmg;
  if (o.kind !== 'status') e.flash = T.flashTicks;
  if (o.knock > 0) {
    const kb = o.knock * (1 - e.def.knockResist) * T.knockbackScale;
    e.vx += o.dx * kb;
    e.vy += o.dy * kb;
  }
  if (direct && !e.def.poise && e.state === 'windup') {
    e.state = 'recover';
    e.t = Math.max(0, e.def.recover - 18);
  }
  const kill = e.hp <= 0;
  w.emit({
    type: 'hit', x: e.x, y: e.y, dx: o.dx, dy: o.dy, damage: Math.max(1, Math.round(dmg + (shieldHit ? 0 : 0))),
    kill, voice: o.src, heavy: o.heavy, shield: shieldHit, combo: o.combo, crit, kind: o.kind, onBeat,
  });
  // Fiato: si carica colpendo (meno con le Voci).
  if (direct) w.player.fiato = Math.min(100, w.player.fiato + (o.src < 0 ? 1.5 : 0.5) * st.fiatoGain);
  if (o.hitstop > 0) {
    const hs = Math.round((o.hitstop + (kill ? 1 : 0) + (crit ? 1 : 0)) * T.hitstopScale);
    if (hs > w.hitstop) w.hitstop = hs;
  }

  if (o.kind === 'weapon' && !o.noChord) {
    const slot = o.src + 1;
    const anyVoice = w.flags.has('chordAnyVoice');
    let sync = false;
    for (let s = 0; s < e.lastHit.length; s++) {
      if (s === slot) continue;
      // Senza Accordo perfetto conta solo la coppia giocatore-Voce.
      if (!anyVoice && slot !== 0 && s !== 0) continue;
      const window = e.status.mark.stacks > 0 ? st.chordWindow * (STATUSES.mark.chordWindowMul ?? 1) : st.chordWindow;
      if (w.tick - e.lastHit[s] <= window) sync = true;
    }
    e.lastHit[slot] = w.tick;
    if (sync && w.tick - e.lastChord > 20 && !w.isSilenced(e.x, e.y)) {
      e.lastChord = w.tick;
      triggerChord(w, e.x, e.y, o.depth);
    }
  }

  fire(w, 'hit', { x: e.x, y: e.y, target: e, src: o.src, depth: o.depth, kind: o.kind, heavy: o.heavy, crit });
  if (e.hp <= 0 && !e.dead) killEnemy(w, e, o.src, o.depth);
}

/** Accordo: esplosione ad area centrata sul nemico colpito in sincrono. */
export function triggerChord(w: World, x: number, y: number, depth: number): void {
  w.chords++;
  w.roomChords++;
  w.player.fiato = Math.min(100, w.player.fiato + 6 * w.stats.fiatoGain);
  const r = w.stats.chordRadius;
  w.emit({ type: 'chord', x, y, r });
  const hs = Math.round(6 * T.hitstopScale);
  if (hs > w.hitstop) w.hitstop = hs;
  for (const e of w.enemies) {
    if (e.dead || e.under) continue;
    const dx = e.x - x;
    const dy = e.y - y;
    const d = Math.hypot(dx, dy);
    if (d > r + e.def.radius) continue;
    const nx = d > 0.5 ? dx / d : 0;
    const ny = d > 0.5 ? dy / d : 0;
    hitEnemy(w, e, { amount: w.stats.chordDamage, src: -1, dx: nx, dy: ny, knock: 220, hitstop: 0, heavy: false, combo: 2, kind: 'chord', depth: depth + 1 });
  }
  fire(w, 'chord', { x, y, target: null, src: -1, depth, radius: r });
}

/**
 * Test del fendente ad arco: colpisce i nemici e devia i proiettili. Condiviso da giocatore e Voci.
 * Ritorna quanti nemici nuovi ha colpito.
 */
export function swingHits(
  w: World, x: number, y: number, dx: number, dy: number, s: SwingDef,
  hitSet: Set<number>, src: number, combo: number, heavy: boolean, mult: number,
): number {
  const ang = Math.atan2(dy, dx);
  const half = s.arc / 2;
  let hits = 0;
  for (const e of w.enemies) {
    if (e.dead || e.under || hitSet.has(e.id)) continue;
    const ex = e.x - x;
    const ey = e.y - y;
    const d = Math.hypot(ex, ey);
    if (d > s.range + e.def.radius) continue;
    if (d > 9) {
      const slack = Math.atan2(e.def.radius, d);
      if (Math.abs(angDiff(Math.atan2(ey, ex), ang)) > half + slack) continue;
    }
    hitSet.add(e.id);
    hits++;
    // Contraccolpo: metà direzione del colpo, metà radiale.
    let kx = dx + (d > 0.5 ? ex / d : dx);
    let ky = dy + (d > 0.5 ? ey / d : dy);
    const km = Math.hypot(kx, ky) || 1;
    kx /= km;
    ky /= km;
    hitEnemy(w, e, { amount: s.damage, src, dx: kx, dy: ky, knock: s.knockback, hitstop: s.hitstop, heavy, combo, kind: 'weapon', depth: 0, mult });
  }
  const reflect = w.flags.has('reflectProjectiles');
  for (const pr of w.projectiles) {
    if (pr.dead || pr.friendly) continue;
    const ex = pr.x - x;
    const ey = pr.y - y;
    const d = Math.hypot(ex, ey);
    if (d > s.range + pr.r) continue;
    if (d > 9 && Math.abs(angDiff(Math.atan2(ey, ex), ang)) > half) continue;
    if (reflect) {
      const sp = Math.max(170, Math.hypot(pr.vx, pr.vy) * 1.6);
      pr.vx = dx * sp;
      pr.vy = dy * sp;
      pr.friendly = true;
      pr.src = src;
      pr.kind = 'reflect';
      pr.pierce = 0;
      pr.damage = DIFFICULTY.reflectDamage;
      pr.life = 150;
      w.emit({ type: 'projHit', x: pr.x, y: pr.y, deflect: true, reflect: true });
    } else {
      pr.dead = true;
      w.emit({ type: 'projHit', x: pr.x, y: pr.y, deflect: true, reflect: false });
    }
  }
  return hits;
}

/** Lo scatto colpisce i nemici attraversati (dono Fiammata). Vale anche per le Voci. */
export function dashStrikeAt(w: World, x: number, y: number, dx: number, dy: number, hitSet: Set<number>, src: number): void {
  const ds = w.dashStrike;
  if (!ds) return;
  for (const e of w.enemies) {
    if (e.dead || e.under || hitSet.has(e.id)) continue;
    if (Math.hypot(e.x - x, e.y - y) > e.def.radius + PLAYER_R + 4) continue;
    hitSet.add(e.id);
    hitEnemy(w, e, { amount: ds.damage, src, dx, dy, knock: 140, hitstop: 2, heavy: false, combo: 0, kind: 'dash', depth: 0 });
    runEffects(w, ds.effects, { x: e.x, y: e.y, target: e, src, depth: 0 }, ds.power);
  }
}

/**
 * Ferisce il giocatore. Ritorna 0 se il colpo non è andato a segno (i-frame, scatto),
 * 1 se ha ferito, 2 se è stato parato (Diapason): chi chiama decide cosa fare del proiettile.
 */
export function hurtPlayer(w: World, amount: number, dx: number, dy: number, attacker: Enemy | null = null): 0 | 1 | 2 {
  const p = w.player;
  if (w.phase !== 'room' || w.stress || p.state === 'dash' || p.invuln > 0) return 0;
  if (p.ws.parry > 0) {
    p.ws.parry = 0;
    p.nextMult *= 2;
    p.invuln = 12;
    p.fiato = Math.min(100, p.fiato + 20 * w.stats.fiatoGain);
    w.emit({ type: 'parry', x: p.x, y: p.y });
    const hs = Math.round(5 * T.hitstopScale);
    if (hs > w.hitstop) w.hitstop = hs;
    if (attacker && !attacker.dead && !attacker.boss) {
      attacker.state = 'recover';
      attacker.t = 0;
      attacker.vx -= dx * 220 * (1 - attacker.def.knockResist);
      attacker.vy -= dy * 220 * (1 - attacker.def.knockResist);
    }
    fire(w, 'parry', { x: p.x, y: p.y, target: attacker, src: -1, depth: 0 });
    return 2;
  }
  const dmg = Math.max(1, Math.round(amount * w.rules.enemyDamage * w.stats.damageTaken) - w.stats.damageFlat);
  p.hp -= dmg;
  w.lastDamageBy = attacker ? attacker.def.id : w.boss && !w.boss.dead ? w.boss.def.id : w.lastDamageBy;
  p.invuln = Math.max(6, Math.round(T.hurtInvulnTicks * w.rules.invuln));
  p.blink = p.invuln;
  if (!w.flags.has('immovable')) {
    p.vx += dx * 230;
    p.vy += dy * 230;
  }
  w.emit({ type: 'hurt', x: p.x, y: p.y, damage: dmg });
  const hs = Math.round(6 * T.hitstopScale);
  if (hs > w.hitstop) w.hitstop = hs;
  fire(w, 'damageTaken', { x: p.x, y: p.y, target: attacker, src: -1, depth: 0 });
  if (p.hp <= 0) {
    p.hp = 0;
    w.phase = 'dead';
    w.emit({ type: 'death', x: p.x, y: p.y });
  }
  return 1;
}

/** Cura. `rest`: riposo (fontana, cambio di bioma, Da capo), che arriva anche a chi non può curarsi in combattimento. */
export function healPlayer(w: World, amount: number, rest = false): void {
  if (w.flags.has('noHeal') && !rest) return;
  const p = w.player;
  const before = p.hp;
  p.hp = Math.min(p.maxHp, p.hp + Math.round(amount * w.rules.heal));
  if (p.hp > before) w.emit({ type: 'heal', x: p.x, y: p.y, amount: p.hp - before });
}

export function addNotes(w: World, base: number): void {
  const gain = w.stats.notesGain;
  if (gain <= 0) return;
  w.notes += Math.max(1, Math.round(base * gain));
}
