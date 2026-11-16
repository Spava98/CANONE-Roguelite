import type { Modifiers } from '../game/effects/types';

export type TimbroId = 'ottoni' | 'organo';
export const TIMBRO_IDS: TimbroId[] = ['ottoni', 'organo'];
export const TIMBRO_COLOR: Record<TimbroId, string> = { ottoni: '#ff8a3d', organo: '#fff27a' };

/** Slot esclusivi: un solo dono per slot, un nuovo dono nello stesso slot sostituisce il vecchio. */
export type BoonSlot = 'attack' | 'dash' | 'voice' | 'chord';
export type BoonRarity = 'common' | 'rare' | 'epic';

export const BOON_RARITY_POWER: Record<BoonRarity, number> = { common: 1, rare: 1.5, epic: 2 };
export const BOON_RARITY_COLOR: Record<BoonRarity, string> = { common: '#c8d0ff', rare: '#6fd6ff', epic: '#d38bff' };
export const MAX_BOON_LEVEL = 3;

/** Potenza di un dono: scala danni, cumuli e moltiplicatori dei suoi effetti. */
export const boonPower = (rarity: BoonRarity, level: number): number => BOON_RARITY_POWER[rarity] * (1 + 0.4 * (level - 1));

export interface BoonDef extends Modifiers {
  id: string;
  timbro: TimbroId;
  slot: BoonSlot | null;
  /** Valori della descrizione che scalano con la potenza. */
  show?: Record<string, number>;
  /** Valori della descrizione fissi. */
  fixed?: Record<string, number>;
}

/** Nomi e descrizioni sono in i18n: `boon.<id>.name` e `boon.<id>.desc`. */
export const BOONS: BoonDef[] = [
  // Ottoni: fuoco e Bruciatura.
  {
    id: 'ottoni_squillo', timbro: 'ottoni', slot: 'attack', show: { n: 1 },
    reactions: [{ on: 'hit', source: 'player', cond: { kinds: ['weapon'] }, effects: [{ do: 'status', status: 'burn', stacks: 1 }] }],
  },
  {
    id: 'ottoni_fiammata', timbro: 'ottoni', slot: 'dash', show: { d: 8, n: 2 },
    dashStrike: { damage: 8, effects: [{ do: 'status', status: 'burn', stacks: 2 }] },
  },
  {
    id: 'ottoni_eco_ardente', timbro: 'ottoni', slot: 'voice', show: { n: 2 },
    reactions: [{ on: 'hit', source: 'voice', cond: { kinds: ['weapon'] }, effects: [{ do: 'status', status: 'burn', stacks: 2 }] }],
  },
  {
    id: 'ottoni_fanfara', timbro: 'ottoni', slot: 'chord', show: { n: 4 },
    reactions: [{ on: 'chord', effects: [{ do: 'status', status: 'burn', stacks: 4, area: 'event' }] }],
  },
  { id: 'ottoni_brace', timbro: 'ottoni', slot: null, show: { p: 50 }, mods: [{ stat: 'burnDamage', mul: 1.5 }] },
  {
    id: 'ottoni_rogo', timbro: 'ottoni', slot: null, show: { d: 14 },
    reactions: [{ on: 'kill', cond: { targetStatus: 'burn' }, effects: [{ do: 'explode', radius: 28, damage: 14 }] }],
  },
  { id: 'ottoni_tempra', timbro: 'ottoni', slot: null, show: { p: 20 }, mods: [{ stat: 'damage', mul: 1.2, when: { targetStatus: 'burn' } }] },
  {
    id: 'ottoni_tromba', timbro: 'ottoni', slot: null, show: { n: 1 },
    reactions: [{ on: 'beat', effects: [{ do: 'status', status: 'burn', stacks: 1, area: 44, at: 'self' }] }],
  },

  // Organo: fulmine e Carica.
  {
    id: 'organo_registro', timbro: 'organo', slot: 'attack', show: { n: 1 },
    reactions: [{ on: 'hit', source: 'player', cond: { kinds: ['weapon'] }, effects: [{ do: 'status', status: 'charge', stacks: 1 }] }],
  },
  {
    id: 'organo_pedaliera', timbro: 'organo', slot: 'dash', show: { d: 12 }, fixed: { j: 3 },
    reactions: [{ on: 'dashEnd', effects: [{ do: 'chain', jumps: 3, damage: 12, range: 70, at: 'self' }] }],
  },
  {
    id: 'organo_canne_d_eco', timbro: 'organo', slot: 'voice', show: { n: 1 },
    reactions: [{ on: 'hit', source: 'voice', cond: { kinds: ['weapon'] }, effects: [{ do: 'status', status: 'charge', stacks: 1 }] }],
  },
  {
    id: 'organo_tutti', timbro: 'organo', slot: 'chord', show: { d: 16 }, fixed: { j: 4 },
    reactions: [{ on: 'chord', effects: [{ do: 'chain', jumps: 4, damage: 16, range: 90 }] }],
  },
  { id: 'organo_conduttore', timbro: 'organo', slot: null, show: { n: 2 }, mods: [{ stat: 'chainJumps', add: 2 }] },
  { id: 'organo_tensione', timbro: 'organo', slot: null, show: { p: 50 }, mods: [{ stat: 'chainDamage', mul: 1.5 }] },
  {
    id: 'organo_scintilla', timbro: 'organo', slot: null, show: { n: 2 },
    reactions: [{ on: 'kill', cond: { targetStatus: 'charge' }, effects: [{ do: 'status', status: 'charge', stacks: 2, target: 'nearest' }] }],
  },
  {
    id: 'organo_risonanza', timbro: 'organo', slot: null, show: { d: 10 },
    reactions: [{ on: 'beat', every: 2, effects: [{ do: 'chain', jumps: 1, damage: 10, range: 110, at: 'self' }] }],
  },
];

export const BOON_BY_ID: Record<string, BoonDef> = Object.fromEntries(BOONS.map((b) => [b.id, b]));
