-- Ultime reliquie rare e leggendarie della prima serie.
return function(def, K)
local INK, CREAM = K.INK, K.CREAM
local HEART = { ".##.##.", "#######", "#######", ".#####.", "..###..", "...#..." }

-- Il barattolo di vetro coi sali rosa e il cuoricino.
def("sale_da_bagno", function(d)
  d.T(12, 5, 21, { 0, 6, 0.12, 8, 0.9, 8.4, 1, 7 }, "glass", 0.1) d.T(12, 10, 20, { 0, 7, 1, 7 }, "pink", 0.12)
  for i = 0, 12 do d.p(6 + i * 5 % 12, 10 + i * 3 % 10, i % 2 == 0 and "#fff4ec" or "#983870") end
  d.Q(5, 2, 14, 4, "leather", 0.7) d.Q(7, 11, 10, 8, "paper", 0.85) d.G(9, 12, HEART, { ["#"] = "#c8303c" }) d.p(10, 13, "#ff9a7c") d.l(5, 8, 5, 17, "#ffffff")
end)
-- La mano sinistra aperta, e i tre anelli dell'esplosione che parte dal palmo.
def("mano_sinistra", function(d)
  d.Q(8, 18, 9, 4, "navy", 0.6) d.l(8, 18, 16, 18, "#ffcf5c")
  d.L(8.5, 12, 6.5, 5, 1.6, "skin", 1.3) d.L(11, 11, 10.6, 2.8, 1.6, "skin", 1.3) d.L(14, 11, 14.8, 3.6, 1.6, "skin", 1.3) d.L(16, 13, 18.4, 6.6, 1.5, "skin", 1.2) d.L(8.5, 17, 3.5, 12, 1.8, "skin", 1.4) d.B(12.4, 14.6, 5.2, 4.8, "skin", 0.06)
  d.K(12.5, 14, 3, 2.8, "fire", 0.55) d.K(12.5, 14, 1.6, 1.5, "fire", 0.98) d.O(12.5, 13.5, 10, 9, -20, 40, "#f07830") d.O(12.5, 13.5, 10, 9, 150, 172, "#f07830")
end)
-- Il nastro di seta rossa annodato a cappio.
def("cappio_di_seta", function(d)
  d.S({ 9, 14, 5, 22 }, 1.7, "red", 1.1) d.S({ 14, 14, 18, 22 }, 1.7, "red", 1.1, -0.05) d.A(12, 7, 5.6, 5.4, 0, 360, 1.7, "red", 0.05) d.Q(9, 11, 6, 5, "red", 0.65) d.l(10, 13, 13, 13, "#ffe2c4") d.l(8, 3, 10, 2, "#ffe2c4") d.l(7, 17, 6, 20, "#ff9a7c")
end)
-- L'otto infinito viola e le note d'oro che lo rincorrono.
def("fuga_perpetua", function(d)
  d.A(6.5, 13, 4.6, 4.6, 0, 360, 1.5, "purple", 0.08) d.A(17.5, 13, 4.6, 4.6, 0, 360, 1.5, "lilac", 0.02) d.L(9, 9.4, 15, 16.6, 1.5, "purple", nil, 0.12)
  d.N(5, 8, "gold", 6, true, 1.9) d.N(17, 7.5, "gold", 6, true, 1.9) d.s(12, 21, 1, "#d8a8f8")
end)
-- Tre teste di nota impilate sullo stesso gambo, luminose.
def("accordo_perfetto", function(d)
  d.C(15, 2, 15, 18, 1, "gold", nil, 0.15) for i = 0, 2 do d.B(11.4, 19 - i * 5, 4.2, 2.6, "gold", 0.16) d.p(9, 18 - i * 5, CREAM) end d.O(12, 13, 9.5, 10, 120, 240, "#ffcf5c") d.s(19, 5, 2) d.s(20, 14, 1)
end)
-- La corona d'oro con le gemme rosse.
def("corona", function(d)
  d.K(12, 17, 9, 3, "wine", 0.25) d.P({ 2, 6, 7, 12, 12, 3, 17, 12, 22, 6, 20, 20, 4, 20 }, "gold", 0.64) d.T(12, 16, 21, { 0, 9, 1, 8.6 }, "gold", 0.1)
  d.B(2.6, 5.6, 1.7, 1.7, "red", 0.2) d.B(12, 3, 1.9, 1.9, "red", 0.2) d.B(21.4, 5.6, 1.7, 1.7, "red", 0.2) d.B(12, 18.4, 2, 1.8, "red", 0.2) d.p(6, 18, "#3494cc") d.p(7, 18, "#aeeafa") d.p(16, 18, "#aeeafa") d.p(17, 18, "#3494cc") d.l(9, 12, 11, 8, CREAM) d.l(4, 11, 5, 15, CREAM)
end)
-- La candela nera con la fiamma bianca e fredda, il fumo che sale.
def("requiem", function(d)
  d.B(12, 20, 8.6, 2.4, "silver") d.T(12, 10, 20, { 0, 3.6, 0.7, 3.8, 1, 5 }, "black", 0.22) d.L(9, 11, 8.7, 16, 1, "black", nil, 0.3) d.w(12, 8, 12, 10, INK) d.F(12, 8, 2.8, 7, "cold")
  d.f(17, 5, "#54748a") d.f(18, 4, "#54748a") d.f(18, 3, "#83a2a8") d.f(17, 2, "#83a2a8") d.f(18, 1, "#54748a") d.p(12, 15, "#647690") d.p(12, 14, "#647690") d.p(12, 16, "#647690") d.p(11, 14, "#647690") d.p(13, 14, "#647690")
end)
-- Il violino, la tromba d'oro e il tamburo rosso, stretti insieme.
def("orchestra", function(d)
  d.L(8, 9, 11, 1.5, 0.9, "black", nil, 0.15) d.B(8, 9, 3.4, 3, "copper") d.B(6.6, 14, 4.6, 4.2, "copper", 0.04) d.l(8, 9, 6, 16, "#ffe9a0")
  d.L(13, 14, 19, 5, 1.1, "gold", nil, 0.1) d.P({ 16, 5, 21, 1, 23, 8, 19, 8 }, "gold", 0.75)
  d.T(15, 13, 21, { 0, 6.4, 1, 6.4 }, "red", 0.08) d.K(15, 13, 6.4, 1.9, "bone", 0.8) d.l(9, 20, 20, 20, "#ffcf5c") for i = 0, 2 do d.l(10 + i * 4, 15, 12 + i * 4, 19, "#ffe9a0") end
end)
-- La bacchetta d'avorio col manico scuro, che disegna il quattro quarti.
def("bacchetta_del_direttore", function(d)
  d.S({ 14, 3, 13, 16, 7, 12, 20, 11, 14.5, 3.5 }, 0.55, "gold", nil, -0.05) d.L(4, 20, 18, 6, 1.1, "bone", 0.7, 0.2) d.L(3.6, 20.4, 7, 17, 2.3, "wine", 1.4) d.s(18, 5, 2) d.f(6, 9, "#ffcf5c") d.f(21, 13, "#ffcf5c")
end)
-- La nube nera col fulmine, la pioggia da un lato e il fuoco dall'altro.
def("tempesta", function(d)
  d.Z({ 13, 11, 10, 16, 14, 16, 11, 22 }, "#ffcf5c") d.B(6.5, 9, 5, 4, "black", 0.18) d.B(17, 9, 5.2, 4.2, "plum", 0.08) d.B(11.5, 6.6, 5.8, 5, "black", 0.26)
  for i = 0, 2 do d.fl(4 + i * 2, 15 + i * 2 % 3, 3 + i * 2, 18 + i * 2 % 3, "#64c4ea") end d.F(18, 21, 2.4, 6)
end)
-- Il cuore di pietra grigia, crepato.
def("cuore_di_pietra", function(d)
  d.P({ 12, 6, 15, 3, 19, 3, 22, 6, 22, 11, 12, 22, 2, 11, 2, 6, 5, 3, 9, 3 }, "stone", 0.56, 0.55) d.l(13, 5, 11, 9, INK) d.l(11, 9, 14, 12, INK) d.l(14, 12, 11, 16, INK) d.l(12, 16, 13, 18, INK) d.l(12, 9, 15, 12, "#b8d2c4") d.l(14, 12, 17, 11, INK)
  d.l(5, 5, 8, 5, "#e6f4e0") d.p(4, 7, "#e6f4e0") d.p(4, 8, "#b8d2c4") d.p(7, 11, "#34506c") d.p(8, 11, "#34506c") d.p(18, 7, "#34506c") d.p(17, 14, "#1e3450")
end)
-- La farfalla viola con i disegni d'oro sulle ali.
def("metamorfosi", function(d)
  d.P({ 11, 11, 7, 3, 2, 2, 1, 7, 4, 12 }, "purple", 0.64) d.P({ 13, 11, 17, 3, 22, 2, 23, 7, 20, 12 }, "purple", 0.54) d.P({ 11, 12, 4, 12, 3, 17, 7, 21, 11, 16 }, "pink", 0.6) d.P({ 13, 12, 20, 12, 21, 17, 17, 21, 13, 16 }, "pink", 0.5)
  for _, s in ipairs { -1, 1 } do d.l(11.5 + s * 3, 10, 11.5 + s * 8, 4, "#ffcf5c") d.p(11.5 + s * 8, 8, "#ffe9a0") d.p(11.5 + s * 6, 9, "#ffe9a0") d.l(11.5 + s * 3, 14, 11.5 + s * 5, 18, "#ffcf5c") d.p(11.5 + s * 7, 15, CREAM) end
  d.L(12, 7, 12, 18, 1.2, "black", 0.7, 0.2) d.w(11, 6, 9, 2, "#dba441") d.w(12, 6, 14, 2, "#dba441")
end)
-- La pausa di semibreve nera appesa al rigo, con l'alone freddo.
def("il_silenzio", function(d)
  d.K(12, 12, 10.6, 10.2, "navy", 0.32) d.K(12, 12, 8.8, 8.4, "black", 0.22) for i = 0, 3 do d.l(4, 7 + i * 4, 19, 7 + i * 4, "#5c8ace") end d.Q(7, 11, 10, 4, "ivory", 0.85) d.O(12, 12, 9.6, 9.4, 0, 354, "#86cfcf")
end)
-- L'arpa d'oro con le corde d'argento, e il vento che ci passa attraverso.
def("arpa_eolia", function(d)
  for i = 0, 5 do d.w(7 + i * 2, 5 + i // 2, 7 + i * 2, 19 - i * 2, i % 2 == 0 and "#ffffff" or "#8a9cb4") end
  d.L(5, 4, 5, 21, 1.4, "gold", nil, 0.05) d.S({ 5, 4, 8, 2, 13, 5.5, 17, 5, 20, 3 }, 1.7, "gold", nil, 0.06) d.S({ 20, 4, 18, 11, 6, 21 }, 1.7, "gold", 2.3) d.fl(9, 9, 15, 8, "#86cfcf") d.fl(16, 9, 22, 8, "#c9f0dc") d.fl(12, 13, 17, 12, "#86cfcf") d.fl(18, 13, 21, 14, "#86cfcf") d.fl(16, 17, 21, 18, "#4aa3b4")
end)
-- Il grande rotolo di partitura aperto, con i fregi d'oro alle estremità.
def("sinfonia", function(d)
  d.Q(3, 5, 18, 14, "paper", 0.82) for i = 0, 2 do d.l(4, 8 + i * 4, 19, 8 + i * 4, "#a08c6c") d.l(4, 9 + i * 4, 19, 9 + i * 4, "#cdb88c") end for i = 0, 5 do local x, y = 5 + i * 5 % 14, 7 + i * 4 % 11 d.p(x, y + 1, INK) d.p(x + 1, y + 1, INK) d.p(x + 1, y, INK) d.p(x + 1, y - 1, INK) end
  for _, y in ipairs { 3.5, 20 } do d.L(3, y, 21, y, 2, "gold", nil, 0.05) d.B(2.4, y, 1.7, 2.3, "red", 0.1) d.B(21.6, y, 1.7, 2.3, "red") end
end)
-- Il visetto del puttino che canta, col collare bianco e l'aureola.
def("voce_bianca", function(d)
  d.A(12, 3, 6, 1.8, 0, 360, 0.7, "gold", 0.25) d.T(12, 16, 22, { 0, 5, 0.5, 9.5, 1, 10 }, "bone", 0.12) d.B(12, 11, 7.6, 7, "gold", -0.05) d.B(12, 12.4, 5.8, 5.4, "skin", 0.1)
  for i = 0, 3 do d.B(6 + i * 4, 7.4 - (i % 3 == 0 and 0 or 1), 2.4, 2, "gold", 0.05) end d.l(9, 11, 10, 11, INK) d.l(14, 11, 15, 11, INK) d.p(8, 14, "#ee5a50") d.p(16, 14, "#ee5a50") d.Q(11, 14, 3, 3, "red", 0.15) d.p(12, 14, "#560f2a") for i = 0, 3 do d.l(5 + i * 5, 19, 5 + i * 5, 21, "#8c8278") end
end)
-- La mano guantata col dito alzato, e la nota sbarrata.
def("gesto_muto", function(d)
  d.Q(4, 18, 10, 4, "black", 0.5) d.l(4, 18, 13, 18, "#ffcf5c") d.B(9, 14, 5.4, 4.8, "bone", 0.02) d.L(12.6, 14, 12.8, 3.4, 1.9, "bone", 1.6, 0.08)
  for i = 0, 2 do d.L(4.8 + i * 2.6, 11 - i * 0.3, 5 + i * 2.6, 14, 1.5, "bone", nil, 0.06) end d.L(13.6, 16, 7, 15.6, 1.4, "bone", nil, 0.14)
  d.N(17.6, 12, "cold", 7, true, 1.9) d.w(15, 14, 21, 5, "#ee5a50") d.w(16, 14, 22, 5, "#c8303c")
end)
-- La mano che scivola su tutte le corde, con la scia di luce.
def("dita_svelte", function(d)
  for i = 0, 4 do d.w(3 + i * 4, 1, 3 + i * 4, 22, i % 2 == 0 and "#e4eef0" or "#dabe74") end
  d.S({ 1, 6, 6, 4, 12, 5, 17, 9 }, 0.9, "gold", 1.3, 0.2) for i = 0, 3 do d.L(16 - i * 0.6, 12 + i * 1.8, 8 + i * 0.7, 9.5 + i * 2.8, 1.35, "skin", 1.1, 0.05) end d.B(17, 15, 4, 4.4, "skin", 0.05) d.P({ 18, 12, 23, 14, 23, 22, 17, 20 }, "navy", 0.6) d.l(18, 13, 17, 19, "#ffcf5c")
end)
-- La chiave a molla d'oro che gira attorno a una nota.
def("ostinato", function(d)
  d.A(12, 12, 9.4, 9.4, -20, 285, 1.3, "gold", 0.05) d.P({ 13, 0, 19, 3.5, 13, 7 }, "gold", 0.8) d.N(10.4, 16, "gold", 9, true, 2.6) d.s(20, 19, 1)
end)
end
