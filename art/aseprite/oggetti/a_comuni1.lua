-- Reliquie comuni, prima parte. Un disegno per oggetto, con le forme di kit.lua.
return function(def, K)
local INK, CREAM = K.INK, K.CREAM

-- Il panetto d'ambra nella scatolina di legno, col solco lasciato dall'arco.
def("colofonia", function(d)
  d.Q(2, 14, 20, 7, "wood", 0.55) d.l(3, 17, 20, 17, "#683e28")
  d.P({ 4, 6, 7, 3, 20, 3, 20, 13, 17, 16, 4, 16 }, "amber", 0.5) d.P({ 4, 6, 7, 3, 20, 3, 17, 6 }, "amber", 0.88, 0.1)
  d.P({ 17, 6, 20, 3, 20, 13, 17, 16 }, "amber", 0.3, 0.1)
  d.P({ 9, 6, 13, 3, 15, 3, 11, 6 }, "amber", 0.35, 0) d.l(9, 6, 9, 9, "#964420") d.l(10, 6, 10, 8, "#964420")
  d.l(6, 8, 6, 13, "#fffbd8") d.p(7, 8, "#fffbd8") d.p(14, 12, "#ffd878") d.p(13, 13, "#ffd878")
  d.Q(2, 16, 20, 5, "wood", 0.62) d.p(4, 18, "#ffcf5c") d.p(19, 18, "#ffcf5c")
end)
-- Piramide di legno con l'anello della catenella e l'asta d'ottone.
def("metronomo_tascabile", function(d)
  d.A(12, 3.5, 2, 2, 0, 360, 0.8, "brass")
  d.P({ 9.5, 5, 14.5, 5, 19, 20, 5, 20 }, "wood", 0.62)
  d.P({ 10.5, 8, 13.5, 8, 15.5, 17, 8.5, 17 }, "black", 0.2, 0.1)
  d.C(12, 17, 16, 6, 0.8, "brass", nil, 0.2) d.Q(13, 9, 4, 3, "gold", 0.75)
  d.Q(3, 19, 18, 3, "wood", 0.6) d.p(6, 20, "#ffcf5c") d.p(17, 20, "#ffcf5c")
end)
-- La sordina d'ebano a tre denti, un dente spezzato che vola via e la crepa.
def("sordino_rotto", function(d)
  d.L(4.5, 5, 4.5, 14, 1.9, "leather") d.L(11, 4, 11, 14, 1.9, "leather") d.L(17.5, 12, 17.5, 14, 1.9, "leather")
  d.L(19, 3.5, 20, 7, 1.7, "leather")
  d.Q(2, 13, 18, 8, "leather", 0.55) d.Q(4, 18, 14, 2, "brass", 0.6)
  d.w(14, 13, 12, 15, INK) d.l(12, 15, 14, 17, INK) d.l(14, 17, 12, 20, INK) d.l(15, 13, 13, 15, "#d49c68")
  d.f(16, 9, "#d49c68") d.f(18, 10, "#aa6c40")
end)
-- Il piano inclinato con lo spartito e il treppiede.
def("leggio", function(d)
  d.C(12, 12, 12, 18, 1.2, "wood") d.L(12, 17, 5, 21, 1.1, "wood") d.L(12, 17, 19, 21, 1.1, "wood") d.B(12, 16.5, 2, 1.8, "brass")
  d.P({ 3, 2, 21, 2, 22, 13, 2, 13 }, "wood", 0.45)
  d.P({ 5, 3, 11.5, 4, 11.5, 11, 4, 10 }, "paper", 0.86) d.P({ 12.5, 4, 19, 3, 20, 10, 12.5, 11 }, "paper", 0.76)
  for y = 5, 9, 2 do d.l(6, y, 10, y, "#84706c") d.l(14, y, 18, y, "#84706c") end
  d.p(7, 7, INK) d.p(9, 5, INK) d.p(15, 7, INK) d.p(17, 5, INK)
  d.Q(2, 12, 20, 2, "wood", 0.75)
end)
-- Un grumo nero e lucido di resina, con i riflessi ambrati.
def("pece_greca", function(d)
  d.P({ 11, 3, 16, 6, 21, 14, 19, 20, 5, 20, 2, 14, 6, 8 }, "black", 0.35)
  d.P({ 11, 3, 13, 9, 8, 14, 2, 14, 6, 8 }, "navy", 0.6) d.P({ 11, 3, 16, 6, 18, 12, 13, 9 }, "black", 0.55)
  d.P({ 13, 9, 18, 12, 14, 18, 8, 14 }, "amber", 0.42) d.P({ 18, 12, 21, 14, 19, 20, 14, 18 }, "black", 0.2)
  d.l(7, 9, 10, 5, "#d2ecf8") d.p(6, 10, "#92bae8") d.p(12, 13, "#ffd878") d.p(13, 12, "#fffbd8")
end)
-- Il flautino d'argento in diagonale, coi fori e le chiavi, e il suono acuto che esce.
def("ottavino", function(d)
  d.L(4, 20, 19, 5, 2.3, "silver") d.L(14, 10, 15.5, 8.5, 2.9, "silver") d.L(4, 20, 5, 19, 2.8, "brass")
  for i = 0, 3 do d.p(7 + i * 2, 16 - i * 2, INK) d.p(8 + i * 2, 16 - i * 2, "#dba441") end
  d.p(17, 6, INK) d.p(18, 6, INK)
  d.f(9, 5, "#86cfcf") d.f(11, 3, "#c9f0dc") d.f(8, 8, "#4aa3b4") d.s(6, 3, 1, "#86cfcf") d.f(13, 6, "#86cfcf")
end)
-- Il foglio che gocciola, l'inchiostro che cola, la parte bassa inzuppata.
def("spartito_bagnato", function(d)
  d.P({ 4, 2, 17, 2, 20, 5, 20, 18, 16, 16, 12, 19, 8, 16, 4, 18 }, "paper", 0.8) d.P({ 17, 2, 20, 5, 17, 5 }, "paper", 0.45)
  d.P({ 4, 13, 20, 12, 20, 18, 16, 16, 12, 19, 8, 16, 4, 18 }, "water", 0.72)
  for y = 5, 11, 3 do d.l(6, y, 17, y, "#84706c") end
  d.p(8, 6, INK) d.p(8, 7, INK) d.p(12, 5, INK) d.p(12, 4, INK) d.p(15, 9, INK)
  d.l(9, 11, 9, 14, "#28427e") d.l(14, 11, 14, 15, "#28427e") d.l(11, 11, 11, 12, "#28427e")
  d.D(6, 18, 1.4, "water") d.D(16, 18, 1.4, "water")
end)
-- La moneta d'argento con la nota in rilievo.
def("obolo", function(d)
  d.K(12, 12, 10.2, 10.2, "silver", 0.62) d.K(12, 12, 7.8, 7.8, "silver", 0.72)
  d.G(8, 6, { "....##..", "....#.#.", "....#..#", "....#..#", "....#...", ".####...", "#####...", "#####...", ".###...." }, { ["#"] = "#1a2036" }) d.p(5, 8, "#ffffff") d.p(6, 7, "#ffffff") d.s(19, 5, 1, "#e4eef0")
end)
-- Il triangolo d'osso con le tre tacche del terzo colpo.
def("plettro", function(d)
  d.g.lathe { cx = 12, y0 = 3, y1 = 21, w = K.L.curve { { 0, 7 }, { 0.12, 9.6 }, { 0.35, 9 }, { 0.75, 4.5 }, { 1, 1.5 } }, ramp = K.R.bone, k = 0.05 }
  for i = 0, 2 do d.l(8 + i * 3, 7, 8 + i * 3, 11, "#5a5260") d.l(9 + i * 3, 7, 9 + i * 3, 11, "#ffffff") end
  d.l(9, 14, 14, 14, "#dba441")
end)
-- La canna d'ancia legata col filo rosso, spezzata in cima, la scheggia che vola.
def("ancia", function(d)
  d.P({ 8, 8, 10, 5, 12, 9, 14, 6, 16, 9, 17, 21, 7, 21 }, "amber", 0.72) d.P({ 16, 2, 19, 1, 18, 6 }, "amber", 0.8)
  d.l(10, 8, 10, 13, "#fffbd8") d.l(14, 9, 14, 13, "#cc7424")
  d.Q(6, 14, 12, 5, "red", 0.55) d.l(7, 15, 16, 15, "#ff9a7c") d.l(7, 17, 16, 17, "#560f2a") d.L(17, 16, 20, 19, 0.8, "red")
end)
-- La candela consumata, la cera colata e la fiammella.
def("candela", function(d)
  d.B(12, 19.5, 9.5, 2.6, "brass") d.T(12, 11, 20, { 0, 4.6, 0.4, 4.8, 0.8, 5.4, 1, 6.5 }, "ivory", 0.12)
  d.L(8, 12, 7.5, 16, 1.3, "ivory", nil, 0.15) d.L(15.5, 12, 16.5, 18, 1.4, "ivory") d.B(12, 11.5, 4, 1.4, "amber", 0.2)
  d.w(12, 9, 12, 11, INK) d.F(12, 9, 2.8, 7.5) d.f(5, 5, "#7a5228") d.f(19, 6, "#7a5228")
end)
-- I dischi di rame e zinco impilati, i due fili e la scintilla.
def("pila", function(d)
  d.S({ 6, 8, 5, 4, 8, 3 }, 0.8, "red") d.S({ 18, 8, 19, 4, 16, 3 }, 0.8, "navy")
  for i = 0, 5 do d.T(12, 18 - i * 2, 20 - i * 2, { 0, 7.6, 1, 7.6 }, i % 2 == 0 and "copper" or "silver", 0.05) end
  d.B(12, 8, 7.4, 1.6, "silver", 0.15) d.Q(3, 20, 18, 2, "wood", 0.6)
  d.s(12, 3, 2, "#86cfcf")
end)
-- La pelle tesa vista dall'alto, il cerchio di cuoio e i lacci.
def("pelle_di_tamburo", function(d)
  d.B(12, 12, 10.4, 10.2, "leather", 0.08) d.B(12, 12, 8, 7.8, "bone", 0.12)
  for i = 0, 11 do local a = i * math.pi / 6 d.p(11.5 + math.cos(a) * 9, 11.5 + math.sin(a) * 9, "#f8e8b0") end
  d.A(12, 12, 3.6, 3.4, 20, 160, 0.5, "bone", -0.35) d.l(7, 8, 10, 6, "#ffffff") d.p(14, 9, "#beb49a") d.p(15, 10, "#beb49a")
end)
-- La matassa color crema a spire, legata col nodo rosso, coi capi liberi.
def("corda_di_budello", function(d)
  d.S({ 14, 6, 18, 2, 21, 3 }, 0.8, "amber") d.S({ 10, 6, 6, 2, 3, 4 }, 0.8, "amber")
  d.A(12, 13, 8, 6.6, 0, 360, 2.5, "ivory") for i = 0, 11 do local a = i * math.pi / 6 d.l(11.5 + math.cos(a) * 6.6, 12.5 + math.sin(a) * 5.4, 11.5 + math.cos(a + 0.2) * 9.4, 12.5 + math.sin(a + 0.2) * 8, "#b49a80") end
  d.Q(9, 4, 6, 5, "red", 0.6) d.l(10, 6, 13, 6, "#ff9a7c")
end)
-- Il corpo del violino senza manico, con le effe, il ponticello e la cordiera.
def("cassa_armonica", function(d)
  d.T(12, 2, 21, { 0, 3.5, 0.12, 6.4, 0.28, 6.4, 0.45, 4.6, 0.6, 5.4, 0.78, 8.4, 0.92, 7.4, 1, 4 }, "copper", 0.02)
  d.l(8, 10, 7, 13, INK) d.p(9, 9, INK) d.l(16, 10, 17, 13, INK) d.p(15, 9, INK)
  d.Q(9, 13, 6, 2, "ivory", 0.8) d.Q(11, 2, 2, 7, "black", 0.4) d.P({ 10, 15, 14, 15, 13, 20, 11, 20 }, "black", 0.4)
  d.p(7, 5, "#fff2d4") d.p(5, 16, "#fff2d4") d.p(5, 17, "#ffc890")
end)
end
