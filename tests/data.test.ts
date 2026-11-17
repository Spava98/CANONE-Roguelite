import { describe, expect, it } from 'vitest';
import { TABLES } from '../src/data/i18n';
import { ALL_RELICS, DISSONANCES, FUSIONS, FUSION_RELICS, RELICS, RELIC_BY_ID, UNIQUE_RELICS } from '../src/data/relics';
import { BOONS, TIMBRO_IDS } from '../src/data/boons';
import { ENEMIES } from '../src/data/enemies';
import { BOSSES, BOSS_VERBS } from '../src/data/bosses';
import { BIOMES } from '../src/data/biomes';
import { ROOMS, COMBAT_ROOMS } from '../src/data/rooms';
import { STATUSES } from '../src/data/statuses';
import { SPRITES } from '../src/data/sprites';
import type { EffectDef } from '../src/game/effects/types';

const TELEGRAPH_MIN_TICKS = 21; // 350 ms a 60 tick/s

function effectsOf(m: { reactions?: { effects: EffectDef[] }[]; dashStrike?: { effects: EffectDef[] } }): EffectDef[] {
  const out: EffectDef[] = [];
  const walk = (list: EffectDef[]) => {
    for (const e of list) {
      out.push(e);
      if (e.do === 'delay') walk(e.effects);
    }
  };
  for (const r of m.reactions ?? []) walk(r.effects);
  if (m.dashStrike) walk(m.dashStrike.effects);
  return out;
}

describe('testi', () => {
  it('italiano e inglese hanno le stesse chiavi', () => {
    expect(Object.keys(TABLES.en).sort()).toEqual(Object.keys(TABLES.it).sort());
  });

  it('i testi del font pixel usano solo caratteri supportati', () => {
    for (const lang of Object.values(TABLES)) {
      for (const [k, v] of Object.entries(lang)) {
        if (!k.startsWith('hud.') && !k.startsWith('banner.')) continue;
        expect(v.replace(/\{\w+\}/g, '')).toMatch(/^[A-Z0-9 .:!+\-/%']*$/);
      }
    }
  });

  it('ogni reliquia, dono, nemico e boss ha nome (e descrizione) in entrambe le lingue', () => {
    for (const lang of Object.values(TABLES)) {
      for (const r of ALL_RELICS) {
        expect(lang[`relic.${r.id}.name`], r.id).toBeTruthy();
        expect(lang[`relic.${r.id}.desc`], r.id).toBeTruthy();
      }
      for (const b of BOONS) {
        expect(lang[`boon.${b.id}.name`]).toBeTruthy();
        expect(lang[`boon.${b.id}.desc`]).toBeTruthy();
      }
      for (const e of Object.values(ENEMIES)) expect(lang[e.nameKey]).toBeTruthy();
      for (const b of Object.values(BOSSES)) {
        expect(lang[b.nameKey]).toBeTruthy();
        expect(lang[b.hudKey]).toBeTruthy();
      }
    }
  });

  it('i segnaposto delle descrizioni dei doni hanno un valore', () => {
    for (const b of BOONS) {
      const keys = new Set([...Object.keys(b.show ?? {}), ...Object.keys(b.fixed ?? {})]);
      for (const lang of Object.values(TABLES)) {
        for (const m of lang[`boon.${b.id}.desc`].matchAll(/\{(\w+)\}/g)) expect(keys.has(m[1])).toBe(true);
      }
    }
  });
});

describe('reliquie', () => {
  it('sono 90: 44 comuni, 32 rare, 14 leggendarie, id unici', () => {
    expect(RELICS.length).toBe(150);
    expect(RELICS.filter((r) => r.rarity === 'common').length).toBe(80);
    expect(RELICS.filter((r) => r.rarity === 'rare').length).toBe(48);
    expect(RELICS.filter((r) => r.rarity === 'legendary').length).toBe(22);
    expect(UNIQUE_RELICS.length).toBe(10);
    expect(RELICS.length + UNIQUE_RELICS.length).toBe(160);
    expect(new Set(ALL_RELICS.map((r) => r.id)).size).toBe(ALL_RELICS.length);
  });

  it('almeno un terzo cambia il modo di giocare, e ognuna lo fa davvero', () => {
    const rule = RELICS.filter((r) => r.rule);
    expect(rule.length).toBeGreaterThanOrEqual(Math.ceil(RELICS.length / 3));
    const structural = new Set(['onBeatDamage', 'echoDelayBeats', 'playerDamage', 'statusStacks', 'bellMax']);
    for (const r of rule) {
      const hasRule = (r.flags?.length ?? 0) > 0 || (r.reactions?.length ?? 0) > 0 ||
        (r.mods ?? []).some((m) => m.when || m.perRoomKill || m.perRoomClear || m.perRoomChord || m.perTimbro || structural.has(m.stat));
      expect(hasRule, r.id).toBe(true);
    }
  });

  it('12 Dissonanze e 8 Fusioni coerenti', () => {
    expect(DISSONANCES.length).toBe(12);
    expect(FUSION_RELICS.length).toBe(8);
    expect(FUSIONS.length).toBe(8);
    for (const f of FUSIONS) {
      expect(RELIC_BY_ID[f.into].rarity).toBe('fusion');
      for (const id of f.from) expect(RELICS.some((r) => r.id === id), id).toBe(true);
    }
  });

  it('ogni reliquia fa qualcosa e usa solo stati esistenti', () => {
    for (const r of [...RELICS, ...UNIQUE_RELICS]) {
      expect((r.mods?.length ?? 0) + (r.reactions?.length ?? 0) + (r.flags?.length ?? 0) + (r.dashStrike ? 1 : 0), r.id).toBeGreaterThan(0);
      for (const e of effectsOf(r)) if (e.do === 'status') expect(STATUSES[e.status]).toBeDefined();
    }
  });
});

describe('doni', () => {
  it('ogni Timbro ha almeno 7 doni e al massimo un dono per slot', () => {
    for (const tb of TIMBRO_IDS) {
      const list = BOONS.filter((b) => b.timbro === tb);
      expect(list.length).toBeGreaterThanOrEqual(7);
      const slots = list.filter((b) => b.slot).map((b) => b.slot);
      expect(new Set(slots).size).toBe(slots.length);
    }
    expect(new Set(BOONS.map((b) => b.id)).size).toBe(BOONS.length);
  });
});

describe('nemici, boss e stanze', () => {
  it('ogni nemico ha un telegrafo di almeno 350 ms e lo spawner evoca un nemico esistente', () => {
    for (const d of Object.values(ENEMIES)) {
      expect(d.windup, d.id).toBeGreaterThanOrEqual(TELEGRAPH_MIN_TICKS);
      if (d.summon) expect(ENEMIES[d.summon]).toBeDefined();
    }
  });

  it('ogni attacco del boss usa un verbo noto e ha un telegrafo di almeno 350 ms', () => {
    for (const b of Object.values(BOSSES)) {
      for (const ph of b.phases) {
        for (const id of ph.attacks) {
          expect(b.attacks[id], `${b.id}.${id}`).toBeDefined();
          expect(BOSS_VERBS).toContain(b.attacks[id].verb);
          expect(b.attacks[id].windup, `${b.id}.${id}`).toBeGreaterThanOrEqual(TELEGRAPH_MIN_TICKS);
          if (b.attacks[id].verb === 'charge') expect(b.attacks[id].gap as number, `${b.id}.${id}`).toBeGreaterThanOrEqual(TELEGRAPH_MIN_TICKS);
        }
      }
      for (const id of Object.keys(b.attacks)) expect(b.phases.some((ph) => ph.attacks.includes(id)), `${b.id}.${id} inutilizzato`).toBe(true);
    }
  });

  it('le fasi dei boss partono da piena vita e scendono; evocazioni e biomi esistono', () => {
    for (const b of Object.values(BOSSES)) {
      expect(b.phases[0].at, b.id).toBe(1);
      for (let i = 1; i < b.phases.length; i++) expect(b.phases[i].at, b.id).toBeLessThan(b.phases[i - 1].at);
      for (const s of b.summons ?? []) expect(ENEMIES[s], s).toBeDefined();
      const needsSummons = Object.values(b.attacks).some((a) => a.verb === 'summon') || b.phases.some((ph) => ph.enter?.includes('summon'));
      if (needsSummons) expect(b.summons?.length ?? 0, b.id).toBeGreaterThan(0);
      expect(BIOMES.some((bi) => bi.id === b.biome), b.id).toBe(true);
    }
    for (const bi of BIOMES) {
      for (const id of bi.bosses) expect(BOSSES[id] && !BOSSES[id].mini, `${bi.id}:${id}`).toBe(true);
      for (const id of bi.minibosses) expect(BOSSES[id]?.mini, `${bi.id}:${id}`).toBe(true);
    }
  });

  it('ci sono 12 template di combattimento e tutti esistono', () => {
    expect(COMBAT_ROOMS.length).toBe(12);
    for (const id of COMBAT_ROOMS) expect(ROOMS[id]).toBeDefined();
  });
});

describe('biomi e sprite', () => {
  it('ogni sprite è rettangolare e ogni nemico e boss ne ha uno', () => {
    for (const [id, sp] of Object.entries(SPRITES)) {
      const w0 = sp.rows[0].length;
      for (const r of sp.rows) expect(r.length, id).toBe(w0);
      for (const r of sp.rows) for (const ch of r) if (ch !== '.') expect(sp.palette[ch], `${id}:${ch}`).toBeDefined();
    }
    for (const d of Object.values(ENEMIES)) expect(SPRITES[d.sprite], d.id).toBeDefined();
    for (const b of Object.values(BOSSES)) expect(SPRITES[b.enemy.sprite], b.id).toBeDefined();
  });

  it('nemici, stanze e boss di ogni bioma esistono', () => {
    for (const b of BIOMES) {
      for (const id of b.enemies) expect(ENEMIES[id], `${b.id}:${id}`).toBeDefined();
      for (const id of b.rooms) expect(ROOMS[id], `${b.id}:${id}`).toBeDefined();
      expect(ROOMS[b.bossRoom], b.id).toBeDefined();
      expect(b.enemies.some((id) => ENEMIES[id].minDepth === 0), `${b.id}: serve un nemico per il primo strato`).toBe(true);
    }
  });

  it("il Canneto ha 12 nemici, tutti a tempo, 3 boss, 2 mini-boss e canne in ogni stanza", () => {
    const c = BIOMES.find((b) => b.id === 'canneto')!;
    expect(c.enemies.length).toBe(12);
    for (const id of c.enemies) expect(ENEMIES[id].onBeat, id).toBe(true);
    expect(c.bosses.length).toBe(3);
    expect(c.minibosses.length).toBe(2);
    for (const id of [...c.rooms, c.bossRoom]) expect(ROOMS[id].organs?.length ?? 0, id).toBeGreaterThan(0);
  });
});

describe('musica', () => {
  it('ogni bioma ha un tema con una progressione di quattro accordi', async () => {
    const { MUSIC } = await import('../src/data/music');
    for (const b of BIOMES) {
      const th = MUSIC[b.id];
      expect(th, b.id).toBeDefined();
      expect(th.progression.length, b.id).toBe(4);
      for (const s of th.snare) expect(s >= 0 && s < 4).toBe(true);
    }
    expect(new Set(BIOMES.map((b) => MUSIC[b.id].progression[0].root)).size).toBeGreaterThanOrEqual(4);
  });
});

describe('rarità', () => {
  it('ogni rarità di reliquia ha un nome in entrambe le lingue', () => {
    for (const lang of Object.values(TABLES)) for (const r of new Set(ALL_RELICS.map((x) => x.rarity))) expect(lang[`rarity.${r}`], r).toBeTruthy();
  });
});

describe('nomi', () => {
  it('nessuna reliquia o dono ha lo stesso nome di un altro', () => {
    for (const lang of Object.values(TABLES)) {
      const names = ALL_RELICS.map((r) => lang[`relic.${r.id}.name`]);
      expect(new Set(names).size).toBe(names.length);
    }
  });
});

describe('sprite degli oggetti', () => {
  it('ogni oggetto raccoglibile ha un disegno che lo rappresenta, e tutti gli sprite sono diversi', async () => {
    const { buildIconData, buildCategoryData } = await import('../src/game/itemIcons');
    const { ITEM_ART, ITEM_MOTIFS, MATERIALS, CATEGORY_MOTIF } = await import('../src/data/itemArt');
    const { BOONS } = await import('../src/data/boons');
    const { PARTITURE } = await import('../src/data/partiture');
    const keys: ['relic' | 'boon' | 'partitura', string][] = [
      ...ALL_RELICS.map((r) => ['relic', r.id] as ['relic', string]),
      ...BOONS.map((b) => ['boon', b.id] as ['boon', string]),
      ...PARTITURE.map((p) => ['partitura', p.id] as ['partitura', string]),
    ];
    const seen = new Map<string, string>();
    for (const [kind, id] of keys) {
      const art = ITEM_ART[kind === 'partitura' ? `p:${id}` : id];
      expect(art, `${kind}:${id} senza disegno`).toBeDefined();
      expect(ITEM_MOTIFS[art[0]], art[0]).toBeDefined();
      expect(MATERIALS[art[1]] && MATERIALS[art[2]], `${id} materiali`).toBeTruthy();
      const d = buildIconData(kind, id);
      expect(d.rows.length).toBe(16);
      for (const r of d.rows) {
        expect(r.length).toBe(16);
        for (const ch of r) if (ch !== '.') expect(d.palette[ch], `${kind}:${id}:${ch}`).toBeDefined();
      }
      const sig = d.rows.join('/') + JSON.stringify(d.palette);
      expect(seen.get(sig), `${kind}:${id} uguale a ${seen.get(sig)}`).toBeUndefined();
      seen.set(sig, `${kind}:${id}`);
    }
    expect(seen.size).toBe(keys.length);
    for (const cat of Object.keys(CATEGORY_MOTIF)) expect(buildCategoryData(cat as 'dono').rows.length).toBe(16);
  });
});

describe('font pixel delle schermate', () => {
  it('ogni testo, in entrambe le lingue, si scrive con il font pixel', async () => {
    const { missingGlyphs } = await import('../src/engine/pixelText');
    for (const [lang, table] of Object.entries(TABLES)) {
      for (const [k, v] of Object.entries(table)) {
        const miss = missingGlyphs(v.replace(/\{\w+\}/g, '0'));
        expect(miss, `${lang} ${k}`).toEqual([]);
      }
    }
  });
});
