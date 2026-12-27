-- La sala delle caldaie, stanza del Timpanista (docs/plan/boss-redesign.md §12). In Aseprite: dofile di questo file, o --script.
-- Le due caldaie e i timpani non ci sono: sono in timpanista.lua e li disegna la vista.
-- Esce: godot/assets/env/boss_timpanista.png      fondale 480×270: sei forni bassi in parete, due canne, lamiera a giunti
--       godot/assets/env/boss_timpanista_lit.png  gli stessi forni accesi e le canne che sbuffano (la vista ne prende i pezzi)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin, cos, PI = K.hash, math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.pi
local PLATE = K.ramp { "#0a0b14", "#10121c", "#181b28", "#212635", "#2c3344", "#3d4659", "#5b6880" }
local SOOT = K.ramp { "#080a10", "#0c0e14", "#14141c", "#201c26", "#302a34", "#463e46", "#645a5c" }
local COPPER = K.ramp { "#160a0e", "#33161a", "#5c2a22", "#8a4630", "#b86a44", "#dd9a68", "#ffd2a0" }
local BRASS, WOOD, IRON, GOLD, IVORY, FIRE, VERD = K.BRASS, K.WOOD, K.BLACK, K.GOLD, K.IVORY, K.FIRE, K.VERD
local pc = app.pixelColor
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
local FIRES, CANES = { 60, 140, 180, 300, 340, 420 }, { 100, 380 }
local img = Image(W, H, ColorMode.RGB)
local cur = img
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

-- ─── Pavimento: lastre alte e strette, giunti verticali da parete a parete ──

for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
  local col = (x - X0) // 32
  local i = (x - X0) % 32
  local off = floor(hash(col, 1) * 60)
  local row = (y + off) // 78
  local j = (y + off) % 78
  local v = 0.36 + (hash(col, row, 2) - 0.5) * 0.1 + (hash(x // 3, y // 9, 3) - 0.5) * 0.035
  if hash(x, y // 6, 4) > 0.985 then v = v + 0.1 end
  if i == 0 then v = 0.06 elseif i == 1 then v = v + 0.13 elseif i == 31 then v = v - 0.08 end
  if j == 0 then v = 0.1 elseif j == 1 then v = v + 0.09 end
  s(x, y, PLATE, v, 0.3)
  if (i == 4 or i == 27) and (j == 5 or j == 72) then px(x, y, "#5b6880") px(x + 1, y + 1, "#0a0b14") end
end end
-- Dove pianta i piedi da secoli: la lamiera è scesa ad anelli, come una pelle battuta.
for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
  local dx, dy = x + 0.5 - 240, (y + 0.5 - 150) * 1.35
  local d = math.sqrt(dx * dx + dy * dy)
  if d < 132 then
    local ring = (d / 22) % 1
    if ring < 0.05 then px(x, y, "#0a0b14", 0.5 * (1 - d / 160)) elseif ring < 0.1 then px(x, y, "#5b6880", 0.4 * (1 - d / 160)) end
    if d < 60 then px(x, y, "#58432c", 0.16 * (1 - d / 60)) end
  end
end end
-- Bacchette consumate: ne ha rotte a centinaia.
local function stick(x, y, a, len, seed)
  local c, sn = cos(a), sin(a)
  for q = 0, len do px(x + q * c + 1, y + q * sn + 2, "#05060e", 0.4) end
  for q = 0, len do s(x + q * c, y + q * sn, WOOD, 0.52) s(x + q * c, y + q * sn + 1, WOOD, 0.3) end
  if hash(seed, 8) > 0.4 then for j = -2, 2 do for i = -2, 2 do if i * i + j * j < 6 then s(x + len * c + i, y + len * sn + j, IVORY, 0.5 - i * 0.05 - j * 0.09) end end end end
end
for i = 0, 25 do
  local left = i % 2 == 0
  local x = left and 26 + hash(i, 1) * 74 or 380 + hash(i, 1) * 66
  local y = 176 + hash(i, 2) * 68
  if i > 19 then x, y = 110 + hash(i, 1) * 250, 234 + hash(i, 2) * 12 end
  stick(x, y, hash(i, 3) * 6.3, 7 + hash(i, 4) * 6, i)
end
-- Mucchi di carbone ai piedi dei forni e delle caldaie.
local function coal(x, y, r, seed)
  for j = -r, r do for i = -r * 2, r * 2 do
    local d = (i / (r * 2)) ^ 2 + (j / r) ^ 2
    if d < 0.7 + 0.4 * hash(i // 3, j // 2, seed) then
      local k = hash((i + 40) // 3, (j + 40) // 3, seed)
      s(x + i, y + j, SOOT, 0.1 + k * 0.5 - j / r * 0.14)
      if k > 0.8 and hash(x + i, y + j) > 0.88 then px(x + i, y + j, "#ff8c30", 0.6) end
    end
  end end
end
coal(34, 112, 8, 1) coal(446, 108, 9, 2) coal(30, 244, 7, 3) coal(452, 242, 8, 4) coal(62, 34, 5, 5) coal(416, 35, 5, 6)
-- Tubi di rame che portano il vapore dalle caldaie ai muri.
local function pipe_h(x0, x1, y)
  for x = x0, x1 do for j = -3, 3 do
    s(x, y + j, hash(x // 5, j) > 0.8 and VERD or COPPER, 0.62 - (j + 1) ^ 2 * 0.05 + ((x - x0) % 16 < 2 and 0.2 or 0))
  end px(x, y + 4, "#05060e", 0.6) px(x, y + 5, "#05060e", 0.3) end
end
pipe_h(X0, 60, 146) pipe_h(420, X1 - 1, 146)
for _, x in ipairs { 72, 408 } do for j = -10, 12 do for i = -22, 22 do local d = (i / 22) ^ 2 + (j / 11) ^ 2 if d < 1 then s(x + i, 158 + j, d > 0.84 and BRASS or IRON, d > 0.84 and 0.3 or 0.2) end end end end

-- ─── Pareti: mattoni refrattari anneriti ─────────────────────────────────

local function bricks(x, y, w, h, v, seed)
  for j = y, y + h - 1 do for i = x, x + w - 1 do
    local r = j // 6
    local a = (i + (r % 2) * 6)
    local l = v + (hash(a // 12, r, seed) - 0.5) * 0.16
    if j % 6 == 5 or a % 12 == 11 then l = 0.05 elseif j % 6 == 0 then l = l + 0.12 end
    s(i, j, hash(a // 12, r, seed + 5) > 0.86 and COPPER or SOOT, hash(a // 12, r, seed + 5) > 0.86 and l * 0.5 or l, 0.3)
  end end
end
bricks(0, 0, W, Y0, 0.42, 1) bricks(0, Y0, X0, H - Y0, 0.4, 2) bricks(X1, Y0, W - X1, H - Y0, 0.36, 3) bricks(0, Y1, W, H - Y1, 0.44, 4)
for x = X0, X1 - 1 do s(x, Y0 - 1, IRON, 0.1) s(x, Y1, IRON, 0.62, 0.2) s(x, Y1 + 1, IRON, 0.36, 0.2) end
for y = Y0, Y1 do s(X0 - 1, y, IRON, 0.56, 0.2) s(X1, y, IRON, 0.12, 0.2) end
for x = 24, 456, 24 do px(x, Y1, "#b4924c") px(x + 1, Y1, "#dabe74") end
for i = 0, 8 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.5 * (1 - i / 9)) end end
for i = 0, 3 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 4)) px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 4)) end end

-- Forno: bocca ad arco con la cornice di ghisa, i denti della griglia e il gradino per la pala.
local function furnace(x, lit)
  for y = 1, 24 do for i = -13, 12 do
    local q = (i + 0.5) / 13
    local top = 1 + 7 * (1 - math.sqrt(max(0, 1 - q * q)))
    if y >= top then
      local iq = (i + 0.5) / 9.6
      local itop = 4 + 6 * (1 - math.sqrt(max(0, 1 - iq * iq)))
      if y >= 22 then s(x + i, y, IRON, 0.62 - (y - 22) * 0.2)
      elseif abs(iq) < 1 and y >= itop and y < 21 then
        local bar = (i + 20) % 5 == 0
        if lit then
          if bar then s(x + i, y, IRON, 0.12) else s(x + i, y, FIRE, 0.44 + (y - 4) * 0.032 + (hash(x + i, y // 2, 6) - 0.5) * 0.26 - abs(iq) * 0.1) end
        elseif bar then s(x + i, y, IRON, 0.22)
        else s(x + i, y, SOOT, 0.02) if y > 17 and hash(x + i, y) > 0.55 then px(x + i, y, "#7a2c14") end end
      else s(x + i, y, IRON, 0.46 - q * 0.16 + (abs(iq) < 1.12 and -0.14 or 0)) end
    end
  end end
  for _, i in ipairs { -11, 10 } do px(x + i, 12, "#dabe74") px(x + i, 18, "#b4924c") end
end
-- Canna: corpo d'ottone con la bocca e, quando sbuffa, il pennacchio.
local function cane(x, puff)
  for y = 0, 34 do for i = -8, 7 do
    local q = (i + 0.5) / 8
    local r, v = BRASS, 0.12 + 0.6 * max(0, 1 - (q + 0.35) ^ 2)
    if y == 6 or y == 7 or y == 26 or y == 34 then r = GOLD end
    if hash((x + i) // 2, 3) > 0.7 and y > 7 and y < 9 + 16 * hash((x + i) // 2, 4) then r, v = VERD, v * 0.8 end
    if y > 12 and y < 22 and abs(i + 0.5) < 5 - abs(y - 17) * 0.5 then r, v = puff and IVORY or IRON, puff and 0.9 - abs(y - 17) * 0.06 or 0.05 end
    s(x + i, y, r, v, 0.3)
  end end
  if puff then for j = -7, 7 do for i = -11, 11 do local d = (i / 11) ^ 2 + (j / 7) ^ 2 if d < 0.6 + 0.4 * hash(i // 2, j // 2, x) then px(x + i, 26 + j, "#c9d6dc", 0.7 * (1 - d)) end end end end
end
for _, x in ipairs(FIRES) do furnace(x, false) end
for _, x in ipairs(CANES) do cane(x, false) end
img:saveAs(ENV .. "boss_timpanista.png")

cur = Image(img)
for _, x in ipairs(FIRES) do furnace(x, true) end
for _, x in ipairs(CANES) do cane(x, true) end
cur:saveAs(ENV .. "boss_timpanista_lit.png")
return "sala delle caldaie"
