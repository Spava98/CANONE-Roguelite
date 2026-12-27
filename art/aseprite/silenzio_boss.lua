-- Il Silenzio, il coro che tiene la nota (docs/plan/boss-redesign.md §24). In Aseprite: dofile di questo file.
-- Esce in godot/assets/anim/ (view/silenzio_view.gd):
--   silenzio_glow.png    448×74 per tre righe: il chiarore dietro il coro pieno, a metà, un filo (stanza finale, da x 16 y 22)
--   silenzio_coro.png    celle 40×58, piedi in fondo. Righe: sei sagome del coro, poi cinque sagome del Sagrato.
--                        Colonne: 0–5 fila davanti con la bocca da aperta a chiusa, 6–11 fila dietro, 12 e 13 il bordo che si accende
--   boss2_silenzio.png + .json   la figura di mezzo, 64×84: ferma, bocca, respiro, tace, bordo
--   silenzio_fx.png      celle 40×24: segno della corona, segno acceso; poi i puntini (pieno, vuoto) 12×12

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sqrt, sin, cos, PI = K.hash, math.floor, math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.pi
local pc = app.pixelColor
local NOTE, BONE = "#fffaf0", "#d8d4c8"
local FRONT = K.ramp { "#030304", "#070709", "#0c0c0e", "#121214", "#1a1a1c", "#242324" }
local BACK = K.ramp { "#161617", "#1b1b1c", "#212122", "#282829", "#302f30", "#3a3938" }
local GLOW = K.ramp { "#0e0e10", "#161617", "#201f20", "#2c2b2a", "#3a3936", "#4a4843", "#5a5850", "#716e66", "#8c8a80", "#aca89c" }

local function put(img, x, y, c, a)
  x, y = floor(x), floor(y)
  if x < 0 or y < 0 or x >= img.width or y >= img.height then return end
  c = K.col(c)
  a = a or 1
  local o = img:getPixel(x, y)
  if a < 1 and pc.rgbaA(o) > 0 then
    c = { K.lerp(pc.rgbaR(o), c[1], a), K.lerp(pc.rgbaG(o), c[2], a), K.lerp(pc.rgbaB(o), c[3], a) }
    a = 1
  end
  img:drawPixel(x, y, pc.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), floor(a * 255 + 0.5)))
end
local function cloud(x, y, n)
  local x0, y0 = floor(x), floor(y)
  local a, b = K.smooth(0, 1, x - x0), K.smooth(0, 1, y - y0)
  local t = K.lerp(hash(x0, y0, n), hash(x0 + 1, y0, n), a)
  return K.lerp(t, K.lerp(hash(x0, y0 + 1, n), hash(x0 + 1, y0 + 1, n), a), b)
end

-- ─── Il chiarore ─────────────────────────────────────────────────────────────────────────────────────────────────

local GW, GH = 448, 74
local glow = Image(GW, GH * 3, ColorMode.RGB)
for r = 0, 2 do for y = 0, GH - 1 do for x = 0, GW - 1 do
  local d = abs(x - GW / 2 + 0.5) / (GW / 2)
  -- Più vivo all'altezza delle teste e dietro la figura di mezzo; in basso si spegne nel nero del pavimento.
  local up = K.smooth(GH, 26, y) * (0.72 + 0.28 * K.smooth(-14, 22, y))
  local halo = max(0, 1 - sqrt(((x - GW / 2) / 74) ^ 2 + ((y - 20) / 44) ^ 2))
  local v
  if r == 0 then v = up * (0.62 - 0.2 * d * d) + halo * 0.34
  elseif r == 1 then v = up * (0.36 - 0.2 * d) + halo * 0.3
  else v = up * max(0, 0.2 - 0.32 * d) + halo ^ 1.4 * 0.36 end
  -- Grana di gesso, a colpi di mano obliqui.
  v = v * (0.9 + (cloud((x + y * 0.7) / 26, (y - x * 0.1) / 5, 3) - 0.5) * 0.5 + (cloud(x / 5, y / 4, 4) - 0.5) * 0.16)
  local a = 1
  if y > GH - 12 then a = (GH - y) / 12 end
  if hash(x, y, 9) < a then put(glow, x, y + r * GH, K.shade(GLOW, max(0, min(0.99, v)), x, y, 0.7)) end
end end end
glow:saveAs(ANIM .. "silenzio_glow.png")

-- ─── Le sagome ───────────────────────────────────────────────────────────────────────────────────────────────────

local CW, CH = 40, 58
local function ell(cx, cy, rx, ry) return function(x, y) return ((x + 0.5 - cx) / rx) ^ 2 + ((y + 0.5 - cy) / ry) ^ 2 <= 1 end end
-- Corpo di veste: spalle a `y0`, larghezza per punti {t, semilarghezza}.
local function robe(cx, y0, y1, pts)
  local w = K.curve(pts)
  return function(x, y) local t = (y + 0.5 - y0) / (y1 - y0) return t >= 0 and t <= 1 and abs(x + 0.5 - cx) <= w(t) end
end
local function box(x0, y0, x1, y1) return function(x, y) return x >= x0 and x < x1 and y >= y0 and y < y1 end end
local function tri(cx, y0, y1, w) return function(x, y) local t = (y + 0.5 - y0) / (y1 - y0) return t >= 0 and t <= 1 and abs(x + 0.5 - cx) <= w * t end end
local H = CH
-- Ognuna: parti da dietro in avanti, e dov'è la bocca.
local FIG = {
  -- Monaco col cappuccio a punta.
  { mouth = { 20, 22 }, robe(20, 25, H, { { 0, 5 }, { 0.18, 12 }, { 1, 14.5 } }), robe(20, 5, 30, { { 0, 0.6 }, { 0.3, 5 }, { 0.62, 8.2 }, { 1, 7.4 } }), ell(20, 20, 5, 6) },
  -- Alto, con la mitra.
  { mouth = { 20, 20 }, robe(20, 25, H, { { 0, 4 }, { 0.14, 10.5 }, { 1, 12.5 } }), robe(20, 1, 13, { { 0, 0.5 }, { 0.55, 5.6 }, { 1, 5 } }), box(18, 21, 22, 28), ell(20, 17, 5.2, 6.4), box(18, 27, 22, 46) },
  -- Donna col velo lungo.
  { mouth = { 20, 23 }, robe(20, 28, H, { { 0, 6 }, { 0.2, 12 }, { 1, 13.5 } }), robe(20, 10, 46, { { 0, 3 }, { 0.12, 7.4 }, { 0.5, 9 }, { 1, 12 } }), ell(20, 20.5, 4.6, 6) },
  -- Largo, con la gorgiera.
  { mouth = { 20, 20 }, robe(20, 27, H, { { 0, 8 }, { 0.16, 14.5 }, { 1, 16.5 } }), ell(20, 16.5, 6.6, 7.4), ell(20, 27, 11, 3.6) },
  -- Bambino, coi capelli a scodella.
  { mouth = { 20, 32 }, robe(20, 38, H, { { 0, 4 }, { 0.25, 9 }, { 1, 11 } }), box(14, 24, 26, 32), ell(20, 25.5, 6.6, 5.8), ell(20, 29, 5, 5.6), robe(20, 37, 43, { { 0, 4 }, { 1, 8 } }) },
  -- Vecchio curvo, calvo, i ciuffi ai lati.
  { mouth = { 18, 26 }, ell(23, 35, 12, 11), robe(20, 33, H, { { 0, 9 }, { 0.3, 13 }, { 1, 14 } }), ell(12.5, 22.5, 2.6, 2.6), ell(23.5, 22.5, 2.6, 2.6), ell(18, 21.5, 5.6, 7) },
}
-- Quelli del Sagrato, riconoscibili solo dalla forma: due sono nel coro, scelti dal seme della partita.
local NPC = {
  -- Maestro: capelli lunghi e la barba che scende sul petto.
  { mouth = { 20, 24 }, robe(20, 28, H, { { 0, 6 }, { 0.16, 12 }, { 1, 14 } }), robe(20, 9, 33, { { 0, 3 }, { 0.2, 8 }, { 0.6, 9 }, { 1, 7 } }), ell(20, 19, 5.4, 7), robe(20, 25, 46, { { 0, 5 }, { 0.35, 5.6 }, { 1, 0.8 } }) },
  -- Liutaio: il basco largo, storto, e il riccio di un violino dietro la spalla.
  { mouth = { 20, 24 }, box(31, 20, 33, 40), ell(32, 19, 2.8, 2.8), robe(20, 29, H, { { 0, 6 }, { 0.14, 12.5 }, { 1, 13 } }), ell(20, 20.5, 6, 7.4), ell(18.5, 14.5, 9.6, 4), box(17, 9, 19, 12) },
  -- Custode: cappuccio tondo, mantellina corta, il mazzo di chiavi al fianco.
  { mouth = { 20, 20 }, robe(20, 26, H, { { 0, 6 }, { 0.2, 10.5 }, { 1, 13 } }), ell(33, 45, 3.6, 3.6), box(31, 38, 33, 43), robe(20, 26, 40, { { 0, 6 }, { 0.5, 11 }, { 1, 13 } }), ell(20, 17.5, 8, 10), ell(20, 18.5, 4.8, 6.2) },
  -- Archivista: minuta, la crocchia in cima con due penne infilate.
  { mouth = { 20, 29 }, tri(28, 8, 17, 1.2), tri(12, 9, 17, 1.2), robe(20, 33, H, { { 0, 4 }, { 0.2, 9 }, { 1, 11.5 } }), ell(20, 16, 4.8, 4.4), ell(20, 25, 6.4, 7) },
  -- Campanara: il fazzoletto col nodo di lato, un braccio alzato alla corda.
  { mouth = { 18, 24 }, box(32, 0, 33, 40), robe(18, 28, H, { { 0, 6 }, { 0.14, 11 }, { 1, 13.5 } }), robe(30.5, 13, 36, { { 0, 2.4 }, { 0.3, 2.8 }, { 1, 5 } }), ell(32, 12.5, 3, 3.2), ell(8.5, 22, 3.4, 2), ell(9, 26, 2, 3.4), ell(18, 19.5, 6.2, 8), ell(18, 14, 6.8, 4.4) },
}
local ROWS = #FIG + #NPC

-- Dal contorno alla figura: nera, con un filo di chiarore dove dietro c'è luce, e una fuga dove una parte passa davanti all'altra.
local function paint(img, ox, oy, w, h, at, ramp, rims, only)
  for y = 0, h - 1 do for x = 0, w - 1 do
    local p = at(x, y)
    if p then
      local out = 0
      if not at(x, y - 1) and y > 0 then out = 3 elseif not at(x - 1, y) or not at(x + 1, y) then out = 2
      elseif not at(x - 1, y - 1) or not at(x + 1, y - 1) then out = 1 end
      local low = K.smooth(h - 2, h * 0.45, y)
      if only then
        if out > 0 and hash(x, y, 3) < low + 0.2 then put(img, ox + x, oy + y, NOTE, (out > 1 and 1 or 0.5) * low) end
      else
        local v = 0.3 + low * 0.25 + sin(x * 1.15 + sin(y * 0.16) * 1.2) * 0.14 * (p == 1 and 1 or 0.3)
        put(img, ox + x, oy + y, K.shade(ramp, max(0, min(0.99, v)), x, y, 0.5))
        if out > 0 and low > 0.04 then put(img, ox + x, oy + y, rims[out], 0.25 + 0.75 * low)
        elseif at(x, y - 1) and at(x, y - 1) ~= p and p > 1 then put(img, ox + x, oy + y, rims[1], 0.42 * low)
        elseif (at(x, y - 1) or p) < p or (at(x - 1, y) or p) > p or (at(x + 1, y) or p) > p then put(img, ox + x, oy + y, ramp[1]) end
      end
    end
  end end
end
-- La bocca: 0 spalancata, col puntino della nota dentro, 5 chiusa.
local function mouth(img, x, y, f, back, k)
  k = k or 1
  local ry = ({ 3.4, 2.9, 2.2, 1.5, 0.9, 0 })[f + 1] * k
  local rx = ({ 2.4, 2.3, 2.1, 1.9, 1.7, 0 })[f + 1] * k
  local lip = back and "#4a4843" or "#3a3936"
  if f == 5 then for i = -1, 1 do put(img, x + i, y, back and "#121213" or "#2c2b2a") end return end
  for j = -6, 6 do for i = -6, 6 do
    local d = (i / (rx + 0.9)) ^ 2 + (j / (ry + 0.9)) ^ 2
    if d <= 1 then put(img, x + i, y + j, (i / rx) ^ 2 + (j / ry) ^ 2 <= 1 and "#000000" or lip) end
  end end
  if f < 4 then
    local n = f == 0 and 1 or 0
    for j = -n, n do put(img, x, y + j, NOTE, f == 3 and 0.5 or 1) end
    if f == 0 and not back then put(img, x - 1, y, BONE) put(img, x + 1, y, BONE) end
  end
end

local coro = Image(CW * 14, CH * ROWS, ColorMode.RGB)
local RF, RB = { "#4a4843", "#8c8a80", "#d8d4c8" }, { "#3a3938", "#5a5850", "#8c8a80" }
for r = 1, ROWS do
  local f = FIG[r] or NPC[r - #FIG]
  local m = f.mouth
  local function at(x, y)
    if x < 0 or x >= CW or y >= CH then return nil end
    for i = #f, 1, -1 do if f[i](x, y) then return i end end
  end
  for q = 0, 13 do
    local ox, oy = q * CW, (r - 1) * CH
    local back = q >= 6 and q < 12 or q == 13
    paint(coro, ox, oy, CW, CH, at, back and BACK or FRONT, back and RB or RF, q >= 12)
    if q < 12 then mouth(coro, ox + m[1], oy + m[2], q % 6, back) end
  end
end
coro:saveAs(ANIM .. "silenzio_coro.png")

-- ─── La figura di mezzo ──────────────────────────────────────────────────────────────────────────────────────────

local FW, FH = 64, 84
-- sh: spalle alzate, m: bocca 0–5, head: capo chino, rim: solo il bordo.
local function tall(img, ox, oy, o)
  local s, hd = o.sh or 0, o.head or 0
  local hy = 21 + hd - s * 0.3
  local parts = {
    robe(32, 32 - s, FH, { { 0, 9 }, { 0.1, 19 }, { 0.4, 21 }, { 1, 27 } }),
    robe(32, 3 + hd - s * 0.3, 42 - s * 0.6, { { 0, 2 }, { 0.16, 8 }, { 0.4, 12.4 }, { 0.75, 13 }, { 1, 17 } }),
    ell(32, hy, 8, 11),
    robe(23.5, 42 - s, 62 - s * 0.5, { { 0, 4 }, { 0.5, 7 }, { 1, 8.5 } }),
    robe(40.5, 42 - s, 62 - s * 0.5, { { 0, 4 }, { 0.5, 7 }, { 1, 8.5 } }),
    ell(32, 60 - s * 0.5, 6, 3.4),
  }
  local function at(x, y)
    if x < 0 or x >= FW or y >= FH then return nil end
    for i = #parts, 1, -1 do if parts[i](x, y) then return i end end
  end
  paint(img, ox, oy, FW, FH, at, FRONT, { "#5a5850", "#aca89c", "#fffaf0" }, o.rim)
  if o.rim then return end
  -- Il volto non c'è: un ovale più nero di tutto il resto, col bordo del cappuccio appena segnato.
  for y = 0, FH - 1 do for x = 0, FW - 1 do
    if at(x, y) == 3 then
      local d = ((x + 0.5 - 32) / 8) ^ 2 + ((y + 0.5 - hy) / 11) ^ 2
      put(img, ox + x, oy + y, d > 0.78 and (y < hy and "#3a3936" or "#1a1a1c") or "#000000")
    end
  end end
  -- Sulla veste, cinque righi che seguono l'orlo: il solo ornamento.
  for n = 0, 4 do for x = 6, 57 do
    local y = floor(70 + n * 2.6 - ((x - 32) / 26) ^ 2 * 5 + 0.5)
    if at(x, y) == 1 then put(img, ox + x, oy + y, n == 2 and "#8c8a80" or "#3a3936", (n == 2 and 0.85 or 0.8) * (0.55 + 0.45 * hash(x, n, 5))) end
  end end
  mouth(img, ox + 32, oy + floor(hy + 5), o.m or 0, false, 1.35)
end
local ANIMS = {
  { "ferma", 1, 1000, function() return {} end },
  { "bocca", 4, 90, function(i) return { m = i + 1 } end },
  { "respiro", 8, 170, function(i) return { sh = ({ 0, 1, 2, 3, 4, 4, 2, 1 })[i + 1], m = ({ 4, 3, 2, 1, 1, 2, 3, 4 })[i + 1] } end },
  { "tace", 6, 120, function(i) return { m = i, head = max(0, i - 2) } end },
  { "bordo", 1, 1000, function() return { rim = true } end },
}
local cols = 8
local sheet, js = Image(FW * cols, FH * #ANIMS, ColorMode.RGB), {}
for r, a in ipairs(ANIMS) do
  for i = 0, a[2] - 1 do tall(sheet, i * FW, (r - 1) * FH, a[4](i)) end
  js[#js + 1] = string.format('"%s":{"row":%d,"n":%d,"ms":%d}', a[1], r - 1, a[2], a[3])
end
js[#js + 1] = '"f1_idle":{"row":0,"n":1,"ms":1000}'
sheet:saveAs(ANIM .. "boss2_silenzio.png")
local fh = io.open(ANIM .. "boss2_silenzio.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"anims":{%s}}', FW, FH, table.concat(js, ",")))
fh:close()

-- ─── Segno della corona e puntini ────────────────────────────────────────────────────────────────────────────────

local fx = Image(40 * 2 + 12 * 2, 24, ColorMode.RGB)
for q = 0, 1 do
  local c, e = q == 0 and BONE or NOTE, q == 0 and "#5a5850" or "#d8d4c8"
  for i = 0, 200 do
    local a = PI + i / 200 * PI
    -- Come si scrive: più spesso in cima, sottile ai capi.
    local t = 0.6 + 2.2 * sin(i / 200 * PI)
    for k = 0, 4 do local r = 17 - t * k / 4 put(fx, q * 40 + 20 + cos(a) * r, 20 + sin(a) * r, k == 4 and e or c) end
  end
  for y = -2, 2 do for x = -2, 2 do if x * x + y * y <= 5 then put(fx, q * 40 + 20 + x, 17 + y, c) end end end
end
for q = 0, 1 do for y = -4, 4 do for x = -4, 4 do
  local d = abs(x) + abs(y)
  if q == 0 and d <= 4 then put(fx, 86 + x, 12 + y, d == 4 and "#2c5f78" or d <= 1 and "#e6f8ff" or "#6fd6ff")
  elseif q == 1 and d == 4 then put(fx, 98 + x, 12 + y, "#8c8a86") elseif q == 1 and d < 4 then put(fx, 98 + x, 12 + y, "#080a14") end
end end end
fx:saveAs(ANIM .. "silenzio_fx.png")
return string.format("coro %dx%d, figura %dx%d", coro.width, coro.height, sheet.width, sheet.height)
