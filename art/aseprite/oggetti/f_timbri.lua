-- Reliquie dei Timbri: Ottoni = fuoco, Organo = fulmini, Archi = sanguinamento, Legni = veleno,
-- Percussioni = stordimento, Coro = Segno.
return function(def, K)
local INK, CREAM = K.INK, K.CREAM
local function stars(d, t) for _, q in ipairs(t) do d.s(q[1], q[2], q[3] or 1, "#ffcf5c") end end

-- La tromba d'ottone che spara una vampata dalla campana.
def("squillo", function(d)
  d.P({ 13, 9, 17, 3, 18, 7, 22, 5, 20, 10, 23, 13, 19, 14, 19, 18, 15, 15 }, "fire", 0.72) d.B(16, 11, 3, 3.4, "fire", 0.35) d.A(6.5, 13, 4, 3.2, 0, 360, 1, "gold", 0.05) d.L(1.6, 10, 10, 10, 1.2, "gold", nil, 0.08) d.P({ 9, 9, 12, 8, 15, 4, 15, 18, 12, 13, 9, 12 }, "gold", 0.7) for i = 0, 2 do d.w(5 + i * 2, 6, 5 + i * 2, 8, "#ffe9a0") end d.L(1.6, 8.8, 1.6, 11.4, 1, "gold")
end)
-- La scia di fuoco dello scatto, come una cometa.
def("fiammata", function(d)
  d.P({ 22, 3, 19, 11, 21, 15, 15, 21, 9, 21, 1, 22, 6, 18, 2, 17, 8, 13, 4, 11, 12, 8 }, "fire", 0.48, 0.05) d.P({ 21, 5, 18, 12, 19, 15, 14, 19, 8, 19, 12, 14, 9, 13 }, "fire", 0.74, 0.05) d.B(16, 12, 3.6, 4.4, "fire", 0.42) d.f(3, 14, "#f07830") d.f(6, 8, "#f07830") d.f(1, 19, "#c0402c")
end)
-- La fiamma viva e i suoi due echi viola che la seguono.
def("eco_ardente", function(d) d.F(18.4, 20, 3, 11, "purple") d.F(12.4, 21, 3.8, 15, "lilac") d.F(6.4, 21, 5, 18) d.f(9, 2, "#f07830") d.f(20, 7, "#8040bc") end)
-- La catasta di ceppi con la fiamma alta.
def("rogo", function(d)
  d.F(6.6, 16, 3, 9) d.F(17.4, 16, 3, 9) d.F(12, 17, 5.4, 16) d.L(3, 20.5, 19, 15.5, 1.9, "wood", nil, 0.05) d.L(21, 20.5, 5, 15.5, 1.9, "wood", nil, 0.12) d.L(5, 20.6, 19, 20.6, 1.7, "wood") d.K(3, 20.4, 1.7, 1.8, "ivory", 0.6) d.K(21, 20.4, 1.7, 1.8, "ivory", 0.6) d.p(11, 18, "#ffb040") d.p(12, 18, "#f07830") d.f(4, 5, "#f07830") d.f(20, 4, "#ffb040")
end)
-- Il corno ricurvo da battaglia, con l'anello di fuoco attorno.
def("tromba_di_guerra", function(d)
  d.A(12, 12, 9.8, 9.8, 0, 360, 0.9, "fire", 0.05) for i = 0, 7 do local a = math.rad(i * 45 + 20) d.F(12 + math.cos(a) * 9.6, 13 + math.sin(a) * 9, 1.6, 4) end d.S({ 5, 9, 6, 14, 11, 16.6, 15.6, 13, 16, 7.6 }, 1, "bone", 3.4, 0.06) d.K(16, 6.4, 3.7, 1.8, "gold", 0.75) d.K(16, 6.4, 2.5, 1, "black", 0.2) d.L(7, 13, 6, 15.6, 0.8, "gold", nil, 0.1) d.L(12, 14, 13, 18, 0.8, "gold", nil, 0.1)
end)
-- Il pomello del registro d'organo tirato fuori, con la scintilla.
def("registro_pieno", function(d)
  d.Q(1, 5, 6, 15, "wood", 0.55) d.L(6, 12.5, 14, 12.5, 1.9, "brass", nil, 0.05) d.T(16, 6, 19, { 0, 3, 0.2, 5, 0.8, 5, 1, 3 }, "black", 0.12) d.K(17.4, 12.5, 4, 5, "ivory", 0.82) d.G(15, 10, { "###..", "#..#.", "###..", "#..#.", "#..#." }, { ["#"] = "#4a2e24" }) d.p(3, 8, "#dba441") d.p(3, 16, "#dba441") d.Z({ 10, 1, 8, 4, 11, 5, 9, 9 }, "#fff494") d.s(20, 3, 1, "#fff494")
end)
-- I tasti di legno della pedaliera e la saetta che parte dal fondo.
def("pedaliera", function(d)
  d.Q(1, 17, 22, 5, "wood", 0.4) for i = 0, 4 do d.Q(2 + i * 4, 10, 4, 11, "wood", 0.78) end for i = 0, 3 do if i ~= 2 then d.Q(5 + i * 4, 8, 2, 8, "black", 0.4) end end d.Z({ 13, 1, 9, 5, 14, 6, 10, 11 }, "#fff27a") d.fl(4, 7, 6, 4, "#f0d850") d.fl(18, 5, 20, 7, "#f0d850")
end)
-- Tre canne d'argento e le saette dell'eco che saltano tra le bocche.
def("canne_d_eco", function(d)
  for i, h in ipairs { 6, 2, 7 } do local x = -2 + i * 7 d.T(x, h, 21, { 0, 2.6, 0.72, 2.6, 1, 1.1 }, "silver", 0.05) d.K(x, h + 0.8, 2.3, 1, "black", 0.3) d.Q(x - 2, 14, 3, 2, "black", 0.1) end d.Z({ 6, 14, 8, 11, 9, 14, 12, 12 }, "#fff27a", 1) d.Z({ 13, 13, 15, 16, 16, 12, 19, 14 }, "#fff27a", 1) d.Q(2, 20, 20, 2, "wood", 0.6)
end)
-- La tastiera a due manuali con la saetta che corre su tutti i tasti.
def("tutti", function(d)
  d.Q(1, 6, 22, 16, "wood", 0.5) for r = 0, 1 do d.Q(2, 8 + r * 7, 20, 6, "ivory", 0.86) for i = 0, 8 do d.l(4 + i * 2, 8 + r * 7, 4 + i * 2, 13 + r * 7, "#b49a80") if i % 4 ~= 2 then d.l(4 + i * 2, 8 + r * 7, 4 + i * 2, 10 + r * 7, INK) end end end d.Z({ 2, 5, 6, 1, 9, 5, 13, 1, 16, 5, 21, 1 }, "#fff27a", 2)
end)
-- Il dito che pizzica la corda tesa, e la goccia di sangue.
def("pizzicato", function(d)
  d.w(1, 16, 12, 12, "#e4eef0") d.w(12, 12, 22, 16, "#bccbd8") d.S({ 17, 1, 15, 6, 12, 11.6 }, 2.7, "skin", 1.9, 0.08) d.S({ 7, 1, 7, 6, 10, 11.4 }, 2.5, "skin", 1.7, 0.02) d.l(12, 9, 13, 10, "#fff6e0") d.l(10, 9, 10, 10, "#fff6e0") d.D(12, 15, 2.5, "red") d.f(4, 11, "#ff9a7c") d.f(20, 11, "#ff9a7c")
end)
-- La linea rossa che scivola sulle corde, con la freccia.
def("glissando", function(d) for i = 0, 3 do d.w(1, 5 + i * 5, 22, 5 + i * 5, i % 2 == 0 and "#dabe74" or "#b4924c") end d.S({ 3, 20, 7, 16, 9, 17, 12, 11, 14, 12, 18, 6 }, 1.4, "red", nil, 0.1) d.P({ 14, 3, 22, 1, 20, 9 }, "red", 0.75) end)
-- L'archetto di legno e crine che disegna l'arco del colpo.
def("arcata", function(d) d.O(8, 16, 13, 14, -80, 20, "#ee5a50") d.O(8, 16, 14.4, 15.4, -70, 5, "#8e1c34") d.w(3, 19, 18, 5, "#fffbe0") d.w(4, 19, 19, 5, "#d8c49a") d.S({ 3, 20.5, 10, 16, 16, 10.4, 20, 5 }, 1.1, "copper", 0.9, 0.08) d.Q(3, 17, 4, 4, "black", 0.45) d.p(5, 19, "#ffffff") d.B(20, 4.6, 1.5, 1.5, "ivory", 0.1) end)
-- L'accento > rosso e affilato, con lo sfregio.
def("sforzando", function(d) d.P({ 2, 3, 22, 11, 22, 13, 2, 21, 2, 17, 13, 12, 2, 7 }, "red", 0.6, 0.35) d.l(3, 5, 18, 11, "#ff9a7c") d.w(5, 11, 10, 11, "#ffe2c4") d.w(3, 13, 7, 13, "#c8303c") d.D(19, 16, 1.6, "red") end)
-- La punta dell'archetto che rimbalza sulla corda, e gli schizzi.
def("spiccato", function(d)
  d.w(1, 18, 9, 18, "#e4eef0") d.w(9, 18, 12, 20, "#e4eef0") d.w(12, 20, 15, 18, "#e4eef0") d.w(15, 18, 22, 18, "#bccbd8") d.w(13, 14, 22, 6, "#fffbe0") d.S({ 12, 15, 12, 10, 21, 2 }, 1.2, "copper", nil, 0.08) d.B(12, 15, 1.9, 1.7, "ivory", 0.1) d.O(8, 17, 4, 7, 190, 330, "#ee5a50") for _, q in ipairs { { 5, 14 }, { 17, 14 }, { 19, 12 }, { 9, 11 } } do d.o(q[1], q[2], "#c8303c") end
end)
-- La doppia ancia legata e la goccia di veleno che stilla.
def("ancia_d_oboe", function(d)
  d.P({ 9, 1, 15, 1, 16, 9, 14, 14, 10, 14, 8, 9 }, "amber", 0.76) d.l(12, 2, 12, 10, "#964420") d.l(10, 2, 9, 8, "#fffbd8") for i = 0, 2 do d.L(9.6, 12 + i * 1.8, 14.4, 11.6 + i * 1.8, 0.95, "green", nil, 0.08) end d.T(12, 16, 22, { 0, 2, 1, 2.6 }, "silver", 0.05) d.D(18.6, 13, 2, "green") d.f(18, 9, "#a8e078")
end)
-- Il flauto dolce di legno e la nuvoletta verde che ne esce.
def("flautato", function(d) d.L(4, 20, 16, 8, 2.2, "wood", 1.9, 0.12) d.L(15, 9, 17, 7, 2.7, "ivory") d.L(3.6, 20.4, 5.4, 18.6, 2.7, "ivory") for i = 0, 3 do d.p(8 + i * 2, 15 - i * 2, INK) end d.B(19, 4.6, 3, 2.5, "green", 0.15) d.B(14.6, 3.4, 2.2, 1.9, "green", 0.2) d.f(10, 3, "#a8e078") d.f(9, 6, "#6ab854") d.f(22, 9, "#a8e078") end)
-- Le canne verdi palustri con le foglie.
def("canna", function(d)
  for i, q in ipairs { { 5, 6 }, { 12, 1 }, { 18.4, 4 } } do d.L(q[1], q[2], q[1], 21, 1.6, "green", nil, 0.05) for k = 0, 3 do if q[2] + 4 + k * 5 < 20 then d.l(q[1] - 2, q[2] + 4 + k * 5, q[1] + 1, q[2] + 4 + k * 5, "#103630") d.l(q[1] - 2, q[2] + 5 + k * 5, q[1], q[2] + 5 + k * 5, "#ecffc0") end end end
  d.P({ 13, 11, 18, 5, 16, 10, 13, 14 }, "green", 0.8) d.P({ 11, 13, 6, 9, 8, 14, 11, 16 }, "green", 0.65) d.P({ 19, 13, 23, 9, 22, 14, 19, 16 }, "green", 0.7) d.P({ 4, 15, 1, 10, 1, 15, 4, 18 }, "green", 0.7) d.Q(2, 20, 20, 2, "water", 0.5)
end)
-- Il flauto di Pan di canne, con la foschia verde attorno.
def("corale_dei_legni", function(d)
  for i = 0, 6 do d.T(3.4 + i * 2.85, 4, 20 - i * 1.9, { 0, 1.5, 1, 1.5 }, "amber", 0.08) d.p(3 + i * 2.85, 4, INK) end d.P({ 1, 8, 22, 8, 22, 10, 1, 12 }, "wood", 0.65) d.B(16, 18.6, 4, 2.4, "green", 0.15) d.B(20, 16, 2.4, 2, "green", 0.2) d.f(11, 21, "#6ab854") d.f(5, 1, "#a8e078") d.f(12, 1, "#a8e078") d.f(19, 1, "#6ab854")
end)
-- La radice nodosa che affonda nel terreno.
def("radice", function(d)
  d.S({ 11, 7, 8, 12, 3, 14, 2, 19 }, 2.2, "wood", 0.8, 0.1) d.S({ 13, 7, 16, 11, 20, 13, 21, 19 }, 2.2, "wood", 0.8, 0.05) d.S({ 12, 6, 10.6, 13, 13, 17, 11, 22 }, 2.4, "wood", 0.8, 0.14) d.S({ 15, 11, 15.6, 15, 17.6, 20 }, 1.3, "wood", 0.7) d.S({ 8, 12, 7, 16, 6, 21 }, 1.3, "wood", 0.7) d.T(12, 2, 8, { 0, 3.2, 1, 3.6 }, "wood", 0.12) d.K(12, 2.6, 3.2, 1.4, "ivory", 0.6) d.L(15, 5, 19, 3, 1, "green") d.B(20, 3, 1.9, 1.4, "green", 0.15)
end)
-- Il sasso coperto di muschio verde, coi germogli che curano.
def("muschio", function(d)
  d.B(12, 15, 10, 6.6, "stone", 0.04) d.P({ 2, 14, 4, 9, 8, 7, 14, 7, 19, 9, 22, 14, 19, 13, 17, 16, 14, 13, 11, 17, 8, 13, 5, 16 }, "green", 0.62) for i = 0, 8 do d.t(5 + i * 5 % 14, 9 + i * 3 % 5, i % 2 == 0 and 0.2 or -0.15) end d.S({ 8, 8, 8, 4 }, 0.7, "green") d.B(6.6, 3.6, 1.7, 1.2, "green", 0.2) d.B(9.6, 3, 1.7, 1.2, "green", 0.2) d.S({ 15, 8, 15, 5 }, 0.7, "green") d.G(17, 2, { "#.#", "###", ".#." }, { ["#"] = "#ff9a7c" }, true) d.B(14.6, 4.4, 1.6, 1.2, "green", 0.2)
end)
-- La grancassa vista davanti, grande e tonda, col battente.
def("grancassa", function(d)
  d.L(6, 19, 4, 22, 1, "iron") d.L(18, 19, 20, 22, 1, "iron") d.K(12, 11.6, 10.4, 10.2, "red", 0.55) d.K(12, 11.6, 8.4, 8.2, "bone", 0.76) for i = 0, 7 do local a = math.rad(i * 45 + 22) d.G(11 + math.cos(a) * 9.4, 11 + math.sin(a) * 9.2, { "##" }, { ["#"] = "#ffcf5c" }) end d.K(11, 11, 3, 3, "bone", 0.58) d.L(13, 13, 20, 20, 1, "wood", nil, 0.15) d.B(12, 12, 3, 2.8, "wine", 0.12)
end)
-- I due piatti d'oro che si scontrano.
def("piatti", function(d)
  d.g.part() d.S({ 6, 20, 2, 11, 7, 3 }, 0.1, "gold") d.P({ 4, 2, 8, 4, 11, 12, 9, 20, 5, 22, 3, 12 }, "gold", 0.64) d.P({ 20, 2, 16, 4, 13, 12, 15, 20, 19, 22, 21, 12 }, "gold", 0.54) d.l(8, 5, 10, 12, CREAM) d.l(5, 6, 6, 18, "#ac7c30") d.l(18, 6, 18, 18, "#7a5228") d.B(4, 12, 2.6, 3, "gold", 0.08) d.B(20, 12, 2.6, 3, "gold") d.L(1.6, 12, 2.6, 12, 1.4, "red") d.L(21.4, 12, 22.4, 12, 1.4, "red") d.s(12, 3, 2) d.s(12, 20, 1) d.f(12, 12, "#fffbe0") d.f(12, 11, "#fffbe0")
end)
-- Il gong di bronzo appeso, coi cerchi del colpo.
def("rintocco", function(d)
  d.Q(2, 2, 20, 3, "wood", 0.65) d.Q(2, 5, 2, 17, "wood", 0.55) d.Q(20, 5, 2, 17, "wood", 0.5) d.w(8, 5, 8, 7, "#f1e6c0") d.w(15, 5, 15, 7, "#f1e6c0") d.K(12, 13.4, 7.2, 7.2, "bronze", 0.6) d.K(12, 13.4, 5.4, 5.4, "bronze", 0.5) d.B(12, 13.4, 2.8, 2.8, "gold", 0.12) d.A(12, 13.4, 4.2, 4.2, 180, 270, 0.4, "bronze", 0.4) d.Q(1, 20, 4, 2, "wood", 0.6) d.Q(19, 20, 4, 2, "wood", 0.5)
end)
-- La bocca che canta e il Segno che vola verso il nemico.
def("canto", function(d)
  d.B(9, 14, 8.4, 6.6, "red", 0.06) d.B(9, 14.4, 6, 4.4, "wine", -0.2) d.Q(5, 10, 8, 2, "ivory", 0.85) d.B(9, 17.6, 4, 2, "pink", 0.12) d.l(4, 10, 7, 8, "#ffe2c4") d.P({ 18, 1, 22, 5, 18, 9, 14, 5 }, "lilac", 0.75) d.p(17, 4, "#ffffff") d.p(18, 5, "#6248a0") d.p(17, 5, "#6248a0") d.f(17, 12, "#b89cf0") d.f(19, 11, "#b89cf0") d.f(21, 9, "#8e70cc")
end)
-- Il Segno che si spezza ed esplode in luce.
def("kyrie", function(d)
  for i = 0, 7 do local a = math.rad(i * 45) local r = i % 2 == 0 and 11 or 9 d.fl(12 + math.cos(a) * 6.6, 12 + math.sin(a) * 6.6, 12 + math.cos(a) * r, 12 + math.sin(a) * r, i % 2 == 0 and "#fbf2ff" or "#ffe9a0") end
  d.P({ 12, 3, 17, 11, 13, 11, 14, 13, 11, 21, 7, 12 }, "lilac", 0.66, 0.4) d.P({ 13, 3, 18, 12, 13, 21, 14, 15, 12, 12, 14, 9 }, "purple", 0.6) d.l(12, 5, 13, 9, "#ffffff") d.l(13, 9, 11, 12, "#ffffff") d.l(11, 12, 13, 15, "#ffffff") d.l(13, 15, 12, 19, "#ffffff")
end)
-- Il salterio viola con la croce d'oro e il cuore che cura.
def("salmodia", function(d)
  d.Q(5, 5, 16, 17, "paper", 0.75) d.Q(3, 3, 16, 17, "purple", 0.55) d.Q(3, 3, 3, 17, "purple", 0.35) d.Q(11, 6, 2, 10, "gold", 0.8) d.Q(8, 9, 8, 2, "gold", 0.75) for _, q in ipairs { { 17, 4 }, { 17, 18 }, { 7, 4 }, { 7, 18 } } do d.p(q[1], q[2], "#ffcf5c") end d.P({ 19, 5, 21, 3, 23, 5, 23, 7, 19, 11, 15, 7, 15, 5, 17, 3 }, "red", 0.7) d.p(17, 5, "#ffe2c4")
end)
-- Il fulmine che brucia, bianco dentro e arancio fuori.
def("saetta", function(d)
  d.P({ 16, 1, 5, 13, 11, 13, 6, 22, 20, 9, 14, 9, 21, 1 }, "fire", 0.58, 0.1) d.P({ 16, 3, 8, 12, 13, 12, 10, 18, 17, 10, 12, 10, 18, 3 }, "yellow", 0.92, 0.1) d.F(4, 11, 1.7, 5) d.F(20, 18, 2, 6) d.f(4, 18, "#f07830") d.f(3, 3, "#ffb040")
end)
-- Il ferro rovente col manico di legno e la goccia di sangue.
def("cauterio", function(d)
  d.L(3.6, 20.4, 9, 15, 2, "wood", nil, 0.1) d.L(9, 15, 17, 7, 1.2, "iron", nil, 0.12) d.L(8.4, 15.6, 9.6, 14.4, 2.1, "brass") d.L(16, 8, 20, 4, 2.3, "fire", 2.6, 0.2) d.l(18, 5, 20, 3, "#fffbe0") d.D(17.6, 14, 2.2, "red") d.f(13, 3, "#a0b8c0") d.f(12, 2, "#647690") d.f(14, 5, "#647690") d.f(22, 9, "#f07830")
end)
-- La goccia di linfa rossa che cola dalla foglia avvelenata.
def("linfa_rossa", function(d)
  d.P({ 2, 5, 8, 1, 16, 2, 21, 7, 16, 11, 11, 12, 5, 11 }, "green", 0.62) d.l(3, 6, 18, 7, "#ecffc0") for i = 0, 2 do d.l(7 + i * 4, 6, 9 + i * 4, 3 + i, "#a8e078") d.l(7 + i * 4, 7, 9 + i * 4, 10 - i, "#1f5c3a") end d.p(6, 9, "#8040bc") d.p(14, 4, "#8040bc") d.C(11, 11, 11, 14, 0.8, "red") d.D(11, 12, 3.8, "red")
end)
-- Lo stendardo viola della processione sull'asta, che fa tremare la terra.
def("processione", function(d)
  d.L(12, 3, 12, 21, 0.9, "gold") d.L(4, 4, 20, 4, 1, "gold", nil, 0.08) d.B(12, 2, 1.7, 1.7, "gold", 0.15) d.P({ 5, 5, 19, 5, 19, 16, 15.5, 14, 12, 18, 8.5, 14, 5, 16 }, "purple", 0.58, 0.35) d.l(6, 6, 6, 13, "#d8a8f8") d.l(6, 13, 8, 12, "#ffcf5c") d.l(17, 13, 15, 12, "#ffcf5c") d.G(9, 6, { "..#..", "..#..", "#####", "..#..", "..#..", "..#.." }, { ["#"] = "#ffcf5c" }) d.K(12, 21, 4, 1.3, "stone", 0.6) d.fl(2, 21, 5, 20, "#d8b27a") d.fl(18, 20, 21, 21, "#d8b27a") d.fl(1, 18, 2, 17, "#ac7c30") d.fl(22, 18, 21, 17, "#ac7c30")
end)
-- La nota il cui gambo è una saetta.
def("inno", function(d) d.P({ 13, 1, 21, 1, 17, 7, 21, 7, 11, 19, 13, 11, 9, 11 }, "yellow", 0.76, 0.3) d.l(14, 3, 11, 9, "#ffffff") d.B(7.6, 18.6, 4.8, 3.2, "gold", 0.1) d.p(5, 17, CREAM) d.s(4, 7, 1, "#b89cf0") d.s(20, 16, 1, "#b89cf0") end)
-- La nuvola di fumo verde che esce dal fuoco.
def("fumo_acre", function(d) d.B(7, 8, 5, 4.2, "green", 0.02) d.B(16.6, 7.4, 5.2, 4.4, "green") d.B(12, 5.4, 5, 4.2, "green", 0.14) d.B(12, 10, 4, 3, "green", 0.08) d.F(7, 21, 2.8, 7) d.F(17, 21, 2.8, 7) d.F(12, 21, 3.6, 9) d.p(9, 7, INK) d.p(10, 7, INK) d.p(13, 7, INK) d.p(14, 7, INK) d.l(11, 9, 12, 9, INK) end)
-- La lacrima di sangue col Segno lilla sopra.
def("lacrimosa", function(d) d.D(12, 6, 6, "red") d.P({ 12, 0, 15, 4, 12, 8, 9, 4 }, "lilac", 0.78) d.p(11, 3, "#ffffff") d.p(12, 4, "#6248a0") d.fl(4, 9, 5, 12, "#b89cf0") d.fl(20, 9, 19, 12, "#b89cf0") d.l(8, 15, 8, 17, "#ffe2c4") end)
end
