-- Il Rilegatore (docs/plan/boss-redesign.md §15), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Basso e largo, grembiule di cuoio, labbra cucite a punti grossi, lente d'ottone su un occhio, ago ricurvo grande come una
-- spada, rocchetto alto quanto il busto sulla schiena. Celle 96×72: x = 0 al centro, y = 0 i piedi, y in su negativa, 6 px sotto.
-- Due forme: 1 grembiule allacciato e rocchetto pieno, 2 rocchetto vuoto, grembiule scucito, filo avvolto alle braccia.
-- Il filo a terra e quello fra lui e l'ago in volo li disegna il gioco (rilegatore_view.gd).
-- Esce: art/aseprite/bosses/rilegatore_gd.aseprite, godot/assets/anim/mini_rilegatore.png + .json
--       godot/assets/anim/rilegatore_fx.png     32×32: ago in volo ×8 direzioni, occhiello vuoto e infilato, punto piantato, nodo ×2, punti su una Voce
--       godot/assets/anim/rilegatore_press.png  40×52: pressa a vite

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, lerp, curve = K.hash, K.lerp, K.curve
local FW, FH, FOOT = 96, 72, 6
local BRASS, WOOD, IRON, GOLD, PAPER, STEEL, WINE = K.BRASS, K.WOOD, K.BLACK, K.GOLD, K.IVORY, K.MARBLE, K.WINE
local HIDE = K.ramp { "#140c0c", "#2a1812", "#46291a", "#6a4026", "#925c36", "#ba8250", "#e0b27c" }
local LINEN = K.ramp { "#1c1a20", "#38343a", "#5a5452", "#827868", "#aa9c80", "#ccbf9c", "#ece2c0" }
local WAX = K.ramp { "#24121a", "#4c2a2c", "#7c4a40", "#a8705a", "#cc987a", "#e8c4a0", "#fbe8cc" }
local HAIR = K.ramp { "#16141c", "#2c2a36", "#4a4854", "#6e6c76", "#9a98a0", "#c8c6c8" }
local THREAD, THREAD2 = "#f1e6c0", "#b49a80"

-- ─── Pezzi ──────────────────────────────────────────────────────────────

-- Ago ricurvo: impugnato in (x, y), punta verso `a`; ritorna la cruna, da cui parte il filo.
local function needle(g, x, y, a, len, flip)
  len = len or 28
  local s = flip and -1 or 1
  local n = 7
  local px, py = x - cos(a) * 9, y - sin(a) * 9
  local ex, ey = px, py
  g.part()
  for i = 1, n do
    local k = i / n
    local b = a + s * (k - 0.35) * 0.95
    local qx, qy = px + cos(b) * (len + 9) / n, py + sin(b) * (len + 9) / n
    g.limb { x0 = px, y0 = py, x1 = qx, y1 = qy, r0 = lerp(1.9, 0.75, (i - 1) / n), r1 = lerp(1.9, 0.75, k), ramp = STEEL, k = 0.16, same = i > 1 }
    px, py = qx, qy
  end
  g.px(ex, ey, "#080a14") g.px(ex + cos(a), ey + sin(a), "#080a14")
  g.fxp(px, py, "#fffbe0")
  return ex, ey
end
-- Rocchetto: flange di legno e filo avvolto; `full` 0–1 quanto ne resta.
local function spool(g, x, y0, y1, full, turn, r, tilt)
  r = r or 8.6
  local b = r - 5.2
  g.lathe { cx = function(t) return x + (tilt or 0) * (1 - t) end, y0 = y0, y1 = y1, w = curve { { 0, r }, { 0.13, r }, { 0.16, b + 4.2 * full }, { 0.5, b + 0.4 + 4.6 * full }, { 0.84, b + 4.2 * full }, { 0.87, r }, { 1, r } }, mat = function(u, t, _, py)
    if t < 0.14 or t > 0.86 then return WOOD, 0.1 + (abs(u + (turn or 0)) < 0.2 and 0.18 or 0) end
    if full < 0.12 then return WOOD, -0.06 end
    return PAPER, ((floor(py + u * 1.4 + (turn or 0) * 3) % 2 == 0) and 0 or -0.2) - 0.06
  end }
end
local function hand(g, x, y, thimble)
  g.ball { cx = x, cy = y, rx = 3.1, ry = 2.9, ramp = WAX, k = 0.02 }
  if thimble then g.limb { x0 = x - 0.5, y0 = y - 1, x1 = x - 1.5, y1 = y - 4.4, r0 = 1.7, r1 = 1.4, ramp = GOLD, k = 0.14 } end
end
local function winds(g, x0, y0, x1, y1, r, n, f)
  -- Giri di filo attorno a un arto o al corpo.
  for q = 1, n do
    local k = q / (n + 1)
    local x, y = lerp(x0, x1, k), lerp(y0, y1, k)
    local d = max(1, math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2))
    local nx, ny = -(y1 - y0) / d, (x1 - x0) / d
    for i = -r, r do g.px(x + nx * i + (i / r) * 0.8 * ((q + (f or 0)) % 2 == 0 and 1 or -1), y + ny * i, i < 0 and THREAD or THREAD2, true) end
  end
end

-- P: view s|n|e, dy, lean, crouch, step (−1..1), l r = mani {x, y}, na = verso dell'ago (nil: niente ago in mano), nf (curva specchiata),
--    hx hy (testa), eyes, seam (0 cucita … 1 scucita), wraps, turn (rocchetto), spool 0–1, apron 0–1 (quanto è scucito), f
local function man(g, form, P)
  local view, f = P.view or "s", P.f or 0
  local dy, lean, cr, st = P.dy or 0, P.lean or 0, P.crouch or 0, P.step or 0
  local side, back = view == "e", view == "n"
  local hip, top = -9 + cr * 3 + dy * 0.3, -27 + dy + cr * 5
  local full = P.spool or (form == 1 and 0.95 or 0.16)
  local undone = P.apron or (form == 2 and 0.7 or 0)
  local oy, up = g.oy, floor((P.up or 3) + 0.5)
  g.oy = oy - up
  -- Il rocchetto sta sulla schiena: da davanti spunta di traverso da una spalla (dritto sembrava un cappello).
  local sx = side and -13 + lean * 0.6 or lean * 0.5
  if not back then spool(g, sx, top - (side and 9 or 15), hip + 1, full, P.turn, side and 8.6 or 10, side and 0 or -10) end
  g.oy = oy
  -- Gambe corte, stivali.
  for _, s in ipairs { -1, 1 } do
    local fx = side and st * s * 6 or s * (6 + cr * 2)
    local fy = -1 - max(0, side and -st * s or st * s) * 2.4
    g.limb { x0 = side and s * 1.4 or s * 4.4, y0 = hip - up, x1 = fx, y1 = fy - 2, r0 = 4.2, r1 = 3.2, ramp = IRON, k = 0.16 }
    g.limb { x0 = fx - (side and 1 or 0.4), y0 = fy - 0.4, x1 = fx + (side and 3 or s * 1.8), y1 = fy, r = 2.4, ramp = HIDE, k = -0.08 }
  end
  g.oy = oy - up
  local shw = side and 4 or 12
  local L, R = P.l or { -14, -12 }, P.r or { 14, -12 }
  local function arm(i)
    local s = i == 1 and -1 or 1
    local t = i == 1 and L or R
    local x0, y0 = lean + s * shw, top + 6
    local ex, ey = (x0 + t[1]) / 2 + (side and -2 or s * 3.4), (y0 + t[2]) / 2 + 2.6
    g.limb { x0 = x0, y0 = y0, x1 = ex, y1 = ey, r0 = 4.8, r1 = 4.3, ramp = LINEN, k = 0.02 }
    g.limb { x0 = ex, y0 = ey, x1 = t[1], y1 = t[2], r0 = 3.7, r1 = 2.8, same = true, mat = function(q) if q < 0.18 then return LINEN, 0.16 end return WAX, -0.08 end }
    if form == 2 or P.wraps then winds(g, ex, ey, t[1], t[2], 3, form == 2 and 3 or 2, i) end
    hand(g, t[1], t[2], i == 1)
  end
  if P.na and P.behind then needle(g, R[1], R[2], P.na, P.nl, P.nf) end
  if back then arm(1) arm(2) elseif side then arm(1) end
  -- Busto a botte: camicia di lino e grembiule.
  g.lathe { cx = function(t) return lean * (1 - t) end, y0 = top, y1 = hip + 4, w = curve { { 0, 7 }, { 0.2, 11.8 }, { 0.62, 13.2 }, { 1, 11.6 } }, yaw = side and 0.9 or 0, mat = function(u, t)
    if back then
      if abs(abs(u) - 0.55) < 0.1 or abs(t - 0.62) < 0.05 then return HIDE, 0.06 end
      return LINEN, F.folds(u, t, 6, 0.14) - 0.04
    end
    if abs(u) < 1 and t > 0.16 then
      if abs(abs(u) - 0.94) < 0.09 or t < 0.23 then return HIDE, 0.2 end
      if abs(u) < 0.62 and abs(t - 0.62) < 0.04 then return HIDE, -0.22 end
      return HIDE, F.folds(u, t, 4, 0.1) + 0.03
    end
    return LINEN, F.folds(u, t, 8, 0.14) - 0.02
  end }
  if not back then
    -- Tasca del petto coi fili arrotolati, spago in vita.
    local cx = lean * 0.6 + (side and 6 or 0)
    for i = 0, 2 do g.px(cx - 4 + i * 4, top + 12, ({ "#a02c3c", "#f1e6c0", "#569c7e" })[i + 1], true) g.px(cx - 3 + i * 4, top + 12, ({ "#6c1a34", "#b49a80", "#30705e" })[i + 1], true) end
    -- Falda del grembiule sotto la vita; quando si scuce pende da un lato.
    local h = hip + 2
    g.poly({ { -11 + (side and 4 or 0), h - 2 }, { 11 + (side and 1 or 0), h - 2 }, { 12.5 + undone * 1, h + 5 - undone * 1 }, { 3 + undone * 5, h + 6 + undone * 1 }, { -12.5, h + 5 } }, HIDE, function(x, y)
      if undone > 0.3 and x > 4 and hash(x, y // 2, 4) < undone * 0.55 then return nil end
      return 0.42 - (y - h) * 0.03 + F.folds(x * 0.2, 0.6, 4, 0.12)
    end)
    -- Cucitura dell'orlo: è il filo che poi si sfila.
    for x = -11, 11, 3 do if (x - 11) / -22 > undone * 0.8 then g.px(x + (side and 2 or 0), h + 3, THREAD, true) end end
    if undone > 0.3 then for q = 0, 7 do g.fxp(11 + sin(q * 0.9 + f) * 1.4, h + 3 + q, q % 2 == 0 and THREAD or THREAD2) end end
  end
  if back then spool(g, sx, top - 7, hip + 2, full, P.turn, 9.6)
    for _, s in ipairs { -1, 1 } do g.limb { x0 = lean + s * 9, y0 = top + 3, x1 = s * 7, y1 = hip, r = 1.1, ramp = HIDE, k = 0.14 } end end
  -- Testa tonda, piantata sulle spalle.
  local hx, hy = lean * 1.2 + (P.hx or 0) + (side and 5 or 0), top - 4 + (P.hy or 0)
  local yaw = side and 0.85 or (P.hyaw or 0)
  if back then
    g.ball { cx = hx, cy = hy, rx = 7.4, ry = 7, mat = function(u, v) if v > -0.15 then return HAIR, 0.1 - 0.2 * max(0, sin(u * 8)) end return WAX, -0.02 end }
  else
    g.ball { cx = hx, cy = hy, rx = 7.6, ry = 7.2, yaw = yaw, k = 0.08, mat = function(u, v)
      if abs(u) > 1.1 and v > -0.4 and v < 0.7 then return HAIR, 0.12 - 0.2 * max(0, sin(u * 9 + v * 4)) end
      return WAX, (v > -0.3 and v < 0.12 and abs(abs(u) - 0.45) < 0.22) and -0.14 or 0
    end }
    local ex, ey = floor(hx + sin(yaw) * 4 + 0.5), floor(hy - 1)
    -- Un occhio stretto sotto il sopracciglio, l'altro dietro la lente d'ottone.
    local lx = ex + (side and 1 or 3)
    for i = -2, 2 do for j = -2, 2 do local q = i * i + j * j if q <= 5 then g.px(lx + i, ey + j, q >= 4 and (j < 0 and "#ffcf5c" or "#ac7c30") or (P.eyes == "closed" and "#a8705a" or (i + j < 0 and "#fffbe0" or "#d8c49a"))) end end end
    if P.eyes ~= "closed" then g.px(lx, ey, "#1a0818") end
    if not side then
      if P.eyes == "closed" then for i = -5, -2 do g.px(ex + i, ey + 1, "#4c2a2c") end
      else for i = -5, -2 do g.px(ex + i, ey - 2, "#4a4854") g.px(ex + i, ey - 3, "#9a98a0") end g.px(ex - 4, ey, "#1a0818") g.px(ex - 3, ey, "#1a0818") if P.eyes == "wide" then g.px(ex - 4, ey - 1, "#1a0818") g.px(ex - 3, ey - 1, "#1a0818") end end
    end
    g.limb { x0 = ex + (side and 2.5 or 0), y0 = ey + 1.4, x1 = ex + (side and 3 or 0.2), y1 = ey + 2.4, r = 1.6, ramp = WAX, k = 0.26, same = true }
    -- Le labbra: una riga scura e i punti di filo che la chiudono.
    local my = floor(hy + 4)
    local seam = P.seam or 0
    local a, b = ex - (side and 0 or 4), ex + 4
    for x = a, b do g.px(x, my, "#4c1a20", true) end
    local n = 0
    -- Punti scuri di filo cerato (chiari sembravano denti) e il capo d'avorio che avanza.
    for x = a, b, 2 do n = n + 1 if n / 5 > seam then g.px(x, my - 1, "#24121a", true) g.px(x, my, "#24121a", true) g.px(x, my + 1, "#24121a", true) end end
    if seam == 0 then g.fxp(b + 1, my + 1, THREAD) g.fxp(b + 1, my + 2, THREAD2) g.fxp(b + 2, my + 3, THREAD) end
    if seam > 0 and seam < 1 then for q = 0, 6 do g.fxp(a + seam * 8 - q, my + 1 + q * 0.8 + sin(q + f), THREAD) end end
  end
  if P.wraps and not back then
    for q = 0, P.wraps - 1 do
      local y0 = top + 4 + q * 4.6
      for x = -13, 13 do
        local y = y0 + sin(x * 0.24 + q * 2 + f * 0.5) * 2.4
        g.px(lean * 0.6 + x, y, x % 5 == 0 and THREAD2 or THREAD, true)
      end
    end
  end
  if not back then if not side then arm(1) end arm(2) end
  if P.na and not P.behind then
    local ex, ey = needle(g, R[1], R[2], P.na, P.nl, P.nf)
    hand(g, R[1], R[2])
    -- Il filo dalla cruna al rocchetto.
    if P.link ~= false then for q = 0, 10 do local k = q / 10 g.fxp(lerp(ex, sx + (side and 0 or 6), k), lerp(ey, top - 2, k) + sin(k * PI) * 7, q % 2 == 0 and THREAD or THREAD2) end end
  end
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

for form = 1, 2 do
  local p = "f" .. form .. "_"
  add(p .. "idle", 6, 160, function(g, i)
    local b = wave(i, 6)
    man(g, form, { dy = b * 0.7, hy = b * 0.5, l = { -15, -12 + b * 0.6 }, r = { 15, -13 + b * 0.6 }, na = -1.15, f = i })
  end)
  for _, v in ipairs { "s", "n", "e" } do add(p .. "passo_" .. v, 8, 100, function(g, i)
    local q = i / 8 * 2 * PI
    man(g, form, { view = v, step = sin(q), dy = abs(cos(q)) * 1.6, lean = v == "e" and 2 or sin(q) * 1.2, l = { (v == "e" and 4 or -15) + sin(q) * 2, -11 }, r = { (v == "e" and 8 or 15) - sin(q) * 2, -12 }, na = v == "e" and -0.8 or -1.15, behind = v == "n", turn = i * 0.1, f = i })
  end) end
  -- Punto: la spalla scende, l'ago va dietro; poi corre con l'ago avanti; alla fine lo pianta.
  add(p .. "cast_punto_e", 5, 90, function(g, i, k) k = ease(k)
    man(g, form, { view = "e", lean = 2 + 3 * k, crouch = 0.7 * k, hy = 1.5 * k, l = { 9 + 2 * k, -14 }, r = mix2({ 8, -13 }, { -9, -17 }, k), na = lerp(-0.8, 0.12, k), f = i }) end)
  add(p .. "corsa_e", 4, 60, function(g, i)
    local q = i / 4 * 2 * PI
    man(g, form, { view = "e", lean = 6, step = sin(q) * 1.3, crouch = 0.35, dy = abs(cos(q)) * 1.4, hy = 1, l = { 8, -12 }, r = { 16, -14 }, na = 0.06, turn = i * 0.5, f = i })
    for q2 = 0, 2 do g.fxline(-34 + q2 * 3, -22 + q2 * 7, -24 + q2 * 2 + i, -22 + q2 * 7, "#f1e6c070") end end)
  for _, v in ipairs { "s", "n" } do
    local up = v == "n"
    add(p .. "cast_punto_" .. v, 5, 90, function(g, i, k) k = ease(k)
      man(g, form, { view = v, crouch = 0.8 * k, dy = k, hy = 1.5 * k, l = { -14, -13 - 3 * k }, r = mix2({ 15, -13 }, up and { 15, -7 } or { 16, -29 }, k), na = up and lerp(-1.15, -1.4, k) or lerp(-1.15, 1.2, k), behind = up, f = i }) end)
    add(p .. "corsa_" .. v, 4, 60, function(g, i)
      local q = i / 4 * 2 * PI
      man(g, form, { view = v, step = sin(q) * 1.5, crouch = 0.4, dy = abs(cos(q)) * 1.4, hy = up and -1 or 2, l = { -13, -14 + sin(q) * 2 }, r = up and { 12, -29 } or { 8, -9 }, na = up and -1.5 or 1.4, nl = 22, behind = up, turn = i * 0.5, f = i }) end)
  end
  add(p .. "pianta", 3, 60, function(g, i)
    man(g, form, { crouch = 1 - i * 0.2, dy = 1, hy = 2, l = { 4, -11 }, r = { 9, -13 + i }, na = 1.45, nl = 14, f = i })
    g.oy = g.oy + 3
    if i < 2 then for q = 0, 5 do local a = -PI * (0.1 + q * 0.16) g.fxp(12 + cos(a) * (5 + i * 5), -1 + sin(a) * (4 + i * 4), q % 2 == 0 and "#fffbe0" or "#dabe74") end end end)
  -- Strappo: si passa il filo dietro la schiena, pianta i piedi e tira.
  add(p .. "cast_tira", 5, 140, function(g, i, k) k = ease(k)
    man(g, form, { crouch = 0.9 * k, lean = -4 * k, dy = 1, hy = 1, l = mix2({ -15, -12 }, { -17, -20 }, k), r = mix2({ 15, -13 }, { 16, -24 }, k), eyes = "wide", f = i, turn = k })
    for q = 0, 14 do local t = q / 14 g.fxp(lerp(-17, 16, t), lerp(-20, -24, t) + sin(t * PI) * -9 + ((i + q) % 2) * 0.8 * k, q % 2 == 0 and THREAD or THREAD2) end
    g.fxline(-17, -20, -30, -4, THREAD) end)
  add(p .. "act_tira", 5, 70, function(g, i)
    local k = ({ 1, 0.9, 0.6, 0.3, 0.1 })[i + 1]
    man(g, form, { crouch = 1, lean = -4 - 4 * k, dy = 1 + k, hy = 1 - k, l = { -19 - 3 * k, -16 + k * 3 }, r = { 17 + 3 * k, -30 + 2 * k }, eyes = "wide", f = i, turn = i * 0.4 })
    g.fxline(-20 - 3 * k, -16 + k * 3, 18 + 3 * k, -30 + 2 * k, i < 2 and "#ff8c9c" or THREAD)
    g.fxline(-20 - 3 * k, -15 + k * 3, -36, -2, i < 2 and "#ff8c9c" or THREAD)
    if i < 2 then for q = 0, 3 do g.fxp(-24 + q * 14, -36 - i * 2, "#fffbe0") end end end)
  -- Chiamata: batte il ditale sull'ago.
  add(p .. "cast_chiama", 6, 110, function(g, i)
    local hit = i == 2 or i == 5
    man(g, form, { hy = hit and 1 or 0, l = hit and { 9, -27 } or { -7, -29 }, r = { 15, -17 }, na = -1.75, nl = 24, f = i })
    if hit then F.flare(g, 13, -29, 3) g.fxring(13, -29, 8, 8, "#ffe9a0a0", 0.4) end end)
  add(p .. "act_chiama", 3, 110, function(g, i) man(g, form, { l = { -7, -28 }, r = { 15, -16 }, na = -1.6, nl = 26, f = i }) g.fxring(13, -29, 10 + i * 6, 8 + i * 5, "#ffe9a080", 0.5 + i * 0.12) end)
  -- Impigliato: il filo gli è tornato addosso, si dibatte.
  add(p .. "spent", 6, 130, function(g, i)
    local b = wave(i, 6)
    man(g, form, { crouch = 0.5, dy = 2 + abs(b), lean = b * 2.4, hy = 2, hx = b, l = { -10 - b * 3, -17 + b * 2 }, r = { 10 - b * 3, -17 - b * 2 }, wraps = 3, eyes = i % 3 == 0 and "closed" or "wide", f = i })
    for q = 0, 9 do g.fxp(-14 - q * 1.2, -7 + q * 0.8 + sin(q + i), q % 2 == 0 and THREAD or THREAD2) g.fxp(13 + q * 1.1, -10 + q + cos(q + i), q % 2 == 0 and THREAD2 or THREAD) end end)
end
-- Cucito stretto: lancia l'ago, poi tiene i fili tesi con le due mani; alla fine ne resta avvolto.
add("f2_cast_lancia", 4, 100, function(g, i, k) k = ease(k)
  man(g, 2, { crouch = 0.6 * k, lean = -5 * k, l = { -14, -18 }, r = mix2({ 15, -14 }, { 17, -34 }, k), na = lerp(-1.15, -2.2, k), f = i }) end)
add("f2_act_lancia", 4, 110, function(g, i)
  local b = wave(i, 4)
  man(g, 2, { crouch = 0.5, hy = -1, l = { -15, -27 + b * 1.4 }, r = { 15, -27 - b * 1.4 }, turn = i * 0.5, eyes = "wide", f = i })
  g.fxline(-15, -29 + b * 1.4, 15, -29 - b * 1.4, THREAD) end)
add("f2_act_stringi", 5, 70, function(g, i)
  local k = ({ 1, 0.8, 0.5, 0.2, 0 })[i + 1]
  man(g, 2, { crouch = 0.6 + 0.4 * k, dy = 2 * k, hy = 2 * k, l = { -15 + 9 * k, -27 + 9 * k }, r = { 15 - 9 * k, -27 + 9 * k }, eyes = "wide", f = i })
  g.fxline(-15 + 9 * k, -28 + 9 * k, 15 - 9 * k, -28 + 9 * k, i < 2 and "#ff8c9c" or THREAD) end)
add("f2_avvolto", 6, 150, function(g, i)
  local b = wave(i, 6)
  man(g, 2, { crouch = 0.9, dy = 3 + b * 0.6, lean = b * 1.6, hy = 3, l = { -8, -13 }, r = { 8, -13 }, wraps = 5, eyes = i < 3 and "closed" or "wide", f = i })
  for s = -1, 1, 2 do for q = 0, 11 do g.fxp(s * (12 + q), -5 + q * 0.4 + sin(q * 0.8 + i) * 1.4, q % 2 == 0 and THREAD or THREAD2) end end end)

-- Cambio (100 tick): gira il rocchetto vuoto, lo guarda; trova il capo dell'orlo e tira, il grembiule si scuce.
add("trans", 14, 119, function(g, i)
  local full = max(0.02, 0.5 - i * 0.12)
  if i < 5 then
    man(g, 1, { spool = full, turn = i * 0.6, hx = min(i, 3) * -0.8, hy = 1, hyaw = -0.12 * i, l = { -13 + i % 2, -24 }, r = { 15, -12 }, na = 1.3, nl = 16, eyes = i > 2 and "wide" or nil, f = i })
  elseif i < 7 then
    man(g, 1, { spool = 0.02, dy = 2, hy = 4, l = { -12, -10 }, r = { 14, -10 }, na = 1.3, nl = 16, eyes = "closed", f = i })
  else
    local k = ease((i - 7) / 6)
    local x, y = lerp(9, 24, k), lerp(-6, -30, k)
    man(g, i > 11 and 2 or 1, { spool = lerp(0.02, 0.16, k), apron = k * 0.7, turn = i, crouch = 0.4 * (1 - k), hy = 3 - 4 * k, l = { -14, -14 }, r = { x, y }, eyes = "wide", f = i })
    for q = 0, 12 do local t = q / 12 g.fxp(lerp(x, 11 - k * 14, t), lerp(y, -1, t) + sin(t * PI) * 3, q % 2 == 0 and THREAD or THREAD2) end
  end
end)
-- Morte (150 tick): il filo si sfila da tutto, per ultimo dalle labbra; si siede, si tocca la bocca col ditale.
add("death", 18, 139, function(g, i)
  local k = min(1, i / 9)
  local sit = ease(max(0, min(1, (i - 9) / 3)))
  local P = { f = i, spool = lerp(0.16, 0.02, k), apron = 0.7 + 0.25 * k, turn = i < 9 and i * 0.7 or 0, crouch = sit, dy = 1 + sit * 4, hy = 1 + sit * 2, l = { -14, -11 }, r = { 14, -11 }, eyes = "wide" }
  if i < 8 then P.lean = wave(i, 4) * (1 - k) P.wraps = max(0, 4 - floor(i / 2)) if P.wraps == 0 then P.wraps = nil end end
  if i >= 8 then P.seam = max(0, min(1, (i - 8) / 5)) P.eyes = i % 2 == 0 and i < 13 and "closed" or nil end
  if sit > 0 and i < 14 then P.l, P.r = { -13, -7 }, { 13, -7 } elseif sit > 0 then P.r = { 13, -7 } end
  if i >= 14 then local q = ease(min(1, (i - 13) / 3)) P.l = mix2({ -13, -8 }, { -2, -11 }, q) P.eyes = i > 15 and "closed" or nil end
  P.up = 3 * (1 - sit)
  local oy = g.oy
  man(g, 2, P)
  g.oy = oy
  -- L'ago posato accanto e il filo che se ne va scivolando.
  if i > 8 then needle(g, 26, -2, 0.02, 14, true) end
  if i < 14 then for q = 0, 22 do local x = 12 + q * 1.4 g.fxp(x, -1 + sin(q * 0.5 - i) * 2 - max(0, 8 - q) * (1 - k), q % 2 == 0 and THREAD or THREAD2) end end
end)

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
spr:saveAs(ROOT .. "art/aseprite/bosses/rilegatore_gd.aseprite")
spr:close()
img:saveAs(ANIM .. "mini_rilegatore.png")
local fh = io.open(ANIM .. "mini_rilegatore.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"anims":{%s}}', FW, FH, table.concat(json, ",")))
fh:close()

-- ─── Ago in volo, occhielli, punti, nodi ─────────────────────────────────

local fx = Image(32 * 14, 32, ColorMode.RGB)
for i = 0, 13 do
  local g = K.canvas(32, 32, { ox = 16, oy = 16, amp = 0.4 })
  if i < 8 then needle(g, 0, 0, i * PI / 4, 12)
  elseif i < 10 then
    -- Occhiello d'ottone.
    g.part()
    for y = -7, 7 do for x = -7, 7 do local q = math.sqrt(x * x + y * y) if q < 7 then if q > 3.6 then g.set(x, y, BRASS, 0.62 - (x + y) * 0.05) else g.px(x, y, "#080a14") end end end end
    if i == 9 then for q = -1, 1 do g.px(q, q, THREAD) g.px(q, q + 1, THREAD2) end end
  elseif i == 10 then
    -- Punto piantato: due buchi e il filo che li tiene.
    g.px(-3, 0, "#080a14") g.px(3, 0, "#080a14") g.px(-3, 1, "#080a14") g.px(3, 1, "#080a14")
    for x = -2, 2 do g.px(x, -1, THREAD) g.px(x, 0, "#d8c49a") g.px(x, 1, THREAD2) end
  elseif i < 13 then
    -- Nodo: un groviglio, azzurro perché gioca per te.
    g.ball { cx = 0, cy = 0, rx = 3.6, ry = 3.2, ramp = K.ramp { "#0c1c34", "#14406a", "#2478a4", "#6fd6ff", "#b4ecff", "#f4fdff" }, k = i == 12 and 0.24 or 0.06 }
    for q = -2, 2 do g.px(q, q * 0.6, "#f4fdff") g.px(q, -q * 0.6, "#14406a") end
    for _, s in ipairs { -1, 1 } do g.px(s * 5, s * 2, "#b4ecff") g.px(s * 6, s * 3, "#6fd6ff") g.px(s * 5, -s * 3, "#6fd6ff") end
  else
    -- I punti sopra una Voce cucita: tre crocette d'avorio.
    for q = -1, 1 do for d = -1, 1 do g.px(q * 5 + d, d, THREAD) g.px(q * 5 + d, -d, d == 0 and "#fffbe0" or THREAD2) end end
  end
  fx:drawImage(g.image(), Point(i * 32, 0))
end
fx:saveAs(ANIM .. "rilegatore_fx.png")

-- ─── La pressa a vite ─────────────────────────────────────────────────────

do
  local g = K.canvas(40, 52, { ox = 20, oy = 46, amp = 0.45 })
  g.plate(-15, -7, 31, 9, WOOD, 0.44, function(_, _, a, j) return (a % 9 == 0 and -0.14 or 0) + (j == 4 and -0.1 or 0) end)
  -- Pila di libri schiacciati, legati.
  for q = 0, 2 do g.plate(-10 + q % 2, -11 - q * 4, 21, 4, ({ WINE, HIDE, K.VERD })[q + 1], 0.48, function(_, _, a) if a > 17 then return PAPER, 0.04 end end) end
  g.plate(-13, -24, 27, 5, WOOD, 0.6)
  for _, s in ipairs { -1, 1 } do g.lathe { cx = s * 13, y0 = -36, y1 = -6, w = function() return 2.2 end, mat = function(_, t) return WOOD, 0.1 + (floor(t * 9) % 4 == 0 and -0.12 or 0) end } end
  g.lathe { cx = 0, y0 = -40, y1 = -24, w = function() return 2.6 end, mat = function(u, _, _, y) return STEEL, (floor(y + u * 1.6) % 2 == 0) and 0.06 or -0.2 end }
  g.plate(-15, -37, 31, 5, WOOD, 0.62, function(_, _, a) return (a == 2 or a == 28) and 0.2 or 0 end)
  g.limb { x0 = -9, y0 = -42, x1 = 9, y1 = -41, r = 1.5, ramp = STEEL, k = 0.1 }
  for _, s in ipairs { -1, 1 } do g.ball { cx = s * 9.4, cy = -41.6, rx = 2.4, ramp = BRASS, k = 0.12 } end
  g.image():saveAs(ANIM .. "rilegatore_press.png")
end
return #ANIMS .. " animazioni del Rilegatore, foglio " .. img.width .. "x" .. img.height
