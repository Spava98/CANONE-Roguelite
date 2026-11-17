export type AiKind = 'rusher' | 'shooter' | 'slammer' | 'support' | 'spawner' | 'diver' | 'thief' | 'boss';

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
  /** Attacca a tempo: il telegrafo finisce esattamente su un battito. */
  onBeat?: boolean;
  /** Tiratore: colpi per raffica e apertura del ventaglio (radianti; 2π = anello). */
  projCount?: number;
  projSpread?: number;
  /** Schiacciatore: anello di colpi all'impatto. */
  slamShots?: number;
  /** Carica: anello di colpi alla fine della corsa. */
  lungeShots?: number;
  /** Aura di silenzio attorno al nemico (raggio): le Voci lì dentro tacciono. */
  silenceAura?: number;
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

// --- Canneto d'Ottone: tutti attaccano a tempo ---
const brass = (d: Omit<EnemyDef, 'nameKey' | 'sprite' | 'onBeat'>): EnemyDef => ({ ...d, nameKey: `enemy.${d.id}`, sprite: d.id, onBeat: true });
Object.assign(ENEMIES, {
  // Tromba: carica squillante, breve e veloce.
  tromba: brass({ id: 'tromba', ai: 'rusher', color: '#ffcf5c', hp: 36, radius: 5, speed: 56, damage: 15, poise: false, knockResist: 0, cost: 1, minDepth: 0, notes: 1, windup: 28, act: 14, recover: 30, cooldown: 36, range: 66, lungeSpeed: 320 }),
  // Cornetta: ventaglio di tre note.
  cornetta: brass({ id: 'cornetta', ai: 'shooter', color: '#e8a84a', hp: 28, radius: 5, speed: 42, damage: 11, poise: false, knockResist: 0, cost: 2, minDepth: 0, notes: 2, windup: 30, act: 1, recover: 22, cooldown: 100, range: 190, projSpeed: 120, keepMin: 80, keepMax: 140, projCount: 3, projSpread: 0.4 }),
  // Ottavino: fragile, tira da lontano note velocissime.
  ottavino: brass({ id: 'ottavino', ai: 'shooter', color: '#fff0a0', hp: 18, radius: 4, speed: 50, damage: 9, poise: false, knockResist: 0, cost: 1, minDepth: 0, notes: 1, windup: 24, act: 1, recover: 18, cooldown: 70, range: 210, projSpeed: 175, keepMin: 100, keepMax: 170 }),
  // Flicorno: carica che finisce in uno sbuffo di quattro note.
  flicorno: brass({ id: 'flicorno', ai: 'rusher', color: '#ffb85c', hp: 32, radius: 5, speed: 60, damage: 13, poise: false, knockResist: 0, cost: 2, minDepth: 5, notes: 2, windup: 26, act: 12, recover: 34, cooldown: 44, range: 70, lungeSpeed: 300, lungeShots: 4 }),
  // Piatti: piccolo schianto che sparge quattro schegge.
  piatti: brass({ id: 'piatti', ai: 'slammer', color: '#fff6c8', hp: 60, radius: 6, speed: 40, damage: 14, poise: false, knockResist: 0.3, cost: 2, minDepth: 5, notes: 2, windup: 30, act: 6, recover: 34, cooldown: 30, range: 30, slamRadius: 30, slamShots: 4 }),
  // Sassofono: due note strette e rapide.
  sassofono: brass({ id: 'sassofono', ai: 'shooter', color: '#d89a3a', hp: 34, radius: 5, speed: 40, damage: 11, poise: false, knockResist: 0, cost: 2, minDepth: 5, notes: 2, windup: 28, act: 1, recover: 22, cooldown: 90, range: 180, projSpeed: 145, keepMin: 70, keepMax: 130, projCount: 2, projSpread: 0.2 }),
  // Tuba: schianto lento con anello di otto note.
  tuba: brass({ id: 'tuba', ai: 'slammer', color: '#c98a3a', hp: 130, radius: 9, speed: 24, damage: 22, poise: true, knockResist: 0.75, cost: 3, minDepth: 6, notes: 3, windup: 44, act: 8, recover: 50, cooldown: 40, range: 36, slamRadius: 38, slamShots: 8 }),
  // Trombone: carica lunga, rimbalza una volta e sbuffa sei note.
  trombone: brass({ id: 'trombone', ai: 'rusher', color: '#d8a040', hp: 48, radius: 6, speed: 46, damage: 17, poise: false, knockResist: 0.1, cost: 2, minDepth: 6, notes: 2, windup: 32, act: 26, recover: 40, cooldown: 50, range: 100, lungeSpeed: 240, bounces: 1, lungeShots: 6 }),
  // Fagotto: evoca Trombe finché vive.
  fagotto: brass({ id: 'fagotto', ai: 'spawner', color: '#b0703a', hp: 80, radius: 7, speed: 14, damage: 0, poise: true, knockResist: 0.5, cost: 3, minDepth: 7, notes: 3, windup: 40, act: 1, recover: 30, cooldown: 200, range: 0, keepMin: 90, summon: 'tromba', summonCount: 2, maxChildren: 4 }),
  // Leggio: scuda gli alleati a tempo.
  leggio: brass({ id: 'leggio', ai: 'support', color: '#ffe6a0', hp: 30, radius: 5, speed: 46, damage: 0, poise: false, knockResist: 0, cost: 2, minDepth: 7, notes: 2, windup: 24, act: 1, recover: 24, cooldown: 200, range: 150, keepMin: 85, shieldAmount: 30, shieldRange: 150 }),
  // Bombarda: il colpo più pesante del bioma, ad area larga.
  bombarda: brass({ id: 'bombarda', ai: 'slammer', color: '#a8682a', hp: 170, radius: 10, speed: 22, damage: 28, poise: true, knockResist: 0.85, cost: 4, minDepth: 8, notes: 4, windup: 50, act: 8, recover: 56, cooldown: 30, range: 40, slamRadius: 52 }),
  // Cimbasso: anello lento di dieci note.
  cimbasso: brass({ id: 'cimbasso', ai: 'shooter', color: '#9a6a2a', hp: 60, radius: 7, speed: 30, damage: 10, poise: true, knockResist: 0.5, cost: 3, minDepth: 8, notes: 3, windup: 36, act: 1, recover: 30, cooldown: 140, range: 170, projSpeed: 90, keepMin: 70, keepMax: 130, projCount: 10, projSpread: 6.283 }),
} satisfies Record<string, EnemyDef>);

// --- Biblioteca Muta: carta, inchiostro e ladri di Voci ---
const lib = (d: Omit<EnemyDef, 'nameKey' | 'sprite'>): EnemyDef => ({ ...d, nameKey: `enemy.${d.id}`, sprite: d.id });
Object.assign(ENEMIES, {
  tarlo: lib({ id: 'tarlo', ai: 'rusher', color: '#c8b48a', hp: 40, radius: 5, speed: 58, damage: 15, poise: false, knockResist: 0, cost: 1, minDepth: 0, notes: 1, windup: 26, act: 14, recover: 30, cooldown: 36, range: 64, lungeSpeed: 320 }),
  pagina: lib({ id: 'pagina', ai: 'shooter', color: '#e8dcc0', hp: 30, radius: 5, speed: 48, damage: 12, poise: false, knockResist: 0, cost: 2, minDepth: 0, notes: 2, windup: 30, act: 1, recover: 22, cooldown: 100, range: 190, projSpeed: 130, keepMin: 80, keepMax: 140, projCount: 2, projSpread: 0.25 }),
  // Copista: non ferisce, ma ruba la Voce più vicina e scappa. Uccidilo per riaverla.
  copista: lib({ id: 'copista', ai: 'thief', color: '#a07cd8', hp: 34, radius: 5, speed: 70, damage: 0, poise: false, knockResist: 0, cost: 2, minDepth: 0, notes: 3, windup: 24, act: 1, recover: 20, cooldown: 30, range: 0, keepMin: 90, keepMax: 150 }),
  inchiostro: lib({ id: 'inchiostro', ai: 'shooter', color: '#3a3a6a', hp: 36, radius: 6, speed: 36, damage: 11, poise: false, knockResist: 0, cost: 2, minDepth: 11, notes: 2, windup: 34, act: 1, recover: 26, cooldown: 120, range: 170, projSpeed: 70, keepMin: 70, keepMax: 130, projCount: 5, projSpread: 1.0 }),
  tomo: lib({ id: 'tomo', ai: 'slammer', color: '#7a4a3a', hp: 150, radius: 9, speed: 26, damage: 24, poise: true, knockResist: 0.75, cost: 3, minDepth: 11, notes: 3, windup: 44, act: 8, recover: 50, cooldown: 30, range: 36, slamRadius: 40 }),
  segnalibro: lib({ id: 'segnalibro', ai: 'rusher', color: '#d84a5a', hp: 40, radius: 5, speed: 52, damage: 16, poise: false, knockResist: 0.1, cost: 2, minDepth: 11, notes: 2, windup: 30, act: 24, recover: 40, cooldown: 50, range: 96, lungeSpeed: 250, bounces: 2 }),
  ceralacca: lib({ id: 'ceralacca', ai: 'slammer', color: '#c83a3a', hp: 70, radius: 6, speed: 38, damage: 16, poise: false, knockResist: 0.3, cost: 2, minDepth: 11, notes: 2, windup: 32, act: 6, recover: 34, cooldown: 30, range: 30, slamRadius: 30, slamShots: 6 }),
  lettore: lib({ id: 'lettore', ai: 'shooter', color: '#f0e0a0', hp: 26, radius: 5, speed: 46, damage: 12, poise: false, knockResist: 0, cost: 2, minDepth: 11, notes: 2, windup: 28, act: 1, recover: 20, cooldown: 80, range: 210, projSpeed: 165, keepMin: 100, keepMax: 170 }),
  // Bibliotecaria: ladra più resistente, con un'aura di silenzio.
  bibliotecaria: lib({ id: 'bibliotecaria', ai: 'thief', color: '#b090e0', hp: 60, radius: 6, speed: 60, damage: 0, poise: false, knockResist: 0.2, cost: 3, minDepth: 12, notes: 4, windup: 24, act: 1, recover: 20, cooldown: 30, range: 0, keepMin: 90, keepMax: 160, silenceAura: 30 }),
  // Zittitore: scuda gli alleati e porta un'aura di silenzio.
  zittitore: lib({ id: 'zittitore', ai: 'support', color: '#6a5a8a', hp: 40, radius: 5, speed: 44, damage: 0, poise: false, knockResist: 0, cost: 2, minDepth: 12, notes: 2, windup: 24, act: 1, recover: 24, cooldown: 200, range: 150, keepMin: 85, shieldAmount: 30, shieldRange: 150, silenceAura: 44 }),
  archivista: lib({ id: 'archivista', ai: 'spawner', color: '#8a6a5a', hp: 90, radius: 7, speed: 14, damage: 0, poise: true, knockResist: 0.5, cost: 3, minDepth: 12, notes: 3, windup: 40, act: 1, recover: 30, cooldown: 200, range: 0, keepMin: 90, summon: 'tarlo', summonCount: 2, maxChildren: 4 }),
  // Censore: schianto enorme in una bolla di silenzio.
  censore: lib({ id: 'censore', ai: 'slammer', color: '#4a3a5a', hp: 190, radius: 10, speed: 22, damage: 28, poise: true, knockResist: 0.85, cost: 4, minDepth: 13, notes: 4, windup: 50, act: 8, recover: 56, cooldown: 30, range: 42, slamRadius: 52, silenceAura: 56 }),
} satisfies Record<string, EnemyDef>);

// --- Navata Allagata: varianti ---
const nave = (d: Omit<EnemyDef, 'nameKey' | 'sprite'>): EnemyDef => ({ ...d, nameKey: `enemy.${d.id}`, sprite: d.id });
Object.assign(ENEMIES, {
  goccia: nave({ id: 'goccia', ai: 'shooter', color: '#8fd6f0', hp: 20, radius: 4, speed: 44, damage: 10, poise: false, knockResist: 0, cost: 1, minDepth: 0, notes: 1, windup: 30, act: 1, recover: 22, cooldown: 110, range: 180, projSpeed: 110, keepMin: 80, keepMax: 140, projCount: 3, projSpread: 0.5 }),
  chierico: nave({ id: 'chierico', ai: 'rusher', color: '#c8d0ff', hp: 26, radius: 5, speed: 58, damage: 12, poise: false, knockResist: 0, cost: 1, minDepth: 1, notes: 1, windup: 24, act: 12, recover: 30, cooldown: 34, range: 60, lungeSpeed: 310 }),
  zampillo: nave({ id: 'zampillo', ai: 'slammer', color: '#5fb0d0', hp: 80, radius: 7, speed: 30, damage: 18, poise: true, knockResist: 0.5, cost: 2, minDepth: 4, notes: 2, windup: 38, act: 6, recover: 40, cooldown: 30, range: 32, slamRadius: 32, slamShots: 6 }),
  anguilla: nave({ id: 'anguilla', ai: 'rusher', color: '#3f8fb0', hp: 36, radius: 5, speed: 50, damage: 15, poise: false, knockResist: 0.1, cost: 2, minDepth: 3, notes: 2, windup: 28, act: 28, recover: 40, cooldown: 50, range: 100, lungeSpeed: 230, bounces: 2, currentMult: 2.5 }),
  cappellano: nave({ id: 'cappellano', ai: 'shooter', color: '#6a7ad0', hp: 50, radius: 6, speed: 30, damage: 10, poise: true, knockResist: 0.4, cost: 3, minDepth: 5, notes: 3, windup: 36, act: 1, recover: 30, cooldown: 140, range: 170, projSpeed: 85, keepMin: 70, keepMax: 130, projCount: 8, projSpread: 6.283 }),
} satisfies Record<string, EnemyDef>);

// --- Campanile Rovesciato: bronzo, pietra e orologi ---
const bell = (d: Omit<EnemyDef, 'nameKey' | 'sprite'>): EnemyDef => ({ ...d, nameKey: `enemy.${d.id}`, sprite: d.id });
Object.assign(ENEMIES, {
  rintocco: bell({ id: 'rintocco', ai: 'rusher', color: '#c8a070', hp: 46, radius: 5, speed: 58, damage: 16, poise: false, knockResist: 0, cost: 1, minDepth: 0, notes: 1, windup: 26, act: 14, recover: 30, cooldown: 36, range: 66, lungeSpeed: 320 }),
  campanella: bell({ id: 'campanella', ai: 'shooter', color: '#e8c890', hp: 34, radius: 5, speed: 44, damage: 13, poise: false, knockResist: 0, cost: 2, minDepth: 0, notes: 2, windup: 30, act: 1, recover: 22, cooldown: 100, range: 190, projSpeed: 125, keepMin: 80, keepMax: 140, projCount: 3, projSpread: 0.45 }),
  lancetta: bell({ id: 'lancetta', ai: 'shooter', color: '#d0d0e0', hp: 28, radius: 4, speed: 50, damage: 12, poise: false, knockResist: 0, cost: 1, minDepth: 0, notes: 1, windup: 24, act: 1, recover: 18, cooldown: 70, range: 210, projSpeed: 180, keepMin: 100, keepMax: 170 }),
  pendolo: bell({ id: 'pendolo', ai: 'rusher', color: '#a08060', hp: 50, radius: 6, speed: 46, damage: 18, poise: false, knockResist: 0.2, cost: 2, minDepth: 16, notes: 2, windup: 30, act: 30, recover: 40, cooldown: 50, range: 110, lungeSpeed: 240, bounces: 3 }),
  batacchio: bell({ id: 'batacchio', ai: 'slammer', color: '#8a6a4a', hp: 150, radius: 9, speed: 26, damage: 24, poise: true, knockResist: 0.75, cost: 3, minDepth: 16, notes: 3, windup: 44, act: 8, recover: 50, cooldown: 36, range: 36, slamRadius: 40, slamShots: 8 }),
  gargolla: bell({ id: 'gargolla', ai: 'rusher', color: '#7a7a80', hp: 60, radius: 6, speed: 50, damage: 18, poise: false, knockResist: 0.3, cost: 2, minDepth: 16, notes: 2, windup: 30, act: 16, recover: 36, cooldown: 44, range: 80, lungeSpeed: 300, lungeShots: 6 }),
  carillon: bell({ id: 'carillon', ai: 'shooter', color: '#f0d8a0', hp: 54, radius: 6, speed: 30, damage: 11, poise: true, knockResist: 0.4, cost: 3, minDepth: 16, notes: 3, windup: 36, act: 1, recover: 30, cooldown: 130, range: 170, projSpeed: 90, keepMin: 70, keepMax: 130, projCount: 8, projSpread: 6.283, onBeat: true }),
  orologiaio: bell({ id: 'orologiaio', ai: 'support', color: '#b0a0c0', hp: 40, radius: 5, speed: 46, damage: 0, poise: false, knockResist: 0, cost: 2, minDepth: 17, notes: 2, windup: 24, act: 1, recover: 24, cooldown: 190, range: 150, keepMin: 85, shieldAmount: 36, shieldRange: 150 }),
  campanaro: bell({ id: 'campanaro', ai: 'spawner', color: '#9a7a5a', hp: 100, radius: 7, speed: 14, damage: 0, poise: true, knockResist: 0.5, cost: 3, minDepth: 17, notes: 3, windup: 40, act: 1, recover: 30, cooldown: 200, range: 0, keepMin: 90, summon: 'rintocco', summonCount: 2, maxChildren: 4 }),
  corda: bell({ id: 'corda', ai: 'rusher', color: '#c8b080', hp: 44, radius: 5, speed: 48, damage: 17, poise: false, knockResist: 0.1, cost: 2, minDepth: 16, notes: 2, windup: 32, act: 26, recover: 40, cooldown: 50, range: 100, lungeSpeed: 250, bounces: 1 }),
  cupola: bell({ id: 'cupola', ai: 'slammer', color: '#6a6a70', hp: 210, radius: 10, speed: 22, damage: 30, poise: true, knockResist: 0.85, cost: 4, minDepth: 18, notes: 4, windup: 50, act: 8, recover: 56, cooldown: 30, range: 42, slamRadius: 54 }),
  bronzo: bell({ id: 'bronzo', ai: 'slammer', color: '#b08040', hp: 120, radius: 8, speed: 28, damage: 22, poise: true, knockResist: 0.7, cost: 3, minDepth: 18, notes: 3, windup: 40, act: 6, recover: 44, cooldown: 34, range: 34, slamRadius: 36, slamShots: 12, onBeat: true }),
} satisfies Record<string, EnemyDef>);

export const ENEMY_LIST: EnemyDef[] = Object.values(ENEMIES);
