-- Il Diapason e le sue varianti, disegnati a ogni angolo (senza finestra):
--   aseprite.exe -b --script art/aseprite/diapason.lua
-- Non si ruota un disegno: ogni angolo è rasterizzato dalle stesse forme, con la luce sempre dall'alto a sinistra e
-- il contorno rifatto, così i pixel restano puliti. L'impugnatura è al centro del fotogramma; u va verso la punta.
-- Colonne: ANGLES angoli in senso orario da destra. Righe: modello × metallo × gemello × vibrazione
-- (vedi `row` in diapason.json e DiapasonView.row).
-- Esce: godot/assets/anim/diapason.png/.json e art/aseprite/preview_diapason.png (×4).

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANGLES, SIZE = 32, 68
local R = dofile(ROOT .. "art/aseprite/raster_kit.lua")
local hex, bar = R.hex, R.bar

-- luce, tinta, ombra
local METALS = {
  oro = { "#fff2b0", "#ffcf5c", "#b87a24" },
  rame = { "#ffd0a8", "#e8834a", "#8f3f2a" },
  ferro = { "#aeb6cc", "#6a7288", "#3a3f56" },
  argento = { "#ffffff", "#c4d4ea", "#7484a8" },
  ghiaccio = { "#e8fbff", "#8fc8ea", "#4a74a8" },
}
local LEATHER = { "#c85a5a", "#8f2f42", "#561c30" }
local TEAL = { "#6fd8c8", "#2f8f92", "#1c4f62" }
local VIOLET = { "#c8a0ff", "#7a4fc0", "#43286f" }
local WOOD = { "#b87a48", "#7a4a2a", "#472818" }
local EMBER = { "#ffe08a", "#ff8a3d", "#c8402c" }

-- Due rebbi con la base a U. s: apertura in punta per la vibrazione.
local function fork(L, u, len, half, r, mat, s, flat)
  L[#L + 1] = bar(u, 0, u + half * 0.7, -half, r, mat)
  L[#L + 1] = bar(u, 0, u + half * 0.7, half, r, mat)
  L[#L + 1] = bar(u + half * 0.7, -half, u + len, -half - s, r, mat, flat)
  L[#L + 1] = bar(u + half * 0.7, half, u + len, half + s, r, mat, flat)
end

local MODELS = {
  -- Il classico: slanciato, d'oro, impugnatura di cuoio e pomolo.
  { id = "base", metal = "oro", silver = "argento", grip = LEATHER, back = -5, draw = function(L, m, s)
    L[#L + 1] = bar(-4.5, 0, -4.5, 0, 1.9, m)
    L[#L + 1] = bar(-3, 0, 4, 0, 1.4, LEATHER)
    L[#L + 1] = bar(5, -1.6, 5, 1.6, 0.9, m)
    L[#L + 1] = bar(5, 0, 8, 0, 1.2, m)
    fork(L, 8, 13, 3.2, 1.15, m, s)
  end },
  -- A martello: manico lungo di legno a due mani, rebbi come due masse di ferro cerchiate, brace nella gola.
  { id = "martello", metal = "ferro", silver = "argento", back = -8, draw = function(L, m, s)
    L[#L + 1] = bar(-8, 0, 12, 0, 1.4, WOOD)
    L[#L + 1] = bar(-8, 0, -7, 0, 1.9, m)
    L[#L + 1] = bar(12, -4, 12, 4, 2.1, m)
    L[#L + 1] = bar(13, -4.6 - s * 0.5, 24, -4.6 - s, 2.7, m, true)
    L[#L + 1] = bar(13, 4.6 + s * 0.5, 24, 4.6 + s, 2.7, m, true)
    L[#L + 1] = bar(20.5, -4.6 - s * 0.8, 21.5, -4.6 - s * 0.8, 2.9, METALS.oro, true)
    L[#L + 1] = bar(20.5, 4.6 + s * 0.8, 21.5, 4.6 + s * 0.8, 2.9, METALS.oro, true)
    L[#L + 1] = bar(12.5, 0, 12.5, 0, 1.3, EMBER)
  end },
  -- Doppio: due forchette corte, una d'oro e una di rame, intonate a un tono di distanza.
  { id = "doppio_a", metal = "oro", silver = "argento", back = -3, draw = function(L, m, s)
    L[#L + 1] = bar(-2.5, 0, 2.5, 0, 1.3, TEAL)
    L[#L + 1] = bar(3.5, -1.8, 3.5, 1.8, 0.8, m)
    fork(L, 4, 11, 2.7, 0.95, m, s)
  end },
  { id = "doppio_b", metal = "rame", silver = "ghiaccio", back = -3, draw = function(L, m, s)
    L[#L + 1] = bar(-2.5, 0, 2.5, 0, 1.3, VIOLET)
    L[#L + 1] = bar(3.5, -1.8, 3.5, 1.8, 0.8, m)
    fork(L, 4, 11, 2.7, 0.95, m, s)
  end },
}

-- Diapason gemello (reliquia): una seconda forchetta piccola al posto del pomolo, rivolta all'indietro.
local function twin(L, u, m, s)
  L[#L + 1] = bar(u, 0, u - 2, 0, 1.1, m)
  for _, k in ipairs({ -1, 1 }) do
    L[#L + 1] = bar(u - 2, 0, u - 3.6, k * 2.3, 0.95, m)
    L[#L + 1] = bar(u - 3.6, k * 2.3, u - 6, k * (2.3 + s * 0.6), 0.95, m)
  end
end

local ROWS = #MODELS * 2 * 2 * 2
local sheet = Image(SIZE * ANGLES, SIZE * ROWS, ColorMode.RGB)
local Z = 4
local prev = Image(SIZE * Z * 6, SIZE * Z * #MODELS, ColorMode.RGB)
prev:clear(hex("#3a3850"))
local row, ids = 0, {}
for mi, M in ipairs(MODELS) do
  ids[#ids + 1] = '"' .. M.id .. '"'
  for silver = 0, 1 do
    for tw = 0, 1 do
      for vib = 0, 1 do
        local s = vib == 1 and 1.3 or 0
        local m = METALS[silver == 1 and M.silver or M.metal]
        local parts = {}
        if tw == 1 then twin(parts, M.back, m, s) end
        M.draw(parts, m, s)
        for a = 0, ANGLES - 1 do
          local img = R.render(parts, a / ANGLES * 2 * math.pi, SIZE, SIZE)
          sheet:drawImage(img, Point(a * SIZE, row * SIZE))
          -- Anteprima: normale in due angoli, vibrante, argento, gemello, argento gemello.
          local col = ({ [0] = 0, [1] = 2, [2] = 4, [4] = 3, [6] = 5 })[silver * 4 + tw * 2 + vib]
          if col and (a == 28 or (a == 3 and col == 0)) then
            local big = img:clone()
            big:resize(SIZE * Z, SIZE * Z)
            prev:drawImage(big, Point((a == 3 and 1 or col) * SIZE * Z, (mi - 1) * SIZE * Z))
          end
        end
        row = row + 1
      end
    end
  end
end
sheet:saveAs(ROOT .. "godot/assets/anim/diapason.png")
prev:saveAs(ROOT .. "art/aseprite/preview_diapason.png")
local fh = io.open(ROOT .. "godot/assets/anim/diapason.json", "wb")
fh:write(string.format('{"w": %d, "h": %d, "angles": %d, "models": [%s], "row": "modello*8 + argento*4 + gemello*2 + vibrazione"}\n',
  SIZE, SIZE, ANGLES, table.concat(ids, ", ")))
fh:close()
