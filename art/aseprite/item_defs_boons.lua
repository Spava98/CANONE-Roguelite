-- Reliquie dei Timbri nate dai doni (contorno nel colore della rarità): un disegno per oggetto.
-- Ottoni = fuoco, Organo = fulmini, Archi = sanguinamento, Legni = veleno, Percussioni = stordimento, Coro = Segno.
-- I doni non ci sono più (docs/plan/doni-in-oggetti.md): ogni disegno diventa l'icona della reliquia nata dal dono.
-- I doni fusi in altri oggetti o scartati non hanno una reliquia: il loro disegno resta qui ma non entra nell'atlante.
local RELIC_OF = {
  ottoni_squillo = "squillo",
  ottoni_fiammata = "fiammata",
  ottoni_eco_ardente = "eco_ardente",
  ottoni_rogo = "rogo",
  ottoni_tromba = "tromba_di_guerra",
  organo_registro = "registro_pieno",
  organo_pedaliera = "pedaliera",
  organo_canne_d_eco = "canne_d_eco",
  organo_tutti = "tutti",
  archi_pizzicato = "pizzicato",
  archi_glissando = "glissando",
  archi_arcata = "arcata",
  archi_sforzando = "sforzando",
  archi_spiccato = "spiccato",
  legni_oboe = "ancia_d_oboe",
  legni_flautato = "flautato",
  legni_canna = "canna",
  legni_corale = "corale_dei_legni",
  legni_radice = "radice",
  legni_muschio = "muschio",
  perc_grancassa = "grancassa",
  perc_piatti = "piatti",
  perc_rintocco = "rintocco",
  coro_canto = "canto",
  coro_kyrie = "kyrie",
  coro_salmodia = "salmodia",
  duo_saetta = "saetta",
  duo_cauterio = "cauterio",
  duo_linfa_rossa = "linfa_rossa",
  duo_processione = "processione",
  duo_inno = "inno",
  duo_fumo_acre = "fumo_acre",
  duo_lacrimosa = "lacrimosa"
}
local D = {}
local function def(k, pal, rows)
  if RELIC_OF[k] then D["relic:" .. RELIC_OF[k]] = { pal = pal, rows = rows } end
end

-- ── Ottoni ──────────────────────────────────────────────────────────────

-- Squillo: la tromba d'ottone che spara una vampata dalla campana.
def("ottoni_squillo", { A = "brass", B = "fire" }, {
  ".........bb...",
  "........bdcbf.",
  "bb.....bdccbgf",
  "bcbbbbbbdccbhg",
  "bdddddddcccbhh",
  "bcbbbbbbbccbhg",
  "bb.....bbccbgf",
  "........bbbbf.",
})

-- Fiammata: la scia di fuoco dello scatto, come una cometa.
def("ottoni_fiammata", { A = "fire", B = "brass" }, {
  "..........bb..",
  ".........bddb.",
  "........bdwdb.",
  ".......bcddcb.",
  "......bcdccb..",
  ".....bcdccb...",
  "....bccdcb....",
  "...bccccb.....",
  "..bcccbb......",
  ".bccb.........",
  ".bb...........",
})

-- Eco ardente: la fiamma viva e i suoi due echi viola che la seguono.
def("ottoni_eco_ardente", { A = "fire", B = "lilac" }, {
  "..........c...",
  ".........cd...",
  "...g.....cdc..",
  "..gh....cddc..",
  "..ghg...cdwdc.",
  ".gh.g..cdwwdc.",
  ".g..f..cddddc.",
  "..ff.g..cddc..",
  "......f..cc...",
  "....f.........",
})

-- Fanfara: due trombe incrociate col drappo, e le fiamme in cima.
def("ottoni_fanfara", { A = "brass", B = "red", C = "fire" }, {
  "bb..j....j..bb",
  "bcb.jk..jk.bcb",
  ".bcbkl..lkbcb.",
  "..bcb....bcb..",
  "...bcb..bcb...",
  "....bcbbcb....",
  ".....bccb.....",
  "....bcbbcb....",
  "...bcfffgcb...",
  "..bcbghhgbcb..",
  ".bcb.fggf.bcb.",
  "bdb...ff...bdb",
})

-- Brace viva: il tizzone nero spaccato, rosso vivo dentro.
def("ottoni_brace", { A = "ash", B = "ember" }, {
  ".......h......",
  "......h.......",
  "....bbbbbb....",
  "..bbcgfgccbb..",
  ".bcdfghgfcccb.",
  ".bcfghwhgfccb.",
  "bdcgfhhgfgfcab",
  "bcfgfgggfhgcab",
  ".bcfhgfgfgfab.",
  "..bbcfgfccbb..",
  "....bbbbbb....",
})

-- Rogo: la catasta di ceppi con la fiamma alta.
def("ottoni_rogo", { A = "wood", B = "fire" }, {
  "......f.......",
  ".....fgf......",
  "....fghgf.....",
  "...fghhhgf....",
  "..fghhwhhgf...",
  "..fghwwwhgf...",
  "...fghwhgf....",
  ".bcbbbbbbbcb..",
  "bdccbdcdbccdb.",
  ".bbcdcbcdcbb..",
  "bdcbbbbbbbcdb.",
  ".bb.......bb..",
})

-- Tempra: l'incudine col lingotto rovente e il martello.
def("ottoni_tempra", { A = "iron", B = "fire", C = "wood" }, {
  "........bbbb..",
  "........bdcb..",
  "........bbbb..",
  ".........jk...",
  "..fghhgf.jk...",
  "bbbbbbbbbbbb..",
  "bddddddddddcbb",
  ".bccccccccccb.",
  "...bccccccb...",
  "....bccccb....",
  "...bccccccb...",
  "..bbbbbbbbbb..",
})

-- Tromba di guerra: il corno ricurvo da battaglia, con l'anello di fuoco attorno.
def("ottoni_tromba", { A = "bone", B = "brass", C = "fire" }, {
  "..k.....k.....",
  ".k.........k..",
  "k....bb.....k.",
  "....bdcb......",
  "k..bdccb.....k",
  "..bdccb.......",
  ".bdcfb........",
  ".bdcfb........",
  ".bdccb.....fh.",
  "..bdccbbbbbfh.",
  "k..bbcccccfhgk",
  ".k...bbbbbbf..",
  "..k.....k.....",
})

-- ── Organo ──────────────────────────────────────────────────────────────

-- Registro pieno: il pomello del registro d'organo tirato fuori, con la scintilla.
def("organo_registro", { A = "wood", B = "bone", C = "lightning" }, {
  ".......l......",
  "......lkl.....",
  ".......l......",
  "....ffff......",
  "...fhhggf.....",
  "...fgxggf.....",
  "...fggggf.....",
  "....ffff......",
  ".....cd.......",
  ".bbbbcdbbbb...",
  ".bdddcdddcb...",
  ".bdcccccccb...",
  ".aaaaaaaaaa...",
})

-- Pedaliera: i tasti di legno della pedaliera e la saetta che parte dal fondo.
def("organo_pedaliera", { A = "darkwood", B = "oak", C = "lightning" }, {
  ".......l......",
  "......ll......",
  ".....ll.......",
  "....lllll.....",
  ".......l......",
  "......l.......",
  "fgffgffgffgff.",
  "fhgfhgfhgfhgf.",
  "fhgfhgfhgfhgf.",
  "fggfggfggfggf.",
  "bbbbbbbbbbbbb.",
  "aaaaaaaaaaaaa.",
})

-- Canne d'eco: tre canne d'argento e le saette dell'eco che saltano tra le bocche.
def("organo_canne_d_eco", { A = "silver", B = "darkwood", C = "lightning" }, {
  "...k....dc....",
  "..k.l...dc..dc",
  "dc...l.ldc..dc",
  "dc....l.dck.dc",
  "dc......dc.ldc",
  "dc......dc..dc",
  "dx......dx..dx",
  "dc......dc..dc",
  "dc......dc..dc",
  "eeeeeeeeeeeeee",
  "ffffffffffffff",
})

-- Tutti: la tastiera a due manuali con la saetta che corre su tutti i tasti.
def("organo_tutti", { A = "bone", B = "darkwood", C = "lightning" }, {
  "..l......l....",
  ".lkl....lkl...",
  "l..kl..lk..l..",
  "....kllk......",
  "eeeeeeeeeeeeee",
  "dxdxddxdxdxddf",
  "dxdxddxdxdxddf",
  "ddddddddddddde",
  "eeeeeeeeeeeeee",
  "cxcxccxcxcxccf",
  "ccccccccccccce",
  "eeeeeeeeeeeeee",
})

-- Conduttore: la bobina di rame avvolta e la saetta che la attraversa.
def("organo_conduttore", { A = "copper", B = "iron", C = "lightning" }, {
  "............l.",
  "...........lk.",
  "....fffff.lk..",
  "...bcdcdcbk...",
  "...bdcdcdbl...",
  "...bcdcdcb....",
  "...bdcdcdb....",
  "..lbcdcdcb....",
  ".lkbdcdcdb....",
  "lk.fffffff....",
  "k...e...e.....",
  "....e...e.....",
})

-- Alta tensione: il cartello giallo col fulmine.
def("organo_tensione", { A = "#ffd030", B = "shadow" }, {
  "......bb......",
  ".....bddb.....",
  ".....bdcb.....",
  "....bdcfcb....",
  "....bdffcb....",
  "...bdcffccb...",
  "...bdfffffb...",
  "..bdcccffccb..",
  "..bdccffcccb..",
  ".bdcccfcccccb.",
  ".bbbbbbbbbbbb.",
})

-- Scintilla: le due sfere di rame e la scintilla che salta dall'una all'altra.
def("organo_scintilla", { A = "copper", B = "iron", C = "lightning" }, {
  "..............",
  ".bbb......bbb.",
  "bcddb.....bdcb",
  "bdcdb.l...bdcb",
  "bcccbklkl.bccb",
  ".bbb.l..lkbbb.",
  "..f.......f...",
  "..f.......f...",
  "..f.......f...",
  ".fgf.....fgf..",
  "eeeee...eeeee.",
})

-- Risonanza: il cristallo che vibra al centro dei cerchi, e la saetta che parte.
def("organo_risonanza", { A = "crystal", B = "gold", C = "lightning" }, {
  "....kkkkkk....",
  "..kk......kk..",
  ".k....dc....k.",
  ".k...dccb...k.",
  "k...dcccbb...k",
  "k...dcwcbb...k",
  "k...dccbb..l.k",
  ".k...dcb..lk..",
  ".k....b..lk.k.",
  "..kk....lk.k..",
  "....kkkkkk....",
})

-- ── Archi ───────────────────────────────────────────────────────────────

-- Pizzicato: il dito che pizzica la corda tesa, e la goccia di sangue.
def("archi_pizzicato", { A = "flesh", B = "gut", C = "blood" }, {
  ".....bbb......",
  "....bdccb.....",
  "....bdccb.....",
  "....bdccb.....",
  "....bdccb.....",
  "...bbdccbb....",
  "..bcdcccccb...",
  "..bccdccccb...",
  "...bcccccb....",
  "ff..bbbbb...ff",
  "..ffhhhhhhff..",
  ".........j....",
  "........jkj...",
  "........jjj...",
})

-- Glissando: la linea rossa che scivola sulle corde, con la freccia.
def("archi_glissando", { A = "red", B = "gut" }, {
  "..........cdh.",
  "........ccdh..",
  "......ffccd...",
  ".....f.bcd....",
  "....f..bc.....",
  "...f..bc......",
  "..f..bc...b...",
  ".f..bc...bcb..",
  "...bc....bdb..",
  "..bc......b...",
  ".bc...b.......",
  "bc...bcb......",
  ".....bdb......",
  "......b.......",
})

-- Arcata: l'archetto di legno e crine che disegna l'arco del colpo.
def("archi_arcata", { A = "wood", B = "horsehair", C = "red" }, {
  "....kkkkk.....",
  "..kk.....k....",
  ".k........b...",
  "k........bd...",
  "........bdh...",
  ".......bdgh...",
  "......bdgh....",
  ".....bdgh.....",
  "....bdgh......",
  "...bdgh.......",
  "..bdfh........",
  ".bcff.........",
  ".bb...........",
})

-- Sforzando: l'accento > rosso e affilato, con lo sfregio.
def("archi_sforzando", { A = "red", B = "blood" }, {
  "bc............",
  ".bdc..........",
  "...bdc........",
  ".....bdc......",
  ".......bdc....",
  ".........bdcc.",
  ".......bdcc...",
  ".....bdcc.....",
  "...bdcc.......",
  ".bdcc.........",
  "bcc....f.f.f..",
  "......f.f.f...",
})

-- Vibrato: la corda che ondeggia, e la scintilla del critico.
def("archi_vibrato", { A = "red", B = "gut" }, {
  "fg........y...",
  "fg.......yyy..",
  ".fg.......y...",
  "..fg..........",
  "..fg.bc.......",
  ".fg.bd.c......",
  "fg.bd..cb..bc.",
  "fg.d....cbbd.c",
  ".fg......dd...",
  "..fg..........",
  "..fg..........",
  ".fg...........",
})

-- Spiccato: la punta dell'archetto che rimbalza sulla corda, e gli schizzi.
def("archi_spiccato", { A = "red", B = "horsehair", C = "wood" }, {
  ".........jk...",
  "........jk....",
  ".......jk.....",
  "......jk......",
  ".....jkf......",
  "....jkfg......",
  "...d.fg..d....",
  "..d..fg...d...",
  "..d.fg....d...",
  "...dfg...d....",
  "ffffffffffffff",
  ".b...b...b....",
})

-- Legato: la legatura rossa che tiene insieme due gocce di sangue.
def("archi_legato", { A = "red", B = "blood" }, {
  "..bccccccccb..",
  ".bd........db.",
  "bd..........db",
  "c............c",
  "..f........f..",
  ".fgf......fgf.",
  ".fhg......fhg.",
  "fhggf....fhggf",
  "fgggf....fgggf",
  ".fff......fff.",
})

-- Martellato: il martelletto rosso che batte la corda e la fa scattare.
def("archi_martellato", { A = "red", B = "iron", C = "wood" }, {
  "..bbbbbb......",
  ".bdcccccb.....",
  ".bdcccccb.....",
  "..bbbbbb......",
  "....jk........",
  ".....jk.......",
  "......jk......",
  "..y....jk.....",
  ".yyy....jk....",
  "..y......jk...",
  "ffffffffffffff",
  "..............",
})

-- ── Legni ───────────────────────────────────────────────────────────────

-- Ancia d'oboe: la doppia ancia legata e la goccia di veleno che stilla.
def("legni_oboe", { A = "sap", B = "wood", C = "poison" }, {
  "......dc......",
  "......dc......",
  ".....bdcb.....",
  ".....bdcb.....",
  ".....fggf.....",
  ".....fhgf.....",
  ".....fggf.....",
  ".....fhgf.....",
  "......ef......",
  "......ef.k....",
  "......ef.jk...",
  "......ef.jj...",
})

-- Flautato: il flauto dolce di legno e la nuvoletta verde che ne esce.
def("legni_flautato", { A = "wood", C = "green" }, {
  "..........kk..",
  ".........kllk.",
  "........kljk..",
  ".......bdkk...",
  "......bdcb....",
  ".....bdxb.....",
  "....bdcb......",
  "...bdxb.......",
  "..bdcb........",
  ".bdxb.........",
  ".bcb..........",
  "bcb...........",
  "bb............",
})

-- Canna: le canne verdi palustri con le foglie.
def("legni_canna", { A = "leaf", B = "moss" }, {
  "..d......d....",
  "..dc.f...dc...",
  "..dc.fg..dc...",
  "..bb..fg.bb...",
  "..dc...f.dc...",
  ".fdc.....dc...",
  "fgdc.....bb.g.",
  "..bb.....dcgf.",
  "..dc.....dc...",
  "..dc.....dc...",
  ".ggggggggggggg",
})

-- Corale: il flauto di Pan di canne, con la foschia verde attorno.
def("legni_corale", { A = "oak", C = "poison" }, {
  "k...........k.",
  "..dcdcdcdcdc..",
  "..xcxcxcxcxc..",
  "..dcdcdcdcdc..",
  "k.dcdcdcdcdc.k",
  "..bbbbbbbbbb..",
  "..dcdcdcdcdc..",
  "...dcdcdcdc...",
  "....dcdcdc....",
  ".k....dcdc..k.",
  "........dc....",
})

-- Radice: la radice nodosa che affonda nel terreno.
def("legni_radice", { A = "wood" }, {
  ".....bccb.....",
  ".....bdcb.....",
  ".....bdcb.....",
  "....bdcccb....",
  "...bdcbbccb...",
  "..bdcb..bccb..",
  "..dcb.bc..bcb.",
  ".dcb..dcb..bc.",
  ".cb..dcb....c.",
  "c...dc.b...c..",
  "...c...c......",
})

-- Germoglio: il germoglio verde che spunta dal terriccio.
def("legni_germoglio", { A = "leaf", B = "wood" }, {
  "..bb.....bb...",
  ".bdcb...bdcb..",
  ".bdccb.bdccb..",
  "..bdccbcccb...",
  "...bbccbbb....",
  ".....bcb......",
  ".....bcb......",
  "..ffffffffff..",
  ".fgghgghgghgf.",
  ".fggggggggggf.",
  "..eeeeeeeeee..",
})

-- Muschio: il sasso coperto di muschio verde, coi germogli che curano.
def("legni_muschio", { A = "stone", B = "moss" }, {
  "......w.......",
  ".....www......",
  "......w.......",
  "..h..h...h....",
  ".hgfhgf.hgf...",
  "fhgggfgfhggf..",
  "fggfgggfggfgf.",
  "bcfgfccfgfccb.",
  "bdccccccccccb.",
  "bccccccccccab.",
  ".aaaaaaaaaaa..",
})

-- Linfa: il ramo che stilla la goccia di linfa dorata.
def("legni_linfa", { A = "sap", B = "wood", C = "leaf" }, {
  "eeeeeeeeeeeee.",
  "fggggggggggfe.",
  ".eeeeeceeeeek.",
  "......c....kjk",
  "......c.......",
  ".....bdb......",
  ".....bdb......",
  "....bdccb.....",
  "...bdccccb....",
  "...bdwcccb....",
  "....bdccb.....",
  ".....bbb......",
})

-- ── Percussioni ─────────────────────────────────────────────────────────

-- Rullo: il rullante con le bacchette incrociate.
def("perc_rullo", { A = "red", B = "bone", C = "wood" }, {
  ".jk.......kj..",
  "..jk.....kj...",
  "...jk...kj....",
  "....jk.kj.....",
  ".fffffjkffff..",
  "fhhhhkjjkhhgf.",
  "bcfgkj.ffgfcb.",
  "bdcckcdcccccb.",
  "bdcdcdcdcdccb.",
  "bdccccccccccb.",
  ".ffffffffffff.",
})

-- Timpano: il colpo di timpano che si allarga in un'onda d'urto, con le stelline.
def("perc_timpano", { A = "bronze", B = "bone", C = "silver" }, {
  "..y.......y...",
  ".yyy.....yyy..",
  "..y.......y...",
  "...kkkkkkk....",
  ".kk.......kk..",
  "k..ffffff...k.",
  "..fhhggggf....",
  "..bcdccccb....",
  "...bcdccb.....",
  "....bbbb......",
})

-- Grancassa: la grancassa vista davanti, grande e tonda, col battente.
def("perc_grancassa", { A = "wax", B = "red", C = "wood" }, {
  "...ffffffff...",
  "..fbbbbbbbbf..",
  ".fbddddccccbf.",
  "fbddccccccccbf",
  "fbdcccccccccbf",
  "fbdcccccccccbf",
  "fbccccccccccbf",
  "fbcccccccccabf",
  ".fbcccccccabf.",
  "..fbbbbbbbbf..",
  "...ffffffffjk.",
  "..........jk..",
  ".........jj...",
})

-- Piatti: i due piatti d'oro che si scontrano.
def("perc_piatti", { A = "gold" }, {
  "..bbbbbbb.....",
  ".bdddccccb....",
  "bdcccxccccb...",
  ".bbcccccbb....",
  "...bbbbb..y...",
  "........yyy...",
  "...bbbbb..y...",
  ".bbcccccbb....",
  "bdcccxccccb...",
  ".bdccccccb....",
  "..bbbbbbb.....",
})

-- Battente: il battente di legno con la testa dura e la stellina dello stordimento.
def("perc_battente", { A = "wood", B = "red" }, {
  "........ffff..",
  ".......fhgggf.",
  ".......fggggf.",
  ".......fggggf.",
  "........ffff..",
  ".......cd.....",
  "......cd......",
  ".....cd...y...",
  "....cd...yyy..",
  "...cd.....y...",
  "..cd..........",
  ".bb...........",
})

-- Rintocco: il gong di bronzo appeso, coi cerchi del colpo.
def("perc_rintocco", { A = "bronze", B = "wood" }, {
  "ffffffffffffff",
  "e....a..a....e",
  "e...bbbbbb...e",
  "e..bcddcccb..e",
  "e.bcdbbbbccb.e",
  "e.bdb.dc.bcb.e",
  "e.bdb.cc.bcb.e",
  "e.bcdbbbbccb.e",
  "e..bccccccb..e",
  "e...bbbbbb...e",
  "e............e",
  "ee..........ee",
})

-- Ostinato: la spirale del capogiro con le stelline che girano.
def("perc_ostinato", { A = "bronze", B = "gold" }, {
  "...f..........",
  "..fhf.cccc....",
  "...fcc....c...",
  "...c..ccc..c..",
  "..c..c...c.c..",
  "..c.c..c.c.c..",
  "..c.c...cc.c..",
  "..c..c....c...",
  "...c..cccc..f.",
  "....c......fhf",
  ".....cccccc.f.",
})

-- Cassa: la cassa di legno (cajón) col cuore che batte.
def("perc_cassa", { A = "wood", B = "bronze", C = "red" }, {
  ".bbbbbbbbbbbb.",
  ".bddddddddddb.",
  ".bdcccccccccb.",
  ".bdcjj.jjcccb.",
  ".bdjkkjkkjccb.",
  ".bdjkkkkkjccb.",
  ".bdcjkkkjcccb.",
  ".bdccjkjccccb.",
  ".bdcccjcccccb.",
  ".bdcccccccccb.",
  ".bbbbbbbbbbbb.",
  ".f..........f.",
})

-- ── Coro ────────────────────────────────────────────────────────────────

-- Canto: la bocca che canta e il Segno che vola verso il nemico.
def("coro_canto", { A = "flesh", B = "lilac" }, {
  ".....bbbb.....",
  "...bbcddcbb...",
  "..bcdccccccb..",
  "..bdxxcccxxb..",
  "..bdcccccccb..",
  "..bdccxxxccb..",
  "..bcccxzxccb..",
  "...bccxxxcb...",
  "....bbcccb..f.",
  "...........fhf",
  "..........fhgf",
  "...........ff.",
})

-- Eco di passi: le impronte dei passi, ognuna col suo Segno.
def("coro_passi", { A = "silk", B = "lilac" }, {
  "..bb..........",
  ".bdcb.........",
  ".bccb.f.......",
  "..bb.fhf......",
  ".bcb..f..bb...",
  "........bdcb..",
  "........bccb.f",
  ".........bb.fh",
  "........bcb..f",
  "..bb..........",
  ".bdcb.f.......",
  ".bccb.fh......",
  "..bb..f.......",
})

-- Polifonia: tre righe di note viola che cantano insieme, a altezze diverse.
def("coro_polifonia", { A = "purple", B = "gold" }, {
  "........f.....",
  "........f.....",
  "........f....d",
  "...b....f....d",
  "...b....f....d",
  "...b....f....d",
  "...b....f....d",
  "...b.efgf....d",
  "...b.eeff....d",
  "bbcb.........d",
  "aabb......ccdd",
  "..........bbcc",
})

-- Responsorio: sei note in cerchio attorno al centro.
def("coro_responsorio", { A = "purple", B = "silk" }, {
  "......d.......",
  ".....bc.......",
  ".d...........d",
  "bc..........bc",
  "......ff......",
  ".....fhgf.....",
  ".....fggf.....",
  "......ff......",
  "d............d",
  "bc..........bc",
  "......d.......",
  ".....bc.......",
})

-- Antifona: il libro dei canti aperto, col nastro viola.
def("coro_antifona", { A = "silk", B = "purple", C = "paper" }, {
  ".kkkkkk.kkkkkk",
  "jllllllklllllj",
  "jlxlxlljlxlxlj",
  "jlllllljlllllj",
  "jlxxlxljlxxllj",
  "jlllllljlllllj",
  "jlxlxlljlxlxlj",
  "jkkkkkkjkkkkkj",
  "bbbbbbbfbbbbbb",
  ".......f......",
  "......fg......",
  "......g.f.....",
})

-- Cantoria: il balcone del coro con la balaustra di legno e le note che ne escono.
def("coro_cantoria", { A = "wood", B = "silk", C = "gold" }, {
  "..k....k...k..",
  ".jk...jk..jk..",
  "..............",
  "bbbbbbbbbbbbbb",
  "bddddddddddddb",
  "bcbcbcbcbcbcbb",
  "bcbcbcbcbcbcbb",
  "bcbcbcbcbcbcbb",
  "bbbbbbbbbbbbbb",
  ".bcb......bcb.",
  ".bcb......bcb.",
})

-- Salmodia: il salterio viola con la croce d'oro e il cuore che cura.
def("coro_salmodia", { A = "purple", B = "gold", C = "red" }, {
  "..........jj..",
  ".........jkkj.",
  ".........jkkj.",
  "..........jj..",
  "fbbbbbbbbbbb..",
  "fbdddddddddb..",
  "fbdcccgccccb..",
  "fbdccghgcccb..",
  "fbdcccgccccb..",
  "fbdcccgccccb..",
  "fbcccccccccb..",
  "fbbbbbbbbbbb..",
  "ffffffffffff..",
})

-- Kyrie: il Segno che si spezza ed esplode in luce.
def("coro_kyrie", { A = "lilac", B = "holy" }, {
  "e.....e.....e.",
  ".e....e....e..",
  "..e..bcb..e...",
  ".....bdcb.....",
  "....bdcccb....",
  "eee.bdcwcb.eee",
  "....bdcccb....",
  ".....bdcb.....",
  "..e..bcb..e...",
  ".e....e....e..",
  "e.....e.....e.",
})

-- ── Duetti ──────────────────────────────────────────────────────────────

-- Saetta incandescente: il fulmine che brucia, bianco dentro e arancio fuori.
def("duo_saetta", { A = "fire", B = "lightning" }, {
  "........cccc..",
  ".......cggc...",
  "......cggc....",
  ".....cghc.....",
  "....cghhccc...",
  "...ccccghc....",
  ".....cghc.....",
  "....cghc......",
  "...cggc.......",
  "..cgc.........",
  ".cc...........",
})

-- Cauterio: il ferro rovente col manico di legno e la goccia di sangue.
def("duo_cauterio", { A = "iron", B = "fire", C = "blood", D = "wood" }, {
  "...........fg.",
  "..........fhg.",
  ".........bfgf.",
  "........bd....",
  ".......bd.....",
  "......bd......",
  ".....bd.......",
  "....mn........",
  "...mn.....j...",
  "..mn.....jkj..",
  ".mn......jjj..",
  ".m............",
})

-- Tuono: la nuvola di temporale, il fulmine e le stelline del colpo.
def("duo_tuono", { A = "smoke", B = "lightning" }, {
  "...bbbb.......",
  "..bcddcbbb....",
  ".bcddcccccb...",
  "bcdccccccccb..",
  "bccccccccccab.",
  ".aaaaaagaaaa..",
  ".y....gg....y.",
  "yyy..gg....yyy",
  ".y..gggg....y.",
  "......gg......",
  ".....gg.......",
  "....g.........",
})

-- Linfa rossa: la goccia di linfa rossa che cola dalla foglia avvelenata.
def("duo_linfa_rossa", { A = "blood", B = "poison" }, {
  "...ffff.......",
  "..fhggff......",
  ".fhgfggf......",
  ".fgfggff......",
  "..ffgfe.......",
  "....fe........",
  ".....c........",
  ".....c........",
  "....bdb.......",
  "...bdccb......",
  "...bdwcb......",
  "...bdccb......",
  "....bbb.......",
})

-- Processione: lo stendardo viola della processione sull'asta, che fa tremare la terra.
def("duo_processione", { A = "purple", B = "gold", C = "stone" }, {
  "......ff......",
  "......gf......",
  "..fffffffff...",
  "..bddddddcb...",
  "..bdcgggccb...",
  "..bdcghgccb...",
  "..bdccgcccb...",
  "..bdccccccb...",
  "...bcb.bcb....",
  "......ef......",
  "......ef......",
  "..k...ef...k..",
  ".k.kkkeekkk.k.",
})

-- Inno elettrico: la nota il cui gambo è una saetta.
def("duo_inno", { A = "purple", B = "lightning" }, {
  "........gg....",
  ".......gg.h...",
  "......gg...h..",
  ".....ggggg....",
  "........g.....",
  ".......g......",
  "..bbb.g.......",
  ".bdcbg........",
  ".bccb.........",
  "..bb..........",
})

-- Fumo acre: la nuvola di fumo verde che esce dal fuoco.
def("duo_fumo_acre", { A = "poison", B = "fire", C = "smoke" }, {
  "...bb...bb....",
  "..bdcb.bdcb...",
  ".bdccbbdcccb..",
  "bdccccccccccb.",
  "bcccdcccdcccb.",
  ".bccccccccb...",
  "..bbccccbb....",
  "....kj.k......",
  "...f.k.j......",
  "..fgf...f.....",
  ".fghgf.fgf....",
  ".fhhgffghgf...",
  "..ffffffff....",
})

-- Lacrimosa: la lacrima di sangue col Segno lilla sopra.
def("duo_lacrimosa", { A = "blood", B = "lilac" }, {
  "......f.......",
  ".....fhf......",
  "......f.......",
  "......c.......",
  ".....bdb......",
  ".....bdb......",
  "....bdccb.....",
  "...bdwcccb....",
  "...bdccccb....",
  "...bdccccb....",
  "....bcccb.....",
  ".....bbb......",
})

return D
