import type { DialogueCond } from './dialogue';

/**
 * Frammenti di lore del codex: pagine della storia della cattedrale, del Silenzio e delle Voci.
 * Si ottengono a fine run quando la condizione sul profilo è vera. Testi: `lore.<id>.title` e `lore.<id>.text`.
 */
export interface LoreDef {
  id: string;
  when: DialogueCond;
}

export const LORE: LoreDef[] = [
  { id: 'cattedrale', when: { minRuns: 1 } },
  { id: 'voci', when: { minRuns: 3 } },
  { id: 'organaro', when: { bossKilled: 'organaro' } },
  { id: 'canneto', when: { seenBiome: 'canneto' } },
  { id: 'fanfara', when: { bossKilled: 'fanfara' } },
  { id: 'biblioteca', when: { seenBiome: 'biblioteca' } },
  { id: 'bibliotecario', when: { bossKilled: 'bibliotecario' } },
  { id: 'campanile', when: { seenBiome: 'campanile' } },
  { id: 'campanone', when: { bossKilled: 'campanone' } },
  { id: 'soglia', when: { seenBiome: 'silenzio' } },
  { id: 'silenzio', when: { minWins: 1 } },
  { id: 'corifea', when: { minWins: 3 } },
  { id: 'quattro', when: { bossKilled: 'silenzio', minWins: 2 } },
  { id: 'prima_voce', when: { bossKilled: 'prima_voce' } },
];
