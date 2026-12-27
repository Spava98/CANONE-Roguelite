-- L'Ottonaio (docs/plan/boss-redesign.md §9), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Fabbro di fronte, 64×64 in celle 88×80: x = 0 al centro, y = 0 i piedi, y negativa in su. Il martello sta alla sua
-- destra (sinistra dello schermo, dove c'è l'incudine), il mestolo e il secchio dall'altra parte (il crogiolo).
-- Tre forme: 1 fabbro con un braccio d'ottone, 2 maschera crepata e ottone fino al petto, 3 quasi tutto d'ottone, col
-- braccio aperto in una campana di tromba. Per forma: idle, walk, spent e cast_/act_ dei suoi gesti; poi trans1, trans2, death.
-- Esce: art/aseprite/bosses/ottonaio_gd.aseprite, godot/assets/anim/boss2_ottonaio.png + .json,
-- Stanza, oggetti, canna seminata e proiettili: ottonaio_room.lua.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, curve, lerp, light = K.hash, K.curve, K.lerp, K.light
local FW, FH = 88, 80
local BRASS, IRON, FIRE, VERD, WOOD, SKIN, GOLD = K.BRASS, K.BLACK, K.FIRE, K.VERD, K.WOOD, K.SKIN, K.GOLD
local LEATHER = K.ramp { "#120a10", "#24141a", "#3c2226", "#583430", "#7c4e3e", "#a87a58" }
local ASH = K.ramp { "#16161e", "#2c2b36", "#474650", "#69666c", "#928c8c", "#c0b6ac" }

-- ─── Pezzi ───────────────────────────────────────────────────────────────

-- Svaso e bocca di campana, come negli strumenti del Canneto (canneto_enemies.lua).
local function cone(g, x, y, ang, len, r0, r1, o)
  o = o or {}
  g.part()
  local c, s, m = cos(ang), sin(ang), max(r0, r1) + len + 2
  for py = floor(y - m), math.ceil(y + m) do for px = floor(x - m), math.ceil(x + m) do
    local dx, dy = px + 0.5 - x, py + 0.5 - y
    local a, b = dx * c + dy * s, -dx * s + dy * c
    if a >= 0 and a <= len then
      local t = a / len
      local r = r0 + (r1 - r0) * t ^ (o.pow or 2.4)
      local q = b / r
      if abs(q) < 1 then g.set(px, py, o.ramp or BRASS, light(-s * q, c * q, math.sqrt(1 - q * q)) + (o.k or 0) + (floor(t * 9) % 4 == 3 and 0.12 or 0)) end
    end
  end end
  return x + c * len, y + s * len
end
local function mouth(g, x, y, ang, r, sq, lit)
  g.part()
  local c, s, ra = cos(ang), sin(ang), max(1.6, r * sq)
  for py = floor(y - r - 1), math.ceil(y + r + 1) do for px = floor(x - r - 1), math.ceil(x + r + 1) do
    local dx, dy = px + 0.5 - x, py + 0.5 - y
    local a, b = (dx * c + dy * s) / ra, (-dx * s + dy * c) / r
    if a * a + b * b < 1 then
      local inner = ((dx * c + dy * s) / max(0.7, ra - 1.3)) ^ 2 + (b * r / (r - 1.6)) ^ 2
      if inner >= 1 then g.set(px, py, BRASS, 0.86 - 0.2 * dy / r)
      elseif lit then g.set(px, py, FIRE, 0.95 - inner * 0.6 + (lit - 1) * 0.5)
      else g.set(px, py, IRON, inner > 0.6 and 0.24 or 0.04) end
    end
  end end
end

local function brass(seed)
  return function(s, q, x, y)
    if q > 0.1 and hash(floor(s * 9), seed) > 0.8 then return VERD, -0.04 end
    return BRASS, floor(s * 12) % 5 == 4 and 0.16 or 0.02
  end
end

local function hammer(g, x, y, ang)
  local c, s = cos(ang), sin(ang)
  g.limb { x0 = x - c * 7, y0 = y - s * 7, x1 = x + c * 17, y1 = y + s * 17, r = 1.5, ramp = WOOD, k = 0.06 }
  local hx, hy = x + c * 17, y + s * 17
  g.limb { x0 = hx - s * 7, y0 = hy + c * 7, x1 = hx + s * 7, y1 = hy - c * 7, r = 5, butt = true, mat = function(t, q)
    if t < 0.13 or t > 0.87 then return K.MARBLE, -0.04 end
    if abs(t - 0.5) < 0.12 then return BRASS, 0.04 end
    return IRON, 0.26
  end }
  return hx, hy
end
-- Mestolo col metallo che trema dentro.
local function ladle(g, x, y, ang, full, f)
  local c, s = cos(ang), sin(ang)
  g.limb { x0 = x - c * 4, y0 = y - s * 4, x1 = x + c * 14, y1 = y + s * 14, r = 1.2, ramp = IRON, k = 0.28 }
  local cx, cy = x + c * 16, y + s * 16
  g.ball { cx = cx, cy = cy + 1, rx = 5.6, ry = 4.6, ramp = IRON, k = 0.14 }
  g.part() for i = -5, 4 do g.set(cx + i, cy - 1, IRON, 0.8) end
  if full then
    for i = -4, 3 do g.px(cx + i, cy - 1, i % 3 == f % 3 and "#fffbe0" or "#ffe27a") g.px(cx + i, cy, "#ffb040") end
    g.haze(cx, cy - 2, 9, 7, "#ffb04060", 0.8)
  end
  return cx, cy
end
local function bucket(g, x, y, tilt, water)
  g.lathe { cx = function(t) return x + tilt * (1 - t) end, y0 = y, y1 = y + 9, w = curve { { 0, 5.6 }, { 1, 4.2 } }, mat = function(u, t) if t < 0.14 or abs(t - 0.6) < 0.08 then return BRASS, 0 end return WOOD, floor(u * 5) % 2 == 0 and -0.1 or 0.06 end }
  if water then g.part() for i = -4, 3 do g.px(x + tilt + i, y, i % 3 == 0 and "#c9f0dc" or "#4aa3b4") end end
end
local function gear(g, x, y, r, a, k)
  g.part()
  for py = floor(y - r - 1), math.ceil(y + r + 1) do for px = floor(x - r - 1), math.ceil(x + r + 1) do
    local dx, dy = px + 0.5 - x, py + 0.5 - y
    local d = math.sqrt(dx * dx + dy * dy)
    local tooth = floor((math.atan(dy, dx) + a) / (PI / 4) + 16) % 2 == 0
    if d < (tooth and r or r - 1.4) and d > r * 0.26 then g.set(px, py, BRASS, 0.52 - 0.28 * (dx + dy) / r / 1.4 + (k or 0)) end
  end end
end

-- ─── Il fabbro ───────────────────────────────────────────────────────────

-- P: dy (abbassato), lean, hx/hy (testa), step (0–7 nel passo), lift (piede alzato {sinistro, destro}), rh/lh (mani),
-- hammer/ladle (angolo), full, bucket {x, y, tilt}, bell (angolo), open (quanto è aperta), lit, glow, f, tired, back (martello dietro).
local function smith(g, form, P)
  local f, dy, lean = P.f or 0, P.dy or 0, P.lean or 0
  local glow = P.glow or 0
  local rh, lh = P.rh or { -19, -16 }, P.lh or { 18, -15 }
  if P.hammer and P.back then hammer(g, rh[1], rh[2] + dy, P.hammer) end
  -- Gambe: pesanti, stivali di cuoio con la punta di ferro.
  for _, s in ipairs { 1, -1 } do
    local up, sx = 0, 0
    if P.step then
      local a = P.step / 8 * 2 * PI + (s > 0 and PI or 0)
      up, sx = max(0, sin(a)) * 4, cos(a) * 1.6
    end
    if P.lift then up = up + (s < 0 and P.lift[1] or P.lift[2]) end
    local r = (form == 3 or (form == 2 and s < 0)) and BRASS or ASH
    g.limb { x0 = s * 6 + lean * 0.4, y0 = -20 + dy, x1 = s * 8 + sx * 0.5 + (up > 2 and s or 0), y1 = -10 - up + dy * 0.4, r0 = 5.4, r1 = 4.4, ramp = r, k = s > 0 and -0.12 or -0.04 }
    g.limb { x0 = s * 8 + sx * 0.5, y0 = -9 - up + dy * 0.3, x1 = s * 8.4 + sx, y1 = -3.4 - up, r0 = 4.2, r1 = 4, ramp = form == 3 and BRASS or LEATHER, k = (s > 0 and 0 or 0.1) - (form == 3 and 0.1 or 0) }
    g.limb { x0 = s * 7.6 + sx, y0 = -2.6 - up, x1 = s * 10.2 + sx, y1 = -2.2 - up, r = 3, ramp = LEATHER, k = 0.02, same = true }
    g.px(s * 11 + sx, -3 - up, "#a0b8c0", true) g.px(s * 10 + sx, -2 - up, "#647690", true)
  end
  -- Tronco: camicia di cenere, poi ottone che sale.
  g.lathe { cx = function(t) return lean * (1 - t * 0.7) end, y0 = -42 + dy, y1 = -15 + dy * 0.8, w = curve { { 0, 7 }, { 0.16, 13.6 }, { 0.55, 13 }, { 1, 11 } }, yaw = 0, mat = function(u, t, x, y)
    local metal = form == 3 or (form == 2 and u < 0.25 - t * 0.9)
    if metal then
      if form == 3 and glow > 0 and abs(sin(u * 3.1 + t * 7) + sin(t * 11 - u * 5)) < 0.16 + glow * 0.1 then return FIRE, 0.3 + glow * 0.2 end
      if hash(floor(u * 5), floor(t * 7), 3) > 0.86 then return VERD, -0.06 end
      return BRASS, (floor(t * 24) % 7 == 0 and 0.18 or 0) - 0.04
    end
    if form == 2 and u < 0.36 - t * 0.9 then return FIRE, 0.2 end
    return ASH, F.folds(u, t, 6, 0.22) - 0.04
  end }
  -- Grembiule di cuoio bruciato, a brandelli nell'ultima forma.
  g.lathe { cx = lean * 0.7, y0 = -35 + dy, y1 = -6 + dy * 0.5, w = curve { { 0, 6 }, { 0.22, 8 }, { 0.5, 11.6 }, { 1, 11 } }, mat = function(u, t, x, y)
    local tail = form == 3 and 0.5 or (form == 2 and 0.78 or 0.93)
    if form == 3 and abs(u) > 0.62 - t * 0.5 + 0.1 * hash(floor(t * 9), 2) then return nil end
    if t > tail and hash(floor((u + 4) * 3.4), form) < (t - tail) / (1.02 - tail) * 1.1 then return nil end
    if t > tail - 0.05 and form > 1 and hash(x, y, 5) > 0.7 then return FIRE, 0.1 end
    if abs(u) > 1.12 then return LEATHER, 0.26 end
    if t > 0.5 and t < 0.57 then return LEATHER, -0.2 end
    if hash(x // 2, y // 2, 9) > 0.93 then return LEATHER, -0.28 end
    return LEATHER, F.folds(u, t, 3, 0.16) + 0.06
  end }
  for _, s in ipairs { -1, 1 } do g.limb { x0 = lean * 0.7 + s * 5, y0 = -34 + dy, x1 = lean + s * 7.4, y1 = -41 + dy, r = 1.2, ramp = LEATHER, k = 0.16 } end
  -- Cintura: fibbia, tenaglie e uno stampino.
  local by = floor(-20 + dy * 0.8)
  g.part() for x = -11, 10 do g.set(x + lean * 0.5, by, LEATHER, 0.3 - abs(x) * 0.012) g.set(x + lean * 0.5, by + 1, LEATHER, 0.16) end
  g.plate(-2 + lean * 0.5, by - 1, 4, 4, BRASS, 0.66)
  g.line(7 + lean * 0.5, by + 2, 6 + lean * 0.5, by + 9, "#647690") g.line(9 + lean * 0.5, by + 2, 9 + lean * 0.5, by + 8, "#3e4a68")
  -- Testa: cappuccio di cuoio e maschera da fonditore; nell'ultima forma mezza maschera e il volto.
  local hx, hy = lean + (P.hx or 0), -48 + dy + (P.hy or 0)
  g.ball { cx = hx, cy = hy + 3.4, rx = 9.6, ry = 6, ramp = LEATHER, k = -0.06 }
  g.ball { cx = hx, cy = hy - 0.6, rx = 8.2, ry = 8.4, ramp = LEATHER, k = 0.04 }
  if form == 3 then
    F.head(g, { x = hx + 0.5, y = hy + 1, r = 6, ry = 7, yaw = 0, ramp = SKIN, k = -0.04, eyes = "none", sunk = 0.2 })
    -- Barba di cenere sotto la maschera rotta.
    g.lathe { cx = hx + 0.5, y0 = hy + 4, y1 = hy + 12, w = curve { { 0, 5.4 }, { 0.4, 5 }, { 1, 1.6 } }, mat = function(u, t) return ASH, 0.24 - 0.3 * max(0, sin(u * 7 + t * 3)) ^ 2 end }
  end
  g.ball { cx = hx + 0.5, cy = hy + 1, rx = 6.4, ry = 7.6, mat = function(u, v, x, y)
    if form == 3 and x > hx + 0.6 * sin(y * 1.9) then return nil end
    if v > 0.35 and floor(x) % 2 == 0 and v < 0.8 then return IRON, -0.2 end
    if abs(v + 0.62) < 0.1 then return BRASS, 0 end
    return IRON, 0.22
  end }
  local ex, ey = floor(hx), floor(hy)
  local hot = form >= 2 or glow > 0.4
  local e1, e2 = hot and "#fffbe0" or "#ffb040", hot and "#ffb040" or "#c0402c"
  if P.tired then e1, e2 = "#c0402c", "#7a1c2c" end
  g.px(ex - 4, ey, "#05060e") g.px(ex + 4, ey, "#05060e")
  for _, d in ipairs { -3, -2, 2, 3 } do
    if form == 3 and d > 0 then
      g.px(ex + d, ey, d == 2 and "#0c0f1e" or "#74424c") g.px(ex + 2, ey, P.tired and "#74424c" or "#ffe27a") g.px(ex + d, ey - 1, "#74424c") g.px(ex + d, ey - 2, "#928c8c")
    else g.px(ex + d, ey - 1, "#05060e") g.px(ex + d, ey, (d == -2 or d == 2) and e1 or e2) g.px(ex + d, ey + 1, "#171c32") end
  end
  if form == 2 then
    for _, q in ipairs { { 1, -7 }, { 2, -6 }, { 1, -5 }, { 0, -4 }, { 1, -3 }, { 1, -2 }, { 0, -1 }, { -1, 1 }, { 0, 2 }, { 1, 3 }, { 0, 4 }, { -1, 5 }, { 3, -4 }, { 4, -3 }, { -2, 4 }, { -3, 5 } } do g.px(ex + q[1], ey + q[2], (q[2] + f) % 3 == 0 and "#fffbe0" or "#ffb040") end
    g.haze(ex + 0.5, ey, 9, 9, "#f0783050", 0.3)
  end
  -- Spalle e braccia: a sinistra dello schermo l'ottone, a destra il braccio di carne col guanto.
  local ls, rs = { lean + 12, -36 + dy }, { lean - 12.5, -36 + dy }
  if P.ladle and P.ladleBack then ladle(g, lh[1], lh[2] + dy, P.ladle, P.full, f) end
  F.arm(g, { x0 = ls[1], y0 = ls[2], x1 = lh[1], y1 = lh[2] + dy, r = 4.6, r1 = 3.4, ramp = form == 3 and BRASS or ASH, bend = P.lb or 3.4, bendy = 1.5, k = -0.1 })
  if form < 3 then g.limb { x0 = lerp(ls[1], lh[1], 0.62) + 1.2, y0 = lerp(ls[2], lh[2] + dy, 0.62) + 0.8, x1 = lh[1], y1 = lh[2] + dy, r0 = 3.2, r1 = 2.8, ramp = SKIN, k = -0.12 } end
  if P.bucket then bucket(g, P.bucket[1], P.bucket[2] + dy, P.bucket[3] or 0, P.bucket[4]) end
  if P.ladle and not P.ladleBack then ladle(g, lh[1], lh[2] + dy, P.ladle, P.full, f) end
  g.ball { cx = lh[1], cy = lh[2] + dy + 0.6, rx = 3.7, ry = 3.4, ramp = form == 3 and SKIN or LEATHER, k = 0.12 }
  if form == 3 and P.bell then
    -- Il braccio è una tromba: canna, due giri e la campana.
    local a, op = P.bell, P.open or 0
    local x0, y0 = rs[1] - 1, rs[2] + 3
    g.limb { x0 = rs[1], y0 = rs[2], x1 = x0 + cos(a) * 9, y1 = y0 + sin(a) * 9, r0 = 5.6, r1 = 3.6, mat = brass(4) }
    for q = -1, 1 do g.limb { x0 = x0 + cos(a) * 6 - sin(a) * q * 2.4, y0 = y0 + sin(a) * 6 + cos(a) * q * 2.4, x1 = x0 + cos(a) * 6 - sin(a) * q * 2.4 + sin(a) * 5, y1 = y0 + sin(a) * 6 + cos(a) * q * 2.4 - cos(a) * 5, r = 1.1, ramp = GOLD, k = 0.04 } end
    local mx, my = cone(g, x0 + cos(a) * 7, y0 + sin(a) * 7, a, 15 + op, 3.4, 9.6 + op, { k = 0.04 })
    mouth(g, mx, my, a, 9.8 + op, 0.34 + 0.3 * abs(sin(a)), P.lit)
    if P.lit then local rr = min(15 + op, 43 + mx) g.haze(mx, my, rr, rr * 0.95, "#ffb04060", 0.8) end
  else
    F.arm(g, { x0 = rs[1], y0 = rs[2], x1 = rh[1], y1 = rh[2] + dy, r = 4.4, r1 = 3.8, ramp = BRASS, bend = P.rb or -3.6, bendy = 1.5, k = 0.02 })
    local ex2, ey2 = (rs[1] + rh[1]) / 2 + (P.rb or -3.6), (rs[2] + rh[2] + dy) / 2 + 1.5
    g.ball { cx = ex2, cy = ey2, rx = 3.4, ramp = GOLD, k = -0.06 } g.px(ex2 - 1, ey2 - 1, "#4a2e24")
    if P.hammer and not P.back then hammer(g, rh[1], rh[2] + dy, P.hammer) end
    g.ball { cx = rh[1], cy = rh[2] + dy, rx = 3.8, ry = 3.4, ramp = BRASS, k = 0.12 }
  end
  -- Spallaccio: un bordo in fase 1, una lastra con la ruota dentata dalla seconda.
  g.ball { cx = rs[1] + 0.5, cy = rs[2] - 1.5, rx = form == 1 and 5 or 6.6, ry = form == 1 and 4.4 or 5.8, ramp = BRASS, k = 0.06 }
  if form > 1 then gear(g, rs[1], rs[2] - 1.6, 4, f * (P.spin or 0.1), 0.12) end
  if form == 3 then g.ball { cx = ls[1], cy = ls[2] - 1, rx = 5.6, ry = 4.8, ramp = BRASS, k = -0.06 } end
  -- Gocce di metallo che colano (in volo e a terra).
  if form > 1 then for i = 0, form - 1 do
    local q = (f * 2 + i * 7) % 16
    g.fxp(-12 + i * 13 + lean, -28 + q, "#ffb040") g.fxp(-12 + i * 13 + lean, -29 + q, "#c0402c")
  end end
end

-- ─── Pose ────────────────────────────────────────────────────────────────

local function E(k) return K.smooth(0, 1, k) end
-- Mano da un punto all'altro.
local function at(a, b, k) return { lerp(a[1], b[1], k), lerp(a[2], b[2], k) } end

local function sparks(g, x, y, i, n, r)
  for s = 0, n - 1 do
    local a, d = s / n * 2 * PI + hash(s, 2), (2 + i * (r or 3.4)) * (0.6 + 0.5 * hash(s, 5))
    local px, py = x + cos(a) * d, y + sin(a) * d * 0.8
    g.fxp(px, py, i < 2 and "#fffbe0" or "#ffb040") g.fxp(px - cos(a), py - sin(a), "#f07830")
  end
end
local function dust(g, x, i) for s = -1, 1, 2 do g.haze(x + s * (5 + i * 3), -2 - i, 4 - i * 0.6, 2.4 - i * 0.3, "#69666cb0", 1) end end

local function rest(form, f)
  local b = sin(f / 8 * 2 * PI)
  local P = { f = f, dy = b > 0.3 and 1 or 0, hy = b > 0.8 and 1 or 0 }
  if form < 3 then P.rh, P.hammer = { -19, -19 }, PI * 0.5 + 0.12 P.lh = { 18, -15 } if form == 2 then P.bucket = { 19, -13, 0, true } end
  else P.bell, P.lh, P.glow = PI * 0.62, { 18, -15 }, 0.4 + 0.3 * b end
  return P
end

local G = {}
function G.idle(g, form, i) smith(g, form, rest(form, i)) end
function G.walk(g, form, i)
  local P = rest(form, i)
  local a = i / 8 * 2 * PI
  P.step, P.dy, P.lean = i, abs(cos(a)) > 0.7 and 1 or 0, sin(a) * 1.4
  if form < 3 then P.rh = { -19 + cos(a) * 1.5, -20 + sin(a) } end
  P.lh = { 18 + cos(a), -15 - cos(a) * 2 }
  if P.bucket then P.bucket = { P.lh[1] + 1, P.lh[2] + 2, sin(a), true } end
  smith(g, form, P)
  -- Impronta: polvere quando il piede batte; calda nell'ultima forma.
  if i % 4 == 1 then local x = i == 1 and 8 or -8 g.haze(x, -1, 5, 1.6, form == 3 and "#f0783090" or "#69666c90", 1) end
end
function G.spent(g, form, i)
  local b = floor(sin(i / 6 * 2 * PI) * 1.2 + 0.5)
  local P = { f = i, dy = 5 + b, hy = 5, hx = -1, tired = true, lh = { 13, -9 } }
  if form < 3 then P.rh, P.hammer = { -17, -21 }, PI * 0.5 + 0.35 if form == 1 then P.rh, P.hammer = { -14, -38 }, PI + 0.12 end
  else P.bell, P.glow = PI * 0.56, 0.1 end
  smith(g, form, P)
  for s = 0, 2 do g.haze(-4 + s * 5, -58 - ((i * 2 + s * 4) % 11), 3, 2, "#a0b8c090", 0.9) end
end
-- Semina: alza il tallone, indica dove sei, pesta.
function G.semina(g, form, act, i, k)
  local P = rest(form, i)
  if not act then P.lift, P.lh, P.lean, P.hy = { 0, E(k) * 8 }, at({ 18, -15 }, { 27, -26 }, E(k)), -2 * E(k), 0
  else P.lift, P.dy, P.lh = { 0, 0 }, i < 2 and 3 or 2, { 27, -22 } dust(g, 9, i) end
  P.lb = 1
  if P.bucket then P.bucket = { 14, -18, 0, true } end
  smith(g, form, P)
  if act then for s = 0, 5 do g.fxp(9 + (s - 2.5) * (3 + i * 2), -1 - (s % 3) * (2 - i * 0.4), i < 2 and "#ffe27a" or "#f07830") end end
end
-- Martellata: due mani sopra la testa, poi giù dalla parte dell'incudine.
function G.martello(g, form, act, i, k)
  local P = rest(form, i)
  P.bucket = nil
  if not act then
    local q = E(k)
    P.rh, P.lh = at({ -19, -15 }, { -7, -56 }, q), at({ 18, -15 }, { 3, -55 }, q)
    P.hammer, P.back, P.dy, P.lean, P.hy = lerp(PI * 0.5, -0.7, q), q > 0.5, floor(-2 * q), 3 * q, 0
    P.hammer = q > 0.5 and lerp(-PI * 0.75, -0.5, (q - 0.5) * 2) or lerp(PI * 0.62, PI * 1.1, q * 2)
    P.rb, P.lb, P.glow = -5, 5, q
  else
    P.rh, P.lh, P.hammer = { -14, -32 + (i == 1 and -2 or 0) }, { -6, -28 }, PI + 0.16 + (i == 1 and 0.16 or 0)
    P.dy, P.lean, P.lb, P.rb, P.hy = 3, -5, -2, -3, 1
    if form > 1 then P.rh, P.lh, P.hammer = { -14, -18 }, { -7, -17 }, PI * 0.72 end
  end
  smith(g, form, P)
  if act then if form == 1 then sparks(g, -28, -33, i, 12) else sparks(g, -27, -3, i, 12) dust(g, -26, i) end end
end
-- Colata: affonda il mestolo di lato e lo rovescia in avanti.
function G.mestolo(g, form, act, i, k)
  local P = rest(form, i)
  P.hammer = PI * 0.5 + 0.12
  P.bucket = nil
  if not act then
    local q = E(k)
    if k < 0.5 then P.lh, P.ladle, P.lean = { 22, -24 + sin(k * 2 * PI) * 4 }, 0.5, 3 else P.lh, P.ladle, P.lean, P.full = { 20, -36 - q * 6 }, -0.5, 1, true end
  else P.lh, P.ladle, P.lean, P.full, P.dy = { 21, -24 }, 0.7 + i * 0.12, 3, i < 2, 1 end
  P.lb = 2
  smith(g, form, P)
  if act then for s = 0, 7 do g.fxp(34 - s * 0.6 + hash(s, i) * 3, -13 + s * 1.7 + i, s % 3 == 0 and "#fffbe0" or (s % 2 == 0 and "#ffb040" or "#f07830")) end end
end
-- Ingranaggi: si strappa le ruote dal petto e le lancia in aria.
function G.ingranaggi(g, form, act, i, k)
  local P = rest(form, i)
  P.bucket, P.spin = nil, 0.8
  if not act then P.lh, P.lb, P.dy = at({ 18, -15 }, { 3, -29 }, E(min(1, k * 1.6))), 6, floor(2 * k) P.glow = k
  else P.lh, P.lb, P.dy, P.hy, P.glow = { 17, -54 + i }, 3, -1, -1, 1 end
  smith(g, form, P)
  if not act then for s = 0, floor(k * 3) do gear(g, 1 + s * 4, -27 - s * 3, 3.4, i * 0.5 + s, 0.1) end
  else for s = 0, 5 do local a = -PI * 0.5 + (s - 2.5) * 0.5 gear(g, 10 + cos(a) * (10 + i * 4), -50 + sin(a) * (4 + i * 4), 3.6, i * 0.6 + s, 0.1) end end
end
-- Tempra: solleva il secchio e lo rovescia in aria; ricade in vapore.
function G.tempra(g, form, act, i, k)
  local P = rest(form, i)
  if not act then local q = E(k) P.lh = at({ 18, -15 }, { 14, -52 }, q) P.bucket = { P.lh[1] - 2, P.lh[2] - 9 * q + 2, 0, true } P.dy = floor(-q * 1.5)
  else P.lh, P.bucket, P.hy = { 15, -50 }, { 12, -60, -4 - i, false }, -1 end
  P.lb = 4
  smith(g, form, P)
  if act then
    for s = 0, 15 do local a = PI + s / 15 * PI g.fxp(cos(a) * (9 + i * 6) + 4, -60 + sin(a) * (6 - i) + i * i * 2 + hash(s, 1) * 5, s % 3 == 0 and "#f6fbe6" or "#4aa3b4") end
    for s = 0, 3 do g.haze(-15 + s * 10, -40 - ((i * 3 + s * 5) % 14), 5, 3.4, "#b4bcd0a0", 0.9) end
  end
end
-- Colata viva: piegato in avanti, il metallo gli cola dalle spalle.
function G.scatto(g, form, act, i, k)
  local P = rest(form, i)
  local q = act and 1 or E(k)
  P.dy, P.hy, P.hx, P.glow, P.bell, P.lh = floor(6 * q), 3, 0, 0.4 + q, PI * (0.62 + 0.14 * q), at({ 18, -15 }, { 20, -22 }, q)
  if act then P.step, P.lean = i * 2, (i % 2 == 0 and 1 or -1) end
  smith(g, form, P)
  for s = 0, floor(q * 9) do local x = -14 + s * 3.2 g.fxp(x, -34 + ((i * 3 + s * 5) % 22), "#ffe27a") g.fxp(x, -36 + ((i * 3 + s * 5) % 22), "#f07830") end
  if act then for s = 0, 4 do g.haze(-12 + s * 6, -2, 4, 2, "#f0783080", 0.9) end end
end
-- Maglio: la campana alta come un maglio, poi a terra.
function G.maglio(g, form, act, i, k)
  local P = rest(form, i)
  if not act then local q = E(k) P.bell, P.open, P.lean, P.dy, P.lh, P.glow = lerp(PI * 0.62, PI * 1.42, q), 3 * q, 3 * q, floor(q > 0.7 and -3 or 2 * q), { 18, -20 }, q
  else P.bell, P.open, P.lean, P.dy, P.lh, P.hy = PI * 0.56, 3, -3, 5, { 19, -26 }, 2 end
  smith(g, form, P)
  if act then sparks(g, -17, -3, i, 14) dust(g, -14, i) end
end
-- Ultima fusione: piantato a terra, soffia nel braccio; la campana si accende.
function G.soffia(g, form, act, i, k)
  local P = rest(form, i)
  local q = act and 1 or E(k)
  P.bell, P.open, P.dy, P.lh, P.lb, P.hy, P.hx = lerp(PI * 0.62, PI * 1.12, q), 2 * q + (act and i % 2 or 0), floor(3 * q), at({ 18, -15 }, { -2, -36 }, q), 7, floor(-q), -2 * q
  P.lit, P.glow = q > 0.4 and (act and 1.2 or q) or nil, q
  smith(g, form, P)
  if act then for s = 0, 2 do local r = 6 + ((i * 3 + s * 6) % 16) for a = -4, 4 do g.fxp(-37 - cos(a * 0.16) * r * 0.4, -44 + a * r * 0.13, s == 0 and "#ffe27a" or "#ffb04090") end end end
end

-- ─── Animazioni ──────────────────────────────────────────────────────────

local function canvas() return F.cell(FW, FH, { foot = 4, amp = 0.55 }) end
local ANIMS = {}
local function add(name, ms, n, fn)
  local fr = {}
  for i = 0, n - 1 do local g = canvas() fn(g, i, n > 1 and i / (n - 1) or 1) fr[#fr + 1] = g.image() end
  ANIMS[#ANIMS + 1] = { name = name, ms = ms, frames = fr }
end
local GEST = { { "semina", "martello", "mestolo" }, { "semina", "martello", "mestolo", "ingranaggi", "tempra" }, { "ingranaggi", "scatto", "maglio", "soffia" } }
local MS = { semina = 110, martello = 115, mestolo = 110, ingranaggi = 80, tempra = 105, scatto = 90, maglio = 115, soffia = 125 }
for form = 1, 3 do
  add("f" .. form .. "_idle", 130, 8, function(g, i) G.idle(g, form, i) end)
  add("f" .. form .. "_walk", form == 3 and 85 or 105, 8, function(g, i) G.walk(g, form, i) end)
  add("f" .. form .. "_spent", 140, 6, function(g, i) G.spent(g, form, i) end)
  for _, gs in ipairs(GEST[form]) do
    add("f" .. form .. "_cast_" .. gs, MS[gs], 6, function(g, i, k) G[gs](g, form, false, i, k) end)
    add("f" .. form .. "_act_" .. gs, 75, 4, function(g, i, k) G[gs](g, form, true, i, k) end)
  end
end
-- trans1 (150 tick): tira il martello, la spalla nel crogiolo, il metallo addosso, si rialza con la maschera crepata.
add("trans1", 156, 16, function(g, i)
  if i < 5 then local s = i % 2 == 0 and 1 or -1 smith(g, 1, { f = i, dy = 2, lean = 4 + s, rh = { -12, -33 }, lh = { -4, -29 }, lb = -2, hammer = PI + 0.16 }) if s > 0 then sparks(g, -28, -34, 0, 4) end
  elseif i < 8 then local k = (i - 5) / 2 smith(g, 1, { f = i, dy = 2, lean = 5 + 5 * k, hx = 1, rh = { -10, -40 + k * 14 }, hammer = -PI * 0.6 + k, back = true, lh = { 26, -28 } }) sparks(g, 32, -24, i - 5, 14)
  elseif i < 12 then local k = (i - 8) / 3 smith(g, k > 0.4 and 2 or 1, { f = i, dy = 9 - k * 3, hy = 6, lh = { 10, -10 }, rh = { -14, -9 }, glow = 1 }) for s = 0, 26 do local x, y = -20 + hash(s, 1) * 40, -44 + hash(s, 2) * 42 + i g.fxp(x, y, s % 3 == 0 and "#fffbe0" or "#ffb040") g.fxp(x, y - 1, "#f07830") end g.haze(0, -24, 26, 28, "#ffb04070", 0.9)
  else local k = (i - 12) / 3 local P = rest(2, i) P.dy = floor(6 - 6 * k) P.hy = floor(4 - 5 * k) P.rh = at({ -14, -9 }, { -19, -15 }, k) if k < 0.5 then P.hammer = nil P.bucket = nil end smith(g, 2, P) g.haze(0, -48, 12 - k * 3, 11 - k * 3, "#ffe27a70", 0.9) end
end)
-- trans2 (120 tick): il martello si scioglie, l'ottone sale da terra, il braccio si apre in campana.
add("trans2", 143, 14, function(g, i)
  if i < 5 then
    local P = rest(2, i) P.bucket = nil P.rh, P.lh, P.lb, P.hy = { -12, -26 }, { 8, -24 }, 5, 3 P.hammer = i < 3 and PI * 0.72 or nil
    smith(g, 2, P)
    for s = 0, 4 + i * 5 do g.fxp(-26 + hash(s, 1) * 18, -20 + ((i * 5 + hash(s, 2) * 20) % 20), s % 3 == 0 and "#ffe27a" or "#f07830") end
  else
    local k = (i - 5) / 8
    local P = rest(k > 0.35 and 3 or 2, i) P.bucket, P.hammer = nil, nil P.dy = floor(4 - 4 * k) P.hy = k < 0.7 and 3 or -1 P.glow = 1.4 - k P.lh = { 20 + k * 3, -28 }
    if k > 0.35 then P.bell, P.open, P.lit = lerp(PI * 0.62, PI * 1.3, min(1, k * 1.2)), 4 * sin(k * PI), 1.3 - k * 0.6 end
    smith(g, k > 0.35 and 3 or 2, P)
    -- Il metallo che risale: fili lucenti dai piedi alle spalle.
    for s = -3, 3 do for q = 0, 5 do local y = -q * 4 - k * 34 + (s % 2) * 3 if y > -44 then g.fxp(s * 4 + sin(y * 0.3) * 1.5, y, q < 2 and "#fffbe0" or "#ffb040") end end end
    g.haze(0, -8 - k * 30, 22, 9, "#ffb04070", 0.9)
  end
end)
-- death: 0–3 lascia cadere le mani, 4–11 cammina (in ciclo), 12–19 entra nello stampo e diventa luce.
add("death", 100, 20, function(g, i)
  if i < 4 then local P = rest(3, i) P.dy, P.hy, P.lh, P.glow, P.tired = i, i, { 17, -13 }, 0.3 - i * 0.06, true P.bell = PI * (0.62 - i * 0.03) smith(g, 3, P)
  elseif i < 12 then local s = i - 4 local a = s / 8 * 2 * PI smith(g, 3, { f = 0, step = s, dy = abs(cos(a)) > 0.7 and 2 or 1, lean = sin(a), hy = 2, tired = true, bell = PI * 0.53, lh = { 16, -13 }, glow = 0.1 })
  else local k = (i - 12) / 7 smith(g, 3, { f = 0, dy = -2, tired = true, bell = PI * 0.5, lh = { 15, -14 }, glow = 0.6 + k }) end
end)
-- Gli ultimi otto: la figura sbiadisce in luce dorata dal basso.
do
  local d = ANIMS[#ANIMS].frames
  local pc = app.pixelColor
  for i = 13, 20 do
    local k = (i - 12) / 8
    for y = 0, FH - 1 do for x = 0, FW - 1 do
      local c = d[i]:getPixel(x, y)
      if pc.rgbaA(c) > 0 then
        local m = max(0, min(1, k * 2.2 - (FH - y) / FH))
        if hash(x, y, 4) < k * 1.9 - 0.9 then d[i]:drawPixel(x, y, 0)
        elseif m > 0 then
          local t = K.shade(GOLD, 0.62 + 0.3 * pc.rgbaG(c) / 255, x, y, 0.4)
          local function mx(a, b) return floor(a + (b - a) * m + 0.5) end
          d[i]:drawPixel(x, y, pc.rgba(mx(pc.rgbaR(c), t[1]), mx(pc.rgbaG(c), t[2]), mx(pc.rgbaB(c), t[3]), 255))
        end
      end
    end end
  end
end

-- ─── Uscita del boss ─────────────────────────────────────────────────────

local cols = 0
for _, a in ipairs(ANIMS) do cols = max(cols, #a.frames) end
local sheet = Image(FW * cols, FH * #ANIMS, ColorMode.RGB)
local spr = Sprite(FW, FH, ColorMode.RGB)
local parts = {}
app.transaction(function()
  local n = 0
  for row, a in ipairs(ANIMS) do
    for k, img in ipairs(a.frames) do
      sheet:drawImage(img, Point((k - 1) * FW, (row - 1) * FH))
      n = n + 1
      if n > 1 then spr:newEmptyFrame() end
      spr:newCel(spr.layers[1], spr.frames[n], img, Point(0, 0))
      spr.frames[n].duration = a.ms / 1000
    end
    spr:newTag(n - #a.frames + 1, n).name = a.name
    parts[#parts + 1] = string.format('"%s":{"row":%d,"n":%d,"ms":%d}', a.name, row - 1, #a.frames, a.ms)
  end
  spr.layers[1].name = "ottonaio"
end)
spr:saveAs(ROOT .. "art/aseprite/bosses/ottonaio_gd.aseprite")
spr:close()
sheet:saveAs(ANIM .. "boss2_ottonaio.png")
local out = io.open(ANIM .. "boss2_ottonaio.json", "w")
out:write(string.format('{"w":%d,"h":%d,"foot":%d,"anims":{%s}}\n', FW, FH, FH - 4, table.concat(parts, ",")))
out:close()
return #ANIMS .. " animazioni dell'Ottonaio"
