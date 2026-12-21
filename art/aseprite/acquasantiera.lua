-- L'Acquasantiera rifatta (docs/plan/boss-redesign.md, sezione 5), generata in Aseprite headless:
--   aseprite-live → run_lua: return dofile("C:/Users/loren/Desktop/RogueLite/art/aseprite/acquasantiera.lua")
-- Disegno a 64×64 in celle 80×72, stesso stile e stessa tela di organaro.lua.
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

local MARBLE, MARBLE2 = "#c8ccd4", "#a4aab6"     -- marmo intero / crepato e bagnato
local VEIN, MOSS = "#8a92a2", "#5a8a5a"
local GOLD, GOLD2 = "#d8b450", "#fff0a0"
local SILVER = "#b8c4d0"
local WATER, WATER2, FOAM = "#3f9fc0", "#6fd0ee", "#dff8ff"
local DARKW = "#1c4a66"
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

-- Ala: arco in alto, penne remiganti che scendono verso la punta. side -1 sinistra, 1 destra; spread 0..1 (alzata).
local function wing(g, side, form, f, spread, broken)
  local stone = form == 2 and MARBLE2 or MARBLE
  local sx, sy = CX + side * 7, 26
  local len = broken and 8 or 21
  local lift = math.floor(spread * 6)
  for i = 0, len do
    local x = sx + side * i
    local u = i / 21
    local top = sy - 9 - lift - math.floor(math.sin(u * 2.6) * 9)
    local bottom = sy + 2 + math.floor(u * 22) - lift
    if broken and i >= len - 1 then bottom = top + 3 + (i % 2) * 3 end
    for y = top, bottom do
      local d = y - top
      local col
      if d == 0 then col = tone(stone, 2)
      elseif d < 5 then col = tone(stone, 1)                       -- copritrici
      else
        -- Remiganti: strisce verticali che si scuriscono verso il basso.
        local band = (i + (d > 12 and 1 or 0)) % 3
        col = tone(stone, (band == 0) and -2 or ((d > (bottom - top) * 0.7) and -1 or 0))
      end
      if d >= 5 and d % 5 == 0 and (i % 3) == 1 then col = tone(stone, -1) end
      g.px(x, y, col)
    end
  end
  if broken then
    for i = 0, 5 do g.px(sx + side * (len - (i % 2)), sy - 8 + i * 3, INK) end
  elseif form == 1 and side == -1 then
    g.px(sx - 12, sy - 6, MOSS); g.px(sx - 13, sy - 5, MOSS); g.px(sx - 14, sy + 10, MOSS)
  end
end

local function halo(g, cx, cy, glow, form)
  local col = form == 3 and GOLD2 or GOLD
  for s = 0, 23 do
    local a = s / 24 * math.pi * 2
    local x, y = cx + math.cos(a) * 8, cy + math.sin(a) * 2.2
    if form == 3 then g.fxp(x, y, (s % 3 == 0) and "#ffffff" or col) else g.px(x, y, s < 12 and tone(col, -1) or col) end
  end
  if glow then
    for s = 0, 5 do
      local a = s * 1.05 + glow
      g.fxp(cx + math.cos(a) * 11, cy - 2 + math.sin(a) * 4, GOLD2)
    end
  end
end

local function head(g, cx, cy, form, bow)
  cy = cy + (bow or 0)
  if form == 3 then
    -- Velo d'acqua: cappuccio che scende sulle spalle, viso appena accennato.
    g.sphere(cx, cy, 7, WATER2, 8)
    g.rect(cx - 8, cy - 2, 2, 12, WATER); g.rect(cx + 7, cy - 2, 2, 12, WATER)
    g.rect(cx - 4, cy + 1, 9, 5, tone(WATER, -1))
    g.px(cx - 2, cy + 2, FOAM); g.px(cx + 2, cy + 2, FOAM)
    g.px(cx - 5, cy - 5, FOAM); g.px(cx - 4, cy - 6, "#ffffff")
    return
  end
  local stone = form == 2 and MARBLE2 or MARBLE
  -- Capelli scolpiti dietro e sopra, il viso liscio e più chiaro davanti.
  g.sphere(cx, cy - 1, 8, tone(stone, -1), 7)
  for _, d in ipairs({ { -6, -5 }, { -3, -7 }, { 1, -8 }, { 5, -6 }, { -8, -1 }, { 8, -1 }, { -7, 3 }, { 7, 3 } }) do
    g.sphere(cx + d[1], cy + d[2], 2, tone(stone, -1))
  end
  g.sphere(cx, cy + 1, 5, tone(stone, 1), 6)
  -- Occhi chiusi, naso, bocca.
  g.rect(cx - 3, cy + 1, 2, 1, tone(stone, -3)); g.rect(cx + 2, cy + 1, 2, 1, tone(stone, -3))
  g.px(cx, cy + 3, tone(stone, -1)); g.rect(cx - 1, cy + 5, 3, 1, tone(stone, -2))
  if form == 2 then
    g.line(cx + 2, cy - 6, cx + 4, cy + 2, INK); g.px(cx - 5, cy + 4, MOSS)
    -- Lacrime d'acqua dagli occhi.
    g.fxp(cx - 3, cy + 3, WATER2); g.fxp(cx + 3, cy + 3, WATER2)
  end
end

-- Veste a pieghe fino ai piedi. form 3: acqua che scorre.
local function robe(g, cx, top, form, f, dy)
  local bottom = 60
  for y = top, bottom do
    local t = (y - top) / math.max(1, bottom - top)
    local hw = math.floor(8 + t * 6)
    for x = -hw, hw do
      local col
      if form == 3 then
        -- Rivoli che scendono lungo la veste, a velocità diverse.
        local run = (y - f * (2 + (x + 20) % 3) + (x + 20) * 7) % 12
        col = ((x + hw) < 3 and WATER2) or ((hw - x) < 3 and DARKW) or WATER
        if x % 3 == 0 and run < 3 then col = run == 0 and FOAM or WATER2 end
      else
        local stone = form == 2 and MARBLE2 or MARBLE
        local fold = (x + 40) % 5
        col = tone(stone, (fold == 0 and -1) or (fold == 1 and 1) or 0)
        if x < -hw + 2 then col = tone(stone, 1) elseif x > hw - 2 then col = tone(stone, -2) end
      end
      g.px(cx + x, y, col)
    end
  end
  if form == 1 then
    g.line(cx - 4, top + 6, cx - 5, top + 20, VEIN); g.px(cx + 9, 54, MOSS); g.px(cx + 10, 55, MOSS); g.px(cx - 11, 57, MOSS)
  elseif form == 2 then
    g.line(cx - 3, top + 2, cx + 2, top + 14, INK); g.line(cx + 2, top + 14, cx - 1, top + 24, INK)
    g.line(cx + 8, top + 18, cx + 11, top + 30, INK)
    for s = 0, 3 do g.px(cx - 10 + s * 6, 50 + s % 2, MOSS) end
  end
  -- Cintura d'oro (marmo).
  if form ~= 3 then g.rect(cx - 8, top + 9, 17, 2, form == 2 and tone(GOLD, -2) or tone(GOLD, -1)) end
end

-- Acqua ai piedi: il fonte (forma 1), una pozza (2), la figura che nasce dall'acqua (3).
local function feetWater(g, form, f)
  g.ellipse(CX, 61, 17, 3, WATER, true)
  g.ellipse(CX, 61, 12, 2, WATER2, true)
  for k = 0, 6 do
    local a = f * 0.5 + k * 0.9
    g.fxp(CX + math.cos(a) * 16, 61 + math.sin(a) * 3, FOAM)
  end
end

local function hand(g, x, y, form)
  local col = form == 3 and WATER2 or (form == 2 and MARBLE2 or MARBLE)
  g.rect(x - 1, y - 1, 3, 3, col); g.px(x - 1, y - 1, tone(col, 1)); g.px(x + 1, y + 1, tone(col, -1))
end

local function arm(g, sx, sy, hx, hy, form)
  local col = form == 3 and WATER or (form == 2 and MARBLE2 or MARBLE)
  -- Bordo scuro: il braccio si stacca dalla veste dello stesso marmo.
  g.line(sx, sy, hx, hy, form == 3 and DARKW or tone(col, -3), 5)
  g.line(sx, sy, hx, hy, col, 3)
  g.line(sx, sy - 1, hx, hy - 1, tone(col, 1), 1)
  hand(g, hx, hy, form)
end

-- Conchiglia a ventaglio, piena d'acqua, cerniera in basso. tilt: 0..1 inclinata verso chi guarda.
local function shell(g, x, y, form, f, tilt, empty)
  tilt = tilt or 0
  local stone = form == 2 and MARBLE2 or MARBLE
  for r = 0, 8 do
    for a = -7, 7 do
      local ang = a / 7 * 1.25
      local px = x + math.sin(ang) * r
      local py = y + 5 - math.cos(ang) * r * 0.75 + tilt * r * 0.25
      g.px(px, py, tone(stone, (a % 2 == 0) and 1 or -1))
    end
  end
  for a = -7, 7 do
    local ang = a / 7 * 1.25
    g.px(x + math.sin(ang) * 9, y + 5 - math.cos(ang) * 6.75 + tilt * 2.2, GOLD)
  end
  if not empty then
    g.ellipse(x, y - 1 + math.floor(tilt * 2), 6, 1, WATER2, true)
    g.fxp(x - 2 + f % 4, y - 1 + math.floor(tilt * 2), FOAM)
  end
end

-- Aspersorio: manico d'argento e sfera bucata. ang: direzione dalla mano.
local function aspergillum(g, hx, hy, ang, f, wet)
  local tx, ty = hx + math.cos(ang) * 13, hy + math.sin(ang) * 13
  g.line(hx, hy, tx, ty, SILVER, 1)
  g.line(hx - math.cos(ang) * 3, hy - math.sin(ang) * 3, hx, hy, tone(SILVER, -1), 2)
  g.sphere(tx + math.cos(ang) * 2, ty + math.sin(ang) * 2, 3, SILVER)
  local bx, by = tx + math.cos(ang) * 2, ty + math.sin(ang) * 2
  g.px(bx - 1, by, INK); g.px(bx + 1, by + 1, INK)
  if wet then
    for s = 0, 2 do g.fxp(bx + s - 1, by + 4 + (f + s * 2) % 5, WATER2) end
  end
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
    -- Il velo che scorre dietro la figura.
    for i = 0, 8 do
      local x = CX - 12 + i * 3
      local h = 18 + (i * 5 + f) % 6
      g.line(x, 22 + dy, x + math.floor(math.sin(f * 0.6 + i) * 2), 22 + dy + h, i % 2 == 0 and WATER or DARKW, 2)
    end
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
      local fall = (i - 6) * 7
      for row = 0, 3 do
        for j = 0, 18 - row * 4 do
          g.rect(CX + 8 + j, 14 + fall + row * 5 + math.floor(j * 0.4 * (i - 6) / 4), 1, 5, tone(MARBLE2, (row == 0) and 1 or 0))
        end
      end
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
  local cx, cy = 48, 16
  -- Parete della vasca vista di fronte, con un fregio d'oro.
  for y = cy, cy + 18 do
    local t = (y - cy) / 18
    local hw = math.floor(44 - t * t * 10)
    for x = -hw, hw do
      local col = tone(MARBLE, (x < -hw + 3 and 1) or (x > hw - 4 and -2) or ((x + 60) % 9 == 0 and -1) or 0)
      if y == cy + 6 and x % 4 == 0 then col = GOLD end
      if y == cy + 7 and (x + 2) % 4 == 0 then col = tone(GOLD, -1) end
      if state >= 2 and (x * 7 + y * 3) % 23 == 0 then col = tone(MARBLE2, -1) end
      g.px(cx + x, y, col)
    end
  end
  -- Bordo e interno.
  g.ellipse(cx, cy, 45, 11, tone(MARBLE, 1))
  g.ellipse(cx, cy, 40, 8, tone(MARBLE, -1))
  if state == 3 then
    g.ellipse(cx, cy + 1, 37, 6, "#1a2430")
    g.ellipse(cx - 8, cy + 2, 10, 2, MOSS)
    g.line(cx + 14, cy - 8, cx + 22, cy + 16, INK); g.line(cx + 22, cy + 16, cx + 18, cy + 26, INK)
    g.line(cx - 30, cy - 4, cx - 26, cy + 8, INK)
    for x = cx + 30, cx + 40 do g.px(x, cy - 9 + (x - cx - 30) // 3, "#1a2430") end
  else
    g.ellipse(cx, cy + 1, 37, 6, WATER)
    g.ellipse(cx, cy + 1, 30, 4, WATER2)
    for s = 0, 9 do g.fxp(cx - 30 + s * 7, cy + (s % 3) - 1, FOAM) end
    g.fxp(cx - 10, cy - 2, "#ffffff"); g.fxp(cx + 12, cy + 2, GOLD2)
  end
  if state == 2 then
    -- L'acqua scavalca il bordo davanti in quattro rivoli.
    for _, x in ipairs({ cx - 30, cx - 10, cx + 12, cx + 32 }) do
      for y = cy + 9, TH - 1 do
        g.fxp(x, y, (y % 3 == 0) and FOAM or WATER2); g.fxp(x + 1, y, WATER)
      end
    end
    g.line(cx - 6, cy + 8, cx - 2, cy + 18, INK)
  end
  -- Ombra/acqua alla base.
  for x = cx - 40, cx + 40 do
    if (x + state) % 4 ~= 0 then g.fxp(x, cy + 19, state == 3 and "#0e1a24" or WATER) end
  end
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
  local ox = i * 32
  for y = -6, 6 do for x = -15, 15 do
    local d = (x * x) / 225 + (y * y) / 36
    if d <= 1 then
      local col = d > 0.78 and FOAM or (d > 0.55 and WATER or WATER2)
      if d < 0.55 and (x + y * 2 + i * 3) % 9 == 0 then col = GOLD2 end
      if d < 0.3 and (x - y + i * 2) % 11 == 0 then col = "#ffffff" end
      P(ox + 16 + x, 31 + y, col)
    end
  end end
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
return #ANIMS .. " animazioni dell'Acquasantiera"
