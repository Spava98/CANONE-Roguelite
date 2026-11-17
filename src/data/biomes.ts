import { COMBAT_ROOMS, CANNETO_ROOMS, BIBLIOTECA_ROOMS, CAMPANILE_ROOMS } from './rooms';

export type BiomeId = 'navata' | 'canneto' | 'biblioteca' | 'campanile' | 'silenzio';

/** Colori del pavimento e dei muri di un bioma (solo estetica). */
export interface BiomePalette {
  bg: string;
  brick: string;
  tiles: string[];
  grid: string;
  speck: [string, string];
  crack: string;
  wall: string;
  wallTop: string;
  border: string;
  pool: string;
  poolEdge: string;
  /** Colonne: corpo, luce, ombra, capitello, filo del capitello. */
  stone: [string, string, string, string, string];
}

/** Un bioma: stanze, nemici, boss e palette. Nome in i18n: `biome.<id>` e `hud.biome.<id>`. */
export interface BiomeDef {
  id: BiomeId;
  index: number;
  /** Template delle stanze di combattimento. */
  rooms: string[];
  /** Nemici che possono comparire (filtrati poi per strato con `minDepth`). */
  enemies: string[];
  /** Varianti di boss: una per run, scelta dal seed. */
  bosses: string[];
  /** Mini-boss possibili a metà bioma. */
  minibosses: string[];
  /** Stanze prima del boss. */
  roomsMin: number;
  roomsMax: number;
  palette: BiomePalette;
  /** Template della stanza del boss e del mini-boss. */
  bossRoom: string;
  /** Area finale: dopo il suo boss la run è vinta. */
  final?: boolean;
}

const NAVATA_ENEMIES = ['sordina', 'stonatore', 'basso', 'corista', 'annegato', 'mantice', 'risacca', 'goccia', 'chierico', 'zampillo', 'anguilla', 'cappellano'];
const CAMPANILE_ENEMIES = ['rintocco', 'campanella', 'lancetta', 'pendolo', 'batacchio', 'gargolla', 'carillon', 'orologiaio', 'campanaro', 'corda', 'cupola', 'bronzo'];
/** L'area finale pesca dal meglio di ogni bioma. */
const FINALE_ENEMIES = ['risacca', 'basso', 'tuba', 'cimbasso', 'copista', 'censore', 'gargolla', 'bronzo', 'carillon'];
const BIBLIOTECA_ENEMIES = ['tarlo', 'pagina', 'copista', 'inchiostro', 'tomo', 'segnalibro', 'ceralacca', 'lettore', 'bibliotecaria', 'zittitore', 'archivista', 'censore'];
const CANNETO_ENEMIES = ['tromba', 'cornetta', 'ottavino', 'flicorno', 'piatti', 'sassofono', 'tuba', 'trombone', 'fagotto', 'leggio', 'bombarda', 'cimbasso'];

export const BIOMES: BiomeDef[] = [
  {
    id: 'navata', index: 0, rooms: COMBAT_ROOMS, enemies: NAVATA_ENEMIES, bosses: ['organaro', 'acquasantiera', 'corale'], minibosses: ['sagrestano', 'cantoria'], roomsMin: 8, roomsMax: 9, bossRoom: 'boss',
    palette: {
      bg: '#0d1122', brick: '#080b17', tiles: ['#172039', '#19233f', '#151d35', '#1b2644'], grid: '#0f1529',
      speck: ['#24305a', '#111830'], crack: '#0b1021', wall: '#1c2547', wallTop: '#34448a', border: '#2a366a',
      pool: 'rgba(70,160,190,0.14)', poolEdge: 'rgba(150,225,245,0.16)',
      stone: ['#2c3a68', '#42548f', '#1e2849', '#5567a6', '#7a8cd0'],
    },
  },
  {
    id: 'canneto', index: 1, rooms: CANNETO_ROOMS, enemies: CANNETO_ENEMIES, bosses: ['fanfara', 'ventilabro', 'ottonaio'], minibosses: ['trombettiere', 'timpanista'], roomsMin: 8, roomsMax: 9, bossRoom: 'boss_canneto',
    palette: {
      bg: '#140e08', brick: '#0b0704', tiles: ['#2a1e12', '#2e2214', '#261b10', '#322516'], grid: '#1d150c',
      speck: ['#4a3820', '#1a1208'], crack: '#120c06', wall: '#3a2a14', wallTop: '#8a6a30', border: '#5a4220',
      pool: 'rgba(200,150,60,0.12)', poolEdge: 'rgba(255,210,120,0.14)',
      stone: ['#5a3e18', '#8a6428', '#3a260c', '#a87c32', '#ffd27a'],
    },
  },
  {
    id: 'biblioteca', index: 2, rooms: BIBLIOTECA_ROOMS, enemies: BIBLIOTECA_ENEMIES, bosses: ['bibliotecario', 'palinsesto', 'indice'], minibosses: ['rilegatore', 'amanuense'], roomsMin: 8, roomsMax: 9, bossRoom: 'boss_biblioteca',
    palette: {
      bg: '#100e15', brick: '#08070c', tiles: ['#1e1a26', '#221d2b', '#1b1722', '#25202f'], grid: '#16131c',
      speck: ['#3a3248', '#120f17'], crack: '#0d0b11', wall: '#2a2236', wallTop: '#5c4e78', border: '#3e3452',
      pool: 'rgba(160,140,200,0.10)', poolEdge: 'rgba(210,190,255,0.12)',
      stone: ['#3a2a3a', '#5a4258', '#24182a', '#6a5070', '#a080b0'],
    },
  },
  {
    id: 'campanile', index: 3, rooms: CAMPANILE_ROOMS, enemies: CAMPANILE_ENEMIES, bosses: ['campanone', 'orologio', 'scampanio'], minibosses: ['contrappeso', 'carillonista'], roomsMin: 8, roomsMax: 9, bossRoom: 'boss_campanile',
    palette: {
      bg: '#121010', brick: '#0a0909', tiles: ['#22201f', '#262322', '#1e1c1b', '#2a2725'], grid: '#191716',
      speck: ['#3e3a37', '#141211'], crack: '#0e0c0c', wall: '#33302d', wallTop: '#7a6f66', border: '#4a4440',
      pool: 'rgba(180,120,100,0.10)', poolEdge: 'rgba(230,170,150,0.12)',
      stone: ['#4a4440', '#6a625c', '#2e2a28', '#7a716a', '#b0a69c'],
    },
  },
  {
    id: 'silenzio', index: 4, rooms: ['soglia'], enemies: FINALE_ENEMIES, bosses: ['silenzio'], minibosses: [], roomsMin: 2, roomsMax: 2, bossRoom: 'boss_silenzio', final: true,
    palette: {
      bg: '#060609', brick: '#030305', tiles: ['#0d0d12', '#101016', '#0b0b0f', '#121219'], grid: '#0a0a0e',
      speck: ['#2a2a36', '#08080b'], crack: '#050507', wall: '#14141c', wallTop: '#5a5a70', border: '#22222c',
      pool: 'rgba(220,220,255,0.06)', poolEdge: 'rgba(240,240,255,0.10)',
      stone: ['#1a1a24', '#2a2a38', '#101018', '#3a3a4c', '#8a8aa8'],
    },
  },
];

/** Strati di profondità in più per ogni bioma: la difficoltà cresce di bioma in bioma. */
export const DEPTH_PER_BIOME = 5;
