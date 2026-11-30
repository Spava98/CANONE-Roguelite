import { hasKey, t } from '../data/i18n';
import { RELIC_BY_ID, RELIC_RARITY_COLOR } from '../data/relics';
import { BOON_BY_ID, BOON_RARITY_COLOR, TIMBRO_COLOR, boonPower, type BoonRarity } from '../data/boons';
import type { World } from './sim/world';
import type { WeaponId } from '../data/weapons';
import { eventOptionValid } from './run/events';
import { VERSION } from '../version';
import { itemIconUrl, type IconKind } from './itemIcons';
import { renderPixelText } from '../engine/pixelText';
import { buildSprite } from '../engine/sprites';
import { SPRITES } from '../data/sprites';
import { pickSpatial } from './spatial';
import { npcFrame } from './npcArt';
import { mapNodeIcon } from './render';

const portraitCache = new Map<string, string>();

/** Sprite di un personaggio come immagine (ritratto del dialogo). */
function portraitUrl(id: string, frame = 0): string {
  const key = `${id}:${frame}`;
  let u = portraitCache.get(key);
  if (!u) {
    u = npcFrame(id, frame)?.toDataURL() ?? (SPRITES[id] ? buildSprite(SPRITES[id]).img.toDataURL() : '');
    portraitCache.set(key, u);
  }
  return u;
}

interface PxOpts {
  color?: string;
  /** Ingrandimento in pixel CSS per pixel del font. */
  scale?: number;
  /** Larghezza massima in pixel del font. */
  max?: number;
  align?: 'left' | 'center';
  bold?: string;
  cls?: string;
}

const pxCache = new Map<string, { url: string; w: number; h: number }>();

/** Testo pixel (markup con <kbd>, <b>, <br>) come immagine ingrandita senza sfumature. */
function px(markup: string, o: PxOpts = {}): string {
  const color = o.color ?? '#c4cae6';
  const scale = o.scale ?? 2;
  const key = `${markup}|${color}|${o.max ?? 0}|${o.align ?? 'left'}|${o.bold ?? ''}`;
  let e = pxCache.get(key);
  if (!e) {
    const cv = renderPixelText(markup, { color, bold: o.bold, maxWidth: o.max, align: o.align });
    e = { url: cv.toDataURL(), w: cv.width, h: cv.height };
    pxCache.set(key, e);
  }
  const alt = markup.replace(/<[^>]+>/g, '').replace(/"/g, '');
  return `<img class="px${o.cls ? ` ${o.cls}` : ''}" src="${e.url}" width="${e.w * scale}" height="${e.h * scale}" alt="${alt}">`;
}

/** Icona pixel di un oggetto per l'HTML. */
/** Avvisi in coda al massimo nel carosello, e quanto resta a schermo ognuno (l'ultimo un po' di più). */
const TOAST_MAX = 6;
const TOAST_STEP_MS = 2600;
const TOAST_LAST_MS = 3200;
const mapIconCache = new WeakMap<HTMLCanvasElement, string>();
const mapIconUrl = (n: Parameters<typeof mapNodeIcon>[0]): string => {
  const cv = mapNodeIcon(n);
  let u = mapIconCache.get(cv);
  if (!u) {
    u = cv.toDataURL();
    mapIconCache.set(cv, u);
  }
  return u;
};
const ico = (kind: IconKind, id: string, cls = 'ico'): string => `<img class="${cls}" src="${itemIconUrl(kind, id)}" alt="">`;

/** Azioni del riepilogo, con il tasto e il pulsante del gamepad. */
const SUMMARY_ACTIONS = [
  { id: 'replay', key: 'R', pad: 'A' },
  { id: 'new', key: 'N', pad: 'Y' },
  { id: 'copy', key: 'C', pad: 'X' },
  { id: 'hub', key: 'T', pad: 'Start' },
] as const;

export type UiView = 'none' | 'title' | 'menu' | 'talk' | 'choice' | 'event' | 'pause' | 'summary';

/** Voce del codex. */
export interface CodexEntry {
  icon: string;
  seen: boolean;
  /** Dettaglio (markup pixel) mostrato quando la voce è selezionata. */
  detail: string;
}

/** Stato del codex: categoria, voce selezionata, voci della categoria. */
export interface CodexView {
  cats: { id: string; label: string; found: number; total: number }[];
  cat: number;
  index: number;
  entries: CodexEntry[];
}

/** Colonne della griglia del codex. */
export const CODEX_COLS = 12;

/** Carta del Leggio. */
export interface SetupCard {
  id: string;
  name: string;
  color: string;
  locked: boolean;
  /** Come si sblocca (mostrato sulla carta bloccata). */
  lockNote?: string;
}

/** Stato del Leggio: riga attiva, scelte, descrizione della scelta della riga attiva. */
export interface SetupView {
  row: number;
  seed: string | null;
  characters: SetupCard[];
  character: string;
  weapons: SetupCard[];
  weapon: string;
  arrangements: SetupCard[];
  arrangement: string;
  desc: string;
  descColor: string;
  /** Contrappunto: livello scelto, se è ancora chiuso. */
  heat: { level: number; locked: boolean };
  /** Il seed digitato è un codice run completo: le righe di scelta spariscono. */
  code?: boolean;
}

/** Una riga della schermata del Contrappunto. */
export interface HeatRow {
  id: string;
  name: string;
  color: string;
  rank: number;
  ranks: number;
}

export interface HeatView {
  rows: HeatRow[];
  sel: number;
  title: string;
  info: string;
  desc: string;
}

/** Voce di un menu verticale. */
export interface MenuItem {
  id: string;
  label: string;
  disabled?: boolean;
  /** Descrizione mostrata sotto il menu quando la voce è selezionata. */
  desc?: string;
  /** Valore 0–1 mostrato come barra accanto all'etichetta (volumi, intensità). */
  meter?: number;
  /** Voce principale: più grande e su tutta la larghezza. */
  primary?: boolean;
}

const esc = (s: string): string => s.replace(/[&<>"]/g, (ch) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[ch]!);

export function relicText(id: string): { name: string; desc: string; color: string; rarity: string } {
  const r = RELIC_BY_ID[id];
  return { name: t(`relic.${id}.name`), desc: t(`relic.${id}.desc`), color: RELIC_RARITY_COLOR[r.rarity], rarity: t(`rarity.${r.rarity}`) };
}

/** Testo di un dono con i valori scalati per rarità e livello. */
export function boonText(id: string, rarity: BoonRarity, level: number): { name: string; desc: string } {
  const d = BOON_BY_ID[id];
  const power = boonPower(rarity, level);
  const params: Record<string, number> = {};
  for (const k in d.show) params[k] = Math.max(1, Math.round(d.show[k] * power));
  for (const k in d.fixed) params[k] = d.fixed[k];
  return { name: t(`boon.${id}.name`), desc: t(`boon.${id}.desc`, params) };
}

function formatTime(ticks: number): string {
  const s = Math.floor(ticks / 60);
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`;
}

/** Schermate HTML sopra il canvas: titolo, scelta dei doni, pausa, riepilogo, notifiche. */
export class Ui {
  view: UiView = 'none';
  selected = 0;
  weapon: WeaponId = 'diapason';
  /** L'ultimo dispositivo usato è il gamepad: gli aiuti mostrano i suoi pulsanti. */
  pad = false;
  private toastTimer = 0;
  private toasts: { title: string; body: string; color: string; icon?: [IconKind, string]; lost: boolean }[] = [];
  private toastAt = 0;

  constructor(private overlay: HTMLElement, private toastEl: HTMLElement) {}

  /** Riga d'aiuto dei comandi: la variante `.pad` col gamepad, se esiste. */
  keys(key: string): string {
    return t(this.pad && hasKey(`${key}.pad`) ? `${key}.pad` : key);
  }

  hide(): void {
    this.overlay.classList.add('hidden');
    this.overlay.classList.remove('dim');
    this.overlay.innerHTML = '';
    this.view = 'none';
  }

  private show(html: string, view: UiView, dim = true): void {
    this.overlay.innerHTML = html;
    this.overlay.classList.remove('hidden');
    this.overlay.classList.toggle('dim', dim);
    this.overlay.classList.toggle('talk', view === 'talk');
    this.view = view;
  }

  /** Finestra di dialogo in basso: ritratto, nome e battuta. */
  /** `line`: numero della battuta; il ritratto cambia gesto a ogni battuta. */
  showDialogue(npc: string, color: string, sprite: string, text: string, onNext: () => void, line = 0): void {
    this.show(
      `<div class="dialogue">
         <img class="portrait" src="${portraitUrl(sprite, line)}" alt="">
         <div class="dtext">
           ${px(t(`npc.${npc}`), { color, scale: 3 })}
           ${px(text, { color: '#e8e4d8', max: 250 })}
           <div class="dhint">${px(this.keys('dialogue.hint'), { color: '#6b7299' })}</div>
         </div>
       </div>`,
      'talk',
      false,
    );
    this.overlay.querySelector('.dialogue')?.addEventListener('click', onNext);
  }

  /** Il codex: schede delle categorie, griglia di icone e dettaglio della voce selezionata. */
  showCodex(v: CodexView, onPick: (cat: number, index: number) => void): void {
    const tabs = v.cats
      .map((c, i) => `<button class="ctab${i === v.cat ? ' sel' : ''}" data-cat="${i}">${px(`${c.label} ${c.found}/${c.total}`, { color: i === v.cat ? '#ffcf5c' : '#8c95bd' })}</button>`)
      .join('');
    const grid = v.entries
      .map((e, i) => `<button class="centry${i === v.index ? ' sel' : ''}${e.seen ? '' : ' unseen'}" data-i="${i}"><img src="${e.icon}" alt=""></button>`)
      .join('');
    const cur = v.entries[v.index];
    this.show(
      `<h2>${px(t('codex.title'), { color: '#f1e6c0', scale: 3 })}</h2>
       <div class="ctabs">${tabs}</div>
       <div class="cdetail">${cur ? px(cur.seen ? cur.detail : `<b style="color:#6b7299">${t('codex.unknown')}</b><br>${t('codex.unseen')}`, { color: '#c4cae6', max: 330, align: 'center' }) : ''}</div>
       <div class="cgrid" style="--cols:${CODEX_COLS}">${grid}</div>
       <p class="small">${px(this.keys('codex.hint'), { color: '#8c95bd', align: 'center', max: 360 })}</p>`,
      'menu',
    );
    this.overlay.querySelectorAll<HTMLButtonElement>('.ctab').forEach((el) => el.addEventListener('click', () => onPick(Number(el.dataset.cat), 0)));
    this.overlay.querySelectorAll<HTMLButtonElement>('.centry').forEach((el) => el.addEventListener('click', () => onPick(v.cat, Number(el.dataset.i))));
    this.overlay.querySelector('.centry.sel')?.scrollIntoView({ block: 'nearest' });
  }

  /** Contrappunto: i 16 modificatori con i loro gradi. Click: un grado in più; click destro: uno in meno. */
  showHeat(v: HeatView, onPick: (i: number, dir: number) => void): void {
    const rows = v.rows
      .map((r, i) => {
        const pips = Array.from({ length: r.ranks }, (_, k) => `<span class="pip${k < r.rank ? ' on' : ''}"></span>`).join('');
        return `<button class="hrow${i === v.sel ? ' sel' : ''}${r.rank > 0 ? ' lit' : ''}" data-i="${i}" style="--c:${r.color}">${px(r.name, { color: r.rank > 0 ? r.color : '#8c95bd' })}<span class="pips">${pips}</span></button>`;
      })
      .join('');
    this.show(
      `<h2>${px(v.title, { color: '#ff8a3d', scale: 3 })}</h2>
       <p>${px(v.info, { color: '#c4a6ff', align: 'center', max: 360 })}</p>
       <div class="hlist">${rows}</div>
       <div class="cdetail">${px(v.desc, { color: '#c4cae6', max: 330, align: 'center' })}</div>
       <p class="small">${px(this.keys('heat.hint'), { color: '#8c95bd', align: 'center', max: 360 })}</p>`,
      'menu',
    );
    this.overlay.querySelectorAll<HTMLButtonElement>('.hrow').forEach((el) => {
      el.addEventListener('click', () => onPick(Number(el.dataset.i), 1));
      el.addEventListener('contextmenu', (ev) => {
        ev.preventDefault();
        onPick(Number(el.dataset.i), -1);
      });
    });
  }

  /** Epilogo: una pagina di testo per volta, al centro dello schermo. */
  showEpilogue(title: string, text: string, onNext: () => void): void {
    this.show(
      `<h2>${px(title, { color: '#ffcf5c', scale: 3 })}</h2>
       <p class="epilogue">${px(text, { color: '#f1e6c0', max: 300, align: 'center', scale: 2 })}</p>
       <p class="small">${px(this.keys('epilogue.hint'), { color: '#8c95bd' })}</p>`,
      'summary',
    );
    this.overlay.querySelector('.epilogue')?.addEventListener('click', onNext);
  }

  /** Schermata iniziale: il logo sopra la scena del titolo e l'invito a premere un tasto. */
  showSplash(pad: boolean): void {
    this.show(
      `<div class="splash">
         <h1>${px('CANONE', { color: '#f1e6c0', scale: 10 })}</h1>
         <p>${px(t('splash.tagline'), { color: '#9fe8ff', align: 'center', max: 300 })}</p>
         <p class="cta">${px(t(pad ? 'splash.press.pad' : 'splash.press'), { color: '#ffcf5c', scale: 2 })}</p>
         <p class="small">${px(`v${VERSION}`, { color: '#4a5280' })}</p>
       </div>`,
      'title',
      false,
    );
  }

  /** Testata comune delle schermate di menu. */
  private header(sub = true): string {
    return `<h1>${px('CANONE', { color: '#f1e6c0', scale: 6 })}</h1>${sub ? `<p>${px(`${t('title.subtitle')} · v${VERSION}`, { color: '#aab1cf', align: 'center' })}</p>` : ''}`;
  }

  /** Menu verticale con intestazione e messaggio facoltativi; `onPick` riceve l'id della voce. */
  showMenu(items: MenuItem[], onPick: (id: string) => void, opts: { title?: string; info?: string; message?: string; hint?: string; select?: number; header?: boolean; compact?: boolean; grid?: boolean; extra?: string; onAdjust?: (id: string, dir: number) => void; infoBelow?: boolean } = {}): void {
    this.menuIds = items.map((i) => i.id);
    this.menuDescs = items.map((i) => i.desc ?? '');
    // Opzioni: frecce cliccabili ai lati per diminuire e aumentare.
    const adj = (it: MenuItem, dir: number) => (opts.onAdjust && it.id !== 'back' ? `<span class="madj${dir < 0 ? ' l' : ''}" data-dir="${dir}"></span>` : '');
    const list = items
      .map((it, i) => {
        const label = px(it.label, { color: it.disabled ? '#4a5280' : it.primary ? '#ffcf5c' : '#f1e6c0', scale: opts.compact && !it.primary ? 2 : 3 });
        const meter = it.meter !== undefined ? `<span class="meter"><i style="width:${Math.round(it.meter * 100)}%"></i></span>` : '';
        return `<button class="mitem${it.disabled ? ' off' : ''}${it.primary ? ' primary' : ''}" data-i="${i}" ${it.disabled ? 'disabled' : ''}>${adj(it, -1)}${label}${meter}${adj(it, 1)}</button>`;
      })
      .join('');
    this.show(
      `${opts.header === false ? '' : this.header()}
       ${opts.info && !opts.infoBelow ? `<p>${px(opts.info, { color: '#c4a6ff', align: 'center', max: 360 })}</p>` : ''}
       ${opts.title ? `<h2>${px(opts.title, { color: '#ffcf5c', scale: 3 })}</h2>` : ''}
       <div class="menu${opts.grid ?? opts.compact ? ' grid' : ''}">${list}</div>
       <p id="mdesc"></p>
       ${opts.message ? `<p class="msg">${px(opts.message, { color: '#9dff9a', align: 'center', max: 360 })}</p>` : ''}
       <p class="small">${px(opts.hint ?? this.keys('menu.hint'), { color: '#8c95bd', align: 'center', max: 360 })}</p>
       ${opts.info && opts.infoBelow ? `<p class="small">${px(opts.info, { color: '#8c95bd', align: 'center', max: 400 })}</p>` : ''}
       ${opts.extra ?? ''}`,
      'menu',
    );
    this.overlay.querySelectorAll<HTMLButtonElement>('.mitem').forEach((el) => {
      el.addEventListener('click', (ev) => {
        const a = (ev.target as HTMLElement).closest<HTMLElement>('.madj');
        if (a && opts.onAdjust) opts.onAdjust(this.menuIds[Number(el.dataset.i)], Number(a.dataset.dir));
        else if (!el.disabled) onPick(this.menuIds[Number(el.dataset.i)]);
      });
      el.addEventListener('mouseenter', () => this.highlightMenu(Number(el.dataset.i)));
    });
    this.highlightMenu(opts.select ?? 0);
  }

  /** Voci del menu aperto, in ordine, e loro descrizioni. */
  menuIds: string[] = [];
  private menuDescs: string[] = [];

  /** Indice della voce più vicina nella direzione data, tra gli elementi che corrispondono al selettore. */
  private spatialFrom(selector: string, from: number, dx: number, dy: number): number {
    const els = Array.from(this.overlay.querySelectorAll<HTMLElement>(selector));
    const boxes = els.map((el) => {
      const r = el.getBoundingClientRect();
      return { x: r.left, y: r.top, w: r.width, h: r.height };
    });
    return pickSpatial(boxes, from, dx, dy);
  }

  /** Voci di menu: la direzione porta alla voce vicina (liste e griglie). */
  moveMenu(dx: number, dy: number): void {
    const i = this.spatialFrom('.mitem', this.selected, dx, dy);
    if (i >= 0) this.highlightMenu(i);
  }

  /** Carte dei doni e scelte degli eventi. */
  moveCard(dx: number, dy: number): void {
    const i = this.spatialFrom('.card', this.selected, dx, dy);
    if (i >= 0) this.highlight(i);
  }

  highlightMenu(i: number): void {
    const items = this.overlay.querySelectorAll<HTMLElement>('.mitem');
    if (items.length === 0) return;
    this.selected = (i + items.length) % items.length;
    items.forEach((el, k) => el.classList.toggle('sel', k === this.selected));
    const d = this.overlay.querySelector('#mdesc');
    const text = this.menuDescs[this.selected];
    if (d) d.innerHTML = text ? px(text, { color: '#c4cae6', align: 'center', max: 300 }) : '';
  }

  /** Il Leggio: personaggio, Strumento e Arrangiamento, con l'eventuale seed. */
  showSetup(v: SetupView, onPick: (row: number, id: string) => void, onStart: () => void): void {
    const label = (i: number, key: string) => px(t(key), { color: v.row === i ? '#ffcf5c' : '#8c95bd' });
    const cards = (row: number, list: SetupCard[], current: string) =>
      list
        .map((c) => `<button class="wcard${c.id === current ? ' sel' : ''}${c.locked ? ' off' : ''}" data-row="${row}" data-id="${c.id}" ${c.locked ? 'disabled' : ''} style="--c:${c.locked ? '#2a2f4d' : c.color}">${row === 0 && !c.locked ? `<img class="charpic" src="${portraitUrl(c.id === 'corifea' ? 'corifea' : `char_${c.id}`)}" alt="">` : ''}${px(c.locked ? `${t('setup.locked')}${c.lockNote ? `<br><b style="color:#6b7299">${c.lockNote}</b>` : ''}` : c.name, { color: c.locked ? '#4a5280' : c.color, max: 96, align: 'center' })}</button>`)
        .join('');
    this.show(
      `${this.header(false)}
       ${v.seed !== null ? `<p>${px(t('seed.prompt'), { color: '#c4cae6', align: 'center', max: 360 })}</p><div class="seedfield">${px(v.seed ? `${v.seed}_` : `<b style="color:#4a5280">${t('seed.empty')}</b>_`, { color: '#ffcf5c', scale: v.seed && v.seed.length > 20 ? 2 : 3 })}</div>` : ''}
       ${v.code ? '' : `<div class="setuprow${v.row === 0 ? ' active' : ''}">${label(0, 'setup.character')}<div class="weapons">${cards(0, v.characters, v.character)}</div></div>
       <div class="setuprow${v.row === 1 ? ' active' : ''}">${label(1, 'setup.weapon')}<div class="weapons">${cards(1, v.weapons, v.weapon)}</div></div>
       <div class="setuprow${v.row === 2 ? ' active' : ''}">${label(2, 'setup.arrangement')}<div class="weapons">${cards(2, v.arrangements, v.arrangement)}</div></div>
       <div class="setuprow${v.row === 3 ? ' active' : ''}">${label(3, 'setup.heat')}<div class="weapons">${cards(3, [{ id: 'heat', name: t('setup.heat.card', { n: v.heat.level }), color: v.heat.level > 0 ? '#ff8a3d' : '#c4cae6', locked: v.heat.locked }], v.row === 3 ? 'heat' : '')}</div></div>`}
       <p>${px(v.desc, { color: v.descColor, max: 360, align: 'center' })}</p>
       <div class="row"><button id="start-btn" class="cta">${px(t('title.start'), { color: '#f1e6c0' })}</button></div>
       <p class="small">${px(this.keys('setup.hint'), { color: '#8c95bd', align: 'center', max: 360 })}</p>`,
      'title',
    );
    this.overlay.querySelectorAll<HTMLButtonElement>('.wcard').forEach((el) => {
      el.addEventListener('click', () => {
        if (!el.disabled) onPick(Number(el.dataset.row), el.dataset.id ?? '');
      });
    });
    (this.overlay.querySelector('#start-btn') as HTMLButtonElement).addEventListener('click', onStart);
  }

  showChoice(w: World, onPick: (i: number) => void): void {
    const c = w.choice;
    if (!c) return;
    this.selected = 0;
    const cards = c.options
      .map((o, i) => {
        const d = BOON_BY_ID[o.id];
        const txt = boonText(o.id, o.rarity, o.level);
        const owned = w.boons.find((b) => b.id === o.id);
        const tag = owned
          ? t('choice.level', { n: o.level })
          : o.replaces
            ? t('choice.replaces', { name: boonText(o.replaces, 'common', 1).name })
            : t('choice.new');
        const slot = t(d.slot ? `slot.${d.slot}` : 'slot.passive');
        return `<button class="card" data-i="${i}" style="--c:${BOON_RARITY_COLOR[o.rarity]};--t:${TIMBRO_COLOR[c.timbro]}">
          <span class="key">${px(String(i + 1), { color: '#6b7299' })}</span>
          ${ico('boon', o.id, 'ico big')}
          <span class="meta">${px(`${t(`rarity.${o.rarity}`)} · ${slot}`.toUpperCase(), { color: BOON_RARITY_COLOR[o.rarity] })}</span>
          <span class="name">${px(txt.name, { color: '#f1e6c0', scale: 3, max: 76 })}</span>
          <span class="desc">${px(txt.desc, { max: 114 })}</span>
          <span class="tag">${px(tag, { color: o.replaces ? '#ffab6b' : '#9dff9a', max: 114 })}</span>
        </button>`;
      })
      .join('');
    this.show(
      `<h2>${px(t(`choice.title.${c.timbro}`), { color: TIMBRO_COLOR[c.timbro], scale: 3 })}</h2>
       <div class="cards">${cards}</div>
       <p class="small">${px(this.keys('choice.hint'), { color: '#aab1cf' })}</p>`,
      'choice',
    );
    this.overlay.querySelectorAll<HTMLButtonElement>('.card').forEach((el) => {
      el.addEventListener('click', () => onPick(Number(el.dataset.i)));
      el.addEventListener('mouseenter', () => this.highlight(Number(el.dataset.i)));
    });
    this.highlight(0);
  }

  showEvent(w: World, onPick: (i: number) => void): void {
    const ev = w.event;
    if (!ev) return;
    const opts = ev.options
      .map((o, i) => {
        const ok = eventOptionValid(w, o);
        const costs: string[] = [];
        if (o.cost?.notes) costs.push(t('event.cost.notes', { n: o.cost.notes }));
        if (o.cost?.hp) costs.push(t('event.cost.hp', { n: o.cost.hp }));
        if (o.cost?.relic) costs.push(t('event.cost.relic'));
        // Perché la scelta non si può prendere.
        const lack = ok
          ? ''
          : o.cost?.notes !== undefined && w.notes < o.cost.notes
            ? t('event.lack.notes', { n: o.cost.notes - w.notes })
            : o.cost?.hp !== undefined && w.player.hp <= o.cost.hp
              ? t('event.lack.hp')
              : t('event.lack.relic');
        return `<button class="card${ok ? '' : ' off'}" data-i="${i}" ${ok ? '' : 'disabled'} style="--c:#c8d0ff;--t:#c8d0ff">
          <span class="key">${px(String(i + 1), { color: '#6b7299' })}</span>
          <span class="desc">${px(t(`event.${ev.id}.${o.id}`), { max: 114 })}</span>
          ${costs.length ? `<span class="tag">${px(costs.join(' · '), { color: '#ffab6b', max: 114 })}</span>` : ''}
          ${lack ? `<span class="tag">${px(lack, { color: '#ff8a8a', max: 114 })}</span>` : ''}
        </button>`;
      })
      .join('');
    this.show(
      `<h2>${px(t(`event.${ev.id}.title`), { color: '#f1e6c0', scale: 3 })}</h2>
       <p>${px(t(`event.${ev.id}.text`), { color: '#c4cae6', max: 360, align: 'center' })}</p>
       <div class="cards">${opts}</div>`,
      'event',
    );
    this.overlay.querySelectorAll<HTMLButtonElement>('.card').forEach((el) => {
      el.addEventListener('click', () => {
        if (!el.disabled) onPick(Number(el.dataset.i));
      });
      el.addEventListener('mouseenter', () => this.highlight(Number(el.dataset.i)));
    });
    this.highlight(0);
  }

  highlight(i: number): void {
    const cards = this.overlay.querySelectorAll<HTMLElement>('.card');
    if (cards.length === 0) return;
    this.selected = (i + cards.length) % cards.length;
    cards.forEach((el, k) => el.classList.toggle('sel', k === this.selected));
  }

  private buildList(w: World): string {
    const own = w.relics.filter((id) => RELIC_BY_ID[id].rarity !== 'dissonance');
    const curses = w.relics.filter((id) => RELIC_BY_ID[id].rarity === 'dissonance');
    const cursesHtml = curses.length
      ? `<div><h3>${px(t('pause.dissonances'), { color: '#b05cff' })}</h3><ul>${curses
          .map((id) => {
            const r = relicText(id);
            return `<li>${ico('relic', id)}${px(`<b style="color:${r.color}">${r.name}</b><br>${r.desc}`, { max: 104 })}</li>`;
          })
          .join('')}</ul></div>`
      : '';
    const relics = own.length
      ? own
          .map((id) => {
            const r = relicText(id);
            return `<li>${ico('relic', id)}${px(`<b style="color:${r.color}">${r.name}</b> <b style="color:#6b7299">${r.rarity}</b><br>${r.desc}`, { max: 104 })}</li>`;
          })
          .join('')
      : `<li>${px(t('pause.none'), { color: '#6b7299' })}</li>`;
    const boons = w.boons.length
      ? w.boons
          .map((b) => {
            const d = BOON_BY_ID[b.id];
            const txt = boonText(b.id, b.rarity, b.level);
            return `<li>${ico('boon', b.id)}${px(`<b style="color:${TIMBRO_COLOR[d.timbro]}">${txt.name}</b> <b style="color:#6b7299">${t(`rarity.${b.rarity}`)} · ${t('choice.level', { n: b.level })}</b><br>${txt.desc}`, { max: 104 })}</li>`;
          })
          .join('')
      : `<li>${px(t('pause.none'), { color: '#6b7299' })}</li>`;
    const part = w.partitura
      ? `<div><h3>${px(t('pause.partitura'), { color: '#f1e6c0' })}</h3><ul><li>${ico('partitura', w.partitura)}${px(`<b style="color:#9be7ff">${t(`partitura.${w.partitura}.name`)}</b><br>${t(`partitura.${w.partitura}.desc`)}`, { max: 104 })}</li></ul></div>`
      : '';
    return `<div class="lists">${part}<div><h3>${px(t('pause.boons'), { color: '#f1e6c0' })}</h3><ul>${boons}</ul></div><div><h3>${px(t('pause.relics'), { color: '#f1e6c0' })}</h3><ul>${relics}</ul></div>${cursesHtml}</div>`;
  }

  /** Pausa: menu (riprendi, opzioni, comandi, abbandona) e sotto doni e reliquie della run. */
  showPause(w: World, items: MenuItem[], onPick: (id: string) => void, select = 0, message = ''): void {
    this.showMenu(items, onPick, { header: false, title: t('pause.title'), hint: this.keys('pause.keys'), select, message, extra: `${this.mapHtml(w)}${this.buildList(w)}` });
    this.view = 'pause';
  }

  /** Mappa del bioma: una colonna per strato; oro dove sei, chiaro dove sei passata, bordo azzurro le porte aperte. */
  private mapHtml(w: World): string {
    const visited = new Set(w.path.length > 0 ? w.path : [w.node.id]);
    const doors = new Set(w.doors.map((d) => d.nodeId));
    const cols = w.map.layers
      .map((layer) => `<div class="mcol">${layer
        .map((n) => {
          const cls = n.id === w.node.id ? 'here' : visited.has(n.id) ? 'done' : doors.has(n.id) ? 'next' : n.layer < w.node.layer ? 'past' : '';
          return `<span class="mnode ${cls}${n.cursed ? ' cursed' : ''}"><img src="${mapIconUrl(n)}" alt=""></span>`;
        })
        .join('')}</div>`)
      .join('<i class="mlink"></i>');
    return `<div class="runmapbox"><h3>${px(t('map.title', { biome: t(`biome.${w.biome.id}`) }), { color: '#f1e6c0' })}</h3><div class="runmap">${cols}</div><p class="small">${px(t('map.legend'), { color: '#6b7299', align: 'center', max: 360 })}</p></div>`;
  }

  showSummary(w: World, outcome: 'victory' | 'dead' | 'abandon', echi = 0, totalEchi = 0, unlocked: string | null = null, lore: string[] = [], heatRecord = false, run: { code: string; ranked: boolean; challenge?: string } = { code: w.seed, ranked: true }, onAction: (id: string) => void = () => undefined): void {
    const title = outcome === 'victory' ? t('summary.victory') : outcome === 'dead' ? t('summary.dead') : t('summary.abandon');
    const stats = t('summary.stats', {
      room: w.node.layer + 1, rooms: w.totalRooms, time: formatTime(w.tick), kills: w.kills, chords: w.chords, notes: w.notes,
    });
    this.show(
      `<h1 class="${outcome === 'victory' ? 'gold' : ''}">${px(title, { color: outcome === 'victory' ? '#ffcf5c' : '#f1e6c0', scale: 4 })}</h1>
       <p>${px(stats, { color: '#c4cae6', max: 360, align: 'center' })}</p>
       <p>${px(t('summary.echi', { n: echi, total: totalEchi }), { color: '#c4a6ff' })}</p>
       ${w.loop > 0 ? `<p>${px(t('summary.loops', { n: w.loop }), { color: '#ffcf5c' })}</p>` : ''}
       ${w.chosenHeatLevel > 0 ? `<p>${px(t(heatRecord ? 'summary.heatRecord' : 'summary.heat', { n: w.chosenHeatLevel, weapon: t(w.weapon.nameKey) }), { color: '#ff8a3d' })}</p>` : ''}
       ${unlocked ? `<p>${px(t('summary.unlocked', { name: t(`unlock.${unlocked}.name`) }), { color: '#ffcf5c' })}</p>` : ''}
       ${lore.map((id) => `<p>${px(t('summary.lore', { name: t(`lore.${id}.title`) }), { color: '#9be7ff' })}</p>`).join('')}
       ${run.ranked ? '' : `<p>${px(t('code.unranked'), { color: '#ff8a8a', max: 360, align: 'center' })}</p>`}
       ${run.challenge ? `<p>${px(run.challenge, { color: '#ffcf5c', max: 360, align: 'center' })}</p>` : ''}
       <p>${px(t(run.challenge ? 'summary.result' : 'summary.seed', { seed: esc(run.code) }), { color: '#aab1cf' })}</p>
       ${this.buildList(w)}
       <div class="row sumbtns">${SUMMARY_ACTIONS.map((a) => `<button class="mitem" data-act="${a.id}">${px(`${t(`summary.btn.${a.id}`)} <kbd>${this.pad ? a.pad : a.key}</kbd>`, { color: a.id === 'replay' ? '#ffcf5c' : '#f1e6c0' })}</button>`).join('')}</div>`,
      'summary',
    );
    this.overlay.querySelectorAll<HTMLButtonElement>('.sumbtns button').forEach((el) => el.addEventListener('click', () => onAction(el.dataset.act ?? '')));
  }

  /** Suggerimento del tutorial in alto, sopra il gioco (non lo ferma). */
  showHint(text: string | null): void {
    const el = document.getElementById('hint');
    if (!el) return;
    if (!text) {
      el.classList.remove('show');
      return;
    }
    el.innerHTML = px(`<b style="color:#ffcf5c">${t('tut.title')}</b> · ${text}`, { color: '#e8e4d8', max: 220, align: 'center' });
    el.classList.add('show');
  }

  /**
   * Avviso in basso, a carosello: gli oggetti presi insieme (dono e Partitura iniziali, due reliquie da un evento,
   * reliquia e Dissonanza) passano uno alla volta, con l'indicatore di quanti sono. Un avviso che arriva mentre
   * il carosello gira si mette in coda invece di sostituire quello a schermo.
   */
  toast(title: string, body: string, color: string, icon?: [IconKind, string], lost = false): void {
    if (!this.toastEl.classList.contains('show')) {
      this.toasts = [];
      this.toastAt = 0;
    }
    this.toasts.push({ title, body, color, icon, lost });
    // Coda limitata: se ne arrivano troppe, si saltano le più vecchie non ancora mostrate.
    while (this.toasts.length - this.toastAt > TOAST_MAX) this.toasts.splice(this.toastAt + 1, 1);
    if (this.toasts.length === 1) this.showToast(0);
    else this.drawToast(false);
  }

  private showToast(i: number): void {
    this.toastAt = i;
    this.drawToast(true);
    this.toastEl.classList.add('show');
    window.clearTimeout(this.toastTimer);
    this.toastTimer = window.setTimeout(() => {
      if (this.toastAt + 1 < this.toasts.length) this.showToast(this.toastAt + 1);
      else this.toastEl.classList.remove('show');
    }, this.toastAt + 1 < this.toasts.length ? TOAST_STEP_MS : TOAST_LAST_MS);
  }

  private drawToast(enter: boolean): void {
    const e = this.toasts[this.toastAt];
    if (!e) return;
    const n = this.toasts.length;
    const dots = n > 1
      ? `<div class="tdots">${this.toasts.map((_, k) => `<i class="${k === this.toastAt ? 'on' : k < this.toastAt ? 'seen' : ''}"></i>`).join('')}${px(`${this.toastAt + 1}/${n}`, { color: '#6b7299' })}</div>`
      : '';
    this.toastEl.innerHTML = `<div class="tcard${enter ? ' enter' : ''}${e.lost ? ' lost' : ''}">${e.icon ? ico(e.icon[0], e.icon[1], 'ico big') : ''}${px(`<b style="color:${e.color}">${e.title}</b>${e.body ? `<br>${e.body}` : ''}`, { max: 190, align: 'center' })}</div>${dots}`;
  }
}
