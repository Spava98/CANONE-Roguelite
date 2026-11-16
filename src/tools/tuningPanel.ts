import { T, TUNING_META, type TuningKey } from '../game/tuning';

/** Pannello di tuning dal vivo (F1): uno slider per parametro, modifiche immediate. */
export function createTuningPanel(root: HTMLElement, onChange: () => void): { toggle(): void } {
  const defaults = { ...T };
  const inputs = new Map<TuningKey, { input: HTMLInputElement; value: HTMLSpanElement }>();
  const groups = new Map<string, HTMLElement>();

  for (const key of Object.keys(TUNING_META) as TuningKey[]) {
    const [group, min, max, step] = TUNING_META[key];
    let box = groups.get(group);
    if (!box) {
      box = document.createElement('div');
      const h = document.createElement('h2');
      h.textContent = group;
      box.appendChild(h);
      root.appendChild(box);
      groups.set(group, box);
    }
    const label = document.createElement('label');
    const name = document.createElement('span');
    name.textContent = key;
    const value = document.createElement('span');
    value.textContent = String(T[key]);
    value.style.textAlign = 'right';
    const input = document.createElement('input');
    input.type = 'range';
    input.min = String(min);
    input.max = String(max);
    input.step = String(step);
    input.value = String(T[key]);
    input.addEventListener('input', () => {
      T[key] = Number(input.value);
      value.textContent = input.value;
      onChange();
    });
    label.append(name, value, input);
    box.appendChild(label);
    inputs.set(key, { input, value });
  }

  const reset = document.createElement('button');
  reset.textContent = 'Ripristina';
  reset.addEventListener('click', () => {
    for (const [key, ui] of inputs) {
      T[key] = defaults[key];
      ui.input.value = String(defaults[key]);
      ui.value.textContent = String(defaults[key]);
    }
    onChange();
  });
  const copy = document.createElement('button');
  copy.textContent = 'Copia JSON';
  copy.style.marginLeft = '6px';
  copy.addEventListener('click', () => {
    void navigator.clipboard.writeText(JSON.stringify(T, null, 2));
    copy.textContent = 'Copiato';
    setTimeout(() => (copy.textContent = 'Copia JSON'), 1200);
  });
  root.append(reset, copy);

  return { toggle: () => root.classList.toggle('open') };
}
