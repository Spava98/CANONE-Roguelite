-- Schermata iniziale ("premi un tasto"), generata in Aseprite headless:
--   aseprite.exe -b --script art/aseprite/title.lua
-- Una persona sola davanti alla grande vetrata della cattedrale sommersa; nel riflesso, il coro intero.
-- La luce è un campo continuo ridotto a una sola scala di blu con dithering di Bayer 4×4.
-- Esce in godot/assets/title/ (pezzi animati da view/splash_scene.gd):
--   bg.png      700×270  (110 px in più per lato: nel menu la vista si sposta) parete, archi, vetrata e cantora (sopra la linea dell'acqua, y < 206)
--   glass.png   700×270  solo i vetri accesi, in oro: si somma quando si preme un tasto
--   choir.png   480×64   il coro riflesso, già capovolto (riga 0 = linea dell'acqua)
--   fg.png      480×270  pilastri vicini in controluce, davanti all'acqua
--   logo.png    la scritta CANONE

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local OUT = ROOT .. "godot/assets/title/"
local W, H, WATER, CX = 480, 270, 206, 240

local pc = app.pixelColor
local function hex(s, a)
  local n = tonumber(s:sub(2), 16)
  return pc.rgba((n >> 16) & 255, (n >> 8) & 255, n & 255, a or 255)
end
local function ramp(t) local o = {} for i, s in ipairs(t) do o[i] = hex(s) end return o end
local STONE = ramp { "#020308", "#04070f", "#070d1a", "#0b1526", "#102036", "#162d48", "#1e3e5b", "#2b5570", "#417386", "#6b9c9f", "#a9c9b8" }
local COLD = ramp { "#12324c", "#1c4f6c", "#2b7590", "#4aa3b4", "#86cfcf", "#c9f0dc", "#f6fbe6" }
local GOLD = ramp { "#3a2a22", "#6b4a26", "#a5742f", "#dba441", "#ffcf5c", "#ffe9a0", "#fffbe0" }
local ROSE = ramp { "#2a1f4a", "#43337a", "#6a55ac", "#9a86d6", "#c9bcf0", "#e8e2fa", "#fffbe0" }
local INK = hex("#020308")

local BAYER = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } }
-- Colore della scala per una luce 0–1, con dithering tra due gradini vicini.
local function shade(r, v, x, y)
  local k = math.max(0, math.min(0.999, v)) * (#r - 1)
  local i = math.floor(k)
  if k - i > (BAYER[y % 4 + 1][x % 4 + 1] + 0.5) / 16 then i = i + 1 end
  return r[math.min(#r, i + 1)]
end
local function hash(a, b, c)
  local h = math.sin(a * 127.1 + b * 311.7 + (c or 0) * 74.7) * 43758.5453
  return h - math.floor(h)
end
local function smooth(a, b, x) x = math.max(0, math.min(1, (x - a) / (b - a))) return x * x * (3 - 2 * x) end

-- Arco a sesto acuto: distanza dal bordo (> 0 dentro). d semiluce, sp imposta, h alzata.
local function arch(x, y, cx, d, sp, h)
  local dx = math.abs(x - cx)
  if y >= sp then return d - dx end
  local c = (h * h - d * d) / (2 * d)
  local dy = sp - y
  return (d + c) - math.sqrt((dx + c) * (dx + c) + dy * dy)
end

-- ─── Vetrata ────────────────────────────────────────────────────────────
local WD, WSP, WH, SILL = 42, 134, 56, 196
local OX, OY, OR = CX, 113, 16
local LANCETS = { { CX - 27, 146, 17 }, { CX, 138, 19 }, { CX + 27, 146, 17 } }

-- Vetro in (x, y): scala di colore e luce, oppure nil se è pietra o piombo.
local function glass(x, y)
  local px, py = x + 0.5, y + 0.5
  if y >= SILL or arch(px, py, CX, WD - 3, WSP, WH - 4) < 0 then return nil end
  -- La luce viene da dietro, forte al centro.
  local fall = 1 - math.sqrt(((px - CX) / 62) ^ 2 + ((py - 140) / 84) ^ 2)
  local dx, dy = px - OX, py - OY
  local r = math.sqrt(dx * dx + dy * dy)
  if r < OR + 2 then
    if r > OR then return nil end
    if r < 3.2 then return GOLD, 0.95 end
    if r < 4.6 then return nil end
    local a = (math.atan(dy, dx) / (2 * math.pi) * 8 + 8) % 1
    local edge = math.min(a, 1 - a) * r * 2 * math.pi / 8
    if edge < 0.65 then return nil end
    if r > 11 and r < 12.1 then return nil end
    local s = math.floor((math.atan(dy, dx) / (2 * math.pi) * 8 + 8) % 8)
    if r >= 12.1 then return s % 2 == 0 and COLD or GOLD, 0.62 + 0.2 * hash(s, 3) end
    return s % 2 == 0 and ROSE or COLD, 0.66 + 0.18 * hash(s, 1)
  end
  for li, l in ipairs(LANCETS) do
    local e = arch(px, py, l[1], 11, l[2], l[3])
    if e > 0 then
      if e < 1 then return COLD, 0.35 + fall * 0.3 end
      -- Piombi a losanghe, un medaglione dorato per lancetta.
      local u, v = (px - l[1]) + (py - l[2]) * 0.62, (px - l[1]) - (py - l[2]) * 0.62
      -- Quello centrale fa da aureola alla cantora.
      local my, mr = li == 2 and 167 or 162, li == 2 and 10 or 7.5
      local md = math.sqrt((px - l[1]) ^ 2 + (py - my) ^ 2)
      if md < mr then
        if md > mr - 1.1 then return nil end
        if li ~= 2 and md > 2.8 and (math.abs(px - l[1]) < 0.6 or math.abs(py - my) < 0.6) then return nil end
        return li ~= 2 and md < 2.8 and COLD or GOLD, 0.7 + fall * 0.25
      end
      if u % 9 < 0.95 or v % 9 < 0.95 then return nil end
      local cell = hash(math.floor(u / 9), math.floor(v / 9), li)
      local r2 = cell > 0.86 and ROSE or (cell > 0.74 and GOLD or COLD)
      return r2, 0.36 + fall * 0.55 + (cell - 0.5) * 0.2
    end
  end
  -- Pennacchi tra il rosone e le lancette: piccoli vetri scuri.
  local e = arch(px, py, CX, WD - 3, WSP, WH - 4)
  if e > 2 and r > OR + 4 and py < 136 and (px + py) % 7 > 1 and (px - py) % 7 > 1 then return COLD, 0.2 + fall * 0.3 end
  return nil
end

-- ─── Archi della navata, dal fondo verso chi guarda ─────────────────────
-- d semiluce, sp imposta, h alzata, base luce della pietra.
local FRAMES = {
  { d = 66, sp = 128, h = 82, l = 0.56 },
  { d = 98, sp = 116, h = 104, l = 0.50 },
  { d = 140, sp = 100, h = 126, l = 0.42 },
}
local NEAR = { d = 196, sp = 84, h = 150 }

-- Luce che la vetrata getta intorno a sé.
local function halo(x, y)
  local r = math.sqrt(((x - CX) / 1.15) ^ 2 + (y - 138) ^ 2)
  return math.exp(-math.max(0, r - 34) / 62)
end

-- Conci: fughe orizzontali ogni bh, verticali sfalsate; `e` distanza dal bordo.
local function blocks(x, y, bw, bh, seed)
  local row = math.floor(y / bh)
  local ox = x + (row % 2) * bw / 2
  local v = (hash(math.floor(ox / bw), row, seed) - 0.5) * 0.07
  if y % bh == 0 or math.floor(ox) % bw == 0 then v = v - 0.07 end
  return v
end

local function stone(x, y)
  local px, py = x + 0.5, y + 0.5
  local hl = halo(px, py)
  -- In alto il buio lascia spazio alla scritta.
  local dark = 0.38 + 0.62 * smooth(16, 104, y)
  for k = #FRAMES, 1, -1 do
    local f = FRAMES[k]
    local e = arch(px, py, CX, f.d, f.sp, f.h)
    if e < 0 then
      e = -e
      local v = f.l * (0.25 + 1.25 * hl)
      -- Modanature: spigolo acceso dalla vetrata, gola scura, toro.
      local lit = hl * 0.9 + 0.12
      if e < 1 then v = v + 0.34 * lit
      elseif e < 3 then v = v * 0.4
      elseif e < 5 then v = v + 0.16 * lit
      elseif e < 6 then v = v * 0.5
      else v = v * math.exp(-(e - 6) / (26 + k * 8)) + blocks(x, y, 14 + k * 4, 7 + k * 2, k) * (0.4 + hl) end
      -- Capitello e base.
      if py > f.sp - 3 and py < f.sp + 4 and e < 9 + k * 2 then
        v = (py < f.sp - 1) and v + 0.2 * lit or v * 0.7 + 0.05
      end
      -- Umidità: la pietra scurisce vicino all'acqua, con un filo di luce riflessa.
      v = v * (1 - 0.35 * smooth(188, 206, y)) + 0.07 * hl * smooth(198, 206, y)
      return v * dark
    end
  end
  -- Parete di fondo.
  local v = 0.10 + 0.34 * hl + blocks(x, y, 16, 8, 9)
  local e = -arch(px, py, CX, WD, WSP, WH)
  if y < SILL + 3 and e < 4 then
    if e < 0 then v = 0.07 -- traforo e piombi in controluce
    elseif e < 1 then v = 0.74
    elseif e < 2.2 then v = 0.16
    else v = 0.5 end
  end
  if y >= SILL and y < SILL + 3 and math.abs(px - CX) < WD + 5 then v = y == SILL and 0.8 or 0.3 end
  return v * (0.55 + 0.45 * smooth(40, 110, y))
end

-- ─── Cantora, di spalle: semilarghezze per riga, dal cappuccio all'orlo ──
local CLOAK = { 1, 2, 3, 3, 4, 4, 4, 4, 4, 3, 4, 6, 7, 8, 8, 8, 8, 8, 8, 8, 8, 8, 9, 9, 9, 9, 10, 10, 10, 11, 11, 11, 12, 12, 13, 13, 14, 13 }

local function put(img, x, y, c) if x >= 0 and y >= 0 and x < img.width and y < img.height then img:drawPixel(x, y, c) end end

-- `flip`: −1 per il riflesso (capovolta e schiacciata di 0,8). rim colore del filo di luce.
local function figure(img, cx, foot, rows, fill, rim, inner, flip, squash)
  local n = #rows
  for i = 1, n do
    local w = rows[i]
    local y = flip and foot + math.floor((n - i) * squash) or foot - (n - i)
    for x = -w, w - 1 do
      local edge = x == -w or x == w - 1
      local top = i <= 2 or (i >= 11 and i <= 13 and math.abs(x + 0.5) > rows[i - 1])
      local c = fill
      if (edge and i < n - 6) or top then c = rim
      elseif edge or (math.abs(x + 0.5) == w - 1.5 and i > 13 and i < 26) then c = inner
      -- Pieghe del mantello.
      elseif i > 16 and ((x == -3 and i < 34) or (x == 2 and i > 20) or (x == 6 and i > 27)) then c = inner end
      put(img, cx + x, y, c)
    end
  end
end

-- Il diapason, lungo come un pastorale.
local function fork(img, x, foot, c, c2)
  for y = foot - 46, foot do put(img, x, y, y < foot - 28 and c or c2) end
  for y = foot - 60, foot - 48 do put(img, x - 2, y, c) put(img, x + 2, y, c) end
  for dx = -2, 2 do put(img, x + dx, foot - 47, c) end
end

local function save(img, name) img:saveAs(OUT .. name) end
local function blank(w, h) local i = Image(w, h, ColorMode.RGB) i:clear(0) return i end

-- ─── bg.png e glass.png ─────────────────────────────────────────────────
local SIDE = 110
local bg, gl = blank(W + SIDE * 2, H), blank(W + SIDE * 2, H)
for y = 0, H - 1 do
  for x = -SIDE, W + SIDE - 1 do
    local r, v
    local open = y < WATER and arch(x + 0.5, y + 0.5, CX, WD, WSP, WH) > 0
    if open then r, v = glass(x, y) end
    if r then
      put(bg, x + SIDE, y, shade(r, v, x, y))
      put(gl, x + SIDE, y, shade(GOLD, v + 0.12, x, y))
    else
      put(bg, x + SIDE, y, y < WATER and shade(STONE, stone(x, y), x, y) or STONE[2])
    end
  end
end
-- Gradino di pietra su cui sta la cantora.
for y = 0, 5 do
  local hw = ({ 27, 29, 30, 38, 40, 41 })[y + 1]
  for x = -hw, hw - 1 do
    local v = (y == 0 or y == 3) and 0.62 - math.abs(x) / 90 or 0.16
    put(bg, SIDE + CX + x, 200 + y, shade(STONE, v, CX + x, 200 + y))
  end
end
fork(bg, SIDE + CX + 13, 200, hex("#ffe9a0"), hex("#a5742f"))
figure(bg, SIDE + CX, 200, CLOAK, hex("#060a14"), hex("#ffe9a0"), hex("#1a2f44"))
-- La cantora resta in controluce: niente vetro acceso dove c'è lei.
local mask = blank(W, H)
fork(mask, CX + 13, 200, INK)
figure(mask, CX, 200, CLOAK, INK, INK, INK)
for y = 0, H - 1 do for x = 0, W - 1 do if pc.rgbaA(mask:getPixel(x, y)) > 0 or y >= 200 then put(gl, x + SIDE, y, 0) end end end
save(bg, "bg.png")
save(gl, "glass.png")

-- ─── choir.png ──────────────────────────────────────────────────────────
local ch = blank(W, 64)
for _, p in ipairs { { 150, 3 }, { 330, 3 }, { 174, 1 }, { 306, 1 }, { 197, 0 }, { 283, 0 }, { 218, -1 }, { 262, -1 } } do
  local rows = {}
  for i = 1, #CLOAK - 4 + p[2] do rows[i] = CLOAK[math.min(#CLOAK, i)] end
  figure(ch, p[1], 5 + p[2], rows, hex("#050a14"), hex("#86cfcf"), hex("#1c4f6c"), true, 0.95)
end
save(ch, "choir.png")

-- ─── fg.png ─────────────────────────────────────────────────────────────
local fg = blank(W, H)
for y = 0, H - 1 do
  for x = 0, W - 1 do
    local e = -arch(x + 0.5, y + 0.5, CX, NEAR.d, NEAR.sp, NEAR.h)
    if e > 0 then
      local v = 0.05
      local lit = 0.35 * smooth(10, 120, y) * (1 - 0.6 * smooth(190, 262, y))
      if e < 1 then v = 0.12 + lit
      elseif e > 4 and e < 6 then v = 0.08 + lit * 0.45
      elseif e > 13 and e < 15 then v = 0.07 + lit * 0.25 end
      if math.abs(y - NEAR.sp) < 4 and e < 20 then v = y == NEAR.sp - 3 and 0.26 or 0.09 end
      if y > 240 and e < 26 then v = y == 241 and 0.3 or v * 0.8 end
      put(fg, x, y, shade(STONE, v, x, y))
    end
  end
end
save(fg, "fg.png")

-- ─── logo.png: capitali romane, aste piene e filetti sottili ────────────
local LH, PAD, GAP = 38, 3, 11
-- Ogni lettera: larghezza e funzione dentro/fuori in coordinate continue (0..w, 0..LH).
local function serif(x, y, x0, x1, top) -- filetto con raccordo curvo verso l'asta
  local yy = top and y or LH - y
  if yy < 0 or yy > 5 or x < x0 - 4 or x > x1 + 4 then return false end
  if yy < 1.6 then return true end
  local d = x < x0 and x0 - x or (x > x1 and x - x1 or 0)
  return d < 4 * (1 - (yy - 1.6) / 3.4) ^ 2.4
end
local function seg(x, y, x0, y0, x1, y1, w) -- asta diagonale di larghezza orizzontale w
  if y < y0 or y > y1 then return false end
  local m = x0 + (x1 - x0) * (y - y0) / (y1 - y0)
  return math.abs(x - m) <= w / 2
end
local function ring(x, y, cx, rx, ry, thick)
  local dy = (y - LH / 2) / ry
  local o = ((x - cx) / rx) ^ 2 + dy * dy
  local i = ((x - cx) / (rx - thick)) ^ 2 + ((y - LH / 2) / (ry - 1.9)) ^ 2
  return o <= 1 and i >= 1
end
local L = {
  C = { 32, function(x, y)
    if ring(x, y, 19, 19, LH / 2 + 0.4, 6.4) and x < 28 then return true end
    return (x >= 28.4 and x <= 30.6 and ((y > 1 and y < 12) or (y > LH - 11 and y < LH - 1))) or (ring(x, y, 19, 19, LH / 2 + 0.4, 6.4) and x < 30)
  end },
  A = { 37, function(x, y)
    return seg(x, y, 18, 0, 5, LH, 2.4) or seg(x, y, 17.6, 0, 31, LH, 6.4) or (y > 23.4 and y < 25.6 and x > 9 and x < 27)
      or serif(x, y, 4, 6, false) or serif(x, y, 28, 33.6, false)
  end },
  N = { 38, function(x, y)
    return (x > 5 and x < 7.6) or (x > 30.6 and x < 33.2) or seg(x, y, 6, 0, 31, LH, 7.4)
      or serif(x, y, 5, 7.6, false) or serif(x, y, 30.6, 33.2, true) or (y < 1.6 and x > 0 and x < 8)
  end },
  O = { 40, function(x, y) return ring(x, y, 20, 20, LH / 2 + 0.4, 6.6) end },
  E = { 28, function(x, y)
    if x > 4 and x < 10 then return true end
    if serif(x, y, 4, 10, true) or serif(x, y, 4, 10, false) then return true end
    if y < 1.7 and x > 4 and x < 25 then return true end
    if y > LH - 1.7 and x > 4 and x < 27 then return true end
    if math.abs(y - 18.5) < 1 and x > 4 and x < 20 then return true end
    if x > 19 and x < 20.8 and math.abs(y - 18.5) < 4 then return true end
    if x <= 25 and x > 23 and y < 8 then return x > 25 - 2 * (1 - y / 9) end
    if x <= 27 and x > 24.6 and y > LH - 9 then return x > 27 - 2.4 * (1 - (LH - y) / 10) end
    return false
  end },
}
local word, lw = { "C", "A", "N", "O", "N", "E" }, -GAP
for _, c in ipairs(word) do lw = lw + L[c][1] + GAP end
local lg = blank(lw + PAD * 2, LH + PAD * 2)
local on = {}
local ox = PAD
for _, c in ipairs(word) do
  for y = 0, LH - 1 do
    for x = 0, L[c][1] - 1 do
      local n = 0
      for sy = 0, 3 do for sx = 0, 3 do if L[c][2](x + (sx + 0.5) / 4, y + (sy + 0.5) / 4) then n = n + 1 end end end
      if n >= 8 then on[(y + PAD) * 1000 + x + ox] = true end
    end
  end
  ox = ox + L[c][1] + GAP
end
local TONES = ramp { "#a5742f", "#d8a850", "#f0d698", "#f6ebc8", "#fffbe8" }
for y = 0, lg.height - 1 do
  for x = 0, lg.width - 1 do
    if on[y * 1000 + x] then
      local v = 0.86 - 0.78 * smooth(8, LH, y - PAD)
      if not on[(y - 1) * 1000 + x] or not on[y * 1000 + x - 1] then v = v + 0.22 end
      if not on[(y + 1) * 1000 + x] then v = v - 0.12 end
      put(lg, x, y, shade(TONES, v, x, y))
    else
      local near = false
      for dy = -1, 1 do for dx = -1, 1 do near = near or on[(y + dy) * 1000 + x + dx] end end
      if near or on[(y - 2) * 1000 + x - 1] then put(lg, x, y, INK) end
    end
  end
end
save(lg, "logo.png")
print(string.format("logo %dx%d", lg.width, lg.height))
