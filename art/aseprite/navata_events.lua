-- Le scene degli eventi, le stanze "?" (docs/plan/navata-art.md §13): una scena 64×64 per evento, piede a 60.
--   aseprite-live → run_lua: return dofile("C:/Users/loren/Desktop/RogueLite/art/aseprite/navata_events.lua")
-- Stesso stile dei nemici e dei mini-boss: luce dall'alto a sinistra, 5 toni, contorno #080a14 sul corpo,
-- strato fx senza contorno. Pose: idle (ciclo), react_<opzione> (una volta), after_<opzione> (ciclo, stato finale).
-- Esce: godot/assets/anim/event2_<id>.png (una riga per animazione) + event2_<id>.json
--       {"w","h","foot","anims":{"<nome>":{"row","n","ms"}}, ...extra della scena (es. "glass" dello specchio)}.
-- Tutti e dieci gli eventi di data/json/events.json.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local W, H, FOOT = 64, 64, 60
local OUTLINE = Color { r = 8, g = 10, b = 20, a = 255 }
local GLOW = "#fff0b0"

-- ─── Colori e tela (come navata_enemies.lua) ────────────────────────────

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

local function canvas()
  local g = { body = {}, fx = {} }
  local function put(t, x, y, col)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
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
  function g.ring(cx, cy, rx, ry, col)
    local n = math.floor((rx + ry) * 4)
    for i = 0, n - 1 do
      local a = i / n * math.pi * 2
      g.fxp(cx + math.cos(a) * rx, cy + math.sin(a) * ry, col)
    end
  end
  -- Tonaca: dalle spalle (sy) all'orlo (hy), larghezza da ws a wh, pieghe verticali, `torn` = orlo strappato.
  function g.gown(cx, sy, hy, ws, wh, col, torn)
    for y = sy, hy do
      local t = (y - sy) / math.max(1, hy - sy)
      local w = math.floor(ws + (wh - ws) * t + 0.5)
      local x0 = cx - math.floor(w / 2)
      for i = 0, w - 1 do
        local u = i / math.max(1, w - 1)
        local k = (u < 0.16 and 1) or (u < 0.55 and 0) or (u < 0.82 and -1) or -2
        if (i % 5 == 2) and t > 0.25 then k = k - 1 end
        if y >= hy - 1 then k = k - 1 end
        if not (torn and y >= hy - 2 and hash(i, y) > 0.6) then g.px(x0 + i, y, tone(col, k)) end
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

local function note(g, x, y, col)
  g.rect(x, y, 2, 2, col, true); g.line(x + 1, y, x + 1, y - 3, col, true); g.fxp(x + 2, y - 3, col)
end

local function frames(n, fn)
  local F = {}
  for i = 1, n do local g = canvas(); fn(g, i); F[#F + 1] = g.image() end
  return F
end

-- ─── Organista cieco ────────────────────────────────────────────────────
-- Un vecchio curvo su uno sgabello suona un organo positivo spaccato, rivolto a destra. Occhi bianchi, frangia di
-- capelli bianchi, barba corta. A terra a sinistra la ciotola d'ottone piena di Note che brillano.
local OR_WOOD, OR_TIN, OR_ROBE = "#6a4a32", "#a0a6ba", "#4a4058"
local OR_SKIN, OR_HAIR, OR_BRASS, OR_NOTE = "#d8c0a8", "#e8e8f0", "#c8a050", "#ffd27a"

-- o: hands {dl, dr} (le due mani su e giù), head (dy), look (true = gira la testa verso di te), bowl (0..3 note
--    rimaste), puff {{x,y,col}} note dalle canne, blood (tasti macchiati), drops (gocce rosse che cadono), rings (0..)
local function organista(g, o)
  -- Organo: cassa, tastiera che sporge a sinistra, canne con una spezzata.
  for x = 36, 56 do for y = 34, 59 do
    local u = (x - 36) / 20
    local k = (u < 0.12 and 1) or (u < 0.6 and 0) or (u < 0.88 and -1) or -2
    if y >= 58 then k = k - 1 end
    if (x == 46) and y > 37 and y < 57 then k = k - 2 end
    g.px(x, y, tone(OR_WOOD, k))
  end end
  g.rect(36, 34, 21, 1, tone(OR_BRASS, 1)); g.rect(36, 35, 21, 1, tone(OR_BRASS, -1))
  g.rect(36, 57, 21, 1, tone(OR_BRASS, -1))
  for x = 39, 53, 7 do g.rect(x, 44, 3, 8, tone(OR_WOOD, -2)); g.px(x + 1, 43, tone(OR_WOOD, -1)) end
  g.line(50, 38, 53, 47, tone(OR_WOOD, -3)); g.line(53, 47, 52, 52, tone(OR_WOOD, -3))
  for x = 32, 37 do
    g.px(x, 40, tone(OR_WOOD, 1)); g.px(x, 41, (x % 2 == 0) and "#efe8d8" or "#1a1418"); g.px(x, 42, tone(OR_WOOD, -1))
  end
  if o.blood then g.px(33, 41, "#b02030"); g.px(35, 41, "#8a1828"); g.px(34, 42, "#b02030") end
  local tops = { 22, 16, 12, 14, 18, 24, 28, 26 }
  for p = 1, 8 do
    local x = 37 + (p - 1) * 2 + (p > 4 and 1 or 0)
    local top = tops[p]
    if p == 6 then top = 27 end
    for y = top, 33 do
      g.px(x, y, tone(OR_TIN, (y == top) and 2 or 1)); g.px(x + 1 - ((p == 8) and 1 or 0), y, tone(OR_TIN, -1))
    end
    g.px(x, 31, "#1a1a28")
    if p == 6 then g.px(x + 1, 26, tone(OR_TIN, -2)); g.px(x, 26, tone(OR_TIN, 0)) end
  end
  -- Sgabello.
  g.rect(13, 49, 13, 2, tone(OR_WOOD, 1)); g.rect(13, 51, 13, 1, tone(OR_WOOD, -1))
  g.rect(14, 52, 2, 8, tone(OR_WOOD, -1)); g.rect(23, 52, 2, 8, tone(OR_WOOD, -2))
  -- Vecchio: busto curvo, gambe verso l'organo.
  local hd = o.head or 0
  g.gown(19, 31 + hd // 2, 49, 9, 13, OR_ROBE)
  g.sphere(18, 35 + hd // 2, 5, OR_ROBE, 4)
  g.rect(17, 31 + hd // 2, 7, 2, tone(OR_ROBE, 1))
  g.rect(22, 46, 10, 4, tone(OR_ROBE, 0)); g.rect(22, 49, 10, 1, tone(OR_ROBE, -1))
  g.rect(29, 50, 3, 8, tone(OR_ROBE, -1)); g.rect(28, 58, 5, 2, "#2a2028")
  -- Testa: curva in avanti; con look gira verso di te (faccia di tre quarti, due occhi bianchi).
  local hx, hy = 24, 25 + hd
  g.sphere(hx, hy, 5, OR_SKIN, 5)
  g.rect(hx - 5, hy - 2, 3, 5, OR_HAIR); g.px(hx - 3, hy - 4, OR_HAIR); g.px(hx - 4, hy - 3, tone(OR_HAIR, -1))
  if o.look then
    g.rect(hx - 1, hy - 1, 2, 2, "#f4fbff"); g.rect(hx + 2, hy - 1, 2, 2, "#f4fbff")
    g.px(hx + 1, hy + 1, tone(OR_SKIN, -2))
    g.rect(hx - 1, hy + 3, 5, 2, OR_HAIR)
    if o.stare then g.fxp(hx, hy - 1, "#ffffffc0"); g.fxp(hx + 3, hy - 1, "#ffffffc0") end
  else
    g.rect(hx + 2, hy - 1, 2, 2, "#f4fbff"); g.px(hx + 3, hy - 2, tone(OR_SKIN, -1))
    g.px(hx + 5, hy, tone(OR_SKIN, 0)); g.px(hx + 6, hy + 1, tone(OR_SKIN, -1))
    g.rect(hx, hy + 3, 5, 2, OR_HAIR); g.px(hx + 4, hy + 5, tone(OR_HAIR, -1))
  end
  -- Braccia: maniche dalla spalla alla tastiera, mani che battono (dl, dr). Con look le mani si fermano in grembo.
  local dl, dr = (o.hands and o.hands[1]) or 0, (o.hands and o.hands[2]) or 0
  if o.look then
    g.line(21, 35, 25, 44, tone(OR_ROBE, 1)); g.line(22, 35, 26, 44, tone(OR_ROBE, 0)); g.rect(25, 44, 3, 2, OR_SKIN)
  else
    g.line(21, 34, 31, 38 + dl, tone(OR_ROBE, 1)); g.line(21, 35, 31, 39 + dl, tone(OR_ROBE, 0)); g.rect(31, 38 + dl, 2, 2, OR_SKIN)
    g.line(24, 35, 34, 39 + dr, tone(OR_ROBE, -1)); g.rect(34, 39 + dr, 2, 2, tone(OR_SKIN, -1))
  end
  -- Ciotola d'ottone con le Note.
  for x = 3, 13 do
    local d = math.abs(x - 8) / 5.5
    local y1 = 59 - math.floor(d * d * 3)
    for y = 55, y1 do g.px(x, y, tone(OR_BRASS, (x < 6 and 1) or (x > 11 and -2) or ((y >= y1) and -1 or 0))) end
  end
  g.rect(3, 55, 11, 1, tone(OR_BRASS, 2))
  local bowl = o.bowl or 3
  local np = { { 5, 53 }, { 8, 52 }, { 11, 53 } }
  for k = 1, bowl do note(g, np[k][1], np[k][2], OR_NOTE) end
  if o.glint then g.fxp(4, 55, "#ffffff"); g.fxp(4, 54, "#fff4d080") end
  for _, p in ipairs(o.puff or {}) do note(g, p[1], p[2], p[3]) end
  for _, d in ipairs(o.drops or {}) do g.fxp(d[1], d[2], "#c02838") end
  for r = 1, (o.rings or 0) do g.ring(46, 24, 8 + r * 5, 5 + r * 3, GLOW .. ((r == 1) and "90" or "50")) end
end

local function organistaAnims()
  local A = {}
  local function anim(name, ms, F) A[#A + 1] = { name = name, ms = ms, frames = F } end
  local PIPE = { 38, 40, 42, 44, 47, 49, 51, 53 }
  local TOPS = { 22, 16, 12, 14, 18, 27, 28, 26 }
  local function puffs(i, n, col, speed)
    local P = {}
    for k = 0, n - 1 do
      local p = ((i + k * 3) % 8) + 1
      local life = (i + k * 5) % 6
      P[#P + 1] = { PIPE[p], TOPS[p] - 3 - life * (speed or 2), col .. ((life >= 4) and "70" or "") }
    end
    return P
  end
  local HANDS = { { 0, -1 }, { -1, 0 }, { 0, 0 }, { -1, -1 }, { 0, -1 }, { -1, 0 }, { 0, 0 }, { 0, -1 } }
  anim("idle", 140, frames(8, function(g, i)
    organista(g, { hands = HANDS[i], head = (i % 4 < 2) and 0 or 1, puff = puffs(i, 1, "#e8e4f0"), glint = (i == 3 or i == 4) })
  end))
  -- ascolta: suona più forte, anelli caldi dalle canne, note dorate; dopo continua piano con un alone.
  anim("react_ascolta", 110, frames(10, function(g, i)
    organista(g, { hands = HANDS[(i - 1) % 8 + 1], head = (i % 2), puff = puffs(i, 3, "#fff0b0", 3), rings = math.min(2, i // 3) })
  end))
  anim("after_ascolta", 160, frames(8, function(g, i)
    organista(g, { hands = HANDS[i], head = (i % 4 < 2) and 0 or 1, puff = puffs(i, 2, "#fff0b0"), rings = (i % 4 < 2) and 1 or 0 })
  end))
  -- ruba: le Note escono dalla ciotola verso di te (in basso a sinistra), lui smette e gira la testa.
  anim("react_ruba", 100, frames(10, function(g, i)
    local look = i >= 6
    organista(g, { hands = look and nil or HANDS[i], look = look, stare = i >= 8, bowl = math.max(0, 3 - (i // 2)), head = look and -1 or 0 })
    for k = 0, 2 do
      local t = i - 1 - k * 2
      if t >= 0 and t <= 5 then note(g, 6 + k * 3 - t * 2, 50 - t * 2 + (t * t) // 3, OR_NOTE .. ((t >= 4) and "70" or "")) end
    end
  end))
  anim("after_ruba", 300, frames(4, function(g, i)
    organista(g, { look = true, stare = (i == 2), bowl = 0, head = -1 + ((i == 3) and 1 or 0) })
  end))
  -- suona: suona con furia insieme a te, gocce rosse dai tasti; dopo i tasti restano macchiati.
  anim("react_suona", 80, frames(12, function(g, i)
    local h = { (i % 2 == 0) and -2 or 0, (i % 2 == 1) and -2 or 0 }
    organista(g, { hands = h, head = i % 2, puff = puffs(i, 4, "#fff0b0", 3), blood = i >= 5, rings = (i >= 8) and 2 or 1,
      drops = (i >= 5) and { { 33, 43 + (i % 4) * 2 }, { 35, 44 + ((i + 2) % 4) * 3 } } or nil })
  end))
  anim("after_suona", 150, frames(8, function(g, i)
    organista(g, { hands = HANDS[i], head = (i % 4 < 2) and 0 or 1, puff = puffs(i, 1, "#e8e4f0"), blood = true })
  end))
  return A
end

-- ─── Specchio nero ──────────────────────────────────────────────────────
-- Specchio alto con cornice dorata ad arco e vetro nero; dentro, il riflesso dell'eroe in ritardo (lo disegna la
-- vista nel rettangolo GLASS). Un cero a sinistra. Coprirlo: cade un drappo; affrontarlo: il vetro va in schegge.
local MR_GOLD, MR_GLASS, MR_CLOTH, MR_WAX = "#c8a050", "#0c0e1c", "#5a2034", "#e8dcc0"
local GLASS = { x = 22, y = 10, w = 21, h = 43 }

-- o: sheen (0..), crack (0..4), shards ({x,y}), empty (vetro sparito), cloth (0..1 quanto è sceso), sway, flame (0..3), burst
local function specchio(g, o)
  -- Piedi e base.
  g.rect(17, 56, 8, 3, tone(MR_GOLD, -1)); g.rect(40, 56, 8, 3, tone(MR_GOLD, -2)); g.rect(17, 56, 8, 1, tone(MR_GOLD, 1))
  g.rect(40, 56, 8, 1, tone(MR_GOLD, 0)); g.rect(19, 59, 3, 1, tone(MR_GOLD, -2)); g.rect(43, 59, 3, 1, tone(MR_GOLD, -2))
  -- Cornice ad arco: rettangolo x 19..45, y 8..56, arco in cima fino a y 2, con una cresta.
  local cx = 32
  local function inside(x, y, inset)
    if x < 19 + inset or x > 45 - inset or y > 56 - inset then return false end
    if y >= 12 then return true end
    local dx = (x - cx) / (13.5 - inset)
    local dy = (y - 12) / (10 - inset)
    return dx * dx + dy * dy <= 1
  end
  for y = 1, 56 do for x = 19, 45 do
    if inside(x, y, 0) and not inside(x, y, 3) then
      local k = (x < 22 and 1) or (x > 42 and -2) or ((y < 6) and 2 or 0)
      if (x + y) % 7 == 0 then k = k + 1 end
      g.px(x, y, tone(MR_GOLD, k))
    end
  end end
  g.sphere(cx, 1, 2, MR_GOLD); g.px(cx - 3, 3, tone(MR_GOLD, 1)); g.px(cx + 3, 3, tone(MR_GOLD, -1))
  for y = 20, 48, 14 do g.px(20, y, tone(MR_GOLD, 2)); g.px(44, y, tone(MR_GOLD, -1)) end
  -- Vetro.
  if not o.empty then
    for y = 4, 53 do for x = 22, 42 do
      if inside(x, y, 3) then
        local col = (y < 20) and "#141830" or MR_GLASS
        local s = o.sheen or 0
        local band = (x + y - s * 3) % 40
        if band >= 0 and band < 2 then col = "#2a2448" elseif band == 2 then col = "#1c1a34" end
        g.px(x, y, col)
      end
    end end
    -- Crepe che partono dal centro.
    local c = o.crack or 0
    local C = { { 32, 30, 25, 18 }, { 32, 30, 40, 22 }, { 32, 30, 27, 46 }, { 32, 30, 41, 42 }, { 25, 18, 23, 12 }, { 41, 42, 42, 51 } }
    for k = 1, math.min(#C, c * 2) do local l = C[k]; g.line(l[1], l[2], l[3], l[4], "#d8c8ff") end
    if c > 0 then g.fxp(32, 30, "#ffffff") end
  else
    for y = 4, 53 do for x = 22, 42 do
      if inside(x, y, 3) then g.px(x, y, (y < 12 or x < 24 or x > 40 or y > 51) and "#3a3048" or "#1a1626") end
    end end
    local J = { { 22, 14, 3 }, { 42, 20, -3 }, { 22, 40, 2 }, { 42, 47, -2 } }
    for _, j in ipairs(J) do g.line(j[1], j[2], j[1] + j[3], j[2] + 3, "#5a5070"); g.line(j[1], j[2] + 3, j[1] + j[3], j[2] + 3, "#5a5070") end
  end
  for _, s in ipairs(o.shards or {}) do g.fxp(s[1], s[2], "#d8c8ff"); g.fxp(s[1] + 1, s[2] + 1, "#8a7ab0") end
  if o.burst then g.ring(32, 30, o.burst * 4, o.burst * 5, "#c4a6ff" .. ((o.burst > 3) and "50" or "a0")) end
  -- Drappo gettato sopra lo specchio: segue l'arco della cornice, si allarga e si posa a terra in basso.
  -- cloth 0..1 = quanto è sceso l'orlo; sway sposta di un pixel la metà bassa.
  local cl = o.cloth or 0
  if cl > 0 then
    local bottom = 1 + math.floor(58 * cl)
    for y = 0, bottom do
      local hw
      if y < 12 then
        local dy = (12 - y) / 11
        hw = math.floor(15 * math.sqrt(math.max(0, 1 - dy * dy)) + 0.5)
      else
        hw = 15 + math.max(0, y - 50) // 2
      end
      local sw = (y > 30) and (o.sway or 0) or 0
      for x = -hw, hw do
        local fold = math.sin((x + 0.5) * 1.15 + y * 0.04)
        local k = (fold > 0.55 and 1) or (fold > -0.2 and 0) or (fold > -0.75 and -1) or -2
        if x <= -hw + 1 then k = k + 1 elseif x >= hw - 1 then k = k - 2 end
        if y >= bottom - 1 then k = k - 1 end
        if y < 3 then k = k + 1 end
        if not (y == bottom and hash(x, y) > 0.55) then g.px(32 + x + sw, y + 1, tone(MR_CLOTH, k)) end
      end
    end
    -- Un bordo dorato sull'orlo quando è giù del tutto.
    if cl >= 1 then for x = -16, 16, 2 do g.px(32 + x, bottom, tone(MR_GOLD, 0)) end end
  end
  -- Cero a sinistra, su un piattino.
  g.rect(5, 58, 8, 2, tone(MR_GOLD, -1)); g.rect(5, 58, 8, 1, tone(MR_GOLD, 1))
  g.rect(7, 46, 4, 12, MR_WAX); g.rect(7, 46, 1, 12, tone(MR_WAX, 1)); g.rect(10, 46, 1, 12, tone(MR_WAX, -1))
  g.px(9, 45, "#2a2020")
  local f = o.flame or 0
  g.fxp(9, 44, "#fff4d0"); g.fxp(9, 43 - (f % 2), "#ffd27a"); g.fxp(8 + ((f == 2) and 1 or 0), 42 - (f % 2), "#ff9a4aa0")
end

local function specchioAnims()
  local A = {}
  local function anim(name, ms, F) A[#A + 1] = { name = name, ms = ms, frames = F } end
  anim("idle", 130, frames(10, function(g, i) specchio(g, { sheen = i * 2, flame = i % 3 }) end))
  -- affronta: si crepa dal centro, scoppia in schegge viola, resta la cornice vuota.
  anim("react_affronta", 90, frames(10, function(g, i)
    if i <= 5 then
      specchio(g, { sheen = i, crack = i - 1, flame = i % 3 })
    else
      local sh = {}
      for k = 1, 14 do
        local a = k * 2.4
        local r = (i - 5) * 4 + (k % 3)
        sh[#sh + 1] = { 32 + math.cos(a) * r, 30 + math.sin(a) * r * 1.2 + (i - 5) * (i - 5) * 0.6 }
      end
      specchio(g, { empty = true, shards = sh, burst = i - 5, flame = i % 3 })
    end
  end))
  anim("after_affronta", 200, frames(4, function(g, i)
    specchio(g, { empty = true, flame = i % 3, shards = { { 26, 57 }, { 35, 58 }, { 40, 57 } } })
  end))
  -- lascia: un drappo cade dall'alto e copre lo specchio; dopo ondeggia appena.
  anim("react_lascia", 80, frames(8, function(g, i)
    local t = i / 7
    specchio(g, { sheen = i, cloth = math.min(1, t * t), sway = (i == 8) and 1 or 0, flame = i % 3 })
  end))
  anim("after_lascia", 260, frames(4, function(g, i)
    specchio(g, { cloth = 1, sway = (i == 2) and 1 or ((i == 4) and -1 or 0), flame = i % 3 })
  end))
  return A
end

-- ─── Animazioni: aiuto comune ───────────────────────────────────────────
local function animset() local A = {} return A, function(name, ms, F) A[#A + 1] = { name = name, ms = ms, frames = F } end end
local STONE = "#6a7088"

-- ─── Fonte torbida ──────────────────────────────────────────────────────
-- Fonte di pietra con l'acqua nera e calda; il vapore disegna righe di pentagramma. Bevi: cala e sbuffa viola.
-- Riempi: una fiala sale luminosa e il vapore ci entra, l'acqua si schiarisce.
-- o: level (0..1), clear (0..1), steam (fase), bright (vapore acceso), vial ({y, a}), puff (0..)
local function fonte(g, o)
  -- Base e fusto.
  g.rect(19, 56, 26, 4, tone(STONE, -1)); g.rect(19, 56, 26, 1, tone(STONE, 1)); g.rect(42, 57, 3, 3, tone(STONE, -2))
  for y = 40, 55 do
    local hw = 5 + ((y > 51) and (y - 51) or 0)
    for x = -hw, hw do g.px(32 + x, y, tone(STONE, (x < -hw + 2 and 1) or (x > hw - 3 and -2) or ((x > 1) and -1 or 0))) end
  end
  for y = 44, 52, 4 do g.rect(28, y, 9, 1, tone(STONE, -2)) end
  -- Vasca: guscio sotto, bordo ellittico sopra.
  for y = 34, 41 do
    local t = (y - 34) / 7
    local hw = math.floor(20 - t * t * 13 + 0.5)
    for x = -hw, hw do g.px(32 + x, y, tone(STONE, (x < -hw + 3 and 1) or (x > hw - 4 and -2) or ((y >= 40) and -1 or 0))) end
  end
  g.ellipse(32, 33, 20, 5, tone(STONE, 1)); g.ellipse(32, 33, 17, 4, tone(STONE, -2))
  -- Acqua: nera e calda, si schiarisce con clear; il livello scende con level.
  local lv = o.level or 1
  local cl = o.clear or 0
  local wcol = mix(hex("#0a0810"), hex("#1f5a74"), cl)
  local ry = math.max(1, math.floor(3.5 * lv + 0.5))
  g.ellipse(32, 34 - math.floor(lv), math.floor(14 + lv * 2), ry, wcol)
  if lv > 0.4 then
    local hl = (cl > 0.5) and "#7fc8e0" or "#5a1a28"
    g.px(25 + (o.steam or 0) % 5, 33, hl); g.px(36 - (o.steam or 0) % 4, 34, hl)
  end
  -- Bolle calde (solo se torbida).
  if cl < 0.5 and lv > 0.4 then
    local s = o.steam or 0
    g.fxp(28 + (s * 3) % 9, 32, "#8a3a48c0"); if s % 3 == 0 then g.fxp(34, 31, "#c05060a0") end
  end
  -- Vapore: cinque righe ondulate come un pentagramma che sale.
  local s = o.steam or 0
  local sa = o.bright and "c0" or ((cl > 0.5) and "30" or "60")
  for k = 0, 4 do
    for x = 20, 44 do
      local y = 26 - k * 3 + math.floor(math.sin((x + s * 2 + k * 5) * 0.35) * 1.2 + 0.5) - (s % 4) // 2
      if (x + k + s) % 7 ~= 0 and y > 2 then g.fxp(x, y, (o.bright and "#e8fff8" or "#c8c0d0") .. sa) end
    end
  end
  if o.vial then
    local vy, va = o.vial[1], o.vial[2] or ""
    g.rect(30, vy, 4, 6, "#bff4ff" .. va, true); g.rect(31, vy - 2, 2, 2, "#e8dcc0" .. va, true); g.fxp(31, vy + 1, "#ffffff")
    g.ring(32, vy + 3, 5, 4, "#9be7ff" .. ((va == "") and "80" or "40"))
  end
  if (o.puff or 0) > 0 then local p = o.puff; g.ellipse(32, 30 - p * 2, 3 + p, 2 + p // 2, "#b05cff" .. ((p > 3) and "40" or "90"), true) end
end

local function fonteAnims()
  local A, anim = animset()
  anim("idle", 150, frames(8, function(g, i) fonte(g, { steam = i }) end))
  anim("react_bevi", 100, frames(10, function(g, i)
    fonte(g, { steam = i, level = 1 - math.min(0.75, i * 0.09), puff = (i >= 6) and (i - 5) or 0 })
  end))
  anim("after_bevi", 200, frames(4, function(g, i) fonte(g, { steam = i, level = 0.25 }) end))
  anim("react_riempi", 100, frames(10, function(g, i)
    fonte(g, { steam = i, bright = i >= 4, clear = math.min(1, i * 0.1), vial = { 30 - i * 2, (i >= 9) and "80" or "" } })
  end))
  anim("after_riempi", 200, frames(4, function(g, i) fonte(g, { steam = i, clear = 1 }) end))
  return A
end

-- ─── Spartito proibito ──────────────────────────────────────────────────
-- Leggio di ferro inclinato, catene che pendono a terra; sul foglio le note camminano. Leggi: le note si staccano
-- e vorticano viola, la pagina resta bianca. Brucia: fiamma, la pagina si accartoccia, resta cenere.
local IRON, PAPER = "#4a4e60", "#e8dcc0"
-- o: t (fase delle note), notes (true/false), swirl (0..), fire (0..), ash, blank, wisps
local function spartito(g, o)
  -- Piedi a croce e fusto.
  g.rect(22, 57, 21, 2, tone(IRON, -1)); g.rect(22, 57, 21, 1, tone(IRON, 1)); g.rect(21, 58, 2, 2, tone(IRON, -2)); g.rect(42, 58, 2, 2, tone(IRON, -2))
  g.rect(31, 30, 3, 27, tone(IRON, 0)); g.rect(31, 30, 1, 27, tone(IRON, 1)); g.rect(33, 30, 1, 27, tone(IRON, -2))
  g.rect(29, 42, 7, 2, tone(IRON, -1))
  -- Piano inclinato (più alto dietro).
  for x = 17, 47 do
    local top = 22 + math.floor((x - 17) * 0.1)
    for y = top, top + 9 do g.px(x, y, tone(IRON, (y == top) and 1 or ((y >= top + 8) and -2 or -1))) end
  end
  -- Foglio.
  local ash = o.ash
  if not ash then
    local fire = o.fire or 0
    local w = 26 - math.floor(fire * 2.2)
    for x = 0, w - 1 do
      for y = 0, 7 do
        local px_, py_ = 19 + x + math.floor(fire * 1.1), 21 + y + math.floor((19 + x) * 0.1)
        local col = PAPER
        if fire > 0 and (x < 2 or x > w - 3 or y > 6 - fire // 3) then col = "#3a2418" end
        g.px(px_, py_, (y == 0) and tone(col, 1) or col)
      end
    end
    -- Pentagramma e note che camminano.
    if not o.blank and fire < 4 then
      for k = 0, 2 do for x = 21, 43 do g.px(x, 22 + k * 2 + math.floor(x * 0.1), "#b8ac98") end end
      if o.notes ~= false then
        local t = o.t or 0
        for k = 0, 6 do
          local x = 21 + ((k * 4 + t * (1 + k % 2)) % 22)
          local y = 22 + ((k * 3 + t) % 4) + math.floor(x * 0.1)
          g.px(x, y, "#1a1018"); g.px(x + 1, y, "#1a1018"); g.px(x + 1, y - 1, "#3a2040")
        end
      end
    end
  else
    for x = 20, 44 do g.px(x, 28 + math.floor(x * 0.1), (x % 3 == 0) and "#5a5058" or "#2a2428") end
    g.px(26, 27 + 2, "#ff7a30"); g.px(37, 28 + 3, "#ffb050")
  end
  -- Catene ai due angoli, fino a terra.
  for _, cx in ipairs({ 18, 46 }) do
    for y = 31, 57 do
      local sway = math.floor(math.sin(y * 0.3) * 0.6 + 0.5)
      g.px(cx + sway, y, ((y % 3) == 0) and tone(IRON, 1) or tone(IRON, -1))
    end
    g.rect(cx - 1, 57, 3, 2, tone(IRON, -1))
  end
  -- Note che vorticano (leggi).
  local sw = o.swirl or 0
  for k = 0, 7 do
    if sw > 0 then
      local a = k * 0.8 + sw * 0.7
      local r = 4 + sw * 2.4
      local x, y = 32 + math.cos(a) * r, 22 - sw * 1.5 + math.sin(a) * r * 0.6
      note(g, x, y, "#c4a6ff" .. ((sw > 7) and "70" or ""))
    end
  end
  if (o.flash or 0) > 0 then g.ellipse(32, 24, 12, 5, "#e8d8ff" .. ((o.flash > 1) and "50" or "a0"), true) end
  for k = 1, (o.wisps or 0) do g.fxp(24 + k * 5, 16 - ((o.t or 0) + k * 2) % 8, "#b05cff80") end
  -- Fiamma.
  local f = o.fire or 0
  if f > 0 then
    for k = 0, math.min(f, 6) do
      local x = 22 + k * 3 + ((k + (o.t or 0)) % 2)
      local h = 2 + ((k * 7 + f) % 4) + math.min(f, 4)
      for y = 0, h do g.fxp(x, 24 - y + math.floor(x * 0.1), (y < h // 3) and "#fff0b0" or ((y < h * 2 // 3) and "#ffb040" or "#ff5a30c0")) end
    end
    for k = 0, 2 do g.fxp(26 + k * 6, 14 - ((o.t or 0) * 2 + k * 3) % 10, "#ffb050") end
  end
end

local function spartitoAnims()
  local A, anim = animset()
  anim("idle", 140, frames(8, function(g, i) spartito(g, { t = i }) end))
  anim("react_leggi", 90, frames(12, function(g, i)
    spartito(g, { t = i, notes = i < 3, blank = i >= 3, swirl = (i >= 2) and (i - 1) or 0, flash = (i == 11) and 2 or ((i == 10) and 1 or 0) })
  end))
  anim("after_leggi", 180, frames(6, function(g, i) spartito(g, { t = i, blank = true, wisps = 3 }) end))
  anim("react_brucia", 90, frames(12, function(g, i)
    if i <= 10 then spartito(g, { t = i, fire = i }) else spartito(g, { t = i, ash = true }) end
  end))
  anim("after_brucia", 220, frames(4, function(g, i) spartito(g, { t = i, ash = true }) end))
  return A
end

-- ─── Coro dei muti ──────────────────────────────────────────────────────
-- Tre cantori grigi con la bocca cucita aprono la bocca senza suono; quello in mezzo tende la mano.
-- Dona: la mano si chiude con un filo rosso di luce, si inchinano, le cuciture brillano d'oro. Ascolta: anelli muti.
local MU_ROBE, MU_SKIN = "#5a5c6e", "#b8b4b0"
-- o: t, bow (0..3), hand ("open"|"closed"|nil), thread (0..1), gold (cuciture dorate), rings (0..)
local function coro(g, o)
  local t = o.t or 0
  local X = { 15, 32, 49 }
  for k = 1, 3 do
    local x = X[k]
    local tall = (k == 2) and 0 or 3
    local sway = ((t + k) % 4 < 2) and 0 or 1
    local bow = o.bow or 0
    local hy = 17 + tall + bow + ((k == 2) and 0 or sway)
    g.gown(x, hy + 5, 59, 9, 15, (k == 2) and MU_ROBE or tone(MU_ROBE, -1))
    g.rect(x - 4, hy + 5, 9, 2, "#d8d8d8"); for j = -4, 4, 2 do g.px(x + j, hy + 6, "#a8a8b0") end
    g.sphere(x, hy, 4, MU_SKIN, 5)
    g.rect(x - 4, hy - 4, 9, 2, tone(MU_ROBE, -2)) -- cappuccio basso
    g.rect(x - 2, hy - 1, 2, 1, "#2a2830"); g.rect(x + 1, hy - 1, 2, 1, "#2a2830")
    -- Bocca cucita che si tende (canta senza suono).
    local open = ((t + k * 2) % 4 < 2) and 1 or 0
    local sc = o.gold and "#ffd27a" or "#4a3a3a"
    g.rect(x - 1, hy + 2, 3, 1 + open, "#2a1a1e")
    g.px(x - 1, hy + 2, sc); g.px(x + 1, hy + 2 + open, sc); g.px(x, hy + 2 + (open == 1 and 0 or 0), sc)
    if o.gold then g.fxp(x, hy + 2, "#fff0b0") end
  end
  -- La mano del cantore in mezzo, tesa verso di te.
  local hy = 17 + (o.bow or 0)
  if o.hand then
    g.line(35, hy + 9, 41, hy + 17, tone(MU_ROBE, 0)); g.line(36, hy + 9, 42, hy + 17, tone(MU_ROBE, -1))
    if o.hand == "open" then g.rect(41, hy + 17, 4, 2, MU_SKIN); g.px(45, hy + 17, MU_SKIN); g.px(42, hy + 19, tone(MU_SKIN, -1))
    else g.rect(41, hy + 17, 3, 3, tone(MU_SKIN, -1)) end
  end
  local th = o.thread or 0
  if th > 0 then
    local n = math.floor(14 * th)
    for k = 0, n do g.fxp(43 + k, hy + 19 + k * 0.9, "#ff3a4a" .. ((k % 2 == 0) and "" or "a0")) end
  end
  for r = 1, (o.rings or 0) do g.ring(32, 20, 8 + r * 5 + (t % 2), 4 + r * 3, "#9be7ff" .. ((r == 1) and "70" or "38")) end
end

local function coroAnims()
  local A, anim = animset()
  anim("idle", 160, frames(8, function(g, i) coro(g, { t = i, hand = "open" }) end))
  anim("react_dona", 100, frames(12, function(g, i)
    coro(g, { t = i, hand = (i <= 3) and "open" or "closed", thread = (i >= 2 and i <= 8) and math.min(1, (i - 1) / 4) or 0,
      bow = (i >= 7) and math.min(3, i - 6) or 0, gold = i >= 9 })
  end))
  anim("after_dona", 200, frames(6, function(g, i) coro(g, { t = i, gold = true }) end))
  anim("react_ascolta", 130, frames(8, function(g, i) coro(g, { t = i, hand = (i < 3) and "open" or nil, rings = math.min(3, i // 2) }) end))
  anim("after_ascolta", 220, frames(6, function(g, i) coro(g, { t = i, rings = (i % 3 == 0) and 1 or 0 }) end))
  return A
end

-- ─── Scommessa ──────────────────────────────────────────────────────────
-- Un giocatore senza volto seduto per terra, il bicchiere dei dadi in mano, una pila di monete. Punta: scuote e
-- sbatte il bicchiere, i dadi rotolano. Vinto: oro che schizza, ride a scatti. Perso: alza le spalle, le monete svaniscono.
local GB_CLOAK, GB_FACE, GB_CUP, GOLD = "#3a2a3a", "#d8d0c4", "#6a3a22", "#ffcf5c"
-- o: t, cup ({dx, dy}), dice ({{x,y},...}), coins (0..5), shrug, laugh, burst (0..)
local function scommessa(g, o)
  local t = o.t or 0
  local sh = o.shrug and -2 or 0
  local lj = (o.laugh and (t % 2 == 0)) and -1 or 0
  -- Corpo seduto a gambe incrociate.
  g.rect(18, 52, 26, 6, tone(GB_CLOAK, -1)); g.rect(18, 52, 26, 1, tone(GB_CLOAK, 0)); g.rect(16, 56, 30, 3, tone(GB_CLOAK, -2))
  g.gown(31, 32 + lj, 53, 10, 20, GB_CLOAK)
  g.sphere(22, 34 + sh + lj, 3, GB_CLOAK); g.sphere(40, 34 + sh + lj, 3, tone(GB_CLOAK, -1))
  -- Cappuccio e viso liscio senza tratti.
  local hy = 24 + lj
  g.sphere(31, hy, 6, GB_CLOAK, 6)
  g.ellipse(31, hy + 1, 3, 4, GB_FACE); g.px(29, hy - 1, tone(GB_FACE, 1)); g.px(33, hy + 3, tone(GB_FACE, -1))
  -- Braccio e bicchiere.
  local cdx, cdy = (o.cup and o.cup[1]) or 0, (o.cup and o.cup[2]) or 0
  g.line(36, 36 + lj, 42 + cdx, 44 + cdy, tone(GB_CLOAK, 0)); g.line(37, 36 + lj, 43 + cdx, 44 + cdy, tone(GB_CLOAK, -1))
  local cx, cy = 43 + cdx, 44 + cdy
  for y = 0, 6 do for x = -2 - y // 3, 2 + y // 3 do g.px(cx + x, cy + y, tone(GB_CUP, (x < 0 and 1) or (x > 1 and -2) or 0)) end end
  g.rect(cx - 4, cy + 6, 9, 1, tone(GB_CUP, -2))
  -- Dadi.
  for _, d in ipairs(o.dice or { { 50, 56 }, { 54, 57 } }) do
    g.rect(d[1], d[2], 3, 3, "#f4f0e8"); g.px(d[1] + 1, d[2] + 1, "#1a1018"); g.px(d[1] + 2, d[2] + 2, tone("#f4f0e8", -2))
  end
  -- Monete a pila.
  for k = 1, (o.coins or 4) do g.rect(10, 58 - k * 2, 6, 2, (k % 2 == 0) and GOLD or tone(GOLD, -1)); g.px(10, 58 - k * 2, tone(GOLD, 1)) end
  local b = o.burst or 0
  if b > 0 then
    for k = 0, 9 do
      local a = k * 0.63
      local r = 4 + b * 3
      g.fxp(13 + math.cos(a) * r, 50 - b * 2 + math.sin(a) * r * 0.7 + b * b * 0.3, (k % 2 == 0) and GOLD or "#fff0b0")
    end
  end
  if o.laugh then g.fxp(37, 18 - (t % 3), "#d8d0c4a0"); g.fxp(40, 16 - (t % 2), "#d8d0c480") end
end

local function scommessaAnims()
  local A, anim = animset()
  anim("idle", 140, frames(8, function(g, i) scommessa(g, { t = i, cup = { 0, (i % 4 == 0) and 1 or ((i % 4 == 3) and -1 or 0) } }) end))
  anim("react_punta", 80, frames(10, function(g, i)
    local up = (i <= 6)
    local cup = up and { (i % 2 == 0) and 1 or -1, -8 } or { 0, 1 }
    local dice = up and {} or { { 47 + (i - 7) * 3, 56 }, { 50 + (i - 7) * 2, 57 - ((i == 8) and 1 or 0) } }
    scommessa(g, { t = i, cup = cup, dice = dice })
  end))
  anim("after_punta_vinto", 110, frames(8, function(g, i) scommessa(g, { t = i, laugh = true, burst = (i <= 5) and i or 0, coins = 5 }) end))
  -- Perso: la pila è vuota per sempre (l'animazione gira), alza le spalle una volta per giro.
  anim("after_punta_perso", 180, frames(6, function(g, i) scommessa(g, { t = i, shrug = i == 2 or i == 3, coins = 0 }) end))
  return A
end

-- ─── Mercante d'ombre ───────────────────────────────────────────────────
-- Incappucciato nero su un tappeto, occhi accesi, oggetti sospesi neri bordati di bianco. Non ha ombra (la vista
-- non gliela disegna: "noshadow"). Scambia/vendi: lo scambio, poi un inchino e si sfa in fumo; resta il tappeto.
local MC_CLOAK, RUG = "#16121e", "#5a2030"
-- o: t, bow (0..2), fade (0..4 fumo), gone, items (n oggetti sospesi), fly ({x,y,kind}), thread (0..1)
local function item_shape(g, kind, x, y)
  local pts
  if kind == 1 then pts = { { 0, 0 }, { 1, 0 }, { 2, 0 }, { 0, 1 }, { 2, 1 }, { 0, 2 }, { 1, 2 }, { 2, 2 } }        -- anello
  elseif kind == 2 then pts = { { 1, 0 }, { 1, 1 }, { 0, 2 }, { 1, 2 }, { 2, 2 }, { 0, 3 }, { 1, 3 }, { 2, 3 } } -- fiala
  else pts = { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, 2 }, { 1, 3 }, { 2, 3 } } end                         -- chiave
  -- Prima il bordo bianco, poi il nero sopra: oggetti che non riflettono la luce, solo il contorno.
  for _, p in ipairs(pts) do
    for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do g.px(x + p[1] + d[1], y + p[2] + d[2], "#e8e4f0") end
  end
  for _, p in ipairs(pts) do g.px(x + p[1], y + p[2], "#05040a") end
end

local function mercante(g, o)
  local t = o.t or 0
  -- Tappeto con bordo e motivo.
  for x = 6, 57 do for y = 53, 59 do
    local edge = (y == 53 or y == 59 or x <= 7 or x >= 56)
    local pat = ((x + y) % 6 == 0) or ((x - y) % 6 == 0)
    g.px(x, y, edge and "#c8a050" or (pat and tone(RUG, 1) or tone(RUG, (y > 56) and -1 or 0)))
  end end
  for x = 6, 57, 3 do g.px(x, 60, "#c8a050") end
  if o.gone then
    if (o.fade or 0) > 0 then g.ellipse(26, 40 - o.fade * 3, 5 + o.fade, 3 + o.fade, "#3a3448" .. ((o.fade > 2) and "40" or "80"), true) end
    return
  end
  local fade = o.fade or 0
  local bow = o.bow or 0
  if fade < 3 then
    g.gown(24, 27 + bow, 53, 10, 22, MC_CLOAK)
    -- Cappuccio: nero pieno (niente luce sferica), solo un filo viola sul bordo.
    local hx, hy = 24 + bow, 21 + bow * 2
    g.ellipse(hx, hy, 6, 6, "#0c0a12")
    for a = 0, 11 do
      local an = math.pi * (0.9 + a * 0.1)
      g.px(math.floor(hx + math.cos(an) * 6 + 0.5), math.floor(hy + math.sin(an) * 6 + 0.5), "#3a2c52")
    end
    g.rect(21 + bow, 20 + bow * 2, 6, 4, "#05040a")
    if fade < 2 then g.fxp(22 + bow, 21 + bow * 2, "#c4a6ff"); g.fxp(25 + bow, 21 + bow * 2, "#c4a6ff") end
    -- Mano tesa.
    g.line(29, 31 + bow, 35, 37 + bow, tone(MC_CLOAK, 1)); g.rect(35, 37 + bow, 2, 2, "#8a8098")
  end
  if fade > 0 then
    for k = 0, 6 do g.ellipse(24 + (k % 3) * 3 - 3, 44 - k * 4 - fade * 2, 3 + fade // 2, 2, "#3a3448" .. ((fade > 2) and "50" or "90"), true) end
  end
  -- Oggetti sospesi a destra, che dondolano.
  local n = o.items or 3
  local P = { { 42, 26 }, { 50, 32 }, { 44, 40 } }
  for k = 1, n do
    if fade < 2 then item_shape(g, k, P[k][1], P[k][2] + (((t + k) % 4 < 2) and 0 or 1)) end
  end
  if o.fly then item_shape(g, o.fly[3], o.fly[1], o.fly[2]) end
  local th = o.thread or 0
  if th > 0 then for k = 0, math.floor(16 * th) do g.fxp(36 + k * 1.2, 39 + k, "#fff0b0" .. ((k % 2 == 0) and "" or "a0")) end end
end

local function mercanteAnims()
  local A, anim = animset()
  anim("idle", 160, frames(8, function(g, i) mercante(g, { t = i }) end))
  local function farewell(g, i, base)  -- inchino e fumo, dopo lo scambio
    local k = i - base
    mercante(g, { t = i, items = 2, bow = math.min(2, k), fade = (k >= 2) and (k - 1) or 0 })
  end
  anim("react_scambia", 100, frames(14, function(g, i)
    if i <= 4 then mercante(g, { t = i, items = 3, fly = { 58 - i * 5, 58 - i * 5, 2 } })     -- il tuo oggetto arriva
    elseif i <= 8 then mercante(g, { t = i, items = 2, fly = { 44 + (i - 4) * 4, 40 + (i - 4) * 5, 3 } }) -- il suo parte
    else farewell(g, i, 8) end
  end))
  anim("after_scambia", 300, frames(2, function(g, i) mercante(g, { t = i, gone = true, fade = (i == 1) and 1 or 0 }) end))
  anim("react_vendi", 100, frames(14, function(g, i)
    if i <= 7 then mercante(g, { t = i, thread = math.min(1, i / 4) }) else farewell(g, i, 7) end
  end))
  anim("after_vendi", 300, frames(2, function(g, i) mercante(g, { t = i, gone = true, fade = (i == 1) and 1 or 0 }) end))
  return A
end

-- ─── Pozzo dei desideri ─────────────────────────────────────────────────
-- Pozzo di pietra con un'incastellatura di legno, una campanella e la corda; dal fondo onde leggere.
-- Note: monete in arco giù, la campanella suona. Reliquia: un tonfo e una colonna di luce dal fondo.
local WOOD = "#6a4a32"
-- o: t, bell (oscillazione), rings (0..), coins ({{x,y}}), beam (0..), glow
local function pozzo(g, o)
  local t = o.t or 0
  -- Montanti e trave.
  g.rect(12, 10, 3, 34, tone(WOOD, 0)); g.rect(12, 10, 1, 34, tone(WOOD, 1)); g.rect(49, 10, 3, 34, tone(WOOD, -1)); g.rect(51, 10, 1, 34, tone(WOOD, -2))
  g.rect(9, 8, 46, 3, tone(WOOD, 0)); g.rect(9, 8, 46, 1, tone(WOOD, 1)); g.rect(9, 10, 46, 1, tone(WOOD, -2))
  -- Campanella e corda.
  local b = o.bell or 0
  g.rect(32, 11, 1, 3, "#3a2a20")
  for y = 0, 4 do for x = -1 - y // 2, 1 + y // 2 do g.px(32 + x + b, 14 + y, tone("#c8a050", (x < 0 and 1) or (x > 0 and -1) or 0)) end end
  g.px(32 + b * 2, 19, "#8a6a30")
  g.line(38, 11, 38, 30, "#a08a60")
  -- Pozzo: muro cilindrico e bordo.
  for y = 36, 57 do
    for x = -16, 16 do
      local u = (x + 16) / 32
      local k = (u < 0.15 and 1) or (u < 0.55 and 0) or (u < 0.85 and -1) or -2
      if (y % 5 == 0) or ((x + (y // 5) * 4) % 8 == 0) then k = k - 1 end
      g.px(32 + x, y, tone(STONE, k))
    end
  end
  g.rect(16, 57, 33, 2, tone(STONE, -2))
  g.ellipse(32, 35, 16, 5, tone(STONE, 1)); g.ellipse(32, 35, 13, 3, "#06080e")
  local gl = o.glow and "#9be7ff60" or "#6fd6ff30"
  g.ellipse(32, 35, 4 + (t % 2), 1, gl, true)
  if (t % 4) == 0 then g.fxp(29, 35, "#ffffff") end
  for r = 1, (o.rings or 0) do g.ring(32, 35, 4 + r * 4, 1 + r, "#9be7ff" .. ((r == 1) and "90" or "50")) end
  for _, c in ipairs(o.coins or {}) do g.rect(c[1], c[2], 2, 2, GOLD, true) end
  local bm = o.beam or 0
  if bm > 0 then
    for y = 0, 34 do
      local hw = math.max(1, 6 - math.abs(y - 18) // 6)
      for x = -hw, hw do g.fxp(32 + x, 34 - y, "#fff4d0" .. ((math.abs(x) >= hw - 1) and "40" or ((bm > 3) and "70" or "b0"))) end
    end
  end
end

local function pozzoAnims()
  local A, anim = animset()
  anim("idle", 160, frames(8, function(g, i) pozzo(g, { t = i, rings = (i % 4 == 0) and 1 or 0 }) end))
  anim("react_note", 90, frames(10, function(g, i)
    local coins = {}
    for k = 0, 2 do
      local s = i - k * 2
      if s >= 0 and s <= 4 then coins[#coins + 1] = { 58 - s * 6, 52 - s * 5 + s * s } end
    end
    pozzo(g, { t = i, coins = coins, bell = (i >= 5) and ((i % 2 == 0) and 1 or -1) or 0, rings = (i >= 5) and math.min(3, i - 4) or 0 })
  end))
  anim("after_note", 200, frames(6, function(g, i) pozzo(g, { t = i, glow = true, rings = (i % 3 == 0) and 1 or 0 }) end))
  anim("react_reliquia", 90, frames(12, function(g, i)
    pozzo(g, { t = i, coins = (i <= 3) and { { 52 - i * 6, 46 - i * 3 } } or {}, rings = (i >= 4 and i <= 7) and (i - 3) or 0,
      beam = (i >= 6) and (i - 5) or 0, bell = (i >= 6) and ((i % 2 == 0) and 1 or -1) or 0 })
  end))
  anim("after_reliquia", 200, frames(6, function(g, i) pozzo(g, { t = i, glow = true, beam = (i % 3 == 0) and 4 or 0 }) end))
  return A
end

-- ─── Cantore ferito ─────────────────────────────────────────────────────
-- Un cantore della Voce Sommersa accasciato contro una colonna, stringe lo spartito, respira appena.
-- Aiuta: fasciato, si tira su e canta. Finisci: si ferma e si spegne, lo spartito sparisce. Lascia: chiude gli occhi.
local VS_ROBE, VS_SKIN = "#2a4a6a", "#c8b8a8"
-- o: t, breath (0..1), up (seduto dritto), sing, bandage, dead, score (true), eyes ("open"|"closed"), notes
local function cantore(g, o)
  local t = o.t or 0
  -- Colonna dietro, a destra.
  for y = 2, 58 do for x = 38, 50 do
    local u = (x - 38) / 12
    local k = (u < 0.2 and 1) or (u < 0.6 and 0) or (u < 0.85 and -1) or -2
    if y % 9 == 0 then k = k - 1 end
    g.px(x, y, tone(STONE, k))
  end end
  g.rect(36, 56, 17, 3, tone(STONE, -1)); g.rect(36, 2, 17, 3, tone(STONE, 0))
  local robe = o.dead and "#4a5058" or VS_ROBE
  local skin = o.dead and "#a8a8a8" or VS_SKIN
  local up = o.up and -4 or 0
  local br = o.breath or 0
  -- Gambe distese a sinistra.
  g.rect(12, 53, 22, 4, tone(robe, -1)); g.rect(12, 53, 22, 1, tone(robe, 0)); g.rect(9, 54, 4, 3, "#2a2028")
  -- Busto appoggiato alla colonna.
  g.gown(32, 38 + up, 55, 9 + br, 12, robe)
  -- La ferita: macchia sul fianco e una pozza per terra (si riducono quando è fasciato).
  local blood = o.dead and "#4a1a20" or "#8a1a26"
  if o.bandage then
    g.rect(35, 48 + up, 2, 3, blood)
  else
    g.rect(34, 46 + up, 4, 6, blood); g.px(33, 49 + up, blood); g.px(36, 52 + up, blood); g.px(35, 46 + up, "#b02a36")
    g.ellipse(37, 57, 4, 1, "#5a1018"); g.px(35, 57, "#7a1a24")
  end
  local hx, hy = 31 + ((o.up and 0) or -1), 31 + up + ((o.up and 0) or 2)
  g.sphere(hx, hy, 5, skin, 5)
  g.rect(hx - 4, hy - 5, 9, 3, o.dead and "#5a5a60" or "#1a2a3a")
  if o.bandage then g.rect(hx - 5, hy - 2, 11, 2, "#f0ece0"); g.px(hx + 5, hy - 1, "#c03040") end
  if o.eyes == "closed" or o.dead then
    g.rect(hx - 3, hy, 2, 1, tone(skin, -2)); g.rect(hx + 1, hy, 2, 1, tone(skin, -2))
  else
    g.rect(hx - 3, hy - 1, 2, 2, "#1a2028"); g.rect(hx + 1, hy - 1, 2, 2, "#1a2028")
  end
  if o.sing then g.rect(hx - 1, hy + 2, 3, 2, "#2a1418") else g.rect(hx - 1, hy + 3, 3, 1, tone(skin, -2)) end
  -- Spartito stretto al petto.
  if o.score ~= false then
    local sa = (type(o.score) == "string") and o.score or ""
    g.rect(26, 42 + up, 8, 9, "#e8dcc0" .. sa, sa ~= ""); g.rect(27, 44 + up, 6, 1, "#a89c88" .. sa, sa ~= ""); g.rect(27, 47 + up, 6, 1, "#a89c88" .. sa, sa ~= "")
    g.rect(25, 45 + up, 3, 3, skin); g.rect(33, 46 + up, 2, 3, tone(skin, -1))
  end
  if not o.dead and not o.up then g.fxp(hx - 6, hy + 4 - (t % 3), "#ffffff" .. ((br > 0.5) and "60" or "30")) end
  for _, n in ipairs(o.notes or {}) do note(g, n[1], n[2], "#9be7ff" .. (n[3] or "")) end
end

local function cantoreAnims()
  local A, anim = animset()
  anim("idle", 220, frames(6, function(g, i) cantore(g, { t = i, breath = (i <= 3) and 1 or 0, eyes = (i == 5) and "closed" or "open" }) end))
  anim("react_aiuta", 110, frames(10, function(g, i)
    cantore(g, { t = i, bandage = i >= 3, up = i >= 6, sing = i >= 8, breath = 1,
      notes = (i >= 8) and { { 20, 28 - (i - 8) * 3 } } or {} })
  end))
  anim("after_aiuta", 160, frames(8, function(g, i)
    cantore(g, { t = i, bandage = true, up = true, sing = (i % 4) < 2, breath = 1,
      notes = { { 20 - (i % 4), 26 - (i * 2) % 12, (i % 4 == 3) and "70" or "" } } })
  end))
  anim("react_finisci", 120, frames(10, function(g, i)
    cantore(g, { t = i, dead = i >= 5, eyes = (i >= 3) and "closed" or "open", breath = (i <= 2) and 1 or 0,
      score = (i <= 3) and true or ((i <= 6) and "80" or false) })
  end))
  anim("after_finisci", 400, frames(2, function(g, i) cantore(g, { t = i, dead = true, score = false }) end))
  anim("react_lascia", 140, frames(6, function(g, i) cantore(g, { t = i, eyes = (i >= 3) and "closed" or "open", breath = (i % 3 == 0) and 1 or 0 }) end))
  anim("after_lascia", 300, frames(4, function(g, i) cantore(g, { t = i, eyes = "closed", breath = (i <= 2) and 1 or 0 }) end))
  return A
end

-- ─── Metronomo infranto ─────────────────────────────────────────────────
-- Un grande metronomo d'ottone a pezzi: la base spaccata, i pezzi del corpo per terra, il pendolo che oscilla
-- fuori tempo con scintille. Ripara: i pezzi tornano, in piedi, oscilla a tempo con una luce. Pezzi: spariscono,
-- resta la base e il pendolo si ferma.
local BRASS, MT_WOOD = "#c8a050", "#5a3a28"
-- o: whole (0..1 quanto è rimesso insieme), ang (inclinazione pendolo, -1..1), spark, pieces (true), lit
local function metronomo(g, o)
  local wh = o.whole or 0.42   -- rotto: resta in piedi la metà bassa del corpo, spaccata in cima
  -- Base.
  g.rect(16, 52, 32, 7, tone(MT_WOOD, 0)); g.rect(16, 52, 32, 1, tone(MT_WOOD, 1)); g.rect(16, 58, 32, 1, tone(MT_WOOD, -2))
  g.rect(18, 54, 28, 1, tone(BRASS, -1))
  if wh < 1 then g.line(30, 52, 33, 58, tone(MT_WOOD, -3)) end
  -- Corpo a piramide (rimesso insieme dal basso verso l'alto).
  local top = 52 - math.floor(42 * wh)
  for y = top, 51 do
    local t_ = (y - 10) / 42
    local hw = math.floor(5 + t_ * 11 + 0.5)
    for x = -hw, hw do
      if not (wh < 1 and y < top + 4 and hash(x, 7) * 4 > (y - top)) then
        local k = (x < -hw + 2 and 1) or (x > hw - 3 and -2) or ((x > 2) and -1 or 0)
        local col = (math.abs(x) < hw - 3 and y > 18 and y < 48) and tone(MT_WOOD, k - 1) or tone(BRASS, k)
        g.px(32 + x, y, col)
      end
    end
  end
  if wh >= 1 then g.sphere(32, 9, 2, BRASS) end
  -- Pezzi per terra.
  if o.pieces ~= false and wh < 1 then
    local a = o.pieceA or ""
    local P = { { 6, 55, 7, 3 }, { 48, 56, 6, 3 }, { 10, 50, 4, 2 }, { 52, 51, 5, 2 } }
    for k, p in ipairs(P) do
      local fly = (1 - wh)
      local fly = math.min(1, (1 - wh) / 0.58)
      local px_, py_ = math.floor(32 + (p[1] - 32) * fly), math.floor(30 + (p[2] - 30) * fly)
      if a ~= "" then g.rect(px_, py_, p[3], p[4], BRASS .. a, true)
      else g.rect(px_, py_, p[3], p[4], tone(BRASS, (k % 2 == 0) and -1 or 0)); g.px(px_, py_, tone(BRASS, 1)) end
    end
    if wh < 0.5 then g.sphere(10, 55, 2, BRASS) end
  end
  -- Pendolo dal perno in basso.
  local ang = (o.ang or 0) * 0.6
  local px0, py0 = 32, 48
  local len = (wh >= 1) and 34 or 26
  local ex, ey = px0 + math.sin(ang) * len, py0 - math.cos(ang) * len
  g.line(px0, py0, ex, ey, "#d8d8e0")
  local wy = 0.45
  local wx_, wy_ = px0 + math.sin(ang) * len * (1 - wy), py0 - math.cos(ang) * len * (1 - wy)
  g.rect(wx_ - 2, wy_ - 1, 5, 3, tone(BRASS, 1))
  if o.lit then g.ring(wx_, wy_, 4, 3, "#fff0b0a0") end
  if o.spark then g.fxp(px0 + 1, py0 - 1, "#fff0b0"); g.fxp(px0 - 2, py0 - 3, "#ffb050"); g.fxp(px0 + 3, py0 - 4, "#ffffff") end
end

local function metronomoAnims()
  local A, anim = animset()
  -- Fuori tempo: angoli irregolari.
  local OFF = { -1, -0.4, 0.9, 1, 0.2, -0.8, -0.6, 0.5, 0.7, -0.2 }
  anim("idle", 110, frames(10, function(g, i) metronomo(g, { ang = OFF[i], spark = (i == 3 or i == 6) }) end))
  local STEADY = { -1, -0.7, 0, 0.7, 1, 0.7, 0, -0.7 }
  anim("react_ripara", 90, frames(12, function(g, i)
    metronomo(g, { whole = math.min(1, 0.42 + i * 0.0725), ang = (i <= 8) and OFF[(i - 1) % 10 + 1] or STEADY[(i - 9) % 8 + 1], spark = i <= 8 and i % 2 == 0, lit = i >= 9 })
  end))
  anim("after_ripara", 110, frames(8, function(g, i) metronomo(g, { whole = 1, ang = STEADY[i], lit = (i == 1 or i == 5) }) end))
  anim("react_pezzi", 100, frames(8, function(g, i)
    metronomo(g, { ang = OFF[i] * math.max(0, 1 - i / 7), pieceA = (i >= 3) and ((i >= 6) and "40" or "90") or "", pieces = i < 8 })
  end))
  anim("after_pezzi", 400, frames(2, function(g, i) metronomo(g, { pieces = false, ang = 0 }) end))
  return A
end

-- ─── Uscita ─────────────────────────────────────────────────────────────

local function export(id, A, extra)
  local cols = 0
  for _, a in ipairs(A) do cols = math.max(cols, #a.frames) end
  local sheet = Image(W * cols, H * #A, ColorMode.RGB)
  local index = { w = W, h = H, foot = FOOT, anims = {} }
  for k, v in pairs(extra or {}) do index[k] = v end
  for r, a in ipairs(A) do
    for i, img in ipairs(a.frames) do sheet:drawImage(img, Point((i - 1) * W, (r - 1) * H)) end
    index.anims[a.name] = { row = r - 1, n = #a.frames, ms = a.ms }
  end
  sheet:saveAs(ROOT .. "godot/assets/anim/event2_" .. id .. ".png")
  local f = io.open(ROOT .. "godot/assets/anim/event2_" .. id .. ".json", "w")
  f:write(json.encode(index))
  f:close()
  return #A
end

local out = {}
out[#out + 1] = "organista_cieco " .. export("organista_cieco", organistaAnims())
out[#out + 1] = "specchio_nero " .. export("specchio_nero", specchioAnims(), { glass = GLASS })
out[#out + 1] = "fonte_torbida " .. export("fonte_torbida", fonteAnims())
out[#out + 1] = "spartito_proibito " .. export("spartito_proibito", spartitoAnims())
out[#out + 1] = "coro_dei_muti " .. export("coro_dei_muti", coroAnims())
out[#out + 1] = "scommessa " .. export("scommessa", scommessaAnims())
out[#out + 1] = "mercante_d_ombre " .. export("mercante_d_ombre", mercanteAnims(), { noshadow = true })
out[#out + 1] = "pozzo_dei_desideri " .. export("pozzo_dei_desideri", pozzoAnims())
out[#out + 1] = "cantore_ferito " .. export("cantore_ferito", cantoreAnims())
out[#out + 1] = "metronomo_infranto " .. export("metronomo_infranto", metronomoAnims())
return "eventi: " .. table.concat(out, ", ")
