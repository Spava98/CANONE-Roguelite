import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { NO_INPUT, type SimEvent } from '../src/game/sim/types';
import { createEnemy } from '../src/game/sim/enemies';
import { applyStatus } from '../src/game/sim/status';
import { hitEnemy, type HitOpts } from '../src/game/sim/combat';
import { spawnWave } from '../src/game/sim/environment';
import { rebuildSources } from '../src/game/run/inventory';
import { ENEMIES } from '../src/data/enemies';
import { REACTIONS } from '../src/data/reactions';

function sandbox(): World {
  const w = new World('STATI', { mode: 'sandbox' });
  w.player.invuln = 1e9;
  return w;
}

function dummy(w: World, x: number, y: number, hp = 100000) {
  const e = createEnemy(w, { ...ENEMIES.basso, hp, speed: 0, range: 0, poise: true, knockResist: 1 }, x, y);
  w.enemies.push(e);
  return e;
}

const hit = (over: Partial<HitOpts>): HitOpts => ({ amount: 10, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'weapon', depth: 0, noChord: true, ...over });

function reactions(w: World): string[] {
  return w.events.filter((e): e is Extract<SimEvent, { type: 'reaction' }> => e.type === 'reaction').map((e) => e.id);
}

describe('stati', () => {
  it('Sanguinamento: ogni colpo diretto infligge 1.5 in più per cumulo', () => {
    const w = sandbox();
    const e = dummy(w, 100, 100);
    applyStatus(w, e, 'bleed', 4, -1, 0);
    hitEnemy(w, e, hit({}));
    expect(e.maxHp - e.hp).toBeCloseTo(16);
  });

  it('Veleno: 1 danno per cumulo ogni mezzo secondo', () => {
    const w = sandbox();
    const e = dummy(w, 100, 100);
    applyStatus(w, e, 'poison', 5, -1, 0);
    for (let i = 0; i < 30; i++) w.step(NO_INPUT);
    expect(e.maxHp - e.hp).toBeCloseTo(5);
  });

  it('Stordimento: il nemico smette di agire finché dura', () => {
    const w = sandbox();
    const e = createEnemy(w, ENEMIES.sordina, w.player.x + 40, w.player.y);
    w.enemies.push(e);
    applyStatus(w, e, 'stun', 1, -1, 0);
    const x = e.x;
    for (let i = 0; i < 30; i++) w.step(NO_INPUT);
    expect(e.state).toBe('idle');
    expect(Math.abs(e.x - x)).toBeLessThan(1);
    for (let i = 0; i < 60; i++) w.step(NO_INPUT);
    expect(e.status.stun.stacks).toBe(0);
  });

  it('Fragile: +8% danno per cumulo', () => {
    const w = sandbox();
    const e = dummy(w, 100, 100);
    applyStatus(w, e, 'frail', 5, -1, 0);
    hitEnemy(w, e, hit({ kind: 'effect' }));
    expect(e.maxHp - e.hp).toBeCloseTo(14);
  });

  it('Segno: la finestra degli Accordi raddoppia', () => {
    const w = sandbox();
    const plain = dummy(w, 100, 100);
    const marked = dummy(w, 300, 100);
    applyStatus(w, marked, 'mark', 1, -1, 0);
    for (const e of [plain, marked]) hitEnemy(w, e, hit({ noChord: false }));
    w.tick += 7;
    for (const e of [plain, marked]) hitEnemy(w, e, hit({ src: 0, noChord: false }));
    expect(w.chords).toBe(1);
  });

  it('le pozze bagnano i nemici e le onde anche', () => {
    const w = sandbox();
    const pool = w.pools[0];
    const inPool = dummy(w, pool.x, pool.y);
    for (let i = 0; i < 25; i++) w.step(NO_INPUT);
    expect(inPool.status.wet.stacks).toBe(1);
    const e = dummy(w, 60, 160);
    spawnWave(w, 1);
    for (let i = 0; i < 80; i++) w.step(NO_INPUT);
    expect(e.status.wet.stacks).toBe(1);
  });
});

describe('reazioni', () => {
  it('ogni reazione scatta applicando uno dei due stati su chi ha già l’altro', () => {
    for (const r of REACTIONS) {
      const w = sandbox();
      const e = dummy(w, 200, 140);
      dummy(w, 230, 140);
      applyStatus(w, e, r.a, 1, -1, 0);
      w.events.length = 0;
      w.tick += 100;
      applyStatus(w, e, r.b, 3, -1, 0);
      expect(reactions(w), r.id).toContain(r.id);
    }
  });

  it('Elettrocuzione: il fulmine salta sui vicini e il bersaglio resta stordito', () => {
    const w = sandbox();
    const e = dummy(w, 200, 140);
    const near = dummy(w, 240, 140);
    applyStatus(w, e, 'wet', 1, -1, 0);
    applyStatus(w, e, 'charge', 1, -1, 0);
    expect(near.hp).toBeLessThan(near.maxHp);
    expect(e.status.stun.stacks).toBe(1);
    expect(e.status.wet.stacks).toBe(0);
  });

  it('Vapore: esplosione proporzionale alla Bruciatura, che si consuma', () => {
    const w = sandbox();
    const e = dummy(w, 200, 140);
    applyStatus(w, e, 'burn', 5, -1, 0);
    applyStatus(w, e, 'wet', 1, -1, 0);
    expect(e.maxHp - e.hp).toBeCloseTo(30);
    expect(e.status.burn.stacks).toBe(0);
  });

  it('Miasma: il Veleno si propaga ai vicini', () => {
    const w = sandbox();
    const e = dummy(w, 200, 140);
    const near = dummy(w, 230, 140);
    applyStatus(w, e, 'poison', 4, -1, 0);
    applyStatus(w, e, 'burn', 1, -1, 0);
    expect(near.status.poison.stacks).toBe(4);
  });

  it('Emorragia: colpo pari a 4 volte i cumuli di Sanguinamento e Veleno', () => {
    const w = sandbox();
    const e = dummy(w, 200, 140);
    applyStatus(w, e, 'bleed', 4, -1, 0);
    applyStatus(w, e, 'poison', 6, -1, 0);
    expect(e.maxHp - e.hp).toBeCloseTo(40);
    expect(e.status.bleed.stacks + e.status.poison.stacks).toBe(0);
  });

  it('Risonanza: il fulmine colpisce tutti i nemici segnati', () => {
    const w = sandbox();
    const a = dummy(w, 100, 100);
    const b = dummy(w, 300, 200);
    const c = dummy(w, 200, 60);
    for (const e of [a, b, c]) applyStatus(w, e, 'mark', 1, -1, 0);
    applyStatus(w, a, 'charge', 1, -1, 0);
    for (const e of [a, b, c]) expect(e.hp).toBeLessThan(e.maxHp);
  });
});

describe('Duetti', () => {
  it('con doni di due Timbri il Duetto compare tra le scelte', () => {
    const w = sandbox();
    w.boons = [
      { id: 'ottoni_brace', rarity: 'common', level: 1 },
      { id: 'organo_tensione', rarity: 'common', level: 1 },
    ];
    rebuildSources(w);
    let seen = false;
    for (let i = 0; i < 40 && !seen; i++) {
      w.openChoice(i % 2 ? 'ottoni' : 'organo');
      seen = !!w.choice?.options.some((o) => o.id === 'duo_saetta' && o.rarity === 'duo');
      w.step({ ...NO_INPUT, choose: 0 });
      w.boons = w.boons.filter((b) => b.id === 'ottoni_brace' || b.id === 'organo_tensione');
      rebuildSources(w);
    }
    expect(seen).toBe(true);
  });

  it('senza il secondo Timbro il Duetto non compare mai', () => {
    const w = sandbox();
    w.boons = [{ id: 'ottoni_brace', rarity: 'common', level: 1 }];
    rebuildSources(w);
    for (let i = 0; i < 40; i++) {
      w.openChoice('ottoni');
      expect(w.choice?.options.some((o) => o.rarity === 'duo')).toBe(false);
      w.choice = null;
      w.phase = 'room';
    }
  });
});
