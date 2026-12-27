-- Il Timpanista (docs/plan/boss-redesign.md §12), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Tozzo, di fronte, braccia rosse di fatica e bacchette fuse alle mani. Celle 88×80: x = 0 al centro, y = 0 i piedi, y in su
-- negativa, 4 px sotto. Due forme: 1 in piedi e saldo, 2 curvo, occhi sbarrati, grembiule strappato.
-- I timpani NON sono nel foglio: stanno a ±26 px e li disegna timpanista_view.gd, che ne sceglie la pelle.
-- Esce: art/aseprite/bosses/timpanista_gd.aseprite, godot/assets/anim/mini_timpanista.png + .json
--       godot/assets/anim/timpanista_drum.png    40×40 ×8: ferma, si gonfia ×3, colpita, smorzata, sfondata ×2
--       godot/assets/anim/timpanista_boiler.png  48×64 ×4: caldaia accesa ×2, che ha parato un'onda, sfiatata
--       godot/assets/anim/timpanista_fx.png      8×8: nota della rullata

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, lerp, light, curve = K.hash, K.lerp, K.light, K.curve
local FW, FH, FOOT = 88, 80, 4
local BRASS, WOOD, IRON, GOLD, IVORY, VERD, FIRE, WINE = K.BRASS, K.WOOD, K.BLACK, K.GOLD, K.IVORY, K.VERD, K.FIRE, K.WINE
local HIDE = K.ramp { "#0e0a10", "#1e1418", "#34221f", "#503428", "#704a34", "#966a48", "#c49a6c" }
local COPPER = K.ramp { "#160a0e", "#33161a", "#5c2a22", "#8a4630", "#b86a44", "#dd9a68", "#ffd2a0" }
local RUST = K.ramp { "#0c0a12", "#1c1618", "#34241f", "#4e3428", "#6a4632", "#8a6044", "#b08460" }
local ALARM = K.ramp { "#3a0c1c", "#7a1c34", "#c03858", "#ee5a78", "#ff8a98", "#ffc0c0", "#fff0ec" }
local FLESH = K.ramp { "#2c1018", "#581c24", "#8c3430", "#b85444", "#da8060", "#f2b48c", "#ffe4c0" }

-- ─── L'uomo ──────────────────────────────────────────────────────────────

-- P: l, r = punta delle bacchette {x, y}; dy (abbassato), lean, crouch, sit 0–1, hx, hy (testa), eyes, mouth, puff (petto), f
local function man(g, form, P)
  local dy, lean, sit = (P.dy or 0) + (form == 2 and 2 or 0), P.lean or 0, P.sit or 0
  local cr = P.crouch or 0
  local hip = -10 + cr * 4 + sit * 6
  local top = -34 + dy + cr * 5 + sit * 7
  -- Gambe corte e larghe, stivali da fonditore.
  for _, s in ipairs { -1, 1 } do
    local fx, fy = s * (7 + cr * 2 + sit * 5), -1
    if P.air then fx, fy = s * 6, -4 end
    g.limb { x0 = s * 5, y0 = hip, x1 = fx, y1 = fy - 3, r0 = 4.4, r1 = 3.6, ramp = IRON, k = 0.14 }
    g.limb { x0 = fx - 1, y0 = fy - 0.6, x1 = fx + s * 2.4, y1 = fy - 0.2, r = 2.6, ramp = HIDE, k = 0.02 }
    g.px(fx, fy - 4, "#b4924c", true)
  end
  local sh = { { lean - 11, top + 5 }, { lean + 11, top + 5 } }
  local tips = { P.l or { -24, -22 }, P.r or { 24, -22 } }
  local function arm(i)
    local s = i == 1 and -1 or 1
    local a, t = sh[i], tips[i]
    local dx, dy2 = a[1] - t[1], a[2] - t[2]
    local d = max(1, math.sqrt(dx * dx + dy2 * dy2))
    local len = min(13, d * 0.62)
    local hx, hy = t[1] + dx / d * len, t[2] + dy2 / d * len
    -- Gomito in fuori: braccia grosse come mantici.
    local ex, ey = (a[1] + hx) / 2 + s * 4, (a[2] + hy) / 2 + 3
    g.limb { x0 = a[1], y0 = a[2], x1 = ex, y1 = ey, r0 = 4.8, r1 = 4, ramp = FLESH, k = -0.02 }
    g.limb { x0 = ex, y0 = ey, x1 = hx, y1 = hy, r0 = 4.1, r1 = 2.8, same = true, mat = function(q, u)
      if q > 0.62 and q < 0.8 then return HIDE, 0.06 end
      return FLESH, abs(u) < 0.2 and 0.06 or 0
    end }
    -- La mano è colata intorno al manico: ottone e pelle insieme.
    g.limb { x0 = hx, y0 = hy, x1 = t[1], y1 = t[2], r0 = 1.4, r1 = 1.1, ramp = WOOD, k = 0.12 }
    g.ball { cx = hx, cy = hy, rx = 3.2, ry = 3, mat = function(u, v) if v > 0.1 then return BRASS, 0 end return FLESH, 0 end }
    g.ball { cx = t[1], cy = t[2], rx = 3.4, ry = 3.1, ramp = IVORY, k = 0.04 }
  end
  if P.back then arm(1) arm(2) end
  -- Busto a botte: camicia arrotolata, grembiule di cuoio con le borchie.
  local pf = P.puff or 0
  g.lathe { cx = function(t) return lean * (1 - t) end, y0 = top, y1 = hip + 3, w = curve { { 0, 8 }, { 0.18, 11.6 + pf }, { 0.6, 12.4 + pf }, { 1, 11 } }, mat = function(u, t)
    if form == 2 and t > 0.8 and hash(floor((u + 4) * 4), 5) < (t - 0.8) * 3.4 then return IRON, 0 end
    if abs(u) < 0.95 and t > 0.2 then
      if abs(abs(u) - 0.95) < 0.09 or t < 0.26 then return HIDE, 0.2 end
      if form == 2 and abs(u - 0.3 - t * 0.2) < 0.05 then return IRON, -0.1 end
      return HIDE, F.folds(u, t, 5, 0.1)
    end
    if t > 0.7 then return HIDE, -0.05 end
    return WINE, -0.08 + F.folds(u, t, 8, 0.12)
  end }
  for _, s in ipairs { -1, 1 } do g.px(lean + s * 7, top + 7, "#dabe74", true) g.px(lean * 0.4 + s * 8, hip - 3, "#dabe74", true) end
  g.limb { x0 = lean - 7, y0 = top + 6, x1 = lean - 4, y1 = top, r = 1.2, ramp = HIDE, k = 0.16 }
  g.limb { x0 = lean + 7, y0 = top + 6, x1 = lean + 4, y1 = top, r = 1.2, ramp = HIDE, k = 0.16 }
  if not P.back then arm(1) arm(2) end
  -- Testa: calva, berretto da bandista schiacciato, baffoni.
  local hx, hy = lean + (P.hx or 0), top - 5 + (P.hy or 0)
  g.ball { cx = hx - 6.4, cy = hy + 0.6, rx = 1.8, ry = 2.4, ramp = FLESH, k = -0.04 } g.ball { cx = hx + 6.4, cy = hy + 0.6, rx = 1.8, ry = 2.4, ramp = FLESH, k = -0.1 }
  g.ball { cx = hx, cy = hy, rx = 6.8, ry = 6.6, ramp = FLESH, k = 0.06, mat = function(u, v)
    return FLESH, (v > -0.3 and v < 0.1 and abs(abs(u) - 0.42) < 0.24) and -0.14 or 0
  end }
  if form == 1 or P.cap then
    g.lathe { cx = hx, y0 = hy - 9, y1 = hy - 4, w = curve { { 0, 6 }, { 0.5, 7.2 }, { 1, 6.6 } }, mat = function(u, t) if t > 0.75 then return GOLD, -0.08 end return WINE, 0 end }
    g.limb { x0 = hx - 5, y0 = hy - 3.4, x1 = hx + 5, y1 = hy - 3.4, r = 1.3, ramp = IRON, k = 0.26 }
  else
    -- Il berretto è volato via: ciuffi ritti.
    for i = -2, 2 do g.limb { x0 = hx + i * 2, y0 = hy - 6, x1 = hx + i * 3, y1 = hy - 9 - (i % 2) * 2, r0 = 1.1, r1 = 0.6, ramp = K.HAIR, k = 0.1 } end
  end
  local e, ey = P.eyes or "open", floor(hy - 0.6)
  for _, s in ipairs { -1, 1 } do
    local x = floor(hx + s * 2.8 + 0.5)
    if e == "closed" then g.px(x - 1, ey + 1, "#2c1018") g.px(x, ey + 1, "#2c1018") g.px(x + 1, ey + 1, "#2c1018")
    elseif e == "wide" then
      for j = -1, 1 do for i = -1, 1 do g.px(x + i, ey + j, "#fffbe0") end end
      g.px(x + (P.look or 0), ey, "#0c0f1e")
    else g.px(x, ey, "#fffbe0") g.px(x + (s < 0 and 1 or 0), ey, "#0c0f1e") g.px(x, ey + 1, "#0c0f1e") g.px(x - 1, ey - 2, "#38222a") g.px(x, ey - 2, "#38222a") g.px(x + 1, ey - 2, "#38222a") end
  end
  if P.mouth then g.ball { cx = hx, cy = hy + 4.6, rx = 1.8, ry = P.mouth, ramp = IRON, k = -0.4 } end
  g.ball { cx = hx, cy = hy + 1.8, rx = 1.6, ry = 1.4, ramp = FLESH, k = 0.16 }
  for _, s in ipairs { -1, 1 } do g.limb { x0 = hx + s * 0.8, y0 = hy + 3, x1 = hx + s * 5, y1 = hy + (form == 2 and 5 or 3.6), r0 = 1.7, r1 = 0.8, ramp = K.HAIR, k = 0.14 } end
  if form == 2 or P.sweat then for i = 0, 2 do local q = ((P.f or 0) * 0.2 + i / 3) % 1 g.fxp(hx + (i - 1) * 8, hy - 3 + q * 8, "#c9f0dc") end end
end

-- ─── Animazioni ──────────────────────────────────────────────────────────

local ANIMS = {}
local function add(name, n, ms, fn)
  local fr = {}
  for i = 0, n - 1 do local g = F.cell(FW, FH, { foot = FOOT, amp = 0.55 }) fn(g, i, n > 1 and i / (n - 1) or 0) fr[#fr + 1] = g.image() end
  ANIMS[#ANIMS + 1] = { name = name, frames = fr, ms = ms }
end
local function hover(i, s) return { s * (24 + sin(i * 0.8) * 1), -23 + sin(i / 8 * 2 * PI + (s > 0 and PI or 0)) * 3 } end
local RAISE, HIT = { 20, -54 }, { 26, -17 }
local function side(s, p) return { s * p[1], p[2] } end
local function mixp(a, b, k) return { lerp(a[1], b[1], k), lerp(a[2], b[2], k) } end
for form = 1, 2 do
  local eyes = form == 2 and "wide" or "open"
  local p = "f" .. form .. "_"
  -- Un ciclo dura due battiti (60 tick): anche fermo segna il tempo.
  add(p .. "idle", 8, 125, function(g, i)
    man(g, form, { l = hover(i, -1), r = form == 2 and { 20, -14 + (i % 4 < 2 and 0 or 2) } or hover(i, 1), dy = (i % 4 < 2) and 0 or 1, eyes = eyes, look = form == 2 and (i < 4 and -1 or 1) or 0, f = i })
  end)
  add(p .. "spent", 6, 140, function(g, i)
    local b = sin(i / 6 * 2 * PI)
    man(g, form, { l = { -22, -6 }, r = { 22, -6 }, dy = 4 + b, crouch = 0.4, hy = 2, eyes = "closed", mouth = 1.6 + b * 0.6, puff = b * 0.8, f = i, sweat = true })
  end)
  for _, s in ipairs { -1, 1 } do
    local nm = s < 0 and "sinistro" or "destro"
    local other = side(-s, { 22, -20 })
    add(p .. "cast_" .. nm, 5, 110, function(g, i, k)
      local t = mixp(side(s, { 24, -22 }), side(s, RAISE), k)
      man(g, form, { [s < 0 and "l" or "r"] = t, [s < 0 and "r" or "l"] = other, lean = -s * 2 * k, dy = -k, eyes = eyes, look = s, f = i })
    end)
    add(p .. "act_" .. nm, 5, 60, function(g, i)
      local t = i == 0 and side(s, { 25, -34 }) or side(s, { 26, i == 1 and -15 or -17 - i * 1.4 })
      man(g, form, { [s < 0 and "l" or "r"] = t, [s < 0 and "r" or "l"] = other, lean = s * (i < 3 and 3 or 1), dy = i < 3 and 2 or 1, crouch = i < 3 and 0.25 or 0, eyes = eyes, look = s, mouth = i < 3 and 1.6 or nil, f = i })
      if i == 1 then g.fxring(s * 26, -15, 9, 4, "#ffe9a0") end
    end)
  end
  add(p .. "cast_rulla", 4, 60, function(g, i)
    man(g, form, { l = { -25, i % 2 == 0 and -17 or -25 }, r = { 25, i % 2 == 0 and -25 or -17 }, dy = 1, crouch = 0.2, eyes = eyes, f = i })
  end)
  add(p .. "act_rulla", 4, 50, function(g, i)
    man(g, form, { l = { -25, i % 2 == 0 and -15 or -36 }, r = { 25, i % 2 == 0 and -36 or -15 }, dy = 2, lean = i % 2 == 0 and -1 or 1, crouch = 0.3, eyes = eyes, mouth = 2, f = i })
  end)
  -- Tonfo: si china a caricare i timpani (0–3), vola (4), atterra (act).
  add(p .. "cast_salta", 5, 100, function(g, i, k)
    if i < 4 then man(g, form, { l = { -20, lerp(-20, -8, i / 3) }, r = { 20, lerp(-20, -8, i / 3) }, dy = i, crouch = i / 3, eyes = eyes, f = i })
    else man(g, form, { l = { -24, -52 }, r = { 24, -52 }, dy = -1, air = true, eyes = "wide", mouth = 2.2, f = i, back = true }) end
  end)
  add(p .. "act_salta", 6, 80, function(g, i)
    local k = i / 5
    man(g, form, { l = { -26, lerp(-10, -21, k) }, r = { 26, lerp(-10, -21, k) }, dy = lerp(6, 0, k), crouch = 1 - k, eyes = i < 3 and "closed" or eyes, f = i })
    if i < 3 then for q = -1, 1, 2 do g.haze(q * (16 + i * 6), -2, 6 + i * 2, 3, "#b4924c", 0.8 - i * 0.2) end end
  end)
end
add("f2_cast_terra", 5, 90, function(g, i, k) man(g, 2, { l = { -23, -20 }, r = mixp({ 20, -20 }, { 13, -56 }, k), lean = -k * 2, dy = -k, eyes = "wide", look = 1, f = i }) end)
add("f2_act_terra", 5, 60, function(g, i)
  man(g, 2, { l = { -23, -20 }, r = i == 0 and { 20, -26 } or { 20, -2 }, lean = 5, dy = 6 - (i > 3 and 2 or 0), crouch = 0.8, eyes = "wide", look = 1, mouth = 1.8, f = i })
  if i > 0 and i < 4 then g.fxring(20, -1, 6 + i * 4, 2 + i, "#ffe9a0", 0.3) end
end)
-- La pausa: bacchette a mezz'aria, trema e guarda da una parte e dall'altra.
add("f2_pausa", 6, 90, function(g, i)
  local q = i % 2 * 2 - 1
  man(g, 2, { l = { -23 + q, -36 }, r = { 23 + q, -36 }, dy = 1, hx = q * 0.6, eyes = "wide", look = i < 3 and -1 or 1, mouth = 2.2, f = i })
end)
add("trans", 12, 125, function(g, i)
  if i < 7 then man(g, 1, { l = { -25, i % 2 == 0 and -14 or -44 }, r = { 25, i % 2 == 0 and -44 or -14 }, dy = 2, lean = i % 2 == 0 and -2 or 2, crouch = 0.3, eyes = i < 4 and "open" or "wide", mouth = 2, f = i, sweat = true })
  else man(g, i < 9 and 1 or 2, { l = { -22, -30 }, r = { 22, i < 9 and -14 or -30 }, dy = i < 9 and 1 or 0, hx = ({ 0, 1, -2, -2, 2 })[i - 6], look = ({ 1, 1, -1, -1, 1 })[i - 6], eyes = "wide", mouth = 1.4, f = 0 }) end
end)
-- death: posa la sinistra (0–2), la destra (3–5), ascolta (6–8), si siede (9–11), dorme (12–13).
add("death", 14, 150, function(g, i)
  local l = i < 3 and lerp(-26, -4, i / 2) or -4
  local r = i < 3 and -26 or (i < 6 and lerp(-26, -4, (i - 3) / 2) or -4)
  local sit = i < 9 and 0 or min(1, (i - 8) / 3)
  man(g, 2, { l = { -20 + sit * 2, l }, r = { 20 - sit * 2, r }, dy = i < 9 and 1 or 1 + sit * 2, sit = sit, eyes = i < 6 and "wide" or (i < 11 and "open" or "closed"), look = i < 3 and -1 or 1,
    hx = i >= 6 and i < 9 and -1.5 or (i > 11 and 2 or 0), hy = i > 11 and 2.5 or (i >= 6 and i < 9 and -1 or 0), f = 0 })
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
  spr.layers[1].name = "timpanista"
end)
spr:saveAs(ROOT .. "art/aseprite/bosses/timpanista_gd.aseprite")
spr:close()
sheet:saveAs(ANIM .. "mini_timpanista.png")
local out = io.open(ANIM .. "mini_timpanista.json", "w")
out:write(string.format('{"w":%d,"h":%d,"foot":%d,"anims":{%s}}\n', FW, FH, FH - FOOT, table.concat(parts, ",")))
out:close()

-- Timpano: caldaia di rame ossidato con le chiavi, su tre piedi. Centro della pelle a (20, 14).
local drums = Image(40 * 8, 40, ColorMode.RGB)
for i = 0, 7 do
  local g = K.canvas(40, 40, { ox = 20, oy = 14 })
  local torn = i >= 6
  for _, s in ipairs { -1, 1 } do g.limb { x0 = s * 7, y0 = 14, x1 = s * 10, y1 = 23, r = 1.4, ramp = IRON, k = 0.2 } end
  g.lathe { cx = 0, y0 = 0, y1 = 20, w = curve { { 0, 14.4 }, { 0.35, 13.6 }, { 0.75, 9.4 }, { 1, 4 } }, mat = function(u, t, x, y)
    if t < 0.12 then return BRASS, 0.12 end
    if abs((u * 3) % 1 - 0.5) < 0.07 and t < 0.5 then return GOLD, 0 end
    -- Verderame che cola dalle chiavi.
    if hash(x // 2, 7) > 0.62 and t < 0.24 + 0.5 * hash(x // 2, 9) then return VERD, -0.04 end
    if torn and abs(u - 0.4 + sin(t * 9) * 0.12) < 0.05 then return IRON, -0.2 end
    return COPPER, 0.02 + (floor(t * 10) % 4 == 0 and -0.08 or 0)
  end }
  g.ball { cx = 0, cy = 0, rx = 15, ry = 6.4, ramp = BRASS, k = 0.06 }
  local up = ({ 0, 1.4, 2.8, 4.2, -1, 0, 0, 0 })[i + 1]
  g.part()
  for y = -12, 7 do for x = -14, 14 do
    local nx = (x + 0.5) / 13.2
    local ny = (y + 0.5) / 5
    local lift = up > 0 and up * (1 - nx * nx) or 0
    ny = (y + 0.5 + lift * (y < 0 and 1 or 0.35)) / 5
    local d = nx * nx + ny * ny
    if d < 1 then
      if torn then
        local rag = 0.5 + 0.36 * hash(floor(math.atan(ny, nx) * 4), i)
        if d > rag then g.set(x, y, IVORY, 0.5 - ny * 0.1) else g.set(x, y, IRON, 0.05 + d * 0.1) end
      elseif i == 5 then g.set(x, y, K.COLD, 0.95 - d * 0.35)
      elseif i == 4 then g.set(x, y, IVORY, 0.94 - (1 - d) * 0.35)
      else g.set(x, y, i > 0 and d < 0.25 * i and ALARM or IVORY, i > 0 and d < 0.25 * i and 0.6 + 0.09 * i - d * 0.3 or 0.66 - nx * 0.12 - ny * 0.08 + up * 0.03) end
    end
  end end
  for q = 0, 7 do local a = q / 8 * 2 * PI + 0.3 g.px(cos(a) * 14.4, sin(a) * 6, "#fffbe0", true) end
  if torn then for q = 0, 3 do g.limb { x0 = -8 + q * 5, y0 = 3, x1 = -9 + q * 6, y1 = 8 + hash(q, i) * 5, r0 = 1.4, r1 = 0.6, ramp = IVORY, k = -0.08 } end end
  if i == 7 then F.smoke(g, 2, -8, 4, "#a87c94") end
  drums:drawImage(g.image(), Point(i * 40, 0))
end
drums:saveAs(ANIM .. "timpanista_drum.png")

-- Caldaia: cilindro di ghisa con lo sportello acceso, manometro e tubo. Piede a (24, 52).
local boil = Image(48 * 4, 64, ColorMode.RGB)
for i = 0, 3 do
  local g = K.canvas(48, 64, { ox = 24, oy = 52 })
  local on = i < 3
  g.limb { x0 = 7, y0 = -38, x1 = 7, y1 = -49, r = 3, ramp = IRON, k = 0.16 }
  g.lathe { cx = 0, y0 = -42, y1 = 4, w = curve { { 0, 6 }, { 0.16, 14 }, { 0.3, 15.6 }, { 0.94, 15.6 }, { 1, 14.6 } }, mat = function(u, t, x, y)
    local band = (t > 0.28 and t < 0.33) or (t > 0.6 and t < 0.65) or t > 0.92
    if band then return BRASS, (floor((u + 4) * 4) % 2 == 0) and 0.14 or -0.02 end
    if hash(x // 2, 9) > 0.7 and t > 0.33 and (t - 0.33) % 0.3 < 0.16 * hash(x // 2, 5) then return RUST, 0.04 end
    return IRON, 0.16 + (hash(x // 2, y, 3) - 0.5) * 0.06
  end }
  -- Sportello.
  g.part()
  for y = -13, -1 do for x = -8, 7 do
    local d = ((x + 0.5) / 8) ^ 4 + ((y + 7) / 6.4) ^ 4
    if d < 1 then
      if d > 0.6 then g.set(x, y, BRASS, 0.6 - y * -0.01)
      elseif on then g.set(x, y, (x % 4 == 0) and IRON or FIRE, (x % 4 == 0) and 0.1 or 0.5 + (y + 12) * 0.04 + (hash(x, y, i) - 0.5) * 0.3)
      else g.set(x, y, IRON, 0.08) end
    end
  end end
  g.ball { cx = -5, cy = -27, rx = 4, ramp = BRASS } g.ball { cx = -5, cy = -27, rx = 2.6, ramp = IVORY, k = 0.1 }
  local a = ({ -2.4, -2.2, -0.9, 0.4 })[i + 1]
  g.line(-5, -27, -5 + cos(a) * 2.4, -27 + sin(a) * 2.4, "#a02c3c")
  if i == 2 then for q = 0, 3 do g.fxline(4 + q, -20 + q * 4, 8 + q, -18 + q * 3, "#fffbe0") end end
  if i == 3 then F.smoke(g, 7, -48, 4, "#a0b8c0") g.line(3, -34, 7, -22, "#05060e", true) g.line(7, -22, 4, -14, "#05060e", true) end
  boil:drawImage(g.image(), Point(i * 48, 0))
end
boil:saveAs(ANIM .. "timpanista_boiler.png")

local fx = Image(8, 8, ColorMode.RGB)
for y, row in ipairs { "..kkkk..", ".kwwppk.", "kwpppppk", "kwppppdk", "kpppppdk", "kpppddkk", ".kddddk.", "..kkkk.." } do for x = 1, 8 do
  local c = ({ k = "#080a14", w = "#fff6e0", p = "#ff8c86", d = "#c8405c" })[row:sub(x, x)]
  if c then local q = K.col(c) fx:drawPixel(x - 1, y - 1, app.pixelColor.rgba(q[1], q[2], q[3], 255)) end
end end
fx:saveAs(ANIM .. "timpanista_fx.png")
return #ANIMS .. " animazioni del Timpanista, foglio " .. sheet.width .. "x" .. sheet.height
