import type { InputFrame } from '../game/sim/types';
import { T } from '../game/tuning';
import { angDiff } from './math';
import { ACTIONS, DEFAULT_KEYS, actionOf, cloneKeys, type KeyMap } from './keymap';

const MOVE_DEADZONE = 0.22;
const AIM_DEADZONE = 0.35;

/** Pulsanti standard del gamepad. */
export const PAD = { A: 0, B: 1, X: 2, Y: 3, LB: 4, RB: 5, LT: 6, RT: 7, START: 9, UP: 12, DOWN: 13, LEFT: 14, RIGHT: 15 };

/**
 * Tastiera+mouse e gamepad, unificati in un `InputFrame` per tick.
 * I fronti di pressione restano memorizzati finché un tick di simulazione non li consuma,
 * così un click tra due tick non va mai perso.
 */
export class Input {
  private keys = new Set<string>();
  private mouseX = 300;
  private mouseY = 150;
  private mouseAttack = false;
  private attackEdge = false;
  private dashEdge = false;
  private interactEdge = false;
  private specialEdge = false;
  private partituraEdge = false;
  private choose = -1;
  private padAttack = false;
  private padMoveX = 0;
  private padMoveY = 0;
  private padAimX = 0;
  private padAimY = 0;
  private lastAimX = 0;
  private lastAimY = -1;
  private padPrev: boolean[] = [];
  /** Pulsanti del gamepad premuti in questo frame (fronte di salita). */
  padEdges: number[] = [];
  /** Direzione di navigazione dei menu in questo frame (d-pad o levetta sinistra, con ripetizione). */
  nav: { dx: number; dy: number } | null = null;
  private navHeld = '';
  private navNext = 0;
  /** True se l'ultimo dispositivo usato è il gamepad. */
  usingPad = false;
  /** Tasti assegnati alle azioni (personalizzabili nei Comandi). */
  private map: KeyMap = cloneKeys(DEFAULT_KEYS);
  /** Tasti di cui il browser non deve fare l'azione predefinita (scorrere la pagina, cambiare focus). */
  private gameKeys = new Set<string>();

  /** Cambia i tasti delle azioni. */
  setKeys(m: KeyMap): void {
    this.map = cloneKeys(m);
    this.gameKeys = new Set(['Tab', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space', ...ACTIONS.flatMap((a) => this.map[a])]);
    this.keys.clear();
  }

  /** Un tasto dell'azione è tenuto premuto. */
  private down(a: (typeof ACTIONS)[number]): boolean {
    for (const c of this.map[a]) if (this.keys.has(c)) return true;
    return false;
  }

  constructor(canvas: HTMLCanvasElement, toView: (cx: number, cy: number) => { x: number; y: number }) {
    this.setKeys(DEFAULT_KEYS);
    window.addEventListener('keydown', (e) => {
      if (e.target instanceof HTMLInputElement) return;
      if (this.gameKeys.has(e.code)) e.preventDefault();
      if (e.repeat) return;
      this.keys.add(e.code);
      this.usingPad = false;
      const a = actionOf(this.map, e.code);
      if (a === 'attack') this.attackEdge = true;
      else if (a === 'dash') this.dashEdge = true;
      else if (a === 'interact') this.interactEdge = true;
      else if (a === 'special') this.specialEdge = true;
      else if (a === 'partitura') this.partituraEdge = true;
    });
    window.addEventListener('keyup', (e) => this.keys.delete(e.code));
    window.addEventListener('blur', () => {
      this.keys.clear();
      this.mouseAttack = false;
    });
    window.addEventListener('mousemove', (e) => {
      const p = toView(e.clientX, e.clientY);
      this.mouseX = p.x;
      this.mouseY = p.y;
      this.usingPad = false;
    });
    canvas.addEventListener('mousedown', (e) => {
      e.preventDefault();
      this.usingPad = false;
      if (e.button === 0) {
        this.mouseAttack = true;
        this.attackEdge = true;
      } else if (e.button === 2) {
        this.specialEdge = true;
      }
    });
    window.addEventListener('mouseup', (e) => {
      if (e.button === 0) this.mouseAttack = false;
    });
    canvas.addEventListener('contextmenu', (e) => e.preventDefault());
  }

  /** Scelta di un'opzione di menu: passa alla simulazione con il prossimo tick. */
  setChoose(i: number): void {
    this.choose = i;
  }

  /** Da chiamare una volta per frame, prima dei tick. */
  pollPad(): void {
    const pads = navigator.getGamepads ? navigator.getGamepads() : [];
    let pad: Gamepad | null = null;
    for (const g of pads) {
      if (g && g.connected) {
        pad = g;
        break;
      }
    }
    this.padEdges.length = 0;
    this.nav = null;
    if (!pad) {
      this.navHeld = '';
      this.padMoveX = this.padMoveY = this.padAimX = this.padAimY = 0;
      this.padAttack = false;
      return;
    }
    const pressed = pad.buttons.map((b) => b.pressed || b.value > 0.4);
    let any = false;
    pressed.forEach((on, i) => {
      if (on && !this.padPrev[i]) this.padEdges.push(i);
      if (on) any = true;
    });
    this.padPrev = pressed;
    const edge = (i: number) => this.padEdges.includes(i);
    if (edge(PAD.RT) || edge(PAD.X)) this.attackEdge = true;
    if (edge(PAD.A) || edge(PAD.RB) || edge(PAD.LT)) this.dashEdge = true;
    if (edge(PAD.Y)) this.interactEdge = true;
    if (edge(PAD.B)) this.specialEdge = true;
    if (edge(PAD.LB)) this.partituraEdge = true;
    this.padAttack = !!(pressed[PAD.RT] || pressed[PAD.X]);

    const mx = pad.axes[0] ?? 0;
    const my = pad.axes[1] ?? 0;
    const mm = Math.hypot(mx, my);
    if (mm > MOVE_DEADZONE) {
      // Rimappa la zona morta così il movimento parte da zero senza scatti.
      const k = Math.min(1, (mm - MOVE_DEADZONE) / (1 - MOVE_DEADZONE)) / mm;
      this.padMoveX = mx * k;
      this.padMoveY = my * k;
    } else {
      this.padMoveX = this.padMoveY = 0;
    }
    const ax = pad.axes[2] ?? 0;
    const ay = pad.axes[3] ?? 0;
    const am = Math.hypot(ax, ay);
    if (am > AIM_DEADZONE) {
      this.padAimX = ax / am;
      this.padAimY = ay / am;
    } else {
      this.padAimX = this.padAimY = 0;
    }
    if (any || mm > MOVE_DEADZONE || am > AIM_DEADZONE) this.usingPad = true;
    this.updateNav(pressed, mx, my);
  }

  /** D-pad o levetta oltre metà corsa: un passo subito, poi uno ogni 120 ms dopo 350 ms tenendo premuto. */
  private updateNav(pressed: boolean[], sx: number, sy: number): void {
    let dx = (pressed[PAD.RIGHT] ? 1 : 0) - (pressed[PAD.LEFT] ? 1 : 0);
    let dy = (pressed[PAD.DOWN] ? 1 : 0) - (pressed[PAD.UP] ? 1 : 0);
    if (dx === 0 && dy === 0 && Math.hypot(sx, sy) > 0.6) {
      if (Math.abs(sx) > Math.abs(sy)) dx = Math.sign(sx);
      else dy = Math.sign(sy);
    }
    if (dx !== 0 && dy !== 0) dy = 0;
    const key = `${dx},${dy}`;
    const now = performance.now();
    if (dx === 0 && dy === 0) {
      this.navHeld = '';
      return;
    }
    if (key !== this.navHeld) {
      this.navHeld = key;
      this.navNext = now + 350;
      this.nav = { dx, dy };
    } else if (now >= this.navNext) {
      this.navNext = now + 120;
      this.nav = { dx, dy };
    }
  }

  /** Produce l'input di un tick. `targets` serve all'assistenza di mira del gamepad. */
  sample(px: number, py: number, targets: readonly { x: number; y: number; dead: boolean; under: boolean }[]): InputFrame {
    let moveX = 0;
    let moveY = 0;
    let aimX = 0;
    let aimY = 0;
    let held = false;
    let aimDist = 60;

    if (this.usingPad) {
      moveX = this.padMoveX;
      moveY = this.padMoveY;
      held = this.padAttack;
      if (this.padAimX !== 0 || this.padAimY !== 0) {
        aimX = this.padAimX;
        aimY = this.padAimY;
      } else if (moveX !== 0 || moveY !== 0) {
        const m = Math.hypot(moveX, moveY);
        aimX = moveX / m;
        aimY = moveY / m;
      } else {
        aimX = this.lastAimX;
        aimY = this.lastAimY;
      }
      // Assistenza di mira: aggancia il nemico più vicino alla direzione puntata.
      const cone = (T.aimAssistDeg * Math.PI) / 180;
      if (cone > 0) {
        const base = Math.atan2(aimY, aimX);
        let best = cone;
        let bx = 0;
        let by = 0;
        for (const e of targets) {
          if (e.dead || e.under) continue;
          const dx = e.x - px;
          const dy = e.y - py;
          const d = Math.hypot(dx, dy);
          if (d > 130 || d < 1) continue;
          const diff = Math.abs(angDiff(Math.atan2(dy, dx), base));
          if (diff < best) {
            best = diff;
            bx = dx / d;
            by = dy / d;
          }
        }
        if (best < cone) {
          aimX = bx;
          aimY = by;
        }
      }
    } else {
      if (this.down('left')) moveX -= 1;
      if (this.down('right')) moveX += 1;
      if (this.down('up')) moveY -= 1;
      if (this.down('down')) moveY += 1;
      const m = Math.hypot(moveX, moveY);
      if (m > 1) {
        moveX /= m;
        moveY /= m;
      }
      held = this.mouseAttack || this.down('attack');
      const dx = this.mouseX - px;
      const dy = this.mouseY - py;
      const d = Math.hypot(dx, dy);
      if (d > 2) {
        aimX = dx / d;
        aimY = dy / d;
      }
      aimDist = d;
    }

    if (aimX !== 0 || aimY !== 0) {
      this.lastAimX = aimX;
      this.lastAimY = aimY;
    }
    const frame: InputFrame = {
      moveX, moveY, aimX, aimY,
      attackPressed: this.attackEdge, attackHeld: held, dashPressed: this.dashEdge,
      interactPressed: this.interactEdge, specialPressed: this.specialEdge, partituraPressed: this.partituraEdge,
      aimDist, choose: this.choose,
    };
    this.clearEdges();
    return frame;
  }

  clearEdges(): void {
    this.attackEdge = false;
    this.dashEdge = false;
    this.interactEdge = false;
    this.specialEdge = false;
    this.partituraEdge = false;
    this.choose = -1;
  }
}
