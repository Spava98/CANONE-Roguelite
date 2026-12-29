-- Kit degli oggetti in stile «lume» (lo carica items.lua): 24×24, stesse rampe, luci, retino e contorno scuro di
-- personaggi e stanze (lume_kit.lua). Ogni oggetto è una funzione che disegna con queste forme; le coordinate
-- sono in pixel, il disegno sta fra 1 e 22 (il contorno ne prende uno per lato). Chi viene dopo sta davanti.
local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local L = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local ramp = L.ramp
local M = { S = 24, L = L }

-- Rampe: quelle del titolo più quelle che servono solo agli oggetti (ombre blu notte, luci avorio).
local R = {
  stone = L.STONE, cold = L.COLD, gold = L.GOLD, rose = L.ROSE, navy = L.NAVY, ivory = L.IVORY, skin = L.SKIN, pale = L.PALE,
  wine = L.WINE, wood = L.WOOD, brass = L.BRASS, verd = L.VERD, marble = L.MARBLE, black = L.BLACK, hair = L.HAIR,
  fire = L.FIRE, lilac = L.LILAC, habit = L.HABIT, plum = L.PLUM,
  silver = ramp { "#1a2036", "#343e5c", "#5a6a88", "#8a9cb4", "#bccbd8", "#e4eef0", "#ffffff" },
  iron = ramp { "#0c1020", "#1e2438", "#363f56", "#566278", "#7e8c9c", "#b0bcc0", "#e6ece0" },
  bronze = ramp { "#1c0e18", "#42202a", "#70382c", "#a05c34", "#cc8a48", "#ecbc78", "#fff0c4" },
  copper = ramp { "#220c1a", "#54202a", "#8c3c30", "#c0643c", "#e89458", "#ffc890", "#fff2d4" },
  red = ramp { "#24081c", "#560f2a", "#8e1c34", "#c8303c", "#ee5a50", "#ff9a7c", "#ffe2c4" },
  green = ramp { "#07181c", "#103630", "#1f5c3a", "#3a8a44", "#6ab854", "#a8e078", "#ecffc0" },
  amber = ramp { "#2a1018", "#5c2420", "#964420", "#cc7424", "#f0a63c", "#ffd878", "#fffbd8" },
  water = ramp { "#0a1a3a", "#12386a", "#1c62a0", "#3494cc", "#64c4ea", "#aeeafa", "#f6ffff" },
  crystal = ramp { "#1c1648", "#383084", "#5c58bc", "#8a8ce4", "#b8bffa", "#e0e8ff", "#ffffff" },
  pink = ramp { "#280c30", "#5c1c50", "#983870", "#d06490", "#f098b0", "#ffcad0", "#fff4ec" },
  purple = ramp { "#140a30", "#301458", "#54248c", "#8040bc", "#ac6ce0", "#d8a8f8", "#f8e8ff" },
  leather = ramp { "#140a14", "#30181c", "#562c22", "#80482c", "#aa6c40", "#d49c68", "#f4d4a4" },
  paper = ramp { "#3a2c3a", "#6c5850", "#a08c6c", "#cdb88c", "#eadbb0", "#f8f0d0", "#fffdf0" },
  bone = ramp { "#2c2838", "#5a5260", "#8c8278", "#beb49a", "#e2dabc", "#f6f2dc", "#ffffff" },
  glass = ramp { "#12304a", "#1e5068", "#387e92", "#66b0b8", "#a0dad4", "#d8f6e8", "#ffffff" },
  yellow = ramp { "#2c1c18", "#604418", "#987820", "#ceae2c", "#f0d850", "#fff494", "#ffffe0" },
}
M.R = R
M.INK, M.CREAM = "#141024", "#fffbe0"

local function rr(r)
  if type(r) == "table" then return r end
  if r:sub(1, 1) == "#" then
    return { L.mix(r, "#0c0a24", 0.82), L.mix(r, "#140e2c", 0.62), L.mix(r, "#1c1434", 0.36), L.mix(r, "#1c1434", 0.12), L.mix(r, "#fff4d0", 0.12), L.mix(r, "#fff4d0", 0.45), L.mix(r, "#fffbe8", 0.8) }
  end
  return R[r] or error("rampa sconosciuta: " .. r)
end
M.rr = rr

function M.build(fn, key)
  local g = L.canvas(M.S, M.S, { amp = 0.3 })
  local d = { g = g }
  -- Sfera o ellissoide.
  function d.B(cx, cy, rx, ry, r, k) g.ball { cx = cx, cy = cy, rx = rx, ry = ry or rx, ramp = rr(r), k = k } end
  -- Disco piatto (monete, quadranti, coperchi): luce v, orlo acceso in alto a sinistra e scuro in basso a destra.
  function d.K(cx, cy, rx, ry, r, v)
    g.part()
    local q = rr(r)
    for y = math.floor(cy - ry), math.ceil(cy + ry) do for x = math.floor(cx - rx), math.ceil(cx + rx) do
      local a, b = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
      local e = a * a + b * b
      if e < 1 then g.set(x, y, q, (v or 0.6) - (a + b) * (e > 0.7 and 0.16 or 0.07)) end
    end end
  end
  -- Asta, corda, tubo: capsula da (x0,y0) a (x1,y1), raggio a (e b in fondo).
  function d.L(x0, y0, x1, y1, a, r, b, k) g.limb { x0 = x0, y0 = y0, x1 = x1, y1 = y1, r0 = a, r1 = b or a, ramp = rr(r), k = k } end
  function d.C(x0, y0, x1, y1, a, r, b, k) g.limb { x0 = x0, y0 = y0, x1 = x1, y1 = y1, r0 = a, r1 = b or a, ramp = rr(r), k = k, butt = true } end
  -- Curva: catena di capsule per punti { x, y, x, y, … }, tutta una parte.
  function d.S(p, a, r, b, k)
    g.part()
    local n = #p // 2
    for i = 1, n - 1 do
      local f, h = (i - 1) / (n - 1), i / (n - 1)
      g.limb { x0 = p[i * 2 - 1], y0 = p[i * 2], x1 = p[i * 2 + 1], y1 = p[i * 2 + 2], r0 = a + ((b or a) - a) * f, r1 = a + ((b or a) - a) * h, ramp = rr(r), same = true, k = k }
    end
  end
  -- Arco d'ellisse in gradi (0 = destra, 90 = giù).
  function d.A(cx, cy, rx, ry, a0, a1, th, r, k)
    local p, n = {}, math.max(4, math.ceil(math.abs(a1 - a0) / 18))
    for i = 0, n do
      local a = math.rad(a0 + (a1 - a0) * i / n)
      p[#p + 1] = cx + math.cos(a) * rx; p[#p + 1] = cy + math.sin(a) * ry
    end
    d.S(p, th, r, nil, k)
  end
  -- Solido di rotazione: profilo { t, semilarghezza, … } da y0 a y1.
  function d.T(cx, y0, y1, prof, r, k)
    local pts = {}
    for i = 1, #prof, 2 do pts[#pts + 1] = { prof[i], prof[i + 1] } end
    g.lathe { cx = cx, y0 = y0, y1 = y1, w = L.curve(pts), ramp = rr(r), k = k }
  end
  -- Poligono { x, y, … }: luce v, più chiaro in alto a sinistra (gr = forza della sfumatura).
  function d.P(p, r, v, gr)
    local pts, x0, y0, x1, y1 = {}, 99, 99, -99, -99
    for i = 1, #p, 2 do
      pts[#pts + 1] = { p[i], p[i + 1] }
      x0, y0, x1, y1 = math.min(x0, p[i]), math.min(y0, p[i + 1]), math.max(x1, p[i]), math.max(y1, p[i + 1])
    end
    v, gr = v or 0.55, gr or 0.3
    g.poly(pts, rr(r), function(x, y) return v + gr * (0.5 - ((x - x0) / math.max(1, x1 - x0) * 0.5 + (y - y0) / math.max(1, y1 - y0) * 0.5)) end)
  end
  -- Tavola dritta con gli spigoli in luce.
  function d.Q(x, y, w, h, r, v) g.plate(x, y, w, h, rr(r), v or 0.55) end
  -- Tinte fisse: punto, linea, punto e linea solo dentro la sagoma, bagliore senza contorno.
  function d.p(x, y, c) g.px(x, y, c, true) end
  function d.o(x, y, c) g.part() g.px(x, y, c) end
  function d.l(x0, y0, x1, y1, c) g.line(x0, y0, x1, y1, c, true) end
  function d.w(x0, y0, x1, y1, c) g.part() g.line(x0, y0, x1, y1, c) end
  function d.f(x, y, c) g.fxp(x, y, c) end
  function d.fl(x0, y0, x1, y1, c) g.fxline(x0, y0, x1, y1, c) end
  function d.t(x, y, dv) g.tint(x, y, dv) end
  function d.tl(x0, y0, x1, y1, dv)
    local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
    for i = 0, n do g.tint(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, dv) end
  end
  -- Disegno a caratteri sopra la sagoma: rows, mappa carattere → colore.
  function d.G(x, y, rows, map, free)
    if free then g.part() end
    for j, s in ipairs(rows) do for i = 1, #s do
      local c = map[s:sub(i, i)]
      if c then g.px(x + i - 1, y + j - 1, c, not free) end
    end end
  end
  -- Scintilla: 1 = puntino a croce, 2 = stella a quattro punte.
  function d.s(x, y, n, c)
    c = c or "#ffe9a0"
    for i = 1, n or 1 do for _, q in ipairs { { i, 0 }, { -i, 0 }, { 0, i }, { 0, -i } } do g.fxp(x + q[1], y + q[2], c) end end
    g.fxp(x, y, "#fffff4")
  end
  -- Goccia (punta in alto, x centro, y punta).
  function d.D(x, y, n, r)
    d.T(x, y, y + n * 2.4, { 0, 0.5, 0.35, n * 0.55, 0.7, n, 0.9, n * 0.8, 1, n * 0.4 }, r)
    d.p(x - n * 0.45, y + n * 1.35, "#ffffff")
  end
  -- Fiamma: base al centro (x, y), larga w, alta h; r = rampa esterna.
  function d.F(x, y, w, h, r)
    local out = rr(r or "fire")
    g.part()
    for j = 0, math.floor(h) do
      local t = j / h
      local hw = w * math.min(1, math.sin(math.min(1, (t + 0.12) * 1.05) * math.pi) ^ 0.8 * (1.15 - t * 0.55))
      if t > 0.95 then hw = 0.5 end
      local cx = x + math.sin(t * 4.2) * w * 0.22
      for i = math.floor(cx - hw), math.ceil(cx + hw) do
        local q = math.abs(i + 0.5 - cx) / math.max(0.5, hw)
        if q < 1 then g.set(i, y - j, out, 1.08 - q * 0.45 - t * 0.6) end
      end
    end
  end
  -- Saetta lungo i punti dati: orlo r e anima chiara.
  function d.Z(p, c, th)
    c = c or "#ffcf5c"
    g.part()
    for i = 1, #p - 3, 2 do
      for k = 0, (th or 2) - 1 do g.line(p[i] + k, p[i + 1], p[i + 2] + k, p[i + 3], c) end
    end
    for i = 1, #p - 3, 2 do g.line(p[i], p[i + 1], p[i + 2], p[i + 3], "#fffbe0") end
  end
  -- Nota: testa in (x, y), gambo alto h; flag 1 = croma.
  function d.N(x, y, r, h, flag, s)
    h, s = h or 9, s or 2.6
    d.C(x + s - 0.6, y - h, x + s - 0.6, y, 0.95, r)
    if flag then d.S({ x + s, y - h + 0.5, x + s + 2.2, y - h + 2.6, x + s + 3, y - h + 5.4 }, 1.1, r, 0.7) end
    g.limb { x0 = x - 0.7, y0 = y + 0.35, x1 = x + 0.7, y1 = y - 0.35, r0 = s * 0.8, r1 = s * 0.8, ramp = rr(r), k = 0.06 }
  end
  -- Vetro: velo chiaro trasparente con riflesso (sopra a ciò che contiene).
  function d.V(x, y, h) d.l(x, y, x, y + h, "#ffffff") d.t(x + 1, y, 0.2) end
  -- Anello dell'onda sonora, a pixel sciolti.
  function d.O(cx, cy, r0, r1, a0, a1, c)
    for a = a0, a1, 6 do g.fxp(cx + math.cos(math.rad(a)) * r0, cy + math.sin(math.rad(a)) * r1, c or "#86cfcf") end
  end
  fn(d)
  return g.image()
end

return M
