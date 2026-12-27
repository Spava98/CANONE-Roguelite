-- Reliquie 51–100: un disegno per oggetto. Codici della palette in item_kit.lua.
local D = {}
local function def(k, pal, rows) D["relic:" .. k] = { pal = pal, rows = rows } end

-- Pendolo: il pendolo d'orologio a muro, il disco lucido e i segni dell'oscillazione a tempo.
def("pendolo", { A = "silver", B = "darkwood" }, {
  ".....eeee.....",
  "......ff......",
  "......cb......",
  "......cb......",
  ".w....cb....w.",
  "w.....cb.....w",
  "......cb......",
  ".....bddb.....",
  "....bdcccb....",
  "...bdccyccb...",
  "...bdcccccb...",
  "....bcccab....",
  ".....bbbb.....",
})

-- Specchio d'acqua: la nota d'oro sopra la pozza e il suo riflesso capovolto nell'acqua.
def("specchio_d_acqua", { A = "water", B = "gold" }, {
  "......hg......",
  "......h.g.....",
  "......g.......",
  "....ffg.......",
  "...fhgg.......",
  "...fggf.......",
  ".bbbbbbbbbbbb.",
  "bcccdwwdcccccb",
  "bccdddddcccccb",
  "bcccdddccccccb",
  ".bccccdcccccb.",
  "..bbcccdccbb..",
  "....bbbbbb....",
})

-- Fendente riflesso: la mezzaluna del fendente d'argento che rimanda indietro il proiettile.
def("fendente_riflesso", { A = "silver", C = "fire" }, {
  "....bcdd......",
  "......bcd.....",
  ".......bcd....",
  "..l.....bcd...",
  ".l......bcd...",
  "lllll...bcd...",
  ".l..jkl.bcd...",
  "..l.kll.bcd...",
  ".......bcd....",
  "......bcd.....",
  "....bcdd......",
})

-- Onda portante: l'onda che si arriccia, con la schiuma bianca sulla cresta.
def("onda_portante", { A = "water", B = "silver" }, {
  ".....bbbbb....",
  "...bbcdddcb...",
  "..bcddhhcdcb..",
  ".bcdc....bcdb.",
  ".bdc..bb..bdb.",
  "bcdc.bcdb.bc..",
  "bcd..bcdcbb...",
  "bcdb..bccb....",
  "bccdb..bb....h",
  "bcccdbb....h.h",
  "abcccdddbbbhh.",
  ".abbcccccccdb.",
  "..aaaaaaaaaaa.",
})

-- Staccato: la nota d'argento col punto rosso dello staccato sotto, e la scintilla del critico.
def("staccato", { A = "silver", B = "red" }, {
  "........d.....",
  "........d.y...",
  "........c.....",
  "........c..y..",
  "........c.....",
  "......bcc.....",
  ".....bdcc.....",
  ".....bccb.....",
  "......bb......",
  "..............",
  "......ff......",
  ".....fhgf.....",
  ".....fggf.....",
  "......ff......",
})

-- Ostinato rosso: tre note rosse uguali che crescono, una dopo l'altra.
def("ostinato_rosso", { A = "red" }, {
  "............c.",
  "............c.",
  "........c...c.",
  "........c...c.",
  "....c...c...c.",
  "....c...c..dcc",
  "....c..dcc.ccb",
  "...dc..ccb..bb",
  "..dcc...bb....",
  "..ccb.........",
  "...b..........",
})

-- Canone inverso: la nota d'oro e la sua gemella capovolta, viola.
def("canone_inverso", { A = "gold", B = "lilac" }, {
  "....d...ffg...",
  "....cd.fhgg...",
  "....c..fggf...",
  "....c...ffg...",
  "....c.....g...",
  "..bcc.....g...",
  ".bdcc.....g...",
  ".bccb....gh...",
  "..bb.....g....",
})

-- Catena di note: la nota appesa a una catena di anelli di ferro.
def("catena_di_note", { A = "gold", B = "iron" }, {
  "...........dc.",
  "...........d.c",
  "...........c..",
  "...........c..",
  ".........bcc..",
  "........bdcc..",
  "........bccb..",
  ".......ghg....",
  "......f...f...",
  "....ghgf.hg...",
  "...f..f.......",
  "..f..gh.......",
  "..gf..f.......",
  "...ghg........",
})

-- Pedale di risonanza: il pedale d'ottone che esce dal basamento di legno, e il suono che si allunga.
def("pedale_di_risonanza", { A = "brass", B = "darkwood", C = "lilac" }, {
  "........k.k.k.",
  ".......k.k.k..",
  ".eeeeeeee.....",
  ".fhgggggf.....",
  ".fgxxxxgf.....",
  ".fgggggggf....",
  ".fffffffdccb..",
  ".eeeeeeedcccbb",
  ".........abbba",
})

-- Respirazione circolare: i polmoni rosa dentro la freccia che gira in tondo.
def("respirazione_circolare", { A = "pink", C = "glass" }, {
  "....kkkkkk....",
  "..kk......kk..",
  ".k....aa...lll",
  ".k....aa....l.",
  "k...bbaabb....",
  "k..bcdaadcb...",
  "k.bcddbbddcb.k",
  "k.bcdc..cdcb.k",
  "k.bccc..cccb.k",
  "k.bccc..cccb.k",
  ".k.bbb..bbb.k.",
  ".k..........k.",
  "..kk......kk..",
  "....kkkkkk....",
})

-- Vetro di Murano: il vaso di vetro viola a spirali d'oro, col collo stretto.
def("vetro_di_murano", { A = "purple", C = "gold" }, {
  "....bbbbbb....",
  ".....bdcb.....",
  ".....bdcb.....",
  "....bdcccb....",
  "...bdjjcccb...",
  "..bdcccjjccb..",
  "..bdjjcccjjb..",
  "..bdcccjjccb..",
  "..bdjjcccjjb..",
  "...bdcccccb...",
  "....bbbbbb....",
  "...bccccccb...",
  "....aaaaaa....",
})

-- Ancora: l'ancora di ferro con la cima avvolta sul fusto.
def("ancora", { A = "iron", B = "oak" }, {
  ".....bccb.....",
  ".....b..b.....",
  ".....bccb.....",
  "......cd......",
  "...bcfcdfcb...",
  "......fd......",
  "......cf......",
  "......fd......",
  "bc....cd....cb",
  "bcc...cd...ccb",
  ".bcc..cd..ccb.",
  "..bcccccdccb..",
  "....bbbbbb....",
})

-- Nota tenuta: la nota d'oro col trattino del tenuto e la pozza di luce che resta a terra.
def("nota_tenuta", { A = "gold", B = "fire" }, {
  "........d.....",
  "........d.....",
  "........c.....",
  "........c.....",
  "......bcc.....",
  ".....bdcc.....",
  ".....bccb.....",
  "....dddddd....",
  "..............",
  "...ffgggff....",
  ".fghhhhhhhgf..",
  ".fgghhhhhggf..",
  "...ffgggff....",
})

-- Specchio rotto: lo specchio a mano di ferro con il vetro crepato e una scheggia che salta.
def("specchio_rotto", { A = "iron", B = "glass" }, {
  "...bbbbbb...h.",
  "..bhggxggb.g..",
  ".bhgxgggfgb...",
  ".bggxxgggfb...",
  ".bgxggxxffb...",
  ".bgxggggxfb...",
  ".bfgxggxffb...",
  "..bffxgffb....",
  "...bbbbbb.....",
  ".....cd.......",
  ".....cd.......",
  ".....cd.......",
  ".....ab.......",
})

-- Campanella d'argento: la campanella a mano col manico di legno, che tintinna.
def("campanella_d_argento", { A = "silver", B = "wood" }, {
  "......ff......",
  "......gf....w.",
  "......gf...w..",
  ".....effe.....",
  ".....bccb.....",
  "....bdcccb....",
  "....bdcccb....",
  "...bdcccccb...",
  "...bdcccccb...",
  "..bdcccccccb..",
  ".bbbbbbbbbbbb.",
  "......bc......",
})

-- Zampogna: la sacca di pelle di pecora coi bordoni di legno che spuntano.
def("zampogna", { A = "leather", B = "wood", C = "poison" }, {
  ".......f..f..h",
  "......g..f..g.",
  ".....f..g..f..",
  "..bbbbbbbf.g..",
  ".bcddccccb....",
  "bcdcccccccb...",
  "bdcckcccccb...",
  "bdccccckccb...",
  "bcckccccccb...",
  ".bcccccccb....",
  "..bbbbbbb.....",
  "....fg........",
  "....ee........",
})

-- Lingua di fuoco: la fiamma che si divide in tre lingue.
def("lingua_di_fuoco", { A = "fire", B = "gold" }, {
  ".....d........",
  ".....dc...d...",
  "....dcc..dc...",
  ".d..dccb.dcb..",
  ".dc.dccb.dcb..",
  ".dcbdccbbdcb..",
  "..dcdcccdccb..",
  "..dccdddccb...",
  "..bcddhddcb...",
  "...bcdhhcb....",
  "....bccbb.....",
  ".....aaa......",
})

-- Sasso di fiume: il ciottolo liscio e bagnato, coi cerchi dell'acqua attorno.
def("sasso_di_fiume", { A = "stone", B = "water" }, {
  "..............",
  "....bbbbbb....",
  "..bbcdddccbb..",
  ".bcdddhccccb..",
  ".bcddccccccab.",
  ".bccccccccaab.",
  "..bbcccccabb..",
  "f...bbbbbb...f",
  ".gf........fg.",
  "..ggffffffgg..",
  "....gggggg....",
})

-- Filo spinato: i due fili di ferro intrecciati con le punte, e una goccia di sangue.
def("filo_spinato", { A = "iron", B = "blood" }, {
  ".c..........c.",
  "..c...c....c..",
  "...dc.c.cd....",
  "....cdcdc.....",
  "c....cdc.....c",
  ".dc.cdcdc..cd.",
  "...cdc.cdcdc..",
  "..cdc...cdc...",
  ".cd.c...c.dc..",
  "cd...c.c...dc.",
  "......c...g...",
  "..........f...",
})

-- Diapason gemello: due diapason, uno d'oro e uno d'argento, e le tre note che partono.
def("diapason_gemello", { A = "gold", B = "silver" }, {
  ".....d.d.d....",
  "..............",
  ".bc..bc.fg..fg",
  ".bd..bd.fh..fh",
  ".bd..bd.fh..fh",
  ".bcd.cd.fgh.gh",
  "..bcdc...fghg.",
  "...bc.....fg..",
  "...bc.....fg..",
  "...bc.....fg..",
  "..bccb...fggf.",
  "..baab...feef.",
})

-- Arpa a pedali: l'arpetta d'oro coi tre pedali d'argento alla base (l'id viene da quando era l'Arco composito).
def("arco_composito", { A = "gold", B = "wood", C = "silver" }, {
  "..........cd..",
  ".......cddcb..",
  ".ddcccccb.cb..",
  ".gb..l.l..cb..",
  ".hg.l.l.l.cb..",
  "..hgl.l.l.cb..",
  "...hg.l.l.cb..",
  "....hgl.l.cb..",
  ".....hg.l.cb..",
  "......hgl.cb..",
  ".......hggcb..",
  "...ggggggggg..",
  "..kl.kl.kl....",
})

-- Campana maggiore: la grande campana di bronzo con la fascia d'oro e il battaglio.
def("campana_maggiore", { A = "bronze", B = "gold" }, {
  ".....bbbb.....",
  ".....bccb.....",
  "....bcdccb....",
  "...bcddcccb...",
  "...bcdccccb...",
  "...bcdccccb...",
  "..bcddcccccb..",
  "..bfhgggggfb..",
  ".bcdccccccccb.",
  ".bcdccccccccb.",
  "bcddcccccccccb",
  "bbbbbbbbbbbbbb",
  "......bb......",
  "......ab......",
})

-- Metronomo d'oro: il metronomo tutto d'oro con la cresta e l'asta scura, che luccica.
def("metronomo_d_oro", { A = "gold", B = "darkwood" }, {
  ".y....dd......",
  "yyy..dccb.....",
  ".y...dccb.....",
  ".....bxfb.....",
  "....bdxfxb....",
  "....bdfxxb....",
  "...bdcfxxcb...",
  "...bdfxxxcb...",
  "..bdcfxxxccb..",
  "..bdcccccccb..",
  ".bbbbbbbbbbbb.",
  ".bccccccccccb.",
  ".aaaaaaaaaaaa.",
})

-- Sali da bagno: il barattolo di vetro coi sali rosa e il cuoricino.
def("sale_da_bagno", { A = "glass", B = "pink", C = "red" }, {
  "...eeeeeeee...",
  "...ffffffff...",
  "....bbbbbb....",
  "..bdcccccccb..",
  "..bdghghghgb..",
  "..bdhgjkjhgb..",
  "..bdghjjjgfb..",
  "..bdhghjhgfb..",
  "..bdghghgffb..",
  "..bdfgfgfffb..",
  "...bbbbbbbb...",
})

-- Mano sinistra: la mano sinistra aperta, e i tre anelli dell'esplosione che parte dal palmo.
def("mano_sinistra", { A = "flesh", B = "red" }, {
  "....c.c.c.....",
  "....c.c.c.c...",
  "f..bcbcbcbc...",
  ".f.bcdcdcdc...",
  "..fbdcccccc.cb",
  "f..bdccccccbcb",
  ".f.bdccccccdcb",
  "..fbdcccccccb.",
  "...bdccccccb..",
  "....bdccccb...",
  "....bbbbbbb...",
})

-- Cappio di seta: il nastro di seta rossa annodato a cappio.
def("cappio_di_seta", { A = "red", B = "silk" }, {
  "....bbbbbb....",
  "...bcddddcb...",
  "..bcd....dcb..",
  "..cd......dc..",
  "..cd......dc..",
  "..bcd....dcb..",
  "...bcddddcb...",
  ".....bccb.....",
  ".....cddc.....",
  ".....bccb.....",
  "......cd......",
  ".....cd.c.....",
  "....cd...c....",
})

-- Fuga perpetua: l'otto infinito viola e le note d'oro che lo rincorrono.
def("fuga_perpetua", { A = "gold", B = "purple" }, {
  "..d......d....",
  "..cd.....cd...",
  "..c......c....",
  "bcc....bcc....",
  "bcc....bcc....",
  "..............",
  ".fff....fff...",
  "f...f..f...f..",
  "f....ff....f..",
  "f....ff....f..",
  "f...f..f...f..",
  ".fff....fff...",
})

-- Accordo perfetto: tre teste di nota impilate sullo stesso gambo, luminose.
def("accordo_perfetto", { A = "holy", B = "gold" }, {
  "....w...w.....",
  "........e.....",
  ".w......f.....",
  "........f..w..",
  "......bcf.....",
  ".....bdcf.....",
  ".....bccf.....",
  "......bcf.....",
  ".....bdcf.....",
  ".....bcc......",
  "......bcc.....",
  ".....bdcc.....",
  ".....bccb.....",
  "......bb......",
})

-- Corona: la corona d'oro con le gemme rosse.
def("corona", { A = "gold", B = "red" }, {
  ".w....w....w..",
  ".d....d....d..",
  ".dc..dhc..dc..",
  ".dcc.dcc.dcc..",
  ".dccdcccdccc..",
  ".dcccccccccb..",
  ".dgcchgcchgb..",
  ".dcccccccccb..",
  ".bbbbbbbbbbb..",
})

-- Requiem: la candela nera con la fiamma bianca e fredda, il fumo che sale.
def("requiem", { A = "shadow", B = "holy" }, {
  ".......g......",
  "......g.......",
  ".....ghh......",
  "....ghwhg.....",
  "....ghwhg.....",
  ".....fhf......",
  "......x.......",
  "....bdccb.....",
  "....bdccb.....",
  "....bdccb.....",
  "....bdccb.....",
  "...bbdccbb....",
  "..eeeeeeeee...",
  "...fffffff....",
})

-- Orchestra: il violino, la tromba d'oro e il tamburo rosso, stretti insieme.
def("orchestra", { A = "wood", B = "gold", C = "red" }, {
  ".bc...........",
  "..bc.......gg.",
  "...bc.....fhhg",
  "...bcc...fhggg",
  "..bdccb.fhgfg.",
  "..bdccbfhg....",
  "...bccbfg.....",
  "..bdccfhb.....",
  ".bdccfgccb....",
  ".bdcfgcccb....",
  ".bcfgjjjjjjj..",
  "..jkkkkkkkkkj.",
  "..jklklklklkj.",
  "...iiiiiiiii..",
})

-- Bacchetta del direttore: la bacchetta d'avorio col manico scuro, che disegna il quattro quarti.
def("bacchetta_del_direttore", { A = "bone", B = "ink", C = "gold" }, {
  "....k.....k...",
  "...........d..",
  "..........dc..",
  ".........dc...",
  "........dc....",
  ".......dc.....",
  "......dc......",
  ".k...dc.....k.",
  "....fe........",
  "...fge........",
  "..fge.........",
  "..ee....k.....",
})

-- Tempesta: la nube nera col fulmine, la pioggia da un lato e il fuoco dall'altro.
def("tempesta", { A = "smoke", B = "lightning", C = "fire", D = "water" }, {
  "....bbbb......",
  "..bbcddcbbb...",
  ".bcdddcccccb..",
  "bcddccccccccb.",
  "bcccccccccccab",
  ".aaaaaahaaaaa.",
  "..n..hh..k....",
  ".n..hh..kl....",
  "..nhhhh..k....",
  ".n...hh.kl....",
  "....hh..k.....",
  "...h..........",
})

-- Cuore di pietra: il cuore di pietra grigia, crepato.
def("cuore_di_pietra", { A = "stone" }, {
  "..bbb...bbb...",
  ".bcddb.bcdcb..",
  "bcdddcbcdcccb.",
  "bcddcccxccccb.",
  "bcdcccxccccab.",
  ".bccccxxcccb..",
  "..bcccccxcb...",
  "...bccccxb....",
  "....bccab.....",
  ".....bab......",
  "......b.......",
})

-- Metamorfosi: la farfalla viola con i disegni d'oro sulle ali.
def("metamorfosi", { A = "purple", B = "gold" }, {
  ".bb.......bb..",
  "bcdb.....bdcb.",
  "bcgdb.x.bdgcb.",
  "bchcdbxbdchcb.",
  "bccgcbxbcgccb.",
  ".bccccxccccb..",
  "..bbccxccbb...",
  ".bcgcbxbcgcb..",
  "bcchcbxbchccb.",
  "bccccb.bccccb.",
  ".bbbb...bbbb..",
})

-- Il Silenzio: la pausa di semibreve nera appesa al rigo, con l'alone freddo.
def("il_silenzio", { A = "shadow", B = "silver" }, {
  "..............",
  "..f.f.f.f.f.f.",
  "..............",
  "gggggggggggggg",
  "...bccccccb...",
  "...bdcccccb...",
  "...bdcccccb...",
  "...bbbbbbbb...",
  "..............",
  "gggggggggggggg",
  "..............",
  "..f.f.f.f.f.f.",
})

-- Arpa eolia: l'arpa d'oro con le corde d'argento, e il vento che ci passa attraverso.
def("arpa_eolia", { A = "gold", B = "silver", C = "silk" }, {
  "dcccccccc.....",
  "dg.g.g.gcc..k.",
  "dg.g.g.g.cc.k.",
  "dg.g.g.g..c...",
  "dg.g.g.g.c..k.",
  "dg.g.g.gc..k..",
  "dg.g.g.c......",
  "dg.g.gc...kk..",
  "dg.g.c........",
  "dg.gc...kkk...",
  "dccc..........",
  "bb............",
})

-- Sinfonia: il grande rotolo di partitura aperto, con i fregi d'oro alle estremità.
def("sinfonia", { A = "paper", B = "gold", C = "ink" }, {
  ".fg........fg.",
  "fhggbbbbbbbghg",
  ".fgdddddddddg.",
  "..bdjjjjjjjcb.",
  "..bdcjcccjccb.",
  "..bdjjjjjjjcb.",
  "..bdccjcjcccb.",
  "..bdjjjjjjjcb.",
  "..bdccccccccb.",
  ".fgbbbbbbbbbg.",
  "fhggg.....fhgg",
  ".fg........fg.",
})

-- Voce bianca: il visetto del puttino che canta, col collare bianco e l'aureola.
def("voce_bianca", { A = "flesh", B = "holy" }, {
  "...ffffffff...",
  "..f........f..",
  "....bbbbbb....",
  "...bcddcccb...",
  "..bcdxccxccb..",
  "..bcdccccccb..",
  "..bcdcxxcccb..",
  "..bcccxxcccb..",
  "...bccccccb...",
  "..hhhhhhhhhh..",
  ".hggfhggfhggh.",
  "..fffffffff...",
})

-- Gesto muto: la mano guantata col dito alzato, e la nota sbarrata.
def("gesto_muto", { A = "silk", B = "shadow", C = "red" }, {
  "......d.......",
  ".....dcb......",
  ".....dcb...k..",
  ".....dcb..jkj.",
  ".....dcb..k...",
  "...d.dcbd.k...",
  "..dcbdcbdcj...",
  "..dccdccccb...",
  ".bdcccccccb...",
  ".bdcccccccb...",
  "..bdcccccb....",
  "...bfffffb....",
  "...efffffe....",
})

-- Dita svelte: la mano che scivola su tutte le corde, con la scia di luce.
def("dita_svelte", { A = "gold", B = "silk", C = "green" }, {
  "cdcdcdcdcdcdc.",
  "abababababab..",
  "h.h.h.h.h.h...",
  "h.h.h.h.h.h...",
  "h.k.k.k.h.h...",
  "l.k.k.k.k.gh..",
  "h.l.l.l.kghhg.",
  "h.h.h.lghghg..",
  "h.h.h.ghghgg..",
  "h.h.h.gggggf..",
  "h.h.h.h.fff...",
  "h.h.h.h.h.h...",
  "abababababab..",
})

-- Ostinato: la chiave a molla d'oro che gira attorno a una nota.
def("ostinato", { A = "gold", B = "ink", C = "green" }, {
  "....cddc......",
  "..cdd..ddc.k..",
  ".cd......dkl..",
  ".d....ff.jkll.",
  "cd....fgf.....",
  "d.....f.f...b.",
  "d.....f.....c.",
  "c.....f....bc.",
  "b...fff....cb.",
  "....fgf...bc..",
  ".kkj.f...bc...",
  "..lk...bcb....",
  "..k.bccb......",
})

return D
