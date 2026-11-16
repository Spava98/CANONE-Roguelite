import type { BoonRarity } from './boons';

/** Conseguenza di una scelta in un evento. */
export type Outcome =
  | { kind: 'healFrac'; frac: number }
  | { kind: 'damage'; amount: number }
  | { kind: 'maxHp'; amount: number }
  | { kind: 'notes'; amount: number }
  | { kind: 'relic'; rarity?: 'common' | 'rare' | 'legendary' }
  | { kind: 'dissonance' }
  | { kind: 'removeDissonance' }
  | { kind: 'boon'; rarity?: BoonRarity }
  | { kind: 'partitura' }
  | { kind: 'loseRelic' }
  /** Una stanza élite qui e ora; la ricompensa arriva quando la liberi. */
  | { kind: 'fight'; reward: Outcome[] }
  | { kind: 'gamble'; chance: number; win: Outcome[]; lose: Outcome[] };

export interface EventOption {
  id: string;
  /** Requisiti e costi pagati prima delle conseguenze. */
  cost?: { notes?: number; hp?: number; relic?: boolean };
  outcomes: Outcome[];
}

/** Evento: testo in i18n (`event.<id>.title`, `.text`, `.<opzione>`). L'ultima opzione è sempre "lascia". */
export interface EventDef {
  id: string;
  options: EventOption[];
}

const LEAVE: EventOption = { id: 'lascia', outcomes: [] };

export const EVENTS: EventDef[] = [
  {
    id: 'organista_cieco',
    options: [
      { id: 'ascolta', outcomes: [{ kind: 'healFrac', frac: 0.3 }] },
      { id: 'ruba', outcomes: [{ kind: 'notes', amount: 60 }, { kind: 'dissonance' }] },
      { id: 'suona', cost: { hp: 15 }, outcomes: [{ kind: 'boon', rarity: 'rare' }] },
    ],
  },
  {
    id: 'fonte_torbida',
    options: [
      { id: 'bevi', outcomes: [{ kind: 'healFrac', frac: 1 }, { kind: 'dissonance' }] },
      { id: 'riempi', outcomes: [{ kind: 'partitura' }] },
      LEAVE,
    ],
  },
  {
    id: 'spartito_proibito',
    options: [
      { id: 'leggi', outcomes: [{ kind: 'relic', rarity: 'legendary' }, { kind: 'dissonance' }] },
      { id: 'brucia', outcomes: [{ kind: 'notes', amount: 40 }] },
      LEAVE,
    ],
  },
  {
    id: 'coro_dei_muti',
    options: [
      { id: 'dona', outcomes: [{ kind: 'maxHp', amount: -15 }, { kind: 'relic', rarity: 'rare' }, { kind: 'relic', rarity: 'common' }] },
      { id: 'ascolta', outcomes: [{ kind: 'healFrac', frac: 0.2 }] },
      LEAVE,
    ],
  },
  {
    id: 'scommessa',
    options: [
      { id: 'punta', cost: { notes: 50 }, outcomes: [{ kind: 'gamble', chance: 0.5, win: [{ kind: 'relic', rarity: 'rare' }, { kind: 'notes', amount: 50 }], lose: [] }] },
      LEAVE,
    ],
  },
  {
    id: 'specchio_nero',
    options: [
      { id: 'affronta', outcomes: [{ kind: 'fight', reward: [{ kind: 'relic', rarity: 'legendary' }] }] },
      LEAVE,
    ],
  },
  {
    id: 'mercante_d_ombre',
    options: [
      { id: 'scambia', cost: { relic: true }, outcomes: [{ kind: 'loseRelic' }, { kind: 'relic', rarity: 'rare' }] },
      { id: 'vendi', outcomes: [{ kind: 'maxHp', amount: -25 }, { kind: 'relic', rarity: 'legendary' }] },
      LEAVE,
    ],
  },
  {
    id: 'pozzo_dei_desideri',
    options: [
      { id: 'note', cost: { notes: 30 }, outcomes: [{ kind: 'healFrac', frac: 0.25 }, { kind: 'removeDissonance' }] },
      { id: 'reliquia', cost: { relic: true }, outcomes: [{ kind: 'loseRelic' }, { kind: 'boon', rarity: 'epic' }] },
      LEAVE,
    ],
  },
  {
    id: 'cantore_ferito',
    options: [
      { id: 'aiuta', cost: { hp: 20 }, outcomes: [{ kind: 'partitura' }, { kind: 'boon', rarity: 'rare' }] },
      { id: 'finisci', outcomes: [{ kind: 'notes', amount: 50 }, { kind: 'dissonance' }] },
      LEAVE,
    ],
  },
  {
    id: 'metronomo_infranto',
    options: [
      { id: 'ripara', cost: { notes: 40 }, outcomes: [{ kind: 'relic', rarity: 'rare' }] },
      { id: 'pezzi', cost: { hp: 10 }, outcomes: [{ kind: 'relic', rarity: 'common' }, { kind: 'relic', rarity: 'common' }] },
      LEAVE,
    ],
  },
];

export const EVENT_BY_ID: Record<string, EventDef> = Object.fromEntries(EVENTS.map((e) => [e.id, e]));
