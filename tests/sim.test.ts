import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { NO_INPUT, type InputFrame } from '../src/game/sim/types';
import { voiceDelay } from '../src/game/echo/echo';
import { createEnemy } from '../src/game/sim/enemies';
import { ENEMIES } from '../src/data/enemies';
import { TABLES } from '../src/data/i18n';

/** Bot deterministico: gira in cerchio, attacca sempre, scatta ogni tanto. */
function botInput(tick: number): InputFrame {
  const a = tick * 0.03;
  return {
    moveX: Math.cos(a), moveY: Math.sin(a),
    aimX: Math.cos(a * 1.7), aimY: Math.sin(a * 1.7),
    attackPressed: tick % 9 === 0, attackHeld: tick % 200 < 120, dashPressed: tick % 75 === 0,
  };
}

function run(seed: string, ticks: number): World {
  const w = new World(seed, 2);
  for (let i = 0; i < ticks; i++) {
    w.step(botInput(i));
    w.events.length = 0;
  }
  return w;
}

describe('simulazione', () => {
  it('è deterministica: stesso seed e stessi input danno lo stesso stato', () => {
    const a = run('DETERMINISMO', 4000);
    const b = run('DETERMINISMO', 4000);
    expect(a.hash()).toBe(b.hash());
    expect(a.wave).toBeGreaterThan(0);
  });

  it('seed diversi producono run diverse', () => {
    expect(run('AAAA', 1500).hash()).not.toBe(run('BBBB', 1500).hash());
  });

  it('non produce mai NaN e tiene tutti dentro l’arena', () => {
    const w = run('STABILE', 6000);
    expect(Number.isFinite(w.player.x)).toBe(true);
    expect(Number.isFinite(w.player.y)).toBe(true);
    for (const e of w.enemies) {
      expect(Number.isFinite(e.x) && Number.isFinite(e.y)).toBe(true);
      expect(e.x).toBeGreaterThan(0);
      expect(e.x).toBeLessThan(480);
    }
  });
});

describe('Voci', () => {
  it('la Voce ripete la posizione del giocatore con il ritardo previsto', () => {
    const w = new World('ECO', 1);
    w.waveDelay = 1e9;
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
    const w = new World('ACCORDO', 1);
    w.waveDelay = 1e9;
    const dummy = createEnemy(w, { ...ENEMIES.basso, hp: 100000, speed: 0, range: 0 }, w.player.x + 18, w.player.y);
    w.enemies.push(dummy);
    const delay = voiceDelay(0);
    const press = (t: number) => t === 5 || t === 5 + delay;
    for (let i = 0; i < delay + 60; i++) {
      w.step({ ...NO_INPUT, aimX: 1, aimY: 0, attackPressed: press(i) });
    }
    expect(w.chords).toBeGreaterThanOrEqual(1);
  });

  it('senza sincronia non c’è Accordo', () => {
    const w = new World('NIENTE', 1);
    w.waveDelay = 1e9;
    w.enemies.push(createEnemy(w, { ...ENEMIES.basso, hp: 100000, speed: 0, range: 0 }, w.player.x + 18, w.player.y));
    for (let i = 0; i < 200; i++) w.step({ ...NO_INPUT, aimX: 1, aimY: 0, attackPressed: i === 5 });
    expect(w.chords).toBe(0);
  });
});

describe('dati', () => {
  it('italiano e inglese hanno le stesse chiavi', () => {
    expect(Object.keys(TABLES.en).sort()).toEqual(Object.keys(TABLES.it).sort());
  });

  it('i testi del font pixel usano solo caratteri supportati', () => {
    for (const lang of Object.values(TABLES)) {
      for (const [k, v] of Object.entries(lang)) {
        if (!k.startsWith('hud.') && !k.startsWith('banner.')) continue;
        expect(v.replace(/\{\w+\}/g, '')).toMatch(/^[A-Z0-9 .:!+\-/%]*$/);
      }
    }
  });

  it('ogni nemico ha un telegrafo di almeno 350 ms', () => {
    for (const d of Object.values(ENEMIES)) expect(d.windup / 60).toBeGreaterThanOrEqual(0.35);
  });
});
