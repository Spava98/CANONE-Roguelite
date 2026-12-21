-- Reliquie uniche dei boss (contorno rosa) e icone delle Forme dei Timbri (cat:forma:<timbro>), per il menu Oggetti.
local D = {}
local function def(k, pal, rows) D["relic:" .. k] = { pal = pal, rows = rows } end
local function forma(k, pal, rows) D["cat:forma:" .. k] = { pal = pal, rows = rows } end

-- Lacrima d'organo: una goccia con dentro tre canne.
def("lacrima_d_organo", { A = "water", B = "silver" }, {
  "......dd......",
  "......cd......",
  ".....bccd.....",
  ".....bccd.....",
  "....bccccd....",
  "...bcchcccd...",
  "...bcchchcd...",
  "..bcchghghcd..",
  "..bcchghghcd..",
  "..bccgfgfgcc..",
  "...bcgfgfgc...",
  "....bbccbb....",
})

-- Cuore di bronzo: cuore di metallo con la crepa di luce.
def("cuore_di_bronzo", { A = "bronze", B = "fire" }, {
  "..bbb....bbb..",
  ".bcddb..bcccb.",
  "bcddccbbccccbb",
  "bcdcccchgcccbb",
  "bccccchgccccbb",
  "bcccccghcccbba",
  ".bccccchgcbba.",
  "..bccchgcbba..",
  "...bcccgbba...",
  "....bccbba....",
  ".....bbba.....",
  "......ba......",
})

-- Ancia d'oro: la linguetta dorata legata con il filo.
def("ancia_d_oro", { A = "gold", B = "red" }, {
  ".....dddd.....",
  "....dccccd....",
  "....dccccb....",
  "....dccccb....",
  "....dcdccb....",
  "....dcdccb....",
  "....dcdccb....",
  "...eggggfe....",
  "...effffee....",
  "...eggggfe....",
  "....bccca.....",
  "....bccca.....",
  "....bbbba.....",
})

-- Voce rubata: una bocca chiusa in un'ampolla.
def("voce_rubata", { A = "glass", B = "cork", C = "rose" }, {
  ".....fggf.....",
  ".....effe.....",
  ".....cddc.....",
  ".....c..c.....",
  "....cd..bc....",
  "...cd....bc...",
  "..cd.kk.kkbc..",
  "..c.kjjkjjkc..",
  "..c.xxxxxxxc..",
  "..c.jkkkkkjc..",
  "..bc.jjjjjcb..",
  "...bccccccb...",
})

-- Indice proibito: libro nero con l'occhio e il lucchetto.
def("indice_proibito", { A = "ash", B = "gold", C = "red" }, {
  ".bbbbbbbbbbb..",
  "bccccccccccbw.",
  "bcgccccccgcbw.",
  "bcccckkkcccbw.",
  "bccckwwwkccbw.",
  "bcckwwxwwkcbw.",
  "bccckwwwkccbgg",
  "bcccckkkcccbhg",
  "bccccccccccbgg",
  "bcgccccccgcbw.",
  "bccccccccccbw.",
  "abbbbbbbbbbaw.",
})

-- Battaglio: il pendolo di ferro della campana.
def("battaglio", { A = "steel", B = "leather" }, {
  "...fggf.......",
  "...f..g.......",
  "...fggf.......",
  "....bcd.......",
  "....bcd.......",
  ".....bcd......",
  ".....bcd......",
  "......bcd.....",
  ".....bcccdd...",
  "....bccccddd..",
  "....bcccccdd..",
  "....abccccdb..",
  ".....abbbbb...",
  ".......ab.....",
})

-- Metronomo rotto: la cassa spaccata e l'asta piegata.
def("metronomo_rotto", { A = "wood", B = "silver", C = "red" }, {
  ".........hh...",
  "....cc..hg....",
  "...bccdhg.....",
  "...bcxhgd.....",
  "..bccgkkc.....",
  "..bcxgkkcx....",
  "..bccgxxccd...",
  ".bcccgcxccd...",
  ".bccxgccxcc...",
  ".bccccccccxd..",
  "abbbbbbb.bbbb.",
  "aaaaaaaa..aaa.",
})

-- Palinsesto vivo: la pergamena con vene rosse e un occhio che spunta.
def("palinsesto_vivo", { A = "oldpaper", B = "blood", C = "poison" }, {
  ".bbbbbbbbbbb..",
  "bdddddddddddb.",
  ".bcccgcccccb..",
  "..cddgdddgc...",
  "..cdgddggdc...",
  "..cggwwwddc...",
  "..cdwkxkwdc...",
  "..cddwwwggc...",
  "..cgddgdddc...",
  "..cdggdgddc...",
  ".bcccccgcccb..",
  "bddddddgddddb.",
  ".bbbbbbgbbbb..",
  ".......f......",
})

-- Fanfara d'oro: la tromba di profilo, con le note che escono.
def("fanfara_d_oro", { A = "gold", B = "red" }, {
  "...........dd.",
  "..........dcc.",
  ".........dccb.",
  "..d.d.d.dcccb.",
  "..c.c.c.dcccb.",
  "ddddddddccccb.",
  "bccccccccccca.",
  "..b.b.b.bcccb.",
  ".bcccccbbbccb.",
  "..bbbbb.ffbcb.",
  "...fgf...fbbb.",
  "...fgf.....aa.",
  "....f.........",
})

-- Ultimo respiro: la candela spenta col filo di fumo.
def("ultimo_respiro", { A = "wax", B = "smoke", C = "ember", D = "gold" }, {
  "........gh....",
  ".......gh.....",
  "......gh......",
  "......hg......",
  ".......hg.....",
  "......gh......",
  "......kl......",
  ".....bjkd.....",
  "....bccccd....",
  "....bccdcd....",
  "....bccccd....",
  "....bcccdd....",
  "..mnoooooonm..",
  "...mmnnnnmm...",
})

-- Fanfara (Ottoni): due trombe incrociate.
forma("ottoni", { A = "brass", B = "fire" }, {
  "dd..........dd",
  "dcd........dcd",
  ".dccd....dccb.",
  "..bccd..dccb..",
  "...bccddccb...",
  "....bccccb....",
  ".....dccb.....",
  "....dccccb....",
  "...dcb..bcb...",
  "..dcb....bcb..",
  ".bcb..hh..bcb.",
  "bcb..hggh..bcb",
  ".b...gffg...b.",
})

-- Ripieno (Organo): la fila di canne.
forma("organo", { A = "silver", B = "gold", C = "wood" }, {
  "......cd......",
  "......cd......",
  "...cd.cd.cd...",
  "...cd.cd.cd...",
  "cd.cd.cd.cd.cd",
  "cd.cd.cd.cd.cd",
  "xx.xx.xx.xx.xx",
  "cd.cd.cd.cd.cd",
  "cd.cd.cd.cd.cd",
  "bc.bc.bc.bc.bc",
  "gggggggggggggg",
  "jkkkkkkkkkkkkj",
  "ijjjjjjjjjjjji",
})

-- Primo leggio (Archi): il violino con l'archetto.
forma("archi", { A = "copper", B = "darkwood", C = "bone" }, {
  "..........ef.l",
  ".........fg.l.",
  "........fg.l..",
  ".......fg.l...",
  "...bccfg.l....",
  "..bcdcgcl.....",
  "..bcccxlcb....",
  "...bcxlccb....",
  ".bcccl.bb.....",
  "bcdcxccb......",
  "bcclxcccb.....",
  "bclcccccb.....",
  ".lbccccb......",
  "l..bbbb.......",
})

-- Selva (Legni): la corona di foglie.
forma("legni", { A = "leaf", B = "wood", C = "red" }, {
  ".....d..d.....",
  "..d.dc..cd.d..",
  ".dc.cb..bc.cd.",
  ".cb.........c.",
  "dc..........cd",
  "cbf........fbc",
  ".bf........fb.",
  "dc.f......f.cd",
  "ccb.f....f.bcc",
  ".bcd.f..f.dcb.",
  "...ccbffbcc...",
  "..bcb.kk.bcb..",
  "......jj......",
})

-- Banda (Percussioni): il tamburo con le bacchette.
forma("percussioni", { A = "red", B = "bone", C = "wood", D = "gold" }, {
  "l............l",
  ".k..........k.",
  "..k........k..",
  "...k......k...",
  "..gghhhhhhgg..",
  ".ghhhkhhkhhhg.",
  ".ngghhhhhhggn.",
  ".oongggggggoo.",
  ".cwccwccwccwc.",
  ".cbwbcwbcwbcc.",
  ".bwccbwccbwcb.",
  ".noooooooooon.",
  "...nnnnnnnn...",
})

-- Cappella (Coro): l'aureola coi raggi sopra due mani giunte.
forma("coro", { A = "holy", B = "flesh", C = "purple" }, {
  "..c...cc...c..",
  "...c..cc..c...",
  "....dddddd....",
  "...d......d...",
  "....cccccc....",
  "......hh......",
  "......hg......",
  ".....hgfg.....",
  ".....hgfg.....",
  "....hggffg....",
  "....hggffg....",
  "...jkgffgkj...",
  "..jkkkjjkkkj..",
  "..ijjjiijjji..",
})

return D
