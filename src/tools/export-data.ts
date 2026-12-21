/**
 * Esporta i dati di gioco (src/data) in JSON per la versione Godot: godot/data/json/<modulo>.json.
 * I valori non serializzabili (funzioni) si saltano e sono portati a mano in GDScript.
 * L'arte procedurale (sprites, itemArt) non si esporta qui: si cuoce in PNG con `npm run bake-art`. Gli effetti (sfx) e i temi musicali (music) sono dati: Godot li sintetizza (godot/core/audio.gd).
 * Avvio: `npm run export-data`. Da rilanciare ogni volta che cambia un file di src/data.
 */
declare function require(id: 'node:fs'): {
  mkdirSync(path: string, opts: { recursive: boolean }): void;
  writeFileSync(path: string, data: string): void;
};
const { mkdirSync, writeFileSync } = require('node:fs');

const SKIP = new Set(['sprites', 'itemArt']);
const outDir = 'godot/data/json';

const mods = import.meta.glob('../data/*.ts', { eager: true }) as Record<string, Record<string, unknown>>;
const i18n = import.meta.glob('../data/i18n/{it,en}.ts', { eager: true }) as Record<string, Record<string, unknown>>;

/** Converte in valori JSON: Set → array, funzioni → omesse. */
function plain(v: unknown): unknown {
  if (typeof v === 'function') return undefined;
  if (v instanceof Set) return [...v].map(plain);
  if (Array.isArray(v)) return v.map((x) => (typeof x === 'function' ? null : plain(x)));
  if (v && typeof v === 'object') {
    const out: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(v)) {
      const p = plain(x);
      if (p !== undefined) out[k] = p;
    }
    return out;
  }
  return v;
}

mkdirSync(outDir, { recursive: true });
const written: string[] = [];
for (const [file, m] of Object.entries(mods)) {
  const name = file.replace(/^.*\/(\w+)\.ts$/, '$1');
  if (SKIP.has(name)) continue;
  const data = plain(m) as Record<string, unknown>;
  // Le tabelle *_BY_ID sono doppioni degli elenchi: Godot le ricostruisce all'avvio.
  for (const k of Object.keys(data)) if (k.endsWith('_BY_ID')) delete data[k];
  writeFileSync(`${outDir}/${name}.json`, JSON.stringify(data) + '\n');
  written.push(name);
}
for (const [file, m] of Object.entries(i18n)) {
  const lang = file.replace(/^.*\/(\w+)\.ts$/, '$1');
  const table = (m as Record<string, unknown>)[lang] ?? m;
  writeFileSync(`${outDir}/i18n_${lang}.json`, JSON.stringify(plain(table)) + '\n');
  written.push(`i18n_${lang}`);
}
console.log(`esportati in ${outDir}: ${written.join(', ')}`);
