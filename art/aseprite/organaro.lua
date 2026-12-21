-- L'Organaro Annegato rifatto (docs/plan/boss-redesign.md), generato in Aseprite headless:
--   aseprite-live → run_lua: return dofile("C:/Users/loren/Desktop/RogueLite/art/aseprite/organaro.lua")
-- Disegno a 64×64 in celle 80×72 (margini per schizzi, pomelli e scintille), stesso stile ombreggiato di boss_art.lua.
-- Tre forme: 1 seduto alla consolle, 2 galleggia con le canne accese, 3 riemerso rotto.
-- Per forma: idle, cast_/act_ per gesto (registro, mani, pedale, dirige), spent. Poi trans1, trans2, death.
-- Esce: art/aseprite/bosses/organaro_gd.aseprite (tag per animazione),
--       godot/assets/anim/boss2_organaro.png + boss2_organaro.json (righe e durate),
--       godot/assets/anim/organaro_console.png (consolle 96×48: integra / crepata / spezzata, spenta e accesa),
--       godot/assets/anim/organaro_fx.png (proiettili 8×8: croma, goccia, nota; colonna d'acqua 16×32 in 6 fotogrammi).

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local FW, FH = 80, 72
local OX, OY = 8, 8                       -- origine del disegno 64×64 nella cella
local OUTLINE = Color { r = 8, g = 10, b = 20, a = 255 }

-- ─── Colori ─────────────────────────────────────────────────────────────

local function hex(s)
  if type(s) ~= "string" then return s end
  local n = tonumber(s:sub(2, 7), 16)
  return Color { r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255, a = 255 }
end
local function mix(a, b, k)
  return Color { r = a.red + (b.red - a.red) * k, g = a.green + (b.green - a.green) * k, b = a.blue + (b.blue - a.blue) * k, a = 255 }
end
local DEEP, WARM = hex("#1a1030"), hex("#fff4d0")
local function tone(col, k)
  local c = hex(col)
  if k < 0 then return mix(c, DEEP, math.min(0.85, -k * 0.27)) end
  if k > 0 then return mix(c, WARM, math.min(0.9, k * 0.3)) end
  return c
end

local SKIN, SKIN3 = "#cfe8e0", "#a9c6c4"
local HAIR, ALGAE = "#16222a", "#4aa86a"
local COAT, COLLAR = "#26344a", "#d8e8e0"
local HAND = "#a8d8c0"
local BRASS, BRASS3 = "#8a7444", "#5e6e72"
local LIT, GLOW = "#ffcf5c", "#fff0b0"
local WOOD, KEYW, KEYB = "#5a3a22", "#e8e4d4", "#1a1a24"
local WATER, FOAM = "#3f9fc0", "#bff4ff"
local INK = "#080a14"

-- Rumore deterministico (gocce, pomelli, crepe).
local function hash(a, b) local h = math.sin(a * 127.1 + b * 311.7) * 43758.5453 return h - math.floor(h) end

-- ─── Tela ───────────────────────────────────────────────────────────────
-- Due strati: body (riceve il contorno scuro) e fx (gocce, scintille: senza contorno).

local function canvas(W, H, ox, oy)
  W, H, ox, oy = W or FW, H or FH, ox or OX, oy or OY
  local g = { body = {}, fx = {}, W = W, H = H }
  local function put(t, x, y, col)
    x, y = math.floor(x + 0.5) + ox, math.floor(y + 0.5) + oy
    if x >= 0 and y >= 0 and x < W and y < H then t[y * W + x] = hex(col) end
  end
  function g.px(x, y, col) put(g.body, x, y, col) end
  function g.fxp(x, y, col) put(g.fx, x, y, col) end
  function g.rect(x, y, w, h, col, fx)
    for yy = math.floor(y + 0.5), math.floor(y + h + 0.5) - 1 do
      for xx = math.floor(x + 0.5), math.floor(x + w + 0.5) - 1 do put(fx and g.fx or g.body, xx, yy, col) end
    end
  end
  function g.line(x0, y0, x1, y1, col, wdt, fx)
    wdt = wdt or 1
    local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
    for i = 0, n do
      local x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
      g.rect(x - math.floor(wdt / 2), y - math.floor(wdt / 2), wdt, wdt, col, fx)
    end
  end
  function g.sphere(cx, cy, r, col, ry)
    ry = ry or r
    for y = -ry, ry do for x = -r, r do
      local nx, ny = x / (r + 0.5), y / (ry + 0.5)
      local d = nx * nx + ny * ny
      if d <= 1 then
        local nz = math.sqrt(1 - d)
        local l = -0.5 * nx - 0.6 * ny + 0.62 * nz
        local k = (l > 0.9 and 2) or (l > 0.6 and 1) or (l > 0.22 and 0) or (l > -0.15 and -1) or -2
        g.px(cx + x, cy + y, tone(col, k))
      end
    end end
  end
  function g.cylV(x, y, w, h, col)
    for i = 0, w - 1 do
      local t = (w == 1) and 0.5 or i / (w - 1)
      local k = (t < 0.15 and 1) or (t < 0.6 and 0) or (t < 0.85 and -1) or -2
      if w > 4 and i == 1 then k = 2 end
      g.rect(x + i, y, 1, h, tone(col, k))
    end
  end
  function g.box(x, y, w, h, col)
    g.rect(x, y, w, h, col)
    g.rect(x, y, w, 1, tone(col, 1)); g.rect(x, y, 1, h, tone(col, 1))
    g.rect(x, y + h - 1, w, 1, tone(col, -1)); g.rect(x + w - 1, y, 1, h, tone(col, -1))
  end
  function g.ellipse(cx, cy, rx, ry, col, fx)
    for y = -ry, ry do for x = -rx, rx do
      if (x * x) / (rx * rx + 0.3) + (y * y) / (ry * ry + 0.3) <= 1 then
        if fx then g.fxp(cx + x, cy + y, col) else g.px(cx + x, cy + y, col) end
      end
    end end
  end
  function g.image()
    local img = Image(W, H, ColorMode.RGB)
    local function solid(x, y)
      if x < 0 or y < 0 or x >= W or y >= H then return false end
      return g.body[y * W + x] ~= nil
    end
    for y = 0, H - 1 do for x = 0, W - 1 do
      if solid(x, y) then img:drawPixel(x, y, g.body[y * W + x])
      elseif solid(x - 1, y) or solid(x + 1, y) or solid(x, y - 1) or solid(x, y + 1) then img:drawPixel(x, y, OUTLINE) end
    end end
    for i, c in pairs(g.fx) do img:drawPixel(i % W, i // W, c) end
    return img
  end
  return g
end

-- ─── Parti dell'Organaro ────────────────────────────────────────────────

-- Le canne sulla schiena: form 1 ottone spento, 2 accese d'ambra, 3 metà spezzate.
-- lit: 0..1 quante canne sono accese (da fuori verso dentro); flash: tutte chiare (colpo).
local PIPES = { { 1, 16 }, { 8, 23 }, { 15, 30 }, { 22, 35 }, { 37, 35 }, { 44, 30 }, { 51, 23 }, { 58, 16 } }
local ORDER = { 1, 8, 2, 7, 3, 6, 4, 5 }
local function pipes(g, form, f, lit, flash, dy)
  for oi, i in ipairs(ORDER) do
    local x, h = PIPES[i][1], PIPES[i][2]
    local broken = form == 3 and (i == 1 or i == 3 or i == 4 or i == 6 or i == 8)
    if broken then h = math.floor(h * (0.35 + 0.2 * (i % 2))) end
    local top = 31 - h + dy
    local on = (oi / 8) <= lit + 0.001
    local col = flash and GLOW or (form == 3 and BRASS3 or BRASS)
    g.cylV(x, top, 5, h, col)
    if broken then
      g.px(x + 1, top, INK); g.px(x + 3, top + 1, INK)
    else
      g.rect(x, top, 5, 1, tone(col, -2))
    end
    local my = top + h - 7
    g.rect(x + 1, my, 3, 2, on and LIT or "#14100a")
    g.rect(x + 1, my - 1, 3, 1, tone(col, 2))
    if i % 2 == 0 then g.rect(x, top + 3 + i % 3, 1, 4, "#5a8a6a") end
    if on and not flash then
      g.rect(x + 1, top - 1, 3, 1, GLOW, true)
      if (f + i) % 3 == 0 then g.fxp(x + 2, top - 3 - (f % 2), LIT) end
    end
    local d = (f * 2 + i * 5) % 12
    if d < 8 and i % 3 ~= 1 then g.fxp(x + 2, my + 2 + d, FOAM) end
  end
end

local function head(g, cx, cy, form, pose)
  local skin = form == 3 and SKIN3 or SKIN
  g.sphere(cx, cy, 8, skin, 8)
  g.rect(cx - 8, cy - 9, 17, 4, HAIR); g.rect(cx - 6, cy - 10, 13, 1, HAIR)
  g.rect(cx - 9, cy - 6, 3, 13, HAIR); g.rect(cx + 7, cy - 6, 3, 13, HAIR)
  g.rect(cx - 9, cy - 6, 1, 10, tone(HAIR, 1))
  for _, dx in ipairs({ -5, -2, 3, 5 }) do g.rect(cx + dx, cy - 5, 1, 3 + (dx + 9) % 3, HAIR) end
  g.line(cx - 8, cy - 8, cx - 10, cy + 8, ALGAE); g.line(cx + 8, cy - 8, cx + 10, cy + 6, ALGAE)
  g.px(cx + 1, cy - 9, ALGAE); g.px(cx + 2, cy - 8, "#7fd0a0")
  local ey = cy + (pose == "spent" and 1 or 0)
  for _, ex in ipairs({ cx - 4, cx + 3 }) do
    g.rect(ex, ey, 2, 2, "#0b1420")
    if form == 3 then g.rect(ex, ey, 2, 1, "#7ff0ff"); g.fxp(ex + 1, ey, "#ffffff")
    else g.px(ex, ey, "#2f6a80") end
  end
  if pose == "act" then g.rect(cx - 1, cy + 4, 3, 2, "#0b1420") else g.rect(cx - 1, cy + 5, 3, 1, tone(skin, -2)) end
  if form >= 2 then g.px(cx - 6, cy + 3, "#7fd0a0") end
end

local function hand(g, x, y)
  g.rect(x - 1, y - 1, 3, 3, HAND); g.px(x - 1, y - 1, tone(HAND, 1)); g.px(x + 1, y + 1, tone(HAND, -1))
end

local function arm(g, sx, sy, hx, hy)
  g.line(sx, sy, hx, hy, COAT, 3)
  g.line(sx, sy - 1, hx, hy - 1, tone(COAT, 1), 1)
  hand(g, hx, hy)
end

local function torso(g, cx, top, form)
  g.cylV(cx - 11, top, 22, 15, COAT)
  g.rect(cx - 2, top, 5, 6, COLLAR); g.px(cx, top + 6, "#7a2030")
  g.line(cx - 3, top, cx - 7, top + 10, tone(COAT, 1)); g.line(cx + 3, top, cx + 7, top + 10, tone(COAT, -1))
  if form == 3 then g.px(cx - 6, top + 8, "#0b1420"); g.px(cx + 5, top + 11, "#0b1420"); g.px(cx - 8, top + 4, ALGAE) end
end

-- Tastiera davanti a lui (in fase 3 spezzata). glow: tasti accesi.
local function manual(g, cx, y, form, glow, f)
  local w = form == 3 and 26 or 38
  local x0 = cx - 19
  g.box(x0, y, w, 7, WOOD)
  for k = 0, w - 3 do
    local col = KEYW
    if glow and (k + f) % 3 == 0 then col = LIT end
    g.px(x0 + 1 + k, y + 2, col); g.px(x0 + 1 + k, y + 3, col)
    if k % 7 ~= 2 and k % 7 ~= 6 and k % 2 == 0 then g.px(x0 + 1 + k, y + 2, KEYB) end
  end
  if form == 3 then g.line(x0 + w - 1, y, x0 + w - 3, y + 6, INK) end
end

-- Parte bassa: seduto (panca, gambe, pedaliera) oppure la colonna d'acqua che lo tiene su.
local function lower(g, cx, form, legUp, stomp, f)
  if form == 1 then
    g.box(cx - 15, 49, 30, 5, "#3a2616")
    local lx = cx - 7
    g.cylV(lx - 2, 52 - legUp, 5, 8, "#1c2434"); g.rect(lx - 3, 59 - legUp, 6, 2, "#0b0f18")
    g.cylV(cx + 4, 52, 5, 8, "#1c2434"); g.rect(cx + 3, 59, 6, 2, "#0b0f18")
    for k = 0, 8 do
      local px = cx - 26 + k * 6
      local down = stomp and math.abs(px + 2 - lx) < 6
      g.box(px, 60 + (down and 1 or 0), 5, 3, k % 2 == 0 and "#6a4a2a" or "#4a301c")
    end
  else
    for k = 0, 9 do
      local x = cx - 10 + k * 2
      local h = 6 + (k * 7 + f) % 4 + (form == 3 and (k % 3) or 0)
      g.rect(x, 48, 2, h, tone(COAT, (k % 3) - 1))
    end
    g.ellipse(cx, 60, 15, 3, WATER, true)
    g.ellipse(cx, 60, 11, 2, tone(WATER, 1), true)
    for k = 0, 5 do
      local a = f * 0.5 + k * 1.05
      g.fxp(cx + math.cos(a) * 14, 60 + math.sin(a) * 3, FOAM)
    end
    for k = 0, 2 do g.fxp(cx - 6 + k * 6, 57 - ((f + k * 3) % 5), FOAM) end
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
    g.rect(kx, ky, 3, 3, LIT); g.px(kx, ky, GLOW)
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
        g.rect(CX + math.cos(a) * d, 18 + math.sin(a) * d * 0.7 + (i - s), 2, 2, LIT, true)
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
  g.rect(4, 24, 88, 22, "#3a2616")
  g.rect(4, 24, 88, 1, tone("#3a2616", 1)); g.rect(4, 45, 88, 1, tone("#3a2616", -2))
  for x = 8, 88, 10 do g.rect(x, 27, 1, 16, "#2a1a0e") end
  local n = 15
  for i = 0, n - 1 do
    local x = 6 + i * 6
    local c = math.abs(i - (n - 1) / 2)
    local h = 24 - math.floor(c * 1.9)
    local broken = state == 3 and (i % 3 == 1)
    if broken then h = math.floor(h * 0.4) end
    local top = 25 - h
    -- Più scura delle canne del boss, che così si stacca dalla consolle alle sue spalle.
    local col = tone(state == 3 and BRASS3 or BRASS, -1)
    g.cylV(x, top, 5, h, col)
    g.rect(x + 1, top + h - 6, 3, 2, lit and LIT or "#14100a")
    if lit and not broken then g.rect(x + 1, top, 3, 1, GLOW) end
    if broken then g.px(x + 1, top, INK) end
    if (i + state) % 4 == 0 then g.rect(x, top + 4, 1, 3, "#5a8a6a") end
  end
  g.box(20, 33, 56, 5, WOOD); g.rect(22, 35, 52, 2, KEYW)
  for x = 23, 73, 3 do g.px(x, 35, KEYB) end
  g.box(18, 38, 60, 5, WOOD); g.rect(20, 40, 56, 2, KEYW)
  for x = 21, 75, 3 do g.px(x, 40, KEYB) end
  for s = 0, 3 do
    for side = 0, 1 do
      local x = side == 0 and 8 + s % 2 * 5 or 80 + s % 2 * 5
      local y = 27 + math.floor(s / 2) * 6
      local pulled = state >= 2 and (s + side) % 2 == 0
      if not pulled then g.rect(x, y, 3, 3, lit and LIT or "#a08a50"); g.px(x, y, GLOW) else g.px(x + 1, y + 1, "#0b0a08") end
    end
  end
  if state >= 2 then
    for y = 24, 45 do g.px(40 + math.floor(math.sin(y * 0.9) * 2) + (y - 24) // 3, y, "#0b0a08") end
  end
  if state == 3 then
    for y = 30, 45 do g.px(66 - (y - 30) // 2, y, "#0b0a08") end
    g.rect(70, 41, 6, 4, "#0b0a08")
  end
  for x = 4, 91 do
    if (x + state) % 4 ~= 0 then g.fxp(x, 46, WATER) end
    if x % 5 == 0 then g.fxp(x, 47, FOAM) end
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
  local ox = i * 16
  local h = ({ 6, 18, 30, 26, 18, 8 })[i + 1]
  for y = 0, h - 1 do
    for x = 3, 12 do
      local edge = x == 3 or x == 12
      P(ox + x, 39 - y, (edge or (x + y + i) % 5 == 0) and FOAM or WATER)
    end
  end
  if h > 10 then
    for y = 0, h - 8 do for x = 6, 9 do P(ox + x, 39 - y, x == 6 and tone(BRASS, 2) or (x == 9 and tone(BRASS, -1) or BRASS)) end end
    for x = 6, 9 do P(ox + x, 39 - (h - 8), INK) end
  end
  for s = 0, 3 do
    local yy = 39 - h - (s + i) % 3
    if yy >= 8 then P(ox + 2 + s * 4, yy, FOAM) end
  end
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
return #ANIMS .. " animazioni dell'Organaro"
