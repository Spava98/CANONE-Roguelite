-- Dissonanze (contorno viola) e reliquie di fusione (contorno bianco): prima non avevano un disegno.
local D = {}
local function def(k, pal, rows) D["relic:" .. k] = { pal = pal, rows = rows } end

-- Monodia: una sola nota rossa, grande; le altre voci sbiadite e sbarrate.
def("monodia", { A = "red", B = "silver", C = "flesh" }, {
  "....abbbba....",
  "....bckkcb....",
  "....bjkkjb....",
  ".ff.bkxxkb.ff.",
  "fgg.bckkcb.ggf",
  "fef.abccba.fef",
  "ggg.bccccb.ggg",
  "...bccdcccb...",
  "..abbbbbbbba..",
})

-- Fortissimo: la ƒƒ della dinamica, rossa e pesante.
def("fortissimo", { A = "red" }, {
  "....bcd....bcd",
  "...bc..d..bc..",
  "...cd....cd...",
  "..bcd...bcd...",
  ".bcdcc.bcdcc..",
  "..cd....cd....",
  "..cd....cd....",
  ".bcd...bcd....",
  ".cd....cd.....",
  "bcd...bcd.....",
  "cd....cd......",
  "b....b........",
})

-- Pianissimo: la pp della dinamica, sottile e azzurra.
def("pianissimo", { A = "ice" }, {
  "..............",
  ".bcc.....bcc..",
  ".c..c....c..c.",
  ".c..c....c..c.",
  "bccb....bccb..",
  "b.......b.....",
  "b.......b.....",
  "..........y...",
  ".........yyy..",
  "..........y...",
})

-- Accelerando: il cronometro che corre, con le righe della velocità.
def("accelerando", { A = "silver", C = "red" }, {
  "........bb....",
  ".......bdcb...",
  "......bbbbbb..",
  "....bbcddddcbb",
  "aa.bdcccjccccb",
  "...bdcccjccccb",
  "aaabdcccjjjjcb",
  "...bdccccccccb",
  "aa.bdcccccccab",
  "....bbcccccbb.",
  "......bbbbb...",
})

-- Rubato: la clessidra rovesciata, il tempo rubato che le scivola via dalla crepa.
def("rubato", { A = "oak", B = "sap", C = "glass" }, {
  "bbbbbbbbbbbb..",
  ".kjjjjjjjjk...",
  "..kgggggjk....",
  "...kgggjk.....",
  "....kgjkf.....",
  "....kfjk.f....",
  "...kjjfjk..f..",
  "..kjjjfgjk....",
  ".kjjjgggfjk...",
  "bbbbbbbbbbbb..",
})

-- Tritono: la nota col cornetti rossi del diavolo in musica.
def("tritono", { A = "blood", B = "shadow" }, {
  "..c........c..",
  "..dc......cd..",
  "...dc....cd...",
  "....dbbbbc....",
  "...bcdccccb...",
  "..bcdccccccb..",
  "..bcdycccycb..",
  "..bcdccccccb..",
  "...bccccccb...",
  "....bbbbbbf...",
  "..........f...",
  "..........f...",
  "..........f...",
  "..........ee..",
})

-- Stonatura: il diapason piegato e il suono che esce storto, a zig zag.
def("stonatura", { A = "iron", C = "pink" }, {
  "..bc.....bc...",
  "..bd.....bd...",
  "...bd...bd.k..",
  "...bd...bd..k.",
  "....bd.bd..k..",
  "....bdbd....k.",
  ".....bcb...k..",
  "......cb......",
  ".......cb.....",
  "......cb......",
  ".....bccb.....",
  ".....baab.....",
})

-- Respiro corto: il segno del respiro spezzato e gli sbuffi che finiscono subito.
def("respiro_corto", { A = "lilac", B = "smoke" }, {
  "..........g...",
  "....bbbb...g..",
  "...bcddcb.g...",
  "...bdcccb.....",
  "...bdcycb..g..",
  "....bcycb...g.",
  ".....y.cb..g..",
  "......bcb.....",
  ".....bcb......",
  "....bcb.......",
  "...bb.........",
})

-- Pedale inceppato: il pedale d'ottone legato con la catena e il lucchetto.
def("pedale_inceppato", { A = "brass", B = "iron", C = "darkwood" }, {
  "..........gfg.",
  ".........f...f",
  ".........f...f",
  ".iiiiiii.fhhgf",
  ".jkkkkkj.fgxgf",
  ".jkgffgj.fhggf",
  ".jgfggfg.ffff.",
  ".jfkkkkfdcb...",
  ".iiiiiifdcccb.",
  "......gf.abbba",
})

-- Eco tardiva: la lumaca che si porta una nota sul guscio, che arriva sempre dopo.
def("eco_tardiva", { A = "teal", B = "lilac", C = "gold" }, {
  "..b...b.......",
  "..b...b..j....",
  "..bcb.b..jk...",
  "...ccbb..j....",
  "...dcbb.jj....",
  "...dcc.bbbbb..",
  "..bdcc.fgggfb.",
  "..bdcc.fgffgf.",
  "..bdccbfgfggf.",
  ".bdccccbfggfb.",
  "bdccccccbbbcb.",
  ".bbbbbbbbbbb..",
})

-- Cassa vuota: lo scrigno aperto e vuoto, con la ragnatela dentro.
def("cassa_vuota", { A = "wood", B = "iron", C = "silver" }, {
  "..bbbbbbbbbb..",
  ".bcdddddddccb.",
  ".bfffffffffb..",
  "..bxxxxxxxxb..",
  ".bfxkxxxkxfb..",
  ".bdxxkxkxxcb..",
  ".bdxkxkxkxcb..",
  ".bdxxxkxxxcb..",
  ".bfffffffffb..",
  ".bdccccccccb..",
  ".bfffffffffb..",
  "..aaaaaaaaa...",
})

-- Spartito strappato: lo spartito strappato in due metà che si allontanano.
def("spartito_strappato", { A = "paper", C = "ink" }, {
  ".bbbbb..bbbbb.",
  ".bdddb..cdddb.",
  ".bdjj.b..jjcb.",
  ".bdcc.b..cccb.",
  ".bdjjb..bjjcb.",
  ".bdccb..bcccb.",
  ".bdjjjb..jjcb.",
  ".bdccc.b.cccb.",
  ".bdjjjb..jjcb.",
  ".bbbbb..bbbbb.",
})

-- Accendino voltaico: l'accendino di metallo con la fiamma e la saetta della pila.
def("accendino_voltaico", { A = "steel", B = "fire", C = "lightning" }, {
  ".....h...l....",
  "....hgh.lk....",
  "....hgf..lk...",
  ".....f..lk....",
  "...bbbbbb.....",
  "...bdxdxb.....",
  "..bbbbbbbb....",
  "..bdcccccb....",
  "..bdcckccb....",
  "..bdckkkcb....",
  "..bdcckccb....",
  "..bccccccb....",
  "...bbbbbb.....",
})

-- Coro pieno: quattro voci che cantano insieme, a bocca aperta, con le note sopra.
def("coro_pieno", { A = "flesh", B = "purple", C = "gold" }, {
  "..k....k...k..",
  ".jk...jk..jk..",
  ".bb..bb..bb...",
  "bcdbbcdbbcdb..",
  "bxcbbxcbbxcb..",
  "bccbbccbbccb..",
  "bxcbbxcbbxcb..",
  ".bb..bb..bb...",
  "fgfffgfffgff..",
  "fhgghggghgggf.",
  "fgggfgggfgggf.",
  ".eeeeeeeeeee..",
})

-- Organo a canne: l'organetto portativo, canne d'argento sulla cassa di legno con la tastiera.
def("organo_a_canne", { A = "silver", B = "wood" }, {
  "...........d..",
  ".........d.dc.",
  ".......d.dcdc.",
  ".....d.dcdcdc.",
  "...d.dcdcdcdc.",
  ".d.dcdcdcdcdc.",
  ".dcdcdcdcdcdc.",
  ".dxdxdxdxdxdx.",
  "eeeeeeeeeeeee.",
  "efhggggggggge.",
  "ewxwxwwxwxwwe.",
  "eeeeeeeeeeeee.",
})

-- Colofonia d'oro: il panetto di colofonia d'oro, venato di pece nera, nella scatola preziosa.
def("colofonia_d_oro", { A = "gold", B = "shadow", D = "red" }, {
  ".y..bbbbbb....",
  "yyybccccccbb..",
  ".ybccddfccccb.",
  "..bcddyfffccb.",
  ".bcddccfccccab",
  ".bccdccccfccab",
  "..bbcccccccb..",
  "mmbbbbbbbbbbmm",
  "mnoooooooooonm",
  "mnnnnnnnnnnnnm",
  ".mmmmmmmmmmmm.",
})

-- Moto perpetuo: la ruota dentata d'ottone con la freccia che gira senza fine.
def("moto_perpetuo", { A = "wood", C = "teal", D = "brass" }, {
  "...jjjjjjjk...",
  "..jkkkkkkkkk..",
  "..j...bb..kk..",
  ".....bcnb.....",
  ".....bcnb.....",
  "....bcppcb....",
  "....bccncb....",
  "....bccncb....",
  "...bcccncdb...",
  "...bccccccb...",
  "..abbbbbbbba..",
  "..kk..........",
  "..kkkkkkkkkj..",
  "...kjjjjjjj...",
})

-- Acquasanta: la pila dell'acquasanta di pietra a conchiglia, con l'acqua che brilla.
def("acquasanta", { A = "stone", B = "water", C = "holy" }, {
  "......k.......",
  ".....klk......",
  "......k.......",
  "..............",
  ".bbbbbbbbbbbb.",
  "bdfhhggggggfcb",
  "bdcfgggggffccb",
  ".bdcdcdcdcccb.",
  "..bcdcdcdccb..",
  "...bcdcdccb...",
  ".....bccb.....",
  ".....bccb.....",
  "....bbbbbb....",
})

-- Dies irae: il teschio con la corona di fuoco.
def("dies_irae", { A = "bone", B = "fire" }, {
  ".f..f.h.f..f..",
  ".gf.fhgfh.fg..",
  ".fgfgghggfgf..",
  "..fggfgfggf...",
  "...bbbbbbb....",
  "..bcdddddcb...",
  ".bcdcccccccb..",
  ".bdxxxcxxxcb..",
  ".bdxxxcxxxcb..",
  ".bcccxcxcccb..",
  "..bcccccccb...",
  "..bcxcxcxcb...",
  "...bbbbbbb....",
})

-- Cristallo di sangue: la scheggia di cristallo rosso che pulsa.
def("cristallo_di_sangue", { A = "blood", B = "rose" }, {
  "......h.......",
  ".....hcb......",
  ".....dcb...h..",
  "....hdcbb..g..",
  "....dccbb.....",
  "...hdcccbb....",
  "...dcdccbb....",
  "..hdcdcccbb...",
  "..dccdccbbb...",
  "...dcdcbbb....",
  "....dccbb.....",
  ".....dbb......",
  "......b.......",
})

return D
