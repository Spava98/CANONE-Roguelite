-- Reliquie rare, prima parte.
return function(def, K)
local INK, CREAM = K.INK, K.CREAM

-- Una nota d'oro e la sua copia che la segue un passo dopo.
def("canone_doppio", function(d) d.N(14, 18.5, "cold", 11, true) d.N(6, 16, "gold", 12, true, 3) end)
-- Il metronomo scuro con l'asta rossa che parte all'indietro, e la freccia.
def("controtempo", function(d)
  d.P({ 11, 3, 15, 3, 20, 20, 6, 20 }, "plum", 0.62) d.P({ 12, 6, 14, 6, 16, 17, 9, 17 }, "black", 0.18, 0.1) d.C(13, 17, 6, 7, 1, "red", nil, 0.1) d.Q(6, 8, 4, 3, "red", 0.75)
  d.Q(4, 19, 18, 3, "plum", 0.7) d.S({ 9, 2.5, 5, 2, 2.5, 5 }, 0.7, "gold") d.P({ 0, 4, 5, 5, 2, 9 }, "gold", 0.8)
end)
-- La bomba nera con la miccia accesa e il suo eco viola dietro.
def("eco_detonante", function(d)
  d.B(15, 15, 6.8, 6.8, "purple", 0.05) d.B(9, 14, 7.6, 7.6, "black", 0.12) d.Q(9, 5, 5, 4, "iron", 0.6) d.S({ 12, 5, 14, 2.5, 17, 3 }, 0.8, "ivory")
  d.s(19, 4, 2, "#ffb040") d.f(20, 2, "#f07830") d.f(21, 6, "#f07830") d.p(6, 11, "#d2ecf8") d.p(5, 12, "#d2ecf8") d.p(6, 12, "#92bae8")
end)
-- Il braciere di ferro pieno di braci, con tre fiamme come tre voci.
def("coro_di_braci", function(d)
  d.F(6, 12, 2.8, 7) d.F(18, 12, 2.8, 7) d.F(12, 12, 3.8, 11)
  d.L(6, 17, 4, 21.5, 1, "iron") d.L(18, 17, 20, 21.5, 1, "iron") d.L(12, 17, 12, 21.5, 1, "iron", nil, -0.1)
  d.T(12, 11, 19, { 0, 9.8, 0.2, 9.8, 0.35, 8.8, 1, 4 }, "iron", 0.08) for i = 0, 5 do d.p(4 + i * 3, 11, i % 2 == 0 and "#ffb040" or "#c0402c") end d.p(8, 15, "#f07830") d.p(12, 15, "#f07830") d.p(16, 15, "#f07830")
end)
-- La goccia di sangue con la metà alta gelata, coi cristalli di brina.
def("sangue_freddo", function(d)
  d.T(12, 2, 21, { 0, 0.5, 0.25, 2.8, 0.6, 7, 0.8, 7.2, 1, 3 }, "red", 0.05)
  d.P({ 12, 2, 15, 7, 18, 12, 15, 11, 13, 14, 11, 11, 8, 14, 6, 12, 9, 7 }, "cold", 0.82) d.l(11, 6, 8, 11, "#ffffff") d.p(8, 16, "#ff9a7c") d.p(8, 17, "#ffe2c4")
  d.s(3, 6, 1, "#86cfcf") d.s(20, 5, 1, "#c9f0dc") d.f(21, 15, "#86cfcf")
end)
-- Il calice di vetro che vibra, con una crepa e il suono che esce.
def("vetro_cantante", function(d)
  d.T(12, 13, 20, { 0, 1.3, 0.8, 1.2, 1, 1.6 }, "glass", 0.1) d.T(12, 19, 22, { 0, 2, 0.6, 6, 1, 6.4 }, "glass", 0.1) d.T(12, 3, 14, { 0, 6.8, 0.4, 7, 0.75, 4.8, 1, 1.4 }, "glass", 0.05) d.K(12, 3.6, 6.4, 1.3, "cold", 0.45)
  d.l(7, 5, 7, 9, "#ffffff") d.l(15, 5, 13, 8, "#12304a") d.l(13, 8, 15, 11, "#12304a") d.p(16, 6, "#ffffff")
  d.fl(2, 4, 2, 9, "#86cfcf") d.fl(21, 4, 21, 9, "#86cfcf") d.f(0, 6, "#4aa3b4") d.f(23, 6, "#4aa3b4")
end)
-- Il pendolo d'orologio a muro, il disco lucido e i segni dell'oscillazione.
def("pendolo", function(d)
  d.P({ 7, 3, 12, 1, 17, 3, 17, 6, 7, 6 }, "wood", 0.7) d.C(12, 5, 12, 14, 1, "gold", nil, 0.1) d.Q(10, 8, 5, 2, "gold", 0.6) d.K(12, 16, 5.8, 5.8, "gold", 0.6) d.K(12, 16, 3.6, 3.6, "gold", 0.8) d.p(10, 14, CREAM) d.p(12, 16, "#7a5228") d.p(11, 16, "#7a5228")
  d.O(12, 5, 13, 13, 20, 45) d.O(12, 5, 13, 13, 135, 160) d.O(12, 5, 10, 10, 28, 45, "#4aa3b4") d.O(12, 5, 10, 10, 135, 152, "#4aa3b4")
end)
-- La nota d'oro sopra la pozza e il suo riflesso capovolto nell'acqua.
def("specchio_d_acqua", function(d)
  d.K(12, 17, 10.4, 5, "water", 0.45) d.K(12, 17, 8, 3.4, "water", 0.58) d.N(10, 11, "gold", 9, true)
  d.G(8, 14, { "####..", "####..", "...##.", "....#.", "....##" }, { ["#"] = "#dba441" }) d.l(4, 16, 6, 16, "#f6ffff") d.l(16, 19, 18, 19, "#aeeafa") d.l(5, 19, 6, 19, "#aeeafa")
end)
-- La mezzaluna del fendente d'argento che rimanda indietro il proiettile.
def("fendente_riflesso", function(d)
  d.P({ 13, 1, 19, 5, 22, 12, 19, 19, 13, 22, 16, 17, 17, 12, 16, 6 }, "silver", 0.72) d.l(18, 5, 20, 11, "#ffffff") d.l(20, 12, 18, 18, "#8a9cb4")
  d.L(8, 11, 13, 13, 0.7, "fire") d.B(6, 10, 3, 3, "fire", 0.25) d.fl(8, 18, 13, 14, "#c0402c") d.f(6, 20, "#7a1c2c") d.s(15, 13, 1, "#ffe27a")
end)
-- L'onda che si arriccia, con la schiuma bianca sulla cresta.
def("onda_portante", function(d)
  d.P({ 1, 21, 1, 15, 4, 8, 9, 3, 15, 3, 19, 6, 20, 10, 18, 12, 16, 9, 13, 8, 11, 11, 13, 15, 18, 17, 22, 15, 22, 21 }, "water", 0.56)
  d.S({ 5, 7.5, 9, 3.6, 14.5, 3, 18.6, 5.6, 20, 10, 18, 12 }, 1.2, "pale", nil, 0.3) d.l(4, 14, 8, 8, "#aeeafa") d.l(6, 17, 9, 11, "#64c4ea") d.l(3, 19, 20, 19, "#1c62a0") d.l(8, 17, 12, 18, "#aeeafa") d.l(17, 18, 21, 17, "#f6ffff")
  d.f(21, 13, "#f6ffff") d.f(18, 14, "#c9f0dc") d.f(21, 4, "#c9f0dc") d.f(15, 12, "#f6ffff")
end)
-- La nota d'argento col punto rosso dello staccato sotto, e la scintilla del critico.
def("staccato", function(d) d.N(9, 14, "silver", 11, true, 3) d.B(9, 20, 2, 2, "red", 0.2) d.s(18, 13, 2, "#ff9a7c") end)
-- Tre note rosse uguali che crescono, una dopo l'altra.
def("ostinato_rosso", function(d) d.N(4, 20, "red", 7, false, 2) d.N(10.5, 18.5, "red", 10, false, 2.5) d.N(17.5, 16.5, "red", 13, false, 3) d.f(5, 9, "#8e1c34") d.f(12, 5, "#c8303c") end)
-- La nota d'oro e la sua gemella capovolta, viola.
def("canone_inverso", function(d)
  d.N(6, 19, "gold", 14, true) d.C(15.8, 6, 15.8, 18, 0.95, "purple", nil, 0.1) d.S({ 15.5, 19, 13.5, 17, 13, 14 }, 1, "purple", 0.6, 0.1) d.B(17.8, 5, 3, 2.4, "purple", 0.15)
end)
-- La nota appesa a una catena di anelli di ferro.
def("catena_di_note", function(d)
  d.A(18.5, 4, 2.6, 2, 0, 360, 0.8, "silver") d.A(14.5, 7, 2.6, 2, 0, 360, 0.8, "iron", 0.15) d.A(17.5, 10.5, 2, 2.6, 0, 360, 0.8, "silver") d.A(13, 11, 2, 2.4, 0, 360, 0.8, "iron", 0.15)
  d.N(6, 18.5, "gold", 9, false, 3) d.L(8, 9.6, 11.5, 10.5, 0.9, "gold") d.A(19, 15.5, 2, 2.6, 0, 360, 0.8, "iron", 0.15) d.A(17, 19.5, 2.4, 1.8, 0, 360, 0.8, "silver")
end)
-- Il pedale d'ottone che esce dal basamento di legno, e il suono che si allunga.
def("pedale_di_risonanza", function(d)
  d.Q(2, 4, 8, 17, "wood", 0.55) d.Q(4, 7, 4, 9, "black", 0.2) d.S({ 6, 12, 10, 13, 14, 16, 18, 17 }, 1.8, "gold", 2.6, 0.05) d.B(18, 17, 3.8, 2.6, "gold", 0.05) d.p(16, 15, CREAM)
  d.fl(12, 8, 14, 7, "#86cfcf") d.fl(15, 7, 17, 8, "#86cfcf") d.fl(18, 8, 21, 6, "#4aa3b4") d.fl(12, 5, 15, 4, "#4aa3b4")
end)
-- I polmoni rosa dentro la freccia che gira in tondo.
def("respirazione_circolare", function(d)
  d.A(12, 12, 9.6, 9.6, -50, 250, 1.1, "cold", 0.1) d.P({ 13, 0, 13, 6, 8, 3 }, "cold", 0.8)
  d.C(12, 5, 12, 10, 1.1, "pink", nil, 0.1) d.P({ 11, 9, 11, 17, 6, 18, 5, 14, 8, 9 }, "pink", 0.68) d.P({ 13, 9, 16, 9, 19, 14, 18, 18, 13, 17 }, "pink", 0.56) d.l(10, 11, 7, 15, "#983870") d.l(14, 11, 17, 15, "#983870") d.p(8, 11, "#fff4ec")
end)
-- Il vaso di vetro viola a spirali d'oro, col collo stretto.
def("vetro_di_murano", function(d)
  d.T(12, 1, 21, { 0, 4, 0.1, 2.4, 0.25, 2, 0.5, 7.6, 0.7, 7.6, 0.92, 3.4, 1, 4.6 }, "purple", 0.06)
  for i = 0, 2 do d.l(5, 14 - i * 0 + i * 3 - 2, 18, 9 + i * 3, "#dba441") d.l(9, 12 + i * 3 - 1, 13, 10 + i * 3, "#ffe9a0") end d.l(8, 2, 15, 2, "#ffcf5c") d.l(7, 9, 6, 12, "#f8e8ff") d.p(10, 5, "#f8e8ff")
end)
-- L'ancora di ferro con la cima avvolta sul fusto.
def("ancora", function(d)
  d.A(12, 3.6, 2, 2, 0, 360, 0.9, "iron", 0.1) d.L(12, 6, 12, 20, 1.5, "iron", nil, 0.1) d.L(7, 8, 17, 8, 1.2, "iron", nil, 0.1) d.A(12, 12, 8.4, 8.4, 10, 170, 1.6, "iron", 0.08) d.P({ 1, 14, 4, 9, 7, 15 }, "iron", 0.7) d.P({ 17, 15, 20, 9, 23, 14 }, "iron", 0.6)
  d.S({ 9, 12, 15, 10.5 }, 0.9, "amber") d.S({ 9, 15, 15, 13.5 }, 0.9, "amber") d.S({ 15, 14, 18, 16, 16, 20 }, 0.8, "amber")
end)
-- La nota d'oro col trattino del tenuto e la pozza di luce che resta a terra.
def("nota_tenuta", function(d) d.K(12, 19, 9.5, 3, "amber", 0.6) d.K(12, 19, 6, 1.7, "yellow", 0.85) d.N(11, 13, "gold", 10, true, 3) d.Q(7, 16, 9, 2, "ivory", 0.8) end)
-- Lo specchio a mano di ferro con il vetro crepato e una scheggia che salta.
def("specchio_rotto", function(d)
  d.L(11, 15, 11, 21, 1.5, "iron", nil, 0.1) d.B(11, 21, 2.2, 1.6, "iron") d.K(11, 9, 8, 8, "iron", 0.65) d.K(11, 9, 6, 6, "glass", 0.68)
  d.l(11, 9, 6, 6, INK) d.l(11, 9, 13, 3, INK) d.l(11, 9, 16, 11, INK) d.l(11, 9, 8, 14, INK) d.l(8, 5, 9, 4, "#ffffff") d.l(12, 11, 14, 13, "#ffffff") d.p(7, 9, "#ffffff")
  d.P({ 18, 13, 22, 12, 20, 18 }, "glass", 0.85) d.s(20, 4, 1, "#a0dad4")
end)
-- La campanella a mano col manico di legno, che tintinna.
def("campanella_d_argento", function(d)
  d.L(12, 2.5, 12, 8, 1.8, "wood", 1.3, 0.08) d.B(12, 19.5, 2, 2, "iron", 0.1) d.T(12, 8, 19, { 0, 1.6, 0.12, 3.6, 0.6, 5, 0.9, 7.6, 1, 8.4 }, "silver", 0.06) d.l(6, 16, 17, 16, "#5a6a88") d.l(9, 11, 8, 15, "#ffffff")
  d.O(12, 14, 10.5, 8, 150, 210) d.O(12, 14, 10.5, 8, -30, 30)
end)
-- La sacca di pelle di pecora coi bordoni di legno che spuntano.
def("zampogna", function(d)
  d.L(8, 11, 4, 2, 1.3, "wood", 1.8) d.L(11, 10, 10, 1.5, 1.3, "wood", 1.8) d.L(15, 10, 19, 3, 1, "wood", 1.4) d.L(14, 17, 19, 21.5, 1.3, "wood", 2) d.B(11, 13.5, 8.8, 5.8, "ivory", 0.02)
  for i = 0, 9 do d.t(5 + i * 7 % 13, 10 + i * 3 % 7, i % 2 == 0 and 0.18 or -0.2) end d.S({ 4, 16, 10, 18.6, 17, 16.5 }, 1, "red") d.p(4, 5, "#ffcf5c") d.p(10, 5, "#ffcf5c")
end)
-- La fiamma che si divide in tre lingue.
def("lingua_di_fuoco", function(d)
  d.P({ 12, 1, 15, 6, 15, 10, 18, 5, 21, 12, 20, 18, 15, 22, 8, 22, 3, 18, 2, 11, 5, 6, 8, 11, 9, 6 }, "fire", 0.5) d.P({ 12, 6, 14, 12, 18, 11, 18, 17, 14, 21, 9, 21, 5, 17, 5, 12, 9, 14 }, "fire", 0.74, 0.1) d.P({ 12, 12, 15, 17, 13, 21, 10, 21, 8, 17 }, "fire", 0.95, 0.1) d.f(6, 3, "#f07830") d.f(18, 2, "#f07830")
end)
-- Il ciottolo liscio e bagnato, coi cerchi dell'acqua attorno.
def("sasso_di_fiume", function(d)
  d.K(12, 15, 10.6, 6, "water", 0.35) d.A(12, 15.5, 8.6, 4.4, 0, 360, 0.6, "water", 0.35) d.B(12, 12, 7.2, 5.6, "stone", 0.1) d.l(8, 9, 11, 8, "#e6f4e0") d.p(7, 10, "#e6f4e0") d.p(14, 12, "#1e3450") d.p(16, 13, "#1e3450") d.p(10, 14, "#1e3450") d.S({ 6, 15.5, 12, 17.4, 18, 15.5 }, 0.7, "pale", nil, 0.3)
end)
-- I due fili di ferro intrecciati con le punte, e una goccia di sangue.
def("filo_spinato", function(d)
  d.S({ 1, 7, 7, 9, 12, 7, 17, 9, 22, 7 }, 1.05, "iron", nil, 0.15) d.S({ 1, 9, 7, 7, 12, 9, 17, 7, 22, 9 }, 0.9, "silver", nil, 0.1)
  for _, x in ipairs { 6, 17 } do d.L(x - 2.5, 3.5, x + 2.5, 12.5, 0.8, "silver", 0.6, 0.1) d.L(x + 2.5, 3.5, x - 2.5, 12.5, 0.8, "iron", 0.6, 0.2) end
  d.p(3, 12, "#c8303c") d.p(4, 11, "#c8303c") d.p(14, 12, "#c8303c") d.D(4, 14, 2, "red") d.D(14.5, 15, 2.4, "red")
end)
local function fork(d, x, r)
  d.L(x, 14, x, 21, 1.1, r) d.S({ x - 3, 4, x - 3, 11, x - 1.5, 13.6, x + 1.5, 13.6, x + 3, 11, x + 3, 4 }, 1.25, r, nil, 0.06)
end
-- Due diapason, uno d'oro e uno d'argento, e le tre note che partono.
def("diapason_gemello", function(d) fork(d, 17.5, "silver") fork(d, 6.5, "gold") for i = 0, 2 do d.f(8 + i * 4, 2 - i % 2, "#ffe9a0") d.f(8 + i * 4, 1 - i % 2, "#ffe9a0") d.f(7 + i * 4, 2 - i % 2, "#ffe9a0") end end)
-- L'arpetta d'oro coi tre pedali d'argento alla base.
def("arco_composito", function(d)
  for i = 0, 5 do d.w(8 + i * 2, 6 + (i > 3 and i - 3 or 0), 6 + i * 2 - 1, 18 - i * 1.6, i % 2 == 0 and "#e4eef0" or "#8a9cb4") end
  d.L(5, 4, 5, 20, 1.5, "gold", nil, 0.05) d.S({ 5, 4, 9, 2.5, 13, 5, 17, 4, 20, 6 }, 1.5, "gold", nil, 0.05) d.S({ 20, 6, 17, 12, 7, 20 }, 1.8, "gold", 2.2) d.Q(3, 19, 13, 3, "brass", 0.6) for i = 0, 2 do d.L(8 + i * 4, 21, 9 + i * 4, 22, 1.1, "silver", nil, 0.15) end
end)
-- La grande campana di bronzo con la fascia d'oro e il battaglio.
def("campana_maggiore", function(d)
  d.A(12, 3, 2.4, 1.8, 180, 360, 1, "bronze") d.B(12, 20.5, 2.4, 1.8, "iron", 0.1) d.T(12, 3, 20, { 0, 2, 0.12, 5, 0.6, 6.8, 0.88, 9.6, 1, 10.4 }, "bronze", 0.04)
  d.l(5, 14, 18, 14, "#ffcf5c") d.l(5, 15, 18, 15, "#7a5228") d.l(6, 7, 17, 7, "#ffcf5c") for i = 0, 3 do d.p(8 + i * 3, 11, "#fff0c4") d.p(8 + i * 3, 12, "#42202a") end d.l(7, 9, 6, 12, "#fff0c4")
end)
-- Il metronomo tutto d'oro con la cresta e l'asta scura, che luccica.
def("metronomo_d_oro", function(d)
  d.B(12, 3, 1.8, 1.8, "gold", 0.1) d.P({ 9, 4, 15, 4, 20, 20, 4, 20 }, "gold", 0.66) d.P({ 10.5, 7, 13.5, 7, 16.5, 17, 7.5, 17 }, "wine", 0.22, 0.05)
  d.l(12, 16, 12, 8, "#ffffff") d.l(11, 16, 11, 8, "#8a9cb4") d.Q(10, 9, 4, 3, "gold", 0.8) d.Q(3, 19, 18, 3, "gold", 0.7) d.l(9, 6, 6, 17, "#fffbe0") d.s(19, 5, 2) d.s(3, 11, 1)
end)
end
