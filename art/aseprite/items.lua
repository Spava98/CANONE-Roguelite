-- Sprite degli oggetti in stile «lume», disegnati uno per uno (aseprite.exe -b --script art/aseprite/items.lua).
-- Ogni reliquia, dissonanza, fusione e Partitura ha un disegno suo (cartella oggetti/), più le icone delle categorie
-- (porte, e la stanza di un Timbro tinta col suo colore). Il contorno è scuro come quello dei personaggi: la rarità
-- la dice l'aura che il gioco disegna attorno (PixelArt.draw_aura).
-- Esce: godot/assets/anim/items.png (atlante 24×24, 32 colonne) + items.json { size, cols, keys }
-- e art/aseprite/preview_items.png (anteprima ingrandita, una fila di sezione per tipo).

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local K = dofile(ROOT .. "art/aseprite/oggetti/kit.lua")
local DEFS = {}
local function hex(c) c = K.L.col(c) return Color { r = c[1], g = c[2], b = c[3], a = 255 } end
local function def(key, fn)
  if not key:find(":") then key = "relic:" .. key end
  if DEFS[key] then error("disegno doppio: " .. key) end
  DEFS[key] = fn
end
for _, f in ipairs(app.fs.listFiles(ROOT .. "art/aseprite/oggetti")) do
  if f:match("%.lua$") and f ~= "kit.lua" then dofile(ROOT .. "art/aseprite/oggetti/" .. f)(def, K) end
end

local function readJson(name)
  local fh = io.open(ROOT .. "godot/data/json/" .. name .. ".json", "rb")
  local t = fh:read("a"); fh:close()
  return json.decode(t)
end
local relics, parts = readJson("relics"), readJson("partiture")
local RC, TC = relics.RELIC_RARITY_COLOR, relics.TIMBRO_COLOR
local TIMBRI = { "ottoni", "organo", "archi", "legni", "percussioni", "coro" }

-- Voci dell'atlante: { chiave, colore del contorno, sezione }.
local entries = {}
local function add(key, rim, sec) entries[#entries + 1] = { key = key, rim = rim, sec = sec } end
local function rimOf(r)
  return RC[r.rarity] or RC.common
end
for i = 1, #relics.RELICS do local r = relics.RELICS[i]; add("relic:" .. r.id, rimOf(r), 1) end
for i = 1, #relics.DISSONANCES do add("relic:" .. relics.DISSONANCES[i].id, RC.dissonance, 2) end
for i = 1, #relics.FUSION_RELICS do add("relic:" .. relics.FUSION_RELICS[i].id, RC.fusion, 2) end
for i = 1, #relics.UNIQUE_RELICS do add("relic:" .. relics.UNIQUE_RELICS[i].id, RC.unique, 3) end
for i = 1, #parts.PARTITURE do local p = parts.PARTITURE[i]; add("partitura:" .. p.id, p.color or "#9be7ff", 4) end
add("cat:dono:", "#fff0b0", 4); add("cat:reliquia:", "#fff0a0", 4); add("cat:partitura:", "#9be7ff", 4)
add("cat:note:", "#fff0a0", 4); add("cat:cura:", "#ffb0c0", 4)
for _, t in ipairs(TIMBRI) do add("cat:dono:" .. t, TC[t], 4) end
for _, t in ipairs(TIMBRI) do add("cat:forma:" .. t, TC[t], 5) end
for _, t in ipairs({ "nota", "cura", "cambio" }) do add("cat:terra_" .. t .. ":", "#fff0a0", 5) end
for _, t in ipairs({ "shop", "fountain", "event", "offering", "reliquary", "elite", "cursed", "miniboss", "boss", "liutaio", "archivista", "campanara" }) do add("cat:stanza_" .. t .. ":", "#fff0a0", 5) end

-- Gli oggetti delle stanze nascoste, in fondo: gli altri tengono il loro posto nell'atlante.
local hidden = readJson("secrets_gd").SECRET_RELICS
for i = 1, #hidden do add("relic:" .. hidden[i].id, RC.unique, 6) end

local S, COLS = K.S, 32
local missing, imgs = {}, {}
for i, e in ipairs(entries) do
  local d = DEFS[e.key]
  if d then
    imgs[i] = K.build(d, e.key)
  else
    missing[#missing + 1] = e.key
    local img = Image(S, S, ColorMode.RGB)
    for y = 5, 18 do for x = 5, 18 do img:drawPixel(x, y, hex("#ff00ff")) end end
    imgs[i] = img
  end
end

-- Atlante per Godot.
local rows = math.ceil(#entries / COLS)
local atlas = Image(COLS * S, rows * S, ColorMode.RGB)
local keys = {}
for i, e in ipairs(entries) do
  atlas:drawImage(imgs[i], Point(((i - 1) % COLS) * S, ((i - 1) // COLS) * S))
  keys[#keys + 1] = string.format("%q: %d", e.key, i - 1)
end
atlas:saveAs(ROOT .. "godot/assets/anim/items.png")
local fh = io.open(ROOT .. "godot/assets/anim/items.json", "wb")
fh:write('{"size": ' .. S .. ', "cols": ' .. COLS .. ', "keys": {' .. table.concat(keys, ", ") .. "}}\n")
fh:close()

-- Anteprima: ×4 su fondo scuro, 16 per fila, ogni sezione su file nuove.
local Z, PER, GAP = 3, 16, 2
local cell = S * Z + GAP * Z
local layout, r, c, sec = {}, 0, 0, entries[1].sec
for i, e in ipairs(entries) do
  if e.sec ~= sec then sec = e.sec; r = r + (c > 0 and 1 or 0) + 1; c = 0 end
  layout[i] = { c, r }
  c = c + 1
  if c == PER then c = 0; r = r + 1 end
end
local prev = Image(PER * cell, (r + 1) * cell, ColorMode.RGB)
prev:clear(hex("#1c1a28"))
for i in ipairs(entries) do
  local big = imgs[i]:clone()
  big:resize(S * Z, S * Z)
  prev:drawImage(big, Point(layout[i][1] * cell + GAP * Z // 2, layout[i][2] * cell + GAP * Z // 2))
end
prev:saveAs(ROOT .. "art/aseprite/preview_items.png")

-- Disegni di oggetti che non esistono più nei dati: nomi scritti male.
local known = {}
for _, e in ipairs(entries) do known[e.key] = true end
local extra = {}
for k in pairs(DEFS) do if not known[k] then extra[#extra + 1] = k end end

-- Anteprima di lavoro (solo con ITEMS_FOCUS = { da, a } impostato prima del dofile): ×6, 8 per fila.
if ITEMS_FOCUS then
  -- { da, a } oppure { keys = { "relic:x", ... } }
  local pick = {}
  if ITEMS_FOCUS.keys then
    local want = {}
    for _, k in ipairs(ITEMS_FOCUS.keys) do want[k] = true end
    for i, e in ipairs(entries) do if want[e.key] then pick[#pick + 1] = i end end
  else
    for i = ITEMS_FOCUS[1], math.min(ITEMS_FOCUS[2], #entries) do pick[#pick + 1] = i end
  end
  local Z6, P8 = 6, 8
  local c6 = S * Z6 + 8
  local fp = Image(P8 * c6, math.max(1, math.ceil(#pick / P8)) * c6, ColorMode.RGB)
  fp:clear(hex("#1c1a28"))
  for j0, i in ipairs(pick) do
    local big = imgs[i]:clone()
    big:resize(S * Z6, S * Z6)
    local j = j0 - 1
    fp:drawImage(big, Point((j % P8) * c6 + 4, (j // P8) * c6 + 4))
  end
  fp:saveAs(ROOT .. "art/aseprite/preview_focus.png")
end

local msg = #entries .. " oggetti, mancano " .. #missing .. (#missing > 0 and (": " .. table.concat(missing, " ", 1, math.min(#missing, 12))) or "")
print(msg .. (#extra > 0 and ("; senza oggetto: " .. table.concat(extra, " ")) or ""))
return msg
