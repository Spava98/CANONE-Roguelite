import { T } from '../tuning';
import { clamp } from '../../engine/math';
import { MAX_VOICES } from '../sim/types';
import type { StatId, StatMod } from './types';

export type Stats = Record<StatId, number>;

/** Valori di partenza: arrivano dal pannello di tuning, così il feel resta regolabile dal vivo. */
export function baseStats(voices: number): Stats {
  return {
    damage: 1, echoDamage: T.echoDamageMult, heavyDamage: 1, onBeatDamage: 1, critChance: 0, critMult: 2,
    speed: T.playerSpeed, dashCooldown: T.dashCooldownTicks, maxHp: T.playerMaxHp, damageTaken: 1,
    chordDamage: T.chordDamage, chordRadius: T.chordRadius, chordWindow: T.chordWindowTicks,
    voices, echoDelayBeats: T.echoDelayBeats,
    notesGain: 1, burnDamage: 1, statusDuration: 1, chainDamage: 1, chainJumps: 0,
    bleedDamage: 1, poisonDamage: 1, stunDuration: 1, reactionDamage: 1,
    shopPrice: 1, damageFlat: 0, enemyProjSpeed: 1, statusStacks: 1, parryWindow: 0, poisonMax: 0, enemySpeed: 1,
    playerDamage: 1, weaponRange: 1, chargeSpeed: 1, arrowPierce: 0, detonateDamage: 1,
    bellMax: 0, bellRadius: 1, bellDamage: 1, beamRange: 1, pulseDamage: 1,
    fiatoGain: 1, partituraCost: 1,
  };
}

/** Un moltiplicatore scalato con la potenza del dono: ×1.5 a potenza 2 diventa ×2. */
export const scaleMul = (mul: number, power: number): number => 1 + (mul - 1) * power;

export interface ModSource {
  mods: readonly StatMod[];
  power: number;
}

/** Statistiche finali: base × prodotto dei moltiplicatori + somma delle aggiunte. */
export function computeStats(sources: readonly ModSource[], voices: number, timbri = 0): Stats {
  const s = baseStats(voices);
  const keys = Object.keys(s) as StatId[];
  const mul = {} as Stats;
  const add = {} as Stats;
  for (const k of keys) {
    mul[k] = 1;
    add[k] = 0;
  }
  for (const src of sources) {
    for (const m of src.mods) {
      if (m.when) continue;
      if (m.mul !== undefined) mul[m.stat] *= scaleMul(m.mul, src.power);
      if (m.add !== undefined) add[m.stat] += m.add * src.power;
      if (m.perTimbro !== undefined) add[m.stat] += Math.min(m.cap ?? Infinity, m.perTimbro * timbri);
    }
  }
  for (const k of keys) s[k] = s[k] * mul[k] + add[k];
  s.voices = clamp(Math.round(s.voices), 0, MAX_VOICES);
  s.echoDelayBeats = Math.max(1, Math.round(s.echoDelayBeats));
  s.maxHp = Math.max(10, Math.round(s.maxHp));
  s.dashCooldown = Math.max(0, Math.round(s.dashCooldown));
  s.critChance = clamp(s.critChance, 0, 1);
  s.chordWindow = Math.max(0, Math.round(s.chordWindow));
  s.arrowPierce = Math.max(0, Math.round(s.arrowPierce));
  s.bellMax = Math.round(s.bellMax);
  s.shopPrice = Math.max(0.1, s.shopPrice);
  s.damageFlat = Math.max(0, s.damageFlat);
  return s;
}
