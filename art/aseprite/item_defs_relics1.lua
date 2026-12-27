-- Reliquie 1–50 (comuni e prime rare): un disegno per oggetto. Codici della palette in item_kit.lua.
local D = {}
local function def(k, pal, rows) D["relic:" .. k] = { pal = pal, rows = rows } end

-- Colofonia: il panetto d'ambra nella scatolina di legno, col solco lasciato dall'arco.
def("colofonia", { A = "amber", B = "wood" }, {
  "....bbbbbb....",
  "..bbccccccbb..",
  ".bccddccccccb.",
  "bcddydcccccccb",
  "bcdddccbbcccab",
  "bccdcccccbccab",
  ".bbcccccccccb.",
  "efbbbbbbbbbbfe",
  "egghggggggggfe",
  "efgggggggggffe",
  ".effffffffffe.",
  "..eeeeeeeeee..",
})

-- Metronomo tascabile: piramide di legno piccola con l'anello per la catenella e l'asta d'ottone.
def("metronomo_tascabile", { A = "wood", D = "brass" }, {
  "......nn......",
  ".....n..n.....",
  "......nn......",
  "......bc......",
  ".....bdcb..o..",
  ".....bdxb.n...",
  "....bdxxnn....",
  "....bdxnob....",
  "...bdcnxxcb...",
  "...bdnxxxcb...",
  "..bdcxxxxccb..",
  "..bccccccccb..",
  ".mmmmmmmmmmmm.",
  ".mnnnnnnnnnnm.",
})


-- Sordino rotto: la sordina d'ebano a tre denti, un dente spezzato che vola via e la crepa.
def("sordino_rotto", { A = "darkwood" }, {
  ".bc...bc......",
  ".bd...bd...bc.",
  ".bd...bd...bd.",
  ".bd...bd......",
  ".bdccccdccc...",
  ".bdddddddddc..",
  ".bdccccyccdc..",
  ".bcccccyccdc..",
  ".bccccyccccc..",
  ".bcccyccccca..",
  "..aaaaaaaaa...",
})

-- Leggio di quercia: il piano inclinato con lo spartito e il treppiede.
def("leggio", { A = "oak", C = "paper" }, {
  ".jjjjjjjjjjjj.",
  ".jkkkkkkkkkkj.",
  ".jkxkkxxkkxkj.",
  ".jkkkkkkkkkkj.",
  "bcccccccccccca",
  ".aaaaaaaaaaaa.",
  "......cb......",
  "......cb......",
  "......cb......",
  "......cb......",
  "....bccccb....",
  "...cb.cb.ab...",
  "..cb..cb..ab..",
  ".cb...cb...ab.",
})

-- Pece greca: un grumo nero e lucido di resina, con i riflessi ambrati.
def("pece_greca", { A = "shadow", B = "amber" }, {
  "......bb......",
  ".....bcdb.....",
  "....bcdhcb....",
  "...bcddhccb...",
  "..bccddgccbb..",
  ".bccdddccccbb.",
  "bcfcdccccccbbb",
  "bcfgcccccccbba",
  ".bcfccccccbba.",
  "..bbcccccbbaa.",
  "...aabbbbaaa..",
})

-- Ottavino: il flautino d'argento in diagonale, con i fori e le chiavi, e il suono acuto che esce.
def("ottavino", { A = "silver", C = "lightning" }, {
  ".k.........bcd",
  "..k.k.....bcdb",
  "...k.....bcdxa",
  "........bcdba.",
  ".......bcdxa..",
  "......bcdba...",
  ".....bcdxa....",
  "....bcdba.....",
  "...bcdxa......",
  "..bcdba.......",
  ".bcdba........",
  "bcdba.........",
  "bbaa..........",
})


-- Spartito bagnato: il foglio che gocciola, l'inchiostro che cola e la parte bassa inzuppata.
def("spartito_bagnato", { A = "paper", B = "water", C = "ink" }, {
  ".bbbbbbbbbb...",
  ".bdddddddddb..",
  ".bdjjjjjjjcb..",
  ".bdcccccccdb..",
  ".bdjjjjjjjcb..",
  ".bdcccccccdb..",
  ".bdjjgjjgjcb..",
  ".bcgcgccgcgb..",
  ".bggfggfggfb..",
  ".fgf.gf.gf.f..",
  "..f...g....g..",
  "......f.......",
  "..g...........",
})

-- Obolo del corista: la moneta d'argento con la nota in rilievo.
def("obolo", { A = "silver" }, {
  "...bbbbbbbb...",
  "..bcddddcccb..",
  ".bcdccccaccab.",
  "bcdcccccadcccb",
  "bcdcccccacdcab",
  "bcccccccaccdab",
  "bccccaaaacccab",
  "bcccaddaccccab",
  "bccccaaacccaab",
  ".bccccccccaab.",
  "..baaccccaab..",
  "...bbbbbbbb...",
})

-- Plettro d'osso: il triangolo d'osso con le tre tacche incise (il terzo colpo).
def("plettro", { A = "bone" }, {
  "bbbbbbbbbbbb",
  "bddddddddcca",
  "bdccccccccca",
  "bdcacacaccca",
  ".bcacacacca.",
  ".bcccccccca.",
  "..bcccccca..",
  "..bccccca...",
  "...bccca....",
  "....bca.....",
  ".....a......",
})

-- Ancia spezzata: la canna d'ancia legata col filo rosso, spezzata in cima, la scheggia che vola.
def("ancia", { A = "sap", B = "red" }, {
  ".......c......",
  "......cd......",
  "........d.....",
  "....bc.ab.....",
  "....bcdcb.....",
  "....bcdcb.....",
  "...bccdcca....",
  "...bccdcca....",
  "...bccccca....",
  "...ffggffe....",
  "...efhgffe....",
  "...ffggffe....",
  "...bccccca....",
  "....bbbbb.....",
})

-- Mozzicone di candela: la candela consumata, la cera colata e la fiammella.
def("candela", { A = "wax", B = "fire" }, {
  "......h.......",
  ".....hg.......",
  ".....ggh......",
  "....gfhg......",
  ".....fgf......",
  "......x.......",
  "...bdddcb.....",
  "...bdcccbd....",
  "...bdcccbd....",
  "...bdcccbb....",
  "..bcdccccbb...",
  ".bbbcccccbbb..",
  "..aaaaaaaaa...",
})

-- Pila voltaica: i dischi di rame e zinco impilati, i due fili e la scintilla in mezzo.
def("pila", { A = "copper", B = "silver", C = "lightning" }, {
  "......l.......",
  ".....lkl......",
  "...x..l..x....",
  "...x.....x....",
  "..cdddddddc...",
  "..bbbbbbbbb...",
  "..ghhhhhhhg...",
  "..fffffffff...",
  "..cdddddddc...",
  "..bbbbbbbbb...",
  "..ghhhhhhhg...",
  "..fffffffff...",
  "..cdddddddc...",
  "..aaaaaaaaa...",
})

-- Pelle di tamburo: la pelle tesa vista dall'alto, il cerchio di cuoio e i lacci.
def("pelle_di_tamburo", { A = "bone", B = "leather" }, {
  "....ffffff....",
  "..ffeggggeff..",
  ".fegddddcccgf.",
  ".fgddddccccgf.",
  "fegddcccccccef",
  "fgdddcccccccgf",
  "fgddccccccccgf",
  "fgdccccccccbgf",
  "fegcccccccbbef",
  ".fgcccccccbgf.",
  ".fegcccbbbbgf.",
  "..ffeggggeff..",
  "....ffffff....",
})


-- Corda di budello: la matassa color crema a spire, legata col nodo rosso, coi due capi liberi.
def("corda_di_budello", { A = "gut", B = "red" }, {
  "......ff......",
  ".....fhgf.....",
  "...abcfdcba...",
  "..acdcdbcdca..",
  ".acdca...acda.",
  ".adcb.....dca.",
  ".acd......cda.",
  ".adcb.....bdca",
  "..acdcbabcdca.",
  "...abcdcdcba..",
  ".....c...c....",
  "....c.....c...",
  "...c.......c..",
})

-- Cassa armonica: il corpo di violino senza manico, con le effe, il ponticello e la cordiera.
def("cassa_armonica", { A = "wood", B = "darkwood" }, {
  "....bbbbbb....",
  "...bcdddccb...",
  "..bcddcccccb..",
  "..bcdccccccb..",
  "...bcxcccxb...",
  "....bxcccxb...",
  "...bcxcfcxcb..",
  "..bcdxhhhxccb.",
  ".bcddcxfxcccab",
  ".bcdcccfccccab",
  ".bccccceccccab",
  "..bcccceccccb.",
  "...bbaaaaabb..",
})

-- Ritornello: il segno di ritornello (:‖) con la freccia d'oro che riporta indietro.
def("ritornello", { A = "lilac", D = "gold" }, {
  "..nnnnnnnnnn..",
  ".n..........n.",
  "mnm.........n.",
  ".m.....c.bcd..",
  ".......c.bcd..",
  "..cd...c.bcd..",
  "..bc...c.bcd..",
  ".......c.bcd..",
  "..cd...c.bcd..",
  "..bc...c.bcd..",
  ".......c.bcd..",
  ".......b.abb..",
})

-- Crine di cavallo: la ciocca grigia legata in cima dal cuoio, che si apre in fondo.
def("crine_di_cavallo", { A = "horsehair", B = "leather" }, {
  ".....ffff.....",
  ".....eghf.....",
  ".....ffff.....",
  ".....cdcb.....",
  "....bcdcdb....",
  "....bdcdcb....",
  "...bcdcdcdb...",
  "...cdc.cdcd...",
  "..bcd.bcd.cb..",
  "..cd..cd..dc..",
  ".bc..bc...cb..",
  ".c...c.....d..",
  "c....c......c.",
})

-- Sale amaro: il mucchietto di sale coi granelli verdi di veleno e la goccia che cade.
def("sale_amaro", { A = "salt", C = "poison" }, {
  "......l.......",
  ".....lkl......",
  ".....kjk......",
  "......j.......",
  "..............",
  "......bc......",
  ".....bcdc.....",
  "....bcdcdb....",
  "...bcdkccdb...",
  "..bcdcjccdcb..",
  ".bcdkccjckcdb.",
  "bcccccccccccab",
  ".aaaaaaaaaaaa.",
})

-- Lama d'ottone: il pugnaletto d'ottone col manico di legno, il sangue che gocciola dalla punta.
def("lama_di_ottone", { A = "brass", B = "wood", C = "blood" }, {
  "...........cd.",
  "..........cdbk",
  ".........cdb..",
  "........cdb..j",
  ".......cdb....",
  "......cdb....k",
  "..a..cdb......",
  "..abcdb.......",
  "...abb........",
  "..gfab........",
  ".gfe.ab.......",
  "gfe...........",
  "ee............",
})

-- Mazzuolo: la mazza da timpano con la testa di feltro bianco e le stelline dello stordimento.
def("mazzuolo", { A = "wood", B = "#d8d0c0" }, {
  ".........fff..",
  "..y.....fghgf.",
  ".yyy....fhggf.",
  "..y.....fgggf.",
  "........cfff..",
  ".......cd.....",
  "......cd......",
  ".....cd...y...",
  "....cd...yyy..",
  "...cd.....y...",
  "..cd..........",
  ".cd...........",
  ".b............",
})

-- Incenso: il turibolo d'ottone appeso alle catenelle, coi fori e il fumo che sale.
def("incenso", { A = "brass", B = "smoke" }, {
  "......a....g..",
  "....a.a.a.g...",
  "...a..a..a.g..",
  "...a..a..a..g.",
  "..bbbbbbbbb.g.",
  ".bcdddccccb.f.",
  ".bcdxcxcxcb...",
  ".bccccccccb...",
  "..bcccccccb...",
  "...bbcccbb....",
  ".....bab......",
  "....bcccb.....",
  "....aaaaa.....",
})

-- Carta da musica: il foglio nuovo coi pentagrammi vuoti e l'angolo che si arriccia.
def("carta_da_musica", { A = "paper", C = "navy" }, {
  ".bbbbbbbbbbb..",
  ".bdddddddddb..",
  ".bdkkkkkkkcb..",
  ".bdccccccccb..",
  ".bdkkkkkkkcb..",
  ".bdccccccccb..",
  ".bdkkkkkkkcb..",
  ".bdccccccccb..",
  ".bdkkkkkkkcb..",
  ".bdccccccccb..",
  ".bdkkkkkkddb..",
  ".bdccccccdbb..",
  ".bbbbbbbbbb...",
})

-- Pietra focaia: la selce grigia e l'acciarino a C, con le scintille.
def("pietra_focaia", { A = "stone", B = "steel", C = "fire" }, {
  "........l.k...",
  "......k..l....",
  ".....bcc.k.l..",
  "....bcddc.....",
  "...bcddccb....",
  "..bcdcccccb...",
  "..bccccccab...",
  "...bbccaab....",
  ".....bbb......",
  ".ffffffff.....",
  "fghhhhhhgf....",
  "fe......ef....",
  ".f......f.....",
})

-- Cristallo: il grappolo di quarzo viola con un lampo che ci rimbalza dentro.
def("cristallo", { A = "crystal", C = "lightning" }, {
  "......d.......",
  ".....dcb...l..",
  ".....dcb..l...",
  "..d..dcb.lc...",
  ".dcb.dcb.dcb..",
  ".dcb.dcb.dcb..",
  ".dcbbdcbbdcb..",
  ".dcbdccbbdcb..",
  "..cbdccbbcb...",
  "..aaaaaaaaa...",
  "...aaaaaaa....",
})

-- Spugna: la spugna gialla bucherellata che gocciola acqua.
def("spugna", { A = "sponge", B = "water" }, {
  ".bbbbbbbbbbb..",
  "bddddcdddddcb.",
  "bdcacccdcaccb.",
  "bdcccaccccccb.",
  "bdacccccacccb.",
  "bdccdcacccccb.",
  "bdcacccccaccb.",
  "bccccccaccccb.",
  "bacccacccccab.",
  ".aaaaaaaaaaa..",
  "..g...h...g...",
  "..f...g...f...",
  "......f.......",
})

-- Astuccio: la custodia del violino in cuoio, col manico e le due chiusure d'ottone.
def("astuccio", { A = "leather", D = "brass" }, {
  ".......nnn....",
  "......n...n...",
  ".bbbb.........",
  "bdddcbbbbbb...",
  "bdcccccccccbb.",
  "bdccccmccccccb",
  "aaaaaanaaaaaaa",
  "bccccccccccccb",
  "bccccccccccbb.",
  "bcccbbbbbbb...",
  ".bbb..........",
})

-- Corda di riserva: la busta di carta col risvolto, la corda d'argento arrotolata che ne esce.
def("corda_di_riserva", { A = "paper", B = "silver" }, {
  ".......f......",
  "......f.f.....",
  ".....f...f....",
  "......f.f.....",
  ".......f......",
  "bbbbbbbfbbbbb.",
  "bdddddddddddb.",
  "bcbdcccccdbcb.",
  "bccbdcccdbccb.",
  "bcccbbdbbcccb.",
  "bcccccccccccb.",
  "baaaaaaaaaaab.",
})

-- Feltro: il quadrato di feltro verde spesso, con l'orlo cucito a punti.
def("feltro", { A = "felt" }, {
  "..............",
  ".bbbbbbbbbbbb.",
  "bdddddddddddcb",
  "bdcycycycyccab",
  "bdyccccccccyab",
  "bdcccdccccccab",
  "bdyccccccdcyab",
  "bdccdcccccccab",
  "bdyccccccccyab",
  "bdcycycycyccab",
  "bcccccccccccab",
  ".aaaaaaaaaaaa.",
})

-- Chiave di violino: la chiave di sol d'oro.
def("chiave_di_violino", { A = "gold" }, {
  ".....cd...",
  "....c..d..",
  "....c..d..",
  "....c.d...",
  ".....cd...",
  "....cd....",
  "...cd.c...",
  "..c..cdcc.",
  ".c..c.c..d",
  ".c..c.c..d",
  "..c...c.d.",
  "...cccdc..",
  "......c...",
  "..cc.c....",
})

-- Chiave di basso: la chiave di fa d'oro coi due punti.
def("chiave_di_basso", { A = "gold" }, {
  "..bccccb......",
  ".bcd..dcb.....",
  "cdd....dc..cd.",
  "cdd....cc..bc.",
  ".b.....cc.....",
  "......ccb..cd.",
  ".....ccb...bc.",
  "....cb........",
  "..bcb.........",
  "bcb...........",
})

-- Sordina di gomma: il disco di gomma nera con i due fori per le corde.
def("sordina_di_gomma", { A = "rubber", B = "iron" }, {
  "......bb......",
  ".....b..b.....",
  "....bbbbbb....",
  "..bbcddcccbb..",
  ".bcdddccccccb.",
  "bcddcbbbbcccab",
  "bcdcb....bccab",
  "bcdcb....bccab",
  "bcccb....bccab",
  "bccccbbbbccaab",
  ".bccccccccaab.",
  "..bbaaaaaabb..",
  "....bbbbbb....",
})

-- Risonatore: la campana d'ottone che si apre e le onde del suono che vanno lontano.
def("risonatore", { A = "brass", C = "lightning" }, {
  "........bb....",
  ".......bcd..k.",
  "......bcdd.k..",
  "aa...bcddd.k.k",
  "bcbbbcdddd.k.k",
  "bccccccddd.k.k",
  "bcaaaaccdd.k.k",
  "aa...bcccd.k..",
  "......bccd..k.",
  ".......bab....",
})

-- Corde tese: la matassa di corde di budello avvolte, legata da un nastro rosso (l'id viene dalla vecchia Faretra).
def("faretra", { A = "gut", B = "red", C = "silver" }, {
  "....bccdc.....",
  "..bcd...ddc...",
  ".bcd.bbc.cdb..",
  ".bc.bc.cb.cb..",
  "bcd.b...c.dcb.",
  "bfgfgh..c..cb.",
  "bfgggh..c..cb.",
  "bcd.b...c.dcb.",
  ".bc.bc.cb.cb..",
  ".bcd.bbc.cdb..",
  "..bcd...dcb.l.",
  "....bccdcbkl..",
  "........bk....",
})

-- Pendolino: il piccolo pendolo appeso alla stecca di legno, che oscilla.
def("pendolino", { A = "brass", B = "wood", C = "silver" }, {
  "...eeeeeeee...",
  "...ffffffff...",
  "......a.......",
  "......a.......",
  ".......a......",
  ".......a......",
  "........a.....",
  "..k.....a...k.",
  ".k.....bcb...k",
  "......bcddb...",
  "......bccdb...",
  ".......bbb....",
})

-- Diapason d'argento: il diapason che vibra, i rebbi lucidi.
def("diapason_d_argento", { A = "silver", B = "wood" }, {
  "...bc....bc...",
  "w..bc....bc..w",
  "...bd....bd...",
  "w..bd....bd..w",
  "...bd....bd...",
  "...bcd..bcd...",
  "....bcddcb....",
  ".....bccb.....",
  "......cb......",
  "......cb......",
  ".....efgf.....",
  ".....efgf.....",
  ".....eeee.....",
})

-- Batacchio: il battaglio di ferro con la cinghia di cuoio in cima e il bulbo pesante.
def("batacchio", { A = "iron", B = "leather" }, {
  ".....ffff.....",
  "....f....f....",
  ".....ffff.....",
  "......bc......",
  "......bc......",
  "......bc......",
  "......bc......",
  ".....bccb.....",
  "....bcddcb....",
  "...bcddccab...",
  "...bcdcccab...",
  "...bccccaab...",
  "....bccaab....",
  ".....bbbb.....",
})

-- Corda d'acciaio: la corda lucida avvolta attorno al suo bischero di legno (l'id viene dalla vecchia Punta).
def("punta_d_acciaio", { A = "steel", B = "wood" }, {
  "....eggge.....",
  "...efghgfe....",
  "...efgggfe....",
  "....effe......",
  "....fgge......",
  "..cddddddc....",
  "..abbbbbbb....",
  "..cddddddc....",
  "..abbbbbbbc...",
  "..cddddddc.d..",
  "....fgge...d..",
  "....fgge..dc..",
  ".....fe..dc...",
  "........dc....",
})

-- Molla d'acciaio: la molla a spirale d'acciaio, compressa tra due piattelli.
def("molla_d_acciaio", { A = "steel", B = "iron" }, {
  ".ffffffffffff.",
  ".eeeeeeeeeeee.",
  "..bcddddddcb..",
  ".bb........bb.",
  "..bcddddddcb..",
  ".bb........bb.",
  "..bcddddddcb..",
  ".bb........bb.",
  "..bcddddddcb..",
  ".bb........bb.",
  ".ffffffffffff.",
  ".eeeeeeeeeeee.",
})

-- Colla di pesce: il vasetto di vetro con la colla ambrata, il pesciolino sull'etichetta e il pennello.
def("colla_di_pesce", { A = "amber", B = "glass", C = "silver" }, {
  "........e.....",
  ".......e......",
  "...ggggegg....",
  "..fhgggegg....",
  "..fdcccecf....",
  "..fcdccccf....",
  "..fcjkkkjf....",
  "..fkkjjkcf....",
  "..fcjkkkjf....",
  "..fccccccf....",
  "...ffffff.....",
})

-- Fazzoletto: il fazzoletto di seta piegato, l'orlo di pizzo e il cuoricino ricamato.
def("fazzoletto", { A = "silk", B = "red" }, {
  ".d.d.d.d.d.d..",
  "dbbbbbbbbbbbd.",
  ".bdddddddddb..",
  "dbdccccccccbd.",
  ".bdccccccccb..",
  "dbdccccfgfcbd.",
  ".bdccccgggcb..",
  "dbdcccccgccbd.",
  ".bdcccccccbb..",
  "dbdcccccbbcbd.",
  ".bbbbbbbbbbb..",
  ".d.d.d.d.d.d..",
})

-- Moneta forata: la moneta di bronzo col buco quadrato, infilata nel laccio.
def("moneta_forata", { A = "bronze", B = "leather" }, {
  "......e.......",
  "......e.......",
  "...bbbebbb....",
  "..bcddedccb...",
  ".bcdccecccab..",
  ".bdcceeeccab..",
  ".bdccexeccab..",
  ".bdcceeeccab..",
  ".bccccecccab..",
  "..bccceccab...",
  "...bbbebbb....",
  "......e.......",
  ".....e........",
})

-- Bottiglia: la bottiglia di vetro verde col tappo di sughero e l'acqua che si muove.
def("bottiglia", { A = "green", B = "cork", C = "water" }, {
  ".....ff.....",
  ".....gf.....",
  ".....bc.....",
  ".....bd.....",
  "....bcdb....",
  "...bcdccb...",
  "..bcddcccb..",
  "..bdkkkkkb..",
  "..bdkjljkb..",
  "..bckjjjkb..",
  "..bckjjjjb..",
  "...aaaaaa...",
})

-- Zolfanello: lo zolfanello appena sfregato, la capocchia gialla che prende fuoco.
def("zolfanello", { A = "wood", C = "fire", D = "sap" }, {
  "........k.l...",
  "..........k.l.",
  ".......lkkl...",
  "......lkoolk..",
  ".......kopk...",
  "......cdm.....",
  ".....cb.......",
  "....cb........",
  "...cb.........",
  "..cb..........",
  ".cb...........",
  "bb............",
})

-- Pigna: la pigna a squame con il rametto verde.
def("pigna", { A = "wood", B = "leaf" }, {
  "....f..f......",
  ".....fgf......",
  "......f.......",
  ".....bcb......",
  "....bdcdb.....",
  "...bcbdbcb....",
  "...bdcbcdb....",
  "..bcbdbdbcb...",
  "..bdcbcbcdb...",
  "...bcbdbcb....",
  "...bdcbcdb....",
  "....bcbcb.....",
  ".....bab......",
})

-- Canone doppio: una nota d'oro e la sua copia che la segue un passo dopo.
def("canone_doppio", { A = "gold", B = "lilac" }, {
  "....dc........",
  "....d.c...hg..",
  "....c.....h.g.",
  "....c.....g...",
  "....c.....g...",
  "..bcc.....g...",
  ".bdcc...egg...",
  ".bccb..fhgg...",
  "..bb...fggf...",
  "........ff....",
})

-- Controtempo: il metronomo scuro con l'asta rossa che parte all'indietro, e la freccia.
def("controtempo", { A = "darkwood", B = "red" }, {
  "......bc......",
  ".f...bdcb.....",
  "ffff.bgxb.....",
  ".f..bdgxxb....",
  "....bdgxxb....",
  "...bdcgxxcb...",
  "...bdxgxxcb...",
  "..bdcxxhxccb..",
  "..bccccccccb..",
  ".eeeeeeeeeeee.",
  ".effffffffffe.",
})

-- Eco detonante: la bomba nera con la miccia accesa e il suo eco viola dietro.
def("eco_detonante", { A = "shadow", B = "fire", C = "lilac" }, {
  "..........h.h.",
  "...........g..",
  "..........f...",
  ".........bf...",
  ".....bbbbb....",
  "...bbccccbb...",
  "k.bcddcccccb..",
  "kbcdycccccccb.",
  "kbcddcccccccb.",
  "kbcdccccccccb.",
  "kbcccccccccab.",
  "k.bcccccccab..",
  "...bbaaaabb...",
})

-- Coro di braci: il braciere di ferro pieno di braci, con tre fiamme come tre voci.
def("coro_di_braci", { A = "iron", B = "fire" }, {
  "..h...h...h...",
  ".hgh.hgh.hgh..",
  ".fgf.fgf.fgf..",
  "efgfefgfefgfe.",
  "bbbbbbbbbbbbb.",
  ".bdccccccccb..",
  ".bdcxcxcxccb..",
  "..bcccccccb...",
  "...bbbbbbb....",
  "....b...b.....",
  "...bb...bb....",
})

-- Sangue freddo: la goccia di sangue con la metà alta gelata, coi cristalli di brina.
def("sangue_freddo", { A = "blood", B = "ice" }, {
  "......f.......",
  "......f.......",
  ".....fgf......",
  ".....fhgf.....",
  "....fhgggf....",
  "....fghwgf....",
  "...fgghggff...",
  "...bcbcbcbb...",
  "...bdcccccb...",
  "...bdcccccb...",
  "....bccccb....",
  ".....bbbb.....",
})

-- Vetro cantante: il calice di vetro che vibra, con una crepa e il suono che esce.
def("vetro_cantante", { A = "glass", C = "silver" }, {
  ".k..........k.",
  "k.bbbbbbbbb..k",
  ".kbddcccccb.k.",
  "..bdcccwccb...",
  "..bdccwcccb...",
  "...bdccwcb....",
  "....bbccb.....",
  "......cb......",
  "......cb......",
  "......cb......",
  "....bccccb....",
  "...bbbbbbbb...",
})

return D
