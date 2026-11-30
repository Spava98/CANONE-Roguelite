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
import { SFX } from './data/sfx';
import { Music } from './game/music';
import { GameView } from './game/render';
import { Ui, relicText } from './game/ui';
import { WEAPON_IDS, type WeaponId } from './data/weapons';
import { createTuningPanel } from './tools/tuningPanel';
import { botInput } from './tools/bot';
import { applyRun, exportProfile, importProfile, loadProfile, newProfile, saveProfile } from './meta/profile';
import { grantLore, markHeard, pickConversation } from './meta/dialogue';
import { buyUnlock, grantDebut, shopList } from './meta/unlocks';
import { HUB_NPCS } from './data/hub';
import { CHARACTERS } from './data/characters';
import { ARRANGEMENTS, ARRANGEMENT_BY_ID, baseArrangement } from './data/arrangements';
import { WEAPONS } from './data/weapons';
import { ENEMY_LIST } from './data/enemies';
import { BOSS_LIST } from './data/bosses';
import { BIOMES } from './data/biomes';
import { ALL_RELICS, RELIC_RARITY_COLOR } from './data/relics';
import { BOONS, BOON_RARITY_COLOR, TIMBRO_COLOR } from './data/boons';
import { LORE } from './data/lore';
import { SPRITES } from './data/sprites';
import { buildSprite } from './engine/sprites';
import { makeCanvas } from './engine/renderer';
import { categoryIcon, itemIconUrl } from './game/itemIcons';
import { CODEX_COLS, boonText, type CodexEntry } from './game/ui';
import { decodeRun, encodeRun, isRanked, poolOf, type RunConfig } from './meta/runcode';
import { dailyChallenge, resultCode, weeklyChallenge, type Challenge } from './meta/challenges';
import { MUTATOR_BY_ID, mutatorRules } from './data/mutators';
import { HINTS, HINT_SECONDS } from './game/tutorial';
import { TitleScene } from './game/titleScene';
import { UNLOCK_BY_ID } from './data/unlocks';
import { clearRunSave, readRunSave, writeRunSave } from './meta/runsave';
import { ACTIONS, DEFAULT_KEYS, actionOf, bindKey, clearSecondary, cloneKeys, keyName, reservedKey, unboundActions, type Action } from './engine/keymap';
import { HEAT_ECHI_PER_LEVEL, HEAT_MAX, HEAT_MODS, clampHeat, heatLevel } from './data/contrappunto';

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
/** Strumenti di sviluppo (pannello F1, tasti F2–F8, seed e FPS nell'HUD): solo con `?debug` nell'indirizzo. */
const DEBUG = params.has('debug');

/** Lo Strumento scelto per ultimo è una comodità per chi gioca: se lo storage non c'è, si riparte dal Diapason. */
/** Profilo salvato: impostazioni, progressi, ultimo Strumento usato. */
let profile = loadProfile();
setLang(profile.settings.lang);
audio.setMuted(profile.settings.muted);
T.masterVolume = profile.settings.volume;
audio.setBusVolume('music', profile.settings.music);
audio.setBusVolume('sfx', profile.settings.sfx);
view.shakeScale = profile.settings.shake;
input.setKeys(profile.settings.keys);
applyAccessibility();

function loadWeapon(): WeaponId {
  const fromUrl = params.get('arma');
  if (isWeapon(fromUrl)) return fromUrl;
  return isWeapon(profile.last.weapon) ? profile.last.weapon : 'diapason';
}

function saveWeapon(id: WeaponId): void {
  profile.last.weapon = id;
  saveProfile(profile);
}

/** Echi guadagnati e sblocco garantito dell'ultima run (per il riepilogo). */
let lastEchi = 0;
let lastUnlock: string | null = null;
let lastLore: string[] = [];
let organMessage = '';

// Ogni run dal titolo ha un seed nuovo; il seed scelto a mano arriverà dal menu principale (M4).
let seed = randomSeed();
let weaponId: WeaponId = loadWeapon();
let voiceCount = 1;
let world = new World(seed, { voices: voiceCount, weapon: weaponId });
let fx = new Fx();

/** `title`: menu principale e sue schermate; `setup`: scelta dello Strumento (ed eventuale seed) prima della run. */
type Mode = 'splash' | 'title' | 'setup' | 'heat' | 'hub' | 'talk' | 'organ' | 'codex' | 'play' | 'pause' | 'encore' | 'epilogue' | 'summary';
let mode: Mode = 'title';
/** Schermata del menu aperta. */
type Screen = 'main' | 'options' | 'save' | 'controls' | 'challenges';
/** Voci del menu principale, in ordine. */
const MAIN_IDS = ['continue', 'sagrato', 'newrun', 'seedrun', 'challenges', 'codex', 'options', 'save', 'controls'] as const;
/** Voci del menu principale adesso: Continua solo se c'è una run salvata. */
const mainIds = (): (typeof MAIN_IDS)[number][] => MAIN_IDS.filter((id) => id !== 'continue' || readRunSave() !== null);
const mainAt = (id: (typeof MAIN_IDS)[number]): number => Math.max(0, mainIds().indexOf(id));
let screen: Screen = 'main';
let menuMessage = '';
let resetArmed = false;
/** Seed digitato (null: run rapida con seed casuale). */
let typedSeed: string | null = null;
/** Da dove si è arrivati alla scelta dello Strumento (per tornarci con Esc). */
let setupFrom: 'menu' | 'hub' = 'menu';
/** Conversazione in corso al Sagrato. */
let talk: { npc: string; conv: string; lines: number; line: number } | null = null;

/** Entra nel Sagrato: un mondo senza nemici con i personaggi e il Portale. */
function enterHub(): void {
  audio.init();
  audio.setVolume(T.masterVolume);
  world = new World('SAGRATO', { mode: 'hub', voices: voiceCount, weapon: weaponId });
  fx = new Fx();
  input.clearEdges();
  acc = 0;
  mode = 'hub';
  ui.hide();
}

function startTalk(npc: string): void {
  const conv = pickConversation(npc, profile);
  if (!conv) return;
  talk = { npc, conv: conv.id, lines: conv.lines, line: 1 };
  mode = 'talk';
  showTalkLine();
}

function showTalkLine(): void {
  if (!talk) return;
  const n = HUB_NPCS.find((x) => x.id === talk!.npc)!;
  ui.showDialogue(n.id, n.color, n.sprite, t(`dlg.${talk.conv}.${talk.line}`), nextTalkLine, talk.line);
}

/** Battuta successiva; alla fine la conversazione è ascoltata e, se il personaggio ha una stazione, la si apre. */
function nextTalkLine(): void {
  if (!talk) return;
  if (talk.line < talk.lines) {
    talk.line++;
    showTalkLine();
    return;
  }
  profile = markHeard(profile, talk.conv);
  saveProfile(profile);
  const station = HUB_NPCS.find((x) => x.id === talk!.npc)?.station;
  talk = null;
  input.clearEdges();
  if (station === 'leggio') {
    openSetup('hub', null);
    return;
  }
  if (station === 'biblioteca') {
    openCodex('hub');
    return;
  }
  if (station === 'organo') {
    organMessage = '';
    showOrgan();
    return;
  }
  mode = 'hub';
  ui.hide();
}

function closeTalk(): void {
  if (talk) {
    profile = markHeard(profile, talk.conv);
    saveProfile(profile);
  }
  talk = null;
  input.clearEdges();
  mode = 'hub';
  ui.hide();
}

// ---------------- Codex ----------------

const CODEX_CATS = ['biomi', 'nemici', 'boss', 'reliquie', 'doni', 'lore'] as const;
let codexCat = 0;
let codexIndex = 0;
let codexFrom: 'menu' | 'hub' = 'menu';
const iconCache = new Map<string, string>();

function cachedUrl(key: string, make: () => HTMLCanvasElement): string {
  let u = iconCache.get(key);
  if (!u) {
    u = make().toDataURL();
    iconCache.set(key, u);
  }
  return u;
}

const spriteUrl = (id: string) => cachedUrl(`sp:${id}`, () => (SPRITES[id] ? buildSprite(SPRITES[id]).img : makeCanvas(1, 1)));

/** Campione di un bioma: le sue piastrelle e il filo del muro. */
function biomeUrl(i: number): string {
  return cachedUrl(`bio:${i}`, () => {
    const p = BIOMES[i].palette;
    const cv = makeCanvas(16, 16);
    const g = cv.getContext('2d')!;
    for (let y = 0; y < 4; y++) for (let x = 0; x < 4; x++) {
      g.fillStyle = p.tiles[(x + y * 3) % p.tiles.length];
      g.fillRect(x * 4, y * 4, 4, 4);
    }
    g.fillStyle = p.wall;
    g.fillRect(0, 0, 16, 3);
    g.fillStyle = p.wallTop;
    g.fillRect(0, 0, 16, 1);
    return cv;
  });
}

function codexEntries(cat: string): CodexEntry[] {
  const s = profile.seen;
  const name = (color: string, text: string) => `<b style="color:${color}">${text}</b>`;
  switch (cat) {
    case 'biomi':
      return BIOMES.map((b, i) => ({ icon: biomeUrl(i), seen: s.biomes.includes(b.id), detail: `${name('#f1e6c0', t(`biome.${b.id}`))}<br>${t(`biome.${b.id}.desc`)}` }));
    case 'nemici':
      return ENEMY_LIST.filter((e) => e.ai !== 'boss').map((e) => {
        const where = BIOMES.filter((b) => !b.final && b.enemies.includes(e.id)).map((b) => t(`biome.${b.id}`)).join(', ');
        return { icon: spriteUrl(e.sprite), seen: s.enemies.includes(e.id), detail: `${name(e.color, t(e.nameKey))}<br>${t(`role.${e.ai}`)} · ${where}` };
      });
    case 'boss':
      return BOSS_LIST.map((b) => ({
        icon: spriteUrl(b.enemy.sprite),
        seen: s.bosses.includes(b.id),
        detail: `${name(b.enemy.color, t(b.nameKey))}<br>${t(b.mini ? 'codex.mini' : 'codex.boss')} · ${t(`biome.${b.biome}`)}<br>${t('codex.defeated', { n: profile.bossKills[b.id] ?? 0 })}`,
      }));
    case 'reliquie':
      return ALL_RELICS.map((r) => ({ icon: itemIconUrl('relic', r.id), seen: s.relics.includes(r.id), detail: `${name(RELIC_RARITY_COLOR[r.rarity], t(`relic.${r.id}.name`))} · ${t(`rarity.${r.rarity}`)}<br>${t(`relic.${r.id}.desc`)}` }));
    case 'doni':
      return BOONS.map((b) => {
        const txt = boonText(b.id, 'common', 1);
        return { icon: itemIconUrl('boon', b.id), seen: s.boons.includes(b.id), detail: `${name(TIMBRO_COLOR[b.timbro], txt.name)}<br>${txt.desc}` };
      });
    default:
      return LORE.map((l) => ({
        icon: cachedUrl('lore', () => categoryIcon('partitura')),
        seen: s.lore.includes(l.id),
        detail: `${name('#9be7ff', t(`lore.${l.id}.title`))}<br>${t(`lore.${l.id}.text`)}`,
      }));
  }
}

function openCodex(from: 'menu' | 'hub'): void {
  codexFrom = from;
  codexCat = 0;
  codexIndex = 0;
  mode = 'codex';
  showCodex();
}

function showCodex(): void {
  const cats = CODEX_CATS.map((c) => {
    const list = codexEntries(c);
    return { id: c, label: t(`codex.cat.${c}`), found: list.filter((e) => e.seen).length, total: list.length };
  });
  const entries = codexEntries(CODEX_CATS[codexCat]);
  codexIndex = Math.max(0, Math.min(entries.length - 1, codexIndex));
  ui.showCodex({ cats, cat: codexCat, index: codexIndex, entries }, (cat, index) => {
    if (cat !== codexCat) codexIndex = 0;
    else codexIndex = index;
    codexCat = cat;
    showCodex();
  });
}

function moveCodex(dx: number, dy: number): void {
  codexIndex += dx + dy * CODEX_COLS;
  showCodex();
}

function switchCodexCat(dir: number): void {
  codexCat = (codexCat + dir + CODEX_CATS.length) % CODEX_CATS.length;
  codexIndex = 0;
  showCodex();
}

function closeCodex(): void {
  if (codexFrom === 'hub') {
    mode = 'hub';
    ui.hide();
    input.clearEdges();
  } else {
    mode = 'title';
    screen = 'main';
    showScreen(mainAt('codex'));
  }
}

/** L'Organo: gli sblocchi in vendita, con costo e descrizione. */
function showOrgan(select = 0): void {
  mode = 'organ';
  const list = shopList(profile);
  const items = list.map((u) => ({
    id: u.id,
    label: `${t(`unlock.${u.id}.name`)} · ${u.cost}`,
    desc: t(`unlock.${u.id}.desc`),
    disabled: profile.echi < u.cost,
  }));
  items.push({ id: 'back', label: t('menu.back'), desc: '', disabled: false });
  ui.showMenu(items, onOrgan, {
    header: false,
    compact: true,
    title: t('organ.title'),
    info: t('organ.info', { echi: profile.echi }),
    message: list.length === 0 ? t('organ.empty') : organMessage,
    select: Math.min(select, items.length - 1),
  });
}

function onOrgan(id: string): void {
  if (id === 'back') {
    mode = 'hub';
    ui.hide();
    input.clearEdges();
    return;
  }
  const next = buyUnlock(profile, id);
  if (next) {
    profile = next;
    saveProfile(profile);
    organMessage = t('organ.bought', { name: t(`unlock.${id}.name`) });
  } else {
    organMessage = t('organ.poor');
  }
  showOrgan(ui.selected);
}

/** Scelta dello Strumento prima della run (dal menu o dal Sagrato), con o senza seed. */
function openSetup(from: 'menu' | 'hub', seedText: string | null): void {
  setupFrom = from;
  typedSeed = seedText;
  mode = 'setup';
  setupRow = 1;
  setupChar = charUnlocked(profile.last.character) ? profile.last.character : 'corifea';
  const arr = ARRANGEMENT_BY_ID[profile.last.arrangement];
  setupArr = arr && arr.weapon === weaponId && arrUnlocked(arr.id) ? arr.id : baseArrangement(weaponId);
  showSetup();
}

let setupRow = 1;
let setupChar = 'corifea';
let setupArr = '';

const charUnlocked = (id: string): boolean => {
  const c = CHARACTERS.find((x) => x.id === id);
  return !!c && (!c.unlock || profile.unlocks.includes(c.unlock));
};
const arrUnlocked = (id: string): boolean => {
  const a = ARRANGEMENT_BY_ID[id];
  return !!a && (!a.unlock || profile.unlocks.includes(a.unlock));
};
const charName = (id: string) => t(id === 'corifea' ? 'char.corifea.name' : `unlock.char_${id}.name`);
const charDesc = (id: string) => t(id === 'corifea' ? 'char.corifea.desc' : `unlock.char_${id}.desc`);
const arrName = (id: string) => (ARRANGEMENT_BY_ID[id].unlock ? t(`unlock.arr_${id}.name`) : t('arr.base.name'));
const arrDesc = (id: string) => (ARRANGEMENT_BY_ID[id].unlock ? t(`unlock.arr_${id}.desc`) : t(WEAPONS[ARRANGEMENT_BY_ID[id].weapon].descKey));

/** Disegna il Leggio con le scelte correnti. */
function showSetup(): void {
  const wcol = WEAPONS[weaponId].color;
  const chars = CHARACTERS.map((c) => ({ id: c.id, name: charName(c.id), color: c.tint ?? '#f1e6c0', locked: !charUnlocked(c.id), lockNote: lockNote(c.unlock) }));
  const weapons = WEAPON_IDS.map((id) => ({ id, name: t(WEAPONS[id].nameKey), color: WEAPONS[id].color, locked: false }));
  const arrs = ARRANGEMENTS.filter((a) => a.weapon === weaponId).map((a) => ({ id: a.id, name: arrName(a.id), color: wcol, locked: !arrUnlocked(a.id), lockNote: lockNote(a.unlock) }));
  const desc = setupRow === 0 ? charDesc(setupChar) : setupRow === 1 ? t(WEAPONS[weaponId].descKey) : arrDesc(setupArr);
  const descColor = setupRow === 0 ? CHARACTERS.find((c) => c.id === setupChar)?.tint ?? '#f1e6c0' : wcol;
  const code = typedSeed ? decodeRun(typedSeed) : null;
  if (code) {
    ui.showSetup(
      {
        row: -1, seed: typedSeed, characters: [], character: '', weapons: [], weapon: '', arrangements: [], arrangement: '', heat: { level: 0, locked: true },
        desc: `${t('code.valid', { char: charName(code.character), weapon: t(WEAPONS[code.weapon].nameKey), arr: arrName(code.arrangement), heat: heatLevel(code.heat) })}${isRanked(code, profile.unlocks, heatOpen()) ? '' : `<br>${t('code.unranked')}`}`,
        descColor: '#ffcf5c', code: true,
      },
      () => undefined,
      () => startRun(typedSeed ?? '', weaponId),
    );
    return;
  }
  const lvl = heatLevel(profile.heat);
  const best = profile.heatBest[weaponId];
  const heatDesc = !heatOpen()
    ? t('setup.heat.locked')
    : t('setup.heat.desc', { n: lvl, max: HEAT_MAX, bonus: Math.round(lvl * HEAT_ECHI_PER_LEVEL * 100), best: best === undefined ? t('setup.heat.nobest') : best });
  ui.showSetup(
    {
      row: setupRow, seed: typedSeed, characters: chars, character: setupChar, weapons, weapon: weaponId, arrangements: arrs, arrangement: setupArr,
      desc: setupRow === 3 ? heatDesc : desc, descColor: setupRow === 3 ? '#ff8a3d' : descColor, heat: { level: heatOpen() ? lvl : 0, locked: !heatOpen() },
    },
    (row, id) => {
      setupRow = row;
      if (row === 3) openHeat();
      else pickSetup(row, id);
    },
    () => startRun(typedSeed ?? '', weaponId),
  );
}

/** Come si sblocca una carta del Leggio: costo all'Organo ed eventuale sblocco che serve prima. */
function lockNote(unlock: string | null | undefined): string | undefined {
  const u = unlock ? UNLOCK_BY_ID[unlock] : undefined;
  if (!u) return undefined;
  const missing = (u.requires ?? []).find((r) => !profile.unlocks.includes(r));
  return `${t('setup.lockedCost', { n: u.cost })}${missing ? `<br>${t('setup.lockedAfter', { name: t(`unlock.${missing}.name`) })}` : ''}`;
}

function pickSetup(row: number, id: string): void {
  if (row === 0 && charUnlocked(id)) setupChar = id;
  else if (row === 1 && (WEAPON_IDS as string[]).includes(id)) {
    weaponId = id as WeaponId;
    const arr = ARRANGEMENT_BY_ID[profile.last.arrangement];
    setupArr = arr && arr.weapon === weaponId && arrUnlocked(arr.id) ? arr.id : baseArrangement(weaponId);
  } else if (row === 2 && arrUnlocked(id)) setupArr = id;
  showSetup();
}

/** Il Contrappunto si apre con la prima vittoria. */
const heatOpen = (): boolean => profile.wins > 0;
let heatSel = 0;

function openHeat(): void {
  if (!heatOpen()) {
    showSetup();
    return;
  }
  mode = 'heat';
  showHeat();
}

function showHeat(): void {
  const lvl = heatLevel(profile.heat);
  const best = profile.heatBest[weaponId];
  const m = HEAT_MODS[heatSel];
  const rank = profile.heat[m.id] ?? 0;
  const shown = Math.max(1, rank);
  ui.showHeat(
    {
      rows: HEAT_MODS.map((h) => ({ id: h.id, name: t(`heat.${h.id}.name`), color: h.color, rank: profile.heat[h.id] ?? 0, ranks: h.ranks })),
      sel: heatSel,
      title: t('heat.title', { n: lvl, max: HEAT_MAX }),
      info: t('heat.info', { bonus: Math.round(lvl * HEAT_ECHI_PER_LEVEL * 100), weapon: t(WEAPONS[weaponId].nameKey), best: best === undefined ? t('setup.heat.nobest') : best }),
      desc: `<b style="color:${m.color}">${t(`heat.${m.id}.name`)}</b> · ${t('heat.rank', { r: rank, max: m.ranks })}<br>${t(`heat.${m.id}.desc`, { n: m.show(shown) })}`,
    },
    (i, dir) => {
      heatSel = i;
      changeHeat(i, dir);
    },
  );
}

/** Cambia il grado di un modificatore (gira da capo oltre il massimo, col click). */
function changeHeat(i: number, dir: number, wrap = true): void {
  const m = HEAT_MODS[i];
  const cur = profile.heat[m.id] ?? 0;
  let next = cur + dir;
  if (wrap) next = (next + m.ranks + 1) % (m.ranks + 1);
  profile.heat = clampHeat({ ...profile.heat, [m.id]: next });
  saveProfile(profile);
  showHeat();
}

function closeHeat(): void {
  mode = 'setup';
  input.clearEdges();
  showSetup();
}

/** Sposta la scelta della riga attiva, saltando le voci bloccate. */
function stepSetup(dir: number): void {
  if (setupRow === 3) {
    openHeat();
    return;
  }
  const list: string[] = setupRow === 0
    ? CHARACTERS.filter((c) => charUnlocked(c.id)).map((c) => c.id)
    : setupRow === 1 ? [...WEAPON_IDS] : ARRANGEMENTS.filter((a) => a.weapon === weaponId && arrUnlocked(a.id)).map((a) => a.id);
  const cur = setupRow === 0 ? setupChar : setupRow === 1 ? weaponId : setupArr;
  const i = Math.max(0, list.indexOf(cur));
  pickSetup(setupRow, list[(i + dir + list.length) % list.length]);
}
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
  screen = 'main';
  showScreen();
}

/** Schermata iniziale: la scena del titolo e "premi un tasto". Il primo tasto accende anche l'audio. */
const titleScene = new TitleScene();
let titleBeat = -1;

function showSplash(): void {
  mode = 'splash';
  ui.showSplash(input.usingPad);
}

function leaveSplash(): void {
  audio.init();
  audio.setVolume(T.masterVolume);
  audio.setMuted(profile.settings.muted);
  input.clearEdges();
  showTitle();
}

/** I menu fuori dal gioco vivono sopra la scena del titolo: il mondo non si vede né si simula. */
function menuScene(): boolean {
  return mode === 'splash' || mode === 'title'
    || ((mode === 'setup' || mode === 'heat') && setupFrom === 'menu')
    || (mode === 'codex' && codexFrom === 'menu');
}

const pct = (v: number) => `${Math.round(v * 100)}%`;

/** Disegna la schermata di menu corrente. */
function showScreen(select = 0): void {
  if (screen === 'main') {
    const info = t('menu.profile', { echi: profile.echi, runs: profile.runs, wins: profile.wins });
    const saved = readRunSave();
    const labels: Record<(typeof MAIN_IDS)[number], string> = {
      continue: t('menu.continue'), sagrato: t('menu.play'), newrun: t('menu.newrun'), seedrun: t('menu.seedrun'), challenges: t('menu.challenges'),
      codex: t('codex.title'), options: t('menu.options'), save: t('menu.save'), controls: t('menu.controls'),
    };
    // "Continua" e "Gioca" (il Sagrato) sono le voci principali; ogni voce spiega cosa fa.
    const desc = (id: (typeof MAIN_IDS)[number]): string => {
      if (id !== 'continue' || !saved) return t(`menu.${id}.desc`);
      return t('menu.continue.desc', {
        biome: t(`biome.${saved.info.biome}`), room: saved.info.layer + 1, rooms: saved.info.rooms,
        char: charName(saved.cfg.character), weapon: t(WEAPONS[saved.cfg.weapon].nameKey),
      });
    };
    ui.showMenu(mainIds().map((id) => ({ id, label: labels[id], desc: desc(id), primary: id === 'continue' || id === 'sagrato' })), onMenu, { info, message: menuMessage, select, compact: true });
  } else if (screen === 'challenges') {
    const now = new Date();
    const d = dailyChallenge(now);
    const w = weeklyChallenge(now);
    ui.showMenu([
      { id: 'daily', label: t('chal.daily', { date: `${d.id.slice(7, 9)}/${d.id.slice(5, 7)}` }), desc: challengeDesc(d) },
      { id: 'weekly', label: t('chal.weekly', { week: w.id.slice(6) }), desc: challengeDesc(w) },
      { id: 'back', label: t('menu.back') },
    ], onMenu, { title: t('menu.challenges'), info: t('chal.info'), select });
  } else if (screen === 'controls') {
    showControls(onMenu, select, true);
  } else if (screen === 'options') {
    ui.showMenu(optionItems(), onMenu, { title: t('menu.options'), hint: ui.keys('options.hint'), select, compact: true, grid: false, onAdjust: (id, dir) => {
      adjustOption(id, dir);
      showScreen(ui.menuIds.indexOf(id));
    } });
  } else {
    ui.showMenu([
      { id: 'export', label: t('save.export') },
      { id: 'import', label: t('save.import') },
      { id: 'reset', label: resetArmed ? t('save.confirm') : t('save.reset') },
      { id: 'back', label: t('menu.back') },
    ], onMenu, { title: t('menu.save'), info: t('menu.profile', { echi: profile.echi, runs: profile.runs, wins: profile.wins }), message: menuMessage, select });
  }
}

/** Testo della schermata Comandi sotto i tasti: mouse, gamepad, scorciatoie (gli strumenti di sviluppo solo con `?debug`). */
function controlsInfo(): string {
  return `${t('controls.mouse')}<br>${t('title.pad')}<br>${t(DEBUG ? 'title.tools' : 'title.misc')}`;
}

/** Nome di un tasto per i testi: `plain` per il font dell'HUD (solo lettere e cifre). */
const keyLabel = (code: string | undefined, plain = false): string => (code ? keyName(code, { plain, space: t(plain ? 'key.space.plain' : 'key.space') }) : '—');

/** Nomi dei tasti principali delle azioni, per i suggerimenti e l'HUD. */
function keyParams(plain = false): Record<string, string> {
  const k = profile.settings.keys;
  const out: Record<string, string> = {};
  for (const a of ACTIONS) out[a] = keyLabel(k[a][0], plain);
  const dirs = [k.up[0], k.left[0], k.down[0], k.right[0]].map((c) => keyLabel(c, plain));
  out.move = dirs.every((d) => d.length === 1) ? dirs.join('') : dirs.join('/');
  return out;
}

/** Azione che si sta riassegnando (si aspetta un tasto) e messaggio della schermata Comandi. */
let capturing: Action | null = null;
let controlsMsg = '';

/** Schermata Comandi: un'azione per riga con i suoi tasti; Invio o clic per cambiarli. */
function showControls(onPick: (id: string) => void, select: number, header: boolean): void {
  const k = profile.settings.keys;
  const items = ACTIONS.map((a) => ({
    id: `key:${a}`,
    label: `${t(`act.${a}`)}: ${k[a].length ? k[a].map((c) => keyLabel(c)).join(' / ') : t('controls.none')}`,
    desc: t('controls.row.desc'),
  }));
  items.push({ id: 'keysreset', label: t('controls.reset'), desc: '' }, { id: 'back', label: t('menu.back'), desc: '' });
  const missing = unboundActions(k);
  const message = capturing
    ? t('controls.press', { action: t(`act.${capturing}`) })
    : controlsMsg || (missing.length ? t('controls.missing', { list: missing.map((a) => t(`act.${a}`)).join(', ') }) : '');
  ui.showMenu(items, onPick, { header, title: t('menu.controls'), info: controlsInfo(), infoBelow: true, message, hint: ui.keys('controls.hint'), select, compact: true, grid: false });
}

/** Voce della schermata Comandi scelta (true se gestita: tutto tranne Indietro). */
function onControls(id: string): boolean {
  if (id.startsWith('key:')) {
    capturing = id.slice(4) as Action;
    controlsMsg = '';
    return true;
  }
  if (id === 'keysreset') {
    profile.settings.keys = cloneKeys(DEFAULT_KEYS);
    persistSettings();
    capturing = null;
    controlsMsg = t('controls.resetDone');
    return true;
  }
  capturing = null;
  controlsMsg = '';
  return false;
}

/** Ridisegna la schermata Comandi aperta (dal menu o dalla pausa). */
function redrawControls(): void {
  if (mode === 'pause') showPauseScreen(ui.selected);
  else showScreen(ui.selected);
}

/** Tasto premuto mentre si riassegna un'azione. */
function captureKey(code: string): void {
  const a = capturing;
  if (!a) return;
  if (code === 'Escape') {
    capturing = null;
  } else if (reservedKey(code)) {
    controlsMsg = t('controls.reserved', { key: keyLabel(code) });
    capturing = null;
  } else {
    const prev = actionOf(profile.settings.keys, code);
    profile.settings.keys = bindKey(profile.settings.keys, a, code);
    persistSettings();
    controlsMsg = prev && prev !== a ? t('controls.moved', { key: keyLabel(code), from: t(`act.${prev}`), to: t(`act.${a}`) }) : '';
    capturing = null;
  }
  redrawControls();
}

/** Toglie il tasto secondario della riga selezionata nei Comandi. */
function clearSelectedSecondary(): void {
  const id = ui.menuIds[ui.selected] ?? '';
  if (!id.startsWith('key:')) return;
  profile.settings.keys = clearSecondary(profile.settings.keys, id.slice(4) as Action);
  persistSettings();
  controlsMsg = '';
  redrawControls();
}

/** Voci delle Opzioni (dal menu principale e dalla pausa). */
function optionItems(): { id: string; label: string; desc?: string; meter?: number }[] {
  const s = profile.settings;
  return [
    { id: 'lang', label: `${t('options.lang')}: ${t(`options.lang.${s.lang}`)}` },
    { id: 'volume', label: `${t('options.volume')}: ${pct(s.volume)}`, meter: s.volume },
    { id: 'music', label: `${t('options.music')}: ${pct(s.music)}`, meter: s.music },
    { id: 'sfx', label: `${t('options.sfx')}: ${pct(s.sfx)}`, meter: s.sfx },
    { id: 'muted', label: `${t('options.audio')}: ${t(s.muted ? 'options.off' : 'options.on')}` },
    { id: 'shake', label: `${t('options.shake')}: ${pct(s.shake)}`, desc: t('options.shake.desc'), meter: s.shake },
    { id: 'flash', label: `${t('options.flash')}: ${pct(s.flash)}`, desc: t('options.flash.desc'), meter: s.flash },
    { id: 'palette', label: `${t('options.palette')}: ${t(`options.palette.${s.palette}`)}`, desc: t('options.palette.desc') },
    { id: 'speed', label: `${t('options.speed')}: ${pct(s.speed)}`, desc: t('options.speed.desc') },
    { id: 'bold', label: `${t('options.bold')}: ${t(s.bold ? 'options.on' : 'options.off')}`, desc: t('options.bold.desc') },
    { id: 'aim', label: `${t('options.aim')}: ${s.aim}°`, desc: t('options.aim.desc') },
    { id: 'hints', label: `${t('options.hints')}: ${t(s.hints ? 'options.on' : 'options.off')}`, desc: t('options.hints.desc') },
    { id: 'back', label: t('menu.back') },
  ];
}

function persistSettings(): void {
  saveProfile(profile);
  T.masterVolume = profile.settings.volume;
  audio.setVolume(T.masterVolume);
  audio.setMuted(profile.settings.muted);
  audio.setBusVolume('music', profile.settings.music);
  audio.setBusVolume('sfx', profile.settings.sfx);
  view.shakeScale = profile.settings.shake;
  input.setKeys(profile.settings.keys);
  applyAccessibility();
}

/** Opzioni di accessibilità: lampi, palette, telegrafi, mira (la velocità entra nel ciclo di gioco). */
function applyAccessibility(): void {
  const s = profile.settings;
  T.flashScale = s.flash;
  T.aimAssistDeg = s.aim;
  view.boldTelegraphs = s.bold;
  document.body.classList.remove('cb-protan', 'cb-deutan', 'cb-tritan');
  if (s.palette !== 'normal') document.body.classList.add(`cb-${s.palette}`);
}
const PALETTES = ['normal', 'protan', 'deutan', 'tritan'] as const;
const SPEEDS = [0.6, 0.7, 0.8, 0.9, 1];
const AIMS = [0, 14, 28, 45, 60];
const cycle = <T,>(list: readonly T[], cur: T, dir: number): T => list[(list.indexOf(cur) + (dir === 0 ? 1 : dir) + list.length * 2) % list.length];

/** Cambia un'opzione: `dir` +1/−1 con le frecce, 0 per Invio (avanza). */
function adjustOption(id: string, dir: number): void {
  const s = profile.settings;
  const step = dir === 0 ? 1 : dir;
  // Valori numerici: Invio e clic alzano fino al massimo (niente salto da 100% a 0%); per scendere, freccia sinistra.
  const num = (v: number, by: number) => Math.round(Math.min(1, Math.max(0, v + by * step)) * 100) / 100;
  if (id === 'lang') {
    s.lang = s.lang === 'it' ? 'en' : 'it';
    setLang(s.lang);
  } else if (id === 'volume') {
    s.volume = num(s.volume, 0.1);
  } else if (id === 'music') {
    s.music = num(s.music, 0.1);
  } else if (id === 'sfx') {
    s.sfx = num(s.sfx, 0.1);
  } else if (id === 'muted') {
    s.muted = !s.muted;
  } else if (id === 'shake') {
    s.shake = num(s.shake, 0.25);
  } else if (id === 'flash') {
    s.flash = num(s.flash, 0.25);
  } else if (id === 'palette') {
    s.palette = cycle(PALETTES, s.palette, dir);
  } else if (id === 'speed') {
    s.speed = cycle(SPEEDS, s.speed, dir);
  } else if (id === 'bold') {
    s.bold = !s.bold;
  } else if (id === 'aim') {
    s.aim = cycle(AIMS, s.aim, dir);
  } else if (id === 'hints') {
    s.hints = !s.hints;
    // Riaccenderli significa rivederli tutti dalla prossima run.
    if (s.hints) profile.tutorial = [];
    else clearHints();
  }
  persistSettings();
}

function onMenu(id: string): void {
  const keep = ui.selected;
  if (screen === 'main') {
    menuMessage = '';
    if (id === 'continue') {
      continueRun();
      return;
    }
    if (id === 'sagrato') {
      enterHub();
      return;
    }
    if (id === 'codex') {
      openCodex('menu');
      return;
    }
    if (id === 'newrun' || id === 'seedrun') {
      openSetup('menu', id === 'seedrun' ? '' : null);
      return;
    }
    if (id === 'options' || id === 'save' || id === 'controls' || id === 'challenges') {
      screen = id;
      resetArmed = false;
      showScreen();
      return;
    }
  } else if (screen === 'challenges') {
    if (id === 'daily' || id === 'weekly') {
      const now = new Date();
      launchChallenge(id === 'daily' ? dailyChallenge(now) : weeklyChallenge(now));
      return;
    }
    screen = 'main';
    showScreen(mainAt('challenges'));
    return;
  } else if (screen === 'controls') {
    if (onControls(id)) {
      showScreen(keep);
      return;
    }
    screen = 'main';
    showScreen(mainAt('controls'));
    return;
  } else if (screen === 'options') {
    if (id === 'back') {
      screen = 'main';
      showScreen(mainAt('options'));
      return;
    }
    adjustOption(id, 0);
  } else {
    if (id === 'back') {
      screen = 'main';
      menuMessage = '';
      resetArmed = false;
      showScreen(mainAt('save'));
      return;
    }
    if (id === 'export') {
      const text = exportProfile(profile);
      void navigator.clipboard?.writeText(text).then(
        () => { menuMessage = t('save.exported'); showScreen(0); },
        () => { menuMessage = t('save.exportFail'); showScreen(0); },
      );
      return;
    }
    if (id === 'import') {
      menuMessage = t('save.pasteNow');
    } else if (id === 'reset') {
      if (resetArmed) {
        profile = newProfile(Date.now());
        saveProfile(profile);
        resetArmed = false;
        menuMessage = t('save.resetDone');
      } else {
        resetArmed = true;
        menuMessage = '';
      }
    }
  }
  showScreen(keep);
}

/** Incolla un salvataggio esportato (Ctrl+V nella schermata Salvataggio). */
window.addEventListener('paste', (e) => {
  const text = e.clipboardData?.getData('text') ?? '';
  // Nel campo del seed si incolla anche un codice run.
  if (mode === 'setup' && typedSeed !== null) {
    typedSeed = text.toUpperCase().replace(/[^A-Z0-9-]/g, '').slice(0, 48);
    showSetup();
    return;
  }
  if (mode !== 'title' || screen !== 'save') return;
  try {
    profile = importProfile(text);
    saveProfile(profile);
    setLang(profile.settings.lang);
    persistSettings();
    menuMessage = t('save.imported');
  } catch {
    menuMessage = t('save.importFail');
  }
  showScreen(1);
});

function backFromSetup(): void {
  if (setupFrom === 'hub') {
    mode = 'hub';
    ui.hide();
    input.clearEdges();
    return;
  }
  mode = 'title';
  screen = 'main';
  showScreen(mainAt(typedSeed === null ? 'newrun' : 'seedrun'));
}

/** Configurazione della run in corso (per rigiocarla e per il codice da condividere). */
let runCfg: RunConfig | null = null;
let runRanked = true;

/** Avvia una run: da un codice (configurazione completa) o dalle scelte del Leggio con il seed dato. */
function startRun(raw: string, weapon: WeaponId = weaponId): void {
  const code = decodeRun(raw);
  if (code) {
    launch(code, isRanked(code, profile.unlocks, heatOpen()));
    return;
  }
  weaponId = weapon;
  if (!charUnlocked(setupChar)) setupChar = 'corifea';
  if (!ARRANGEMENT_BY_ID[setupArr] || ARRANGEMENT_BY_ID[setupArr].weapon !== weapon || !arrUnlocked(setupArr)) setupArr = baseArrangement(weapon);
  profile.last.character = setupChar;
  profile.last.arrangement = setupArr;
  saveWeapon(weapon);
  launch({ seed: sanitize(raw) || randomSeed(), character: setupChar, weapon, arrangement: setupArr, heat: heatOpen() ? { ...profile.heat } : {}, pool: poolOf(profile.unlocks) }, true);
}

/** Stessa run, stessa configurazione. */
function replayRun(): void {
  if (runCfg) launch(runCfg, runRanked, runChallenge);
  else startRun(world.seed, world.weapon.id);
}

/** Descrizione di una sfida nel menu: configurazione del giorno o della settimana e stato. */
function challengeDesc(c: Challenge): string {
  const cfg = c.cfg;
  const rec = profile.challenges[c.kind][c.id];
  const setup = t('chal.setup', { char: charName(cfg.character), weapon: t(WEAPONS[cfg.weapon].nameKey), arr: arrName(cfg.arrangement), heat: heatLevel(cfg.heat) });
  if (c.kind === 'daily') return `${setup}<br>${rec ? t('chal.daily.done', { score: rec.score }) : t('chal.daily.new')}`;
  const m = cfg.mutator ?? '';
  return `<b style="color:${MUTATOR_BY_ID[m]?.color ?? '#fff'}">${t(`mutator.${m}.name`)}</b>: ${t(`mutator.${m}.desc`)}<br>${setup}<br>${t('chal.weekly.best', { best: rec ? rec.best : '—' })}`;
}

/** Finale vero: una vittoria con ciascuno dei quattro Strumenti. */
const trueFinalReady = (): boolean => WEAPON_IDS.every((w) => profile.heatBest[w] !== undefined);

/** Epiloghi da mostrare prima del riepilogo: [finale, riga]. */
const EPILOGUE_LINES: Record<string, number> = { primo: 3, vero: 4, alto: 2 };
let epilogue: { id: string; line: number }[] = [];

function showEpilogue(): void {
  const cur = epilogue[0];
  if (!cur) {
    mode = 'summary';
    showSummary();
    return;
  }
  ui.showEpilogue(t(`epilogue.${cur.id}.title`), t(`epilogue.${cur.id}.${cur.line}`), nextEpilogue);
}

function nextEpilogue(): void {
  epilogue.shift();
  input.clearEdges();
  showEpilogue();
}

/** Sfida in corso (null: run normale o da codice). */
let runChallenge: Challenge | null = null;

function launchChallenge(c: Challenge): void {
  launch(c.cfg, true, c);
}

/** Mondo di una run con la sua configurazione. */
function runWorld(cfg: RunConfig, trueFinal: boolean): World {
  return new World(cfg.seed, {
    weapon: cfg.weapon, unlocks: cfg.pool, character: cfg.character, arrangement: cfg.arrangement, heat: cfg.heat, rules: mutatorRules(cfg.mutator),
    trueFinal,
  });
}

/**
 * Una run salvata e lasciata a metà, quando se ne comincia un'altra, conta come abbandonata:
 * il profilo riceve il suo esito (metà degli Echi) invece di perderla in silenzio.
 */
function settleSavedRun(): void {
  const s = readRunSave();
  if (!s) return;
  clearRunSave();
  try {
    const w = runWorld(s.cfg, s.trueFinal);
    w.restore(s.cp);
    const r = applyRun(profile, { ...w.runResult('abandon'), ranked: s.ranked, ...(s.challenge ? { challenge: { kind: s.challenge.kind, id: s.challenge.id } } : {}) });
    profile = r.profile;
    saveProfile(profile);
  } catch {
    // Salvataggio di una versione incompatibile: si lascia perdere.
  }
}

function launch(cfg: RunConfig, ranked: boolean, challenge: Challenge | null = null, resume = false): void {
  if (!resume) settleSavedRun();
  fx.passage.clear();
  audio.init();
  audio.setVolume(T.masterVolume);
  runCfg = cfg;
  runRanked = ranked;
  runChallenge = challenge;
  seed = cfg.seed;
  weaponId = cfg.weapon;
  world = runWorld(cfg, ranked && !challenge && trueFinalReady());
  fx = new Fx();
  history.replaceState(null, '', `?arma=${cfg.weapon}`);
  input.clearEdges();
  acc = 0;
  mode = 'play';
  ui.hide();
}

/** Riprende la run salvata dall'ingresso della stanza in cui era. */
function continueRun(): void {
  const s = readRunSave();
  if (!s) {
    showScreen(0);
    return;
  }
  try {
    launch(s.cfg, s.ranked, s.challenge, true);
    world = runWorld(s.cfg, s.trueFinal);
    world.restore(s.cp);
    ui.toast(t('continue.toast'), t('continue.toast.desc'), '#9be7ff');
  } catch {
    // Salvataggio illeggibile o di una versione incompatibile.
    clearRunSave();
    menuMessage = t('menu.continue.fail');
    showTitle();
  }
}

/** Salva la run all'ingresso di ogni stanza (lo stato è quello di prima che la stanza parta). */
function saveRunNow(): void {
  if (world.mode !== 'run' || !world.checkpoint || !runCfg) return;
  writeRunSave({
    cfg: runCfg, ranked: runRanked, challenge: runChallenge, trueFinal: world.trueFinal, cp: world.checkpoint,
    info: { biome: world.biome.id, layer: world.node.layer, rooms: world.totalRooms, loop: world.loop },
  });
}

/** Dopo il Silenzio: concludere la run o ricominciare da capo (endless). */
function showEncore(select = 0): void {
  mode = 'encore';
  input.clearEdges();
  ui.showMenu(
    [
      { id: 'dacapo', label: t('encore.dacapo'), desc: t('encore.dacapo.desc', { n: world.loop + 1 }) },
      { id: 'fine', label: t('encore.fine'), desc: t('encore.fine.desc') },
    ],
    onEncore,
    { header: false, title: t(world.loop > 0 ? 'encore.title.loop' : 'encore.title', { n: world.loop }), info: t('encore.info'), hint: ui.keys('encore.hint'), select },
  );
}

function onEncore(id: string): void {
  if (id === 'dacapo') {
    world.startLoop();
    mode = 'play';
    ui.hide();
    input.clearEdges();
    acc = 0;
    ui.toast(t('encore.loop', { n: world.loop }), t('encore.loop.desc', { heat: world.heatLevel }), '#ffcf5c');
  } else endRun('victory');
}

function endRun(o: 'victory' | 'dead' | 'abandon'): void {
  clearHints();
  clearRunSave();
  // Nell'endless il Silenzio è già battuto: il riepilogo è quello di una vittoria.
  if (world.loop > 0) o = 'victory';
  outcome = o;
  mode = 'summary';
  const r = applyRun(profile, { ...world.runResult(o), ranked: runRanked, ...(runChallenge ? { challenge: { kind: runChallenge.kind, id: runChallenge.id } } : {}) });
  lastHeatRecord = r.heatRecord > 0;
  lastChallenge = runChallenge && r.score !== undefined
    ? { kind: runChallenge.kind, score: r.score, official: !!r.official, best: r.profile.challenges[runChallenge.kind][runChallenge.id], code: resultCode(runChallenge.id, r.score, o) }
    : null;
  const d = runRanked ? grantDebut(r.profile) : { profile: r.profile, unlocked: null };
  const l = grantLore(d.profile);
  profile = l.profile;
  lastLore = l.found;
  lastEchi = r.echi;
  lastUnlock = d.unlocked;
  saveProfile(profile);
  epilogue = r.endings.flatMap((id) => Array.from({ length: EPILOGUE_LINES[id] ?? 0 }, (_, i) => ({ id, line: i + 1 })));
  if (epilogue.length > 0) {
    mode = 'epilogue';
    showEpilogue();
  } else showSummary();
}
let lastHeatRecord = false;
let lastChallenge: { kind: 'daily' | 'weekly'; score: number; official: boolean; best: { score: number; best: number }; code: string } | null = null;

/** Codice da condividere: il risultato per le sfide, il codice run per le altre. */
function runCode(): string {
  if (runChallenge && lastChallenge) return lastChallenge.code;
  return runCfg ? encodeRun(runCfg) : world.seed;
}

function challengeLine(): string {
  const c = lastChallenge;
  if (!c) return '';
  if (c.kind === 'weekly') return t('summary.chal.weekly', { score: c.score, best: c.best.best });
  return c.official ? t('summary.chal.official', { score: c.score }) : t('summary.chal.practice', { score: c.score, official: c.best.score });
}

function showSummary(): void {
  ui.showSummary(world, outcome, lastEchi, profile.echi, lastUnlock, lastLore, lastHeatRecord, { code: runCode(), ranked: runRanked, challenge: challengeLine() }, summaryAction);
}

/** Azioni del riepilogo (tasti, gamepad e pulsanti). */
function summaryAction(id: string): void {
  if (id === 'replay') replayRun();
  else if (id === 'new') startRun('');
  else if (id === 'hub') enterHub();
  else if (id === 'copy') {
    const code = runCode();
    // L'avviso dice com'è andata davvero: il browser può rifiutare gli appunti (scheda senza focus, permessi).
    const done = navigator.clipboard ? navigator.clipboard.writeText(code) : Promise.reject(new Error('no clipboard'));
    done.then(
      () => ui.toast(t('summary.copied'), code, '#ffcf5c'),
      () => ui.toast(t('save.exportFail'), code, '#ff8a8a'),
    );
  }
}

/** Schermata aperta nella pausa, e abbandono armato (serve una seconda conferma). */
let pauseScreen: 'main' | 'options' | 'controls' = 'main';
let abandonArmed = false;
const PAUSE_IDS = ['resume', 'options', 'controls', 'saveexit', 'abandon'] as const;

function showPauseScreen(select = 0): void {
  if (pauseScreen === 'options') {
    ui.showMenu(optionItems(), onPause, { header: false, title: t('menu.options'), hint: ui.keys('options.hint'), select, compact: true, grid: false, onAdjust: (id, dir) => {
      adjustOption(id, dir);
      showPauseScreen(ui.menuIds.indexOf(id));
    } });
  } else if (pauseScreen === 'controls') {
    showControls(onPause, select, false);
  } else {
    ui.showPause(
      world,
      [
        { id: 'resume', label: t('pause.resume') },
        { id: 'options', label: t('menu.options') },
        { id: 'controls', label: t('menu.controls') },
        { id: 'saveexit', label: t('pause.saveexit'), desc: t('pause.saveexit.desc') },
        { id: 'abandon', label: t(abandonArmed ? 'pause.abandon.confirm' : 'pause.abandon'), desc: t('pause.abandon.desc') },
      ],
      onPause,
      select,
      abandonArmed ? t('pause.abandon.warn') : '',
    );
  }
}

function onPause(id: string): void {
  const keep = ui.selected;
  if (pauseScreen === 'main') {
    if (id === 'resume') setPaused(false);
    else if (id === 'options' || id === 'controls') {
      pauseScreen = id;
      abandonArmed = false;
      showPauseScreen();
    } else if (id === 'saveexit') {
      // La run è già salvata all'ingresso della stanza: si esce e basta.
      clearHints();
      menuMessage = t('pause.saveexit.done');
      showTitle();
    } else if (id === 'abandon') {
      if (abandonArmed) endRun('abandon');
      else {
        abandonArmed = true;
        showPauseScreen(keep);
      }
    }
    return;
  }
  if (pauseScreen === 'controls' && onControls(id)) {
    showPauseScreen(keep);
    return;
  }
  if (id === 'back') {
    const from = pauseScreen;
    pauseScreen = 'main';
    showPauseScreen(PAUSE_IDS.indexOf(from));
    return;
  }
  adjustOption(id, 0);
  showPauseScreen(keep);
}

/** Indietro dalla pausa: da una sottoschermata si torna al menu della pausa, dal menu si riprende. */
function pauseBack(): void {
  if (pauseScreen === 'main') setPaused(false);
  else onPause('back');
}

function setPaused(on: boolean): void {
  if (on && mode === 'play' && world.phase !== 'choice' && world.phase !== 'event') {
    mode = 'pause';
    pauseScreen = 'main';
    abandonArmed = false;
    showPauseScreen();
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
  if (mode === 'title') showScreen(ui.selected);
  else if (mode === 'talk') showTalkLine();
  else if (mode === 'setup') showSetup();
  else if (mode === 'pause') showPauseScreen(ui.selected);
  else if (mode === 'summary') showSummary();
  else if (mode === 'heat') showHeat();
  else if (mode === 'encore') showEncore(ui.selected);
  else if (mode === 'epilogue') showEpilogue();
  else if (mode === 'codex') showCodex();
  else if (mode === 'organ') showOrgan(ui.selected);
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
    } else if (ev.type === 'boonGain') {
      const b = boonText(ev.boon, ev.rarity, ev.level);
      ui.toast(b.name, b.desc, BOON_RARITY_COLOR[ev.rarity], ['boon', ev.boon]);
    } else if (ev.type === 'relicLost') {
      const r = relicText(ev.relic);
      ui.toast(r.name, t('toast.lost'), '#8c95bd', ['relic', ev.relic], true);
    } else if (ev.type === 'roomEnter') {
      saveRunNow();
    } else if (ev.type === 'talk' && mode === 'hub') {
      startTalk(ev.npc);
    } else if (ev.type === 'hubPortal' && mode === 'hub') {
      openSetup('hub', null);
    } else if (ev.type === 'fusion') {
      const r = relicText(ev.into);
      ui.toast(r.name, r.desc, r.color, ['relic', ev.into]);
    }
  }
}

/** Tutorial: suggerimenti in coda (una condizione può avverarsi mentre un altro è a schermo) e quello visibile. */
let hintQueue: string[] = [];
let hintUntil = 0;

function updateHints(): void {
  if (!profile.settings.hints || world.mode !== 'run') return;
  if (world.phase === 'room') {
    for (const h of HINTS) {
      if (profile.tutorial.includes(h.id) || hintQueue.includes(h.id)) continue;
      if (h.when(world, world.events)) hintQueue.push(h.id);
    }
  }
  const now = performance.now();
  if (hintUntil > 0 && now > hintUntil) {
    hintUntil = 0;
    ui.showHint(null);
  }
  if (hintUntil === 0 && hintQueue.length > 0 && world.phase === 'room') {
    const id = hintQueue.shift()!;
    const def = HINTS.find((h) => h.id === id);
    ui.showHint(t(def?.pad && input.usingPad ? `tut.${id}.pad` : `tut.${id}`, keyParams()));
    hintUntil = now + HINT_SECONDS * 1000;
    profile.tutorial = [...profile.tutorial, id];
    saveProfile(profile);
  }
}

function clearHints(): void {
  hintQueue = [];
  hintUntil = 0;
  ui.showHint(null);
}

function simulate(frame: ReturnType<Input['sample']>): void {
  world.step(frame);
  handleUiEvents();
  if (mode === 'play') updateHints();
  fx.consume(world, audio, music);
  world.events.length = 0;
}

window.addEventListener('keydown', (e) => {
  if (e.target instanceof HTMLInputElement || e.repeat) return;
  if (mode === 'splash') {
    if (!e.code.startsWith('F')) {
      e.preventDefault();
      leaveSplash();
    }
    return;
  }
  // Riassegnazione di un tasto: il prossimo tasto premuto va all'azione scelta.
  if (capturing) {
    e.preventDefault();
    captureKey(e.code);
    return;
  }
  if (e.code === 'F1' && DEBUG) {
    e.preventDefault();
    panel.toggle();
    return;
  }
  // Mentre si scrive il seed, L e M sono lettere, non scorciatoie. La lingua non cambia mentre ci si muove
  // (in gioco e al Sagrato): un tasto sfiorato per errore cambierebbe tutti i testi.
  const typing = mode === 'setup' && typedSeed !== null;
  if (e.code === 'KeyL' && !typing && mode !== 'play' && mode !== 'hub') {
    setLang(getLang() === 'it' ? 'en' : 'it');
    profile.settings.lang = getLang();
    saveProfile(profile);
    refreshOverlay();
    return;
  }
  // M (audio) non scatta se in gioco quel tasto è assegnato a un'azione.
  const gameKey = (mode === 'play' || mode === 'hub') && actionOf(profile.settings.keys, e.code) !== null;
  if (e.code === 'KeyM' && !typing && !gameKey) {
    audio.setMuted(!audio.muted);
    profile.settings.muted = audio.muted;
    saveProfile(profile);
    return;
  }
  if (e.ctrlKey || e.metaKey || e.altKey) return;

  if (mode === 'title') {
    const dir = keyDir(e.code);
    if (dir && !(screen === 'options' && dir.dx !== 0)) ui.moveMenu(dir.dx, dir.dy);
    else if (e.code === 'Enter' || e.code === 'Space') onMenu(ui.menuIds[ui.selected]);
    else if (dir && dir.dx !== 0 && screen === 'options') {
      const id = ui.menuIds[ui.selected];
      if (id !== 'back') {
        adjustOption(id, dir.dx);
        showScreen(ui.selected);
      }
    } else if ((e.code === 'Backspace' || e.code === 'Delete') && screen === 'controls') {
      clearSelectedSecondary();
    } else if (e.code === 'Escape' && screen !== 'main') onMenu('back');
    e.preventDefault();
    return;
  }
  if (mode === 'heat') {
    if (e.code === 'ArrowUp' || e.code === 'KeyW') {
      heatSel = (heatSel + HEAT_MODS.length - 1) % HEAT_MODS.length;
      showHeat();
    } else if (e.code === 'ArrowDown' || e.code === 'KeyS') {
      heatSel = (heatSel + 1) % HEAT_MODS.length;
      showHeat();
    } else if (e.code === 'KeyQ' || e.code === 'KeyE' || e.code === 'Tab') {
      heatSel = (heatSel + 8) % HEAT_MODS.length;
      showHeat();
    } else if (e.code === 'ArrowLeft' || e.code === 'KeyA') changeHeat(heatSel, -1, false);
    else if (e.code === 'ArrowRight' || e.code === 'KeyD') changeHeat(heatSel, 1, false);
    else if (e.code === 'KeyR') {
      profile.heat = {};
      saveProfile(profile);
      showHeat();
    } else if (e.code === 'Escape' || e.code === 'Enter' || e.code === 'Space') closeHeat();
    e.preventDefault();
    return;
  }
  if (mode === 'codex') {
    if (e.code === 'ArrowLeft' || e.code === 'KeyA') moveCodex(-1, 0);
    else if (e.code === 'ArrowRight' || e.code === 'KeyD') moveCodex(1, 0);
    else if (e.code === 'ArrowUp' || e.code === 'KeyW') moveCodex(0, -1);
    else if (e.code === 'ArrowDown' || e.code === 'KeyS') moveCodex(0, 1);
    else if (e.code === 'KeyQ' || (e.code === 'Tab' && e.shiftKey)) switchCodexCat(-1);
    else if (e.code === 'KeyE' || e.code === 'Tab') switchCodexCat(1);
    else if (e.code === 'Escape') closeCodex();
    else {
      const n = ['Digit1', 'Digit2', 'Digit3', 'Digit4', 'Digit5', 'Digit6'].indexOf(e.code);
      if (n >= 0) {
        codexCat = n;
        codexIndex = 0;
        showCodex();
      }
    }
    e.preventDefault();
    return;
  }
  if (mode === 'epilogue') {
    if (e.code === 'Enter' || e.code === 'Space' || e.code === 'KeyE' || e.code === 'Escape') nextEpilogue();
    e.preventDefault();
    return;
  }
  if (mode === 'encore') {
    const dir = keyDir(e.code);
    if (dir) ui.moveMenu(dir.dx, dir.dy);
    else if (e.code === 'Enter' || e.code === 'Space') onEncore(ui.menuIds[ui.selected]);
    else if (e.code === 'KeyD') onEncore('dacapo');
    e.preventDefault();
    return;
  }
  if (mode === 'organ') {
    const dir = keyDir(e.code);
    if (dir) ui.moveMenu(dir.dx, dir.dy);
    else if (e.code === 'Enter' || e.code === 'Space') onOrgan(ui.menuIds[ui.selected]);
    else if (e.code === 'Escape') onOrgan('back');
    e.preventDefault();
    return;
  }
  if (mode === 'talk') {
    if (e.code === 'Enter' || e.code === 'Space' || e.code === 'KeyE') nextTalkLine();
    else if (e.code === 'Escape') closeTalk();
    e.preventDefault();
    return;
  }
  if (mode === 'hub') {
    if (e.code === 'Escape') showTitle();
    return;
  }
  if (mode === 'setup') {
    if (e.code === 'Enter') startRun(typedSeed ?? '', weaponId);
    else if (e.code === 'Escape') backFromSetup();
    else if (e.code === 'ArrowLeft') stepSetup(-1);
    else if (e.code === 'ArrowRight') stepSetup(1);
    else if (e.code === 'ArrowUp') {
      setupRow = (setupRow + 3) % 4;
      showSetup();
    } else if (e.code === 'ArrowDown') {
      setupRow = (setupRow + 1) % 4;
      showSetup();
    } else if (typedSeed === null) {
      // 1–9: la carta n della riga attiva (personaggio, Strumento o Arrangiamento).
      const n = e.code.startsWith('Digit') ? Number(e.code.slice(5)) - 1 : -1;
      const row: string[] = setupRow === 0 ? CHARACTERS.map((c) => c.id) : setupRow === 1 ? [...WEAPON_IDS] : setupRow === 2 ? ARRANGEMENTS.filter((a) => a.weapon === weaponId).map((a) => a.id) : [];
      if (n >= 0 && n < row.length) pickSetup(setupRow, row[n]);
    } else if (e.code === 'Backspace') {
      typedSeed = typedSeed.slice(0, -1);
      showSetup();
    } else if (/^[a-zA-Z0-9-]$/.test(e.key) && typedSeed.length < 48) {
      typedSeed += e.key.toUpperCase();
      showSetup();
    }
    e.preventDefault();
    return;
  }
  if (mode === 'pause') {
    const dir = keyDir(e.code);
    const opts = pauseScreen === 'options';
    if (dir && !(opts && dir.dx !== 0)) ui.moveMenu(dir.dx, dir.dy);
    else if (dir && opts) {
      const id = ui.menuIds[ui.selected];
      if (id !== 'back') {
        adjustOption(id, dir.dx);
        showPauseScreen(ui.selected);
      }
    } else if (e.code === 'Enter' || e.code === 'Space') onPause(ui.menuIds[ui.selected]);
    else if ((e.code === 'Backspace' || e.code === 'Delete') && pauseScreen === 'controls') clearSelectedSecondary();
    else if (e.code === 'Escape' || e.code === 'KeyP') pauseBack();
    e.preventDefault();
    return;
  }
  if (mode === 'summary') {
    if (e.code === 'KeyR') summaryAction('replay');
    else if (e.code === 'KeyN') summaryAction('new');
    else if (e.code === 'KeyT' || e.code === 'Escape') summaryAction('hub');
    else if (e.code === 'KeyC') summaryAction('copy');
    return;
  }

  // In gioco.
  if (ui.view === 'choice' || ui.view === 'event') {
    const n = ['Digit1', 'Digit2', 'Digit3'].indexOf(e.code);
    if (n >= 0) pick(n);
    else if (e.code.startsWith('Arrow') && keyDir(e.code)) ui.moveCard(keyDir(e.code)!.dx, keyDir(e.code)!.dy);
    else if (e.code === 'Enter') pick(ui.selected);
    return;
  }
  if (e.code === 'Escape' || e.code === 'KeyP') {
    setPaused(true);
    return;
  }
  if (!DEBUG) return;
  if (e.code === 'F2') {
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

/** Frecce e tasti di movimento scelti nei Comandi come direzione dei menu. */
function keyDir(code: string): { dx: number; dy: number } | null {
  const k = profile.settings.keys;
  if (code === 'ArrowUp' || k.up.includes(code)) return { dx: 0, dy: -1 };
  if (code === 'ArrowDown' || k.down.includes(code)) return { dx: 0, dy: 1 };
  if (code === 'ArrowLeft' || k.left.includes(code)) return { dx: -1, dy: 0 };
  if (code === 'ArrowRight' || k.right.includes(code)) return { dx: 1, dy: 0 };
  return null;
}

function handlePad(): void {
  const edges = input.padEdges;
  // Direzione dei menu: d-pad o levetta, con ripetizione tenendo premuto.
  const nav = input.nav;
  if (edges.length === 0 && !nav) return;
  if (mode === 'splash') {
    if (edges.length > 0) leaveSplash();
    return;
  }
  const has = (b: number) => edges.includes(b);
  const up = nav?.dy === -1;
  const down = nav?.dy === 1;
  const left = nav?.dx === -1;
  const right = nav?.dx === 1;
  if (mode === 'title') {
    if (nav && !(screen === 'options' && nav.dx !== 0)) ui.moveMenu(nav.dx, nav.dy);
    if ((left || right) && screen === 'options' && ui.menuIds[ui.selected] !== 'back') {
      adjustOption(ui.menuIds[ui.selected], left ? -1 : 1);
      showScreen(ui.selected);
    }
    if (has(PAD.A) || has(PAD.START)) onMenu(ui.menuIds[ui.selected]);
    if (has(PAD.B) && screen !== 'main') onMenu('back');
  } else if (mode === 'heat') {
    if (up || down) {
      heatSel = (heatSel + (up ? HEAT_MODS.length - 1 : 1)) % HEAT_MODS.length;
      showHeat();
    }
    if (left) changeHeat(heatSel, -1, false);
    if (right) changeHeat(heatSel, 1, false);
    if (has(PAD.LB) || has(PAD.RB)) {
      heatSel = (heatSel + 8) % HEAT_MODS.length;
      showHeat();
    }
    if (has(PAD.B) || has(PAD.A)) closeHeat();
  } else if (mode === 'codex') {
    if (nav) moveCodex(nav.dx, nav.dy);
    if (has(PAD.LB)) switchCodexCat(-1);
    if (has(PAD.RB)) switchCodexCat(1);
    if (has(PAD.B)) closeCodex();
  } else if (mode === 'epilogue') {
    if (has(PAD.A) || has(PAD.B) || has(PAD.START)) nextEpilogue();
  } else if (mode === 'encore') {
    if (nav) ui.moveMenu(nav.dx, nav.dy);
    if (has(PAD.A)) onEncore(ui.menuIds[ui.selected]);
  } else if (mode === 'organ') {
    if (nav) ui.moveMenu(nav.dx, nav.dy);
    if (has(PAD.A)) onOrgan(ui.menuIds[ui.selected]);
    if (has(PAD.B)) onOrgan('back');
  } else if (mode === 'talk') {
    if (has(PAD.A) || has(PAD.Y)) nextTalkLine();
    if (has(PAD.B)) closeTalk();
  } else if (mode === 'hub') {
    if (has(PAD.START)) showTitle();
  } else if (mode === 'setup') {
    if (left) stepSetup(-1);
    if (right) stepSetup(1);
    if (up || down) {
      setupRow = (setupRow + (up ? 3 : 1)) % 4;
      showSetup();
    }
    if (has(PAD.A) || has(PAD.START)) startRun(typedSeed ?? '', weaponId);
    if (has(PAD.B)) backFromSetup();
  } else if (mode === 'pause') {
    const opts = pauseScreen === 'options';
    if (nav && !(opts && nav.dx !== 0)) ui.moveMenu(nav.dx, nav.dy);
    if ((left || right) && opts && ui.menuIds[ui.selected] !== 'back') {
      adjustOption(ui.menuIds[ui.selected], left ? -1 : 1);
      showPauseScreen(ui.selected);
    }
    if (has(PAD.A)) onPause(ui.menuIds[ui.selected]);
    else if (has(PAD.B)) pauseBack();
    else if (has(PAD.START)) setPaused(false);
  } else if (mode === 'summary') {
    if (has(PAD.A)) summaryAction('replay');
    else if (has(PAD.Y)) summaryAction('new');
    else if (has(PAD.X)) summaryAction('copy');
    else if (has(PAD.START)) summaryAction('hub');
  } else if (ui.view === 'choice' || ui.view === 'event') {
    if (nav) ui.moveCard(nav.dx, nav.dy);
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
  // Gli aiuti dei comandi seguono il dispositivo: cambiando da tastiera a gamepad si ridisegna la schermata.
  if (ui.pad !== input.usingPad) {
    ui.pad = input.usingPad;
    if (ui.view !== 'none' && ui.view !== 'choice' && ui.view !== 'event') refreshOverlay();
  }

  if (mode === 'hub') {
    acc += dt;
    let steps = 0;
    while (acc >= STEP && steps < MAX_STEPS_PER_FRAME && mode === 'hub') {
      simulate(input.sample(world.player.x, world.player.y, world.enemies));
      acc -= STEP;
      steps++;
    }
    if (steps === MAX_STEPS_PER_FRAME) acc = 0;
  } else if (mode === 'play') {
    if (world.phase === 'choice' && ui.view !== 'choice') ui.showChoice(world, pick);
    else if (world.phase === 'event' && ui.view !== 'event') ui.showEvent(world, pick);
    else if (world.phase !== 'choice' && world.phase !== 'event' && (ui.view === 'choice' || ui.view === 'event')) ui.hide();
    acc += dt * (fx.slowmo > 0 ? T.slowmoScale : 1) * profile.settings.speed;
    let steps = 0;
    while (acc >= STEP && steps < MAX_STEPS_PER_FRAME) {
      // Passaggio tra i piani: la stanza si chiude prima che il bioma cambi, e il tempo resta fermo nella discesa.
      if (!fx.passage.stage && world.phase === 'room' && world.biomeTimer === 1) {
        fx.passage.begin(world.biome.id);
        audio.play(SFX.water, 0.8);
      }
      if (fx.passage.holds()) {
        acc = 0;
        break;
      }
      simulate(input.sample(world.player.x, world.player.y, world.enemies));
      acc -= STEP;
      steps++;
    }
    if (steps === MAX_STEPS_PER_FRAME) acc = 0;
    if (world.phase === 'dead' && world.overTicks > 40) endRun('dead');
    else if (world.phase === 'victory' && world.overTicks > 90) showEncore();
  }

  if (mode !== 'pause') fx.update(dt, world);
  const scene = menuScene();
  document.body.classList.toggle('titlescene', scene);
  if (scene) {
    titleScene.draw(renderer.ctx, now);
    // Musica del titolo a 100 battiti al minuto, solo dopo il primo tasto (l'audio parte con un gesto).
    const b = Math.floor(now / 600);
    if (b !== titleBeat) {
      titleBeat = b;
      if (mode !== 'splash' && audio.ctx) music.titleBeat(b);
    }
  } else view.draw(world, fx, mode === 'play' || mode === 'hub' ? acc / STEP : 1, { fps, pad: input.usingPad, echi: profile.echi, debug: DEBUG, keys: { interact: keyParams(true).interact, partitura: keyParams(true).partitura } });
  requestAnimationFrame(frame);
}

window.addEventListener('pointerdown', () => {
  if (mode === 'splash') leaveSplash();
});

// La run si ferma da sola quando la finestra perde il focus (cambio di scheda, Alt+Tab).
const autoPause = (): void => setPaused(true);
window.addEventListener('blur', autoPause);
document.addEventListener('visibilitychange', () => {
  if (document.hidden) autoPause();
});

showSplash();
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
  /** Renderer (misure di prestazioni). */
  get view() {
    return view;
  },
  get fx() {
    return fx;
  },
  /** Legge il gamepad e applica l'input ai menu (verifiche con un gamepad finto anche a pannello nascosto). */
  padTick() {
    input.pollPad();
    handlePad();
  },
  get fps() {
    return fps;
  },
  tuning: T,
  start: startRun,
  /** Chiude la run con un esito (verifiche del riepilogo e del salvataggio). */
  end: endRun,
  talk: startTalk,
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
