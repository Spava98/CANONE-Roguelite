-- I nemici della Navata Allagata rifatti (docs/plan/navata-art.md §7 e §12), generati in Aseprite headless:
--   aseprite-live → run_lua: return dofile("C:/Users/loren/Desktop/RogueLite/art/aseprite/navata_enemies.lua")
-- Stesso stile ombreggiato dell'Organaro: sfere e cilindri a 5 toni, luce dall'alto a sinistra, contorno #080a14
-- sullo strato del corpo, strato fx (scie, fumo, bagliori) senza contorno. Disegnati rivolti a destra.
-- I 12 nemici della Navata. Per nemico una striscia di 24 fotogrammi: idle 4, move 4, windup 4, act 3, recover 2, hit 1, death 6.
-- Esce: godot/assets/anim/enemy2_<id>.png + godot/assets/anim/enemies2.json (celle e tag).
-- Non tocca enemies.lua né enemy_<id>.png: i nemici non ancora rifatti restano quelli.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local OUTLINE = Color { r = 8, g = 10, b = 20, a = 255 }

local TAGS = {
  { "idle", { 200, 150, 200, 150 } },
  { "move", { 100, 100, 100, 100 } },
  { "windup", { 100, 100, 100, 100 } },    -- in gioco: stirata su def.windup
  { "act", { 70, 70, 70 } },
  { "recover", { 150, 150 } },             -- in gioco: stirata su def.recover
  { "hit", { 100 } },
  { "death", { 60, 60, 60, 60, 60, 60 } }, -- in gioco: poi l'ultimo resta a terra e svanisce
}

-- ─── Colori ─────────────────────────────────────────────────────────────

local function hex(s)
  if type(s) ~= "string" then return s end
  local n = tonumber(s:sub(2, 7), 16)
  local a = #s >= 9 and tonumber(s:sub(8, 9), 16) or 255
  return Color { r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255, a = a }
end
local function mix(a, b, k)
  return Color { r = a.red + (b.red - a.red) * k, g = a.green + (b.green - a.green) * k, b = a.blue + (b.blue - a.blue) * k, a = a.alpha }
end
local DEEP, WARM = hex("#1a1030"), hex("#fff4d0")
local function tone(col, k)
  local c = hex(col)
  if k < 0 then return mix(c, DEEP, math.min(0.85, -k * 0.27)) end
  if k > 0 then return mix(c, WARM, math.min(0.9, k * 0.3)) end
  return c
end
local function hash(a, b) local h = math.sin(a * 127.1 + b * 311.7) * 43758.5453 return h - math.floor(h) end

local GLOW = "#fff0b0"
local EMBER = "#ffcf5c"

-- ─── Tela (come organaro.lua, origine in alto a sinistra della cella) ───

local function canvas(W, H)
  local g = { body = {}, fx = {}, W = W, H = H }
  local function put(t, x, y, col)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    -- g.clip: sotto quella riga il corpo non si disegna (l'annegato che affiora dall'acqua).
    if g.clip and t == g.body and y > g.clip then return end
    if x >= 0 and y >= 0 and x < W and y < H then t[y * W + x] = hex(col) end
  end
  function g.px(x, y, col) put(g.body, x, y, col) end
  function g.fxp(x, y, col) put(g.fx, x, y, col) end
  function g.rect(x, y, w, h, col, fx)
    for yy = math.floor(y + 0.5), math.floor(y + h + 0.5) - 1 do
      for xx = math.floor(x + 0.5), math.floor(x + w + 0.5) - 1 do put(fx and g.fx or g.body, xx, yy, col) end
    end
  end
  function g.line(x0, y0, x1, y1, col, fx)
    local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
    for i = 0, n do
      local x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
      if fx then g.fxp(x, y, col) else g.px(x, y, col) end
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
  -- Anello (solo bordo) di un'ellisse, nello strato fx; con `gaps` salta qualche pixel (fumo).
  function g.ring(cx, cy, rx, ry, col, gaps)
    local n = math.floor((rx + ry) * 3)
    for i = 0, n - 1 do
      if not gaps or hash(i, rx) > 0.25 then
        local a = i / n * math.pi * 2
        g.fxp(cx + math.cos(a) * rx, cy + math.sin(a) * ry, col)
      end
    end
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
    for i, c in pairs(g.fx) do
      local x, y = i % W, i // W
      local under = Color(img:getPixel(x, y))
      if c.alpha >= 255 or under.alpha == 0 then img:drawPixel(x, y, c)
      else img:drawPixel(x, y, mix(under, c, c.alpha / 255)) end
    end
    return img
  end
  return g
end

-- ─── Sordina ────────────────────────────────────────────────────────────
-- Una sordina d'ottone ossidato su quattro zampette: l'imbuto è la bocca (rosso dentro), un occhio ambra sopra.
-- Cella 24×28, piedi sulla riga 26. Corpo 14×14.

local S_BRASS, S_VERD = "#a8893e", "#5fa58a"
local S_MOUTH, S_THROAT = "#e0566f", "#4a1020"
local S_EYE = "#ffb030"

-- Cono d'ottone dalla colonna xb (dietro, stretto) a xf (davanti, largo).
-- o: cy, hb, hf, tilt (la bocca scende di tilt px), from/to (colonne da disegnare), sx/sy (spostamento del pezzo).
local function sordinaCone(g, o)
  local xb, xf = o.xb, o.xf
  for x = xb, xf do
    if x >= (o.from or xb) and x <= (o.to or xf) then
      local t = (x - xb) / (xf - xb)
      local h = math.floor(o.hb + (o.hf - o.hb) * t + 0.5)
      local cy = o.cy + math.floor(o.tilt * t + 0.5)
      for y = -h, h do
        local ny = y / (h + 0.5)
        local k = (ny < -0.65 and 1) or (ny < -0.1 and 0) or (ny < 0.45 and -1) or -2
        if ny > -0.62 and ny < -0.4 and x > xb + 1 and x < xf - 1 then k = 2 end
        local col = tone(S_BRASS, k)
        -- Fasce di sughero (come le sordine vere): due anelli scuri vicino al fondo.
        if x == xb + 2 or x == xb + 5 then col = tone("#6a4a30", k) end
        -- Verderame qua e là sulla metà in ombra.
        if ny > 0.1 and hash(x * 3 + 3, y) > 0.82 then col = tone(S_VERD, k) end
        g.px(x + (o.sx or 0), cy + y + (o.sy or 0), col)
      end
    end
  end
end

local function sordinaMouth(g, x, cy, ry, open, glow)
  -- Bordo dell'imbuto (ottone chiaro) e gola rossa, più scura al centro.
  g.ellipse(x, cy, 2, ry, tone(S_BRASS, 1))
  g.ellipse(x + 1, cy, 1, ry - 1, S_MOUTH)
  g.ellipse(x + 1, cy, 1, math.max(1, ry - 2 - open), S_THROAT)
  g.px(x - 1, cy - ry + 1, tone(S_BRASS, 2))
  if glow then g.ring(x + 1, cy, 2, ry + 1, GLOW) end
end

local function sordinaEye(g, x, y, mode)
  g.sphere(x, y, 2, tone(S_BRASS, -1))
  if mode == "closed" then
    g.rect(x - 1, y, 3, 1, tone(S_BRASS, -2))
  elseif mode == "half" then
    g.rect(x - 1, y, 3, 1, S_EYE)
    g.px(x, y, "#fff4d0")
  else
    g.rect(x - 1, y - 1, 2, 2, S_EYE)
    g.px(x - 1, y - 1, "#fff4d0")
    if mode == "wide" or mode == "glow" then g.px(x + 1, y, S_EYE) end
    if mode == "glow" then g.fxp(x, y - 3, GLOW); g.fxp(x - 3, y, GLOW); g.fxp(x + 3, y, GLOW) end
  end
end

-- Zampetta: dall'attacco sotto il corpo al piede, con il ginocchio in fuori.
local function leg(g, x0, y0, x1, y1, knee, col)
  local mx, my = (x0 + x1) / 2 + knee, (y0 + y1) / 2 - 1
  g.line(x0, y0, mx, my, col)
  g.line(mx, my, x1, y1, col)
  g.px(x1 + 1, y1, col)
end

-- p: dx, dy, tilt, stretch, hb, hf, mouthOpen, eye, legs ("stand" | "walk" | "crouch" | "trail" | "splay"),
--    phase, glow, split (spezzata in due), crack
local function sordina(g, p)
  local dx, dy = p.dx or 0, p.dy or 0
  local xb, xf = 5 + dx, 16 + dx + (p.stretch or 0)
  local cy = 17 + dy
  local hb, hf = p.hb or 3, p.hf or 5
  local tilt = p.tilt or 0
  local GY = 26
  local farc, nearc = tone(S_BRASS, -2), tone(S_BRASS, -1)
  local function legsSet(near)
    local col = near and nearc or farc
    local spots = near and { xb + 3, xf - 3 } or { xb + 5, xf - 1 }
    for i, lx in ipairs(spots) do
      local t = (lx - xb) / (xf - xb)
      local ly = cy + math.floor(hb + (hf - hb) * t + 0.5) + math.floor(tilt * t + 0.5) - 1
      local fx, kn = lx, (i == 1) and -1 or 1
      local mode = p.legs or "stand"
      if mode == "walk" then
        local s = ((p.phase or 0) + i + (near and 0 or 1)) % 4
        fx = lx + ({ -2, 0, 2, 0 })[s + 1]
      elseif mode == "crouch" then
        fx = lx + (i == 1 and -2 or 2); kn = kn * 2
      elseif mode == "trail" then
        fx = lx - 4
      elseif mode == "splay" then
        fx = lx + (i == 1 and -3 or 3); kn = kn * 2
      end
      if ly < GY then leg(g, lx, ly, fx, (mode == "trail") and GY - 2 or GY, kn, col) end
    end
  end
  -- Zampe del lato lontano (più scure), corpo, zampe del lato vicino.
  legsSet(false)
  local cone = { xb = xb, xf = xf, cy = cy, hb = hb, hf = hf, tilt = tilt }
  if p.split then
    local m = math.floor((xb + xf) / 2)
    cone.to, cone.sx, cone.sy = m, -p.split, p.split // 2
    sordinaCone(g, cone)
    cone.to, cone.from, cone.sx, cone.sy = nil, m + 1, p.split, p.split
    sordinaCone(g, cone)
    sordinaMouth(g, xf + 1 + p.split, cy + tilt + p.split, hf, 0, false)
  else
    sordinaCone(g, cone)
    sordinaMouth(g, xf + 1, cy + tilt, hf + (p.mouthOpen or 0), p.mouthOpen or 0, p.glow)
    local ex = math.floor((xb + xf) / 2)
    local et = (ex - xb) / (xf - xb)
    local eh = math.floor(hb + (hf - hb) * et + 0.5)
    sordinaEye(g, ex, cy - eh - 1 + math.floor(tilt * et + 0.5), p.eye or "open")
  end
  if p.crack then g.line(xb + 6, cy - 4, xb + 7, cy + 4, "#fff4d0") end
  legsSet(true)
end

local function sordinaFrames()
  local F = {}
  local function add(p, extra)
    local g = canvas(24, 28)
    if p then sordina(g, p) end
    if extra then extra(g) end
    F[#F + 1] = g.image()
  end
  -- idle: respiro dell'imbuto, un battito di ciglia.
  add({ dy = 0 })
  add({ dy = -1 })
  add({ dy = 0, mouthOpen = 1 })
  add({ dy = 0, eye = "half" })
  -- move: zampette alternate, polvere ogni due passi.
  for i = 0, 3 do
    add({ dy = (i % 2 == 1) and -1 or 0, legs = "walk", phase = i }, function(g)
      if i % 2 == 0 then g.fxp(3, 26, "#9aa8c8a0"); g.fxp(2, 25, "#9aa8c860") end
    end)
  end
  -- windup: si acquatta all'indietro, l'imbuto si apre, l'occhio si accende; l'ultimo col bagliore.
  add({ dx = -1, dy = 1, legs = "crouch", eye = "wide" })
  add({ dx = -2, dy = 2, mouthOpen = 1, legs = "crouch", eye = "wide", tilt = -1 })
  add({ dx = -2, dy = 2, mouthOpen = 1, legs = "crouch", eye = "wide", tilt = -1 })
  add({ dx = -3, dy = 3, mouthOpen = 2, legs = "crouch", eye = "glow", tilt = -1, glow = true })
  -- act: balzo, il fotogramma più lungo per primo, scia dietro.
  for i = 0, 2 do
    add({ dx = 3 - i, dy = -2 + i, stretch = 3 - i, legs = "trail", eye = "wide", mouthOpen = 1 }, function(g)
      local len = 6 - i * 2
      for k = 0, 2 do
        if len > 0 then g.line(1, 13 + k * 3, 1 + len, 13 + k * 3, "#fff4d0a0", true) end
      end
    end)
  end
  -- recover: piantata col muso a terra, zampe aperte, occhio intontito.
  add({ dy = 3, tilt = 3, legs = "splay", eye = "half", hf = 4 })
  add({ dy = 3, tilt = 2, legs = "splay", eye = "half", hf = 4 }, function(g) g.fxp(9, 8, "#fff4d0"); g.fxp(13, 7, "#fff4d0") end)
  -- hit: scarto all'indietro, occhio chiuso.
  add({ dx = -2, tilt = -1, eye = "closed", hf = 4 })
  -- death: si crepa, si spezza, i cocci cadono e restano a terra (l'ultimo è il segno che resta).
  add({ crack = true, eye = "closed" })
  add({ split = 1, dy = 1 }, function(g) g.fxp(12, 8, S_MOUTH); g.fxp(15, 6, S_MOUTH) end)
  add({ split = 2, dy = 3, tilt = 2, legs = "splay" }, function(g) g.fxp(10, 6, S_MOUTH); g.fxp(17, 4, S_EYE) end)
  local function shards(g, k)
    g.ellipse(7, 24, 3, 1, tone(S_BRASS, -1))
    g.ellipse(16, 24, 3, 2, tone(S_BRASS, 0))
    g.ellipse(17, 24, 1, 1, S_THROAT)
    g.px(11, 25, tone(S_VERD, 0)); g.px(13, 24, tone(S_BRASS, 1))
    if k > 0 then g.fxp(12, 20 - k, "#e0566fa0") end
  end
  add(nil, function(g) shards(g, 2); g.sphere(12, 21, 2, tone(S_BRASS, -1)) end)
  add(nil, function(g) shards(g, 4) end)
  add(nil, function(g) shards(g, 0) end)
  return F
end

-- ─── Cappellano ─────────────────────────────────────────────────────────
-- Un cappellano incappucciato in tonaca viola-blu, viso pallido con occhi d'acqua, turibolo d'ottone alla catena.
-- Cella 32×32, piedi sulla riga 30. Corpo 16×22.

local C_ROBE, C_HOOD = "#6a7ad0", "#4a58a8"
local C_FACE, C_EYES = "#d8dcef", "#bff4ff"
local C_TRIM, C_BRASS = "#d8b860", "#b89a48"
local C_SMOKE = "#c8c0f0"

local function censer(g, x, y, lit, glow)
  g.sphere(x, y, 3, C_BRASS, 2)
  g.rect(x - 1, y - 4, 3, 2, tone(C_BRASS, 1))
  g.px(x, y - 5, tone(C_BRASS, 2))
  -- Fori con la brace.
  g.px(x - 1, y, lit and EMBER or tone(C_BRASS, -2))
  g.px(x + 1, y, lit and EMBER or tone(C_BRASS, -2))
  if glow then g.ring(x, y, 4, 4, GLOW) end
end

-- Tonaca a campana: dalle spalle (sy) all'orlo (hy), larghezza da ws a wh; sway sposta l'orlo.
local function robe(g, cx, sy, hy, ws, wh, sway)
  for y = sy, hy do
    local t = (y - sy) / math.max(1, hy - sy)
    local w = math.floor(ws + (wh - ws) * t + 0.5)
    local x0 = cx - math.floor(w / 2) + math.floor((sway or 0) * t + 0.5)
    for i = 0, w - 1 do
      local u = i / math.max(1, w - 1)
      local k = (u < 0.18 and 1) or (u < 0.55 and 0) or (u < 0.82 and -1) or -2
      if (i == math.floor(w * 0.35) or i == math.floor(w * 0.7)) and t > 0.3 then k = k - 1 end
      if y == hy then k = k - 1 end
      g.px(x0 + i, y, tone(C_ROBE, k))
    end
  end
  -- Stola d'oro sul davanti.
  if hy - sy > 4 then
    g.rect(cx + 1, sy + 1, 1, hy - sy - 2, C_TRIM)
    g.rect(cx + 2, sy + 1, 1, hy - sy - 2, tone(C_TRIM, -1))
  end
end

local function hood(g, x, y, eyes)
  g.sphere(x, y, 5, C_HOOD, 5)
  -- Viso nell'apertura del cappuccio, verso destra.
  -- Dentro il cappuccio è buio: si vedono solo gli occhi d'acqua e il mento pallido.
  g.rect(x + 1, y - 2, 4, 5, "#141428")
  g.rect(x + 2, y - 3, 2, 1, "#141428")
  g.rect(x + 2, y + 2, 2, 1, tone(C_FACE, -1))
  if eyes == "glow" then
    g.rect(x + 2, y - 1, 1, 2, C_EYES); g.rect(x + 4, y - 1, 1, 2, C_EYES)
    g.fxp(x + 3, y - 4, GLOW); g.fxp(x + 6, y - 1, GLOW)
  elseif eyes == "closed" then
    g.px(x + 2, y, tone(C_EYES, -2)); g.px(x + 4, y, tone(C_EYES, -2))
  elseif eyes ~= "none" then
    g.px(x + 2, y - 1, C_EYES); g.px(x + 4, y - 1, C_EYES)
    g.px(x + 2, y, tone(C_EYES, -1)); g.px(x + 4, y, tone(C_EYES, -1))
  end
end

local function sleeve(g, x0, y0, x1, y1)
  g.line(x0, y0, x1, y1, tone(C_ROBE, -1))
  g.line(x0 + 1, y0, x1 + 1, y1, tone(C_ROBE, 0))
  g.line(x0, y0 + 1, x1, y1 + 1, tone(C_ROBE, -2))
  g.rect(x1 + 1, y1, 2, 2, C_FACE)
end

local function smoke(g, x, y, r)
  g.ellipse(x, y, r, math.max(1, r - 1), C_SMOKE .. "90", true)
  g.fxp(x - 1, y - 1, "#f0ecffb0")
end

-- p: dx, hx/dy (testa), sink (spalle abbassate), ws/wh, sway, feet, arm ("down" | "up" | "front" | "low"),
--    censer {x, y}, lit, glow, eyes
local function cappellano(g, p)
  local cx = 15 + (p.dx or 0)
  local sink = p.sink or 0
  local sy, hy = 16 + sink, 29
  -- Piedi sotto l'orlo.
  local f = p.feet or 0
  g.rect(cx - 3 + (f == 1 and -1 or 0), 30, 3, 1, "#1a1a2a")
  g.rect(cx + 1 + (f == 2 and 1 or 0), 30, 3, 1, "#1a1a2a")
  robe(g, cx, sy, hy, p.ws or 8, p.wh or 14, p.sway)
  -- Mano dietro, al petto.
  g.rect(cx - 2, sy + 4, 3, 2, tone(C_ROBE, -1))
  g.rect(cx - 1, sy + 4, 2, 1, C_FACE)
  -- Collare bianco.
  g.rect(cx - 2, sy, 6, 1, "#e8e8f0")
  hood(g, cx + (p.hx or 0), 11 + sink + (p.dy or 0), p.eyes)
  -- Braccio davanti e turibolo.
  local hands = { down = { cx + 6, sy + 6 }, up = { cx + 3, sy - 9 }, front = { cx + 9, sy + 3 }, low = { cx + 7, sy + 9 } }
  local hand = hands[p.arm or "down"]
  if p.censer then
    g.line(hand[1] + 2, hand[2] + 1, p.censer[1], p.censer[2] - 5, tone(C_BRASS, -1))
    censer(g, p.censer[1], p.censer[2], p.lit ~= false, p.glow)
  end
  sleeve(g, cx + 4, sy + 1, hand[1], hand[2])
end

local function cappellanoFrames()
  local F = {}
  local function add(p, extra)
    local g = canvas(32, 32)
    if p then cappellano(g, p) end
    if extra then extra(g) end
    F[#F + 1] = g.image()
  end
  -- idle: il turibolo dondola, il fumo sale.
  local sw = { -2, 0, 2, 0 }
  for i = 1, 4 do
    add({ dy = (i == 3) and -1 or 0, censer = { 22 + sw[i], 27 } }, function(g)
      smoke(g, 21 + sw[i], 20 - i, 1)
      smoke(g, 23, 13 - (i % 2), 1)
    end)
  end
  -- move: l'orlo ondeggia, i piedi si alternano, il turibolo dondola di più.
  local mw = { -3, 0, 3, 0 }
  for i = 1, 4 do
    add({ dy = (i % 2 == 0) and -1 or 0, sway = (i <= 2) and 1 or -1, feet = (i % 2 == 1) and 1 or 2, censer = { 22 + mw[i], 27 } }, function(g)
      smoke(g, 20 - i, 21, 1)
    end)
  end
  -- windup: alza il turibolo sopra la testa e lo fa girare, con una scia di fumo; l'ultimo col bagliore.
  local orbit = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }
  for i = 1, 4 do
    local ox, oy = orbit[i][1], orbit[i][2]
    add({ dx = -1, hx = -1, arm = "up", eyes = (i == 4) and "glow" or "open", censer = { 18 + ox * 7, 5 + oy * 2 }, glow = (i == 4) }, function(g)
      for k = 1, i + 1 do
        local a = math.atan(oy, ox) - k * 0.55
        g.fxp(18 + math.cos(a) * 7, 5 + math.sin(a) * 2, C_SMOKE .. "c0")
      end
    end)
  end
  -- act: colpo verso il basso, anello d'incenso che si allarga intorno ai piedi.
  for i = 1, 3 do
    add({ dx = 1, arm = "front", censer = { 27, 24 }, eyes = "glow" }, function(g)
      local r = 5 + i * 3
      g.ring(16, 26, r + 2, math.floor(r / 2), C_SMOKE .. "e0", true)
      g.ring(16, 26, r, math.floor(r / 2) - 1, "#f0ecff90", true)
      g.fxp(27, 17, EMBER)
    end)
  end
  -- recover: piegato, il turibolo appoggiato a terra, tossisce.
  add({ sink = 2, dy = 2, hx = 2, arm = "low", censer = { 25, 28 }, lit = false, eyes = "closed" }, function(g) smoke(g, 26, 22, 1) end)
  add({ sink = 2, dy = 1, hx = 2, arm = "low", censer = { 25, 28 }, lit = false, eyes = "closed" }, function(g) smoke(g, 27, 20, 2) end)
  -- hit: scarto all'indietro, il turibolo vola indietro.
  add({ dx = -1, hx = -2, eyes = "closed", censer = { 18, 27 } })
  -- death: la testa va all'indietro, la tonaca si affloscia in un mucchio, il turibolo cade, il fumo si disperde.
  add({ hx = -2, dy = -1, eyes = "none", censer = { 20, 28 }, lit = false }, function(g) smoke(g, 16, 4, 2) end)
  add({ sink = 4, dy = 3, ws = 9, wh = 15, hx = -1, eyes = "none", arm = "low", censer = { 24, 28 }, lit = false }, function(g) smoke(g, 14, 6, 2) end)
  add({ sink = 8, dy = 7, ws = 11, wh = 16, eyes = "none", arm = "low", censer = { 25, 28 }, lit = false }, function(g) smoke(g, 13, 8, 3) end)
  local function pile(g, h, s)
    robe(g, 15, 30 - h, 29, 12, 17, 0)
    if h > 3 then g.sphere(14, 29 - h, 4, C_HOOD, 3) end
    censer(g, 25, 28, false, false)
    if s > 0 then smoke(g, 14, 22 - s * 3, s) end
  end
  add(nil, function(g) pile(g, 7, 2) end)
  add(nil, function(g) pile(g, 5, 1) end)
  add(nil, function(g) pile(g, 3, 0) end)
  return F
end

-- ─── Gli altri dieci: struttura comune ──────────────────────────────────
-- draw(g, tag, i) disegna il fotogramma i (da 1) del tag; build gira i tag nell'ordine di TAGS.

local function build(W, H, draw)
  return function()
    local F = {}
    for _, t in ipairs(TAGS) do
      for i = 1, #t[2] do
        local g = canvas(W, H)
        draw(g, t[1], i)
        F[#F + 1] = g.image()
      end
    end
    return F
  end
end

-- Tonaca generica (chierico, corista, annegato, basso): come robe() del cappellano ma col colore dato.
local function gown(g, cx, sy, hy, ws, wh, sway, col)
  for y = sy, hy do
    local t = (y - sy) / math.max(1, hy - sy)
    local w = math.floor(ws + (wh - ws) * t + 0.5)
    local x0 = cx - math.floor(w / 2) + math.floor((sway or 0) * t + 0.5)
    for i = 0, w - 1 do
      local u = i / math.max(1, w - 1)
      local k = (u < 0.18 and 1) or (u < 0.55 and 0) or (u < 0.82 and -1) or -2
      if w > 9 and (i == math.floor(w * 0.35) or i == math.floor(w * 0.7)) and t > 0.3 then k = k - 1 end
      if y == hy then k = k - 1 end
      g.px(x0 + i, y, tone(col, k))
    end
  end
end

local function note(g, x, y, col)
  g.fxp(x, y, col); g.fxp(x + 1, y, col); g.fxp(x, y + 1, col); g.fxp(x + 1, y + 1, col)
  g.line(x + 1, y - 4, x + 1, y, col, true)
  g.fxp(x + 2, y - 4, col); g.fxp(x + 3, y - 3, col)
end

local function drip(g, x, y, col) g.fxp(x, y, col); g.fxp(x, y + 1, col .. "90") end

-- ─── Stonatore: spettro dal collo lungo e la bocca a "O" ───────────────

local ST = "#b07cf0"
local function stonatore(g, tag, i)
  local x, y = 9, 20
  local hx, hy = 15, 7
  local m, eyes, tail, lean = 2, "open", i, 0
  local charge, glow = 0, false
  if tag == "idle" then y = y + ({ 0, -1, -1, 0 })[i]; hy = hy + ({ 0, -1, -1, 0 })[i]
  elseif tag == "move" then lean = 1; y = y + ({ 0, -1, 0, -1 })[i]; hy = hy + ({ 0, -1, 0, -1 })[i]; tail = i * 2
  elseif tag == "windup" then hx = hx - (i >= 2 and 1 or 0); m = ({ 2, 3, 3, 4 })[i]; charge = i; glow = i == 4
  elseif tag == "act" then hx = hx - ({ 3, 2, 1 })[i]; m = 3
  elseif tag == "recover" then hx, hy = hx - 1, hy + 2; m = 1; eyes = "half"
  elseif tag == "hit" then hx = hx - 2; y = y + 1; eyes = "closed"; m = 1
  else
    -- death: si sfalda in note; l'ultimo è una macchia viola a terra.
    if i >= 4 then
      g.ellipse(11, 25, 5 - math.max(0, i - 5), 1, ST .. "90", true)
      if i < 6 then note(g, 6 + i, 14 - i * 2, "#f0e8ff"); note(g, 14, 18 - i, ST) end
      if i == 6 then note(g, 12, 23, "#7a58a8") end
      return
    end
    y = y + i; hx, hy = hx - i, hy + i * 2; eyes = "x"; m = 3 - i // 2
    if i >= 2 then note(g, 17, 6 - i, "#f0e8ff") end
    if i == 3 then note(g, 6, 8, ST) end
  end
  -- Coda a ricciolo, corpo, collo, testa.
  for t = 0, 6 do
    local w = math.max(1, 4 - t // 2)
    local ox = math.floor(math.sin(tail * 0.9 + t * 0.8) * 1.2 + 0.5) - lean * (t // 3)
    g.rect(x - w // 2 + ox - 1, y + 4 + t, w, 1, tone(ST, t > 3 and -2 or -1))
  end
  g.sphere(x, y, 5, ST, 5)
  g.line(x + 1, y - 4, hx - 2, hy + 3, tone(ST, -1))
  g.line(x + 2, y - 4, hx - 1, hy + 3, tone(ST, 0))
  g.line(x + 3, y - 4, hx, hy + 3, tone(ST, -1))
  g.sphere(hx, hy, 4, ST, 4)
  -- Occhi chiari e bocca a "O" (gola scura col bordo chiaro).
  if eyes == "closed" then g.px(hx, hy - 2, tone(ST, -2)); g.px(hx + 2, hy - 2, tone(ST, -2))
  elseif eyes == "x" then g.px(hx, hy - 2, "#1a0f2a"); g.px(hx + 2, hy - 2, "#1a0f2a")
  elseif eyes == "half" then g.px(hx, hy - 1, "#f0e8ff"); g.px(hx + 2, hy - 1, "#f0e8ff")
  else g.rect(hx, hy - 3, 1, 2, "#f0e8ff"); g.rect(hx + 2, hy - 3, 1, 2, "#f0e8ff") end
  g.ellipse(hx + 2, hy + 1, 1, m, tone(ST, 2))
  g.ellipse(hx + 2, hy + 1, 0, m - 1, "#1a0f2a")
  -- In carica nasce una nota dentro la bocca.
  if charge >= 2 then g.fxp(hx + 2, hy + 1, "#fff4d0") end
  if charge >= 3 then g.fxp(hx + 2, hy, "#fff4d0"); g.fxp(hx + 2, hy + 2, "#fff4d0") end
  if glow then g.ring(hx + 2, hy + 1, 2, m + 1, GLOW) end
  if tag == "act" then note(g, hx + 4 + i * 2, hy + 1 - i, "#fff4d0") end
  if tag == "move" then g.fxp(x - 6, y + 6, "#d8c0ff80"); g.fxp(x - 8, y + 8, "#d8c0ff50") end
end

-- ─── Goccia: goccia d'acqua santa con un viso ───────────────────────────

local GC = "#8fd6f0"
local function dropShape(g, cx, by, rx, ry, top)
  g.sphere(cx, by - ry, rx, GC, ry)
  for t = 1, top do
    local w = math.max(1, math.floor(rx * 2 * (1 - t / (top + 1)) + 0.5))
    local yy = by - 2 * ry - t + 1
    for k = 0, w - 1 do g.px(cx - w // 2 + k, yy, tone(GC, (k == 0 and 1) or (k >= w - 1 and -1) or 0)) end
  end
  g.px(cx - rx + 2, by - ry - 2, "#ffffff")
  g.px(cx - rx + 2, by - ry - 1, tone(GC, 2))
end
local function dropFace(g, cx, y, eyes)
  if eyes == "closed" then g.px(cx + 1, y, "#1a2a40"); g.px(cx + 3, y, "#1a2a40")
  elseif eyes == "half" then g.px(cx + 1, y, "#1a2a40"); g.px(cx + 3, y, "#1a2a40")
  else g.rect(cx + 1, y - 1, 1, 2, "#1a2a40"); g.rect(cx + 3, y - 1, 1, 2, "#1a2a40") end
  if eyes ~= "closed" then g.px(cx + 2, y + 2, "#2a5a80") end
end
local function goccia(g, tag, i)
  local cx, by, rx, ry, top, eyes = 12, 26, 5, 5, 4, "open"
  if tag == "idle" then rx, ry = ({ 5, 5, 6, 5 })[i], ({ 5, 5, 4, 5 })[i]
  elseif tag == "move" then
    rx, ry, by = ({ 6, 4, 5, 6 })[i], ({ 4, 6, 5, 4 })[i], ({ 26, 25, 23, 26 })[i]
    if i == 4 then g.fxp(5, 26, GC .. "a0"); g.fxp(19, 26, GC .. "a0") end
  elseif tag == "windup" then
    rx, ry, top = ({ 5, 4, 4, 4 })[i], ({ 5, 6, 6, 7 })[i], ({ 4, 5, 6, 6 })[i]
  elseif tag == "act" then rx, ry, top = 6, 4, 3
  elseif tag == "recover" then rx, ry, top, eyes = 7, 3, 2, "half"
  elseif tag == "hit" then rx, ry, top, eyes, cx = 7, 3, 2, "closed", 11
  else
    if i >= 3 then
      g.ellipse(12, 25, math.min(9, 6 + i), 1, GC .. "c0", true)
      g.ellipse(11, 25, math.min(6, 3 + i), 1, "#c8f0ffc0", true)
      if i <= 4 then g.fxp(6, 21 + i, GC); g.fxp(18, 20 + i, GC) end
      return
    end
    rx, ry, top, eyes = 7 + i, 3 - i, 1, "closed"
    g.fxp(5, 18, GC); g.fxp(19, 17, GC); g.fxp(12, 14, GC)
  end
  dropShape(g, cx, by, rx, ry, top)
  dropFace(g, cx, by - ry, eyes)
  if tag == "windup" and i >= 2 then
    local ty = by - 2 * ry - top - 1 - (i - 2)
    for k = -1, 1 do g.px(cx + k * 3, ty - math.abs(k), GC); g.px(cx + k * 3, ty - math.abs(k) - 1, "#e8faff") end
    if i == 4 then g.ring(cx, ty, 4, 2, GLOW) end
  elseif tag == "act" then
    for k = -1, 1 do
      local a, d = k * 0.5 - 0.35, 5 + i * 3
      g.fxp(cx + 3 + math.cos(a) * d, by - 8 + math.sin(a) * d, "#bff4ff")
      g.fxp(cx + 2 + math.cos(a) * d, by - 8 + math.sin(a) * d, GC)
    end
  end
end

-- ─── Chierico: chierico in fretta col cero spento ───────────────────────

local CH, SKIN2, HAIR2 = "#c8d0ff", "#e8dccf", "#3a2a2a"
local CANDLE = "#f0ead8"
local function chierico(g, tag, i)
  local cx, sink, lean, sway, feet = 11, 0, 0, 0, 0
  local candle, eyes = "front", "open"
  if tag == "idle" then sink = ({ 0, 0, 1, 0 })[i]
  elseif tag == "move" then feet = i % 2 + 1; sway = (i <= 2) and 1 or -1; lean = 1; sink = i % 2
  elseif tag == "windup" then sink = ({ 1, 2, 2, 3 })[i]; lean = -1; candle = "back"; eyes = "narrow"
  elseif tag == "act" then lean = 2; candle = "lance"; eyes = "narrow"; sway = -2
  elseif tag == "recover" then sink = 2; lean = 2; candle = "droop"; eyes = "closed"
  elseif tag == "hit" then lean = -2; eyes = "closed"
  else
    if i >= 4 then
      gown(g, 11, 21 + i, 25, 10, 12, 0, CH)
      if i < 6 then g.sphere(8, 18 + i, 3, SKIN2) end
      g.rect(14, 25, 6, 1, CANDLE); g.px(20, 25, HAIR2)
      return
    end
    sink = i * 2; lean = -i; candle = "droop"; eyes = "closed"
  end
  local sy, hy = 16 + sink, 25
  g.rect(cx - 3 + (feet == 1 and -1 or 0), 26, 3, 1, "#1a1a2a")
  g.rect(cx + 1 + (feet == 2 and 1 or 0), 26, 3, 1, "#1a1a2a")
  if candle == "back" then g.line(cx - 4, sy + 2, cx - 8, sy - 2, CANDLE); g.px(cx - 9, sy - 3, HAIR2) end
  gown(g, cx, sy, hy, 6, 10, sway, CH)
  g.rect(cx - 1, sy, 4, 1, "#ffffff")
  local hx, hyy = cx + 1 + lean, 11 + sink
  g.sphere(hx, hyy, 4, SKIN2)
  -- Tonsura: corona di capelli scuri intorno al cerchio pelato.
  g.rect(hx - 4, hyy - 3, 3, 4, HAIR2); g.rect(hx - 2, hyy - 4, 2, 1, HAIR2); g.px(hx - 3, hyy + 1, HAIR2)
  if eyes == "closed" then g.rect(hx + 2, hyy + 1, 2, 1, tone(SKIN2, -2))
  elseif eyes == "narrow" then g.rect(hx + 2, hyy, 2, 1, "#1a1a2a")
  else g.rect(hx + 2, hyy, 1, 2, "#1a1a2a"); g.px(hx + 4, hyy, "#1a1a2a") end
  if candle == "front" then
    g.rect(cx + 7, sy - 2, 1, 6, CANDLE); g.px(cx + 7, sy - 3, HAIR2); g.rect(cx + 5, sy + 3, 3, 2, SKIN2)
    if tag == "idle" then g.fxp(cx + 7 + (i % 2), sy - 5 - (i % 2), "#a0a8c0a0") end
  elseif candle == "lance" then
    g.rect(cx + 4, sy + 3, 9 - i, 1, CANDLE); g.px(cx + 13 - i, sy + 3, HAIR2); g.rect(cx + 3, sy + 3, 2, 2, SKIN2)
    for k = 0, 2 do g.line(0, sy + k * 3, 4 - i, sy + k * 3, "#fff4d0a0", true) end
  elseif candle == "droop" then
    g.line(cx + 4, sy + 5, cx + 8, sy + 9, CANDLE); g.rect(cx + 3, sy + 4, 2, 2, SKIN2)
  else
    g.rect(cx - 4, sy + 2, 2, 2, SKIN2)
  end
  if tag == "windup" and i == 4 then g.ring(hx + 2, hyy, 3, 3, GLOW); g.fxp(cx - 9, sy - 4, GLOW) end
end

-- ─── Corista: chierichetto con aureola e libro dei canti ────────────────

local CO, HALO, BOOK = "#5fd6c4", "#ffd870", "#8a3a30"
local function corista(g, tag, i)
  local cx, sink, feet, sway = 11, 0, 0, 0
  local book, haloLit, haloDy, sing, eyes = "chest", false, 0, false, "open"
  if tag == "idle" then haloDy = ({ 0, -1, -1, 0 })[i]; sing = i % 2 == 0
  elseif tag == "move" then feet = i % 2 + 1; sway = (i <= 2) and 1 or -1; haloDy = i % 2
  elseif tag == "windup" then book = (i >= 2) and "up" or "chest"; haloLit = i >= 3; haloDy = -1; sing = true
  elseif tag == "act" then book = "up"; haloLit = true; sing = true
  elseif tag == "recover" then book = "low"; sink = 1; eyes = "half"; haloDy = 1
  elseif tag == "hit" then eyes = "closed"; haloDy = -2; cx = 10
  else
    if i >= 4 then
      gown(g, 11, 21 + i, 25, 10, 13, 0, CO)
      g.rect(7, 21 + i, 8, 2, "#f0f0f8")
      g.rect(15, 24, 4, 2, BOOK)
      g.ring(5, 25, 2, 1, HALO)
      return
    end
    sink = i * 2; eyes = "closed"; book = "low"; haloDy = -2 - i * 2
  end
  local sy, hy = 15 + sink, 25
  g.rect(cx - 3 + (feet == 1 and -1 or 0), 26, 3, 1, "#1a1a2a")
  g.rect(cx + 1 + (feet == 2 and 1 or 0), 26, 3, 1, "#1a1a2a")
  gown(g, cx, sy, hy, 6, 10, sway, CO)
  -- Cotta bianca col bordo a pizzo sulla metà alta.
  for y = sy, sy + 3 do
    local w = 6 + (y - sy) // 2
    for k = 0, w - 1 do g.px(cx - w // 2 + k, y, tone("#f0f0f8", (k == 0) and 1 or ((k >= w - 2) and -1 or 0))) end
  end
  for k = 0, 6, 2 do g.px(cx - 3 + k, sy + 4, "#f0f0f8") end
  local hx, hyy = cx + 1, 10 + sink
  g.sphere(hx, hyy, 4, SKIN2)
  g.rect(hx - 4, hyy - 4, 7, 2, "#8a5a3a"); g.rect(hx - 4, hyy - 2, 2, 2, "#8a5a3a")
  if eyes == "closed" then g.rect(hx + 1, hyy, 2, 1, tone(SKIN2, -2))
  elseif eyes == "half" then g.px(hx + 1, hyy, "#1a1a2a"); g.px(hx + 3, hyy, "#1a1a2a")
  else g.rect(hx + 1, hyy - 1, 1, 2, "#1a1a2a"); g.rect(hx + 3, hyy - 1, 1, 2, "#1a1a2a") end
  if sing then g.px(hx + 2, hyy + 2, "#6a2a2a") end
  -- Aureola staccata sopra la testa.
  local ay = hyy - 7 + haloDy
  local hc = haloLit and "#fff4c0" or HALO
  g.line(hx - 2, ay - 1, hx + 2, ay - 1, hc, true); g.line(hx - 2, ay + 1, hx + 2, ay + 1, tone(HALO, -1), true)
  g.fxp(hx - 3, ay, hc); g.fxp(hx + 3, ay, tone(HALO, -1))
  if haloLit then g.ring(hx, ay, 5, 2, GLOW .. "a0") end
  if book == "chest" then g.rect(cx + 2, sy + 4, 4, 3, BOOK); g.rect(cx + 2, sy + 4, 4, 1, "#f0ead8"); g.rect(cx + 1, sy + 6, 2, 1, SKIN2)
  elseif book == "up" then g.line(cx + 3, sy + 1, hx + 3, hyy - 7, tone(CO, -1)); g.rect(hx + 2, hyy - 10, 5, 3, BOOK); g.rect(hx + 2, hyy - 10, 5, 1, "#f0ead8")
  else g.rect(cx + 3, sy + 8, 4, 3, BOOK) end
  if tag == "act" then
    -- Raggio dall'aureola verso l'alleato, che si allunga.
    g.line(hx + 4, ay, hx + 6 + i * 3, ay - 3 - i * 2, "#c8fff0", true)
    g.line(hx + 4, ay + 1, hx + 6 + i * 3, ay - 2 - i * 2, CO .. "c0", true)
  end
end

-- ─── Annegato: pallido, alghe tra i capelli; affiora prima di colpire ───

local AN_SKIN, AN_COAT = "#a8c8b8", "#2a3a3a"
local ALG, WATER2 = "#4aa86a", "#3f9fc0"
local function annegatoBody(g, cx, sink, hdx, hdy, arms, eyes)
  local sy = 15 + sink
  g.rect(cx - 3, 27, 2, 3, "#1a2020"); g.rect(cx + 1, 27, 2, 3, "#1a2020")
  gown(g, cx, sy, 27, 7, 10, 0, AN_COAT)
  g.px(cx - 3, 27, tone(AN_COAT, 1)); g.px(cx + 2, 26, tone(AN_COAT, 1))
  local hx, hy = cx + 1 + hdx, 10 + sink + hdy
  g.sphere(hx, hy, 4, AN_SKIN)
  g.rect(hx - 4, hy - 4, 8, 3, "#16222a"); g.rect(hx - 4, hy - 1, 2, 4, "#16222a")
  g.line(hx - 4, hy, hx - 5, hy + 5, ALG); g.line(hx - 2, hy - 1, hx - 2, hy + 3, ALG); g.px(hx + 2, hy - 4, ALG)
  if eyes == "glow" then g.px(hx + 1, hy, "#e8fff4"); g.px(hx + 3, hy, "#e8fff4"); g.fxp(hx + 2, hy - 2, GLOW)
  elseif eyes == "closed" then g.rect(hx + 1, hy + 1, 3, 1, tone(AN_SKIN, -2))
  else g.px(hx + 1, hy, "#16222a"); g.px(hx + 3, hy, "#16222a") end
  g.px(hx + 2, hy + 2, tone(AN_SKIN, -2))
  for s = -1, 1, 2 do
    local x0, y0 = cx + s * 4, sy + 1
    local h = arms[s == -1 and 1 or 2]
    g.line(x0, y0, h[1], h[2], tone(AN_COAT, -1))
    g.line(x0 + 1, y0, h[1] + 1, h[2], tone(AN_COAT, 0))
    g.rect(h[1], h[2], 2, 2, AN_SKIN)
  end
end
local function annegato(g, tag, i)
  local cx = 15
  if tag == "windup" then
    -- Ancora sott'acqua: cerchi e bolle, poi capelli, occhi e mani che affiorano.
    g.ellipse(cx, 29, 9, 2, WATER2 .. "b0", true)
    g.ring(cx, 29, 9 + i, 2, "#bff4ffb0", true)
    g.fxp(cx - 3, 26 - i, "#bff4ff"); g.fxp(cx + 4, 25 - i % 2, "#bff4ff")
    if i >= 2 then
      g.clip = 28
      local hy = 33 - ({ 3, 5, 7 })[i - 1]
      g.sphere(cx + 1, hy, 4, AN_SKIN)
      g.rect(cx - 3, hy - 4, 8, 3, "#16222a"); g.line(cx - 3, hy, cx - 4, hy + 4, ALG)
      if i >= 3 then
        local ec = (i == 4) and "#e8fff4" or "#16222a"
        g.px(cx + 2, hy, ec); g.px(cx + 4, hy, ec)
        local up = (i - 3) * 2
        g.rect(cx - 8, 27 - up, 2, 2 + up, AN_SKIN); g.rect(cx + 8, 27 - up, 2, 2 + up, AN_SKIN)
        g.px(cx - 9, 26 - up, AN_SKIN); g.px(cx + 10, 26 - up, AN_SKIN)
      end
      g.clip = nil
      if i == 4 then g.ring(cx + 2, hy, 6, 4, GLOW) end
    end
    return
  end
  if tag == "idle" or tag == "move" then
    local s = ({ 0, 1, 0, -1 })[i]
    annegatoBody(g, cx, tag == "move" and (i % 2) or 0, s, 0, { { cx - 6 + s, 25 }, { cx + 6 + s, 25 } }, "open")
    if i % 2 == 1 then drip(g, cx - 5, 28, "#bff4ff") end
  elseif tag == "act" then
    annegatoBody(g, cx, -1, 0, -1, { { cx - 6, 4 + i }, { cx + 6, 4 + i } }, "glow")
    for k = 0, 5 do
      local a = k / 6 * math.pi + math.pi
      g.fxp(cx + math.cos(a) * (8 + i * 2), 28 + math.sin(a) * (3 + i), "#bff4ff")
    end
    g.ring(cx, 29, 10 + i * 2, 2, "#bff4ffc0", true)
  elseif tag == "recover" then
    annegatoBody(g, cx, 3, 3, 3, { { cx - 4, 28 }, { cx + 8, 28 } }, "closed")
    drip(g, cx + 5, 22 + i, "#bff4ff"); drip(g, cx - 2, 26, "#bff4ff")
  elseif tag == "hit" then
    annegatoBody(g, cx - 1, 0, -2, 0, { { cx - 8, 22 }, { cx + 4, 24 } }, "closed")
  else
    if i <= 3 then
      annegatoBody(g, cx, ({ 0, 5, 9 })[i], ({ -2, 0, 2 })[i], ({ -1, 0, 1 })[i], { { cx - 7, 27 }, { cx + 7, 27 } }, "closed")
    else
      g.ellipse(cx, 29, 10, 2, WATER2 .. "c0", true)
      if i < 6 then gown(g, cx, 23 + i, 29, 10, 14, 0, AN_COAT); g.sphere(cx + 3, 22 + i, 3, AN_SKIN) end
      g.line(cx - 6, 29, cx - 2, 28, ALG); g.line(cx + 4, 30, cx + 8, 29, ALG)
    end
  end
end

-- ─── Risacca: un'onda con gli occhi e la cresta di schiuma ──────────────

local RS, FOAM2 = "#4fb0e0", "#e8faff"
local function wave(g, cx, h, len, curl, ph, eyes)
  local GY = 30
  for x = -len, len do
    local u = x / len
    local prof = (u < 0) and math.sqrt(1 - u * u) or math.sqrt(math.max(0, 1 - u ^ 4))
    local hh = math.floor(h * prof + 0.5)
    for y = 0, hh do
      local f = y / math.max(1, h)
      local k = (f > 0.8 and 1) or (f > 0.45 and 0) or (f > 0.2 and -1) or -2
      g.px(cx + x, GY - y, tone(RS, k))
    end
    if hh > 0 and (math.sin(ph + x * 0.9) > 0.2 or x > len - 4) then g.px(cx + x, GY - hh, FOAM2) end
  end
  -- Ricciolo della cresta in avanti.
  for k = 1, curl do
    g.px(cx + len - 2 + k, GY - h - 1 + math.floor(k * k / 3), FOAM2)
    g.px(cx + len - 3 + k, GY - h + math.floor(k * k / 3), tone(RS, 1))
  end
  local ex, ey = cx + math.floor(len * 0.45), GY - math.floor(h * 0.55)
  if eyes == "closed" then g.rect(ex - 2, ey, 2, 1, "#0a2a40"); g.rect(ex + 2, ey, 2, 1, "#0a2a40")
  else
    g.rect(ex - 2, ey - 1, 2, 2, "#ffffff"); g.rect(ex + 2, ey - 1, 2, 2, "#ffffff")
    if eyes == "half" then g.rect(ex - 2, ey - 1, 2, 1, tone(RS, -1)); g.rect(ex + 2, ey - 1, 2, 1, tone(RS, -1)) end
    g.px(ex - 1, ey, "#0a2a40"); g.px(ex + 3, ey, "#0a2a40")
  end
end
local function risacca(g, tag, i)
  local cx = 15
  if tag == "idle" then wave(g, cx, 7 + (i == 2 and 1 or 0), 11, 1, i * 1.6, "open")
  elseif tag == "move" then
    wave(g, cx + 1, 6, 12, 1, i * 2.2, "open")
    for k = 0, 2 do g.fxp(cx - 14 - k * 2 + (i % 2), 30 - (k % 2), FOAM2 .. "a0") end
  elseif tag == "windup" then
    wave(g, cx - 1, 7 + i * 2, 11 - i, i, i, "open")
    if i == 4 then g.ring(cx + 6, 15, 4, 3, GLOW) end
  elseif tag == "act" then
    wave(g, cx + 2, 4, 14, 0, i * 3, "open")
    for k = 0, 4 do g.fxp(cx + 16 + (k % 3), 27 - k + i, FOAM2) end
    for k = 0, 5 do g.fxp(cx - 13 - k * 2, 30 - (k % 2), FOAM2 .. "b0") end
  elseif tag == "recover" then wave(g, cx, 3, 12, 0, i, "half")
  elseif tag == "hit" then wave(g, cx - 2, 5, 10, 0, 0, "closed")
  else
    if i <= 3 then wave(g, cx, 7 - i * 2, 11 + i, 0, i, "closed")
    else
      g.ellipse(cx, 29, 12 - (i - 4), 2, RS .. "a0", true)
      for k = 0, 8 do if hash(k, i) > 0.4 then g.fxp(cx - 10 + k * 2.5, 28 + (k % 2), FOAM2) end end
    end
  end
end

-- ─── Anguilla: lunga e lucida, si avvolge a "S" e scatta dritta ─────────

local AG = "#3f8fb0"
local function eel(g, x0, x1, cy, amp, ph, freq, belly, eye)
  local N = math.floor(x1 - x0)
  local pts = {}
  for k = 0, N do
    local t = k / N
    pts[#pts + 1] = { x0 + (x1 - x0) * t, cy + amp * math.sin(ph + t * freq) * (0.4 + 0.6 * (1 - t)), t }
  end
  for _, p in ipairs(pts) do
    local r = (p[3] > 0.82) and 3 or ((p[3] < 0.2) and 1 or 2)
    for yy = -r, r do
      local f = yy / (r + 0.5)
      local k = (f < -0.5 and 1) or (f < 0.1 and 0) or (f < 0.5 and -1) or -2
      if belly == "up" then k = -k end
      local col = tone(AG, k)
      if f > 0.45 and belly ~= "up" then col = tone("#b8e0d0", -1) end
      g.px(p[1], p[2] + yy, col)
    end
    if p[3] > 0.25 and p[3] < 0.75 and math.floor(p[1]) % 2 == 0 then g.px(p[1], p[2] - r - 1, tone(AG, -2)) end
  end
  -- Riflesso lucido lungo il dorso.
  for k = 3, #pts - 3, 2 do g.px(pts[k][1], pts[k][2] - 1, tone(AG, 2)) end
  local h = pts[#pts]
  if eye ~= "none" then
    g.px(h[1] + 1, h[2] - 1, eye == "closed" and tone(AG, -2) or "#f0fff8")
    if eye ~= "closed" then g.px(h[1] + 2, h[2] - 1, "#0a1a20") end
  end
  g.px(h[1] + 2, h[2] + 1, tone(AG, -2))
  return h
end
local function anguilla(g, tag, i)
  local cy = 25
  if tag == "idle" then eel(g, 4, 26, cy, 2, i * math.pi / 2, 6, nil, "open")
  elseif tag == "move" then eel(g, 3, 27, cy, 2.5, i * math.pi * 0.75, 7, nil, "open")
  elseif tag == "windup" then
    local h = eel(g, 6 + i, 25, cy - 1, 3 + i * 0.6, math.pi * 0.5, 9, nil, "open")
    if i == 4 then g.ring(h[1], h[2], 4, 3, GLOW) end
  elseif tag == "act" then
    eel(g, 2 + i, 29, cy, 0.4, 0, 3, nil, "open")
    for k = 0, 2 do g.line(0, cy - 3 + k * 3, 5 - i, cy - 3 + k * 3, "#fff4d0a0", true) end
  elseif tag == "recover" then eel(g, 4, 25, cy + 1, 1.5 - i * 0.5, 2.6, 4, nil, "closed")
  elseif tag == "hit" then eel(g, 3, 24, cy, 3, 1.2, 4, nil, "closed")
  else
    if i == 6 then g.ellipse(15, 27, 11, 1, AG .. "60", true) end
    eel(g, 4, 26, cy + (i >= 4 and 1 or 0), ({ 4, -4, 2, 1, 1, 0.5 })[i], 1.5, 5, (i >= 3) and "up" or nil, i >= 3 and "closed" or "open")
  end
end

-- ─── Mantice: mantice d'organo su gambe di legno ────────────────────────

local MA, WOOD2, BRASS2 = "#9a6fd0", "#7a5232", "#c8a050"
local function bellows(g, cx, h, legs, opt)
  opt = opt or {}
  local by = 27 + (opt.dy or 0)
  local ty = by - h - 3
  -- Gambe (quelle dietro più scure).
  for k, lx in ipairs({ cx - 7, cx + 7, cx - 4, cx + 4 }) do
    local off = legs and legs[k] or 0
    g.line(lx, by + 3, lx + off, 34, k <= 2 and tone(WOOD2, -2) or tone(WOOD2, -1))
  end
  -- Pieghe di cuoio a fisarmonica.
  for y = ty + 3, by - 1 do
    local z = ((y - ty) % 3 == 0)
    local w = z and 18 or 20
    for k = 0, w - 1 do
      local u = k / (w - 1)
      local kk = (u < 0.2 and 1) or (u < 0.6 and 0) or (u < 0.85 and -1) or -2
      g.px(cx - w // 2 + k, y, tone(MA, z and kk - 1 or kk))
    end
  end
  if opt.torn then g.rect(cx - 2, ty + 4, 3, math.max(1, h - 2), tone(MA, -3)) end
  -- Assi di legno sopra e sotto, con i chiodi d'ottone.
  for _, yy in ipairs({ ty, by }) do
    local sx = (yy == ty) and (opt.slide or 0) or 0
    g.rect(cx - 11 + sx, yy, 22, 3, WOOD2)
    g.rect(cx - 11 + sx, yy, 22, 1, tone(WOOD2, 1))
    g.rect(cx - 11 + sx, yy + 2, 22, 1, tone(WOOD2, -1))
    g.px(cx - 9 + sx, yy + 1, BRASS2); g.px(cx + 8 + sx, yy + 1, BRASS2)
  end
  -- Ugello d'ottone davanti, con la bocca scura.
  local my = math.floor((ty + by) / 2) + 1
  g.rect(cx + 10, my - 2, 3, 4, BRASS2); g.rect(cx + 13, my - 1, 3, 2, tone(BRASS2, -1)); g.px(cx + 15, my - 1, "#1a1020")
  -- Due occhi viola sull'asse di sopra.
  if not opt.dead then
    local ec = opt.glow and GLOW or "#ffe0ff"
    g.rect(cx + 3, ty + 1, 2, 1, ec); g.rect(cx + 7, ty + 1, 2, 1, ec)
  end
  return cx + 16, my
end
local function mantice(g, tag, i)
  local cx = 18
  if tag == "idle" then bellows(g, cx, ({ 6, 7, 7, 6 })[i])
  elseif tag == "move" then
    local s = ({ -1, 0, 1, 0 })[i]
    bellows(g, cx, 6, { s, -s, -s, s }, { dy = (i % 2 == 0) and -1 or 0 })
  elseif tag == "windup" then
    local nx, ny = bellows(g, cx, 6 + i * 2, { -1, 1, -1, 1 }, { glow = i == 4, dy = -(i // 2) })
    if i == 4 then g.ring(nx, ny, 3, 3, GLOW) end
  elseif tag == "act" then
    local nx, ny = bellows(g, cx, ({ 8, 5, 4 })[i])
    for k = 0, 2 do g.ellipse(nx + 2 + k * 3 + i, ny - k, 1 + i // 2, 1, "#d8c8f0a0", true) end
  elseif tag == "recover" then bellows(g, cx, 3, { -2, 2, -1, 1 }, { dy = 1 })
  elseif tag == "hit" then bellows(g, cx - 2, 5, { 1, 1, 1, 1 })
  else
    if i <= 3 then bellows(g, cx, ({ 4, 3, 2 })[i], { -2 * i, 2 * i, -i, i }, { dy = i, slide = i * 2, torn = true, dead = true })
    else
      g.rect(cx - 13, 32, 22, 2, WOOD2); g.rect(cx - 13, 32, 22, 1, tone(WOOD2, 1))
      g.rect(cx - 2, 30, 20, 2, tone(WOOD2, -1))
      g.rect(cx - 8, 33, 12, 1, tone(MA, -1))
      g.rect(cx + 16, 32, 3, 2, BRASS2)
      if i == 4 then g.ellipse(cx, 26, 4, 2, "#d8c8f080", true) end
    end
  end
end

-- ─── Zampillo: acquasantiera di pietra viva ─────────────────────────────

local ZS, ZW = "#8a9ab0", "#5fb0d0"
local function font(g, cx, opt)
  opt = opt or {}
  local dy = opt.dy or 0
  -- Base, fusto, vasca.
  g.rect(cx - 7, 31, 14, 3, tone(ZS, -1)); g.rect(cx - 7, 31, 14, 1, tone(ZS, 0))
  for k = 0, 7 do
    local u = k / 7
    g.rect(cx - 4 + k, 24 + dy, 1, 7 - dy, tone(ZS, (u < 0.2 and 1) or (u < 0.6 and 0) or (u < 0.85 and -1) or -2))
  end
  for y = 17, 24 do
    local w = math.floor(22 - (y - 17) * 1.4 + 0.5)
    for k = 0, w - 1 do
      local u = k / (w - 1)
      g.px(cx - w // 2 + k, y + dy, tone(ZS, (u < 0.18 and 1) or (u < 0.6 and 0) or (u < 0.85 and -1) or -2))
    end
  end
  g.ellipse(cx, 17 + dy, 11, 2, tone(ZS, 1))
  -- Viso scolpito: occhi d'acqua accesi, bocca scura.
  local eyc = (opt.eyes == "closed") and tone(ZS, -2) or (opt.glow and GLOW or "#bff4ff")
  g.rect(cx - 4, 20 + dy, 2, 1, eyc); g.rect(cx + 3, 20 + dy, 2, 1, eyc)
  g.rect(cx - 1, 22 + dy, 3, 1, tone(ZS, -3))
  if opt.crack then g.line(cx - 6, 18 + dy, cx - 2, 24 + dy, tone(ZS, -3)); g.line(cx + 5, 17 + dy, cx + 3, 21 + dy, tone(ZS, -3)) end
  -- Acqua nella vasca (o vasca vuota).
  if opt.empty then g.ellipse(cx, 17 + dy, 9, 1, tone(ZS, -3))
  else
    g.ellipse(cx, 17 + dy, 9, 1, ZW)
    g.px(cx - 4 + (opt.ph or 0) % 8, 17 + dy, "#e8faff")
  end
  local lv = opt.level or 0
  if lv > 0 then
    g.ellipse(cx, 17 + dy - lv // 2, 8, math.max(1, lv // 2 + 1), ZW .. "e0", true)
    g.fxp(cx - 2, 16 + dy - lv, "#e8faff")
    if lv >= 3 then
      for s = -1, 1, 2 do g.line(cx + s * 11, 17 + dy, cx + s * 11, 19 + dy + lv, ZW .. "d0", true) end
    end
  end
end
local function zampillo(g, tag, i)
  local cx = 20
  if tag == "idle" then font(g, cx, { ph = i * 2 }); if i == 3 then drip(g, cx + 10, 19, ZW) end
  elseif tag == "move" then
    font(g, cx, { dy = (i % 2 == 0) and -2 or 0, ph = i })
    if i % 2 == 1 then g.fxp(cx - 9, 33, "#9aa8c8a0"); g.fxp(cx + 9, 33, "#9aa8c8a0") end
  elseif tag == "windup" then
    font(g, cx, { level = i + (i == 4 and 1 or 0), glow = i == 4 })
    if i == 4 then g.ring(cx, 13, 8, 3, GLOW) end
  elseif tag == "act" then
    font(g, cx, { empty = i >= 2 })
    local top = ({ 0, 4, 10 })[i]
    g.rect(cx - 1, top, 3, 16 - top, "#bff4ffd0", true); g.rect(cx, top, 1, 16 - top, "#ffffff", true)
    g.ring(cx, 32, 8 + i * 4, 2 + i, ZW .. "c0", true)
    for k = 0, 5 do
      local a = k / 6 * math.pi * 2
      g.fxp(cx + math.cos(a) * (5 + i * 3), top + 2 + math.sin(a) * 2, "#bff4ff")
    end
  elseif tag == "recover" then font(g, cx, { empty = true, dy = 1, eyes = (i == 1) and "closed" or nil })
  elseif tag == "hit" then font(g, cx - 1, { eyes = "closed" })
  else
    if i <= 2 then font(g, cx, { crack = true, eyes = "closed", empty = i == 2 })
    else
      g.ellipse(cx, 32, 12, 2, ZW .. "a0", true)
      local k = math.min(i - 3, 2)
      g.rect(cx - 7, 31, 14, 3, tone(ZS, -1))
      g.sphere(cx - 8 - k, 29 + k, 3, ZS, 2); g.sphere(cx + 6 + k, 28 + k, 4, ZS, 2)
      g.sphere(cx - 1, 30, 2, tone(ZS, -1))
      if i == 3 then g.fxp(cx, 22, "#bff4ff"); g.fxp(cx - 5, 20, "#bff4ff") end
    end
  end
end

-- ─── Basso: cantore enorme e curvo, tonaca fradicia ─────────────────────

local BA, BA_TRIM, BA_SKIN = "#3e2c2a", "#d59a4a", "#c8b8a0"
local function basso(g, tag, i)
  local cx, sink, feet = 18, 0, 0
  local fists = { { 27, 27 }, { 12, 28 } }
  local hx, hy = 24, 15
  local eyes, glow = "open", false
  local heap = false
  if tag == "idle" then sink = ({ 0, 0, 1, 1 })[i]; drip(g, 9, 30 + i % 2, "#bff4ff")
  elseif tag == "move" then feet = i % 2 + 1; sink = i % 2; fists = { { 27, 26 + i % 2 }, { 12, 27 + (i + 1) % 2 } }
  elseif tag == "windup" then
    sink = -i
    local up = ({ 4, 10, 14, 17 })[i]
    fists = { { 24, 25 - up }, { 18, 25 - up } }; hx = 22; glow = i == 4
  elseif tag == "act" then sink = 2; fists = { { 31, 30 }, { 26, 31 } }; hx = 26
  elseif tag == "recover" then sink = 3; fists = { { 30, 31 }, { 24, 32 } }; eyes = "half"; hx = 26
  elseif tag == "hit" then cx = 16; hx = 21; eyes = "closed"
  else
    sink = ({ 2, 5, 8, 11, 12, 13 })[i]; eyes = "closed"; hx = 24 + math.min(i, 3)
    fists = { { 30, 32 }, { 10, 32 } }
    heap = i >= 5
  end
  local sy = 14 + sink
  g.rect(cx - 6 + (feet == 1 and -1 or 0), 33, 5, 2, "#1a1414"); g.rect(cx + 2 + (feet == 2 and 1 or 0), 33, 5, 2, "#1a1414")
  if heap then
    gown(g, cx, 27 + (i - 5), 32, 20, 26, 0, BA)
    g.rect(cx + 2, 28 + (i - 5), 6, 2, BA_TRIM)
    return
  end
  gown(g, cx, sy + 4, 32, 14, 22, 0, BA)
  g.sphere(cx - 1, sy + 5, 9, BA, 6)
  -- Stola d'ocra che pende davanti.
  g.rect(cx + 5, sy + 6, 2, math.max(1, 32 - sy - 7), BA_TRIM); g.rect(cx + 7, sy + 6, 1, math.max(1, 32 - sy - 7), tone(BA_TRIM, -1))
  -- Testa piccola, bassa e in avanti.
  local hyy = hy + sink
  g.sphere(hx, hyy, 4, BA_SKIN)
  g.rect(hx - 4, hyy - 4, 6, 2, tone(BA, -1))
  if eyes == "closed" then g.rect(hx + 1, hyy, 2, 1, tone(BA_SKIN, -2))
  elseif eyes == "half" then g.px(hx + 1, hyy, "#1a1414"); g.px(hx + 3, hyy, "#1a1414")
  else g.rect(hx + 1, hyy - 1, 1, 2, "#1a1414"); g.rect(hx + 3, hyy - 1, 1, 2, "#1a1414") end
  g.rect(hx - 1, hyy + 2, 5, 2, "#2a1e1a")
  if glow then g.px(hx + 1, hyy - 1, GLOW); g.px(hx + 3, hyy - 1, GLOW) end
  -- Braccia grosse e pugni.
  for k, f in ipairs(fists) do
    local sx0, sy0 = (k == 1) and cx + 6 or cx - 5, sy + 6
    for d = -1, 1 do g.line(sx0 + d, sy0, f[1] + d, f[2] - 2, tone(BA, k == 1 and 0 or -1)) end
    g.sphere(f[1], f[2] - 1, 2, BA_SKIN)
  end
  if glow then for _, f in ipairs(fists) do g.ring(f[1], f[2] - 1, 5, 4, GLOW) end end
  if tag == "act" then
    g.ring(29, 33, 6 + i * 4, 1 + i, "#f0e0c0d0", true)
    for k = 0, 5 do g.fxp(24 + k * 3, 30 - (k % 3) - i, "#bff4ff") end
  end
end

-- ─── Uscita ─────────────────────────────────────────────────────────────

local ENEMIES = {
  { id = "sordina", w = 24, h = 28, frames = sordinaFrames },
  { id = "cappellano", w = 32, h = 32, frames = cappellanoFrames },
  { id = "stonatore", w = 24, h = 28, frames = build(24, 28, stonatore) },
  { id = "goccia", w = 24, h = 28, frames = build(24, 28, goccia) },
  { id = "chierico", w = 24, h = 28, frames = build(24, 28, chierico) },
  { id = "corista", w = 24, h = 28, frames = build(24, 28, corista) },
  { id = "annegato", w = 32, h = 32, frames = build(32, 32, annegato) },
  { id = "risacca", w = 32, h = 32, frames = build(32, 32, risacca) },
  { id = "anguilla", w = 32, h = 32, frames = build(32, 32, anguilla) },
  { id = "mantice", w = 40, h = 36, frames = build(40, 36, mantice) },
  { id = "zampillo", w = 40, h = 36, frames = build(40, 36, zampillo) },
  { id = "basso", w = 40, h = 36, frames = build(40, 36, basso) },
}

local index = { tags = {}, size = {} }
local from = 0
for _, t in ipairs(TAGS) do
  index.tags[t[1]] = { from = from, ms = t[2] }
  from = from + #t[2]
end
local N = from

local out = {}
for _, e in ipairs(ENEMIES) do
  local frames = e.frames()
  assert(#frames == N, e.id .. ": " .. #frames .. " fotogrammi invece di " .. N)
  local strip = Image(e.w * N, e.h, ColorMode.RGB)
  for i, img in ipairs(frames) do strip:drawImage(img, Point((i - 1) * e.w, 0)) end
  strip:saveAs(ROOT .. "godot/assets/anim/enemy2_" .. e.id .. ".png")
  index.size[e.id] = { e.w, e.h }
  out[#out + 1] = e.id
end

local f = io.open(ROOT .. "godot/assets/anim/enemies2.json", "w")
f:write(json.encode(index))
f:close()
return "nemici rifatti: " .. table.concat(out, ", ") .. " (" .. N .. " fotogrammi)"
