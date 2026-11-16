import type { StatusId } from '../../data/statuses';

/** Statistiche del giocatore modificabili da reliquie e doni. */
export type StatId =
  | 'damage' | 'echoDamage' | 'heavyDamage' | 'onBeatDamage' | 'critChance' | 'critMult'
  | 'speed' | 'dashCooldown' | 'maxHp' | 'damageTaken'
  | 'chordDamage' | 'chordRadius' | 'chordWindow' | 'voices' | 'echoDelayBeats'
  | 'notesGain' | 'burnDamage' | 'statusDuration' | 'chainDamage' | 'chainJumps'
  | 'bleedDamage' | 'poisonDamage' | 'stunDuration' | 'reactionDamage'
  | 'shopPrice' | 'damageFlat' | 'enemyProjSpeed' | 'statusStacks' | 'parryWindow' | 'poisonMax' | 'enemySpeed'
  | 'playerDamage' | 'weaponRange' | 'chargeSpeed' | 'arrowPierce' | 'detonateDamage'
  | 'bellMax' | 'bellRadius' | 'bellDamage' | 'beamRange' | 'pulseDamage'
  | 'fiatoGain' | 'partituraCost';

/** Origine di un colpo: decide moltiplicatori, hitstop e probabilità di innesco degli effetti. */
export type HitKind = 'weapon' | 'dash' | 'chord' | 'effect' | 'chain' | 'status' | 'wave' | 'reflect';

/** Condizione valutata al momento dell'evento. Tutti i campi presenti devono essere veri. */
export interface Condition {
  /** Vita del giocatore sotto questa frazione del massimo. */
  hpBelow?: number;
  /** Il bersaglio ha almeno un cumulo di questo stato (o di tutti, se è un elenco). */
  targetStatus?: StatusId | StatusId[];
  /** Solo colpi critici. */
  crit?: boolean;
  /** Solo colpi del giocatore o solo delle Voci. */
  source?: 'player' | 'voice';
  /** Il giocatore non si muove da almeno un battito. */
  still?: boolean;
  /** Solo colpi pesanti (ultimo colpo della combo). */
  heavy?: boolean;
  /** Solo questi tipi di colpo. */
  kinds?: HitKind[];
}

/** Modificatore di statistica. Con `when` vale solo per il danno e solo se la condizione è vera. */
export interface StatMod {
  stat: StatId;
  add?: number;
  mul?: number;
  when?: Condition;
  /** Solo per il danno: +x per ogni nemico ucciso nella stanza in corso (crescita). */
  perRoomKill?: number;
  /** Solo per il danno: +x per ogni stanza ripulita nella run. */
  perRoomClear?: number;
  /** Solo per il danno: +x per ogni Accordo nella stanza in corso. */
  perRoomChord?: number;
  /** Aggiunta per ogni Timbro diverso posseduto. */
  perTimbro?: number;
  /** Tetto delle crescite qui sopra. */
  cap?: number;
}

export type Trigger =
  | 'hit' | 'kill' | 'dash' | 'dashEnd' | 'echoAct' | 'echoDash' | 'chord'
  | 'damageTaken' | 'roomEnter' | 'roomClear' | 'beat' | 'parry';

/** Dove si centra un effetto: sulla posizione dell'evento o sul giocatore. */
export type Place = 'event' | 'self' | 'voices';

/** I "verbi" con cui si compongono reliquie e doni. */
export type EffectDef =
  | { do: 'explode'; radius: number; damage: number; at?: Place; perStack?: StatusId }
  | { do: 'strike'; damage: number; perStack?: StatusId | StatusId[]; mult?: number }
  | { do: 'spread'; status: StatusId; radius: number }
  | { do: 'status'; status: StatusId; stacks: number; area?: number | 'event'; target?: 'target' | 'nearest'; at?: Place }
  | { do: 'chain'; jumps: number; damage: number; range: number; hitTarget?: boolean; at?: Place; onlyMarked?: boolean }
  | { do: 'heal'; amount: number }
  | { do: 'resetDash' }
  | { do: 'notes'; amount: number }
  | { do: 'delay'; beats: number; effects: EffectDef[] }
  | { do: 'nova'; count: number; damage: number; speed: number; at?: Place }
  | { do: 'empower'; mult: number }
  | { do: 'fiato'; amount: number }
  | { do: 'shot'; count: number; damage: number; speed: number; spread: number }
  | { do: 'freeze'; ticks: number }
  | { do: 'chordAt'; range: number }
  | { do: 'zone'; radius: number; damage: number; beats: number; status?: StatusId; stacks?: number };

/** Reazione a un evento di combattimento. */
export interface Reaction {
  on: Trigger;
  /** Chi ha causato l'evento: il giocatore, una Voce o chiunque (predefinito). */
  source?: 'player' | 'voice' | 'any';
  chance?: number;
  /** Si attiva una volta ogni N occorrenze. */
  every?: number;
  cond?: Condition;
  effects: EffectDef[];
}

/** Regole speciali che cambiano il modo di giocare; interpretate in punti precisi del codice. */
export type Flag =
  | 'echoMirror' | 'chordAnyVoice' | 'reflectProjectiles' | 'waveRider' | 'dashEmpower' | 'fermata'
  | 'arrowSplit' | 'streakKeep'
  | 'staccato' | 'focus' | 'echoFlip' | 'fiatoRefund' | 'immovable' | 'poolHeal' | 'noHeal'
  | 'currentsHurt' | 'twoBoonOptions' | 'fiatoRoomFill';

/** Lo scatto colpisce i nemici attraversati (anche quando lo ripete una Voce). */
export interface DashStrike {
  damage: number;
  effects: EffectDef[];
}

/** Ciò che una reliquia o un dono porta con sé. */
export interface Modifiers {
  mods?: StatMod[];
  reactions?: Reaction[];
  flags?: Flag[];
  dashStrike?: DashStrike;
}
