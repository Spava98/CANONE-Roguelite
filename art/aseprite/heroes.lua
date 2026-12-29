-- Animazioni degli eroi giocabili, generate in Aseprite headless:
--   aseprite.exe -b --script art/aseprite/heroes.lua      (poi costumes.lua)
-- Stessa resa della schermata iniziale (lume_kit.lua): ogni eroe è un modello che gira (`yaw`), così le cinque viste
-- (SCH.DIRS) escono dallo stesso disegno: cappuccio o capelli, volto, veste con pieghe e ricami, maniche, gambe.
-- Sprite 16×26 (testa 0..10, busto 11..17, veste e gambe fino a 25) in fotogrammi 22×30, piedi sulla penultima riga.
-- Esce: art/aseprite/hero_<id>.aseprite (con i tag) e godot/assets/anim/hero_<id>.png: una riga per vista; la Gemella ha
-- altre cinque righe coi colori scambiati, per quando il gioco la specchia. Nel file .aseprite le viste sono livelli.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local SCH = dofile(ROOT .. "art/aseprite/hero_schedule.lua")
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local W, H = SCH.W, SCH.H
local OX, OY = 3, 3
local FW, FH = W + 2 * OX, H + OY + 1
local SCHEDULE = SCH.SCHEDULE
local PI = math.pi
local sin, abs, floor = math.sin, math.abs, math.floor

-- yaw: verso della figura; eyes: colonne degli occhi (le stesse di hero_schedule.lua, le usano i costumi).
local VIEW = {
  s = { yaw = 0, eyes = { 5, 10 } },
  se = { yaw = 0.62, eyes = { 8, 12 } },
  e = { yaw = 1.42, head = 1.08, eyes = { 11 } },
  ne = { yaw = 2.45, head = 2.05, eyes = {} },
  n = { yaw = PI, eyes = {} },
}

-- Piedi per variante: x e alzata del piede sinistro e destro; `hem` allarga l'orlo.
local LEGS = {
  stand = { -2.6, 0, 2.6, 0, 0 }, liftR = { -2.6, 0, 3, 2, 0 }, liftL = { -3, 2, 2.6, 0, 0 },
  dash = { -5, 1, 4.5, 0, 1.4 }, dash2 = { -4, 0, 3, 1, 1 },
  back = { -4, 0, 4, 0, 0.8 }, lunge = { -5, 0, 5, 0, 1.6 }, wide = { -6, 0, 6, 0, 2 }, crouch = { -4, 0, 4, 0, 1 },
  dive = { -1.2, 0, 1.2, 0, -1.4 },
}
local LEGS_E = {
  stand = { -0.8, 0, 1, 0, 0 }, liftR = { -2.8, 0, 3.4, 1, 0.8 }, liftL = { 2, 0, -2.4, 2, 0.4 },
  dive = { -0.9, 0, 0.3, 0, -1.6 },
}

local INK, WHITE = K.INK, "#ffffff"

-- ─── Parti comuni ───────────────────────────────────────────────────────

-- Volto: pelle, guance, occhi, naso e bocca. opt: row (riga degli occhi), eyes, iris, mouth = false, brow.
local function face(g, c, opt)
  local v, hx, hy = c.v, c.hx, c.hy
  g.ax, g.ay = hx, hy
  local yaw = v.head or v.yaw
  g.ball { cx = 8 + hx + sin(yaw) * 0.7, cy = 6 + hy, rx = 5.9, ry = 5.2, yaw = yaw, k = 0.3, mat = function(u, vv)
    if abs(u) > 1.5 then return K.SKIN, -0.4 end
    -- Ombra del cappuccio o della frangia sulla fronte, guance più calde.
    return K.SKIN, (vv < -0.42 and -0.16 or 0) + (abs(abs(u) - 0.62) < 0.22 and vv > 0.28 and vv < 0.6 and -0.13 or 0)
  end }
  if #v.eyes == 0 then return end
  local row = (opt.row or 6) + hy
  local eyes = opt.eyes and opt.eyes[c.dir] or v.eyes
  for i, ex in ipairs(eyes) do
    local x = ex + hx
    if c.f.blink then
      g.px(x, row + 1, "#74424c") g.px(x + (i == 1 and #eyes > 1 and -1 or 1), row + 1, "#ac6e60")
    else
      g.px(x, row, "#0c0f1e") g.px(x, row + 1, opt.iris or "#28427e")
      if opt.brow then g.px(x, row - 1, K.mix(opt.brow, "#d8a07e", 0.45)) end
    end
  end
  local mx = ({ s = 7, se = 10, e = 12 })[c.dir] + hx
  if opt.mouth ~= false then
    g.px(mx, row + 2, "#c05050") g.px(mx + 1, row + 2, "#a83c48")
  end
  if c.dir == "e" then g.set(14 + hx, row + 1, K.SKIN, 0.56) else g.px(mx + 1, row + 1, "#e0b08c") end
end

-- Cappuccio o capigliatura: solido di rotazione con l'apertura del volto. mat(u, t, edge) → scala, dv;
-- edge < 1 vicino all'apertura. hole = { mezza larghezza in radianti, t0, t1 }.
local function shell(g, c, o)
  g.ax, g.ay = c.hx, c.hy
  local h = o.hole
  g.lathe { cx = 8 + c.hx, y0 = (o.y0 or 0) + c.hy, y1 = (o.y1 or 10) + c.hy, w = o.w, yaw = c.v.head or c.v.yaw, same = o.same, mat = function(u, t, x, y)
    local edge = 9
    if h then
      local mid, half = (h[2] + h[3]) / 2, (h[3] - h[2]) / 2
      local du, dt = abs(u) / h[1], abs(t - mid) / half
      local d = (du ^ 2.6 + dt ^ 2.6) ^ (1 / 2.6)
      if d < 1 then return nil end
      edge = (d - 1) * 4
    end
    return o.mat(u, t, edge, x - c.hx, y - c.hy)
  end }
end

-- Veste o cappotto. o: y0, y1, w (curva), mat(u, t), sway.
local function garment(g, c, o)
  g.ax, g.ay = c.tx, c.ty
  local sway, tx = (o.sway or 1) * c.sway, c.tx
  local y1 = o.y1 + (o.free and c.ty or 0)
  g.lathe { cx = function(t) return 8 + tx * (1 - t * 0.7) + sway * t * t end, y0 = o.y0 + c.ty, y1 = y1, w = o.w, yaw = c.v.yaw, mat = o.mat, same = o.same }
end

local function shoes(g, c, r)
  local l = c.legs
  g.ax, g.ay = 0, 0
  for i = 0, 1 do
    local x, up = 8 + l[i * 2 + 1], l[i * 2 + 2]
    local fx = c.dir == "e" and 0.9 or (c.dir == "s" or c.dir == "n") and 0 or 0.4
    g.limb { x0 = x - 0.8 + fx, y0 = 24.7 - up, x1 = x + 0.9 + fx, y1 = 24.9 - up, r = 1.35, ramp = r, k = 0.05 }
  end
end

-- Gambe intere (chi porta i calzoni): dall'anca al piede.
local function trousers(g, c, r, y0)
  local l = c.legs
  g.ax, g.ay = 0, 0
  for i = 0, 1 do
    local x, up = l[i * 2 + 1], l[i * 2 + 2]
    g.limb { x0 = 8 + c.tx + x * 0.55, y0 = y0 + c.ty, x1 = 8 + x, y1 = 24 - up, r0 = 2, r1 = 1.5, ramp = r, k = c.dir == "e" and i == 0 and -0.12 or 0 }
  end
end

-- Maniche e mani: due ai lati, di profilo una sola davanti. o: ramp, hand, cuff (scala), r.
local function arms(g, c, o)
  if c.f.nohands then return end
  g.ax, g.ay = c.tx, c.ty
  local tx, ty = c.tx, c.ty
  local swing = c.step * 0.9
  local function one(sx, sy, hx, hy)
    g.limb { x0 = sx + tx, y0 = sy + ty, x1 = hx + tx, y1 = hy + ty, r0 = (o.r or 1.9), r1 = (o.r1 or 1.8), mat = function(s, q)
      if s > 0.8 and o.cuff then return o.cuff, 0.05 end
      return o.ramp, 0.05 * sin(s * 9 + q * 2)
    end }
    g.ball { cx = hx + tx, cy = hy + ty + 1.7, rx = 1.35, ramp = o.hand or K.SKIN, k = 0.1 }
  end
  if c.f.arms == "up" then
    -- Tuffo: braccia tese oltre la testa, mani giunte. Si disegnano dopo il capo (frame), accanto all'orecchio.
    if not c.over then c.dive_arms = o return end
    g.part()
    local top = { 8.6, -1.2 }
    for _, sx in ipairs(c.dir == "e" and { 7.6 } or { 3.4, 12.6 }) do
      g.limb { x0 = sx + tx, y0 = 12.4 + ty, x1 = top[1] + (sx - 8) * 0.12 + tx, y1 = top[2] + 1.6, r0 = 1.9, r1 = 1.5, mat = function(s)
        if s > 0.84 and o.cuff then return o.cuff, 0.05 end
        return o.ramp, 0.1
      end }
    end
    g.ball { cx = top[1] + tx, cy = top[2], rx = 1.5, ramp = o.hand or K.SKIN, k = 0.12 }
    return
  end
  if c.f.arms == "back" then
    for _, sx in ipairs(c.dir == "e" and { 6.4 } or { 3.2, 12.8 }) do one(sx, 12.8, sx + (c.dir == "e" and -4.4 or (sx - 8) * 0.4), 14.6) end
    return
  end
  if c.dir == "e" then one(7.6, 12.6, 8.4 + swing * 1.6, 16.2)
  else
    one(3.2, 12.6, 1.7 + (c.dir == "se" and 0.6 or 0), 16 + swing * 0.8)
    one(12.8, 12.6, 14.3 - (c.dir == "se" and 0.4 or 0), 16 - swing * 0.8)
  end
end

local function folds(u, t, n, k) return -(k or 0.13) * math.max(0, sin(u * n + t * 1.5)) ^ 2 * K.smooth(0.15, 0.6, t) end

-- ─── Gli eroi ───────────────────────────────────────────────────────────
-- arm: colori di manica, ombra e mano per le braccia disegnate dal gioco (attacchi). draw(g, c).

local HEROES = {}

-- Corifea: la figura del titolo. Mantello blu notte bordato d'oro sulla veste avorio, cappuccio alto. Canta.
HEROES.corifea = {
  arm = { "#3c62a8", "#1a2a58", "#f0c8a0" },
  draw = function(g, c)
    shoes(g, c, K.WOOD)
    garment(g, c, { y0 = 11, y1 = 23, w = K.curve { { 0, 3.6 }, { 0.12, 5.6 }, { 0.5, 5.6 }, { 1, 6.6 + c.legs[5] } }, mat = function(u, t)
      local open = 0.5 + 0.28 * t
      if abs(u) < open then
        if abs(u) < 0.12 and t > 0.12 then return K.GOLD, (floor(t * 12) % 2 == 0) and 0.02 or -0.18 end
        if abs(u) > open - 0.16 then return K.IVORY, -0.26 end
        return K.IVORY, 0.04 + folds(u + 0.3, t, 9, 0.2)
      end
      if abs(u) < open + 0.17 or t > 0.93 then return K.GOLD, -0.02 end
      -- Stelle ricamate sopra l'orlo.
      if t > 0.74 and t < 0.84 and floor((u + PI) * 5) % 3 == 0 then return K.GOLD, -0.1 end
      return K.NAVY, folds(u, t, 6)
    end })
    arms(g, c, { ramp = K.NAVY, cuff = K.GOLD })
    face(g, c, { iris = "#3c62a8", brow = "#5e3830" })
    shell(g, c, { w = K.curve { { 0, 2.6 }, { 0.1, 4.8 }, { 0.3, 6.6 }, { 0.75, 7 }, { 1, 5.4 } }, hole = { 0.98, 0.34, 0.98 }, mat = function(u, t, e)
      if e < 0.62 then return K.GOLD, 0.06 end
      if e < 1.2 then return K.NAVY, -0.18 end
      -- Cucitura in mezzo e pieghe che scendono dalla punta.
      if abs(u) < 0.1 and t < 0.34 then return K.NAVY, 0.2 end
      return K.NAVY, 0.04 - 0.12 * math.max(0, sin(u * 5 + t * 4)) ^ 2
    end })
    if #c.v.eyes > 0 then local x = ({ s = 7, se = 9, e = 11 })[c.dir] + c.tx g.part() g.px(x, 11 + c.ty, "#ffe9a0") g.px(x + 1, 11 + c.ty, "#dba441") g.px(x, 12 + c.ty, "#ac7c30") end
    if c.tag == "idle" and c.i % 4 >= 1 then
      local y = 6 - c.i % 4
      for _, p in ipairs { { 16, y }, { 17, y }, { 17, y - 1 }, { 17, y - 2 }, { 18, y - 2 } } do g.fxp(p[1], p[2], "#ffe9a0") end
    end
  end,
}

-- Solista: «solo le sue mani». Frac nero dai risvolti di raso, sparato avorio, farfallino, chioma rossa all'indietro.
HEROES.solista = {
  arm = { "#3e4a68", "#171c32", "#ffffff" },
  draw = function(g, c)
    trousers(g, c, K.BLACK, 17)
    shoes(g, c, K.BLACK)
    -- Le code del frac, più lunghe dietro.
    garment(g, c, { y0 = 15, y1 = 22, free = true, sway = 1.6, w = K.curve { { 0, 4.8 }, { 1, 5.4 } }, mat = function(u, t)
      if abs(u) < 1.35 + t * 0.9 or (abs(u) > 3 and t > 0.3) then return nil end
      return K.BLACK, 0.06 + folds(u, t, 5)
    end })
    garment(g, c, { y0 = 11, y1 = 18, free = true, sway = 0.3, w = K.curve { { 0, 3.8 }, { 0.2, 5.8 }, { 0.7, 5 }, { 1, 4.9 } }, mat = function(u, t)
      local open = 0.62 - 0.42 * t
      if abs(u) < open and t < 0.95 then
        if abs(u) < 0.1 and floor(t * 8) % 2 == 1 then return K.GOLD, 0.05 end
        return K.IVORY, 0.12
      end
      if abs(u) < open + 0.3 and t < 0.72 then return K.ROSE, -0.2 end
      if abs(abs(u) - 0.62) < 0.1 and t > 0.62 and floor(t * 9) % 2 == 0 then return K.GOLD, 0.1 end
      if abs(u) > 3 then return K.BLACK, -0.14 end
      return K.BLACK, 0.12
    end })
    arms(g, c, { ramp = K.BLACK, cuff = K.IVORY, hand = K.MARBLE })
    face(g, c, { iris = "#2b7590", brow = "#6c1a34" })
    shell(g, c, { y1 = 8, w = K.curve { { 0, 3 }, { 0.14, 5.2 }, { 0.4, 6.8 }, { 0.7, 6.4 }, { 1, 5.2 } }, hole = { 1.12, 0.46, 1.6 }, mat = function(u, t, e)
      -- Ciocche pettinate all'indietro.
      local s = sin(u * 8 + t * 5)
      if e < 0.7 then return K.WINE, -0.02 end
      if s > 0.72 then return K.FIRE, 0.0 end
      return K.WINE, 0.14 - (s < -0.6 and 0.2 or 0)
    end })
    -- Ciuffo.
    if c.dir ~= "n" and c.dir ~= "ne" then
      local x = ({ s = 9, se = 10, e = 11 })[c.dir] + c.hx
      g.limb { x0 = x - 2, y0 = 1.8 + c.hy, x1 = x + 2, y1 = 0.9 + c.hy, r0 = 1.9, r1 = 0.9, ramp = K.FIRE, k = -0.06 }
      local b = ({ s = 7, se = 9, e = 11 })[c.dir] + c.tx
      g.part()
      for _, p in ipairs { { -1, 11, "#d0504a" }, { 0, 11, "#6c1a34" }, { 1, 11, "#6c1a34" }, { 2, 11, "#d0504a" }, { -1, 12, "#a02c3c" }, { 2, 12, "#a02c3c" } } do g.px(b + p[1], p[2] + c.ty, p[3]) end
    end
    if c.tag == "idle" and c.dir ~= "n" and c.dir ~= "ne" and (c.i == 1 or c.i == 2) then
      g.fxp(17, 13, "#ffe9a0") if c.i == 2 then g.fxp(18, 11, "#ffcf5c") g.fxp(17, 10, "#ffcf5c80") end
    end
  end,
}

-- Gemella: due persone in una. Metà lilla e metà viola, dai capelli all'orlo, cucite da un filo d'oro.
local VIOLET = K.ramp({ "#120c22", "#1e1238", "#2e1c56", "#432a78", "#5a3c98", "#7452b4", "#9474cc" })
HEROES.gemella = {
  arm = { "#b89cf0", "#6248a0", "#f0c8a0" }, twin = true,
  draw = function(g, c)
    local A, B = K.LILAC, VIOLET
    if c.swap then A, B = B, A end
    local function half(u) return u < 0 and A or B, u < 0 and 0.02 or -0.1 end
    local function hr(u) local r, d = half(u) if c.swap then d = u < 0 and -0.12 or 0.2 end return r, d end
    shoes(g, c, K.PLUM)
    -- Capelli lunghi dietro le spalle.
    local function mane(front)
      garment(g, c, { y0 = 6, y1 = 19, free = true, sway = 1.3, w = K.curve { { 0, 6.4 }, { 0.5, 6.7 }, { 1, 4.6 } }, mat = function(u, t)
        if (abs(u) > 1.75) ~= front and front then return nil end
        if t > 0.86 and floor((u + PI) * 6) % 2 == 0 then return nil end
        local r, d = hr(u)
        return r, d - 0.18 * math.max(0, sin(u * 11 + t * 3)) ^ 2
      end })
    end
    if not c.away then mane(false) end
    garment(g, c, { y0 = 11, y1 = 23, w = K.curve { { 0, 3.4 }, { 0.12, 5.3 }, { 0.42, 4.3 }, { 0.6, 5.2 }, { 1, 6.8 + c.legs[5] } }, mat = function(u, t)
      if abs(u) < 0.11 or abs(u) > 3.05 then return K.GOLD, (floor(t * 12) % 2 == 0) and 0.04 or -0.2 end
      if t > 0.4 and t < 0.48 then return K.GOLD, -0.08 end
      local r, d = hr(u)
      if t > 0.92 then return u < 0 and B or A, 0.05 end
      -- Losanghe come i piombi della vetrata.
      if t > 0.55 and (floor(u * 5 + t * 9) % 4 == 0 or floor(u * 5 - t * 9) % 4 == 0) then d = d - 0.16 end
      return r, d + folds(u, t, 5, 0.08)
    end })
    g.dim = 0
    arms(g, c, { ramp = (c.dir == "e" or c.dir == "s" or c.dir == "se") and A or B, cuff = K.GOLD })
    face(g, c, { iris = "#6a55ac", brow = "#43337a" })
    if c.away then mane(true) end
    shell(g, c, { y1 = 9, same = c.away, w = K.curve { { 0, 3.2 }, { 0.14, 5.4 }, { 0.4, 6.8 }, { 1, 6.6 } }, hole = { 1.02, 0.4, 1.5 }, mat = function(u, t, e)
      local r, d = hr(u)
      if abs(u) < 0.09 and t < 0.45 then return r, d - 0.3 end
      if e < 0.6 then return r, d - 0.12 end
      return r, d + 0.05 - 0.2 * math.max(0, sin(u * 9 + t * 2)) ^ 3
    end })
    if #c.v.eyes > 0 then
      -- Spilla tra i capelli.
      local x = ({ s = 11, se = 12, e = 10 })[c.dir] + c.hx
      g.part() g.px(x, 3 + c.hy, "#ffe9a0") g.px(x + 1, 3 + c.hy, "#ffcf5c") g.px(x, 4 + c.hy, "#ac7c30")
    end
  end,
}

-- Organista: allieva del Custode. Chignon con lo spillone, abito bruno, stola d'oro a losanghe, spartito aperto.
HEROES.organista = {
  arm = { "#7e6a40", "#383028", "#f0c8a0" },
  draw = function(g, c)
    shoes(g, c, K.WOOD)
    garment(g, c, { y0 = 11, y1 = 23, w = K.curve { { 0, 3.6 }, { 0.12, 5.5 }, { 0.45, 4.7 }, { 1, 6.3 + c.legs[5] } }, mat = function(u, t)
      local a = abs(u)
      if a > 0.3 and a < 0.66 and t < 0.86 then
        if a < 0.36 or a > 0.6 then return K.GOLD, -0.14 end
        return K.GOLD, floor(t * 14) % 3 == 0 and -0.34 or 0.04
      end
      if a > 0.3 and a < 0.7 and t < 0.92 then return K.GOLD, -0.3 end
      if a < 0.12 and t < 0.5 and floor(t * 14) % 2 == 0 then return K.IVORY, 0 end
      if a > 2.9 then return K.HABIT, -0.12 end
      if t > 0.94 then return K.HABIT, 0.22 end
      return K.HABIT, 0.04 + folds(u, t, 6)
    end })
    if not c.f.nohands and not c.f.arms and not c.away then
      local x = ({ s = 8, se = 9.5, e = 12 })[c.dir] + c.tx
      local y = 14 + c.ty
      local pw = c.dir == "e" and 2.5 or 4
      local flip = c.tag == "idle" and c.i >= 2
      for side = -1, (c.dir == "e") and -1 or 1, 2 do
        g.poly({ { x, y }, { x + side * pw, y - 1 }, { x + side * pw, y + 4 }, { x, y + 5 } }, K.IVORY, function(px, py)
          local j = py - floor(y)
          return 0.9 - 0.16 * (side > 0 and 1 or 0) - ((j == 1 or j == 3) and 0.34 or 0) - (px == floor(x) and 0.3 or 0)
        end)
      end
      if flip and c.dir ~= "e" then g.limb { x0 = x, y0 = y + 3, x1 = x + (c.i == 2 and -1.5 or 1.5), y1 = y - 1.5, r = 0.9, ramp = K.IVORY, k = 0.2 } end
      for _, s in ipairs(c.dir == "e" and { 0 } or { -1, 1 }) do g.ball { cx = x + s * pw, cy = y + 4, rx = 1.4, ramp = K.SKIN, k = 0.1 } end
      -- Maniche piegate verso lo spartito.
      if c.dir == "e" then g.limb { x0 = 7.4 + c.tx, y0 = 13 + c.ty, x1 = 10.6 + c.tx, y1 = 17.4 + c.ty, r = 1.8, ramp = K.HABIT, k = 0.08 }
      else for _, s in ipairs { -1, 1 } do g.limb { x0 = 8 + s * 5 + c.tx, y0 = 12.8 + c.ty, x1 = 8 + s * 5.2 + c.tx, y1 = 17 + c.ty, r = 1.7, ramp = K.HABIT, k = 0.08 } end end
    else arms(g, c, { ramp = K.HABIT, cuff = K.GOLD }) end
    -- Chignon e spillone.
    local bx = ({ s = 8, se = 6.6, e = 4.4, ne = 7, n = 8 })[c.dir] + c.hx
    g.ax, g.ay = c.hx, c.hy
    g.ball { cx = bx, cy = 1.3 + c.hy, rx = 2.9, ry = 2.5, mat = function(u, v) return K.HAIR, 0.06 - 0.2 * math.max(0, sin(u * 5 + v * 6)) ^ 2 end }
    face(g, c, { iris = "#432620", brow = "#432620" })
    shell(g, c, { y0 = 2, w = K.curve { { 0, 3.6 }, { 0.16, 5.4 }, { 0.45, 6.3 }, { 0.8, 6.2 }, { 1, 4.6 } }, hole = { 1.06, 0.34, 1.05 }, mat = function(u, t, e)
      if e < 0.6 then return K.HAIR, -0.12 end
      return K.HAIR, 0.02 - 0.22 * math.max(0, sin(u * 9 - t * 3)) ^ 3
    end })
    g.part() g.line(bx + 1, 0 + c.hy, bx + 4, -2 + c.hy, "#ffcf5c") g.px(bx + 4, -2 + c.hy, "#fffbe0")
    if c.tag == "walk" or c.tag == "dash" then
      local ph = c.i % 3
      local y = 12 + (ph == 1 and 1 or 0)
      for dy = 0, 2 do g.fxp(-ph, y - dy, "#ffcf5c") end g.fxp(-ph - 1, y, "#ffcf5c")
    end
  end,
}

-- Campanaro: spalle larghe, barba intrecciata, grembiule di cuoio, corda a tracolla e la campana al fianco.
HEROES.campanaro = {
  arm = { "#925e38", "#432620", "#f0c8a0" },
  draw = function(g, c)
    local away = c.away
    trousers(g, c, K.BLACK, 18)
    shoes(g, c, K.WOOD)
    garment(g, c, { y0 = 11, y1 = 21, sway = 0.7, w = K.curve { { 0, 4.6 }, { 0.14, 6.8 }, { 0.6, 6.2 }, { 1, 6.4 + c.legs[5] * 0.6 } }, mat = function(u, t)
      -- Corda a tracolla.
      local rope = u * 0.62 + 0.42 - t
      if abs(rope) < 0.075 and abs(u) < 1.6 then return K.IVORY, floor(t * 20 + u * 4) % 2 == 0 and 0 or -0.24 end
      if abs(u) > 1.6 and abs((PI - abs(u)) * (u > 0 and -0.62 or 0.62) + 0.42 - t) < 0.075 then return K.IVORY, floor(t * 20) % 2 == 0 and -0.06 or -0.28 end
      if t > 0.62 and t < 0.72 then
        if abs(u) < 0.2 then return K.GOLD, 0.05 end
        return K.WOOD, -0.22
      end
      -- Grembiule di cuoio con le borchie.
      if abs(u) < 0.95 and t > 0.72 then
        if abs(u) > 0.8 then return K.BRASS, floor(t * 12) % 2 == 0 and 0.1 or -0.3 end
        return K.HABIT, 0.12
      end
      if t > 0.94 then return K.WOOD, -0.2 end
      return K.WOOD, -0.02 + folds(u, t, 5, 0.12)
    end })
    arms(g, c, { ramp = K.WOOD, cuff = K.HABIT, r = 2.4, r1 = 2 })
    face(g, c, { row = 5, mouth = false, iris = "#432620", brow = "#26161a" })
    shell(g, c, { y1 = 8, w = K.curve { { 0, 3.4 }, { 0.14, 5.4 }, { 0.42, 6.5 }, { 1, 5.8 } }, hole = { 1.06, 0.36, 1.6 }, mat = function(u, t, e)
      return K.HAIR, -0.14 - 0.14 * math.max(0, sin(u * 8 + t * 6)) ^ 2
    end })
    -- Barba: scende a ciocche dal volto.
    if c.dir ~= "n" then
      g.lathe { cx = 8 + c.hx + sin(c.v.yaw) * 1.5, y0 = 7 + c.hy, y1 = 13 + c.hy, w = K.curve { { 0, 5.9 }, { 0.45, 5.4 }, { 1, 2 } }, yaw = c.v.head or c.v.yaw, mat = function(u, t)
        if abs(u) > 1.5 or (abs(u) < 0.5 and t < 0.1) then return nil end
        return K.HAIR, 0.42 - 0.3 * math.max(0, sin(u * 8 + (u > 0 and -1 or 1) * t * 3)) ^ 2
      end }
      if #c.v.eyes > 0 then
        local mx = ({ s = 7, se = 10, e = 12 })[c.dir] + c.hx
        g.px(mx, 8 + c.hy, "#6c1a34") g.px(mx + 1, 8 + c.hy, "#6c1a34")
        g.px(mx, 11 + c.hy, "#ffcf5c") g.px(mx + 1, 11 + c.hy, "#ac7c30")
      end
    end
    -- La campana al fianco oscilla col passo.
    local sw = c.tag == "walk" and ({ 0, 1, 1, 0, -1, -1 })[(c.i % 6) + 1] or (c.tag == "dash" and -1 or (c.i == 2 and c.tag == "idle" and 1 or 0))
    local bx, by = ({ s = 14, se = 13, e = 5, ne = 2, n = 2 })[c.dir] + c.tx + sw, 18 + c.ty
    g.ax, g.ay = c.tx + sw, c.ty
    g.lathe { cx = bx, y0 = by, y1 = by + 4, w = K.curve { { 0, 1.1 }, { 0.3, 1.9 }, { 0.7, 2.1 }, { 1, 3 } }, k = 0.08, mat = function(u, t) return K.GOLD, t > 0.7 and t < 0.9 and -0.24 or 0 end }
    g.px(bx - 0.5, by + 5, "#ac7c30")
    if sw > 0 and c.tag == "walk" then g.fxp(bx + 5, by + 1, "#ffe9a0") end
  end,
}

-- Muta: cappuccio profondo color d'acqua e velo sulla bocca, fermato da un nastro. Restano gli occhi.
HEROES.muta = {
  arm = { "#2b7590", "#12324c", "#f0c8a0" },
  draw = function(g, c)
    shoes(g, c, K.NAVY)
    garment(g, c, { y0 = 11, y1 = 23, w = K.curve { { 0, 3.6 }, { 0.12, 5.6 }, { 0.5, 5.4 }, { 1, 6.6 + c.legs[5] } }, mat = function(u, t)
      -- Il velo scende a punta sul petto.
      if t < 0.2 then return K.PALE, -0.12 - 0.16 * math.max(0, sin(u * 7 + t * 5)) ^ 2 end
      if t < 0.27 then return K.COLD, -0.3 end
      -- Nastro in vita e i suoi capi.
      if (t > 0.42 and t < 0.5) or (abs(u - 0.25) < 0.14 and t > 0.5 and t < 0.74) then return K.PALE, -0.06 end
      if t > 0.92 then return K.PALE, -0.1 end
      -- Onde ricamate, come il pelo dell'acqua.
      if abs(t - 0.78 - 0.035 * sin(u * 8)) < 0.035 then return K.PALE, -0.14 end
      return K.COLD, -0.12 + folds(u, t, 6)
    end })
    arms(g, c, { ramp = K.COLD, cuff = K.PALE })
    face(g, c, { iris = "#1c4f6c", mouth = false, eyes = { s = { 6, 9 }, se = { 8, 11 }, e = { 11 } } })
    if c.dir ~= "n" and c.dir ~= "ne" then
      g.lathe { cx = 8 + c.hx + sin(c.v.yaw) * 0.9, y0 = 8 + c.hy, y1 = 11 + c.hy, w = K.curve { { 0, 5.9 }, { 1, 4.6 } }, yaw = c.v.head or c.v.yaw, k = 0.08, mat = function(u, t)
        if abs(u) > 1.4 then return nil end
        return K.PALE, t < 0.2 and 0.08 or -0.06 - 0.18 * math.max(0, sin(u * 8)) ^ 2
      end }
    end
    shell(g, c, { w = K.curve { { 0, 2.8 }, { 0.1, 4.8 }, { 0.32, 6.6 }, { 0.75, 7 }, { 1, 5.4 } }, hole = { 0.9, 0.44, 1.1 }, mat = function(u, t, e)
      if e < 0.6 then return K.PALE, 0.02 end
      if e < 1.3 then return K.COLD, -0.3 end
      return K.COLD, -0.1 - 0.14 * math.max(0, sin(u * 5 + t * 5)) ^ 2
    end })
    -- La goccia sul cappuccio.
    if #c.v.eyes > 0 then local x = ({ s = 7, se = 9, e = 12 })[c.dir] + c.hx g.px(x, 2 + c.hy, "#f6fbe6") g.px(x, 3 + c.hy, "#86cfcf") end
    if c.tag == "idle" then
      if c.i == 2 and c.dir == "s" then g.fxp(6, 6 + c.hy, "#c9f0dc") g.fxp(9, 6 + c.hy, "#c9f0dc") end
    elseif c.tag == "walk" or c.tag == "dash" then
      -- I nastri del velo dietro la testa.
      local s = c.i % 2
      g.part()
      for k = 0, c.tag == "dash" and 3 or 2 do g.px(1 - k + c.hx, 8 + c.hy + k * 0.5 + (k > 0 and s or 0), k < 2 and "#aeccc0" or "#86cfcf") end
    end
  end,
}

-- Amanuense (personaggio segreto): il copista del Canto a memoria, dritto e senza tavoletta. Saio color polvere, maniche e
-- dita d'inchiostro, sciarpa fino al naso, calamaio alla cintura e la penna d'oca infilata sopra l'orecchio.
local DUST = K.ramp({ "#16141a", "#2e2a2e", "#4c4644", "#6e665c", "#948a78", "#bab09a", "#dcd4bc" })
local SCARF = K.ramp({ "#120e14", "#2a2026", "#46343a", "#664c4c", "#8a6c62", "#b0927e" })
local INK_CLOTH = K.ramp({ "#080a16", "#10162c", "#1a2244", "#26305a", "#3a4880", "#5a6ab0", "#8a98c8" })
HEROES.amanuense = {
  arm = { "#3a4880", "#10162c", "#26305a" },
  draw = function(g, c)
    shoes(g, c, K.HAIR)
    garment(g, c, { y0 = 11, y1 = 23.4, w = K.curve { { 0, 3.4 }, { 0.12, 5.1 }, { 0.45, 4.7 }, { 1, 6 + c.legs[5] } }, mat = function(u, t)
      -- Cordone in vita e i suoi capi.
      if (t > 0.46 and t < 0.54) or (abs(u + 0.3) < 0.13 and t > 0.54 and t < 0.82) then return K.IVORY, -0.2 end
      -- Orlo macchiato d'inchiostro, a gocce diseguali.
      if t > 0.93 - 0.1 * math.max(0, sin(u * 5 + 1)) then return INK_CLOTH, -0.04 end
      if abs(u) < 0.1 and t < 0.46 then return DUST, -0.22 end
      return DUST, 0.06 + folds(u, t, 6)
    end })
    arms(g, c, { ramp = INK_CLOTH, cuff = INK_CLOTH, hand = INK_CLOTH, r = 1.8 })
    -- Calamaio alla cintura.
    if not c.away then
      local x = ({ s = 11, se = 12, e = 10 })[c.dir] + c.tx
      g.part()
      g.px(x, 17 + c.ty, "#ffcf5c") g.px(x + 1, 17 + c.ty, "#ac7c30")
      for j = 18, 19 do g.px(x, j + c.ty, "#3a4880") g.px(x + 1, j + c.ty, "#10162c") end
    end
    face(g, c, { iris = "#26305a", mouth = false, brow = "#432620" })
    if #c.v.eyes > 0 then for _, ex in ipairs(c.v.eyes) do g.px(ex + c.hx, 8 + c.hy, "#b07a68") end end
    -- Capelli corti e arruffati.
    shell(g, c, { y1 = 9, w = K.curve { { 0, 3.4 }, { 0.14, 5.4 }, { 0.42, 6.5 }, { 0.8, 6.2 }, { 1, 5 } }, hole = { 1.06, 0.4, 1.6 }, mat = function(u, t, e)
      if e < 0.5 then return K.HAIR, -0.06 end
      return K.HAIR, 0.1 - 0.24 * math.max(0, sin(u * 7 + t * 6)) ^ 2
    end })
    for _, p in ipairs(({ s = { { 4, 0 }, { 10, -1 }, { 13, 2 } }, se = { { 5, 0 }, { 11, -1 }, { 2, 3 } }, e = { { 5, -1 }, { 9, -1 }, { 1, 4 } }, ne = { { 5, -1 }, { 11, 0 } }, n = { { 4, 0 }, { 9, -1 }, { 13, 2 } } })[c.dir]) do g.set(p[1] + c.hx, p[2] + c.hy, K.HAIR, 0.5) end
    -- Sciarpa: copre naso e bocca, un capo scende sulla schiena.
    g.lathe { cx = 8 + c.hx * 0.7 + sin(c.v.yaw) * 0.6, y0 = 8.6 + c.hy, y1 = 12.4 + c.ty, w = K.curve { { 0, 5.4 }, { 0.5, 6 }, { 1, 5.2 } }, yaw = c.v.yaw, k = 0.06, mat = function(u, t)
      return SCARF, 0.12 - 0.22 * math.max(0, sin(t * 7 + u * 1.5)) ^ 2
    end }
    if c.dir ~= "s" and c.dir ~= "se" then
      local x = ({ e = 3, ne = 5, n = 9 })[c.dir] + c.tx
      local w = c.tag == "dash" and -3 or c.sway
      g.limb { x0 = x, y0 = 12 + c.ty, x1 = x + w, y1 = 17 + c.ty, r0 = 1.5, r1 = 1.2, ramp = SCARF, k = 0.06 }
    end
    -- La penna sopra l'orecchio: punta avanti, piuma che sale all'indietro.
    local q = ({ s = { 2, 5, -1, -1 }, se = { 4, 5, -1, -1 }, e = { 7, 5, -1, -1 }, ne = { 12, 4, 1, -1 }, n = { 13, 5, 1, -1 } })[c.dir]
    g.part()
    for i = 0, 6 do
      local x, y = q[1] + q[3] * floor(i * 0.55) + c.hx, q[2] + q[4] * i + c.hy
      g.px(x, y, i < 2 and "#c8b890" or "#fff6e0")
      if i >= 2 and i <= 5 then g.px(x + q[3], y, i % 2 == 0 and "#dcd4bc" or "#f1e6c0") end
    end
    if c.tag == "idle" and c.i == 2 and not c.away then g.fxp(17, 22, "#26305a") g.fxp(17, 23, "#3a4880") end
  end,
}

-- ─── Composizione ───────────────────────────────────────────────────────

local function frame(hero, i, f, dir, swap)
  local g = K.canvas(FW, FH, { ox = OX, oy = OY })
  local legs = (dir == "e" and LEGS_E[f.legs]) or LEGS[f.legs]
  local tag = f.tag:gsub("^play_", "")
  local n = i
  if f.tag:sub(1, 5) == "play_" then n = i - 61 end
  if tag == "walk" then n = (n - 4) % 6 elseif tag == "dash" then n = n - 10 end
  local step, sway = 0, 0
  if tag == "walk" then step = ({ 0, 1, 1, 0, -1, -1 })[n + 1] sway = dir == "e" and -0.9 or ({ -0.3, -0.8, -0.8, 0.3, 0.8, 0.8 })[n + 1]
  elseif tag == "dash" then sway = -3
  elseif tag == "idle" then sway = ({ 0, 0.25, 0.4, 0.2 })[n % 4 + 1]
  else sway = f.sway or -(f.hx or 0) * 0.6 end
  local c = { f = f, i = n, tag = tag, dir = dir, v = VIEW[dir], hx = f.hx or 0, hy = f.hy, tx = f.tx or 0, ty = f.ty, legs = legs,
    step = step, sway = sway, away = dir == "n" or dir == "ne", swap = swap }
  hero.draw(g, c)
  if c.dive_arms then
    c.over = true
    arms(g, c, c.dive_arms)
  end
  -- Scatto: righe di velocità dietro il corpo (non in verticale: sarebbero di lato).
  if tag == "dash" and dir ~= "s" and dir ~= "n" then
    local k = i % 2
    for _, r in ipairs { { 14, -3 }, { 18, -2 }, { 22, -3 } } do for x = r[2], r[2] + 2 - k do if not g.has(x, r[1]) then g.fxp(x, r[1], "#c9f0dc80") end end end
  end
  return g.image()
end

local ONLY = app.params.only
local report = {}
for _, id in ipairs({ "corifea", "solista", "gemella", "organista", "campanaro", "muta", "amanuense" }) do
  local hero = HEROES[id]
  if not ONLY or ONLY == id then
  local spr = Sprite(FW, FH, ColorMode.RGB)
  local rows = {}
  for _, dir in ipairs(SCH.DIRS) do rows[#rows + 1] = { dir, false } end
  if hero.twin then for _, dir in ipairs(SCH.DIRS) do rows[#rows + 1] = { dir, true } end end
  local strip = Image(FW * #SCHEDULE, FH * #rows, ColorMode.RGB)
  app.transaction(function()
    for i, f in ipairs(SCHEDULE) do
      if i > 1 then spr:newEmptyFrame() end
      for r, row in ipairs(rows) do
        if i == 1 and r > 1 then spr:newLayer() end
        local img = frame(hero, i - 1, f, row[1], row[2])
        spr:newCel(spr.layers[r], spr.frames[i], img, Point(0, 0))
        strip:drawImage(img, Point((i - 1) * FW, (r - 1) * FH))
      end
      spr.frames[i].duration = f.ms / 1000
    end
    for r, row in ipairs(rows) do
      spr.layers[r].name = row[1] .. (row[2] and " (specchiata)" or "")
      spr.layers[r].isVisible = r == 1
    end
    local first = 1
    for i = 2, #SCHEDULE + 1 do
      if i > #SCHEDULE or SCHEDULE[i].tag ~= SCHEDULE[first].tag then
        spr:newTag(first, i - 1).name = SCHEDULE[first].tag
        first = i
      end
    end
  end)
  spr:saveAs(ROOT .. "art/aseprite/hero_" .. id .. ".aseprite")
  strip:saveAs(ROOT .. "godot/assets/anim/hero_" .. id .. ".png")
  spr:close()
  end
  report[#report + 1] = id
end

-- Indice per Godot: tag → primo fotogramma e durate; per le braccia disegnate dal gioco, lo spostamento del busto a ogni
-- fotogramma, i colori di manica e mano e `lift`, di quanto le armi vanno alzate rispetto al vecchio sprite alto 19.
local tags, first = {}, 1
for i = 2, #SCHEDULE + 1 do
  if i > #SCHEDULE or SCHEDULE[i].tag ~= SCHEDULE[first].tag then
    local ms = {}
    for k = first, i - 1 do ms[#ms + 1] = tostring(SCHEDULE[k].ms) end
    tags[#tags + 1] = string.format('"%s":{"from":%d,"ms":[%s]}', SCHEDULE[first].tag, first - 1, table.concat(ms, ","))
    first = i
  end
end
local offs, heads, armc, twins = {}, {}, {}, {}
for _, f in ipairs(SCHEDULE) do
  offs[#offs + 1] = string.format("[%d,%d]", f.tx or 0, f.ty)
  heads[#heads + 1] = string.format("[%d,%d]", f.hx or 0, f.hy)
end
for _, id in ipairs(report) do
  if HEROES[id].twin then twins[#twins + 1] = '"' .. id .. '"' end
  armc[#armc + 1] = string.format('"%s":["%s"]', id, table.concat(HEROES[id].arm, '","'))
end
-- La Prima Voce (foglio di prima_voce.lua): le maniche della Corifea coi suoi colori più pieni.
armc[#armc + 1] = '"prima_voce":["#396bc7","#1a2f6b","#ffdca7"]'
local fh = io.open(ROOT .. "godot/assets/anim/heroes.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"lift":%d,"tags":{%s},"dirs":%d,"twins":[%s],"head":[%s],"torso":[%s],"arm":{%s}}\n', FW, FH, H - 20,
  table.concat(tags, ","), #SCH.DIRS, table.concat(twins, ","), table.concat(heads, ","), table.concat(offs, ","), table.concat(armc, ",")))
fh:close()
print(table.concat(report, ","))
