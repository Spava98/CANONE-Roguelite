/**
 * Il Sagrato: l'hub tra una run e l'altra. Sei personaggi, alcuni con una stazione
 * (Leggio: Strumento e personaggio; Organo: sblocchi; Biblioteca: codex) e il Portale verso la Navata.
 * Nomi in i18n: `npc.<id>` (testo) e `hud.npc.<id>` (font pixel 3x5).
 */

export type StationId = 'leggio' | 'organo' | 'biblioteca';

export interface HubNpc {
  id: string;
  x: number;
  y: number;
  sprite: string;
  color: string;
  station: StationId | null;
}

export const HUB_NPCS: HubNpc[] = [
  { id: 'maestro', x: 240, y: 112, sprite: 'npc_maestro', color: '#ffcf5c', station: null },
  { id: 'liutaio', x: 110, y: 176, sprite: 'npc_liutaio', color: '#e8a84a', station: 'leggio' },
  { id: 'custode', x: 370, y: 176, sprite: 'npc_custode', color: '#c4a6ff', station: 'organo' },
  { id: 'archivista', x: 92, y: 92, sprite: 'npc_archivista', color: '#9be7ff', station: 'biblioteca' },
  { id: 'campanara', x: 388, y: 92, sprite: 'npc_campanara', color: '#ff8a7a', station: null },
  { id: 'eco', x: 240, y: 214, sprite: 'npc_eco', color: '#bfe8ff', station: null },
];

/** Il Portale: varcandolo si sceglie lo Strumento e parte la run. */
export const HUB_PORTAL = { x: 240, y: 46 };

/** Dove compare la Corifea entrando nel Sagrato. */
export const HUB_SPAWN = { x: 240, y: 150 };
