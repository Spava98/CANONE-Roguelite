-- I nemici del Campanile Rovesciato (docs/plan/campanile-art.md §7): bronzo, legno, ferro e pietra che non sanno più da che
-- parte è il basso. Segno comune: un moncone di corda o catena che punta in su, come se qualcosa li tenesse ancora.
-- La carica si legge lì: prima di colpire la corda si tende, al colpo si allenta di scatto, nel recupero oscilla.
-- Celle e fotogrammi come navata_enemies.lua: rivolti a destra, x = 0 al centro, y = 0 i piedi; 24 fotogrammi
-- (idle 4, move 4, windup 4, act 3, recover 2, hit 1, death 6). In Aseprite: dofile di questo file (o --script).
-- La morte qui è il corpo che si affloscia e rimpicciolisce verso il buio: a farlo salire è il gioco (_draw_corpses).
-- Esce: godot/assets/anim/enemy2_<id>.png + le celle in enemies2.json, accanto a quelle degli altri livelli.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI, sqrt = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi, math.sqrt
local exp = math.exp
local hash, curve = K.hash, K.curve
local IVORY, IRON, ROPE, VERD, FIRE = K.IVORY, K.BLACK, K.HABIT, K.VERD, K.FIRE
local BRONZE = K.ramp { "#160e12", "#2c1c1a", "#4c3226", "#734b34", "#a2714a", "#d6a472", "#f8e0b8" }
local BEAM = K.ramp { "#120c10", "#2a201e", "#4a372e", "#6e5240", "#94704f", "#b8925f", "#e0c08a" }
local STONE = K.ramp { "#101318", "#242b31", "#3c464e", "#5a666e", "#7e8c92", "#a8b6b8", "#d4e0dc" }
local LEATHER = K.ramp { "#120a0c", "#2a1614", "#48281e", "#6e4028", "#96603a", "#bc8a58", "#e4c48c" }
local MOSS = K.ramp { "#0e1410", "#1c2a1c", "#30442a", "#4c6638", "#6e8a4a", "#98b068", "#ccd8a0" }
local LACQ = K.ramp { "#140a10", "#2c121c", "#4e1e2a", "#74303a", "#9a4a48", "#c4785e", "#eab88c" }
local TILE = K.ramp { "#140e12", "#2c1e22", "#4a3230", "#6a4a40", "#8c6652", "#b08a6a", "#dcbc94" }

-- ─── Pezzi comuni ───────────────────────────────────────────────────────

local STEP = { -3, 0, 3, 0 }
-- Gamba. mode: stand, walk, crouch, trail, splay. side: 1 davanti, 2 dietro.
local function leg(g, hx, hy, side, mode, i, o)
  o = o or {}
  local near, st = side == 1, (o.st or 1)
  local fx, fy, kn = hx, -0.8, 0.6
  if mode == "walk" then
    local p = (i + (near and 0 or 2) - 1) % 4 + 1
    fx, fy, kn = hx + STEP[p] * st, p == 2 and -3 or -0.8, 1.2
  elseif mode == "crouch" then fx, kn = hx + (near and 1.5 or -2) * st, 2
  elseif mode == "trail" then fx, fy, kn = hx - 6 * st, -2.5 - (near and 0 or 1.5), -1
  elseif mode == "limp" then fx, fy, kn = hx + (near and 2 or -3) * st, hy + (o.len or 6), 1.6
  elseif mode == "splay" then fx, kn = hx + (near and 4 or -4) * st, near and 1.5 or -1.5 end
  local r, dv = o.r or 1.5, near and 0 or -0.16
  local mx, my = (hx + fx) / 2 + kn, (hy + fy) / 2
  g.limb { x0 = hx, y0 = hy, x1 = mx, y1 = my, r = r, ramp = o.ramp or BEAM, k = 0.1 + dv }
  g.limb { x0 = mx, y0 = my, x1 = fx, y1 = fy, r = r, ramp = o.ramp or BEAM, k = 0.06 + dv, same = true }
  g.limb { x0 = fx - r * 0.3, y0 = fy, x1 = fx + r * 1.5, y1 = fy + 0.2, r = r * 0.95, ramp = o.boot or BEAM, k = 0.16 + dv }
end
local function frame(cx, cy, ang)
  local c, s = cos(ang), sin(ang)
  return function(a, b) return cx + c * a - s * b, cy + s * a + c * b end
end
local function quad(g, at, a0, b0, a1, b1, r, val)
  local p = {}
  for _, q in ipairs { { a0, b0 }, { a1, b0 }, { a1, b1 }, { a0, b1 } } do local x, y = at(q[1], q[2]) p[#p + 1] = { x, y } end
  g.poly(p, r, val)
end
local function path(g, at, pts, r, val)
  local p = {}
  for _, q in ipairs(pts) do local x, y = at(q[1], q[2]) p[#p + 1] = { x, y } end
  g.poly(p, r, val)
end
local function dust(g, x, i, n) for k = 0, (n or 2) do g.haze(x + k * 4 * (x < 0 and -1 or 1) - i, -1 - k % 2 - i * 0.8, 2.6 - i * 0.4, 1.6, "#96a4a6a0", 1) end end
-- Calcinacci: salgono.
local function chip(g, x, y, k) g.fxp(x, y, "#96a4a6") g.fxp(x + 1, y, "#6e7a80") if k % 2 == 0 then g.fxp(x, y + 1, "#4e5860") end end
local function eyes(g, x, y, state, gap, c1, c2)
  x, y, gap = floor(x + 0.5), floor(y + 0.5), gap or 3
  c1, c2 = c1 or "#f8e0b8", c2 or "#dba070"
  for _, d in ipairs { 0, gap } do
    g.px(x + d, y, "#080a14") g.px(x + d, y + 1, "#080a14") g.px(x + d + 1, y, "#080a14") g.px(x + d + 1, y + 1, "#080a14")
    if state == "glow" then g.px(x + d, y, "#fffbe0") g.px(x + d + 1, y, "#fffbe0") g.px(x + d, y + 1, c1) g.px(x + d + 1, y + 1, c1) g.fxp(x + d, y - 1, c2)
    elseif state == "open" then g.px(x + d + 1, y, c1) g.px(x + d + 1, y + 1, c2)
    elseif state == "half" then g.px(x + d + 1, y + 1, c2) end
  end
end
-- Il moncone che punta in su, attaccato in (x, y). chain: catena invece di corda.
local function stub(g, x, y, tag, i, len, chain)
  len = len or 9
  g.part()
  for n = 0, len + (tag == "windup" and i or 0) do
    local t = n / len
    local dx, dy = 0, -n
    if tag == "idle" then dx = sin(i * PI / 2 + t * 2) * 1.6 * t
    elseif tag == "move" then dx = -t * t * 4 + sin(i * PI + t * 3) * t
    elseif tag == "windup" then dx = (i % 2 == 0 and t > 0.3 and t < 0.8) and 0.6 or 0
    elseif tag == "act" then dx, dy = -sin(t * PI * 0.8) * (3 + i) - t * 2, -sin(t * PI * 0.72) * len * 0.6
    elseif tag == "recover" then dx = (i == 1 and 1 or -1) * t * t * 4 dy = -n * 0.9
    elseif tag == "hit" then dx = t * t * 5
    else dx, dy = -sin(t * PI * 0.6) * len * 0.6, -sin(t * PI) * len * 0.35 + t * t * len * 0.5 end
    local px, py = x + dx, y + dy
    if chain then
      if n % 3 ~= 2 then g.px(px, py, n % 3 == 0 and "#a0b8c0" or "#647690") g.px(px + 1, py, n % 3 == 0 and "#647690" or "#262e4a") else g.px(px + 0.5, py, "#3e4a68") end
    else
      g.px(px, py, n % 3 == 0 and "#e0cc92" or "#ac965c") g.px(px + 1, py, n % 3 == 1 and "#ac965c" or "#584a30")
      if n >= len - 1 then g.px(px + (n % 2 == 0 and -1 or 2), py - 1, "#ac965c") end
    end
  end
end
-- Solido di rotazione inclinato: asse da (x, y) verso il basso, ruotato di `ang`; w(t) semilarghezza; mat(u, t) → scala, dv.
local function turned(g, x, y, ang, h, w, mat, k)
  g.part()
  local c, s = cos(ang), sin(ang)
  local R = h + 14
  for py = floor(y - R), floor(y + R) do for px = floor(x - R), floor(x + R) do
    local dx, dy = px + 0.5 - x, py + 0.5 - y
    local a, b = c * dx + s * dy, -s * dx + c * dy
    if b >= 0 and b < h then
      local t = b / h
      local hw = w(t)
      local u = a / hw
      if u > -1 and u < 1 then
        local nz = sqrt(1 - u * u)
        local v = 0.1 + 0.78 * max(0, -0.52 * u * c - 0.44 * u * s + 0.74 * nz)
        local r, dv = mat(u, t)
        if r then g.set(px, py, r, v + (dv or 0) + (k or 0)) end
      end
    end
  end end
end
local BELLW = curve { { 0, 0.4 }, { 0.1, 0.58 }, { 0.4, 0.66 }, { 0.7, 0.8 }, { 0.9, 0.98 }, { 1, 1 } }
-- Bronzo di campana: lucido (una striscia di luce netta, il resto scuro), cordoni, labbro acceso, qualche colata di verderame.
local function bronze(u, t, seed)
  local shine = exp(-((u + 0.36) / 0.13) ^ 2) * 0.3 - 0.1 + exp(-((u - 0.62) / 0.1) ^ 2) * 0.12
  if (t > 0.16 and t < 0.23) or (t > 0.7 and t < 0.77) then return BRONZE, shine - 0.24 end
  if t > 0.9 then return BRONZE, shine + 0.16 end
  local c = floor((u + 1) * 6)
  if hash(c, seed or 1) > 0.66 and t > 0.76 and t < 0.92 or hash(c, seed or 1, 2) > 0.8 and t < 0.2 + hash(c, 5) * 0.2 then return VERD, -0.02 end
  return BRONZE, shine
end
-- Campana: cima in (x, y), alta h, larga w (semilarghezza alla bocca). `mouth`: si vede dentro.
local function bell(g, x, y, ang, h, w, o)
  o = o or {}
  local at = frame(x, y, ang)
  if o.mouth then
    local mx, my = at(0, h)
    g.part()
    for a = 0, 119 do local q = a / 120 * PI * 2 for r = 0, 9 do local px, py = at(cos(q) * w * r / 9, h + sin(q) * w * 0.3 * r / 9) g.set(floor(px), floor(py), r > 7 and BRONZE or IRON, r > 7 and 0.86 or 0.04) end end
  end
  turned(g, x, y, ang, h, function(t) return BELLW(t) * w end, function(u, t) return bronze(u, t, o.seed) end, o.k)
  local cx, cy = at(0, -1) g.ball { cx = cx, cy = cy, rx = w * 0.3, ry = w * 0.26, ramp = BRONZE, k = 0.06 }
end
-- Onda di bronzo di chi colpisce a terra.
local function boom(g, x, y, i, r) for q = 0, 2 do g.fxring(x, y, r + i * 4 + q * 3, (r + i * 4 + q * 3) * 0.3, q == 0 and "#f8e0b8" or (q == 1 and "#dba070c0" or "#9a6a4890"), q * 0.2) end end

-- ─── Rintocco: campanella con le gambe, corre inclinata. Si piega indietro e dà una testata ────────────────────

local function rintocco(g, tag, i)
  local x, y, a, mode, e, clap = 0, -22, 0, "stand", "open", 0
  if tag == "idle" then y = y + ({ 0, 0.4, 1, 0.4 })[i] a = ({ 0.03, 0, -0.03, 0 })[i] clap = ({ 1, 0, -1, 0 })[i] e = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" a = 0.3 x = 2 y = y + (i % 2 == 0 and -1.4 or 0) clap = i % 2 == 0 and 3 or -3
  elseif tag == "windup" then mode = "crouch" a = -i * 0.17 x = -i * 0.8 y = y + i * 0.8 clap = i * 0.8 e = i == 4 and "glow" or "open"
  elseif tag == "act" then mode = "trail" a = ({ 1.05, 1.2, 1.1 })[i] x = -4 + i y = -13 clap = -3 e = "glow"
  elseif tag == "recover" then mode = "splay" a = i == 1 and 0.24 or -0.16 y = y + 3 - i clap = i == 1 and -3 or 3 e = "half"
  elseif tag == "hit" then x = -4 a = -0.5 mode = "splay" e = "none" clap = 4
  else mode, e, a, y, clap = "limp", "none", -0.14 * i, -21, 3 end
  local at = frame(x, y, a)
  local lx, ly = at(-3, 15) local rx, ry = at(3.4, 15)
  leg(g, lx, min(ly, -5), 2, mode, i, { r = 1.4 }) leg(g, rx, min(ry, -5), 1, mode, i, { r = 1.4 })
  -- Battaglio che spunta dalla bocca.
  local c0x, c0y = at(0, 13) local c1x, c1y = at(clap, 18.4) g.limb { x0 = c0x, y0 = c0y, x1 = c1x, y1 = c1y, r = 0.8, ramp = IRON, k = 0.2 } g.ball { cx = c1x, cy = c1y, rx = 1.9, ramp = IRON, k = 0.26 }
  bell(g, x, y, a, 16, 9.4, { seed = 3 })
  local ex, ey = at(0.6, 7.4) eyes(g, ex, ey, e, 4)
  local sx, sy = at(0, -3) stub(g, sx, sy, tag, i, 8)
  if tag == "windup" then if i == 4 then F.flare(g, sx + 2, sy + 1, 4) end
  elseif tag == "act" then
    for q = -1, 1 do g.fxline(-19 + i * 2, -13 + q * 5, -11 + i, -13 + q * 4, q == 0 and "#f8e0b8c0" or "#dba07090") end
    local hx, hy = at(0, -4) for q = 0, 1 do g.fxring(hx + 1, hy, 2 + i * 2 + q * 3, 4 + i * 2 + q * 3, q == 0 and "#f8e0b8" or "#dba07090", 0.3) end
  elseif tag == "recover" then for q = 0, 2 do local t = q * 2.1 + i * 1.4 g.fxp(x + cos(t) * 8, y - 3 + sin(t) * 2, "#f8e0b8") end
  elseif tag == "move" and i % 2 == 1 then dust(g, -9, 0, 1) end
end

-- ─── Cupola: un tetto con le gambe. Si solleva sulle colonne e crolla ──────────────────────────────────────────

local function cupola(g, tag, i)
  local x, base, a, mode, e, lift = 0, -10, 0, "stand", "open", 0
  local cross = 0.24
  if tag == "idle" then base = base + ({ 0, 0.5, 1, 0.5 })[i] e = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" a = ({ 0.05, 0, -0.05, 0 })[i] base = base + (i % 2 == 0 and -1.4 or 0) cross = 0.24 + a * 2
  elseif tag == "windup" then base = base - i * 3.4 a = (i % 2 == 0 and 0.02 or -0.02) e = i == 4 and "glow" or "open" cross = 0.24 - i * 0.05
  elseif tag == "act" then base = -1 e = "glow" cross = 0.44 - i * 0.05
  elseif tag == "recover" then base = -2 - i * 2.4 e = "half" cross = 0.34
  elseif tag == "hit" then x = -2 a = -0.06 e = "none"
  else base, a, e, mode, cross = -11, -0.05 * i, "none", "limp", 0.24 + i * 0.12 end
  local at = frame(x, base, a)
  -- Quattro colonne: due dietro, due davanti.
  if base < -2.6 then
    for _, q in ipairs { { -13, 2 }, { 13, 2 }, { -19, 1 }, { 19, 1 } } do
      local hx, hy = at(q[1], 0)
      local p = (i + (q[1] > 0 and 0 or 2) + q[2] - 1) % 4 + 1
      local fx, fy = hx, -1
      if mode == "walk" then fx, fy = hx + STEP[p] * 0.8, p == 2 and -3.4 or -1 elseif mode == "limp" then fx, fy = hx + (q[1] > 0 and 2 or -2), hy + 8 end
      local dv = q[2] == 2 and -0.2 or 0
      g.limb { x0 = hx, y0 = hy - 1, x1 = fx, y1 = fy - 1, r = 2.7, k = 0.04 + dv, mat = function(_, w) return STONE, abs(w) < 0.24 and 0.12 or 0 end }
      g.limb { x0 = fx - 2.6, y0 = fy, x1 = fx + 3, y1 = fy, r = 1.7, ramp = STONE, k = 0.14 + dv }
    end
  end
  -- Tamburo con due finestre ad arco: gli occhi.
  turned(g, select(1, at(0, -13)), select(2, at(0, -13)), a, 14, function(t) return t > 0.8 and 27 or (t < 0.14 and 25.6 or 24) end, function(u, t)
    if t > 0.8 then return STONE, 0.16 end if t < 0.14 then return STONE, 0.1 end
    return STONE, (floor(t * 14) % 5 == 0 or (floor((u + 1) * 9) + floor(t * 14 / 5)) % 4 == 0) and -0.12 or 0.02
  end)
  for _, d in ipairs { -3, 10 } do
    local wx, wy = at(d, -11) wx, wy = floor(wx), floor(wy)
    for yy = 0, 8 do for xx = 0, 6 do if not (yy == 0 and (xx < 2 or xx > 4)) and not (yy == 1 and (xx < 1 or xx > 5)) then
      local edge = xx == 0 or xx == 6 or yy == 0 or yy == 1 and (xx == 1 or xx == 5)
      g.px(wx + xx, wy + yy, edge and "#96a4a6" or "#080a14")
      if not edge and e ~= "none" and yy > (e == "half" and 5 or 2) and yy < 8 and xx > 1 and xx < 6 then g.px(wx + xx, wy + yy, e == "glow" and (yy < 5 and "#fffbe0" or "#f8e0b8") or (yy < 5 and "#dba070" or "#6a4630")) end
    end end end
    g.px(wx + 3, wy + 5, "#080a14") if e == "glow" or e == "open" then g.px(wx + 4, wy + 5, "#080a14") g.px(wx + 4, wy + 4, "#080a14") g.px(wx + 3, wy + 4, "#080a14") end
  end
  -- Calotta: costoloni, scaglie di tegole, metà ancora in rame verde.
  local cx, cy = at(0, -38)
  local W = curve { { 0, 3 }, { 0.08, 8 }, { 0.24, 15.4 }, { 0.5, 22 }, { 0.8, 25.6 }, { 1, 26.4 } }
  turned(g, cx, cy, a, 26, W, function(u, t)
    local lon = math.asin(u) / (PI / 2)
    local rib = abs((lon * 3 + 3.5) % 1 - 0.5)
    if rib > 0.42 then return VERD, 0.16 end
    if lon < 0.1 + 0.2 * sin(t * 9) then
      local row = floor(t * 9) return VERD, -0.02 - ((t * 9) % 1 > 0.8 and 0.14 or 0) - ((lon * 12 + row * 0.5) % 1 < 0.14 and 0.08 or 0)
    end
    local row = floor(t * 10)
    if hash(floor(lon * 12 + row * 0.5), row, 5) > 0.92 then return IRON, -0.2 end
    return TILE, 0.06 - ((t * 10) % 1 > 0.76 and 0.2 or 0) - ((lon * 12 + row * 0.5) % 1 < 0.16 and 0.12 or 0)
  end)
  -- Lanternino, croce storta e catena.
  local lx, ly = at(0, -44) turned(g, lx, ly, a, 8, function(t) return t < 0.2 and 5 or (t > 0.85 and 5.4 or 3.6) end, function(u, t) if t > 0.3 and t < 0.8 and abs(u) < 0.4 then return IRON, -0.3 end return STONE, 0.1 end)
  local kx, ky = at(0, -45) local ct = frame(kx, ky, a + cross)
  local c1, c2 = ct(0, 0) local c3, c4 = ct(0, -11) g.limb { x0 = c1, y0 = c2, x1 = c3, y1 = c4, r = 1.1, ramp = IRON, k = 0.32 }
  c1, c2 = ct(-4, -7.4) c3, c4 = ct(4, -7.4) g.limb { x0 = c1, y0 = c2, x1 = c3, y1 = c4, r = 1.1, ramp = IRON, k = 0.36, same = true }
  c3, c4 = ct(0, -12) stub(g, c3, c4, tag, i, 10, true)
  if tag == "windup" then
    for q = 0, i * 2 do chip(g, x - 22 + (q * 17) % 44, base + 2 - (q * 5) % 8 - i, q) end
    if i >= 3 then g.fxring(x, -1, 30 - i * 2, 6, "#dba070a0", 0.4) end
  elseif tag == "act" then
    boom(g, x, -1, i, 27) for q = 0, 7 do chip(g, x - 32 + q * 9, -6 - (q * 7) % 13 - i * 4, q) end dust(g, 30, i) dust(g, -30, i)
  elseif tag == "recover" then for q = 0, 4 do chip(g, x - 26 + q * 13, -16 - (q * 7) % 9 - i * 8, q) end
  elseif tag == "move" and i % 2 == 1 then dust(g, i == 1 and 20 or -24, 0, 1) end
end

-- ─── Campanella: campanella da altare, sta sul manico con la bocca in su, trema sempre ─────────────────────────

local function campanella(g, tag, i)
  local x, y, a, e = (i % 2 == 0) and 0.6 or -0.6, 0, 0, "open"
  local clap = i % 2 == 0 and 2 or -2
  if tag == "idle" then a = i % 2 == 0 and 0.05 or -0.05 e = i == 4 and "half" or "open"
  elseif tag == "move" then y = ({ 0, -4, -5, -2 })[i] a = ({ 0.1, 0.2, 0.06, -0.06 })[i]
  elseif tag == "windup" then x = (i % 2 == 0 and 1 or -1) * (0.6 + i * 0.3) a = (i % 2 == 0 and 0.1 or -0.12) - i * 0.05 e = i == 4 and "glow" or "open" clap = i % 2 == 0 and 5 or -5
  elseif tag == "act" then a = 0.5 - i * 0.1 x = 1 e = "glow" clap = 7
  elseif tag == "recover" then a = i == 1 and 0.2 or 0.08 e = "half" clap = 4
  elseif tag == "hit" then x = -4 a = -0.45 e = "none" clap = -7
  else a, e, clap = 0.16 * i, "none", 6 end
  -- Il perno è la punta del manico: l'asse va in su, quindi la campana è disegnata capovolta.
  local at = frame(x, y - 1, a)
  local up = a + PI
  -- Manico tornito di legno.
  turned(g, x, y - 0.4, up, 12, curve { { 0, 1.8 }, { 0.2, 3.2 }, { 0.45, 1.8 }, { 0.7, 2.8 }, { 1, 2 } }, function(u, t) return BEAM, (t > 0.4 and t < 0.5) and -0.16 or 0.12 end)
  local bx, by = at(0, -11)
  -- Bocca aperta verso l'alto: prima il dentro e il battaglio, poi il bronzo davanti.
  local mx, my = at(0, -28)
  g.part()
  local rim = frame(mx, my, a)
  for q = 0, 159 do local w = q / 160 * PI * 2 for r = 0, 9 do local px, py = rim(cos(w) * r, sin(w) * r * 0.32) g.set(floor(px), floor(py), r > 7.6 and BRONZE or IRON, r > 7.6 and 0.9 or 0.06) end end
  local c0x, c0y = at(0, -20) local c1x, c1y = at(clap * 0.7, -33) g.limb { x0 = c0x, y0 = c0y, x1 = c1x, y1 = c1y, r = 0.9, ramp = IRON, k = 0.26 } g.ball { cx = c1x, cy = c1y, rx = 2.2, ramp = IRON, k = 0.32 }
  stub(g, c1x, c1y - 2, tag, i, 7)
  turned(g, bx, by, up, 17, function(t) return BELLW(t) * 9.2 end, function(u, t) return bronze(-u, t, 8) end)
  local ex, ey = at(0.4, -21) eyes(g, ex, ey, e, 4)
  -- Nastro da altare annodato al collo.
  local nx, ny = at(0, -11.6)
  g.limb { x0 = nx - 3.4, y0 = ny, x1 = nx + 3.4, y1 = ny + sin(a) * 4, r = 1.3, ramp = K.WINE, k = 0.16 }
  for s = 0, 1 do local w = sin(i * PI / 2 + s) * 1.6 g.limb { x0 = nx - 3 , y0 = ny, x1 = nx - 7 + w + s * 2, y1 = ny + 5 + s * 2.4, r0 = 1.2, r1 = 0.8, ramp = K.WINE, k = 0.1 - s * 0.14 } end
  if tag == "idle" or tag == "windup" then
    local n = tag == "windup" and i or 1
    for s = -1, 1, 2 do for q = 1, n do g.fxline(mx + s * (10 + q * 2), my - 2 + q, mx + s * (10 + q * 2), my + 2 + q, q % 2 == i % 2 and "#f8e0b8c0" or "#dba07080") end end
    if tag == "windup" and i == 4 then F.flare(g, mx, my - 3, 4) end
  elseif tag == "act" then
    for q = -1, 1 do local w = q * 0.45 local d = 4 + i * 3 F.note(g, mx + cos(w) * d + 3, my + sin(w) * d + 3, "#fffbe0", "#dba070") end
    g.fxring(mx + 2, my, 5 + i * 2, 5 + i * 2, "#f8e0b8b0", 0.4)
  elseif tag == "move" and i == 1 then dust(g, -4, 0, 1) end
end

-- ─── Lancetta: caduta dal quadrante, cammina in punta. Si allinea e fa una stoccata ────────────────────────────

local function lancetta(g, tag, i)
  -- (px, py) è l'anello, `a` la direzione della punta (PI/2 = in giù).
  local px, py, a, e = 0, -34, PI / 2, "open"
  if tag == "idle" then a = PI / 2 + ({ 0.05, 0, -0.05, 0 })[i] px = -({ 0.05, 0, -0.05, 0 })[i] * -30 e = i == 4 and "half" or "open"
  elseif tag == "move" then local s = ({ 0.34, 0.12, -0.3, -0.1 })[i] a = PI / 2 + s px = s * 26 py = -32 - (i % 2 == 0 and 3 or 0)
  elseif tag == "windup" then a = PI / 2 * (1 - ({ 0.3, 0.64, 0.92, 1 })[i]) px = -i * 3 - 2 py = -34 + i * 4.2 e = i == 4 and "glow" or "open"
  elseif tag == "act" then a = 0 px = -5 + ({ 4, 2, 0 })[i] py = -17 e = "glow"
  elseif tag == "recover" then a = i == 1 and 0.5 or 1.05 px = -8 + i * 3 py = -20 - i * 5 e = "half"
  elseif tag == "hit" then a = PI / 2 - 0.5 px = -11 py = -31 e = "none"
  else a, px, py, e = PI / 2 - 0.2 * i, -4, -30, "none" end
  local at = frame(px, py, a)
  local val = function(b) return b < 0 and 0.78 or 0.42 end
  -- Asta di ferro brunito, voluta traforata, punta a foglia. Il lato in alto prende la luce.
  local function shaded(pts, r, hi, lo) path(g, at, pts, r, function(x, y) local dx, dy = x + 0.5 - px, y + 0.5 - py local b = -sin(a) * dx + cos(a) * dy return b < 0 and hi or lo end) end
  shaded({ { 3, -1.7 }, { 22, -1.1 }, { 22, 1.1 }, { 3, 1.7 } }, IRON, 0.86, 0.5)
  shaded({ { 12, 0 }, { 15, -4.6 }, { 20, -3.4 }, { 22, -1 }, { 22, 1 }, { 20, 3.4 }, { 15, 4.6 } }, IRON, 0.94, 0.56)
  for _, d in ipairs { -1, 1 } do for q = 15, 18 do local hx, hy = at(q, d * 2) g.px(hx, hy, "#080a14", true) end end
  shaded({ { 21, -2.4 }, { 25, -2 }, { 34, 0 }, { 25, 2 }, { 21, 2.4 } }, BRONZE, 0.94, 0.5)
  -- Coda con contrappeso e l'anello: dentro c'è l'occhio.
  local t0x, t0y = at(-4, 0) local t1x, t1y = at(-9, 0) g.limb { x0 = t0x, y0 = t0y, x1 = t1x, y1 = t1y, r0 = 1.4, r1 = 2.2, ramp = BRONZE, k = 0.1 }
  g.ball { cx = px, cy = py, rx = 5.4, ramp = BRONZE, k = 0.1 } g.ball { cx = px, cy = py, rx = 3.6, ramp = IRON, k = -0.4 }
  local gx, gy = floor(px + cos(a) * 0.8), floor(py + sin(a) * 0.8)
  if e == "half" then for q = -1, 1 do g.px(gx + q, gy, "#dba070") end
  elseif e ~= "none" then for yy = -1, 1 do for xx = -1, 1 do if abs(xx) + abs(yy) < 2 then g.px(gx + xx, gy + yy, e == "glow" and "#fffbe0" or "#f8e0b8") end end end g.px(gx + floor(cos(a) + 0.5), gy + floor(sin(a) + 0.5), e == "glow" and "#dba070" or "#080a14") end
  -- Gambette sottili, piegate come un compasso, solo quando sta in piedi.
  local sx, sy = at(-7, 0) stub(g, sx, tag == "act" and sy - 1 or min(sy, py - 4), tag, i, 7, true)
  if tag == "windup" then
    if i >= 2 then for q = 0, i * 3 do local fx, fy = at(36 + q * 2, 0) if q % 2 == 0 then g.fxp(fx, fy, "#f8e0b8a0") end end end
    if i == 4 then local fx, fy = at(33, 0) F.flare(g, fx, fy, 3) end
  elseif tag == "act" then
    for q = -1, 1 do g.fxline(px - 14 - i * 2, py + q * 3, px - 6 - i, py + q * 3, "#f8e0b8b0") end
    g.fxline(30 + i, py, 37, py, "#fffbe0") for s = -1, 1, 2 do g.fxline(28 + i * 2, py + s * (2 + i), 35, py + s * (3 + i * 2), "#dba070") end
  elseif tag == "move" and i % 2 == 1 then local fx = at(34, 0) g.fxp(fx - 2, -1, "#96a4a6") g.fxp(fx + 2, -2, "#6e7a80") end
end

-- ─── Pendolo: una cassa d'orologio che non è mai stata ferma un secondo ────────────────────────────────────────

local function pendolo(g, tag, i)
  local x, base, a, mode, e, sw = -2, -9, 0, "stand", "open", 0
  if tag == "idle" then sw = ({ 0.62, 0, -0.62, 0 })[i] a = -sw * 0.05
  elseif tag == "move" then mode = "walk" sw = ({ 0.7, 0, -0.7, 0 })[i] a = 0.06 - sw * 0.1 base = base + (i % 2 == 0 and -1 or 0)
  elseif tag == "windup" then mode = "crouch" sw = 0.4 + i * 0.36 a = -i * 0.05 base = base + i * 0.5 e = i == 4 and "glow" or "open"
  elseif tag == "act" then mode = "trail" sw = ({ -0.8, -1.35, -1.6 })[i] a = 0.28 x = 0 e = "glow"
  elseif tag == "recover" then mode = "splay" sw = i == 1 and -0.5 or 0.36 a = 0.1 base = base + 2 e = "half"
  elseif tag == "hit" then x = -4 a = -0.2 sw = 0.9 mode = "splay" e = "none"
  else mode, e, a, sw, base = "limp", "none", -0.1 * i, 0.2 * i, -10 end
  leg(g, x - 4.4, base, 2, mode, i, { r = 1.6 }) leg(g, x + 4.4, base, 1, mode, i, { r = 1.6 })
  local at = frame(x, base, a)
  -- Cassa: fianchi, zoccolo, vetro aperto con il buio dentro, timpano.
  quad(g, at, -9, -30, 9, 1, BEAM, function(px, py) return 0.5 + (hash(px // 2, 3) - 0.5) * 0.12 end)
  quad(g, at, -6, -15, 6, -2, IRON, function() return 0.02 end)
  quad(g, at, -10.4, -1.4, 10.4, 2, BEAM, function() return 0.7 end)
  path(g, at, { { -11, -29 }, { 0, -37 }, { 11, -29 } }, BEAM, function(px, py) return px < x and 0.8 or 0.54 end)
  quad(g, at, -11, -30, 11, -28, BEAM, function() return 0.84 end)
  -- Quadrante: due occhi e, per naso, le lancette ferme.
  local fx, fy = at(0, -21.6)
  g.ball { cx = fx, cy = fy, rx = 7, ramp = BRONZE, k = 0.06 } g.ball { cx = fx, cy = fy, rx = 5.8, mat = function(_, v) return IVORY, 0.06 end }
  for q = 0, 11 do local w = q / 12 * PI * 2 g.px(fx - 0.5 + cos(w) * 4.8, fy - 0.5 + sin(w) * 4.8, "#84706c", true) end
  eyes(g, fx - 3, fy - 2, e, 4) g.px(fx, fy + 1, "#3a221c") g.px(fx, fy + 2, "#3a221c") g.px(fx + 1, fy + 2, "#3a221c")
  -- Il pendolo: perno dentro la cassa, il disco esce da sotto.
  local p0x, p0y = at(0, -13)
  local len = tag == "act" and 19 or 14
  local dx, dy = p0x - sin(sw) * len, p0y + cos(sw) * len
  dy = min(dy, -4)
  g.limb { x0 = p0x, y0 = p0y, x1 = dx, y1 = dy, r = 0.9, ramp = BRONZE, k = 0.24 }
  g.ball { cx = dx, cy = dy, rx = 5.2, mat = function(u, v) local r = sqrt(min(1, v * v + sin(u) ^ 2)) return BRONZE, (r > 0.5 and r < 0.66) and -0.16 or 0.16 end }
  g.px(dx - 2, dy - 2, "#fffbe0") g.px(dx - 1, dy - 3, "#fffbe0")
  local sx, sy = at(0, -36) stub(g, sx, sy, tag, i, 9, true)
  if tag == "windup" then if i == 4 then F.flare(g, dx, dy, 6) end for q = 1, i do g.fxp(dx + cos(sw) * 2 + q, dy + 7 + q, "#dba070a0") end
  elseif tag == "act" then
    for q = 0, 12 do local w = 1.7 - q / 12 * (1.7 - sw) for r = 0, 2 do g.fxp(p0x - sin(w) * (len + 1 - r * 2), min(-1, p0y + cos(w) * (len + 1 - r * 2)), r == 0 and "#f8e0b8c0" or "#dba07070") end end
  elseif tag == "move" and i % 2 == 1 then dust(g, -9, 0, 1) end
end

-- ─── Batacchio: un pugno di ferro più grande di chi lo porta ───────────────────────────────────────────────────

local function batacchio(g, tag, i)
  local x, sink, lean, mode, e = -10, 0, 0, "stand", "open"
  local bx, by = 13, -10
  if tag == "idle" then sink = ({ 0, 0.5, 1, 0.5 })[i] e = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" sink = i % 2 == 0 and -1 or 0 lean = 2 bx = 12 + ({ 1, 0, -1, 0 })[i] by = -11 - (i % 2 == 0 and 1 or 0)
  elseif tag == "windup" then mode = "splay" lean = -i * 0.8 bx = ({ 11, 5, -4, -8 })[i] by = ({ -22, -37, -45, -47 })[i] e = i == 4 and "glow" or "open"
  elseif tag == "act" then mode = "splay" lean = 5 sink = 3 bx, by = 17, -9.4 e = "glow"
  elseif tag == "recover" then mode = "splay" lean = 4 - i sink = 4 - i bx, by = 16, -9.6 e = "half"
  elseif tag == "hit" then x = -12 lean = -3 e = "none"
  else mode, e, sink, lean, bx, by = "limp", "none", -1, -i * 0.5, 13, -12 - i end
  leg(g, x - 4, -8 + sink * 0.5, 2, mode, i, { r = 2.2, ramp = LEATHER, boot = IRON, st = 0.8, len = 7 }) leg(g, x + 4, -8 + sink * 0.5, 1, mode, i, { r = 2.2, ramp = LEATHER, boot = IRON, st = 0.8, len = 7 })
  local sx, sy = x + lean, -22 + sink
  -- Gambo del battaglio: dalla spalla al pugno; dietro il corpo se è alzato.
  local function arm()
    g.limb { x0 = sx + 2, y0 = sy + 3, x1 = bx, y1 = by, r0 = 2.6, r1 = 3.8, mat = function(s) return IRON, (s > 0.3 and s < 0.38) and 0.4 or 0.2 end }
  end
  local function fist()
    -- La testa del battaglio: palla ammaccata, anello di bronzo, nocche.
    g.ball { cx = bx, cy = by, rx = 10.4, ry = 9.8, mat = function(u, v) return IRON, 0.14 + (hash(floor(u * 3), floor(v * 4), 7) - 0.5) * 0.1 end }
    for q = -1, 2 do g.ball { cx = bx + 6.4, cy = by - 3.2 + q * 3.9, rx = 2.8, ry = 2.2, ramp = IRON, k = 0.22 - q * 0.05 } end
    g.px(bx - 4, by - 6, "#e0ecec") g.px(bx - 3, by - 7, "#e0ecec") g.px(bx - 5, by - 5, "#a0b8c0")
    local a = math.atan(by - sy, bx - sx)
    for q = -7, 7 do local px, py = bx - cos(a) * 8.6 - sin(a) * q * 0.7, by - sin(a) * 8.6 + cos(a) * q * 0.7 g.px(px, py, q < 0 and "#eabb8a" or "#9a6a48") g.px(px - cos(a), py - sin(a), q < 0 and "#c98d60" or "#6a4630") end
  end
  local over = tag == "windup" and i >= 2
  if over then arm() end
  -- Corpo piccolo di cuoio, cinghie, gobba.
  g.ball { cx = x + lean * 0.6, cy = -14 + sink, rx = 8.4, ry = 8.6, mat = function(u, v) if abs(u - 0.2 - v * 0.6) < 0.14 then return IRON, 0.2 end if v > 0.44 and v < 0.64 then return IRON, 0.24 end return LEATHER, 0.04 end }
  g.ball { cx = x + lean - 3, cy = sy + 1, rx = 5.4, ry = 5, ramp = LEATHER, k = 0.04 }
  -- Testa: cappuccio di cuoio, due occhi bassi.
  g.ball { cx = sx + 1.6, cy = sy - 3, rx = 5.4, ry = 5.4, mat = function(u, v) return LEATHER, abs(u) < 0.1 and v < 0 and -0.2 or 0.12 end }
  eyes(g, sx + 2, sy - 3, e, 3)
  if not over then arm() end
  fist()
  F.arm(g, { x0 = sx - 1, y0 = sy + 5, x1 = (sx + bx) / 2, y1 = (sy + by) / 2 + 3, r = 2.2, ramp = LEATHER, hand = LEATHER, hr = 2.2, bend = 1, k = 0.08 })
  stub(g, sx - 2, sy - 7, tag, i, 9, true)
  if tag == "windup" then if i == 4 then F.flare(g, bx, by, 11) end
  elseif tag == "act" then boom(g, bx, -1, i, 11) for q = 0, 5 do chip(g, bx - 14 + q * 6, -6 - (q * 7) % 11 - i * 4, q) end dust(g, bx + 13, i)
  elseif tag == "recover" then for q = 0, 3 do chip(g, bx - 10 + q * 7, -16 - q % 2 * 6 - i * 7, q) end
  elseif tag == "move" and i % 2 == 1 then dust(g, -18, 0, 1) end
end

-- ─── Gargolla: era una grondaia, sputa ancora. Allarga le ali e scende in picchiata ────────────────────────────

local function gargolla(g, tag, i)
  local x, y, open, e, mode, n1, spit = -3, -13, 0.12, "open", "perch", { 11, -27 }, 0
  if tag == "idle" then y = y + ({ 0, 0.4, 0.9, 0.4 })[i] n1[2] = n1[2] + ({ 0, 0.5, 1, 0.5 })[i] open = 0.1 + i % 2 * 0.05 e = i == 4 and "half" or "open"
  elseif tag == "move" then y = y - ({ 0, 4, 2, 0 })[i] open = ({ 0.2, 0.8, 0.44, 0.2 })[i] n1 = { 13, -26 - ({ 0, 3, 2, 0 })[i] } mode = i == 2 and "tuck" or "perch"
  elseif tag == "windup" then y = y - i * 1.2 + (i == 1 and 2 or 0) open = i / 4 n1 = { 9 - i, -29 - i * 1.6 } e = i == 4 and "glow" or "open"
  elseif tag == "act" then x = -2 y = -14 open = 0.62 + i % 2 * 0.12 n1 = { 19, -12 } mode = "tuck" e = "glow" spit = i
  elseif tag == "recover" then y = -10.4 open = i == 1 and 0.5 or 0.3 n1 = { 12, -14 - i * 3 } e = "half"
  elseif tag == "hit" then x = -6 open = 0.7 n1 = { 6, -32 } e = "none"
  else y, open, n1, e, mode = -14, 0.5 - i * 0.06, { 12, -16 + i }, "none", "tuck" end
  local flat = tag == "act"
  -- Ali di pietra: due dita e la membrana scheggiata.
  local function wing(side)
    local rx, ry = x - 3 + (side < 0 and -2 or 0), y - 7
    local a = flat and (PI + 0.36 * side) or (-PI * 0.5 - 0.5 - (side < 0 and 0.34 or 0) - (1 - open) * 0.8)
    local L = 13 + open * 12
    local ex, ey = rx + cos(a) * L * 0.6, ry + sin(a) * L * 0.6
    local tx, ty = ex + cos(a - 0.7 * open) * L * 0.55, ey + sin(a - 0.7 * open) * L * 0.55
    local bx, by = rx - 6 - open * 9, ry + 8 + (flat and side * 3 or 0)
    g.poly({ { rx, ry }, { ex, ey }, { tx, ty }, { (tx + bx) / 2 + 3, (ty + by) / 2 }, { bx - 2, by }, { rx - 3, ry + 7 } }, STONE, function(px, py)
      local s = (px - rx) * 0.5 + (py - ry) * 0.8
      return (side < 0 and 0.26 or 0.46) + ((s % 6) < 1 and -0.16 or 0) + (hash(px // 2, py // 2, 4) > 0.9 and -0.1 or 0)
    end)
    g.limb { x0 = rx, y0 = ry, x1 = ex, y1 = ey, r = 1.5, ramp = STONE, k = side < 0 and 0 or 0.2 } g.limb { x0 = ex, y0 = ey, x1 = tx, y1 = ty, r0 = 1.4, r1 = 0.7, ramp = STONE, k = side < 0 and 0 or 0.2, same = true }
  end
  wing(-1)
  -- Coda, zampe con artigli.
  g.limb { x0 = x - 7, y0 = y + 6, x1 = x - 15, y1 = flat and y + 3 or -3, r0 = 2, r1 = 0.9, ramp = STONE, k = -0.04 }
  for s = 0, 1 do
    local hx = x - 4 + s * 7
    local fx, fy = hx + 1, -1.4 if mode == "tuck" then fx, fy = hx - 6, y + 8 end
    g.limb { x0 = hx, y0 = y + 3, x1 = hx + (mode == "tuck" and -4 or 3), y1 = y + 7, r0 = 3.6, r1 = 2.2, ramp = STONE, k = s == 0 and -0.12 or 0.06 }
    g.limb { x0 = hx + (mode == "tuck" and -4 or 3), y0 = y + 7, x1 = fx, y1 = fy, r = 1.8, ramp = STONE, k = s == 0 and -0.12 or 0.06, same = true }
    for q = 0, 2 do g.px(fx + 1 + q * 1.6, fy + 1, "#c4d0cc") end
  end
  -- Corpo accovacciato, muschio sulla schiena.
  g.limb { x0 = x - 4, y0 = y + 2, x1 = x + 3, y1 = y - (flat and 1 or 5), r0 = 6.6, r1 = 5.4, mat = function(s, q, px, py) if q < -0.2 and hash(px // 2, py // 2, 2) > 0.42 then return MOSS, 0.06 end return STONE, 0.06 + (hash(px // 3, py // 2, 9) > 0.88 and -0.14 or 0) end }
  wing(1)
  -- Collo lungo a segmenti e testa a grondaia: la bocca è un tubo.
  local hx, hy = x + n1[1], n1[2]
  local bx0, by0 = x + 4, y - (flat and 1 or 6)
  local mx, my = (bx0 + hx) / 2 + (flat and 0 or -3), (by0 + hy) / 2 - (flat and 1 or 0)
  local ring = function(s, q, px, py) if hash(px // 2, py // 2, 6) > 0.8 and q < 0 then return MOSS, 0.02 end return STONE, floor(s * 8) % 2 == 0 and 0.14 or 0 end
  g.limb { x0 = bx0, y0 = by0, x1 = mx, y1 = my, r0 = 3.8, r1 = 3, mat = ring } g.limb { x0 = mx, y0 = my, x1 = hx, y1 = hy, r0 = 3, r1 = 2.8, mat = ring, same = true }
  local ha = flat and 0.04 or (tag == "windup" and -0.4 or 0.3)
  local hat = frame(hx, hy, ha)
  for s = 0, 1 do local e0, e1 = hat(-2, -3) local e2, e3 = hat(-6 - s * 2, -7 + s) g.limb { x0 = e0, y0 = e1, x1 = e2, y1 = e3, r0 = 1.6, r1 = 0.6, ramp = STONE, k = 0.1 - s * 0.2 } end
  g.ball { cx = hx, cy = hy, rx = 4.8, ry = 4.4, ramp = STONE, k = 0.14 }
  local s0, s1 = hat(2, 0.6) local s2, s3 = hat(8.6, 1.4) g.limb { x0 = s0, y0 = s1, x1 = s2, y1 = s3, r0 = 3, r1 = 2.6, ramp = STONE, k = 0.16 }
  local o0, o1 = hat(9.8, 1.6) g.ball { cx = o0, cy = o1, rx = 1.5, ry = 2.1, ramp = IRON, k = -0.5 }
  local ex, ey = hat(1, -2.4) eyes(g, ex, ey, e, 3)
  stub(g, x - 6, y - 6, tag, i, 8, true)
  if tag == "windup" then if i >= 3 then for q = 0, 2 do g.fxp(o0 + 1 + q, o1 - q * 2 - i, "#a9b8bc") end end if i == 4 then F.flare(g, o0, o1, 3) end
  elseif tag == "act" then for q = 0, 5 do local w = -1 + q * 0.4 g.fxp(o0 + 2 + i * 2 * cos(w), o1 + sin(w) * (3 + i * 3), "#c4d0cc") g.fxp(o0 + 1 + i * 2 * cos(w), o1 + sin(w) * (2 + i * 3), "#6e7a80") end for q = 0, 2 do g.fxline(x - 26 + i, y - 6 + q * 6, x - 18 + i, y - 6 + q * 6, "#a9b8bca0") end
  elseif tag == "idle" then g.fxp(o0 + 1, o1 - i * 2, "#a9b8bc") g.fxp(o0 + 1, o1 - 1 - i * 2, "#7f93a0")
  elseif tag == "move" and i == 4 then dust(g, -9, 0, 1) end
end

-- ─── Carillon: scatola laccata con una ballerina spezzata. Si apre, e la musica esce tutta attorno ─────────────

local function carillon(g, tag, i)
  local x, base, a, mode, e, open, spin = 0, -5, 0, "stand", "open", 0.62, i
  if tag == "idle" then base = base + ({ 0, 0.3, 0.6, 0.3 })[i] e = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" a = ({ 0.07, 0, -0.07, 0 })[i] base = base + (i % 2 == 0 and -1 or 0) open = 0.5 + i % 2 * 0.1
  elseif tag == "windup" then open = ({ 0.2, 0.05, 0.6, 1 })[i] base = base + ({ 1, 2, 0, -1 })[i] e = i == 4 and "glow" or "open"
  elseif tag == "act" then open = 1.12 e = "glow" base = base - 1
  elseif tag == "recover" then open = i == 1 and 0.3 or 0.5 base = base + 2 - i e = "half"
  elseif tag == "hit" then x = -3 a = -0.16 open = 0.9 e = "none"
  else a, open, e, mode = -0.1 * i, 0.9, "none", "limp" end
  for _, q in ipairs { { -9, 2 }, { 8, 2 }, { -11, 1 }, { 10, 1 } } do leg(g, x + q[1], base, q[2], mode, q[1] < 0 and i or i + 2, { r = 1.2, ramp = BRONZE, boot = BRONZE, st = 0.6, len = 4 }) end
  local at = frame(x, base, a)
  -- Coperchio dietro: specchio appannato all'interno.
  local lh = 4 + open * 12
  local back = -2 - open * 3
  path(g, at, { { -13, -15 }, { 13, -15 }, { 14 + back * 0.5, -15 - lh }, { -14 - back * 0.5, -15 - lh } }, LACQ, function() return 0.5 end)
  if lh > 7 then path(g, at, { { -10.4, -15 }, { 10.4, -15 }, { 10.6 + back * 0.5, -13 - lh }, { -10.6 - back * 0.5, -13 - lh } }, STONE, function(px, py) return ((px - py) % 9 < 2) and 0.92 or 0.6 end) end
  -- Piano e ballerina: gonna d'avorio, busto piegato all'indietro, un braccio solo.
  quad(g, at, -12, -17, 12, -13, IRON, function() return 0.1 end)
  if open > 0.25 then
    local rise = min(1, open) * 4
    local dx, dy = at(sin(spin * PI / 2) * 1.4, -15 - rise)
    g.limb { x0 = dx, y0 = dy + 5, x1 = dx, y1 = dy - 3, r = 0.7, ramp = BRONZE, k = 0.2 }
    g.lathe { cx = dx, y0 = dy - 5, y1 = dy - 1, w = curve { { 0, 1.6 }, { 0.5, 5 }, { 1, 6.6 } }, mat = function(u) return IVORY, floor((u + spin * 0.8) * 3) % 2 == 0 and 0.08 or -0.1 end }
    -- Spezzata in vita: il busto pende da una parte, si vede la crepa.
    local bat = frame(dx, dy - 5, 0.62 + (tag == "act" and -0.62 or 0))
    local b1, b2 = bat(0, -5) g.limb { x0 = dx, y0 = dy - 5, x1 = b1, y1 = b2, r0 = 1.4, r1 = 1.8, ramp = IVORY, k = 0.1 }
    local h1, h2 = bat(0, -8.6) g.ball { cx = h1, cy = h2, rx = 2.4, ry = 2.6, ramp = IVORY, k = 0.16 } local c1, c2 = bat(-0.6, -11) g.ball { cx = c1, cy = c2, rx = 1.7, ramp = K.HAIR, k = 0.1 }
    local m1, m2 = bat(-6, -10) g.limb { x0 = b1, y0 = b2, x1 = m1, y1 = m2, r = 0.8, ramp = IVORY, k = 0.16 }
    g.px(dx, dy - 5, "#54465a") g.px(dx + 1, dy - 6, "#54465a") g.px(h1 + 1, h2, "#54465a")
  end
  -- Cassa laccata: pannello, filetti di bronzo, manovella. Gli occhi sono i due buchi della serratura.
  quad(g, at, -13, -14, 13, 0.6, LACQ, function(px, py) return 0.6 end)
  quad(g, at, -10.4, -11.4, 10.4, -2.4, LACQ, function() return 0.4 end)
  for q = -12, 12 do local px, py = at(q, -13.4) g.px(px, py, q % 4 == 0 and "#f8e0b8" or "#c98d60") px, py = at(q, -0.4) g.px(px, py, "#9a6a48") end
  for _, q in ipairs { -10, 10 } do for yy = -11, -3 do local px, py = at(q, yy) g.px(px, py, "#9a6a48", true) end end
  local ex, ey = at(-1.6, -8) eyes(g, ex, ey, e, 5)
  local k0, k1 = at(13, -7) local w = (tag == "act" and i * 2.1 or i * PI / 2) local k2, k3 = k0 + 3, k1
  g.limb { x0 = k0, y0 = k1, x1 = k2, y1 = k3, r = 1, ramp = BRONZE, k = 0.2 } g.limb { x0 = k2, y0 = k3, x1 = k2 + 1, y1 = k3 + sin(w) * 4, r = 0.9, ramp = BRONZE, k = 0.16 } g.ball { cx = k2 + 1.6, cy = k3 + sin(w) * 4.6, rx = 1.5, ramp = IVORY, k = 0.1 }
  local sx, sy = at(-13, -15 - lh) stub(g, sx + 1, sy, tag, i, 8, true)
  if tag == "windup" then if i >= 3 then for q = 0, 3 do g.fxline(x - 9 + q * 6, base - 16, x - 12 + q * 8, base - 20 - i * 2, "#f8e0b890") end end
  elseif tag == "act" then for q = 0, 7 do local t = q / 8 * PI * 2 g.fxp(x + cos(t) * (15 + i * 3), base - 13 + sin(t) * (11 + i * 2), "#fffbe0") g.fxp(x + cos(t) * (13 + i * 3), base - 13 + sin(t) * (9 + i * 2), "#dba070") end g.fxring(x, base - 13, 12 + i * 3, 9 + i * 2, "#f8e0b8a0", 0.4) end
end

-- ─── Orologiaio: lente all'occhio e chiave in spalla, ripara tutto e tutti ─────────────────────────────────────

local function orologiaio(g, tag, i)
  local x, sink, lean, mode, e, lens = -1, 0, 0, "stand", "open", 0
  local kx, ky, ka = -5, -16, -2.2
  if tag == "idle" then sink = i == 3 and 1 or 0 lens = i == 2 and 1 or 0 e = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" lean = 2 sink = i % 2 == 0 and -1 or 0 ka = -2.2 + (i % 2) * 0.12
  elseif tag == "windup" then lean = -0.4 * i mode = "crouch" kx, ky, ka = 14, -13 - i * 0.5, i * PI / 2 - PI / 4 lens = 1 e = i == 4 and "glow" or "open"
  elseif tag == "act" then lean = 2 kx, ky, ka = 14, -15, -PI / 3 + i * 0.4 lens = 1 e = "glow"
  elseif tag == "recover" then sink = 2 kx, ky, ka = 9, -8, 1.2 e = "half"
  elseif tag == "hit" then x = -4 lean = -4 mode = "splay" kx, ky, ka = -9, -20, -2.8 e = "none"
  else mode, lean, e, kx, ky, ka = "limp", -i * 0.7, "none", 8, -8 + i, 1.4 end
  leg(g, x - 2, -7, 2, mode, i, { r = 1.6, ramp = LEATHER, boot = IRON }) leg(g, x + 2, -7, 1, mode, i, { r = 1.6, ramp = LEATHER, boot = IRON })
  local sy = -20 + sink
  -- La chiave: gambo, ali a trifoglio, dente.
  local function key()
    local c, s = cos(ka), sin(ka)
    g.limb { x0 = kx, y0 = ky, x1 = kx + c * 13, y1 = ky + s * 13, r = 1.3, ramp = BRONZE, k = 0.16 }
    g.part()
    for _, d in ipairs { { 16, -3 }, { 16, 3 } } do for q = 0, 27 do local w = q / 28 * PI * 2 for r = 2, 3 do g.set(floor(kx + c * d[1] - s * d[2] + cos(w) * r * 1.2), floor(ky + s * d[1] + c * d[2] + sin(w) * r * 1.2), BRONZE, 0.84 - 0.26 * sin(w + 0.7)) end end end
    for q = 0, 2 do g.px(kx + c * q - s * 2, ky + s * q + c * 2, "#dba070") g.px(kx + c * q - s * 3, ky + s * q + c * 3, "#9a6a48") end
  end
  local front = tag == "windup" or tag == "act" or tag == "recover"
  if not front then key() end
  F.arm(g, { x0 = x + lean - 2, y0 = sy + 4, x1 = front and x + kx - 3 or x + kx + 1, y1 = front and ky + 2 or ky + 3, r = 1.8, ramp = IVORY, hand = K.SKIN, hr = 1.5, bend = front and 0 or -2, k = -0.16 })
  -- Camicia, panciotto a righe, grembiule con gli attrezzi, catena.
  F.robe(g, { x = x, y0 = sy, y1 = -5, w0 = 5.4, w1 = 6.2, waist = 5.6, waistAt = 0.5, ramp = K.WINE, yaw = 0.5, n = 0, lean = lean, k = 0.06, mat = function(u, t)
    if abs(u) < 0.16 and t < 0.44 then return IVORY, 0 end
    if t > 0.62 then return LEATHER, 0.04 end
    return K.WINE, floor((u + 4) * 5) % 2 == 0 and 0 or -0.12
  end })
  for q = 0, 5 do g.px(x + lean * 0.5 + q, sy + 8 + sin(q / 5 * PI) * 2, q % 2 == 0 and "#f8e0b8" or "#c98d60") end
  g.line(x - 2, -9, x - 2, -7, "#a0b8c0") g.line(x + 1, -9, x + 1, -6, "#dba070")
  -- Testa calva, ciuffi bianchi, l'occhio enorme dietro la lente.
  local hx, hy = x + lean + 1, sy - 5
  F.head(g, { x = hx, y = hy, r = 5.6, ry = 6, yaw = 0.5, ramp = K.SKIN, k = 0, eyes = "none", sunk = 0.06 })
  for q = 0, 2 do g.ball { cx = hx - 4.4 + q * 0.5, cy = hy - 1 + q * 2, rx = 2.2, ry = 1.7, ramp = STONE, k = 0.36 } end
  g.line(hx - 5, hy - 3, hx + 5, hy - 2.4, "#48281e", true)
  g.ball { cx = hx + 3, cy = hy, rx = 5.4, ry = 5.4, ramp = BRONZE, k = 0.12 }
  g.ball { cx = hx + 3.4, cy = hy, rx = 4.2, ry = 4.2, mat = function() return IVORY, 0.12 end }
  if e == "none" then for q = -2, 2 do g.px(hx + 3 + q, hy + q, "#54465a") g.px(hx + 3 + q, hy - q, "#54465a") end
  else
    local ir = e == "glow" and "#dba070" or "#6a4630"
    for yy = -2, 1 do for xx = -1, 2 do if not ((yy == -2 or yy == 1) and (xx == -1 or xx == 2)) then g.px(hx + 3.5 + xx, hy + yy, (xx == 0 or xx == 1) and (yy == -1 or yy == 0) and "#080a14" or ir) end end end
    g.px(hx + 3.5, hy - 1, "#fffbe0")
    if e == "half" then for q = -3, 3 do g.px(hx + 3.5 + q, hy - 2, "#ac6e60") g.px(hx + 3.5 + q, hy - 3, "#d8a07e", true) end end
  end
  if lens == 1 then g.px(hx + 1, hy - 3, "#ffffff") g.px(hx, hy - 2, "#ffffff") end
  if front then key() end
  F.arm(g, { x0 = x + lean + 2, y0 = sy + 4, x1 = front and x + kx - 1 or x + 6, y1 = front and ky or -10 + sink, r = 1.9, ramp = IVORY, hand = K.SKIN, hr = 1.6, bend = 1, k = 0.04 })
  stub(g, x + lean - 4, sy, tag, i, 9)
  if tag == "windup" then for q = 0, i do local t = ka + PI + q * 0.5 g.fxp(kx + cos(t) * (9 + q % 2), ky + sin(t) * (9 + q % 2), "#f8e0b8") end
  elseif tag == "act" then for q = 0, 1 do g.fxring(kx + 1, ky, 6 + i * 3 + q * 4, 6 + i * 3 + q * 4, q == 0 and "#90cca6" or "#569c7e90", 0.36) end end
end

-- ─── Tiracorde: appeso a una corda che sale nel buio. Due strattoni, e scendono rintocchi ──────────────────────

local function campanaro(g, tag, i)
  local x, y, lean, e, h1, h2, sway = -1, 0, 0, "open", -31, -24, 0
  if tag == "idle" then y = ({ 0, -0.6, -1.2, -0.6 })[i] sway = ({ 0.6, 0, -0.6, 0 })[i] e = i == 4 and "half" or "open"
  elseif tag == "move" then y = -2 - i % 2 * 1.4 lean = 1.4 sway = ({ -2.4, -1, -2.4, -3 })[i] h1, h2 = i % 2 == 0 and -33 or -27, i % 2 == 0 and -26 or -31
  elseif tag == "windup" then y = ({ -3, 0, -4, 1 })[i] h1, h2 = ({ -38, -26, -39, -23 })[i], ({ -33, -19, -34, -16 })[i] lean = ({ 1, -2, 1, -3 })[i] e = i == 4 and "glow" or "open"
  elseif tag == "act" then y = 1.6 lean = -3 h1, h2 = -19, -13 e = "glow"
  elseif tag == "recover" then y = -3 + i h1, h2 = -30, -24 e = "half" sway = i == 1 and -2 or 1
  elseif tag == "hit" then x = -4 lean = -3 e = "none" sway = 3
  else e, h1, h2, lean = "none", -28, -8, -i * 0.6 end
  local rx = 7
  -- La corda: dal pavimento al buio. In alto sfuma.
  g.part()
  local wig = tag == "act" and 2 or (tag == "recover" and 1.4 or 0)
  for q = -86, -3 do
    local px = rx + sin(q * 0.12 + i * 1.6) * wig * min(1, max(0, (-q - 20) / 30))
    if tag == "death" then if q > -44 then px = rx + sin(q * 0.2) * 1.4 else px = nil end end
    if px then
      local fade = max(0, min(1, (-58 - q) / 26))
      for s = 0, 2 do
        local v = ((q + s) % 4 < 2 and 0.8 or 0.46) - s * 0.12
        if hash(q, s, 3) >= fade then g.set(floor(px) + s, q, ROPE, v * (1 - fade * 0.7)) end
      end
    end
  end
  g.ball { cx = rx + 1, cy = -4, rx = 2.6, ry = 2.4, mat = function(u, v) return ROPE, floor(u * 4 + v * 3) % 2 == 0 and 0.12 or -0.06 end }
  for s = -1, 1 do g.line(rx + 1, -2, rx + 1 + s * 2, 0, "#ac965c") end
  local sy = -25 + y
  -- Piedi nudi che non toccano: si stringono alla corda.
  for s = 0, 1 do g.limb { x0 = x - 1 + s * 2, y0 = -8 + y, x1 = x + 4 + s * 1.6, y1 = -3 + y * 0.6 - s * 2, r = 1.5, ramp = K.SKIN, k = -0.1 + s * 0.1 } end
  F.arm(g, { x0 = x + lean - 1, y0 = sy + 5, x1 = rx, y1 = h2 + y * 0.3, r = 2.4, r1 = 1.9, ramp = ROPE, hand = K.SKIN, hr = 1.9, bend = -1, bendy = 2, k = -0.24 })
  F.robe(g, { x = x, y0 = sy, y1 = -5 + y, w0 = 6, w1 = 7.6, waist = 6, waistAt = 0.5, ramp = BEAM, yaw = 0.5, n = 6, sway = sway, lean = lean, k = 0.02, torn = 0.2, mat = function(u, t)
    if t > 0.5 and t < 0.57 then return ROPE, 0.2 end
    if u < -0.3 and u > -0.8 and t > 0.66 and t < 0.8 then return LEATHER, 0.1 end
  end })
  g.line(x + 2, sy + 12, x + 2 + sway * 0.4, sy + 18, "#e0cc92")
  -- Cappuccio calato, barba grigia, due occhi in fondo.
  local hx, hy = x + lean + 1, sy - 3
  g.ball { cx = hx, cy = hy, rx = 6.6, ry = 6.8, ramp = BEAM, k = 0.08 } g.limb { x0 = hx - 3, y0 = hy - 3, x1 = hx - 9, y1 = hy + 1, r0 = 3.6, r1 = 0.9, ramp = BEAM, k = 0 }
  g.ball { cx = hx + 2, cy = hy + 0.6, rx = 4.2, ry = 4.8, ramp = IRON, k = -0.5 }
  g.limb { x0 = hx + 2.4, y0 = hy + 4, x1 = hx + 2.6, y1 = hy + 9, r0 = 3, r1 = 1, mat = function(s, q) return STONE, floor(q * 3) % 2 == 0 and 0.16 or -0.02 end }
  eyes(g, hx, hy - 1, e, 3)
  F.arm(g, { x0 = x + lean + 2, y0 = sy + 5, x1 = rx + 1, y1 = h1 + y * 0.3, r = 2.6, r1 = 2, ramp = BEAM, cuff = BEAM, hand = K.SKIN, hr = 2.1, bend = 2, bendy = 1, k = 0.06 })
  if tag == "windup" and i % 2 == 0 then for q = 0, 2 do g.fxline(rx - 5, -46 - q * 7, rx - 5, -42 - q * 7, "#f8e0b8b0") g.fxline(rx + 7, -46 - q * 7, rx + 7, -42 - q * 7, "#f8e0b8b0") end if i == 4 then F.flare(g, rx + 1, h1, 5) end
  elseif tag == "act" then for q = 0, 2 do g.fxring(rx + 1, -52, 4 + i * 3 + q * 3, (4 + i * 3 + q * 3) * 0.34, q == 0 and "#f8e0b8" or "#dba07090", 0.3) end
  elseif tag == "move" then dust(g, rx - 2, i % 2, 0) end
end

-- ─── Corda: tagliata, striscia come un serpente. Si arrotola e frusta ──────────────────────────────────────────

local function corda(g, tag, i)
  local pts, e, na = {}, "open", 0
  local n = 13
  if tag == "idle" or tag == "move" or tag == "hit" then
    local sp, am, ph = 2.5, tag == "move" and 3.2 or 1.8, i * PI / 2
    for q = 1, n do local t = (q - 1) / (n - 1) pts[q] = { -17 + (q - 1) * sp, -3 - max(0, sin(q * 0.9 - ph)) * am } end
    pts[n - 2][2] = -7 pts[n - 1] = { 11, -11 } pts[n] = { 13, -15 + (tag == "idle" and i % 2 or 0) }
    if tag == "idle" then e = i == 4 and "half" or "open" elseif tag == "move" then pts[n] = { 15, -12 - i % 2 } else e = "none" for q = 1, n do pts[q][1] = pts[q][1] - 4 pts[q][2] = pts[q][2] - (q % 3) * 1.6 end na = -0.6 end
  elseif tag == "windup" then
    -- Spire una sull'altra, la testa in cima.
    local turns = 0.8 + i * 0.4
    for q = 1, n do local t = (q - 1) / (n - 1) local w = t * PI * 2 * turns local r = 9 - t * 3.4 pts[q] = { -3 + cos(w) * r, -3 - t * (8 + i * 2.4) + sin(w) * 2 } end
    pts[n] = { 1 - i * 0.5, -15 - i * 2 } e = i == 4 and "glow" or "open"
  elseif tag == "act" then
    for q = 1, n do local t = (q - 1) / (n - 1) pts[q] = { -20 + t * 40 + i, -9 - sin(t * PI * 1.6 + i * 0.8) * 4.4 * (1 - t * 0.7) } end e = "glow"
  elseif tag == "recover" then
    for q = 1, n do local t = (q - 1) / (n - 1) pts[q] = { -15 + t * 28, -2.6 - (q % 3 == 0 and 1.4 or 0) } end pts[n][2] = -5 - i * 2 e = "half"
  else for q = 1, n do local t = (q - 1) / (n - 1) pts[q] = { -14 + t * 26, -9 + sin(t * PI) * 6 - i * 0.5 } end e = "none" end
  -- Il capo tagliato punta sempre in su.
  local s0 = pts[1]
  if tag ~= "death" then stub(g, s0[1], s0[2] - 1, tag, i, 9) else stub(g, s0[1], s0[2], tag, i, 7) end
  local L = 0
  for q = 1, n - 1 do
    local p, r = pts[q], pts[q + 1]
    local th = q == 1 and 1.8 or 2.7
    if q % 3 == 1 then g.part() end
    local d = sqrt((r[1] - p[1]) ^ 2 + (r[2] - p[2]) ^ 2)
    local L0 = L
    g.limb { x0 = p[1], y0 = p[2], x1 = r[1], y1 = r[2], r = th, same = true, mat = function(s, w) return ROPE, ((L0 + s * d) * 0.36 + w * 0.5) % 1 < 0.34 and -0.12 or 0.2 end }
    if q % 4 == 2 then g.px(p[1] - 1, p[2] - 4, "#ac965c") g.px(p[1] - 2, p[2] - 5, "#7e6a40") end
    L = L + d
  end
  -- La testa è un nodo: due giri di corda e i trefoli sciolti per lingua.
  local h = pts[n]
  local hx, hy = h[1] + 2, h[2]
  g.ball { cx = hx, cy = hy, rx = 5.6, ry = 5, mat = function(u, v) return ROPE, ((u + v * 1.4) * 1.5) % 1 < 0.28 and -0.14 or 0.24 end }
  g.limb { x0 = hx - 4, y0 = hy + 2.4, x1 = hx + 2, y1 = hy - 4, r = 1.9, mat = function(s, w) return ROPE, (s * 4 + w * 0.5) % 1 < 0.3 and -0.1 or 0.32 end }
  for s = -1, 1 do local w = na + s * 0.36 + sin(i * 1.7 + s) * 0.1 local l = tag == "act" and 7 or 4.6 g.line(hx + 4.6, hy + 1.4, hx + 4.6 + cos(w) * l, hy + 1.4 + sin(w) * l + 1, s == 0 and "#e0cc92" or "#ac965c") end
  eyes(g, hx, hy - 1.6, e, 3)
  if tag == "windup" and i == 4 then F.flare(g, hx, hy, 7)
  elseif tag == "act" then for q = 0, 2 do g.fxline(-28 + i * 2, -14 + q * 5, -20 + i * 2, -14 + q * 5, "#f8e0b8a0") end g.fxline(hx + 6, hy - 6, hx + 9 + i, hy - 8 - i, "#fffbe0") g.fxline(hx + 6, hy + 7, hx + 9 + i, hy + 9 + i, "#dba070")
  elseif tag == "move" and i % 2 == 1 then dust(g, -19, 0, 0) end
end

-- ─── Bronzo: una colata mai diventata campana ──────────────────────────────────────────────────────────────────

local function bronzo(g, tag, i)
  local x, h, w, e, heat, a = 3, 29, 14, "open", 0.3, 0
  local puff = 1 -- quanto è gonfia la colata
  if tag == "idle" then h = 29 + ({ 0, 0.5, 1, 0.5 })[i] puff = ({ 1, 1.03, 1.06, 1.03 })[i] e = i == 4 and "half" or "open"
  elseif tag == "move" then a = ({ 0.1, 0.02, -0.08, 0 })[i] h = ({ 28, 30, 28, 30 })[i] puff = ({ 1.1, 0.96, 1.08, 0.96 })[i]
  elseif tag == "windup" then h = 29 + i * 2.6 puff = 1 + i * 0.11 heat = 0.3 + i * 0.18 a = -0.03 * i e = i == 4 and "glow" or "open"
  elseif tag == "act" then h = ({ 20, 22, 24 })[i] w = 16 puff = 1.16 heat = 1 e = "glow"
  elseif tag == "recover" then h = 23 + i * 2 w = 15 heat = 0.1 e = "half" a = 0.08
  elseif tag == "hit" then x = 0 a = -0.16 e = "none"
  else h, e, heat, a = 28 - i, "none", 0.2 - i * 0.03, -0.05 * i end
  local tx, ty = x + sin(a) * h, -h
  -- L'altra metà: metallo colato a grumi, terra di fusione attaccata, crepe ancora calde.
  local flat = tag == "act" and 0.62 or 1
  local function lump(cx, cy, rx, ry, s)
    g.ball { cx = cx, cy = cy, rx = rx, ry = ry, mat = function(u, v)
      local q = sin(u * 3.1 + s * 2 + v * 2.2) + sin(v * 5.3 - u * 1.7 + s)
      if abs(q) < heat * 0.17 then return FIRE, 0.12 + heat * 0.34 end
      if hash(floor(u * 3), floor(v * 4), s) > 0.72 then return LEATHER, -0.16 end
      return BRONZE, -0.16 + (v < -0.3 and u < 0 and 0.16 or 0)
    end }
  end
  lump(x - 4, -h * 0.66, 6.4 * puff, 7.4 * puff * flat, 1)
  lump(x - 12 * puff, -8 * flat, 7.6 * puff, 8.6 * puff * flat, 2)
  lump(x - 4, -8 * flat - 1, 8.6 * puff, 9 * puff * flat, 3)
  lump(x - 17 * puff, -3, 5 * puff, 4, 4)
  -- La metà riuscita, davanti: una campana vera, col labbro netto a destra e lo strappo dove il metallo non è bastato.
  local bx = tx + 3
  g.ball { cx = bx, cy = ty - 1, rx = 3.8, ry = 2.8, ramp = BRONZE, k = -0.04 }
  turned(g, bx, ty, a, h - 1, function(t) return BELLW(t) * w end, function(u, t)
    local tear = -0.5 + t * 0.42 + sin(t * 17) * 0.1
    if u < tear then return nil end
    if u < tear + 0.12 then return FIRE, heat * 0.4 - 0.06 end
    return bronze(u, t, 4)
  end)
  -- Gocce: colano giù, poi ci ripensano e salgono.
  for q = 0, 2 do local px = x - 17 + q * 7 local l = (i * 2 + q * 5) % 8 g.limb { x0 = px, y0 = -h * 0.45 - q * 3, x1 = px - 0.5, y1 = -h * 0.45 - q * 3 - 3 - l * 0.5, r0 = 1.9, r1 = 0.9, ramp = BRONZE, k = 0.04 } g.fxp(px - 0.5, -h * 0.45 - q * 3 - 7 - l, heat > 0.5 and "#ffb040" or "#a2714a") end
  -- Occhi: due buchi storti nel lato buono.
  local ex, ey = x + sin(a) * h * 0.6 + 4, -h * 0.62 eyes(g, ex, ey, e, 5) g.px(floor(ex + 0.5) - 1, floor(ey + 0.5) + 1, "#080a14") g.px(floor(ex + 0.5) + 7, floor(ey + 0.5), "#080a14")
  stub(g, bx, ty - 3, tag, i, 9, true)
  if tag == "windup" then for q = 0, i do g.fxp(x - 16 + (q * 7) % 24, -h - 1 - (q * 5) % 8, "#ffb040") g.fxp(x - 16 + (q * 7) % 24, -h - (q * 5) % 8, "#c0402c") end
  elseif tag == "act" then boom(g, x - 2, -1, i, 22) for q = 0, 11 do local t = PI + q / 11 * PI local r = 19 + i * 4 g.fxp(x + cos(t) * r, -4 + sin(t) * r * 0.8, "#ffe27a") g.fxp(x + cos(t) * (r - 1.6), -4 + sin(t) * (r - 1.6) * 0.8, "#f07830") end end
end

-- ─── Uscita ─────────────────────────────────────────────────────────────

local ENEMIES = {
  { "rintocco", 52, 42, rintocco }, { "cupola", 92, 80, cupola },
  { "campanella", 48, 48, campanella }, { "lancetta", 76, 52, lancetta }, { "pendolo", 60, 62, pendolo }, { "batacchio", 78, 68, batacchio },
  { "gargolla", 74, 56, gargolla }, { "carillon", 58, 52, carillon }, { "orologiaio", 76, 50, orologiaio },
  { "campanaro", 46, 88, campanaro }, { "corda", 64, 34, corda }, { "bronzo", 70, 62, bronzo },
}

local only = app.params.only
-- Celle e tag stanno in un file solo coi nemici degli altri livelli: si leggono e si aggiungono.
local path_ = ROOT .. "godot/assets/anim/enemies2.json"
local f = io.open(path_, "r")
local index = json.decode(f:read("a"))
f:close()
local TAGS = { { "idle", 4 }, { "move", 4 }, { "windup", 4 }, { "act", 3 }, { "recover", 2 }, { "hit", 1 }, { "death", 6 } }
-- Morte: di quanto rimpicciolisce e si spegne ogni fotogramma.
local SHRINK, DARK = { 1, 0.92, 0.8, 0.66, 0.5, 0.34 }, { 0, 0.08, 0.2, 0.34, 0.5, 0.66 }
local function recede(img, k, dark)
  local out = Image(img.width, img.height, ColorMode.RGB)
  local pc = app.pixelColor
  local cx, cy = img.width / 2, img.height * 0.6
  for y = 0, img.height - 1 do for x = 0, img.width - 1 do
    local sx, sy = floor((x + 0.5 - cx) / k + cx), floor((y + 0.5 - cy) / k + cy)
    if sx >= 0 and sy >= 0 and sx < img.width and sy < img.height then
      local p = img:getPixel(sx, sy)
      if pc.rgbaA(p) > 0 then out:drawPixel(x, y, pc.rgba(floor(pc.rgbaR(p) * (1 - dark) + 8 * dark), floor(pc.rgbaG(p) * (1 - dark) + 10 * dark), floor(pc.rgbaB(p) * (1 - dark) + 20 * dark), 255)) end
    end
  end end
  return out
end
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
      local img = g.image()
      if t[1] == "death" then img = recede(img, SHRINK[i], DARK[i]) end
      strip:drawImage(img, Point(n * w, 0))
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
  f, err = io.open(path_, "w")
  if f then break end
  local t0 = os.clock() while os.clock() - t0 < 0.05 do end
end
assert(f, "enemies2.json non scritto: " .. tostring(err))
f:write(json.encode({ size = size, tags = tags }))
f:close()
return "nemici del Campanile: " .. #ENEMIES
