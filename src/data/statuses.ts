import type { EffectDef } from '../game/effects/types';

export type StatusId = 'burn' | 'charge';
export const STATUS_IDS: StatusId[] = ['burn', 'charge'];

/** Stato applicabile ai nemici. Durate in tick (60/s). */
export interface StatusDef {
  id: StatusId;
  color: string;
  maxStacks: number;
  duration: number;
  /** Danno periodico: ogni `tickEvery` tick infligge `tickDamage` per cumulo. */
  tickEvery?: number;
  tickDamage?: number;
  /** Effetti quando i cumuli raggiungono il massimo. */
  onMax?: EffectDef[];
  consumeOnMax?: boolean;
}

export const STATUSES: Record<StatusId, StatusDef> = {
  // Bruciatura: si accumula e brucia nel tempo; ogni nuova applicazione rinnova la durata.
  burn: { id: 'burn', color: '#ff8a3d', maxStacks: 12, duration: 180, tickEvery: 30, tickDamage: 2 },
  // Carica: alla terza, il fulmine colpisce il bersaglio e salta su due nemici vicini.
  charge: {
    id: 'charge', color: '#fff27a', maxStacks: 3, duration: 240, consumeOnMax: true,
    onMax: [{ do: 'chain', jumps: 2, damage: 16, range: 80, hitTarget: true }],
  },
};
