-- Sprite degli oggetti, disegnati uno per uno (aseprite-live → run_lua: return dofile(<questo file>)).
-- Ogni reliquia, dissonanza, fusione e Partitura ha un disegno suo (item_defs_*.lua), niente sagome
-- condivise; più le icone delle categorie (porte, e la stanza di un Timbro tinta col suo colore).
-- Il contorno di ogni reliquia ha il colore della rarità, come l'aura che le disegna attorno il gioco (PixelArt.draw_aura).
-- Esce: godot/assets/anim/items.png (atlante 16×16, 32 colonne) + items.json { size, cols, keys }
-- e art/aseprite/preview_items.png (anteprima ingrandita, una fila di sezione per tipo).

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local K = dofile(ROOT .. "art/aseprite/item_kit.lua")
local DEFS = {}
for _, f in ipairs({ "item_defs_relics1", "item_defs_relics2", "item_defs_relics3", "item_defs_extra",
  "item_defs_boons", "item_defs_misc", "item_defs_uniche" }) do
  local path = ROOT .. "art/aseprite/" .. f .. ".lua"
  if app.fs.isFile(path) then
    for k, v in pairs(dofile(path)) do
      if DEFS[k] then error("disegno doppio: " .. k) end
      DEFS[k] = v
    end
  end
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

-- Il dono di categoria è lo stesso pacco tinto col colore del Timbro.
local function defOf(key)
  local d = DEFS[key]
  if d then return d end
  local t = key:match("^cat:dono:(%a+)$")
  if t and DEFS["cat:dono:"] then
    local base = DEFS["cat:dono:"]
    local pal = {}
    for k, v in pairs(base.pal) do pal[k] = v end
    pal.A = TC[t]
    return { pal = pal, rows = base.rows }
  end
  return nil
end

local S, COLS = K.S, 32
local missing, imgs = {}, {}
for i, e in ipairs(entries) do
  local d = defOf(e.key)
  if d then
    imgs[i] = K.build(d, e.rim, e.key)
  else
    missing[#missing + 1] = e.key
    local img = Image(S, S, ColorMode.RGB)
    for y = 3, 12 do for x = 3, 12 do img:drawPixel(x, y, K.hex("#ff00ff")) end end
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
local Z, PER, GAP = 4, 16, 2
local cell = S * Z + GAP * Z
local layout, r, c, sec = {}, 0, 0, entries[1].sec
for i, e in ipairs(entries) do
  if e.sec ~= sec then sec = e.sec; r = r + (c > 0 and 1 or 0) + 1; c = 0 end
  layout[i] = { c, r }
  c = c + 1
  if c == PER then c = 0; r = r + 1 end
end
local prev = Image(PER * cell, (r + 1) * cell, ColorMode.RGB)
prev:clear(K.hex("#1c1a28"))
for i in ipairs(entries) do
  local big = imgs[i]:clone()
  big:resize(S * Z, S * Z)
  prev:drawImage(big, Point(layout[i][1] * cell + GAP * Z // 2, layout[i][2] * cell + GAP * Z // 2))
end
prev:saveAs(ROOT .. "art/aseprite/preview_items.png")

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
  fp:clear(K.hex("#1c1a28"))
  for j0, i in ipairs(pick) do
    local big = imgs[i]:clone()
    big:resize(S * Z6, S * Z6)
    local j = j0 - 1
    fp:drawImage(big, Point((j % P8) * c6 + 4, (j // P8) * c6 + 4))
  end
  fp:saveAs(ROOT .. "art/aseprite/preview_focus.png")
end

return #entries .. " oggetti, mancano " .. #missing .. (#missing > 0 and (": " .. table.concat(missing, " ", 1, math.min(#missing, 12))) or "")
