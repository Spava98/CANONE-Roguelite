-- Ambiente del Canneto d'Ottone (docs/plan/canneto-art.md), con il kit «lume»:
--   aseprite -b --script art/aseprite/canneto_env.lua     (oppure dofile da aseprite-live → run_lua)
-- Pavimento freddo di fuliggine, ottone caldo. Rosa del pericolo mai usato; azzurro solo per la canna accordata.
-- Esce in godot/assets/env/ (stesso formato di navata_env.lua, letto da view/room_env.gd):
--   canneto_tiles.png  piastrelle 16×16       canneto_walls.png  pezzi di parete 32×22
--   canneto_props.png  oggetti e porte        canneto_organ.png  canna d'organo: 8 stati × 4 schemi di tiro
--   canneto_env.json   indici, rettangoli e ancore

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local OUT = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, PI = K.hash, math.pi

local SOOT = K.ramp { "#080a10", "#0c0e14", "#12141c", "#1a1c28", "#22242f", "#2e303c" }
local BRICK = K.ramp { "#0c0a12", "#1c1620", "#30242c", "#4a3638", "#6a4c44", "#8a6654" }
local GLOW = K.ramp { "#58301c", "#a05420", "#f07830", "#ffb040", "#ffe27a", "#fffbe0" }
local BRASS, VERD, IRON, WOOD, WINE, IVORY = K.BRASS, K.VERD, K.BLACK, K.WOOD, K.WINE, K.IVORY

-- ─── Superfici piatte (piastrelle, pareti): niente contorno né bordi di luce, si toccano fra loro ────────────────

local function flat(W, H)
  local t = {}
  local g = { W = W, H = H }
  function g.px(x, y, c)
    x, y = math.floor(x), math.floor(y)
    if x >= 0 and y >= 0 and x < W and y < H then t[y * W + x] = K.col(c) end
  end
  function g.s(x, y, r, v, amp) g.px(x, y, K.shade(r, v, math.floor(x), math.floor(y), amp or 0.35)) end
  function g.rect(x, y, w, h, r, v, amp) for j = y, y + h - 1 do for i = x, x + w - 1 do g.s(i, j, r, v, amp) end end end
  -- Tubo: orizzontale o verticale, luce in alto a sinistra.
  function g.pipe(x, y, w, h, r, k)
    for j = 0, h - 1 do for i = 0, w - 1 do
      local n, q
      if w >= h then n, q = h, j else n, q = w, i end
      local u = n == 1 and 0.4 or q / (n - 1)
      g.s(x + i, y + j, r, (u < 0.2 and 0.62 or u < 0.45 and 0.8 or u < 0.75 and 0.5 or 0.26) + (k or 0), 0.2)
    end end
  end
  function g.image()
    local img = Image(W, H, ColorMode.RGB)
    for i, c in pairs(t) do img:drawPixel(i % W, i // W, app.pixelColor.rgba(math.floor(c[1] + 0.5), math.floor(c[2] + 0.5), math.floor(c[3] + 0.5), 255)) end
    return img
  end
  return g
end

-- ─── Piastrelle: mattoni 16×8 a file sfalsate ────────────────────────────────────────────────────────────────────

local TILES, TIDX = {}, {}
local function tile(name, fn)
  local g = flat(16, 16)
  fn(g, #TILES)
  TILES[#TILES + 1] = g.image()
  TIDX[name] = TIDX[name] or {}
  table.insert(TIDX[name], #TILES - 1)
end
-- `joint(x, y)`: colore delle fughe, nil = fuliggine.
local function bricks(g, s, joint)
  for row = 0, 1 do
    for x = 0, 15 do for y = 0, 7 do
      local bx = (x + row * 8) % 16
      local id = row == 0 and 0 or (x < 8 and 1 or 0)
      local yy = row * 8 + y
      if y == 7 or bx == 15 then
        local c = joint and joint(x, yy)
        if c then g.px(x, yy, c) else g.s(x, yy, SOOT, 0.1, 0) end
      else
        -- I mattoni sfalsati continuano nella piastrella accanto: la luce di base cambia poco.
        local v = 0.55 + (hash(s, row, 3) - 0.5) * (row == 0 and 0.12 or 0.03)
        if y == 0 then v = v + 0.16 elseif bx == 0 then v = v + 0.09 elseif y == 6 then v = v - 0.1 end
        local n = hash(x + s * 16, yy, 7)
        if n > 0.93 then v = v + 0.17 elseif n < 0.07 then v = v - 0.18 end
        g.s(x, yy, SOOT, v, 0.25)
      end
    end end
  end
end
local function crack(g, s, len)
  local x, y = 3 + math.floor(hash(s, 1) * 9), 1 + math.floor(hash(s, 2) * 3)
  for i = 1, len do
    g.s(x, y, SOOT, 0, 0)
    g.s(x + 1, y, SOOT, 0.86, 0)
    local d = hash(s, i, 9)
    x = x + (d < 0.36 and -1 or d > 0.64 and 1 or 0)
    y = y + 1
  end
end

for s = 0, 3 do tile("clean", function(g) bricks(g, s) end) end
for s = 0, 2 do tile("worn", function(g)
  bricks(g, s + 10)
  local cx, cy = 5 + hash(s, 7) * 6, 5 + hash(s, 8) * 6
  for y = 0, 15 do for x = 0, 15 do
    local d = ((x - cx) / 4.5) ^ 2 + ((y - cy) / 3) ^ 2
    if d < 1 and hash(x, y, s) > d * 0.7 then g.s(x, y, SOOT, 0.36, 0.3) end
  end end
end) end
for s = 0, 2 do tile("cracked", function(g) bricks(g, s + 20) crack(g, s + 20, 9 + s * 2) end) end
-- Ottone colato nelle fughe: freddo e spento, non brilla.
for s = 0, 2 do tile("brass", function(g)
  bricks(g, s + 30, function(x, y)
    local far = math.abs(x - 7 - s) + math.abs(y - 7) * 0.8
    if far < 7 + hash(x, y, s) * 5 then return K.shade(BRASS, 0.3 + 0.24 * hash(x // 2, y, s), x, y, 0.4) end
  end)
end) end
for s = 0, 2 do tile("verd", function(g)
  bricks(g, s + 40, function(x, y) if hash(x // 2, y // 2, s) > 0.35 then return K.shade(VERD, 0.3 + 0.2 * hash(x, y), x, y, 0.4) end end)
  for i = 0, 22 do
    local x, y = hash(s, i) * 16, hash(i, s, 3) * 16
    if hash(math.floor(x) // 5, math.floor(y) // 4, s) > 0.45 then g.s(x, y, VERD, 0.26 + 0.2 * hash(i, 5), 0.3) end
  end
end) end
tile("grate", function(g)
  bricks(g, 60)
  g.rect(1, 1, 14, 14, IRON, 0.34, 0.2)
  g.rect(1, 1, 14, 1, IRON, 0.7, 0) g.rect(1, 1, 1, 14, IRON, 0.58, 0) g.rect(1, 14, 14, 1, IRON, 0.12, 0) g.rect(14, 1, 1, 14, IRON, 0.16, 0)
  for x = 3, 12, 3 do for y = 3, 12 do
    g.s(x, y, GLOW, 0.04 + (y - 3) * 0.022, 0.4)
    g.s(x + 1, y, SOOT, 0, 0)
  end end
end)
for s = 0, 2 do tile("sprout", function(g)
  bricks(g, s + 50)
  for i = 0, 2 + s % 2 do
    local x, h = 3 + i * 4 + math.floor(hash(s, i) * 2), 4 + math.floor(hash(i, s, 2) * 5)
    local y0 = 13 - math.floor(hash(i, s) * 3)
    for y = 0, h - 1 do g.s(x, y0 - y, BRASS, 0.3 + 0.4 * y / h, 0.2) end
    g.s(x + 1, y0, SOOT, 0.02, 0) g.s(x + 2, y0, SOOT, 0.05, 0)
    g.s(x, y0 - h, BRASS, 0.82, 0) g.s(x + (hash(i, s, 5) > 0.5 and 1 or -1), y0 - h, BRASS, 0.55, 0)
  end
end) end
for s = 0, 1 do tile("soot", function(g)
  bricks(g, s + 70)
  for y = 0, 15 do for x = 0, 15 do
    local d = ((x - 7.5) / 7) ^ 2 + ((y - 7.5 - s) / 5) ^ 2
    if hash(x, y, s + 9) > 0.25 + d then g.s(x, y, SOOT, 0.12 + d * 0.2, 0.3) end
  end end
end) end
-- Binario del carrello degli stampi: due rotaie di ferro su traversine bruciate.
local function rail(g, x1)
  for x = 1, x1, 5 do g.rect(x, 2, 2, 12, WOOD, 0.24, 0.3) end
  for _, y in ipairs({ 4, 11 }) do g.rect(0, y, x1 + 1, 1, IRON, 0.62, 0) g.rect(0, y + 1, x1 + 1, 1, IRON, 0.22, 0) end
end
tile("rail", function(g) bricks(g, 90) rail(g, 15) end)
tile("rail_end", function(g) bricks(g, 91) rail(g, 9) g.rect(10, 3, 2, 10, WOOD, 0.5) g.rect(10, 3, 2, 1, WOOD, 0.8, 0) end)
-- Condotto d'ottone incassato nel pavimento: porta l'aria dalla consolle alle canne. v, h, gomiti, bocca d'arrivo.
local function duct(g, x0, x1, y0, y1, ver)
  for y = y0, y1 do for x = x0, x1 do
    local q = ver and x - 5 or y - 5
    local v = q == 0 and 0.05 or q == 5 and 0.6 or q == 1 and 0.22 or q == 4 and 0.42 or 0.33
    if q == 0 or q == 5 then g.s(x, y, q == 0 and SOOT or BRASS, q == 0 and 0 or 0.4, 0) else g.s(x, y, BRASS, v, 0.3) end
  end end
  for i = 3, 15, 8 do
    if ver and i >= y0 and i <= y1 then g.s(6, i, BRASS, 0.62, 0) g.s(9, i, BRASS, 0.5, 0) elseif not ver and i >= x0 and i <= x1 then g.s(i, 6, BRASS, 0.62, 0) g.s(i, 9, BRASS, 0.5, 0) end
  end
end
tile("duct_v", function(g) bricks(g, 80) duct(g, 5, 10, 0, 15, true) end)
tile("duct_h", function(g) bricks(g, 81) duct(g, 0, 15, 5, 10, false) end)
tile("duct_se", function(g) bricks(g, 82) duct(g, 5, 15, 5, 10, false) duct(g, 5, 10, 8, 15, true) g.rect(5, 5, 6, 6, BRASS, 0.36, 0.3) g.rect(5, 5, 6, 1, SOOT, 0, 0) g.rect(5, 5, 1, 6, SOOT, 0, 0) end)
tile("duct_sw", function(g) bricks(g, 83) duct(g, 0, 10, 5, 10, false) duct(g, 5, 10, 8, 15, true) g.rect(5, 5, 6, 6, BRASS, 0.36, 0.3) g.rect(5, 5, 6, 1, SOOT, 0, 0) end)
-- Cima dei muri laterali e parapetto in basso: mattoni bruni con cordolo d'ottone.
for v = 0, 1 do tile("side", function(g)
  g.rect(0, 0, 16, 16, BRICK, 0.2)
  g.rect(3, 0, 9, 16, BRICK, v == 1 and 0.66 or 0.52)
  g.rect(3, 0, 1, 16, BRICK, 0.8, 0) g.rect(11, 0, 1, 16, BRICK, 0.34, 0)
  g.rect(12, 0, 3, 16, BRICK, 0.26) g.rect(15, 0, 1, 16, SOOT, 0, 0) g.rect(0, 0, 3, 16, BRICK, 0.06)
  for _, y in ipairs({ 7, 15 }) do g.rect(4, y, 7, 1, BRICK, 0.24, 0) end
  g.rect(7, 0, 1, 7, BRICK, 0.36, 0)
  if v == 1 then g.pipe(2, 4, 12, 4, BRASS, -0.12) g.s(3, 5, BRASS, 0.9, 0) end
end) end
for v = 0, 1 do tile("bottom", function(g)
  g.rect(0, 0, 16, 16, BRICK, 0.06)
  g.rect(0, 0, 16, 1, SOOT, 0, 0) g.rect(0, 1, 16, 1, BRICK, 0.8, 0)
  g.rect(0, 2, 16, 5, BRICK, v == 1 and 0.62 or 0.5) g.rect(0, 7, 16, 1, BRICK, 0.2, 0)
  g.rect(7, 2, 1, 5, BRICK, 0.28, 0) g.rect(15, 2, 1, 5, BRICK, 0.28, 0)
  if v == 1 then g.pipe(5, 1, 5, 8, BRASS, -0.12) end
end) end

-- ─── Parete alta 32×22: cornicione 0–3, mattoni 4–19, zoccolo 20–21 ──────────────────────────────────────────────

local WALLS, WIDX, WINFO = {}, {}, {}
local function wall(name, fn, info)
  local g = flat(32, 22)
  local s = #WALLS
  for row = 0, 3 do for y = 0, 3 do for x = 0, 31 do
    local bx = (x + row % 2 * 4) % 8
    local yy = 4 + row * 4 + y
    if y == 3 or bx == 7 then g.s(x, yy, BRICK, 0.16, 0)
    else
      local v = 0.44 + (hash((x + row % 2 * 4) // 8 % 4, row, s) - 0.5) * 0.2 + (y == 0 and 0.12 or 0)
      -- Più scuro verso l'alto: la luce viene dai forni, in basso.
      g.s(x, yy, BRICK, v - 0.1 + row * 0.035, 0.25)
    end
  end end end
  g.rect(0, 0, 32, 1, BRICK, 0.86, 0) g.rect(0, 1, 32, 2, BRICK, 0.62) g.rect(0, 3, 32, 1, BRICK, 0.04, 0)
  for x = 3, 31, 8 do g.s(x, 1, BRASS, 0.62, 0) g.s(x, 2, BRASS, 0.3, 0) end
  g.rect(0, 20, 32, 1, BRICK, 0.2, 0) g.rect(0, 21, 32, 1, SOOT, 0, 0)
  fn(g, s)
  WALLS[#WALLS + 1] = g.image()
  WIDX[name] = WIDX[name] or {}
  table.insert(WIDX[name], #WALLS - 1)
  WINFO[#WALLS] = info
end

local function arch(g, fill)
  for x = 0, 19 do
    local dx = (x - 9.5) / 9.5
    local top = 5 + math.floor(6 * (1 - math.sqrt(math.max(0, 1 - dx * dx))))
    for y = top, 19 do
      local edge = y <= top + 1 or x < 2 or x > 17
      if edge then g.s(6 + x, y, BRICK, (x + y) % 3 == 0 and 0.4 or 0.78, 0.2) else fill(6 + x, y, x, y) end
    end
  end
end
local function keys(g, s, x0, x1)
  -- Consolle: leggio di legno, due tastiere, mancano dei tasti.
  g.rect(x0, 6, x1 - x0, 14, WOOD, 0.34) g.rect(x0, 6, x1 - x0, 1, WOOD, 0.74, 0) g.rect(x0, 19, x1 - x0, 1, WOOD, 0.06, 0)
  for _, y in ipairs({ 9, 14 }) do
    g.rect(x0, y - 1, x1 - x0, 1, WOOD, 0.1, 0)
    for x = x0, x1 - 1 do
      local n = (x + s * 32) // 2
      if hash(n, y, 5) > 0.2 then
        for j = 0, 3 do g.s(x, y + j, IVORY, x % 2 == 1 and 0.4 or (j == 3 and 0.5 or 0.78), 0) end
        if n % 7 ~= 2 and n % 7 ~= 6 and x % 2 == 1 then g.s(x, y, IRON, 0.1, 0) g.s(x, y + 1, IRON, 0.1, 0) end
      else
        for j = 0, 3 do g.s(x, y + j, WOOD, 0.04, 0) end
        if hash(n, y, 6) > 0.6 then g.s(x, y + 3, IVORY, 0.35, 0) end
      end
    end
  end
end

for s = 0, 2 do wall("plain", function(g)
  if s == 1 then for y = 5, 18 do g.s(19 + math.floor(hash(y // 2, 3) * 3), y, BRICK, 0.02, 0) end end
  if s == 2 then for x = 8, 21 do local h = 2 + math.floor(hash(x, 77) * 9) for y = 4, 4 + h do if hash(x, y, 7) > 0.3 then g.s(x, y, VERD, 0.26 + 0.26 * hash(y, x), 0.3) end end end end
end) end
wall("furnace", function(g)
  arch(g, function(x, y, i, j)
    local v = 0.1 + (j - 6) / 13 * 0.62 - math.abs(i - 9.5) * 0.02 + (hash(i // 2, j // 2, 4) - 0.5) * 0.16
    g.s(x, y, GLOW, v, 0.7)
  end)
  for x = 9, 22, 3 do for y = 13, 19 do g.s(x, y, IRON, y == 13 and 0.5 or 0.12, 0) end end
  g.rect(8, 16, 16, 1, IRON, 0.2, 0)
end, '"fire":16')
wall("arch", function(g)
  arch(g, function(x, y, i, j) g.s(x, y, SOOT, 0.02 + (j > 16 and hash(i, j) * 0.5 or 0), 0.3) end)
end)
-- Mantice: disteso e compresso (il secondo lo scambia il codice sul battito).
for f = 0, 1 do wall("bellows", function(g)
  local h = f == 0 and 11 or 8
  g.rect(5, 18, 22, 2, WOOD, 0.44) g.rect(5, 18, 22, 1, WOOD, 0.7, 0)
  g.rect(5, 17 - h, 22, 2, WOOD, 0.54) g.rect(5, 17 - h, 22, 1, WOOD, 0.8, 0)
  for y = 19 - h, 17 do
    local q = (y - (19 - h)) % (f == 0 and 3 or 2)
    local inx = q == 1 and 1 or 0
    for x = 6 + inx, 25 - inx do g.s(x, y, WINE, (q == 0 and 0.28 or q == 1 and 0.06 or 0.17) - (x > 20 and 0.06 or 0), 0.2) end
  end
  g.pipe(27, 14, 5, 3, BRASS) g.px(16, 16 - h, BRASS[6])
end, '"bellows":' .. f) end
wall("pipes", function(g)
  g.pipe(0, 6, 32, 4, BRASS, -0.05) g.pipe(0, 12, 32, 3, BRASS, -0.16)
  g.pipe(8, 4, 4, 16, BRASS, -0.02) g.pipe(21, 10, 3, 10, IRON, 0.05)
  for _, p in ipairs({ { 7, 6 }, { 7, 12 }, { 20, 12 } }) do g.rect(p[1], p[2] - 1, 6, 1, BRASS, 0.86, 0) g.rect(p[1], p[2] + 4, 6, 1, BRASS, 0.2, 0) end
  for x = 14, 17 do g.s(x, 10, VERD, 0.56, 0) g.s(x, 11, VERD, 0.36, 0) end g.s(15, 12, VERD, 0.4, 0)
end, '"steam":10')
wall("reeds", function(g)
  for i, h in ipairs({ 9, 14, 11, 15, 12, 8 }) do
    local x = 1 + i * 4
    g.pipe(x, 20 - h, 3, h, BRASS, -0.06)
    g.rect(x, 20 - h, 3, 1, SOOT, 0.02, 0)
    g.rect(x, 20 - math.floor(h * 0.45), 3, 1, BRASS, 0.18, 0)
    if i % 2 == 0 then g.s(x + 3, 21 - h, BRASS, 0.6, 0) g.s(x + 4, 20 - h, BRASS, 0.75, 0) end
  end
end)
wall("tools", function(g)
  g.rect(3, 6, 26, 2, WOOD, 0.5) g.rect(3, 6, 26, 1, WOOD, 0.78, 0)
  -- Tromba, corno, trombone appesi.
  g.pipe(6, 8, 2, 7, BRASS) g.rect(5, 15, 4, 1, BRASS, 0.7, 0) g.rect(4, 16, 6, 1, BRASS, 0.86, 0) g.rect(9, 10, 1, 4, BRASS, 0.5, 0)
  for a = 0, 23 do local t = a / 24 * PI * 2 g.s(16.5 + math.cos(t) * 3.4, 12.5 + math.sin(t) * 3.4, BRASS, 0.5 - 0.35 * math.sin(t + 0.6), 0) end
  g.rect(16, 8, 1, 2, BRASS, 0.5, 0) g.rect(18, 16, 4, 1, BRASS, 0.8, 0) g.s(20, 15, BRASS, 0.6, 0)
  g.rect(24, 8, 1, 10, BRASS, 0.76, 0) g.rect(27, 8, 1, 8, BRASS, 0.44, 0) g.rect(24, 18, 3, 1, BRASS, 0.6, 0) g.s(27, 16, BRASS, 0.86, 0) g.s(28, 17, BRASS, 0.86, 0)
end)
wall("uniforms", function(g)
  -- Divise della banda appese: vuote, spalline d'ottone, una manca.
  g.rect(2, 5, 28, 1, BRASS, 0.6, 0) g.rect(2, 6, 28, 1, BRASS, 0.2, 0)
  for i = 0, 3 do if i ~= 2 then
    local x = 4 + i * 7
    for y = 8, 18 do local w = y < 10 and 5 or (y > 15 and 5 or 4) for q = 0, w - 1 do g.s(x + q - (w > 4 and 0 or 0), y, WINE, (q == 0 and 0.3 or 0.17) - (y > 15 and 0.05 or 0), 0.2) end end
    g.s(x, 8, BRASS, 0.8, 0) g.s(x + 4, 8, BRASS, 0.7, 0) g.s(x + 2, 7, IRON, 0.5, 0)
    for y = 10, 14, 2 do g.s(x + 2, y, BRASS, 0.72, 0) end
  else g.s(20, 7, IRON, 0.6, 0) g.s(20, 8, IRON, 0.4, 0) g.s(19, 9, IRON, 0.4, 0) end end
end)
wall("moulds", function(g)
  -- Stampi: sagome di strumenti scavate in tavole di sabbia e ferro.
  for i = 0, 2 do
    local x = 2 + i * 10
    g.rect(x, 6, 9, 13, IRON, 0.42) g.rect(x, 6, 9, 1, IRON, 0.75, 0) g.rect(x + 1, 7, 7, 11, WOOD, 0.44)
    if i == 0 then g.rect(x + 4, 8, 1, 7, SOOT, 0, 0) g.rect(x + 3, 15, 3, 1, SOOT, 0, 0) g.rect(x + 2, 16, 5, 1, SOOT, 0, 0)
    elseif i == 1 then for a = 0, 15 do local q = a / 16 * PI * 2 g.s(x + 4.5 + math.cos(q) * 2.4, 12 + math.sin(q) * 2.6, SOOT, 0, 0) end g.rect(x + 4, 15, 3, 2, SOOT, 0, 0)
    else g.rect(x + 3, 8, 1, 9, SOOT, 0, 0) g.rect(x + 5, 8, 1, 7, SOOT, 0, 0) g.rect(x + 3, 16, 3, 1, SOOT, 0, 0) end
  end
end)
wall("stands", function(g)
  -- Leggii piegati, accatastati contro il muro, con qualche foglio.
  for i = 0, 2 do
    local x = 6 + i * 9
    for y = 11, 19 do g.s(x + (y - 11) * (i - 1) * 0.2, y, IRON, 0.6, 0) end
    g.s(x - 2, 19, IRON, 0.5, 0) g.s(x + 2, 19, IRON, 0.4, 0)
    for q = 0, 6 do for j = 0, 3 do g.s(x - 3 + q, 7 + j + math.floor(q * (i - 1) * 0.3), i == 1 and IVORY or IRON, (i == 1 and 0.62 or 0.4) - j * 0.05, 0.2) end end
    if i == 1 then for q = 1, 5 do g.s(x - 3 + q, 8, IVORY, 0.25, 0) g.s(x - 3 + q, 10, IVORY, 0.25, 0) end end
  end
end)
wall("chains", function(g)
  for i, h in ipairs({ 9, 13, 7 }) do local x = 5 + i * 6 for y = 4, 4 + h do g.s(x + y % 2, y, IRON, y % 2 == 0 and 0.72 or 0.4, 0) end g.rect(x - 1, 5 + h, 3, 1, IRON, 0.6, 0) g.s(x - 1, 6 + h, IRON, 0.5, 0) end
end)
wall("stops", function(g)
  -- Pomelli dei registri: file d'avorio su legno, qualcuno tirato fuori, qualcuno perso.
  g.rect(4, 6, 24, 14, WOOD, 0.36) g.rect(4, 6, 24, 1, WOOD, 0.74, 0) g.rect(27, 6, 1, 14, WOOD, 0.1, 0) g.rect(4, 19, 24, 1, WOOD, 0.06, 0)
  for r = 0, 2 do for i = 0, 4 do
    local x, y = 7 + i * 4, 9 + r * 4
    local n = hash(i, r, 21)
    if n > 0.2 then g.rect(x, y, 2, 2, IVORY, n > 0.7 and 0.85 or 0.6, 0) g.s(x + 1, y + 1, IVORY, 0.35, 0) g.s(x, y + 2, WOOD, 0.04, 0) else g.s(x, y, WOOD, 0, 0) end
  end end
end)
wall("keys_l", function(g) keys(g, 0, 4, 32) g.pipe(1, 5, 4, 15, WOOD) g.rect(0, 4, 6, 1, BRASS, 0.7, 0) end)
wall("keys_m", function(g) keys(g, 1, 0, 32) g.rect(11, 4, 10, 6, IVORY, 0.7) g.rect(16, 4, 1, 6, IVORY, 0.3, 0) for y = 5, 8, 2 do g.rect(12, y, 3, 1, WOOD, 0.3, 0) g.rect(18, y, 2, 1, WOOD, 0.3, 0) end end)
wall("keys_r", function(g) keys(g, 2, 0, 28) g.pipe(27, 5, 4, 15, WOOD) g.rect(26, 4, 6, 1, BRASS, 0.7, 0) end)
wall("drip", function(g)
  for x = 11, 21 do local h = 4 + math.floor(hash(x, 71) * 11) for y = 4, 4 + h do if hash(x, y, 7) > 0.25 then g.s(x, y, VERD, 0.3 + 0.3 * hash(y, x), 0.3) end end end
  g.rect(15, 4, 1, 16, K.COLD, 0.45, 0) g.s(15, 9, K.COLD, 0.8, 0) g.s(15, 19, K.COLD, 0.9, 0)
end, '"drip":15')

-- ─── Oggetti (contorno, volumi del kit) ──────────────────────────────────────────────────────────────────────────

local PROPS = {}
local OPT = { rim = "#7f8fb0", warm = "#ffcf8a" }
local function prop(name, W, H, ax, ay, fn)
  local g = K.canvas(W, H, OPT)
  fn(g)
  PROPS[#PROPS + 1] = { name = name, img = g.image(), W = W, H = H, ax = ax, ay = ay }
end
local function const(v) return function() return v end end

-- Ceppo con incudine (r 7).
for v = 0, 1 do prop("anvil_" .. v, 26, 30, 13, 24, function(g)
  g.lathe { cx = 13, y0 = 15, y1 = 28, w = K.curve { { 0, 6.6 }, { 0.8, 7 }, { 1, 7.4 } }, mat = function(u, t, x, y)
    if y == 19 or y == 25 then return IRON, 0.12 end
    return WOOD, (hash(math.floor(u * 6), 3, v) - 0.5) * 0.22 - 0.05
  end }
  g.part() for x = 7, 18 do for y = 14, 16 do g.set(x, y, WOOD, y == 14 and 0.85 or 0.66) end end
  g.plate(8, 13, 11, 3, IRON, 0.42) g.plate(10, 10, 7, 4, IRON, 0.36)
  g.poly({ { 1, 6 }, { 7, 5 }, { 22, 5 }, { 22, 10 }, { 8, 10 }, { 4, 8 } }, IRON, function(x, y) return y <= 5 and 0.95 or y == 6 and 0.74 or 0.5 - (y - 7) * 0.09 end)
  if v == 0 then
    -- Martello posato e un pezzo di lamiera mai finito.
    g.limb { x0 = 12, y0 = 4, x1 = 22, y1 = 2, r = 1.1, ramp = WOOD, k = 0.1 } g.plate(9, 1, 4, 5, IRON, 0.62)
  else
    g.part() for i = 0, 10 do g.set(8 + i, 4 - math.floor(math.sin(i / 10 * PI) * 2), BRASS, 0.7) g.set(8 + i, 5 - math.floor(math.sin(i / 10 * PI) * 2), BRASS, 0.42) end
  end
end) end

-- Rastrelliera 40×10: strumenti in fila sotto la polvere. Lo spessore di gioco è la base.
local function horn(g, x, y0, y1, k, dust)
  g.limb { x0 = x, y0 = y0, x1 = x, y1 = y1 - 5, r = 1.3, ramp = BRASS, k = k }
  g.lathe { cx = x, y0 = y1 - 6, y1 = y1, w = K.curve { { 0, 1.2 }, { 0.6, 1.9 }, { 1, 4 } }, ramp = BRASS, k = k }
  g.part() for i = -3, 3 do g.set(x + i, y1, BRASS, 0.9 - math.abs(i) * 0.05) end
  if dust then for i = -2, 1 do g.px(x + i, y1 - 1, K.MARBLE[4], true) end end
end
for v = 0, 2 do prop("rack40_" .. v, 42, 34, 21, 26, function(g)
  for _, x in ipairs({ 2, 37 }) do g.plate(x, 5, 3, 27, WOOD, 0.5) g.plate(x - 1, 29, 5, 4, WOOD, 0.36) end
  g.plate(1, 5, 40, 3, WOOD, 0.62)
  g.plate(4, 22, 34, 3, WOOD, 0.34)
  -- Dietro: tubi appesi; davanti: strumenti con la campana in basso.
  local order = ({ { 1, 2, 3, 1 }, { 2, 0, 1, 3 }, { 3, 1, 0, 2 } })[v + 1]
  for i, kind in ipairs(order) do
    local x = 1 + i * 8
    if kind == 1 then horn(g, x, 6, 24, 0, true)
    elseif kind == 2 then
      g.part()
      for a = 0, 47 do local t = a / 48 * PI * 2 for r = 3, 4 do g.set(x + math.cos(t) * r, 14 + math.sin(t) * r * 1.15, BRASS, 0.5 - 0.3 * math.sin(t + 0.7) + (r == 4 and 0.05 or -0.1)) end end
      g.limb { x0 = x, y0 = 7, x1 = x, y1 = 11, r = 1.1, ramp = BRASS } horn(g, x + 1, 15, 25, -0.05, true)
    elseif kind == 3 then
      -- Fagotto di legno con anelli d'ottone.
      g.limb { x0 = x, y0 = 7, x1 = x, y1 = 25, r = 1.9, mat = function(s) if s > 0.28 and s < 0.36 or s > 0.68 and s < 0.76 or s < 0.05 then return BRASS, 0.1 end return WOOD, -0.14 end }
    else
      -- Gancio vuoto e una ragnatela.
      g.line(x, 8, x, 11, BRASS[4]) g.px(x + 1, 12, BRASS[5]) g.fxline(x - 3, 8, x + 3, 13, K.MARBLE[3]) g.fxline(x + 3, 8, x - 2, 14, K.MARBLE[3])
    end
  end
  g.plate(1, 26, 40, 6, WOOD, 0.44, function(x, y, i, j) return (i % 10 == 9 and -0.18 or 0) + (j == 0 and 0.08 or 0) end)
  for i = 3, 36 do if hash(i, v, 8) > 0.62 then g.tint(i, 26, 0.18) end end
end) end

-- Fascio di canne selvatiche (r 8): sottili, storte e verdi di ossido, legate da radici. Non deve sembrare una canna d'organo.
for v = 0, 2 do prop("wild_" .. v, 28, 44, 14, 37, function(g)
  g.lathe { cx = 14, y0 = 35, y1 = 42, w = K.curve { { 0, 7 }, { 0.5, 9 }, { 1, 8 } }, ramp = VERD, k = -0.22 }
  local order = { { -7, 17 }, { 7, 20 }, { -4, 27 }, { 5, 31 }, { 0, 34 }, { -6, 11 }, { 3, 15 }, { 8, 10 } }
  for i, p in ipairs(order) do
    local x = 14 + p[1] + (hash(v, i) - 0.5) * 2
    local h = p[2] * (0.82 + 0.25 * hash(i, v, 3))
    local lean = p[1] * 0.3 + (hash(i, v, 6) - 0.5) * 4
    g.limb { x0 = x, y0 = 39, x1 = x + lean, y1 = 39 - h, r0 = 1.9, r1 = 1.4, mat = function(s, q, xx, yy)
      if s < 0.35 + hash(i, v) * 0.25 and hash(xx, yy, i) > 0.3 then return VERD, -0.06 end
      if math.floor(s * h) % 9 == 8 then return VERD, 0.05 end
      return BRASS, -0.14 end }
    g.part() for q = -1, 1 do g.set(x + lean + q, 38 - h, BRASS, 0.78 - q * 0.1) end g.px(x + lean, 38 - h, K.INK)
  end
  g.limb { x0 = 6, y0 = 36, x1 = 22, y1 = 38, r = 1.2, ramp = VERD, k = -0.05 }
end) end

-- Colonna di mattoni fasciata d'ottone: m (r 8–9), s (r 7); verd = dove gocciola.
for _, sz in ipairs({ { "s", 20, 38 }, { "m", 24, 44 } }) do for v = 0, 1 do
  local W, H = sz[2], sz[3]
  prop("column_" .. sz[1] .. "_" .. v, W, H, W // 2, H - 6, function(g)
    local c, r = W / 2, W / 2 - 4
    local mat = function(u, t, x, y)
      local row = y // 4
      if y % 4 == 3 or math.floor(u * 3.2 + (row % 2) * 0.5 + 8) ~= math.floor((u + 0.22) * 3.2 + (row % 2) * 0.5 + 8) then return BRICK, -0.24 end
      if v == 1 and hash(x, y, 4) > 0.45 + t * 0.4 then return VERD, -0.12 end
      return BRICK, 0.2 + (hash(row, math.floor(u * 3.2 + 8), v) - 0.5) * 0.14
    end
    g.lathe { cx = c, y0 = 5, y1 = H - 6, w = const(r), mat = mat }
    for _, y in ipairs({ 12, H - 15 }) do g.lathe { cx = c, y0 = y, y1 = y + 2, w = const(r + 0.8), ramp = BRASS, k = -0.04 } end
    g.plate(1, H - 9, W - 2, 8, BRICK, 0.56, function(_, _, i, j) return (j % 4 == 3 or (i + (j // 4) * 3) % 7 == 6) and -0.26 or 0 end)
    g.plate(2, 1, W - 4, 5, BRICK, 0.76)
  end)
end end

-- Crogiolo coperto (r 9): ferro nero, coperchio, una riga di calore che resta sotto il bordo.
prop("crucible", 28, 32, 14, 23, function(g)
  for _, x in ipairs({ 5, 20 }) do g.plate(x, 25, 3, 6, IRON, 0.4) end
  g.lathe { cx = 14, y0 = 10, y1 = 28, w = K.curve { { 0, 11 }, { 0.35, 11.6 }, { 0.8, 9 }, { 1, 6 } }, ramp = IRON, k = 0.06 }
  g.lathe { cx = 14, y0 = 9, y1 = 12, w = const(12), ramp = BRASS, k = -0.14 }
  g.part() for x = 5, 22 do if hash(x, 2) > 0.3 then g.px(x, 13, GLOW[1 + math.floor(hash(x, 5) * 2)]) end end
  g.ball { cx = 14, cy = 8, rx = 11, ry = 4.4, ramp = IRON, k = 0.16 }
  g.plate(12, 2, 4, 3, BRASS, 0.62)
  g.px(7, 18, BRASS[6]) g.px(14, 20, BRASS[6]) g.px(20, 18, BRASS[5])
end)

-- Campana di grammofono piantata a terra (r 10).
prop("gramophone", 40, 46, 20, 37, function(g)
  g.lathe { cx = 20, y0 = 34, y1 = 44, w = K.curve { { 0, 7 }, { 0.4, 11 }, { 1, 12 } }, ramp = WOOD, k = 0 }
  g.limb { x0 = 20, y0 = 38, x1 = 19, y1 = 24, r0 = 3.4, r1 = 4.6, ramp = BRASS, k = -0.06 }
  g.ball { cx = 20, cy = 15, rx = 18, ry = 13.5, mat = function(u, vv, x, y)
    local a = math.atan(y - 15, (x - 20) * 0.75)
    return BRASS, (math.floor((a + PI) * 12 / (PI * 2) * 1.0 + 0.5) % 2 == 0 and 0.02 or -0.16) end }
  -- Dentro: buio verso la gola.
  g.part()
  for y = 5, 26 do for x = 6, 34 do
    local d = ((x - 20) / 13.5) ^ 2 + ((y - 15.5) / 9.8) ^ 2
    if d < 1 then
      local a = math.atan(y - 15.5, (x - 20) * 0.75)
      g.set(x, y, BRASS, 0.05 + d * 0.42 + (y > 15 and 0.12 or 0) - (math.floor((a + PI) * 12 / (PI * 2) + 0.5) % 2 == 0 and 0 or 0.09))
      if d < 0.1 then g.px(x, y, K.INK) end
    end
  end end
  for i = 0, 8 do local q = hash(i, 3) * 6 g.px(5 + q, 21 + hash(i, 8) * 5, VERD[4], true) end
end)

-- Canna caduta 48×10: tubo grosso a terra, giunto al centro, un capo schiacciato.
for v = 0, 2 do prop("pipe48_" .. v, 50, 20, 25, 12, function(g)
  g.limb { x0 = 6, y0 = 11, x1 = 44, y1 = 11, r = 6.2, mat = function(s, q, x, y)
    if hash(x // 2, y, v) > 0.8 and q > 0 then return VERD, -0.08 end return BRASS, -0.1 end }
  for _, x in ipairs({ 13 + v * 3, 33 - v }) do g.limb { x0 = x, y0 = 11, x1 = x + 3, y1 = 11, r = 7, butt = true, ramp = BRASS, k = 0.02 } end
  -- Bocca vuota a sinistra.
  g.part() for y = 5, 17 do for x = 1, 7 do local d = ((x - 4) / 3.4) ^ 2 + ((y - 11) / 6.4) ^ 2 if d < 1 then if d > 0.55 then g.set(x, y, BRASS, 0.8 - (y - 5) * 0.04) else g.px(x, y, K.INK) end end end end
  for x = 22, 26 do g.px(x, 8, K.INK, true) end g.px(23, 9, BRASS[7], true) g.px(24, 9, BRASS[7], true) g.px(25, 9, BRASS[7], true)
end) end

-- Staffa da fonderia 40×14: cassa di ferro e legno, sabbia pressata e lo stampo di uno strumento.
for v = 0, 2 do prop("flask40_" .. v, 42, 28, 21, 19, function(g)
  g.plate(1, 4, 40, 15, IRON, 0.56)
  g.plate(4, 6, 34, 11, WOOD, 0.56, function(x, y) return (hash(x, y, v) - 0.5) * 0.16 end)
  local function cut(x, y) g.px(x, y, K.INK, true) g.px(x, y + 1, WOOD[6], true) end
  if v == 0 then for x = 9, 27 do cut(x, 11) end for q = 0, 4 do for y = 11 - q, 11 + q do g.px(28 + q, y, K.INK, true) end end
  elseif v == 1 then for a = 0, 31 do local q = a / 32 * PI * 2 cut(16 + math.cos(q) * 5, 11 + math.sin(q) * 3.4) end for x = 21, 31 do cut(x, 11) end for q = 0, 2 do g.line(31 + q, 10 - q, 31 + q, 12 + q, K.INK, true) end
  else for x = 9, 32 do cut(x, 9) cut(x, 13) end g.line(9, 9, 9, 13, K.INK, true) end
  g.plate(1, 19, 40, 8, IRON, 0.4, function(_, _, i) return i % 13 == 6 and 0.18 or 0 end)
  for _, x in ipairs({ 3, 37 }) do g.plate(x, 18, 3, 9, BRASS, 0.5) end
end) end

-- Pedale gigante nel pavimento: alzato e abbassato (senza contorno: ci si cammina sopra).
for f = 0, 1 do
  local g = flat(14, 46)
  g.rect(0, 0, 14, 46, SOOT, 0.02, 0)
  g.rect(1, 1, 12, 43 + f, WOOD, f == 0 and 0.24 or 0.15, 0.3)
  if f == 0 then g.rect(1, 1, 12, 1, WOOD, 0.46, 0) g.rect(1, 1, 1, 43, WOOD, 0.36, 0) g.rect(1, 43, 12, 2, WOOD, 0.1, 0) end
  for y = 8, 40, 8 do g.rect(3, y, 8, 1, WOOD, 0.08, 0) end
  g.rect(3, 3, 8, 2, BRASS, f == 0 and 0.42 or 0.28, 0)
  PROPS[#PROPS + 1] = { name = "pedal_" .. f, img = g.image(), W = 14, H = 46, ax = 7, ay = 23 }
end
-- Mantice enorme nel muro laterale (visto dall'alto), disteso e compresso. La bocca guarda la stanza.
for f = 0, 1 do prop("side_bellows_" .. f, 18, 66, 1, 33, function(g)
  local h = f == 0 and 60 or 50
  local y0 = 33 - h // 2
  g.plate(2, y0, 12, h, WINE, 0.15, function(_, _, i, j) local q = j % (f == 0 and 6 or 5) return q == 0 and 0.12 or q == 3 and -0.16 or 0 end)
  g.plate(1, y0 - 2, 14, 4, WOOD, 0.6) g.plate(1, y0 + h - 2, 14, 4, WOOD, 0.5)
  g.plate(13, 29, 5, 8, BRASS, 0.55)
end) end

-- Porta: arco di mattoni; saracinesca di canne (si alzano da codice, una dopo l'altra, 4 px l'una).
prop("door_frame", 32, 24, 16, 23, function(g)
  for _, x in ipairs({ 0, 26 }) do
    g.plate(x, 2, 6, 22, BRICK, x == 0 and 0.72 or 0.56, function(_, y, i, j) return (j % 5 == 4 and -0.34 or 0) + ((i == 3 and (j // 5) % 2 == 0) and -0.24 or 0) end)
  end
  g.plate(0, 0, 32, 3, BRICK, 0.82, function(_, _, i) return i % 4 == 3 and -0.3 or 0 end)
  g.plate(12, 0, 8, 5, BRASS, 0.6) g.px(15, 2, BRASS[8]) g.px(16, 2, BRASS[8])
  g.px(6, 3, BRICK[4]) g.px(25, 3, BRICK[4])
end)
-- Normale d'ottone, maledetta di metallo viola, élite di ferro con le punte.
for _, gt in ipairs({ { "door_grate", BRASS, 0 }, { "door_grate_cursed", K.LILAC, -0.1 }, { "door_grate_elite", IRON, 0.12 } }) do
  local g = flat(20, 21)
  local r, k = gt[2], gt[3]
  for i = 0, 4 do
    g.pipe(i * 4, 0, 4, 21, r, (i % 2 == 0 and -0.03 or -0.12) + k)
    g.rect(i * 4, 0, 1, 21, SOOT, 0.02, 0)
    if gt[1] == "door_grate_elite" then
      g.rect(i * 4 + 1, 9, 3, 2, BRASS, 0.6, 0) g.rect(i * 4 + 1, 18, 3, 3, SOOT, 0, 0) g.s(i * 4 + 2, 18, r, 0.9, 0) g.s(i * 4 + 2, 19, r, 0.9, 0) g.s(i * 4 + 2, 20, r, 1, 0)
    else
      g.rect(i * 4 + 1, 14 - i % 2 * 2, 2, 2, SOOT, 0, 0) g.rect(i * 4 + 1, 13 - i % 2 * 2, 2, 1, r, 0.95, 0)
      g.rect(i * 4 + 1, 20, 3, 1, r, 0.86, 0)
    end
  end
  PROPS[#PROPS + 1] = { name = gt[1], img = g.image(), W = 20, H = 21, ax = 10, ay = 20 }
end
-- Ciuffi di canne vive per i bordi (non fermano nessuno); due fotogrammi: dritte e piegate di un pixel.
for v = 0, 2 do for f = 0, 1 do prop("reeds_" .. v .. "_" .. f, 18, 30, 9, 28, function(g)
  local n = 3 + v % 2
  for i = 0, n do
    local x = 3 + i * (12 / n) + (hash(v, i) - 0.5) * 2
    local h = 11 + hash(i, v, 2) * 13
    local lean = (hash(i, v, 4) - 0.5) * 4 + f
    g.limb { x0 = x, y0 = 28, x1 = x + lean, y1 = 28 - h, r0 = 1.5, r1 = 1.2, mat = function(s) if s > 0.42 and s < 0.5 then return VERD, 0 end return BRASS, -0.12 + s * 0.12 end }
    -- La punta si apre in una piccola campana.
    g.part() for q = -1, 1 do g.set(x + lean + q, 27 - h, BRASS, 0.84 - q * 0.08) end
    g.px(x + lean, 27 - h, K.INK)
  end
end) end end

-- ─── Canna d'organo: colonne = stato, righe = schema di tiro ─────────────────────────────────────────────────────
-- Stati: 0 riposo, 1 vibra sul battito, 2–4 carica, 5 salva, 6–7 accordata. Ancora (17, 39): centro della collisione (r 8).

local OW, OH = 34, 48
local PATTERNS = { "croce", "anello", "mira", "ventaglio" }
local TUNED = K.ramp { "#16324a", "#2b6484", "#6fd6ff", "#c9f0ff", "#ffffff" }
local function organ(state, pat)
  local g = K.canvas(OW, OH, OPT)
  local charge = state >= 2 and state <= 4 and state - 1 or 0
  local fire, tuned = state == 5, state >= 6
  local cx = 17
  -- Base di ferro, diversa per ogni schema: si capisce dove spara prima ancora che spari.
  if pat == "croce" then
    g.plate(3, 38, 28, 6, IRON, 0.5) g.plate(12, 35, 10, 12, IRON, 0.62)
    for _, x in ipairs({ 4, 29 }) do g.px(x, 41, BRASS[7]) end
  elseif pat == "anello" then
    g.lathe { cx = cx, y0 = 36, y1 = 45, w = K.curve { { 0, 11 }, { 0.4, 12 }, { 1, 10.5 } }, mat = function(u, t) if math.floor((u + 4) * 3.2) % 2 == 0 and t > 0.35 and t < 0.7 then return BRASS, 0.05 end return IRON, 0.12 end }
  elseif pat == "mira" then
    g.lathe { cx = cx, y0 = 41, y1 = 46, w = const(8.5), ramp = IRON, k = 0.05 }
    g.lathe { cx = cx, y0 = 36, y1 = 41, w = K.curve { { 0, 9.5 }, { 1, 6 } }, ramp = BRASS, k = -0.08 }
  else
    g.poly({ { 9, 36 }, { 25, 36 }, { 32, 46 }, { 2, 46 } }, IRON, function(x, y) return (y == 36 and 0.85 or 0.5) - ((x + y) % 7 == 0 and 0.2 or 0) end)
  end
  local dy = fire and 2 or 0
  local fat = charge * 0.35 + (fire and -0.2 or 0)
  local bend = tuned and 0 or 1
  -- Tre canne: i lati prima, quella grande davanti.
  for i, p in ipairs({ { -7, 20, -1 }, { 7, 24, 1 }, { 0, 32, 0 } }) do
    local shake = state == 1 and (i == 3 and 0 or p[3]) or 0
    local x, h = cx + p[1] + shake, p[2] - dy
    local lean = p[3] * bend * 1.5
    local r = (i == 3 and 3.7 or 3) + fat
    local y1 = 39
    local mouth = y1 - math.floor(h * 0.42)
    g.lathe { cx = function(t) return x + lean * (1 - t) end, y0 = y1 - h, y1 = y1, w = function(t) return r + (t < 0.08 and 0.7 or 0) + (charge > 0 and math.sin(t * PI) * charge * 0.25 or 0) end,
      mat = function(u, t, px, py)
        local k = tuned and 0.14 or -0.06
        if not tuned and hash(px // 2, py // 3, i) > 0.86 and t > 0.5 then return VERD, -0.06 end
        if charge > 0 and t > 1 - charge * 0.24 then return BRASS, k + 0.22 end
        return BRASS, k
      end }
    -- Bocca: a riposo una fessura, in carica si apre e si accende.
    local open = charge > 0 and charge or (fire and 3 or 1)
    local mx = x + lean * 0.42
    local C = tuned and TUNED or GLOW
    g.part()
    for yy = 0, open do for xx = -2, 1 do g.px(mx + xx + 0.5, mouth - yy, (charge > 0 or fire or tuned) and C[math.min(#C, 2 + yy + (charge > 1 and 1 or 0))] or K.INK, true) end end
    g.px(mx - 1.5, mouth + 1, BRASS[7], true) g.px(mx - 0.5, mouth + 1, BRASS[7], true) g.px(mx + 0.5, mouth + 1, BRASS[6], true)
    -- Cima cava.
    for xx = -2, 1 do g.px(x + lean + xx + 0.5, y1 - h, tuned and TUNED[2] or (charge == 3 and GLOW[3] or K.INK), true) end
    if tuned then for yy = y1 - h + 3, y1 - 3 do if yy ~= mouth and yy ~= mouth - 1 then g.px(x - r + 1.6, yy, K.mix(BRASS[7], TUNED[3], 0.7), true) end end end
  end
  -- Fascia che le tiene insieme.
  g.plate(6, 34, 22, 3, IRON, 0.56) g.px(9, 35, BRASS[7]) g.px(24, 35, BRASS[7])
  if charge > 0 then for x = 7, 26 do if hash(x, charge) < charge * 0.3 then g.px(x, 33, GLOW[2 + charge], true) end end end
  if tuned then
    -- Una nota sopra la canna grande.
    local b = state == 7 and 1 or 0
    for y = 0, 4 do g.fxp(19, 0 + y + b, TUNED[3]) end g.fxp(20, b, TUNED[4]) g.fxp(21, 1 + b, TUNED[3])
    g.fxp(17, 4 + b, TUNED[3]) g.fxp(18, 4 + b, TUNED[4]) g.fxp(17, 5 + b, TUNED[3]) g.fxp(18, 5 + b, TUNED[3])
  end
  return g.image()
end
local OSH = Image(OW * 8, OH * 4, ColorMode.RGB)
for r, pat in ipairs(PATTERNS) do for s = 0, 7 do OSH:drawImage(organ(s, pat), Point(s * OW, (r - 1) * OH)) end end
OSH:saveAs(OUT .. "canneto_organ.png")

-- ─── Uscita ──────────────────────────────────────────────────────────────────────────────────────────────────────

local function strip(imgs, w, h)
  local img = Image(w * #imgs, h, ColorMode.RGB)
  for i, im in ipairs(imgs) do img:drawImage(im, Point((i - 1) * w, 0)) end
  return img
end
strip(TILES, 16, 16):saveAs(OUT .. "canneto_tiles.png")
strip(WALLS, 32, 22):saveAs(OUT .. "canneto_walls.png")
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
atlas:saveAs(OUT .. "canneto_props.png")
local function idx(t)
  local o = {}
  for k, v in pairs(t) do o[#o + 1] = string.format('"%s":[%s]', k, table.concat(v, ",")) end
  table.sort(o)
  return "{" .. table.concat(o, ",") .. "}"
end
local wi = {}
for i = 1, #WALLS do if WINFO[i] then wi[#wi + 1] = string.format('"%d":{%s}', i - 1, WINFO[i]) end end
local f = io.open(OUT .. "canneto_env.json", "w")
f:write(string.format('{"tiles":%s,"walls":%s,"wallInfo":{%s},"props":{%s},"organ":{"w":%d,"h":%d,"ax":17,"ay":39,"rows":["%s"]}}\n',
  idx(TIDX), idx(WIDX), table.concat(wi, ","), table.concat(js, ","), OW, OH, table.concat(PATTERNS, '","')))
f:close()
return string.format("%d piastrelle, %d pareti, %d oggetti", #TILES, #WALLS, #PROPS)
