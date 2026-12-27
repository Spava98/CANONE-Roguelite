-- Ambiente della Biblioteca Muta (docs/plan/biblioteca-art.md), con il kit «lume»:
--   aseprite -b --script art/aseprite/biblioteca_env.lua     (oppure dofile da aseprite-live → run_lua)
-- Legno caldo e scuro, libri tutti bianchi, lampade ferme. Il viola non si usa mai: è solo del silenzio (view/silence.gd).
-- Esce in godot/assets/env/ (letto da view/room_env.gd e view/biblioteca_env.gd):
--   biblioteca_tiles.png  16×16: listoni (metà alta), macchie e fogli trasparenti da posare sopra, tappeto, muri
--   biblioteca_walls.png  pezzi di parete 32×22; biblioteca_props.png oggetti e porte; biblioteca_env.json indici e ancore

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local OUT = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, PI = K.hash, math.pi
local floor = math.floor

local PARQ = K.ramp { "#0b0809", "#120e10", "#1a1514", "#211a17", "#282019", "#332820" }
local PANEL = K.ramp { "#0e0a0c", "#1c1414", "#33241f", "#4a3329", "#6a4a38", "#8e664c" }
local RUG = K.ramp { "#0f1816", "#16231f", "#1e2f29", "#294038", "#3a5a4c", "#587e68" }
local MOON = K.ramp { "#0c1424", "#1a2c48", "#34587c", "#6a9cbc", "#b4d8e4", "#f0fbf4" }
local WOOD, IVORY, BRASS, IRON, MARBLE, WINE, FIRE = K.WOOD, K.IVORY, K.BRASS, K.BLACK, K.MARBLE, K.WINE, K.FIRE

local function flat(W, H)
  local t = {}
  local g = { W = W, H = H }
  function g.px(x, y, c)
    x, y = floor(x), floor(y)
    if x >= 0 and y >= 0 and x < W and y < H then t[y * W + x] = K.col(c) end
  end
  function g.s(x, y, r, v, amp) g.px(x, y, K.shade(r, v, floor(x), floor(y), amp or 0.35)) end
  function g.rect(x, y, w, h, r, v, amp) for j = y, y + h - 1 do for i = x, x + w - 1 do g.s(i, j, r, v, amp) end end end
  function g.image()
    local img = Image(W, H, ColorMode.RGB)
    for i, c in pairs(t) do img:drawPixel(i % W, i // W, app.pixelColor.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), floor((c[4] or 255) + 0.5))) end
    return img
  end
  return g
end

-- ─── Pavimento ───────────────────────────────────────────────────────────────────────────────────────────────────

local TILES, TIDX = {}, {}
local function tile(name, fn)
  local g = flat(16, 16)
  fn(g, #TILES)
  TILES[#TILES + 1] = g.image()
  TIDX[name] = TIDX[name] or {}
  table.insert(TIDX[name], #TILES - 1)
end
-- Listone 16×8: tre toni (0–2) per due venature. La giunta la disegna il gioco, dove il listone finisce.
for t = 0, 2 do for v = 0, 1 do tile("plank", function(g)
  for y = 0, 7 do for x = 0, 15 do
    if y == 7 then g.s(x, y, PARQ, 0.08, 0)
    else
      local q = 0.42 + t * 0.13 + (y == 0 and 0.12 or y == 6 and -0.08 or 0)
      -- Venatura: righe lunghe, che continuano nel pezzo accanto.
      local n = hash(y, v, 3)
      if n > 0.62 and (x + v * 5) % 16 < 5 + n * 9 then q = q - 0.1 end
      if hash(x, y, v + t * 2) > 0.97 then q = q - 0.16 end
      g.s(x, y, PARQ, q, 0.22)
    end
  end end
end) end end
-- Da qui: pezzi trasparenti, da posare sopra i listoni.
for s = 0, 2 do tile("worn", function(g)
  local cx, cy = 5 + hash(s, 7) * 6, 7 + hash(s, 8) * 2
  for y = 0, 15 do for x = 0, 15 do
    local d = ((x - cx) / 6.5) ^ 2 + ((y - cy) / 3) ^ 2
    if d < 1 and y % 8 ~= 7 and hash(x // 3, y, s) > 0.35 + d * 0.4 then g.s(x, y, PARQ, 0.9, 0.3) end
  end end
end) end
for s = 0, 1 do tile("missing", function(g)
  -- Un listone manca: sotto si vede il travetto.
  local w = 13 - s * 3
  g.rect(1, 0, w, 7, PARQ, 0, 0) g.rect(1, 0, w, 1, IRON, 0, 0)
  g.rect(4 + s * 3, 2, 3, 5, PANEL, 0.3, 0.3) g.s(5 + s * 3, 4, BRASS, 0.4, 0)
  g.rect(1, 6, w, 1, PARQ, 0.2, 0)
end) end
for s = 0, 2 do tile("ink", function(g)
  local cx, cy, r = 7.5, 7.5, 3.6 + s
  for y = 0, 15 do for x = 0, 15 do
    local a = math.atan(y - cy, x - cx)
    local rr = r * (0.75 + 0.35 * hash(floor((a + PI) * 3), s))
    local d = math.sqrt((x - cx) ^ 2 + ((y - cy) * 1.35) ^ 2)
    if d < rr then g.s(x, y, K.NAVY, d < rr - 1.4 and 0.06 or 0.16, 0) end
  end end
  g.s(cx - 1, cy - 1, K.NAVY, 0.5, 0) g.s(cx, cy - 1, K.NAVY, 0.4, 0)
  for i = 0, 4 do g.s(hash(s, i) * 16, hash(i, s, 4) * 16, K.NAVY, 0.1, 0) end
end) end
for s = 0, 3 do tile("paper", function(g)
  -- Un foglio bianco, girato ogni volta in un altro modo. Toni bassi: la carta viva è quella dei nemici.
  local a = -0.5 + s * 0.4
  local c, d = math.cos(a), math.sin(a)
  for y = 0, 15 do for x = 0, 15 do
    local u, v = (x - 7.5) * c + (y - 7.5) * 1.3 * d, -(x - 7.5) * d + (y - 7.5) * 1.3 * c
    if math.abs(u) < 4.6 and math.abs(v) < 5.6 then
      -- Foglio piatto: tinta unita, un angolo piegato.
      g.s(x, y, IVORY, u > 1.5 and v > 2.5 and 0.36 or (v < -4.6 and 0.66 or 0.54), 0)
    elseif math.abs(u - 1) < 4.6 and math.abs(v - 1) < 5.6 then g.s(x, y, PARQ, 0, 0) end
  end end
end) end
tile("plaque", function(g)
  g.rect(3, 5, 10, 5, BRASS, 0.3, 0) g.rect(3, 5, 10, 1, BRASS, 0.55, 0) g.rect(3, 9, 10, 1, BRASS, 0.12, 0)
  for x = 5, 10 do if x ~= 8 then g.s(x, 7, IRON, 0.1, 0) end end
end)
-- Cose piccole a terra, per stanza: schede del catalogo, ritagli di cuoio e filo, penne.
for s = 0, 2 do tile("card", function(g)
  for i = 0, 1 + s % 2 do
    local x, y = 1 + floor(hash(s, i) * 9), 2 + i * 5 + floor(hash(i, s) * 2)
    g.rect(x + 1, y + 1, 6, 4, PARQ, 0, 0) g.rect(x, y, 6, 4, IVORY, 0.5, 0) g.rect(x, y, 6, 1, IVORY, 0.62, 0) g.s(x + 4, y + 2, WINE, 0.4, 0)
  end
end) end
for s = 0, 2 do tile("scrap", function(g)
  if s < 2 then
    local x, y = 3 + s * 3, 5 + s
    for j = 0, 4 do g.rect(x + j // 2, y + j, 7 - j, 1, s == 0 and WINE or WOOD, 0.34 - j * 0.02, 0) end
    g.rect(x, y, 7, 1, s == 0 and WINE or WOOD, 0.5, 0)
  end
  -- Filo da rilegatore, a riccioli.
  for a = 0, 40 do local t = a / 40 * PI * (1.4 + s * 0.4) g.s(8 + math.cos(t) * (5 - a * 0.05), 11 + math.sin(t) * (2.4 - a * 0.03), IVORY, 0.3, 0) end
end) end
for s = 0, 1 do tile("quill", function(g)
  local d = s == 0 and 1 or -1
  for i = 0, 10 do local x, y = 8 + (i - 5) * d, 12 - i * 0.8 g.s(x, y, IVORY, 0.62, 0) if i > 3 then g.s(x - d, y, IVORY, 0.46, 0) g.s(x + d, y + 1, IVORY, 0.36, 0) end end
  g.s(8 - 6 * d, 12, K.NAVY, 0.3, 0) g.s(8 - 7 * d, 13, K.NAVY, 0.1, 0)
end) end
-- Tappeto verde bottiglia, consumato: angolo, bordo alto, bordo sinistro, centro ×2 (gli altri lati si specchiano).
local function rug(g, s, bx, by)
  for y = 0, 15 do for x = 0, 15 do
    local q = 0.46 + ((x + y) % 2 == 0 and 0.03 or -0.03) + (hash(x // 2, y // 2, s) - 0.5) * 0.16
    if hash(x // 3, y, s + 7) > 0.93 then q = q - 0.16 end
    local dx, dy = bx and x or 99, by and y or 99
    local d = math.min(dx, dy)
    if d == 0 then q = 0.12 elseif d == 1 then q = 0.7 elseif d == 5 or d == 7 then q = q - 0.18 end
    local r = RUG
    if d == 6 and (dx < dy and y or x) % 4 < 2 then r, q = BRASS, 0.3 end
    g.s(x, y, r, q, 0.3)
  end end
end
tile("rug_corner", function(g) rug(g, 1, true, true) end)
tile("rug_top", function(g) rug(g, 2, false, true) end)
tile("rug_left", function(g) rug(g, 3, true, false) end)
for s = 0, 1 do tile("rug_mid", function(g)
  rug(g, 4 + s, false, false)
  -- Al centro un segno di pausa, tessuto e quasi cancellato.
  if s == 1 then for y = 4, 11 do for _, x in ipairs({ 5, 6, 9, 10 }) do if hash(x, y, 5) > 0.25 then g.s(x, y, RUG, 0.72, 0.2) end end end end
end) end
for v = 0, 1 do tile("side", function(g)
  g.rect(0, 0, 16, 16, PANEL, 0.16)
  g.rect(3, 0, 9, 16, PANEL, v == 1 and 0.62 or 0.5)
  g.rect(3, 0, 1, 16, PANEL, 0.8, 0) g.rect(11, 0, 1, 16, PANEL, 0.3, 0)
  g.rect(12, 0, 3, 16, PANEL, 0.24) g.rect(15, 0, 1, 16, PARQ, 0, 0) g.rect(0, 0, 3, 16, PANEL, 0.05)
  for _, x in ipairs({ 6, 8 }) do for y = 0, 15 do if hash(x, y // 5, v) > 0.4 then g.s(x, y, PANEL, 0.4, 0) end end end
  if v == 1 then g.rect(2, 4, 12, 5, PANEL, 0.72) g.rect(2, 4, 12, 1, PANEL, 0.95, 0) g.rect(2, 8, 12, 1, PANEL, 0.2, 0) g.s(7, 6, BRASS, 0.7, 0) end
end) end
for v = 0, 1 do tile("bottom", function(g)
  g.rect(0, 0, 16, 16, PANEL, 0.05)
  g.rect(0, 0, 16, 1, PARQ, 0, 0) g.rect(0, 1, 16, 1, PANEL, 0.85, 0)
  g.rect(0, 2, 16, 5, PANEL, v == 1 and 0.62 or 0.5) g.rect(0, 7, 16, 1, PANEL, 0.2, 0)
  g.rect(0, 4, 16, 1, PANEL, 0.4, 0)
  if v == 1 then g.rect(5, 1, 6, 7, PANEL, 0.7) g.rect(5, 1, 6, 1, PANEL, 0.98, 0) g.rect(10, 1, 1, 7, PANEL, 0.24, 0) g.s(7, 4, BRASS, 0.7, 0) end
end) end

-- ─── Parete alta 32×22: cornice 0–3, boiserie 4–19, zoccolo 20–21 ────────────────────────────────────────────────

local WALLS, WIDX, WINFO = {}, {}, {}
local function wall(name, fn, info)
  local g = flat(32, 22)
  g.rect(0, 4, 32, 16, PANEL, 0.36)
  for i = 0, 1 do
    local x = 2 + i * 16
    g.rect(x, 6, 12, 12, PANEL, 0.44) g.rect(x, 6, 12, 1, PANEL, 0.18, 0) g.rect(x, 6, 1, 12, PANEL, 0.22, 0)
    g.rect(x, 17, 12, 1, PANEL, 0.66, 0) g.rect(x + 11, 6, 1, 12, PANEL, 0.6, 0)
  end
  g.rect(0, 0, 32, 1, PANEL, 0.92, 0) g.rect(0, 1, 32, 2, PANEL, 0.6) g.rect(0, 3, 32, 1, PANEL, 0.04, 0)
  for x = 2, 31, 4 do g.s(x, 2, PANEL, 0.3, 0) end
  g.rect(0, 19, 32, 1, PANEL, 0.7, 0) g.rect(0, 20, 32, 1, PANEL, 0.24, 0) g.rect(0, 21, 32, 1, PARQ, 0, 0)
  fn(g, #WALLS)
  WALLS[#WALLS + 1] = g.image()
  WIDX[name] = WIDX[name] or {}
  table.insert(WIDX[name], #WALLS - 1)
  WINFO[#WALLS] = info
end
-- Un ripiano di dorsi bianchi da x0 a x1: altezze diverse, qualcuno piegato, nessun titolo. `gap` = quanti ne mancano.
local function spines(g, x0, x1, y1, h, s, gap)
  local x = x0
  local i = 0
  while x < x1 do
    i = i + 1
    local w = hash(i, s) > 0.6 and 3 or 2
    local top = y1 - h + floor(hash(i, s, 2) * 3)
    if hash(i, s, 5) >= gap then
      local v = 0.5 + hash(i, s, 3) * 0.28
      local r = hash(i, s, 8) > 0.72 and MARBLE or IVORY
      for y = top, y1 - 1 do for q = 0, w - 1 do if x + q < x1 then
        g.s(x + q, y, r, v - (q == w - 1 and 0.2 or 0) + (y == top and 0.1 or 0) - (y > y1 - 2 and 0.12 or 0), 0)
      end end end
      -- Sul dorso resta il segno di un titolo tolto.
      if w == 3 then g.s(x + 1, top + 2, r, v - 0.24, 0) end
    end
    x = x + w
  end
end
local function shelf(g, s, gap)
  g.rect(1, 4, 30, 16, PANEL, 0.08, 0.2)
  spines(g, 2, 30, 11, 6, s, gap) spines(g, 2, 30, 19, 6, s + 9, gap)
  for _, y in ipairs({ 11, 19 }) do g.rect(1, y, 30, 1, PANEL, 0.8, 0) end
  g.rect(0, 4, 2, 16, PANEL, 0.62, 0.2) g.rect(30, 4, 2, 16, PANEL, 0.42, 0.2) g.rect(0, 4, 1, 16, PANEL, 0.84, 0)
end
for s = 0, 2 do wall("books", function(g) shelf(g, s, 0.04) end, '"books":1') end
for s = 0, 1 do wall("gaps", function(g)
  shelf(g, 20 + s, 0.42)
  -- Un libro caduto di piatto.
  g.rect(12 + s * 6, 17, 7, 2, IVORY, 0.55, 0) g.rect(12 + s * 6, 18, 7, 1, IVORY, 0.35, 0)
end, '"books":1') end
wall("ladder", function(g)
  shelf(g, 40, 0.1)
  g.rect(0, 5, 32, 1, BRASS, 0.55, 0)
  for y = 5, 20 do local q = floor((y - 5) * 0.28) g.s(11 + q, y, WOOD, 0.78, 0) g.s(12 + q, y, WOOD, 0.3, 0) g.s(18 + q, y, WOOD, 0.7, 0) g.s(19 + q, y, WOOD, 0.24, 0) end
  for y = 7, 19, 3 do local q = floor((y - 5) * 0.28) g.rect(13 + q, y, 5, 1, WOOD, 0.62, 0) end
end, '"books":1')
for s = 0, 1 do wall("panel", function(g)
  if s == 1 then g.rect(11, 8, 10, 7, BRASS, 0.34, 0) g.rect(12, 9, 8, 5, IVORY, 0.52, 0) g.rect(13, 11, 6, 1, IVORY, 0.36, 0) end
end) end
wall("lamp", function(g)
  -- Applique: braccio d'ottone e paralume chiaro. La fiamma la disegna il gioco, perché qui sta ferma.
  g.rect(15, 11, 2, 7, BRASS, 0.5, 0) g.rect(13, 17, 6, 1, BRASS, 0.7, 0) g.s(15, 12, BRASS, 0.9, 0)
  g.rect(13, 10, 6, 1, BRASS, 0.8, 0)
  for x = 12, 19 do g.s(x, 9, BRASS, 0.3, 0) end
end, '"lamp":16')
wall("bust", function(g)
  -- Nicchia con un busto di marmo: al posto della bocca, marmo liscio.
  for x = 0, 13 do local d = (x - 6.5) / 6.5 local top = 5 + floor(5 * (1 - math.sqrt(math.max(0, 1 - d * d)))) for y = top, 19 do g.s(9 + x, y, PANEL, (y == top or x == 0 or x == 13) and 0.7 or 0.05, 0) end end
  for y = 7, 13 do local w = ({ 1.6, 2.4, 2.8, 2.8, 2.6, 2.2, 1.4 })[y - 6] for x = -3, 2 do if math.abs(x + 0.5) < w then g.s(16 + x, y, MARBLE, 0.66 - (x + 2) * 0.09, 0.2) end end end
  g.s(14, 9, MARBLE, 0.2, 0) g.s(16, 9, MARBLE, 0.16, 0) g.s(15, 10, MARBLE, 0.8, 0)
  g.rect(14, 14, 3, 1, MARBLE, 0.4, 0)
  for y = 15, 17 do for x = -4, 3 do if math.abs(x + 0.5) < y - 12.4 then g.s(16 + x, y, MARBLE, 0.6 - (x + 2) * 0.07, 0.2) end end end
  g.rect(12, 18, 8, 2, MARBLE, 0.46, 0) g.rect(12, 18, 8, 1, MARBLE, 0.74, 0)
end)
wall("sign", function(g)
  -- Il cartello: un viso, un dito davanti alle labbra.
  g.rect(9, 5, 14, 14, WOOD, 0.4, 0) g.rect(9, 5, 14, 1, WOOD, 0.7, 0) g.rect(10, 6, 12, 12, IVORY, 0.62, 0.15)
  for a = 0, 27 do local t = a / 28 * PI * 2 g.px(15.5 + math.cos(t) * 4, 11.5 + math.sin(t) * 4.6, K.INK) end
  g.px(14, 10, K.INK) g.px(17, 10, K.INK)
  g.rect(15, 12, 2, 6, IVORY, 0.9, 0) g.px(14, 13, K.INK) g.px(17, 13, K.INK) for y = 14, 17 do g.px(14, y, K.INK) g.px(17, y, K.INK) end g.px(15, 11, K.INK) g.px(16, 11, K.INK)
end)
wall("skylight", function(g)
  -- Finestrella alta con la luna: l'unica luce fredda.
  for y = 5, 17 do for x = 8, 23 do
    local e = x == 8 or x == 23 or y == 5 or y == 17
    if e then g.s(x, y, PANEL, (x == 8 or y == 5) and 0.85 or 0.5, 0)
    else
      local d = math.sqrt((x - 18) ^ 2 + (y - 9) ^ 2)
      g.s(x, y, MOON, d < 2.7 and 0.94 or 0.42 - d * 0.02 + (hash(x, y) > 0.95 and 0.4 or 0), 0.3)
    end
  end end
  g.rect(15, 6, 1, 11, PANEL, 0.3, 0) g.rect(9, 12, 14, 1, PANEL, 0.3, 0)
end, '"moon":16')
wall("drawers", function(g)
  for r = 0, 2 do for i = 0, 3 do
    local x, y = 1 + i * 8, 5 + r * 5
    g.rect(x, y, 7, 4, WOOD, 0.44, 0.2) g.rect(x, y, 7, 1, WOOD, 0.72, 0) g.rect(x, y + 4, 7, 1, WOOD, 0.08, 0)
    g.rect(x + 2, y + 1, 3, 1, IVORY, 0.6, 0) g.s(x + 3, y + 2, BRASS, 0.8, 0)
  end end
  g.rect(17, 10, 7, 4, PARQ, 0, 0) g.rect(17, 12, 7, 3, WOOD, 0.62, 0) g.rect(17, 12, 7, 1, IVORY, 0.7, 0)
end)

-- Libri ancora scritti: solo nella segreta. Dorsi colorati, titoli d'oro.
wall("written", function(g)
  shelf(g, 60, 0)
  for _, y1 in ipairs({ 11, 19 }) do
    local x, i = 2, 0
    while x < 30 do
      i = i + 1
      local w = hash(i, 60 + y1) > 0.6 and 3 or 2
      local r = ({ WINE, RUG, K.NAVY, WOOD })[1 + floor(hash(i, y1, 4) * 4)]
      local top = y1 - 6 + floor(hash(i, y1, 2) * 2)
      for y = top, y1 - 1 do for q = 0, w - 1 do if x + q < 30 then g.s(x + q, y, r, 0.52 - q * 0.1, 0) end end end
      g.s(x, top + 1, BRASS, 0.8, 0) if w == 3 then g.s(x + 1, top + 2, BRASS, 0.9, 0) g.s(x + 1, top + 4, BRASS, 0.7, 0) end
      x = x + w
    end
  end
end)
-- Libri incatenati: una catena corre lungo i ripiani.
wall("chained", function(g)
  shelf(g, 70, 0.12)
  for _, y in ipairs({ 8, 16 }) do
    for x = 1, 30 do local s = floor(math.abs(math.sin(x / 30 * PI * 3)) * 2 + 0.5) g.s(x, y + s, IRON, x % 2 == 0 and 0.95 or 0.5, 0) g.s(x, y + s + 1, IRON, 0.1, 0) end
    g.rect(14, y, 4, 4, BRASS, 0.5, 0) g.rect(14, y, 4, 1, BRASS, 0.85, 0) g.s(15, y + 2, IRON, 0, 0)
  end
end)
-- Ballatoio: ringhiera e scaffali che continuano in alto, nel buio.
wall("gallery", function(g)
  g.rect(0, 4, 32, 7, PANEL, 0.03, 0) spines(g, 1, 31, 9, 4, 81, 0.2)
  for x = 0, 31 do for y = 4, 8 do if (x + y) % 2 == 0 then g.s(x, y, PANEL, 0.05, 0) end end end
  g.rect(0, 9, 32, 1, WOOD, 0.8, 0) for x = 1, 31, 4 do g.rect(x, 10, 1, 4, WOOD, 0.6, 0) g.rect(x + 1, 10, 1, 4, PANEL, 0, 0) end
  g.rect(0, 14, 32, 2, WOOD, 0.5, 0) g.rect(0, 14, 32, 1, WOOD, 0.74, 0) g.rect(0, 16, 32, 1, PANEL, 0.02, 0)
end)
-- Fogli stesi ad asciugare, tutti bianchi.
wall("sheets", function(g)
  for x = 0, 31 do g.s(x, 5 + floor(math.sin(x / 31 * PI) * 1.5 + 0.5), IVORY, 0.4, 0) end
  for i = 0, 3 do if i ~= 2 then
    local x, h = 2 + i * 8, 9 + floor(hash(i, 90) * 3)
    g.rect(x + 1, 7, 6, h, PANEL, 0.06, 0) g.rect(x, 6, 6, h, IVORY, 0.66 - i * 0.05, 0.15) g.rect(x, 6, 1, h, IVORY, 0.82, 0) g.rect(x + 4, 5 + h, 2, 1, IVORY, 0.4, 0)
    g.rect(x + 2, 5, 1, 2, WOOD, 0.8, 0)
  else g.rect(20, 5, 1, 2, WOOD, 0.8, 0) end end
end)
-- Dorsi di cuoio appesi, aghi e lesine.
wall("spines", function(g)
  g.rect(1, 5, 30, 1, BRASS, 0.6, 0) g.rect(1, 6, 30, 1, PANEL, 0.05, 0)
  for i = 0, 4 do
    local x, h = 2 + i * 6, 8 + floor(hash(i, 95) * 4)
    local r = ({ WINE, WOOD, RUG, WOOD, WINE })[i + 1]
    if i == 3 then for q = 0, 2 do g.rect(x + q * 2, 7, 1, 5 + q, IRON, 0.85, 0) g.rect(x + q * 2, 7, 1, 2, WOOD, 0.7, 0) end
    else g.rect(x, 7, 4, h, r, 0.44, 0.15) g.rect(x, 7, 1, h, r, 0.66, 0) for y = 9, 5 + h, 3 do g.rect(x, y, 4, 1, r, 0.24, 0) end end
  end
end)
-- Banco dei prestiti: sportello con la grata d'ottone, registro e campanello.
wall("loans", function(g)
  g.rect(3, 4, 26, 16, WOOD, 0.4, 0.2) g.rect(3, 4, 26, 1, WOOD, 0.74, 0) g.rect(6, 6, 20, 8, PANEL, 0.02, 0)
  for x = 7, 25, 3 do g.rect(x, 6, 1, 6, BRASS, 0.66, 0) end g.rect(6, 8, 20, 1, BRASS, 0.5, 0)
  g.rect(2, 13, 28, 2, WOOD, 0.7, 0) g.rect(2, 13, 28, 1, WOOD, 0.95, 0) g.rect(2, 15, 28, 1, WOOD, 0.1, 0)
  g.rect(8, 11, 9, 2, IVORY, 0.7, 0) g.rect(12, 11, 1, 2, IVORY, 0.3, 0) g.rect(21, 11, 3, 2, BRASS, 0.8, 0) g.s(22, 10, BRASS, 1, 0)
  g.rect(6, 17, 20, 1, WOOD, 0.24, 0)
end)
wall("lamp_off", function(g)
  g.rect(15, 11, 2, 7, BRASS, 0.36, 0) g.rect(13, 17, 6, 1, BRASS, 0.5, 0) g.rect(13, 10, 6, 1, BRASS, 0.5, 0)
  for x = 12, 19 do g.s(x, 9, BRASS, 0.2, 0) end g.rect(15, 7, 2, 2, IVORY, 0.5, 0) g.s(15, 6, PARQ, 0, 0)
  for i = 0, 3 do g.s(15 + i % 2, 5 - i, K.MARBLE, 0.36 - i * 0.05, 0) end
end)
wall("card_l", function(g)
  for r = 0, 3 do for i = 0, 4 do
    local x, y = 1 + i * 6, 4 + r * 4
    g.rect(x, y, 6, 4, WOOD, 0.1, 0) g.rect(x, y, 5, 3, WOOD, 0.44, 0.15) g.rect(x, y, 5, 1, WOOD, 0.68, 0)
    g.rect(x + 1, y + 1, 2, 1, IVORY, 0.64, 0) g.s(x + 3, y + 1, BRASS, 0.86, 0)
  end end
end)

-- ─── Oggetti ─────────────────────────────────────────────────────────────────────────────────────────────────────

local PROPS = {}
local OPT = { rim = "#7f8fb0", warm = "#ffd9a0" }
local function push(name, img, W, H, ax, ay) PROPS[#PROPS + 1] = { name = name, img = img, W = W, H = H, ax = ax, ay = ay } end
local function prop(name, W, H, ax, ay, fn) local g = K.canvas(W, H, OPT) fn(g) push(name, g.image(), W, H, ax, ay) end
local function const(v) return function() return v end end

-- Mappamondo tutto bianco (r 10): i meridiani ci sono, le terre no.
prop("globe", 40, 48, 20, 39, function(g)
  g.lathe { cx = 20, y0 = 38, y1 = 46, w = K.curve { { 0, 5 }, { 0.5, 10 }, { 1, 12 } }, ramp = WOOD, k = 0 }
  g.lathe { cx = 20, y0 = 33, y1 = 38, w = const(2.4), ramp = BRASS, k = 0 }
  for a = 0, 34 do local t = PI * (0.12 + a / 34 * 0.92) g.limb { x0 = 20 + math.cos(t) * 17, y0 = 18 + math.sin(t) * 16.4, x1 = 20 + math.cos(t + 0.09) * 17, y1 = 18 + math.sin(t + 0.09) * 16.4, r = 1.3, ramp = BRASS, k = -0.02, same = a > 0 } end
  g.ball { cx = 20, cy = 18, rx = 14.6, ry = 14.6, yaw = 0.4, mat = function(u, v)
    local k = -0.1
    if math.abs((u * 3 / PI * 2) % 1 - 0.5) < 0.05 or math.abs((v * 2.5 + 5) % 1 - 0.5) < 0.05 then k = -0.26 end
    return IVORY, k end }
  g.ball { cx = 20, cy = 2.6, rx = 2, ry = 2, ramp = BRASS, k = 0.1 }
end)
-- Banco da lettura 40×14, spessore di gioco 14: lampada d'ottone, un libro aperto e bianco. Tre varianti.
for v = 0, 2 do prop("desk40_" .. v, 42, 44, 21, 35, function(g)
  local side = v == 1 and -1 or 1
  g.plate(1, 20, 40, 15, WOOD, 0.56, function(x, y, i, j) return (hash(x // 5, y, v) - 0.5) * 0.12 - (j == 14 and 0.05 or 0) end)
  g.plate(1, 35, 40, 8, WOOD, 0.36, function(_, _, i, j) return (i % 13 == 0 and -0.18 or 0) + (j == 3 and i % 13 > 4 and i % 13 < 9 and 0.4 or 0) end)
  for i = 0, 2 do g.px(8 + i * 13, 39, BRASS[6]) g.px(9 + i * 13, 39, BRASS[5]) end
  -- Libro aperto: due pagine curve, il dorso in mezzo.
  local bx = 21 - side * 5
  g.part()
  for x = -9, 8 do for y = 0, 9 do
    local q = math.abs(x + 0.5) / 9
    local top = 23 - floor(math.sin(q * PI) * 1.6)
    g.set(bx + x, top + y, IVORY, (x == -1 or x == 0) and 0.4 or (y == 9 and 0.46 or 0.86 - q * 0.12 - (x > 0 and 0.08 or 0)))
  end end
  -- Lampada: piede, stelo, paralume di vetro chiaro.
  local lx = 21 + side * 14
  g.lathe { cx = lx, y0 = 27, y1 = 30, w = K.curve { { 0, 2 }, { 1, 4.4 } }, ramp = BRASS, k = 0.02 }
  g.lathe { cx = lx, y0 = 14, y1 = 27, w = const(1.1), ramp = BRASS, k = 0.1 }
  g.lathe { cx = lx, y0 = 6, y1 = 14, w = K.curve { { 0, 2.6 }, { 0.5, 5.4 }, { 1, 6.6 } }, mat = function(_, t) if t > 0.86 then return BRASS, 0.1 end return RUG, 0.3 + t * 0.2 end }
  g.ball { cx = lx, cy = 5, rx = 1.4, ry = 1.4, ramp = BRASS, k = 0.1 }
  -- Altre carte, diverse per banco.
  if v == 0 then g.plate(bx - 15, 25, 5, 7, IVORY, 0.6) elseif v == 1 then g.plate(bx + 11, 23, 5, 3, WINE, 0.34) g.plate(bx + 10, 26, 6, 3, IVORY, 0.6) else g.ball { cx = bx - 13, cy = 29, rx = 2.4, ry = 2.6, ramp = K.NAVY, k = -0.1 } g.limb { x0 = bx - 13, y0 = 27, x1 = bx - 9, y1 = 19, r = 0.9, ramp = IVORY } end
end) end
-- Righe d'inchiostro che compaiono sul libro del banco (18×8) e sui dorsi della parete (28×14): solo pixel scuri.
do
  local g = flat(18, 8)
  for _, x0 in ipairs({ 1, 10 }) do for r = 0, 2 do for x = 0, 6 do if hash(x, r, x0) > 0.22 then g.px(x0 + x, 1 + r * 2, "#1a2a58") end end end end
  g.px(4, 0, "#1a2a58") g.px(13, 6, "#1a2a58")
  push("ink_page", g.image(), 18, 8, 9, 0)
  local h = flat(28, 15)
  for i = 0, 11 do local x = floor(hash(i, 2) * 26) for _, y0 in ipairs({ 2, 10 }) do if hash(i, y0) > 0.4 then for y = 0, 3 do if hash(x, y, i) > 0.2 then h.px(x, y0 + y, "#1a2a58") end end end end end
  push("ink_wall", h.image(), 28, 15, 14, 0)
end

-- Pila di libri legata con lo spago: s (r 7), m (r 8). Le copertine sono di carta, cuoio o tela, senza titolo.
for _, sz in ipairs({ { "s", 22, 32, 5 }, { "m", 26, 40, 7 } }) do for v = 0, 2 do
  local W, H, n = sz[2], sz[3], sz[4]
  prop("pile_" .. sz[1] .. "_" .. v, W, H, W // 2, H - 7, function(g)
    local y = H - 5
    for i = 1, n do
      local w = W - 6 + floor(hash(i, v, 3) * 5) - (i == n and 2 or 0)
      local x = (W - w) / 2 + floor((hash(i, v) - 0.5) * 3 + 0.5)
      local r = ({ IVORY, MARBLE, WINE, IVORY, RUG, WOOD })[1 + floor(hash(i, v, 9) * 6)]
      local k = r == IVORY and 0.52 or r == MARBLE and 0.42 or 0.46
      g.plate(x, y - 4, w, 5, r, k)
      -- Il taglio delle pagine a destra.
      g.part() for yy = y - 3, y - 1 do for q = 3, 5 do g.set(x + w - q, yy, IVORY, yy == y - 2 and 0.5 or 0.72) end end
      if i == n then g.plate(x, y - 10, w, 7, r, k + 0.2) end
      y = y - 4
    end
    local c = W // 2 - 2 + v
    for yy = y - 5, H - 6 do g.px(c, yy, yy % 2 == 0 and "#d8c49a" or "#866838", true) end
    for xx = 4, W - 5 do g.px(xx, y - 3, xx % 2 == 0 and "#d8c49a" or "#866838", true) end
    g.px(c - 1, y - 5, "#f0e4c0", true) g.px(c + 1, y - 5, "#f0e4c0", true) g.px(c - 2, y - 4, "#d8c49a", true) g.px(c + 2, y - 4, "#d8c49a", true)
  end)
end end
-- Colonna di legno scanalata con base e capitello di marmo (r 8).
for v = 0, 1 do prop("column_" .. v, 24, 48, 12, 41, function(g)
  g.lathe { cx = 12, y0 = 6, y1 = 42, w = const(6.6), mat = function(u, t, x, y)
    if v == 1 and t > 0.42 and t < 0.5 then return BRASS, 0 end
    return WOOD, (math.floor(u * 3.4 + 8) % 2 == 0 and 0.04 or -0.16) + (t < 0.08 and -0.15 or 0) end }
  g.lathe { cx = 12, y0 = 38, y1 = 42, w = K.curve { { 0, 7 }, { 1, 9 } }, ramp = MARBLE, k = -0.08 }
  g.plate(2, 42, 20, 5, MARBLE, 0.46)
  g.plate(3, 1, 18, 4, MARBLE, 0.6) g.plate(5, 5, 14, 2, MARBLE, 0.4)
end) end
-- Pressa da rilegatore a vite (r 9): un libro bianco stretto in mezzo.
prop("press", 30, 46, 15, 38, function(g)
  g.plate(1, 34, 28, 10, WOOD, 0.4) g.plate(1, 32, 28, 4, WOOD, 0.62)
  g.plate(4, 27, 22, 6, IVORY, 0.62) for x = 5, 24 do g.px(x, 30, IVORY[4], true) end
  g.plate(3, 22, 24, 5, WOOD, 0.56)
  g.limb { x0 = 15, y0 = 4, x1 = 15, y1 = 22, r = 2.3, mat = function(_, _, _, y) return BRASS, y % 2 == 0 and 0.06 or -0.16 end }
  for _, x in ipairs({ 1, 25 }) do g.plate(x, 8, 4, 26, WOOD, x == 1 and 0.62 or 0.48) end
  g.plate(0, 8, 30, 5, WOOD, 0.66) g.px(3, 10, BRASS[7]) g.px(26, 10, BRASS[6])
  g.limb { x0 = 6, y0 = 3, x1 = 24, y1 = 3, r = 1.5, ramp = BRASS, k = 0.05 } g.ball { cx = 5, cy = 3, rx = 2.2, ry = 2.2, ramp = BRASS, k = 0.1 } g.ball { cx = 25, cy = 3, rx = 2.2, ry = 2.2, ramp = BRASS }
end)
-- Busto di marmo senza bocca su un piedistallo (r 9).
for v = 0, 1 do prop("bust_" .. v, 28, 50, 14, 42, function(g)
  g.plate(4, 28, 20, 18, MARBLE, 0.4, function(_, _, i, j) return i > 3 and i < 16 and j > 4 and j < 14 and -0.08 or 0 end)
  g.plate(2, 43, 24, 5, MARBLE, 0.5) g.plate(3, 25, 22, 4, MARBLE, 0.6)
  g.plate(10, 35, 8, 4, BRASS, 0.42)
  g.ball { cx = 14, cy = 24, rx = 9, ry = 6, ramp = MARBLE, k = 0.02 }
  g.plate(4, 25, 20, 3, MARBLE, 0.62)
  g.limb { x0 = 14, y0 = 20, x1 = 14, y1 = 15, r = 3, ramp = MARBLE, k = -0.08 }
  g.ball { cx = 14, cy = 10, rx = 5.6, ry = 7.2, ramp = MARBLE, k = 0.06 }
  -- Occhi chiusi, naso, e dove ci sarebbe la bocca marmo liscio.
  g.px(11, 10, MARBLE[2], true) g.px(12, 10, MARBLE[2], true) g.px(15, 10, MARBLE[2], true) g.px(16, 10, MARBLE[2], true) g.px(13, 12, MARBLE[7] or MARBLE[#MARBLE], true) g.px(14, 12, MARBLE[3], true)
  if v == 0 then g.ball { cx = 14, cy = 5, rx = 5.6, ry = 3.6, ramp = MARBLE, k = -0.12 }
  else g.part() for x = 8, 20 do g.set(x, 5 + math.abs(x - 14) // 3, RUG, 0.8) g.set(x, 6 + math.abs(x - 14) // 3, RUG, 0.5) end end
end) end
-- Leggio con il libro incatenato (r 9).
prop("lectern", 30, 42, 15, 34, function(g)
  g.lathe { cx = 15, y0 = 33, y1 = 40, w = K.curve { { 0, 5 }, { 0.5, 9 }, { 1, 11 } }, ramp = WOOD, k = 0 }
  g.lathe { cx = 15, y0 = 18, y1 = 34, w = K.curve { { 0, 3 }, { 0.5, 4 }, { 1, 3 } }, ramp = WOOD, k = 0.04 }
  g.poly({ { 3, 6 }, { 27, 6 }, { 29, 20 }, { 1, 20 } }, WOOD, function(_, y) return y < 8 and 0.86 or 0.56 end)
  g.plate(6, 5, 18, 13, WINE, 0.5) g.plate(6, 17, 18, 3, IVORY, 0.66)
  for i = 0, 17 do local y = 6 + floor(i * 0.7) g.px(6 + i, y, IRON[i % 2 == 0 and 6 or 4], true) g.px(23 - i, y, IRON[i % 2 == 0 and 5 or 3], true) end
  g.plate(12, 9, 6, 6, BRASS, 0.6) g.px(14, 12, K.INK) g.px(15, 12, K.INK)
  for y = 20, 34 do g.px(4 + (y % 2), y, IRON[y % 2 == 0 and 6 or 3]) end
end)
-- Lampada a stelo, spenta (Anticamera, r 9).
prop("lamp_dead", 26, 54, 13, 46, function(g)
  g.lathe { cx = 13, y0 = 45, y1 = 52, w = K.curve { { 0, 3 }, { 0.5, 8 }, { 1, 10 } }, ramp = IRON, k = 0.1 }
  g.lathe { cx = 13, y0 = 14, y1 = 46, w = function(t) return (t > 0.45 and t < 0.52) and 2.6 or 1.5 end, ramp = BRASS, k = -0.1 }
  g.lathe { cx = 13, y0 = 3, y1 = 15, w = K.curve { { 0, 4 }, { 0.5, 8 }, { 1, 10 } }, mat = function(_, t) if t > 0.88 then return BRASS, -0.06 end return RUG, 0.08 end }
  g.ball { cx = 13, cy = 2, rx = 1.6, ry = 1.6, ramp = BRASS }
end)
-- Scaffale basso a due facce 48×14: dorsi bianchi davanti, libri posati sopra.
for v = 0, 2 do prop("shelf48_" .. v, 50, 42, 25, 33, function(g)
  g.plate(1, 14, 48, 13, WOOD, 0.62, function(x, y) return (hash(x // 6, y, v) - 0.5) * 0.1 end)
  g.plate(1, 27, 48, 14, WOOD, 0.4)
  g.part()
  for y = 29, 38 do for x = 3, 46 do g.set(x, y, WOOD, 0.02) end end
  local x, i = 3, 0
  while x < 46 do
    i = i + 1
    local w = hash(i, v, 11) > 0.6 and 3 or 2
    if hash(i, v, 12) > 0.12 then
      local top, r, k = 29 + floor(hash(i, v, 13) * 3), hash(i, v, 14) > 0.75 and MARBLE or IVORY, 0.56 + hash(i, v, 15) * 0.26
      for y = top, 38 do for q = 0, w - 1 do if x + q < 47 then g.set(x + q, y, r, k - (q == w - 1 and 0.22 or 0)) end end end
    end
    x = x + w
  end
  g.plate(24, 28, 2, 12, WOOD, 0.6)
  -- Libri di piatto in cima, mai negli stessi posti.
  local bx = 6 + v * 12
  g.plate(bx, 16, 12, 7, IVORY, 0.7) g.plate(bx, 23, 12, 2, IVORY, 0.42) g.plate(bx + 1, 12, 10, 6, MARBLE, 0.56) g.plate(bx + 1, 18, 10, 2, IVORY, 0.44)
  if v ~= 1 then g.plate(36 - v * 14, 17, 7, 8, WINE, 0.36) end
end) end
-- Schedario 40×14: cassetti con le targhette, uno socchiuso pieno di schede.
for v = 0, 2 do prop("drawers40_" .. v, 42, 44, 21, 35, function(g)
  g.plate(1, 13, 40, 13, WOOD, 0.62, function(x, y) return (hash(x // 5, y, v) - 0.5) * 0.1 end)
  g.plate(1, 26, 40, 17, WOOD, 0.34)
  for r = 0, 1 do for i = 0, 4 do
    local x, y = 2 + i * 8, 27 + r * 8
    g.plate(x, y, 7, 7, WOOD, 0.52) g.part()
    for q = 1, 4 do g.set(x + q, y + 2, IVORY, 0.76) end g.px(x + 3, y + 5, BRASS[7]) g.px(x + 4, y + 5, BRASS[5])
  end end
  local o = 2 + ((v * 2 + 1) % 5) * 8
  g.plate(o, 28, 7, 5, IVORY, 0.72, function(_, _, i) return i % 2 == 1 and -0.26 or 0 end) g.plate(o - 1, 32, 9, 8, WOOD, 0.66) g.px(o + 3, 36, BRASS[8] or BRASS[#BRASS]) g.px(o + 2, 34, IVORY[6]) g.px(o + 3, 34, IVORY[6]) g.px(o + 4, 34, IVORY[6])
  if v == 0 then g.plate(26, 15, 9, 7, IVORY, 0.66) elseif v == 1 then g.ball { cx = 10, cy = 15, rx = 3, ry = 3.4, ramp = K.NAVY, k = 0 } else g.plate(8, 15, 13, 4, IVORY, 0.6) end
end) end
-- Fontanella di marmo a filo del pavimento: l'acqua è inchiostro; dopo l'uso resta asciutta.
for f = 0, 1 do
  local g = flat(44, 24)
  for y = 0, 23 do for x = 0, 43 do
    local d = ((x - 21.5) / 21) ^ 2 + ((y - 11.5) / 10.5) ^ 2
    local e = ((x - 21.5) / 16) ^ 2 + ((y - 11) / 7) ^ 2
    if d < 1 then
      if e >= 1 then
        local a = math.atan(y - 11.5, (x - 21.5) * 0.5)
        g.s(x, y, MARBLE, d > 0.88 and 0.14 or (y < 11 and 0.56 or 0.7) - (floor((a + PI) * 12 / (2 * PI)) ~= floor((a + PI + 0.12) * 12 / (2 * PI)) and 0.26 or 0) - (e < 1.16 and 0.2 or 0), 0.2)
      elseif f == 0 then g.s(x, y, K.NAVY, e > 0.82 and y < 11 and 0.02 or 0.24 + (y - 5) * 0.012, 0.3)
      else g.s(x, y, MARBLE, (y < 9 and 0.12 or 0.26) + (hash(x // 3, y, 6) > 0.8 and -0.1 or 0), 0.3) end
    end
  end end
  push("font_" .. f, g.image(), 44, 24, 22, 11)
end
-- Rosone intarsiato nel legno (atrio), attorno al silenzio: petali e un cerchio di ottone. A terra.
do
  local g = flat(136, 136)
  for y = 0, 135 do for x = 0, 135 do
    local dx, dy = x - 67.5, y - 67.5
    local d, a = math.sqrt(dx * dx + dy * dy), math.atan(dy, dx)
    local p = math.abs(math.sin(a * 6))
    if d > 43 and d < 67 and y % 8 ~= 7 then
      if d < 45 or (d > 63 and d < 65) then g.s(x, y, BRASS, 0.24, 0.2)
      elseif d >= 65 then g.s(x, y, PANEL, 0.3, 0.2)
      elseif d - 46 < p * 15 then g.s(x, y, (d - 46 > p * 15 - 1.6) and PANEL or RUG, (d - 46 > p * 15 - 1.6) and 0.62 or 0.4, 0.25)
      else g.s(x, y, PANEL, 0.24, 0.3) end
    end
  end end
  push("rose", g.image(), 136, 136, 68, 68)
end
-- Righe d'inchiostro sui dorsi dello scaffale basso.
do
  local g = flat(44, 10)
  for i = 0, 21 do if hash(i, 41) > 0.35 then for y = 0, 5 do if hash(i, y, 42) > 0.25 then g.px(i * 2 + 1, 2 + y, "#1a2a58") end end end end
  push("ink_shelf", g.image(), 44, 10, 22, 0)
end

-- Porta: stipiti di legno con capitello di marmo; due battenti (metà sinistra e metà destra, 10 px l'una).
prop("door_frame", 32, 24, 16, 23, function(g)
  for _, x in ipairs({ 0, 26 }) do
    g.plate(x, 2, 6, 22, PANEL, x == 0 and 0.72 or 0.56, function(_, _, i, j) return (i == 2 or i == 3) and j > 3 and j < 18 and -0.14 or 0 end)
    g.plate(x, 20, 6, 4, MARBLE, 0.46)
  end
  g.plate(0, 0, 32, 3, PANEL, 0.86)
  g.plate(12, 0, 8, 5, MARBLE, 0.62) g.px(14, 2, K.INK) g.px(17, 2, K.INK)
  g.px(6, 3, PANEL[4]) g.px(25, 3, PANEL[4])
end)
for _, d in ipairs({ "door_grate", "door_grate_cursed", "door_grate_elite" }) do
  local g = flat(20, 21)
  local el = d == "door_grate_elite"
  local r, k = el and IRON or WOOD, el and 0.06 or -0.04
  if d == "door_grate_cursed" then k = -0.16 end
  for s = 0, 1 do
    local x = s * 10
    g.rect(x, 0, 10, 21, r, 0.42 + k, 0.25) g.rect(x, 0, 1, 21, r, 0.68 + k, 0) g.rect(x + 9, 0, 1, 21, r, 0.08, 0) g.rect(x, 0, 10, 1, r, 0.74 + k, 0)
    for _, y in ipairs({ 3, 12 }) do
      g.rect(x + 2, y, 6, 6, r, 0.3 + k, 0.2) g.rect(x + 2, y, 6, 1, r, 0.12, 0) g.rect(x + 2, y, 1, 6, r, 0.14, 0) g.rect(x + 2, y + 5, 6, 1, r, 0.62 + k, 0) g.rect(x + 7, y, 1, 6, r, 0.58 + k, 0)
    end
    g.s(s == 0 and 8 or 11, 10, BRASS, 0.9, 0) g.s(s == 0 and 8 or 11, 11, BRASS, 0.5, 0)
    if el then for q = 0, 2 do g.s(x + 2 + q * 3, 19, r, 0.95, 0) g.s(x + 2 + q * 3, 20, r, 1, 0) g.s(x + 1 + q * 3, 2, BRASS, 0.7, 0) end end
  end
  if d == "door_grate_cursed" then
    -- Cucita: filo chiaro a croci sulla battuta, inchiostro che cola.
    for y = 1, 19, 3 do for q = -2, 2 do g.px(9.5 + q, y + (q + 2) // 2, "#d8c49a") g.px(9.5 + q, y + (2 - q) // 2, "#b49a80") end end
    for _, p in ipairs({ { 3, 6, 9 }, { 5, 9, 7 }, { 14, 4, 11 }, { 17, 10, 6 } }) do for y = p[2], p[2] + p[3] do g.s(p[1], y, K.NAVY, 0.08, 0) if y < p[2] + 4 then g.s(p[1] + 1, y, K.NAVY, 0.14, 0) end end end
  end
  push(d, g.image(), 20, 21, 10, 20)
end
-- Il nastro di carta con il sigillo che chiude i battenti in combattimento: intero, e le due metà strappate.
do
  local g = flat(20, 7)
  g.rect(0, 2, 20, 3, IVORY, 0.74, 0) g.rect(0, 4, 20, 1, IVORY, 0.5, 0)
  for y = 0, 6 do for x = 7, 13 do local d = (x - 10) ^ 2 + (y - 3) ^ 2 if d < 11 then g.s(x, y, WINE, d < 3 and 0.34 or 0.5 - (x + y - 13) * 0.05, 0) end end end
  g.s(9, 2, WINE, 0.74, 0)
  push("door_strip", g.image(), 20, 7, 10, 3)
end

-- ─── Uscita ──────────────────────────────────────────────────────────────────────────────────────────────────────

local function strip(imgs, w, h)
  local img = Image(w * #imgs, h, ColorMode.RGB)
  for i, im in ipairs(imgs) do img:drawImage(im, Point((i - 1) * w, 0)) end
  return img
end
strip(TILES, 16, 16):saveAs(OUT .. "biblioteca_tiles.png")
strip(WALLS, 32, 22):saveAs(OUT .. "biblioteca_walls.png")
local SW, x, y, rowH, rects = 256, 0, 0, 0, {}
for _, p in ipairs(PROPS) do
  if x + p.W > SW then x, y, rowH = 0, y + rowH + 1, 0 end
  rects[#rects + 1] = { p = p, x = x, y = y }
  x = x + p.W + 1
  rowH = math.max(rowH, p.H)
end
local atlas, js = Image(SW, y + rowH, ColorMode.RGB), {}
for _, r in ipairs(rects) do
  atlas:drawImage(r.p.img, Point(r.x, r.y))
  js[#js + 1] = string.format('"%s":[%d,%d,%d,%d,%d,%d]', r.p.name, r.x, r.y, r.p.W, r.p.H, r.p.ax, r.p.ay)
end
atlas:saveAs(OUT .. "biblioteca_props.png")
local function idx(t)
  local o = {}
  for k, v in pairs(t) do o[#o + 1] = string.format('"%s":[%s]', k, table.concat(v, ",")) end
  table.sort(o)
  return "{" .. table.concat(o, ",") .. "}"
end
local wi = {}
for i = 1, #WALLS do if WINFO[i] then wi[#wi + 1] = string.format('"%d":{%s}', i - 1, WINFO[i]) end end
local f = io.open(OUT .. "biblioteca_env.json", "w")
f:write(string.format('{"tiles":%s,"walls":%s,"wallInfo":{%s},"props":{%s}}\n', idx(TIDX), idx(WIDX), table.concat(wi, ","), table.concat(js, ",")))
f:close()
return string.format("%d piastrelle, %d pareti, %d oggetti", #TILES, #WALLS, #PROPS)
