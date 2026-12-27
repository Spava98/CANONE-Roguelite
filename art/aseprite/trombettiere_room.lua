-- La torretta del segnale, stanza del Trombettiere (docs/plan/boss-redesign.md §10). In Aseprite: dofile, dopo canneto_env.lua
-- (riusa le sue piastrelle). Un terrazzo in cima alla fonderia: merli tutt'intorno, oltre c'è il vuoto col bagliore dei forni.
-- Esce: godot/assets/env/boss_trombettiere.png      fondale 480×270
--       godot/assets/env/boss_trombettiere_lit.png  solo la riga ALT, accesa

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin, cos, PI = K.hash, math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.pi
local SOOT = K.ramp { "#080a10", "#0c0e14", "#12141c", "#1a1c28", "#22242f", "#2e303c", "#3c3e4a" }
local BRICK = K.ramp { "#0c0a12", "#1c1620", "#30242c", "#4a3638", "#6a4c44", "#8a6654", "#b08a6c" }
local PAINT = K.ramp { "#1a1c28", "#3a3a40", "#6e685e", "#a89c80", "#d8c49a" }
local BRASS, WINE, IRON, GOLD = K.BRASS, K.WINE, K.BLACK, K.GOLD
local pc = app.pixelColor
local info = json.decode(io.open(ENV .. "canneto_env.json"):read("a"))
local tiles = Image { fromFile = ENV .. "canneto_tiles.png" }
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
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
local function px(x, y, c, a) put(img, x, y, c, a) end
local function s(x, y, r, v, amp) px(x, y, K.shade(r, v, floor(x), floor(y), amp or 0.35)) end

-- ─── Il vuoto oltre il parapetto ─────────────────────────────────────────

for y = 0, H - 1 do for x = 0, W - 1 do
  local v = 0.16 + 0.1 * sin(x * 0.021 + 1) * cos(y * 0.05)
  s(x, y, SOOT, v, 0.3)
end end
for i = 0, 22 do
  -- Bocche dei forni, lontane, in basso.
  local side = i % 4
  local x = side == 0 and hash(i, 1) * 14 or side == 1 and X1 + 2 + hash(i, 1) * 13 or hash(i, 1) * W
  local y = side < 2 and hash(i, 2) * H or side == 2 and hash(i, 2) * 12 or Y1 + 5 + hash(i, 2) * 9
  local r = 5 + hash(i, 3) * 6
  for yy = floor(y - r), floor(y + r) do for xx = floor(x - r), floor(x + r) do
    local d = ((xx - x) / r) ^ 2 + ((yy - y) / r * 1.5) ^ 2
    if d < 1 then px(xx, yy, "#a05420", 0.34 * (1 - d)) end
  end end
  px(x, y, "#ffb040") px(x + 1, y, "#f07830") px(x, y + 1, "#c0402c", 0.6)
end

-- ─── Terrazzo ────────────────────────────────────────────────────────────

local function pick(t, a, b) return t[1 + floor(hash(a, b, 11) * #t)] end
for y = Y0, Y1 - 1, 16 do for x = X0, X1 - 1, 16 do
  local r, name = hash(x, y, 5), "clean"
  if abs(x + 8 - 76) < 20 or r < 0.2 then name = "worn" elseif r < 0.27 then name = "cracked" elseif r > 0.97 then name = "brass" end
  local k = pick(info.tiles[name], x, y) * 16
  for j = 0, min(16, Y1 - y) - 1 do for i = 0, 15 do img:drawPixel(x + i, y + j, tiles:getPixel(k + i, j)) end end
end end
-- La rosa del segnale: due cerchi d'ottone incassati al centro e otto raggi; dice da che parte manda la voce.
local CX, CY = 240, 138
for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
  local dx, dy = x + 0.5 - CX, y + 0.5 - CY
  local d = (dx * dx + dy * dy) ^ 0.5
  local a = math.atan(dy, dx)
  local ray = abs(((a / (PI / 4)) + 8.5) % 1 - 0.5) * (PI / 4) * d
  local on = abs(d - 62) < 1 or abs(d - 57) < 0.6 or abs(d - 20) < 0.8 or (d > 20 and d < 57 and ray < max(0.5, 2.6 * (1 - (d - 20) / 37)))
  if on and hash(x, y, 3) > 0.14 then s(x, y, BRASS, 0.3 + 0.12 * -dy / 62 + (hash(x // 5, y // 5) - 0.5) * 0.2, 0.3)
  elseif d < 62 then px(x, y, "#05060e", 0.13) end
end end

-- ─── Le due righe ────────────────────────────────────────────────────────

local FONT = { P = { "####", "#..#", "####", "#...", "#..." }, A = { ".##.", "#..#", "####", "#..#", "#..#" }, R = { "####", "#..#", "###.", "#..#", "#..#" },
  T = { "####", ".##.", ".##.", ".##.", ".##." }, E = { "####", "#...", "###.", "#...", "####" }, N = { "#..#", "##.#", "#.##", "#..#", "#..#" }, Z = { "####", "..#.", ".#..", "#...", "####" }, L = { "#...", "#...", "#...", "#...", "####" } }
-- worn: quanta vernice è andata via (0–1). fn(x, y, luce).
local function line(x, word, dir, worn, fn)
  for y = Y0 + 8, Y1 - 9 do for i = 0, 3 do
    if hash(x + i, y, 7) > worn and hash((x + i) // 2, y // 5, 9) > worn * 0.8 then fn(x + i, y, 0.62 + (hash(x + i, y) - 0.5) * 0.3) end
  end end
  local n = #word
  local y0 = CY - n * 7
  for k = 1, n do for r, row in ipairs(FONT[word:sub(k, k)]) do for c = 1, 4 do if row:sub(c, c) == "#" then
    for q = 0, 1 do for p = 0, 1 do
      local xx, yy = x + (dir > 0 and 8 or -12) + (c - 1) * 2 + p, y0 + (k - 1) * 14 + (r - 1) * 2 + q
      if hash(xx, yy, 5) > worn then fn(xx, yy, 0.6) end
    end end
  end end end end
end
line(74, "PARTENZA", 1, 0.26, function(x, y, v) s(x, y, PAINT, v, 0.3) end)
line(402, "ALT", -1, 0.72, function(x, y, v) s(x, y, PAINT, v - 0.2, 0.3) end)
-- Passi: strisciate che vanno tutte dalla riga verso destra, e nessuna si ferma.
for i = 0, 60 do
  local x, y, l = 84 + hash(i, 1) * 330, Y0 + 14 + hash(i, 2) * 204, 4 + hash(i, 3) * 9
  for q = 0, floor(l) do px(x + q, y + (q > l / 2 and 1 or 0), "#05060e", 0.4 * (1 - q / l)) end
end

-- ─── Parapetto ───────────────────────────────────────────────────────────

local function brick(x, y, w, h, seed, top)
  for j = 0, h - 1 do for i = 0, w - 1 do
    local row = j // 4
    local seam = j % 4 == 3 or (i + (row % 2) * 4) % 8 == 7
    local v = 0.5 + (hash((x + i + (row % 2) * 4) // 8, row, seed) - 0.5) * 0.22 - j * 0.012
    if j == 0 then v = 0.9 elseif top and j < 3 then v = 0.74 elseif seam then v = 0.16 end
    if i == 0 then v = v + 0.1 elseif i == w - 1 then v = v - 0.16 end
    s(x + i, y + j, BRICK, v, 0.3)
  end end
end
-- In alto: cordolo continuo e merli visti di fronte, col coprimuro d'ottone.
for x = X0, X1 - 1, 32 do brick(x, 2, 20, 12, x, true) for i = 1, 18 do s(x + i, 2, BRASS, 0.7, 0.2) s(x + i, 3, BRASS, 0.34, 0.2) end s(x + 3, 3, GOLD, 0.9, 0) s(x + 16, 3, GOLD, 0.9, 0) end
brick(X0 - 6, 13, X1 - X0 + 12, 9, 77)
-- Di lato e in basso: la cresta del muro vista dall'alto, coi merli che sporgono.
for y = 13, H - 1 do for _, sd in ipairs { 0, 1 } do
  local merlon = (y - 13) % 32 < 20
  for i = 0, merlon and 11 or 6 do
    local x = sd == 0 and X0 - 1 - i or X1 + i
    local v = (i == 0 and 0.3 or 0.56) - (i > 6 and 0.06 or 0) + (hash(i // 4, y // 7, sd) - 0.5) * 0.2
    if y % 7 == 0 then v = 0.18 end
    if merlon and ((y - 13) % 32 == 0) then v = 0.86 elseif merlon and (y - 13) % 32 == 19 then v = 0.1 end
    s(x, y, BRICK, v, 0.3)
  end
end end
for x = X0 - 7, X1 + 6 do
  local merlon = (x - X0) % 32 < 20 and x >= X0
  for j = 0, merlon and 11 or 6 do
    local v = (j == 0 and 0.88 or j == 1 and 0.64 or 0.5 - j * 0.02) + (hash(x // 8, j // 4, 4) - 0.5) * 0.2
    if (x + (j // 4) * 4) % 8 == 7 or j % 4 == 3 then v = 0.18 end
    if merlon and (x - X0) % 32 == 19 then v = 0.12 end
    s(x, Y1 + j, BRICK, v, 0.3)
  end
end
-- Ombra del parapetto sul terrazzo.
for i = 0, 7 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.46 * (1 - i / 8)) end end
for i = 0, 3 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.35 * (1 - i / 4)) px(X1 - 1 - i, y, "#000000", 0.35 * (1 - i / 4)) end end

-- ─── Rastrelliera ────────────────────────────────────────────────────────

for x = 198, 281 do for j = 0, 2 do s(x, 6 + j, K.WOOD, ({ 0.8, 0.5, 0.2 })[j + 1], 0.3) end end
for _, x in ipairs { 198, 239, 280 } do for y = 4, 20 do s(x, y, IRON, 0.62, 0.2) s(x + 1, y, IRON, 0.3, 0.2) end end
for i = 0, 6 do
  local x = 204 + i * 12
  s(x, 8, GOLD, 0.9, 0) s(x, 9, GOLD, 0.5, 0)
  -- La quarta manca: solo il chiodo e l'ombra che ha lasciato sul muro.
  for y = 9, 20 do
    local r = y < 15 and 0.5 or 0.5 + (y - 14) * 0.42
    for q = -floor(r + 0.5), floor(r + 0.5) do
      if i == 3 then px(x + q, y, "#0c0a12", 0.45) else s(x + q, y, BRASS, 0.66 - q * 0.16 + (y == 20 and 0.24 or 0), 0.2) end
    end
  end
end
img:saveAs(ENV .. "boss_trombettiere.png")

local lit = Image(W, H, ColorMode.RGB)
line(402, "ALT", -1, 0.04, function(x, y, v) put(lit, x, y, K.shade(K.COLD, 0.62 + v * 0.3, x, y, 0.2)) end)
lit:saveAs(ENV .. "boss_trombettiere_lit.png")
return "torretta del segnale"
