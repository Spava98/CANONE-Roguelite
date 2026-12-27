-- L'Orologio Rovescio (docs/plan/boss-redesign.md §22), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Un quadrante di smalto in una cassa d'ottone, un occhio nel perno, due pesi di ghisa per gambe, le catene che salgono.
-- Le lancette e la pupilla NON sono nei fotogrammi: le disegna la vista, così indicano davvero da dove partono gli aghi.
-- Il json dice, per ogni fotogramma, dov'è il perno e quanto è chiuso l'occhio.
-- Celle 112×112, piedi 14 px sopra il fondo. Forme: 1 vetro intero, 2 fredda con l'occhio spalancato, 3 vetro rotto e ore scivolate.
-- Esce: art/aseprite/bosses/orologio_gd.aseprite, godot/assets/anim/boss2_orologio.png + .json
--       godot/assets/anim/orologio_lancette.png  96×96: 48 angoli (24 per riga), due righe la lunga e due la corta
--       godot/assets/anim/orologio_fx.png        15×15: aghi in 16 angoli (riga 0), piantati (riga 1)
--       godot/assets/anim/orologio_ore.png       32×16: le ore da I a XIII; riga 0 allo specchio, riga 1 dritte

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local sin, cos, abs, floor, max, min, sqrt, PI, atan = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.sqrt, math.pi, math.atan
local hash, lerp, smooth = K.hash, K.lerp, K.smooth
local FW, FH, FOOT = 112, 112, 14
local R = 23
local BRASS = K.ramp { "#1c1410", "#46301c", "#7c5626", "#b08034", "#dcae50", "#f6d888", "#fff4cc" }
local ENAMEL = K.ramp { "#3a3430", "#6e655a", "#a0937e", "#c8bca2", "#e4dac0", "#f4eed8", "#fffcee" }
local COLD = K.ramp { "#2c3036", "#56606a", "#84909a", "#aeb8be", "#d0d8da", "#e8eeec", "#fafffc" }
local IRON = K.ramp { "#0a0c12", "#161a22", "#262c36", "#3c444e", "#5a646e", "#84909a", "#c0ccd0" }
local STEEL = K.ramp { "#10141c", "#28303c", "#4a5664", "#74828e", "#a2b0b8", "#d0dce0", "#f8fffc" }
local WOOD = K.ramp { "#160e0e", "#2e1c16", "#4c2e20", "#6e442c", "#925e3a", "#b8804e", "#dcac74" }
local DARK = K.ramp { "#06070c", "#0c0c14", "#16141c", "#221e26", "#322c34" }
local pc = app.pixelColor
local function rgba(c, a) return pc.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), a or 255) end

-- Una griglia con profondità: chi ha z più alto copre.
local function grid(w, h)
  local g = { r = {}, v = {}, z = {}, m = {}, a = {} }
  function g.set(x, y, z, ramp, v, mat, alpha)
    x, y = floor(x + 0.5), floor(y + 0.5)
    if x < 0 or y < 0 or x >= w or y >= h then return end
    local k = y * w + x
    if g.z[k] and g.z[k] > z then return end
    g.z[k], g.r[k], g.v[k], g.m[k], g.a[k] = z, ramp, v, mat, alpha or 255
  end
  function g.image()
    local img = Image(w, h, ColorMode.RGB)
    local function has(x, y) local k = y * w + x return x >= 0 and y >= 0 and x < w and y < h and g.r[k] and g.a[k] == 255 end
    for y = 0, h - 1 do for x = 0, w - 1 do
      local k = y * w + x
      if g.r[k] then
        local v = g.v[k]
        local function edge(j) return g.m[j] and g.m[j] ~= g.m[k] and g.z[j] > g.z[k] end
        if edge(k - 1) or edge(k + 1) or edge(k - w) or edge(k + w) then v = v - 0.24 end
        if g.a[k] == 255 and (not has(x, y - 1) or not has(x - 1, y)) then v = v + 0.1 end
        img:drawPixel(x, y, rgba(K.shade(g.r[k], max(0, min(1, v)), x + 64, y + 64, 0.28), g.a[k]))
      elseif has(x - 1, y) or has(x + 1, y) or has(x, y - 1) or has(x, y + 1) then
        img:drawPixel(x, y, pc.rgba(8, 10, 20, 255))
      end
    end end
    return img
  end
  return g
end

-- Le ore sul suo quadrante: tacche a mazzetti, il XII più grande. Nella terza forma scivolano giù.
local function numerals(o)
  local out = {}
  for i = 0, 11 do
    local a = -PI / 2 - i * PI / 6
    local slip = o.form == 3 and (o.slip or 1) or 0
    local x, y = cos(a) * 15.5, sin(a) * 15.5
    local tilt = a + PI / 2
    if slip > 0 then
      local q = slip * hash(i, 3, 7)
      y = min(y + q * 9, sqrt(max(0, 17.5 ^ 2 - x * x)))
      tilt = tilt + (hash(i, 5, 7) - 0.5) * 2.4 * slip
    end
    if not (o.wipe and i / 12 < o.wipe) then
      local n = i == 0 and 3 or i % 3 == 0 and 2 or 1
      for s = 1, n do for t = -2.5, 2.5, 0.5 do
        local u = (s - (n + 1) / 2) * 1.9
        out[#out + 1] = { x, y, u * cos(tilt) - t * sin(tilt), u * sin(tilt) + t * cos(tilt) }
      end end
    end
  end
  return out
end

-- o: form, lean (rotazione), x, y (spostamento del quadrante, su positivo), yaw (gira di lato), lid (0 aperto – 1 chiuso),
--    l / r = piedi {x, su}, sag (la cassa cade verso i pesi), slip, wipe (ore cancellate), thirteen (0–1), chain (0–1: quanto si vedono)
local function clock(o)
  local g = grid(FW, FH)
  local form = o.form or 1
  local face = form == 1 and ENAMEL or COLD
  local lean, yaw = o.lean or 0, o.yaw or 0
  local cx, cy = FW / 2 + (o.x or 0), FH - FOOT - 45 - (o.y or 0) + (o.sag or 0)
  local cl, sl, sq = cos(lean), sin(lean), max(0.25, cos(yaw))
  local function at(u, v) u = u * sq return cx + cl * u - sl * v, cy + sl * u + cl * v end
  local rr = R + 5
  -- Spessore della cassa, dietro.
  for d = 1, 6 do
    local ox = -sin(yaw) * d * 1.5
    for a = 0, 1, 1 / 260 do
      local t = a * 2 * PI
      local x, y = at(cos(t) * rr, sin(t) * rr)
      for q = 0, 1 do g.set(x + ox - q * cos(t), y + d * 0.35 - q * sin(t), -d, WOOD, 0.45 - sin(t) * 0.2 - d * 0.03, 1) end
    end
  end
  -- Cassa, smalto, vetro.
  local step = 0.5
  for v = -rr, rr, step do for u = -rr, rr, step do
    local r = sqrt(u * u + v * v)
    if r <= rr then
      local x, y = at(u, v)
      local wx, wy = cl * u - sl * v, sl * u + cl * v
      local a = atan(v, u)
      if r > R then
        -- Il bordo d'ottone, tondo, con dodici borchie.
        local k = (r - R) / (rr - R) * 2 - 1
        local L = K.light(wx / r * k * 0.9, wy / r * k * 0.9, sqrt(max(0, 1 - (k * 0.9) ^ 2)))
        local stud = abs(K.wrap(a * 12) / 12) * r < 1 and abs(k) < 0.45
        g.set(x, y, 2, BRASS, L * 0.86 + (stud and 0.24 or 0) - (hash(floor(a * 9), form, 2) > 0.86 and 0.14 or 0), 2)
      else
        local n = 0.72 - (wx + wy) / R * 0.09 - max(0, r / R - 0.82) * 0.9
        if form == 2 then n = n - 0.04 end
        -- Smalto: ombre morbide, cavillature.
        n = n + (hash(floor(u / 2), floor(v / 2), 4) - 0.5) * 0.05
        local ring = abs(r - 20.6) < 0.45 or abs(r - 9.4) < 0.4
        if ring then n = n - 0.26 end
        g.set(x, y, 1, face, n, 3)
      end
    end
  end end
  -- Crepe dello smalto.
  local function crack(a, r0, r1, seed, wide)
    local u, v = cos(a) * r0, sin(a) * r0
    local d = a
    for i = 0, floor((r1 - r0) / 0.5) do
      d = a + (hash(i // 5, seed, 3) - 0.5) * 1.8
      u, v = u + cos(d) * 0.5, v + sin(d) * 0.5
      if u * u + v * v > R * R then break end
      local x, y = at(u, v)
      g.set(x, y, 3, DARK, 0.5, 3)
      if wide then local x2, y2 = at(u + 0.9, v) g.set(x2, y2, 3, DARK, 0.2, 3) local x3, y3 = at(u + 1.8, v) g.set(x3, y3, 2.5, face, 0.95, 3) end
    end
  end
  crack(2.2, 12, 23, 1) crack(2.5, 15, 22, 2)
  if form >= 2 then crack(-0.6, 9, 23, 3) crack(0.9, 11, 23, 4) end
  if form == 3 then crack(-1.9, 8, 24, 5, true) crack(-0.6, 8, 24, 6, true) crack(1.4, 8, 24, 7, true) crack(3.0, 8, 24, 8, true) end
  -- Finché dondola appena, i tratti restano dritti: se no sfarfallano.
  for _, q in ipairs(numerals(o)) do
    local x, y = at(q[1], q[2])
    if abs(lean) < 0.12 then x, y = floor(x + 0.5) + q[3], floor(y + 0.5) + q[4] else x, y = at(q[1] + q[3], q[2] + q[4]) end
    g.set(x, y, 4, DARK, 0.45, 3)
  end
  if (o.thirteen or 0) > 0 then
    -- Il XIII, dove non c'era niente: tre tratti chiari, fra le altre.
    for s = -2, 2 do for t = -3, 3, 0.5 do
      local u = s == -2 and t * 0.6 - 3 or s == -1 and -t * 0.6 - 3 or s * 2 + 0.6
      local x, y = at(u - 14 + 0, t + 1.5)
      g.set(x, y, 5, STEEL, 0.5 + 0.5 * o.thirteen, 5)
    end end
  end
  -- Vetro: un riflesso di traverso; rotto, restano schegge sul bordo.
  if form < 3 then
    for q = -1, 1, 2 do for t = -16, 16, 0.5 do
      local u, v = -9 + q * 1.6 + t * 0.55, -6 - t * 0.55
      if u * u + v * v < 21 ^ 2 and u * u + v * v > 10 ^ 2 then local x, y = at(u, v) local k = floor(y + 0.5) * FW + floor(x + 0.5) if g.m[k] == 3 and g.v[k] then g.v[k] = g.v[k] + 0.13 end end
    end end
  else
    for i = 0, 8 do
      local a = i / 9 * 2 * PI + hash(i, 1, 9) * 0.5
      local len = 4 + hash(i, 2, 9) * 6
      for d = 0, len, 0.5 do local w = (1 - d / len) * 2.6 for q = -w, w, 0.5 do
        local x, y = at(cos(a) * (R - d) - sin(a) * q, sin(a) * (R - d) + cos(a) * q)
        g.set(x, y, 6, STEEL, abs(q) > w - 0.6 and 0.95 or 0.62 + d * 0.02, 6)
      end end
    end
  end
  -- L'occhio nel perno: ghiera, bianco, iride. La pupilla la mette la vista.
  local lid = o.lid or 0
  for v = -8.5, 8.5, step do for u = -8.5, 8.5, step do
    local r = sqrt(u * u + v * v)
    local x, y = at(u, v)
    if r <= 8.5 and r > 6.6 then
      local k = (r - 7.55) / 1
      g.set(x, y, 7, BRASS, 0.5 - (u + v) / r * 0.24 * (k > 0 and 1 or -0.6), 7)
    elseif r <= 6.6 then
      local open = 6.6 * (1 - lid) * sqrt(max(0, 1 - (u / 6.9) ^ 2))
      if v < -open or v > open * 0.9 + 0.2 then
        g.set(x, y, 8, BRASS, 0.42 - v * 0.035 + (abs(abs(v) - open) < 0.7 and -0.3 or 0), 8)
      else
        g.set(x, y, 7.5, ENAMEL, 0.86 - (r / 6.6) ^ 2 * 0.24 - (v < -open + 1.4 and 0.3 or 0), 9)
      end
    end
  end end
  -- Frontone d'ottone in cima, con l'anello delle catene.
  for i = -9, 9, 0.5 do for j = 0, 6 * (1 - (i / 9.5) ^ 2), 0.5 do
    local x, y = at(i, -rr - j + 1)
    g.set(x, y, 1.5, BRASS, 0.62 - i * 0.03 + (j > 3 and 0.1 or -0.05), 10)
  end end
  for a = 0, 2 * PI, 0.1 do for q = 0, 1 do local x, y = at(cos(a) * (3 - q), -rr - 8 + sin(a) * (3 - q)) g.set(x, y, 1.4, BRASS, 0.6 - sin(a) * 0.2, 11) end end
  -- Le catene, che salgono e si perdono nel buio.
  local topx, topy = at(0, -rr - 10)
  local vis = o.chain == nil and 1 or o.chain
  if vis > 0 then for s = -1, 1, 2 do
    for i = 0, 40 do
      local y = topy - i
      local x = topx + s * (1.5 + i * 0.22)
      local al = floor(255 * vis * max(0, 1 - i / 30))
      if y >= 0 and al > 20 then
        local q = i % 4
        g.set(x, y, 0.5, IRON, q < 2 and 0.86 or 0.5, 12, al)
        if q < 2 then g.set(x + s, y, 0.5, IRON, 0.5, 12, al) end
      end
    end
  end end
  -- I pesi di ghisa: due cilindri con l'anello, appesi a due catene corte. Sono le sue gambe.
  for s, f in pairs { [-1] = o.l or { -10, 0 }, [1] = o.r or { 10, 0 } } do
    local fx, fy = FW / 2 + f[1], FH - FOOT - f[2]
    local hx, hy = at(s * 11, rr - 3)
    local d = abs(fy - 16 - hy) + 1
    for i = 0, d do
      local k = i / d
      g.set(lerp(hx, fx, k), lerp(hy, fy - 16, k), 0.2, IRON, i % 4 < 2 and 0.86 or 0.4, 13)
      g.set(lerp(hx, fx, k) + 1, lerp(hy, fy - 16, k), 0.2, IRON, i % 4 < 2 and 0.6 or 0.3, 13)
    end
    local z = 3 + s * 0.2
    for y = -15, 0, 0.5 do
      local w = y < -13 and 2.5 or y < -11.5 and 4.6 or y > -1.5 and 6.2 or 5.6
      for x = -w, w, 0.5 do
        local n = x / w
        local v = K.light(n * 0.95, -0.12, sqrt(max(0, 1 - n * n * 0.9))) * 0.92 + 0.02
        local band = y > -10 and y < -8.6 or y > -4 and y < -2.8
        g.set(fx + x, fy + y + (1 - n * n) * 1.4, z, band and BRASS or IRON, v + (band and 0.02 or 0.12) - (hash(floor(x), floor(y), 6) > 0.92 and 0.16 or 0), s < 0 and 14 or 15)
      end
    end
  end
  return g.image(), { floor(cx + 0.5), floor(cy + 0.5), lid }
end

-- ─── Animazioni ─────────────────────────────────────────────────────────

local ANIMS = {}
local function add(name, n, ms, fn)
  local a = { name = name, frames = {}, eyes = {}, ms = ms }
  for i = 0, n - 1 do
    local o = fn(i, n > 1 and i / (n - 1) or 0)
    o.form = o.form or tonumber(name:match("^f(%d)")) or 2
    if o.form == 3 and o.thirteen == nil then o.thirteen = 1 end
    a.frames[i + 1], a.eyes[i + 1] = clock(o)
  end
  ANIMS[#ANIMS + 1] = a
end
local function wave(i, n, p) return sin(i / n * 2 * PI + (p or 0)) end
for form = 1, 3 do
  local p = "f" .. form .. "_"
  local t = form == 3 and 0.09 or 0
  -- Oscilla come un pendolo, un colpo a battuta.
  add(p .. "idle", 8, 125, function(i) local w = wave(i, 8) return { lean = t + w * 0.05, x = w * 1.5, y = abs(w) * 1.2, lid = i == 6 and 0.55 or 0 } end)
  add(p .. "passo", 6, 40, function(i, k) local h = sin(k * PI) return { lean = -0.16 * h + t, y = h * 5, l = { -10 - h * 3, i < 3 and h * 9 or h * 3 }, r = { 10 - h * 3, i >= 3 and h * 9 or h * 3 } } end)
  -- Gira le lancette: piantato, i pesi larghi, la cassa trema.
  add(p .. "gira", 8, 60, function(i) local w = wave(i, 8) return { lean = t + w * 0.07, x = cos(i / 8 * 2 * PI) * 1.5, y = 1, sag = 2, l = { -14, 0 }, r = { 14, 0 } } end)
  -- Trattiene il tempo: occhio chiuso, tutto fermo.
  add(p .. "ferma", 4, 70, function(i) return { lean = t, y = 4 + (i % 2) * 0.6, lid = min(1, 0.4 + i * 0.3), l = { -13, 0 }, r = { 13, 0 } } end)
  add(p .. "punta", 6, 70, function(i, k) local q = smooth(0, 1, k) return { lean = t + 0.26 * q, x = 5 * q, sag = 6 * q, lid = 0.3 * q, l = { -13 - 2 * q, 0 }, r = { 12 + (i % 2) * q, 0 } } end)
  add(p .. "scatto", 4, 45, function(i) return { lean = -0.34 + t, x = -4, y = 2 + i % 2, lid = 0.15, l = { 3 + i % 2 * 2, 5 + i }, r = { 20 - i % 2 * 2, 8 - i } } end)
  -- Fermo: i pesi aggrovigliati, l'occhio che non sa dove guardare.
  add(p .. "fermo", 6, 130, function(i) local w = wave(i, 6) return { lean = t + 0.16 + w * 0.05, x = 2 + w, sag = 9, lid = 0.48 + w * 0.1, l = { 7, 0 }, r = { -6, 1 } } end)
  if form > 1 then
    -- A mezzanotte: dritto come una torre.
    add(p .. "alza", 6, 90, function(i, k) return { y = 5 * smooth(0, 0.6, k) + (i % 2) * 0.5, lean = t * (1 - k), lid = 0, l = { -9, 0 }, r = { 9, 0 } } end)
  end
end
-- Cambio 1: torna sul perno, si raffredda, si ferma, riparte dalla parte sbagliata.
add("trans1", 16, 167, function(i)
  local w = i % 2 == 0 and 1 or -1
  if i < 5 then return { form = 1, lean = 0.12 * w * (1 - i / 5), y = i, lid = 0 } end
  if i < 10 then return { form = i < 7 and 1 or 2, y = 5, lid = min(1, (i - 4) * 0.25), l = { -9, 0 }, r = { 9, 0 } } end
  return { form = 2, y = 5 - (i - 10) * 0.6, lean = -0.05 * w * (i - 9) / 6, lid = i == 10 and 0.5 or 0, l = { -9 - (i - 10), 0 }, r = { 9 + (i - 10), 0 } }
end)
-- Cambio 2: corre a perdifiato, le ore spariscono, poi compare il XIII e il vetro si rompe.
add("trans2", 18, 167, function(i)
  local w = i % 2 == 0 and 1 or -1
  if i < 11 then return { form = 2, lean = 0.02 * w * i / 2, x = w * i * 0.15, y = 2, wipe = (i + 1) / 11 * 1.01, l = { -13, 0 }, r = { 13, 0 }, thirteen = 0 } end
  if i < 13 then return { form = 2, wipe = 1.1, lid = 0.2, y = 3, thirteen = (i - 10) / 2 } end
  return { form = 3, slip = min(1, (i - 12) / 4), lean = 0.1 * w * (18 - i) / 5 + 0.05, sag = i == 13 and 5 or 2, lid = 0, thirteen = 1 }
end)
-- Addio: tutto fermo, uno scatto in avanti, poi si posa.
add("addio", 12, 100, function(i, k)
  local q = smooth(0, 1, max(0, k - 0.3) / 0.7)
  return { form = 3, slip = 1 - q, lean = 0.09 * (1 - q), sag = 3 + 6 * q, lid = q, chain = 1 - q * 0.75, l = { -11 - q * 2, 0 }, r = { 11 + q * 2, 0 }, thirteen = 1 }
end)

local cols = 0
for _, a in ipairs(ANIMS) do cols = max(cols, #a.frames) end
local img = Image(FW * cols, FH * #ANIMS, ColorMode.RGB)
local json, n = {}, 0
local spr = Sprite(FW, FH, ColorMode.RGB)
for r, a in ipairs(ANIMS) do
  local from, eyes = n + 1, {}
  for k, im in ipairs(a.frames) do
    n = n + 1
    if n > 1 then spr:newEmptyFrame() end
    spr:newCel(spr.layers[1], n, im)
    spr.frames[n].duration = a.ms / 1000
    img:drawImage(im, Point((k - 1) * FW, (r - 1) * FH))
    eyes[k] = string.format("[%d,%d,%.2f]", a.eyes[k][1], a.eyes[k][2], a.eyes[k][3])
  end
  spr:newTag(from, n).name = a.name
  json[#json + 1] = string.format('"%s":{"row":%d,"n":%d,"ms":%d,"eye":[%s]}', a.name, r - 1, #a.frames, a.ms, table.concat(eyes, ","))
end
spr:saveAs(ROOT .. "art/aseprite/bosses/orologio_gd.aseprite")
spr:close()
img:saveAs(ANIM .. "boss2_orologio.png")
local fh = io.open(ANIM .. "boss2_orologio.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"foot":%d,"anims":{%s}}', FW, FH, FH - FOOT, table.concat(json, ",")))
fh:close()

-- ─── Le lancette: spade d'acciaio col codolo d'ottone ───────────────────

local HN = 48
local out = Image(96 * 24, 96 * 4, ColorMode.RGB)
for kind = 0, 1 do for i = 0, HN - 1 do
  local g = grid(96, 96)
  local a = i / HN * 2 * PI
  local len = kind == 0 and 44 or 33
  local wide = kind == 0 and 2.6 or 3.4
  for t = -5, len, 0.4 do
    local w
    if t < 6 then w = 1.7 elseif t < len * 0.42 then w = lerp(1.7, wide, (t - 6) / (len * 0.42 - 6)) else w = wide * (1 - (t - len * 0.42) / (len * 0.58)) ^ 0.75 end
    for q = -w, w, 0.4 do
      local x, y = 48 + cos(a) * t - sin(a) * q, 48 + sin(a) * t + cos(a) * q
      -- Due facce, una in luce e una in ombra, col filo in mezzo.
      local ny = (q > 0 and 1 or -1)
      local L = 0.6 - (-sin(a) + cos(a)) * ny * 0.2
      if t < 7 then g.set(x, y, 2, BRASS, L + 0.06, 1) else g.set(x, y, 1, STEEL, abs(q) < 0.4 and 0.98 or L + 0.04, 2) end
    end
  end
  out:drawImage(g.image(), Point((i % 24) * 96, (kind * 2 + i // 24) * 96))
end end
out:saveAs(ANIM .. "orologio_lancette.png")

-- ─── Aghi ───────────────────────────────────────────────────────────────

out = Image(15 * 16, 30, ColorMode.RGB)
local PINK = K.ramp { "#5a1428", "#a82848", "#ff5a7a", "#ff9aae", "#fff0f0" }
for kind = 0, 1 do for i = 0, 15 do
  local g = grid(15, 15)
  local a = i / 16 * 2 * PI
  for t = -5, 5, 0.4 do
    local w = t < -2 and 0.5 or 1.2 * (1 - (t + 2) / 7.5)
    for q = -w, w, 0.4 do g.set(7 + cos(a) * t - sin(a) * q, 7 + sin(a) * t + cos(a) * q, 1, kind == 0 and PINK or IRON, kind == 0 and (t > 2 and 0.95 or 0.55) or 0.7, 1) end
  end
  if kind == 0 then for u = -1, 1 do for v = -1, 1 do if abs(u) + abs(v) < 2 then g.set(7 - cos(a) * 4 + u, 7 - sin(a) * 4 + v, 2, BRASS, 0.8, 2) end end end end
  out:drawImage(g.image(), Point(i * 15, kind * 15))
end end
out:saveAs(ANIM .. "orologio_fx.png")

-- ─── Le ore del pavimento ───────────────────────────────────────────────

local ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII" }
local WIDE = { I = 3, V = 7, X = 7 }
out = Image(32 * 13, 32, ColorMode.RGB)
for n = 1, 13 do for flip = 0, 1 do
  local cell = {}
  local function dot(x, y, v) if x >= 0 and x < 32 and y >= 0 and y < 16 then cell[y * 32 + x] = max(cell[y * 32 + x] or 0, v) end end
  local w = -1
  for c in ROMAN[n]:gmatch(".") do w = w + WIDE[c] + 1 end
  local x0 = floor((32 - w) / 2)
  for c in ROMAN[n]:gmatch(".") do
    for y = 0, 10 do
      local k = y / 10
      if c == "I" then dot(x0 + 1, y + 2, 1) dot(x0, y + 2, 0.7)
      elseif c == "V" then local d = floor(k * 3 + 0.5) dot(x0 + d, y + 2, 1) dot(x0 + d + 1, y + 2, 0.8) dot(x0 + 6 - d, y + 2, 0.6)
      else local d = floor(k * 5 + 0.5) dot(x0 + d, y + 2, 1) dot(x0 + d + 1, y + 2, 0.8) dot(x0 + 6 - d, y + 2, 0.6) end
    end
    for x = 0, WIDE[c] - 1 do if c == "I" or x < 2 or x > WIDE[c] - 3 then dot(x0 + x, 1, 0.9) if c ~= "V" then dot(x0 + x, 13, 0.9) end end end
    if c == "V" then dot(x0 + 3, 13, 0.9) end
    x0 = x0 + WIDE[c] + 1
  end
  for y = 0, 15 do for x = 0, 31 do
    local v = cell[y * 32 + x]
    local X = flip == 0 and 31 - x or x
    if v then
      v = v * (0.86 + hash(x, y, n) * 0.14)
      out:drawPixel((n - 1) * 32 + X, flip * 16 + y, pc.rgba(floor(255 * v), floor(252 * v), floor(240 * v), 255))
    elseif cell[(y - 1) * 32 + x - 1] and x > 0 and y > 0 then out:drawPixel((n - 1) * 32 + X, flip * 16 + y, pc.rgba(8, 10, 20, 170)) end
  end end
end end
out:saveAs(ANIM .. "orologio_ore.png")
return #ANIMS .. " animazioni dell'Orologio, foglio " .. img.width .. "x" .. img.height .. ", fotogrammi " .. n
