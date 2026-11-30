/**
 * Tasti della tastiera assegnati alle azioni di gioco. Ogni azione ha fino a due tasti (principale e secondario).
 * Il mouse resta fisso: click sinistro attacca, click destro è lo speciale. Esc, Invio, P, Tab e i tasti F
 * restano ai menu e alla pausa e non si possono assegnare.
 */
export const ACTIONS = ['up', 'down', 'left', 'right', 'attack', 'special', 'dash', 'interact', 'partitura'] as const;
export type Action = (typeof ACTIONS)[number];
export type KeyMap = Record<Action, string[]>;

/** Tasti per azione. */
export const KEY_SLOTS = 2;

export const DEFAULT_KEYS: KeyMap = {
  up: ['KeyW', 'ArrowUp'],
  down: ['KeyS', 'ArrowDown'],
  left: ['KeyA', 'ArrowLeft'],
  right: ['KeyD', 'ArrowRight'],
  attack: ['KeyJ'],
  special: ['KeyF'],
  dash: ['Space', 'ShiftLeft'],
  interact: ['KeyE'],
  partitura: ['KeyQ'],
};

/** Tasti che non si possono assegnare: menu, pausa, strumenti. */
export function reservedKey(code: string): boolean {
  return code === 'Escape' || code === 'Enter' || code === 'NumpadEnter' || code === 'KeyP' || code === 'Tab'
    || /^F\d+$/.test(code) || code === 'MetaLeft' || code === 'MetaRight';
}

export function cloneKeys(m: KeyMap): KeyMap {
  const out = {} as KeyMap;
  for (const a of ACTIONS) out[a] = m[a].slice();
  return out;
}

/**
 * Assegna `code` come tasto principale di `action`: il vecchio principale diventa secondario, il vecchio
 * secondario si perde. Se il tasto era di un'altra azione, lì viene tolto (un tasto fa una cosa sola).
 */
export function bindKey(m: KeyMap, action: Action, code: string): KeyMap {
  if (reservedKey(code)) return m;
  const out = cloneKeys(m);
  for (const a of ACTIONS) if (a !== action) out[a] = out[a].filter((c) => c !== code);
  out[action] = [code, ...out[action].filter((c) => c !== code)].slice(0, KEY_SLOTS);
  return out;
}

/** Toglie il tasto secondario (il principale resta). */
export function clearSecondary(m: KeyMap, action: Action): KeyMap {
  const out = cloneKeys(m);
  out[action] = out[action].slice(0, 1);
  return out;
}

/** Azioni rimaste senza tasti (per avvisare). */
export function unboundActions(m: KeyMap): Action[] {
  return ACTIONS.filter((a) => m[a].length === 0);
}

/** Mappa letta dal salvataggio: tiene solo i tasti validi e non ripetuti; un'azione mancante torna ai predefiniti. */
export function sanitizeKeys(raw: unknown): KeyMap {
  const out = cloneKeys(DEFAULT_KEYS);
  if (!raw || typeof raw !== 'object') return out;
  const seen = new Set<string>();
  for (const a of ACTIONS) {
    const list = (raw as Record<string, unknown>)[a];
    if (!Array.isArray(list)) continue;
    out[a] = list
      .filter((c): c is string => typeof c === 'string' && c.length > 0 && c.length < 32 && !reservedKey(c) && !seen.has(c))
      .slice(0, KEY_SLOTS);
    for (const c of out[a]) seen.add(c);
  }
  // Un tasto predefinito che ora usa un'altra azione non deve restare doppio.
  for (const a of ACTIONS) out[a] = out[a].filter((c) => actionOf(out, c) === a);
  return out;
}

/** Azione di gioco di un tasto, se ce n'è una. */
export function actionOf(m: KeyMap, code: string): Action | null {
  for (const a of ACTIONS) if (m[a].includes(code)) return a;
  return null;
}

const PUNCT: Record<string, string> = {
  Comma: ',', Period: '.', Slash: '/', Semicolon: ';', Quote: "'", BracketLeft: '[', BracketRight: ']',
  Backslash: '\\', Minus: '-', Equal: '=', Backquote: '`', IntlBackslash: '<',
};
const ARROWS: Record<string, [string, string]> = { ArrowUp: ['↑', 'UP'], ArrowDown: ['↓', 'DOWN'], ArrowLeft: ['←', 'LEFT'], ArrowRight: ['→', 'RIGHT'] };
const NAMES: Record<string, string> = {
  Shift: 'SHIFT', Control: 'CTRL', Alt: 'ALT', CapsLock: 'CAPS', Backspace: 'BACKSPACE', Delete: 'DEL', Insert: 'INS',
  Home: 'HOME', End: 'END', PageUp: 'PGUP', PageDown: 'PGDN', ContextMenu: 'MENU',
};

/**
 * Nome breve di un tasto. `plain`: solo lettere, cifre e pochi segni (il font dell'HUD); `space` è il nome
 * tradotto della barra spaziatrice.
 */
export function keyName(code: string, opts: { plain?: boolean; space?: string } = {}): string {
  if (code.startsWith('Key')) return code.slice(3);
  if (code.startsWith('Digit')) return code.slice(5);
  if (code.startsWith('Numpad')) return `NUM${code.slice(6).toUpperCase()}`;
  if (ARROWS[code]) return ARROWS[code][opts.plain ? 1 : 0];
  if (PUNCT[code]) return opts.plain ? code.toUpperCase() : PUNCT[code];
  if (code === 'Space') return opts.space ?? 'SPACE';
  const side = code.endsWith('Right') ? ' R' : '';
  const base = code.replace(/(Left|Right)$/, '');
  return `${NAMES[base] ?? base.toUpperCase()}${side}`;
}
