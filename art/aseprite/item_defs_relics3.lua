-- Reliquie 91–150: un disegno per oggetto. Codici della palette in item_kit.lua.
local D = {}
local function def(k, pal, rows) D["relic:" .. k] = { pal = pal, rows = rows } end

-- Ottone lucido: il corno a spirale d'ottone tirato a lucido, con i bagliori.
def("ottone_lucido", { A = "brass" }, {
  ".y.......bbb..",
  "yyy.....bcddb.",
  ".y..bbbbcdccb.",
  "...bcddcb.bcb.",
  "..bcdbbbcb.b..",
  "..bdb...bcb...",
  "..bcb...bcb...",
  "..bcdb.bdcb...",
  "...bcdddcb..y.",
  "....bccccb.yyy",
  "...bccab....y.",
  "..bab.........",
})

-- Bocchino: il bocchino d'ottone visto di lato, la coppa e il cannello.
def("bocchino", { A = "brass" }, {
  ".bb...........",
  "bdcb..........",
  "bdccb.........",
  "bdxccbbbb.....",
  "bdxcdddddbbbbb",
  "bdxcccccccccca",
  "bdccbaaaaaaaa.",
  "bccb..........",
  "abb...........",
})

-- Valvola: il pistone della tromba col bottone di madreperla.
def("valvola", { A = "brass", B = "silver" }, {
  "....efhhfe....",
  "....fhhhgf....",
  ".....effe.....",
  "......fg......",
  "....abbbba....",
  "....bcddcb....",
  "aaaabcddcbaaaa",
  "dddbbcddcbbddd",
  "cccbbcddcbbccc",
  "aaaabcddcbaaaa",
  "....bcddcb....",
  "....bcddcb....",
  "....abbbba....",
})

-- Sordina d'ottone: la sordina dritta a cono, con le strisce di sughero sul collo.
def("sordina_d_ottone", { A = "brass", B = "cork" }, {
  "......bb......",
  ".....bdcb.....",
  ".....fggf.....",
  ".....bdcb.....",
  ".....fggf.....",
  "....bdcccb....",
  "....bdcccb....",
  "...bdcccccb...",
  "...bdcccccb...",
  "..bdcccccccb..",
  "..bdcccccccb..",
  ".bdcccccccccb.",
  ".bbbbbbbbbbbb.",
})

-- Campanello: il campanello da banco, la cupola d'ottone col pulsante sulla base di legno.
def("campanello", { A = "brass", B = "wood" }, {
  "......cd......",
  "......bb......",
  ".....bcdb.....",
  "...bbcddcbb...",
  "..bcddcccccb..",
  ".bcdccccccccb.",
  ".bcdccccccccb.",
  "bbbbbbbbbbbbbb",
  "efhggggggggggf",
  ".eeeeeeeeeeee.",
})

-- Pagina strappata: la pagina vecchia strappata in diagonale, le note a metà.
def("pagina_strappata", { A = "oldpaper", C = "ink" }, {
  ".bbbbbbbbbb...",
  ".bdddddddddb..",
  ".bdjjjjjjjcb..",
  ".bdcckcckccb..",
  ".bdjjjjjjjcb..",
  ".bdckcccc.b...",
  ".bdjjjjj.b....",
  ".bdccc..cb....",
  ".bdjj..cb.....",
  ".bdc.cb.......",
  ".bb.b.........",
})

-- Inchiostro di seppia: il calamaio con l'inchiostro bruno e un tentacolo di seppia che ne esce.
def("inchiostro_seppia", { A = "#4a3a50", B = "#7a4a2a", C = "poison" }, {
  "..........ff..",
  ".........f..f.",
  "........f...g.",
  ".......gf.....",
  "......fg......",
  "...bbbfbbb....",
  "....beeeb.....",
  "..bbcffccbb...",
  ".bcdcccccccb..",
  ".bdccccccccb..",
  ".bdcccccccab..",
  "..bbbbbbbbb...",
  "..........j...",
  ".........jkj..",
})

-- Ceralacca rossa: il sigillo di ceralacca rossa sulla lettera, con una colatura.
def("ceralacca_rossa", { A = "paper", B = "red", C = "brass" }, {
  ".bbbbbbbbbbbb.",
  ".bddddddddddb.",
  ".bcbdccccdbcb.",
  ".bccbdccdbccb.",
  ".bcccbffbcccb.",
  ".bccfghhgfccb.",
  ".bccfhkkgfccb.",
  ".bccfgkkgfccb.",
  ".bcccfggfcccb.",
  ".bbbbbffbbbbb.",
  "......fe......",
  "......e.......",
})

-- Nastro di seta: il fiocco di seta lilla con le code e il nodo d'oro.
def("nastro_di_seta", { A = "silk", B = "gold" }, {
  ".bb........bb.",
  "bcdb......bdcb",
  "bcddb....bddcb",
  "bcdcdbffbdcdcb",
  "bccccfhgfccccb",
  "bcccbfggfbcccb",
  ".bcb.effe.bcb.",
  "..b.bcb.bcb.b.",
  "...bcb...bcb..",
  "..bcb.....bcb.",
  "..bb.......bb.",
})

-- Rintocco d'argento: la campanella d'argento al centro dell'anello di sei note.
def("rintocco_d_argento", { A = "silver", B = "gold" }, {
  "......gh......",
  "..gh......gh..",
  "......bb......",
  ".....bdcb.....",
  "....bdcccb....",
  "gh..bdcccb..gh",
  "...bdcccccb...",
  "...bbbbbbbb...",
  "......bc......",
  "..gh......gh..",
  "......gh......",
})

-- Bacchetta: la semplice bacchetta di legno col manico di sughero e il puntale d'ottone.
def("bacchetta", { A = "wood", B = "cork", D = "brass" }, {
  "............n.",
  "...........cd.",
  "..........cd..",
  ".........cd...",
  "........cd....",
  ".......cd.....",
  "......cd......",
  ".....cd.......",
  "....mn........",
  "...fgf........",
  "..fhgf........",
  ".fggf.........",
  ".eee..........",
})

-- Corda tesa: la corda tesa tra due piroli, che vibra.
def("corda_tesa", { A = "wood", B = "silver", C = "lightning" }, {
  ".bb........bb.",
  "bdcb......bdcb",
  "bccb......bccb",
  ".bb..k..k..bb.",
  "..bhhhhhhhhb..",
  ".bb..k..k..bb.",
  "bdcb......bdcb",
  "bccb......bccb",
  ".bb........bb.",
})

-- Lume: la lucerna d'ottone a olio, col beccuccio e la fiamma.
def("lume", { A = "brass", B = "fire" }, {
  "..h...........",
  ".hgh..........",
  ".hgf..........",
  "..f.....bbb...",
  "..bb...bcdcb..",
  "...bbbbbcccb..",
  "..bcddddcccbbb",
  ".bcdcccccccb.b",
  "..bccccccccbb.",
  "...bbcccccb...",
  ".....bbbbb....",
  "....bccccb....",
  "....aaaaaa....",
})

-- Polvere di gesso: il gessetto bianco e la nuvola di polvere che si alza.
def("polvere_di_gesso", { A = "chalk", B = "#d8d8e8" }, {
  ".g...e..g.....",
  "...g...g..e...",
  ".e..ggg..g....",
  "...g.e.gg.....",
  "..g..gg.......",
  "........bbb...",
  ".......bddcb..",
  "......bdcccb..",
  ".....bdcccb...",
  "....bdcccb....",
  "...bdcccb.....",
  "..bdcccb......",
  "..bccab.......",
  "...bbb........",
})

-- Cuscinetto: il cuscino di velluto rosso con le nappe d'oro agli angoli.
def("cuscinetto", { A = "red", B = "gold" }, {
  "gf........fg..",
  "hgbbbbbbbbgh..",
  ".bcddddddccb..",
  ".bdccccccccb..",
  ".bdccdccdccb..",
  ".bdccccccccb..",
  ".bdccdccdccb..",
  ".bccccccccab..",
  "hgbbbbbbbbgh..",
  "gf........fg..",
})

-- Tappo di sughero: il tappo di sughero inclinato, coi buchini.
def("tappo_di_sughero", { A = "cork" }, {
  "......bbbb....",
  "....bbcdddb...",
  "...bdddcccdb..",
  "...bccddddcb..",
  "...bcacccccb..",
  "....bcccaccb..",
  "....bccccccb..",
  "....bcaccccb..",
  ".....bcccacb..",
  ".....bccccb...",
  ".....bccacb...",
  "......bbbb....",
})

-- Segnalibro rosso: il nastro rosso a coda di rondine con la moneta d'oro cucita sopra.
def("segnalibro_rosso", { A = "red", B = "gold" }, {
  "....bbbbbb....",
  "....bdcccb....",
  "....bdcccb....",
  "....bdcccb....",
  "....bffffb....",
  "...bfhgggfb...",
  "...bfgxggfb...",
  "....bffffb....",
  "....bdcccb....",
  "....bdcccb....",
  "....bdc.cb....",
  "....bd...b....",
  "....b.....b...",
})

-- Mantice piccolo: il soffietto a mano, le assicelle di legno, la pelle a pieghe e il beccuccio.
def("mantice_piccolo", { A = "wood", B = "leather", D = "brass" }, {
  "..bb..........",
  ".bcdb.........",
  "..bcdbbbbb....",
  "...bcddddcb...",
  "...fgfgfgfgb..",
  "...efefefefmno",
  "...fgfgfgfgb..",
  "...bccccccb...",
  "..bcdbbbbb....",
  ".bcdb.........",
  "..bb..........",
})

-- Grafite: la matita appuntita, la grafite scura che luccica.
def("grafite", { A = "graphite", B = "wood", C = "amber" }, {
  "...........kk.",
  "..........kjjk",
  ".........kjkjk",
  "........kjkjk.",
  ".......kjkjk..",
  "......kjkjk...",
  ".....kjkjk....",
  "....gfjfk.....",
  "...gfgf.......",
  "..dcf.........",
  "..cb..........",
  ".b............",
})

-- Fiala d'acqua: la provetta sottile col tappo e l'acqua azzurra.
def("fiala_d_acqua", { A = "glass", B = "cork", C = "water" }, {
  "......ff......",
  ".....fhgf.....",
  ".....bccb.....",
  ".....bdcb.....",
  ".....bdcb.....",
  ".....blkb.....",
  ".....bjkb.....",
  ".....bjkb.....",
  ".....bjjb.....",
  ".....bjjb.....",
  "......bb......",
})

-- Scintilla: la stella di fuoco a quattro punte, viva.
def("scintilla", { A = "fire", B = "gold" }, {
  "......c.......",
  "......c.......",
  ".....cdc......",
  "..c..cdc..c...",
  "...c.chc.c....",
  "..ccchwhccc...",
  "cccchwwwhcccc.",
  "..ccchwhccc...",
  "...c.chc.c....",
  "..c..cdc..c...",
  ".....cdc......",
  "......c.......",
  "......c.......",
})

-- Bussola: la bussola d'ottone con l'ago rosso.
def("bussola", { A = "brass", B = "red", C = "paper" }, {
  "......bb......",
  ".....b..b.....",
  "....bbbbbb....",
  "..bbcddddcbb..",
  ".bdkkkgkkkkcb.",
  ".bdkkkgkkkkcb.",
  "bdkjkkhkkkjkcb",
  "bdkkkxkxkkkkab",
  "bdkkkkikkkkkab",
  ".bckkkikkkkab.",
  ".bcckkjkkkcab.",
  "..bbccccccbb..",
  "....bbbbbb....",
})

-- Tamburello: il tamburello di legno coi sonagli d'ottone.
def("tamburello", { A = "wood", B = "bone", D = "brass" }, {
  "......np......",
  ".....nppn.....",
  "...bbmnnmbb...",
  "..bcfhhgggcb..",
  ".bcfhggggggcb.",
  "nbcfhgggggfcbn",
  "pmbhgggggggbmp",
  "pmbggggggggbmp",
  "nbcfgggggfffbn",
  ".bccfgggggfcb.",
  "..bccffffccb..",
  "...bbmnnmbb...",
  ".....nppn.....",
  "......nm......",
})

-- Lente: la lente d'ingrandimento col manico di legno.
def("lente", { A = "brass", B = "wood", C = "glass" }, {
  "..bbbbbb......",
  ".bdkkkkcb.....",
  "bdkllkkkcb....",
  "bdkljkkkcb....",
  "bckkkkkkcb....",
  "bckkkkkkcb....",
  ".bckkkkcb.....",
  "..bbbbbbf.....",
  "........efg...",
  ".........efg..",
  "..........efg.",
  "...........ee.",
})

-- Ciocca di crine: il ricciolo bianco di crine legato col fiocchetto lilla.
def("ciocca_di_crine", { A = "silver", B = "lilac" }, {
  ".....f...f....",
  "....fgf.fgf...",
  ".....fhhgf....",
  "......fgf.....",
  ".....bcdb.....",
  "....bcdcdb....",
  "...bcd..bcb...",
  "...cd.bb.dc...",
  "...cd.cdb.c...",
  "...bc..bc.c...",
  "....cd...cb...",
  ".....bcddb....",
  "......bb......",
})

-- Pendolo da tasca: l'orologio da tasca d'oro aperto, con la catenella.
def("pendolo_tascabile", { A = "gold", B = "iron", C = "paper" }, {
  ".....bbb......",
  ".....b.b......",
  "....bbbbb.f...",
  "...bcdddcb.f..",
  "..bdkkkkkcb.f.",
  ".bdkkkjkkkcb.f",
  ".bdkkkjkkkcb.f",
  ".bdkkjjjkkcb.f",
  ".bdkkkkkkkcbf.",
  "..bckkkkkcbf..",
  "...bcccccb....",
  "....bbbbb.....",
})

-- Trama: il riquadro di tessuto a trama e ordito, rosso e avorio intrecciati.
def("trama", { A = "oldpaper", B = "red" }, {
  ".bfbfbfbfbfb..",
  "fcgcgcgcgcgcf.",
  "bgdgdgdgdgdgb.",
  "fcgcgcgcgcgcf.",
  "bgdgdgdgdgdgb.",
  "fcgcgcgcgcgcf.",
  "bgdgdgdgdgdgb.",
  "fcgcgcgcgcgcf.",
  "bgdgdgdgdgdgb.",
  "fcgcgcgcgcgcf.",
  ".bfbfbfbfbfb..",
})

-- Cerotto: il cerotto in diagonale col cuscinetto al centro.
def("cerotto", { A = "#e0b890", B = "red" }, {
  "..........bb..",
  ".........bdcb.",
  "........bdccb.",
  ".......bdcccb.",
  "......bdcccb..",
  ".....bfhgfb...",
  "....bfhggfb...",
  "...bdfggfb....",
  "..bdccccb.....",
  ".bdcccb.......",
  ".bdccb........",
  ".bccb.........",
  "..bb..........",
})

-- Chiodo: il chiodo di ferro storto, con la goccia di sangue e quella di veleno.
def("chiodo", { A = "iron", B = "blood", C = "poison" }, {
  ".bbbbbbbb.....",
  ".bddddccb.....",
  "..bbbbbb......",
  "....bcb.......",
  "....bcb.......",
  "....bcb...k...",
  "....bcb..jkj..",
  "....bcb..jjj..",
  ".....bcb......",
  ".....bcb......",
  "......bb..g...",
  ".......b.fgf..",
  ".........fff..",
})

-- Bottone d'oro: il bottone d'oro a quattro fori, cucito col filo rosso.
def("bottone_d_oro", { A = "gold", B = "red" }, {
  "....bbbbbb....",
  "..bbcddddcbb..",
  ".bcdccccccccb.",
  ".bdcbbcccbbcb.",
  "bdccbxfcfxbccb",
  "bdcccfcccfcccb",
  "bdcccfcccfccab",
  "bdccbxfcfxbcab",
  ".bccbbcccbbab.",
  ".bcccccccccab.",
  "..bbcccccabb..",
  "....bbbbbb....",
})

-- Fiammifero: la scatola di fiammiferi aperta, le capocchie rosse e uno acceso.
def("fiammifero", { A = "wood", B = "red", C = "fire" }, {
  "..........k...",
  ".........klk..",
  ".........kjk..",
  "..........g...",
  "...ff.ff..c...",
  "...gg.ggfgc...",
  "...cd.cdcdc...",
  ".bbbbbbbbbbbb.",
  ".bdcccccccccb.",
  ".bdfffffffffb.",
  ".bdfghghghgfb.",
  ".bdfffffffffb.",
  ".bbbbbbbbbbbb.",
})

-- Sbarra: la sbarra di ferro su cui corrono le saette.
def("sbarra", { A = "iron", B = "lightning" }, {
  "...f......f...",
  "..f.g....g.f..",
  ".g...f..f...g.",
  "bbbbbbbbbbbbbb",
  "bddddddddddddb",
  "bccccccccccccb",
  "aaaaaaaaaaaaaa",
  ".g...f..f...g.",
  "..f.g....g.f..",
  "...f......f...",
})

-- Colla d'osso: l'osso bianco con la colla ambrata che ci cola sopra.
def("colla_d_osso", { A = "bone", B = "amber" }, {
  ".bb.......bb..",
  "bdcb.....bdcb.",
  "bdcbbbbbbbdcb.",
  ".bcffffffccb..",
  ".bfghhhhgfcb..",
  "bdcfgggfccdcb.",
  "bccbfgfbbcccb.",
  ".bb..fg...bb..",
  ".....fg.......",
  "......f.......",
  "......e.......",
})

-- Campanella di vetro: la campanella trasparente coi cerchi del suono che vanno lontano.
def("campanella_di_vetro", { A = "glass", B = "silver" }, {
  "......ff......",
  "......fe......",
  ".....bccb.....",
  "....bdwccb....",
  "....bdwccb....",
  "...bdwccccb...",
  "...bdcccccb...",
  "..bdcccccccb..",
  ".bbbbbbbbbbbb.",
  "......hh......",
  ".h...........h",
  "..hhh.....hhh.",
  ".....hhhhh....",
})

-- Molla: la molla piatta d'ottone a spirale, come quella degli orologi.
def("molla", { A = "brass" }, {
  "....bbbbbbb...",
  "...bdccccccb..",
  "..bc.......cb.",
  ".bc..bbbbb..cb",
  ".bd.bdccccb.cb",
  ".bd.bc...cb.cb",
  ".bd.bc.d.cb.cb",
  ".bd.bc.cbcb.cb",
  ".bc..bc...cb..",
  "..bc..bcccb...",
  "...bd.........",
  "....bccccccccb",
})

-- Resina: la goccia d'ambra che cola dalla corteccia, con un moscerino dentro.
def("resina", { A = "amber", B = "darkwood" }, {
  "ef............",
  "egf...........",
  "efg.bbb.......",
  "egfbcddb......",
  "efgbcdcb......",
  "egfbdcccb.....",
  "efbcdcxccb....",
  "egbcdxxxcb....",
  "efbdccxccb....",
  "egbccccccb....",
  "efgbccccb.....",
  "egf.bbbb......",
  "efg...........",
  "egf...........",
})

-- Tromba d'argento: la tromba d'argento col drappo rosso appeso.
def("tromba_d_argento", { A = "silver", B = "red" }, {
  "...........bb.",
  "..........bdcb",
  "bb.......bdccb",
  "bcbbbbbbbbdccb",
  "bdddddddddcccb",
  "bcbbbbbbbbbccb",
  "bb..fhgggf.bcb",
  "....fhgggf..bb",
  "....fgggff....",
  "....fgfgff....",
  "....f.f.f.....",
})

-- Controcanto: il profilo che canta in una direzione e la nota che risponde dall'altra.
def("controcanto", { A = "flesh", B = "purple" }, {
  ".....bbbb.....",
  "....bcddcb....",
  "...bcdcccb....",
  "...bcdxccb..h.",
  "..bccdcccb..gh",
  "..bccdccx...g.",
  "..bccdccxx..g.",
  "...bccccb.egg.",
  "...bccccb.fgf.",
  "...bbccb......",
  "f.....bb......",
  "gh............",
  "g.............",
})

-- Assolo: il cantante solo nel fascio di luce del riflettore.
def("assolo", { A = "#ffe8a0", B = "flesh", C = "red" }, {
  ".....dddd.....",
  ".....dddd.....",
  "....dccccd....",
  "....cccfcc....",
  "...cccfgfcc...",
  "...ccccfccc...",
  "..ccccjjjccc..",
  "..cccjjkjjcc..",
  ".ccccjjjjjccc.",
  ".cccccjcjcccc.",
  "bbbbbbbbbbbbbb",
})

-- Timpano: il timpano di rame sulle zampe, con la pelle tesa e i tiranti.
def("timpano", { A = "copper", B = "bone", C = "iron" }, {
  "..ffffffffff..",
  ".fhhhggggggff.",
  "kfgggggggggfk.",
  "kbcddcccccccbk",
  "kbcdccccccccbk",
  ".bcdccccccccb.",
  "..bccccccccb..",
  "...bccccccb...",
  "....bbbbbb....",
  "...k......k...",
  "..k........k..",
})

-- Legatura: due note unite dalla legatura che le abbraccia.
def("legatura", { A = "lilac", B = "ink" }, {
  "...d.......d..",
  "...c.......c..",
  "...c.......c..",
  "...c.......c..",
  ".bcc.....bcc..",
  "bdcc....bdcc..",
  "bccb....bccb..",
  ".bb......bb...",
  "..............",
  "..ccccccccc...",
  ".c.........c..",
})

-- Fermacarte: la cupola di vetro col fiore congelato dentro, sulla base di pietra.
def("fermacarte", { A = "glass", B = "stone", C = "red" }, {
  "....bbbbbb....",
  "...bwdccccb...",
  "..bwdccccccb..",
  ".bwdcckjkcccb.",
  ".bddcjkkjcccb.",
  ".bdccckjccccb.",
  ".bdcccccccccb.",
  ".bccccccccccb.",
  "ffffffffffffff",
  "fhggggggggggff",
  ".eeeeeeeeeeee.",
})

-- Forchetta armonica: la forchetta d'acciaio a tre rebbi che risuona.
def("forchetta_d_argento", { A = "steel", B = "silver", C = "lightning" }, {
  "k.bc.bc.bc..k.",
  "..bd.bd.bd....",
  "k.bd.bd.bd..k.",
  "..bdcbdcbd....",
  "...bdddddb....",
  "....bcccb.....",
  ".....bcb......",
  ".....bcb......",
  ".....bcb......",
  "....bdccb.....",
  "....bdccb.....",
  ".....bbb......",
})

-- Vetrata: la finestra gotica a piombo, coi vetri rossi, blu e d'oro.
def("vetrata", { A = "iron", B = "red", C = "water", D = "gold" }, {
  ".....aaaa.....",
  "....akkkka....",
  "...akkookna...",
  "..akkoaaokka..",
  "..afgaoaafga..",
  "..aghagaagga..",
  "..aaaaaaaaaa..",
  "..anoakkaona..",
  "..aonakkaona..",
  "..aaaaaaaaaa..",
  "..akkafgakka..",
  "..aklafgalka..",
  "..aaaaaaaaaa..",
})

-- Campana di bronzo: la vecchia campana di bronzo con la patina verde, che manda l'onda del rintocco.
def("campana_di_bronzo", { A = "bronze", B = "teal" }, {
  ".....bbbb.....",
  ".....bccb.....",
  "....bcdccb....",
  "...bcdfcccb...",
  "...bcdcgccb...",
  "...bcdccfcb...",
  "..bcdcgccccb..",
  "..bcdccccfcb..",
  ".bcdcfcccgccb.",
  ".bbbbbbbbbbbb.",
  "......ab......",
  "g............g",
  ".gg........gg.",
  "...gggggggg...",
})

-- Rilegatura: il librone di cuoio con gli angoli d'ottone e le cinghie.
def("rilegatura", { A = "leather", B = "brass", C = "paper" }, {
  ".ffbbbbbbff...",
  "fhgcddddcgf...",
  ".fbdcccccbfk..",
  "..bgggggggbk..",
  "..bhhggggggbk.",
  "..bdccccccbk..",
  "..bgggggggbk..",
  "..bhhggggggbk.",
  ".fbdccccccbfk.",
  "fhgcccccccgfk.",
  ".ffbbbbbbbff..",
})

-- Pentagramma: il rigo musicale con la chiave e le note che salgono.
def("pentagramma", { A = "paper", B = "gold", C = "ink" }, {
  "..............",
  ".f.........gh.",
  "fgf.......jkj.",
  "jfjjjjjjjgjjjj",
  ".f.....gh.....",
  "jfjjjjjkjjjjjj",
  "fgf.gh........",
  "jfjjkjjjjjjjjj",
  ".f............",
  "jjjjjjjjjjjjjj",
})

-- Corista muto: il corista incappucciato con la bocca cucita, e le tre note che partono da sole.
def("corista_muto", { A = "silk", B = "flesh", C = "gold" }, {
  "....bbbbbb....",
  "...bcddddcb...",
  "..bcdeeeeccb..",
  "..bdefffffcb..",
  "..bdefxfxfcb..",
  "..bdefffffcb..",
  "..bdefxxxfcb..",
  "..bdcfffffcb..",
  ".bcdcccccccb..",
  ".bdcccccccccb.",
  "bbbbbbbbbbbbb.",
  "...k...k...k..",
  "..jj..jj..jj..",
})

-- Eco di pietra: la lastra di pietra e i cerchi dell'eco, viola, che si moltiplicano.
def("eco_di_pietra", { A = "stone", B = "purple" }, {
  ".g..........g.",
  "..g...ff...g..",
  ".g..f....f..g.",
  "...f.bbbb.f...",
  "...fbcddcbf...",
  "....bcdccb....",
  "....bcdccb....",
  "....bcccab....",
  "....bcccab....",
  "...bbbbbbbb...",
  "..bccccccccb..",
  "..aaaaaaaaaa..",
})

-- Ottava alta: la nota acuta con la parentesi tratteggiata dell'ottava sopra.
def("ottava_alta", { A = "silver", B = "gold" }, {
  ".ffff.........",
  ".f..f.g.g.g.gh",
  ".ffff........g",
  ".f..f.........",
  ".ffff....d....",
  ".........dc...",
  ".........c....",
  ".........c....",
  ".......bcc....",
  "......bdcc....",
  "......bccb....",
  ".......bb.....",
})

-- Coda lunga: il segno della coda con il lungo strascico che si allontana.
def("coda_lunga", { A = "lilac", B = "silver" }, {
  "....bc........",
  "..bbcdbb......",
  ".bc.cd.cb.....",
  "bc..cd..cb....",
  "bdddddddddb...",
  "bc..cd..cbffg.",
  ".bc.cd.cb...fg",
  "..bbcdbb.....g",
  "....bc......f.",
  "..........gf..",
  "........gf....",
  ".....ggf......",
})

-- Marea: la luna sopra le onde, e il lampo che ci si specchia.
def("marea", { A = "water", B = "silver", C = "lightning" }, {
  "....fff.......",
  "...fgh........",
  "..fgh.....l...",
  "..fgh....lk...",
  "..fgh...lkk...",
  "...fgh....k...",
  "....fff..k....",
  "..............",
  ".bcd...bcd....",
  "bcddb.bcddb.bc",
  "ccccdbcccdbccc",
  "bbbbbbbbbbbbbb",
})

-- Grande organo: la facciata d'organo con le canne d'oro e la cassa scura.
def("grande_organo", { A = "gold", B = "darkwood" }, {
  "......d.......",
  "....d.dc.d....",
  "..d.dcdcbdc.d.",
  "..dcdcdcbdcbdc",
  "dcdcdcdcbdcbdc",
  "dcdxdxdxbdxbdx",
  "dcdcdcdcbdcbdc",
  "eeeeeeeeeeeeee",
  "efhgggggggggfe",
  "eggxgxgxgxgxfe",
  "efffffffffffee",
  "eeeeeeeeeeeeee",
})

-- Coro infinito: tre coristi incappucciati di seta bianca sotto l'aureola che non finisce.
def("coro_infinito", { A = "silk", B = "holy", C = "flesh" }, {
  ".hgh..........",
  ".bcb..........",
  "bckcb.........",
  "bkxkb..hg.....",
  "bckcb..bb.....",
  ".bcb..bkkb.hg.",
  "bcdcb..bb..kk.",
  "bcdcb.bcdb.bcg",
  "bcdcb.bcdb.bck",
  "bcccb.bccb.ccc",
  "abbba.abba.abb",
})

-- Partitura perduta: la vecchia partitura arrotolata, le note sbiadite e il bordo bruciato.
def("partitura_perduta", { A = "oldpaper", B = "gold", C = "ash" }, {
  ".fg.........fg",
  "fhgbbbbbbbbbgh",
  ".fgdddddddddg.",
  "..bdjkjjkjjcb.",
  "..bdccccccccb.",
  "..bdjjkjjjkcb.",
  "..bdccccccccb.",
  "..bdjkjjcjjcb.",
  "..bdcccccjikj.",
  "..bdcccjikj...",
  "..bbjikj......",
  "..ij..........",
})

-- Bacchetta del maestro: la bacchetta d'oro con la gemma in cima e la scia di stelle.
def("bacchetta_del_maestro", { A = "gold", B = "red" }, {
  "..........fgf.",
  "..y.......ghf.",
  ".yyy.....bfgf.",
  "..y.....bd....",
  "........dc....",
  ".......dc.....",
  "...y..dc......",
  "..yyydc.......",
  "...ydc........",
  "....dc........",
  "...bcb........",
  "..bcb.........",
  "..bb..........",
})

-- Campana d'oro: la campana d'oro che splende, coi raggi.
def("campana_d_oro", { A = "gold", B = "holy" }, {
  "f......f.....f",
  ".f....bb....f.",
  "..f..bdcb..f..",
  ".....bdcb.....",
  "....bdcccb....",
  "....bdcccb....",
  "...bdcccccb...",
  "ff.bdcccccb.ff",
  "..bdcccccccb..",
  ".bbbbbbbbbbbb.",
  "......bc......",
  "..f..f..f..f..",
})

-- Silenzio d'oro: la pausa di semiminima d'oro, ferma nel cerchio del tempo sospeso.
def("silenzio_d_oro", { A = "gold", B = "silver" }, {
  "....ffffff....",
  "..ff..cd..ff..",
  ".f.....cd...f.",
  ".f.....cdd..f.",
  "f.....cdd....f",
  "f....cdd.....f",
  "f.....cd.....f",
  "f......cd....f",
  ".f....cdc...f.",
  ".f...cd.....f.",
  "..ff..cd..ff..",
  "....ffffff....",
})

-- Fiamma eterna: la fiamma bianca e d'oro nella coppa d'oro, che non si spegne.
def("fiamma_eterna", { A = "holy", B = "gold", C = "fire" }, {
  "......c.......",
  ".....cd.......",
  ".....cdc......",
  "....cddc.c....",
  "...cdwdcdc....",
  "...cdwwdcc....",
  "...kcdwdck....",
  "..fhhhhhhhgf..",
  "...fgggggff...",
  "....fgggff....",
  ".....fgff.....",
  "....ffffff....",
  "...eeeeeeee...",
})

-- Manoscritto: il vecchio libro rosso aperto con la penna d'oca.
def("manoscritto", { A = "oldpaper", B = "red", C = "silk" }, {
  "...........kl.",
  "..........kl..",
  ".........kl...",
  "........kl....",
  ".ffffff.lfff..",
  "fbdddddfdddbf.",
  "fbdxdxdfdxdbf.",
  "fbdddddfdddbf.",
  "fbdxdxdfdxxbf.",
  "fbcccccfcccbf.",
  "ffffffffffffff",
  ".eeeeeeeeeeee.",
})

return D
