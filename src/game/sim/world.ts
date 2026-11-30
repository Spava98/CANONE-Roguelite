import { CHARACTER_BY_ID, type CharacterDef } from '../../data/characters';
import { ARRANGEMENT_BY_ID, arrangedWeapon, baseArrangement } from '../../data/arrangements';
import type { StatMod } from '../effects/types';
import { allUnlocked, metaConfig, type MetaConfig } from '../../meta/unlocks';
import { HUB_NPCS, HUB_PORTAL, HUB_SPAWN } from '../../data/hub';
import type { RunResult } from '../../meta/profile';
import { Rng, hashString, makeStreams, type RngStreams } from '../../engine/rng';
import { ENEMIES } from '../../data/enemies';
import { type WeaponDef, type WeaponId } from '../../data/weapons';
import { BOSSES } from '../../data/bosses';
import { BIOMES, DEPTH_PER_BIOME, type BiomeDef } from '../../data/biomes';
import { ECONOMY } from '../../data/economy';
import { DIFFICULTY } from '../../data/difficulty';
import { LOOP_BOSS_HP, LOOP_DEPTH, LOOP_HEAT, applyHeat, baseRules, clampHeat, heatLevel, randomHeat, sanitizeRules, type Heat, type RunRules } from '../../data/contrappunto';
import { RELIC_BY_ID, UNIQUE_RELICS } from '../../data/relics';
import { TIMBRO_IDS, type BoonRarity, type TimbroId } from '../../data/boons';
import { T } from '../tuning';
import { clamp } from '../../engine/math';
import { Recorder, createVoice, updateVoices, type Voice } from '../echo/echo';
import { computeStats, type Stats } from '../effects/stats';
import { fire, runEffects, type ActiveSource } from '../effects/bus';
import type { EffectDef, Flag } from '../effects/types';
import { generateMap, type BiomeMap, type MapNode } from '../run/map';
import { buildLayout } from '../run/layout';
import { planEnemyWaves, type WaveEntry } from '../run/director';
import { applyOutcomes, eventOptionValid, payCost, pickPartitura } from '../run/events';
import { EVENT_BY_ID, type EventDef, type Outcome } from '../../data/events';
import { PARTITURA_BY_ID, type BuffKind } from '../../data/partiture';
import { applyBoon, applyFusions, boonOptions, pickDissonance, pickRelic, rebuildSources } from '../run/inventory';
import { addNotes, addShot, healPlayer, hitEnemy, hurtPlayer } from './combat';
import { createWeaponState } from '../weapons';
import { createEnemy, updateEnemies } from './enemies';
import { createPlayer, updatePlayer } from './player';
import { applyStatus, tickStatuses } from './status';
import { pushOutOfPits, clearHazards, clearWaves, currentAt, organEnemyDamage, primeOrgans, primeChimes, updateChimes, updatePits, schedulePits, addToll, tollDamage, updateDelayed, updateHazards, updateOrgans, updateWaves } from './environment';
import { createBossState } from './boss';
import {
  ARENA, CENTER, ENTRY, MAX_VOICES, PLAYER_R, type Organ, type Silence, type Chime, type Toll, type Pit,
  type Bell, type Choice, type Crack, type Current, type Zone, type Delayed, type Door, type Enemy, type Fountain, type Hazard, type InputFrame,
  type Obstacle, type OwnedBoon, type Pedestal, type PendingSpawn, type Pickup, type Player, type Pool,
  type Projectile, type SimEvent, type Wave,
} from './types';

export type WorldMode = 'run' | 'sandbox' | 'hub';

/** Campi del giocatore che passano da una stanza all'altra (il resto lo azzera `enterNode`). */
const PLAYER_KEEP = ['hp', 'maxHp', 'fiato', 'nextMult', 'nextBurst', 'aimX', 'aimY', 'face', 'stillTicks', 'moveIdle', 'focusId', 'focusStreak'] as const;

/**
 * Stato della run all'ingresso di una stanza, prima che la stanza parta. Basta per ricominciare da lì:
 * la stanza dipende solo dal suo seed e da questo stato. Dati semplici, serializzabili in JSON.
 */
export interface RunCheckpoint {
  v: 1;
  node: number;
  biomeIndex: number;
  loop: number;
  tick: number;
  path: number[];
  rng: Record<keyof RngStreams, number[]>;
  player: Record<(typeof PLAYER_KEEP)[number], number | boolean>;
  relics: string[];
  boons: OwnedBoon[];
  /** Contatori delle fonti (reliquie e doni che contano qualcosa nel corso della run), nello stesso ordine. */
  counters: number[][];
  notes: number;
  partitura: string | null;
  maxHpBonus: number;
  nextId: number;
  kills: number;
  chords: number;
  roomsCleared: number;
  heat: Heat;
  seenEnemies: string[];
  seenEvents: string[];
  boonsTaken: string[];
  bossesKilled: string[];
  minibossesKilled: string[];
  lastDamageBy: string | null;
  offerLog: string[];
  firstWinTicks: number | null;
  trueEnding: boolean;
  biomeTimer: number;
  finalTimer: number;
  victoryTimer: number;
}
export type Phase = 'room' | 'choice' | 'event' | 'victory' | 'dead';

export interface WorldOptions {
  /** Voci di partenza (prima di reliquie e doni). */
  voices?: number;
  /** `run`: run completa con stanze; `sandbox`: arena vuota per i test. */
  mode?: WorldMode;
  /** Strumento della run. */
  weapon?: WeaponId;
  /** Bioma di partenza (debug e test). */
  biome?: number;
  /** Personaggio scelto al Sagrato. */
  character?: string;
  /** Sblocchi del profilo (senza: tutto sbloccato, per test e simulazioni). */
  unlocks?: readonly string[];
  /** Arrangiamento dello Strumento (senza: versione di base). */
  arrangement?: string;
  /** Gradi del Contrappunto. */
  heat?: Heat;
  /** Regole di partenza (mutatori); il Contrappunto si somma sopra. */
  rules?: RunRules;
  /** Finale vero: dopo il Silenzio arriva la Prima Voce. */
  trueFinal?: boolean;
}

/**
 * Stato completo della simulazione: la run (mappa, inventario, Note) e la stanza in corso.
 * Non conosce rendering né audio: emette eventi (`events`) che la presentazione consuma.
 * Gira identica nel browser, nei test e nello script di simulazione.
 */
export class World {
  readonly seed: string;
  readonly mode: WorldMode;
  readonly rng: RngStreams;
  map: BiomeMap;
  /** Indice del bioma corrente in `BIOMES`. */
  biomeIndex = 0;
  /** Conto alla rovescia verso il bioma successivo, dopo il boss. */
  biomeTimer = 0;
  tick = 0;
  hitstop = 0;
  phase: Phase = 'room';
  overTicks = 0;
  stress = false;
  victoryTimer = 0;

  player: Player = createPlayer();
  enemies: Enemy[] = [];
  projectiles: Projectile[] = [];
  spawns: PendingSpawn[] = [];
  pickups: Pickup[] = [];
  hazards: Hazard[] = [];
  waves: Wave[] = [];
  delayed: Delayed[] = [];
  obstacles: Obstacle[] = [];
  organs: Organ[] = [];
  silences: Silence[] = [];
  chimes: Chime[] = [];
  tolls: Toll[] = [];
  pits: Pit[] = [];
  /** Conto alla rovescia della stanza (tick rimasti, 0 = nessuno) e durata totale. */
  countdown = 0;
  countdownMax = 0;
  /** Rintocchi programmati (scadenza del conto alla rovescia). */
  delayedTolls: number[] = [];
  private layoutCrumble = 0;
  private layoutCountdown = 0;
  pools: Pool[] = [];
  currents: Current[] = [];
  doors: Door[] = [];
  pedestals: Pedestal[] = [];
  fountain: Fountain | null = null;
  rewardPos = { x: CENTER.x, y: CENTER.y };
  /** Cresce a ogni cambio di stanza: la presentazione ricostruisce il pavimento. */
  layoutVersion = 0;
  flooded = false;

  voices: Voice[] = [];
  rec = new Recorder();
  weapon: WeaponDef;
  bells: Bell[] = [];
  zones: Zone[] = [];
  /** Tick di tempo fermo per i nemici (Il silenzio). */
  freeze = 0;
  events: SimEvent[] = [];

  node: MapNode;
  /** Id delle stanze attraversate nel bioma corrente, in ordine. */
  path: number[] = [];
  /** RNG della stanza (ondate, onde) e del bottino della stanza: dipendono solo dal seed della stanza. */
  roomRng: Rng;
  lootRng: Rng;
  roomWaves: WaveEntry[][] = [];
  roomWaveIdx = 0;
  roomWaveTimer = 0;
  cleared = true;
  waveEvery = 0;
  waveTimer = 0;
  rerolls = 0;

  relics: string[] = [];
  boons: OwnedBoon[] = [];
  notes = 0;
  sources: ActiveSource[] = [];
  flags = new Set<Flag>();
  stats: Stats;
  dashStrike: { damage: number; effects: EffectDef[]; power: number } | null = null;
  baseVoices: number;
  choice: Choice | null = null;
  /** Partitura nello slot e suoi effetti a tempo in corso. */
  partitura: string | null = null;
  buffs: { kind: BuffKind; t: number }[] = [];
  extraVoices = 0;
  /** Vita massima guadagnata o persa negli eventi. */
  maxHpBonus = 0;
  event: EventDef | null = null;
  altar: { x: number; y: number; used: boolean } | null = null;
  /** Ricompensa di un evento che chiede di combattere, data a stanza libera. */
  fightReward: Outcome[] | null = null;
  crack: Crack | null = null;
  boss: Enemy | null = null;

  nextId = 1;
  kills = 0;
  roomKills = 0;
  roomChords = 0;
  /** Timbri diversi posseduti (Orchestra). */
  timbri = 0;
  chords = 0;
  roomsCleared = 0;
  /** Personaggio della run. */
  character = 'corifea';
  /** Cosa comportano gli sblocchi del profilo: pool di oggetti, potere permanente, Note iniziali. */
  meta: MetaConfig = allUnlocked();
  /** Personaggio e Arrangiamento della run. */
  charDef: CharacterDef = CHARACTER_BY_ID.corifea;
  arrangement = '';
  /** Modificatori e regole sempre attivi: potere permanente, personaggio, Arrangiamento. */
  baseMods: StatMod[] = [];
  baseFlags: Flag[] = [];
  /** La Muta: le Voci mirano da sole al nemico più vicino. */
  voicesAim = false;
  /** Scoperte e fatti della run, per il profilo (codex, dialoghi, Echi). */
  seenEnemies = new Set<string>();
  seenEvents = new Set<string>();
  boonsTaken = new Set<string>();
  bossesKilled: string[] = [];
  minibossesKilled: string[] = [];
  /** Ultimo nemico o boss che ti ha ferito: alla morte, chi ti ha ucciso. */
  lastDamageBy: string | null = null;
  /** Registro delle offerte (stanze, ricompense, negozi, doni): serve ai test di riproducibilità. */
  offerLog: string[] = [];
  /** Contrappunto scelto, suo livello e regole risultanti (lette da nemici, danno, prezzi, cure). */
  heat: Heat = {};
  heatLevel = 0;
  rules: RunRules = baseRules();
  /** Contrappunto scelto all'inizio (per Echi e record) e regole di partenza (mutatore). */
  chosenHeatLevel = 0;
  private startRules: RunRules = baseRules();
  /** Endless: giri completati dopo il Silenzio e tick della prima vittoria. */
  loop = 0;
  firstWinTicks: number | null = null;
  /** Finale vero: la Prima Voce arriva dopo il Silenzio; `trueEnding` se è stata battuta. */
  trueFinal = false;
  trueEnding = false;
  private finalTimer = 0;
  /** Stato della run all'ingresso della stanza corrente (salvataggio a metà run). */
  checkpoint: RunCheckpoint | null = null;

  constructor(seed: string, opts: WorldOptions = {}) {
    this.seed = seed;
    this.mode = opts.mode ?? 'run';
    const weaponId = opts.weapon ?? 'diapason';
    this.weapon = arrangedWeapon(weaponId, opts.arrangement);
    this.arrangement = opts.arrangement && ARRANGEMENT_BY_ID[opts.arrangement]?.weapon === weaponId ? opts.arrangement : baseArrangement(weaponId);
    this.rng = makeStreams(seed);
    this.character = opts.character ?? 'corifea';
    if (opts.unlocks) this.meta = metaConfig(opts.unlocks);
    this.charDef = CHARACTER_BY_ID[this.character] ?? CHARACTER_BY_ID.corifea;
    this.baseMods = [...this.meta.mods, ...(this.charDef.mods ?? [])];
    this.baseFlags = [...(ARRANGEMENT_BY_ID[this.arrangement]?.flags ?? []), ...(this.charDef.flags ?? [])];
    this.voicesAim = !!this.charDef.voicesAim;
    this.heat = clampHeat(opts.heat ?? {});
    this.heatLevel = this.chosenHeatLevel = heatLevel(this.heat);
    this.startRules = opts.rules ?? baseRules();
    this.trueFinal = !!opts.trueFinal;
    this.rules = sanitizeRules(applyHeat(this.startRules, this.heat));
    this.biomeIndex = Math.max(0, Math.min(BIOMES.length - 1, opts.biome ?? 0));
    this.map = generateMap(seed, BIOMES[this.biomeIndex]);
    this.baseVoices = (opts.voices ?? this.charDef.voices) + this.rules.extraVoices;
    this.stats = computeStats([], this.baseVoices);
    this.player.maxHp = this.player.hp = this.stats.maxHp;
    this.setVoiceCount(this.stats.voices);
    if (this.baseMods.length > 0 || this.baseFlags.length > 0 || this.rules.maxHp !== 1) {
      rebuildSources(this);
      this.player.hp = this.player.maxHp;
    }
    this.notes += this.meta.startNotes + this.rules.startNotes;
    this.node = this.map.layers[0][0];
    this.roomRng = new Rng(this.node.seed);
    this.lootRng = new Rng((this.node.seed ^ 0x5bd1e995) >>> 0);
    if (this.mode === 'run') {
      // L'Organista parte con un dono dell'Organo e una Partitura (da uno stream proprio: non sposta il bottino).
      if (this.charDef.startTimbro) {
        const first = boonOptions(this, this.charDef.startTimbro, new Rng(hashString(`${seed}::personaggio`)))[0];
        if (first) {
          applyBoon(this, first);
          this.emit({ type: 'boonGain', boon: first.id, rarity: first.rarity, level: first.level });
        }
      }
      if (this.charDef.startPartitura) this.setPartitura(pickPartitura(this));
      this.enterNode(this.node);
    } else if (this.mode === 'hub') {
      // Il Sagrato: niente nemici, i personaggi sono ostacoli con cui parlare.
      this.applyLayout('sagrato', false);
      for (const n of HUB_NPCS) this.obstacles.push({ x: n.x, y: n.y, r: 6, npc: n.id });
      this.cleared = true;
      this.player.x = this.player.px = HUB_SPAWN.x;
      this.player.y = this.player.py = HUB_SPAWN.y;
    } else {
      this.applyLayout('navata', false);
      this.player.x = this.player.px = CENTER.x;
      this.player.y = this.player.py = CENTER.y + 12;
    }
  }

  get over(): boolean {
    return this.phase === 'dead';
  }

  get totalRooms(): number {
    return this.map.layers.length;
  }

  /** Zona di silenzio attiva in questo momento (le intermittenti si accendono e spengono a battiti). */
  silenceOn(s: Silence): boolean {
    if (this.tick < s.from || this.tick >= s.until) return false;
    if (!s.period) return true;
    const beat = Math.floor(this.tick / T.beatTicks) + s.offset;
    return Math.floor(beat / s.period) % 2 === 0;
  }

  /** Il punto è nel silenzio: zone della stanza, dei boss o aure dei nemici. */
  isSilenced(x: number, y: number): boolean {
    for (const s of this.silences) if (this.silenceOn(s) && Math.hypot(x - s.x, y - s.y) < s.r) return true;
    for (const e of this.enemies) {
      const a = e.def.silenceAura;
      if (a && !e.dead && Math.hypot(x - e.x, y - e.y) < a) return true;
    }
    return false;
  }

  /** Stanza in stallo: 20 secondi dopo l'ultima ondata. I nemici smettono di fuggire e i tuoi colpi fanno sempre danno. */
  get roomTired(): boolean {
    return this.mode === 'run' && !this.cleared && this.roomWaves.length > 0 && this.roomWaveIdx >= this.roomWaves.length && this.roomWaveTimer > 1200;
  }

  /** Esito della run per il profilo. */
  runResult(outcome: 'victory' | 'dead' | 'abandon'): RunResult {
    // Nell'endless il Silenzio è già stato battuto: la run conta come vittoria, comunque finisca.
    const won = outcome === 'victory' || this.loop > 0;
    return {
      seed: this.seed, weapon: this.weapon.id, character: this.character, outcome: won ? 'victory' : outcome,
      biomeIndex: this.loop > 0 ? BIOMES.length - 1 : this.biomeIndex, biomeIds: BIOMES.slice(0, (this.loop > 0 ? BIOMES.length - 1 : this.biomeIndex) + 1).map((b) => b.id),
      roomsCleared: this.roomsCleared, ticks: won && this.firstWinTicks !== null ? this.firstWinTicks : this.tick, kills: this.kills, loops: this.loop,
      bosses: this.bossesKilled.slice(), minibosses: this.minibossesKilled.slice(),
      killedBy: outcome === 'dead' ? this.lastDamageBy : null,
      enemies: [...this.seenEnemies], relics: this.relics.slice(), boons: [...this.boonsTaken], events: [...this.seenEvents],
      heat: this.chosenHeatLevel,
      trueEnding: this.trueEnding,
    };
  }

  get biome(): BiomeDef {
    return BIOMES[this.biomeIndex];
  }

  /** Profondità globale: lo strato nel bioma più un salto per ogni bioma superato. Guida difficoltà e rarità. */
  get depth(): number {
    return this.node.layer + this.biomeIndex * DEPTH_PER_BIOME + this.loop * LOOP_DEPTH;
  }

  /** Seed delle mappe: ogni giro dell'endless ha mappe nuove. */
  private get mapSeed(): string {
    return this.loop > 0 ? `${this.seed}:${this.loop}` : this.seed;
  }

  /**
   * Da capo: dopo il Silenzio la run ricomincia dalla Navata con la stessa build,
   * più in profondità e con altri gradi di Contrappunto scelti dal seed.
   */
  startLoop(): void {
    if (this.phase !== 'victory') return;
    this.loop++;
    this.heat = clampHeat(randomHeat(new Rng(hashString(`${this.seed}::giro${this.loop}`)), LOOP_HEAT, this.heat));
    this.heatLevel = heatLevel(this.heat);
    this.rules = sanitizeRules(applyHeat(this.startRules, this.heat));
    rebuildSources(this);
    this.phase = 'room';
    this.overTicks = 0;
    this.victoryTimer = 0;
    this.boss = null;
    this.biomeIndex = 0;
    this.map = generateMap(this.mapSeed, this.biome);
    this.offerLog.push(`loop:${this.loop}`);
    healPlayer(this, Math.round(this.player.maxHp * 0.5), true);
    this.enterNode(this.map.layers[0][0]);
    this.emit({ type: 'biome', biome: this.biome.id });
  }

  /** Passa al bioma successivo: nuova mappa (dal seed), stessa build. */
  advanceBiome(): void {
    if (this.biomeIndex >= BIOMES.length - 1) return;
    this.biomeIndex++;
    this.map = generateMap(this.mapSeed, this.biome);
    this.offerLog.push(`biome:${this.biome.id}`);
    // Un respiro tra un bioma e l'altro.
    healPlayer(this, Math.round(this.player.maxHp * 0.4), true);
    this.enterNode(this.map.layers[0][0]);
    this.emit({ type: 'biome', biome: this.biome.id });
  }

  emit(e: SimEvent): void {
    this.events.push(e);
  }

  setVoiceCount(n: number): void {
    const count = Math.max(0, Math.min(MAX_VOICES, n));
    while (this.voices.length < count) this.voices.push(createVoice(this.voices.length));
    this.voices.length = count;
  }

  /** Ricalcola le statistiche (dopo un cambio di inventario o del pannello di tuning). */
  refreshStats(): void {
    this.stats = computeStats(this.sources, this.baseVoices, this.timbri);
    this.stats.maxHp = Math.max(10, Math.round((this.stats.maxHp + this.maxHpBonus) * this.rules.maxHp));
    const p = this.player;
    const delta = this.stats.maxHp - p.maxHp;
    p.maxHp = this.stats.maxHp;
    if (delta > 0) p.hp += delta;
    p.hp = Math.min(p.hp, p.maxHp);
    this.setVoiceCount(this.stats.voices + this.extraVoices);
  }

  hasBuff(kind: BuffKind): boolean {
    for (const b of this.buffs) if (b.kind === kind) return true;
    return false;
  }

  setPartitura(id: string): void {
    this.partitura = id;
    this.emit({ type: 'pickup', x: this.player.x, y: this.player.y, kind: 'score', relic: id, value: 0 });
  }

  /** Usa la Partitura se il Fiato basta. */
  usePartitura(): void {
    const id = this.partitura;
    if (!id || this.phase !== 'room') return;
    const def = PARTITURA_BY_ID[id];
    const cost = def.cost * this.stats.partituraCost;
    const p = this.player;
    if (p.fiato < cost) {
      this.emit({ type: 'denied', x: p.x, y: p.y - 10 });
      return;
    }
    p.fiato -= cost;
    if (this.flags.has('fiatoRefund')) p.fiato = Math.min(100, p.fiato + cost * 0.3);
    if (def.effects) runEffects(this, def.effects, { x: p.x, y: p.y, target: null, src: -1, depth: 0 }, 1);
    if (def.invulnBeats) p.invuln = Math.max(p.invuln, def.invulnBeats * T.beatTicks);
    if (def.buff) {
      const kind = def.buff.kind;
      this.buffs = this.buffs.filter((b) => b.kind !== kind);
      this.buffs.push({ kind, t: def.buff.beats * T.beatTicks });
      if (kind === 'voice') {
        this.extraVoices = 1;
        this.setVoiceCount(this.stats.voices + 1);
      }
    }
    this.emit({ type: 'partitura', id, x: p.x, y: p.y });
  }

  private updateBuffs(): void {
    if (this.buffs.length === 0) return;
    const ended: BuffKind[] = [];
    this.buffs = this.buffs.filter((b) => {
      if (--b.t > 0) return true;
      ended.push(b.kind);
      return false;
    });
    if (ended.includes('voice')) {
      this.extraVoices = 0;
      this.setVoiceCount(this.stats.voices);
    }
  }

  step(inp: InputFrame): void {
    const p = this.player;
    if (this.phase === 'choice') {
      if (inp.choose >= 0) this.makeChoice(inp.choose);
      this.snapInterp();
      return;
    }
    if (this.phase === 'event') {
      if (inp.choose >= 0) this.makeEventChoice(inp.choose);
      this.snapInterp();
      return;
    }
    // I buffer si riempiono anche durante l'hitstop: nessun input va perso.
    if (inp.attackPressed) p.bufAttack = T.bufferTicks;
    if (inp.dashPressed) p.bufDash = T.bufferTicks;
    if (inp.specialPressed) p.bufSpecial = T.bufferTicks;

    if (this.phase === 'dead' || this.phase === 'victory') {
      this.overTicks++;
      this.snapInterp();
      return;
    }
    if (this.hitstop > 0) {
      this.hitstop--;
      this.snapInterp();
      return;
    }

    this.tick++;
    const half = T.beatTicks >> 1;
    const phase = this.tick % T.beatTicks;
    if (phase === 0) {
      this.emit({ type: 'beat', n: this.tick / T.beatTicks, half: false });
      if (!this.cleared || this.mode === 'sandbox') fire(this, 'beat', { x: p.x, y: p.y, target: null, src: -1, depth: 0 });
    } else if (phase === half) {
      this.emit({ type: 'beat', n: Math.floor(this.tick / T.beatTicks), half: true });
    }

    for (const b of this.bells) if (b.ring > 0) b.ring--;
    if (inp.partituraPressed) this.usePartitura();
    this.updateBuffs();
    updatePlayer(this, inp);
    this.rec.write(this.tick, p);
    updateVoices(this);
    // Il silenzio: per qualche tick i nemici, i loro colpi e l'ambiente restano immobili.
    const frozen = this.freeze > 0;
    if (frozen) this.freeze--;
    if (!frozen) updateEnemies(this);
    if (this.tick % 20 === 0) this.soakInPools();
    tickStatuses(this);
    if (!frozen) {
      this.updateProjectiles();
      updateHazards(this);
      updateWaves(this);
    }
    updateDelayed(this);
    updateOrgans(this);
    updateChimes(this);
    updatePits(this);
    this.updateCountdown();
    if (this.delayedTolls.length > 0 && this.delayedTolls[0] <= this.tick) {
      this.delayedTolls.shift();
      addToll(this, CENTER.x, CENTER.y, tollDamage(this));
    }
    this.updateZones();
    if (this.flags.has('poolHeal') && this.tick % 60 === 0 && this.inPool(p.x, p.y)) healPlayer(this, 1);
    this.updateSpawns();
    if (inp.interactPressed) this.interact();
    this.updatePickups();
    this.cleanup();
    if (this.mode === 'run') {
      this.updateRoom();
      this.checkDoors();
    }
    if (this.biomeTimer > 0 && --this.biomeTimer === 0 && this.phase === 'room') this.advanceBiome();
    if (this.finalTimer > 0 && --this.finalTimer === 0 && this.phase === 'room') {
      // Il Silenzio tace, e da dentro il silenzio risponde la prima nota.
      this.cleared = false;
      this.offerLog.push('prima_voce');
      this.spawnBoss('prima_voce');
      if (this.boss) this.emit({ type: 'bossPhase', phase: 0, x: this.boss.x, y: this.boss.y, banner: 'banner.primavoce' });
    }
    if (this.victoryTimer > 0 && --this.victoryTimer === 0 && this.phase === 'room') {
      if (this.firstWinTicks === null) this.firstWinTicks = this.tick;
      this.phase = 'victory';
      this.emit({ type: 'victory' });
    }
  }

  /** Durante hitstop, scelte e fine run l'interpolazione deve restare ferma. */
  private snapInterp(): void {
    const p = this.player;
    p.px = p.x;
    p.py = p.y;
    for (const e of this.enemies) {
      e.px = e.x;
      e.py = e.y;
    }
    for (const pr of this.projectiles) {
      pr.px = pr.x;
      pr.py = pr.y;
    }
    for (const v of this.voices) {
      v.px = v.x;
      v.py = v.y;
    }
  }

  // ─── Stanze ─────────────────────────────────────────────────────────────

  private applyLayout(template: string, mirror: boolean): void {
    const l = buildLayout(template, mirror);
    this.obstacles = l.obstacles;
    this.organs = l.organs;
    this.silences = l.silences;
    this.chimes = l.chimes;
    this.tolls = [];
    this.pits = [];
    this.delayedTolls = [];
    primeChimes(this);
    this.layoutCrumble = l.crumble;
    this.layoutCountdown = l.countdown;
    primeOrgans(this);
    this.pools = l.pools;
    this.currents = l.currents;
    this.waveEvery = l.waveEvery;
    this.waveTimer = Math.round(l.waveEvery * 0.6);
    this.rewardPos = this.freeSpot(l.reward.x, l.reward.y);
    this.flooded = false;
    this.layoutVersion++;
  }

  /** Il punto libero più vicino a (x, y), fuori dalle colonne. */
  private freeSpot(x: number, y: number): { x: number; y: number } {
    for (let r = 0; r < 120; r += 8) {
      for (let k = 0; k < 8; k++) {
        const a = (k / 8) * Math.PI * 2;
        const px = x + Math.cos(a) * r;
        const py = y + Math.sin(a) * r;
        if (!this.obstacles.some((o) => Math.hypot(px - o.x, py - o.y) < o.r + 12)) return { x: px, y: py };
        if (r === 0) break;
      }
    }
    return { x, y };
  }

  /** Fotografia della run adesso, prima di entrare in `node`. */
  private makeCheckpoint(node: MapNode): RunCheckpoint {
    const p = this.player;
    const rng = {} as RunCheckpoint['rng'];
    for (const k of Object.keys(this.rng) as (keyof RngStreams)[]) rng[k] = this.rng[k].getState();
    const player = {} as RunCheckpoint['player'];
    for (const k of PLAYER_KEEP) player[k] = p[k];
    return {
      v: 1, node: node.id, biomeIndex: this.biomeIndex, loop: this.loop, tick: this.tick, path: this.path.slice(), rng, player,
      relics: this.relics.slice(), boons: this.boons.map((b) => ({ ...b })), counters: this.sources.map((src) => src.counters.slice()),
      notes: this.notes, partitura: this.partitura, maxHpBonus: this.maxHpBonus, nextId: this.nextId,
      kills: this.kills, chords: this.chords, roomsCleared: this.roomsCleared, heat: { ...this.heat },
      seenEnemies: [...this.seenEnemies], seenEvents: [...this.seenEvents], boonsTaken: [...this.boonsTaken],
      bossesKilled: this.bossesKilled.slice(), minibossesKilled: this.minibossesKilled.slice(), lastDamageBy: this.lastDamageBy,
      offerLog: this.offerLog.slice(), firstWinTicks: this.firstWinTicks, trueEnding: this.trueEnding,
      biomeTimer: this.biomeTimer, finalTimer: this.finalTimer, victoryTimer: this.victoryTimer,
    };
  }

  /**
   * Riprende una run salvata: il mondo va creato con la stessa configurazione (seed, personaggio, Strumento,
   * Contrappunto, sblocchi), poi si rimette lo stato della run e si rientra nella stanza dall'ingresso.
   */
  restore(cp: RunCheckpoint): void {
    if (cp.v !== 1 || this.mode !== 'run') throw new Error('checkpoint non valido');
    this.events.length = 0;
    this.loop = cp.loop;
    this.biomeIndex = cp.biomeIndex;
    this.map = generateMap(this.mapSeed, this.biome);
    const node = this.map.nodes.find((n) => n.id === cp.node);
    if (!node) throw new Error('stanza del salvataggio non trovata');
    this.tick = cp.tick;
    this.path = cp.path.slice();
    for (const k of Object.keys(this.rng) as (keyof RngStreams)[]) this.rng[k].setState(cp.rng[k]);
    this.heat = clampHeat(cp.heat);
    this.heatLevel = heatLevel(this.heat);
    this.rules = sanitizeRules(applyHeat(this.startRules, this.heat));
    this.relics = cp.relics.slice();
    this.boons = cp.boons.map((b) => ({ ...b }));
    this.maxHpBonus = cp.maxHpBonus;
    this.partitura = cp.partitura;
    this.buffs = [];
    this.extraVoices = 0;
    rebuildSources(this);
    if (cp.counters.length === this.sources.length) this.sources.forEach((src, i) => (src.counters = cp.counters[i].slice()));
    const p = this.player as unknown as Record<string, number | boolean>;
    for (const k of PLAYER_KEEP) p[k] = cp.player[k];
    this.notes = cp.notes;
    this.nextId = cp.nextId;
    this.kills = cp.kills;
    this.chords = cp.chords;
    this.roomsCleared = cp.roomsCleared;
    this.seenEnemies = new Set(cp.seenEnemies);
    this.seenEvents = new Set(cp.seenEvents);
    this.boonsTaken = new Set(cp.boonsTaken);
    this.bossesKilled = cp.bossesKilled.slice();
    this.minibossesKilled = cp.minibossesKilled.slice();
    this.lastDamageBy = cp.lastDamageBy;
    this.offerLog = cp.offerLog.slice();
    this.firstWinTicks = cp.firstWinTicks;
    this.trueEnding = cp.trueEnding;
    this.biomeTimer = cp.biomeTimer;
    this.finalTimer = cp.finalTimer;
    this.victoryTimer = cp.victoryTimer;
    this.phase = 'room';
    this.overTicks = 0;
    this.choice = null;
    this.enterNode(node);
  }

  enterNode(node: MapNode): void {
    if (this.mode === 'run') this.checkpoint = this.makeCheckpoint(node);
    // Stanze attraversate nel bioma (mappa della pausa): si riparte dall'ingresso di ogni bioma.
    if (node.layer === 0) this.path = [];
    this.path.push(node.id);
    this.node = node;
    this.roomRng = new Rng(node.seed);
    this.lootRng = new Rng((node.seed ^ 0x5bd1e995) >>> 0);
    this.enemies.length = 0;
    this.projectiles.length = 0;
    this.spawns.length = 0;
    this.pickups.length = 0;
    this.hazards.length = 0;
    this.waves.length = 0;
    this.delayed = [];
    this.pedestals = [];
    this.fountain = null;
    this.boss = null;
    this.bells = [];
    this.zones = [];
    this.freeze = 0;
    this.event = null;
    this.altar = null;
    this.fightReward = null;
    this.crack = null;
    if (this.extraVoices > 0) {
      this.extraVoices = 0;
      this.setVoiceCount(this.stats.voices);
    }
    this.buffs = [];
    this.applyLayout(node.template, node.mirror);

    const p = this.player;
    p.x = p.px = ENTRY.x;
    p.y = p.py = ENTRY.y;
    p.vx = p.vy = 0;
    p.state = 'free';
    p.ws = createWeaponState();
    p.invuln = 30;
    p.dashCd = 0;
    this.rec.reset(this.tick + 1);
    for (const v of this.voices) {
      v.active = false;
      v.stolenBy = 0;
      v.muted = false;
    }

    const next = this.map.layers[node.layer + 1];
    this.doors = next ? next.map((n, i) => ({ x: CENTER.x + (i - (next.length - 1) / 2) * 80, nodeId: n.id })) : [];

    this.cleared = false;
    this.countdown = this.countdownMax = 0;
    this.roomWaves = [];
    this.roomWaveIdx = 0;
    this.roomWaveTimer = 0;
    this.rerolls = 0;
    this.roomKills = 0;
    this.roomChords = 0;
    if (this.flags.has('fiatoRoomFill')) p.fiato = 100;
    switch (node.kind) {
      case 'start':
      case 'combat':
        if (this.layoutCrumble > 0) schedulePits(this, this.layoutCrumble, 240, 200);
        if (this.layoutCountdown > 0 && node.kind === 'combat') this.countdown = this.countdownMax = this.layoutCountdown * 60;
        if (this.rules.countdown > 0 && node.kind === 'combat') {
          const s = this.rules.countdown * 60;
          this.countdown = this.countdownMax = this.countdown > 0 ? Math.min(this.countdown, s) : s;
        }
        if (this.rules.silences > 0 && node.kind === 'combat') this.addRuleSilences(node.seed);
        this.roomWaves = planEnemyWaves(this.depth, this.roomRng, node.elite, this.biome.enemies, this.rules);
        if (node.secretId >= 0) {
          const side = this.roomRng.chance(0.5) ? -1 : 1;
          this.crack = { x: side < 0 ? ARENA.x0 : ARENA.x1, y: this.roomRng.range(70, 210), side, open: false };
        }
        break;
      case 'event':
        if (node.event) this.seenEvents.add(node.event);
        this.event = EVENT_BY_ID[node.event ?? ''] ?? null;
        this.altar = { x: this.rewardPos.x, y: this.rewardPos.y, used: false };
        this.cleared = true;
        break;
      case 'secret':
        this.cleared = true;
        this.spawnReward();
        break;
      case 'shop':
        this.setupShop();
        if (node.fountain) this.fountain = { x: CENTER.x, y: 188, used: false };
        this.cleared = true;
        break;
      case 'fountain':
        this.fountain = { x: CENTER.x, y: 130, used: false };
        this.cleared = true;
        break;
      case 'boss':
        this.spawnBoss(node.boss ?? this.biome.bosses[0]);
        break;
      case 'miniboss':
        this.spawnBoss(node.boss ?? this.biome.minibosses[0]);
        break;
    }
    this.offerLog.push(`room:${this.biome.id}:${node.id}:${node.kind}:${node.reward}`);
    // Il Campanaro apre ogni stanza di combattimento con un rintocco che ferisce solo i nemici.
    const toll = this.charDef.roomToll;
    if (toll && (node.kind === 'start' || node.kind === 'combat' || node.kind === 'miniboss' || node.kind === 'boss')) {
      addToll(this, p.x, p.y, Math.round(toll * (1 + 0.1 * this.depth)), undefined, true);
    }
    this.emit({ type: 'roomEnter', node: node.id, layer: node.layer, kind: node.kind });
    // Porta maledetta: una Dissonanza all'ingresso, in cambio di una ricompensa doppia.
    if (node.cursed) {
      const d = pickDissonance(this, this.lootRng);
      if (d) {
        this.offerLog.push(`curse:${d}`);
        this.addRelic(d, p.x, p.y - 20);
      }
    }
    fire(this, 'roomEnter', { x: p.x, y: p.y, target: null, src: -1, depth: 0 });
  }

  /** Silenzio crescente: zone intermittenti sparse nella stanza (da uno stream proprio, non sposta le ondate). */
  private addRuleSilences(seed: number): void {
    const rng = new Rng((seed ^ 0x51e7c0de) >>> 0);
    for (let i = 0; i < this.rules.silences; i++) {
      const pt = this.randomSpawnPoint(rng);
      this.silences.push({ x: pt.x, y: pt.y, r: 38, period: 3, offset: i * 3, from: this.tick + 120, until: Infinity });
    }
  }

  private spawnBoss(id: string): void {
    const def = BOSSES[id];
    const e = createEnemy(this, def.enemy, CENTER.x, 92, 0);
    // Un boss incontrato in un bioma più avanzato del suo è più resistente.
    const home = BIOMES.findIndex((b) => b.id === def.biome);
    e.maxHp = e.hp = Math.round(e.hp * (1 + 0.35 * Math.max(0, this.biomeIndex - home)) * (1 + LOOP_BOSS_HP * this.loop));
    e.boss = createBossState(id);
    this.enemies.push(e);
    this.boss = e;
    this.emit({ type: 'spawn', x: e.x, y: e.y });
  }

  private randomSpawnPoint(rng: Rng): { x: number; y: number } {
    let x = CENTER.x;
    let y = 60;
    for (let tries = 0; tries < 30; tries++) {
      x = rng.range(ARENA.x0 + 14, ARENA.x1 - 14);
      y = rng.range(ARENA.y0 + 14, ARENA.y1 - 14);
      if (Math.hypot(x - this.player.x, y - this.player.y) < 90) continue;
      if (this.obstacles.some((ob) => Math.hypot(x - ob.x, y - ob.y) < ob.r + 12)) continue;
      break;
    }
    return { x, y };
  }

  private spawnEnemyWave(entries: WaveEntry[]): void {
    entries.forEach((en, i) => {
      const pt = this.randomSpawnPoint(this.roomRng);
      this.spawns.push({ def: en.def, x: pt.x, y: pt.y, t: 40 + i * 4, depth: this.depth, parentId: 0, elite: en.elite, hpMul: 1 });
    });
    this.roomWaveTimer = 0;
  }

  private updateRoom(): void {
    if (this.cleared || this.stress || this.node.kind === 'boss') return;
    let alive = 0;
    let aliveMain = 0;
    for (const e of this.enemies) {
      if (e.dead) continue;
      alive++;
      if (!e.summoned) aliveMain++;
    }
    this.roomWaveTimer++;
    if (this.roomWaveIdx < this.roomWaves.length) {
      const first = this.roomWaveIdx === 0;
      const ready = first
        ? this.roomWaveTimer >= 30
        : this.spawns.length === 0 && (aliveMain <= DIFFICULTY.nextWaveAlive || this.roomWaveTimer > DIFFICULTY.nextWaveTicks);
      if (ready) this.spawnEnemyWave(this.roomWaves[this.roomWaveIdx++]);
      return;
    }
    if (alive === 0 && this.spawns.length === 0) this.clearRoom();
  }

  /** Stanze a conto alla rovescia: allo scadere tre rintocchi dal centro e niente premio in più. */
  private updateCountdown(): void {
    if (this.countdown <= 0 || this.cleared || this.phase !== 'room') return;
    if (--this.countdown > 0) return;
    this.emit({ type: 'countdown', win: false });
    for (let i = 0; i < 3; i++) this.delayedTolls.push(this.tick + i * 40);
  }

  private clearRoom(): void {
    if (this.countdown > 0) {
      // Pulita in tempo: un mucchio di Note in più accanto alla ricompensa.
      const first = this.rewardPos;
      this.rewardPos = this.freeSpot(first.x - 34, first.y);
      this.addPickup('pile', Math.round((ECONOMY.rewardNotesBase + ECONOMY.rewardNotesPerLayer * this.depth) * 1.5));
      this.rewardPos = first;
      this.offerLog.push('countdown');
      this.emit({ type: 'countdown', win: true });
    }
    this.countdown = 0;
    this.cleared = true;
    this.roomsCleared++;
    clearHazards(this);
    clearWaves(this);
    for (const pr of this.projectiles) if (!pr.friendly) pr.dead = true;
    this.emit({ type: 'roomClear', x: this.rewardPos.x, y: this.rewardPos.y });
    fire(this, 'roomClear', { x: this.player.x, y: this.player.y, target: null, src: -1, depth: 0 });
    for (const f of applyFusions(this)) {
      this.offerLog.push(`fusion:${f.into}`);
      this.emit({ type: 'fusion', into: f.into, from: f.from });
    }
    this.spawnReward();
    if (this.fightReward) {
      applyOutcomes(this, this.fightReward);
      this.fightReward = null;
    }
    if (this.node.cursed) {
      const first = this.rewardPos;
      this.rewardPos = this.freeSpot(first.x + 30, first.y);
      this.spawnReward();
      this.rewardPos = first;
    }
  }

  private addPickup(kind: Pickup['kind'], value: number, relic: string | null = null, timbro: TimbroId | null = null): void {
    if (kind === 'pile') value = Math.max(1, Math.round(value * this.rules.notes));
    this.pickups.push({ kind, x: this.rewardPos.x, y: this.rewardPos.y, vx: 0, vy: 0, value, relic, timbro, t: 0, dead: false });
  }

  private spawnReward(): void {
    const node = this.node;
    // Stanze élite e segrete: reliquie almeno rare e il doppio di Note e cure.
    const better = node.elite || node.kind === 'secret' || node.kind === 'miniboss';
    const mult = better ? 2 : 1;
    if (node.kind === 'secret') {
      const first = this.rewardPos;
      this.rewardPos = this.freeSpot(first.x + 34, first.y);
      this.addPickup('pile', ECONOMY.rewardNotesBase + ECONOMY.rewardNotesPerLayer * this.depth);
      this.rewardPos = first;
    }
    switch (node.reward) {
      case 'relic': {
        const unique = node.kind === 'secret' && this.lootRng.chance(0.3) ? this.pickUnique() : null;
        const id = unique ?? pickRelic(this, this.lootRng, [], better ? (this.lootRng.chance(0.2) ? 'legendary' : 'rare') : undefined);
        if (id) {
          this.addPickup('relic', 0, id);
          this.offerLog.push(`relic:${id}`);
        } else {
          this.addPickup('pile', ECONOMY.rewardNotesBase);
          this.offerLog.push('pile');
        }
        break;
      }
      case 'boon':
        this.addPickup('boon', better ? 1 : 0, null, node.timbro ?? 'ottoni');
        this.offerLog.push(`boon:${node.timbro}`);
        break;
      case 'notes': {
        const v = (ECONOMY.rewardNotesBase + ECONOMY.rewardNotesPerLayer * this.depth) * mult;
        this.addPickup('pile', v);
        this.offerLog.push(`pile:${v}`);
        break;
      }
      case 'heal':
        this.addPickup('heal', ECONOMY.rewardHeal * mult);
        this.offerLog.push('heal');
        break;
      case 'partitura': {
        const id = pickPartitura(this);
        this.addPickup('score', 0, id);
        this.offerLog.push(`partitura:${id}`);
        break;
      }
      case 'none':
        break;
    }
  }

  // ─── Negozio, fonte, scelte ─────────────────────────────────────────────

  private relicPedestal(x: number, y: number, exclude: string[]): Pedestal {
    const id = pickRelic(this, this.lootRng, exclude);
    if (!id) return { kind: 'heal', x, y, relic: null, timbro: null, price: this.price(ECONOMY.healPrice), sold: false };
    return { kind: 'relic', x, y, relic: id, timbro: null, price: this.price(ECONOMY.relicPrice[RELIC_BY_ID[id].rarity as 'common' | 'rare' | 'legendary']), sold: false };
  }

  private setupShop(): void {
    const y = this.node.fountain ? 112 : 130;
    const xs = [130, 185, 240, 295, 350];
    const a = this.relicPedestal(xs[0], y, []);
    const b = this.relicPedestal(xs[1], y, a.relic ? [a.relic] : []);
    const timbro = this.lootRng.pick(TIMBRO_IDS);
    this.pedestals = [
      a,
      b,
      { kind: 'boon', x: xs[2], y, relic: null, timbro, price: this.price(ECONOMY.boonPrice), sold: false },
      { kind: 'heal', x: xs[3], y, relic: null, timbro: null, price: this.price(ECONOMY.healPrice), sold: false },
      { kind: 'reroll', x: xs[4], y, relic: null, timbro: null, price: this.price(ECONOMY.rerollBase), sold: false },
    ];
    this.logShop();
  }

  /** Prezzo scontato (Moneta forata, Cassa vuota). */
  private price(base: number): number {
    return Math.max(1, Math.round(base * this.stats.shopPrice * this.rules.prices));
  }

  private logShop(): void {
    this.offerLog.push(`shop:${this.pedestals.map((p) => `${p.kind}=${p.relic ?? p.timbro ?? ''}@${p.price}`).join(',')}`);
  }

  private reroll(): void {
    this.rerolls++;
    const owned = this.pedestals.filter((p) => p.relic && !p.sold).map((p) => p.relic!);
    for (const ped of this.pedestals) {
      if (ped.sold) continue;
      if (ped.kind === 'relic') {
        const fresh = this.relicPedestal(ped.x, ped.y, owned);
        ped.kind = fresh.kind;
        ped.relic = fresh.relic;
        ped.price = fresh.price;
        if (fresh.relic) owned.push(fresh.relic);
      } else if (ped.kind === 'boon') {
        ped.timbro = this.lootRng.pick(TIMBRO_IDS);
      } else if (ped.kind === 'reroll') {
        ped.price = this.price(ECONOMY.rerollBase + ECONOMY.rerollStep * this.rerolls);
      }
    }
    this.logShop();
  }

  /** Personaggio del Sagrato abbastanza vicino per parlarci (o null). */
  nearNpc(): string | null {
    const p = this.player;
    let best: string | null = null;
    let bd = 26;
    for (const n of HUB_NPCS) {
      const d = Math.hypot(p.x - n.x, p.y - n.y);
      if (d < bd) {
        bd = d;
        best = n.id;
      }
    }
    return best;
  }

  /** La Corifea è sul Portale del Sagrato. */
  nearPortal(): boolean {
    return Math.hypot(this.player.x - HUB_PORTAL.x, this.player.y - HUB_PORTAL.y) < 24;
  }

  private interact(): void {
    const p = this.player;
    if (this.mode === 'hub') {
      const npc = this.nearNpc();
      if (npc) this.emit({ type: 'talk', npc });
      else if (this.nearPortal()) this.emit({ type: 'hubPortal' });
      return;
    }
    const al = this.altar;
    if (al && !al.used && this.event && Math.hypot(p.x - al.x, p.y - al.y) < 22) {
      al.used = true;
      this.phase = 'event';
      this.emit({ type: 'eventOpen' });
      return;
    }
    const c = this.crack;
    if (c && !c.open && this.cleared && Math.abs(p.x - c.x) < 22 && Math.abs(p.y - c.y) < 18) {
      c.open = true;
      this.offerLog.push('secret');
      this.emit({ type: 'secretOpen', x: c.x, y: c.y });
      return;
    }
    for (const ped of this.pedestals) {
      if (ped.sold || Math.hypot(p.x - ped.x, p.y - ped.y) > 16) continue;
      if (this.notes < ped.price) {
        this.emit({ type: 'denied', x: ped.x, y: ped.y });
        return;
      }
      this.notes -= ped.price;
      this.emit({ type: 'buy', x: ped.x, y: ped.y, kind: ped.kind });
      if (ped.kind === 'reroll') {
        this.reroll();
        return;
      }
      ped.sold = true;
      if (ped.kind === 'relic' && ped.relic) this.addRelic(ped.relic, ped.x, ped.y);
      else if (ped.kind === 'boon' && ped.timbro) this.openChoice(ped.timbro);
      else if (ped.kind === 'heal') healPlayer(this, ECONOMY.healAmount);
      return;
    }
    const f = this.fountain;
    if (f && !f.used && Math.hypot(p.x - f.x, p.y - f.y) < 22) {
      f.used = true;
      this.emit({ type: 'fountain', x: f.x, y: f.y });
      healPlayer(this, p.maxHp * ECONOMY.fountainHealFraction, true);
    }
  }

  addRelic(id: string, x = this.player.x, y = this.player.y): void {
    this.relics.push(id);
    rebuildSources(this);
    this.emit({ type: 'pickup', x, y, kind: 'relic', relic: id, value: 0 });
  }

  /** Apre la scelta di un dono. `bump` alza la rarità delle opzioni (stanze élite, eventi). */
  openChoice(timbro: TimbroId, bump = 0): void {
    const tiers: BoonRarity[] = ['common', 'rare', 'epic'];
    const options = boonOptions(this, timbro, this.lootRng).map((o) =>
      bump > 0 && o.rarity !== 'duo' ? { ...o, rarity: tiers[Math.min(2, tiers.indexOf(o.rarity) + bump)] } : o,
    );
    this.offerLog.push(`choice:${options.map((o) => `${o.id}/${o.rarity}/${o.level}`).join(',')}`);
    if (options.length === 0) {
      addNotes(this, 40);
      return;
    }
    this.choice = { timbro, options };
    this.phase = 'choice';
    this.emit({ type: 'choiceOpen' });
  }

  private makeEventChoice(i: number): void {
    const ev = this.event;
    if (!ev) return;
    const opt = ev.options[i];
    if (!opt || !eventOptionValid(this, opt)) return;
    this.phase = 'room';
    this.offerLog.push(`event:${ev.id}:${opt.id}`);
    payCost(this, opt);
    applyOutcomes(this, opt.outcomes);
    this.emit({ type: 'eventDone', id: ev.id, option: opt.id });
  }

  private makeChoice(i: number): void {
    const c = this.choice;
    if (!c) return;
    const opt = c.options[Math.max(0, Math.min(c.options.length - 1, i))];
    applyBoon(this, opt);
    this.choice = null;
    this.phase = 'room';
    this.emit({ type: 'choiceMade', boon: opt.id });
  }

  private updatePickups(): void {
    const p = this.player;
    for (const pk of this.pickups) {
      if (pk.dead) continue;
      pk.t++;
      // Un oggetto caduto in una buca aperta torna sul bordo: niente premi irraggiungibili.
      if (this.pits.length > 0) pushOutOfPits(this, pk, 6);
      const dx = p.x - pk.x;
      const dy = p.y - pk.y;
      const d = Math.hypot(dx, dy) || 1;
      if (pk.kind === 'note') {
        if ((this.cleared && pk.t > 20) || d < 46) {
          const sp = 230;
          pk.vx = (dx / d) * sp;
          pk.vy = (dy / d) * sp;
        } else {
          pk.vx *= 0.9;
          pk.vy *= 0.9;
        }
        pk.x += pk.vx / 60;
        pk.y += pk.vy / 60;
        if (d < 7) {
          pk.dead = true;
          addNotes(this, pk.value);
          this.emit({ type: 'pickup', x: pk.x, y: pk.y, kind: 'note', relic: null, value: pk.value });
        }
        continue;
      }
      if (pk.t < 20 || d > 11) continue;
      pk.dead = true;
      switch (pk.kind) {
        case 'relic':
          if (pk.relic) this.addRelic(pk.relic, pk.x, pk.y);
          break;
        case 'boon':
          this.emit({ type: 'pickup', x: pk.x, y: pk.y, kind: 'boon', relic: null, value: 0 });
          this.openChoice(pk.timbro ?? 'ottoni', pk.value);
          break;
        case 'score':
          if (pk.relic) this.setPartitura(pk.relic);
          break;
        case 'heal':
          this.emit({ type: 'pickup', x: pk.x, y: pk.y, kind: 'heal', relic: null, value: pk.value });
          healPlayer(this, pk.value);
          break;
        case 'pile':
          addNotes(this, pk.value);
          this.emit({ type: 'pickup', x: pk.x, y: pk.y, kind: 'pile', relic: null, value: pk.value });
          break;
      }
    }
  }

  private checkDoors(): void {
    if (!this.cleared || this.phase !== 'room') return;
    const p = this.player;
    const c = this.crack;
    if (c && c.open && Math.abs(p.x - c.x) < PLAYER_R + 4 && Math.abs(p.y - c.y) < 12) {
      this.enterNode(this.map.nodes[this.node.secretId]);
      return;
    }
    if (p.y > ARENA.y0 + PLAYER_R + 1.5) return;
    for (const d of this.doors) {
      if (Math.abs(p.x - d.x) < 12) {
        this.enterNode(this.map.nodes[d.nodeId]);
        return;
      }
    }
  }

  /** Chiamata alla morte del boss: si chiude la stanza e, dopo un istante, si passa al bioma successivo o la run è vinta. */
  onBossDeath(boss: Enemy): void {
    for (const e of this.enemies) if (e !== boss) e.dead = true;
    for (const pr of this.projectiles) if (!pr.friendly) pr.dead = true;
    this.spawns.length = 0;
    clearHazards(this);
    clearWaves(this);
    // Mini-boss: la stanza si chiude come le altre (ricompensa compresa) al prossimo aggiornamento.
    if (boss.boss) (BOSSES[boss.boss.id].mini ? this.minibossesKilled : this.bossesKilled).push(boss.boss.id);
    if (boss.boss && BOSSES[boss.boss.id].mini) return;
    // Il boss di un bioma lascia una reliquia unica.
    if (!this.biome.final) {
      const u = this.pickUnique();
      if (u) {
        this.offerLog.push(`unique:${u}`);
        this.addRelic(u, boss.x, boss.y);
      }
    }
    this.waveEvery = 0;
    this.cleared = true;
    this.roomsCleared++;
    if (this.biome.final) {
      if (boss.boss?.id === 'silenzio' && this.trueFinal && this.loop === 0) this.finalTimer = 170;
      else {
        if (boss.boss?.id === 'prima_voce') this.trueEnding = true;
        this.victoryTimer = 110;
      }
    } else this.biomeTimer = 150;
  }

  /** Una reliquia unica non ancora posseduta (dallo stream del bottino). */
  private pickUnique(): string | null {
    const avail = UNIQUE_RELICS.filter((r) => !this.relics.includes(r.id));
    return avail.length > 0 ? this.lootRng.pick(avail).id : null;
  }

  private inPool(x: number, y: number): boolean {
    for (const pool of this.pools) {
      const nx = (x - pool.x) / pool.rx;
      const ny = (y - pool.y) / pool.ry;
      if (nx * nx + ny * ny <= 1) return true;
    }
    return false;
  }

  /** Zone persistenti: feriscono a intervalli chi ci resta dentro. */
  private updateZones(): void {
    if (this.zones.length === 0) return;
    const list = this.zones;
    this.zones = [];
    for (const z of list) {
      z.t++;
      if (z.t % z.every === 0) {
        for (const e of this.enemies) {
          if (e.dead || e.under) continue;
          if (Math.hypot(e.x - z.x, e.y - z.y) > z.r + e.def.radius) continue;
          hitEnemy(this, e, { amount: z.damage, src: z.src, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth: z.depth });
          if (z.status && !e.dead) applyStatus(this, e, z.status, z.stacks, z.src, z.depth);
        }
      }
      if (z.t < z.dur) this.zones.push(z);
    }
  }

  /** I nemici dentro una pozza si bagnano. */
  private soakInPools(): void {
    if (this.pools.length === 0) return;
    for (const e of this.enemies) {
      if (e.dead || e.under) continue;
      for (const pool of this.pools) {
        const nx = (e.x - pool.x) / pool.rx;
        const ny = (e.y - pool.y) / pool.ry;
        if (nx * nx + ny * ny <= 1) {
          if (e.status.wet.stacks > 0) e.status.wet.t = Math.max(e.status.wet.t, 120);
          else applyStatus(this, e, 'wet', 1, -1, 1);
          break;
        }
      }
    }
  }

  // ─── Proiettili e comparse ──────────────────────────────────────────────

  private updateProjectiles(): void {
    const p = this.player;
    for (const pr of this.projectiles) {
      if (pr.dead) continue;
      pr.px = pr.x;
      pr.py = pr.y;
      // Note che cercano: la velocità ruota verso il giocatore, poco per volta, finché dura la ricerca.
      if (pr.home && pr.homeT && pr.homeT > 0) {
        pr.homeT--;
        const want = Math.atan2(p.y - pr.y, p.x - pr.x);
        const cur = Math.atan2(pr.vy, pr.vx);
        let d = want - cur;
        while (d > Math.PI) d -= Math.PI * 2;
        while (d < -Math.PI) d += Math.PI * 2;
        const a = cur + Math.max(-pr.home, Math.min(pr.home, d));
        const sp = Math.hypot(pr.vx, pr.vy);
        pr.vx = Math.cos(a) * sp;
        pr.vy = Math.sin(a) * sp;
      }
      pr.x += pr.vx / 60;
      pr.y += pr.vy / 60;
      // La corrente devia i proiettili nemici (non i tuoi) ma non li spinge fuori: escono solo con la loro velocità.
      const c = pr.friendly ? null : currentAt(this, pr.x, pr.y);
      if (c) {
        pr.x = clamp(pr.x + (c.dx * c.strength) / 60, ARENA.x0 + pr.r + 0.5, ARENA.x1 - pr.r - 0.5);
        pr.y = clamp(pr.y + (c.dy * c.strength) / 60, ARENA.y0 + pr.r + 0.5, ARENA.y1 - pr.r - 0.5);
      }
      const outX = pr.x < ARENA.x0 + pr.r || pr.x > ARENA.x1 - pr.r;
      const outY = pr.y < ARENA.y0 + pr.r || pr.y > ARENA.y1 - pr.r;
      if (pr.bounce) {
        if (outX) pr.vx = -pr.vx;
        if (outY) pr.vy = -pr.vy;
        continue;
      }
      if (--pr.life <= 0 || outX || outY || this.obstacles.some((ob) => Math.hypot(pr.x - ob.x, pr.y - ob.y) < ob.r + pr.r)) {
        pr.dead = true;
        this.emit({ type: 'projHit', x: pr.x, y: pr.y, deflect: false, reflect: pr.friendly });
        continue;
      }
      if (pr.friendly) {
        for (const e of this.enemies) {
          if (e.dead || e.under || (pr.hitIds && pr.hitIds.has(e.id))) continue;
          if (Math.hypot(pr.x - e.x, pr.y - e.y) >= pr.r + e.def.radius) continue;
          const m = Math.hypot(pr.vx, pr.vy) || 1;
          const direct = pr.kind === 'weapon';
          hitEnemy(this, e, {
            amount: pr.damage, src: pr.src, dx: pr.vx / m, dy: pr.vy / m, knock: direct ? 90 : 120, hitstop: direct ? 2 : 1,
            heavy: pr.pierce > 0, combo: 0, kind: pr.kind, depth: direct ? 0 : 1,
          });
          if (pr.stick && !e.dead) e.stuck = Math.min(this.weapon.id === 'arco' ? this.weapon.stuckMax : 12, e.stuck + 1);
          if (pr.burst) {
            pr.burst = false;
            runEffects(this, [{ do: 'explode', radius: 34, damage: 18 }], { x: e.x, y: e.y, target: null, src: pr.src, depth: 0 }, 1);
          }
          if (pr.pierce > 0) {
            pr.pierce--;
            (pr.hitIds ??= new Set()).add(e.id);
            continue;
          }
          pr.dead = true;
          break;
        }
        continue;
      }
      // Salve d'organo non accordate: colpiscono anche i nemici.
      if (pr.kind === 'wave') {
        let struck = false;
        for (const e of this.enemies) {
          if (e.dead || e.under || Math.hypot(pr.x - e.x, pr.y - e.y) >= pr.r + e.def.radius) continue;
          const m = Math.hypot(pr.vx, pr.vy) || 1;
          hitEnemy(this, e, { amount: organEnemyDamage(this, pr.damage), src: -1, dx: pr.vx / m, dy: pr.vy / m, knock: 110, hitstop: 1, heavy: false, combo: 0, kind: 'wave', depth: 1 });
          struck = true;
          break;
        }
        if (struck) {
          pr.dead = true;
          continue;
        }
      }
      if (Math.hypot(pr.x - p.x, pr.y - p.y) < pr.r + PLAYER_R - 1) {
        const m = Math.hypot(pr.vx, pr.vy) || 1;
        const res = hurtPlayer(this, pr.damage, pr.vx / m, pr.vy / m);
        if (res === 2) {
          // Parata: il proiettile torna indietro come tuo.
          pr.vx = -pr.vx * 1.4;
          pr.vy = -pr.vy * 1.4;
          pr.friendly = true;
          pr.kind = 'reflect';
          pr.src = -1;
          pr.damage = Math.round(DIFFICULTY.reflectDamage * 1.5);
          pr.life = 150;
        } else if (res === 1) {
          pr.dead = true;
        }
      }
    }
  }

  private updateSpawns(): void {
    for (let i = this.spawns.length - 1; i >= 0; i--) {
      const s = this.spawns[i];
      if (--s.t > 0) continue;
      this.enemies.push(createEnemy(this, s.def, s.x, s.y, s.depth, s.parentId, s.elite, s.hpMul));
      this.emit({ type: 'spawn', x: s.x, y: s.y });
      this.spawns.splice(i, 1);
    }
  }

  private cleanup(): void {
    if (this.silences.length > 0 && this.tick % 30 === 0) this.silences = this.silences.filter((s) => s.until > this.tick);
    let n = 0;
    for (const e of this.enemies) if (!e.dead) this.enemies[n++] = e;
    this.enemies.length = n;
    n = 0;
    for (const pr of this.projectiles) if (!pr.dead) this.projectiles[n++] = pr;
    this.projectiles.length = n;
    n = 0;
    for (const pk of this.pickups) if (!pk.dead) this.pickups[n++] = pk;
    this.pickups.length = n;
  }

  // ─── Debug ──────────────────────────────────────────────────────────────

  /** Scenario di stress per il criterio di performance: 300 nemici e 1000 proiettili. */
  setStress(on: boolean): void {
    this.stress = on;
    this.enemies.length = 0;
    this.projectiles.length = 0;
    this.spawns.length = 0;
    if (!on) {
      if (this.mode === 'run') this.enterNode(this.node);
      return;
    }
    const r = this.rng.spawn;
    for (let i = 0; i < 300; i++) {
      const def = i % 3 === 0 ? ENEMIES.stonatore : i % 11 === 0 ? ENEMIES.basso : ENEMIES.sordina;
      const pt = this.randomSpawnPoint(r);
      this.enemies.push(createEnemy(this, def, pt.x, pt.y));
    }
    for (let i = 0; i < 1000; i++) {
      const a = r.range(0, Math.PI * 2);
      const sp = r.range(30, 90);
      const x = r.range(ARENA.x0 + 6, ARENA.x1 - 6);
      const y = r.range(ARENA.y0 + 6, ARENA.y1 - 6);
      addShot(this, { x, y, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, r: 2, damage: 0, life: 1e9, bounce: true });
    }
  }

  /** Libera la stanza all'istante (tasto F4). */
  debugClearRoom(): void {
    for (const e of this.enemies) {
      if (e.dead) continue;
      e.under = false;
      e.shield = 0;
      e.hp = 0;
      hitEnemy(this, e, { amount: 1, src: -1, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth: 9 });
    }
    this.spawns.length = 0;
    this.roomWaveIdx = this.roomWaves.length;
  }

  /** Va dritto all'anticamera del boss (tasto F8). */
  debugGoBoss(): void {
    const layer = this.map.layers[this.map.layers.length - 2];
    this.enterNode(layer[0]);
  }

  /** Impronta dello stato, usata dai test di determinismo. */
  hash(): string {
    const p = this.player;
    let acc = `${this.tick}|${this.node.id}|${p.x.toFixed(4)}|${p.y.toFixed(4)}|${p.hp}|${this.notes}|${this.kills}|${this.chords}|${this.relics.join(',')}|${this.enemies.length}|${this.projectiles.length}`;
    for (const e of this.enemies) acc += `|${e.def.id}:${e.x.toFixed(3)}:${e.y.toFixed(3)}:${e.hp.toFixed(2)}`;
    return acc;
  }
}
