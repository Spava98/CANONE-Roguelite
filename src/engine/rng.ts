/** Hash di stringa a 32 bit (xmur3 ridotto): trasforma un seed testuale in un numero. */
export function hashString(s: string): number {
  let h = 1779033703 ^ s.length;
  for (let i = 0; i < s.length; i++) {
    h = Math.imul(h ^ s.charCodeAt(i), 3432918353);
    h = (h << 13) | (h >>> 19);
  }
  h = Math.imul(h ^ (h >>> 16), 2246822507);
  h = Math.imul(h ^ (h >>> 13), 3266489909);
  return (h ^ (h >>> 16)) >>> 0;
}

/** PRNG sfc32: veloce, deterministico, stato a 128 bit. */
export class Rng {
  private a: number;
  private b: number;
  private c: number;
  private d: number;

  constructor(seed: number) {
    this.a = 0x9e3779b9;
    this.b = 0x243f6a88;
    this.c = seed >>> 0;
    this.d = 1;
    for (let i = 0; i < 15; i++) this.nextU32();
  }

  nextU32(): number {
    const t = (((this.a + this.b) | 0) + this.d) | 0;
    this.d = (this.d + 1) | 0;
    this.a = this.b ^ (this.b >>> 9);
    this.b = (this.c + (this.c << 3)) | 0;
    this.c = (this.c << 21) | (this.c >>> 11);
    this.c = (this.c + t) | 0;
    return t >>> 0;
  }

  /** Stato interno (salvataggio della run). */
  getState(): [number, number, number, number] {
    return [this.a, this.b, this.c, this.d];
  }

  setState(s: readonly number[]): void {
    [this.a, this.b, this.c, this.d] = s;
  }

  /** Float in [0, 1). */
  next(): number {
    return this.nextU32() / 4294967296;
  }

  /** Intero in [0, n). */
  int(n: number): number {
    return Math.floor(this.next() * n);
  }

  range(lo: number, hi: number): number {
    return lo + this.next() * (hi - lo);
  }

  chance(p: number): boolean {
    return this.next() < p;
  }

  pick<T>(arr: readonly T[]): T {
    return arr[this.int(arr.length)];
  }
}

/**
 * Stream indipendenti derivati dallo stesso seed: le azioni del giocatore consumano
 * `combat`, ma non spostano mai `map`, `loot`, `spawn` o `event`. Stesso seed = stessa run.
 */
export interface RngStreams {
  map: Rng;
  loot: Rng;
  spawn: Rng;
  event: Rng;
  combat: Rng;
}

export function makeStreams(seed: string): RngStreams {
  const s = (name: string) => new Rng(hashString(`${seed}::${name}`));
  return { map: s('map'), loot: s('loot'), spawn: s('spawn'), event: s('event'), combat: s('combat') };
}

const SEED_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/** Seed leggibile e condivisibile (8 caratteri senza simboli ambigui). */
export function randomSeed(): string {
  const buf = new Uint32Array(8);
  crypto.getRandomValues(buf);
  let out = '';
  for (let i = 0; i < 8; i++) out += SEED_ALPHABET[buf[i] % SEED_ALPHABET.length];
  return out;
}
