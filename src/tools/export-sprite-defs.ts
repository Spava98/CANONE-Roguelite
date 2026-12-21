/**
 * Esporta le definizioni a caratteri degli sprite dei nemici (righe già specchiate, palette, IA) in
 * art/aseprite/enemy_defs.json: le legge art/aseprite/enemies.lua dentro Aseprite per animarle.
 * Avvio: `npm run export-sprite-defs` dopo aver cambiato sprites.ts o enemies.ts.
 */
declare function require(id: 'node:fs'): { mkdirSync(p: string, o: { recursive: boolean }): void; writeFileSync(p: string, d: string): void };
const { mkdirSync, writeFileSync } = require('node:fs');
export {};

const { SPRITES } = await import('../data/sprites');
const { ENEMIES } = await import('../data/enemies');

const out: Record<string, unknown> = {};
for (const def of Object.values(ENEMIES)) {
  const sp = SPRITES[def.sprite];
  if (!sp || out[def.sprite]) continue;
  const rows = sp.mirror ? sp.rows.map((r) => r + r.split('').reverse().join('')) : sp.rows;
  out[def.sprite] = { ai: def.ai, rows, palette: sp.palette, outline: sp.outline ?? '#080a14' };
}
mkdirSync('art/aseprite', { recursive: true });
writeFileSync('art/aseprite/enemy_defs.json', JSON.stringify(out, null, 1));
console.log(`${Object.keys(out).length} nemici esportati in art/aseprite/enemy_defs.json`);
