import type { World } from './sim/world';
import type { SimEvent } from './sim/types';
import { PARTITURA_BY_ID } from '../data/partiture';

/**
 * Tutorial integrato: suggerimenti contestuali che compaiono la prima volta che servono, durante il gioco,
 * senza fermarlo. Ognuno si vede una volta sola (registrato nel profilo). Testi: `tut.<id>` e, se i comandi
 * sono diversi col gamepad, `tut.<id>.pad`.
 */
export interface HintDef {
  id: string;
  /** Vero quando il suggerimento serve adesso. */
  when: (w: World, events: readonly SimEvent[]) => boolean;
  /** Ha una variante per il gamepad. */
  pad?: boolean;
}

const combatRoom = (w: World) => w.node.kind === 'start' || w.node.kind === 'combat';

export const HINTS: HintDef[] = [
  { id: 'move', pad: true, when: (w) => w.tick >= 20 },
  { id: 'attack', pad: true, when: (w) => w.tick >= 200 && w.enemies.length > 0 },
  { id: 'voice', when: (w) => w.tick >= 420 && w.voices.some((v) => v.active) },
  { id: 'dash', pad: true, when: (w, ev) => ev.some((e) => e.type === 'hurt') || (w.tick >= 900 && combatRoom(w)) },
  { id: 'chord', when: (w, ev) => ev.some((e) => e.type === 'chord') || (w.roomsCleared >= 2 && w.chords === 0) },
  { id: 'pickup', when: (w) => w.pickups.some((p) => p.kind === 'relic' || p.kind === 'boon' || p.kind === 'score') },
  { id: 'doors', when: (w) => w.cleared && w.doors.length > 1 && w.pickups.length === 0 && w.roomsCleared >= 1 },
  { id: 'fiato', pad: true, when: (w) => !!w.partitura && w.player.fiato >= (PARTITURA_BY_ID[w.partitura]?.cost ?? 100) },
  { id: 'shop', pad: true, when: (w) => w.node.kind === 'shop' },
  { id: 'event', when: (w) => w.node.kind === 'event' },
  { id: 'boss', when: (w) => (w.node.kind === 'boss' || w.node.kind === 'miniboss') && !!w.boss },
];

/** Durata di un suggerimento a schermo (secondi). */
export const HINT_SECONDS = 7;

/** Il prossimo suggerimento da mostrare, tra quelli non ancora visti; null se nessuno serve adesso. */
export function nextHint(w: World, events: readonly SimEvent[], seen: readonly string[]): HintDef | null {
  if (w.mode !== 'run' || w.phase !== 'room') return null;
  for (const h of HINTS) if (!seen.includes(h.id) && h.when(w, events)) return h;
  return null;
}
