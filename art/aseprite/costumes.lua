-- Costumi delle reliquie, generati in Aseprite (aseprite-live → run_lua: return dofile(<questo file>)).
-- Per ogni eroe una striscia: una riga per costume, una colonna per fotogramma (lo stesso programma di heroes.lua),
-- così ogni pezzo segue testa e busto. Il fotogramma è più grande di quello dell'eroe (28×30 contro 22×23) per far
-- spazio a cappelli, nuvole, ali e canne; i piedi stanno alla stessa riga e Godot li allinea dal basso al centro.
-- Esce: godot/assets/anim/costumes_<eroe>.png, godot/assets/anim/costumes.json
-- e art/aseprite/preview_costumes.png (ogni costume su ogni eroe, ×4) + preview_costumes_kit.png (uno per slot).

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local SCH = dofile(ROOT .. "art/aseprite/hero_schedule.lua")
local DEF = dofile(ROOT .. "art/aseprite/costume_defs.lua")
local HEROES = { "corifea", "solista", "gemella", "organista", "campanaro", "muta" }
local OUTLINE = "#080a14"

local W, H = SCH.W, SCH.H
local OX, OY = 6, 10
local FW, FH = W + 2 * OX, H + OY + 1
local HOX, HOY, HFW, HFH = 3, 3, W + 6, H + 4 -- fotogramma dell'eroe, per l'anteprima

local function hex(s)
  local n = tonumber(s:sub(2, 7), 16)
  local a = #s >= 9 and tonumber(s:sub(8, 9), 16) or 255
  return Color { r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255, a = a }
end

-- Ordine stabile: per slot (come in SLOTS), poi per nome.
local ids = {}
for id in pairs(DEF.COSTUMES) do ids[#ids + 1] = id end
local slotRank = {}
for i, s in ipairs(DEF.SLOTS) do slotRank[s] = i end
table.sort(ids, function(a, b)
  local sa, sb = slotRank[DEF.COSTUMES[a].slot], slotRank[DEF.COSTUMES[b].slot]
  if sa ~= sb then return sa < sb end
  return a < b
end)

-- Controlli: slot noti, righe della stessa larghezza, colori in palette.
local function check(id, c)
  if not slotRank[c.slot] then error(id .. ": slot sconosciuto " .. tostring(c.slot)) end
  for p, part in ipairs(c.parts) do
    if not SCH.ANCHORS[part.at] then error(id .. ": aggancio sconosciuto " .. tostring(part.at)) end
    for _, set in ipairs({ part.rows, part.rows2 }) do
      if set then
        for r, row in ipairs(set) do
          if #row ~= #set[1] then error(string.format("%s parte %d riga %d: larga %d invece di %d", id, p, r, #row, #set[1])) end
          for k = 1, #row do
            local ch = row:sub(k, k)
            if ch ~= "." and not (DEF.PAL[ch] or (c.pal and c.pal[ch])) then error(id .. ": colore '" .. ch .. "' assente") end
          end
        end
      end
    end
  end
end

local function frame(hero, c, i, f)
  local grid, rim = {}, {}
  for _, part in ipairs(c.parts) do
    local ol = part.outline
    if ol == nil then ol = c.outline ~= false end
    local a = SCH.anchor(hero, part.at)
    local ox = a[1] + part.dx + (a[3] == "head" and (f.hx or 0) or (f.tx or 0))
    local oy = a[2] + part.dy + (a[3] == "head" and f.hy or f.ty)
    local rows = (i % 2 == 1 and part.rows2) or part.rows
    for r, row in ipairs(rows) do
      for k = 1, #row do
        local ch = row:sub(k, k)
        local gx, gy = ox + k - 1 + OX, oy + r - 1 + OY
        if ch ~= "." and gx >= 1 and gy >= 1 and gx < FW - 1 and gy < FH - 1 then
          grid[gy * FW + gx] = ch
          rim[gy * FW + gx] = ol or nil
        end
      end
    end
  end
  local img = Image(FW, FH, ColorMode.RGB)
  local out = hex(OUTLINE)
  local function at(x, y) return rim[y * FW + x] == true end
  for y = 0, FH - 1 do
    for x = 0, FW - 1 do
      local ch = grid[y * FW + x]
      if ch then
        img:drawPixel(x, y, hex((c.pal and c.pal[ch]) or DEF.PAL[ch]))
      elseif (at(x - 1, y) or at(x + 1, y) or at(x, y - 1) or at(x, y + 1)) then
        img:drawPixel(x, y, out)
      end
    end
  end
  return img
end

for _, id in ipairs(ids) do check(id, DEF.COSTUMES[id]) end

local N, NF = #ids, #SCH.SCHEDULE
local frames = {} -- frames[hero][row][i]
for _, hero in ipairs(HEROES) do
  frames[hero] = {}
  local strip = Image(FW * NF, FH * N, ColorMode.RGB)
  for r, id in ipairs(ids) do
    frames[hero][r] = {}
    for i, f in ipairs(SCH.SCHEDULE) do
      local img = frame(hero, DEF.COSTUMES[id], i - 1, f)
      frames[hero][r][i] = img
      strip:drawImage(img, Point((i - 1) * FW, (r - 1) * FH))
    end
  end
  strip:saveAs(ROOT .. "godot/assets/anim/costumes_" .. hero .. ".png")
end

local list, slots = {}, {}
for _, id in ipairs(ids) do
  list[#list + 1] = string.format("%q", id)
  slots[#slots + 1] = string.format("%q: %q", id, DEF.COSTUMES[id].slot)
end
local fh = io.open(ROOT .. "godot/assets/anim/costumes.json", "wb")
fh:write(string.format('{"w": %d, "h": %d, "ox": %d, "oy": %d, "slots_order": ["%s"], "ids": [%s], "slot": {%s}}\n',
  FW, FH, OX, OY, table.concat(DEF.SLOTS, '", "'), table.concat(list, ", "), table.concat(slots, ", ")))
fh:close()

-- ─── Anteprime ──────────────────────────────────────────────────────────
-- Compone eroe e costumi in un fotogramma grande quanto quello dei costumi.
local function compose(hero, heroStrip, i, rowsOn)
  local img = Image(FW, FH, ColorMode.RGB)
  local hf = Image(heroStrip, Rectangle((i - 1) * HFW, 0, HFW, HFH))
  local hp = Point(OX - HOX, FH - HFH)
  for _, slot in ipairs(DEF.SLOTS) do
    if slot == "neck" then img:drawImage(hf, hp) end -- dietro c'è solo la schiena
    for _, r in ipairs(rowsOn) do
      if DEF.COSTUMES[ids[r]].slot == slot then img:drawImage(frames[hero][r][i], Point(0, 0)) end
    end
  end
  return img
end

local Z, GAP = 4, 4
local cw, ch = FW * Z + GAP, FH * Z + GAP
local prev = Image((N + 1) * cw, #HEROES * ch, ColorMode.RGB)
prev:clear(hex("#1c1a28"))
local kit = Image(NF * cw, #HEROES * ch, ColorMode.RGB)
kit:clear(hex("#1c1a28"))
-- Kit dimostrativo: un costume per slot.
local KIT = { corona = true, lente = true, campanello = true, cuore_di_bronzo = true, coro_infinito = true }
local kitRows = {}
for r, id in ipairs(ids) do if KIT[id] then kitRows[#kitRows + 1] = r end end
for h, hero in ipairs(HEROES) do
  local heroStrip = Image { fromFile = ROOT .. "godot/assets/anim/hero_" .. hero .. ".png" }
  for col = 0, N do
    local img = compose(hero, heroStrip, 1, col == 0 and {} or { col })
    img:resize(FW * Z, FH * Z)
    prev:drawImage(img, Point(col * cw, (h - 1) * ch))
  end
  for i = 1, NF do
    local img = compose(hero, heroStrip, i, kitRows)
    img:resize(FW * Z, FH * Z)
    kit:drawImage(img, Point((i - 1) * cw, (h - 1) * ch))
  end
end
prev:saveAs(ROOT .. "art/aseprite/preview_costumes.png")
kit:saveAs(ROOT .. "art/aseprite/preview_costumes_kit.png")

return N .. " costumi × " .. #HEROES .. " eroi"
