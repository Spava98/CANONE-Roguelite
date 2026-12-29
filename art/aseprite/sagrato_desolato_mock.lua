-- Bozzetti fermi del Sagrato desolato (docs/plan/sagrato-desolato.md), montati con i pezzi veri come fa il gioco.
--   aseprite.exe -b --script-param stato=desolato --script art/aseprite/sagrato_desolato_mock.lua
-- stato: desolato, soglia (desolato, con l'eroe davanti alla vetrata), ritorno (Maestro e Custode tornati, primo boss battuto).
-- Esce in docs/plan/sagrato-shots/desolato_*.png.
local ROOT = "C:/Users/loren/Desktop/RogueLite/"
SAGRATO_LIB = true
local M = dofile(ROOT .. "art/aseprite/sagrato.lua")
local DST = ROOT .. "docs/plan/sagrato-shots/"
local pc = app.pixelColor
local W, H, WALL, CX = M.W, M.H, M.WALL, M.CX
local hash, smooth, bayer, hex = M.hash, M.smooth, M.bayer, M.hex

local STATE = app.params["stato"] or "desolato"
local HERE = STATE == "ritorno" and { maestro = true, custode = true } or {}
local FLARE = STATE == "soglia" and 0.85 or 0
local SINGERS = STATE == "ritorno" and { [6] = true } or {}
local BIOMES = STATE == "ritorno" and 2 or 0
local PIPES = STATE == "ritorno" and 3 or 0
for _, id in ipairs { "maestro", "liutaio", "archivista", "custode", "campanara" } do M.AWAY[id] = not HERE[id] or nil end
local LIFE = HERE.maestro and 1 or 0.34

local function rgb(c) return pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c) end
local function byte(v) return math.max(0, math.min(255, math.floor(v))) end
local function add(img, x, y, r, g, b)
  if x < 0 or y < 0 or x >= img.width or y >= img.height then return end
  local a, c, d = rgb(img:getPixel(x, y))
  img:drawPixel(x, y, pc.rgba(byte(a + r), byte(c + g), byte(d + b), 255))
end

local wl, gl = M.build_wall()
-- Vetri d'oro davanti alla soglia, rosone spento, canne accese: come SagratoView.
if FLARE > 0 then
  for y = 0, WALL - 1 do for x = 400, 560 do
    local g = gl:getPixel(x, y)
    if pc.rgbaA(g) > 0 then
      local a, b, c = rgb(wl:getPixel(x, y))
      local d, e, f = rgb(g)
      local k = FLARE * 0.85
      wl:drawPixel(x, y, pc.rgba(byte(a + (d - a) * k), byte(b + (e - b) * k), byte(c + (f - c) * k), 255))
    end
  end end
end
local rose = M.build_rose()
for i = BIOMES, 4 do wl:drawImage(Image(rose, Rectangle(i * 52, 0, 52, 52)), Point(454, 52)) end
if PIPES > 0 then
  local lit = M.build_organ()
  for n = 0, PIPES - 1 do
    local i = (n + 1) // 2 * (n % 2 == 1 and 1 or -1)
    local x = 730 + math.floor(i * 7.2 - 3.4)
    wl:drawImage(Image(lit, Rectangle(x - 656, 0, 7, 160)), Point(x, 0))
  end
end
local fl = M.build_floor()
local choir = M.build_choir()
local out = M.blank(W, H)

for y = 0, H - 1 do for x = 0, W - 1 do
  local c
  if y < WALL then c = wl:getPixel(x, y)
  else
    c = fl:getPixel(x, y - WALL)
    local a = pc.rgbaA(c)
    if a < 255 then
      local d = y - WALL
      local shift = math.floor(math.sin(d * 1.15) * (0.4 + d / 110) + math.sin(d * 0.43) * (0.3 + d / 130) + 0.5)
      local sx = math.max(0, math.min(W - 1, x + shift))
      local sy = math.max(0, math.min(WALL - 1, WALL - 1 - math.floor(d / (d < 30 and 0.36 or 1.12))))
      local r, g, b = rgb(wl:getPixel(sx, sy))
      local k = d < 30 and 1.0 or 0.92 * (1 - d / 330)
      r, g, b = r * 0.66 * k + 2, g * 0.80 * k + 5, b * 0.90 * k + 10
      local slot = sx < CX and (sx - 66) // 48 or 7 + (sx - 558) // 48
      if y >= 300 and y < 360 and SINGERS[slot] then
        local ch = choir:getPixel(sx, y - 300)
        if pc.rgbaA(ch) > 0 then
          local p, q, s = rgb(ch)
          r, g, b = r * 0.18 + p * 0.51, g * 0.18 + q * 0.61, b * 0.18 + s * 0.69
        end
      end
      local cell = math.floor((x + math.floor(math.sin(y * 2.1) * 6)) / 7)
      if y % 2 == 0 and hash(cell, y) > 0.985 - 0.08 * math.exp(-math.abs(x - CX) / 120) then
        local s = HERE.maestro and 1 or 0.6
        r, g, b = r + 34 * s, g + 72 * s, b + 82 * s
      end
      if a > 0 then
        local p, q, s = rgb(c)
        local t = a / 255 * (HERE.maestro and 1 or (a == 150 and 0.62 or 1))
        r, g, b = r + (p - r) * t, g + (q - g) * t, b + (s - b) * t
      end
      c = pc.rgba(byte(r), byte(g), byte(b), 255)
    end
  end
  out:drawPixel(x, y, c)
end end

for y = 0, H - 1 do for x = 120, 840 do
  local dx, dy = x + 0.5 - CX, y + 0.5 - 70
  local a = math.atan(dx, dy)
  local s = math.sin(a * 17 + 0.6) * 0.5 + math.sin(a * 29 + 1.7) * 0.3 + math.sin(a * 47) * 0.2
  local r = math.sqrt(dx * dx + dy * dy)
  local v = smooth(0.05, 0.9, s) * (1 - smooth(0.4, 1.05, math.abs(a))) * (y > 60 and 1 or 0) * smooth(60, 120, r) * math.exp(-r / 190) * (0.72 * LIFE + FLARE * 0.5)
  v = v + math.exp(-math.sqrt(dx * dx + ((y - 120) / 1.25) ^ 2) / 62) * (0.15 * LIFE + FLARE * 0.3)
  local k = v * 14
  local q = math.floor(k)
  if k - q > bayer(x, y) then q = q + 1 end
  if q > 0 then
    v = q / 14
    add(out, x, y, (92 + 163 * FLARE) * v, (184 + 10 * FLARE) * v, (214 - 122 * FLARE) * v)
  end
end end

local function glow(cx, cy, r, s, cr, cg, cb)
  for y = -r, r do for x = -r, r do
    local d = math.sqrt(x * x + y * y) / r
    if d < 1 then
      local k = (1 - d) ^ 2 * s * 12
      local q = math.floor(k)
      if k - q > bayer(cx + x, cy + y) then q = q + 1 end
      if q > 0 then add(out, cx + x, cy + y, cr * q / 12, cg * q / 12, cb * q / 12) end
    end
  end end
end
local function rect(a, b, w, h, c) for j = 0, h - 1 do for i = 0, w - 1 do M.put(out, a + i, b + j, hex(c)) end end end
-- Candela: spenta è un mozzicone freddo con lo stoppino nero.
local function candle(x, y, lit)
  if lit then
    glow(x, y - 3, 17, 0.34, 255, 150, 56)
    rect(x - 2, y + 1, 5, 1, "#3a2a22") rect(x - 1, y - 2, 3, 3, "#a98d6a") rect(x - 1, y - 2, 1, 3, "#e8d8b0")
    rect(x, y - 5, 1, 3, "#ffcf5c") rect(x, y - 6, 1, 1, "#ff9a3c") rect(x, y - 4, 1, 1, "#fff6d0")
  else
    rect(x - 2, y + 1, 5, 1, "#0b1526") rect(x - 1, y - 2, 3, 3, "#2b4558") rect(x - 1, y - 2, 1, 3, "#466a7c") rect(x, y - 3, 1, 1, "#04070f")
  end
end
-- LAMPS e FLOATING di sagrato_view.gd.
for _, l in ipairs { { 196, 172, "archivista" }, { 264, 144, "archivista" }, { 704, 184, "custode" }, { 756, 184, "custode" },
  { 60, 197, "liutaio" }, { 104, 144, "liutaio" }, { 846, 184, "campanara" }, { 926, 184, "campanara" } } do
  -- Nelle cappelle vuote i lumi non ci sono proprio; restano i mozziconi nelle vasche.
  if HERE[l[3]] then candle(l[1], l[2], true) end
end
for i, p in ipairs { { 96, 330 }, { 132, 412 }, { 186, 372 }, { 246, 420 }, { 304, 384 }, { 340, 424 }, { 400, 352 },
  { 560, 356 }, { 612, 424 }, { 652, 384 }, { 716, 424 }, { 778, 372 }, { 828, 412 }, { 866, 334 } } do candle(p[1], p[2], SINGERS[i - 1]) end

-- Campana ferma al centro; senza la Campanara la corda pende dritta.
local bell = HERE.campanara and M.bell(4) or M.bell_dark()
out:drawImage(bell, Point(M.PIVOT[1] - M.BX, M.PIVOT[2] - M.BY))
for y = M.PIVOT[2], 240 do
  local x = M.PIVOT[1] + M.LEVER
  rect(x, y, 1, 1, y % 3 == 0 and "#2e2620" or "#5a5240") rect(x + 1, y, 1, 1, "#241810")
end
rect(M.PIVOT[1] + M.LEVER - 3, 241, 8, 1, "#5a5240") rect(M.PIVOT[1] + M.LEVER - 4, 242, 9, 1, "#2e2620")

local function shadow(cx, cy, rx, ry)
  for y = -ry, ry do for x = -rx, rx do
    if (x / rx) ^ 2 + (y / ry) ^ 2 <= 1 and bayer(cx + x, cy + y) < 0.62 then M.put(out, cx + x, cy + y, hex("#04060e")) end
  end end
end
local hero = Image { fromFile = ROOT .. "godot/assets/anim/hero_corifea.png" }
local HW, HH = 22, 30
local hf = M.blank(HW, HH) hf:drawImage(hero, Point(0, 0))
local foot = 0
for y = 0, HH - 1 do for x = 0, HW - 1 do if pc.rgbaA(hf:getPixel(x, y)) > 0 then foot = y end end end
local things = {}
for id, n in pairs { maestro = { 412, 268, 2 }, custode = { 694, 216, 1 } } do
  if HERE[id] then things[#things + 1] = { n[2], function()
    shadow(n[1], n[2], 11, 3)
    out:drawImage(M.npc(id, n[3]), Point(n[1] - M.NW // 2, n[2] - M.FOOT))
  end } end
end
for _, c in ipairs { { 366, 280 }, { 594, 280 }, { 366, 462 }, { 594, 462 } } do things[#things + 1] = { c[2], function()
  shadow(c[1], c[2] - 1, 23, 5)
  out:drawImage(M.build_column(c[1] < CX and -1 or 1), Point(c[1] - 24, c[2] - 149))
end } end
things[#things + 1] = { 408, function()
  for y = 0, foot do for x = 0, HW - 1 do
    local c = hf:getPixel(x, y)
    if pc.rgbaA(c) > 0 then
      local r, g, b = rgb(c)
      local l = (r + g + b) / 765
      M.put(out, CX - 11 + x, 408 - foot + y, pc.rgba(byte(18 + 180 * l), byte(52 + 190 * l), byte(92 + 163 * l), 255))
      if y % 2 == 0 then add(out, CX - 11 + x, 410 + math.floor((foot - y) * 0.8), 14 + 20 * l, 34 + 40 * l, 44 + 44 * l) end
    end
  end end
end }
table.sort(things, function(a, b) return a[1] < b[1] end)
for _, t in ipairs(things) do t[2]() end

local function save(img, name, k) local c = img:clone() c:resize { width = img.width * k, height = img.height * k, method = "nearest" } c:saveAs(DST .. "desolato_" .. name .. ".png") end
-- Camera di SagratoView.camera.
local function view(name, hx, hy)
  local k = math.max(0, math.min(1, (hy - 214) / 250))
  local cx, cy = math.max(0, math.min(W - 480, hx - 240)), math.floor((H - 270) * k * (1.5 - 0.5 * k) + 0.5)
  local v = M.blank(480, 270)
  v:drawImage(out, Point(-cx, -cy))
  v:drawImage(hf, Point(hx - cx - 11, hy + 6 - foot - cy))
  save(v, name, 3)
end
if STATE == "desolato" then
  local plan = out:clone()
  plan:drawImage(hf, Point(CX - 11, 336 - foot))
  save(plan, "pianta", 2)
  view("1_arrivo", 480, 330)
  view("3_biblioteca_bottega", 178, 262)
  view("4_organo_campane", 798, 262)
elseif STATE == "soglia" then
  view("2_soglia", 480, 250)
else
  save(out, "5_ritorno_pianta", 2)
  view("5_ritorno", 640, 262)
end
print("desolato: " .. STATE)
