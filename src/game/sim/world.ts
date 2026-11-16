import { makeStreams, type RngStreams } from '../../engine/rng';
import { ENEMIES, ENEMY_LIST } from '../../data/enemies';
import { WEAPONS, type WeaponDef } from '../../data/weapons';
import { T } from '../tuning';
import { Recorder, createVoice, updateVoices, type Voice } from '../echo/echo';
import { hurtPlayer } from './combat';
import { createEnemy, updateEnemies } from './enemies';
import { createPlayer, updatePlayer } from './player';
import { ARENA, PLAYER_R, type Enemy, type InputFrame, type Obstacle, type PendingSpawn, type Player, type Projectile, type SimEvent } from './types';

export const MAX_VOICES = 5;

/**
 * Stato completo della simulazione. Non conosce rendering né audio: emette eventi
 * (`events`) che la presentazione consuma. Gira identica nel browser e nei test headless.
 */
export class World {
  readonly seed: string;
  readonly rng: RngStreams;
  tick = 0;
  hitstop = 0;
  over = false;
  overTicks = 0;
  stress = false;

  player: Player = createPlayer();
  enemies: Enemy[] = [];
  projectiles: Projectile[] = [];
  spawns: PendingSpawn[] = [];
  obstacles: Obstacle[] = [
    { x: 150, y: 98, r: 9 },
    { x: 330, y: 98, r: 9 },
    { x: 150, y: 182, r: 9 },
    { x: 330, y: 182, r: 9 },
  ];
  voices: Voice[] = [];
  rec = new Recorder();
  weapon: WeaponDef = WEAPONS.diapason;
  events: SimEvent[] = [];

  nextId = 1;
  wave = 0;
  waveActive = false;
  waveDelay = 100;
  kills = 0;
  chords = 0;

  constructor(seed: string, voiceCount = 1) {
    this.seed = seed;
    this.rng = makeStreams(seed);
    this.setVoiceCount(voiceCount);
  }

  emit(e: SimEvent): void {
    this.events.push(e);
  }

  setVoiceCount(n: number): void {
    const count = Math.max(0, Math.min(MAX_VOICES, n));
    while (this.voices.length < count) this.voices.push(createVoice());
    this.voices.length = count;
  }

  step(inp: InputFrame): void {
    const p = this.player;
    // I buffer si riempiono anche durante l'hitstop: nessun input va perso.
    if (inp.attackPressed) p.bufAttack = T.bufferTicks;
    if (inp.dashPressed) p.bufDash = T.bufferTicks;

    if (this.over) {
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
    if (phase === 0) this.emit({ type: 'beat', n: this.tick / T.beatTicks, half: false });
    else if (phase === half) this.emit({ type: 'beat', n: Math.floor(this.tick / T.beatTicks), half: true });

    updatePlayer(this, inp);
    this.rec.write(this.tick, p);
    updateVoices(this);
    updateEnemies(this);
    this.updateProjectiles();
    this.updateSpawns();
    this.cleanup();
    this.updateWaves();
  }

  /** Durante hitstop e game over l'interpolazione deve restare ferma. */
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

  private updateProjectiles(): void {
    const p = this.player;
    for (const pr of this.projectiles) {
      if (pr.dead) continue;
      pr.px = pr.x;
      pr.py = pr.y;
      pr.x += pr.vx / 60;
      pr.y += pr.vy / 60;
      const outX = pr.x < ARENA.x0 + pr.r || pr.x > ARENA.x1 - pr.r;
      const outY = pr.y < ARENA.y0 + pr.r || pr.y > ARENA.y1 - pr.r;
      if (pr.bounce) {
        if (outX) pr.vx = -pr.vx;
        if (outY) pr.vy = -pr.vy;
        continue;
      }
      if (--pr.life <= 0 || outX || outY) {
        pr.dead = true;
        this.emit({ type: 'projHit', x: pr.x, y: pr.y, deflect: false });
        continue;
      }
      let blocked = false;
      for (const ob of this.obstacles) {
        if (Math.hypot(pr.x - ob.x, pr.y - ob.y) < ob.r + pr.r) {
          blocked = true;
          break;
        }
      }
      if (blocked) {
        pr.dead = true;
        this.emit({ type: 'projHit', x: pr.x, y: pr.y, deflect: false });
        continue;
      }
      if (Math.hypot(pr.x - p.x, pr.y - p.y) < pr.r + PLAYER_R - 1) {
        const m = Math.hypot(pr.vx, pr.vy) || 1;
        if (hurtPlayer(this, pr.damage, pr.vx / m, pr.vy / m)) pr.dead = true;
      }
    }
  }

  private updateSpawns(): void {
    for (let i = this.spawns.length - 1; i >= 0; i--) {
      const s = this.spawns[i];
      if (--s.t > 0) continue;
      this.enemies.push(createEnemy(this, s.def, s.x, s.y));
      this.emit({ type: 'spawn', x: s.x, y: s.y });
      this.spawns.splice(i, 1);
    }
  }

  private cleanup(): void {
    let n = 0;
    for (const e of this.enemies) if (!e.dead) this.enemies[n++] = e;
    this.enemies.length = n;
    n = 0;
    for (const pr of this.projectiles) if (!pr.dead) this.projectiles[n++] = pr;
    this.projectiles.length = n;
  }

  private updateWaves(): void {
    if (this.stress) return;
    if (this.enemies.length > 0 || this.spawns.length > 0) return;
    if (this.waveActive) {
      this.waveActive = false;
      this.waveDelay = 100;
      this.emit({ type: 'waveClear', wave: this.wave });
      return;
    }
    if (--this.waveDelay <= 0) this.startWave();
  }

  private randomSpawnPoint(): { x: number; y: number } {
    const r = this.rng.spawn;
    let x = 240;
    let y = 60;
    for (let tries = 0; tries < 30; tries++) {
      x = r.range(ARENA.x0 + 14, ARENA.x1 - 14);
      y = r.range(ARENA.y0 + 14, ARENA.y1 - 14);
      if (Math.hypot(x - this.player.x, y - this.player.y) < 85) continue;
      if (this.obstacles.some((ob) => Math.hypot(x - ob.x, y - ob.y) < ob.r + 12)) continue;
      break;
    }
    return { x, y };
  }

  private startWave(): void {
    this.wave++;
    this.waveActive = true;
    const r = this.rng.spawn;
    const pool = ENEMY_LIST.filter((d) => d.minWave <= this.wave);
    let budget = Math.min(3 + this.wave * 2, 46);
    const maxSupport = 1 + Math.floor(this.wave / 4);
    let supports = 0;
    let i = 0;
    for (let guard = 0; budget > 0 && guard < 400; guard++) {
      const def = r.pick(pool);
      if (def.cost > budget) continue;
      if (def.ai === 'support') {
        if (supports >= maxSupport) continue;
        supports++;
      }
      const pt = this.randomSpawnPoint();
      this.spawns.push({ def, x: pt.x, y: pt.y, t: 40 + i * 5 });
      budget -= def.cost;
      i++;
    }
    this.emit({ type: 'waveStart', wave: this.wave });
  }

  /** Scenario di stress per il criterio di performance di M0: 300 nemici e 1000 proiettili. */
  setStress(on: boolean): void {
    this.stress = on;
    this.enemies.length = 0;
    this.projectiles.length = 0;
    this.spawns.length = 0;
    this.waveActive = false;
    this.waveDelay = 60;
    if (!on) return;
    const r = this.rng.spawn;
    for (let i = 0; i < 300; i++) {
      const def = i % 3 === 0 ? ENEMIES.stonatore : i % 11 === 0 ? ENEMIES.basso : ENEMIES.sordina;
      const pt = this.randomSpawnPoint();
      this.enemies.push(createEnemy(this, def, pt.x, pt.y));
    }
    for (let i = 0; i < 1000; i++) {
      const a = r.range(0, Math.PI * 2);
      const sp = r.range(30, 90);
      const x = r.range(ARENA.x0 + 6, ARENA.x1 - 6);
      const y = r.range(ARENA.y0 + 6, ARENA.y1 - 6);
      this.projectiles.push({ x, y, px: x, py: y, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, r: 2, damage: 0, life: 1e9, bounce: true, dead: false });
    }
  }

  /** Impronta dello stato, usata dai test di determinismo. */
  hash(): string {
    const p = this.player;
    let acc = `${this.tick}|${p.x.toFixed(4)}|${p.y.toFixed(4)}|${p.hp}|${this.wave}|${this.kills}|${this.chords}|${this.enemies.length}|${this.projectiles.length}`;
    for (const e of this.enemies) acc += `|${e.def.id}:${e.x.toFixed(3)}:${e.y.toFixed(3)}:${e.hp.toFixed(2)}`;
    return acc;
  }
}
