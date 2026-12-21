-- Programma dei fotogrammi degli eroi, condiviso da heroes.lua (il corpo) e costumes.lua (i costumi delle
-- reliquie): così un cappello sale e scende con la testa e una collana segue il busto, fotogramma per fotogramma.
-- hy/ty: dy di testa/busto; hx/tx: dx (piega in avanti nello scatto); legs: variante delle gambe.

local S = {}

S.W, S.H = 16, 19 -- sprite: testa 0..10, busto 11..15, gambe 16..18

S.SCHEDULE = {
  { tag = "idle", ms = 260, hy = 0, ty = 0, legs = "stand" },
  { tag = "idle", ms = 160, hy = 1, ty = 0, legs = "stand" },
  { tag = "idle", ms = 260, hy = 1, ty = 1, legs = "stand" },
  { tag = "idle", ms = 160, hy = 1, ty = 0, legs = "stand", blink = true },
  { tag = "walk", ms = 90, hy = 0, ty = 0, legs = "stand" },
  { tag = "walk", ms = 90, hy = -1, ty = -1, legs = "liftR" },
  { tag = "walk", ms = 90, hy = 0, ty = -1, legs = "liftR" },
  { tag = "walk", ms = 90, hy = 1, ty = 0, legs = "stand" },
  { tag = "walk", ms = 90, hy = -1, ty = -1, legs = "liftL" },
  { tag = "walk", ms = 90, hy = 0, ty = -1, legs = "liftL" },
  { tag = "dash", ms = 60, hy = 1, ty = 1, hx = 2, tx = 1, legs = "dash" },
  { tag = "dash", ms = 60, hy = 1, ty = 1, hx = 2, tx = 1, legs = "dash2" },
}

-- Punti d'aggancio dei costumi, in coordinate dello sprite (prima degli spostamenti del fotogramma).
-- part = "head" segue hx/hy, "torso" segue tx/ty. Gli eroi con un volto diverso ne sovrascrivono alcuni.
S.ANCHORS = {
  top = { 8, 0, "head" },    -- sopra il centro della testa
  eyeL = { 5, 6, "head" },   -- occhio a sinistra (riga alta dei due pixel)
  eyeR = { 10, 6, "head" },
  mouth = { 7, 8, "head" },  -- primo pixel della bocca
  cheek = { 11, 8, "head" },
  neck = { 7, 11, "torso" }, -- colletto, centro
  chest = { 7, 13, "torso" },
  back = { 7, 12, "torso" }, -- schiena: i costumi si disegnano dietro al corpo
}

S.HERO_ANCHORS = {
  campanaro = { eyeL = { 5, 5, "head" }, eyeR = { 10, 5, "head" }, cheek = { 12, 6, "head" } },
  muta = { eyeL = { 6, 6, "head" }, eyeR = { 9, 6, "head" } },
}

function S.anchor(hero, name)
  local o = S.HERO_ANCHORS[hero]
  return (o and o[name]) or S.ANCHORS[name]
end

return S
