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
 * - hush: zone di silenzio temporanee, la prima sotto il giocatore (`count`, `radius`, `duration`)
 */
export type BossVerb = 'pipes' | 'fan' | 'ring' | 'pull' | 'spiral' | 'flood' | 'charge' | 'leap' | 'rain' | 'summon' | 'hush';
export const BOSS_VERBS: BossVerb[] = ['pipes', 'fan', 'ring', 'pull', 'spiral', 'flood', 'charge', 'leap', 'rain', 'summon', 'hush'];

/** Parametri di un attacco. `windup` è il telegrafo in tick e non scende mai sotto i 21 (350 ms). */
export interface AttackDef {
  verb: BossVerb;
  windup: number;
  [key: string]: number | BossVerb;
}

/** Cosa succede all'ingresso in una fase: `flood` allaga la stanza (onde e correnti), `summon` chiama i servitori. */
export type PhaseEnter = 'flood' | 'summon' | 'silence';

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

// --- Canneto d'Ottone ---
Object.assign(BOSSES, {
  fanfara: {
    id: 'fanfara', nameKey: 'boss.fanfara', hudKey: 'hud.boss.fanfara', biome: 'canneto',
    enemy: bossEnemy('fanfara', '#ffcf5c', 8600, 12, 34),
    move: 'chase',
    summons: ['tromba', 'ottavino'],
    transition: 100,
    phases: [
      { at: 1, attacks: ['squillo', 'marcia', 'rullo'], idle: 60 },
      { at: 0.5, attacks: ['squillo2', 'marcia2', 'rullo', 'girandola'], idle: 40, enter: ['summon'], bannerKey: 'banner.fanfara2' },
    ],
    attacks: {
      squillo: { verb: 'fan', windup: 32, volleys: 3, bullets: 7, spread: 0.8, speed: 130, gap: 14, damage: 13 },
      squillo2: { verb: 'fan', windup: 30, volleys: 4, bullets: 9, spread: 0.9, speed: 135, gap: 13, damage: 13 },
      marcia: { verb: 'charge', windup: 40, speed: 260, damage: 20, count: 2, gap: 26, ticks: 36 },
      marcia2: { verb: 'charge', windup: 36, speed: 280, damage: 20, count: 4, gap: 22, ticks: 34 },
      rullo: { verb: 'ring', windup: 40, ring: 16, rings: 3, ringGap: 15, speed: 85, radius: 40, damage: 20, bulletDamage: 11 },
      girandola: { verb: 'spiral', windup: 30, duration: 140, every: 4, speed: 105, step: 0.22, damage: 11, arms: 3 },
    },
  },
  ventilabro: {
    id: 'ventilabro', nameKey: 'boss.ventilabro', hudKey: 'hud.boss.ventilabro', biome: 'canneto',
    enemy: bossEnemy('ventilabro', '#d8a040', 9400, 14, 18),
    move: 'anchor',
    transition: 110,
    phases: [
      { at: 1, attacks: ['soffio', 'respiro', 'grandine'], idle: 70 },
      { at: 0.5, attacks: ['soffio', 'respiro2', 'grandine2', 'vortice'], idle: 44, bannerKey: 'banner.ventilabro2' },
    ],
    attacks: {
      soffio: { verb: 'pull', windup: 90, pull: 70, radius: 50, damage: 26 },
      respiro: { verb: 'ring', windup: 44, ring: 20, rings: 2, ringGap: 22, speed: 80, radius: 46, damage: 22, bulletDamage: 10 },
      respiro2: { verb: 'ring', windup: 40, ring: 24, rings: 3, ringGap: 20, speed: 84, radius: 46, damage: 22, bulletDamage: 10 },
      grandine: { verb: 'rain', windup: 44, count: 10, radius: 14, damage: 16, gap: 5 },
      grandine2: { verb: 'rain', windup: 40, count: 16, radius: 14, damage: 16, gap: 4 },
      vortice: { verb: 'spiral', windup: 30, duration: 160, every: 5, speed: 95, step: 0.3, damage: 10, arms: 4 },
    },
  },
  ottonaio: {
    id: 'ottonaio', nameKey: 'boss.ottonaio', hudKey: 'hud.boss.ottonaio', biome: 'canneto',
    enemy: bossEnemy('ottonaio', '#e8b860', 9000, 13, 26),
    move: 'float',
    transition: 100,
    phases: [
      { at: 1, attacks: ['canne', 'balzo', 'raffica'], idle: 64 },
      { at: 0.5, attacks: ['canne2', 'balzo2', 'raffica', 'colata'], idle: 40, bannerKey: 'banner.ottonaio2' },
    ],
    attacks: {
      canne: { verb: 'pipes', windup: 46, cast: 18, count: 6, spread: 40, radius: 14, damage: 18, act: 6, repeats: 1, repeatGap: 36 },
      canne2: { verb: 'pipes', windup: 46, cast: 18, count: 7, spread: 44, radius: 14, damage: 18, act: 6, repeats: 3, repeatGap: 36 },
      balzo: { verb: 'leap', windup: 50, radius: 34, damage: 24, ring: 12, speed: 90, bulletDamage: 10 },
      balzo2: { verb: 'leap', windup: 42, radius: 34, damage: 24, ring: 18, speed: 95, bulletDamage: 10 },
      raffica: { verb: 'fan', windup: 34, volleys: 5, bullets: 3, spread: 0.3, speed: 160, gap: 8, damage: 12 },
      colata: { verb: 'rain', windup: 40, count: 14, radius: 16, damage: 18, gap: 4 },
    },
  },
  trombettiere: {
    id: 'trombettiere', nameKey: 'boss.trombettiere', hudKey: 'hud.boss.trombettiere', biome: 'canneto', mini: true,
    enemy: bossEnemy('trombettiere', '#ffd27a', 2000, 9, 34),
    move: 'chase',
    summons: ['tromba'],
    transition: 60,
    phases: [
      { at: 1, attacks: ['carica', 'squillo', 'chiamata'], idle: 56 },
      { at: 0.4, attacks: ['carica2', 'squillo', 'chiamata'], idle: 40 },
    ],
    attacks: {
      carica: { verb: 'charge', windup: 38, speed: 270, damage: 16, count: 2, gap: 26, ticks: 30 },
      carica2: { verb: 'charge', windup: 34, speed: 280, damage: 16, count: 3, gap: 24, ticks: 30 },
      squillo: { verb: 'fan', windup: 32, volleys: 2, bullets: 5, spread: 0.6, speed: 120, gap: 16, damage: 11 },
      chiamata: { verb: 'summon', windup: 40, count: 2 },
    },
  },
  timpanista: {
    id: 'timpanista', nameKey: 'boss.timpanista', hudKey: 'hud.boss.timpanista', biome: 'canneto', mini: true,
    enemy: bossEnemy('timpanista', '#c98a3a', 2300, 10, 26),
    move: 'float',
    transition: 60,
    phases: [
      { at: 1, attacks: ['tonfo', 'rullata', 'grandine'], idle: 60 },
      { at: 0.4, attacks: ['tonfo2', 'rullata', 'grandine'], idle: 42 },
    ],
    attacks: {
      tonfo: { verb: 'leap', windup: 48, radius: 32, damage: 20, ring: 10, speed: 85, bulletDamage: 9 },
      tonfo2: { verb: 'leap', windup: 40, radius: 32, damage: 20, ring: 14, speed: 90, bulletDamage: 9 },
      rullata: { verb: 'ring', windup: 38, ring: 12, rings: 3, ringGap: 14, speed: 80, radius: 30, damage: 16, bulletDamage: 9 },
      grandine: { verb: 'rain', windup: 42, count: 8, radius: 13, damage: 14, gap: 6 },
    },
  },
} satisfies Record<string, BossDef>);

// --- Biblioteca Muta ---
Object.assign(BOSSES, {
  bibliotecario: {
    id: 'bibliotecario', nameKey: 'boss.bibliotecario', hudKey: 'hud.boss.bibliotecario', biome: 'biblioteca',
    enemy: bossEnemy('bibliotecario', '#b090e0', 10400, 13, 24),
    move: 'float',
    summons: ['tarlo', 'copista'],
    transition: 100,
    phases: [
      { at: 1, attacks: ['sentenza', 'zitto', 'catalogo'], idle: 64 },
      { at: 0.5, attacks: ['sentenza2', 'zitto2', 'catalogo', 'spirale'], idle: 42, enter: ['silence'], bannerKey: 'banner.bibliotecario2' },
    ],
    attacks: {
      sentenza: { verb: 'fan', windup: 34, volleys: 3, bullets: 7, spread: 0.9, speed: 125, gap: 15, damage: 14 },
      sentenza2: { verb: 'fan', windup: 32, volleys: 4, bullets: 9, spread: 0.95, speed: 128, gap: 14, damage: 14 },
      zitto: { verb: 'hush', windup: 40, radius: 46, duration: 300, count: 1 },
      zitto2: { verb: 'hush', windup: 40, radius: 46, duration: 300, count: 3 },
      catalogo: { verb: 'summon', windup: 40, count: 3 },
      spirale: { verb: 'spiral', windup: 30, duration: 150, every: 5, speed: 100, step: 0.25, damage: 12, arms: 3 },
    },
  },
  palinsesto: {
    id: 'palinsesto', nameKey: 'boss.palinsesto', hudKey: 'hud.boss.palinsesto', biome: 'biblioteca',
    enemy: bossEnemy('palinsesto', '#e8dcc0', 11000, 14, 18),
    move: 'anchor',
    transition: 110,
    phases: [
      { at: 1, attacks: ['cancellatura', 'raschiatura', 'pioggia'], idle: 66 },
      { at: 0.5, attacks: ['cancellatura', 'raschiatura2', 'pioggia2', 'zitto'], idle: 44, enter: ['silence'], bannerKey: 'banner.palinsesto2' },
    ],
    attacks: {
      cancellatura: { verb: 'leap', windup: 50, radius: 36, damage: 26, ring: 14, speed: 90, bulletDamage: 11 },
      raschiatura: { verb: 'ring', windup: 44, ring: 20, rings: 2, ringGap: 22, speed: 82, radius: 44, damage: 22, bulletDamage: 11 },
      raschiatura2: { verb: 'ring', windup: 40, ring: 24, rings: 3, ringGap: 20, speed: 85, radius: 44, damage: 22, bulletDamage: 11 },
      pioggia: { verb: 'rain', windup: 44, count: 12, radius: 14, damage: 18, gap: 5 },
      pioggia2: { verb: 'rain', windup: 40, count: 18, radius: 14, damage: 18, gap: 4 },
      zitto: { verb: 'hush', windup: 40, radius: 50, duration: 360, count: 2 },
    },
  },
  indice: {
    id: 'indice', nameKey: 'boss.indice', hudKey: 'hud.boss.indice', biome: 'biblioteca',
    enemy: bossEnemy('indice', '#d84a5a', 10000, 12, 30),
    move: 'chase',
    transition: 100,
    phases: [
      { at: 1, attacks: ['dito', 'sguardo', 'richiamo'], idle: 60 },
      { at: 0.5, attacks: ['dito2', 'sguardo', 'richiamo', 'vortice', 'zitto'], idle: 40, bannerKey: 'banner.indice2' },
    ],
    attacks: {
      dito: { verb: 'charge', windup: 40, speed: 270, damage: 22, count: 2, gap: 26, ticks: 36 },
      dito2: { verb: 'charge', windup: 36, speed: 290, damage: 22, count: 4, gap: 22, ticks: 34 },
      sguardo: { verb: 'fan', windup: 32, volleys: 3, bullets: 5, spread: 0.5, speed: 150, gap: 12, damage: 13 },
      richiamo: { verb: 'pull', windup: 80, pull: 65, radius: 48, damage: 26 },
      vortice: { verb: 'spiral', windup: 30, duration: 140, every: 4, speed: 105, step: 0.3, damage: 11, arms: 2 },
      zitto: { verb: 'hush', windup: 36, radius: 40, duration: 300, count: 2 },
    },
  },
  rilegatore: {
    id: 'rilegatore', nameKey: 'boss.rilegatore', hudKey: 'hud.boss.rilegatore', biome: 'biblioteca', mini: true,
    enemy: bossEnemy('rilegatore', '#7a4a3a', 2600, 9, 32),
    move: 'chase',
    summons: ['tarlo'],
    transition: 60,
    phases: [
      { at: 1, attacks: ['cucitura', 'pressa', 'chiamata'], idle: 56 },
      { at: 0.4, attacks: ['cucitura2', 'pressa', 'chiamata'], idle: 40 },
    ],
    attacks: {
      cucitura: { verb: 'charge', windup: 38, speed: 260, damage: 18, count: 2, gap: 26, ticks: 32 },
      cucitura2: { verb: 'charge', windup: 34, speed: 270, damage: 18, count: 3, gap: 24, ticks: 32 },
      pressa: { verb: 'ring', windup: 38, ring: 12, rings: 2, ringGap: 16, speed: 80, radius: 32, damage: 18, bulletDamage: 10 },
      chiamata: { verb: 'summon', windup: 40, count: 3 },
    },
  },
  amanuense: {
    id: 'amanuense', nameKey: 'boss.amanuense', hudKey: 'hud.boss.amanuense', biome: 'biblioteca', mini: true,
    enemy: bossEnemy('amanuense', '#e8dcc0', 2400, 9, 24),
    move: 'float',
    transition: 60,
    phases: [
      { at: 1, attacks: ['dettato', 'zitto', 'macchie'], idle: 58 },
      { at: 0.4, attacks: ['dettato2', 'zitto', 'macchie'], idle: 40 },
    ],
    attacks: {
      dettato: { verb: 'fan', windup: 32, volleys: 2, bullets: 5, spread: 0.6, speed: 115, gap: 16, damage: 12 },
      dettato2: { verb: 'fan', windup: 30, volleys: 3, bullets: 7, spread: 0.7, speed: 118, gap: 15, damage: 12 },
      zitto: { verb: 'hush', windup: 40, radius: 44, duration: 300, count: 1 },
      macchie: { verb: 'rain', windup: 42, count: 9, radius: 13, damage: 15, gap: 6 },
    },
  },
} satisfies Record<string, BossDef>);

export const BOSS_LIST = Object.values(BOSSES);
