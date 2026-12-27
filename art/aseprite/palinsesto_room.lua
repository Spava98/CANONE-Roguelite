-- La raschiatoia, stanza del Palinsesto (docs/plan/boss-redesign.md §16). In Aseprite: dofile di questo file.
-- Il pavimento è una pagina anche lui: otto righe alte 29 px, come ROW_H in sim/palinsesto.gd. Lui e i pezzi sono in palinsesto.lua.
-- Esce: godot/assets/env/boss_palinsesto.png       fondale 480×270: pelli cucite a terra, trave con gli uncini, pergamene bianche
--       godot/assets/env/boss_palinsesto_open.png  le stesse pergamene, scritte (la vista ne prende i pezzi)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin, cos, PI = K.hash, math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.pi
local HIDE = K.ramp { "#0c0908", "#17110e", "#211913", "#2b2119", "#382b20", "#4a3a2a", "#665239" }
local PANEL = K.ramp { "#0e0a0c", "#1c1414", "#33241f", "#4a3329", "#6a4a38", "#8e664c" }
local LIME = K.ramp { "#1a1c20", "#34383c", "#5c625e", "#8e948a", "#c0c4b4", "#e8e8d8" }
local WOOD, IVORY, BRASS, STEEL, WINE, NAVY = K.WOOD, K.IVORY, K.BRASS, K.MARBLE, K.WINE, K.NAVY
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
local function s(x, y, r, v, amp) px(x, y, K.shade(r, max(0, v), floor(x), floor(y), amp or 0.35)) end
local function rect(x, y, w, h, r, v, amp) for j = y, y + h - 1 do for i = x, x + w - 1 do s(i, j, r, v, amp) end end end

-- ─── Pavimento: pelli tese, cucite fra loro ─────────────────────────────

local SEAM = { 118, 236, 352 }
local function seam(k, y) return SEAM[k] + 7 * sin(y * 0.03 + k * 2) + 2 * sin(y * 0.11 + k) end
for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
  local k = 1
  local near = 99
  for q = 1, 3 do local d = x - seam(q, y) if d >= 0 then k = q + 1 end near = min(near, abs(d)) end
  local v = 0.47 + (hash(k, 3) - 0.5) * 0.1 + 0.05 * sin(x * 0.021 + k * 3) * cos(y * 0.027 + k) + (hash(x // 3, y // 3, k) - 0.5) * 0.07
  if hash(x, y, 2) > 0.985 then v = v + 0.12 end
  if near < 1.4 then v = 0.1 elseif near < 4 then v = v + 0.07 end
  s(x, y, HIDE, v, 0.24)
end end
for q = 1, 3 do for y = Y0 + 4, Y1 - 5, 7 do local c = seam(q, y) for i = -3, 3 do s(c + i, y + i * 0.4, IVORY, 0.26, 0) end end end
-- Le vene della pelle e le macchie di calce.
for q = 0, 13 do
  local x, y, a = 30 + hash(q, 1) * 420, 40 + hash(q, 2) * 200, hash(q, 3) * 6.28
  for i = 0, 34 do a = a + (hash(q, i, 5) - 0.5) * 0.5 x, y = x + cos(a), y + sin(a) if x > X0 + 2 and x < X1 - 3 and y > Y0 + 2 and y < Y1 - 3 then s(x, y, HIDE, 0.62, 0) end end
end
for q = 0, 7 do
  local cx, cy, r = 34 + hash(q, 41) * 412, 120 + hash(q, 42) * 120, 5 + hash(q, 43) * 9
  for j = -10, 10 do for i = -16, 16 do local d = (i / r) ^ 2 + (j / (r * 0.6)) ^ 2 if d < 1 and hash(floor(cx) + i, floor(cy) + j) > 0.35 + d * 0.5 then px(cx + i, cy + j, "#8e948a", 0.22) end end end
end
-- Le righe: rigatura a secco, e il margine rosso come nei codici.
for k = 1, 7 do
  local y = Y0 + 29 * k
  for x = X0 + 6, X1 - 7 do if hash(x // 3, k) > 0.06 then px(x, y, "#b49a80", 0.34) px(x, y + 1, "#05060e", 0.3) end end
  for _, x in ipairs { X0 + 9, X1 - 10 } do rect(x, y - 1, 2, 2, HIDE, 0.04, 0) end
end
for _, x in ipairs { 40, 43, 438 } do for y = Y0 + 4, Y1 - 5 do if hash(y // 4, x) > 0.1 then px(x, y, "#6c1a34", 0.42) end end end

-- ─── Pareti ──────────────────────────────────────────────────────────────

local function hook(x, y) for q = 0, 3 do s(x, y + q, STEEL, 0.6, 0) end s(x - 1, y + 4, STEEL, 0.5, 0) s(x - 2, y + 3, STEEL, 0.7, 0) end
local function knife(x, y) rect(x, y, 3, 6, WOOD, 0.6) for j = 0, 9 do for i = 0, 5 do local d = (i - 1) ^ 2 / 16 + (j - 4.5) ^ 2 / 22 if d < 1 and d > 0.25 then s(x + i, y + 6 + j, STEEL, 0.75 - i * 0.05, 0) end end end end
local function frame(x, y) -- telaio con una pelle tesa
  rect(x, y, 11, 26, WOOD, 0.5) rect(x + 2, y + 2, 7, 22, HIDE, 0.14, 0)
  for j = 4, 20 do for i = 3, 7 do s(x + i, y + j, IVORY, 0.62 - i * 0.03, 0.2) end end
  for j = 4, 20, 4 do s(x + 2, y + j, IVORY, 0.4, 0) s(x + 8, y + j, IVORY, 0.4, 0) end
end
local function vat(x, y) -- vasca di calce
  rect(x, y, 12, 14, WOOD, 0.44) rect(x, y + 3, 12, 1, BRASS, 0.5, 0) rect(x, y + 10, 12, 1, BRASS, 0.4, 0) rect(x + 1, y - 1, 10, 3, LIME, 0.86, 0.2)
end
for side = 0, 1 do
  for y = 0, H - 1 do for i = 0, 15 do
    local x = side == 0 and i or 479 - i
    s(x, y, PANEL, (i > 13 and (i == 15 and 0.1 or 0.7) or 0.36 + (y % 24 == 0 and -0.24 or 0) + (y % 24 == 1 and 0.14 or 0)) - side * 0.05, 0.25)
  end end
  local x = side == 0 and 2 or 467
  frame(x, 34) knife(x + 3, 72) vat(x, 100) vat(x, 168) frame(x, 190) knife(x + 3, 226)
end
rect(0, Y1, W, 16, PANEL, 0.4) rect(X0, Y1, X1 - X0, 1, PANEL, 0.9, 0) rect(X0, Y1 + 1, X1 - X0, 1, PANEL, 0.62, 0)
for x = X0, X1 - 1, 32 do rect(x, Y1 + 2, 1, 14, PANEL, 0.1, 0) rect(x + 5, Y1 + 5, 22, 7, PANEL, 0.52) end

-- Le altre pergamene: cinque per parte, più piccole, tutte bianche. mode 1 = scritte. Tenere uguali a SHEETS in palinsesto_view.gd.
local SHEETS = { 32, 64, 96, 128, 160, 320, 352, 384, 416, 448 }
local function wall(mode)
  rect(X0, 0, X1 - X0, Y0, PANEL, 0.24) rect(X0, 21, X1 - X0, 1, PANEL, 0.08, 0)
  rect(X0, 0, X1 - X0, 3, WOOD, 0.5) rect(X0, 0, X1 - X0, 1, WOOD, 0.8, 0)
  for n, cx in ipairs(SHEETS) do
    hook(cx - 6, 1) hook(cx + 7, 1)
    local h = 13 + floor(hash(n, 7) * 3)
    for j = 0, h do for i = -11, 11 do
      local w = 11 - floor(hash(j // 3, n, i < 0 and 1 or 2) * 2)
      if abs(i) <= w and not (j == h and hash(i // 2, n) > 0.5) then s(cx + i, 5 + j, IVORY, 0.7 - i * 0.012 - j * 0.012 + (abs(i) > w - 2 and -0.18 or 0) + (j == 0 and 0.12 or 0), 0.25) end
    end end
    if mode == 1 then
      for l = 0, 2 do for i = -8, 8 do px(cx + i, 8 + l * 3, "#8a5a20") end end
      for q = 0, 4 do local x, y = cx - 8 + q * 4, 7 + floor(hash(q, n) * 7) rect(x, y, 2, 2, NAVY, 0.16, 0) rect(x + 1, y - 3, 1, 3, NAVY, 0.16, 0) end
    end
    for i = -10, 10 do px(cx + i, 6 + h, "#000000", 0.5) end
  end
  -- La trave grossa che regge lui.
  rect(186, 0, 108, 8, WOOD, 0.46) rect(186, 0, 108, 1, WOOD, 0.86, 0) rect(186, 7, 108, 1, WOOD, 0.1, 0)
  for x = 190, 288, 14 do for q = 0, 5 do s(x + q, 3, WOOD, 0.24, 0) end end
  for _, x in ipairs { 190, 287 } do rect(x, 1, 4, 6, BRASS, 0.6) end
  for i = 0, 10 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.5 * (1 - i / 11)) end end
end
for i = 0, 3 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 4)) px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 4)) end end
local base = Image(cur)
for mode, name in pairs { [0] = "boss_palinsesto.png", [1] = "boss_palinsesto_open.png" } do
  cur = Image(base)
  wall(mode)
  cur:saveAs(ENV .. name)
end
return "raschiatoia"
