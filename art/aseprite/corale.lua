-- Il Corale Affogato rifatto (docs/plan/boss-redesign.md, sezione 6), generato in Aseprite headless:
--   aseprite-live → run_lua: return dofile("C:/Users/loren/Desktop/RogueLite/art/aseprite/corale.lua")
-- Il libro corale (antifonario) annegato, 64×64 in celle 80×72, stesso stile di organaro.lua e acquasantiera.lua.
-- Tre forme: 1 aperto sul leggio a pellicano, 2 in volo con le pagine come ali, 3 rilegatura spezzata e pagine in orbita.
-- Per forma: idle, cast_/act_ per gesto (canta, batte, chiama, amen), spent. Poi trans1, trans2, death.
-- Esce: art/aseprite/bosses/corale_gd.aseprite, godot/assets/anim/boss2_corale.png + .json,
--       godot/assets/anim/corale_stalls.png (stalli 32×96: sinistra/destra × spenti/accesi),
--       godot/assets/anim/corale_fx.png (8×8: punctum, virga, pagina, chiave di do; leggio caduto 48×20 da y=8).

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local FW, FH = 80, 72
local OX, OY = 8, 8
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

local PAGE, LEATHER = "#e8d8b0", "#6a2a22"
local RUBRIC, GLOWR = "#c8322e", "#ff6a5a"
local INKC = "#14101c"
local BRASS = "#a88a4a"
local WOOD, SKIN, ROBE = "#4a3020", "#a8c8c0", "#2a3448"
local WATER, WATER2, FOAM = "#3f9fc0", "#6fd0ee", "#dff8ff"
local MARBLE2, VEIN = "#e8d8b0", "#14101c"   -- per crumble(): pergamena e inchiostro
local INK = "#080a14"

local function hash(a, b) local h = math.sin(a * 127.1 + b * 311.7) * 43758.5453 return h - math.floor(h) end

-- ─── Tela (come organaro.lua) ───────────────────────────────────────────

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

-- ─── Parti ──────────────────────────────────────────────────────────────

local CX = 32

-- Una pagina: trapezio di pergamena tra il dorso (sx) e il bordo (ex), con 4 linee rosse e neumi neri.
-- lift: quanto il bordo esterno si alza (pagina che si gonfia); top/bot: altezza al dorso.
local function page(g, sx, ex, top, bot, lift, f, seed, wet)
  local n = math.abs(ex - sx)
  local dir = ex > sx and 1 or -1
  for i = 0, n do
    local u = i / math.max(1, n)
    local x = sx + dir * i
    local t0 = top - math.floor(lift * u * u + 0.5) + math.floor(u * 2)
    local b0 = bot - math.floor(lift * u * u * 0.6 + 0.5)
    for y = t0, b0 do
      local col = (u > 0.9 and tone(PAGE, -1)) or ((i < 2) and tone(PAGE, -2)) or PAGE
      if wet and ((x * 3 + y * 5 + seed) % 17 == 0) then col = tone(PAGE, -1) end
      g.px(x, y, col)
    end
    -- Quattro linee rosse del rigo, neumi neri sopra.
    if i > 2 and u < 0.92 then
      local h = b0 - t0
      for l = 1, 4 do
        local ly = t0 + math.floor(h * l / 5.5)
        g.px(x, ly, RUBRIC)
      end
      if (i + seed) % 4 == 1 then
        local l = 1 + math.floor(hash(i, seed) * 4)
        local ny = t0 + math.floor(h * l / 5.5) - 1
        g.rect(x, ny, 2, 2, INKC)
      end
    end
  end
end

-- Il libro aperto: copertina di cuoio, due pagine, dorso al centro. open: 0..1 (0 = mezzo chiuso), flap: pagine come ali.
local function book(g, cx, cy, form, f, opt)
  opt = opt or {}
  local open = opt.open or 1
  local lift = opt.lift or 0
  local w = math.floor(14 + 12 * open)
  local wet = form >= 2
  -- Copertina.
  for side = -1, 1, 2 do
    g.line(cx, cy + 12, cx + side * (w + 2), cy + 10 - math.floor(lift * 0.4), LEATHER, 3)
    g.line(cx + side * (w + 2), cy + 10 - math.floor(lift * 0.4), cx + side * (w + 2), cy - 8 - lift, LEATHER, 2)
  end
  -- Pagine.
  page(g, cx - 1, cx - w, cy - 8, cy + 10, lift, f, 3, wet)
  page(g, cx + 1, cx + w, cy - 8, cy + 10, lift, f, 7, wet)
  -- Pagine in più che si sollevano (cantare): ventaglio dal dorso.
  for k = 1, (opt.fan or 0) do
    local side = (k % 2 == 0) and 1 or -1
    local ang = 1.2 + k * 0.25
    local len = w - 4
    for s = 0, len do
      local x = cx + side * math.cos(ang) * s
      local y = cy + 4 - math.sin(ang) * s
      g.rect(x, y - 3, 1, 6, tone(PAGE, (s % 5 == 0) and -1 or 0))
    end
  end
  -- Dorso e segnalibri rossi.
  g.rect(cx - 1, cy - 9, 2, 22, tone(LEATHER, 1))
  g.line(cx + 2, cy + 10, cx + 4, cy + 18, RUBRIC); g.line(cx - 3, cy + 10, cx - 4, cy + 16, "#d8b450")
  if form >= 2 then
    for s = 0, 2 do g.fxp(cx - 8 + s * 8, cy + 14 + (f + s * 3) % 7, INKC) end
  end
end

-- Leggio d'ottone a pellicano: colonna, base, e il pellicano con le ali aperte che regge il libro.
local function lectern(g, cx, f, tilt)
  tilt = tilt or 0
  g.rect(cx - 2 + tilt, 40, 5, 20, BRASS); g.rect(cx - 2 + tilt, 40, 1, 20, tone(BRASS, 2)); g.rect(cx + 2 + tilt, 40, 1, 20, tone(BRASS, -2))
  g.rect(cx - 9, 59, 19, 3, tone(BRASS, -1)); g.rect(cx - 7, 58, 15, 1, tone(BRASS, 1))
  for side = -1, 1, 2 do
    for i = 0, 15 do
      local x = cx + tilt + side * (3 + i)
      local y = 40 - math.floor(i * 0.5) + math.floor(tilt * side * i / 12)
      g.rect(x, y, 1, 3 + (i % 3 == 0 and 1 or 0), tone(BRASS, (i % 3 == 0) and -1 or 0))
    end
  end
  -- Testa del pellicano col becco piegato sul petto.
  g.sphere(cx + tilt, 42, 3, BRASS)
  g.line(cx + tilt, 44, cx + tilt + 1, 50, tone(BRASS, 1), 2)
  g.px(cx + tilt + 1, 51, RUBRIC)
end

-- ─── Pose ───────────────────────────────────────────────────────────────

-- pose: idle | cast | act | spent; gesture: canta | batte | chiama | amen; k: 0..1 nel tempo della posa.
local function corale(g, form, pose, gesture, f, k, opt)
  opt = opt or {}
  local dy = opt.dy or 0
  local cy = 28
  if form >= 2 then dy = dy + math.floor(math.sin(f * 0.9) * 2 + 0.5) - 6 end
  local o = { open = 1, lift = (pose == "idle") and ((f % 4 < 2) and 2 or 0) or 0, fan = 0 }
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
    g.ellipse(CX, 61, 12, 2, "#0b1420", true)
  end
  if form == 3 then
    -- Rilegatura spezzata: il dorso e le pagine sciolte che girano attorno.
    local n = 8
    local rad = opt.ring or 22
    for i = 0, n - 1 do
      local a = f * 0.35 + i / n * math.pi * 2
      local px, py = CX + math.cos(a) * rad, cy + dy + math.sin(a) * rad * 0.45
      if math.sin(a) < 0 then
        g.rect(px - 3, py - 4, 7, 8, tone(PAGE, -1)); g.rect(px - 2, py - 2, 5, 1, RUBRIC); g.rect(px - 1, py + 1, 2, 2, INKC)
      end
    end
    g.rect(CX - 3, cy + dy - 12, 6, 26, LEATHER); g.rect(CX - 3, cy + dy - 12, 1, 26, tone(LEATHER, 1))
    for s = 0, 4 do g.px(CX - 3 + s % 2 * 6, cy + dy - 10 + s * 5, PAGE) end
    page(g, CX + 3, CX + 14, cy + dy - 9, cy + dy + 8, (f % 2) * 3, f, 5, true)
    for i = 0, n - 1 do
      local a = f * 0.35 + i / n * math.pi * 2
      local px, py = CX + math.cos(a) * rad, cy + dy + math.sin(a) * rad * 0.45
      if math.sin(a) >= 0 then
        g.rect(px - 3, py - 4, 7, 8, PAGE); g.rect(px - 2, py - 2, 5, 1, RUBRIC); g.rect(px - 1, py + 1, 2, 2, INKC)
      end
    end
    for s = 0, 5 do g.fxp(CX - 18 + s * 7, cy + dy - 18 - (f * 2 + s * 3) % 6, RUBRIC) end
  else
    book(g, CX, cy + dy, form, f, o)
  end

  -- Effetti del gesto.
  if gesture == "canta" and pose ~= "idle" then
    local nn = pose == "act" and 8 or 4
    for s = 0, nn - 1 do
      local x = CX - 14 + s * 4
      local y = cy + dy - 12 - ((f * 3 + s * 5) % (pose == "act" and 18 or 8))
      g.rect(x, y, 2, 2, INKC); g.fxp(x, y - 1, tone(PAGE, 1))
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
      w.ellipse(CX, 61, 14 + (i - 5), 3, INKC, true)
      w.ellipse(CX, 61, 9, 1, "#2a1830", true)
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
  for seat = 0, 2 do
    local y = 6 + seat * 30
    -- Schienale intagliato con la cuspide, i braccioli, il sedile.
    g.rect(x0, y, 24, 26, WOOD)
    g.rect(x0, y, 24, 1, tone(WOOD, 1)); g.rect(x0, y + 25, 24, 1, tone(WOOD, -2))
    for t = 0, 3 do g.px(x0 + 10 + t, y - 1 - t, tone(WOOD, 1)); g.px(x0 + 13 - t, y - 1 - t, tone(WOOD, 1)) end
    g.rect(x0 + 3, y + 4, 18, 12, tone(WOOD, -2))
    -- Il corista annegato: testa pallida, bocca che canta, mani giunte.
    local hx, hy = x0 + 12, y + 10
    g.sphere(hx, hy, 4, SKIN)
    g.rect(hx - 4, hy - 4, 9, 2, "#1a2430")
    if on then
      g.rect(hx - 1, hy + 1, 3, 3, "#0b0a10"); g.px(hx - 2, hy - 1, GLOWR); g.px(hx + 2, hy - 1, GLOWR)
    else
      g.rect(hx - 1, hy + 2, 3, 1, tone(SKIN, -2)); g.px(hx - 2, hy - 1, "#1a2430"); g.px(hx + 2, hy - 1, "#1a2430")
    end
    g.rect(hx - 3, hy + 6, 7, 4, ROBE); g.px(hx, hy + 7, SKIN)
    if on then for s = 0, 2 do g.fxp(hx - 6 + s * 6, hy - 7 - s % 2, GLOWR) end end
    g.rect(x0 - 1, y + 18, 26, 3, tone(WOOD, 1))
  end
  for x = 0, SW - 1 do if x % 3 ~= 0 then g.fxp(x, SH - 2, WATER) end end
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
  local g = canvas(48, 20, 0, 8)
  for i = 0, 30 do g.rect(6 + i, 10 + math.floor(i * 0.1), 1, 4, tone(BRASS, (i % 4 == 0) and -1 or 0)) end
  g.rect(36, 6, 9, 10, tone(BRASS, -1)); g.sphere(4, 11, 3, BRASS)
  for i = 0, 12 do g.rect(14 + i, 6 - math.floor(i * 0.3), 1, 3, tone(BRASS, 1)) end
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
return #ANIMS .. " animazioni del Corale"
