-- I segni delle quattro stanze nascoste (docs/plan/segreti.md §5), con il kit «lume»: stanno nella fascia del muro nord, alta 22 px.
--   aseprite -b --script art/aseprite/segreti.lua
-- muro: lastra con quattro note incise (e le stesse note accese); giro: piastra d'ottone con un anello di lumi, disegnati dal
-- gioco; ascolta: scaffale scuro con un solo libro bianco, in cinque pose; ora: lastra con dodici tacche e una in più.
-- passo_<bioma>: il varco che si apre al posto del segno. Esce in godot/assets/env/segreti.png e .json; lo legge view/hidden_view.gd.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local OUT = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local floor = math.floor
-- Pietre scure prese dai muri: blu notte nella Navata, grigio ferro nel Campanile.
local WALL = K.ramp { "#080a1c", "#121832", "#1e2850", "#2c3a6c", "#40528c", "#5c70ac", "#8c9ed0" }
local SLATE = K.ramp { "#0a0c14", "#161a24", "#262c38", "#3a4250", "#525c6c", "#727e8e", "#a0acb8" }
local WOOD, IVORY, BRASS, BLACK = K.WOOD, K.IVORY, K.BRASS, K.BLACK
local OPT = { rim = "#7f8fb0", warm = "#ffd9a0" }

local PROPS = {}
local function prop(name, W, H, ax, ay, fn)
  local g = K.canvas(W, H, OPT)
  fn(g)
  PROPS[#PROPS + 1] = { name = name, img = g.image(), W = W, H = H, ax = ax, ay = ay }
end
local function grain(i, j) return ((i * 7 + j * 13 + (i * j) % 5) % 17 == 0) and -0.12 or 0 end

-- ── Navata: la lastra che canta ──────────────────────────────────────────────
-- Note incise: testa, gambo, e una codetta per distinguerle; ognuna sta a un'altezza diversa, come su un rigo.
local NOTES = { { 9, 13 }, { 24, 10 }, { 39, 12 }, { 54, 8 } }
local function note(g, x, y, head, stem, i)
  for _, p in ipairs({ { 0, 0 }, { 1, 0 }, { 2, 0 }, { -1, 1 }, { 0, 1 }, { 1, 1 }, { 2, 1 }, { 0, 2 }, { 1, 2 }, { -1, 2 } }) do g.px(x + p[1], y + p[2], head, true) end
  for j = 1, 6 do g.px(x + 2, y - j, stem, true) end
  if i % 2 == 0 then g.px(x + 3, y - 5, stem, true) g.px(x + 4, y - 4, stem, true) end
end
local function slab(g, r)
  for i = 0, 3 do g.part() g.plate(1 + i * 15, 1, 15, 19, r, 0.46 + (i % 2) * 0.05, function(_, _, a, b) return grain(a + i * 5, b) end) end
end
prop("muro", 62, 21, 31, 21, function(g)
  slab(g, WALL)
  for i, n in ipairs(NOTES) do
    note(g, n[1] + 1, n[2] + 1, WALL[6], WALL[6], i)
    note(g, n[1], n[2], WALL[1], WALL[1], i)
  end
end)
for i, n in ipairs(NOTES) do
  prop("nota_" .. i, 62, 21, 31, 21, function(g)
    -- Solo la nota, accesa: il bagliore lo mette il gioco.
    local function put(x, y, c) g.fxp(x, y, c) end
    for _, p in ipairs({ { 0, 0 }, { 1, 0 }, { 2, 0 }, { -1, 1 }, { 0, 1 }, { 1, 1 }, { 2, 1 }, { 0, 2 }, { 1, 2 }, { -1, 2 } }) do put(n[1] + p[1], n[2] + p[2], "#ffe9a0") end
    for j = 1, 6 do put(n[1] + 2, n[2] - j, "#ffcf5c") end
    if i % 2 == 0 then put(n[1] + 3, n[2] - 5, "#ffcf5c") put(n[1] + 4, n[2] - 4, "#ffcf5c") end
    put(n[1], n[2], "#fffff4") put(n[1], n[2] + 1, "#fffff4")
  end)
end

-- ── Canneto: la piastra col giro ─────────────────────────────────────────────
prop("giro", 44, 21, 22, 21, function(g)
  g.plate(1, 1, 42, 19, WOOD, 0.36, function(_, _, a, b) return grain(a, b) end)
  g.plate(9, 1, 26, 19, BRASS, 0.46, function(_, _, a, b) return grain(a, b) end)
  for _, c in ipairs({ { 4, 4 }, { 39, 4 }, { 4, 16 }, { 39, 16 } }) do g.px(c[1], c[2], BRASS[6], true) g.px(c[1] + 1, c[2] + 1, BLACK[1], true) end
  -- Disco scuro, così si leggono i lumi.
  for y = 1, 19 do for x = 12, 31 do if (x + 0.5 - 22) ^ 2 + (y + 0.5 - 10.5) ^ 2 < 92 then g.px(x, y, BLACK[1], true) end end end
  -- Solco dell'anello, raggio 7: i lumi stanno qui sopra.
  for a = 0, 355, 5 do
    local x, y = 22 + math.cos(math.rad(a)) * 7, 10.5 + math.sin(math.rad(a)) * 7
    g.px(floor(x), floor(y), BRASS[2], true)
  end
end)

-- ── Biblioteca: il libro bianco ──────────────────────────────────────────────
-- Pose 0-4: fra gli altri, sporge, esce, si apre, aperto.
for pose = 0, 4 do
  prop("ascolta_" .. pose, 50, 21, 25, 21, function(g)
    g.plate(1, 1, 48, 19, WOOD, 0.34)
    g.plate(3, 3, 44, 15, BLACK, 0.1)
    local x, i = 4, 0
    local hs = { 12, 13, 11, 13, 12, 10, 13, 12, 13, 11, 12, 13, 11, 12 }
    while x < 45 do
      i = i + 1
      if x == 22 or x == 23 then x = 28 else
        local w = (i % 3 == 0) and 4 or 3
        if x + w > 46 then w = 46 - x end
        if x < 22 and x + w > 22 then w = 22 - x end
        local h = hs[(i - 1) % #hs + 1]
        g.part()
        g.plate(x, 18 - h, w, h, (i % 4 == 1) and WOOD or BLACK, 0.34 + (i % 2) * 0.1)
        if i % 3 == 1 then g.px(x + 1, 18 - h + 3, BRASS[4], true) end
        x = x + w
      end
    end
    g.part()
    if pose < 3 then
      -- Dorso bianco: sporge verso il basso man mano che esce.
      g.plate(23, 4 + pose, 4, 14, IVORY, 0.86)
      g.px(24, 7 + pose, IVORY[4], true) g.px(25, 7 + pose, IVORY[4], true) g.px(24, 14 + pose, IVORY[4], true) g.px(25, 14 + pose, IVORY[4], true)
    else
      local w = pose == 3 and 5 or 9
      g.poly({ { 25 - w, 5 }, { 25, 7 }, { 25, 19 }, { 25 - w, 17 } }, IVORY, function(px) return px > 22 and 0.72 or 0.94 end)
      g.poly({ { 26, 7 }, { 26 + w, 5 }, { 26 + w, 17 }, { 26, 19 } }, IVORY, function(px) return px < 28 and 0.68 or 0.9 end)
    end
  end)
end

-- ── Campanile: le tacche ─────────────────────────────────────────────────────
-- Dodici posti in due gruppi di sei, poi uno staccato e più lungo. Le tacche accese le disegna il gioco sugli stessi posti.
prop("ora", 66, 21, 33, 21, function(g)
  g.plate(1, 1, 64, 19, SLATE, 0.5, function(_, _, a, b) return grain(a, b) end)
  g.plate(3, 3, 60, 15, SLATE, 0.36, function(_, _, a, b) return grain(a + 3, b) end)
  for i = 0, 12 do
    local x = 6 + i * 4 + (i > 5 and 2 or 0) + (i == 12 and 2 or 0)
    for y = (i == 12 and 4 or 6), (i == 12 and 16 or 14) do
      if i < 12 or y % 3 ~= 0 then g.px(x, y, SLATE[1], true) g.px(x + 1, y, i == 12 and SLATE[6] or SLATE[4], true) end
    end
  end
end)

-- ── Il varco ─────────────────────────────────────────────────────────────────
-- Buio al centro, stipiti della materia del bioma, cocci sulla soglia.
for name, r in pairs({ navata = WALL, canneto = BRASS, biblioteca = WOOD, campanile = SLATE }) do
  prop("passo_" .. name, 38, 25, 19, 21, function(g)
    g.poly({ { 5, 20 }, { 5, 7 }, { 10, 2 }, { 28, 2 }, { 33, 7 }, { 33, 20 } }, r, function(x, y) return 0.5 + grain(x, y) end)
    g.part()
    g.poly({ { 9, 20 }, { 9, 9 }, { 13, 5 }, { 25, 5 }, { 29, 9 }, { 29, 20 } }, BLACK, function(_, y) return 0.02 + y * 0.004 end)
    for i, c in ipairs({ { 4, 20, 4 }, { 31, 19, 4 }, { 9, 22, 2 }, { 27, 22, 3 } }) do g.part() g.plate(c[1], c[2], c[3], 2 + i % 2, r, 0.6) end
  end)
end
table.sort(PROPS, function(a, b) return a.name < b.name end)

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
atlas:saveAs(OUT .. "segreti.png")
local f = io.open(OUT .. "segreti.json", "w")
f:write("{" .. table.concat(js, ",") .. "}\n")
f:close()
