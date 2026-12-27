-- La piazza dipinta, stanza dello Scampanio (docs/plan/boss-redesign.md §23). In Aseprite: dofile di questo file.
-- Esce: godot/assets/env/boss_scampanio.png   fondale 480×270: la festa affrescata sulla volta, cinque corsie di lastre, e al centro
--       il posto vuoto della banda. Luminarie, corde e bandierine le disegna la vista.
-- Pareti e muri sono i pezzi del livello (campanile_walls.png, campanile_tiles.png): va rifatta dopo campanile_env.lua.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin, cos, sqrt, PI = K.hash, math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.sqrt, math.pi
local STONE = { K.ramp { "#0e0c0e", "#1a1716", "#28221f", "#38302a", "#4a4036", "#5e5244", "#766854" },
  K.ramp { "#0c0c0f", "#17171a", "#232325", "#323130", "#43403c", "#565048", "#6e6658" } }
local PALE = K.ramp { "#1a1714", "#2c2720", "#40392e", "#564c3c", "#6e614c", "#88785e", "#a49272" }
local BRASS = K.ramp { "#1c1410", "#38281a", "#5e4422", "#86642e", "#ae8844", "#d4b070", "#f4dca0" }
local CLOTH = { "#7a3c2c", "#8a5c28", "#86743a", "#3e5c4a", "#8a8068", "#4a4c58", "#5c3a30" }
local pc = app.pixelColor
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
local CX, CY = 240, 138
local LANE = (X1 - X0) / 5
local tiles, walls = Image { fromFile = ENV .. "campanile_tiles.png" }, Image { fromFile = ENV .. "campanile_walls.png" }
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
local function s(x, y, r, v, amp) px(x, y, K.shade(r, max(0, min(1, v)), floor(x), floor(y), amp or 0.3)) end
local function piece(img, k, w, h, x, y, flip)
  for j = 0, h - 1 do for i = 0, w - 1 do
    local c = img:getPixel(k * w + (flip and w - 1 - i or i), j)
    if pc.rgbaA(c) > 0 and x + i < W and y + j < H then cur:drawPixel(x + i, y + j, c) end
  end end
end
local function cloud(x, y, n)
  local x0, y0 = floor(x), floor(y)
  local a, b = K.smooth(0, 1, x - x0), K.smooth(0, 1, y - y0)
  local t = K.lerp(hash(x0, y0, n), hash(x0 + 1, y0, n), a)
  return K.lerp(t, K.lerp(hash(x0, y0 + 1, n), hash(x0 + 1, y0 + 1, n), a), b)
end
-- Quanto resta dell'affresco in un punto: l'intonaco è caduto a chiazze.
local function kept(x, y) return K.smooth(0.34, 0.5, cloud(x / 26, y / 18, 11) * 0.7 + cloud(x / 8, y / 6, 12) * 0.3) end
local function paint(x, y, c, a)
  if x <= X0 or x >= X1 or y <= Y0 or y >= Y1 then return end
  px(x, y, c, a * kept(x, y) * (0.82 + hash(floor(x), floor(y), 13) * 0.18))
end

-- Lastre: ogni corsia ha le sue, con le file sfalsate; fra l'una e l'altra una guida d'ottone consumata.
for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
  local l = min(4, floor((x - X0) / LANE))
  local u = x - X0 - l * LANE
  local fog = (cloud(x / 24, y / 16, 1) - 0.5) * 0.18 + (cloud(x / 7, y / 5, 2) - 0.5) * 0.07
  local row = floor((y - Y0 + l * 9) / 19)
  local col = floor((u + (row % 2) * 15) / 30)
  local v = 0.42 + fog + (hash(row, col + l * 7, 5) - 0.5) * 0.1
  local fy, fx = (y - Y0 + l * 9) % 19, (u + (row % 2) * 15) % 30
  if fy < 1 or fx < 1 then v = 0.14 elseif fy < 2 or fx < 2 then v = v + 0.08 elseif fy > 17.9 or fx > 28.9 then v = v - 0.08 end
  local edge = min(u, LANE - u)
  if edge < 3 then v = 0.3 + fog end
  s(x, y, STONE[l % 2 + 1], v)
  if l > 0 and u < 2 and hash(0, floor(y / 3), l) > 0.18 then s(x, y, BRASS, 0.42 + hash(floor(y / 3), l, 3) * 0.16) end
  if hash(x, y, 31) > 0.9975 then px(x, y, "#8a8274", 0.3) end
end end

-- Il posto della banda, vuoto: un tondo chiaro bordato d'ottone, con le orme dei piedi e dei leggii.
for y = -38, 38 do for x = -72, 72 do
  local r = sqrt((x / 70) ^ 2 + (y / 36) ^ 2)
  if r < 1 then
    local v = 0.46 + (cloud((x + 90) / 14, (y + 50) / 9, 21) - 0.5) * 0.16 + (r > 0.93 and -0.12 or 0)
    s(CX + x, CY + y, PALE, v)
    local a = math.atan(y / 36, x / 70)
    if abs(r - 0.96) < 0.018 or abs(r - 0.8) < 0.01 then s(CX + x, CY + y, BRASS, 0.5 + (hash(floor(a * 20), 3, 4) - 0.5) * 0.3) end
  end
end end
for i = 0, 10 do
  local a = i / 11 * 2 * PI + 0.2
  local x, y = CX + cos(a) * 44, CY + sin(a) * 22
  for q = -1, 1, 2 do for t = 0, 3 do px(x + q * 2, y + t, "#241d16", 0.5) px(x + q * 2 + 1, y + t, "#241d16", 0.35) end end
  -- Le tre punte di un leggio.
  local lx, ly = CX + cos(a) * 27, CY + sin(a) * 13
  px(lx, ly, "#241d16", 0.55) px(lx - 2, ly + 2, "#241d16", 0.45) px(lx + 2, ly + 2, "#241d16", 0.45)
end

-- La gente della festa: figurine dipinte in cerchio, tutte girate verso il posto vuoto. Più lontane, più piccole.
local function person(x, y, k, seed)
  local toward = CX - x > 0 and 1 or -1
  local coat = CLOTH[floor(hash(seed, 1, 6) * 7) + 1]
  local lower = CLOTH[floor(hash(seed, 2, 6) * 7) + 1]
  local skirt = hash(seed, 3, 6) > 0.5
  local h = floor((15 + hash(seed, 4, 6) * 4) * k)
  local up = hash(seed, 5, 6) > 0.72
  local al = 0.62
  for t = 0, h do
    local v = t / h
    local w = v < 0.24 and 1.6 or v < 0.34 and 1.1 or v < 0.62 and 2.6 or (skirt and 2.4 + (v - 0.62) * 6 or 2)
    w = w * k
    local c = v < 0.24 and "#8c6a50" or v < 0.62 and coat or lower
    for u = -w, w do
      if not (not skirt and v > 0.7 and abs(u) < 0.6) then paint(x + u, y - h + t, c, al * (u * -1 > w * 0.3 and 1 or 0.82)) end
    end
    paint(x + w + 1, y - h + t, "#120e10", 0.4) paint(x - w - 1, y - h + t, "#120e10", 0.4)
  end
  -- Capelli o cappello, e un braccio alzato verso la musica.
  for u = -2, 1 do paint(x + u * k, y - h - 1, hash(seed, 6, 6) > 0.6 and "#8a8068" or "#2c201c", al) end
  if up then for t = 0, 6 * k do paint(x + toward * (2 * k + t * 0.6), y - h * 0.66 - t, coat, al) end end
end
local list = {}
for ring = 0, 1 do
  local n = 26 + ring * 8
  for i = 0, n - 1 do
    local a = i / n * 2 * PI + ring * 0.12 + (hash(i, ring, 7) - 0.5) * 0.12
    local rr = 1 + ring * 0.42 + hash(i, ring, 8) * 0.12
    local x, y = CX + cos(a) * 112 * rr, CY + 8 + sin(a) * 62 * rr
    if hash(i, ring, 9) > 0.14 and y < 246 and y > 44 then list[#list + 1] = { x, y, 0.95 + sin(a) * 0.15 + ring * 0.05, i + ring * 50 } end
  end
end
table.sort(list, function(a, b) return a[2] < b[2] end)
for _, q in ipairs(list) do person(q[1], q[2], q[3], q[4]) end

-- Tavoli imbanditi agli angoli, con le tovaglie.
for _, t in ipairs { { 58, 66 }, { 422, 66 }, { 56, 176 }, { 424, 176 } } do
  for y = -7, 9 do for x = -26, 26 do
    local fold = y > 1 and sin(x * 0.7) * 0.5 or 0
    if y < 8 + fold then paint(t[1] + x, t[2] + y, y <= 1 and "#7c7260" or (floor((x + 30) / 4) % 2 == 0 and "#6e3a2c" or "#6a6250"), 0.66) end
    if y == 2 or abs(x) == 26 then paint(t[1] + x, t[2] + y, "#120e10", 0.4) end
  end end
  for i = 0, 5 do
    local x, y = t[1] - 20 + i * 8, t[2] - 5 + (i % 2) * 3
    for v = -1, 1 do for u = -2, 2 do if u * u / 5 + v * v < 1.1 then paint(x + u, y + v, "#a49272", 0.7) end end end
    paint(x, y - 1, CLOTH[i % 4 + 1], 0.8)
    if i % 3 == 1 then for q = 0, 4 do paint(x + 4, y - q, "#3e5c4a", 0.8) end end
  end
end
-- Festoni dipinti che dal cerchio vanno agli angoli, con le bandierine.
for _, f in ipairs { { 176, 112, 30, 34 }, { 304, 112, 450, 34 }, { 176, 166, 30, 240 }, { 304, 166, 450, 240 } } do
  for t = 0, 1, 0.004 do
    local x, y = K.lerp(f[1], f[3], t), K.lerp(f[2], f[4], t) + sin(t * PI) * 14
    paint(x, y, "#8a7a5c", 0.6)
    local i = floor(t * 14)
    local q = t * 14 - i
    if q > 0.2 and q < 0.8 then for d = 1, 5 * (1 - abs(q - 0.5) * 3) do paint(x, y + d, CLOTH[i % 5 + 1], 0.7) end end
  end
end
-- I numeri delle corsie, intarsiati in ottone sotto le corde.
local DIGIT = { { "..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###." }, { ".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####" }, { "####.", "....#", "....#", ".###.", "....#", "....#", "####." },
  { "#..#.", "#..#.", "#..#.", "#####", "...#.", "...#.", "...#." }, { "#####", "#....", "####.", "....#", "....#", "#...#", ".###." } }
for i = 1, 5 do
  local x0, y0 = floor(X0 + (i - 0.5) * LANE), 226
  for y = -4, 18 do for x = -13, 13 do
    local r = (x / 12.5) ^ 2 + ((y - 7) / 10.5) ^ 2
    if r < 1 then s(x0 + x, y0 + y, PALE, 0.34 + (hash(x // 3, y // 2, i) - 0.5) * 0.1) if r > 0.84 then s(x0 + x, y0 + y, BRASS, 0.52 - y * 0.012) end end
  end end
  for r, row in ipairs(DIGIT[i]) do for c = 1, 5 do if row:sub(c, c) == "#" then
    for a = 0, 1 do for b = 0, 1 do s(x0 - 6 + (c - 1) * 2 + a + 1, y0 - 1 + (r - 1) * 2 + b + 1, BRASS, 0.92 - (a + b) * 0.1) end end
  end end end
  -- La pietra consumata sotto la corda: ci sono stati in tanti.
  for y = -6, 6 do for x = -14, 14 do local r = (x / 14) ^ 2 + (y / 6.5) ^ 2 if r < 1 then px(x0 + x, 206 + y, r > 0.8 and "#0c0a0a" or "#a49272", r > 0.8 and 0.35 or 0.13 * (1 - r)) end end end
end
-- Crepe e intonaco caduto.
for i = 0, 7 do
  local x, y, a = 40 + hash(i, 1, 41) * 400, 40 + hash(i, 2, 41) * 200, hash(i, 3, 41) * 6.28
  for t = 0, 22 + floor(hash(i, 4, 41) * 28) do
    a = a + (hash(i, t, 42) - 0.5) * 0.9
    x, y = x + cos(a), y + sin(a) * 0.7
    if x > X0 and x < X1 and y > Y0 and y < Y1 then px(x, y, "#050609", 0.65) px(x, y + 1, "#7a7264", 0.15) end
  end
end
for i = 0, 13 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.6 * (1 - i / 14)) end end
for i = 0, 4 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 5)) px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 5)) end end
for y = 0, H - 1, 16 do local k = (y // 16) % 3 == 1 and 23 or 22 piece(tiles, k, 16, 16, 0, y) piece(tiles, k, 16, 16, X1, y, true) end
for x = X0, X1 - 1, 16 do piece(tiles, ((x - X0) // 16) % 4 == 2 and 25 or 24, 16, 16, x, Y1) end
for i, k in ipairs { 4, 5, 4, 15, 5, 4, 4, 4, 4, 4, 5, 4, 4, 15 } do piece(walls, k, 32, 22, X0 + (i - 1) * 32, 0) end
cur:saveAs(ENV .. "boss_scampanio.png")
return "piazza dello Scampanio"
