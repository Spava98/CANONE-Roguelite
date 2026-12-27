-- La stanza del rullo, del Carillonista (docs/plan/boss-redesign.md §21). In Aseprite: dofile di questo file.
-- Esce: godot/assets/env/boss_carillonista.png     fondale 480×270: otto lastre di metallo imbullonate su travi, da scure a chiare
--       godot/assets/anim/carillonista_rullo.png   148×22 ×8: il rullo di legno e ottone che gira (i pioli li mette la vista: ogni
--                                                  colonna è la stanza in piccolo, col piolo sulla lastra che suona)
-- Pareti e muri sono i pezzi del livello (campanile_walls.png, campanile_tiles.png): va rifatta dopo campanile_env.lua.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin, cos, sqrt = K.hash, math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.sqrt
local LOW = K.ramp { "#0a0b0f", "#11141a", "#191e25", "#232a32", "#303942", "#414c55", "#5c6970" }
local HIGH = K.ramp { "#0f0f12", "#1b1b1d", "#29292a", "#383836", "#4a4944", "#625f55", "#888270" }
local BEAMW = K.ramp { "#08080c", "#100d10", "#1a1416", "#261d1c", "#352823", "#4a382e" }
local WOOD = K.ramp { "#160e0e", "#2e1c16", "#4c2e20", "#6e442c", "#925e3a", "#b8804e", "#dcac74" }
local BRASS = K.ramp { "#1c1410", "#46301c", "#7c5626", "#b08034", "#dcae50", "#f6d888", "#fff4cc" }
local PALEW = K.ramp { "#1a1412", "#33271f", "#4d3a2c", "#684f3a", "#85684a", "#a5845c", "#c8a878" }
local pc = app.pixelColor
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
local CW, CH = 112, 116
local tiles, walls = Image { fromFile = ENV .. "campanile_tiles.png" }, Image { fromFile = ENV .. "campanile_walls.png" }
local cur = Image(W, H, ColorMode.RGB)
local function px(x, y, c, a)
  x, y = floor(x), floor(y)
  if x < 0 or y < 0 or x >= cur.width or y >= cur.height then return end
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

-- Macchie morbide.
local function cloud(x, y, n)
  local x0, y0 = floor(x), floor(y)
  local a, b = K.smooth(0, 1, x - x0), K.smooth(0, 1, y - y0)
  local t = K.lerp(hash(x0, y0, n), hash(x0 + 1, y0, n), a)
  return K.lerp(t, K.lerp(hash(x0, y0 + 1, n), hash(x0 + 1, y0 + 1, n), a), b)
end

-- Sotto le lastre: travi, nel buio delle fessure.
for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do s(x, y, BEAMW, 0.2 + (hash(x // 9, y // 3, 2) - 0.5) * 0.2) end end
local GAP = 2
for p = 0, 7 do
  local cx, cy = X0 + (p % 4) * CW, Y0 + (p // 4) * CH
  -- Il timbro: la prima è la più scura e fredda, l'ultima la più chiara e calda.
  local tone = (p % 4 + (p // 4) * 0.5) / 3.5
  local ramp = {}
  for i = 1, #LOW do ramp[i] = K.mix(LOW[i], HIGH[i], tone) end
  local w, h = CW - GAP * 2, CH - GAP * 2
  for j = 0, h - 1 do for i = 0, w - 1 do
    local x, y = cx + GAP + i, cy + GAP + j
    local e = min(i, j, w - 1 - i, h - 1 - j)
    local corner = min(i, w - 1 - i) + min(j, h - 1 - j)
    if corner >= 4 then
      -- Metallo battuto: righe di laminazione, macchie, il centro lucidato da cent'anni di colpi.
      local dx, dy = (i - w / 2) / (w / 2), (j - h / 2) / (h / 2)
      local d = sqrt(dx * dx + dy * dy)
      local v = 0.4 + tone * 0.05 + (hash(x // 7, y, p) - 0.5) * 0.06 + (cloud(x / 15, y / 11, p) - 0.5) * 0.2 + max(0, 0.5 - d) * 0.16
      if e == 0 then v = (j == 0 or i == 0) and 0.86 or 0.12
      elseif e == 1 then v = (j == 1 or i == 1) and 0.66 or 0.22
      elseif e == 7 then v = v - 0.17
      elseif e == 8 then v = v + 0.09 end
      -- Inciso al centro: il cerchio dove batte il martelletto, e la tacca della nota (una per lastra).
      local r = sqrt((i - w / 2 + 0.5) ^ 2 + (j - h / 2 + 0.5) ^ 2)
      if r > 17 and r < 18.2 then v = v - 0.16 elseif r >= 18.2 and r < 19.2 then v = v + 0.08 end
      local q = i - floor(w / 2) + 16
      if q >= 0 and q < (p + 1) * 4 and q % 4 < 2 and j > h - 21 and j < h - 14 then v = v - 0.2 end
      if hash(x, y, 31) > 0.997 then v = v + 0.2 end
      s(x, y, ramp, v)
    end
  end end
  -- Graffi e un po' di ruggine ai bordi.
  for k = 0, 6 do
    local ax, ay, a = cx + 14 + hash(p, k, 1) * (CW - 28), cy + 14 + hash(p, k, 2) * (CH - 28), hash(p, k, 3) * 6.28
    for q = 0, 5 + floor(hash(p, k, 4) * 12) do px(ax + cos(a) * q, ay + sin(a) * q, k % 2 == 0 and "#000000" or "#8a9496", 0.16) end
  end
  for k = 0, 40 do
    local t = hash(p, k, 7)
    local ex, ey = cx + 4 + hash(p, k, 8) * (CW - 8), t < 0.5 and cy + 4 + hash(p, k, 9) ^ 2 * 9 or cy + CH - 5 - hash(p, k, 9) ^ 2 * 9
    px(ex, ey, "#5a3420", 0.34)
  end
  -- Quattro bulloni d'ottone.
  for _, q in ipairs { { 12, 12 }, { CW - 13, 12 }, { 12, CH - 13 }, { CW - 13, CH - 13 } } do
    for j = -3, 3 do for i = -3, 3 do
      local d = i * i + j * j
      if d <= 10 then px(cx + q[1] + i, cy + q[2] + j, "#080a14") end
      if d <= 6 then s(cx + q[1] + i, cy + q[2] + j, BRASS, 0.42 - (i + j) * 0.09 - (i == 0 and 0.16 or 0)) end
    end end
  end
end
-- Ombre dei muri, e i muri.
for i = 0, 13 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.6 * (1 - i / 14)) end end
for i = 0, 4 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 5)) px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 5)) end end
for y = 0, H - 1, 16 do local k = (y // 16) % 3 == 1 and 23 or 22 piece(tiles, k, 16, 16, 0, y) piece(tiles, k, 16, 16, X1, y, true) end
for x = X0, X1 - 1, 16 do piece(tiles, ((x - X0) // 16) % 4 == 2 and 25 or 24, 16, 16, x, Y1) end
for i, k in ipairs { 4, 5, 4, 15, 5, 4, 4, 4, 4, 4, 4, 4, 5, 15 } do piece(walls, k, 32, 22, X0 + (i - 1) * 32, 0) end
-- I due sostegni del rullo, avvitati alla parete.
for _, x0 in ipairs { 252, 402 } do for y = 4, 30 do for x = x0, x0 + 6 do
  s(x, y, PALEW, 0.5 - (x - x0) * 0.06 + (y == 4 and 0.24 or 0) + (hash(x, y // 4, 3) - 0.5) * 0.1)
end px(x0 - 1, y, "#080a14") px(x0 + 7, y, "#080a14") end for x = x0 - 1, x0 + 7 do px(x, 31, "#080a14") px(x, 32, "#000000", 0.5) end end
cur:saveAs(ENV .. "boss_carillonista.png")

-- ─── Il rullo ───────────────────────────────────────────────────────────

local RW, RH = 148, 22
cur = Image(RW, RH * 8, ColorMode.RGB)
for f = 0, 7 do for y = 0, RH - 1 do for x = 0, RW - 1 do
  local oy = f * RH + y
  if y == 0 or y == RH - 1 or x == 0 or x == RW - 1 then px(x, oy, "#080a14")
  else
    local t = (y - RH / 2 + 0.5) / (RH / 2 - 1)
    -- Angolo sul cilindro: le venature scorrono col giro.
    local a = math.asin(max(-1, min(1, t))) + f / 8 * (math.pi / 4)
    local v = 0.62 - (t + 0.35) ^ 2 * 0.42
    local hoop = x < 5 or x > RW - 6
    if hoop then s(x, oy, BRASS, v + 0.06 + (floor(a * 5) % 2 == 0 and x % 4 == 2 and -0.3 or 0))
    else
      local col = (x - 6) % 17
      s(x, oy, WOOD, v - 0.06 + (hash(x // 13, floor(a * 9), 4) - 0.5) * 0.12 + (col == 16 and -0.2 or col == 0 and 0.07 or 0))
    end
  end
end end end
cur:saveAs(ROOT .. "godot/assets/anim/carillonista_rullo.png")
return "stanza del rullo"
