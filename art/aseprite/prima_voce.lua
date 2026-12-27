-- La Prima Voce (docs/plan/boss-redesign.md §25). In Aseprite: dofile di questo file.
-- Lei è la Corifea ragazza: stesso modello di heroes.lua (si prende da lì, così passo, scatto e colpi restano i tuoi),
-- veste più corta di due pixel e colori più pieni. Esce in godot/assets/ (view/prima_voce_view.gd):
--   anim/hero_prima_voce.png     foglio uguale a quello degli eroi (heroes.json): cinque viste, tutti i fotogrammi
--   anim/boss2_prima_voce.png + .json   celle 22×30, una riga per posa: canta 4, ascolta 4, si gira 5, alza la testa 4, abbassa le mani 6
--   anim/prima_voce_fx.png       celle 28×28: nota spenta, accesa, azzurra; sotto diapason, arpa, campana, metronomo di luce
--   env/silenzio_navata.png      480×270: la Navata prima dell'acqua alta. Pavimento e pareti sono quelli del gioco, fotografati
--                                senza edera in src/navata_vuota.png; qui si aggiungono rosone, la sua luce a terra e l'acqua ferma

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local pc = app.pixelColor
local floor, abs, sin, cos, PI, sqrt, max, min = math.floor, math.abs, math.sin, math.cos, math.pi, math.sqrt, math.max, math.min

local fh = io.open(ROOT .. "art/aseprite/heroes.lua", "r")
local src = fh:read("a")
fh:close()
local cut = src:find("local ONLY = app.params.only", 1, true)
local HEROES, frame, SCH, K = load(src:sub(1, cut - 1) .. "\nreturn HEROES, frame, SCH, K")()
local FW, FH = 22, 30

-- Colori più pieni: più saturi e un filo più chiari.
local function fuller(c)
  local r, g, b, a = pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c), pc.rgbaA(c)
  if a == 0 then return c end
  local m = (r + g + b) / 3
  local function f(v) return floor(max(0, min(255, (m + (v - m) * 1.22) * 1.08 + 4)) + 0.5) end
  if m < 18 then return c end
  return pc.rgba(f(r), f(g), f(b), a)
end

-- Toglie due righe alla veste e ravviva i colori: i piedi restano dove sono.
local function girl(img)
  local out = Image(FW, FH, ColorMode.RGB)
  for y = 0, FH - 1 do
    if y ~= 21 and y ~= 23 then
      local to = y < 21 and y + 2 or y < 23 and y + 1 or y
      for x = 0, FW - 1 do out:drawPixel(x, to, fuller(img:getPixel(x, y))) end
    end
  end
  return out
end

local sheet = Image(FW * #SCH.SCHEDULE, FH * #SCH.DIRS, ColorMode.RGB)
for i, f in ipairs(SCH.SCHEDULE) do
  for r, dir in ipairs(SCH.DIRS) do sheet:drawImage(girl(frame(HEROES.corifea, i - 1, f, dir)), Point((i - 1) * FW, (r - 1) * FH)) end
end
sheet:saveAs(ANIM .. "hero_prima_voce.png")

-- ─── Le sue pose ────────────────────────────────────────────────────────

-- Braccia: per lato {gomito…mano} rispetto alla spalla. mouth: 0 chiusa, 1 aperta, 2 larga.
local POSED = { draw = function(g, c)
  HEROES.corifea.draw(g, c)
  local f = c.f
  if f.hands then
    for s = -1, 1, 2 do
      local sx, sy = 8 + s * 4.8 + c.tx, 12.6 + c.ty
      local hx, hy = 8 + s * f.hands[1] + c.tx, f.hands[2] + c.ty
      g.ax, g.ay = c.tx, c.ty
      g.limb { x0 = sx, y0 = sy, x1 = hx, y1 = hy, r0 = 1.9, r1 = 1.7, mat = function(q)
        if q > 0.78 then return K.GOLD, 0.05 end
        return K.NAVY, 0.1
      end }
      g.ball { cx = hx + s * 0.3, cy = hy + (f.hands[2] < 12 and -1.5 or 1.5), rx = 1.35, ramp = K.SKIN, k = 0.12 }
    end
  end
  if (f.mouth or 0) > 0 and c.dir == "s" then
    for x = 7, 8 do
      g.px(x + c.hx, 8 + c.hy, "#6a1c30")
      if f.mouth == 2 then g.px(x + c.hx, 9 + c.hy, "#c05050") end
    end
  end
end }
local function P(o)
  o.hx, o.tx, o.hy, o.ty, o.legs, o.nohands = 0, 0, o.hy or 0, o.ty or 0, "stand", o.hands ~= nil
  o.tag = "pose"
  return o
end
local POSES = {
  -- canta: braccia aperte, respiro
  { P { hands = { 7.4, 13.6 }, mouth = 1 }, P { hands = { 8, 12.6 }, mouth = 2, hy = -1 }, P { hands = { 8.2, 12 }, mouth = 2, hy = -1, ty = -1 }, P { hands = { 7.8, 13 }, mouth = 1 } },
  -- ascolta: mani basse, giunte; occhi chiusi
  { P { hands = { 3, 16.4 } }, P { hands = { 1.8, 16.6 }, hy = 1 }, P { hands = { 1.8, 16.6 }, hy = 1, blink = true }, P { hands = { 1.8, 16.8 }, hy = 1, ty = 1, blink = true } },
  -- si gira: di spalle, poi verso di te
  { P { dir = "n" }, P { dir = "ne" }, P { dir = "e" }, P { dir = "se" }, P {} },
  -- alza la testa: le mani salgono, poi canta forte
  { P { hands = { 2, 16.4 }, hy = 1, blink = true }, P { hands = { 4.6, 14.6 } }, P { hands = { 7.6, 10.6 }, hy = -1, mouth = 1 }, P { hands = { 8.4, 8.8 }, hy = -1, ty = -1, mouth = 2 } },
  -- abbassa le mani
  { P { hands = { 7.8, 11 }, mouth = 1 }, P { hands = { 7.6, 13 } }, P { hands = { 7, 15 } }, P { hands = { 6, 16.4 }, hy = 1 }, P { hands = { 5.4, 17 }, hy = 1, blink = true }, P { hands = { 5.4, 17 }, hy = 1, ty = 1 } },
}
local poses = Image(FW * 6, FH * #POSES, ColorMode.RGB)
for r, row in ipairs(POSES) do for i, f in ipairs(row) do
  poses:drawImage(girl(frame(POSED, i - 1, f, f.dir or "s")), Point((i - 1) * FW, (r - 1) * FH))
end end
poses:saveAs(ANIM .. "boss2_prima_voce.png")
local jh = io.open(ANIM .. "boss2_prima_voce.json", "w")
jh:write([[{"w":22,"h":30,"anims":{"canta":{"row":0,"n":4,"ms":150},"ascolta":{"row":1,"n":4,"ms":200},"gira":{"row":2,"n":5,"ms":100},"alza":{"row":3,"n":4,"ms":200},"abbassa":{"row":4,"n":6,"ms":130},"f1_idle":{"row":0,"n":1,"ms":1000}}}]] .. "\n")
jh:close()

-- ─── Luce ───────────────────────────────────────────────────────────────

local C = 28
local fx = Image(C * 4, C * 2, ColorMode.RGB)
local function put(img, x, y, c, a)
  x, y = floor(x), floor(y)
  if x < 0 or y < 0 or x >= img.width or y >= img.height then return end
  c = K.col(c)
  a = a or 1
  local o = img:getPixel(x, y)
  if a < 1 and pc.rgbaA(o) > 0 then
    c = { K.lerp(pc.rgbaR(o), c[1], a), K.lerp(pc.rgbaG(o), c[2], a), K.lerp(pc.rgbaB(o), c[3], a) }
    a = 1
  end
  img:drawPixel(x, y, pc.rgba(floor(min(255, c[1]) + 0.5), floor(min(255, c[2]) + 0.5), floor(min(255, c[3]) + 0.5), floor(a * 255 + 0.5)))
end

-- Una forma per distanza (negativa = dentro) diventa nucleo chiaro, corpo e bordo scuro.
local function glyph(cx, cy, inside, cols)
  for y = 0, C - 1 do for x = 0, C - 1 do
    if inside(x, y) then
      local rim = not inside(x - 1, y) or not inside(x, y - 1)
      put(fx, cx + x, cy + y, rim and cols[1] or cols[2])
    else
      for _, o in ipairs { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
        if inside(x + o[1], y + o[2]) then put(fx, cx + x, cy + y, cols[3]) break end
      end
    end
  end end
end
local function note(x, y)
  -- Testa inclinata, gambo e una coda: una croma alta 19 pixel.
  local u, v = x - 10.5, y - 19.5
  local a, b = u * 0.9 + v * -0.42, u * 0.42 + v * 0.9
  if (a / 4.6) ^ 2 + (b / 3.3) ^ 2 < 1 then return true end
  if x >= 13 and x <= 14 and y >= 4 and y <= 19 then return true end
  return x > 14 and x <= 19 and abs(y - (4.5 + (x - 14) * 1.1)) < 1.6 or x >= 18 and x <= 19 and y > 9 and y <= 13
end
glyph(0, 0, note, { "#5a5850", "#201f20", "#8c8a86" })
glyph(C, 0, note, { "#fffaf0", "#ffcf5c", "#7a5228" })
glyph(C * 2, 0, note, { "#fffaf0", "#6fd6ff", "#28427e" })
local GOLDEN = { "#fffaf0", "#ffcf5c", "#7a5228" }
glyph(0, C, function(x, y)
  if (x >= 8 and x <= 9 or x >= 18 and x <= 19) and y >= 3 and y <= 13 then return true end
  local d = sqrt((x - 13.5) ^ 2 + (y - 13) ^ 2)
  return y > 12 and d > 4 and d < 6.4 or x >= 13 and x <= 14 and y > 17 and y <= 25
end, GOLDEN)
glyph(C, C, function(x, y)
  local d = sqrt((x - 22) ^ 2 + (y - 4) ^ 2)
  if x >= 5 and x <= 6 and y >= 5 and y <= 24 then return true end
  if y >= 23 and y <= 24 and x >= 5 and x <= 21 then return true end
  if abs(y - (5 - 2.4 * sin((x - 5) / 16 * PI) + (x - 5) * 0.1)) < 1 and x >= 5 and x <= 22 then return true end
  if x >= 21 and x <= 22 and y >= 6 and y <= 24 then return true end
  return x > 6 and x < 21 and (x == 10 or x == 14 or x == 18) and y > 5 and y < 23 and d > 0
end, GOLDEN)
glyph(C * 2, C, function(x, y)
  local t = (y - 4) / 17
  if t < 0 then return abs(x - 13.5) < 1.6 and y >= 1 end
  if t <= 1 then return abs(x - 13.5) < 4 + 5.5 * t ^ 2.2 end
  return y <= 24 and abs(x - 13.5) < 2.2
end, GOLDEN)
glyph(C * 3, C, function(x, y)
  local t = (y - 3) / 21
  if t < 0 or t > 1 then return false end
  local w = 3.4 + 6 * t
  if abs(x - 13.5) > w then return false end
  if y > 20 or abs(x - 13.5) > w - 1.8 or y < 5 then return true end
  return abs((x - 13.5) - (20 - y) * 0.34) < 0.9
end, GOLDEN)
fx:saveAs(ANIM .. "prima_voce_fx.png")

-- ─── La Navata prima dell'acqua ─────────────────────────────────────────

local nave = Image { fromFile = ROOT .. "art/aseprite/src/navata_vuota.png" }
local out = Image(480, 270, ColorMode.RGB)
local PANES = { "#ffcf5c", "#6fd6ff", "#c4a6ff", "#d0504a", "#ffcf5c", "#569c7e", "#6fd6ff", "#c4a6ff" }
-- Vetro del rosone in coordinate −1…1: indice del colore, forza (nil = piombo o fuori).
local function rose(u, v, lead)
  local d = sqrt(u * u + v * v)
  if d > 1 then return nil end
  if d < 0.2 then return "#fffbe0", 1 end
  if d < 0.2 + lead then return nil end
  local a = (math.atan(v, u) / (2 * PI) * 8 + 8.5) % 8
  local k, q = floor(a), abs(a % 1 - 0.5)
  if (0.5 - q) * d * 0.785 < lead * 0.55 then return nil end
  if abs(d - 0.62) < lead * 0.5 then return nil end
  if d > 0.62 then return PANES[(k + 3) % 8 + 1], 0.9 end
  return PANES[k + 1], 1
end
for y = 0, 269 do for x = 0, 479 do
  local p = nave:getPixel(x, y)
  local floorish = x >= 16 and x < 464 and y >= 22 and y < 254
  -- Luce dall'alto: il pavimento è più chiaro in mezzo che ai bordi.
  local k = floorish and 1.2 + 0.42 * max(0, 1 - sqrt(((x - 240) / 250) ^ 2 + ((y - 120) / 150) ^ 2)) or 1.25
  -- Il tappeto resta scuro: il rosa vivo è solo dei colpi.
  if pc.rgbaR(p) > pc.rgbaB(p) * 1.3 and pc.rgbaR(p) < 150 then k = 0.86 end
  put(out, x, y, { pc.rgbaR(p) * k + 1, pc.rgbaG(p) * k + 2, pc.rgbaB(p) * k + 3 })
  if floorish then
    -- La luce del rosone, stesa a terra: un velo, con i piombi.
    local u, v = (x + 0.5 - 240) / 128, (y + 0.5 - 134) / 82
    local d = sqrt(u * u + v * v)
    local c, f = rose(u, v, 0.055)
    if c and abs(x - 239.5) > 8 then
      if K.hash(x, y, 5) < min(1, (1 - d) * 6 + 0.35) then put(out, x, y, c, 0.15 * f) end
    end
    -- Acqua ferma, un dito: qualche filo chiaro e il riflesso delle vetrate appena sotto la parete.
    if y > 26 then
      local band = K.hash(floor(y / 3), floor((x + K.hash(floor(y / 3), 1, 2) * 60) / 26), 7)
      if y % 3 == 0 and band > 0.9 and ((x + floor(K.hash(floor(y / 3), 1, 2) * 60)) % 26) < 5 + band * 14 then put(out, x, y, "#aee6f6", 0.2) end
    end
  end
end end
for _, w in ipairs { { 32, "#ffcf5c" }, { 96, "#6fd6ff" }, { 160, "#c4a6ff" }, { 320, "#c4a6ff" }, { 384, "#6fd6ff" }, { 448, "#ffcf5c" } } do
  for y = 24, 74 do for dx = -4, 4 do
    local a = (1 - (y - 24) / 50) * (1 - abs(dx) / 5.5) * 0.34
    if (y + floor(K.hash(y // 2, w[1], 3) * 3)) % 5 ~= 0 then put(out, w[1] + dx + floor(sin(y * 0.7) + 0.5), y, w[2], a) end
  end end
end
-- Il rosone, in mezzo alla parete.
for y = 0, 27 do for x = 226, 253 do
  local u, v = (x + 0.5 - 240) / 11, (y + 0.5 - 14) / 11
  local d = sqrt(u * u + v * v)
  if d <= 1.24 then
    local c, f = rose(u, v, 0.12)
    if d > 1.12 then put(out, x, y, "#4a5f8c") elseif d > 1 then put(out, x, y, v < 0 and "#a8bfe0" or "#7288b4")
    elseif c then put(out, x, y, c) else put(out, x, y, "#0c0f1e") end
  end
end end
out:saveAs(ROOT .. "godot/assets/env/silenzio_navata.png")
return "ok " .. sheet.width .. "x" .. sheet.height
