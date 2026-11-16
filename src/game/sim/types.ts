import type { EnemyDef } from '../../data/enemies';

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
}

export const NO_INPUT: InputFrame = { moveX: 0, moveY: 0, aimX: 0, aimY: 0, attackPressed: false, attackHeld: false, dashPressed: false };

/** Area giocabile dell'arena in pixel. */
export const ARENA = { x0: 16, y0: 22, x1: 464, y1: 254 };
export const PLAYER_R = 5;

export interface Obstacle {
  x: number;
  y: number;
  r: number;
}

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
  dashDX: number; dashDY: number; dashCd: number;
  invuln: number; blink: number;
  bufAttack: number; bufDash: number;
  comboTimer: number;
}

export type EnemyState = 'idle' | 'windup' | 'act' | 'recover';

export interface Enemy {
  id: number;
  def: EnemyDef;
  x: number; y: number; px: number; py: number; vx: number; vy: number;
  hp: number; shield: number;
  state: EnemyState;
  t: number;
  /** Direzione bloccata dell'attacco. */
  ax: number; ay: number;
  cd: number;
  flash: number;
  hitDone: boolean;
  strafe: number;
  targetId: number;
  lastPlayerHit: number; lastEchoHit: number; lastChord: number;
  dead: boolean;
}

export interface Projectile {
  x: number; y: number; px: number; py: number; vx: number; vy: number;
  r: number; damage: number; life: number;
  bounce: boolean;
  dead: boolean;
}

export interface PendingSpawn {
  def: EnemyDef;
  x: number; y: number;
  t: number;
}

/** `voice`: -1 = giocatore, 0..n = indice della Voce. */
export type SimEvent =
  | { type: 'beat'; n: number; half: boolean }
  | { type: 'swing'; x: number; y: number; dx: number; dy: number; combo: number; voice: number }
  | { type: 'hit'; x: number; y: number; dx: number; dy: number; damage: number; kill: boolean; voice: number; heavy: boolean; shield: boolean; combo: number }
  | { type: 'chord'; x: number; y: number }
  | { type: 'dash'; x: number; y: number; dx: number; dy: number; voice: number }
  | { type: 'hurt'; x: number; y: number; damage: number }
  | { type: 'death'; x: number; y: number }
  | { type: 'enemyDie'; x: number; y: number; r: number; color: string }
  | { type: 'windup'; x: number; y: number; ai: string }
  | { type: 'shoot'; x: number; y: number }
  | { type: 'slam'; x: number; y: number; r: number }
  | { type: 'lunge'; x: number; y: number }
  | { type: 'shield'; x: number; y: number; tx: number; ty: number }
  | { type: 'spawn'; x: number; y: number }
  | { type: 'projHit'; x: number; y: number; deflect: boolean }
  | { type: 'waveStart'; wave: number }
  | { type: 'waveClear'; wave: number };
