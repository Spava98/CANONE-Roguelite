import type { Modifiers } from '../game/effects/types';
import type { WeaponId } from './weapons';

export type RelicRarity = 'common' | 'rare' | 'legendary' | 'dissonance' | 'fusion';

export interface RelicDef extends Modifiers {
  id: string;
  rarity: RelicRarity;
  /** Cambia il modo di giocare (condizione o regola nuova), non è solo un +X%. */
  rule?: boolean;
  /** Compare solo con questo Strumento. */
  weapon?: WeaponId;
}

export const RELIC_RARITY_COLOR: Record<RelicRarity, string> = {
  common: '#c8d0ff',
  rare: '#6fd6ff',
  legendary: '#ffcf5c',
  dissonance: '#b05cff',
  fusion: '#ffffff',
};

const W = ['weapon' as const];

/** Reliquie che si trovano nelle stanze, nei negozi e negli eventi. Testi in i18n: `relic.<id>.name` e `.desc`. */
export const RELICS: RelicDef[] = [
  // ── Comuni ─────────────────────────────────────────────────────────────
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
  { id: 'crine_di_cavallo', rarity: 'common', mods: [{ stat: 'critMult', add: 0.3 }] },
  { id: 'sale_amaro', rarity: 'common', mods: [{ stat: 'poisonDamage', mul: 1.3 }] },
  { id: 'lama_di_ottone', rarity: 'common', mods: [{ stat: 'bleedDamage', mul: 1.3 }] },
  { id: 'mazzuolo', rarity: 'common', mods: [{ stat: 'stunDuration', mul: 1.4 }] },
  { id: 'incenso', rarity: 'common', mods: [{ stat: 'chordWindow', add: 2 }] },
  { id: 'carta_da_musica', rarity: 'common', mods: [{ stat: 'maxHp', add: 15 }, { stat: 'speed', mul: 1.05 }] },
  { id: 'pietra_focaia', rarity: 'common', reactions: [{ on: 'hit', chance: 0.5, cond: { kinds: ['effect'] }, effects: [{ do: 'status', status: 'burn', stacks: 1 }] }] },
  { id: 'cristallo', rarity: 'common', mods: [{ stat: 'chainJumps', add: 1 }] },
  { id: 'spugna', rarity: 'common', rule: true, mods: [{ stat: 'damage', mul: 1.2, when: { targetStatus: 'wet' } }] },
  { id: 'astuccio', rarity: 'common', reactions: [{ on: 'kill', effects: [{ do: 'notes', amount: 1 }] }] },
  { id: 'corda_di_riserva', rarity: 'common', rule: true, reactions: [{ on: 'damageTaken', effects: [{ do: 'empower', mult: 1.5 }] }] },
  { id: 'feltro', rarity: 'common', mods: [{ stat: 'damageFlat', add: 3 }] },
  { id: 'chiave_di_violino', rarity: 'common', mods: [{ stat: 'fiatoGain', mul: 1.3 }] },
  { id: 'chiave_di_basso', rarity: 'common', mods: [{ stat: 'partituraCost', mul: 0.85 }] },
  { id: 'sordina_di_gomma', rarity: 'common', mods: [{ stat: 'enemyProjSpeed', mul: 0.85 }] },
  { id: 'risonatore', rarity: 'common', mods: [{ stat: 'weaponRange', mul: 1.15 }] },
  { id: 'faretra', rarity: 'common', weapon: 'arco', mods: [{ stat: 'chargeSpeed', mul: 1.25 }] },
  { id: 'pendolino', rarity: 'common', weapon: 'metronomo', mods: [{ stat: 'beamRange', mul: 1.3 }] },
  { id: 'diapason_d_argento', rarity: 'common', weapon: 'diapason', mods: [{ stat: 'parryWindow', add: 4 }] },
  { id: 'batacchio', rarity: 'common', weapon: 'campane', mods: [{ stat: 'bellRadius', mul: 1.25 }] },
  { id: 'punta_d_acciaio', rarity: 'common', weapon: 'arco', mods: [{ stat: 'arrowPierce', add: 1 }] },
  { id: 'molla_d_acciaio', rarity: 'common', weapon: 'metronomo', mods: [{ stat: 'pulseDamage', mul: 1.3 }] },
  { id: 'colla_di_pesce', rarity: 'common', weapon: 'arco', mods: [{ stat: 'detonateDamage', mul: 1.4 }] },
  { id: 'fazzoletto', rarity: 'common', reactions: [{ on: 'roomClear', effects: [{ do: 'heal', amount: 3 }] }] },
  { id: 'moneta_forata', rarity: 'common', mods: [{ stat: 'shopPrice', mul: 0.85 }] },
  { id: 'bottiglia', rarity: 'common', reactions: [{ on: 'hit', chance: 0.25, effects: [{ do: 'status', status: 'wet', stacks: 1 }] }] },
  { id: 'zolfanello', rarity: 'common', reactions: [{ on: 'dash', effects: [{ do: 'status', status: 'burn', stacks: 1, area: 30 }] }] },
  { id: 'pigna', rarity: 'common', reactions: [{ on: 'hit', cond: { crit: true }, effects: [{ do: 'status', status: 'poison', stacks: 2 }] }] },

  // ── Rare ───────────────────────────────────────────────────────────────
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
  { id: 'staccato', rarity: 'rare', rule: true, flags: ['staccato'] },
  { id: 'ostinato_rosso', rarity: 'rare', rule: true, flags: ['focus'] },
  { id: 'canone_inverso', rarity: 'rare', rule: true, flags: ['echoFlip'] },
  { id: 'catena_di_note', rarity: 'rare', rule: true, reactions: [{ on: 'kill', cond: { kinds: ['chord'] }, effects: [{ do: 'fiato', amount: 25 }] }] },
  { id: 'pedale_di_risonanza', rarity: 'rare', mods: [{ stat: 'statusDuration', mul: 2 }] },
  { id: 'respirazione_circolare', rarity: 'rare', rule: true, flags: ['fiatoRefund'] },
  { id: 'vetro_di_murano', rarity: 'rare', rule: true, reactions: [{ on: 'hit', cond: { crit: true }, effects: [{ do: 'explode', radius: 22, damage: 10 }] }] },
  { id: 'ancora', rarity: 'rare', rule: true, flags: ['immovable'], mods: [{ stat: 'speed', mul: 0.9 }] },
  { id: 'nota_tenuta', rarity: 'rare', rule: true, reactions: [{ on: 'chord', effects: [{ do: 'zone', radius: 30, damage: 5, beats: 3 }] }] },
  { id: 'specchio_rotto', rarity: 'rare', rule: true, reactions: [{ on: 'damageTaken', effects: [{ do: 'explode', radius: 30, damage: 18, at: 'voices' }] }] },
  { id: 'campanella_d_argento', rarity: 'rare', rule: true, reactions: [{ on: 'beat', effects: [{ do: 'explode', radius: 22, damage: 5, at: 'voices' }] }] },
  { id: 'zampogna', rarity: 'rare', mods: [{ stat: 'poisonMax', add: 20 }, { stat: 'poisonDamage', mul: 1.1 }] },
  { id: 'lingua_di_fuoco', rarity: 'rare', reactions: [{ on: 'kill', cond: { targetStatus: 'burn' }, effects: [{ do: 'spread', status: 'burn', radius: 50 }] }] },
  { id: 'sasso_di_fiume', rarity: 'rare', rule: true, reactions: [{ on: 'hit', chance: 0.3, cond: { targetStatus: 'wet', kinds: W }, effects: [{ do: 'status', status: 'stun', stacks: 1 }] }] },
  { id: 'filo_spinato', rarity: 'rare', rule: true, reactions: [{ on: 'damageTaken', effects: [{ do: 'status', status: 'bleed', stacks: 4 }] }] },
  { id: 'diapason_gemello', rarity: 'rare', rule: true, weapon: 'diapason', reactions: [{ on: 'hit', source: 'player', cond: { heavy: true, kinds: W }, effects: [{ do: 'shot', count: 3, damage: 10, speed: 260, spread: 0.25 }] }] },
  { id: 'arco_composito', rarity: 'rare', rule: true, weapon: 'arco', flags: ['arrowSplit'] },
  { id: 'campana_maggiore', rarity: 'rare', rule: true, weapon: 'campane', mods: [{ stat: 'bellMax', add: -1 }, { stat: 'bellDamage', mul: 2 }] },
  { id: 'metronomo_d_oro', rarity: 'rare', rule: true, weapon: 'metronomo', flags: ['streakKeep'] },
  { id: 'sale_da_bagno', rarity: 'rare', rule: true, flags: ['poolHeal'] },
  { id: 'mano_sinistra', rarity: 'rare', rule: true, reactions: [{ on: 'chord', every: 3, effects: [{ do: 'explode', radius: 40, damage: 22 }] }] },
  { id: 'cappio_di_seta', rarity: 'rare', reactions: [{ on: 'hit', chance: 0.2, effects: [{ do: 'status', status: 'frail', stacks: 1 }] }] },

  // ── Leggendarie ────────────────────────────────────────────────────────
  { id: 'fuga_perpetua', rarity: 'legendary', mods: [{ stat: 'voices', add: 2 }, { stat: 'echoDamage', mul: 0.65 }] },
  { id: 'accordo_perfetto', rarity: 'legendary', rule: true, flags: ['chordAnyVoice'] },
  { id: 'corona', rarity: 'legendary', rule: true, flags: ['fermata'] },
  {
    id: 'requiem', rarity: 'legendary', rule: true,
    reactions: [{ on: 'kill', effects: [{ do: 'delay', beats: 1, effects: [{ do: 'explode', radius: 30, damage: 20 }] }] }],
  },
  { id: 'orchestra', rarity: 'legendary', rule: true, mods: [{ stat: 'voices', perTimbro: 1, cap: 3 }] },
  { id: 'bacchetta_del_direttore', rarity: 'legendary', rule: true, reactions: [{ on: 'beat', every: 4, effects: [{ do: 'chordAt', range: 160 }] }] },
  {
    id: 'tempesta', rarity: 'legendary', rule: true,
    reactions: [{ on: 'hit', cond: { kinds: ['chain'] }, effects: [{ do: 'status', status: 'wet', stacks: 1 }, { do: 'status', status: 'burn', stacks: 1 }] }],
  },
  { id: 'cuore_di_pietra', rarity: 'legendary', rule: true, flags: ['noHeal'], mods: [{ stat: 'damage', perRoomClear: 0.05 }] },
  { id: 'metamorfosi', rarity: 'legendary', rule: true, mods: [{ stat: 'statusStacks', mul: 2 }] },
  { id: 'il_silenzio', rarity: 'legendary', rule: true, reactions: [{ on: 'beat', every: 8, effects: [{ do: 'freeze', ticks: 24 }] }] },
  { id: 'arpa_eolia', rarity: 'legendary', rule: true, flags: ['currentsHurt'] },
  { id: 'sinfonia', rarity: 'legendary', rule: true, mods: [{ stat: 'damage', perRoomChord: 0.01, cap: 0.5 }] },
  { id: 'voce_bianca', rarity: 'legendary', rule: true, mods: [{ stat: 'echoDamage', mul: 2 }, { stat: 'playerDamage', mul: 0.5 }] },
  { id: 'gesto_muto', rarity: 'legendary', rule: true, mods: [{ stat: 'playerDamage', mul: 0 }, { stat: 'echoDamage', mul: 3 }] },
];

/** Dissonanze: maledizioni con contropartita. Arrivano dalle porte maledette e dagli eventi. */
export const DISSONANCES: RelicDef[] = [
  { id: 'monodia', rarity: 'dissonance', rule: true, mods: [{ stat: 'voices', add: -5 }, { stat: 'damage', mul: 2 }] },
  { id: 'fortissimo', rarity: 'dissonance', mods: [{ stat: 'damageTaken', mul: 1.5 }, { stat: 'chordDamage', mul: 2 }] },
  { id: 'pianissimo', rarity: 'dissonance', mods: [{ stat: 'damage', mul: 0.75 }, { stat: 'critChance', add: 0.25 }] },
  { id: 'accelerando', rarity: 'dissonance', mods: [{ stat: 'enemySpeed', mul: 1.2 }, { stat: 'notesGain', mul: 1.3 }] },
  { id: 'rubato', rarity: 'dissonance', flags: ['dashEmpower'], mods: [{ stat: 'dashCooldown', mul: 1.4 }, { stat: 'damage', mul: 1.15 }] },
  { id: 'tritono', rarity: 'dissonance', rule: true, flags: ['noHeal'], mods: [{ stat: 'voices', add: 2 }] },
  { id: 'stonatura', rarity: 'dissonance', mods: [{ stat: 'enemyProjSpeed', mul: 1.3 }, { stat: 'critMult', add: 1 }] },
  { id: 'respiro_corto', rarity: 'dissonance', rule: true, flags: ['fiatoRoomFill'], mods: [{ stat: 'fiatoGain', mul: 0.6 }] },
  { id: 'pedale_inceppato', rarity: 'dissonance', mods: [{ stat: 'speed', mul: 0.8 }, { stat: 'damage', mul: 1.3 }] },
  { id: 'eco_tardiva', rarity: 'dissonance', mods: [{ stat: 'echoDelayBeats', add: 2 }, { stat: 'echoDamage', mul: 1.6 }] },
  { id: 'cassa_vuota', rarity: 'dissonance', mods: [{ stat: 'notesGain', mul: 0 }, { stat: 'shopPrice', mul: 0.5 }] },
  { id: 'spartito_strappato', rarity: 'dissonance', rule: true, flags: ['twoBoonOptions'] },
];

/** Reliquie fuse: nascono da due reliquie precise, a fine stanza. */
export const FUSION_RELICS: RelicDef[] = [
  { id: 'accendino_voltaico', rarity: 'fusion', reactions: [{ on: 'hit', chance: 0.25, effects: [{ do: 'status', status: 'burn', stacks: 2 }, { do: 'status', status: 'charge', stacks: 1 }] }] },
  { id: 'coro_pieno', rarity: 'fusion', mods: [{ stat: 'voices', add: 1 }, { stat: 'echoDamage', mul: 1.5 }] },
  { id: 'organo_a_canne', rarity: 'fusion', mods: [{ stat: 'chordRadius', mul: 1.6 }, { stat: 'chordDamage', mul: 2 }] },
  { id: 'colofonia_d_oro', rarity: 'fusion', mods: [{ stat: 'damage', mul: 1.2 }, { stat: 'critChance', add: 0.15 }, { stat: 'critMult', add: 0.5 }] },
  {
    id: 'moto_perpetuo', rarity: 'fusion', mods: [{ stat: 'dashCooldown', mul: 0.6 }],
    reactions: [{ on: 'kill', source: 'player', effects: [{ do: 'resetDash' }] }], dashStrike: { damage: 10, effects: [] },
  },
  {
    id: 'acquasanta', rarity: 'fusion', mods: [{ stat: 'maxHp', add: 20 }],
    reactions: [{ on: 'roomEnter', effects: [{ do: 'heal', amount: 8 }] }, { on: 'roomClear', effects: [{ do: 'heal', amount: 8 }] }],
  },
  {
    id: 'dies_irae', rarity: 'fusion',
    reactions: [
      { on: 'kill', effects: [{ do: 'delay', beats: 1, effects: [{ do: 'explode', radius: 30, damage: 30 }] }] },
      { on: 'echoDash', effects: [{ do: 'explode', radius: 26, damage: 24 }] },
    ],
  },
  {
    id: 'cristallo_di_sangue', rarity: 'fusion',
    mods: [{ stat: 'damage', mul: 1.5 }, { stat: 'maxHp', add: -30 }, { stat: 'damage', mul: 1.8, when: { hpBelow: 0.4 } }],
  },
];

/** Ricette di fusione: quando possiedi entrambe le reliquie, a fine stanza diventano una. */
export const FUSIONS: { into: string; from: [string, string] }[] = [
  { into: 'accendino_voltaico', from: ['candela', 'pila'] },
  { into: 'coro_pieno', from: ['sordino_rotto', 'canone_doppio'] },
  { into: 'organo_a_canne', from: ['ottavino', 'cassa_armonica'] },
  { into: 'colofonia_d_oro', from: ['colofonia', 'pece_greca'] },
  { into: 'moto_perpetuo', from: ['metronomo_tascabile', 'ritornello'] },
  { into: 'acquasanta', from: ['spartito_bagnato', 'fazzoletto'] },
  { into: 'dies_irae', from: ['requiem', 'eco_detonante'] },
  { into: 'cristallo_di_sangue', from: ['vetro_cantante', 'sangue_freddo'] },
];

export const ALL_RELICS: RelicDef[] = [...RELICS, ...DISSONANCES, ...FUSION_RELICS];
export const RELIC_BY_ID: Record<string, RelicDef> = Object.fromEntries(ALL_RELICS.map((r) => [r.id, r]));
