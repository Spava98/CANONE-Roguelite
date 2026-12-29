-- Il Sagrato (docs/plan/sagrato-art.md), generato in Aseprite headless:
--   aseprite.exe -b --script art/aseprite/sagrato.lua
-- Stesso metodo di title.lua: la luce è un campo continuo ridotto a scale di pochi colori con dithering di Bayer 4×4.
-- Un transetto sommerso largo due schermate: al centro la vetrata del titolo (il Portale), ai lati quattro cappelle.
-- Esce in godot/assets/hub/:
--   wall.png    960×212  la parete, vetri compresi        glass.png  960×212  solo i vetri della vetrata, in oro
--   floor.png   960×268  il pavimento (y 212..480); dove c'è acqua è trasparente: sotto ci va il riflesso
--   column.png  96×150   colonna colossale (lato sinistro e destro): il fusto si perde nel buio
--   bell.png    9×(116×72) la campana grande che oscilla, da sinistra a destra (perno in 58, 12)
--   choir.png   960×60   il coro riflesso nelle due vasche (riga 0 = y 300): 14 posti, uno per boss
--   rose.png    5×(52×52) i vetri del rosone ancora spenti, uno per bioma
--   wall_dark.png, floor_dark.png, bell_dark.png  parete, pavimento e campana ferma quando non è tornato nessuno
--                       (docs/plan/sagrato-desolato.md): SagratoView li mescola con quelli accesi, cappella per cappella
--   organ.png   148×160  le canne accese dell'organo, da sovrapporre a quelle spente nella parete
-- I personaggi escono da sagrato_npcs.lua.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local OUT = ROOT .. "godot/assets/hub/"
local M = {}
local W, WALL, H, CX = 960, 212, 480, 480
M.W, M.WALL, M.H, M.CX = W, WALL, H, CX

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
-- Materiali delle cappelle, sempre a partire dal buio della pietra.
local BRASS = ramp { "#04070f", "#0d1322", "#1f1d26", "#3a2a22", "#6b4a26", "#a5742f", "#dba441", "#ffe9a0" }
local WOOD = ramp { "#04070f", "#0c1120", "#1a1720", "#2e211f", "#4c3322", "#7a5230", "#a5742f", "#dba441" }
local WARM = ramp { "#04070f", "#0a0f1c", "#16151f", "#2a1f22", "#463024", "#6b4a26", "#a5742f", "#dba441", "#ffcf5c" }
local INK = hex("#020308")
M.STONE, M.COLD, M.GOLD, M.ROSE, M.hex, M.ramp = STONE, COLD, GOLD, ROSE, hex, ramp

local BAYER = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } }
local function bayer(x, y) return (BAYER[y % 4 + 1][x % 4 + 1] + 0.5) / 16 end
local function shade(r, v, x, y)
  local k = math.max(0, math.min(0.999, v)) * (#r - 1)
  local i = math.floor(k)
  if k - i > bayer(x, y) then i = i + 1 end
  return r[math.min(#r, i + 1)]
end
local function hash(a, b, c)
  local h = math.sin(a * 127.1 + b * 311.7 + (c or 0) * 74.7) * 43758.5453
  return h - math.floor(h)
end
local function smooth(a, b, x) x = math.max(0, math.min(1, (x - a) / (b - a))) return x * x * (3 - 2 * x) end
M.shade, M.hash, M.smooth, M.bayer = shade, hash, smooth, bayer

-- Chi manca dal Sagrato (docs/plan/sagrato-desolato.md): la sua cappella è spenta e vuota. Senza nessuno dentro,
-- le immagini sono quelle di sempre. Chiavi: maestro, liutaio, archivista, custode, campanara.
local AWAY = {}
M.AWAY = AWAY
-- Telo buttato sopra un mobile: pieghe verticali e orlo irregolare; nil fuori.
local function cloth(dx, y, hw, top, bottom)
  local sag = 1.6 * math.sin(dx * 0.17 + 1) + 0.9 * math.sin(dx * 0.41)
  local flare = hw + (y - top) * 0.10
  if math.abs(dx) > flare or y < top + math.max(0, (math.abs(dx) - hw + 5) * 0.7) or y > bottom + sag then return nil end
  local fold = math.sin(dx * 0.62 + 0.8 * math.sin(dx * 0.19 + y * 0.03))
  local v = 0.36 + 0.13 * fold - 0.10 * smooth(top, bottom, y) + (dx < 0 and 0.03 or 0)
  if y < top + 3 then v = v + 0.16 end
  if y > bottom + sag - 1.4 then v = 0.14 end
  return v
end

local function put(img, x, y, c) if x >= 0 and y >= 0 and x < img.width and y < img.height then img:drawPixel(x, y, c) end end
local function blank(w, h) local i = Image(w, h, ColorMode.RGB) i:clear(0) return i end
M.put, M.blank = put, blank

-- Arco a sesto acuto: distanza dal bordo (> 0 dentro). d semiluce, sp imposta, h alzata.
local function arch(x, y, cx, d, sp, h)
  local dx = math.abs(x - cx)
  if y >= sp then return d - dx end
  local c = (h * h - d * d) / (2 * d)
  local dy = sp - y
  return (d + c) - math.sqrt((dx + c) * (dx + c) + dy * dy)
end

-- ─── La vetrata: quella del titolo, 1,4 volte più grande ────────────────
local WD, WSP, WH, SILL = 60, 112, 88, 198
local OY, OR = 78, 23
local LANCETS = { { CX - 38, 128, 25, 15.5 }, { CX, 117, 28, 16 }, { CX + 38, 128, 25, 15.5 } }

local function glass(x, y)
  local px, py = x + 0.5, y + 0.5
  if y >= SILL or arch(px, py, CX, WD - 4, WSP, WH - 6) < 0 then return nil end
  local fall = 1 - math.sqrt(((px - CX) / 88) ^ 2 + ((py - 122) / 122) ^ 2)
  local dx, dy = px - CX, py - OY
  local r = math.sqrt(dx * dx + dy * dy)
  if r < OR + 2.4 then
    if r > OR then return nil end
    if r < 4.2 then return GOLD, 0.97 end
    if r < 5.6 then return nil end
    -- Dodici spicchi, come i semitoni; un giro interno di petali.
    local a = (math.atan(dy, dx) / (2 * math.pi) * 12 + 12.5) % 12
    local fa = a % 1
    local edge = math.min(fa, 1 - fa) * r * 2 * math.pi / 12
    if edge < 0.62 then return nil end
    if r > 14.6 and r < 15.9 then return nil end
    local s = math.floor(a)
    if r >= 15.9 then return s % 2 == 0 and GOLD or COLD, 0.62 + 0.22 * hash(s, 3) end
    return s % 3 == 0 and ROSE or COLD, 0.68 + 0.2 * hash(s, 1)
  end
  for li, l in ipairs(LANCETS) do
    local e = arch(px, py, l[1], l[4], l[2], l[3])
    if e > 0 then
      if e < 1 then return COLD, 0.32 + fall * 0.3 end
      local my, mr = li == 2 and 146 or 154, li == 2 and 11.5 or 9
      local md = math.sqrt((px - l[1]) ^ 2 + (py - my) ^ 2)
      if md < mr then
        if md > mr - 1.2 then return nil end
        if md > 3.4 and md < 4.4 then return nil end
        if md > 3.4 and (math.abs(px - l[1]) < 0.6 or math.abs(py - my) < 0.6) then return nil end
        return md < 3.4 and (li == 2 and ROSE or COLD) or GOLD, 0.68 + fall * 0.28
      end
      -- Fascia in basso: cinque righe di pentagramma con le note, in piombo.
      if py > 178 then
        if math.floor(py) % 4 == 2 then return nil end
        local n = math.floor((px - l[1] + 20) / 8)
        local ny = 181 + math.floor(hash(n, li, 5) * 4) * 4
        if math.abs((px - l[1] + 20) % 8 - 4) < 1.6 and math.abs(py - ny) < 1.6 then return GOLD, 0.9 end
        return COLD, 0.34 + fall * 0.4
      end
      local u, v = (px - l[1]) + (py - l[2]) * 0.62, (px - l[1]) - (py - l[2]) * 0.62
      if u % 10 < 0.95 or v % 10 < 0.95 then return nil end
      local cell = hash(math.floor(u / 10), math.floor(v / 10), li)
      local r2 = cell > 0.86 and ROSE or (cell > 0.74 and GOLD or COLD)
      return r2, 0.36 + fall * 0.55 + (cell - 0.5) * 0.2
    end
  end
  local e = arch(px, py, CX, WD - 4, WSP, WH - 6)
  if e > 2 and r > OR + 5 and py < 112 and (px + py) % 8 > 1 and (px - py) % 8 > 1 then return COLD, 0.2 + fall * 0.3 end
  return nil
end

-- ─── Luci ───────────────────────────────────────────────────────────────
-- Alone freddo della vetrata.
local function halo(x, y)
  local r = math.sqrt(((x - CX) / 1.2) ^ 2 + (y - 126) ^ 2)
  return math.exp(-math.max(0, r - 48) / 74) * (AWAY.maestro and 0.62 or 1)
end
-- Lumi caldi delle cappelle: x, y, raggio, forza, di chi sono.
local LAMPS = {
  { 196, 178, 40, 0.85, "archivista" }, { 264, 150, 30, 0.6, "archivista" }, { 232, 92, 24, 0.35, "archivista" },
  { 704, 190, 34, 0.8, "custode" }, { 756, 190, 34, 0.8, "custode" }, { 730, 120, 46, 0.35, "custode" },
  { 60, 203, 38, 0.9, "liutaio" }, { 104, 150, 26, 0.45, "liutaio" },
  { 846, 190, 28, 0.7, "campanara" }, { 910, 190, 28, 0.6, "campanara" },
}
local function lamp(x, y)
  local s = 0
  for _, l in ipairs(LAMPS) do
    local dx, dy = (x - l[1]) / l[3], (y - l[2]) / l[3]
    local q = dx * dx + dy * dy
    if q < 7 and not AWAY[l[5]] then s = s + l[4] * math.exp(-q * 0.9) end
  end
  return math.min(1.1, s)
end
M.halo, M.lamp, M.LAMPS = halo, lamp, LAMPS

local function blocks(x, y, bw, bh, seed)
  local row = math.floor(y / bh)
  local ox = x + (row % 2) * bw / 2
  local v = (hash(math.floor(ox / bw), row, seed) - 0.5) * 0.07
  if y % bh == 0 or math.floor(ox) % bw == 0 then v = v - 0.07 end
  return v
end

-- ─── Cappelle ───────────────────────────────────────────────────────────
-- Ognuna restituisce scala e luce del fondo in (x, y); dx è la distanza dal centro.

-- Biblioteca vuota: ripiani nudi, uno ceduto, qualche libro rovesciato e la scala caduta a terra.
function M.empty_library(x, y, dx)
  -- Scala a terra, di traverso davanti agli scaffali.
  local t = (dx + 52) / 92
  if t > 0 and t < 1 then
    local ly = 207 - t * 13
    if math.abs(y - ly) < 1 or math.abs(y - ly + 8) < 1 then return WOOD, 0.62 end
    if y < ly and y > ly - 8 and math.floor(dx + 52) % 8 == 0 then return WOOD, 0.5 end
  end
  local sh = 17
  local row = math.floor((y - 4) / sh)
  local yy = (y - 4) % sh
  if math.abs(math.abs(dx) - 24) < 1.6 then return WOOD, 0.34 end
  -- Il ripiano ceduto pende a destra.
  if row == 7 and dx > 26 or row == 8 and dx > 26 and yy < 14 then
    local fy = 4 + 7 * sh + (dx - 26) * 0.34
    if math.abs(y - fy) < 1.2 then return WOOD, 0.55 end
    if row == 7 and yy <= 2 then return STONE, 0.10 end
  end
  if yy == 0 then return WOOD, 0.5 end
  if yy <= 2 then return WOOD, 0.24 end
  -- I pochi libri rimasti: sdraiati, o di sbieco contro un montante.
  local slot = math.floor((dx + 72) / 12)
  local h = hash(slot, row, 41)
  local u = (dx + 72) % 12
  if h > 0.86 and yy >= 14 and u < 9 then return h > 0.93 and ROSE or STONE, (yy == 14 and 0.42 or 0.3) - (h > 0.93 and 0.2 or 0) end
  if h < 0.07 and yy > 6 and math.abs(u - 3 - (yy - 7) * 0.45) < 1.6 then return STONE, 0.36 end
  -- Il segno dei libri che non ci sono: polvere più chiara in fondo al ripiano.
  return STONE, 0.10 + 0.05 * smooth(3, 16, yy) + 0.03 * hash(math.floor(dx / 3), row, 7)
end

local function library(x, y, cx)
  local dx = x - cx
  local l = lamp(x, y)
  if AWAY.archivista then return M.empty_library(x, y, dx) end
  -- Scala a pioli appoggiata agli scaffali.
  local lx = 22 + (212 - y) * -0.10
  if y > 70 and (math.abs(dx - lx) < 1 or math.abs(dx - lx - 9) < 1) then return WOOD, 0.42 + l * 0.6 end
  if y > 70 and y % 7 == 0 and dx > lx and dx < lx + 9 then return WOOD, 0.34 + l * 0.55 end
  local sh = 17
  local row = math.floor((y - 4) / sh)
  local yy = (y - 4) % sh
  -- Montanti e ripiani.
  if math.abs(math.abs(dx) - 24) < 1.6 then return WOOD, 0.2 + l * 0.6 end
  if yy == 0 then return WOOD, 0.34 + l * 0.75 end
  if yy <= 2 then return WOOD, 0.12 + l * 0.35 end
  -- Dorsi: larghezza 2–5, altezza variabile, qualche vuoto.
  local bx, i = -72, 0
  while bx < dx do
    local w = 2 + math.floor(hash(i, row, 1) * 4)
    if dx < bx + w then
      local top = 3 + math.floor(hash(i, row, 2) * 6)
      if hash(i, row, 3) > 0.9 or yy < top then return STONE, 0.04 + l * 0.1 end
      local h3 = hash(i, row, 4)
      local v = 0.2 + 0.18 * hash(i, row, 5) + l * 0.6
      local e = dx - bx
      if e < 1 then v = v + 0.10 elseif e >= w - 1 then v = v - 0.12 end
      if (yy == top + 2 or yy == 14) and w > 2 then v = v + 0.16 end
      return h3 > 0.8 and ROSE or (h3 > 0.45 and WARM or STONE), h3 > 0.8 and v - 0.24 or v
    end
    bx = bx + w
    i = i + 1
  end
  return STONE, 0.05
end

local PIPES = {}
do
  -- Canne simmetriche: tre torri e due campate.
  local hs = { [0] = 150, 138, 124, 96, 88, 82, 90, 112, 126, 110 }
  for i = -9, 9 do PIPES[i] = hs[math.abs(i)] end
end
local ORGAN_LIT = 0.5
local function organ(x, y, cx)
  local dx = x - cx
  local l = lamp(x, y)
  local hl = halo(x, y)
  if AWAY.custode then
    local c = cloth(dx, y, 32, 172, 207)
    if c then return STONE, c + 0.03 end
  end
  -- Consolle: cassa e tastiere.
  if y > 176 and math.abs(dx) < 30 then
    if y == 177 then return WOOD, 0.85 end
    if y < 183 then return WOOD, 0.4 + l * 0.3 end
    if y >= 184 and y <= 192 and math.abs(dx) < 22 then
      local m = (y - 184) % 3
      if m == 2 then return WOOD, 0.1 end
      return math.floor(dx) % 3 == 0 and STONE or GOLD, math.floor(dx) % 3 == 0 and 0.1 or 0.72
    end
    return WOOD, 0.22 + l * 0.35 - math.abs(dx) / 200
  end
  -- Cassa bassa.
  if y > 160 then
    if y < 163 then return WOOD, 0.5 + l * 0.4 end
    local p = (math.floor(dx) + 200) % 20
    if p == 0 or p == 19 or y == 166 or y == 208 then return WOOD, 0.3 + l * 0.3 end
    return WOOD, 0.12 + l * 0.32
  end
  local i = math.floor(dx / 7.2 + 0.5)
  local h = PIPES[i]
  if h then
    local top = 160 - h
    local u = (dx - i * 7.2) / 3.2
    if math.abs(u) <= 1 and y >= top then
      -- Bocca della canna.
      local mouth = 160 - 20 - (math.abs(i) % 3) * 5
      if y > mouth - 5 and y <= mouth and math.abs(u) < 0.75 then return BRASS, y == mouth and (0.4 + ORGAN_LIT * 0.45) * (AWAY.custode and 0.55 or 1) or 0.06 end
      if y > 151 then u = u * (1 + (y - 151) / 7) if math.abs(u) > 1 then return STONE, 0.05 end end
      local v = 0.52 - 0.34 * u - 0.24 * u * u
      if y <= top + 1 then v = v + 0.3 end
      if y == top + 5 or y == top + 7 then v = v + 0.15 end
      return BRASS, v * ORGAN_LIT * (0.62 + 0.35 * l + 0.5 * hl) * (0.62 + 0.38 * smooth(4, 80, y))
    end
  end
  return STONE, 0.05 + 0.05 * hl
end

-- Strumenti appesi nella bottega: tipo, dx, y, scala.
local HANG = { { "viola", -30, 96, 1 }, { "liuto", -6, 84, 1 }, { "viola", 16, 104, 0.8 }, { "arpa", 38, 110, 1 }, { "liuto", -44, 132, 0.8 } }
local function hung(dx, y)
  for _, q in ipairs(HANG) do
    local u, v = (dx - q[2]) / q[4], (y - q[3]) / q[4]
    if q[1] == "viola" then
      if math.abs(u) < 1 and v > -14 and v < 4 then return "neck" end
      local w = v < 9 and 4.6 * math.sqrt(math.max(0, 1 - ((v - 7) / 5) ^ 2)) or 0
      w = math.max(w, 6 * math.sqrt(math.max(0, 1 - ((v - 17) / 6.5) ^ 2)), (v > 7 and v < 16) and 3.4 or 0)
      if math.abs(u) < w then return math.abs(u) < 0.6 and "string" or "body", u / w end
    elseif q[1] == "liuto" then
      if math.abs(u) < 1.1 and v > -14 and v < 6 then return "neck" end
      local w = v > 3 and v < 24 and 7.5 * math.sin(math.min(1, (v - 3) / 21) ^ 0.75 * math.pi) or 0
      if math.abs(u) < w then
        if u * u + (v - 13) ^ 2 < 4 then return "hole" end
        return math.abs(u) < 0.6 and "string" or "body", u / w
      end
    else
      if (math.abs(u + 9) < 1.4 and v > -16 and v < 28) or (math.abs(v - 27) < 1.6 and math.abs(u) < 10) then return "neck" end
      local arm = -16 + (u + 9) * 0.5 - math.sin((u + 9) / 18 * math.pi) * 4
      if u > -9 and u < 10 and math.abs(v - arm) < 1.6 then return "neck" end
      if v > arm and v < 27 and u > -8 and u < 9 and math.floor(u + 20) % 3 == 0 then return "string" end
      if math.abs(u - 9) < 1.2 and v > -8 and v < 27 then return "neck" end
    end
    if v < -14 and v > -90 and math.abs(u) < 0.6 and q[1] ~= "arpa" then return "cord" end
  end
end
local function workshop(x, y, cx)
  local dx = x - cx
  local l = lamp(x, y)
  if AWAY.liutaio then
    -- Il telo sul bancone, con la gobba di un lavoro lasciato a metà.
    local hump = 6 * math.exp(-((dx - 14) / 9) ^ 2) + 3 * math.exp(-((dx + 28) / 5) ^ 2)
    local c = cloth(dx, y, 45, 188 - hump, 200)
    if c then return STONE, c end
    if y >= 197 and math.abs(math.abs(dx) - 38) < 3 then return WOOD, 0.46 end
    if y > 204 and y < 207 and math.abs(dx) < 38 then return WOOD, 0.36 end
    if y >= 66 and y < 69 then return WOOD, y == 66 and 0.55 or 0.36 end
    for i, q in ipairs(HANG) do
      local u, v = dx - q[2], y - 69
      -- Ganci vuoti; a uno è rimasta una corda spezzata.
      if v >= 0 and v < 5 and math.abs(u) < 0.6 or v >= 4 and v < 6 and u > -0.6 and u < 3 then return BRASS, 0.55 end
      if i == 3 and v >= 5 and v < 38 and math.abs(u - 1 - math.sin(v * 0.16) * 2) < 0.6 then return STONE, 0.42 end
    end
    return STONE, 0.12 + blocks(x, y, 14, 7, 21) * 0.8
  end
  -- Bancone con attrezzi.
  if y >= 197 and math.abs(dx) < 46 then
    if y < 200 then return WOOD, y == 197 and 0.95 or 0.5 + l * 0.3 end
    if math.abs(math.abs(dx) - 38) < 3 then return WOOD, 0.3 + l * 0.4 end
    if y > 204 and y < 207 then return WOOD, 0.25 + l * 0.4 end
    return STONE, 0.05 + l * 0.12
  end
  if y >= 185 and y < 197 then
    -- Vasi di vernice sul banco; il violino lo tiene il Liutaio (sagrato_npcs.lua).
    if dx > -40 and dx < -34 and y > 189 then return GOLD, 0.35 + l * 0.3 end
    if dx > -31 and dx < -26 and y > 191 then return ROSE, 0.3 + l * 0.3 end
  end
  -- Rastrelliera.
  if y >= 66 and y < 69 then return WOOD, y == 66 and 0.42 + l * 0.4 or 0.25 end
  local k, u = hung(dx, y)
  if k == "cord" and y > 68 then return STONE, 0.3 end
  if k == "neck" then return WOOD, 0.42 + l * 0.5 end
  if k == "string" then return WOOD, 0.8 end
  if k == "hole" then return WOOD, 0.08 end
  if k == "body" then return WOOD, 0.62 - 0.2 * u + l * 0.35 - (math.abs(u) > 0.8 and 0.26 or 0) end
  return STONE, 0.08 + blocks(x, y, 14, 7, 21) * 0.6 + l * 0.22
end

-- La campana grande sta su bell.png perché oscilla; le due piccole, ferme nel buio, tacciono dal Silenzio.
local BELLS = { { -37, 58, 12, 22 }, { 38, 60, 10, 19 } }
local PIVOT = { 878, 62 }
M.PIVOT = PIVOT
-- Luce del bronzo nel punto (u, v) della campana, u −1..1, v 0..1; nil fuori. hw e h misure in pixel.
local function bronze(dx, y, hw, h)
  local v = y / h
  if v < 0 or v > 1 then return nil end
  local w = hw * (0.42 + 0.18 * smooth(0, 0.25, v) + 0.12 * v + 0.28 * smooth(0.72, 1, v))
  local u = dx / w
  if math.abs(u) >= 1 then return nil end
  local s = 0.5 - 0.36 * u - 0.22 * u * u
  if math.abs(v - 0.3) < 0.03 or math.abs(v - 0.74) < 0.025 or v > 0.96 then s = s + 0.24 end
  return s
end
local function belfry(x, y, cx)
  local dx = x - cx
  local l = lamp(x, y)
  -- Trave a cui è appesa la campana grande.
  if y >= PIVOT[2] - 8 and y < PIVOT[2] - 2 then return WOOD, y == PIVOT[2] - 8 and 0.62 or 0.3 end
  for _, b in ipairs(BELLS) do
    if y >= b[2] - 5 and y < b[2] and math.abs(dx - b[1]) < 3 then return WOOD, 0.3 end
    local s = bronze(dx - b[1], y - b[2], b[3], b[4])
    if s then return BRASS, s * 0.5 end
  end
  -- Feritoie da cui entra luce fredda.
  if y < 172 and math.abs(math.abs(dx) - 14) < 3 and y > 132 + math.abs(math.abs(dx) - 14) then return COLD, 0.3 end
  return STONE, 0.07 + blocks(x, y, 12, 6, 33) * 0.7 + l * 0.2
end

-- Un fotogramma della campana: i da 0 (tutta a sinistra) a 8 (tutta a destra, corda tirata giù).
local BW, BH, BX, BY, SWING, LEVER = 116, 72, 58, 12, math.rad(22), 30
M.BW, M.BH, M.BX, M.BY, M.LEVER = BW, BH, BX, BY, LEVER
function M.bell(i)
  local img = blank(BW, BH)
  local a = (i - 4) / 4 * SWING
  local ca, sa = math.cos(a), math.sin(a)
  local cl = -(i - 4) / 4 * 0.16 -- il batacchio resta indietro
  for y = 0, BH - 1 do for x = 0, BW - 1 do
    local px, py = x + 0.5 - BX, y + 0.5 - BY
    -- Coordinate della campana: positivo a destra vuol dire leva giù e bocca a sinistra.
    local u, v = px * ca + py * sa, -px * sa + py * ca
    local r, s = nil, nil
    if v > -3 and v < 4 and math.abs(u) < 15 then r, s = WOOD, v < -1 and 0.75 or 0.42
    elseif math.abs(v) < 1.2 and u > 0 and u < LEVER + 1 then r, s = WOOD, v < 0 and 0.8 or 0.5
    elseif (u - LEVER) ^ 2 + v * v < 5 then r, s = BRASS, 0.8 end
    local b = bronze(u, v - 4, 27, 44)
    if b then r, s = BRASS, b * 1.05 + 0.04 end
    local cu = u - cl * (v - 4)
    if not b and v > 47 and v < 53 and math.abs(cu) < 3.2 - math.abs(v - 50) * 0.5 then r, s = BRASS, 0.55 - cu * 0.08 end
    if r then put(img, x, y, shade(r, s, x, y)) end
  end end
  return img
end

-- ─── Parete ─────────────────────────────────────────────────────────────
-- Cornici del portale centrale, dal fondo verso chi guarda.
local FRAMES = {
  { d = 80, sp = 106, h = 104, l = 0.56 },
  { d = 108, sp = 94, h = 124, l = 0.50 },
  { d = 140, sp = 80, h = 150, l = 0.42 },
}
local BAYS = {
  { cx = 230, d = 68, sp = 104, h = 76, f = library, who = "archivista" },
  { cx = 730, d = 68, sp = 104, h = 76, f = organ, who = "custode" },
  { cx = 82, d = 56, sp = 112, h = 62, f = workshop, who = "liutaio" },
  { cx = 878, d = 56, sp = 112, h = 62, f = belfry, who = "campanara" },
}
M.BAYS = BAYS
-- Fasci di pilastri tra una cappella e l'altra: centro e semilarghezza.
local PIERS = { { 322, 17 }, { 638, 17 }, { 150, 11 }, { 810, 11 }, { 12, 13 }, { 948, 13 } }

local function wall(x, y)
  local px, py = x + 0.5, y + 0.5
  local hl, lm = halo(px, py), lamp(px, py)
  local dark = 0.30 + 0.70 * smooth(0, 84, y)
  -- Pilastri a fascio: tre tori, base e anelli.
  for _, p in ipairs(PIERS) do
    local u = (px - p[1]) / p[2]
    local flare = y > 200 and 1.22 or (y > 194 and 1.1 or 1)
    if math.abs(u) < flare then
      local toward = px < CX and 1 or -1
      local v
      if y > 194 then v = (y == 195 or y == 201) and 0.62 or 0.3 + 0.16 * u * toward
      elseif y > 96 and y < 102 then v = (y == 97) and 0.6 or 0.34
      else
        local n = math.floor((u + 1) * 1.5)
        local q = ((u + 1) * 1.5 - n) * 2 - 1
        v = 0.34 + 0.24 * q * toward - 0.2 * q * q
        if math.abs(q) > 0.86 then v = 0.06 end
      end
      return STONE, v * (0.32 + 1.25 * hl + 0.35 * lm) * dark
    end
  end
  -- Portale centrale.
  if math.abs(px - CX) < 146 then
    for k = #FRAMES, 1, -1 do
      local f = FRAMES[k]
      local e = arch(px, py, CX, f.d, f.sp, f.h)
      if e < 0 then
        e = -e
        local v = f.l * (0.25 + 1.25 * hl)
        local lit = hl * 0.9 + 0.12
        if e < 1 then v = v + 0.34 * lit
        elseif e < 3 then v = v * 0.4
        elseif e < 5 then v = v + 0.16 * lit
        elseif e < 6 then v = v * 0.5
        else v = v * math.exp(-(e - 6) / (26 + k * 8)) + blocks(x, y, 14 + k * 4, 7 + k * 2, k) * (0.4 + hl) end
        if py > f.sp - 3 and py < f.sp + 4 and e < 9 + k * 2 then v = (py < f.sp - 1) and v + 0.2 * lit or v * 0.7 + 0.05 end
        if y > 202 and e < 12 then v = y == 203 and v + 0.25 * lit or v * 0.8 end
        return STONE, v * dark
      end
    end
    local r, v = glass(x, y)
    if r then return r, v * (AWAY.maestro and 0.62 or 1), true end
    v = 0.10 + 0.34 * hl + blocks(x, y, 16, 8, 9)
    local e = -arch(px, py, CX, WD, WSP, WH)
    if y < SILL + 4 and e < 5 then
      if e < 0 then v = 0.07
      elseif e < 1 then v = 0.8
      elseif e < 2.4 then v = 0.16
      else v = 0.52 end
    end
    if y >= SILL and math.abs(px - CX) < WD + 7 then v = (y == SILL or y == SILL + 5 or y == SILL + 10) and 0.85 or 0.34 end
    return STONE, v * (0.5 + 0.5 * smooth(10, 70, y))
  end
  -- Cappelle.
  for _, b in ipairs(BAYS) do
    local e = arch(px, py, b.cx, b.d, b.sp, b.h)
    if math.abs(px - b.cx) < b.d + 14 then
      if e > 0 then
        local r, v = b.f(x, y, b.cx)
        -- Ombra dell'intradosso: la cappella è profonda.
        local deep = 0.35 + 0.65 * smooth(0, 13, e)
        return r, v * deep * (0.42 + 0.58 * smooth(30, 110, y))
      end
      e = -e
      local v = 0.30 * (0.3 + 1.1 * hl + 0.75 * lm)
      if e < 1 then v = v + 0.16 + 0.26 * hl + 0.16 * lm
      elseif e < 3 then v = v * 0.35
      elseif e < 4.5 then v = v + 0.10 + 0.12 * hl
      elseif e < 6 then v = v * 0.5
      else v = v * 0.8 + blocks(x, y, 18, 9, 5) * 0.6 end
      if y > b.sp - 3 and y < b.sp + 3 and e < 10 then v = y < b.sp - 1 and v + 0.12 or v * 0.7 end
      if e < 8 or y > 26 then return STONE, v * dark end
    end
  end
  return STONE, (0.2 * (0.3 + 1.1 * hl + 0.5 * lm) + blocks(x, y, 18, 9, 5) * 0.5) * dark
end

-- ─── Pavimento ──────────────────────────────────────────────────────────
-- Vasche: x0, y0, x1, y1, smusso degli angoli. Il riflesso della parete e il coro si vedono qui.
local POOLS = {
  { 60, 300, 414, 440, 22 }, { 546, 300, 900, 440, 22 },  -- le due navate d'acqua
  { 424, 214, 536, 238, 10 },                             -- la soglia, ai piedi della vetrata
}
M.POOLS = POOLS
local ECO = { 480, 404, 46, 22 }
M.ECO = ECO
-- Distanza dal bordo dell'acqua (> 0 dentro).
local function water(x, y)
  local best = -999
  for _, p in ipairs(POOLS) do
    local dx = math.min(x - p[1], p[3] - x)
    local dy = math.min(y - p[2], p[4] - y)
    best = math.max(best, math.min(dx, dy, (dx + dy - p[5]) * 0.75))
  end
  local ex, ey = (x - ECO[1]) / ECO[3], (y - ECO[2]) / ECO[4]
  return math.max(best, (1 - math.sqrt(ex * ex + ey * ey)) * ECO[4])
end
M.water = water

-- Luce a terra: la vetrata proietta un tappeto freddo che si allunga lungo l'asse.
local function floorlight(x, y)
  local d = y - WALL
  local w = 74 + d * 0.42
  local ax = math.abs(x - CX) / w
  return math.exp(-ax * ax * 1.5) * math.exp(-d / 210) * (AWAY.maestro and 0.6 or 1)
end
local function warmth(x, y)
  local s = 0
  for _, b in ipairs(BAYS) do
    local dx, dy = (x - b.cx) / 64, (y - WALL - 6) / 34
    if not AWAY[b.who] then s = s + math.exp(-(dx * dx + dy * dy)) end
  end
  return s
end

local function floor(x, y)
  local px, py = x + 0.5, y + 0.5
  local wd = water(px, py)
  if wd > 0 then return nil, wd end
  local fl, wm = floorlight(px, py), warmth(px, py)
  local v = 0.20 + 0.42 * fl + 0.14 * wm
  local ax = math.abs(px - CX)
  -- Bordo delle vasche: cordolo chiaro e gradino in ombra.
  if wd > -1 then return STONE, v + 0.22 end
  if wd > -5 then return STONE, v + 0.07 + ((x + y) % 24 == 0 and -0.1 or 0) end
  if wd > -6 then return STONE, v * 0.45 end
  -- Pentagramma d'ottone intarsiato lungo l'asse, fino alla soglia.
  if ax < 26 and y > 238 then
    if (px - CX + 24) % 12 < 1 and ax < 25 then return BRASS, 0.34 + 0.6 * fl end
    for i = 0, 8 do
      local ny = 252 + i * 26
      local nx = CX - 24 + math.floor(hash(i, 2, 8) * 5) * 12
      local qx, qy = (px - nx - 0.5) / 4, (py - ny) / 3
      if qx * qx + qy * qy < 1 then return BRASS, 0.52 + 0.55 * fl end
    end
  end
  -- Lastre: quadrate sull'asse, sfalsate ai lati.
  local bw, bh = 32, 16
  local gx, gy = x, y - WALL
  if ax < 32 then
    bw, bh = 26, 26
    gx = x - (CX - 26)
  else
    gx = gx + (math.floor(gy / bh) % 2) * 16
  end
  local n = hash(math.floor(gx / bw), math.floor(gy / bh), 14)
  v = v + (n - 0.5) * 0.09
  local lx, ly = gx % bw, gy % bh
  if lx == 0 or ly == 0 then v = v * 0.55
  elseif lx == 1 or ly == 1 then v = v + 0.045 + 0.05 * fl end
  -- Crepe.
  if n > 0.82 and math.abs(lx - bw * 0.4 - math.sin(ly * 0.8 + n * 40) * 2.4) < 0.6 and ly < bh * n then v = v * 0.5 end
  if ax >= 32 and ax < 34 then v = v * 0.5 end
  -- Bagnato vicino all'acqua.
  if wd > -16 and hash(math.floor(x / 5), math.floor(y / 2), 6) > 0.8 then v = v + 0.09 * (1 + wd / 16) + 0.03 end
  -- La parete alta fa ombra; verso i bordi si perde nel buio.
  v = v * (0.45 + 0.55 * smooth(0, 9, y - WALL))
  v = v * (1 - 0.75 * smooth(440, 480, y)) * (0.35 + 0.65 * smooth(0, 40, math.min(x, W - x)))
  return STONE, v
end

function M.build_wall()
  local wl, gl = blank(W, WALL), blank(W, WALL)
  for y = 0, WALL - 1 do for x = 0, W - 1 do
    local r, v, isglass = wall(x, y)
    put(wl, x, y, shade(r, v, x, y))
    if isglass then put(gl, x, y, shade(GOLD, v + 0.12, x, y)) end
  end end
  return wl, gl
end

-- Vetri spenti del rosone, uno strato per bioma: tre spicchi ciascuno, il quinto (il Silenzio) è il centro.
function M.build_rose()
  local img = blank(52 * 5, 52)
  for y = 0, 51 do for x = 0, 51 do
    local gx, gy = CX - 26 + x, OY - 26 + y
    local dx, dy = gx + 0.5 - CX, gy + 0.5 - OY
    local d = math.sqrt(dx * dx + dy * dy)
    if d <= OR then
      local g, v = glass(gx, gy)
      if g then
        local s = math.floor((math.atan(dy, dx) / (2 * math.pi) * 12 + 12.5 + 3) % 12)
        local k = d < 5.6 and 4 or s // 3
        put(img, k * 52 + x, y, shade(COLD, v * 0.16, gx, gy))
      end
    end
  end end
  return img
end

function M.build_organ()
  local img = blank(148, 160)
  ORGAN_LIT = 1.25
  for y = 0, 159 do for x = 0, 147 do
    local gx = 730 - 74 + x
    local e = arch(gx + 0.5, y + 0.5, 730, 68, 104, 76)
    if e > 1 and PIPES[math.floor((gx + 0.5 - 730) / 7.2 + 0.5)] then
      local g, v = organ(gx, y, 730)
      if g == BRASS then put(img, x, y, shade(g, v * (0.35 + 0.65 * smooth(0, 13, e)) * (0.42 + 0.58 * smooth(30, 110, y)), gx, y)) end
    end
  end end
  ORGAN_LIT = 0.5
  return img
end

function M.build_floor()
  local fl = blank(W, H - WALL)
  for y = WALL, H - 1 do for x = 0, W - 1 do
    local r, v = floor(x, y)
    if r then put(fl, x, y - WALL, shade(r, v, x, y))
    elseif v < 1.2 then put(fl, x, y - WALL, hex("#4f9fb4", 150))
    elseif v < 4 then put(fl, x, y - WALL, hex("#020308", 120)) end
  end end
  -- Fogli bianchi caduti dalla biblioteca vuota.
  if AWAY.archivista then
    for i, q in ipairs { { 176, 8 }, { 199, 20 }, { 214, 11 }, { 243, 26 }, { 258, 9 }, { 283, 17 }, { 226, 44 }, { 162, 32 }, { 312, 38 } } do
      for v = 0, 3 do for u = 0, 6 do
        local sx = q[1] + u + (i % 2 == 0 and v or -v)
        put(fl, sx, q[2] + v, shade(STONE, (v == 3 and 0.36 or 0.62) - (i % 3) * 0.07, sx, q[2] + v))
      end end
    end
  end
  return fl
end

-- Il coro: quattordici coristi capovolti, visibili solo nell'acqua. Cotta chiara, veste viola, libro aperto,
-- bocca aperta nel canto. `u` è la distanza dalla cima della testa.
local CHOIR_X = { 90, 138, 186, 234, 282, 330, 378, 582, 630, 678, 726, 774, 822, 870 }
local function chorister(x, u, side)
  local ax = math.abs(x)
  if u <= 12 then
    local d = math.sqrt((x / 6.6) ^ 2 + ((u - 6.5) / 7) ^ 2)
    if d > 1 then return nil end
    local f = math.sqrt((x / 4.4) ^ 2 + ((u - 7.5) / 4.9) ^ 2)
    if f < 1 then
      if u == 7 and ax >= 1.5 and ax <= 3.2 then return "#8a7460" end
      if ax < 1.2 and u >= 9 and u <= 10 then return "#7a3a40" end
      return x * side > 2 and "#a9927e" or "#d8bf9c"
    end
    return d > 0.82 and (x * side < 0 and "#8f86c8" or "#4a4482") or "#322c5e"
  end
  local w = u < 16 and 5 + (u - 12) * 1.2 or 9.5 + (u - 16) * 0.13
  if ax > w then return nil end
  -- Libro aperto davanti al petto.
  if u >= 20 and u <= 25 and ax <= 6.5 then
    if u == 25 then return "#6b4a26" end
    if ax < 0.6 then return "#a5742f" end
    return (u % 2 == 0 and ax > 1.5 and ax < 5.6) and "#a08a62" or "#e8d8b0"
  end
  if u >= 22 and u <= 25 and ax <= 8 then return "#d8bf9c" end
  if u < 33 then
    if u == 32 then return "#d6e2e4" end
    local v = x * side < -w * 0.3 and "#b4ccd4" or (x * side < w * 0.45 and "#86a4b4" or "#587488")
    return (u > 26 and math.floor(ax) % 4 == 3) and "#587488" or v
  end
  if ax > w - 1.2 then return x * side < 0 and "#8f86c8" or "#322c5e" end
  return math.floor(ax) % 4 == 2 and "#2a2450" or "#4a4482"
end

function M.build_choir()
  local img = blank(W, 60)
  for i, cx in ipairs(CHOIR_X) do
    for u = 0, 45 do for x = -14, 13 do
      local c = chorister(x + 0.5, u, cx < CX and -1 or 1)
      if c then put(img, cx + x, 6 + (i % 2) * 5 + 45 - u, hex(c)) end
    end end
  end
  return img
end

-- ─── Colonna colossale: 48×150, il fusto svanisce verso l'alto col dithering ──
-- side: −1 se la luce viene da destra (colonne di sinistra), 1 il contrario.
function M.build_column(side)
  local c = blank(48, 150)
  for y = 0, 149 do for x = 0, 47 do
    local dx = x + 0.5 - 24
    local hw, v = 14, nil
    if y >= 128 then
      hw = y < 132 and 17 or (y < 136 and 19 or 22)
      local q = dx / hw
      if y >= 136 then
        -- Plinto: faccia alta in luce, fronte in ombra.
        local ey = y < 143 and math.sqrt(math.max(0, 1 - ((143 - y) / 8) ^ 2)) or 1
        if math.abs(dx) < hw * ey then v = y < 141 and 0.5 - 0.1 * q * side or (y == 141 and 0.6 or 0.24 - 0.12 * q * side) end
      elseif math.abs(q) < 1 then
        v = (y == 128 or y == 132) and 0.62 or 0.36 - 0.24 * q * side - 0.12 * q * q
      end
    elseif math.abs(dx) < hw then
      local q = dx / hw
      local n = (q + 1) * 2.5
      local g = (n - math.floor(n)) * 2 - 1
      v = 0.33 - 0.30 * q * side - 0.12 * q * q - (math.abs(g) > 0.7 and 0.13 or 0)
      if y > 88 and y < 94 then v = y == 89 and 0.6 or v + 0.08 end
      if y > 122 then v = v * 0.8 end
      if (y - 14) % 37 == 0 then v = v - 0.1 end
      -- Dissolvenza nel buio.
      if y < 96 and smooth(0, 96, y) < bayer(x, y) then v = nil end
    end
    if v then
      local edge = math.abs(dx) > hw - 1
      put(c, x, y, edge and y > 40 and INK or shade(STONE, v * (0.5 + 0.55 * smooth(20, 120, y)), x, y))
    end
  end end
  return c
end

-- ─── Personaggi ─────────────────────────────────────────────────────────
-- Stanno in sagrato_npcs.lua, che scrive i loro fogli; qui servono solo al montaggio dei bozzetti.
SAGRATO_NPC_LIB = true
local N = dofile(ROOT .. "art/aseprite/sagrato_npcs.lua")
SAGRATO_NPC_LIB = nil
M.NW, M.NH, M.FOOT, M.NPC_IDS, M.npc = N.W, N.H, N.FOOT, N.IDS, N.image

-- Bronzo al buio: la campana ferma, scura e fredda.
function M.bell_dark()
  local img = M.bell(4)
  local function byte(v) return math.max(0, math.min(255, math.floor(v))) end
  for y = 0, img.height - 1 do for x = 0, img.width - 1 do
    local c = img:getPixel(x, y)
    if pc.rgbaA(c) > 0 then
      local r, g, b = pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c)
      local l = (r * 0.5 + g * 0.4 + b * 0.1) / 255
      img:drawPixel(x, y, pc.rgba(byte(r * 0.16 + 34 * l), byte(g * 0.20 + 58 * l), byte(b * 0.30 + 66 * l + 6), 255))
    end
  end end
  return img
end

if not SAGRATO_LIB then
  app.fs.makeAllDirectories(OUT)
  local wl, gl = M.build_wall()
  wl:saveAs(OUT .. "wall.png") gl:saveAs(OUT .. "glass.png")
  M.build_floor():saveAs(OUT .. "floor.png")
  M.build_rose():saveAs(OUT .. "rose.png")
  M.build_organ():saveAs(OUT .. "organ.png")
  M.build_choir():saveAs(OUT .. "choir.png")
  local bl = blank(BW * 9, BH)
  for i = 0, 8 do bl:drawImage(M.bell(i), Point(i * BW, 0)) end
  bl:saveAs(OUT .. "bell.png")
  local cols = blank(96, 150)
  cols:drawImage(M.build_column(-1), Point(0, 0)) cols:drawImage(M.build_column(1), Point(48, 0))
  cols:saveAs(OUT .. "column.png")
  for _, id in ipairs { "maestro", "liutaio", "archivista", "custode", "campanara" } do AWAY[id] = true end
  local dark = M.build_wall()
  dark:saveAs(OUT .. "wall_dark.png")
  M.build_floor():saveAs(OUT .. "floor_dark.png")
  M.bell_dark():saveAs(OUT .. "bell_dark.png")
  print("sagrato: ok")
end
return M
