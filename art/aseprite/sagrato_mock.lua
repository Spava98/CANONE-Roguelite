-- Bozzetti del Sagrato per docs/plan/sagrato-art.md: monta i pezzi veri di sagrato.lua come farà il gioco
-- (riflesso, raggi, lumi e candele calcolati fermi, qui solo per la scheda).
--   aseprite.exe -b --script art/aseprite/sagrato_mock.lua
-- Esce in docs/plan/sagrato-shots/.
local ROOT = "C:/Users/loren/Desktop/RogueLite/"
SAGRATO_LIB = true
local M = dofile(ROOT .. "art/aseprite/sagrato.lua")
local DST = ROOT .. "docs/plan/sagrato-shots/"
app.fs.makeAllDirectories(DST)
local pc = app.pixelColor
local W, H, WALL, CX = M.W, M.H, M.WALL, M.CX
local hash, smooth, bayer, hex = M.hash, M.smooth, M.bayer, M.hex

local wl, gl = M.build_wall()
local fl = M.build_floor()
local out = M.blank(W, H)

local function rgb(c) return pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c) end
local function add(img, x, y, r, g, b)
  if x < 0 or y < 0 or x >= img.width or y >= img.height then return end
  local a, c, d = rgb(img:getPixel(x, y))
  img:drawPixel(x, y, pc.rgba(math.min(255, math.floor(a + r)), math.min(255, math.floor(c + g)), math.min(255, math.floor(d + b)), 255))
end

-- Coro riflesso: sagome nell'acqua sotto le due navate, una per boss sconfitto.
local CLOAK = { 1, 2, 3, 3, 4, 4, 4, 4, 4, 3, 4, 6, 7, 8, 8, 8, 8, 8, 8, 8, 8, 8, 9, 9, 9, 9, 10, 10, 10, 11, 11, 11, 12, 12, 13, 13 }
local function choir(x, y)
  for i, cx in ipairs { 146, 214, 282, 350, 610, 678, 746, 814 } do
    local u, v = x + 0.5 - cx, y - 304 - (i % 2) * 4
    local row = #CLOAK - math.floor(v / 1.25)
    if v >= 0 and row >= 1 then
      local w = CLOAK[row] * 1.2
      if math.abs(u) < w then
        if math.abs(u) > w - 1.4 or row <= 2 then return 2 end
        if row > 14 and (math.floor(u) == -4 or math.floor(u) == 3) then return 3 end
        return 1
      end
    end
  end
end

for y = 0, H - 1 do for x = 0, W - 1 do
  local c
  if y < WALL then c = wl:getPixel(x, y)
  else
    c = fl:getPixel(x, y - WALL)
    if pc.rgbaA(c) == 0 then
      -- Riflesso: la parete capovolta, con onde a gradini; più scura verso chi guarda.
      local d = y - WALL
      local shift = math.floor(math.sin(d * 1.15) * (0.4 + d / 110) + math.sin(d * 0.43) * (0.3 + d / 130) + 0.5)
      local sx = math.max(0, math.min(W - 1, x + shift))
      local sy = math.max(0, math.min(WALL - 1, WALL - 1 - math.floor(d / (d < 30 and 0.36 or 1.12))))
      local r, g, b = rgb(wl:getPixel(sx, sy))
      local k = d < 30 and 1.0 or 0.92 * (1 - d / 330)
      r, g, b = r * 0.66 * k + 2, g * 0.80 * k + 5, b * 0.90 * k + 10
      local ch = choir(x + (shift > 0 and 1 or (shift < 0 and -1 or 0)), y)
      if ch == 2 then r, g, b = 104 * k, 176 * k, 180 * k elseif ch == 3 then r, g, b = 20, 56, 76 elseif ch == 1 then r, g, b = 5, 11, 21 end
      local e = M.water(x + 0.5, y + 0.5)
      if e < 1.2 then r, g, b = r + 26, g + 56, b + 66 elseif e < 4 then r, g, b = r * 0.5, g * 0.5, b * 0.6 end
      local cell = math.floor((x + math.floor(math.sin(y * 2.1) * 6)) / 7)
      if y % 2 == 0 and hash(cell, y) > 0.985 - 0.08 * math.exp(-math.abs(x - CX) / 120) then r, g, b = r + 34, g + 72, b + 82 end
      c = pc.rgba(math.min(255, math.floor(r)), math.min(255, math.floor(g)), math.min(255, math.floor(b)), 255)
    end
  end
  out:drawPixel(x, y, c)
end end

-- Raggi dalla vetrata, a gradini, e alone.
for y = 0, H - 1 do for x = 120, 840 do
  local dx, dy = x + 0.5 - CX, y + 0.5 - 70
  local a = math.atan(dx, dy)
  local s = math.sin(a * 17 + 0.6) * 0.5 + math.sin(a * 29 + 1.7) * 0.3 + math.sin(a * 47) * 0.2
  local r = math.sqrt(dx * dx + dy * dy)
  local v = smooth(0.05, 0.9, s) * (1 - smooth(0.4, 1.05, math.abs(a))) * (y > 60 and 1 or 0) * smooth(60, 120, r) * math.exp(-r / 190) * 0.72
  v = v + math.exp(-math.sqrt(dx * dx + ((y - 120) / 1.25) ^ 2) / 62) * 0.15
  local k = v * 14
  local q = math.floor(k)
  if k - q > bayer(x, y) then q = q + 1 end
  if q > 0 then v = q / 14 add(out, x, y, 92 * v, 184 * v, 214 * v) end
end end

local function glow(cx, cy, r, s, cr, cg, cb)
  for y = -r, r do for x = -r, r do
    local d = math.sqrt(x * x + y * y) / r
    if d < 1 then
      local v = (1 - d) ^ 2 * s
      local k = v * 12
      local q = math.floor(k)
      if k - q > bayer(cx + x, cy + y) then q = q + 1 end
      if q > 0 then add(out, cx + x, cy + y, cr * q / 12, cg * q / 12, cb * q / 12) end
    end
  end end
end
local function candle(x, y)
  glow(x, y - 3, 17, 0.34, 255, 150, 56)
  for i = 0, 6 do if i % 2 == 0 then add(out, x + math.floor(math.sin(i * 1.3 + x)), y + 3 + i, 120, 76, 34) end end
  local function r(a, b, w, h, c) for j = 0, h - 1 do for i = 0, w - 1 do M.put(out, a + i, b + j, hex(c)) end end end
  r(x - 2, y + 1, 5, 1, "#3a2a22") r(x - 1, y - 2, 3, 3, "#a98d6a") r(x - 1, y - 2, 1, 3, "#e8d8b0") r(x, y - 5, 1, 3, "#ffcf5c") r(x, y - 6, 1, 1, "#ff9a3c") r(x, y - 4, 1, 1, "#fff6d0")
end
for _, l in ipairs(M.LAMPS) do if l[2] > 140 then glow(l[1], l[2], 22, 0.30, 255, 150, 60) candle(l[1], l[2] - 6) end end
for _, p in ipairs { { 96, 330 }, { 132, 402 }, { 186, 356 }, { 246, 420 }, { 304, 372 }, { 372, 410 }, { 388, 326 }, { 572, 336 }, { 592, 416 }, { 652, 370 }, { 716, 424 }, { 778, 352 }, { 828, 406 }, { 866, 330 } } do candle(p[1], p[2]) end

-- Cose in piedi, ordinate per y.
local function shadow(cx, cy, rx, ry)
  for y = -ry, ry do for x = -rx, rx do
    if (x / rx) ^ 2 + (y / ry) ^ 2 <= 1 and bayer(cx + x, cy + y) < 0.62 then M.put(out, cx + x, cy + y, hex("#04060e")) end
  end end
end
local hero = Image { fromFile = ROOT .. "godot/assets/anim/hero_corifea.png" }
local hf = M.blank(22, 23) hf:drawImage(hero, Point(0, 0))
local things = {}
local NPCS = { maestro = { 412, 268, 2 }, liutaio = { 74, 216, 0 }, archivista = { 222, 216, 0 }, custode = { 694, 216, 1 }, campanara = { 862, 246, 1 } }
for id, n in pairs(NPCS) do things[#things + 1] = { n[2], function()
  shadow(n[1], n[2], 11, 3)
  out:drawImage(M.npc(id, n[3]), Point(n[1] - M.NW // 2, n[2] - M.FOOT))
end } end
for _, c in ipairs { { 366, 280 }, { 594, 280 }, { 366, 462 }, { 594, 462 } } do things[#things + 1] = { c[2], function()
  shadow(c[1], c[2] - 1, 23, 5)
  out:drawImage(M.build_column(c[1] < CX and -1 or 1), Point(c[1] - 24, c[2] - 149))
end } end
-- L'Eco: la Corifea d'acqua, sul suo specchio.
things[#things + 1] = { 408, function()
  for y = 0, 22 do for x = 0, 21 do
    local c = hf:getPixel(x, y)
    if pc.rgbaA(c) > 0 then
      local r, g, b = rgb(c)
      local l = (r + g + b) / 765
      if y < 21 then M.put(out, 469 + x, 387 + y, pc.rgba(math.floor(50 + 150 * l), math.floor(110 + 130 * l), math.floor(140 + 115 * l), 255)) end
      if (y % 2 == 0) then add(out, 469 + x, 430 - math.floor(y * 0.8), 14 + 20 * l, 34 + 40 * l, 44 + 44 * l) end
    end
  end end
end }
local function draw_hero(img, x, y)
  img:drawImage(hf, Point(x - 11, y - 21))
end
table.sort(things, function(a, b) return a[1] < b[1] end)
for _, t in ipairs(things) do t[2]() end

local function save(img, name, k) local c = img:clone() c:resize { width = img.width * k, height = img.height * k, method = "nearest" } c:saveAs(DST .. name) end
-- La vista come nel gioco: camera, eroe, vignetta.
local function view(name, hx, hy, camy)
  local v = M.blank(480, 270)
  local cx = math.max(0, math.min(W - 480, hx - 240))
  v:drawImage(out, Point(-cx, -camy))
  draw_hero(v, hx - cx, hy - camy)
  save(v, name, 3)
end
local plan = out:clone()
draw_hero(plan, 480, 330)
save(plan, "pianta.png", 2)
view("1_arrivo.png", 480, 330, 122)
view("2_portale.png", 480, 246, 0)
view("3_biblioteca_bottega.png", 178, 268, 14)
view("4_organo_campane.png", 798, 268, 14)
local cast = M.blank(M.NW * 5 + 24, M.NH)
for i, id in ipairs(M.NPC_IDS) do cast:drawImage(M.npc(id, 0), Point((i - 1) * M.NW, 0)) end
cast:drawImage(hf, Point(M.NW * 5, M.NH - 25))
save(cast, "personaggi.png", 5)
print("mock: ok")
