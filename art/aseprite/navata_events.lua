-- Le scene degli eventi, le stanze "?" (docs/plan/navata-art.md §13): una scena 64×64 per evento, piede a 60.
--   aseprite.exe -b --script art/aseprite/navata_events.lua
-- Stessa resa della schermata iniziale (lume_kit.lua) e pezzi comuni di nemici e boss (lume_figures.lua).
-- Pose: idle (ciclo), react_<opzione> (una volta), after_<opzione> (ciclo, stato finale). Coordinate assolute nella cella.
-- Esce: godot/assets/anim/event2_<id>.png (una riga per animazione) + event2_<id>.json
--       {"w","h","foot","anims":{"<nome>":{"row","n","ms"}}, ...extra della scena (es. "glass" dello specchio)}.
-- Tutti e dieci gli eventi di data/json/events.json.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local W, H, FOOT = 64, 64, 60
local GLOW = "#fff0b0"
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, curve = K.hash, K.curve

local function note(g, x, y, c)
  g.fxp(x, y, c) g.fxp(x + 1, y, c) g.fxp(x, y + 1, c) g.fxp(x + 1, y + 1, c)
  for j = 1, 4 do g.fxp(x + 1, y - j, c) end
  g.fxp(x + 2, y - 4, c) g.fxp(x + 3, y - 3, c)
end
local function frames(n, fn)
  local R = {}
  for i = 1, n do local g = K.canvas(W, H, { amp = 0.6 }) fn(g, i) R[#R + 1] = g.image() end
  return R
end
-- Ellisse piena su una superficie (bocche di vasi, acqua, ripiani).
local function disc(g, cx, cy, rx, ry, r, fn)
  g.part()
  for y = floor(cy - ry), math.ceil(cy + ry) do for x = floor(cx - rx), math.ceil(cx + rx) do
    local a, b = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
    if a * a + b * b < 1 then g.set(x, y, r, type(fn) == "function" and fn(a, b, x, y) or fn) end
  end end
end
local function glint(g, x, y) g.fxp(x, y, "#fffbe0") for _, d in ipairs { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do g.fxp(x + d[1], y + d[2], "#ffe9a090") end end
local function candle(g, x, y0, y1, f)
  g.limb { x0 = x + 0.5, y0 = y0, x1 = x + 0.5, y1 = y1, r = 2, butt = true, mat = function(s, q) return K.IVORY, 0.12 - s * 0.2 + ((q > 0.2 and s < 0.3) and 0.2 or 0) end }
  g.px(x + 2, y0 + 2, "#f1e6c0") g.px(x + 2, y0 + 3, "#d8c49a")
  g.px(x, y0 - 1, "#2c2438")
  g.haze(x + 0.5, y0 - 3, 6, 6, "#ffcf5c38", 1)
  g.fxp(x, y0 - 2, "#fffbe0") g.fxp(x + 1, y0 - 2, "#ffe27a") g.fxp(x, y0 - 3, "#fffbe0") g.fxp(x + (f == 2 and 1 or 0), y0 - 4 - f % 2, "#ffcf5c") g.fxp(x + (f == 1 and 1 or 0), y0 - 5 - f % 2, "#f07830a0")
end
local function coinPile(g, x, y, n)
  for k = 1, n do g.limb { x0 = x - 2.4, y0 = y - k * 2, x1 = x + 2.4 + (k % 2) * 0.6, y1 = y - k * 2, r = 1.5, ramp = K.GOLD, k = 0.05 + (k % 2) * 0.12 } end
end

-- ─── Organista cieco ────────────────────────────────────────────────────
-- Un vecchio curvo su uno sgabello suona un organo positivo spaccato, rivolto a destra. Occhi bianchi, frangia di
-- capelli bianchi, barba corta. A terra a sinistra la ciotola d'ottone piena di Note che brillano.
local OR_NOTE = "#ffcf5c"

-- o: hands {dl, dr} (le due mani su e giù), head (dy), look (true = gira la testa verso di te), bowl (0..3 note
--    rimaste), puff {{x,y,col}} note dalle canne, blood (tasti macchiati), drops (gocce rosse che cadono), rings (0..)
local function organista(g, o)
  -- Canne: ognuna è un tubo di stagno con la bocca, la quinta spezzata.
  local tops = { 21, 15, 10, 7, 11, 25, 17, 23 }
  for _, p in ipairs { 1, 8, 2, 7, 3, 6, 5, 4 } do
    local x = 37.2 + (p - 1) * 2.75
    g.limb { x0 = x, y0 = tops[p], x1 = x, y1 = 34, r = 1.9, butt = true, mat = function(s, q)
      if p == 6 and s < 0.3 and hash(floor(q * 3), 2) > s * 3 then return nil end
      return K.MARBLE, (s < 0.05 and 0.3 or 0) - s * 0.12
    end }
    g.px(x - 0.6, 30, "#181a34") g.px(x + 0.4, 30, "#181a34") g.px(x - 0.6, 29, "#f8faf0") g.px(x + 0.4, 28, "#565c84")
  end
  g.plate(35, 24, 23, 2, K.GOLD, 0.5) g.px(46, 23, "#ffe9a0") g.px(46, 22, "#dba441")
  -- Cassa: cornici dorate, due bifore scure, la crepa.
  g.plate(35, 34, 23, 26, K.WOOD, 0.44, function(_, _, a, b)
    if b <= 1 or b == 23 then return K.GOLD, b == 1 and -0.1 or 0.05 end
    if b > 23 then return -0.12 end
    for _, c in ipairs { 6, 16 } do
      local dx = abs(a - c)
      if b > 7 and b < 21 and dx < 4 and b > 7 + dx * dx * 0.5 then
        if dx == 3 or b < 9 + dx * dx * 0.5 or b == 20 then return K.GOLD, -0.2 end
        return K.WOOD, dx == 0 and -0.16 or -0.34
      end
    end
    return (hash(a, floor(b / 3)) - 0.5) * 0.14
  end)
  g.line(48, 37, 50, 43, "#120a12") g.line(50, 43, 47, 48, "#120a12") g.line(47, 48, 49, 55, "#120a12")
  -- Tastiera che sporge.
  g.plate(29, 40, 9, 5, K.WOOD, 0.5, function(_, _, a, b) if b == 1 or b == 2 then return K.IVORY, (a % 2 == 0 and b == 1) and -0.7 or 0.3 end end)
  g.limb { x0 = 31, y0 = 45, x1 = 35.5, y1 = 52, r0 = 1.4, r1 = 1.1, ramp = K.WOOD, k = -0.1 }
  if o.blood then g.px(31, 41, "#d0504a") g.px(33, 41, "#a02c3c") g.px(32, 42, "#a02c3c") g.px(32, 43, "#6c1a34") g.px(32, 44, "#a02c3c") end
  -- Sgabello tornito.
  for _, x in ipairs { 14, 23 } do g.lathe { cx = x + 0.5, y0 = 51, y1 = 59, w = curve { { 0, 2 }, { 0.3, 1.1 }, { 0.5, 1.9 }, { 0.75, 1 }, { 1, 1.7 } }, ramp = K.WOOD, k = x > 20 and -0.06 or 0.04 } end
  -- Vecchio: tonaca da organista, scialle, gambe verso i pedali.
  local hd = o.head or 0
  g.limb { x0 = 20, y0 = 48, x1 = 30, y1 = 48.5, r0 = 3.6, r1 = 3, ramp = K.HABIT, k = 0.02 }
  g.limb { x0 = 30, y0 = 48.5, x1 = 29.5, y1 = 57, r0 = 2.8, r1 = 1.8, ramp = K.HABIT, k = 0, same = true }
  g.limb { x0 = 28.5, y0 = 58.4, x1 = 32.6, y1 = 58.6, r = 1.5, ramp = K.BLACK }
  F.robe(g, { x = 18, y0 = 30 + hd // 2, y1 = 52, w0 = 6.6, w1 = 8, ramp = K.HABIT, yaw = 0.7, lean = 2, n = 6, k = 0.03, mat = function(u, t) if t > 0.92 then return K.GOLD, -0.2 end end })
  g.lathe { cx = 20.5, y0 = 29 + hd // 2, y1 = 40 + hd // 2, w = curve { { 0, 3.6 }, { 0.4, 7 }, { 1, 7.6 } }, yaw = 0.7, mat = function(u, t)
    if t > 0.8 then return K.WINE, floor((u + 4) * 5) % 2 == 0 and 0 or -0.3 end
    return K.WINE, 0.02 - 0.2 * max(0, sin(u * 5 + t * 3)) ^ 2
  end }
  local hx, hy = 24, 24 + hd
  F.head(g, { x = hx, y = hy, r = 5.4, ry = 5.8, yaw = o.look and 0.1 or 0.85, ramp = K.SKIN, k = 0.12, eyes = "none", sunk = 0.16 })
  -- Occhi bianchi, senza pupilla.
  local ex = o.look and { hx - 3, hx + 1 } or { hx + 1, hx + 4 }
  for _, x in ipairs(ex) do g.px(x, hy - 1, "#fbfde8") g.px(x + 1, hy - 1, o.look and "#fbfde8" or "#d8e8d4") g.px(x, hy, "#aeccc0") g.line(x, hy - 3, x + 1, hy - 3, "#f1e6c0") end
  if o.stare then for _, x in ipairs(ex) do g.fxp(x, hy - 1, "#ffffff") g.fxp(x - 1, hy - 1, "#c9f0dc90") g.fxp(x + 2, hy - 1, "#c9f0dc90") end end
  g.lathe { cx = hx - (o.look and 0 or 0.6), y0 = hy - 5, y1 = hy + 4, w = curve { { 0, 3 }, { 0.3, 5.6 }, { 1, 5 } }, yaw = o.look and 0.1 or 0.85, mat = function(u, t)
    if abs(u) < 1.15 or t < 0.24 then return nil end
    return K.PALE, 0.26 - 0.24 * max(0, sin(u * 9 + t * 4)) ^ 2
  end }
  g.lathe { cx = hx + (o.look and 0 or 2.4), y0 = hy + 3, y1 = hy + 9, w = curve { { 0, 4 }, { 0.5, 3.4 }, { 1, 1 } }, ramp = K.PALE, k = 0.14 }
  if not o.look then g.px(hx + 5, hy + 1, "#fbe2c0") g.px(hx + 6, hy + 1, "#d8a07e") g.px(hx + 6, hy + 2, "#ac6e60") else g.px(hx, hy + 1, "#fbe2c0") g.px(hx, hy + 2, "#ac6e60") end
  -- Braccia alla tastiera; con look le mani si fermano in grembo.
  local dl, dr = (o.hands and o.hands[1]) or 0, (o.hands and o.hands[2]) or 0
  if o.look then F.arm(g, { x0 = 21, y0 = 35, x1 = 26, y1 = 44, r = 2.3, ramp = K.HABIT, cuff = K.GOLD, hand = K.SKIN, hr = 1.7, bend = -2, k = 0.06 })
  else
    F.arm(g, { x0 = 23, y0 = 35, x1 = 33, y1 = 38 + dr, r = 2, ramp = K.HABIT, cuff = K.GOLD, hand = K.SKIN, hr = 1.5, bendy = 3, k = -0.06 })
    F.arm(g, { x0 = 20, y0 = 35, x1 = 29.5, y1 = 38.4 + dl, r = 2.3, ramp = K.HABIT, cuff = K.GOLD, hand = K.SKIN, hr = 1.6, bendy = 4, k = 0.06 })
  end
  -- Ciotola d'ottone con le Note.
  local np = { { 4, 52 }, { 8, 50 }, { 11, 53 } }
  for k = 1, o.bowl or 3 do note(g, np[k][1], np[k][2], k == 2 and "#ffe9a0" or "#ffcf5c") end
  g.lathe { cx = 8.5, y0 = 54, y1 = 59, w = curve { { 0, 6.4 }, { 0.3, 6 }, { 0.7, 4 }, { 1, 3.4 } }, mat = function(u, t) return K.BRASS, t < 0.2 and 0.3 or (floor((u + 4) * 4) % 3 == 0 and -0.1 or 0.06) end }
  if o.glint then glint(g, 4, 54) end
  for _, p in ipairs(o.puff or {}) do note(g, p[1], p[2], p[3]) end
  for _, d in ipairs(o.drops or {}) do g.fxp(d[1], d[2], "#d0504a") g.fxp(d[1], d[2] - 1, "#6c1a34") end
  for r = 1, (o.rings or 0) do g.fxring(46, 22, 8 + r * 5, 6 + r * 3, GLOW .. ((r == 1) and "90" or "50"), 0.2) end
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
local GLASS = { x = 22, y = 10, w = 21, h = 43 }

-- o: sheen (0..), crack (0..4), shards ({x,y}), empty (vetro sparito), cloth (0..1 quanto è sceso), sway, flame (0..3), burst
local function specchio(g, o)
  local cx = 32.5
  -- Zampe di leone.
  for s = -1, 1, 2 do
    g.limb { x0 = cx + s * 10, y0 = 55, x1 = cx + s * 14, y1 = 58, r0 = 2.6, r1 = 1.8, ramp = K.GOLD, k = s < 0 and 0 or -0.1 }
    for d = -1, 1 do g.px(cx + s * 14 + d * 2 - 0.5, 59, "#4a2e24") end
  end
  local function depth(x, y)  -- distanza dal bordo esterno dell'arco a sesto acuto
    local dx = abs(x + 0.5 - cx)
    if y > 56 then return -1 end
    if y >= 18 then return min(14 - dx, 57 - y) end
    local d = 21 - math.sqrt((dx + 7) ^ 2 + (18 - y) ^ 2 * 1.45)
    return d
  end
  -- Vetro nero (o fondo di legno).
  g.part()
  for y = 1, 56 do for x = 17, 47 do
    local d = depth(x, y)
    if d >= 3 then
      if o.empty then g.set(x, y, K.WOOD, 0.16 + (x % 6 == 0 and -0.14 or 0) + hash(x, floor(y / 4)) * 0.12)
      else
        local band = (x + y - (o.sheen or 0) * 3) % 44
        local v = 0.14 + (d < 4 and -0.1 or 0) + max(0, 0.22 - (y - 4) * 0.008)
        if band < 3 then v = v + 0.24 elseif band == 5 then v = v + 0.16 end
        g.set(x, y, K.ROSE, v)
      end
    end
  end end
  if not o.empty then
    -- Crepe che partono dal centro.
    local C = { { 32, 30, 25, 18 }, { 32, 30, 40, 22 }, { 32, 30, 27, 46 }, { 32, 30, 41, 42 }, { 25, 18, 27, 10 }, { 41, 42, 38, 52 }, { 32, 30, 22, 33 }, { 40, 22, 37, 11 } }
    for k = 1, min(#C, (o.crack or 0) * 2) do local l = C[k] g.line(l[1], l[2], l[3], l[4], "#dcc8ff") g.line(l[1] + 1, l[2], l[3] + 1, l[4], "#6248a0") end
    if (o.crack or 0) > 0 then glint(g, 32, 30) end
  else
    for _, j in ipairs { { 21, 14, 4 }, { 43, 22, -4 }, { 21, 42, 3 }, { 43, 48, -4 }, { 28, 53, 3 } } do
      g.poly({ { j[1], j[2] - 1 }, { j[1] + j[3], j[2] + 3 }, { j[1], j[2] + 6 } }, K.ROSE, function(x) return 0.3 + hash(x, j[2]) * 0.3 end)
    end
  end
  -- Cornice: ovoli, perle e angioletti-chiave; il cimiero con una nota coronata.
  g.part()
  for y = 0, 56 do for x = 17, 47 do
    local d = depth(x, y)
    if d >= 0 and d < 3 then
      local s = floor((y < 18 and math.atan(18 - y, x - cx) * 14 or y) + 0.5)
      local v = d < 1 and 0.62 or (d < 2 and (s % 3 == 0 and 0.95 or 0.4) or 0.26)
      g.set(x, y, K.GOLD, v + (x < cx and 0.06 or -0.14))
    end
  end end
  g.ball { cx = cx, cy = 2.8, rx = 3.4, ry = 2.8, ramp = K.GOLD, k = 0.1 }
  g.px(cx - 1, 2, "#6248a0") g.px(cx, 2, "#dcc8ff") g.px(cx, 3, "#6248a0") g.px(cx - 1, 3, "#3c2a70")
  for _, y in ipairs { 20, 38 } do for s = -1, 1, 2 do g.ball { cx = cx + s * 12.6, cy = y + 0.5, rx = 2.4, ry = 2.8, ramp = K.GOLD, k = s < 0 and 0.12 or 0 } g.px(cx + s * 12.6 - 0.5, y, "#a02c3c") end end
  for _, s in ipairs(o.shards or {}) do g.fxp(s[1], s[2], "#fbf2ff") g.fxp(s[1] + 1, s[2], "#b89cf0") g.fxp(s[1] + 1, s[2] + 1, "#6248a0") end
  if o.burst then g.fxring(32, 30, o.burst * 4, o.burst * 5, "#c4a6ff" .. ((o.burst > 3) and "50" or "a0"), 0.2) end
  -- Drappo: velluto che segue la punta della cornice, frangia d'oro.
  local cl = o.cloth or 0
  if cl > 0 then
    local bottom = 1 + floor(58 * cl)
    g.part()
    for y = 0, bottom do
      local hw = y < 18 and 2 + 13.5 * math.sqrt(1 - ((18 - y) / 18.5) ^ 2) or 15.5 + max(0, y - 46) * 0.24
      local sw = (y > 30) and (o.sway or 0) or 0
      for x = -16 - 4, 20 do
        if abs(x + 0.5) < hw then
          local n = x / hw
          local fold = sin(x * 0.95 + sin(y * 0.09) * 1.2)
          local r, v = K.WINE, 0.4 + fold * 0.17 - n * 0.16 + (y < 6 and 0.14 or 0)
          if y > bottom - 5 and y <= bottom - 3 then r, v = K.GOLD, v + 0.06 elseif y > bottom - 3 and (x + y) % 2 == 0 then r = K.GOLD end
          if not (y == bottom and x % 2 == 0) then g.set(32 + x + sw, y, r, v) end
        end
      end
    end
  end
  -- Cero a sinistra, su un candeliere.
  g.lathe { cx = 8.5, y0 = 54, y1 = 59, w = curve { { 0, 4.6 }, { 0.3, 3 }, { 0.5, 1.8 }, { 0.8, 3.4 }, { 1, 5 } }, ramp = K.GOLD }
  candle(g, 8, 42, 54, o.flame or 0)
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

-- ─── Fonte torbida ──────────────────────────────────────────────────────
-- Fonte di pietra con l'acqua nera e calda; il vapore disegna righe di pentagramma. Bevi: cala e sbuffa viola.
-- Riempi: una fiala sale luminosa e il vapore ci entra, l'acqua si schiarisce.
-- o: level (0..1), clear (0..1), steam (fase), bright (vapore acceso), vial ({y, a}), puff (0..)
local function fonte(g, o)
  local s, cl, lv = o.steam or 0, o.clear or 0, o.level or 1
  g.lathe { cx = 32, y0 = 53, y1 = 59, w = curve { { 0, 9 }, { 0.4, 11 }, { 0.5, 14.6 }, { 1, 15 } }, mat = function(u, t) return K.STONE, t > 0.5 and ((floor((u + 4) * 5) % 4 == 0) and -0.16 or 0.08) or 0.02 end }
  g.lathe { cx = 32, y0 = 40, y1 = 54, w = curve { { 0, 8 }, { 0.3, 5.4 }, { 0.7, 5.6 }, { 1, 8.4 } }, mat = function(u, t)
    if t > 0.44 and t < 0.56 then return K.GOLD, -0.12 end
    return K.STONE, 0.04 + 0.2 * cos(u * 7)
  end }
  -- Vasca lobata: archetti ciechi, tre bocche di leone, muschio.
  g.lathe { cx = 32, y0 = 30, y1 = 43, w = curve { { 0, 21 }, { 0.16, 21.4 }, { 0.24, 19.6 }, { 0.6, 17 }, { 1, 7 } }, mat = function(u, t)
    if t < 0.2 then return K.STONE, floor((u + 4) * 7) % 2 == 0 and 0.22 or 0.02 end
    local a = ((u + 4) * 2.4) % 1
    if t > 0.3 + 0.24 * (abs(a - 0.5) * 2) ^ 2 and t < 0.72 and a > 0.14 and a < 0.86 then return K.STONE, -0.2 end
    if hash(floor(u * 7), 5) > 0.66 and t < 0.2 + 0.5 * hash(floor(u * 7), 6) then return K.VERD, 0 end
    return K.STONE, 0.12
  end }
  g.ball { cx = 32, cy = 36.5, rx = 3, ry = 3.2, ramp = K.GOLD, k = -0.04 } g.px(30, 36, "#24161e") g.px(33, 36, "#24161e") g.px(31, 38, "#24161e") g.px(32, 38, "#24161e")
  disc(g, 32, 30.5, 21, 5.4, K.STONE, function(a, b) return 0.74 - a * 0.2 end)
  disc(g, 32, 30.8, 18, 4.2, K.STONE, function(a, b) return 0.1 + (b > 0.4 and 0.18 or 0) end)
  -- Acqua: nera e calda, poi chiara.
  local ry = max(1.4, 3.6 * lv)
  disc(g, 32, 31.4 + (1 - lv) * 1.4, 10 + lv * 6.6, ry, cl > 0.5 and K.COLD or K.PLUM, function(a, b, x, y)
    local v = (cl > 0.5 and 0.28 + cl * 0.2 or 0.12 + cl * 0.2) + (b < -0.4 and 0.08 or 0)
    if (x * 2 + y * 5 + s * 2) % 13 < 2 then v = v + 0.36 end
    return v
  end)
  if cl < 0.5 and lv > 0.4 then
    for k = 0, 2 do local bx = 23 + (s * 3 + k * 7) % 18 g.fxp(bx, 31 - (s + k) % 2, "#f0926c") g.fxp(bx + 1, 31 - (s + k) % 2, "#a02c3c") end
    g.fxp(21, 34, "#a02c3c") g.fxp(21, 35 + s % 4, "#6c1a34")
  end
  -- Vapore: cinque righe ondulate come un pentagramma che sale.
  local sa = o.bright and "d0" or ((cl > 0.5) and "38" or "78")
  for k = 0, 4 do for x = 16, 48 do
    local y = 25 - k * 4 + floor(sin((x + s * 2 + k * 2) * 0.26) * 1.5 + 0.5) - (s % 4) // 2
    if (x + k * 3 + s) % 9 ~= 0 and abs(x - 32) < 15 - k and y > 1 then g.fxp(x, y, (o.bright and "#e6f4e0" or (k % 2 == 0 and "#c9bcf0" or "#9a86d6")) .. sa) end
  end end
  if not o.vial then local nx = 22 + (s * 2) % 18 note(g, nx, 17 + floor(sin(nx * 0.4) * 2), "#e8e2fa" .. sa) end
  if o.vial then
    local vy, va = o.vial[1], o.vial[2] or ""
    g.haze(32.5, vy + 4, 8, 7, "#86cfcf", 0.7)
    for y = 0, 7 do local w = y < 2 and 1 or min(3, y) for x = -w, w do g.fxp(32 + x, vy + y, (abs(x) == w and "#c9f0dc" or (y > 3 and "#4aa3b4" or "#1c4f6c")) .. va) end end
    g.fxp(32, vy - 1, "#be8a54" .. va) g.fxp(31, vy - 1, "#925e38" .. va) g.fxp(33, vy - 1, "#683e28" .. va) g.fxp(30, vy + 4, "#f6fbe6")
  end
  if (o.puff or 0) > 0 then local p = o.puff g.haze(32, 28 - p * 3, 5 + p * 2, 4 + p, "#6248a0", 1.6 - p * 0.2) g.haze(31, 27 - p * 3, 3 + p, 2 + p * 0.6, "#dcc8ff", 1.1 - p * 0.14) end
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
-- o: t (fase delle note), notes (true/false), swirl (0..), fire (0..), ash, blank, wisps
local function spartito(g, o)
  local t = o.t or 0
  -- Treppiede di ferro battuto a riccioli e fusto tortile.
  for s = -1, 1, 2 do g.limb { x0 = 32, y0 = 52, x1 = 32 + s * 9, y1 = 57.4, r0 = 1.9, r1 = 1.5, ramp = K.BLACK, k = 0.14 } g.ball { cx = 32 + s * 10.4, cy = 57.4, rx = 2, ramp = K.BLACK, k = 0.16 } end
  g.limb { x0 = 32, y0 = 52, x1 = 32.4, y1 = 58.4, r0 = 1.8, r1 = 1.6, ramp = K.BLACK, k = 0.2 }
  g.limb { x0 = 32, y0 = 30, x1 = 32, y1 = 53, r = 1.9, mat = function(s, q) return K.BLACK, ((s * 9 + q * 0.6) % 1 < 0.4) and 0.34 or 0.04 end }
  for _, y in ipairs { 38, 48 } do g.ball { cx = 32, cy = y, rx = 3.2, ry = 2, ramp = K.GOLD, k = -0.06 } end
  -- Leggio traforato, inclinato: aquila spezzata in cresta.
  local function top(x) return 13 + (x - 16) * 0.1 end
  g.part()
  for x = 13, 51 do for y = floor(top(x)) - 1, floor(top(x)) + 19 do
    local a, b = x - 13, y - floor(top(x)) + 1
    local e = b == 0 and 0.8 or ((a < 2 or a > 36 or b > 17) and 0.5 or 0.24)
    if (a < 2 or a > 36) and b % 4 == 1 then e = 0.7 end
    g.set(x, y, b > 17 and K.GOLD or K.BLACK, e + (b == 20 and -0.3 or 0))
  end end
  -- Libro aperto.
  local fire = o.fire or 0
  if not o.ash then
    g.part()
    local w0, w1 = 16 + floor(fire * 0.9), 48 - floor(fire * 0.9)
    for x = w0, w1 do for y = 0, 14 do
      local yy = floor(top(x)) + y + 1 - (abs(x - 32) > 2 and 0 or -1)
      local r, v = K.IVORY, 0.82 - abs(x - 32) * -0.004 - max(0, 5 - abs(x - 32)) * 0.09 - (x > 32 and 0.1 or 0)
      if fire > 0 then
        local d = min(x - w0, w1 - x, 14 - y) + hash(x, y) * 2
        if d < 2 then r, v = K.FIRE, 0.5 elseif d < 4 then r, v = K.WOOD, 0.12 elseif d < 6 then v = v - 0.3 end
      end
      if (not o.blank) and fire < 6 and y % 3 ~= 0 and y > 1 and y < 13 and abs(x - 32) > 2 and x > w0 + 1 and x < w1 - 1 and (y % 6 == 1 or y % 6 == 4) then v = v - 0.34 end
      g.set(x, yy, r, v)
    end end
    if not o.blank and fire < 5 then
      -- Capolettera miniato e note che camminano sul rigo.
      if fire < 2 then for a = 0, 2 do for b = 0, 3 do g.px(18 + a, floor(top(18)) + 3 + b, (a + b) % 2 == 0 and "#a02c3c" or "#dba441") end end end
      if o.notes ~= false then
        for k = 0, 7 do
          local x = 22 + ((k * 5 + t * (1 + k % 2)) % 23)
          if abs(x - 32) > 2 then
            local y = floor(top(x)) + 4 + ((k * 3 + t) % 3) + (k % 2) * 6
            g.px(x, y, "#1a0818") g.px(x + 1, y, "#1a0818") g.px(x + 1, y - 1, "#6c1a34") g.px(x + 1, y - 2, "#6c1a34")
          end
        end
      end
    end
  else
    g.part()
    for x = 17, 47 do for y = 0, 2 do if hash(x, y) > 0.2 + (2 - y) * 0.3 then g.set(x, floor(top(x)) + 13 + y, K.BLACK, 0.3 + hash(x, y, 3) * 0.4) end end end
    for k = 0, 3 do local x = 21 + k * 7 if (t + k) % 3 > 0 then g.px(x, floor(top(x)) + 15, "#f07830") g.fxp(x, floor(top(x)) + 14, "#ffb04080") end end
    for k = 0, 2 do g.fxp(26 + k * 6 + floor(sin(t + k) * 1.5), 20 - (t * 2 + k * 5) % 12, "#64769080") end
  end
  -- Catene a maglie, spezzate dal lucchetto in giù.
  for _, cx in ipairs { 14, 50 } do
    g.part()
    for y = 32, 58 do
      local x = cx + floor(sin(y * 0.24 + t * 0.4) * 0.9 + 0.5)
      if y % 3 == 0 then g.px(x, y, "#a0b8c0") else g.px(x - 1, y, "#647690") g.px(x + 1, y, "#262e4a") end
    end
  end
  g.plate(47, 53, 6, 6, K.BRASS, 0.5) g.px(49, 55, "#14121e") g.px(50, 55, "#14121e") g.px(49, 56, "#14121e")
  local sw = o.swirl or 0
  if sw > 0 then for k = 0, 9 do
    local a, r = k * 0.7 + sw * 0.7, 4 + sw * 2.4
    note(g, 32 + cos(a) * r, 22 - sw * 0.8 + sin(a) * r * 0.6, (k % 2 == 0 and "#dcc8ff" or "#8e70cc") .. ((sw > 7) and "70" or ""))
  end end
  if (o.flash or 0) > 0 then g.haze(32, 22, 22, 13, "#dcc8ff", o.flash > 1 and 0.6 or 1.1) end
  for k = 1, (o.wisps or 0) do note(g, 18 + k * 7, 11 - (t + k * 2) % 6, "#8e70cc90") end
  if fire > 0 then
    for x = 18, 46 do
      local h = (3 + 3 * hash(x // 2, t) + 5 * max(0, sin(x * 0.5 + t * 1.3))) * min(1, fire / 4)
      for y = 0, h do local q = y / max(1, h) g.fxp(x, floor(top(x)) + 9 - y * 1.3, q < 0.3 and "#fffbe0" or (q < 0.55 and "#ffe27a" or (q < 0.8 and "#ffb040" or "#f07830c0"))) end
    end
    for k = 0, 4 do g.fxp(20 + k * 6 + (t + k) % 3, 10 - (t * 2 + k * 3) % 10, "#ffb040") end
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
-- o: t, bow (0..3), hand ("open"|"closed"|nil), thread (0..1), gold (cuciture dorate), rings (0..)
local function coro(g, o)
  local t, bow = o.t or 0, o.bow or 0
  local function singer(k, x)
    local mid = k == 2
    local hy = (mid and 17 or 20) + bow + (mid and 0 or (((t + k) % 4 < 2) and 0 or 1))
    local d, yaw = mid and 0.1 or -0.02, (2 - k) * 0.5
    for s = -1, 1, 2 do g.limb { x0 = x + s * 3, y0 = 58.6, x1 = x + s * 3 + 0.6, y1 = 58.6, r = 1.6, ramp = K.BLACK } end
    F.robe(g, { x = x, y0 = hy + 6, y1 = 58, w0 = 6.6, w1 = mid and 10 or 9, ramp = K.MARBLE, yaw = yaw, k = d - 0.14, n = 7, mat = function(u, t2)
      -- Scapolare liturgico scuro con un pentagramma cancellato.
      if abs(u) < 0.42 then
        if abs(u) > 0.34 then return K.PALE, -0.2 end
        return K.BLACK, floor(t2 * 26) % 6 == 0 and 0.4 or 0.08
      end
      if t2 > 0.94 then return K.BLACK, 0.16 end
    end })
    g.lathe { cx = x, y0 = hy + 4, y1 = hy + 13, w = curve { { 0, 4 }, { 0.5, 7.2 }, { 1, 8 } }, yaw = yaw, k = d, mat = function(u, t2)
      if t2 > 0.86 then return K.MARBLE, 0.1 end
      return K.BLACK, 0.14 + F.folds(u, t2, 6)
    end }
    F.head(g, { x = x, y = hy, r = 5, ry = 6, yaw = yaw + 0.01, ramp = K.PALE, k = 0.3 + d, eyes = "none", sunk = 0.12 })
    -- Occhi chiusi e bocca cucita, che si tende senza suono.
    local fx = x + floor(sin(yaw) * 3 + 0.5)
    g.line(fx - 3, hy - 1, fx - 2, hy - 1, "#14203a") g.line(fx + 1, hy - 1, fx + 2, hy - 1, "#14203a") g.px(fx - 3, hy + 1, "#86cfcf") g.px(fx + 2, hy + 1, "#86cfcf")
    local open = ((t + k * 2) % 4 < 2) and 1 or 0
    for a = -2, 1 do for b = 0, open do g.px(fx + a, hy + 3 + b, "#3c1028") end end
    local sc = o.gold and "#ffcf5c" or "#0c0f1e"
    for a = -2, 1 do g.px(fx + a, hy + 2, a % 2 == 0 and sc or "#d8e8d4") g.px(fx + a, hy + 4 + open, a % 2 == 0 and sc or "#d8e8d4") end
    g.px(fx - 2, hy + 3, sc) g.px(fx, hy + 3 + open, sc)
    if o.gold then g.fxp(fx - 1, hy + 3, "#fffbe0") g.haze(fx, hy + 3, 5, 4, "#ffcf5c60", 0.8) end
    -- Cappuccio.
    g.lathe { cx = x, y0 = hy - 8, y1 = hy + 6, w = curve { { 0, 1 }, { 0.2, 4.4 }, { 0.55, 6.6 }, { 1, 6 } }, yaw = yaw, k = d, mat = function(u, t2)
      if t2 > 0.28 and abs(u) < 0.88 * math.sqrt(max(0, 1 - ((t2 - 0.66) / 0.4) ^ 2)) then return nil end
      return K.BLACK, 0.2 + F.folds(u, t2, 5)
    end }
  end
  singer(1, 14) singer(3, 50) singer(2, 32)
  local hy = 17 + bow
  if o.hand then
    F.arm(g, { x0 = 36, y0 = hy + 11, x1 = 41, y1 = hy + 18, r = 2.4, r1 = 2.8, ramp = K.MARBLE, k = -0.1, bend = 1 })
    g.ball { cx = 43, cy = hy + 19.4, rx = 2, ramp = K.PALE, k = 0.2 }
    if o.hand == "open" then for d = 0, 2 do g.limb { x0 = 44, y0 = hy + 19, x1 = 47.4 - d * 0.5, y1 = hy + 18 + d * 1.5, r = 0.8, ramp = K.PALE, k = 0.26 } end end
  end
  local th = o.thread or 0
  if th > 0 then for k = 0, floor(14 * th) do local y = hy + 20 + k * 0.9 + sin(k * 0.8 + t) * 0.8 g.fxp(45 + k, y, k % 3 == 0 and "#f0926c" or "#d0504a") g.fxp(45 + k, y + 1, "#6c1a3490") end end
  for r = 1, (o.rings or 0) do g.fxring(32, 21, 9 + r * 6 + (t % 2), 6 + r * 4, "#86cfcf" .. ((r == 1) and "a0" or "58"), 0.25) end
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
-- o: t, cup ({dx, dy}), dice ({{x,y},...}), coins (0..5), shrug, laugh, burst (0..)
local function scommessa(g, o)
  local t = o.t or 0
  local sh = o.shrug and -2 or 0
  local lj = (o.laugh and (t % 2 == 0)) and -1 or 0
  -- Panno da gioco steso a terra, ricamato.
  g.part()
  for y = 53, 60 do for x = 4, 60 do
    local a, b = (x - 32) / 29, (y - 56.5) / 4
    if a * a + b * b < 1 then
      local e = a * a + b * b
      g.set(x, y, e > 0.82 and K.GOLD or K.VERD, e > 0.82 and 0.46 or 0.26 + ((x + y * 2) % 8 == 0 and 0.2 or 0))
    end
  end end
  -- Seduto a gambe incrociate.
  g.limb { x0 = 24, y0 = 53, x1 = 42, y1 = 56, r = 3.4, ramp = K.PLUM, k = -0.08 }
  g.limb { x0 = 39, y0 = 53, x1 = 21, y1 = 56, r = 3.6, ramp = K.PLUM, k = 0.02 }
  g.limb { x0 = 41, y0 = 57.6, x1 = 45, y1 = 57.6, r = 1.6, ramp = K.WOOD }
  F.robe(g, { x = 31.5, y0 = 30 + lj, y1 = 54, w0 = 8.6, w1 = 11, waist = 7.6, waistAt = 0.6, ramp = K.PLUM, yaw = 0.2, n = 6, k = 0, mat = function(u, t2)
    if t2 > 0.6 and t2 < 0.7 then return K.GOLD, floor((u + 4) * 6) % 3 == 0 and 0.2 or -0.1 end
    if abs(u) < 0.12 then return K.GOLD, floor(t2 * 20) % 3 == 0 and 0 or -0.4 end
    -- Losanghe da giocatore.
    if (floor(u * 4 + t2 * 7) + floor(u * 4 - t2 * 7)) % 2 == 0 then return K.WINE, -0.06 + F.folds(u, t2, 6) end
  end })
  g.lathe { cx = 31.5, y0 = 28 + lj, y1 = 37 + lj + sh * 0.5, w = curve { { 0, 5 }, { 0.5, 9.4 }, { 1, 10.6 } }, yaw = 0.2, mat = function(u, t2)
    if t2 > 0.84 then return K.GOLD, -0.16 end
    return K.PLUM, 0.1 + F.folds(u, t2, 6)
  end }
  F.arm(g, { x0 = 23, y0 = 36 + sh + lj, x1 = o.shrug and 14 or 19, y1 = o.shrug and 40 or 49, r = 2.6, ramp = K.PLUM, cuff = K.GOLD, hand = K.PALE, hr = 1.9, bend = -3 })
  -- Viso liscio come un uovo, senza tratti; cappuccio.
  local hy = 21 + lj
  g.ball { cx = 32.4, cy = hy + 1, rx = 5, ry = 6.4, yaw = 0.2, k = 0.2, mat = function(u, v) return K.IVORY, abs(v - 0.1) < 0.24 and abs(abs(u) - 0.5) < 0.24 and -0.08 or 0 end }
  g.lathe { cx = function(t2) return 31.6 - 2 * (1 - t2) end, y0 = hy - 9, y1 = hy + 9, w = curve { { 0, 0.9 }, { 0.2, 5 }, { 0.55, 7.8 }, { 1, 6.6 } }, yaw = 0.2, mat = function(u, t2)
    local d = (abs(u) / 0.74) ^ 2.2 + (abs(t2 - 0.6) / 0.35) ^ 2.2
    if d < 1 then return nil end
    if d < 1.7 then return K.GOLD, -0.06 end
    return K.PLUM, 0.06 + F.folds(u, t2, 5)
  end }
  -- Braccio e bussolotto di cuoio.
  local cdx, cdy = (o.cup and o.cup[1]) or 0, (o.cup and o.cup[2]) or 0
  local cx, cy = 47 + cdx, 44 + cdy
  g.lathe { cx = cx, y0 = cy, y1 = cy + 10, w = curve { { 0, 3.8 }, { 0.8, 5 }, { 1, 5.6 } }, mat = function(u, t2) if t2 < 0.14 or t2 > 0.84 then return K.GOLD, 0 end return K.WINE, floor((u + 4) * 5) % 4 == 0 and -0.12 or 0.02 end }
  F.arm(g, { x0 = 39, y0 = 36 + lj + sh, x1 = cx - 4, y1 = cy + 4, r = 2.7, ramp = K.PLUM, cuff = K.GOLD, hand = K.PALE, hr = 2, bendy = 3, k = 0.04 })
  for n, d in ipairs(o.dice or { { 52, 55 }, { 56, 57 } }) do
    g.plate(d[1], d[2], 4, 4, K.IVORY, 0.84) g.px(d[1] + 1, d[2] + 1, "#a02c3c") if n == 1 then g.px(d[1] + 2, d[2] + 2, "#a02c3c") end
  end
  coinPile(g, 12, 60, o.coins or 4) if (o.coins or 4) > 1 then coinPile(g, 6, 60, (o.coins or 4) - 2) end
  local b = o.burst or 0
  if b > 0 then for k = 0, 13 do
    local a, r = k * 0.45, 4 + b * 3
    local x, y = 13 + cos(a) * r, 48 - b * 2 + sin(a) * r * 0.7 + b * b * 0.3
    g.fxp(x, y, "#ffe9a0") g.fxp(x + 1, y, k % 2 == 0 and "#dba441" or "#ffcf5c")
  end end
  if o.laugh then for k = 0, 2 do g.fxline(42 + k * 3, 17 - k * 3 - t % 2, 44 + k * 3, 15 - k * 3 - t % 2, "#f1e6c0b0") end end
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
-- o: t, bow (0..2), fade (0..4 fumo), gone, items (n oggetti sospesi), fly ({x,y,kind}), thread (0..1)
local SHAPES = {
  { "0110", "1001", "1001", "0110", "0110" },              -- anello con la pietra
  { "0110", "0110", "1111", "1111", "1111", "0110" },      -- fiala
  { "0110", "1001", "0110", "0100", "0110", "0100", "0110" }, -- chiave
}
-- Oggetti che non riflettono la luce: solo il contorno di luna.
local function item_shape(g, kind, x, y)
  local S = SHAPES[kind]
  local function on(i, j) return S[j] and S[j]:sub(i, i) == "1" end
  for j = 0, #S + 1 do for i = 0, 5 do
    if on(i, j) then g.fxp(x + i, y + j, "#05060e")
    elseif on(i - 1, j) or on(i + 1, j) or on(i, j - 1) or on(i, j + 1) then g.fxp(x + i, y + j, (i + j) < 5 and "#fbf2ff" or "#8e70cc") end
  end end
end
local function mercante(g, o)
  local t = o.t or 0
  -- Tappeto in prospettiva: medaglione, bordura, frange.
  g.part()
  for y = 51, 59 do
    local hw = 24 + (y - 51) * 0.7
    for x = floor(32 - hw), math.ceil(32 + hw) do
      local a, b = (x + 0.5 - 32) / hw, (y - 51) / 8
      if abs(a) < 1 then
        local r, v = K.WINE, 0.34 + ((x + y) % 4 == 0 and 0.08 or 0)
        if abs(a) > 0.93 then if y % 2 == 0 then r, v = K.GOLD, 0.62 else r = nil end
        elseif b < 0.1 or b > 0.9 or abs(a) > 0.86 then r, v = K.GOLD, 0.5
        elseif b < 0.24 or b > 0.78 or abs(a) > 0.8 then r, v = K.NAVY, (x % 4 < 2) and 0.5 or 0.26
        elseif (a / 0.3) ^ 2 + ((b - 0.5) / 0.3) ^ 2 < 1 then r, v = K.GOLD, 0.36 + ((x + y) % 2) * 0.2
        elseif (x + y * 2) % 9 == 0 then r, v = K.GOLD, 0.4 end
        if r then g.set(x, y, r, v) end
      end
    end
  end
  if o.gone then
    if (o.fade or 0) > 0 then F.smoke(g, 26, 40 - o.fade * 3, 5 + o.fade) end
    return
  end
  local fade, bow = o.fade or 0, o.bow or 0
  if fade < 3 then
    -- Manto di piume di corvo e stelle; l'orlo si scioglie in fumo.
    F.robe(g, { x = 23, y0 = 26 + bow, y1 = 55, w0 = 7.6, w1 = 14, ramp = K.ROSE, yaw = 0.5, n = 7, torn = 0.2, fold = 0.16, mat = function(u, t2)
      if fade > 0 and hash(floor(u * 5), floor(t2 * 12)) < fade * 0.3 then return nil end
      if abs(u) < 0.13 then return K.BLACK, -0.1 end
      if abs(u) < 0.22 then return K.LILAC, -0.1 end
      if hash(floor(u * 7), floor(t2 * 15), 4) > 0.94 then return K.LILAC, 0.5 end
      return K.BLACK, -0.1 + F.folds(u, t2, 7, 0.24) + 0.12 * t2
    end })
    g.lathe { cx = 23 + bow * 0.5, y0 = 25 + bow, y1 = 37 + bow, w = curve { { 0, 5 }, { 0.5, 9.6 }, { 1, 11 } }, yaw = 0.5, mat = function(u, t2)
      -- Piume a squame.
      local row = floor(t2 * 5)
      local a = (u * 3.4 + row * 0.5) % 1
      if t2 > 0.86 and a > 0.8 then return nil end
      return K.BLACK, ((t2 * 5) % 1 > 0.7 + 0.2 * abs(a - 0.5)) and 0.22 or (a < 0.16 and -0.24 or -0.08)
    end }
    local hx, hy = 24 + bow, 20 + bow * 2
    g.ball { cx = hx + 1.4, cy = hy + 1, rx = 5, ry = 6, ramp = K.BLACK, k = -0.7 }
    if fade < 2 then for _, d in ipairs { -1, 4 } do g.px(hx + d, hy, "#fbf2ff") g.px(hx + d + 1, hy, "#dcc8ff") g.px(hx + d, hy + 1, "#8e70cc") g.fxp(hx + d - 1, hy, "#8e70cc80") end end
    -- Cappuccio a becco, orlato di filo lilla.
    g.lathe { cx = function(t2) return hx + 3.5 * (1 - t2) ^ 2 end, y0 = hy - 9, y1 = hy + 9, w = curve { { 0, 0.8 }, { 0.16, 4 }, { 0.5, 7.4 }, { 1, 7 } }, yaw = 0.45, mat = function(u, t2)
      local d = (abs(u) / 0.8) ^ 2.2 + (abs(t2 - 0.58) / 0.32) ^ 2.2
      if d < 1 then return nil end
      if d < 1.7 then return K.LILAC, -0.06 end
      return K.BLACK, -0.06 + F.folds(u, t2, 5, 0.24)
    end }
    F.arm(g, { x0 = 30, y0 = 33 + bow, x1 = 36, y1 = 38 + bow, r = 2.7, r1 = 3, ramp = K.BLACK, cuff = K.LILAC, k = -0.06 })
    for d = 0, 2 do g.limb { x0 = 38, y0 = 38.6 + bow, x1 = 41.4 - d * 0.4, y1 = 36.6 + bow + d * 1.7, r = 0.9, ramp = K.PALE, k = 0.1 } end
  end
  if fade > 0 then for k = 0, 6 do F.smoke(g, 22 + (k % 3) * 4 - 3, 48 - k * 5 - fade * 2, 3.4 + fade * 0.6, "#43337a") end end
  local P = { { 43, 19 }, { 53, 27 }, { 46, 37 } }
  for k = 1, o.items or 3 do if fade < 2 then
    local y = P[k][2] + (((t + k) % 4 < 2) and 0 or 1)
    g.haze(P[k][1] + 2.5, y + 3, 6, 6, "#6248a090", 0.6)
    item_shape(g, k, P[k][1], y)
  end end
  if o.fly then item_shape(g, o.fly[3], o.fly[1], o.fly[2]) end
  local th = o.thread or 0
  if th > 0 then for k = 0, floor(16 * th) do g.fxp(41 + k * 1.2, 39 + k + sin(k + t) * 0.8, k % 3 == 0 and "#fffbe0" or "#ffcf5c") g.fxp(41 + k * 1.2, 40 + k + sin(k + t) * 0.8, "#dba44180") end end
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
-- o: t, bell (oscillazione), rings (0..), coins ({{x,y}}), beam (0..), glow
local function pozzo(g, o)
  local t = o.t or 0
  -- Interno del bordo (dietro) e montanti.
  for _, x in ipairs { 13, 51 } do g.limb { x0 = x, y0 = 12, x1 = x, y1 = 42, r = 2.4, butt = true, mat = function(s, q) return K.WOOD, (floor(s * 30 + q * 2) % 7 == 0) and -0.16 or (x > 30 and -0.04 or 0.06) end } end
  -- Tettuccio di scandole con il colmo di ferro.
  g.part()
  for y = 1, 12 do
    local hw = 8 + y * 1.9
    for x = floor(32 - hw), math.ceil(32 + hw) do if abs(x + 0.5 - 32) < hw then
      local row = floor((y - 1) / 3)
      local v = 0.5 - ((y - 1) % 3) * 0.1 + (hash(floor((x + row * 2) / 4), row) - 0.5) * 0.24 - (x - 32) * 0.006
      if (x + row * 2) % 4 == 0 then v = v - 0.2 end
      if (y - 1) % 3 == 2 then v = v - 0.14 end
      local moss = hash(floor(x / 3), row, 5) > 0.8
      g.set(x, y, moss and K.VERD or K.WOOD, v)
    end end
  end
  g.limb { x0 = 24, y0 = 1.6, x1 = 40, y1 = 1.6, r = 1.5, ramp = K.BLACK, k = 0.24 }
  g.limb { x0 = 12, y0 = 15, x1 = 52, y1 = 15, r = 1.9, ramp = K.WOOD, k = -0.06 }
  -- Verricello con la corda e la campanella.
  g.limb { x0 = 36, y0 = 15, x1 = 44, y1 = 15, r = 2.8, butt = true, mat = function(s) return K.IVORY, floor(s * 8) % 2 == 0 and -0.24 or -0.04 end }
  g.part() for y = 18, 34 do g.px(40, y, y % 2 == 0 and "#d8c49a" or "#84706c") end
  local b = o.bell or 0
  g.lathe { cx = function(t2) return 24.5 + b * 1.6 * t2 end, y0 = 17, y1 = 24, w = curve { { 0, 1.4 }, { 0.3, 2.6 }, { 0.75, 3.2 }, { 1, 4.6 } }, mat = function(_, t2) return K.GOLD, (t2 > 0.7 and t2 < 0.8) and -0.24 or 0.06 end }
  g.px(24 + b * 3, 25, "#fffbe0") g.px(24 + b * 3, 26, "#ac7c30")
  if b ~= 0 then g.fxring(24, 21, 8, 7, "#ffe9a060", 0.4) end
  -- Pozzo: conci irregolari, muschio, un bassorilievo con la nota.
  g.lathe { cx = 32.5, y0 = 36, y1 = 59, w = curve { { 0, 18 }, { 0.8, 18 }, { 1, 19.4 } }, mat = function(u, t2, x, y)
    local row = floor((y - 36) / 5)
    local a = (u + 4) * 3.6 + (row % 2) * 0.5
    if (y - 36) % 5 == 0 or a % 1 < 0.12 then return K.STONE, -0.24 end
    local n = hash(floor(a), row)
    if n > 0.84 then return K.VERD, -0.04 end
    return K.STONE, (n - 0.5) * 0.26 + ((y - 36) % 5 == 1 and 0.1 or 0)
  end }
  g.ball { cx = 32.5, cy = 48, rx = 5, ry = 5, ramp = K.STONE, k = -0.06 }
  for j = -3, 1 do g.px(33, 48 + j, "#e6f4e0") end g.px(34, 45, "#e6f4e0") g.px(35, 46, "#b8d2c4") g.px(32, 49, "#e6f4e0") g.px(31, 49, "#e6f4e0") g.px(31, 50, "#b8d2c4") g.px(32, 50, "#b8d2c4")
  disc(g, 32.5, 35.5, 19.4, 5.8, K.STONE, function(a, bb, x) return 0.7 - a * 0.2 - ((floor(math.atan(bb, a) * 5) % 2 == 0) and 0.08 or 0) end)
  disc(g, 32.5, 35.8, 15, 4, K.STONE, function(_, bb) return 0.04 + (bb > 0.5 and 0.16 or 0) end)
  g.pool(32.5, 36.4, 12.6, 2.6, t, o.glow and 255 or 200)
  if o.glow then g.haze(32.5, 33, 13, 8, "#86cfcf70", 0.9) end
  if (t % 4) == 0 then glint(g, 28, 36) end
  for r = 1, (o.rings or 0) do g.fxring(32, 36, 3 + r * 4, 0.6 + r, "#c9f0dc" .. ((r == 1) and "c0" or "70")) end
  for _, c in ipairs(o.coins or {}) do g.fxp(c[1], c[2], "#fffbe0") g.fxp(c[1] + 1, c[2], "#ffcf5c") g.fxp(c[1], c[2] + 1, "#ffcf5c") g.fxp(c[1] + 1, c[2] + 1, "#ac7c30") g.fxp(c[1] + 2, c[2] - 1, "#ffcf5c80") end
  local bm = o.beam or 0
  if bm > 0 then
    for y = 0, 17 do local hw = max(1, 8 - y // 5)
      for x = -hw, hw do g.fxp(32 + x, 35 - y, (abs(x) < hw * 0.4 and "#fffbe0" or "#ffe9a0") .. ((abs(x) >= hw - 1) and "50" or ((bm > 3) and "78" or "c0"))) end
    end
    for k = 0, 5 do g.fxp(24 + k * 3, 32 - (t * 3 + k * 7) % 15, "#fffbe0") end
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
-- o: t, breath (0..1), up (seduto dritto), sing, bandage, dead, score (true), eyes ("open"|"closed"), notes
local function cantore(g, o)
  local t = o.t or 0
  -- Colonna a fascio spezzata in alto, con l'alga.
  g.lathe { cx = 45, y0 = 5, y1 = 55, w = function() return 7.6 end, mat = function(u, t2, x, y)
    if y < 10 + 5 * hash(floor((u + 4) * 2.5), 3) then return nil end
    if (y - 5) % 17 == 0 then return K.STONE, -0.26 end
    if hash(floor(u * 5), floor(y / 5)) > 0.9 then return K.VERD, 0 end
    return K.STONE, 0.02 + 0.2 * cos(u * 6.2)
  end }
  g.lathe { cx = 45, y0 = 52, y1 = 59, w = curve { { 0, 8.4 }, { 0.3, 9.6 }, { 0.5, 9 }, { 0.6, 11 }, { 1, 11.4 } }, ramp = K.STONE, k = 0.02 }
  F.weed(g, 50, 16, 11, t * 0.6) F.weed(g, 40, 13, 7, t * 0.6 + 1)
  local robe = o.dead and K.BLACK or K.NAVY
  local skin = o.dead and K.PALE or K.SKIN
  local rk = o.dead and 0.1 or 0
  local up, br = o.up and -4 or 0, o.breath or 0
  if not o.bandage then g.pool(33, 58, 9, 1.7, t, 220, K.WINE) end
  -- Gambe distese, veste, stola della Voce Sommersa.
  g.limb { x0 = 30, y0 = 54, x1 = 12, y1 = 55.6, r0 = 3.4, r1 = 2.4, ramp = robe, k = rk - 0.1 }
  g.limb { x0 = 30, y0 = 55.6, x1 = 15, y1 = 57.2, r0 = 3.2, r1 = 2.2, ramp = robe, k = rk + 0.02 }
  g.limb { x0 = 12.6, y0 = 56.6, x1 = 12, y1 = 52.6, r = 1.7, ramp = K.BLACK } g.limb { x0 = 9.6, y0 = 55.6, x1 = 9, y1 = 51.8, r = 1.6, ramp = K.BLACK, k = -0.1 }
  F.robe(g, { x = 33, y0 = 36 + up, y1 = 57, w0 = 7 + br * 0.7, w1 = 9, ramp = robe, yaw = -0.4, lean = o.up and 0 or -1, n = 6, k = rk, mat = function(u, t2)
    local a = abs(u)
    if a > 0.14 and a < 0.44 and t2 < 0.86 then return o.dead and K.STONE or K.COLD, (a > 0.36 or a < 0.2) and -0.1 or (floor(t2 * 16) % 5 == 2 and 0.3 or 0.1) end
    if t2 > 0.93 then return K.GOLD, -0.24 end
  end })
  -- La ferita sul fianco.
  local A = o.bandage and { { 36, 47 }, { 37, 47 }, { 37, 48 } } or { { 36, 45 }, { 37, 45 }, { 36, 46 }, { 37, 46 }, { 38, 46 }, { 36, 47 }, { 37, 47 }, { 37, 48 }, { 36, 49 }, { 37, 50 }, { 37, 51 }, { 36, 53 } }
  for k, p in ipairs(A) do g.px(p[1], p[2] + up, o.dead and "#3c1028" or (k % 3 == 1 and "#d0504a" or "#a02c3c")) end
  local hx, hy = 31 + (o.up and 0 or -2), 30 + up + (o.up and 0 or 1)
  local shut = o.eyes == "closed" or o.dead
  F.head(g, { x = hx, y = hy, r = 5.4, ry = 5.8, yaw = -0.35, ramp = skin, k = o.dead and -0.06 or 0.06, eyes = shut and "closed" or (o.up and "open" or "half"), eye = "#0a1e34", iris = "#2b7590", mouth = o.sing and "wide" or "shut", brow = "#38222a", sunk = 0.14 })
  g.lathe { cx = hx, y0 = hy - 6, y1 = hy + 6, w = curve { { 0, 2.8 }, { 0.25, 5.6 }, { 0.7, 6 }, { 1, 4.6 } }, yaw = -0.35, mat = function(u, t2)
    if abs(u) < 0.98 and t2 > 0.3 + 0.12 * hash(floor((u + 3) * 3), 5) then return nil end
    if t2 > 0.8 and floor((u + 4) * 4) % 2 == 0 then return nil end
    return o.dead and K.BLACK or K.HAIR, 0.1 - 0.24 * max(0, sin(u * 8)) ^ 2
  end }
  if o.bandage then g.limb { x0 = hx - 5, y0 = hy - 2.6, x1 = hx + 5.4, y1 = hy - 3.4, r = 1.6, mat = function(s) return K.IVORY, floor(s * 8) % 3 == 0 and 0 or 0.26 end } g.px(hx + 3, hy - 4, "#d0504a") end
  -- Spartito stretto al petto.
  if o.score ~= false then
    local sa = type(o.score) == "string" and o.score or nil
    if sa then for y = 0, 9 do for x = 0, 8 do g.fxp(23 + x, 41 + up + y, (y % 3 == 1 and "#b49a80" or "#f1e6c0") .. sa) end end
    else
      g.poly({ { 22, 41 + up }, { 31, 40 + up }, { 32, 50 + up }, { 23, 51 + up } }, K.IVORY, function(x, y) return 0.84 - ((y - up) % 3 == 0 and 0.34 or 0) - (x - 22) * 0.012 end)
      g.px(26, 43 + up, "#2c2438") g.px(27, 43 + up, "#2c2438") g.px(28, 46 + up, "#2c2438") g.px(25, 48 + up, "#2c2438")
    end
    F.arm(g, { x0 = 38, y0 = 40 + up, x1 = 33, y1 = 46 + up, r = 2.4, ramp = robe, cuff = K.GOLD, hand = skin, hr = 1.8, bend = 3, k = rk })
    F.arm(g, { x0 = 27, y0 = 40 + up, x1 = 24.6, y1 = 46.6 + up, r = 2.3, ramp = robe, cuff = K.GOLD, hand = skin, hr = 1.7, bend = -3, k = rk + 0.06 })
  else F.arm(g, { x0 = 27, y0 = 40 + up, x1 = 21, y1 = 54, r = 2.3, ramp = robe, cuff = K.GOLD, hand = skin, hr = 1.8, bend = -1, k = rk + 0.06 }) end
  if not o.dead and not o.up then g.haze(hx - 9, hy + 3 - t % 3, 3, 2, "#c9f0dc" .. (br > 0.5 and "80" or "40"), 1) end
  for _, n in ipairs(o.notes or {}) do note(g, n[1], n[2], "#86cfcf" .. (n[3] or "")) end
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
-- o: whole (0..1 quanto è rimesso insieme), ang (inclinazione pendolo, -1..1), spark, pieces (true), lit
local function metronomo(g, o)
  local wh = o.whole or 0.42   -- rotto: resta in piedi la metà bassa del corpo, spaccata in cima
  for _, x in ipairs { 17, 47 } do g.ball { cx = x, cy = 58.2, rx = 2.6, ry = 1.9, ramp = K.GOLD } end
  g.plate(13, 50, 38, 8, K.WOOD, 0.48, function(_, _, a, b)
    if b == 1 or b == 6 then return K.GOLD, b == 1 and 0.06 or -0.16 end
    if b > 1 and b < 6 and a > 14 and a < 23 then return K.GOLD, (a == 15 or a == 22 or b == 2 or b == 5) and -0.2 or 0.2 end
    return (hash(floor(a / 5), b) - 0.5) * 0.18
  end)
  if wh < 1 then g.line(27, 50, 30, 54, "#120a12") g.line(30, 54, 28, 58, "#120a12") g.line(28, 50, 31, 54, "#be8a54") end
  -- Corpo a obelisco: cornici d'ottone, legno intarsiato, la feritoia con la scala dei tempi.
  local top = 50 - floor(43 * wh)
  g.part()
  for y = top, 49 do
    local t2 = (y - 7) / 43
    local hw = 5 + t2 * 11.5
    for x = floor(32 - hw), math.ceil(32 + hw) do
      local n = (x + 0.5 - 32) / hw
      if abs(n) < 1 and not (wh < 1 and y < top + 6 and hash(floor(x / 2), 7) * 6 > (y - top)) then
        local e = (1 - abs(n)) * hw
        local r, v = K.WOOD, 0.42 - n * 0.14 + (hash(x, floor(y / 6)) - 0.5) * 0.12
        if e < 2 or y > 47 or y < 9 then r, v = K.GOLD, (n < 0 and 0.72 or 0.4) + (y % 6 == 0 and -0.24 or 0)
        elseif abs(x + 0.5 - 32) < 3.4 and y > 12 and y < 46 then
          r, v = K.IVORY, 0.7 - n * 0.2
          if abs(x + 0.5 - 32) < 1 then r, v = K.BLACK, 0.1 elseif y % 3 == 0 then v = 0.2 end
        elseif e < 3.2 then v = 0.16 end
        g.set(x, y, r, v)
      end
    end
  end
  if wh >= 1 then g.ball { cx = 32, cy = 4.6, rx = 2.8, ramp = K.GOLD, k = 0.1 } end
  -- Pezzi per terra: spigoli d'ottone, la sfera, un ingranaggio.
  if o.pieces ~= false and wh < 1 then
    local a = o.pieceA or ""
    local fly = min(1, (1 - wh) / 0.58)
    local P = { { 7, 55, 5, 2 }, { 55, 56, 5, 1.6 }, { 9, 50, 3, 1.4 }, { 57, 51, 3, 1.6 } }
    for k, p in ipairs(P) do
      local x, y = 32 + (p[1] - 32) * fly, 30 + (p[2] - 30) * fly
      if a ~= "" then for i = -p[3] // 1, p[3] do g.fxp(x + i, y, "#dba441" .. a) g.fxp(x + i, y + 1, "#7a5228" .. a) end
      else g.limb { x0 = x - p[3], y0 = y + 1, x1 = x + p[3], y1 = y - 1 + k % 2 * 2, r0 = p[4] + 0.6, r1 = p[4], butt = true, ramp = k % 2 == 0 and K.WOOD or K.GOLD, k = 0.04 } end
    end
    if wh < 0.5 and a == "" then
      g.ball { cx = 14, cy = 57, rx = 2.6, ramp = K.GOLD, k = 0.1 }
      g.ball { cx = 50, cy = 57, rx = 3, ry = 2.6, ramp = K.BRASS } g.px(49, 57, "#14121e") for d = 0, 5 do g.px(50 + cos(d * 1.05) * 3.4 - 0.5, 57 + sin(d * 1.05) * 3 - 0.5, "#b4924c") end
    end
  end
  -- Pendolo d'acciaio col peso.
  local ang = (o.ang or 0) * 0.6
  local len = (wh >= 1) and 35 or 28
  local ex, ey = 32 + sin(ang) * len, 47 - cos(ang) * len
  g.part() g.line(32, 47, ex, ey, "#a0b8c0") g.line(33, 47, ex + 1, ey, "#3e4a68")
  g.ball { cx = 32.5, cy = 47, rx = 2.2, ramp = K.GOLD, k = 0.1 }
  local wx, wy = 32.5 + sin(ang) * len * 0.62, 47 - cos(ang) * len * 0.62
  g.limb { x0 = wx - 2.4, y0 = wy - ang, x1 = wx + 2.4, y1 = wy + ang, r0 = 2.6, r1 = 2.6, ramp = K.GOLD, k = 0.12 }
  if o.lit then g.haze(wx, wy, 9, 8, "#ffe9a070", 0.9) g.fxring(wx, wy, 6, 5, "#fffbe0c0", 0.3) end
  if o.spark then for k = 0, 6 do local a = k * 0.9 + 0.3 g.fxp(32 + cos(a) * (4 + k % 3 * 2), 45 - abs(sin(a)) * (4 + k % 2 * 3), k % 2 == 0 and "#fffbe0" or "#ffb040") end end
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
print("eventi: " .. table.concat(out, ", "))
