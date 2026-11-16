import type { EnemyDef } from './enemies';

/** Parametri di un attacco del boss. `windup` è il telegrafo in tick e non scende mai sotto i 21 (350 ms). */
export interface AttackParams {
  windup: number;
  [key: string]: number;
}

export interface BossDef {
  id: string;
  nameKey: string;
  /** Nome nel font pixel (solo maiuscole). */
  hudKey: string;
  enemy: EnemyDef;
  /** Frazione di vita a cui parte la seconda fase. */
  phase2At: number;
  phase1: string[];
  phase2: string[];
  /** Pausa tra un attacco e l'altro, per fase. */
  idle: [number, number];
  transition: number;
  attacks: Record<string, AttackParams>;
}

export const BOSSES: Record<string, BossDef> = {
  organaro: {
    id: 'organaro',
    nameKey: 'boss.organaro',
    hudKey: 'hud.boss.organaro',
    enemy: {
      id: 'organaro', nameKey: 'boss.organaro', ai: 'boss', sprite: 'organaro', color: '#7fb0ff',
      hp: 5200, radius: 13, speed: 24, damage: 0, poise: true, knockResist: 1, cost: 0, minDepth: 99, notes: 0,
      windup: 36, act: 1, recover: 30, cooldown: 60, range: 0,
    },
    phase2At: 0.5,
    phase1: ['canne', 'accordo', 'pedale', 'risucchio'],
    phase2: ['canne', 'accordo', 'pedale', 'risucchio', 'toccata', 'diluvio'],
    idle: [70, 42],
    transition: 110,
    attacks: {
      // Canne d'organo che eruttano sotto di te e attorno a te.
      canne: { windup: 50, cast: 20, count: 5, count2: 7, spread: 42, radius: 14, damage: 18, act: 6 },
      // Ventaglio di note mirato; le raffiche successive si intrecciano.
      accordo: { windup: 36, volleys: 3, volleys2: 5, bullets: 7, bullets2: 9, spread: 0.9, speed: 120, gap: 15, damage: 12 },
      // Pedale: schianto ad area e anello di note.
      pedale: { windup: 45, ring: 18, ring2: 24, speed: 88, radius: 42, damage: 20, bulletDamage: 10 },
      // Risucchio: ti trascina verso di sé, poi schianta.
      risucchio: { windup: 100, pull: 55, radius: 48, damage: 26 },
      // Toccata (fase 2): spirale di note.
      toccata: { windup: 30, duration: 150, every: 5, speed: 100, step: 0.27, damage: 10 },
      // Diluvio (fase 2): onde da entrambi i lati e canne sparse.
      diluvio: { windup: 50, pipes: 4, radius: 14, damage: 18, waveDamage: 10 },
    },
  },
};
