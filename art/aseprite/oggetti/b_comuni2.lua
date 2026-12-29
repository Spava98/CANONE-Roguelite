-- Reliquie comuni, seconda parte.
return function(def, K)
local INK, CREAM = K.INK, K.CREAM

-- Il segno di ritornello con la freccia d'oro che riporta indietro.
def("ritornello", function(d)
  d.A(11, 9, 8, 6, 200, 350, 1.3, "gold") d.P({ 1, 5, 8, 7, 3, 12 }, "gold", 0.75)
  d.Q(18, 7, 4, 15, "marble", 0.6) d.Q(14, 7, 2, 15, "marble", 0.75) d.B(10, 13, 2, 2, "gold", 0.15) d.B(10, 18, 2, 2, "gold", 0.15)
end)
-- Il pugnaletto d'ottone col manico di legno, il sangue che gocciola dalla punta.
def("lama_di_ottone", function(d)
  d.L(4, 20, 8, 16, 1.8, "leather") d.B(3.8, 20.2, 2.2, 2.2, "brass")
  d.P({ 8, 14, 17, 4, 21, 2, 19, 7, 10, 16 }, "gold", 0.7) d.P({ 9, 15, 20, 3, 19, 7, 10, 16 }, "gold", 0.42)
  d.L(5.5, 12.5, 11.5, 18.5, 1.3, "brass", nil, 0.1)
  d.p(19, 3, "#c8303c") d.p(20, 3, "#8e1c34") d.p(18, 5, "#c8303c") d.p(19, 5, "#c8303c") d.p(18, 6, "#8e1c34") d.D(19.5, 9, 1.5, "red")
end)
-- La mazza da timpano con la testa di feltro bianco e le stelline.
def("mazzuolo", function(d)
  d.L(3.5, 20.5, 14, 10, 1.3, "wood", nil, 0.1) d.L(3.5, 20.5, 6, 18, 1.7, "red")
  d.B(15.5, 8.5, 5.6, 5.4, "ivory", 0.06) d.L(11.8, 10, 14, 12.2, 1.1, "brass")
  d.t(17, 11, -0.15) d.t(14, 6, 0.1) d.t(18, 8, -0.12) d.s(6, 5, 2, "#ffcf5c") d.s(20, 17, 1, "#ffcf5c")
end)
-- Il turibolo d'ottone appeso alle catenelle, coi fori e il fumo che sale.
def("incenso", function(d)
  d.w(12, 1, 5, 11, "#b4924c") d.w(12, 1, 18, 11, "#b4924c") d.w(12, 1, 12, 6, "#dabe74") d.p(9, 5, INK) d.p(15, 5, INK)
  d.T(12, 7, 12, { 0, 1, 0.4, 4, 1, 6.6 }, "gold") d.T(12, 12, 19, { 0, 7.4, 0.25, 7.4, 1, 3 }, "gold") d.T(12, 19, 21, { 0, 2, 1, 4.5 }, "brass")
  for i = 0, 3 do d.p(7 + i * 3, 14, "#f07830") d.p(7 + i * 3, 15, "#7a1c2c") end d.p(10, 9, INK) d.p(13, 9, INK)
  for i, q in ipairs { { 19, 9 }, { 20, 8 }, { 20, 7 }, { 19, 6 }, { 18, 5 }, { 18, 4 }, { 19, 3 }, { 20, 2 }, { 3, 9 }, { 2, 8 }, { 2, 7 }, { 3, 6 }, { 4, 5 }, { 3, 4 } } do d.f(q[1], q[2], i % 3 == 0 and "#dae0e6" or "#868eae") end
end)
-- Il foglio nuovo coi pentagrammi vuoti e l'angolo che si arriccia.
def("carta_da_musica", function(d)
  d.Q(6, 1, 15, 19, "paper", 0.45) d.P({ 3, 3, 18, 3, 18, 17, 14, 21, 3, 21 }, "paper", 0.88, 0.2)
  for s = 0, 2 do for k = 0, 2 do d.l(5, 5 + s * 5 + k, 16 - (s == 2 and 2 or 0), 5 + s * 5 + k, k == 1 and "#eadbb0" or "#3c62a8") end end
  d.P({ 14, 21, 14, 17, 18, 17 }, "paper", 0.5)
end)
-- La selce grigia e l'acciarino a C, con le scintille.
def("pietra_focaia", function(d)
  d.P({ 2, 13, 6, 8, 12, 9, 15, 14, 12, 20, 5, 21 }, "stone", 0.42) d.P({ 2, 13, 6, 8, 12, 9, 8, 13 }, "stone", 0.75) d.P({ 8, 13, 12, 9, 15, 14, 12, 20 }, "stone", 0.3)
  d.l(4, 15, 6, 18, "#83a2a8")
  d.A(16.5, 10, 4, 5.5, 110, -110, 1.7, "silver") 
  d.s(12, 4, 2, "#ffb040") d.f(8, 3, "#f07830") d.f(6, 5, "#ffe27a") d.f(10, 6, "#ffe27a") d.f(9, 1, "#c0402c")
end)
-- Il grappolo di quarzo viola con un lampo che ci rimbalza dentro.
def("cristallo", function(d)
  local function q(x, y0, y1, w, lean) d.P({ x + lean, y0, x + w, y0 + 4, x + w, y1, x, y1, x, y1, x - w, y1, x - w, y0 + 4 }, "crystal", 0.5) d.P({ x + lean, y0, x - 1, y0 + 5, x - 1, y1, x - w, y1, x - w, y0 + 4 }, "crystal", 0.82, 0.2) end
  q(17, 7, 19, 3, 1) q(6, 8, 19, 3, -1) q(12, 1, 19, 4, 0)
  d.T(12, 17, 21, { 0, 8, 0.5, 10, 1, 8 }, "plum")
  d.l(13, 6, 11, 9, "#ffffff") d.l(11, 9, 14, 11, "#c9f0dc") d.l(14, 11, 12, 15, "#ffffff") d.s(20, 4, 1, "#b8bffa")
end)
-- La spugna gialla bucherellata che gocciola acqua.
def("spugna", function(d)
  d.P({ 3, 7, 7, 4, 21, 4, 21, 13, 18, 17, 3, 17 }, "yellow", 0.55) d.P({ 3, 7, 7, 4, 21, 4, 18, 7 }, "yellow", 0.88, 0.1) d.P({ 18, 7, 21, 4, 21, 13, 18, 17 }, "yellow", 0.32, 0.1)
  for _, q in ipairs { { 5, 9 }, { 9, 12 }, { 13, 9 }, { 15, 13 }, { 5, 14 }, { 10, 8 }, { 12, 15 } } do d.p(q[1], q[2], "#604418") d.p(q[1] + 1, q[2], "#987820") d.p(q[1], q[2] + 1, "#fff494") end
  d.p(11, 5, "#987820") d.p(15, 5, "#987820") d.p(19, 9, "#604418")
  d.D(6, 17, 1.7, "water") d.D(12, 18, 1.4, "water") d.D(16, 17, 1.7, "water")
end)
-- La custodia del violino in cuoio, col manico e le due chiusure d'ottone.
def("astuccio", function(d)
  d.A(11, 7, 3, 3, 180, 360, 0.9, "black")
  d.P({ 2, 11, 4, 8, 9, 7, 13, 9, 21, 9, 22, 11, 22, 16, 13, 17, 9, 19, 4, 19, 2, 16 }, "leather", 0.62)
  d.l(3, 13, 21, 13, INK) d.l(3, 14, 20, 14, "#d49c68") d.Q(5, 12, 3, 4, "gold", 0.7) d.Q(15, 12, 3, 4, "gold", 0.7)
  d.p(3, 11, "#dba441") d.p(20, 10, "#dba441") d.p(4, 17, "#dba441")
end)
-- La busta di carta col risvolto, la corda d'argento arrotolata che ne esce.
def("corda_di_riserva", function(d)
  d.A(12, 7, 5, 4.6, 0, 360, 0.8, "silver") d.A(12, 8, 3, 3, 0, 360, 0.7, "silver", -0.1) d.S({ 17, 6, 20, 4, 19, 1 }, 0.7, "silver")
  d.Q(2, 9, 20, 12, "paper", 0.72) d.P({ 2, 21, 10, 14, 14, 14, 22, 21 }, "paper", 0.55) d.P({ 2, 9, 22, 9, 13, 16, 11, 16 }, "paper", 0.9, 0.15)
  d.B(12, 15, 2.2, 2.2, "red", 0.1)
end)
-- Il quadrato di feltro verde spesso, con l'orlo cucito a punti.
def("feltro", function(d)
  d.P({ 3, 5, 20, 3, 22, 18, 20, 21, 5, 21, 2, 18 }, "green", 0.2, 0.1) d.P({ 3, 4, 20, 2, 22, 17, 4, 19 }, "green", 0.5, 0.25)
  for i = 0, 5 do d.p(5 + i * 3, 6 - i // 2 * 0.6, "#ecffc0") d.p(6 + i * 2.6, 17 - i // 3, "#ecffc0") end
  for i = 0, 3 do d.p(5, 8 + i * 3, "#ecffc0") d.p(19, 6 + i * 3, "#ecffc0") end
  for i = 0, 8 do d.t(8 + i * 5 % 9, 8 + i * 7 % 8, i % 2 == 0 and 0.14 or -0.14) end
  d.l(6, 20, 19, 19, "#6ab854")
end)
-- La chiave di sol d'oro.
def("chiave_di_violino", function(d)
  d.S({ 14, 20, 11.5, 21, 10, 19 }, 1.2, "gold") d.S({ 14, 20, 12, 8, 12.5, 3.5, 14.5, 2.5, 16, 5, 14, 8.5, 8.5, 12, 7, 15.5, 9, 18, 13.5, 18, 16.6, 15.5, 15.5, 12.6, 12.5, 12.4, 11.3, 14.5 }, 1.25, "gold", nil, 0.06)
  d.B(10, 19.4, 1.8, 1.7, "gold", 0.1) d.s(19, 5, 1)
end)
-- La chiave di fa d'oro coi due punti.
def("chiave_di_basso", function(d)
  d.S({ 5.5, 9, 6, 5.5, 9.5, 3.4, 13.4, 4.5, 15.2, 8, 14, 13, 10, 17.5, 4, 20.5 }, 1.9, "gold", 1, 0.04) d.B(6.6, 8.8, 2.8, 2.7, "gold", 0.1)
  d.B(19.5, 6, 1.8, 1.8, "gold", 0.1) d.B(19.5, 12, 1.8, 1.8, "gold", 0.1)
end)
-- Il disco di gomma nera con i due fori per le corde.
def("sordina_di_gomma", function(d)
  d.K(12, 13, 9.8, 8.6, "black", 0.24) d.K(12, 11, 9.8, 8.6, "black", 0.6) d.K(12, 11, 7.2, 6, "black", 0.44)
  for _, x in ipairs { 8, 16 } do d.L(x, 1.5, x, 22, 0.75, "silver", nil, 0.15) d.Q(x - 2, 9, 4, 4, "black", 0.75) end
  d.l(4, 8, 6, 5, "#a0b8c0") d.l(11, 5, 12, 5, "#a0b8c0")
end)
-- La campana d'ottone che si apre e le onde del suono.
def("risonatore", function(d)
  d.P({ 2, 9, 8, 9, 15, 3, 15, 21, 8, 15, 2, 15 }, "gold", 0.6) d.l(3, 10, 8, 10, "#fffbe0") d.l(8, 10, 14, 5, "#fffbe0") d.l(3, 14, 9, 14, "#7a5228") d.l(9, 15, 14, 19, "#7a5228")
  d.K(15, 12, 2.6, 9.4, "brass", 0.75) d.K(15.3, 12, 1.4, 7, "black", 0.2) d.Q(1, 8, 3, 8, "brass", 0.6)
  d.O(16, 12, 4, 5, -55, 55) d.O(16, 12, 6, 8.4, -55, 55, "#c9f0dc")
end)
-- La matassa di corde di budello, legata da un nastro rosso.
def("faretra", function(d)
  for i = 0, 3 do d.A(12, 12, 9.2 - i * 1.9, 9.2 - i * 1.9, 0, 360, 0.95, i % 2 == 0 and "amber" or "ivory") end
  d.S({ 20, 16, 22, 20, 19, 22 }, 0.7, "ivory")
  d.P({ 1, 10, 9, 9, 9, 14, 1, 14 }, "red", 0.6) d.l(3, 12, 8, 11, "#ff9a7c") d.P({ 2, 14, 5, 14, 4, 20, 1, 18 }, "red", 0.4)
end)
-- Il piccolo pendolo appeso alla stecca di legno, che oscilla.
def("pendolino", function(d)
  d.Q(3, 2, 18, 4, "wood", 0.62) d.p(5, 3, "#ffcf5c") d.p(18, 3, "#ffcf5c") d.C(12, 5, 16, 16, 0.75, "brass", nil, 0.15) d.B(12, 5.5, 1.7, 1.7, "gold")
  d.B(16.3, 17, 4.2, 4.2, "gold", 0.05) d.p(15, 15, CREAM)
  for a = 100, 160, 10 do d.f(12 + math.cos(math.rad(a)) * 13, 5 + math.sin(math.rad(a)) * 13, a > 135 and "#54748a" or "#83a2a8") end
end)
-- Il diapason d'argento che vibra, i rebbi lucidi.
def("diapason_d_argento", function(d)
  d.L(12, 14, 12, 21, 1.3, "silver") d.B(12, 21, 1.9, 1.6, "silver") d.S({ 7, 2, 7, 10, 9, 13.5, 12, 14.6, 15, 13.5, 17, 10, 17, 2 }, 1.7, "silver", nil, 0.05)
  d.l(6, 3, 6, 9, "#ffffff") d.l(16, 3, 16, 9, "#ffffff")
  for _, x in ipairs { 3, 20 } do d.fl(x, 3, x, 8, "#86cfcf") end d.fl(1, 5, 1, 6, "#4aa3b4") d.fl(22, 5, 22, 6, "#4aa3b4")
end)
-- Il battaglio di ferro con la cinghia di cuoio in cima e il bulbo pesante.
def("batacchio", function(d)
  d.S({ 9, 7, 8, 3, 12, 1.6, 16, 3, 15, 7 }, 1.6, "leather") d.T(12, 5, 21, { 0, 1.8, 0.5, 2, 0.68, 5.6, 0.82, 5.8, 0.93, 2.6, 1, 2.4 }, "iron", 0.1)
  d.Q(8, 5, 8, 3, "leather", 0.6) d.p(9, 6, "#ffcf5c") d.p(14, 6, "#ffcf5c") d.l(9, 15, 9, 17, "#e6ece0")
end)
-- La corda lucida avvolta attorno al suo bischero di legno.
def("punta_d_acciaio", function(d)
  d.P({ 8, 1, 16, 1, 17, 5, 14, 8, 10, 8, 7, 5 }, "wood", 0.65) d.T(12, 7, 22, { 0, 2.6, 0.8, 2, 1, 1.4 }, "wood", 0.1) d.B(12, 4, 1.4, 1.4, "bone", 0.1)
  for i = 0, 3 do d.L(8, 11.5 + i * 2.2, 16, 10.3 + i * 2.2, 0.95, "silver", nil, 0.1) end d.S({ 16, 17, 19, 18, 22, 16 }, 0.7, "silver")
end)
-- La molla a spirale d'acciaio, compressa tra due piattelli.
def("molla_d_acciaio", function(d)
  d.L(12, 5, 12, 19, 1.2, "iron", nil, -0.1)
  for i = 0, 3 do d.L(6, 8 + i * 3, 18, 6 + i * 3, 1.3, "silver", nil, 0.05) end
  d.T(12, 2, 5, { 0, 8.5, 1, 9.4 }, "iron", 0.12) d.T(12, 18, 21, { 0, 9.4, 1, 8.5 }, "iron", 0.12)
  d.f(1, 9, "#83a2a8") d.f(1, 14, "#83a2a8") d.f(22, 9, "#83a2a8") d.f(22, 14, "#83a2a8")
end)
-- Il vasetto di vetro con la colla ambrata, il pesciolino sull'etichetta e il pennello.
def("colla_di_pesce", function(d)
  d.L(14, 9, 18, 2, 1, "wood", nil, 0.1) d.T(11, 7, 21, { 0, 5, 0.1, 5.6, 0.2, 8.6, 0.9, 8.8, 1, 7.5 }, "amber", 0.02) d.T(11, 5, 8, { 0, 6.6, 1, 6.6 }, "glass", 0.1) d.K(11, 6, 5, 1, "amber", 0.4)
  d.Q(5, 12, 12, 7, "paper", 0.8) d.G(7, 13, { "..##...#", ".####.##", "#o#####.", ".####.##", "..##...#" }, { ["#"] = "#1c62a0", o = "#ffffff" }) d.l(3, 11, 3, 17, "#fffbd8")
end)
-- Il fazzoletto di seta piegato, l'orlo di pizzo e il cuoricino ricamato.
def("fazzoletto", function(d)
  d.P({ 2, 5, 19, 2, 22, 17, 6, 21 }, "lilac", 0.62)
  for i = 0, 5 do d.o(4 + i * 3, 3.6 - i * 0.5, "#fbf2ff") d.o(8 + i * 2.7, 21 - i * 0.75, "#dcc8ff") d.o(2 + i * 0.8, 7 + i * 2.6, "#fbf2ff") end
  d.l(4, 7, 19, 4, "#fbf2ff") d.l(12, 5, 14, 18, "#8e70cc") d.l(4, 13, 20, 10, "#8e70cc")
  d.G(14, 12, { ".#.#.", "#####", "#####", ".###.", "..#.." }, { ["#"] = "#c8303c" }) d.p(15, 13, "#ff9a7c")
end)
-- La moneta di bronzo col buco quadrato, infilata nel laccio.
def("moneta_forata", function(d)
  d.K(12, 14, 8.4, 8.2, "bronze", 0.6) d.K(12, 14, 6.4, 6.2, "bronze", 0.5) d.Q(10, 12, 5, 5, "black", 0.1) d.l(10, 11, 14, 11, "#ffd878")
  d.S({ 12, 13, 9, 7, 5, 3, 9, 1.5 }, 0.9, "red") d.S({ 12, 13, 14, 7, 18, 3, 15, 1.5 }, 0.9, "red") d.p(7, 14, "#fff0c4") d.p(17, 15, "#42202a") d.p(12, 19, "#42202a")
end)
-- La bottiglia di vetro verde col tappo di sughero e l'acqua che si muove.
def("bottiglia", function(d)
  d.Q(10, 1, 4, 4, "leather", 0.75) d.T(12, 4, 21, { 0, 2.8, 0.06, 2, 0.3, 2.2, 0.48, 6.6, 0.95, 6.8, 1, 5.5 }, "green", 0.02)
  d.P({ 6, 14, 9, 13, 14, 14, 18, 13, 18, 20, 6, 20 }, "water", 0.65) d.l(6, 14, 9, 13, "#f6ffff") d.l(10, 13, 14, 14, "#aeeafa") d.l(8, 11, 8, 18, "#ecffc0") d.p(9, 10, "#ecffc0") d.l(11, 6, 11, 9, "#a8e078") d.p(14, 17, "#aeeafa")
end)
-- La pigna a squame con il rametto verde.
def("pigna", function(d)
  d.L(12, 4, 14, 1, 1, "wood") d.L(13, 4, 19, 2, 1.1, "green") d.L(12, 4, 5, 2, 1.1, "green") d.L(13, 4, 19, 5.5, 0.9, "green")
  d.T(12, 4, 22, { 0, 4, 0.25, 7.6, 0.55, 8, 0.85, 5, 1, 1.5 }, "leather", 0.02)
  for j = 0, 5 do for i = -3, 3 do local x, y = 12 + i * 3.2 + (j % 2) * 1.6, 6 + j * 2.6 d.p(x, y, "#d49c68") d.p(x + 1, y, "#aa6c40") d.p(x, y + 1, "#30181c") d.p(x + 1, y + 1, "#30181c") end end
end)
end
