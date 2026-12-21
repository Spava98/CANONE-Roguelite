-- Animazioni dei sei eroi giocabili, generate in Aseprite (aseprite-live → run_lua: return dofile(<questo file>)).
-- Ogni eroe è disegnato a 16×19 (più grande dello sprite statico 12×15, per avere volti e vesti leggibili) in parti
-- a caratteri (testa, busto, gambe) ricomposte fotogramma per fotogramma con respiro, passo, scatto e un
-- dettaglio proprio (nota, fiamme, ciocche, spartito, campana, velo).
-- Esce: art/aseprite/hero_<id>.aseprite (con i tag) e godot/assets/anim/hero_<id>.png (striscia orizzontale).
-- Fotogrammi 22×23, piedi sulla penultima riga (contorno sotto) come gli sprite statici.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local SCH = dofile(ROOT .. "art/aseprite/hero_schedule.lua")
local W, H = SCH.W, SCH.H      -- sprite: testa 0..10, busto 11..15, gambe 16..18 (proporzioni chibi)
local OX, OY = 3, 3            -- origine dello sprite dentro il fotogramma
local FW, FH = W + 2 * OX, H + OY + 1
local OUTLINE = "#080a14"

-- Programma dei fotogrammi, uguale per tutti (hero_schedule.lua, condiviso con i costumi delle reliquie).
local SCHEDULE = SCH.SCHEDULE

-- Gambe: tre righe ancorate in basso (16..18); la prima resta sotto il busto finché non si alza.
local function legs(L)
  local p = ".....LL..LL....."
  local v = {
    stand = { p, p, "....LLL..LLL...." },
    liftR = { p, ".....LL..LLL....", "....LLL........." },
    liftL = { p, "....LLL..LL.....", ".........LLL...." },
    dash = { p, "....LL....LL....", "..LLL......LLL.." },
    dash2 = { p, "....LL...LL.....", "..LLL...LLL....." },
  }
  local out = {}
  for k, rows in pairs(v) do
    out[k] = {}
    for i, r in ipairs(rows) do out[k][i] = r:gsub("L", L) end
  end
  return out
end

-- Pelle e occhi comuni (ogni eroe può sovrascriverli): f pelle, F ombra, p guance, w bianco, e pupilla,
-- E palpebra chiusa, m bocca. '*' è la luce del colore principale (main) dell'eroe.
local SKIN = { f = "#f1d9b5", F = "#d8b48e", p = "#f0a0a0", w = "#ffffff", e = "#1a1a2e", E = "#a8805e", m = "#b8505a" }

-- ─── Gli eroi ───────────────────────────────────────────────────────────
-- head: 11 righe, torso: 5 righe (tutte larghe 16), L: carattere delle gambe.
-- fx(i, f, put): dettagli per fotogramma; put(x, y, ch) in coordinate dello sprite (anche fuori, -3..18).

local HEROES = {}

-- Corifea: cappuccio blu notte, veste chiara con il colletto d'oro. Canta: in posa le sale una nota.
HEROES.corifea = {
  main = "r",
  palette = { h = "#2b3a67", H = "#4862aa", I = "#7a96e0", r = "#f1e6c0", R = "#c2b184", g = "#ffcf5c", G = "#c99a2a",
    b = "#3a2f4a", n = "#ffe9a0" },
  head = {
    "....hhhhhhhh....",
    "..hhHHIIIHHHhh..",
    ".hHHIIHHHHHHHHh.",
    ".hHIHHHHHHHHHHh.",
    ".hHHHffffffHHHh.",
    ".hHHffffffffHHh.",
    ".hHffeffffeffHh.",
    ".hHffeffffeffHh.",
    ".hHfpffmmffpfHh.",
    "..hHffffffffHh..",
    "...hhggGGgghh...",
  },
  torso = {
    "...rrrrggrrrr...",
    "..rRrrrgGrrrRr..",
    ".ffRr*rrrrrrRff.",
    ".ffRRrrrrrrRRff.",
    "...RRRrrrrRRR...",
  },
  L = "b",
  fx = function(i, f, put)
    if f.tag == "idle" then
      if i >= 1 then
        local y = 6 - i
        put(15, y, "n"); put(16, y, "n"); put(16, y - 1, "n"); put(16, y - 2, "G")
      end
    else
      local s = (i % 2 == 0) and 0 or 1
      local x = f.hx or 0
      put(0 + x, 7 + f.hy, "h"); put(-1 + x, 7 + f.hy + s, "h"); put(-1 + x, 8 + f.hy, "H")
      if f.tag == "dash" then put(-2, 8 + f.hy, "h"); put(-3, 9 + f.hy, "h") end
    end
  end,
}

-- Solista: nessuna Voce, «solo le sue mani»: frac nero, guanti bianchi, farfallino rosso, ciuffo all'indietro.
HEROES.solista = {
  main = "C",
  palette = { R = "#c8402c", y = "#ff8a5a", k = "#14101e", C = "#3a3052", H = "#5e5078", c = "#221a30",
    s = "#f1e6c0", r = "#c8283c", W = "#ffffff", G = "#c8c8d8" },
  head = {
    "......kkkk......",
    "....kkRyyRRk....",
    "...kRRRyyRRRRk..",
    "..kRRRRRRRRRRRk.",
    "..kRRffffffffRk.",
    "..kRffffffffffk.",
    "..kffeffffeffk..",
    "..kffeffffeffk..",
    "...fpffmmffpf...",
    "....ffffffff....",
    "...ccCsrrsCcc...",
  },
  torso = {
    "..cCCCssssCCCc..",
    "..cCHCssssCHCc..",
    ".WWCCCHssHCCCWW.",
    ".WGC*CCssCCCCGW.",
    "...cCCCCCCCCc...",
  },
  L = "k",
  -- Senza Voci, solo le mani: in posa un guanto accenna un gesto da virtuoso; camminando le code del frac sventolano.
  fx = function(i, f, put)
    local t, x = f.ty, (f.tx or 0)
    if f.tag == "idle" then
      if i == 1 or i == 2 then put(13, 11 + t, "W"); put(14, 12 + t, "W"); put(15, 11 + t, "W") end
      if i == 2 then put(16, 10 + t, "y") end
    else
      local wave = (i % 2 == 0) and 0 or 1
      put(2 + x, 15 + t, "c"); put(1 + x, 16 + t - wave, "c"); put(0 + x, 16 + t, "C")
      if f.tag == "dash" then put(-1, 16 + t, "c"); put(-2, 17 + t, "c") end
    end
  end,
}

-- Gemella: capelli lunghi in due toni (lilla e viola), abito diviso a metà con la spilla.
HEROES.gemella = {
  main = "D",
  palette = { a = "#d8c4ff", A = "#6a4aa8", B = "#9a7ad8", D = "#b896f0", d = "#4a3080", b = "#2a1a40", g = "#ffcf5c" },
  head = {
    "....aaaaAAAA....",
    "...aaaaaAAAAA...",
    "..aaa*aaAABAAA..",
    ".aaaaaaaAAAAAAA.",
    ".aaaffffffffAAA.",
    ".aaffffffffffAA.",
    ".aaffeffffeffAA.",
    ".aaffeffffeffAA.",
    ".aafpffmmffpfAA.",
    ".aa.ffffffff.AA.",
    ".aa..DDDdddd.AA.",
  },
  torso = {
    ".a.DDDDDddddd.A.",
    ".a.DDwDDddgdd.A.",
    ".ffDDDDDdddddff.",
    ".ffD*DDDdddddff.",
    "...DDDDDddddd...",
  },
  L = "b",
  -- Le due ciocche (una chiara, una scura) ondeggiano in controfase.
  fx = function(i, f, put)
    local t, s = f.ty, (i % 2 == 0) and 0 or 1
    if f.tag == "idle" then
      put(1 - s, 11 + t, "a"); put(1, 12 + t, "a")
      put(14 + s, 11 + t, "A"); put(14, 12 + t, "A")
    else
      local back = f.tag == "dash" and 2 or 1
      put(1 - back, 10 + t + s, "a"); put(0 - back, 11 + t, "a"); put(1 - back, 12 + t - s, "a")
      put(15 - back, 11 + t, "A"); put(16 - back, 12 + t + s, "A")
    end
  end,
}

-- Organista: giovane, allieva del Custode; chignon con lo spillo d'oro, tonaca con la stola d'oro e lo spartito aperto.
HEROES.organista = {
  main = "K",
  palette = { y = "#fff27a", Y = "#c9a83a", h = "#4a2418", H = "#7a3e24", I = "#a85a34", k = "#2a2418", K = "#5a4a28",
    n = "#7a6438", P = "#f8f4e0", Q = "#d8d0b0", l = "#5a5a7a", g = "#ffcf5c" },
  head = {
    "......hhhhy.....",
    ".....hHIHHh.....",
    "...hhhhhhhhhh...",
    "..hHHIHHHHHHHh..",
    "..hHffffffffHh..",
    "..hffffffffffh..",
    "..hffeffffeffh..",
    "..hffeffffeffh..",
    "..hfpffmmffpfh..",
    "..hhffffffffhh..",
    "...kKKnKKnKKk...",
  },
  torso = {
    "..kKKgKKKKgKKk..",
    "..kKgPPlPPlPgk..",
    ".kKgffPlPPlffgk.",
    ".kK*KgKKKKgKKKk.",
    "..kkKgKKKKgKkk..",
  },
  L = "k",
  -- Lo spartito: in posa le pagine si sfogliano; camminando una nota ne scappa via.
  fx = function(i, f, put)
    local t, x = f.ty, (f.tx or 0)
    if f.tag == "idle" then
      if i == 2 then put(7 + x, 12 + t, "P"); put(8 + x, 12 + t, "Q") end
      if i == 3 then put(8 + x, 12 + t, "P"); put(8 + x, 11 + t, "Q") end
    else
      local ph = i % 3
      local y = 11 + t + (ph == 1 and 1 or 0)
      put(-1 + x - ph, y, "g"); put(-1 + x - ph, y - 1, "g"); put(-ph + x, y - 2, "g")
    end
  end,
}

-- Campanaro: barba folta, spalle larghe, corda a tracolla e la campana al fianco.
HEROES.campanaro = {
  main = "j",
  palette = { h = "#4a2e14", b = "#c88a4a", B = "#e8b070", j = "#6a4a2a", J = "#9a6a3a", r = "#e8c890", g = "#ffcf5c",
    G = "#b8862a", W = "#fff4c8" },
  head = {
    "....hhhhhhhh....",
    "...hhhhhhhhhh...",
    "..hhhhhhhhhhhh..",
    "..hhffffffffhh..",
    "..hffffffffffh..",
    "..hffeffffeffh..",
    "..hffeffffeffh..",
    "..fbBbbbbbbBbf..",
    "..bbbbbmmbbbbb..",
    "...bbbbbbbbbb...",
    "....bbbbbbbb....",
  },
  torso = {
    "..jjjjbbbbjjjj..",
    ".jjJJrjjjjjJJjj.",
    "ffjjJjrjjjjjJjff",
    "ffj*jjjrjjjjjjff",
    "..jjjjjjjrjjjj..",
  },
  L = "h",
  -- La campana al fianco oscilla col passo e tintinna.
  fx = function(i, f, put)
    local t, x = f.ty, (f.tx or 0)
    local sw
    if f.tag == "walk" then sw = ({ 0, 1, 1, 0, -1, -1 })[(i % 6) + 1]
    elseif f.tag == "dash" then sw = -1
    else sw = (i == 2) and 1 or 0 end
    local bx, by = 13 + x + sw, 15 + t
    put(bx, by, "g"); put(bx + 1, by, "g"); put(bx + 2, by, "G")
    put(bx - 1, by + 1, "g"); put(bx, by + 1, "W"); put(bx + 1, by + 1, "g"); put(bx + 2, by + 1, "G")
    put(bx - 1, by + 2, "G"); put(bx, by + 2, "g"); put(bx + 1, by + 2, "g"); put(bx + 2, by + 2, "G")
    put(bx + 1, by + 3, "G")
    if f.tag == "walk" and sw ~= 0 then put(bx + 3 + (sw > 0 and 1 or 0), by - 1, "W") end
  end,
}

-- Muta: cappuccio profondo e velo sulla bocca; restano gli occhi, che a volte brillano.
HEROES.muta = {
  main = "C",
  palette = { V = "#bfefff", v = "#e8f8ff", u = "#a8d8f0", C = "#3a6a90", c = "#1e3a58", i = "#8fd0ff" },
  head = {
    ".....VVVVVV.....",
    "....VCCCCCCV....",
    "...VCCCCCCCCV...",
    "..VCCC*CCCCCCV..",
    ".VCCCCCCCCCCCCV.",
    ".VCCcffffffcCCV.",
    ".VCcffeffeffcCV.",
    ".VCcffeffeffcCV.",
    ".VCcvvvvvvvvcCV.",
    "..VCvvvuvvvvCV..",
    "...VcvvuvvvcV...",
  },
  torso = {
    "...cCVvvvvVCc...",
    "..cCCVvvuvVCCc..",
    ".ffCCCVvvVCCCff.",
    ".ffC*CCVVCCCCff.",
    "...cCCCCCCCCc...",
  },
  L = "c",
  -- Il velo si gonfia dietro; nei fotogrammi in posa gli occhi brillano appena.
  fx = function(i, f, put)
    local t, x = f.ty, (f.tx or 0)
    if f.tag == "idle" then
      if i == 2 and not f.blink then put(6, 6 + f.hy, "i"); put(9, 6 + f.hy, "i") end
      put(1, 16 + t, "c")
    else
      local s = (i % 2 == 0) and 0 or 1
      put(1 + x, 8 + f.hy, "V"); put(0 + x, 9 + t + s, "V"); put(-1 + x, 10 + t, "v")
      if f.tag == "dash" then put(-2, 10 + t, "v"); put(-3, 11 + t, "V") end
      put(0 + x, 15 + t, "c"); put(-1 + x, 16 + t - s, "c")
    end
  end,
}

-- ─── Composizione ───────────────────────────────────────────────────────

local function hex(s)
  local n = tonumber(s:sub(2, 7), 16)
  local a = #s >= 9 and tonumber(s:sub(8, 9), 16) or 255
  return Color { r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255, a = a }
end

local function lighten(c, k)
  return Color { r = c.red + (255 - c.red) * k, g = c.green + (255 - c.green) * k, b = c.blue + (255 - c.blue) * k, a = 255 }
end

local function check(id, hero)
  for part, rows in pairs({ head = hero.head, torso = hero.torso }) do
    for r, row in ipairs(rows) do
      if #row ~= W then error(string.format("%s.%s riga %d: larga %d invece di %d", id, part, r, #row, W)) end
    end
  end
  if #hero.head ~= 11 or #hero.torso ~= 5 then error(id .. ": servono 11 righe di testa e 5 di busto") end
end

local function frame(hero, pal, i, f)
  local grid = {}
  local function put(x, y, ch)
    local gx, gy = x + OX, y + OY
    if ch ~= "." and gx >= 1 and gy >= 1 and gx < FW - 1 and gy < FH - 1 then grid[gy * FW + gx] = ch end
  end
  local function block(rows, r0, dx, dy)
    for r, row in ipairs(rows) do
      for c = 1, #row do put(c - 1 + dx, r0 + r - 1 + dy, row:sub(c, c)) end
    end
  end
  block(legs(hero.L)[f.legs], 16, 0, 0)
  block(hero.torso, 11, f.tx or 0, f.ty)
  local head = hero.head
  if f.blink then
    head = {}
    for r, row in ipairs(hero.head) do head[r] = row:gsub("[we]", "E") end
  end
  block(head, 0, f.hx or 0, f.hy)
  hero.fx(i, f, put)
  -- Scatto: due righe di velocità dietro il corpo.
  if f.tag == "dash" then
    local k = (i % 2 == 0) and 0 or 1
    for x = -3 - k, -1 - k do
      local key = (OY + 12) * FW + x + OX
      if x + OX >= 0 then grid[key] = grid[key] or "~" end
    end
    for x = -2, 0 do
      local key = (OY + 16 + k) * FW + x + OX - 1
      if x + OX - 1 >= 0 then grid[key] = grid[key] or "~" end
    end
  end
  local img = Image(FW, FH, ColorMode.RGB)
  local out = hex(OUTLINE)
  local solid = function(x, y) local ch = grid[y * FW + x]; return ch ~= nil and ch ~= "~" end
  for y = 0, FH - 1 do
    for x = 0, FW - 1 do
      local ch = grid[y * FW + x]
      if ch == "~" then
        img:drawPixel(x, y, hex("#ffffff66"))
      elseif ch then
        img:drawPixel(x, y, pal[ch] or hex("#ff00ff"))
      elseif solid(x - 1, y) or solid(x + 1, y) or solid(x, y - 1) or solid(x, y + 1) then
        img:drawPixel(x, y, out)
      end
    end
  end
  return img
end

local report = {}
for _, id in ipairs({ "corifea", "solista", "gemella", "organista", "campanaro", "muta" }) do
  local hero = HEROES[id]
  check(id, hero)
  local pal = {}
  for ch, col in pairs(SKIN) do pal[ch] = hex(col) end
  for ch, col in pairs(hero.palette) do pal[ch] = hex(col) end
  pal["*"] = lighten(pal[hero.main], 0.4)
  local spr = Sprite(FW, FH, ColorMode.RGB)
  local strip = Image(FW * #SCHEDULE, FH, ColorMode.RGB)
  app.transaction(function()
    for i, f in ipairs(SCHEDULE) do
      if i > 1 then spr:newEmptyFrame() end
      local img = frame(hero, pal, i - 1, f)
      spr:newCel(spr.layers[1], spr.frames[i], img, Point(0, 0))
      spr.frames[i].duration = f.ms / 1000
      strip:drawImage(img, Point((i - 1) * FW, 0))
    end
    spr.layers[1].name = "eroe"
    local first = 1
    for i = 2, #SCHEDULE + 1 do
      if i > #SCHEDULE or SCHEDULE[i].tag ~= SCHEDULE[first].tag then
        spr:newTag(first, i - 1).name = SCHEDULE[first].tag
        first = i
      end
    end
  end)
  spr:saveAs(ROOT .. "art/aseprite/hero_" .. id .. ".aseprite")
  strip:saveAs(ROOT .. "godot/assets/anim/hero_" .. id .. ".png")
  spr:close()
  report[#report + 1] = id
end

-- Indice per Godot: tag → primo fotogramma e durate.
local tags, first = {}, 1
for i = 2, #SCHEDULE + 1 do
  if i > #SCHEDULE or SCHEDULE[i].tag ~= SCHEDULE[first].tag then
    local ms = {}
    for k = first, i - 1 do ms[#ms + 1] = tostring(SCHEDULE[k].ms) end
    tags[#tags + 1] = string.format('"%s":{"from":%d,"ms":[%s]}', SCHEDULE[first].tag, first - 1, table.concat(ms, ","))
    first = i
  end
end
local fh = io.open(ROOT .. "godot/assets/anim/heroes.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"tags":{%s}}\n', FW, FH, table.concat(tags, ",")))
fh:close()

return table.concat(report, ",")
