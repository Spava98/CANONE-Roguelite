import type { Modifiers } from '../game/effects/types';

export type RelicRarity = 'common' | 'rare' | 'legendary';

export interface RelicDef extends Modifiers {
  id: string;
  rarity: RelicRarity;
  /** Cambia il modo di giocare (condizione o regola nuova), non è solo un +X%. */
  rule?: boolean;
}

export const RELIC_RARITY_COLOR: Record<RelicRarity, string> = {
  common: '#c8d0ff',
  rare: '#6fd6ff',
  legendary: '#ffcf5c',
};

/** Nomi e descrizioni sono in i18n: `relic.<id>.name` e `relic.<id>.desc`. */
export const RELICS: RelicDef[] = [
  // Comuni
  { id: 'colofonia', rarity: 'common', mods: [{ stat: 'damage', mul: 1.15 }] },
  { id: 'metronomo_tascabile', rarity: 'common', mods: [{ stat: 'dashCooldown', mul: 0.75 }] },
  { id: 'corda_di_budello', rarity: 'common', mods: [{ stat: 'maxHp', add: 25 }] },
  { id: 'sordino_rotto', rarity: 'common', mods: [{ stat: 'echoDamage', mul: 1.3 }] },
  { id: 'leggio', rarity: 'common', mods: [{ stat: 'speed', mul: 1.1 }] },
  { id: 'pece_greca', rarity: 'common', mods: [{ stat: 'critChance', add: 0.1 }] },
  { id: 'ottavino', rarity: 'common', mods: [{ stat: 'chordRadius', mul: 1.4 }] },
  { id: 'cassa_armonica', rarity: 'common', mods: [{ stat: 'chordDamage', mul: 1.5 }] },
  { id: 'spartito_bagnato', rarity: 'common', reactions: [{ on: 'roomEnter', effects: [{ do: 'heal', amount: 6 }] }] },
  { id: 'obolo', rarity: 'common', mods: [{ stat: 'notesGain', mul: 1.3 }] },
  { id: 'plettro', rarity: 'common', mods: [{ stat: 'heavyDamage', mul: 1.4 }] },
  { id: 'ancia', rarity: 'common', rule: true, flags: ['dashEmpower'] },
  { id: 'candela', rarity: 'common', reactions: [{ on: 'hit', chance: 0.15, effects: [{ do: 'status', status: 'burn', stacks: 1 }] }] },
  { id: 'pila', rarity: 'common', reactions: [{ on: 'hit', chance: 0.15, effects: [{ do: 'status', status: 'charge', stacks: 1 }] }] },
  { id: 'pelle_di_tamburo', rarity: 'common', mods: [{ stat: 'damageTaken', mul: 0.85 }] },
  { id: 'ritornello', rarity: 'common', rule: true, reactions: [{ on: 'kill', source: 'player', effects: [{ do: 'resetDash' }] }] },

  // Rare
  { id: 'canone_doppio', rarity: 'rare', mods: [{ stat: 'voices', add: 1 }] },
  { id: 'controtempo', rarity: 'rare', rule: true, mods: [{ stat: 'echoDelayBeats', add: -1 }] },
  { id: 'eco_detonante', rarity: 'rare', rule: true, reactions: [{ on: 'echoDash', effects: [{ do: 'explode', radius: 26, damage: 14 }] }] },
  { id: 'coro_di_braci', rarity: 'rare', rule: true, reactions: [{ on: 'chord', effects: [{ do: 'status', status: 'burn', stacks: 3, area: 'event' }] }] },
  { id: 'sangue_freddo', rarity: 'rare', rule: true, mods: [{ stat: 'damage', mul: 1.5, when: { hpBelow: 0.4 } }] },
  { id: 'vetro_cantante', rarity: 'rare', mods: [{ stat: 'damage', mul: 1.4 }, { stat: 'maxHp', add: -30 }] },
  { id: 'pendolo', rarity: 'rare', rule: true, mods: [{ stat: 'onBeatDamage', mul: 1.6 }] },
  { id: 'specchio_d_acqua', rarity: 'rare', rule: true, flags: ['echoMirror'] },
  { id: 'fendente_riflesso', rarity: 'rare', rule: true, flags: ['reflectProjectiles'] },
  { id: 'onda_portante', rarity: 'rare', rule: true, flags: ['waveRider'] },

  // Leggendarie
  { id: 'fuga_perpetua', rarity: 'legendary', mods: [{ stat: 'voices', add: 2 }, { stat: 'echoDamage', mul: 0.65 }] },
  { id: 'accordo_perfetto', rarity: 'legendary', rule: true, flags: ['chordAnyVoice'] },
  { id: 'corona', rarity: 'legendary', rule: true, flags: ['fermata'] },
  {
    id: 'requiem', rarity: 'legendary', rule: true,
    reactions: [{ on: 'kill', effects: [{ do: 'delay', beats: 1, effects: [{ do: 'explode', radius: 30, damage: 20 }] }] }],
  },
];

export const RELIC_BY_ID: Record<string, RelicDef> = Object.fromEntries(RELICS.map((r) => [r.id, r]));
