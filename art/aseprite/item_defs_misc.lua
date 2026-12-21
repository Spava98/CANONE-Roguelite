-- Partiture (il segno musicale su un rotolino di carta, così si riconoscono come famiglia) e le icone delle
-- categorie: il dono (pacco tinto dal Timbro in items.lua), la reliquia, la Partitura, le Note e la cura.
local D = {}

-- Rotolino: carta (A), rulli di legno (B); il segno (8×8) usa C/D e i fissi, '.' resta carta.
local function scroll(k, pal, sym)
  local rows = {
    ".eeeeeeeeeeee.",
    "efhhhhhhhhhhge",
    ".eeeeeeeeeeee.",
  }
  for i = 1, 8 do
    local s = sym[i]:gsub("%.", "c")
    rows[#rows + 1] = ".bd" .. s .. "cb."
  end
  rows[#rows + 1] = ".eeeeeeeeeeee."
  rows[#rows + 1] = "efhhhhhhhhhhge"
  rows[#rows + 1] = ".eeeeeeeeeeee."
  pal.A, pal.B = "paper", "wood"
  D["partitura:" .. k] = { pal = pal, rows = rows }
end

-- Crescendo: la forcella che si apre.
scroll("crescendo", { C = "fire" }, {
  "......jk",
  "....jk..",
  "..jk....",
  "jk......",
  "jk......",
  "..jk....",
  "....jk..",
  "......jk",
})

-- Unisono: due note sovrapposte che diventano una sola.
scroll("unisono", { C = "gold", D = "ink" }, {
  "....k.n.",
  "....k.n.",
  "....k.n.",
  "....k.n.",
  "..jkkmn.",
  ".jklkn..",
  ".jkkj...",
  "..jj....",
})

-- Fermata: l'arco col punto.
scroll("fermata", { C = "navy" }, {
  "........",
  "..kkkk..",
  ".k....k.",
  "k......k",
  "k..jj..k",
  "...jj...",
  "........",
  "........",
})

-- Fortissimo: il colpo al centro e l'onda d'urto che si allarga.
scroll("fortissimo", { C = "red", D = "fire" }, {
  "..kkkk..",
  ".k....k.",
  "k..nn..k",
  "k.nopn.k",
  "k.nppn.k",
  "k..nn..k",
  ".k....k.",
  "..kkkk..",
})

-- Coda: il segno della coda, il cerchio con la croce.
scroll("coda", { C = "green" }, {
  "...j....",
  ".kkjkk..",
  "k..j..k.",
  "jjjjjjjj",
  "k..j..k.",
  ".kkjkk..",
  "...j....",
  "...j....",
})

-- Tremolo: la nota col gambo tagliato dalle tre barrette.
scroll("tremolo", { C = "pink", D = "ink" }, {
  "......m.",
  "....jkm.",
  "..jk..m.",
  "....jkm.",
  "..jk..m.",
  "....jkm.",
  "..jk.nm.",
  ".....mm.",
})

-- Respiro: la virgola del respiro e il cuoricino della vita che torna.
scroll("respiro", { C = "green", D = "red" }, {
  "..jjj...",
  ".jkkkj..",
  ".jkkkj..",
  "..jjkj..",
  "....j.no",
  "...j.nop",
  "..j...no",
  ".......n",
})

-- Pausa: la pausa di minima sul rigo, dentro lo scudo.
scroll("pausa", { C = "lilac", D = "ink" }, {
  ".kkkkkk.",
  "k......k",
  "k.mmmm.k",
  "nnnnnnnn",
  "k......k",
  ".k....k.",
  "..k..k..",
  "...kk...",
})

-- Categorie.

-- Dono: il pacco con il nastro e il fiocco (A viene tinto col colore del Timbro).
D["cat:dono:"] = { pal = { A = "#ffcf5c", B = "#fff4d0" }, rows = {
  "...ff...ff....",
  "..fhgf.fhgf...",
  "...fggfggf....",
  "bbbbbbfbbbbbb.",
  "bdddddgddddcb.",
  "bdcccchcccccb.",
  "bbbbbbfbbbbbb.",
  ".bdcccgccccb..",
  ".bdccchccccb..",
  ".bdcccgccccb..",
  ".bdccchccccb..",
  ".bccccgccccb..",
  ".bbbbbbbbbbb..",
} }

-- Reliquia: il reliquiario d'oro con la finestrella di cristallo e la croce in cima.
D["cat:reliquia:"] = { pal = { A = "gold", B = "crystal", C = "red" }, rows = {
  "......d.......",
  ".....dcd......",
  "......c.......",
  "....bbbbb.....",
  "...bdccccb....",
  "..bdccccccb...",
  ".bbbbbbbbbbb..",
  ".bdfhhhhgfcb..",
  ".bdfhwgggfcb..",
  ".bdfggjgffcb..",
  ".bdfffffffcb..",
  ".bbbbbbbbbbb..",
  "..b.......b...",
} }

-- Partitura: il rotolo chiuso col nastro.
D["cat:partitura:"] = { pal = { A = "paper", B = "wood", C = "lightning" }, rows = {
  "..............",
  ".ef........fe.",
  "ehgbbbbbbbbhge",
  "egbdddkdddbcge",
  "efbcccjcccbcfe",
  "egbcccjcccbcge",
  "efbccjjjccbcfe",
  "egbcccjcccbcge",
  "ehgbbbbbbbbhge",
  ".ef........fe.",
} }

-- Note: la croma d'oro che brilla.
D["cat:note:"] = { pal = { A = "gold" }, rows = {
  "......dcc.....",
  "......dccc....",
  "......d..cc...",
  "......d...c...",
  "......c...c..y",
  "......c......y",
  "......c....yyy",
  "....bcc......y",
  "...bdccc......",
  "..bdcwcc......",
  "..bdcccb......",
  "...bbbb.......",
} }

-- Cura: il cuore rosso col riflesso.
D["cat:cura:"] = { pal = { A = "red" }, rows = {
  "..bbb...bbb...",
  ".bdddb.bdccb..",
  "bdwddcbdccccb.",
  "bdddccccccccb.",
  "bdccccccccccb.",
  ".bccccccccab..",
  "..bccccccab...",
  "...bccccab....",
  "....bccab.....",
  ".....bab......",
  "......b.......",
} }

return D
