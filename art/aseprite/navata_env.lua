-- Ambiente della Navata Allagata (docs/plan/navata-art.md §4–5, §11), generato in Aseprite headless:
--   aseprite-live → run_lua: return dofile("C:/Users/loren/Desktop/RogueLite/art/aseprite/navata_env.lua")
-- Luce da in alto a sinistra, contorno #080a14 solo su ciò che sta in piedi, rosa del pericolo mai usato.
-- Esce in godot/assets/env/:
--   navata_tiles.png  piastrelle 16×16 in fila (indici in navata_env.json → tiles)
--   navata_walls.png  pezzi della parete alta 32×22 in fila (indici in navata_env.json → walls)
--   navata_props.png  oggetti di scena e porte, impacchettati (rettangoli e ancore in navata_env.json → props)
--   navata_env.json

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local OUT = ROOT .. "godot/assets/env/"

-- ─── Colori ─────────────────────────────────────────────────────────────

local function hex(s)
  if type(s) ~= "string" then return s end
  local n = tonumber(s:sub(2, 7), 16)
  local a = #s >= 9 and tonumber(s:sub(8, 9), 16) or 255
  return Color { r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255, a = a }
end
local function mix(a, b, k)
  a, b = hex(a), hex(b)
  return Color { r = a.red + (b.red - a.red) * k, g = a.green + (b.green - a.green) * k, b = a.blue + (b.blue - a.blue) * k, a = 255 }
end
local DEEP, WARM = hex("#0a0c1e"), hex("#f4f0ff")
local function tone(col, k)
  local c = hex(col)
  if k < 0 then return mix(c, DEEP, math.min(0.85, -k * 0.28)) end
  if k > 0 then return mix(c, WARM, math.min(0.9, k * 0.22)) end
  return c
end

local INK = "#080a14"
local STONE = { "#0d1122", "#151d35", "#1b2644", "#2c3a68", "#42548f", "#5567a6", "#7a8cd0" }
local FLOOR = { "#172039", "#19233f", "#151d35", "#1b2644" }
local WATER = { "#0f2a3a", "#1f5a74", "#3f9fc0", "#7fd6f0", "#bff4ff" }
local MOSS = { "#1e3a30", "#2a6a58", "#4aa86a", "#7fd6b0" }
local BRASS = { "#3a3020", "#5e6e72", "#8a7444", "#c9a65a" }
local WOOD = { "#2a1a10", "#5a3a22", "#8a5a32", "#a8744a" }
local FLAME = { "#c06a20", "#ffcf5c", "#fff0b0" }
local GLASS = { "#ffcf5c", "#6fd6ff", "#9a6fd0", "#4aa86a" }
local CARPET = { "#3a1420", "#5a2030", "#7a3040" }
local CLOTH = { "#a9c6c4", "#d8e8e0" }

-- Rumore deterministico.
local function hash(a, b, c)
  local h = math.sin(a * 127.1 + b * 311.7 + (c or 0) * 74.7) * 43758.5453
  return h - math.floor(h)
end

-- ─── Tela ───────────────────────────────────────────────────────────────
-- body riceve il contorno (se outline), fx no (fiamme, scintille, acqua).

local function canvas(W, H, outline)
  local g = { body = {}, fx = {}, W = W, H = H }
  local function put(t, x, y, col)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    if x >= 0 and y >= 0 and x < W and y < H then t[y * W + x] = hex(col) end
  end
  function g.px(x, y, col) put(g.body, x, y, col) end
  function g.fxp(x, y, col) put(g.fx, x, y, col) end
  function g.rect(x, y, w, h, col, fx)
    for yy = y, y + h - 1 do for xx = x, x + w - 1 do put(fx and g.fx or g.body, xx, yy, col) end end
  end
  function g.line(x0, y0, x1, y1, col, fx)
    local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
    for i = 0, n do put(fx and g.fx or g.body, x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, col) end
  end
  -- Cilindro verticale: luce a sinistra, ombra a destra.
  function g.cyl(x, y, w, h, col)
    for i = 0, w - 1 do
      local t = (w == 1) and 0.5 or i / (w - 1)
      local k = (t < 0.18 and 1) or (t < 0.55 and 0) or (t < 0.82 and -1) or -2
      if w > 5 and i == 1 then k = 2 end
      g.rect(x + i, y, 1, h, tone(col, k))
    end
  end
  -- Scatola: faccia superiore chiara (alta th), fronte col colore, lato destro scuro.
  function g.box(x, y, w, h, th, col)
    g.rect(x, y, w, h, col)
    g.rect(x, y, w, th, tone(col, 1))
    g.rect(x, y, w, 1, tone(col, 2))
    g.rect(x, y + th, w, 1, tone(col, -1))
    g.rect(x + w - 1, y, 1, h, tone(col, -1))
    g.rect(x, y + h - 1, w, 1, tone(col, -2))
  end
  function g.ellipse(cx, cy, rx, ry, col, fx)
    for yy = -ry, ry do for xx = -rx, rx do
      if (xx * xx) / (rx * rx + 0.3) + (yy * yy) / (ry * ry + 0.3) <= 1 then put(fx and g.fx or g.body, cx + xx, cy + yy, col) end
    end end
  end
  function g.flame(x, y)
    g.fxp(x, y - 2, FLAME[3]); g.fxp(x, y - 1, FLAME[2]); g.fxp(x, y, FLAME[2])
  end
  function g.image()
    local img = Image(W, H, ColorMode.RGB)
    local function solid(x, y)
      if x < 0 or y < 0 or x >= W or y >= H then return false end
      return g.body[y * W + x] ~= nil
    end
    for y = 0, H - 1 do for x = 0, W - 1 do
      if solid(x, y) then img:drawPixel(x, y, g.body[y * W + x])
      elseif outline and (solid(x - 1, y) or solid(x + 1, y) or solid(x, y - 1) or solid(x, y + 1)) then img:drawPixel(x, y, hex(INK)) end
    end end
    for i, c in pairs(g.fx) do img:drawPixel(i % W, i // W, c) end
    return img
  end
  return g
end

-- ─── Piastrelle 16×16 (senza contorno) ─────────────────────────────────

local TILES, TILE_IDX = {}, {}
local function addTile(name, fn)
  local g = canvas(16, 16, false)
  fn(g, #TILES)
  TILES[#TILES + 1] = g.image()
  TILE_IDX[name] = TILE_IDX[name] or {}
  table.insert(TILE_IDX[name], #TILES - 1)
end

-- Lastra: base, venature, smusso in alto a sinistra, fughe scure a destra e in basso.
local function slab(g, s, base)
  base = base or FLOOR[(s % 4) + 1]
  g.rect(0, 0, 16, 16, base)
  for i = 0, 22 do
    local x, y = math.floor(hash(s, i) * 15), math.floor(hash(i, s, 3) * 15)
    g.px(x, y, hash(x, y, s) > 0.5 and tone(base, 0.6) or tone(base, -0.6))
  end
  g.rect(0, 0, 15, 1, tone(base, 0.9))
  g.rect(0, 0, 1, 15, tone(base, 0.5))
  g.rect(0, 15, 16, 1, STONE[1])
  g.rect(15, 0, 1, 16, STONE[1])
end
local function crack(g, s, len)
  local x, y = 3 + math.floor(hash(s, 1) * 9), 2 + math.floor(hash(s, 2) * 4)
  for i = 1, len do
    g.px(x, y, "#0b1021")
    if hash(s, i, 5) > 0.6 then g.px(x + 1, y, tone(FLOOR[2], 0.7)) end
    local d = hash(s, i, 9)
    if d < 0.33 then x = x - 1 elseif d > 0.66 then x = x + 1 end
    y = y + 1
    if y > 14 then break end
  end
end

for s = 0, 3 do addTile("clean", function(g) slab(g, s) end) end
for s = 0, 2 do addTile("worn", function(g)
  slab(g, s + 10)
  local base = FLOOR[(s % 4) + 1]
  for _, c in ipairs({ { 0, 0 }, { 14, 0 }, { 0, 14 }, { 14, 14 } }) do g.px(c[1], c[2], STONE[1]) end
  local cx, cy = 4 + math.floor(hash(s, 7) * 7), 4 + math.floor(hash(s, 8) * 7)
  g.ellipse(cx, cy, 3, 2, tone(base, -0.7))
  g.px(cx - 1, cy - 1, tone(base, -1))
end) end
for s = 0, 2 do addTile("cracked", function(g)
  slab(g, s + 20)
  crack(g, s + 20, 14)
  if s == 1 then crack(g, s + 40, 8) end
  if s == 2 then g.rect(0, 7, 15, 1, "#0b1021"); g.rect(0, 8, 15, 1, tone(FLOOR[1], -0.5)) end
end) end
for s = 0, 2 do addTile("moss", function(g)
  slab(g, s + 30)
  for x = 0, 15 do
    local h = (s == 1) and 16 or (1 + math.floor(hash(x, s, 11) * (s == 0 and 4 or 2)))
    for y = 0, h - 1 do
      if hash(x, y, s + 4) > (s == 1 and 0.35 or 0.15) then g.px(x, y, (hash(y, x) > 0.6) and MOSS[2] or MOSS[1]) end
    end
  end
  if s == 2 then g.rect(0, 15, 16, 1, MOSS[2]); g.rect(15, 0, 1, 16, MOSS[1]) end
  g.px(3 + s * 3, 2, MOSS[3])
end) end
for s = 0, 1 do addTile("wet", function(g)
  slab(g, s + 50, mix(FLOOR[s + 1], WATER[1], 0.45))
  for i = 0, 4 do g.px(4 + i + s * 3, 5 + i // 2 + s * 4, mix(STONE[4], WATER[3], 0.5)) end
  g.px(10 - s * 4, 11, WATER[2])
end) end
addTile("grate", function(g)
  slab(g, 60)
  g.rect(2, 2, 12, 12, BRASS[1])
  g.rect(2, 2, 12, 1, BRASS[3]); g.rect(2, 2, 1, 12, BRASS[3])
  g.rect(13, 2, 1, 12, BRASS[2]); g.rect(2, 13, 12, 1, BRASS[2])
  for x = 4, 11, 2 do g.rect(x, 4, 1, 8, "#05070e") end
  g.px(3, 3, BRASS[4])
end)
for i, part in ipairs({ "carpet_head", "carpet", "carpet_end" }) do addTile(part, function(g)
  slab(g, 70 + i)
  local y0, y1 = (part == "carpet_head") and 3 or 0, (part == "carpet_end") and 12 or 15
  g.rect(1, y0, 14, y1 - y0 + 1, CARPET[2])
  g.rect(1, y0, 1, y1 - y0 + 1, CARPET[1]); g.rect(14, y0, 1, y1 - y0 + 1, CARPET[1])
  g.rect(2, y0, 1, y1 - y0 + 1, BRASS[3]); g.rect(13, y0, 1, y1 - y0 + 1, BRASS[2])
  for y = y0, y1, 4 do g.px(7, y, CARPET[3]); g.px(8, y + 2, CARPET[3]) end
  if part ~= "carpet" then g.rect(1, part == "carpet_head" and y0 or y1, 14, 1, BRASS[3]) end
  if i == 2 then g.px(5, 9, CARPET[1]); g.px(6, 9, CARPET[1]); g.px(5, 10, STONE[2]) end
end) end
for i, part in ipairs({ "slab_top", "slab_bottom" }) do addTile(part, function(g)
  g.rect(0, 0, 16, 16, mix(STONE[3], FLOOR[1], 0.4))
  if i == 1 then g.rect(1, 1, 14, 1, STONE[4]) end
  g.rect(1, 0, 1, 16, tone(STONE[3], 0.6))
  g.rect(14, 0, 1, 16, STONE[2])
  if i == 2 then g.rect(1, 14, 14, 1, STONE[1]) end
  -- Croce e iscrizione illeggibile.
  if i == 1 then
    g.rect(7, 3, 2, 8, STONE[2]); g.rect(4, 5, 8, 2, STONE[2])
  else
    for y = 2, 10, 3 do for x = 3, 12 do if hash(x, y, 90) > 0.35 then g.px(x, y, STONE[2]) end end end
  end
end) end
-- Cima dei muri laterali (vista dall'alto) e del parapetto in basso.
for v = 0, 1 do addTile("side", function(g)
  g.rect(0, 0, 16, 16, STONE[2])
  g.rect(0, 0, 3, 16, STONE[1])
  g.rect(3, 0, 9, 16, v == 1 and STONE[5] or STONE[4])
  g.rect(3, 0, 1, 16, tone(STONE[5], 0.6))
  g.rect(11, 0, 1, 16, STONE[3])
  g.rect(12, 0, 4, 16, STONE[2])
  g.rect(15, 0, 1, 16, STONE[1])
  g.rect(3, 15, 9, 1, STONE[3])
  if v == 1 then g.rect(3, 0, 9, 1, STONE[6]); g.rect(4, 7, 7, 1, STONE[4]) end
end) end
for v = 0, 1 do addTile("bottom", function(g)
  g.rect(0, 0, 16, 16, STONE[1])
  g.rect(0, 0, 16, 1, STONE[2])
  g.rect(0, 1, 16, 1, tone(STONE[5], 0.5))
  g.rect(0, 2, 16, 5, v == 1 and STONE[5] or STONE[4])
  g.rect(15, 2, 1, 5, STONE[3])
  g.rect(0, 7, 16, 1, STONE[2])
  for x = 2, 14, 5 do g.px(x, 4, STONE[3]) end
end) end

-- ─── Parete alta: pezzi 32×22 ───────────────────────────────────────────
-- 0..3 cornicione, 4..19 facciata a blocchi 16×8 sfalsati, 20..21 zoccolo.

local WALLS, WALL_IDX, WALL_INFO = {}, {}, {}
local function wallBase(g, s)
  g.rect(0, 0, 32, 22, STONE[3])
  for row = 0, 1 do
    local y = 4 + row * 8
    local off = row * 8
    for bx = -16 + off, 31, 16 do
      local shade = (hash(bx, row, s) > 0.6) and STONE[4] or STONE[3]
      g.rect(bx, y, 16, 8, shade)
      g.rect(bx, y, 15, 1, tone(shade, 0.8))
      g.rect(bx, y + 7, 16, 1, STONE[2])
      g.rect(bx + 15, y, 1, 8, STONE[2])
    end
  end
  g.rect(0, 0, 32, 1, STONE[7])
  g.rect(0, 1, 32, 2, STONE[6])
  g.rect(0, 3, 32, 1, STONE[2])
  for x = 6, 31, 16 do g.rect(x, 3, 3, 2, STONE[5]); g.px(x + 2, 4, STONE[2]) end
  g.rect(0, 20, 32, 1, STONE[2])
  g.rect(0, 21, 32, 1, STONE[1])
end
local function addWall(name, fn, info)
  local g = canvas(32, 22, false)
  wallBase(g, #WALLS)
  fn(g)
  WALLS[#WALLS + 1] = g.image()
  WALL_IDX[name] = WALL_IDX[name] or {}
  table.insert(WALL_IDX[name], #WALLS - 1)
  WALL_INFO[#WALLS] = info or {}
end
for s = 0, 2 do addWall("plain", function(g)
  if s == 1 then crack(g, 99, 9) end
  if s == 2 then for y = 5, 19 do if hash(y, 3) > 0.3 then g.px(20 + math.floor(hash(y, 4) * 2), y, MOSS[1]) end end end
end) end
for c = 1, 4 do addWall("window", function(g)
  local col = GLASS[c]
  g.rect(12, 5, 8, 15, STONE[1])
  g.rect(14, 4, 4, 1, STONE[2])
  g.rect(13, 6, 6, 13, tone(col, -1.2))
  for y = 6, 18 do for x = 13, 18 do
    if (x + y) % 3 == 0 then g.px(x, y, tone(col, 0)) elseif (x * y) % 5 == 1 then g.px(x, y, tone(col, 1.2)) end
  end end
  g.rect(15, 6, 1, 13, STONE[2]); g.rect(13, 12, 6, 1, STONE[2])
  g.rect(12, 19, 8, 1, STONE[5])
end, { glass = GLASS[c], wx = 16 }) end
addWall("niche", function(g)
  g.rect(11, 6, 10, 14, STONE[1])
  g.rect(12, 5, 8, 1, STONE[1]); g.rect(13, 4, 6, 1, STONE[2])
  g.rect(11, 19, 10, 1, STONE[5])
  -- Cero nella nicchia.
  g.rect(15, 14, 2, 5, CLOTH[2]); g.px(16, 14, CLOTH[1])
  g.flame(15, 12); g.fxp(16, 11, FLAME[2])
end, { candle = 16 })
addWall("niche_statue", function(g)
  g.rect(10, 5, 12, 15, STONE[1])
  g.rect(12, 4, 8, 1, STONE[2])
  g.rect(14, 7, 4, 4, STONE[5]); g.px(14, 7, STONE[6])
  g.rect(13, 11, 6, 8, STONE[4]); g.rect(13, 11, 1, 8, STONE[5]); g.rect(18, 11, 1, 8, STONE[3])
  g.px(15, 13, STONE[6]); g.px(16, 13, STONE[6])
  g.rect(10, 19, 12, 1, STONE[5])
end)
addWall("pipes", function(g)
  for i, h in ipairs({ 10, 14, 12, 15, 11 }) do
    local x = 6 + i * 4
    g.rect(x, 19 - h, 3, h, BRASS[3]); g.rect(x, 19 - h, 1, h, BRASS[4]); g.rect(x + 2, 19 - h, 1, h, BRASS[2])
    g.rect(x, 19 - h + math.floor(h * 0.6), 3, 1, BRASS[1])
  end
  g.px(15, 18, WATER[3]); g.px(23, 17, WATER[4])
end)
addWall("drip", function(g)
  for x = 9, 22 do
    local h = 3 + math.floor(hash(x, 77) * 12)
    for y = 4, 4 + h do if hash(x, y, 7) > 0.25 then g.px(x, y, (y > 4 + h - 2) and MOSS[3] or MOSS[2]) end end
  end
  g.rect(14, 4, 1, 16, WATER[2]); g.px(14, 19, WATER[4])
end)

-- ─── Oggetti di scena (con contorno) ───────────────────────────────────
-- Ogni oggetto ha un'ancora (ax, ay): il centro della sua base, che va sul centro del cerchio di collisione.

local PROPS = {}
local function addProp(name, W, H, ax, ay, fn)
  local g = canvas(W, H, true)
  fn(g)
  PROPS[#PROPS + 1] = { name = name, img = g.image(), W = W, H = H, ax = ax, ay = ay }
end

-- Colonna: plinto, fusto, capitello. kind: full, broken, moss.
local function column(g, W, H, kind)
  local fw = W - 8
  local fx0 = math.floor((W - fw) / 2)
  g.box(1, H - 8, W - 2, 7, 3, STONE[4])
  local top = (kind == "broken") and (H - 8 - math.floor((H - 16) * 0.45)) or 6
  g.cyl(fx0, top, fw, H - 8 - top, STONE[4])
  for y = top + 4, H - 10, 6 do g.rect(fx0, y, fw, 1, tone(STONE[4], -1.3)) end
  if kind == "broken" then
    for x = fx0, fx0 + fw - 1 do
      local d = math.floor(hash(x, 5) * 4)
      for y = top, top + d do g.body[y * W + x] = nil end
      g.px(x, top + d + 1, STONE[6])
    end
    -- Rocchio caduto accanto.
    g.box(W - 7, H - 5, 6, 4, 2, STONE[4])
  else
    g.box(fx0 - 3, 1, fw + 6, 5, 2, STONE[5])
    g.rect(fx0 - 1, 6, fw + 2, 1, STONE[3])
  end
  if kind == "moss" then
    for x = fx0, fx0 + fw - 1 do
      local h = 4 + math.floor(hash(x, 31) * (H - 18))
      for y = top + 1, top + h do if hash(x, y, 2) > 0.3 then g.px(x, y, (y > top + h - 2) and MOSS[3] or MOSS[2]) end end
    end
    g.px(fx0 + 1, H - 9, WATER[3])
  end
end
for _, kind in ipairs({ "full", "broken", "moss" }) do
  addProp("column_s_" .. kind, 18, 36, 9, 32, function(g) column(g, 18, 36, kind) end)
  addProp("column_m_" .. kind, 24, 46, 12, 41, function(g) column(g, 24, 46, kind) end)
end

addProp("statue", 22, 46, 11, 41, function(g)
  g.box(1, 34, 20, 11, 3, STONE[4])
  g.rect(4, 39, 14, 1, STONE[3])
  -- Veste a campana.
  for y = 0, 21 do
    local half = 3 + math.floor(y * 0.28)
    for x = -half, half - 1 do
      local t = (x + half) / (2 * half)
      local k = (t < 0.25 and 1) or (t < 0.6 and 0) or -1
      g.px(11 + x, 13 + y, tone(STONE[5], k))
    end
  end
  for y = 18, 33, 4 do g.px(9, y, STONE[4]); g.px(13, y + 1, STONE[4]) end
  -- Testa, mani giunte, aureola.
  g.ellipse(11, 9, 3, 3, STONE[6])
  g.px(10, 8, STONE[7]); g.px(12, 10, STONE[4])
  g.rect(10, 17, 3, 3, STONE[6]); g.px(11, 16, STONE[7])
  for a = 0, 15 do
    local ang = a / 16 * math.pi * 2
    g.fxp(11 + math.cos(ang) * 5.5, 8 + math.sin(ang) * 2, BRASS[4])
  end
  g.px(15, 27, MOSS[2]); g.px(16, 28, MOSS[1]); g.px(7, 31, MOSS[2])
end)

addProp("candelabrum", 24, 40, 12, 36, function(g)
  g.line(12, 30, 5, 37, BRASS[3]); g.line(12, 30, 19, 37, BRASS[2]); g.rect(11, 30, 2, 8, BRASS[3])
  g.cyl(11, 12, 3, 19, BRASS[3])
  g.ellipse(12, 30, 3, 1, BRASS[4])
  for i = -3, 3 do
    local x = 12 + i * 3
    local y = 8 + math.abs(i)
    g.line(12, 18 - math.abs(i), x, y + 2, BRASS[3])
    g.rect(x - 1, y + 1, 3, 1, BRASS[4])
    g.rect(x, y - 3, 1, 4, CLOTH[2])
    g.flame(x, y - 4)
  end
end)

addProp("pipes", 32, 48, 16, 42, function(g)
  g.box(2, 38, 28, 8, 3, WOOD[2])
  local hs = { 26, 34, 40, 30, 22 }
  for i, h in ipairs(hs) do
    local x = 3 + (i - 1) * 5
    g.cyl(x, 39 - h, 5, h, BRASS[3])
    g.rect(x + 1, 39 - h + math.floor(h * 0.58), 3, 2, BRASS[1])
    g.rect(x, 39 - h, 5, 1, BRASS[4])
    if i == 2 or i == 4 then g.px(x + 2, 39 - h + math.floor(h * 0.58) + 2, WATER[3]); g.fxp(x + 2, 41, WATER[4]) end
  end
  g.line(0, 44, 12, 40, BRASS[2]); g.line(0, 45, 12, 41, BRASS[3])
  g.px(4, 32, MOSS[2]); g.px(19, 20, MOSS[2]); g.px(20, 21, MOSS[1])
end)

addProp("font", 24, 30, 12, 25, function(g)
  g.box(5, 22, 14, 7, 2, STONE[4])
  g.cyl(9, 12, 6, 11, STONE[4])
  for y = 0, 7 do
    local half = 10 - math.floor(y * 0.6)
    for x = -half, half - 1 do
      local t = (x + half) / (2 * half)
      g.px(12 + x, 5 + y, tone(STONE[5], (t < 0.25 and 1) or (t < 0.65 and 0) or -1))
    end
  end
  g.ellipse(12, 5, 9, 2, STONE[6])
  g.ellipse(12, 5, 7, 1, WATER[2])
  g.px(9, 5, WATER[4]); g.px(10, 5, WATER[3]); g.px(15, 4, WATER[3])
  g.px(5, 9, MOSS[2]); g.px(17, 11, WATER[3])
end)

addProp("altar", 44, 40, 22, 33, function(g)
  g.box(2, 30, 40, 9, 3, STONE[4])
  g.box(5, 12, 34, 19, 5, STONE[5])
  g.rect(5, 12, 34, 6, CLOTH[2]); g.rect(5, 12, 34, 1, "#f4f0ff")
  g.rect(8, 18, 3, 8, CLOTH[1]); g.rect(33, 18, 3, 8, CLOTH[1])
  g.rect(5, 18, 34, 1, BRASS[4])
  g.rect(18, 20, 8, 8, BRASS[3]); g.rect(21, 21, 2, 6, BRASS[4]); g.rect(19, 23, 6, 2, BRASS[4])
  g.rect(17, 9, 10, 4, CLOTH[2]); g.rect(22, 9, 1, 4, CLOTH[1]); g.rect(18, 10, 3, 1, STONE[3]); g.rect(23, 10, 3, 1, STONE[3])
  for _, x in ipairs({ 8, 12, 32, 36 }) do g.rect(x, 5, 2, 8, CLOTH[2]); g.flame(x, 4) end
  g.px(6, 36, MOSS[2]); g.px(38, 35, WATER[3])
end)

-- Panca: schienale in alto (lato lontano), seduta, fronte scura, gambe. Base 10 px di spessore.
local function pew(g, W, variant)
  g.rect(1, 2, W - 2, 6, WOOD[2])
  g.rect(1, 2, W - 2, 1, WOOD[4]); g.rect(1, 3, W - 2, 1, WOOD[3])
  for x = 6, W - 6, 9 do g.rect(x, 4, 1, 4, WOOD[1]) end
  g.rect(0, 1, 3, 16, WOOD[2]); g.rect(0, 1, 3, 1, WOOD[4])
  g.rect(W - 3, 1, 3, 16, WOOD[1]); g.rect(W - 3, 1, 3, 1, WOOD[3])
  g.rect(3, 8, W - 6, 6, WOOD[3])
  g.rect(3, 8, W - 6, 1, WOOD[4])
  for y = 10, 12, 2 do for x = 3, W - 4 do if hash(x, y, W) > 0.8 then g.px(x, y, WOOD[2]) end end end
  g.rect(3, 14, W - 6, 3, WOOD[1])
  g.rect(3, 14, W - 6, 1, WOOD[2])
  for _, x in ipairs({ 1, math.floor(W / 2) - 1, W - 3 }) do g.rect(x, 17, 2, 3, WOOD[1]) end
  if variant == 1 then
    -- Rotta: una tavola della seduta manca, schegge.
    local mx = math.floor(W * 0.6)
    for y = 8, 13 do for x = mx, mx + 5 do g.px(x, y, (y == 8) and WOOD[1] or "#140c08") end end
    g.px(mx - 1, 9, WOOD[4]); g.px(mx + 6, 12, WOOD[4]); g.px(mx + 2, 18, WOOD[3]); g.px(mx + 3, 19, WOOD[2])
    for x = mx + 1, mx + 4 do g.body[2 * W + x] = nil; g.px(x, 3, WOOD[1]) end
  elseif variant == 2 then
    -- Con alghe e acqua sulla seduta.
    for x = 3, W - 4 do
      if hash(x, 61) > 0.55 then g.px(x, 8, MOSS[2]); if hash(x, 62) > 0.5 then g.px(x, 9, MOSS[1]) end end
      if hash(x, 63) > 0.7 then g.px(x, 15, MOSS[2]); g.px(x, 16, MOSS[1]) end
    end
    g.rect(math.floor(W / 3), 11, 5, 1, WATER[2]); g.px(math.floor(W / 3) + 1, 11, WATER[4])
    g.px(4, 4, MOSS[2]); g.px(5, 5, MOSS[1])
  end
end
for _, L in ipairs({ 40, 48 }) do
  for v = 0, 2 do addProp("pew" .. L .. "_" .. v, L, 22, L // 2, 14, function(g) pew(g, L, v) end) end
end

addProp("tomb", 36, 26, 18, 18, function(g)
  g.box(1, 4, 34, 21, 12, STONE[4])
  g.rect(2, 5, 32, 10, STONE[5]); g.rect(2, 5, 32, 1, STONE[6])
  g.rect(6, 8, 24, 4, STONE[4])
  g.ellipse(9, 10, 2, 2, STONE[6]); g.px(8, 9, STONE[7])
  g.rect(12, 9, 16, 3, STONE[6]); g.rect(12, 9, 16, 1, STONE[7])
  g.rect(18, 9, 1, 3, STONE[4])
  g.rect(1, 17, 34, 1, STONE[3])
  for x = 4, 31, 6 do g.rect(x, 19, 3, 4, STONE[3]) end
  g.px(3, 22, MOSS[2]); g.px(4, 23, MOSS[1]); g.px(30, 6, MOSS[2])
end)

-- Porta: arco di pietra 32×24 con chiave di volta; grata 20×21 (si alza da codice).
addProp("door_frame", 32, 24, 16, 23, function(g)
  g.rect(0, 2, 6, 22, STONE[5]); g.rect(26, 2, 6, 22, STONE[4])
  g.rect(0, 2, 1, 22, STONE[6]); g.rect(31, 2, 1, 22, STONE[3])
  for y = 6, 22, 5 do g.rect(0, y, 6, 1, STONE[3]); g.rect(26, y, 6, 1, STONE[2]) end
  g.rect(0, 0, 32, 3, STONE[6]); g.rect(0, 0, 32, 1, STONE[7])
  g.rect(13, 0, 6, 5, STONE[6]); g.rect(13, 0, 6, 1, STONE[7]); g.rect(18, 1, 1, 4, STONE[4])
  g.px(6, 3, STONE[5]); g.px(25, 3, STONE[4])
end)
addProp("door_grate", 20, 21, 10, 20, function(g)
  for x = 1, 19, 4 do
    g.rect(x, 0, 2, 21, BRASS[3]); g.rect(x, 0, 1, 21, BRASS[4])
    g.px(x, 20, BRASS[4]); g.px(x + 1, 20, BRASS[2])
  end
  for _, y in ipairs({ 4, 13 }) do g.rect(0, y, 20, 2, BRASS[2]); g.rect(0, y, 20, 1, BRASS[3]) end
end)

-- ─── Uscita ─────────────────────────────────────────────────────────────

local function strip(imgs, w, h)
  local img = Image(w * #imgs, h, ColorMode.RGB)
  for i, im in ipairs(imgs) do img:drawImage(im, Point((i - 1) * w, 0)) end
  return img
end
strip(TILES, 16, 16):saveAs(OUT .. "navata_tiles.png")
strip(WALLS, 32, 22):saveAs(OUT .. "navata_walls.png")

-- Impacchettamento a scaffali, 256 px di larghezza.
local SW, x, y, rowH = 256, 0, 0, 0
local rects = {}
for _, p in ipairs(PROPS) do
  if x + p.W > SW then x, y, rowH = 0, y + rowH + 1, 0 end
  rects[#rects + 1] = { p = p, x = x, y = y }
  x = x + p.W + 1
  rowH = math.max(rowH, p.H)
end
local atlas = Image(SW, y + rowH, ColorMode.RGB)
local js = {}
for _, r in ipairs(rects) do
  atlas:drawImage(r.p.img, Point(r.x, r.y))
  js[#js + 1] = string.format('"%s":[%d,%d,%d,%d,%d,%d]', r.p.name, r.x, r.y, r.p.W, r.p.H, r.p.ax, r.p.ay)
end
atlas:saveAs(OUT .. "navata_props.png")

local function idx(t)
  local o = {}
  for k, v in pairs(t) do
    local n = {}
    for _, i in ipairs(v) do n[#n + 1] = tostring(i) end
    o[#o + 1] = string.format('"%s":[%s]', k, table.concat(n, ","))
  end
  table.sort(o)
  return "{" .. table.concat(o, ",") .. "}"
end
local winfo = {}
for i = 1, #WALLS do
  local inf = WALL_INFO[i]
  if inf.glass then winfo[#winfo + 1] = string.format('"%d":{"glass":"%s","x":%d}', i - 1, inf.glass, inf.wx)
  elseif inf.candle then winfo[#winfo + 1] = string.format('"%d":{"candle":%d}', i - 1, inf.candle) end
end
local f = io.open(OUT .. "navata_env.json", "w")
f:write(string.format('{"tiles":%s,"walls":%s,"wallInfo":{%s},"props":{%s}}\n', idx(TILE_IDX), idx(WALL_IDX), table.concat(winfo, ","), table.concat(js, ",")))
f:close()
return string.format("%d piastrelle, %d pezzi di parete, %d oggetti (atlante %dx%d)", #TILES, #WALLS, #PROPS, SW, y + rowH)
