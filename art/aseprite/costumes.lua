-- Costumi delle reliquie, generati in Aseprite (aseprite-live → run_lua: return dofile(<questo file>)).
-- Per ogni eroe un foglio: una riga per costume, due colonne (fotogrammi pari e dispari) per vista (SCH.DIRS).
-- I costumi sono fermi: nel gioco seguono testa o busto con gli spostamenti di heroes.json. Il fotogramma è più
-- grande di quello dell'eroe (34×37 contro 22×30) per far spazio a cappelli, nuvole, ali e canne; i piedi stanno
-- alla stessa riga e Godot li allinea dal basso al centro.
-- Esce: godot/assets/anim/costumes_<eroe>.png, godot/assets/anim/costumes.json
-- e art/aseprite/preview_costumes.png (ogni costume nelle cinque viste) + preview_costumes_kit.png (uno per slot).

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local SCH = dofile(ROOT .. "art/aseprite/hero_schedule.lua")
local DEF = dofile(ROOT .. "art/aseprite/costume_defs.lua")
local HEROES = { "corifea", "solista", "gemella", "organista", "campanaro", "muta", "amanuense", "prima_voce" }
local OUTLINE = "#080a14"

local W, H = SCH.W, SCH.H
local OX, OY = 9, 10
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

-- Dove finisce una parte nella vista `dir`: colonna, riga e tratto di colonne visibile. nil = non si vede.
local function place(hero, c, part, dir)
  local a = SCH.anchor(hero, part.at, dir)
  if not a then return nil end
  local w, h = #part.rows[1], #part.rows
  local x, y, lo, hi = a[1] + part.dx, a[2] + part.dy, -99, 99
  if dir == "s" then return x, y, lo, hi end
  if c.slot == "face" and dir == "e" then lo, hi = 8, 14 end
  if c.slot == "neck" and dir == "e" then lo, hi = 4, 12 end
  if c.slot == "back" then
    if w >= 16 then
      -- Ali, canne, trombe: di profilo resta la metà dietro la schiena.
      if dir == "e" then hi = x + w // 2 - 1 end
    elseif dir == "n" or dir == "ne" then
      -- Uno strumento in spalla: di spalle si vede in mezzo alla schiena.
      x, y = (dir == "n" and 8 or 6) - w // 2, 20 - h
    end
  end
  return x, y, lo, hi
end

-- Costume in una vista, fermo: testa e busto lo spostano nel gioco (heroes.json). odd = fotogrammi dispari (rows2).
local function frame(hero, c, odd, dir)
  local grid, rim = {}, {}
  for _, part in ipairs(c.parts) do
    local ol = part.outline
    if ol == nil then ol = c.outline ~= false end
    local ox, oy, lo, hi = place(hero, c, part, dir)
    local rows = (odd and part.rows2) or part.rows
    for r, row in ipairs(ox and rows or {}) do
      for k = 1, #row do
        local ch = row:sub(k, k)
        local px = ox + k - 1
        local gx, gy = px + OX, oy + r - 1 + OY
        if ch ~= "." and px >= lo and px <= hi and gx >= 1 and gy >= 1 and gx < FW - 1 and gy < FH - 1 then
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

local N, ND = #ids, #SCH.DIRS
local frames = {} -- frames[hero][row][colonna]
for _, hero in ipairs(HEROES) do
  frames[hero] = {}
  local strip = Image(FW * ND * 2, FH * N, ColorMode.RGB)
  for r, id in ipairs(ids) do
    frames[hero][r] = {}
    for d, dir in ipairs(SCH.DIRS) do
      for odd = 0, 1 do
        local col = (d - 1) * 2 + odd
        local img = frame(hero, DEF.COSTUMES[id], odd == 1, dir)
        frames[hero][r][col + 1] = img
        strip:drawImage(img, Point(col * FW, (r - 1) * FH))
      end
    end
  end
  strip:saveAs(ROOT .. "godot/assets/anim/costumes_" .. hero .. ".png")
end

-- Parte del corpo che ogni slot segue.
local FOLLOW = { head = "head", face = "head", neck = "torso", chest = "torso", back = "torso" }

local list, slots = {}, {}
for _, id in ipairs(ids) do
  list[#list + 1] = string.format("%q", id)
  slots[#slots + 1] = string.format("%q: %q", id, DEF.COSTUMES[id].slot)
end
local follow = {}
for _, slot in ipairs(DEF.SLOTS) do follow[#follow + 1] = string.format("%q: %q", slot, FOLLOW[slot]) end
local fh = io.open(ROOT .. "godot/assets/anim/costumes.json", "wb")
fh:write(string.format('{"w": %d, "h": %d, "ox": %d, "oy": %d, "slots_order": ["%s"], "ids": [%s], "slot": {%s}, "follow": {%s}}\n',
  FW, FH, OX, OY, table.concat(DEF.SLOTS, '", "'), table.concat(list, ", "), table.concat(slots, ", "), table.concat(follow, ", ")))
fh:close()

-- ─── Anteprime ──────────────────────────────────────────────────────────
-- Eroe (primo fotogramma) e costumi in una vista; di spalle la schiena passa davanti al corpo.
local function compose(hero, heroStrip, d, rowsOn)
  local img = Image(FW, FH, ColorMode.RGB)
  local hf = Image(heroStrip, Rectangle(0, (d - 1) * HFH, HFW, HFH))
  local hp = Point(OX - HOX, FH - HFH)
  local away = SCH.DIRS[d] == "n" or SCH.DIRS[d] == "ne"
  if away then img:drawImage(hf, hp) end
  for _, slot in ipairs(DEF.SLOTS) do
    if slot == "neck" and not away then img:drawImage(hf, hp) end
    for _, r in ipairs(rowsOn) do
      if DEF.COSTUMES[ids[r]].slot == slot then img:drawImage(frames[hero][r][d * 2 - 1], Point(0, 0)) end
    end
  end
  return img
end

local Z, GAP = 3, 3
local cw, ch = FW * Z + GAP, FH * Z + GAP
-- Ogni costume sulla Corifea nelle cinque viste, su tre colonne; poi il kit (uno per slot) su ogni eroe.
local COLS = 6
local prev = Image(COLS * ND * cw, math.ceil(N / COLS) * ch, ColorMode.RGB)
prev:clear(hex("#3a3850"))
local kit = Image(ND * cw, #HEROES * ch, ColorMode.RGB)
kit:clear(hex("#3a3850"))
local KIT = { corona = true, lente = true, campanello = true, cuore_di_bronzo = true, coro_infinito = true }
local kitRows = {}
for r, id in ipairs(ids) do if KIT[id] then kitRows[#kitRows + 1] = r end end
local function strip(hero) return Image { fromFile = ROOT .. "godot/assets/anim/hero_" .. hero .. ".png" } end
local cori = strip("corifea")
for d = 1, ND do
  for r = 1, N do
    local img = compose("corifea", cori, d, { r })
    img:resize(FW * Z, FH * Z)
    prev:drawImage(img, Point((((r - 1) % COLS) * ND + d - 1) * cw, (r - 1) // COLS * ch))
  end
  for h, hero in ipairs(HEROES) do
    local img = compose(hero, strip(hero), d, kitRows)
    img:resize(FW * Z, FH * Z)
    kit:drawImage(img, Point((d - 1) * cw, (h - 1) * ch))
  end
end
prev:saveAs(ROOT .. "art/aseprite/preview_costumes.png")
kit:saveAs(ROOT .. "art/aseprite/preview_costumes_kit.png")

return N .. " costumi × " .. #HEROES .. " eroi"
