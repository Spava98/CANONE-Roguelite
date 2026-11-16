import { World } from '../game/sim/world';
import { botInput } from './bot';
import { WEAPON_IDS } from '../data/weapons';
const c: Record<string, number> = {};
const bump = (k: string) => (c[k] = (c[k] ?? 0) + 1);
for (let i = 0; i < 100; i++) {
  const w = new World(`CENSO${i}`, { weapon: WEAPON_IDS[i % 4] });
  for (let t = 0; t < 60 * 60 * 25 && w.phase !== 'dead' && w.phase !== 'victory'; t++) {
    w.step(botInput(w));
    for (const ev of w.events) {
      if (ev.type === 'partitura') bump('partitura usata');
      if (ev.type === 'eventDone') bump(`evento ${ev.id}/${ev.option}`);
      if (ev.type === 'secretOpen') bump('crepa aperta');
      if (ev.type === 'roomEnter' && ev.kind === 'secret') bump('stanza segreta');
      if (ev.type === 'enemyDie') { const e = w.enemies.find(() => false); void e; }
      if (ev.type === 'fusion') bump(`fusione ${ev.into}`);
      if (ev.type === 'reaction') bump(`reazione ${ev.id}`);
    }
    w.events.length = 0;
  }
  for (const l of w.offerLog) if (l.startsWith('curse:')) bump('dissonanza da porta');
  if (w.partitura) bump('run con partitura');
}
console.log(Object.entries(c).sort().map(([k, v]) => `${k}: ${v}`).join('\n'));
