/**
 * Regole di una run e Contrappunto (la difficoltà scelta dal giocatore).
 * Le regole sono un insieme di moltiplicatori e soglie che la simulazione legge in pochi punti
 * (creazione dei nemici, danno subito, prezzi, cure...). Contrappunto, mutatori settimanali e giri
 * dell'endless producono tutti un `RunRules`: un solo meccanismo, molti modi di stringere la vite.
 * Testi: `heat.<id>.name` e `heat.<id>.desc` (con `{n}` = effetto al grado corrente).
 */

export interface RunRules {
  /** Moltiplicatori (1 = invariato). */
  enemyHp: number;
  enemyDamage: number;
  enemySpeed: number;
  bossHp: number;
  bossIdle: number;
  budget: number;
  prices: number;
  notes: number;
  invuln: number;
  voiceDamage: number;
  heal: number;
  maxHp: number;
  projSpeed: number;
  windup: number;
  /** Probabilità aggiunta di un affisso élite nell'ultima ondata (anche nei primi strati). */
  eliteChance: number;
  /** Élite in più nelle stanze élite. */
  extraElites: number;
  /** Conto alla rovescia (secondi) in ogni stanza di combattimento; 0 = nessuno. */
  countdown: number;
  /** Zone di silenzio intermittenti in ogni stanza di combattimento. */
  silences: number;
  /** Voci in più all'inizio (mutatori). */
  extraVoices: number;
  /** Note iniziali in più (mutatori). */
  startNotes: number;
}

export type RuleKey = Exclude<keyof RunRules, 'countdown'>;

export function baseRules(): RunRules {
  return {
    enemyHp: 1, enemyDamage: 1, enemySpeed: 1, bossHp: 1, bossIdle: 1, budget: 1, prices: 1, notes: 1, invuln: 1,
    voiceDamage: 1, heal: 1, maxHp: 1, projSpeed: 1, windup: 1, eliteChance: 0, extraElites: 0, countdown: 0, silences: 0,
    extraVoices: 0, startNotes: 0,
  };
}

/** Un modificatore del Contrappunto: ogni grado somma `per` alle regole; `countdown` fissa il conto alla rovescia per grado. */
export interface HeatMod {
  id: string;
  ranks: number;
  per: Partial<Record<RuleKey, number>>;
  countdown?: number[];
  /** Colore della riga nella schermata. */
  color: string;
  /** Valore mostrato al grado `r` nella descrizione (`{n}`). */
  show: (r: number) => string;
}

const pct = (k: number) => (r: number) => `${Math.round(Math.abs(k) * r * 100)}%`;

export const HEAT_MODS: HeatMod[] = [
  { id: 'corazza', ranks: 5, per: { enemyHp: 0.15 }, color: '#d98c5f', show: pct(0.15) },
  { id: 'ferocia', ranks: 5, per: { enemyDamage: 0.2 }, color: '#ff5c5c', show: pct(0.2) },
  { id: 'fretta', ranks: 4, per: { enemySpeed: 0.08 }, color: '#ffcf5c', show: pct(0.08) },
  { id: 'elite', ranks: 4, per: { eliteChance: 0.1, extraElites: 0.25 }, color: '#c77dff', show: pct(0.1) },
  { id: 'folla', ranks: 5, per: { budget: 0.12 }, color: '#e8a0a0', show: pct(0.12) },
  { id: 'boss', ranks: 3, per: { bossHp: 0.2, bossIdle: -0.1 }, color: '#ff8a3d', show: pct(0.2) },
  { id: 'usura', ranks: 4, per: { prices: 0.25 }, color: '#ffd84a', show: pct(0.25) },
  { id: 'avarizia', ranks: 3, per: { notes: -0.2 }, color: '#bfa36b', show: pct(0.2) },
  { id: 'pelle', ranks: 3, per: { invuln: -0.25 }, color: '#ffb0c8', show: pct(0.25) },
  { id: 'voci', ranks: 4, per: { voiceDamage: -0.15 }, color: '#7fd8ff', show: pct(0.15) },
  { id: 'digiuno', ranks: 5, per: { heal: -0.15 }, color: '#9dff9a', show: pct(0.15) },
  { id: 'cronometro', ranks: 4, per: {}, countdown: [120, 90, 60, 45], color: '#f1e6c0', show: (r) => `${[0, 120, 90, 60, 45][r]}` },
  { id: 'silenzio', ranks: 2, per: { silences: 1 }, color: '#a7a9c9', show: (r) => `${r}` },
  { id: 'fragilita', ranks: 5, per: { maxHp: -0.08 }, color: '#ff7a7a', show: pct(0.08) },
  { id: 'proiettili', ranks: 4, per: { projSpeed: 0.12 }, color: '#ff9ef0', show: pct(0.12) },
  { id: 'telegrafi', ranks: 4, per: { windup: -0.08 }, color: '#8affd6', show: pct(0.08) },
];

export const HEAT_BY_ID: Record<string, HeatMod> = Object.fromEntries(HEAT_MODS.map((m) => [m.id, m]));

/** Gradi totali: 64. */
export const HEAT_MAX = HEAT_MODS.reduce((s, m) => s + m.ranks, 0);

/** Gradi scelti, uno per modificatore (gli id sconosciuti e i gradi fuori scala si ignorano). */
export type Heat = Record<string, number>;

export function clampHeat(h: Heat): Heat {
  const out: Heat = {};
  for (const m of HEAT_MODS) {
    const r = Math.max(0, Math.min(m.ranks, Math.floor(h[m.id] ?? 0)));
    if (r > 0) out[m.id] = r;
  }
  return out;
}

/** Livello del Contrappunto: somma dei gradi. */
export function heatLevel(h: Heat): number {
  let s = 0;
  for (const m of HEAT_MODS) s += Math.max(0, Math.min(m.ranks, Math.floor(h[m.id] ?? 0)));
  return s;
}

/** Gradi di Contrappunto sparsi a caso sopra quelli dati (sfide, giri dell'endless). */
export function randomHeat(rng: { pick<T>(arr: readonly T[]): T }, grades: number, base: Heat = {}): Heat {
  const h: Heat = { ...base };
  for (let g = 0; g < grades; g++) {
    const open = HEAT_MODS.filter((m) => (h[m.id] ?? 0) < m.ranks);
    if (open.length === 0) break;
    const m = rng.pick(open);
    h[m.id] = (h[m.id] ?? 0) + 1;
  }
  return h;
}

/** Endless: ogni giro aggiunge profondità (vita e numero dei nemici, rarità) e gradi di Contrappunto casuali. */
export const LOOP_DEPTH = 20;
export const LOOP_HEAT = 4;
export const LOOP_BOSS_HP = 0.6;
export const LOOP_ECHI = 40;

/** Somma i gradi a regole esistenti. */
export function applyHeat(rules: RunRules, h: Heat): RunRules {
  const r = { ...rules };
  for (const m of HEAT_MODS) {
    const rank = Math.max(0, Math.min(m.ranks, Math.floor(h[m.id] ?? 0)));
    if (rank === 0) continue;
    for (const [k, v] of Object.entries(m.per) as [RuleKey, number][]) r[k] += v * rank;
    if (m.countdown) {
      const s = m.countdown[rank - 1];
      r.countdown = r.countdown > 0 ? Math.min(r.countdown, s) : s;
    }
  }
  return r;
}

/** Le regole non devono mai azzerare il gioco: tetti minimi ai moltiplicatori che scendono. */
export function sanitizeRules(r: RunRules): RunRules {
  return {
    ...r,
    bossIdle: Math.max(0.5, r.bossIdle),
    notes: Math.max(0.2, r.notes),
    invuln: Math.max(0.25, r.invuln),
    voiceDamage: Math.max(0.2, r.voiceDamage),
    heal: Math.max(0, r.heal),
    maxHp: Math.max(0.3, r.maxHp),
    windup: Math.max(0.6, r.windup),
    eliteChance: Math.min(1, r.eliteChance),
    silences: Math.min(3, r.silences),
  };
}

/** Durata minima di un caricamento nemico (350 ms, dalla checklist del feel). */
export const MIN_WINDUP_TICKS = 21;

/** Echi: +3% per grado; premio per ogni nuova soglia battuta con uno Strumento. */
export const HEAT_ECHI_PER_LEVEL = 0.03;
export const HEAT_RECORD_ECHI = 8;
