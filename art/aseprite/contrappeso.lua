-- Il Contrappeso (docs/plan/boss-redesign.md §20), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Un blocco di pietra con due fasce di ferro e cent'anni di tacche: un solido vero, proiettato punto per punto, che può
-- sollevarsi, pendere e affondare. Le braccia sono catene col gancio. Niente faccia, quindi niente schiena: si gira appena.
-- Celle 96×88: x = 0 al centro, y = 0 il pavimento sotto di lui, 10 px sotto. Due forme: 1 composto, 2 con la fascia alta
-- spezzata e senza il braccio destro (la catena che va a te la disegna view/contrappeso_view.gd).
-- Esce: art/aseprite/bosses/contrappeso_gd.aseprite, godot/assets/anim/mini_contrappeso.png + .json
--       nel json, per ogni fotogramma: `r` l'anello in cima, `s` l'attacco del braccio destro
--       godot/assets/anim/contrappeso_fx.png  32×40 ×4: i tre pesi che cadono, e il gancio (l'ultima cella)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local sin, cos, abs, floor, max, min, sqrt, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.sqrt, math.pi
local hash, lerp, smooth = K.hash, K.lerp, K.smooth
local FW, FH, FOOT = 96, 88, 10
local ROCK = K.ramp { "#0f0e12", "#232126", "#3c393b", "#5a5652", "#7d786f", "#a39c8c", "#cdc5b0", "#f2ead2" }
local IRON = K.ramp { "#0a0c12", "#181c24", "#2c333c", "#48525c", "#6c7880", "#9aa6aa", "#d4dcd8" }
local HEMP = K.ramp { "#1c1410", "#3a2c1c", "#5e482a", "#8a6c3c", "#b08c50", "#d4b478", "#f4deaa" }
local pc = app.pixelColor
local SE, CE = 0.42, 0.907
-- Mezza larghezza, mezza profondità, altezza.
local HX, HY, HT = 16, 12, 30

local function canvas() return { z = {}, r = {}, v = {}, c = {}, m = {} } end
local function spot(x, y, z) return x + FW / 2, y * SE - z * CE + FH - FOOT end
local function put(g, x, y, z, nx, ny, nz, ramp, dv, mat)
  if z < 0 then return end
  local X, Y = spot(x, y, z)
  X, Y = floor(X), floor(Y)
  if X < 0 or Y < 0 or X >= FW or Y >= FH then return end
  local d = y * CE + z * SE
  local k = Y * FW + X
  if g.z[k] and g.z[k] >= d then return end
  local sx, sy, sz = nx, ny * SE - nz * CE, ny * CE + nz * SE
  if sz < -0.1 then return end
  g.z[k] = d
  g.r[k], g.v[k], g.m[k] = ramp, K.light(sx, sy, max(0, sz)) * 0.86 + 0.02 + dv, mat
end
local function ball(g, x, y, z, r, ramp, dv, mat)
  local n = max(5, floor(r * 5))
  for i = 0, n do for j = 0, n * 2 do
    local a, b = i / n * PI, j / n * PI
    local nx, ny, nz = sin(a) * cos(b), sin(a) * sin(b), cos(a)
    put(g, x + nx * r, y + ny * r, z + nz * r, nx, ny, nz, ramp, dv or 0, mat or 3)
  end end
end
-- Una catena fra due punti, con la pancia: anelli alternati, di faccia e di taglio.
local function chain(g, a, b, sag)
  local L = sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2) + sag
  local n = max(2, floor(L / 3.4 + 0.5))
  for i = 0, n do
    local k = i / n
    local x, y, z = lerp(a[1], b[1], k), lerp(a[2], b[2], k), max(1.4, lerp(a[3], b[3], k) - sin(k * PI) * sag)
    ball(g, x, y, z, i % 2 == 0 and 2.1 or 1.5, IRON, i % 2 == 0 and 0.12 or -0.1, 3 + i % 2)
  end
end
local function hook(g, p, s)
  for i = 0, 9 do
    local a = -0.6 + i / 9 * 4.2
    ball(g, p[1] + s * (1.6 - cos(a) * 3.4), p[2], max(1.4, p[3] - 3.4 - sin(a) * 3.4), 1.5, IRON, 0.16, 6)
  end
end

-- o: yaw, lean (di lato, sullo spigolo), nod (indietro), lift, sink, l / r = ganci {x, y, z}, sag, ring (anello alzato 0–1),
--    rope (dove pende il moncone), form, crack
local function block(o)
  local g = canvas()
  local yaw, lean, nod = o.yaw or 0, o.lean or 0, o.nod or 0
  local cy, sy, cl, sl, cn, sn = cos(yaw), sin(yaw), cos(lean), sin(lean), cos(nod), sin(nod)
  local up = (o.lift or 0) - (o.sink or 0)
  -- Gira su se stesso, poi pende sullo spigolo d'appoggio.
  local px, py = lean > 0 and HX or -HX, nod > 0 and HY or -HY
  local function rot(x, y, z)
    x, y = cy * x - sy * y, sy * x + cy * y
    x, z = cl * x + sl * z, -sl * x + cl * z
    y, z = cn * y - sn * z, sn * y + cn * z
    return x, y, z
  end
  local lo = 0
  for _, a in ipairs { -HX, HX } do for _, b in ipairs { -HY, HY } do local _, _, z = rot(a, b, 0) lo = min(lo, z) end end
  local function at(x, y, z) local a, b, c = rot(x, y, z) return a - (rot(px, 0, 0) - px) * min(1, abs(lean) * 4), b, c - lo + up end
  -- Pietra: grana, scheggiature agli spigoli, tacche a gruppi di cinque.
  local function stone(face, u, v, edge)
    local d = (hash(floor(u / 2), floor(v / 2), face) - 0.5) * 0.13 + (hash(floor(u / 5), floor(v / 4), face + 9) - 0.5) * 0.1
    if edge < 1.1 then d = d + 0.16 - (hash(floor(u / 3), floor(v / 3), face + 3) > 0.72 and 0.3 or 0) end
    return d
  end
  local function band(z)
    if z > 4.5 and z < 9 then return 1 end
    if z > 20.5 and z < 25 then return 2 end
  end
  local function wall(u, z, nx, ny, face, span)
    local b = band(z)
    local out = 0
    local ramp, dv, mat = ROCK, stone(face, u, z, min(span - abs(u), min(z, HT - z))), 1
    if b == 2 and o.form == 2 and (face == 1 and u > -4 + sin(z) * 1.2 or face == 2) then
      -- Dove la fascia si è spezzata resta il segno più chiaro della pietra protetta dalla ruggine.
      b = nil
      dv = dv + 0.12
    end
    if b then
      ramp, out, mat = IRON, 1.2, 2
      local e = b == 1 and z - 4.5 or z - 20.5
      dv = 0.08 + (e > 3.4 and 0.22 or e < 0.9 and -0.18 or 0)
      if abs((u + 60) % 8 - 4) < 0.9 and e > 1.4 and e < 3.1 then dv = dv + 0.34 end
    elseif face == 1 then
      -- Le tacche: quattro in piedi e una di traverso.
      dv = dv * 0.4 + 0.07
      local q, w = floor((u + 13.4) / 9.2), (u + 13.4) % 9.2
      if u > -13.4 and u < 13.4 and z > 11 and z < 18.6 then
        local cut = w < 7.4 and w % 2 < 0.95
        if q ~= 2 and abs((z - 11.6) - w * 0.8) < 0.6 and w < 7.6 then cut = true end
        if cut then dv = dv - 0.36 end
      end
      if o.crack and abs(u - 5 - sin(z * 0.7) * 2.2 - (z - 15) * 0.25) < 0.55 then dv = dv - 0.42 end
    end
    return ramp, dv, out, mat
  end
  local st = 0.42
  for zi = 0, HT / st do
    local z = zi * st
    for ui = -HX / st, HX / st do
      local u = ui * st
      local ramp, dv, out, mat = wall(u, z, 0, 1, 1, HX)
      local x, y, h = at(u, HY + out, z) local nx, ny, nz = rot(0, 1, 0)
      put(g, x, y, h, nx, ny, nz, ramp, dv + 0.1, mat)
    end
    for ui = -HY / st, HY / st do
      local u = ui * st
      for s = -1, 1, 2 do
        local ramp, dv, out, mat = wall(u, z, s, 0, s > 0 and 2 or 3, HY)
        local x, y, h = at(s * (HX + out), u, z) local nx, ny, nz = rot(s, 0, 0)
        put(g, x, y, h, nx, ny, nz, ramp, dv + 0.06, mat)
      end
    end
  end
  for xi = -HX / st, HX / st do for yi = -HY / st, HY / st do
    local a, b = xi * st, yi * st
    local x, y, h = at(a, b, HT) local nx, ny, nz = rot(0, 0, 1)
    put(g, x, y, h, nx, ny, nz, ROCK, stone(5, a, b, min(HX - abs(a), HY - abs(b))) - 0.12, 1)
    if o.lift and o.lift > 0 or lean ~= 0 then x, y, h = at(a, b, 0) put(g, x, y, h, 0, 0, -1, ROCK, -0.3, 1) end
  end end
  -- L'anello in cima, e il moncone di corda.
  local ra = 0.5 + 0.9 * (o.ring or 0.4)
  local rx, ry, rz = at(0, 0, HT + 1)
  for i = 0, 26 do
    local a = i / 26 * 2 * PI
    local q, h = cos(a) * 5.4, 4.6 + sin(a) * 5
    ball(g, rx + q, ry - cos(ra) * h * 0.5, rz + sin(ra) * h, 1.5, IRON, 0.16, 5)
  end
  local tx, tz = rx + (o.rope or 5), rz + sin(ra) * 7
  for i = 0, 8 do
    local k = i / 8
    ball(g, lerp(rx, tx, k), ry + 2 + 6 * k, tz + 2 * sin(k * PI) - 9 * k * k, 1.9 - (i > 6 and 0.3 or 0), HEMP, (i % 2 == 0 and 0.1 or -0.12), 7)
  end
  for i = -1, 1 do ball(g, tx + i * 1.8, ry + 9, tz - 11 - (i == 0 and 1.5 or 0), 0.8, HEMP, 0.24, 7) end
  -- La fascia spezzata: due lingue di ferro che si arricciano.
  if o.form == 2 then
    for i = 0, 7 do
      local x, y, h = at(-4 + i * 0.7, HY + 2 + i * 0.75, 22.6 - i * i * 0.12)
      for j = -1, 1 do ball(g, x, y, h + j * 1.2, 1.1, IRON, 0.12, 6) end
    end
  end
  -- Le braccia.
  local function arm(s, h)
    local x, y, z = at(s * (HX + 2.4), 2, 22.6)
    ball(g, x, y, z, 2.6, IRON, 0.12, 6)
    if h then chain(g, { x, y, z }, { h[1], h[2], h[3] }, o.sag or 3) hook(g, h, s) end
    return x, y, z
  end
  arm(-1, o.l or { -HX - 7, 5, 7 })
  local sx2, sy2, sz2 = arm(1, o.form ~= 2 and (o.r or { HX + 7, 5, 7 }) or o.r)
  -- Immagine: contorno d'inchiostro, luce sullo spigolo alto, fessure fra i pezzi.
  local img = Image(FW, FH, ColorMode.RGB)
  local function has(x, y) return x >= 0 and y >= 0 and x < FW and y < FH and g.r[y * FW + x] end
  for y = 0, FH - 1 do for x = 0, FW - 1 do
    local k = y * FW + x
    if g.r[k] then
      local v = g.v[k]
      local function edge(j) return g.m[j] and g.m[j] ~= g.m[k] and g.z[j] > g.z[k] + 1.2 end
      if edge(k - 1) or edge(k + 1) or edge(k - FW) or edge(k + FW) then v = v - 0.26 end
      if not has(x, y - 1) or not has(x - 1, y) then v = v + 0.12 end
      local c = K.shade(g.r[k], max(0, min(1, v)), x + 64, y + 64, 0.32)
      img:drawPixel(x, y, pc.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), 255))
    elseif has(x - 1, y) or has(x + 1, y) or has(x, y - 1) or has(x, y + 1) then
      img:drawPixel(x, y, pc.rgba(8, 10, 20, 255))
    end
  end end
  local function pt(x, y, z) local a, b = spot(x, y, z) return string.format("[%d,%d]", floor(a - FW / 2 + 0.5), floor(b - (FH - FOOT) + 0.5)) end
  return img, string.format('{"r":%s,"s":%s}', pt(rx, ry, rz + sin(ra) * 9), pt(sx2, sy2, sz2))
end

-- ─── Animazioni ─────────────────────────────────────────────────────────

local ANIMS = {}
local function add(name, n, ms, fn)
  local a = { name = name, frames = {}, at = {}, ms = ms }
  for i = 0, n - 1 do
    local o = fn(i, n > 1 and i / (n - 1) or 0)
    o.form = o.form or tonumber(name:match("^f(%d)")) or 2
    a.frames[#a.frames + 1], a.at[#a.at + 1] = block(o)
  end
  ANIMS[#ANIMS + 1] = a
end
local function wave(i, n, p) return sin(i / n * 2 * PI + (p or 0)) end
for form = 1, 2 do
  local p = "f" .. form .. "_"
  local tilt = form == 2 and 0.05 or 0
  -- Fermo: pesa. Si muovono solo i ganci e il moncone.
  add(p .. "idle", 6, 150, function(i) local w = wave(i, 6) return { yaw = 0.16, lean = tilt, l = { -HX - 7 + w, 5, 7 }, r = form == 1 and { HX + 7 + w, 5, 7 } or nil, rope = 5 + w * 1.2 } end)
  -- Si sposta: come se qualcuno lo tirasse dall'alto.
  add(p .. "passo", 8, 80, function(i)
    local w, h = wave(i, 8), max(0, sin(i / 8 * 2 * PI))
    return { yaw = 0.16 + w * 0.05, lean = tilt + w * 0.07, lift = 2 + h * 4, l = { -HX - 7 - w * 2, 5, 8 + h * 4 }, r = form == 1 and { HX + 7 - w * 2, 5, 8 + h * 4 } or nil, ring = 0.9, rope = 4 - w * 2 }
  end)
  -- Oscillazione: tirato indietro come un pendolo, poi giù.
  add(p .. "su", 6, 100, function(_, k)
    local q = smooth(0, 1, k)
    return { yaw = 0.16 + q * 0.1, lean = -0.52 * q, lift = 9 * q, l = { -HX - 9 - 6 * q, 5, 10 + 8 * q }, r = form == 1 and { HX + 4 - 3 * q, 7, 10 + 10 * q } or nil, ring = 0.5 + 0.5 * q, rope = 5 + 3 * q }
  end)
  add(p .. "corsa", 4, 50, function(i)
    local w = wave(i, 4)
    return { yaw = 0.2, lean = 0.36 + w * 0.03, lift = 2 + abs(w), l = { -HX - 17, 6, 15 + w * 2 }, r = form == 1 and { HX - 24, 14, 12 - w * 2 } or nil, sag = 1, ring = 0.3, rope = -8 }
  end)
  -- Appeso alla sua catena, mentre sale nel buio.
  add(p .. "appeso", 4, 90, function(i)
    local w = wave(i, 4)
    return { yaw = 0.16 + w * 0.12, lean = w * 0.05, lift = 6, l = { -HX - 4 + w, 5, 8 }, r = form == 1 and { HX + 4 + w, 5, 8 } or nil, ring = 1, rope = 6 }
  end)
  -- Affondato: mezzo dentro il pavimento, si scuote per uscirne.
  add(p .. "affondato", 6, 110, function(i)
    local w = wave(i, 6)
    return { yaw = 0.16, lean = 0.13 + w * 0.045, sink = 11 - (i % 3 == 1 and 1 or 0), l = { -HX - 12, 9, 2 }, r = form == 1 and { HX + 11, 10, 2 } or nil, sag = 1, ring = 0.2, rope = 7 + w }
  end)
  -- Stordito: in bilico su uno spigolo, senza sapere da che parte cadere.
  add(p .. "stordito", 8, 100, function(i)
    local w = wave(i, 8)
    return { yaw = 0.16 + 0.1 * wave(i, 8, 1.2), lean = w * 0.24, nod = 0.05 * wave(i, 8, 0.8), crack = true, l = { -HX - 9 + w * 4, 8, 2 }, r = form == 1 and { HX + 9 + w * 4, 8, 2 } or nil, sag = 2, ring = 0.15, rope = 5 + w * 5 }
  end)
end
-- Pesi gemelli: allunga le braccia in alto e tira giù la catena, una mano dopo l'altra.
add("f1_pesi", 8, 70, function(i)
  local a, b = 0.5 + 0.5 * wave(i, 8), 0.5 - 0.5 * wave(i, 8)
  return { yaw = 0.05, lean = (a - b) * 0.06, l = { -9, 8, 30 + 16 * a }, r = { 9, 8, 30 + 16 * b }, sag = 0, ring = 0.8, rope = 5 }
end)
-- Strattone: avvolge la catena, si butta indietro, poi alza i pugni e li abbatte.
add("f2_avvolge", 8, 90, function(i)
  local a = i / 8 * 2 * PI
  return { yaw = 0.3, lean = -0.06, l = { 7 + cos(a) * 7, 16, 17 + sin(a) * 6 }, sag = 0, ring = 0.4, rope = 5 + sin(a) }
end)
add("f2_tira", 4, 60, function(i) return { yaw = 0.3, lean = -0.34 - (i % 2) * 0.03, l = { 4 - (i % 2), 16, 18 }, sag = 0, ring = 0.6, rope = 9 } end)
add("f2_pugni", 6, 60, function(i)
  if i < 3 then local q = (i + 1) / 3 return { yaw = 0.1, lift = 5 * q, lean = 0, l = { -HX - 5, 6, 12 + 30 * q }, r = { HX + 5, 6, 12 + 30 * q }, sag = 0, ring = 1, rope = 5 } end
  return { yaw = 0.1, sink = i == 3 and 3 or 1, l = { -HX - 12, 10, 2 }, r = { HX + 12, 10, 2 }, sag = 0, ring = 0.1, rope = i == 3 and 9 or 5 }
end)
-- Trascinato: scivola inclinato verso chi tira.
add("f2_trascinato", 4, 70, function(i) local w = wave(i, 4) return { yaw = 0.24, lean = 0.2 + w * 0.03, l = { -HX - 13, 7, 4 }, sag = 1, ring = 0.3, rope = -5 + w } end)
-- Cambio: la fascia si spezza, guarda in alto dov'era la corda, poi verso di te, e lancia la catena.
add("trans", 14, 100, function(i)
  if i < 3 then local w = i % 2 == 0 and 1 or -1 return { form = 1, yaw = 0.16, lean = w * 0.05, crack = i > 1, ring = 0.4, rope = 5 + w } end
  if i < 8 then local q = smooth(0, 1, (i - 3) / 3) return { yaw = 0.16, nod = -0.16 * q, lift = 0, ring = 0.4 + 0.6 * q, rope = 5 - q * 2 } end
  if i < 11 then local q = (i - 7) / 3 return { yaw = 0.16 + 0.24 * q, lean = -0.16 * q, r = { HX + 4 - 8 * q, 8, 14 + 16 * q }, sag = 1, ring = 0.6, rope = 6 } end
  return { yaw = 0.4 - (i - 11) * 0.08, lean = 0.18 - (i - 11) * 0.05, ring = 0.4, rope = 1 + (i - 11) * 2 }
end)
-- Addio: si posa, alza l'anello come per ascoltare, poi è una pietra.
add("posa", 8, 90, function(_, k) local q = smooth(0, 1, k) return { yaw = 0.16 * (1 - q), lift = 5 * (1 - q), l = { -HX - 7 - 3 * q, 7, 8 - 6 * q }, r = { HX + 7 + 3 * q, 7, 8 - 6 * q }, ring = 0.9 - 0.7 * q, rope = 5 + 2 * q } end)
add("ascolta", 6, 120, function(_, k) local q = smooth(0, 1, k) return { yaw = 0, l = { -HX - 10, 7, 2 }, r = { HX + 10, 7, 2 }, ring = 0.2 + 0.8 * q, rope = 7 - q } end)

-- ─── Foglio ─────────────────────────────────────────────────────────────

local cols = 0
for _, a in ipairs(ANIMS) do cols = max(cols, #a.frames) end
local img = Image(FW * cols, FH * #ANIMS, ColorMode.RGB)
local json, metas = {}, {}
local spr = Sprite(FW, FH, ColorMode.RGB)
local n = 0
for r, a in ipairs(ANIMS) do
  local from = n + 1
  for k, im in ipairs(a.frames) do
    n = n + 1
    if n > 1 then spr:newEmptyFrame() end
    spr:newCel(spr.layers[1], n, im)
    spr.frames[n].duration = a.ms / 1000
    img:drawImage(im, Point((k - 1) * FW, (r - 1) * FH))
  end
  local tag = spr:newTag(from, n)
  tag.name = a.name
  json[#json + 1] = string.format('"%s":{"row":%d,"n":%d,"ms":%d}', a.name, r - 1, #a.frames, a.ms)
  metas[#metas + 1] = string.format('"%s":[%s]', a.name, table.concat(a.at, ","))
end
spr:saveAs(ROOT .. "art/aseprite/bosses/contrappeso_gd.aseprite")
spr:close()
img:saveAs(ANIM .. "mini_contrappeso.png")
local fh = io.open(ANIM .. "mini_contrappeso.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"foot":%d,"anims":{%s},\n"at":{%s}}', FW, FH, FH - FOOT, table.concat(json, ","), table.concat(metas, ",\n")))
fh:close()

-- ─── I pesi che cadono, e il gancio ─────────────────────────────────────

local out = Image(32 * 4, 40, ColorMode.RGB)
for i = 0, 2 do
  local g = K.canvas(32, 40, { ox = 16, oy = 34, amp = 0.35, rim = "#7f93a0" })
  local w, h = 7 + i * 1.6, 15 + i * 2.4
  -- Ghisa: tronco di cono, collo, anello.
  g.fxring(0, -h - 5, 3, 3.4, "#9aa6aa") g.fxring(0, -h - 5, 4, 4.4, "#181c24") g.fxring(0, -h - 5, 2, 2.4, "#181c24")
  g.lathe { cx = 0, y0 = -h, y1 = 1, w = K.curve { { 0, w * 0.42 }, { 0.14, w * 0.5 }, { 0.22, w * 0.86 }, { 0.9, w }, { 1, w * 0.92 } }, mat = function(u, t)
    if t > 0.5 and t < 0.6 then return IRON, 0.28 end
    if t > 0.66 and t < 0.86 and abs(u) < 0.5 and (floor((u + 1) * 6) % 2 == 0) then return IRON, -0.2 end
    return IRON, 0.08
  end }
  out:drawImage(g.image(), Point(i * 32, 0))
end
local g = K.canvas(32, 40, { ox = 16, oy = 20, amp = 0.35, rim = "#7f93a0" })
for i = 0, 9 do local a = -2.4 + i / 9 * 4.4 g.ball { cx = 1 + cos(a) * 5, cy = sin(a) * 5, rx = 2, ramp = IRON, k = 0.16, same = i > 0 } end
g.ball { cx = -5, cy = -4, rx = 2.4, ramp = IRON, k = 0.2 }
out:drawImage(g.image(), Point(96, 0))
out:saveAs(ANIM .. "contrappeso_fx.png")
return #ANIMS .. " animazioni del Contrappeso, foglio " .. img.width .. "x" .. img.height .. ", fotogrammi " .. n
