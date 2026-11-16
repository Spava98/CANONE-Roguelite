import type { EnemyDef } from './enemies';
import type { BiomeId } from './biomes';

/**
 * Verbi d'attacco riutilizzabili: ogni boss compone i suoi attacchi da questi, con parametri propri.
 * - pipes: canne che eruttano sotto e attorno al giocatore (`cast`, `count`, `spread`, `radius`, `damage`, `act`, `repeats`, `repeatGap`)
 * - fan: raffiche a ventaglio mirate (`volleys`, `bullets`, `spread`, `speed`, `gap`, `damage`)
 * - ring: schianto ad area e anelli di note (`ring`, `rings`, `ringGap`, `speed`, `radius`, `damage`, `bulletDamage`)
 * - pull: risucchio verso il boss, poi schianto (`pull`, `radius`, `damage`)
 * - spiral: spirale di note a più bracci (`duration`, `every`, `speed`, `step`, `damage`, `arms`)
 * - flood: onde da entrambi i lati e canne sparse (`pipes`, `radius`, `damage`, `waveDamage`)
 * - charge: carica in linea retta verso il giocatore (`speed`, `damage`, `count`, `gap`, `ticks`)
 * - leap: balzo sul punto del giocatore, schianto e anello (`radius`, `damage`, `ring`, `speed`, `bulletDamage`)
 * - rain: pioggia di colpi a terra sparsi per l'arena (`count`, `radius`, `damage`, `gap`)
 * - summon: evoca i servitori del boss (`count`)
 */
export type BossVerb = 'pipes' | 'fan' | 'ring' | 'pull' | 'spiral' | 'flood' | 'charge' | 'leap' | 'rain' | 'summon';
export const BOSS_VERBS: BossVerb[] = ['pipes', 'fan', 'ring', 'pull', 'spiral', 'flood', 'charge', 'leap', 'rain', 'summon'];

/** Parametri di un attacco. `windup` è il telegrafo in tick e non scende mai sotto i 21 (350 ms). */
export interface AttackDef {
  verb: BossVerb;
  windup: number;
  [key: string]: number | BossVerb;
}

/** Cosa succede all'ingresso in una fase: `flood` allaga la stanza (onde e correnti), `summon` chiama i servitori. */
export type PhaseEnter = 'flood' | 'summon';

export interface PhaseDef {
  /** Frazione di vita sotto cui parte la fase (la prima vale 1). */
  at: number;
  attacks: string[];
  /** Pausa tra un attacco e l'altro. */
  idle: number;
  enter?: PhaseEnter[];
  /** Banner all'ingresso nella fase (chiave `banner.*`). */
  bannerKey?: string;
}

/** Come si muove il boss tra un attacco e l'altro. */
export type BossMove = 'float' | 'chase' | 'anchor';

export interface BossDef {
  id: string;
  nameKey: string;
  /** Nome nel font pixel (solo maiuscole). */
  hudKey: string;
  biome: BiomeId;
  /** Mini-boss: a metà bioma, una ricompensa e niente cambio di bioma alla morte. */
  mini?: boolean;
  enemy: EnemyDef;
  move: BossMove;
  /** Nemici evocati dal verbo `summon` e dall'ingresso `summon`. */
  summons?: string[];
  transition: number;
  phases: PhaseDef[];
  attacks: Record<string, AttackDef>;
}

const bossEnemy = (id: string, color: string, hp: number, radius: number, speed: number): EnemyDef => ({
  id, nameKey: `boss.${id}`, ai: 'boss', sprite: id, color,
  hp, radius, speed, damage: 0, poise: true, knockResist: 1, cost: 0, minDepth: 99, notes: 0,
  windup: 36, act: 1, recover: 30, cooldown: 60, range: 0,
});

export const BOSSES: Record<string, BossDef> = {
  organaro: {
    id: 'organaro', nameKey: 'boss.organaro', hudKey: 'hud.boss.organaro', biome: 'navata',
    enemy: bossEnemy('organaro', '#7fb0ff', 6200, 13, 24),
    move: 'float',
    transition: 110,
    phases: [
      { at: 1, attacks: ['canne', 'accordo', 'pedale', 'risucchio'], idle: 70 },
      { at: 0.5, attacks: ['canne2', 'accordo2', 'pedale2', 'risucchio', 'toccata', 'diluvio'], idle: 42, enter: ['flood'], bannerKey: 'banner.phase2' },
    ],
    attacks: {
      // Canne d'organo che eruttano sotto di te e attorno a te.
      canne: { verb: 'pipes', windup: 50, cast: 20, count: 5, spread: 42, radius: 14, damage: 18, act: 6, repeats: 1, repeatGap: 40 },
      canne2: { verb: 'pipes', windup: 50, cast: 20, count: 7, spread: 42, radius: 14, damage: 18, act: 6, repeats: 2, repeatGap: 40 },
      // Ventaglio di note mirato; le raffiche successive si intrecciano.
      accordo: { verb: 'fan', windup: 36, volleys: 3, bullets: 7, spread: 0.9, speed: 120, gap: 15, damage: 12 },
      accordo2: { verb: 'fan', windup: 36, volleys: 5, bullets: 9, spread: 0.9, speed: 120, gap: 15, damage: 12 },
      // Pedale: schianto ad area e anello di note.
      pedale: { verb: 'ring', windup: 45, ring: 18, rings: 1, ringGap: 20, speed: 88, radius: 42, damage: 20, bulletDamage: 10 },
      pedale2: { verb: 'ring', windup: 45, ring: 24, rings: 2, ringGap: 20, speed: 88, radius: 42, damage: 20, bulletDamage: 10 },
      // Risucchio: ti trascina verso di sé, poi schianta.
      risucchio: { verb: 'pull', windup: 100, pull: 55, radius: 48, damage: 26 },
      // Toccata (fase 2): spirale di note.
      toccata: { verb: 'spiral', windup: 30, duration: 150, every: 5, speed: 100, step: 0.27, damage: 10, arms: 2 },
      // Diluvio (fase 2): onde da entrambi i lati e canne sparse.
      diluvio: { verb: 'flood', windup: 50, pipes: 4, radius: 14, damage: 18, waveDamage: 10 },
    },
  },

  // --- Mini-boss della Navata ---
  sagrestano: {
    id: 'sagrestano', nameKey: 'boss.sagrestano', hudKey: 'hud.boss.sagrestano', biome: 'navata', mini: true,
    enemy: bossEnemy('sagrestano', '#b08ad8', 1500, 10, 30),
    move: 'chase',
    summons: ['sordina'],
    transition: 60,
    phases: [
      { at: 1, attacks: ['carica', 'aspersorio', 'richiamo'], idle: 60 },
      { at: 0.4, attacks: ['carica2', 'aspersorio', 'richiamo'], idle: 44, enter: ['summon'] },
    ],
    attacks: {
      // Tre cariche in linea retta, ognuna ri-mirata con un nuovo telegrafo.
      carica: { verb: 'charge', windup: 40, speed: 250, damage: 18, count: 2, gap: 28, ticks: 34 },
      carica2: { verb: 'charge', windup: 36, speed: 270, damage: 18, count: 3, gap: 24, ticks: 34 },
      // L'aspersorio: schianto e due anelli di gocce.
      aspersorio: { verb: 'ring', windup: 38, ring: 12, rings: 2, ringGap: 18, speed: 78, radius: 30, damage: 16, bulletDamage: 9 },
      richiamo: { verb: 'summon', windup: 40, count: 3 },
    },
  },
  cantoria: {
    id: 'cantoria', nameKey: 'boss.cantoria', hudKey: 'hud.boss.cantoria', biome: 'navata', mini: true,
    enemy: bossEnemy('cantoria', '#7fd6c0', 1300, 10, 22),
    move: 'float',
    transition: 60,
    phases: [
      { at: 1, attacks: ['salmo', 'gorgo', 'pioggia'], idle: 56 },
      { at: 0.4, attacks: ['salmo2', 'gorgo', 'pioggia2'], idle: 40 },
    ],
    attacks: {
      salmo: { verb: 'fan', windup: 34, volleys: 2, bullets: 5, spread: 0.7, speed: 110, gap: 18, damage: 10 },
      salmo2: { verb: 'fan', windup: 30, volleys: 3, bullets: 7, spread: 0.8, speed: 115, gap: 16, damage: 10 },
      gorgo: { verb: 'pull', windup: 70, pull: 40, radius: 40, damage: 20 },
      pioggia: { verb: 'rain', windup: 45, count: 8, radius: 13, damage: 14, gap: 6 },
      pioggia2: { verb: 'rain', windup: 42, count: 12, radius: 13, damage: 14, gap: 5 },
    },
  },
};

export const BOSS_LIST = Object.values(BOSSES);
