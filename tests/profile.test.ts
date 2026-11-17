import { describe, expect, it } from 'vitest';
import {
  PROFILE_VERSION, applyRun, echiFor, exportProfile, importProfile, loadProfile, migrate, newProfile, saveProfile,
  type StorageLike,
} from '../src/meta/profile';
import { World } from '../src/game/sim/world';
import { NO_INPUT } from '../src/game/sim/types';
import { createEnemy } from '../src/game/sim/enemies';
import { ENEMIES } from '../src/data/enemies';
import { HUB_NPCS, HUB_PORTAL } from '../src/data/hub';
import { CONVERSATIONS } from '../src/data/dialogue';
import { grantLore, markHeard, pickConversation } from '../src/meta/dialogue';
import { LORE } from '../src/data/lore';
import { TABLES } from '../src/data/i18n';
import { DEBUT_LADDER, RELIC_PACKS, UNLOCKS, UNLOCK_BY_ID } from '../src/data/unlocks';
import { RELICS } from '../src/data/relics';
import { buyUnlock, grantDebut, metaConfig, shopList } from '../src/meta/unlocks';
import { Rng } from '../src/engine/rng';
import { pickRelic } from '../src/game/run/inventory';
import { CHARACTERS } from '../src/data/characters';
import { CONVERSATION_BY_ID } from '../src/data/dialogue';
import { BOSSES } from '../src/data/bosses';
import { BIOMES } from '../src/data/biomes';
import { WEAPON_IDS } from '../src/data/weapons';
import { ARRANGEMENTS, arrangedWeapon } from '../src/data/arrangements';
import { AGGRESSIVE, botInput } from '../src/tools/bot';
import type { DiapasonDef, CampaneDef } from '../src/data/weapons';

function memoryStorage(): StorageLike & { data: Map<string, string> } {
  const data = new Map<string, string>();
  return { data, getItem: (k) => data.get(k) ?? null, setItem: (k, v) => void data.set(k, v) };
}

describe('profilo e salvataggi', () => {
  it('sopravvive a una ricarica: quello che salvo è quello che ricarico', () => {
    const st = memoryStorage();
    const p = newProfile(123);
    p.echi = 42;
    p.unlocks.push('arrangiamento_x');
    p.settings.lang = 'en';
    expect(saveProfile(p, st)).toBe(true);
    const q = loadProfile(st, 999);
    expect(q).toEqual(p);
  });

  it("al primo avvio eredita lo Strumento salvato da M3 e parte dall'ultima versione", () => {
    const st = memoryStorage();
    st.setItem('canone.arma', 'metronomo');
    const p = loadProfile(st, 5);
    expect(p.version).toBe(PROFILE_VERSION);
    expect(p.last.weapon).toBe('metronomo');
    expect(p.created).toBe(5);
  });

  it('migra un profilo della versione 1 completando i campi nuovi', () => {
    const v1 = { version: 1, echi: 10, runs: 3, unlocks: ['a'], seen: { relics: ['candela'] }, settings: { lang: 'en' } };
    const p = migrate(v1);
    expect(p.version).toBe(PROFILE_VERSION);
    expect(p.echi).toBe(10);
    expect(p.runs).toBe(3);
    expect(p.history).toEqual([]);
    expect(p.killedBy).toEqual({});
    expect(p.seen.relics).toEqual(['candela']);
    expect(p.seen.enemies).toEqual([]);
    expect(p.settings.lang).toBe('en');
    expect(p.settings.volume).toBeGreaterThan(0);
  });

  it('valori rovinati diventano valori sicuri; una versione futura viene rifiutata', () => {
    const p = migrate({ version: PROFILE_VERSION, echi: -5, runs: 'tante', unlocks: 'x' });
    expect(p.echi).toBe(0);
    expect(p.runs).toBe(0);
    expect(p.unlocks).toEqual([]);
    expect(() => migrate({ version: PROFILE_VERSION + 1 })).toThrow();
  });

  it('si esporta e si reimporta identico; una stringa rovinata viene rifiutata', () => {
    const p = newProfile(1);
    p.echi = 77;
    p.seen.bosses.push('organaro');
    p.history.push({ seed: 'ÀÈ', weapon: 'arco', character: 'corifea', outcome: 'dead', biome: 1, rooms: 9, ticks: 100, echi: 20, killedBy: 'tromba' });
    const s = exportProfile(p);
    expect(s.startsWith(`CANONE${PROFILE_VERSION}.`)).toBe(true);
    expect(importProfile(`  ${s}\n`)).toEqual(p);
    const broken = s.slice(0, 20) + (s[20] === 'A' ? 'B' : 'A') + s.slice(21);
    expect(() => importProfile(broken)).toThrow();
    expect(() => importProfile('ciao')).toThrow();
  });

  it('una run vera produce Echi, scoperte e chi ti ha ucciso', () => {
    const w = new World('PROFILO', { weapon: 'arco' });
    for (let i = 0; i < 300; i++) w.step(NO_INPUT);
    const e = createEnemy(w, ENEMIES.sordina, w.player.x + 20, w.player.y);
    w.enemies.push(e);
    w.player.hp = 1;
    w.player.invuln = 0;
    for (let i = 0; i < 2000 && w.phase !== 'dead'; i++) w.step(NO_INPUT);
    expect(w.phase).toBe('dead');
    const r = w.runResult('dead');
    expect(r.killedBy).toBeTruthy();
    expect(r.enemies.length).toBeGreaterThan(0);
    expect(r.biomeIds).toEqual(['navata']);
    const { profile, echi } = applyRun(newProfile(), r);
    expect(echi).toBe(echiFor(r));
    expect(echi).toBeGreaterThan(0);
    expect(profile.runs).toBe(1);
    expect(profile.deaths).toBe(1);
    expect(profile.echi).toBe(echi);
    expect(profile.killedBy[r.killedBy!]).toBe(1);
    expect(profile.weaponRuns.arco).toBe(1);
    expect(profile.history[0].seed).toBe('PROFILO');
    expect(profile.seen.enemies.length).toBe(r.enemies.length);
  });

  it('gli Echi premiano il progresso: vittoria > boss > stanze; abbandonare dimezza', () => {
    const base = { seed: 's', weapon: 'arco', character: 'corifea', biomeIds: [], ticks: 0, kills: 0, killedBy: null, enemies: [], relics: [], boons: [], events: [] };
    const few = echiFor({ ...base, outcome: 'dead', biomeIndex: 0, roomsCleared: 3, bosses: [], minibosses: [] });
    const boss = echiFor({ ...base, outcome: 'dead', biomeIndex: 1, roomsCleared: 10, bosses: ['organaro'], minibosses: ['sagrestano'] });
    const win = echiFor({ ...base, outcome: 'victory', biomeIndex: 4, roomsCleared: 36, bosses: ['a', 'b', 'c', 'd', 'e'], minibosses: ['m', 'n', 'o', 'p'] });
    const quit = echiFor({ ...base, outcome: 'abandon', biomeIndex: 1, roomsCleared: 10, bosses: ['organaro'], minibosses: ['sagrestano'] });
    expect(few).toBeLessThan(boss);
    expect(boss).toBeLessThan(win);
    expect(quit).toBeLessThan(boss);
  });
});

describe('il Sagrato e i dialoghi', () => {
  it('vicino a un personaggio E fa parlare, sul Portale fa partire la run', () => {
    const w = new World('SAGRATO', { mode: 'hub' });
    expect(w.mode).toBe('hub');
    expect(w.enemies.length).toBe(0);
    const n = HUB_NPCS.find((x) => x.id === 'liutaio')!;
    w.player.x = w.player.px = n.x + 14;
    w.player.y = w.player.py = n.y;
    w.step({ ...NO_INPUT, interactPressed: true });
    expect(w.events.some((e) => e.type === 'talk' && e.npc === 'liutaio')).toBe(true);
    w.events.length = 0;
    w.player.x = w.player.px = HUB_PORTAL.x;
    w.player.y = w.player.py = HUB_PORTAL.y + 8;
    w.step({ ...NO_INPUT, interactPressed: true });
    expect(w.events.some((e) => e.type === 'hubPortal')).toBe(true);
  });

  it('i personaggi sono solidi: non ci si passa attraverso', () => {
    const w = new World('SAGRATO', { mode: 'hub' });
    const n = HUB_NPCS[0];
    w.player.x = w.player.px = n.x;
    w.player.y = w.player.py = n.y + 30;
    for (let i = 0; i < 90; i++) w.step({ ...NO_INPUT, moveY: -1 });
    expect(Math.hypot(w.player.x - n.x, w.player.y - n.y)).toBeGreaterThan(6);
  });

  it('la presentazione si sente una volta; poi resta la battuta di riserva', () => {
    let p = newProfile();
    for (const n of HUB_NPCS) {
      const first = pickConversation(n.id, p)!;
      expect(first.id).toBe(`${n.id}_intro`);
      p = markHeard(p, first.id);
      expect(pickConversation(n.id, p)!.id).toBe(`${n.id}_idle`);
    }
  });

  it('ogni conversazione ha tutte le battute in entrambe le lingue, e ogni personaggio una battuta di riserva', () => {
    for (const c of CONVERSATIONS) {
      expect(HUB_NPCS.some((n) => n.id === c.npc), c.id).toBe(true);
      for (const lang of Object.values(TABLES)) for (let i = 1; i <= c.lines; i++) expect(lang[`dlg.${c.id}.${i}`], `${c.id}.${i}`).toBeTruthy();
    }
    for (const n of HUB_NPCS) expect(CONVERSATIONS.some((c) => c.npc === n.id && !c.once), n.id).toBe(true);
  });
});

describe('sblocchi', () => {
  const quickDeath = (seed: string) => {
    const w = new World(seed, { unlocks: [] });
    return w.runResult('dead');
  };

  it('le prime 10 run sbloccano ciascuna qualcosa di nuovo, anche morendo subito', () => {
    let p = newProfile();
    const got: string[] = [];
    for (let i = 0; i < 10; i++) {
      const r = applyRun(p, quickDeath(`DEBUTTO${i}`));
      const d = grantDebut(r.profile);
      expect(d.unlocked, `run ${i + 1}`).toBeTruthy();
      expect(got).not.toContain(d.unlocked);
      got.push(d.unlocked!);
      p = d.profile;
    }
    expect(p.runs).toBe(10);
    expect(p.unlocks.length).toBe(10);
  });

  it('la scala salta ciò che hai già comprato e non ripete', () => {
    let p = newProfile();
    p = { ...p, echi: 1000 };
    p = buyUnlock(p, DEBUT_LADDER[0])!;
    const d = grantDebut(p);
    expect(d.unlocked).toBe(DEBUT_LADDER[1]);
  });

  it('un profilo nuovo gioca con il pool di base; i pacchetti aggiungono reliquie', () => {
    const fresh = metaConfig([]);
    const packed = Object.values(RELIC_PACKS).reduce((n, [a, b]) => n + b - a, 0);
    expect(fresh.lockedRelics.size).toBe(packed);
    expect(packed).toBe(60);
    expect(fresh.duets).toBe(false);
    expect(fresh.lockedPartiture.size).toBe(4);
    const all = metaConfig(UNLOCKS.map((u) => u.id));
    expect(all.lockedRelics.size).toBe(0);
    expect(all.duets).toBe(true);
    const w = new World('POOL', { unlocks: [] });
    const rng = new Rng(7);
    for (let i = 0; i < 300; i++) {
      const id = pickRelic(w, rng);
      if (id) expect(fresh.lockedRelics.has(id), id).toBe(false);
    }
  });

  it('potere permanente e Borsellino si applicano alla run', () => {
    const base = new World('POTERE', { unlocks: [] });
    const strong = new World('POTERE', { unlocks: ['power_hp_1', 'power_hp_2', 'power_hp_3', 'start_notes'] });
    expect(strong.player.maxHp - base.player.maxHp).toBe(15);
    expect(strong.player.hp).toBe(strong.player.maxHp);
    expect(strong.notes - base.notes).toBe(30);
  });

  it("l'Organo vende solo ciò che puoi permetterti, con i prerequisiti", () => {
    let p = { ...newProfile(), echi: 70 };
    expect(buyUnlock(p, 'arr_arco_arpa')).toBeNull();
    expect(buyUnlock(p, 'relics_leggendarie')).toBeNull();
    expect(shopList(p).some((u) => u.id === 'arr_arco_arpa')).toBe(false);
    const q = buyUnlock(p, 'relics_ottone')!;
    expect(q.echi).toBe(30);
    expect(q.unlocks).toContain('relics_ottone');
    expect(buyUnlock(q, 'relics_ottone')).toBeNull();
    p = { ...q, echi: 1000 };
    expect(shopList(p).some((u) => u.id === 'relics_rare_1')).toBe(true);
  });

  it('ogni sblocco ha nome e descrizione; scala e pacchetti puntano a dati veri', () => {
    for (const u of UNLOCKS) for (const lang of Object.values(TABLES)) {
      expect(lang[`unlock.${u.id}.name`], u.id).toBeTruthy();
      expect(lang[`unlock.${u.id}.desc`], u.id).toBeTruthy();
    }
    for (const u of UNLOCKS) for (const r of u.requires ?? []) expect(UNLOCK_BY_ID[r], `${u.id} -> ${r}`).toBeDefined();
    expect(DEBUT_LADDER.length).toBe(10);
    for (const id of DEBUT_LADDER) expect(UNLOCK_BY_ID[id], id).toBeDefined();
    for (const [, b] of Object.values(RELIC_PACKS)) expect(b).toBeLessThanOrEqual(RELICS.length);
  });
});

describe('personaggi e Arrangiamenti', () => {
  it('ogni personaggio e Arrangiamento punta a uno sblocco vero; ogni Arrangiamento resta del suo Strumento', () => {
    for (const c of CHARACTERS) if (c.unlock) expect(UNLOCK_BY_ID[c.unlock], c.id).toBeDefined();
    for (const a of ARRANGEMENTS) {
      if (a.unlock) expect(UNLOCK_BY_ID[a.unlock], a.id).toBeDefined();
      expect(arrangedWeapon(a.weapon, a.id).id).toBe(a.weapon);
    }
    expect(CHARACTERS.length).toBe(6);
    expect(ARRANGEMENTS.length).toBe(12);
  });

  it('il Solista non ha Voci e fa danno doppio; la Gemella ne ha due e meno vita', () => {
    const base = new World('PG', { unlocks: [] });
    const solo = new World('PG', { character: 'solista', unlocks: [] });
    const twin = new World('PG', { character: 'gemella', unlocks: [] });
    expect(solo.voices.length).toBe(0);
    expect(solo.stats.damage).toBeCloseTo(base.stats.damage * 2);
    expect(twin.voices.length).toBe(2);
    expect(twin.player.maxHp).toBe(base.player.maxHp - 30);
  });

  it("l'Organista parte con un dono dell'Organo e una Partitura", () => {
    const w = new World('ORGANISTA', { character: 'organista' });
    expect(w.boons.length).toBe(1);
    expect(w.boons[0].id.startsWith('organo_')).toBe(true);
    expect(w.partitura).toBeTruthy();
  });

  it('il rintocco del Campanaro ferisce i nemici, non lui', () => {
    const w = new World('CAMPANARO', { character: 'campanaro' });
    expect(w.tolls.length).toBe(1);
    const e = createEnemy(w, ENEMIES.tomo, w.player.x + 40, w.player.y);
    w.enemies.push(e);
    const hp0 = w.player.hp;
    for (let i = 0; i < 40; i++) {
      w.step(NO_INPUT);
      e.x = w.player.x + 40;
      e.y = w.player.y;
    }
    expect(e.hp).toBeLessThan(e.maxHp);
    expect(w.player.hp).toBe(hp0);
  });

  it('le Voci della Muta mirano da sole al nemico più vicino', () => {
    const w = new World('MUTA', { mode: 'sandbox', character: 'muta' });
    w.player.invuln = 1e9;
    const e = createEnemy(w, ENEMIES.tomo, w.player.x, w.player.y - 60);
    e.hp = e.maxHp = 1e6;
    w.enemies.push(e);
    // Tu attacchi verso destra; la Voce, ripetendo l'attacco, colpisce verso il nemico in alto.
    let minDy = 0;
    for (let i = 0; i < 200; i++) {
      w.step(i % 40 < 2 ? { ...NO_INPUT, attackPressed: true, attackHeld: true, aimX: 1, aimY: 0 } : NO_INPUT);
      const v = w.voices[0];
      if (v.active && v.ws.act !== null) minDy = Math.min(minDy, v.ws.dy);
    }
    expect(minDy).toBeLessThan(-0.5);
  });

  it("gli Arrangiamenti cambiano davvero l'arma", () => {
    expect((new World('A', { weapon: 'diapason', arrangement: 'diapason_doppio' }).weapon as DiapasonDef).combo.length).toBe(4);
    expect((new World('A', { weapon: 'campane', arrangement: 'campane_campanone' }).weapon as CampaneDef).maxBells).toBe(1);
    expect(new World('A', { weapon: 'arco', arrangement: 'arco_arpa' }).flags.has('arrowSplit')).toBe(true);
    // Un Arrangiamento di un altro Strumento viene ignorato.
    expect(new World('A', { weapon: 'arco', arrangement: 'campane_carillon' }).arrangement).toBe('arco_base');
  });

  for (const a of ARRANGEMENTS) {
    it(`${a.id}: il bot gioca un minuto senza errori`, () => {
      const w = new World(`ARR${a.id}`, { weapon: a.weapon, arrangement: a.id });
      for (let i = 0; i < 3600 && w.phase !== 'dead'; i++) {
        w.step(botInput(w, AGGRESSIVE));
        w.events.length = 0;
      }
      expect(w.kills).toBeGreaterThan(0);
    });
  }
});

describe('dialoghi reattivi', () => {
  it('almeno 200 battute per lingua', () => {
    const total = CONVERSATIONS.reduce((n, c) => n + c.lines, 0);
    expect(total).toBeGreaterThanOrEqual(200);
    for (const lang of Object.values(TABLES)) expect(Object.keys(lang).filter((k) => k.startsWith('dlg.')).length).toBe(total);
  });

  it('ogni condizione punta a dati veri', () => {
    const who = (id: string) => !!ENEMIES[id] || !!BOSSES[id];
    for (const c of CONVERSATIONS) {
      const w = c.when;
      if (!w) continue;
      if (w.killedBy) expect(who(w.killedBy), `${c.id} killedBy`).toBe(true);
      if (w.lastKilledBy) expect(who(w.lastKilledBy), `${c.id} lastKilledBy`).toBe(true);
      if (w.bossKilled) expect(BOSSES[w.bossKilled], `${c.id} bossKilled`).toBeDefined();
      if (w.seenBiome) expect(BIOMES.some((b) => b.id === w.seenBiome), `${c.id} seenBiome`).toBe(true);
      if (w.unlock) expect(UNLOCK_BY_ID[w.unlock], `${c.id} unlock`).toBeDefined();
      if (w.weaponUsed) expect((WEAPON_IDS as string[]).includes(w.weaponUsed), `${c.id} weapon`).toBe(true);
      if (w.after) expect(CONVERSATION_BY_ID[w.after], `${c.id} after`).toBeDefined();
    }
  });

  it("dopo una morte contro l'Organaro il Maestro ne parla per primo", () => {
    let p = applyRun(newProfile(), { ...quickResult(), outcome: 'dead', killedBy: 'organaro' }).profile;
    p = markHeard(p, 'maestro_intro');
    p = markHeard(p, 'maestro_first_death');
    expect(pickConversation('maestro', p)!.id).toBe('maestro_killed_organaro');
  });

  it("la trama dell'Eco si svela in ordine", () => {
    let p = { ...newProfile(), runs: 30, wins: 5, seen: { ...newProfile().seen, biomes: ['navata', 'canneto', 'biblioteca', 'campanile', 'silenzio'] } };
    const order: string[] = [];
    for (let i = 0; i < 12; i++) {
      const c = pickConversation('eco', p)!;
      if (!c.once) break;
      order.push(c.id);
      p = markHeard(p, c.id);
    }
    const chain = ['eco_intro', 'eco_2', 'eco_3', 'eco_4', 'eco_5', 'eco_6', 'eco_7', 'eco_8', 'eco_9'];
    expect(order.filter((id) => chain.includes(id))).toEqual(chain);
  });
});

function quickResult() {
  return new World('DIALOGO', { unlocks: [] }).runResult('dead');
}

describe('codex e frammenti di lore', () => {
  it('i frammenti arrivano quando le condizioni diventano vere, e non si ripetono', () => {
    let p = newProfile();
    expect(grantLore(p).found).toEqual([]);
    p = applyRun(p, quickResult()).profile;
    const first = grantLore(p);
    expect(first.found).toEqual(['cattedrale']);
    p = first.profile;
    expect(grantLore(p).found).toEqual([]);
    p = { ...p, bossKills: { organaro: 1 }, seen: { ...p.seen, biomes: [...p.seen.biomes, 'canneto'] } };
    expect(grantLore(p).found.sort()).toEqual(['canneto', 'organaro']);
  });

  it('ogni frammento, bioma e ruolo ha i testi; ogni frammento punta a dati veri', () => {
    for (const lang of Object.values(TABLES)) {
      for (const l of LORE) {
        expect(lang[`lore.${l.id}.title`], l.id).toBeTruthy();
        expect(lang[`lore.${l.id}.text`], l.id).toBeTruthy();
      }
      for (const b of BIOMES) expect(lang[`biome.${b.id}.desc`], b.id).toBeTruthy();
      for (const e of Object.values(ENEMIES)) expect(lang[`role.${e.ai}`], e.ai).toBeTruthy();
    }
    for (const l of LORE) {
      if (l.when.bossKilled) expect(BOSSES[l.when.bossKilled], l.id).toBeDefined();
      if (l.when.seenBiome) expect(BIOMES.some((b) => b.id === l.when.seenBiome), l.id).toBe(true);
    }
    expect(LORE.length).toBe(12);
  });
});
