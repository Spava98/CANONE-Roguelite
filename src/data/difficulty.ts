/** Curva di difficoltà del bioma: quanti nemici, quanto resistenti, quanto si sovrappongono le ondate. */
export const DIFFICULTY = {
  /** Budget di nemici della stanza = base + perLayer × profondità (il costo di un nemico va da 1 a 3). */
  budgetBase: 13,
  budgetPerLayer: 4.4,
  /** Numero di ondate per profondità (indice = strato, l'ultimo valore vale oltre). */
  wavesByLayer: [2, 2, 2, 3, 3, 3, 3, 4, 4],
  /** La vita dei nemici cresce di questa frazione per strato. */
  hpPerLayer: 0.12,
  /** L'ondata successiva arriva quando restano al massimo questi nemici principali vivi... */
  nextWaveAlive: 2,
  /** ...o dopo questi tick, se il giocatore tira per le lunghe. */
  nextWaveTicks: 480,
  /** Danno dei proiettili riflessi dal giocatore. */
  reflectDamage: 12,
};
