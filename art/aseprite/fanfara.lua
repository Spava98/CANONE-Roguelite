-- La Fanfara (docs/plan/boss-redesign.md §13), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Divise da parata senza nessuno dentro: un soldato solo, composto in ranghi. Celle 120×88, x = 0 al centro, y = 0 i piedi della
-- fila, 14 px sotto. Versi: e (di lato, a destra; la sinistra è specchiata), s (verso di noi), n (di spalle).
-- Animazioni: f1_/f2_ prima fila (mazziere e due trombe; 2 strappata), second_ seconda fila (grancassa e due ottoni),
-- f3_ grancassa da sola, trans1, death. Esce: art/aseprite/bosses/fanfara_gd.aseprite, godot/assets/anim/boss2_fanfara.png + .json
--       godot/assets/anim/fanfara_props.png  32×40: riga 0 strumenti a terra ×3 (spento, acceso, in piedi che suona)
--                                            riga 1 divisa che cade ×6, riga 2 divisa che si piega ×6
--                                            riga 3 come la 1 e riga 4 come la 2, ma col colbacco del mazziere; riga 3 cella 6: la mazza posata
--       godot/assets/anim/fanfara_solo.png   56×64, piedi a y 56: un musicista solo, per l'ultimo giro. Righe: tromba, tuba, mazziere (con la tromba);
--                                            colonne: passo e ×8, s ×8, n ×8, strumento alzato, ultima nota, si affloscia ×5
--       godot/assets/anim/fanfara_fx.png     8×8 ×2: nota d'ottone, passo

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, lerp, curve = K.hash, K.lerp, K.curve
local FW, FH, FOOT = 120, 88, 14
local BRASS, IRON, GOLD, IVORY, WINE, FIRE, WOOD = K.BRASS, K.BLACK, K.GOLD, K.IVORY, K.WINE, K.FIRE, K.WOOD

-- ─── Strumenti ───────────────────────────────────────────────────────────

local function bell(g, x, y, ang, r, lit)
  g.part()
  local c, s, ra = cos(ang), sin(ang), max(1.4, r * 0.45)
  for py = floor(y - r - 1), math.ceil(y + r + 1) do for px = floor(x - r - 1), math.ceil(x + r + 1) do
    local dx, dy = px + 0.5 - x, py + 0.5 - y
    local a, b = (dx * c + dy * s) / ra, (-dx * s + dy * c) / r
    local d = a * a + b * b
    if d < 1 then
      if d > 0.55 then g.set(px, py, BRASS, 0.86 - 0.2 * dy / r) elseif lit then g.set(px, py, FIRE, 1 - d * 0.5) else g.set(px, py, IRON, 0.06) end
    end
  end end
end
local function trumpet(g, x, y, ang, len, lit)
  local c, s = cos(ang), sin(ang)
  g.limb { x0 = x, y0 = y, x1 = x + c * len, y1 = y + s * len, r0 = 1, r1 = 1.6, ramp = BRASS, k = 0.1 }
  g.limb { x0 = x + c * 3 - s * 2, y0 = y + s * 3 + abs(c) * 2, x1 = x + c * (len - 4) - s * 2, y1 = y + s * (len - 4) + abs(c) * 2, r = 0.9, ramp = GOLD }
  g.limb { x0 = x + c * len, y0 = y + s * len, x1 = x + c * (len + 3), y1 = y + s * (len + 3), r0 = 1.6, r1 = 3.4, ramp = BRASS, k = 0.1 }
  bell(g, x + c * (len + 3.4), y + s * (len + 3.4), ang, 4.2, lit)
end
local function tuba(g, x, y, lit)
  g.ball { cx = x, cy = y, rx = 5.4, ry = 6.4, ramp = BRASS, k = 0.02 }
  g.ball { cx = x, cy = y, rx = 2.4, ry = 3.2, ramp = IRON, k = -0.1 }
  g.limb { x0 = x + 3, y0 = y - 3, x1 = x + 4, y1 = y - 14, r0 = 2, r1 = 3.6, ramp = BRASS, k = 0.06 }
  bell(g, x + 4.4, y - 16, -PI / 2 + 0.2, 6, lit)
end
-- Grancassa: cilindro di lato, pelle grande verso di noi (d = "s") o di taglio.
local function bass(g, x, y, r, d, hit)
  if d == "e" then
    g.lathe { cx = x, y0 = y - r, y1 = y + r, w = function(t) return 6 * math.sqrt(max(0, 1 - (t * 2 - 1) ^ 4)) + 1 end, mat = function(u, t)
      if abs(u) > 0.7 then return GOLD, 0.02 end
      if abs(((u + t * 3) * 3) % 1 - 0.5) < 0.09 then return IVORY, 0 end
      return WINE, 0.02
    end }
    g.ball { cx = x + 5, cy = y, rx = 2.6, ry = r - 1, ramp = IVORY, k = hit and 0.3 or 0.04 }
  else
    g.ball { cx = x, cy = y, rx = r, ry = r, ramp = GOLD, k = -0.04 }
    g.part()
    for j = -r, r do for i = -r, r do
      local dd = (i + 0.5) ^ 2 + (j + 0.5) ^ 2
      if dd < (r - 2) ^ 2 then
        local ring = abs(math.sqrt(dd) - (r - 5)) < 0.7
        g.set(floor(x + i), floor(y + j), ring and WINE or IVORY, ring and 0.5 or (hit and 0.96 - dd / (r * r) * 0.2 or 0.7 - (i + j) * 0.014))
      end
    end end
    -- Stemma: una piazza con la strada che le gira attorno, interrotta.
    for a = 0, 20 do local q = a / 24 * 2 * PI + 1.9 g.px(floor(x + cos(q) * 4), floor(y + sin(q) * 4), "#a02c3c") end
  end
end

-- ─── Un soldato vuoto ────────────────────────────────────────────────────

-- P: st (fase del passo 0–1, nil fermo), pose ("marcia", "alza", "suona", "corre", "fermo", "ascolta"), kind ("tromba", "mazza",
-- "tuba", "cassa"), torn, dy, lean, lit, hit, look, mace (altezza della mazza)
local function soldier(g, x, y, d, P)
  local tall = P.kind == "mazza" or P.tall
  local big = tall and 3 or 0
  local st = P.st
  local dy = (P.dy or 0) - (st and abs(sin(st * 2 * PI)) * 1.6 or 0)
  local lean = P.lean or 0
  local hip, top = y - 11, y - 25 - big + dy
  local fwd = d == "e" and 1 or 0
  -- Gambe: calzoni chiari, ghette, passo dell'oca.
  for _, s in ipairs { -1, 1 } do
    local a = st and sin(st * 2 * PI + (s > 0 and 0 or PI)) or 0
    local hx, fx, fy = x + (1 - fwd) * s * 2.6, x + (1 - fwd) * s * 3, y - 1
    if st then
      if d == "e" then fx, fy = x + a * (P.pose == "corre" and 8 or 5.5), y - 1 - max(0, a) * (P.pose == "corre" and 5 or 3)
      else fy = y - 1 - max(0, a) * 4 end
    elseif d == "e" then fx = x + s * 1.6 end
    g.limb { x0 = hx, y0 = hip + dy * 0.4, x1 = fx, y1 = fy - 2, r0 = 2.6, r1 = 1.9, ramp = IVORY, k = s > 0 and -0.04 or -0.18 }
    g.limb { x0 = fx - 0.4, y0 = fy, x1 = fx + (d == "e" and 2.6 or 0), y1 = fy + 0.2, r = 1.7, ramp = IRON, k = 0.16 }
  end
  local sw = st and sin(st * 2 * PI) or 0
  local shx = d == "e" and 1.5 or 6.2
  local function arm(s, hx, hy, k)
    if P.torn and s < 0 and P.kind ~= "mazza" and d ~= "e" then
      -- Una manica vuota, che penzola.
      g.limb { x0 = x + lean + s * shx, y0 = top + 4, x1 = x + lean + s * (shx + 2), y1 = top + 12, r0 = 2.2, r1 = 1.4, ramp = WINE, k = -0.14 }
      return
    end
    F.arm(g, { x0 = x + lean + s * shx, y0 = top + 3.6, x1 = hx, y1 = hy, r = 2.3, r1 = 1.8, ramp = WINE, cuff = GOLD, hand = IVORY, hr = 1.8, bend = s * 1.4, bendy = 1, k = k })
  end
  local cx = x + lean
  local blow, raise = P.pose == "suona", P.pose == "alza"
  local function gear(front)
    if P.kind == "tromba" then
      if blow or raise then
        local ang = d == "e" and (raise and -0.9 or -0.12) or (d == "s" and (raise and -0.4 or 0.9) or -1.2)
        if d == "e" then arm(-1, cx + 8, top + 1, -0.2) end
        trumpet(g, cx + (d == "e" and 4 or 2), top - 3, ang, 10, P.lit)
        arm(1, cx + (d == "e" and 9 or 7), top + (d == "e" and 0 or 1))
        if d ~= "e" then arm(-1, cx - 1, top + 2) end
      else
        arm(-1, cx + (d == "e" and -sw * 5 or -7.5), top + 13 + (d ~= "e" and sw * 2 or 0), -0.16)
        trumpet(g, cx + (d == "e" and 3 or 5), top + 12, d == "e" and -1.1 or -1.9, 8, false)
        arm(1, cx + (d == "e" and 3 or 7), top + 10)
      end
    elseif P.kind == "tuba" then
      tuba(g, cx + (d == "e" and 3 or 1), top + 8, P.lit)
      arm(-1, cx - (d == "e" and 0 or 5), top + 10, -0.1) arm(1, cx + 6, top + 8)
    elseif P.kind == "cassa" then
      local bx = d == "e" and cx + 9 or cx
      if front then bass(g, bx, top + 9, P.solo and 12 or 10, d, P.hit) end
      local up = P.beat or 0
      arm(-1, cx - 10, top + 8 - up * 9, -0.06) arm(1, cx + (d == "e" and 15 or 11), top + 8 - (P.beat2 or up) * 9)
      for _, s in ipairs { -1, 1 } do
        local hx, hy = s < 0 and cx - 11 or cx + (d == "e" and 16 or 12), top + 8 - (s < 0 and up or (P.beat2 or up)) * 9
        g.limb { x0 = hx, y0 = hy, x1 = hx - s * 2, y1 = hy - 5, r = 0.9, ramp = WOOD, k = 0.2 }
        g.ball { cx = hx - s * 2.4, cy = hy - 6, rx = 2.6, ry = 2.4, ramp = IVORY }
      end
    elseif P.kind == "none" then
      arm(-1, cx - 8, top + 13, -0.16) arm(1, cx + 8, top + 13)
    else
      -- La mazza: asta d'ebano, pomo d'oro, cordoni.
      local m = P.mace or 0
      local hx, hy = cx + (d == "e" and 7 or 9), top + 8 - m * 15
      arm(-1, cx - (d == "e" and 2 or 8), top + 12 + sw, -0.16)
      local tilt = (d == "e" and 0.24 or 0.1) + (P.tilt or 0)
      local ax, ay = sin(tilt), -cos(tilt)
      g.limb { x0 = hx - ax * 12, y0 = hy - ay * 12, x1 = hx + ax * 12, y1 = hy + ay * 12, r = 1.1, mat = function(q) if floor(q * 9) % 3 == 0 then return GOLD, 0.1 end return IRON, 0.2 end }
      g.ball { cx = hx + ax * 14, cy = hy + ay * 14, rx = 3.6, ry = 3.6, ramp = GOLD, k = 0.1 }
      g.px(hx + ax * 14 - 1, hy + ay * 14 - 1, "#fffbe0")
      arm(1, hx, hy)
    end
  end
  if d == "n" then gear(true) end
  -- Giubba: alamari d'oro, bandoliera bianca. Sotto non c'è niente: dagli strappi si vede il buio.
  g.lathe { cx = function(t) return cx - lean * t end, y0 = top, y1 = hip + 3, w = curve { { 0, 4.6 }, { 0.2, d == "e" and 5.4 or 7.2 }, { 0.6, d == "e" and 4.6 or 5.6 }, { 1, d == "e" and 5.4 or 6.6 } }, yaw = d == "e" and 0.7 or 0, mat = function(u, t, px, py)
    if P.torn and hash(floor((u + 4) * 3), floor(t * 5), floor(x) % 7 + 3) > 0.8 and t > 0.3 then return IRON, -0.2 end
    if P.torn and t > 0.86 and hash(px // 2, 5) > 0.5 then return nil end
    if d == "n" then if abs(u + t * 1.1 - 0.5) < 0.12 then return IVORY, 0 end return WINE, F.folds(u, t, 4, 0.12) - 0.04 end
    if t > 0.62 and t < 0.7 then return IVORY, 0.02 end
    if abs(u) < 0.5 and t < 0.6 and floor(t * 14) % 2 == 0 then return GOLD, 0 end
    if abs(u - 0.1) < 0.07 and t < 0.6 then return GOLD, 0.14 end
    return P.kind == "mazza" and WINE or WINE, F.folds(u, t, 4, 0.1) + (P.kind == "mazza" and 0.08 or 0)
  end }
  for _, s in ipairs { -1, 1 } do if d ~= "e" or s > 0 then
    local ex = cx + s * (d == "e" and 0 or 6.6)
    g.ball { cx = ex, cy = top + 1.8, rx = 2.9, ry = 1.7, ramp = GOLD, k = 0.06 }
    for q = -1, 1 do g.px(ex + q * 1.6, top + 4, "#dba441", true) end
  end end
  -- Testa: colletto, buio, due braci. Elmo d'ottone col pennacchio (colbacco per il mazziere).
  local hx, hy = cx + (P.look or 0) + (d == "e" and 1 or 0), top - 4.6
  g.ball { cx = hx, cy = hy + 1, rx = 4, ry = 4.2, ramp = IRON, k = -0.34 }
  if d ~= "n" then
    local c = P.dead and "#262e4a" or "#ffb040"
    local ex = d == "e" and 2 or 0
    if P.dead then elseif d == "e" then g.px(hx + 2, hy + 1, c) g.fxp(hx + 2, hy + 1, c) else g.px(hx - 2, hy + 1, c) g.px(hx + 1, hy + 1, c) end
  end
  if tall then
    g.lathe { cx = hx, y0 = hy - 13, y1 = hy - 0.6, w = curve { { 0, 3.6 }, { 0.3, 5.2 }, { 1, 5 } }, mat = function(u, t, px, py) if t > 0.86 then return GOLD, 0.02 end return IRON, 0.14 + (hash(px, py, 3) - 0.5) * 0.2 end }
    if d ~= "n" then g.ball { cx = hx + (d == "e" and 2 or 0), cy = hy - 5, rx = 1.8, ramp = GOLD, k = 0.16 } end
    g.limb { x0 = hx, y0 = hy - 12, x1 = hx - 1 - sw, y1 = hy - 18, r0 = 1.4, r1 = 2.2, ramp = IVORY }
  else
    g.lathe { cx = hx, y0 = hy - 5.4, y1 = hy + 0.4, w = curve { { 0, 2.2 }, { 0.5, 4.8 }, { 0.8, 5 }, { 1, 5.8 } }, ramp = BRASS, k = 0.06 }
    local pl = P.torn and hash(floor(x), 9) > 0.5
    if not pl then g.limb { x0 = hx, y0 = hy - 5, x1 = hx - (d == "e" and 3 or 0) - sw, y1 = hy - 11, r0 = 1.2, r1 = 2, ramp = P.kind == "cassa" and IVORY or WINE, k = 0.12 } end
  end
  if d ~= "n" then gear(true) end
  if P.torn and st and hash(floor(x), floor(st * 8)) > 0.6 then g.fxp(cx - 4, top + 8, "#ffcf5c") end
end

-- Ranghi: dove sta ciascuno rispetto al centro della fila (x, y), da dietro in avanti.
local RANK = { e = { { "tromba", -5, -13 }, { "mazza", 14, 0 }, { "tromba", -8, 12 } }, s = { { "tromba", -16, -5 }, { "tromba", 16, -5 }, { "mazza", 0, 7 } }, n = { { "mazza", 0, -9 }, { "tromba", -16, 4 }, { "tromba", 16, 4 } } }
local RANK2 = { e = { { "tuba", -8, -13 }, { "cassa", 9, 0 }, { "tuba", -12, 12 } }, s = { { "tuba", -17, -5 }, { "tuba", 17, -5 }, { "cassa", 0, 7 } }, n = { { "cassa", 0, -9 }, { "tuba", -17, 4 }, { "tuba", 17, 4 } } }
local function rank(g, R, d, fn)
  for i, m in ipairs(R[d]) do
    local P = fn(m[1], i) or {}
    P.kind = m[1]
    soldier(g, m[2] + (P.ox or 0), m[3] + (P.oy or 0), d, P)
  end
end

-- ─── Animazioni ──────────────────────────────────────────────────────────

local ANIMS = {}
local function add(name, n, ms, fn)
  local fr = {}
  for i = 0, n - 1 do local g = F.cell(FW, FH, { foot = FOOT, amp = 0.5 }) fn(g, i, n > 1 and i / (n - 1) or 0) fr[#fr + 1] = g.image() end
  ANIMS[#ANIMS + 1] = { name = name, frames = fr, ms = ms }
end
for form = 1, 2 do
  local torn = form == 2
  for _, d in ipairs { "e", "s", "n" } do
    local p = "f" .. form .. "_"
    -- Otto fotogrammi in due battiti: un passo a battito, tutti insieme (in fase 2 non più).
    add(p .. "marcia_" .. d, 8, 125, function(g, i) rank(g, RANK, d, function(k, m) return { st = i / 8 + (torn and m * 0.13 or 0), torn = torn, mace = k == "mazza" and 0.2 + 0.2 * sin(i / 4 * 2 * PI) or 0 } end) end)
    add(p .. "mira_" .. d, 4, 125, function(g, i) rank(g, RANK, d, function(k, m) return { st = i / 4, torn = torn, pose = "alza", lit = i > 1, mace = 0.6 } end) end)
    add(p .. "suona_" .. d, 4, 80, function(g, i) rank(g, RANK, d, function(k, m) return { st = i / 4, torn = torn, pose = "suona", lit = true, mace = i % 2 == 0 and 1 or 0.7, lean = d == "e" and 1 or 0 } end) end)
    add(p .. "gira_" .. d, 4, 150, function(g, i, k) rank(g, RANK, d, function(kd, m) return { torn = torn, mace = k * 1.2, dy = i * 0.5, lean = d == "e" and -k * 2 or 0, tilt = -k * 0.3 } end) end)
    add(p .. "corre_" .. d, 4, 60, function(g, i) rank(g, RANK, d, function(kd, m) return { st = i / 4 + m * 0.1, pose = "corre", torn = torn, mace = 0.7, tilt = 0.9, lean = d == "e" and 3 or 0, dy = 1 } end)
      for q = 0, 5 do g.fxline(d == "e" and -34 - q * 3 or (q - 2.5) * 10, d == "e" and (q - 2.5) * 7 - 8 or (d == "s" and -44 or 6) + q % 2 * 3, (d == "e" and -34 - q * 3 or (q - 2.5) * 10) + (d == "e" and 7 or 0), (d == "e" and (q - 2.5) * 7 - 8 or (d == "s" and -44 or 6) + q % 2 * 3) + (d == "e" and 0 or 6), "#b4924c") end
    end)
  end
  add("f" .. form .. "_spent", 6, 150, function(g, i)
    local b = sin(i / 6 * 2 * PI)
    rank(g, RANK, "s", function(k, m) return { torn = torn, dy = 1 + (i + m) % 3 * 0.8, ox = (m - 2) * -2 + b, look = (m % 2 == 0 and 1 or -1) * (i < 3 and 1 or -1), mace = 0 } end)
  end)
  -- Ascolta: tutti voltati dalla stessa parte (la vista specchia), mazza bassa.
  add("f" .. form .. "_ascolta", 4, 200, function(g, i) rank(g, RANK, "s", function(k, m) return { torn = torn, look = 1.6, lean = 1.4, mace = -0.2, dy = (i % 2) * 0.5 } end) end)
end
for _, d in ipairs { "e", "s", "n" } do
  add("second_marcia_" .. d, 8, 125, function(g, i) rank(g, RANK2, d, function(k, m) return { st = i / 8 + m * 0.1, torn = true, beat = max(0, sin(i / 8 * 2 * PI)), beat2 = max(0, -sin(i / 8 * 2 * PI)) } end) end)
  add("second_suona_" .. d, 4, 80, function(g, i) rank(g, RANK2, d, function(k, m) return { st = i / 4, torn = true, lit = true, beat = i % 2, beat2 = 1 - i % 2, hit = i % 2 == 0 } end) end)
  add("second_corre_" .. d, 4, 60, function(g, i) rank(g, RANK2, d, function(k, m) return { st = i / 4 + m * 0.1, pose = "corre", torn = true, lean = d == "e" and 3 or 0, dy = 1, beat = 0.6 } end) end)
end
-- La grancassa da sola.
local function drummer(g, P) P.kind = "cassa" P.solo = true P.torn = true soldier(g, P.ox or 0, P.oy or 4, P.d or "e", P) end
add("f3_marcia", 8, 125, function(g, i) drummer(g, { st = i / 8, beat = max(0, sin(i / 4 * 2 * PI)) * 0.4, beat2 = max(0, -sin(i / 4 * 2 * PI)) * 0.4 }) end)
add("f3_carica", 4, 100, function(g, i, k) drummer(g, { st = i / 8, beat = k * 1.5, beat2 = k * 1.5, lean = -k * 2 }) end)
add("f3_batte", 4, 90, function(g, i) drummer(g, { st = i / 4, beat = i == 0 and 0 or i * 0.3, beat2 = i == 0 and 0 or 0.4, hit = i < 2, lean = 1 })
  if i == 0 then g.fxring(14, -12, 9, 12, "#ffe9a0", 0.3) end end)
add("f3_cerca", 6, 180, function(g, i) drummer(g, { d = i % 6 < 3 and "s" or "e", look = ({ -2, -2, 2, 0, 1, 0 })[i + 1], beat = 0, dy = 1 }) end)
add("f3_ascolta", 4, 200, function(g, i) drummer(g, { d = "s", look = 2, lean = 1.4, beat = 0.2, dy = i % 2 * 0.5 }) end)
-- Cambio 1: il mazziere cerca la freccia (0–5), la fila dietro gli va addosso (6–7), elmi storti e strappi.
add("trans1", 14, 131, function(g, i)
  rank(g, RANK, "s", function(k, m) return { torn = i > 7, look = k == "mazza" and (i % 4 < 2 and -2 or 2) or (i > 5 and (m % 2 * 4 - 2) or 0), mace = k == "mazza" and (i < 6 and 0.2 or max(0, 1 - (i - 6) * 0.3)) or 0,
    ox = i == 6 and 3 or (i == 7 and -2 or 0), oy = i == 6 and 3 or 0, dy = i > 5 and i < 9 and 2 or 0 } end)
  if i == 6 or i == 7 then for q = 0, 7 do local a = q / 8 * 2 * PI g.fxline(cos(a) * 20, -20 + sin(a) * 14, cos(a) * 27, -20 + sin(a) * 19, "#ffe9a0") end end
end)
-- Morte: marcia piano (0–5), alza il mazzuolo (6–8), alt (9–11), si piega con la grancassa davanti (12–17).
add("death", 18, 150, function(g, i)
  if i < 6 then drummer(g, { d = "s", st = i / 6, beat = 0 })
  elseif i < 9 then drummer(g, { d = "s", beat = (i - 5) * 0.55, beat2 = 0 })
  elseif i < 12 then drummer(g, { d = "s", beat = 0, beat2 = 0, look = 0 })
  else
    local k = (i - 11) / 6
    if k < 0.9 then drummer(g, { d = "s", beat = 0, dy = k * 12, dead = k > 0.4 }) end
    if k >= 0.9 then
      g.lathe { cx = 0, y0 = -5, y1 = 4, w = function() return 11 end, mat = function(u, t) if floor(t * 3) % 2 == 1 then return GOLD, 0 end return WINE, 0.05 end }
      bass(g, 0, -13, 11, "s", false)
      g.lathe { cx = 16, y0 = -3, y1 = 4, w = curve { { 0, 2 }, { 0.6, 5 }, { 1, 6 } }, ramp = BRASS, k = 0.08 }
    end
  end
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
  spr.layers[1].name = "fanfara"
end)
spr:saveAs(ROOT .. "art/aseprite/bosses/fanfara_gd.aseprite")
spr:close()
sheet:saveAs(ANIM .. "boss2_fanfara.png")
local out = io.open(ANIM .. "boss2_fanfara.json", "w")
out:write(string.format('{"w":%d,"h":%d,"foot":%d,"still":[24,6,72,82,72],"anims":{%s}}\n', FW, FH, FH - FOOT, table.concat(parts, ",")))
out:close()

local function colback(g, x, y0, y1)
  g.lathe { cx = x, y0 = y0, y1 = y1, w = curve { { 0, 3 }, { 0.3, 5 }, { 1, 5 } }, mat = function(u, t, px, py) if t > 0.8 then return GOLD, 0.02 end return IRON, 0.16 + (hash(px, py, 3) - 0.5) * 0.2 end }
end
local props = Image(32 * 9, 40 * 5, ColorMode.RGB)
for kind = 0, 2 do for s = 0, 2 do
  local g = K.canvas(32, 40, { ox = 16, oy = 32 })
  if s < 2 then
    if kind == 0 then trumpet(g, -9, 0, 0.12, 13, s == 1) elseif kind == 1 then trumpet(g, -11, -1, -0.08, 17, s == 1) g.limb { x0 = -9, y0 = 3, x1 = 4, y1 = 2, r = 0.9, ramp = GOLD } else tuba(g, -2, -3, s == 1) end
  else
    if kind == 0 then trumpet(g, -5, -6, -0.8, 13, true) elseif kind == 1 then trumpet(g, -7, -5, -0.7, 17, true) else tuba(g, -2, -9, true) end
  end
  if s > 0 then g.fxring(0, -2, 13, 6, "#ffcf5c90", 0.4) end
  props:drawImage(g.image(), Point((kind * 3 + s) * 32, 0))
end end
for tall = 0, 1 do for i = 0, 5 do
  -- La divisa cade: il buio esce, resta la stoffa.
  local g = K.canvas(32, 40, { ox = 16, oy = 34 })
  local k = i / 5
  if i < 3 then soldier(g, 0, 0, "s", { kind = "none", torn = true, dy = k * 14, dead = i > 1, pose = "fermo", tall = tall == 1 })
  else
    g.ball { cx = 0, cy = -3 + (i - 3), rx = 9 + i * 0.4, ry = 5 - (i - 3) * 0.8, mat = function(u, v) if abs(u - v * 0.5) < 0.1 then return GOLD, 0 end return WINE, F.folds(u, v, 5, 0.3) end }
    g.limb { x0 = -8, y0 = 1, x1 = 6, y1 = 2, r = 1.8, ramp = IVORY, k = -0.1 }
    if tall == 1 then colback(g, 7 + (i - 3) * 1.4, -9 + (i - 3) * 1.5, -0.4 + (i - 3) * 1.2)
    else g.lathe { cx = 7 + (i - 3) * 1.4, y0 = -6 + (i - 3) * 1.5, y1 = -0.4 + (i - 3) * 1.2, w = curve { { 0, 2 }, { 0.6, 4.6 }, { 1, 5.4 } }, ramp = BRASS, k = 0.06 } end
  end
  props:drawImage(g.image(), Point(i * 32, 40 + tall * 80))
  -- Si piega: dal mucchio a un quadrato stirato, con l'elmo sopra.
  local h = K.canvas(32, 40, { ox = 16, oy = 34 })
  local w = lerp(9.6, 8, k)
  h.lathe { cx = 0, y0 = lerp(-4, -7, k), y1 = 3, w = function(t) return w * lerp(math.sqrt(max(0, 1 - (t * 2 - 1) ^ 2)), 1, k) + 0.5 end, mat = function(u, t)
    if k > 0.5 and floor(t * 4) % 2 == 1 and abs(u) < 0.96 then return IVORY, -0.02 end
    if abs(u) < 0.12 then return GOLD, 0.04 end
    return WINE, 0.04 + F.folds(u, t, 5, 0.3 * (1 - k)) end }
  if tall == 1 then colback(h, lerp(9, 0, k), lerp(-6, -17, k) - sin(k * PI) * 5, lerp(2.6, -7.4, k) - sin(k * PI) * 5)
  else h.lathe { cx = lerp(9, 0, k), y0 = lerp(-3, -14, k) - sin(k * PI) * 5, y1 = lerp(2.6, -7.4, k) - sin(k * PI) * 5, w = curve { { 0, 2 }, { 0.6, 4.6 }, { 1, 5.4 } }, ramp = BRASS, k = 0.08 } end
  props:drawImage(h.image(), Point(i * 32, 80 + tall * 80))
end end
do -- La mazza, posata.
  local g = K.canvas(32, 40, { ox = 16, oy = 32 })
  g.limb { x0 = -12, y0 = 2, x1 = 9, y1 = -1, r = 1.1, mat = function(q) if floor(q * 9) % 3 == 0 then return GOLD, 0.1 end return IRON, 0.2 end }
  g.ball { cx = 11, cy = -1.4, rx = 3.6, ry = 3.6, ramp = GOLD, k = 0.1 }
  props:drawImage(g.image(), Point(6 * 32, 120))
end
props:saveAs(ANIM .. "fanfara_props.png")

-- L'ultimo giro: un musicista solo. Il passo è stanco: testa bassa, si guarda attorno.
local solo = Image(56 * 31, 64 * 3, ColorMode.RGB)
for row, who in ipairs { { "tromba" }, { "tuba" }, { "tromba", true } } do
  local function cell(col, d, P)
    local g = K.canvas(56, 64, { ox = 28, oy = 56, amp = 0.5 })
    P.kind, P.tall, P.torn = who[1], who[2], true
    soldier(g, 0, 0, d, P)
    solo:drawImage(g.image(), Point(col * 56, (row - 1) * 64))
  end
  for n, d in ipairs { "e", "s", "n" } do for i = 0, 7 do cell((n - 1) * 8 + i, d, { st = i / 8, lean = d == "e" and 1 or 0, look = d ~= "e" and sin(i / 8 * 2 * PI) * 1.4 or 0 }) end end
  cell(24, "s", { pose = "alza", lit = false, dy = 1 })
  cell(25, "s", { pose = "suona", lit = true, dy = -1, look = -1 })
  -- Si affloscia: lo strumento è già a terra (lo disegna il gioco), le braci si spengono, la stoffa scende su se stessa.
  local kind = who[1]
  who[1] = "none"
  for i, dy in ipairs { 2, 7, 14 } do cell(25 + i, "s", { dy = dy, look = i - 2, dead = i > 1, lean = i - 1 }) end
  who[1] = kind
  for i = 0, 1 do
    local g = K.canvas(56, 64, { ox = 28, oy = 56, amp = 0.5 })
    local top = -17 + i * 6
    g.limb { x0 = -7, y0 = -1, x1 = 6, y1 = 0, r = 1.8, ramp = IVORY, k = -0.1 }
    g.lathe { cx = 0, y0 = top, y1 = 0, w = curve { { 0, 4 }, { 0.4, 7 + i }, { 1, 9 + i } }, mat = function(u, t) if abs(u - t * 0.3) < 0.1 then return GOLD, 0 end return WINE, F.folds(u, t, 5, 0.3) end }
    if who[2] then colback(g, 3 + i * 3, top - 9 + i * 2, top + 1 + i * 2)
    else g.lathe { cx = 3 + i * 3, y0 = top - 5 + i * 2, y1 = top + 1 + i * 2, w = curve { { 0, 2 }, { 0.6, 4.6 }, { 1, 5.4 } }, ramp = BRASS, k = 0.06 } end
    solo:drawImage(g.image(), Point((29 + i) * 56, (row - 1) * 64))
  end
end
solo:saveAs(ANIM .. "fanfara_solo.png")

local fx = Image(16, 8, ColorMode.RGB)
local ART = { { "...kk...", "..kwwk..", ".kwyyrk.", "kwyyrrdk", "kyyrrrdk", ".krrrdk.", "..kddk..", "...kk..." }, { "..kkkk..", ".kwwrrk.", ".kwrrdk.", "..krdk..", ".kkkkkk.", ".krrddk.", ".kkddkk.", "..kkkk.." } }
for n, rows in ipairs(ART) do for y, row in ipairs(rows) do for x = 1, 8 do
  local c = ({ k = "#080a14", w = "#fff6e0", y = "#ffb86c", r = "#ff6a7a", d = "#b8304c" })[row:sub(x, x)]
  if c then local q = K.col(c) fx:drawPixel((n - 1) * 8 + x - 1, y - 1, app.pixelColor.rgba(q[1], q[2], q[3], 255)) end
end end end
fx:saveAs(ANIM .. "fanfara_fx.png")
return #ANIMS .. " animazioni della Fanfara, foglio " .. sheet.width .. "x" .. sheet.height
