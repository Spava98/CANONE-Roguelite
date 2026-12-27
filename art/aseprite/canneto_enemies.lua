-- I nemici del Canneto d'Ottone (docs/plan/canneto-art.md §6): strumenti che continuano a suonare da soli.
-- Le divise sono vuote, tenute su dal suono; due braci nella gola dello strumento fanno da occhi.
-- Stessa resa, celle e fotogrammi di navata_enemies.lua: rivolti a destra, x = 0 al centro, y = 0 i piedi; 24 fotogrammi
-- (idle 4, move 4, windup 4, act 3, recover 2, hit 1, death 6). In Aseprite: dofile di questo file (o --script).
-- Esce: godot/assets/anim/enemy2_<id>.png + le celle in enemies2.json, accanto a quelle della Navata.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, curve, light = K.hash, K.curve, K.light
local BRASS, WINE, IRON, VERD = K.BRASS, K.WINE, K.BLACK, K.VERD

-- ─── Pezzi comuni ───────────────────────────────────────────────────────

-- Ottone inciso, col verderame che cola sul lato in ombra.
local function brass(seed, amount)
  return function(s, q, x, y)
    if q > 0.05 and hash(floor(s * 11), seed or 1) > 1 - (amount or 0.24) then return VERD, -0.02 end
    return BRASS, 0.05
  end
end

-- Riferimento locale: a lungo l'asse dello strumento, b di traverso (positivo = sotto quando guarda a destra).
local function frame(cx, cy, ang)
  local c, s = cos(ang), sin(ang)
  return function(a, b) return cx + c * a - s * b, cy + s * a + c * b end
end

-- Svaso di campana da (x, y) verso `ang`: r0 → r1 su `len`. mat(t, q, x, y).
local function cone(g, x, y, ang, len, r0, r1, o)
  o = o or {}
  if not o.same then g.part() end
  local c, s, m = cos(ang), sin(ang), max(r0, r1) + len + 2
  for py = floor(y - m), math.ceil(y + m) do for px = floor(x - m), math.ceil(x + m) do
    local dx, dy = px + 0.5 - x, py + 0.5 - y
    local a, b = dx * c + dy * s, -dx * s + dy * c
    if a >= 0 and a <= len then
      local t = a / len
      local r = r0 + (r1 - r0) * t ^ (o.pow or 2.4)
      local q = b / r
      if abs(q) < 1 then
        local rr, dv = o.ramp or BRASS, 0
        if o.mat then rr, dv = o.mat(t, q, px, py) end
        g.set(px, py, rr, light(-s * q, c * q, math.sqrt(1 - q * q)) + (dv or 0) + (o.k or 0))
      end
    end
  end end
  return x + c * len, y + s * len
end

-- Bocca della campana: orlo acceso e gola buia. `sq` = quanto si vede di taglio (0.3 stretta, 1 di fronte).
local function mouth(g, x, y, ang, r, sq, ramp)
  g.part()
  local c, s, ra = cos(ang), sin(ang), max(1.4, r * (sq or 0.5))
  for py = floor(y - r - 1), math.ceil(y + r + 1) do for px = floor(x - r - 1), math.ceil(x + r + 1) do
    local dx, dy = px + 0.5 - x, py + 0.5 - y
    local a, b = (dx * c + dy * s) / ra, (-dx * s + dy * c) / r
    local d = a * a + b * b
    if d < 1 then
      local inner = ((dx * c + dy * s) / max(0.7, ra - 1.1)) ^ 2 + (b * r / (r - 1.3)) ^ 2
      if inner >= 1 then g.set(px, py, ramp or BRASS, 0.74 - 0.18 * dy / r)
      else g.set(px, py, inner > 0.62 and WINE or IRON, inner > 0.62 and 0.14 + 0.14 * dy / r or 0.02) end
    end
  end end
end

local function embers(g, x, y, state, gap)
  x, y, gap = floor(x + 0.5), floor(y + 0.5), gap or 3
  for _, d in ipairs { 0, gap } do
    if state == "glow" then g.px(x + d, y, "#fffbe0") g.px(x + d, y + 1, "#ffb040") g.fxp(x + d, y - 1, "#ffb040b0")
    elseif state == "open" then g.px(x + d, y, "#ffe27a") g.px(x + d, y + 1, "#c0402c")
    elseif state == "half" then g.px(x + d, y + 1, "#c0402c") end
  end
end

local function tube(g, pts, r, o)
  o = o or {}
  for k = 1, #pts - 1 do
    local n = #pts - 1
    g.limb { x0 = pts[k][1], y0 = pts[k][2], x1 = pts[k + 1][1], y1 = pts[k + 1][2], r0 = r + ((o.r1 or r) - r) * (k - 1) / n, r1 = r + ((o.r1 or r) - r) * k / n,
      ramp = o.ramp or BRASS, mat = o.mat, k = o.k, same = k > 1 or o.same }
  end
end

local STEP = { -3, 0, 3, 0 }
-- Gamba con stivale. mode: stand, walk, crouch, trail, splay. side: 1 davanti, 2 dietro.
local function leg(g, hx, hy, side, mode, i, o)
  o = o or {}
  local near, st = side == 1, (o.st or 1)
  local fx, fy, kn = hx, -0.8, 0.6
  if mode == "walk" then
    local p = (i + (near and 0 or 2) - 1) % 4 + 1
    fx, fy, kn = hx + STEP[p] * st, p == 2 and -3 or -0.8, 1.2
  elseif mode == "crouch" then fx, kn = hx + (near and 1.5 or -2) * st, 2
  elseif mode == "trail" then fx, fy, kn = hx - 6 * st, -2.5 - (near and 0 or 1.5), -1
  elseif mode == "splay" then fx, kn = hx + (near and 4 or -4) * st, near and 1.5 or -1.5 end
  local r, dv = o.r or 1.5, near and 0 or -0.16
  local mx, my = (hx + fx) / 2 + kn, (hy + fy) / 2
  g.limb { x0 = hx, y0 = hy, x1 = mx, y1 = my, r = r, ramp = o.ramp or IRON, k = 0.1 + dv }
  g.limb { x0 = mx, y0 = my, x1 = fx, y1 = fy, r = r, ramp = o.ramp or IRON, k = 0.06 + dv, same = true }
  g.limb { x0 = fx - r * 0.3, y0 = fy, x1 = fx + r * 1.5, y1 = fy + 0.2, r = r * 0.95, ramp = o.boot or IRON, k = 0.16 + dv }
end

-- Giubba vuota: abbottonatura d'oro, falde, colletto. x, y0 spalle, y1 fondo.
local function jacket(g, x, y0, y1, w0, w1, o)
  o = o or {}
  F.robe(g, { x = x, y0 = y0, y1 = y1, w0 = w0, w1 = w1, waist = o.waist, ramp = o.ramp or WINE, yaw = 0.5, n = 6, k = o.k or -0.25, sway = o.sway, lean = o.lean, torn = o.torn, mat = function(u, t)
    if abs(u) < 0.12 then return K.GOLD, floor(t * 11) % 2 == 0 and 0.1 or -0.24 end
    if abs(u) < 0.62 and floor(t * 11) % 4 == 1 and t < 0.75 then return K.GOLD, -0.16 end
    if t > 0.9 then return K.GOLD, -0.14 end
  end })
end
local function epaulette(g, x, y, r)
  g.ball { cx = x, cy = y, rx = r or 2.6, ry = (r or 2.6) * 0.7, ramp = K.GOLD, k = 0.02 }
  for d = -1, 1 do g.px(x + d * 1.5, y + (r or 2.6) * 0.8, d == 0 and "#ac7c30" or "#7a5228") end
end
local function sleeve(g, x0, y0, x1, y1, o)
  o = o or {}
  F.arm(g, { x0 = x0, y0 = y0, x1 = x1, y1 = y1, r = o.r or 1.9, r1 = o.r1, ramp = o.ramp or WINE, cuff = o.cuff or K.GOLD, hand = o.hand or K.IVORY, hr = o.hr, bend = o.bend, k = o.k or -0.14 })
end

local function dust(g, x, i, n) for k = 0, (n or 2) do g.haze(x + k * 4 * (x < 0 and -1 or 1) - i, -1 - k % 2 - i * 0.5, 2.6 - i * 0.4, 1.6, "#647690a0", 1) end end
local function steam(g, x, y, r) g.haze(x, y, r * 1.2, r, "#647690c0", 1) g.haze(x - 0.5, y - 0.6, r * 0.7, r * 0.6, "#a0b8c0c0", 0.8) end
local function sing(g, x, y, i) F.note(g, x + i * 2, y - i * 2, i < 3 and "#ffe9a0" or "#ac7c30", i < 3 and "#dba441" or "#7a5228") end
-- Ultima nota: sale mentre il corpo cade, poi si spegne (il suono finisce prima del corpo).
local function lastnote(g, x, y, i)
  if i <= 3 then F.note(g, x + i, y - i * 3, ({ "#fffbe0", "#ffe9a0", "#dba441" })[i], ({ "#ffcf5c", "#dba441", "#7a5228" })[i])
  elseif i == 4 then g.fxp(x + 4, y - 11, "#ac7c30") g.fxp(x + 5, y - 13, "#7a5228") end
end

-- ─── Tromba: giubba da parata e una tromba al posto della testa, puntata in avanti ─────────────────────────────

local function trumpet(g, cx, cy, ang, r, eyes, press, k)
  local at = frame(cx, cy, ang)
  local function L(a0, b0, a1, b1, rr, o)
    o = o or {}
    local x0, y0 = at(a0, b0) local x1, y1 = at(a1, b1)
    g.limb { x0 = x0, y0 = y0, x1 = x1, y1 = y1, r = rr, ramp = o.ramp or BRASS, mat = o.mat, k = (o.k or 0) + (k or 0), same = o.same, butt = o.butt }
  end
  -- Bocchino e canna, ansa di sotto, tre pistoni.
  L(-11, -1, -9, -1, 1.7, { ramp = K.MARBLE })
  L(-9, -1, 2, -1, 1.2)
  L(-5, 3.4, 4, 3.4, 1.2, { k = -0.08 }) L(-5.4, -0.6, -5.4, 3.4, 1.2, { same = true }) L(4.4, -0.6, 4.4, 3.4, 1.2, { same = true })
  for p = 0, 2 do
    local d = press == p + 1 and 1.4 or 0
    L(-3 + p * 2.7, 3.4, -3 + p * 2.7, -2.6, 1.15, { k = 0.02, butt = true })
    local px, py = at(-3 + p * 2.7, -4.4 + d) g.px(px, py, "#f1e6c0") g.px(px, py + 1, "#b49a80")
  end
  local x0, y0 = at(2, -1)
  local mx, my = cone(g, x0, y0, ang, 8.5, 1.5, r, { mat = brass(3, 0.3), k = k })
  mouth(g, mx, my, ang, r, 0.52)
  if eyes then embers(g, mx - 1.4, my - 1, eyes) end
  return mx, my
end

local function tromba(g, tag, i)
  local x, sink, a, r, eyes, mode, sway, press = -2, 0, -0.12, 6, "open", "stand", 0, 0
  if tag == "idle" then sink = i == 3 and 1 or 0 press = i % 4 a = i == 3 and -0.06 or -0.14 eyes = i == 4 and "half" or "open"
  elseif tag == "move" then sink = i % 2 == 0 and -1 or 0 mode = "walk" sway = -2 a = i % 2 == 0 and -0.02 or -0.16 press = i % 3 + 1
  elseif tag == "windup" then x = -2 - i * 0.8 sink = ({ 1, 2, 3, 3 })[i] a = ({ -0.25, -0.42, -0.58, -0.66 })[i] r = 5.6 + i * 0.4 mode = "crouch" eyes = i == 4 and "glow" or "open"
  elseif tag == "act" then x = 4 - i sink = 1 a = 0.04 r = 7.4 mode = "trail" sway = -5 eyes = "glow" press = i
  elseif tag == "recover" then x = 0 sink = 3 a = i == 1 and 0.62 or 0.36 mode = "splay" eyes = "half"
  elseif tag == "hit" then x = -4 a = -0.7 eyes = "closed" mode = "splay"
  else
    eyes = "closed"
    if i >= 4 then
      jacket(g, -5, -7 + i, 0, 4.5, 7, { k = -0.22 })
      trumpet(g, 1, -4, 0.1, 5.6, nil, 0, -0.06 * (i - 3))
      lastnote(g, 9, -10, i)
      return
    end
    sink, a, mode, x = i * 2.6, -0.12 - i * 0.12, "splay", -2 - i
  end
  local lean = (tag == "act" and 4 or tag == "windup" and -1.5 or tag == "recover" and 2 or 0)
  leg(g, x - 1.5, -6 + sink * 0.5, 2, mode, i) leg(g, x + 1.5, -6 + sink * 0.5, 1, mode, i)
  local sy = -16 + sink
  local hx, hy = x + lean, sy - 4
  sleeve(g, x + lean + 2, sy + 2, hx + 5, hy + 4, { k = -0.3 })
  jacket(g, x, sy, -4 + sink * 0.4, 4.4, 5.4, { waist = 3.6, sway = sway, lean = lean })
  -- Colletto vuoto: dentro la divisa non c'è nessuno.
  g.ball { cx = hx, cy = sy, rx = 2.8, ry = 1.4, ramp = IRON, k = -0.3 }
  local mx, my = trumpet(g, hx, hy, a, r, eyes, press)
  epaulette(g, x + lean * 0.8 - 3.2, sy + 1.4)
  if tag == "act" then sleeve(g, x + lean - 2, sy + 3, x + lean - 7, sy + 5, { bend = -1 })
  else sleeve(g, x + lean - 2.4, sy + 3, hx + 0.5, hy + 5.4, { bend = -2.4, bendy = 2 }) end
  if tag == "windup" and i >= 2 then
    for q = 0, 2 do local d = 9 - i * 1.6 + q g.fxp(mx + cos(a + (q - 1) * 0.6) * d, my + sin(a + (q - 1) * 0.6) * d, "#ffe9a0b0") end
    if i == 4 then F.flare(g, mx, my, 8) end
  elseif tag == "act" then F.streaks(g, -22, sy, 3, 9 - i * 2, 5) for q = 0, i do g.fxring(mx + 2 + q * 3, my, 1 + q, 4 + q * 2, q == i and "#dba441a0" or "#ffe9a0d0", 0.35) end
  elseif tag == "move" and i % 2 == 1 then dust(g, -8, 0, 1)
  elseif tag == "recover" then steam(g, mx + 1, my - 2 - i * 2, 2.4)
  elseif tag == "death" then lastnote(g, 6, -18, i) end
end

-- ─── Tuba: il panciotto di velluto trattiene un corpo di tubi; la bocca enorme guarda in alto ──────────────────

local function tuba(g, tag, i)
  local x, sink, sq, r, eyes, mode, lean = -1, 0, 0, 13, "open", "stand", 0
  local h1, h2 = { 14, -12 }, { -15, -12 }
  if tag == "idle" then sq = ({ 0, 0.4, 0.8, 0.4 })[i] eyes = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" lean = i <= 2 and 1.2 or -1.2 sink = i % 2 == 0 and -1 or 0 h1 = { 14, -12 + i % 2 * 2 } h2 = { -15, -11 - i % 2 * 2 }
  elseif tag == "windup" then sink = -({ 0, 1, 2, 3 })[i] r = 13 + i * 0.5 sq = -i * 0.6 h1 = { 14 - i * 0.6, ({ -16, -23, -30, -35 })[i] } h2 = { -15 + i * 0.6, ({ -16, -23, -30, -35 })[i] } eyes = i == 4 and "glow" or "open"
  elseif tag == "act" then sink = 5 - i sq = 3 - i * 0.6 h1 = { 17, -4 } h2 = { -18, -4 } r = 15 eyes = "glow" mode = "splay"
  elseif tag == "recover" then sink = 4 - i sq = 1.6 h1 = { 15, -5 } h2 = { -16, -5 } eyes = "half" mode = "splay" lean = 2
  elseif tag == "hit" then x = -3 lean = -3 eyes = "closed"
  else
    eyes = "closed"
    if i >= 4 then
      -- Resta la campana coricata sul panciotto.
      jacket(g, -7, -9 + i, 0, 10, 14, { k = -0.24 })
      tube(g, { { -12, -4 }, { -4, -7 }, { 2, -6 } }, 3, { k = -0.06 * (i - 3) })
      local mx, my = cone(g, 0, -7, 0.16, 12, 3.4, 9, { mat = brass(5, 0.4), k = -0.05 * (i - 3) })
      mouth(g, mx, my - 1, 0.16, 8.6, 0.5)
      lastnote(g, 12, -16, i)
      return
    end
    sink, sq, lean, mode = i * 2.4, i * 0.8, -i * 1.4, "splay" h1 = { 16, -5 } h2 = { -17, -5 }
  end
  leg(g, x - 6, -7, 2, mode, i, { r = 2.8, st = 0.7 }) leg(g, x + 5, -7, 1, mode, i, { r = 2.8, st = 0.7 })
  local cy = -18 + sink
  local function arm(h, side)
    F.arm(g, { x0 = x + side * 10, y0 = cy - 4, x1 = h[1] + x, y1 = h[2], r = 2.4, r1 = 2.8, ramp = BRASS, cuff = WINE, hand = K.IVORY, hr = 3.1, bend = side * 3, k = side < 0 and -0.12 or 0.02 })
  end
  arm(h2, -1)
  -- Collo e campana, dietro al corpo: si apre verso l'alto.
  local ba = -PI / 2 + lean * 0.05
  local bx, by = cone(g, x - 1 + lean * 0.4, cy - 6, ba, 17 - sq * 1.6, 4.6, r, { pow = 2, mat = brass(2, 0.34) })
  -- Corpo di tubi: tre anse concentriche.
  local rx, ry = 13 + sq * 0.8, 11.5 - sq * 0.6
  g.ball { cx = x, cy = cy, rx = rx, ry = ry, yaw = 0.4, mat = function(u, v, px, py)
    local d = math.sqrt(((px + 0.5 - x) / rx) ^ 2 + ((py + 0.5 - cy) / ry) ^ 2)
    local ring = (d * 3.4) % 1
    if ring < 0.2 then return BRASS, -0.34 end
    if v > 0.2 and hash(floor(u * 5), floor(v * 6), 2) > 0.8 then return VERD, 0 end
    return BRASS, 0.12 - abs(ring - 0.55) * 0.3
  end }
  -- Panciotto di velluto: due falde aperte sul davanti, catena dell'orologio.
  g.ball { cx = x, cy = cy + 1.6, rx = rx + 0.5, ry = ry, yaw = 0.45, mat = function(u, v)
    if v < -0.25 or abs(u) < 0.26 + max(0, -v) * 0.8 then return nil end
    if abs(u) < 0.4 + max(0, -v) * 0.8 or v < -0.14 then return K.GOLD, -0.16 end
    return WINE, -0.24 - 0.1 * max(0, sin(u * 7 + v * 2)) ^ 2 - (floor(u * 9) + floor(v * 7)) % 3 * 0.02
  end }
  for q = 0, 6 do g.px(x + 1 + q, cy + 4 + sin(q / 6 * PI) * 2.4, q % 2 == 0 and "#ffe9a0" or "#ac7c30") end
  for q = 0, 1 do g.ball { cx = x + 5, cy = cy - 4 + q * 3.4, rx = 1.4, ramp = K.MARBLE, k = 0.1 } end
  mouth(g, bx, by, ba, r, 0.36)
  embers(g, bx - 1, by - 1 + (tag == "windup" and -1 or 0), eyes, 4)
  arm(h1, 1)
  if tag == "idle" then if i >= 2 then steam(g, bx + (i - 3) * 2, by - 5 - i, 1.4 + i * 0.3) end
  elseif tag == "windup" then
    for q = 0, 4 do local e = (q / 4 - 0.5) * 2 g.fxp(bx + e * (r + 2 - i), by - 9 + i * 1.4 + abs(e) * 2, "#ffe9a0b0") end
    if i == 4 then F.flare(g, bx, by, 9) end
  elseif tag == "act" then
    g.fxring(x, -1, 15 + i * 5, 3 + i, "#ffe9a0", 0.15) g.fxring(x, -1, 11 + i * 5, 2 + i, "#dba441b0", 0.3)
    dust(g, 17, i) dust(g, -17, i)
    for q = -1, 1 do sing(g, bx + q * 7 - i * 2, by - 5 - abs(q) * -2, i) end
  elseif tag == "recover" then steam(g, bx - 3, by - 3 - i * 2, 2.6) steam(g, bx + 4, by - 2 - i * 2, 2)
  elseif tag == "move" and i % 2 == 1 then dust(g, i == 1 and 9 or -11, 0, 1)
  elseif tag == "death" then lastnote(g, bx + 2, by - 2, i) end
end

-- ─── Cornetta: tozza, tre pistoni in testa come una corona, fusciacca blu con le nappe ─────────────────────────

local function tassel(g, x, y, s) g.px(x, y, "#dba441") for q = 1, 4 do g.px(x + (s or 0) * q * 0.4, y + q, q == 1 and "#ffcf5c" or (q % 2 == 0 and "#3c62a8" or "#28427e")) g.px(x + 1 + (s or 0) * q * 0.4, y + q, "#1a2a58") end end

local function cornetta(g, tag, i)
  local x, cy, a, r, eyes, mode, p, sway = -3, -15, -0.05, 6, "open", "stand", { 0, 0, 0 }, 0
  if tag == "idle" then p[(i - 1) % 3 + 1] = 2 cy = cy - (i == 3 and 1 or 0) eyes = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" cy = cy - (i % 2 == 0 and 1 or 0) p[i % 3 + 1] = 2 sway = i <= 2 and -1 or 1
  elseif tag == "windup" then mode = "crouch" x = x - i * 0.5 cy = cy + i * 0.4 a = -0.1 * i for q = 1, 3 do p[q] = i > q and 3 or 0 end r = 6 + i * 0.3 eyes = i == 4 and "glow" or "open"
  elseif tag == "act" then x = x - 3 + i cy = cy + 1 a = -0.08 r = 7.6 p = { -2 + i, -2 + i, -2 + i } eyes = "glow" sway = 1.4
  elseif tag == "recover" then cy = cy + 3 a = 0.4 mode = "splay" eyes = "half" p = { 3, 3, 3 }
  elseif tag == "hit" then x = x - 2 a = -0.5 eyes = "closed" mode = "splay"
  else
    eyes = "closed"
    if i >= 4 then
      jacket(g, -7, -6 + i, 0, 5, 7, { ramp = K.NAVY, k = -0.1 })
      for q = 0, 2 do g.limb { x0 = -12 + q * 4, y0 = -1.4, x1 = -9 + q * 4, y1 = -1.2 - q % 2, r = 1.4, ramp = BRASS, k = -0.05 * i } end
      local mx, my = cone(g, 1, -5, 0.12, 8, 2.6, 5.6, { mat = brass(7, 0.4), k = -0.05 * (i - 3) }) mouth(g, mx, my, 0.12, 5.4, 0.52)
      lastnote(g, 8, -11, i)
      return
    end
    cy, a, mode = cy + i * 2.4, -0.2 * i, "splay" p = { -i, -i * 2, -i }
  end
  leg(g, x - 2, -6, 2, mode, i) leg(g, x + 2, -6, 1, mode, i)
  jacket(g, x, cy + 3, -4, 5, 6.4, { ramp = K.NAVY, k = -0.08, sway = sway })
  for q = 0, 2 do
    local px, top = x - 4.5 + q * 4, cy - 12 + p[q + 1]
    g.limb { x0 = px, y0 = cy - 3, x1 = px, y1 = cy - 8, r = 1.9, butt = true, ramp = BRASS, k = q * -0.03 }
    g.limb { x0 = px, y0 = cy - 7, x1 = px, y1 = top, r = 0.9, butt = true, ramp = K.MARBLE }
    g.ball { cx = px, cy = top, rx = 2, ry = 1.3, ramp = K.IVORY, k = 0.1 }
  end
  g.ball { cx = x - 1, cy = cy, rx = 8, ry = 6.6, yaw = 0.3, mat = function(u, v, px, py)
    local d = math.sqrt(((px + 0.5 - x + 1) / 8) ^ 2 + ((py + 0.5 - cy) / 6.6) ^ 2)
    if d > 0.5 and d < 0.66 then return BRASS, -0.34 end
    if d < 0.26 then return IRON, -0.2 end
    if v > 0.3 and hash(floor(u * 5), 4) > 0.6 then return VERD, 0 end
    return BRASS, 0.06
  end }
  -- Fusciacca di traverso e nappe.
  g.limb { x0 = x - 7, y0 = cy - 3, x1 = x + 3, y1 = cy + 5, r = 1.6, ramp = K.NAVY, k = 0.12 }
  tassel(g, x + 2, cy + 6, sway) tassel(g, x - 7, cy - 1, sway - 0.6)
  local mx, my = cone(g, x + 3, cy, a, 9, 2.2, r, { mat = brass(6, 0.3) })
  mouth(g, mx, my, a, r, 0.55) embers(g, mx - 1.4, my - 1, eyes)
  if tag == "windup" and i == 4 then F.flare(g, mx, my, 8)
  elseif tag == "act" then for q = -1, 1 do sing(g, mx + 2, my + 3 + q * 6, i) end
  elseif tag == "recover" then steam(g, x, cy - 12 - i * 2, 2.4)
  elseif tag == "move" and i % 2 == 1 then dust(g, -9, 0, 1)
  elseif tag == "death" then lastnote(g, x + 6, cy - 9, i) end
end

-- ─── Ottavino: legno nero e argento, sottile come un ago, in punta di piedi col tutù ───────────────────────────

local function ottavino(g, tag, i)
  local x, base, a, eyes, raise, arms = 0, 0, -PI / 2, "open", 1, "round"
  if tag == "idle" then a = a + ({ 0, 0.05, 0, -0.05 })[i] eyes = i == 4 and "half" or "open"
  elseif tag == "move" then a = a + 0.16 base = ({ 0, -2, 0, -2 })[i] raise = i
  elseif tag == "windup" then a = a - 0.08 * i arms = "up" raise = 2 eyes = i == 4 and "glow" or "open"
  elseif tag == "act" then a = a + ({ 0.62, 0.5, 0.36 })[i] arms = "back" raise = 3 eyes = "glow"
  elseif tag == "recover" then a = a + (i == 1 and 0.3 or 0.12) arms = "down" eyes = "half" raise = 0
  elseif tag == "hit" then a = a - 0.42 eyes = "closed" arms = "up"
  else
    eyes = "closed"
    if i >= 4 then
      g.lathe { cx = -6, y0 = -4, y1 = 0, w = curve { { 0, 3 }, { 1, 8 } }, ramp = K.MARBLE, k = -0.1 - i * 0.03 }
      g.limb { x0 = -6, y0 = -2.4, x1 = 13, y1 = -1.8, r = 2, mat = function(s) return (floor(s * 9) % 3 == 0 or s > 0.86) and K.MARBLE or IRON, 0.08 - 0.05 * (i - 3) end }
      lastnote(g, 4, -7, i)
      return
    end
    a, arms = a - 0.3 * i, "up"
  end
  local at = frame(x, base - 11, a)
  -- Gamba tesa sulla punta, l'altra raccolta.
  local hx, hy = at(-1, 0)
  g.limb { x0 = hx, y0 = hy, x1 = hx + ({ 0, -4, -5, -4 })[raise % 4 + 1] + 2, y1 = hy + (raise == 0 and 9 or 5), r0 = 1.5, r1 = 1.1, ramp = K.MARBLE, k = -0.2 }
  g.limb { x0 = hx, y0 = hy, x1 = x, y1 = base - 1, r0 = 1.6, r1 = 0.7, ramp = K.MARBLE, k = 0.04 }
  g.px(x, base - 1, "#ffcf5c") g.px(x, base, "#ac7c30")
  local x0, y0 = at(0, 0) local x1, y1 = at(24, 0)
  local function arm(s)
    local sx, sy = at(9, 0)
    local e = ({ round = { 7, 3 }, up = { 6, -9 }, back = { -9, s > 0 and -3 or 2 }, down = { 5, 8 } })[arms]
    local ex = arms == "back" and e[1] or e[1] * s
    F.arm(g, { x0 = sx, y0 = sy, x1 = sx + ex, y1 = sy + e[2], r = 1, r1 = 0.8, ramp = K.MARBLE, hand = K.IVORY, hr = 1.3, bend = s * 2, k = s < 0 and -0.16 or 0 })
  end
  arm(-1)
  g.limb { x0 = x0, y0 = y0, x1 = x1, y1 = y1, r = 2.7, butt = true, mat = function(s, q)
    if s < 0.05 or s > 0.94 or (s > 0.58 and s < 0.64) or (s > 0.3 and s < 0.34) then return K.MARBLE, 0.12 end
    if q > -0.1 and q < 0.5 and s < 0.56 and floor(s * 26) % 3 == 0 then return K.MARBLE, 0.2 end
    return IRON, -0.1
  end }
  -- Piumino sul tappo: la testa non è un bastone nudo.
  local fx0, fy0 = at(24, -0.5)
  for q = 0, 2 do local px, py = at(26.4 - q * 0.6, -1.6 - q * 1.5) g.limb { x0 = fx0, y0 = fy0, x1 = px, y1 = py, r0 = 0.8, r1 = 1.1, ramp = K.MARBLE, k = 0.06 - q * 0.06 } end
  -- Tutù d'argento.
  local tx, ty = at(1.5, 0)
  g.lathe { cx = tx, y0 = ty - 1.6, y1 = ty + 2.6, w = curve { { 0, 3 }, { 0.6, 8 }, { 1, 8.6 } }, yaw = 0.3, mat = function(u, t)
    if t > 0.6 and hash(floor(u * 7), i % 2) > 0.7 then return nil end
    return K.MARBLE, 0.06 - 0.2 * max(0, sin(u * 11)) ^ 2 end }
  local ex, ey = at(19, 0)
  g.ball { cx = ex + 1, cy = ey, rx = 2.6, ry = 2.2, ramp = IRON, k = -0.4 } embers(g, ex, ey - 1, eyes, 2)
  arm(1)
  local fx, fy = at(17, 3)
  if tag == "windup" then for q = 1, i do g.fxp(fx + 9 - i * 2 + q, fy - q * 2 + 2, "#ffe9a0") end if i == 4 then F.flare(g, ex + 1, ey, 6) end
  elseif tag == "act" then sing(g, fx + 3, fy + 2, i) g.fxline(fx + 2, fy, fx + 5 + i * 2, fy, "#fffbe0c0")
  elseif tag == "death" then lastnote(g, ex + 4, ey - 2, i) end
end

-- ─── Flicorno: il cavallo della banda, muso a campana, gualdrappa e pennacchio ─────────────────────────────────

local function flicorno(g, tag, i)
  local x, y, na, eyes, mode, r, tail = -2, -15, -0.9, "open", "stand", 5.6, 0
  local ha = 0.18
  if tag == "idle" then y = y - (i == 3 and 1 or 0) tail = i ha = i == 3 and 0.1 or 0.2 eyes = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" y = y - (i % 2 == 0 and 2 or 0) na = i % 2 == 0 and -0.75 or -0.9 tail = i * 2
  elseif tag == "windup" then mode = "crouch" x = x - i y = y + i * 0.5 na = -0.9 - i * 0.12 ha = 0.3 + i * 0.12 eyes = i == 4 and "glow" or "open" r = 5.4 + i * 0.3
  elseif tag == "act" then mode = "gallop" x = 3 - i y = y - 2 na = -0.25 ha = 0 r = 7 eyes = "glow" tail = 5
  elseif tag == "recover" then y = y + 3 na = 0.1 ha = 0.7 mode = "splay" eyes = "half"
  elseif tag == "hit" then x = x - 3 na = -1.3 ha = -0.4 eyes = "closed" mode = "splay"
  else
    eyes = "closed"
    if i >= 4 then
      F.robe(g, { x = -6, y0 = -8 + i, y1 = 0, w0 = 9, w1 = 12, ramp = WINE, hem = K.GOLD, hemh = 0.3, k = -0.2 })
      local mx, my = cone(g, 2, -5, 0.14, 12, 2.4, 5.8, { mat = brass(9, 0.4), k = -0.05 * (i - 3) }) mouth(g, mx, my, 0.14, 5.6, 0.5)
      g.limb { x0 = -18, y0 = -1.5, x1 = -11, y1 = -2, r = 1.4, ramp = BRASS, k = -0.1 }
      lastnote(g, 12, -11, i)
      return
    end
    y, na, mode, ha = y + i * 2.6, -0.8 + i * 0.3, "splay", 0.2 + i * 0.2
  end
  local function l(hx, side, front)
    local m, k = mode, i
    if mode == "gallop" then
      local fx = front and hx + 7 - i or hx - 8 + i
      g.limb { x0 = hx, y0 = y + 4, x1 = (hx + fx) / 2, y1 = y + 8, r0 = 2, r1 = 1.5, ramp = BRASS, k = side == 2 and -0.2 or 0 }
      g.limb { x0 = (hx + fx) / 2, y0 = y + 8, x1 = fx, y1 = -3 - side, r = 1.4, ramp = BRASS, k = side == 2 and -0.2 or 0, same = true }
      g.ball { cx = fx, cy = -2.6 - side, rx = 2, ry = 1.4, ramp = IRON, k = 0.2 }
      return
    end
    if mode == "walk" and not front then k = i + 1 end
    leg(g, hx, y + 4, side, m, k, { ramp = BRASS, boot = IRON, r = 1.5, st = 0.8 })
  end
  l(x - 8, 2, false) l(x + 7, 2, true)
  -- Coda: un'ansa di tubo.
  local tw = sin(tail) * 2
  tube(g, { { x - 11, y - 2 }, { x - 16, y - 5 + tw }, { x - 18, y + tw }, { x - 15, y + 3 + tw } }, 1.3)
  -- Tronco: canna larga, tre pistoni come sella.
  g.limb { x0 = x - 9, y0 = y, x1 = x + 7, y1 = y - 1, r0 = 6, r1 = 6.4, mat = brass(4, 0.3) }
  for q = 0, 2 do local px = x - 5 + q * 4 g.limb { x0 = px, y0 = y - 4, x1 = px, y1 = y - 9, r = 1.5, butt = true, ramp = BRASS } g.ball { cx = px, cy = y - 10 + (tag == "move" and (i + q) % 3 or q % 2), rx = 1.8, ry = 1.2, ramp = K.IVORY } end
  -- Gualdrappa.
  g.lathe { cx = function(t) return x - 1 - (mode == "gallop" and 4 or tag == "move" and 1.5 or 0) * t * t end, y0 = y - 5, y1 = y + 8, w = curve { { 0, 8 }, { 0.4, 10 }, { 1, 11 } }, yaw = 0.2, mat = function(u, t, px, py)
    if t > 0.88 + 0.06 * sin(u * 10) then return nil end
    if t > 0.74 then return K.GOLD, floor(u * 8) % 2 == 0 and -0.06 or -0.3 end
    if abs(u) < 0.3 and abs(t - 0.45) < 0.2 and abs(abs(u) * 0.7 + abs(t - 0.45) - 0.16) < 0.07 then return K.GOLD, 0 end
    return WINE, -0.31 + F.folds(u, t, 7)
  end }
  l(x - 7, 1, false) l(x + 8, 1, true)
  -- Collo e muso.
  local nx, ny = x + 7 + cos(na) * 10, y - 3 + sin(na) * 10
  g.limb { x0 = x + 6, y0 = y - 2, x1 = nx, y1 = ny, r0 = 4.6, r1 = 3, mat = function(s) return BRASS, floor(s * 6) % 2 == 0 and 0.06 or -0.12 end }
  g.ball { cx = nx, cy = ny, rx = 3.6, ramp = BRASS, k = 0.04 }
  local mx, my = cone(g, nx, ny, ha, 9, 2.4, r, { mat = brass(8, 0.3) })
  mouth(g, mx, my, ha, r, 0.52) embers(g, mx - 1.4, my - 1, eyes)
  -- Pennacchio.
  for q = 0, 2 do g.limb { x0 = nx - 1, y0 = ny - 3, x1 = nx - 3 - q * 2.4 - (mode == "gallop" and 3 or 0), y1 = ny - 9 + q * 2 + sin(tail + q), r0 = 1, r1 = 1.7, ramp = K.NAVY, k = 0.12 } end
  if tag == "windup" then if i >= 3 then dust(g, x - 12, 0, 1) end if i == 4 then F.flare(g, mx, my, 7) end
  elseif tag == "act" then F.streaks(g, -26, y - 6, 3, 9 - i * 2, 6) for q = -1, 1 do g.fxp(mx + 3 + i * 2, my + q * (3 + i), "#fffbe0") g.fxp(mx + 2 + i * 2, my + q * (3 + i), "#ffcf5c") end
  elseif tag == "move" and i % 2 == 1 then dust(g, x - 14, 0, 1)
  elseif tag == "recover" then steam(g, mx + 1, my - 5 - i, 2.4)
  elseif tag == "death" then lastnote(g, mx, my - 6, i) end
end

-- ─── Piatti: due dischi tenuti da cinghie di cuoio; in mezzo non c'è nessuno, solo due braci ───────────────────

local function disc(g, x, y, rx, ry, dir, k)
  g.part()
  for py = floor(y - ry), math.ceil(y + ry) do for px = floor(x - rx), math.ceil(x + rx) do
    local nx, ny = (px + 0.5 - x) / rx, (py + 0.5 - y) / ry
    local d = nx * nx + ny * ny
    if d < 1 then
      local rr = math.sqrt(d)
      local a = math.atan(ny, nx)
      -- Riflesso a clessidra, come sul bronzo tornito.
      local v = 0.42 + 0.26 * cos(2 * (a + 0.9)) + (floor(rr * 9) % 2 == 0 and 0.05 or -0.05)
      if rr > 0.88 then v = 0.72 end
      if rr < 0.34 then v = 0.62 - 0.5 * nx * dir - 0.3 * ny end
      g.set(px, py, BRASS, v + (k or 0))
    end
  end end
end
local function piatti(g, tag, i)
  local x, y, D, tilt, eyes, mode, w = 0, -18, 10, 0, "open", "stand", 5
  if tag == "idle" then D = ({ 10, 10.6, 11, 10.6 })[i] eyes = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" y = y - (i % 2 == 0 and 1 or 0) tilt = i <= 2 and 1.5 or -1.5
  elseif tag == "windup" then D = 10 + i * 2.6 y = y - i * 1.2 w = 5 + i * 0.5 eyes = i == 4 and "glow" or "open" mode = i > 2 and "splay" or "stand"
  elseif tag == "act" then D = 2.4 + i w = 3.4 y = y + 1 eyes = "none" mode = "crouch"
  elseif tag == "recover" then D = 9 + i y = y + 5 - i w = 6 eyes = "half" mode = "splay" tilt = i == 1 and 2 or -1
  elseif tag == "hit" then D = 13 tilt = 4 eyes = "closed" x = -2
  else
    eyes = "closed"
    if i >= 4 then
      F.robe(g, { x = 0, y0 = -5 + i * 0.5, y1 = 0, w0 = 4, w1 = 7, ramp = K.WOOD, k = -0.1 })
      disc(g, -13, -3, 12, 3.2, 1, -0.05 * (i - 3)) disc(g, 14, -2.6, 12, 2.8, -1, -0.05 * (i - 3))
      if i == 4 then g.fxring(14, -2.6, 14, 4, "#ffe9a080", 0.4) end
      lastnote(g, 0, -9, i)
      return
    end
    D, y, tilt, mode = 11 + i * 1.5, y + i * 3, i * 3, "splay"
  end
  leg(g, x - 2.5, -8, 2, mode, i) leg(g, x + 2.5, -8, 1, mode, i)
  -- Imbracatura di cuoio attorno al vuoto.
  F.robe(g, { x = x, y0 = y - 4, y1 = -5, w0 = 4.4, w1 = 5, waist = 3.4, ramp = K.WOOD, yaw = 0.3, k = 0, mat = function(u, t)
    if abs(abs(u) - 0.55) < 0.13 then return K.GOLD, floor(t * 10) % 3 == 0 and 0.1 or -0.3 end
    if t > 0.5 and t < 0.64 then return K.GOLD, abs(u) < 0.25 and 0.2 or -0.24 end
  end })
  g.ball { cx = x, cy = y - 4.4, rx = 3, ry = 1.4, ramp = IRON, k = -0.3 }
  for s = -1, 1, 2 do sleeve(g, x + s * 3, y - 2, x + s * (D - 2), y + s * tilt, { ramp = K.WOOD, r = 1.5, k = -0.02, hr = 1.8 }) end
  disc(g, x - D, y - tilt, w, 14, 1, -0.05) disc(g, x + D, y + tilt, w, 14, -1, 0.02)
  for s = -1, 1, 2 do g.limb { x0 = x + s * D - s, y0 = y + s * tilt - 2, x1 = x + s * D + s * 1.4, y1 = y + s * tilt + 2, r = 1.3, ramp = K.WOOD, k = 0.14 } end
  if eyes ~= "none" and D > 6 then 
    -- Le braci stanno sospese nel buio fra i dischi, sopra il colletto.
    g.ball { cx = x + 0.5, cy = y - 8.4, rx = 3.6, ry = 3.4, ramp = IRON, k = -0.4 } embers(g, x - 1, y - 9.4, eyes, 3)
  end
  if tag == "windup" and i == 4 then F.flare(g, x, y - 1, 8)
  elseif tag == "act" then
    for q = 0, 1 do g.fxring(x, y, 9 + i * 5 - q * 4, 13 + i * 3 - q * 3, q == 0 and "#fffbe0" or "#dba441b0", 0.45) end
    for q = 0, 5 do local a = q * PI / 3 + 0.3 g.fxline(x + cos(a) * (10 + i * 3), y + sin(a) * (9 + i * 3), x + cos(a) * (13 + i * 4), y + sin(a) * (11 + i * 3), "#ffe9a0") end
  elseif tag == "recover" then for s = -1, 1, 2 do g.fxring(x + s * D, y, w + 2, 16, "#dba44180", 0.6) end
  elseif tag == "death" then lastnote(g, x - 1, y - 14, i) end
end

-- ─── Sassofono: tutto una curva a S, gilè verde, becco nero; dondola come se il pezzo fosse lento ──────────────

local function sassofono(g, tag, i)
  local x, sink, s, r, eyes, mode, ba = -3, 0, 0, 6.4, "open", "stand", -0.75
  if tag == "idle" then s = ({ -1.4, 0, 1.4, 0 })[i] sink = i % 2 == 0 and 1 or 0 eyes = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" s = ({ 2, 1, -1, 1 })[i] sink = i % 2 == 0 and -1 or 0
  elseif tag == "windup" then mode = "crouch" s = -i sink = i * 0.7 ba = -0.75 - i * 0.12 r = 6.2 + i * 0.35 eyes = i == 4 and "glow" or "open"
  elseif tag == "act" then s = 4 - i ba = -0.15 r = 7.8 eyes = "glow" mode = "splay"
  elseif tag == "recover" then s = 3 sink = 3 ba = 0.25 eyes = "half" mode = "splay"
  elseif tag == "hit" then s = -4 ba = -1.3 eyes = "closed"
  else
    eyes = "closed"
    if i >= 4 then
      F.robe(g, { x = -9, y0 = -7 + i, y1 = 0, w0 = 5, w1 = 8, ramp = VERD, hem = K.GOLD, hemh = 0.2, k = -0.12 })
      tube(g, { { -16, -5 }, { -13, -3 }, { 2, -2.6 }, { 7, -4 } }, 1.4, { r1 = 3, k = -0.05 * (i - 3) })
      local mx, my = cone(g, 6, -5, -0.3, 8, 3, 6, { mat = brass(3, 0.4), k = -0.05 * (i - 3) }) mouth(g, mx, my, -0.3, 5.8, 0.55)
      lastnote(g, 9, -14, i)
      return
    end
    s, sink, mode, ba = -i, i * 3, "splay", -0.7 + i * 0.3
  end
  leg(g, x - 1, -8, 2, mode, i, { r = 1.3 }) leg(g, x + 3, -8, 1, mode, i, { r = 1.3 })
  local T = sink
  local top = { x - 1 + s * 1.6, -36 + T }
  sleeve(g, x + s, -25 + T, x + 7, -20 + T, { ramp = K.IVORY, cuff = VERD, k = -0.2, r = 1.6, bend = 2 })
  -- Corpo: dal becco giù fino al gomito, poi su nella campana.
  tube(g, { { top[1] + 6, top[2] - 1 }, { top[1] + 2, top[2] - 3 }, { top[1] - 1, top[2] - 1 }, { x - 3 + s, -28 + T }, { x - 1 - s * 0.4, -19 + T }, { x - 2, -12 + T * 0.6 }, { x + 2, -8.5 + T * 0.4 }, { x + 7, -11 + T * 0.5 } }, 1.4, { r1 = 4, mat = brass(3, 0.2) })
  g.limb { x0 = top[1] + 5, y0 = top[2] - 1, x1 = top[1] + 10, y1 = top[2] + 1.4, r0 = 2.2, r1 = 1.1, ramp = IRON, k = 0.14 }
  g.px(top[1] + 6, top[2] - 1, "#dabe74") g.px(top[1] + 6, top[2], "#b4924c")
  -- Gilè e papillon.
  g.lathe { cx = function(t) return x - 3 + s + (2 - s * 1.2) * t end, y0 = -29 + T, y1 = -15 + T, w = curve { { 0, 3.4 }, { 0.2, 5.6 }, { 1, 4.8 } }, yaw = 0.5, mat = function(u, t)
    if abs(u) < 0.16 - t * 0.06 then return K.IVORY, -0.04 end
    if abs(u) < 0.34 and floor(t * 9) % 3 == 1 then return K.GOLD, 0.1 end
    if t > 0.9 then return K.GOLD, -0.2 end
    return VERD, -0.04 - (floor(u * 6) % 2 == 0 and 0.08 or 0)
  end }
  g.ball { cx = x - 3 + s, cy = -30 + T, rx = 2, ry = 1.5, ramp = WINE, k = -0.1 } g.ball { cx = x + 0.6 + s, cy = -30 + T, rx = 2, ry = 1.5, ramp = WINE, k = -0.06 }
  local mx, my = cone(g, x + 5, -11 + T * 0.5, ba, 10, 3.8, r, { mat = brass(11, 0.3) })
  -- Chiavi di madreperla sulla curva.
  for q = 0, 2 do g.ball { cx = x + 0.5 + q * 2.6, cy = -10 + T * 0.4 + abs(q - 1) * -1.2, rx = 1.3, ramp = K.MARBLE, k = 0.12 } end
  mouth(g, mx, my, ba, r, 0.56) embers(g, mx - 1.4, my - 1, eyes)
  sleeve(g, x - 4 + s, -26 + T, x + 1, -16 + T, { ramp = K.IVORY, cuff = VERD, k = -0.06, r = 1.7, bend = -4 })
  if tag == "windup" and i == 4 then F.flare(g, mx, my, 8)
  elseif tag == "act" then sing(g, mx + 3, my + 1, i) sing(g, mx + 1, my + 9, i)
  elseif tag == "idle" and i % 2 == 0 then g.fxp(mx + 2, my - 7 - i, "#ffe9a0a0") g.fxp(mx + 3, my - 8 - i, "#dba44180")
  elseif tag == "recover" then steam(g, mx, my - 6 - i, 2.2)
  elseif tag == "death" then lastnote(g, mx - 2, my - 8, i) end
end

-- ─── Trombone: magro, sciarpa grigia, la coulisse è una lancia che si allunga ───────────────────────────────────

local function trombone(g, tag, i)
  local x, sink, a, E, eyes, mode, sc, lean = -8, 0, 0.02, 15, "open", "stand", i, 0
  if tag == "idle" then E = ({ 15, 16, 18, 16 })[i] sink = i == 3 and 1 or 0 eyes = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" sink = i % 2 == 0 and -1 or 0 a = i % 2 == 0 and -0.03 or 0.06 sc = i * 2 E = 14
  elseif tag == "windup" then mode = "crouch" x = x - i * 0.7 sink = i * 0.8 E = 15 - i * 2.6 a = -0.05 * i eyes = i == 4 and "glow" or "open" lean = -1
  elseif tag == "act" then x = x + 5 - i mode = "trail" E = 32 - i * 2 a = 0.03 eyes = "glow" sc = 6 lean = 5
  elseif tag == "recover" then x = x + 2 sink = 3 a = 0.36 E = 24 - i * 3 eyes = "half" mode = "splay" lean = 2
  elseif tag == "hit" then x = x - 3 a = -0.5 eyes = "closed" mode = "splay" lean = -2
  else
    eyes = "closed"
    if i >= 4 then
      jacket(g, -14, -6 + i, 0, 5, 7, { k = -0.28 })
      F.arm(g, { x0 = -18, y0 = -2, x1 = -7, y1 = -1, r = 1.6, ramp = K.MARBLE, k = -0.2 })
      tube(g, { { -6, -4 }, { 24, -3.4 }, { 24, -1.2 }, { -2, -1.2 } }, 1, { k = -0.05 * (i - 3) })
      local mx, my = cone(g, -8, -6, 0.1, 9, 1.8, 5.6, { mat = brass(3, 0.4), k = -0.05 * (i - 3) }) mouth(g, mx, my, 0.1, 5.4, 0.5)
      lastnote(g, 6, -12, i)
      return
    end
    sink, a, mode, E, lean = i * 3, 0.14 * i, "splay", 16 + i * 2, -i
  end
  leg(g, x - 1.5, -8, 2, mode, i, { r = 1.4 }) leg(g, x + 1.5, -8, 1, mode, i, { r = 1.4 })
  local sy = -22 + sink
  local hx, hy = x + lean, sy - 4
  local at = frame(hx, hy, a)
  local function L(a0, b0, a1, b1, rr, o) local x0, y0 = at(a0, b0) local x1, y1 = at(a1, b1) o = o or {} g.limb { x0 = x0, y0 = y0, x1 = x1, y1 = y1, r = rr, ramp = o.ramp or BRASS, k = o.k, same = o.same, butt = o.butt } end
  local gx, gy = at(E * 0.55 + 2, 3)
  sleeve(g, x + lean + 2, sy + 3, gx, gy + 1, { k = -0.3, r = 1.6 })
  jacket(g, x, sy, -6 + sink * 0.4, 4.4, 5.6, { waist = 3.4, lean = lean, sway = tag == "act" and -4 or (tag == "move" and -1.5 or 0), k = -0.28 })
  -- Curva d'accordo dietro la nuca, coulisse davanti.
  L(-6, -4, 3, -4, 1.3) L(-7.4, -3, -7.4, 1.6, 1.3, { same = true }) L(-6, 2.6, 5, 2.6, 1.3, { same = true })
  L(0, 2.6, E + 8, 2.6, 1, { k = 0.06 }) L(0, 5.8, E + 8, 5.8, 1, { k = -0.06 }) L(E + 8.6, 2.6, E + 8.6, 5.8, 1.2, { same = true })
  L(8, 2.6, 8, 5.8, 0.8, { ramp = K.MARBLE }) L(E * 0.55 + 2, 2.6, E * 0.55 + 2, 5.8, 0.9, { ramp = K.MARBLE })
  L(-1, 2.6, -1, 5.8, 0.8, { ramp = K.MARBLE })
  local x0, y0 = at(2, -4)
  local mx, my = cone(g, x0, y0, a, 9, 1.6, 6.6, { mat = brass(3, 0.3) })
  mouth(g, mx, my, a, 6.6, 0.52) embers(g, mx - 1.4, my - 1, eyes)
  -- Sciarpa grigia: un giro al collo e due code al vento.
  for q = 0, 1 do
    local w = sin(sc + q * 1.4) * 1.6
    local back = (tag == "act" and 15 or tag == "move" and 11 or 5)
    tube(g, { { hx - 3, sy + 1 }, { hx - 3 - back * 0.5, sy + 2 + q * 2 + w * 0.5 + (back < 8 and 3 or 0) }, { hx - 3 - back, sy + 3 + q * 3 + w + (back < 8 and 7 or 0) } }, 1.8, { r1 = 1.3, ramp = K.MARBLE, k = -0.16 - q * 0.1 })
  end
  g.lathe { cx = hx, y0 = sy - 1, y1 = sy + 2.6, w = curve { { 0, 3.6 }, { 0.5, 4.8 }, { 1, 4 } }, k = -0.08, mat = function(u) return K.MARBLE, -0.2 * max(0, sin(u * 8)) ^ 2 end }
  sleeve(g, x + lean - 3, sy + 4, hx + 0.5, hy + 5, { k = -0.2, r = 1.8, bend = -2 })
  local px, py = at(E + 11, 4)
  if tag == "windup" and i == 4 then F.flare(g, mx, my, 8)
  elseif tag == "act" then F.streaks(g, -38, sy - 1, 3, 10 - i * 2, 6) g.fxline(px, py, px + 5 - i, py, "#fffbe0") g.fxp(px + 1, py - 2, "#ffcf5c") g.fxp(px + 1, py + 2, "#ffcf5c")
  elseif tag == "recover" then for q = -1, 1 do g.fxp(px + q * 2, py - 2 - abs(q), "#ffe9a0b0") end
  elseif tag == "move" and i % 2 == 1 then dust(g, x - 7, 0, 1)
  elseif tag == "death" then lastnote(g, mx, my - 8, i) end
end

-- ─── Fagotto: legno rossiccio, curvo sotto il fascio di canne; ne semina una e ne nasce una Tromba ─────────────

local RED = K.ramp { "#140a10", "#2e1418", "#55251f", "#7e3e28", "#a65e34", "#cf9058", "#f0cc90" }
local function fagotto(g, tag, i)
  local x, sink, lean, eyes, mode, grow, lit = -1, 0, 0, "open", "stand", 0, 0
  if tag == "idle" then sink = ({ 0, 0, 1, 1 })[i] eyes = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" lean = i <= 2 and 1 or -0.6 sink = i % 2
  elseif tag == "windup" then lean = -i * 0.8 grow = i * 1.6 lit = i eyes = i == 4 and "glow" or "open" mode = "crouch" sink = i * 0.5
  elseif tag == "act" then lean = 4 grow = -4 lit = 4 - i eyes = "glow" sink = 1 mode = "splay"
  elseif tag == "recover" then lean = 3 grow = -4 + i sink = 3 eyes = "half" mode = "splay"
  elseif tag == "hit" then lean = -3 eyes = "closed"
  else
    eyes = "closed"
    if i >= 4 then
      F.robe(g, { x = -4, y0 = -8 + i, y1 = 0, w0 = 9, w1 = 13, ramp = K.HABIT, k = -0.12, torn = 0.2 })
      for q = 0, 3 do g.limb { x0 = -20 + q * 3, y0 = -1.4 - q % 2 * 2, x1 = -6 + q * 4, y1 = -1.4 - (q + 1) % 2 * 1.6, r = 1.3, ramp = q % 2 == 0 and BRASS or VERD, k = -0.05 * (i - 3) } end
      g.limb { x0 = 0, y0 = -4, x1 = 19, y1 = -3, r0 = 3.6, r1 = 3, mat = function(s) return (s > 0.3 and s < 0.36 or s > 0.86) and K.MARBLE or RED, 0.02 - 0.05 * (i - 3) end }
      lastnote(g, 10, -10, i)
      return
    end
    lean, sink, mode = -i * 1.2, i * 3.4, "splay"
  end
  leg(g, x - 4, -8, 2, mode, i, { r = 2.3, st = 0.6 }) leg(g, x + 4, -8, 1, mode, i, { r = 2.3, st = 0.6 })
  -- Fascio di canne sulla schiena.
  local bx, by = x - 7, -14 + sink
  for q, c in ipairs { { -6, 24, 0 }, { 4, 25, 0 }, { -3, 30, 1 }, { 2, 32, 1 }, { -1, 28, 0 }, { -5, 19, 1 } } do
    local h = c[2] + ((q == 3 or q == 4) and grow * 1.3 or grow * 0.5)
    local tx, ty = bx + c[1] * 1.7 - 3 + lean * 0.6, by - h
    g.limb { x0 = bx + c[1] * 0.6, y0 = by + 4, x1 = tx, y1 = ty, r0 = 2, r1 = 1.7, mat = function(s, _, px, py)
      if floor(s * 5) ~= floor(s * 5 + 0.14) then return VERD, 0.1 end
      if hash(px, py, q) > 0.75 + s * 0.2 then return VERD, 0 end
      return BRASS, c[3] == 1 and 0.02 or -0.12
    end }
    g.ball { cx = tx, cy = ty, rx = 1.8, ry = 1.1, ramp = lit >= 2 and (q == 3 or q == 4) and K.FIRE or IRON, k = lit >= 2 and 0.3 or -0.2 }
    if lit >= 3 and (q == 3 or q == 4) then g.fxp(tx, ty - 3, "#ffe27a") g.fxp(tx + 1, ty - 5, "#ffb040") end
  end
  -- Mantello da viandante e cinghie del fascio.
  F.robe(g, { x = x - 1, y0 = -24 + sink, y1 = -4, w0 = 8, w1 = 10.5, ramp = K.HABIT, yaw = 0.4, n = 7, k = -0.04, torn = 0.16, lean = lean * 0.6, mat = function(u, t)
    if abs(u - 0.2 + t * 0.5) < 0.12 then return K.WOOD, 0.14 end
    if t > 0.5 and t < 0.6 then return K.WOOD, 0.06 end
  end })
  -- Il corpo del fagotto: due canne affiancate che spuntano dal mantello.
  local hx, hy = x + 5 + lean, -34 + sink
  g.limb { x0 = x + 1, y0 = -12 + sink, x1 = hx - 3, y1 = hy + 2, r0 = 3.4, r1 = 3, mat = function(s) return (floor(s * 8) == 3 or floor(s * 8) == 6) and K.MARBLE or RED, -0.08 end }
  g.limb { x0 = x + 5, y0 = -10 + sink, x1 = hx, y1 = hy, r0 = 4.2, r1 = 3.6, mat = function(s, q)
    if (s > 0.28 and s < 0.33) or (s > 0.66 and s < 0.71) then return K.MARBLE, 0.1 end
    if q > 0 and q < 0.5 and s > 0.36 and s < 0.64 and floor(s * 30) % 3 == 0 then return K.MARBLE, 0.2 end
    return RED, floor(q * 3) % 2 == 0 and 0.08 or 0
  end }
  -- Bocca di legno con le braci, e l'esse d'argento con l'ancia.
  mouth(g, hx + 1.4, hy - 1, -0.5, 5.4, 0.66, RED) embers(g, hx, hy - 2, eyes)
  tube(g, { { x + 7 + lean * 0.5, -22 + sink }, { x + 11 + lean, -25 + sink }, { x + 14 + lean, -23 + sink } }, 0.9, { ramp = K.MARBLE })
  g.limb { x0 = x + 14 + lean, y0 = -23 + sink, x1 = x + 17 + lean, y1 = -21 + sink, r0 = 0.8, r1 = 1.5, ramp = K.IVORY, k = 0.1 }
  -- Mano sul bastone: una canna tagliata.
  local gx = x + 13 + (tag == "move" and STEP[i] * 0.6 or 0) + lean * 0.4
  g.limb { x0 = gx, y0 = tag == "windup" and -2 - i or -1, x1 = gx - 1, y1 = -19 + sink - (tag == "windup" and i or 0), r = 1.2, mat = function(s) return floor(s * 6) % 2 == 0 and BRASS or VERD, 0 end }
  sleeve(g, x + 4 + lean * 0.6, -20 + sink, gx - 1, -13 + sink - (tag == "windup" and i or 0), { ramp = K.HABIT, cuff = K.WOOD, r = 2, k = -0.02 })
  if tag == "windup" and i == 4 then F.flare(g, bx - 1, by - 38, 7)
  elseif tag == "act" then for q = -1, 1, 2 do local px = bx + q * 5 for j = 0, 3 do g.fxp(px + q * i, by - 30 - i * 3 + j * 2, j < 2 and "#fffbe0" or "#dba441b0") end end steam(g, bx, by - 26 - i * 2, 3) g.fxring(gx, -1, 4 + i * 4, 1 + i, "#ffe9a0c0", 0.25)
  elseif tag == "idle" and i > 2 then steam(g, bx - 3, by - 30 - i, 1.6)
  elseif tag == "move" and i % 2 == 1 then dust(g, x - 10, 0, 1)
  elseif tag == "death" then lastnote(g, hx + 3, hy - 4, i) end
end

-- ─── Leggio: ferro battuto; lo spartito aperto batte come un paio d'ali e protegge gli altri ────────────────────

local function leggio(g, tag, i)
  local x, y, f, eyes, lean, wide, feet = 0, -23, 0, "open", 0, 1, 0
  if tag == "idle" then f = ({ 0, 2, 3, 1 })[i] y = y - (i == 2 and 1 or 0) eyes = i == 4 and "half" or "open"
  elseif tag == "move" then f = ({ 6, 1, -4, 1 })[i] y = y - ({ 0, 2, 3, 1 })[i] lean = 2 feet = ({ 0, -2, -3, -1 })[i]
  elseif tag == "windup" then f = -i * 1.6 wide = 1 - i * 0.12 y = y + i * 0.6 eyes = i == 4 and "glow" or "open"
  elseif tag == "act" then f = 9 - i * 2 wide = 1.16 y = y - 3 + i eyes = "glow"
  elseif tag == "recover" then f = -5 wide = 0.86 y = y + 3 eyes = "half"
  elseif tag == "hit" then f = 4 lean = -4 eyes = "closed"
  else
    eyes = "closed"
    if i >= 4 then
      g.limb { x0 = -13, y0 = -1.4, x1 = 7, y1 = -1.8, r = 1.2, ramp = IRON, k = 0.14 }
      for q = -1, 1 do g.limb { x0 = -11, y0 = -2, x1 = -15 + q, y1 = -2 + q * 2 - 1, r = 0.9, ramp = IRON, k = 0.1 } end
      g.poly({ { 2, -3 }, { 16, -2 }, { 13, 0 }, { 0, 0 } }, K.IVORY, function(px, py) return 0.6 - (py % 2 == 0 and 0.2 or 0) - 0.06 * (i - 3) end)
      -- Un foglio plana ancora.
      local px, py = -4 + (i - 4) * 4, -15 + (i - 4) * 5
      g.poly({ { px - 4, py }, { px + 3, py - 2 }, { px + 5, py + 1 }, { px - 2, py + 3 } }, K.IVORY, function() return 0.62 end)
      return
    end
    f, y, lean = -2 - i * 2, y + i * 4, -i * 2
  end
  local fy = feet
  for _, q in ipairs { { -1, -0.2 }, { 1, 0 }, { 0.2, 0.06 } } do g.limb { x0 = x, y0 = -8 + fy, x1 = x + q[1] * 7, y1 = -1 + fy, r0 = 1.3, r1 = 1, ramp = IRON, k = 0.12 + q[2] } g.ball { cx = x + q[1] * 7, cy = -1 + fy, rx = 1.6, ry = 1.2, ramp = IRON, k = 0.2 } end
  local tx = x + lean
  g.limb { x0 = x, y0 = -7 + fy, x1 = tx, y1 = y + 4, r = 1.4, mat = function(s) return (s > 0.4 and s < 0.52) and BRASS or IRON, 0.16 end }
  -- Ali di carta: righi, note, una pagina sotto l'altra.
  local function wing(s, dv, df, len)
    local W = len * wide
    g.poly({ { tx, y + 2 }, { tx + s * W * 0.55, y - 1 - (f + df) * 0.35 }, { tx + s * W, y + 1 - (f + df) }, { tx + s * (W + 1), y - 11 - (f + df) }, { tx + s * W * 0.55, y - 13 - (f + df) * 0.35 }, { tx, y - 10 } }, K.IVORY, function(px, py)
      local t = abs(px + 0.5 - tx) / W
      local bend = t < 0.55 and (f + df) * 0.35 * t / 0.55 + t * 5 or (f + df) * (0.35 + 0.65 * (t - 0.55) / 0.45) + 2.75 - (t - 0.55) * 4
      local row = floor(py + bend - y + 40)
      local v = 0.74 - (t < 0.12 and 0.26 or 0) + (s > 0 and -0.08 or 0) + dv
      if row % 6 < 4 and row % 2 == 0 and t > 0.12 and t < 0.94 then v = v - 0.2 end
      if t > 0.15 and t < 0.92 and row % 6 < 5 and hash(floor(px - tx), row, s) > 0.9 then return IRON, 0.1 end
      return K.IVORY, v
    end)
  end
  wing(-1, -0.24, -3, 15) wing(1, -0.24, -3, 15) wing(-1, 0, 0, 17) wing(1, 0, 0, 17)
  -- Ripiano di ferro e medaglione: le braci dietro la lira.
  g.limb { x0 = tx - 9 * wide, y0 = y + 3, x1 = tx + 9 * wide, y1 = y + 3, r = 1.3, ramp = IRON, k = 0.2 }
  for s = -1, 1, 2 do g.limb { x0 = tx + s * 9 * wide, y0 = y + 3, x1 = tx + s * 10.4 * wide, y1 = y, r = 1, ramp = IRON, k = 0.2 } end
  g.ball { cx = tx + 0.5, cy = y - 3, rx = 4.6, ry = 5, ramp = BRASS } g.ball { cx = tx + 0.5, cy = y - 3, rx = 3.3, ry = 3.7, ramp = IRON, k = -0.36 }
  embers(g, tx - 1, y - 4, eyes)
  if tag == "windup" and i == 4 then F.flare(g, tx, y - 4, 8)
  elseif tag == "act" then for q = 0, 1 do g.fxring(tx, y - 3, 14 + i * 4 - q * 4, 12 + i * 3 - q * 4, q == 0 and "#c4f2dc" or "#4aa894b0", 0.4) end sing(g, tx - 11 - i * 2, y - 13, i) sing(g, tx + 9, y - 14, i)
  elseif tag == "death" then lastnote(g, tx - 1, y - 14, i) end
end

-- ─── Bombarda: cannone di ferro nero con la bocca di campana; per colpire si impenna e ricade ───────────────────

local function wheel(g, x, y, r, a, k)
  g.part()
  for py = floor(y - r), math.ceil(y + r) do for px = floor(x - r), math.ceil(x + r) do
    local dx, dy = px + 0.5 - x, py + 0.5 - y
    local d = math.sqrt(dx * dx + dy * dy)
    if d < r then
      local v = 0.44 - (dx * 0.4 + dy * 0.6) / r * 0.3 + (k or 0)
      if d > r - 1.5 then g.set(px, py, IRON, v + 0.14)
      elseif d > r - 3.4 then g.set(px, py, K.WOOD, v + 0.12)
      elseif d < 2.4 then g.set(px, py, BRASS, v + 0.24)
      else
        local s = ((math.atan(dy, dx) - a) / (PI / 4)) % 1
        if min(s, 1 - s) * PI / 4 * d < 0.75 then g.set(px, py, K.WOOD, v + 0.1) end
      end
    end
  end end
end
local function bombarda(g, tag, i)
  local x, y, a, r, eyes, spin, lit = -2, -16, -0.3, 11, "open", 0, 0
  if tag == "idle" then a = ({ -0.3, -0.32, -0.36, -0.32 })[i] eyes = i == 4 and "half" or "open"
  elseif tag == "move" then spin = i * PI / 16 y = y - (i % 2 == 0 and 1 or 0) a = i % 2 == 0 and -0.26 or -0.34
  elseif tag == "windup" then a = ({ -0.5, -0.8, -1.08, -1.24 })[i] y = y - i x = x - i * 0.6 lit = i eyes = i == 4 and "glow" or "open" r = 11 + i * 0.3
  elseif tag == "act" then a = ({ 0.3, 0.22, 0.14 })[i] y = y - 1 x = 1 r = 12 eyes = "glow"
  elseif tag == "recover" then a = i == 1 and 0.2 or 0 y = y + 1 eyes = "half"
  elseif tag == "hit" then x = x - 2 a = -0.5 eyes = "closed"
  else
    eyes = "closed"
    if i >= 4 then
      wheel(g, 14, -5, 9, 0.3, -0.1) g.clip = 0
      local mx, my = cone(g, -14, -7, 0.06, 20, 5, 9.4, { ramp = IRON, pow = 1.8, k = 0.1 - 0.04 * (i - 3), mat = function(t) return (t > 0.3 and t < 0.38 or t > 0.9) and BRASS or IRON, 0 end }) mouth(g, mx, my, 0.06, 9, 0.5)
      for q = 0, 2 do g.limb { x0 = -20 + q * 3, y0 = -1.4, x1 = -15 + q * 4, y1 = -1.4 - q, r = 1.2, ramp = K.WOOD } end
      lastnote(g, 6, -18, i)
      return
    end
    y, a = y + i * 1.2, -0.3 + i * 0.12
  end
  -- Ruota lontana, coda dell'affusto.
  wheel(g, x + 5, -10.5, 9, spin + 0.2, -0.22)
  local at = frame(x, y, a)
  g.limb { x0 = x - 1, y0 = y + 4, x1 = x - 20, y1 = -2, r0 = 3, r1 = 2.2, mat = function(s) return floor(s * 7) % 3 == 0 and IRON or K.WOOD, 0.06 end }
  -- Canna: ferro nero, fasce e bulloni d'ottone.
  local bx, by = at(-12, 0)
  g.ball { cx = bx, cy = by, rx = 6.4, ramp = IRON, k = 0.12 }
  local kx, ky = at(-19, 0) g.ball { cx = kx, cy = ky, rx = 2.4, ramp = BRASS }
  local mx, my = cone(g, bx, by, a, 27, 6.4, r, { pow = 3, mat = function(t, q)
    if (t > 0.18 and t < 0.27) or (t > 0.55 and t < 0.62) then return BRASS, floor(q * 5) % 2 == 0 and 0.1 or -0.1 end
    if t > 0.94 then return BRASS, 0.14 end
    if q > 0.2 and hash(floor(t * 12), floor(q * 4)) > 0.86 then return K.WOOD, 0 end
    return IRON, 0.12
  end })
  mouth(g, mx, my, a, r, 0.5, BRASS)
  embers(g, mx - 2, my - 1, eyes, 4)
  -- Miccia sulla culatta: arde durante la carica.
  local fx, fy = at(-9, -7)
  tube(g, { { fx, fy + 1 }, { fx - 2, fy - 3 + lit * 0.4 }, { fx - 5, fy - 4 + lit * 0.7 } }, 0.9, { ramp = K.IVORY, k = -0.2 })
  if lit > 0 then g.fxp(fx - 5 + lit, fy - 5, "#fffbe0") for q = 0, 3 do local h = q * PI / 2 + i g.fxp(fx - 5 + lit + cos(h) * 2, fy - 5 + sin(h) * 2, "#ffb040") end end
  wheel(g, x - 1, -9.5, 9.5, spin, 0)
  if tag == "windup" and i == 4 then F.flare(g, mx, my, 9)
  elseif tag == "act" then
    g.fxring(8, -1, 16 + i * 5, 3 + i, "#ffe9a0", 0.15) g.fxring(8, -1, 12 + i * 5, 2 + i, "#dba441b0", 0.3)
    dust(g, 20, i) dust(g, -18, i) steam(g, mx + 2 + i * 2, my - 6 - i * 2, 4 + i)
  elseif tag == "recover" then steam(g, mx + 1, my - 9 - i * 2, 3.4) steam(g, mx - 5, my - 11 - i * 3, 2.4)
  elseif tag == "move" and i % 2 == 1 then dust(g, x - 16, 0, 2)
  elseif tag == "death" then lastnote(g, mx - 2, my - 11, i) end
end

-- ─── Cimbasso: smalto blu notte, striscia sui gomiti; la piega bassa sfiora il pavimento ───────────────────────

local ENAMEL = K.ramp { "#060818", "#0e1434", "#1a2256", "#2a3a80", "#4460a8", "#7a9cd0", "#cfe0ee" }
local function cimbasso(g, tag, i)
  local x, y, a, r, eyes, crawl, hump = -2, 0, -0.32, 9, "open", 0, 0
  if tag == "idle" then hump = ({ 0, 0.6, 1.2, 0.6 })[i] eyes = i == 4 and "half" or "open"
  elseif tag == "move" then crawl = i hump = ({ 0, 2.4, 3, 1 })[i] a = i % 2 == 0 and -0.24 or -0.36
  elseif tag == "windup" then hump = i * 1.5 a = -0.32 - i * 0.12 r = 9 + i * 0.4 eyes = i == 4 and "glow" or "open" x = x - i * 0.6
  elseif tag == "act" then hump = -2 a = -0.1 r = 11 eyes = "glow" x = x + 1
  elseif tag == "recover" then hump = -3 a = 0.12 eyes = "half"
  elseif tag == "hit" then a = -0.8 x = x - 3 eyes = "closed"
  else
    eyes = "closed"
    if i >= 4 then
      tube(g, { { -22, -2.6 }, { -10, -3 }, { 0, -3 } }, 2.6, { ramp = ENAMEL, k = -0.05 * (i - 3) })
      F.robe(g, { x = -14, y0 = -4 + i * 0.4, y1 = 0, w0 = 6, w1 = 9, ramp = IRON, hem = K.GOLD, hemh = 0.3 })
      local mx, my = cone(g, 2, -5, 0.08, 12, 3, 7.6, { ramp = ENAMEL, k = 0.02 - 0.05 * (i - 3) }) mouth(g, mx, my, 0.08, 7.4, 0.5)
      lastnote(g, 12, -14, i)
      return
    end
    hump, a = -i * 1.4, -0.3 + i * 0.12
  end
  local en = function(s, q, px, py)
    if hash(floor(s * 9), 5) > 0.88 then return BRASS, -0.1 end
    return ENAMEL, q < -0.3 and q > -0.6 and 0.2 or 0.04
  end
  local step = tag == "move" and STEP[(crawl - 1) % 4 + 1] or 0
  local spread = (tag == "act" or tag == "recover" or tag == "death" or tag == "hit") and 3 or 0
  -- Stivali dietro, braccio lontano.
  for q = 2, 1, -1 do
    local hx = x - 14 + (q == 1 and 2 or -1)
    local fx = hx - 6 + (q == 1 and step or -step) - spread
    g.limb { x0 = hx, y0 = -7, x1 = fx, y1 = -2, r0 = 2.6, r1 = 1.8, ramp = IRON, k = q == 1 and 0.12 or -0.04 }
    g.limb { x0 = fx, y0 = -1.8, x1 = fx - 3, y1 = -2.6, r = 1.8, ramp = IRON, k = q == 1 and 0.2 or 0.04 }
  end
  sleeve(g, x + 4, -8, x + 13 - step + spread, -2, { ramp = IRON, cuff = BRASS, r = 2, k = -0.02, hr = 2.2, bend = -1, bendy = 3 })
  -- La grande ansa: dalla coda sale, si piega a terra e risale nella campana.
  tube(g, { { x - 17, -5 }, { x - 14, -12 - hump * 0.5 }, { x - 6, -16 - hump } }, 2.4, { r1 = 3, mat = en })
  tube(g, { { x - 6, -16 - hump }, { x, -13 - hump * 0.6 }, { x - 2, -6 }, { x + 3, -4.6 }, { x + 8, -8 } }, 3.2, { r1 = 4.2, mat = en })
  -- Pancera sull'ansa e valvole rotative in fila come vertebre.
  g.limb { x0 = x - 13, y0 = -8, x1 = x - 1, y1 = -8, r0 = 4, r1 = 5, mat = function(s, q) if s > 0.86 or s < 0.08 then return K.GOLD, -0.1 end return IRON, floor(s * 12) % 4 == 1 and abs(q) < 0.3 and 0.4 or 0.04 end }
  for q = 0, 2 do
    local vx, vy = x - 13 + q * 5, -15 - hump * (0.5 + q * 0.2) - q * 1.2
    g.ball { cx = vx, cy = vy, rx = 2.6, ry = 2.4, ramp = BRASS, k = 0.06 } g.px(vx - 0.5, vy - 0.5, "#30262a") g.px(vx + cos(i + q) - 0.5, vy + sin(i + q) - 0.5, "#58432c")
  end
  local mx, my = cone(g, x + 7, -8, a, 12, 4, r, { pow = 2, mat = function(t, q) if t > 0.92 then return BRASS, 0.12 end return en(t, q) end })
  mouth(g, mx, my, a, r, 0.54) embers(g, mx - 2, my - 1, eyes, 4)
  sleeve(g, x + 2, -8, x + 11 + step + spread, -1.8, { ramp = IRON, cuff = BRASS, r = 2.2, k = 0.08, hr = 2.4, bend = -2, bendy = 3 })
  if tag == "windup" then for q = 0, 2 do if i > q then g.fxp(x - 13 + q * 5, -20 - hump - q * 2, "#ffe27a") g.fxp(x - 12 + q * 5, -21 - hump - q * 2, "#ffb040") end end if i == 4 then F.flare(g, mx, my, 8) end
  elseif tag == "act" then
    for q = 0, 7 do local h = q * PI / 4 + 0.2 local d = 13 + i * 4 g.fxp(x + cos(h) * d, -10 + sin(h) * d * 0.7, "#fffbe0") g.fxp(x + cos(h) * (d - 2), -10 + sin(h) * (d - 2) * 0.7, "#ffcf5c") g.fxp(x + cos(h) * (d - 4), -10 + sin(h) * (d - 4) * 0.7, "#ac7c30b0") end
    for q = 0, 2 do steam(g, x - 13 + q * 5, -19 - i * 2 - q, 2) end
  elseif tag == "recover" then steam(g, mx, my - 8 - i * 2, 3)
  elseif tag == "move" and i % 2 == 1 then dust(g, x - 23, 0, 1)
  elseif tag == "death" then lastnote(g, mx - 2, my - 9, i) end
end

-- ─── Uscita ─────────────────────────────────────────────────────────────

local ENEMIES = {
  { "tromba", 48, 38, tromba }, { "tuba", 58, 62, tuba },
  { "cornetta", 48, 42, cornetta }, { "ottavino", 42, 48, ottavino }, { "flicorno", 62, 44, flicorno },
  { "piatti", 68, 48, piatti }, { "sassofono", 48, 54, sassofono }, { "trombone", 88, 46, trombone },
  { "fagotto", 58, 66, fagotto }, { "leggio", 58, 56, leggio }, { "bombarda", 68, 60, bombarda },
  { "cimbasso", 70, 42, cimbasso },
}

local only = app.params.only
-- Celle e tag stanno in un file solo coi nemici degli altri livelli: si leggono e si aggiungono.
local path = ROOT .. "godot/assets/anim/enemies2.json"
local f = io.open(path, "r")
local index = json.decode(f:read("a"))
f:close()
local TAGS = { { "idle", 4 }, { "move", 4 }, { "windup", 4 }, { "act", 3 }, { "recover", 2 }, { "hit", 1 }, { "death", 6 } }
local size = {}
for k, v in pairs(index.size) do size[k] = { v[1], v[2] } end
for _, e in ipairs(ENEMIES) do
  local id, w, h, draw = table.unpack(e)
  size[id] = { w, h }
  if not only or only == id then
    local strip, n = Image(w * 24, h, ColorMode.RGB), 0
    for _, t in ipairs(TAGS) do for i = 1, t[2] do
      local g = F.cell(w, h)
      draw(g, t[1], i)
      strip:drawImage(g.image(), Point(n * w, 0))
      n = n + 1
    end end
    strip:saveAs(ROOT .. "godot/assets/anim/enemy2_" .. id .. ".png")
  end
end
local tags = {}
for k, v in pairs(index.tags) do local ms = {} for q = 1, #v.ms do ms[q] = v.ms[q] end tags[k] = { from = v.from, ms = ms } end
-- Il file può essere bloccato per un attimo da un altro programma: si riprova.
local err
for _ = 1, 40 do
  f, err = io.open(path, "w")
  if f then break end
  local t0 = os.clock() while os.clock() - t0 < 0.05 do end
end
assert(f, "enemies2.json non scritto: " .. tostring(err))
f:write(json.encode({ size = size, tags = tags }))
f:close()
return "nemici del Canneto: " .. #ENEMIES
