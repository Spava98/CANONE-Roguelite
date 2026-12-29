-- Dissonanze, fusioni, reliquie uniche dei boss, Partiture e icone delle categorie.
return function(def, K)
local INK, CREAM = K.INK, K.CREAM

-- ── Dissonanze ───────────────────────────────────────────────────────────────
-- Una sola nota rossa, grande; le altre voci sbiadite e sbarrate.
def("monodia", function(d) d.N(4, 13, "black", 7, false, 2) d.N(19, 13, "black", 7, false, 2) d.w(1, 15, 7, 8, "#8040bc") d.w(17, 15, 23, 8, "#8040bc") d.N(11, 19, "red", 16, true, 3.8) end)
-- La ff della dinamica, rossa e pesante.
def("fortissimo", function(d) for _, x in ipairs { 0, 8.6 } do d.S({ 2.4 + x, 20, 5 + x, 19.6, 7 + x, 12, 8.6 + x, 5, 11 + x, 3, 13 + x, 4.4 }, 1.7, "red", 1.4, 0.05 - x * 0.006) d.L(4.4 + x, 10.4, 11 + x, 9.6, 1.1, "red", nil, 0.12) end end)
-- La pp della dinamica, sottile e azzurra.
def("pianissimo", function(d) for _, x in ipairs { 0, 10 } do d.A(7.4 + x, 10, 3, 3.6, 0, 360, 0.95, "water", 0.08) d.L(4.6 + x, 6, 3 + x, 19, 1, "water", 0.9, 0.1) d.L(1.6 + x, 19, 5 + x, 19, 0.7, "water") end d.s(20, 19, 1, "#d8a8f8") end)
-- Il cronometro che corre, con le righe della velocità.
def("accelerando", function(d)
  d.Q(12, 1, 5, 3, "silver", 0.7) d.L(20, 5, 21.4, 3.6, 1.2, "silver") d.K(14.5, 13, 8.4, 8.6, "silver", 0.62) d.K(14.5, 13, 6.4, 6.6, "ivory", 0.82) d.P({ 14, 13, 14, 7, 19, 9, 20, 13 }, "red", 0.6) d.l(14, 13, 18, 8, INK) d.p(14, 13, INK) for i, y in ipairs { 7, 11, 15, 19 } do d.fl(i % 2, y, 5 - i % 2, y, i % 2 == 0 and "#d8a8f8" or "#ac6ce0") end
end)
-- La clessidra, il tempo rubato che le scivola via dalla crepa.
def("rubato", function(d)
  d.T(12, 4, 20, { 0, 7, 0.25, 6.4, 0.5, 1.2, 0.75, 6.4, 1, 7 }, "glass", 0.02) d.P({ 7, 8, 17, 8, 13, 12, 11, 12 }, "amber", 0.75) d.P({ 12, 14, 17, 19, 7, 19 }, "amber", 0.65) d.l(12, 12, 12, 15, "#ffd878") d.l(6, 5, 7, 7, "#ffffff") d.Q(3, 1, 18, 4, "purple", 0.6) d.Q(3, 19, 18, 3, "purple", 0.55) d.l(17, 14, 15, 16, INK) d.l(15, 16, 17, 18, INK) for i = 0, 3 do d.f(19 + i % 3, 15 + i, "#ffd878") end d.f(21, 13, "#f0a63c")
end)
-- La nota coi cornetti rossi del diavolo in musica.
def("tritono", function(d)
  d.S({ 13, 17, 18, 20, 21, 17, 20, 14 }, 0.8, "red") d.P({ 18, 14, 20, 11, 22, 14 }, "red", 0.65) d.C(14.6, 2, 14.6, 14, 1, "red") d.S({ 5, 11, 3, 8, 4.4, 5 }, 1.6, "wine", 0.7, 0.2) d.S({ 12, 10, 14, 7.4, 12.4, 4.6 }, 1.5, "wine", 0.7, 0.2) d.B(9, 14.6, 6.8, 5.6, "red", 0.06) d.l(5, 12, 7, 14, INK) d.l(12, 12, 10, 14, INK) d.p(6, 14, "#ffe27a") d.p(11, 14, "#ffe27a") d.l(6, 17, 11, 17, INK) d.p(7, 18, CREAM) d.p(10, 18, CREAM)
end)
-- Il diapason piegato e il suono che esce storto, a zig zag.
def("stonatura", function(d) d.L(9, 14, 8, 21, 1.3, "iron", nil, 0.1) d.S({ 4, 3, 4, 9, 6, 13, 9.4, 14, 12.6, 12, 12, 8, 15, 5, 13, 2 }, 1.6, "silver", nil, 0.04) d.Z({ 17, 8, 21, 10, 17, 13, 22, 16, 18, 20 }, "#ac6ce0", 2) end)
-- Il segno del respiro spezzato e gli sbuffi che finiscono subito.
def("respiro_corto", function(d) d.B(8, 6.6, 4.6, 4.2, "lilac", 0.06) d.S({ 11.4, 8, 10.6, 12 }, 1.8, "lilac", 1.3) d.S({ 9.6, 15, 7.6, 18, 4.6, 20.6 }, 1.4, "purple", 0.7, 0.05) d.w(7, 14, 9, 12, "#fbf2ff") d.w(9, 12, 11, 14, "#8040bc") d.B(17.6, 7, 2.6, 2, "marble", 0.1) d.B(19, 12, 2, 1.6, "marble") d.B(17, 16, 1.4, 1.2, "marble") end)
-- Il pedale d'ottone legato con la catena e il lucchetto.
def("pedale_inceppato", function(d)
  d.Q(2, 3, 7, 18, "wood", 0.5) d.S({ 6, 9, 11, 10, 15, 14, 20, 15 }, 1.9, "gold", 2.7, 0.04) for i = 0, 4 do d.A(7 + i * 3, 17 - i * 2.6, 1.8, 1.5, 0, 360, 0.7, i % 2 == 0 and "silver" or "iron", 0.1) end d.A(13, 15.6, 2.4, 2.8, 180, 360, 0.9, "silver") d.Q(9, 15, 9, 7, "purple", 0.6) d.p(13, 17, INK) d.p(13, 18, INK) d.p(13, 19, INK) d.p(12, 17, INK) d.p(14, 17, INK)
end)
-- La lumaca che si porta una nota sul guscio, che arriva sempre dopo.
def("eco_tardiva", function(d)
  d.S({ 2, 20, 10, 20.4, 17, 19.6, 19.4, 15, 19.6, 11 }, 1.7, "verd", 2, 0.1) d.w(19, 9, 17, 6, "#90cca6") d.w(20, 9, 22, 6, "#90cca6") d.o(17, 5, "#fbf2ff") d.o(22, 5, "#fbf2ff") d.B(9.6, 13.6, 6.8, 6, "purple", 0.06) d.A(9.8, 13.8, 3.8, 3.2, 0, 300, 0.6, "lilac", 0.2) d.B(9.8, 14, 1.2, 1.2, "lilac", 0.2) d.N(7, 7, "gold", 5, true, 1.6)
end)
-- Lo scrigno aperto e vuoto, con la ragnatela dentro.
def("cassa_vuota", function(d)
  d.P({ 3, 9, 4, 3, 8, 1, 16, 1, 20, 3, 21, 9 }, "wood", 0.5) d.P({ 5, 9, 6, 4, 9, 3, 15, 3, 18, 4, 19, 9 }, "black", 0.2, 0.1) d.w(3, 9, 20, 9, "#dba441") d.Q(2, 9, 20, 6, "black", 0.08) for _, q in ipairs { { 3, 14, 12, 10 }, { 12, 10, 20, 14 }, { 12, 10, 12, 14 }, { 6, 12, 9, 13 }, { 9, 13, 12, 12 }, { 12, 12, 15, 13 }, { 15, 13, 18, 12 } } do d.l(q[1], q[2], q[3], q[4], "#a0b8c0") end d.Q(2, 14, 20, 8, "wood", 0.62) d.Q(2, 14, 3, 8, "gold", 0.6) d.Q(19, 14, 3, 8, "gold", 0.55) d.Q(10, 14, 4, 4, "gold", 0.7) d.p(12, 16, INK) d.l(5, 18, 18, 18, "#432620")
end)
-- Lo spartito strappato in due metà che si allontanano.
def("spartito_strappato", function(d)
  d.P({ 1, 4, 10, 2, 8, 6, 11, 9, 8, 13, 10, 17, 8, 21, 2, 21 }, "paper", 0.78) d.P({ 14, 3, 22, 5, 22, 22, 13, 20, 15, 16, 12, 12, 15, 8 }, "paper", 0.64) for i = 0, 3 do d.l(3, 7 + i * 4, 7, 7 + i * 4, "#8c6c50") d.l(16, 8 + i * 4, 20, 8 + i * 4, "#8c6c50") end d.p(4, 9, INK) d.p(5, 9, INK) d.p(5, 8, INK) d.p(5, 7, INK) d.p(18, 14, INK) d.p(19, 14, INK) d.p(19, 13, INK) d.p(19, 12, INK) d.f(12, 5, "#d8a8f8") d.f(11, 20, "#d8a8f8")
end)

-- ── Fusioni ──────────────────────────────────────────────────────────────────
-- L'accendino di metallo con la fiamma e la saetta della pila.
def("accendino_voltaico", function(d) d.F(9, 9, 3, 8) d.F(9, 9, 1.6, 4, "cold") d.P({ 14, 9, 19, 3, 22, 5, 18, 11 }, "silver", 0.6) d.Q(6, 8, 7, 3, "iron", 0.65) d.Q(4, 10, 14, 12, "silver", 0.6) d.l(4, 12, 16, 12, "#5a6a88") d.P({ 12, 13, 7, 18, 11, 18, 9, 21, 15, 16, 11, 16, 14, 13 }, "yellow", 0.8) d.s(3, 4, 1, "#fff494") end)
-- Quattro voci che cantano insieme, a bocca aperta, con le note sopra.
def("coro_pieno", function(d)
  local function m(x, y, h, r) d.T(x, y + 5, 22, { 0, 2, 0.4, 4, 1, 4.6 }, r, 0.05) d.B(x, y + 1.6, 3.4, 3.2, h, 0.05) d.B(x, y + 3, 2.8, 2.8, "skin", 0.1) d.p(x - 2, y + 2, INK) d.p(x + 1, y + 2, INK) d.G(x - 1, y + 4, { "##", "##" }, { ["#"] = "#560f2a" }) end
  m(8.6, 5, "hair", "wine") m(15.4, 5, "gold", "navy") m(4.6, 11, "black", "purple") m(19.4, 11, "copper", "green") m(12, 12, "hair", "ivory") d.o(4, 5, "#ffcf5c") d.o(5, 5, "#ffcf5c") d.o(5, 4, "#dba441") d.o(5, 3, "#dba441") d.o(19, 4, "#ffcf5c") d.o(20, 4, "#ffcf5c") d.o(20, 3, "#dba441") d.o(20, 2, "#dba441") d.s(12, 2, 1)
end)
-- L'organetto portativo, canne d'argento sulla cassa di legno con la tastiera.
def("organo_a_canne", function(d) for i = 0, 6 do d.C(4 + i * 2.6, 13 - i * 1.9, 4 + i * 2.6, 16, 1.5, "silver", nil, 0.06) d.p(3 + i * 2.6, 14, INK) end d.S({ 2.5, 11, 21.5, 7 }, 0.8, "gold") d.Q(1, 15, 22, 7, "wood", 0.58) d.Q(3, 17, 18, 3, "ivory", 0.88) for i = 0, 7 do d.l(5 + i * 2, 17, 5 + i * 2, i % 3 == 2 and 17 or 18, INK) end d.l(2, 21, 20, 21, "#dba441") end)
-- Il panetto di colofonia d'oro, venato di pece nera, nella scatola preziosa.
def("colofonia_d_oro", function(d)
  d.Q(1, 14, 22, 8, "red", 0.45) d.P({ 4, 6, 7, 3, 20, 3, 20, 13, 17, 16, 4, 16 }, "gold", 0.62) d.P({ 4, 6, 7, 3, 20, 3, 17, 6 }, "gold", 0.92, 0.1) d.P({ 17, 6, 20, 3, 20, 13, 17, 16 }, "gold", 0.45, 0.1) d.l(9, 6, 11, 9, INK) d.l(11, 9, 8, 12, INK) d.l(11, 9, 15, 11, INK) d.l(12, 3, 10, 5, INK) d.l(6, 8, 6, 12, CREAM) d.Q(1, 16, 22, 6, "red", 0.62) d.l(2, 17, 21, 17, "#ffcf5c") d.B(12, 19, 1.8, 1.6, "crystal", 0.2) d.p(4, 19, "#ffcf5c") d.p(19, 19, "#ffcf5c") d.s(20, 2, 1)
end)
-- La ruota dentata d'ottone con la freccia che gira senza fine.
def("moto_perpetuo", function(d)
  for i = 0, 7 do local a = math.rad(i * 45) d.C(12 + math.cos(a) * 5, 12 + math.sin(a) * 5, 12 + math.cos(a) * 8.6, 12 + math.sin(a) * 8.6, 1.7, "gold") end d.K(12, 12, 7, 7, "gold", 0.6) d.K(12, 12, 4.4, 4.4, "brass", 0.36) d.B(12, 12, 2.2, 2.2, "silver", 0.1) d.A(12, 12, 10.4, 10.4, 195, 320, 0.8, "cold", 0.2) d.P({ 17, 3, 23, 3, 21, 9 }, "cold", 0.85) d.A(12, 12, 10.4, 10.4, 15, 140, 0.8, "cold", 0.2) d.P({ 7, 21, 1, 21, 3, 15 }, "cold", 0.75)
end)
-- La pila dell'acquasanta di pietra a conchiglia, con l'acqua che brilla.
def("acquasanta", function(d)
  d.T(12, 17, 22, { 0, 2, 0.5, 2.4, 1, 6 }, "marble", 0.06) d.T(12, 9, 17, { 0, 10.4, 0.3, 10, 1, 3 }, "marble", 0.06) for i = -2, 2 do d.l(12 + i * 4, 10, 12 + i * 1.4, 16, "#565c84") end d.K(12, 9, 10.4, 2.8, "marble", 0.75) d.K(12, 9.2, 8.6, 1.8, "water", 0.7) d.p(8, 9, "#ffffff") d.p(9, 9, "#ffffff") d.Q(11, 1, 2, 6, "gold", 0.8) d.Q(9, 2, 6, 2, "gold", 0.75) d.s(5, 5, 1, "#aeeafa") d.s(19, 4, 1, "#aeeafa")
end)
-- Il teschio con la corona di fuoco.
def("dies_irae", function(d)
  for i = 0, 4 do d.F(4 + i * 4, 9, 2.4, ({ 5, 7, 9, 7, 5 })[i + 1]) end d.B(12, 12.4, 7.6, 6.2, "bone", 0.06) d.Q(8, 16, 8, 5, "bone", 0.66) d.B(8.8, 13, 2.2, 2.2, "black", -0.2) d.B(15.2, 13, 2.2, 2.2, "black", -0.2) d.p(8, 13, "#f07830") d.p(9, 13, "#ffe27a") d.p(14, 13, "#f07830") d.p(15, 13, "#ffe27a") d.p(11, 16, INK) d.p(12, 16, INK) for i = 0, 2 do d.l(9 + i * 2, 18, 9 + i * 2, 20, "#5a5260") end
end)
-- La scheggia di cristallo rosso che pulsa.
def("cristallo_di_sangue", function(d)
  d.P({ 12, 1, 18, 8, 16, 18, 11, 22, 7, 16, 6, 8 }, "red", 0.5) d.P({ 12, 1, 12, 9, 6, 8 }, "red", 0.86, 0.1) d.P({ 12, 1, 18, 8, 12, 9 }, "red", 0.66, 0.1) d.P({ 6, 8, 12, 9, 11, 22, 7, 16 }, "red", 0.56, 0.1) d.P({ 12, 9, 18, 8, 16, 18, 11, 22 }, "red", 0.32, 0.1) d.l(12, 9, 11, 20, "#ff9a7c") d.p(8, 10, "#ffffff") d.p(8, 11, "#ffe2c4") d.O(12, 12, 9.6, 10, -30, 30, "#ee5a50") d.O(12, 12, 9.6, 10, 150, 210, "#ee5a50") d.P({ 19, 16, 21, 19, 19, 22, 17, 19 }, "red", 0.65)
end)

-- ── Uniche dei boss ──────────────────────────────────────────────────────────
-- Una goccia con dentro tre canne d'organo.
def("lacrima_d_organo", function(d) d.D(12, 1, 8.6, "water") for i, h in ipairs { 12, 9, 12 } do d.C(5 + i * 3.4, h, 5 + i * 3.4, 18, 1.3, "gold", nil, 0.12) d.p(5 + i * 3.4 - 1, 16, INK) end d.l(5, 13, 6, 10, "#ffffff") d.p(5, 14, "#ffffff") end)
-- Cuore di metallo con la crepa di luce.
def("cuore_di_bronzo", function(d)
  d.P({ 12, 6, 15, 3, 19, 3, 22, 6, 22, 11, 12, 22, 2, 11, 2, 6, 5, 3, 9, 3 }, "bronze", 0.56, 0.55) d.w(13, 5, 11, 8, "#ffe27a") d.w(11, 8, 14, 11, "#fffbe0") d.w(14, 11, 11, 15, "#ffe27a") d.w(11, 15, 12, 18, "#f07830") d.l(5, 5, 8, 5, "#fff0c4") d.p(4, 7, "#fff0c4") for _, q in ipairs { { 4, 10 }, { 7, 14 }, { 19, 10 }, { 16, 14 }, { 7, 8 }, { 18, 6 } } do d.p(q[1], q[2], "#fff0c4") d.p(q[1], q[2] + 1, "#42202a") end
end)
-- La linguetta dorata legata con il filo.
def("ancia_d_oro", function(d)
  d.P({ 8, 2, 10, 1, 14, 1, 16, 2, 17, 10, 17, 22, 7, 22, 7, 10 }, "gold", 0.66) d.P({ 9, 2, 15, 2, 15, 9, 12, 12, 9, 9 }, "yellow", 0.92, 0.2) d.l(9, 10, 12, 13, "#ac7c30") d.l(14, 10, 12, 12, "#ac7c30") d.l(8, 4, 8, 13, CREAM)
  for i = 0, 2 do d.L(7, 16.6 + i * 1.8, 17, 15.8 + i * 1.8, 0.9, "red", nil, 0.06) end d.S({ 17, 19, 20, 20, 21, 17 }, 0.7, "red") d.s(20, 5, 2) d.s(3, 10, 1)
end)
-- Una bocca chiusa in un'ampolla.
def("voce_rubata", function(d) d.Q(9, 1, 6, 4, "leather", 0.72) d.T(12, 4, 22, { 0, 2.6, 0.2, 2.8, 0.4, 8, 0.7, 9.4, 0.92, 7.6, 1, 5 }, "glass", -0.04) d.K(12, 15, 7.6, 5.4, "plum", 0.24) d.P({ 5, 15, 9, 12, 12, 13, 15, 12, 19, 15, 15, 19, 9, 19 }, "red", 0.62) d.P({ 7, 15, 12, 14, 17, 15, 12, 17 }, "wine", 0.12) d.l(9, 14, 14, 14, CREAM) d.l(5, 11, 4, 14, "#ffffff") d.p(6, 10, "#ffffff") d.l(8, 6, 15, 6, "#ffcf5c") d.f(20, 6, "#f098b0") d.f(21, 4, "#f098b0") end)
-- Libro nero con l'occhio e il lucchetto.
def("indice_proibito", function(d)
  d.Q(6, 4, 15, 18, "paper", 0.72) d.Q(3, 2, 16, 19, "black", 0.5) d.Q(3, 2, 3, 19, "black", 0.3) for _, q in ipairs { { 7, 3 }, { 17, 3 }, { 7, 19 }, { 17, 19 } } do d.p(q[1], q[2], "#ffcf5c") d.p(q[1], q[2] == 3 and 4 or 18, "#dba441") d.p(q[1] == 7 and 8 or 16, q[2], "#dba441") end d.P({ 7, 11, 10, 8, 14, 8, 17, 11, 14, 14, 10, 14 }, "ivory", 0.85) d.K(12, 11, 2.3, 2.6, "red", 0.6) d.p(11, 11, INK) d.p(12, 11, INK) d.p(11, 10, INK) d.p(12, 10, CREAM) d.A(20, 11, 1.7, 2, 180, 360, 0.7, "gold") d.Q(18, 11, 5, 5, "gold", 0.65) d.p(20, 13, INK)
end)
-- Il pendolo di ferro della campana.
def("battaglio", function(d) d.A(17, 4, 2.6, 2.6, 0, 360, 1.1, "gold", 0.05) d.L(15.6, 6, 9.4, 15, 1.6, "iron", 2, 0.14) d.B(7.6, 16.6, 5.6, 5.2, "iron", 0.14) d.L(4.6, 19.6, 3.4, 21, 1.7, "iron", nil, 0.1) d.p(5, 14, "#ffffff") d.p(6, 13, "#e6ece0") d.L(11, 11.6, 13, 13, 1, "gold", nil, 0.1) d.O(8, 16, 9, 8, -20, 40, "#f098b0") d.O(8, 16, 12, 10.6, -14, 20, "#d06490") end)
-- La cassa spaccata e l'asta piegata.
def("metronomo_rotto", function(d)
  d.P({ 10, 4, 14, 4, 19, 20, 5, 20 }, "wood", 0.6) d.P({ 11, 7, 13, 7, 16, 17, 8, 17 }, "black", 0.18, 0.1) d.S({ 12, 17, 11, 11, 15, 8, 20, 9 }, 0.9, "silver", nil, 0.1) d.Q(17, 7, 4, 4, "gold", 0.75) d.P({ 5, 20, 7, 13, 9, 15, 8, 17, 10, 20 }, "wood", 0.42) d.w(8, 6, 10, 9, INK) d.l(10, 9, 8, 12, INK) d.l(8, 12, 10, 14, INK) d.P({ 1, 14, 4, 12, 4, 17 }, "wood", 0.7) d.P({ 3, 7, 6, 8, 4, 10 }, "wood", 0.7) d.Q(3, 19, 18, 3, "wood", 0.62) d.l(15, 19, 14, 21, INK)
end)
-- La pergamena con vene rosse e un occhio che spunta.
def("palinsesto_vivo", function(d)
  d.Q(4, 4, 16, 16, "paper", 0.62) d.L(3.4, 3.6, 20.6, 3.6, 2, "paper", nil, 0.06) d.L(3.4, 20.4, 20.6, 20.4, 2, "paper") for _, q in ipairs { { 5, 7, 8, 9 }, { 8, 9, 7, 12 }, { 18, 7, 15, 9 }, { 15, 9, 17, 11 }, { 6, 18, 8, 15 }, { 8, 15, 6, 14 }, { 17, 18, 15, 15 }, { 12, 6, 11, 8 }, { 12, 19, 12, 16 } } do d.l(q[1], q[2], q[3], q[4], "#c8303c") end d.P({ 5, 12, 9, 8, 15, 8, 19, 12, 15, 16, 9, 16 }, "bone", 0.88) d.K(12, 12, 3, 3.2, "amber", 0.65) d.l(11, 10, 11, 14, INK) d.l(12, 10, 12, 14, INK) d.p(10, 10, "#ffffff") d.D(6, 20, 1.2, "red")
end)
-- La tromba di profilo, con le note che escono.
def("fanfara_d_oro", function(d)
  d.A(7.4, 14, 5, 3.8, 0, 360, 1.2, "gold", 0.04) d.L(1.8, 10.4, 12, 10.4, 1.4, "gold", nil, 0.08) d.L(1.6, 9, 1.6, 12, 1.1, "gold") for i = 0, 2 do d.C(5 + i * 2.4, 6, 5 + i * 2.4, 13, 0.9, "gold", nil, 0.12) d.o(5 + i * 2.4, 5, "#ffcad0") end d.P({ 11, 9, 14, 8, 18, 4, 18, 17, 14, 13, 11, 12 }, "gold", 0.7) d.K(18, 10.6, 1.5, 6.4, "wine", 0.4) d.o(20, 5, "#ffcf5c") d.o(21, 5, "#ffcf5c") d.o(21, 4, "#ffe9a0") d.o(21, 3, "#ffe9a0") d.o(21, 14, "#ffcf5c") d.o(22, 14, "#ffcf5c") d.o(22, 13, "#ffe9a0") d.o(22, 12, "#ffe9a0") d.s(14, 3, 1)
end)
-- La candela spenta col filo di fumo.
def("ultimo_respiro", function(d) d.B(12, 20, 9, 2.4, "gold") d.T(12, 12, 20, { 0, 4, 0.5, 4.4, 1, 6.4 }, "ivory", 0.12) d.L(8.6, 13, 8.2, 17, 1.2, "ivory", nil, 0.15) d.w(12, 9, 12, 12, INK) d.o(12, 9, "#f07830") local s = { { 12, 7 }, { 13, 6 }, { 14, 5 }, { 13, 4 }, { 12, 3 }, { 12, 2 }, { 13, 1 }, { 14, 1 }, { 15, 2 } } for i, q in ipairs(s) do d.f(q[1], q[2], i < 5 and "#f8faf0" or "#b4bcd0") d.f(q[1] + 1, q[2], i < 5 and "#b4bcd0" or "#868eae") end end)

-- ── Partiture: il rotolo coi bastoni di legno e il segno musicale nel colore suo ──
local function score(id, r, sign)
  def("partitura:" .. id, function(d)
    d.Q(4, 4, 16, 16, "paper", 0.84) d.tl(4, 6, 19, 6, -0.2) d.tl(4, 18, 19, 18, -0.15) sign(d)
    for _, y in ipairs { 3.6, 20.4 } do d.L(3.4, y, 20.6, y, 1.8, "wood", nil, 0.12) d.B(2.4, y, 1.6, 2, r, 0.12) d.B(21.6, y, 1.6, 2, r, 0.06) end
  end)
end
score("crescendo", "#ff8a3d", function(d) d.L(6, 12, 17.6, 7.6, 0.95, "fire", nil, 0) d.L(6, 12, 17.6, 16.4, 0.95, "fire", nil, 0) end)
score("unisono", "gold", function(d) d.N(8.6, 16.4, "amber", 8, false, 1.9) d.N(13.6, 16.4, "amber", 8, false, 1.9) d.L(10, 8.2, 15.4, 8.2, 1, "amber") end)
score("fermata", "#a0beff", function(d) d.A(12, 14, 5.4, 5.4, 180, 360, 1.1, "navy", 0.1) d.B(12, 14.4, 1.7, 1.7, "navy", 0.15) end)
score("fortissimo", "#ffb347", function(d) d.A(12, 12, 5.2, 4.8, 0, 360, 0.8, "red") d.B(12, 12, 2.4, 2.3, "fire", 0.1) for _, q in ipairs { { 6, 7 }, { 17, 7 }, { 6, 16 }, { 17, 16 } } do d.p(q[1], q[2], "#c0402c") end end)
score("coda", "#9dff9a", function(d) d.A(12, 12, 3.2, 3.8, 0, 360, 0.95, "green", 0.05) d.l(11, 7, 11, 17, "#1f5c3a") d.l(12, 7, 12, 17, "#3a8a44") d.l(6, 12, 17, 12, "#1f5c3a") end)
score("tremolo", "#ff9de0", function(d) d.N(10, 16, "pink", 9, false, 2.2) for i = 0, 2 do d.L(9, 9.6 + i * 2.2, 15, 8 + i * 2.2, 0.7, "pink") end end)
score("respiro", "#9dff9a", function(d) d.B(9, 9.4, 2.2, 2, "green", 0.05) d.S({ 10.4, 10, 9.6, 12.6, 7.6, 14.6 }, 1, "green", 0.6) d.G(12, 11, { ".#.#.", "#####", "#####", ".###.", "..#.." }, { ["#"] = "#c8303c" }) d.p(13, 12, "#ff9a7c") end)
score("pausa", "#c8d0ff", function(d) d.P({ 7, 7, 17, 7, 17, 13, 12, 18, 7, 13 }, "marble", 0.6) d.l(8, 12, 15, 12, INK) d.G(10, 10, { "####", "####" }, { ["#"] = INK }) end)

-- ── Categorie ────────────────────────────────────────────────────────────────
-- Il pacco col nastro e il fiocco; quello di un Timbro ha il suo colore.
local function gift(key, r)
  def(key, function(d)
    d.Q(3, 11, 18, 11, r, 0.52) d.Q(10, 11, 4, 11, "ivory", 0.82) d.Q(2, 7, 20, 5, r, 0.7) d.Q(10, 7, 4, 5, "ivory", 0.92)
    d.P({ 11, 7, 5, 6, 4, 2, 8, 1 }, "ivory", 0.86) d.P({ 13, 7, 19, 6, 20, 2, 16, 1 }, "ivory", 0.74) d.p(7, 4, "#b49a80") d.p(17, 4, "#b49a80") d.B(12, 6, 2.1, 1.9, "ivory", 0.12)
  end)
end
gift("cat:dono:", "gold")
local TC = { ottoni = "#ff8a3d", organo = "#fff27a", archi = "#ff6b6b", legni = "#9dff9a", percussioni = "#d8b27a", coro = "#c4a6ff" }
for t, c in pairs(TC) do gift("cat:dono:" .. t, c) end
-- Il reliquiario d'oro con la finestrella di cristallo e la croce in cima.
def("cat:reliquia:", function(d)
  d.Q(11, 0, 2, 5, "gold", 0.8) d.Q(9, 1, 6, 2, "gold", 0.75) d.P({ 12, 4, 20, 11, 4, 11 }, "gold", 0.66) d.Q(4, 10, 16, 10, "gold", 0.58) d.Q(7, 12, 10, 6, "navy", 0.35) d.P({ 12, 12, 15, 15, 12, 18, 9, 15 }, "crystal", 0.75) d.p(11, 14, "#ffffff") d.Q(2, 19, 20, 3, "gold", 0.66) d.B(12, 8, 1.6, 1.5, "red", 0.15) d.p(5, 14, CREAM) d.p(18, 14, "#7a5228") d.s(20, 5, 1)
end)
-- Il rotolo chiuso col nastro.
def("cat:partitura:", function(d)
  d.C(4, 12, 20, 12, 5.6, "paper", nil, 0.04) d.K(20, 12, 2.4, 5.8, "paper", 0.75) d.A(20, 12, 1, 3, 0, 360, 0.5, "paper", -0.2) d.K(4, 12, 1.8, 5.6, "paper", 0.55) d.Q(10, 6, 4, 12, "water", 0.62) d.P({ 11, 16, 7, 22, 10, 21, 12, 23, 13, 17 }, "water", 0.55) d.B(12, 12, 2.6, 2.6, "red", 0.1) d.l(6, 9, 8, 9, "#a08c6c") d.l(16, 9, 17, 9, "#a08c6c") d.l(5, 13, 8, 13, "#a08c6c")
end)
-- La croma d'oro che brilla.
def("cat:note:", function(d) d.N(8.4, 18.4, "gold", 14, true, 3.6) d.p(6, 17, CREAM) d.s(18, 16, 2) d.s(4, 7, 1) end)
-- Il cuore rosso col riflesso.
def("cat:cura:", function(d) d.P({ 12, 6, 15, 3, 19, 3, 22, 6, 22, 11, 12, 22, 2, 11, 2, 6, 5, 3, 9, 3 }, "red", 0.56, 0.6) d.l(5, 6, 7, 5, "#ffffff") d.p(5, 7, "#ffffff") d.p(5, 8, "#ffe2c4") end)

-- ── A terra e in bottega (più piccoli delle reliquie: si raccolgono di passaggio) ──
-- La nota che lasciano i nemici.
def("cat:terra_nota:", function(d) d.N(10.4, 15, "gold", 7, true, 1.9) end)
-- Il cuore che cura.
def("cat:terra_cura:", function(d) d.P({ 12, 8, 14, 6, 17, 6, 19, 8, 19, 12, 12, 19, 5, 12, 5, 8, 7, 6, 10, 6 }, "red", 0.58, 0.6) d.l(7, 8, 8, 8, "#ffffff") d.p(7, 9, "#ffe2c4") end)
-- Cambia la merce: due frecce che si rincorrono attorno a una moneta.
def("cat:terra_cambio:", function(d)
  d.A(12, 12, 6.6, 6.6, 190, 320, 1, "silver", 0.1) d.P({ 15, 9, 20, 5, 20, 11 }, "silver", 0.8) d.A(12, 12, 6.6, 6.6, 10, 140, 1, "silver", 0.1) d.P({ 9, 15, 4, 19, 4, 13 }, "silver", 0.7) d.K(12, 12, 3.2, 3.2, "gold", 0.7)
end)

-- ── Forme dei Timbri ─────────────────────────────────────────────────────────
-- Ottoni: due trombe incrociate.
def("cat:forma:ottoni", function(d) for _, s in ipairs { -1, 1 } do local X = function(x) return 12 + s * x end d.L(X(-8), 21, X(5), 7, 1.4, "gold", nil, s > 0 and 0.08 or 0) d.P({ X(3), 6.4, X(5), 1, X(11), 7, X(5.6), 9 }, "gold", s > 0 and 0.62 or 0.74) d.L(X(-9), 20.4, X(-7.4), 22, 1, "copper") end d.F(12, 6, 2.4, 6) d.B(12, 14, 2.4, 2.4, "red", 0.1) end)
-- Organo: la facciata di canne.
def("cat:forma:organo", function(d) for i = 0, 6 do local h = math.abs(i - 3) d.C(4 + i * 2.7, 2 + h * 2.4, 4 + i * 2.7, 17, 1.6, "yellow", nil, 0.06) d.p(3.4 + i * 2.7, 13, INK) d.p(4.4 + i * 2.7, 13, INK) end d.Q(1, 16, 22, 6, "wood", 0.58) d.l(2, 18, 21, 18, "#ffcf5c") d.B(12, 19.4, 1.6, 1.4, "red", 0.1) end)
-- Archi: il violino con l'archetto.
def("cat:forma:archi", function(d)
  d.L(13, 10, 19, 3, 1.1, "black", nil, 0.2) d.S({ 19, 3, 20.6, 2, 21, 4 }, 1.2, "copper") d.B(12.4, 10.6, 4.2, 3.8, "red", 0.04) d.B(8, 16, 6, 5.2, "red", 0.04) d.l(18, 4, 7, 17, "#ffe9a0") d.l(8, 11, 9, 13, INK) d.l(12, 15, 13, 17, INK) d.L(7, 17, 5.4, 19, 1.2, "black", nil, 0.1) d.L(21, 20, 8, 2, 0.8, "wood", nil, 0.2) d.w(22, 18, 10, 2, "#fffbe0")
end)
-- Legni: la corona di foglie.
def("cat:forma:legni", function(d) d.A(12, 12, 8, 8, 0, 360, 0.9, "wood") for i = 0, 11 do local a = math.rad(i * 30) local x, y = 12 + math.cos(a) * 8.2, 12 + math.sin(a) * 8.2 d.L(x, y, x + math.cos(a + 0.9) * 2.6, y + math.sin(a + 0.9) * 2.6, 1.9, "green", 0.8, i % 2 == 0 and 0.14 or 0) end for i = 0, 2 do local a = math.rad(i * 120 + 45) d.B(12 + math.cos(a) * 7, 12 + math.sin(a) * 7, 1.4, 1.4, "red", 0.15) end end)
-- Percussioni: il tamburo con le bacchette.
def("cat:forma:percussioni", function(d) d.L(3, 3, 12, 10, 1, "ivory") d.L(21, 3, 12, 10, 1, "ivory") d.B(3, 3, 1.7, 1.6, "wood", 0.1) d.B(21, 3, 1.7, 1.6, "wood", 0.1) d.T(12, 11, 21, { 0, 9, 1, 9 }, "red", 0.06) for i = 0, 3 do d.l(4 + i * 4, 13, 6 + i * 4, 18, "#ffe9a0") d.l(6 + i * 4, 18, 8 + i * 4, 13, "#ffe9a0") end d.T(12, 19, 21, { 0, 9.6, 1, 9.2 }, "bronze", 0.1) d.K(12, 11, 9.8, 3.2, "bronze", 0.7) d.K(12, 10.8, 8.2, 2.3, "bone", 0.84) end)
-- Coro: il corista in preghiera con l'aureola.
def("cat:forma:coro", function(d) d.A(12, 2.8, 5, 1.6, 0, 360, 0.8, "gold", 0.2) d.T(12, 5, 22, { 0, 2, 0.2, 5, 0.4, 5.4, 0.5, 5.4, 1, 9.6 }, "lilac", 0.03) d.B(12, 10.6, 3.6, 4, "black", -0.05) d.B(12, 11.2, 2.8, 3.2, "skin", 0.08) d.p(10, 11, INK) d.p(13, 11, INK) d.p(12, 13, "#8e1c34") d.p(11, 13, "#8e1c34") d.L(7, 19, 11, 15.6, 1.8, "lilac", 1.4) d.L(17, 19, 13, 15.6, 1.8, "lilac", 1.4) d.L(12, 17, 12, 14.4, 1.4, "skin", 0.8, 0.1) d.l(6, 21, 17, 21, "#ffcf5c") end)
end
