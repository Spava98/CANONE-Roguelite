import { t } from '../data/i18n';
import { RELIC_BY_ID, RELIC_RARITY_COLOR } from '../data/relics';
import { BOON_BY_ID, BOON_RARITY_COLOR, TIMBRO_COLOR, boonPower, type BoonRarity } from '../data/boons';
import type { World } from './sim/world';
import { WEAPONS, WEAPON_IDS, type WeaponId } from '../data/weapons';
import { eventOptionValid } from './run/events';
import { VERSION } from '../version';
import { itemIconUrl, type IconKind } from './itemIcons';

/** Icona pixel di un oggetto per l'HTML. */
const ico = (kind: IconKind, id: string, cls = 'ico'): string => `<img class="${cls}" src="${itemIconUrl(kind, id)}" alt="">`;

export type UiView = 'none' | 'title' | 'choice' | 'event' | 'pause' | 'summary';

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
  private toastTimer = 0;

  constructor(private overlay: HTMLElement, private toastEl: HTMLElement) {}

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
    this.view = view;
  }

  showTitle(seed: string, weapon: WeaponId, onStart: (seed: string, weapon: WeaponId) => void): void {
    this.weapon = weapon;
    const cards = WEAPON_IDS.map((id, i) => {
      const d = WEAPONS[id];
      return `<button class="wcard" data-w="${id}" style="--c:${d.color}"><span class="key">${i + 1}</span><span class="name">${t(d.nameKey)}</span><span class="desc">${t(d.descKey)}</span></button>`;
    }).join('');
    this.show(
      `<h1>CANONE</h1>
       <p>${t('title.subtitle')} · v${VERSION}</p>
       <p>${t('title.pitch')}</p>
       <p class="small">${t('title.controls')}</p>
       <p class="small">${t('title.pad')}</p>
       <p class="small">${t('title.tools')}</p>
       <h3>${t('title.weapon')}</h3>
       <div class="weapons">${cards}</div>
       <div class="row"><label>${t('title.seed')} <input id="seed-input" maxlength="16" spellcheck="false" autocomplete="off" placeholder="${t('title.seedPlaceholder')}" value="${esc(seed)}"></label>
       <button id="start-btn">${t('title.start')}</button></div>
       <p class="cta">${t('title.cta')}</p>`,
      'title',
    );
    const input = this.overlay.querySelector('#seed-input') as HTMLInputElement;
    const go = () => onStart(input.value, this.weapon);
    this.overlay.querySelectorAll<HTMLButtonElement>('.wcard').forEach((el) => {
      el.addEventListener('click', () => this.selectWeapon(el.dataset.w as WeaponId));
    });
    this.selectWeapon(weapon);
    (this.overlay.querySelector('#start-btn') as HTMLButtonElement).addEventListener('click', go);
    input.addEventListener('keydown', (e) => {
      if (e.key === 'Enter') go();
      e.stopPropagation();
    });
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
          <span class="key">${i + 1}</span>
          ${ico('boon', o.id, 'ico big')}
          <span class="meta">${t(`rarity.${o.rarity}`)} · ${slot}</span>
          <span class="name">${esc(txt.name)}</span>
          <span class="desc">${esc(txt.desc)}</span>
          <span class="tag${o.replaces ? ' warn' : ''}">${esc(tag)}</span>
        </button>`;
      })
      .join('');
    this.show(
      `<h2 style="color:${TIMBRO_COLOR[c.timbro]}">${t(`choice.title.${c.timbro}`)}</h2>
       <div class="cards">${cards}</div>
       <p class="small">${t('choice.hint')}</p>`,
      'choice',
    );
    this.overlay.querySelectorAll<HTMLButtonElement>('.card').forEach((el) => {
      el.addEventListener('click', () => onPick(Number(el.dataset.i)));
      el.addEventListener('mouseenter', () => this.highlight(Number(el.dataset.i)));
    });
    this.highlight(0);
  }

  selectWeapon(id: WeaponId): void {
    this.weapon = id;
    this.overlay.querySelectorAll<HTMLElement>('.wcard').forEach((el) => el.classList.toggle('sel', el.dataset.w === id));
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
        return `<button class="card${ok ? '' : ' off'}" data-i="${i}" ${ok ? '' : 'disabled'} style="--c:#c8d0ff;--t:#c8d0ff">
          <span class="key">${i + 1}</span>
          <span class="desc">${esc(t(`event.${ev.id}.${o.id}`))}</span>
          ${costs.length ? `<span class="tag warn">${esc(costs.join(' · '))}</span>` : ''}
        </button>`;
      })
      .join('');
    this.show(
      `<h2>${esc(t(`event.${ev.id}.title`))}</h2>
       <p>${esc(t(`event.${ev.id}.text`))}</p>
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
      ? `<div><h3>${t('pause.dissonances')}</h3><ul>${curses
          .map((id) => {
            const r = relicText(id);
            return `<li>${ico('relic', id)}<b style="color:${r.color}">${esc(r.name)}</b><br>${esc(r.desc)}</li>`;
          })
          .join('')}</ul></div>`
      : '';
    const relics = own.length
      ? own
          .map((id) => {
            const r = relicText(id);
            return `<li>${ico('relic', id)}<b style="color:${r.color}">${esc(r.name)}</b> <span class="dim">${esc(r.rarity)}</span><br>${esc(r.desc)}</li>`;
          })
          .join('')
      : `<li class="dim">${t('pause.none')}</li>`;
    const boons = w.boons.length
      ? w.boons
          .map((b) => {
            const d = BOON_BY_ID[b.id];
            const txt = boonText(b.id, b.rarity, b.level);
            return `<li>${ico('boon', b.id)}<b style="color:${TIMBRO_COLOR[d.timbro]}">${esc(txt.name)}</b> <span class="dim">${t(`rarity.${b.rarity}`)} · ${t('choice.level', { n: b.level })}</span><br>${esc(txt.desc)}</li>`;
          })
          .join('')
      : `<li class="dim">${t('pause.none')}</li>`;
    const part = w.partitura
      ? `<div><h3>${t('pause.partitura')}</h3><ul><li>${ico('partitura', w.partitura)}<b style="color:#9be7ff">${esc(t(`partitura.${w.partitura}.name`))}</b><br>${esc(t(`partitura.${w.partitura}.desc`))}</li></ul></div>`
      : '';
    return `<div class="lists">${part}<div><h3>${t('pause.boons')}</h3><ul>${boons}</ul></div><div><h3>${t('pause.relics')}</h3><ul>${relics}</ul></div>${cursesHtml}</div>`;
  }

  showPause(w: World): void {
    this.show(`<h2>${t('pause.title')}</h2>${this.buildList(w)}<p class="small">${t('pause.keys')}</p>`, 'pause');
  }

  showSummary(w: World, outcome: 'victory' | 'dead' | 'abandon'): void {
    const title = outcome === 'victory' ? t('summary.victory') : outcome === 'dead' ? t('summary.dead') : t('summary.abandon');
    const stats = t('summary.stats', {
      room: w.node.layer + 1, rooms: w.totalRooms, time: formatTime(w.tick), kills: w.kills, chords: w.chords, notes: w.notes,
    });
    this.show(
      `<h1 class="${outcome === 'victory' ? 'gold' : ''}">${title}</h1>
       <p>${stats}</p>
       <p>${t('summary.seed', { seed: esc(w.seed) })}</p>
       ${this.buildList(w)}
       <p class="cta">${t('summary.keys')}</p>`,
      'summary',
    );
  }

  toast(title: string, body: string, color: string, icon?: [IconKind, string]): void {
    this.toastEl.innerHTML = `${icon ? ico(icon[0], icon[1], 'ico big') : ''}<b style="color:${color}">${esc(title)}</b><br>${esc(body)}`;
    this.toastEl.classList.add('show');
    window.clearTimeout(this.toastTimer);
    this.toastTimer = window.setTimeout(() => this.toastEl.classList.remove('show'), 3200);
  }
}
