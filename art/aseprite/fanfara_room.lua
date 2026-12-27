-- La piazza d'armi, stanza della Fanfara (docs/plan/boss-redesign.md §13). In Aseprite: dofile di questo file, o --script.
-- La strada segue il rettangolo di `march.route` in bosses_gd.json; gli strumenti a terra e la banda sono in fanfara.lua.
-- Esce: godot/assets/env/boss_fanfara.png       fondale 480×270: selciato, strada segnata consumata in basso al centro, palchi vuoti
--       godot/assets/env/boss_fanfara_broken.png  fase 2: la strada si spezza, le frecce si contraddicono
--       godot/assets/env/boss_fanfara_bare.png  fase 3: come sopra, con gli stendardi caduti
--       godot/assets/env/boss_fanfara_lit.png   gli stessi lampioni accesi (la vista ne prende i pezzi)
--       godot/assets/env/boss_fanfara_road.png  la strada completa, stendardi a terra (dopo la sua morte)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin, cos, PI = K.hash, math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.pi
local PAVE = K.ramp { "#0b0d18", "#141828", "#1d2336", "#283046", "#364058", "#4a566e", "#6c7a8e" }
local PAVE2 = K.ramp { "#0c0c16", "#171624", "#221f30", "#2f2a3c", "#40384a", "#564c5a", "#7a6e74" }
local PAINT = K.ramp { "#2a1e22", "#4a3428", "#70502e", "#967038", "#b48a48", "#d0aa62", "#ead092" }
local BRASS, WOOD, IRON, GOLD, IVORY, FIRE, WINE = K.BRASS, K.WOOD, K.BLACK, K.GOLD, K.IVORY, K.FIRE, K.WINE
local pc = app.pixelColor
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
local RX0, RY0, RX1, RY1, HALF = 96, 84, 384, 212, 17
local GAP0, GAP1 = 206, 274
local LAMPS = { { 124, 26 }, { 356, 26 } }
local WALL_LAMPS = { { 8, 92 }, { 8, 204 }, { 472, 92 }, { 472, 204 } }
local cur = Image(W, H, ColorMode.RGB)
local broken, bare = false, false
local function px(x, y, c, a)
  x, y = floor(x), floor(y)
  if x < 0 or y < 0 or x >= W or y >= H then return end
  c = K.col(c)
  a = a or 1
  if a < 1 then
    local o = cur:getPixel(x, y)
    c = { pc.rgbaR(o) + (c[1] - pc.rgbaR(o)) * a, pc.rgbaG(o) + (c[2] - pc.rgbaG(o)) * a, pc.rgbaB(o) + (c[3] - pc.rgbaB(o)) * a }
  end
  cur:drawPixel(x, y, pc.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), 255))
end
local function s(x, y, r, v, amp) px(x, y, K.shade(r, v, floor(x), floor(y), amp or 0.35)) end

-- ─── Selciato a scacchi: riquadri di cubetti chiari e scuri ──────────────

for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
  local ch = ((x - X0) // 32 + (y - Y0) // 29) % 2
  local row = (y - Y0) // 7
  local xx = x + (row % 2) * 5
  local col = xx // 10
  local i, j = xx % 10, (y - Y0) % 7
  local v = (ch == 0 and 0.4 or 0.32) + (hash(col, row, 2) - 0.5) * 0.15 + (hash(x, y, 7) - 0.5) * 0.03
  if i == 0 or j == 0 then v = 0.1 elseif j == 1 or i == 1 then v = v + 0.09 elseif i == 9 or j == 6 then v = v - 0.07 end
  s(x, y, ch == 0 and PAVE or PAVE2, v, 0.3)
end end

-- ─── La strada ───────────────────────────────────────────────────────────

-- Quanto manca la vernice qui, 0–1.
local function worn(x, y, full)
  if full then return 0 end
  if broken then
    -- Crepe larghe che tagliano la strada in dieci punti.
    local a = math.atan(y - 148, x - 240) / (2 * PI) * 10 + 5
    local k = max(0, 1 - abs((a % 1) - 0.5) * 7) * (0.7 + 0.5 * hash(floor(a), 21))
    if y < RY1 - HALF - 2 then return min(1, k) end
    return max(min(1, k), min(1, 1 - max(GAP0 - x, x - GAP1) / 16))
  end
  if y < RY1 - HALF - 2 then return 0 end
  local d = max(GAP0 - x, x - GAP1)
  return max(0, min(1, 1 - d / 16))
end
local function dist(x, y)
  local cx, cy = max(RX0, min(RX1, x)), max(RY0, min(RY1, y))
  if cx ~= x or cy ~= y then return math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2) end
  return min(x - RX0, RX1 - x, y - RY0, RY1 - y)
end
local function road(full)
  for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
    local d = dist(x + 0.5, y + 0.5)
    if d < HALF + 1 then
      local k = worn(x, y, full)
      local n = hash(x // 2, y // 2, 11)
      local joint = (x + ((y - Y0) // 7 % 2) * 5) % 10 == 0 or (y - Y0) % 7 == 0
      -- Lisciata da secoli di passi: più chiara nel mezzo.
      if n > k then px(x, y, "#8a7a6a", (0.2 - 0.05 * d / HALF) * (joint and 0.4 or 1)) end
      if d > HALF - 2.4 and n > k * 1.1 + (full and 0 or 0.12) then s(x, y, PAINT, joint and 0.4 or 0.66 + (hash(x, y, 3) - 0.5) * 0.2) end
    end
  end end
  -- Frecce, in senso orario, e impronte in fila per tre.
  local function arrow(x, y, dx, dy)
    for a = -9, 8 do for b = -7, 7 do
      local on = (a < 1 and abs(b) < 2) or (a >= 1 and abs(b) < 8 - a)
      local X, Y = x + a * dx - b * dy, y + a * dy + b * dx
      if on and hash(X // 2, Y // 2, 5) > worn(X, Y, full) + (full and 0.04 or 0.16) then s(X, Y, PAINT, 0.7 + (hash(X, Y, 4) - 0.5) * 0.2) end
    end end
  end
  if broken then
    arrow(144, RY0, -1, 0) arrow(240, RY0, 0, 1) arrow(336, RY0, 1, 0) arrow(144, RY1, 0, -1) arrow(336, RY1, 1, 0) arrow(RX1, 148, 0, -1) arrow(RX0, 148, 1, 0)
  else
    for _, x in ipairs { 144, 240, 336 } do arrow(x, RY0, 1, 0) if full or x ~= 240 then arrow(x, RY1, -1, 0) end end
    arrow(RX1, 148, 0, 1) arrow(RX0, 148, 0, -1)
  end
  local function foot(x, y, dx, dy, side, k)
    for a = -2, 2 do for b = 0, 1 do
      local X, Y = x + a * dx - (b + side * 2) * dy, y + a * dy + (b + side * 2) * dx
      if hash(X, Y, 8) > worn(X, Y, full) then px(X, Y, "#07080f", k * (a == -1 and 0.4 or 1)) end
    end end
  end
  for _, lane in ipairs { -10, 0, 10 } do
    for q = 0, 24 do
      local x = RX0 + q * 12
      foot(x, RY0 + lane, 1, 0, q % 2 * 2 - 1, 0.4) foot(RX1 - q * 12, RY1 + lane, -1, 0, q % 2 * 2 - 1, 0.4)
      if q < 11 then foot(RX1 + lane, RY0 + q * 12, 0, 1, q % 2 * 2 - 1, 0.4) foot(RX0 + lane, RY1 - q * 12, 0, -1, q % 2 * 2 - 1, 0.4) end
    end
  end
  -- Al centro, lo stemma della piazza: un cerchio di pietra con la rosa dei venti.
  for y = 118, 178 do for x = 180, 300 do
    local dx, dy = x + 0.5 - 240, (y + 0.5 - 148) * 1.25
    local r, a = math.sqrt(dx * dx + dy * dy), math.atan(dy, dx)
    if r < 34 then
      local star = r < 27 * (0.36 + 0.64 * abs(cos(a * 2)) ^ 5)
      if r > 31 then s(x, y, BRASS, 0.36 - (dx + dy) * 0.003) elseif r > 29 then px(x, y, "#07080f", 0.6)
      elseif star then s(x, y, (sin(a * 4) > 0) and IVORY or BRASS, (sin(a * 4) > 0) and 0.4 or 0.3) else px(x, y, "#141828", 0.55) end
    end
  end end
end

-- ─── Palchi vuoti, muri, stendardi ───────────────────────────────────────

local function stone(x, y, w, h, v, seed)
  for j = y, y + h - 1 do for i = x, x + w - 1 do
    local r = j // 8
    local a = i + (r % 2) * 9
    local l = v + (hash(a // 18, r, seed) - 0.5) * 0.14
    if j % 8 == 7 or a % 18 == 17 then l = 0.08 elseif j % 8 == 0 then l = l + 0.1 end
    s(i, j, PAVE2, l, 0.3)
  end end
end
local function walls()
  stone(0, 0, W, Y0, 0.4, 1) stone(0, Y0, X0, H - Y0, 0.42, 2) stone(X1, Y0, W - X1, H - Y0, 0.36, 3) stone(0, Y1, W, H - Y1, 0.46, 4)
  -- Tre ordini di panche, a gradoni.
  for x = 112, 367 do for k = 0, 2 do
    local y = 1 + k * 7
    for j = 0, 6 do
      local v = j < 2 and 0.72 - j * 0.12 or 0.3 - (j - 2) * 0.05
      if x % 32 < 2 then v = v * 0.55 end
      s(x, y + j, WOOD, v + (hash(x // 7, k, 3) - 0.5) * 0.1, 0.3)
    end
  end end
  -- Leggii vuoti lungo la prima fila.
  for i = 0, 7 do
    local x = 146 + i * 27
    for j = 12, 21 do px(x, j, "#30262a") px(x + 1, j, "#866838") end
    for b = -5, 6 do for j = 0, 4 do s(x + b, 8 + j - (abs(b) > 4 and 0 or 0), BRASS, j == 4 and 0.7 or 0.36 + j * 0.05) end end
    if hash(i, 6) > 0.55 then for b = -3, 3 do for j = 0, 3 do s(x + b, 8 + j, IVORY, 0.55 - j * 0.05) end end end
  end
  for x = X0, X1 - 1 do s(x, Y0 - 1, IRON, 0.1) s(x, Y1, PAINT, 0.5, 0.2) s(x, Y1 + 1, IRON, 0.3, 0.2) end
  for y = Y0, Y1 do s(X0 - 1, y, IRON, 0.56, 0.2) s(X1, y, IRON, 0.12, 0.2) end
  -- Festoni stinti: rosso, avorio, oro smorto.
  for i = 0, 7 do
    local xa = 112 + i * 32
    for q = 0, 31 do
      local drop = 5 * sin(q / 31 * PI)
      for j = 0, 5 do
        local r = j < 2 and WINE or (j < 4 and IVORY or GOLD)
        s(xa + q, 14 + drop + j, r, 0.42 + 0.14 * sin(q * 0.9 + j) - (hash(xa + q, j) > 0.9 and 0.2 or 0))
      end
    end
    for j = 0, 9 do s(xa, 14 + j, WINE, 0.6 - j * 0.03) s(xa + 1, 14 + j, WINE, 0.4 - j * 0.03) end
  end
  -- Stendardi ai lati dei palchi.
  if bare then
    -- Caduti: un mucchio di stoffa ai piedi del muro, con l'asta di traverso.
    for _, x in ipairs { 108, 372 } do
      for j = -5, 5 do for i = -13, 13 do
        local d = (i / 13) ^ 2 + (j / 5) ^ 2
        if d < 0.75 + 0.3 * hash(i // 3, j // 2, x) then s(x + i, 34 + j, d > 0.72 and GOLD or WINE, 0.5 + 0.18 * sin(i * 0.8 + j) - j * 0.03) end
      end end
      for q = -16, 16 do s(x + q, 37 + q * 0.18, WOOD, 0.6) s(x + q, 38 + q * 0.18, WOOD, 0.3) end
    end
  else for _, x in ipairs { 104, 368 } do
    for j = 0, 33 do for i = 0, 7 do
      local hem = j > 28 and abs(i - 3.5) > (33 - j)
      if not hem then s(x + i, j, (i == 0 or i == 7 or j > 27) and GOLD or WINE, 0.5 + 0.16 * sin(i * 1.3 + j * 0.12) - j * 0.004) end
    end end
    for a = 0, 11 do local q = a / 14 * 2 * PI + 2 px(x + 3.5 + cos(q) * 2.6, 13 + sin(q) * 2.6, "#f1e6c0") end
  end end
  for i = 0, 7 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.5 * (1 - i / 8)) end end
  for i = 0, 3 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 4)) px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 4)) end end
end
local function lamps(lit)
  for _, L in ipairs(LAMPS) do
    local x, y = L[1], L[2]
    for i = -7, 8 do px(x + i, y + 3 + abs(i) // 5, "#05060e", 0.5) end
    for j = -14, 2 do s(x, y + j, IRON, 0.6) s(x + 1, y + j, IRON, 0.3) end
    for i = -3, 4 do for j = 0, 2 do s(x + i, y + j, IRON, 0.5 - j * 0.12 - i * 0.03) end end
    for j = -22, -14 do for i = -4, 5 do
      local e = abs(i - 0.5) > 4 or j == -22 or j == -14
      if e then s(x + i, y + j, BRASS, 0.5) elseif lit then s(x + i, y + j, FIRE, 0.95 - abs(i - 0.5) * 0.06 - abs(j + 18) * 0.03) else s(x + i, y + j, IRON, 0.3) end
    end end
  end
  for _, L in ipairs(WALL_LAMPS) do
    for j = -6, 6 do for i = -5, 4 do
      local e = abs(i + 0.5) > 4 or abs(j) > 5
      if e then s(L[1] + i, L[2] + j, BRASS, 0.5 - j * 0.03) elseif lit then s(L[1] + i, L[2] + j, FIRE, 0.95 - abs(i) * 0.06 - abs(j) * 0.03) else s(L[1] + i, L[2] + j, IRON, 0.3) end
    end end
  end
end
local function litter()
  -- Spartiti calpestati e petali di festa secchi, fuori dalla strada.
  for i = 0, 46 do
    local x, y = 24 + hash(i, 1) * 430, 38 + hash(i, 2) * 208
    if dist(x, y) > HALF + 5 and math.sqrt((x - 240) ^ 2 + (y - 148) ^ 2) > 42 then
      if i % 5 == 0 then for j = 0, 4 do for q = 0, 6 do s(x + q + j * 0.4, y + j, IVORY, (j % 2 == 1 and q > 0 and q < 6) and 0.3 or 0.52) end end px(x + 8, y + 5, "#05060e", 0.5)
      else px(x, y, i % 2 == 0 and "#a02c3c" or "#b48a48", 0.8) px(x + 1, y, i % 2 == 0 and "#6c1a34" or "#70502e", 0.8) end
    end
  end
end

local base = Image(cur)
local function build(full, lit, name)
  cur = Image(base)
  road(full) litter() walls() lamps(lit)
  cur:saveAs(ENV .. name)
end
build(false, false, "boss_fanfara.png")
build(false, true, "boss_fanfara_lit.png")
broken = true
build(false, false, "boss_fanfara_broken.png")
bare = true
build(false, false, "boss_fanfara_bare.png")
broken = false
build(true, false, "boss_fanfara_road.png")
return "piazza d'armi"
