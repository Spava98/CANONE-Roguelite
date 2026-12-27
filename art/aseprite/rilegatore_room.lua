-- La legatoria chiusa, stanza del Rilegatore (docs/plan/boss-redesign.md §15). In Aseprite: dofile di questo file.
-- Il riquadro di cuoio al centro segue `thread.box` in bosses_gd.json; occhielli, presse, filo e lui sono in rilegatore.lua.
-- Esce: godot/assets/env/boss_rilegatore.png       fondale 480×270: parquet, ritagli, libri cuciti sulla parete alta
--       godot/assets/env/boss_rilegatore_open.png  gli stessi libri aperti, con una riga di musica (la vista ne prende i pezzi)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin, cos, PI = K.hash, math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.pi
local PARQ = K.ramp { "#0b0809", "#120e10", "#1a1514", "#211a17", "#282019", "#332820", "#43352a" }
local PANEL = K.ramp { "#0e0a0c", "#1c1414", "#33241f", "#4a3329", "#6a4a38", "#8e664c" }
local HIDE = K.ramp { "#140c0c", "#20130f", "#2f1d15", "#40281b", "#553624", "#704a30" }
local WOOD, IVORY, BRASS, GOLD, WINE, VERD, NAVY = K.WOOD, K.IVORY, K.BRASS, K.GOLD, K.WINE, K.VERD, K.NAVY
local pc = app.pixelColor
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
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

-- ─── Pavimento ───────────────────────────────────────────────────────────

for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
  local row = (y - Y0) // 8
  local xx = x + floor(hash(row, 9) * 48)
  local len = 32
  local col = xx // len
  local j = (y - Y0) % 8
  local v = 0.44 + (hash(col, row, 7) - 0.5) * 0.3 + (j == 0 and 0.1 or j == 6 and -0.06 or 0)
  if hash(col * 7 + j, row, 3) > 0.62 and (xx + j * 5) % 17 < 9 then v = v - 0.08 end
  if j == 7 or xx % len == 0 then v = 0.08 end
  s(x, y, PARQ, v, 0.22)
end end
-- La pelle distesa su cui lavora: bordo irregolare, cucito tutt'intorno.
for y = 104, 188 do for x = 164, 316 do
  local dx, dy = abs(x + 0.5 - 240) - 62, abs(y + 0.5 - 146) - 31
  local a = math.atan(y - 146, x - 240)
  local w = 6 + 3.4 * sin(a * 5 + 1) + 2 * sin(a * 11)
  local d = max(dx, dy) if dx > 0 and dy > 0 then d = math.sqrt(dx * dx + dy * dy) end
  if d < w then
    local v = 0.52 + (hash(x // 3, y // 3, 5) - 0.5) * 0.07 + (hash(x, y, 2) > 0.93 and 0.1 or 0) - max(0, 1 - (w - d) / 3) * 0.3
    s(x, y, HIDE, v, 0.3)
  elseif d < w + 2 then px(x, y, "#05060e", 0.5) end
end end
-- La cucitura del riquadro: punti d'avorio lunghi 5, uno ogni 9.
local function dash(x0, y0, x1, y1) local n = max(abs(x1 - x0), abs(y1 - y0)) for i = 0, n do if i % 9 < 5 then local x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n s(x, y, IVORY, 0.52, 0) px(x, y + 1, "#05060e", 0.5) end end end
dash(180, 116, 300, 116) dash(180, 176, 300, 176) dash(180, 116, 180, 176) dash(300, 116, 300, 176)
-- Segni del suo mestiere: vecchie cuciture nel legno, ritagli di cuoio e di carta, ciocche di filo.
for q = 0, 8 do
  local x, y, a = 40 + hash(q, 21) * 400, 46 + hash(q, 22) * 186, hash(q, 23) * PI
  for i = -14, 14 do if (i + 14) % 7 < 4 then s(x + cos(a) * i, y + sin(a) * i, IVORY, 0.16, 0) end end
end
for i = 0, 38 do
  local x, y = floor(22 + hash(i, 1) * 430), floor(30 + hash(i, 2) * 216)
  if not (abs(x - 240) < 78 and abs(y - 146) < 46) then
    local r = ({ IVORY, HIDE, WINE, IVORY })[i % 4 + 1]
    local w, h = 2 + floor(hash(i, 3) * 5), 2 + floor(hash(i, 4) * 3)
    for j = 0, h - 1 do for q = 0, w - 1 - (j % 2) do s(x + q, y + j, r, (r == HIDE and 0.72 or 0.36) - j * 0.05, 0.2) end end
    for q = 1, w do px(x + q, y + h, "#05060e", 0.5) end
  end
end
for i = 0, 11 do
  local x, y = 30 + hash(i, 31) * 420, 36 + hash(i, 32) * 206
  if not (abs(x - 240) < 80 and abs(y - 146) < 48) then for q = 0, 26 do local a = q * 0.42 + i s(x + cos(a) * (3 + q * 0.12), y + sin(a) * (2 + q * 0.06), i % 3 == 0 and WINE or IVORY, i % 3 == 0 and 0.4 or 0.34, 0) end end
end

-- ─── Pareti ──────────────────────────────────────────────────────────────

local function skein(x, y, r, v)
  -- Matassa appesa a un chiodo.
  s(x + 3, y - 1, BRASS, 0.8, 0)
  for j = 0, 13 do local w = j < 2 and 1 or (j < 11 and 3 or 2) for i = -w, w do s(x + 3 + i, y + j, r, v + ((i + j) % 2 == 0 and 0.08 or -0.1) - abs(i) * 0.05 + (j == 5 and -0.24 or 0), 0) end end
end
local function reel(x, y, r)
  rect(x, y, 9, 2, WOOD, 0.7, 0) rect(x, y + 9, 9, 2, WOOD, 0.5, 0)
  for j = 2, 8 do for i = 1, 7 do s(x + i, y + j, r, 0.6 - abs(i - 3) * 0.07 + (j % 2 == 0 and 0 or -0.16), 0) end end
end
for _, side in ipairs { 0, 1 } do
  for y = 0, H - 1 do for i = 0, 15 do
    local x = side == 0 and i or 479 - i
    s(x, y, PANEL, (i > 13 and (i == 15 and 0.1 or 0.7) or 0.36 + (y % 24 == 0 and -0.24 or 0) + (y % 24 == 1 and 0.14 or 0)) - side * 0.05, 0.25)
  end end
  local q = 0
  for y = 28, 244, 18 do
    q = q + 1
    local x = side == 0 and 3 or 468
    if abs(y - 138) > 22 then
      local r = ({ IVORY, WINE, IVORY, VERD, HIDE, IVORY })[(q + side * 2) % 6 + 1]
      if (q + side) % 3 == 0 then reel(x, y, r) else skein(x, y, r, 0.5) end
    end
  end
end
rect(0, Y1, W, 16, PANEL, 0.4) rect(X0, Y1, X1 - X0, 1, PANEL, 0.9, 0) rect(X0, Y1 + 1, X1 - X0, 1, PANEL, 0.62, 0)
for x = X0, X1 - 1, 32 do rect(x, Y1 + 2, 1, 14, PANEL, 0.1, 0) rect(x + 5, Y1 + 5, 22, 7, PANEL, 0.52) end

-- I libri: dodici, sei per parte della porta, di piatto. mode 0 cuciti, 1 aperti.
local BOOKS = { 32, 62, 92, 122, 172, 202, 262, 292, 350, 380, 410, 440 }
local function wall(mode)
  rect(X0, 0, X1 - X0, Y0, PANEL, 0.3) rect(X0, 0, X1 - X0, 1, PANEL, 0.9, 0) rect(X0, 19, X1 - X0, 2, PANEL, 0.82, 0) rect(X0, 21, X1 - X0, 1, PANEL, 0.1, 0)
  rect(X0, 2, X1 - X0, 17, PANEL, 0.1)
  for n, cx in ipairs(BOOKS) do
    local r = ({ WINE, NAVY, VERD, WOOD })[n % 4 + 1]
    if mode == 0 then
      rect(cx - 10, 4, 20, 15, r, 0.42) rect(cx - 10, 4, 20, 1, r, 0.72, 0) rect(cx - 10, 4, 1, 15, r, 0.6, 0) rect(cx + 9, 4, 1, 15, IVORY, 0.5, 0) rect(cx - 10, 18, 20, 1, r, 0.1, 0)
      rect(cx - 7, 6, 2, 11, BRASS, 0.34, 0)
      -- Cuciti chiusi a croci grosse.
      for q = 0, 2 do for d = 0, 4 do s(cx - 4 + q * 5 + d - 1, 8 + d, IVORY, 0.9, 0) s(cx - 4 + q * 5 + d - 1, 12 - d, IVORY, 0.66, 0) end end
    else
      for sd = -1, 1, 2 do for i = 1, 12 do for j = 0, 13 do s(cx + sd * i, 4 + j + (i > 9 and 0 or 1) - (i > 5 and 1 or 0), IVORY, 0.94 - (sd > 0 and 0.12 or 0) - (i == 1 and 0.4 or 0), 0.15) end end end
      -- Una riga di musica sulle due pagine.
      for l = 0, 2 do for i = -11, 11 do if abs(i) > 1 then s(cx + i, 8 + l * 3, IVORY, 0.36, 0) end end end
      for q = 0, 5 do local x, y = cx - 10 + q * 4, 7 + floor(hash(q, n) * 7) if abs(x - cx) > 1 then rect(x, y, 2, 2, NAVY, 0.3, 0) rect(x + 1, y - 3, 1, 3, NAVY, 0.3, 0) end end
      rect(cx - 13, 18, 27, 1, r, 0.5, 0)
    end
  end
  for i = 0, 8 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.5 * (1 - i / 9)) end end
end
for i = 0, 3 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 4)) px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 4)) end end
local base = Image(cur)
for mode, name in pairs { [0] = "boss_rilegatore.png", [1] = "boss_rilegatore_open.png" } do
  cur = Image(base)
  wall(mode)
  cur:saveAs(ENV .. name)
end
return "legatoria chiusa"
