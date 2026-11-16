export type AiKind = 'rusher' | 'shooter' | 'slammer' | 'support';

/** Definizione di un nemico. Tempi in tick (60/s), velocità in px/s. */
export interface EnemyDef {
  id: string;
  nameKey: string;
  ai: AiKind;
  sprite: string;
  color: string;
  hp: number;
  radius: number;
  speed: number;
  damage: number;
  /** Se true i colpi non interrompono il caricamento. */
  poise: boolean;
  /** 0 = subisce tutto il contraccolpo, 1 = immobile. */
  knockResist: number;
  /** Costo nel budget dell'ondata e prima ondata in cui può comparire. */
  cost: number;
  minWave: number;
  /** Anticipazione (telegrafo), fase attiva, recupero, ricarica tra attacchi. */
  windup: number;
  act: number;
  recover: number;
  cooldown: number;
  /** Distanza a cui decide di attaccare. */
  range: number;
  lungeSpeed?: number;
  projSpeed?: number;
  keepMin?: number;
  keepMax?: number;
  slamRadius?: number;
  shieldAmount?: number;
  shieldRange?: number;
}

export const ENEMIES: Record<string, EnemyDef> = {
  // Rusher: carica in linea retta dopo un telegrafo. Fragile, interrompibile.
  sordina: {
    id: 'sordina', nameKey: 'enemy.sordina', ai: 'rusher', sprite: 'sordina', color: '#e0566f',
    hp: 30, radius: 5, speed: 52, damage: 14, poise: false, knockResist: 0, cost: 1, minWave: 1,
    windup: 26, act: 14, recover: 34, cooldown: 40, range: 62, lungeSpeed: 300,
  },
  // Ranged: tiene la distanza e spara una nota mirata.
  stonatore: {
    id: 'stonatore', nameKey: 'enemy.stonatore', ai: 'shooter', sprite: 'stonatore', color: '#b07cf0',
    hp: 24, radius: 5, speed: 40, damage: 12, poise: false, knockResist: 0, cost: 2, minWave: 1,
    windup: 32, act: 1, recover: 22, cooldown: 110, range: 190, projSpeed: 125, keepMin: 80, keepMax: 140,
  },
  // Tank: lento, non si interrompe, schianto ad area.
  basso: {
    id: 'basso', nameKey: 'enemy.basso', ai: 'slammer', sprite: 'basso', color: '#d59a4a',
    hp: 110, radius: 9, speed: 26, damage: 24, poise: true, knockResist: 0.75, cost: 3, minWave: 2,
    windup: 44, act: 8, recover: 50, cooldown: 30, range: 34, slamRadius: 40,
  },
  // Supporter: scappa e mette scudi agli alleati. Priorità di bersaglio.
  corista: {
    id: 'corista', nameKey: 'enemy.corista', ai: 'support', sprite: 'corista', color: '#5fd6c4',
    hp: 28, radius: 5, speed: 46, damage: 0, poise: false, knockResist: 0, cost: 2, minWave: 3,
    windup: 24, act: 1, recover: 24, cooldown: 210, range: 150, keepMin: 85, shieldAmount: 26, shieldRange: 150,
  },
};

export const ENEMY_LIST: EnemyDef[] = Object.values(ENEMIES);
