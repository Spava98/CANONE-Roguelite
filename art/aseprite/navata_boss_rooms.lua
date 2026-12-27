-- Le stanze dedicate dei boss e mini-boss della Navata (docs/plan/stanze-boss.md), generate in Aseprite headless:
--   aseprite.exe -b --script art/aseprite/navata_boss_rooms.lua
-- Ogni stanza è un fondale 480×270 dipinto intero (pareti e pavimento), costruito attorno al boss: le sue misure
-- (rotaie, pozze, stalli, corsie, cancellate) sono quelle di godot/data/json/bosses_gd.json e rooms_gd.json.
-- Luce da in alto a sinistra, pavimento mai sopra #2c3a68 (navata-art.md §2), rosa del pericolo mai usato.
-- Esce in godot/assets/env/:
--   boss_<id>.png              il fondale
--   boss_organaro_lit.png      le bocche accese delle canne, da sovrapporre quando l'organo suona
--   boss_acquasantiera_water.png  l'acqua nei canali del battistero (fase 2)
--   boss_props.png             oggetti con contorno; boss_rooms.json: rettangoli, ancore, vetrate e candele

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local OUT = ROOT .. "godot/assets/env/"
local W, H = 480, 270
local X0, Y0, X1, Y1 = 16, 22, 464, 254

-- ─── Colori ─────────────────────────────────────────────────────────────

local function hex(s)
  if type(s) == "table" then return s end
  local n = tonumber(s:sub(2, 7), 16)
  return { (n >> 16) & 255, (n >> 8) & 255, n & 255 }
end
local function mix(a, b, k)
  a, b = hex(a), hex(b)
  return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k }
end
local function tone(c, k)
  if k < 0 then return mix(c, "#0a0c1e", math.min(0.85, -k * 0.28)) end
  return mix(c, "#f4f0ff", math.min(0.9, k * 0.22))
end
local function hash(a, b, c)
  local h = math.sin(a * 127.1 + b * 311.7 + (c or 0) * 74.7) * 43758.5453
  return h - math.floor(h)
end

local INK = "#080a14"
local STONE = { "#0d1122", "#151d35", "#1b2644", "#2c3a68", "#42548f", "#5567a6", "#7a8cd0" }
local WATER = { "#0f2a3a", "#1f5a74", "#3f9fc0", "#7fd6f0", "#bff4ff" }
local MOSS = { "#1e3a30", "#2a6a58", "#4aa86a" }
local BRASS = { "#3a3020", "#5e5a4a", "#8a7444", "#c9a65a", "#f0d890" }
local WOOD = { "#1c1218", "#2e1e1c", "#4a3022", "#6e4a2e", "#946a40" }
local MARBLE = { "#1a2338", "#25304a", "#333f5c", "#6c7894", "#a4aec4", "#d4dae6" }
local FLAME = { "#c06a20", "#ffcf5c", "#fff0b0" }

-- ─── Tela ───────────────────────────────────────────────────────────────

local function canvas(w, h)
  local g = { w = w, h = h, p = {} }
  function g.px(x, y, c)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    if x >= 0 and y >= 0 and x < w and y < h then g.p[y * w + x] = hex(c) end
  end
  function g.get(x, y) return g.p[y * w + x] end
  function g.rect(x, y, ww, hh, c)
    c = hex(c)
    for yy = y, y + hh - 1 do for xx = x, x + ww - 1 do g.px(xx, yy, c) end end
  end
  function g.frame(x, y, ww, hh, c)
    g.rect(x, y, ww, 1, c); g.rect(x, y + hh - 1, ww, 1, c); g.rect(x, y, 1, hh, c); g.rect(x + ww - 1, y, 1, hh, c)
  end
  function g.line(x0, y0, x1, y1, c)
    local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
    for i = 0, n do g.px(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c) end
  end
  function g.ell(cx, cy, rx, ry, c)
    for yy = -ry, ry do for xx = -rx, rx do
      if (xx * xx) / (rx * rx + 0.3) + (yy * yy) / (ry * ry + 0.3) <= 1 then g.px(cx + xx, cy + yy, c) end
    end end
  end
  -- Sfuma verso un colore (ombre, macchie, luce).
  function g.blend(x, y, c, k)
    local o = g.p[math.floor(y) * w + math.floor(x)]
    if o and x >= 0 and x < w then g.px(x, y, mix(o, c, k)) end
  end
  function g.shade(x, y, ww, hh, k) for yy = y, y + hh - 1 do for xx = x, x + ww - 1 do g.blend(xx, yy, "#04050c", k) end end end
  -- Cilindro verticale (canne, fusti): luce a sinistra.
  function g.cyl(x, y, ww, hh, c)
    for i = 0, ww - 1 do
      local t = (ww == 1) and 0.5 or i / (ww - 1)
      local k = (t < 0.18 and 0.6) or (t < 0.4 and 1.6) or (t < 0.65 and 0) or (t < 0.85 and -1) or -2
      g.rect(x + i, y, 1, hh, tone(c, k))
    end
  end
  function g.box(x, y, ww, hh, th, c)
    g.rect(x, y, ww, hh, c); g.rect(x, y, ww, th, tone(c, 1)); g.rect(x, y, ww, 1, tone(c, 2))
    g.rect(x, y + th, ww, 1, tone(c, -1)); g.rect(x + ww - 1, y, 1, hh, tone(c, -1)); g.rect(x, y + hh - 1, ww, 1, tone(c, -2))
  end
  function g.flame(x, y) g.px(x, y - 2, FLAME[3]); g.px(x, y - 1, FLAME[2]); g.px(x, y, FLAME[2]); g.px(x + 1, y, FLAME[1]) end
  function g.image(outline)
    local img = Image(w, h, ColorMode.RGB)
    local pc = app.pixelColor
    local ink = hex(INK)
    for y = 0, h - 1 do for x = 0, w - 1 do
      local c = g.p[y * w + x]
      if not c and outline then
        if (x > 0 and g.p[y * w + x - 1]) or (x < w - 1 and g.p[y * w + x + 1]) or g.p[(y - 1) * w + x] or g.p[(y + 1) * w + x] then c = ink end
      end
      if c then
        img:drawPixel(x, y, pc.rgba(math.floor(c[1] + 0.5), math.floor(c[2] + 0.5), math.floor(c[3] + 0.5), 255))
      end
    end end
    return img
  end
  return g
end

-- ─── Pezzi comuni ───────────────────────────────────────────────────────

-- Lastra con venature, smusso chiaro in alto a sinistra e fuga scura.
local function slab(g, x, y, w, h, base, s)
  g.rect(x, y, w, h, base)
  for i = 0, (w * h) // 14 do
    local xx, yy = x + math.floor(hash(s, i) * (w - 1)), y + math.floor(hash(i, s, 3) * (h - 1))
    g.px(xx, yy, tone(base, hash(i, s, 7) > 0.5 and 0.5 or -0.6))
  end
  g.rect(x, y, w - 1, 1, tone(base, 0.7)); g.rect(x, y, 1, h - 1, tone(base, 0.4))
  g.rect(x, y + h - 1, w, 1, STONE[1]); g.rect(x + w - 1, y, 1, h, STONE[1])
end
local function crack(g, x, y, len, s)
  for i = 1, len do
    g.px(x, y, "#0b1021")
    local d = hash(s, i, 9)
    x = x + ((d < 0.33 and -1) or (d > 0.66 and 1) or 0); y = y + ((hash(s, i, 2) > 0.2) and 1 or 0)
  end
end
-- Assito: tavole orizzontali di altezza h, sfalsate.
local function planks(g, x0, y0, x1, y1, h, cols, s, inside)
  for y = y0, y1 - 1 do
    local row = (y - y0) // h
    for x = x0, x1 - 1 do
      if not inside or inside(x, y) then
        local len = 44 + math.floor(hash(row, s) * 24)
        local u = x + math.floor(hash(row, s, 4) * len)
        local c = cols[1 + math.floor(hash(row, u // len, s) * #cols)]
        local v = (y - y0) % h
        if v == h - 1 or u % len == 0 then c = tone(c, -1.6)
        elseif v == 0 then c = tone(c, 0.35)
        elseif hash(u // 5, y, s) > 0.82 then c = tone(c, -0.5) end
        if v == 2 and (u % len == 2 or u % len == len - 2) then c = tone(c, -2) end
        g.px(x, y, c)
      end
    end
  end
end
-- Muri laterali e parapetto in basso visti dall'alto, con la rampa `m` (4 toni scuro → chiaro) e una lesena ogni 64 px.
local function borders(g, m)
  for side = 0, 1 do
    local at = function(i) return side == 0 and i or (W - 1 - i) end
    for y = 0, H - 1 do
      local les = (y % 64 >= 30 and y % 64 < 40)
      for i = 0, 15 do
        local c = (i < 3 and m[1]) or (i == 3 and tone(m[4], 0.6)) or (i < 11 and (les and m[4] or m[3])) or (i == 11 and m[2]) or (i == 15 and "#0b0e1c") or m[1]
        if y % 16 == 15 and i > 3 and i < 11 then c = m[2] end
        g.px(at(i), y, c)
      end
      if les and y % 64 == 30 then for i = 3, 11 do g.px(at(i), y, tone(m[4], 1)) end end
    end
  end
  for x = X0, X1 - 1 do
    local les = (x % 64 >= 28 and x % 64 < 36)
    for i = 0, 15 do
      g.px(x, Y1 + i, (i == 0 and m[1]) or (i == 1 and tone(m[4], 0.5)) or (i < 7 and (les and m[4] or m[3])) or (i == 7 and m[2]) or "#0b0e1c")
    end
    if x % 16 == 15 then g.rect(x, Y1 + 2, 1, 5, m[2]) end
  end
end
-- Ombra portata: `y` è la base di ciò che sta contro la parete alta.
local function cast(g, x, w, y)
  for i = 0, 9 do g.shade(x, y + i, w, 1, 0.55 * (1 - i / 10)) end
end
local function sideShadow(g)
  for i = 0, 5 do g.shade(X0 + i, Y0, 1, Y1 - Y0, 0.4 * (1 - i / 6)); g.shade(X1 - 1 - i, Y0, 1, Y1 - Y0, 0.4 * (1 - i / 6)) end
end
-- Parete a blocchi 16×8 con cornicione.
local function masonry(g, m, s)
  for y = 0, 21 do for x = X0, X1 - 1 do
    local row = y // 8
    local u = x + row * 8
    local c = hash(u // 16, row, s) > 0.6 and m[4] or m[3]
    if y % 8 == 0 then c = tone(c, 0.8) elseif y % 8 == 7 or u % 16 == 15 then c = m[2] end
    g.px(x, y, c)
  end end
  g.rect(X0, 0, X1 - X0, 1, tone(m[4], 2)); g.rect(X0, 1, X1 - X0, 2, tone(m[4], 1)); g.rect(X0, 3, X1 - X0, 1, m[1])
  g.rect(X0, 20, X1 - X0, 2, m[1])
end
-- Vetrata stretta ad arco, centrata in x.
local function window(g, x, col)
  g.rect(x - 5, 5, 11, 15, STONE[1]); g.rect(x - 3, 4, 7, 1, STONE[2])
  for yy = 6, 18 do for xx = x - 4, x + 4 do
    if yy > 7 or math.abs(xx - x) < 3 then
      local k = ((xx + yy) % 3 == 0 and 0.2) or ((xx * yy) % 5 == 1 and 1.4) or -1
      g.px(xx, yy, tone(col, k))
    end
  end end
  g.rect(x, 6, 1, 13, STONE[2]); g.rect(x - 4, 12, 9, 1, STONE[2]); g.rect(x - 6, 19, 13, 1, STONE[5])
end
local function moss(g, x0, y0, x1, y1, n, s)
  for i = 1, n do
    local x, y = x0 + hash(i, s) * (x1 - x0), y0 + hash(i, s, 5) * (y1 - y0)
    for k = 0, 5 do g.blend(math.floor(x + hash(i, k, s) * 5), math.floor(y + hash(k, i, s) * 3), MOSS[k == 0 and 2 or 1], 0.7) end
  end
end

local ROOMS, LIGHTS, EXTRA = {}, {}, {}

-- ─── Organaro: l'organo della cattedrale ────────────────────────────────
-- L'organo prende tutta la parete; la panca scorre su una rotaia d'ottone lunga quanto la tastiera (x 206..274, piedi a y 99) sul palco di legno;
-- dal somiere partono i condotti del vento, che escono dal pavimento in due file di grate, una per tasto della Tastiera.

do
  local g = canvas(W, H)
  local fl = { "#172039", "#19233f", "#151d35", "#1b2644" }
  for ty = 0, 14 do for tx = 0, 27 do slab(g, X0 + tx * 16, Y0 + ty * 16, 16, 16, fl[1 + math.floor(hash(tx, ty, 1) * 4)], tx * 31 + ty) end end
  for i = 0, 6 do crack(g, 40 + math.floor(hash(i, 2) * 400), 130 + math.floor(hash(i, 3) * 100), 11, i) end
  -- Condotti: dalla base del palco alle grate.
  for i = 0, 7 do
    local x = 44 + i * 56
    for y = 112, 220 do
      g.rect(x - 2, y, 5, 1, "#0d1122"); g.px(x - 1, y, "#4a4230"); g.px(x, y, "#6a5c3a"); g.px(x + 1, y, "#2e281e")
      if y % 20 == 8 then g.rect(x - 2, y, 5, 2, "#7a693f"); g.px(x - 2, y + 1, "#3a3020") end
    end
    for _, gy in ipairs({ 146, 214 }) do
      g.rect(x - 9, gy - 7, 19, 15, "#0b1021"); g.rect(x - 8, gy - 6, 17, 13, "#4a4230"); g.rect(x - 8, gy - 6, 17, 1, "#8a7444"); g.rect(x - 8, gy - 6, 1, 13, "#7a693f")
      g.rect(x - 6, gy - 4, 13, 9, "#05070e")
      for k = 0, 3 do g.rect(x - 5 + k * 3, gy - 4, 1, 9, "#5e543a") end
      g.px(x - 7, gy - 5, "#c9a65a"); g.px(x + 7, gy + 5, "#8a7444")
    end
  end
  -- Palco di legno con il fronte bombato e il gradino.
  local front = function(x) local u = (x - 240) / 224; return math.floor(108 + 8 * (1 - u * u)) end
  planks(g, X0, Y0, X1, 118, 6, { "#241a22", "#2a1e24", "#201720", "#2e2226" }, 3, function(x, y) return y < front(x) end)
  for x = X0, X1 - 1 do
    local f = front(x)
    g.px(x, f - 1, "#5a3e2c"); g.px(x, f, "#3a2820"); g.px(x, f + 1, "#2a1c1a"); g.px(x, f + 2, "#1c1218"); g.px(x, f + 3, "#0d0a12")
    if x % 28 == 12 then g.rect(x, f, 1, 3, "#0d0a12") end
    for k = 4, 8 do g.blend(x, f + k, "#04050c", 0.5 * (1 - (k - 4) / 5)) end
  end
  -- Rotaia della panca.
  for x = 182, 298 do if x % 10 < 4 then g.rect(x, 95, 1, 9, "#1a1218") end end
  for _, y in ipairs({ 96, 101 }) do g.rect(180, y, 121, 1, "#c9a65a"); g.rect(180, y + 1, 121, 1, "#5e4a2a") end
  for _, x in ipairs({ 176, 300 }) do g.box(x, 93, 5, 11, 3, "#8a7444") end
  -- Muri: pietra, con un condotto d'ottone che corre lungo i lati.
  borders(g, { "#0d1122", "#1b2644", "#2c3a68", "#42548f" })
  for y = 24, 250 do for _, x in ipairs({ 5, 472 }) do g.px(x, y, "#c9a65a"); g.px(x + 1, y, "#8a7444"); g.px(x + 2, y, "#3a3020") end
    if y % 40 == 20 then g.rect(4, y, 5, 2, "#8a7444"); g.rect(471, y, 5, 2, "#8a7444") end end
  masonry(g, { "#0d1122", "#1b2644", "#2c3a68", "#42548f" }, 5)
  window(g, 40, "#6fd6ff"); window(g, 440, "#6fd6ff")
  -- La cassa dell'organo: due ali di canne che scendono dal centro ai lati, chiuse da torri.
  local lit = canvas(W, H)
  g.rect(64, 34, 352, 12, WOOD[3]); g.rect(64, 34, 352, 1, WOOD[5]); g.rect(64, 35, 352, 1, WOOD[4]); g.rect(64, 44, 352, 2, WOOD[1])
  for x = 68, 408, 12 do g.frame(x, 37, 10, 6, WOOD[2]); g.px(x + 5, 40, "#c9a65a") end
  g.rect(64, 2, 352, 32, "#0b0a14")
  local pipes = function(x, w, top, mouth)
    g.cyl(x, top, w, 34 - top, "#8f7a4a")
    g.rect(x, top, w, 1, "#e0c880"); g.rect(x + 1, top + 1, w - 2, 1, "#2a2218")
    g.rect(x + 1, mouth, w - 2, 3, "#14101a"); g.rect(x + 1, mouth, w - 2, 1, "#e0c880")
    if hash(x, 9) > 0.6 then for y = top + 3, top + 8 do g.px(x + w - 2, y, MOSS[2]) end end
    lit.rect(x + 1, mouth + 1, w - 2, 2, "#ffcf5c"); lit.rect(x + 1, mouth, w - 2, 1, "#fff0b0")
  end
  for i = 0, 12 do
    local top = 3 + math.floor(i * 1.1)
    pipes(186 - i * 7, 6, top, 26 - i % 2 * 3); pipes(288 + i * 7, 6, top, 26 - i % 2 * 3)
  end
  for i = 0, 11 do pipes(194 + i * 8, 7, 3, 25) end
  for _, x in ipairs({ 66, 392 }) do
    for i = 0, 2 do pipes(x + i * 8, 7, i == 1 and 2 or 5, 27) end
    g.rect(x - 2, 0, 28, 3, WOOD[4]); g.rect(x - 2, 0, 28, 1, WOOD[5]); g.rect(x - 2, 3, 2, 43, WOOD[4]); g.rect(x + 24, 3, 2, 43, WOOD[2])
    g.rect(x - 2, 3, 1, 43, WOOD[5])
  end
  g.rect(92, 0, 296, 2, WOOD[4]); g.rect(92, 0, 296, 1, WOOD[5])
  cast(g, 64, 352, 46); cast(g, X0, 48, 22); cast(g, 416, 48, 22)
  sideShadow(g)
  moss(g, 20, 120, 460, 250, 26, 4)
  ROOMS.organaro = g; EXTRA.organaro_lit = lit
  LIGHTS.organaro = { windows = { { 40, "#6fd6ff" }, { 440, "#6fd6ff" } }, candles = {} }
end

-- ─── Acquasantiera: il battistero ───────────────────────────────────────
-- Pavimento di marmo a ottagoni attorno al centro; il fonte sta su tre gradini davanti alla conchiglia della parete;
-- quattro vasche (le pozze benedette, dove si tuffa) unite da canali scavati: asciutti in fase 1, pieni in fase 2.

do
  local g = canvas(W, H)
  local PX, PY = { 120, 360 }, { 116, 212 }
  local cx, cy = 240, 164
  local oct = function(x, y) local dx, dy = math.abs(x - cx), math.abs(y - cy) * 1.2; return math.max(dx, dy, (dx + dy) * 0.72) end
  local cols = { "#1b2540", "#222e4c", "#182138", "#253252" }
  for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
    local d = oct(x, y)
    local ring = math.floor(d / 22)
    local ang = math.atan(y + 0.5 - cy, x + 0.5 - cx)
    local n = 8 * math.max(1, math.floor(ring / 2) + 1)
    local seg = (ang / (2 * math.pi) + 0.5) * n + (ring % 2) * 0.5
    local c = hex(cols[1 + (ring + math.floor(seg) % 2 * 2) % 4])
    local e = d % 22
    -- Venature del marmo.
    local v = math.sin(x * 0.09 + math.sin(y * 0.13 + ring) * 2.2 + ring * 1.7)
    if v > 0.9965 then c = tone(c, 0.55) elseif hash(x, y, 2) > 0.94 then c = tone(c, -0.5) end
    if (seg % 1) * d * 2 * math.pi / n < 1 and d > 22 then c = hex(STONE[1]) end
    if e < 1 then c = hex(STONE[1]) elseif e < 2 then c = tone(c, 0.7) end
    if ring == 4 and e >= 2 and e < 4 then c = hex((x + y) % 7 < 5 and "#5e543a" or "#3a3424") end
    g.px(x, y, c)
  end end
  -- Rosone centrale: una stella d'acqua a otto punte intarsiata.
  for y = cy - 24, cy + 24 do for x = cx - 29, cx + 29 do
    local dx, dy = x - cx, (y - cy) * 1.2
    local r, a = math.sqrt(dx * dx + dy * dy), math.atan(dy, dx)
    local star = 15 + 11 * math.abs(((a / math.pi * 4) % 1) * 2 - 1) ^ 1.6
    if r < star then
      local half = ((a / math.pi * 4) % 1) < 0.5
      g.px(x, y, r < 5 and "#8a7444" or (r > star - 1.4 and "#6a5c3a" or (half and "#24506a" or "#18384e")))
    end
  end end
  -- Gradini del fonte: tre lastre ottagonali, alzata scura davanti e spigolo chiaro.
  for s = 0, 2 do
    local rx, ry, oy = 84 - s * 13, 27 - s * 6, 84 - s * 3
    local col = ({ "#26314c", "#2f3b58", "#394664" })[s + 1]
    local inside = function(x, y)
      local dx, dy = math.abs(x - 240) / rx, math.abs(y - oy) / ry
      return math.max(dx, dy, (dx + dy) * 0.74) <= 1
    end
    for y = 48, 118 do for x = 150, 330 do
      if inside(x, y) then
        local c = hex(col)
        if not inside(x, y + 1) then c = tone(col, 1.6)
        elseif not inside(x - 1, y) or not inside(x, y - 1) then c = tone(col, 0.8)
        elseif not inside(x + 1, y) then c = tone(col, -1)
        elseif (x - 240) % 26 == 0 and y > oy then c = tone(col, -1.2)
        elseif math.sin(x * 0.13 + math.sin(y * 0.21) * 2 + s) > 0.992 then c = tone(col, 0.7) end
        g.px(x, y, c)
      elseif y > oy and (inside(x, y - 1) or inside(x, y - 2) or inside(x, y - 3)) then
        g.px(x, y, inside(x, y - 3) and not inside(x, y - 2) and "#0b1020" or "#161e34")
      end
    end end
  end
  -- Canali e vasche: `w` è la tela dell'acqua.
  local w = canvas(W, H)
  local function canal(x, y, ww, hh)
    g.rect(x - 2, y - 2, ww + 4, hh + 4, "#3a4664"); g.rect(x - 2, y - 2, ww + 4, 1, "#5a6684"); g.rect(x - 2, y - 2, 1, hh + 4, "#4a5674")
  end
  local C = { { PX[1], PY[1] - 3, 240, 7 }, { PX[1], PY[2] - 3, 240, 7 }, { PX[1] - 4, PY[1], 8, 96 }, { PX[2] - 4, PY[1], 8, 96 } }
  for _, c in ipairs(C) do canal(table.unpack(c)) end
  for _, c in ipairs(C) do
    local x, y, ww, hh = table.unpack(c)
    g.rect(x, y, ww, hh, "#101728"); g.rect(x, y, ww, 1, "#060912"); g.rect(x, y, 1, hh, "#060912")
    w.rect(x, y, ww, hh, WATER[2])
    if ww > hh then w.rect(x, y + 2, ww, hh - 3, "#2a7490"); w.rect(x, y, ww, 1, WATER[1]) else w.rect(x + 2, y, ww - 4, hh, "#2a7490"); w.rect(x, y, 1, hh, WATER[1]) end
    for i = 0, (ww + hh) // 9 do w.px(x + math.floor(hash(i, x) * ww), y + math.floor(hash(i, y, 3) * hh), WATER[4]) end
  end
  -- Dal fonte al canale alto.
  g.rect(235, 103, 11, 11, "#3a4664"); g.rect(235, 103, 1, 10, "#5a6684"); g.rect(237, 103, 7, 13, "#101728"); g.rect(237, 103, 1, 10, "#060912")
  w.rect(237, 103, 7, 13, "#2a7490"); for i = 0, 5 do w.px(238 + i % 3 * 2, 104 + i * 2, WATER[4]) end
  for _, x in ipairs(PX) do for _, y in ipairs(PY) do
    for yy = -14, 14 do for xx = -25, 25 do
      local d = math.max(math.abs(xx) / 25, math.abs(yy) / 14, (math.abs(xx) / 25 + math.abs(yy) / 14) * 0.72)
      if d <= 1 then
        local c = (d > 0.95 and STONE[1]) or (d > 0.78 and ((yy < 0 or xx < -18) and "#8c98b4" or "#5a6684")) or (d > 0.72 and "#8a7444") or (yy < -5 and "#07121c" or WATER[1])
        g.px(x + xx, y + yy, c)
      end
    end end
    for i = 0, 7 do g.px(x - 11 + i * 3, y + 1 + (i * 5) % 6, WATER[2]) end
  end end
  borders(g, { "#141b30", "#2a3550", "#4a5674", "#6c7894" })
  -- Parete: nove arcate di mosaico su colonnine; al centro la conchiglia dietro il fonte.
  g.rect(X0, 0, 448, 22, "#4a5674")
  g.rect(X0, 0, 448, 1, "#a4aec4"); g.rect(X0, 1, 448, 2, "#6c7894"); g.rect(X0, 3, 448, 1, "#25304a")
  for x = X0, X1 - 1, 6 do g.px(x, 2, "#c9a65a"); g.px(x + 1, 2, "#c9a65a") end
  for b = 0, 13 do
    local bx = X0 + b * 32
    if b < 5 or b > 8 then
      for x = 3, 28 do
        local rise = math.floor(9 - math.sqrt(math.max(0, 1 - ((x - 15.5) / 13) ^ 2)) * 5)
        for y = rise, 19 do
          local c = ({ "#16324c", "#1c3f5e", "#12283e" })[1 + math.floor(hash(x // 2 + b * 20, y // 2) * 3)]
          if hash(x // 2, y // 2, b) > 0.93 then c = "#c9a65a" end
          g.px(bx + x, y, y == rise and "#0d1628" or c)
        end
      end
      g.cyl(bx - 1, 6, 4, 14, "#8c98b4"); g.rect(bx - 2, 5, 6, 1, "#c9a65a")
    end
  end
  g.cyl(X1 - 3, 6, 4, 14, "#8c98b4")
  window(g, 64, "#6fd6ff"); window(g, 416, "#6fd6ff"); window(g, 128, "#4aa86a"); window(g, 352, "#4aa86a")
  g.rect(X0, 20, 448, 2, "#141b30")
  -- La conchiglia scende dietro il fonte (y 2..46).
  for y = 1, 47 do for x = 184, 296 do
    local dx, dy = (x - 240) / 55, (y - 47) / 45
    local r = math.sqrt(dx * dx + dy * dy)
    local a = math.atan(-dy, dx) / math.pi
    local lobe = 0.94 + 0.06 * math.abs(math.cos(a * math.pi * 6.5))
    if r <= lobe then
      local rib = (a * 13) % 1
      local c = (rib < 0.12 and "#333f5c") or (rib < 0.4 and "#a4aec4") or (rib < 0.7 and "#8c98b4") or "#6c7894"
      c = mix(c, "#101a30", math.max(0, 0.75 - r * 0.8))
      if r > lobe - 0.045 then c = hex("#d4dae6") elseif r > lobe - 0.09 then c = hex("#c9a65a") end
      g.px(x, y, c)
    elseif r <= lobe + 0.04 then g.px(x, y, "#0d1628") end
  end end
  g.rect(182, 46, 116, 4, "#6c7894"); g.rect(182, 46, 116, 1, "#d4dae6"); g.rect(182, 49, 116, 1, "#25304a"); for x = 186, 292, 8 do g.px(x, 48, "#c9a65a") end
  cast(g, X0, 166, 22); cast(g, 298, 166, 22); cast(g, 182, 116, 50)
  sideShadow(g)
  moss(g, 20, 100, 90, 250, 10, 6); moss(g, 390, 100, 460, 250, 10, 7)
  ROOMS.acquasantiera = g; EXTRA.acquasantiera_water = w
  LIGHTS.acquasantiera = { windows = { { 64, "#6fd6ff" }, { 128, "#4aa86a" }, { 352, "#4aa86a" }, { 416, "#6fd6ff" } }, candles = {} }
end

-- ─── Corale: il coro ────────────────────────────────────────────────────
-- Assito scuro con il rigo intarsiato alle altezze delle corsie (y 68, 115, 161, 208); stalli scolpiti contro la parete,
-- posti dei coristi ai lati (x 30 e 450, dove in fase 2 salgono), passatoia rossa e pedana del leggio, che ci sta avvitato finché il libro non vola via.

do
  local g = canvas(W, H)
  planks(g, X0, Y0, X1, Y1, 8, { "#1e1a2a", "#231d2c", "#1b1826", "#272030" }, 11)
  -- Rigo intarsiato.
  for i = 0, 3 do
    local y = math.floor(22 + 232 / 5 * (i + 1) + 0.5)
    g.rect(52, y - 1, 376, 1, "#120e18"); g.rect(52, y, 376, 1, "#5e2a30"); g.rect(52, y + 1, 376, 1, "#2e161c")
    for x = 60, 420, 24 do g.px(x, y, "#a07a48") end
  end
  -- Neumi quadrati intarsiati, come una melodia che scende verso l'ingresso.
  for i, n in ipairs({ { 84, 0 }, { 108, 1 }, { 132, 0 }, { 156, 2 }, { 180, 1 }, { 300, 2 }, { 324, 1 }, { 348, 3 }, { 372, 2 }, { 396, 3 } }) do
    local y = math.floor(22 + 232 / 5 * (n[2] + 1) + 0.5)
    g.rect(n[1] - 3, y - 3, 7, 6, "#0f0b14"); g.rect(n[1] - 2, y - 2, 5, 4, "#4a3a34"); g.rect(n[1] - 2, y - 2, 5, 1, "#6e5846")
    if i % 2 == 0 then g.rect(n[1] + 2, y + 2, 1, 8, "#4a3a34") end
  end
  -- Passatoia rossa con bordo d'oro consumato.
  for y = 104, Y1 - 1 do for x = 214, 265 do
    local d = math.min(x - 214, 265 - x)
    local c = (d == 0 and "#1a0c14") or (d == 2 and (hash(x, y) > 0.2 and "#7a6338" or "#4a2028")) or (d < 5 and "#3a1420") or "#4c1a28"
    if d >= 5 and hash(x, y, 3) > 0.85 then c = tone(c, -0.6) end
    if d >= 8 and ((x - 240 + y) % 24 == 0 or (x - 240 - y) % 24 == 0) then c = "#6a2c38" end
    g.px(x, y, c)
  end end
  -- Pedana del leggio (piedi a y 94), con la piastra d'ottone che lo tiene.
  for y = 78, 107 do for x = 184, 296 do
    local d = math.max(math.abs(x - 240) / 56, math.abs(y - 92.5) / 15, (math.abs(x - 240) / 56 + math.abs(y - 92.5) / 15) * 0.7)
    if d <= 1 then
      local c = ((x - 128) % 32 == 0) and "#1c1218" or ((y % 5 == 0) and "#2c1d20" or "#3a2624")
      if y == 78 then c = "#6e4a2e" elseif y >= 105 then c = "#160e14" end
      g.px(x, y, c)
    end
  end end
  g.ell(240, 94, 21, 7, "#3a2c1a"); g.ell(240, 94, 19, 6, "#7a693f"); g.ell(240, 93, 17, 5, "#8a7444"); g.ell(240, 94, 15, 4, "#5e4a2a")
  for _, x in ipairs({ 223, 257 }) do g.px(x, 93, "#f0d890"); g.px(x, 94, "#3a2c1a") end
  -- Fogli fradici per terra e chiazze d'acqua.
  for i = 0, 8 do
    local x, y = 70 + math.floor(hash(i, 21) * 340), 128 + math.floor(hash(i, 22) * 112)
    if math.abs(x - 240) > 34 then
      g.rect(x, y, 11, 8, "#1a1622"); g.rect(x, y, 10, 7, i % 3 == 0 and "#5a5a58" or "#484a50"); g.rect(x, y, 10, 1, "#6e6e68")
      for k = 2, 5, 3 do g.rect(x + 1, y + k, 8, 1, "#6a3238") end
      g.px(x + 3, y + 3, "#14101c"); g.px(x + 6, y + 2, "#14101c")
    end
  end
  for i = 0, 5 do
    local x, y = 60 + math.floor(hash(i, 31) * 360), 130 + math.floor(hash(i, 32) * 105)
    for yy = -4, 4 do for xx = -14, 14 do
      if (xx / 14) ^ 2 + (yy / 4) ^ 2 + hash(xx // 3, yy, i) * 0.4 < 1 then g.blend(x + xx, y + yy, WATER[1], 0.55) end
    end end
    g.rect(x - 6, y - 1, 5, 1, "#2f6078")
  end
  -- Posti dei coristi: pedane lungo i muri, con l'incavo da cui salgono gli stalli (32×96 attorno a y 138).
  for _, x in ipairs({ 16, 432 }) do
    g.rect(x, 84, 32, 110, "#120e18"); g.rect(x + 1, 86, 30, 106, "#2a1c20")
    for y = 90, 186 do if y % 24 == 18 then g.rect(x + 1, y, 30, 1, "#160e14"); g.rect(x + 1, y + 1, 30, 1, "#4a3022") end end
    g.frame(x, 84, 32, 110, "#4a3022"); g.rect(x, 84, 32, 1, "#6e4a2e"); g.rect(x, 193, 32, 1, "#0d0a12")
    for y = 96, 180, 24 do g.ell(x + 16, y + 6, 6, 3, "#0f0b14"); g.rect(x + 13, y + 5, 7, 1, WATER[1]) end
  end
  borders(g, { "#120c14", "#241820", "#3a2624", "#5a3e2c" })
  -- Parete: stalli alti, ognuno con la sua cuspide; al centro il rosone sopra il libro.
  g.rect(X0, 0, 448, 22, "#1c1420")
  for b = 0, 11 do
    local x = (b < 6) and (32 + b * 28) or (280 + (b - 6) * 28)
    g.rect(x, 0, 28, 40, WOOD[3]); g.rect(x, 0, 2, 40, WOOD[4]); g.rect(x, 0, 1, 40, WOOD[5]); g.rect(x + 27, 0, 1, 40, WOOD[1])
    for y = 3, 24 do for xx = 4, 24 do
      local top = 3 + math.abs(xx - 14) * 0.8
      if y >= top then g.px(x + xx, y, y < top + 1 and WOOD[5] or ((xx % 5 == 0) and "#1a1016" or "#2a1a1c")) end
    end end
    g.px(x + 14, 1, "#c9a65a"); g.px(x + 13, 2, "#8a7444"); g.px(x + 15, 2, "#8a7444")
    g.ell(x + 14, 13, 3, 3, WOOD[4]); g.px(x + 13, 12, WOOD[5]); g.px(x + 14, 13, "#1a1016")
    -- Seduta e bracciolo.
    g.rect(x + 2, 25, 24, 6, WOOD[4]); g.rect(x + 2, 25, 24, 1, WOOD[5]); g.rect(x + 2, 31, 24, 7, WOOD[2]); g.rect(x + 2, 38, 24, 2, WOOD[1])
    g.box(x - 1, 21, 4, 18, 3, WOOD[4])
  end
  for _, x in ipairs({ 16, 448 }) do g.rect(x, 0, 16, 22, "#2e1e1c"); g.rect(x, 0, 16, 1, WOOD[5]); g.rect(x, 20, 16, 2, "#120c14") end
  g.rect(200, 0, 80, 22, STONE[3]); g.rect(200, 0, 80, 1, STONE[7]); g.rect(200, 1, 80, 1, STONE[5])
  for x = 206, 274, 12 do g.rect(x, 2, 1, 18, STONE[2]) end
  g.ell(240, 11, 26, 10, STONE[1]); g.ell(240, 11, 24, 8, "#2a1430")
  for i = 0, 15 do
    local a = i / 16 * 2 * math.pi
    for r = 0.3, 0.95, 0.08 do g.px(240 + math.cos(a) * 24 * r, 11 + math.sin(a) * 8 * r, ({ "#c05048", "#ffcf5c", "#9a6fd0", "#6fd6ff" })[i % 4 + 1]) end
  end
  g.ell(240, 11, 4, 2, "#ffcf5c"); g.rect(200, 20, 80, 2, STONE[1])
  cast(g, 32, 168, 40); cast(g, 280, 168, 40); cast(g, 200, 80, 22); cast(g, 16, 16, 22); cast(g, 448, 16, 22)
  -- Ceri sui braccioli.
  for _, x in ipairs({ 60, 144, 336, 420 }) do g.rect(x, 15, 2, 6, "#d8e8e0"); g.flame(x, 14) end
  sideShadow(g)
  ROOMS.corale = g
  LIGHTS.corale = { windows = { { 240, "#ffcf5c" } }, candles = { { 61, 13 }, { 145, 13 }, { 337, 13 }, { 421, 13 } } }
end

-- ─── Sagrestano: la sacrestia ───────────────────────────────────────────
-- Scacchiera di marmo, tappeto con le chiavi, armadi dei paramenti; le guide di ferro a un terzo e a due terzi della
-- stanza (x 165 e 315) sono quelle su cui cala la Serrata.

do
  local g = canvas(W, H)
  for ty = 0, 14 do for tx = 0, 27 do
    local dark = (tx + ty) % 2 == 0
    slab(g, X0 + tx * 16, Y0 + ty * 16, 16, 16, dark and "#14131f" or "#262440", tx * 17 + ty * 5)
    if hash(tx, ty, 8) > 0.93 then crack(g, X0 + tx * 16 + 6, Y0 + ty * 16 + 2, 10, tx + ty) end
  end end
  -- Guide della cancellata.
  for _, x in ipairs({ 165, 315 }) do
    g.rect(x - 4, Y0, 9, Y1 - Y0, "#0b0b14"); g.rect(x - 3, Y0, 7, Y1 - Y0, "#32323e"); g.rect(x - 3, Y0, 1, Y1 - Y0, "#50505e"); g.rect(x - 1, Y0, 3, Y1 - Y0, "#08080e")
    for y = Y0 + 6, Y1 - 4, 16 do g.px(x - 2, y, "#7a7a88"); g.px(x + 3, y, "#5a5a68"); g.rect(x - 1, y + 7, 3, 2, "#46464f") end
  end
  -- Tappeto viola con le chiavi incrociate.
  for y = 112, 187 do for x = 186, 294 do
    local d = math.min(x - 186, 294 - x, y - 112, 187 - y)
    local c = (d == 0 and "#120c1a") or ((d == 2 or d == 4) and "#7a6338") or (d < 6 and "#2a1a3c") or "#38224c"
    if d >= 6 and hash(x, y, 5) > 0.82 then c = tone(c, -0.6) end
    if d >= 9 and (math.abs(x - 240) + math.abs(y - 150)) % 18 == 0 then c = "#472e5e" end
    g.px(x, y, c)
  end end
  for x = 188, 292, 3 do g.px(x, 110, "#7a6338"); g.px(x, 111, "#7a6338"); g.px(x, 188, "#7a6338"); g.px(x, 189, "#5e4a2a") end
  for s = -1, 1, 2 do
    for k = -1, 1 do g.line(240 - 20 * s + k, 170, 240 + 14 * s + k, 136, k == -1 and "#b89850" or "#8a7040") end
    g.ell(240 + 17 * s, 132, 6, 5, "#a08448"); g.ell(240 + 17 * s, 132, 3, 2, "#38224c")
    for k = 0, 1 do g.rect(240 - (18 - k * 6) * s - (s > 0 and 0 or 4), 168 - k * 6 + 1, 5, 2, "#8a7040") end
  end
  -- Acqua che filtra sotto gli armadi.
  for i = 0, 7 do
    local x, y = 40 + math.floor(hash(i, 41) * 400), 58 + math.floor(hash(i, 42) * 185)
    if x < 170 or x > 310 then for yy = -3, 3 do for xx = -11, 11 do
      if (xx / 11) ^ 2 + (yy / 3) ^ 2 + hash(xx // 3, yy, i) * 0.4 < 1 then g.blend(x + xx, y + yy, WATER[1], 0.5) end
    end end g.rect(x - 4, y - 1, 4, 1, "#2f6078") end
  end
  borders(g, { "#14121e", "#241f33", "#3a3350", "#544a70" })
  masonry(g, { "#14121e", "#241f33", "#3a3350", "#544a70" }, 9)
  -- Armadi: 0 ante chiuse, 1 paramenti appesi, 2 bacheca delle chiavi, 3 scaffale con ceri e calici.
  local function cab(x, kind)
    g.rect(x, 0, 36, 42, WOOD[3]); g.rect(x, 0, 36, 2, WOOD[5]); g.rect(x, 2, 36, 1, WOOD[1]); g.rect(x, 0, 1, 42, WOOD[5]); g.rect(x + 35, 0, 1, 42, WOOD[1])
    g.rect(x, 38, 36, 4, WOOD[2]); g.rect(x, 38, 36, 1, WOOD[4]); g.rect(x, 41, 36, 1, WOOD[1])
    g.rect(x + 3, 5, 30, 31, "#120c14")
    if kind == 0 then
      for k = 0, 1 do
        local dx = x + 3 + k * 15
        g.rect(dx, 5, 15, 31, WOOD[4]); g.frame(dx, 5, 15, 31, WOOD[2]); g.frame(dx + 3, 8, 9, 11, WOOD[2]); g.rect(dx + 4, 9, 7, 9, WOOD[3]); g.frame(dx + 3, 22, 9, 11, WOOD[2]); g.rect(dx + 4, 23, 7, 9, WOOD[3])
        g.px(dx + (k == 0 and 13 or 1), 20, "#f0d890"); g.px(dx + (k == 0 and 13 or 1), 21, "#8a7444")
      end
    elseif kind == 1 then
      g.rect(x + 3, 7, 30, 1, "#8a7444")
      for k, c in ipairs({ "#5a3a80", "#8a8a94", "#7a2c3c" }) do
        local dx = x + 4 + (k - 1) * 10
        g.px(dx + 4, 8, "#c9a65a")
        for y = 9, 33 do
          local h = math.min(4, 2 + (y - 9) // 3)
          for xx = -h, h do g.px(dx + 4 + xx, y, tone(c, (xx < -1 and 0.6) or (xx > 2 and -1.4) or ((xx + y // 6) % 3 == 0 and -0.6) or 0)) end
        end
        g.rect(dx + 4, 11, 1, 22, "#c9a65a"); g.rect(dx + 2, 16, 5, 1, "#c9a65a")
      end
    elseif kind == 2 then
      g.rect(x + 3, 5, 30, 31, "#3a2a34")
      for r = 0, 2 do for k = 0, 5 do
        local kx, ky = x + 6 + k * 5, 7 + r * 10
        g.px(kx, ky, "#d4dae6")
        if hash(k, r, x) > 0.18 then
          local c = hash(k, r) > 0.4 and "#c9a65a" or "#8c98b4"
          g.frame(kx - 1, ky + 1, 3, 3, c); g.rect(kx, ky + 4, 1, 4, c); g.px(kx + 1, ky + 7, c); g.px(kx + 1, ky + 5, c)
        end
      end end
    else
      for r = 0, 2 do g.rect(x + 3, 14 + r * 10, 30, 2, WOOD[4]); g.rect(x + 3, 14 + r * 10, 30, 1, WOOD[5]) end
      for k = 0, 4 do g.rect(x + 6 + k * 6, 9 - k % 2, 2, 5 + k % 2, "#d8e8e0") end
      for k = 0, 2 do g.rect(x + 6 + k * 9, 18, 5, 2, "#c9a65a"); g.rect(x + 8 + k * 9, 20, 1, 3, "#8a7444"); g.rect(x + 7 + k * 9, 23, 3, 1, "#c9a65a") end
      for k = 0, 6 do g.rect(x + 5 + k * 4, 27 + k % 2, 3, 7 - k % 2, ({ "#5a3038", "#2f4a5e", "#4a4030" })[k % 3 + 1]); g.px(x + 6 + k * 4, 29, "#c9a65a") end
    end
  end
  for i, k in ipairs({ 0, 1, 2 }) do cab(24 + i * 38 - 14, k) end
  for i, k in ipairs({ 3, 1, 0 }) do cab(318 + i * 38 - 38 + 4, k) end
  -- Il mulinello della cancellata sopra le guide.
  for _, x in ipairs({ 165, 315 }) do g.box(x - 8, 2, 17, 18, 4, "#4a4a58"); g.ell(x, 12, 5, 5, "#24242e"); g.ell(x, 12, 3, 3, "#6a6a78"); g.px(x - 1, 11, "#a0a0b0"); g.rect(x - 1, 17, 3, 5, "#24242e") end
  window(g, 200, "#9a6fd0"); window(g, 280, "#9a6fd0")
  cast(g, 48, 112, 42); cast(g, 322, 112, 42); cast(g, 16, 32, 22); cast(g, 160, 162, 22); cast(g, 434, 30, 22)
  sideShadow(g)
  ROOMS.sagrestano = g
  LIGHTS.sagrestano = { windows = { { 200, "#9a6fd0" }, { 280, "#9a6fd0" } }, candles = { { 330, 8 }, { 342, 8 }, { 40, 12 } } }
  g.rect(39, 14, 3, 5, "#d8e8e0"); g.rect(37, 19, 7, 1, "#c9a65a"); g.flame(40, 13)
end

-- ─── Cantoria: la navata della tribuna strappata ────────────────────────
-- Le due tribune laterali sono intatte e vuote; quella al centro si è staccata dalla parete (mensole spezzate, squarcio,
-- calcinacci) ed è il boss. Navate laterali affondate nell'acqua con le panche, corsia centrale all'asciutto.

do
  local g = canvas(W, H)
  local fl = { "#1a2540", "#1d2946", "#17213a", "#202d4c" }
  for ty = 0, 14 do for tx = 0, 27 do slab(g, X0 + tx * 16, Y0 + ty * 16, 16, 16, fl[1 + math.floor(hash(tx, ty, 6) * 4)], tx * 13 + ty * 7) end end
  -- Vasche delle navate laterali: due rettangoli con gli angoli tagliati (gli stessi di rooms_gd.json).
  for _, cx in ipairs({ 112, 368 }) do
    for y = 90, 226 do for x = cx - 80, cx + 80 do
      local dx, dy = 72 - math.abs(x - cx), 60 - math.abs(y - 158)
      local d = math.min(dx, dy, dx + dy - 8)
      if d >= -7 and d < -4 then g.px(x, y, (y < 158) and "#42548f" or "#34447a")
      elseif d >= -4 and d < 0 then g.px(x, y, (d >= -1 and "#0b1428") or (d >= -3 and "#22305a" or "#111a30"))
      elseif d >= 0 then
        -- Fondo: le lastre si vedono sotto l'acqua.
        local c = mix(((x // 16 + y // 16) % 2 == 0) and "#143244" or "#112b3c", "#0b1c2c", math.max(0, 1 - d / 14) * 0.6)
        if (x % 16 == 0 or y % 16 == 0) then c = mix(c, "#081624", 0.6) end
        if d < 2 then c = hex("#1f5a74") elseif hash(x // 3, y, 4) > 0.993 then c = hex("#3f7f98") end
        g.px(x, y, c)
      end
    end end
  end
  -- Corsia centrale: passatoia verde-blu fradicia.
  for y = 50, Y1 - 1 do for x = 216, 263 do
    local d = math.min(x - 216, 263 - x)
    local c = (d == 0 and "#0a1420") or (d == 2 and "#5e6a4e") or (d < 5 and "#143a40") or "#1a4a4c"
    if y < 58 + math.floor(hash(x // 2, 5) * 8) then c = nil end
    if c then
      if hash(x, y, 7) > 0.8 then c = tone(c, -0.7) end
      if d >= 8 and ((x - 240) * (x - 240) + ((y % 40) - 20) ^ 2) // 9 == 9 then c = "#2a6a62" end
      g.px(x, y, c)
    end
  end end
  borders(g, { "#0d1122", "#1b2644", "#2c3a68", "#42548f" })
  masonry(g, { "#0d1122", "#1b2644", "#2c3a68", "#42548f" }, 12)
  -- Tribune laterali: arcate buie con la balaustra e le mensole.
  for _, x0 in ipairs({ 52, 308 }) do
    g.rect(x0, 2, 120, 22, "#0a0e1c")
    for k = 0, 3 do
      local ax = x0 + k * 30
      for y = 2, 22 do for x = 0, 29 do
        local top = 11 - math.sqrt(math.max(0, 1 - ((x - 14.5) / 11.5) ^ 2)) * 8
        if y < top or x < 3 or x > 26 then g.px(ax + x, y, (x == 0 and STONE[6]) or (x < 3 and STONE[5]) or (x > 26 and STONE[3]) or STONE[4]) end
      end end
      -- Due occhi spenti nel buio, uno per arcata: il resto del coro.
      if k % 2 == 1 then g.px(ax + 12, 13, "#4aa88a"); g.px(ax + 16, 13, "#4aa88a"); g.rect(ax + 13, 16, 3, 1, "#1e4a44"); g.ell(ax + 14, 14, 5, 5, nil or "#101c2a"); g.px(ax + 12, 13, "#5fc0a0"); g.px(ax + 16, 13, "#5fc0a0"); g.rect(ax + 13, 16, 3, 1, "#2a6a5c") end
    end
    g.rect(x0 - 3, 20, 126, 12, WOOD[3]); g.rect(x0 - 3, 20, 126, 2, WOOD[5]); g.rect(x0 - 3, 22, 126, 1, WOOD[1]); g.rect(x0 - 3, 30, 126, 2, WOOD[1])
    for x = x0, x0 + 114, 8 do g.rect(x, 23, 5, 6, WOOD[2]); g.rect(x + 1, 24, 3, 4, "#1c4a44"); g.px(x + 2, 25, "#2a6a58") end
    for x = x0 + 6, x0 + 110, 26 do g.rect(x, 32, 5, 3, WOOD[4]); g.rect(x + 1, 35, 3, 2, WOOD[3]); g.px(x + 2, 37, WOOD[2]) end
    cast(g, x0 - 3, 126, 33)
  end
  -- Lo squarcio al centro.
  for y = 3, 24 do for x = 200, 280 do
    local edge = 34 + math.floor(hash(y // 3, x < 240 and 1 or 2) * 6) - math.abs(y - 13) * 0.5
    if math.abs(x - 240) < edge then g.px(x, y, (math.abs(x - 240) > edge - 2) and "#5567a6" or ((hash(x // 6, y // 4, 3) > 0.7) and "#121a30" or "#090d1a")) end
  end end
  for _, x in ipairs({ 206, 226, 250, 270 }) do
    -- Mensole spezzate.
    local l = 8 + math.floor(hash(x, 3) * 10)
    g.rect(x, 20, 4, l, WOOD[4]); g.rect(x, 20, 1, l, WOOD[5]); g.rect(x + 3, 20, 1, l, WOOD[2]); g.px(x + 1, 20 + l, WOOD[5]); g.px(x + 2, 21 + l, WOOD[3])
  end
  g.line(214, 6, 222, 26, WOOD[4]); g.line(215, 6, 223, 26, WOOD[2]); g.line(268, 5, 258, 22, WOOD[4]); g.line(269, 5, 259, 22, WOOD[2])
  cast(g, 178, 124, 24); cast(g, X0, 33, 22); cast(g, 431, 33, 22)
  -- Calcinacci e assi caduti sotto lo squarcio.
  for i = 0, 30 do
    local x, y = 200 + math.floor(hash(i, 51) * 80), 32 + math.floor(hash(i, 52) * 26)
    local s = 1 + math.floor(hash(i, 53) * 4)
    g.rect(x, y, s + 1, s, i % 4 == 0 and WOOD[4] or STONE[5]); g.rect(x, y, s + 1, 1, i % 4 == 0 and WOOD[5] or STONE[6]); g.rect(x, y + s, s + 1, 1, "#0b1021")
  end
  g.line(196, 46, 214, 40, WOOD[4]); g.line(196, 47, 214, 41, WOOD[2]); g.line(262, 44, 284, 50, WOOD[4]); g.line(262, 45, 284, 51, WOOD[2])
  sideShadow(g)
  moss(g, 20, 80, 200, 245, 20, 8); moss(g, 280, 80, 460, 245, 20, 9)
  ROOMS.cantoria = g
  LIGHTS.cantoria = { windows = { { 240, "#6fd6ff" } }, candles = {} }
end

-- ─── Oggetti con contorno ───────────────────────────────────────────────

local PROPS = {}
local function addProp(name, w, h, ax, ay, fn)
  local g = canvas(w, h); fn(g)
  PROPS[#PROPS + 1] = { name = name, img = g.image(true), w = w, h = h, ax = ax, ay = ay }
end
-- Torre di canne dell'organo (r 10).
addProp("organ_tower", 30, 58, 15, 50, function(g)
  g.box(2, 40, 26, 17, 4, WOOD[4]); g.frame(6, 47, 18, 7, WOOD[2]); g.rect(7, 48, 16, 5, WOOD[3])
  for k = 0, 4 do g.px(9 + k * 3, 50, "#c9a65a") end
  for i, h in ipairs({ 28, 34, 38, 34, 28 }) do
    local x = 3 + (i - 1) * 5
    g.cyl(x, 41 - h, 4, h, "#9a8450"); g.rect(x, 41 - h, 4, 1, "#f0d890"); g.rect(x, 30 - i % 2 * 3, 4, 3, "#14101a"); g.rect(x, 30 - i % 2 * 3, 4, 1, "#f0d890")
  end
  g.rect(1, 36, 28, 3, WOOD[4]); g.rect(1, 36, 28, 1, WOOD[5])
  g.px(6, 16, MOSS[2]); g.px(6, 17, MOSS[2]); g.px(21, 12, MOSS[2]); g.px(21, 13, MOSS[1]); g.px(5, 55, MOSS[2]); g.px(6, 55, MOSS[1])
end)
-- Colonna di marmo del battistero (r 8).
addProp("marble_column", 24, 50, 12, 44, function(g)
  g.box(2, 41, 20, 8, 3, "#6c7894"); g.box(4, 37, 16, 5, 2, "#8c98b4")
  g.cyl(7, 8, 10, 30, "#a4aec4")
  for y = 11, 34 do for x = 7, 16 do if math.sin(x * 0.9 + y * 0.35) > 0.93 then g.px(x, y, "#7c88a8") end end end
  g.rect(6, 8, 12, 1, "#c9a65a"); g.box(3, 2, 18, 6, 2, "#a4aec4")
  g.rect(3, 6, 18, 1, "#c9a65a"); g.px(3, 5, "#d4dae6"); g.px(20, 5, "#6c7894")
  g.rect(8, 36, 8, 1, "#c9a65a"); g.px(5, 46, MOSS[2]); g.px(6, 47, MOSS[1])
end)
-- Credenza della sacrestia: tavolo 40×14 con tovaglia, mazzo di chiavi, calice e cero.
addProp("table", 44, 34, 22, 25, function(g)
  g.rect(2, 13, 40, 11, WOOD[4]); g.rect(2, 13, 40, 1, WOOD[5]); g.rect(2, 24, 40, 7, WOOD[2]); g.rect(2, 24, 40, 1, WOOD[1])
  for _, x in ipairs({ 2, 39 }) do g.rect(x, 24, 3, 9, WOOD[3]) end
  g.rect(12, 13, 20, 11, "#5a3a80"); g.rect(12, 13, 20, 1, "#8a68b0"); g.rect(12, 24, 20, 6, "#452a66"); g.rect(12, 29, 20, 1, "#c9a65a"); g.rect(21, 14, 2, 15, "#7a6338")
  g.rect(6, 9, 2, 9, "#d8e8e0"); g.rect(5, 18, 4, 1, "#c9a65a"); g.flame(6, 8)
  g.rect(34, 10, 5, 3, "#c9a65a"); g.rect(34, 10, 5, 1, "#f0d890"); g.rect(36, 13, 1, 4, "#8a7444"); g.rect(34, 17, 5, 1, "#c9a65a")
  g.frame(15, 16, 4, 4, "#c9a65a"); g.rect(19, 17, 6, 1, "#c9a65a"); g.px(24, 18, "#c9a65a"); g.rect(18, 20, 5, 1, "#8c98b4"); g.px(22, 21, "#8c98b4")
end)

-- ─── Uscita ─────────────────────────────────────────────────────────────

local js = {}
for _, id in ipairs({ "organaro", "acquasantiera", "corale", "sagrestano", "cantoria" }) do
  ROOMS[id].image(false):saveAs(OUT .. "boss_" .. id .. ".png")
  local L = LIGHTS[id]
  local ws, cs = {}, {}
  for _, w in ipairs(L.windows) do ws[#ws + 1] = string.format('{"x":%d,"color":"%s"}', w[1], w[2]) end
  for _, c in ipairs(L.candles) do cs[#cs + 1] = string.format('{"x":%d,"y":%d}', c[1], c[2]) end
  js[#js + 1] = string.format('"boss_%s":{"windows":[%s],"candles":[%s]}', id, table.concat(ws, ","), table.concat(cs, ","))
end
for name, g in pairs(EXTRA) do g.image(false):saveAs(OUT .. "boss_" .. name .. ".png") end
local tw, th = 0, 0
for _, p in ipairs(PROPS) do tw = tw + p.w + 1; th = math.max(th, p.h) end
local atlas, x, ps = Image(tw, th, ColorMode.RGB), 0, {}
for _, p in ipairs(PROPS) do
  atlas:drawImage(p.img, Point(x, 0))
  ps[#ps + 1] = string.format('"%s":[%d,0,%d,%d,%d,%d]', p.name, x, p.w, p.h, p.ax, p.ay)
  x = x + p.w + 1
end
atlas:saveAs(OUT .. "boss_props.png")
local f = io.open(OUT .. "boss_rooms.json", "w")
f:write(string.format('{"rooms":{%s},"props":{%s}}\n', table.concat(js, ","), table.concat(ps, ",")))
f:close()
print("stanze dei boss: 5 fondali, " .. #PROPS .. " oggetti")
