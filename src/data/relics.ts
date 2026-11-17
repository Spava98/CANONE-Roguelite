import type { Modifiers } from '../game/effects/types';
import type { WeaponId } from './weapons';

export type RelicRarity = 'common' | 'rare' | 'legendary' | 'unique' | 'dissonance' | 'fusion';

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
  unique: '#ff8ad8',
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
  { id: 'feltro', rarity: 'common', mods: [{ stat: 'damageFlat', add: 2 }] },
  { id: 'chiave_di_violino', rarity: 'common', mods: [{ stat: 'fiatoGain', mul: 1.3 }] },
  { id: 'chiave_di_basso', rarity: 'common', mods: [{ stat: 'partituraCost', mul: 0.85 }] },
  { id: 'sordina_di_gomma', rarity: 'common', mods: [{ stat: 'enemyProjSpeed', mul: 0.85 }] },
  { id: 'risonatore', rarity: 'common', mods: [{ stat: 'weaponRange', mul: 1.15 }] },
  { id: 'faretra', rarity: 'common', weapon: 'arco', mods: [{ stat: 'chargeSpeed', mul: 1.15 }] },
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
  { id: 'campana_maggiore', rarity: 'rare', rule: true, weapon: 'campane', mods: [{ stat: 'bellMax', add: -1 }, { stat: 'bellDamage', mul: 2.5 }] },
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
  // ── M3: reliquie dei nuovi biomi ───────────────────────────────────────
  { id: 'ottone_lucido', rarity: 'common', mods: [{ stat: 'damage', mul: 1.08 }, { stat: 'speed', mul: 1.05 }] },
  { id: 'bocchino', rarity: 'common', mods: [{ stat: 'echoDamage', mul: 1.2 }, { stat: 'chordDamage', mul: 1.2 }] },
  { id: 'valvola', rarity: 'common', mods: [{ stat: 'dashCooldown', mul: 0.85 }, { stat: 'maxHp', add: 10 }] },
  { id: 'sordina_d_ottone', rarity: 'common', mods: [{ stat: 'damageTaken', mul: 0.9 }] },
  { id: 'campanello', rarity: 'common', rule: true, reactions: [{ on: 'roomEnter', effects: [{ do: 'fiato', amount: 30 }] }] },
  { id: 'pagina_strappata', rarity: 'common', mods: [{ stat: 'critChance', add: 0.06 }, { stat: 'critMult', add: 0.2 }] },
  { id: 'inchiostro_seppia', rarity: 'common', reactions: [{ on: 'hit', chance: 0.12, effects: [{ do: 'status', status: 'poison', stacks: 1 }] }] },
  { id: 'ceralacca_rossa', rarity: 'common', reactions: [{ on: 'hit', chance: 0.12, effects: [{ do: 'status', status: 'bleed', stacks: 1 }] }] },
  { id: 'nastro_di_seta', rarity: 'common', mods: [{ stat: 'chordWindow', add: 1 }, { stat: 'chordRadius', mul: 1.2 }] },
  { id: 'rintocco_d_argento', rarity: 'common', rule: true, reactions: [{ on: 'kill', every: 5, effects: [{ do: 'nova', count: 6, damage: 10, speed: 140 }] }] },
  { id: 'bacchetta', rarity: 'common', rule: true, mods: [{ stat: 'onBeatDamage', mul: 1.15 }] },
  { id: 'corda_tesa', rarity: 'common', mods: [{ stat: 'weaponRange', mul: 1.1 }, { stat: 'heavyDamage', mul: 1.15 }] },
  { id: 'lume', rarity: 'common', rule: true, reactions: [{ on: 'roomClear', effects: [{ do: 'heal', amount: 4 }] }] },
  { id: 'polvere_di_gesso', rarity: 'common', mods: [{ stat: 'stunDuration', mul: 1.3 }, { stat: 'statusDuration', mul: 1.1 }] },
  { id: 'cuscinetto', rarity: 'common', mods: [{ stat: 'maxHp', add: 20 }] },
  { id: 'tappo_di_sughero', rarity: 'common', mods: [{ stat: 'enemyProjSpeed', mul: 0.9 }, { stat: 'damageTaken', mul: 0.95 }] },
  { id: 'segnalibro_rosso', rarity: 'common', mods: [{ stat: 'notesGain', mul: 1.2 }, { stat: 'shopPrice', mul: 0.92 }] },
  { id: 'mantice_piccolo', rarity: 'common', mods: [{ stat: 'fiatoGain', mul: 1.2 }, { stat: 'partituraCost', mul: 0.92 }] },
  { id: 'grafite', rarity: 'common', mods: [{ stat: 'damageFlat', add: 2 }, { stat: 'critChance', add: 0.04 }] },
  { id: 'fiala_d_acqua', rarity: 'common', reactions: [{ on: 'hit', chance: 0.15, cond: { kinds: ['weapon'] }, effects: [{ do: 'status', status: 'wet', stacks: 1 }] }] },
  { id: 'scintilla', rarity: 'common', rule: true, reactions: [{ on: 'dash', effects: [{ do: 'status', status: 'burn', stacks: 1, area: 30, at: 'self' }] }] },
  { id: 'bussola', rarity: 'common', mods: [{ stat: 'speed', mul: 1.08 }, { stat: 'dashCooldown', mul: 0.92 }] },
  { id: 'tamburello', rarity: 'common', rule: true, reactions: [{ on: 'chord', effects: [{ do: 'fiato', amount: 6 }] }] },
  { id: 'lente', rarity: 'common', mods: [{ stat: 'critMult', add: 0.25 }] },
  { id: 'ciocca_di_crine', rarity: 'common', mods: [{ stat: 'echoDamage', mul: 1.25 }] },
  { id: 'pendolo_tascabile', rarity: 'common', rule: true, reactions: [{ on: 'beat', every: 8, effects: [{ do: 'empower', mult: 1.3 }] }] },
  { id: 'trama', rarity: 'common', mods: [{ stat: 'reactionDamage', mul: 1.3 }] },
  { id: 'cerotto', rarity: 'common', rule: true, reactions: [{ on: 'damageTaken', chance: 0.3, effects: [{ do: 'heal', amount: 3 }] }] },
  { id: 'chiodo', rarity: 'common', mods: [{ stat: 'bleedDamage', mul: 1.25 }, { stat: 'poisonDamage', mul: 1.15 }] },
  { id: 'bottone_d_oro', rarity: 'common', reactions: [{ on: 'kill', chance: 0.1, effects: [{ do: 'notes', amount: 2 }] }] },
  { id: 'fiammifero', rarity: 'common', mods: [{ stat: 'burnDamage', mul: 1.3 }] },
  { id: 'sbarra', rarity: 'common', mods: [{ stat: 'chainDamage', mul: 1.3 }] },
  { id: 'colla_d_osso', rarity: 'common', rule: true, mods: [{ stat: 'damage', mul: 1.25, when: { targetStatus: 'stun' } }] },
  { id: 'campanella_di_vetro', rarity: 'common', weapon: 'campane', mods: [{ stat: 'bellRadius', mul: 1.2 }] },
  { id: 'molla', rarity: 'common', weapon: 'metronomo', mods: [{ stat: 'pulseDamage', mul: 1.2 }] },
  { id: 'resina', rarity: 'common', weapon: 'diapason', mods: [{ stat: 'parryWindow', add: 3 }] },
  { id: 'tromba_d_argento', rarity: 'rare', rule: true, reactions: [{ on: 'chord', effects: [{ do: 'nova', count: 8, damage: 14, speed: 150 }] }] },
  { id: 'controcanto', rarity: 'rare', rule: true, mods: [{ stat: 'damage', mul: 1.3, when: { source: 'voice' } }] },
  { id: 'assolo', rarity: 'rare', rule: true, mods: [{ stat: 'damage', mul: 1.4, when: { hpBelow: 0.5 } }] },
  { id: 'timpano', rarity: 'rare', rule: true, reactions: [{ on: 'hit', cond: { heavy: true }, effects: [{ do: 'explode', radius: 30, damage: 14 }] }] },
  { id: 'legatura', rarity: 'rare', mods: [{ stat: 'voices', add: 1 }, { stat: 'echoDamage', mul: 0.85 }] },
  { id: 'fermacarte', rarity: 'rare', rule: true, reactions: [{ on: 'roomEnter', effects: [{ do: 'freeze', ticks: 60 }] }] },
  { id: 'forchetta_d_argento', rarity: 'rare', mods: [{ stat: 'chordDamage', mul: 1.6 }, { stat: 'chordRadius', mul: 1.2 }] },
  { id: 'vetrata', rarity: 'rare', rule: true, reactions: [{ on: 'kill', chance: 0.35, effects: [{ do: 'spread', status: 'burn', radius: 46 }] }] },
  { id: 'campana_di_bronzo', rarity: 'rare', rule: true, reactions: [{ on: 'dashEnd', source: 'player', effects: [{ do: 'explode', radius: 34, damage: 16, at: 'self' }] }] },
  { id: 'rilegatura', rarity: 'rare', mods: [{ stat: 'maxHp', add: 30 }, { stat: 'damageTaken', mul: 0.92 }] },
  { id: 'pentagramma', rarity: 'rare', rule: true, mods: [{ stat: 'damage', add: 0, perRoomChord: 0.03, cap: 0.3 }] },
  { id: 'corista_muto', rarity: 'rare', rule: true, reactions: [{ on: 'echoAct', every: 4, effects: [{ do: 'shot', count: 3, damage: 10, speed: 200, spread: 0.3 }] }] },
  { id: 'eco_di_pietra', rarity: 'rare', rule: true, mods: [{ stat: 'statusStacks', add: 1 }] },
  { id: 'ottava_alta', rarity: 'rare', mods: [{ stat: 'critChance', add: 0.12 }, { stat: 'critMult', add: 0.3 }] },
  { id: 'coda_lunga', rarity: 'rare', reactions: [{ on: 'kill', source: 'player', effects: [{ do: 'fiato', amount: 4 }] }] },
  { id: 'marea', rarity: 'rare', rule: true, reactions: [{ on: 'hit', chance: 0.2, cond: { targetStatus: 'wet' }, effects: [{ do: 'chain', jumps: 2, damage: 10, range: 70 }] }] },
  { id: 'grande_organo', rarity: 'legendary', rule: true, reactions: [{ on: 'beat', every: 4, effects: [{ do: 'nova', count: 10, damage: 12, speed: 130, at: 'self' }] }] },
  { id: 'coro_infinito', rarity: 'legendary', mods: [{ stat: 'voices', add: 1 }, { stat: 'echoDamage', mul: 1.3 }] },
  { id: 'partitura_perduta', rarity: 'legendary', rule: true, mods: [{ stat: 'damage', add: 0, perRoomClear: 0.02, cap: 0.5 }] },
  { id: 'bacchetta_del_maestro', rarity: 'legendary', rule: true, mods: [{ stat: 'onBeatDamage', mul: 1.4 }, { stat: 'chordWindow', add: 2 }] },
  { id: 'campana_d_oro', rarity: 'legendary', rule: true, reactions: [{ on: 'chord', effects: [{ do: 'explode', radius: 50, damage: 30 }] }] },
  { id: 'silenzio_d_oro', rarity: 'legendary', rule: true, reactions: [{ on: 'damageTaken', effects: [{ do: 'freeze', ticks: 90 }, { do: 'empower', mult: 2 }] }] },
  { id: 'fiamma_eterna', rarity: 'legendary', rule: true, mods: [{ stat: 'burnDamage', mul: 1.5 }], reactions: [{ on: 'hit', chance: 0.3, effects: [{ do: 'status', status: 'burn', stacks: 2 }] }] },
  { id: 'manoscritto', rarity: 'legendary', rule: true, mods: [{ stat: 'damage', add: 0, perTimbro: 0.06 }] },
];

/** Dissonanze: maledizioni con contropartita. Arrivano dalle porte maledette e dagli eventi. */
export const DISSONANCES: RelicDef[] = [
  { id: 'monodia', rarity: 'dissonance', rule: true, mods: [{ stat: 'voices', add: -5 }, { stat: 'damage', mul: 2.4 }] },
  { id: 'fortissimo', rarity: 'dissonance', mods: [{ stat: 'damageTaken', mul: 1.35 }, { stat: 'chordDamage', mul: 2.2 }] },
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

/** Reliquie uniche: le lasciano i boss dei biomi e, a volte, le stanze segrete. Non si comprano. */
export const UNIQUE_RELICS: RelicDef[] = [
  { id: 'lacrima_d_organo', rarity: 'unique', rule: true, reactions: [{ on: 'roomEnter', effects: [{ do: 'zone', radius: 70, damage: 6, beats: 16, status: 'wet', stacks: 1 }] }] },
  { id: 'cuore_di_bronzo', rarity: 'unique', rule: true, mods: [{ stat: 'maxHp', add: 35 }], reactions: [{ on: 'damageTaken', effects: [{ do: 'nova', count: 12, damage: 16, speed: 140, at: 'self' }] }] },
  { id: 'ancia_d_oro', rarity: 'unique', rule: true, flags: ['dashEmpower'], mods: [{ stat: 'dashCooldown', mul: 0.7 }] },
  { id: 'voce_rubata', rarity: 'unique', rule: true, mods: [{ stat: 'voices', add: 1 }, { stat: 'chordDamage', mul: 1.5 }] },
  { id: 'indice_proibito', rarity: 'unique', rule: true, mods: [{ stat: 'damage', mul: 1.6, when: { targetStatus: 'mark' } }], reactions: [{ on: 'hit', chance: 0.2, effects: [{ do: 'status', status: 'mark', stacks: 1 }] }] },
  { id: 'battaglio', rarity: 'unique', rule: true, dashStrike: { damage: 24, effects: [{ do: 'status', status: 'stun', stacks: 1 }] } },
  { id: 'metronomo_rotto', rarity: 'unique', rule: true, mods: [{ stat: 'onBeatDamage', mul: 1.6 }, { stat: 'speed', mul: 1.1 }] },
  { id: 'palinsesto_vivo', rarity: 'unique', rule: true, reactions: [{ on: 'kill', effects: [{ do: 'spread', status: 'bleed', radius: 50 }, { do: 'spread', status: 'poison', radius: 50 }] }] },
  { id: 'fanfara_d_oro', rarity: 'unique', rule: true, reactions: [{ on: 'chord', effects: [{ do: 'shot', count: 6, damage: 18, speed: 220, spread: 6.28 }] }] },
  { id: 'ultimo_respiro', rarity: 'unique', rule: true, reactions: [{ on: 'damageTaken', every: 2, cond: { hpBelow: 0.35 }, effects: [{ do: 'heal', amount: 12 }] }] },
];

export const ALL_RELICS: RelicDef[] = [...RELICS, ...UNIQUE_RELICS, ...DISSONANCES, ...FUSION_RELICS];
export const RELIC_BY_ID: Record<string, RelicDef> = Object.fromEntries(ALL_RELICS.map((r) => [r.id, r]));
