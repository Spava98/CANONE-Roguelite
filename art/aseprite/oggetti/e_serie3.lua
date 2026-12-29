-- Terza serie di reliquie: comuni, rare e leggendarie.
return function(def, K)
local INK, CREAM = K.INK, K.CREAM

-- Il corno a spirale d'ottone tirato a lucido, con i bagliori.
def("ottone_lucido", function(d)
  d.A(9.5, 9.5, 6.4, 6.2, 0, 360, 1.3, "gold", 0.05) d.A(9.5, 9.5, 3, 2.8, 0, 360, 0.9, "brass", 0.1) d.S({ 14, 13, 16, 16 }, 1.5, "gold", 2.6) d.P({ 13, 18, 19, 13, 22, 18, 18, 22 }, "gold", 0.72) d.P({ 17, 20, 21, 17, 21, 19, 19, 21 }, "wine", 0.3) d.L(3, 8, 1.8, 3, 0.9, "gold") d.s(18, 5, 2) d.s(4, 19, 1)
end)
-- Il bocchino d'ottone visto di lato, la coppa e il cannello.
def("bocchino", function(d)
  d.L(10, 13, 3, 20, 1.6, "gold", 1.1, 0.05) d.P({ 9, 11, 14, 5, 19, 10, 13, 15 }, "gold", 0.62) d.S({ 13, 3.5, 20.5, 11 }, 1.8, "gold", nil, 0.12) d.l(10, 11, 14, 7, CREAM) d.l(14, 13, 17, 10, "#7a5228") d.L(9, 12.4, 11.6, 15, 1.1, "brass", nil, 0.1) d.s(5, 7, 1)
end)
-- Il pistone della tromba col bottone di madreperla.
def("valvola", function(d)
  d.L(2, 14, 22, 14, 1.8, "gold") d.T(12, 7, 21, { 0, 4, 0.1, 4.6, 1, 4.6 }, "brass", 0.1) d.l(8, 9, 15, 9, "#58432c") d.l(8, 18, 15, 18, "#58432c") d.l(8, 10, 15, 10, "#fffbe0") d.C(12, 3, 12, 7, 1, "silver", nil, 0.1) d.T(12, 1, 4, { 0, 3.6, 1, 4 }, "pale", 0.2) d.p(11, 2, "#ffcad0")
end)
-- Il campanello da banco, la cupola d'ottone col pulsante sulla base di legno.
def("campanello", function(d)
  d.Q(11, 3, 3, 4, "silver", 0.7) d.T(12, 5, 17, { 0, 1.5, 0.12, 4.6, 0.45, 8.2, 1, 9.6 }, "gold", 0.04) d.T(12, 17, 21, { 0, 10.4, 1, 10.4 }, "wood", 0.12) d.l(3, 16, 20, 16, "#7a5228") d.l(7, 9, 5, 13, CREAM) d.p(8, 8, CREAM) d.O(12, 12, 9, 10, 215, 240) d.O(12, 12, 9, 10, 300, 325)
end)
-- La pagina vecchia strappata in diagonale, le note a metà.
def("pagina_strappata", function(d)
  d.P({ 3, 2, 20, 2, 20, 7, 18, 9, 18, 11, 15, 12, 15, 15, 11, 16, 11, 19, 7, 19, 6, 22, 3, 22 }, "paper", 0.62, 0.35) for i = 0, 4 do d.l(5, 5 + i * 3, 17 - i * 2.4, 5 + i * 3, "#8c6c50") end
  for _, q in ipairs { { 7, 7 }, { 12, 4 }, { 10, 10 }, { 6, 14 }, { 15, 7 } } do d.p(q[1], q[2], INK) d.p(q[1] + 1, q[2], INK) d.p(q[1] + 1, q[2] - 1, INK) d.p(q[1] + 1, q[2] - 2, INK) end
  d.l(18, 9, 18, 10, "#fffdf0") d.l(15, 13, 15, 14, "#fffdf0") d.l(11, 17, 11, 18, "#fffdf0") d.P({ 16, 17, 20, 15, 19, 20 }, "paper", 0.75)
end)
-- Il calamaio con l'inchiostro bruno e un tentacolo di seppia che ne esce.
def("inchiostro_seppia", function(d)
  d.S({ 10, 10, 8, 6, 11, 3, 15, 3.5, 15.6, 6.4, 13.6, 7 }, 1.8, "plum", 0.8, 0.12) d.p(8, 7, "#ffcad0") d.p(9, 4, "#ffcad0") d.p(12, 2, "#ffcad0") d.T(12, 9, 21, { 0, 4, 0.2, 4, 0.35, 8.6, 0.9, 9, 1, 7.6 }, "glass", -0.02) d.T(12, 14, 20, { 0, 7.4, 1, 7.4 }, "hair", 0.02) d.T(12, 9, 11, { 0, 5, 1, 5 }, "brass", 0.1) d.l(5, 14, 5, 18, "#ffffff") d.p(6, 13, "#ffffff") d.D(20, 17, 1.6, "hair")
end)
-- Il sigillo di ceralacca rossa sulla lettera, con una colatura.
def("ceralacca_rossa", function(d)
  d.Q(2, 4, 20, 15, "paper", 0.72) d.P({ 2, 4, 22, 4, 13, 12, 11, 12 }, "paper", 0.92, 0.1) d.l(2, 18, 9, 11, "#a08c6c") d.l(21, 18, 14, 11, "#a08c6c") d.L(14, 14, 14.4, 20, 1.5, "red") d.B(12, 12.4, 5, 4.6, "red", 0.08) d.K(12, 12.4, 3, 2.8, "red", 0.45) d.G(10, 10, { "..#.", "..##", "..#.", "###.", "###." }, { ["#"] = "#ffe2c4" })
end)
-- Il fiocco di seta lilla con le code e il nodo d'oro.
def("nastro_di_seta", function(d)
  d.P({ 11, 11, 5, 21, 8, 20, 10, 22, 13, 13 }, "lilac", 0.45) d.P({ 13, 11, 19, 21, 16, 20, 14, 22, 11, 13 }, "lilac", 0.35) d.P({ 11, 10, 6, 3, 2, 4, 1, 10, 3, 14, 8, 13 }, "lilac", 0.72) d.P({ 13, 10, 18, 3, 22, 4, 23, 10, 21, 14, 16, 13 }, "lilac", 0.6) d.l(4, 7, 9, 10, "#6248a0") d.l(4, 11, 9, 11, "#8e70cc") d.l(19, 7, 14, 10, "#6248a0") d.l(19, 11, 14, 11, "#6248a0") d.B(12, 11, 2.4, 2.6, "gold", 0.12)
end)
-- La campanella d'argento al centro dell'anello di sei note.
def("rintocco_d_argento", function(d)
  d.B(12, 16.6, 1.5, 1.4, "iron", 0.1) d.T(12, 7, 16, { 0, 1.4, 0.2, 3, 0.65, 3.8, 1, 5.8 }, "silver", 0.08) d.B(12, 6.6, 1.3, 1.2, "silver")
  for i = 0, 5 do local a = math.rad(i * 60 - 90) local x, y = 11.5 + math.cos(a) * 9.6, 12 + math.sin(a) * 9.4 d.o(x, y, "#ffcf5c") d.o(x + 1, y, "#ffe9a0") d.o(x + 1, y - 1, "#dba441") end
end)
-- La bacchetta di legno col manico di sughero e il puntale d'ottone.
def("bacchetta", function(d) d.L(8, 16, 20, 4, 1.3, "wood", 1, 0.12) d.L(3.6, 20.4, 9, 15, 2.4, "leather", 1.7, 0.12) d.L(19, 5, 20.6, 3.4, 1.4, "gold", 1, 0.1) d.p(5, 18, "#562c22") d.p(7, 17, "#562c22") d.p(4, 20, "#562c22") d.L(8.6, 15.4, 9.4, 14.6, 1.9, "gold") end)
-- La corda tesa tra due piroli, che vibra.
def("corda_tesa", function(d)
  d.L(3.5, 7, 3.5, 17, 1.9, "wood", nil, 0.06) d.L(20.5, 7, 20.5, 17, 1.9, "wood") d.B(3.5, 5.6, 2.6, 2.2, "wood", 0.08) d.B(20.5, 5.6, 2.6, 2.2, "wood") d.S({ 4, 12, 8, 9.6, 12, 9, 16, 9.6, 20, 12 }, 0.6, "gold", nil, -0.1) d.S({ 4, 12, 8, 14.4, 12, 15, 16, 14.4, 20, 12 }, 0.6, "gold", nil, -0.1) d.L(4, 12, 20, 12, 0.9, "silver", nil, 0.25) d.Q(1, 18, 22, 3, "wood", 0.45) d.f(12, 5, "#86cfcf") d.f(9, 6, "#4aa3b4") d.f(15, 6, "#4aa3b4")
end)
-- La lucerna d'ottone a olio, col beccuccio e la fiamma.
def("lume", function(d)
  d.A(19, 12, 3, 3.4, -110, 110, 0.9, "gold") d.P({ 2, 9, 5, 9, 9, 12, 9, 17, 6, 15 }, "gold", 0.65) d.T(13, 9, 18, { 0, 2, 0.2, 5, 0.55, 7, 1, 3 }, "gold", 0.04) d.B(13, 8.6, 1.5, 1.4, "gold", 0.1) d.T(13, 18, 21, { 0, 2, 1, 5.4 }, "brass", 0.08) d.F(3.4, 8.5, 2.2, 7) d.l(9, 12, 10, 11, CREAM)
end)
-- Il tappo di sughero inclinato, coi buchini.
def("tappo_di_sughero", function(d)
  d.P({ 4, 6, 20, 6, 18.6, 20, 5.4, 20 }, "leather", 0.74, 0.4) d.K(12, 19.6, 6.8, 2.2, "leather", 0.5) d.K(12, 6, 8.2, 3.4, "leather", 0.92)
  for _, q in ipairs { { 7, 12 }, { 10, 16 }, { 13, 12 }, { 16, 15 }, { 8, 18 }, { 15, 18 }, { 17, 11 } } do d.p(q[1], q[2], "#562c22") d.p(q[1] + 1, q[2], "#80482c") d.p(q[1], q[2] + 1, "#f4d4a4") end for _, q in ipairs { { 8, 5 }, { 12, 7 }, { 14, 4 }, { 16, 6 }, { 10, 4 } } do d.p(q[1], q[2], "#80482c") end
end)
-- Il nastro rosso a coda di rondine con la moneta d'oro cucita sopra.
def("segnalibro_rosso", function(d)
  d.P({ 6, 1, 18, 1, 18, 22, 12, 17, 6, 22 }, "red", 0.52, 0.35) d.l(7, 2, 7, 18, "#ff9a7c") d.l(16, 2, 16, 18, "#8e1c34") d.l(8, 3, 15, 3, "#ffcf5c") d.K(12, 10, 4.6, 4.6, "gold", 0.68) d.G(10, 7, { "..#.", "..##", "..#.", "###.", "###." }, { ["#"] = "#7a5228" })
end)
-- Il soffietto a mano, le assicelle di legno, la pelle a pieghe e il beccuccio.
def("mantice_piccolo", function(d)
  d.L(16, 12, 22, 12, 1.1, "brass", 0.8, 0.1) d.P({ 3, 7, 17, 11, 17, 13, 3, 18 }, "wine", 0.35) for i = 0, 3 do d.l(5 + i * 3, 8 + i, 5 + i * 3, 16 - i, "#a02c3c") end d.P({ 1, 4, 10, 3, 17, 10, 16, 12, 9, 9, 1, 7 }, "wood", 0.72) d.P({ 1, 18, 9, 15, 16, 12, 17, 14, 10, 21, 1, 21 }, "wood", 0.5) d.p(9, 6, "#ffcf5c") d.p(9, 18, "#ffcf5c") d.p(4, 5, "#ffcf5c") d.p(4, 19, "#ffcf5c")
end)
-- La matita appuntita, la grafite scura che luccica.
def("grafite", function(d)
  d.C(6, 18, 15, 9, 2.7, "amber", nil, 0.04) d.P({ 13, 7, 17, 11, 21, 3 }, "ivory", 0.75) d.P({ 18.6, 5, 20, 6.4, 22, 2 }, "black", 0.45) d.L(4.6, 19.4, 5.4, 18.6, 2.9, "silver", nil, 0.05) d.L(3, 21, 3.8, 20.2, 2.3, "pink") d.l(8, 18, 16, 10, "#964420") d.S({ 9, 21, 13, 19.6, 16, 21, 20, 19.4 }, 0.7, "black", nil, 0.3)
end)
-- La provetta sottile col tappo e l'acqua azzurra.
def("fiala_d_acqua", function(d)
  d.Q(9, 1, 6, 4, "leather", 0.72) d.L(12, 7, 12, 19, 4, "glass", nil, 0.06) d.Q(7, 5, 10, 2, "glass", 0.8) d.g.part() d.L(12, 12, 12, 18.6, 3, "water", nil, 0.12) d.K(12, 11, 3, 1.2, "water", 0.85) d.l(9, 8, 9, 18, "#ffffff") d.p(13, 15, "#f6ffff") d.p(12, 18, "#f6ffff") d.p(14, 13, "#f6ffff")
end)
-- La bussola d'ottone con l'ago rosso.
def("bussola", function(d)
  d.A(12, 2.6, 1.8, 1.6, 0, 360, 0.8, "gold") d.K(12, 13, 9.4, 9.2, "gold", 0.6) d.K(12, 13, 7.2, 7, "ivory", 0.8) for _, q in ipairs { { 11, 7 }, { 12, 7 }, { 11, 18 }, { 12, 18 }, { 6, 12 }, { 6, 13 }, { 17, 12 }, { 17, 13 } } do d.p(q[1], q[2], "#54465a") end
  d.P({ 16, 8, 13.5, 14, 10.5, 12 }, "red", 0.62) d.P({ 8, 18, 10.5, 12, 13.5, 14 }, "navy", 0.6) d.p(12, 13, "#ffcf5c") d.p(11, 12, "#ffcf5c")
end)
-- Il tamburello di legno coi sonagli d'ottone.
def("tamburello", function(d)
  d.K(12, 12, 10.2, 10.2, "wood", 0.62) d.K(12, 12, 7.4, 7.4, "bone", 0.72) d.l(8, 8, 11, 6, "#ffffff") d.p(14, 15, "#beb49a") d.p(15, 14, "#beb49a") for i = 0, 5 do local a = math.rad(i * 60 + 30) d.B(12 + math.cos(a) * 9, 12 + math.sin(a) * 9, 2.3, 1.9, "gold", 0.12) end d.O(12, 12, 11.4, 11.4, -8, 8, "#ffe9a0") d.O(12, 12, 11.4, 11.4, 172, 188, "#ffe9a0")
end)
-- La lente d'ingrandimento col manico di legno.
def("lente", function(d)
  d.L(15, 15, 21, 21, 1.8, "wood", 2.2, 0.08) d.L(14, 14, 15.6, 15.6, 1.4, "gold") d.K(9.5, 9.5, 8, 8, "gold", 0.62) d.K(9.5, 9.5, 6, 6, "water", 0.66) d.l(5, 8, 8, 5, "#ffffff") d.l(6, 9, 9, 6, "#f6ffff") d.p(12, 12, "#f6ffff") d.p(13, 11, "#aeeafa")
end)
-- L'orologio da tasca d'oro, con la catenella.
def("pendolo_tascabile", function(d)
  d.S({ 11, 4, 15, 1.6, 19, 3, 21, 7, 20.4, 11 }, 0.8, "gold", nil, -0.02) d.B(10.5, 4, 2, 1.7, "gold", 0.1) d.K(10.5, 13.4, 9, 8.8, "gold", 0.62) d.K(10.5, 13.4, 6.8, 6.6, "ivory", 0.84) for i = 0, 11 do local a = i * math.pi / 6 d.p(10 + math.cos(a) * 5.6, 13 + math.sin(a) * 5.4, "#84706c") end d.l(10, 13, 10, 9, INK) d.l(10, 13, 13, 15, INK) d.p(10, 13, "#c8303c")
end)
-- Il riquadro di tessuto a trama e ordito, rosso e avorio intrecciati.
def("trama", function(d)
  d.P({ 3, 3, 21, 3, 21, 21, 3, 21 }, "red", 0.5, 0.3) for j = 0, 5 do for i = 0, 5 do if (i + j) % 2 == 0 then d.G(3 + i * 3, 3 + j * 3, { "ab.", "bc.", "..." }, { a = "#fffbe0", b = "#f1e6c0", c = "#b49a80" }) else d.G(3 + i * 3, 3 + j * 3, { ".a.", "ab.", "..." }, { a = "#ff9a7c", b = "#8e1c34" }) end end end
  for i = 0, 5 do d.o(4 + i * 3, 1, "#d8c49a") d.o(4 + i * 3, 2, "#f1e6c0") d.o(4 + i * 3, 21, "#f1e6c0") d.o(4 + i * 3, 22, "#d8c49a") end
end)
-- Il cerotto in diagonale col cuscinetto al centro.
def("cerotto", function(d)
  d.L(5, 19, 19, 5, 3.9, "skin", nil, 0.02) d.P({ 7, 12, 12, 7, 17, 12, 12, 17 }, "bone", 0.78) for _, q in ipairs { { 5, 18 }, { 7, 19 }, { 4, 20 }, { 6, 16 }, { 17, 5 }, { 19, 6 }, { 19, 3 }, { 17, 8 } } do d.p(q[1], q[2], "#ac6e60") end d.B(12, 12, 2, 1.8, "red", 0.05)
end)
-- Il bottone d'oro a quattro fori, cucito col filo rosso.
def("bottone_d_oro", function(d)
  d.K(12, 12, 10, 9.8, "gold", 0.66) d.K(12, 12, 7.4, 7.2, "gold", 0.52)
  for _, q in ipairs { { 8, 8 }, { 14, 8 }, { 8, 14 }, { 14, 14 } } do d.G(q[1], q[2], { "##", "##" }, { ["#"] = "#24161e" }) end
  for _, x in ipairs { 8, 14 } do d.l(x, 9, x, 14, "#ee5a50") d.l(x + 1, 9, x + 1, 14, "#8e1c34") end d.p(4, 8, CREAM) d.p(5, 7, CREAM) d.p(6, 6, CREAM) d.p(7, 5, CREAM) d.S({ 15, 16, 18, 18, 19, 22 }, 0.8, "red")
end)
-- La scatola di fiammiferi aperta, le capocchie rosse e uno acceso.
def("fiammifero", function(d)
  for i = 0, 3 do d.C(5 + i * 3.4, 6, 5 + i * 3.4, 13, 0.8, "ivory") d.B(5 + i * 3.4, 6, 1.5, 1.6, "red", 0.1) end d.C(18.6, 13, 19.6, 7, 0.8, "ivory") d.F(19.4, 7.5, 2, 6.5) d.Q(2, 12, 19, 9, "navy", 0.55) d.Q(5, 14, 13, 5, "gold", 0.65) d.F(11, 18, 1.6, 4) d.l(2, 20, 20, 20, "#a02c3c")
end)
-- L'osso bianco con la colla ambrata che ci cola sopra.
def("colla_d_osso", function(d)
  d.L(6, 15, 18, 9, 2.2, "bone", nil, 0.06) for _, q in ipairs { { 4, 13.4 }, { 5.6, 18 }, { 18.4, 6 }, { 20, 10.4 } } do d.B(q[1], q[2], 2.9, 2.8, "bone", 0.06) end d.P({ 8, 11, 14, 8, 16, 11, 15, 14, 14, 17, 12, 14, 10, 20, 9, 15 }, "amber", 0.72) d.l(10, 11, 13, 10, "#fffbd8") d.D(14, 18, 1.5, "amber")
end)
-- La tromba d'argento col drappo rosso appeso.
def("tromba_d_argento", function(d)
  d.P({ 5, 8, 16, 8, 16, 19, 13, 17, 10.5, 20, 8, 17, 5, 19 }, "red", 0.55) d.G(9, 11, { "..#..", ".###.", "..#..", "..#.." }, { ["#"] = "#ffcf5c" }) d.L(2, 6, 16, 6, 1.4, "silver", nil, 0.06) d.P({ 14, 5, 18, 4, 22, 1, 22, 12, 18, 9, 14, 8 }, "silver", 0.68) d.L(1.6, 4.8, 1.6, 7.4, 1, "silver") d.l(5, 18, 5, 18, "#ffcf5c") d.l(5, 9, 15, 9, "#ffcf5c")
end)
-- Il profilo che canta in una direzione e la nota che risponde dall'altra.
def("controcanto", function(d)
  d.P({ 4, 2, 11, 2, 13, 5, 13, 8, 15, 10, 13, 11, 13, 12, 10, 13, 13, 15, 12, 18, 9, 18, 9, 22, 3, 22, 1, 12, 1, 6 }, "skin", 0.62) d.P({ 4, 1, 11, 1, 13, 5, 8, 6, 6, 10, 6, 17, 3, 17, 1, 12, 1, 5 }, "hair", 0.5) d.l(10, 7, 11, 7, INK) d.p(11, 13, "#560f2a") d.p(12, 13, "#560f2a") d.p(11, 14, "#560f2a") d.N(18, 19, "cold", 9, true, 2.2) d.fl(15, 13, 16, 13, "#ffe9a0") d.fl(16, 7, 18, 6, "#ffcf5c")
end)
-- Il cantante solo nel fascio di luce del riflettore.
def("assolo", function(d)
  d.P({ 9, 3, 15, 3, 21, 20, 3, 20 }, "amber", 0.42, 0.05) d.P({ 10, 3, 14, 3, 17, 20, 7, 20 }, "yellow", 0.74, 0.05) d.K(12, 20, 10.4, 2.4, "yellow", 0.85) d.Q(8, 1, 8, 3, "iron", 0.6)
  d.T(12, 11, 21, { 0, 2, 0.3, 2.8, 1, 4.6 }, "navy", 0.08) d.S({ 10, 13, 6.4, 13, 5, 9 }, 1.2, "navy") d.S({ 14, 13, 17.6, 13, 19, 9 }, 1.2, "navy") d.B(5, 8.4, 1.3, 1.3, "skin", 0.1) d.B(19, 8.4, 1.3, 1.3, "skin", 0.1) d.B(12, 7.6, 3.6, 2.9, "hair", 0.05) d.B(12, 9, 2.8, 2.6, "skin", 0.14) d.p(10, 8, INK) d.p(13, 8, INK) d.p(11, 10, "#8e1c34") d.p(12, 10, "#8e1c34")
end)
-- Il timpano di rame sulle zampe, con la pelle tesa e i tiranti.
def("timpano", function(d)
  d.L(6, 15, 3.6, 21.6, 1, "iron", nil, 0.1) d.L(18, 15, 20.4, 21.6, 1, "iron", nil, 0.1) d.L(12, 17, 12, 21.6, 1, "iron") d.T(12, 6, 19, { 0, 9.8, 0.4, 9.2, 0.8, 5.6, 1, 2 }, "copper", 0.05) d.K(12, 6, 10, 3.4, "silver", 0.6) d.K(12, 6, 8.4, 2.5, "bone", 0.82) for i = 0, 3 do d.l(4 + i * 5, 9, 4 + i * 5, 12, "#e4eef0") end
end)
-- Due note unite dalla legatura che le abbraccia.
def("legatura", function(d)
  d.N(5.4, 20, "cold", 10, false, 2.8) d.N(16.6, 16, "water", 10, false, 2.8) d.S({ 7, 7.6, 9, 4, 13, 1.8, 17, 1.8, 20, 3.8 }, 1.2, "gold", nil, 0.1) d.s(12, 10, 1)
end)
-- La cupola di vetro col fiore congelato dentro, sulla base di pietra.
def("fermacarte", function(d)
  d.B(12, 11.6, 9.4, 9, "glass", 0.02) d.C(12, 12, 12, 17, 0.8, "green") d.L(12, 15, 15, 13.6, 1, "green") for i = 0, 4 do local a = math.rad(i * 72 - 90) d.B(12 + math.cos(a) * 2.6, 9.4 + math.sin(a) * 2.6, 1.8, 1.8, "pink", 0.1) end d.B(12, 9.4, 1.5, 1.5, "gold", 0.2) d.T(12, 17, 21, { 0, 10, 1, 10.4 }, "stone", 0.12) d.l(5, 9, 8, 5, "#ffffff") d.l(5, 10, 5, 12, "#ffffff") d.p(17, 14, "#d8f6e8")
end)
-- La forchetta a tre rebbi che risuona.
def("forchetta_d_argento", function(d)
  d.L(12, 13, 12, 21, 1.2, "silver", 1.9, 0.05) d.L(7.6, 2, 7.6, 9, 1.1, "silver", nil, 0.1) d.L(12, 2, 12, 9, 1.1, "silver", nil, 0.1) d.L(16.4, 2, 16.4, 9, 1.1, "silver", nil, 0.05) d.P({ 6.4, 8, 18, 8, 17, 12, 13, 15, 11, 15, 7, 12 }, "silver", 0.72) d.fl(3, 3, 3, 9, "#86cfcf") d.fl(20, 3, 20, 9, "#86cfcf") d.fl(1, 5, 1, 7, "#4aa3b4") d.fl(22, 5, 22, 7, "#4aa3b4")
end)
-- La finestra gotica a piombo, coi vetri rossi, blu e d'oro.
def("vetrata", function(d)
  d.P({ 4, 22, 4, 10, 7, 4, 12, 1, 17, 4, 20, 10, 20, 22 }, "stone", 0.6) d.P({ 6, 20, 6, 10, 8, 6, 12, 3, 16, 6, 18, 10, 18, 20 }, "black", 0.1, 0)
  local c = { "#c8303c", "#3c62a8", "#ffcf5c", "#6ab854", "#5c8ace", "#ee5a50" } for j = 0, 2 do for i = 0, 2 do local q = c[(i * 2 + j * 3) % 6 + 1] d.Q(7 + i * 4 - (i > 1 and 0 or 0), 11 + j * 3, 3, 2, q, 0.7) end end d.K(12, 7, 2.9, 2.9, "gold", 0.8) d.K(12, 7, 1.4, 1.4, "red", 0.6) d.l(8, 9, 8, 9, "#5c8ace") d.l(15, 9, 15, 9, "#5c8ace") d.Q(3, 20, 18, 2, "stone", 0.75)
end)
-- La vecchia campana di bronzo con la patina verde, che manda l'onda del rintocco.
def("campana_di_bronzo", function(d)
  d.A(12, 3, 2, 1.6, 180, 360, 0.9, "verd") d.B(12, 18, 2, 1.6, "iron", 0.1) d.T(12, 3, 17, { 0, 2, 0.15, 4.4, 0.6, 5.6, 0.9, 7.8, 1, 8.4 }, "bronze", 0.04) for _, q in ipairs { { 9, 6 }, { 8, 9 }, { 13, 5 }, { 15, 10 }, { 14, 13 }, { 7, 14 }, { 11, 12 }, { 17, 15 } } do d.G(q[1], q[2], { "##", ".#" }, { ["#"] = "#569c7e" }) d.p(q[1], q[2], "#90cca6") end d.l(6, 14, 17, 14, "#70382c") d.O(12, 19, 11, 3.4, 10, 170) d.O(12, 18, 8, 2, 20, 160, "#4aa3b4")
end)
-- Il librone di cuoio con gli angoli d'ottone e le cinghie.
def("rilegatura", function(d)
  d.P({ 6, 20, 21, 19, 21, 22, 6, 22 }, "paper", 0.7) d.Q(3, 2, 18, 18, "leather", 0.58) d.Q(3, 2, 4, 20, "leather", 0.42) for i = 0, 2 do d.l(3, 5 + i * 6, 6, 5 + i * 6, "#dba441") end d.Q(17, 2, 4, 4, "gold", 0.7) d.Q(17, 16, 4, 4, "gold", 0.6) d.Q(7, 9, 14, 3, "black", 0.4) d.Q(17, 8, 4, 5, "gold", 0.7) d.p(18, 10, INK) d.l(9, 4, 14, 4, "#d49c68") d.l(9, 17, 14, 17, "#d49c68")
end)
-- Il rigo musicale con la chiave e le note che salgono.
def("pentagramma", function(d)
  for i = 0, 4 do d.w(1, 6 + i * 3, 22, 6 + i * 3, i % 2 == 0 and "#86cfcf" or "#4aa3b4") end d.S({ 5, 20, 4, 5, 6, 3.6, 6.4, 7, 2.6, 12, 5, 15.6, 7.6, 13.6, 5, 11.6 }, 0.85, "gold", nil, 0.1) d.N(11, 17, "gold", 6, false, 1.8) d.N(15, 13, "gold", 6, false, 1.8) d.N(19.4, 9, "gold", 6, false, 1.8)
end)
-- Il corista incappucciato con la bocca cucita, e le tre note che partono da sole.
def("corista_muto", function(d)
  d.T(12, 5, 22, { 0, 1.6, 0.2, 5.6, 0.45, 6.4, 0.55, 6, 1, 9.4 }, "rose", 0.02) d.B(12, 12, 4.4, 4.8, "black", 0.02) d.B(12, 12.6, 3.4, 3.6, "skin", 0.02) d.l(10, 11, 10, 11, INK) d.l(13, 11, 13, 11, INK) d.l(10, 14, 14, 14, "#560f2a") d.p(10, 13, INK) d.p(12, 13, INK) d.p(14, 13, INK) d.p(11, 15, INK) d.p(13, 15, INK) d.l(12, 18, 12, 21, "#ffcf5c")
  for i, q in ipairs { { 3, 8 }, { 11, 3 }, { 19, 8 } } do d.o(q[1], q[2], "#ffcf5c") d.o(q[1] + 1, q[2], "#ffe9a0") d.o(q[1] + 1, q[2] - 1, "#dba441") d.o(q[1] + 1, q[2] - 2, "#dba441") end
end)
-- La lastra di pietra e i cerchi dell'eco, viola, che si moltiplicano.
def("eco_di_pietra", function(d)
  d.P({ 6, 5, 9, 2, 15, 2, 18, 5, 18, 20, 6, 20 }, "stone", 0.55) d.Q(4, 19, 16, 3, "stone", 0.65) d.A(12, 10, 3.6, 3.6, 0, 360, 0.6, "purple", 0.15) d.K(12, 10, 1.4, 1.4, "lilac", 0.8) d.l(8, 15, 10, 17, "#102036") d.l(10, 17, 9, 18, "#102036") d.O(12, 10, 8.4, 8, -50, 50, "#ac6ce0") d.O(12, 10, 8.4, 8, 130, 230, "#ac6ce0") d.O(12, 10, 10.8, 10, -40, 40, "#8040bc") d.O(12, 10, 10.8, 10, 140, 220, "#8040bc")
end)
-- La nota acuta con la parentesi tratteggiata dell'ottava sopra.
def("ottava_alta", function(d)
  d.G(1, 1, { ".##.", "#..#", ".##.", "#..#", "#..#", ".##." }, { ["#"] = "#ffcf5c" }, true) for i = 0, 3 do d.w(7 + i * 4, 3, 8 + i * 4, 3, "#ffe9a0") end d.w(21, 3, 21, 7, "#ffcf5c") d.N(12, 19, "water", 11, true, 3) d.s(5, 13, 1, "#86cfcf")
end)
-- Il segno della coda con il lungo strascico che si allontana.
def("coda_lunga", function(d)
  d.S({ 9, 13, 14, 17, 18, 17.6, 22, 21 }, 1.7, "cold", 0.6) d.S({ 9, 15, 13, 20, 17, 21.4 }, 1.2, "purple", 0.6) d.w(9, 1, 9, 18, "#ffe9a0") d.w(1, 9, 17, 9, "#ffe9a0") d.A(9, 9.4, 4.6, 5.4, 0, 360, 1.4, "gold", 0.08) d.p(9, 9, "#ffe9a0")
end)
-- La luna sopra le onde, e il lampo che ci si specchia.
def("marea", function(d)
  d.P({ 10, 1, 15, 2, 18, 6, 17, 11, 12, 14, 7, 12, 12, 11, 14, 7, 13, 3 }, "yellow", 0.82) d.P({ 1, 14, 4, 12, 8, 14, 12, 16, 16, 14, 19, 12, 22, 14, 22, 21, 1, 21 }, "water", 0.55) d.S({ 1.5, 14.5, 4, 12.6, 8, 14.6, 12, 16.4, 16, 14.4, 19, 12.6, 22, 14.4 }, 0.7, "pale", nil, 0.3) d.Z({ 12, 15, 10, 18, 13, 18, 11, 21 }, "#ffe27a", 1) d.l(3, 18, 7, 18, "#aeeafa") d.l(16, 18, 20, 18, "#aeeafa") d.f(4, 4, "#fffbe0") d.f(6, 8, "#83a2a8") d.f(21, 3, "#83a2a8")
end)
-- La facciata d'organo con le canne d'oro e la cassa scura.
def("grande_organo", function(d)
  for i = 0, 8 do local h = ({ 7, 5, 4, 3, 1, 3, 4, 5, 7 })[i + 1] d.C(3.6 + i * 2.1, h, 3.6 + i * 2.1, 15, 1.25, "gold", nil, 0.05) d.p(3 + i * 2.1, 12, INK) end
  d.Q(1, 14, 22, 8, "wood", 0.5) d.Q(1, 5, 2, 10, "wood", 0.6) d.Q(21, 5, 2, 10, "wood", 0.5) d.Q(5, 16, 14, 2, "ivory", 0.85) for i = 0, 5 do d.p(6 + i * 2, 16, INK) end d.K(12, 20.4, 2, 1.2, "gold", 0.7) d.l(2, 14, 21, 14, "#dba441")
end)
-- Tre coristi incappucciati di seta bianca sotto l'aureola che non finisce.
def("coro_infinito", function(d)
  local function m(x, y) d.T(x, y, 22, { 0, 1, 0.2, 3, 0.4, 3.4, 1, 5 }, "rose", 0.1) d.B(x, y + 4.4, 2, 2.4, "skin", 0.05) d.p(x - 1, y + 4, INK) d.p(x + 1, y + 4, INK) d.p(x, y + 6, "#560f2a") end
  d.A(8.6, 3, 3, 1.6, 0, 360, 0.7, "gold", 0.2) d.A(15.4, 3, 3, 1.6, 0, 360, 0.7, "gold", 0.2) m(5.5, 8) m(18.5, 8) m(12, 6)
end)
-- La vecchia partitura arrotolata, le note sbiadite e il bordo bruciato.
def("partitura_perduta", function(d)
  d.P({ 4, 4, 20, 4, 20, 14, 18, 16, 19, 18, 15, 20, 4, 20 }, "paper", 0.55, 0.35) for i = 0, 3 do d.l(6, 8 + i * 3, 17, 8 + i * 3, "#a08c6c") end d.l(20, 13, 18, 15, "#432620") d.l(18, 16, 18, 18, "#432620") d.l(17, 18, 14, 19, "#432620") d.p(17, 16, "#c0402c") d.p(16, 18, "#f07830") d.p(19, 12, "#f07830")
  d.L(4, 3.6, 20, 3.6, 2.2, "paper", nil, 0.06) d.L(3.4, 20, 13, 20, 1.9, "paper") d.p(20, 3, "#432620") for _, q in ipairs { { 8, 10 }, { 12, 7 }, { 14, 12 } } do d.p(q[1], q[2], "#6c5850") d.p(q[1] + 1, q[2], "#6c5850") d.p(q[1] + 1, q[2] - 1, "#a08c6c") d.p(q[1] + 1, q[2] - 2, "#a08c6c") end d.f(21, 17, "#f07830") d.f(20, 20, "#c0402c")
end)
-- La bacchetta d'oro con la gemma in cima e la scia di stelle.
def("bacchetta_del_maestro", function(d)
  d.L(4, 20, 16, 8, 1.4, "gold", 1.1, 0.08) d.L(3.6, 20.4, 6.6, 17.4, 2.2, "red", 1.7) d.L(15, 9, 16, 8, 2.2, "gold") d.B(18, 6, 3.2, 3.2, "red", 0.14) d.p(17, 4, "#ffffff") d.s(5, 6, 2) d.s(10, 3, 1) d.s(20, 14, 1) d.f(8, 10, "#ffcf5c")
end)
-- La campana d'oro che splende, coi raggi.
def("campana_d_oro", function(d)
  d.B(12, 18.6, 2, 1.7, "bronze", 0.1) d.B(12, 5, 1.6, 1.5, "gold") d.T(12, 5, 18, { 0, 1.8, 0.15, 4, 0.6, 5.2, 0.9, 7.6, 1, 8.2 }, "gold", 0.1) d.l(7, 15, 16, 15, "#7a5228") d.l(9, 8, 8, 13, CREAM)
  for _, q in ipairs { { 12, 0, 12, 1 }, { 4, 3, 6, 5 }, { 20, 3, 18, 5 }, { 1, 10, 3, 10 }, { 21, 10, 23, 10 }, { 1, 20, 3, 18 }, { 22, 20, 21, 18 } } do d.fl(q[1], q[2], q[3], q[4], "#ffe9a0") end
end)
-- La pausa di semiminima d'oro, ferma nel cerchio del tempo sospeso.
def("silenzio_d_oro", function(d)
  d.K(12, 12, 10.6, 10.6, "gold", 0.55) d.K(12, 12, 8.6, 8.6, "navy", 0.26) for i = 0, 11 do local a = i * math.pi / 6 d.p(11.5 + math.cos(a) * 7.4, 11.5 + math.sin(a) * 7.4, "#5c8ace") end
  d.G(9, 5, { ".#....", ".##...", "..##..", "..###.", ".####.", ".###..", "..##..", "...##.", ".####.", "##oo#.", "##....", ".##...", "..#..." }, { ["#"] = "#ffcf5c", o = "#dba441" }) d.p(10, 6, CREAM) d.p(12, 8, CREAM) d.p(11, 9, CREAM)
end)
-- La fiamma bianca e d'oro nella coppa d'oro, che non si spegne.
def("fiamma_eterna", function(d)
  d.F(12, 13, 5, 12, "yellow") d.F(12, 13, 2.6, 7, "bone") d.T(12, 12, 18, { 0, 8, 0.2, 8, 1, 2.4 }, "gold", 0.06) d.T(12, 18, 22, { 0, 1.6, 0.5, 1.8, 1, 5.4 }, "gold", 0.04) d.B(12, 14.8, 1.6, 1.4, "red", 0.2) d.s(4, 6, 1) d.s(20, 5, 1)
end)
-- Il vecchio libro rosso aperto con la penna d'oca.
def("manoscritto", function(d)
  d.P({ 1, 9, 12, 11, 23, 9, 23, 20, 12, 22, 1, 20 }, "red", 0.45) d.P({ 2, 8, 7, 7, 12, 10, 12, 20, 7, 18, 2, 18 }, "paper", 0.86) d.P({ 12, 10, 17, 7, 22, 8, 22, 18, 17, 18, 12, 20 }, "paper", 0.72) for i = 0, 2 do d.l(4, 10 + i * 3, 9, 11 + i * 3, "#6c5850") d.l(14, 12 + i * 3, 19, 11 + i * 3, "#6c5850") end
  d.S({ 13, 14, 16, 8, 21, 1.6 }, 0.8, "bone", 2, 0.1) d.p(13, 14, INK) d.p(18, 5, "#8c8278") d.p(20, 3, "#8c8278")
end)
end
