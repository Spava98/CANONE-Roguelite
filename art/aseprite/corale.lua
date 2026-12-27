-- Il Corale Affogato rifatto (docs/plan/boss-redesign.md, sezione 6), generato in Aseprite headless:
--   aseprite.exe -b --script art/aseprite/corale.lua
-- Il libro corale (antifonario) annegato, 64×64 in celle 80×72, resa della schermata iniziale (lume_kit.lua)
-- come organaro.lua e acquasantiera.lua.
-- Tre forme: 1 aperto sul leggio a pellicano, 2 in volo con le pagine come ali, 3 rilegatura spezzata e pagine in orbita.
-- Per forma: idle, cast_/act_ per gesto (canta, batte, chiama, amen), spent. Poi trans1, trans2, death.
-- Esce: art/aseprite/bosses/corale_gd.aseprite, godot/assets/anim/boss2_corale.png + .json,
--       godot/assets/anim/corale_stalls.png (stalli 32×96: sinistra/destra × spenti/accesi),
--       godot/assets/anim/corale_fx.png (8×8: punctum, virga, pagina, chiave di do; leggio caduto 48×20 da y=8).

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

local RUBRIC, GLOWR = "#d0504a", "#f0926c"
local INKC, PAGE = "#1a0818", "#fffbe0"
local WATER, WATER2, FOAM = "#2b7590", "#86cfcf", "#f6fbe6"
local MARBLE2, VEIN = "#f1e6c0", "#1a0818"   -- per crumble(): pergamena e inchiostro
local INK = K.INK

local function canvas(W, H, ox, oy) return F.flat(K.canvas(W or FW, H or FH, { ox = ox or OX, oy = oy or OY, amp = 0.62 })) end

local CX = 32

-- Una pagina: trapezio di pergamena tra il dorso (sx) e il bordo (ex), con 4 linee rosse e neumi neri.
-- lift: quanto il bordo esterno si alza (pagina che si gonfia); top/bot: altezza al dorso.
local function page(g, sx, ex, top, bot, lift, f, seed, wet)
  local n = abs(ex - sx)
  local dir = ex > sx and 1 or -1
  g.part()
  for i = 0, n do
    local u = i / max(1, n)
    local x = floor(sx + dir * i + 0.5)
    local t0 = floor(top - floor(lift * u * u + 0.5) + floor(u * 2) - 1.6 * sin(u * 3.1) + 0.5)
    local b0 = floor(bot - floor(lift * u * u * 0.6 + 0.5) - 1.6 * sin(u * 3.1) + 0.5)
    local h = b0 - t0
    for y = t0, b0 do
      local j = y - t0
      -- La carta si gonfia: chiara al centro, in ombra al dorso; il taglio è dorato.
      local v = 0.62 + 0.26 * sin(u * 3.1) - (i < 3 and (3 - i) * 0.14 or 0) + (dir < 0 and 0.06 or -0.06)
      local r2 = K.IVORY
      if u > 0.95 or j >= h - 1 then r2, v = K.GOLD, 0.5 + ((x + y) % 2) * 0.16 end
      if wet and hash(floor(x / 3), floor(y / 3), seed) > 0.8 then v = v - 0.2 end
      g.set(x, y, r2, v)
    end
    -- Quattro linee rosse del rigo, neumi quadrati, il testo sotto.
    if i > 3 and u < 0.88 and h > 9 then
      for l = 1, 4 do g.px(x, t0 + floor(h * l / 6.2), l % 2 == 1 and "#d0504a" or "#e07a68") end
      if h > 14 and i % 5 ~= 0 then g.px(x, b0 - 3, "#84706c") end
      if (i + seed) % 4 == 1 and not (dir < 0 and u > 0.6) then
        local l = 1 + floor(hash(i, seed) * 4)
        local ny = t0 + floor(h * l / 6.2) - 1
        g.px(x, ny, INKC) g.px(x + 1, ny, INKC) g.px(x, ny + 1, INKC) g.px(x + 1, ny + 1, INKC) if i % 3 == 0 then g.px(x + 1, ny + 2, INKC) g.px(x + 1, ny + 3, INKC) end
      end
    end
  end
end

-- Capolettera miniato: una «O» d'oro e lapislazzuli che è l'occhio del libro. look: 0 chiuso, 1 socchiuso, 2 aperto.
local function initial(g, x, y, look)
  g.plate(x - 3, y - 3, 8, 8, K.NAVY, 0.5, function(_, _, a, b)
    if a == 0 or b == 0 or a == 7 or b == 7 then return K.GOLD, 0.2 end
    if (a + b) % 5 == 0 then return K.WINE, 0.1 end
  end)
  for _, d in ipairs { { 0, -2 }, { 1, -2 }, { -1, -1 }, { 2, -1 }, { -2, 0 }, { 3, 0 }, { -2, 1 }, { 3, 1 }, { -1, 2 }, { 2, 2 }, { 0, 3 }, { 1, 3 } } do g.px(x + d[1], y + d[2], d[2] < 1 and "#ffe9a0" or "#dba441") end
  for a = 0, 1 do for b = -1, 2 do g.px(x + a, y + b, INKC) end end
  if look == 0 then g.line(x - 1, y + 1, x + 2, y + 1, "#7a5228")
  else for b = 0, 1 do g.px(x - 1, y + b, INKC) g.px(x + 2, y + b, INKC) g.px(x, y + b, look == 2 and "#ffdcae" or "#a02c3c") g.px(x + 1, y + b, look == 2 and "#f0926c" or "#6c1a34") end end
  if look == 2 then g.haze(x + 1, y + 1, 8, 8, "#d0504a50", 0.7) g.fxp(x, y, "#fffbe0") end
end

-- Il libro aperto: copertina di cuoio con cantonali e borchie, due pagine, dorso al centro. open: 0..1, fan: pagine sollevate.
local function book(g, cx, cy, form, f, opt)
  opt = opt or {}
  local open = opt.open or 1
  local lift = opt.lift or 0
  local w = floor(14 + 12 * open)
  local wet = form >= 2
  for side = -1, 1, 2 do
    local x1 = cx + side * (w + 3)
    g.poly({ { cx, cy - 7 }, { x1, cy - 9 - lift }, { x1, cy + 13 - floor(lift * 0.6) }, { cx, cy + 14 } }, K.WINE, function(x, y) return 0.4 - side * 0.06 + (hash(x, y) - 0.5) * 0.08 end)
    for _, c in ipairs { { x1 - side * 1.5, cy - 7 - lift }, { x1 - side * 1.5, cy + 11 - floor(lift * 0.6) } } do g.ball { cx = c[1], cy = c[2], rx = 2.6, ry = 2.4, ramp = K.GOLD, k = 0.08 } g.px(c[1] - 0.5, c[2] - 0.5, "#a02c3c") end
  end
  -- Tre fogli sotto, per lo spessore.
  for k = 3, 1, -1 do for side = -1, 1, 2 do page(g, cx + side, cx + side * (w + 0.5 - k * 0.4), cy - 8 + k * 0.4, cy + 10 + k * 0.8, lift, f, 20 + k, false) end end
  page(g, cx - 1, cx - w, cy - 8, cy + 10, lift, f, 3, wet)
  page(g, cx + 1, cx + w, cy - 8, cy + 10, lift, f, 7, wet)
  local look = opt.look or 1
  if open > 0.7 then initial(g, cx - w + 6, cy - 4 - floor(lift * 0.55), look) end
  -- Pagine che si sollevano: ventaglio dal dorso.
  for k = (opt.fan or 0), 1, -1 do
    local side = (k % 2 == 0) and 1 or -1
    local ang = 1.2 + k * 0.25
    local len = w - 4
    local dx, dy = side * cos(ang), -sin(ang)
    g.poly({ { cx + dy * 3, cy + 4 }, { cx + dx * len - 3, cy + 4 + dy * len }, { cx + dx * len + 4, cy + 3 + dy * len + side }, { cx - dy * 3, cy + 5 } }, K.IVORY, function(x, y)
      local q = floor(((x - cx) * dx + (y - cy - 4) * dy))
      return 0.78 - k * 0.04 - ((q % 4 == 0 and q > 4) and 0.3 or 0)
    end)
  end
  -- Dorso con le nervature e i segnalibri.
  g.limb { x0 = cx, y0 = cy - 9, x1 = cx, y1 = cy + 14, r = 1.7, mat = function(s2) return (floor(s2 * 12) % 4 == 0) and K.GOLD or K.WINE, 0.08 end }
  for j = 0, 9 do g.px(cx + 3 + floor(sin(j * 0.6 + f * 0.7) + 0.5), cy + 13 + j, j == 9 and "#f0926c" or "#a02c3c") g.px(cx + 4 + floor(sin(j * 0.6 + f * 0.7) + 0.5), cy + 13 + j, "#d0504a")
    if j < 7 then g.px(cx - 4 + floor(sin(j * 0.6 + f * 0.7 + 1) + 0.5), cy + 13 + j, "#dba441") end end
  if form >= 2 then
    for s2 = 0, 4 do local y = cy + 14 + (f * 2 + s2 * 3) % 9 g.fxp(cx - 14 + s2 * 7, y, "#6c1a34") g.fxp(cx - 14 + s2 * 7, y + 1, INKC) end
    F.weed(g, cx - w, cy + 10, 8, f * 0.7) F.weed(g, cx + w - 2, cy + 10, 11, f * 0.7 + 2)
  end
end

-- Leggio d'ottone a pellicano: colonna tornita, base, e il pellicano con le ali aperte che regge il libro.
local function lectern(g, cx, f, tilt)
  tilt = tilt or 0
  for s = -1, 1, 2 do g.ball { cx = cx + 0.5 + s * 10, cy = 60.6, rx = 3, ry = 2.2, ramp = K.GOLD, k = s < 0 and 0 or -0.08 } end
  g.lathe { cx = function(t) return cx + 0.5 + tilt * (1 - t) end, y0 = 42, y1 = 61, w = curve { { 0, 2.4 }, { 0.2, 2 }, { 0.3, 4 }, { 0.4, 2 }, { 0.62, 2.6 }, { 0.7, 5 }, { 0.8, 4 }, { 0.9, 9 }, { 1, 11 } }, mat = function(u, t) return K.GOLD, -0.06 + ((t < 0.62) and 0.14 * cos(u * 6 + t * 20) or 0) end }
  -- Ali: penne d'ottone a ventaglio.
  for s = -1, 1, 2 do for k = 6, 0, -1 do
    local x = cx + 0.5 + tilt + s * (3 + k * 2.7)
    local y = 41 - k * 1.1 + tilt * s * k / 6
    g.limb { x0 = x, y0 = y, x1 = x + s * 2.4, y1 = y + 6 - k * 0.3, r0 = 2, r1 = 1.1, k = s < 0 and 0.02 or -0.08, mat = function(_, q) return K.GOLD, abs(q) < 0.25 and 0.12 or -0.04 end }
  end end
  -- Il pellicano piega il becco sul petto e lo ferisce.
  local x = cx + 0.5 + tilt
  g.ball { cx = x, cy = 47, rx = 4, ry = 5, k = -0.02, mat = function(u, v) return K.GOLD, (floor(v * 5 + 9) + floor((u + 4) * 3)) % 2 == 0 and 0.06 or -0.12 end }
  g.ball { cx = x - 0.4, cy = 41.6, rx = 3, ramp = K.GOLD, k = 0.12 }
  g.limb { x0 = x + 1, y0 = 42.6, x1 = x + 1.4, y1 = 48, r0 = 1.5, r1 = 0.8, ramp = K.BRASS, k = 0.26 }
  g.px(x - 1.5, 41, "#24161e") g.px(x + 1, 49, "#d0504a") g.px(x + 1, 50, "#a02c3c") g.fxp(x + 1, 51 + f % 4, "#d0504a")
end

-- Pagina sciolta che gira: di faccia o di taglio secondo l'angolo.
local function leaf(g, x, y, a, back)
  local w = 2 + 3 * abs(cos(a * 0.5 + 0.6))
  local sk = sin(a) * 1.6
  g.poly({ { x - w, y - 5 + sk }, { x + w, y - 5 - sk }, { x + w, y + 5 - sk }, { x - w, y + 5 + sk } }, K.IVORY, function(px, py)
    local j = floor(py - y + 5)
    if j == 3 or j == 5 or j == 7 then return K.WINE, back and 0.44 or 0.64 end
    return K.IVORY, (back and 0.42 or 0.8) - (px - x) * 0.02
  end)
  if w > 3 then g.px(x - 1, y - 1, INKC) g.px(x, y - 1, INKC) g.px(x + 1, y + 1, INKC) end
end

-- ─── Pose ───────────────────────────────────────────────────────────────

-- pose: idle | cast | act | spent; gesture: canta | batte | chiama | amen; k: 0..1 nel tempo della posa.
local function corale(g, form, pose, gesture, f, k, opt)
  opt = opt or {}
  local dy = opt.dy or 0
  local cy = 28
  if form >= 2 then dy = dy + math.floor(math.sin(f * 0.9) * 2 + 0.5) - 6 end
  local o = { look = pose == "spent" and 0 or ((pose == "act" or (pose == "cast" and k > 0.4)) and 2 or 1), open = 1, lift = (pose == "idle") and ((f % 4 < 2) and 2 or 0) or 0, fan = 0 }
  if form == 2 then o.lift = o.lift + ((f % 2 == 0) and 10 or 1) end      -- le pagine battono come ali
  if pose == "spent" then o.open = 0.4; o.lift = -4; dy = dy + 3
  elseif gesture == "canta" then
    o.lift = o.lift + (pose == "cast" and math.floor(k * 6) or 6)
  elseif gesture == "batte" then
    if pose == "cast" then o.open = 1 - k * 0.6 else o.open = 1; o.lift = 0 end
  elseif gesture == "chiama" then
    o.fan = pose == "cast" and math.floor(k * 3) or 3
  elseif gesture == "amen" then
    o.fan = pose == "cast" and math.floor(k * 6) or 6; o.lift = o.lift + 4
  end

  if form == 1 then
    lectern(g, CX, f, opt.tilt or 0)
  else
    -- Ombra sul pavimento sotto il libro in volo.
    g.haze(CX, 61, 16, 3, "#05060ec0", 1.6)
  end
  if form == 3 then
    -- Rilegatura spezzata: il dorso e le pagine sciolte che girano attorno.
    local n = 9
    local rad = opt.ring or 22
    local function orbit(front) for i = 0, n - 1 do
      local a = f * 0.35 + i / n * math.pi * 2
      if (sin(a) >= 0) == front then leaf(g, CX + cos(a) * rad, cy + dy + sin(a) * rad * 0.45, a, not front) end
    end end
    orbit(false)
    local y = cy + dy
    g.haze(CX, y, 18, 16, "#a02c3c50", 0.8)
    -- Mezza copertina e il dorso strappato, coi fili della cucitura.
    g.poly({ { CX - 2, y - 13 }, { CX - 15, y - 10 }, { CX - 13, y - 3 }, { CX - 16, y + 3 }, { CX - 12, y + 12 }, { CX - 2, y + 14 } }, K.WINE, function(px, py) return 0.42 + (hash(px, py) - 0.5) * 0.12 end)
    g.ball { cx = CX - 12, cy = y - 8, rx = 2.4, ramp = K.GOLD, k = 0.06 }
    page(g, CX + 3, CX + 17, y - 10, y + 9, 2 + (f % 2) * 3, f, 5, true)
    page(g, CX + 2, CX + 13, y - 9, y + 10, (f % 2) * 3, f, 9, true)
    g.limb { x0 = CX, y0 = y - 14, x1 = CX, y1 = y + 14, r = 3, mat = function(q) return (floor(q * 16) % 4 == 0) and K.GOLD or K.WINE, 0.04 end }
    for q = 0, 5 do g.fxline(CX + 2, y - 11 + q * 4, CX + 5 + (q + f) % 3, y - 10 + q * 4 + (q % 2) * 2, "#f1e6c0c0") end
    initial(g, CX - 7, y, o.look)
    orbit(true)
    for s = 0, 5 do F.note(g, CX - 20 + s * 7, cy + dy - 16 - (f * 2 + s * 3) % 7, "#d0504a", "#6c1a34") end
  else
    book(g, CX, cy + dy, form, f, o)
  end

  -- Effetti del gesto.
  if gesture == "canta" and pose ~= "idle" then
    local nn = pose == "act" and 8 or 4
    for s = 0, nn - 1 do
      local x = CX - 14 + s * 4
      local y = cy + dy - 12 - ((f * 3 + s * 5) % (pose == "act" and 18 or 8))
      F.note(g, x, y, s % 2 == 0 and "#fffbe0" or "#f0926c", s % 2 == 0 and "#dba441" or "#a02c3c")
    end
  elseif gesture == "batte" and pose == "act" then
    local r = 10 + f * 6
    for s = 0, 19 do
      local a = s / 20 * math.pi * 2
      g.fxp(CX + math.cos(a) * r, cy + dy + 6 + math.sin(a) * r * 0.4, s % 2 == 0 and PAGE or RUBRIC)
    end
  elseif gesture == "chiama" and pose ~= "idle" then
    for side = -1, 1, 2 do
      for s = 0, 3 do g.fxp(CX + side * (26 + s * 2 + f % 3), cy + dy - 4 + s * 3, pose == "act" and GLOWR or RUBRIC) end
    end
  elseif gesture == "amen" and pose == "act" then
    for s = 0, 9 do
      local a = s / 10 * math.pi - math.pi
      g.fxp(CX + math.cos(a) * (24 + f % 2 * 3), cy + dy + math.sin(a) * 20, s % 2 == 0 and GLOWR or "#ffe8a0")
    end
  end
  if pose == "spent" then
    for s = 0, 2 do g.fxp(CX - 6 + s * 6, cy + dy + 14 + ((f * 2 + s * 3) % 10), INKC) end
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
    corale(g, form, pose, gesture, i, n > 1 and i / (n - 1) or 1, opt)
    list[#list + 1] = g.image()
  end
  return list
end

for form = 1, 3 do
  add("f" .. form .. "_idle", 130, poseFrames(form, "idle", nil, 8))
  for _, gs in ipairs({ "canta", "batte", "chiama", "amen" }) do
    add("f" .. form .. "_cast_" .. gs, 80, poseFrames(form, "cast", gs, 6))
    add("f" .. form .. "_act_" .. gs, 70, poseFrames(form, "act", gs, 4))
  end
  add("f" .. form .. "_spent", 140, poseFrames(form, "spent", nil, 6))
end

-- trans1: il pellicano si piega e cade, il libro si stacca e prende il volo.
do
  local list = {}
  for i = 0, 15 do
    local g = canvas()
    if i < 7 then
      corale(g, 1, i < 3 and "idle" or "cast", "batte", i, i / 6, { tilt = math.floor(i * 1.5) })
    else
      corale(g, 2, "idle", nil, i, 1, { dy = math.max(0, 14 - (i - 7) * 2) })
    end
    list[#list + 1] = g.image()
  end
  add("trans1", 90, list)
end

-- trans2: la rilegatura si spezza, le pagine si allargano in cerchio.
do
  local list = {}
  for i = 0, 13 do
    local g = canvas()
    if i < 4 then
      corale(g, 2, "cast", "batte", i, i / 3)
    else
      corale(g, 3, "idle", nil, i, 1, { ring = 4 + (i - 4) * 2 })
    end
    list[#list + 1] = g.image()
  end
  add("trans2", 110, list)
end

-- death: le pagine ricadono, il libro si chiude e affonda nell'inchiostro.
do
  local list = {}
  for i = 0, 15 do
    local g = canvas()
    if i < 5 then
      corale(g, 3, "idle", nil, i, 1, { ring = 22 - i * 4 })
      list[#list + 1] = g.image()
    else
      corale(g, 2, "spent", nil, i, 1, { dy = (i - 5) * 2 })
      local img = cut(g.image(), FH - 4 - (i - 5) * 5, false, i)
      local w = canvas()
      w.fxdisc(CX, 61, 14 + (i - 5), 3, INKC)
      w.fxdisc(CX, 61, 9, 1, "#2a1830")
      list[#list + 1] = over(img, w.image())
    end
  end
  add("death", 110, list)
end

-- ─── Stalli del coro 32×96: colonne sinistra/destra, righe spenti/accesi ──
local SW, SH = 32, 96
local function stallImage(side, on)
  local g = canvas(SW, SH, 0, 0)
  local x0 = side == 0 and 2 or 6
  local cx = x0 + 12
  for seat = 0, 2 do
    local y = 8 + seat * 30
    -- Dossale con baldacchino a ogiva traforata, pinnacoli e fondo scuro.
    g.part()
    for j = -7, 21 do for i = 0, 24 do
      local c = i - 12
      local o = j + 7 - 9 * (abs(c) / 12) ^ 1.3
      if o >= 0 then
        local inner = j - (1 + c * c * 0.05)
        local r2, v = K.WOOD, 0.46 - c * 0.006 + (hash(i, floor(j / 4)) - 0.5) * 0.12
        if o < 1.4 then r2, v = K.GOLD, 0.56
        elseif abs(c) < 10 and inner > 0 and j < 19 then r2, v = K.WOOD, 0.1 if inner < 1.6 then r2, v = K.GOLD, 0.4 end
        elseif abs(c) > 10 then v = v + (j % 5 == 0 and 0.24 or 0.04) end
        g.set(x0 + i, y + j, r2, v)
      end
    end end
    for s = -1, 1, 2 do g.limb { x0 = cx + 0.5 + s * 11.6, y0 = y - 5, x1 = cx + 0.5 + s * 11.6, y1 = y + 4, r0 = 0.9, r1 = 1.7, ramp = K.WOOD, k = 0.12 } g.px(cx + s * 11.6, y - 6, "#ffcf5c") end
    -- Il corista annegato: cotta, mani giunte, bocca che canta.
    g.lathe { cx = cx + 0.5, y0 = y + 13, y1 = y + 21, w = curve { { 0, 3.6 }, { 0.4, 7 }, { 1, 8 } }, mat = function(u, t) if t < 0.3 then return K.IVORY, -0.1 end return K.NAVY, F.folds(u, t + 0.4, 6) end }
    local hx, hy = cx + 0.5, y + 9
    F.head(g, { x = hx, y = hy, r = 4.6, ry = 5.2, yaw = side == 0 and 0.3 or -0.3, ramp = K.PALE, k = on and 0.2 or 0.02, eyes = "none", sunk = 0.24 })
    local fx = cx + (side == 0 and 1 or -1)
    for _, e in ipairs { -2, 2 } do g.px(fx + e, hy - 1, on and "#f0926c" or "#14203a") if on then g.px(fx + e, hy, "#a02c3c") g.fxp(fx + e, hy - 1, "#ffdcae") end end
    if on then g.ball { cx = fx + 0.5, cy = hy + 3, rx = 1.8, ry = 2, ramp = K.WINE, k = -0.4 } else g.line(fx - 1, hy + 3, fx + 1, hy + 3, "#2c4660") end
    g.lathe { cx = hx, y0 = hy - 5, y1 = hy + 4, w = curve { { 0, 2.6 }, { 0.3, 4.8 }, { 1, 5 } }, yaw = side == 0 and 0.3 or -0.3, mat = function(u, t) if t > 0.26 and abs(u) < 1.1 then return nil end return K.BLACK, 0.02 end }
    g.ball { cx = cx + 0.5, cy = y + 17, rx = 1.6, ry = 2.2, ramp = K.PALE, k = 0.14 }
    -- Leggio del sedile con la formella.
    g.plate(x0 - 1, y + 19, 27, 3, K.WOOD, 0.66) g.plate(x0, y + 22, 25, 5, K.WOOD, 0.4, function(_, _, a, b2) if b2 == 2 and a % 4 == 0 then return K.GOLD, 0.1 end if b2 > 0 and b2 < 4 and a % 8 > 1 then return -0.14 end end)
    if on then for s = 0, 1 do F.note(g, cx - 8 + s * 13, y - 2 - s * 3, "#f0926c", "#a02c3c") end end
    if hash(seat, side) > 0.3 then F.weed(g, x0 + 21, y + 21, 6, seat) end
  end
  for x = 0, SW - 1 do local v = (x * 3) % 11 g.fxp(x, SH - 2, v < 3 and "#c9f0dc" or "#4aa3b4") if v > 2 then g.fxp(x, SH - 1, "#1c4f6c") end end
  return g.image()
end
local stalls = Image(SW * 2, SH * 2, ColorMode.RGB)
for side = 0, 1 do for on = 0, 1 do stalls:drawImage(stallImage(side, on == 1), Point(side * SW, on * SH)) end end
stalls:saveAs(ROOT .. "godot/assets/anim/corale_stalls.png")

-- ─── Proiettili, chiave, leggio caduto ──────────────────────────────────
-- Riga 0 (8×8): punctum, virga, pagina, chiave di do. Da y=8: leggio caduto 48×20.
local fxImg = Image(64, 28, ColorMode.RGB)
local function P(x, y, col) fxImg:drawPixel(x, y, hex(col)) end
local function shape(ox, oy, rows, pal)
  for y, row in ipairs(rows) do
    for x = 1, #row do
      local ch = row:sub(x, x)
      if pal[ch] then P(ox + x - 1, oy + y - 1, pal[ch]) end
    end
  end
end
local pal = { ["#"] = INK, p = "#f4e6c0", W = "#ffffff", r = RUBRIC, d = "#b8a070" }
shape(0, 0, { "........", ".######.", ".#Wppp#.", ".#pppd#.", ".#pppd#.", ".#pddd#.", ".######.", "........" }, pal)
shape(8, 0, { ".....#r.", ".....#r.", "######r.", "#Wppp#r.", "#pppd#..", "#pppd#..", "#pddd#..", "######.." }, pal)
shape(16, 0, { "######..", "#Wpppp#.", "#rrrrr#.", "#p##pp#.", "#pppp##.", "#rrrrr#.", "#pp##p#.", "#######." }, pal)
shape(24, 0, { "##..##..", "#r##r#..", "#r..r#..", "#rr#r#..", "#r..r#..", "#r##r#..", "##..##..", "........" }, pal)
do
  local g = canvas(48, 28, 0, 8)
  F.rod(g, 10, 14, 38, 15, 2.2, K.GOLD, -0.04)
  g.lathe { cx = 40, y0 = 5, y1 = 18, w = function(t) return 2.4 + 3 * sin(t * 3.1) end, ramp = K.GOLD, k = -0.06 }
  for k = 5, 0, -1 do g.limb { x0 = 9 + k * 3, y0 = 12 - k * 0.4, x1 = 13 + k * 3, y1 = 5 + k * 0.6, r0 = 2, r1 = 1, ramp = K.GOLD, k = 0.02 } end
  g.ball { cx = 6, cy = 14, rx = 3.6, ramp = K.GOLD, k = 0.06 } g.limb { x0 = 4, y0 = 15, x1 = 1.6, y1 = 18, r0 = 1.4, r1 = 0.8, ramp = K.BRASS, k = 0.2 } g.px(5, 13, "#24161e")
  fxImg:drawImage(g.image(), Point(0, 0))
end
fxImg:saveAs(ROOT .. "godot/assets/anim/corale_fx.png")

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
  spr.layers[1].name = "corale"
end)
spr:saveAs(ROOT .. "art/aseprite/bosses/corale_gd.aseprite")
spr:close()
sheet:saveAs(ROOT .. "godot/assets/anim/boss2_corale.png")
local out = io.open(ROOT .. "godot/assets/anim/boss2_corale.json", "w")
out:write(string.format('{"w":%d,"h":%d,"foot":%d,"stalls":{"w":%d,"h":%d},"anims":{%s}}\n', FW, FH, OY + 63, SW, SH, table.concat(parts, ",")))
out:close()
print(#ANIMS .. " animazioni del Corale")
