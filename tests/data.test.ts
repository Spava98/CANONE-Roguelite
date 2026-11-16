import { describe, expect, it } from 'vitest';
import { TABLES } from '../src/data/i18n';
import { ALL_RELICS, DISSONANCES, FUSIONS, FUSION_RELICS, RELICS, RELIC_BY_ID } from '../src/data/relics';
import { BOONS, TIMBRO_IDS } from '../src/data/boons';
import { ENEMIES } from '../src/data/enemies';
import { BOSSES } from '../src/data/bosses';
import { ROOMS, COMBAT_ROOMS } from '../src/data/rooms';
import { STATUSES } from '../src/data/statuses';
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
    expect(RELICS.length).toBe(90);
    expect(RELICS.filter((r) => r.rarity === 'common').length).toBe(44);
    expect(RELICS.filter((r) => r.rarity === 'rare').length).toBe(32);
    expect(RELICS.filter((r) => r.rarity === 'legendary').length).toBe(14);
    expect(new Set(ALL_RELICS.map((r) => r.id)).size).toBe(ALL_RELICS.length);
  });

  it('almeno un terzo cambia il modo di giocare, e ognuna lo fa davvero', () => {
    const rule = RELICS.filter((r) => r.rule);
    expect(rule.length).toBeGreaterThanOrEqual(30);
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
    for (const r of RELICS) {
      expect((r.mods?.length ?? 0) + (r.reactions?.length ?? 0) + (r.flags?.length ?? 0), r.id).toBeGreaterThan(0);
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

  it('ogni attacco del boss ha un telegrafo di almeno 350 ms', () => {
    for (const b of Object.values(BOSSES)) {
      for (const id of [...b.phase1, ...b.phase2]) {
        expect(b.attacks[id], id).toBeDefined();
        expect(b.attacks[id].windup, id).toBeGreaterThanOrEqual(TELEGRAPH_MIN_TICKS);
      }
    }
  });

  it('ci sono 12 template di combattimento e tutti esistono', () => {
    expect(COMBAT_ROOMS.length).toBe(12);
    for (const id of COMBAT_ROOMS) expect(ROOMS[id]).toBeDefined();
  });
});
