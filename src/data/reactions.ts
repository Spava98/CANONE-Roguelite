import type { EffectDef } from '../game/effects/types';
import type { StatusId } from './statuses';

/**
 * Reazione tra due stati: scatta quando uno dei due viene applicato a un nemico che ha già l'altro.
 * Gli effetti partono prima di consumare gli stati, così possono usarne i cumuli.
 */
export interface ReactionDef {
  id: string;
  a: StatusId;
  b: StatusId;
  consume: StatusId[];
  effects: EffectDef[];
  color: string;
}

export const REACTIONS: ReactionDef[] = [
  {
    id: 'elettrocuzione', a: 'wet', b: 'charge', consume: ['wet', 'charge'], color: '#9be7ff',
    effects: [{ do: 'chain', jumps: 4, damage: 20, range: 90, hitTarget: true }, { do: 'status', status: 'stun', stacks: 1 }],
  },
  {
    id: 'vapore', a: 'wet', b: 'burn', consume: ['wet', 'burn'], color: '#e6f4ff',
    effects: [{ do: 'explode', radius: 34, damage: 6, perStack: 'burn' }],
  },
  {
    id: 'miasma', a: 'burn', b: 'poison', consume: [], color: '#b8e05a',
    effects: [{ do: 'spread', status: 'poison', radius: 50 }],
  },
  {
    id: 'emorragia', a: 'bleed', b: 'poison', consume: ['bleed', 'poison'], color: '#c0304a',
    effects: [{ do: 'strike', damage: 0, perStack: ['bleed', 'poison'], mult: 4 }],
  },
  {
    id: 'squarcio', a: 'stun', b: 'bleed', consume: ['bleed'], color: '#ff6b6b',
    effects: [{ do: 'strike', damage: 0, perStack: 'bleed', mult: 5 }],
  },
  {
    id: 'risonanza', a: 'charge', b: 'mark', consume: ['mark'], color: '#e0c4ff',
    effects: [{ do: 'chain', jumps: 99, damage: 18, range: 220, hitTarget: true, onlyMarked: true }],
  },
  {
    id: 'plasma', a: 'burn', b: 'charge', consume: ['charge'], color: '#ffd0ff',
    effects: [{ do: 'explode', radius: 30, damage: 18 }],
  },
];
