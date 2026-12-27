-- L'Acquasantiera rifatta (docs/plan/boss-redesign.md, sezione 5), generata in Aseprite headless:
--   aseprite.exe -b --script art/aseprite/acquasantiera.lua
-- Disegno a 64×64 in celle 80×72, resa della schermata iniziale (lume_kit.lua) come organaro.lua.
-- Tre forme: 1 angelo di marmo intero nel fonte, 2 crepato con un'ala sola, 3 figura velata d'acqua con l'aureola.
-- Per forma: idle, cast_/act_ per gesto (asperge, versa, immerge, alza), spent. Poi trans1, trans2, death.
-- Esce: art/aseprite/bosses/acquasantiera_gd.aseprite (tag per animazione),
--       godot/assets/anim/boss2_acquasantiera.png + .json (righe e durate),
--       godot/assets/anim/acquasantiera_font.png (fonte 96×40: pieno / traboccante / vuoto e crepato),
--       godot/assets/anim/acquasantiera_fx.png (proiettili 8×8: benedetta, spruzzo; schizzo 16×16 in 5 f;
--       pozza 32×14 in 3 f).

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local FW, FH = 80, 72
local OX, OY = 8, 8
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min = math.sin, math.cos, math.abs, math.floor, math.max, math.min
local hash, curve = K.hash, K.curve
-- Colore di Aseprite, per gli effetti fatti sull'immagine finita.
local function hex(s) local c = K.col(s) return Color { r = c[1], g = c[2], b = c[3], a = c[4] } end
local OUTLINE = hex(K.INK)

local MARBLE2, VEIN = "#b4bcd0", "#565c84"        -- schegge di marmo che cadono
local GOLD2 = "#ffe9a0"
local WATER, WATER2, FOAM = "#2b7590", "#86cfcf", "#f6fbe6"
local INK = K.INK

local function canvas(W, H, ox, oy) return F.flat(K.canvas(W or FW, H or FH, { ox = ox or OX, oy = oy or OY, amp = 0.62 })) end

local CX = 32

-- Ala: arco in alto, penne remiganti che scendono verso la punta. side -1 sinistra, 1 destra; spread 0..1 (alzata).
local function wing(g, side, form, f, spread, broken)
  local sx, lift = CX + side * 7, floor(spread * 6)
  local last = broken and 0.4 or 1
  local dk = (form == 2 and -0.12 or 0) + (side > 0 and -0.05 or 0.03)
  local function arc(u) return sx + side * 21 * u, 18 - lift - sin(u * 2.6) * 9 end
  local function vein(s, q) return K.MARBLE, (abs(q) < 0.2 and 0.12 or 0) - (s > 0.8 and 0.1 or 0) + (hash(floor(s * 9), side) > 0.86 and -0.1 or 0) end
  -- Remiganti, poi due file di copritrici: ogni penna è una parte, così i bordi si leggono.
  for k = 9, 0, -1 do local u = k / 9 if u <= last then
    local x, y = arc(u)
    g.limb { x0 = x, y0 = y + 5, x1 = x + side * (0.5 + u * 1.5), y1 = 27 + u * 22 - lift - (broken and u * 26 or 0), r0 = 2.3, r1 = 1.5, k = dk - 0.06, mat = vein }
  end end
  for k = 8, 0, -1 do local u = k / 8 if u <= last then
    local x, y = arc(u)
    g.limb { x0 = x, y0 = y + 3, x1 = x + side * u, y1 = y + 11 + u * 4, r0 = 2.2, r1 = 1.7, k = dk + 0.04, mat = vein }
  end end
  for k = 7, 0, -1 do local u = k / 7 if u <= last then
    local x, y = arc(u)
    g.limb { x0 = x, y0 = y + 1, x1 = x + side * u, y1 = y + 5, r0 = 2.2, r1 = 1.8, k = dk + 0.12, mat = vein }
  end end
  g.part()
  local px, py = arc(0)
  for k = 1, 10 do local u = k / 10 if u <= last then
    local x, y = arc(u)
    g.limb { x0 = px, y0 = py, x1 = x, y1 = y, r = 2.2, ramp = K.MARBLE, k = dk + 0.14, same = true }
    px, py = x, y
  end end
  if broken then for j = 0, 5 do g.px(px + side * (j % 2) + side, py - 2 + j * 2, INK) g.px(px + side * (1 - j % 2), py - 1 + j * 2, "#30345a") end
  elseif form == 1 and side == -1 then for _, m in ipairs { { -12, -9 }, { -13, -8 }, { -11, -8 }, { -15, 8 }, { -14, 9 } } do g.px(sx + m[1], 26 + m[2] - lift, "#569c7e", true) end end
end

local function halo(g, cx, cy, glow, form)
  for a = 0, 39 do
    local q = a / 40 * 2 * math.pi
    local x, y = cx + 0.5 + cos(q) * 8.6, cy + sin(q) * 2.4
    local front = sin(q) > 0
    if form == 3 then g.fxp(x, y, a % 5 == 0 and "#ffffff" or "#ffe9a0") g.fxp(x, y - 1, "#ffcf5c80")
    else g.px(x, y, front and "#ffe9a0" or "#ac7c30") g.px(x, y + 1, front and "#dba441" or "#7a5228") end
  end
  if form ~= 3 then for k = -1, 1 do g.px(cx + k * 5, cy + 2 - abs(k), "#a02c3c") end end
  if form == 3 or glow then g.haze(cx, cy, 14, 6, "#ffcf5c60", 0.9) end
  if glow then for s = 0, 7 do
    local a = s * 0.785 + glow
    g.fxline(cx + cos(a) * 10, cy - 1 + sin(a) * 4, cx + cos(a) * 14, cy - 1 + sin(a) * 6.4, s % 2 == 0 and "#fffbe0" or "#ffcf5c")
  end end
end

local function head(g, cx, cy, form, bow)
  cy = cy + (bow or 0)
  if form == 3 then
    -- Velo d'acqua: cappuccio che scende sulle spalle, viso appena accennato.
    g.lathe { cx = cx + 0.5, y0 = cy - 9, y1 = cy + 12, w = curve { { 0, 2.4 }, { 0.2, 6.4 }, { 0.45, 7.8 }, { 1, 10.4 } }, mat = function(u, t) return K.COLD, 0.14 - 0.22 * max(0, sin(u * 7 + t * 4)) ^ 2 end }
    g.ball { cx = cx + 0.5, cy = cy + 1, rx = 5, ry = 6.4, k = 0.06, mat = function(u, v)
      if abs(v + 0.05) < 0.2 and abs(abs(u) - 0.5) < 0.3 then return K.COLD, -0.4 end
      return K.COLD, v > 0.5 and 0 or 0.16
    end }
    for _, d in ipairs { -3, 2 } do g.px(cx + d, cy + 1, "#fffbe0") g.px(cx + d + 1, cy + 1, "#fffbe0") g.px(cx + d + (d < 0 and 1 or 0), cy + 2, "#4aa3b4") g.haze(cx + d + 0.5, cy + 1, 3, 2, "#f6fbe680", 0.8) end
    g.px(cx, cy + 5, "#1c4f6c") g.px(cx + 1, cy + 5, "#1c4f6c") g.px(cx - 4, cy - 6, "#f6fbe6") g.px(cx - 5, cy - 5, "#f6fbe6")
    return
  end
  local dk = form == 2 and -0.1 or 0
  -- Riccioli scolpiti, poi il viso liscio.
  g.ball { cx = cx + 0.5, cy = cy, rx = 8, ry = 8, ramp = K.MARBLE, k = dk - 0.24 }
  for _, d in ipairs { { -8, 3 }, { 8.6, 3 }, { -8.4, -1 }, { 9, -1 }, { -7, -5 }, { 7.6, -5 }, { -3.6, -7.6 }, { 4.4, -7.6 }, { 0.4, -8.4 } } do
    g.ball { cx = cx + d[1], cy = cy + d[2], rx = 2.7, ramp = K.MARBLE, k = dk - 0.06 } g.px(cx + d[1] - 0.5, cy + d[2] - 0.5, "#565c84")
  end
  F.head(g, { x = cx + 0.5, y = cy + 1, r = 5.4, ry = 6.6, yaw = 0.05, ramp = K.MARBLE, k = dk + 0.34, eyes = "none", sunk = 0.08 })
  -- Occhi chiusi, naso dritto, bocca serena.
  g.line(cx - 4, cy, cx - 2, cy, "#30345a") g.line(cx + 2, cy, cx + 4, cy, "#30345a") g.px(cx - 4, cy - 2, "#868eae") g.px(cx - 3, cy - 3, "#868eae") g.px(cx + 3, cy - 3, "#868eae") g.px(cx + 4, cy - 2, "#868eae")
  g.line(cx, cy - 1, cx, cy + 2, "#f8faf0") g.px(cx + 1, cy + 2, "#868eae")
  g.line(cx - 1, cy + 5, cx + 1, cy + 5, "#565c84") g.px(cx, cy + 6, "#868eae")
  if form == 2 then
    for _, l in ipairs { { 2, -8, 4, -4 }, { 4, -4, 3, 0 }, { 3, 0, 5, 4 } } do g.line(cx + l[1], cy + l[2], cx + l[3], cy + l[4], INK) end
    g.px(cx - 5, cy + 4, "#569c7e") g.px(cx - 4, cy + 5, "#30705e")
    for j = 1, 5 do g.fxp(cx - 3, cy + j, j % 2 == 0 and "#c9f0dc" or "#4aa3b4") if j < 4 then g.fxp(cx + 2, cy + j, "#86cfcf") end end
  end
end

-- Veste a pieghe fino ai piedi. form 3: acqua che scorre.
local function robe(g, cx, top, form, f, dy)
  local bottom = 60
  if form == 3 then
    g.lathe { cx = cx + 0.5, y0 = top, y1 = bottom, w = curve { { 0, 7 }, { 0.12, 9.4 }, { 0.4, 8 }, { 0.8, 12 }, { 1, 16 } }, mat = function(u, t, x, y)
      if t > 0.86 and hash(floor((u + 4) * 4 + f), 1) < (t - 0.86) * 4 then return nil end
      local run = (y - f * (2 + floor((u + 4) * 5) % 3) + floor((u + 4) * 5) * 7) % 13
      local v = -0.06 + 0.16 * sin(u * 8 + t * 3)
      if floor((u + 4) * 5) % 2 == 0 and run < 4 then v = v + 0.5 - run * 0.1 end
      return K.COLD, v
    end }
    return
  end
  local dk = form == 2 and -0.1 or 0
  g.lathe { cx = cx + 0.5, y0 = top, y1 = bottom, w = curve { { 0, 6 }, { 0.1, 9 }, { 0.28, 7.6 }, { 0.7, 11.4 }, { 1, 14.4 } }, k = dk, mat = function(u, t)
    if t > 0.24 and t < 0.3 then return K.GOLD, form == 2 and -0.2 or 0.04 end
    if t > 0.93 and t < 0.97 then return K.GOLD, form == 2 and -0.24 or -0.06 end
    -- Scollo a perle e pieghe profonde che si aprono in basso.
    if t < 0.09 and abs(u) < 0.9 then return K.GOLD, floor((u + 4) * 8) % 2 == 0 and 0.2 or -0.2 end
    local fold = t < 0.24 and 0.12 * sin(u * 6 + (u > 0 and -1 or 1) * t * 22) or -0.36 * max(0, sin(u * 6.5 + 0.6 * sin(t * 5))) ^ 2
    if t > 0.66 and hash(floor(u * 6), floor(t * 14)) > (form == 2 and 0.76 or 0.92) then return K.VERD, 0 end
    return K.MARBLE, 0.08 + fold
  end }
  if form == 1 then g.line(cx - 4, top + 14, cx - 6, top + 20, "#868eae") g.line(cx - 6, top + 20, cx - 5, top + 25, "#868eae")
  else
    for _, l in ipairs { { -3, 2, 1, 8 }, { 1, 8, -1, 14 }, { -1, 14, 4, 21 }, { 4, 21, 1, 28 }, { 8, 18, 6, 24 }, { 6, 24, 11, 31 }, { -8, 20, -5, 26 } } do
      g.line(cx + l[1], top + l[2], cx + l[3], top + l[4], INK) g.px(cx + l[1] + 1, top + l[2] + 1, "#f8faf0")
    end
    for s = 0, 3 do F.drip(g, cx - 9 + s * 6, 46 + (f * 2 + s * 5) % 13) end
  end
end

-- Acqua ai piedi: il fonte (forma 1), una pozza (2), la figura che nasce dall'acqua (3).
local function feetWater(g, form, f)
  g.pool(CX + 0.5, 60.6, 19, 3.6, f, 240)
  for k = 0, 8 do local a = f * 0.5 + k * 0.7 g.fxp(CX + cos(a) * 18, 60 + sin(a) * 3.2, k % 2 == 0 and FOAM or "#c9f0dc") end
end

local function arm(g, sx, sy, hx, hy, form)
  local s = sx < CX and -1 or 1
  local rmp = form == 3 and K.COLD or K.MARBLE
  local dk = (form == 2 and -0.08 or 0.04) + (s > 0 and -0.05 or 0.04)
  F.arm(g, { x0 = sx, y0 = sy + 1, x1 = hx, y1 = hy, r = 2.7, r1 = 3, ramp = rmp, cuff = form ~= 3 and K.GOLD or nil, hand = rmp, hr = 2, bend = s * 2, bendy = 1.5, k = dk })
end

-- Conchiglia a ventaglio, piena d'acqua, cerniera in basso. tilt: 0..1 inclinata verso chi guarda.
local function shell(g, x, y, form, f, tilt, empty)
  tilt = tilt or 0
  g.part()
  for j = -4, 7 do for i = -10, 10 do
    local X, Y = i + 0.5, (5 - j) / (0.75 - tilt * 0.2)
    local r, a = math.sqrt(X * X + Y * Y), math.atan(X, Y)
    local edge = 9 + 0.7 * cos(a * 11)
    if r < edge and abs(a) < 1.45 then
      if r > edge - 1.6 then g.set(x + i, y + j, K.GOLD, 0.66 - a * 0.2)
      else g.set(x + i, y + j, K.MARBLE, 0.56 + 0.3 * cos(a * 11) - a * 0.16 - (r < 3 and 0.2 or 0) - (form == 2 and 0.1 or 0)) end
    end
  end end
  g.ball { cx = x + 0.5, cy = y + 5.6, rx = 2.4, ry = 1.8, ramp = K.GOLD }
  if not empty then
    local yy = y - 1 + floor(tilt * 2)
    g.pool(x + 0.5, yy + 0.4, 6.6, 1.9, f, 255)
    g.fxp(x - 2 + f % 4, yy, "#ffffff")
  end
end

-- Aspersorio: manico d'argento tornito e sfera traforata. ang: direzione dalla mano.
local function aspergillum(g, hx, hy, ang, f, wet)
  local c, s = cos(ang), sin(ang)
  F.rod(g, hx - c * 4, hy - s * 4, hx + c * 13, hy + s * 13, 1.3, K.MARBLE, 0.12)
  g.ball { cx = hx - c * 4.6, cy = hy - s * 4.6, rx = 1.7, ramp = K.GOLD }
  local bx, by = hx + c * 15, hy + s * 15
  g.ball { cx = bx, cy = by, rx = 3.6, ramp = K.MARBLE, k = 0.14 }
  for _, d in ipairs { { -1.5, -1 }, { 1, 0 }, { -1, 1.5 }, { 1.4, 2 }, { 0, -2.4 } } do g.px(bx + d[1] - 0.5, by + d[2] - 0.5, "#181a34", true) end
  if wet then for k = 0, 3 do F.drip(g, bx + k - 1.5, by + 5 + (f + k * 2) % 5) end end
  return bx, by
end

-- ─── Pose ───────────────────────────────────────────────────────────────

-- pose: idle | cast | act | spent; gesture: asperge | versa | immerge | alza; k: 0..1 nel tempo della posa.
local function angel(g, form, pose, gesture, f, k, opt)
  opt = opt or {}
  local dy = opt.dy or 0
  if form == 3 then dy = dy + math.floor(math.sin(f * 0.8) * 1.5 + 0.5) end
  local bow = 0
  if pose == "spent" then dy = dy + 3; bow = 2 end
  if gesture == "immerge" and pose == "cast" then dy = dy + math.floor(k * 4); bow = 2 end
  local spread = (gesture == "alza" and pose ~= "idle") and 1 or ((pose == "idle") and ((f % 8 < 4) and 0.2 or 0) or 0)

  -- Mani e oggetti.
  local lh, rh = { CX - 11, 38 + dy - (f % 2) }, { CX + 11, 38 + dy - ((f + 1) % 2) }
  local sh = { lh[1], lh[2] - 4 }                   -- conchiglia
  local tilt = 0
  local asp = -1.15 + math.sin(f * 0.8) * 0.15      -- aspersorio
  local wet = false
  if pose == "spent" then
    lh = { CX - 12, 48 + dy }; rh = { CX + 12, 48 + dy }; sh = { CX - 12, 46 + dy }; asp = 1.25
  elseif gesture == "asperge" then
    if pose == "cast" then rh = { CX + 13, 34 + dy - math.floor(k * 8) }; asp = -1.6
    else
      local sw = { -2.6, -0.5, 0.9, -1.6 }
      asp = sw[(f % 4) + 1]; rh = { CX + 12, 30 + dy }; wet = true
    end
  elseif gesture == "versa" then
    local c = pose == "cast" and k or 1
    lh = { CX - 11 + math.floor(c * 6), 38 + dy - math.floor(c * 4) }
    rh = { CX + 11 - math.floor(c * 6), 38 + dy - math.floor(c * 4) }
    sh = { CX, 30 + dy - math.floor(c * 2) }; tilt = c; asp = 1.0
  elseif gesture == "immerge" then
    if pose == "cast" then
      lh = { CX - 8, 46 + dy + math.floor(k * 4) }; rh = { CX + 8, 46 + dy + math.floor(k * 4) }
      sh = { CX, 50 + dy + math.floor(k * 4) }; asp = 1.1
    else
      local up = math.min(1, f / 2)
      lh = { CX - 8, 40 + dy - math.floor(up * 12) }; rh = { CX + 8, 40 + dy - math.floor(up * 12) }
      sh = { CX, 33 + dy - math.floor(up * 12) }; asp = 1.1
    end
  elseif gesture == "alza" then
    local c = pose == "cast" and k or 1
    lh = { CX - 13, 36 + dy - math.floor(c * 20) }; rh = { CX + 13, 36 + dy - math.floor(c * 20) }
    sh = { lh[1], lh[2] - 4 }; asp = -1.9
  end
  if form == 3 and gesture == "versa" then
    lh = { CX - 6, 34 + dy }; rh = { CX + 6, 34 + dy }
  end

  if form ~= 3 then
    wing(g, -1, form, f, spread, false)
    wing(g, 1, form, f, spread, form == 2)
  else
    -- Ali d'acqua: getti che salgono dietro la figura e ricadono.
    for side = -1, 1, 2 do for i = 6, 0, -1 do
      local u = i / 6
      local tx, ty = CX + side * (10 + u * 15), 14 + dy + u * 5 - sin(f * 0.6 + i) * 2
      g.limb { x0 = CX + side * 5, y0 = 32 + dy + u * 6, x1 = tx, y1 = ty + 3, r0 = 2.4, r1 = 1.8, k = -0.12, mat = function(q) return K.COLD, ((floor(q * 9 - f) % 4) == 0) and 0.36 or 0 end }
      g.limb { x0 = tx, y0 = ty + 3, x1 = tx + side * (2 + u), y1 = ty + 14 + u * 9 + (f + i) % 3, r0 = 1.8, r1 = 0.8, k = -0.1, same = true, mat = function(q) return K.COLD, ((floor(q * 7 - f) % 3) == 0) and 0.4 or 0 end }
      F.drip(g, tx + side * 3, ty + 17 + u * 9 + (f * 2 + i) % 5)
    end end
  end
  feetWater(g, form, f)
  robe(g, CX, 23 + dy, form, f, dy)
  head(g, CX, 15 + dy, form, bow)
  local glow = (gesture == "alza" and pose == "act") and f * 0.7 or nil
  local hy = 5 + dy + bow
  if form == 3 then hy = hy - 3 - math.floor(math.sin(f * 0.5) + 0.5) end
  halo(g, CX, hy, glow, form)
  if form ~= 3 and not opt.noProps then
    arm(g, CX + 8, 25 + dy, rh[1], rh[2], form)
    local bx, by = aspergillum(g, rh[1], rh[2], asp, f, wet)
    arm(g, CX - 8, 25 + dy, lh[1], lh[2], form)
    if gesture == "versa" or gesture == "immerge" then arm(g, CX + 8, 25 + dy, rh[1], rh[2], form) end
    shell(g, sh[1], sh[2], form, f, tilt, opt.emptyShell)
    -- Effetti del gesto.
    if wet and pose == "act" then
      for s = 0, 6 do
        local a = asp + (s - 3) * 0.18
        local r = 4 + (s * 3 + f * 4) % 12
        g.fxp(bx + math.cos(a) * r, by + math.sin(a) * r, s % 2 == 0 and FOAM or WATER2)
      end
    end
    if gesture == "versa" and pose == "act" then
      for s = 0, 10 do
        local x = sh[1] - 5 + s
        local len = 4 + (s * 7 + f * 3) % 10
        for yy = 0, len, 2 do g.fxp(x + math.floor((s - 5) * yy / 12), sh[2] + 3 + yy, (yy + s) % 4 == 0 and FOAM or WATER2) end
      end
    end
  else
    arm(g, CX + 8, 25 + dy, rh[1], rh[2], form)
    arm(g, CX - 8, 25 + dy, lh[1], lh[2], form)
    if gesture == "versa" and pose == "act" then
      for s = 0, 5 do g.fxp(CX - 14 - s * 2, 30 + dy + (s * 3 + f) % 12, FOAM); g.fxp(CX + 14 + s * 2, 30 + dy + (s * 5 + f) % 12, FOAM) end
    end
  end
  if gesture == "immerge" and pose == "act" then
    local r = 8 + f * 5
    for s = 0, 23 do
      local a = s / 24 * math.pi * 2
      g.fxp(CX + math.cos(a) * r, 61 + math.sin(a) * r * 0.3, s % 3 == 0 and FOAM or WATER2)
    end
  end
  if gesture == "alza" and pose == "act" then
    for s = 0, 5 do g.fxp(CX - 15 + s * 6, 10 + dy - ((f * 3 + s * 4) % 12), s % 2 == 0 and GOLD2 or FOAM) end
  end
  if pose == "spent" then
    for s = 0, 2 do g.fxp(CX - 6 + s * 6, 40 + dy + ((f * 2 + s * 3) % 10), WATER2) end
  end
end

-- ─── Effetti sull'immagine intera ───────────────────────────────────────

local CLEAR = Color { r = 0, g = 0, b = 0, a = 0 }

-- Cancella le righe sotto `wl` (immersione) o sopra `wl` (above = true: rivela dal basso).
local function cut(img, wl, above, f)
  for y = 0, FH - 1 do
    if (above and y < wl) or ((not above) and y >= wl) then
      for x = 0, FW - 1 do img:drawPixel(x, y, CLEAR) end
    end
  end
  if wl >= 0 and wl < FH then
    for x = 14, FW - 15 do
      if (x + f) % 3 ~= 0 then img:drawPixel(x, wl, (x + f) % 4 == 0 and hex(FOAM) or hex(WATER2)) end
    end
  end
  return img
end

-- Si sbriciola: i pixel sotto `wl` cadono come schegge di marmo o gocce.
local function crumble(img, wl, f, water)
  local out = Image(FW, FH, ColorMode.RGB)
  for y = 0, FH - 1 do for x = 0, FW - 1 do
    local c = img:getPixel(x, y)
    if app.pixelColor.rgbaA(c) > 0 then
      if y < wl then out:drawPixel(x, y, c)
      elseif hash(x, y) < 0.14 then
        local ny = y + f * 2 + math.floor(hash(y, x) * 5)
        if ny < FH then out:drawPixel(x, ny, water and (hash(x, f) < 0.5 and hex(FOAM) or hex(WATER2)) or (hash(x, f) < 0.5 and hex(MARBLE2) or hex(VEIN))) end
      end
    end
  end end
  return out
end

-- Sovrappone b sopra a (pixel non trasparenti).
local function over(a, b)
  for y = 0, FH - 1 do for x = 0, FW - 1 do
    local c = b:getPixel(x, y)
    if app.pixelColor.rgbaA(c) > 0 then a:drawPixel(x, y, c) end
  end end
  return a
end

-- ─── Animazioni ─────────────────────────────────────────────────────────

local ANIMS = {}
local function add(name, ms, list) ANIMS[#ANIMS + 1] = { name = name, ms = ms, frames = list } end

local function poseFrames(form, pose, gesture, n, opt)
  local list = {}
  for i = 0, n - 1 do
    local g = canvas()
    angel(g, form, pose, gesture, i, n > 1 and i / (n - 1) or 1, opt)
    list[#list + 1] = g.image()
  end
  return list
end

for form = 1, 3 do
  add("f" .. form .. "_idle", 130, poseFrames(form, "idle", nil, 8))
  for _, gs in ipairs({ "asperge", "versa", "immerge", "alza" }) do
    add("f" .. form .. "_cast_" .. gs, 80, poseFrames(form, "cast", gs, 6))
    add("f" .. form .. "_act_" .. gs, 70, poseFrames(form, "act", gs, 4))
  end
  add("f" .. form .. "_spent", 140, poseFrames(form, "spent", nil, 6))
end

-- trans1: trema e si crepa, l'ala destra si stacca e cade nell'acqua, poi resta in piedi con un'ala sola.
do
  local list = {}
  for i = 0, 15 do
    local g = canvas()
    if i < 6 then
      angel(g, 1, "idle", nil, i, 1, { dy = (i % 2) })
      local img = g.image()
      -- Crepe che si allungano.
      for s = 0, i * 3 do img:drawPixel(OX + CX - 2 + (s % 3) - s // 6, OY + 26 + s, OUTLINE) end
      list[#list + 1] = img
    elseif i < 11 then
      angel(g, 2, "immerge", nil, i, 1)
      -- L'ala staccata che cade e si inclina.
      local fall, rot = (i - 6) * 7, (i - 6) * 0.22
      for row = 2, 0, -1 do for j = 6, 0, -1 do
        local x, y = CX + 9 + j * 3, 14 + fall + j * 3 * rot + row * 2
        g.limb { x0 = x, y0 = y, x1 = x + 1 - rot * 4, y1 = y + 5 + row * 5, r0 = 2.2, r1 = 1.5, ramp = K.MARBLE, k = -0.1 - row * 0.05 }
      end end
      if i >= 9 then
        for s = 0, 9 do g.fxp(CX + 14 + math.cos(s) * (s + 4), 58 - (s * 3 + i) % 8, FOAM) end
      end
      list[#list + 1] = g.image()
    else
      angel(g, 2, "idle", nil, i, 1)
      for s = 0, 7 do g.fxp(CX - 20 + s * 6, 62 + (s + i) % 3, FOAM) end
      list[#list + 1] = g.image()
    end
  end
  add("trans1", 90, list)
end

-- trans2: il marmo si sbriciola dall'alto, l'acqua della conchiglia si alza in piedi (rivelata dal basso),
-- l'aureola le si posa sopra.
do
  local list = {}
  for i = 0, 13 do
    local img
    if i < 6 then
      local g = canvas()
      angel(g, 2, "spent", nil, i, 1)
      img = crumble(g.image(), FH - i * 12, i, false)
    else
      local g = canvas()
      angel(g, 3, "idle", nil, i, 1)
      local w = canvas()
      feetWater(w, 3, i)
      img = over(cut(g.image(), FH - (i - 5) * 9, true, i), w.image())
    end
    list[#list + 1] = img
  end
  add("trans2", 120, list)
end

-- death: si accascia e si scioglie in acqua; l'aureola cade e si spegne.
do
  local list = {}
  for i = 0, 15 do
    local g = canvas()
    if i < 4 then
      angel(g, 3, "act", "immerge", i, 1)
      list[#list + 1] = g.image()
    else
      angel(g, 3, "spent", nil, i, 1, { dy = math.floor((i - 4) * 1.2) })
      local img = crumble(g.image(), FH - (i - 4) * 6, i - 4, true)
      local w = canvas()
      feetWater(w, 3, i)
      list[#list + 1] = over(img, w.image())
    end
  end
  add("death", 110, list)
end

-- ─── Fonte 96×40 ────────────────────────────────────────────────────────
-- Righe: pieno (fase 1), traboccante (2), vuoto e crepato (3).
local TW, TH = 96, 40
local function fontImage(state)
  local g = canvas(TW, TH, 0, 0)
  local cx, cy = 48, 15
  g.lathe { cx = cx, y0 = cy + 1, y1 = cy + 21, w = curve { { 0, 45 }, { 0.2, 44 }, { 0.28, 41 }, { 0.8, 38 }, { 1, 41 } }, k = 0.02, mat = function(u, t, x)
    if t < 0.24 then return K.MARBLE, floor((x - cx) / 2) % 2 == 0 and 0.16 or 0 end
    if t < 0.32 or t > 0.9 then return K.GOLD, floor(x / 2) % 2 == 0 and 0.12 or -0.12 end
    -- Archetti con colonnine; in ogni nicchia un'onda d'oro.
    local a = ((u + 4) * 3.6) % 1
    local top = 0.4 + 0.2 * (abs(a - 0.5) * 2) ^ 2
    if a < 0.12 or a > 0.88 then return K.MARBLE, 0.16 end
    if t > top then
      if t < top + 0.07 then return K.MARBLE, -0.34 end
      if abs(t - 0.74 - 0.05 * sin(a * 12)) < 0.035 then return K.GOLD, 0 end
      if state >= 2 and hash(floor(u * 12), floor(t * 9)) > 0.72 then return K.VERD, -0.1 end
      return K.NAVY, -0.02
    end
    return K.MARBLE, state >= 2 and hash(floor(u * 14), floor(t * 12)) > 0.8 and -0.2 or 0.06
  end }
  -- Bordo e interno.
  local function disc(rx, ry, yy, fn)
    g.part()
    for y = floor(yy - ry), math.ceil(yy + ry) do for x = floor(cx - rx), math.ceil(cx + rx) do
      local a, b2 = (x + 0.5 - cx) / rx, (y + 0.5 - yy) / ry
      if a * a + b2 * b2 < 1 then local r2, v = fn(a, b2, x, y) g.set(x, y, r2, v) end
    end end
  end
  disc(46, 11.6, cy, function(a, b2) return K.MARBLE, 0.78 - a * 0.22 + (b2 < -0.6 and -0.1 or 0) end)
  disc(42, 9.4, cy, function(a) return K.GOLD, 0.5 - a * 0.16 end)
  disc(41, 8.6, cy + 0.4, function(_, b2) return K.MARBLE, 0.16 + (b2 > 0.4 and 0.24 or 0) end)
  if state == 3 then
    disc(37, 6.4, cy + 1.6, function(a, b2, x, y) return K.STONE, 0.08 + hash(floor(x / 3), y) * 0.14 end)
    g.pool(cx - 9, cy + 3, 12, 2.4, 1, 255)
    for k = 0, 5 do g.ball { cx = cx + 8 + k * 5, cy = cy + 1 + (k * 7) % 5, rx = 1.6 + k % 3 * 0.5, ry = 1.4, ramp = K.MARBLE, k = -0.1 } end
    for _, l in ipairs { { 14, -9, 19, 0 }, { 19, 0, 17, 9 }, { 17, 9, 24, 15 }, { 24, 15, 20, 23 }, { -30, -6, -27, 4 }, { -27, 4, -31, 12 }, { -31, 12, -27, 20 } } do g.line(cx + l[1], cy + l[2], cx + l[3], cy + l[4], INK) g.line(cx + l[1] + 1, cy + l[2], cx + l[3] + 1, cy + l[4], "#565c84", true) end
    for x = cx + 29, cx + 41 do for y = cy - 9, cy - 9 + floor(5 * hash(x, 2)) do g.erase(x, y) end end
    F.weed(g, cx - 36, cy + 6, 13, 0) F.weed(g, cx + 34, cy + 6, 11, 2)
  else
    g.pool(cx, cy + 1, 38, 7, state * 2, 255)
    g.haze(cx - 6, cy - 1, 16, 3, "#c9f0dc", 0.7)
    for s = 0, 8 do local x = cx - 32 + s * 8 g.fxp(x, cy + (s * 5) % 6 - 2, "#ffffff") g.fxp(x + 1, cy + (s * 5) % 6 - 2, s % 3 == 0 and GOLD2 or FOAM) end
  end
  if state == 2 then
    -- L'acqua scavalca il bordo davanti in quattro veli.
    for _, x in ipairs { cx - 32, cx - 11, cx + 12, cx + 31 } do for y = cy + 7, TH - 1 do for i = -2, 3 do
      local v = (y * 2 + i * 5) % 7
      g.fxp(x + i, y, (i == -2 or i == 3) and "#4aa3b490" or (v < 2 and "#f6fbe6" or (v < 4 and "#86cfcf" or "#4aa3b4")))
    end end end
    g.line(cx - 6, cy + 8, cx - 2, cy + 18, INK)
  end
  for x = cx - 41, cx + 41 do local v = (x * 3 + state) % 11 g.fxp(x, cy + 22, state == 3 and "#0e2a2e" or (v < 3 and "#c9f0dc" or "#4aa3b4")) if v > 2 then g.fxp(x, cy + 23, state == 3 and "#061418" or "#1c4f6c") end end
  return g.image()
end
local font = Image(TW, TH * 3, ColorMode.RGB)
for s = 1, 3 do font:drawImage(fontImage(s), Point(0, (s - 1) * TH)) end
font:saveAs(ROOT .. "godot/assets/anim/acquasantiera_font.png")

-- ─── Proiettili, schizzo, pozza ─────────────────────────────────────────
local fxImg = Image(96, 38, ColorMode.RGB)
local function P(x, y, col) fxImg:drawPixel(x, y, hex(col)) end
local function shape(ox, oy, rows, pal)
  for y, row in ipairs(rows) do
    for x = 1, #row do
      local ch = row:sub(x, x)
      if pal[ch] then P(ox + x - 1, oy + y - 1, pal[ch]) end
    end
  end
end
-- Goccia benedetta: bianco-ciano con il riflesso d'oro a croce. Spruzzo: goccia piccola.
shape(0, 0, { "...##...", "..#cc#..", ".#cGcc#.", "#cGGGcc#", "#ccGccc#", "#cWcccb#", ".#cbbb#.", "..####.." }, { ["#"] = INK, c = "#bfefff", W = "#ffffff", G = GOLD2, b = "#6fb8d8" })
shape(8, 0, { "........", "........", "...##...", "..#c#...", ".#cWc#..", ".#ccb#..", "..###...", "........" }, { ["#"] = INK, c = WATER2, W = "#ffffff", b = WATER })
-- Schizzo 16×16, 5 fotogrammi (y 8..23).
for i = 0, 4 do
  local ox = i * 16
  local r = 2 + i * 1.6
  for s = 0, 11 do
    local a = s / 12 * math.pi * 2
    local x, y = ox + 8 + math.cos(a) * r, 16 + math.sin(a) * r * 0.45 - (i < 3 and (3 - i) * math.abs(math.sin(a)) or 0)
    if x >= ox and x < ox + 16 then P(math.floor(x), math.floor(y), s % 2 == 0 and FOAM or WATER2) end
  end
  if i < 3 then for yy = 0, 4 - i * 2 do P(ox + 8, 14 - yy - i * 2, FOAM) end end
end
-- Pozza 32×14, 3 fotogrammi (y 24..37): ovale d'acqua con riflessi dorati che scorrono.
for i = 0, 2 do
  local g = F.flat(K.canvas(32, 14, { outline = false }))
  g.pool(16, 7, 15.6, 6.4, i * 4, 255)
  for k = 0, 6 do local a = k * 0.9 + i * 0.5 g.fxp(16 + cos(a) * (4 + k), 7 + sin(a) * (1.5 + k * 0.4), k % 2 == 0 and GOLD2 or "#ffcf5c") end
  fxImg:drawImage(g.image(), Point(i * 32, 24))
end
fxImg:saveAs(ROOT .. "godot/assets/anim/acquasantiera_fx.png")

-- ─── Uscita del boss ────────────────────────────────────────────────────

local cols = 0
for _, a in ipairs(ANIMS) do cols = math.max(cols, #a.frames) end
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
  spr.layers[1].name = "acquasantiera"
end)
spr:saveAs(ROOT .. "art/aseprite/bosses/acquasantiera_gd.aseprite")
spr:close()
sheet:saveAs(ROOT .. "godot/assets/anim/boss2_acquasantiera.png")
local out = io.open(ROOT .. "godot/assets/anim/boss2_acquasantiera.json", "w")
out:write(string.format('{"w":%d,"h":%d,"foot":%d,"font":{"w":%d,"h":%d},"anims":{%s}}\n', FW, FH, OY + 63, TW, TH, table.concat(parts, ",")))
out:close()
print(#ANIMS .. " animazioni dell'Acquasantiera")
