import type { RelicRarity } from './relics';

/** Prezzi e quantità della valuta di run (Note). */
export const ECONOMY = {
  relicPrice: { common: 55, rare: 95, legendary: 150 } as Record<RelicRarity, number>,
  boonPrice: 80,
  healPrice: 35,
  healAmount: 30,
  rerollBase: 20,
  rerollStep: 10,
  rewardHeal: 25,
  rewardNotesBase: 30,
  rewardNotesPerLayer: 4,
  fountainHealFraction: 0.4,
  /** Pesi di rarità delle reliquie; le leggendarie diventano più probabili in profondità. */
  relicWeights: { common: 66, rare: 28, legendary: 6, legendaryPerLayer: 0.6 },
  /** Probabilità di rarità dei doni, in crescita con la profondità. */
  boonRarity: { epic: 0.07, epicPerLayer: 0.01, rare: 0.3, rarePerLayer: 0.02 },
};
