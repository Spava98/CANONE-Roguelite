import type { Rng } from '../../engine/rng';
import { ENEMY_LIST, type EnemyDef } from '../../data/enemies';
import { DIFFICULTY } from '../../data/difficulty';
import { ELITES } from '../../data/elites';
import type { RunRules } from '../../data/contrappunto';

/** Un nemico da far comparire, eventualmente con un affisso élite. */
export interface WaveEntry {
  def: EnemyDef;
  elite: string | null;
}

/**
 * Compone le ondate di una stanza da un budget che cresce con la profondità.
 * Al massimo un supporter per ondata e uno spawner per stanza, così le combinazioni restano leggibili.
 * Nelle stanze élite i primi nemici hanno un affisso; in profondità può capitarne uno anche altrove.
 */
export function planEnemyWaves(depth: number, rng: Rng, eliteRoom = false, ids?: readonly string[], rules?: RunRules): WaveEntry[][] {
  const pool = ENEMY_LIST.filter((d) => d.minDepth <= depth && d.cost > 0 && (!ids || ids.includes(d.id)));
  const early = Math.min(depth, DIFFICULTY.budgetSoftCap);
  const late = Math.max(0, depth - DIFFICULTY.budgetSoftCap);
  const total = Math.round((DIFFICULTY.budgetBase + early * DIFFICULTY.budgetPerLayer + late * DIFFICULTY.budgetPerLayerLate) * (rules?.budget ?? 1));
  const table = DIFFICULTY.wavesByLayer;
  const nWaves = table[Math.min(depth, table.length - 1)];
  const minCost = Math.min(...pool.map((d) => d.cost));
  const waves: WaveEntry[][] = [];
  let spawners = 0;
  for (let i = 0; i < nWaves; i++) {
    let budget = Math.round(total / nWaves) + (i === nWaves - 1 ? 1 : 0);
    const wave: WaveEntry[] = [];
    let supports = 0;
    for (let guard = 0; budget >= minCost && guard < 200; guard++) {
      const d = rng.pick(pool);
      if (d.cost > budget) continue;
      if (d.ai === 'support' && supports >= 1) continue;
      if (d.ai === 'spawner' && spawners >= 1) continue;
      if (d.ai === 'support') supports++;
      if (d.ai === 'spawner') spawners++;
      wave.push({ def: d, elite: null });
      budget -= d.cost;
    }
    waves.push(wave);
  }
  const roll = rng.next();
  if (eliteRoom) {
    const n = (depth >= 6 ? 2 : 1) + Math.floor(rules?.extraElites ?? 0);
    for (let k = 0; k < n && k < waves[0].length; k++) waves[0][k].elite = rng.pick(ELITES).id;
  } else if ((depth >= 5 && roll < 0.15 + (rules?.eliteChance ?? 0)) || (depth < 5 && roll < (rules?.eliteChance ?? 0))) {
    const last = waves[waves.length - 1];
    if (last.length > 0) last[0].elite = rng.pick(ELITES).id;
  }
  return waves;
}

/** Ondata di sole élite (eventi che chiedono di combattere). */
export function planEliteWave(depth: number, rng: Rng): WaveEntry[] {
  const pool = ENEMY_LIST.filter((d) => d.minDepth <= Math.max(2, depth) && d.cost > 0 && d.ai !== 'spawner');
  const n = depth >= 6 ? 3 : 2;
  const wave: WaveEntry[] = [];
  for (let i = 0; i < n; i++) wave.push({ def: rng.pick(pool), elite: rng.pick(ELITES).id });
  return wave;
}
