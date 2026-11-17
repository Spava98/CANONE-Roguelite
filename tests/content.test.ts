import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { NO_INPUT, type InputFrame } from '../src/game/sim/types';
import { createEnemy } from '../src/game/sim/enemies';
import { hitEnemy } from '../src/game/sim/combat';
import { ENEMIES } from '../src/data/enemies';
import { EVENTS, EVENT_BY_ID } from '../src/data/events';
import { ELITES } from '../src/data/elites';
import { PARTITURE } from '../src/data/partiture';
import { TABLES } from '../src/data/i18n';
import { T } from '../src/game/tuning';

function sandbox(): World {
  const w = new World('CONTENUTI', { mode: 'sandbox' });
  w.player.invuln = 1e9;
  return w;
}

function idle(w: World, ticks: number, inp: Partial<InputFrame> = {}): void {
  for (let i = 0; i < ticks; i++) {
    w.player.invuln = 1e9;
    w.step({ ...NO_INPUT, ...inp });
  }
}

const kill = (w: World, e: ReturnType<typeof createEnemy>) =>
  hitEnemy(w, e, { amount: 1e6, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth: 0 });

describe('Partiture', () => {
  it('si pagano col Fiato e senza Fiato non partono', () => {
    const w = sandbox();
    w.setPartitura('fortissimo');
    const e = createEnemy(w, { ...ENEMIES.basso, hp: 1000, speed: 0, range: 0 }, w.player.x + 30, w.player.y);
    w.enemies.push(e);
    w.player.fiato = 20;
    idle(w, 1, { partituraPressed: true });
    expect(e.hp).toBe(e.maxHp);
    w.player.fiato = 100;
    idle(w, 1, { partituraPressed: true });
    expect(e.hp).toBeLessThan(e.maxHp);
    expect(w.player.fiato).toBeLessThan(100);
  });

  it('Unisono: le Voci ti seguono quasi senza ritardo e ogni colpo diventa un Accordo', () => {
    const w = sandbox();
    w.setPartitura('unisono');
    const e = createEnemy(w, { ...ENEMIES.basso, hp: 1e6, speed: 0, range: 0 }, w.player.x + 18, w.player.y);
    w.enemies.push(e);
    w.player.fiato = 100;
    idle(w, 1, { partituraPressed: true });
    idle(w, 60, { aimX: 1, aimY: 0, attackHeld: true });
    expect(Math.hypot(w.voices[0].x - w.player.x, w.voices[0].y - w.player.y)).toBeLessThan(6);
    expect(w.chords).toBeGreaterThanOrEqual(2);
  });

  it('Coda: una Voce in più per otto battiti', () => {
    const w = sandbox();
    w.setPartitura('coda');
    w.player.fiato = 100;
    idle(w, 1, { partituraPressed: true });
    expect(w.voices.length).toBe(2);
    idle(w, T.beatTicks * 8 + 2);
    expect(w.voices.length).toBe(1);
  });
});

describe('élite', () => {
  it('hanno più vita e il Gemello si divide alla morte', () => {
    const w = sandbox();
    const e = createEnemy(w, ENEMIES.sordina, 100, 100, 0, 0, 'gemello');
    w.enemies.push(e);
    expect(e.maxHp).toBeGreaterThan(ENEMIES.sordina.hp * 2);
    kill(w, e);
    expect(w.spawns.length).toBe(2);
  });

  it('l’Esplosivo lascia un’esplosione telegrafata', () => {
    const w = sandbox();
    const e = createEnemy(w, ENEMIES.sordina, 100, 100, 0, 0, 'esplosivo');
    w.enemies.push(e);
    kill(w, e);
    expect(w.hazards.length).toBe(1);
    expect(w.hazards[0].warn).toBeGreaterThanOrEqual(21);
  });

  it('il Corazzato rigenera lo scudo e il Vampiro cura gli alleati', () => {
    const w = sandbox();
    const armored = createEnemy(w, { ...ENEMIES.basso, speed: 0, range: 0 }, 100, 100, 0, 0, 'corazzato');
    const vamp = createEnemy(w, { ...ENEMIES.basso, speed: 0, range: 0 }, 300, 100, 0, 0, 'vampiro');
    const ally = createEnemy(w, { ...ENEMIES.basso, speed: 0, range: 0 }, 330, 100);
    w.enemies.push(armored, vamp, ally);
    ally.hp = ally.maxHp / 2;
    idle(w, 310);
    expect(armored.shield).toBeGreaterThan(0);
    expect(ally.hp).toBeGreaterThan(ally.maxHp / 2);
  });

  it('ci sono stanze élite e i loro nemici hanno un affisso', () => {
    let found = false;
    for (let s = 0; s < 40 && !found; s++) {
      const w = new World(`ELITE${s}`);
      const node = w.map.nodes.find((n) => n.elite);
      if (!node) continue;
      found = true;
      w.enterNode(node);
      expect(w.roomWaves[0].some((en) => en.elite !== null)).toBe(true);
    }
    expect(found).toBe(true);
  });
});

describe('eventi', () => {
  it('ogni opzione di ogni evento si può scegliere senza errori', () => {
    for (const ev of EVENTS) {
      ev.options.forEach((_, i) => {
        const w = new World(`EVENTO-${ev.id}-${i}`);
        w.notes = 200;
        w.addRelic('colofonia');
        w.addRelic('ancora');
        w.event = EVENT_BY_ID[ev.id];
        w.phase = 'event';
        w.step({ ...NO_INPUT, choose: i });
        expect(['room', 'choice']).toContain(w.phase);
        expect(w.offerLog.some((l) => l === `event:${ev.id}:${ev.options[i].id}`)).toBe(true);
      });
    }
  });

  it('le opzioni che non puoi pagare restano chiuse', () => {
    const w = new World('POVERO');
    w.notes = 0;
    w.event = EVENT_BY_ID.scommessa;
    w.phase = 'event';
    w.step({ ...NO_INPUT, choose: 0 });
    expect(w.phase).toBe('event');
  });

  it('lo specchio nero chiede di combattere e paga a stanza libera', () => {
    const w = new World('SPECCHIO');
    w.event = EVENT_BY_ID.specchio_nero;
    w.phase = 'event';
    w.step({ ...NO_INPUT, choose: 0 });
    expect(w.cleared).toBe(false);
    const before = w.relics.length;
    for (let i = 0; i < 80; i++) w.step(NO_INPUT);
    w.debugClearRoom();
    for (let i = 0; i < 5; i++) w.step(NO_INPUT);
    expect(w.relics.length).toBeGreaterThan(before);
  });
});

describe('stanze segrete', () => {
  it('a stanza libera la crepa si apre e porta nella stanza segreta, con una ricompensa', () => {
    let found = false;
    for (let s = 0; s < 40 && !found; s++) {
      const w = new World(`SEGRETA${s}`);
      const host = w.map.nodes.find((n) => n.secretId >= 0);
      if (!host) continue;
      found = true;
      w.enterNode(host);
      w.debugClearRoom();
      idle(w, 3);
      const c = w.crack!;
      w.player.x = c.x - c.side * 10;
      w.player.y = c.y;
      idle(w, 1, { interactPressed: true });
      expect(c.open).toBe(true);
      idle(w, 30, { moveX: c.side });
      expect(w.node.kind).toBe('secret');
      expect(w.pickups.some((p) => p.kind === 'relic')).toBe(true);
    }
    expect(found).toBe(true);
  });
});

describe('dati del quarto blocco', () => {
  it('8 Partiture, 6 affissi élite, 10 eventi, con i testi in entrambe le lingue', () => {
    expect(PARTITURE.length).toBe(8);
    expect(ELITES.length).toBe(6);
    expect(EVENTS.length).toBe(10);
    for (const lang of Object.values(TABLES)) {
      for (const p of PARTITURE) {
        expect(lang[`partitura.${p.id}.name`], p.id).toBeTruthy();
        expect(lang[`hud.partitura.${p.id}`], p.id).toBeTruthy();
      }
      for (const e of ELITES) expect(lang[`hud.elite.${e.id}`], e.id).toBeTruthy();
      for (const ev of EVENTS) {
        expect(lang[`event.${ev.id}.title`], ev.id).toBeTruthy();
        for (const o of ev.options) expect(lang[`event.${ev.id}.${o.id}`], `${ev.id}.${o.id}`).toBeTruthy();
        expect(ev.options.some((o) => !o.cost), `${ev.id} senza opzione gratuita`).toBe(true);
      }
    }
  });
});

describe("Canneto d'Ottone", () => {
  function canneto(seed = 'CANNETO'): World {
    const w = new World(seed, { biome: 1 });
    w.player.invuln = 1e9;
    return w;
  }

  it('le canne sparano esattamente sul battito e colpiscono anche i nemici', () => {
    const w = canneto();
    expect(w.biome.id).toBe('canneto');
    expect(w.organs.length).toBeGreaterThan(0);
    const o = w.organs[0];
    expect(o.nextFire % T.beatTicks).toBe(0);
    // Un nemico sulla linea di tiro, nessun altro.
    w.enemies.length = 0;
    w.roomWaves = [];
    w.roomWaveIdx = 0;
    const target = createEnemy(w, ENEMIES.tuba, o.x + 40, o.y);
    w.enemies.push(target);
    o.pattern = 'croce';
    o.salvo = 0;
    const fireAt = o.nextFire;
    let firedTick = -1;
    for (let guard = 0; w.tick <= fireAt + 60 && guard < 2000; guard++) {
      w.hitstop = 0;
      w.step(NO_INPUT);
      if (firedTick < 0 && w.events.some((e) => e.type === 'organ')) firedTick = w.tick;
      w.events.length = 0;
      target.x = o.x + 40;
      target.y = o.y;
    }
    expect(firedTick).toBe(fireAt);
    expect(target.hp).toBeLessThan(target.maxHp);
  });

  it('uno scatto vicino alla canna in carica la accorda: la salva diventa tua', () => {
    const w = canneto('ACCORDA');
    const o = w.organs[0];
    for (let g = 0; o.nextFire - w.tick > T.beatTicks / 2 && g < 2000; g++) {
      w.hitstop = 0;
      w.step(NO_INPUT);
    }
    w.player.x = w.player.px = o.x + 14;
    w.player.y = w.player.py = o.y + 6;
    w.player.dashCd = 0;
    w.player.state = 'free';
    let tuned = false;
    for (let i = 0; i < 4 && !tuned; i++) {
      w.step({ ...NO_INPUT, dashPressed: true, moveX: -1, moveY: 0 });
      tuned = o.tuned || w.events.some((e) => e.type === 'tune');
      w.events.length = 0;
    }
    expect(tuned, 'accordata').toBe(true);
    const fireAt = o.nextFire;
    for (let g = 0; w.tick < fireAt && g < 2000; g++) {
      w.hitstop = 0;
      w.step(NO_INPUT);
    }
    const shots = w.projectiles.filter((p) => p.kind === 'wave' && !p.dead);
    expect(shots.length).toBeGreaterThan(0);
    expect(shots.filter((p) => !p.friendly).length, 'salve ostili').toBe(0);
  });

  it('gli ottoni attaccano a tempo: il telegrafo finisce su un battito', () => {
    const w = new World('OTTONI', { mode: 'sandbox', biome: 1 });
    w.player.invuln = 1e9;
    const e = createEnemy(w, ENEMIES.tromba, w.player.x + 40, w.player.y);
    w.enemies.push(e);
    let start = -1;
    for (let i = 0; i < 400 && start < 0; i++) {
      w.step(NO_INPUT);
      if (e.state === 'windup' && e.t === 1) start = w.tick;
    }
    expect(start).toBeGreaterThan(0);
    expect((start - 1 + ENEMIES.tromba.windup) % T.beatTicks).toBe(0);
  });
});

describe('Biblioteca Muta', () => {
  function lib(seed = 'BIBLIO'): World {
    const w = new World(seed, { mode: 'sandbox', biome: 2 });
    w.player.invuln = 1e9;
    return w;
  }
  const swing = { ...NO_INPUT, attackPressed: true, attackHeld: true, aimX: 1, aimY: 0 };

  it('nel silenzio la Voce ti segue ma non colpisce', () => {
    const run = (silenced: boolean) => {
      const w = lib();
      if (silenced) w.silences.push({ x: w.player.x, y: w.player.y, r: 400, period: 0, offset: 0, from: 0, until: Infinity });
      const e = createEnemy(w, ENEMIES.tomo, w.player.x + 20, w.player.y);
      e.hp = e.maxHp = 1e6;
      w.enemies.push(e);
      for (let i = 0; i < 400; i++) {
        w.hitstop = 0;
        w.step(i % 40 < 3 ? swing : NO_INPUT);
        e.x = w.player.x + 20;
        e.y = w.player.y;
      }
      return { voiceHit: e.lastHit[1] > 0, muted: w.voices[0].muted, chords: w.chords };
    };
    const loud = run(false);
    const quiet = run(true);
    expect(loud.voiceHit).toBe(true);
    expect(quiet.voiceHit).toBe(false);
    expect(quiet.muted).toBe(true);
    expect(quiet.chords).toBe(0);
  });

  it('il copista ruba la Voce più vicina e la restituisce quando muore', () => {
    const w = lib('LADRO');
    for (let i = 0; i < 200; i++) w.step(i % 30 < 2 ? swing : NO_INPUT);
    expect(w.voices[0].active).toBe(true);
    const v = w.voices[0];
    const thief = createEnemy(w, ENEMIES.copista, v.x + 30, v.y);
    w.enemies.push(thief);
    let stolen = false;
    for (let i = 0; i < 600 && !stolen; i++) {
      w.step(NO_INPUT);
      stolen = thief.stolen === 0;
    }
    expect(stolen).toBe(true);
    expect(w.voices[0].stolenBy).toBe(thief.id);
    w.step(NO_INPUT);
    expect(w.voices[0].active).toBe(false);
    hitEnemy(w, thief, { amount: 9999, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth: 9 });
    expect(w.voices[0].stolenBy).toBe(0);
    w.step(NO_INPUT);
    expect(w.voices[0].active).toBe(true);
  });

  it('con Gesto muto e la Voce rubata o spenta i tuoi colpi tornano a ferire (nessuno stallo)', () => {
    const w = lib('MUTO');
    w.addRelic('gesto_muto', w.player.x, w.player.y);
    for (let i = 0; i < 200; i++) w.step(NO_INPUT);
    const e = createEnemy(w, ENEMIES.tomo, w.player.x + 30, w.player.y);
    w.enemies.push(e);
    const hit = () => {
      const hp0 = e.hp;
      hitEnemy(w, e, { amount: 10, src: -1, dx: 1, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'weapon', depth: 0 });
      return hp0 - e.hp;
    };
    expect(hit()).toBe(0);
    w.voices[0].stolenBy = 999;
    expect(hit()).toBeGreaterThan(0);
    w.voices[0].stolenBy = 0;
    w.voices[0].muted = true;
    expect(hit()).toBeGreaterThan(0);
    w.voices[0].muted = false;
    w.voices.length = 0;
    expect(hit()).toBeGreaterThan(0);
  });

  it('le zone intermittenti si accendono e spengono a battiti; le aure seguono il nemico', () => {
    const w = lib('ZONE');
    const z = { x: 100, y: 100, r: 30, period: 2, offset: 0, from: 0, until: Infinity };
    w.silences = [z];
    const states = new Set<boolean>();
    for (let i = 0; i < T.beatTicks * 5; i++) {
      w.step(NO_INPUT);
      states.add(w.isSilenced(100, 100));
    }
    expect(states.size).toBe(2);
    const c = createEnemy(w, ENEMIES.censore, 300, 200);
    w.enemies.push(c);
    expect(w.isSilenced(300 + 30, 200)).toBe(true);
    expect(w.isSilenced(300 + 80, 200)).toBe(false);
  });

  it('la Biblioteca ha 12 nemici, ladri compresi, e zone di silenzio in ogni stanza', async () => {
    const { BIOMES } = await import('../src/data/biomes');
    const { ROOMS } = await import('../src/data/rooms');
    const b = BIOMES.find((x) => x.id === 'biblioteca')!;
    expect(b.enemies.length).toBe(12);
    expect(b.enemies.filter((id) => ENEMIES[id].ai === 'thief').length).toBeGreaterThanOrEqual(2);
    for (const id of [...b.rooms, b.bossRoom]) expect(ROOMS[id].silence?.length ?? 0, id).toBeGreaterThan(0);
  });
});

describe('Campanile Rovesciato e area finale', () => {
  function bell(seed = 'CAMPANILE'): World {
    const w = new World(seed, { mode: 'sandbox', biome: 3 });
    w.player.invuln = 0;
    return w;
  }

  it("un rintocco ferisce chi resta sull'anello, lo scatto lo attraversa e colpisce i nemici", async () => {
    const { addToll } = await import('../src/game/sim/environment');
    const hit = (dash: boolean) => {
      const w = bell();
      w.player.x = w.player.px = 240;
      w.player.y = w.player.py = 200;
      const e = createEnemy(w, ENEMIES.batacchio, 240, 100);
      w.enemies.push(e);
      addToll(w, 240, 138, 20);
      const hp0 = w.player.hp;
      for (let i = 0; i < 60; i++) {
        w.hitstop = 0;
        if (dash) {
          w.player.state = 'dash';
          w.player.invuln = 0;
        }
        w.step(NO_INPUT);
        w.player.x = 240;
        w.player.y = 200;
      }
      return { lost: hp0 - w.player.hp, enemyHurt: e.hp < e.maxHp };
    };
    const stay = hit(false);
    const dashing = hit(true);
    expect(stay.lost).toBeGreaterThan(0);
    expect(dashing.lost).toBe(0);
    expect(stay.enemyHurt).toBe(true);
  });

  it("le buche si aprono dopo l'avviso e respingono chi non scatta", async () => {
    const { PIT_WARN } = await import('../src/game/sim/environment');
    const w = bell('BUCHE');
    w.player.invuln = 1e9;
    w.pits.push({ x: 240, y: 138, r: 20, opensAt: w.tick + PIT_WARN });
    for (let i = 0; i < PIT_WARN + 2; i++) w.step(NO_INPUT);
    w.player.x = w.player.px = 240;
    w.player.y = w.player.py = 140;
    w.player.state = 'free';
    w.step({ ...NO_INPUT, moveX: 0.01 });
    expect(Math.hypot(w.player.x - 240, w.player.y - 138)).toBeGreaterThanOrEqual(20);
  });

  it('il conto alla rovescia: pulita in tempo dà un premio in più, scaduto suona tre rintocchi', () => {
    const w = new World('QUADRANTE', { biome: 3 });
    w.player.invuln = 1e9;
    const node = w.map.nodes.find((n) => n.template === 'quadrante') ?? { ...w.map.layers[1][0], template: 'quadrante', kind: 'combat' as const };
    w.enterNode(node);
    expect(w.countdown).toBe(45 * 60);
    w.countdown = 2;
    let tolls = 0;
    for (let i = 0; i < 140; i++) {
      w.hitstop = 0;
      w.step(NO_INPUT);
      tolls += w.events.filter((e) => e.type === 'toll').length;
      w.events.length = 0;
    }
    expect(tolls).toBeGreaterThanOrEqual(3);
    const w2 = new World('QUADRANTE', { biome: 3 });
    w2.enterNode(node);
    w2.debugClearRoom();
    for (let i = 0; i < 5; i++) w2.step(NO_INPUT);
    expect(w2.offerLog).toContain('countdown');
  });

  it('il Silenzio ha tre fasi e chiude la run', () => {
    const w = new World('FINALE', { biome: 4 });
    const boss = w.map.layers[w.map.layers.length - 1][0];
    expect(boss.boss).toBe('silenzio');
    w.enterNode(boss);
    const e = w.enemies.find((x) => x.boss)!;
    expect(e.boss!.id).toBe('silenzio');
    hitEnemy(w, e, { amount: e.maxHp * 2, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth: 9 });
    for (let i = 0; i < 200; i++) w.step(NO_INPUT);
    expect(w.phase).toBe('victory');
  });

  it('ogni bioma ha 12 nemici, 3 boss e 2 mini-boss; il finale ha il suo boss', async () => {
    const { BIOMES } = await import('../src/data/biomes');
    for (const b of BIOMES.filter((x) => !x.final)) {
      expect(b.enemies.length, b.id).toBe(12);
      expect(b.bosses.length, b.id).toBe(3);
      expect(b.minibosses.length, b.id).toBe(2);
    }
    const all = new Set(BIOMES.filter((x) => !x.final).flatMap((b) => b.enemies));
    expect(all.size).toBe(48);
  });
});
