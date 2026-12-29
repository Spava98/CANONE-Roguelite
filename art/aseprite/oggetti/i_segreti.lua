-- I quattro oggetti delle stanze nascoste (docs/plan/segreti.md §6, dati in secrets_gd.json).
return function(def, K)
local INK = K.INK

-- Il trentatreesimo nome: una lapide con la fila dei nomi consumati e l'ultimo, d'oro, ancora leggibile.
def("trentatreesimo_nome", function(d)
  d.Q(3, 20, 18, 3, "marble", 0.42)
  d.T(12, 2, 20, { 0, 3, 0.12, 6, 0.3, 7.6, 1, 7.6 }, "marble", 0.02)
  for i = 0, 3 do d.l(7, 6 + i * 2, 16 - (i % 2) * 2, 6 + i * 2, "#565c84") end
  d.l(7, 15, 16, 15, "#ffcf5c") d.l(7, 16, 14, 16, "#dba441") d.p(7, 14, "#ffe9a0") d.p(11, 14, "#ffe9a0") d.p(15, 14, "#ffe9a0")
  d.l(16, 3, 14, 8, "#565c84") d.s(19, 13, 2)
end)
-- Canna maestra: una sola canna d'organo, grossa, con la bocca e quattro tacche sul piede.
def("canna_maestra", function(d)
  d.C(5, 9, 5, 18, 1.8, "brass", nil, 0.02) d.C(19, 6, 19, 18, 1.8, "brass", nil, 0.02)
  d.C(12, 2, 12, 18, 3.6, "gold", nil, 0.05) d.K(12, 2.4, 3.4, 1.4, "black", 0.2)
  d.P({ 9, 14, 12, 9, 15, 14 }, "black", 0.1) d.l(9, 15, 15, 15, "#fff0a0")
  d.Q(2, 17, 20, 5, "wood", 0.55) for i = 0, 3 do d.l(6 + i * 4, 18, 6 + i * 4, 20, "#ffe9a0") end
  d.s(19, 3, 1)
end)
-- Foglio bianco: vuoto, con l'angolo piegato, e intorno i colori dei sei Timbri che può prendere.
def("foglio_bianco", function(d)
  d.P({ 5, 2, 15, 2, 20, 7, 20, 22, 5, 22 }, "ivory", 0.9, 0.16) d.P({ 15, 2, 20, 7, 15, 7 }, "ivory", 0.45, 0.1)
  d.l(6, 21, 19, 21, "#c8c0a8")
  for i, c in ipairs { "#ffcf5c", "#e8743c", "#d0509a", "#6ab854", "#4a9dff", "#ac6ce0" } do d.p(7 + (i - 1) * 2, 18, c) d.p(7 + (i - 1) * 2, 19, c) end
end)
-- Il tredicesimo rintocco: la campana di bronzo col numero, e l'onda che parte.
def("tredicesimo_rintocco", function(d)
  d.A(12, 4, 2.4, 2.2, 0, 360, 1, "iron", 0.06)
  d.B(12, 19.6, 2, 2, "iron", 0.1)
  d.T(12, 5, 19, { 0, 2.4, 0.15, 5, 0.6, 6.4, 0.85, 8, 1, 9 }, "bronze", 0.05)
  d.l(5, 17, 19, 17, "#70382c")
  d.G(8, 9, { "##..###", ".#....#", ".#..###", ".#....#", "###.###" }, { ["#"] = "#3a1420" })
  d.O(12, 12, 11.4, 9, 150, 210, "#ffcf5c") d.O(12, 12, 11.4, 9, -30, 30, "#ffcf5c")
end)
-- La tromba che sa smettere: rivolta a sinistra, con la sordina blu nella campana e la corona della pausa sopra.
def("tromba_che_smette", function(d)
  d.B(3.6, 14.6, 2.6, 3.4, "navy", 0.2) d.K(2.2, 14.6, 1, 2, "silver", 0.75)
  d.A(16.4, 17, 4.6, 3.2, 0, 360, 1.1, "gold", 0.04) d.L(12, 14.6, 21.8, 14.6, 1.3, "gold", nil, 0.08) d.L(22, 13.2, 22, 16, 1, "gold")
  for i = 0, 2 do d.C(14 + i * 2.4, 11, 14 + i * 2.4, 17.6, 0.9, "gold", nil, 0.12) d.o(14 + i * 2.4, 10, "#9be7ff") end
  d.P({ 13, 13.4, 10, 12.6, 6, 8.6, 5, 8.6, 5, 20.6, 6, 20.6, 10, 16.8, 13, 16 }, "gold", 0.7)
  d.l(7, 12, 11, 14, "#fff0a0")
  for _, q in ipairs { { 6, 5 }, { 7, 4 }, { 8, 3 }, { 9, 3 }, { 10, 3 }, { 11, 4 }, { 12, 5 }, { 9, 5 } } do d.o(q[1], q[2], "#9be7ff") end
end)
-- Il nastro della festa: il fiocco rosso e oro coi due sonagli, uno per banda.
def("nastro_della_festa", function(d)
  d.P({ 11, 10, 8, 21, 5, 19, 3, 21, 8, 10 }, "red", 0.4) d.P({ 13, 10, 16, 21, 19, 19, 21, 21, 16, 10 }, "red", 0.34)
  d.l(9, 12, 6, 19, "#ffcf5c") d.l(15, 12, 18, 19, "#ffcf5c")
  d.P({ 12, 9, 7, 3, 2, 4, 2, 13, 7, 14 }, "red", 0.62) d.P({ 12, 9, 17, 3, 22, 4, 22, 13, 17, 14 }, "red", 0.52)
  d.l(4, 5, 9, 8, "#ffcf5c") d.l(4, 12, 9, 10, "#ffcf5c") d.l(20, 5, 15, 8, "#ffcf5c") d.l(20, 12, 15, 10, "#ffcf5c")
  d.P({ 5, 7, 8, 9, 5, 10 }, "red", 0.12, 0.05) d.P({ 19, 7, 16, 9, 19, 10 }, "red", 0.12, 0.05)
  d.B(12, 9, 2.6, 2.8, "gold", 0.1)
  d.B(10, 17, 2, 2, "gold", 0.12) d.B(14, 18.6, 2, 2, "gold", 0.06) d.p(10, 18, "#3a1420") d.p(14, 19, "#3a1420")
end)
end
