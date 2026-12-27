-- L'Amanuense (docs/plan/boss-redesign.md §17), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Giovane, magro, ingobbito: saio color polvere, maniche e dita nere d'inchiostro, sciarpa fino al naso, una penna più lunga del
-- braccio. Celle 80×72: x = 0 al centro, y = 0 i piedi, y in su negativa, 6 px sotto.
-- Due forme: 1 curvo sulla tavoletta che ha al collo, 2 dritto, senza tavoletta, la penna in mano come una bacchetta.
-- Esce: art/aseprite/bosses/amanuense_gd.aseprite, godot/assets/anim/mini_amanuense.png + .json
--       godot/assets/anim/amanuense_fx.png    32×32: passo fresco ×2, passo asciutto ×2, nota che manca ×2, nota trovata, foglio scritto, penna posata, goccia, sbavatura ×2
--       godot/assets/anim/amanuense_desk.png  48×56: il banco

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, lerp, curve = K.hash, K.lerp, K.curve
local FW, FH, FOOT = 80, 72, 6
local PAPER, WOOD, BRASS, SKIN, IRON = K.IVORY, K.WOOD, K.BRASS, K.SKIN, K.BLACK
local DUST = K.ramp { "#16141a", "#2e2a2e", "#4c4644", "#6e665c", "#948a78", "#bab09a", "#dcd4bc" }
local SCARF = K.ramp { "#120e14", "#2a2026", "#46343a", "#664c4c", "#8a6c62", "#b0927e" }
local INK = K.ramp { "#05060e", "#0c1022", "#161c38", "#26305a", "#465490", "#8a98c8" }
local HAIR = K.HAIR

-- Penna d'oca: impugnata in (x, y), la punta verso `a`, la piuma dall'altra parte.
local function quill(g, x, y, a, len, dry)
  len = len or 30
  local ca, sa = cos(a), sin(a)
  local nx, ny = -sa, ca
  g.part()
  for i = 0, len, 0.5 do
    local k = i / len
    local w = k < 0.28 and 0 or 3.4 * sin(min(1, (k - 0.28) / 0.72 * 1.06) * PI) ^ 0.7
    local bend = k * k * 3
    local px, py = x - ca * (i - 7) + nx * bend, y - sa * (i - 7) + ny * bend
    for j = -4, 4, 0.5 do
      if abs(j) <= w * (j > 0 and 1 or 0.7) and not (hash(i // 4, j > 0 and 1 or 2, 5) > 0.8 and abs(j) > 1.9) then g.set(floor(px + nx * j + 0.5), floor(py + ny * j + 0.5), PAPER, 0.86 - abs(j) * 0.07 - (floor(i) % 3 == 0 and 0.07 or 0) - (j > 0 and 0.08 or 0)) end
    end
    g.set(floor(px + 0.5), floor(py + 0.5), PAPER, k < 0.28 and 0.56 or 0.98)
  end
  if not dry then for i = 0, 3 do g.px(x + ca * (4 + i), y + sa * (4 + i), "#0c1022") end end
end
local function hand(g, x, y) g.ball { cx = x, cy = y, rx = 2.3, ry = 2.2, ramp = INK, k = 0.14 } end

-- P: view s|n|e, dy, hunch 0–1 (nil: dalla forma), lean, step, l r = mani, qa = verso della penna (nil: niente), ql, behind,
--    hx hy, look (−1..1), eyes nil|closed|wide|paper, board false per toglierla, hum (sbuffo della sciarpa), stain 0–1, crouch, dry
local function man(g, form, P)
  local view = P.view or "s"
  local side, back = view == "e", view == "n"
  local hunch = P.hunch or (form == 1 and 1 or 0)
  local dy, lean, st, cr = P.dy or 0, P.lean or 0, P.step or 0, P.crouch or 0
  local top = -29 + dy + hunch * 3 + cr * 9
  local cx = function(t) return lean * (1 - t) + (side and hunch * 3 * (1 - t) ^ 2 or 0) end
  -- Piedi: sandali che spuntano dal saio.
  for _, s in ipairs { -1, 1 } do
    local fx = side and st * s * 5 or s * 3.4
    local fy = -1 - max(0, side and -st * s or st * s) * 2
    g.limb { x0 = fx, y0 = fy - 2, x1 = fx + (side and 2.6 or s * 0.8), y1 = fy, r = 1.8, ramp = K.HAIR, k = 0.02 }
  end
  local shw = side and 1.5 or 6
  local L, R = P.l or { -8, -14 }, P.r or { 8, -14 }
  local function arm(i)
    local s = i == 1 and -1 or 1
    local t = i == 1 and L or R
    local x0, y0 = cx(0) + s * shw, top + 5
    local ex, ey = (x0 + t[1]) / 2 + (side and -2 or s * 2.6), (y0 + t[2]) / 2 + 2.4
    g.limb { x0 = x0, y0 = y0, x1 = ex, y1 = ey, r0 = 3, r1 = 3.2, ramp = DUST, k = 0.02 }
    -- Dal gomito in giù è tutto inchiostro.
    g.limb { x0 = ex, y0 = ey, x1 = t[1], y1 = t[2], r0 = 3.1, r1 = 2.1, same = true, mat = function(q) if q < 0.22 + 0.1 * hash(i, 3) then return DUST, -0.12 end return INK, 0.06 end }
    hand(g, t[1], t[2])
  end
  if P.qa and P.behind then quill(g, R[1], R[2], P.qa, P.ql, P.dry) end
  if back then arm(1) arm(2) elseif side then arm(1) end
  -- Il saio, stretto e troppo lungo.
  g.lathe { cx = cx, y0 = top, y1 = -1.6, w = curve { { 0, 4.2 }, { 0.1, 6.6 }, { 0.34, 6.4 }, { 0.6, 6.6 }, { 1, 8.4 + abs(st) * (side and 2 or 0.6) } }, yaw = side and 0.9 or 0, mat = function(u, t, x, y)
    if abs(t - 0.52) < 0.03 then return K.HAIR, 0.06 end
    if t > 0.93 and hash(floor(u * 7), 3) > 0.4 then return DUST, -0.24 end
    if (P.stain or 0) > 0 and t < 0.86 and hash(floor(u * 4), floor(t * 8), 9) < P.stain then return INK, 0.02 end
    return DUST, F.folds(u, t, 5, t > 0.55 and 0.2 or 0.1) - 0.02
  end }
  if not back then
    -- Calamaio alla cintura.
    local ix = cx(0.5) + (side and 3 or -5)
    g.part()
    for j = 0, 4 do for i = 0, 3 do g.set(floor(ix) + i, floor(top * 0.5) + 1 + j, j == 0 and BRASS or INK, j == 0 and 0.7 or 0.4 + (i == 1 and 0.4 or 0)) end end
    if form == 1 and P.board ~= false then
      -- La tavoletta appesa al collo col foglio.
      local bx, by = floor(cx(0.3) + (side and 6 or 0)), floor(top + 12 + (P.by or 0))
      g.fxline(bx - 5, by - 1, cx(0) - 3, top + 1, "#5e3830") g.fxline(bx + 5, by - 1, cx(0) + 3, top + 1, "#5e3830")
      g.plate(bx - (side and 3 or 7), by, side and 9 or 15, 7, WOOD, 0.5)
      g.plate(bx - (side and 2 or 6), by - 1, side and 7 or 13, 6, PAPER, 0.8, function(_, _, a, j) if j % 2 == 1 and a > 1 and a < 11 and hash(a, j, P.text or 0) < (P.written or 0.5) then return INK, 0.1 end end)
    end
  end
  -- Testa: curvo, sta avanti e in basso.
  local hx, hy = cx(0) + (P.hx or 0) + (side and 2 + hunch * 3 or 0), top - 5 + hunch * 2.4 + (P.hy or 0)
  local yaw = side and 0.85 or (P.look or 0) * 0.5
  if back then
    g.ball { cx = hx, cy = hy, rx = 5.8, ry = 6, mat = function(u, v) return HAIR, 0.06 - 0.22 * max(0, sin(u * 7 + v * 3)) end }
    g.limb { x0 = hx - 4.6, y0 = hy + 4.4, x1 = hx + 4.6, y1 = hy + 4.4, r = 2.3, ramp = SCARF, k = 0.04 }
  else
    g.ball { cx = hx, cy = hy, rx = 5.9, ry = 6.2, yaw = yaw, k = 0.1, mat = function(u, v)
      if v < -0.34 + 0.16 * sin(u * 6) or abs(u) > 1.05 and v < 0.3 then return HAIR, 0.08 - 0.24 * max(0, sin(u * 8 + v * 5)) end
      return SKIN, -0.06
    end }
    local ex, ey = floor(hx + sin(yaw) * 3.6 + 0.5), floor(hy + 0.4 + (P.eyes == "paper" and 1 or 0))
    for _, s in ipairs(side and { 1 } or { -1, 1 }) do
      local x = ex + (side and 1 or s * 2 + (s > 0 and 0 or 0))
      if P.eyes == "closed" or P.eyes == "paper" then g.px(x, ey + 1, "#3a2034") g.px(x + s, ey + 1, "#3a2034")
      else
        g.px(x, ey, "#0c0a14") g.px(x, ey - 1, P.eyes == "wide" and "#0c0a14" or "#5e3830")
        g.px(x + s, ey, "#fff6e0") if P.eyes == "wide" then g.px(x + s, ey - 1, "#fff6e0") end
      end
      g.px(x, ey + 2, "#ac6e60") g.px(x + s, ey + 2, "#ac6e60") -- occhiaie
    end
    -- Ciuffo e sciarpa: la bocca non si vede mai.
    for q = 0, 3 do g.px(ex - 3 + q, ey - 3 + (q % 2), "#1c1420") end
    local puff = P.hum or 0
    g.limb { x0 = hx - (side and 2 or 4.8), y0 = hy + 4.8, x1 = hx + (side and 5 or 4.8), y1 = hy + 4.6, r = 2.7 + puff * 0.7, ramp = SCARF, k = 0.08 + puff * 0.08 }
    for q = -4, 4, 2 do g.px(hx + q + (side and 1 or 0), hy + 5 + (q % 4 == 0 and 1 or 0), "#2a2026", true) end
    g.limb { x0 = hx + (side and -3 or 4), y0 = hy + 6, x1 = hx + (side and -7 or 6) - st, y1 = hy + 13 + puff, r0 = 1.8, r1 = 1.4, ramp = SCARF, k = -0.02 }
  end
  if not back then if not side then arm(1) end arm(2) end
  if P.qa and not P.behind then quill(g, R[1], R[2], P.qa, P.ql, P.dry or form == 2) hand(g, R[1], R[2]) end
end

-- ─── Animazioni ──────────────────────────────────────────────────────────

local ANIMS = {}
local function add(name, n, ms, fn)
  local fr = {}
  for i = 0, n - 1 do local g = F.cell(FW, FH, { foot = FOOT, amp = 0.5 }) fn(g, i, n > 1 and i / (n - 1) or 0) fr[#fr + 1] = g.image() end
  ANIMS[#ANIMS + 1] = { name = name, frames = fr, ms = ms }
end
local function ease(k) return k * k * (3 - 2 * k) end
local function mix2(a, b, k) return { lerp(a[1], b[1], k), lerp(a[2], b[2], k) } end
local function wave(i, n) return sin(i / n * 2 * PI) end
local function drops(g, x, y, n, r, f, c) for q = 0, n - 1 do local a = q * 2.4 + f * 0.3 g.fxp(x + cos(a) * r * (0.5 + 0.5 * hash(q, 1)), y + sin(a) * r * (0.5 + 0.5 * hash(q, 2)), c or (q % 2 == 0 and "#26305a" or "#0c1022")) end end
local function glyph(g, x, y, c) g.fxp(x, y, c) g.fxp(x + 1, y, c) g.fxp(x + 1, y - 1, c) g.fxp(x + 1, y - 2, c) g.fxp(x + 1, y - 3, c) g.fxp(x + 2, y - 3, c) end

for form = 1, 2 do
  local p = "f" .. form .. "_"
  add(p .. "idle", 6, 170, function(g, i)
    local b = wave(i, 6)
    if form == 1 then man(g, 1, { dy = b * 0.5, hy = b * 0.4, l = { -7, -14 }, r = { 8, -15 + b * 0.5 }, qa = 2.3, eyes = i == 5 and "closed" or nil, look = 0.4 })
    else man(g, 2, { dy = b * 0.6, l = { -8, -13 }, r = { 9, -14 + b * 0.6 }, qa = 2.0, eyes = i == 5 and "closed" or nil }) end
  end)
  -- Indietreggia: i passi vanno al contrario, le mani davanti.
  for _, v in ipairs { "s", "n", "e" } do add(p .. "passo_" .. v, 8, 90, function(g, i)
    local q = i / 8 * 2 * PI
    man(g, form, { view = v, step = sin(q), dy = abs(cos(q)) * 1.3, lean = v == "e" and 1.4 or sin(q), l = { (v == "e" and 6 or -7) + sin(q) * 1.4, -16 }, r = { (v == "e" and 8 or 8) - sin(q) * 1.4, -17 }, qa = v == "e" and 2.5 or 2.2, behind = v == "n", eyes = "wide", look = sin(q) * 0.5 })
  end) end
  -- Osserva: la penna ferma sul foglio, gli occhi su di te.
  add(p .. "osserva", 6, 150, function(g, i)
    local b = wave(i, 6)
    local look = i == 2 or i == 5
    man(g, form, { hy = look and 1 or -1, l = { -6, -15 }, r = form == 1 and { 4, -19 + (look and 1 or 0) } or { 9, -20 }, qa = form == 1 and 2.2 or 2.6, eyes = look and "paper" or "wide", dy = b * 0.3, written = 0.1 + i * 0.05 })
  end)
  add(p .. "copia", 6, 60, function(g, i)
    local q = i / 6 * 2 * PI
    man(g, form, { hy = 1, lean = sin(q) * 1.2, l = { -8, -16 }, r = form == 1 and { 3 + cos(q) * 4, -18 + sin(q * 2) * 1.6 } or { 11 + cos(q) * 3, -22 + sin(q) * 4 }, qa = 2.2 + sin(q) * 0.25, eyes = "paper", written = 0.5 + i * 0.08, text = i })
    if form == 1 then drops(g, 5, -20, 4, 6, i) else drops(g, 13, -20, 5, 7, i, i % 2 == 0 and "#ffe9a0" or "#ffcf5c") end
  end)
end
add("f1_cast_tratto", 5, 120, function(g, i, k) k = ease(k)
  -- Intinge alla cintura, poi guarda in basso, i tuoi piedi.
  man(g, 1, { hy = 1 + k, lean = -k, l = { -7, -13 }, r = i < 3 and { -3, -11 } or mix2({ -3, -11 }, { 11, -9 }, k), qa = i < 3 and 1.1 or 2.0, eyes = i < 3 and "paper" or "wide" })
  if i == 2 then drops(g, -3, -13, 5, 5, i) end end)
add("f1_act_tratto", 8, 80, function(g, i)
  local q = i / 8 * 2 * PI
  man(g, 1, { hy = 1.6, lean = 2 + cos(q) * 0.8, crouch = 0.12, l = { -8, -14 }, r = { 10 + cos(q) * 3, -8 + sin(q * 2) * 1.2 }, qa = 2.0 + cos(q) * 0.16, eyes = "wide", look = cos(q) })
  drops(g, 13 + cos(q) * 3, 0, 4, 4, i) end)
add("f1_cast_macchie", 5, 140, function(g, i, k) k = ease(k)
  man(g, 1, { hy = -k, lean = -2 * k, l = { -9, -14 }, r = mix2({ 8, -15 }, { 10, -38 }, k), qa = lerp(2.2, -0.9, k), eyes = "wide" })
  if i > 2 then drops(g, 14, -41, 4 + i, 5, i) end end)
add("f1_act_macchie", 6, 60, function(g, i)
  local s = i % 2 == 0 and 1 or -1
  man(g, 1, { hy = -1, lean = -1 + s, l = { -10, -15 }, r = { 9 + s * 3, -37 + (i % 3) }, qa = -0.9 + s * 0.4, eyes = "closed" })
  drops(g, 14 + s * 4, -42, 9, 11, i) end)
-- Macchiato: si pulisce le mani sul saio, e peggiora.
add("f1_macchiato", 6, 130, function(g, i)
  local b = wave(i, 6)
  man(g, 1, { hy = 2.4, lean = b, l = { -5 - b, -12 + b * 3 }, r = { 5 + b, -12 - b * 3 }, stain = 0.5, eyes = i % 3 == 0 and "closed" or "wide", written = 0.95, look = b })
  drops(g, 0, -16, 6, 13, i) end)
-- Canta a labbra chiuse: occhi chiusi, la penna segna la melodia.
add("f2_canta", 8, 125, function(g, i)
  local q = i / 8 * 2 * PI
  man(g, 2, { dy = -0.6 + sin(q) * 0.8, lean = sin(q) * 1.6, hy = -1.2, hx = sin(q) * 0.6, l = { -9 - cos(q) * 1.6, -17 + sin(q) * 2 }, r = { 12 + cos(q) * 2.6, -24 + sin(q) * 5 }, qa = 2.4 + sin(q) * 0.4, eyes = "closed", hum = 0.5 + 0.5 * sin(q * 2) })
end)
-- Manca l'ultima: si ferma a mezz'aria e aspetta.
add("f2_aspetta", 4, 120, function(g, i)
  man(g, 2, { hy = -1.6, hx = 1, l = { -8, -20 }, r = { 12, -30 + (i % 2) }, qa = 2.0, eyes = i == 0 and "closed" or "wide", look = 0.5 })
end)
add("f2_ricorda", 6, 150, function(g, i)
  local b = wave(i, 6)
  man(g, 2, { dy = -0.5, hy = -2 + b * 0.4, l = { -3, -19 + b * 0.5 }, r = { 4, -18 + b * 0.5 }, qa = 2.1, eyes = "closed", hum = 0.4 + b * 0.4 })
  for q = 0, 3 do local a = i * 0.5 + q * 1.6 glyph(g, cos(a) * 15, -26 + sin(a) * 10, q % 2 == 0 and "#ffe9a0" or "#ffcf5c") end end)
add("f2_scorda", 6, 110, function(g, i)
  local b = wave(i, 3)
  man(g, 2, { hunch = 0.5, hy = 1.4, hx = b * 1.4, look = b, l = { -8, -12 }, r = { 8, -31 }, qa = 2.5, eyes = "closed" }) end)

-- Cambio (100 tick): intinge a vuoto, rovescia il calamaio, una goccia sola; si guarda le mani, la porta; posa la tavoletta, si raddrizza.
add("trans", 14, 119, function(g, i)
  if i < 3 then man(g, 1, { hy = 1.4, l = { -6, -12 }, r = { -3, -10 - (i % 2) * 2 }, qa = 1.0, ql = 28, dry = true, eyes = "paper" })
  elseif i < 6 then
    man(g, 1, { hy = 1.8, l = { -10, -21 }, r = { 9, -12 }, qa = 2.2, dry = true, eyes = "wide", look = -0.7 })
    g.part() for j = 0, 4 do for k = 0, 3 do g.set(-13 + k, -27 + j, j == 4 and BRASS or INK, j == 4 and 0.7 or 0.5) end end
    if i > 3 then g.fxp(-11, -20 + (i - 4) * 12, "#26305a") g.fxp(-11, -19 + (i - 4) * 12, "#0c1022") end
  elseif i < 8 then man(g, 1, { hy = 2, l = { -4, -20 }, r = { 4, -20 }, eyes = "paper" })
  elseif i < 10 then man(g, 1, { hunch = 0.8, l = { -7, -12 }, r = { 7, -12 }, eyes = "wide", look = -1 })
  else
    local k = ease((i - 10) / 3)
    man(g, i < 12 and 1 or 2, { hunch = 0.8 * (1 - k), hy = -1.2 * k, by = i < 12 and (i - 9) * 3 or 0, l = i < 12 and { -7, -9 + i - 10 } or { -8, -14 }, r = i < 12 and { 7, -9 + i - 10 } or { 10, -20 }, qa = i > 11 and 2.3 or nil, eyes = "closed", hum = k })
    if i == 13 then glyph(g, 13, -36, "#ffe9a0") end
  end end)
-- L'addio: la penna cade, la guarda, la raccoglie.
add("raccoglie", 8, 130, function(g, i)
  local down = i > 2 and i < 6
  man(g, 2, { hunch = i < 3 and 0.4 or (down and 1 or 0.2), crouch = down and 0.9 or 0, hy = i < 3 and 2 or 0, l = { -7, -12 + (down and 4 or 0) }, r = down and { 11, -4 } or { 9, -13 }, qa = i >= 5 and (down and 3.0 or 2.1) or nil, dry = true, eyes = i < 2 and "wide" or "paper" })
  if i < 5 then local oy = g.oy quill(g, 13, i == 0 and -9 or -1, i == 0 and 2.5 or 3.1, 26, true) g.oy = oy end end)
add("scrive", 6, 110, function(g, i)
  local q = i / 6 * 2 * PI
  man(g, 2, { hunch = 0.7, view = "e", hy = 1, l = { 9, -15 }, r = { 12 + cos(q) * 2, -17 + sin(q * 2) }, qa = 1.9 + cos(q) * 0.15, eyes = "paper", hum = 0.5 }) end)
for _, v in ipairs { "s", "n", "e" } do add("addio_" .. v, 8, 100, function(g, i)
  local q = i / 8 * 2 * PI
  man(g, 2, { view = v, step = sin(q), dy = abs(cos(q)) * 1.2, hy = -0.6, l = { (v == "e" and 3 or -8) + sin(q) * 2, -12 }, r = { (v == "e" and 4 or 8) - sin(q) * 2, -12 }, eyes = "closed", hum = 0.5 + 0.5 * sin(q) }) end) end
add("saluta", 4, 160, function(g, i) man(g, 2, { l = { -8, -13 }, r = { 8, -13 }, hy = i == 2 and 1.4 or -0.4, eyes = i == 2 and "closed" or nil }) end)

-- ─── Foglio ─────────────────────────────────────────────────────────────

local cols = 0
for _, a in ipairs(ANIMS) do cols = max(cols, #a.frames) end
local img = Image(FW * cols, FH * #ANIMS, ColorMode.RGB)
local json = {}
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
end
spr:saveAs(ROOT .. "art/aseprite/bosses/amanuense_gd.aseprite")
spr:close()
img:saveAs(ANIM .. "mini_amanuense.png")
local fh = io.open(ANIM .. "mini_amanuense.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"anims":{%s}}', FW, FH, table.concat(json, ",")))
fh:close()

-- ─── Pezzi ───────────────────────────────────────────────────────────────

local BLUE = K.ramp { "#0c1c34", "#14406a", "#2478a4", "#6fd6ff", "#b4ecff", "#f4fdff" }
local fx = Image(32 * 12, 32, ColorMode.RGB)
local function note(g, ramp, empty)
  g.part()
  for j = -4, 4 do for i = -5, 5 do
    local d = ((i + j * 0.4) / 4.6) ^ 2 + (j / 3.3) ^ 2
    if d < 1 and not (empty and d < 0.42) then g.set(i - 2, j + 5, ramp, 0.75 - (i + j) * 0.05) end
  end end
  for j = -9, 5 do g.set(2, j, ramp, 0.8) g.set(3, j, ramp, 0.55) end
end
for i = 0, 11 do
  local g = K.canvas(32, 32, { ox = 16, oy = 16, amp = 0.4 })
  if i < 4 then
    -- Un passo della riga: pennellata tonda, fresca (lucida) o asciutta (solo grana).
    for y = -7, 7 do for x = -7, 7 do
      local d = math.sqrt(x * x + y * y) + (hash(x // 2, y // 2, i) - 0.5) * 1.8
      if d < 6.2 then
        if i < 2 then g.fxp(x, y, d > 5 and "#26305a" or ((x + y < -4 and d > 2) and "#465490" or "#0c1022"))
        elseif (x + y) % 2 == 0 and hash(x, y, i) > 0.35 then g.fxp(x, y, "#465490") end
      end
    end end
  elseif i < 6 then note(g, BLUE, true) if i == 5 then g.fxp(-4, 2, "#f4fdff") g.fxp(-3, 1, "#f4fdff") end
  elseif i == 6 then note(g, K.GOLD, false)
  elseif i == 7 then
    -- Il verso scritto, sul banco: otto note.
    g.plate(-8, -5, 17, 11, PAPER, 0.86, function(_, _, a, j) if j == 3 or j == 5 or j == 7 then return PAPER, -0.24 end end)
    for q, d in ipairs { 1, 3, 5, 4, 3, 2, 3, 1 } do g.px(-8 + q * 2 - 1, 3 - d, q == 8 and "#ac7c30" or "#0c1022") g.px(-8 + q * 2 - 1, 2 - d, q == 8 and "#ffcf5c" or "#161c38") end
  elseif i == 8 then quill(g, -2, 1, 3.0, 22, true)
  elseif i == 9 then g.ball { cx = 0, cy = 1, rx = 2.6, ry = 3.2, ramp = INK, k = 0.1 } g.px(0, -3, "#26305a") g.px(0, -4, "#26305a")
  else
    -- Sbavatura d'inchiostro dove il disegno lo prende.
    for q = 0, 26 do local a = q * 2.399 local r = 2 + (q % 9) * (i == 10 and 1 or 1.5) g.fxp(cos(a) * r, sin(a) * r, q % 3 == 0 and "#26305a" or "#0c1022") g.fxp(cos(a) * r + 1, sin(a) * r, "#0c1022") end
  end
  fx:drawImage(g.image(), Point(i * 32, 0))
end
fx:saveAs(ANIM .. "amanuense_fx.png")

do -- Il banco: scrittoio inclinato, candela spenta, fogli, sgabello rovesciato.
  local g = K.canvas(48, 56, { ox = 24, oy = 46, amp = 0.45 })
  for _, s in ipairs { -1, 1 } do g.lathe { cx = s * 13, y0 = -14, y1 = 3, w = function() return 2 end, mat = function() return WOOD, -0.06 end } end
  g.plate(-17, -20, 35, 15, WOOD, 0.46, function(_, _, a, j) return (j == 7 and -0.2 or 0) + (a % 11 == 0 and -0.1 or 0) end)
  g.plate(-18, -30, 37, 11, WOOD, 0.68, function(_, _, a, j) return j == 0 and 0.16 or 0 end)
  g.plate(-9, -29, 17, 8, PAPER, 0.8)
  g.plate(-3, -8 - 6, 6, 3, BRASS, 0.6)
  g.lathe { cx = 14, y0 = -36, y1 = -27, w = function() return 1.8 end, mat = function() return PAPER, 0.02 end }
  g.plate(-16, -34, 6, 6, IRON, 0.7, function(_, _, a, j) if j == 0 then return BRASS, 0.1 end end)
  g.image():saveAs(ANIM .. "amanuense_desk.png")
end
return #ANIMS .. " animazioni dell'Amanuense, foglio " .. img.width .. "x" .. img.height
