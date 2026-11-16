import type { EnemyDef } from '../../data/enemies';
import type { StatusId } from '../../data/statuses';
import type { BoonRarity, TimbroId } from '../../data/boons';
import type { EffectDef, HitKind } from '../effects/types';
import type { BossState } from './boss';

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
  /** Opzione scelta in un menu di scelta, -1 se nessuna. */
  choose: number;
}

export const NO_INPUT: InputFrame = {
  moveX: 0, moveY: 0, aimX: 0, aimY: 0,
  attackPressed: false, attackHeld: false, dashPressed: false, interactPressed: false, choose: -1,
};

/** Area giocabile della stanza in pixel. */
export const ARENA = { x0: 16, y0: 22, x1: 464, y1: 254 };
export const CENTER = { x: 240, y: 138 };
export const ENTRY = { x: 240, y: 236 };
export const PLAYER_R = 5;
export const MAX_VOICES = 5;

export interface Obstacle { x: number; y: number; r: number }
export interface Pool { x: number; y: number; rx: number; ry: number }
/** Zona di corrente: spinge tutto ciò che contiene di `strength` px/s lungo (dx, dy). */
export interface Current { x: number; y: number; w: number; h: number; dx: number; dy: number; strength: number }
export interface Door { x: number; nodeId: number }

export interface Player {
  x: number; y: number; px: number; py: number; vx: number; vy: number;
  hp: number; maxHp: number;
  aimX: number; aimY: number; face: number;
  state: 'free' | 'attack' | 'dash';
  stateT: number;
  /** Indice del prossimo colpo della combo. */
  combo: number;
  /** Indice del colpo in corso. */
  swingIdx: number;
  swingDX: number; swingDY: number;
  /** 0 nessuno, 1 caricamento, 2 attivo, 3 recupero. */
  swingPhase: number;
  swingStart: boolean;
  dashStart: boolean;
  hitSet: Set<number>;
  dashHit: Set<number>;
  dashDX: number; dashDY: number; dashCd: number;
  invuln: number; blink: number;
  bufAttack: number; bufDash: number;
  comboTimer: number;
  /** Ancia spezzata: il prossimo colpo dopo uno scatto è potenziato. */
  empowered: boolean;
  /** Tick consecutivi da fermo e senza attaccare (Corona). */
  stillTicks: number;
  /** Moltiplicatore del colpo in corso. */
  swingMult: number;
  /** Il colpo in corso genera un'onda d'urto al primo impatto. */
  swingBurst: boolean;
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
  status: StatusMap;
  /** Sott'acqua: non colpibile. */
  under: boolean;
  bounces: number;
  children: number;
  parentId: number;
  summoned: boolean;
  boss: BossState | null;
  dead: boolean;
}

export interface Projectile {
  x: number; y: number; px: number; py: number; vx: number; vy: number;
  r: number; damage: number; life: number;
  bounce: boolean;
  /** Proiettile del giocatore (Fendente riflesso, nova): colpisce i nemici. */
  friendly: boolean;
  dead: boolean;
}

export interface PendingSpawn {
  def: EnemyDef;
  x: number; y: number;
  t: number;
  depth: number;
  parentId: number;
}

export type PickupKind = 'note' | 'relic' | 'boon' | 'heal' | 'pile';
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
  | { type: 'swing'; x: number; y: number; dx: number; dy: number; combo: number; voice: number }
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
  | { type: 'lightning'; pts: number[] }
  | { type: 'explode'; x: number; y: number; r: number }
  | { type: 'pickup'; x: number; y: number; kind: PickupKind; relic: string | null; value: number }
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
  | { type: 'bossPhase'; phase: number; x: number; y: number }
  | { type: 'victory' }
  | { type: 'charged'; x: number; y: number };
