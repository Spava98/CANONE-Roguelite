import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { NO_INPUT } from '../src/game/sim/types';
import { createEnemy } from '../src/game/sim/enemies';
import { applyStatus } from '../src/game/sim/status';
import { hitEnemy } from '../src/game/sim/combat';
import { rebuildSources } from '../src/game/run/inventory';
import { ENEMIES } from '../src/data/enemies';
import { T } from '../src/game/tuning';

function sandbox(seed = 'EFFETTI'): World {
  return new World(seed, { mode: 'sandbox' });
}

/** Nemico fermo e innocuo. */
function dummy(w: World, x: number, y: number, hp = 100000) {
  const e = createEnemy(w, { ...ENEMIES.basso, hp, speed: 0, range: 0, poise: true, knockResist: 1 }, x, y);
  w.enemies.push(e);
  return e;
}

function idle(w: World, ticks: number): void {
  for (let i = 0; i < ticks; i++) {
    w.player.invuln = 999;
    w.step(NO_INPUT);
  }
}

describe('statistiche', () => {
  it('le reliquie modificano le statistiche', () => {
    const w = sandbox();
    expect(w.stats.damage).toBe(1);
    w.addRelic('colofonia');
    expect(w.stats.damage).toBeCloseTo(1.15);
    w.addRelic('canone_doppio');
    expect(w.voices.length).toBe(2);
  });

  it('la vita massima ridotta abbassa anche la vita attuale', () => {
    const w = sandbox();
    w.addRelic('vetro_cantante');
    expect(w.player.maxHp).toBe(T.playerMaxHp - 30);
    expect(w.player.hp).toBe(w.player.maxHp);
  });
});

describe('stati', () => {
  it('la Bruciatura infligge danno nel tempo e scade', () => {
    const w = sandbox();
    const e = dummy(w, 100, 100);
    applyStatus(w, e, 'burn', 3, -1, 0);
    idle(w, 30);
    expect(e.maxHp - e.hp).toBeCloseTo(6);
    idle(w, 200);
    expect(e.status.burn.stacks).toBe(0);
  });

  it('una uccisione da stato attiva gli effetti "all’uccisione"', () => {
    const w = sandbox();
    w.addRelic('requiem');
    const e = dummy(w, 100, 100, 4);
    applyStatus(w, e, 'burn', 3, -1, 0);
    idle(w, 30);
    expect(e.dead).toBe(true);
    expect(w.delayed.length).toBe(1);
  });

  it('alla terza Carica il fulmine colpisce il bersaglio e salta su un vicino', () => {
    const w = sandbox();
    const a = dummy(w, 100, 100);
    const b = dummy(w, 150, 100);
    applyStatus(w, a, 'charge', 3, -1, 0);
    expect(a.hp).toBeLessThan(a.maxHp);
    expect(b.hp).toBeLessThan(b.maxHp);
    expect(a.status.charge.stacks).toBe(0);
    expect(w.events.some((ev) => ev.type === 'lightning')).toBe(true);
  });
});

describe('catene', () => {
  it('Requiem su un ammasso di nemici si esaurisce entro il limite di profondità', () => {
    const w = sandbox();
    w.addRelic('requiem');
    w.addRelic('candela');
    w.addRelic('pila');
    const pack = [];
    for (let i = 0; i < 80; i++) pack.push(dummy(w, 200 + (i % 10) * 6, 80 + Math.floor(i / 10) * 6, 15));
    hitEnemy(w, pack[0], { amount: 999, src: -1, dx: 1, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'weapon', depth: 0 });
    idle(w, 600);
    expect(w.delayed.length).toBe(0);
    expect(w.kills).toBeGreaterThan(1);
  });

  it('Fiammata: lo scatto colpisce i nemici attraversati e applica Bruciatura', () => {
    const w = sandbox();
    w.boons.push({ id: 'ottoni_fiammata', rarity: 'common', level: 1 });
    rebuildSources(w);
    const e = dummy(w, w.player.x + 30, w.player.y);
    w.step({ ...NO_INPUT, moveX: 1, dashPressed: true });
    idle(w, 12);
    expect(e.hp).toBeLessThan(e.maxHp);
    expect(e.status.burn.stacks).toBeGreaterThan(0);
  });

  it('un dono già posseduto torna come potenziamento di livello', () => {
    const w = sandbox();
    w.boons.push({ id: 'ottoni_squillo', rarity: 'common', level: 1 });
    rebuildSources(w);
    for (let s = 0; s < 20; s++) {
      w.openChoice('ottoni');
      const up = w.choice?.options.find((o) => o.id === 'ottoni_squillo');
      if (up) {
        expect(up.level).toBe(2);
        return;
      }
      w.step({ ...NO_INPUT, choose: 0 });
      w.boons = [{ id: 'ottoni_squillo', rarity: 'common', level: 1 }];
      rebuildSources(w);
    }
    throw new Error('il potenziamento non è mai comparso');
  });
});
