-- Icone delle stanze speciali, sopra le porte (WorldView.room_icon). Le stanze normali non ne hanno.
-- I pericoli sono una famiglia di teschi e maschere: si riconoscono dalla sagoma, non solo dal colore.
return function(def, K)
local INK, CREAM = K.INK, K.CREAM

-- Il teschio visto di fronte: calotta, zigomi, orbite, naso e denti.
local function skull(d, cy, r, eye)
  d.T(12, cy + 2, cy + 9.4, { 0, 5.4, 0.5, 5.2, 0.6, 4.4, 1, 4 }, r, 0.12)
  d.B(12, cy, 7, 5.8, r, 0.06)
  for _, x in ipairs { 7, 14 } do d.G(x, cy, { ".##", "###", "##." }, { ["#"] = INK }) d.p(x + 1, cy + 1, eye) end
  d.p(11, cy + 4, INK) d.p(12, cy + 4, INK)
  for _, x in ipairs { 9, 11, 13 } do d.l(x, cy + 6, x, cy + 8, INK) end
end

-- Bottega: il banco sotto la tenda a strisce, con la merce e una moneta.
def("cat:stanza_shop:", function(d)
  d.Q(3, 8, 2, 13, "wood", 0.5) d.Q(19, 8, 2, 13, "wood", 0.42) d.Q(5, 9, 14, 7, "black", 0.2)
  d.B(9, 13, 2.2, 2.4, "red", 0.08) d.L(9, 8.6, 9, 11, 0.8, "wood") d.K(14.6, 12.6, 2.6, 2.6, "gold", 0.75) d.p(14, 12, CREAM)
  d.Q(2, 15, 20, 7, "wood", 0.6) d.l(3, 18, 20, 18, "#432620") d.Q(2, 15, 20, 2, "gold", 0.6)
  for i = 0, 4 do local x = 1 + i * 4.4 d.P({ x + 0.6, 2, x + 4.8, 2, x + 4.6, 8, x + 2.3, 10, x, 8 }, i % 2 == 0 and "red" or "ivory", i % 2 == 0 and 0.6 or 0.82) end
  d.Q(2, 1, 20, 2, "gold", 0.65)
end)

-- Fonte: la vasca di pietra con lo zampillo.
def("cat:stanza_fountain:", function(d)
  d.T(12, 14, 22, { 0, 3, 0.4, 2.2, 0.75, 2.6, 0.8, 6, 1, 6.6 }, "stone", 0.12) d.T(12, 11, 17, { 0, 10, 0.4, 9, 1, 3 }, "stone", 0.14)
  d.K(12, 11, 10.4, 3, "marble", 0.62) d.K(12, 11, 8.6, 2, "water", 0.62)
  d.S({ 12, 10, 12, 3, 9, 2.6, 7, 5, 6.4, 9 }, 1.1, "water", 0.8, 0.14) d.S({ 12, 4, 15, 2.6, 17, 5, 17.6, 9 }, 1.1, "water", 0.8, 0.06) d.L(12, 10, 12, 3.4, 1.4, "water", 1, 0.2)
  d.p(12, 4, "#ffffff") d.p(12, 6, "#f6ffff") d.p(8, 12, "#f6ffff") d.p(15, 11, "#f6ffff") d.s(20, 4, 1, "#aeeafa")
end)

-- Evento: il punto di domanda d'oro che ha per punto la testa di una nota, nella nebbia viola.
def("cat:stanza_event:", function(d)
  d.B(6, 19, 4.4, 2.8, "purple", 0.02) d.B(17.6, 19, 4.6, 3, "purple", -0.04) d.B(12, 20, 5.4, 2.6, "lilac", 0)
  d.S({ 6.4, 7, 7.4, 3.8, 12, 2.6, 16.4, 4, 17, 7.6, 14, 10.4, 12, 12, 12, 14.4 }, 2, "gold", 1.7, 0.08)
  d.B(11.8, 18.4, 2.6, 2.1, "gold", 0.12) d.p(11, 17, CREAM) d.s(20, 11, 1, "#d8a8f8") d.s(4, 13, 1, "#d8a8f8")
end)

-- Offertorio: la cassetta delle offerte, con la nota d'oro che ci cade dentro.
def("cat:stanza_offering:", function(d)
  d.Q(3, 12, 18, 10, "wood", 0.56) d.Q(2, 10, 20, 4, "wood", 0.72) d.Q(7, 11, 10, 2, "black", 0.1)
  d.Q(3, 14, 2, 8, "gold", 0.6) d.Q(19, 14, 2, 8, "gold", 0.5) d.l(12, 15, 12, 20, "#ffcf5c") d.l(10, 17, 14, 17, "#ffcf5c")
  d.N(10.4, 8, "gold", 6, true, 2) d.f(6, 7, "#ffcf5c") d.f(6, 5, "#dba441") d.f(18, 8, "#ffcf5c") d.f(18, 6, "#dba441")
end)

-- Reliquiario: la teca ad arco d'oro e cristallo, col cuore di luce dentro.
def("cat:stanza_reliquary:", function(d)
  d.Q(11, 0, 2, 4, "gold", 0.8) d.Q(10, 1, 4, 1, "gold", 0.8)
  d.P({ 4, 20, 4, 9, 7, 5, 12, 3, 17, 5, 20, 9, 20, 20 }, "gold", 0.62) d.P({ 6, 19, 6, 10, 8, 7, 12, 5, 16, 7, 18, 10, 18, 19 }, "glass", 0.22, 0.2)
  d.P({ 12, 8, 16, 12.6, 12, 18, 8, 12.6 }, "#8affc8", 0.62, 0.6) d.p(11, 11, "#ffffff") d.p(10, 12, "#ffffff") d.l(7, 11, 7, 15, "#d8f6e8")
  d.Q(2, 19, 20, 3, "gold", 0.66) d.p(12, 20, "#c8303c") d.p(11, 20, "#ee5a50") d.s(21, 5, 1, "#a0ffd8")
end)

-- Élite: il teschio rosso con le corna.
def("cat:stanza_elite:", function(d)
  for _, s in ipairs { -1, 1 } do d.S({ 12 + s * 5, 9, 12 + s * 9, 7.6, 12 + s * 9.6, 2 }, 2.1, "bone", 0.7, s < 0 and 0.08 or -0.04) end
  skull(d, 11, "red", "#ffe27a")
end)

-- Maledetta: il teschio viola con la crepa, su due ossa incrociate.
def("cat:stanza_cursed:", function(d)
  for _, s in ipairs { -1, 1 } do d.L(12 - s * 8.6, 14, 12 + s * 8.6, 21, 1.2, "bone") for _, q in ipairs { { -9.4, 13 }, { -8.4, 14.8 }, { 9.4, 20.2 }, { 8.2, 21.4 } } do d.B(12 + s * q[1], q[2], 1.3, 1.3, "bone", 0.08) end end
  skull(d, 8, "lilac", "#ff5ac8") d.l(14, 2, 13, 4, INK) d.l(13, 4, 15, 6, INK) d.f(3, 7, "#ac6ce0") d.f(3, 5, "#8040bc") d.f(21, 6, "#ac6ce0") d.f(21, 4, "#8040bc")
end)

-- Mini-boss: la figura incappucciata del coro, col volto nel buio e gli occhi accesi.
def("cat:stanza_miniboss:", function(d)
  d.T(12, 12, 22, { 0, 6, 0.4, 9, 1, 10.4 }, "plum", 0.1) d.T(12, 1, 17, { 0, 0.8, 0.2, 4.4, 0.5, 7.4, 0.85, 7.4, 1, 5.6 }, "lilac", 0.02)
  d.B(12, 11, 5, 5.4, "black", -0.12) for _, x in ipairs { 9, 13 } do d.p(x, 10, "#fff4a0") d.p(x + 1, 10, "#ffcf5c") end
  d.l(5, 21, 18, 21, "#ffcf5c") d.B(12, 18, 1.9, 1.9, "gold", 0.12)
end)

-- Boss: il teschio d'avorio con la corona.
def("cat:stanza_boss:", function(d)
  skull(d, 13, "bone", "#ff5a5a")
  d.P({ 4, 10, 3, 2, 8, 6, 12, 0, 16, 6, 21, 2, 20, 10 }, "gold", 0.66) d.l(5, 9, 18, 9, "#7a5228") d.B(12, 7, 1.5, 1.6, "red", 0.15) d.p(7, 8, "#ee5a50") d.p(17, 8, "#ee5a50") d.p(3, 2, CREAM) d.p(12, 1, CREAM) d.p(20, 2, CREAM)
end)

-- ── Chi manca nel Sagrato: mezzo busto con i vestiti di sagrato_npcs.lua e l'attrezzo del mestiere ──
local function eyes(d, x, y) for _, i in ipairs { 0, 4 } do d.p(x + i, y, INK) d.p(x + i, y + 1, INK) end end

-- Il Liutaio: basco di cuoio, barba folta, tunica verde col grembiule, e un violino appena finito.
def("cat:stanza_liutaio:", function(d)
  d.T(9, 14, 23, { 0, 3.4, 0.25, 7.4, 1, 8.4 }, "verd", 0.06) d.Q(6, 18, 7, 5, "wood", 0.62) d.l(5, 15, 6, 18, "#925e38") d.l(12, 18, 13, 15, "#925e38")
  d.B(9, 9.4, 5, 5.2, "skin", 0.1) d.T(9, 11, 18.4, { 0, 5.2, 0.4, 5.2, 0.8, 3, 1, 1 }, "leather", 0.06)
  eyes(d, 7, 8) d.B(9.4, 10.6, 1.2, 1, "skin", 0.2) d.l(8, 13, 10, 13, "#5a2030")
  d.T(9, 1, 7.4, { 0, 2.6, 0.3, 6.2, 0.7, 7.4, 1, 6 }, "wood", 0.04) d.l(4, 7, 13, 7, "#432620")
  d.L(18.6, 9, 18.6, 1.6, 0.9, "wood", nil, 0.1) d.B(18.6, 11.4, 2.9, 2.7, "copper", 0.06) d.B(18.6, 17, 3.7, 3.6, "copper", 0.04) d.l(18, 9, 18, 14, "#432620") d.l(17, 18, 20, 18, "#fff0c8") d.p(16, 14, INK) d.p(20, 14, INK) d.B(14.4, 18.8, 1.7, 1.5, "skin", 0.12)
end)

-- L'Archivista: crocchia grigia, occhialini tondi d'oro, veste azzurra col colletto, penna d'oca e un libro stretto al petto.
def("cat:stanza_archivista:", function(d)
  d.T(11, 15, 23, { 0, 2.8, 0.3, 6.8, 1, 8.2 }, "cold", 0.12) d.P({ 7, 16, 15, 16, 11, 20 }, "ivory", 0.84)
  d.B(11, 3.6, 3.4, 2.8, "silver", -0.02) d.L(6.6, 4.6, 15.4, 2.4, 0.6, "gold", nil, 0.1)
  d.B(11, 10, 5.8, 5.8, "silver", -0.04) d.B(11, 11.2, 4.6, 4.8, "skin", 0.14) d.P({ 5, 10, 6, 6, 11, 5, 16, 6, 17, 10, 14, 8, 11, 7, 8, 8 }, "silver", 0.6)
  for _, x in ipairs { 7, 12 } do d.G(x, 9, { "####", "#oo#", "#oi#", "####" }, { ["#"] = "#dba441", o = "#e6fbff", i = "#171c32" }) end d.l(10, 14, 12, 14, "#a0484c")
  d.Q(13, 16, 7, 7, "wine", 0.62) d.Q(14, 16, 1, 7, "gold", 0.6) d.p(17, 19, "#ffcf5c") d.B(13, 20, 1.6, 1.4, "skin", 0.12)
  d.S({ 3, 21, 3.6, 16, 2.6, 8 }, 0.6, "ivory", 1.7, 0.14) d.B(3.6, 19.6, 1.6, 1.4, "skin", 0.12)
end)

-- La Campanara: fazzoletto rosso annodato, guance rosse, camicia ruggine, e la corda con la sua campana.
def("cat:stanza_campanara:", function(d)
  d.T(8.6, 14, 23, { 0, 3.4, 0.25, 7.6, 1, 8.2 }, "wine", 0.12) d.Q(5, 18, 8, 5, "wood", 0.55) d.l(8, 18, 8, 22, "#fbf2dc") d.l(9, 19, 9, 21, "#beb49a")
  d.S({ 3.6, 9, 1.8, 12, 2.4, 15 }, 1.4, "red", 0.7) d.B(8.8, 9, 5.6, 5.8, "skin", 0.1)
  eyes(d, 7, 8) d.p(5, 11, "#d0504a") d.p(13, 11, "#d0504a") d.l(8, 12, 10, 12, "#5a2030")
  d.T(8.8, 1.4, 7.2, { 0, 3, 0.35, 5.6, 1, 6.4 }, "red", 0.02) d.l(3, 7, 14, 7, "#5e3830") d.p(6, 4, "#ffc4a8") d.p(10, 3, "#ffc4a8") d.p(12, 5, "#ffc4a8")
  d.L(18.6, 0.6, 18.6, 9, 0.7, "bone", nil, 0.06) d.B(18.6, 15.6, 1.4, 1.4, "iron", 0.2) d.T(18.6, 7, 15, { 0, 1, 0.2, 2.4, 0.7, 2.9, 1, 4.4 }, "gold", 0.08) d.L(18.6, 16, 18.6, 20.6, 0.7, "bone", nil, 0.06)
  d.L(12.6, 18, 17.6, 19.6, 1.8, "wine", 1.5, 0.1) d.B(18.4, 19.6, 1.8, 1.6, "skin", 0.14)
end)
end
