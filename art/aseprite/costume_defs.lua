-- Costumi delle reliquie: come in un roguelite d'oggetti, alcune reliquie si vedono addosso all'eroe.
-- Cinque slot (testa, viso, collo, petto, schiena): per slot vale l'ultima reliquia raccolta.
-- Ogni costume ha una o più parti { at = punto d'aggancio (hero_schedule.lua), dx, dy, rows, rows2? }:
-- rows2 sono le righe dei fotogrammi dispari (fiamme che tremolano, ali che battono).
-- outline = false per i dettagli sul volto, che col contorno diventerebbero macchie; una parte può
-- riaccenderlo (outline = true), come il ciondolo sotto una catenina sottile.
-- La palette PAL è comune; un costume può aggiungere colori suoi in pal.

local PAL = {
  g = "#ffcf5c", G = "#c99a2a", y = "#fff2a0",            -- oro
  s = "#d8dce8", S = "#8a90a8",                            -- argento
  w = "#ffffff", k = "#14101e", l = "#c8c8d8",
  r = "#e04050", R = "#8a2030", p = "#ff9de0",
  b = "#6ab0ff", B = "#2b4a8a", c = "#9be7ff",
  f = "#ffb040", F = "#fff27a", h = "#ff6030",             -- fiamma
  n = "#8a5a30", N = "#5a3418",                            -- legno, cuoio
  e = "#6ad07a", E = "#2a7040",
  v = "#b896f0", V = "#5a3a90",
  t = "#9a98a0", T = "#5e5c68",                            -- pietra
  q = "#c88a4a", Q = "#7a4a20",                            -- bronzo
  i = "#e8f8ff", P = "#f0c890", O = "#c89860",             -- piume, cerotto
}

-- Specchia una metà sinistra in una riga intera (gap pixel vuoti al centro).
local function wings(half, gap)
  local out = {}
  for i, r in ipairs(half) do out[i] = r .. string.rep(".", gap) .. r:reverse() end
  return out
end

-- Canne d'organo dietro le spalle: colonne { x, da riga } su una griglia larga w, alta h.
local function pipes(w, h, cols)
  local out = {}
  for y = 0, h - 1 do
    local row = {}
    for x = 0, w - 1 do row[x + 1] = "." end
    for _, c in ipairs(cols) do
      if y >= c[2] then
        local ch = (y == c[2]) and "S" or ((y == c[2] + 2) and "k" or "s")
        if y == h - 1 then ch = "S" end
        row[c[1] + 1] = ch
      end
    end
    out[#out + 1] = table.concat(row)
  end
  return out
end

local C = {}

-- ─── Testa ──────────────────────────────────────────────────────────────
C.corona = { slot = "head", parts = { { at = "top", dx = -4, dy = -3, rows = {
  "y..yy..y",
  "gyggggyg",
  "grgbbgrg",
  "GGGGGGGG",
} } } }

C.voce_bianca = { slot = "head", outline = false, parts = { { at = "top", dx = -4, dy = -5, rows = {
  ".yyyyyy.",
  "y......y",
  ".yyyyyy.",
}, rows2 = {
  ".wyyyyy.",
  "y......y",
  ".yyyyyw.",
} } } }

C.candela = { slot = "head", parts = { { at = "top", dx = -2, dy = -6, rows = {
  "..F..",
  ".fFf.",
  "..k..",
  ".iwi.",
  ".iwi.",
  "lllll",
}, rows2 = {
  ".F...",
  ".fFf.",
  "..k..",
  ".iwi.",
  ".iwi.",
  "lllll",
} } } }

C.fiamma_eterna = { slot = "head", parts = { { at = "top", dx = -3, dy = -5, rows = {
  "..h...",
  ".hfh..",
  ".hfFh.",
  "hfFFfh",
  "hfFFfh",
}, rows2 = {
  "...h..",
  "..hfh.",
  ".hfFh.",
  "hfFFfh",
  "hfFFfh",
} } } }

C.lingua_di_fuoco = { slot = "head", outline = false, parts = { { at = "top", dx = -2, dy = -6, rows = {
  ".h.",
  "hfh",
  "fFf",
}, rows2 = {
  "..h",
  ".fh",
  "fFf",
} } } }

C.tempesta = { slot = "head", parts = { { at = "top", dx = -4, dy = -9, rows = {
  "..lll...",
  ".llllll.",
  "lSSlSSSl",
  ".SSSSSS.",
  "...F....",
  "....F...",
}, rows2 = {
  "...lll..",
  ".llllll.",
  "lSSSlSSl",
  ".SSSSSS.",
  "........",
  "........",
} } } }

C.metamorfosi = { slot = "head", outline = false, parts = { { at = "top", dx = -6, dy = -3, rows = {
  "v..........v",
  ".V........V.",
  "..V......V..",
}, rows2 = {
  ".v........v.",
  ".V........V.",
  "..V......V..",
} } } }

C.sinfonia = { slot = "head", parts = { { at = "top", dx = -5, dy = -1, rows = {
  "g.g.gg.g.g",
  "GgGgGGgGgG",
} } } }

-- ─── Viso ───────────────────────────────────────────────────────────────
C.lente = { slot = "face", outline = false, parts = { { at = "eyeR", dx = -1, dy = -1, rows = {
  "ggg.",
  "g.g.",
  "g.g.",
  "gggG",
  "...G",
} } } }

C.vetro_di_murano = { slot = "face", outline = false, parts = {
  { at = "eyeL", dx = 2, dy = 0, rows = { "kk" } },
  { at = "eyeL", dx = -1, dy = 0, rows = { "rrr", "RrR" } },
  { at = "eyeR", dx = -1, dy = 0, rows = { "bbb", "BbB" } },
} }

C.gesto_muto = { slot = "face", outline = false, parts = { { at = "mouth", dx = -4, dy = 0, rows = {
  "SllllllllS",
  ".SSllllSS.",
} } } }

C.il_silenzio = { slot = "face", outline = false, parts = {
  { at = "eyeL", dx = -2, dy = 0, rows = { "kkkkkkkkkk", ".kkkkkkkk." } },
  { at = "eyeL", dx = 0, dy = 0, rows = { "w", "c" } },
  { at = "eyeR", dx = 0, dy = 0, rows = { "w", "c" } },
} }

C.cerotto = { slot = "face", outline = false, parts = { { at = "cheek", dx = -1, dy = -1, rows = {
  "wl..",
  "wwwl",
  ".lww",
  "..lw",
} } } }

C.sangue_freddo = { slot = "face", outline = false, parts = {
  { at = "eyeL", dx = 0, dy = 2, rows = { "c", "b", "B" }, rows2 = { "b", "c", "B" } },
  { at = "eyeR", dx = 0, dy = 2, rows = { "c", "b", "B" }, rows2 = { "b", "c", "B" } },
} }

C.specchio_rotto = { slot = "face", outline = false, parts = { { at = "eyeR", dx = -1, dy = -2, rows = {
  "...k",
  "kkk.",
  "ksk.",
  "kkk.",
} } } }

C.indice_proibito = { slot = "face", outline = false, parts = { { at = "eyeL", dx = 1, dy = -2, rows = {
  ".r.",
  "rRr",
  ".r.",
}, rows2 = {
  ".p.",
  "rRr",
  ".r.",
} } } }

-- ─── Collo ──────────────────────────────────────────────────────────────
C.ancora = { slot = "neck", outline = false, parts = {
  { at = "neck", dx = -3, dy = 0, rows = { "T.....T", ".T...T." } },
  { at = "neck", dx = -2, dy = 2, outline = true, rows = {
    ".sSs.",
    "..s..",
    "s.s.s",
    ".sss.",
  } },
} }

C.obolo = { slot = "neck", outline = false, parts = {
  { at = "neck", dx = -3, dy = 0, rows = { "N.....N", ".N...N." } },
  { at = "neck", dx = -1, dy = 2, outline = true, rows = { "ggg", "gyg", "GgG" } },
} }

C.cappio_di_seta = { slot = "neck", parts = { { at = "neck", dx = -4, dy = 0, rows = {
  "rrrrrrrrr",
  "....rR...",
  "....Rr...",
  ".....r...",
} } } }

C.nastro_di_seta = { slot = "neck", parts = { { at = "neck", dx = -2, dy = 0, rows = {
  "pp.pp",
  "pPpPp",
  "pp.pp",
} } } }

C.filo_spinato = { slot = "neck", outline = false, parts = { { at = "neck", dx = -6, dy = -1, rows = {
  ".T..T..T..T.",
  "kTkTkTkTkTkT",
  "..T..T..T..T",
} } } }

C.campanello = { slot = "neck", parts = { { at = "neck", dx = -3, dy = 0, rows = {
  "rRrrrRr",
  "...g...",
  "..gyg..",
  ".GgggG.",
  "...G...",
} } } }

C.diapason_d_argento = { slot = "neck", outline = false, parts = {
  { at = "neck", dx = -3, dy = 0, rows = { "T.....T", ".T...T." } },
  { at = "neck", dx = -1, dy = 2, outline = true, rows = { "s.s", "s.s", "sss", ".S." } },
} }

C.lacrima_d_organo = { slot = "neck", outline = false, parts = {
  { at = "neck", dx = -3, dy = 0, rows = { "T.....T", ".T...T." } },
  { at = "neck", dx = -1, dy = 2, outline = true, rows = { ".b.", "bib", "bbb", ".B." },
    rows2 = { ".b.", "bwb", "bbb", ".B." } },
} }

-- ─── Petto ──────────────────────────────────────────────────────────────
C.cuore_di_pietra = { slot = "chest", parts = { { at = "chest", dx = -2, dy = -1, rows = {
  "tt.tt",
  "tlttT",
  ".tTT.",
  "..T..",
} } } }

C.cuore_di_bronzo = { slot = "chest", parts = { { at = "chest", dx = -2, dy = -1, rows = {
  "qq.qq",
  "qyqqQ",
  ".qQQ.",
  "..Q..",
} } } }

C.pelle_di_tamburo = { slot = "chest", parts = { { at = "chest", dx = -3, dy = 0, rows = {
  "lllllll",
  "rRrRrRr",
  "RrRrRrR",
  "nnnnnnn",
} } } }

C.ceralacca_rossa = { slot = "chest", parts = { { at = "chest", dx = -1, dy = -1, rows = {
  ".rr.",
  "rRRr",
  "rRpr",
  ".rr.",
} } } }

C.cristallo_di_sangue = { slot = "chest", parts = { { at = "chest", dx = -1, dy = -1, rows = {
  ".r.",
  "rpr",
  "rRr",
  ".R.",
}, rows2 = {
  ".r.",
  "rwr",
  "rRr",
  ".R.",
} } } }

C.bussola = { slot = "chest", parts = { { at = "chest", dx = 3, dy = 1, rows = {
  ".gg.",
  "gwrg",
  "gwwg",
  ".gg.",
} } } }

C.vetrata = { slot = "chest", parts = { { at = "chest", dx = -2, dy = -2, rows = {
  ".VbV.",
  "VrgeV",
  "bgygb",
  "VegrV",
  ".VbV.",
} } } }

-- ─── Schiena (dietro al corpo: si vede quello che sporge) ───────────────
C.arpa_eolia = { slot = "back", parts = { { at = "back", dx = -10, dy = -6, rows = {
  "...gg.",
  "..g..g",
  ".gs.sg",
  "g.s.sg",
  "gs.s.g",
  "gs.s.g",
  "g.s.sg",
  "gGGGGG",
} } } }

C.grande_organo = { slot = "back", parts = { { at = "back", dx = -9, dy = -13,
  rows = pipes(20, 13, { { 0, 3 }, { 2, 0 }, { 17, 0 }, { 19, 3 } }) } } }

C.coro_infinito = { slot = "back", parts = { { at = "back", dx = -9, dy = -3, rows = wings({
  "..iww",
  ".iwww",
  "iwwww",
  "iiwww",
  ".iiww",
  "..iiw",
}, 10), rows2 = wings({
  "iwww.",
  "iwwww",
  "iiwww",
  ".iiww",
  "..iiw",
  ".....",
}, 10) } } }

C.faretra = { slot = "back", parts = { { at = "back", dx = -11, dy = -5, rows = { -- Corde tese: la matassa
  "..PPP.",
  ".PO.OP",
  "PO...O",
  "rR...O",
  "rR...O",
  "PO...O",
  ".PO.OP",
  "..PPP.",
} } } }

C.zampogna = { slot = "back", parts = { { at = "back", dx = -11, dy = -8, rows = {
  "q.....",
  "Q.q...",
  "Q.Q.q.",
  "Q.Q.Q.",
  ".QQ.Q.",
  "..QQQ.",
  "..rRr.",
  ".rRrRr",
  "rRrRrR",
  "rRrRrR",
  ".rRrR.",
  "..rr..",
} } } }

C.tromba_d_argento = { slot = "back", parts = { { at = "back", dx = -11, dy = -2, rows = {
  "s.....",
  "ss....",
  "sSssss",
  "ss....",
  "s.....",
} } } }

C.campana_di_bronzo = { slot = "back", parts = { { at = "back", dx = -11, dy = -3, rows = {
  "..QQ..",
  ".qqqQ.",
  ".qyqQ.",
  ".qyqQ.",
  "qqqqqQ",
  "QQQQQQ",
  "..Q...",
} } } }

C.arco_composito = { slot = "back", parts = { { at = "back", dx = -13, dy = -8, rows = { -- Arpa a pedali
  "gg.....",
  "gGggg..",
  "gGl.lgn",
  "gGl.lNn",
  "gGl.lNn",
  "gGl.Nn.",
  "gGl.Nn.",
  "gGlNn..",
  "gGNn...",
  "gGn....",
  "nnnn...",
} } } }

-- ─── Forme dei Timbri ──────────────────────────────────────────────────
-- Tre oggetti dello stesso Timbro danno la sua Forma (docs/plan/doni-in-oggetti.md §3): il costume della Forma
-- vince sulla reliquia dello stesso slot. Gli id sono forma_<timbro>.

-- Fanfara (Ottoni): due trombe incrociate dietro le spalle, con la fiamma che esce dalle campane.
C.forma_ottoni = { slot = "back", parts = { { at = "back", dx = -10, dy = -10, rows = {
  "f..................f",
  "hf................fh",
  "ggg..............ggg",
  "gyGg............gGyg",
  ".gGgg..........ggGg.",
  "...ggg........ggg...",
  ".....gg......gg.....",
  "......Gg....gG......",
}, rows2 = {
  ".f................f.",
  "fh................hf",
  "ggg..............ggg",
  "gyGg............gGyg",
  ".gGgg..........ggGg.",
  "...ggg........ggg...",
  ".....gg......gg.....",
  "......Gg....gG......",
} } } }

-- Ripieno (Organo): canne d'organo dietro le spalle, con le scintille gialle che saltano dalle bocche.
C.forma_organo = { slot = "back", parts = {
  { at = "back", dx = -10, dy = -13, rows = pipes(20, 13, { { 0, 4 }, { 2, 1 }, { 4, 3 }, { 15, 3 }, { 17, 1 }, { 19, 4 } }) },
  { at = "back", dx = -10, dy = -15, outline = false, rows = { "..F..............F..", "...................." },
    rows2 = { "....................", ".F................F." } },
} }

-- Primo leggio (Archi): il violino in diagonale sulla schiena, con l'archetto che lo attraversa.
C.forma_archi = { slot = "back", parts = { { at = "back", dx = -12, dy = -9, rows = {
  "w......N",
  ".S....nN",
  "..S..n..",
  "...Sn...",
  "..qqSq..",
  ".qQqqSq.",
  "qQlQqqS.",
  "qQlQqq.S",
  ".qQlqq..",
  "qqQlQqq.",
  "qQqlqQq.",
  ".qqqqq..",
  "..qqq...",
} } } }

-- Selva (Legni): una corona di foglie sulla testa.
C.forma_legni = { slot = "head", parts = { { at = "top", dx = -5, dy = -3, rows = {
  ".e.e..e.e.",
  "eEeEeeEeEe",
  "EnEnEEnEnE",
}, rows2 = {
  "e.e....e.e",
  "eEeEeeEeEe",
  "EnEnEEnEnE",
} } } }

-- Banda (Percussioni): il tamburo a tracolla sul petto, con le due bacchette.
C.forma_percussioni = { slot = "chest", parts = { { at = "chest", dx = -4, dy = -1, rows = {
  "N.......N",
  ".n.....n.",
  "lllllllll",
  "rwrwrwrwr",
  "wrwrwrwrw",
  "rwrwrwrwr",
  "qqqqqqqqq",
} } } }

-- Cappella (Coro): l'aureola coi raggi sopra la testa.
C.forma_coro = { slot = "head", outline = false, parts = { { at = "top", dx = -5, dy = -7, rows = {
  "y...yy...y",
  ".y..ww..y.",
  "..yyyyyy..",
  ".y......y.",
  "..yyyyyy..",
}, rows2 = {
  ".y..yy..y.",
  "y...ww...y",
  "..yyyyyy..",
  ".y......y.",
  "..yyyyyy..",
} } } }

return { PAL = PAL, COSTUMES = C, SLOTS = { "back", "neck", "chest", "face", "head" } }
