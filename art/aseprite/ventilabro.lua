-- Il Ventilabro (docs/plan/boss-redesign.md §11), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Un mantice incastrato nella parete: cuoio a soffietto fra due tavole, due valvole d'ottone come occhi, la bocca sotto.
-- Celle 200×104: x = 0 al centro, y = 0 la riga più bassa; centro della bocca a y -22 (nella stanza (240, 74)).
-- Il respiro è un'animazione di 12 gradi, da floscio (0) a gonfio (11): ventilabro_view.gd sceglie il grado secondo la mossa.
-- Esce: art/aseprite/bosses/ventilabro_gd.aseprite, godot/assets/anim/boss2_ventilabro.png + .json
--       godot/assets/anim/ventilabro_fx.png     8×8: soffio, colonna, ritorno (prima riga)
--       godot/assets/anim/ventilabro_props.png  valvola 16×16 ×5 (4 di corsa, 1 a terra); pezzo di canna 36×48 ×2 (dal pixel 80)
-- Stanza: ventilabro_room.lua.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local F = dofile(ROOT .. "art/aseprite/lume_figures.lua")(K)
local sin, cos, abs, floor, max, min, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.pi
local hash, lerp, light = K.hash, K.lerp, K.light
local FW, FH, MY = 200, 104, -22
local HIDE = K.ramp { "#120a10", "#2a1418", "#4a2420", "#6e3a2a", "#955438", "#bd7a4e", "#e6ae78", "#fbe2b8" }
local BRASS, WOOD, IRON, GOLD, FIRE = K.BRASS, K.WOOD, K.BLACK, K.GOLD, K.FIRE
local TOP, BOT = -95, -45

-- Squarci della forma 3: ellissi in cui si vedono le costole. {u, y, rx, ry}
local TEARS = { { -0.6, -82, 16, 9 }, { 0.3, -83, 15, 8 }, { 0.72, -60, 13, 10 }, { -0.1, -58, 13, 8 } }

-- P: form, s (gonfiore -0.4…1), mouth ("shut"|"ajar"|"open"|"slack"), eyes (0 chiusi … 1 spalancati; o {sin, des}), f,
-- shake, tear (0–1: quanto sono aperti gli squarci), glow (luce dentro 0–1).
local function bellows(g, P)
  local s, f = P.s, P.f or 0
  local tear = P.tear or (P.form == 3 and 1 or 0)
  local sh = P.shake or 0
  local pleats, h = 6, BOT - TOP
  local sag = max(0, 0.35 - s) * 8
  -- Costole di legno viste dagli squarci: dietro il cuoio.
  if tear > 0 then
    g.part()
    for y = TOP + 6, BOT - 4 do for x = -84, 84 do
      local rib = (x + 90) % 13
      g.set(x, y, rib < 4 and WOOD or IRON, rib < 4 and 0.34 + (rib == 0 and 0.2 or 0) or 0.06 + 0.12 * (P.glow or 0))
    end end
  end
  -- Cuoio a soffietto.
  g.part()
  for y = TOP, BOT do
    local v = (y - TOP) / h
    local q = v * pleats
    local fr = q - floor(q)
    local pl = 1 - abs(fr * 2 - 1)              -- 0 nella piega, 1 sul dosso
    local w = 62 + 22 * s * sin(min(1, v * 1.1) * PI) ^ 0.7 + pl * (4 + 5 * max(0, s)) - (1 - v) * 3 + sag * v * 0.6
    local dip = sag * 0.5
    for x = floor(-w + sh), math.ceil(w + sh) do
      local u = (x + 0.5 - sh) / w
      if abs(u) < 1 then
        local hole = false
        if tear > 0 then
          for i, t in ipairs(TEARS) do
            local dx, dy = (x - t[1] * w) / (t[3] * tear), (y - t[2] - dip * (1 - u * u)) / (t[4] * tear)
            local rag = 1 + (hash(floor(math.atan(dy, dx) * 5), i) - 0.5) * 0.5
            if dx * dx + dy * dy < rag then hole = true end
          end
        end
        if not hole then
          local ny = (fr - 0.5) * 1.5 * (0.7 + 0.5 * max(0, s))
          local nz = math.sqrt(max(0.05, 1 - min(0.95, u * u * 0.8 + ny * ny * 0.5)))
          local l = light(u * 0.9, ny, nz) - (1 - pl) ^ 3 * 0.34 + (pl > 0.8 and 0.07 * max(0, s) or 0)
          -- Grinze quando è floscio, tiraggio lucido quando è pieno.
          if s < 0.5 then l = l - max(0, sin(u * 26 + q * 2 + sin(q * 3) * 2)) ^ 3 * 0.2 * (0.6 - s) else l = l + max(0, 1 - abs(u + 0.35) * 4) * 0.1 * s end
          l = l + (hash(x // 3, y // 2, 5) - 0.5) * 0.07
          local yy = floor(y + dip * (1 - u * u) * v + 0.5)
          g.set(x, yy, HIDE, l)
          if dip > 0 then g.set(x, yy + 1, HIDE, l - 0.05) end
        end
      end
    end
  end
  -- Toppe cucite (forme 1 e 2): sono i punti che cederanno.
  if tear < 1 then for i, t in ipairs(TEARS) do
    local cx, cy = floor(t[1] * (66 + 16 * s) + sh), t[2]
    local rx, ry = t[3] - 4, t[4] - 2
    for yy = floor(cy - ry), math.ceil(cy + ry) do for xx = floor(cx - rx), math.ceil(cx + rx) do if ((xx - cx) / rx) ^ 2 + ((yy - cy) / ry) ^ 2 < 1 then g.tint(xx, yy, -0.1) end end end
    for a = 0, 11 do local q = a / 12 * 2 * PI g.px(cx + cos(q) * rx, cy + sin(q) * ry, "#2a1418", true) if a % 2 == 0 then g.px(cx + cos(q) * (rx + 1.6), cy + sin(q) * (ry + 1.2), "#e6ae78", true) end end
  end end
  -- Cinghie come tendini, con la fibbia: tese da gonfio.
  for _, c in ipairs { -0.36, 0.36 } do
    if not (P.form == 3 and c > 0) then
      g.part()
      for y = TOP, BOT + 1 do
        local v = (y - TOP) / h
        local cx = c * (62 + 22 * s * sin(min(1, v * 1.1) * PI) ^ 0.7) + sh
        for i = -2, 2 do g.set(floor(cx + i), y, IRON, 0.52 - abs(i + 0.6) * 0.12 + ((y * 3) % 7 == 0 and i == 0 and 0.2 or 0)) end
      end
      g.plate(c * 72 + sh - 4, -73, 8, 7, BRASS, 0.6, function(_, _, i, j) if i > 1 and i < 6 and j > 1 and j < 5 then return IRON, -0.4 end end)
    end
  end
  -- Tavole: quella murata in alto, quella che porta la bocca in basso.
  local grain = function(x, y, i, j) return (hash(x // 9, y) - 0.5) * 0.16 - ((x + 100) % 31 == 0 and 0.24 or 0) end
  g.plate(-82, TOP - 4, 164, 6, WOOD, 0.5, grain)
  g.plate(-66 + sh * 0.5, BOT - 1, 132, 9, WOOD, 0.56, grain)
  for i = -5, 5 do g.px(i * 12 + sh * 0.5, BOT + 1, "#f8e8b0", true) g.px(i * 12 + 1 + sh * 0.5, BOT + 2, "#58432c", true) end
  -- Occhi: due valvole d'ottone con la palpebra che si alza.
  local eyes = type(P.eyes) == "table" and P.eyes or { P.eyes or 0.5, P.eyes or 0.5 }
  for i, sg in ipairs { -1, 1 } do
    local ex, ey = sg * (43 + 6 * s) + sh, -68
    local hang = P.form == 3 and sg > 0
    if hang then
      -- Una valvola penzola dalla sua cinghia.
      ex, ey = ex + 6 + sin(f * 0.5) * 1.5, ey + 15
      g.limb { x0 = ex - 5, y0 = ey - 17, x1 = ex, y1 = ey - 7, r = 1.3, ramp = IRON, k = 0.2 }
    end
    g.ball { cx = ex, cy = ey, rx = 10, ry = 9.4, ramp = BRASS, k = -0.02 }
    local open = eyes[i] * 6.4
    g.part()
    for y = floor(ey - 7), math.ceil(ey + 7) do for x = floor(ex - 7), math.ceil(ex + 7) do
      local dx, dy = x + 0.5 - ex, y + 0.5 - ey
      local d = math.sqrt(dx * dx + dy * dy)
      if d < 6.6 then
        if abs(dy) < open then
          local gl = P.glow or 0.3
          g.set(x, y, FIRE, max(0.02, gl * (1.05 - d / 8)))
        else g.set(x, y, BRASS, 0.44 - dy * 0.03 + (abs(abs(dy) - open) < 1 and 0.3 or 0)) end
      end
    end end
    if open > 2 then g.px(ex, ey, "#fffbe0") g.px(ex + 1, ey, "#ffe27a") g.px(ex, ey + 1, "#ffb040") end
    for a = 0, 7 do local q = a / 8 * 2 * PI + 0.4 g.px(ex + cos(q) * 8.4, ey + sin(q) * 7.9, "#30262a", true) end
  end
  -- Bocca: collare di cuoio, anello d'ottone, sportello.
  local m = P.mouth or "ajar"
  local lip = m == "slack" and 3 or 0
  g.ball { cx = sh * 0.6, cy = MY + lip * 0.4, rx = 24, ry = 21 + lip * 0.5, mat = function(u, v, x, y)
    return HIDE, -0.12 - max(0, sin(math.atan(y - MY, x) * 14)) ^ 2 * 0.2
  end }
  local R = 17
  g.part()
  for y = MY - 19, MY + 19 + lip do for x = -20, 20 do
    local dx, dy = x + 0.5, (y + 0.5 - MY)
    if lip > 0 and dy > 0 then dy = dy * 18 / (18 + lip) end
    local d = math.sqrt(dx * dx + dy * dy)
    if d < 19 then
      local a = math.atan(dy, dx)
      local xx = floor(x + sh * 0.6)
      if d > R - 2 then
        g.set(xx, y, BRASS, 0.5 - dy / 19 * 0.26 - dx / 19 * 0.14 + (d > R + 1 and -0.12 or 0.1))
      elseif m == "shut" then
        -- Sportello a spicchi, chiuso: una rosetta d'ottone.
        local k = (a / (PI / 4) + 8) % 1
        g.set(xx, y, BRASS, 0.42 - dy / 19 * 0.2 + (k < 0.12 and -0.3 or (0.5 - k) * 0.3) - (d < 4 and -0.2 or 0))
      else
        local gape = m == "ajar" and 5 + 2 * s or 15
        local k = (a / (PI / 4) + 8) % 1
        if d > gape + (k - 0.5) * (m == "ajar" and 5 or 2) then g.set(xx, y, BRASS, 0.34 - dy / 19 * 0.18 + (k < 0.15 and -0.24 or (0.5 - k) * 0.3))
        else
          -- La gola: anelli che scendono, e la brace in fondo.
          local ring = floor(d / 3)
          local gl = P.glow or 0.2
          if m == "slack" then g.set(xx, y, HIDE, 0.16 + (ring % 2 == 0 and 0.1 or 0) + max(0, dy) * 0.012)
          else g.set(xx, y, FIRE, max(0.02, gl * (0.8 - d / 16) + (ring % 2 == 0 and 0.05 or -0.03))) end
        end
      end
    end
  end end
  -- Lingua: l'ancia che vibra.
  if m == "open" or m == "slack" then
    local ty = m == "slack" and 13 or 4 + sin(f * 2) * 2
    g.limb { x0 = sh * 0.6, y0 = MY - 6, x1 = sh * 0.6 + (m == "slack" and 2 or 0), y1 = MY + ty, r0 = 2.6, r1 = 1.6, ramp = m == "slack" and HIDE or BRASS, k = m == "slack" and 0.1 or -0.04 }
  end
end

local function dust(g, n, f, x, y, r)
  for i = 0, n - 1 do local a, d = hash(i, 1) * 2 * PI, r * (0.4 + hash(i, 2) * 0.6) g.fxp(x + cos(a) * d, y + sin(a) * d * 0.7 + f, i % 3 == 0 and "#fbe2b8" or "#be8a54") end
end

-- ─── Animazioni ──────────────────────────────────────────────────────────

local ANIMS = {}
local function add(name, n, fn)
  local fr = {}
  for i = 0, n - 1 do local g = F.cell(FW, FH, { foot = 1, amp = 0.55 }) fn(g, i, i / (n - 1)) fr[#fr + 1] = g.image() end
  ANIMS[#ANIMS + 1] = { name = name, frames = fr }
end
for form = 1, 3 do
  for _, m in ipairs { "shut", "ajar", "open", "slack" } do
    add("f" .. form .. "_" .. m, 12, function(g, i, k)
      bellows(g, { form = form, s = m == "slack" and k - 0.35 or k, mouth = m, f = i, glow = ({ 0.34, 0.8, 0.95 })[form],
        eyes = m == "slack" and 0.12 or (form == 1 and 0.3 or 0.7) + 0.3 * k })
    end)
  end
end
-- trans1: l'inspirazione che stappa tutto; gli occhi si spalancano uno dopo l'altro.
add("trans1", 12, function(g, i, k)
  bellows(g, { form = i < 9 and 1 or 2, s = min(1, k * 1.3), mouth = i < 10 and "open" or "ajar", f = i, shake = i > 3 and (i % 2 * 2 - 1) or 0, glow = 0.3 + k * 0.6, eyes = { i > 4 and 1 or 0.3, i > 6 and 1 or 0.3 } })
end)
-- trans2: il cuoio cede.
add("trans2", 12, function(g, i, k)
  bellows(g, { form = i < 6 and 2 or 3, s = i < 5 and 0.8 + i * 0.05 or max(0.1, 1 - (i - 4) * 0.13), tear = i < 4 and 0.01 or min(1, (i - 3) / 5), mouth = i < 5 and "shut" or "slack", f = i, shake = i < 8 and (i % 2 * 4 - 2) or 0, glow = 0.9, eyes = i < 5 and 1 or 0.4 })
  if i >= 4 and i < 9 then for q, t in ipairs(TEARS) do g.haze(t[1] * 72, t[2] - (i - 4) * 2, 6 + (i - 4) * 2.4, 5 + (i - 4) * 1.6, "#fbe2b8", 0.9 - (i - 4) * 0.16) end dust(g, 14, (i - 4) * 3, 0, -66, 60 + i * 4) end
end)
-- death (12 fotogrammi: 5 d'aria dentro, uno fermo, 6 di cuoio che si adagia; i tempi sono in ventilabro_view.gd).
add("death", 12, function(g, i, k)
  if i < 6 then local q = min(1, i / 4) bellows(g, { form = 3, s = lerp(0.1, 1, q), mouth = i < 5 and "open" or "ajar", f = i, glow = 0.9, eyes = 0.4 + 0.6 * q })
  else local q = (i - 5) / 6 bellows(g, { form = 3, s = lerp(1, -0.45, q ^ 0.8), mouth = q < 0.8 and "ajar" or "slack", f = i, glow = 0.9 * (1 - q), eyes = max(0, 1 - q * 1.1) }) end
end)

-- ─── Uscita ──────────────────────────────────────────────────────────────

local sheet = Image(FW * 12, FH * #ANIMS, ColorMode.RGB)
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
      spr.frames[n].duration = 0.1
    end
    spr:newTag(n - #a.frames + 1, n).name = a.name
    parts[#parts + 1] = string.format('"%s":{"row":%d,"n":%d,"ms":100}', a.name, row - 1, #a.frames)
  end
  spr.layers[1].name = "ventilabro"
end)
spr:saveAs(ROOT .. "art/aseprite/bosses/ventilabro_gd.aseprite")
spr:close()
sheet:saveAs(ANIM .. "boss2_ventilabro.png")
local out = io.open(ANIM .. "boss2_ventilabro.json", "w")
out:write(string.format('{"w":%d,"h":%d,"foot":%d,"still":[38,6,124,98,66],"anims":{%s}}\n', FW, FH, FH, table.concat(parts, ",")))
out:close()

-- Note d'aria: un ricciolo che gira. Le colonne sono più lunghe, il ritorno è azzurro.
local fx = Image(24, 8, ColorMode.RGB)
local ART = {
  { ".kkkkk..", "kwwwppk.", "kwppkppk", "kpk.kwpk", "kpkkkwpk", "kpwwwppk", ".kppppk.", "..kkkk.." },
  { "..kkkk..", ".kwwwpk.", ".kwkkpk.", ".kwwppk.", ".kpppkk.", ".kwppk..", "..kpk...", "...k...." },
  { ".kkkkk..", "kccccbk.", "kcbbkbbk", "kbk.kcbk", "kbkkkcbk", "kbcccbbk", ".kbbbbk.", "..kkkk.." },
}
local COL = { k = "#080a14", w = "#fff6e0", p = "#ff8c86", c = "#f6fbe6", b = "#6fd6ff" }
for n, a in ipairs(ART) do for y, row in ipairs(a) do for x = 1, 8 do local c = COL[row:sub(x, x)] if c then local q = K.col(c) fx:drawPixel((n - 1) * 8 + x - 1, y - 1, app.pixelColor.rgba(q[1], q[2], q[3], 255)) end end end end
fx:saveAs(ANIM .. "ventilabro_fx.png")

local props = Image(80 + 36 * 2, 48, ColorMode.RGB)
for i = 0, 4 do
  local g = K.canvas(16, 16, { ox = 8, oy = 8 })
  if i < 4 then
    -- In corsa: rotola di taglio.
    local a = i / 4 * PI
    g.ball { cx = 0, cy = 0, rx = 6, ry = 2 + 4 * abs(cos(a)), ramp = BRASS, k = 0.08 }
    g.ball { cx = 0, cy = 0, rx = 3, ry = 1 + 2 * abs(cos(a)), ramp = HIDE, k = 0.1 }
    g.px(cos(a) * 5, sin(a) * 2, "#fffbe0", true)
  else
    g.ball { cx = 0, cy = 0, rx = 6.6, ry = 5, ramp = BRASS } g.ball { cx = 0, cy = -0.6, rx = 4, ry = 2.8, ramp = HIDE, k = 0.06 }
    g.limb { x0 = -1, y0 = -1, x1 = 4, y1 = -4, r = 1.1, ramp = IRON, k = 0.3 }
  end
  props:drawImage(g.image(), Point(i * 16, 0))
end
-- Il pezzo di canna caduto dal soffitto: tronco d'organo spezzato, piantato di traverso.
for i = 0, 1 do
  local g = K.canvas(36, 48, { ox = 18, oy = 46 })
  g.lathe { cx = function(t) return 3 * (1 - t) end, y0 = -42, y1 = -4, w = function(t) return 12.5 + t end, yaw = 0.2, mat = function(u, t, x, y)
    if t < 0.16 * hash(floor(u * 4), 2) + 0.02 then return nil end
    if t > 0.5 and t < 0.76 and abs(u) < 0.42 - (t - 0.5) * 0.6 then return IRON, i == 1 and 0.3 or -0.3 end
    if (t > 0.3 and t < 0.36) or t > 0.92 then return GOLD, -0.04 end
    return i == 1 and K.COLD or BRASS, (hash(floor(u * 6), y // 5) - 0.5) * 0.12 - (t > 0.8 and 0.08 or 0)
  end }
  g.ball { cx = 3, cy = -40, rx = 10, ry = 3, ramp = IRON, k = -0.2 }
  for q = 0, 6 do g.ball { cx = -15 + q * 5, cy = -2 + hash(q, 3) * 2, rx = 2 + hash(q) * 1.6, ry = 1.6, ramp = q % 2 == 0 and WOOD or BRASS, k = -0.06 } end
  props:drawImage(g.image(), Point(80 + i * 36, 0))
end
props:saveAs(ANIM .. "ventilabro_props.png")
return #ANIMS .. " animazioni del Ventilabro, foglio " .. sheet.width .. "x" .. sheet.height
