import { Renderer } from './engine/renderer';
import { Input, PAD } from './engine/input';
import { AudioEngine } from './engine/audio';
import { Rng, randomSeed } from './engine/rng';
import { getLang, setLang, t } from './data/i18n';
import { T } from './game/tuning';
import { World } from './game/sim/world';
import { MAX_VOICES } from './game/sim/types';
import { pickRelic } from './game/run/inventory';
import { Fx } from './game/fx';
import { Music } from './game/music';
import { GameView } from './game/render';
import { Ui, relicText } from './game/ui';
import { WEAPON_IDS, type WeaponId } from './data/weapons';
import { createTuningPanel } from './tools/tuningPanel';
import { botInput } from './tools/bot';
import { applyRun, loadProfile, saveProfile } from './meta/profile';

const STEP = 1 / 60;
const MAX_STEPS_PER_FRAME = 5;

const canvas = document.getElementById('game') as HTMLCanvasElement;
const renderer = new Renderer(canvas);
const input = new Input(canvas, (x, y) => renderer.toView(x, y));
const audio = new AudioEngine();
const music = new Music(audio);
const ui = new Ui(document.getElementById('overlay') as HTMLElement, document.getElementById('toast') as HTMLElement);
const view = new GameView(renderer);

/** Seed condivisibile: solo lettere e cifre, maiuscole. */
const sanitize = (s: string): string => s.toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 16);
const params = new URLSearchParams(location.search);
const isWeapon = (v: string | null): v is WeaponId => !!v && (WEAPON_IDS as string[]).includes(v);

/** Lo Strumento scelto per ultimo è una comodità per chi gioca: se lo storage non c'è, si riparte dal Diapason. */
/** Profilo salvato: impostazioni, progressi, ultimo Strumento usato. */
let profile = loadProfile();
setLang(profile.settings.lang);
audio.setMuted(profile.settings.muted);

function loadWeapon(): WeaponId {
  const fromUrl = params.get('arma');
  if (isWeapon(fromUrl)) return fromUrl;
  return isWeapon(profile.last.weapon) ? profile.last.weapon : 'diapason';
}

function saveWeapon(id: WeaponId): void {
  profile.last.weapon = id;
  saveProfile(profile);
}

/** Echi guadagnati nell'ultima run (per il riepilogo). */
let lastEchi = 0;

// Ogni run dal titolo ha un seed nuovo; il seed scelto a mano arriverà dal menu principale (M4).
let seed = randomSeed();
let weaponId: WeaponId = loadWeapon();
let voiceCount = 1;
let world = new World(seed, { voices: voiceCount, weapon: weaponId });
let fx = new Fx();

type Mode = 'title' | 'play' | 'pause' | 'summary';
let mode: Mode = 'title';
let outcome: 'victory' | 'dead' | 'abandon' = 'dead';
let acc = 0;
let last = performance.now();
let fps = 60;

const panel = createTuningPanel(document.getElementById('tuning') as HTMLElement, () => {
  audio.setVolume(T.masterVolume);
  world.refreshStats();
});

function showTitle(): void {
  mode = 'title';
  ui.showTitle(weaponId, (weapon) => startRun('', weapon));
}

function startRun(raw: string, weapon: WeaponId = weaponId): void {
  audio.init();
  audio.setVolume(T.masterVolume);
  seed = sanitize(raw) || randomSeed();
  weaponId = weapon;
  saveWeapon(weapon);
  world = new World(seed, { voices: voiceCount, weapon });
  fx = new Fx();
  history.replaceState(null, '', `?arma=${weapon}`);
  input.clearEdges();
  acc = 0;
  mode = 'play';
  ui.hide();
}

function endRun(o: 'victory' | 'dead' | 'abandon'): void {
  outcome = o;
  mode = 'summary';
  const r = applyRun(profile, world.runResult(o));
  profile = r.profile;
  lastEchi = r.echi;
  saveProfile(profile);
  ui.showSummary(world, o, lastEchi, profile.echi);
}

function setPaused(on: boolean): void {
  if (on && mode === 'play' && world.phase !== 'choice' && world.phase !== 'event') {
    mode = 'pause';
    ui.showPause(world);
  } else if (!on && mode === 'pause') {
    mode = 'play';
    ui.hide();
    input.clearEdges();
  }
}

function pick(i: number): void {
  input.setChoose(i);
}

/** Ridisegna la schermata HTML aperta (dopo un cambio di lingua). */
function refreshOverlay(): void {
  if (mode === 'title') showTitle();
  else if (mode === 'pause') ui.showPause(world);
  else if (mode === 'summary') ui.showSummary(world, outcome, lastEchi, profile.echi);
  else if (ui.view === 'choice') ui.showChoice(world, pick);
  else if (ui.view === 'event') ui.showEvent(world, pick);
}

/** Eventi della simulazione che riguardano l'interfaccia HTML. */
function handleUiEvents(): void {
  for (const ev of world.events) {
    if (ev.type === 'pickup' && ev.kind === 'relic' && ev.relic) {
      const r = relicText(ev.relic);
      ui.toast(r.name, r.desc, r.color, ['relic', ev.relic]);
    } else if (ev.type === 'pickup' && ev.kind === 'score' && ev.relic) {
      ui.toast(t(`partitura.${ev.relic}.name`), t(`partitura.${ev.relic}.desc`), '#9be7ff', ['partitura', ev.relic]);
    } else if (ev.type === 'fusion') {
      const r = relicText(ev.into);
      ui.toast(r.name, r.desc, r.color, ['relic', ev.into]);
    }
  }
}

function simulate(frame: ReturnType<Input['sample']>): void {
  world.step(frame);
  handleUiEvents();
  fx.consume(world, audio, music);
  world.events.length = 0;
}

window.addEventListener('keydown', (e) => {
  if (e.target instanceof HTMLInputElement || e.repeat) return;
  if (e.code === 'F1') {
    e.preventDefault();
    panel.toggle();
    return;
  }
  if (e.code === 'KeyL') {
    setLang(getLang() === 'it' ? 'en' : 'it');
    profile.settings.lang = getLang();
    saveProfile(profile);
    refreshOverlay();
    return;
  }
  if (e.code === 'KeyM') {
    audio.setMuted(!audio.muted);
    profile.settings.muted = audio.muted;
    saveProfile(profile);
    return;
  }
  if (e.ctrlKey || e.metaKey || e.altKey) return;

  if (mode === 'title') {
    if (e.code === 'Enter') startRun('', ui.weapon);
    const n = ['Digit1', 'Digit2', 'Digit3', 'Digit4'].indexOf(e.code);
    if (n >= 0) ui.selectWeapon(WEAPON_IDS[n]);
    return;
  }
  if (mode === 'pause') {
    if (e.code === 'Escape' || e.code === 'KeyP') setPaused(false);
    else if (e.code === 'KeyQ') endRun('abandon');
    return;
  }
  if (mode === 'summary') {
    if (e.code === 'KeyR') startRun(world.seed, world.weapon.id);
    else if (e.code === 'KeyN') startRun('');
    else if (e.code === 'KeyT') showTitle();
    else if (e.code === 'KeyC') {
      void navigator.clipboard?.writeText(world.seed);
      ui.toast(world.seed, '', '#ffcf5c');
    }
    return;
  }

  // In gioco.
  if (ui.view === 'choice' || ui.view === 'event') {
    const n = ['Digit1', 'Digit2', 'Digit3'].indexOf(e.code);
    if (n >= 0) pick(n);
    else if (e.code === 'ArrowLeft' || e.code === 'ArrowUp') ui.highlight(ui.selected - 1);
    else if (e.code === 'ArrowRight' || e.code === 'ArrowDown') ui.highlight(ui.selected + 1);
    else if (e.code === 'Enter') pick(ui.selected);
    return;
  }
  if (e.code === 'Escape' || e.code === 'KeyP') {
    setPaused(true);
  } else if (e.code === 'F2') {
    e.preventDefault();
    voiceCount = (voiceCount % MAX_VOICES) + 1;
    world.baseVoices = voiceCount;
    world.refreshStats();
  } else if (e.code === 'F3') {
    e.preventDefault();
    world.setStress(!world.stress);
  } else if (e.code === 'F4') {
    e.preventDefault();
    world.debugClearRoom();
  } else if (e.code === 'F6') {
    e.preventDefault();
    const id = pickRelic(world, new Rng(world.tick + 7919));
    if (id) world.addRelic(id);
  } else if (e.code === 'F8') {
    e.preventDefault();
    world.debugGoBoss();
  }
});

function handlePad(): void {
  const edges = input.padEdges;
  if (edges.length === 0) return;
  const has = (b: number) => edges.includes(b);
  if (mode === 'title') {
    const i = WEAPON_IDS.indexOf(ui.weapon);
    if (has(PAD.LEFT)) ui.selectWeapon(WEAPON_IDS[(i + 3) % 4]);
    if (has(PAD.RIGHT)) ui.selectWeapon(WEAPON_IDS[(i + 1) % 4]);
    if (has(PAD.A) || has(PAD.START)) startRun('', ui.weapon);
  } else if (mode === 'pause') {
    if (has(PAD.START) || has(PAD.B)) setPaused(false);
  } else if (mode === 'summary') {
    if (has(PAD.A)) startRun(world.seed, world.weapon.id);
    else if (has(PAD.Y)) startRun('');
    else if (has(PAD.START)) showTitle();
  } else if (ui.view === 'choice' || ui.view === 'event') {
    if (has(PAD.UP) || has(PAD.LEFT)) ui.highlight(ui.selected - 1);
    if (has(PAD.DOWN) || has(PAD.RIGHT)) ui.highlight(ui.selected + 1);
    if (has(PAD.A)) pick(ui.selected);
  } else if (has(PAD.START)) {
    setPaused(true);
  }
}

function frame(now: number): void {
  const dt = Math.min((now - last) / 1000, 0.1);
  last = now;
  if (dt > 0) fps += (1 / dt - fps) * 0.05;

  input.pollPad();
  handlePad();

  if (mode === 'play') {
    if (world.phase === 'choice' && ui.view !== 'choice') ui.showChoice(world, pick);
    else if (world.phase === 'event' && ui.view !== 'event') ui.showEvent(world, pick);
    else if (world.phase !== 'choice' && world.phase !== 'event' && (ui.view === 'choice' || ui.view === 'event')) ui.hide();
    acc += dt * (fx.slowmo > 0 ? T.slowmoScale : 1);
    let steps = 0;
    while (acc >= STEP && steps < MAX_STEPS_PER_FRAME) {
      simulate(input.sample(world.player.x, world.player.y, world.enemies));
      acc -= STEP;
      steps++;
    }
    if (steps === MAX_STEPS_PER_FRAME) acc = 0;
    if ((world.phase === 'dead' && world.overTicks > 40) || (world.phase === 'victory' && world.overTicks > 90)) {
      endRun(world.phase === 'victory' ? 'victory' : 'dead');
    }
  }

  if (mode !== 'pause') fx.update(dt, world);
  view.draw(world, fx, mode === 'play' ? acc / STEP : 1, { fps, pad: input.usingPad });
  requestAnimationFrame(frame);
}

showTitle();
requestAnimationFrame(frame);

// Maniglia di debug per la console del browser e per le verifiche automatiche.
(window as unknown as Record<string, unknown>).__canone = {
  get world() {
    return world;
  },
  get mode() {
    return mode;
  },
  get ui() {
    return ui.view;
  },
  get fps() {
    return fps;
  },
  tuning: T,
  start: startRun,
  /** Chiude la run con un esito (verifiche del riepilogo e del salvataggio). */
  end: endRun,
  get profile() {
    return profile;
  },
  /** Avanza di n tick con il bot al comando e ridisegna: verifica senza dipendere dal frame rate. */
  advance(n: number) {
    if (mode !== 'play') startRun(seed, weaponId);
    for (let i = 0; i < n; i++) {
      simulate(botInput(world));
      fx.update(STEP, world);
      if (world.phase === 'dead' || world.phase === 'victory') break;
    }
    view.draw(world, fx, 1, { fps, pad: false });
    return { tick: world.tick, layer: world.node.layer, kind: world.node.kind, phase: world.phase, hp: world.player.hp, notes: world.notes, relics: world.relics.length, boons: world.boons.length, kills: world.kills, enemies: world.enemies.length };
  },
  /** Costo medio in millisecondi di un tick e di un frame disegnato, sullo stato corrente. */
  bench(frames = 240) {
    let stepMs = 0;
    let drawMs = 0;
    for (let i = 0; i < frames; i++) {
      const a = performance.now();
      simulate(botInput(world));
      fx.update(STEP, world);
      const b = performance.now();
      view.draw(world, fx, 1, { fps, pad: false });
      drawMs += performance.now() - b;
      stepMs += b - a;
    }
    return { stepMs: stepMs / frames, drawMs: drawMs / frames, enemies: world.enemies.length, projectiles: world.projectiles.length, particles: fx.parts.length };
  },
};
