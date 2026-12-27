-- Passaggi fra i livelli (docs/plan/passaggi.md), generati in Aseprite headless:
--   aseprite.exe -b --script art/aseprite/passaggi.lua
-- Stessa resa «lume» di lume_kit.lua: luce continua ridotta a scale corte con retino di Bayer 4×4.
-- Esce in godot/assets/passages/:
--   passages.png  18×(112×80), una riga per bioma d'arrivo: 10 fotogrammi d'apertura e 8 di ciclo; centro in (56, 44)
--   shaft_<bioma>.png  480×270, parete del pozzo della discesa, si ripete in verticale

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local OUT = ROOT .. "godot/assets/passages/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local pc = app.pixelColor
local shade, hash, smooth, ramp = K.shade, K.hash, K.smooth, K.ramp
local function rgba(c, a) return pc.rgba(math.floor(c[1]), math.floor(c[2]), math.floor(c[3]), a or 255) end
local function blank(w, h) local i = Image(w, h, ColorMode.RGB) i:clear(0) return i end

local DARK = ramp { "#020308", "#04070f", "#070d1a", "#0b1526", "#102036", "#1e3e5b", "#417386", "#a9c9b8" }
local INK = K.col("#04060e")
local VOID = ramp { "#030303", "#08080a", "#111113", "#201f20", "#3a3936", "#6e6b64", "#b9b5aa", "#fffaf0" }
local BOOKS = { K.WINE, K.WOOD, K.PLUM, K.VERD, K.ROSE, K.NAVY }

-- ─── Il buco nel pavimento ─────────────────────────────────────────────
local PW, PH, PX, PY = 112, 80, 56, 44
local RX, RY = 38, 25
local OPEN, LOOP = 10, 8

-- Parete interna: a = posizione lungo il giro (−1..1), d = profondità in pixel, f = fotogramma del ciclo.
local WELL = {
  canneto = function(a, d, f)
    -- Dentro una canna d'organo: ottone scanalato, l'acqua della Navata ci cola giù.
    local flute = math.abs(((a * 9) % 1) - 0.5) * 2
    local col = math.floor(a * 26)
    if hash(col, 4) > 0.45 and (d - f * 3 + hash(col, 1) * 24) % 24 < 9 + hash(col, 2) * 8 then return K.COLD, 0.86 - d / 60 end
    return K.BRASS, 0.72 - d / 44 - flute * 0.2 + (d % 12 < 1 and 0.2 or 0)
  end,
  biblioteca = function(a, d, f)
    -- Scaffali che scendono a spirale: i ripiani sono i gradini.
    local s = d + (a + 1) * 9
    local row, yy = math.floor(s / 10), s % 10
    if yy < 2 then return K.WOOD, (yy < 1 and 0.95 or 0.6) - d / 60 end
    local b = math.floor(a * 17 + row * 0.37)
    if yy < 3 + hash(b, row, 2) * 3 then return K.PLUM, 0.06 end
    local e = (a * 17 + row * 0.37) % 1
    return BOOKS[1 + math.floor(hash(b, row, 5) * 6)], 0.66 - d / 48 - (e < 0.25 and 0.25 or 0) + (yy > 6 and yy < 7 and 0.18 or 0)
  end,
  campanile = function(a, d, f)
    -- La bocca di una campana capovolta: bronzo liscio con i cordoni.
    local v = 0.66 - d / 42 + 0.22 * math.cos(a * 5 + 0.8)
    if d % 9 < 1 then v = v + 0.24 elseif d % 9 < 2 then v = v - 0.18 end
    return K.BRASS, v
  end,
  silenzio = function(a, d, f)
    return VOID, 0.24 - d / 40 + (hash(math.floor(a * 20), math.floor(d / 4)) > 0.86 and 0.1 or 0)
  end,
}
local GLOW = { canneto = K.GOLD, biblioteca = K.LILAC, campanile = K.FIRE, silenzio = VOID }
local RIM = { canneto = K.BRASS, biblioteca = K.WOOD, campanile = K.BRASS, silenzio = VOID }

local function passage(id, i)
  local img = blank(PW, PH)
  local o = i < OPEN and smooth(0, 1, (i + 1) / OPEN) or 1
  local f = i < OPEN and 0 or i - OPEN
  local rim = id == "silenzio" and 0 or smooth(0.55, 1, o)
  for y = 0, PH - 1 do for x = 0, PW - 1 do
    local dx, dy = x + 0.5 - PX, y + 0.5 - PY
    local ang = math.atan(dy / RY, dx / RX)
    -- Orlo spezzato: finché si apre (e per sempre, nel Silenzio) segue le lastre rotte.
    local seg = math.floor((ang + math.pi) / (2 * math.pi) * 14)
    local jag = (hash(seg, 3) - 0.5) * 0.34 * (id == "silenzio" and 1 or 1 - rim)
    local s = math.max(0.02, o * (1 + jag) * (id == "silenzio" and 0.92 or 1))
    local q = math.sqrt((dx / RX) ^ 2 + (dy / RY) ^ 2) / s
    local r, v, a
    if q < 0.86 then
      -- Dentro: si vede la parete di fondo che scende, poi la luce del bioma di sotto.
      local rx, ry = RX * s * 0.86, RY * s * 0.86
      local u = math.max(-0.999, math.min(0.999, dx / rx))
      local depth = dy + ry * math.sqrt(1 - u * u)
      r, v = WELL[id](math.asin(u) / (math.pi / 2), depth, f)
      v = v * (0.55 + 0.45 * math.sqrt(1 - u * u))
      local g = math.exp(-((dx / rx) ^ 2 * 2.2 + ((dy - ry * 0.45) / ry) ^ 2 * 3.2))
      local pulse = 0.8 + 0.2 * math.sin(f / LOOP * 2 * math.pi)
      if id == "silenzio" then
        v = v * (1 - g)
        -- Le cinque righe del pentagramma si piegano e cadono nel buio.
        local line = (dx + math.sin(dy * 0.13) * 5) % 13
        if line < 1 and depth > 2 and (depth + f * 2) % 16 < 12 then v = 0.62 - depth / 46 end
      elseif g * pulse > 0.34 then r, v = GLOW[id], (g * pulse - 0.2) * 1.15 end
      if q > 0.80 and dy < 0 then v = v * 0.55 end
    elseif q < 1 then
      if rim > 0 then
        local nx, ny = dx / RX, dy / RY
        local e = (q - 0.86) / 0.14
        r, v = RIM[id], 0.46 - 0.26 * nx * (e - 0.3) * 2 - 0.34 * ny * (e < 0.5 and -1 or 1) + (e < 0.22 and -0.2 or 0)
        if id == "campanile" and e > 0.4 and e < 0.6 then v = v - 0.24 end
        if id == "canneto" and e > 0.75 then v = v + 0.2 end
        if id == "biblioteca" and ((ang + math.pi) * 5) % 1 < 0.1 then v = 0.08 end
        if rim < 1 and hash(x, y, i) > rim then r, v = DARK, 0.1 end
      elseif id == "silenzio" then
        r, v = VOID, 0.60 + 0.3 * math.sin(ang * 3 + f / LOOP * 2 * math.pi) * (o >= 1 and 1 or 0.3)
        if q < 0.93 then v = v * 0.3 end
      else r, v = DARK, 0.42 - 0.2 * dy / RY end
    elseif rim > 0 and dy > 0 and q < 1.13 then
      -- Spessore dell'orlo, verso chi guarda.
      r, v = RIM[id], (0.26 - 0.2 * dx / RX) * rim
      if q > 1.10 then r, v = nil, nil a = 190 end
    else
      -- Crepe nelle lastre e ombra tutt'attorno.
      local arm = math.abs(((ang + 9.5) * 11 / (2 * math.pi)) % 1 - 0.5 + math.sin(q * 9 + seg) * 0.05)
      if q < 1.12 + 0.36 * hash(math.floor((ang + 9.5) * 11 / (2 * math.pi)), 7) and arm < 0.035 / q then a = 220
      elseif q < 1.18 then a = math.floor(130 * (1.18 - q) / 0.18) end
    end
    if r then img:drawPixel(x, y, rgba(shade(r, v, x, y, 0.8)))
    elseif a then img:drawPixel(x, y, rgba(INK, a)) end
  end end
  -- La corda della campana, che scende dal buio in alto fino in fondo alla bocca.
  if id == "campanile" and o > 0.8 then
    for y = 0, PY + 6 do
      local x = PX + math.floor(math.sin(y * 0.05 + f / LOOP * 2 * math.pi) * 1.2 + 0.5)
      local al = math.floor(255 * smooth(0, 26, y))
      img:drawPixel(x, y, rgba(K.col((y - f) % 3 == 0 and "#7a5230" or "#d8b070"), al))
      img:drawPixel(x + 1, y, rgba(K.col("#3a2418"), al))
    end
  end
  -- Fogli sparsi attorno alla scala dei libri.
  if id == "biblioteca" and o > 0.6 then
    for k = 0, 8 do
      local an = hash(k, 1) * 6.283
      local x, y = math.floor(PX + math.cos(an) * RX * (1.16 + hash(k, 2) * 0.16)), math.floor(PY + math.sin(an) * RY * (1.2 + hash(k, 3) * 0.2))
      for j = 0, 2 do for m = 0, 4 do
        if x + m < PW and y + j < PH and x > 0 and y > 0 then img:drawPixel(x + m, y + j, rgba(K.IVORY[j == 1 and m % 2 == 0 and 4 or 6])) end
      end end
    end
  end
  return img
end

-- ─── I pozzi della discesa ─────────────────────────────────────────────
local function blocks(s, y, bw, bh, seed)
  local row = math.floor(y / bh)
  local sx = s + (row % 2) * bw / 2
  local v = (hash(math.floor(sx / bw), row, seed) - 0.5) * 0.16
  local ex, ey = sx % bw, y % bh
  if ex < 1 or ey < 1 then return v - 0.2 elseif ey < 2 then return v + 0.12 end
  return v
end
-- Campana capovolta, bocca in alto: distanza dal suo asse e altezza 0–1 dalla bocca al fondo.
local function upbell(dx, v, hw)
  if v < 0 or v > 1 then return nil end
  local w = hw * (1 - 0.28 * smooth(0, 0.28, v) - 0.12 * v - 0.2 * smooth(0.75, 1, v))
  if math.abs(dx) > w then return nil end
  return 0.62 - 0.34 * dx / w - 0.2 * (dx / w) ^ 2 + ((v < 0.05 or math.abs(v - 0.3) < 0.025) and 0.28 or 0)
end
local SHAFT = {
  sagrato = function(s, y)
    local n = ((s + 45) % 90) - 45
    local yy = y % 135
    local e = math.min(13 - math.abs(n), yy < 50 and 13 - math.sqrt(n * n + (yy - 50) ^ 2 * 0.5) or 105 - yy)
    if e > 0 then
      if e < 1.5 then return K.STONE, 0.9 end
      if (n + yy) % 9 < 1 or (n - yy) % 9 < 1 then return K.STONE, 0.1 end
      return hash(math.floor((n + yy) / 9), math.floor((n - yy) / 9)) > 0.75 and K.GOLD or K.COLD, 0.72
    end
    return K.STONE, 0.46 + blocks(s, y, 30, 15, 2)
  end,
  navata = function(s, y)
    local c = math.floor(s / 6)
    if hash(c, 9) > 0.72 and (y * 1 + hash(c, 1) * 270) % 90 < 64 then return K.COLD, 0.55 + 0.3 * hash(c, math.floor(y / 5) % 18) end
    if y % 135 < 9 then return K.BRASS, (y % 135 < 2 and 0.85 or 0.45) end
    return K.NAVY, 0.44 + blocks(s, y, 34, 15, 4)
  end,
  canneto = function(s, y)
    local n = math.floor(s / 22)
    local u = (s % 22) / 11 - 1
    if math.abs(u) > 0.9 then return K.BRASS, 0.03 end
    local m = (y + math.floor(hash(n, 3) * 9) * 30) % 270
    if m < 14 and math.abs(u) < 0.6 then return K.BRASS, m > 11 and 0.95 or 0.06 end
    local v = 0.56 - 0.3 * u - 0.26 * u * u
    if m > 200 and m < 203 or m > 208 and m < 210 then v = v + 0.25 end
    return hash(n, 8) > 0.8 and K.GOLD or K.BRASS, v
  end,
  biblioteca = function(s, y)
    local row, yy = math.floor(y / 27), y % 27
    if yy < 3 then return K.WOOD, yy < 1 and 0.95 or 0.5 end
    local p = s % 96
    if p < 5 then return K.WOOD, 0.62 - p * 0.08 end
    local b = math.floor(s / 6)
    if yy < 6 + hash(b, row, 2) * 9 or hash(b, row, 3) > 0.92 then return K.PLUM, 0.1 end
    local e = s % 6
    return BOOKS[1 + math.floor(hash(b, row, 5) * 6)], 0.62 + (e < 1 and 0.12 or (e > 5 and -0.3 or 0)) + ((yy > 18 and yy < 20) and 0.16 or 0)
  end,
  campanile = function(s, y)
    local yy = y % 135
    local n = ((s + 40 + math.floor(y / 135) * 58) % 116) - 58
    local b = upbell(n, (yy - 34) / 54, 27)
    if b then return K.BRASS, b end
    if yy >= 90 and yy < 101 then return K.WOOD, yy < 92 and 0.9 or 0.5 + (hash(math.floor(s / 9), 2) - 0.5) * 0.2 end
    if math.abs(n) < 2 and yy >= 88 and yy < 91 then return K.BRASS, 0.7 end
    return K.PLUM, 0.40 + blocks(s, y, 26, 15, 6)
  end,
  silenzio = function(s, y)
    -- Niente pareti: righe di pentagramma che si spezzano e qualche pietra rimasta a mezz'aria.
    local l = s % 24
    if l < 1 and hash(math.floor(s / 24), math.floor(y / 27)) > 0.4 then return VOID, 0.8 end
    local h = hash(math.floor(s / 18), math.floor(y / 15), 7)
    if h > 0.9 and l > 3 and l < 15 and y % 15 > 4 then return VOID, 0.6 - (y % 15) * 0.015 end
    return VOID, 0.04
  end,
}
local function shaft(id)
  local img = blank(480, 270)
  for y = 0, 269 do for x = 0, 479 do
    -- Interno di un cilindro: i motivi si stringono verso i bordi, il fondo sta nella nebbia.
    local u = (x + 0.5 - 240) / 246
    local s = math.asin(u) * 210 + 960
    local r, v = SHAFT[id](s, y)
    local side = math.abs(u)
    v = v * (0.10 + 0.95 * smooth(0.12, 0.72, side)) * (1 - 0.45 * smooth(0.82, 1, side)) * (u < 0 and 1 or 0.84)
    img:drawPixel(x, y, rgba(shade(r, v, x, y, 0.9)))
  end end
  return img
end

app.fs.makeAllDirectories(OUT)
local ids = { "canneto", "biblioteca", "campanile", "silenzio" }
local sheet = blank(PW * (OPEN + LOOP), PH * #ids)
for r, id in ipairs(ids) do
  for i = 0, OPEN + LOOP - 1 do sheet:drawImage(passage(id, i), Point(i * PW, (r - 1) * PH)) end
end
sheet:saveAs(OUT .. "passages.png")
for id in pairs(SHAFT) do shaft(id):saveAs(OUT .. "shaft_" .. id .. ".png") end
print("passaggi: ok")
