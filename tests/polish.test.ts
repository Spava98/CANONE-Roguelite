import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { NO_INPUT } from '../src/game/sim/types';
import { healPlayer } from '../src/game/sim/combat';
import { rebuildSources } from '../src/game/run/inventory';
import { Fx } from '../src/game/fx';
import { HINTS, nextHint } from '../src/game/tutorial';
import { TABLES } from '../src/data/i18n';
import { migrate, newProfile } from '../src/meta/profile';
import { botInput } from '../src/tools/bot';

describe('accessibilità', () => {
  it('le opzioni nuove hanno valori neutri e arrivano anche ai profili vecchi', () => {
    const s = newProfile().settings;
    expect(s).toMatchObject({ flash: 1, palette: 'normal', speed: 1, bold: false, aim: 28, hints: true });
    const old = migrate({ version: 3, settings: { lang: 'en', volume: 0.3, muted: false, shake: 0.5 } });
    expect(old.settings).toMatchObject({ lang: 'en', volume: 0.3, shake: 0.5, flash: 1, palette: 'normal', speed: 1, hints: true });
  });

  it('ogni opzione ha nome e descrizione nelle due lingue', () => {
    for (const lang of Object.values(TABLES)) {
      for (const k of ['flash', 'palette', 'speed', 'bold', 'aim', 'hints', 'shake']) expect(lang[`options.${k}.desc`], k).toBeTruthy();
      for (const p of ['normal', 'protan', 'deutan', 'tritan']) expect(lang[`options.palette.${p}`], p).toBeTruthy();
    }
  });
});

describe('tutorial integrato', () => {
  it('ogni suggerimento ha il testo, e la variante gamepad dove serve', () => {
    for (const lang of Object.values(TABLES)) {
      expect(lang['tut.title']).toBeTruthy();
      for (const h of HINTS) {
        expect(lang[`tut.${h.id}`], h.id).toBeTruthy();
        if (h.pad) expect(lang[`tut.${h.id}.pad`], h.id).toBeTruthy();
      }
    }
  });

  it('il primo suggerimento arriva subito, quelli visti non tornano, nel Sagrato niente', () => {
    const w = new World('TUT', { weapon: 'diapason' });
    for (let i = 0; i < 25; i++) w.step(NO_INPUT);
    expect(nextHint(w, [], [])?.id).toBe('move');
    expect(nextHint(w, [], ['move'])?.id).not.toBe('move');
    const hub = new World('TUT', { mode: 'hub' });
    for (let i = 0; i < 25; i++) hub.step(NO_INPUT);
    expect(nextHint(hub, [], [])).toBeNull();
  });

  it('i giocatori che avevano già giocato non ricevono il tutorial da capo', () => {
    expect(migrate({ version: 3, runs: 5 }).tutorial.length).toBe(HINTS.length);
    expect(migrate({ version: 3, runs: 0 }).tutorial).toEqual([]);
  });
});

describe('bilanciamento', () => {
  it('chi non può curarsi riposa comunque alle fontane e tra i biomi', () => {
    const w = new World('RIPOSO');
    w.relics.push('tritono');
    rebuildSources(w);
    w.player.hp = 10;
    healPlayer(w, 30);
    expect(w.player.hp).toBe(10);
    healPlayer(w, 30, true);
    expect(w.player.hp).toBe(40);
  });

  it('il bot sceglie il dono di rarità più alta (i Duetti per primi)', () => {
    const w = new World('SCELTA');
    w.phase = 'choice';
    w.choice = { timbro: 'ottoni', options: [
      { id: 'a', rarity: 'common', level: 1, replaces: null },
      { id: 'b', rarity: 'epic', level: 1, replaces: null },
      { id: 'c', rarity: 'duo', level: 1, replaces: null },
    ] } as unknown as World['choice'];
    expect(botInput(w).choose).toBe(2);
  });
});

describe('prestazioni', () => {
  it('numeri del danno e anelli hanno un tetto (endless con build enormi)', () => {
    const fx = new Fx();
    const w = new World('TETTO', { mode: 'sandbox' });
    for (let i = 0; i < 400; i++) {
      (fx as unknown as { numbers: unknown[] }).numbers.push({ x: 0, y: 0, life: 1, max: 1, text: '1', color: '#fff', scale: 1 });
      (fx as unknown as { rings: unknown[] }).rings.push({ x: 0, y: 0, r0: 1, r1: 2, life: 1, max: 1, color: '#fff' });
    }
    fx.update(1 / 60, w);
    expect(fx.numbers.length).toBeLessThanOrEqual(48);
    expect(fx.rings.length).toBeLessThanOrEqual(60);
  });

  it('un tick nello scenario peggiore (stress: 300 nemici, 1000 proiettili) resta sotto i 4 ms', () => {
    const w = new World('STRESS', { weapon: 'campane' });
    w.setStress(true);
    for (let i = 0; i < 30; i++) w.step(NO_INPUT);
    const t0 = performance.now();
    for (let i = 0; i < 120; i++) {
      w.player.invuln = 99;
      w.step(NO_INPUT);
      w.events.length = 0;
    }
    expect((performance.now() - t0) / 120).toBeLessThan(4);
  });
});

describe('navigazione spaziale dei menu', () => {
  const grid = Array.from({ length: 8 }, (_, i) => ({ x: (i % 2) * 230, y: Math.floor(i / 2) * 30, w: 220, h: 26 }));
  it('in una griglia a due colonne le quattro direzioni vanno alla voce vicina', async () => {
    const { pickSpatial } = await import('../src/game/spatial');
    expect(pickSpatial(grid, 0, 1, 0)).toBe(1);
    expect(pickSpatial(grid, 1, -1, 0)).toBe(0);
    expect(pickSpatial(grid, 0, 0, 1)).toBe(2);
    expect(pickSpatial(grid, 3, 0, -1)).toBe(1);
    // Dai bordi si riparte dal lato opposto, nella stessa colonna o riga.
    expect(pickSpatial(grid, 6, 0, 1)).toBe(0);
    expect(pickSpatial(grid, 1, 1, 0)).toBe(0);
  });
  it('liste e file di carte', async () => {
    const { pickSpatial } = await import('../src/game/spatial');
    const list = Array.from({ length: 4 }, (_, i) => ({ x: 0, y: i * 30, w: 200, h: 26 }));
    expect(pickSpatial(list, 1, 0, 1)).toBe(2);
    expect(pickSpatial(list, 1, 1, 0)).toBe(1);
    const cards = Array.from({ length: 3 }, (_, i) => ({ x: i * 160, y: 0, w: 150, h: 200 }));
    expect(pickSpatial(cards, 0, 1, 0)).toBe(1);
    expect(pickSpatial(cards, 2, 1, 0)).toBe(0);
  });
});

describe('personaggi del Sagrato', () => {
  it('ogni personaggio (tranne l Eco, che copia la Corifea) ha un disegno animato proprio', async () => {
    const { HUB_NPCS } = await import('../src/data/hub');
    const { hasNpcArt } = await import('../src/game/npcArt');
    for (const n of HUB_NPCS) if (n.id !== 'eco') expect(hasNpcArt(n.sprite), n.id).toBe(true);
  });
});

describe('scene degli eventi', () => {
  it('ogni evento ha la sua scena animata', async () => {
    const { EVENTS } = await import('../src/data/events');
    const { hasEventArt } = await import('../src/game/eventArt');
    for (const e of EVENTS) expect(hasEventArt(e.id), e.id).toBe(true);
  });
});

describe('boss distinti', () => {
  it('ogni boss principale ha un verbo firma, nessuna coppia ne condivide più di due, ventaglio in al massimo 5', async () => {
    const { BOSS_LIST } = await import('../src/data/bosses');
    // Il Silenzio è il riassunto dei quattro biomi: per scelta riprende le mosse degli altri.
    const list = BOSS_LIST.filter((b) => b.id !== 'silenzio');
    const verbs = new Map(list.map((b) => [b.id, new Set(Object.values(b.attacks).map((a) => a.verb))]));
    for (const b of list.filter((x) => !x.mini)) {
      const own = [...verbs.get(b.id)!].filter((v) => list.every((o) => o.id === b.id || !verbs.get(o.id)!.has(v)));
      expect(own.length, `${b.id} senza verbo firma`).toBeGreaterThanOrEqual(1);
    }
    for (const a of list) for (const b of list) {
      if (a.id >= b.id) continue;
      const shared = [...verbs.get(a.id)!].filter((v) => verbs.get(b.id)!.has(v));
      expect(shared.length, `${a.id} e ${b.id} condividono ${shared.join(',')}`).toBeLessThanOrEqual(2);
    }
    expect(list.filter((b) => verbs.get(b.id)!.has('fan')).length).toBeLessThanOrEqual(5);
  });
});

describe('attacchi dei boss', () => {
  it('ogni attacco di ogni boss parte, si conclude e non lascia proiettili in orbita', async () => {
    const { BOSS_LIST } = await import('../src/data/bosses');
    for (const def of BOSS_LIST) {
      for (const atk of Object.keys(def.attacks)) {
        const w = new World(`ATK${def.id}`, { mode: 'sandbox' });
        (w as unknown as { spawnBoss(id: string): void }).spawnBoss(def.id);
        const b = w.boss!.boss!;
        b.transition = 0;
        b.attack = atk;
        b.at = 0;
        let ticks = 0;
        while (b.attack === atk && ticks < 1500) {
          w.player.invuln = 99;
          w.player.hp = w.player.maxHp;
          w.step(NO_INPUT);
          w.events.length = 0;
          ticks++;
        }
        expect(ticks, `${def.id}.${atk}`).toBeLessThan(1500);
        expect(b.orbit.length, `${def.id}.${atk}`).toBe(0);
      }
    }
  });
});

describe('personaggi giocabili', () => {
  it('stessa misura della Corifea, sagome tutte diverse tra loro', async () => {
    const { SPRITES } = await import('../src/data/sprites');
    const { CHARACTERS } = await import('../src/data/characters');
    const rows = (id: string) => {
      const d = SPRITES[id];
      return d.mirror ? d.rows.map((r) => r + r.split('').reverse().join('')) : d.rows;
    };
    const base = rows('corifea');
    const masks = CHARACTERS.map((c) => {
      const id = c.id === 'corifea' ? 'corifea' : `char_${c.id}`;
      const r = rows(id);
      expect(r.length, id).toBe(base.length);
      for (const line of r) expect(line.length, id).toBe(base[0].length);
      for (const line of r) for (const ch of line) if (ch !== '.') expect(SPRITES[id].palette[ch], `${id}:${ch}`).toBeTruthy();
      return r.join('').split('').map((ch) => ch !== '.');
    });
    for (let a = 0; a < masks.length; a++) {
      for (let b = a + 1; b < masks.length; b++) {
        const diff = masks[a].filter((v, i) => v !== masks[b][i]).length;
        expect(diff, `${CHARACTERS[a].id} e ${CHARACTERS[b].id} hanno quasi la stessa sagoma`).toBeGreaterThanOrEqual(10);
      }
    }
  });
});

describe('passaggio tra i piani', () => {
  it('chiude, attende il cambio di bioma, scende e riapre; tiene ferma la sim solo quando serve', async () => {
    const { Passage, PASSAGE_TIMES } = await import('../src/game/passage');
    const p = new Passage();
    p.begin('navata');
    expect(p.holds()).toBe(true);
    p.update(PASSAGE_TIMES.out + 0.01);
    expect(p.stage).toBe('cross');
    expect(p.holds()).toBe(false);
    p.arrive('canneto');
    expect(p.stage).toBe('mid');
    expect(p.from).toBe('navata');
    expect(p.holds()).toBe(true);
    p.update(PASSAGE_TIMES.mid + 0.01);
    expect(p.stage).toBe('in');
    expect(p.holds()).toBe(false);
    p.update(PASSAGE_TIMES.in + 0.01);
    expect(p.stage).toBeNull();
    // Un nuovo giro del Da capo scende senza chiusura.
    p.arrive('navata');
    expect(p.stage).toBe('mid');
  });

  it('dopo il boss il bioma cambia con il suo timer, senza che la sim sappia del passaggio', () => {
    const w = new World('PASSO');
    w.biomeTimer = 2;
    w.step(NO_INPUT);
    expect(w.biomeTimer).toBe(1);
    w.events.length = 0;
    w.step(NO_INPUT);
    expect(w.biomeIndex).toBe(1);
    expect(w.events.some((e) => e.type === 'biome')).toBe(true);
  });
});

describe('avvisi degli oggetti', () => {
  it('un evento che toglie una reliquia lo dice', async () => {
    const { applyOutcomes } = await import('../src/game/run/events');
    const w = new World('PERSA');
    w.relics.push('colofonia');
    rebuildSources(w);
    w.events.length = 0;
    applyOutcomes(w, [{ kind: 'loseRelic' }, { kind: 'relic', rarity: 'rare' }]);
    expect(w.events.filter((e) => e.type === 'relicLost').length).toBe(1);
    expect(w.events.filter((e) => e.type === 'pickup' && e.kind === 'relic').length).toBe(1);
  });
});

describe('avvisi all avvio', () => {
  it('l Organista riceve dono e Partitura, e tutti e due vengono annunciati', () => {
    const w = new World('ORGANO', { character: 'organista' } as ConstructorParameters<typeof World>[1]);
    expect(w.events.filter((e) => e.type === 'boonGain').length).toBe(1);
    expect(w.events.filter((e) => e.type === 'pickup' && e.kind === 'score').length).toBe(1);
  });
});
