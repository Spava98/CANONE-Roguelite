-- Oggetti delle stanze d'incontro (docs/plan/sagrato-desolato.md §3, §15), con il kit «lume»:
--   aseprite -b --script art/aseprite/incontri.lua
-- Leggii della Biblioteca (bianco, chiuso, con la canzone), candela senza fiamma (la fiamma la disegna il gioco, perché si
-- piega), banco del Liutaio, contrabbasso appoggiato e assi della porta sbarrata. Le figure sono in sagrato_npcs.lua, la campana in campanile_env.lua.
-- Esce in godot/assets/env/: incontri.png e incontri.json (rettangoli e ancore, come biblioteca_env.json). Lo legge view/meeting_view.gd.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local OUT = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local floor = math.floor
local WOOD, IVORY, BRASS, WINE, IRON, GOLD = K.WOOD, K.IVORY, K.BRASS, K.WINE, K.BLACK, K.GOLD

local PROPS = {}
local OPT = { rim = "#7f8fb0", warm = "#ffd9a0" }
local function prop(name, W, H, ax, ay, fn)
  local g = K.canvas(W, H, OPT)
  fn(g)
  PROPS[#PROPS + 1] = { name = name, img = g.image(), W = W, H = H, ax = ax, ay = ay }
end

-- Leggio: piede tornito, fusto, piano inclinato. Il libro cambia.
local function stand(g)
  g.lathe { cx = 17, y0 = 35, y1 = 42, w = K.curve { { 0, 5 }, { 0.5, 9 }, { 1, 11 } }, ramp = WOOD, k = 0 }
  g.lathe { cx = 17, y0 = 20, y1 = 36, w = K.curve { { 0, 3 }, { 0.5, 4 }, { 1, 3 } }, ramp = WOOD, k = 0.04 }
  g.plate(14, 27, 6, 2, BRASS, 0.5)
  g.poly({ { 4, 7 }, { 30, 7 }, { 33, 22 }, { 1, 22 } }, WOOD, function(_, y) return y > 19 and 0.8 or 0.5 end)
end
local function open_book(g)
  -- Due pagine con la piega in mezzo e il taglio sotto.
  g.poly({ { 6, 5 }, { 16, 7 }, { 16, 18 }, { 4, 17 } }, IVORY, function(x, y) return 0.86 - (x > 13 and 0.2 or 0) - y * 0.006 end)
  g.poly({ { 17, 7 }, { 28, 5 }, { 30, 17 }, { 17, 18 } }, IVORY, function(x, y) return 0.92 - (x < 19 and 0.26 or 0) - y * 0.006 end)
  for x = 4, 30 do local y = 18 - floor(math.abs(x - 17) / 11) g.px(x, y, IVORY[3], true) g.px(x, y + 1, WINE[3], true) end
end
prop("leggio_bianco", 34, 46, 17, 38, function(g) stand(g) open_book(g) end)
prop("leggio_canto", 34, 46, 17, 38, function(g)
  stand(g) open_book(g)
  -- La canzone: righi d'inchiostro, note, una capolettera d'oro.
  for _, y in ipairs({ 8, 10, 12, 14 }) do
    for x = 7, 14 do g.px(x, y + (x > 10 and 1 or 0), y == 8 and x < 10 and GOLD[4] or IVORY[3], true) end
    for x = 19, 27 do g.px(x, y + (x < 23 and 1 or 0), IVORY[3], true) end
  end
  for i, n in ipairs({ { 11, 9 }, { 8, 12 }, { 13, 13 }, { 20, 9 }, { 23, 11 }, { 26, 9 }, { 21, 14 }, { 25, 13 } }) do
    g.px(n[1], n[2], K.INK, true) g.px(n[1] + 1, n[2], K.INK, true) g.px(n[1] + 1, n[2] - 1, K.INK, true) g.px(n[1] + 1, n[2] - 2, i % 2 == 0 and WINE[4] or K.INK, true)
  end
  g.px(7, 7, GOLD[6], true) g.px(8, 7, GOLD[6], true) g.px(7, 8, GOLD[5], true) g.px(8, 8, GOLD[7], true)
end)
prop("leggio_chiuso", 34, 46, 17, 38, function(g)
  stand(g)
  g.plate(9, 6, 17, 13, WINE, 0.34)
  for x = 9, 25 do g.px(x, 18, IVORY[4], true) end
  for _, c in ipairs({ { 10, 7 }, { 24, 7 }, { 10, 16 }, { 24, 16 } }) do g.px(c[1], c[2], BRASS[4], true) end
  g.plate(9, 11, 17, 2, WOOD, 0.4) g.px(24, 11, BRASS[6], true) g.px(24, 12, BRASS[4], true)
end)
-- Candela su un'asta: la fiamma nasce al punto (6, 7).
prop("candela", 12, 38, 6, 34, function(g)
  g.lathe { cx = 6, y0 = 33, y1 = 36, w = K.curve { { 0, 2 }, { 1, 5 } }, ramp = BRASS, k = -0.1 }
  g.lathe { cx = 6, y0 = 16, y1 = 34, w = function(t) return (t > 0.4 and t < 0.52) and 2.2 or 1.2 end, ramp = BRASS, k = -0.05 }
  g.plate(2, 15, 9, 2, BRASS, 0.62)
  g.lathe { cx = 6, y0 = 8, y1 = 15, w = function() return 2.2 end, ramp = IVORY, k = 0.05 }
  g.px(9, 12, IVORY[5]) g.px(9, 13, IVORY[4])
end)
-- Banco del Liutaio 38×14: morsa, pialla, sgorbia e trucioli.
prop("banco", 46, 36, 23, 28, function(g)
  for _, x in ipairs({ 5, 36 }) do g.plate(x, 20, 5, 14, WOOD, 0.34) end
  g.plate(8, 28, 30, 3, WOOD, 0.26)
  g.plate(2, 11, 42, 6, WOOD, 0.66, function(_, _, i, j) return (i * 3 + j * 7) % 11 == 0 and -0.14 or 0 end)
  g.plate(2, 16, 42, 5, WOOD, 0.44)
  g.plate(4, 14, 5, 9, IRON, 0.6) g.px(6, 23, IRON[6]) g.px(6, 24, IRON[5]) g.px(5, 24, IRON[6]) g.px(7, 24, IRON[6])
  g.plate(30, 8, 9, 4, WOOD, 0.8) g.px(33, 7, IRON[6]) g.px(33, 6, IRON[7]) g.px(37, 7, WOOD[6])
  for i = 0, 5 do g.px(17 + i, 12, i < 3 and WOOD[6] or IRON[7], true) end
  for _, c in ipairs({ { 13, 11 }, { 14, 10 }, { 25, 11 }, { 26, 12 }, { 41, 11 }, { 12, 33 }, { 15, 34 }, { 21, 33 }, { 28, 34 }, { 33, 33 } }) do
    g.px(c[1], c[2], WOOD[7]) g.px(c[1] + 1, c[2], WOOD[6])
  end
end)
-- Contrabbasso appoggiato, senza due corde.
prop("contrabbasso", 26, 56, 13, 48, function(g)
  g.lathe { cx = 13, y0 = 24, y1 = 52, w = K.curve { { 0, 3 }, { 0.12, 8 }, { 0.3, 8.6 }, { 0.45, 6 }, { 0.55, 6.2 }, { 0.75, 11 }, { 0.92, 10.4 }, { 1, 7 } }, ramp = WOOD, k = 0.04 }
  g.limb { x0 = 13, y0 = 6, x1 = 13, y1 = 32, r = 1.7, ramp = IRON, k = 0 }
  g.ball { cx = 13, cy = 4, rx = 2.6, ry = 2.6, ramp = WOOD, k = 0.1 }
  g.px(10, 8, BRASS[6]) g.px(16, 8, BRASS[6]) g.px(10, 11, BRASS[5]) g.px(16, 11, BRASS[5])
  for y = 8, 44 do g.px(12, y, IVORY[4], true) if y > 30 then g.px(14, y, IVORY[3], true) end end
  g.plate(9, 40, 9, 2, WOOD, 0.8)
  for _, s in ipairs({ -1, 1 }) do for y = 34, 40 do g.px(13 + s * (5 + (y % 5 == 0 and 1 or 0)), y, K.INK, true) end end
end)
-- Assi schiodate dalla porta, a terra.
prop("assi", 44, 20, 22, 10, function(g)
  local function plank(x0, y0, x1, y1, v)
    g.poly({ { x0, y0 }, { x1, y1 }, { x1, y1 + 5 }, { x0, y0 + 5 } }, WOOD, function(x, y) return v + ((x + y * 5) % 9 == 0 and -0.12 or 0) end)
    g.px(x0 + 3, y0 + 3, IRON[7]) g.px(x1 - 3, y1 + 2, IRON[7])
  end
  plank(2, 9, 32, 3, 0.46) g.part() plank(10, 4, 41, 12, 0.6)
end)

local SW, x, y, rowH, rects = 256, 0, 0, 0, {}
for _, p in ipairs(PROPS) do
  if x + p.W > SW then x, y, rowH = 0, y + rowH + 1, 0 end
  rects[#rects + 1] = { p = p, x = x, y = y }
  x, rowH = x + p.W + 1, math.max(rowH, p.H)
end
local atlas, js = Image(SW, y + rowH, ColorMode.RGB), {}
for _, r in ipairs(rects) do
  atlas:drawImage(r.p.img, Point(r.x, r.y))
  js[#js + 1] = string.format('"%s":[%d,%d,%d,%d,%d,%d]', r.p.name, r.x, r.y, r.p.W, r.p.H, r.p.ax, r.p.ay)
end
atlas:saveAs(OUT .. "incontri.png")
local f = io.open(OUT .. "incontri.json", "w")
f:write("{" .. table.concat(js, ",") .. "}\n")
f:close()
