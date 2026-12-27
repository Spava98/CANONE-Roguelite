-- Il Gran Bibliotecario (docs/plan/boss-redesign.md §14), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Altissimo e curvo; toga viola fatta di schede di catalogo, gli occhiali tondi dell'Archivista senza occhi, un dito dove
-- dovrebbe esserci la bocca: la bocca non c'è, sotto c'è un foglio bianco. Celle 96×112: x = 0 al centro, y = 0 i piedi, 6 px sotto.
-- Tre forme: 1 toga chiusa e registro sotto il braccio, 2 lampada verde in mano, 3 dito abbassato e toga che si sfoglia.
-- Esce: art/aseprite/bosses/bibliotecario_gd.aseprite, godot/assets/anim/boss2_bibliotecario.png + .json
--       godot/assets/anim/bibliotecario_fx.png     16×12: sei parole, le stesse nella riga che ripassa; sotto, scheda e voce (8×8)
--       godot/assets/anim/bibliotecario_lamp.png   24×32: la lampada verde da sola
--       godot/assets/anim/bibliotecario_book.png   32×32 ×8: libro della Confisca chiuso ×2, incrinato, spaccato, che si apre ×4

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, lerp, curve = K.hash, K.lerp, K.curve
local FW, FH, FOOT = 96, 112, 6
local PAPER, WOOD, BRASS, IRON, GOLD, VERD, MARBLE = K.IVORY, K.WOOD, K.BRASS, K.BLACK, K.GOLD, K.VERD, K.MARBLE
local TOGA = K.ramp { "#0e0a1c", "#1e1638", "#32265a", "#4a3a80", "#6a55a8", "#907acc", "#c0b0ec" }
local WAX = K.ramp { "#2a2434", "#544a5a", "#867a80", "#b8aca4", "#dcd2c0", "#f4ecd8", "#fffbec" }
local INK2, INK3, BLUE, LIGHT = "#1a2a58", "#28427e", "#6fd6ff", "#d2f4ff"

-- ─── Pezzi ──────────────────────────────────────────────────────────────

-- Toga: schede cucite a scaglie, col bordo più chiaro e ogni tanto un'etichetta d'avorio. `loose` 0–1: quante mancano.
local function cards(yaw, loose, n)
  return function(u, t)
    local rows = 9
    local r = floor(t * rows)
    local ft = t * rows - r
    local uu = (u - (yaw or 0)) * 2.1 + (r % 2) * 0.5 + 20
    local c = floor(uu)
    local fu = uu - c
    local fold = F.folds(u, t, n or 5, 0.14)
    if loose > 0 and hash(c * 3.7, r * 1.9, 5) < loose * (0.12 + t * 0.55) then return TOGA, -0.42 + fold end
    if ft > 0.84 then return TOGA, -0.2 + fold end
    if fu < 0.08 then return TOGA, -0.16 + fold end
    if hash(c, r, 2) > 0.6 and ft > 0.3 and ft < 0.62 and fu > 0.24 and fu < 0.76 then return PAPER, -0.16 + fold end
    return TOGA, (ft < 0.16 and 0.16 or 0.03) + fold + (hash(c, r, 9) - 0.5) * 0.1
  end
end
-- Mano di cera, dita lunghe; `point` tiene l'indice teso verso `a`.
local function hand(g, x, y, a, point, open)
  g.ball { cx = x, cy = y, rx = 2.5, ry = 2.3, ramp = WAX, k = 0.06 }
  if open then for q = -1, 2 do local b = a + (q - 0.5) * 0.42 g.limb { x0 = x, y0 = y, x1 = x + cos(b) * 7, y1 = y + sin(b) * 7, r0 = 1.1, r1 = 0.8, ramp = WAX, k = 0.08, same = q > -1 } end
  elseif point then g.limb { x0 = x, y0 = y, x1 = x + cos(a) * 6.4, y1 = y + sin(a) * 6.4, r0 = 1.2, r1 = 0.95, ramp = WAX, k = 0.18 } end
end
local function arm(g, x0, y0, x1, y1, bend, bendy, k)
  F.arm(g, { x0 = x0, y0 = y0, x1 = x1, y1 = y1, r = 4, r1 = 3, ramp = TOGA, cuff = PAPER, bend = bend, bendy = bendy, k = k or 0 })
end
-- Registro: chiuso sotto il braccio o aperto; `lift` pagine che si alzano.
local function register(g, x, y, open, f)
  if not open then
    g.plate(x - 5, y - 8, 11, 15, K.WINE, 0.46, function(_, _, i, j) if i > 8 then return PAPER, j % 2 == 0 and 0.2 or 0 end if i == 1 or j == 2 or j == 12 then return GOLD, -0.06 end end)
    return
  end
  for s = -1, 1, 2 do g.poly({ { x, y }, { x + s * 11, y - 4 }, { x + s * 11, y + 4 }, { x, y + 8 } }, PAPER, function(px, py) return 0.86 - (s > 0 and 0.12 or 0) - ((floor(py) % 2 == 0 and abs(px - x) > 2 and abs(px - x) < 9 and hash(px, py) > 0.3) and 0.34 or 0) end) end
  g.line(x - 11, y + 5, x, y + 9, "#6c1a34") g.line(x, y + 9, x + 11, y + 5, "#6c1a34")
  if f then g.poly({ { x, y + 1 }, { x + cos(f) * 10, y - sin(f) * 9 }, { x + cos(f) * 10, y - sin(f) * 9 + 7 }, { x, y + 8 } }, PAPER, function() return 0.95 end) end
end
-- Lampada da banco col paralume verde; `on` accesa.
local function lamp(g, x, y, on, smoke, f)
  g.lathe { cx = x, y0 = y - 6, y1 = y + 5, w = curve { { 0, 1.1 }, { 0.8, 1.1 }, { 1, 3.6 } }, ramp = BRASS, k = 0.1 }
  g.lathe { cx = x, y0 = y - 14, y1 = y - 6, w = curve { { 0, 2.8 }, { 0.5, 6 }, { 1, 7.4 } }, mat = function(_, t) if t > 0.86 then return BRASS, 0.16 end return VERD, on and 0.3 + t * 0.2 or 0.02 end }
  if on then for i = -5, 5 do g.fxp(x + i, y - 5, abs(i) < 3 and "#fffbe0" or "#ffe9a0") end for i = -3, 3 do g.fxp(x + i, y - 4, "#ffe27a") end end
  if smoke then for q = 0, 3 do local k = ((f or 0) / 6 + q / 4) % 1 g.haze(x + sin(k * 6 + q) * 2, y - 15 - k * 13, 2 + k * 3, 1.6 + k * 2, "#8a8aa0a0", 1 - k * 0.6) end end
end
-- Il foglio dov'era il dito: `ink` 0–1 quanti segni ci sono, `lit` acceso.
local function sheet(g, x, y, w, h, ink, lit)
  g.plate(x - w / 2, y, w, h, PAPER, lit and 1 or 0.86, function(_, _, i, j)
    if j % 2 == 1 and i > 0 and i < w - 1 and hash(i, j, floor(ink * 9)) < ink then return K.NAVY, lit and -0.5 or -0.4 end
  end)
end

-- P: view s|n|e, lean, dy (abbassato), hx hy (testa), sway, step (−1..1 gonna), l r = mani {x, y, angolo, gesto}, bl br = gomiti,
--    finger (il braccio destro sta alle labbra), reg {x, y, aperto, pagina}, lamp {x, y, accesa, fumo}, sheet {ink, acceso, alto}, loose, tilt, f
local function man(g, P)
  local view = P.view or "s"
  local lean, dy = P.lean or 0, P.dy or 0
  local yaw = view == "e" and 0.75 or (P.yaw or 0)
  local top = -58 + dy
  local st, sway = P.step or 0, P.sway or 0
  local back = view == "n"
  -- Scarpe che spuntano dall'orlo.
  if view == "e" then
    g.limb { x0 = -2 + st * 5, y0 = -1 - max(0, st), x1 = 3 + st * 5, y1 = -0.6 - max(0, st), r = 1.9, ramp = IRON, k = 0.1 }
    g.limb { x0 = -2 - st * 5, y0 = -1 - max(0, -st), x1 = 3 - st * 5, y1 = -0.6 - max(0, -st), r = 1.9, ramp = IRON }
  else for _, s in ipairs { -1, 1 } do g.limb { x0 = s * 4 - 0.6, y0 = -0.8 - max(0, st * s) * 1.5, x1 = s * 4.4, y1 = -0.4 - max(0, st * s) * 1.5, r = 2, ramp = IRON, k = 0.1 } end end
  local L, R = P.l or { -9, -22, 1.6 }, P.r or { 9, -22, 1.6 }
  local sx = view == "e" and 5 or 9
  local function draw(side, q)
    local s = side == "l" and -1 or 1
    arm(g, lean + s * sx, top + 9, q[1], q[2], (side == "l" and P.bl or P.br) or s * 3, 2, s > 0 and -0.03 or 0.02)
    hand(g, q[1], q[2], q[3] or 1.6, q[4] == "point", q[4] == "open")
  end
  if back then draw("l", L) draw("r", R) if P.lamp then lamp(g, table.unpack(P.lamp)) end end
  if view == "e" then draw("l", L) end
  -- La toga, stretta e lunghissima, con lo strascico.
  F.robe(g, { x = 0, y0 = top, y1 = -1, w0 = 11, w1 = 15, waist = 8.6, waistAt = 0.42, ramp = TOGA, sway = sway + st * 1.2, lean = lean, k = 0.05, hem = PAPER, hemh = 0.035, mat = cards(yaw, P.loose or 0) })
  -- Stola d'avorio con le targhette d'ottone.
  if not back then for _, s in ipairs { -1, 1 } do
    if not (view == "e" and s < 0) then
      local ax = lean + s * 3.4 + (view == "e" and 3 or 0)
      g.limb { x0 = ax, y0 = top + 5, x1 = ax * 0.4 + s * 3, y1 = -22 + dy * 0.4, r0 = 1.7, r1 = 2, butt = true, mat = function(q) if floor(q * 9) % 3 == 2 then return BRASS, 0.06 end return PAPER, -0.12 end }
    end
  end end
  -- Collo proteso: la testa sta avanti e in basso, più delle spalle.
  local hx, hy = lean * 1.3 + (P.hx or 0) + (view == "e" and 7 or 0), top - 4 + (P.hy or 0)
  g.limb { x0 = lean, y0 = top + 3, x1 = hx * 0.9, y1 = hy + 5, r0 = 4.4, r1 = 3, ramp = WAX, k = -0.16 }
  -- Collare largo di schede bianche.
  g.lathe { cx = lean * 1.05 + (view == "e" and 2 or 0), y0 = top + 1, y1 = top + 6, w = curve { { 0, 6 }, { 1, 11.4 } }, mat = function(u, t) return PAPER, (floor((u + 6) * 3.4) % 2 == 0 and -0.02 or -0.2) - (t > 0.8 and 0.1 or 0) end }
  if P.reg and not P.reg.front then register(g, table.unpack(P.reg)) end
  -- Testa lunga di cera, ciocche bianche ai lati, zucchetto viola.
  local hyaw = view == "e" and 0.8 or (P.hyaw or 0)
  if back then
    g.ball { cx = hx, cy = hy, rx = 6.6, ry = 8, mat = function(u, v) if v > 0.7 then return WAX, -0.06 end return MARBLE, 0.02 - 0.2 * max(0, sin(u * 8 + v * 3)) ^ 2 end }
  else
    g.ball { cx = hx, cy = hy, rx = 6.4, ry = 8.4, yaw = hyaw, k = 0.12, mat = function(u, v)
      if abs(u) > 1.05 and v > -0.7 and v < 0.6 then return MARBLE, 0.04 - 0.2 * max(0, sin(u * 7 + v * 4)) ^ 2 end
      return WAX, (v > 0.1 and abs(abs(u) - 0.6) < 0.2) and -0.12 or 0
    end }
    local ex = floor(hx + sin(hyaw) * 3.4 + 0.5)
    local ey = floor(hy - 0.5)
    g.limb { x0 = ex - 0.4, y0 = ey + 1, x1 = ex + sin(hyaw) * 2, y1 = ey + 4.2, r = 1.1, ramp = WAX, k = 0.24, same = true }
    -- Occhiali tondi: lenti piene di luce, senza niente dietro.
    for _, d in ipairs(view == "e" and { 0 } or { -6, 1 }) do
      for i = 0, 4 do for j = 0, 4 do
        local q = (i - 2) ^ 2 + (j - 2) ^ 2
        if q <= 5 then g.px(ex + d + i, ey - 2 + j, q >= 4 and (j < 2 and "#ffcf5c" or "#ac7c30") or (P.dim and "#4e7484" or (i + j < 4 and "#f6fbe6" or "#a8d8d8"))) end
      end end
    end
    if view ~= "e" then g.px(ex, ey - 1, "#dba441") end
    if P.sheet then sheet(g, hx + sin(hyaw) * 3, hy + 4, 8, P.sheet[3] or 6, P.sheet[1], P.sheet[2]) end
  end
  g.lathe { cx = hx, y0 = hy - 11, y1 = hy - 4.4, w = curve { { 0, 1.4 }, { 0.3, 5 }, { 1, 6.7 } }, mat = function(_, t) if t > 0.8 then return GOLD, -0.04 end return TOGA, 0.04 end }
  g.px(hx, hy - 12, "#dba441")
  if P.lamp and not back and P.lamp.behind then lamp(g, table.unpack(P.lamp)) end
  if not back then
    if view ~= "e" then draw("l", L) end
    if P.reg and P.reg.front then register(g, table.unpack(P.reg)) end
    if P.lamp and not P.lamp.behind then lamp(g, table.unpack(P.lamp)) end
    if P.finger then
      -- L'indice sta dritto davanti al viso, dove ci sarebbe la bocca.
      local fx, fy = hx + sin(hyaw) * 4 + (P.fx or 0), hy + 9 + (P.fy or 0)
      arm(g, lean + sx, top + 9, fx + 2.4, fy + 1, 5, 6, 0.06)
      hand(g, fx + 0.6, fy, -PI / 2, true)
    else draw("r", R) end
  end
  -- Schede che si staccano e girano nell'aria.
  if (P.loose or 0) > 0 and not P.still then
    local n = floor(3 + P.loose * 9)
    for q = 1, n do
      local k = ((P.f or 0) / 8 + hash(q, 1)) % 1
      local x, y = (hash(q, 2) - 0.5) * 34 + sin(k * 6 + q) * 5, -8 - hash(q, 3) * 40 - k * 16
      if abs(x) > 9 then for i = 0, 2 do for j = 0, 1 do g.fxp(x + i, y + j + (i == 2 and k > 0.5 and 1 or 0), (q % 3 == 0) and "#907acc" or (j == 0 and "#f1e6c0" or "#b49a80")) end end end
    end
  end
end

-- ─── Animazioni ──────────────────────────────────────────────────────────

local ANIMS = {}
local function add(name, n, ms, fn)
  local fr = {}
  for i = 0, n - 1 do local g = F.cell(FW, FH, { foot = FOOT, amp = 0.5 }) fn(g, i, n > 1 and i / (n - 1) or 0) fr[#fr + 1] = g.image() end
  ANIMS[#ANIMS + 1] = { name = name, frames = fr, ms = ms }
end
local function ease(k) return k * k * (3 - 2 * k) end
local function mix2(a, b, k) return { lerp(a[1], b[1], k), lerp(a[2], b[2], k), a[3] and lerp(a[3], b[3], k), k > 0.5 and b[4] or a[4] } end
local LOW = { 11, -24, 1.7 }
local HOLD = { -10, -28, 0.4 }           -- la mano che tiene il registro al fianco
local LAMP = { -19, -40, -1.2 }          -- la mano che tiene la lampada davanti a sé
local function rest(form, P)
  P.loose = P.loose or (form == 2 and 0.12 or (form == 3 and 0.5 or 0))
  if form == 1 then P.l = P.l or HOLD P.reg = P.reg or { -14, -25 + (P.dy or 0) * 0.5, false, front = true }
  elseif form == 2 then P.l = P.l or LAMP P.lamp = P.lamp or { P.l[1] - 1, P.l[2] - 5, true } end
  if form == 3 then P.sheet = P.sheet or { 0.3, true } P.l = P.l or { -13, -22, 1.8, "open" } P.r = P.r or { 13, -22, 1.4, "open" }
  elseif P.finger == nil then P.finger = true end
  return P
end
local function breath(i, n) return sin(i / n * 2 * PI) end

for form = 1, 3 do
  local p = "f" .. form .. "_"
  add(p .. "idle", 8, 170, function(g, i)
    local b = breath(i, 8)
    man(g, rest(form, { dy = b * 0.8, hy = b * 0.6 + 1, lean = form == 3 and 0 or -1, sway = b * 0.8, f = i }))
  end)
  if form < 3 then
    -- Passo calmissimo: la toga ondeggia, il dito non si muove dalle labbra.
    for _, v in ipairs { "s", "n", "e" } do add(p .. "passo_" .. v, 8, 120, function(g, i)
      local q = i / 8 * 2 * PI
      local P = { view = v, step = sin(q), dy = abs(cos(q)) * 1.4, hy = 1 + abs(sin(q)) * 0.6, sway = v == "e" and -4 + sin(q) or sin(q) * 1.6, lean = v == "e" and 3 or 0, f = i }
      if v == "n" then P.finger = false P.r = { 9, -44, -1.4 } P.l = form == 1 and { -9, -30, 1.6 } or { -17, -44, -1.4 } if form == 2 then P.lamp = { -18, -49, true } else P.reg = { -30, 30 } end
      elseif v == "e" then P.l = form == 1 and { -2, -30, 1.2 } or { 17, -42, -0.8 } if form == 2 then P.lamp = { 18, -47, true, behind = true } else P.reg = { -5, -28, false, front = true } end end
      man(g, rest(form, P))
    end) end
    -- Zitto: si china verso di te e il dito sale davanti alle lenti.
    add(p .. "cast_zitto", 6, 110, function(g, i, k)
      k = ease(k)
      man(g, rest(form, { dy = 5 * k, lean = -1 + 3 * k, hy = 1 + 5 * k, fy = -3 * k, sway = -2 * k, f = i }))
      if i > 2 then g.fxring(6 * k, -56 + 10 * k, 7 + i * 1.6, 7 + i * 1.6, "#907acca0", 0.5) end
    end)
    add(p .. "act_zitto", 4, 80, function(g, i)
      man(g, rest(form, { dy = 5 - i, lean = 2, hy = 6 - i, fy = -3, sway = -2, f = i }))
      g.fxring(6, -46, 18 + i * 7, 18 + i * 7, i < 2 and "#c0b0ec" or "#6a55a8a0", 0.3 + i * 0.12)
    end)
    -- Richiamo: apre il registro e ne sfila un mazzo di schede, aperte a ventaglio.
    add(p .. "cast_registro", 5, 120, function(g, i, k)
      k = ease(k)
      local r = mix2({ 2, -34, -0.6 }, { 18, -52, -0.7 }, k)
      local P = { dy = 1 + k, lean = -2 * k, hy = 2, r = r, finger = false, l = { -9, -33, 0.3 }, f = i }
      P.reg = { -8, -40, true, 0.6 + k * 1.6, front = true}
      if form == 2 then P.lamp = { -26, -20, true, behind = true } end
      man(g, rest(form, P))
      for q = 0, 4 do local a = r[3] + (q - 2) * 0.3 * k g.poly({ { r[1], r[2] }, { r[1] + cos(a - 0.13) * 11, r[2] + sin(a - 0.13) * 11 }, { r[1] + cos(a + 0.13) * 11, r[2] + sin(a + 0.13) * 11 } }, PAPER, function() return 0.92 - q * 0.05 end) end
    end)
    add(p .. "act_registro", 4, 65, function(g, i)
      local r = ({ { 22, -40, 0.1 }, { 21, -30, 0.7 }, { 18, -28, 1 }, { 16, -34, 0.2 } })[i + 1]
      local P = { dy = 3, lean = 4 - i, hy = 3, r = { r[1], r[2], r[3], "open" }, finger = false, l = { -9, -31, 0.3 }, sway = -3 + i, f = i }
      P.reg = { -8, -38, true, 2.6 - i * 0.5, front = true }
      if form == 2 then P.lamp = { -26, -20, true, behind = true } end
      man(g, rest(form, P))
      if i < 2 then for q = 0, 4 do g.fxline(14 - q * 2, -56 + q * 4, 24 - q, -46 + q * 5, "#fffbe090") end end
    end)
  end
  -- Senza parole: il dito cade, le mani al collare, le lenti si spengono.
  if form < 3 then add(p .. "muto", 6, 130, function(g, i)
    local b = breath(i, 6)
    local P = { dy = 3 + b * 0.5, lean = -2, hy = 3, hx = (i % 2 == 0) and -0.6 or 0.6, dim = true, finger = false, r = { 5, -50 + b, -2, "open" }, l = { -5, -50 - b, -1.1, "open" }, f = i, loose = form == 2 and 0.12 or 0 }
    if form == 1 then P.reg = { 19, -8, false, front = true } else P.lamp = { -21, -5, true, behind = true } end
    man(g, rest(form, P))
    for q = -1, 1 do local y = -70 - (i % 3) * 2 for j = 0, 4 do g.fxp(q * 5 + 12, y + j - 2, "#c0b0ec") end end
  end) end
end
-- Catalogo: indica la parete alle sue spalle; poi cerca il segno nel registro, chino.
add("f1_cast_indica", 6, 110, function(g, i, k) k = ease(k)
  man(g, rest(1, { lean = -3 * k, hyaw = 0.3 * k, finger = false, r = mix2({ 6, -46, -1.5, "point" }, { 20, -78, -1.1, "point" }, k), hy = 1 - 2 * k, br = 4, f = i })) end)
add("f1_act_indica", 4, 90, function(g, i) man(g, rest(1, { lean = -3, hyaw = 0.3, finger = false, r = { 20 + i % 2, -78 + i % 2, -1.1, "point" }, hy = -1, br = 4, f = i })) end)
add("f1_spent", 6, 180, function(g, i)
  local b = breath(i, 6)
  man(g, rest(1, { dy = 8 + b * 0.5, lean = 1, hy = 7, finger = false, l = { -9, -33, 0.3 }, r = { 5 + (i % 3) * 3 - 6, -31 + (i > 2 and 2 or 0), 1.4, "point" }, reg = { 0, -36, true, nil, front = true }, f = i, dim = i == 5 }))
end)
-- Confisca: tende la mano aperta, poi la chiude.
add("f2_cast_mano", 6, 120, function(g, i, k) k = ease(k)
  man(g, rest(2, { lean = 2 * k, dy = 2 * k, hy = 2, finger = false, r = mix2({ 8, -46, -0.8, "open" }, { 27, -46, -0.1, "open" }, k), br = 2, sway = -2 * k, f = i }))
  if i > 1 then g.fxring(29, -46, 11 - i, 11 - i, "#6fd6ffb0", 0.4) end end)
add("f2_act_mano", 5, 80, function(g, i, k)
  man(g, rest(2, { lean = 2 - 5 * k, dy = 2, hy = 2, finger = false, r = { 27 - 13 * k, -46 + 6 * k, 0 }, br = 2, f = i }))
  local x, y = 30 - 13 * k, -46 + 6 * k
  g.fxring(x, y, 4 - i * 0.4, 4 - i * 0.4, LIGHT, 0.2) for q = 0, 5 do local a = q / 6 * 2 * PI + i g.fxp(x + cos(a) * (12 - i * 2), y + sin(a) * (12 - i * 2), BLUE) end end)
-- Ronda: la lampada alta, puntata; il corpo segue la luce. Destra (specchiata a sinistra), basso, alto.
for _, v in ipairs { "e", "s", "n" } do add("f2_ronda_" .. v, 4, 140, function(g, i)
  local b = breath(i, 4) * 0.6
  local P = { view = v, dy = 1 + b, hy = 1, f = i }
  if v == "e" then P.lean = 3 P.sway = -3 P.l = { 23, -54 + b, -0.5 } P.lamp = { 25, -58 + b, true, behind = true } P.finger = true
  elseif v == "s" then P.l = { -13, -44 + b, 1 } P.lamp = { -14, -47 + b, true } P.lean = -1
  else P.finger = false P.l = { -15, -62 + b, -1.4 } P.lamp = { -16, -68 + b, true } P.r = { 9, -40, 1.4 } end
  man(g, rest(2, P))
end) end
add("f2_spent", 6, 170, function(g, i)
  local b = breath(i, 6)
  man(g, rest(2, { dy = 7 + b * 0.5, lean = -3, hx = -3, hy = 6, finger = false, l = { -15, -32, 0 }, lamp = { -17, -36, i % 3 == 0, true, i }, r = { -8 + i % 2, -31, 2.8, "point" }, f = i, dim = true }))
end)
-- Fase 3. Grido: braccia aperte, il foglio pieno di segni. Tutte insieme: piegato in avanti. Senza fiato: appoggiato alle ginocchia.
add("f3_cast_grido", 6, 110, function(g, i, k) k = ease(k)
  man(g, rest(3, { dy = -2 * k, hy = 1 - 4 * k, l = mix2({ -13, -24, 1.8, "open" }, { -31, -62, -2.2, "open" }, k), r = mix2({ 13, -24, 1.4, "open" }, { 31, -62, -0.9, "open" }, k), bl = -4, br = 4, sheet = { 0.2 + k * 0.7, true, 6 + floor(k * 4) }, f = i })) end)
add("f3_act_grido", 6, 100, function(g, i)
  local b = breath(i, 6)
  man(g, rest(3, { dy = -2 + b * 0.6, hy = -3 + b, l = { -31, -62 + b * 2, -2.2, "open" }, r = { 31, -62 - b * 2, -0.9, "open" }, bl = -4, br = 4, sheet = { 0.8 + 0.1 * (i % 2), true, 10 }, f = i, loose = 0.6 }))
  for q = 0, 5 do local k = (i / 6 + q / 6) % 1 local a = PI * (0.15 + 0.14 * q) g.fxp(cos(a) * (8 + k * 20), -52 + sin(a) * (4 + k * 14), k < 0.5 and LIGHT or BLUE) g.fxp(cos(a) * (8 + k * 20) + 1, -52 + sin(a) * (4 + k * 14), BLUE) end end)
add("f3_cast_insieme", 4, 120, function(g, i, k) k = ease(k)
  man(g, rest(3, { dy = 2 + 5 * k, lean = 0, hy = 2 + 5 * k, l = { -14 + 6 * k, -24 - 16 * k, -0.6, "open" }, r = { 14 - 6 * k, -24 - 16 * k, -2.6, "open" }, sheet = { 0.9, true, 9 }, f = i })) end)
add("f3_act_insieme", 6, 80, function(g, i)
  local b = breath(i, 6)
  man(g, rest(3, { dy = 6 + b, lean = b * 1.5, hy = 6, hx = b, l = { -21, -31 + b * 3, 2.6, "open" }, r = { 21, -31 - b * 3, 0.5, "open" }, sheet = { 0.75 + 0.2 * (i % 2), true, 11 }, sway = -b * 2, f = i, loose = 0.75 }))
  g.fxring(0, -44, 10 + i % 3 * 5, 7 + i % 3 * 4, "#6fd6ffb0", 0.45) end)
add("f3_spent", 6, 170, function(g, i)
  local b = breath(i, 6)
  man(g, rest(3, { dy = 13 + b, lean = 0, hy = 9 + b, l = { -8, -19, 1.7 }, r = { 8, -19, 1.5 }, bl = -7, br = 7, sheet = { 0.1, false, 7 }, dim = true, f = i, loose = 0.6 })) end)

-- Cambio 1: chiude la mano tre volte (fotogrammi 1, 3, 5: una lampada per volta), poi la tiene aperta: l'ultima lampada ci
-- arriva da sola, piano (la disegna il gioco), e nell'ultimo fotogramma l'ha in mano. Un fotogramma ogni 10 tick.
add("trans1", 12, 167, function(g, i)
  if i < 11 then
    local shut = i == 1 or i == 3 or i == 5
    man(g, rest(1, { lean = -1, hy = 1, finger = true, l = { -20, -58 + (shut and 3 or 0) + (i > 6 and (i - 6) * 1.6 or 0), -1.7, shut and "" or "open" }, reg = { -14, -8, false }, f = i }))
    if shut then g.fxring(-20, -58, 7, 7, "#ffe27aa0", 0.5) end
  else man(g, rest(2, { hy = 1, l = { -19, -46, -1.2 }, lamp = { -20, -51, true }, f = i, still = true })) end
end)
-- Cambio 2, dopo il ritorno al centro: il dito trema, si abbassa, resta il foglio bianco; arrivano le voci (90 tick).
add("trans2", 15, 100, function(g, i)
  local P = { f = i, finger = i < 6, fx = (i > 1 and i < 6) and ((i % 2) * 1.6 - 0.8) or 0, hy = 1 }
  if i < 6 then P.l = LAMP P.lamp = { -20, -45, true } man(g, rest(2, P)) return end
  local k = ease(min(1, (i - 5) / 5))
  P.r = mix2({ 5, -47, -1.5, "point" }, { 13, -22, 1.4, "open" }, k)
  P.l = mix2({ -19, -40, -1.2 }, { -13, -22, 1.8, "open" }, k)
  P.sheet = { max(0, (i - 10) / 5), i > 9, 6 } P.loose = 0.12 + 0.4 * k P.lamp = i < 9 and { -20, lerp(-45, -5, ease((i - 5) / 3)), true } or nil if i < 9 then P.l = { -18, lerp(-40, -14, ease((i - 5) / 3)), 1 } P.dy = i - 5 elseif i == 9 then P.dy = 2 end
  P.finger = false
  man(g, rest(3, P))
end)
-- Morte (170 tick): il dito torna su per abitudine, si ferma a metà, scende; chiude il registro; la toga diventa una pila di schede.
add("death", 18, 157, function(g, i)
  if i < 11 then
    local P = { f = 0, hy = 1, still = true, loose = 0.5, dim = i > 8 }
    local up = ({ 0, 0.3, 0.55, 0.6, 0.6, 0.6, 0.35, 0.1, 0, 0, 0 })[i + 1]
    P.r = mix2({ 12, -24, 1.4 }, { 5, -50, -1.5, "point" }, up / 0.6 * 0.8)
    P.sheet = { max(0, 0.6 - i * 0.12), i < 4, 6 }
    P.l = { -9, -33, 0.3 } P.reg = { -8, -38, i < 8, i == 7 and 1.4 or nil, front = true }
    if i >= 8 then P.reg = { -9, -34, false, front = true } P.dy = i == 10 and 1 or 0 P.hy = 3 end
    man(g, rest(3, P))
    return
  end
  -- Il registro è posato a terra accanto a lui.
  g.plate(17, -4, 15, 4, K.WINE, 0.5, function(_, _, a, j) if j > 1 then return PAPER, (j == 3 and -0.2 or 0) end if a == 2 or a == 12 then return GOLD, 0 end end)
  -- La stoffa scende su se stessa: strati ordinati di schede, gli occhiali sopra.
  local k = min(1, (i - 10) / 6)
  local rows = 7
  local h = lerp(46, 12, ease(k))
  if k < 0.6 then F.robe(g, { x = 0, y0 = -h, y1 = -1, w0 = lerp(10, 13, k), w1 = 15, ramp = TOGA, k = 0.02, mat = cards(0, 0.4) }) end
  if k >= 0.4 then for r = 0, rows - 1 do
    if r < floor(rows * (k - 0.2) / 0.8 + 0.5) then
      local w = 26 - (r % 3) * 2
      g.plate(-w / 2 + (r % 2), -2 - r * 2, w, 2, r % 3 == 1 and TOGA or PAPER, 0.7 - r * 0.02)
    end
  end end
  local gy = k < 1 and -h - 2 or -17
  for _, d in ipairs { -6, 1 } do for a = 0, 4 do for j = 0, 3 do local q = (a - 2) ^ 2 + (j - 1.5) ^ 2 if q <= 5 then g.px(d + a, gy - 2 + j, q > 3 and "#dba441" or "#c9f0dc") end end end end
  g.px(0, gy - 1, "#dba441")
end)

-- Dopo la morte lascia il centro con il registro sotto il braccio, un'ultima volta lungo la corsia.
add("death_passo", 8, 110, function(g, i)
  local q = i / 8 * 2 * PI
  man(g, rest(3, { view = "e", step = sin(q), dy = abs(cos(q)) * 1.4, hy = 3, lean = 3, sway = -4 + sin(q), l = { -2, -30, 1.2 }, r = { 9, -26, 1.4 }, reg = { -5, -28, false, front = true }, sheet = { 0, false, 6 }, dim = true, still = true, f = i }))
end)

-- ─── Foglio ─────────────────────────────────────────────────────────────

local cols = 0
for _, a in ipairs(ANIMS) do cols = max(cols, #a.frames) end
local img = Image(FW * cols, FH * #ANIMS, ColorMode.RGB)
local json = {}
local spr = Sprite(FW, FH, ColorMode.RGB)
local n = 0
for r, a in ipairs(ANIMS) do
  local from = n + 1
  for k, im in ipairs(a.frames) do
    n = n + 1
    if n > 1 then spr:newEmptyFrame() end
    spr:newCel(spr.layers[1], n, im)
    spr.frames[n].duration = a.ms / 1000
    img:drawImage(im, Point((k - 1) * FW, (r - 1) * FH))
  end
  local tag = spr:newTag(from, n)
  tag.name = a.name
  json[#json + 1] = string.format('"%s":{"row":%d,"n":%d,"ms":%d}', a.name, r - 1, #a.frames, a.ms)
end
spr:saveAs(ROOT .. "art/aseprite/bosses/bibliotecario_gd.aseprite")
spr:close()
img:saveAs(ANIM .. "boss2_bibliotecario.png")
local fh = io.open(ANIM .. "boss2_bibliotecario.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"anims":{%s}}', FW, FH, table.concat(json, ",")))
fh:close()

-- ─── Parole, schede, voci ────────────────────────────────────────────────

local pc = app.pixelColor
local function dot(im, x, y, c) if x >= 0 and y >= 0 and x < im.width and y < im.height then local q = K.col(c) im:drawPixel(x, y, pc.rgba(q[1], q[2], q[3], q[4] or 255)) end end
local fx = Image(96, 24, ColorMode.RGB)
for w = 0, 5 do
  -- Una parola: segni scritti a mano, senza essere lettere vere; bordo scuro, corpo rosa di pericolo, cuore chiaro.
  local on = {}
  local x = 1
  local s = 0
  while x < 14 do
    s = s + 1
    local kind, wd = floor(hash(w, s, 4) * 5), 2 + floor(hash(w, s, 6) * 2)
    for i = 0, wd - 1 do
      on[(x + i) .. "," .. ((kind % 2 == 0) and 7 or 4)] = 1
      if i == 0 then for y = 4, 7 do on[x .. "," .. y] = 1 end end
    end
    if kind == 1 then for y = 1, 4 do on[x .. "," .. y] = 1 end elseif kind == 3 then for y = 7, 10 do on[x .. "," .. y] = 1 end elseif kind == 4 then on[(x + 1) .. ",2"] = 1 end
    x = x + wd + 1
  end
  for y = 0, 11 do for i = 0, 15 do
    if on[i .. "," .. y] then dot(fx, w * 16 + i, y, (y < 5) and "#fff6e0" or "#ff8c9c")
    elseif on[(i - 1) .. "," .. y] or on[(i + 1) .. "," .. y] or on[i .. "," .. (y - 1)] or on[i .. "," .. (y + 1)] then dot(fx, w * 16 + i, y, "#7a1838") end
  end end
end
local ART = { { "........", ".kkkkkk.", "kwwwwwdk", "kwppppdk", "kwwwwwdk", "kwpppwdk", "kddddddk", ".kkkkkk." }, { "...kkk..", "..kwwrk.", "..kwkrrk", "..kwk.kk", ".kkwk...", "kwwrk...", "kwrrk...", ".kkk...." } }
for n2, rows in ipairs(ART) do for y, row in ipairs(rows) do for i = 1, 8 do
  local c = ({ k = "#3a0c20", w = "#fff6e0", p = "#ff5a7a", r = "#ff8c9c", d = "#d86a84" })[row:sub(i, i)]
  if c then dot(fx, (n2 - 1) * 8 + i - 1, 12 + y - 1, c) end
end end end
fx:saveAs(ANIM .. "bibliotecario_fx.png")

-- ─── Il libro della Confisca ─────────────────────────────────────────────

local book = Image(32 * 8, 32, ColorMode.RGB)
for i = 0, 7 do
  local g = K.canvas(32, 32, { ox = 16, oy = 24, amp = 0.4 })
  if i < 4 then
    g.plate(-8, -11, 17, 13, K.NAVY, 0.6, function(_, _, a, j)
      if j > 9 then return PAPER, (a % 3 == 0) and -0.1 or 0.1 end
      if a == 2 or a == 14 then return GOLD, 0 end
      if abs(a - 8) < 4 and j > 2 and j < 8 then return PAPER, 0.1 end
    end)
    -- Fermaglio e il segno della Voce che pulsa.
    g.plate(-2, -9 + (i == 1 and 0 or 0), 5, 5, BRASS, 0.7) g.px(0, -7, i == 1 and "#fffbe0" or BLUE) g.px(0, -6, BLUE)
    if i >= 2 then
      for q = 0, i * 3 do g.px(-6 + q * 1.4, -10 + (q % 3) + q * 0.7, "#05060e") g.px(-6 + q * 1.4, -9 + (q % 3) + q * 0.7, LIGHT) end
      if i == 3 then for q = 0, 4 do g.px(6 - q, -10 + q * 1.5, "#05060e") g.px(5 - q, -10 + q * 1.5, LIGHT) end end
    end
  else
    local k = (i - 4) / 3
    for s = -1, 1, 2 do g.poly({ { 0, 1 }, { s * (9 + k * 2), -3 - 5 * (1 - k) }, { s * (9 + k * 2), 3 - 4 * (1 - k) }, { 0, 4 } }, PAPER, function() return s < 0 and 0.95 or 0.8 end) end
    for q = 0, 7 do local a = -PI * (0.1 + q * 0.114) local d = 6 + k * 13 g.fxp(cos(a) * d, -4 + sin(a) * d, k < 0.7 and LIGHT or BLUE) if i < 6 then g.fxp(cos(a) * d * 0.7, -4 + sin(a) * d * 0.7, BLUE) end end
  end
  book:drawImage(g.image(), Point(i * 32, 0))
end
book:saveAs(ANIM .. "bibliotecario_book.png")
-- La lampada da sola (vola dal banco alla mano, poi sta a terra accanto a lui): 24×32, piede a (12, 28).
do
  local g = K.canvas(24, 32, { ox = 12, oy = 23, amp = 0.5 })
  lamp(g, 0, 0, true)
  g.image():saveAs(ANIM .. "bibliotecario_lamp.png")
end
return #ANIMS .. " animazioni del Gran Bibliotecario, foglio " .. img.width .. "x" .. img.height
