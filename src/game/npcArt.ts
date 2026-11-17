import { makeCanvas } from '../engine/renderer';

/**
 * I personaggi del Sagrato, disegnati pixel per pixel con quattro fotogrammi d'attesa ciascuno.
 * Ognuno ha una silhouette sua (alto e magro, basso e tondo, incappucciato, con la pila di libri...),
 * un oggetto che lo racconta e un gesto: il Maestro dirige a tempo, il Liutaio batte il martelletto,
 * la candela del Custode tremola, l'Archivista sfoglia, la Campanara tira la corda.
 * Guardano a destra; il renderer li specchia verso il giocatore.
 */
export const NPC_W = 24;
export const NPC_H = 28;
export const NPC_FRAMES = 4;

type Px = (x: number, y: number, w: number, h: number, col: string) => void;
type Drawer = (p: Px, f: number) => void;

const OUTLINE = '#080a14';

/** Il Maestro: anziano direttore, frac con le code, capelli bianchi spettinati, papillon rosso, bacchetta. */
const maestro: Drawer = (p, f) => {
  // Gambe e scarpe.
  p(9, 21, 2, 6, '#2a2a36'); p(13, 21, 2, 6, '#2a2a36');
  p(8, 27, 3, 1, '#0c0c12'); p(13, 27, 3, 1, '#0c0c12');
  // Frac: busto stretto e code che scendono dietro.
  p(8, 12, 8, 10, '#1c1c28'); p(6, 17, 3, 8, '#1c1c28'); p(7, 24, 2, 1, '#14141c');
  p(9, 13, 1, 8, '#34344a');
  // Sparato bianco e papillon rosso.
  p(11, 12, 3, 6, '#e8e8f0'); p(11, 12, 3, 1, '#c02848'); p(10, 12, 1, 1, '#c02848'); p(14, 12, 1, 1, '#c02848');
  p(12, 14, 1, 1, '#9a9aa8'); p(12, 16, 1, 1, '#9a9aa8');
  // Testa: profilo, naso lungo, baffi bianchi.
  p(10, 6, 5, 6, '#f1d9b5'); p(15, 8, 1, 2, '#e8c8a0'); p(13, 8, 1, 1, '#1a1a2e');
  p(12, 10, 4, 1, '#f4f4fa'); p(11, 11, 3, 1, '#e8c8a0');
  // Capelli bianchi spettinati: ciuffi che si muovono con il gesto.
  const tuft = f % 2;
  p(9, 4, 5, 2, '#f4f4fa'); p(8, 5, 2, 4, '#f4f4fa'); p(7, 4 + tuft, 2, 2, '#dcdce8'); p(14, 4, 2, 2, '#dcdce8');
  p(9, 3 - tuft, 2, 1, '#f4f4fa'); p(12, 3, 2, 1, '#dcdce8');
  // Braccio sinistro lungo il fianco.
  p(8, 13, 1, 6, '#14141c'); p(8, 19, 1, 1, '#f1d9b5');
  // Braccio destro che dirige: quattro posizioni della battuta (giù, sinistra, destra, su).
  const hands = [[17, 15], [15, 11], [19, 11], [18, 7]] as const;
  const [hx, hy] = hands[f];
  const sx = 15;
  const sy = 13;
  const steps = 4;
  for (let i = 0; i <= steps; i++) p(Math.round(sx + ((hx - sx) * i) / steps), Math.round(sy + ((hy - sy) * i) / steps), 2, 2, '#1c1c28');
  p(hx, hy, 2, 2, '#f1d9b5');
  // Bacchetta: verso l'alto, punta dorata.
  p(hx + 2, hy - 3, 1, 3, '#f1e6c0'); p(hx + 3, hy - 5, 1, 2, '#f1e6c0'); p(hx + 3, hy - 6, 1, 1, '#ffcf5c');
};

/** Il Liutaio: basso e tozzo, barba, grembiule di cuoio, liuto a tracolla, martelletto che batte. */
const liutaio: Drawer = (p, f) => {
  // Liuto dietro la schiena: cassa tonda e manico che spunta sopra la spalla.
  p(4, 14, 6, 7, '#c8843a'); p(5, 13, 4, 1, '#c8843a'); p(5, 21, 4, 1, '#a0642a'); p(6, 16, 2, 2, '#3a2010');
  p(7, 6, 2, 8, '#8a5a2a'); p(6, 4, 3, 2, '#5a3a1a');
  // Gambe corte.
  p(9, 23, 3, 4, '#3a3a2a'); p(13, 23, 3, 4, '#3a3a2a'); p(8, 27, 4, 1, '#1a120a'); p(13, 27, 4, 1, '#1a120a');
  // Corpo largo: camicia verde e grembiule.
  p(8, 13, 9, 10, '#4a6a3a'); p(9, 15, 7, 8, '#7a4a24'); p(9, 15, 7, 1, '#9a6a3a'); p(11, 18, 3, 2, '#5a3418');
  // Testa: capelli corti castani, barba folta.
  p(9, 6, 6, 7, '#f1d9b5'); p(9, 5, 6, 2, '#5a3a1a'); p(8, 6, 1, 3, '#5a3a1a');
  p(9, 10, 6, 3, '#6a4220'); p(10, 12, 4, 1, '#6a4220'); p(13, 8, 1, 1, '#1a1a2e'); p(15, 8, 1, 1, '#e8c8a0');
  // Martelletto: si alza e batte su una tavola armonica tenuta davanti.
  p(17, 19, 5, 2, '#d8a860'); p(17, 21, 5, 1, '#a07838');
  const up = [6, 3, 0, 3][f];
  p(16, 13, 2, 3, '#4a6a3a');
  p(18, 14 + up, 2, 2, '#f1d9b5');
  p(19, 11 + up, 1, 4, '#8a5a2a'); p(18, 10 + up, 3, 2, '#9a9aa8');
  if (f === 0) p(21, 18, 1, 1, '#ffcf5c');
};

/** Il Custode dell'Organo: altissimo, incappucciato, occhi che brillano, chiavi alla cintura, candela. */
const custode: Drawer = (p, f) => {
  const sway = f === 1 || f === 2 ? 1 : 0;
  // Mantello lungo fino a terra, più largo in basso.
  p(8, 6, 8, 22, '#2a1e44'); p(7, 14, 10, 14, '#2a1e44'); p(6, 22, 12, 6, '#2a1e44');
  p(9, 8, 1, 19, '#3e2e66'); p(14, 12, 1, 15, '#1c1430');
  // Cappuccio a punta, volto in ombra con due occhi.
  p(9 + sway, 1, 6, 6, '#3a2a5a'); p(10 + sway, 0, 3, 1, '#3a2a5a'); p(10 + sway, 3, 5, 4, '#0a0812');
  p(12 + sway, 4, 1, 1, '#c4a6ff'); p(14 + sway, 4, 1, 1, '#c4a6ff');
  // Cintura con il mazzo di chiavi.
  p(8, 17, 9, 1, '#5a4a2a'); p(9, 18, 1, 2, '#c9a24a'); p(10, 19, 1, 2, '#e8c860'); p(11, 18, 1, 2, '#c9a24a');
  // Mano con la candela; la fiamma tremola.
  p(16, 14, 2, 2, '#e8d0b0'); p(17, 10, 2, 4, '#f1e6c0'); p(17, 10, 2, 1, '#d8c8a0');
  const flame = [[17, 7, 2, 3], [18, 6, 1, 4], [17, 8, 2, 2], [17, 6, 2, 4]][f];
  p(flame[0], flame[1], flame[2], flame[3], '#ffcf5c'); p(17 + (f % 2), 9, 1, 1, '#ff8a3d');
};

/** L'Archivista: piccola, occhiali tondi, crocchia grigia, vestito blu, pila di libri più alta di lei. */
const archivista: Drawer = (p, f) => {
  // Pila di libri sorretta con un braccio: dorsi di colori diversi.
  const books = ['#8a2a2a', '#2a5a8a', '#6a5a2a', '#2a6a4a', '#5a2a6a', '#8a6a2a'];
  books.forEach((col, i) => p(15 - (i % 2), 22 - i * 3, 7, 3, col));
  books.forEach((_, i) => p(15 - (i % 2), 22 - i * 3, 7, 1, '#e8dcc0'));
  // La pagina del libro in cima si gira.
  const page = [0, 2, 4, 6][f];
  p(15 + page, 4 - (f === 2 ? 1 : 0), 1, 3, '#f4ecd8');
  // Gambe e veste lunga.
  p(7, 18, 7, 9, '#2a4a6a'); p(6, 24, 9, 3, '#2a4a6a'); p(8, 19, 1, 7, '#4a7aa8'); p(7, 27, 3, 1, '#1a1a24'); p(11, 27, 3, 1, '#1a1a24');
  p(7, 13, 7, 6, '#2a4a6a'); p(8, 13, 5, 1, '#e8dcc0');
  // Braccio che sostiene la pila.
  p(13, 16, 3, 2, '#2a4a6a'); p(14, 18, 2, 1, '#f1d9b5');
  // Testa bassa con crocchia, occhiali tondi.
  const tilt = f === 3 ? 1 : 0;
  p(7, 7 + tilt, 6, 6, '#f1d9b5'); p(6, 6 + tilt, 6, 2, '#8a8a9a'); p(5, 4 + tilt, 3, 3, '#a0a0b0'); p(6, 8 + tilt, 1, 3, '#8a8a9a');
  p(9, 9 + tilt, 2, 2, '#9be7ff'); p(11, 9 + tilt, 2, 2, '#9be7ff'); p(9, 9 + tilt, 4, 1, '#3a4a5a');
};

/** La Campanara: robusta, fazzoletto rosso, maniche rimboccate, tappo nell'orecchio, tira la corda. */
const campanara: Drawer = (p, f) => {
  const pull = [0, 2, 4, 2][f];
  // Corda che scende dall'alto fino alle mani.
  p(17, 0, 1, 12 + pull, '#c8a870'); p(17, 2, 1, 1, '#9a7a48'); p(17, 6, 1, 1, '#9a7a48');
  // Gambe larghe, piegate quando tira.
  p(7, 22 + Math.floor(pull / 2), 4, 5 - Math.floor(pull / 2), '#3a2a1a'); p(14, 22 + Math.floor(pull / 2), 4, 5 - Math.floor(pull / 2), '#3a2a1a');
  p(6, 27, 5, 1, '#1a120a'); p(14, 27, 5, 1, '#1a120a');
  // Corpo robusto: gonna marrone, corpetto.
  const by = Math.floor(pull / 2);
  p(6, 12 + by, 13, 11, '#5a4a3a'); p(7, 12 + by, 11, 4, '#8a3a2a'); p(7, 17 + by, 11, 1, '#3a2a1a');
  // Braccia alzate sulla corda, avambracci nudi.
  p(14, 11 + by, 3, 3, '#8a3a2a'); p(16, 9 + pull, 3, 3, '#f1c8a0'); p(15, 12 + pull, 3, 2, '#f1c8a0');
  // Testa con fazzoletto rosso annodato e tappo giallo nell'orecchio.
  p(8, 5 + by, 7, 7, '#f1c8a0'); p(7, 3 + by, 9, 3, '#d8482a'); p(6, 5 + by, 2, 2, '#d8482a'); p(5, 7 + by, 2, 1, '#b83a20');
  p(9, 8 + by, 1, 1, '#ffd84a'); p(13, 8 + by, 1, 1, '#1a1a2e'); p(14, 10 + by, 2, 1, '#c87860');
};

const DRAWERS: Record<string, Drawer> = {
  npc_maestro: maestro,
  npc_liutaio: liutaio,
  npc_custode: custode,
  npc_archivista: archivista,
  npc_campanara: campanara,
};

/** Ha un disegno animato (gli altri personaggi usano lo sprite statico). */
export function hasNpcArt(id: string): boolean {
  return id in DRAWERS;
}

const cache = new Map<string, HTMLCanvasElement>();

/** Fotogramma `f` del personaggio, con il contorno scuro come tutti gli sprite del gioco. */
export function npcFrame(id: string, f: number): HTMLCanvasElement | null {
  const draw = DRAWERS[id];
  if (!draw) return null;
  const frame = ((f % NPC_FRAMES) + NPC_FRAMES) % NPC_FRAMES;
  const key = `${id}:${frame}`;
  const hit = cache.get(key);
  if (hit) return hit;
  const body = makeCanvas(NPC_W, NPC_H);
  const g = body.getContext('2d')!;
  draw((x, y, w, h, col) => {
    g.fillStyle = col;
    g.fillRect(x, y, w, h);
  }, frame);
  const out = makeCanvas(NPC_W + 2, NPC_H + 2);
  const o = out.getContext('2d')!;
  const data = g.getImageData(0, 0, NPC_W, NPC_H).data;
  const solid = (x: number, y: number) => x >= 0 && y >= 0 && x < NPC_W && y < NPC_H && data[(y * NPC_W + x) * 4 + 3] > 0;
  o.fillStyle = OUTLINE;
  for (let y = -1; y <= NPC_H; y++) {
    for (let x = -1; x <= NPC_W; x++) {
      if (solid(x, y)) continue;
      if (solid(x - 1, y) || solid(x + 1, y) || solid(x, y - 1) || solid(x, y + 1)) o.fillRect(x + 1, y + 1, 1, 1);
    }
  }
  o.drawImage(body, 1, 1);
  cache.set(key, out);
  return out;
}
