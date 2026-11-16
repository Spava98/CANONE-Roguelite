import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { NO_INPUT, type InputFrame, type SimEvent } from '../src/game/sim/types';
import { createEnemy } from '../src/game/sim/enemies';
import { hitEnemy, type HitOpts } from '../src/game/sim/combat';
import { spawnWave } from '../src/game/sim/environment';
import { rebuildSources } from '../src/game/run/inventory';
import { ENEMIES } from '../src/data/enemies';
import { T } from '../src/game/tuning';

/** Sinergie documentate in docs/sinergie.md: un test per riga, stesso numero. */

function build(relics: string[], boons: string[] = []): World {
  const w = new World('SINERGIE', { mode: 'sandbox' });
  w.player.invuln = 1e9;
  for (const id of relics) w.addRelic(id);
  w.boons = boons.map((id) => ({ id, rarity: 'common' as const, level: 1 }));
  rebuildSources(w);
  w.events.length = 0;
  return w;
}

function dummy(w: World, x: number, y: number, hp = 10000) {
  const e = createEnemy(w, { ...ENEMIES.basso, hp, speed: 0, range: 0, poise: true, knockResist: 1 }, x, y);
  w.enemies.push(e);
  return e;
}

const hit = (over: Partial<HitOpts>): HitOpts => ({ amount: 10, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'weapon', depth: 0, noChord: true, ...over });

/** Accordo forzato: tu e la Voce colpite lo stesso nemico a due tick di distanza. */
function chord(w: World, e: ReturnType<typeof dummy>): void {
  hitEnemy(w, e, hit({ noChord: false }));
  w.tick += 2;
  hitEnemy(w, e, hit({ src: 0, noChord: false }));
}

function run(w: World, ticks: number, inp: (i: number) => Partial<InputFrame> = () => ({})): SimEvent[] {
  const evs: SimEvent[] = [];
  for (let i = 0; i < ticks; i++) {
    w.player.invuln = 1e9;
    w.step({ ...NO_INPUT, ...inp(i) });
    evs.push(...w.events);
    w.events.length = 0;
  }
  return evs;
}

const count = (evs: SimEvent[], type: SimEvent['type']) => evs.filter((e) => e.type === type).length;
const reactions = (evs: SimEvent[], id: string) => evs.filter((e) => e.type === 'reaction' && e.id === id).length;

describe('sinergie a tre pezzi', () => {
  it('1. Coro di fuoco: l’Accordo incendia il gruppo e chi muore bruciando esplode', () => {
    const w = build(['coro_di_braci'], ['ottoni_fanfara', 'ottoni_rogo']);
    const group = [dummy(w, 200, 140), dummy(w, 215, 140), dummy(w, 200, 155)];
    chord(w, group[0]);
    for (const e of group) expect(e.status.burn.stacks).toBeGreaterThanOrEqual(7);
    w.events.length = 0;
    group[1].hp = 1;
    hitEnemy(w, group[1], hit({ kind: 'effect' }));
    expect(count(w.events, 'explode')).toBeGreaterThanOrEqual(1);
  });

  it('2. Tempesta perfetta: un Accordo, un fulmine su cinque nemici, Vapore su ognuno', () => {
    const w = build(['tempesta', 'cristallo'], ['organo_tutti']);
    const line = [0, 1, 2, 3, 4, 5].map((i) => dummy(w, 120 + i * 50, 140));
    chord(w, line[0]);
    expect(reactions(w.events, 'vapore')).toBeGreaterThanOrEqual(4);
  });

  it('3. Canone di sangue: tu e la Voce accumulate Sanguinamento e i colpi crescono', () => {
    const w = build([], ['archi_pizzicato', 'archi_arcata', 'archi_legato']);
    const e = dummy(w, 200, 140);
    let hp = e.hp;
    hitEnemy(w, e, hit({}));
    const first = hp - e.hp;
    hitEnemy(w, e, hit({ src: 0 }));
    hp = e.hp;
    hitEnemy(w, e, hit({}));
    expect(hp - e.hp).toBeGreaterThan(first * 1.8);
  });

  it('4. Emorragia tossica: Sanguinamento dal giocatore, Veleno dalla Voce, Emorragia', () => {
    const w = build([], ['archi_pizzicato', 'legni_canna', 'duo_linfa_rossa']);
    const e = dummy(w, 200, 140);
    hitEnemy(w, e, hit({}));
    hitEnemy(w, e, hit({ src: 0 }));
    expect(reactions(w.events, 'emorragia')).toBe(1);
  });

  it('5. Messa da requiem: la stanza si pulisce da sola', () => {
    const w = build(['requiem', 'mano_sinistra', 'bacchetta_del_direttore']);
    for (let i = 0; i < 6; i++) dummy(w, w.player.x - 30 + i * 12, w.player.y - 30, 70);
    const evs = run(w, T.beatTicks * 24);
    expect(w.chords).toBeGreaterThanOrEqual(3);
    expect(w.kills).toBeGreaterThanOrEqual(3);
    expect(count(evs, 'explode')).toBeGreaterThanOrEqual(2);
  });

  it('6. Specchio d’eco: uno scatto, due esplosioni in punti diversi', () => {
    const w = build(['specchio_d_acqua', 'eco_detonante', 'canone_doppio']);
    w.player.x = 140;
    const evs = run(w, T.beatTicks * 5, (i) => ({ moveX: i === 2 ? 1 : 0, dashPressed: i === 2 }));
    const xs = evs.filter((e): e is Extract<SimEvent, { type: 'explode' }> => e.type === 'explode').map((e) => Math.round(e.x));
    expect(xs.length).toBe(2);
    expect(Math.abs(xs[0] - xs[1])).toBeGreaterThan(40);
  });

  it('7. Fermata perfetta: fermo per un battito, colpo critico caricato con onda d’urto', () => {
    const w = build(['corona', 'staccato']);
    dummy(w, w.player.x + 20, w.player.y);
    const evs = run(w, T.beatTicks + 20, (i) => ({ aimX: 1, aimY: 0, attackPressed: i === T.beatTicks + 2 }));
    const hits = evs.filter((e): e is Extract<SimEvent, { type: 'hit' }> => e.type === 'hit' && e.kind === 'weapon' && e.voice === -1);
    expect(count(evs, 'charged')).toBe(1);
    expect(hits[0].crit).toBe(true);
    expect(hits[0].damage).toBeGreaterThanOrEqual(12 * 2.5 * 2);
    expect(count(evs, 'explode')).toBeGreaterThanOrEqual(1);
  });

  it('8. Direttore muto: i tuoi colpi non fanno danno ma valgono per l’Accordo', () => {
    const w = build(['gesto_muto', 'canone_doppio', 'sordino_rotto']);
    const e = dummy(w, 200, 140);
    hitEnemy(w, e, hit({ noChord: false }));
    expect(e.hp).toBe(e.maxHp);
    w.tick += 2;
    hitEnemy(w, e, hit({ src: 0, noChord: false }));
    expect(w.chords).toBe(1);
    expect(e.hp).toBeLessThan(e.maxHp);
  });

  it('9. Risonanza segnata: tu segni, la Voce carica, il fulmine colpisce tutti i segnati', () => {
    const w = build([], ['coro_canto', 'organo_canne_d_eco', 'organo_conduttore']);
    const group = [dummy(w, 150, 90), dummy(w, 330, 90), dummy(w, 150, 190), dummy(w, 330, 190)];
    for (const e of group) hitEnemy(w, e, hit({}));
    const before = group.map((e) => e.hp);
    w.tick += 40;
    hitEnemy(w, group[0], hit({ src: 0 }));
    expect(reactions(w.events, 'risonanza')).toBe(1);
    group.forEach((e, i) => expect(e.hp).toBeLessThan(before[i]));
  });

  it('10. Diluvio: le onde risparmiano te, bagnano e feriscono i nemici, che poi stordisci', () => {
    const w = build(['onda_portante', 'arpa_eolia', 'sasso_di_fiume']);
    const e = dummy(w, 300, 200);
    w.player.invuln = 0;
    const hp = w.player.hp;
    spawnWave(w, 1);
    for (let i = 0; i < 160; i++) {
      w.step(NO_INPUT);
      w.events.length = 0;
    }
    expect(w.player.hp).toBe(hp);
    expect(e.maxHp - e.hp).toBeGreaterThanOrEqual(18);
    expect(e.status.wet.stacks).toBe(1);
    let stunned = false;
    for (let i = 0; i < 20 && !stunned; i++) {
      hitEnemy(w, e, hit({}));
      stunned = e.status.stun.stacks > 0;
    }
    expect(stunned).toBe(true);
  });
});
