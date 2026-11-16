import type { WeaponId } from '../../data/weapons';
import type { WeaponImpl } from './common';
import { diapason } from './diapason';
import { arco } from './arco';
import { campane } from './campane';
import { metronomo } from './metronomo';

export { createWeaponState, isBusy, type WeaponImpl } from './common';

/** Registro degli Strumenti: la logica di ciascuno è nel suo file. */
export const WEAPON_IMPLS: Record<WeaponId, WeaponImpl> = { diapason, arco, campane, metronomo };
