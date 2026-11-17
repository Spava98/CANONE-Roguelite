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
  // ---- Conversazioni reattive: si dicono una volta, quando le condizioni sul profilo sono vere ----
  { id: 'maestro_first_death', npc: 'maestro', lines: 3, priority: 60, once: true, when: { lastOutcome: 'dead', maxRuns: 1 } },
  { id: 'maestro_abandon', npc: 'maestro', lines: 2, priority: 55, once: true, when: { lastOutcome: 'abandon' } },
  { id: 'maestro_first_win', npc: 'maestro', lines: 3, priority: 70, once: true, when: { minWins: 1 } },
  { id: 'maestro_canneto', npc: 'maestro', lines: 3, priority: 40, once: true, when: { seenBiome: 'canneto' } },
  { id: 'maestro_biblioteca', npc: 'maestro', lines: 3, priority: 40, once: true, when: { seenBiome: 'biblioteca' } },
  { id: 'maestro_campanile', npc: 'maestro', lines: 3, priority: 40, once: true, when: { seenBiome: 'campanile' } },
  { id: 'maestro_silenzio', npc: 'maestro', lines: 3, priority: 45, once: true, when: { seenBiome: 'silenzio' } },
  { id: 'maestro_runs5', npc: 'maestro', lines: 2, priority: 20, once: true, when: { minRuns: 5 } },
  { id: 'maestro_runs10', npc: 'maestro', lines: 3, priority: 25, once: true, when: { minRuns: 10 } },
  { id: 'maestro_killed_organaro', npc: 'maestro', lines: 2, priority: 60, once: true, when: { lastKilledBy: 'organaro' } },
  { id: 'maestro_beat_organaro', npc: 'maestro', lines: 2, priority: 45, once: true, when: { bossKilled: 'organaro' } },
  { id: 'maestro_wins3', npc: 'maestro', lines: 3, priority: 50, once: true, when: { minWins: 3 } },
  { id: 'liutaio_diapason', npc: 'liutaio', lines: 2, priority: 30, once: true, when: { weaponUsed: 'diapason' } },
  { id: 'liutaio_arco', npc: 'liutaio', lines: 2, priority: 30, once: true, when: { weaponUsed: 'arco' } },
  { id: 'liutaio_campane', npc: 'liutaio', lines: 2, priority: 30, once: true, when: { weaponUsed: 'campane' } },
  { id: 'liutaio_metronomo', npc: 'liutaio', lines: 2, priority: 30, once: true, when: { weaponUsed: 'metronomo' } },
  { id: 'liutaio_balestra', npc: 'liutaio', lines: 2, priority: 35, once: true, when: { unlock: 'arr_arco_balestra' } },
  { id: 'liutaio_martello', npc: 'liutaio', lines: 2, priority: 35, once: true, when: { unlock: 'arr_diapason_martello' } },
  { id: 'liutaio_runs3', npc: 'liutaio', lines: 2, priority: 20, once: true, when: { minRuns: 3 } },
  { id: 'liutaio_solista', npc: 'liutaio', lines: 2, priority: 35, once: true, when: { unlock: 'char_solista' } },
  { id: 'liutaio_gemella', npc: 'liutaio', lines: 2, priority: 35, once: true, when: { unlock: 'char_gemella' } },
  { id: 'liutaio_killed_tromba', npc: 'liutaio', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'tromba' } },
  { id: 'liutaio_win', npc: 'liutaio', lines: 2, priority: 40, once: true, when: { minWins: 1 } },
  { id: 'liutaio_runs15', npc: 'liutaio', lines: 2, priority: 25, once: true, when: { minRuns: 15 } },
  { id: 'custode_first_echi', npc: 'custode', lines: 2, priority: 30, once: true, when: { minRuns: 1 } },
  { id: 'custode_duetti', npc: 'custode', lines: 2, priority: 35, once: true, when: { unlock: 'boons_duetti' } },
  { id: 'custode_relics', npc: 'custode', lines: 2, priority: 35, once: true, when: { unlock: 'relics_ottone' } },
  { id: 'custode_power', npc: 'custode', lines: 2, priority: 35, once: true, when: { unlock: 'power_hp_1' } },
  { id: 'custode_organista', npc: 'custode', lines: 3, priority: 40, once: true, when: { unlock: 'char_organista' } },
  { id: 'custode_runs8', npc: 'custode', lines: 2, priority: 20, once: true, when: { minRuns: 8 } },
  { id: 'custode_killed_fanfara', npc: 'custode', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'fanfara' } },
  { id: 'custode_beat_ventilabro', npc: 'custode', lines: 2, priority: 40, once: true, when: { bossKilled: 'ventilabro' } },
  { id: 'custode_beat_ottonaio', npc: 'custode', lines: 2, priority: 40, once: true, when: { bossKilled: 'ottonaio' } },
  { id: 'custode_partiture', npc: 'custode', lines: 2, priority: 35, once: true, when: { unlock: 'partiture_extra' } },
  { id: 'custode_win', npc: 'custode', lines: 2, priority: 40, once: true, when: { minWins: 1 } },
  { id: 'custode_runs20', npc: 'custode', lines: 2, priority: 25, once: true, when: { minRuns: 20 } },
  { id: 'archivista_first', npc: 'archivista', lines: 2, priority: 30, once: true, when: { minRuns: 1 } },
  { id: 'archivista_biblioteca', npc: 'archivista', lines: 3, priority: 45, once: true, when: { seenBiome: 'biblioteca' } },
  { id: 'archivista_killed_copista', npc: 'archivista', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'copista' } },
  { id: 'archivista_beat_bibliotecario', npc: 'archivista', lines: 2, priority: 50, once: true, when: { bossKilled: 'bibliotecario' } },
  { id: 'archivista_beat_palinsesto', npc: 'archivista', lines: 2, priority: 40, once: true, when: { bossKilled: 'palinsesto' } },
  { id: 'archivista_beat_indice', npc: 'archivista', lines: 2, priority: 40, once: true, when: { bossKilled: 'indice' } },
  { id: 'archivista_killed_censore', npc: 'archivista', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'censore' } },
  { id: 'archivista_runs6', npc: 'archivista', lines: 2, priority: 20, once: true, when: { minRuns: 6 } },
  { id: 'archivista_muta', npc: 'archivista', lines: 2, priority: 40, once: true, when: { unlock: 'char_muta' } },
  { id: 'archivista_win', npc: 'archivista', lines: 2, priority: 40, once: true, when: { minWins: 1 } },
  { id: 'archivista_runs12', npc: 'archivista', lines: 2, priority: 25, once: true, when: { minRuns: 12 } },
  { id: 'campanara_first', npc: 'campanara', lines: 2, priority: 30, once: true, when: { minRuns: 1 } },
  { id: 'campanara_campanile', npc: 'campanara', lines: 3, priority: 45, once: true, when: { seenBiome: 'campanile' } },
  { id: 'campanara_killed_campanone', npc: 'campanara', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'campanone' } },
  { id: 'campanara_beat_campanone', npc: 'campanara', lines: 2, priority: 45, once: true, when: { bossKilled: 'campanone' } },
  { id: 'campanara_beat_orologio', npc: 'campanara', lines: 2, priority: 40, once: true, when: { bossKilled: 'orologio' } },
  { id: 'campanara_beat_scampanio', npc: 'campanara', lines: 2, priority: 40, once: true, when: { bossKilled: 'scampanio' } },
  { id: 'campanara_campanaro', npc: 'campanara', lines: 2, priority: 40, once: true, when: { unlock: 'char_campanaro' } },
  { id: 'campanara_killed_rintocco', npc: 'campanara', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'rintocco' } },
  { id: 'campanara_canneto', npc: 'campanara', lines: 2, priority: 35, once: true, when: { seenBiome: 'canneto' } },
  { id: 'campanara_runs7', npc: 'campanara', lines: 2, priority: 20, once: true, when: { minRuns: 7 } },
  { id: 'campanara_win', npc: 'campanara', lines: 2, priority: 40, once: true, when: { minWins: 1 } },
  { id: 'campanara_wins3', npc: 'campanara', lines: 2, priority: 45, once: true, when: { minWins: 3 } },
  { id: 'eco_2', npc: 'eco', lines: 2, priority: 50, once: true, when: { after: 'eco_intro', minRuns: 2 } },
  { id: 'eco_3', npc: 'eco', lines: 2, priority: 50, once: true, when: { after: 'eco_2', minRuns: 4 } },
  { id: 'eco_4', npc: 'eco', lines: 2, priority: 50, once: true, when: { after: 'eco_3', seenBiome: 'biblioteca' } },
  { id: 'eco_5', npc: 'eco', lines: 2, priority: 50, once: true, when: { after: 'eco_4', seenBiome: 'campanile' } },
  { id: 'eco_6', npc: 'eco', lines: 3, priority: 55, once: true, when: { after: 'eco_5', seenBiome: 'silenzio' } },
  { id: 'eco_7', npc: 'eco', lines: 3, priority: 55, once: true, when: { after: 'eco_6', minWins: 1 } },
  { id: 'eco_8', npc: 'eco', lines: 2, priority: 55, once: true, when: { after: 'eco_7', minWins: 2 } },
  { id: 'eco_9', npc: 'eco', lines: 3, priority: 60, once: true, when: { after: 'eco_8', minWins: 3 } },
  { id: 'eco_killed_silenzio', npc: 'eco', lines: 2, priority: 65, once: true, when: { lastKilledBy: 'silenzio' } },
  { id: 'eco_solista', npc: 'eco', lines: 2, priority: 35, once: true, when: { unlock: 'char_solista' } },
  { id: 'eco_runs20', npc: 'eco', lines: 2, priority: 30, once: true, when: { minRuns: 20 } },
  // ---- Conversazioni reattive: si dicono una volta, quando le condizioni sul profilo sono vere ----
  { id: 'maestro_killed_acquasantiera', npc: 'maestro', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'acquasantiera' } },
  { id: 'maestro_killed_corale', npc: 'maestro', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'corale' } },
  { id: 'maestro_killed_sagrestano', npc: 'maestro', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'sagrestano' } },
  { id: 'custode_killed_ventilabro', npc: 'custode', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'ventilabro' } },
  { id: 'custode_killed_ottonaio', npc: 'custode', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'ottonaio' } },
  { id: 'custode_leggendarie', npc: 'custode', lines: 2, priority: 35, once: true, when: { unlock: 'relics_leggendarie' } },
  { id: 'archivista_killed_bibliotecario', npc: 'archivista', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'bibliotecario' } },
  { id: 'archivista_killed_indice', npc: 'archivista', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'indice' } },
  { id: 'campanara_killed_orologio', npc: 'campanara', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'orologio' } },
  { id: 'campanara_killed_scampanio', npc: 'campanara', lines: 2, priority: 55, once: true, when: { lastKilledBy: 'scampanio' } },
  { id: 'liutaio_arpa', npc: 'liutaio', lines: 2, priority: 35, once: true, when: { unlock: 'arr_arco_arpa' } },
  { id: 'liutaio_campanone', npc: 'liutaio', lines: 2, priority: 35, once: true, when: { unlock: 'arr_campane_campanone' } },
  { id: 'liutaio_sirena', npc: 'liutaio', lines: 2, priority: 35, once: true, when: { unlock: 'arr_metronomo_sirena' } },
  { id: 'eco_gemella', npc: 'eco', lines: 2, priority: 35, once: true, when: { unlock: 'char_gemella' } },
  { id: 'eco_first_death', npc: 'eco', lines: 2, priority: 45, once: true, when: { lastOutcome: 'dead', maxRuns: 2 } },
  // ---- Battute di riserva ----
  { id: 'maestro_idle', npc: 'maestro', lines: 1, priority: 0 },
  { id: 'liutaio_idle', npc: 'liutaio', lines: 1, priority: 0 },
  { id: 'custode_idle', npc: 'custode', lines: 1, priority: 0 },
  { id: 'archivista_idle', npc: 'archivista', lines: 1, priority: 0 },
  { id: 'campanara_idle', npc: 'campanara', lines: 1, priority: 0 },
  { id: 'eco_idle', npc: 'eco', lines: 1, priority: 0 },
  // ---- Endgame (M5): Contrappunto, sfide, endless, finale vero ----
  { id: 'custode_contrappunto', npc: 'custode', lines: 2, priority: 45, once: true, when: { minWins: 1 } },
  { id: 'campanara_dacapo', npc: 'campanara', lines: 2, priority: 40, once: true, when: { minWins: 1 } },
  { id: 'liutaio_sfide', npc: 'liutaio', lines: 2, priority: 30, once: true, when: { minRuns: 3 } },
  { id: 'maestro_quattro', npc: 'maestro', lines: 2, priority: 60, once: true, when: { bossKilled: 'silenzio' } },
  { id: 'eco_prima', npc: 'eco', lines: 3, priority: 90, once: true, when: { bossKilled: 'prima_voce' } },
  { id: 'maestro_prima', npc: 'maestro', lines: 2, priority: 90, once: true, when: { bossKilled: 'prima_voce' } },
  { id: 'archivista_prima', npc: 'archivista', lines: 2, priority: 80, once: true, when: { bossKilled: 'prima_voce' } },
];

export const CONVERSATION_BY_ID: Record<string, Conversation> = Object.fromEntries(CONVERSATIONS.map((c) => [c.id, c]));
