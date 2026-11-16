import type { EffectDef, StatId } from '../game/effects/types';

export type StatusId = 'burn' | 'charge' | 'bleed' | 'poison' | 'stun' | 'wet' | 'mark' | 'frail';
export const STATUS_IDS: StatusId[] = ['burn', 'charge', 'bleed', 'poison', 'stun', 'wet', 'mark', 'frail'];

/** Stato applicabile ai nemici. Durate in tick (60/s). */
export interface StatusDef {
  id: StatusId;
  color: string;
  maxStacks: number;
  duration: number;
  /** Danno periodico: ogni `tickEvery` tick infligge `tickDamage` per cumulo. */
  tickEvery?: number;
  tickDamage?: number;
  /** Statistica che moltiplica il danno dello stato. */
  damageStat?: StatId;
  /** Effetti quando i cumuli raggiungono il massimo. */
  onMax?: EffectDef[];
  consumeOnMax?: boolean;
  /** Danno extra per cumulo a ogni colpo dell'arma o dello scatto (Sanguinamento). */
  bonusOnHit?: number;
  /** Danno subito in più per cumulo (Fragile). */
  damageTakenPerStack?: number;
  /** Il nemico non agisce finché dura (Stordimento). */
  stun?: boolean;
  /** Moltiplica la finestra degli Accordi su questo nemico (Segno). */
  chordWindowMul?: number;
}

export const STATUSES: Record<StatusId, StatusDef> = {
  // Bruciatura: si accumula e brucia nel tempo; ogni nuova applicazione rinnova la durata.
  burn: { id: 'burn', color: '#ff8a3d', maxStacks: 12, duration: 180, tickEvery: 30, tickDamage: 2, damageStat: 'burnDamage' },
  // Carica: alla terza, il fulmine colpisce il bersaglio e salta su due nemici vicini.
  charge: {
    id: 'charge', color: '#fff27a', maxStacks: 3, duration: 240, consumeOnMax: true,
    onMax: [{ do: 'chain', jumps: 2, damage: 16, range: 80, hitTarget: true }],
  },
  // Sanguinamento: non brucia da solo, ma ogni colpo diretto infligge danno extra per cumulo.
  bleed: { id: 'bleed', color: '#ff4d6a', maxStacks: 10, duration: 240, bonusOnHit: 1.5, damageStat: 'bleedDamage' },
  // Veleno: danno lento e lungo, fino a 20 cumuli.
  poison: { id: 'poison', color: '#8cff6b', maxStacks: 20, duration: 480, tickEvery: 30, tickDamage: 1, damageStat: 'poisonDamage' },
  // Stordimento: il nemico smette di agire (sul boss dura molto meno).
  stun: { id: 'stun', color: '#fff2c4', maxStacks: 1, duration: 45, stun: true },
  // Bagnato: nessun danno, ma reagisce con fulmine e fuoco. Lo danno onde e pozze.
  wet: { id: 'wet', color: '#6fc8ff', maxStacks: 1, duration: 300 },
  // Segno: la finestra degli Accordi su questo nemico raddoppia.
  mark: { id: 'mark', color: '#c4a6ff', maxStacks: 1, duration: 360, chordWindowMul: 2 },
  // Fragile: +8% danno subito per cumulo.
  frail: { id: 'frail', color: '#d0d0e0', maxStacks: 5, duration: 300, damageTakenPerStack: 0.08 },
};
