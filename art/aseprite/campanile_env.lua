-- Ambiente del Campanile Rovesciato (docs/plan/campanile-art.md), con il kit «lume»:
--   aseprite -b --script art/aseprite/campanile_env.lua     (oppure dofile da aseprite-live → run_lua)
-- Il pavimento è la volta della torre: intonaco e nervature. Sotto c'è il cielo, grigio prima dell'alba. Rosa e azzurro mai.
-- Esce in godot/assets/env/:
--   campanile_tiles.png, _walls.png, _props.png, _env.json   (view/room_env.gd e view/campanile_env.gd)
--   tolls_bell.png pose della campana 56×60, tolls_pit.png bordi delle buche 64×64 (raggio 16–24), tolls_sky.png il cielo
--   che scorre (view/tolls.gd: valgono in tutti i livelli)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local OUT = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, PI = K.hash, math.pi
local floor, abs, sqrt = math.floor, math.abs, math.sqrt

local PLA = K.ramp { "#0e1113", "#14171a", "#1b2023", "#23292c", "#2d3437", "#3a4346" }
local BRK = K.ramp { "#120e10", "#1c1617", "#2a2220", "#3a2f2b", "#4c3e37", "#64544a" }
local STO = K.ramp { "#101318", "#1c2026", "#2c3239", "#414950", "#5c666c", "#7f8a8e", "#a9b8bc" }
local BEAM = K.ramp { "#100c10", "#201a1c", "#362a28", "#543f34", "#785a44", "#a07c58", "#cda878" }
local BRONZE = K.ramp { "#120c0c", "#2a1c18", "#58432c", "#9a6a48", "#dba070", "#f8e0b8" }
local SKY = K.ramp { "#17232e", "#1c2a36", "#2b3c49", "#3a4e5c", "#4a5e6a" }
local FRB = K.ramp { "#161b24", "#1e2632", "#2a3442", "#3a4552", "#5a6060" }
local FRO = K.ramp { "#1a1a1a", "#262320", "#3a342a", "#544a36", "#786848" }
local IRON, ROPE, VERD, FIRE = K.BLACK, K.HABIT, K.VERD, K.FIRE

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

-- Rumore morbido che si ripete ogni `per` celle in x.
local function noise(x, y, per, s)
  local x0, y0 = floor(x), floor(y)
  local fx, fy = x - x0, y - y0
  fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
  local function h(i, j) return hash(i % per, j, s) end
  local a = h(x0, y0) + (h(x0 + 1, y0) - h(x0, y0)) * fx
  local b = h(x0, y0 + 1) + (h(x0 + 1, y0 + 1) - h(x0, y0 + 1)) * fx
  return a + (b - a) * fy
end
local function cloud(x, y)
  return 0.18 + 0.62 * (noise(x / 16, y / 7, 8, 3) * 0.62 + noise(x / 8, y / 4, 16, 5) * 0.28 + noise(x / 4, y / 2, 32, 7) * 0.1)
end

-- ─── Pavimento: l'intonaco della volta ───────────────────────────────────────────────────────────────────────────

local TILES, TIDX = {}, {}
local function tile(name, fn)
  local g = flat(16, 16)
  fn(g, #TILES)
  TILES[#TILES + 1] = g.image()
  TIDX[name] = TIDX[name] or {}
  table.insert(TIDX[name], #TILES - 1)
end
-- Le macchie si spengono verso i bordi: i pezzi combaciano sempre, in qualunque ordine.
local function plaster(g, s)
  for y = 0, 15 do for x = 0, 15 do
    local e = math.min(x, y, 15 - x, 15 - y) / 4
    local n = noise(x / 4, y / 4, 4, 11 + s) - 0.5
    local v = 0.46 + n * 0.16 * math.min(1, e)
    if hash(x, y, s + 20) > 0.985 then v = v - 0.14 end
    -- Colpi di cazzuola.
    if (x + y * 3 + s * 5) % 23 == 0 and hash(x // 4, y, s) > 0.5 then v = v + 0.07 end
    g.s(x, y, PLA, v, 0.3)
  end end
end
local function bricks(g, x, y, s, k)
  local row = floor(y / 4)
  local u = x + (row % 2) * 4
  if y % 4 == 3 or u % 8 == 7 then g.s(x, y, BRK, 0.04, 0)
  else g.s(x, y, BRK, 0.34 + (hash(u // 8, row, s) - 0.5) * 0.24 + (y % 4 == 0 and 0.12 or 0) + (k or 0), 0.2) end
end
for s = 0, 3 do tile("clean", function(g) plaster(g, s) end) end
for s = 0, 1 do tile("brick", function(g) for y = 0, 15 do for x = 0, 15 do bricks(g, x, y, s) end end end) end
for s = 0, 5 do tile("peeled", function(g)
  plaster(g, s % 4)
  local cx, cy = 5 + hash(s, 2) * 6, 5 + hash(s, 3) * 6
  for y = 0, 15 do for x = 0, 15 do
    local a = math.atan(y - cy, x - cx)
    local r = 2.6 + s % 3 * 1.1 + 1.8 * math.sin(a * (2 + s % 2) + s * 1.7) + 1.2 * hash(floor(a * 3), s)
    local d = sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
    if d < r then bricks(g, x, y, s) if d > r - 1.2 and y < cy then g.s(x, y, BRK, 0, 0) end
    elseif d < r + 1 and y >= cy then g.s(x, y, PLA, 0.82, 0) end
  end end
end) end
-- Resti di affresco: stelle spente, un piede, un'ala. Sono capovolti: chi li dipinse li guardava dal basso.
-- Il colore resta a isole: verso i bordi del pezzo si perde.
local function rag(x, y) return math.max(0, 3.5 - math.min(x, y, 15 - x, 15 - y)) * 0.16 * (0.4 + hash(x // 2, y // 2, 9)) end
for s, st in ipairs({ { { 4, 4, 2 }, { 11, 9, 2 } }, { { 9, 5, 1 } }, { { 11, 3, 1 }, { 5, 11, 2 } }, { { 7, 8, 2 } }, {} }) do tile("stars", function(g)
  plaster(g, s % 4)
  for y = 0, 15 do for x = 0, 15 do if noise(x / 4, y / 4, 4, 29 + s * 3) > 0.34 + rag(x, y) then g.s(x, y, FRB, 0.42 + (hash(x, y) - 0.5) * 0.1, 0.3) end end end
  for _, p in ipairs(st) do for q = -p[3], p[3] do g.s(p[1] + q, p[2], FRO, q == 0 and 0.95 or 0.66, 0) g.s(p[1], p[2] + q, FRO, q == 0 and 0.95 or 0.66, 0) end end
end) end
tile("foot", function(g)
  plaster(g, 0)
  for y = 1, 12 do for x = 0, 15 do
    local toe = y < 5 and x > 2 and x < 13 and (y > 1 or x % 3 ~= 0)
    local leg = y >= 5 and x > 7 - (y > 8 and 0 or 1) and x < 13
    if (toe or leg) and hash(x, y, 4) > 0.16 then g.s(x, y, FRO, 0.62 + (x < 6 and 0.14 or 0) - (x > 10 and 0.2 or 0), 0.3) end
  end end
  for x = 6, 13 do g.s(x, 12 + x % 2, FRB, 0.7, 0) end
end)
tile("wing", function(g)
  plaster(g, 3)
  for i = 0, 4 do for q = 0, 9 - i do local x, y = 2 + q + i, 13 - i * 2 - q // 3 if hash(q, i, 6) > 0.14 then g.s(x, y, FRO, 0.86 - q * 0.05, 0) g.s(x, y + 1, FRO, 0.4, 0) end end end
end)
for s = 0, 1 do tile("crack", function(g)
  plaster(g, s + 1)
  local x = s == 0 and 2 or 13
  for y = 0, 15 do
    g.s(x, y, PLA, 0, 0) g.s(x + 1, y, PLA, 0.76, 0)
    if hash(y, s, 8) > 0.55 then x = x + (s == 0 and 1 or -1) g.s(x, y, PLA, 0, 0) end
  end
  for q = 1, 5 do g.s((s == 0 and 6 or 9) + q * (s == 0 and 1 or -1), 8 - q // 2, PLA, 0.06, 0) end
end) end
tile("bolt", function(g)
  plaster(g, 2)
  g.rect(4, 4, 8, 8, STO, 0.26, 0) g.rect(4, 4, 8, 1, STO, 0.46, 0) g.rect(4, 11, 8, 1, STO, 0.02, 0) g.rect(4, 4, 1, 8, STO, 0.4, 0)
  g.rect(7, 7, 2, 2, STO, 0.62, 0) g.s(8, 8, STO, 0.2, 0)
  for y = 0, 3 do g.s(8, y, VERD, 0.34 - (3 - y) * 0.06, 0) end
end)
-- Muri veri, visti di taglio: pietra; la destra la specchia il gioco.
for v = 0, 1 do tile("side", function(g)
  for y = 0, 15 do for x = 0, 11 do bricks(g, x, y, 5, -0.14) end end
  g.rect(9, 0, 4, 16, STO, 0.36) g.rect(9, 0, 1, 16, STO, 0.56, 0) g.rect(13, 0, 3, 16, STO, 0.1, 0) g.rect(9, 15, 4, 1, STO, 0.14, 0)
  if v == 1 then g.rect(7, 3, 7, 9, STO, 0.48) g.rect(7, 3, 7, 1, STO, 0.74, 0) g.rect(7, 11, 7, 1, STO, 0.12, 0) end
end) end
for v = 0, 1 do tile("bottom", function(g)
  for y = 5, 15 do for x = 0, 15 do bricks(g, x, y, 6, -0.14) end end
  g.rect(0, 0, 16, 1, STO, 0, 0) g.rect(0, 1, 16, 4, STO, 0.4) g.rect(0, 1, 16, 1, STO, 0.7, 0) g.rect(0, 5, 16, 1, STO, 0.06, 0) g.rect(15, 2, 1, 3, STO, 0.16, 0)
  if v == 1 then g.rect(4, 1, 8, 8, STO, 0.48) g.rect(4, 1, 8, 1, STO, 0.78, 0) g.rect(4, 8, 8, 1, STO, 0.12, 0) end
end) end
-- Balaustra sul vuoto: fra le colonnine resta trasparente, dietro il gioco mette il cielo.
for v = 0, 1 do tile("side_rail", function(g)
  g.rect(10, 0, 5, 16, STO, 0.52) g.rect(10, 0, 1, 16, STO, 0.84, 0) g.rect(14, 0, 1, 16, STO, 0.24, 0) g.rect(15, 0, 1, 16, STO, 0, 0)
  for _, y in ipairs({ 1, 9 }) do g.rect(4, y, 6, 3, STO, 0.4) g.rect(4, y, 6, 1, STO, 0.66, 0) g.rect(5, y + 3, 5, 1, STO, 0.04, 0) g.rect(6, y - 1, 2, 5, STO, 0.46, 0) end
  g.rect(2, 0, 2, 16, STO, 0.3) g.rect(2, 0, 1, 16, STO, 0.5, 0)
  if v == 1 then g.rect(1, 3, 14, 10, STO, 0.56) g.rect(1, 3, 14, 1, STO, 0.94, 0) g.rect(1, 12, 14, 1, STO, 0.14, 0) g.rect(1, 3, 1, 10, STO, 0.8, 0) g.rect(5, 5, 6, 6, STO, 0.42) g.rect(5, 5, 6, 1, STO, 0.2, 0) g.rect(5, 10, 6, 1, STO, 0.74, 0) end
end) end
for v = 0, 1 do tile("bottom_rail", function(g)
  g.rect(0, 0, 16, 1, STO, 0, 0) g.rect(0, 1, 16, 5, STO, 0.52) g.rect(0, 1, 16, 1, STO, 0.92, 0) g.rect(0, 5, 16, 1, STO, 0.2, 0)
  for _, x in ipairs({ 1, 9 }) do g.rect(x, 6, 4, 7, STO, 0.42) g.rect(x, 6, 1, 7, STO, 0.66, 0) g.rect(x + 3, 6, 1, 7, STO, 0.14, 0) g.rect(x - 1, 8, 6, 3, STO, 0.46, 0) g.s(x - 1, 8, STO, 0.7, 0) g.rect(x, 6, 4, 1, STO, 0.04, 0) end
  g.rect(0, 13, 16, 2, STO, 0.34) g.rect(0, 13, 16, 1, STO, 0.6, 0)
  if v == 1 then g.rect(3, 1, 10, 14, STO, 0.56) g.rect(3, 1, 10, 1, STO, 0.98, 0) g.rect(3, 1, 1, 14, STO, 0.8, 0) g.rect(12, 1, 1, 14, STO, 0.2, 0) g.rect(3, 14, 10, 1, STO, 0.14, 0) g.rect(5, 4, 6, 7, STO, 0.42) g.rect(5, 4, 6, 1, STO, 0.2, 0) g.rect(5, 10, 6, 1, STO, 0.74, 0) end
end) end
-- Finestre nei muri laterali (cella) e gradini della chiocciola (scala).
tile("side_win", function(g)
  for y = 0, 15 do for x = 0, 11 do bricks(g, x, y, 5, -0.14) end end
  g.rect(9, 0, 4, 16, STO, 0.36) g.rect(9, 0, 1, 16, STO, 0.56, 0) g.rect(13, 0, 3, 16, STO, 0.1, 0)
end)
tile("side_win", function(g)
  g.rect(0, 0, 9, 1, STO, 0.7, 0) g.rect(0, 1, 9, 1, STO, 0.3, 0) g.rect(0, 14, 9, 1, STO, 0.8, 0) g.rect(0, 15, 9, 1, STO, 0.2, 0)
  g.rect(3, 2, 2, 12, STO, 0.5, 0) g.rect(3, 2, 1, 12, STO, 0.8, 0)
  g.rect(9, 0, 4, 16, STO, 0.36) g.rect(9, 0, 1, 16, STO, 0.56, 0) g.rect(13, 0, 3, 16, STO, 0.1, 0)
end)
for v = 0, 1 do tile("side_stair", function(g)
  for i = 0, 1 do local y = i * 8
    g.rect(0, y, 13, 8, STO, 0.34 + ((i + v) % 2) * 0.05) g.rect(0, y, 13, 1, STO, 0.66, 0) g.rect(0, y + 7, 13, 1, STO, 0.02, 0) g.rect(12, y, 1, 7, STO, 0.52, 0)
    g.rect(3 + i * 2, y + 1, 4, 1, STO, 0.24, 0)
  end
  g.rect(13, 0, 3, 16, STO, 0.04, 0)
end) end
-- Travi di piatto (castello): dritta, in piedi, incastro, capo. Trasparenti attorno.
tile("beam_h", function(g) for y = 2, 12 do for x = 0, 15 do local n = hash(x // 5, y, 3) g.s(x, y, BEAM, y == 2 and 0.5 or y == 12 and 0.02 or 0.27 + (n > 0.7 and -0.09 or 0), 0.2) end end g.rect(0, 13, 16, 1, PLA, 0, 0) end)
tile("beam_v", function(g) for y = 0, 15 do for x = 2, 12 do local n = hash(x, y // 5, 3) g.s(x, y, BEAM, x == 2 and 0.5 or x == 12 and 0.02 or 0.24 + (n > 0.7 and -0.09 or 0), 0.2) end g.s(13, y, PLA, 0, 0) end end)
tile("beam_joint", function(g)
  g.rect(1, 1, 13, 13, BEAM, 0.32, 0.2) g.rect(1, 1, 13, 1, BEAM, 0.56, 0) g.rect(1, 1, 1, 13, BEAM, 0.5, 0) g.rect(1, 13, 13, 1, BEAM, 0, 0) g.rect(13, 1, 1, 13, BEAM, 0, 0)
  for i = 3, 11 do g.s(i, i, IRON, 0.5, 0) g.s(14 - i, i, IRON, 0.4, 0) end
  for _, p in ipairs({ { 3, 3 }, { 11, 3 }, { 3, 11 }, { 11, 11 } }) do g.s(p[1], p[2], IRON, 0.95, 0) g.s(p[1], p[2] + 1, IRON, 0.1, 0) end
end)
-- Cose a terra: monconi di corda, attrezzi, gocce.
for s = 0, 2 do tile("rope", function(g)
  for a = 0, 30 do local t = a / 30 * PI * (1.2 + s * 0.5) local x, y = 8 + math.cos(t + s) * (6 - a * 0.08), 8 + math.sin(t + s) * (3.4 - a * 0.05) g.s(x, y + 1, PLA, 0, 0) g.s(x, y, ROPE, a % 3 == 0 and 0.62 or 0.44, 0) end
  local x, y = 8 + math.cos(s) * 6, 8 + math.sin(s) * 3.4 for q = -1, 1 do g.s(x + 1, y + q, ROPE, 0.8, 0) end
end) end
for s = 0, 1 do tile("tool", function(g)
  if s == 0 then for i = 0, 9 do g.s(3 + i, 11 - i * 0.6, BEAM, 0.6, 0) end g.rect(10, 3, 4, 4, IRON, 0.5, 0) g.rect(10, 3, 4, 1, IRON, 0.85, 0)
  else for i = 0, 8 do g.s(4 + i, 5 + i * 0.5, IRON, 0.6, 0) end g.rect(2, 4, 3, 2, IRON, 0.8, 0) end
end) end

-- ─── Parete alta 32×22 ───────────────────────────────────────────────────────────────────────────────────────────

local WALLS, WIDX, WINFO = {}, {}, {}
local function wall(name, fn, info)
  local g = flat(32, 22)
  for y = 4, 19 do for x = 0, 31 do bricks(g, x, y, 9 + #WALLS % 3, -0.06) end end
  g.rect(0, 0, 32, 4, STO, 0.4) g.rect(0, 0, 32, 1, STO, 0.72, 0) g.rect(0, 3, 32, 1, STO, 0.06, 0)
  g.rect(0, 19, 32, 2, STO, 0.42) g.rect(0, 19, 32, 1, STO, 0.7, 0) g.rect(0, 21, 32, 1, PLA, 0, 0)
  for x = 7, 31, 12 do g.s(x, 1, STO, 0.14, 0) g.s(x, 2, STO, 0.14, 0) end
  fn(g)
  WALLS[#WALLS + 1] = g.image()
  WIDX[name] = WIDX[name] or {}
  table.insert(WIDX[name], #WALLS - 1)
  WINFO[#WALLS] = info
end
-- Un arco rovesciato aperto sul cielo: la curva sta in basso. `v` cambia le nuvole.
local function opening(g, x0, w, v)
  for y = 4, 17 do for q = 0, w - 1 do
    local d = (q + 0.5 - w / 2) / (w / 2)
    local bot = 11 + 6 * sqrt(math.max(0, 1 - d * d))
    local x = x0 + q
    if y <= bot then
      if q == 0 or q == w - 1 or y > bot - 1 then g.s(x, y, STO, q == 0 and 0.3 or 0.86, 0)
      else g.s(x, y, SKY, cloud(x * 1.4 + v * 37, y * 1.4 + 9) - (17 - y) * 0.012 + 0.1, 0.4) end
      if y == 4 then g.s(x, y, STO, 0.02, 0) end
    elseif y <= bot + 2 then g.s(x, y, STO, 0.5, 0.2) end
  end end
end
-- Colonnina capovolta: base in alto, capitello in basso.
local function colonnette(g, x)
  g.rect(x, 4, 3, 14, STO, 0.56, 0) g.rect(x, 4, 1, 14, STO, 0.86, 0) g.rect(x + 2, 4, 1, 14, STO, 0.22, 0)
  g.rect(x - 1, 14, 5, 2, STO, 0.72, 0) g.rect(x - 2, 16, 7, 2, STO, 0.6, 0) g.rect(x - 2, 16, 7, 1, STO, 0.94, 0) g.rect(x - 1, 4, 5, 1, STO, 0.4, 0)
end
for v = 0, 2 do wall("arch", function(g) opening(g, 1, 14, v) opening(g, 17, 14, v + 4) colonnette(g, 14) g.rect(0, 4, 1, 15, STO, 0.4, 0) g.rect(31, 4, 1, 15, STO, 0.4, 0) end, '"sky":16') end
wall("bifora", function(g) opening(g, 6, 9, 7) opening(g, 17, 9, 8) colonnette(g, 14) end, '"sky":16')
for s = 0, 1 do wall("brick", function(g)
  if s == 1 then g.rect(5, 6, 9, 5, STO, 0.34) g.rect(5, 6, 9, 1, STO, 0.56, 0) end
end) end
wall("ring", function(g)
  -- Anello di ferro: sta ritto verso l'alto, e così la catena.
  g.rect(14, 14, 4, 4, IRON, 0.4, 0) g.rect(14, 14, 4, 1, IRON, 0.8, 0)
  for a = 0, 19 do local t = a / 20 * PI * 2 g.s(16 + math.cos(t) * 3.4, 10 + math.sin(t) * 3.6, IRON, math.cos(t) < 0 and 0.95 or 0.6, 0) end
end)
wall("lamp", function(g)
  -- Lanterna in piedi sulla sua catena, che sale; la fiamma, verso il basso, la muove il gioco.
  g.rect(15, 17, 2, 2, IRON, 0.7, 0) for y = 14, 16 do g.s(15 + y % 2, y, IRON, 0.9, 0) end
  g.rect(12, 13, 8, 1, IRON, 0.95, 0) g.rect(12, 5, 8, 1, IRON, 0.8, 0) g.rect(13, 4, 6, 1, IRON, 0.5, 0)
  g.rect(12, 6, 8, 7, K.BRASS, 0.24, 0) for _, x in ipairs({ 12, 19 }) do g.rect(x, 5, 1, 9, IRON, x == 12 and 0.8 or 0.5, 0) end
end, '"lamp":16')
wall("saint", function(g)
  -- Nicchia con un santo capovolto: i piedi in alto, l'aureola in basso.
  for y = 4, 18 do for q = 0, 13 do local d = (q - 6.5) / 6.5 if y <= 12 + 6 * sqrt(math.max(0, 1 - d * d)) then g.s(9 + q, y, STO, q == 0 and 0.02 or 0.1, 0) end end end
  for y = 4, 12 do local w = 2 + (y > 5 and 1 or 0) + (y > 8 and 1 or 0) for x = -w, w - 1 do g.s(16 + x, y, STO, 0.72 - (x + w) * 0.07 - ((x + y) % 3 == 0 and 0.14 or 0), 0.2) end end
  g.rect(14, 13, 4, 3, STO, 0.8, 0) g.rect(17, 13, 1, 3, STO, 0.5, 0) for x = 13, 18 do g.s(x, 17, K.BRASS, 0.5, 0) end g.s(12, 16, K.BRASS, 0.42, 0) g.s(19, 16, K.BRASS, 0.42, 0)
end)
wall("wheel", function(g)
  -- Ruota di campana con la fune che sale.
  for a = 0, 47 do local t = a / 48 * PI * 2 for r = 6, 7 do g.s(16 + math.cos(t) * r, 11.5 + math.sin(t) * r, BEAM, (r == 7 and 0.7 or 0.4) - math.cos(t) * 0.1, 0) end end
  for a = 0, 3 do local t = a / 4 * PI for q = -5, 5 do g.s(16 + math.cos(t) * q, 11.5 + math.sin(t) * q, BEAM, 0.5, 0) end end
  g.rect(15, 11, 2, 2, IRON, 0.9, 0) for y = 0, 11 do g.s(23, y, ROPE, y % 2 == 0 and 0.85 or 0.5, 0) end
end)
wall("clock", function(g)
  -- L'orologio: le ore girano a rovescio. Le lancette le muove il gioco.
  for y = 3, 20 do for x = 7, 25 do local d = sqrt((x + 0.5 - 16.5) ^ 2 + (y + 0.5 - 12) ^ 2)
    if d < 9 then g.s(x, y, d > 8 and STO or d > 7 and K.BRASS or K.IVORY, d > 8 and 0.1 or d > 7 and (x + y < 28 and 0.66 or 0.4) or 0.36 - d * 0.012, 0) end end end
  for h = 0, 11 do local t = h / 12 * PI * 2 g.px(16.5 + math.sin(t) * 5.9, 12 - math.cos(t) * 5.9, h % 3 == 0 and "#181014" or "#3c3038") end
end, '"clock":16')
for s = 0, 1 do wall("stairs", function(g)
  -- La chiocciola appesa: i gradini si vedono da sotto.
  g.rect(0, 4, 32, 15, STO, 0.02, 0)
  for i = 0, 5 do local x = i * 6 - 2 + s * 3 local y = 5 + i * 2
    for q = 0, 6 do g.s(x + q, y, STO, 0.8, 0) g.s(x + q, y + 1, STO, 0.5, 0) g.s(x + q, y + 2, STO, 0.34, 0) end
    for yy = 4, y - 1 do for q = 0, 6 do g.s(x + q, yy, STO, 0.2 - (y - yy) * 0.012 + (q == 0 and 0.12 or 0), 0.3) end end
  end
  for x = 0, 31 do g.s(x, 7 + x // 3 - s + 4, IRON, 0.6, 0) end
end) end
for s = 0, 1 do wall("ropes", function(g)
  -- Trave con le corde che salgono, tese.
  g.rect(0, 14, 32, 4, BEAM, 0.44) g.rect(0, 14, 32, 1, BEAM, 0.72, 0) g.rect(0, 17, 32, 1, BEAM, 0.08, 0)
  for _, x in ipairs(s == 0 and { 4, 12, 26 } or { 7, 17, 22, 28 }) do for y = 0, 15 do g.s(x, y, ROPE, y % 3 == 0 and 0.9 or 0.6, 0) g.s(x + 1, y, ROPE, 0.2, 0) end g.rect(x - 1, 13, 4, 3, ROPE, 0.7, 0) g.rect(x - 1, 15, 4, 1, ROPE, 0.3, 0) end
end) end
wall("ropes_cut", function(g)
  g.rect(0, 14, 32, 4, BEAM, 0.3) g.rect(0, 14, 32, 1, BEAM, 0.52, 0) g.rect(0, 17, 32, 1, BEAM, 0.04, 0)
  for i, x in ipairs({ 4, 11, 19, 27 }) do local h = 2 + i * 3 % 5 for y = 13 - h, 14 do g.s(x, y, ROPE, y % 3 == 0 and 0.7 or 0.46, 0) end g.s(x - 1, 12 - h, ROPE, 0.6, 0) g.s(x + 1, 12 - h, ROPE, 0.8, 0) g.s(x, 11 - h, ROPE, 0.5, 0) g.rect(x - 1, 13, 3, 3, ROPE, 0.5, 0) end
end)
wall("gears", function(g)
  -- Il vano della macchina: le ruote le mette il gioco, perché girano.
  g.rect(1, 4, 30, 15, IRON, 0.05, 0) g.rect(0, 4, 1, 15, STO, 0.6, 0) g.rect(31, 4, 1, 15, STO, 0.3, 0) g.rect(1, 18, 30, 1, STO, 0.5, 0)
  g.rect(1, 6, 30, 1, IRON, 0.3, 0) g.rect(1, 15, 30, 1, IRON, 0.3, 0)
end, '"gears":1')
wall("crest", function(g)
  for y = 5, 17 do local w = y > 14 and 6 or y > 8 and 6 or (y - 4) * 1.4 for x = -floor(w), floor(w) do g.s(16 + x, y, STO, 0.56 - x * 0.03 + (y == 17 and 0.3 or 0), 0.2) end end
  for y = 7, 14 do local w = ({ 1, 1, 2, 2, 3, 3, 4, 4 })[15 - y] for x = -w, w - 1 do g.s(16 + x, y, BRONZE, 0.62 - x * 0.06, 0) end end g.s(15, 6, IRON, 0.8, 0)
end)
wall("bed", function(g)
  -- Il letto del campanaro, inchiodato sopra la testa: coperta e cuscino sono legati.
  g.rect(3, 5, 26, 3, BEAM, 0.6) g.rect(3, 5, 26, 1, BEAM, 0.86, 0) for _, x in ipairs({ 3, 27 }) do g.rect(x, 5, 2, 12, BEAM, 0.54, 0) g.rect(x, 5, 1, 12, BEAM, 0.8, 0) end
  g.rect(5, 8, 22, 5, K.IVORY, 0.42, 0.2) g.rect(12, 8, 15, 6, K.VERD, 0.34, 0.2) g.rect(12, 13, 15, 1, K.VERD, 0.52, 0) g.rect(5, 8, 6, 6, K.IVORY, 0.6, 0) g.rect(5, 13, 6, 1, K.IVORY, 0.36, 0)
  for _, x in ipairs({ 9, 19 }) do for y = 7, 14 do g.s(x, y, ROPE, y % 2 == 0 and 0.85 or 0.5, 0) end end
end)
wall("tools", function(g)
  g.rect(2, 16, 28, 2, BEAM, 0.5, 0) g.rect(2, 16, 28, 1, BEAM, 0.78, 0)
  for i, x in ipairs({ 5, 11, 17, 24 }) do g.s(x, 15, IRON, 0.9, 0) for y = 7, 14 do g.s(x, y, i % 2 == 0 and ROPE or BEAM, 0.66, 0) end
    if i == 1 then g.rect(x - 2, 5, 5, 3, IRON, 0.7, 0) elseif i == 2 then for q = 0, 9 do local t = q / 10 * PI * 2 g.s(x + math.cos(t) * 2.4, 7 + math.sin(t) * 2.4, ROPE, 0.7, 0) end elseif i == 3 then g.rect(x - 1, 5, 3, 3, BRONZE, 0.7, 0) g.rect(x - 2, 5, 5, 1, BRONZE, 0.9, 0) else g.rect(x, 4, 1, 5, IRON, 0.9, 0) end end
end)
wall("clappers", function(g)
  for i, x in ipairs({ 5, 13, 21, 28 }) do local y0 = 5 + i * 3 % 4 for y = y0 + 3, 18 do g.s(x, y, IRON, 0.7, 0) g.s(x + 1, y, IRON, 0.24, 0) end
    for y = -2, 2 do for q = -2, 2 do if q * q + y * y < 7 then g.s(x + q, y0 + y + 2, IRON, 0.8 - (q + y) * 0.1, 0) end end end end
  g.rect(0, 17, 32, 2, BEAM, 0.44, 0) g.rect(0, 17, 32, 1, BEAM, 0.7, 0)
end)
wall("bell", function(g)
  -- L'unica campana dritta del livello, lucidata.
  g.rect(6, 4, 20, 15, STO, 0.04, 0) g.rect(5, 4, 1, 15, STO, 0.8, 0) g.rect(26, 4, 1, 15, STO, 0.4, 0) g.rect(9, 4, 14, 2, BEAM, 0.6, 0)
  for y = 6, 16 do local w = ({ 2, 3, 4, 4, 5, 5, 5, 6, 6, 7, 8 })[y - 5] for x = -w, w - 1 do local n = (x + 0.5) / w g.s(16 + x, y, BRONZE, 0.94 - abs(n + 0.35) * 0.55 - (y == 14 and 0.16 or 0), 0.15) end end
  g.rect(15, 17, 2, 2, IRON, 0.8, 0)
end, '"lamp2":16')

-- ─── Oggetti ─────────────────────────────────────────────────────────────────────────────────────────────────────

local PROPS = {}
local OPT = { rim = "#8296a4", warm = "#d8c8b0" }
local function push(name, img, W, H, ax, ay) PROPS[#PROPS + 1] = { name = name, img = img, W = W, H = H, ax = ax, ay = ay } end
local function prop(name, W, H, ax, ay, fn) local g = K.canvas(W, H, OPT) fn(g) push(name, g.image(), W, H, ax, ay) end
local function const(v) return function() return v end end

-- Colonna di pietra capovolta (r 8): il capitello a foglie posa a terra, la base sta in alto.
for v = 0, 1 do prop("column_" .. v, 28, 50, 14, 42, function(g)
  g.lathe { cx = 14, y0 = 7, y1 = 36, w = const(6.4), mat = function(u, t, x, y)
    local k = floor(u * 3.2 + 8) % 2 == 0 and 0 or -0.1
    if v == 1 and abs((x - 9) - (y - 12) * 0.35 - (hash(y, 3) > 0.6 and 1 or 0)) < 0.7 and y < 30 then return STO, -0.4 end
    return STO, k + 0.05 end }
  g.plate(4, 1, 20, 4, STO, 0.6) g.plate(6, 5, 16, 3, STO, 0.48)
  g.lathe { cx = 14, y0 = 33, y1 = 43, w = K.curve { { 0, 6.6 }, { 0.3, 7.4 }, { 1, 11 } }, mat = function(u, t)
    return STO, (floor(u * 2.6 + 8.5 + t * 0.4) % 2 == 0 and 0.12 or -0.14) end }
  for _, x in ipairs({ 4, 14, 24 }) do g.ball { cx = x, cy = 41, rx = 2.4, ry = 2.2, ramp = STO, k = 0.1 } end
  g.plate(1, 43, 26, 5, STO, 0.56)
  if v == 1 then g.px(9, 12, VERD[4], true) g.px(9, 11, VERD[4], true) g.px(10, 10, VERD[3], true) end
end) end
-- Chiave di volta, a terra dove si incrociano le nervature (che le tira il gioco).
do
  local g = flat(27, 27)
  for y = 0, 26 do for x = 0, 26 do
    local d = sqrt((x - 13) ^ 2 + (y - 13) ^ 2)
    if d < 12 then
      local v = d > 11 and 0.1 or d > 9.6 and (x + y < 26 and 0.62 or 0.36) or d > 8.6 and 0.12 or 0.4
      -- Rosone consumato.
      if d < 8.6 then local a = math.atan(y - 13, x - 13) v = 0.34 + 0.14 * math.sin(a * 6) * math.min(1, d / 5) - (x + y - 26) * 0.006 end
      if d < 2.4 then v = 0.62 end
      g.s(x, y, STO, v * 0.8, 0.2)
    end
  end end
  push("keystone", g.image(), 27, 27, 13, 13)
end
-- Porte: stipiti di pietra e una botola di assi che sale, coi suoi ferri.
prop("door_frame", 32, 24, 16, 23, function(g)
  for _, x in ipairs({ 0, 26 }) do g.plate(x, 2, 6, 22, STO, x == 0 and 0.62 or 0.48, function(_, _, i, j) return j % 7 == 6 and -0.24 or 0 end) g.plate(x, 19, 6, 5, STO, 0.56) end
  g.plate(0, 0, 32, 3, STO, 0.7)
end)
for _, d in ipairs({ "door_grate", "door_grate_cursed", "door_grate_elite" }) do
  local g = flat(20, 21)
  local el, cu = d == "door_grate_elite", d == "door_grate_cursed"
  for i = 0, 4 do
    local x = i * 4
    g.rect(x, 0, 4, 21, BEAM, 0.4 + (hash(i, 5) - 0.5) * 0.16, 0.3) g.rect(x, 0, 1, 21, BEAM, 0.62, 0) g.rect(x + 3, 0, 1, 21, BEAM, 0.02, 0)
    for _, y in ipairs({ 3, 15 }) do g.rect(x, y, 4, 3, IRON, 0.4, 0) g.rect(x, y, 4, 1, IRON, 0.72, 0) g.s(x + 1, y + 1, IRON, 0.95, 0) end
    if el then g.rect(x, 9, 4, 3, IRON, 0.44, 0) g.rect(x, 9, 4, 1, IRON, 0.8, 0) g.rect(x + 1, 18, 2, 1, IRON, 0.9, 0) g.s(x + 1, 19, IRON, 1, 0) g.s(x + 1, 20, IRON, 1, 0) end
  end
  if cu then for y = 0, 20 do for _, x in ipairs({ y * 0.9 + 0.5, 19 - y * 0.9 }) do g.s(x, y, K.LILAC, y % 2 == 0 and 0.62 or 0.3, 0) g.s(x + 1, y, K.LILAC, 0.14, 0) end end end
  push(d, g.image(), 20, 21, 10, 20)
end

-- Lampadario di ferro (r 7): spunta da terra come un cespuglio, le candele all'insù per loro sono all'ingiù. Il secondo è
-- l'ultimo acceso (r 9, cuspide): le fiamme le muove il gioco.
for v = 0, 1 do prop(v == 0 and "chandelier" or "chandelier_lit", 34, 46, 17, 38, function(g)
  local R = v == 0 and 11 or 13
  g.lathe { cx = 17, y0 = 36, y1 = 43, w = K.curve { { 0, 3 }, { 0.5, 6 }, { 1, 9 } }, ramp = IRON, k = 0.12 }
  for i = 0, 5 do local x = 17 + (i % 2) * 1 g.ball { cx = x - 0.5, cy = 34 - i * 3, rx = 2, ry = 2, ramp = IRON, k = 0.16 } end
  for _, s in ipairs({ -1, 1 }) do
    g.limb { x0 = 17, y0 = 20, x1 = 17 + s * R, y1 = 15, r = 1.2, ramp = IRON, k = 0.2 }
    g.limb { x0 = 17, y0 = 24, x1 = 17 + s * R * 0.6, y1 = 18, r = 1.1, ramp = IRON, k = 0.1 }
  end
  g.part()
  for a = 0, 71 do local t = a / 72 * PI * 2 for q = 0, 1 do g.set(floor(17 + math.cos(t) * R), floor(15 + math.sin(t) * 3.6 + q), IRON, 0.62 - math.cos(t) * 0.16 - q * 0.3 + (math.sin(t) > 0 and 0.12 or 0)) end end
  for i = 0, 4 do local t = (i + 0.5) / 5 * PI
    local x, y = 17 + math.cos(t) * R, 15 + math.sin(t) * 3.6
    g.plate(x - 1.5, y - 7, 3, 7, K.IVORY, v == 0 and 0.42 or 0.7)
    g.plate(x - 2.5, y - 1, 5, 2, IRON, 0.6)
  end
end) end
-- Argano con la corda avvolta (r 9).
prop("winch", 34, 40, 17, 31, function(g)
  for _, x in ipairs({ 3, 25 }) do g.limb { x0 = x + 3, y0 = 13, x1 = x, y1 = 36, r = 2, ramp = BEAM } g.limb { x0 = x + 3, y0 = 13, x1 = x + 6, y1 = 36, r = 2, ramp = BEAM, k = -0.08 } end
  g.plate(1, 34, 32, 4, BEAM, 0.44)
  g.part()
  for x = 7, 26 do for y = 10, 23 do local n = (y - 16.5) / 7 g.set(x, y, ROPE, 0.72 - abs(n + 0.3) * 0.5 - (x % 3 == 0 and 0.24 or 0)) end end
  for _, x in ipairs({ 6, 25 }) do g.plate(x, 8, 3, 18, BEAM, 0.6) end
  g.ball { cx = 6, cy = 17, rx = 2.4, ry = 2.4, ramp = IRON, k = 0.2 } g.ball { cx = 28, cy = 17, rx = 2.4, ry = 2.4, ramp = IRON, k = 0.2 }
  g.limb { x0 = 29, y0 = 17, x1 = 31, y1 = 8, r = 1.2, ramp = IRON, k = 0.2 } g.limb { x0 = 31, y0 = 8, x1 = 31, y1 = 5, r = 1.6, ramp = BEAM, k = 0.16 }
  for y = 0, 11 do g.px(17 + (y > 6 and 1 or 0), y, y % 3 == 0 and ROPE[6] or ROPE[4]) end
end)
-- Battaglio in piedi (r 9, reliquiario).
prop("clapper", 24, 52, 12, 44, function(g)
  g.lathe { cx = 12, y0 = 41, y1 = 49, w = K.curve { { 0, 4 }, { 0.4, 8 }, { 1, 10 } }, ramp = STO, k = 0 }
  g.lathe { cx = 12, y0 = 14, y1 = 43, w = K.curve { { 0, 2.8 }, { 0.6, 2 }, { 1, 3 } }, ramp = IRON, k = 0.14 }
  g.ball { cx = 12, cy = 10, rx = 6.6, ry = 6.6, ramp = IRON, k = 0.14 } g.ball { cx = 12, cy = 3, rx = 2.4, ry = 2.6, ramp = IRON, k = 0.14 }
  g.lathe { cx = 12, y0 = 17, y1 = 20, w = const(3.8), ramp = BRONZE, k = 0.1 }
end)
-- Ritto del castello (r 8): legno squadrato, saette e una staffa.
prop("post", 30, 52, 15, 44, function(g)
  g.limb { x0 = 6, y0 = 45, x1 = 14, y1 = 26, r = 2, ramp = BEAM, k = 0.02 } g.limb { x0 = 24, y0 = 45, x1 = 16, y1 = 26, r = 2, ramp = BEAM, k = -0.1 }
  g.plate(9, 3, 12, 44, BEAM, 0.52, function(x, y, i) return (hash(i, y // 9, 2) - 0.5) * 0.16 end)
  g.plate(7, 1, 16, 4, BEAM, 0.66) g.plate(8, 14, 14, 3, IRON, 0.5) g.plate(8, 33, 14, 3, IRON, 0.5)
  g.plate(4, 45, 22, 5, BEAM, 0.42) for _, y in ipairs({ 15, 34 }) do g.px(10, y, IRON[7]) g.px(19, y, IRON[6]) end
end)
-- Perno con la sua ruota (r 7, ingranaggi): quattro passi di un dente.
local function gear(g, cx, cy, rx, ry, thick, teeth, ph, r)
  g.part()
  for q = thick, 0, -1 do for y = floor(cy - ry - 3), floor(cy + ry + 3) do for x = floor(cx - rx - 3), floor(cx + rx + 3) do
    local u, v = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
    local d, a = sqrt(u * u + v * v), math.atan(v, u)
    local edge = ((a / (PI * 2) * teeth + ph) % 1) < 0.5 and 1 or 0.84
    if d < edge then
      local k = q > 0 and 0.22 or (d > edge - 0.09 and 0.72 or d > 0.68 and 0.5 or 0.34)
      if q == 0 and d < 0.66 then
        local s = (a / (PI * 2) * 4 + ph * 4 / teeth) % 1
        if d > 0.26 and s > 0.24 and s < 0.76 then k = 0.06 elseif d < 0.2 then k = 0.7 end
      end
      g.set(x, y + q, r, k - (u + v) * 0.08)
    end
  end end end
end
for f = 0, 3 do prop("axle_" .. f, 34, 46, 17, 38, function(g)
  g.lathe { cx = 17, y0 = 36, y1 = 43, w = K.curve { { 0, 4 }, { 1, 8 } }, ramp = IRON, k = 0.1 }
  g.lathe { cx = 17, y0 = 20, y1 = 38, w = const(3), ramp = IRON, k = 0.16 }
  gear(g, 17, 20, 15, 6, 3, 12, f / 4, BRONZE)
  g.lathe { cx = 17, y0 = 4, y1 = 19, w = const(2.4), ramp = IRON, k = 0.16 } g.ball { cx = 17, cy = 4, rx = 3, ry = 2.4, ramp = BRONZE, k = 0.1 }
end) end
-- Ripari lunghi. Ruota coricata 40×14, quattro passi.
for f = 0, 3 do prop("gear40_" .. f, 46, 30, 23, 18, function(g)
  gear(g, 23, 12, 21, 9.5, 6, 18, f / 4, IRON)
  g.ball { cx = 23, cy = 11.5, rx = 3.4, ry = 2.4, ramp = BRONZE, k = 0.16 }
end) end
-- Trave caduta 48×14.
for v = 0, 2 do prop("beam48_" .. v, 52, 34, 26, 25, function(g)
  local t = v == 1 and -1 or 1
  local function top(x) return 11 + floor((x - 26) * 0.07 * t + 0.5) end
  g.part()
  for x = 2, 49 do local y0 = top(x)
    local jag = (x < 5 and v ~= 2 and hash(x, v) > 0.5) or (x > 46 and hash(x, v) > 0.4)
    if not jag then for j = 0, 19 do
      local k = j < 9 and (0.6 - j * 0.012 + (hash(x // 7, j, v) - 0.5) * 0.14 + (j == 0 and 0.18 or 0)) or 0.32 - (j - 9) * 0.014 + (hash(x // 9, j, v + 4) - 0.5) * 0.1 + (j == 9 and 0.14 or 0)
      if x < 4 or x > 47 then k = k + 0.12 end
      g.set(x, y0 + j, BEAM, k)
    end end end
  for _, x0 in ipairs({ 11, 36 }) do g.part() for x = x0, x0 + 4 do for j = 0, 19 do g.set(x, top(x) + j, IRON, (j < 9 and 0.6 or 0.36) + (x == x0 and 0.2 or 0)) end g.px(x0 + 2, top(x0) + 4, IRON[7]) g.px(x0 + 2, top(x0) + 14, IRON[6]) end end
  if v ~= 1 then g.limb { x0 = 24, y0 = 12, x1 = 27, y1 = 4, r = 1, ramp = IRON, k = 0.2 } g.px(27, 3, IRON[7]) end
end) end
-- Ceppo di campana 40×14, con le staffe che reggevano la corona.
for v = 0, 2 do prop("yoke40_" .. v, 44, 40, 22, 31, function(g)
  g.plate(2, 18, 40, 9, BEAM, 0.6, function(x, y, i) return (hash(x // 6, y, v) - 0.5) * 0.14 end)
  g.plate(2, 27, 40, 11, BEAM, 0.36, function(x, y, i) return (hash(x // 8, y, v + 3) - 0.5) * 0.12 end)
  for _, x in ipairs({ 7, 32 }) do g.plate(x, 17, 4, 21, IRON, 0.5) g.px(x + 1, 21, IRON[7]) g.px(x + 1, 32, IRON[6]) end
  for _, x in ipairs({ 16, 26 }) do g.limb { x0 = x, y0 = 20, x1 = 21 + (x > 20 and 3 or -1), y1 = 9 + v, r = 1.7, ramp = BRONZE, k = 0.06 } end
  g.ball { cx = 22, cy = 9 + v, rx = 4.4, ry = 3.4, ramp = BRONZE, k = 0.1 } g.ball { cx = 22, cy = 9.5 + v, rx = 1.6, ry = 1.2, ramp = IRON, k = -0.3 }
  if v == 1 then for i = 0, 14 do g.px(36 + math.sin(i * 0.5) * 1.5, 18 - i, i % 3 == 0 and ROPE[6] or ROPE[4]) end end
end) end
-- Fonte: una campana capovolta piena di pioggia.
for u = 0, 1 do prop("font_" .. u, 46, 40, 23, 24, function(g)
  g.lathe { cx = 23, y0 = 14, y1 = 34, w = K.curve { { 0, 20 }, { 0.2, 17 }, { 0.6, 13 }, { 1, 7 } }, mat = function(_, t) if t > 0.16 and t < 0.24 or t > 0.72 and t < 0.8 then return BRONZE, -0.16 end return BRONZE, 0.02 end }
  g.lathe { cx = 23, y0 = 33, y1 = 37, w = K.curve { { 0, 7 }, { 1, 10 } }, ramp = BEAM }
  g.part() for y = 6, 22 do for x = 2, 43 do local d = ((x + 0.5 - 23) / 20.4) ^ 2 + ((y + 0.5 - 14) / 7.4) ^ 2
    if d < 1 then if d > 0.8 then g.set(x, y, BRONZE, y > 14 and 0.9 or 0.66) elseif u == 1 then g.set(x, y, BRONZE, 0.16 + (y - 8) * 0.014) else g.set(x, y, SKY, 0.4 + (hash(x // 4, y, 3) > 0.8 and 0.3 or 0) - (y - 14) * 0.02) end end end end
end) end
-- Ruote della macchina nelle pareti, viste di fronte.
for f = 0, 3 do for s = 0, 1 do local g = K.canvas(17, 17, OPT) gear(g, 8.5, 8.5, s == 0 and 8 or 6, s == 0 and 8 or 6, 0, s == 0 and 12 or 9, f / 4, s == 0 and BRONZE or IRON) push("wgear" .. s .. "_" .. f, g.image(), 17, 17, 8, 8) end end
-- Contrappeso delle porte.
do local g = flat(5, 8) g.rect(2, 0, 1, 2, IRON, 0.9, 0) g.rect(0, 2, 5, 6, IRON, 0.5, 0) g.rect(0, 2, 5, 1, IRON, 0.9, 0) g.rect(0, 2, 1, 6, IRON, 0.74, 0) g.rect(0, 7, 5, 1, IRON, 0.1, 0) push("door_weight", g.image(), 5, 8, 2, 0) end

-- ─── Pitture a terra ───────────────────────────────────────────────────────────────────────────────────────────────

local function wear(x, y, s) return noise(x / 9, y / 9, 64, s) * 0.7 + hash(x, y, s) * 0.3 end
-- Il quadrante visto da dietro: le ore vanno alla rovescia.
do
  local g = flat(170, 170)
  local HRS = { "XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI" }
  local function stroke(u, v, x0, y0, x1, y1)
    local dx, dy = x1 - x0, y1 - y0 local t = math.max(0, math.min(1, ((u - x0) * dx + (v - y0) * dy) / (dx * dx + dy * dy)))
    return sqrt((u - x0 - dx * t) ^ 2 + (v - y0 - dy * t) ^ 2) < 1
  end
  for y = 0, 169 do for x = 0, 169 do
    local ux, uy = x + 0.5 - 85, y + 0.5 - 85
    local d = sqrt(ux * ux + uy * uy)
    if d < 85 and wear(x, y, 61) > (d > 60 and d < 76 and 0.14 or 0.3) then
      local v
      if d > 82 or (d > 78 and d < 79.4) or (d > 57 and d < 58.4) then v = 0.7
      elseif d > 58 and d < 78 then
        local a = math.atan(ux, -uy)
        local h = floor(a / (PI / 6) + 0.5)
        local da = a - h * PI / 6
        local u, w = math.sin(da) * d, math.cos(da) * d - 68
        local str = HRS[(-h) % 12 + 1]
        local n = 0 for c in str:gmatch(".") do n = n + (c == "I" and 4 or 7) end
        local at = -n / 2
        for c in str:gmatch(".") do local cw = c == "I" and 4 or 7
          local m = at + cw / 2
          if (c == "I" and stroke(u, w, m, -5, m, 5)) or (c == "V" and (stroke(u, w, m - 2, -5, m, 5) or stroke(u, w, m + 2, -5, m, 5))) or (c == "X" and (stroke(u, w, m - 2, -5, m + 2, 5) or stroke(u, w, m + 2, -5, m - 2, 5))) then v = 0.86 end
          at = at + cw end
      elseif d < 57 then
        local a = math.atan(ux, -uy) local m = (a / (PI / 6) + 0.5) % 1
        if d > 50 and abs(m - 0.5) * d < 0.9 * 2 then v = 0.5 end
      end
      if v then g.s(x, y, FRO, v, 0.2) end
    end
  end end
  push("dial", g.image(), 170, 170, 85, 85)
end
-- La grande volta stellata (arrivo): il cielo dipinto attorno alla chiave.
do
  local g = flat(220, 170)
  for y = 0, 169 do for x = 0, 219 do
    local d = sqrt(((x - 110) / 110) ^ 2 + ((y - 85) / 85) ^ 2)
    if d < 1 and wear(x, y, 67) > 0.26 + math.max(0, d - 0.6) * 0.8 then g.s(x, y, FRB, 0.36 + noise(x / 14, y / 14, 64, 5) * 0.14 - (d > 0.94 and 0.2 or 0), 0.3) end
  end end
  for ring = 1, 4 do local n = 5 + ring * 4 for i = 0, n - 1 do
    local a = (i + ring * 0.5) / n * PI * 2
    local x, y = floor(110 + math.cos(a) * ring * 25), floor(85 + math.sin(a) * ring * 19)
    local r = 1 + (i + ring) % 2
    if wear(x, y, 67) > 0.24 then for q = -r, r do g.s(x + q, y, FRO, q == 0 and 1 or 0.7, 0) g.s(x, y + q, FRO, q == 0 and 1 or 0.7, 0) end end
  end end
  push("vault", g.image(), 220, 170, 110, 85)
end
-- L'affresco più intero (evento): un angelo che suona una campana, a testa in giù.
do
  local g = flat(150, 104)
  local function in_ell(x, y, cx, cy, rx, ry) return ((x - cx) / rx) ^ 2 + ((y - cy) / ry) ^ 2 < 1 end
  for Y = 0, 103 do for x = 0, 149 do
    local y = 103 - Y
    local e = math.min(x, y, 149 - x, 103 - y)
    if wear(x, Y, 71) > 0.16 + math.max(0, 9 - e) * 0.06 then
      local r, v = FRB, 0.36 + noise(x / 12, y / 12, 64, 8) * 0.14
      if y > 84 + 5 * math.sin(x / 9) then r, v = STO, 0.38 end
      for s = -1, 1, 2 do local wx = (x - 75) * s
        if wx > 5 and wx < 50 and y > 18 + (wx - 5) * 0.1 and y < 52 - (wx - 26) ^ 2 * 0.03 + 4 * math.sin(wx * 0.9) then r, v = FRO, 0.72 - ((wx + y // 2) % 6 < 1 and 0.3 or 0) - wx * 0.005 end end
      local w = 7 + (y - 34) * 0.32
      if y > 32 and y < 84 and abs(x - 75) < w then r, v = STO, 0.62 - ((x + y // 5) % 7 < 2 and 0.18 or 0) - (x - 75) * 0.006 end
      if in_ell(x, y, 75, 24, 12, 12) and not in_ell(x, y, 75, 24, 10.4, 10.4) then r, v = FRO, 1 end
      if in_ell(x, y, 75, 25, 6.4, 7.6) then r, v = FRO, 0.94 - (x - 75) * 0.02 if y < 21 then v = 0.5 end if y == 25 and (abs(x - 75) == 3) then v = 0.2 end end
      if y > 44 and y < 49 and x > 80 and x < 104 then r, v = STO, 0.7 end
      if x > 99 and x < 113 and y > 48 and y < 62 and abs(x - 106) < 2 + (y - 48) * 0.36 then r, v = BRONZE, 0.56 end
      g.s(x, Y, r, v, 0.25)
    end
  end end
  for _, p in ipairs({ { 14, 60 }, { 30, 86 }, { 48, 72 }, { 122, 84 }, { 136, 58 }, { 20, 30 }, { 132, 28 } }) do for q = -2, 2 do g.s(p[1] + q, p[2], FRO, 0.8, 0) g.s(p[1], p[2] + q, FRO, 0.8, 0) end end
  push("fresco", g.image(), 150, 104, 75, 52)
end
-- Ruota di ferro murata nel pavimento (ingranaggi).
do
  local g = flat(80, 80)
  for y = 0, 79 do for x = 0, 79 do local ux, uy = x + 0.5 - 40, y + 0.5 - 40 local d, a = sqrt(ux * ux + uy * uy), math.atan(uy, ux)
    local e = ((a / (PI * 2) * 20) % 1) < 0.5 and 38 or 33.5
    if d < e and not (d < 25 and d > 10 and (a / (PI * 2) * 6) % 1 > 0.22) then g.s(x, y, STO, (d > e - 1.4 and (ux + uy < 0 and 0.42 or 0.04) or 0.2) - ((d > 25 and d < 26.2) and 0.14 or 0) - (d < 5 and 0.2 or 0), 0.2) elseif d < e + 1.2 then g.s(x, y, PLA, 0, 0) end
  end end
  push("floor_gear", g.image(), 80, 80, 40, 40)
end

-- ─── La campana (in tutti i livelli) ─────────────────────────────────────────────────────────────────────────────

-- Pose: {angolo della campana, angolo del batacchio, fune 0 molle … 1 tesa, −1 a terra}. 0° = bocca in su, 180° = dritta.
local POSES = {
  { 0, 0, 0 }, { 9, -5, 0.4 }, { 18, -14, 0.8 }, { 27, -24, 1 },            -- 0 ferma, 1–3 si carica
  { -24, 14, 0.6 }, { 14, -10, 0.3 }, { -7, 5, 0.1 },                       -- 4–6 dopo il colpo
  { 40, 60, 0 }, { 82, 120, -0.3 }, { 128, 170, -0.6 }, { 168, 190, -1 },   -- 7–10 si raddrizza
  { 198, 172, -1 }, { 171, 186, -1 }, { 180, 180, -1 },                     -- 11–12 un rintocco, 13 a posto
}
local bellW = K.curve { { 0, 3.4 }, { 0.1, 6 }, { 0.35, 7.4 }, { 0.65, 8.4 }, { 0.86, 10.2 }, { 1, 12.4 } }
local function bell(p)
  local g = K.canvas(56, 60, { rim = "#8296a4", warm = "#f8e0b8" })
  local A, C, L = p[1] / 180 * PI, p[2] / 180 * PI, 19
  local px, py = 28, 30
  local dx, dy, qx, qy = math.sin(A), -math.cos(A), math.cos(A), math.sin(A)
  -- Cavalletto a capra: le due gambe dietro la campana, la traversa in basso.
  for s = -1, 1, 2 do g.limb { x0 = px + s * 2, y0 = py - 1, x1 = px + s * 13, y1 = 51, r = 2.3, ramp = BEAM, k = s < 0 and 0.02 or -0.1 } end
  g.plate(12, 50, 32, 5, BEAM, 0.44)
  g.plate(19, 41, 18, 3, BEAM, 0.4)
  for _, x in ipairs({ 14, 41 }) do g.px(x, 52, IRON[6]) g.px(x, 53, IRON[3]) end
  -- Fune: da un capo del ceppo. Sale finché il mondo è capovolto, poi cade a terra.
  local rx, ry = px - qx * 11, py - qy * 11
  g.part()
  local n = 34
  for i = 0, n do
    local t = i / n
    local x, y
    if p[3] >= 0 then
      x = rx + (4 - rx) * t + math.sin(t * PI * 2) * 3.4 * (1 - p[3])
      y = ry + (1 - ry) * t
    else
      local f = -p[3]
      x = rx + (6 - rx) * t + math.sin(t * PI * 2) * 2 * (1 - f)
      y = ry + (1 + 53 * f - ry) * (t ^ (1 + f))
    end
    g.set(floor(x + 0.5), floor(y + 0.5), ROPE, i % 3 == 0 and 0.86 or 0.6)
  end
  local mx, my = px + dx * L, py + dy * L
  local up = math.cos(A)
  local function clapper()
    local ex, ey = px + math.sin(C) * (L + 5), py - math.cos(C) * (L + 5)
    local sx, sy = px + math.sin(C) * (L * 0.6), py - math.cos(C) * (L * 0.6)
    g.limb { x0 = sx, y0 = sy, x1 = ex, y1 = ey, r = 1, ramp = IRON, k = 0.3 }
    g.ball { cx = ex, cy = ey, rx = 2.7, ry = 2.7, ramp = IRON, k = 0.3 }
  end
  if up <= 0.15 then clapper() end
  -- Corpo: solido di rotazione attorno a un asse inclinato.
  g.part()
  local mm = math.max(1.4, 3.8 * abs(up))
  for y = 0, 59 do for x = 0, 55 do
    local ux, uy = x + 0.5 - px, y + 0.5 - py
    local t, v = (ux * dx + uy * dy) / L, ux * qx + uy * qy
    local w = t >= 0 and t <= 1 and bellW(t) or 0
    local lip = (v / 12.4) ^ 2 + ((t - 1) * L / mm) ^ 2
    if (w > 0 and abs(v) < w) or (up < 0 and lip < 1) then
      local tt = math.min(1, t)
      w = bellW(tt)
      local nv = math.max(-0.98, math.min(0.98, v / w))
      local sl = (bellW(math.min(1, tt + 0.05)) - bellW(math.max(0, tt - 0.05))) / (0.1 * L)
      local na = -math.max(-0.7, math.min(0.7, sl * 0.6))
      local s = sqrt(1 - na * na)
      local nz = sqrt(1 - nv * nv) * s
      local k = K.light(nv * s * qx + na * dx, nv * s * qy + na * dy, nz)
      if (tt > 0.16 and tt < 0.22) or (tt > 0.74 and tt < 0.79) then k = k - 0.2 elseif tt > 0.79 and tt < 0.84 then k = k + 0.12 end
      if tt > 0.4 and tt < 0.6 and floor(nv * 5 + 10) % 3 == 0 then k = k - 0.08 end
      g.set(x, y, BRONZE, k + 0.1)
    end
  end end
  if up > 0.15 then
    -- Bocca in su: si vede dentro.
    g.part()
    for y = 0, 59 do for x = 0, 55 do
      local ux, uy = x + 0.5 - mx, y + 0.5 - my
      local v, t = ux * qx + uy * qy, ux * dx + uy * dy
      local d = (v / 12.4) ^ 2 + (t / mm) ^ 2
      if d < 1 then g.set(x, y, BRONZE, d > 0.7 and (t > 0 and 0.72 or 0.96) or 0.08 + math.max(0, t / mm) * 0.24) end
    end end
    clapper()
  end
  -- Ceppo di legno che gira con la campana, e il perno.
  g.part()
  for y = 0, 59 do for x = 0, 55 do
    local ux, uy = x + 0.5 - px, y + 0.5 - py
    local t, v = ux * dx + uy * dy, ux * qx + uy * qy
    if abs(v) < 12 and t > -4.5 and t < 1.6 then
      local e = (abs(v) > 6 and abs(v) < 8) and IRON or BEAM
      g.set(x, y, e, 0.5 - (ux + uy) * 0.012 + (e == IRON and 0.1 or 0))
    end
  end end
  g.ball { cx = px, cy = py, rx = 2.6, ry = 2.6, ramp = IRON, k = 0.2 }
  return g.image()
end

-- ─── Le buche (in tutti i livelli) ───────────────────────────────────────────────────────────────────────────────

-- Il bordo: il cerchio interno è esattamente quello che ti respinge. In alto si vede lo spessore della volta.
local function rim(R)
  local g = flat(64, 64)
  for y = 0, 63 do for x = 0, 63 do
    local ux, uy = x + 0.5 - 32, y + 0.5 - 32
    local d = sqrt(ux * ux + uy * uy)
    local a = math.atan(uy, ux) + PI
    if d < R then
      local d2 = sqrt(ux * ux + (uy - 6) ^ 2)
      if d2 > R then
        local k = (d2 - R) / 6
        local u = floor(a * R / 6 + 40)
        g.s(x, y, BRK, (floor(uy) % 3 == 0 and 0.04) or 0.12 + k * 0.32 + (hash(u, floor(uy / 3)) - 0.5) * 0.12, 0)
      end
    else
      local seg = floor(a * R / 5.2)
      local far = R + 2.2 + hash(seg, R) * 3.4
      if d < far then
        local cut = (a * R / 5.2) % 1
        local v = 0.5 + (hash(seg, R, 2) - 0.5) * 0.24 + (ux + uy < 0 and 0.12 or -0.06)
        if cut < 0.2 then v = 0 elseif d > far - 1 then v = v - 0.3 end
        -- Il labbro prende la luce fredda che viene da sotto.
        if d < R + 1.1 then g.s(x, y, STO, uy > -R * 0.3 and 0.84 or 0.5, 0) else g.s(x, y, BRK, v, 0.15) end
      elseif d < far + 1.2 then g.s(x, y, PLA, 0, 0)
      elseif d < far + 3 and hash(x, y, R) > 0.9 then g.s(x, y, BRK, 0.6, 0) end
    end
  end end
  return g.image()
end

-- ─── Uscita ──────────────────────────────────────────────────────────────────────────────────────────────────────

local function strip(imgs, w, h)
  local img = Image(w * #imgs, h, ColorMode.RGB)
  for i, im in ipairs(imgs) do img:drawImage(im, Point((i - 1) * w, 0)) end
  return img
end
strip(TILES, 16, 16):saveAs(OUT .. "campanile_tiles.png")
strip(WALLS, 32, 22):saveAs(OUT .. "campanile_walls.png")
local B, R = {}, {}
for _, p in ipairs(POSES) do B[#B + 1] = bell(p) end
for r = 16, 24 do R[#R + 1] = rim(r) end
strip(B, 56, 60):saveAs(OUT .. "tolls_bell.png")
strip(R, 64, 64):saveAs(OUT .. "tolls_pit.png")
-- Cielo: 128 px che si ripetono, scritti due volte così il gioco scorre senza giunte.
do
  local g = flat(256, 64)
  for y = 0, 63 do for x = 0, 255 do g.s(x, y, SKY, cloud(x % 128, y), 0.5) end end
  g.image():saveAs(OUT .. "tolls_sky.png")
end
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
atlas:saveAs(OUT .. "campanile_props.png")
local function idx(t)
  local o = {}
  for k, v in pairs(t) do o[#o + 1] = string.format('"%s":[%s]', k, table.concat(v, ",")) end
  table.sort(o)
  return "{" .. table.concat(o, ",") .. "}"
end
local wi = {}
for i = 1, #WALLS do if WINFO[i] then wi[#wi + 1] = string.format('"%d":{%s}', i - 1, WINFO[i]) end end
local f = io.open(OUT .. "campanile_env.json", "w")
f:write(string.format('{"tiles":%s,"walls":%s,"wallInfo":{%s},"props":{%s}}\n', idx(TIDX), idx(WIDX), table.concat(wi, ","), table.concat(js, ",")))
f:close()
return string.format("%d piastrelle, %d pareti, %d oggetti, %d pose, %d bordi", #TILES, #WALLS, #PROPS, #B, #R)
