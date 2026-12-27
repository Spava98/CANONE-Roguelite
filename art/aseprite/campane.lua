-- Le Campane e il loro mazzuolo, per ogni variante (senza finestra):
--   aseprite.exe -b --script art/aseprite/campane.lua
-- Stesso rasterizzatore del Diapason (raster_kit.lua).
-- campane.png: righe = modello (base, carillon, campanone); colonne = ferma, due oscillazioni per lato, col trespolo;
--   poi le stesse cinque senza trespolo, per il volo. L'appoggio a terra è a FOOT dal centro.
-- mazzuolo.png: righe = modello, colonne = 32 angoli, impugnatura al centro.
-- Esce anche campane.json e art/aseprite/preview_campane.png.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local R = dofile(ROOT .. "art/aseprite/raster_kit.lua")
local bar = R.bar
local W, H, MS, ANGLES = 40, 48, 44, 32

local GOLD = { "#fff2b0", "#ffcf5c", "#b87a24" }
local BRONZE = { "#f0b870", "#b87838", "#6a3c20" }
local SILVER = { "#ffffff", "#b8d8f0", "#6a88b8" }
local IRON = { "#aeb6cc", "#5c647c", "#30354a" }
local WOOD = { "#b87a48", "#7a4a2a", "#472818" }
local TEAL = { "#8ff0dc", "#2f9f98", "#1c5a68" }
local RED = { "#ff8a7a", "#c0384a", "#701e38" }
local EMBER = { "#fff0a8", "#ff9a3d", "#c8482c" }

-- Campana appesa in alto (0,0 = perno), alta h, bocca larga m.
local function bell(L, h, m, mat, band, clap)
  L[#L + 1] = bar(0, h + 1.5, 0, h + 1.5, clap, IRON)
  L[#L + 1] = bar(0, 1, 0, 2, 1.2, GOLD)
  -- Il corpo si allarga verso la bocca. Tinte piatte, luce a sinistra e ombra a destra: con l'ombra di ogni fetta
  -- le campane grandi verrebbero a strisce.
  local function flat(k) return { mat[k], mat[k], mat[k] } end
  local n = math.ceil(h / 1.5)
  for pass = 1, 3 do
    for i = 0, n do
      local t = i / n
      local r = m * (0.5 + 0.18 * t + 0.32 * t * t * t)
      local v = 3 + (h - 4) * t
      if pass == 1 then L[#L + 1] = bar(-r + 1.2, v, r - 1.2, v, 1.2, flat(2))
      elseif pass == 2 then L[#L + 1] = bar(r * 0.55, v, r - 1, v, 1.0, flat(3))
      else L[#L + 1] = bar(-r * 0.6, v, -r * 0.42, v, 0.7, flat(1)) end
    end
  end
  L[#L + 1] = bar(-m + 1, h, m - 1, h, 1.1, band)
  if h > 9 then L[#L + 1] = bar(-m * 0.5, 3 + h * 0.3, m * 0.5, 3 + h * 0.3, 0.6, band) end
end

local MODELS = {
  { id = "base", foot = 13, swing = 0.34,
    stand = { bar(-9, 12, -7, -3, 1.1, WOOD), bar(9, 12, 7, -3, 1.1, WOOD), bar(-8, -4, 8, -4, 1.3, WOOD), bar(-10, 12, -7, 12, 0.9, WOOD), bar(7, 12, 10, 12, 0.9, WOOD) },
    bell = function(L) bell(L, 10, 6, GOLD, BRONZE, 1.2) end, top = -3,
    mallet = { bar(-5, 0, 11, 0, 1.2, WOOD), bar(-5, 0, -5, 0, 1.6, GOLD), bar(12, -4, 12, 4, 2.6, RED, true), bar(12, -4.5, 12, -3.5, 2.9, GOLD, true), bar(12, 3.5, 12, 4.5, 2.9, GOLD, true) } },
  { id = "carillon", foot = 10, swing = 0.5,
    stand = { bar(-6, 9, -6, -7, 0.9, TEAL), bar(-6, -8, 0, -8, 0.9, TEAL), bar(-8, 9, -3, 9, 1.0, TEAL) },
    bell = function(L) bell(L, 8, 4.6, SILVER, GOLD, 1.0) end, top = -7,
    mallet = { bar(-3, 0, 11, 0, 0.8, TEAL), bar(12, 0, 12, 0, 2.4, SILVER) } },
  { id = "campanone", foot = 19, swing = 0.2,
    stand = { bar(-15, 18, -13, -10, 1.7, IRON), bar(15, 18, 13, -10, 1.7, IRON), bar(-14, -11, 14, -11, 2.0, WOOD), bar(-17, 18, -13, 18, 1.3, IRON), bar(13, 18, 17, 18, 1.3, IRON), bar(-14, -11, -14, -11, 1.5, GOLD), bar(14, -11, 14, -11, 1.5, GOLD) },
    bell = function(L) bell(L, 23, 11, BRONZE, GOLD, 2.2); L[#L + 1] = bar(0, 15, 0, 17, 1.3, EMBER) end, top = -10,
    mallet = { bar(-8, 0, 13, 0, 1.6, IRON), bar(-8, 0, -8, 0, 2.2, BRONZE), bar(16, 0, 16, 0, 4.6, BRONZE), bar(12, 0, 12, 0, 2.2, GOLD), bar(20.5, 0, 20.5, 0, 1.3, EMBER) } },
}

local sheet = Image(W * 10, H * #MODELS, ColorMode.RGB)
local mal = Image(MS * ANGLES, MS * #MODELS, ColorMode.RGB)
local meta, ids = {}, {}
for mi, M in ipairs(MODELS) do
  local y = (mi - 1) * H
  for c = 0, 9 do
    local ang = ({ [0] = 0, 0.5, 1, -0.5, -1 })[c % 5] * M.swing
    local parts = {}
    M.bell(parts)
    -- La campana gira attorno al perno: si disegna col perno al centro, poi si sposta su `top`.
    local img = R.render(parts, ang, W, H)
    local cell = c < 5 and R.render(M.stand, 0, W, H) or Image(W, H, ColorMode.RGB)
    cell:drawImage(img, Point(0, M.top))
    sheet:drawImage(cell, Point(c * W, y))
  end
  for a = 0, ANGLES - 1 do
    mal:drawImage(R.render(M.mallet, a / ANGLES * 2 * math.pi, MS, MS), Point(a * MS, (mi - 1) * MS))
  end
  meta[mi] = string.format('"%s": {"row": %d, "foot": %d}', M.id, mi - 1, M.foot)
end
sheet:saveAs(ROOT .. "godot/assets/anim/campane.png")
mal:saveAs(ROOT .. "godot/assets/anim/mazzuolo.png")
local prev = Image(W * 12, H * #MODELS, ColorMode.RGB)
prev:clear(R.hex("#3a3850"))
prev:drawImage(sheet, Point(0, 0))
for mi = 1, #MODELS do
  local m = Image(mal, Rectangle(28 * MS, (mi - 1) * MS, MS, MS))
  prev:drawImage(m, Point(W * 10 + 8, (mi - 1) * H))
end
prev:resize(prev.width * 3, prev.height * 3)
prev:saveAs(ROOT .. "art/aseprite/preview_campane.png")
local fh = io.open(ROOT .. "godot/assets/anim/campane.json", "wb")
fh:write(string.format('{"w": %d, "h": %d, "mallet": %d, "angles": %d, "models": {%s}}\n', W, H, MS, ANGLES, table.concat(meta, ", ")))
fh:close()
