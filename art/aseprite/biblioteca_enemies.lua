-- I nemici della Biblioteca Muta (docs/plan/biblioteca-art.md §7): oggetti da biblioteca al posto di chi leggeva.
-- Nessuno ha la bocca. La carica è l'inchiostro che sale, il colpo è l'inchiostro che esce, poi la carta resta bianca.
-- Viola addosso solo a chi porta silenzio (Bibliotecaria, Zittitore, Censore).
-- Celle e fotogrammi come navata_enemies.lua: rivolti a destra, x = 0 al centro, y = 0 i piedi; 24 fotogrammi
-- (idle 4, move 4, windup 4, act 3, recover 2, hit 1, death 6). In Aseprite: dofile di questo file (o --script).
-- Esce: godot/assets/anim/enemy2_<id>.png + le celle in enemies2.json, accanto a quelle degli altri livelli.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, curve = K.hash, K.curve
local PAPER, WOOD, BRASS, IRON, WINE, INKR, MARBLE = K.IVORY, K.WOOD, K.BRASS, K.BLACK, K.WINE, K.NAVY, K.MARBLE
local GREY = K.ramp { "#0c0d12", "#1a1a20", "#2c2b32", "#44424a", "#625f66", "#8a8688", "#b8b2ac" }
local LEATHER = K.ramp { "#120a0c", "#2a1614", "#48281e", "#6e4028", "#96603a", "#bc8a58", "#e4c48c" }
local STEEL = K.ramp { "#0c1020", "#222a40", "#424e68", "#6c7c94", "#9cacb8", "#ccd8d8", "#f8fbf0" }
local HUSH = K.ramp { "#0e0a1a", "#1a1430", "#2a2048", "#3c2e64", "#564486", "#7a66a8", "#a894cc" }
local INK1, INK2, INK3 = "#0b1026", "#1a2a58", "#28427e"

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
  elseif mode == "splay" then fx, kn = hx + (near and 4 or -4) * st, near and 1.5 or -1.5 end
  local r, dv = o.r or 1.5, near and 0 or -0.16
  local mx, my = (hx + fx) / 2 + kn, (hy + fy) / 2
  g.limb { x0 = hx, y0 = hy, x1 = mx, y1 = my, r = r, ramp = o.ramp or IRON, k = 0.1 + dv }
  g.limb { x0 = mx, y0 = my, x1 = fx, y1 = fy, r = r, ramp = o.ramp or IRON, k = 0.06 + dv, same = true }
  g.limb { x0 = fx - r * 0.3, y0 = fy, x1 = fx + r * 1.5, y1 = fy + 0.2, r = r * 0.95, ramp = o.boot or IRON, k = 0.16 + dv }
end
local function frame(cx, cy, ang)
  local c, s = cos(ang), sin(ang)
  return function(a, b) return cx + c * a - s * b, cy + s * a + c * b end
end
-- Quadrilatero in un riferimento ruotato: tavole, copertine, pagine.
local function quad(g, at, a0, b0, a1, b1, r, val)
  local p = {}
  for _, q in ipairs { { a0, b0 }, { a1, b0 }, { a1, b1 }, { a0, b1 } } do local x, y = at(q[1], q[2]) p[#p + 1] = { x, y } end
  g.poly(p, r, val)
end
local function dust(g, x, i, n) for k = 0, (n or 2) do g.haze(x + k * 4 * (x < 0 and -1 or 1) - i, -1 - k % 2 - i * 0.5, 2.6 - i * 0.4, 1.6, "#8a8688a0", 1) end end
local function drop(g, x, y, big) g.fxp(x, y - 1, INK3) g.fxp(x, y, INK2) if big then g.fxp(x + 1, y, INK2) g.fxp(x, y + 1, INK1) g.fxp(x + 1, y + 1, INK1) g.fxp(x, y - 2, "#5c8ace") end end
local function spill(g, x, y, rx, a) g.haze(x, y, rx, 1.6, INK1 .. (a or "e0"), 2) for q = 0, 2 do g.fxp(x - rx * 0.4 + q * rx * 0.4, y - 0.5, INK3) end end
local function scrap(g, x, y, k) g.fxp(x, y, "#f1e6c0") g.fxp(x + 1, y, "#d8c49a") if k % 2 == 0 then g.fxp(x, y + 1, "#b49a80") end end
-- Penna d'oca: punta in (x, y), piuma verso `ang`.
local function quill(g, x, y, ang, len, dark)
  local c, s = cos(ang), sin(ang)
  g.limb { x0 = x + c * 3, y0 = y + s * 3, x1 = x + c * len, y1 = y + s * len, r0 = 0.7, r1 = 1.7, mat = function(t, q) if abs(q) < 0.2 then return PAPER, -0.3 end return PAPER, (floor(t * 9) % 3 == 0 and -0.14 or 0.06) end }
  g.line(x, y, x + c * 3, y + s * 3, dark and INK2 or "#b49a80") g.px(x, y, dark and INK3 or "#58432c")
end
-- Righe di scrittura su una pagina (n = quante sono piene d'inchiostro).
local function lines(g, at, a0, a1, b0, n, step)
  for r = 0, n - 1 do for a = a0, a1 do if hash(a, r, 7) > 0.24 then local x, y = at(a, b0 + r * (step or 2)) g.px(x, y, INK2, true) end end end
end
-- Fine: l'inchiostro cola via e resta un foglio; ci affiora una riga di musica, e il gioco lo fa svanire (_draw_corpses).
local function lastpage(g, i, x)
  x = x or 0
  if i == 4 then spill(g, x, -0.5, 13) elseif i == 5 then spill(g, x, -0.5, 9, "80") end
  local at2 = frame(x, -5, -0.06)
  quad(g, at2, -11, -5, 11, 4.4, PAPER, function() return 0.84 end)
  for r = 0, 2 do for a = -9, 9 do local px, py = at2(a, -3 + r * 3) g.px(px, py, "#cdb48c", true) end end
  if i > 4 then for q = 0, 3 do local px, py = at2(-7 + q * 5, ({ 2, 0, 3, -1 })[q + 1]) g.px(px, py, INK1, true) g.px(px + 1, py, INK1, true) for d = 1, 3 do g.px(px + 1, py - d, INK1, true) end end end
end
-- Cappuccio vuoto: dentro è buio, al massimo due punti d'inchiostro lucido.
local function hood(g, x, y, r, ramp, o)
  o = o or {}
  g.ball { cx = x, cy = y, rx = r, ry = r * 1.08, ramp = ramp, k = o.k or 0.04 }
  g.limb { x0 = x - r * 0.5, y0 = y - r * 0.5, x1 = x - r * 1.5, y1 = y - r * 0.1 + (o.tail or 0), r0 = r * 0.55, r1 = 0.8, ramp = ramp, k = (o.k or 0.04) - 0.06 }
  g.ball { cx = x + r * 0.32, cy = y + r * 0.12, rx = r * 0.62, ry = r * 0.78, ramp = IRON, k = -0.5 }
end
local function eyes(g, x, y, state, c1, c2, gap)
  x, y, gap = floor(x + 0.5), floor(y + 0.5), gap or 3
  for _, d in ipairs { 0, gap } do
    if state == "glow" then g.px(x + d, y, "#f6fbe6") g.px(x + d, y + 1, c1) g.fxp(x + d, y - 1, c1)
    elseif state == "open" then g.px(x + d, y, c1) g.px(x + d, y + 1, c2)
    elseif state == "half" then g.px(x + d, y + 1, c2) end
  end
end
-- Mano dalle dita lunghissime: palmo in (x, y), dita verso `ang`.
local function fingers(g, x, y, ang, len, spread, ramp)
  g.ball { cx = x, cy = y, rx = 1.6, ramp = ramp or PAPER, k = 0.06 }
  for q = -1, 2 do
    local a = ang + (q - 0.5) * spread
    local mx, my = x + cos(a) * len * 0.55, y + sin(a) * len * 0.55
    g.limb { x0 = x, y0 = y, x1 = mx, y1 = my, r = 0.75, ramp = ramp or PAPER, k = 0.1 - q * 0.05, same = true }
    g.limb { x0 = mx, y0 = my, x1 = mx + cos(a + 0.6) * len * 0.5, y1 = my + sin(a + 0.6) * len * 0.5, r = 0.6, ramp = ramp or PAPER, k = 0.04 - q * 0.05, same = true }
  end
end

-- ─── Copista: saio grigio, cappuccio vuoto, dita lunghissime. Intinge la penna e ruba la Voce ──────────────────

local function copista(g, tag, i)
  local x, sink, lean, mode, sway, ink, e = -1, 0, 0, "stand", 0, 0.5, "open"
  local h1, a1, h2, a2, sp = { 9, -13 }, 0.7, { 7, -9 }, 0.9, 0.26
  if tag == "idle" then sink = i == 3 and 1 or 0 h1[2] = h1[2] + (i % 2) a1 = 0.6 + i % 2 * 0.2 sp = 0.2 + i % 3 * 0.06 e = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" lean = 3 sway = -4 sink = i % 2 == 0 and -1 or 0 h1 = { 12, -15 + i % 2 } a1 = 0.1 h2 = { 10, -10 - i % 2 } a2 = 0.3 sp = 0.3
  elseif tag == "windup" then mode = "crouch" sink = i * 0.7 lean = -i * 0.4 ink = 0.5 + i * 0.12 h1 = { 6 - i * 0.4, -12 + i * 1.6 } a1 = 1.6 - i * 0.1 h2 = { 7, -6 } a2 = 0.6 e = i == 4 and "glow" or "open"
  elseif tag == "act" then mode = "trail" lean = 5 sway = -6 sink = 1 h1 = { 15 - i, -14 } a1 = -0.1 h2 = { 13 - i, -9 } a2 = 0.2 sp = 0.42 - i * 0.08 e = "glow" ink = 0.2
  elseif tag == "recover" then mode = "splay" sink = 2 lean = 2 h1 = { 8, -7 } a1 = 1.4 h2 = { 5, -6 } a2 = 1.5 ink = 0 e = "half"
  elseif tag == "hit" then x = -4 lean = -4 mode = "splay" h1 = { 7, -20 } a1 = -0.9 h2 = { -6, -19 } a2 = -2 sp = 0.4 e = "none"
  else
    if i >= 4 then
      if i == 4 then F.robe(g, { x = -5, y0 = -7, y1 = 0, w0 = 5, w1 = 9, ramp = GREY, k = -0.1 }) end
      lastpage(g, i, 3)
      return
    end
    sink, mode, lean, e = i * 3.4, "splay", -i, "none" h1 = { 9, -9 + i * 2 } a1 = 1.3 h2 = { -7, -8 + i * 2 } a2 = 1.8
  end
  leg(g, x - 1.5, -5, 2, mode, i, { ramp = GREY, boot = LEATHER }) leg(g, x + 1.6, -5, 1, mode, i, { ramp = GREY, boot = LEATHER })
  local sy = -19 + sink
  F.arm(g, { x0 = x + lean - 1, y0 = sy + 4, x1 = x + h2[1] - 2, y1 = h2[2], r = 2, r1 = 1.7, ramp = GREY, bend = -1, bendy = 2, k = -0.16 })
  fingers(g, x + h2[1], h2[2], a2, 6, sp)
  F.robe(g, { x = x, y0 = sy, y1 = -1.4 + min(1, sink * 0.2), w0 = 4.6, w1 = 7.4, waist = 4.2, waistAt = 0.5, ramp = GREY, yaw = 0.5, n = 7, sway = sway, lean = lean, k = 0.14, torn = 0.12, mat = function(u, t)
    if t > 0.5 and t < 0.56 then return PAPER, -0.3 end
  end })
  -- Cordone, calamaio alla cintura, macchie sulle maniche.
  local wx = x + lean * 0.5 + sway * 0.25
  g.line(wx + 1, sy + 10, wx + 1, sy + 15, "#b49a80") g.px(wx + 1, sy + 16, "#d8c49a")
  g.ball { cx = wx + 5, cy = sy + 11, rx = 2.2, ry = 2, ramp = INKR, k = 0.1 } g.px(wx + 5, sy + 8.4, "#dabe74") g.px(wx + 4, sy + 10, "#92bae8")
  hood(g, x + lean, sy - 3, 6, GREY, { tail = -sway * 0.3, k = 0.18 })
  eyes(g, x + lean + 1, sy - 3, e, "#5c8ace", INK3, 3)
  F.arm(g, { x0 = x + lean + 1.6, y0 = sy + 4, x1 = x + h1[1] - 2, y1 = h1[2], r = 2.2, r1 = 1.9, ramp = GREY, cuff = GREY, bend = 1, bendy = 2.4, k = 0.06 })
  local tx, ty = x + h1[1], h1[2]
  if tag ~= "act" and tag ~= "hit" and tag ~= "death" then quill(g, tx + 4, ty + 5, -2.1 + (tag == "windup" and 0.2 * i or 0), 13, ink > 0) end
  fingers(g, tx, ty, a1, 7, sp)
  if tag == "windup" then for q = 1, i do drop(g, tx + 3 + q % 2, ty + 7 - q * 3) end if i == 4 then g.fxring(tx + 4, ty + 3, 6, 6, "#5c8aceb0", 0.4) end
  elseif tag == "act" then for q = 0, 3 do g.fxline(tx + 4 + i * 2, ty - 3 + q * 2.4, tx + 9 + i * 2, ty - 5 + q * 3.4, q % 2 == 0 and "#92bae8c0" or "#28427e") end drop(g, tx - 2 - i * 2, ty + 5 + i, true)
  elseif tag == "move" and i % 2 == 1 then dust(g, -8, 0, 1) drop(g, -10, -4 - i)
  elseif tag == "death" then for q = 0, 2 do drop(g, x - 5 + q * 5, -3 - i + q % 2 * 2) end end
end

-- ─── Censore: gigante curvo, benda nera, forbici più grandi di lui ─────────────────────────────────────────────

-- Forbici con il perno in (x, y), puntate verso `ang`, aperte di `op`.
local function scissors(g, x, y, ang, op, len, k)
  for s = -1, 1, 2 do
    local a = ang + s * op
    local at = frame(x, y, a)
    -- Lama: dorso scuro, filo chiaro.
    local p = {}
    for _, q in ipairs { { -3, -1.6 * s }, { len * 0.3, -3.6 * s }, { len, 0.6 * s }, { 0, 2 * s } } do local px, py = at(q[1], q[2]) p[#p + 1] = { px, py } end
    g.poly(p, STEEL, function(px, py)
      local dx, dy = px + 0.5 - x, py + 0.5 - y
      local b = (-dx * sin(a) + dy * cos(a)) * s
      return (b > -0.4 and 0.92 or 0.52) + (k or 0) - (s > 0 and 0.1 or 0)
    end)
    -- Manico: gambo e anello di ferro nero, dalla parte opposta.
    local b = ang + PI - s * (op * 0.8 + 0.16)
    local hx, hy = x + cos(b) * 9, y + sin(b) * 9
    g.limb { x0 = x, y0 = y, x1 = hx, y1 = hy, r0 = 1.9, r1 = 1.5, ramp = IRON, k = 0.34 }
    g.part()
    for t = 0, 39 do local w = t / 40 * PI * 2 for r = 3, 4 do g.set(hx + cos(b) * 3.4 + cos(w) * r * 1.2, hy + sin(b) * 3.4 + sin(w) * r * 1.1, IRON, 0.82 - 0.2 * sin(w + 0.7)) end end
  end
  g.ball { cx = x, cy = y, rx = 2.2, ramp = BRASS, k = 0.12 }
end

local function censore(g, tag, i)
  local x, sink, lean, mode, sway = -3, 0, 2, "stand", 0
  local px, py, ang, op, len = 12, -20, 0.6, 0.1, 33
  if tag == "idle" then sink = ({ 0, 0.6, 1.2, 0.6 })[i] py = py + sink op = 0.08 + (i == 3 and 0.1 or 0)
  elseif tag == "move" then mode = "walk" sink = i % 2 == 0 and -1 or 0 lean = 3 sway = i <= 2 and -1.5 or 0.5 py = py + (i % 2 == 0 and -1 or 0) op = i % 2 == 0 and 0.16 or 0.05
  elseif tag == "windup" then
    lean = 2 - i * 1.3 sink = -i * 0.4 px, py = 14 - i * 1, -19 - i * 6.6 ang = ({ 0.2, -0.3, -0.62, -0.78 })[i] op = i * 0.13
    mode = "splay"
  elseif tag == "act" then mode = "splay" sink = 4 lean = 7 px, py = 13, -13 + i ang = ({ 0.34, 0.26, 0.22 })[i] op = ({ 0.3, 0.02, 0.02 })[i] sway = -3
  elseif tag == "recover" then mode = "splay" sink = 4 - i lean = 6 - i px, py = 13, -12 ang = 0.3 op = 0.03
  elseif tag == "hit" then x = -5 lean = -2 op = 0.2 ang = 0.4
  else
    if i >= 4 then
      if i < 6 then
        F.robe(g, { x = -8, y0 = -9 + i, y1 = 0, w0 = 10, w1 = 15, ramp = HUSH, k = -0.16 })
        scissors(g, 2, -5, 0.05, 0.14, 28, -0.06 * (i - 3))
      end
      lastpage(g, i, -4)
      return
    end
    sink, lean, mode = i * 4, 2 - i, "splay" px, py = 12, -15 + i * 3 ang, op = 0.6 - i * 0.16, 0.1 + i * 0.06
  end
  leg(g, x - 5, -8, 2, mode, i, { r = 3, st = 0.8, boot = LEATHER }) leg(g, x + 5, -8, 1, mode, i, { r = 3, st = 0.8, boot = LEATHER })
  local sy = -37 + sink
  local function arm(side)
    local hx, hy = px - cos(ang) * 9 - sin(ang) * side * 3.6, py - sin(ang) * 9 + cos(ang) * side * 3.6
    F.arm(g, { x0 = x + lean + (side < 0 and -7 or 8), y0 = sy + 6, x1 = x + hx, y1 = hy, r = 3.4, r1 = 2.6, ramp = HUSH, cuff = STEEL, hand = K.PALE, hr = 2.8, bend = side < 0 and 1 or -1.5, bendy = tag == "windup" and 0 or 4, k = side < 0 and -0.24 or -0.02 })
  end
  arm(-1)
  -- Corpo: veste viola quasi nera, grembiule di cuoio con strisce di parole tagliate.
  F.robe(g, { x = x, y0 = sy, y1 = -2 + min(1, sink * 0.2), w0 = 10.5, w1 = 14, waist = 11.6, waistAt = 0.45, ramp = HUSH, yaw = 0.45, n = 8, sway = sway, lean = lean, k = -0.1, hem = IRON, hemh = 0.05, mat = function(u, t)
    if abs(u) < 0.62 and t > 0.2 and t < 0.86 then return LEATHER, abs(u) > 0.52 and -0.26 or -0.1 - 0.08 * max(0, sin(u * 9 + t * 3)) end
    if t > 0.42 and t < 0.48 then return IRON, 0.16 end
  end })
  for q = 0, 3 do local lx = x + lean * 0.5 - 3 + q * 3.4 for y = 0, 6 + q % 2 * 3 do g.px(lx + (y > 5 and 1 or 0), sy + 19 + y, y % 4 == 2 and "#080a14" or (q % 2 == 0 and "#d8c49a" or "#b49a80"), true) g.px(lx + 1, sy + 19 + y, y % 4 == 2 and INK2 or "#84706c", true) end end
  -- Collare di ferro e testa bassa, avanti alle spalle: benda nera, sotto niente bocca.
  local hx, hy = x + lean * 1.5 + 5, sy - 1
  g.ball { cx = x + lean, cy = sy + 2.4, rx = 9.4, ry = 3.6, ramp = HUSH, k = -0.06 }
  F.head(g, { x = hx, y = hy, r = 6.4, ry = 7.2, yaw = 0.6, ramp = K.PALE, k = 0.02, eyes = "none", sunk = 0.16 })
  g.ball { cx = hx, cy = hy, rx = 6.9, ry = 7.6, yaw = 0.6, mat = function(u, v) if v > -0.42 and v < 0.14 then return IRON, (abs(v + 0.14) < 0.08 and 0.1 or -0.12) end end }
  g.line(hx + 1, hy + 4, hx + 4, hy + 4, "#7ea6a6", true)
  g.limb { x0 = hx - 6, y0 = hy - 1, x1 = hx - 11 + sway * 0.6, y1 = hy + 4, r0 = 1.4, r1 = 0.8, ramp = IRON, k = 0.12 } g.limb { x0 = hx - 6, y0 = hy, x1 = hx - 9 + sway * 0.6, y1 = hy + 8, r0 = 1.3, r1 = 0.7, ramp = IRON, k = 0 }
  if tag == "windup" and i == 4 then g.px(hx + 1, hy - 1, "#8e70cc", true) g.px(hx + 4, hy - 1, "#8e70cc", true) end
  scissors(g, x + px, py, ang, op, len)
  arm(1)
  if tag == "windup" then
    if i >= 3 then for s = -1, 1, 2 do local tx, ty = x + px + cos(ang + s * op) * len, py + sin(ang + s * op) * len for d = 1, i - 1 do g.fxp(tx + d, ty, "#fbfde8") g.fxp(tx - d, ty, "#ccd8d8") g.fxp(tx, ty + d, "#ccd8d8") g.fxp(tx, ty - d, "#fbfde8") end end end
  elseif tag == "act" then
    for q = 0, 2 do g.fxring(x + 18, -2, 12 + i * 4 + q * 3, 3 + i + q, q == 0 and "#fbfde8" or "#8e70ccb0", 0.2 + q * 0.2) end
    dust(g, 24, i) dust(g, -20, i) for q = 0, 4 do scrap(g, x + 12 + q * 5 - i, -10 - (q * 7) % 11 - i * 2, q) end
  elseif tag == "move" and i % 2 == 1 then dust(g, i == 1 and 8 or -16, 0, 1)
  elseif tag == "recover" then for q = 0, 2 do scrap(g, x + 14 + q * 6, -8 + i * 2 + q % 2 * 2, q) end
  elseif tag == "death" then for q = 0, 3 do drop(g, x - 9 + q * 6, -4 - i * 2 + q % 2 * 3, true) end end
end

-- ─── Tarlo: segmenti color cuoio, mandibole a pennino ──────────────────────────────────────────────────────────

local function tarlo(g, tag, i)
  local n, pts = 6, {}
  local e, open, nx, ny, na = "open", 0.3, 0, 0, 0
  local roll = nil
  for q = 0, n - 1 do pts[q + 1] = { -11 + q * 4, -4.6 } end
  if tag == "idle" then for q = 1, n do pts[q][2] = pts[q][2] - max(0, sin(q * 0.9 + i * 0.6)) * 1.2 end pts[n][2] = -7.4 + (i == 3 and 1 or 0) pts[n - 1][2] = -6 open = i % 2 * 0.24 + 0.2 e = i == 4 and "half" or "open"
  elseif tag == "move" then for q = 1, n do pts[q][2] = pts[q][2] - max(0, sin(q * 1.3 - i * PI / 2)) * 3.4 pts[q][1] = pts[q][1] * (i % 2 == 0 and 0.9 or 1.04) end
  elseif tag == "windup" then roll = i / 4 e = i == 4 and "glow" or "open"
    for q = 1, n do local a = PI * 0.75 + (q - 1) / n * PI * 1.75 local rx, ry = -3 + cos(a) * 6, -7.6 + sin(a) * 5.4 pts[q][1] = pts[q][1] + (rx - pts[q][1]) * roll pts[q][2] = pts[q][2] + (ry - pts[q][2]) * roll end open = 0.1
  elseif tag == "act" then for q = 1, n do pts[q] = { -13 + q * 5 - i, -6 - sin(q / n * PI) * 1.6 } end open = ({ 0.7, 0.05, 0.2 })[i] e = "glow"
  elseif tag == "recover" then for q = 1, n do pts[q][2] = -3.6 - (q % 2) end open = 0.6 e = "half"
  elseif tag == "hit" then for q = 1, n do pts[q][2] = pts[q][2] - (q - 1) * 1.6 pts[q][1] = pts[q][1] - 2 end open = 0.8 e = "none"
  else
    if i >= 4 then lastpage(g, i, 0) if i == 4 then for q = 0, 2 do g.ball { cx = -9 + q * 7, cy = -5 - q % 2, rx = 2.6, ry = 2.2, ramp = LEATHER, k = -0.1 } end end return end
    e, open = "none", 0.7 for q = 1, n do pts[q][2] = -4 - (i == 1 and q % 2 * 2 or 0) pts[q][1] = pts[q][1] + (q - 3) * i * 0.7 end
  end
  -- Zampette, poi segmenti dalla coda alla testa.
  if not roll or roll < 0.6 then for q = 2, n - 1 do local w = tag == "move" and ((q + i) % 2) * 2 - 1 or 0 g.limb { x0 = pts[q][1], y0 = pts[q][2] + 2, x1 = pts[q][1] + w, y1 = tag == "act" and pts[q][2] + 4 or -0.6, r = 0.8, ramp = LEATHER, k = -0.1 } end end
  for q = 1, n - 1 do
    local r = ({ 2.6, 3.4, 4, 4.2, 4 })[q]
    g.ball { cx = pts[q][1], cy = pts[q][2], rx = r, ry = r * 0.95, mat = function(u, v) return LEATHER, (abs(u + 0.5) < 0.16 and -0.24 or 0.06) + (v < -0.45 and 0.06 or 0) end }
    if q % 2 == 0 then g.px(pts[q][1], pts[q][2] - r + 1, "#e4c48c", true) end
  end
  local hx, hy = pts[n][1], pts[n][2]
  na = (tag == "act" and 0 or tag == "windup" and 0.9 * roll or 0.18)
  g.ball { cx = hx, cy = hy, rx = 4.2, ry = 3.9, ramp = LEATHER, k = 0.18 }
  -- Pennino spaccato in due: le mandibole.
  for s = -1, 1, 2 do
    local a = na + s * open
    local at = frame(hx + cos(na) * 3, hy + 0.8 + sin(na) * 3, a)
    local p = {}
    for _, q in ipairs { { -1, 0 }, { 2, 2 * s }, { 7.4, 0 }, { 2, -0.2 * s } } do local px, py = at(q[1], q[2]) p[#p + 1] = { px, py } end
    g.poly(p, BRASS, function() return s < 0 and 0.86 or 0.56 end)
    local px, py = at(7, 0) g.px(px, py, (tag == "windup" or tag == "act") and INK3 or "#30262a")
  end
  eyes(g, hx, hy - 1.6, e, "#f1e6c0", "#080a14", 2)
  for s = 0, 1 do g.line(hx - 1 + s * 2, hy - 3, hx - 2 + s * 4, hy - 7 + (tag == "act" and 3 or i % 2), "#48281e") end
  if tag == "act" then F.streaks(g, -22, -9, 3, 8 - i, 3) for q = 0, 2 do scrap(g, hx + 8 + q * 2, hy - 4 + q * 3, q) end
  elseif tag == "windup" then for q = 0, i - 1 do g.fxp(-3 + cos(q * 1.9 + i) * 10, -7.6 + sin(q * 1.9 + i) * 8, "#5c8aceb0") end
  elseif tag == "move" and i % 2 == 0 then scrap(g, -15, -1, i)
  elseif tag == "death" then drop(g, hx, -7 - i, true) end
end

-- ─── Pagina Volante: un foglio strappato che cerca il suo libro; si piega ad aeroplano ─────────────────────────

local function pagina(g, tag, i)
  local cy, wave, amp, tilt, ink = -20, i * PI / 2, 2.2, -0.16, 3
  local plane, crumple = 0, 0
  if tag == "idle" then cy = cy + ({ 0, -1, -2, -1 })[i]
  elseif tag == "move" then amp = 3.2 tilt = -0.34 cy = cy + (i % 2 == 0 and -2 or 0)
  elseif tag == "windup" then plane = i / 4 cy = cy - i * 0.6 ink = 3 + i
  elseif tag == "act" then plane = 1 cy = cy + 1 ink = 7 - i * 2
  elseif tag == "recover" then amp = 1 tilt = 0.5 - i * 0.2 cy = cy + 5 - i * 2 ink = 0
  elseif tag == "hit" then crumple = 1 cy = cy + 1
  else
    if i >= 4 then lastpage(g, i, 0) return end
    cy = cy + i * 4.4 tilt = 0.2 * i amp = 3 ink = 3 - i
  end
  if crumple > 0 then
    g.ball { cx = -2, cy = cy, rx = 7, ry = 6.4, mat = function(u, v) return PAPER, (hash(floor(u * 4), floor(v * 5)) - 0.5) * 0.5 end }
    g.px(0, cy - 1, INK1) g.px(3, cy - 1, INK1) for q = 0, 2 do scrap(g, -10 + q * 9, cy - 8 + q * 3, q) end
    return
  end
  if plane >= 0.75 then
    -- Aeroplano di carta: due ali e la chiglia; l'inchiostro è corso nella punta.
    local dx = tag == "act" and 3 - i or -2
    local a = tag == "act" and 0.04 or -0.2
    local at = frame(dx, cy, a)
    local function P(l) local p = {} for _, q in ipairs(l) do local x, y = at(q[1], q[2]) p[#p + 1] = { x, y } end return p end
    g.poly(P { { -12, -6 }, { 14, 0 }, { -8, 1 } }, PAPER, function() return 0.62 end)
    g.poly(P { { -11, 1 }, { 14, 0 }, { -7, 7 } }, PAPER, function(px, py) return 0.4 + (py - cy) * 0.01 end)
    g.poly(P { { -14, 2 }, { 14, 0 }, { -10, -1 } }, PAPER, function() return 0.94 end)
    for q = 0, 8 do local x, y = at(13 - q, 0) g.px(x, y, q < 4 and INK1 or INK2, true) if q < 5 then local x2, y2 = at(12 - q, 1) g.px(x2, y2, INK2, true) end end
    local ex, ey = at(2, -1.4) g.px(ex, ey, INK1) g.px(ex + 1, ey, INK1)
    if tag == "act" then for s = -1, 1, 2 do g.fxline(4 + i * 3, cy + s * (4 + i), 15 + i * 2, cy + s * (1 + i * 2), "#fffbe0") g.fxline(2 + i * 3, cy + s * (5 + i), 13 + i * 2, cy + s * (2 + i * 2), "#92bae8a0") end F.streaks(g, -21, cy - 4, 3, 7 - i, 4)
    elseif i == 4 then F.flare(g, 12, cy - 2, 5) end
    return
  end
  -- Foglio che ondeggia: colonne di 1 px, con l'altezza che segue l'onda.
  g.part()
  local hw, hh = 10 - plane * 3, 9 - plane * 2
  local function at(a, b) local w = sin(a * 0.42 + wave) * amp * (0.4 + 0.6 * abs(a) / 10) return cos(tilt) * a - sin(tilt) * b * 0.5, cy + sin(tilt) * a + b * (1 - 0.1 * abs(sin(a * 0.3 + wave))) + w end
  for a = -hw, hw, 0.5 do
    local v = 0.72 + 0.2 * cos(a * 0.42 + wave) + (plane > 0 and a > 0 and -0.12 or 0)
    for b = -hh, hh, 0.5 do
      local torn = (a > hw - 2.2 and hash(floor(b), 4) > 0.45) or (b > hh - 1.4 and hash(floor(a), 9) > 0.5)
      if not torn then
        local x, y = at(a, b)
        g.set(floor(x + 0.5), floor(y + 0.5), PAPER, v - (abs(a) > hw - 1 and 0.16 or 0) - (b > hh - 2 and 0.12 or 0))
      end
    end
  end
  for r = 0, 5 do for a = -7, 6 do
    if (r < ink or r > 4) and hash(a, r, 3) > 0.3 and not (r < 3 and abs(a - 1) < 5) then local x, y = at(a, -6 + r * 2.5) g.px(x, y, INK2, true) end end end
  -- Bordi intrisi e due occhi di macchia.
  for b = -8, 8, 0.7 do if hash(floor(b * 2), 6) > 0.3 then local x, y = at(-hw + 0.6, b) g.px(x, y, INK2, true) end end
  local dead = tag == "recover" or tag == "death"
  for s = 0, 1 do local x, y = at(-1 + s * 4, -3) g.px(x, y, dead and "#84706c" or INK1, true) g.px(x, y + 1, dead and "#b49a80" or INK1, true) if not dead and not (tag == "idle" and i == 4) then g.px(x + 1, y, INK2, true) g.px(x, y + 2, INK3, true) end end
  if tag == "move" or tag == "death" then drop(g, -12, cy + 6 + i) end
  if tag == "windup" then for q = 1, i + 1 do g.fxp(9 - q * 2, cy - 11 + q, "#5c8ace") end end
end

-- ─── Calamaio: boccetta di vetro che trabocca, penna in testa ──────────────────────────────────────────────────

local function inchiostro(g, tag, i)
  local x, y, a, lvl, e, sq = 0, 0, 0, 0.62, "open", 0
  if tag == "idle" then sq = ({ 0, 0.3, 0.6, 0.3 })[i] lvl = 0.6 + sq * 0.05 e = i == 4 and "half" or "open"
  elseif tag == "move" then a = ({ 0.1, 0, -0.1, 0 })[i] y = i % 2 == 0 and -2 or 0
  elseif tag == "windup" then a = -0.12 * i lvl = 0.62 + i * 0.09 e = i == 4 and "glow" or "open" x = -i * 0.5
  elseif tag == "act" then a = ({ 0.62, 0.7, 0.5 })[i] lvl = 0.6 - i * 0.12 x = 2 e = "glow"
  elseif tag == "recover" then a = 0.24 - i * 0.08 lvl = 0.1 + i * 0.08 e = "half"
  elseif tag == "hit" then a = -0.4 x = -3 e = "none"
  else
    if i >= 4 then
      if i < 6 then for q = 0, 4 do g.poly({ { -10 + q * 5, -1 }, { -8 + q * 5, -5 + q % 2 * 2 }, { -6 + q * 5, -1 } }, INKR, function() return 0.62 - (i - 4) * 0.2 end) end end
      lastpage(g, i, 0) return
    end
    a, lvl, e = 0.3 * i, 0.5 - i * 0.12, "none"
  end
  spill(g, x, -0.4, tag == "act" and 14 or 9 + i % 2)
  local at = frame(x, -2 + y, a)
  -- Boccetta: vetro sfaccettato, l'inchiostro resta in piano anche quando si inclina.
  local surf = -2 + y - 19 * lvl
  local W = curve { { 0, 3.4 }, { 0.16, 3.4 }, { 0.2, 5 }, { 0.36, 9.4 }, { 0.88, 10 }, { 1, 8.4 } }
  g.part()
  for yy = -30, 2 do for xx = -20, 20 do
    local dx, dy = xx + 0.5 - x, yy + 0.5 + 2 - y
    local u, v = dx * cos(a) + dy * sin(a), -dx * sin(a) + dy * cos(a)
    if v <= 0 and v >= -21 then
      local t = 1 + v / 21
      local w = W(1 - (1 - t)) if w and abs(u) < w then
        local q = u / w
        local full = yy > surf + sin(xx * 0.9 + i) * 0.5
        local r, val
        if abs(q) > 0.8 or v > -1.6 then r, val = INKR, q < 0 and 0.72 or 0.46
        elseif full then r, val = INKR, 0.16 + (yy < surf + 1.6 and 0.24 or 0) + (q < -0.4 and 0.08 or 0)
        else r, val = INKR, 0.5 + (q < -0.2 and 0.14 or 0) end
        if abs(q + 0.56) < 0.09 and t > 0.4 and t < 0.86 then r, val = MARBLE, 0.9 end
        g.set(xx, yy, r, val)
      end
    end
  end end
  -- Collo d'ottone, etichetta strappata, penna.
  quad(g, at, -4.4, -20.6, 4.4, -18, BRASS, function(px) return 0.8 - (px - x) * 0.04 end)
  -- Cartellino legato al collo, di lato: un'etichetta sul davanti sembrerebbe una bocca.
  local tx0, ty0 = at(-5, -17)
  g.line(tx0, ty0, tx0 - 4, ty0 + 3, "#b49a80") g.plate(tx0 - 8, ty0 + 3, 6, 5, PAPER, 0.7) g.px(tx0 - 6, ty0 + 5, INK2) g.px(tx0 - 5, ty0 + 5, INK2)
  local ex, ey = at(-0.6, -11.6)
  eyes(g, ex, ey, e, "#d2ecf8", "#5c8ace", 4)
  if tag ~= "act" or i == 3 then local qx, qy = at(1, -19) quill(g, qx, qy, a - 1.15, 13, true) else quill(g, x - 9, -20 - i, -2.2, 12, true) end
  -- Colature dal collo.
  for q = 0, 2 do local lx, ly = at(-4 + q * 4, -17.6) for d = 0, 2 + (q + i) % 3 do g.px(lx, ly + d, d == 0 and INK3 or INK1, true) end end
  if tag == "windup" then local tx, ty = at(0, -22) for q = 1, i do g.fxp(tx - 3 + q * 1.6, ty - q % 3 * 2, "#5c8ace") g.fxp(tx - 3 + q * 1.6, ty + 1 - q % 3 * 2, INK3) end
  elseif tag == "act" then local tx, ty = at(0, -21) for q = -2, 2 do drop(g, tx + 3 + i * 3 - abs(q), ty + q * 4 + i, true) end
  elseif tag == "recover" then local tx, ty = at(4, -18) drop(g, tx, ty + 6 + i * 3) end
end

-- ─── Tomo: libro chiuso a chiave alto come l'eroe; si alza sul dorso e cade aperto ─────────────────────────────

local function cover(g, at, a0, b0, a1, b1, face, k)
  quad(g, at, a0, b0, a1, b1, LEATHER, function(px, py) return 0.52 + (k or 0) + (hash(px // 2, py // 2, 5) - 0.5) * 0.1 end)
  -- Cornice impressa e angoli d'ottone.
  for a = a0 + 3, a1 - 3 do for _, b in ipairs { b0 + 3, b1 - 3 } do local x, y = at(a, b) g.px(x, y, "#dabe74", true) end end
  for b = b0 + 3, b1 - 3 do for _, a in ipairs { a0 + 3, a1 - 3 } do local x, y = at(a, b) g.px(x, y, "#866838", true) end end
  for _, c in ipairs { { a0, b0, 1, 1 }, { a1, b0, -1, 1 }, { a0, b1, 1, -1 }, { a1, b1, -1, -1 } } do
    local p = {} for _, q in ipairs { { 0, 0 }, { 6, 0 }, { 0, 6 } } do local x, y = at(c[1] + q[1] * c[3], c[2] + q[2] * c[4]) p[#p + 1] = { x, y } end
    g.poly(p, BRASS, function() return 0.7 + (k or 0) end)
    local x, y = at(c[1] + 2 * c[3], c[2] + 2 * c[4]) g.px(x, y, "#f8e8b0", true)
  end
end
local function tomo(g, tag, i)
  local x, base, a, mode, ink = -1, -5, 0, "stand", 0
  if tag == "idle" then base = base + ({ 0, 0.5, 1, 0.5 })[i]
  elseif tag == "move" then mode = "walk" a = ({ 0.06, 0, -0.06, 0 })[i] base = base + (i % 2 == 0 and -1 or 0)
  elseif tag == "windup" then a = -0.05 * i base = base - i * 1.8 x = x - i ink = i
  elseif tag == "act" or tag == "recover" then
    -- Aperto a terra: due pagine enormi, l'inchiostro schizza fuori e resta bianco.
    local sq = tag == "act" and ({ 0, 1, 1 })[i] or 1
    local lift = tag == "recover" and i * 3 or 0
    for s = -1, 1, 2 do
      local p = { { 0, -4 }, { s * 25, -5 - lift }, { s * 27, 0 - lift * 0.4 }, { 0, 0 } }
      g.poly(p, LEATHER, function() return s < 0 and 0.56 or 0.44 end)
      g.poly({ { 0, -13 + sq }, { s * 12, -15 + sq - lift * 0.6 }, { s * 24, -12 - lift }, { s * 24, -4 - lift }, { s * 12, -6 - lift * 0.6 }, { 0, -3 } }, PAPER, function(px, py) return (s < 0 and 0.86 or 0.74) - abs(px) * 0.004 - (py > -5 and 0.22 or 0) end)
      if tag == "act" then for r = 0, 3 do for q = 3, 20 do if hash(q, r, s) > 0.3 + i * 0.2 then g.px(s * q, -12 + r * 2, INK2, true) end end end end
      for q = 0, 2 do g.px(s * 25, -4 - lift * 0.8 + q, "#dabe74") end
    end
    g.line(0, -13 + sq, 0, -3, "#84706c")
    -- La serratura spezzata penzola di lato.
    g.plate(24, -2 - lift, 6, 5, BRASS, 0.6)
    if tag == "act" then
      g.fxring(0, -1, 22 + i * 4, 4 + i, "#fffbe0", 0.15) g.fxring(0, -1, 17 + i * 4, 3 + i, "#28427e", 0.3)
      dust(g, 24, i) dust(g, -24, i) for q = 0, 5 do drop(g, -15 + q * 6, -16 - (q * 5) % 7 - i * 3, q % 2 == 0) end
    else for q = 0, 2 do scrap(g, -12 + q * 11, -20 - q % 2 * 4 + i * 2, q) end end
    return
  elseif tag == "hit" then a = -0.12 x = x - 2
  else
    if i >= 4 then
      if i < 6 then local at = frame(0, 0, 0) cover(g, at, -16, -8 + i, 16, 0, false, -0.1 * (i - 3)) end
      lastpage(g, i, 0) return
    end
    a, base = 0.16 * i, base + i * 1.6 mode = "splay"
  end
  local hip = min(-6, base - 1) leg(g, x - 5, hip, 2, mode, i, { r = 2.6, st = 0.6, ramp = LEATHER, boot = LEATHER }) leg(g, x + 6, hip, 1, mode, i, { r = 2.6, st = 0.6, ramp = LEATHER, boot = LEATHER })
  local at = frame(x, base, a)
  -- Copertina dietro, blocco di pagine, copertina davanti.
  quad(g, at, -8, -38, 17, 0, LEATHER, function() return 0.3 end)
  quad(g, at, -8, -37, 15.6, -1.4, PAPER, function(px, py) return (floor(px) % 2 == 0 and 0.72 or 0.5) - (py > base - 4 and 0.16 or 0) end)
  if ink > 0 then for q = 0, ink * 7 do local px, py = at(13 + q % 2, -2 - q) g.px(px, py, INK2, true) px, py = at(14.6, -2 - q * 0.8) g.px(px, py, INK3, true) end end
  cover(g, at, -14, -39.5, 11, 0.6, true, tag == "windup" and 0.04 * i or 0)
  -- Dorso con i nervi.
  for r = 0, 3 do quad(g, at, -15.4, -35 + r * 10, -11.6, -32 + r * 10, LEATHER, function() return 0.7 end) end
  -- La faccia è una serratura: due borchie, la toppa, e una cinghia che tiene chiuso.
  quad(g, at, -14, -21.6, 16.6, -17.6, LEATHER, function(_, py) return 0.26 end)
  quad(g, at, -5.4, -28, 6.4, -13.4, BRASS, function(px, py) return 0.66 - (px - x) * 0.02 end)
  -- Un occhio solo: la toppa. In carica ci sale l'inchiostro e si accende.
  local st = (tag == "windup" and i >= 3) and "glow" or ((tag == "idle" and i == 4) and "half" or (tag == "hit" or tag == "death") and "none" or "open")
  for v = 0, 7 do
    local h = v < 4 and ({ 1, 2, 2, 1 })[v + 1] or (v < 6 and 0 or 1)
    for u = -h, h + 1 do local kx, ky = at(0.2 + u - 0.5, -25 + v)
      if st ~= "half" or v > 1 then g.px(kx, ky, (tag == "windup" and v >= 7 - i * 2) and (st == "glow" and v < 4 and "#92bae8" or INK3) or "#0c0a14") end end
  end
  if st == "open" then local kx, ky = at(0.2, -23.6) g.px(kx, ky, "#f1e6c0") end
  if tag == "windup" then for q = 0, i do g.fxp(x + 14 + q % 2 * 2, base - 8 - q * 6, "#5c8ace") end dust(g, -14, i, 1)
  elseif tag == "move" and i % 2 == 1 then dust(g, i == 1 and 9 or -13, 0, 1)
  elseif tag == "death" then for q = 0, 3 do drop(g, x + 12, base - 6 - q * 6 + i * 2, true) end end
end

-- ─── Segnalibro: nastro vino a due punte, si muove come una biscia ─────────────────────────────────────────────

local function segnalibro(g, tag, i)
  local n, pts, e = 15, {}, "open"
  local function lay(fn) for q = 0, n do local t = q / n pts[q + 1] = { fn(t) } end end
  if tag == "idle" then local p = i * PI / 2 lay(function(t) return -13 + t * 19, -2 - sin(t * 7 + p) * 1 - max(0, t - 0.6) ^ 1.2 * 34 end) e = i == 4 and "half" or "open"
  elseif tag == "move" then local p = i * PI / 2 lay(function(t) return -16 + t * 29, -4 - sin(t * 8 - p) * 3 * (1.1 - t * 0.5) - t * t * 6 end)
  elseif tag == "windup" then local k = i / 4 lay(function(t) return -8 + t * 14 - k * 3 + sin(t * 9) * 4 * k, -2 - t * (12 + k * 8) + cos(t * 9) * 1.6 * k end) e = i == 4 and "glow" or "open"
  elseif tag == "act" then lay(function(t) return -23 + t * 41 - i, -9 - sin(t * PI) * (2 - i) - sin(t * 10 + i * 2) * 0.8 end) e = "glow"
  elseif tag == "recover" then lay(function(t) return -14 + t * 24, -2 - max(0, sin(t * 6 + i)) * 3 end) e = "half"
  elseif tag == "hit" then lay(function(t) return -10 + t * 14, -4 - t * 16 + sin(t * 12) * 3 end) e = "none"
  else
    if i >= 4 then lastpage(g, i, 0) if i == 4 then g.limb { x0 = -12, y0 = -2, x1 = 6, y1 = -5, r = 1.8, ramp = WINE, k = -0.1 } end return end
    lay(function(t) return -14 + t * 25, -2 - (1 - i / 4) * sin(t * 5) * 6 end) e = "none"
  end
  -- Il nastro: un lato chiaro e uno scuro a seconda di come gira; filo d'oro lungo i bordi.
  g.part()
  for q = 1, n do
    local a, b = pts[q], pts[q + 1]
    local dx, dy = b[1] - a[1], b[2] - a[2]
    local L = max(0.01, math.sqrt(dx * dx + dy * dy))
    local nx, ny = -dy / L, dx / L
    local side = 0.33 + 0.16 * cos(q * 0.9 + i) + (ny < 0 and -0.08 or 0)
    for s = 0, 7 do for h = -2.6, 2.6, 0.5 do
      local x, y = a[1] + dx * s / 8 + nx * h, a[2] + dy * s / 8 + ny * h
      if abs(h) > 2.1 then g.set(floor(x + 0.5), floor(y + 0.5), K.GOLD, 0.5) else g.set(floor(x + 0.5), floor(y + 0.5), WINE, side - h * 0.03) end
    end end
  end
  -- Coda a due punte.
  local p0, p1 = pts[1], pts[2]
  local ta = math.atan(p0[2] - p1[2], p0[1] - p1[1])
  for s = -1, 1, 2 do local at = frame(p0[1], p0[2], ta) local p = {} for _, q in ipairs { { -1, 0 }, { -1, 2.8 * s }, { 6, 2.6 * s } } do local x, y = at(q[1], q[2]) p[#p + 1] = { x, y } end g.poly(p, WINE, function() return s < 0 and 0.5 or 0.36 end) end
  -- Testa: fermaglio d'ottone a scudo, senza bocca.
  local h, hb = pts[n + 1], pts[n - 1]
  local ha = math.atan(h[2] - hb[2], h[1] - hb[1])
  if tag == "idle" or tag == "windup" or tag == "hit" then ha = 0.2 - (tag == "windup" and i * 0.08 or 0) end
  local at = frame(h[1], h[2], ha)
  local p = {} for _, q in ipairs { { -3, -4 }, { 3, -4 }, { 8, 0 }, { 3, 4 }, { -3, 4 } } do local x, y = at(q[1], q[2]) p[#p + 1] = { x, y } end
  g.poly(p, BRASS, function(_, py) return 0.6 - (py - h[2]) * 0.05 end)
  local ex, ey = at(1, -1.6)
  eyes(g, ex, ey, e, e == "glow" and "#d0504a" or "#080a14", "#30262a", 3)
  local cx, cy = at(-2, 0) g.ball { cx = cx, cy = cy, rx = 1.2, ramp = WINE, k = 0 }
  if tag == "act" then F.streaks(g, -27, -15, 4, 8 - i, 4) g.fxline(12, -14, 20 + i * 2, -10, "#fffbe0")
  elseif tag == "windup" and i == 4 then F.flare(g, h[1] + 3, h[2], 7)
  elseif tag == "move" and i % 2 == 1 then dust(g, -17, 0, 1) end
end

-- ─── Ceralacca: cera che cola, un timbro d'ottone in testa ─────────────────────────────────────────────────────

local function ceralacca(g, tag, i)
  local x, top, w, heat, e, sy = 0, -14, 8.4, 0, "open", 0
  if tag == "idle" then top = top + ({ 0, 0.6, 1.2, 0.6 })[i] w = w + ({ 0, 0.3, 0.6, 0.3 })[i] e = i == 4 and "half" or "open"
  elseif tag == "move" then top = top + (i % 2 == 0 and -1.6 or 1) w = w + (i % 2 == 0 and -0.8 or 1) x = i % 2
  elseif tag == "windup" then top = top - i * 1.8 w = w - i * 0.5 heat = i / 4 sy = -i * 0.6 e = i == 4 and "glow" or "open"
  elseif tag == "act" then top = -7 + i * 0.6 w = 13 - i * 0.6 heat = 0.8 - i * 0.2 e = "glow"
  elseif tag == "recover" then top = -9 - i w = 11 - i e = "half"
  elseif tag == "hit" then x = -3 w = 9.4 top = -12 e = "none"
  else
    if i >= 4 then
      if i < 6 then g.ball { cx = 0, cy = -2, rx = 13, ry = 2.4, ramp = WINE, k = -0.1 - (i - 4) * 0.1 } F.rod(g, 6, -3, 15, -5, 1.6, BRASS, -0.1) end
      lastpage(g, i, -2) return
    end
    top, w, e = top + i * 3.4, w + i * 1.5, "none"
  end
  -- Pozza e corpo: sciolto in basso, i rivoli scendono.
  g.ball { cx = x, cy = -1.6, rx = w + 3, ry = 2.2, ramp = WINE, k = -0.2 + heat * 0.2 }
  g.lathe { cx = x, y0 = top, y1 = -0.6, w = curve { { 0, w * 0.62 }, { 0.3, w * 0.86 }, { 0.8, w }, { 1, w + 1.6 } }, yaw = 0.4, mat = function(u, t)
    local run = max(0, sin(u * 5.2 + 0.6)) ^ 3
    if heat > 0 and t > 1 - heat * 0.95 and hash(floor(u * 5), floor(t * 9), i) > 0.45 then return K.FIRE, -0.12 end
    return WINE, -0.18 + run * 0.12 - (run > 0.1 and run < 0.35 and 0.1 or 0)
  end }
  for q = 0, 3 do local lx = x - w * 0.6 + q * w * 0.42 local ln = 2 + (q * 2 + i) % 4 for d = 0, ln do g.px(lx, top + 3 + d + q % 2 * 2, d == ln and "#f0926c" or "#a02c3c", true) end end
  -- Braccia di cera, due gocce.
  for s = -1, 1, 2 do local ux = tag == "act" and 4 or 0 g.limb { x0 = x + s * w * 0.8, y0 = top + 5, x1 = x + s * (w + 3 + ux), y1 = top + (tag == "windup" and 1 or 9) + (ux > 0 and -4 or 0), r0 = 2, r1 = 1.5, ramp = WINE, k = s < 0 and -0.22 or -0.08 } end
  eyes(g, x, top + 4, e, heat > 0.5 and "#ffe27a" or "#1a0818", heat > 0.5 and "#f07830" or "#3c1028", 4)
  -- Il timbro: piastra col segno di pausa, manico tornito.
  local ty = top + 1 + sy
  g.lathe { cx = x, y0 = ty - 3, y1 = ty, w = function() return 7 end, ramp = BRASS, k = 0.04 }
  g.lathe { cx = x, y0 = ty - 13, y1 = ty - 3, w = curve { { 0, 2.4 }, { 0.25, 3.6 }, { 0.5, 2 }, { 0.75, 2.8 }, { 1, 2 } }, mat = function(_, t) if t > 0.6 and t < 0.74 then return BRASS, 0.1 end return WOOD, 0.12 end }
  g.ball { cx = x, cy = ty - 14, rx = 2.6, ry = 2, ramp = BRASS, k = 0.1 }
  if tag == "windup" then for q = 0, i do g.haze(x - 7 + q * 4, top - 6 - (q + i) % 3 * 3, 1.8, 2.4, "#a02c3c80", 0.8) end if i == 4 then F.flare(g, x, ty - 14, 5) end
  elseif tag == "act" then
    g.fxring(x, -1, 13 + i * 4, 3 + i, "#ffe27a", 0.15)
    for q = 0, 5 do local h = q * PI / 3 + 0.3 local d = 11 + i * 3.4 g.fxp(x + cos(h) * d, -7 + sin(h) * d * 0.6, "#f0926c") g.fxp(x + cos(h) * d, -6 + sin(h) * d * 0.6, "#a02c3c") g.fxp(x + 1 + cos(h) * d, -6 + sin(h) * d * 0.6, "#a02c3c") end
  elseif tag == "recover" then g.haze(x, top - 16 - i * 2, 3, 2.4, "#8a8688a0", 0.8) end
end

-- ─── Lettore: labbra cucite, il libro bianco davanti al viso. Alza gli occhi e lo sguardo colpisce ─────────────

local function lettore(g, tag, i)
  local x, sink, lean, mode, by, bopen, ink, look, sway = -2, 0, 0, "stand", 0, 1, 2, 1, 0
  local e = "half"
  if tag == "idle" then sink = i == 3 and 1 or 0 look = i % 2 e = "half" ink = 2
  elseif tag == "move" then mode = "walk" sink = i % 2 == 0 and -1 or 0 sway = -1.6
  elseif tag == "windup" then by = i * 1.9 lean = i * 0.3 e = i >= 3 and "inky" or "open" look = 0 ink = 4 - i
  elseif tag == "act" then by = 8 lean = 2 e = "inky" look = 0 ink = 0
  elseif tag == "recover" then by = 9 + i sink = 1 lean = 1 e = "closed" ink = 0 bopen = 0.7
  elseif tag == "hit" then x = -4 lean = -3 mode = "splay" by = 5 e = "closed" bopen = 0.5
  else
    if i >= 4 then
      if i == 4 then F.robe(g, { x = -6, y0 = -7, y1 = 0, w0 = 5, w1 = 9, ramp = K.HABIT, k = -0.1 }) end
      lastpage(g, i, 4) return
    end
    sink, mode, lean, by, e = i * 3.2, "splay", -i, 6 + i * 3, "closed"
  end
  leg(g, x - 1.6, -5, 2, mode, i, { ramp = K.PALE, boot = LEATHER }) leg(g, x + 1.8, -5, 1, mode, i, { ramp = K.PALE, boot = LEATHER })
  local sy = -19 + sink
  local hx, hy = x + lean + 1, sy - 5
  local bx, bty = x + lean + 9, sy - 6 + by
  F.arm(g, { x0 = x + lean, y0 = sy + 3, x1 = bx - 2, y1 = bty + 7, r = 1.8, r1 = 1.4, ramp = K.HABIT, hand = K.PALE, hr = 1.5, bend = 1, bendy = 3, k = -0.12 })
  F.robe(g, { x = x, y0 = sy, y1 = -1.6 + min(1, sink * 0.2), w0 = 4.4, w1 = 6.6, waist = 4, waistAt = 0.46, ramp = K.HABIT, yaw = 0.5, n = 6, sway = sway, lean = lean, k = 0.02, torn = 0.2, mat = function(u, t)
    if t > 0.44 and t < 0.5 then return LEATHER, 0 end
    if u > 0.5 and u < 0.9 and t > 0.6 and t < 0.76 then return GREY, 0.1 end
  end })
  F.head(g, { x = hx, y = hy, r = 5, ry = 5.8, yaw = 0.6, ramp = K.PALE, k = 0.06, eyes = (e == "inky") and "none" or e, look = look, sunk = 0.18 })
  -- Radi capelli dietro, labbra cucite: filo scuro a croci.
  for q = 0, 3 do g.line(hx - 4, hy - 2 + q * 1.6, hx - 6 - q % 2, hy + q * 1.8, "#8a8688") end
  for q = 0, 4 do g.px(hx + 1 + q, hy + 3, "#74424c", true) if q % 2 == 0 then g.px(hx + 1 + q, hy + 2, "#080a14", true) g.px(hx + 1 + q, hy + 4, "#080a14", true) end end
  if e == "inky" then
    for _, d in ipairs { 1, 4 } do g.px(hx + d, hy - 1, INK1) g.px(hx + d, hy, INK1) g.px(hx + d + 1, hy - 1, tag == "act" and "#d2ecf8" or INK2) g.px(hx + d, hy + 1, INK2) if tag == "act" or i == 4 then g.px(hx + d, hy + 2, INK3) end end
  end
  -- Il libro: copertina verso di noi, pagine bianche verso il viso.
  local at = frame(bx, bty, 0.12 + (tag == "recover" and 0.4 or 0))
  local w = 6.5 * bopen
  quad(g, at, -w, -1, w, 10, WINE, function(px) return px < bx and 0.36 or 0.26 end)
  quad(g, at, -w + 0.8, -2.4, w - 0.8, 0.4, PAPER, function() return 0.9 end)
  local s0, s1 = at(0, -1) for q = 0, 10 do local px, py = at(0, q) g.px(px, py, "#1a0818", true) end
  for r = 0, ink - 1 do local px, py = at(-4 + r * 2.4, -3) g.px(px, py, INK2, true) end
  quad(g, at, 1.6, 2.4, 5, 5.4, WINE, function() return 0.5 end)
  F.arm(g, { x0 = x + lean + 1.6, y0 = sy + 4, x1 = bx + 0.5, y1 = bty + 9, r = 2, r1 = 1.5, ramp = K.HABIT, hand = K.PALE, hr = 1.7, bend = 2, bendy = 3, k = 0.08 })
  if tag == "windup" then for q = 0, i - 1 do g.fxp(bx - 5 + q * 2.6, bty - 4 - q % 2 * 2, INK3) g.fxp(bx - 5 + q * 2.6, bty - 5 - q % 2 * 2, "#5c8ace") end if i == 4 then g.fxring(hx + 5, hy, 6, 5, "#92bae8b0", 0.4) end
  elseif tag == "act" then for q = 0, 1 do g.fxline(hx + 7, hy - 1 + q, 20, hy - 1 + q, q == 0 and "#d2ecf8" or "#28427e") end g.fxring(hx + 8 + i * 3, hy, 1.4, 3 + i, "#5c8aceb0", 0.3)
  elseif tag == "death" then drop(g, hx + 5, hy + 6 + i, true) drop(g, hx + 2, hy + 9 + i) end
end

-- ─── Bibliotecaria: abito viola scuro, crocchia, occhiali tondi, dito alle labbra ──────────────────────────────

local function bibliotecaria(g, tag, i)
  local x, sink, lean, sway, e, glint = -1, 0, 0, 0, "open", false
  local h1, h2 = { 5.4, -26 }, { 7, -14 }
  local fing = "hush"
  if tag == "idle" then sink = ({ 0, 0.4, 1, 0.4 })[i] e = i == 4 and "half" or "open" glint = i == 2
  elseif tag == "move" then sink = i % 2 == 0 and -1 or 0 lean = 2 sway = i <= 2 and -3 or -1.6 h2 = { 9, -15 - i % 2 }
  elseif tag == "windup" then lean = -i * 0.4 glint = i >= 3 h2 = { 5 + i, -16 - i } e = "open"
  elseif tag == "act" then lean = 5 sway = -5 h1 = { 13 - i, -19 } h2 = { 14 - i, -14 } fing = "grab" glint = true
  elseif tag == "recover" then lean = 2 sink = 2 h1 = { 6, -12 } h2 = { 4, -11 } fing = "rest" e = "half"
  elseif tag == "hit" then x = -4 lean = -4 h1 = { 6, -27 } h2 = { -8, -22 } fing = "grab" e = "closed"
  else
    if i >= 4 then
      if i == 4 then F.robe(g, { x = -5, y0 = -6, y1 = 0, w0 = 5, w1 = 11, ramp = HUSH, k = 0 }) end
      lastpage(g, i, 3) return
    end
    sink, lean, e, fing = i * 3.6, -i, "closed", "rest" h1 = { 7, -12 + i * 2 } h2 = { -7, -11 + i * 2 }
  end
  local sy = -22 + sink
  F.arm(g, { x0 = x + lean - 2, y0 = sy + 3, x1 = x + h2[1], y1 = h2[2] + sink, r = 1.8, r1 = 1.5, ramp = HUSH, cuff = PAPER, hand = K.SKIN, hr = 1.5, bend = 0, bendy = 3, k = -0.18 })
  -- Libro sotto braccio.
  if tag ~= "act" and tag ~= "hit" and tag ~= "death" then local at = frame(x + h2[1] + 1, h2[2] + sink + 1, 0.2) quad(g, at, -3.4, -5, 3, 4, WINE, function() return 0.34 end) quad(g, at, 3, -4.6, 4.6, 3.6, PAPER, function() return 0.76 end) end
  -- Abito a campana: sotto l'orlo non si vedono piedi, scivola.
  F.robe(g, { x = x, y0 = sy, y1 = 0, w0 = 4.6, w1 = 9.6, waist = 3.4, waistAt = 0.36, ramp = HUSH, yaw = 0.5, n = 8, sway = sway, lean = lean, k = -0.04, hem = K.LILAC, hemh = 0.04, mat = function(u, t)
    if abs(u) < 0.13 and t < 0.36 then return PAPER, floor(t * 22) % 2 == 0 and 0 or -0.3 end
    if t > 0.35 and t < 0.4 then return BRASS, -0.1 end
  end })
  -- Mazzo di chiavi alla cintura.
  g.line(x + lean * 0.6 - 3, sy + 9, x + lean * 0.6 - 4, sy + 12, "#b4924c") g.px(x + lean * 0.6 - 5, sy + 13, "#dabe74") g.px(x + lean * 0.6 - 3, sy + 13, "#866838") g.px(x + lean * 0.6 - 4, sy + 14, "#dabe74")
  local hx, hy = x + lean + 0.6, sy - 5
  g.lathe { cx = x + lean, y0 = sy - 1.6, y1 = sy + 1, w = function() return 2.8 end, ramp = PAPER, k = 0.04 }
  F.head(g, { x = hx, y = hy, r = 5, ry = 5.6, yaw = 0.6, ramp = K.SKIN, k = -0.02, eyes = "none", sunk = 0.06 })
  -- Capelli tirati e crocchia trafitta da una penna.
  g.ball { cx = hx - 1.4, cy = hy - 1.6, rx = 5.4, ry = 5.2, mat = function(u, v) if u < 0.1 - v * 0.2 or v < -0.62 then return GREY, 0.06 - 0.12 * max(0, sin(v * 14)) end end }
  g.ball { cx = hx - 5, cy = hy - 5.4, rx = 3, ry = 2.8, mat = function(u, v) return GREY, 0.1 - 0.16 * max(0, sin(u * 6 + v * 6)) end }
  g.line(hx - 9, hy - 3, hx - 2, hy - 9, "#dabe74") g.px(hx - 1, hy - 10, "#f8e8b0") g.px(hx - 9, hy - 2, "#866838")
  -- Occhiali tondi: lenti che riflettono e nascondono gli occhi.
  for _, d in ipairs { 1, 5 } do
    local cx, cy = floor(hx + d) , floor(hy)
    g.px(cx, cy - 1, "#dabe74") g.px(cx + 1, cy - 1, "#dabe74") g.px(cx - 1, cy, "#b4924c") g.px(cx + 2, cy, "#b4924c") g.px(cx, cy + 2, "#866838") g.px(cx + 1, cy + 2, "#866838") g.px(cx - 1, cy + 1, "#866838") g.px(cx + 2, cy + 1, "#866838")
    for a = 0, 1 do for b = 0, 1 do g.px(cx + a, cy + b, glint and "#f8faf0" or (e == "closed" and (b == 0 and "#ac6e60" or "#2a2048") or (e == "half" and b == 0 and "#d8a07e" or (a + b == 1 and "#b4bcd0" or "#3c2e64")))) end end
  end
  -- Dove ci sarebbe la bocca, pelle liscia; davanti, il dito.
  F.arm(g, { x0 = x + lean + 2, y0 = sy + 3, x1 = x + h1[1] + 0.6, y1 = h1[2] + sink + (fing == "hush" and 4 or 0), r = 2, r1 = 1.6, ramp = HUSH, cuff = PAPER, bend = 3, bendy = 3, k = 0 })
  if fing == "hush" then
    local fx, fy = hx + 4, hy + 6
    g.ball { cx = fx, cy = fy, rx = 1.9, ry = 1.7, ramp = K.SKIN, k = 0.1 } g.limb { x0 = fx + 0.4, y0 = fy, x1 = fx + 0.4, y1 = fy - 4, r = 0.9, ramp = K.SKIN, k = 0.24 }
  else fingers(g, x + h1[1] + 1, h1[2] + sink, fing == "grab" and -0.1 or 1.3, 4.4, fing == "grab" and 0.4 or 0.14, K.SKIN) end
  if tag == "windup" then for q = 1, i do g.fxring(hx + 5, hy + 3, 3 + q * 3, 3 + q * 3, q % 2 == 0 and "#8e70cca0" or "#564486c0", 0.4) end
  elseif tag == "act" then for q = 0, 2 do g.fxline(x + h1[1] + 5, h1[2] - 3 + q * 3, x + h1[1] + 9 + i, h1[2] - 5 + q * 5, "#8e70cc") end
  elseif tag == "death" then for q = 0, 2 do drop(g, x - 5 + q * 5, -4 - i * 2 + q % 2 * 2) end end
end

-- ─── Zittitore: una campana di vetro con le gambe; dentro, un silenzio in bottiglia ────────────────────────────

local function zittitore(g, tag, i)
  local x, by, h, mode, e, tilt, glow = 0, -6, 24, "stand", "open", 0, 0.3
  if tag == "idle" then by = by + ({ 0, 0.5, 1, 0.5 })[i] e = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" by = by + (i % 2 == 0 and -1 or 0) tilt = ({ 1, 0, -1, 0 })[i]
  elseif tag == "windup" then by = -6 + i * 1.3 glow = 0.3 + i * 0.17 e = i == 4 and "glow" or "open" mode = "crouch"
  elseif tag == "act" then by = -0.8 glow = 1 e = "glow" h = 24 - (i == 1 and 2 or 0)
  elseif tag == "recover" then by = -2 - i * 1.5 glow = 0.1 e = "half"
  elseif tag == "hit" then x = -3 tilt = -2 e = "none" mode = "splay"
  else
    if i >= 4 then
      if i < 6 then for q = 0, 5 do g.poly({ { -12 + q * 4, -1 }, { -10 + q * 4, -5 + (q * 3) % 4 }, { -8 + q * 4, -1 } }, MARBLE, function() return 0.7 - (i - 4) * 0.3 end) end end
      lastpage(g, i, 0) return
    end
    by, tilt, e, mode, glow = by + i * 1.5, i, "none", "splay", 0
  end
  if by < -2.4 then leg(g, x - 4, by, 2, mode, i, { r = 1.3, ramp = BRASS, boot = LEATHER }) leg(g, x + 4, by, 1, mode, i, { r = 1.3, ramp = BRASS, boot = LEATHER }) end
  -- Dentro: fumo viola che si addensa, e due occhi.
  g.part()
  local W = curve { { 0, 2 }, { 0.08, 5 }, { 0.3, 8.4 }, { 0.6, 9.2 }, { 1, 9.2 } }
  for y = floor(by - h), floor(by - 2) do
    local t = (y - by + h) / (h - 2)
    local w, cx = W(max(0, t)), x + tilt * (1 - t)
    for xx = floor(cx - w), math.ceil(cx + w) do
      local q = (xx + 0.5 - cx) / w
      if abs(q) < 1 then
        local sm = sin(xx * 0.6 + y * 0.35 + i * 1.2) * 0.5 + 0.5
        local r, v = HUSH, 0.16 + glow * 0.34 * sm + (t > 0.7 and 0.1 or 0)
        if abs(q) > 0.86 then r, v = MARBLE, q < 0 and 0.86 or 0.6
        elseif q > -0.7 and q < -0.5 and t > 0.14 and t < 0.72 then r, v = MARBLE, 0.92
        elseif q > -0.46 and q < -0.38 and t > 0.2 and t < 0.44 then r, v = MARBLE, 0.7
        elseif t < 0.07 then r, v = MARBLE, 0.8 end
        g.set(xx, y, r, v)
      end
    end
  end
  eyes(g, x + tilt * 0.4, by - h * 0.52, e, "#dcc8ff", "#8e70cc", 4)
  -- Base e pomello d'ottone.
  g.lathe { cx = x, y0 = by - 2.4, y1 = by + 0.6, w = curve { { 0, 10 }, { 0.5, 11 }, { 1, 10.4 } }, ramp = BRASS, k = 0 }
  for q = -1, 1 do g.px(x + q * 5, by - 1, "#58432c", true) end
  g.lathe { cx = x + tilt, y0 = by - h - 3, y1 = by - h + 1, w = curve { { 0, 1.4 }, { 0.4, 2.2 }, { 1, 1.2 } }, ramp = BRASS, k = 0.1 }
  -- Braccia corte d'ottone con guanti: le mani a tappo.
  for s = -1, 1, 2 do local up = tag == "windup" and i or (tag == "act" and 5 or 0) F.arm(g, { x0 = x + s * 9.4, y0 = by - 7, x1 = x + s * (13 - (up > 3 and 2 or 0)), y1 = by - 3 - up * 2.4, r = 1.1, ramp = BRASS, hand = PAPER, hr = 1.8, bend = s, k = s < 0 and -0.1 or 0.06 }) end
  if tag == "windup" and i >= 2 then g.fxring(x, by - 12, 18 - i * 2, 18 - i * 2, "#8e70ccb0", 0.4)
  elseif tag == "act" then g.fxring(x, by - 11, 12 + i * 3, 12 + i * 3, "#dcc8ff", 0.2) g.fxring(x, by - 11, 9 + i * 3, 9 + i * 3, "#8e70cca0", 0.4)
  elseif tag == "death" then for q = 0, 2 do F.smoke(g, x - 5 + q * 5, by - h - 2 - i * 2 + q % 2 * 3, 2, "#564486a0") end end
end

-- ─── Schedario: mobile a cassetti che cammina piegato. Dai cassetti aperti escono tarli ────────────────────────

local function archivista(g, tag, i)
  local x, base, a, mode, out, e = -2, -9, 0.14, "stand", { 0, 0, 0, 0 }, "open"
  if tag == "idle" then base = base + ({ 0, 0.4, 0.8, 0.4 })[i] out[2] = i == 3 and 1 or 0 e = i == 4 and "half" or "open"
  elseif tag == "move" then mode = "walk" a = ({ 0.2, 0.14, 0.08, 0.14 })[i] base = base + (i % 2 == 0 and -1 or 0) out = { i % 2, 0, (i + 1) % 2, 0 }
  elseif tag == "windup" then a = 0.14 - i * 0.06 for q = 1, 4 do out[q] = max(0, min(7, (i - q * 0.5) * 3)) end e = i == 4 and "glow" or "open"
  elseif tag == "act" then a = 0.26 out = { 8, 9, 8, 9 } e = "glow" base = base + 1
  elseif tag == "recover" then a = 0.24 out = { 5 - i, 7 - i * 2, 4 - i, 6 - i } e = "half" base = base + 1
  elseif tag == "hit" then a = -0.06 out = { 2, 3, 1, 2 } e = "none"
  else
    if i >= 4 then
      if i < 6 then for q = 0, 2 do g.plate(-17 + q * 11, -6 + q % 2 * 2 + (i - 4), 10, 6, WOOD, 0.44 - (i - 4) * 0.14) g.px(-12 + q * 11, -3, "#dabe74") end end
      lastpage(g, i, 0) return
    end
    a, base, mode, out, e = 0.14 + i * 0.1, base + i * 2.4, "splay", { i * 2, i * 3, i * 2, i * 3 }, "none"
  end
  leg(g, x - 6, -9, 2, mode, i, { r = 2, ramp = WOOD, boot = LEATHER, st = 0.8 }) leg(g, x + 5, -9, 1, mode, i, { r = 2, ramp = WOOD, boot = LEATHER, st = 0.8 })
  local at = frame(x, base, a)
  -- Braccio dietro, fianco, fronte.
  local sx, sy = at(-9, -20) F.arm(g, { x0 = sx, y0 = sy, x1 = x - 12, y1 = -8 + (tag == "windup" and -i * 2 or 0), r = 1.7, ramp = WOOD, hand = BRASS, hr = 2, bend = -2, k = -0.16 })
  quad(g, at, -12, -34, 10, 1, WOOD, function(px, py) return 0.4 + (hash(px // 3, py, 2) - 0.5) * 0.08 end)
  quad(g, at, -13.4, -36.4, 11.4, -33, WOOD, function() return 0.72 end)
  quad(g, at, -12.6, -1, 10.6, 2, WOOD, function() return 0.22 end)
  -- Pile di schede e un calamaio in testa: un cappello.
  quad(g, at, -9, -40, 3, -36, PAPER, function(px, py) return floor(py) % 2 == 0 and 0.8 or 0.6 end)
  quad(g, at, -7, -43, 5, -40, PAPER, function() return 0.72 end)
  -- Quattro cassetti: due stretti in alto (occhi) e due larghi.
  local rows = { { -10, -31, -1.6, -23 }, { 0.4, -31, 8.6, -23 }, { -10, -21, 8.6, -13 }, { -10, -11, 8.6, -3 } }
  for q, r in ipairs(rows) do
    local o = out[q]
    if o > 0 then
      quad(g, at, r[1], r[2], r[3], r[4], IRON, function() return 0.04 end)
      -- Aperto: il frontale viene verso di noi (in giù) e di lato, dentro si vedono le schede.
      local dx, dy = o * 0.55, o * 0.5
      quad(g, at, r[1] + dx * 0.4, r[2] + 1, r[3] + dx, r[2] + 2 + dy, PAPER, function(px) return floor(px) % 2 == 0 and 0.72 or 0.44 end)
      quad(g, at, r[1] + dx, r[2] + 1 + dy, r[3] + dx, r[4] + dy, WOOD, function(_, py) return 0.62 end)
    else quad(g, at, r[1], r[2], r[3], r[4], WOOD, function(_, py) return 0.56 end) end
    local mx, my = (r[1] + r[3]) / 2 + o * 0.55, (r[2] + r[4]) / 2 + o * 0.5
    if q <= 2 then
      -- Targhette come occhiaie: l'occhio è il pomello.
      quad(g, at, mx - 2.4, my - 2.2, mx + 2.6, my + 1.6, PAPER, function() return 0.76 end)
      local ex, ey = at(mx, my - 0.6)
      if e == "glow" then g.px(ex, ey, INK1) g.px(ex + 1, ey, INK1) g.px(ex, ey - 1, INK3) g.px(ex + 1, ey - 1, "#92bae8") g.px(ex, ey + 1, INK1) g.px(ex + 1, ey + 1, INK1) elseif e == "open" then g.px(ex, ey, INK1) g.px(ex + 1, ey, INK1) g.px(ex, ey + 1, INK1) g.px(ex + 1, ey + 1, INK2) elseif e == "half" then g.px(ex, ey + 1, INK1) g.px(ex + 1, ey + 1, INK1) end
    else
      -- Targhetta tutta da un lato e due pomelli lontani: in mezzo niente, se no sembra una bocca.
      quad(g, at, mx - 7.6, my - 2.4, mx - 3, my + 0.6, PAPER, function() return 0.72 end)
      for _, d in ipairs { 0.4, 5.4 } do local kx, ky = at(mx + d, my) g.px(kx, ky, "#f8e8b0") g.px(kx + 1, ky, "#b4924c") g.px(kx, ky + 1, "#866838") g.px(kx + 1, ky + 1, "#58432c") end
    end
  end
  local s2x, s2y = at(9, -20) F.arm(g, { x0 = s2x, y0 = s2y, x1 = x + 15 + (tag == "act" and 3 or 0), y1 = -9 + (tag == "windup" and -i * 2 or 0), r = 1.9, ramp = WOOD, hand = BRASS, hr = 2.2, bend = 2, k = 0.1 })
  if tag == "windup" then for q = 1, i do local px, py = at(q % 2 * 10 - 5, -8 - q * 6) g.fxp(px, py, "#5c8ace") end
  elseif tag == "act" then
    for q = 0, 1 do local px, py = 12 + q * 5 + i * 2, -12 + q * 6 - i for s = 0, 2 do g.fxp(px + s * 2, py, "#bc8a58") g.fxp(px + s * 2, py + 1, "#6e4028") end g.fxp(px + 6, py, "#dabe74") end
    for q = 0, 4 do scrap(g, -14 + q * 7, -32 - (q * 5) % 9 - i * 2, q) end
  elseif tag == "recover" then for q = 0, 2 do scrap(g, 8 + q * 4, -20 + i * 5 + q * 3, q) end
  elseif tag == "move" and i % 2 == 1 then dust(g, i == 1 and 8 or -13, 0, 1)
  elseif tag == "death" then for q = 0, 3 do scrap(g, -12 + q * 8, -28 - q % 2 * 5 + i * 4, q) end end
end

-- ─── Uscita ─────────────────────────────────────────────────────────────

local ENEMIES = {
  { "copista", 48, 42, copista }, { "censore", 88, 80, censore },
  { "tarlo", 50, 28, tarlo }, { "pagina", 46, 40, pagina }, { "inchiostro", 46, 44, inchiostro }, { "tomo", 66, 58, tomo },
  { "segnalibro", 60, 38, segnalibro }, { "ceralacca", 48, 46, ceralacca }, { "lettore", 48, 44, lettore },
  { "bibliotecaria", 46, 48, bibliotecaria }, { "zittitore", 48, 46, zittitore }, { "archivista", 60, 60, archivista },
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
return "nemici della Biblioteca: " .. #ENEMIES
