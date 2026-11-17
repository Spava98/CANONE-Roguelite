import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { createEnemy } from '../src/game/sim/enemies';
import { healPlayer } from '../src/game/sim/combat';
import { ENEMIES, ENEMY_LIST } from '../src/data/enemies';
import { BOSSES } from '../src/data/bosses';
import { TABLES } from '../src/data/i18n';
import { HEAT_MAX, HEAT_MODS, MIN_WINDUP_TICKS, applyHeat, baseRules, clampHeat, heatLevel } from '../src/data/contrappunto';
import { applyRun, migrate, newProfile } from '../src/meta/profile';
import { AGGRESSIVE, botInput } from '../src/tools/bot';
import { NO_INPUT } from '../src/game/sim/types';
import { LORE } from '../src/data/lore';
import { CONVERSATIONS } from '../src/data/dialogue';
import { CHALLENGE_POOL, challengeScore, checkResultCode, dailyChallenge, dailyId, resultCode, weekId, weeklyChallenge } from '../src/meta/challenges';
import { MUTATORS, mutatorRules } from '../src/data/mutators';
import { POOL_UNLOCKS, decodeRun, encodeRun, isRanked, poolOf, type RunConfig } from '../src/meta/runcode';

/** Contrappunto massimo: tutti i modificatori al grado più alto. */
const MAX_HEAT = Object.fromEntries(HEAT_MODS.map((m) => [m.id, m.ranks]));

function play(w: World, ticks: number): void {
  for (let i = 0; i < ticks && w.phase !== 'dead' && w.phase !== 'victory'; i++) {
    w.step(botInput(w, AGGRESSIVE));
    w.events.length = 0;
  }
}

describe('Contrappunto', () => {
  it('16 modificatori, 64 gradi, testi in entrambe le lingue', () => {
    expect(HEAT_MODS).toHaveLength(16);
    expect(HEAT_MAX).toBe(64);
    expect(new Set(HEAT_MODS.map((m) => m.id)).size).toBe(16);
    for (const lang of Object.values(TABLES)) {
      for (const m of HEAT_MODS) {
        expect(lang[`heat.${m.id}.name`], m.id).toBeTruthy();
        expect(lang[`heat.${m.id}.desc`], m.id).toContain('{n}');
      }
    }
  });

  it('i gradi si sommano, si tagliano al massimo e ignorano gli id sconosciuti', () => {
    expect(clampHeat({ corazza: 9, ignoto: 3, ferocia: -1, fretta: 2.7 })).toEqual({ corazza: 5, fretta: 2 });
    expect(heatLevel(MAX_HEAT)).toBe(64);
    const r = applyHeat(baseRules(), { corazza: 2, cronometro: 3 });
    expect(r.enemyHp).toBeCloseTo(1.3);
    expect(r.countdown).toBe(60);
  });

  it('grado 0 non cambia la run: stesso registro delle offerte di una run senza Contrappunto', () => {
    const a = new World('GRADOZERO', { weapon: 'arco' });
    const b = new World('GRADOZERO', { weapon: 'arco', heat: {} });
    play(a, 9000);
    play(b, 9000);
    expect(b.offerLog).toEqual(a.offerLog);
    expect(b.player.hp).toBe(a.player.hp);
  });

  it('una run con Contrappunto è riproducibile', () => {
    const heat = { corazza: 3, folla: 2, cronometro: 2, silenzio: 1, usura: 2 };
    const a = new World('CALDO', { weapon: 'campane', heat });
    const b = new World('CALDO', { weapon: 'campane', heat });
    play(a, 12000);
    play(b, 12000);
    expect(b.offerLog).toEqual(a.offerLog);
    expect(b.tick).toBe(a.tick);
  });

  it('vita, danno, velocità, cure e prezzi seguono i gradi', () => {
    const base = new World('REGOLE', { mode: 'sandbox' });
    const hot = new World('REGOLE', { mode: 'sandbox', heat: { corazza: 5, fretta: 4, fragilita: 5, digiuno: 4, boss: 3 } });
    const def = ENEMIES[ENEMY_LIST[0].id];
    const e0 = createEnemy(base, def, 100, 100, 0);
    const e1 = createEnemy(hot, def, 100, 100, 0);
    expect(e1.maxHp).toBe(Math.round(def.hp * 1.75));
    expect(e1.def.speed).toBeCloseTo(e0.def.speed * 1.32);
    expect(e1.def).not.toBe(def);
    const boss = BOSSES.organaro.enemy;
    expect(createEnemy(hot, boss, 100, 100, 0).maxHp).toBe(Math.round(createEnemy(base, boss, 100, 100, 0).maxHp * 1.6));
    expect(hot.player.maxHp).toBe(Math.round(base.player.maxHp * 0.6));
    hot.player.hp = 10;
    base.player.hp = 10;
    hot.player.maxHp = base.player.maxHp = 200;
    // Cura ridotta del 60%.
    healPlayer(hot, 50);
    healPlayer(base, 50);
    expect(hot.player.hp - 10).toBe(20);
    expect(base.player.hp - 10).toBe(50);
  });

  it('i telegrafi non scendono mai sotto i 350 ms e gli attacchi a tempo restano sul battito', () => {
    const w = new World('TELEGRAFI', { mode: 'sandbox', heat: { telegrafi: 4 } });
    for (const def of ENEMY_LIST) {
      const e = createEnemy(w, def, 100, 100, 0);
      if (def.onBeat) expect(e.def.windup, def.id).toBe(def.windup);
      else expect(e.def.windup, def.id).toBeGreaterThanOrEqual(Math.min(def.windup, MIN_WINDUP_TICKS));
      if (!def.onBeat && def.windup >= 40) expect(e.def.windup, def.id).toBeLessThan(def.windup);
    }
  });

  it('Cronometro e Silenzio crescente arrivano nelle stanze di combattimento', () => {
    const w = new World('CRONO', { heat: { cronometro: 4, silenzio: 2 } });
    let seen = false;
    for (let i = 0; i < 20000 && !seen && w.phase !== 'dead'; i++) {
      w.step(botInput(w, AGGRESSIVE));
      w.events.length = 0;
      if (w.node.kind === 'combat' && !w.cleared) {
        expect(w.countdownMax).toBeLessThanOrEqual(45 * 60);
        expect(w.countdownMax).toBeGreaterThan(0);
        expect(w.silences.filter((s) => s.r === 38).length).toBe(2);
        seen = true;
      }
    }
    expect(seen).toBe(true);
  });

  it('il profilo registra il record per Strumento e premia le nuove soglie', () => {
    let p = newProfile();
    const w = new World('RECORD', { weapon: 'arco', heat: { corazza: 2, ferocia: 2 } });
    const won = w.runResult('victory');
    expect(won.heat).toBe(4);
    const first = applyRun(p, won);
    expect(first.heatRecord).toBe(4);
    expect(first.profile.heatBest.arco).toBe(4);
    p = first.profile;
    const again = applyRun(p, won);
    expect(again.heatRecord).toBe(0);
    expect(first.echi).toBeGreaterThan(again.echi);
    // Più Contrappunto, più Echi a parità di run.
    const cold = new World('RECORD', { weapon: 'arco' }).runResult('dead');
    const hot = new World('RECORD', { weapon: 'arco', heat: MAX_HEAT }).runResult('dead');
    expect(applyRun(newProfile(), { ...hot, roomsCleared: 20 }).echi).toBe(Math.round(40 * (1 + 0.03 * 64)));
    expect(applyRun(newProfile(), { ...cold, roomsCleared: 20 }).echi).toBe(40);
  });

  it('migra un profilo v2: le vittorie già fatte valgono come record di grado 0', () => {
    const v2 = {
      version: 2, runs: 3, wins: 1,
      history: [{ seed: 'A', weapon: 'metronomo', character: 'corifea', outcome: 'victory', biome: 4, rooms: 30, ticks: 1, echi: 100, killedBy: null }],
    };
    const p = migrate(v2);
    expect(p.version).toBe(3);
    expect(p.heat).toEqual({});
    expect(p.heatBest).toEqual({ metronomo: 0 });
  });
});

describe('codici seed', () => {
  const cfg: RunConfig = {
    seed: 'K7QX2P', character: 'organista', weapon: 'campane', arrangement: 'campane_carillon',
    heat: { corazza: 2, cronometro: 3, telegrafi: 4 }, pool: ['relics_ottone', 'boons_duetti', 'power_hp_1', 'start_notes'],
  };

  it('andata e ritorno: il codice contiene tutta la configurazione', () => {
    const code = encodeRun(cfg);
    expect(code).toMatch(/^C1-K7QX2P-/);
    expect(code.length).toBeLessThan(48);
    expect(decodeRun(code)).toEqual(cfg);
    expect(decodeRun(` ${code.toLowerCase()} `)).toEqual(cfg);
    const all = { ...cfg, pool: [...POOL_UNLOCKS], heat: Object.fromEntries(HEAT_MODS.map((m) => [m.id, m.ranks])) };
    expect(decodeRun(encodeRun(all))).toEqual(all);
  });

  it('un codice rovinato non passa', () => {
    const code = encodeRun(cfg);
    expect(decodeRun(code.replace('K7QX2P', 'K7QX2Q'))).toBeNull();
    expect(decodeRun(code.slice(0, -1))).toBeNull();
    expect(decodeRun('CIAO')).toBeNull();
  });

  it('il codice riproduce la run: stesse stanze, stesse offerte', () => {
    const make = (c: RunConfig) => new World(c.seed, { weapon: c.weapon, character: c.character, arrangement: c.arrangement, heat: c.heat, unlocks: c.pool });
    const a = make(cfg);
    const b = make(decodeRun(encodeRun(cfg))!);
    play(a, 15000);
    play(b, 15000);
    expect(a.offerLog.length).toBeGreaterThan(5);
    expect(b.offerLog).toEqual(a.offerLog);
    expect(b.notes).toBe(a.notes);
  });

  it('fuori classifica se usa contenuti non tuoi; niente Echi né record', () => {
    expect(isRanked(cfg, ['char_organista', 'arr_campane_carillon', ...cfg.pool], true)).toBe(true);
    expect(isRanked(cfg, ['char_organista', ...cfg.pool], true)).toBe(false);
    expect(isRanked(cfg, ['char_organista', 'arr_campane_carillon', ...cfg.pool], false)).toBe(false);
    expect(poolOf(['char_muta', 'relics_ottone', 'power_dash'])).toEqual(['relics_ottone', 'power_dash']);
    const w = new World('X', { weapon: 'arco', heat: { corazza: 3 } });
    const r = applyRun(newProfile(), { ...w.runResult('victory'), ranked: false });
    expect(r.echi).toBe(0);
    expect(r.heatRecord).toBe(0);
    expect(r.profile.heatBest).toEqual({});
  });
});

describe('sfide giornaliere e settimanali', () => {
  const makeWorld = (c: RunConfig) =>
    new World(c.seed, { weapon: c.weapon, character: c.character, arrangement: c.arrangement, heat: c.heat, unlocks: c.pool, rules: mutatorRules(c.mutator) });

  it('id dal calendario UTC e dalla settimana ISO', () => {
    expect(dailyId(new Date(Date.UTC(2026, 10, 17, 23, 59)))).toBe('D20261117');
    expect(weekId(new Date(Date.UTC(2026, 10, 17)))).toBe('W2026W47');
    expect(weekId(new Date(Date.UTC(2026, 0, 1)))).toBe('W2026W01');
    // Il 1° gennaio 2027 è venerdì: appartiene all'ultima settimana del 2026.
    expect(weekId(new Date(Date.UTC(2027, 0, 1)))).toBe('W2026W53');
    expect(weekId(new Date(Date.UTC(2026, 11, 28)))).toBe('W2026W53');
  });

  it('la giornaliera è identica per chiunque: dipende solo dalla data', () => {
    const day = new Date(Date.UTC(2026, 10, 17, 8));
    const evening = new Date(Date.UTC(2026, 10, 17, 22));
    expect(dailyChallenge(day)).toEqual(dailyChallenge(evening));
    expect(dailyChallenge(day).cfg).not.toEqual(dailyChallenge(new Date(Date.UTC(2026, 10, 18))).cfg);
    const c = dailyChallenge(day).cfg;
    expect(c.pool).toEqual(CHALLENGE_POOL);
    expect(c.pool.some((u) => u.startsWith('power') || u === 'start_notes')).toBe(false);
    expect(heatLevel(c.heat)).toBe(4);
    // Due "browser": due mondi creati da zero, stesso registro delle offerte.
    const a = makeWorld(c);
    const b = makeWorld(dailyChallenge(evening).cfg);
    play(a, 12000);
    play(b, 12000);
    expect(b.offerLog).toEqual(a.offerLog);
  });

  it('la settimanale ha un mutatore e il codice lo conserva', () => {
    const w = weeklyChallenge(new Date(Date.UTC(2026, 10, 17)));
    expect(w.cfg.mutator).toBeTruthy();
    expect(decodeRun(encodeRun(w.cfg))).toEqual(w.cfg);
    const world = makeWorld(w.cfg);
    play(world, 600);
    expect(world.tick).toBeGreaterThan(0);
  });

  it('ogni mutatore ha i testi e cambia le regole', () => {
    expect(MUTATORS).toHaveLength(8);
    for (const m of MUTATORS) {
      for (const lang of Object.values(TABLES)) {
        expect(lang[`mutator.${m.id}.name`], m.id).toBeTruthy();
        expect(lang[`mutator.${m.id}.desc`], m.id).toBeTruthy();
      }
      expect(mutatorRules(m.id), m.id).not.toEqual(baseRules());
    }
    expect(new World('M', { rules: mutatorRules('coro_doppio') }).voices.length).toBe(new World('M').voices.length + 2);
    expect(new World('M', { rules: mutatorRules('borsa_piena') }).notes).toBe(new World('M').notes + 150);
  });

  it('giornaliera: conta il primo tentativo; settimanale: il migliore', () => {
    const d = dailyChallenge(new Date(Date.UTC(2026, 10, 17)));
    const w = makeWorld(d.cfg);
    const base = w.runResult('dead');
    const first = applyRun(newProfile(), { ...base, roomsCleared: 5, challenge: { kind: 'daily', id: d.id } });
    expect(first.official).toBe(true);
    expect(first.score).toBe(challengeScore({ ...base, roomsCleared: 5 }));
    const second = applyRun(first.profile, { ...base, roomsCleared: 9, challenge: { kind: 'daily', id: d.id } });
    expect(second.official).toBe(false);
    expect(second.profile.challenges.daily[d.id].score).toBe(first.score);
    expect(second.profile.challenges.daily[d.id].best).toBe(second.score);
    expect(second.profile.challenges.daily[d.id].attempts).toBe(2);
    // Le sfide non toccano i record di Contrappunto.
    expect(applyRun(newProfile(), { ...w.runResult('victory'), challenge: { kind: 'daily', id: d.id } }).profile.heatBest).toEqual({});
    const wk = { kind: 'weekly' as const, id: 'W2026W47' };
    const a = applyRun(newProfile(), { ...base, roomsCleared: 3, challenge: wk });
    const b = applyRun(a.profile, { ...base, roomsCleared: 8, challenge: wk });
    expect(b.best).toBe(true);
    expect(b.profile.challenges.weekly[wk.id].score).toBe(b.score);
  });

  it('il codice-risultato si verifica', () => {
    const code = resultCode('D20261117', 4520, 'victory');
    expect(code).toMatch(/^D20261117-4520-V-[0-9A-Z]{2}$/);
    expect(checkResultCode(code)).toBe(true);
    expect(checkResultCode(code.replace('4520', '9520'))).toBe(false);
  });
});

describe('endless: Da capo', () => {
  function winAndLoop(seed: string): World {
    const w = new World(seed, { weapon: 'metronomo', heat: { corazza: 1 } });
    play(w, 3000);
    w.phase = 'victory';
    w.firstWinTicks = w.tick;
    w.startLoop();
    return w;
  }

  it('ricomincia dalla Navata con la build, più in profondità e con 4 gradi in più', () => {
    const w = new World('ENDLESS', { weapon: 'metronomo', heat: { corazza: 1 } });
    play(w, 3000);
    const relics = w.relics.slice();
    const firstMap = w.map.layers.map((l) => l.map((n) => `${n.kind}:${n.template}`).join(',')).join('|');
    w.phase = 'victory';
    w.firstWinTicks = w.tick;
    w.biomeIndex = 4;
    w.startLoop();
    expect(w.loop).toBe(1);
    expect(w.phase).toBe('room');
    expect(w.biomeIndex).toBe(0);
    expect(w.relics).toEqual(relics);
    expect(w.depth).toBeGreaterThanOrEqual(20);
    expect(w.heatLevel).toBe(5);
    expect(w.chosenHeatLevel).toBe(1);
    expect(w.map.layers.map((l) => l.map((n) => `${n.kind}:${n.template}`).join(',')).join('|')).not.toBe(firstMap);
    // Fuori dalla vittoria non si ricomincia.
    w.startLoop();
    expect(w.loop).toBe(1);
  });

  it('i giri sono deterministici', () => {
    const a = winAndLoop('GIRI');
    const b = winAndLoop('GIRI');
    expect(b.heat).toEqual(a.heat);
    play(a, 6000);
    play(b, 6000);
    expect(b.offerLog).toEqual(a.offerLog);
  });

  it('una morte nell endless resta una vittoria, con i giri nel profilo e negli Echi', () => {
    const w = winAndLoop('FINE');
    const r = w.runResult('dead');
    expect(r.outcome).toBe('victory');
    expect(r.loops).toBe(1);
    expect(r.biomeIndex).toBe(4);
    expect(r.ticks).toBe(w.firstWinTicks);
    const res = applyRun(newProfile(), r);
    expect(res.profile.bestLoop).toBe(1);
    expect(res.profile.wins).toBe(1);
    const noLoop = applyRun(newProfile(), { ...r, loops: 0 });
    expect(res.echi).toBeGreaterThan(noLoop.echi);
  });
});

describe('finale vero', () => {
  /** Porta il mondo nella stanza del Silenzio. */
  function atSilence(trueFinal: boolean): World {
    const w = new World('FINALE', { biome: 4, trueFinal });
    const bossNode = w.map.layers[w.map.layers.length - 1][0];
    (w as unknown as { enterNode(n: unknown): void }).enterNode(bossNode);
    expect(w.boss?.def.id).toBe('silenzio');
    return w;
  }
  function idle(w: World, n: number): void {
    for (let i = 0; i < n; i++) {
      w.player.invuln = 99;
      w.step(NO_INPUT);
      w.events.length = 0;
    }
  }

  it('senza le quattro vittorie il Silenzio chiude la run', () => {
    const w = atSilence(false);
    w.onBossDeath(w.boss!);
    idle(w, 130);
    expect(w.phase).toBe('victory');
    expect(w.trueEnding).toBe(false);
  });

  it('con il finale vero, dopo il Silenzio arriva la Prima Voce; battuta lei, la run è vinta', () => {
    const w = atSilence(true);
    w.boss!.dead = true;
    w.onBossDeath(w.boss!);
    idle(w, 180);
    expect(w.phase).toBe('room');
    expect(w.boss?.def.id).toBe('prima_voce');
    expect(w.cleared).toBe(false);
    w.boss!.dead = true;
    w.onBossDeath(w.boss!);
    idle(w, 130);
    expect(w.phase).toBe('victory');
    expect(w.trueEnding).toBe(true);
    const r = w.runResult('victory');
    expect(r.trueEnding).toBe(true);
    const res = applyRun(newProfile(), r);
    expect(res.endings).toEqual(['primo', 'vero']);
    expect(applyRun(res.profile, r).endings).toEqual([]);
  });

  it('epiloghi, frammenti e dialoghi del finale hanno i testi', () => {
    const lines: Record<string, number> = { primo: 3, vero: 4, alto: 2 };
    for (const lang of Object.values(TABLES)) {
      for (const [id, n] of Object.entries(lines)) {
        expect(lang[`epilogue.${id}.title`], id).toBeTruthy();
        for (let i = 1; i <= n; i++) expect(lang[`epilogue.${id}.${i}`], `${id}.${i}`).toBeTruthy();
      }
      expect(lang['boss.prima_voce']).toBeTruthy();
    }
    expect(LORE.some((l) => l.when.bossKilled === 'prima_voce')).toBe(true);
    expect(CONVERSATIONS.filter((c) => c.when?.bossKilled === 'prima_voce').length).toBeGreaterThanOrEqual(3);
  });

  it('epilogo alto: vittoria con Contrappunto 32 o più', () => {
    const heat = Object.fromEntries(HEAT_MODS.map((m) => [m.id, m.ranks]));
    const w = new World('ALTO', { heat });
    const res = applyRun(newProfile(), w.runResult('victory'));
    expect(res.endings).toEqual(['primo', 'alto']);
  });
});
