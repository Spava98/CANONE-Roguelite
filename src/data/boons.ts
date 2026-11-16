import type { Modifiers } from '../game/effects/types';

export type TimbroId = 'ottoni' | 'organo' | 'archi' | 'legni' | 'percussioni' | 'coro';
export const TIMBRO_IDS: TimbroId[] = ['ottoni', 'organo', 'archi', 'legni', 'percussioni', 'coro'];
export const TIMBRO_COLOR: Record<TimbroId, string> = {
  ottoni: '#ff8a3d',
  organo: '#fff27a',
  archi: '#ff6b6b',
  legni: '#9dff9a',
  percussioni: '#d8b27a',
  coro: '#c4a6ff',
};

/** Slot esclusivi: un solo dono per slot, un nuovo dono nello stesso slot sostituisce il vecchio. */
export type BoonSlot = 'attack' | 'dash' | 'voice' | 'chord';
export type BoonRarity = 'common' | 'rare' | 'epic' | 'duo';

export const BOON_RARITY_POWER: Record<BoonRarity, number> = { common: 1, rare: 1.5, epic: 2, duo: 1.25 };
export const BOON_RARITY_COLOR: Record<BoonRarity, string> = { common: '#c8d0ff', rare: '#6fd6ff', epic: '#d38bff', duo: '#ffcf5c' };
export const MAX_BOON_LEVEL = 3;

/** Potenza di un dono: scala danni, cumuli e moltiplicatori dei suoi effetti. */
export const boonPower = (rarity: BoonRarity, level: number): number => BOON_RARITY_POWER[rarity] * (1 + 0.4 * (level - 1));

export interface BoonDef extends Modifiers {
  id: string;
  timbro: TimbroId;
  slot: BoonSlot | null;
  /** Duetto: compare solo se possiedi doni di entrambi questi Timbri. */
  duo?: [TimbroId, TimbroId];
  /** Valori della descrizione che scalano con la potenza. */
  show?: Record<string, number>;
  /** Valori della descrizione fissi. */
  fixed?: Record<string, number>;
}

const W = { kinds: ['weapon' as const] };

/** Nomi e descrizioni sono in i18n: `boon.<id>.name` e `boon.<id>.desc`. */
export const BOONS: BoonDef[] = [
  // ── Ottoni: fuoco e Bruciatura ─────────────────────────────────────────
  { id: 'ottoni_squillo', timbro: 'ottoni', slot: 'attack', show: { n: 1 }, reactions: [{ on: 'hit', source: 'player', cond: W, effects: [{ do: 'status', status: 'burn', stacks: 1 }] }] },
  { id: 'ottoni_fiammata', timbro: 'ottoni', slot: 'dash', show: { d: 8, n: 2 }, dashStrike: { damage: 8, effects: [{ do: 'status', status: 'burn', stacks: 2 }] } },
  { id: 'ottoni_eco_ardente', timbro: 'ottoni', slot: 'voice', show: { n: 2 }, reactions: [{ on: 'hit', source: 'voice', cond: W, effects: [{ do: 'status', status: 'burn', stacks: 2 }] }] },
  { id: 'ottoni_fanfara', timbro: 'ottoni', slot: 'chord', show: { n: 4 }, reactions: [{ on: 'chord', effects: [{ do: 'status', status: 'burn', stacks: 4, area: 'event' }] }] },
  { id: 'ottoni_brace', timbro: 'ottoni', slot: null, show: { p: 50 }, mods: [{ stat: 'burnDamage', mul: 1.5 }] },
  { id: 'ottoni_rogo', timbro: 'ottoni', slot: null, show: { d: 14 }, reactions: [{ on: 'kill', cond: { targetStatus: 'burn' }, effects: [{ do: 'explode', radius: 28, damage: 14 }] }] },
  { id: 'ottoni_tempra', timbro: 'ottoni', slot: null, show: { p: 20 }, mods: [{ stat: 'damage', mul: 1.2, when: { targetStatus: 'burn' } }] },
  { id: 'ottoni_tromba', timbro: 'ottoni', slot: null, show: { n: 1 }, reactions: [{ on: 'beat', effects: [{ do: 'status', status: 'burn', stacks: 1, area: 44, at: 'self' }] }] },

  // ── Organo: fulmine e Carica ───────────────────────────────────────────
  { id: 'organo_registro', timbro: 'organo', slot: 'attack', show: { n: 1 }, reactions: [{ on: 'hit', source: 'player', cond: W, effects: [{ do: 'status', status: 'charge', stacks: 1 }] }] },
  { id: 'organo_pedaliera', timbro: 'organo', slot: 'dash', show: { d: 12 }, fixed: { j: 3 }, reactions: [{ on: 'dashEnd', effects: [{ do: 'chain', jumps: 3, damage: 12, range: 70, at: 'self' }] }] },
  { id: 'organo_canne_d_eco', timbro: 'organo', slot: 'voice', show: { n: 1 }, reactions: [{ on: 'hit', source: 'voice', cond: W, effects: [{ do: 'status', status: 'charge', stacks: 1 }] }] },
  { id: 'organo_tutti', timbro: 'organo', slot: 'chord', show: { d: 16 }, fixed: { j: 4 }, reactions: [{ on: 'chord', effects: [{ do: 'chain', jumps: 4, damage: 16, range: 90 }] }] },
  { id: 'organo_conduttore', timbro: 'organo', slot: null, show: { n: 2 }, mods: [{ stat: 'chainJumps', add: 2 }] },
  { id: 'organo_tensione', timbro: 'organo', slot: null, show: { p: 50 }, mods: [{ stat: 'chainDamage', mul: 1.5 }] },
  { id: 'organo_scintilla', timbro: 'organo', slot: null, show: { n: 2 }, reactions: [{ on: 'kill', cond: { targetStatus: 'charge' }, effects: [{ do: 'status', status: 'charge', stacks: 2, target: 'nearest' }] }] },
  { id: 'organo_risonanza', timbro: 'organo', slot: null, show: { d: 10 }, reactions: [{ on: 'beat', every: 2, effects: [{ do: 'chain', jumps: 1, damage: 10, range: 110, at: 'self' }] }] },

  // ── Archi: Sanguinamento e critici ─────────────────────────────────────
  { id: 'archi_pizzicato', timbro: 'archi', slot: 'attack', show: { n: 2 }, reactions: [{ on: 'hit', source: 'player', cond: W, effects: [{ do: 'status', status: 'bleed', stacks: 2 }] }] },
  { id: 'archi_glissando', timbro: 'archi', slot: 'dash', show: { d: 6, n: 2 }, dashStrike: { damage: 6, effects: [{ do: 'status', status: 'bleed', stacks: 2 }] } },
  { id: 'archi_arcata', timbro: 'archi', slot: 'voice', show: { n: 2 }, reactions: [{ on: 'hit', source: 'voice', cond: W, effects: [{ do: 'status', status: 'bleed', stacks: 2 }] }] },
  { id: 'archi_sforzando', timbro: 'archi', slot: 'chord', show: { n: 4 }, reactions: [{ on: 'chord', effects: [{ do: 'status', status: 'bleed', stacks: 4, area: 'event' }] }] },
  { id: 'archi_vibrato', timbro: 'archi', slot: null, show: { p: 8 }, mods: [{ stat: 'critChance', add: 0.08 }] },
  { id: 'archi_spiccato', timbro: 'archi', slot: null, show: { n: 3 }, reactions: [{ on: 'hit', cond: { crit: true }, effects: [{ do: 'status', status: 'bleed', stacks: 3 }] }] },
  { id: 'archi_legato', timbro: 'archi', slot: null, show: { p: 25 }, mods: [{ stat: 'damage', mul: 1.25, when: { targetStatus: 'bleed' } }] },
  { id: 'archi_martellato', timbro: 'archi', slot: null, show: { p: 50 }, mods: [{ stat: 'critMult', add: 0.5 }] },

  // ── Legni: Veleno e crescita ───────────────────────────────────────────
  { id: 'legni_oboe', timbro: 'legni', slot: 'attack', show: { n: 2 }, reactions: [{ on: 'hit', source: 'player', cond: W, effects: [{ do: 'status', status: 'poison', stacks: 2 }] }] },
  { id: 'legni_flautato', timbro: 'legni', slot: 'dash', show: { n: 3 }, reactions: [{ on: 'dashEnd', effects: [{ do: 'status', status: 'poison', stacks: 3, area: 40, at: 'self' }] }] },
  { id: 'legni_canna', timbro: 'legni', slot: 'voice', show: { n: 2 }, reactions: [{ on: 'hit', source: 'voice', cond: W, effects: [{ do: 'status', status: 'poison', stacks: 2 }] }] },
  { id: 'legni_corale', timbro: 'legni', slot: 'chord', show: { n: 5 }, reactions: [{ on: 'chord', effects: [{ do: 'status', status: 'poison', stacks: 5, area: 'event' }] }] },
  { id: 'legni_radice', timbro: 'legni', slot: null, show: { p: 2 }, mods: [{ stat: 'damage', perRoomKill: 0.02 }] },
  { id: 'legni_germoglio', timbro: 'legni', slot: null, show: { p: 50 }, mods: [{ stat: 'poisonDamage', mul: 1.5 }] },
  { id: 'legni_muschio', timbro: 'legni', slot: null, show: { n: 1 }, reactions: [{ on: 'kill', effects: [{ do: 'heal', amount: 1 }] }] },
  { id: 'legni_linfa', timbro: 'legni', slot: null, reactions: [{ on: 'kill', cond: { targetStatus: 'poison' }, effects: [{ do: 'spread', status: 'poison', radius: 60 }] }] },

  // ── Percussioni: Stordimento e onde d'urto ─────────────────────────────
  {
    id: 'perc_rullo', timbro: 'percussioni', slot: 'attack', show: { d: 6 },
    reactions: [{ on: 'hit', source: 'player', cond: W, every: 4, effects: [{ do: 'status', status: 'stun', stacks: 1 }, { do: 'strike', damage: 6 }] }],
  },
  {
    id: 'perc_timpano', timbro: 'percussioni', slot: 'dash', show: { d: 10 },
    reactions: [{ on: 'dashEnd', effects: [{ do: 'explode', radius: 36, damage: 10, at: 'self' }, { do: 'status', status: 'stun', stacks: 1, area: 36, at: 'self' }] }],
  },
  {
    id: 'perc_grancassa', timbro: 'percussioni', slot: 'voice', show: { d: 4 },
    reactions: [{ on: 'hit', source: 'voice', cond: W, every: 3, effects: [{ do: 'status', status: 'stun', stacks: 1 }, { do: 'strike', damage: 4 }] }],
  },
  {
    id: 'perc_piatti', timbro: 'percussioni', slot: 'chord', show: { d: 10 },
    reactions: [{ on: 'chord', effects: [{ do: 'status', status: 'stun', stacks: 1, area: 'event' }, { do: 'explode', radius: 30, damage: 10 }] }],
  },
  { id: 'perc_battente', timbro: 'percussioni', slot: null, show: { p: 30 }, mods: [{ stat: 'damage', mul: 1.3, when: { targetStatus: 'stun' } }] },
  { id: 'perc_rintocco', timbro: 'percussioni', slot: null, show: { d: 6 }, reactions: [{ on: 'beat', every: 2, effects: [{ do: 'explode', radius: 32, damage: 6, at: 'self' }] }] },
  { id: 'perc_ostinato', timbro: 'percussioni', slot: null, show: { p: 60 }, mods: [{ stat: 'stunDuration', mul: 1.6 }] },
  { id: 'perc_cassa', timbro: 'percussioni', slot: null, show: { n: 25 }, mods: [{ stat: 'maxHp', add: 25 }] },

  // ── Coro: Segno e Voci ─────────────────────────────────────────────────
  { id: 'coro_canto', timbro: 'coro', slot: 'attack', reactions: [{ on: 'hit', source: 'player', cond: W, effects: [{ do: 'status', status: 'mark', stacks: 1 }] }] },
  { id: 'coro_passi', timbro: 'coro', slot: 'dash', reactions: [{ on: 'dashEnd', effects: [{ do: 'status', status: 'mark', stacks: 1, area: 50, at: 'self' }] }] },
  { id: 'coro_polifonia', timbro: 'coro', slot: 'voice', show: { p: 25 }, mods: [{ stat: 'echoDamage', mul: 1.25 }] },
  { id: 'coro_responsorio', timbro: 'coro', slot: 'chord', show: { d: 8 }, reactions: [{ on: 'chord', effects: [{ do: 'nova', count: 6, damage: 8, speed: 160 }] }] },
  { id: 'coro_antifona', timbro: 'coro', slot: null, show: { p: 100 }, mods: [{ stat: 'chordWindow', mul: 2 }] },
  { id: 'coro_cantoria', timbro: 'coro', slot: null, show: { p: 25 }, mods: [{ stat: 'damage', mul: 1.25, when: { targetStatus: 'mark', source: 'voice' } }] },
  { id: 'coro_salmodia', timbro: 'coro', slot: null, show: { n: 1 }, reactions: [{ on: 'chord', effects: [{ do: 'heal', amount: 1 }] }] },
  { id: 'coro_kyrie', timbro: 'coro', slot: null, show: { d: 16 }, reactions: [{ on: 'kill', cond: { targetStatus: 'mark' }, effects: [{ do: 'explode', radius: 30, damage: 16 }] }] },

  // ── Duetti ─────────────────────────────────────────────────────────────
  { id: 'duo_saetta', timbro: 'ottoni', duo: ['ottoni', 'organo'], slot: null, show: { n: 2 }, reactions: [{ on: 'hit', cond: { kinds: ['chain'] }, effects: [{ do: 'status', status: 'burn', stacks: 2 }] }] },
  { id: 'duo_cauterio', timbro: 'ottoni', duo: ['ottoni', 'archi'], slot: null, show: { p: 40 }, mods: [{ stat: 'damage', mul: 1.4, when: { targetStatus: ['burn', 'bleed'] } }] },
  { id: 'duo_tuono', timbro: 'organo', duo: ['organo', 'percussioni'], slot: null, show: { p: 100 }, mods: [{ stat: 'damage', mul: 2, when: { targetStatus: 'stun', kinds: ['chain'] } }] },
  { id: 'duo_linfa_rossa', timbro: 'legni', duo: ['legni', 'archi'], slot: null, show: { n: 1 }, reactions: [{ on: 'hit', cond: { targetStatus: 'bleed', kinds: ['weapon'] }, effects: [{ do: 'status', status: 'poison', stacks: 1 }] }] },
  {
    id: 'duo_processione', timbro: 'coro', duo: ['coro', 'percussioni'], slot: null, show: { d: 20 },
    reactions: [{ on: 'chord', effects: [{ do: 'explode', radius: 50, damage: 20 }, { do: 'status', status: 'stun', stacks: 1, area: 50 }] }],
  },
  { id: 'duo_inno', timbro: 'coro', duo: ['coro', 'organo'], slot: null, show: { d: 14 }, fixed: { j: 3 }, reactions: [{ on: 'kill', source: 'voice', effects: [{ do: 'chain', jumps: 3, damage: 14, range: 90 }] }] },
  { id: 'duo_fumo_acre', timbro: 'legni', duo: ['legni', 'ottoni'], slot: null, show: { n: 4 }, reactions: [{ on: 'kill', cond: { targetStatus: 'burn' }, effects: [{ do: 'status', status: 'poison', stacks: 4, area: 40 }] }] },
  {
    id: 'duo_lacrimosa', timbro: 'archi', duo: ['archi', 'coro'], slot: null, show: { n: 3 },
    reactions: [{ on: 'hit', source: 'voice', cond: { crit: true }, effects: [{ do: 'status', status: 'bleed', stacks: 3 }, { do: 'status', status: 'mark', stacks: 1 }] }],
  },
];

export const BOON_BY_ID: Record<string, BoonDef> = Object.fromEntries(BOONS.map((b) => [b.id, b]));
