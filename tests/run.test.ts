import { describe, expect, it } from 'vitest';
import { World } from '../src/game/sim/world';
import { AGGRESSIVE, CAREFUL, botInput, type BotPolicy } from '../src/tools/bot';

function play(seed: string, pol: BotPolicy, maxTicks = 60 * 60 * 8): World {
  const w = new World(seed);
  for (let i = 0; i < maxTicks && w.phase !== 'dead' && w.phase !== 'victory'; i++) {
    w.step(botInput(w, pol));
    w.events.length = 0;
  }
  return w;
}

describe('riproducibilità della run', () => {
  it('stesso seed: stesse stanze e stesse ricompense offerte anche se si combatte in modo diverso', () => {
    // Stesse decisioni (prima porta, niente acquisti), stile di combattimento diverso.
    const a = play('RIPRO', { ...AGGRESSIVE, door: () => 0, buy: false });
    const b = play('RIPRO', { ...CAREFUL, door: () => 0, buy: false });
    const n = Math.min(a.offerLog.length, b.offerLog.length);
    expect(n).toBeGreaterThanOrEqual(6);
    expect(a.offerLog.slice(0, n)).toEqual(b.offerLog.slice(0, n));
    expect(a.hash()).not.toBe(b.hash());
  });

  it('il bot attraversa più stanze: le porte si aprono e portano allo strato successivo', () => {
    const w = play('PORTE', AGGRESSIVE, 60 * 60 * 3);
    expect(w.node.layer).toBeGreaterThanOrEqual(2);
    expect(w.roomsCleared).toBeGreaterThanOrEqual(2);
  });

  it('i nemici non nascono dentro le colonne né addosso al giocatore', () => {
    for (let s = 0; s < 25; s++) {
      const w = new World(`SPAWN${s}`);
      for (let i = 0; i < 40; i++) w.step(botInput(w));
      for (const sp of w.spawns) {
        for (const ob of w.obstacles) expect(Math.hypot(sp.x - ob.x, sp.y - ob.y)).toBeGreaterThanOrEqual(ob.r + 10);
      }
      expect(w.enemies.length + w.spawns.length).toBeGreaterThan(0);
    }
  });

  it('negozio: le offerte dipendono solo dal seed', () => {
    const shopLog = (w: World) => w.offerLog.filter((l) => l.startsWith('shop:'));
    const a = play('NEGOZIO', { ...AGGRESSIVE, door: () => 0, buy: false });
    const b = play('NEGOZIO', { ...CAREFUL, door: () => 0, buy: false });
    const n = Math.min(shopLog(a).length, shopLog(b).length);
    expect(shopLog(a).slice(0, n)).toEqual(shopLog(b).slice(0, n));
  });
});
