-- Il pozzo dei pesi, stanza del Contrappeso (docs/plan/boss-redesign.md §20). In Aseprite: dofile di questo file.
-- Esce: godot/assets/env/boss_contrappeso.png      fondale 480×270: assi scure con la bilancia intarsiata, il quadrante dell'ago in alto
--       godot/assets/anim/contrappeso_pillar.png   40×64 ×2: un pilastro della stessa pietra sua, intero e scheggiato (piede a 20, 54)
-- Pareti e muri sono i pezzi del livello (campanile_walls.png, campanile_tiles.png): va rifatta dopo campanile_env.lua.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin, sqrt = K.hash, math.floor, math.max, math.min, math.abs, math.sin, math.sqrt
local DECK = K.ramp { "#0b0b0e", "#131216", "#1b191c", "#252122", "#312b29", "#40372f", "#54483b" }
local PALEW = K.ramp { "#1a1412", "#33271f", "#4d3a2c", "#684f3a", "#85684a", "#a5845c", "#c8a878" }
local ROCK = K.ramp { "#0f0e12", "#232126", "#3c393b", "#5a5652", "#7d786f", "#a39c8c", "#cdc5b0", "#f2ead2" }
local IRON = K.ramp { "#0a0c12", "#181c24", "#2c333c", "#48525c", "#6c7880", "#9aa6aa", "#d4dcd8" }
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

-- L'intarsio: 0 niente, 1 legno chiaro, 2 filo di ferro. Asta, perno, due piatti attorno ai pilastri di lato, le tre funi di ogni piatto.
local function inlay(x, y)
  local dx, dy = abs(x + 0.5 - CX), y + 0.5 - CY
  local r = sqrt(dx * dx + dy * dy)
  if r < 21 then return (r > 19 or r > 5 and r < 6.5) and 2 or 1, r end
  -- L'asta si assottiglia verso i piatti.
  local w = 5.5 - dx * 0.022
  if dx < 84 and abs(dy) < w then return abs(dy) > w - 1 and 2 or 1, dx end
  -- L'ago, su e giù dal perno.
  if dx < 3.2 - (abs(dy) - 21) * 0.09 and abs(dy) < 40 then return 1, dx end
  -- I piatti.
  local px0 = dx - 120
  local q = sqrt(px0 * px0 + dy * dy)
  if q < 40 and q > 34 then return (q > 39 or q < 35) and 2 or 1, q end
  if q < 34 and q > 26 and q < 27 then return 2, q end
end

-- Assi in piedi, larghe 12 px.
for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
  local r = (x - X0) // 12
  local j = (x - X0) % 12
  local len = 62 + floor(hash(r, 1) * 5) * 11
  local u = y - Y0 + floor(hash(r, 2) * len)
  local b, i = u // len, u % len
  local v = 0.47 + (hash(r, b, 3) - 0.5) * 0.28 + (hash(floor(y / 13), r * 5 + j // 2, 4) - 0.5) * 0.08
  if j == 0 then v = v + 0.1 elseif j == 11 then v = 0.05 end
  if i == 0 then v = 0.06 elseif i == 1 then v = v + 0.12 end
  if (i == 5 or i == len - 5) and (j == 3 or j == 8) then v = 0.86 end
  if hash(r, floor(y / 30) + b * 7, 6) > 0.6 and j == 3 + floor(hash(r, floor(y / 30), 7) * 5) and i > 3 then v = v - 0.12 end
  local k = inlay(x, y)
  if k == 1 then
    -- Legno chiaro, consumato: qualche tassello manca.
    if hash(x // 9, y // 7, 21) > 0.93 then s(x, y, DECK, 0.12) else s(x, y, PALEW, 0.5 + (hash(x // 7, y // 3, 5) - 0.5) * 0.22 + (inlay(x, y - 1) ~= 1 and -0.2 or 0) + (j == 11 and -0.14 or 0)) end
  elseif k == 2 then s(x, y, IRON, 0.42 + (hash(x // 3, y // 3, 8) - 0.5) * 0.2)
  else s(x, y, DECK, v) end
end end
-- Il perno: una borchia di ferro.
for y = CY - 5, CY + 5 do for x = CX - 5, CX + 5 do
  local d = ((x + 0.5 - CX) / 5) ^ 2 + ((y + 0.5 - CY) / 5) ^ 2
  if d < 1 then s(x, y, IRON, 0.72 - (x - CX + y - CY) * 0.05) end
end end
-- I segni di dove i pesi sono caduti in cent'anni: ammaccature tonde.
for i = 0, 15 do
  local x, y, r = 40 + hash(i, 3) * 400, 40 + hash(i, 5) * 196, 5 + hash(i, 7) * 4
  if not inlay(floor(x), floor(y)) then
    for a = 0, 47 do local t = a / 48 * 6.283 px(x + math.cos(t) * r, y + sin(t) * r * 0.8, sin(t) < 0 and "#000000" or "#54483b", 0.42) end
    for j = -r, r do for k = -r, r do if (k / r) ^ 2 + (j / r / 0.8) ^ 2 < 1 then px(x + k, y + j, "#000000", 0.16) end end end
  end
end
for _, q in ipairs { { 37, 24, 232 }, { 40, 40, 236 }, { 38, 436, 230 }, { 41, 418, 236 } } do piece(tiles, q[1], 16, 16, q[2], q[3]) end
-- Ombre dei muri.
for i = 0, 13 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.6 * (1 - i / 14)) end end
for i = 0, 4 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 5)) px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 5)) end end
for y = 0, H - 1, 16 do local k = (y // 16) % 3 == 1 and 23 or 22 piece(tiles, k, 16, 16, 0, y) piece(tiles, k, 16, 16, X1, y, true) end
for x = X0, X1 - 1, 16 do piece(tiles, ((x - X0) // 16) % 4 == 2 and 25 or 24, 16, 16, x, Y1) end
-- Parete: mattoni e corde tagliate, un lume, e il quadrante al centro. I pesi appesi li disegna la vista.
for i, k in ipairs { 4, 15, 5, 7, 4, 5, 4, 4, 4, 5, 4, 5, 15, 4 } do piece(walls, k, 32, 22, X0 + (i - 1) * 32, 0) end
-- La trave delle carrucole.
for x = X0, X1 - 1 do if x < 204 or x > 275 then for j = 0, 4 do s(x, j, PALEW, 0.5 - j * 0.08 + (j == 0 and 0.2 or 0)) end px(x, 5, "#080a14") px(x, 6, "#080a14", 0.5) end end
-- Quadrante: mezzaluna di pietra coi segni.
for y = 0, 46 do for x = CX - 35, CX + 34 do
  local dx, dy = x + 0.5 - CX, max(0, y + 0.5 - 12)
  local d = sqrt(dx * dx + dy * dy)
  if d < 34.5 then
    if d > 33 then px(x, y, "#080a14")
    elseif d > 29 then s(x, y, IRON, 0.62 - dx * 0.008 - (d > 32 and 0.24 or 0))
    else
      local v = 0.6 - d * 0.006 + (hash(x // 3, y // 3, 6) - 0.5) * 0.1
      s(x, y, ROCK, v)
    end
  end
end end
for i = 0, 8 do
  local a = math.pi * (0.1 + 0.8 * i / 8)
  for r = i % 4 == 0 and 21 or 24, 27 do px(CX + math.cos(a) * r, 12 + sin(a) * r, "#232126") if i == 4 then px(CX - 1 + math.cos(a) * r, 12 + sin(a) * r, "#232126") end end
end
cur:saveAs(ENV .. "boss_contrappeso.png")

-- ─── Il pilastro ────────────────────────────────────────────────────────

local out = Image(80, 64, ColorMode.RGB)
for n = 0, 1 do
  local g = K.canvas(40, 64, { ox = 20, oy = 54, amp = 0.32, rim = "#7f93a0" })
  local function grain(x, y) return (hash(floor(x / 2), floor(y / 2), n + 4) - 0.5) * 0.12 + (hash(floor(x / 5), floor(y / 4), n) - 0.5) * 0.1 end
  g.plate(-13, -3, 26, 9, ROCK, 0.4, grain)
  g.plate(-13, -6, 26, 3, ROCK, 0.66, grain)
  g.plate(-10, -32, 20, 26, ROCK, 0.46, function(x, y, i, j)
    -- Le tacche dei pesi passati di qui.
    if j > 3 and j < 15 and i > 3 and i < 16 then
      local q, w = (j - 4) // 6, (i - 4) % 2
      if (j - 4) % 6 < 4 and w == 0 and (q < 1 or i < 13) then return -0.3 end
    end
    if n == 1 and i > 14 - j * 0.5 and j < 9 and i > 12 then return -0.22 end
    return grain(x, y) - 0.1 * i / 20
  end)
  g.plate(-11, -14, 22, 4, IRON, 0.5, function(_, _, i) return i % 6 == 3 and 0.3 or 0 end)
  g.plate(-13, -34, 26, 4, ROCK, 0.5, grain)
  g.plate(-13, -39, 26, 5, ROCK, 0.74, grain)
  out:drawImage(g.image(), Point(n * 40, 0))
end
out:saveAs(ROOT .. "godot/assets/anim/contrappeso_pillar.png")
return "pozzo dei pesi"
