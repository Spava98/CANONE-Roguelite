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
    for (const a of BOSSES.organaro.phase1) expect(seen.has(a)).toBe(true);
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
  });
});
