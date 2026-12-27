-- L'Organaro Annegato rifatto (docs/plan/boss-redesign.md), generato in Aseprite headless:
--   aseprite.exe -b --script art/aseprite/organaro.lua
-- Disegno a 64×64 in celle 80×72 (margini per schizzi, pomelli e scintille), con la resa della schermata iniziale
-- (lume_kit.lua) e i pezzi comuni (lume_figures.lua).
-- Tre forme: 1 seduto alla consolle, 2 galleggia con le canne accese, 3 riemerso rotto.
-- Per forma: idle, cast_/act_ per gesto (registro, mani, pedale, dirige), spent. Poi trans1, trans2, death.
-- Esce: art/aseprite/bosses/organaro_gd.aseprite (tag per animazione),
--       godot/assets/anim/boss2_organaro.png + boss2_organaro.json (righe e durate),
--       godot/assets/anim/organaro_console.png (consolle 96×48: integra / crepata / spezzata, spenta e accesa),
--       godot/assets/anim/organaro_fx.png (proiettili 8×8: croma, goccia, nota; colonna d'acqua 16×32 in 6 fotogrammi).

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local FW, FH = 80, 72
local OX, OY = 8, 8                       -- origine del disegno 64×64 nella cella
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min = math.sin, math.cos, math.abs, math.floor, math.max, math.min
local hash, curve = K.hash, K.curve

-- Colore di Aseprite, per gli effetti fatti sull'immagine finita.
local function hex(s) local c = K.col(s) return Color { r = c[1], g = c[2], b = c[3], a = c[4] } end
local LIT, GLOW = "#ffcf5c", "#fff0b0"
local WATER, FOAM = "#4aa3b4", "#c9f0dc"
local INK = "#080a14"

local function canvas(W, H, ox, oy) return F.flat(K.canvas(W or FW, H or FH, { ox = ox or OX, oy = oy or OY, amp = 0.62 })) end

-- ─── Parti dell'Organaro ────────────────────────────────────────────────

-- Le canne sulla schiena: form 1 ottone spento, 2 accese d'ambra, 3 metà spezzate.
-- lit: 0..1 quante canne sono accese (da fuori verso dentro); flash: tutte chiare (colpo).
local PIPES = { { 1, 16 }, { 8, 23 }, { 15, 30 }, { 22, 35 }, { 37, 35 }, { 44, 30 }, { 51, 23 }, { 58, 16 } }
local ORDER = { 1, 8, 2, 7, 3, 6, 4, 5 }
local function pipe(g, cx, top, bot, r, o)
  local tarn = o.form == 3
  g.lathe { cx = cx, y0 = top, y1 = bot, w = function(t) return (t > 0.94) and r * 0.6 or r end, k = o.k or 0, mat = function(u, t, x, y)
    if o.broken and y < top + 5 * hash(floor((u + 4) * 2.2), top) then return nil end
    if o.flash then return K.GOLD, 0.4 end
    if y <= top + 1 and not o.broken then return K.GOLD, 0.34 end
    -- Anelli saldati e verderame colato dall'alto.
    if (y - top) % 11 == 6 then return tarn and K.STONE or K.BRASS, 0.24 end
    if hash(floor(u * 4), o.seed or 1) > 0.62 and (y - top) < 5 + 12 * hash(floor(u * 4), o.seed or 1, 2) then return K.VERD, -0.02 end
    if o.on then return K.GOLD, -0.02 + t * 0.1 end
    return tarn and K.STONE or K.BRASS, -0.04
  end }
  -- Bocca della canna: labbro a ogiva e fessura.
  local my = bot - 7
  local c = floor(cx - 0.5 + 0.5)
  g.px(c, my - 3, "#f8e8b0") g.px(c - 1, my - 2, "#dabe74") g.px(c + 1, my - 2, "#58432c") g.px(c, my - 2, "#b4924c")
  for d = -1, 1 do g.px(c + d, my, o.on and "#fffbe0" or "#05060e") g.px(c + d, my + 1, o.on and "#ffcf5c" or "#14121e") g.px(c + d, my - 1, "#dabe74") end
  if o.on then g.haze(cx, my, 5, 4, "#ffcf5c70", 0.9) end
end
local function pipes(g, form, f, lit, flash, dy)
  for oi, i in ipairs(ORDER) do
    local x, h = PIPES[i][1], PIPES[i][2]
    local broken = form == 3 and (i == 1 or i == 3 or i == 4 or i == 6 or i == 8)
    if broken then h = floor(h * (0.45 + 0.2 * (i % 2))) end
    local top = 31 - h + dy
    local on = (oi / 8) <= lit + 0.001
    pipe(g, x + 2.5, top, 32 + dy, 3.1, { form = form, on = on, flash = flash, broken = broken, seed = i, k = (i > 4) and -0.03 or 0.05 })
    if on and not flash then
      g.fxrect(x + 1, top - 1, 3, 1, GLOW)
      if (f + i) % 3 == 0 then g.fxp(x + 2, top - 3 - (f % 2), LIT) g.fxp(x + 3, top - 5 - (f % 2), "#ffe9a080") end
    end
    local d = (f * 2 + i * 5) % 12
    if d < 8 and i % 3 ~= 1 then F.drip(g, x + 2, top + h - 4 + d) end
  end
  -- Somiere: la trave intagliata che regge le canne come due ali.
  for s = -1, 1, 2 do
    g.limb { x0 = 32 + s * 8, y0 = 35 + dy, x1 = 32 + s * 31, y1 = 32 + dy, r0 = 3.4, r1 = 2, mat = function(q, v)
      if v > 0.5 or v < -0.6 then return K.GOLD, form == 3 and -0.2 or 0 end
      return K.WOOD, floor(q * 14) % 3 == 0 and -0.16 or 0.08
    end, k = s < 0 and 0.06 or -0.04 }
    g.ball { cx = 32 + s * 31, cy = 32.4 + dy, rx = 2.4, ramp = K.GOLD, k = form == 3 and -0.16 or 0.04 }
  end
  if form == 3 then F.weed(g, 6, 34 + dy, 9, f * 0.6) F.weed(g, 57, 34 + dy, 12, f * 0.6 + 2) end
end

local function head(g, cx, cy, form, pose)
  local skin = K.PALE
  -- Capelli dietro, lunghi e fradici, che scendono sulle spalle.
  g.lathe { cx = cx + 0.5, y0 = cy - 4, y1 = cy + 15, w = curve { { 0, 8 }, { 0.4, 9.6 }, { 1, 8 } }, mat = function(u, t)
    if t > 0.7 and hash(floor((u + 4) * 4), 3) < (t - 0.7) * 3 then return nil end
    return K.BLACK, 0.02 - 0.26 * max(0, sin(u * 9 + t * 3)) ^ 2
  end }
  F.head(g, { x = cx + 0.5, y = cy, r = 7.2, ry = 8.6, yaw = 0.12, ramp = skin, k = form == 3 and 0.04 or 0.22, eyes = "none", sunk = 0.2 })
  local ey = floor(cy) + (pose == "spent" and 1 or 0)
  for _, e in ipairs { { cx - 4, 1 }, { cx + 3, -1 } } do
    local ex = e[1]
    -- Orbite: ombra, sopracciglio, lume d'acqua.
    for a = -1, 2 do g.px(ex + a, ey - 1, "#2c4660", true) g.px(ex + a, ey + 2, "#7ea6a6", true) end
    g.line(ex - 1, ey - 2 - (e[2] > 0 and 1 or 0), ex + 2, ey - 2 - (e[2] > 0 and 0 or 1), "#171c32")
    if pose == "spent" then g.line(ex, ey, ex + 1, ey, "#14203a") g.px(ex, ey + 1, "#7ea6a6")
    else
      for a = -1, 2 do g.px(ex + a, ey, "#0a1e34") g.px(ex + a, ey + 1, "#0a1e34") end
      local c = form == 1 and "#86cfcf" or (form == 2 and "#ffcf5c" or "#c9f0dc")
      g.px(ex, ey, c) g.px(ex + 1, ey, c) g.px(ex, ey + 1, "#2b7590") g.px(ex + 1, ey + 1, "#2b7590")
      if form >= 2 then g.px(ex, ey, c) g.px(ex + 1, ey, form == 2 and "#fffbe0" or "#ffffff") g.haze(ex + 0.5, ey, 4, 3, form == 2 and "#ffcf5c60" or "#86cfcf70", 0.8) end
    end
  end
  g.line(cx, cy + 1, cx, cy + 3, "#fbfde8") g.px(cx + 1, cy + 3, "#7ea6a6") g.px(cx - 1, cy + 4, "#4e7484") g.px(cx + 1, cy + 4, "#4e7484")
  if pose == "act" then g.ball { cx = cx + 0.5, cy = cy + 6.2, rx = 2.6, ry = 2, ramp = K.WINE, k = -0.4 }
  else g.line(cx - 2, cy + 6, cx + 2, cy + 6, "#2c4660") g.px(cx - 3, cy + 7, "#4e7484") g.px(cx + 3, cy + 7, "#4e7484") g.px(cx, cy + 7, "#aeccc0") end
  if form >= 2 then g.px(cx - 6, cy + 3, "#569c7e") g.px(cx - 5, cy + 4, "#90cca6") g.px(cx + 5, cy + 5, "#569c7e") end
  if form == 3 then g.line(cx + 2, cy - 7, cx + 4, cy - 1, "#14203a") g.px(cx + 5, cy, "#14203a") end
  -- Ciocche davanti, riga in mezzo.
  g.lathe { cx = cx + 0.5, y0 = cy - 10, y1 = cy + 11, w = curve { { 0, 3 }, { 0.14, 7.4 }, { 0.4, 9 }, { 1, 9 } }, mat = function(u, t)
    local a = abs(u)
    if t > 0.22 and a < 0.1 + (t - 0.2) * 3.2 then return nil end
    if t > 0.7 and floor((u + 4) * 5) % 2 == 0 then return nil end
    return K.BLACK, -0.12 - 0.24 * max(0, sin(u * 10 + t * 2)) ^ 2
  end }
  F.weed(g, cx - 9, cy - 6, 13, 0) F.weed(g, cx + 9, cy - 5, 11, 1.5) g.px(cx + 2, cy - 9, "#569c7e") g.px(cx + 3, cy - 8, "#90cca6")
end

local function arm(g, sx, sy, hx, hy)
  local s = sx < 32 and -1 or 1
  F.arm(g, { x0 = sx, y0 = sy + 1, x1 = hx, y1 = hy - 1, r = 3, r1 = 2.6, ramp = K.NAVY, cuff = K.GOLD, bend = s * 2.6, bendy = 1, k = s < 0 and 0.04 or -0.06 })
  -- Polsino di pizzo e dita lunghe.
  g.ball { cx = hx, cy = hy, rx = 2.6, ry = 1.8, ramp = K.IVORY, k = 0.1 }
  g.ball { cx = hx + 0.3, cy = hy + 1.6, rx = 2.1, ry = 1.8, ramp = K.PALE, k = 0.16 }
  for d = -1, 1 do g.limb { x0 = hx + d * 1.3 + 0.4, y0 = hy + 2, x1 = hx + d * 1.9 + 0.4, y1 = hy + 4.4, r = 0.7, ramp = K.PALE, k = 0.2, same = true } end
end

local function torso(g, cx, top, form)
  g.lathe { cx = cx + 0.5, y0 = top - 1, y1 = top + 17, w = curve { { 0, 7 }, { 0.14, 11.4 }, { 0.6, 10 }, { 1, 9.4 } }, yaw = 0.05, k = 0.03, mat = function(u, t)
    local a = abs(u)
    if a < 0.34 - t * 0.12 then return K.IVORY, 0.02 - (floor(t * 16) % 3 == 0 and 0.24 or 0) end
    if a < 0.62 - t * 0.2 then
      if a > 0.54 - t * 0.2 then return K.GOLD, -0.06 end
      return K.WINE, -0.08
    end
    if a < 0.8 - t * 0.1 and floor(t * 15) % 4 == 1 and a > 0.68 - t * 0.1 then return K.GOLD, 0.2 end
    if form == 3 and hash(floor(u * 5), floor(t * 8)) > 0.84 then return K.VERD, 0 end
    return K.NAVY, F.folds(u, t, 7, 0.1)
  end }
  -- Jabot con la spilla rossa.
  g.lathe { cx = cx + 0.5, y0 = top - 1, y1 = top + 8, w = curve { { 0, 3 }, { 0.3, 2.4 }, { 1, 4.4 } }, mat = function(u, t) return K.IVORY, 0.1 - 0.4 * max(0, sin(u * 8 + t * 4)) ^ 2 end }
  g.px(cx, top + 1, "#f0926c") g.px(cx + 1, top + 1, "#a02c3c") g.px(cx, top + 2, "#a02c3c") g.px(cx + 1, top + 2, "#6c1a34")
end

-- Tastiera davanti a lui (in fase 3 spezzata). glow: tasti accesi.
local function manual(g, cx, y, form, glow, f)
  local w = form == 3 and 28 or 42
  local x0 = cx - 21
  g.plate(x0, y - 1, w, 9, K.WOOD, 0.5, function(_, _, a, b)
    if form == 3 and a > w - 4 and hash(b, 3) > (w - a) / 4 then return false end
    if a < 2 or a > w - 3 then return K.GOLD, b % 3 == 0 and 0.2 or -0.06 end
    if b >= 1 and b <= 4 then
      if b == 1 then return K.WINE, 0 end
      if glow and floor(a / 3 + f) % 3 == 0 then return K.GOLD, 0.4 end
      if b < 4 and a % 3 == 0 and floor(a / 3) % 7 ~= 2 and floor(a / 3) % 7 ~= 6 then return K.BLACK, -0.2 end
      return K.IVORY, (a % 3 == 2) and 0.02 or 0.32
    end
    if b == 6 and (a % 6 == 3 or a % 6 == 4) then return K.GOLD, 0 end
  end)
  if glow then g.haze(cx, y, 20, 5, "#ffcf5c50", 0.8) end
end

-- Parte bassa: seduto (panca, gambe, pedaliera) oppure la colonna d'acqua che lo tiene su.
local function lower(g, cx, form, legUp, stomp, f)
  if form == 1 then
    g.plate(cx - 17, 49, 35, 6, K.WOOD, 0.42, function(_, _, a, b) if b == 1 then return K.GOLD, 0 end if b > 1 and b < 5 and a % 6 < 4 then return (a % 6 == 1 or a % 6 == 2) and -0.2 or -0.08 end end)
    for _, s in ipairs { -1, 1 } do g.lathe { cx = cx + s * 15 + 0.5, y0 = 55, y1 = 62, w = curve { { 0, 2.4 }, { 0.4, 1.4 }, { 0.7, 2.2 }, { 1, 1.4 } }, ramp = K.WOOD } end
    local lx = cx - 7
    for k = 0, 9 do
      local px = cx - 27 + k * 5.6
      local down = stomp and abs(px + 2 - lx) < 6
      g.plate(px, 60 + (down and 1 or 0), 5, 3, k % 2 == 0 and K.WOOD or K.BLACK, k % 2 == 0 and 0.66 or 0.4)
    end
    for _, l in ipairs { { lx, legUp }, { cx + 7, 0 } } do
      g.limb { x0 = l[1] + 0.5, y0 = 51 - l[2] * 0.5, x1 = l[1] + 0.5, y1 = 58 - l[2], r0 = 3.2, r1 = 2.4, ramp = K.BLACK, k = 0.12 }
      g.limb { x0 = l[1] - 1, y0 = 59.4 - l[2], x1 = l[1] + 2, y1 = 59.6 - l[2], r = 2.1, ramp = K.BLACK, k = 0.16 }
      g.px(l[1], 59 - l[2], "#ffcf5c") g.px(l[1] + 1, 59 - l[2], "#ac7c30")
    end
  else
    -- Le code della marsina si sfanno in acqua, su un vortice.
    g.lathe { cx = function(t) return cx + 0.5 + sin(f * 0.7 + t * 5) * 2 * t end, y0 = 47, y1 = 60, w = curve { { 0, 10 }, { 0.5, 8 }, { 1, 12 } }, mat = function(u, t)
      if t > 0.3 + 0.7 * hash(floor((u + 4) * 3), 2) then
        if t > 0.5 and (floor(u * 6 + t * 9 + f)) % 3 ~= 0 then return K.COLD, 0.06 + 0.2 * sin(u * 5 + t * 8 + f) end
        return nil
      end
      return K.NAVY, F.folds(u, t, 8, 0.2) - 0.06
    end }
    g.pool(cx + 0.5, 60, 17, 3.4, f, 235)
    for k = 0, 7 do local a = f * 0.5 + k * 0.785 g.fxp(cx + cos(a) * 16, 60 + sin(a) * 3.2, FOAM) end
    for k = 0, 3 do F.drip(g, cx - 9 + k * 6, 57 - ((f + k * 3) % 6)) end
  end
end

-- ─── Pose ───────────────────────────────────────────────────────────────

local CX = 32
-- pose: idle | cast | act | spent; gesture: registro | mani | pedale | dirige; k: 0..1 nel tempo della posa.
local function organaro(g, form, pose, gesture, f, k, opt)
  opt = opt or {}
  local dy = opt.dy or 0
  if form >= 2 then dy = dy + math.floor(math.sin(f * 0.8) * 1.5 + 0.5) end
  if pose == "spent" then dy = dy + 2 end
  if form >= 2 and gesture == "pedale" then
    if pose == "cast" then dy = dy - math.floor(k * 5) else dy = dy + 2 end
  end
  local lit = opt.lit or (form == 1 and 0 or (form == 3 and 0.5 or 1))
  local flash = pose == "act" and (gesture == "registro" or gesture == "mani") and f % 2 == 0

  pipes(g, form, f, lit, flash, dy)
  local sh = 33 + dy
  local lh, rh = { CX - 8, 44 + dy }, { CX + 8, 44 + dy }
  if pose == "idle" then
    lh[2] = lh[2] - (f % 2); rh[2] = rh[2] - ((f + 1) % 2)
    if f % 4 == 0 then lh[1] = lh[1] - 2 end
    if f % 4 == 2 then rh[1] = rh[1] + 2 end
  elseif pose == "spent" then
    lh = { CX - 12, 50 + dy }; rh = { CX + 12, 50 + dy }
  elseif gesture == "registro" then
    if pose == "cast" then lh = { CX - 22 + math.floor(k * 2), 34 + dy - math.floor(k * 8) } else lh = { CX - 25, 22 + dy } end
  elseif gesture == "mani" then
    if pose == "cast" then
      local up = math.floor(k * 14)
      lh = { CX - 11, 42 + dy - up }; rh = { CX + 11, 42 + dy - up }
    else
      lh = { CX - 9, 45 + dy }; rh = { CX + 9, 45 + dy }
    end
  elseif gesture == "dirige" then
    if pose == "cast" then
      local s = math.floor(k * 10)
      lh = { CX - 14 - s, 36 + dy - s }; rh = { CX + 14 + s, 36 + dy - s }
    else
      lh = { CX + 4, 31 + dy }; rh = { CX - 4, 31 + dy }
    end
  end

  local legUp = (form == 1 and gesture == "pedale" and pose == "cast") and math.floor(k * 6) or 0
  lower(g, CX, form, legUp, form == 1 and gesture == "pedale" and pose == "act", f)
  torso(g, CX, sh - 1, form)
  head(g, CX, 22 + dy + (pose == "spent" and 3 or 0), form, pose)
  manual(g, CX, 42 + dy, form, (pose == "act" and gesture == "mani") or (pose == "idle" and f % 4 == 0), f)
  arm(g, CX - 10, sh, lh[1], lh[2])
  arm(g, CX + 10, sh, rh[1], rh[2])

  if pose == "spent" then
    for s = 0, 2 do g.fxp(CX - 4 + s * 4, 12 + dy - ((f * 2 + s * 3) % 8), FOAM) end
  elseif gesture == "registro" and pose ~= "idle" then
    local kx, ky = lh[1] - 3, lh[2] - 3
    g.ball { cx = kx + 1.5, cy = ky + 1.5, rx = 2.5, ramp = K.GOLD, k = 0.24 } g.px(kx + 1, ky + 1, "#a02c3c") g.fxp(kx, ky, "#fffbe0")
    if pose == "act" then
      for s = 0, 5 do
        local a = s * 1.05 + f
        local r = 3 + (f % 3) * 2
        g.fxp(kx + 1 + math.cos(a) * r, ky + 1 + math.sin(a) * r, s % 2 == 0 and GLOW or LIT)
      end
    end
  elseif gesture == "mani" and pose == "act" then
    for s = 0, 7 do g.fxp(CX - 18 + s * 5, 40 + dy - (f + s) % 4, s % 2 == 0 and GLOW or LIT) end
  elseif gesture == "pedale" and pose == "act" then
    local r = 8 + f * 5
    for s = 0, 23 do
      local a = s / 24 * math.pi * 2
      g.fxp(CX + math.cos(a) * r, 61 + math.sin(a) * r * 0.3, s % 3 == 0 and FOAM or WATER)
    end
  elseif gesture == "dirige" and pose == "cast" then
    for s = 0, 3 do
      local a = f * 0.9 + s * 1.57
      g.fxp(CX + math.cos(a) * 26, 26 + dy + math.sin(a) * 10, LIT)
    end
  end
end

-- ─── Effetti sull'immagine intera ───────────────────────────────────────

local CLEAR = Color { r = 0, g = 0, b = 0, a = 0 }

-- Immersione: sotto la riga `wl` non resta niente, sulla riga c'è la superficie dell'acqua.
local function submerge(img, wl, f)
  if wl >= FH then return img end
  for y = math.max(0, wl), FH - 1 do for x = 0, FW - 1 do img:drawPixel(x, y, CLEAR) end end
  if wl >= 0 then
    for x = 12, FW - 13 do
      local yy = wl + ((x + f) % 5 == 0 and -1 or 0)
      if yy >= 0 and yy < FH then img:drawPixel(x, yy, (x + f) % 3 == 0 and hex(FOAM) or hex(WATER)) end
    end
  end
  return img
end

-- Si scioglie dal basso: sopra la riga `wl` resta, sotto diventa gocce che cadono.
local function dissolve(img, wl, f)
  local out = Image(FW, FH, ColorMode.RGB)
  for y = 0, FH - 1 do for x = 0, FW - 1 do
    local c = img:getPixel(x, y)
    if app.pixelColor.rgbaA(c) > 0 then
      if y < wl then out:drawPixel(x, y, c)
      elseif hash(x, y) < 0.12 then
        local ny = y + f * 2 + math.floor(hash(y, x) * 4)
        if ny < FH then out:drawPixel(x, ny, hash(x, f) < 0.5 and hex(FOAM) or hex(WATER)) end
      end
    end
  end end
  return out
end

-- ─── Animazioni ─────────────────────────────────────────────────────────

local ANIMS = {}
local function add(name, ms, list) ANIMS[#ANIMS + 1] = { name = name, ms = ms, frames = list } end

local function poseFrames(form, pose, gesture, n, opt)
  local list = {}
  for i = 0, n - 1 do
    local g = canvas()
    organaro(g, form, pose, gesture, i, n > 1 and i / (n - 1) or 1, opt)
    list[#list + 1] = g.image()
  end
  return list
end

for form = 1, 3 do
  add("f" .. form .. "_idle", 130, poseFrames(form, "idle", nil, 8))
  for _, gs in ipairs({ "registro", "mani", "pedale", "dirige" }) do
    add("f" .. form .. "_cast_" .. gs, 80, poseFrames(form, "cast", gs, 6))
    add("f" .. form .. "_act_" .. gs, 70, poseFrames(form, "act", gs, 4))
  end
  add("f" .. form .. "_spent", 140, poseFrames(form, "spent", nil, 6))
end

-- trans1: tira tutti i pomelli (volano via), le canne si accendono una alla volta, si stacca e galleggia.
do
  local list = {}
  for i = 0, 15 do
    local g = canvas()
    if i < 8 then
      organaro(g, 1, "cast", "registro", i, math.min(1, i / 4), { lit = i / 7 })
      for s = 0, i do
        local a = -math.pi / 2 + (hash(s, 3) - 0.5) * 2.4
        local d = (i - s) * 4 + 4
        g.fxrect(CX + math.cos(a) * d, 18 + math.sin(a) * d * 0.7 + (i - s), 2, 2, LIT)
      end
    else
      organaro(g, 2, "cast", "dirige", i, (i - 8) / 7, { lit = 1, dy = -math.floor((15 - i) * 0.6) })
    end
    list[#list + 1] = g.image()
  end
  add("trans1", 90, list)
end

-- trans2: affonda dritto nell'acqua al livello del pavimento (la superficie resta ferma, lui scende finché
-- restano fuori solo le punte delle canne, con le bolle), poi risale già rotto. Cerchi d'onda a ogni tuffo.
local WATERLINE = OY + 58
local function ripples(img, wl, f, r)
  for s = 0, 31 do
    local a = s / 32 * math.pi * 2
    local x, y = math.floor(FW / 2 + math.cos(a) * r + 0.5), math.floor(wl + math.sin(a) * r * 0.22 + 0.5)
    if x >= 0 and y >= 0 and x < FW and y < FH and (s + f) % 3 ~= 0 then img:drawPixel(x, y, hex(s % 4 == 0 and FOAM or WATER)) end
  end
end
do
  local list = {}
  local DOWN = { 0, 6, 14, 24, 36, 48, 54 }
  for i = 0, 13 do
    local g = canvas()
    local depth
    if i < 7 then
      depth = DOWN[i + 1]
      organaro(g, 2, "spent", nil, i, 1, { lit = 1 - i / 7, dy = depth })
    elseif i == 7 then
      depth = 56
      organaro(g, 3, "idle", nil, i, 1, { dy = depth })
    else
      depth = DOWN[14 - i]
      organaro(g, 3, "idle", nil, i, 1, { dy = depth })
    end
    local img = submerge(g.image(), WATERLINE, i)
    ripples(img, WATERLINE, i, 16 + (i % 7) * 3)
    -- Bolle quando è tutto sotto.
    if depth >= 36 then
      for s = 0, 3 do
        local bx, by = FW / 2 - 9 + s * 6, WATERLINE - 2 - ((i * 3 + s * 5) % 7)
        img:drawPixel(bx, by, hex(FOAM))
      end
    end
    list[#list + 1] = img
  end
  add("trans2", 140, list)
end

-- death: l'ultimo accordo, poi si scioglie nell'acqua dal basso.
do
  local list = {}
  for i = 0, 15 do
    local g = canvas()
    if i < 4 then
      organaro(g, 3, "act", "mani", i, 1)
      list[#list + 1] = g.image()
    else
      organaro(g, 3, "spent", nil, i, 1, { dy = math.floor((i - 4) * 0.8) })
      list[#list + 1] = dissolve(g.image(), FH - (i - 4) * 6, i - 4)
    end
  end
  add("death", 110, list)
end

-- ─── Consolle 96×48 ─────────────────────────────────────────────────────
-- Righe: integra, crepata, spezzata; colonne: spenta, accesa.
local CW, CH = 96, 48
local function consoleImage(state, lit)
  local g = canvas(CW, CH, 0, 0)
  local dead = state == 3
  -- Canne di mostra, in due castelli e una conca.
  for i = 0, 14 do
    local cx = 6.5 + i * 5.93
    local c = abs(i - 7)
    local h = 25 - floor(c * 1.3 + (c > 4 and (c - 4) * -3 or 0))
    local broken = dead and (i % 3 == 1)
    if broken then h = floor(h * 0.5) end
    -- Più scure delle canne del boss, che così si stacca dalla consolle alle sue spalle.
    pipe(g, cx, 26 - h, 27, 2.8, { form = state, on = lit and not broken, broken = broken, seed = i + state, k = -0.16 - (i > 7 and 0.03 or 0) })
  end
  g.plate(3, 24, 90, 3, K.GOLD, dead and 0.34 or 0.44, function(_, _, a, b) if b == 1 and a % 3 == 0 then return -0.24 end end)
  g.plate(3, 27, 90, 19, K.WOOD, 0.3, function(_, _, a, b)
    if a < 2 or a > 87 or b == 18 then return K.GOLD, -0.08 end
    local q = a % 15
    if (a < 16 or a > 73) then return hash(a, floor(b / 3)) * 0.1 - 0.05 end
    local dx = abs(q - 7)
    if b > 2 + dx * dx * 0.16 and b < 17 and dx < 6 then return dx == 5 and K.GOLD or K.WOOD, dx == 5 and -0.14 or -0.2 end
  end)
  -- Due manuali a gradino.
  for m = 0, 1 do
    local x0, y0, w = 20 - m * 2, 31 + m * 6, 56 + m * 4
    g.plate(x0, y0, w, 6, K.WOOD, 0.5, function(_, _, a, b)
      if a < 2 or a > w - 3 then return K.GOLD, 0 end
      if b == 2 or b == 3 then
        if state == 3 and hash(floor(a / 3), m) > 0.8 then return K.BLACK, -0.3 end
        if b == 2 and a % 3 == 0 and floor(a / 3) % 7 ~= 2 and floor(a / 3) % 7 ~= 6 then return K.BLACK, -0.3 end
        return K.IVORY, (a % 3 == 2) and -0.1 or (lit and 0.36 or 0.16)
      end
    end)
  end
  -- Registri: pomelli d'avorio ai lati, tirati quando è crepata.
  for s2 = 0, 5 do for side = 0, 1 do
    local x, y = (side == 0 and 8 or 82) + s2 % 2 * 5, 30 + floor(s2 / 2) * 5
    local pulled = state >= 2 and (s2 + side) % 2 == 0
    if pulled then g.px(x + 1, y + 1, "#05060e") g.px(x + 1, y + 2, "#05060e")
    else g.ball { cx = x + 1.5, cy = y + 1.5, rx = 2, ramp = lit and K.GOLD or K.IVORY, k = lit and 0.24 or -0.06 } end
  end end
  if state >= 2 then for y = 24, 45 do local x = 40 + floor(sin(y * 0.9) * 2) + (y - 24) // 3 g.px(x, y, "#05060e") g.px(x + 1, y, "#925e38") end end
  if dead then
    for y = 28, 45 do local x = 66 - (y - 30) // 2 g.px(x, y, "#05060e") g.px(x - 1, y, "#05060e") g.px(x + 1, y, "#925e38") end
    F.weed(g, 26, 26, 12, 0) F.weed(g, 71, 26, 16, 1.4) F.weed(g, 86, 25, 9, 0.7)
  end
  for x = 3, 92 do
    local k = (x * 3 + state * 2) % 11
    g.fxp(x, 46, k < 3 and "#c9f0dc" or "#4aa3b4") if k > 1 then g.fxp(x, 47, k % 4 == 0 and "#86cfcf" or "#1c4f6c") end
  end
  return g.image()
end

local con = Image(CW * 2, CH * 3, ColorMode.RGB)
for state = 1, 3 do for lit = 0, 1 do con:drawImage(consoleImage(state, lit == 1), Point(lit * CW, (state - 1) * CH)) end end
con:saveAs(ROOT .. "godot/assets/anim/organaro_console.png")

-- ─── Proiettili e colonna d'acqua ───────────────────────────────────────
-- Riga 0: celle 8×8 croma, goccia, nota. Da y=8: colonna d'acqua 16×32, 6 fotogrammi.
local fxImg = Image(96, 40, ColorMode.RGB)
local function P(x, y, col) fxImg:drawPixel(x, y, hex(col)) end
local function shape(ox, rows, pal)
  for y, row in ipairs(rows) do
    for x = 1, #row do
      local ch = row:sub(x, x)
      if pal[ch] then P(ox + x - 1, y - 1, pal[ch]) end
    end
  end
end
shape(0, { "...###..", "...#c##.", "...#c#c#", "...#c##.", ".###c#..", "#cWc##..", "#ccc#...", ".###...." }, { ["#"] = INK, c = "#5fd8ff", W = "#ffffff" })
shape(8, { "...#....", "..#c#...", "..#c#...", ".#ccc#..", "#cWccc#.", "#cccbc#.", ".#cbb#..", "..###..." }, { ["#"] = INK, c = "#8fd0ff", W = "#ffffff", b = "#3f8fc0" })
shape(16, { "....##..", "....#c#.", "....#c#.", "....#c#.", ".####c#.", "#cWcc#..", "#cccc#..", ".####..." }, { ["#"] = INK, c = LIT, W = "#ffffff" })
for i = 0, 5 do
  local h = ({ 6, 18, 30, 26, 18, 8 })[i + 1]
  local g = F.flat(K.canvas(16, 32, { outline = false, amp = 0.62 }))
  if h > 10 then g.limb { x0 = 8, y0 = 39 - h, x1 = 8, y1 = 32, r = 2.6, ramp = K.GOLD, butt = true, k = 0.06 } end
  g.lathe { cx = 8, y0 = 32 - h, y1 = 31, w = curve { { 0, 3 }, { 0.2, 4.6 }, { 0.8, 5 }, { 1, 7.4 } }, mat = function(u, t, x, y)
    local v = sin(x * 1.2 + (y + i * 5) * 0.55)
    if h > 10 and t > 0.3 and abs(u) < 0.5 and v < 0.3 then return nil end
    return K.COLD, 0.12 + (v > 0.5 and 0.3 or 0) + (t < 0.12 and 0.4 or 0)
  end }
  for s2 = 0, 4 do g.fxp(1 + s2 * 3.4, 31 - h - (s2 * 2 + i) % 4 + 2, s2 % 2 == 0 and "#f6fbe6" or "#86cfcf") end
  fxImg:drawImage(g.image(), Point(i * 16, 8))
end
fxImg:saveAs(ROOT .. "godot/assets/anim/organaro_fx.png")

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
  spr.layers[1].name = "organaro"
end)
spr:saveAs(ROOT .. "art/aseprite/bosses/organaro_gd.aseprite")
spr:close()
sheet:saveAs(ROOT .. "godot/assets/anim/boss2_organaro.png")
local out = io.open(ROOT .. "godot/assets/anim/boss2_organaro.json", "w")
out:write(string.format('{"w":%d,"h":%d,"foot":%d,"console":{"w":%d,"h":%d},"anims":{%s}}\n', FW, FH, OY + 63, CW, CH, table.concat(parts, ",")))
out:close()
print(#ANIMS .. " animazioni dell'Organaro")
