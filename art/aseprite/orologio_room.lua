-- Il quadrante, stanza dell'Orologio Rovescio (docs/plan/boss-redesign.md §22). In Aseprite: dofile di questo file.
-- Esce: godot/assets/env/boss_orologio.png   fondale 480×270: il soffitto affrescato è diventato un quadrante; senza le ore, che
--       disegna la vista perché si cancellano, si spostano e alla fine si girano.
-- Pareti e muri sono i pezzi del livello (campanile_walls.png, campanile_tiles.png): va rifatta dopo campanile_env.lua.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin, cos, sqrt, PI = K.hash, math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.sqrt, math.pi
local STONE = K.ramp { "#0c0c10", "#16161a", "#222124", "#302d2e", "#403b3a", "#544d48", "#6e655c" }
local NIGHT = K.ramp { "#090b12", "#0f131d", "#171d2a", "#202938", "#2d3848", "#3f4c5c", "#5a6876" }
local BAND = K.ramp { "#100d0f", "#1e1817", "#30261f", "#46382b", "#60503c", "#7e6c50", "#a08c68" }
local BRASS = K.ramp { "#1c1410", "#38281a", "#5e4422", "#86642e", "#ae8844", "#d4b070", "#f4dca0" }
local pc = app.pixelColor
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
local CX, CY = 240, 138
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

for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
  local dx, dy = (x - CX + 0.5) / 150, (y - CY + 0.5) / 78
  local r = sqrt(dx * dx + dy * dy)
  local a = math.atan(dy, dx)
  local fog = (cloud(x / 22, y / 14, 1) - 0.5) * 0.16 + (cloud(x / 7, y / 5, 2) - 0.5) * 0.07
  if r < 0.8 then
    -- Il cielo dipinto della volta: blu spento, con le stelle dorate del livello.
    s(x, y, NIGHT, 0.42 + fog - (r < 0.18 and 0 or 0) + max(0, 0.4 - r) * 0.12)
  elseif r < 1.2 then
    -- La fascia delle ore, in pietra chiara, divisa in dodici.
    local seg = abs(K.wrap((a + PI / 12) * 12) / 12) * r * 110
    local v = 0.42 + fog
    if r < 0.815 or r > 1.185 then v = v + 0.16 elseif r < 0.835 or r > 1.165 then v = v - 0.2 end
    s(x, y, BAND, v)
  else
    -- Fuori, le lastre a raggiera.
    local n = 24
    local seam = abs(K.wrap(a * n) / n) * r * 105
    local ring = abs(r - 1.62) * 95
    local v = 0.4 + fog + (hash(floor((a + PI) / (2 * PI) * n + 0.5) % n, r > 1.62 and 1 or 0, 5) - 0.5) * 0.12
    if seam < 0.7 or ring < 0.7 then v = 0.1 elseif seam < 1.6 then v = v + 0.09 end
    s(x, y, STONE, v)
  end
  if hash(x, y, 31) > 0.9975 then px(x, y, "#8a8274", 0.3) end
end end
-- Sessanta tacche d'ottone sul bordo interno; ogni cinque, più lunghe.
for i = 0, 59 do
  local a = i / 60 * 2 * PI
  local big = i % 5 == 0
  for t = 0, big and 8 or 3 do for q = 0, big and 1 or 0 do
    local k = 0.8 - t * 0.0085
    s(CX + cos(a) * 150 * k + q, CY + sin(a) * 78 * k, BRASS, big and 0.6 or 0.42)
  end end
end
-- La raggiera: dodici filetti sottili dal perno alla fascia, consumati.
for i = 0, 11 do
  local a = i / 12 * 2 * PI + PI / 12
  for t = 0.2, 0.78, 0.003 do
    local x, y = CX + cos(a) * 150 * t, CY + sin(a) * 78 * t
    if hash(floor(t * 60), i, 8) > 0.2 then px(x, y, "#3c4a5c", 0.8) end
  end
end
-- Stelle.
for i = 0, 46 do
  local a, r = hash(i, 1, 21) * 2 * PI, 0.22 + 0.5 * sqrt(hash(i, 2, 21))
  local x, y = floor(CX + cos(a) * 150 * r), floor(CY + sin(a) * 78 * r)
  local big = i % 5 == 0
  px(x, y, "#a88c50", big and 0.9 or 0.6)
  if big then for _, d in ipairs { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do px(x + d[1], y + d[2], "#8a7244", 0.65) end end
end
-- Il mozzo: due ghiere d'ottone e il perno incassato.
for y = -14, 14 do for x = -22, 22 do
  local r = sqrt((x / 1.45) ^ 2 + (y / 0.95) ^ 2)
  if r < 14.4 then px(CX + x, CY + y, "#080a14") end
  if r < 13.4 then s(CX + x, CY + y, BRASS, r > 11 and 0.6 - (x + y * 1.6) * 0.014 or r > 9.6 and 0.12 or 0.4 - (x + y) * 0.012 + (hash(x // 3, y, 4) - 0.5) * 0.1) end
  if r < 4 then s(CX + x, CY + y, STONE, 0.14) end
end end
-- Crepe e intonaco caduto.
for i = 0, 7 do
  local x, y, a = 40 + hash(i, 1, 41) * 400, 40 + hash(i, 2, 41) * 200, hash(i, 3, 41) * 6.28
  for t = 0, 26 + floor(hash(i, 4, 41) * 30) do
    a = a + (hash(i, t, 42) - 0.5) * 0.9
    x, y = x + cos(a), y + sin(a) * 0.7
    if x > X0 and x < X1 and y > Y0 and y < Y1 then px(x, y, "#050609", 0.7) px(x, y + 1, "#7a7264", 0.16) end
  end
end
-- Ombre dei muri, e i muri.
for i = 0, 13 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.6 * (1 - i / 14)) end end
for i = 0, 4 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 5)) px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 5)) end end
for y = 0, H - 1, 16 do local k = (y // 16) % 3 == 1 and 23 or 22 piece(tiles, k, 16, 16, 0, y) piece(tiles, k, 16, 16, X1, y, true) end
for x = X0, X1 - 1, 16 do piece(tiles, ((x - X0) // 16) % 4 == 2 and 25 or 24, 16, 16, x, Y1) end
for i, k in ipairs { 4, 5, 4, 15, 5, 4, 4, 4, 4, 4, 5, 4, 4, 15 } do piece(walls, k, 32, 22, X0 + (i - 1) * 32, 0) end
cur:saveAs(ENV .. "boss_orologio.png")
return "stanza dell'Orologio"
