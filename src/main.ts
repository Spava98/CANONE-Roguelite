import { Renderer } from './engine/renderer';
import { Input } from './engine/input';
import { AudioEngine } from './engine/audio';
import { randomSeed } from './engine/rng';
import { getLang, setLang, t } from './data/i18n';
import { T } from './game/tuning';
import { MAX_VOICES, World } from './game/sim/world';
import { Fx } from './game/fx';
import { Music } from './game/music';
import { GameView } from './game/render';
import { createTuningPanel } from './tools/tuningPanel';
import { botInput } from './tools/bot';
import { VERSION } from './version';

const STEP = 1 / 60;
const MAX_STEPS_PER_FRAME = 5;

const canvas = document.getElementById('game') as HTMLCanvasElement;
const overlay = document.getElementById('overlay') as HTMLElement;
const renderer = new Renderer(canvas);
const input = new Input(canvas, (x, y) => renderer.toView(x, y));
const audio = new AudioEngine();
const music = new Music(audio);
const panel = createTuningPanel(document.getElementById('tuning') as HTMLElement, () => audio.setVolume(T.masterVolume));

let seed = (new URLSearchParams(location.search).get('seed') ?? randomSeed()).toUpperCase();
let voiceCount = 1;
let world = new World(seed, voiceCount);
let fx = new Fx();
const view = new GameView(renderer, seed);

type Mode = 'title' | 'play' | 'dead';
let mode: Mode = 'title';
let acc = 0;
let last = performance.now();
let fps = 60;

function showOverlay(): void {
  if (mode === 'title') {
    overlay.innerHTML = `<h1>CANONE</h1><p>${t('title.subtitle')} · v${VERSION}</p><p>${t('title.pitch')}</p><p>${t('title.controls')}</p><p>${t('title.pad')}</p><p>${t('title.tools')}</p><p class="cta">${t('title.cta')}</p>`;
    overlay.classList.remove('hidden');
  } else if (mode === 'dead') {
    const stats = t('dead.stats', { wave: world.wave, kills: world.kills, chords: world.chords, seed: world.seed });
    overlay.innerHTML = `<h1>${t('dead.title')}</h1><p>${stats}</p><p class="cta">${t('dead.retry')}</p>`;
    overlay.classList.remove('hidden');
  } else {
    overlay.classList.add('hidden');
  }
}

function start(): void {
  audio.init();
  audio.setVolume(T.masterVolume);
  input.clearEdges();
  mode = 'play';
  acc = 0;
  showOverlay();
}

function restart(newSeed: boolean): void {
  if (newSeed) seed = randomSeed();
  world = new World(seed, voiceCount);
  fx = new Fx();
  view.setSeed(seed);
  start();
}

window.addEventListener('keydown', (e) => {
  if (e.repeat) return;
  if (e.code === 'F1') {
    e.preventDefault();
    panel.toggle();
    return;
  }
  if (e.code === 'KeyL') {
    setLang(getLang() === 'it' ? 'en' : 'it');
    showOverlay();
    return;
  }
  if (e.code === 'KeyM') {
    audio.setMuted(!audio.muted);
    return;
  }
  if (e.ctrlKey || e.metaKey || e.altKey) return;
  if (mode === 'title') {
    if (!/^F\d+$/.test(e.code)) start();
    return;
  }
  if (e.code === 'F2') {
    e.preventDefault();
    voiceCount = (voiceCount % MAX_VOICES) + 1;
    world.setVoiceCount(voiceCount);
  } else if (e.code === 'F3') {
    e.preventDefault();
    world.setStress(!world.stress);
  } else if (mode === 'dead') {
    if (e.code === 'KeyR') restart(false);
    else if (e.code === 'KeyN') restart(true);
  }
});
overlay.addEventListener('mousedown', () => {
  if (mode === 'title') start();
});

function frame(now: number): void {
  const dt = Math.min((now - last) / 1000, 0.1);
  last = now;
  if (dt > 0) fps += (1 / dt - fps) * 0.05;

  input.pollPad();
  if (input.padAnyEdge) {
    if (mode === 'title') start();
    else if (mode === 'dead') restart(false);
  }

  if (mode !== 'title') {
    acc += dt * (fx.slowmo > 0 ? T.slowmoScale : 1);
    let steps = 0;
    while (acc >= STEP && steps < MAX_STEPS_PER_FRAME) {
      world.step(input.sample(world.player.x, world.player.y, world.enemies));
      fx.consume(world, audio, music);
      world.events.length = 0;
      acc -= STEP;
      steps++;
    }
    if (steps === MAX_STEPS_PER_FRAME) acc = 0;
    if (mode === 'play' && world.over && world.overTicks > 30) {
      mode = 'dead';
      showOverlay();
    }
  }

  fx.update(dt, world);
  view.draw(world, fx, mode === 'title' ? 1 : acc / STEP, { fps });
  requestAnimationFrame(frame);
}

showOverlay();
requestAnimationFrame(frame);

// Maniglia di debug per la console del browser e per le verifiche automatiche.
(window as unknown as Record<string, unknown>).__canone = {
  get world() {
    return world;
  },
  get fps() {
    return fps;
  },
  tuning: T,
  /** Avanza di n tick con il bot al comando e ridisegna: verifica senza dipendere dal frame rate. */
  advance(n: number) {
    if (mode === 'title') start();
    for (let i = 0; i < n; i++) {
      world.step(botInput(world));
      fx.consume(world, audio, music);
      world.events.length = 0;
      fx.update(STEP, world);
    }
    view.draw(world, fx, 1, { fps });
    return { tick: world.tick, wave: world.wave, kills: world.kills, chords: world.chords, hp: world.player.hp, over: world.over, enemies: world.enemies.length };
  },
  /** Costo medio in millisecondi di un tick e di un frame disegnato, sullo stato corrente. */
  bench(frames = 240) {
    let stepMs = 0;
    let drawMs = 0;
    for (let i = 0; i < frames; i++) {
      const a = performance.now();
      world.step(botInput(world));
      fx.consume(world, audio, music);
      world.events.length = 0;
      fx.update(STEP, world);
      const b = performance.now();
      view.draw(world, fx, 1, { fps });
      drawMs += performance.now() - b;
      stepMs += b - a;
    }
    return { stepMs: stepMs / frames, drawMs: drawMs / frames, enemies: world.enemies.length, projectiles: world.projectiles.length, particles: fx.parts.length };
  },
};
