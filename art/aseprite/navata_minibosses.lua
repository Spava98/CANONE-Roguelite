-- I due mini-boss della Navata (docs/plan/navata-art.md §9): sagrestano e cantoria, disegno 48×48 in celle 64×60.
--   aseprite.exe -b --script art/aseprite/navata_minibosses.lua
-- Stessa resa della schermata iniziale (lume_kit.lua) e pezzi comuni (lume_figures.lua). Rivolti a destra.
-- Telegrafi e proiettili non sono qui (boss_view.gd / fx).
-- Esce: godot/assets/anim/mini_<id>.png (una riga per animazione) + mini_<id>.json
--       {"w","h","foot","anims":{"<nome>":{"row","n","ms"}}}, letto come boss2_organaro.json.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local W, H, FOOT = 64, 60, 58
local GLOW = "#fff0b0"
local sin, cos, abs, floor, max, min = math.sin, math.cos, math.abs, math.floor, math.max, math.min
local hash, curve = K.hash, K.curve
local function canvas() return F.flat(K.canvas(W, H, { amp = 0.6 })) end

-- ─── Sagrestano ─────────────────────────────────────────────────────────
-- Vecchio sagrestano curvo: tonaca nera-viola, stola lilla (#b08ad8, il suo colore di gioco), testa calva col
-- naso lungo, mazzo di chiavi alla cintura, aspersorio d'ottone come bastone. Forma 2: fradicio, orlo strappato,
-- alghe sulla spalla, occhi lilla accesi, l'aspersorio che gocciola.

-- o: form, sink (si abbassa), lean / headDy (testa), keys (oscillazione delle chiavi), eyes,
--    staff ({x, y, piede} del pomo dell'aspersorio) o nil, kneel (in ginocchio), drip (fase delle gocce)
-- Gesti: dx (sposta tutto il corpo), noBelt (le chiavi non sono alla cintura), hand {x, y} (mano destra libera)
--    con item "bunch" / "bell" / "bigkey" e itemA (angolo o inclinazione), lance {x0, y0, x1, y1, hx, hy} (asta
--    tenuta come una lancia: dal fondo al pomo, mano in hx, hy).
-- Il mazzo: anello d'ottone e tre chiavi che pendono verso `a` (radianti, 0 = giù).
local function key(g, x, y, a, len)
  local dx, dy = sin(a), cos(a)
  local x1, y1 = x + dx * len, y + dy * len
  g.line(x, y, x1, y1, "#dba441") g.line(x + dy * 0.9, y - dx * 0.9, x1 + dy * 0.9, y1 - dx * 0.9, "#7a5228")
  g.px(x1 + dy * 2, y1 - dx * 2, "#ffcf5c") g.px(x1 - dx * 2 + dy * 2, y1 - dy * 2 - dx * 2, "#ffcf5c")
  g.px(x, y, "#ffe9a0")
end
local function bunch(g, x, y, a, len)
  g.part()
  for k = 0, 11 do local q = k / 12 * 6.283 g.px(x + cos(q) * 2.6, y + sin(q) * 2.6, k > 5 and k < 10 and "#ffe9a0" or "#ac7c30") end
  for k = -1, 1 do key(g, x + sin(a + k * 0.5) * 3, y + cos(a + k * 0.5) * 3, a + k * 0.42, len or 6) end
end

-- Campanello della sagrestia: manico tornito, campana incisa, batacchio; `t` = inclinazione (-1, 0, 1).
local function bell(g, x, y, t)
  t = t or 0
  g.limb { x0 = x + 0.5, y0 = y - 4, x1 = x + 0.5, y1 = y - 1, r = 1.3, ramp = K.WOOD, k = 0.1 }
  g.lathe { cx = function(q) return x + 0.5 + t * q * 3 end, y0 = y - 1, y1 = y + 6, w = curve { { 0, 1.8 }, { 0.3, 3.4 }, { 0.7, 4 }, { 1, 5.6 } }, mat = function(_, q) return K.GOLD, (q > 0.6 and q < 0.76) and -0.26 or 0.08 end }
  g.ball { cx = x + 0.5 + t * 4, cy = y + 7.4, rx = 1.5, ramp = K.BRASS }
end

-- Chiave grande: impugnatura a trifoglio (x, y), fusto lungo 11 verso `a` (0 = su), ingegno a scalini in punta.
local function bigkey(g, x, y, a)
  local dx, dy = sin(a), -cos(a)
  for _, d in ipairs { { -dy * 2, dx * 2 }, { dy * 2, -dx * 2 }, { -dx * 2.4, -dy * 2.4 } } do g.ball { cx = x + d[1], cy = y + d[2], rx = 1.8, ramp = K.GOLD, k = 0.1 } end
  local x1, y1 = x + dx * 12, y + dy * 12
  g.limb { x0 = x, y0 = y, x1 = x1, y1 = y1, r = 1.4, ramp = K.GOLD, k = 0.16 }
  for k = 0, 2 do
    local px, py = x1 - dx * (k * 1.7), y1 - dy * (k * 1.7)
    local n = k == 1 and 2.4 or 4
    g.line(px, py, px - dy * n, py + dx * n, k == 1 and "#ac7c30" or "#ffcf5c")
  end
end

local function sagrestano(g, o)
  local cx = 30 + (o.dx or 0)
  local sink = o.sink or 0
  local sy = 20 + sink
  local f2 = o.form == 2
  local robe, dk = K.ROSE, f2 and -0.34 or -0.26
  if not o.kneel then for _, x in ipairs { cx - 5, cx + 5 } do g.limb { x0 = x, y0 = 56.6, x1 = x + 3, y1 = 57, r = 2, ramp = K.BLACK, k = 0.06 } end end
  -- Aspersorio appoggiato dietro la schiena quando la mano è occupata, altrimenti davanti.
  local st = o.staff
  if st then
    F.rod(g, st[1] + 0.5, st[2] + 2, st[1] + 0.5 + (st[3] or 0), 57, 1.4)
    if o.hand then F.knob(g, st[1] + 0.8, st[2], 3.6) end
  end
  -- Tonaca con i bottoni e il cordone; la stola lilla porta due croci.
  local belt = 0.42
  F.robe(g, { x = cx + 0.5, lean = 1.5, y0 = sy + 2, y1 = 57, w0 = 8, w1 = o.kneel and 14.6 or 11.6, waist = 9, waistAt = belt, ramp = robe, yaw = 0.55, k = dk, n = 8, torn = f2 and 0.2 or nil, mat = function(u, t)
    local a = abs(u)
    if a > 0.12 and a < 0.56 and t < (f2 and 0.86 - 0.14 * hash(floor(u * 9), 2) or 0.86) then
      if t > 0.8 then return K.GOLD, floor(u * 14) % 2 == 0 and 0.24 or -0.1 end
      if a < 0.17 or a > 0.5 then return K.GOLD, 0.16 end
      local c = (t - 0.52) * 18
      if (c > 0 and c < 5 and abs(a - 0.33) < 0.06) or (c > 1 and c < 2.2) then return K.GOLD, 0.4 end
      return K.LILAC, (f2 and 0.2 or 0.42) + F.folds(u, t, 9, 0.1)
    end
    if t > belt - 0.04 and t < belt + 0.03 then return K.BRASS, 0.3 + (floor((u + 4) * 8) % 2 == 0 and 0.16 or 0) end
    if a < 0.05 and floor(t * 18) % 2 == 0 then return K.BRASS, 0.36 end
    if t > 0.93 then return K.LILAC, 0.04 end
    if f2 and t > 0.74 + 0.06 * sin(u * 7) then return K.NAVY, 0.1 end
  end })
  -- Gobba e mantellina.
  g.ball { cx = cx - 2, cy = sy + 6, rx = 11.6, ry = 8.6, yaw = 0.55, k = dk + 0.06, mat = function(u, v)
    if v > 0.74 then return K.LILAC, 0.2 end
    if v > 0.62 then return K.BLACK, 0.2 end
    return robe, -0.12 * max(0, sin(u * 6 + v * 3)) ^ 2
  end }
  if f2 then F.weed(g, cx - 9, sy + 1, 11, (o.drip or 0) * 0.8) F.weed(g, cx - 4, sy - 1, 7, (o.drip or 0) * 0.8 + 2) end
  -- Mazzo di chiavi alla cintura.
  if not o.noBelt then bunch(g, cx - 7, 40 + sink // 2, (o.keys or 0) * 0.22, 5) end
  -- Mano sinistra al petto, col rosario.
  F.arm(g, { x0 = cx - 6, y0 = sy + 7, x1 = cx + 0.5, y1 = sy + 13, r = 2.5, ramp = robe, cuff = K.LILAC, hand = K.SKIN, hr = 1.8, bend = -2, bendy = 3, k = dk + 0.12 })
  local hd = o.hand
  local function handArm()
    F.arm(g, { x0 = cx + 7, y0 = sy + 6, x1 = hd[1] - 1, y1 = hd[2] + 2, r = 2.7, r1 = 3, ramp = robe, cuff = K.LILAC, hand = K.SKIN, hr = 2, bend = 1, bendy = 2, k = dk + 0.14 })
    if o.item == "bunch" then bunch(g, hd[1] + sin(o.itemA or 0) * 3, hd[2] + cos(o.itemA or 0) * 2, o.itemA or 0)
    elseif o.item == "bell" then bell(g, hd[1], hd[2] + 3, o.itemA)
    elseif o.item == "bigkey" then bigkey(g, hd[1], hd[2] - 2, o.itemA or 0) end
  end
  -- Testa: zucchetto, ciuffi, orecchio, sopracciglio folto e naso a uncino.
  local hx, hy = cx + 7 + (o.lean or 0), sy - 6 + (o.headDy or 0)
  local ey = o.eyes or "open"
  g.lathe { cx = hx - 1, y0 = hy + 4, y1 = hy + 8, w = function() return 5 end, ramp = K.IVORY, k = 0.04 }
  F.head(g, { x = hx, y = hy, r = 6.6, ry = 7, yaw = 0.75, ramp = f2 and K.PALE or K.SKIN, k = f2 and 0.12 or 0.1, eyes = "none", sunk = 0.18 })
  g.limb { x0 = hx + 5, y0 = hy - 0.6, x1 = hx + 8.4, y1 = hy + 2, r0 = 1.5, r1 = 1.3, ramp = f2 and K.PALE or K.SKIN, k = 0.16 }
  g.px(hx + 8, hy + 3, f2 and "#7ea6a6" or "#ac6e60")
  for k = 0, 3 do g.px(hx + 2 + k, hy - 3 - (k == 1 and 1 or 0), "#dae0e6") end
  if ey == "closed" then g.line(hx + 2, hy, hx + 4, hy, "#3a2034")
  elseif ey == "glow" or f2 then
    for k = 2, 4 do g.px(hx + k, hy - 1, k == 3 and "#fbf2ff" or "#dcc8ff") g.px(hx + k, hy - 2, "#1e1440") end g.fxp(hx + 3, hy - 1, "#ffffff") g.haze(hx + 3, hy - 1, 5, 3, "#b89cf080", 0.8)
  else g.px(hx + 2, hy - 2, "#74424c") g.px(hx + 2, hy - 1, "#fff6e0") g.px(hx + 3, hy - 1, "#fff6e0") g.px(hx + 4, hy - 1, "#1c1420") g.px(hx + 3, hy, "#ac6e60") end
  g.line(hx + 2, hy + 4, hx + 5, hy + 4, "#3a2034") g.px(hx + 1, hy + 5, "#74424c")
  g.ball { cx = hx - 3.2, cy = hy + 1.4, rx = 1.7, ry = 2.3, ramp = f2 and K.PALE or K.SKIN, k = 0.04 }
  g.lathe { cx = hx, y0 = hy - 3, y1 = hy + 5, w = curve { { 0, 6.6 }, { 0.5, 7.4 }, { 1, 6 } }, yaw = 0.75, mat = function(u, t)
    if abs(u) < 1.5 or (t > 0.4 and abs(u) < 2) then return nil end
    return K.MARBLE, 0.2 - 0.26 * max(0, sin(u * 10 + t * 5)) ^ 2
  end }
  g.lathe { cx = hx - 0.8, y0 = hy - 8, y1 = hy - 4, w = curve { { 0, 2.6 }, { 0.5, 5.4 }, { 1, 6.4 } }, yaw = 0.7, k = -0.04, mat = function(u, t) if t > 0.8 then return K.GOLD, -0.04 end return K.ROSE, floor((u + 4) * 2.2) % 2 == 0 and -0.16 or -0.04 end }
  -- Asta tenuta come una lancia, davanti al corpo.
  local L = o.lance
  if L then
    F.rod(g, L[1], L[2], L[3], L[4], 1.5) F.knob(g, L[3] + 1, L[4] - 0.4, 3.8)
    F.arm(g, { x0 = cx + 6, y0 = sy + 7, x1 = L[5] - 1, y1 = L[6], r = 2.8, ramp = robe, cuff = K.LILAC, hand = K.SKIN, hr = 2, bendy = 3, k = dk + 0.14 })
  end
  if hd then handArm() end
  if st and not hd then
    F.arm(g, { x0 = cx + 7, y0 = sy + 6, x1 = st[1] - 2, y1 = st[2] + 8, r = 2.7, r1 = 3, ramp = robe, cuff = K.LILAC, hand = K.SKIN, hr = 2.1, bendy = 3, k = dk + 0.14 })
    F.knob(g, st[1] + 0.8, st[2], 3.8)
    if f2 then local d = o.drip or 0 F.drip(g, st[1] + 1, st[2] + 5 + d % 4) F.drip(g, st[1] + 3, st[2] + 7 + (d + 2) % 4) end
  end
  if f2 then local d = o.drip or 0 F.drip(g, cx - 10, 58 - d % 3) F.drip(g, cx + 10, 57 - (d + 1) % 3) end
end

local function sagrestanoAnims()
  local A = {}
  local function anim(name, ms, frames) A[#A + 1] = { name = name, ms = ms, frames = frames } end
  local function frames(n, fn)
    local F = {}
    for i = 1, n do local g = canvas(); fn(g, i); F[#F + 1] = g.image() end
    return F
  end
  for form = 1, 2 do
    -- idle: respiro della gobba, chiavi che dondolano.
    anim("f" .. form .. "_idle", 130, frames(8, function(g, i)
      local b = ({ 0, 0, 1, 1, 1, 0, 0, 0 })[i]
      sagrestano(g, { form = form, sink = b, keys = ({ 0, 1, 1, 0, -1, -1, 0, 0 })[i], staff = { 44, 22 + b }, drip = i })
    end))
    -- spent: appoggiato all'aspersorio, testa giù, fiato corto.
    anim("f" .. form .. "_spent", 140, frames(6, function(g, i)
      local b = 3 + (i % 2)
      sagrestano(g, { form = form, sink = b, lean = 2, headDy = 3, eyes = "closed", staff = { 42, 26 + b, 2 }, drip = i })
      g.fxp(48, 18 + b - i % 3, "#d8e0f0a0"); g.fxp(50, 16 + b - (i + 1) % 3, "#d8e0f0a0")
    end))

    -- lancia: fa roteare il mazzo sopra la spalla, poi lo lancia: braccio avanti, mano vuota.
    anim("f" .. form .. "_cast_lancia", 80, frames(6, function(g, i)
      local a = i * 1.15
      sagrestano(g, { form = form, noBelt = true, hand = { 52, 10 }, item = "bunch", itemA = a, staff = { 15, 24 }, lean = -1, drip = i })
      for k = 1, 4 do
        local b = a - k * 0.4
        g.fxp(52 + math.sin(b) * 11, 10 + math.cos(b) * 5, GLOW .. string.format("%02x", 210 - k * 45))
      end
    end))
    anim("f" .. form .. "_act_lancia", 70, frames(4, function(g, i)
      local hx = ({ 52, 54, 53, 50 })[i]
      local hy = ({ 20, 22, 23, 26 })[i]
      sagrestano(g, { form = form, noBelt = true, hand = { hx, hy }, item = (i == 1) and "bunch" or nil, itemA = -1.4, staff = { 15, 24 }, lean = 2, dx = (i <= 2) and 1 or 0, drip = i })
      if i <= 3 then for k = 0, 2 do g.fxline(hx - 14 + i * 2, hy - 2 + k * 2, hx - 9 + i * 2, hy - 2 + k * 2, "#d8e8ff80") end end
    end))
    -- affonda: abbassa l'asta come una lancia e arretra, poi la spinge avanti.
    anim("f" .. form .. "_cast_affonda", 80, frames(6, function(g, i)
      local dxs = ({ 0, 0, -1, -2, -3, -3 })[i]
      local c = 30 + dxs
      local L = ({ { c + 4, 54, 50, 12, 42, 30 }, { c - 2, 46, 54, 22, 42, 32 }, { c - 8, 38, 54, 30, c + 12, 33 },
        { c - 10, 35, 52, 31, c + 11, 33 }, { c - 11, 35, 51, 31, c + 10, 33 }, { c - 11, 34 + i % 2, 51, 30 + i % 2, c + 10, 33 } })[i]
      sagrestano(g, { form = form, dx = dxs, sink = (i >= 3) and 2 or 0, lean = -1, lance = L, keys = -1, drip = i })
    end))
    anim("f" .. form .. "_act_affonda", 70, frames(4, function(g, i)
      local dxs = ({ 4, 6, 6, 3 })[i]
      local c = 30 + dxs
      sagrestano(g, { form = form, dx = dxs, lean = 2, lance = { c - 4, 33, (i == 4) and 56 or 59, 31, c + 12, 33 }, keys = 2, drip = i })
      if i <= 3 then for k = 0, 3 do g.fxline(c - 20 + i, 28 + k * 4, c - 12 + i, 28 + k * 4, "#d8e8ff90") end end
    end))
    -- suona: alza il campanello della sagrestia, poi lo scuote.
    anim("f" .. form .. "_cast_suona", 80, frames(6, function(g, i)
      local hy = ({ 36, 30, 24, 18, 12, 10 })[i]
      sagrestano(g, { form = form, hand = { 50 + i // 3, hy }, item = "bell", itemA = 0, staff = { 15, 24 }, drip = i })
    end))
    anim("f" .. form .. "_act_suona", 70, frames(4, function(g, i)
      local t = (i % 2 == 1) and -1 or 1
      sagrestano(g, { form = form, hand = { 53 + t, 9 }, item = "bell", itemA = t, staff = { 15, 24 }, lean = 1, drip = i })
      local side = (t < 0) and -1 or 1
      for k = 0, 1 do
        g.fxp(53 + side * (8 + k), 11 + k * 2, GLOW .. "c0"); g.fxp(53 + side * (9 + k), 14 + k * 2, GLOW .. "80")
        g.fxp(53 - side * (7 + k), 10 + k * 3, GLOW .. "60")
      end
    end))
  end
  -- chiude (solo forma 2): alza la chiave grande, poi la gira nell'aria con un lampo.
  anim("f2_cast_chiude", 80, frames(6, function(g, i)
    local hy = ({ 34, 28, 23, 19, 18, 18 })[i]
    sagrestano(g, { form = 2, hand = { 50, hy }, item = "bigkey", itemA = 0, staff = { 15, 24 }, eyes = "glow", drip = i })
    if i >= 4 then g.fxring(50, hy - 13, i - 2, i - 2, GLOW .. string.format("%02x", 60 + i * 25)) end
  end))
  anim("f2_act_chiude", 70, frames(4, function(g, i)
    local a = ({ 0.5, 1.1, 1.57, 1.57 })[i]
    sagrestano(g, { form = 2, hand = { 50, 18 }, item = "bigkey", itemA = a, staff = { 15, 24 }, eyes = "glow", lean = 1, drip = i })
    if i == 2 or i == 3 then
      local tx, ty = 50 + math.sin(a) * 11, 16 - math.cos(a) * 11
      g.fxp(tx, ty, "#ffffff")
      for k = 1, (i == 2) and 3 or 2 do
        g.fxp(tx + k, ty, GLOW); g.fxp(tx - k, ty, GLOW); g.fxp(tx, ty + k, GLOW); g.fxp(tx, ty - k, GLOW)
      end
    end
  end))
  -- trans1: in ginocchio, l'acqua sale e lo bagna, si rialza fradicio con gli occhi accesi.
  anim("trans1", 90, frames(10, function(g, i)
    local form = (i >= 7) and 2 or 1
    local sink = ({ 1, 3, 8, 9, 9, 9, 7, 4, 2, 0 })[i]
    sagrestano(g, { form = form, sink = sink, kneel = i >= 3 and i <= 7, eyes = (i >= 7) and "glow" or "closed", keys = (i % 2) * 2 - 1, staff = { 44, 22 + sink }, drip = i })
    if i >= 3 and i <= 8 then
      local r = 8 + (i - 3) * 3
      g.fxring(30, 57, r, 2 + (i - 3) // 2, "#bff4ffc0")
      g.fxdisc(30, 57, r - 2, 1, "#3f9fc0a0")
    end
    if i >= 9 then g.fxring(37, 14, 5, 4, GLOW .. "a0") end
  end))
  -- death: cade in ginocchio, poi in avanti; le chiavi e l'aspersorio restano a terra.
  anim("death", 90, frames(10, function(g, i)
    if i <= 5 then
      sagrestano(g, { form = 2, sink = ({ 2, 5, 9, 12, 15 })[i], kneel = i >= 2, lean = i, headDy = i, eyes = "closed", keys = i, staff = (i <= 3) and { 44 + i * 2, 22 + i * 3, i * 2 } or nil })
      if i >= 4 then F.rod(g, 38, 56.5, 56, 54.5, 1.4) F.knob(g, 57.5, 54, 3.6) end
    else
      local k = i - 6
      F.robe(g, { x = 27, y0 = 43 + k, y1 = 57, w0 = 11, w1 = 16, ramp = K.ROSE, k = -0.3, n = 9, yaw = 0.4, torn = 0.14, mat = function(u) if abs(u) > 0.2 and abs(u) < 0.42 then return K.LILAC, 0.06 end end })
      if i <= 8 then F.head(g, { x = 43, y = 50 + k, r = 5.6, ry = 5, yaw = 0.8, ramp = K.PALE, k = 0.04, eyes = "closed" }) end
      F.rod(g, 38, 56.5, 56, 54.5, 1.4) F.knob(g, 57.5, 54, 3.6)
      bunch(g, 13, 54, 1.2, 5)
      g.fxdisc(32, 58, 18, 1, "#3f9fc080")
    end
  end))
  return A
end

-- ─── Cantoria ───────────────────────────────────────────────────────────
-- Una cantoria di legno che galleggia a mezz'aria: balconata con tre archi intagliati, un foglio di musica che
-- pende davanti; dietro la balaustra tre coristi spettrali (#7fd6c0, il suo colore di gioco) con la bocca a "O".
-- Forma 2: il legno è spaccato, il corista di sinistra è solo due occhi accesi, gli altri hanno gli occhi chiari.

-- o: form, dy (galleggio), tilt (il lato destro scende), heads {dy1,dy2,dy3}, mouths {m1,m2,m3}, eyes,
--    crack, drop (asse persa), gone {bool,bool,bool} (coristi già svaniti), drip,
--    lit {0..2, 0..2, 0..2} (il corista che canta si accende: viso chiaro, occhi bianchi, alone), notes {{x, y}, ...}

-- Una nota di luce, sullo strato fx.
local function note(g, x, y, a) F.note(g, x, y, "#fbfde8" .. (a or ""), "#86d2b8" .. (a or "")) end

local function cantoria(g, o)
  local dy = o.dy or 0
  local f2 = o.form == 2
  local tilt = o.tilt or 0
  local d = o.drip or 0
  local function ty(x) return floor(tilt * (x - 14) / 36 + 0.5) end
  -- Schienale di stalli gotici, dietro ai coristi: tre cuspidi traforate.
  g.part()
  for x = 13, 51 do
    local c = (x - 13) % 13 - 6
    local cusp = 12 - floor(10 * (1 - abs(c) / 6.6) ^ 0.7)
    for y = cusp, 28 do
      local k = floor((x - 13) / 13) + 1
      local v = 0.2 + (y < cusp + 2 and 0.36 or 0) - abs(c) * 0.01
      if not (f2 and k == 1 and y < 17 + (x * 7) % 5) then
        g.set(x, y + dy + ty(x), y < cusp + 1 and K.GOLD or K.WOOD, (abs(c) == 6) and 0.4 or v)
      end
    end
  end
  -- Coristi: spettri incappucciati di luce d'acqua, gorgiera a cannoncini, bocca a «O».
  local HX = { 20, 32, 44 }
  for k = 1, 3 do
    local x, y = HX[k], 19 + dy + ((o.heads and o.heads[k]) or 0) + ty(HX[k])
    local yaw = (k - 2) * 0.35
    local lit = (o.lit and o.lit[k]) or 0
    if f2 and k == 1 then
      g.haze(x, y + 1, 6, 8, "#24766f90", 0.9)
      for _, e in ipairs { -2, 2 } do g.fxp(x + e, y, "#fbfde8") g.fxp(x + e, y + 1, "#86d2b8") g.fxp(x + e, y - 1, "#4aa89480") end
    elseif not (o.gone and o.gone[k]) then
      local b = lit * 0.1
      g.lathe { cx = x, y0 = y + 5, y1 = y + 12, w = curve { { 0, 4 }, { 0.5, 6.6 }, { 1, 7 } }, yaw = yaw, k = b, mat = function(u, t) return K.VERD, 0.02 + F.folds(u, t + 0.3, 6, 0.24) end }
      g.lathe { cx = x, y0 = y + 5, y1 = y + 7, w = function() return 5.8 end, mat = function(_, t) return K.IVORY, 0.2 + ((x + floor(t * 2)) % 2 == 0 and 0.1 or 0) end }
      for a = -5, 5, 2 do g.px(x + a, y + 7, "#84706c") end
      g.ball { cx = x + 0.5, cy = y, rx = 5, ry = 6, yaw = yaw, k = 0.16 + b, mat = function(u, v)
        if v > -0.45 and v < 0.05 and abs(abs(u) - 0.45) < 0.3 then return K.SPIRIT, -0.1 end
        return K.SPIRIT, v > 0.5 and 0.02 or 0.2
      end }
      local m = (o.mouths and o.mouths[k]) or 1
      local fx = x + (k - 2)
      for _, e in ipairs { -2, 2 } do
        if lit > 0 then g.px(fx + e, y - 1, "#ffffff") g.px(fx + e, y - 2, "#fffbe0") g.fxp(fx + e, y - 1, "#ffffff")
        elseif o.eyes == "closed" then g.px(fx + e, y - 1, "#0a2430") g.px(fx + e + (e < 0 and -1 or 1), y - 1, "#14484e")
        else local ec = (f2 or o.eyes == "glow") and "#fbfde8" or "#0a2430" g.px(fx + e, y - 2, ec) g.px(fx + e, y - 1, ec) end
      end
      if m > 0 then g.ball { cx = fx + 0.5, cy = y + 2.6 + m * 0.3, rx = 1.9, ry = 1 + m * 0.6, ramp = K.WINE, k = -0.4 } g.px(fx, y + 2.6 - m * 0.4, "#c4f2dc")
      else g.line(fx - 1, y + 3, fx + 1, y + 3, "#0a2430") end
      -- Cappuccio che sfuma in fiamma d'acqua.
      g.lathe { cx = function(t) return x + 0.5 + sin(d * 0.8 + k + t * 3) * 1.4 * (1 - t) end, y0 = y - 9, y1 = y + 6, w = curve { { 0, 1.2 }, { 0.14, 3.8 }, { 0.5, 6.6 }, { 1, 5.8 } }, yaw = yaw, k = b * 0.6, mat = function(u, t)
        if t > 0.24 and abs(u) < 1.05 * math.sqrt(max(0, 1 - ((t - 0.66) / 0.42) ^ 2)) then return nil end
        return K.VERD, -0.06 + F.folds(u, t, 5, 0.2)
      end }
      if lit > 0 then g.fxring(x, y, 8, 8, GLOW .. ((lit >= 2) and "c0" or "60"), 0.25) if lit >= 2 then g.fxring(x, y, 10, 10, GLOW .. "50", 0.4) end end
    end
  end
  -- Balaustra: corrimano modanato, pannello con tre bifore dorate, gocciolatoio a dentelli.
  g.part()
  for x = 10, 54 do for j = 0, 3 do g.set(x, 28 + dy + ty(x) + j, j == 2 and K.GOLD or K.WOOD, (j == 0 and 0.8 or (j == 1 and 0.56 or (j == 2 and 0.56 or 0.2))) - (x - 10) * 0.004) end end
  g.part()
  for x = 12, 52 do
    local c = (x - 12) % 14 - 6
    for j = 0, 15 do
      if not (o.drop and x < 23 and j > 7 + hash(floor(x / 2), 3) * 3) and abs(c) < 8 then
        local r, v = K.WOOD, 0.44 - (x - 12) * 0.005 + (hash(floor(j / 3), x) - 0.5) * 0.12
        local arch = 2 + c * c * 0.24
        if c == 7 or c == -6 and x == 12 then r, v = K.GOLD, 0.5 + (j % 4 == 0 and 0.24 or 0)
        elseif abs(c) < 6 and j > arch and j < 13 then
          v = 0.1
          if j < arch + 1.4 or abs(c) == 5 or j == 12 then r, v = K.GOLD, 0.5
          elseif c == 0 or (abs(c) == 2 and j == floor(arch) + 4) then v = 0.4 end
        elseif j >= 14 then r, v = K.GOLD, x % 3 == 0 and 0.2 or 0.56 end
        g.set(x, 31 + dy + ty(x) + j, r, v)
      end
    end
  end
  -- Mensola: foglie d'acanto che scendono a un pinnacolo.
  g.lathe { cx = 32.5, y0 = 47 + dy + ty(32), y1 = 55 + dy + ty(32), w = curve { { 0, 16 }, { 0.3, 11 }, { 0.6, 5.6 }, { 0.8, 3.4 }, { 1, 1 } }, mat = function(u, t)
    if t > 0.74 then return K.GOLD, 0 end
    return K.WOOD, 0.06 - 0.3 * max(0, sin(u * 7 + t * 3)) ^ 2
  end }
  -- Tappeto di spiriti che la regge.
  for k = 0, 2 do g.haze(22 + k * 10 + sin(d + k) * 2, 56 + dy * 0.5, 7, 2, "#4aa89480", 0.8) end
  -- Foglio di musica che pende davanti.
  local px, py = 28, 32 + dy + ty(29)
  g.poly({ { px, py }, { px + 9, py }, { px + 9, py + 12 }, { px + 6, py + 11 }, { px + 3, py + 13 }, { px, py + 12 } }, K.IVORY, function(x, y) return 0.84 - (x - px) * 0.02 - ((y - py) % 3 == 1 and 0.36 or 0) end)
  for _, n in ipairs { { 2, 2 }, { 5, 4 }, { 3, 8 }, { 7, 7 } } do g.px(px + n[1], py + n[2], "#1a0818") g.px(px + n[1], py + n[2] - 1, "#6c1a34") end
  g.px(px + 4, py - 1, "#a02c3c") g.px(px + 4, py, "#d0504a")
  if f2 or o.crack then
    for _, l in ipairs { { 42, 30, 45, 36 }, { 45, 36, 42, 40 }, { 42, 40, 46, 46 }, { 17, 31, 20, 38 }, { 20, 38, 18, 41 } } do g.line(l[1], l[2] + dy + ty(l[1]), l[3], l[4] + dy + ty(l[3]), "#120a12") g.px(l[1] + 1, l[2] + dy + ty(l[1]) + 2, "#86d2b8") end
    F.weed(g, 50, 32 + dy + ty(50), 9, d * 0.7)
  end
  F.drip(g, 30, 54 + dy + d % 5) F.drip(g, 36, 53 + dy + (d + 2) % 5)
  for _, n in ipairs(o.notes or {}) do note(g, n[1], n[2], n[3]) end
end

local function cantoriaAnims()
  local A = {}
  local function anim(name, ms, frames) A[#A + 1] = { name = name, ms = ms, frames = frames } end
  local function frames(n, fn)
    local F = {}
    for i = 1, n do local g = canvas(); fn(g, i); F[#F + 1] = g.image() end
    return F
  end
  for form = 1, 2 do
    -- idle: galleggia, i tre coristi cantano sfasati.
    anim("f" .. form .. "_idle", 130, frames(8, function(g, i)
      local b = ({ 0, -1, -1, -2, -2, -1, -1, 0 })[i]
      local function h(k) return ({ 0, -1, -1, 0 })[((i + k * 2) % 4) + 1] end
      local function m(k) return (((i + k) // 2) % 2 == 0) and 2 or 1 end
      cantoria(g, { form = form, dy = b, heads = { h(0), h(1), h(2) }, mouths = { m(0), m(1), m(2) }, drip = i })
    end))
    -- spent: inclinata in avanti, i coristi accasciati con gli occhi chiusi.
    anim("f" .. form .. "_spent", 140, frames(6, function(g, i)
      cantoria(g, { form = form, dy = 2 + (i % 2), tilt = 3, heads = { 4, 3, 4 }, mouths = { 0, 0, 0 }, eyes = "closed", drip = i })
    end))
  end
  -- Gesti: sx / cx / dx = canta il corista di quel lato, tutti = cantano tutti quelli rimasti (forma 2: niente sx).
  -- cast: chi canta si accende, alza la testa e apre la bocca; act: canta, le note escono verso il suo lato.
  local HX = { 21, 32, 43 }
  local DIR = { { -1, -0.6 }, { 0, -1 }, { 1, -0.6 } }
  for form = 1, 2 do
    local voices = (form == 1) and { { "sx", { 1 } }, { "cx", { 2 } }, { "dx", { 3 } }, { "tutti", { 1, 2, 3 } } }
      or { { "cx", { 2 } }, { "dx", { 3 } }, { "tutti", { 2, 3 } } }
    for _, v in ipairs(voices) do
      local who = {}
      for _, k in ipairs(v[2]) do who[k] = true end
      anim("f" .. form .. "_cast_" .. v[1], 80, frames(6, function(g, i)
        local lit, heads, mouths = {}, {}, {}
        for k = 1, 3 do
          if who[k] then
            lit[k] = (i >= 4) and 2 or ((i >= 2) and 1 or 0)
            heads[k] = -math.min(2, i // 2)
            mouths[k] = ({ 1, 1, 2, 2, 3, 3 })[i]
          else lit[k], heads[k], mouths[k] = 0, 1, 0 end
        end
        cantoria(g, { form = form, dy = -1, lit = lit, heads = heads, mouths = mouths, drip = i })
      end))
      anim("f" .. form .. "_act_" .. v[1], 70, frames(4, function(g, i)
        local lit, heads, mouths, notes = {}, {}, {}, {}
        for k = 1, 3 do
          if who[k] then
            lit[k], heads[k], mouths[k] = 2, -2 - (i % 2), 3
            local mx, my = HX[k], 22 - 2 - (i % 2)
            for j = 1, i do
              local t = (j - 1) * 5 + 9
              notes[#notes + 1] = { math.floor(mx + DIR[k][1] * t + ((j % 2 == 0) and 1 or -1)), math.floor(my + DIR[k][2] * t * 0.9), (j == i) and "" or "b0" }
            end
          else lit[k], heads[k], mouths[k] = 0, 1, 0 end
        end
        cantoria(g, { form = form, dy = -2, lit = lit, heads = heads, mouths = mouths, notes = notes, drip = i })
      end))
    end
  end
  -- trans1: trema, il legno si spacca, un'asse cade, il corista di sinistra si spegne, gli altri si accendono.
  anim("trans1", 90, frames(10, function(g, i)
    local sh = (i % 2 == 0) and 1 or -1
    local form = (i >= 7) and 2 or 1
    cantoria(g, { form = form, dy = (i <= 6) and sh or -1, crack = i >= 4, drop = i >= 5, heads = { -2, -2, -2 }, mouths = { 2, 2, 2 }, eyes = (i >= 7) and "glow" or "open", drip = i })
    if i >= 5 and i <= 8 then
      local fy = 44 + (i - 5) * 4
      g.limb { x0 = 13, y0 = fy, x1 = 22, y1 = fy + 1 + i % 2, r = 1.6, butt = true, ramp = K.WOOD, k = 0.06 }
    end
    if i >= 7 then for k = 0, 2 do g.fxring(32 + (k - 1) * 11, 20, 6, 5, GLOW .. "60") end end
  end))
  -- death: i coristi salgono e svaniscono, la balconata cade e si rompe a terra.
  anim("death", 90, frames(10, function(g, i)
    if i <= 5 then
      cantoria(g, { form = 2, dy = (i - 1) * 3, tilt = i, crack = true, drop = true, heads = { -i * 2, -i * 2, -i * 2 }, mouths = { 2, 2, 2 }, eyes = "glow", gone = { i >= 3, i >= 4, i >= 5 }, drip = i })
      for k = 1, 3 do if i >= k + 2 then g.fxdisc(21 + (k - 1) * 11, 14 - i * 2, 3, 3, "#86d2b860") end end
    else
      local k = i - 6
      for _, l in ipairs { { 11, 56, 30, 55, 2 }, { 30, 56.4, 53, 55.6, 2.2 }, { 18, 49, 28, 54, 1.7 }, { 42, 49, 51, 54, 1.8 }, { 24, 53, 40, 52, 1.6 } } do
        g.limb { x0 = l[1], y0 = l[2], x1 = l[3], y1 = l[4], r = l[5], butt = true, mat = function(q) return (floor(q * 11) % 5 == 0) and K.GOLD or K.WOOD, 0 end }
      end
      g.poly({ { 33, 50 }, { 41, 51 }, { 40, 56 }, { 32, 55 } }, K.IVORY, function(_, y) return y % 2 == 0 and 0.8 or 0.5 end)
      if k <= 1 then g.fxdisc(32, 46 - k * 4, 3, 2, "#86d2b850") end
      g.fxdisc(32, 58, 20, 1, "#3f9fc070")
    end
  end))
  return A
end

-- ─── Uscita ─────────────────────────────────────────────────────────────

local function export(id, A)
  local cols = 0
  for _, a in ipairs(A) do cols = math.max(cols, #a.frames) end
  local sheet = Image(W * cols, H * #A, ColorMode.RGB)
  local index = { w = W, h = H, foot = FOOT, anims = {} }
  for r, a in ipairs(A) do
    for i, img in ipairs(a.frames) do sheet:drawImage(img, Point((i - 1) * W, (r - 1) * H)) end
    index.anims[a.name] = { row = r - 1, n = #a.frames, ms = a.ms }
  end
  sheet:saveAs(ROOT .. "godot/assets/anim/mini_" .. id .. ".png")
  local f = io.open(ROOT .. "godot/assets/anim/mini_" .. id .. ".json", "w")
  f:write(json.encode(index))
  f:close()
  return #A
end

local n1 = export("sagrestano", sagrestanoAnims())
local n2 = export("cantoria", cantoriaAnims())
print("mini-boss: sagrestano " .. n1 .. " animazioni, cantoria " .. n2 .. " animazioni")
