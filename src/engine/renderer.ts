export const VIEW_W = 480;
export const VIEW_H = 270;

/** Canvas a bassa risoluzione ingrandito a multipli interi: pixel netti a qualunque finestra. */
export class Renderer {
  readonly canvas: HTMLCanvasElement;
  readonly ctx: CanvasRenderingContext2D;
  scale = 1;

  constructor(canvas: HTMLCanvasElement) {
    this.canvas = canvas;
    canvas.width = VIEW_W;
    canvas.height = VIEW_H;
    this.ctx = canvas.getContext('2d', { alpha: false })!;
    this.ctx.imageSmoothingEnabled = false;
    this.resize();
    window.addEventListener('resize', () => this.resize());
  }

  resize(): void {
    const fit = Math.min(window.innerWidth / VIEW_W, window.innerHeight / VIEW_H);
    this.scale = fit >= 1 ? Math.floor(fit) : fit;
    this.canvas.style.width = `${Math.round(VIEW_W * this.scale)}px`;
    this.canvas.style.height = `${Math.round(VIEW_H * this.scale)}px`;
  }

  /** Coordinate del puntatore → coordinate di gioco. */
  toView(clientX: number, clientY: number): { x: number; y: number } {
    const r = this.canvas.getBoundingClientRect();
    return { x: ((clientX - r.left) / r.width) * VIEW_W, y: ((clientY - r.top) / r.height) * VIEW_H };
  }
}

export function makeCanvas(w: number, h: number): HTMLCanvasElement {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  return c;
}
