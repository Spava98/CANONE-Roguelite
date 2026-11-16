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
}

const ROOM_LIST: RoomTemplate[] = [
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

export const ROOMS: Record<string, RoomTemplate> = Object.fromEntries(ROOM_LIST.map((r) => [r.id, r]));

/** Template estratti per le stanze di combattimento. */
export const COMBAT_ROOMS = ['navata', 'chiostro', 'corrente', 'gorgo', 'colonnato', 'canale', 'risacca', 'cripta', 'allagata', 'altare', 'diagonale', 'aperta'];
