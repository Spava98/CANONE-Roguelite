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
 * - toll: rintocchi, anelli d'urto che si allargano dal boss (`count`, `gap`, `speed`, `damage`)
 */
export type BossVerb =
  | 'pipes' | 'fan' | 'ring' | 'pull' | 'spiral' | 'flood' | 'charge' | 'leap' | 'rain' | 'summon' | 'hush' | 'toll'
  | 'beam' | 'wall' | 'orbit' | 'staff' | 'mirror' | 'teleport' | 'pages' | 'cross' | 'homing';
export const BOSS_VERBS: BossVerb[] = [
  'pipes', 'fan', 'ring', 'pull', 'spiral', 'flood', 'charge', 'leap', 'rain', 'summon', 'hush', 'toll',
  'beam', 'wall', 'orbit', 'staff', 'mirror', 'teleport', 'pages', 'cross', 'homing',
];

/** Parametri di un attacco. `windup` è il telegrafo in tick e non scende mai sotto i 21 (350 ms). */
export interface AttackDef {
  verb: BossVerb;
  windup: number;
  [key: string]: number | BossVerb;
}

/** Cosa succede all'ingresso in una fase: `flood` allaga la stanza (onde e correnti), `summon` chiama i servitori. */
export type PhaseEnter = 'flood' | 'summon' | 'silence' | 'crumble';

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
  /** Moltiplicatore del danno di tutti gli attacchi (curva di difficoltà: boss di metà run meno punitivi). */
  damageMul?: number;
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
      { at: 1, attacks: ['canne', 'accordo', 'pedale'], idle: 70 },
      { at: 0.5, attacks: ['canne2', 'accordo2', 'pedale2', 'toccata'], idle: 42, enter: ['flood'], bannerKey: 'banner.phase2' },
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
      // Toccata (fase 2): spirale di note.
      toccata: { verb: 'spiral', windup: 30, duration: 150, every: 5, speed: 100, step: 0.27, damage: 10, arms: 2 },
      // Diluvio (fase 2): onde da entrambi i lati e canne sparse.
    },
  },

  // --- Mini-boss della Navata ---
  sagrestano: {
    id: 'sagrestano', nameKey: 'boss.sagrestano', hudKey: 'hud.boss.sagrestano', biome: 'navata', mini: true,
    enemy: bossEnemy('sagrestano', '#b08ad8', 1500, 10, 30),
    damageMul: 0.8,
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
      { at: 1, attacks: ['canto', 'eco_coro', 'pioggia'], idle: 56 },
      { at: 0.4, attacks: ['canto2', 'eco_coro', 'pioggia2'], idle: 40 },
    ],
    attacks: {
      pioggia: { verb: 'rain', windup: 45, count: 8, radius: 13, damage: 14, gap: 6 },
      pioggia2: { verb: 'rain', windup: 42, count: 12, radius: 13, damage: 14, gap: 5 },
      canto: { verb: 'spiral', windup: 30, duration: 90, every: 6, speed: 90, step: 0.35, damage: 10, arms: 2 },
      canto2: { verb: 'spiral', windup: 28, duration: 110, every: 5, speed: 95, step: 0.35, damage: 10, arms: 3 },
      eco_coro: { verb: 'ring', windup: 40, ring: 14, rings: 1, ringGap: 20, speed: 85, radius: 36, damage: 16, bulletDamage: 9 },
    },
  },
};

// --- Canneto d'Ottone ---
Object.assign(BOSSES, {
  fanfara: {
    id: 'fanfara', nameKey: 'boss.fanfara', hudKey: 'hud.boss.fanfara', biome: 'canneto',
    enemy: bossEnemy('fanfara', '#ffcf5c', 7800, 12, 34),
    damageMul: 0.75,
    move: 'chase',
    summons: ['tromba', 'ottavino'],
    transition: 100,
    phases: [
      { at: 1, attacks: ['squillo', 'marcia', 'muro'], idle: 60 },
      { at: 0.5, attacks: ['squillo2', 'marcia2', 'muro2'], idle: 40, enter: ['summon'], bannerKey: 'banner.fanfara2' },
    ],
    attacks: {
      squillo: { verb: 'fan', windup: 32, volleys: 3, bullets: 7, spread: 0.8, speed: 130, gap: 14, damage: 13 },
      squillo2: { verb: 'fan', windup: 30, volleys: 4, bullets: 9, spread: 0.9, speed: 135, gap: 13, damage: 13 },
      marcia: { verb: 'charge', windup: 40, speed: 260, damage: 20, count: 2, gap: 26, ticks: 36 },
      marcia2: { verb: 'charge', windup: 36, speed: 280, damage: 20, count: 4, gap: 22, ticks: 34 },
      muro: { verb: 'wall', windup: 40, count: 2, every: 70, speed: 80, spacing: 12, gap: 46, damage: 14 },
      muro2: { verb: 'wall', windup: 36, count: 3, every: 56, speed: 90, spacing: 12, gap: 42, damage: 14 },
    },
  },
  ventilabro: {
    id: 'ventilabro', nameKey: 'boss.ventilabro', hudKey: 'hud.boss.ventilabro', biome: 'canneto',
    enemy: bossEnemy('ventilabro', '#d8a040', 9400, 14, 18),
    damageMul: 0.85,
    move: 'anchor',
    transition: 110,
    phases: [
      { at: 1, attacks: ['soffio', 'grandine', 'vortice'], idle: 70 },
      { at: 0.5, attacks: ['soffio', 'grandine2', 'vortice'], idle: 44, bannerKey: 'banner.ventilabro2' },
    ],
    attacks: {
      soffio: { verb: 'pull', windup: 90, pull: 70, radius: 50, damage: 26 },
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
      { at: 1, attacks: ['ingranaggi', 'balzo', 'colata'], idle: 64 },
      { at: 0.5, attacks: ['ingranaggi2', 'balzo2', 'colata'], idle: 40, bannerKey: 'banner.ottonaio2' },
    ],
    attacks: {
      balzo: { verb: 'leap', windup: 50, radius: 34, damage: 24, ring: 12, speed: 90, bulletDamage: 10 },
      balzo2: { verb: 'leap', windup: 42, radius: 34, damage: 24, ring: 18, speed: 95, bulletDamage: 10 },
      colata: { verb: 'rain', windup: 40, count: 14, radius: 16, damage: 18, gap: 4 },
      ingranaggi: { verb: 'orbit', windup: 30, count: 8, radius: 26, spin: 0.06, hold: 70, speed: 110, damage: 12 },
      ingranaggi2: { verb: 'orbit', windup: 28, count: 12, radius: 30, spin: 0.07, hold: 60, speed: 120, damage: 12 },
    },
  },
  trombettiere: {
    id: 'trombettiere', nameKey: 'boss.trombettiere', hudKey: 'hud.boss.trombettiere', biome: 'canneto', mini: true,
    enemy: bossEnemy('trombettiere', '#ffd27a', 2000, 9, 34),
    move: 'chase',
    summons: ['tromba'],
    transition: 60,
    phases: [
      { at: 1, attacks: ['carica', 'salto', 'chiamata'], idle: 56 },
      { at: 0.4, attacks: ['carica2', 'salto', 'chiamata'], idle: 40 },
    ],
    attacks: {
      carica: { verb: 'charge', windup: 38, speed: 270, damage: 16, count: 2, gap: 26, ticks: 30 },
      carica2: { verb: 'charge', windup: 34, speed: 280, damage: 16, count: 3, gap: 24, ticks: 30 },
      chiamata: { verb: 'summon', windup: 40, count: 2 },
      salto: { verb: 'leap', windup: 44, radius: 30, damage: 18, ring: 8, speed: 85, bulletDamage: 9 },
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
      { at: 1, attacks: ['zitto', 'catalogo', 'spirale'], idle: 64 },
      { at: 0.5, attacks: ['zitto2', 'catalogo', 'spirale2'], idle: 42, enter: ['silence'], bannerKey: 'banner.bibliotecario2' },
    ],
    attacks: {
      zitto: { verb: 'hush', windup: 40, radius: 46, duration: 300, count: 1 },
      zitto2: { verb: 'hush', windup: 40, radius: 46, duration: 300, count: 3 },
      catalogo: { verb: 'summon', windup: 40, count: 3 },
      spirale: { verb: 'spiral', windup: 30, duration: 150, every: 5, speed: 100, step: 0.25, damage: 12, arms: 3 },
      spirale2: { verb: 'spiral', windup: 28, duration: 150, every: 4, speed: 105, step: 0.28, damage: 11, arms: 4 },
    },
  },
  palinsesto: {
    id: 'palinsesto', nameKey: 'boss.palinsesto', hudKey: 'hud.boss.palinsesto', biome: 'biblioteca',
    enemy: bossEnemy('palinsesto', '#e8dcc0', 11000, 14, 18),
    move: 'anchor',
    transition: 110,
    phases: [
      { at: 1, attacks: ['pagina', 'raschiatura', 'pioggia'], idle: 66 },
      { at: 0.5, attacks: ['pagina2', 'raschiatura2', 'pioggia2'], idle: 44, enter: ['silence'], bannerKey: 'banner.palinsesto2' },
    ],
    attacks: {
      raschiatura: { verb: 'ring', windup: 44, ring: 20, rings: 2, ringGap: 22, speed: 82, radius: 44, damage: 22, bulletDamage: 11 },
      raschiatura2: { verb: 'ring', windup: 40, ring: 24, rings: 3, ringGap: 20, speed: 85, radius: 44, damage: 22, bulletDamage: 11 },
      pioggia: { verb: 'rain', windup: 44, count: 12, radius: 14, damage: 18, gap: 5 },
      pioggia2: { verb: 'rain', windup: 40, count: 18, radius: 14, damage: 18, gap: 4 },
      pagina: { verb: 'pages', windup: 40, every: 10, columns: 12, radius: 11, gap: 56, damage: 18 },
      pagina2: { verb: 'pages', windup: 36, every: 8, columns: 14, radius: 11, gap: 48, damage: 18 },
    },
  },
  indice: {
    id: 'indice', nameKey: 'boss.indice', hudKey: 'hud.boss.indice', biome: 'biblioteca',
    enemy: bossEnemy('indice', '#d84a5a', 10000, 12, 30),
    damageMul: 0.8,
    move: 'chase',
    transition: 100,
    phases: [
      { at: 1, attacks: ['dito', 'sguardo', 'rimando'], idle: 60 },
      { at: 0.5, attacks: ['dito2', 'sguardo', 'rimando2'], idle: 40, bannerKey: 'banner.indice2' },
    ],
    attacks: {
      dito: { verb: 'charge', windup: 40, speed: 270, damage: 22, count: 2, gap: 26, ticks: 36 },
      dito2: { verb: 'charge', windup: 36, speed: 290, damage: 22, count: 4, gap: 22, ticks: 34 },
      sguardo: { verb: 'fan', windup: 32, volleys: 3, bullets: 5, spread: 0.5, speed: 150, gap: 12, damage: 13 },
      rimando: { verb: 'teleport', windup: 40, gap: 50, count: 3, radius: 22, damage: 18, ring: 10, speed: 90, bulletDamage: 10 },
      rimando2: { verb: 'teleport', windup: 36, gap: 42, count: 4, radius: 22, damage: 18, ring: 14, speed: 95, bulletDamage: 10 },
    },
  },
  rilegatore: {
    id: 'rilegatore', nameKey: 'boss.rilegatore', hudKey: 'hud.boss.rilegatore', biome: 'biblioteca', mini: true,
    enemy: bossEnemy('rilegatore', '#7a4a3a', 2600, 9, 32),
    move: 'chase',
    summons: ['tarlo'],
    transition: 60,
    phases: [
      { at: 1, attacks: ['cucitura', 'filo', 'chiamata'], idle: 56 },
      { at: 0.4, attacks: ['cucitura2', 'filo', 'chiamata'], idle: 40 },
    ],
    attacks: {
      cucitura: { verb: 'charge', windup: 38, speed: 260, damage: 18, count: 2, gap: 26, ticks: 32 },
      cucitura2: { verb: 'charge', windup: 34, speed: 270, damage: 18, count: 3, gap: 24, ticks: 32 },
      chiamata: { verb: 'summon', windup: 40, count: 3 },
      filo: { verb: 'spiral', windup: 30, duration: 100, every: 6, speed: 90, step: 0.4, damage: 10, arms: 2 },
    },
  },
  amanuense: {
    id: 'amanuense', nameKey: 'boss.amanuense', hudKey: 'hud.boss.amanuense', biome: 'biblioteca', mini: true,
    enemy: bossEnemy('amanuense', '#e8dcc0', 2400, 9, 24),
    move: 'float',
    transition: 60,
    phases: [
      { at: 1, attacks: ['inchiostro', 'tratto', 'macchie'], idle: 58 },
      { at: 0.4, attacks: ['inchiostro', 'tratto', 'macchie'], idle: 40 },
    ],
    attacks: {
      macchie: { verb: 'rain', windup: 42, count: 9, radius: 13, damage: 15, gap: 6 },
      inchiostro: { verb: 'spiral', windup: 30, duration: 90, every: 6, speed: 85, step: 0.3, damage: 10, arms: 3 },
      tratto: { verb: 'charge', windup: 36, speed: 240, damage: 16, count: 2, gap: 26, ticks: 30 },
    },
  },
} satisfies Record<string, BossDef>);

// --- Navata Allagata: altri due boss ---
Object.assign(BOSSES, {
  acquasantiera: {
    id: 'acquasantiera', nameKey: 'boss.acquasantiera', hudKey: 'hud.boss.acquasantiera', biome: 'navata',
    enemy: bossEnemy('acquasantiera', '#6fd6ff', 6400, 14, 16),
    move: 'anchor',
    transition: 110,
    phases: [
      { at: 1, attacks: ['aspersione', 'tuffo', 'diluvio'], idle: 70 },
      { at: 0.5, attacks: ['aspersione2', 'tuffo', 'diluvio'], idle: 44, enter: ['flood'], bannerKey: 'banner.acquasantiera2' },
    ],
    attacks: {
      aspersione: { verb: 'rain', windup: 46, count: 10, radius: 14, damage: 16, gap: 6 },
      aspersione2: { verb: 'rain', windup: 42, count: 16, radius: 14, damage: 16, gap: 4 },
      diluvio: { verb: 'flood', windup: 50, pipes: 5, radius: 14, damage: 16, waveDamage: 10 },
      tuffo: { verb: 'leap', windup: 46, radius: 34, damage: 20, ring: 10, speed: 85, bulletDamage: 10 },
    },
  },
  corale: {
    id: 'corale', nameKey: 'boss.corale', hudKey: 'hud.boss.corale', biome: 'navata',
    enemy: bossEnemy('corale', '#7fd6c0', 6000, 12, 26),
    move: 'float',
    summons: ['corista', 'sordina'],
    transition: 100,
    phases: [
      { at: 1, attacks: ['antifona', 'pentagramma', 'coro'], idle: 64 },
      { at: 0.5, attacks: ['antifona2', 'pentagramma2', 'coro'], idle: 42, enter: ['summon'], bannerKey: 'banner.corale2' },
    ],
    attacks: {
      antifona: { verb: 'fan', windup: 34, volleys: 3, bullets: 6, spread: 0.8, speed: 115, gap: 16, damage: 12 },
      antifona2: { verb: 'fan', windup: 32, volleys: 4, bullets: 8, spread: 0.9, speed: 120, gap: 14, damage: 12 },
      coro: { verb: 'summon', windup: 40, count: 3 },
      pentagramma: { verb: 'staff', windup: 42, every: 52, count: 3, radius: 10, damage: 16, free: 2 },
      pentagramma2: { verb: 'staff', windup: 38, every: 44, count: 4, radius: 10, damage: 16, free: 1 },
    },
  },
} satisfies Record<string, BossDef>);

// --- Campanile Rovesciato ---
Object.assign(BOSSES, {
  campanone: {
    id: 'campanone', nameKey: 'boss.campanone', hudKey: 'hud.boss.campanone', biome: 'campanile',
    enemy: bossEnemy('campanone', '#c8a070', 18000, 15, 16),
    move: 'anchor',
    transition: 110,
    phases: [
      { at: 1, attacks: ['rintocco', 'schianto', 'battaglio'], idle: 66 },
      { at: 0.5, attacks: ['rintocco2', 'schianto', 'battaglio'], idle: 44, enter: ['crumble'], bannerKey: 'banner.campanone2' },
    ],
    attacks: {
      rintocco: { verb: 'toll', windup: 44, count: 2, gap: 34, speed: 110, damage: 22 },
      rintocco2: { verb: 'toll', windup: 40, count: 4, gap: 26, speed: 120, damage: 22 },
      schianto: { verb: 'ring', windup: 44, ring: 22, rings: 2, ringGap: 22, speed: 84, radius: 48, damage: 24, bulletDamage: 12 },
      battaglio: { verb: 'leap', windup: 50, radius: 38, damage: 28, ring: 16, speed: 92, bulletDamage: 12 },
    },
  },
  orologio: {
    id: 'orologio', nameKey: 'boss.orologio', hudKey: 'hud.boss.orologio', biome: 'campanile',
    enemy: bossEnemy('orologio', '#d0d0e0', 16000, 13, 22),
    damageMul: 0.8,
    move: 'float',
    transition: 100,
    phases: [
      { at: 1, attacks: ['lancette', 'lancetta', 'scatto'], idle: 60 },
      { at: 0.5, attacks: ['lancette2', 'lancetta2', 'scatto'], idle: 40, bannerKey: 'banner.orologio2' },
    ],
    attacks: {
      lancette: { verb: 'spiral', windup: 30, duration: 150, every: 5, speed: 105, step: 0.2, damage: 13, arms: 2 },
      lancette2: { verb: 'spiral', windup: 28, duration: 170, every: 4, speed: 110, step: 0.24, damage: 13, arms: 4 },
      scatto: { verb: 'charge', windup: 40, speed: 280, damage: 24, count: 3, gap: 24, ticks: 34 },
      lancetta: { verb: 'beam', windup: 40, sweep: 2.2, duration: 90, length: 260, damage: 22 },
      lancetta2: { verb: 'beam', windup: 36, sweep: 3.6, duration: 110, length: 260, damage: 22 },
    },
  },
  scampanio: {
    id: 'scampanio', nameKey: 'boss.scampanio', hudKey: 'hud.boss.scampanio', biome: 'campanile',
    enemy: bossEnemy('scampanio', '#b08040', 17000, 13, 26),
    move: 'chase',
    summons: ['rintocco', 'lancetta'],
    transition: 100,
    phases: [
      { at: 1, attacks: ['croce', 'campanelle', 'crollo'], idle: 62 },
      { at: 0.5, attacks: ['croce2', 'campanelle', 'crollo'], idle: 42, enter: ['crumble', 'summon'], bannerKey: 'banner.scampanio2' },
    ],
    attacks: {
      campanelle: { verb: 'summon', windup: 40, count: 3 },
      crollo: { verb: 'rain', windup: 42, count: 12, radius: 16, damage: 20, gap: 5 },
      croce: { verb: 'cross', windup: 42, every: 40, count: 3, length: 90, radius: 10, damage: 18 },
      croce2: { verb: 'cross', windup: 38, every: 34, count: 4, length: 100, radius: 10, damage: 18 },
    },
  },
  contrappeso: {
    id: 'contrappeso', nameKey: 'boss.contrappeso', hudKey: 'hud.boss.contrappeso', biome: 'campanile', mini: true,
    enemy: bossEnemy('contrappeso', '#8a6a4a', 3000, 10, 30),
    move: 'chase',
    transition: 60,
    phases: [
      { at: 1, attacks: ['oscillazione', 'urto', 'caduta'], idle: 56 },
      { at: 0.4, attacks: ['oscillazione2', 'urto', 'caduta'], idle: 40 },
    ],
    attacks: {
      oscillazione: { verb: 'charge', windup: 38, speed: 260, damage: 20, count: 2, gap: 28, ticks: 34 },
      oscillazione2: { verb: 'charge', windup: 34, speed: 280, damage: 20, count: 3, gap: 24, ticks: 34 },
      caduta: { verb: 'leap', windup: 48, radius: 34, damage: 22, ring: 10, speed: 85, bulletDamage: 10 },
      urto: { verb: 'ring', windup: 40, ring: 12, rings: 1, ringGap: 20, speed: 85, radius: 34, damage: 18, bulletDamage: 9 },
    },
  },
  carillonista: {
    id: 'carillonista', nameKey: 'boss.carillonista', hudKey: 'hud.boss.carillonista', biome: 'campanile', mini: true,
    enemy: bossEnemy('carillonista', '#f0d8a0', 2800, 9, 24),
    move: 'float',
    transition: 60,
    phases: [
      { at: 1, attacks: ['melodia', 'carillon', 'salto'], idle: 56 },
      { at: 0.4, attacks: ['melodia2', 'carillon', 'salto'], idle: 40 },
    ],
    attacks: {
      melodia: { verb: 'spiral', windup: 30, duration: 110, every: 5, speed: 95, step: 0.3, damage: 11, arms: 2 },
      melodia2: { verb: 'spiral', windup: 28, duration: 130, every: 4, speed: 100, step: 0.32, damage: 11, arms: 3 },
      carillon: { verb: 'ring', windup: 40, ring: 16, rings: 2, ringGap: 22, speed: 80, radius: 30, damage: 14, bulletDamage: 9 },
      salto: { verb: 'leap', windup: 44, radius: 28, damage: 16, ring: 0, speed: 0, bulletDamage: 0 },
    },
  },
  // --- La Prima Voce: il finale vero, dopo il Silenzio. Combatte come te: scatti, eco, canone ---
  prima_voce: {
    id: 'prima_voce', nameKey: 'boss.prima_voce', hudKey: 'hud.boss.prima_voce', biome: 'silenzio',
    enemy: bossEnemy('prima_voce', '#ffcf5c', 42000, 11, 34),
    damageMul: 1.25,
    move: 'chase',
    summons: ['copista', 'tromba'],
    transition: 140,
    phases: [
      { at: 1, attacks: ['scatto', 'strofa', 'riflesso'], idle: 52 },
      { at: 0.66, attacks: ['scatto2', 'strofa2', 'canone', 'riflesso'], idle: 40, enter: ['summon'], bannerKey: 'banner.primavoce2' },
      { at: 0.33, attacks: ['scatto2', 'canone2', 'coda', 'riflesso2'], idle: 30, enter: ['silence', 'crumble'], bannerKey: 'banner.primavoce3' },
    ],
    attacks: {
      scatto: { verb: 'charge', windup: 32, speed: 300, damage: 20, count: 2, gap: 24, ticks: 30 },
      scatto2: { verb: 'charge', windup: 28, speed: 320, damage: 20, count: 3, gap: 22, ticks: 30 },
      strofa: { verb: 'fan', windup: 30, volleys: 4, bullets: 5, spread: 0.7, speed: 135, gap: 12, damage: 13 },
      strofa2: { verb: 'fan', windup: 28, volleys: 6, bullets: 7, spread: 0.9, speed: 140, gap: 10, damage: 13 },
      canone: { verb: 'spiral', windup: 30, duration: 160, every: 4, speed: 110, step: 0.3, damage: 12, arms: 2 },
      canone2: { verb: 'spiral', windup: 28, duration: 170, every: 4, speed: 115, step: 0.3, damage: 12, arms: 4 },
      coda: { verb: 'leap', windup: 44, radius: 36, damage: 26, ring: 20, speed: 100, bulletDamage: 12 },
      riflesso: { verb: 'mirror', windup: 40, gap: 46, count: 3, bullets: 5, spread: 0.6, speed: 140, damage: 13 },
      riflesso2: { verb: 'mirror', windup: 36, gap: 40, count: 4, bullets: 7, spread: 0.8, speed: 145, damage: 13 },
    },
  },
  // --- Il Silenzio: il boss finale, tre fasi che riprendono i quattro biomi ---
  silenzio: {
    id: 'silenzio', nameKey: 'boss.silenzio', hudKey: 'hud.boss.silenzio', biome: 'silenzio',
    enemy: bossEnemy('silenzio', '#e8e8ff', 75000, 14, 24),
    damageMul: 1.4,
    move: 'float',
    summons: ['copista', 'rintocco', 'tromba'],
    transition: 130,
    phases: [
      { at: 1, attacks: ['eco', 'zitto', 'canne', 'risucchio'], idle: 50 },
      { at: 0.66, attacks: ['eco2', 'zitto2', 'rintocchi', 'girandola', 'note_cercanti'], idle: 38, enter: ['silence', 'summon'], bannerKey: 'banner.silenzio2' },
      { at: 0.33, attacks: ['eco2', 'rintocchi2', 'girandola2', 'caduta', 'diluvio', 'note_cercanti'], idle: 28, enter: ['crumble', 'flood'], bannerKey: 'banner.silenzio3' },
    ],
    attacks: {
      eco: { verb: 'fan', windup: 34, volleys: 3, bullets: 7, spread: 0.9, speed: 125, gap: 15, damage: 14 },
      eco2: { verb: 'fan', windup: 30, volleys: 5, bullets: 9, spread: 1.0, speed: 130, gap: 13, damage: 14 },
      zitto: { verb: 'hush', windup: 40, radius: 48, duration: 300, count: 2 },
      zitto2: { verb: 'hush', windup: 36, radius: 48, duration: 360, count: 4 },
      canne: { verb: 'pipes', windup: 46, cast: 18, count: 6, spread: 42, radius: 14, damage: 20, act: 6, repeats: 2, repeatGap: 36 },
      risucchio: { verb: 'pull', windup: 90, pull: 60, radius: 50, damage: 28 },
      rintocchi: { verb: 'toll', windup: 40, count: 3, gap: 28, speed: 115, damage: 22 },
      rintocchi2: { verb: 'toll', windup: 36, count: 5, gap: 22, speed: 125, damage: 22 },
      girandola: { verb: 'spiral', windup: 30, duration: 150, every: 5, speed: 105, step: 0.24, damage: 12, arms: 3 },
      girandola2: { verb: 'spiral', windup: 28, duration: 170, every: 4, speed: 110, step: 0.28, damage: 12, arms: 4 },
      caduta: { verb: 'leap', windup: 46, radius: 38, damage: 28, ring: 18, speed: 95, bulletDamage: 12 },
      diluvio: { verb: 'flood', windup: 50, pipes: 5, radius: 15, damage: 20, waveDamage: 12 },
      note_cercanti: { verb: 'homing', windup: 34, every: 40, volleys: 3, count: 6, speed: 70, turn: 0.03, homeTicks: 100, damage: 12 },
    },
  },
} satisfies Record<string, BossDef>);

export const BOSS_LIST = Object.values(BOSSES);
