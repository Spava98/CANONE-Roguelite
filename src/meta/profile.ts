import { hashString } from '../engine/rng';
import { HEAT_ECHI_PER_LEVEL, HEAT_RECORD_ECHI, LOOP_ECHI, clampHeat } from '../data/contrappunto';
import { challengeScore } from './challenges';
import { DEFAULT_KEYS, cloneKeys, sanitizeKeys, type KeyMap } from '../engine/keymap';

/**
 * Profilo del giocatore: tutto ciò che sopravvive tra una run e l'altra.
 * Schema versionato: ogni salvataggio passa dalle migrazioni fino alla versione corrente,
 * quindi un profilo vecchio si carica sempre. Puro (niente DOM) salvo `loadProfile`/`saveProfile`.
 */

export const PROFILE_VERSION = 3;
/** Contrappunto minimo per l'epilogo "alto". */
export const TRUE_HIGH_HEAT = 32;
const STORAGE_KEY = 'canone.profile';
const LEGACY_WEAPON_KEY = 'canone.arma';
const EXPORT_PREFIX = 'CANONE';

export interface RunRecord {
  seed: string;
  weapon: string;
  character: string;
  outcome: 'victory' | 'dead' | 'abandon';
  biome: number;
  rooms: number;
  ticks: number;
  echi: number;
  killedBy: string | null;
  /** Livello del Contrappunto (assente nelle run prima di M5). */
  heat?: number;
  /** Giri dell'endless completati. */
  loops?: number;
}

export interface Seen {
  enemies: string[];
  bosses: string[];
  relics: string[];
  boons: string[];
  events: string[];
  biomes: string[];
  lore: string[];
}

/** Esito di una sfida: il primo tentativo è quello ufficiale (giornaliera), il migliore conta (settimanale). */
export interface ChallengeRecord {
  score: number;
  best: number;
  outcome: 'victory' | 'dead' | 'abandon';
  attempts: number;
}

export interface Settings {
  lang: 'it' | 'en';
  volume: number;
  /** Volume della musica e degli effetti (0–1), sotto il volume generale. */
  music: number;
  sfx: number;
  muted: boolean;
  /** Intensità dello scuotimento dello schermo (0–1). */
  shake: number;
  /** Intensità dei lampi a tutto schermo (0–1). */
  flash: number;
  /** Correzione dei colori per il daltonismo. */
  palette: 'normal' | 'protan' | 'deutan' | 'tritan';
  /** Velocità del gioco (1 = normale; più bassa = più tempo per reagire). */
  speed: number;
  /** Telegrafi marcati: aree d'attacco più visibili. */
  bold: boolean;
  /** Assistenza alla mira del gamepad (gradi del cono). */
  aim: number;
  /** Suggerimenti del tutorial durante le run. */
  hints: boolean;
  /** Tasti della tastiera assegnati alle azioni. */
  keys: KeyMap;
}

export interface Profile {
  version: number;
  created: number;
  /** Echi Perduti: la valuta del Sagrato. */
  echi: number;
  echiTotal: number;
  runs: number;
  wins: number;
  deaths: number;
  bestBiome: number;
  bestWinTicks: number | null;
  unlocks: string[];
  /** Gradino raggiunto nella scala dei debutti (uno sblocco garantito per run). */
  debut: number;
  seen: Seen;
  /** Chi ti ha ucciso, quante volte (id del nemico o del boss). */
  killedBy: Record<string, number>;
  bossKills: Record<string, number>;
  weaponRuns: Record<string, number>;
  characterRuns: Record<string, number>;
  dialogue: { seen: string[]; flags: string[] };
  settings: Settings;
  last: { character: string; weapon: string; arrangement: string };
  history: RunRecord[];
  /** Contrappunto scelto al Leggio (gradi per modificatore). */
  heat: Record<string, number>;
  /** Livello di Contrappunto più alto vinto con ogni Strumento. */
  heatBest: Record<string, number>;
  /** Giro più alto raggiunto nell'endless. */
  bestLoop: number;
  /** Finali visti: `primo` (prima vittoria), `vero` (la Prima Voce), `alto` (vittoria con Contrappunto ≥ 32). */
  endings: string[];
  /** Suggerimenti del tutorial già visti. */
  tutorial: string[];
  /** Sfide giocate, per id (`D20261117`, `W2026W47`). */
  challenges: { daily: Record<string, ChallengeRecord>; weekly: Record<string, ChallengeRecord> };
}

const emptySeen = (): Seen => ({ enemies: [], bosses: [], relics: [], boons: [], events: [], biomes: [], lore: [] });

export function newProfile(now = 0): Profile {
  return {
    version: PROFILE_VERSION, created: now, echi: 0, echiTotal: 0, runs: 0, wins: 0, deaths: 0, bestBiome: 0, bestWinTicks: null,
    unlocks: [], debut: 0, seen: emptySeen(), killedBy: {}, bossKills: {}, weaponRuns: {}, characterRuns: {},
    dialogue: { seen: [], flags: [] }, settings: { lang: 'it', volume: 0.7, music: 1, sfx: 1, muted: false, shake: 1, flash: 1, palette: 'normal', speed: 1, bold: false, aim: 28, hints: true, keys: cloneKeys(DEFAULT_KEYS) },
    last: { character: 'corifea', weapon: 'diapason', arrangement: '' }, history: [], heat: {}, heatBest: {},
    challenges: { daily: {}, weekly: {} }, bestLoop: 0, endings: [], tutorial: [],
  };
}

type Raw = Record<string, unknown>;

/**
 * Migrazioni: la i-esima porta un profilo dalla versione i alla i+1.
 * v0 → v1: il "profilo" era solo lo Strumento salvato a parte (M3).
 * v1 → v2: aggiunti storia delle run, uccisori e boss sconfitti.
 * v2 → v3: Contrappunto (gradi scelti e record per Strumento); le vittorie già fatte valgono come grado 0.
 */
const MIGRATIONS: ((p: Raw) => Raw)[] = [
  (p) => {
    const base = newProfile() as unknown as Raw;
    const weapon = typeof p.weapon === 'string' ? p.weapon : 'diapason';
    const v1: Raw = { ...base, version: 1, last: { character: 'corifea', weapon, arrangement: '' } };
    delete v1.history;
    delete v1.killedBy;
    delete v1.bossKills;
    return v1;
  },
  (p) => ({ ...p, version: 2, history: Array.isArray(p.history) ? p.history : [], killedBy: p.killedBy ?? {}, bossKills: p.bossKills ?? {} }),
  (p) => {
    const heatBest: Record<string, number> = {};
    for (const h of Array.isArray(p.history) ? (p.history as RunRecord[]) : []) if (h?.outcome === 'victory' && typeof h.weapon === 'string') heatBest[h.weapon] = 0;
    return { ...p, version: 3, heat: {}, heatBest };
  },
];

/** Porta un oggetto qualsiasi alla versione corrente e completa i campi mancanti. */
export function migrate(raw: unknown): Profile {
  let p: Raw = raw && typeof raw === 'object' ? { ...(raw as Raw) } : {};
  let v = typeof p.version === 'number' ? p.version : 0;
  if (v > PROFILE_VERSION) throw new Error(`profilo di una versione futura (${v})`);
  while (v < PROFILE_VERSION) {
    p = MIGRATIONS[v](p);
    v++;
  }
  const d = newProfile();
  const out = { ...d, ...p } as Profile;
  out.seen = { ...emptySeen(), ...(p.seen as Partial<Seen> | undefined) };
  out.settings = { ...d.settings, ...(p.settings as Partial<Settings> | undefined) };
  out.settings.keys = sanitizeKeys(out.settings.keys);
  out.last = { ...d.last, ...(p.last as Partial<Profile['last']> | undefined) };
  out.dialogue = { ...d.dialogue, ...(p.dialogue as Partial<Profile['dialogue']> | undefined) };
  for (const k of ['echi', 'echiTotal', 'runs', 'wins', 'deaths', 'bestBiome', 'debut', 'bestLoop'] as const) {
    if (typeof out[k] !== 'number' || !Number.isFinite(out[k]) || out[k] < 0) out[k] = 0;
  }
  if (!Array.isArray(out.unlocks)) out.unlocks = [];
  if (!Array.isArray(p.endings)) out.endings = out.wins > 0 ? ['primo'] : [];
  // Chi ha già giocato prima del tutorial non lo riceve da capo: solo i profili nuovi lo vedono.
  if (!Array.isArray(p.tutorial)) out.tutorial = out.runs > 0 ? ['move', 'attack', 'voice', 'dash', 'chord', 'pickup', 'doors', 'fiato', 'shop', 'event', 'boss'] : [];
  out.heat = clampHeat(out.heat && typeof out.heat === 'object' ? out.heat : {});
  if (!out.heatBest || typeof out.heatBest !== 'object') out.heatBest = {};
  const ch = (p.challenges ?? {}) as Partial<Profile['challenges']>;
  out.challenges = { daily: { ...(ch.daily ?? {}) }, weekly: { ...(ch.weekly ?? {}) } };
  out.version = PROFILE_VERSION;
  return out;
}

/** Esito di una run, raccolto dal mondo alla fine. */
export interface RunResult {
  seed: string;
  weapon: string;
  character: string;
  outcome: 'victory' | 'dead' | 'abandon';
  biomeIndex: number;
  biomeIds: string[];
  roomsCleared: number;
  ticks: number;
  kills: number;
  bosses: string[];
  minibosses: string[];
  killedBy: string | null;
  enemies: string[];
  relics: string[];
  boons: string[];
  events: string[];
  /** Livello del Contrappunto della run. */
  heat?: number;
  /** Giri dell'endless completati (Da capo). */
  loops?: number;
  /** La Prima Voce è stata battuta (finale vero). */
  trueEnding?: boolean;
  /** false: run da un codice con contenuti non tuoi; conta per il codex ma non dà Echi né record. */
  ranked?: boolean;
  /** Sfida giocata (giornaliera o settimanale). */
  challenge?: { kind: 'daily' | 'weekly'; id: string };
}

/** Echi Perduti guadagnati: stanze, mini-boss, boss, biomi raggiunti e vittoria. Abbandonare dimezza. */
export function echiFor(r: RunResult): number {
  let e = r.roomsCleared * 2 + r.minibosses.length * 6 + r.bosses.length * 15 + r.biomeIndex * 5;
  if (r.outcome === 'victory') e += 50;
  if (r.outcome === 'abandon') e = Math.floor(e / 2);
  e += (r.loops ?? 0) * LOOP_ECHI;
  e = Math.round(e * (1 + HEAT_ECHI_PER_LEVEL * (r.heat ?? 0)));
  return Math.max(1, e);
}

const addAll = (list: string[], items: Iterable<string>): string[] => {
  const s = new Set(list);
  for (const i of items) s.add(i);
  return [...s];
};

/** Applica l'esito di una run al profilo (nuovo oggetto; il vecchio resta intatto). */
export interface ApplyResult {
  profile: Profile;
  echi: number;
  heatRecord: number;
  /** Finali visti per la prima volta in questa run (epiloghi da mostrare). */
  endings: string[];
  /** Sfida: punteggio della run, se è il tentativo ufficiale (giornaliera) o un nuovo record (settimanale). */
  score?: number;
  official?: boolean;
  best?: boolean;
}

export function applyRun(p: Profile, r: RunResult): ApplyResult {
  const ranked = r.ranked !== false;
  let echi = ranked ? echiFor(r) : 0;
  const q: Profile = structuredClone(p);
  q.runs++;
  // Nuova soglia di Contrappunto battuta con questo Strumento: premio per ogni grado in più.
  let heatRecord = 0;
  if (r.outcome === 'victory' && ranked && !r.challenge) {
    const heat = r.heat ?? 0;
    const prev = q.heatBest[r.weapon];
    if (prev === undefined || heat > prev) {
      heatRecord = heat;
      echi += HEAT_RECORD_ECHI * (heat - (prev ?? 0));
      q.heatBest[r.weapon] = heat;
    }
  }
  if (r.outcome === 'victory') {
    q.wins++;
    q.bestWinTicks = q.bestWinTicks === null ? r.ticks : Math.min(q.bestWinTicks, r.ticks);
  } else if (r.outcome === 'dead') {
    q.deaths++;
  }
  q.echi += echi;
  q.echiTotal += echi;
  q.bestBiome = Math.max(q.bestBiome, r.biomeIndex);
  q.bestLoop = Math.max(q.bestLoop, r.loops ?? 0);
  if (r.killedBy) q.killedBy[r.killedBy] = (q.killedBy[r.killedBy] ?? 0) + 1;
  for (const b of r.bosses) q.bossKills[b] = (q.bossKills[b] ?? 0) + 1;
  q.weaponRuns[r.weapon] = (q.weaponRuns[r.weapon] ?? 0) + 1;
  q.characterRuns[r.character] = (q.characterRuns[r.character] ?? 0) + 1;
  q.seen.enemies = addAll(q.seen.enemies, r.enemies);
  q.seen.bosses = addAll(q.seen.bosses, [...r.bosses, ...r.minibosses]);
  q.seen.relics = addAll(q.seen.relics, r.relics);
  q.seen.boons = addAll(q.seen.boons, r.boons);
  q.seen.events = addAll(q.seen.events, r.events);
  q.seen.biomes = addAll(q.seen.biomes, r.biomeIds);
  q.last.weapon = r.weapon;
  q.last.character = r.character;
  q.history = [
    { seed: r.seed, weapon: r.weapon, character: r.character, outcome: r.outcome, biome: r.biomeIndex, rooms: r.roomsCleared, ticks: r.ticks, echi, killedBy: r.killedBy, heat: r.heat ?? 0, loops: r.loops ?? 0 },
    ...q.history,
  ].slice(0, 20);
  const endings: string[] = [];
  if (r.outcome === 'victory') endings.push('primo');
  if (r.trueEnding) endings.push('vero');
  if (r.outcome === 'victory' && ranked && !r.challenge && (r.heat ?? 0) >= TRUE_HIGH_HEAT) endings.push('alto');
  const fresh = endings.filter((e) => !q.endings.includes(e));
  q.endings = [...q.endings, ...fresh];
  const res: ApplyResult = { profile: q, echi, heatRecord, endings: fresh };
  if (r.challenge) {
    const score = challengeScore(r);
    const book = q.challenges[r.challenge.kind];
    const prev = book[r.challenge.id];
    res.score = score;
    res.official = !prev;
    res.best = !prev || score > prev.best;
    book[r.challenge.id] = prev
      ? { ...prev, attempts: prev.attempts + 1, best: Math.max(prev.best, score), ...(r.challenge.kind === 'weekly' && score > prev.best ? { score, outcome: r.outcome } : {}) }
      : { score, best: score, outcome: r.outcome, attempts: 1 };
  }
  return res;
}

// ---------------- Esportazione ----------------

function toBase64(s: string): string {
  const bytes = new TextEncoder().encode(s);
  let bin = '';
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin);
}

function fromBase64(s: string): string {
  const bin = atob(s);
  const bytes = Uint8Array.from(bin, (c) => c.charCodeAt(0));
  return new TextDecoder().decode(bytes);
}

/** Stringa portabile: prefisso, versione, dati in base64 e impronta per accorgersi di copie rovinate. */
export function exportProfile(p: Profile): string {
  const body = toBase64(JSON.stringify(p));
  const check = (hashString(body) >>> 0).toString(36).toUpperCase();
  return `${EXPORT_PREFIX}${p.version}.${body}.${check}`;
}

export function importProfile(text: string): Profile {
  const s = text.trim().replace(/\s+/g, '');
  const m = /^CANONE(\d+)\.([A-Za-z0-9+/=]+)\.([0-9A-Z]+)$/.exec(s);
  if (!m) throw new Error('formato non riconosciuto');
  const check = (hashString(m[2]) >>> 0).toString(36).toUpperCase();
  if (check !== m[3]) throw new Error('stringa rovinata (impronta diversa)');
  return migrate(JSON.parse(fromBase64(m[2])));
}

// ---------------- Archiviazione nel browser ----------------

export interface StorageLike {
  getItem(k: string): string | null;
  setItem(k: string, v: string): void;
}

function storage(): StorageLike | null {
  try {
    return typeof localStorage !== 'undefined' ? localStorage : null;
  } catch {
    return null;
  }
}

/** Carica il profilo; senza salvataggio ne crea uno nuovo, ereditando lo Strumento salvato da M3. */
export function loadProfile(st: StorageLike | null = storage(), now = Date.now()): Profile {
  try {
    const raw = st?.getItem(STORAGE_KEY);
    if (raw) return migrate(JSON.parse(raw));
    const weapon = st?.getItem(LEGACY_WEAPON_KEY);
    const p = migrate(weapon ? { weapon } : {});
    p.created = now;
    return p;
  } catch {
    return newProfile(now);
  }
}

export function saveProfile(p: Profile, st: StorageLike | null = storage()): boolean {
  try {
    if (!st) return false;
    st.setItem(STORAGE_KEY, JSON.stringify(p));
    return true;
  } catch {
    return false;
  }
}
