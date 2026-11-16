import { makeCanvas } from './renderer';

/** Font pixel 3x5 generato da codice: 15 bit per glifo, riga per riga. */
const GLYPHS: Record<string, string> = {
  '0': '111101101101111', '1': '010110010010111', '2': '111001111100111', '3': '111001111001111',
  '4': '101101111001001', '5': '111100111001111', '6': '111100111101111', '7': '111001001001001',
  '8': '111101111101111', '9': '111101111001111',
  A: '111101111101101', B: '110101110101110', C: '111100100100111', D: '110101101101110',
  E: '111100111100111', F: '111100111100100', G: '111100101101111', H: '101101111101101',
  I: '111010010010111', J: '001001001101111', K: '101101110101101', L: '100100100100111',
  M: '101111111101101', N: '110101101101101', O: '111101101101111', P: '111101111100100',
  Q: '111101101111001', R: '110101110101101', S: '011100010001110', T: '111010010010010',
  U: '101101101101111', V: '101101101101010', W: '101101111111101', X: '101101010101101',
  Y: '101101010010010', Z: '111001010100111',
  '-': '000000111000000', '.': '000000000000010', ':': '000010000010000', '!': '010010010000010',
  '+': '000010111010000', '/': '001001010100100', '%': '101001010100101', "'": '010010000000000',
};

const CHARS = Object.keys(GLYPHS);
const atlases = new Map<string, HTMLCanvasElement>();

function atlas(color: string): HTMLCanvasElement {
  let a = atlases.get(color);
  if (a) return a;
  a = makeCanvas(CHARS.length * 4, 5);
  const g = a.getContext('2d')!;
  g.fillStyle = color;
  CHARS.forEach((ch, i) => {
    const bits = GLYPHS[ch];
    for (let k = 0; k < 15; k++) if (bits[k] === '1') g.fillRect(i * 4 + (k % 3), Math.floor(k / 3), 1, 1);
  });
  atlases.set(color, a);
  return a;
}

export function textWidth(text: string, scale = 1): number {
  return (text.length * 4 - 1) * scale;
}

/** `align`: 0 sinistra, 1 centro, 2 destra. Solo maiuscole ASCII, cifre e pochi simboli. */
export function drawText(c: CanvasRenderingContext2D, text: string, x: number, y: number, color: string, scale = 1, align = 0): void {
  const a = atlas(color);
  let cx = Math.round(align === 1 ? x - textWidth(text, scale) / 2 : align === 2 ? x - textWidth(text, scale) : x);
  const cy = Math.round(y);
  for (let i = 0; i < text.length; i++) {
    const idx = CHARS.indexOf(text[i]);
    if (idx >= 0) c.drawImage(a, idx * 4, 0, 3, 5, cx, cy, 3 * scale, 5 * scale);
    cx += 4 * scale;
  }
}

/** Testo con ombra scura, leggibile su qualunque sfondo. */
export function drawTextShadow(c: CanvasRenderingContext2D, text: string, x: number, y: number, color: string, scale = 1, align = 0): void {
  drawText(c, text, x + scale, y + scale, '#05060c', scale, align);
  drawText(c, text, x, y, color, scale, align);
}
