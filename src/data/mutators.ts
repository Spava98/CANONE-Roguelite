import { baseRules, type RunRules } from './contrappunto';

/**
 * Mutatori della sfida settimanale: una regola speciale che cambia il modo di giocare per tutta la settimana.
 * Sostituiscono i valori di base delle regole; il Contrappunto della sfida si somma sopra.
 * Testi: `mutator.<id>.name` e `mutator.<id>.desc`.
 */
export interface MutatorDef {
  id: string;
  color: string;
  rules: Partial<RunRules>;
}

export const MUTATORS: MutatorDef[] = [
  { id: 'coro_doppio', color: '#7fd8ff', rules: { extraVoices: 2, maxHp: 0.5 } },
  { id: 'cristallo', color: '#e8e8ff', rules: { enemyHp: 0.5, enemyDamage: 2 } },
  { id: 'borsa_piena', color: '#ffd84a', rules: { startNotes: 150, prices: 1.5 } },
  { id: 'marcia', color: '#ff8a3d', rules: { enemySpeed: 1.25, projSpeed: 1.25, windup: 0.85 } },
  { id: 'biblioteca', color: '#a7a9c9', rules: { silences: 2, voiceDamage: 1.3 } },
  { id: 'quaresima', color: '#9dff9a', rules: { heal: 0, maxHp: 1.5 } },
  { id: 'clessidra', color: '#f1e6c0', rules: { countdown: 60, notes: 1.5 } },
  { id: 'sciame', color: '#e8a0a0', rules: { budget: 1.6, enemyHp: 0.7 } },
];

export const MUTATOR_BY_ID: Record<string, MutatorDef> = Object.fromEntries(MUTATORS.map((m) => [m.id, m]));

/** Regole di partenza di una run con mutatore (senza mutatore: regole di base). */
export function mutatorRules(id: string | undefined): RunRules {
  const m = id ? MUTATOR_BY_ID[id] : undefined;
  return { ...baseRules(), ...(m?.rules ?? {}) };
}
