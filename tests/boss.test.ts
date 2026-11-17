import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { NO_INPUT } from '../src/game/sim/types';
import { createEnemy } from '../src/game/sim/enemies';
import { createBossState } from '../src/game/sim/boss';
import { hitEnemy } from '../src/game/sim/combat';
import { BOSSES } from '../src/data/bosses';

function bossWorld(biome = 4) {
  const w = new World('BOSS', { mode: 'sandbox', biome });
  const e = createEnemy(w, BOSSES.organaro.enemy, 240, 92);
  e.boss = createBossState();
  w.enemies.push(e);
  w.boss = e;
  w.cleared = false;
  return { w, e };
}

describe("l'Organaro Annegato", () => {
  it('usa tutti gli attacchi della prima fase', () => {
    const { w, e } = bossWorld();
    const seen = new Set<string>();
    for (let i = 0; i < 6000; i++) {
      w.player.invuln = 999;
      w.step(NO_INPUT);
      if (e.boss?.attack) seen.add(e.boss.attack);
    }
    for (const a of BOSSES.organaro.phases[0].attacks) expect(seen.has(a)).toBe(true);
  });

  it("passa alla seconda fase al 50% e allaga la stanza, poi muore e, nell'area finale, la run è vinta", () => {
    const { w, e } = bossWorld();
    hitEnemy(w, e, { amount: e.maxHp * 0.51, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth: 9 });
    w.player.invuln = 999;
    w.step(NO_INPUT);
    expect(e.boss!.phase).toBe(2);
    expect(w.flooded).toBe(true);
    expect(w.waveEvery).toBeGreaterThan(0);
    const seen = new Set<string>();
    for (let i = 0; i < 5000; i++) {
      w.player.invuln = 999;
      w.step(NO_INPUT);
      if (e.boss?.attack) seen.add(e.boss.attack);
    }
    expect(seen.has('toccata') || seen.has('diluvio')).toBe(true);
    hitEnemy(w, e, { amount: e.maxHp, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth: 9 });
    for (let i = 0; i < 200; i++) w.step(NO_INPUT);
    expect(w.phase).toBe('victory');
  });

  it('in un bioma intermedio, alla sua morte si passa al bioma successivo con la stessa build', () => {
    const { w, e } = bossWorld(0);
    w.notes = 77;
    hitEnemy(w, e, { amount: e.maxHp * 2, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth: 9 });
    for (let i = 0; i < 400; i++) w.step(NO_INPUT);
    expect(w.phase).toBe('room');
    expect(w.biome.id).toBe('canneto');
    expect(w.node.layer).toBe(0);
    expect(w.notes).toBeGreaterThanOrEqual(77);
    expect(w.offerLog.some((l) => l.startsWith('unique:'))).toBe(true);
  });
});

describe('boss data-driven e mini-boss', () => {
  for (const id of Object.keys(BOSSES)) {
    it(`${id}: usa tutti i suoi attacchi in ogni fase e muore senza errori`, () => {
      const w = new World('BOSSDATA', { mode: 'sandbox', biome: 4 });
      const e = createEnemy(w, BOSSES[id].enemy, 240, 92);
      e.boss = createBossState(id);
      w.enemies.push(e);
      w.boss = e;
      w.cleared = false;
      const def = BOSSES[id];
      for (let ph = 0; ph < def.phases.length; ph++) {
        if (ph > 0) hitEnemy(w, e, { amount: e.hp - e.maxHp * def.phases[ph].at + 1, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth: 9 });
        const seen = new Set<string>();
        for (let i = 0; i < 7000 && seen.size < def.phases[ph].attacks.length; i++) {
          w.player.invuln = 999;
          w.player.hp = w.player.maxHp;
          e.hp = Math.min(e.hp, e.maxHp * def.phases[ph].at);
          w.step(NO_INPUT);
          if (e.boss?.attack) seen.add(e.boss.attack);
        }
        expect(e.boss!.phase).toBe(ph + 1);
        for (const a of def.phases[ph].attacks) expect(seen.has(a), `${id} fase ${ph + 1}: ${a}`).toBe(true);
      }
      hitEnemy(w, e, { amount: e.maxHp * 2, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth: 9 });
      for (let i = 0; i < 60; i++) w.step(NO_INPUT);
      expect(e.dead).toBe(true);
    });
  }

  it('la carica del Sagrestano ferisce chi resta sulla linea', () => {
    const w = new World('CARICA', { mode: 'sandbox', biome: 4 });
    const e = createEnemy(w, BOSSES.sagrestano.enemy, 240, 100);
    e.boss = createBossState('sagrestano');
    w.enemies.push(e);
    w.boss = e;
    w.cleared = false;
    w.player.x = w.player.px = 240;
    w.player.y = w.player.py = 200;
    Object.assign(e.boss, { attack: 'carica', at: 0, rep: 0, hit: false, aimX: 0, aimY: 1, next: 999 });
    const hp0 = w.player.hp;
    for (let i = 0; i < 200 && w.player.hp === hp0; i++) w.step(NO_INPUT);
    expect(w.player.hp).toBeLessThan(hp0);
  });

  it('in una run il mini-boss sta a metà bioma, chiude la stanza e lascia una reliquia', () => {
    const w = new World('MINIBOSS');
    const node = w.map.nodes.find((n) => n.kind === 'miniboss')!;
    expect(node).toBeDefined();
    expect(node.layer).toBeGreaterThan(1);
    expect(node.layer).toBeLessThan(w.map.layers.length - 3);
    w.enterNode(node);
    const boss = w.enemies.find((x) => x.boss)!;
    expect(boss.boss!.id).toBe(node.boss);
    expect(BOSSES[node.boss!].mini).toBe(true);
    hitEnemy(w, boss, { amount: boss.maxHp * 2, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth: 9 });
    for (let i = 0; i < 60; i++) w.step(NO_INPUT);
    expect(w.cleared).toBe(true);
    expect(w.phase).toBe('room');
    expect(w.biome.id).toBe('navata');
    expect(w.pickups.some((p) => p.kind === 'relic')).toBe(true);
  });
});
