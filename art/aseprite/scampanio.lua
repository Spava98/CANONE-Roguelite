-- Lo Scampanio (docs/plan/boss-redesign.md §23), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Un castello di legno da festa: due travi per le campane, un sole dipinto in cima, nastri e lumini, una gamba più corta.
-- Le campane NON sono nei fotogrammi: le disegna la vista, ognuna dondola per conto suo. Il json dice, per ogni fotogramma, dove
-- sono i cinque ganci (dalla più grande alla più piccola).
-- Celle 144×120, piedi 14 px sopra il fondo. Forme: 1 intero, 2 trave bassa spezzata, 3 quasi vuoto e stinto.
-- Esce: art/aseprite/bosses/scampanio_gd.aseprite, godot/assets/anim/boss2_scampanio.png + .json
--       godot/assets/anim/scampanio_campane.png  40×40: cinque campane (righe), nove inclinazioni; gancio in (20, 6)
--       godot/assets/anim/scampanio_cadute.png   56×56: le due grandi a terra (righe), sette inclinazioni; base in (28, 46)
--       godot/assets/anim/scampanio_fx.png       24×28: bandierine 1–5, poi le nappe delle corde (riga 1)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local sin, cos, abs, floor, max, min, sqrt, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.sqrt, math.pi
local hash, lerp, smooth = K.hash, K.lerp, K.smooth
local FW, FH, FOOT = 144, 120, 14
local WOOD = K.ramp { "#1c100c", "#3c2216", "#623a22", "#8a5630", "#b07842", "#d09c5e", "#f0c88c" }
local GREY = K.ramp { "#14100e", "#2c2420", "#4a3e36", "#6a5a4c", "#8a7864", "#aa9880", "#ccbca2" }
local DARKW = K.ramp { "#0e0a0a", "#1e1412", "#32201a", "#482e22", "#5e3e2c" }
local BRASS = K.ramp { "#1c1410", "#46301c", "#7c5626", "#b08034", "#dcae50", "#f6d888", "#fff4cc" }
local GILT = K.ramp { "#3c2414", "#74481e", "#b07828", "#dca83c", "#f4d064", "#fff0a8" }
local STALE = K.ramp { "#2c2620", "#544838", "#807054", "#a89870", "#c8bc94", "#e4dcbc" }
local RIBBON = { K.ramp { "#3c1416", "#6e2824", "#a04434", "#c86a4c", "#e8a080" }, K.ramp { "#3c3830", "#7a7260", "#b4aa90", "#e0d8bc", "#fffae4" },
  K.ramp { "#14281e", "#28483a", "#426c54", "#6a9474", "#a0c09a" }, K.ramp { "#46301c", "#7c5626", "#b88838", "#e0b858", "#f8e09a" } }
local ROPE = K.ramp { "#2a1e14", "#54402a", "#86693f", "#b8965c", "#e0c488" }
local INKR = K.ramp { "#06070c", "#0c0c14", "#16141c", "#221e26", "#322c34" }
-- Dalla più grande alla più piccola: ruggine, arancio, oro, verde, avorio.
local BELL = {
  K.ramp { "#200c0a", "#481a12", "#7c3220", "#ac5232", "#d07c50", "#eaac80", "#ffe0c0" },
  K.ramp { "#241206", "#54300e", "#8c5418", "#c47e28", "#e6a648", "#f8d084", "#fff0c8" },
  K.ramp { "#241c08", "#54421a", "#8c7024", "#c4a034", "#e8cc5c", "#faec98", "#fffcd8" },
  K.ramp { "#0a1c14", "#183a2a", "#2c5e44", "#4a8662", "#74ac84", "#a8d0ac", "#dcf0d8" },
  K.ramp { "#282420", "#544c42", "#867a68", "#b4a890", "#d8d0b8", "#f0ead8", "#fffff4" },
}
local pc = app.pixelColor
local function rgba(c, a) return pc.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), a or 255) end

local function grid(w, h)
  local g = { r = {}, v = {}, z = {}, m = {} }
  function g.set(x, y, z, ramp, v, mat)
    x, y = floor(x + 0.5), floor(y + 0.5)
    if x < 0 or y < 0 or x >= w or y >= h then return end
    local k = y * w + x
    if g.z[k] and g.z[k] > z then return end
    g.z[k], g.r[k], g.v[k], g.m[k] = z, ramp, v, mat
  end
  function g.image()
    local img = Image(w, h, ColorMode.RGB)
    local function has(x, y) return x >= 0 and y >= 0 and x < w and y < h and g.r[y * w + x] end
    for y = 0, h - 1 do for x = 0, w - 1 do
      local k = y * w + x
      if g.r[k] then
        local v = g.v[k]
        local function edge(j) return g.m[j] and g.m[j] ~= g.m[k] and g.z[j] > g.z[k] end
        if edge(k - 1) or edge(k + 1) or edge(k - w) or edge(k + w) then v = v - 0.24 end
        if not has(x, y - 1) or not has(x - 1, y) then v = v + 0.1 end
        img:drawPixel(x, y, rgba(K.shade(g.r[k], max(0, min(1, v)), x + 64, y + 64, 0.28)))
      elseif has(x - 1, y) or has(x + 1, y) or has(x, y - 1) or has(x, y + 1) then
        img:drawPixel(x, y, pc.rgba(8, 10, 20, 255))
      end
    end end
    return img
  end
  return g
end

-- ─── Il castello ────────────────────────────────────────────────────────

local HOOK = { { -11, 40 }, { 11, 40 }, { -16, 64 }, { 0, 64 }, { 15, 64 } }

-- o: form, lean (rotazione attorno alla base), x, y (su positivo), sag (si accorcia), flat (0–1 schiacciato: cade verso o lontano),
--    l / r = piedi {x, su}, lid (0–1), mouth (−1 triste – 1 sorriso), look (−1 – 1), wind (fase dei nastri), blow (quanto volano),
--    lost (ganci già vuoti, da 0 a 3), snap (trave bassa spezzata 0–1)
local function castle(o)
  local g = grid(FW, FH)
  local form = o.form or 1
  local wood = form == 3 and GREY or WOOD
  local lean = o.lean or 0
  local tall = (1 - (o.flat or 0) * 0.5) * (1 - (o.sag or 0) / 70)
  local bx, by = FW / 2 + (o.x or 0), FH - FOOT - 10 - (o.y or 0)
  local cl, sl = cos(lean), sin(lean)
  local function at(u, v) v = v * tall return bx + u * cl + v * sl, by + u * sl - v * cl end
  -- Trave fra due punti (nel piano del castello): tonda di lato, con le venature.
  local id = 20
  local function beam(u0, v0, u1, v1, half, z, ramp, bright, world)
    id = id + 1
    local x0, y0, x1, y1
    if world then x0, y0, x1, y1 = u0, v0, u1, v1 else x0, y0 = at(u0, v0) x1, y1 = at(u1, v1) end
    local dx, dy = x1 - x0, y1 - y0
    local d = max(0.01, sqrt(dx * dx + dy * dy))
    local nx, ny = -dy / d, dx / d
    for t = 0, d, 0.5 do for q = -half, half, 0.5 do
      local n = q / (half + 0.5)
      local L = K.light(nx * n * 0.95, ny * n * 0.95, sqrt(max(0, 1 - n * n * 0.9))) * 0.9
      local grain = (hash(floor(t / 5), floor(q * 2 + 9), id) - 0.5) * 0.16
      g.set(x0 + dx * t / d + nx * q, y0 + dy * t / d + ny * q, z, ramp or wood, L + grain + (bright or 0), id)
    end end
  end
  local function stud(u, v, z) local x, y = at(u, v) for a = -1, 1 do for b = -1, 1 do if abs(a) + abs(b) < 2 then g.set(x + a, y + b, z, BRASS, a + b < 0 and 0.9 or 0.55, 90) end end end end
  -- Dietro: i montanti lontani e le traverse, in ombra.
  beam(-19, 6, -15, 66, 1.4, -4, DARKW, 0.1)
  beam(19, 6, 15, 66, 1.4, -4, DARKW, 0.1)
  beam(-17, 10, 17, 34, 0.9, -5, DARKW, 0)
  beam(17, 10, -17, 34, 0.9, -5, DARKW, 0)
  -- I piedi: stampelle dai montanti a terra. La destra è corta, con una zeppa.
  local lf, rf = o.l or { -26, 0 }, o.r or { 26, 0 }
  local function foot(side, f, z)
    local hx, hy = at(side * 23, 10)
    local fx, fy = FW / 2 + f[1], FH - FOOT - f[2]
    beam(hx, hy, fx, fy - 2, 2.2, z, nil, 0.04, true)
    beam(fx - 5, fy - 1, fx + 5, fy - 1, 1.6, z + 1, nil, -0.02, true)
    if side > 0 then beam(fx - 3, fy - 4, fx + 4, fy - 4, 1.2, z + 1, BRASS, -0.1, true) end
  end
  foot(-1, lf, 3)
  foot(1, rf, 3)
  -- Montanti davanti.
  beam(-24, 4, -20, 70, 2.3, 2)
  beam(24, 4, 20, 70, 2.3, 2)
  beam(-27, 9, 27, 9, 2, 4, nil, 0.04)
  -- Trave bassa, delle due grandi: intera o spezzata.
  local snap = o.snap or (form >= 2 and 1 or 0)
  if snap <= 0 then beam(-24, 43, 24, 43, 2, 4, nil, 0.05)
  else
    beam(-24, 43, -5, 43 - 7 * snap, 2, 4, nil, 0.05)
    beam(24, 43, 7, 43 - 10 * snap, 2, 4, nil, 0.05)
    for i = 0, 2 do local x, y = at(-4 + i * 0.7, 43 - 7 * snap - i * 1.4 + 1) g.set(x + i * 0.5, y, 5, wood, 1, 91) local x2, y2 = at(6 - i * 0.6, 43 - 10 * snap + i * 1.5 - 1) g.set(x2 - i * 0.6, y2, 5, wood, 1, 91) end
  end
  -- Trave alta, con la cornice.
  beam(-26, 68, 26, 68, 2.4, 5, nil, 0.08)
  beam(-24, 72, 24, 72, 1, 5, form == 3 and STALE or GILT, 0)
  for _, u in ipairs { -22, 22 } do stud(u, 68, 7) stud(u * 1.05, 43, 7) stud(u * 1.1, 9, 7) end
  -- Monconi di corda dove le campane non ci sono più.
  local lost = o.lost or (form == 3 and 3 or form == 2 and 2 or 0)
  for i = 1, lost do
    local h = HOOK[i]
    local v = h[2] - (i < 3 and 7 * snap or 0)
    for t = 0, 5 + i % 2 * 3 do
      local x, y = at(h[1], v)
      g.set(x + sin(t * 0.4 + (o.wind or 0) + i) * t * 0.16, y + t, 4.5, ROPE, t % 2 == 0 and 0.8 or 0.45, 60 + i)
    end
  end
  -- L'arco delle luminarie, sopra la trave: legno sottile con i lumini.
  for a = 0, 1, 0.006 do
    local t = PI * a
    local x, y = at(cos(t) * 23, 73 + sin(t) * 15)
    for q = 0, 1 do g.set(x, y + q, 1, wood, 0.62 - q * 0.25, 10) end
  end
  for i = 0, 8 do
    local t = PI * (i + 0.5) / 9
    local x, y = at(cos(t) * 23, 73 + sin(t) * 15)
    local on = form == 1 or form == 2 and i % 2 == 0
    if o.lamps ~= nil then on = o.lamps end
    for a = -1, 1 do for b = -1, 1 do if abs(a) + abs(b) < 2 then
      g.set(x + a, y - 1 + b, 6, on and RIBBON[4] or INKR, on and (a == 0 and b == 0 and 1 or 0.72) or (a < 0 and 1 or 0.6), 11)
    end end end
  end
  -- Il sole dipinto: una faccia di legno da carnevale, coi raggi.
  local paint = form == 3 and STALE or GILT
  local look = o.look or 0
  local sx, sy = at(0, 80)
  local R = 8.5
  for i = 0, 11 do
    local a = i / 12 * 2 * PI + lean + 0.13
    if not (form == 3 and (i == 2 or i == 7 or i == 8)) and not (form == 2 and i == 7) then
      for d = R - 1, R + (i % 2 == 0 and 5 or 3.4), 0.5 do
        local w = 1.9 * (1 - (d - R + 1) / 6.6)
        for q = -w, w, 0.5 do g.set(sx + cos(a) * d - sin(a) * q, sy + sin(a) * d + cos(a) * q, 7, paint, 0.52 - (cos(a) + sin(a)) * 0.12 + (q < 0 and 0.12 or -0.06), 12) end
      end
    end
  end
  for v = -R, R, 0.5 do for u = -R, R, 0.5 do
    local r = sqrt(u * u + v * v)
    if r <= R then
      local n = 0.62 - (u * 0.6 + v) / R * 0.22 - max(0, r / R - 0.8) * 1.2
      if form == 3 and hash(floor(u / 2), floor(v / 2), 8) > 0.82 then n = n - 0.3 end
      g.set(sx + u, sy + v, 8, paint, n, 13)
    end
  end end
  local fx, fy = sx + look * 2, sy
  local function dot(x, y, ramp, v) g.set(fx + x, fy + y, 9, ramp, v, 13) end
  for s = -1, 1, 2 do
    -- Guance, occhi, sopracciglia.
    dot(s * 5, 2, RIBBON[1], form == 3 and 0.62 or 0.75) dot(s * 5, 1, RIBBON[1], form == 3 and 0.7 or 0.85)
    if (o.lid or 0) > 0.6 then for q = -1, 1 do dot(s * 3 + q, -1, INKR, 0.4) end
    else
      dot(s * 3, -2, INKR, 0) dot(s * 3, -1, INKR, 0) dot(s * 3 + 1, -1, INKR, 0) dot(s * 3 + 1, -2, INKR, 0)
      dot(s * 3 + (look > 0.3 and 1 or 0), -2, RIBBON[2], 1)
    end
  end
  dot(0, 1, paint, 0.15) dot(0, 0, paint, 0.95)
  local mouth = o.mouth or (form == 1 and 1 or form == 2 and 0.3 or -0.5)
  if o.open then for a = -1, 1 do for b = 3, 5 do dot(a, b, INKR, 0) end end
  else for q = -3, 3 do dot(q, 4 - floor(mouth * (q * q) / 5 + 0.5), INKR, 0.1) end end
  if form == 3 then for t = 0, 8 do g.set(sx - 1 + (hash(t, 3, 2) - 0.5) * 2.4, sy - 8 + t, 9.5, INKR, 0.2, 13) end end
  -- I nastri: legati alla trave alta, volano da soli.
  local wind, blow = o.wind or 0, o.blow or 0
  local list = { { -24, 69, 1, 30 }, { 24, 69, 3, 26 }, { -21, 69, 2, 20 }, { 21, 69, 4, 34 } }
  for i, q in ipairs(list) do
    if form == 1 or form == 2 and i ~= 3 or form == 3 and i == 1 then
      local x, y = at(q[1], q[2])
      local side = q[1] < 0 and -1 or 1
      for t = 0, q[4], 0.5 do
        local k = t / q[4]
        local wx = x + side * (2 + k * (3 + blow * 12)) + sin(wind + t * 0.24 + i * 1.7) * 2.4 * k
        local wy = y + t * (1 - blow * 0.45)
        local w = 1.5 - (k > 0.9 and 1 or 0)
        for u = -w, w, 0.5 do g.set(wx + u, wy, 6.5 + i * 0.1, RIBBON[q[3]], 0.6 + cos(wind + t * 0.24 + i * 1.7) * 0.26 - (form == 3 and 0.12 or 0), 70 + i) end
      end
    end
  end
  local hooks = {}
  for i, h in ipairs(HOOK) do local x, y = at(h[1], h[2] + 1) hooks[i] = { floor(x + 0.5), floor(y + 0.5) } end
  return g.image(), hooks
end

-- ─── Animazioni ─────────────────────────────────────────────────────────

local ANIMS = {}
local function add(name, n, ms, fn)
  local a = { name = name, frames = {}, hooks = {}, ms = ms }
  for i = 0, n - 1 do
    local o = fn(i, n > 1 and i / (n - 1) or 0)
    o.form = o.form or tonumber(name:match("^f(%d)")) or 2
    o.wind = o.wind or i / n * 2 * PI
    a.frames[i + 1], a.hooks[i + 1] = castle(o)
  end
  ANIMS[#ANIMS + 1] = a
end
local function wave(i, n, p) return sin(i / n * 2 * PI + (p or 0)) end
for form = 1, 3 do
  local p = "f" .. form .. "_"
  local t = ({ 0.03, 0.06, 0.09 })[form]
  add(p .. "idle", 8, 140, function(i) local w = wave(i, 8) return { lean = t + w * 0.025, x = w, r = { 26, 0 }, lid = i == 6 and 1 or 0 } end)
  -- Zoppo: un passo lungo (si butta sulla gamba buona), una sosta, un passo corto.
  add(p .. "passo", 10, 67, function(i)
    if i < 5 then local k = sin((i + 0.5) / 5 * PI) return { lean = t - 0.13 * k, y = k * 4, l = { -26 + k * 5, k * 8 }, r = { 26 - k * 2, 0 }, blow = 0.3 * k } end
    if i < 6 then return { lean = t + 0.05, sag = 3, l = { -26, 0 }, r = { 25, 0 } } end
    local k = sin((i - 5.5) / 4 * PI)
    return { lean = t + 0.12 * k, y = k * 1.5, l = { -26, 0 }, r = { 26 - k * 4, k * 5 }, sag = 1 }
  end)
  -- Piantato, scampana: le gambe larghe, il castello che oscilla.
  add(p .. "giro", 8, 70, function(i) local w = wave(i, 8) return { lean = t * 0.5 + w * 0.09, x = w * 2, y = abs(w) * 1.5, l = { -30, 0 }, r = { 30, 0 }, blow = 0.35 + w * 0.1, open = true } end)
  add(p .. "alza", 6, 70, function(i, k) local q = smooth(0, 1, k) return { y = 6 * q - (i % 2) * 0.6, lean = t * (1 - q), l = { -28, 0 }, r = { 28, 0 }, blow = 0.3 * q, open = i > 2 } end)
  add(p .. "scuote", 6, 50, function(i) local w = i % 2 == 0 and 1 or -1 return { lean = w * 0.11, x = w * 3, y = 2, l = { -28, w > 0 and 3 or 0 }, r = { 28, w < 0 and 3 or 0 }, blow = 0.5, lid = 1 } end)
  -- Seduto sulla gamba corta: non sa più a che punto era.
  add(p .. "seduto", 6, 140, function(i) local w = wave(i, 6) return { lean = 0.2 + w * 0.03, x = -2 + w, sag = 13, y = -3, l = { -25, 0 }, r = { 34, 0 }, lid = i % 3 == 0 and 1 or 0, mouth = -1 } end)
  if form == 2 then
    for s = -1, 1, 2 do
      local d = s < 0 and "l" or "r"
      add(p .. "pende_" .. d, 6, 80, function(i, k) local q = smooth(0, 1, k) return { lean = -s * 0.34 * q, y = 3 * q, l = { -26, s > 0 and 0 or 5 * q }, r = { 26, s > 0 and 5 * q or 0 }, blow = 0.3 * q, open = true } end)
      add(p .. "cade_" .. d, 8, 40, function(i)
        local q = i < 2 and (i + 1) * 0.4 or 1
        return { lean = s * (0.98 * q + (i == 3 and -0.06 or 0)), y = -2, x = -s * 14 * q, l = { -26 - s * 6 * q, s > 0 and 8 * q or 0 }, r = { 26 - s * 6 * q, s > 0 and 0 or 8 * q }, blow = max(0, 0.9 - i * 0.14), lid = i > 1 and 1 or 0, open = i < 3, sag = 6 * q }
      end)
      add(p .. "rialza_" .. d, 8, 170, function(i, k) local q = 1 - smooth(0.1, 1, k) return { lean = s * 0.98 * q + (i % 2 - 0.5) * 0.05, x = -s * 14 * q, y = -2, sag = 6 * q, l = { -26 - s * 6 * q, 0 }, r = { 26 - s * 6 * q, 0 }, lid = i < 4 and 1 or 0, mouth = -1 } end)
    end
    -- Verso chi guarda (giù) e dalla parte opposta (su): si schiaccia.
    add(p .. "pende_g", 6, 80, function(i, k) local q = smooth(0, 1, k) return { flat = -0.12 * q, y = 4 * q, blow = 0.3 * q, open = true, lean = t } end)
    add(p .. "cade_g", 8, 40, function(i) local q = i < 2 and (i + 1) * 0.4 or 1 return { flat = 0.9 * q + (i == 3 and -0.08 or 0), y = -5 * q, l = { -28, 6 * q }, r = { 28, 6 * q }, blow = max(0, 0.8 - i * 0.12), lid = i > 1 and 1 or 0, open = i < 3 } end)
    add(p .. "rialza_g", 8, 170, function(i, k) local q = 1 - smooth(0.1, 1, k) return { flat = 0.9 * q, y = -5 * q, lean = (i % 2 - 0.5) * 0.05, l = { -28, 6 * q }, r = { 28, 6 * q }, lid = i < 4 and 1 or 0, mouth = -1 } end)
  end
  if form == 3 then
    -- Tende l'orecchio verso la porta.
    add(p .. "ascolta", 10, 160, function(i) local w = wave(i, 10) return { lean = -0.13 + w * 0.012, x = -3, y = 2, l = { -27, 0 }, r = { 26, 1 }, look = -1, lid = (i == 4 or i == 5) and 1 or 0, open = i > 6, mouth = 0 } end)
  end
end
-- Cambio 1: suona sempre più forte, le corde si spezzano, la trave cede.
add("trans1", 18, 167, function(i)
  local w = i % 2 == 0 and 1 or -1
  if i < 9 then return { form = 1, lean = w * (0.03 + i * 0.014), x = w * i * 0.4, y = 2, blow = i / 9, open = true, l = { -30, 0 }, r = { 30, 0 }, lost = i < 6 and 0 or 1, snap = i < 6 and 0 or 0.4 } end
  if i < 12 then return { form = 1, lean = 0.12 * w, lost = 2, snap = 1, sag = 7, blow = 0.7, lamps = i % 2 == 0, lid = 1, l = { -30, 0 }, r = { 32, 0 } } end
  return { form = 2, lean = 0.06 + 0.1 * w * (18 - i) / 6, sag = max(0, 7 - (i - 11) * 1.6), blow = 0.5, open = i % 2 == 0, l = { -29, 0 }, r = { 29, 0 } }
end)
-- Cambio 2: la terza campana cade, si spegne, si gira verso la porta.
add("trans2", 18, 167, function(i)
  local w = i % 2 == 0 and 1 or -1
  if i < 9 then return { form = 2, lean = 0.06 + 0.08 * w * (1 - i / 12), sag = i > 5 and 4 or 0, lamps = i < 6 and i % 2 == 0 or false, lid = i % 3 == 0 and 1 or 0, mouth = -1 } end
  if i < 12 then return { form = 2, lost = 3, lean = -0.12 + (i - 9) * 0.05, sag = 8, lamps = false, lid = 1, mouth = -1, blow = 0.3 } end
  return { form = 3, lean = lerp(0.05, -0.13, min(1, (i - 11) / 4)), x = -min(3, i - 11), look = -min(1, (i - 11) / 3), open = i > 15, y = 1, mouth = 0 }
end)
-- Addio: si siede piano, il sole chiude gli occhi e sorride.
add("addio", 14, 100, function(i, k)
  local q = smooth(0, 1, k)
  return { form = 3, lean = 0.09 * (1 - q) + 0.03 * q, sag = 16 * q, y = -5 * q, l = { -26 - q * 7, 0 }, r = { 26 + q * 7, 0 }, lid = k > 0.6 and 1 or 0, mouth = lerp(-0.5, 1, q), wind = i * 0.3 }
end)

local cols = 0
for _, a in ipairs(ANIMS) do cols = max(cols, #a.frames) end
local img = Image(FW * cols, FH * #ANIMS, ColorMode.RGB)
local json, n = {}, 0
local spr = Sprite(FW, FH, ColorMode.RGB)
for r, a in ipairs(ANIMS) do
  local from, all = n + 1, {}
  for k, im in ipairs(a.frames) do
    n = n + 1
    if n > 1 then spr:newEmptyFrame() end
    spr:newCel(spr.layers[1], n, im)
    spr.frames[n].duration = a.ms / 1000
    img:drawImage(im, Point((k - 1) * FW, (r - 1) * FH))
    local hs = {}
    for i, h in ipairs(a.hooks[k]) do hs[i] = string.format("[%d,%d]", h[1], h[2]) end
    all[k] = "[" .. table.concat(hs, ",") .. "]"
  end
  spr:newTag(from, n).name = a.name
  json[#json + 1] = string.format('"%s":{"row":%d,"n":%d,"ms":%d,"hooks":[%s]}', a.name, r - 1, #a.frames, a.ms, table.concat(all, ","))
end
spr:saveAs(ROOT .. "art/aseprite/bosses/scampanio_gd.aseprite")
spr:close()
img:saveAs(ANIM .. "boss2_scampanio.png")
local fh = io.open(ANIM .. "boss2_scampanio.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"foot":%d,"anims":{%s}}', FW, FH, FH - FOOT, table.concat(json, ",")))
fh:close()

-- ─── Le campane ─────────────────────────────────────────────────────────

-- Una campana appesa in (cx, cy), alta h, larga 2·R alla bocca, inclinata di a. Il battaglio resta indietro.
local function bell(g, cx, cy, R, a, ramp, seed, back)
  local h = R * 1.75
  local c, s = cos(a), sin(a)
  local function at(u, v) return cx + u * c - v * s, cy + u * s + v * c end
  for v = 0, 3, 0.5 do for u = -1.4, 1.4, 0.5 do local x, y = at(u, v) g.set(x, y, 1, BRASS, 0.55 - u * 0.15, 1) end end
  local function wide(k) return R * (0.42 + 0.2 * smooth(0, 0.25, k) + 0.12 * k + 0.26 * smooth(0.62, 1, k)) * (k < 0.08 and 0.7 or 1) end
  for v = 0, h, 0.4 do
    local k = v / h
    local w = wide(k)
    for u = -w, w, 0.4 do
      local q = u / w
      local x, y = at(u, v + 3 + (1 - q * q) * R * 0.14 * k)
      local L = K.light(q * 0.95 * c, -0.25 + s * q * 0.4, sqrt(max(0, 1 - q * q * 0.9)))
      local band = abs(k - 0.24) < 0.03 or abs(k - 0.74) < 0.03 or abs(k - 0.8) < 0.025
      g.set(x, y, 2, ramp, L * 0.95 + (band and -0.16 or 0) + (k > 0.9 and 0.1 or 0) - (hash(floor(u), floor(v), seed) > 0.93 and 0.12 or 0), 2)
    end
  end
  -- La bocca scura e il battaglio.
  local w = wide(1) * 0.86
  for u = -w, w, 0.4 do for q = 0, R * 0.2, 0.4 do
    if (u / w) ^ 2 + (q / (R * 0.2)) ^ 2 < 1 then local x, y = at(u, h + 3 + R * 0.13 + q * 0.7 - 0.6) g.set(x, y, 3, INKR, 0.3, 3) end
  end end
  local bx, by = at((back or 0) * R * 0.5, h + 3 + R * 0.24)
  for u = -1.6, 1.6, 0.5 do for q = -1.6, 1.6, 0.5 do if u * u + q * q < 1.7 ^ 2 * (R / 9) ^ 0.7 then g.set(bx + u, by + q, 4, BRASS, 0.6 - (u + q) * 0.16, 4) end end end
end
local SIZE = { 11, 9.5, 7, 6, 5 }
local out = Image(40 * 9, 40 * 5, ColorMode.RGB)
for i = 1, 5 do for t = 0, 8 do
  local g = grid(40, 40)
  local a = (t - 4) * 0.17
  bell(g, 20, 6, SIZE[i], a, BELL[i], i, a * 1.6)
  out:drawImage(g.image(), Point(t * 40, (i - 1) * 40))
end end
out:saveAs(ANIM .. "scampanio_campane.png")
-- Cadute: posate a terra sul labbro, un po' sghembe; oscillano attorno alla base.
out = Image(56 * 7, 56 * 2, ColorMode.RGB)
for i = 1, 2 do for t = 0, 6 do
  local g = grid(56, 56)
  local a = (t - 3) * 0.1 + (i == 1 and 0.06 or -0.06)
  local R = ({ 16, 14 })[i]
  local h = R * 1.75 + 3
  bell(g, 28 + sin(a) * h, 45 - cos(a) * h - R * 0.1, R, a, BELL[i], i, a)
  -- Un moncone di corda sul gancio.
  for q = 0, 6 do g.set(28 + sin(a) * h + q * 0.9, 45 - cos(a) * h - R * 0.1 - 1 + q * q * 0.12, 5, ROPE, q % 2 == 0 and 0.85 or 0.5, 9) end
  out:drawImage(g.image(), Point(t * 56, (i - 1) * 56))
end end
out:saveAs(ANIM .. "scampanio_cadute.png")

-- ─── Bandierine e nappe ─────────────────────────────────────────────────

local DIGIT = { { ".##.", "###.", ".##.", ".##.", ".##.", ".##.", "####" }, { "###.", "..##", "..##", ".##.", "##..", "##..", "####" }, { "###.", "..##", "..##", ".##.", "..##", "..##", "###." },
  { "##.#", "##.#", "##.#", "####", "..##", "..##", "..##" }, { "####", "##..", "###.", "..##", "..##", "..##", "###." } }
out = Image(24 * 5, 28 * 2, ColorMode.RGB)
for i = 1, 5 do
  local g = grid(24, 28)
  for y = 2, 23 do
    local k = (y - 2) / 21
    local w = k < 0.6 and 9 or 9 * (1 - (k - 0.6) / 0.4)
    for x = -w, w, 0.5 do g.set(12 + x, y, 1, BELL[i], 0.62 + sin(x * 0.5 + y * 0.12) * 0.1 - k * 0.1 - (y < 4 and 0.2 or 0), 1) end
  end
  local im = g.image()
  for r, row in ipairs(DIGIT[i]) do for x = 1, 4 do if row:sub(x, x) == "#" then
    im:drawPixel(9 + x, 6 + r, pc.rgba(8, 10, 20, 255))
  end end end
  out:drawImage(im, Point((i - 1) * 24, 0))
  -- La nappa: un nodo e le frange, del colore della campana.
  g = grid(24, 28)
  for y = 0, 5 do for x = -1, 1, 0.5 do g.set(12 + x, y, 1, ROPE, (floor(x + y) % 3 == 0 and 0.4 or 0.75) - x * 0.1, 1) end end
  for y = -3, 3, 0.5 do for x = -3.4, 3.4, 0.5 do if x * x / 11 + y * y / 9 < 1 then g.set(12 + x, 8 + y, 3, ROPE, 0.62 - (x + y) * 0.08, 2) end end end
  for y = 11, 21 do local w = 2.4 + (y - 11) * 0.16 for x = -w, w, 0.5 do g.set(12 + x, y, 2, BELL[i], 0.62 - x * 0.07 + (floor(x + 20) % 2 == 0 and 0.12 or -0.1) - (y - 11) * 0.012, 3) end end
  out:drawImage(g.image(), Point((i - 1) * 24, 28))
end
out:saveAs(ANIM .. "scampanio_fx.png")
return #ANIMS .. " animazioni dello Scampanio, foglio " .. img.width .. "x" .. img.height .. ", fotogrammi " .. n
