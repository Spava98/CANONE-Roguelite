/**
 * Cuoce la pixel art del gioco (sprite a caratteri, boss, personaggi, eventi, oggetti, font) in PNG per Godot:
 * godot/assets/art/*.png + art.json (indice degli atlanti). I moduli d'arte usano solo fillRect/getImageData/drawImage,
 * quindi girano in Node con un canvas finto, senza browser. Avvio: `npm run bake-art` dopo ogni modifica all'arte.
 */
declare function require(id: 'node:fs'): { mkdirSync(p: string, o: { recursive: boolean }): void; writeFileSync(p: string, d: string | Uint8Array): void };
declare function require(id: 'node:zlib'): { deflateSync(b: Uint8Array): Uint8Array };
const { mkdirSync, writeFileSync } = require('node:fs');
const { deflateSync } = require('node:zlib');
export {};

// ─── Canvas finto ──────────────────────────────────────────────────────

function parseColor(s: string): [number, number, number, number] {
  s = s.trim();
  if (s.startsWith('#')) {
    let h = s.slice(1);
    if (h.length === 3) h = h.split('').map((c) => c + c).join('');
    const n = parseInt(h.slice(0, 6), 16);
    const a = h.length === 8 ? parseInt(h.slice(6), 16) / 255 : 1;
    return [(n >> 16) & 255, (n >> 8) & 255, n & 255, a];
  }
  const m = s.match(/rgba?\(([^)]+)\)/);
  if (m) {
    const p = m[1].split(',').map((x) => parseFloat(x));
    return [p[0], p[1], p[2], p.length > 3 ? p[3] : 1];
  }
  throw new Error(`colore non gestito: ${s}`);
}

class FakeCanvas {
  private w = 1;
  private h = 1;
  data = new Uint8ClampedArray(4);
  constructor(w = 1, h = 1) {
    this.w = w;
    this.h = h;
    this.data = new Uint8ClampedArray(w * h * 4);
  }
  get width(): number { return this.w; }
  set width(v: number) { this.w = v; this.data = new Uint8ClampedArray(v * this.h * 4); }
  get height(): number { return this.h; }
  set height(v: number) { this.h = v; this.data = new Uint8ClampedArray(this.w * v * 4); }
  getContext(): FakeCtx {
    return new FakeCtx(this);
  }
}

class FakeCtx {
  fillStyle = '#000000';
  globalCompositeOperation = 'source-over';
  imageSmoothingEnabled = false;
  constructor(private cv: FakeCanvas) {}
  private put(x: number, y: number, r: number, g: number, b: number, a: number): void {
    const { width, height, data } = this.cv;
    if (x < 0 || y < 0 || x >= width || y >= height) return;
    const i = (y * width + x) * 4;
    if (this.globalCompositeOperation === 'source-in') {
      const da = data[i + 3] / 255;
      data[i] = r; data[i + 1] = g; data[i + 2] = b; data[i + 3] = Math.round(a * da * 255);
      return;
    }
    const da = data[i + 3] / 255;
    const oa = a + da * (1 - a);
    if (oa <= 0) return;
    data[i] = Math.round((r * a + data[i] * da * (1 - a)) / oa);
    data[i + 1] = Math.round((g * a + data[i + 1] * da * (1 - a)) / oa);
    data[i + 2] = Math.round((b * a + data[i + 2] * da * (1 - a)) / oa);
    data[i + 3] = Math.round(oa * 255);
  }
  fillRect(x: number, y: number, w: number, h: number): void {
    const [r, g, b, a] = parseColor(this.fillStyle);
    const x0 = Math.round(x), y0 = Math.round(y), x1 = Math.round(x + w), y1 = Math.round(y + h);
    if (this.globalCompositeOperation === 'source-in') {
      for (let yy = 0; yy < this.cv.height; yy++) for (let xx = 0; xx < this.cv.width; xx++) {
        if (xx >= x0 && xx < x1 && yy >= y0 && yy < y1) this.put(xx, yy, r, g, b, a);
        else this.cv.data.fill(0, (yy * this.cv.width + xx) * 4, (yy * this.cv.width + xx) * 4 + 4);
      }
      return;
    }
    for (let yy = y0; yy < y1; yy++) for (let xx = x0; xx < x1; xx++) this.put(xx, yy, r, g, b, a);
  }
  drawImage(src: FakeCanvas, dx: number, dy: number): void {
    for (let y = 0; y < src.height; y++) for (let x = 0; x < src.width; x++) {
      const i = (y * src.width + x) * 4;
      if (src.data[i + 3] === 0) continue;
      this.put(dx + x, dy + y, src.data[i], src.data[i + 1], src.data[i + 2], src.data[i + 3] / 255);
    }
  }
  getImageData(x: number, y: number, w: number, h: number): { data: Uint8ClampedArray } {
    const out = new Uint8ClampedArray(w * h * 4);
    for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) {
      const s = ((y + yy) * this.cv.width + x + xx) * 4;
      out.set(this.cv.data.subarray(s, s + 4), (yy * w + xx) * 4);
    }
    return { data: out };
  }
}

(globalThis as unknown as { document: unknown }).document = {
  createElement: () => new FakeCanvas(1, 1),
};
// ─── PNG ───────────────────────────────────────────────────────────────

const CRC = (() => {
  const t = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    t[n] = c >>> 0;
  }
  return t;
})();
function crc32(b: Uint8Array): number {
  let c = 0xffffffff;
  for (const x of b) c = CRC[(c ^ x) & 255] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}
function chunk(type: string, body: Uint8Array): Uint8Array {
  const out = new Uint8Array(12 + body.length);
  const dv = new DataView(out.buffer);
  dv.setUint32(0, body.length);
  for (let i = 0; i < 4; i++) out[4 + i] = type.charCodeAt(i);
  out.set(body, 8);
  dv.setUint32(8 + body.length, crc32(out.subarray(4, 8 + body.length)));
  return out;
}
function png(cv: FakeCanvas): Uint8Array {
  const { width: w, height: h, data } = cv;
  const raw = new Uint8Array((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) raw.set(data.subarray(y * w * 4, (y + 1) * w * 4), y * (w * 4 + 1) + 1);
  const ihdr = new Uint8Array(13);
  const dv = new DataView(ihdr.buffer);
  dv.setUint32(0, w);
  dv.setUint32(4, h);
  ihdr[8] = 8; ihdr[9] = 6;
  const parts = [new Uint8Array([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', deflateSync(raw)), chunk('IEND', new Uint8Array())];
  const out = new Uint8Array(parts.reduce((s, p) => s + p.length, 0));
  let o = 0;
  for (const p of parts) { out.set(p, o); o += p.length; }
  return out;
}

// ─── Cottura ───────────────────────────────────────────────────────────

const { SPRITES } = await import('../data/sprites');
const { buildSprite } = await import('../engine/sprites');
const { bossFrame, BOSS_W, BOSS_H } = await import('../game/bossArt');
const { npcFrame, NPC_W, NPC_H, NPC_FRAMES } = await import('../game/npcArt');
const { eventFrame, EVENT_W, EVENT_H, EVENT_FRAMES } = await import('../game/eventArt');
const { itemIcon, categoryIcon, ICON_SIZE } = await import('../game/itemIcons');
const { CATEGORY_MOTIF } = await import('../data/itemArt');
const { RELICS } = await import('../data/relics');
const { BOONS, TIMBRO_COLOR } = await import('../data/boons');
const { PARTITURE } = await import('../data/partiture');
const { GLYPHS, GLYPH_HEIGHT } = await import('../engine/pixelGlyphs');

const outDir = 'godot/assets/art';
mkdirSync(outDir, { recursive: true });
const index: Record<string, unknown> = {};

/** Impila celle uguali in un atlante a griglia. */
function atlas(name: string, cells: FakeCanvas[], cw: number, ch: number, cols: number): void {
  const rows = Math.max(1, Math.ceil(cells.length / cols));
  const cv = new FakeCanvas(1, 1);
  cv.width = cw * cols;
  cv.height = ch * rows;
  const g = cv.getContext();
  cells.forEach((c, i) => g.drawImage(c, (i % cols) * cw, Math.floor(i / cols) * ch));
  writeFileSync(`${outDir}/${name}.png`, png(cv));
}

// Sprite a caratteri: un atlante a scaffali (altezze diverse), con il rettangolo di ognuno.
{
  const ids = Object.keys(SPRITES);
  const built = ids.map((id) => buildSprite(SPRITES[id]).img as unknown as FakeCanvas);
  const W = 512;
  let x = 0, y = 0, rowH = 0;
  const rects: Record<string, [number, number, number, number]> = {};
  built.forEach((c, i) => {
    if (x + c.width > W) { x = 0; y += rowH + 1; rowH = 0; }
    rects[ids[i]] = [x, y, c.width, c.height];
    x += c.width + 1;
    rowH = Math.max(rowH, c.height);
  });
  const cv = new FakeCanvas(1, 1);
  cv.width = W;
  cv.height = y + rowH;
  const g = cv.getContext();
  built.forEach((c, i) => g.drawImage(c, rects[ids[i]][0], rects[ids[i]][1]));
  writeFileSync(`${outDir}/sprites.png`, png(cv));
  index.sprites = rects;
}

// Boss: per ognuno una griglia 8 fotogrammi × (3 pose × 3 fasi), poi le stesse righe in bianco per il lampo.
{
  const bosses: string[] = [];
  for (const id of ['organaro', 'acquasantiera', 'corale', 'fanfara', 'ventilabro', 'ottonaio', 'bibliotecario', 'palinsesto', 'indice', 'campanone', 'orologio', 'scampanio', 'silenzio', 'prima_voce']) {
    const cells: FakeCanvas[] = [];
    const flashes: FakeCanvas[] = [];
    for (const pose of ['idle', 'windup', 'act'] as const) for (let ph = 1; ph <= 3; ph++) for (let f = 0; f < 8; f++) {
      const fr = bossFrame(id, pose, ph, f);
      if (!fr) throw new Error(`boss senza arte: ${id}`);
      cells.push(fr.img as unknown as FakeCanvas);
      flashes.push(fr.flash as unknown as FakeCanvas);
    }
    atlas(`boss_${id}`, [...cells, ...flashes], BOSS_W + 2, BOSS_H + 2, 8);
    bosses.push(id);
  }
  index.boss = { ids: bosses, w: BOSS_W + 2, h: BOSS_H + 2, frames: 8, poses: ['idle', 'windup', 'act'], phases: 3 };
}

// Personaggi del Sagrato ed eventi.
{
  const npcs = ['npc_liutaio', 'npc_custode', 'npc_archivista', 'npc_campanara'];
  const ok: string[] = [];
  for (const id of npcs) {
    const cells: FakeCanvas[] = [];
    for (let f = 0; f < NPC_FRAMES; f++) {
      const fr = npcFrame(id, f);
      if (fr) cells.push(fr as unknown as FakeCanvas);
    }
    if (cells.length) { atlas(id, cells, NPC_W + 2, NPC_H + 2, NPC_FRAMES); ok.push(id); }
  }
  index.npc = { ids: ok, w: NPC_W + 2, h: NPC_H + 2, frames: NPC_FRAMES };
  const events = ['mercante_d_ombre', 'pozzo_dei_desideri', 'cantore_ferito', 'metronomo_infranto'];
  const evOk: string[] = [];
  for (const id of events) {
    const cells: FakeCanvas[] = [];
    for (const used of [false, true]) for (let f = 0; f < EVENT_FRAMES; f++) {
      const fr = eventFrame(id, f, used);
      if (fr) cells.push(fr as unknown as FakeCanvas);
    }
    if (cells.length) { atlas(`event_${id}`, cells, (cells[0].width), cells[0].height, EVENT_FRAMES); evOk.push(id); }
  }
  index.event = { ids: evOk, w: EVENT_W + 2, h: EVENT_H + 2, frames: EVENT_FRAMES };
}

// Oggetti: reliquie, doni, Partiture, categorie (il dono tinto per Timbro), in un atlante 16x16.
{
  const keys: string[] = [];
  const cells: FakeCanvas[] = [];
  const add = (key: string, c: unknown) => { keys.push(key); cells.push(c as FakeCanvas); };
  for (const r of RELICS) add(`relic:${r.id}`, itemIcon('relic', r.id));
  for (const b of BOONS) add(`boon:${b.id}`, itemIcon('boon', b.id));
  for (const p of PARTITURE) add(`partitura:${p.id}`, itemIcon('partitura', p.id));
  for (const cat of Object.keys(CATEGORY_MOTIF)) add(`cat:${cat}:`, categoryIcon(cat as never));
  for (const t of Object.keys(TIMBRO_COLOR)) add(`cat:dono:${t}`, categoryIcon('dono' as never, t as never));
  atlas('items', cells, ICON_SIZE, ICON_SIZE, 32);
  index.items = { size: ICON_SIZE, cols: 32, keys: Object.fromEntries(keys.map((k, i) => [k, i])) };
}

// Font pixel delle schermate: righe dei glifi come dati (Godot costruisce l'atlante).
index.glyphs = { height: GLYPH_HEIGHT, map: GLYPHS };

writeFileSync(`${outDir}/art.json`, JSON.stringify(index) + '\n');
console.log(`arte cotta in ${outDir}: ${Object.keys(index).join(', ')}`);
