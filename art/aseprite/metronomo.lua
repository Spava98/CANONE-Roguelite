-- Il Metronomo e le sue varianti (senza finestra):  aseprite.exe -b --script art/aseprite/metronomo.lua
-- Righe: modello (piramide, orologio a pendolo, sirena). Colonne: 9 posizioni del pendolo da un estremo all'altro;
-- per la Sirena è la manovella che gira e la tromba che si accende agli estremi, cioè sul battito.
-- Esce: godot/assets/anim/metronomo.png/.json e art/aseprite/preview_metronomo.png.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local R = dofile(ROOT .. "art/aseprite/raster_kit.lua")
-- I modelli sono disegnati grandi e ridotti qui, perché in mano non coprano il viso.
local K = 0.68
-- La Sirena si punta: TURN la inclina, una riga ogni 15 gradi da -90 (in alto) a 90 (in basso).
local TURN = 0
local function bar(x1, y1, x2, y2, r, tones)
  local s, c = math.sin(TURN) * K, math.cos(TURN) * K
  return R.bar(x1 * c - y1 * s, x1 * s + y1 * c, x2 * c - y2 * s, x2 * s + y2 * c, math.max(0.5, r * K), tones)
end
local W, H, N = 24, 24, 9

local GOLD = { "#fff2b0", "#ffcf5c", "#b87a24" }
local WOOD = { "#c8884e", "#8a5230", "#4e2c1a" }
local DARK = { "#9a6a4a", "#5a3424", "#341c18" }
local FACE = { "#fff8e0", "#f0dcae", "#c8a878" }
local STEEL = { "#ffffff", "#c4d4ea", "#7484a8" }
local BLUE = { "#e0faff", "#6fd6ff", "#2f7fb0" }
local RED = { "#ff9aa0", "#d8405a", "#7a1e40" }
local PINK = { "#fff0f0", "#ff9ab0", "#ff6a8a" }

local MODELS = {
  -- Piramide di noce col quadrante chiaro; l'asta oscilla dal basso, col peso azzurro.
  { id = "base", draw = function(k)
    local L = {}
    for i = 0, 7 do local r = 2.2 + i * 0.62; L[#L + 1] = bar(-r, -7 + i * 2, r, -7 + i * 2, 1.4, WOOD) end
    for i = 1, 5 do local r = 0.6 + i * 0.5; L[#L + 1] = bar(-r, -7 + i * 2, r, -7 + i * 2, 1.0, FACE) end
    L[#L + 1] = bar(-7.5, 9, 7.5, 9, 1.4, GOLD)
    local a = k * 0.62
    local s, c = math.sin(a), math.cos(a)
    L[#L + 1] = bar(0, 6, s * 17, 6 - c * 17, 0.6, STEEL)
    L[#L + 1] = bar(s * 11, 6 - c * 11, s * 12, 6 - c * 12, 1.7, BLUE)
    L[#L + 1] = bar(0, 6, 0, 6, 1.0, GOLD)
    return L
  end },
  -- Orologio a pendolo: quadrante tondo in alto, disco d'ottone che oscilla sotto.
  { id = "pendolo", draw = function(k)
    local L = {}
    L[#L + 1] = bar(-4.5, -3, -4.5, 11, 1.2, DARK)
    L[#L + 1] = bar(4.5, -3, 4.5, 11, 1.2, DARK)
    L[#L + 1] = bar(-5, 12, 5, 12, 1.3, DARK)
    L[#L + 1] = bar(0, -12, 0, -12, 1.4, GOLD)
    L[#L + 1] = bar(0, -6, 0, -6, 6.2, DARK)
    L[#L + 1] = bar(0, -6, 0, -6, 4.4, FACE)
    L[#L + 1] = bar(0, -6, 0, -8.6, 0.5, RED)
    L[#L + 1] = bar(0, -6, 2, -5, 0.5, RED)
    local a = k * 0.75
    local s, c = math.sin(a), math.cos(a)
    L[#L + 1] = bar(0, -1, s * 10, -1 + c * 10, 0.6, GOLD)
    L[#L + 1] = bar(s * 10, -1 + c * 10, s * 10, -1 + c * 10, 2.9, GOLD)
    return L
  end },
  -- Sirena a manovella: tromba rossa bordata d'oro sul manico, che si accende sul battito.
  { id = "sirena", angles = 13, draw = function(k)
    local L = {}
    L[#L + 1] = bar(-1, 3, -1, 11, 1.3, DARK)
    L[#L + 1] = bar(-3, 11.5, 1, 11.5, 1.1, GOLD)
    local a = k * math.pi
    L[#L + 1] = bar(-7, -2, -7 + math.cos(a) * 3, -2 + math.sin(a) * 4, 0.7, STEEL)
    L[#L + 1] = bar(-7 + math.cos(a) * 3, -2 + math.sin(a) * 4, -7 + math.cos(a) * 3, -2 + math.sin(a) * 4, 1.2, GOLD)
    for i = 0, 6 do local r = 1.6 + i * i * 0.13; L[#L + 1] = bar(-5 + i * 2, -2 - r, -5 + i * 2, -2 + r, 1.2, RED) end
    L[#L + 1] = bar(-5, -2, -3, -2, 2.6, GOLD)
    L[#L + 1] = bar(8.5, -8.5, 8.5, 4.5, 1.1, GOLD)
    local on = math.abs(k)
    L[#L + 1] = bar(8, -2 - on * 4, 8, -2 + on * 4, 1.3, on > 0.7 and PINK or RED)
    return L
  end },
}

local rows = 0
for _, M in ipairs(MODELS) do rows = rows + (M.angles or 1) end
local sheet = Image(W * N, H * rows, ColorMode.RGB)
local meta, row = {}, 0
for mi, M in ipairs(MODELS) do
  local n = M.angles or 1
  meta[mi] = string.format('"%s": {"row": %d, "angles": %d}', M.id, row, n)
  for a = 0, n - 1 do
    TURN = n > 1 and math.rad(-90 + a * 180 / (n - 1)) or 0
    for i = 0, N - 1 do sheet:drawImage(R.render(M.draw(i / 4 - 1), 0, W, H), Point(i * W, row * H)) end
    row = row + 1
  end
end
sheet:saveAs(ROOT .. "godot/assets/anim/metronomo.png")
local prev = Image(sheet.width, sheet.height, ColorMode.RGB)
prev:clear(R.hex("#3a3850"))
prev:drawImage(sheet, Point(0, 0))
prev:resize(prev.width * 4, prev.height * 4)
prev:saveAs(ROOT .. "art/aseprite/preview_metronomo.png")
local fh = io.open(ROOT .. "godot/assets/anim/metronomo.json", "wb")
fh:write(string.format('{"w": %d, "h": %d, "models": {%s}}\n', W, H, table.concat(meta, ", ")))
fh:close()
