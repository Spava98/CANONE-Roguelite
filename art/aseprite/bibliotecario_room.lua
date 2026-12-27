-- La sala di lettura grande, stanza del Gran Bibliotecario (docs/plan/boss-redesign.md §14). In Aseprite: dofile di questo file.
-- La corsia a croce e i banchi seguono `hall` in bosses_gd.json; lui, le parole e il libro sono in bibliotecario.lua.
-- Esce: godot/assets/env/boss_bibliotecario.png        fondale 480×270: parquet, corsia consumata dai suoi passi, cassetti chiusi
--       godot/assets/env/boss_bibliotecario_lit.png    gli stessi cassetti con le etichette accese (la vista ne prende i pezzi)
--       godot/assets/env/boss_bibliotecario_open.png   gli stessi cassetti aperti, con la luce dentro
--       godot/assets/anim/bibliotecario_desk.png       42×44 ×3: banco con lampada accesa, spenta, senza lampada

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin, cos, PI = K.hash, math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.pi
local PARQ = K.ramp { "#0b0809", "#120e10", "#1a1514", "#211a17", "#282019", "#332820", "#43352a" }
local PANEL = K.ramp { "#0e0a0c", "#1c1414", "#33241f", "#4a3329", "#6a4a38", "#8e664c" }
local RUG = K.ramp { "#0f1816", "#16231f", "#1e2f29", "#294038", "#3a5a4c", "#587e68" }
local VOICE = K.ramp { "#0c1c34", "#14406a", "#2478a4", "#6fd6ff", "#b4ecff", "#f4fdff" }
local WOOD, IVORY, BRASS, IRON, GOLD, WINE, VERD, NAVY = K.WOOD, K.IVORY, K.BRASS, K.BLACK, K.GOLD, K.WINE, K.VERD, K.NAVY
local pc = app.pixelColor
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
local BOT = 46                       -- fin qui scende la parete (l'ostacolo `block` di rooms_gd.json)
local CX, CY = 240, 146              -- la croce dei corridoi
local cur = Image(W, H, ColorMode.RGB)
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
local function rect(x, y, w, h, r, v, amp) for j = y, y + h - 1 do for i = x, x + w - 1 do s(i, j, r, v, amp) end end end

-- ─── Parquet a spina di pesce ────────────────────────────────────────────

for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
  -- Tavolette 32×8 a file sfalsate, come nel resto del livello ma più lucide e più lunghe.
  local row = (y - Y0) // 8
  local xx = x + floor(hash(row, 5) * 48)
  local len = 40
  local col = xx // len
  local j = (y - Y0) % 8
  local v = 0.42 + (hash(col, row, 2) - 0.5) * 0.3 + (j == 0 and 0.1 or j == 6 and -0.06 or 0)
  if hash(col * 7 + j, row, 3) > 0.62 and (xx + j * 5) % 17 < 9 then v = v - 0.08 end
  if j == 7 or xx % len == 0 then v = 0.08 end
  s(x, y, PARQ, v, 0.22)
end end

-- ─── La corsia: un tappeto verde a croce, consumato nel mezzo ────────────

local HV, HH = 19, 17
for y = BOT + 6, 246 do for x = 24, 456 do
  local dx, dy = abs(x + 0.5 - CX), abs(y + 0.5 - CY)
  local inV, inH = dx < HV, dy < HH
  if inV or inH then
    -- Distanza dal bordo della croce.
    local d = max(inV and HV - dx or -99, inH and HH - dy or -99)
    d = min(d, y - (BOT + 5), 247 - y, max(inV and 99 or -99, min(x - 23, 457 - x)))
    -- Il centro della corsia è dove ha camminato per secoli: la trama è più chiara e in certi punti si vede il legno.
    local path = min(inV and dx or 99, inH and dy or 99)
    local worn = max(0, 1 - path / 9)
    local n = hash(x // 2, y // 2, 11)
    if n < worn * 0.3 then -- buco: resta il parquet
      if hash(x, y, 4) > 0.5 then s(x, y, RUG, 0.5, 0.2) end
    else
      local v = 0.42 + ((x + y) % 2 == 0 and 0.05 or -0.05) + worn * 0.2
      local r = RUG
      if d < 1.5 then v = 0.16 elseif d < 3.5 then r, v = BRASS, 0.36 + ((x + y) % 4 < 2 and 0.08 or 0) elseif d < 5 then v = 0.2
      elseif d < 8 and path > 6 and (x // 4 + y // 4) % 3 == 0 then v = v + 0.16 end
      s(x, y, r, v, 0.2)
    end
  end
end end
-- Frange ai quattro capi.
for i = -HV + 1, HV - 2, 2 do for j = 0, 2 do s(CX + i, BOT + 5 - j, IVORY, 0.4 - j * 0.08, 0) s(CX + i, 247 + j, IVORY, 0.4 - j * 0.08, 0) end end
for i = -HH + 1, HH - 2, 2 do for j = 0, 2 do s(23 - j, CY + i, IVORY, 0.36, 0) s(457 + j, CY + i, IVORY, 0.36, 0) end end
-- Al centro un medaglione: un occhiale tondo dentro una corona di schede.
for y = CY - 17, CY + 17 do for x = CX - 22, CX + 22 do
  local dx, dy = x + 0.5 - CX, (y + 0.5 - CY) * 1.25
  local r, a = math.sqrt(dx * dx + dy * dy), math.atan(dy, dx)
  if r < 21 then
    if r > 19.4 then s(x, y, BRASS, 0.42 - (dx + dy) * 0.004)
    elseif r > 13 then s(x, y, (floor((a + PI) / (2 * PI) * 16) % 2 == 0) and IVORY or RUG, (floor((a + PI) / (2 * PI) * 16) % 2 == 0) and 0.4 - (r > 18 and 0.1 or 0) or 0.24)
    elseif r > 12 then s(x, y, BRASS, 0.34) else s(x, y, RUG, 0.2, 0.2) end
    for _, k in ipairs { -5, 5 } do local q = math.sqrt((dx - k) ^ 2 + dy * dy) if q < 4.6 then s(x, y, q > 3 and BRASS or NAVY, q > 3 and 0.62 or 0.3, 0.2) end end
    if abs(dy) < 1 and abs(dx) < 1.4 then s(x, y, BRASS, 0.6) end
  end
end end
-- Schede cadute lungo i bordi, mai nella corsia.
for i = 0, 40 do
  local x, y = floor(24 + hash(i, 1) * 424), floor(62 + hash(i, 2) * 184)
  if abs(x - CX) > 30 and abs(y - CY) > 26 then
    for j = 0, 3 do for q = 0, 5 do s(x + q, y + j, IVORY, (j == 1 and q > 0 and q < 5) and 0.2 or 0.42, 0.2) end end
    for q = 1, 6 do px(x + q, y + 4, "#05060e", 0.5) end
  end
end

-- ─── Pareti ──────────────────────────────────────────────────────────────

local function sides()
  for _, side in ipairs { 0, 1 } do
    for y = 0, H - 1 do for i = 0, 15 do
      local x = side == 0 and i or 479 - i
      -- Scaffali visti dall'alto: cornice, poi dorsi bianchi.
      local v, r = 0.3, PANEL
      if i > 12 then r, v = PANEL, (i == 15) and 0.1 or 0.72 elseif i > 2 then
        local b = y // 4
        if y % 48 < 4 then r, v = PANEL, 0.6 elseif hash(b, side, 3) > 0.12 then r, v = IVORY, 0.34 + hash(b, side) * 0.2 - (y % 4 == 3 and 0.28 or 0) - abs(i - 7) * 0.012 else v = 0.06 end
      end
      s(x, y, r, v - side * 0.06, 0.2)
    end end
    -- Cartelli: un rettangolo d'ottone con segni che non si leggono.
    for _, y in ipairs { 96, 196 } do
      local x = side == 0 and 1 or 467
      rect(x, y - 9, 12, 19, BRASS, 0.5) rect(x + 1, y - 8, 10, 17, IVORY, 0.52)
      for q = 0, 5 do for a = 0, 7 do if hash(a, q, y) > 0.35 then s(x + 2 + a, y - 6 + q * 3, IVORY, 0.14, 0) end end end
    end
  end
  rect(0, Y1, W, 16, PANEL, 0.4) rect(X0, Y1, X1 - X0, 1, PANEL, 0.9, 0) rect(X0, Y1 + 1, X1 - X0, 1, PANEL, 0.62, 0)
  for x = X0, X1 - 1, 32 do rect(x, Y1 + 2, 1, 14, PANEL, 0.1, 0) rect(x + 5, Y1 + 5, 22, 7, PANEL, 0.52) end
end
-- mode: 0 chiusi, 1 etichette accese, 2 aperti
local function wall(mode)
  rect(X0, 0, X1 - X0, BOT, PANEL, 0.34) rect(X0, 0, X1 - X0, 2, PANEL, 0.95, 0) rect(X0, 2, X1 - X0, 2, PANEL, 0.6) rect(X0, 4, X1 - X0, 1, PANEL, 0.04, 0)
  -- Ai lati, scaffali di libri bianchi.
  for _, x0 in ipairs { X0 + 2, 418 } do for sh = 0, 2 do
    local y = 7 + sh * 13
    rect(x0, y, 44, 11, PANEL, 0.06, 0.2) rect(x0, y + 11, 44, 2, PANEL, 0.8, 0)
    local x, n = x0 + 1, 0
    while x < x0 + 41 do
      n = n + 1
      local w = hash(n, x0, sh) > 0.6 and 4 or 3
      if hash(n, sh, 7) > 0.1 then
        local top = y + 1 + floor(hash(n, x0, 9) * 3)
        for j = top, y + 10 do for q = 0, w - 1 do s(x + q, j, IVORY, 0.56 - q * 0.1 - (j == top and -0.12 or 0) - (j > y + 8 and 0.12 or 0), 0.2) end end
      end
      x = x + w
    end
  end end
  -- Ventiquattro cassetti, due file da dodici.
  rect(64, 5, 352, 40, WOOD, 0.24)
  for row = 0, 1 do for i = 0, 11 do
    local cx = floor(81 + i * 28.9 + 0.5)
    local x, y = cx - 13, 7 + row * 19
    if mode < 2 then
      rect(x, y, 26, 17, WOOD, 0.46 + (hash(i, row) - 0.5) * 0.1, 0.25)
      rect(x, y, 26, 1, WOOD, 0.8, 0) rect(x, y, 1, 17, WOOD, 0.66, 0) rect(x, y + 16, 26, 1, WOOD, 0.1, 0) rect(x + 25, y, 1, 17, WOOD, 0.16, 0)
      rect(x + 3, y + 3, 20, 11, WOOD, 0.38, 0.2)
      rect(x + 7, y + 4, 12, 5, BRASS, 0.5, 0) rect(x + 8, y + 5, 10, 3, mode == 1 and VOICE or IVORY, mode == 1 and 0.84 or 0.46, 0)
      if mode == 0 then for a = 0, 7 do if hash(a, i, row) > 0.5 then s(x + 9 + a, y + 6, IVORY, 0.12, 0) end end end
      rect(x + 11, y + 11, 4, 2, BRASS, 0.76, 0) rect(x + 11, y + 13, 4, 1, BRASS, 0.2, 0)
      if mode == 1 then for a = 0, 25 do px(x + a, y + 9, "#6fd6ff", 0.26 * max(0, 1 - abs(a - 12.5) / 10)) px(x + a, y + 3, "#6fd6ff", 0.3 * max(0, 1 - abs(a - 12.5) / 10)) end end
    else
      -- Aperto: il vano pieno di luce, la fronte del cassetto venuta avanti e in basso.
      rect(x, y, 26, 17, WOOD, 0.1, 0.2)
      for j = 0, 9 do for a = 2, 23 do s(x + a, y + 1 + j, VOICE, 0.95 - abs(a - 12.5) * 0.045 - j * 0.045, 0.5) end end
      for q = 0, 5 do rect(x + 4 + q * 3, y + 4 + q % 2, 2, 6, IVORY, 0.9 - q % 2 * 0.2, 0) end
      rect(x - 1, y + 9, 28, 10, WOOD, 0.54, 0.25) rect(x - 1, y + 9, 28, 1, WOOD, 0.95, 0) rect(x - 1, y + 18, 28, 1, WOOD, 0.06, 0)
      rect(x + 7, y + 11, 12, 4, BRASS, 0.5, 0) rect(x + 8, y + 12, 10, 2, VOICE, 0.8, 0) rect(x + 11, y + 16, 4, 2, BRASS, 0.76, 0)
    end
  end end
  rect(X0, 45, X1 - X0, 1, PANEL, 0.86, 0)
  -- L'ombra della parete sul pavimento.
  for i = 0, 9 do for x = X0, X1 - 1 do px(x, BOT + i, "#000000", 0.55 * (1 - i / 10)) end end
end
for i = 0, 3 do for y = BOT, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 4)) px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 4)) end end
sides()
local base = Image(cur)
for mode, name in pairs { [0] = "boss_bibliotecario.png", [1] = "boss_bibliotecario_lit.png", [2] = "boss_bibliotecario_open.png" } do
  cur = Image(base)
  wall(mode)
  cur:saveAs(ENV .. name)
end

-- ─── Banchi ──────────────────────────────────────────────────────────────

local desk = Image(42 * 3, 44, ColorMode.RGB)
for i = 0, 2 do
  local g = K.canvas(42, 44, { amp = 0.4 })
  g.plate(1, 20, 40, 15, WOOD, 0.58, function(x, y, _, j) return (hash(x // 5, y, 2) - 0.5) * 0.12 - (j == 14 and 0.05 or 0) end)
  g.plate(1, 35, 40, 8, WOOD, 0.36, function(_, _, a, j) return (a % 13 == 0 and -0.18 or 0) + (j == 3 and a % 13 > 4 and a % 13 < 9 and 0.4 or 0) end)
  for q = 0, 2 do g.px(8 + q * 13, 39, "#dabe74") g.px(9 + q * 13, 39, "#b4924c") end
  -- Sottomano di cuoio verde al centro: è lì che finisce il libro della Confisca.
  g.plate(11, 22, 18, 10, RUG, 0.5) g.plate(3, 23, 6, 8, IVORY, 0.62, function(_, _, a, j) return (j % 2 == 1 and a > 0 and a < 5) and -0.14 or 0 end)
  if i < 2 then
    local lx = 35
    g.lathe { cx = lx, y0 = 27, y1 = 30, w = K.curve { { 0, 2 }, { 1, 4.4 } }, ramp = BRASS, k = 0.02 }
    g.lathe { cx = lx, y0 = 14, y1 = 27, w = function() return 1.1 end, ramp = BRASS, k = 0.1 }
    g.lathe { cx = lx, y0 = 5, y1 = 14, w = K.curve { { 0, 2.6 }, { 0.5, 5 }, { 1, 6 } }, mat = function(_, t) if t > 0.86 then return BRASS, 0.1 end return VERD, i == 0 and 0.28 + t * 0.2 or -0.06 end }
    if i == 0 then for x = -4, 4 do g.fxp(lx + x, 15, "#ffe27a") end end
  else for x = 0, 6 do g.px(32 + x, 28 + (x % 6 == 0 and 0 or 1), "#26161a", true) end end
  desk:drawImage(g.image(), Point(i * 42, 0))
end
desk:saveAs(ROOT .. "godot/assets/anim/bibliotecario_desk.png")
return "sala del Gran Bibliotecario"
