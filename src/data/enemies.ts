export type AiKind = 'rusher' | 'shooter' | 'slammer' | 'support' | 'spawner' | 'diver' | 'boss';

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
  /** Costo nel budget della stanza e profondità minima a cui può comparire. */
  cost: number;
  minDepth: number;
  /** Note lasciate alla morte. */
  notes: number;
  /** Anticipazione (telegrafo), fase attiva, recupero, ricarica tra attacchi. */
  windup: number;
  act: number;
  recover: number;
  cooldown: number;
  /** Distanza a cui decide di attaccare. */
  range: number;
  lungeSpeed?: number;
  /** Rimbalzi sui muri durante la carica. */
  bounces?: number;
  /** Quanto lo spingono le correnti (1 = come il giocatore). */
  currentMult?: number;
  projSpeed?: number;
  keepMin?: number;
  keepMax?: number;
  slamRadius?: number;
  shieldAmount?: number;
  shieldRange?: number;
  summon?: string;
  summonCount?: number;
  maxChildren?: number;
  diveSpeed?: number;
  emergeRadius?: number;
}

export const ENEMIES: Record<string, EnemyDef> = {
  // Rusher: carica in linea retta dopo un telegrafo. Fragile, interrompibile.
  sordina: {
    id: 'sordina', nameKey: 'enemy.sordina', ai: 'rusher', sprite: 'sordina', color: '#e0566f',
    hp: 30, radius: 5, speed: 52, damage: 14, poise: false, knockResist: 0, cost: 1, minDepth: 0, notes: 1,
    windup: 26, act: 14, recover: 34, cooldown: 40, range: 62, lungeSpeed: 300,
  },
  // Ranged: tiene la distanza e spara una nota mirata.
  stonatore: {
    id: 'stonatore', nameKey: 'enemy.stonatore', ai: 'shooter', sprite: 'stonatore', color: '#b07cf0',
    hp: 24, radius: 5, speed: 40, damage: 12, poise: false, knockResist: 0, cost: 2, minDepth: 0, notes: 2,
    windup: 32, act: 1, recover: 22, cooldown: 110, range: 190, projSpeed: 125, keepMin: 80, keepMax: 140,
  },
  // Tank: lento, non si interrompe, schianto ad area.
  basso: {
    id: 'basso', nameKey: 'enemy.basso', ai: 'slammer', sprite: 'basso', color: '#d59a4a',
    hp: 110, radius: 9, speed: 26, damage: 24, poise: true, knockResist: 0.75, cost: 3, minDepth: 2, notes: 3,
    windup: 44, act: 8, recover: 50, cooldown: 30, range: 34, slamRadius: 40,
  },
  // Supporter: scappa e mette scudi agli alleati. Priorità di bersaglio.
  corista: {
    id: 'corista', nameKey: 'enemy.corista', ai: 'support', sprite: 'corista', color: '#5fd6c4',
    hp: 28, radius: 5, speed: 46, damage: 0, poise: false, knockResist: 0, cost: 2, minDepth: 3, notes: 2,
    windup: 24, act: 1, recover: 24, cooldown: 210, range: 150, keepMin: 85, shieldAmount: 26, shieldRange: 150,
  },
  // Diver: nuota sott'acqua (non colpibile), poi riemerge sotto di te. Vulnerabile mentre è in superficie.
  annegato: {
    id: 'annegato', nameKey: 'enemy.annegato', ai: 'diver', sprite: 'annegato', color: '#7fd6b0',
    hp: 44, radius: 6, speed: 0, damage: 16, poise: false, knockResist: 0.2, cost: 2, minDepth: 2, notes: 2,
    windup: 36, act: 6, recover: 80, cooldown: 30, range: 46, diveSpeed: 70, emergeRadius: 16,
  },
  // Spawner: un mantice che evoca Sordine finché vive. Va ucciso per primo.
  mantice: {
    id: 'mantice', nameKey: 'enemy.mantice', ai: 'spawner', sprite: 'mantice', color: '#9a6fd0',
    hp: 70, radius: 7, speed: 14, damage: 0, poise: true, knockResist: 0.5, cost: 3, minDepth: 3, notes: 3,
    windup: 40, act: 1, recover: 30, cooldown: 200, range: 0, keepMin: 90, summon: 'sordina', summonCount: 2, maxChildren: 4,
  },
  // Rusher delle correnti: carica lunga che rimbalza sui muri; le correnti lo spingono più del doppio.
  risacca: {
    id: 'risacca', nameKey: 'enemy.risacca', ai: 'rusher', sprite: 'risacca', color: '#4fb0e0',
    hp: 40, radius: 6, speed: 48, damage: 16, poise: false, knockResist: 0.1, cost: 2, minDepth: 4, notes: 2,
    windup: 30, act: 26, recover: 40, cooldown: 50, range: 90, lungeSpeed: 250, bounces: 1, currentMult: 2.2,
  },
};

export const ENEMY_LIST: EnemyDef[] = Object.values(ENEMIES);
