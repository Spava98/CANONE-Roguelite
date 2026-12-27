-- Il Trombettiere (docs/plan/boss-redesign.md §10), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Araldo di tre quarti verso destra (la vista lo specchia), alto 48 in celle 104×100: x = 0 al centro, y = 0 i piedi, y negativa
-- in su, 26 px sotto i piedi per la tromba puntata in basso. Due forme: 1 dritto con la tromba tesa, 2 curvo con la tromba piegata.
-- I gesti che mirano hanno sette versi (_0 su … _3 di lato … _6 giù, uno ogni 30°): la campana sta sulla linea del getto.
-- La campana del verso d è in BELL(d), le stesse misure di trombettiere_view.gd.
-- Esce: art/aseprite/bosses/trombettiere_gd.aseprite, godot/assets/anim/mini_trombettiere.png + .json. Stanza: trombettiere_room.lua.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, curve, lerp, light = K.hash, K.curve, K.lerp, K.light
local FW, FH, FOOT = 104, 100, 26
local BRASS, IRON, WINE, GOLD, SKIN, IVORY, MARBLE = K.BRASS, K.BLACK, K.WINE, K.GOLD, K.SKIN, K.IVORY, K.MARBLE

local function BELL(d)
  local a = (d - 3) * PI / 6
  return { 30 * cos(a) + 9 * abs(sin(a)) ^ 6, -9 + (a < 0 and 48 or 28) * sin(a) }
end

-- ─── Tromba ──────────────────────────────────────────────────────────────

local function cone(g, x, y, ang, len, r0, r1)
  g.part()
  local c, s, m = cos(ang), sin(ang), max(r0, r1) + len + 2
  for py = floor(y - m), math.ceil(y + m) do for px = floor(x - m), math.ceil(x + m) do
    local dx, dy = px + 0.5 - x, py + 0.5 - y
    local a, b = dx * c + dy * s, -dx * s + dy * c
    if a >= 0 and a <= len then
      local q = b / (r0 + (r1 - r0) * (a / len) ^ 2.2)
      if abs(q) < 1 then g.set(px, py, BRASS, light(-s * q, c * q, math.sqrt(1 - q * q)) + 0.06) end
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
      local inner = ((dx * c + dy * s) / max(0.7, ra - 1.2)) ^ 2 + (b * r / (r - 1.4)) ^ 2
      if inner >= 1 then g.set(px, py, BRASS, 0.88 - 0.2 * dy / r)
      elseif lit then g.set(px, py, K.FIRE, 1 - inner * 0.5)
      else g.set(px, py, IRON, inner > 0.6 and 0.24 or 0.04) end
    end
  end end
end
-- La tromba da araldo dal bocchino (x0, y0) alla campana (x1, y1), col gonfaloncino appeso. bent: piega a gomito (px di lato).
local function horn(g, x0, y0, x1, y1, o)
  o = o or {}
  local dx, dy = x1 - x0, y1 - y0
  local L = max(1, math.sqrt(dx * dx + dy * dy))
  local ux, uy = dx / L, dy / L
  local bl = min(9, L * 0.34)
  local ex, ey = x1 - ux * bl, y1 - uy * bl
  local mat = function(s, q) return BRASS, (floor(s * L / 3) % 4 == 0 and 0.2 or 0.02) end
  local ang = math.atan(dy, dx)
  if not o.noflag and abs(ux) > 0.3 then
    -- Gonfaloncino: due punte, bordo d'oro, una nota cucita.
    local fx0, fy0 = x0 + dx * 0.36, y0 + dy * 0.36
    local w, h = 11 * abs(ux), 13
    local sg = ux > 0 and 1 or -1
    g.part()
    for i = 0, floor(w) do
      local top = fy0 + uy / abs(ux) * i + 1
      local tip = h - abs(i / w - 0.5) * -6 - 3
      for j = 0, floor(tip) do
        local wv = sin(j * 0.35 + (o.f or 0) * 0.8 + i * 0.2) * j * 0.09 + (o.blow or 0) * j * 0.3
        local edge = i == 0 or i == floor(w) or j > tip - 1.6
        local torn = o.bent and j > tip - 5 and hash(i // 2, 3) > 0.5
        if not torn then g.set(floor(fx0 + sg * i - wv), floor(top + j), edge and GOLD or WINE, edge and 0.56 or 0.42 + 0.14 * sin(i * 0.9 + j * 0.3)) end
        if i >= w * 0.4 and i < w * 0.4 + 2 and j > 2 and j < 9 then g.px(floor(fx0 + sg * i - wv), floor(top + j), "#dba441", true) end
      end
    end
  end
  if o.bent then
    local mx, my = x0 + dx * 0.5 - uy * o.bent, y0 + dy * 0.5 + ux * o.bent
    g.limb { x0 = x0, y0 = y0, x1 = mx, y1 = my, r = 1.5, mat = mat }
    g.limb { x0 = mx, y0 = my, x1 = ex, y1 = ey, r0 = 1.5, r1 = 1.9, mat = mat, same = true }
    -- Il gomito schiacciato: una piega scura e lo spacco che sbuffa.
    g.ball { cx = mx, cy = my, rx = 2.6, ry = 2.2, ramp = BRASS, k = -0.1 } g.px(mx, my, "#14121e") g.px(mx + 1, my + 1, "#14121e")
    ang = math.atan(y1 - my, x1 - mx)
    ex, ey = x1 - cos(ang) * bl, y1 - sin(ang) * bl
  else g.limb { x0 = x0, y0 = y0, x1 = ex, y1 = ey, r0 = 1.3, r1 = 1.9, mat = mat } end
  g.ball { cx = x0, cy = y0, rx = 1.9, ramp = MARBLE, k = 0.1 }
  g.ball { cx = lerp(x0, x1, 0.3), cy = lerp(y0, y1, 0.3) + (o.bent and ux * o.bent * 0.6 or 0), rx = 2.4, ry = 2.1, ramp = GOLD }
  local r = 7.4 + (o.open or 0)
  local mx, my = cone(g, ex, ey, ang, bl, 1.9, r)
  mouth(g, mx, my, ang, r, sin(ang) > 0 and 0.4 + 0.36 * sin(ang) or 0.36 + 0.1 * sin(ang) ^ 2, o.lit)
  return mx, my
end

-- ─── L'araldo ────────────────────────────────────────────────────────────

-- P: dy (abbassato), lean, chest 0–1 (quanto fiato ha), cheek, bell {x, y}, hold (0 niente tromba in bocca: {x0,y0}), hy, hx, step,
-- crouch, tired, eyes, f, sway (mantella), open, lit, sit.
local function herald(g, form, P)
  local f, dy, lean, ch = P.f or 0, P.dy or 0, P.lean or 0, P.chest or 0.6
  local hunch = form == 2 and 3 or 0
  dy = dy + hunch * 0.7
  local sx, sy = lean + (form == 2 and 2 or 0), -32 + dy
  local hipy = -16 + (P.sit and 11 or dy * 0.55)
  local behind = P.bell and P.bell[2] < -34
  -- Mantella chiara dietro le spalle.
  local sw = P.sway or 0
  g.lathe { cx = function(t) return sx - 2.5 - t * 3.5 + sw * t * t end, y0 = sy - 1, y1 = min(-2, hipy + 12), w = curve { { 0, 4.6 }, { 0.2, 6.4 }, { 1, 8 } }, yaw = 0.3, mat = function(u, t)
    if form == 2 and t > 0.62 and hash(floor((u + 4) * 3), 2) < (t - 0.62) * 2.6 then return nil end
    if t > 0.93 and form == 1 then return GOLD, -0.14 end
    return IVORY, F.folds(u, t, 7, 0.3) - 0.24
  end }
  -- Gambe: lunghissime, calze strette e stivaletti.
  for _, s in ipairs { -1, 1 } do
    local hx, fx, fy, kn = lean * 0.5 + s * 2.2, s * 3, -1, 0.8
    if P.step then local a = P.step / 8 * 2 * PI + (s > 0 and 0 or PI) fx, fy, kn = sin(a) * 5, -1 - max(0, cos(a)) * 4, 1.4 + max(0, cos(a)) * 1.4 end
    if P.crouch then fx, kn = s * (3 + P.crouch * 4), s > 0 and 2.5 or 0 end
    if P.sit then fx, fy, kn = s * 2 + 11, -1, 0 hx = s * 2 end
    local dv = s > 0 and 0 or -0.16
    local mx, my = (hx + fx) / 2 + kn, (hipy + fy) / 2 - (P.sit and 5 or 0)
    g.limb { x0 = hx, y0 = hipy, x1 = mx, y1 = my, r0 = 2.3, r1 = 1.7, ramp = IVORY, k = -0.22 + dv }
    g.limb { x0 = mx, y0 = my, x1 = fx, y1 = fy - 1.5, r0 = 1.7, r1 = 1.5, same = true, k = dv, mat = function(q) if q > 0.42 then return IRON, 0.2 end return IVORY, -0.24 end }
    g.limb { x0 = fx - 0.4, y0 = fy - 0.6, x1 = fx + 3, y1 = fy - 0.2, r = 1.6, ramp = IRON, k = 0.18 + dv }
    g.px(fx - 1, fy - 5, "#dba441", true)
  end
  -- Braccio dietro (regge la tromba più avanti).
  local x0, y0 = sx + 7 + (P.hx or 0), sy - 6 + (P.hy or 0)
  if P.mouth then x0, y0 = P.mouth[1], P.mouth[2] end
  local b = P.bell
  local function on(k) return { lerp(x0, b[1], k), lerp(y0, b[2], k) } end
  local far = P.far or (b and on(0.5)) or { sx + 5, sy + 15 }
  F.arm(g, { x0 = sx + 3, y0 = sy + 3, x1 = far[1], y1 = far[2], r = 2, r1 = 1.6, ramp = WINE, cuff = GOLD, hand = IVORY, hr = 1.8, bend = 1, bendy = 3, k = -0.3 })
  local ho = { f = f, bent = form == 2 and not P.straight and 9 or nil, open = P.open, lit = P.lit, blow = P.blow, noflag = P.sit }
  if behind and b then horn(g, x0, y0, b[1], b[2], ho) end
  -- Busto: vita da vespa e petto a botte che si gonfia col fiato.
  local cw = 5.2 + ch * 2
  local tors = function(u, t, x, y)
    if abs(u) < 0.13 then return GOLD, floor(t * 13) % 2 == 0 and 0.12 or -0.2 end
    if t < 0.72 and abs(u) < 0.72 and floor(t * 13) % 3 == 1 then return GOLD, -0.1 end
    if t > 0.8 and t < 0.9 then return IVORY, -0.06 end
    return WINE, -0.14 - F.folds(u, t, 5, 0.08)
  end
  g.lathe { cx = function(t) return sx * (1 - t) + lean * 0.5 * t + sin(min(1, t * 1.5) * PI) * ch end, y0 = sy, y1 = hipy + 1, w = curve { { 0, 4.4 }, { 0.14, 5.6 + ch * 1.6 }, { 0.42, cw }, { 0.74, 3.7 }, { 1, 4.6 } }, yaw = 0.42, mat = tors }
  -- Il petto: una botte tonda che sporge in avanti quanto fiato ha.
  g.ball { cx = sx + 1.4 + ch * 2.2, cy = sy + 7 + ch * 0.6, rx = 4.6 + ch * 3.4, ry = 5 + ch * 1.8, yaw = 0.42, mat = function(u, v)
    if abs(u) < 0.13 then return GOLD, floor(v * 6) % 2 == 0 and 0.12 or -0.2 end
    if abs(u) < 0.66 and floor((v + 1) * 6) % 3 == 1 then return GOLD, -0.08 end
    return WINE, -0.1
  end }
  -- Falde corte della giubba.
  g.lathe { cx = lean * 0.5 - 0.6, y0 = hipy - 1, y1 = hipy + 6, w = curve { { 0, 4.4 }, { 1, 6 } }, yaw = 0.42, mat = function(u, t) if abs(u) < 0.2 + t * 0.4 then return nil end if t > 0.82 then return GOLD, -0.16 end if form == 2 and hash(floor(u * 5), 4) < (t - 0.4) then return nil end return WINE, -0.2 end }
  -- Testa: collo lungo, guance, alto cappello col pennacchio.
  local hx, hy = sx + 2 + (P.hx or 0), sy - 6.5 + (P.hy or 0)
  g.limb { x0 = sx + 0.6, y0 = sy + 1, x1 = hx - 0.4, y1 = hy + 3, r = 1.9, ramp = SKIN, k = -0.2 }
  g.ball { cx = sx + 0.8, cy = sy + 0.4, rx = 3.6, ry = 1.9, ramp = GOLD, k = -0.08 }
  F.head(g, { x = hx, y = hy, r = 4, ry = 4.8, yaw = 0.62, ramp = SKIN, k = form == 2 and -0.12 or -0.02, sunk = 0.26, eyes = P.eyes or (P.tired and "closed" or form == 2 and "glow" or "open"), glow = "#fffbe0", glow2 = "#ffb040", mouth = P.gasp and "wide" or nil })
  if (P.cheek or 0) > 0 then g.ball { cx = hx + 2.6, cy = hy + 1.8, rx = 1.6 + P.cheek * 1.5, ry = 1.4 + P.cheek * 1.2, ramp = SKIN, k = 0.08 } g.px(hx + 3, hy + 2.4, "#d0504a", true) end
  -- Baffi incerati.
  if not P.cheek or P.cheek == 0 then g.px(hx + 3, hy + 2, "#5e3830") g.px(hx + 4, hy + 2, "#5e3830") g.px(hx + 1, hy + 2, "#5e3830") g.px(hx + 5, hy + 1, "#8c5a3e") end
  if not P.nohat then
    local tilt = (form == 2 and 1.4 or 0) + (P.hat or 0)
    g.lathe { cx = function(t) return hx - 0.6 - tilt * (1 - t) end, y0 = hy - 12, y1 = hy - 3, w = curve { { 0, 5 }, { 0.5, 4.1 }, { 1, 4.4 } }, yaw = 0.62, mat = function(u, t) if t > 0.84 then return IRON, 0.26 end if t < 0.12 or (abs(u) < 0.34 and t > 0.3 and t < 0.62) then return GOLD, 0.02 end return WINE, -0.18 end }
    g.limb { x0 = hx + 1.6, y0 = hy - 3, x1 = hx + 6, y1 = hy - 2, r = 1, ramp = IRON, k = 0.3 }
    -- Pennacchio: chiaro, piegato dal movimento.
    local n = form == 2 and 6 or 9
    g.part() for i = 0, n do local r = sin((i + 1) / (n + 2) * PI) * 2.6 local x = hx - 0.6 - tilt - i * i * 0.05 + (sw * 0.02) * i * i * 0.4 + sin(f * 0.8 + i * 0.5) * 0.5
      for q = floor(-r), floor(r) do if form == 1 or hash(i, q, 2) > 0.24 then g.set(floor(x + q), floor(hy - 12 - i), MARBLE, 0.74 - q * 0.1 - (i % 3 == 0 and 0.2 or 0)) end end end
  end
  if b and not behind then horn(g, x0, y0, b[1], b[2], ho) end
  if P.loose then horn(g, P.loose[1], P.loose[2], P.loose[3], P.loose[4], ho) end
  -- Braccio davanti e spallina.
  local near = P.near or (b and on(0.2)) or { sx - 4, sy + 16 }
  F.arm(g, { x0 = sx - 3.4, y0 = sy + 3, x1 = near[1], y1 = near[2], r = 2.3, r1 = 1.7, ramp = WINE, cuff = GOLD, hand = IVORY, hr = 1.9, bend = P.nb or -1, bendy = P.nby or 4, k = -0.06 })
  g.ball { cx = sx - 3.6, cy = sy + 1.4, rx = 3.6, ry = 2.4, ramp = GOLD, k = 0.02 }
  for i = -2, 2 do if form == 1 or i % 2 == 0 then g.px(sx - 3.6 + i * 1.4, sy + 4, "#dba441") g.px(sx - 3.6 + i * 1.4, sy + 5, "#7a5228") end end
end

-- ─── Pose ────────────────────────────────────────────────────────────────

local function E(k) return K.smooth(0, 1, k) end
local function mixp(a, b, k) return { lerp(a[1], b[1], k), lerp(a[2], b[2], k) } end
-- A riposo la tromba sta ritta contro la spalla.
local CARRY = { 13, -57 }
local function rest(form, i)
  local b = sin(i / 8 * 2 * PI)
  local P = { f = i, dy = b > 0.3 and 1 or 0, chest = 0.5 + b * (form == 2 and 0.22 or 0.12), mouth = { 7, -20 + (form == 2 and 3 or 0) }, bell = form == 1 and CARRY or { 27, -38 } }
  P.near, P.far = { 8.5, -27 }, form == 1 and { 9, -34 } or { 13, -20 }
  P.nb, P.nby = -2, 3
  return P
end
local function puff(g, x, y, r, c) g.haze(x, y, r * 1.2, r, c or "#a0b8c0a0", 0.9) end
local function dust(g, x, i) for s = -1, 1, 2 do g.haze(x + s * (4 + i * 2), -1 - i, 3.4 - i * 0.5, 2 - i * 0.2, "#69666cb0", 1) end end

local G = {}
function G.idle(g, form, i)
  herald(g, form, rest(form, i))
  if form == 2 then puff(g, 13 + i * 0.5, -36 - i * 2, 1.6 + i * 0.2) end
end
function G.walk(g, form, i)
  local P = rest(form, i)
  local a = i / 8 * 2 * PI
  P.step, P.dy, P.lean, P.sway = i, abs(sin(a)) > 0.7 and 1 or 0, 1.5, -3 + sin(a)
  if form == 2 and i % 4 < 2 then P.dy = P.dy + 1 end
  herald(g, form, P)
end
function G.spent(g, form, i)
  local b = sin(i / 6 * 2 * PI)
  local P = { f = i, dy = 7 + floor(b * 1.4 + 0.5), lean = 5, hy = 4, hx = 2, chest = 0.1 + 0.2 * b, tired = true, gasp = i % 3 == 0, crouch = 0.7, sway = 1, hat = -1.4 }
  -- Mani sulle ginocchia, la tromba a terra come un bastone.
  P.near, P.far = { 5, -13 }, { 11, -14 }
  P.loose = { 15, -26, 21, -2 }
  herald(g, form, P)
  for s = 0, 2 do puff(g, 15 + ((i * 2 + s * 4) % 12), -24 - ((i + s * 3) % 7), 2.2 - s * 0.3) end
end
-- Adunata: tromba al cielo, tre squilli.
function G.aduna(g, form, act, i, k)
  local P = rest(form, i)
  local q = act and 1 or E(k)
  P.mouth, P.near, P.far = nil, nil, nil
  P.bell, P.chest, P.cheek, P.hy, P.dy = mixp({ 26, -34 }, { 17, -66 }, q), act and 0.7 - i * 0.15 or 0.4 + q * 0.6, act and 1 or q * 0.7, -1, act and -i % 2 or 0
  P.hx, P.open, P.blow = -1, act and (i % 2) or 0, 0.4
  herald(g, form, P)
  if act then for s = 0, 2 do g.fxring(17 + s * 2, -70 - s * 3 - i, 5 + s * 3 + i, 2 + s, s == i % 3 and "#ffe9a0" or "#dba44190", 0.3) end end
end
-- Partenza: la tromba come una lancia, nel verso d.
function G.parte(g, form, act, i, k, d)
  local P = rest(form, i)
  local q = act and 1 or E(k)
  local B = BELL(d)
  P.mouth, P.near, P.far = nil, nil, nil
  P.bell, P.chest, P.cheek = mixp({ 20, -44 }, B, q), act and 0.7 or 0.4 + 0.6 * q, act and 0.6 or q
  if act then P.step, P.lean, P.sway, P.dy, P.blow = i * 2 + 1, 4, -11 + i % 2, 2, 0.9 P.hat = 1
  else P.crouch, P.lean, P.dy = q * 0.6, -3 * q, floor(3 * q) end
  herald(g, form, P)
  if act then dust(g, -9, i) elseif i == 5 then F.flare(g, P.bell[1], P.bell[2], 7) end
end
-- Nota tenuta: piantato, il petto si svuota (i = 0 pieno … 4 vuoto).
function G.nota(g, form, act, i, k, d)
  local P = rest(form, i)
  local B = BELL(d)
  P.mouth, P.near, P.far = nil, nil, nil
  if not act then local q = E(k) P.bell, P.chest, P.cheek, P.crouch, P.lean, P.hy = mixp({ 20, -44 }, B, min(1, q * 1.4)), 0.3 + 1.0 * q, q * 1.1, q * 0.9, -2 * q, -q
  else
    P.bell, P.chest, P.cheek, P.crouch, P.lean, P.dy = B, 1.25 - i * 0.3, 1.2 - i * 0.2, 0.9, -1.5 + i * 0.7, i * 0.8
    P.open, P.lit, P.sway, P.blow, P.hat = 1 - i * 0.15, true, -4 + i % 2 * 2, 0.6, i * 0.2
  end
  herald(g, form, P)
  if act and i > 2 then g.fxp(P.lean + 1, -42 + i, "#86cfcf") g.fxp(P.lean - 4, -44 + i * 2, "#c9f0dc") end
end
-- Nota spezzata: tre colpi di petto.
function G.spezza(g, form, act, i, k, d)
  local P = rest(form, i)
  local B = BELL(d)
  P.mouth, P.near, P.far = nil, nil, nil
  if not act then local q = E(k) P.bell, P.chest, P.cheek, P.crouch, P.lean = B, 0.2 + q, q, 0.5 + 0.3 * q, -3 * q
  else P.bell, P.chest, P.cheek, P.crouch, P.lean, P.open, P.lit, P.sway = { B[1] - (i == 0 and 2 or 0), B[2] }, 0.8 - i * 0.25, 1 - i * 0.3, 0.9, 3 - i, 1.4 - i * 0.4, i < 2, -5 + i end
  herald(g, form, P)
  local mx, my = lerp(9, P.bell[1], 0.5), lerp(-34, P.bell[2], 0.5)
  if act then puff(g, mx - 2 - i, my - 3 - i * 2, 3 - i * 0.4) end
end

-- ─── Animazioni ──────────────────────────────────────────────────────────

local function canvas() return F.cell(FW, FH, { foot = FOOT, amp = 0.55 }) end
local ANIMS = {}
local function add(name, ms, n, fn)
  local fr = {}
  for i = 0, n - 1 do local g = canvas() fn(g, i, n > 1 and i / (n - 1) or 1) fr[#fr + 1] = g.image() end
  ANIMS[#ANIMS + 1] = { name = name, ms = ms, frames = fr }
end
for form = 1, 2 do
  local p = "f" .. form .. "_"
  add(p .. "idle", form == 1 and 130 or 105, 8, function(g, i) G.idle(g, form, i) end)
  add(p .. "walk", form == 1 and 90 or 75, 8, function(g, i) G.walk(g, form, i) end)
  add(p .. "spent", 130, 6, function(g, i) G.spent(g, form, i) end)
  add(p .. "cast_aduna", 110, 6, function(g, i, k) G.aduna(g, form, false, i, k) end)
  add(p .. "act_aduna", 90, 4, function(g, i, k) G.aduna(g, form, true, i, k) end)
  local last = form == 1 and "nota" or "spezza"
  for d = 0, 6 do
    add(p .. "cast_parte_" .. d, form == 1 and 105 or 95, 6, function(g, i, k) G.parte(g, form, false, i, k, d) end)
    add(p .. "act_parte_" .. d, 60, 4, function(g, i, k) G.parte(g, form, true, i, k, d) end)
    add(p .. "cast_" .. last .. "_" .. d, form == 1 and 120 or 90, 6, function(g, i, k) G[last](g, form, false, i, k, d) end)
    add(p .. "act_" .. last .. "_" .. d, 500, form == 1 and 5 or 4, function(g, i, k) G[last](g, form, true, i, k, d) end)
  end
end
-- trans1 (90 tick): prova il secondo segnale. La prima nota esce, sulla seconda la tromba si piega.
add("trans1", 125, 12, function(g, i)
  local B = { 29, -26 }
  if i < 3 then herald(g, 1, { f = i, bell = B, chest = 0.5 + i * 0.35, cheek = i * 0.4, lean = -i })
  elseif i < 5 then herald(g, 1, { f = i, bell = B, chest = 0.7, cheek = 1, lit = true, open = 1 }) F.note(g, 38, -36 - (i - 3) * 4, "#ffe9a0", "#dba441")
  elseif i < 7 then local s = i % 2 == 0 and 1 or -1 herald(g, 1, { f = i, bell = { 28 + s, -26 }, chest = 1.3, cheek = 1.4, lean = s, hy = -1 }) for q = 0, 5 do g.fxp(18 + hash(q, i) * 14, -34 + hash(q, i, 2) * 10, "#fffbe0") end
  elseif i < 9 then herald(g, 2, { f = i, bell = { 27, -20 }, chest = 0.3, cheek = 0.4, lean = -4, hat = 2, eyes = "closed" }) puff(g, 17, -36, 6, "#f8faf0d0") for q = 0, 9 do local a = q / 10 * 2 * PI g.fxp(17 + cos(a) * (5 + (i - 7) * 6), -32 + sin(a) * (5 + (i - 7) * 5), q % 2 == 0 and "#fffbe0" or "#ffcf5c") end
  else local k = (i - 9) / 2 herald(g, 2, { f = i, bell = { 24 - k * 5, -20 - k * 26 }, mouth = { 8, -24 + k * 5 }, near = { 10, -25 }, far = { 13, -32 }, chest = 0.3, dy = 4 - k * 3, hy = 3 - k * 3, eyes = k > 0.4 and "glow" or "closed" }) puff(g, 15, -38 - k * 6, 4 - k) end
end)
-- death (120 tick, poi resta seduto): si alza, raddrizza la tromba, due note brevi, la posa e si siede.
add("death", 170, 14, function(g, i)
  if i < 2 then herald(g, 2, { f = 0, dy = 6 - i * 2, lean = 4 - i * 2, hy = 3 - i, tired = true, crouch = 0.6 - i * 0.3, near = { 6, -15 }, far = { 11, -16 }, loose = { 15, -27, 21, -3 } })
  elseif i < 5 then local k = (i - 2) / 2 herald(g, 2, { f = 0, dy = -2, tired = true, nohat = false, near = { 6, -20 }, far = { 22, -22 + k * 2 }, straight = k > 0.6, loose = { 4, -21, 30, -21 + 4 * (1 - k) } }) if k > 0.4 then g.fxp(17, -26, "#fffbe0") g.fxp(16, -27, "#ffcf5c") g.fxp(18, -27, "#ffcf5c") end
  elseif i < 9 then local on = i == 6 or i == 8 herald(g, 1, { f = 0, bell = { 31, -30 }, chest = on and 0.5 or 0.8, cheek = on and 1 or 0.5, eyes = "closed", open = on and 1 or 0, lit = on }) if on then F.note(g, 40, i == 6 and -38 or -34, "#fffbe0", "#ffe9a0") F.note(g, 41, (i == 6 and -38 or -34) - 9, "#dba44160") end
  else local k = min(1, (i - 9) / 3) herald(g, 1, { f = 0, sit = k > 0.5, dy = k > 0.5 and 12 or 5 * k, eyes = "closed", chest = 0.4 - k * 0.1, hy = k > 0.5 and 1 or 0, near = { 8, k > 0.5 and -9 or -14 }, far = { 13, k > 0.5 and -8 or -14 }, loose = k > 0.5 and { 14, -2, 42, -2 } or { 10, -22, 34, -10 } }) end
end)

-- ─── Uscita ──────────────────────────────────────────────────────────────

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
  spr.layers[1].name = "trombettiere"
end)
spr:saveAs(ROOT .. "art/aseprite/bosses/trombettiere_gd.aseprite")
spr:close()
sheet:saveAs(ANIM .. "mini_trombettiere.png")
local out = io.open(ANIM .. "mini_trombettiere.json", "w")
out:write(string.format('{"w":%d,"h":%d,"foot":%d,"anims":{%s}}\n', FW, FH, FH - FOOT, table.concat(parts, ",")))
out:close()
return #ANIMS .. " animazioni del Trombettiere, foglio " .. sheet.width .. "x" .. sheet.height
