import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { ARENA, NO_INPUT } from '../src/game/sim/types';
import { voiceDelay } from '../src/game/echo/echo';
import { createEnemy } from '../src/game/sim/enemies';
import { ENEMIES } from '../src/data/enemies';
import { AGGRESSIVE, botInput } from '../src/tools/bot';

function run(seed: string, ticks: number): World {
  const w = new World(seed);
  for (let i = 0; i < ticks; i++) {
    w.step(botInput(w, AGGRESSIVE));
    w.events.length = 0;
  }
  return w;
}

/** Bersaglio immobile e innocuo per i test in sandbox. */
function dummy(w: World, x: number, y: number, hp = 100000) {
  const e = createEnemy(w, { ...ENEMIES.basso, hp, speed: 0, range: 0 }, x, y);
  w.enemies.push(e);
  return e;
}

describe('simulazione', () => {
  it('è deterministica: stesso seed e stessi input danno lo stesso stato', () => {
    const a = run('DETERMINISMO', 6000);
    const b = run('DETERMINISMO', 6000);
    expect(a.hash()).toBe(b.hash());
    expect(a.roomsCleared).toBeGreaterThan(0);
  });

  it('seed diversi producono run diverse', () => {
    expect(run('AAAA', 2000).hash()).not.toBe(run('BBBB', 2000).hash());
  });

  it('non produce mai NaN e tiene tutti dentro la stanza', () => {
    const w = run('STABILE', 9000);
    expect(Number.isFinite(w.player.x) && Number.isFinite(w.player.y)).toBe(true);
    for (const e of w.enemies) {
      expect(Number.isFinite(e.x) && Number.isFinite(e.y)).toBe(true);
      expect(e.x).toBeGreaterThanOrEqual(ARENA.x0);
      expect(e.x).toBeLessThanOrEqual(ARENA.x1);
    }
  });
});

describe('Voci', () => {
  it('la Voce ripete la posizione del giocatore con il ritardo previsto', () => {
    const w = new World('ECO', { mode: 'sandbox' });
    const delay = voiceDelay(0);
    const xs: number[] = [];
    for (let i = 0; i < delay + 40; i++) {
      w.step({ ...NO_INPUT, moveX: 1, moveY: i % 50 < 25 ? 0.5 : -0.5 });
      xs[w.tick] = w.player.x;
    }
    const v = w.voices[0];
    expect(v.active).toBe(true);
    expect(v.x).toBeCloseTo(xs[w.tick - delay], 6);
  });

  it('colpire insieme alla propria eco genera un Accordo', () => {
    const w = new World('ACCORDO', { mode: 'sandbox' });
    dummy(w, w.player.x + 18, w.player.y);
    const delay = voiceDelay(0);
    for (let i = 0; i < delay + 60; i++) {
      w.step({ ...NO_INPUT, aimX: 1, aimY: 0, attackPressed: i === 5 || i === 5 + delay });
    }
    expect(w.chords).toBeGreaterThanOrEqual(1);
  });

  it('senza sincronia non c’è Accordo', () => {
    const w = new World('NIENTE', { mode: 'sandbox' });
    dummy(w, w.player.x + 18, w.player.y);
    for (let i = 0; i < 200; i++) w.step({ ...NO_INPUT, aimX: 1, aimY: 0, attackPressed: i === 5 });
    expect(w.chords).toBe(0);
  });

  it('Specchio d’acqua riflette la prima Voce rispetto al centro', () => {
    const w = new World('SPECCHIO', { mode: 'sandbox' });
    w.addRelic('specchio_d_acqua');
    const delay = voiceDelay(0);
    const xs: number[] = [];
    for (let i = 0; i < delay + 30; i++) {
      w.step({ ...NO_INPUT, moveX: 1 });
      xs[w.tick] = w.player.x;
    }
    expect(w.voices[0].x).toBeCloseTo(480 - xs[w.tick - delay], 6);
  });
});
