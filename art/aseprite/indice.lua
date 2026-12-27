-- L'Indice (docs/plan/boss-redesign.md §18), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Una mano di carta e inchiostro, alta come un uomo, che esce da un mobiletto a cassetti; il polso è un nastro di schede cucite.
-- Celle 96×96: x = 0 al centro, y = 0 il piede del mobiletto, y in su negativa, 8 px sotto.
-- Tre forme: 1 intera, 2 con le unghie rosse e la X sul dorso, 3 cancellata a metà, coi cassetti aperti.
-- Esce: art/aseprite/bosses/indice_gd.aseprite, godot/assets/anim/boss2_indice.png + .json
--       godot/assets/anim/indice_hand.png  48×48, 16 versi × (mano, mano d'inchiostro, mano rotta, scheda a, scheda b, scheda d'inchiostro a, b)
--       godot/assets/anim/indice_fx.png    48×48: bollo, bollo fresco, pugno, pugno d'inchiostro, schede a terra 1 2 3 e bianca, scheda che cade ×2, goccia rossa
--       godot/assets/anim/indice_x.png     104×108 ×6: la X che chiude un riquadro
--       godot/assets/anim/indice_list.png  112×20: l'elenco, otto caselle

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, lerp, smooth = K.hash, K.lerp, K.smooth
local FW, FH, FOOT = 96, 96, 8
local PAPER, WOOD, BRASS, WINE = K.IVORY, K.WOOD, K.BRASS, K.WINE
local INK = K.ramp { "#05060e", "#0c1022", "#161c38", "#26305a", "#465490", "#8a98c8" }
local RED, REDLIT = "#a02c3c", "#d0504a"

-- ─── La mano ────────────────────────────────────────────────────────────
-- o: x, y = il polso; a = verso del dito; ramp, nails, form, curl 0 dito teso … 1 chiuso, open 0 pugno … 1 mano aperta,
--    flip −1 = pollice dall'altra parte, gone 0–1 = cancellata dalla punta verso il polso, cross = X sul dorso (0–1)
local function hand(g, o)
  local ca, sa, f = cos(o.a), sin(o.a), o.flip or 1
  local ramp, nails = o.ramp or PAPER, o.nails or WINE
  local curl, open = o.curl or 0, o.open or 0
  local function at(u, v) return o.x + ca * u - sa * v * f, o.y + sa * u + ca * v * f end
  local set, px = g.set, g.px
  local gone = o.gone or 0
  local half = o.form == 3
  local function lost(x, y)
    local dx, dy = x - o.x, y - o.y
    local u, v = dx * ca + dy * sa, (-dx * sa + dy * ca) * f
    if gone > 0 and u + (hash(floor(x), floor(y), 4) - 0.5) * 5 > lerp(38, -8, gone) then return true end
    -- Metà della mano manca: resta il segno a matita, a puntini.
    if half and v > 0.6 + (hash(floor(x / 2), floor(y / 2), 9) - 0.5) * 3 and u > 1 then return (floor(x) + floor(y)) % 3 ~= 0 or hash(floor(x), floor(y)) > 0.7 end
    return false
  end
  function g.set(x, y, r, v) if not lost(x, y) then set(x, y, r, v) end end
  function g.px(x, y, c, k) if not lost(x, y) then px(x, y, c, k) end end
  local function bone(u0, v0, u1, v1, r0, r1, dv, same)
    local x0, y0 = at(u0, v0) local x1, y1 = at(u1, v1)
    g.limb { x0 = x0, y0 = y0, x1 = x1, y1 = y1, r0 = r0, r1 = r1, ramp = ramp, k = 0.08 + (dv or 0), same = same }
  end
  local function nail(u, v, r) local x, y = at(u, v) g.ball { cx = x, cy = y, rx = r, ry = r, ramp = nails, k = 0.2, same = true } end
  -- Mignolo, anulare, medio: piegati sul palmo, o aperti.
  for i, v in ipairs { 5.6, 2.6, -0.6 } do
    local len = ({ 8, 11, 12 })[i] * open
    if open > 0.3 then
      bone(9, v, 12 + len * 0.6, v * (1 + 0.35 * open), 2.5, 2.2, -0.05)
      bone(12 + len * 0.6, v * (1 + 0.35 * open), 12 + len, v * (1 + 0.5 * open), 2.2, 1.6, -0.05, true)
      nail(12 + len, v * (1 + 0.5 * open), 1.3)
    end
  end
  -- Palmo: dorso di carta, con le righe del registro.
  local px0, py0 = at(0, 0) local px1, py1 = at(8.5, 0.6)
  g.limb { x0 = px0, y0 = py0, x1 = px1, y1 = py1, r0 = 5, r1 = 7.6, k = 0.06, mat = function(s, q) 
    if o.ramp == nil and s > 0.15 and s < 0.9 and abs((q * 4) % 1 - 0.5) < 0.1 then return ramp, -0.2 end
    return ramp, 0 end }
  if open <= 0.3 then
    for i, v in ipairs { 5.8, 2.7, -0.4 } do
      bone(12, v, 15.4 - i * 0.2, v, 2.6, 2.4, 0.02)
      bone(15.2, v + 0.3, 10.5, v + 0.6, 2.0, 1.7, -0.14, true)
    end
  end
  -- Indice: tre falangi. Piegato torna su se stesso.
  local k1, k2, k3 = lerp(18, 16.5, curl), lerp(26, 14, curl), lerp(33, 9.5, curl)
  local b1, b2 = lerp(-4.2, -5.4, curl), lerp(-4.0, -5.8, curl)
  bone(10, -4, k1, b1, 3.0, 2.8, 0.05)
  bone(k1, b1, k2, b2, 2.7, 2.3, 0.05, true)
  bone(k2, b2, k3, b2 + 0.2, 2.3, 1.6, 0.05, true)
  if curl < 0.6 then
    nail(k3 - 0.4, b2 + 0.1, 1.7)
    for _, u in ipairs { k1, k2 } do local x, y = at(u, b1 - 1) g.tint(x, y, -0.25) x, y = at(u, b1 + 0.6) g.tint(x, y, -0.25) end
  end
  -- Pollice, di traverso sulle dita chiuse.
  if open > 0.3 then bone(3, -4.5, 9, -10.5, 2.8, 2.0, 0.04) nail(9, -10.5, 1.4)
  else bone(3.5, -4.6, 11, -7.4 + curl * 5, 2.8, 2.3, 0.1) bone(11, -7.4 + curl * 5, 14.5, -5 + curl * 6, 2.3, 1.8, 0.1, true) end
  -- La X rossa sul dorso.
  local cross = o.cross or (o.form and o.form > 1 and 1 or 0)
  if cross > 0 then for i = -3, 3, 0.5 do if (i + 3) / 6 <= cross then
    local x, y = at(6.5 + i, i) g.px(x, y, RED, true) x, y = at(6.5 + i, -i) g.px(x, y, RED, true)
  end end end
  g.set, g.px = set, px
end

-- Una scheda di traverso al braccio, centro (x, y), il braccio va verso a.
local function card(g, x, y, a, ramp, odd, w)
  local nx, ny = -sin(a), cos(a)
  w = w or 5
  g.limb { x0 = x - cos(a) * 3.6, y0 = y - sin(a) * 3.6, x1 = x + cos(a) * 3.6, y1 = y + sin(a) * 3.6, r = w, butt = true, mat = function(s, q)
    if s < 0.12 then return ramp, -0.3 end
    if abs(q) > 0.78 then return ramp, 0.1 end
    if ramp == PAPER and abs(q) < 0.6 and (s > 0.34 and s < 0.44 or s > 0.66 and s < 0.76) then return ramp, -0.22 end
    return ramp, odd and -0.06 or 0.12
  end }
  if nx then return end
end
-- Il polso: schede cucite da (x0, y0) a (x1, y1), piegate a fisarmonica.
local function wrist(g, x0, y0, x1, y1, ramp)
  local d = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
  local n = max(2, floor(d / 4.4 + 0.5))
  local a = math.atan(y1 - y0, x1 - x0)
  for i = 0, n do
    local k = i / n
    local s = (i % 2 == 0 and 1 or -1) * 1.1
    card(g, lerp(x0, x1, k) - sin(a) * s, lerp(y0, y1, k) + cos(a) * s, a + s * 0.16, ramp or PAPER, i % 2 == 1, 4.6)
  end
end

-- ─── Il mobiletto ───────────────────────────────────────────────────────
-- tall 0–1 (0 = piatto come una scheda), out = quanto escono i cassetti (0–1), cards = schede che spuntano, empty = cassetti vuoti,
-- dx = scossone, cross = X sul fianco 0–1
local W2, HT = 17, 27
local function cabinet(g, o)
  local tall = o.tall or 1
  local h = floor(HT * tall + 0.5)
  local dx = floor((o.dx or 0) + 0.5)
  if h < 4 then g.plate(-W2 + dx, -4, W2 * 2, 5, PAPER, 0.78, function(_, _, i, j) if j == 2 and i > 4 and i < W2 * 2 - 5 then return WINE, 0 end end) return end
  if h > 14 then for _, s in ipairs { -1, 1 } do g.plate(dx + s * (W2 - 4) - 2, -3, 4, 4, WOOD, 0.3) end end
  g.plate(-W2 + dx, -h, W2 * 2, h - 1, WOOD, 0.42, function(_, _, i, j) return (hash(j // 3, i // 9, 2) - 0.5) * 0.08 end)
  -- Coperchio con la fessura da cui esce la mano.
  g.plate(-W2 - 1 + dx, -h - 4, W2 * 2 + 2, 5, WOOD, 0.66, function(_, _, i, j) if j == 2 and i > 9 and i < W2 * 2 - 8 then return K.BLACK, -0.5 end end)
  g.plate(-W2 - 1 + dx, -h, W2 * 2 + 2, 1, BRASS, 0.5)
  local rows = max(1, floor((h - 4) / 7))
  for r = 0, rows - 1 do for q = 0, 2 do
    local x, y = -W2 + 2 + q * 10 + dx, -h + 3 + r * 7
    local pull = (o.out or 0) * (0.35 + 0.65 * hash(r, q, 6))
    local e = floor(pull * 4 + 0.5)
    if e > 0 then
      -- Aperto: si vede dentro, e la fronte scende.
      g.plate(x, y, 10, 6, K.BLACK, 0.12)
      if not o.empty then for i = 1, 7, 2 do g.plate(x + i, y - 1 - floor(hash(i, r, q) * 2), 2, 4, PAPER, 0.7) end end
    end
    g.plate(x, y + e, 10, 6, WOOD, 0.56 + e * 0.04, function(_, _, i, j)
      if j >= 1 and j <= 2 and i >= 3 and i <= 6 then return PAPER, 0.2 end
      if j == 4 and (i == 4 or i == 5) then return BRASS, 0.3 end
    end)
    if o.cards and e == 0 and hash(r, q, 8) > 0.35 then g.plate(x + 2 + floor(hash(q, r) * 4), y - 2, 4, 3, PAPER, 0.8) g.px(x + 3 + floor(hash(q, r) * 4), y - 2, RED) end
  end end
  if o.cross then for i = 0, 18 * o.cross, 0.5 do g.px(-9 + i + dx, -h + 5 + i, REDLIT) g.px(-8 + i + dx, -h + 5 + i, RED) end
    if o.cross > 0.5 then for i = 0, 18 * (o.cross * 2 - 1), 0.5 do g.px(9 - i + dx, -h + 5 + i, REDLIT) g.px(10 - i + dx, -h + 5 + i, RED) end end end
end

-- Una posa intera. P: cab {…}, hx hy = il polso (sopra il mobiletto), a, curl, open, flip, gone, cross, front = la mano davanti al mobiletto, none = niente mano
local function pose(g, form, P)
  local cab = P.cab or {}
  if form == 2 and cab.cards == nil then cab.cards = true end
  if form == 3 and cab.out == nil then cab.out = 0.5 end
  local top = -(HT * (cab.tall or 1)) - 3
  local function mano()
    if P.none then return end
    wrist(g, (cab.dx or 0) * 0.5, top + 2, P.hx, P.hy)
    hand(g, { x = P.hx, y = P.hy, a = P.a, curl = P.curl, open = P.open, flip = P.flip, gone = P.gone, form = form, cross = P.cross })
  end
  if not P.front then mano() end
  cabinet(g, cab)
  if P.front then mano() end
end

local ANIMS = {}
local function add(name, n, ms, fn)
  local a = { name = name, ms = ms, frames = {} }
  for i = 0, n - 1 do
    local g = K.canvas(FW, FH, { ox = FW // 2, oy = FH - FOOT, amp = 0.45 })
    F.flat(g)
    fn(g, i, i / max(1, n - 1))
    a.frames[#a.frames + 1] = g.image()
  end
  ANIMS[#ANIMS + 1] = a
end
local function shake(i, k) return (hash(i, 3) - 0.5) * 2 * (k or 1) end
local function flying(g, i, n, seed) -- schede che volano fuori
  for q = 0, n - 1 do
    local a, t = hash(q, seed) * PI * 2, (i * 0.13 + hash(q, seed, 2)) % 1
    local x, y = cos(a) * (6 + 34 * t), -34 - 34 * sin(t * PI) * (0.4 + 0.6 * hash(q, 5)) + 26 * t * t
    g.plate(x, y, 3 + (i + q) % 3 * 2, 5, PAPER, 0.8)
  end
end

for f = 1, 3 do
  local p = "f" .. f .. "_"
  local tr = f == 3 and 1.2 or 0 -- il tremito dell'ultima fase
  -- Il dito indica te e picchietta l'aria.
  add(p .. "idle", 8, 110, function(g, i)
    local q = i / 8 * 2 * PI
    local tap = (i == 2 or i == 4) and 0.26 or 0
    pose(g, f, { hx = 1 + sin(q) * 0.8 + shake(i, tr), hy = -41 + cos(q) * 1.2, a = -0.42 + tap + sin(q) * 0.05, curl = tap * 0.5 }) end)
  -- Mira: 0 su, 1 su di lato, 2 di lato, 3 giù di lato, 4 giù. Si tira indietro, poi trattiene.
  for d = 0, 4 do
    local a = -PI / 2 + d * PI / 4
    add(p .. "mira_" .. d, 6, 60, function(g, i, k)
      local back = 9 * smooth(0, 0.8, k)
      pose(g, f, { front = d > 2, hx = cos(a) * (3 - back) + shake(i, i > 3 and 0.8 or tr), hy = -38 + sin(a) * (3 - back * 0.7), a = a, curl = 0.5 * (1 - k) }) end)
  end
  -- Il mobiletto quando la mano è lontana, e gli strattoni quando è incastrata.
  add(p .. "vuoto", 4, 70, function(g, i) pose(g, f, { none = true, cab = { dx = shake(i, 0.8), out = f == 3 and 0.5 or 0.25 } }) end)
  add(p .. "incastrato", 6, 90, function(g, i) pose(g, f, { none = true, cab = { dx = ({ 0, 2, -1, 0, 3, -2 })[i + 1], out = 0.3 + 0.1 * (i % 3) } }) end)
  -- Timbro: pugno alto, pugno giù.
  add(p .. "pugno", 5, 70, function(g, i, k) pose(g, f, { hx = 0, hy = -36 - 7 * smooth(0, 1, k), a = -PI / 2 + shake(i, tr * 0.05), curl = min(1, k * 2) }) end)
  add(p .. "timbra", 6, 66, function(g, i)
    local down = ({ 0, 1, 0.8, 0.4, 0.1, 0 })[i + 1]
    pose(g, f, { hx = 1, hy = lerp(-43, -35, down), a = lerp(-PI / 2, 0.5, down), curl = 1, cab = { dx = down == 1 and 1 or 0 } })
  end)
  -- Si chiude nel cassetto fino a diventare una scheda; si riapre altrove.
  local function folded(g, k)
    pose(g, f, { none = k > 0.55, hx = 0, hy = -40 + 22 * smooth(0, 0.6, k), a = -PI / 2, curl = smooth(0, 0.3, k), cab = { tall = 1 - smooth(0.4, 1, k), out = 0 } }) end
  add(p .. "chiude", 6, 45, function(g, i, k) folded(g, k) end)
  add(p .. "apre", 6, 45, function(g, i, k) folded(g, 1 - k) end)
  if f > 1 then
    -- Scrive il tuo nome sulla striscia, in alto.
    add(p .. "scrive", 8, 75, function(g, i)
      local q = i / 8 * 2 * PI
      pose(g, f, { hx = -4 + i * 0.9 + shake(i, tr), hy = -39 + sin(q * 2) * 1.6, a = -1.15 + sin(q) * 0.12 }) end)
    -- Senza voce: la mano cade davanti al mobiletto.
    add(p .. "senza_voce", 6, 130, function(g, i)
      local s = sin(i / 6 * 2 * PI)
      pose(g, f, { front = true, hx = 12 + s * 0.6, hy = -25, a = PI / 2 - 0.12 + s * 0.08, curl = 0.35, open = 0.55, cab = { out = 0.7 } }) end)
    add(p .. "stanco", 4, 120, function(g, i) pose(g, f, { hx = 4, hy = -35 + (i % 2), a = 0.75 + i % 2 * 0.06, curl = 0.3 }) end)
  end
end
-- Proibito: due linee rosse nell'aria.
add("f2_traccia", 8, 175, function(g, i, k)
  local two = k > 0.5
  local s = (k * 2) % 1
  if k == 1 then s = 1 end
  local x0, y0, x1, y1 = -16, -84, 16, -58
  if two then g.fxline(x0, y0, x1, y1, REDLIT) g.fxline(x0 + 1, y0, x1 + 1, y1, RED) x0, x1 = x1, x0 end
  local tx, ty = lerp(x0, x1, s), lerp(y0, y1, s)
  g.fxline(x0, y0, tx, ty, REDLIT) g.fxline(x0 + 1, y0, tx + 1, ty, RED)
  local a = -PI / 2 + (tx > 0 and 0.25 or -0.25)
  pose(g, 2, { hx = tx * 0.45, hy = -36 + (ty + 71) * 0.25, a = a })
end)
add("f3_errata", 8, 70, function(g, i)
  local q = i / 8 * 2 * PI
  for j = 0, 3 do g.fxline(-14 + j * 7, -80 + (j + i) % 3 * 3, -9 + j * 7, -76 + (j + i) % 3 * 3, j % 2 == 0 and REDLIT or RED) end
  pose(g, 3, { hx = cos(q) * 5, hy = -36 + sin(q * 2) * 2, a = -PI / 2 + cos(q) * 0.3, cab = { out = 0.4 + 0.3 * (i % 2) } })
end)
add("f3_si_contraddice", 6, 110, function(g, i)
  pose(g, 3, { front = true, hx = 21, hy = -44 + shake(i, 0.9), a = PI * 0.74 + shake(i, 0.05), flip = -1, cab = { cross = 1, out = 0.6, dx = shake(i + 4, 1) } })
end)
-- Cambio 1: sfoglia tutto, batte tre volte, si intinge, traccia la prima X.
add("trans1", 14, 143, function(g, i)
  if i < 6 then
    pose(g, 1, { hx = shake(i, 3), hy = -37 + (i % 2) * 2, a = -PI / 2 + shake(i, 0.5), open = 0.8, cab = { out = 0.4 + 0.6 * hash(i), cards = true } })
    flying(g, i, 3 + i, 1)
  elseif i < 10 then
    local down = i % 2 == 1
    pose(g, 1, { front = true, hx = 14, hy = down and -44 or -50, a = PI * 0.62, flip = -1, cab = { cards = true, dx = down and 1 or 0 } })
  elseif i == 10 then
    pose(g, 2, { hx = 0, hy = -34, a = -PI / 2, cross = 0, curl = 0.3 })
    for q = 0, 6 do g.fxp(shake(q, 9), -66 - hash(q) * 9, RED) end
  else
    local k = (i - 10) / 3
    pose(g, 2, { hx = lerp(-8, 9, k), hy = lerp(-44, -34, k), a = -PI / 2 + lerp(-0.4, 0.5, k), cross = k })
    g.fxline(-20, -84, lerp(-20, 20, k), lerp(-84, -54, k), REDLIT) g.fxline(-19, -84, lerp(-19, 21, k), lerp(-84, -54, k), RED)
    if k == 1 then g.fxline(20, -84, -20, -54, REDLIT) end
  end
end)
-- Cambio 2: cerca il suo nome, trema, e la X gli cade addosso.
add("trans2", 16, 156, function(g, i)
  if i < 8 then
    pose(g, 2, { hx = -9 + i * 2.4, hy = -39, a = -1.3 + i * 0.05, cab = { out = 0.2 + i * 0.08, cards = true } })
  elseif i < 11 then
    pose(g, 2, { hx = 8 + shake(i, 3), hy = -40 + shake(i + 9, 2), a = -PI / 2 + shake(i, 0.3), curl = 0.4, cab = { out = 0.8 } })
  else
    local k = (i - 11) / 4
    pose(g, i > 12 and 3 or 2, { hx = 5 + shake(i, 3), hy = -40 + 3 * k, a = lerp(-PI / 2, -0.42, k), open = 0.6 * (1 - k), cab = { out = 0.8 - 0.3 * k } })
    if i < 15 then for s = -1, 1, 2 do g.fxline(6 - s * 17, -70, 6 + s * 17, -36, REDLIT) g.fxline(7 - s * 17, -70, 7 + s * 17, -36, RED) end end
    for q = 0, 9 do local a = q * 2.4 g.fxp(6 + cos(a) * (6 + k * 20), -52 + sin(a) * (6 + k * 20), q % 2 == 0 and "#f1e6c0" or "#b49a80") end
  end
end)
-- Morte: cerca qualcuno da indicare, poi si gira, si segna e si cancella dalla punta al polso. Resta il mobiletto, vuoto.
add("death", 20, 150, function(g, i)
  if i < 6 then
    local a = ({ 0.1, 0.1, -PI / 2, -PI / 2, PI - 0.1, PI - 0.1 })[i + 1]
    pose(g, 3, { hx = shake(i, 1), hy = -40, a = a + shake(i, 0.1), flip = i > 3 and -1 or 1 })
  elseif i < 9 then
    local k = (i - 5) / 3
    pose(g, 3, { front = true, hx = lerp(0, 21, k), hy = -44, a = lerp(-PI / 4, PI * 0.74, k), flip = -1 })
  elseif i < 12 then
    pose(g, 3, { front = true, hx = 21, hy = -44 + (i % 2), a = PI * 0.74, flip = -1, cab = { cross = (i - 8) / 3 } })
  elseif i < 17 then
    local k = (i - 11) / 5
    pose(g, 3, { front = true, hx = 21, hy = -44, a = PI * 0.74, flip = -1, gone = k, cab = { cross = 1, out = 0.5 + 0.1 * (i - 11), empty = i > 14 } })
    for q = 0, 7 do g.fxp(18 - q * 2 + shake(q + i, 3), -40 + q * 2 + k * 14 * hash(q), "#d8c49a") end
  else
    local k = (i - 16) / 3
    -- Le ultime schede del polso cadono.
    cabinet(g, { out = 1, empty = true, cross = 1 - k * 0.99 > 0.4 and 1 - k or nil })
    for q = 0, 5 do local y = min(4, -34 + k * (24 + 14 * hash(q))) g.plate(-24 + q * 9 + shake(q, 2), y, 6, y > 2 and 2 or 4, PAPER, 0.7) end
  end
end)
add("vuoto", 1, 1000, function(g) cabinet(g, { out = 1, empty = true }) for _, q in ipairs { { -27, 2 }, { 19, 3 }, { 24, -1 }, { -20, 5 } } do g.plate(q[1], q[2], 6, 2, PAPER, 0.62) end end)

-- ─── Foglio ─────────────────────────────────────────────────────────────

local cols = 0
for _, a in ipairs(ANIMS) do cols = max(cols, #a.frames) end
local img = Image(FW * cols, FH * #ANIMS, ColorMode.RGB)
local json = {}
local spr = Sprite(FW, FH, ColorMode.RGB)
local n = 0
for r, a in ipairs(ANIMS) do
  local from = n + 1
  for k, im in ipairs(a.frames) do
    n = n + 1
    if n > 1 then spr:newEmptyFrame() end
    spr:newCel(spr.layers[1], n, im)
    spr.frames[n].duration = a.ms / 1000
    img:drawImage(im, Point((k - 1) * FW, (r - 1) * FH))
  end
  local tag = spr:newTag(from, n)
  tag.name = a.name
  json[#json + 1] = string.format('"%s":{"row":%d,"n":%d,"ms":%d}', a.name, r - 1, #a.frames, a.ms)
end
spr:saveAs(ROOT .. "art/aseprite/bosses/indice_gd.aseprite")
spr:close()
img:saveAs(ANIM .. "boss2_indice.png")
local fh = io.open(ANIM .. "boss2_indice.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"anims":{%s}}', FW, FH, table.concat(json, ",")))
fh:close()

-- ─── Pezzi ───────────────────────────────────────────────────────────────

local dirs = Image(48 * 16, 48 * 7, ColorMode.RGB)
for d = 0, 15 do
  local a = d * PI / 8
  local function cell(row, fn)
    local g = K.canvas(48, 48, { ox = 24, oy = 24, amp = 0.4, rim = (row == 1 or row > 4) and "#465490" or nil, warm = (row == 1 or row > 4) and "#8a98c8" or nil })
    fn(g)
    dirs:drawImage(g.image(), Point(d * 48, row * 48))
  end
  local flip = cos(a) < -0.01 and -1 or 1
  -- La punta del dito sta 12 px avanti al centro della cella.
  local wx, wy = -cos(a) * 21, -sin(a) * 21
  cell(0, function(g) hand(g, { x = wx, y = wy, a = a, flip = flip, form = 2 }) end)
  cell(1, function(g) hand(g, { x = wx, y = wy, a = a, flip = flip, ramp = INK, nails = INK }) end)
  cell(2, function(g) hand(g, { x = wx, y = wy, a = a, flip = flip, form = 3 }) end)
  for q = 0, 3 do cell(3 + q, function(g) card(g, 0, 0, a + (q % 2 == 0 and 0.16 or -0.16), q < 2 and PAPER or INK, q % 2 == 1, 4.6) end) end
end
dirs:saveAs(ANIM .. "indice_hand.png")

local function seal(g, fresh)
  -- Il bollo: due cerchi, una X, e le tacche come lettere consumate.
  local c1, c2 = fresh and REDLIT or "#6c1a34", fresh and RED or "#3c1028"
  for y = -23, 23 do for x = -23, 23 do
    local d = math.sqrt(x * x + y * y)
    local worn = hash(x, y, 3) > (fresh and 0.9 or 0.62)
    if not worn then
      if abs(d - 20.5) < 1.2 then g.fxp(x, y, c1) elseif abs(d - 13) < 0.7 then g.fxp(x, y, c2)
      elseif d > 14.6 and d < 18.4 and floor(math.atan(y, x) * 9) % 2 == 0 then g.fxp(x, y, c2)
      elseif d < 11 and min(abs(x - y), abs(x + y)) < 2.4 then g.fxp(x, y, c1) end
    end
  end end
end
local function fist(g, ramp)
  hand(g, { x = 0, y = -13, a = PI / 2, curl = 1, ramp = ramp, nails = ramp, form = ramp and 1 or 2 })
  g.plate(-9, 5, 18, 5, WOOD, 0.6) g.plate(-10, 9, 20, 3, WINE, ramp and 0.3 or 0.7)
end
local DIGIT = { { "010", "110", "010", "010", "111" }, { "110", "001", "010", "100", "111" }, { "110", "001", "010", "001", "110" } }
local fx = Image(48 * 11, 48, ColorMode.RGB)
for i = 0, 10 do
  local g = K.canvas(48, 48, { ox = 24, oy = 24, amp = 0.4 })
  if i == 0 then seal(g, false) elseif i == 1 then seal(g, true)
  elseif i == 2 then fist(g) elseif i == 3 then fist(g, INK)
  elseif i < 8 then
    -- Scheda posata a terra, col suo numero.
    g.plate(-13, -9, 26, 18, PAPER, 0.8, function(_, _, x, j) if j == 3 then return WINE, 0 end if j > 4 and (j - 5) % 4 == 3 and (x < 8 or x > 17) and x > 1 and x < 24 then return PAPER, -0.22 end end)
    local m = DIGIT[i - 3]
    if m then for j = 1, 5 do for q = 1, 3 do if m[j]:sub(q, q) == "1" then for a = 0, 1 do for b = 0, 1 do g.px(-5 + q * 2 + a, -6 + j * 2 + b, "#3c1028") end end end end end end
  elseif i < 10 then g.plate(-4, -3, i == 8 and 9 or 4, 6, PAPER, 0.8, function(_, _, _, j) if j == 2 then return WINE, 0 end end)
  else g.ball { cx = 0, cy = 0, rx = 2.4, ry = 3, ramp = WINE, k = 0.1 } end
  fx:drawImage(g.image(), Point(i * 48, 0))
end
fx:saveAs(ANIM .. "indice_fx.png")

do -- La X di un riquadro: due pennellate, l'inchiostro che cola.
  local XW, XH = 104, 108
  local out = Image(XW * 6, XH, ColorMode.RGB)
  for f = 0, 5 do
    local g = K.canvas(XW, XH, { ox = XW // 2, oy = XH // 2, outline = false })
    local function stroke(x0, y0, x1, y1, k, seed)
      local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
      local dx, dy = (x1 - x0) / len, (y1 - y0) / len
      for s = 0, len * k, 0.5 do
        local w = 4.6 + 1.6 * sin(s * 0.05 + seed) + (s < 8 and -2 + s / 4 or 0)
        for v = -w, w, 0.5 do
          local x, y = x0 + dx * s - dy * v, y0 + dy * s + dx * v
          -- Setole: il pennello si asciuga verso la fine.
          if hash(floor(v * 1.4), seed, floor(s / 14)) > 0.75 * (s / len) ^ 2 then
            local e = abs(v) / w
            g.fxp(x, y, e > 0.78 and "#3c1028" or (v < -w * 0.35 and v > -w * 0.6 and "#a02c3c" or "#6c1a34"))
          end
        end
      end
    end
    local a, b = min(1, (f + 1) / 3), max(0, (f - 2) / 3)
    stroke(-42, -44, 42, 44, a, 1)
    if b > 0 then stroke(42, -44, -42, 44, b, 2) end
    if f > 3 then for q = 0, 6 do local x, y = (hash(q, 1) - 0.5) * 70, 0 y = x * (q % 2 == 0 and 1 or -1) * 1.05 for j = 0, 4 + hash(q, 2) * 8 * (f - 3) / 2 do g.fxp(x, y + 5 + j, "#6c1a34") end end end
    out:drawImage(g.image(), Point(f * XW, 0))
  end
  out:saveAs(ANIM .. "indice_x.png")
end
do -- L'elenco: otto caselle.
  local g = K.canvas(112, 20, { amp = 0.3 })
  g.plate(1, 1, 110, 18, PAPER, 0.82, function(_, _, i, j)
    if i < 3 or i > 106 then return PAPER, -0.16 end
    if j == 2 or j == 15 then return WINE, 0.05 end
    if (i - 3) % 13 == 0 and j > 2 and j < 15 then return PAPER, -0.4 end
  end)
  g.image():saveAs(ANIM .. "indice_list.png")
end
return #ANIMS .. " animazioni dell'Indice, foglio " .. img.width .. "x" .. img.height
