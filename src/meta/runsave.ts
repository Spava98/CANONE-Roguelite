import type { RunCheckpoint } from '../game/sim/world';
import type { RunConfig } from './runcode';
import type { Challenge } from './challenges';
import { VERSION } from '../version';

/**
 * Run salvata a metà: configurazione e stato all'ingresso dell'ultima stanza. Si riscrive a ogni stanza,
 * si cancella quando la run finisce. Riprendendo, la stanza in corso ricomincia dall'ingresso.
 */
export interface RunSave {
  v: 1;
  /** Versione del gioco che l'ha scritta. */
  version: string;
  savedAt: number;
  cfg: RunConfig;
  ranked: boolean;
  challenge: Challenge | null;
  trueFinal: boolean;
  cp: RunCheckpoint;
  /** Dove si era, per la voce Continua del menu. */
  info: { biome: string; layer: number; rooms: number; loop: number };
}

const STORAGE_KEY = 'canone.run';

function storage(): Storage | null {
  try {
    return typeof localStorage !== 'undefined' ? localStorage : null;
  } catch {
    return null;
  }
}

export function writeRunSave(s: Omit<RunSave, 'v' | 'version' | 'savedAt'>, now = Date.now()): void {
  try {
    storage()?.setItem(STORAGE_KEY, JSON.stringify({ v: 1, version: VERSION, savedAt: now, ...s }));
  } catch {
    // Storage pieno o bloccato: la run continua, semplicemente non si potrà riprendere.
  }
}

/** La run salvata, o null se non c'è o non si legge. */
export function readRunSave(): RunSave | null {
  try {
    const raw = storage()?.getItem(STORAGE_KEY);
    if (!raw) return null;
    const s = JSON.parse(raw) as Partial<RunSave>;
    if (s.v !== 1 || !s.cfg || !s.cp || !s.info) return null;
    return s as RunSave;
  } catch {
    return null;
  }
}

export function clearRunSave(): void {
  try {
    storage()?.removeItem(STORAGE_KEY);
  } catch {
    // niente da fare
  }
}
