-- Kit degli sprite degli oggetti (lo carica items.lua con dofile).
-- Ogni oggetto è una griglia di caratteri (al massimo 14×14) con la sua palette, centrata in 16×16; attorno
-- alla sagoma il contorno di un pixel nel colore della rarità (reliquie) o del Timbro (Forme).
--
-- Palette: fino a quattro materiali a rampa di quattro toni (dal più scuro al più chiaro):
--   A → a b c d    B → e f g h    C → i j k l    D → m n o p
-- Un materiale è un nome di MAT o un colore "#rrggbb" (la rampa si ricava da quello).
-- Fissi: w bianco, x quasi nero, y bagliore crema, z rosso vivo. Un carattere qualsiasi può avere un "#hex" proprio.

local K = {}
K.S = 16

local function hex(s)
  local n = tonumber(s:sub(2, 7), 16)
  return Color { r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255, a = 255 }
end
K.hex = hex

local function mix(a, b, k)
  return Color { r = math.floor(a.red + (b.red - a.red) * k + 0.5), g = math.floor(a.green + (b.green - a.green) * k + 0.5),
    b = math.floor(a.blue + (b.blue - a.blue) * k + 0.5), a = 255 }
end

local DEEP, WARM = hex("#1a1030"), hex("#fff4d0")

-- Materiali: tre toni (scuro, medio, chiaro), dai dati di src/data/itemArt.ts più qualcuno nuovo.
K.MAT = {
  brass = { "#8a5a1c", "#c9902e", "#ffd27a" }, gold = { "#9a6a10", "#e0a828", "#fff0a0" },
  silver = { "#6a7088", "#aab0c8", "#eef2ff" }, iron = { "#3a3e4a", "#6a707e", "#a8aebc" },
  bronze = { "#6a3a1a", "#a8642a", "#e0a060" }, copper = { "#7a3418", "#c0602e", "#f0a070" },
  wood = { "#4a2c14", "#7a4a24", "#a8703c" }, darkwood = { "#2a180c", "#4a2c18", "#6a4428" },
  oak = { "#5a3a18", "#8a6030", "#b88a50" }, bone = { "#8a8068", "#d0c8a8", "#f4eed8" },
  paper = { "#a89a78", "#e8dcc0", "#fff8e8" }, oldpaper = { "#7a6a48", "#c0a878", "#e8d4a0" },
  wax = { "#a89878", "#e8dcc0", "#fffbe8" }, red = { "#6a1018", "#c02a3a", "#ff6b6b" },
  blood = { "#4a0810", "#9a1020", "#e03040" }, glass = { "#3a6a7a", "#7fc0d8", "#d8f4ff" },
  crystal = { "#5a5aa8", "#9a9ae8", "#e8e8ff" }, leather = { "#3a2010", "#6a4020", "#9a6a3a" },
  gut = { "#8a6a3a", "#c8a060", "#f0d8a0" }, horsehair = { "#3a3a3a", "#7a7a7a", "#c8c8c8" },
  silk = { "#8a7aa8", "#c8b8e8", "#f8f0ff" }, stone = { "#4a4440", "#7a726a", "#aaa298" },
  ink = { "#10102a", "#2a2a5a", "#5a5aa0" }, salt = { "#a0a8b0", "#d8e0e8", "#ffffff" },
  water = { "#1a5a8a", "#3fa0d8", "#a8e8ff" }, fire = { "#a8300a", "#ff7a1a", "#ffe060" },
  felt = { "#2a4a2a", "#4a7a4a", "#7aa87a" }, rubber = { "#1a1a1a", "#3a3a3a", "#5a5a5a" },
  cork = { "#7a5030", "#b88050", "#e0b080" }, chalk = { "#a8a8a0", "#e0e0d8", "#ffffff" },
  graphite = { "#202024", "#40404a", "#70707a" }, moss = { "#1a4a1a", "#3a8a2a", "#7ad04a" },
  leaf = { "#2a6a1a", "#5ab03a", "#a8f07a" }, lightning = { "#4a6aa8", "#8ad0ff", "#ffffff" },
  ember = { "#6a1a0a", "#c84a1a", "#ffa040" }, ice = { "#4a8aa8", "#a0e0ff", "#f0ffff" },
  shadow = { "#141420", "#2a2a40", "#4a4a68" }, holy = { "#a89040", "#f0e090", "#ffffff" },
  purple = { "#3a1a5a", "#7a3ab0", "#c48aff" }, pink = { "#8a2a5a", "#e05a9a", "#ffb0d8" },
  green = { "#1a5a2a", "#2a9a4a", "#7ae09a" }, amber = { "#8a4a0a", "#d8881a", "#ffc860" },
  steel = { "#4a5260", "#8a94a8", "#d0d8e8" }, poison = { "#3a5a1a", "#7ab02a", "#d0ff7a" },
  smoke = { "#3a3a40", "#6a6a74", "#a8a8b4" }, sap = { "#6a4a0a", "#c89a2a", "#ffe07a" },
  sponge = { "#8a7a20", "#d8c040", "#fff080" }, flesh = { "#8a5a40", "#d8a080", "#f8d0b0" },
  teal = { "#0e4a4a", "#2a9a90", "#8ae8d8" }, navy = { "#141a3a", "#2a3a7a", "#5a7ac8" },
  rose = { "#7a2040", "#d04a70", "#ffa0b8" }, lilac = { "#4a3a6a", "#8a70c0", "#d0c0ff" },
  ash = { "#2a2628", "#4a4446", "#7a7274" }, night = { "#0a0a1a", "#1a1a3a", "#3a3a6a" },
}

local function rampOf(m)
  local t
  if type(m) == "string" and m:sub(1, 1) == "#" then
    local c = hex(m)
    t = { mix(c, DEEP, 0.45), c, mix(c, WARM, 0.45) }
  else
    local s = K.MAT[m] or error("materiale sconosciuto: " .. tostring(m))
    t = { hex(s[1]), hex(s[2]), hex(s[3]) }
  end
  return { mix(t[1], DEEP, 0.4), t[1], t[2], t[3] }
end

local SLOTS = { A = "abcd", B = "efgh", C = "ijkl", D = "mnop" }
local FIXED = { w = "#ffffff", x = "#14101e", y = "#fff6c0", z = "#ff3048" }

local function palette(spec)
  local p = {}
  for k, v in pairs(FIXED) do p[k] = hex(v) end
  for slot, letters in pairs(SLOTS) do
    if spec[slot] then
      local r = rampOf(spec[slot])
      for i = 1, 4 do p[letters:sub(i, i)] = r[i] end
    end
  end
  for k, v in pairs(spec) do
    if #k == 1 and not SLOTS[k] then p[k] = hex(v) end
  end
  return p
end

-- Disegno → Image 16×16 con il contorno `rim` attorno alla sagoma.
function K.build(def, rim, key)
  local S = K.S
  local rows = def.rows
  local h, w = #rows, 0
  for _, r in ipairs(rows) do w = math.max(w, #r) end
  if h > 14 or w > 14 then error((key or "?") .. ": disegno " .. w .. "x" .. h .. " oltre 14x14") end
  local pal = palette(def.pal or {})
  local ox, oy = math.floor((S - w) / 2) + (def.dx or 0), math.floor((S - h) / 2) + (def.dy or 0)
  local grid = {}
  for y = 0, S - 1 do grid[y] = {} end
  for y = 1, h do
    local r = rows[y]
    for x = 1, #r do
      local ch = r:sub(x, x)
      if ch ~= "." and ch ~= " " then
        local c = pal[ch] or error((key or "?") .. ": carattere senza colore '" .. ch .. "'")
        grid[oy + y - 1][ox + x - 1] = c
      end
    end
  end
  local img = Image(S, S, ColorMode.RGB)
  local rc = hex(rim)
  local function solid(x, y) return x >= 0 and y >= 0 and x < S and y < S and grid[y][x] ~= nil end
  for y = 0, S - 1 do
    for x = 0, S - 1 do
      local c = grid[y][x]
      if c then
        img:drawPixel(x, y, c)
      elseif solid(x - 1, y) or solid(x + 1, y) or solid(x, y - 1) or solid(x, y + 1) then
        img:drawPixel(x, y, rc)
      end
    end
  end
  return img
end

return K
