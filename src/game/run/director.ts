import type { Rng } from '../../engine/rng';
import { ENEMY_LIST, type EnemyDef } from '../../data/enemies';
import { DIFFICULTY } from '../../data/difficulty';

/**
 * Compone le ondate di una stanza da un budget che cresce con la profondità.
 * Al massimo un supporter per ondata e uno spawner per stanza, così le combinazioni restano leggibili.
 */
export function planEnemyWaves(depth: number, rng: Rng): EnemyDef[][] {
  const pool = ENEMY_LIST.filter((d) => d.minDepth <= depth && d.cost > 0);
  const total = Math.round(DIFFICULTY.budgetBase + depth * DIFFICULTY.budgetPerLayer);
  const table = DIFFICULTY.wavesByLayer;
  const nWaves = table[Math.min(depth, table.length - 1)];
  const minCost = Math.min(...pool.map((d) => d.cost));
  const waves: EnemyDef[][] = [];
  let spawners = 0;
  for (let i = 0; i < nWaves; i++) {
    let budget = Math.round(total / nWaves) + (i === nWaves - 1 ? 1 : 0);
    const wave: EnemyDef[] = [];
    let supports = 0;
    for (let guard = 0; budget >= minCost && guard < 200; guard++) {
      const d = rng.pick(pool);
      if (d.cost > budget) continue;
      if (d.ai === 'support' && supports >= 1) continue;
      if (d.ai === 'spawner' && spawners >= 1) continue;
      if (d.ai === 'support') supports++;
      if (d.ai === 'spawner') spawners++;
      wave.push(d);
      budget -= d.cost;
    }
    waves.push(wave);
  }
  return waves;
}
