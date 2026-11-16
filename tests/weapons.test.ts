import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { NO_INPUT, type InputFrame, type SimEvent } from '../src/game/sim/types';
import { createEnemy } from '../src/game/sim/enemies';
import { addShot } from '../src/game/sim/combat';
import { voiceDelay } from '../src/game/echo/echo';
import { ENEMIES } from '../src/data/enemies';
import { WEAPONS, type WeaponId } from '../src/data/weapons';
import { T } from '../src/game/tuning';

function sandbox(weapon: WeaponId): World {
  return new World(`ARMA-${weapon}`, { mode: 'sandbox', weapon });
}

function dummy(w: World, dx: number, hp = 100000) {
  const e = createEnemy(w, { ...ENEMIES.basso, hp, speed: 0, range: 0, poise: true, knockResist: 1 }, w.player.x + dx, w.player.y);
  w.enemies.push(e);
  return e;
}

/** Fa avanzare il mondo raccogliendo gli eventi. */
function run(w: World, ticks: number, inp: (i: number) => Partial<InputFrame> = () => ({})): SimEvent[] {
  const evs: SimEvent[] = [];
  for (let i = 0; i < ticks; i++) {
    w.player.invuln = 999;
    w.step({ ...NO_INPUT, aimX: 1, aimY: 0, ...inp(i) });
    evs.push(...w.events);
    w.events.length = 0;
  }
  return evs;
}

const voiceHits = (evs: SimEvent[]) => evs.filter((e) => e.type === 'hit' && e.voice === 0).length;
const playerHits = (evs: SimEvent[]) => evs.filter((e) => e.type === 'hit' && e.voice === -1).length;

describe('Arco', () => {
  it('la nota caricata colpisce, resta conficcata e la Voce scocca a sua volta', () => {
    const w = sandbox('arco');
    const e = dummy(w, 70);
    const evs = run(w, voiceDelay(0) + 60, (i) => ({ attackHeld: i < 40 }));
    expect(playerHits(evs)).toBeGreaterThan(0);
    expect(voiceHits(evs)).toBeGreaterThan(0);
    expect(e.stuck).toBe(2);
    expect(evs.some((ev) => ev.type === 'fire' && ev.voice === -1 && ev.charge > 0.95)).toBe(true);
  });

  it('lo speciale fa detonare le note conficcate', () => {
    const w = sandbox('arco');
    const e = dummy(w, 60);
    run(w, 50, (i) => ({ attackHeld: i < 20 }));
    expect(e.stuck).toBe(1);
    const before = e.hp;
    const evs = run(w, 2, (i) => ({ specialPressed: i === 0 }));
    expect(e.stuck).toBe(0);
    expect(e.hp).toBeLessThan(before);
    expect(evs.some((ev) => ev.type === 'detonate' && ev.count === 1)).toBe(true);
  });
});

describe('Campane', () => {
  it('la campana posata suona quando la percuoti, e la Voce la fa risuonare senza posarne altre', () => {
    const w = sandbox('campane');
    const e = dummy(w, 45);
    run(w, 2, (i) => ({ specialPressed: i === 0, aimDist: 45 }));
    expect(w.bells.length).toBe(1);
    const evs = run(w, voiceDelay(0) + 40, (i) => ({ attackPressed: i === 2 }));
    expect(e.hp).toBeLessThan(e.maxHp);
    expect(playerHits(evs)).toBeGreaterThan(0);
    expect(voiceHits(evs)).toBeGreaterThan(0);
    expect(w.bells.length).toBe(1);
  });

  it('al massimo tre campane: la quarta sostituisce la più vecchia', () => {
    const w = sandbox('campane');
    for (let k = 0; k < 4; k++) run(w, WEAPONS.campane.placeCooldown + 2, (i) => ({ specialPressed: i === 0, aimDist: 30 + k * 10 }));
    expect(w.bells.length).toBe(3);
  });
});

describe('Metronomo', () => {
  it('a ogni battito il raggio emette un impulso, più forte a ogni battito consecutivo', () => {
    const w = sandbox('metronomo');
    const e = dummy(w, 60);
    const evs = run(w, T.beatTicks * 4 + 2, () => ({ attackHeld: true }));
    const streaks = evs.filter((ev): ev is Extract<SimEvent, { type: 'pulse' }> => ev.type === 'pulse' && ev.voice === -1).map((ev) => ev.streak);
    expect(streaks.slice(0, 3)).toEqual([1, 2, 3]);
    expect(e.hp).toBeLessThan(e.maxHp);
  });

  it('lo scatto spegne il raggio anche per la Voce', () => {
    const w = sandbox('metronomo');
    dummy(w, 60);
    const delay = voiceDelay(0);
    run(w, delay + 80, (i) => ({ attackHeld: i < 40, dashPressed: i === 20 }));
    expect(w.player.ws.beam).toBe(false);
    expect(w.voices[0].ws.beam).toBe(false);
  });
});

describe('Diapason', () => {
  it('la parata ferma un proiettile, lo rimanda indietro e raddoppia il colpo successivo', () => {
    const w = sandbox('diapason');
    const p = w.player;
    addShot(w, { x: p.x + 30, y: p.y, vx: -120, vy: 0, damage: 12 });
    const hp = p.hp;
    const evs: SimEvent[] = [];
    for (let i = 0; i < 30; i++) {
      w.step({ ...NO_INPUT, aimX: 1, aimY: 0, specialPressed: i === 8 });
      evs.push(...w.events);
      w.events.length = 0;
    }
    expect(evs.some((e) => e.type === 'parry')).toBe(true);
    expect(p.hp).toBe(hp);
    expect(w.projectiles.some((pr) => pr.friendly && pr.kind === 'reflect')).toBe(true);
    expect(p.nextMult).toBe(2);
  });
});

describe('tutti gli Strumenti', () => {
  it('con la stessa sequenza di input la run è deterministica', () => {
    for (const id of ['diapason', 'arco', 'campane', 'metronomo'] as WeaponId[]) {
      const hash = () => {
        const w = new World('DET-ARMI', { weapon: id });
        for (let i = 0; i < 2000; i++) {
          w.step({ ...NO_INPUT, moveX: Math.cos(i * 0.02), moveY: Math.sin(i * 0.03), aimX: Math.cos(i * 0.05), aimY: Math.sin(i * 0.05), attackHeld: i % 90 < 50, specialPressed: i % 70 === 0, aimDist: 50 });
          w.events.length = 0;
        }
        return w.hash();
      };
      expect(hash()).toBe(hash());
    }
  });
});
