/**
 * Conversazioni del Sagrato. Ogni conversazione appartiene a un personaggio, ha una priorità e condizioni sul profilo;
 * le battute sono in i18n come `dlg.<id>.<n>` (n da 1 a `lines`). Le conversazioni `once` si dicono una volta sola;
 * quelle senza `once` sono le battute di riserva, ripetibili.
 */

export interface DialogueCond {
  /** Run giocate almeno / al massimo. */
  minRuns?: number;
  maxRuns?: number;
  minWins?: number;
  /** Esito dell'ultima run. */
  lastOutcome?: 'victory' | 'dead' | 'abandon';
  /** Ultima run finita per mano di questo nemico o boss. */
  lastKilledBy?: string;
  /** Ucciso almeno una volta da questo nemico o boss. */
  killedBy?: string;
  /** Boss sconfitto almeno una volta. */
  bossKilled?: string;
  /** Bioma raggiunto almeno una volta. */
  seenBiome?: string;
  /** Strumento usato almeno in una run. */
  weaponUsed?: string;
  /** Sblocco posseduto. */
  unlock?: string;
  /** Altra conversazione già ascoltata. */
  after?: string;
}

export interface Conversation {
  id: string;
  npc: string;
  lines: number;
  priority: number;
  once?: boolean;
  when?: DialogueCond;
}

export const CONVERSATIONS: Conversation[] = [
  // ---- Presentazioni (la prima volta che parli con ciascuno) ----
  { id: 'maestro_intro', npc: 'maestro', lines: 3, priority: 100, once: true },
  { id: 'liutaio_intro', npc: 'liutaio', lines: 2, priority: 100, once: true },
  { id: 'custode_intro', npc: 'custode', lines: 2, priority: 100, once: true },
  { id: 'archivista_intro', npc: 'archivista', lines: 2, priority: 100, once: true },
  { id: 'campanara_intro', npc: 'campanara', lines: 2, priority: 100, once: true },
  { id: 'eco_intro', npc: 'eco', lines: 2, priority: 100, once: true },
  // ---- Battute di riserva ----
  { id: 'maestro_idle', npc: 'maestro', lines: 1, priority: 0 },
  { id: 'liutaio_idle', npc: 'liutaio', lines: 1, priority: 0 },
  { id: 'custode_idle', npc: 'custode', lines: 1, priority: 0 },
  { id: 'archivista_idle', npc: 'archivista', lines: 1, priority: 0 },
  { id: 'campanara_idle', npc: 'campanara', lines: 1, priority: 0 },
  { id: 'eco_idle', npc: 'eco', lines: 1, priority: 0 },
];

export const CONVERSATION_BY_ID: Record<string, Conversation> = Object.fromEntries(CONVERSATIONS.map((c) => [c.id, c]));
