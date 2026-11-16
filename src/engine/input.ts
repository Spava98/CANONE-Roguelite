import type { InputFrame } from '../game/sim/types';
import { T } from '../game/tuning';
import { angDiff } from './math';

const MOVE_DEADZONE = 0.22;
const AIM_DEADZONE = 0.35;
const GAME_KEYS = new Set(['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'KeyW', 'KeyA', 'KeyS', 'KeyD', 'KeyJ', 'KeyK', 'ShiftLeft']);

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
  private padAttack = false;
  private padDash = false;
  private padMoveX = 0;
  private padMoveY = 0;
  private padAimX = 0;
  private padAimY = 0;
  private lastAimX = 1;
  private lastAimY = 0;
  /** True se l'ultimo dispositivo usato è il gamepad. */
  usingPad = false;
  /** Fronte di un qualunque pulsante del gamepad (per avviare o riprovare). */
  padAnyEdge = false;
  private padAnyPrev = false;

  constructor(canvas: HTMLCanvasElement, toView: (cx: number, cy: number) => { x: number; y: number }) {
    window.addEventListener('keydown', (e) => {
      if (GAME_KEYS.has(e.code)) e.preventDefault();
      if (e.repeat) return;
      this.keys.add(e.code);
      this.usingPad = false;
      if (e.code === 'KeyJ') this.attackEdge = true;
      if (e.code === 'Space' || e.code === 'ShiftLeft' || e.code === 'KeyK') this.dashEdge = true;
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
        this.dashEdge = true;
      }
    });
    window.addEventListener('mouseup', (e) => {
      if (e.button === 0) this.mouseAttack = false;
    });
    canvas.addEventListener('contextmenu', (e) => e.preventDefault());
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
    this.padAnyEdge = false;
    if (!pad) {
      this.padMoveX = this.padMoveY = this.padAimX = this.padAimY = 0;
      this.padAttack = false;
      return;
    }
    const b = (i: number) => !!pad!.buttons[i] && (pad!.buttons[i].pressed || pad!.buttons[i].value > 0.4);
    const attack = b(7) || b(2);
    const dash = b(0) || b(5) || b(6);
    if (attack && !this.padAttack) this.attackEdge = true;
    if (dash && !this.padDash) this.dashEdge = true;
    this.padAttack = attack;
    this.padDash = dash;
    const any = attack || dash || b(1) || b(3) || b(9);
    if (any && !this.padAnyPrev) this.padAnyEdge = true;
    this.padAnyPrev = any;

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
  }

  /** Produce l'input di un tick. `targets` serve all'assistenza di mira del gamepad. */
  sample(px: number, py: number, targets: readonly { x: number; y: number; dead: boolean }[]): InputFrame {
    let moveX = 0;
    let moveY = 0;
    let aimX = 0;
    let aimY = 0;
    let held = false;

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
          if (e.dead) continue;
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
      const k = this.keys;
      if (k.has('KeyA') || k.has('ArrowLeft')) moveX -= 1;
      if (k.has('KeyD') || k.has('ArrowRight')) moveX += 1;
      if (k.has('KeyW') || k.has('ArrowUp')) moveY -= 1;
      if (k.has('KeyS') || k.has('ArrowDown')) moveY += 1;
      const m = Math.hypot(moveX, moveY);
      if (m > 1) {
        moveX /= m;
        moveY /= m;
      }
      held = this.mouseAttack || k.has('KeyJ');
      const dx = this.mouseX - px;
      const dy = this.mouseY - py;
      const d = Math.hypot(dx, dy);
      if (d > 2) {
        aimX = dx / d;
        aimY = dy / d;
      }
    }

    if (aimX !== 0 || aimY !== 0) {
      this.lastAimX = aimX;
      this.lastAimY = aimY;
    }
    const frame: InputFrame = { moveX, moveY, aimX, aimY, attackPressed: this.attackEdge, attackHeld: held, dashPressed: this.dashEdge };
    this.attackEdge = false;
    this.dashEdge = false;
    return frame;
  }

  clearEdges(): void {
    this.attackEdge = false;
    this.dashEdge = false;
  }
}
