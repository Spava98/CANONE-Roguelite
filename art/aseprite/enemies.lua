-- Animazioni dei nemici, generate in Aseprite (aseprite-live → run_lua: return dofile(<questo file>)).
-- I 48 nemici condividono 7 sagome ricolorate per bioma. Qui ogni sagoma è ridisegnata più grande e dettagliata
-- (occhi a due toni, luci e ombre) con le sue animazioni (idle, move, windup, act) come operazioni sulle righe a
-- caratteri; poi si applicano la palette del nemico e un accessorio del suo bioma (alghe e gocce nella Navata,
-- ottone nel Canneto, occhiali e libri nella Biblioteca, campanelle nel Campanile).
-- Legge art/aseprite/enemy_defs.json (npm run export-sprite-defs) e godot/data/json/biomes.json.
-- Esce: art/aseprite/enemies/<id>.aseprite (con i tag) e godot/assets/anim/enemy_<id>.png + enemies.json.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local PAD = 3             -- colonne libere ai lati della griglia (spostamenti, scie)
local TOP = 5             -- righe libere sopra (salti, stiramenti, effetti)

local SCHEDULE = {
  { tag = "idle", ms = 200 }, { tag = "idle", ms = 140 }, { tag = "idle", ms = 200 }, { tag = "idle", ms = 140 },
  { tag = "move", ms = 100 }, { tag = "move", ms = 100 }, { tag = "move", ms = 100 }, { tag = "move", ms = 100 },
  { tag = "windup", ms = 90 }, { tag = "windup", ms = 90 },
  { tag = "act", ms = 70 }, { tag = "act", ms = 70 },
}

-- Colori degli accessori per bioma: 1 chiaro, 2 medio, 3 scuro.
local BIOME_COLORS = {
  navata = { "#c8f4ff", "#4fb89a", "#2a6a58" },
  canneto = { "#fff2b0", "#e0b040", "#8a6418" },
  biblioteca = { "#fff6e0", "#e0d0a8", "#3a2a30" },
  campanile = { "#ffe8a8", "#c8923a", "#6a4a20" },
}

-- ─── Operazioni sulle righe ─────────────────────────────────────────────
-- Le righe sono già allargate di PAD per lato; gli indici di riga sono quelli della sagoma (da 1).

local function copy(R) local o = {} for i, r in ipairs(R) do o[i] = r end return o end
local function padRow(s) return string.rep(".", PAD) .. s .. string.rep(".", PAD) end

-- Toglie le righe indicate (schiacciamento), dall'ultima.
local function drop(R, ...)
  local ks = { ... }
  table.sort(ks, function(a, b) return a > b end)
  local o = copy(R)
  for _, k in ipairs(ks) do table.remove(o, k) end
  return o
end

-- Raddoppia le righe indicate (stiramento).
local function dup(R, ...)
  local ks = { ... }
  table.sort(ks, function(a, b) return a > b end)
  local o = copy(R)
  for _, k in ipairs(ks) do table.insert(o, k, o[k]) end
  return o
end

-- Inserisce una riga vuota dopo la riga k (stacca ciò che sta sopra: aureole).
local function gap(R, k)
  local o = copy(R)
  table.insert(o, k + 1, string.rep(".", #o[1]))
  return o
end

-- Sposta in orizzontale le righe a..b di dx.
local function shift(R, a, b, dx)
  local o = copy(R)
  for k = a, b do
    local r = o[k]
    if dx > 0 then o[k] = string.rep(".", dx) .. r:sub(1, #r - dx)
    elseif dx < 0 then o[k] = r:sub(1 - dx) .. string.rep(".", -dx) end
  end
  return o
end

-- Sostituisce una riga (scritta senza margini).
local function set(R, k, s) local o = copy(R); o[k] = padRow(s); return o end

-- Sostituisce un carattere in tutta la sagoma (o nelle righe a..b).
local function sub(R, from, to, a, b)
  local o = copy(R)
  for k = a or 1, b or #o do o[k] = o[k]:gsub(from, to) end
  return o
end

-- Cornice rettangolare (occhiali): pixel {x, y, ch} attorno al rettangolo x0..x1, y0..y1.
local function frameRect(x0, y0, x1, y1, ch, out)
  for x = x0 + 1, x1 - 1 do out[#out + 1] = { x, y0, ch }; out[#out + 1] = { x, y1, ch } end
  for y = y0 + 1, y1 - 1 do out[#out + 1] = { x0, y, ch }; out[#out + 1] = { x1, y, ch } end
  return out
end

local function cat(...)
  local o = {}
  for _, t in ipairs({ ... }) do for _, v in ipairs(t) do o[#o + 1] = v end end
  return o
end

-- ─── Le sette sagome ────────────────────────────────────────────────────
-- base: righe senza margini; main/dark: caratteri del colore principale e del suo scuro.
-- Caratteri derivati: '*' luce, '%' ombra (tra main e dark), 'w' bianco degli occhi se la palette non lo ha.
-- acc[bioma]: pixel {x (da 0), riga (da 1), '1'|'2'|'3'} dell'accessorio, stampati sulla base prima delle animazioni.
-- frames(B): dodici fotogrammi { rows, dy (su = negativo), ov = {{x, y, ch}} in coordinate della sagoma }.
-- Effetti: '!' bagliore di carica, '~' scia/polvere semitrasparente, 'o' bolla.

local SHAPES = {}

-- Bestiolina con le antenne (sordina, tromba, tarlo, chierico, rintocco, gargolla): rusher.
SHAPES.sordina = {
  main = "b", dark = "d",
  base = {
    "S............S",
    ".s..........s.",
    "..s.dddddd.s..",
    "...d**bbbbd...",
    "..d**bbbbbbd..",
    ".d*bbbbbbbbbd.",
    ".dbwwbbbbwwbd.",
    ".dbwebbbbewbd.",
    "d%bbbbbbbbbb%d",
    "d%bbbbddbbbb%d",
    ".d%bbbbbbbb%d.",
    "..dd%%bb%%dd..",
    "...dd....dd...",
  },
  acc = {
    navata = { { 5, 3, "2" }, { 6, 3, "2" }, { 4, 4, "2" }, { 5, 4, "3" }, { 3, 5, "2" }, { 2, 6, "3" }, { 11, 10, "1" } },
    canneto = { { 5, 2, "3" }, { 6, 2, "2" }, { 7, 2, "2" }, { 8, 2, "3" }, { 6, 1, "1" }, { 7, 1, "2" } },
    biblioteca = cat(frameRect(2, 6, 5, 9, "3", {}), frameRect(8, 6, 11, 9, "3", {}), { { 6, 7, "3" }, { 7, 7, "3" } }),
    campanile = { { 6, 12, "2" }, { 7, 12, "2" }, { 5, 13, "2" }, { 6, 13, "1" }, { 7, 13, "2" }, { 8, 13, "3" } },
  },
  frames = function(B)
    local glow = function(R) return sub(R, "e", "!") end
    local blink = function(R) return sub(sub(R, "w", "b", 7, 8), "e", "d", 7, 8) end
    local tuck = function(R) return set(R, #R, "....d....d....") end
    local antIn = function(R) return set(set(R, 1, "..S........S.."), 2, "...s......s...") end
    return {
      { rows = B },
      { rows = antIn(B) },
      { rows = drop(B, 9) },
      { rows = blink(B) },
      { rows = drop(B, 9) },
      { rows = tuck(B), dy = -1 },
      { rows = tuck(shift(dup(B, 9), 1, 3, -1)), dy = -3 },
      { rows = tuck(B), dy = -1 },
      { rows = glow(shift(drop(B, 5, 9), 1, 3, -1)) },
      { rows = glow(shift(drop(B, 5, 9), 1, 2, -2)) },
      { rows = glow(shift(dup(B, 9), 1, 8, 1)), ov = { { -2, 7, "~" }, { -3, 7, "~" }, { -1, 11, "~" } } },
      { rows = glow(shift(dup(B, 9, 10), 1, 9, 1)), ov = { { -3, 6, "~" }, { -4, 6, "~" }, { -2, 11, "~" }, { -3, 11, "~" } } },
    }
  end,
}

-- Spettro con la bocca a "O" (stonatore, cornetta, pagina, goccia, campanella…): shooter, fluttua.
SHAPES.stonatore = {
  main = "p", dark = "d",
  base = {
    "....dddd....",
    "..ddp**pdd..",
    ".dp**pppppd.",
    ".dp*ppppppd.",
    "dpppwwppwwpd",
    "dpppweppewpd",
    "d%pppppppp%d",
    "d%pppggppp%d",
    "d%ppgddgpp%d",
    "d%ppgddgpp%d",
    "d%pppggppp%d",
    ".d%pppppp%d.",
    ".d%%pppp%%d.",
    "..d%.pp.%d..",
    "..d..dd..d..",
  },
  acc = {
    navata = { { 4, 1, "2" }, { 5, 1, "2" }, { 3, 2, "2" }, { 3, 3, "3" }, { 2, 4, "2" }, { 9, 12, "1" } },
    canneto = { { 6, 1, "2" }, { 7, 1, "2" }, { 8, 1, "1" }, { 9, 1, "2" }, { 7, 2, "3" }, { 8, 2, "3" } },
    biblioteca = cat(frameRect(3, 4, 6, 7, "3", {}), frameRect(7, 4, 10, 7, "3", {})),
    campanile = { { 11, 9, "3" }, { 10, 10, "2" }, { 11, 10, "1" }, { 10, 11, "2" }, { 11, 11, "2" }, { 11, 12, "3" } },
  },
  frames = function(B)
    local shut = function(R) return set(set(set(set(R, 8, "d%pppppppp%d"), 9, "d%pppggppp%d"), 10, "d%pppppppp%d"), 11, "d%pppppppp%d") end
    local wide = function(R) return set(set(set(set(R, 8, "d%ppggggpp%d"), 9, "d%pg!!!!gp%d"), 10, "d%pg!!!!gp%d"), 11, "d%ppggggpp%d") end
    local tailR = function(R) return shift(R, 14, 15, 1) end
    local tailL = function(R) return shift(R, 14, 15, -1) end
    local glow = function(R) return sub(R, "e", "!") end
    local blink = function(R) return sub(sub(R, "w", "p", 5, 6), "e", "d", 5, 6) end
    return {
      { rows = B },
      { rows = tailR(B), dy = -1 },
      { rows = shut(tailR(B)), dy = -1 },
      { rows = blink(tailL(B)) },
      { rows = tailL(B), dy = -1 },
      { rows = shift(tailL(tailL(B)), 1, 7, 1), dy = -2 },
      { rows = tailL(B), dy = -1 },
      { rows = B },
      { rows = glow(drop(wide(B), 12)) },
      { rows = glow(drop(wide(B), 12, 13)), ov = { { 5, -1, "!" }, { 6, -2, "!" } } },
      { rows = glow(sub(shift(dup(wide(B), 7), 1, 7, -1), "g", "!")) },
      { rows = glow(shift(B, 1, 6, -1)) },
    }
  end,
}

-- Grosso bestione (basso, tuba, tomo, zampillo, batacchio, cupola…): slammer, ondeggia e schiaccia.
SHAPES.basso = {
  main = "a", dark = "d",
  base = {
    ".......dddddddd.......",
    "....dddaaaaaaaaddd....",
    "...daa**aaaaaaaaaad...",
    "..daa***aaaaaaaaaaad..",
    ".dall**aaaaaaaaaallad.",
    ".dlaaaaaaaaaaaaaaaald.",
    "daaaawwwaaaaaawwwaaaad",
    "daaaaweeaaaaaaeewaaaad",
    "daaaa%ee%aaaa%ee%aaaad",
    "daaaaaaaaaaaaaaaaaaaad",
    "daaaaaddddddddddaaaaad",
    "d%aaaaaaaaaaaaaaaaaa%d",
    "d%aaaaaaaaaaaaaaaaaa%d",
    "d%%aaaaaaaaaaaaaaaa%%d",
    ".d%%aaaaaaaaaaaaaa%%d.",
    ".dd%%aaaaaaaaaaaa%%dd.",
    "..ddd%%%aaaaaa%%%ddd..",
    "...ddd..dddddd..ddd...",
    "...ddd...dddd...ddd...",
  },
  acc = (function()
    local band = {}
    for x = 2, 19 do band[#band + 1] = { x, 6, "2" } end
    band[#band + 1] = { 4, 6, "1" }; band[#band + 1] = { 5, 6, "1" }
    band[#band + 1] = { 2, 6, "3" }; band[#band + 1] = { 19, 6, "3" }
    return {
      navata = { { 8, 1, "2" }, { 9, 1, "2" }, { 7, 2, "2" }, { 8, 2, "3" }, { 6, 3, "2" }, { 5, 4, "3" }, { 4, 5, "2" },
        { 3, 6, "2" }, { 17, 13, "1" }, { 15, 4, "1" } },
      canneto = band,
      biblioteca = cat(frameRect(4, 6, 8, 10, "3", {}), frameRect(13, 6, 17, 10, "3", {}),
        { { 9, 7, "3" }, { 10, 7, "3" }, { 11, 7, "3" }, { 12, 7, "3" } }),
      campanile = { { 10, 1, "2" }, { 11, 1, "2" }, { 9, 2, "2" }, { 10, 2, "1" }, { 11, 2, "2" }, { 12, 2, "3" },
        { 8, 3, "2" }, { 9, 3, "2" }, { 10, 3, "1" }, { 11, 3, "2" }, { 12, 3, "2" }, { 13, 3, "3" }, { 10, 4, "3" }, { 11, 4, "3" } },
    }
  end)(),
  frames = function(B)
    local blink = function(R)
      return set(set(set(R, 7, "daaaaaaaaaaaaaaaaaaaad"), 8, "daaaadddaaaaaadddaaaad"), 9, "daaaaaaaaaaaaaaaaaaaad")
    end
    local glow = function(R) return sub(R, "e", "!") end
    local roar = function(R) return set(set(R, 11, "daaaaddddddddddddaaaad"), 12, "d%aaad!d!d!d!d!d!daa%d") end
    local liftR = function(R) return set(R, #R, "...ddd...dddd.........") end
    local liftL = function(R) return set(R, #R, ".........dddd...ddd...") end
    local dust1 = { { -1, 18, "~" }, { -2, 18, "~" }, { 22, 18, "~" }, { 23, 18, "~" } }
    local dust2 = { { -3, 17, "~" }, { -3, 18, "~" }, { -2, 18, "~" }, { 23, 18, "~" }, { 24, 17, "~" }, { 24, 18, "~" } }
    return {
      { rows = B },
      { rows = drop(B, 13) },
      { rows = blink(drop(B, 13)) },
      { rows = B },
      { rows = liftR(shift(B, 1, 10, 1)) },
      { rows = drop(B, 13) },
      { rows = liftL(shift(B, 1, 10, -1)) },
      { rows = drop(B, 13) },
      { rows = glow(dup(roar(B), 5, 14)), dy = -1 },
      { rows = glow(dup(roar(B), 5, 5, 14)), dy = -2 },
      { rows = glow(drop(B, 5, 13, 14)), ov = dust1 },
      { rows = glow(drop(B, 5, 13)), ov = dust2 },
    }
  end,
}

-- Corista con l'aureola e la gorgiera (corista, leggio, copista, bibliotecaria, zittitore, orologiaio).
SHAPES.corista = {
  main = "t", dark = "d",
  base = {
    "..yyyyyyyy..",
    ".y........y.",
    "..yyyyyyyy..",
    "...dddddd...",
    "..d%%%%%%d..",
    ".d%tt**tt%d.",
    ".d%wwttww%d.",
    ".d%wettew%d.",
    ".d%ttddtt%d.",
    "..d%tttt%d..",
    ".dyyttttyyd.",
    "d%yyyyyyyy%d",
    "d%tttttttt%d",
    "d%tt%tt%tt%d",
    "d%tt%tt%tt%d",
    ".d%%d%%d%%d.",
    "..dd....dd..",
  },
  acc = {
    navata = { { 3, 5, "2" }, { 4, 5, "2" }, { 2, 6, "2" }, { 2, 7, "3" }, { 9, 14, "1" } },
    canneto = { { 10, 11, "3" }, { 10, 12, "2" }, { 11, 12, "1" }, { 10, 13, "2" }, { 11, 13, "2" }, { 11, 14, "3" } },
    biblioteca = { { 3, 13, "1" }, { 4, 13, "1" }, { 5, 13, "3" }, { 6, 13, "3" }, { 7, 13, "1" }, { 8, 13, "1" },
      { 3, 14, "2" }, { 4, 14, "2" }, { 5, 14, "3" }, { 6, 14, "3" }, { 7, 14, "2" }, { 8, 14, "2" } },
    campanile = { { 9, 12, "3" }, { 9, 13, "2" }, { 10, 13, "2" }, { 8, 14, "2" }, { 9, 14, "1" }, { 10, 14, "2" }, { 9, 15, "3" } },
  },
  frames = function(B)
    -- Le righe del corpo si cercano dal fondo: le aureole staccate (gap) aggiungono righe in cima.
    local sing = function(R) return set(R, #R - 8, ".d%tddddt%d.") end
    local halo = function(R) return sub(R, "y", "!", 1, 3) end
    local glow = function(R) return sub(R, "e", "!") end
    local hem = function(R) return set(R, #R, "...dd..dd...") end
    local blink = function(R) return sub(sub(R, "w", "t", 7, 8), "e", "d", 7, 8) end
    local note = { { 12, 3, "y" }, { 12, 2, "y" }, { 13, 1, "y" } }
    return {
      { rows = B },
      { rows = gap(sing(B), 3) },
      { rows = gap(sing(B), 3), ov = note },
      { rows = blink(B) },
      { rows = B },
      { rows = hem(gap(B, 3)), dy = -1 },
      { rows = gap(B, 3), dy = -1 },
      { rows = hem(B) },
      { rows = glow(halo(sing(gap(gap(B, 3), 3)))) },
      { rows = glow(halo(sing(gap(gap(gap(B, 3), 3), 3)))) },
      { rows = glow(halo(sing(gap(B, 3)))), ov = { { -1, 0, "!" }, { 12, 0, "!" } } },
      { rows = sing(B) },
    }
  end,
}

-- Annegato (diver): ondeggia come sott'acqua facendo bolle, sprofonda e riemerge.
SHAPES.annegato = {
  main = "G", dark = "g",
  base = {
    "...ggggggg...",
    "..gGG**GGGg..",
    ".gGG*GGGGGGg.",
    ".gGwwGGGwwGg.",
    ".gGweGGGewGg.",
    ".gGGGGGGGGGg.",
    "..gGGgggGGg..",
    "..ggGGGGGgg..",
    ".gGGGGGGGGGg.",
    "gG%GGGGGGG%Gg",
    "gG%GwGGGwG%Gg",
    ".g%GGGGGGG%g.",
    ".g.gG%G%Gg.g.",
    ".g..g.g.g..g.",
  },
  acc = {
    navata = { { 3, 1, "2" }, { 4, 1, "2" }, { 2, 2, "2" }, { 2, 3, "3" }, { 1, 4, "2" }, { 1, 5, "3" }, { 9, 9, "1" } },
  },
  frames = function(B)
    local glow = function(R) return sub(R, "e", "!") end
    local drip = function(R) return set(R, #R, "..g.g...g.g..") end
    local blink = function(R) return sub(sub(R, "w", "G", 4, 5), "e", "g", 4, 5) end
    local ripple = { { -1, 13, "~" }, { -2, 13, "~" }, { 13, 13, "~" }, { 14, 13, "~" } }
    return {
      { rows = B, ov = { { 10, -1, "o" } } },
      { rows = drip(shift(B, 1, 6, 1)), ov = { { 10, -2, "o" } } },
      { rows = shift(B, 8, 12, 1), ov = { { 11, -3, "o" } } },
      { rows = blink(shift(B, 1, 6, -1)) },
      { rows = shift(B, 1, 6, 1) },
      { rows = drip(shift(B, 8, 12, 1)) },
      { rows = shift(B, 1, 6, -1) },
      { rows = drip(shift(B, 8, 12, -1)) },
      { rows = glow(drop(B, 13, 14)), ov = ripple },
      { rows = glow(drop(B, 12, 13, 14)), ov = ripple },
      { rows = glow(dup(B, 9)), dy = -1, ov = { { 2, 15, "~" }, { 10, 15, "~" } } },
      { rows = glow(dup(B, 6, 9)), dy = -2 },
    }
  end,
}

-- Mantice a soffietto (mantice, fagotto, archivista, campanaro): spawner, pompa aria.
SHAPES.mantice = {
  main = "a", dark = "d",
  base = {
    "....ddddd....",
    "...da**aad...",
    "..daa*aaaad..",
    ".daaaaaaaaad.",
    ".dawwaaawwad.",
    ".daweaaaewad.",
    ".daaaadaaaad.",
    "dkkkkkkkkkkkd",
    "da%aaaaaaa%ad",
    "dkkkkkkkkkkkd",
    "da%aaaaaaa%ad",
    "dkkkkkkkkkkkd",
    ".daaaaaaaaad.",
    "..ddddddddd..",
    "..d.d...d.d..",
  },
  acc = {
    navata = { { 5, 1, "2" }, { 6, 1, "2" }, { 4, 2, "2" }, { 4, 3, "3" }, { 3, 4, "2" }, { 10, 13, "1" } },
    canneto = { { 3, 9, "2" }, { 9, 9, "2" }, { 3, 11, "1" }, { 9, 11, "2" }, { 7, 1, "2" }, { 8, 1, "2" }, { 9, 1, "3" } },
    biblioteca = cat(frameRect(2, 4, 5, 7, "3", {}), frameRect(7, 4, 10, 7, "3", {}), { { 6, 5, "3" } }),
    campanile = { { 5, 1, "2" }, { 6, 1, "1" }, { 7, 1, "2" }, { 4, 2, "2" }, { 8, 2, "3" }, { 6, 2, "3" } },
  },
  frames = function(B)
    local glow = function(R) return sub(R, "e", "!") end
    local step = function(R) return set(R, #R, ".d..d...d..d.") end
    local blink = function(R) return sub(sub(R, "w", "a", 5, 6), "e", "d", 5, 6) end
    local puff = { { 6, -1, "~" }, { 7, -2, "~" }, { 6, -3, "~" } }
    return {
      { rows = B },
      { rows = drop(B, 9) },
      { rows = drop(B, 9, 11), ov = puff },
      { rows = blink(drop(B, 9)) },
      { rows = B },
      { rows = step(drop(B, 9)), dy = -1 },
      { rows = B },
      { rows = step(drop(B, 11)), dy = -1 },
      { rows = glow(dup(B, 9, 11)) },
      { rows = glow(dup(B, 9, 9, 11)) },
      { rows = glow(drop(B, 7, 9, 11)), ov = { { 5, -1, "~" }, { 6, -2, "~" }, { 7, -2, "~" }, { 8, -1, "~" }, { 6, -4, "~" } } },
      { rows = drop(B, 9), ov = puff },
    }
  end,
}

-- Onda strisciante (risacca, trombone, segnalibro, anguilla, pendolo, corda): rusher, si arriccia e scatta.
SHAPES.risacca = {
  main = "C", dark = "c",
  base = {
    "......cccc......",
    "....ccC**Ccc....",
    "..ccCC*CCCCCcc..",
    ".cCCCwwCCCwwCCc.",
    "cCCCCweCCCewCCCc",
    "cC%CCCCCCCCCC%Cc",
    ".cC%CCCccCCC%Cc.",
    "..cCwwCCCCwwCc..",
    "..cwwwwccwwwwc..",
    "...cw..cc..wc...",
  },
  acc = {
    navata = { { 7, 1, "2" }, { 8, 1, "2" }, { 6, 2, "3" }, { 5, 3, "2" }, { 12, 6, "1" } },
    canneto = { { 5, 1, "3" }, { 6, 1, "2" }, { 7, 1, "1" }, { 8, 1, "2" }, { 9, 1, "2" }, { 10, 1, "3" } },
    biblioteca = { { 10, 1, "3" }, { 11, 2, "3" }, { 12, 3, "3" }, { 13, 4, "3" }, { 11, 1, "1" } },
    campanile = { { 7, 9, "2" }, { 8, 9, "2" }, { 7, 10, "1" }, { 8, 10, "3" } },
  },
  frames = function(B)
    local glow = function(R) return sub(R, "e", "!") end
    local foam = function(R) return set(R, #R, "..cw...cc...wc..") end
    local blink = function(R) return sub(sub(R, "w", "C", 4, 5), "e", "c", 4, 5) end
    return {
      { rows = B },
      { rows = foam(shift(B, 1, 2, 1)) },
      { rows = shift(B, 1, 3, 1) },
      { rows = blink(foam(B)) },
      { rows = shift(B, 1, 2, 1) },
      { rows = foam(shift(shift(B, 1, 3, 1), 1, 1, 1)), dy = -1 },
      { rows = shift(B, 1, 2, -1) },
      { rows = foam(B) },
      { rows = glow(shift(drop(B, 6), 1, 3, -1)) },
      { rows = glow(shift(shift(drop(B, 6), 1, 3, -1), 1, 1, -1)) },
      { rows = glow(shift(dup(B, 6), 1, 5, 2)), ov = { { -2, 6, "~" }, { -3, 5, "~" }, { -2, 9, "~" } } },
      { rows = glow(shift(B, 1, 3, 1)), ov = { { -4, 5, "~" }, { -3, 8, "~" } } },
    }
  end,
}

-- ─── Disegno ────────────────────────────────────────────────────────────

local function hex(s)
  local n = tonumber(s:sub(2, 7), 16)
  local a = #s >= 9 and tonumber(s:sub(8, 9), 16) or 255
  return Color { r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255, a = a }
end

local function mix(a, b, k)
  return Color { r = a.red + (b.red - a.red) * k, g = a.green + (b.green - a.green) * k, b = a.blue + (b.blue - a.blue) * k, a = 255 }
end

-- Base del nemico: la sagoma con l'accessorio del suo bioma, allargata dei margini.
local function baseRows(name, shape, biome)
  local rows = {}
  for i, r in ipairs(shape.base) do
    if #r ~= #shape.base[1] then error(string.format("%s riga %d: larga %d invece di %d", name, i, #r, #shape.base[1])) end
    rows[i] = r
  end
  for _, p in ipairs((shape.acc or {})[biome] or {}) do
    local x, y, ch = p[1], p[2], p[3]
    local r = rows[y]
    if r and x >= 0 and x < #r then rows[y] = r:sub(1, x) .. ch .. r:sub(x + 2) end
  end
  for i, r in ipairs(rows) do rows[i] = padRow(r) end
  return rows
end

local function render(name, shape, def, biome)
  local h0, w0 = #shape.base, #shape.base[1]
  local FW, FH = w0 + 2 * PAD + 2, h0 + TOP + 2
  local B = baseRows(name, shape, biome)
  local pal = {}
  for ch, col in pairs(def.palette) do pal[ch] = hex(col) end
  local main = pal[shape.main] or hex("#ff00ff")
  local dark = pal[shape.dark] or hex(def.outline)
  pal["*"] = mix(main, hex("#ffffff"), 0.4)
  pal["%"] = mix(main, dark, 0.45)
  pal["w"] = pal["w"] or hex("#f4f0ff")
  if pal["s"] and not pal["S"] then pal["S"] = mix(pal["s"], hex("#ffffff"), 0.5) end   -- punta delle antenne
  pal["!"] = hex("#fff3b0")
  pal["o"] = hex("#cfefff")
  local bc = BIOME_COLORS[biome] or BIOME_COLORS.navata
  pal["1"], pal["2"], pal["3"] = hex(bc[1]), hex(bc[2]), hex(bc[3])
  local trail = hex("#ffffff70")
  local outline = hex(def.outline)
  local imgs = {}
  for i, f in ipairs(shape.frames(B)) do
    local rows, dy = f.rows, f.dy or 0
    local grid = {}
    local y0 = FH - 1 - #rows + dy        -- ultima riga della sagoma sulla penultima del fotogramma
    for r, row in ipairs(rows) do
      for c = 1, #row do
        local ch = row:sub(c, c)
        local gx, gy = c, y0 + r - 1        -- colonna 0 del fotogramma riservata al contorno
        if ch ~= "." and gy >= 1 and gy < FH - 1 and gx < FW - 1 then grid[gy * FW + gx] = ch end
      end
    end
    -- Gli effetti si agganciano all'origine della sagoma originale (in basso).
    local oy = FH - 1 - h0 + dy
    for _, p in ipairs(f.ov or {}) do
      local gx, gy = p[1] + PAD + 1, p[2] + oy
      if gx >= 0 and gx < FW and gy >= 0 and gy < FH then grid[gy * FW + gx] = grid[gy * FW + gx] or p[3] end
    end
    local img = Image(FW, FH, ColorMode.RGB)
    local solid = function(x, y)
      local ch = grid[y * FW + x]
      return ch ~= nil and ch ~= "~" and ch ~= "o"
    end
    for y = 0, FH - 1 do
      for x = 0, FW - 1 do
        local ch = grid[y * FW + x]
        if ch == "~" then img:drawPixel(x, y, trail)
        elseif ch then img:drawPixel(x, y, pal[ch] or hex("#ff00ff"))
        elseif x > 0 and x < FW - 1 and (solid(x - 1, y) or solid(x + 1, y) or solid(x, y - 1) or solid(x, y + 1)) then
          img:drawPixel(x, y, outline)
        end
      end
    end
    imgs[i] = img
  end
  return imgs, FW, FH
end

-- ─── Uscita ─────────────────────────────────────────────────────────────

local function readJson(path)
  local fh = io.open(path, "r")
  local v = json.decode(fh:read("a"))
  fh:close()
  return v
end

local defs = readJson(ROOT .. "art/aseprite/enemy_defs.json")

-- Bioma di ogni nemico: il primo dei quattro biomi che lo schiera (il Silenzio riusa nemici degli altri).
local BIOME = {}
local biomes = readJson(ROOT .. "godot/data/json/biomes.json")
biomes = biomes.BIOMES or biomes
-- (json.decode di Aseprite dà oggetti non-table: niente controlli su type, si leggono i campi.)
for i = 1, #biomes do
  local b = biomes[i]
  if b.id and b.enemies and BIOME_COLORS[b.id] then
    for k = 1, #b.enemies do BIOME[b.enemies[k]] = BIOME[b.enemies[k]] or b.id end
  end
end

-- Ogni nemico va alla sagoma con le stesse righe originali.
local function key(rows) return table.concat(rows, "|") end
local SIG = {}
for name in pairs(SHAPES) do
  if defs[name] then SIG[key(defs[name].rows)] = name end
end

local sizes, missing, done = {}, {}, 0
local ids = {}
for id in pairs(defs) do ids[#ids + 1] = id end
table.sort(ids)
for _, id in ipairs(ids) do
  local def = defs[id]
  local sname = SIG[key(def.rows)]
  if not sname then
    missing[#missing + 1] = id
  else
    local imgs, FW, FH = render(sname, SHAPES[sname], def, BIOME[id] or "navata")
    local spr = Sprite(FW, FH, ColorMode.RGB)
    local strip = Image(FW * #imgs, FH, ColorMode.RGB)
    app.transaction(function()
      for i, img in ipairs(imgs) do
        if i > 1 then spr:newEmptyFrame() end
        spr:newCel(spr.layers[1], spr.frames[i], img, Point(0, 0))
        spr.frames[i].duration = SCHEDULE[i].ms / 1000
        strip:drawImage(img, Point((i - 1) * FW, 0))
      end
      spr.layers[1].name = id
      local first = 1
      for i = 2, #SCHEDULE + 1 do
        if i > #SCHEDULE or SCHEDULE[i].tag ~= SCHEDULE[first].tag then
          spr:newTag(first, i - 1).name = SCHEDULE[first].tag
          first = i
        end
      end
    end)
    spr:saveAs(ROOT .. "art/aseprite/enemies/" .. id .. ".aseprite")
    strip:saveAs(ROOT .. "godot/assets/anim/enemy_" .. id .. ".png")
    spr:close()
    sizes[#sizes + 1] = string.format('"%s":[%d,%d]', id, FW, FH)
    done = done + 1
  end
end

local tags, first = {}, 1
for i = 2, #SCHEDULE + 1 do
  if i > #SCHEDULE or SCHEDULE[i].tag ~= SCHEDULE[first].tag then
    local ms = {}
    for k = first, i - 1 do ms[#ms + 1] = tostring(SCHEDULE[k].ms) end
    tags[#tags + 1] = string.format('"%s":{"from":%d,"ms":[%s]}', SCHEDULE[first].tag, first - 1, table.concat(ms, ","))
    first = i
  end
end
local out = io.open(ROOT .. "godot/assets/anim/enemies.json", "w")
out:write(string.format('{"tags":{%s},"size":{%s}}\n', table.concat(tags, ","), table.concat(sizes, ",")))
out:close()

local nb = 0
for _ in pairs(BIOME) do nb = nb + 1 end
return string.format("%d nemici animati (%d con bioma); senza sagoma: %s", done, nb, table.concat(missing, ","))
