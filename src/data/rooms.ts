/**
 * Template di stanza della Navata Allagata. Coordinate in pixel nell'arena (x 16–464, y 22–254).
 * Le porte sono sul muro in alto, l'ingresso in basso al centro: quelle zone restano libere.
 * Il generatore può specchiare ogni template in orizzontale.
 */
export interface RoomTemplate {
  id: string;
  /** Colonne: x, y, raggio. */
  pillars: [number, number, number][];
  /** Pozze (solo estetica): x, y, raggio x, raggio y. */
  pools: [number, number, number, number][];
  /** Correnti: x, y, larghezza, altezza, direzione x, direzione y, forza in px/s. */
  currents: [number, number, number, number, number, number, number][];
  /** Ogni quanti tick arriva un'onda (0 = mai). */
  waveEvery?: number;
  /** Dove compare la ricompensa (predefinito: centro). */
  reward?: [number, number];
  /**
   * Canne d'organo (Canneto d'Ottone): x, y, schema, ogni quanti battiti sparano, sfasamento in battiti.
   * Schemi: croce (4 colpi, alterna + e x), anello (8 colpi), mira (3 colpi verso il bersaglio), ventaglio (5 colpi verso il bersaglio).
   */
  organs?: [number, number, OrganPattern, number, number][];
  /**
   * Zone di silenzio (Biblioteca Muta): x, y, raggio, periodo in battiti (0 = sempre attiva), sfasamento in battiti.
   * Dentro una zona attiva le Voci tacciono e non nascono Accordi.
   */
  silence?: [number, number, number, number, number][];
  /** Campane (Campanile Rovesciato): x, y, ogni quanti battiti rintoccano, sfasamento. Il rintocco è un anello d'urto. */
  chimes?: [number, number, number, number][];
  /** Buche che si aprono nel pavimento durante lo scontro. */
  crumble?: number;
  /** Stanza a conto alla rovescia (secondi): pulita in tempo dà una ricompensa in più. */
  countdown?: number;
}

export type OrganPattern = 'croce' | 'anello' | 'mira' | 'ventaglio';

const ROOM_LIST: RoomTemplate[] = [
  // Il Sagrato: la piazza davanti alla cattedrale sommersa, l'hub tra le run.
  { id: 'sagrato', pillars: [[150, 140, 8], [330, 140, 8]], pools: [[240, 160, 56, 14], [60, 230, 30, 8], [420, 230, 30, 8]], currents: [] },
  {
    id: 'navata',
    pillars: [[150, 98, 9], [330, 98, 9], [150, 182, 9], [330, 182, 9]],
    pools: [[90, 210, 40, 14], [400, 70, 34, 12]],
    currents: [],
  },
  {
    id: 'chiostro',
    pillars: [[315, 138, 8], [277, 203, 8], [202, 203, 8], [165, 138, 8], [202, 73, 8], [277, 73, 8]],
    pools: [[240, 138, 30, 12]],
    currents: [],
  },
  {
    id: 'corrente',
    pillars: [[110, 70, 9], [370, 70, 9], [110, 205, 9], [370, 205, 9]],
    pools: [[240, 138, 60, 16]],
    currents: [[16, 118, 448, 40, 1, 0, 48]],
    reward: [240, 90],
  },
  {
    id: 'gorgo',
    pillars: [[240, 138, 12]],
    pools: [[240, 138, 50, 22]],
    currents: [
      [130, 60, 220, 28, 1, 0, 40],
      [322, 60, 28, 156, 0, 1, 40],
      [130, 188, 220, 28, -1, 0, 40],
      [130, 60, 28, 156, 0, -1, 40],
    ],
    reward: [200, 138],
  },
  {
    id: 'colonnato',
    pillars: [[100, 88, 7], [170, 88, 7], [240, 88, 7], [310, 88, 7], [380, 88, 7], [100, 188, 7], [170, 188, 7], [310, 188, 7], [380, 188, 7]],
    pools: [[240, 138, 70, 14]],
    currents: [],
  },
  {
    id: 'canale',
    pillars: [[120, 100, 10], [360, 100, 10], [120, 190, 10], [360, 190, 10]],
    pools: [[240, 138, 26, 90]],
    currents: [[214, 22, 52, 232, 0, 1, 55]],
    reward: [170, 138],
  },
  {
    id: 'risacca',
    pillars: [[160, 138, 9], [320, 138, 9]],
    pools: [[240, 80, 50, 14], [240, 200, 50, 14]],
    currents: [],
    waveEvery: 300,
  },
  {
    id: 'cripta',
    pillars: [[90, 80, 8], [150, 170, 10], [230, 110, 7], [300, 190, 9], [360, 90, 10], [410, 170, 8], [190, 220, 6]],
    pools: [[330, 140, 30, 10]],
    currents: [],
    reward: [260, 150],
  },
  {
    id: 'allagata',
    pillars: [[400, 110, 9]],
    pools: [[140, 100, 70, 24], [340, 180, 70, 24]],
    currents: [[16, 200, 180, 40, 1, 0, 35]],
    waveEvery: 360,
  },
  {
    id: 'altare',
    pillars: [[240, 128, 16], [150, 200, 7], [330, 200, 7]],
    pools: [[240, 128, 46, 18]],
    currents: [],
    reward: [240, 178],
  },
  {
    id: 'diagonale',
    pillars: [[240, 90, 9], [240, 186, 9]],
    pools: [[120, 138, 30, 60], [360, 138, 30, 60]],
    currents: [[40, 40, 150, 200, 0, -1, 40], [290, 40, 150, 200, 0, 1, 40]],
  },
  {
    id: 'aperta',
    pillars: [],
    pools: [[120, 80, 40, 14], [360, 190, 40, 14], [240, 138, 24, 10]],
    currents: [],
    waveEvery: 260,
  },
  // Stanze speciali.
  { id: 'bottega', pillars: [[60, 70, 9], [420, 70, 9]], pools: [[240, 200, 60, 14]], currents: [] },
  { id: 'fonte', pillars: [[90, 70, 9], [390, 70, 9], [90, 206, 9], [390, 206, 9]], pools: [], currents: [] },
  { id: 'anticamera', pillars: [[60, 70, 9], [420, 70, 9]], pools: [], currents: [] },
  { id: 'evento', pillars: [[90, 70, 9], [390, 70, 9], [90, 206, 9], [390, 206, 9]], pools: [[240, 160, 50, 16]], currents: [], reward: [240, 128] },
  { id: 'segreta', pillars: [[190, 96, 7], [290, 96, 7], [190, 180, 7], [290, 180, 7]], pools: [[240, 138, 34, 12]], currents: [] },
  { id: 'boss', pillars: [[70, 70, 10], [410, 70, 10], [70, 206, 10], [410, 206, 10]], pools: [[240, 150, 120, 50]], currents: [] },
];

/** Stanze del Canneto d'Ottone: le canne d'organo sparano a tempo e colpiscono chiunque. */
const CANNETO_LIST: RoomTemplate[] = [
  { id: 'canneto', pillars: [[150, 150, 8], [330, 150, 8]], pools: [], currents: [], organs: [[240, 92, 'croce', 4, 0]], reward: [240, 190] },
  { id: 'fanfara', pillars: [[240, 182, 9]], pools: [], currents: [], organs: [[120, 82, 'mira', 4, 0], [360, 82, 'mira', 4, 2]] },
  { id: 'mantici', pillars: [[240, 88, 8], [240, 196, 8]], pools: [], currents: [], organs: [[96, 138, 'anello', 4, 0], [384, 138, 'anello', 4, 2]] },
  { id: 'tubi', pillars: [[320, 100, 8], [160, 180, 8]], pools: [], currents: [], organs: [[160, 100, 'croce', 2, 0], [320, 180, 'croce', 2, 1]] },
  { id: 'registro', pillars: [[130, 80, 8], [350, 80, 8], [130, 200, 8], [350, 200, 8]], pools: [], currents: [], organs: [[240, 130, 'anello', 4, 0]], reward: [240, 200] },
  { id: 'cassa', pillars: [], pools: [], currents: [], organs: [[90, 72, 'ventaglio', 4, 0], [390, 72, 'ventaglio', 4, 1], [90, 208, 'ventaglio', 4, 2], [390, 208, 'ventaglio', 4, 3]] },
  { id: 'pedaliera', pillars: [[240, 110, 10]], pools: [], currents: [], organs: [[140, 200, 'mira', 2, 0], [340, 200, 'mira', 2, 1]], reward: [240, 160] },
  { id: 'consolle', pillars: [[100, 120, 7], [380, 120, 7]], pools: [], currents: [], organs: [[240, 72, 'croce', 4, 0], [150, 180, 'mira', 4, 2], [330, 180, 'mira', 4, 2]] },
  { id: 'boss_canneto', pillars: [], pools: [], currents: [], organs: [[64, 62, 'anello', 8, 0], [416, 62, 'anello', 8, 2], [64, 214, 'anello', 8, 4], [416, 214, 'anello', 8, 6]] },
];

/** Stanze della Biblioteca Muta: zone di silenzio fisse o a intermittenza. */
const BIBLIOTECA_LIST: RoomTemplate[] = [
  { id: 'biblioteca', pillars: [[130, 90, 8], [350, 90, 8], [130, 190, 8], [350, 190, 8]], pools: [], currents: [], silence: [[240, 138, 40, 0, 0]], reward: [240, 200] },
  { id: 'scaffali', pillars: [[100, 80, 7], [160, 80, 7], [320, 80, 7], [380, 80, 7], [100, 200, 7], [160, 200, 7], [320, 200, 7], [380, 200, 7]], pools: [], currents: [], silence: [[240, 80, 34, 4, 0], [240, 200, 34, 4, 4]] },
  { id: 'lettura', pillars: [[240, 138, 10]], pools: [], currents: [], silence: [[130, 138, 44, 0, 0], [350, 138, 44, 0, 0]], reward: [240, 190] },
  { id: 'archivio', pillars: [[180, 110, 8], [300, 110, 8], [180, 170, 8], [300, 170, 8]], pools: [], currents: [], silence: [[240, 138, 60, 4, 0]] },
  { id: 'corridoio', pillars: [[120, 138, 7], [200, 138, 7], [280, 138, 7], [360, 138, 7]], pools: [], currents: [], silence: [[80, 80, 34, 2, 0], [400, 200, 34, 2, 1]], reward: [240, 190] },
  { id: 'scriptorium', pillars: [[100, 100, 8], [380, 100, 8], [100, 180, 8], [380, 180, 8]], pools: [], currents: [], silence: [[240, 90, 30, 0, 0], [170, 190, 30, 4, 2], [310, 190, 30, 4, 0]] },
  { id: 'indice', pillars: [], pools: [], currents: [], silence: [[120, 80, 36, 4, 0], [360, 80, 36, 4, 1], [120, 200, 36, 4, 2], [360, 200, 36, 4, 3]] },
  { id: 'legatoria', pillars: [[240, 90, 9], [160, 190, 8], [320, 190, 8]], pools: [], currents: [], silence: [[240, 170, 50, 8, 0]], reward: [240, 130] },
  { id: 'boss_biblioteca', pillars: [[100, 138, 8], [380, 138, 8]], pools: [], currents: [], silence: [[240, 138, 36, 8, 0]] },
];

export const BIBLIOTECA_ROOMS = BIBLIOTECA_LIST.filter((r) => r.id !== 'boss_biblioteca').map((r) => r.id);

/** Stanze del Campanile Rovesciato: rintocchi, pavimento che crolla, conto alla rovescia. */
const CAMPANILE_LIST: RoomTemplate[] = [
  { id: 'campanile', pillars: [[130, 100, 8], [350, 100, 8], [130, 190, 8], [350, 190, 8]], pools: [], currents: [], chimes: [[240, 76, 8, 0]], reward: [240, 190] },
  { id: 'cella', pillars: [[240, 150, 9]], pools: [], currents: [], chimes: [[120, 80, 8, 0], [360, 200, 8, 0]], reward: [240, 200] },
  { id: 'scala', pillars: [[140, 100, 8], [340, 180, 8]], pools: [], currents: [], crumble: 4 },
  { id: 'quadrante', pillars: [[150, 90, 7], [330, 90, 7], [150, 190, 7], [330, 190, 7]], pools: [], currents: [], chimes: [[240, 138, 8, 0]], countdown: 45, reward: [240, 200] },
  { id: 'loggia', pillars: [[100, 138, 8], [380, 138, 8]], pools: [], currents: [], crumble: 6, chimes: [[240, 70, 8, 4]] },
  { id: 'cuspide', pillars: [[240, 90, 9]], pools: [], currents: [], crumble: 3, countdown: 40 },
  { id: 'ingranaggi', pillars: [[240, 80, 7], [240, 200, 7]], pools: [], currents: [], chimes: [[100, 138, 8, 0], [380, 138, 8, 0]], countdown: 50 },
  { id: 'castello', pillars: [[110, 80, 8], [370, 80, 8], [110, 200, 8], [370, 200, 8], [240, 138, 8]], pools: [], currents: [], crumble: 5, reward: [240, 190] },
  { id: 'boss_campanile', pillars: [], pools: [], currents: [], chimes: [[90, 60, 8, 0], [390, 60, 8, 4]] },
  // Area finale: la soglia unisce le meccaniche dei quattro biomi.
  { id: 'soglia', pillars: [[120, 138, 8], [360, 138, 8]], pools: [[240, 210, 50, 12]], currents: [], organs: [[240, 80, 'croce', 4, 0]], silence: [[240, 190, 36, 4, 0]], chimes: [[240, 138, 8, 2]] },
  { id: 'boss_silenzio', pillars: [], pools: [], currents: [] },
];

export const CAMPANILE_ROOMS = CAMPANILE_LIST.filter((r) => !['boss_campanile', 'soglia', 'boss_silenzio'].includes(r.id)).map((r) => r.id);

/** Template di combattimento del Canneto (la stanza del boss è a parte). */
export const CANNETO_ROOMS = CANNETO_LIST.filter((r) => r.id !== 'boss_canneto').map((r) => r.id);

export const ROOMS: Record<string, RoomTemplate> = Object.fromEntries([...ROOM_LIST, ...CANNETO_LIST, ...BIBLIOTECA_LIST, ...CAMPANILE_LIST].map((r) => [r.id, r]));

/** Template estratti per le stanze di combattimento. */
export const COMBAT_ROOMS = ['navata', 'chiostro', 'corrente', 'gorgo', 'colonnato', 'canale', 'risacca', 'cripta', 'allagata', 'altare', 'diagonale', 'aperta'];
