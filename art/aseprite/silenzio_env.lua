-- Ambiente del Silenzio (docs/plan/silenzio-art.md). In Aseprite: dofile di questo file.
-- Una pagina nera senza muri: il bordo è un pentagramma, e il rigo di mezzo è la nota tenuta.
-- Esce in godot/assets/env/ (view/silenzio_env.gd):
--   silenzio_page.png      480×270, pavimento e bordo (le stanze del Silenzio sono tutte 1×1)
--   silenzio_memories.png  quattro ricordi 224×116 in fila: Navata, Canneto, Biblioteca, Campanile. Riga 1 a colori, con
--                          nell'alfa quanto quel punto è nel cuore del ricordo; riga 2 spenti, con i bordi sfrangiati
--   silenzio_props.png     colonne dei quattro livelli, fonte, cuscino e lanterna dell'Anticamera; silenzio_env.json i loro rettangoli
--   silenzio_shop.png      480×270, tappeto della bottega e lastre sotto la fonte (Anticamera)
--   silenzio_organ.png, silenzio_bell.png   canne e campana spente, stesse misure degli originali
-- I ricordi sono fatti con i pezzi veri dei quattro livelli: va rifatto dopo navata_env, canneto_env, biblioteca_env o campanile_env.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sqrt, PI = K.hash, math.floor, math.max, math.min, math.abs, math.sqrt, math.pi
local pc = app.pixelColor
local PAGE = K.ramp { "#0b0b0d", "#0e0e10", "#131314", "#18181a", "#1f1e20", "#2a2928" }
local CHALK = K.ramp { "#121214", "#262524", "#3a3936", "#5a5850", "#8c8a86", "#b9b5aa", "#d8d4c8" }
local BONE, NOTE = "#d8d4c8", "#fffaf0"

local function cloud(x, y, n)
  local x0, y0 = floor(x), floor(y)
  local a, b = K.smooth(0, 1, x - x0), K.smooth(0, 1, y - y0)
  local t = K.lerp(hash(x0, y0, n), hash(x0 + 1, y0, n), a)
  return K.lerp(t, K.lerp(hash(x0, y0 + 1, n), hash(x0 + 1, y0 + 1, n), a), b)
end
local function put(img, x, y, c, a)
  x, y = floor(x), floor(y)
  if x < 0 or y < 0 or x >= img.width or y >= img.height then return end
  c = K.col(c)
  a = a or 1
  if a < 1 then
    local o = img:getPixel(x, y)
    c = { K.lerp(pc.rgbaR(o), c[1], a), K.lerp(pc.rgbaG(o), c[2], a), K.lerp(pc.rgbaB(o), c[3], a) }
  end
  img:drawPixel(x, y, pc.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), 255))
end
-- Gesso: il colore se ne va, resta un grigio che tende all'osso, un poco schiarito.
local function chalk(r, g, b, lift)
  local l = 0.3 * r + 0.59 * g + 0.11 * b
  local k = 0.9
  local function f(v, t, to) return floor(min(255, (v * (1 - k) + l * t * k) * (1 - lift) + to * lift) + 0.5) end
  return f(r, 1.02, 140), f(g, 1.0, 138), f(b, 0.94, 134)
end

-- ─── La pagina ───────────────────────────────────────────────────────────────────────────────────────────────────

local X0, Y0, X1, Y1 = 16, 22, 464, 254
local page = Image(480, 270, ColorMode.RGB)
for y = 0, 269 do for x = 0, 479 do
  local inside = x >= X0 and x < X1 and y >= Y0 and y < Y1
  local v = 0.36 + (cloud(x / 40, y / 26, 1) - 0.5) * 0.34 + (cloud(x / 9, y / 6, 2) - 0.5) * 0.16
  if inside then
    -- Chiarore ai bordi, come se appena fuori la pagina fosse bianca.
    local e = min(x - X0, X1 - 1 - x, y - Y0, Y1 - 1 - y)
    put(page, x, y, K.shade(PAGE, max(0, min(1, v)), x, y, 0.4))
    if e < 24 then
      local m = (1 - e / 24) ^ 2 * 0.2 * (0.5 + cloud(x / 14, y / 14, 7))
      put(page, x, y, BONE, m)
    end
  else
    put(page, x, y, K.shade(PAGE, v * 0.35, x, y, 0.3))
  end
end end
-- Fibre della carta.
for i = 1, 90 do
  local x, y, l = X0 + 6 + hash(i, 1, 21) * 430, Y0 + 6 + hash(i, 2, 21) * 218, 3 + hash(i, 3, 21) * 7
  local s = (hash(i, 4, 21) - 0.5) * 1.2
  for t = 0, l do put(page, x + t, y + t * s, BONE, 0.05 + 0.04 * hash(i, 5, 21)) end
end
-- Righi cancellati: cinque linee passate via con la mano, e qualche testa di nota che si indovina ancora.
for n, q in ipairs { { 196, 52, 96 }, { 236, 104, 120 }, { 150, 150, 84 }, { 262, 172, 78 }, { 196, 222, 104 }, { 40, 128, 60 }, { 392, 142, 58 } } do
  local x0, y0, w = q[1], q[2], q[3]
  for r = 0, 4 do for t = 0, w do
    local keep = cloud((x0 + t) / 11, y0 / 7 + r * 0.6, 30 + n)
    local a = max(0, keep - 0.38) * 0.42 * min(1, t / 12, (w - t) / 12)
    if a > 0 then put(page, x0 + t, y0 + r * 4, BONE, a) end
  end end
  for k = 1, 4 do
    local cx, cy = floor(x0 + 10 + hash(k, n, 41) * (w - 20)), y0 + floor(hash(k, n, 42) * 8) * 2
    for j = -2, 2 do for i = -3, 3 do
      if (i / 3.2) ^ 2 + ((j + i * 0.3) / 2.2) ^ 2 <= 1 then put(page, cx + i, cy + j, BONE, 0.05 + 0.05 * hash(cx + i, cy + j, 43)) end
    end end
    for j = 3, 11 do put(page, cx + 3, cy - j + 2, BONE, 0.06) end
  end
end
-- Macchie di gesso, dove qualcuno ha battuto il cancellino.
for n = 1, 7 do
  local cx, cy, r = X0 + 30 + hash(n, 1, 51) * 390, Y0 + 24 + hash(n, 2, 51) * 184, 7 + hash(n, 3, 51) * 9
  for y = -r, r do for x = -r * 1.6, r * 1.6 do
    local d = sqrt((x / 1.6) ^ 2 + y * y) / r
    if d < 1 and hash(floor(cx + x), floor(cy + y), 52) < (1 - d) * 0.5 then put(page, cx + x, cy + y, BONE, 0.09) end
  end end
end
-- Il bordo: cinque righi che girano attorno. Quello di mezzo è intero, e bianco.
for n = 0, 4 do
  local o = 4 + n * 3
  local held = n == 2
  local function dot(x, y, along, seed)
    if held then
      put(page, x, y, NOTE)
    elseif cloud(along / 9, n * 3.7 + seed, 61) > 0.3 then
      put(page, x, y, K.shade(CHALK, 0.36 + cloud(along / 23, n * 2.1 + seed, 62) * 0.26, x, y, 0.3))
    end
  end
  for x = X0 - o, X1 - 1 + o do dot(x, Y0 - o, x, 1) dot(x, Y1 - 1 + o, x, 11) end
  for y = Y0 - o + 1, Y1 - 2 + o do dot(X0 - o, y, y, 21) dot(X1 - 1 + o, y, y, 31) end
end
-- Un filo di luce ai lati della nota.
do
  local o = 10
  for _, d in ipairs { -1, 1 } do
    for x = X0 - o, X1 - 1 + o do put(page, x, Y0 - o + d, NOTE, 0.16) put(page, x, Y1 - 1 + o + d, NOTE, 0.16) end
    for y = Y0 - o, Y1 - 1 + o do put(page, X0 - o + d, y, NOTE, 0.16) put(page, X1 - 1 + o + d, y, NOTE, 0.16) end
  end
end
page:saveAs(ENV .. "silenzio_page.png")

-- ─── I quattro ricordi ───────────────────────────────────────────────────────────────────────────────────────────

local MW, MH = 224, 116
-- Dove sta la meccanica di ogni ricordo, dentro il suo quarto di stanza (data/json/rooms_gd.json, soglia).
local AT = { { 96, 58 }, { 128, 58 }, { 96, 58 }, { 128, 58 } }
local function level(name)
  local f = io.open(ENV .. name .. "_env.json")
  local info = json.decode(f:read("a"))
  f:close()
  return { tiles = Image { fromFile = ENV .. name .. "_tiles.png" }, props = Image { fromFile = ENV .. name .. "_props.png" }, info = info }
end
local function blit(img, src, sx, sy, w, h, x, y, a)
  for j = 0, h - 1 do for i = 0, w - 1 do
    local c = src:getPixel(sx + i, sy + j)
    local al = pc.rgbaA(c) / 255
    if al > 0 then put(img, x + i, y + j, { pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c) }, al * (a or 1)) end
  end end
end
local function tile(img, L, name, x, y, seed)
  local list = L.info.tiles[name]
  local k = list[1 + floor(hash(x, y, seed or 5) * #list) % #list]
  blit(img, L.tiles, k * 16, 0, 16, 16, x, y)
end
local function ground(L, choose)
  local img = Image(MW, MH, ColorMode.RGB)
  for y = 0, MH - 1, 16 do for x = 0, MW - 1, 16 do tile(img, L, choose(x, y, hash(x, y, 71)), x, y) end end
  return img
end
local function prop(img, L, name, x, y, a)
  local r = L.info.props[name]
  blit(img, L.props, r[1], r[2], r[3], r[4], floor(x - r[5]), floor(y - r[6]), a)
end

local mem = {}
-- Navata: lastre, la vasca, e a terra il riflesso di una vetrata che qui non c'è.
do
  local L = level("navata")
  local img = ground(L, function(x, y, h)
    if x >= 32 and x < 160 and y >= 32 and y < 80 then return h < 0.5 and "wet" or "clean" end
    return h < 0.6 and "clean" or h < 0.78 and "worn" or h < 0.9 and "moss" or "cracked"
  end)
  local GLASS = { "#7a2c3c", "#8a6a2c", "#2c5a86", "#2c6a58", "#5a3a7a" }
  local cx, cy, r = 176, 62, 40
  for y = -r, r do for x = -r, r do
    -- Un rosone proiettato di sbieco.
    local u, v = (x + y * 0.35) / r, y / (r * 0.82)
    local d = sqrt(u * u + v * v)
    if d < 1 then
      local a = (math.atan(v, u) / PI + 1) * 6
      local ring = d < 0.26 and 0 or d < 0.62 and 1 or 2
      local lead = abs(d - 0.26) < 0.03 or abs(d - 0.62) < 0.03 or d > 0.95 or (ring > 0 and abs(a - floor(a + 0.5)) * d < 0.05)
      if not lead then put(img, cx + x, cy + y, GLASS[1 + (floor(a) * (ring + 1) + ring) % 5], 0.46 - 0.22 * cloud(x / 6, y / 5, 81)) end
    end
  end end
  local px, py = AT[1][1], AT[1][2]
  for y = -15, 15 do for x = -53, 53 do
    local function el(rx, ry) return (x / rx) ^ 2 + (y / ry) ^ 2 end
    if el(50, 12) <= 1 then
      put(img, px + x, py + y, el(47, 10) <= 1 and "#0f2a3a" or "#1f5a74")
      if el(46, 9.4) <= 1 and cloud((px + x) / 9, y / 1.6, 83) > 0.66 then put(img, px + x, py + y, "#1f5a74", 0.6) end
    elseif el(52, 13.6) <= 1 then
      put(img, px + x, py + y, y < 0 and "#0a1a26" or "#54748a")
    end
  end end
  mem[1] = img
end
-- Canneto: mattoni blu, un canale spento, ottone colato.
do
  local L = level("canneto")
  local img = ground(L, function(x, y, h)
    if y == 80 then return "duct_h" end
    if y == 32 and x > 40 and x < 200 then return "brass" end
    return h < 0.5 and "clean" or h < 0.7 and "worn" or h < 0.8 and "verd" or h < 0.9 and "soot" or "sprout"
  end)
  mem[2] = img
end
-- Biblioteca: assi, la guida verde, schede cadute.
do
  local L = level("biblioteca")
  -- Listoni 16×8 a file sfalsate, come li posa il gioco.
  local img = Image(MW, MH, ColorMode.RGB)
  local planks = L.info.tiles.plank
  for row = 0, 14 do
    local x, n = -16 * floor(hash(row, 1, 92) * 4), 0
    while x < MW do
      local len = 16 * (2 + floor(hash(row, n, 93) * 4))
      local k = planks[1 + (floor(hash(row, n, 94) * 3) * 2 + n % 2) % #planks]
      for i = 0, len - 16, 16 do blit(img, L.tiles, k * 16, 0, 16, 8, x + i, row * 8) end
      for j = 0, 7 do put(img, x + len - 1, row * 8 + j, "#0e0b0c") end
      x, n = x + len, n + 1
    end
  end
  local top, mid, left, corner = L.info.tiles.rug_top[1], L.info.tiles.rug_mid, L.info.tiles.rug_left[1], L.info.tiles.rug_corner[1]
  local function rug(k, x, y, fx, fy)
    for j = 0, 15 do for i = 0, 15 do
      local c = L.tiles:getPixel(k * 16 + (fx and 15 - i or i), fy and 15 - j or j)
      if pc.rgbaA(c) > 0 then put(img, x + i, y + j, { pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c) }, pc.rgbaA(c) / 255) end
    end end
  end
  for i = 0, 9 do for j = 0, 3 do
    local x, y, ex, ey = 32 + i * 16, 26 + j * 16, i == 0 or i == 9, j == 0 or j == 3
    rug(ex and ey and corner or ey and top or ex and left or mid[1 + (i + j) % #mid], x, y, i == 9, j == 3)
  end end
  for i = 1, 16 do
    local n = i % 5 == 0 and "quill" or i % 3 == 0 and "scrap" or "card"
    local list = L.info.tiles[n]
    local k = list[1 + i % #list]
    blit(img, L.tiles, k * 16, 0, 16, 16, floor(4 + hash(i, 1, 91) * 200), floor(2 + hash(i, 2, 91) * 96))
  end
  mem[3] = img
end
-- Campanile: l'intonaco della volta e quel che resta dell'affresco.
do
  local L = level("campanile")
  local img = ground(L, function(x, y, h)
    if h < 0.16 then return "stars" end
    return h < 0.62 and "clean" or h < 0.86 and "peeled" or h < 0.94 and "brick" or "crack"
  end)
  prop(img, L, "fresco", AT[4][1], AT[4][2] + 2)
  mem[4] = img
end

local sheet = Image(MW * 4, MH * 2, ColorMode.RGB)
for n = 1, 4 do
  local mx, my = AT[n][1], AT[n][2]
  for y = 0, MH - 1 do for x = 0, MW - 1 do
    local c = mem[n]:getPixel(x, y)
    local r, g, b = pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c)
    local d = sqrt(((x - mx) / 1.75) ^ 2 + (y - my) ^ 2) / 66
    d = d + (cloud(x / 15, y / 11, n * 7) - 0.5) * 0.62 + (cloud(x / 5, y / 4, n * 7 + 1) - 0.5) * 0.16
    local core = max(0.16, min(1, 1.25 - d * 0.75))
    -- Verso il centro della stanza ogni ricordo finisce strappato: fra l'uno e l'altro resta la pagina.
    local inner = min(n % 2 == 1 and MW - 1 - x or x, n <= 2 and MH - 1 - y or y)
    local torn = inner < 1 + 13 * cloud(x / 9, y / 9, n * 7 + 2) + 3 * hash(x, y, 102)
    if not torn then sheet:drawPixel((n - 1) * MW + x, y, pc.rgba(r, g, b, floor(core * 255 + 0.5))) end
    -- Spento: solo il cuore, a puntini verso l'orlo.
    local k = K.smooth(0.62, 0.98, core)
    if not torn and k > hash(x, y, 101) * 0.85 + 0.08 then
      local cr, cg, cb = chalk(r, g, b, 0.03)
      sheet:drawPixel((n - 1) * MW + x, MH + y, pc.rgba(cr, cg, cb, floor(70 + 110 * k)))
    end
  end end
end
sheet:saveAs(ENV .. "silenzio_memories.png")

-- ─── Le due colonne ──────────────────────────────────────────────────────────────────────────────────────────────

-- Nella Soglia una della Navata e una del Canneto, a colori e spente; nell'Anticamera una della Biblioteca e una del Campanile, solo spente.
local props = Image(300, 60, ColorMode.RGB)
local rects = {}
for n, q in ipairs { { "navata", "column_m_moss", "stone" }, { "canneto", "column_m_0", "brass" }, { "biblioteca", "column_0", "wood" }, { "campanile", "column_0", "vault" } } do
  local L = level(q[1])
  local r = L.info.props[q[2]]
  for off = n > 2 and 1 or 0, 1 do
    local x0 = n > 2 and 96 + (n - 3) * 24 or (n - 1) * 48 + off * 24
    for y = 0, r[4] - 1 do for x = 0, r[3] - 1 do
      local c = L.props:getPixel(r[1] + x, r[2] + y)
      if pc.rgbaA(c) > 0 then
        if off == 1 then
          local cr, cg, cb = chalk(pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c), 0.05)
          c = pc.rgba(cr, cg, cb, pc.rgbaA(c))
        end
        props:drawPixel(x0 + x, y, c)
      end
    end end
    rects[#rects + 1] = string.format('"%s%s": [%d, 0, %d, %d, %d, %d]', q[3], off == 1 and "_off" or "", x0, r[3], r[4], r[5], r[6])
  end
end

-- ─── L'Anticamera: bottega e fonte ───────────────────────────────────────────────────────────────────────────────

-- Le uniche due cose rimaste intere, quindi le uniche a colori. Tappeto e lastre stanno in silenzio_shop.png (480×270, a terra).
local function px(img, x, y, ramp, v, d)
  local c = K.shade(ramp, max(0, min(1, v)), x, y, d or 0.5)
  img:drawPixel(x, y, pc.rgba(floor(c[1]), floor(c[2]), floor(c[3]), 255))
end
do
  local shop = Image(480, 270, ColorMode.RGB)
  -- Lastre della Navata sotto la fonte, strappate tutt'attorno.
  local L = level("navata")
  local slab = ground(L, function(x, y, h) return h < 0.62 and "clean" or h < 0.8 and "worn" or h < 0.92 and "moss" or "cracked" end)
  for y = 0, MH - 1 do for x = 0, MW - 1 do
    local d = sqrt(((x - 112) / 74) ^ 2 + ((y - 58) / 36) ^ 2)
    if d + (cloud(x / 8, y / 8, 121) - 0.5) * 0.5 + (hash(x, y, 122) - 0.5) * 0.12 < 0.94 then
      shop:drawPixel(128 + x, 132 + y, slab:getPixel(x, y))
    end
  end end
  -- Tappeto da ambulante: bordo di vino, fondo scuro con un pentagramma tessuto, frange ai due capi.
  local X0, Y0, RW, RH = 172, 98, 136, 42
  for y = 0, RH - 1 do for x = 0, RW - 1 do
    local e = min(x, y, RW - 1 - x, RH - 1 - y)
    local weave = ((x + y) % 2) * 0.05 + (cloud(x / 7, y / 7, 123) - 0.5) * 0.12
    if e == 0 then px(shop, X0 + x, Y0 + y, K.WINE, 0.12)
    elseif e < 5 then px(shop, X0 + x, Y0 + y, K.WINE, 0.27 + weave + ((x + y) % 8 < 2 and 0.12 or 0))
    elseif e == 5 then px(shop, X0 + x, Y0 + y, K.GOLD, 0.40 + weave)
    else
      local staff = (y - 13) % 4 == 0 and y >= 13 and y <= 29 and x > 9 and x < RW - 10
      if staff then px(shop, X0 + x, Y0 + y, K.GOLD, 0.24 + weave) else px(shop, X0 + x, Y0 + y, K.WOOD, 0.20 + weave) end
    end
  end end
  for y = 1, RH - 2, 2 do for i = 1, 3 + floor(hash(y, 1, 124) * 2) do
    px(shop, X0 - i, Y0 + y, K.GOLD, 0.44 - i * 0.05)
    px(shop, X0 + RW - 1 + i, Y0 + y, K.GOLD, 0.40 - i * 0.05)
  end end
  shop:saveAs(ENV .. "silenzio_shop.png")
end
local function add(name, x0, y0, w, h, ax, ay) rects[#rects + 1] = string.format('"%s": [%d, %d, %d, %d, %d, %d]', name, x0, y0, w, h, ax, ay) end
local INKC = pc.rgba(8, 10, 20, 255)
local function outline(x0, y0, w, h)
  local add2 = {}
  for y = 0, h - 1 do for x = 0, w - 1 do
    local function on(i, j) return i >= 0 and j >= 0 and i < w and j < h and pc.rgbaA(props:getPixel(x0 + i, y0 + j)) > 0 end
    if not on(x, y) and (on(x - 1, y) or on(x + 1, y) or on(x, y - 1) or on(x, y + 1)) then add2[#add2 + 1] = { x0 + x, y0 + y } end
  end end
  for _, q in ipairs(add2) do props:drawPixel(q[1], q[2], INKC) end
end
-- Fonte: una vasca di pietra vista di tre quarti, piena e poi asciutta.
for k = 0, 1 do
  local x0, cx, cy = 148 + k * 56, 27, 14
  for y = 1, 34 do for x = 1, 54 do
    local u = (x - cx) / 25
    local rim = u * u + ((y - cy) / 11) ^ 2
    local inner = ((x - cx) / 20) ^ 2 + ((y - cy) / 7.6) ^ 2
    local light = 0.54 - u * 0.2
    if inner <= 1 then
      local deep = ((x - cx) / 20) ^ 2 + ((y - cy + 3) / 7.6) ^ 2
      if deep > 1 and y > cy - 4 then px(props, x0 + x, y, K.STONE, 0.58 - u * 0.1)
      elseif y < cy - 4 then px(props, x0 + x, y, K.STONE, 0.18)
      elseif k == 0 then px(props, x0 + x, y, K.COLD, 0.34 + 0.2 * cloud(x / 5, y / 1.5, 125) + (y - cy) * 0.02)
      else px(props, x0 + x, y, K.STONE, 0.20 + 0.12 * cloud(x / 4, y / 3, 126)) end
    elseif rim <= 1 then
      px(props, x0 + x, y, K.STONE, light + 0.12 + (floor((math.atan((y - cy) / 11, u) + PI) * 3.2) % 2) * 0.05)
    elseif y > cy and abs(u) < 1 then
      -- Il fianco, a conci, che si stringe verso il piede.
      local edge = cy + 11 * sqrt(1 - u * u)
      local d = y - edge
      local lim = 25 - d * 0.5
      if d >= 0 and d < 9 and abs(x - cx) < lim then
        local seam = floor((math.asin(u) + 2) * 5.5 + (d > 4 and 0.5 or 0)) ~= floor((math.asin(max(-1, u - 0.04)) + 2) * 5.5 + (d > 4 and 0.5 or 0))
        px(props, x0 + x, y, K.STONE, light - 0.22 - d * 0.012 - (seam and 0.14 or 0) - (d >= 4 and d < 5 and 0.12 or 0) + (d < 1 and 0.12 or 0))
      end
    end
  end end
  outline(x0, 0, 56, 36)
  add("fount_" .. k, x0, 0, 56, 36, 28, 19)
end
-- Cuscino della merce e lanterna.
for y = 0, 8 do for x = 0, 19 do
  local u, v = (x - 9.5) / 9.6, (y - 4) / 4.4
  if u ^ 4 + v ^ 4 <= 1 then px(props, 262 + x, 1 + y, K.IVORY, 0.42 - v * 0.2 - u * 0.1 - (y == 6 and 0.18 or 0)) end
end end
for _, q in ipairs { { 0, 1 }, { 19, 1 }, { 0, 7 }, { 19, 7 } } do px(props, 262 + q[1], 1 + q[2], K.GOLD, 0.7) end
outline(261, 0, 22, 11)
add("cushion", 261, 0, 22, 11, 11, 5)
for y = 0, 14 do for x = 0, 8 do
  local d = abs(x - 4)
  if y < 3 then if (y == 0 and d < 2) or (y > 0 and d == 2) then px(props, 286 + x, 1 + y, K.BRASS, 0.6) end
  elseif y < 5 then if d < y - 1 then px(props, 286 + x, 1 + y, K.BRASS, 0.7 - d * 0.08) end
  elseif y < 12 then
    if d == 4 or d == 0 and y < 6 then px(props, 286 + x, 1 + y, K.BRASS, 0.5) elseif d < 4 then px(props, 286 + x, 1 + y, K.FIRE, 0.92 - d * 0.1 - abs(y - 9) * 0.06) end
  elseif d < 5 then px(props, 286 + x, 1 + y, K.BRASS, y == 12 and 0.72 or 0.42) end
end end
outline(285, 0, 11, 17)
add("lantern", 285, 0, 11, 17, 5, 15)

props:saveAs(ENV .. "silenzio_props.png")
local f = io.open(ENV .. "silenzio_env.json", "w")
f:write('{"tiles": {}, "walls": {}, "props": {' .. table.concat(rects, ", ") .. '}}\n')
f:close()

-- ─── Canne e campana spente ──────────────────────────────────────────────────────────────────────────────────────

for _, q in ipairs { { "canneto_organ", "silenzio_organ" }, { "tolls_bell", "silenzio_bell" } } do
  local img = Image { fromFile = ENV .. q[1] .. ".png" }
  for it in img:pixels() do
    local c = it()
    if pc.rgbaA(c) > 0 then
      local r, g, b = chalk(pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c), 0.05)
      it(pc.rgba(r, g, b, pc.rgbaA(c)))
    end
  end
  img:saveAs(ENV .. q[2] .. ".png")
end
return "ok"
