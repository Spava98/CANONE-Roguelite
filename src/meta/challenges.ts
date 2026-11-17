import { Rng, hashString } from '../engine/rng';
import { CHARACTERS } from '../data/characters';
import { ARRANGEMENTS } from '../data/arrangements';
import { WEAPON_IDS } from '../data/weapons';
import { UNLOCKS } from '../data/unlocks';
import { HEAT_MODS, type Heat } from '../data/contrappunto';
import { MUTATORS } from '../data/mutators';
import type { RunConfig } from './runcode';
import type { RunResult } from './profile';

/**
 * Sfide uguali per tutti: la giornaliera (seed dalla data UTC) e la settimanale (seed dalla settimana ISO,
 * con un mutatore). Tutto dipende solo dal calendario: niente sblocchi, niente potere permanente,
 * quindi due browser diversi giocano esattamente la stessa run.
 */
export type ChallengeKind = 'daily' | 'weekly';

export interface Challenge {
  kind: ChallengeKind;
  /** `D20261117` o `W2026W47`: anche il seed della run. */
  id: string;
  cfg: RunConfig;
}

/** Pool delle sfide: tutto il contenuto, nessun potere permanente né Note iniziali. */
export const CHALLENGE_POOL: string[] = UNLOCKS.filter((u) => u.kind === 'relics' || u.kind === 'boons' || u.kind === 'partiture').map((u) => u.id);

const pad = (n: number, w = 2) => String(n).padStart(w, '0');

export function dailyId(d: Date): string {
  return `D${d.getUTCFullYear()}${pad(d.getUTCMonth() + 1)}${pad(d.getUTCDate())}`;
}

/** Settimana ISO 8601 (lunedì primo giorno; la settimana 1 contiene il primo giovedì dell'anno). */
export function weekId(d: Date): string {
  const t = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()));
  const day = t.getUTCDay() || 7;
  t.setUTCDate(t.getUTCDate() + 4 - day);
  const year = t.getUTCFullYear();
  const week = Math.ceil(((t.getTime() - Date.UTC(year, 0, 1)) / 86400000 + 1) / 7);
  return `W${year}W${pad(week)}`;
}

/** Gradi di Contrappunto sparsi a caso (per sfide ed endless). */
export function randomHeat(rng: Rng, grades: number, base: Heat = {}): Heat {
  const h: Heat = { ...base };
  for (let g = 0; g < grades; g++) {
    const open = HEAT_MODS.filter((m) => (h[m.id] ?? 0) < m.ranks);
    if (open.length === 0) break;
    const m = rng.pick(open);
    h[m.id] = (h[m.id] ?? 0) + 1;
  }
  return h;
}

function makeConfig(id: string, kind: ChallengeKind): RunConfig {
  const rng = new Rng(hashString(`canone:${kind}:${id}`));
  const character = rng.pick(CHARACTERS).id;
  const weapon = rng.pick(WEAPON_IDS);
  const arrangement = rng.pick(ARRANGEMENTS.filter((a) => a.weapon === weapon)).id;
  const heat = randomHeat(rng, kind === 'daily' ? 4 : 2);
  const cfg: RunConfig = { seed: id, character, weapon, arrangement, heat, pool: [...CHALLENGE_POOL] };
  if (kind === 'weekly') cfg.mutator = rng.pick(MUTATORS).id;
  return cfg;
}

export function dailyChallenge(d: Date): Challenge {
  const id = dailyId(d);
  return { kind: 'daily', id, cfg: makeConfig(id, 'daily') };
}

export function weeklyChallenge(d: Date): Challenge {
  const id = weekId(d);
  return { kind: 'weekly', id, cfg: makeConfig(id, 'weekly') };
}

/** Punteggio di una sfida: quanto lontano, quanti boss, e quanto in fretta se vinta. */
export function challengeScore(r: RunResult): number {
  let s = r.roomsCleared * 25 + r.minibosses.length * 150 + r.bosses.length * 400 + r.biomeIndex * 100;
  if (r.outcome === 'victory') s += 2000 + Math.max(0, 3000 - Math.floor(r.ticks / 60));
  return s;
}

/** Codice-risultato da condividere: sfida, punteggio, esito e impronta. */
export function resultCode(id: string, score: number, outcome: RunResult['outcome']): string {
  const body = `${id}-${score}-${outcome === 'victory' ? 'V' : 'X'}`;
  return `${body}-${(hashString(`canone:risultato:${body}`) % 1296).toString(36).toUpperCase().padStart(2, '0')}`;
}

export function checkResultCode(code: string): boolean {
  const m = /^((?:D\d{8}|W\d{4}W\d{2})-\d+-[VX])-([0-9A-Z]{2})$/.exec(code.trim().toUpperCase());
  return !!m && (hashString(`canone:risultato:${m[1]}`) % 1296).toString(36).toUpperCase().padStart(2, '0') === m[2];
}
