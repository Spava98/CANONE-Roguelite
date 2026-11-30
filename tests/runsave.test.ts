import { describe, expect, it } from 'vitest';
import { World, type RunCheckpoint, type WorldOptions } from '../src/game/sim/world';
import type { InputFrame } from '../src/game/sim/types';
import { botInput } from '../src/tools/bot';

/** Quello che deve tornare uguale dopo il ripristino. */
function fingerprint(w: World) {
  return {
    tick: w.tick, node: w.node.id, biome: w.biome.id, phase: w.phase, hp: w.player.hp, maxHp: w.player.maxHp, fiato: w.player.fiato,
    x: w.player.x, y: w.player.y, notes: w.notes, kills: w.kills, chords: w.chords, relics: w.relics.slice(), boons: w.boons.map((b) => `${b.id}:${b.rarity}:${b.level}`),
    enemies: w.enemies.map((e) => `${e.def.id}:${Math.round(e.x)}:${Math.round(e.y)}:${Math.round(e.hp)}`), offers: w.offerLog.length, lastOffer: w.offerLog[w.offerLog.length - 1],
    voices: w.voices.length, stats: JSON.stringify(w.stats),
  };
}

/** Gioca col bot finché la run entra nella stanza numero `rooms` (oltre all'ingresso); restituisce il checkpoint di quella stanza. */
function playUntilRoom(w: World, rooms: number): RunCheckpoint {
  let entered = 0;
  for (let i = 0; i < 60000 && entered < rooms; i++) {
    w.player.invuln = 1e9;
    w.step(botInput(w));
    if (w.events.some((e) => e.type === 'roomEnter')) entered++;
    w.events.length = 0;
  }
  expect(entered).toBe(rooms);
  return JSON.parse(JSON.stringify(w.checkpoint)) as RunCheckpoint;
}

const OPTS: WorldOptions = { weapon: 'arco', character: 'corifea', unlocks: [] };

describe('Salvataggio a metà run', () => {
  it('il checkpoint passa per JSON e il ripristino rientra nella stessa stanza con lo stesso stato', () => {
    const a = new World('SALVA1', OPTS);
    const cp = playUntilRoom(a, 4);
    const b = new World('SALVA1', OPTS);
    b.restore(cp);
    expect(fingerprint(b)).toEqual(fingerprint(a));
  });

  /** Il bot gioca il mondo originale per `ticks` tick; gli stessi input vanno poi al mondo ripristinato. */
  function replay(seed: string, cpEdit: (cp: RunCheckpoint) => RunCheckpoint, ticks = 3000) {
    const opts = { ...OPTS, weapon: 'campane' as const };
    const a = new World(seed, opts);
    const cp = cpEdit(playUntilRoom(a, 5));
    const inputs: InputFrame[] = [];
    const startKills = a.kills;
    for (let t = 0; t < ticks; t++) {
      a.player.invuln = 1e9;
      const inp = botInput(a);
      inputs.push(inp);
      a.step(inp);
      a.events.length = 0;
    }
    const b = new World(seed, opts);
    b.restore(cp);
    for (const inp of inputs) {
      b.player.invuln = 1e9;
      b.step(inp);
      b.events.length = 0;
    }
    return { a, b, fought: a.kills - startKills };
  }

  it('dopo il ripristino la run va avanti identica (stessi input, stanze e combattimenti successivi)', () => {
    const { a, b, fought } = replay('SALVA2', (cp) => cp);
    expect(fought).toBeGreaterThan(5);
    expect(fingerprint(b)).toEqual(fingerprint(a));
  });

  it('il confronto se ne accorge se lo stato del caso non torna (controllo del test)', () => {
    const { a, b } = replay('SALVA2', (cp) => ({ ...cp, rng: { ...cp.rng, combat: [1, 2, 3, 4] } }));
    expect(fingerprint(b)).not.toEqual(fingerprint(a));
  });

  it('tiene la build: reliquie, doni, Note e statistiche', () => {
    const a = new World('SALVA3', OPTS);
    const cp = playUntilRoom(a, 6);
    expect(cp.relics.length + cp.boons.length).toBeGreaterThan(0);
    const b = new World('SALVA3', OPTS);
    b.restore(cp);
    expect(b.relics).toEqual(a.relics);
    expect(b.notes).toBe(a.notes);
    expect(b.stats).toEqual(a.stats);
  });

  it('funziona con personaggi, Arrangiamenti, Contrappunto e sblocchi', () => {
    const configs: WorldOptions[] = [
      { weapon: 'diapason', character: 'campanaro', unlocks: ['char_campanaro', 'start_notes'], heat: { corazza: 2, ferocia: 1 } },
      { weapon: 'metronomo', character: 'organista', unlocks: ['char_organista', 'partiture_extra', 'boons_duetti'] },
      { weapon: 'arco', character: 'gemella', arrangement: 'arco_balestra', unlocks: ['char_gemella', 'arr_arco_balestra'] },
    ];
    for (const opts of configs) {
      const a = new World('SALVA5', opts);
      const cp = playUntilRoom(a, 4);
      const b = new World('SALVA5', opts);
      b.restore(cp);
      expect(fingerprint(b)).toEqual(fingerprint(a));
    }
  });

  it('un checkpoint di un altro formato o con una stanza inesistente viene rifiutato', () => {
    const w = new World('SALVA4', OPTS);
    expect(() => w.restore({ ...(w.checkpoint as RunCheckpoint), v: 2 as 1 })).toThrow();
    expect(() => w.restore({ ...(w.checkpoint as RunCheckpoint), node: 9999 })).toThrow();
  });

  it('i mondi senza run (Sagrato) non hanno checkpoint', () => {
    expect(new World('SAGRATO', { mode: 'hub' }).checkpoint).toBeNull();
  });
});
