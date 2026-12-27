-- I nemici della Navata Allagata (docs/plan/navata-art.md §7 e §12), generati in Aseprite headless:
--   aseprite.exe -b --script art/aseprite/navata_enemies.lua      (--script-param only=<id> per uno solo)
-- Stessa resa della schermata iniziale: superfici illuminate a scale corte col retino, filo di luce fredda, piombi
-- (lume_kit.lua) e pezzi comuni (lume_figures.lua). Disegnati rivolti a destra, x = 0 al centro, y = 0 i piedi.
-- Per nemico una striscia di 24 fotogrammi: idle 4, move 4, windup 4, act 3, recover 2, hit 1, death 6.
-- Esce: godot/assets/anim/enemy2_<id>.png + godot/assets/anim/enemies2.json (celle e tag).

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, curve = K.hash, K.curve

local TAGS = {
  { "idle", { 200, 150, 200, 150 } },
  { "move", { 100, 100, 100, 100 } },
  { "windup", { 100, 100, 100, 100 } },    -- in gioco: stirata su def.windup
  { "act", { 70, 70, 70 } },
  { "recover", { 150, 150 } },             -- in gioco: stirata su def.recover
  { "hit", { 100 } },
  { "death", { 60, 60, 60, 60, 60, 60 } }, -- in gioco: poi l'ultimo resta a terra e svanisce
}

-- ─── Sordina: sordina d'ottone ossidato su quattro zampe; l'imbuto è una bocca coi denti ───────────────────────

local function sordina(g, tag, i)
  local dx, y, tilt, open, eye, legs, st = 0, -10, 0, 0, "open", "stand", 0
  local split = 0
  if tag == "idle" then y = y - (i == 2 and 1 or 0) open = i == 3 and 1 or 0 eye = i == 4 and "half" or "open"
  elseif tag == "move" then y = y - (i % 2 == 0 and 1 or 0) legs = "walk"
  elseif tag == "windup" then dx = -({ 1, 2, 3, 4 })[i] y = y + ({ 1, 2, 2, 3 })[i] open = ({ 0, 1, 1, 2 })[i] tilt = -1.5 legs = "crouch" eye = i == 4 and "glow" or "open"
  elseif tag == "act" then dx = 4 - i y = y - 3 + i st = 4 - i open = 2 legs = "trail" eye = "glow"
  elseif tag == "recover" then y = y + 3 tilt = 4 - i legs = "splay" eye = "half"
  elseif tag == "hit" then dx = -2 tilt = -2 eye = "closed"
  else
    eye = "closed"
    if i >= 4 then
      -- Cocci d'ottone, la gola spenta.
      g.limb { x0 = -9, y0 = -2, x1 = -3, y1 = -2, r0 = 2, r1 = 2.8, ramp = K.BRASS, butt = true, k = -0.1 }
      g.ball { cx = 5, cy = -2.4, rx = 4.4, ry = 2.8, ramp = K.BRASS }
      g.ball { cx = 7, cy = -2.2, rx = 2.2, ry = 1.8, ramp = K.WINE, k = -0.25 }
      g.px(0, -1, "#569c7e") g.px(-1, 0, "#b4924c") g.px(11, 0, "#866838")
      if i < 6 then g.fxp(6, -8 - i, "#d0504a") g.fxp(3, -10 - i, "#6c1a34") end
      return
    end
    split = i - 1 y = y + i tilt = i * 1.2 legs = "splay"
  end
  local x0, x1 = -8 + dx, 5 + dx + st
  local function leg(lx, near, k)
    local ly, fx, kn, fy = y + 2, lx, k == 1 and -2 or 2, -0.5
    if legs == "walk" then fx = lx + ({ -2.5, 0, 2.5, 0 })[(i + k + (near and 0 or 2)) % 4 + 1] if (i + k) % 2 == 0 then fy = -1.5 end
    elseif legs == "crouch" then fx = lx + (k == 1 and -2 or 2) kn = kn * 1.6
    elseif legs == "trail" then fx = lx - 5 fy = -3 kn = -1
    elseif legs == "splay" then fx = lx + (k == 1 and -4 or 4) kn = kn * 1.7 end
    local d = near and 0 or -0.2
    g.limb { x0 = lx, y0 = ly, x1 = (lx + fx) / 2 + kn, y1 = ly * 0.55 - 1.5, r0 = 1.4, r1 = 1.1, ramp = K.BRASS, k = d }
    g.limb { x0 = (lx + fx) / 2 + kn, y0 = ly * 0.55 - 1.5, x1 = fx, y1 = fy, r0 = 1.1, r1 = 0.8, ramp = K.BRASS, k = d, same = true }
    g.px(fx + 1, fy, near and "#dabe74" or "#58432c")
  end
  leg(x0 + 5, false, 1) leg(x1 - 1, false, 2)
  local function cone(a, b, sx, sy)
    g.limb { x0 = x0 + (x1 - x0) * a + sx, y0 = y + tilt * a + sy, x1 = x0 + (x1 - x0) * b + sx, y1 = y + tilt * b + sy, r0 = 3 + 4 * a, r1 = 3 + 4 * b, butt = true, mat = function(s, q)
      local t = a + (b - a) * s
      -- Due fasce di sughero, incisioni sull'ottone, verderame colato.
      if (t > 0.1 and t < 0.22) or (t > 0.34 and t < 0.46) then return K.WOOD, 0.12 end
      if t > 0.9 then return K.BRASS, 0.2 end
      if q > -0.1 and hash(floor(t * 16), 4) > 0.45 + q * 0.3 then return K.VERD, -0.04 end
      return K.BRASS, (floor(t * 14) % 4 == 0) and -0.2 or 0.06
    end }
  end
  if split > 0 then cone(0, 0.45, -split * 1.5, split * 0.5) cone(0.5, 1, split * 1.5, split)
  else
    g.ball { cx = x0 + 0.5, cy = y, rx = 3, ry = 3.2, ramp = K.WOOD }
    cone(0, 1, 0, 0)
  end
  -- Bocca: orlo, gola rossa, dentini.
  local mx, my, ry = x1 + 0.5 + split * 1.5, y + tilt + split, 6.6 + open * 0.8
  g.ball { cx = mx, cy = my, rx = 3.2, ry = ry, ramp = K.BRASS, k = 0.12 }
  g.ball { cx = mx + 0.8, cy = my, rx = 2.4, ry = ry - 1.4, k = -0.1, mat = function(u, v) return K.WINE, abs(v) < 0.35 + open * 0.15 and -0.5 or 0.16 end }
  for k = -1, 1 do g.px(mx + 0.5 + abs(k) * -0.3, my - ry + 2.2 + abs(k) * 0.6, "#fffbe0") g.px(mx + k * 1.2, my + ry - 2.4 - abs(k) * 0.6, "#d8c49a") end
  if tag == "windup" and i == 4 then F.flare(g, mx + 1, my, 9) end
  -- Occhio d'ambra su un peduncolo.
  if split == 0 then
    local ex, ey = (x0 + x1) / 2 + 0.5, y + tilt * 0.5 - 7
    g.ball { cx = ex, cy = ey, rx = 3, ramp = K.BRASS, k = -0.06 }
    if eye == "closed" then g.line(ex - 1, ey, ex + 1, ey, "#14121e")
    else
      g.ball { cx = ex + 0.6, cy = ey + 0.2, rx = 1.9, ry = eye == "half" and 1.1 or 1.9, ramp = K.FIRE, k = 0.2 }
      g.px(ex + 1, ey, "#1a0818")
      if eye ~= "half" then g.px(ex, ey - 1, "#fffbe0") end
      if eye == "glow" then g.fxp(ex, ey - 4, "#ffe27a") g.fxp(ex - 4, ey, "#ffe27a") g.fxp(ex + 4, ey - 1, "#ffe27a") end
    end
  end
  leg(x0 + 3, true, 1) leg(x1 - 3, true, 2)
  if tag == "move" and i % 2 == 1 then g.fxp(-11, 0, "#83a2a890") g.fxp(-12, -1, "#83a2a850") end
  if tag == "act" then F.streaks(g, -15, y - 4, 3, 7 - i * 2) end
end

-- ─── Cappellano: cappuccio e tonaca indaco, dentro il cappuccio solo acqua nera; turibolo traforato ─────────────

local function censer(g, x, y, lit, glow)
  g.lathe { cx = x, y0 = y - 4, y1 = y + 3, w = curve { { 0, 0.8 }, { 0.3, 2.6 }, { 0.6, 3.4 }, { 1, 1.6 } }, mat = function(u, t)
    if t > 0.45 and t < 0.72 then return K.GOLD, 0.12 end
    if floor(u * 3 + 9) % 2 == 0 then return lit and K.FIRE or K.BLACK, lit and 0.3 or -0.1 end
    return K.BRASS, 0.06
  end }
  g.px(x, y - 5, "#ffe9a0")
  if glow then F.flare(g, x, y, 6) end
end
local function chain(g, x0, y0, x1, y1)
  local n = max(abs(x1 - x0), abs(y1 - y0))
  g.part()
  for k = 0, n do g.px(x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n, k % 2 < 1 and "#dabe74" or "#58432c") end
end

local function cappellano(g, tag, i)
  local x, sink, hx, hy, sway, eyes, step = 0, 0, 0, 0, 0, "glow", 0
  local arm, cx, cy, lit, glow = "down", 9, -5, true, false
  if tag == "idle" then hy = i == 3 and -1 or 0 cx = 9 + ({ -2, 0, 2, 0 })[i]
  elseif tag == "move" then hy = i % 2 == 0 and -1 or 0 sway = i <= 2 and 1.5 or -1.5 step = i % 2 == 1 and -1 or 1 cx = 9 + ({ -3, 0, 3, 0 })[i]
  elseif tag == "windup" then x = -1 arm = "up" local a = i * PI / 2 - PI cx, cy = 4 + cos(a) * 9, -31 + sin(a) * 2.5 glow = i == 4
  elseif tag == "act" then x = 1 arm = "front" cx, cy = 14, -4
  elseif tag == "recover" then sink = 3 hx = 3 hy = 3 - i arm = "low" cx, cy = 13, -3 lit = false eyes = "none"
  elseif tag == "hit" then x = -2 hx = -2 eyes = "none" cx = 3
  else
    eyes = "none" lit = false
    if i >= 4 then
      F.robe(g, { x = -1, y0 = -12 + i, y1 = 0, w0 = 9, w1 = 12.5, ramp = K.ROSE, hem = K.GOLD, hemh = 0.16, k = -0.14, n = 7 })
      if i < 6 then g.ball { cx = -2, cy = -12 + i, rx = 5, ry = 3.4, ramp = K.NAVY } end
      censer(g, 12, -3, false) F.smoke(g, -3 + i, -17 - i, 6.5 - i)
      return
    end
    sink = i * 4 - 3 hx = -2 + i hy = i * 2 arm = "low" cx, cy = 11, -3
  end
  F.shoes(g, x, 3.4, step)
  F.robe(g, { x = x, y0 = -19 + sink, y1 = -1, w0 = 6.2, w1 = 9, ramp = K.ROSE, yaw = 0.5, sway = sway, k = -0.14, n = 7, mat = function(u, t)
    local a = abs(u)
    -- Stola d'oro con le croci, orlo doppio.
    if a > 0.16 and a < 0.5 then
      if t > 0.9 then return K.GOLD, floor(u * 12) % 2 == 0 and 0 or -0.3 end
      if a < 0.24 or a > 0.44 then return K.GOLD, -0.2 end
      return K.GOLD, floor(t * 16) % 5 == 2 and 0.3 or 0
    end
    if t > 0.9 and t < 0.96 then return K.GOLD, -0.14 end
  end })
  -- Mantellina.
  g.lathe { cx = x + hx * 0.4, y0 = -20 + sink, y1 = -13 + sink, w = curve { { 0, 3.6 }, { 0.5, 6.6 }, { 1, 7.4 } }, yaw = 0.5, mat = function(u, t)
    if t > 0.84 then return K.GOLD, -0.1 end
    if abs(u) < 0.1 then return K.GOLD, 0 end
    return K.NAVY, F.folds(u, t, 5)
  end }
  local hands = { down = { x + 8.5, -12 + sink }, up = { x + 5, -28 }, front = { x + 12, -15 + sink }, low = { x + 9, -9 + sink } }
  local hd = hands[arm]
  chain(g, hd[1] + 1, hd[2] + 1, cx, cy - 5)
  censer(g, cx, cy, lit, glow)
  F.arm(g, { x0 = x - 4, y0 = -16 + sink, x1 = x - 1, y1 = -11 + sink, r = 2, ramp = K.ROSE, cuff = K.GOLD, hand = K.PALE, k = -0.1 })
  F.arm(g, { x0 = x + 5, y0 = -17 + sink, x1 = hd[1], y1 = hd[2], r = 2.2, r1 = 2.4, ramp = K.ROSE, cuff = K.GOLD, hand = K.PALE, k = -0.04 })
  -- Cappuccio a punta: dentro, buio d'acqua e due luci.
  local X, Y = x + hx, -30 + sink + hy
  g.ball { cx = X + 1.6, cy = Y + 6, rx = 4.6, ry = 5, ramp = K.BLACK, k = -0.5 }
  if eyes == "glow" then
    for _, d in ipairs { 1, 5 } do g.px(X + d, Y + 6, "#f6fbe6") g.px(X + d, Y + 7, "#4aa3b4") g.fxp(X + d - 1, Y + 6, "#86cfcf90") end
  else g.px(X + 1, Y + 7, "#1c4f6c") g.px(X + 5, Y + 7, "#1c4f6c") end
  g.lathe { cx = function(t) return X - 1.5 * (1 - t) end, y0 = Y - 1, y1 = Y + 12, w = curve { { 0, 0.8 }, { 0.14, 3 }, { 0.4, 5.6 }, { 0.75, 6 }, { 1, 5 } }, yaw = 0.5, mat = function(u, t)
    local d = (abs(u) / 0.82) ^ 2.4 + (abs(t - 0.62) / 0.3) ^ 2.4
    if d < 1 then return nil end
    if d < 1.9 then return K.GOLD, -0.04 end
    return K.NAVY, 0.02 - 0.14 * max(0, sin(u * 5 + t * 5)) ^ 2
  end }
  if tag == "idle" then F.smoke(g, cx - 1, -13 - i, 1.8) F.smoke(g, cx + 1, -20 - i % 2, 1.6)
  elseif tag == "move" then F.smoke(g, 4 - i, -12, 2)
  elseif tag == "windup" then for k = 1, i + 2 do local a = i * PI / 2 - PI - k * 0.5 F.smoke(g, 4 + cos(a) * 9, -31 + sin(a) * 2.5, 1.5) end
  elseif tag == "act" then
    local r = 7 + i * 4
    g.fxring(1, -2, r + 2, r * 0.4, "#c9bcf0", 0.2) g.fxring(1, -2, r, r * 0.32, "#6a55acb0", 0.3)
    for k = 0, 5 do local a = k * 1.05 F.smoke(g, 1 + cos(a) * r, -3 + sin(a) * r * 0.35, 2) end
  elseif tag == "recover" then F.smoke(g, 14, -9 - i * 2, 1.4 + i * 0.6)
  elseif tag == "death" then F.smoke(g, 1, -30 + i * 3, 3) end
end

-- ─── Stonatore: spettro col collo lungo come una canna, la bocca a «O» e il sudario a brandelli ────────────────

local function stonatore(g, tag, i)
  local x, y, hx, hy, m, eyes, tail, glow = -3, -11, 4, -25, 2.2, "open", i, false
  if tag == "idle" then local b = ({ 0, -1, -1, 0 })[i] y, hy = y + b, hy + b * 1.5
  elseif tag == "move" then local b = i % 2 == 0 and -1 or 0 y, hy, hx, tail = y + b, hy + b, hx + 1, i * 2
  elseif tag == "windup" then hx = hx - i * 0.7 m = ({ 2.2, 3, 3.4, 4.2 })[i] glow = i == 4
  elseif tag == "act" then hx = hx - ({ 4, 3, 1 })[i] m = 3.6
  elseif tag == "recover" then hx, hy, m, eyes = hx - 1, hy + 4, 1.4, "half"
  elseif tag == "hit" then hx, y, eyes, m = hx - 4, y + 1, "closed", 1.4
  else
    if i >= 4 then
      g.haze(0, -1, 9 - (i - 4) * 1.5, 2, "#6a55ac", 1.6) g.haze(0, -1, 5, 1.2, "#c9bcf0", 1)
      if i < 6 then F.note(g, -5 + i, -15 - i * 2, "#e8e2fa", "#9a86d6") F.note(g, 5, -9 - i, "#b89cf0", "#6a55ac") else F.note(g, 1, -2, "#6a55ac", "#43337a") end
      return
    end
    y, hx, hy, eyes, m = y + i, hx - i, hy + i * 3, "closed", 3 - i * 0.6
    F.note(g, 9, -16 - i * 3, "#e8e2fa", "#9a86d6") if i == 3 then F.note(g, -9, -20, "#b89cf0", "#6a55ac") end
  end
  -- Sudario: si sfilaccia verso il basso.
  g.lathe { cx = function(t) return x + sin(tail * 0.9 + t * 4) * 1.6 * t - (tag == "move" and 4 or 1) * t * t end, y0 = y - 6, y1 = y + 11, w = curve { { 0, 2.6 }, { 0.25, 6 }, { 0.5, 5.6 }, { 1, 2.4 } }, yaw = 0.4, mat = function(u, t)
    if t > 0.62 + 0.38 * hash(floor((u + 4) * 2.2), 7) then return nil end
    -- Costole di stoffa e lacrime di luce.
    return K.LILAC, 0.1 - t * 0.34 + F.folds(u, t, 7, 0.24)
  end }
  -- Braccine conserte che si perdono.
  F.arm(g, { x0 = x + 3, y0 = y - 3, x1 = x + 7, y1 = y + 2, r = 1.7, r1 = 1.1, ramp = K.LILAC, hand = K.LILAC, hr = 1.2, k = 0 })
  -- Collo ad anelli, come una trachea.
  g.limb { x0 = x + 1.5, y0 = y - 5, x1 = hx - 1, y1 = hy + 4, r0 = 2.6, r1 = 1.9, mat = function(s) return K.LILAC, floor(s * 6.5) % 2 == 0 and 0.06 or -0.2 end }
  g.ball { cx = hx, cy = hy, rx = 5.4, ry = 6, yaw = 0.5, mat = function(u, v)
    if v > -0.4 and v < 0 and abs(abs(u) - 0.5) < 0.24 then return K.ROSE, -0.2 end
    return K.LILAC, 0.1 - (v > 0.55 and 0.16 or 0)
  end }
  -- Lembo del sudario che scivola dietro la nuca.
  g.limb { x0 = hx - 2, y0 = hy - 4, x1 = hx - 8, y1 = hy - 3 + sin(tail) * 1.5, r0 = 2.6, r1 = 0.7, ramp = K.LILAC, k = -0.08 }
  local ex = floor(hx + 0.5)
  for _, d in ipairs { 0, 4 } do
    if eyes == "closed" then g.line(ex + d - 1, hy - 2, ex + d, hy - 2, "#140e2a")
    elseif eyes == "half" then g.px(ex + d, hy - 2, "#e8e2fa")
    else for a = -1, 1 do g.px(ex + d + a - (d > 0 and 1 or 0), hy - 3, "#140e2a") g.px(ex + d + a - (d > 0 and 1 or 0), hy - 2, "#140e2a") end g.px(ex + d - (d > 0 and 1 or 0), hy - 3, "#fffbe0") g.px(ex + d - (d > 0 and 1 or 0), hy - 2, "#c9bcf0") end
  end
  g.ball { cx = hx + 2.6, cy = hy + 2, rx = 1.6 + m * 0.3, ry = m + 0.8, ramp = K.LILAC, k = 0.36 }
  g.ball { cx = hx + 2.8, cy = hy + 2, rx = 0.8 + m * 0.3, ry = max(0.8, m - 0.4), ramp = K.ROSE, k = -0.7 }
  if tag == "windup" and i >= 2 then g.fxp(hx + 2, hy + 1, "#fffbe0") if i >= 3 then g.fxp(hx + 3, hy + 1, "#ffcf5c") g.fxp(hx + 2, hy + 2, "#ffcf5c") end end
  if glow then F.flare(g, hx + 3, hy + 2, 6) end
  if tag == "act" then F.note(g, hx + 6 + i * 2, hy + 3 - i, "#fffbe0", "#ffcf5c") end
  if tag == "move" then g.haze(-11, -4, 3, 2, "#6a55ac90", 1) end
end

-- ─── Goccia: acqua santa che ha preso un viso; dentro trema la croce che l'ha benedetta ─────────────────────────

local function goccia(g, tag, i)
  local cx, by, rx, ry, top, eyes = 0, 0, 6.6, 6.4, 7, "open"
  if tag == "idle" then rx, ry = ({ 6.6, 6.4, 7.2, 6.6 })[i], ({ 6.4, 6.8, 5.6, 6.4 })[i]
  elseif tag == "move" then rx, ry, by = ({ 7.4, 5.4, 6.2, 7.6 })[i], ({ 5.2, 7.6, 6.8, 5 })[i], ({ 0, -2, -5, 0 })[i]
  elseif tag == "windup" then rx, ry, top = 6.6 - i * 0.4, 6.4 + i * 0.5, 7 + i
  elseif tag == "act" then rx, ry, top = 7.8, 5, 5
  elseif tag == "recover" then rx, ry, top, eyes = 8.6, 4, 3, "half"
  elseif tag == "hit" then rx, ry, top, eyes, cx = 8.4, 4.2, 3, "closed", -2
  else
    if i >= 3 then
      g.pool(0, -1, min(12, 7 + i), 2.2, i, 230)
      if i <= 4 then for k = 0, 4 do F.drip(g, -8 + k * 4, -5 + i - k % 2 * 4) end end
      return
    end
    rx, ry, top, eyes = 8.6 + i, 4 - i * 0.8, 2, "closed"
    for k = 0, 4 do F.drip(g, -8 + k * 4, -10 - (k % 2) * 4 - i * 2) end
  end
  local cy = by - ry
  local tip = cy - ry - top + 2
  local h = by - tip
  g.lathe { cx = function(t) return cx - (1 - t) ^ 3 * (tag == "move" and 3 or 1.2) end, y0 = tip, y1 = by, w = function(t)
    local yy = tip + t * h
    if yy > cy then return rx * math.sqrt(max(0.06, 1 - ((yy - cy) / (ry + 0.4)) ^ 2)) end
    return max(0.7, rx * (1 - ((cy - yy) / (cy - tip + 0.01)) ^ 1.15) ^ 0.85)
  end, mat = function(u, t, x, y)
    -- Vetro: scuro in alto a sinistra dentro, luce raccolta in basso a destra, come una lente.
    local nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
    local v = 0.1 * (nx + ny) + (nx * nx + ny * ny > 0.74 and 0.06 or 0)
    if abs(x - cx + 2) < 1 and ny > -0.9 and ny < 0.5 or (floor(y) == floor(cy - ry * 0.4) and abs(x - cx + 2) < 2.6) then v = v + 0.1 end
    if ny > 0.62 and (x + i) % 4 == 0 then v = v + 0.2 end
    return K.COLD, v + 0.14
  end }
  g.px(cx - rx * 0.45, cy - ry * 0.55, "#f6fbe6") g.px(cx - rx * 0.45, cy - ry * 0.55 + 1, "#f6fbe6") g.px(cx - rx * 0.45 + 1, cy - ry * 0.55 - 1, "#c9f0dc")
  local ex, ey = floor(cx - 1), floor(cy)
  for _, d in ipairs { 0, 4 } do
    if eyes == "open" then for a = 0, 1 do for b = -1, 1 do g.px(ex + d + a, ey + b, "#0a1e34") end end g.px(ex + d, ey - 1, "#f6fbe6")
    else g.px(ex + d, ey, "#0a1e34") g.px(ex + d + (eyes == "closed" and 1 or -1), ey, "#12324c") end
  end
  if eyes ~= "closed" then g.px(ex + 2, ey + 2, "#0a1e34") g.px(ex + 3, ey + 2, "#0a1e34") if tag == "windup" or tag == "act" then g.px(ex + 2, ey + 3, "#0a1e34") end end
  if tag == "windup" and i >= 2 then
    for k = -1, 1 do g.ball { cx = cx + k * 5, cy = tip - (i - 1) * 1.2 + abs(k) * 2, rx = 1.5, ry = 1.9, ramp = K.COLD, k = 0.2 } end
    if i == 4 then F.flare(g, cx, tip - 2, 8) end
  elseif tag == "act" then
    for k = -1, 1 do
      local a, d = k * 0.5 - 0.35, 7 + i * 3
      local px, py = cx + 3 + cos(a) * d, cy - 3 + sin(a) * d
      g.fxp(px, py, "#f6fbe6") g.fxp(px - 1, py, "#86cfcf") g.fxp(px, py + 1, "#4aa3b4") g.fxp(px - 2, py + 1, "#4aa3b490")
    end
  elseif tag == "move" and i == 4 then for s = -1, 1, 2 do F.drip(g, s * 9, -1) F.drip(g, s * 11, -4) end end
end

-- ─── Chierico: tonsura, tonaca celeste coi bottoncini, il cero spento impugnato come una lancia ─────────────────

local function taper(g, x0, y0, x1, y1)
  g.limb { x0 = x0, y0 = y0, x1 = x1, y1 = y1, r = 1.25, mat = function(s) return K.IVORY, s > 0.12 and s < 0.24 and -0.3 or 0.2 end }
  local d = max(1, math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2))
  g.px(x1 + (x1 - x0) / d * 1.8, y1 + (y1 - y0) / d * 1.8, "#1c1420")
end
local function chierico(g, tag, i)
  local x, sink, lean, sway, step, pose, eyes = -1, 0, 0, 0, 0, "front", "open"
  if tag == "idle" then sink = i == 3 and 1 or 0
  elseif tag == "move" then step = i % 2 == 1 and -1 or 1 sway = -1.6 lean = 2 sink = i % 2
  elseif tag == "windup" then sink = ({ 1, 2, 3, 4 })[i] lean = -1.5 pose = "back" eyes = i == 4 and "glow" or "half"
  elseif tag == "act" then lean = 4 pose = "lance" eyes = "glow" sway = -4
  elseif tag == "recover" then sink = 3 lean = 3 pose = "droop" eyes = "closed"
  elseif tag == "hit" then lean = -3 eyes = "closed" sway = 1
  else
    eyes = "closed" pose = "droop"
    if i >= 4 then
      taper(g, 3, -1.5, 13, -1.5)
      F.robe(g, { x = -2, y0 = -9 + i, y1 = 0, w0 = 6, w1 = 9, ramp = K.MARBLE, k = -0.16, n = 7 })
      if i < 6 then F.head(g, { x = -5, y = -11 + i, r = 4, ramp = K.SKIN, eyes = "none" }) end
      return
    end
    sink = i * 3 lean = -i * 1.5
  end
  F.shoes(g, x, 2.6, step)
  if pose == "back" then taper(g, x - 3, -12 + sink, x - 10, -20 + sink) end
  F.robe(g, { x = x, lean = lean * 0.6, y0 = -16 + sink, y1 = -1, w0 = 4.8, w1 = 6.8, waist = 4.6, ramp = K.MARBLE, yaw = 0.55, sway = sway, k = -0.2, n = 7, mat = function(u, t)
    if abs(u) < 0.1 then return K.BLACK, floor(t * 15) % 2 == 0 and 0.4 or -0.1 end
    if t > 0.4 and t < 0.5 then return K.NAVY, 0.1 end
    if u > 0.3 and u < 0.62 and t >= 0.5 and t < 0.82 then return K.NAVY, t > 0.76 and 0.3 or 0.04 end
    if t > 0.93 then return K.NAVY, 0.04 end
  end })
  local hx, hy = x + lean + 0.6, -21 + sink
  g.lathe { cx = x + lean * 0.6, y0 = -17 + sink, y1 = -15 + sink, w = function() return 3.4 end, ramp = K.IVORY, k = 0.2 }
  F.head(g, { x = hx, y = hy, r = 5, ry = 5.2, yaw = 0.6, ramp = K.SKIN, eyes = eyes, mouth = (tag == "act" or tag == "windup") and "open" or "shut", brow = "#5e3830", glow = "#ffe9a0", glow2 = "#dba441" })
  -- Corona di capelli attorno alla chierica.
  g.lathe { cx = hx, y0 = hy - 5, y1 = hy + 2, w = curve { { 0, 2.2 }, { 0.4, 4.8 }, { 1, 5.2 } }, yaw = 0.6, mat = function(u, t)
    if t < 0.3 or (abs(u) < 1.05 and t > 0.46) or (abs(u) < 0.6 and t > 0.4) then return nil end
    return K.HAIR, 0.08 - 0.2 * max(0, sin(u * 9)) ^ 2
  end }
  local sx, sy = x + lean * 0.6 + 3.4, -13.5 + sink
  if pose == "front" then
    taper(g, x + 8, -6 + sink, x + 8, -19 + sink)
    F.arm(g, { x0 = sx, y0 = sy, x1 = x + 6.6, y1 = -9.5 + sink, r = 1.9, ramp = K.MARBLE, cuff = K.NAVY, hand = K.SKIN, k = -0.12 })
    if tag == "idle" then for k = 0, 3 do g.fxp(x + 8 + floor(sin(k * 1.4 + i) * 1.3 + 0.5), -23 + sink - k * 2, k < 2 and "#83a2a8b0" or "#54748a70") end end
  elseif pose == "lance" then
    taper(g, x + 4, -10 + sink, x + 19 - i * 2, -10.5 + sink)
    F.arm(g, { x0 = sx, y0 = sy, x1 = x + 8, y1 = -10 + sink, r = 1.9, ramp = K.MARBLE, cuff = K.NAVY, hand = K.SKIN, k = -0.12 })
    F.streaks(g, -15, -16, 4, 7 - i)
  elseif pose == "droop" then
    taper(g, x + 5, -8 + sink, x + 13, -2)
    F.arm(g, { x0 = sx, y0 = sy, x1 = x + 5.5, y1 = -8 + sink, r = 1.9, ramp = K.MARBLE, cuff = K.NAVY, hand = K.SKIN, k = -0.12 })
  else F.arm(g, { x0 = x - 3, y0 = sy, x1 = x - 4, y1 = -11 + sink, r = 2, ramp = K.MARBLE, cuff = K.NAVY, hand = K.SKIN, k = -0.12 }) end
  if tag == "windup" and i == 4 then F.flare(g, x - 11, -21 + sink, 4) end
end

-- ─── Corista: tonaca verdemare, cotta di pizzo, libro dei canti miniato e aureola che si è staccata ─────────────

local function hymnal(g, x, y, open)
  if open then
    g.poly({ { x, y }, { x - 5, y - 1.6 }, { x - 5, y + 3.4 }, { x, y + 5 } }, K.IVORY, function(px, py) return 0.84 - ((py - floor(y)) % 2 == 1 and 0.26 or 0) end)
    g.poly({ { x, y }, { x + 5, y - 1.6 }, { x + 5, y + 3.4 }, { x, y + 5 } }, K.IVORY, function(px, py) return 0.68 - ((py - floor(y)) % 2 == 1 and 0.26 or 0) end)
    g.px(x - 4, y, "#a02c3c") g.px(x - 4, y + 1, "#a02c3c")
  else
    g.plate(x - 3, y - 2, 6, 7, K.WINE, 0.4, function(_, _, a, b) if a == 2 or a == 3 then if b > 0 and b < 6 then return K.GOLD, (b == 3 or a == 2) and 0.2 or 0 end end if b == 6 then return K.IVORY, 0.4 end end)
  end
end
local function corista(g, tag, i)
  local x, sink, step, sway, book, lit, hd, sing, eyes = -1, 0, 0, 0, "chest", false, 0, false, "open"
  if tag == "idle" then hd = ({ 0, -1, -1, 0 })[i] sing = i % 2 == 0
  elseif tag == "move" then step = i % 2 == 1 and -1 or 1 sway = i <= 2 and 1.3 or -1.3 hd = i % 2
  elseif tag == "windup" then book = i >= 2 and "up" or "chest" lit = i >= 3 hd = -1 sing = true
  elseif tag == "act" then book = "up" lit = true sing = true
  elseif tag == "recover" then book = "low" sink = 1 eyes = "half" hd = 2
  elseif tag == "hit" then x = -3 eyes = "closed" hd = -3
  else
    eyes = "closed" book = "low"
    if i >= 4 then
      F.robe(g, { x = -1, y0 = -9 + i, y1 = 0, w0 = 6, w1 = 9, ramp = K.VERD, n = 7, mat = function(u, t) if t < 0.45 then return K.IVORY, 0.05 + F.folds(u, 1, 8) end end })
      hymnal(g, 9, -3, false) g.fxring(-11, -1, 3.4, 1.4, "#dba441")
      return
    end
    sink = i * 3 hd = -3 - i * 2
  end
  F.shoes(g, x, 2.6, step)
  F.robe(g, { x = x, y0 = -16 + sink, y1 = -1, w0 = 4.8, w1 = 6.8, ramp = K.VERD, yaw = 0.45, sway = sway, n = 7, k = 0.02, mat = function(u, t)
    -- Cotta: finisce a smerli, con due giri di pizzo.
    local edge = 0.52 + 0.05 * abs(sin(u * 5))
    if t < edge then
      if t > edge - 0.07 then return K.IVORY, -0.3 end
      if t > 0.36 and t < 0.46 and floor(u * 6 + 20) % 2 == 0 then return K.VERD, 0.16 end
      return K.IVORY, 0.1 + F.folds(u, 1, 9, 0.2)
    end
    if t > 0.93 then return K.GOLD, -0.16 end
  end })
  local hx, hy = x + 0.8, -21 + sink
  g.lathe { cx = x + 0.4, y0 = -17 + sink, y1 = -16 + sink, w = function() return 3.6 end, ramp = K.WINE, k = 0.1 }
  F.head(g, { x = hx, y = hy, r = 4.9, ry = 5, yaw = 0.5, ramp = K.SKIN, k = 0.22, eyes = eyes, mouth = sing and "open" or "shut", iris = "#1a4a46" })
  g.lathe { cx = hx, y0 = hy - 5, y1 = hy + 2, w = curve { { 0, 2.6 }, { 0.3, 4.8 }, { 1, 5.3 } }, yaw = 0.5, mat = function(u, t)
    if abs(u) < 1.05 - (0.5 - t) and t > 0.42 then return nil end
    return K.HAIR, 0.22 - 0.24 * max(0, sin(u * 8 + t * 5)) ^ 2
  end }
  -- Aureola: disco d'oro inciso, visto di scorcio.
  local ay = hy - 9 + hd
  local c1, c2 = lit and "#fffbe0" or "#ffcf5c", lit and "#ffcf5c" or "#ac7c30"
  for a = 0, 23 do local q = a / 24 * 2 * PI g.fxp(hx + cos(q) * 5, ay + sin(q) * 1.7, sin(q) > 0.1 and c1 or c2) end
  if lit then g.fxring(hx, ay, 7.5, 3, "#ffe9a070", 0.2) g.fxring(hx, ay, 10, 4.2, "#ffcf5c40", 0.4) end
  local sx, sy = x + 3.6, -13.5 + sink
  if book == "chest" then
    F.arm(g, { x0 = x - 3.4, y0 = sy, x1 = x + 0.6, y1 = -9.2 + sink, r = 1.8, ramp = K.IVORY, hand = K.SKIN, hr = 1.4 })
    hymnal(g, x + 5, -12 + sink, true)
    F.arm(g, { x0 = sx + 0.6, y0 = sy, x1 = x + 6.8, y1 = -8.2 + sink, r = 1.8, ramp = K.IVORY, hand = K.SKIN, hr = 1.4 })
  elseif book == "up" then
    F.arm(g, { x0 = sx, y0 = sy, x1 = hx + 7.4, y1 = hy - 4, r = 1.8, ramp = K.IVORY, hand = K.SKIN, hr = 1.4, bend = 2 })
    hymnal(g, hx + 9, hy - 10, true)
  else hymnal(g, x + 7, -7 + sink, false) F.arm(g, { x0 = sx, y0 = sy, x1 = x + 5.6, y1 = -7.5 + sink, r = 1.8, ramp = K.IVORY, hand = K.SKIN, hr = 1.4 }) end
  if tag == "act" then
    for k = 0, 5 + i * 3 do local q = k / (5 + i * 3) g.fxp(hx + 5 + k, ay - k * 0.55, q < 0.5 and "#fffbe0" or "#90cca6") g.fxp(hx + 5 + k, ay + 1 - k * 0.55, "#90cca6a0") end
  end
  if tag == "windup" and i == 4 then F.flare(g, hx, ay, 6) end
end

-- ─── Annegato: marsina fradicia a brandelli, capelli incollati al volto, alghe e cirripedi ──────────────────────

local function wetHair(g, hx, hy, r, f)
  g.lathe { cx = hx, y0 = hy - r - 0.6, y1 = hy + r + 2, w = curve { { 0, r * 0.5 }, { 0.25, r * 1.02 }, { 0.7, r * 1.14 }, { 1, r * 0.95 } }, yaw = 0.55, mat = function(u, t)
    if abs(u) < 0.95 and t > 0.26 and not (t < 0.26 + 0.2 * hash(floor((u + 3) * 3.4), 5)) then return nil end
    if t > 0.75 and floor((u + 4) * 4) % 2 == 0 then return nil end
    return K.BLACK, 0.1 - 0.26 * max(0, sin(u * 9 + t)) ^ 2
  end }
  F.weed(g, floor(hx - r), hy - 2, 9, f) F.weed(g, floor(hx - r * 0.3), hy - r, 3, f + 1)
end
local function drownedBody(g, x, sink, hdx, hdy, hands, eyes, f, mouth)
  for s = -1, 1, 2 do g.limb { x0 = x + s * 2.4, y0 = -8 + sink * 0.5, x1 = x + s * 3, y1 = -1, r0 = 2, r1 = 1.6, ramp = K.BLACK } end
  F.robe(g, { x = x, y0 = -19 + sink, y1 = -2, w0 = 5.8, w1 = 7.6, waist = 5, ramp = K.NAVY, yaw = 0.45, torn = 0.34, k = -0.16, n = 6, mat = function(u, t)
    if abs(u) < 0.36 - t * 0.3 then return K.PALE, -0.12 - (floor(t * 18) % 3 == 0 and 0.2 or 0) end
    if abs(u) < 0.62 - t * 0.4 then return K.BLACK, 0.12 end
    if abs(abs(u) - 0.7) < 0.09 and t > 0.3 and t < 0.6 and floor(t * 14) % 2 == 0 then return K.BRASS, 0.1 end
    if hash(floor(u * 5), floor(t * 14)) > 0.9 then return K.VERD, 0.1 end
  end })
  F.weed(g, x + 3, -18 + sink, 9, f)
  local hx, hy = x + 1.2 + hdx, -24 + sink + hdy
  F.arm(g, { x0 = x - 5, y0 = -16.5 + sink, x1 = hands[1][1], y1 = hands[1][2], r = 2.1, r1 = 1.8, ramp = K.NAVY, cuff = K.BLACK, hand = K.PALE, hr = 1.9, bend = -1, k = -0.12 })
  F.head(g, { x = hx, y = hy, r = 5.2, ry = 5.8, yaw = 0.55, ramp = K.PALE, k = 0.2, eyes = eyes, mouth = mouth or "open", sunk = 0.26, brow = "#4e7484", glow = "#f6fbe6", glow2 = "#86cfcf" })
  wetHair(g, hx, hy, 5.2, f)
  F.arm(g, { x0 = x + 5, y0 = -16.5 + sink, x1 = hands[2][1], y1 = hands[2][2], r = 2.1, r1 = 1.8, ramp = K.NAVY, cuff = K.BLACK, hand = K.PALE, hr = 1.9, bend = 1, k = -0.04 })
end
local function annegato(g, tag, i)
  if tag == "windup" then
    g.pool(0, -1, 12 + i, 3, i, 200)
    for k = 0, 2 do F.drip(g, -5 + k * 5, -6 - (i + k) % 3 * 2) end
    if i >= 2 then
      g.clip = -2
      local hy = 6 - ({ 0, 5, 9, 12 })[i]
      F.head(g, { x = 1, y = hy, r = 5.2, ry = 5.8, yaw = 0.55, ramp = K.PALE, k = 0.06, eyes = i == 4 and "glow" or "open", sunk = 0.22 })
      wetHair(g, 1, hy, 5.2, i)
      if i >= 3 then
        local up = (i - 2) * 3
        for s = -1, 1, 2 do
          g.limb { x0 = s * 10 + 1, y0 = 1, x1 = s * 10 + 1, y1 = -2 - up, r0 = 1.8, r1 = 1.6, ramp = K.PALE }
          for d = -1, 1 do g.limb { x0 = s * 10 + 1, y0 = -3 - up, x1 = s * 10 + 1 + d * 2.4, y1 = -6.5 - up + abs(d), r = 0.8, ramp = K.PALE, k = 0.1, same = true } end
        end
      end
      g.clip = nil
      if i == 4 then F.flare(g, 2, hy, 9) end
    end
    return
  end
  if tag == "idle" or tag == "move" then
    local s = ({ 0, 1, 0, -1 })[i]
    drownedBody(g, 0, tag == "move" and i % 2 or 0, s, i == 3 and 1 or 0, { { -8 + s, -7 }, { tag == "move" and 10 or 8 + s, tag == "move" and -13 or -7 } }, "open", i * 1.2)
    F.drip(g, -8 + s, -2 + i % 2) if i % 2 == 0 then F.drip(g, 6, -1) end
  elseif tag == "act" then
    drownedBody(g, 0, -1, 0, -1, { { -9, -31 + i * 2 }, { 10, -32 + i * 2 } }, "glow", i, "wide")
    g.pool(0, -1, 12 + i * 2, 2.4, i, 180)
    for k = 0, 9 do local a = PI + k / 9 * PI F.drip(g, cos(a) * (11 + i * 2), -3 + sin(a) * (4 + i * 3)) end
  elseif tag == "recover" then drownedBody(g, 0, 4, 4, 4, { { -4, -3 }, { 11, -3 } }, "closed", i) F.drip(g, 7, -7 + i) F.drip(g, 9, -3)
  elseif tag == "hit" then drownedBody(g, -2, 0, -3, 0, { { -11, -13 }, { 6, -10 } }, "closed", 2, "wide")
  elseif i <= 3 then drownedBody(g, 0, ({ 1, 6, 11 })[i], ({ -2, 1, 3 })[i], ({ -1, 1, 3 })[i], { { -9, -4 }, { 10, -4 } }, "closed", i)
  else
    g.pool(0, -1, 14, 3, i, 210)
    if i < 6 then F.robe(g, { x = -1, y0 = -8 + i, y1 = -1, w0 = 8, w1 = 11, ramp = K.STONE, k = -0.2 }) g.ball { cx = 6, cy = -8 + i, rx = 4.4, ry = 3.6, ramp = K.PALE } end
    F.weed(g, -7, -4, 3, i) F.weed(g, 4, -3, 3, i + 1) F.weed(g, 9, -4, 3, i)
  end
end

-- ─── Risacca: onda viva, cresta di schiuma ad artigli, occhi nella cavità ───────────────────────────────────────

local function wave(g, cx, h, len, curl, ph, eyes)
  g.part()
  local function top(x)
    local u = x / len
    local p = u < 0 and max(0, 1 - u * u) ^ 0.7 or max(0, 1 - max(0, (u - 0.45) / 0.55) ^ 2.4)
    return h * p + sin(ph + x * 0.7) * 0.9
  end
  for x = -len, len do
    local hh = top(x + 0.5)
    for y = 0, floor(hh) do
      local f = y / max(1, hh)
      -- Venature d'acqua che seguono la salita dell'onda.
      local vein = sin(x * 0.55 + f * 5 - ph) + sin(x * 1.3 - f * 3 + ph * 0.6) * 0.5
      local v = 0.2 + f * 0.36 + (vein > 0.95 and 0.24 or (vein < -0.9 and -0.12 or 0)) + (x > len * 0.25 and -0.1 or 0)
      g.set(cx + x, -y, K.COLD, v)
    end
    if hh > 1 then
      g.set(cx + x, -floor(hh), K.PALE, 0.92)
      if hash(x, floor(ph)) > 0.45 then g.set(cx + x, -floor(hh) + 1, K.PALE, 0.72) end
      if hash(x, 9) > 0.72 then g.set(cx + x, -floor(hh * 0.7), K.PALE, 0.7) end
    end
  end
  -- Ricciolo: la cresta si piega in avanti e si apre in dita di schiuma.
  if curl > 0 then
    local R = 2.5 + curl * 1.2
    local ox, oy = cx + len * 0.5, -h - 0.5
    for k = 0, 9 do
      local a = -PI * 0.9 + k / 9 * PI * (0.7 + curl * 0.12)
      g.limb { x0 = ox + cos(a) * R, y0 = oy + R * 0.7 + sin(a) * R, x1 = ox + cos(a + 0.35) * R, y1 = oy + R * 0.7 + sin(a + 0.35) * R, r = 2.2 - k * 0.12, ramp = k > 6 and K.PALE or K.COLD, k = 0.16 + k * 0.03, same = true }
      if k > 3 then g.px(ox + cos(a) * (R + 1.8), oy + R * 0.7 + sin(a) * (R + 1.8), k % 2 == 0 and "#fbfde8" or "#aeccc0") end
    end
  end
  local ex, ey = floor(cx + len * 0.2), -max(2, floor(h * 0.5))
  for _, d in ipairs { 0, 6 } do
    if eyes == "closed" or h < 4 then g.line(ex + d, ey, ex + d + 2, ey, "#0a1e34")
    else
      local tall = h > 7 and 2 or 1
      for a = -1, 3 do for b = -tall, 1 do g.px(ex + d + a, ey + b, "#0a1e34", true) end end
      for a = 0, 2 do for b = -tall + 1, 0 do g.px(ex + d + a, ey + b, (eyes == "half" and b == -tall + 1) and "#2b7590" or "#f6fbe6") end end
      g.px(ex + d + 2, ey, "#0a1e34")
    end
  end
end
local function foamTrail(g, x, n, f) for k = 0, n do g.fxp(x - k * 2, -((k + f) % 3), k < n / 2 and "#fbfde8" or "#86cfcfa0") g.fxp(x - k * 2 - 1, 0, "#4aa3b4a0") end end
local function risacca(g, tag, i)
  if tag == "idle" then wave(g, 0, 10 + (i == 2 and 1 or 0), 14, 1, i * 1.6, "open")
  elseif tag == "move" then wave(g, 1, 9 + i % 2, 15, 1.5, i * 2.2, "open") foamTrail(g, -13, 4, i)
  elseif tag == "windup" then wave(g, -1, 10 + i * 2.6, 14 - i, i * 0.9 + 0.6, i, "open") if i == 4 then F.flare(g, 7, -21, 6) end
  elseif tag == "act" then
    wave(g, 2, 6.5, 18, 0, i * 3, "open") foamTrail(g, -16, 3, i)
    for k = 0, 6 do F.drip(g, 15 + k % 3 * 2, -4 - k * 1.5 + i) end
  elseif tag == "recover" then wave(g, 0, 5, 15, 0, i, "half")
  elseif tag == "hit" then wave(g, -3, 8, 13, 0, 0, "closed")
  elseif i <= 3 then wave(g, 0, 10 - i * 2.4, 14 + i, 0, i, "closed")
  else g.pool(0, -1, 17 - (i - 4) * 2, 2.4, i, 190) for k = 0, 9 do if hash(k, i) > 0.4 then g.fxp(-13 + k * 3, -1 - k % 2, "#fbfde8") end end end
end

-- ─── Anguilla: scaglie, pinna dorsale e una linea di lumi lungo il fianco ───────────────────────────────────────

local function eel(g, x0, x1, cy, amp, ph, freq, dead, eye, glow)
  local N = floor((x1 - x0) * (1.4 + abs(amp) * 0.3))
  local pts = {}
  for k = 0, N do local t = k / N pts[k] = { x0 + (x1 - x0) * t, cy + amp * sin(ph + t * freq) * (0.35 + 0.65 * (1 - t)), t } end
  g.part()
  local function rad(t) return t > 0.86 and 3.6 - (t - 0.86) * 9 or (1 + 2.1 * math.sin(min(1, t * 1.7) * PI / 2)) end
  for k = 1, N do
    local p, r = pts[k], rad(pts[k][3])
    -- Pinna.
    if p[3] > 0.12 and p[3] < 0.78 then for j = 1, 2 do g.set(floor(p[1]), floor(p[2] + (dead and 1 or -1) * (r + j - 0.4)), K.VERD, (floor(p[1]) % 3 == 0) and 0.7 or 0.36) end end
  end
  g.part()
  for k = 0, N do
    local p, r = pts[k], rad(pts[k][3])
    for y = floor(p[2] - r), math.ceil(p[2] + r) do
      local q = (y + 0.5 - p[2]) / r
      if abs(q) < 1 then
        local qq = dead and -q or q
        local v = 0.62 - 0.42 * abs(q + 0.35)
        local ramp = K.COLD
        if qq > 0.42 then ramp, v = K.PALE, 0.62 - (qq - 0.42) * 0.5
        elseif (floor(p[1]) + floor(y) * 2) % 4 == 0 then v = v - 0.16 end
        g.set(floor(p[1]), y, ramp, v)
      end
    end
  end
  for k = 6, N - 8, 5 do local p = pts[k] g.px(p[1], p[2] + (dead and 0.6 or -0.2), dead and "#1c4f6c" or (glow and "#fffbe0" or "#c9f0dc")) end
  local h = pts[N]
  -- Muso: branchia, occhio, mascella.
  g.px(h[1] - 5, h[2] - 1, "#12324c") g.px(h[1] - 5, h[2], "#12324c") g.px(h[1] - 5, h[2] + 1, "#12324c")
  if eye == "closed" then g.line(h[1] - 2, h[2] - 1, h[1] - 1, h[2] - 1, "#0a1e34")
  else g.px(h[1] - 2, h[2] - 2, "#ffe9a0") g.px(h[1] - 1, h[2] - 2, "#ffcf5c") g.px(h[1] - 1, h[2] - 1, "#0a1e34") g.px(h[1] - 2, h[2] - 1, "#ffcf5c") end
  g.line(h[1] - 3, h[2] + 1, h[1] + 1, h[2] + 1, "#0a1e34", true)
  if glow then g.px(h[1], h[2] + 2, "#fbfde8", true) g.px(h[1] - 2, h[2] + 2, "#fbfde8", true) end
  return h
end
local function anguilla(g, tag, i)
  local cy = -5
  if tag == "idle" then eel(g, -15, 15, cy, 2.6, i * PI / 2, 6, false, "open")
  elseif tag == "move" then eel(g, -16, 16, cy, 3.2, i * PI * 0.75, 7, false, "open") if i % 2 == 0 then F.drip(g, -17, -2) end
  elseif tag == "windup" then local h = eel(g, -12 + i, 13 - i, cy - 2, 3.6 + i * 0.9, PI * 0.5, 9, false, "open", i >= 3) if i == 4 then F.flare(g, h[1], h[2], 6) end
  elseif tag == "act" then eel(g, -15 + i, 19, cy, 0.5, 0, 3, false, "open", true) F.streaks(g, -21, cy - 4, 3, 8 - i)
  elseif tag == "recover" then eel(g, -14, 14, cy + 1, 2 - i * 0.6, 2.6, 4, false, "closed")
  elseif tag == "hit" then eel(g, -16, 12, cy, 4, 1.2, 4, false, "closed")
  else
    if i >= 5 then g.pool(0, -1, 14, 2, i, 120) end
    eel(g, -15, 14, cy + (i >= 4 and 1 or 0), ({ 5, -5, 3, 1.6, 1.2, 0.8 })[i], 1.5, 5, i >= 3, i >= 3 and "closed" or "open")
  end
end

-- ─── Mantice: mantice d'organo che respira da solo; assi intagliate, cuoio a soffietto, ugello d'ottone ─────────

local function bellows(g, cx, h, legs, o)
  o = o or {}
  local by = -7 + (o.dy or 0)
  local ty = by - h - 4
  for k, lx in ipairs { -9, 9, -6, 6 } do
    local off = legs and legs[k] or 0
    g.lathe { cx = function(t) return cx + lx + off * t end, y0 = by + 2, y1 = 0, w = curve { { 0, 1.8 }, { 0.3, 1.1 }, { 0.55, 1.9 }, { 0.75, 1 }, { 1, 1.7 } }, ramp = K.WOOD, k = k <= 2 and -0.22 or 0.04 }
  end
  local n = 4
  g.lathe { cx = cx + (o.slide or 0) * 0.5, y0 = ty + 3, y1 = by, w = function(t) return 12.6 + 1.7 * cos(t * n * 2 * PI) end, yaw = 0.3, mat = function(u, t)
    if o.torn and abs(u - 0.1 - 0.2 * sin(t * 9)) < 0.2 then return K.BLACK, -0.3 end
    local f = (t * n) % 1
    -- Cresta della piega lucida, gola scura, chiodini.
    if (f < 0.14 or f > 0.86) and floor((u + 4) * 5) % 4 == 0 then return K.GOLD, 0.05 end
    return K.PLUM, 0.26 * cos(f * 2 * PI) + 0.08
  end }
  for _, top in ipairs { true, false } do
    local yy, sx = top and ty or by - 1, top and (o.slide or 0) or 0
    g.plate(cx - 14 + sx, yy, 28, 4, K.WOOD, 0.46, function(px, _, a, b)
      if b == 1 or b == 2 then
        if a == 2 or a == 25 or a == 13 or a == 14 then return K.GOLD, b == 1 and 0.16 or -0.1 end
        -- Archetti intagliati.
        if (a + b * 2) % 5 == 0 then return -0.24 end
      end
      return hash(a, b, top and 1 or 2) > 0.8 and -0.08 or 0
    end)
  end
  local my = floor((ty + by) / 2) + 1
  g.limb { x0 = cx + 12, y0 = my, x1 = cx + 20, y1 = my, r0 = 3.6, r1 = 1.6, butt = true, mat = function(s) return K.BRASS, (s < 0.16 or (s > 0.5 and s < 0.62)) and 0.2 or 0.02 end }
  g.px(cx + 20, my, "#05060e") g.px(cx + 20, my - 1, "#05060e")
  -- Occhi: due rosette traforate sull'asse di sopra.
  local sx = o.slide or 0
  for _, d in ipairs { 3, 9 } do
    g.ball { cx = cx + d + sx, cy = ty - 0.5, rx = 2.6, ry = 2.3, ramp = K.BRASS }
    local c = o.dead and "#14121e" or (o.glow and "#fffbe0" or "#dcc8ff")
    g.px(cx + d + sx, ty - 1, c) g.px(cx + d + sx, ty, o.dead and "#14121e" or "#8e70cc")
  end
  return cx + 21, my
end
local function puff(g, x, y, r) g.haze(x, y, r * 1.4, r, "#a87c94", 1.3) g.haze(x - 0.5, y - 0.5, r * 0.8, r * 0.6, "#fbf2ff", 1) end
local function mantice(g, tag, i)
  local cx = -3
  if tag == "idle" then bellows(g, cx, ({ 9, 10, 11, 10 })[i])
  elseif tag == "move" then local s = ({ -2, 0, 2, 0 })[i] bellows(g, cx, 9 + i % 2, { s, -s, -s, s }, { dy = i % 2 == 0 and -1 or 0 })
  elseif tag == "windup" then local nx, ny = bellows(g, cx, 9 + i * 3, { -1, 1, -1, 1 }, { glow = i == 4 }) if i == 4 then F.flare(g, nx, ny, 5) end
  elseif tag == "act" then local nx, ny = bellows(g, cx, ({ 12, 8, 5 })[i], nil, { glow = true }) for k = 0, 2 do puff(g, nx + k * 2 + i, ny - k * 1.5, 1.6 + i * 0.6) end
  elseif tag == "recover" then bellows(g, cx, 4 + i, { -2, 2, -1, 1 }, { dy = 1 })
  elseif tag == "hit" then bellows(g, cx - 2, 7, { 1, 1, 1, 1 })
  elseif i <= 3 then bellows(g, cx, ({ 7, 5, 3 })[i], { -2 * i, 2 * i, -i, i }, { dy = i, slide = i * 2, torn = true, dead = true })
  else
    F.robe(g, { x = cx, y0 = -5, y1 = -1, w0 = 9, w1 = 13, ramp = K.PLUM, n = 9 })
    g.plate(cx - 17, -3, 28, 4, K.WOOD, 0.44) g.limb { x0 = cx - 6, y0 = -5, x1 = cx + 16, y1 = -2, r = 1.7, ramp = K.WOOD, butt = true }
    g.limb { x0 = cx + 19, y0 = -2, x1 = cx + 23, y1 = -1.6, r0 = 2.4, r1 = 1.4, ramp = K.BRASS }
    if i < 6 then puff(g, cx, -10 - i, 6 - i * 0.6) end
  end
end

-- ─── Zampillo: acquasantiera gotica col volto scolpito ──────────────────────────────────────────────────────────

local function font(g, cx, o)
  o = o or {}
  local dy = o.dy or 0
  g.lathe { cx = cx, y0 = -5, y1 = 0, w = curve { { 0, 5 }, { 0.3, 8 }, { 0.5, 8 }, { 0.6, 10 }, { 1, 10.4 } }, mat = function(u, t) return K.STONE, t > 0.55 and floor((u + 4) * 4) % 3 == 0 and -0.12 or 0.08 end }
  g.lathe { cx = cx, y0 = -13 + dy, y1 = -4, w = curve { { 0, 5.6 }, { 0.3, 4 }, { 0.7, 4.2 }, { 1, 6 } }, mat = function(u, t)
    -- Fascio di colonnine.
    if t > 0.36 and t < 0.48 then return K.GOLD, -0.2 end
    return K.STONE, 0.06 + 0.2 * cos(u * 8)
  end }
  g.lathe { cx = cx, y0 = -24 + dy, y1 = -12 + dy, w = curve { { 0, 15 }, { 0.16, 15 }, { 0.24, 13.6 }, { 0.6, 12 }, { 1, 5.6 } }, yaw = 0.2, mat = function(u, t)
    if t < 0.18 then return K.STONE, floor((u + 4) * 6) % 2 == 0 and 0.2 or 0.02 end
    -- Archetti ciechi ai lati, muschio colato dall'orlo.
    if abs(u) > 0.75 and t > 0.3 and t < 0.8 then
      local a = ((abs(u) - 0.75) * 2.6) % 1
      if a > 0.25 and a < 0.8 and t > 0.4 + 0.3 * abs(a - 0.52) then return K.STONE, -0.24 end
    end
    if hash(floor(u * 6), 3) > 0.72 and t < 0.24 + 0.4 * hash(floor(u * 6), 8) then return K.VERD, 0 end
    return K.STONE, 0.1
  end }
  -- Volto: sopracciglia, occhi d'acqua, naso, bocca-doccione.
  local ey = -18 + dy
  local c1, c2 = o.glow and "#fffbe0" or "#c9f0dc", o.glow and "#ffcf5c" or "#4aa3b4"
  for _, d in ipairs { -6, 4 } do
    g.line(cx + d - 1, ey - 2 + (d < 0 and -1 or 0), cx + d + 3, ey - 2 + (d < 0 and 0 or -1), "#e6f4e0")
    for a = 0, 2 do for b = -1, 1 do g.px(cx + d + a, ey + b, "#070d1a") end end
    if o.eyes ~= "closed" then g.px(cx + d + 1, ey - 1, c2) g.px(cx + d + 1, ey, c1) g.px(cx + d, ey, c2) g.fxp(cx + d + 1, ey, c1) else g.line(cx + d, ey, cx + d + 2, ey, "#83a2a8") end
  end
  g.px(cx, ey - 1, "#83a2a8") g.px(cx, ey, "#b8d2c4") g.px(cx, ey + 1, "#e6f4e0") g.px(cx + 1, ey + 1, "#1e3450")
  for a = -3, 3 do g.px(cx + a, ey + 3, "#070d1a") if abs(a) < 3 then g.px(cx + a, ey + 4, o.glow and "#4aa3b4" or "#070d1a") end end
  g.line(cx - 2, ey + 5, cx + 2, ey + 5, "#83a2a8")
  if o.crack then
    for k = 0, 8 do g.px(cx - 8 + floor(k * 0.8) + k % 2, -23 + dy + k, "#070d1a", true) g.px(cx + 9 - floor(k * 0.6) - k % 2, -22 + dy + k, "#070d1a", true) end
  end
  -- Specchio dell'acqua nella vasca.
  g.part()
  for y = -2, 2 do for x = -13, 13 do
    if (x / 13.4) ^ 2 + (y / 2.4) ^ 2 < 1 then
      if o.empty then g.set(cx + x, -24 + dy + y, K.STONE, 0.12 + (y > 0 and 0.12 or 0))
      else g.set(cx + x, -24 + dy + y, K.COLD, ((x + (o.ph or 0) * 2 + y * 3) % 9 < 2) and 0.85 or 0.42 + y * 0.06) end
    end
  end end
  local lv = o.level or 0
  if lv > 0 then
    g.ball { cx = cx, cy = -24 + dy - lv * 0.4, rx = 11, ry = 1.6 + lv * 0.8, ramp = K.COLD, k = 0.16 }
    for s = -1, 1, 2 do for k = 0, lv * 2 do g.fxp(cx + s * 15, -23 + dy + k, k % 3 == 0 and "#f6fbe6" or "#4aa3b4") g.fxp(cx + s * 13, -21 + dy + k, k % 3 == 1 and "#c9f0dc" or "#2b7590") end end
  end
end
local function zampillo(g, tag, i)
  if tag == "idle" then font(g, 0, { ph = i * 2 }) F.drip(g, 14, -18 + i * 3) F.drip(g, 1, -11 + i)
  elseif tag == "move" then font(g, 0, { dy = i % 2 == 0 and -3 or 0, ph = i }) if i % 2 == 1 then for s = -1, 1, 2 do g.fxp(s * 13, 0, "#83a2a890") g.fxp(s * 14, -1, "#83a2a860") end end
  elseif tag == "windup" then font(g, 0, { level = i + (i == 4 and 1 or 0), glow = i == 4 }) if i == 4 then F.flare(g, 0, -28, 8) end
  elseif tag == "act" then
    font(g, 0, { empty = i >= 2, glow = true })
    local top = ({ -44, -40, -34 })[i]
    for y = top, -24 do for x = -2, 2 do
      local w = 1.4 + (y - top) * 0.05 + (y - top < 4 and 1 or 0)
      if abs(x) <= w then g.fxp(x, y, abs(x) < 1 and "#f6fbe6" or ((y + i) % 3 == 0 and "#c9f0dc" or "#4aa3b4")) end
    end end
    g.fxring(0, -1, 11 + i * 5, 3 + i, "#86cfcf", 0.15)
    for k = 0, 9 do local a = k / 10 * PI * 2 F.drip(g, cos(a) * (4 + i * 4), top + 3 + i * 3 + sin(a) * 3) end
  elseif tag == "recover" then font(g, 0, { empty = true, dy = 1, eyes = i == 1 and "closed" or nil }) F.drip(g, 1, -9)
  elseif tag == "hit" then font(g, -2, { eyes = "closed" })
  elseif i <= 2 then font(g, 0, { crack = true, eyes = "closed", empty = i == 2 }) for k = 0, 4 do F.drip(g, -12 + k * 6, -27 - i * 2 - k % 2 * 3) end
  else
    g.pool(0, -1, 18, 3, i, 190)
    local k = min(i - 3, 2)
    g.lathe { cx = 0, y0 = -5, y1 = 0, w = curve { { 0, 5 }, { 0.4, 8 }, { 1, 10 } }, ramp = K.STONE, k = 0.04 }
    g.ball { cx = -11 - k, cy = -4 + k * 0.5, rx = 5, ry = 3.6, ramp = K.STONE } g.ball { cx = 9 + k, cy = -5 + k, rx = 6, ry = 4, ramp = K.STONE, k = 0.06 }
    g.px(8 + k, -5 + k, "#1c4f6c") g.px(11 + k, -5 + k, "#1c4f6c") g.ball { cx = -1, cy = -6, rx = 3.6, ry = 2.6, ramp = K.STONE }
  end
end

-- ─── Basso: il cantore più grave del coro, gonfio d'acqua, curvo sotto la tonaca; stola d'ocra e barba ─────────

local function basso(g, tag, i)
  local cx, sink, step, hx, hy, eyes, glow = -3, 0, 0, 8, -24, "open", false
  local fists = { { 12, -8 }, { -13, -7 } }
  if tag == "idle" then sink = ({ 0, 0, 1, 1 })[i]
  elseif tag == "move" then step = i % 2 == 1 and -1 or 1 sink = i % 2 fists = { { 12, -9 + i % 2 }, { -13, -8 + (i + 1) % 2 } }
  elseif tag == "windup" then sink = -i local up = ({ 6, 15, 22, 27 })[i] fists = { { 10, -9 - up }, { -5, -9 - up } } hx = 6 glow = i == 4 eyes = glow and "glow" or "open"
  elseif tag == "act" then sink = 3 fists = { { 17, -4 }, { 9, -3 } } hx = 11 eyes = "glow"
  elseif tag == "recover" then sink = 4 fists = { { 15, -3 }, { 7, -2 } } hx = 11 eyes = "half"
  elseif tag == "hit" then cx = -5 hx = 3 eyes = "closed"
  else sink = ({ 3, 7, 11, 15, 17, 18 })[i] eyes = "closed" hx = 7 + min(i, 3) * 1.5 fists = { { 15, -2 }, { -16, -2 } } end
  if tag == "death" and i >= 5 then
    g.pool(0, -1, 22, 3, i, 170)
    F.robe(g, { x = cx, y0 = -11 + (i - 5) * 2, y1 = 0, w0 = 14, w1 = 18, ramp = K.PLUM, n = 9, k = -0.06 })
    g.limb { x0 = cx + 2, y0 = -8 + i, x1 = cx + 12, y1 = -2, r = 1.8, ramp = K.GOLD, k = -0.2 }
    return
  end
  F.shoes(g, cx, 6, step, K.BLACK, 2)
  local sy = -26 + sink
  local function arm(k, dv)
    local f = fists[k]
    F.arm(g, { x0 = k == 1 and cx + 9 or cx - 9, y0 = sy + 7, x1 = f[1], y1 = f[2], r = 4, r1 = 3.2, ramp = K.PLUM, cuff = K.BRASS, hand = K.PALE, hr = 3.4, bend = k == 1 and 2 or -3, k = dv })
    -- Nocche.
    for d = -1, 1 do g.tint(f[1] + d * 1.6, f[2] + 2.4, -0.2) end
  end
  arm(2, -0.14)
  F.robe(g, { x = cx, y0 = sy + 5, y1 = -1, w0 = 12, w1 = 15, waist = 13, ramp = K.PLUM, yaw = 0.55, n = 8, k = 0, torn = 0.12, mat = function(u, t)
    local a = abs(u)
    if a > 0.12 and a < 0.44 and t < 0.86 then
      if a < 0.18 or a > 0.38 or t > 0.8 then return K.GOLD, -0.3 end
      return K.GOLD, (floor(t * 18) % 6 == 2 or (floor(t * 18) % 6 == 3 and a > 0.24 and a < 0.32)) and 0.12 or -0.14
    end
    -- L'acqua ha lasciato il segno: sale in fondo alla tonaca.
    if t > 0.72 + 0.05 * sin(u * 6) then return K.STONE, -0.06 + F.folds(u, 1, 8) end
  end })
  -- Gobba e mantella con le borchie.
  g.ball { cx = cx - 1, cy = sy + 8, rx = 13, ry = 9, yaw = 0.5, mat = function(u, v)
    if v > 0.72 then return K.GOLD, floor((u + 4) * 6) % 2 == 0 and 0 or -0.3 end
    if hash(floor(u * 6), floor(v * 7)) > 0.9 then return K.VERD, 0 end
    return K.PLUM, 0.06 - 0.16 * max(0, sin(u * 7 + v * 2)) ^ 2
  end }
  F.weed(g, cx - 8, sy + 2, 9, i) F.weed(g, cx - 2, sy, 6, i + 2)
  local Y = hy + sink
  F.head(g, { x = hx, y = Y, r = 6, ry = 6.2, yaw = 0.6, ramp = K.PALE, k = 0.24, eyes = eyes, sunk = 0.2, brow = "#26161a", glow = "#ffe9a0", glow2 = "#dba441" })
  -- Zucchetto e barba bagnata, bocca spalancata sulla nota più bassa.
  g.lathe { cx = hx - 0.6, y0 = Y - 7, y1 = Y - 3, w = curve { { 0, 2.6 }, { 1, 6 } }, k = -0.02, mat = function(u, t) if t > 0.7 then return K.GOLD, -0.12 end return K.BLACK, 0.1 end }
  g.lathe { cx = hx + 2, y0 = Y + 2.4, y1 = Y + 11, w = curve { { 0, 5.4 }, { 0.4, 5 }, { 1, 1.4 } }, yaw = 0.6, mat = function(u, t)
    if abs(u) < 0.42 and t < 0.12 then return nil end
    return K.VERD, 0.0 - 0.34 * max(0, sin(u * 8 + t * 2)) ^ 2
  end }
  local mo = (tag == "windup" or tag == "act") and 2 or (tag == "idle" and i > 2 and 1 or 0)
  g.ball { cx = hx + 3.4, cy = Y + 3.4, rx = 2.2, ry = 0.9 + mo, ramp = K.WINE, k = -0.3 }
  arm(1, 0)
  if glow then F.flare(g, 3, -38, 9) end
  if tag == "act" then
    g.fxring(12, -1, 9 + i * 5, 2 + i, "#ffe9a0", 0.15) g.fxring(12, -1, 6 + i * 5, 1 + i, "#dba441b0", 0.3)
    for k = 0, 7 do F.drip(g, 2 + k * 3, -6 - k % 3 * 3 - i * 2) end
  elseif tag ~= "death" then F.drip(g, cx - 12, -3 + i % 2) F.drip(g, cx + 6, -1 - i % 2) end
end

-- ─── Uscita ─────────────────────────────────────────────────────────────

local ENEMIES = {
  { "sordina", 34, 32, sordina }, { "cappellano", 44, 44, cappellano }, { "stonatore", 34, 42, stonatore },
  { "goccia", 34, 34, goccia }, { "chierico", 42, 36, chierico }, { "corista", 42, 42, corista },
  { "annegato", 44, 42, annegato }, { "risacca", 46, 40, risacca }, { "anguilla", 48, 26, anguilla },
  { "mantice", 58, 44, mantice }, { "zampillo", 56, 50, zampillo }, { "basso", 56, 52, basso },
}

local only = app.params.only
local index = { tags = {}, size = {} }
local N = 0
for _, t in ipairs(TAGS) do index.tags[t[1]] = { from = N, ms = t[2] } N = N + #t[2] end
for _, e in ipairs(ENEMIES) do
  local id, w, h, draw = table.unpack(e)
  index.size[id] = { w, h }
  if not only or only == id then
    local strip, n = Image(w * N, h, ColorMode.RGB), 0
    for _, t in ipairs(TAGS) do for i = 1, #t[2] do
      local g = F.cell(w, h)
      draw(g, t[1], i)
      strip:drawImage(g.image(), Point(n * w, 0))
      n = n + 1
    end end
    strip:saveAs(ROOT .. "godot/assets/anim/enemy2_" .. id .. ".png")
  end
end
-- Il file è condiviso coi nemici degli altri livelli (canneto_enemies.lua): le loro celle si tengono.
local old = io.open(ROOT .. "godot/assets/anim/enemies2.json", "r")
if old then
  for k, v in pairs(json.decode(old:read("a")).size) do if not index.size[k] then index.size[k] = { v[1], v[2] } end end
  old:close()
end
local f = io.open(ROOT .. "godot/assets/anim/enemies2.json", "w")
f:write(json.encode(index))
f:close()
print("nemici: " .. #ENEMIES .. " × " .. N .. " fotogrammi")
