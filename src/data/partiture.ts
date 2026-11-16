import type { EffectDef } from '../game/effects/types';

/** Effetti a tempo di una Partitura, in battiti. */
export type BuffKind = 'damage' | 'unison' | 'tremolo' | 'voice';

/** Partitura: abilità attiva nell'unico slot, si paga con il Fiato (0–100). Testi: `partitura.<id>.name/.desc`. */
export interface PartituraDef {
  id: string;
  cost: number;
  color: string;
  effects?: EffectDef[];
  buff?: { kind: BuffKind; beats: number };
  /** Battiti di invulnerabilità all'attivazione. */
  invulnBeats?: number;
}

export const PARTITURE: PartituraDef[] = [
  // Crescendo: +50% danno per 4 battiti.
  { id: 'crescendo', cost: 60, color: '#ff8a3d', buff: { kind: 'damage', beats: 4 } },
  // Unisono: per 4 battiti le Voci ti seguono quasi senza ritardo, quindi quasi ogni colpo è un Accordo.
  { id: 'unisono', cost: 100, color: '#ffcf5c', buff: { kind: 'unison', beats: 4 } },
  // Fermata: il tempo si ferma per i nemici per due battiti.
  { id: 'fermata', cost: 80, color: '#a0beff', effects: [{ do: 'freeze', ticks: 60 }] },
  // Fortissimo: un'onda d'urto ampia attorno a te.
  { id: 'fortissimo', cost: 50, color: '#ffb347', effects: [{ do: 'explode', radius: 60, damage: 40, at: 'self' }] },
  // Coda: una Voce in più per 8 battiti.
  { id: 'coda', cost: 70, color: '#9dff9a', buff: { kind: 'voice', beats: 8 } },
  // Tremolo: l'arma va al doppio della velocità per 4 battiti.
  { id: 'tremolo', cost: 70, color: '#ff9de0', buff: { kind: 'tremolo', beats: 4 } },
  // Respiro: cura.
  { id: 'respiro', cost: 60, color: '#9dff9a', effects: [{ do: 'heal', amount: 25 }] },
  // Pausa: invulnerabile per due battiti e scatto ricaricato.
  { id: 'pausa', cost: 50, color: '#c8d0ff', effects: [{ do: 'resetDash' }], invulnBeats: 2 },
];

export const PARTITURA_BY_ID: Record<string, PartituraDef> = Object.fromEntries(PARTITURE.map((p) => [p.id, p]));
