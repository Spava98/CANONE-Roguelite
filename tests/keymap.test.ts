import { describe, expect, it } from 'vitest';
import { ACTIONS, DEFAULT_KEYS, actionOf, bindKey, clearSecondary, keyName, reservedKey, sanitizeKeys, unboundActions } from '../src/engine/keymap';
import { importProfile, exportProfile, newProfile } from '../src/meta/profile';

describe('Tasti personalizzabili', () => {
  it('i tasti predefiniti non si ripetono tra azioni e non sono riservati', () => {
    const all = ACTIONS.flatMap((a) => DEFAULT_KEYS[a]);
    expect(new Set(all).size).toBe(all.length);
    expect(all.some(reservedKey)).toBe(false);
  });

  it('un tasto nuovo diventa il principale, il vecchio principale passa secondo', () => {
    const m = bindKey(DEFAULT_KEYS, 'dash', 'KeyL');
    expect(m.dash).toEqual(['KeyL', 'Space']);
    expect(DEFAULT_KEYS.dash).toEqual(['Space', 'ShiftLeft']);
  });

  it('un tasto già usato passa alla nuova azione e la vecchia lo perde', () => {
    const m = bindKey(DEFAULT_KEYS, 'partitura', 'KeyE');
    expect(m.partitura[0]).toBe('KeyE');
    expect(m.interact).toEqual([]);
    expect(actionOf(m, 'KeyE')).toBe('partitura');
    expect(unboundActions(m)).toEqual(['interact']);
  });

  it('riassegnare lo stesso tasto alla stessa azione lo porta in testa senza doppioni', () => {
    const m = bindKey(DEFAULT_KEYS, 'up', 'ArrowUp');
    expect(m.up).toEqual(['ArrowUp', 'KeyW']);
  });

  it('i tasti riservati (menu, pausa, strumenti) non si assegnano', () => {
    for (const c of ['Escape', 'Enter', 'KeyP', 'Tab', 'F1', 'F12']) {
      expect(reservedKey(c)).toBe(true);
      expect(bindKey(DEFAULT_KEYS, 'attack', c)).toBe(DEFAULT_KEYS);
    }
  });

  it('si può togliere il tasto secondario', () => {
    expect(clearSecondary(DEFAULT_KEYS, 'dash').dash).toEqual(['Space']);
  });

  it('una mappa salvata rovinata torna valida: niente doppioni, niente riservati, predefiniti dove manca', () => {
    const m = sanitizeKeys({ up: ['KeyI', 'Escape'], down: ['KeyI', 'KeyK'], attack: 'KeyJ', dash: [42, 'Space', 'KeyX', 'KeyY'] });
    expect(m.up).toEqual(['KeyI']);
    expect(m.down).toEqual(['KeyK']);
    expect(m.attack).toEqual(DEFAULT_KEYS.attack);
    expect(m.dash).toEqual(['Space', 'KeyX']);
    expect(sanitizeKeys(null)).toEqual(DEFAULT_KEYS);
    const all = ACTIONS.flatMap((a) => m[a]);
    expect(new Set(all).size).toBe(all.length);
  });

  it('i nomi dei tasti sono brevi, e senza simboli per il font dell\'HUD', () => {
    expect(keyName('KeyQ')).toBe('Q');
    expect(keyName('Digit3')).toBe('3');
    expect(keyName('ArrowUp')).toBe('↑');
    expect(keyName('ArrowUp', { plain: true })).toBe('UP');
    expect(keyName('Space', { space: 'Spazio' })).toBe('Spazio');
    expect(keyName('ShiftLeft')).toBe('SHIFT');
    expect(keyName('ControlRight')).toBe('CTRL R');
    expect(keyName('Comma')).toBe(',');
    expect(keyName('Comma', { plain: true })).toBe('COMMA');
  });

  it('il profilo salva i tasti scelti; un profilo vecchio senza tasti prende i predefiniti', () => {
    const p = newProfile(1);
    p.settings.keys = bindKey(p.settings.keys, 'dash', 'KeyL');
    const back = importProfile(exportProfile(p));
    expect(back.settings.keys.dash).toEqual(['KeyL', 'Space']);
    const old = newProfile(1) as unknown as { settings: Record<string, unknown> };
    delete old.settings.keys;
    expect(importProfile(exportProfile(old as never)).settings.keys).toEqual(DEFAULT_KEYS);
  });
});
