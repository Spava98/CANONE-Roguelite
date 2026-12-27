-- Dentro l'organo crollato, stanza del Ventilabro (docs/plan/boss-redesign.md §11). In Aseprite: dofile, dopo canneto_env.lua
-- (riusa le sue piastrelle). Il mantice non c'è: lo disegna ventilabro.lua, qui resta la nicchia da cui sporge.
-- Esce: godot/assets/env/boss_ventilabro.png      fondale 480×270: canne in parete chiuse, toppe cucite
--       godot/assets/env/boss_ventilabro_lit.png  le otto canne aperte e accese, i tre squarci aperti (la vista ne prende i pezzi)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin, cos, PI = K.hash, math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.pi
local SOOT = K.ramp { "#080a10", "#0c0e14", "#12141c", "#1a1c28", "#22242f", "#2e303c", "#3c3e4a" }
local HIDE = K.ramp { "#120a10", "#2a1418", "#4a2420", "#6e3a2a", "#955438", "#bd7a4e", "#e6ae78" }
local BRASS, WOOD, IRON, GOLD, IVORY, FIRE, VERD = K.BRASS, K.WOOD, K.BLACK, K.GOLD, K.IVORY, K.FIRE, K.VERD
local pc = app.pixelColor
local info = json.decode(io.open(ENV .. "canneto_env.json"):read("a"))
local tiles = Image { fromFile = ENV .. "canneto_tiles.png" }
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
local PIPES = { 40, 72, 104, 136, 344, 376, 408, 440 }
local RIPS = { { "l", 112 }, { "r", 162 }, { "l", 212 } }
local img = Image(W, H, ColorMode.RGB)
local function put(im, x, y, c, a)
  x, y = floor(x), floor(y)
  if x < 0 or y < 0 or x >= W or y >= H then return end
  c = K.col(c)
  a = a or 1
  if a < 1 then
    local o = im:getPixel(x, y)
    c = { pc.rgbaR(o) + (c[1] - pc.rgbaR(o)) * a, pc.rgbaG(o) + (c[2] - pc.rgbaG(o)) * a, pc.rgbaB(o) + (c[3] - pc.rgbaB(o)) * a }
  end
  im:drawPixel(x, y, pc.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), 255))
end
local cur = img
local function px(x, y, c, a) put(cur, x, y, c, a) end
local function s(x, y, r, v, amp) px(x, y, K.shade(r, v, floor(x), floor(y), amp or 0.35)) end

-- ─── Pavimento: ghisa sotto, tavole del somiere crollato sopra ───────────

local function pick(t, a, b) return t[1 + floor(hash(a, b, 11) * #t)] end
for y = Y0, Y1 - 1, 16 do for x = X0, X1 - 1, 16 do
  local r, name = hash(x, y, 5), "clean"
  if r < 0.2 then name = "worn" elseif r < 0.34 then name = "cracked" elseif r > 0.95 then name = "brass" end
  local k = pick(info.tiles[name], x, y) * 16
  for j = 0, min(16, Y1 - y) - 1 do for i = 0, 15 do img:drawPixel(x + i, y + j, tiles:getPixel(k + i, j)) end end
end end
-- Il solco del respiro: raggi consumati che partono dalla bocca, dove l'aria ha lucidato il ferro per secoli.
for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
  local dx, dy = x + 0.5 - 240, y + 0.5 - 74
  local d, a = math.sqrt(dx * dx + dy * dy), math.atan(dy, dx)
  local n = floor(a * 26)
  local ray = hash(n, 3)
  if ray > 0.62 and d > 34 and d < 90 + hash(n, 4) * 130 and hash(x, y, 2) > 0.45 then px(x, y, "#58432c", 0.34 * (1 - d / 230)) end
  if d < 60 then px(x, y, "#05060e", 0.4 * (1 - d / 60)) end
end end

local function plank(x, y, w, h, ang, seed, r, v)
  local c, sn = cos(ang), sin(ang)
  for j = 0, h - 1 do for i = 0, w - 1 do
    local q = i - w / 2
    local xx, yy = x + q * c - (j - h / 2) * sn, y + q * sn + (j - h / 2) * c
    px(xx + 1, yy + 2, "#05060e", 0.5)
  end end
  for j = 0, h - 1 do for i = 0, w * 2 - 1 do
    local q = i / 2 - w / 2
    local rag = i < 6 * hash(j, seed) or i > w * 2 - 8 * hash(j, seed, 2)
    if not rag then
      local xx, yy = x + q * c - (j - h / 2) * sn, y + q * sn + (j - h / 2) * c
      s(xx, yy, r or WOOD, (v or 0.4) + (j == 0 and 0.2 or j == h - 1 and -0.2 or 0) + (hash(i // 7, j, seed) - 0.5) * 0.16, 0.3)
    end
  end end
end
for _, p in ipairs { { 58, 96, 44, 6, 0.3 }, { 424, 88, 38, 6, -0.4 }, { 46, 184, 40, 5, -0.8 }, { 436, 196, 46, 6, 0.6 }, { 60, 238, 50, 6, 0.06 }, { 410, 240, 44, 5, -0.1 }, { 176, 240, 30, 5, 0.12 }, { 320, 236, 26, 5, -0.2 } } do
  plank(p[1], p[2], p[3], p[4], p[5], p[1])
end
-- Mantici minori schiacciati, a terra: ventagli di cuoio fra due assi, senza più aria.
local function crushed(x, y, w, h, ang, seed)
  local c, sn = cos(ang), sin(ang)
  for j = -h, h * 2 do for i = -w, w * 2 do
    local q, k = i / 2 - w / 4, j / 2 - h / 4
    local u, v = q / (w / 2), k / (h / 2)
    if abs(v) < 1 - 0.18 * hash(floor(u * 7), seed) and abs(u) < 1 - 0.1 * hash(floor(v * 5), seed, 2) then
      local xx, yy = x + q * c - k * sn, y + q * sn + k * c
      px(xx + 1, yy + 2, "#05060e", 0.3)
      local fold = abs(((v + 1) * 2.5 + sin(u * 5) * 0.2) % 1 - 0.5) * 2
      if abs(v) > 0.8 then s(xx, yy, WOOD, 0.42 - v * 0.1, 0.3)
      elseif hash(floor(u * 5), floor(v * 4), seed) > 0.86 then s(xx, yy, IRON, 0.08)
      else s(xx, yy, HIDE, 0.16 + fold * 0.36 - u * 0.06, 0.35) end
    end
  end end
end
crushed(74, 206, 46, 26, -0.35, 1) crushed(404, 172, 42, 24, 0.5, 2) crushed(416, 118, 30, 18, -0.2, 3)
-- Una tastiera spezzata in due, ancora con i suoi tasti.
local function keys(x, y, n, ang, seed)
  local c, sn = cos(ang), sin(ang)
  for i = -8, n * 8 + 8 do for j = -4, 26 do
    local q, k = i / 2 - n * 2, j / 2 - 5
    local xx, yy = x + q * c - k * sn, y + q * sn + k * c
    local key = floor(i / 8)
    if i < 0 or i >= n * 8 or j < 0 or j > 21 then s(xx, yy, WOOD, j < 0 and 0.6 or 0.34, 0.3)
    elseif hash(key, seed) < 0.22 then s(xx, yy, IRON, 0.05)
    elseif i % 8 < 1 then s(xx, yy, IRON, 0.1)
    elseif j < 12 and (key % 7 ~= 2 and key % 7 ~= 6) and i % 8 > 4 then s(xx, yy, IRON, 0.4)
    else s(xx, yy, IVORY, 0.52 + (j > 19 and -0.16 or 0) - hash(key, seed, 2) * 0.12, 0.25) end
  end end
end
keys(128, 226, 13, 0.1, 4) keys(346, 224, 10, -0.22, 5)
-- Tasti sparsi, d'avorio e neri: appartenevano a chi lo suonava.
for i = 0, 26 do
  local side = i % 2 == 0
  local x = side and X0 + 6 + hash(i, 1) * 90 or X1 - 96 + hash(i, 1) * 90
  local y = 84 + hash(i, 2) * 160
  local a = hash(i, 3) * PI
  plank(x, y, 11, 3, a, i, i % 4 == 0 and IRON or IVORY, i % 4 == 0 and 0.44 or 0.5)
end
-- Lische di cuoio, brandelli del mantice.
for i = 0, 13 do local x, y = 40 + hash(i, 5) * 400, 100 + hash(i, 6) * 140 for q = 0, 5 do s(x + q, y + sin(q) * 1.4, HIDE, 0.44 - q * 0.04) end end

-- ─── Pareti ──────────────────────────────────────────────────────────────

local function board(x, y, w, h, v, vertical, seed)
  for j = 0, h - 1 do for i = 0, w - 1 do
    local a, b = vertical and i or j, vertical and j or i
    local l = v + (hash(a, b // 11, seed) - 0.5) * 0.16
    if a % 9 == 8 then l = 0.06 elseif a % 9 == 0 then l = l + 0.16 end
    s(x + i, y + j, WOOD, l, 0.3)
  end end
end
board(0, 0, W, Y0, 0.24, true, 1)
board(0, Y0, X0, H - Y0, 0.26, false, 2) board(X1, Y0, W - X1, H - Y0, 0.22, false, 3) board(0, Y1, W, H - Y1, 0.28, true, 4)
-- Montanti di ferro e travi spezzate.
for _, x in ipairs { 4, 470 } do for y = Y0, H - 1 do for i = 0, 3 do s(x + i, y, IRON, 0.6 - i * 0.14, 0.2) end if y % 24 == 0 then px(x + 1, y, "#b4924c") end end end
for x = X0, X1 - 1 do s(x, Y0 - 1, WOOD, 0.12) s(x, Y1, WOOD, 0.8, 0.2) s(x, Y1 + 1, WOOD, 0.5, 0.2) end
for y = Y0, Y1 do s(X0 - 1, y, WOOD, 0.66, 0.2) s(X1, y, WOOD, 0.1, 0.2) end
-- La nicchia dietro il mantice.
for y = 0, 60 do for x = 150, 330 do if x > 154 and x < 326 and y < 56 then px(x, y, "#05060e", 0.8) elseif y < 58 then s(x, y, WOOD, 0.5 - (x > 240 and 0.2 or 0), 0.3) end end end

-- Le otto canne in parete: bocche che guardano in giù.
local function pipe(x, open)
  local top = -2
  for y = top, 29 do for i = -7, 7 do
    local q = (i + 0.5) / 7.5
    local v = 0.1 + 0.62 * max(0, 1 - (q + 0.35) ^ 2) + (y > 24 and 0.08 or 0)
    local r = open and BRASS or (hash(x, i // 3, y // 7) > 0.74 and VERD or BRASS)
    if not open then v = v * 0.62 end
    if y == 8 or y == 9 or y == 23 then r, v = GOLD, v * 0.9 end
    if y > 12 and y < 21 and abs(i) < 4 - abs(y - 17) * 0.4 then
      if open then r, v = FIRE, 0.95 - abs(i) * 0.12 - abs(y - 17) * 0.05 else r, v = IRON, 0.06 end
    end
    if y == 29 then v = v + 0.24 end
    s(x + i, y, r, v, 0.3)
  end end
  -- Tappo di cuoio, o la gola accesa.
  for y = 27, 32 do for i = -6, 6 do local d = (i / 6.5) ^ 2 + ((y - 29.5) / 3) ^ 2 if d < 1 then
    if open then s(x + i, y, FIRE, 1 - d * 0.5, 0.2) else s(x + i, y, HIDE, 0.46 - i * 0.02 - (y - 27) * 0.04, 0.3) end
  end end end
  if not open then px(x - 2, 29, "#e6ae78") px(x + 2, 30, "#e6ae78") end
end
for _, x in ipairs(PIPES) do pipe(x, false) end

-- Toppe sulle pareti di lato: qui il cuoio cederà.
local function patch(side, y, open)
  local x0 = side == "l" and 1 or X1
  for j = -13, 13 do for i = 0, 15 do
    local d = ((i - 7.5) / 8) ^ 2 + (j / 13.5) ^ 2
    local rag = 1 + (hash(floor(math.atan(j, i - 7.5) * 4), y) - 0.5) * 0.3
    if d < rag then
      local v = 0.5 - i * 0.012 - abs(j) * 0.012 + (hash(i // 3, j // 2, y) - 0.5) * 0.08
      if open and d < 0.6 * rag then
        if (i + 2) % 6 < 2 then s(x0 + i, y + j, WOOD, 0.3) else s(x0 + i, y + j, IRON, 0.05) end
      else s(x0 + i, y + j, HIDE, v + (open and d < 0.75 * rag and 0.26 or 0), 0.3) end
    end
  end end
  if not open then
    for j = -10, 10, 4 do px(x0 + 6, y + j, "#e6ae78") px(x0 + 7, y + j + 1, "#fbe2b8") px(x0 + 8, y + j, "#e6ae78") end
    for j = -10, 10 do px(x0 + 7, y + j, "#2a1418", 0.7) end
  end
end
for _, r in ipairs(RIPS) do patch(r[1], r[2], false) end
-- Ombra delle pareti sul pavimento.
for i = 0, 8 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.5 * (1 - i / 9)) end end
for i = 0, 3 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 4)) px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 4)) end end
for _, x in ipairs(PIPES) do pipe(x, false) end
img:saveAs(ENV .. "boss_ventilabro.png")

local lit = Image(img)
cur = lit
for _, x in ipairs(PIPES) do pipe(x, true) end
for _, r in ipairs(RIPS) do patch(r[1], r[2], true) end
lit:saveAs(ENV .. "boss_ventilabro_lit.png")
return "organo crollato"
