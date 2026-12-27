-- I personaggi del Sagrato (docs/plan/sagrato-art.md §8), con la resa della schermata iniziale (lume_kit.lua, lume_figures.lua).
--   aseprite.exe -b --script art/aseprite/sagrato_npcs.lua        (--script-param only=<id> per uno solo)
-- Ognuno è al lavoro e si gira solo quando gli si parla:
--   liutaio     di spalle al banco: pialla la tavola di un violino, soffia via i trucioli, la guarda controluce, la batte e ascolta
--   archivista  di spalle allo scaffale: scorre i dorsi col dito, tira fuori un libro, lo sfoglia, scuote la testa, lo rimette
--   maestro     al leggio: scrive una battuta del canone, la prova con la mano, scuote la testa, la cancella e butta il foglio
--   custode     sullo sgabello, di spalle: batte una canna, accosta l'orecchio, muove l'anello d'accordo, ribatte
--   campanara   tiene la corda vera: 9 pose, una per posizione della campana (la corda la disegna il gioco)
-- Escono in godot/assets/hub/npc_<id>.png (una fila: prima il lavoro, poi i fotogrammi in cui parla) e npcs.json:
-- `loop` = fotogramma e millisecondi, a coppie; `talk` = primo dei 4 del ritratto; `turn` = primo dei 4 in cui si gira nella sala.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local OUT = ROOT .. "godot/assets/hub/"
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, curve = K.hash, K.curve
local M = { W = 76, H = 60, FOOT = 58 }

local function cell() return F.flat(F.cell(M.W, M.H, { foot = M.H - M.FOOT, amp = 0.6 })) end


-- ─── Liutaio ────────────────────────────────────────────────────────────
-- Il banco è dipinto nella parete: il suo piano sta 19 px sopra i piedi.
local BENCH = -19

-- Violino senza manico (o col manico): lungo l'asse dato, in legno chiaro ancora da verniciare.
local VARN = K.ramp { "#2a1014", "#5a2418", "#93401e", "#c8692c", "#ea9a48", "#ffcf86", "#fff0c8" }
local function violin(g, x, y, ang, len, flat, neck)
  local c, s = cos(ang), sin(ang)
  g.part()
  local amp = g.amp g.amp = 0.15
  local hw = curve { { 0, 0.1 }, { 0.08, 0.27 }, { 0.24, 0.31 }, { 0.42, 0.16 }, { 0.54, 0.17 }, { 0.76, 0.38 }, { 0.92, 0.32 }, { 1, 0.1 } }
  for j = -len, len do for i = -len, len do
    local t = ((i * c + j * s) / len) + 0.5
    local q = (-i * s + j * c) / flat
    if t >= 0 and t <= 1 then
      local w = hw(t) * len
      if abs(q) <= w then
        local e = abs(q) / max(w, 0.1)
        local v = 0.56 - q / len * 0.5 - (e > 0.72 and 0.24 or 0)
        if abs(abs(q) - len * 0.13) < 0.5 and t > 0.42 and t < 0.66 then v = 0.08 end
        g.set(x + i, y + j, VARN, v)
      end
    end
  end end
  g.amp = amp
  if neck then g.limb { x0 = x - c * len * 0.48, y0 = y - s * len * 0.48, x1 = x - c * len * 0.98, y1 = y - s * len * 0.98, r = 0.9, ramp = K.WOOD, k = -0.2 } g.ball { cx = x - c * len, cy = y - s * len, rx = 1.5, ramp = K.WOOD, k = 0.05 } end
end

local function beret(g, x, y, back)
  g.lathe { cx = x, y0 = y - 7, y1 = y - 0.5, w = curve { { 0, 3 }, { 0.3, 6.6 }, { 0.7, 7.6 }, { 1, 6 } }, mat = function(u, t) return K.WOOD, 0.02 - 0.12 * max(0, sin(u * 4 + 1)) ^ 2 - (t > 0.84 and 0.2 or 0) end }
  if not back then g.limb { x0 = x - 5.4, y0 = y - 0.4, x1 = x + 5.6, y1 = y - 0.4, r = 1, ramp = K.WOOD, k = -0.12 } end
end

local function liutaio(g, p)
  local back = p.view ~= "front"
  local lean, b = p.lean or 0, p.b or 0
  F.shoes(g, 0.5, 3.4, 0, K.HAIR, 1.8)
  -- Calze e braghe, poi la tunica verde.
  for s = -1, 1, 2 do g.limb { x0 = 0.5 + s * 3.2, y0 = -9, x1 = 0.5 + s * 3.4, y1 = -2, r = 2.4, ramp = K.PLUM, k = -0.04 } end
  if p.violin == "bench" then
    violin(g, 20, BENCH - 3, PI, 22, 0.5, true)
  end
  F.robe(g, { x = 0.5, y0 = -26 + b, y1 = -6, w0 = 7.6, w1 = 8.8, waist = 7, waistAt = 0.56, ramp = K.VERD, lean = lean, n = 5, fold = 0.16, k = 0.02, mat = function(u, t)
    if t > 0.52 and t < 0.6 then return K.HAIR, 0.08 end
    if back then
      -- Lacci del grembiule: due strisce che si incrociano e il fiocco.
      if t < 0.54 and abs(abs(u) - 0.62 * (1 - t / 0.56) - 0.04) < 0.1 then return K.WOOD, 0.1 end
      if t > 0.6 and t < 0.86 and abs(abs(u) - 0.12 - (t - 0.6) * 0.7) < 0.09 then return K.WOOD, 0.12 end
      if t > 0.6 and abs(u) > 1.15 then return K.WOOD, -0.04 end
    elseif abs(u) < 0.86 and t > 0.22 then
      if t < 0.27 then return K.WOOD, 0.2 end
      if t > 0.66 and t < 0.84 and abs(u) < 0.5 then return K.WOOD, (t < 0.7 or abs(abs(u) - 0.46) < 0.07) and -0.2 or 0.02 end
      return K.WOOD, 0.06
    elseif t < 0.24 and abs(abs(u) - 0.6) < 0.12 then return K.WOOD, 0.1 end
  end })
  local hx, hy = 0.5 + lean * 1.3 + (p.hx or 0), -31 + b + (p.hy or 0)
  if back then
    if p.arms == "up" then
      -- Controluce: il violino sopra la spalla, tenuto con due mani.
      violin(g, 21 + lean, -36 + b, 1.75, 18, 1, true)
      F.arm(g, { x0 = 6 + lean, y0 = -23 + b, x1 = 20 + lean, y1 = -28 + b, r = 2.3, r1 = 1.9, ramp = K.VERD, hand = K.SKIN, bend = 2.6, bendy = 3 })
      F.arm(g, { x0 = -5 + lean, y0 = -23 + b, x1 = 15 + lean, y1 = -40 + b, r = 2.3, r1 = 1.9, ramp = K.VERD, hand = K.SKIN, bend = -1, bendy = -1 })
    else
      local rx = p.rx or 12
      F.arm(g, { x0 = 6.4 + lean, y0 = -23 + b, x1 = rx, y1 = BENCH - 2, r = 2.4, r1 = 1.9, ramp = K.VERD, hand = K.SKIN, bend = 1.4, bendy = 2.4 })
      if p.plane then
        g.plate(floor(rx), BENCH - 5, 7, 3, K.WOOD, 0.6, function(_, _, i, j) return K.WOOD, j == 2 and -0.3 or 0 end) g.px(rx + 3, BENCH - 6, "#dae0e6") g.px(rx + 4, BENCH - 7, "#dae0e6")
      end
      F.arm(g, { x0 = -5.4 + lean, y0 = -23 + b, x1 = p.lx or 3, y1 = BENCH - 1, r = 2.4, r1 = 1.9, ramp = K.VERD, hand = K.SKIN, bend = -3.4, bendy = 2, k = 0.04 })
      -- Il busto copre il braccio lontano: si ridisegna solo la schiena davanti.
      g.lathe { cx = 0.5 + lean, y0 = -25 + b, y1 = -13, w = curve { { 0, 5 }, { 0.2, 6.6 }, { 1, 6.4 } }, mat = function(u, t)
        if abs(abs(u) - 0.66 * (1 - t) - 0.03) < 0.1 then return K.WOOD, 0.12 end
        return K.VERD, 0.04 + F.folds(u, t, 5, 0.12)
      end }
    end
    -- Nuca, capelli, cappello.
    g.ball { cx = hx, cy = hy, rx = 5.2, ry = 5.6, mat = function(u, v) if v > 0.72 then return K.SKIN, -0.1 end return K.HAIR, 0.14 - 0.16 * max(0, sin(u * 9 + v * 2)) end }
    for s = -1, 1, 2 do g.ball { cx = hx + s * 5, cy = hy + 1, rx = 1.2, ry = 1.7, ramp = K.SKIN, k = -0.02 } end
    beret(g, hx, hy - 0.6, true)
  else
    F.arm(g, { x0 = -6, y0 = -23 + b, x1 = -3, y1 = -13 + b, r = 2.4, r1 = 2, ramp = K.VERD, hand = K.SKIN, bend = -3 })
    F.arm(g, { x0 = 7, y0 = -23 + b, x1 = 4, y1 = -14 + b, r = 2.4, r1 = 2, ramp = K.VERD, hand = K.SKIN, bend = 3 })
    -- Sgorbia in mano.
    g.line(1, -14 + b, -4, -20 + b, "#925e38") g.line(-5, -21 + b, -7, -23 + b, "#dae0e6")
    F.head(g, { x = hx, y = hy, r = 5.4, ry = 6, yaw = 0.12, ramp = K.SKIN, k = 0.16, eyes = p.blink and "closed" or "open", eye = "#1c1420", iris = "#30705e", brow = "#5e3830" })
    -- Barba folta.
    g.lathe { cx = hx, y0 = hy + 1.6, y1 = hy + 10.5, w = curve { { 0, 5.6 }, { 0.35, 5.8 }, { 0.8, 3.4 }, { 1, 1 } }, mat = function(u, t)
      if t < 0.2 and abs(u) < 0.8 then return nil end
      return K.HAIR, 0.16 - 0.2 * max(0, sin(u * 8 + t * 4)) ^ 2
    end }
    g.line(hx - 1, hy + 4, hx + 1, hy + 4, p.mouth and "#3a2034" or "#ac6e60") if p.mouth then g.px(hx, hy + 5, "#74424c") end
    g.ball { cx = hx + 0.4, cy = hy + 1.4, rx = 1.2, ramp = K.SKIN, k = 0.26 }
    beret(g, hx, hy - 1.6)
  end
  -- Trucioli e polvere.
  for _, c in ipairs(p.chips or {}) do g.fxp(c[1], c[2], "#e8c088") g.fxp(c[1] + 1, c[2] - 1, "#be8a54") end
  if p.dust then g.haze(20, BENCH - 5, p.dust * 4, p.dust * 1.6, "#d8c49a", 0.9 / p.dust) end
  if p.note then F.note(g, p.note[1], p.note[2], "#ffe9a0", "#dba441") end
end

local LIUTAIO = {
  { view = "back", violin = "bench", plane = true, rx = 7, lean = 0.4 },
  { view = "back", violin = "bench", plane = true, rx = 10, lean = 1, chips = { { 11, -25 } } },
  { view = "back", violin = "bench", plane = true, rx = 14, lean = 1.8, b = 1, chips = { { 12, -27 }, { 16, -26 } } },
  { view = "back", violin = "bench", plane = true, rx = 11, lean = 1.2, b = 1, chips = { { 14, -23 }, { 21, -17 } } },
  { view = "back", violin = "bench", rx = 18, lx = 7, lean = 2.6, b = 2, hx = 1.6, hy = 1.4 },
  { view = "back", violin = "bench", rx = 18, lx = 7, lean = 2.6, b = 2, hx = 1.6, hy = 1.4, dust = 1 },
  { view = "back", violin = "bench", rx = 18, lx = 7, lean = 2.4, b = 1, hx = 1.2, hy = 1, dust = 1.8 },
  { view = "back", arms = "up", hy = -0.6, hx = 0.8 },
  { view = "back", arms = "up", hy = -1, hx = 1.2, b = -1 },
  { view = "back", violin = "bench", rx = 13, lx = 7, lean = 1.6, b = 1, hx = 2, hy = 1 },
  { view = "back", violin = "bench", rx = 15, lx = 7, lean = 1.6, b = 1, hx = 2.4, hy = 1, note = { 24, -30 } },
  { view = "front" }, { view = "front", mouth = true, b = 1 }, { view = "front", b = 1 }, { view = "front", blink = true },
}

-- ─── Archivista ─────────────────────────────────────────────────────────
local BOOKS = { K.WINE, K.GOLD, K.ROSE, K.VERD, K.WOOD, K.NAVY }
local function flatbook(g, x, y, w, r)
  g.plate(x, y, w, 3, r, 0.6, function(_, _, i, j) if i >= w - 2 and j == 1 then return K.IVORY, 0.2 end if i == 2 then return K.GOLD, 0.1 end return r, j == 2 and -0.24 or (j == 0 and 0.16 or 0) end)
end

local function archivista(g, p)
  local x, b = p.x or 0, p.b or 0
  local back = p.view == "back"
  -- Le pile di libri a terra, ai lati, e il segnalibro rosso del fascicolo.
  if not p.bare then
    for i = 0, 3 do flatbook(g, 17 + (i * 3) % 4 - (i % 2), -2 - i * 3, 11, BOOKS[i + 1]) end
    for i = 0, 1 do flatbook(g, -27 + i * 2, -2 - i * 3, 12, BOOKS[i + 5]) end
    g.line(28, -7, 29, -3, "#d0504a") g.fxp(29, -2, "#d0504a")
  end
  F.shoes(g, x + 0.5, 2.6, p.step or 0, K.BLACK, 1.4)
  F.robe(g, { x = x + 0.5, y0 = -21 + b, y1 = -1, w0 = 5.8, w1 = 8.2, waist = 5, waistAt = 0.4, ramp = K.COLD, sway = p.sway, lean = p.lean, n = 6, fold = 0.2, k = -0.06, hem = K.GOLD, hemh = 0.05, mat = function(u, t)
    if t < 0.1 then return K.IVORY, 0.1 end
    if t > 0.36 and t < 0.42 then return K.GOLD, -0.06 end
    if not back and abs(u - (p.yaw or 0)) < 0.1 and t < 0.36 then return K.GOLD, floor(t * 26) % 2 == 0 and 0.1 or -0.2 end
  end })
  local lean = p.lean or 0
  local hx, hy = x + 0.5 + lean + (p.hx or 0), -26 + b + (p.hy or 0)
  local hair = function(u, v) return K.MARBLE, 0.02 - 0.2 * max(0, sin(u * 8 + v * 3)) ^ 2 end
  local function bun(bx, by) g.ball { cx = bx, cy = by, rx = 3.2, ry = 2.8, mat = function(u, v) return K.MARBLE, 0.04 - 0.24 * max(0, sin((u + v) * 5)) ^ 2 end } g.line(bx - 4, by + 1, bx + 4, by - 2, "#dba441") end
  local function book(bx, by, open)
    if open then
      local f = open
      for s = -1, 1, 2 do g.poly({ { bx, by }, { bx + s * 6, by - 2 }, { bx + s * 6, by + 4 }, { bx, by + 6 } }, K.IVORY, function(px, py) return 0.8 - (s > 0 and 0.12 or 0) - (floor(py) % 2 == 0 and abs(px - bx) > 1 and 0.2 or 0) end) end
      g.line(bx - 6, by + 5, bx, by + 7, "#a02c3c") g.line(bx, by + 7, bx + 6, by + 5, "#6c1a34") g.line(bx, by, bx, by + 6, "#84706c")
      if f == 2 then g.poly({ { bx, by }, { bx + 1, by - 6 }, { bx + 3, by - 5 }, { bx + 1, by + 6 } }, K.IVORY, function() return 0.9 end) end
    else g.plate(bx - 2, by - 5, 5, 8, K.WINE, 0.6, function(_, _, i, j) if j == 1 or j == 6 then return K.GOLD, 0.1 end return K.WINE, i == 0 and 0.2 or (i == 4 and -0.2 or 0) end) end
  end
  if back then
    if p.hand2 then F.arm(g, { x0 = x - 4 + lean, y0 = -18 + b, x1 = p.hand2[1], y1 = p.hand2[2], r = 1.9, r1 = 1.6, ramp = K.COLD, cuff = K.IVORY, hand = K.SKIN, hr = 1.5, bend = -2, bendy = 1, k = -0.02 }) end
    F.arm(g, { x0 = x + 5 + lean, y0 = -18 + b, x1 = p.hand[1], y1 = p.hand[2], r = 1.9, r1 = 1.6, ramp = K.COLD, cuff = K.IVORY, hand = K.SKIN, hr = 1.5, bend = 1.6, bendy = 1, k = 0 })
    if p.book then book(p.hand[1] + 1, p.hand[2] - 3) end
    g.ball { cx = hx, cy = hy, rx = 5, ry = 5.2, mat = function(u, v) if v > 0.76 then return K.SKIN, -0.06 end return hair(u, v) end }
    bun(hx, hy - 3.6)
    -- Le stanghette degli occhiali.
    g.px(hx - 5, hy + 0.5, "#dba441") g.px(hx + 5, hy + 0.5, "#dba441")
  else
    local yaw = p.yaw or 0.1
    bun(hx - sin(yaw) * 3, hy - 5.4)
    F.head(g, { x = hx, y = hy, r = 5, ry = 5.4, yaw = yaw, ramp = K.SKIN, k = 0.26, eyes = "none", mat = function(_, v) return K.SKIN, max(0, v) * 0.5 end })
    g.lathe { cx = hx, y0 = hy - 6, y1 = hy + 3, yaw = yaw, w = curve { { 0, 2.6 }, { 0.3, 5 }, { 1, 5.2 } }, mat = function(u, t) if t > 0.34 and abs(u) < 1.12 then return nil end return hair(u, t) end }
    -- Occhiali tondi: il vetro prende la luce della candela.
    local ex = floor(hx + sin(yaw) * 3 + 0.5)
    for _, d in ipairs { -3, 1 } do
      local lens = p.blink and { "#d8a07e", "#d8a07e", "#74424c", "#74424c" } or { "#f6fbe6", "#171c32", "#c9f0dc", "#2b7590" }
      for i = 0, 1 do for j = 0, 1 do g.px(ex + d + i, hy + j, lens[j * 2 + i + 1]) end g.px(ex + d + i, hy - 1, "#dba441") g.px(ex + d + i, hy + 2, "#ac7c30") g.px(ex + d - 1, hy + i, "#dba441") g.px(ex + d + 2, hy + i, "#ac7c30") end
    end
    if p.mouth then g.px(ex, hy + 4, "#74424c") g.px(ex - 1, hy + 4, "#ac6e60") else g.line(ex - 1, hy + 4, ex, hy + 4, "#ac6e60") end
    local by = -17 + b
    if p.open then
      F.arm(g, { x0 = x - 5, y0 = -18 + b, x1 = x - 1, y1 = by + 3, r = 1.9, r1 = 1.6, ramp = K.COLD, cuff = K.IVORY, hand = K.SKIN, hr = 1.5, bend = -2.4, bendy = 2 })
      book(x + 3, by, p.open)
      F.arm(g, { x0 = x + 5.6, y0 = -18 + b, x1 = x + 8, y1 = by + 3, r = 1.9, r1 = 1.6, ramp = K.COLD, cuff = K.IVORY, hand = K.SKIN, hr = 1.5, bend = 2.4, bendy = 2 })
    else
      -- Penna d'oca e fascicolo stretto al petto.
      F.arm(g, { x0 = x - 5, y0 = -18 + b, x1 = x - 6, y1 = -10 + b, r = 1.9, r1 = 1.6, ramp = K.COLD, cuff = K.IVORY, hand = K.SKIN, hr = 1.5, bend = -2 })
      g.limb { x0 = x - 7, y0 = -10 + b, x1 = x - 11, y1 = -20 + b, r0 = 0.5, r1 = 1.5, ramp = K.IVORY, k = 0.2 }
      book(x + 4, -12 + b)
      F.arm(g, { x0 = x + 5.6, y0 = -18 + b, x1 = x + 5, y1 = -11 + b, r = 1.9, r1 = 1.6, ramp = K.COLD, cuff = K.IVORY, hand = K.SKIN, hr = 1.5, bend = 2.6 })
    end
  end
  if p.puff then g.haze(p.puff[1], p.puff[2], 5, 3, "#d8c49a", 0.6) end
end

local ARCHIVISTA = {
  { view = "back", x = -8, hand = { -2, -31 }, lean = 0, hx = 0.6, hy = -0.6 },
  { view = "back", x = -6, hand = { 2, -31 }, lean = 0.4, hx = 0.8, hy = -0.6 },
  { view = "back", x = -3, hand = { 6, -31 }, lean = 0.6, hx = 1, hy = -0.6, step = 1, sway = -0.8 },
  { view = "back", x = 1, hand = { 9, -30 }, lean = 0.4, hx = 1, hy = -0.4, step = -1, sway = -0.6 },
  { view = "back", x = 3, hand = { 11, -31 }, lean = 0.6, hx = 1.2, hy = -0.8 },
  { view = "back", x = 3, hand = { 11, -29 }, lean = 0.4, book = true, puff = { 13, -34 } },
  { view = "side", x = 2, yaw = 0.7, open = 1, hy = 0.8 },
  { view = "side", x = 2, yaw = 0.7, open = 2, hy = 0.8 },
  { view = "side", x = 2, yaw = 0.2, open = 1, hy = 0.4 },
  { view = "side", x = 2, yaw = 0.95, open = 1, hy = 0.4 },
  { view = "back", x = 3, hand = { 11, -30 }, lean = 0.5, book = true },
  { view = "back", x = -4, hand = { 4, -13 }, hand2 = { -9, -10 }, b = 4, lean = 1.4, hx = 1.6, hy = 1.4 },
  { view = "back", x = -6, hand = { 1, -13 }, hand2 = { -11, -10 }, b = 4, lean = 0.8, hx = 1, hy = 1.4 },
  { view = "front", bare = true }, { view = "front", bare = true, mouth = true, b = 1 }, { view = "front", bare = true, b = 1 }, { view = "front", bare = true, blink = true },
}

-- ─── Maestro ────────────────────────────────────────────────────────────
local function maestro(g, p)
  local b, yaw = p.b or 0, p.yaw or 0.6
  local x = (p.talk and not p.scene) and 0 or -6
  if not p.talk or p.scene then
    -- Fogli scartati e il calamaio sul piede del leggio.
    for _, q in ipairs { { -20, -1 }, { -25, 0 }, { 24, -1 }, { 7, 0 } } do g.ball { cx = q[1], cy = q[2] - 0.8, rx = 2, ry = 1.7, mat = function(u, v) return K.IVORY, 0.1 - (hash(floor(u * 3), floor(v * 3), q[1]) > 0.5 and 0.3 or 0) end } end
  end
  F.shoes(g, x + 0.5, 3, 0, K.BLACK, 1.6)
  F.robe(g, { x = x + 0.5, y0 = -28 + b, y1 = -1, w0 = 7, w1 = 9.4, waist = 6.4, waistAt = 0.36, ramp = K.BLACK, yaw = yaw * 0.5, sway = p.sway, n = 6, fold = 0.2, k = 0.1, hem = K.GOLD, hemh = 0.035, mat = function(u, t)
    -- Stola d'avorio con croci e filo d'oro.
    local e = abs(abs(u) - 0.42)
    if e < 0.2 and t < 0.86 then
      if e > 0.13 then return K.GOLD, 0 end
      if t > 0.74 and t < 0.8 then return K.WINE, 0.1 end
      return K.IVORY, floor(t * 30) % 5 == 0 and -0.16 or 0.08
    end
    if abs(u) < 0.06 and t < 0.8 and floor(t * 27) % 3 == 0 then return K.GOLD, 0.2 end
  end })
  local hx, hy = x + 0.5 + (p.hx or 0) + sin(yaw) * 1, -33.5 + b + (p.hy or 0)
  local white = function(u, t) return K.IVORY, 0.24 - 0.24 * max(0, sin(u * 7 + t * 5)) ^ 2 end
  -- Chioma dietro.
  g.lathe { cx = hx - sin(yaw), y0 = hy - 7, y1 = hy + 7, w = curve { { 0, 3 }, { 0.25, 6.6 }, { 0.75, 7.6 }, { 1, 5 } }, mat = function(u, t) if t > 0.86 and floor((u + PI) * 5) % 2 == 0 then return nil end local r, d = white(u, t) return r, d - 0.14 end }
  F.head(g, { x = hx, y = hy, r = 5.3, ry = 6, yaw = yaw, ramp = K.SKIN, k = 0.14, eyes = (p.closed or p.blink) and "closed" or "open", eye = "#171c32", iris = "#3c62a8", brow = "#fffbe0" })
  -- Barba lunga e baffi.
  g.lathe { cx = function(t) return hx + sin(yaw) * (2 - t) end, y0 = hy + 1.6, y1 = hy + 14, yaw = yaw, w = curve { { 0, 4.8 }, { 0.3, 5 }, { 0.75, 3 }, { 1, 0.7 } }, mat = function(u, t) if t < 0.14 and abs(u) < 0.7 then return nil end return white(u, t * 1.5) end }
  local mx = floor(hx + sin(yaw) * 3.2 + 0.5)
  g.line(mx - 2, hy + 3, mx + 2, hy + 3, "#fffbe0") if p.mouth then g.px(mx, hy + 4, "#3a2034") g.px(mx + 1, hy + 4, "#74424c") else g.px(mx, hy + 4, "#b49a80") end
  g.px(mx, hy + 1, "#fbe2c0")
  g.lathe { cx = hx - sin(yaw) * 0.6, y0 = hy - 7.4, y1 = hy + 1, yaw = yaw, w = curve { { 0, 2.4 }, { 0.3, 5.6 }, { 1, 6.2 } }, mat = function(u, t) if t > 0.4 and abs(u) < 1.05 then return nil end return white(u, t) end }

  if not p.talk or p.scene then
  -- Leggio d'ottone: piede, colonna tornita, piano inclinato col canone.
  local lx = 15
  g.part()
  g.lathe { cx = lx, y0 = -18, y1 = 0, w = curve { { 0, 1.4 }, { 0.3, 1.2 }, { 0.38, 2.4 }, { 0.46, 1.2 }, { 0.84, 1.6 }, { 0.92, 4 }, { 1, 5.6 } }, ramp = K.BRASS, k = 0.02 }
  g.poly({ { lx - 7, -19 }, { lx + 8, -28 }, { lx + 10, -25 }, { lx - 5, -16 } }, K.WOOD, function(px, py) return 0.5 end)
  local function sheet(dx, dy, blank)
    g.poly({ { lx - 7 + dx, -21 + dy }, { lx + 5 + dx, -28.5 + dy }, { lx + 8 + dx, -25 + dy }, { lx - 4 + dx, -17.4 + dy } }, K.IVORY, function(px, py)
      local v = (py + 21 - dy) + (px - lx + 7 - dx) * 0.62
      if not blank and (floor(v) == 1 or floor(v) == 3) then return K.WINE, 0.62 end
      return K.IVORY, 0.86 - (px - lx) * 0.01
    end)
  end
  sheet(1, 1, true) sheet(0, 0)
  for i = 0, (p.notes or 3) do local nx = lx - 4 + i * 2.6 g.px(nx, -20 - i * 1.6 + (i % 2), "#0c0f1e") g.px(nx + 1, -20 - i * 1.6 + (i % 2), "#0c0f1e") end
  if p.strike then for i = 0, p.strike do g.fxp(lx - 5 + i, -18.5 - i * 0.62 + (i % 3 == 1 and -1 or 0), "#d0504a") end end
  -- Candela sul bordo.
  g.limb { x0 = lx + 9, y0 = -27, x1 = lx + 9, y1 = -31, r = 0.9, ramp = K.IVORY, k = 0.1 }
  g.fxp(lx + 9, -33 - (p.fl or 0), "#ffcf5c") g.fxp(lx + 9, -32, "#fffbe0") g.haze(lx + 9, -32, 5, 5, "#ffb04070", 0.7)
  end
  if p.talk then
    F.arm(g, { x0 = x - 6, y0 = -25 + b, x1 = x - 4, y1 = -14 + b, r = 2.3, r1 = 2.1, ramp = K.BLACK, cuff = K.IVORY, hand = K.SKIN, bend = -3, k = 0.12 })
    g.plate(x - 8, -17 + b, 7, 9, K.IVORY, 0.8, function(_, _, i, j) if i > 0 and i < 6 and j % 2 == 1 then return -0.3 end end)
    F.arm(g, { x0 = x + 7, y0 = -25 + b, x1 = x + 10, y1 = -20 + b + (p.beat or 0), r = 2.3, r1 = 2.1, ramp = K.BLACK, cuff = K.IVORY, hand = K.SKIN, bend = 2, bendy = 3, k = 0.12 })
    g.line(x + 12, -22 + b + (p.beat or 0), x + 14, -30 + b + (p.beat or 0), "#fffbe0") g.fxp(x + 14, -31 + b + (p.beat or 0), "#ffcf5c")
    return
  end
  -- Mano che regge il foglio o prova il canone; mano con la penna.
  if p.free then F.arm(g, { x0 = x - 5.4, y0 = -25 + b, x1 = p.free[1], y1 = p.free[2], r = 2.3, r1 = 2.1, ramp = K.BLACK, cuff = K.IVORY, hand = K.SKIN, bend = -3, bendy = 2, k = 0.12 }) end
  local pen = p.pen
  F.arm(g, { x0 = x + 6.4, y0 = -25 + b, x1 = pen[1], y1 = pen[2], r = 2.3, r1 = 2, ramp = K.BLACK, cuff = K.IVORY, hand = K.SKIN, bend = 0.6, bendy = 3.4, k = 0.12 })
  if not p.nopen then
    local px, py = pen[1] + 2, pen[2] - 1
    g.limb { x0 = px, y0 = py, x1 = px - 3, y1 = py - 9, r0 = 0.5, r1 = 1.7, ramp = K.IVORY, k = 0.22 } g.px(px + 1, py + 1, "#0c0f1e")
  end
  if p.ball then g.ball { cx = p.ball[1], cy = p.ball[2], rx = 2, ry = 1.8, mat = function(u, v) return K.IVORY, 0.14 - (hash(floor(u * 3), floor(v * 3)) > 0.5 and 0.3 or 0) end } end
  for _, n in ipairs(p.sing or {}) do F.note(g, n[1], n[2], n[3] and "#dba441" or "#ffe9a0", n[3] and "#7a5228" or "#dba441") end
end

local MAESTRO = {
  { pen = { 7, -21 }, free = { -12, -17 }, notes = 0, hy = 0.6, hx = 0.6 },
  { pen = { 9, -22 }, free = { -12, -17 }, notes = 1, hy = 0.8, hx = 0.6, fl = 1 },
  { pen = { 11, -23 }, free = { -12, -17 }, notes = 2, hy = 0.6, hx = 0.8 },
  { pen = { 13, -24 }, free = { -12, -17 }, notes = 3, hy = 0.6, hx = 1, fl = 1 },
  { pen = { 6, -19 }, free = { -16, -24 }, notes = 3, yaw = 0.3, closed = true, b = 0 },
  { pen = { 6, -19 }, free = { -19, -31 }, notes = 3, yaw = 0.15, closed = true, b = -1, sing = { { -22, -39 } }, fl = 1 },
  { pen = { 6, -19 }, free = { -17, -25 }, notes = 3, yaw = 0.25, closed = true, sing = { { -25, -43, 1 }, { -17, -37 } } },
  { pen = { 6, -19 }, free = { -21, -28 }, notes = 3, yaw = 0.1, closed = true, b = -1, sing = { { -20, -42, 1 }, { -28, -36 } }, fl = 1 },
  { pen = { 6, -19 }, free = { -13, -17 }, notes = 3, yaw = 0.05 },
  { pen = { 6, -19 }, free = { -13, -17 }, notes = 3, yaw = 0.9, fl = 1 },
  { pen = { 8, -21 }, free = { -12, -17 }, notes = 3, strike = 5, hy = 0.6, hx = 0.6 },
  { pen = { 12, -24 }, free = { -12, -17 }, notes = 3, strike = 12, hy = 0.6, hx = 1, fl = 1 },
  { pen = { 6, -23 }, nopen = true, free = { 2, -23 }, notes = -1, ball = { 7, -25 }, b = 1 },
  { pen = { 6, -19 }, free = { -18, -27 }, notes = -1, yaw = 0.2, ball = { -23, -34 }, fl = 1 },
  { pen = { 6, -19 }, free = { -15, -20 }, notes = -1, yaw = 0.35, ball = { -29, -10 } },
  { pen = { 6, -19 }, free = { -12, -17 }, notes = -1, yaw = 0.55, hy = 0.4, b = 1 },
  { talk = true, yaw = 0.12 }, { talk = true, yaw = 0.12, mouth = true, b = 1, beat = -2 }, { talk = true, yaw = 0.12, b = 1, beat = -1 }, { talk = true, yaw = 0.12, blink = true },
}

-- ─── Custode dell'Organo ────────────────────────────────────────────────
-- Velo viola, volto in ombra con due luci. Le canne smontate stanno nella loro rastrelliera, a sinistra.
local PIPES = { { -32, 26, 2.2 }, { -26, 34, 2.5 }, { -19, 43, 3 } }
local function custode(g, p)
  local b = p.b or 0
  local st = p.talk and 0 or -9        -- in piedi sullo sgabello
  local veil = function(u, t) return K.ROSE, -0.1 - 0.2 * max(0, sin(u * 6 + t * 3)) ^ 2 end
  if not p.talk or p.scene then
    -- Rastrelliera e canne d'ottone; quella che accorda si accende quando è giusta.
    for i, q in ipairs(PIPES) do
      local x, h, r = q[1], q[2], q[3]
      local lit = i == 3 and (p.lit or 0) or 0
      g.lathe { cx = x, y0 = -h, y1 = -9, w = function() return r end, mat = function(u, t) return K.GOLD, lit - 0.1 + (t < 0.05 and 0.3 or 0) + ((i == 3 and abs(t - (p.ring or 0.16)) < 0.045) and 0.3 or 0) end }
      -- Bocca della canna e piede a cono.
      g.plate(floor(x - 1), -13, 3, 2, K.GOLD, 0.02) g.line(x - 1, -14, x + 1, -14, "#ffe9a0")
      g.lathe { cx = x, y0 = -9, y1 = -2, w = function(t) return r * (1 - t * 0.7) end, ramp = K.GOLD, k = -0.16 + lit }
    end
    g.plate(-36, -7, 22, 2, K.WOOD, 0.56, function(_, _, i, j) return j == 1 and -0.24 or 0 end) g.plate(-36, -2, 22, 3, K.WOOD, 0.44, function(_, _, i, j) return j == 0 and 0.16 or -0.1 end)
    for _, x in ipairs { -36, -15 } do g.plate(x, -24, 2, 24, K.WOOD, 0.44) end g.plate(-36, -24, 22, 1, K.WOOD, 0.4)
    -- Sgabello.
    for _, l in ipairs { { -5, -8 }, { 6, 9 }, { 0, 0 } } do g.limb { x0 = l[1], y0 = -8, x1 = l[2], y1 = 0, r = 1, ramp = K.WOOD, k = -0.06 } end
    g.lathe { cx = 0.5, y0 = -9, y1 = -7, w = function() return 8 end, ramp = K.WOOD, k = 0.12 }
  end
  F.shoes(g, 0.5, 2.6, 0, K.PLUM, 1.4)
  g.part()
  local lean = p.lean or 0
  F.robe(g, { x = 0.5, y0 = -26 + b + st, y1 = -1 + st, w0 = 7, w1 = 8.8, waist = 6, waistAt = 0.4, lean = lean, ramp = K.ROSE, n = 6, fold = 0.22, k = -0.12, hem = K.GOLD, hemh = 0.05, mat = function(u, t)
    if t > 0.38 and t < 0.44 then return K.GOLD, 0 end
    if p.talk and t > 0.12 and t < 0.36 then
      -- Pettorale con cinque canne.
      local q = floor((u + 0.8) * 5)
      if abs(u) < 0.62 and q % 2 == 0 and t < 0.36 - abs(u) * 0.2 then return K.GOLD, 0.14 end
    end
  end })
  -- Mazzo di chiavi alla cintura.
  local kx = p.talk and 5 or 6
  g.line(kx, -15 + st, kx + 1, -11 + st + (p.sw or 0), "#dba441") g.line(kx + 2, -15 + st, kx + 3, -12 + st, "#ac7c30") g.px(kx + 2, -11 + st + (p.sw or 0), "#ffe9a0")
  local hx, hy = 0.5 + lean * 1.2 + (p.hx or 0), -31 + b + st + (p.hy or 0)
  if p.talk then
    F.arm(g, { x0 = -6, y0 = -22 + b, x1 = -8, y1 = -15 + b, r = 2.3, r1 = 2, ramp = K.ROSE, cuff = K.GOLD, hand = K.PALE, bend = -2, k = -0.06 })
    -- Diapason in una mano, martelletto nell'altra.
    g.line(-9, -17 + b, -9, -20 + b, "#dba441") g.line(-11, -26 + b, -11, -21 + b, "#ffcf5c") g.line(-7, -26 + b, -7, -21 + b, "#dba441") g.line(-10, -20 + b, -8, -20 + b, "#dba441")
    F.arm(g, { x0 = 7, y0 = -22 + b, x1 = 8, y1 = -14 + b, r = 2.3, r1 = 2, ramp = K.ROSE, cuff = K.GOLD, hand = K.PALE, bend = 2, k = -0.08 })
    g.line(9, -13 + b, 13, -19 + b, "#925e38") g.limb { x0 = 11.5, y0 = -21 + b, x1 = 15, y1 = -19 + b, r = 1.3, ramp = K.BRASS, k = 0.1 }
    g.ball { cx = hx, cy = hy, rx = 5.6, ry = 6.4, k = -0.3, ramp = K.PLUM }
    for _, d in ipairs { -3, 1 } do for a = 0, 1 do g.px(hx + d + a, hy, p.blink and "#34203e" or "#ffe9a0") if not p.blink then g.fxp(hx + d + a, hy, "#ffe9a0") end end end
    if p.mouth then g.px(hx - 0.5, hy + 4, "#785074") g.px(hx + 0.5, hy + 4, "#785074") end
    g.lathe { cx = hx, y0 = hy - 8.4, y1 = hy + 10, w = curve { { 0, 0.8 }, { 0.12, 4 }, { 0.36, 7.4 }, { 0.6, 7 }, { 1, 9.4 } }, mat = function(u, t)
      if t > 0.2 and t < 0.76 and abs(u) < 0.98 * sin((t - 0.2) / 0.56 * PI) ^ 0.5 then return nil end
      if t > 0.16 and t < 0.8 and abs(u) < 1.2 * sin((t - 0.16) / 0.64 * PI) ^ 0.5 then return K.GOLD, 0.04 end
      if t > 0.92 then return K.GOLD, -0.1 end
      return veil(u, t)
    end }
    return
  end
  -- Di spalle: il braccio col martelletto, poi quello che tiene la canna, poi il velo.
  if p.far then F.arm(g, { x0 = -5 + lean, y0 = -22 + b + st, x1 = p.far[1], y1 = p.far[2], r = 2.3, r1 = 1.9, ramp = K.ROSE, cuff = K.GOLD, hand = K.PALE, bend = -1, bendy = 2, k = -0.06 }) end
  if p.ham then
    local mx, my = p.ham[1], p.ham[2]
    F.arm(g, { x0 = -4 + lean, y0 = -21 + b + st, x1 = mx, y1 = my, r = 2.3, r1 = 1.9, ramp = K.ROSE, cuff = K.GOLD, hand = K.PALE, bend = 0, bendy = 3, k = -0.02 })
    local a = p.ham[3]
    local ex, ey = mx - cos(a) * 6, my - sin(a) * 6
    g.limb { x0 = mx - 1, y0 = my, x1 = ex, y1 = ey, r = 0.7, ramp = K.WOOD, k = 0.16 }
    g.limb { x0 = ex - sin(a) * 2, y0 = ey + cos(a) * 2, x1 = ex + sin(a) * 2, y1 = ey - cos(a) * 2, r = 1.3, ramp = K.BRASS, k = 0.14 }
  end
  -- Spalle, poi il velo che scende sulla schiena.
  g.lathe { cx = 0.5 + lean, y0 = -25 + b + st, y1 = -13 + b + st, w = curve { { 0, 4.4 }, { 0.16, 7.4 }, { 0.5, 7.4 }, { 1, 6.2 } }, mat = function(u, t) return K.ROSE, -0.14 + F.folds(u, t, 6, 0.16) end }
  g.lathe { cx = function(t) return hx * (1 - t) + (0.5 + lean * 0.6) * t end, y0 = hy - 7.4, y1 = hy + 18, w = curve { { 0, 1.6 }, { 0.08, 4.4 }, { 0.22, 6.2 }, { 0.36, 5.6 }, { 0.44, 4.4 }, { 0.6, 5.4 }, { 1, 5.8 } }, mat = function(u, t)
    if t > 0.92 and floor((u + PI) * 5) % 2 == 0 then return nil end
    if t > 0.85 and t < 0.92 then return K.GOLD, -0.04 end
    if t > 0.4 and t < 0.45 then return K.GOLD, -0.1 end
    if (abs(u) < 0.1 and t > 0.5 and t < 0.76) or (abs(t - 0.58) < 0.02 and abs(u) < 0.36) then return K.GOLD, 0.1 end
    return K.ROSE, 0.06 - 0.24 * max(0, sin(u * 6 + t * 3)) ^ 2
  end }
  if p.hit then local x, y = PIPES[3][1] + 3, p.hit for _, d in ipairs { { 0, -3 }, { 3, -2 }, { -3, -2 }, { 3, 2 }, { 1, 3 } } do g.fxp(x + d[1], y + d[2], "#fffbe0") g.fxp(x + d[1] * 1.6, y + d[2] * 1.6, "#ffcf5c") end end
  if p.wave then for k = 0, 2 do local r = p.wave + k * 3 for a = -5, 5 do local q = PI + a * 0.16 g.fxp(PIPES[3][1] - 2 + cos(q) * r, -33 + sin(q) * r * 1.2, k == 0 and "#ffe9a0" or (k == 1 and "#dba441c0" or "#ac7c3080")) end end end
  if p.note then F.note(g, p.note[1], p.note[2], "#ffe9a0", "#dba441") end
  if (p.lit or 0) > 0 then g.haze(PIPES[3][1], -30, 7, 14, "#ffcf5c60", 0.7) end
end

local CUSTODE = {
  { ham = { -10, -27, 0.9 }, lean = -0.4 },
  { ham = { -12, -28, 0.1 }, lean = -0.8, hit = -28, hx = -0.4 },
  { ham = { -9, -27, 0.8 }, lean = -0.6, wave = 4 },
  { far = { -14, -24 }, lean = -2.6, hx = -2.4, hy = 1, wave = 6, sw = 1 },
  { far = { -14, -24 }, lean = -2.8, hx = -2.6, hy = 1.2, wave = 9 },
  { far = { -14, -24 }, lean = -2.8, hx = -2.6, hy = 1.2 },
  { far = { -15, -35 }, lean = -1, hx = -1, hy = -0.6 },
  { far = { -15, -33 }, lean = -1, hx = -1, hy = -0.4, ring = 0.22 },
  { ham = { -10, -27, 0.9 }, lean = -0.4, ring = 0.22, sw = 1 },
  { ham = { -12, -28, 0.1 }, lean = -0.8, hit = -28, hx = -0.4, ring = 0.22 },
  { far = { -14, -24 }, lean = -2.6, hx = -2.4, hy = 1, ring = 0.22, lit = 0.24, wave = 5 },
  { far = { -14, -24 }, lean = -2.6, hx = -2.4, hy = 0.8, ring = 0.22, lit = 0.3, wave = 8, note = { -27, -47 } },
  { talk = true }, { talk = true, mouth = true, b = 1 }, { talk = true, b = 1, sw = 1 }, { talk = true, blink = true },
}

-- ─── Campanara ──────────────────────────────────────────────────────────
-- La mano segue la campana (0 corda in alto, 8 in basso): stessa formula di SagratoView.hand_y, contata dai piedi.
local SWING = 22 * PI / 180
function M.hand(i) return -24 + floor(11 * sin((i - 4) / 4 * SWING) / sin(SWING) + 0.5) end
local function campanara(g, p)
  local i = p.i
  local hy = M.hand(i)
  local b = ({ -2, -1, 0, 0, 0, 1, 2, 3, 4 })[i + 1]
  local lean = ({ 1.6, 1, 0.4, 0, 0, 0, 0.6, 1.4, 2 })[i + 1]
  F.shoes(g, 0.5, 4.2, 0, K.HAIR, 1.9)
  F.robe(g, { x = 0.5, y0 = -14 + b, y1 = -1.4, w0 = 8, w1 = i >= 6 and 10.6 or 9.6, ramp = K.PLUM, n = 6, fold = 0.24, k = -0.02, hem = K.WINE, hemh = 0.12 })
  if p.talk then g.limb { x0 = 13, y0 = -56, x1 = 13, y1 = 0, r = 0.9, butt = true, mat = function(s) return K.HABIT, floor(s * 28) % 2 == 0 and 0.2 or 0 end } end
  -- Busto largo: camicia ruggine e corpetto di cuoio allacciato.
  F.robe(g, { x = 0.5, y0 = -26 + b, y1 = -10 + b * 0.6, w0 = 9, w1 = 8.4, waist = 7.8, waistAt = 0.7, lean = lean, yaw = 0.3, ramp = K.WINE, n = 5, fold = 0.12, k = 0.04, mat = function(u, t)
    if t > 0.8 then return K.HAIR, (abs(u) < 0.16) and 0.5 or 0.06 end
    if t > 0.26 and abs(u) < 1.3 then
      if abs(u) < 0.2 then return K.IVORY, floor(t * 16) % 2 == 0 and -0.1 or -0.34 end
      return K.WOOD, -0.06
    end
  end })
  local hx, hhy = 0.5 + lean * 1.4, -31 + b
  -- Braccio lontano, con la manica rimboccata.
  local function arm(x0, y0, h, k, bx, by)
    local x1 = 12.6
    local mx, my = (x0 + x1) / 2 + bx, (y0 + h) / 2 + by
    g.limb { x0 = x0, y0 = y0, x1 = mx, y1 = my, r0 = 3, r1 = 2.4, k = k, mat = function(s) return s < 0.55 and K.WINE or K.SKIN, s > 0.45 and s < 0.6 and 0.14 or 0 end }
    g.limb { x0 = mx, y0 = my, x1 = x1, y1 = h, r0 = 2.4, r1 = 1.7, k = k, same = true, ramp = K.SKIN }
    g.ball { cx = x1 + 0.6, cy = h, rx = 2.1, ry = 2, ramp = K.SKIN, k = 0.12 + k }
    g.line(x1 + 0.6, h + 1, x1 + 2, h + 1, "#ac6e60")
  end
  arm(-6 + lean, -22 + b, hy + 5, -0.04, 1.4, 4)
  F.head(g, { x = hx, y = hhy, r = 5.6, ry = 5.9, yaw = 0.42, ramp = K.SKIN, k = 0.14, eyes = (p.blink or i == 8) and "closed" or "open", eye = "#1c1420", iris = "#683e28", brow = "#38222a", look = i <= 1 and -1 or 0 })
  local mx = floor(hx + 2.6)
  if p.mouth or i >= 7 then g.px(mx, hhy + 3, "#3a2034") g.px(mx + 1, hhy + 3, "#3a2034") else g.line(mx - 1, hhy + 3, mx + 1, hhy + 3, "#ac6e60") end
  g.px(hx - 1, hhy + 2, "#d0504a", true) g.px(mx + 3, hhy + 2, "#d0504a", true)
  -- Capelli che scappano dal fazzoletto annodato sulla nuca.
  g.lathe { cx = hx, y0 = hhy - 7, y1 = hhy + 3, yaw = 0.42, w = curve { { 0, 3 }, { 0.3, 6 }, { 1, 6 } }, mat = function(u, t)
    if t > 0.42 and abs(u) < 1.1 then return nil end
    if t > 0.36 and t < 0.5 and abs(u) < 1.4 then return K.HAIR, 0.1 end
    return K.WINE, 0.1 - 0.18 * max(0, sin(u * 4 + t * 6)) ^ 2 + (hash(floor(u * 5), floor(t * 5)) > 0.8 and 0.2 or 0)
  end }
  for k = 0, 1 do g.limb { x0 = hx - 5.4, y0 = hhy + 1, x1 = hx - 8 - k, y1 = hhy + 4 + k * 3 - (i >= 6 and 3 or 0), r0 = 1.4, r1 = 0.8, ramp = K.WINE, k = 0.02 } end
  arm(7 + lean, -22 + b, hy + 1, 0.06, 1, 3)
end
local CAMPANARA = {}
for i = 0, 8 do CAMPANARA[i + 1] = { i = i } end
for _, q in ipairs { {}, { mouth = true }, {}, { blink = true } } do q.i, q.talk = 4, true CAMPANARA[#CAMPANARA + 1] = q end

-- ─── Fogli ──────────────────────────────────────────────────────────────
-- loop: coppie fotogramma, millisecondi. Le pause lunghe sono il respiro: si guarda, si ascolta, si pensa.
local plane = { 0, 130, 1, 90, 2, 170, 3, 130 }
local function join(...) local o = {} for _, l in ipairs { ... } do for _, v in ipairs(l) do o[#o + 1] = v end end return o end
M.NPC = {
  maestro = { draw = maestro, poses = MAESTRO, talk = 16, loop = { 0, 260, 1, 220, 0, 160, 1, 300, 2, 240, 3, 520, 4, 380, 5, 380, 6, 380, 7, 380, 6, 380, 5, 380, 4, 500, 8, 260, 9, 260, 8, 260, 9, 420, 10, 160, 11, 520, 12, 480, 13, 110, 14, 110, 15, 1700 } },
  liutaio = { draw = liutaio, poses = LIUTAIO, talk = 11, loop = join(plane, plane, plane, plane, { 4, 420, 5, 140, 6, 320 }, { 7, 900, 8, 1500, 7, 500 }, { 9, 320, 10, 200, 9, 260, 10, 900 }, plane, plane, plane, { 0, 700 }) },
  custode = { draw = custode, poses = CUSTODE, talk = 12, loop = { 0, 700, 1, 110, 2, 240, 3, 260, 4, 320, 5, 1300, 6, 520, 7, 700, 8, 520, 9, 110, 10, 420, 11, 1500, 5, 900 } },
  archivista = { draw = archivista, poses = ARCHIVISTA, talk = 13, loop = { 0, 420, 1, 300, 0, 260, 1, 340, 2, 260, 3, 260, 4, 620, 5, 420, 6, 1100, 7, 160, 6, 900, 7, 160, 6, 800, 8, 220, 9, 220, 8, 260, 10, 420, 4, 360, 3, 240, 2, 240, 11, 600, 12, 520, 11, 420, 12, 700 } },
  campanara = { draw = campanara, poses = CAMPANARA, talk = 9, loop = { 4, 1000 } },
}
M.IDS = { "maestro", "liutaio", "custode", "archivista", "campanara" }
-- `turn`: le stesse pose del dialogo, ma nella sala, con attorno gli attrezzi del mestiere.
for id, n in pairs(M.NPC) do
  if id ~= "campanara" then
    n.turn = #n.poses
    for i = 1, 4 do
      local q = {}
      for k, v in pairs(n.poses[n.talk + i]) do q[k] = v end
      q.scene, q.bare, q.violin = true, nil, id == "liutaio" and "bench" or nil
      n.poses[#n.poses + 1] = q
    end
  end
end
function M.image(id, f) local g = cell() M.NPC[id].draw(g, M.NPC[id].poses[f + 1]) return g.image() end

if not SAGRATO_NPC_LIB then
  local only = app.params.only
  local js = {}
  for _, id in ipairs(M.IDS) do
    local n = M.NPC[id]
    js[#js + 1] = string.format('    "%s": { "talk": %d, "turn": %d, "loop": [%s] }', id, n.talk, n.turn or n.talk, table.concat(n.loop, ", "))
    if not only or only == id then
      local s = Image(M.W * #n.poses, M.H, ColorMode.RGB)
      for f = 0, #n.poses - 1 do s:drawImage(M.image(id, f), Point(f * M.W, 0)) end
      s:saveAs(OUT .. "npc_" .. id .. ".png")
    end
  end
  local fh = io.open(OUT .. "npcs.json", "w")
  fh:write(string.format('{\n  "w": %d, "h": %d, "foot": %d,\n  "npc": {\n%s\n  }\n}\n', M.W, M.H, M.FOOT, table.concat(js, ",\n")))
  fh:close()
  print("personaggi del Sagrato: ok")
end
return M
