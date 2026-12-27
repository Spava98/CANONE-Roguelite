-- La fonderia dell'Ottonaio (docs/plan/boss-redesign.md §9). In Aseprite: dofile di questo file, dopo canneto_env.lua
-- (riusa le sue piastrelle e i suoi pezzi di parete). Misure da bosses_gd.json e rooms_gd.json.
-- Esce: godot/assets/env/boss_ottonaio.png           fondale 480×270, canali vuoti e stampo vuoto
--       godot/assets/env/boss_ottonaio_lit.png       il metallo nei quattro canali
--       godot/assets/anim/ottonaio_props.png         72×34 stampo pieno di luce e tromba; crogiolo ×3; incudine (vedi PROPS in boss_view.gd)
--       godot/assets/anim/ottonaio_cane.png          canna seminata 34×50: gli 8 stati del livello, «prossima», 4 di crescita
--       godot/assets/anim/ottonaio_fx.png            celle 8×8: scheggia, ingranaggio ×2, metallo

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV, ANIM = ROOT .. "godot/assets/env/", ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, PI, floor, max, min, abs, sin, cos = K.hash, math.pi, math.floor, math.max, math.min, math.abs, math.sin, math.cos
local SOOT = K.ramp { "#080a10", "#0c0e14", "#12141c", "#1a1c28", "#22242f", "#2e303c" }
local BRICK = K.ramp { "#0c0a12", "#1c1620", "#30242c", "#4a3638", "#6a4c44", "#8a6654" }
local GLOW = K.ramp { "#58301c", "#a05420", "#f07830", "#ffb040", "#ffe27a", "#fffbe0" }
local MOLTEN = K.ramp { "#7a1c2c", "#c0402c", "#f07830", "#ffb040", "#ffe27a", "#fffbe0" }
local SAND = K.ramp { "#0e0a10", "#1e1418", "#34241f", "#4e382a", "#6a4e38" }
local BRASS, VERD, IRON, WOOD, COLD, GOLD = K.BRASS, K.VERD, K.BLACK, K.WOOD, K.COLD, K.GOLD
local pc = app.pixelColor

local info = json.decode(io.open(ENV .. "canneto_env.json"):read("a"))
local tiles, walls = Image { fromFile = ENV .. "canneto_tiles.png" }, Image { fromFile = ENV .. "canneto_walls.png" }

local W, H = 480, 270
local X0, Y0, X1, Y1 = 16, 22, 464, 254
local img = Image(W, H, ColorMode.RGB)
local function px(x, y, c, a)
  x, y = floor(x), floor(y)
  if x < 0 or y < 0 or x >= W or y >= H then return end
  c = K.col(c)
  a = a or 1
  if a < 1 then
    local o = img:getPixel(x, y)
    c = { pc.rgbaR(o) + (c[1] - pc.rgbaR(o)) * a, pc.rgbaG(o) + (c[2] - pc.rgbaG(o)) * a, pc.rgbaB(o) + (c[3] - pc.rgbaB(o)) * a }
  end
  img:drawPixel(x, y, pc.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), 255))
end
local function s(x, y, r, v, amp) px(x, y, K.shade(r, v, floor(x), floor(y), amp or 0.35)) end
local function rect(x, y, w, h, r, v, amp) for j = y, y + h - 1 do for i = x, x + w - 1 do s(i, j, r, v, amp) end end end
local function part(src, sx, sy, w, h, dx, dy, flip)
  for y = 0, h - 1 do for x = 0, w - 1 do
    local c = src:getPixel(sx + (flip and w - 1 - x or x), sy + y)
    if pc.rgbaA(c) > 0 and dx + x < W and dy + y < H then img:drawPixel(dx + x, dy + y, c) end
  end end
end
local function pick(t, a, b) return t[1 + floor(hash(a, b, 11) * #t)] end

-- ─── Pavimento e pareti ──────────────────────────────────────────────────

local ANVIL, POT, MOULD = { 172, 88 }, { 308, 88 }, { 204, 22, 72, 34 }
local GROOVES = { { 134, 40, 12, 78 }, { 334, 40, 12, 78 }, { 134, 158, 12, 78 }, { 334, 158, 12, 78 } }
for y = Y0, Y1 - 1, 16 do for x = X0, X1 - 1, 16 do
  local cx, cy = x + 8, y + 8
  local r, name = hash(x, y, 5), "clean"
  local fire = min(((cx - ANVIL[1]) ^ 2 + (cy - ANVIL[2]) ^ 2) ^ 0.5, ((cx - POT[1]) ^ 2 + (cy - POT[2]) ^ 2) ^ 0.5)
  if cx < 72 and cy < 62 then name = "verd"
  elseif fire < 44 and r < 0.6 then name = "soot"
  elseif abs(cy - 106) < 12 and cx > 176 and cx < 304 then name = "worn"
  elseif r < 0.06 then name = "cracked" elseif r < 0.075 then name = "brass" elseif r < 0.28 then name = "worn" end
  part(tiles, pick(info.tiles[name], x, y) * 16, 0, 16, min(16, Y1 - y), x, y)
end end
local WALL = { "drip", "bellows", "moulds", "furnace", "tools", "chains", "plain", "chains", "tools", "furnace", "moulds", "bellows", "pipes", "pipes" }
for i, n in ipairs(WALL) do part(walls, info.walls[n][1] * 32, 0, 32, 22, X0 + (i - 1) * 32, 0) end
for i = 0, 9 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.5 * (1 - i / 10)) end end
for i = 0, 3 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.35 * (1 - i / 4)) px(X1 - 1 - i, y, "#000000", 0.35 * (1 - i / 4)) end end
local sd, bt = info.tiles.side, info.tiles.bottom
for y = 0, H - 1, 16 do local k = (y // 16 % 4 == 2 and sd[2] or sd[1]) * 16 part(tiles, k, 0, 16, 16, 0, y) part(tiles, k, 0, 16, 16, X1, y, true) end
for x = X0, X1 - 1, 16 do part(tiles, ((x - X0) // 16 % 4 == 2 and bt[2] or bt[1]) * 16, 0, 16, 16, x, Y1) end

-- Luce dal crogiolo e fuliggine sotto l'incudine: chiazze morbide sul pavimento.
for y = Y0 + 4, 150 do for x = 230, 400 do
  local d = ((x - POT[1]) / 84) ^ 2 + ((y - POT[2] - 8) / 50) ^ 2
  if d < 1 then px(x, y, "#a05420", 0.2 * (1 - d)) end
end end
-- Schizzi di metallo raffreddato: gocce d'ottone fra banco e canali.
for i = 0, 70 do
  local a, d = hash(i, 1) * 2 * PI, 16 + hash(i, 2) * 60
  local c = i % 3 == 0 and ANVIL or POT
  local x, y = c[1] + cos(a) * d, c[2] + 6 + sin(a) * d * 0.7
  if y > 62 then s(x, y, BRASS, 0.5, 0) if i % 4 == 0 then s(x + 1, y, BRASS, 0.34, 0) s(x, y + 1, SOOT, 0, 0) end end
end

-- Canali: solco scuro fra due cordoli di pietra, con la crosta delle colate vecchie sul fondo.
for gi, g in ipairs(GROOVES) do
  local x, y, w, h = g[1], g[2], g[3], g[4]
  rect(x - 2, y - 2, w + 4, h + 4, SOOT, 0.86, 0.3)
  for yy = y - 2, y + h + 1 do if (yy - y) % 13 == 6 then s(x - 2, yy, SOOT, 0.1, 0) s(x - 1, yy, SOOT, 0.1, 0) s(x + w, yy, SOOT, 0.1, 0) s(x + w + 1, yy, SOOT, 0.1, 0) end end
  rect(x, y, w, h, SOOT, 0.02, 0)
  for yy = y, y + h - 1 do
    s(x, yy, SOOT, 0, 0) s(x + w - 1, yy, SOOT, 0.42, 0)
    for xx = x + 3, x + w - 3 do
      local v = sin(yy * 0.32 + gi) * 2.2 + 6 - abs(xx - x - 0.5)
      if hash(xx, yy, gi) < 0.13 and abs(xx - x - 6) < 3 then s(xx, yy, BRASS, 0.24 + hash(xx, yy) * 0.14, 0) end
    end
  end
  for xx = x, x + w - 1 do s(xx, y, SOOT, 0, 0) s(xx, y + 1, SOOT, 0, 0) s(xx, y + h - 1, SOOT, 0.36, 0) end
end
-- Il condotto dal forno al canale alto.
for _, x in ipairs { 134, 334 } do for y = 22, 38 do for i = 1, 10 do s(x + i, y, i == 1 and SOOT or BRASS, i == 1 and 0 or (i == 10 and 0.5 or i == 4 and 0.62 or 0.3), 0.2) end if y % 6 == 0 then for i = 1, 10 do s(x + i, y, BRASS, 0.72, 0) end end end end

-- Filo d'acqua della Navata: cola dalla parete in alto a sinistra e fa una pozza sottile.
for y = 8, 30 do local x = 34 + floor(sin(y * 0.4) + 0.5) s(x, y, COLD, 0.7 + 0.2 * hash(y, 1), 0) s(x + 1, y, COLD, 0.45, 0) end
for y = 26, 48 do for x = 22, 66 do
  local d = ((x - 40 - (y - 34) * 0.7) / 17) ^ 2 + ((y - 36) / 8) ^ 2 + (hash(x // 3, y // 2) - 0.5) * 0.2
  if d < 1 then s(x, y, COLD, d > 0.72 and 0.5 or 0.24 + ((x + y * 5) % 17 < 3 and 0.34 or 0), 0.2) end
end end
for i = 0, 26 do local x, y = 52 + i, 41 + i * 0.5 + floor(sin(i * 0.5) + 0.5) s(x, y, COLD, 0.42, 0) if i % 5 < 2 then s(x, y - 1, COLD, 0.6, 0) end end

-- ─── Stampo: staffa di ferro in piedi, sabbia, impronta di una tromba ────

-- Dentro la tromba? Ritorna la quota della superficie (0 = bordo alto, 1 = bordo basso).
local function horn(x, y)
  if x >= 9 and x <= 27 then
    local r = 2 + 10 * ((27 - x) / 18) ^ 2.1
    local d = (y - 17) / r
    if abs(d) <= 1 then return (d + 1) / 2 end
  end
  if x > 26 and x < 63 and abs(y - 17) <= 1.6 then return (y - 15) / 4 end
  -- Il giro dei tubi.
  local qx, r = abs(x - 45), 6.5
  local ex = qx > 9 and qx - 9 or 0
  local d = (ex * ex + (y - 20.5) ^ 2) ^ 0.5
  if abs(d - r) <= 1.5 then return (y - 12) / 17 end
  -- Tre pistoni.
  for _, vx in ipairs { 39, 44, 49 } do
    if abs(x - vx) <= 1.6 and y >= 11 and y <= 28 then return 0.2 + (x - vx + 1.6) / 6 end
    if abs(x - vx) <= 0.6 and y >= 8 and y < 11 then return 0.3 end
  end
  if x >= 62 and x <= 65 and abs(y - 17) <= 2.6 - (x - 62) * 0.1 then return (y - 14) / 6 end
end
local function mould(put, state)
  for y = 0, 33 do for x = 0, 71 do
    local edge = min(x, 71 - x, y, 33 - y)
    if edge < 5 then
      local v = edge == 0 and (y == 0 and 0.95 or x == 0 and 0.74 or 0.26) or edge == 4 and (y > 16 and 0.7 or 0.12) or 0.5 - y * 0.006 + (hash(x, y, 2) > 0.94 and -0.14 or 0)
      put(x, y, IRON, v)
      if edge == 2 and (x + y * 3) % 11 == 5 then put(x, y, BRASS, 0.86) end
    else
      local q = horn(x, y)
      if q then
        if state == 0 then
          -- Vuoto: buio, con la luce che prende solo il bordo basso dell'incavo.
          put(x, y, SAND, (not horn(x, y + 1)) and 0.02 or 0.0)
        elseif state == 1 then put(x, y, MOLTEN, 0.98 - abs(q - 0.4) * 0.5)
        else put(x, y, GOLD, q < 0.16 and 0.98 or q < 0.4 and 0.8 or 0.68 - q * 0.42) end
      else
        local lit = state == 1 and 0.34 or state == 2 and 0.12 or 0
        local v = 0.5 + (hash(x, y, 7) - 0.5) * 0.26 + lit
        if horn(x, y - 1) then v = 0.96 elseif horn(x, y + 1) then v = 0.16 + lit end
        put(x, y, state == 1 and GLOW or SAND, state == 1 and v * 0.42 or v)
      end
    end
  end end
  -- Ganasce e viti ai lati, cardini in alto.
  for _, x in ipairs { 0, 66 } do for y = 13, 19 do for i = 0, 5 do put(x + i, y, BRASS, y == 13 and 0.86 or y == 19 and 0.2 or 0.5 - i * 0.03) end end put(x + 2, 16, IRON, 0.1) put(x + 3, 16, IRON, 0.1) end
end
for y = 56, 62 do for x = 202, 277 do px(x, y, "#000000", 0.55 * (1 - (y - 56) / 7)) end end
mould(function(x, y, r, v) s(MOULD[1] + x, MOULD[2] + y, r, v, 0.25) end, 0)
img:saveAs(ENV .. "boss_ottonaio.png")

-- Metallo nei canali.
local lit = Image(W, H, ColorMode.RGB)
for gi, g in ipairs(GROOVES) do for y = g[2], g[2] + g[4] - 1 do for x = g[1], g[1] + g[3] - 1 do
  local u = abs(x - g[1] - 5.5) / 5.5
  local v = 0.7 - u * u * 0.46 + 0.12 * sin(y * 0.5 + sin(x * 0.9 + gi) * 1.6)
  if hash(x // 2, y // 3, gi) > 0.9 then v = v - 0.3 end
  local c = K.shade(MOLTEN, v, x, y, 0.4)
  lit:drawPixel(x, y, pc.rgba(floor(c[1]), floor(c[2]), floor(c[3]), 255))
end end end
lit:saveAs(ENV .. "boss_ottonaio_lit.png")

-- ─── Oggetti ─────────────────────────────────────────────────────────────

local props = Image(232, 34, ColorMode.RGB)
for st = 1, 2 do mould(function(x, y, r, v) local c = K.shade(r, v, x, y, 0.25) props:drawPixel((st - 1) * 72 + x, y, pc.rgba(floor(c[1]), floor(c[2]), floor(c[3]), 255)) end, st) end
-- Crogiolo 30×32 (ancora 15, 23): due fotogrammi acceso, uno rovesciato. Incudine 28×... viene dal livello.
local function pot(f)
  local g = K.canvas(29, 34)
  if f < 2 then
    for _, x in ipairs { 5, 21 } do g.plate(x, 25, 3, 7, IRON, 0.4) end
    g.lathe { cx = 14.5, y0 = 9, y1 = 29, w = K.curve { { 0, 11.6 }, { 0.12, 12.4 }, { 0.3, 11 }, { 0.8, 9 }, { 1, 5 } }, mat = function(u, t, x, y)
      if t > 0.55 and hash(x, y, f) < (t - 0.4) * 0.9 then return GLOW, -0.2 end
      if t > 0.3 and t < 0.42 then return BRASS, 0 end
      return IRON, 0.08 end }
    g.part()
    for y = 4, 13 do for x = 2, 26 do
      local d = ((x + 0.5 - 14.5) / 12.4) ^ 2 + ((y + 0.5 - 9) / 4.6) ^ 2
      if d < 1 then if d > 0.74 then g.set(x, y, IRON, y < 9 and 0.86 or 0.6) else g.px(x, y, K.shade(MOLTEN, 0.8 + 0.18 * sin(x * 0.7 + y + f * 2.2), x, y, 0.4)) end end
    end end
    for i = 0, 3 do local b = (i * 7 + f * 3) % 17 g.fxp(6 + b, 8 + (i % 2) * 2, "#fffbe0") end
  else
    -- Rovesciato verso il centro della stanza: bocca a sinistra, crosta che ne esce.
    g.part() for y = 26, 32 do for x = 0, 24 do local d = ((x - 9) / 13) ^ 2 + ((y - 29) / 3.6) ^ 2 if d < 1 then g.set(x, y, SOOT, d > 0.7 and 0.9 or 0.3) if hash(x, y, 3) > 0.8 then g.px(x, y, GLOW[2]) end end end end
    g.limb { x0 = 9, y0 = 21, x1 = 21, y1 = 20, r0 = 10.4, r1 = 6.4, mat = function(q) if q > 0.24 and q < 0.36 then return BRASS, 0 end return IRON, 0.1 end }
    g.part() for y = 9, 32 do for x = 2, 14 do local d = ((x + 0.5 - 7.5) / 4.6) ^ 2 + ((y + 0.5 - 21) / 10.4) ^ 2 if d < 1 then if d > 0.66 then g.set(x, y, IRON, y < 21 and 0.9 or 0.56) else g.px(x, y, y > 25 and GLOW[1] or K.INK) end end end end
    g.plate(24, 14, 3, 6, IRON, 0.5)
  end
  return g.image()
end
for f = 0, 2 do props:drawImage(pot(f), Point(144 + f * 29, 0)) end
props:saveAs(ANIM .. "ottonaio_props.png")

-- ─── Canna seminata ──────────────────────────────────────────────────────

local OW, OH = 34, 50
local TUNED = K.ramp { "#12324c", "#2b7590", "#6fd6ff", "#c9f0dc" }
-- state come in canneto_env.lua: 0 riposo, 1 tremito, 2–4 carica, 5 salva, 6–7 accordata, 8 «la prossima». up: 0–1 quanto è uscita.
local function cane(state, up)
  local g = K.canvas(OW, OH, {})
  local charge = state >= 2 and state <= 4 and state - 1 or (state == 8 and 0.5 or 0)
  local fire, tuned = state == 5, state == 6 or state == 7
  local cx, y1 = 17, 41
  -- Crepa nel pavimento e bava di fusione al posto della base di ferro.
  g.part() for y = 38, 45 do for x = 5, 28 do local d = ((x + 0.5 - 17) / 11.5) ^ 2 + ((y + 0.5 - 41.5) / 4) ^ 2 + (hash(x // 2, y, 4) - 0.5) * 0.4 if d < 1 then g.set(x, y, SOOT, d > 0.6 and 0.95 or 0.24) if d < 0.75 and hash(x, y, 6) > (up < 1 and 0.4 or 0.82) then g.px(x, y, GLOW[up < 1 and 4 or 2]) end end end end
  g.clip = 42
  for i, p in ipairs { { -6.5, 19, -1 }, { 6.5, 23, 1 }, { 0, 31, 0 } } do
    local h = max(2, (p[2] - (fire and 2 or 0)) * up)
    local x = cx + p[1] + (state == 1 and i < 3 and p[3] or 0)
    local lean = p[3] * (tuned and 0 or 2.2)
    local r = (i == 3 and 3.7 or 2.9) + floor(charge) * 0.35 + (fire and -0.2 or 0)
    local m = y1 - floor(h * 0.44)
    g.lathe { cx = function(t) return x + lean * (1 - t) end, y0 = y1 - h, y1 = y1, w = function(t) return r + 0.7 * (hash(floor(t * h / 5), i, 8) - 0.4) + (charge > 0 and sin(t * PI) * charge * 0.25 or 0) end, mat = function(u, t, px_, py)
      local k = tuned and 0.14 or -0.1
      if up < 1 and t > 0.5 then return GLOW, 0.1 end
      -- Sbavature della giunta: una cresta lungo la canna, macchie scure di fuliggine.
      if abs(u - 0.5) < 0.16 then return BRASS, 0.24 end
      if not tuned and hash(px_ // 2, py // 2, i) > 0.88 then return IRON, 0.12 end
      if charge > 0 and t > 1 - charge * 0.24 then return BRASS, k + 0.24 end
      return BRASS, k
    end }
    if up > 0.6 then
      local open = charge >= 1 and charge or (fire and 3 or 1)
      local C = tuned and TUNED or GLOW
      local mx = x + lean * 0.44
      g.part()
      for yy = 0, open do for xx = -2, 1 do g.px(mx + xx + 0.5, m - yy, (charge > 0 or fire or tuned) and C[min(#C, 2 + yy + (charge > 1 and 1 or 0))] or K.INK, true) end end
      for xx = -2, 1 do g.px(mx + xx + 0.5, m + 1, BRASS[7], true) end
      for xx = -2, 1 do g.px(x + lean + xx + 0.5, y1 - h, tuned and TUNED[2] or (charge == 3 and GLOW[3] or K.INK), true) end
      if tuned then for yy = y1 - h + 3, y1 - 3 do if abs(yy - m) > 2 then g.px(x - r + 1.6, yy, K.mix(BRASS[7], TUNED[3], 0.7), true) end end end
    end
  end
  g.clip = nil
  -- Colletto di metallo colato che le salda insieme.
  if up > 0.6 then g.part() for x = 7, 26 do for y = 35, 38 do if y < 37 + hash(x, 3) * 2.4 then g.set(x, y, BRASS, (y == 35 and 0.7 or 0.4) - abs(x - 14) * 0.012) end end end end
  if tuned then
    local b = state == 7 and 1 or 0
    for y = 0, 4 do g.fxp(19, 0 + y + b, TUNED[3]) end g.fxp(20, b, TUNED[4]) g.fxp(21, 1 + b, TUNED[3])
    g.fxp(17, 4 + b, TUNED[3]) g.fxp(18, 4 + b, TUNED[4]) g.fxp(17, 5 + b, TUNED[3]) g.fxp(18, 5 + b, TUNED[3])
  end
  return g.image()
end
local cs = Image(OW * 13, OH, ColorMode.RGB)
for i = 0, 8 do cs:drawImage(cane(i, 1), Point(i * OW, 0)) end
for i, u in ipairs { 0.05, 0.35, 0.7, 0.95 } do cs:drawImage(cane(0, u), Point((8 + i) * OW, 0)) end
cs:saveAs(ANIM .. "ottonaio_cane.png")

-- ─── Proiettili ──────────────────────────────────────────────────────────

local fx = Image(32, 8, ColorMode.RGB)
local function shape(ox, rows, pal) for y, row in ipairs(rows) do for x = 1, #row do local c = pal[row:sub(x, x)] if c then c = K.col(c) fx:drawPixel(ox + x - 1, y - 1, pc.rgba(c[1], c[2], c[3], 255)) end end end end
local I = "#080a14"
shape(0, { "........", "...##...", "..#oo#..", ".#oWWo#.", ".#oWWo#.", "..#oo#..", "...##...", "........" }, { ["#"] = I, o = "#ffb040", W = "#fffbe0" })
shape(8, { "..#..#..", ".#c##c#.", "#cWccc#.", ".#c##cc#", "#cc##c#.", ".#cccb#.", ".#c##b#.", "..#..#.." }, { ["#"] = I, c = "#dabe74", W = "#fffbe0", b = "#b4924c" })
shape(16, { "...##...", ".##Wc##.", ".#cccc#.", "#Wc##cc#", "#cc##cb#", ".#cccb#.", ".##cb##.", "...##..." }, { ["#"] = I, c = "#dabe74", W = "#fffbe0", b = "#b4924c" })
shape(24, { "...##...", "..#oo#..", "..#oy#..", ".#oyWo#.", ".#oWWo#.", ".#ryyr#.", "..#rr#..", "...##..." }, { ["#"] = I, r = "#c0402c", o = "#f07830", y = "#ffb040", W = "#ffe27a" })
fx:saveAs(ANIM .. "ottonaio_fx.png")
return "stanza dell'Ottonaio"
