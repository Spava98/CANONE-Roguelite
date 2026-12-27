-- Nemici sbiaditi del Silenzio (docs/plan/silenzio-art.md §7). In Aseprite: dofile di questo file.
-- Da godot/assets/anim/enemy2_<id>.png ricava enemy2_<id>_off.png: stesse pose e misure, colore spento verso l'osso.
-- La carica resta a colori: braci, occhi e punte che si accendono hanno tinte che a riposo il nemico non ha, e quelle non si toccano.
-- Va rifatto se cambia il foglio di uno di loro. L'elenco è anche in view/silenzio_env.gd (FADED).

local DIR = "C:/Users/loren/Desktop/RogueLite/godot/assets/anim/"
local IDS = { "risacca", "basso", "tuba", "cimbasso", "copista", "censore", "gargolla", "bronzo", "carillon", "rintocco", "tromba" }
local REST, CHARGE_END = 8, 15 -- fotogrammi 0–7 a riposo e in cammino, 8–14 carica e colpo
local GOAL = 104 -- luminosità media a cui portarli tutti: i più scuri si schiariscono di più
local pc = app.pixelColor
local floor, max, min = math.floor, math.max, math.min

local f = io.open(DIR .. "enemies2.json")
local size = json.decode(f:read("a")).size
f:close()
local out = {}
for _, id in ipairs(IDS) do
  local w = size[id][1]
  local img = Image { fromFile = DIR .. "enemy2_" .. id .. ".png" }
  local count, sum, n = {}, 0, 0
  for it in img:pixels() do
    local c = it()
    if pc.rgbaA(c) > 0 then
      local k = floor(it.x / w)
      count[c] = count[c] or {}
      count[c][k] = (count[c][k] or 0) + 1
      if k == 0 then sum, n = sum + 0.3 * pc.rgbaR(c) + 0.59 * pc.rgbaG(c) + 0.11 * pc.rgbaB(c), n + 1 end
    end
  end
  local lit, kept = {}, 0
  for c, by in pairs(count) do
    local rest, peak = 0, 0
    for k, q in pairs(by) do
      if k < REST then rest = max(rest, q) elseif k < CHARGE_END then peak = max(peak, q) end
    end
    local r, g, b = pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c)
    local hi, lo = max(r, g, b), min(r, g, b)
    if peak > rest * 2 + 1 and hi > 165 and (hi - lo) / hi > 0.25 then lit[c] = true; kept = kept + 1 end
  end
  local gamma = min(1, math.log(GOAL / 255) / math.log(sum / n / 255))
  for it in img:pixels() do
    local c = it()
    local a, k = pc.rgbaA(c), floor(it.x / w)
    if a > 0 and not (lit[c] and k >= REST and k < CHARGE_END) then
      local l = 0.3 * pc.rgbaR(c) + 0.59 * pc.rgbaG(c) + 0.11 * pc.rgbaB(c)
      if l > 22 then
        -- Il contorno d'inchiostro resta com'è.
        l = min(216, 255 * (l / 255) ^ gamma)
        it(pc.rgba(floor(l * 1.01), floor(l * 0.985), floor(l * 0.92), a))
      end
    end
  end
  img:saveAs(DIR .. "enemy2_" .. id .. "_off.png")
  out[#out + 1] = string.format("%s %.0f->%d lit %d", id, sum / n, GOAL, kept)
end
return table.concat(out, ", ")
