import { makeCanvas } from './renderer';
import { GLYPHS, GLYPH_HEIGHT } from './pixelGlyphs';

/**
 * Testo pixel per le schermate HTML: interpreta un markup minimo (`<kbd>`, `<b>` con colore facoltativo, `<br>`),
 * va a capo entro una larghezza e disegna tutto su un canvas da ingrandire senza sfumature.
 */

export interface Run {
  text: string;
  color: string;
  kbd?: boolean;
}

export interface PixelTextOptions {
  color: string;
  /** Colore del testo in `<b>` senza colore esplicito. */
  bold?: string;
  /** Larghezza massima in pixel del font (prima dell'ingrandimento). */
  maxWidth?: number;
  align?: 'left' | 'center';
  /** Ombra di un pixel in basso a destra (null per toglierla). */
  shadow?: string | null;
}

const LINE = GLYPH_HEIGHT + 2;
const SPACE = 3;
const KBD_PAD = 2;
const FALLBACK = '?';

const ENTITIES: Record<string, string> = { '&amp;': '&', '&lt;': '<', '&gt;': '>', '&quot;': '"', '&#39;': "'", '&nbsp;': ' ' };
const decode = (s: string): string => s.replace(/&(amp|lt|gt|quot|#39|nbsp);/g, (m) => ENTITIES[m] ?? m);

/** Scompone il markup in tratti con colore; `\n` separa le righe. */
export function parseMarkup(markup: string, color: string, bold = '#f1e6c0'): Run[] {
  const runs: Run[] = [];
  const re = /<kbd>(.*?)<\/kbd>|<b(?:\s+style="color:\s*([^";]+);?")?>(.*?)<\/b>|<br\s*\/?>|<[^>]+>|([^<]+)/gs;
  let m: RegExpExecArray | null;
  while ((m = re.exec(markup))) {
    if (m[1] !== undefined) runs.push({ text: decode(m[1]), color: '#d8dcef', kbd: true });
    else if (m[3] !== undefined) runs.push({ text: decode(m[3]), color: m[2]?.trim() || bold });
    else if (m[0].startsWith('<br')) runs.push({ text: '\n', color });
    else if (m[4] !== undefined) runs.push({ text: decode(m[4]), color });
  }
  return runs;
}

function glyph(ch: string): string[] {
  return GLYPHS[ch] ?? GLYPHS[FALLBACK];
}

function wordWidth(s: string): number {
  let w = 0;
  for (const ch of s) w += glyph(ch)[0].length + 1;
  return Math.max(0, w - 1);
}

interface Piece {
  text: string;
  color: string;
  kbd: boolean;
  width: number;
}

interface Line {
  pieces: { piece: Piece; x: number }[];
  width: number;
}

function layout(runs: Run[], maxWidth: number): Line[] {
  const lines: Line[] = [{ pieces: [], width: 0 }];
  let pendingSpace = false;
  const newLine = () => {
    lines.push({ pieces: [], width: 0 });
    pendingSpace = false;
  };
  const place = (p: Piece) => {
    let line = lines[lines.length - 1];
    let gap = line.pieces.length > 0 ? (pendingSpace ? SPACE + 1 : 1) : 0;
    if (line.pieces.length > 0 && line.width + gap + p.width > maxWidth) {
      line = { pieces: [], width: 0 };
      lines.push(line);
      gap = 0;
    }
    line.pieces.push({ piece: p, x: line.width + gap });
    line.width += gap + p.width;
    pendingSpace = false;
  };
  for (const r of runs) {
    if (r.text === '\n') {
      newLine();
      continue;
    }
    if (r.kbd) {
      place({ text: r.text, color: r.color, kbd: true, width: wordWidth(r.text) + KBD_PAD * 2 });
      continue;
    }
    for (const part of r.text.split(/(\s+)/)) {
      if (part === '') continue;
      if (/^\s+$/.test(part)) {
        if (part.includes('\n')) newLine();
        else pendingSpace = true;
        continue;
      }
      place({ text: part, color: r.color, kbd: false, width: wordWidth(part) });
    }
  }
  return lines;
}

function drawWord(g: CanvasRenderingContext2D, text: string, x: number, y: number, color: string, shadow: string | null): void {
  let cx = x;
  for (const ch of text) {
    const rows = glyph(ch);
    const w = rows[0].length;
    for (let ry = 0; ry < rows.length; ry++) {
      for (let rx = 0; rx < w; rx++) {
        if (rows[ry][rx] !== '#') continue;
        if (shadow) {
          g.fillStyle = shadow;
          g.fillRect(cx + rx + 1, y + ry + 1, 1, 1);
        }
        g.fillStyle = color;
        g.fillRect(cx + rx, y + ry, 1, 1);
      }
    }
    cx += w + 1;
  }
}

/** Disegna il testo su un canvas a scala 1 (da ingrandire con image-rendering: pixelated). */
export function renderPixelText(markup: string, opts: PixelTextOptions): HTMLCanvasElement {
  const runs = parseMarkup(markup, opts.color, opts.bold);
  const lines = layout(runs, opts.maxWidth ?? 100000);
  while (lines.length > 1 && lines[lines.length - 1].pieces.length === 0) lines.pop();
  const width = Math.max(1, ...lines.map((l) => l.width)) + 1;
  const height = lines.length * LINE;
  const cv = makeCanvas(width, height);
  const g = cv.getContext('2d')!;
  const shadow = opts.shadow === undefined ? '#05060c' : opts.shadow;
  lines.forEach((line, li) => {
    const ox = opts.align === 'center' ? Math.floor((width - 1 - line.width) / 2) : 0;
    const y = li * LINE;
    for (const { piece, x } of line.pieces) {
      if (piece.kbd) {
        g.fillStyle = '#4a5280';
        g.fillRect(ox + x, y, piece.width, GLYPH_HEIGHT + 1);
        g.fillStyle = '#1a1e33';
        g.fillRect(ox + x + 1, y + 1, piece.width - 2, GLYPH_HEIGHT - 1);
        drawWord(g, piece.text, ox + x + KBD_PAD, y, piece.color, null);
      } else {
        drawWord(g, piece.text, ox + x, y, piece.color, shadow);
      }
    }
  });
  return cv;
}

/** Caratteri del testo (markup escluso) che il font non sa disegnare: per il validatore. */
export function missingGlyphs(markup: string): string[] {
  const out = new Set<string>();
  for (const r of parseMarkup(markup, '#fff')) for (const ch of r.text) if (!/\s/.test(ch) && !GLYPHS[ch]) out.add(ch);
  return [...out];
}
