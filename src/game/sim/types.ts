import type { EnemyDef } from '../../data/enemies';
import type { StatusId } from '../../data/statuses';
import type { BoonRarity, TimbroId } from '../../data/boons';
import type { EffectDef, HitKind } from '../effects/types';
import type { BossState } from './boss';
import type { EliteDef } from '../../data/elites';

/** Input di un tick di simulazione, già normalizzato e indipendente dal dispositivo. */
export interface InputFrame {
  /** Vettore di movimento, modulo ≤ 1. */
  moveX: number;
  moveY: number;
  /** Direzione di mira unitaria (0,0 = invariata). */
  aimX: number;
  aimY: number;
  attackPressed: boolean;
  attackHeld: boolean;
  dashPressed: boolean;
  interactPressed: boolean;
  /** Abilità speciale dello Strumento (parata, detonazione, campana, battuta). */
  specialPressed: boolean;
  partituraPressed: boolean;
  /** Distanza del puntatore dal giocatore (posa delle campane). */
  aimDist: number;
  /** Opzione scelta in un menu di scelta, -1 se nessuna. */
  choose: number;
}

export const NO_INPUT: InputFrame = {
  moveX: 0, moveY: 0, aimX: 0, aimY: 0,
  attackPressed: false, attackHeld: false, dashPressed: false, interactPressed: false,
  specialPressed: false, partituraPressed: false, aimDist: 60, choose: -1,
};

/** Azioni di uno Strumento: il giocatore le avvia, le Voci le ripetono con lo stesso codice. */
export type ActionKind = 'swing' | 'parry' | 'shoot' | 'detonate' | 'strike' | 'place' | 'beamOn' | 'beamOff' | 'battuta' | 'cancel';
export interface ActionStart {
  kind: ActionKind;
  dx: number;
  dy: number;
  /** Indice della combo, carica dell'arco, distanza della campana... */
  value: number;
}

/** Stato dell'arma di un attore (giocatore o Voce). */
export interface WeaponState {
  act: ActionKind | null;
  t: number;
  idx: number;
  dx: number;
  dy: number;
  value: number;
  /** 0 nessuna, 1 caricamento, 2 attivo, 3 recupero (per il disegno). */
  phase: number;
  hitSet: Set<number>;
  /** Moltiplicatore dell'azione in corso (Ancia spezzata, Corona, parata riuscita). */
  mult: number;
  /** L'azione in corso genera un'onda d'urto al primo impatto (Corona). */
  burst: boolean;
  combo: number;
  comboTimer: number;
  charge: number;
  charging: boolean;
  parry: number;
  cd: number;
  beam: boolean;
  beamTick: number;
  streak: number;
}

/** Chi brandisce uno Strumento: il giocatore (src -1) o una Voce (src = indice). */
export interface Actor {
  src: number;
  x: number;
  y: number;
  aimX: number;
  aimY: number;
  face: number;
  ws: WeaponState;
}

export interface Bell { x: number; y: number; ring: number }

/** Area giocabile della stanza in pixel. */
export const ARENA = { x0: 16, y0: 22, x1: 464, y1: 254 };
export const CENTER = { x: 240, y: 138 };
export const ENTRY = { x: 240, y: 236 };
export const PLAYER_R = 5;
export const MAX_VOICES = 5;

export interface Obstacle { x: number; y: number; r: number; organ?: number; chime?: number; npc?: string }
/** Canna d'organo del Canneto: spara a tempo e colpisce tutti; uno scatto mentre si carica la accorda (salva tua). */
export interface Organ {
  x: number;
  y: number;
  pattern: 'croce' | 'anello' | 'mira' | 'ventaglio';
  every: number;
  offset: number;
  nextFire: number;
  salvo: number;
  tuned: boolean;
}
/** Campana del Campanile: rintocca a tempo e manda un anello d'urto. */
export interface Chime {
  x: number;
  y: number;
  every: number;
  offset: number;
  nextToll: number;
}
/** Anello d'urto che si allarga: si attraversa con lo scatto. Colpisce anche i nemici. */
export interface Toll {
  x: number;
  y: number;
  r: number;
  max: number;
  speed: number;
  width: number;
  damage: number;
  hitPlayer: boolean;
  hitIds: Set<number>;
}
/** Buca nel pavimento: avviso, poi si apre. Aperta, si attraversa solo con lo scatto. */
export interface Pit {
  x: number;
  y: number;
  r: number;
  opensAt: number;
}
/** Zona di silenzio: dentro, quando è attiva, le Voci tacciono e non nascono Accordi. */
export interface Silence {
  x: number;
  y: number;
  r: number;
  /** Periodo in battiti (0 = sempre attiva) e sfasamento. */
  period: number;
  offset: number;
  /** Tick di comparsa e di scomparsa (i boss la telegrafano prima di attivarla). */
  from: number;
  until: number;
}
export interface Pool { x: number; y: number; rx: number; ry: number }
/** Zona di corrente: spinge tutto ciò che contiene di `strength` px/s lungo (dx, dy). */
export interface Current { x: number; y: number; w: number; h: number; dx: number; dy: number; strength: number }
export interface Door { x: number; nodeId: number }

export interface Player extends Actor {
  px: number; py: number; vx: number; vy: number;
  hp: number; maxHp: number;
  state: 'free' | 'dash';
  stateT: number;
  dashStart: boolean;
  dashHit: Set<number>;
  dashDX: number; dashDY: number; dashCd: number;
  invuln: number; blink: number;
  bufAttack: number; bufDash: number; bufSpecial: number;
  /** Azione avviata in questo tick (la registra il Recorder per le Voci). */
  started: ActionStart | null;
  /** Moltiplicatore e onda d'urto della prossima azione (Ancia, parata, Corona). */
  nextMult: number;
  nextBurst: boolean;
  /** Tick consecutivi da fermo e senza attaccare (Corona). */
  stillTicks: number;
  /** Tick da quando il giocatore non si muove (Staccato). */
  moveIdle: number;
  /** Ostinato rosso: ultimo bersaglio colpito e colpi consecutivi su di lui. */
  focusId: number;
  focusStreak: number;
  fiato: number;
}

/** Zona persistente del giocatore (Nota tenuta): ferisce a intervalli chi ci resta dentro. */
export interface Zone {
  x: number; y: number; r: number;
  t: number; dur: number; every: number;
  damage: number; src: number; depth: number;
  status: StatusId | null; stacks: number;
}

export type EnemyState = 'idle' | 'windup' | 'act' | 'recover';

export interface StatusSlot { stacks: number; t: number; tick: number; src: number }
export type StatusMap = Record<StatusId, StatusSlot>;

export interface Enemy {
  id: number;
  def: EnemyDef;
  x: number; y: number; px: number; py: number; vx: number; vy: number;
  hp: number; maxHp: number; shield: number;
  state: EnemyState;
  t: number;
  /** Direzione bloccata dell'attacco (per il diver: punto di riemersione). */
  ax: number; ay: number;
  cd: number;
  flash: number;
  hitDone: boolean;
  strafe: number;
  targetId: number;
  /** Ultimo tick in cui è stato colpito da ciascuna fonte: [giocatore, Voce 0, Voce 1, ...]. */
  lastHit: number[];
  lastChord: number;
  /** Voce rubata da questo nemico (-1 nessuna). */
  stolen: number;
  status: StatusMap;
  /** Sott'acqua: non colpibile. */
  under: boolean;
  bounces: number;
  children: number;
  parentId: number;
  summoned: boolean;
  boss: BossState | null;
  /** Note conficcate dall'Arco, da far detonare. */
  stuck: number;
  lastReaction: number;
  elite: EliteDef | null;
  eliteT: number;
  dead: boolean;
}

export interface Projectile {
  x: number; y: number; px: number; py: number; vx: number; vy: number;
  r: number; damage: number; life: number;
  bounce: boolean;
  /** Proiettile del giocatore (frecce, Fendente riflesso, nova): colpisce i nemici. */
  friendly: boolean;
  /** Chi l'ha scoccato (-1 giocatore, 0..n Voce) e come conta il colpo. */
  src: number;
  kind: HitKind;
  pierce: number;
  /** Freccia dell'Arco: resta conficcata nel bersaglio. */
  stick: boolean;
  burst: boolean;
  hitIds: Set<number> | null;
  dead: boolean;
  /** Proiettile che cerca il giocatore: rotazione massima per tick (radianti) e tick di ricerca rimasti. */
  home?: number;
  homeT?: number;
}

export interface PendingSpawn {
  def: EnemyDef;
  x: number; y: number;
  t: number;
  depth: number;
  parentId: number;
  elite: string | null;
  /** Frazione della vita (copie dei Gemelli). */
  hpMul: number;
}

export type PickupKind = 'note' | 'relic' | 'boon' | 'heal' | 'pile' | 'score';
export interface Pickup {
  kind: PickupKind;
  x: number; y: number; vx: number; vy: number;
  value: number;
  relic: string | null;
  timbro: TimbroId | null;
  t: number;
  dead: boolean;
}

export type PedestalKind = 'relic' | 'boon' | 'heal' | 'reroll';
export interface Pedestal {
  kind: PedestalKind;
  x: number; y: number;
  relic: string | null;
  timbro: TimbroId | null;
  price: number;
  sold: boolean;
}

export interface Fountain { x: number; y: number; used: boolean }

/** Crepa nel muro laterale che nasconde una stanza segreta. */
export interface Crack { x: number; y: number; side: -1 | 1; open: boolean }

/** Attacco ad area telegrafato: `warn` tick di avviso, poi `act` tick in cui ferisce. */
export type HazardKind = 'pipe' | 'emerge' | 'slam';
export interface Hazard { kind: HazardKind; x: number; y: number; r: number; warn: number; act: number; t: number; damage: number; hit: boolean }

/** Onda che attraversa la stanza in orizzontale dopo un avviso. */
export interface Wave {
  dir: 1 | -1;
  pos: number;
  t: number;
  warn: number;
  speed: number;
  width: number;
  damage: number;
  hitPlayer: boolean;
  hitIds: Set<number>;
}

export interface Delayed { t: number; x: number; y: number; effects: EffectDef[]; depth: number; power: number; src: number }

export interface OwnedBoon { id: string; rarity: BoonRarity; level: number }
export interface BoonOption { id: string; rarity: BoonRarity; level: number; replaces: string | null }
export interface Choice { timbro: TimbroId; options: BoonOption[] }

/** `voice`: -1 = giocatore, 0..n = indice della Voce. */
export type SimEvent =
  | { type: 'beat'; n: number; half: boolean }
  | { type: 'swing'; x: number; y: number; dx: number; dy: number; combo: number; voice: number; range: number; arc: number; heavy: boolean }
  | { type: 'parryStart'; x: number; y: number; voice: number }
  | { type: 'parry'; x: number; y: number }
  | { type: 'fire'; x: number; y: number; dx: number; dy: number; voice: number; charge: number }
  | { type: 'detonate'; x: number; y: number; count: number }
  | { type: 'bellPlace'; x: number; y: number }
  | { type: 'bellRing'; x: number; y: number; r: number; voice: number }
  | { type: 'beam'; x: number; y: number; voice: number; on: boolean }
  | { type: 'pulse'; x: number; y: number; dx: number; dy: number; len: number; voice: number; streak: number }
  | { type: 'battuta'; x: number; y: number; r: number; voice: number }
  | { type: 'hit'; x: number; y: number; dx: number; dy: number; damage: number; kill: boolean; voice: number; heavy: boolean; shield: boolean; combo: number; crit: boolean; kind: HitKind; onBeat: boolean }
  | { type: 'chord'; x: number; y: number; r: number }
  | { type: 'dash'; x: number; y: number; dx: number; dy: number; voice: number }
  | { type: 'hurt'; x: number; y: number; damage: number }
  | { type: 'death'; x: number; y: number }
  | { type: 'enemyDie'; x: number; y: number; r: number; color: string; boss: boolean }
  | { type: 'windup'; x: number; y: number; ai: string }
  | { type: 'shoot'; x: number; y: number }
  | { type: 'slam'; x: number; y: number; r: number }
  | { type: 'lunge'; x: number; y: number }
  | { type: 'shield'; x: number; y: number; tx: number; ty: number }
  | { type: 'spawn'; x: number; y: number }
  | { type: 'projHit'; x: number; y: number; deflect: boolean; reflect: boolean }
  | { type: 'status'; x: number; y: number; status: StatusId }
  | { type: 'reaction'; x: number; y: number; id: string; color: string }
  | { type: 'fusion'; into: string; from: [string, string] }
  | { type: 'partitura'; id: string; x: number; y: number }
  | { type: 'eventOpen' }
  | { type: 'eventDone'; id: string; option: string }
  | { type: 'secretOpen'; x: number; y: number }
  | { type: 'lightning'; pts: number[] }
  | { type: 'explode'; x: number; y: number; r: number }
  | { type: 'pickup'; x: number; y: number; kind: PickupKind; relic: string | null; value: number }
  /** Un dono ricevuto senza passare dalla scelta (dono iniziale del personaggio). */
  | { type: 'boonGain'; boon: string; rarity: BoonRarity; level: number }
  /** Una reliquia (o una Dissonanza) tolta da un evento. */
  | { type: 'relicLost'; relic: string }
  | { type: 'heal'; x: number; y: number; amount: number }
  | { type: 'roomEnter'; node: number; layer: number; kind: string }
  | { type: 'roomClear'; x: number; y: number }
  | { type: 'choiceOpen' }
  | { type: 'choiceMade'; boon: string }
  | { type: 'buy'; x: number; y: number; kind: PedestalKind }
  | { type: 'denied'; x: number; y: number }
  | { type: 'fountain'; x: number; y: number }
  | { type: 'hazardWarn'; x: number; y: number; kind: HazardKind }
  | { type: 'hazardHit'; x: number; y: number; r: number; kind: HazardKind }
  | { type: 'waveWarn'; dir: 1 | -1 }
  | { type: 'waveGo'; dir: 1 | -1 }
  | { type: 'submerge'; x: number; y: number }
  | { type: 'emerge'; x: number; y: number }
  | { type: 'summon'; x: number; y: number }
  | { type: 'bossPhase'; phase: number; x: number; y: number; banner: string | null }
  | { type: 'victory' }
  | { type: 'talk'; npc: string }
  | { type: 'hubPortal' }
  | { type: 'organ'; x: number; y: number; tuned: boolean }
  | { type: 'tune'; x: number; y: number }
  | { type: 'toll'; x: number; y: number }
  | { type: 'pitOpen'; x: number; y: number; r: number }
  | { type: 'countdown'; win: boolean }
  | { type: 'steal'; x: number; y: number; voice: number }
  | { type: 'voiceFree'; x: number; y: number; voice: number }
  | { type: 'biome'; biome: string }
  | { type: 'charged'; x: number; y: number };
