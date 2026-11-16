import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { NO_INPUT } from '../src/game/sim/types';
import { createEnemy } from '../src/game/sim/enemies';
import { addNotes, healPlayer, hitEnemy, type HitOpts } from '../src/game/sim/combat';
import { pickRelic, rebuildSources } from '../src/game/run/inventory';
import { voiceDelay } from '../src/game/echo/echo';
import { Rng } from '../src/engine/rng';
import { ENEMIES } from '../src/data/enemies';
import { RELIC_BY_ID } from '../src/data/relics';
import { T } from '../src/game/tuning';

function sandbox(weapon: 'diapason' | 'arco' = 'diapason'): World {
  const w = new World('RELIQUIE', { mode: 'sandbox', weapon });
  w.player.invuln = 1e9;
  return w;
}

function dummy(w: World, x: number, y: number, hp = 100000) {
  const e = createEnemy(w, { ...ENEMIES.basso, hp, speed: 0, range: 0, poise: true, knockResist: 1 }, x, y);
  w.enemies.push(e);
  return e;
}

const hit = (over: Partial<HitOpts>): HitOpts => ({ amount: 10, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'weapon', depth: 0, ...over });

function idle(w: World, ticks: number): void {
  for (let i = 0; i < ticks; i++) {
    w.player.invuln = 1e9;
    w.step(NO_INPUT);
  }
}

describe('Fusioni e Dissonanze', () => {
  it('Candela + Pila si fondono a fine stanza nell’Accendino voltaico', () => {
    const w = new World('FUSIONE');
    w.addRelic('candela');
    w.addRelic('pila');
    w.debugClearRoom();
    idle(w, 5);
    expect(w.relics).toContain('accendino_voltaico');
    expect(w.relics).not.toContain('candela');
    expect(w.relics).not.toContain('pila');
  });

  it('la porta maledetta dà una Dissonanza all’ingresso e una ricompensa doppia', () => {
    let found = false;
    for (let s = 0; s < 40 && !found; s++) {
      const w = new World(`MALEDETTA${s}`);
      const node = w.map.nodes.find((n) => n.cursed && n.reward !== 'boon');
      if (!node) continue;
      found = true;
      w.enterNode(node);
      expect(w.relics.some((id) => RELIC_BY_ID[id].rarity === 'dissonance')).toBe(true);
      w.debugClearRoom();
      idle(w, 3);
      expect(w.pickups.filter((p) => p.kind !== 'note').length).toBe(2);
    }
    expect(found).toBe(true);
  });

  it('Cassa vuota: niente Note', () => {
    const w = sandbox();
    w.addRelic('cassa_vuota');
    addNotes(w, 30);
    expect(w.notes).toBe(0);
  });
});

describe('reliquie che cambiano le regole', () => {
  it('Nota tenuta: l’Accordo lascia una zona che continua a ferire', () => {
    const w = sandbox();
    w.addRelic('nota_tenuta');
    const e = dummy(w, 200, 140);
    hitEnemy(w, e, hit({}));
    w.tick += 2;
    hitEnemy(w, e, hit({ src: 0 }));
    expect(w.zones.length).toBe(1);
    const hp = e.hp;
    idle(w, 40);
    expect(e.hp).toBeLessThan(hp);
  });

  it('Il Silenzio: ogni otto battiti i nemici si fermano', () => {
    const w = sandbox();
    w.addRelic('il_silenzio');
    const e = createEnemy(w, ENEMIES.sordina, w.player.x + 120, w.player.y);
    w.enemies.push(e);
    let froze = false;
    for (let i = 0; i < T.beatTicks * 9 && !froze; i++) {
      w.step(NO_INPUT);
      froze = w.freeze > 0;
    }
    expect(froze).toBe(true);
    const x = e.x;
    idle(w, 10);
    expect(e.x).toBe(x);
  });

  it('Bacchetta del direttore: un Accordo scatta da solo ogni quattro battiti', () => {
    const w = sandbox();
    w.addRelic('bacchetta_del_direttore');
    dummy(w, w.player.x + 50, w.player.y);
    idle(w, T.beatTicks * 4 + 1);
    expect(w.chords).toBeGreaterThanOrEqual(1);
  });

  it('Staccato: da fermo per un battito, ogni colpo è critico', () => {
    const w = sandbox();
    w.addRelic('staccato');
    const e = dummy(w, 200, 140);
    idle(w, T.beatTicks + 1);
    hitEnemy(w, e, hit({}));
    expect(w.events.some((ev) => ev.type === 'hit' && ev.crit)).toBe(true);
  });

  it('Ostinato rosso: colpire lo stesso nemico fa crescere il danno', () => {
    const w = sandbox();
    w.addRelic('ostinato_rosso');
    const e = dummy(w, 200, 140);
    const dmg: number[] = [];
    for (let i = 0; i < 4; i++) {
      const before = e.hp;
      hitEnemy(w, e, hit({ noChord: true }));
      dmg.push(before - e.hp);
    }
    expect(dmg[3]).toBeGreaterThan(dmg[0]);
  });

  it('Cuore di pietra: le cure non hanno effetto', () => {
    const w = sandbox();
    w.addRelic('cuore_di_pietra');
    w.player.hp = 50;
    healPlayer(w, 30);
    expect(w.player.hp).toBe(50);
  });

  it('Orchestra: una Voce in più per ogni Timbro diverso, fino a tre', () => {
    const w = sandbox();
    w.boons = [
      { id: 'ottoni_brace', rarity: 'common', level: 1 },
      { id: 'organo_tensione', rarity: 'common', level: 1 },
      { id: 'archi_vibrato', rarity: 'common', level: 1 },
      { id: 'legni_germoglio', rarity: 'common', level: 1 },
    ];
    rebuildSources(w);
    w.addRelic('orchestra');
    expect(w.voices.length).toBe(4);
  });

  it('Canone inverso: la seconda Voce è capovolta', () => {
    const w = sandbox();
    w.addRelic('canone_doppio');
    w.addRelic('canone_inverso');
    const ys: number[] = [];
    const delay = voiceDelay(1);
    for (let i = 0; i < delay + 20; i++) {
      w.step({ ...NO_INPUT, moveY: -1 });
      ys[w.tick] = w.player.y;
    }
    expect(w.voices[1].y).toBeCloseTo(276 - ys[w.tick - delay], 4);
  });

  it('Moneta forata sconta il negozio', () => {
    const shopPrice = (withCoin: boolean) => {
      const w = new World('SCONTO');
      if (withCoin) w.addRelic('moneta_forata');
      const shop = w.map.nodes.find((n) => n.kind === 'shop')!;
      w.enterNode(shop);
      return w.pedestals.find((p) => p.kind === 'heal')!.price;
    };
    expect(shopPrice(true)).toBeLessThan(shopPrice(false));
  });

  it('le reliquie di uno Strumento non compaiono con gli altri', () => {
    const w = sandbox('diapason');
    for (let i = 0; i < 300; i++) {
      const id = pickRelic(w, new Rng(i));
      if (id) expect(RELIC_BY_ID[id].weapon === undefined || RELIC_BY_ID[id].weapon === 'diapason').toBe(true);
    }
  });
});
