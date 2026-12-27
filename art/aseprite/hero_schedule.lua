-- Programma dei fotogrammi degli eroi, condiviso da heroes.lua (il corpo) e costumes.lua (i costumi delle
-- reliquie): così un cappello sale e scende con la testa e una collana segue il busto, fotogramma per fotogramma.
-- hy/ty: dy di testa/busto; hx/tx: dx (piega in avanti nello scatto); legs: variante delle gambe.

local S = {}

S.W, S.H = 16, 26 -- sprite: testa 0..10, busto 11..17, veste e gambe fino a 25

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

-- Attacchi del Diapason (view/diapason_view.gd): il corpo carica, affonda e rientra. Le mani non ci sono: le disegna
-- il gioco sull'impugnatura, così stringono l'arma a qualunque angolo. Tre mosse (a: fendente, b: rovescio che risale,
-- h: colpo pesante) per tre direzioni di mira (side, up, down); wind / hit / rec seguono le fasi della simulazione.
-- Ogni riga: { fase, hx, hy, tx, ty, gambe }.
local MOVES = {
  a_side = { { "wind", -1, -1, -1, 0, "back" }, { "hit", 2, 0, 1, 0, "lunge" }, { "hit", 3, 1, 2, 1, "lunge" }, { "rec", 2, 1, 1, 1, "lunge" }, { "rec", 1, 0, 0, 0, "stand" } },
  b_side = { { "wind", 1, 2, 1, 1, "crouch" }, { "hit", 2, 1, 2, 0, "lunge" }, { "hit", 1, -1, 1, -1, "lunge" }, { "rec", 1, -1, 1, 0, "lunge" }, { "rec", 0, 0, 0, 0, "stand" } },
  h_side = { { "wind", -1, -1, -1, -1, "back" }, { "wind", -2, -2, -1, -1, "back" }, { "hit", 2, 0, 1, 0, "lunge" }, { "hit", 3, 2, 2, 1, "wide" }, { "rec", 3, 2, 2, 1, "wide" }, { "rec", 1, 1, 1, 1, "crouch" } },
  a_up = { { "wind", -1, 2, -1, 1, "crouch" }, { "hit", 0, 0, 0, 0, "lunge" }, { "hit", 1, -2, 1, -1, "back" }, { "rec", 1, -1, 1, -1, "back" }, { "rec", 0, 0, 0, 0, "stand" } },
  b_up = { { "wind", 1, 2, 1, 1, "crouch" }, { "hit", 0, 0, 0, 0, "lunge" }, { "hit", -1, -2, -1, -1, "back" }, { "rec", -1, -1, -1, -1, "back" }, { "rec", 0, 0, 0, 0, "stand" } },
  h_up = { { "wind", -1, 1, -1, 1, "crouch" }, { "wind", -1, 3, -1, 1, "wide" }, { "hit", 0, 0, 0, 0, "lunge" }, { "hit", 1, -2, 1, -1, "back" }, { "rec", 1, -2, 1, -1, "back" }, { "rec", 0, 1, 0, 1, "crouch" } },
  a_down = { { "wind", 1, -2, 1, -1, "back" }, { "hit", 0, 1, 0, 0, "lunge" }, { "hit", -1, 3, -1, 1, "wide" }, { "rec", -1, 2, -1, 1, "wide" }, { "rec", 0, 0, 0, 0, "stand" } },
  b_down = { { "wind", -1, -2, -1, -1, "back" }, { "hit", 0, 1, 0, 0, "lunge" }, { "hit", 1, 3, 1, 1, "wide" }, { "rec", 1, 2, 1, 1, "wide" }, { "rec", 0, 0, 0, 0, "stand" } },
  h_down = { { "wind", 0, -1, 0, -1, "back" }, { "wind", 0, -2, 0, -1, "back" }, { "hit", 0, 1, 0, 0, "lunge" }, { "hit", 0, 3, 0, 1, "wide" }, { "rec", 0, 3, 0, 1, "wide" }, { "rec", 0, 1, 0, 1, "crouch" } },
}
for _, m in ipairs({ "a", "b", "h" }) do
  for _, dir in ipairs({ "side", "up", "down" }) do
    for _, r in ipairs(MOVES[m .. "_" .. dir]) do
      S.SCHEDULE[#S.SCHEDULE + 1] = { tag = "atk_" .. m .. "_" .. dir .. "_" .. r[1], ms = 60, hx = r[2], hy = r[3], tx = r[4], ty = r[5], legs = r[6], nohands = true }
    end
  end
end
-- Parata: piantato sulle gambe, arma di traverso davanti.
S.SCHEDULE[#S.SCHEDULE + 1] = { tag = "parry", ms = 60, hx = -1, hy = 1, tx = 0, ty = 1, legs = "wide", nohands = true }

-- Arpa (view/arpa_view.gd): si suona anche camminando, quindi attesa e passo come i normali ma senza mani, più il
-- colpetto del busto a ogni nota (strum) e lo slancio della nota forte (strong), da fermi.
for i = 1, 10 do
  local f = {}
  for k, v in pairs(S.SCHEDULE[i]) do f[k] = v end
  f.tag, f.nohands = "play_" .. f.tag, true
  S.SCHEDULE[#S.SCHEDULE + 1] = f
end
S.SCHEDULE[#S.SCHEDULE + 1] = { tag = "play_strum", ms = 60, hx = 1, hy = 1, tx = 0, ty = 0, legs = "stand", nohands = true }
S.SCHEDULE[#S.SCHEDULE + 1] = { tag = "play_strong", ms = 60, hx = -1, hy = -1, tx = -1, ty = 0, legs = "back", nohands = true }

-- Tuffo nei passaggi (view/passages.gd): raccolto con le braccia indietro, poi teso con le mani giunte oltre la testa.
-- La rotazione la fa il gioco; nei due fotogrammi di volo sventola solo la veste. Si usano di profilo.
for _, f in ipairs({
  { tag = "dive_ready", hx = 2, hy = 4, tx = 1, ty = 3, legs = "crouch", arms = "back" },
  { tag = "dive_fly", hx = 0, hy = 2, tx = 0, ty = 0, legs = "dive", arms = "up", sway = -0.5 },
  { tag = "dive_fly", hx = 0, hy = 2, tx = 0, ty = 0, legs = "dive", arms = "up", sway = -1.7 },
}) do
  f.ms = 80
  S.SCHEDULE[#S.SCHEDULE + 1] = f
end

-- Viste, una riga del foglio ciascuna: fronte, tre quarti davanti, profilo, tre quarti di spalle, spalle.
S.DIRS = { "s", "se", "e", "ne", "n" }

-- Punti d'aggancio dei costumi, in coordinate dello sprite (prima degli spostamenti del fotogramma).
-- part = "head" segue hx/hy, "torso" segue tx/ty. Gli eroi con un volto diverso ne sovrascrivono alcuni.
S.ANCHORS = {
  top = { 8, 0, "head" },    -- sopra il centro della testa
  eyeL = { 5, 6, "head" },   -- occhio a sinistra (riga alta dei due pixel)
  eyeR = { 10, 6, "head" },
  mouth = { 7, 8, "head" },  -- primo pixel della bocca
  cheek = { 11, 8, "head" },
  neck = { 7, 11, "torso" }, -- colletto, centro
  chest = { 7, 14, "torso" },
  back = { 7, 12, "torso" }, -- schiena: i costumi si disegnano dietro al corpo
}

S.HERO_ANCHORS = {
  campanaro = { eyeL = { 5, 5, "head" }, eyeR = { 10, 5, "head" }, cheek = { 12, 6, "head" } },
  muta = { eyeL = { 6, 6, "head" }, eyeR = { 9, 6, "head" } },
}

-- Colonna degli agganci nelle altre viste (la riga è quella di fronte). Di spalle volto, collo e petto non si vedono;
-- di profilo l'occhio lontano finisce sotto i capelli e costumes.lua lo taglia.
S.DIR_X = {
  se = { top = 8, eyeL = 8, eyeR = 12, mouth = 10, cheek = 12, neck = 8, chest = 8, back = 6 },
  e = { top = 7, eyeL = 6, eyeR = 11, mouth = 12, cheek = 10, neck = 9, chest = 9, back = 9 },
  ne = { top = 8, back = 6 },
  n = { top = 8, back = 7 },
}

function S.anchor(hero, name, dir)
  local o = S.HERO_ANCHORS[hero]
  local a = (o and o[name]) or S.ANCHORS[name]
  if not dir or dir == "s" then return a end
  local x = S.DIR_X[dir][name]
  if hero == "muta" and dir == "se" and name == "eyeR" then x = 11 end
  return x and { x, a[2], a[3] }
end

return S
