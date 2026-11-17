/**
 * Navigazione spaziale dei menu: da una voce, la direzione (d-pad, levetta o frecce) porta alla voce
 * più vicina in quella direzione, guardando la posizione a schermo. Funziona per liste, griglie e file
 * di carte senza sapere com'è fatto il layout. Se in quella direzione non c'è nulla, si riparte dal lato
 * opposto (come scorrere una lista in tondo).
 */
export interface Box {
  x: number;
  y: number;
  w: number;
  h: number;
}

export function pickSpatial(boxes: readonly Box[], from: number, dx: number, dy: number): number {
  if (boxes.length === 0) return -1;
  const cur = boxes[Math.max(0, Math.min(boxes.length - 1, from))];
  const cx = cur.x + cur.w / 2;
  const cy = cur.y + cur.h / 2;
  let best = -1;
  let bestScore = Infinity;
  boxes.forEach((b, i) => {
    if (i === from) return;
    const bx = b.x + b.w / 2 - cx;
    const by = b.y + b.h / 2 - cy;
    // Avanzamento nella direzione scelta e scarto di lato: lo scarto pesa di più, così si resta in riga/colonna.
    const along = bx * dx + by * dy;
    const side = Math.abs(bx * dy - by * dx);
    if (along <= 1) return;
    const score = along + side * 2.5;
    if (score < bestScore) {
      bestScore = score;
      best = i;
    }
  });
  if (best >= 0) return best;
  // Niente in quella direzione: si va al più lontano dalla parte opposta, nella stessa riga o colonna.
  boxes.forEach((b, i) => {
    if (i === from) return;
    const bx = b.x + b.w / 2 - cx;
    const by = b.y + b.h / 2 - cy;
    const along = bx * dx + by * dy;
    const side = Math.abs(bx * dy - by * dx);
    if (along >= -1) return;
    const score = along + side * 2.5;
    if (score < bestScore) {
      bestScore = score;
      best = i;
    }
  });
  return best >= 0 ? best : from;
}
