import { it } from './it';
import { en } from './en';

export type Lang = 'it' | 'en';
export const TABLES: Record<Lang, Record<string, string>> = { it, en };

let current: Lang = 'it';

export function setLang(lang: Lang): void {
  current = lang;
}

export function getLang(): Lang {
  return current;
}

/** La chiave esiste (nella lingua corrente o in italiano). */
export function hasKey(key: string): boolean {
  return key in TABLES[current] || key in TABLES.it;
}

/** Traduce una chiave; i segnaposto `{nome}` vengono sostituiti dai parametri. */
export function t(key: string, params?: Record<string, string | number>): string {
  let s = TABLES[current][key] ?? TABLES.it[key] ?? key;
  if (params) for (const k in params) s = s.replace(`{${k}}`, String(params[k]));
  return s;
}
