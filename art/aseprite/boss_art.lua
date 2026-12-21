-- Arte dei boss a 48×48, disegnata in Aseprite (la carica bosses.lua con dofile).
-- Riprende le silhouette di src/game/bossArt.ts (organo con la faccia, fonte con lo spirito, campana, orologio…)
-- ma con l'ombreggiatura: sfere e cilindri illuminati dall'alto a sinistra, rampe di colore che virano al caldo
-- nelle luci e al freddo nelle ombre, smussi, riflessi negli occhi e più dettagli per ogni boss.
-- draw(id, pose, phase, f) → Image 50×50 (48 + contorno #080a14); pose: idle | windup | act; phase 1..3; f 0..7.

local S = 48
local OUTLINE = Color { r = 8, g = 10, b = 20, a = 255 }

-- ─── Colori ─────────────────────────────────────────────────────────────

local function hex(s)
  local n = tonumber(s:sub(2, 7), 16)
  local a = #s >= 9 and tonumber(s:sub(8, 9), 16) or 255
  return Color { r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255, a = a }
end

local function mix(a, b, k)
  return Color { r = a.red + (b.red - a.red) * k, g = a.green + (b.green - a.green) * k,
    b = a.blue + (b.blue - a.blue) * k, a = a.alpha }
end

local DEEP, WARM = hex("#1a1030"), hex("#fff4d0")
-- Tono k della rampa di un colore: k < 0 ombre (verso il viola profondo), k > 0 luci (verso il crema caldo).
local function tone(col, k)
  local c = type(col) == "string" and hex(col) or col
  if k < 0 then return mix(c, DEEP, math.min(0.85, -k * 0.27)) end
  if k > 0 then return mix(c, WARM, math.min(0.9, k * 0.3)) end
  return c
end

-- ─── Tela ───────────────────────────────────────────────────────────────

local function canvas()
  local g = {}
  function g.px(x, y, col)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    if x >= 0 and y >= 0 and x < S and y < S then g[y * S + x] = type(col) == "string" and hex(col) or col end
  end
  function g.rect(x, y, w, h, col)
    for yy = math.floor(y + 0.5), math.floor(y + h + 0.5) - 1 do
      for xx = math.floor(x + 0.5), math.floor(x + w + 0.5) - 1 do g.px(xx, yy, col) end
    end
  end
  function g.line(x0, y0, x1, y1, col)
    local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
    for i = 0, n do g.px(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, col) end
  end
  -- Disco pieno (senza ombra).
  function g.disc(cx, cy, r, col)
    for y = -r, r do for x = -r, r do
      if x * x + y * y <= r * r + r * 0.6 then g.px(cx + x, cy + y, col) end
    end end
  end
  function g.ring(cx, cy, r, col)
    local n = math.floor(r * 7) + 8
    for i = 0, n - 1 do
      local a = i / n * 2 * math.pi
      g.px(cx + math.cos(a) * r, cy + math.sin(a) * r, col)
    end
  end
  -- Sfera illuminata dall'alto a sinistra (ry per l'ellisse).
  function g.sphere(cx, cy, r, col, ry)
    ry = ry or r
    for y = -ry, ry do for x = -r, r do
      local nx, ny = x / (r + 0.5), y / (ry + 0.5)
      local d = nx * nx + ny * ny
      if d <= 1 then
        local nz = math.sqrt(1 - d)
        local l = -0.5 * nx - 0.6 * ny + 0.62 * nz
        local k = (l > 0.9 and 2) or (l > 0.6 and 1) or (l > 0.22 and 0) or (l > -0.15 and -1) or -2
        g.px(cx + x, cy + y, tone(col, k))
      end
    end end
  end
  -- Cilindro verticale: luce a sinistra, ombra a destra.
  function g.cylV(x, y, w, h, col)
    for i = 0, w - 1 do
      local t = (w == 1) and 0.5 or i / (w - 1)
      local k = (t < 0.12 and 1) or (t < 0.3 and (w > 5 and 1 or 0)) or (t < 0.7 and 0) or (t < 0.9 and -1) or -2
      if w > 5 and i == 1 then k = 2 end
      g.rect(x + i, y, 1, h, tone(col, k))
    end
  end
  -- Cilindro orizzontale: luce in alto, ombra in basso.
  function g.cylH(x, y, w, h, col)
    for i = 0, h - 1 do
      local t = (h == 1) and 0.5 or i / (h - 1)
      local k = (t < 0.2 and 1) or (t < 0.65 and 0) or (t < 0.9 and -1) or -2
      g.rect(x, y + i, w, 1, tone(col, k))
    end
  end
  -- Blocco smussato: bordo alto/sinistro chiaro, basso/destro scuro.
  function g.box(x, y, w, h, col)
    g.rect(x, y, w, h, col)
    g.rect(x, y, w, 1, tone(col, 1)); g.rect(x, y, 1, h, tone(col, 1))
    g.rect(x, y + h - 1, w, 1, tone(col, -1)); g.rect(x + w - 1, y, 1, h, tone(col, -1))
  end
  -- Occhio a due toni con il riflesso (w×h), pupilla spostata di dx.
  function g.eye(x, y, w, h, pupil, white, dx)
    g.rect(x, y, w, h, white or "#f4f0ff")
    local px = x + math.floor((w - 1) / 2) + (dx or 0)
    local top = y + (h > 2 and 1 or 0)
    g.rect(px, top, math.max(1, w - 2), h - (h > 2 and 1 or 0), pupil)
    g.px(px, top, "#ffffff")
  end
  return g
end

-- ─── I boss ─────────────────────────────────────────────────────────────

local D = {}

-- Organaro Annegato: è rimasto all'organo mentre l'acqua saliva. Pallido e fradicio, capelli e alghe sul viso,
-- le mani sulla tastiera a tenere ancora l'ultima nota; le canne dietro, l'acqua fino alla consolle.
-- In carica alza le mani, nel colpo le schianta sui tasti e le canne si accendono. In seconda fase l'acqua sale.
D.organaro = function(g, pose, phase, f)
  local skin, hair, coat, algae = "#cfe8e0", "#16222a", "#26344a", "#4aa86a"
  local pipe = phase >= 3 and "#5a8aa8" or "#7a6a42"
  -- Le canne dietro, con la patina verde.
  local hs = { 30, 27, 24, 21, 0, 0, 21, 24, 27, 30 }
  for i, h in ipairs(hs) do
    local x = (i <= 5) and (1 + (i - 1) * 4) or (31 + (i - 6) * 4)
    if h > 0 then
    local col = (pose == "act" and (i + f) % 2 == 0) and "#fff0b0" or pipe
    g.cylV(x, 32 - h, 4, h, col)
    g.rect(x, 32 - h, 4, 1, tone(col, -2))
    g.rect(x + 1, 32 - h + 3, 2, 1, "#1a1408")
    if i % 2 == 0 then g.rect(x, 32 - h + 6 + i % 3, 1, 3, "#5a8a6a") end   -- patina
    end
  end
  -- Busto e testa dell'organista.
  g.cylV(14, 18, 20, 14, coat)
  g.rect(22, 18, 4, 6, "#d8e8e0"); g.px(23, 24, coat)                          -- colletto e cravattino
  g.sphere(24, 12, 7, skin, 7)
  local bow = pose == "idle" and 1 or 0                                          -- in attesa china il capo
  g.cylH(17, 4 + bow, 14, 5, hair)
  g.cylV(16, 7 + bow, 3, 13, hair); g.cylV(29, 7 + bow, 3, 13, hair)
  for _, x in ipairs({ 17, 21, 27, 30 }) do g.rect(x, 8 + bow, 1, 4 + (x % 3), hair) end   -- ciocche bagnate sul viso
  g.line(18, 6 + bow, 16, 20, algae); g.line(30, 6 + bow, 32, 18, algae); g.px(25, 5 + bow, algae)
  local eye = (phase >= 2 or pose ~= "idle") and "#bff4ff" or "#5a8a9a"
  g.rect(20, 12 + bow, 3, 2, "#0e1a20"); g.rect(26, 12 + bow, 3, 2, "#0e1a20")
  g.px(21, 12 + bow, eye); g.px(27, 12 + bow, eye)
  g.rect(22, 17 + bow, 4, pose == "act" and 2 or 1, "#0e1a20")
  -- Braccia e mani.
  local hl, hr
  if pose == "windup" then hl, hr = { 10, 8 }, { 38, 8 }
  elseif pose == "act" then hl, hr = { 15, 31 }, { 33, 31 }
  else hl, hr = { 17, 30 }, { 31, 30 } end
  for _, s in ipairs({ { 16, 20, hl }, { 32, 20, hr } }) do
    for k = 0, 2 do g.line(s[1] + k - 1, s[2], s[3][1] + k - 1, s[3][2] - 1, k == 0 and tone(coat, 1) or coat) end
    g.sphere(s[3][1], s[3][2], 3, skin)
  end
  -- Consolle e tastiera.
  g.box(3, 32, 42, 3, "#4a2c18")
  for x = 5, 42, 2 do g.rect(x, 33, 1, 2, "#efe4c8") end
  local down = pose == "act" and 3 or ((pose == "idle") and 1 or 0)
  for k = 0, down - 1 do g.rect(17 + k * 7, 33, 2, 2, "#6a6a5a") end
  g.box(5, 35, 38, 7, "#3a2214")
  g.rect(9, 37, 30, 1, "#6a4a28")
  -- L'acqua, più alta in seconda fase, con le increspature e le bolle della nota tenuta.
  local wl = phase >= 2 and 38 or 41
  g.rect(0, wl, 48, 48 - wl, "#1e4a66")
  for i = 0, 5 do g.rect((i * 9 + f * 2) % 46, wl, 3, 1, "#6ac0e0") end
  g.rect(0, wl + 1, 48, 1, "#2a6080")
  for i = 0, 2 do g.px(13 + i * 11, wl - 2 - ((f + i * 3) % 5) * 2, "#bff4ff") end
  if pose == "act" then for i = 0, 4 do g.px(4 + i * 10, wl - 2 - (f + i) % 3, "#bff4ff") end end
end

-- Acquasantiera: fonte di pietra su un piede, lo spirito d'acqua che si alza dalla vasca.
D.acquasantiera = function(g, pose, phase, f)
  local stone = phase >= 2 and "#6a7088" or "#7a7a8a"
  g.cylV(19, 36, 10, 8, stone)
  g.box(13, 43, 22, 4, tone(stone, -1))
  for y = 0, 9 do
    local half = 17 - math.floor(y * 0.6)
    g.cylV(24 - half, 26 + y, half * 2, 1, stone)
  end
  g.cylH(6, 26, 36, 2, tone(stone, 1))
  local water = phase >= 2 and "#2a9ad8" or "#3a7aa0"
  g.rect(8, 27, 32, 2, water)
  for i = 0, 2 do g.rect(10 + ((i * 9 + f * 2) % 26), 27, 2, 1, "#bff4ff") end
  if phase >= 2 then g.line(10, 30, 14, 34, tone(stone, -2)); g.line(36, 29, 33, 33, tone(stone, -2)) end
  -- Lo spirito.
  local rise = (pose == "windup" and 8) or (pose == "act" and 12) or (4 + f % 2)
  local body = phase >= 3 and "#9fe8ff" or "#5ab0e0"
  g.cylV(18, 20 - rise, 12, rise + 8, body)
  g.sphere(24, 18 - rise, 7, body)
  g.sphere(23, 16 - rise, 3, tone(body, 2))
  g.rect(20, 18 - rise, 2, 2, "#082030"); g.rect(26, 18 - rise, 2, 2, "#082030")
  g.px(20, 18 - rise, "#e8ffff"); g.px(26, 18 - rise, "#e8ffff")
  if pose == "act" then g.rect(22, 22 - rise, 4, 2, "#082030") end
  local arm = pose == "act" and 11 or 6
  g.cylH(18 - arm, 23 - rise, arm, 3, body); g.cylH(30, 23 - rise, arm, 3, body)
  g.sphere(18 - arm, 24 - rise, 2, tone(body, 1)); g.sphere(30 + arm, 24 - rise, 2, tone(body, 1))
  if pose == "act" then
    for i = 0, 4 do g.sphere(6 + i * 9, 20 - ((f + i) % 3) * 3, 1, "#bff4ff") end
  end
end

-- Corale Affogato: tre teste incappucciate su una sola veste fradicia, alghe sui cappucci, l'acqua che gocciola
-- e sale fino all'orlo, lo spartito zuppo con l'inchiostro che cola; dalle bocche che cantano escono bolle.
D.corale = function(g, pose, phase, f)
  local robe, hood, algae, wet = "#2e3a5a", "#3e4e76", "#3e8a5a", "#7fd6c0"
  g.cylV(7, 22, 34, 25, robe)
  g.cylV(4, 33, 40, 14, robe)
  for x = 10, 38, 7 do g.line(x, 30, x - 1, 46, tone(robe, -1)) end
  g.rect(4, 39, 40, 8, tone(robe, -1))                                         -- orlo zuppo
  for i, h in ipairs({ { 12, 18 }, { 24, 13 }, { 36, 18 } }) do
    local cx, cy = h[1], h[2]
    g.sphere(cx, cy, 8, hood)
    g.disc(cx, cy + 1, 5, "#0a0e18")
    g.line(cx - 6, cy - 5, cx - 7, cy + 4, algae); g.px(cx + 3, cy - 7, algae); g.px(cx + 4, cy - 7, algae)
    local eye = phase >= 3 and "#ff5a7a" or wet
    g.px(cx - 2, cy, eye); g.px(cx + 2, cy, eye)
    g.px(cx - 2, cy - 1, tone(eye, 2)); g.px(cx + 2, cy - 1, tone(eye, 2))
    local open = pose == "act" or (pose == "idle" and (f + i) % 2 == 0)
    g.rect(cx - 1, cy + 3, 2, open and 3 or 1, "#000000")
    if open then g.sphere(cx + 1, cy - 10 - ((f + i) % 3) * 2, 1, "#bff4ff") end  -- la bolla del canto
    g.px(cx - 5, cy + 8 + (f + i) % 3, "#8ad8f0")                               -- goccia dal cappuccio
    if phase >= 2 then g.ring(cx, cy, 8, wet) end
  end
  -- Lo spartito zuppo: le note colano.
  g.box(13, 30, 22, 9, "#d8dcc8")
  g.rect(23, 30, 2, 9, "#a8b0a0")
  for r = 0, 2 do g.rect(15, 32 + r * 2, 7, 1, "#6a7a9a"); g.rect(26, 32 + r * 2, 7, 1, "#6a7a9a") end
  for i = 0, 3 do
    local x = 16 + i * 5 + (i > 1 and 2 or 0)
    g.rect(x, 31 + (i + f) % 3 * 2, 2, 2, "#1a1030")
    g.rect(x, 34 + (i + f) % 3, 1, 3, "#3a3a6a")
  end
  -- L'acqua ai piedi.
  local wl = phase >= 2 and 41 or 43
  g.rect(0, wl, 48, 48 - wl, "#1e4a66")
  for i = 0, 5 do g.rect((i * 8 + f * 2) % 46, wl, 3, 1, "#6ac0e0") end
end


-- Fanfara: la banda del paese che marcia ancora e ha dimenticato dove andava. Il tamburo maggiore con lo shakò
-- e il pennacchio, la giubba rossa con gli alamari, il bastone; occhi vuoti, il passo che non si ferma.
-- In carica alza il bastone, nel colpo lo abbassa gridando il tempo. A piena banda il pennacchio prende fuoco.
D.fanfara = function(g, pose, phase, f)
  local red, gold, skin, white = "#b02a2a", "#e8c050", "#e8c0a0", "#e8e8f0"
  local step = (pose == "idle") and (f % 4 < 2 and 1 or -1) or 0
  -- Gambe in marcia: una si alza a turno.
  local lUp, rUp = step > 0 and 3 or 0, step < 0 and 3 or 0
  g.cylV(18, 33, 5, 11 - lUp, white); g.box(17, 44 - lUp, 7, 3, "#1a1a24")
  g.cylV(26, 33, 5, 11 - rUp, white); g.box(25, 44 - rUp, 7, 3, "#1a1a24")
  g.rect(20, 33, 1, 11 - lUp, red); g.rect(28, 33, 1, 11 - rUp, red)            -- bande sui pantaloni
  -- Giubba con alamari, bandoliera e cintura.
  g.cylV(15, 19, 18, 15, red)
  for y = 21, 29, 2 do g.rect(20, y, 8, 1, gold); g.px(19, y, tone(gold, -1)); g.px(28, y, tone(gold, -1)) end
  g.line(16, 19, 31, 32, white); g.line(17, 19, 32, 32, tone(white, -1))
  g.rect(15, 31, 18, 2, "#1a1a24"); g.rect(23, 31, 2, 2, gold)
  if phase >= 2 then for i = 0, 2 do g.px(17 + i * 6, 24 + i * 2, "#ffcf5c") end end  -- medaglie
  g.box(11, 18, 6, 3, gold); g.box(31, 18, 6, 3, gold)                          -- spalline
  for x = 11, 16, 2 do g.px(x, 21, gold) end
  for x = 31, 36, 2 do g.px(x, 21, gold) end
  -- Braccio sinistro che dondola a tempo.
  local sw = step * 2
  g.cylV(11, 21, 4, 9, red); g.sphere(13 + sw, 31, 2, "#f0f0f0")
  -- Testa, baffi, occhi vuoti.
  g.sphere(24, 14, 5, skin)
  g.rect(21, 13, 2, 1, "#ffffff"); g.rect(26, 13, 2, 1, "#ffffff")
  g.rect(20, 16, 9, 1, "#3a2a1a"); g.px(19, 17, "#3a2a1a"); g.px(29, 17, "#3a2a1a")
  if pose == "act" then g.rect(23, 17, 3, 2, "#2a0808") end
  g.rect(20, 19, 9, 1, gold)                                                   -- colletto alto
  -- Shakò con la placca e il sottogola.
  g.cylV(19, 3, 11, 9, "#1a1a2e")
  g.rect(18, 11, 13, 1, "#0e0e18"); g.rect(19, 3, 11, 1, gold)
  g.sphere(24, 7, 2, gold)
  g.line(19, 12, 21, 18, gold); g.line(29, 12, 27, 18, gold)
  -- Pennacchio.
  local flame = phase >= 2
  local pl = flame and "#ff8a3d" or "#e83a3a"
  local fl = (pose == "act") and 2 or 0
  g.sphere(24 + fl, 1, 2, pl); g.sphere(23 + fl, -1, 1, flame and "#ffe08a" or "#ff8080")
  if flame then g.px(24 + fl, -3 + f % 2, "#ffe08a") end
  -- Il bastone del tamburo maggiore (destra).
  local hx, hy, tx, ty
  if pose == "windup" then hx, hy, tx, ty = 36, 10, 38, -2
  elseif pose == "act" then hx, hy, tx, ty = 38, 26, 47, 38
  else hx, hy, tx, ty = 37, 30, 37 + (f % 2), 14 end
  g.cylV(33, 21, 4, 4, red)
  g.line(34, 22, hx, hy, red); g.line(35, 22, hx + 1, hy, red)
  g.sphere(hx, hy, 2, "#f0f0f0")
  g.line(hx - (tx - hx) * 0.3, hy - (ty - hy) * 0.3, tx, ty, "#c8c8d8")
  g.sphere(tx, ty, 2, gold)
  if pose == "act" then g.px(tx - 3, ty - 3, "#fff2c4"); g.px(tx + 1, ty - 4, "#fff2c4") end
end

-- Ventilabro: mantice a fisarmonica che si gonfia e si schiaccia; due bocchette come occhi.
D.ventilabro = function(g, pose, phase, f)
  local open = (pose == "windup" and 7) or (pose == "act" and -4) or ((f % 2) * 2)
  local top = 12 - open
  g.box(6, top, 36, 5, "#6a4220"); g.box(6, 41, 36, 5, "#6a4220")
  for _, x in ipairs({ 8, 39 }) do g.sphere(x, top + 2, 1, "#ffcf5c"); g.sphere(x, 43, 1, "#ffcf5c") end
  local span = 41 - top - 5
  local folds = 6
  for i = 0, folds - 1 do
    local y = top + 5 + math.floor(i * span / folds)
    local h = math.max(2, math.floor(span / folds))
    local col = (i % 2 == 1) and "#8a2a2a" or "#b03a3a"
    if phase >= 3 and i == 3 then col = "#5a2020" end
    g.cylH(8, y, 32, h, col)
    g.rect(8, y, 1, h, tone(col, 2))
  end
  if phase >= 2 then g.cylV(23, top, 2, 46 - top, "#efe4c8") end
  -- Bocchette.
  for _, x in ipairs({ 15, 29 }) do
    g.rect(x, top + 7, 4, 4, "#0a0a14")
    g.rect(x + 1, top + 8, 2, 2, pose == "windup" and "#ffffff" or "#9fe8ff")
    g.px(x + 1, top + 8, "#ffffff")
  end
  if pose == "act" then for i = 0, 2 do g.rect(2 + i * 17, 46, 8, 1, "#cfe8ff") end end
end

-- Ottonaio: il fabbro che forgiava le canne del Canneto. Spalle enormi, grembiule di cuoio, occhialoni da forgia
-- e baffoni; il martello sulla spalla, alzato in carica, schiantato a terra nel colpo. In seconda fase l'ottone fuso.
D.ottonaio = function(g, pose, phase, f)
  local skin, shirt, leather, iron = "#d89a70", "#4a3a48", "#8a5a2a", "#6a6a7a"
  local hot = phase >= 2
  -- Stivali.
  g.box(13, 41, 9, 6, "#3a2a20"); g.box(27, 41, 9, 6, "#3a2a20")
  g.rect(13, 41, 9, 1, "#5a4030"); g.rect(27, 41, 9, 1, "#5a4030")
  -- Busto largo (camicia) e grembiule.
  g.sphere(24, 29, 15, shirt, 12)
  for y = 23, 42 do
    local half = 8 + math.floor((y - 23) * 0.15)
    g.cylV(24 - half, y, half * 2, 1, leather)
  end
  g.rect(16, 23, 16, 1, tone(leather, 1))
  g.line(17, 23, 15, 18, "#5a3a1a"); g.line(31, 23, 33, 18, "#5a3a1a")         -- bretelle
  g.rect(15, 32, 18, 1, tone(leather, -1))                                      -- cintura del grembiule
  g.px(24, 32, "#e8c860")
  -- L'ingranaggio sbalzato sul grembiule: il suo marchio.
  g.ring(24, 37, 3, "#c9a24a"); g.disc(24, 37, 1, "#5a3a10")
  for a = 0, 5 do g.px(24 + math.cos(a * 1.047) * 4, 37 + math.sin(a * 1.047) * 4, "#e8c860") end
  if hot then
    g.rect(16, 42, 16, 1, "#ff8a3d")
    for i = 0, 2 do g.rect(17 + i * 6, 41 - (f + i) % 2, 1, 2, "#ffcf5c") end
  end
  -- Braccio sinistro, nudo e massiccio, pugno chiuso.
  g.cylV(6, 21, 6, 13, skin); g.rect(6, 21, 6, 3, shirt)
  g.sphere(9, 36, 3, skin)
  if hot then g.px(7, 27, "#ff8a3d"); g.px(10, 30, "#ff8a3d") end
  -- Testa: piccola sopra le spalle, calva, occhialoni e baffi.
  g.sphere(24, 12, 7, skin)
  g.rect(17, 8, 15, 2, "#3a2a20")
  local lens = (pose == "windup" or hot) and "#ffb040" or "#c9a24a"
  local goggles = hot and 12 or 8                                               -- in seconda fase li abbassa sugli occhi
  g.sphere(21, goggles, 2, lens); g.sphere(28, goggles, 2, lens)
  g.px(20, goggles - 1, "#fff2c4"); g.px(27, goggles - 1, "#fff2c4")
  if not hot then g.rect(20, 12, 2, 2, "#1a1020"); g.rect(27, 12, 2, 2, "#1a1020") end
  g.rect(19, 15, 11, 2, "#6a4020"); g.px(19, 17, "#6a4020"); g.px(29, 17, "#6a4020")
  g.rect(22, 17, 5, 1, pose == "act" and "#2a1010" or tone(skin, -1))
  -- Martello (destra): sulla spalla, poi alzato, poi a terra.
  local head = "#7a7a8a"
  if pose == "windup" then
    g.cylV(36, 9, 6, 12, skin); g.sphere(39, 8, 3, skin)
    g.line(39, 8, 36, -2, "#5a3a1a"); g.line(40, 8, 37, -2, "#5a3a1a")
    g.box(30, 0, 13, 6, head); g.rect(35, 0, 3, 6, "#c9a24a")
  elseif pose == "act" then
    g.cylV(36, 21, 6, 12, skin); g.sphere(39, 34, 3, skin)
    g.cylH(39, 34, 6, 2, "#5a3a1a")
    g.box(42, 32, 6, 13, head); g.rect(42, 37, 6, 3, "#c9a24a")
    for i = 0, 3 do g.px(36 + i * 4, 46 - (f + i) % 3, "#ffcf5c") end
  else
    g.cylV(36, 21, 6, 12, skin); g.sphere(39, 33, 3, skin)
    g.line(39, 33, 41, 12, "#5a3a1a"); g.line(40, 33, 42, 12, "#5a3a1a")
    g.box(36, 5, 12, 7, head); g.rect(40, 5, 3, 7, "#c9a24a")
  end
  g.rect(36, 21, 6, 3, shirt)
  if hot and pose ~= "act" then
    -- Ottone fuso che cola dal martello.
    local hx, hy = (pose == "windup" and 36) or 42, (pose == "windup" and 6) or 12
    for i = 0, 1 do g.rect(hx + i * 3, hy + (f + i) % 3, 1, 2, "#ff8a3d") end
  end
end

-- Gran Bibliotecario: alto e curvo nella tonaca lilla, occhiali tondi che brillano, un tomo enorme sotto il braccio
-- e l'indice sulle labbra quando impone il silenzio. In seconda fase gli occhiali si accendono.
D.bibliotecario = function(g, pose, phase, f)
  local robe, stole, face = "#4a3a6a", "#b090e0", "#d8c8b0"
  -- Tonaca a campana.
  for y = 18, 46 do
    local half = 8 + math.floor((y - 18) * 0.42)
    g.cylV(24 - half, y, half * 2, 1, robe)
  end
  g.rect(12, 46, 24, 1, tone(robe, -2))
  g.cylV(20, 19, 2, 27, stole); g.cylV(27, 19, 2, 27, stole)                   -- stola
  for y = 22, 42, 5 do g.px(24, y, "#e8dcc0") end                               -- bottoni
  g.cylH(18, 17, 13, 2, "#efe4c8")                                              -- colletto
  -- Testa lunga e un po' in avanti, zucchetto, occhiali tondi.
  g.sphere(24, 11, 6, face, 7)
  g.sphere(24, 4, 6, "#2a2040", 2)
  g.px(18, 9, "#a8a8b8"); g.px(30, 9, "#a8a8b8"); g.px(18, 10, "#a8a8b8"); g.px(30, 10, "#a8a8b8")   -- tempie grigie
  local lit = phase >= 2 or pose == "windup"
  for _, cx in ipairs({ 21, 27 }) do
    g.ring(cx, 11, 2.5, "#c9a24a")
    g.rect(cx - 1, 10, 3, 3, lit and stole or "#e8f0ff")
    g.px(cx, 11, lit and "#ffffff" or "#2a2040")
    g.px(cx - 1, 10, "#ffffff")
  end
  g.px(24, 11, "#c9a24a")
  g.line(24, 12, 24, 14, tone(face, -1))
  g.rect(22, 16, 5, 1, tone(face, -2))
  -- Il tomo sotto il braccio sinistro.
  if pose == "act" then
    g.box(1, 20, 9, 12, "#efe4c8"); g.box(10, 20, 9, 12, "#efe4c8"); g.rect(9, 20, 2, 12, "#7a2a3a")
    for r = 0, 3 do g.rect(3, 23 + r * 2, 5, 1, "#8a8aa0"); g.rect(12, 23 + r * 2, 5, 1, "#8a8aa0") end
    for i = 0, 2 do g.box(3 + i * 6, 14 - ((f + i) % 3) * 4, 4, 3, "#f8f0e0") end
  else
    g.box(5, 22, 12, 17, "#7a2a3a")
    g.rect(14, 23, 2, 15, "#efe4c8")                                           -- taglio delle pagine
    g.rect(6, 22, 2, 17, tone("#7a2a3a", -1))
    g.rect(9, 28, 4, 4, "#c9a24a"); g.px(10, 29, "#fff0b0")                    -- fermaglio
  end
  g.cylV(12, 20, 5, 9, robe); g.sphere(14, 29, 2, face)
  -- Mano destra: in carica l'indice sulle labbra, altrimenti appoggiata sulla tonaca.
  if pose == "windup" then
    g.cylV(29, 15, 5, 8, robe); g.sphere(28, 16, 2, face); g.rect(24, 13, 1, 5, face)
  else
    g.cylV(30, 20, 5, 10, robe); g.sphere(31, 31, 2, face)
  end
  if phase >= 2 then for i = 0, 3 do g.px(6 + ((i * 11 + f * 3) % 36), 2 + (i * 7) % 10, stole) end end
end

-- Palinsesto: una grande pergamena sospesa, con un volto mezzo raschiato e righe di scrittura.
D.palinsesto = function(g, pose, phase, f)
  local bob = f % 2
  g.box(6, 6 + bob, 36, 36, "#e8dcc0")
  g.cylH(4, 3 + bob, 40, 5, "#c8b890"); g.cylH(4, 40 + bob, 40, 5, "#c8b890")
  for _, x in ipairs({ 2, 45 }) do g.sphere(x, 5 + bob, 2, "#8a6a40"); g.sphere(x, 42 + bob, 2, "#8a6a40") end
  for i = 0, 7 do
    local col = (phase >= 2 and i % 3 == 0) and "#c8b890" or "#6a5a4a"
    g.rect(10, 11 + bob + i * 4, (i % 2 == 1) and 22 or 28, 1, col)
  end
  -- Il volto, scritto a inchiostro.
  g.rect(14, 16 + bob, 6, 3, "#1a1a2e"); g.rect(28, 16 + bob, 6, 3, "#1a1a2e")
  g.px(15, 16 + bob, "#6a6a8a"); g.px(29, 16 + bob, "#6a6a8a")
  g.rect(17, 28 + bob, 14, 2, "#1a1a2e")
  -- Metà raschiata.
  local scraped = mix(hex("#e8dcc0"), hex("#f8f0e0"), 0.5)
  for y = 14, 32 do for x = 24, 36 do if (x + y) % 3 ~= 0 then g.px(x, y + bob, scraped) end end end
  if pose ~= "idle" then g.line(9, 36 + bob, 39, 10 + bob, pose == "act" and "#a02020" or "#6a5a4a") end
  if pose == "act" then g.line(10, 36 + bob, 40, 10 + bob, "#e04040") end
end

-- Indice: una mano gigante che esce da un polsino di pizzo e indica.
D.indice = function(g, pose, phase, f)
  local skin = "#d8b898"
  g.cylV(3, 25, 13, 15, "#e8dcc0")
  for y = 25, 39, 2 do g.px(15, y, "#ffffff") end
  g.sphere(8, 30, 1, "#c9a24a"); g.sphere(8, 35, 1, "#c9a24a")
  g.box(15, 23, 16, 16, skin)
  for i = 0, 2 do g.sphere(18 + i * 5, 39, 2, tone(skin, -1)) end
  local point = (pose == "windup" and 2) or (pose == "act" and 7) or 0
  g.cylH(29, 24, 10 + point, 5, skin)
  g.rect(36 + point, 25, 3, 3, "#f4dcc0")
  g.px(37 + point, 25, "#ffffff")
  g.cylV(27, 16, 5, 8, skin)
  g.line(18, 28, 26, 28, tone(skin, -1)); g.line(18, 33, 26, 33, tone(skin, -1))
  if pose == "act" then g.sphere(44, 26, 2, "#ffcf5c"); g.px(46, 23, "#fff2c4"); g.px(46, 29, "#fff2c4") end
  if phase >= 2 then g.line(19, 27, 20, 35, "#8a2a2a"); g.line(23, 26, 24, 36, "#8a2a2a") end
end

-- Campanone: la grande campana con la faccia severa e il batacchio come lingua.
D.campanone = function(g, pose, phase, f)
  local tilt = pose == "windup" and ((f % 2 == 1) and 2 or -2) or 0
  local gold = "#c9a24a"
  g.box(21, 2, 6, 5, "#8a6a2a")
  for y = 0, 30 do
    local half = 7 + math.floor(y * 0.55) + (y > 25 and 2 or 0)
    local dx = math.floor(tilt * (31 - y) / 31 + 0.5)
    g.cylV(24 - half + dx, 7 + y, half * 2, 1, (y % 7 == 0) and "#e8c860" or gold)
  end
  g.cylH(5, 36, 38, 3, "#8a6a2a")
  -- Faccia.
  g.rect(16, 19, 4, 2, "#3a2a08"); g.rect(28, 19, 4, 2, "#3a2a08")
  local glint = pose == "windup" and "#ffe08a" or "#8a6a2a"
  g.px(17, 19, glint); g.px(29, 19, glint)
  g.line(15, 17, 20, 18, "#3a2a08"); g.line(33, 17, 28, 18, "#3a2a08")
  g.rect(18, 26, 12, 1, "#3a2a08")
  for x = 10, 38, 4 do g.px(x, 33, "#fff0b0") end
  local cl = pose == "act" and ((f % 2 == 1) and 5 or -5) or 0
  g.sphere(24 + cl, 42, 4, "#5a4a2a")
  if phase >= 2 then
    g.line(31, 11, 32, 21, "#2a1a08"); g.line(32, 21, 30, 23, "#2a1a08"); g.line(14, 28, 15, 34, "#2a1a08")
  end
end

-- Orologio Rovescio: un orologio da torre appeso a testa in giù. Il pendolo sta sopra e oscilla verso il cielo,
-- il XII è in basso e le lancette girano all'indietro; il fregio della cima pende sotto.
-- A mezzanotte (seconda fase) il quadrante si fa notte e le lancette si fermano sul XII.
D.orologio = function(g, pose, phase, f)
  local wood, brass = "#6a4220", "#c9a24a"
  local cx, cy = 24, 26
  local night = phase >= 2
  -- Il pendolo rovesciato, sopra.
  local sw = ({ -8, -5, 0, 5, 8, 5, 0, -5 })[((f * 2 + (pose == "act" and 1 or 0)) % 8) + 1]
  g.line(cx, cy - 12, cx + sw, 3, "#8a6a2a")
  g.sphere(cx + sw, 3, 3, brass)
  -- La cassa e il quadrante.
  g.box(cx - 17, cy - 12, 35, 24, wood)                                          -- la cassa della torre
  g.sphere(cx, cy, 16, wood)
  g.ring(cx, cy, 15, brass)
  g.sphere(cx, cy, 14, night and "#1e2a4a" or "#f4ecd8")
  local ink = night and "#bff4ff" or "#2a2a3a"
  for i = 0, 11 do
    local a = i / 12 * 2 * math.pi + math.pi / 2                                -- il XII è in basso
    local long = i % 3 == 0
    g.line(cx + math.cos(a) * (long and 9 or 11), cy + math.sin(a) * (long and 9 or 11),
      cx + math.cos(a) * 12, cy + math.sin(a) * 12, i == 0 and "#c02a2a" or ink)
  end
  g.rect(cx - 1, cy + 9, 3, 2, "#c02a2a")
  -- Lancette all'indietro (a mezzanotte ferme in basso, sul XII).
  local ha, ma
  if night and pose == "idle" then ha, ma = math.pi / 2, math.pi / 2
  else
    ha = math.pi / 2 - f * 0.8 - (pose == "act" and 1.2 or 0)
    ma = math.pi / 2 - f * 2.2 - (pose == "windup" and 2 or 0)
  end
  local hand = night and "#e8f4ff" or "#1a1a2e"
  g.line(cx, cy, cx + math.cos(ha) * 7, cy + math.sin(ha) * 7, hand)
  g.line(cx, cy, cx + math.cos(ma) * 11, cy + math.sin(ma) * 11, pose == "act" and "#ff5a7a" or hand)
  g.sphere(cx, cy, 2, brass)
  -- Il fregio della cima, che pende sotto.
  for k = 0, 8 do g.cylV(cx - 17 + k * 2, cy + 12 + k, 35 - k * 4, 1, tone(wood, -1)) end  -- frontone capovolto
  g.rect(cx - 17, cy + 12, 35, 1, brass)
  g.sphere(cx, cy + 21, 1, brass)
  if phase >= 2 then g.line(14, 15, 20, 21, "#6a5a4a"); g.line(30, 30, 35, 35, "#6a5a4a") end
  if phase >= 3 then g.line(14, 32, 18, 37, "#6a5a4a") end
end

-- Scampanio: un'impalcatura di legno con cinque campane che oscillano a turno.
D.scampanio = function(g, pose, phase, f)
  local wood = "#6a4220"
  g.cylH(2, 6, 44, 4, wood)
  g.cylV(4, 10, 3, 37, "#5a3a1a"); g.cylV(41, 10, 3, 37, "#5a3a1a")
  g.cylH(4, 26, 40, 3, "#5a3a1a")
  g.line(7, 10, 13, 16, "#4a2a10"); g.line(40, 10, 34, 16, "#4a2a10")
  for i, b in ipairs({ { 12, 10, 6 }, { 24, 10, 7 }, { 36, 10, 6 }, { 17, 29, 5 }, { 31, 29, 5 } }) do
    local cx, y, s = b[1], b[2], b[3]
    local swv
    if pose == "idle" then swv = ((f + i) % 2 == 1) and 1 or -1
    elseif pose == "windup" then swv = (i % 2 == 1) and 2 or -2
    else swv = (f % 2 == 1) and 3 or -3 end
    g.line(cx, y, cx + swv, y + 3, "#c8a870")
    for k = 0, s + 2 do
      local half = math.floor((k + 3) / 2)
      g.cylV(cx + swv - half, y + 3 + k, half * 2, 1, (k % 3 == 0) and "#e8c860" or "#c9a24a")
    end
    g.sphere(cx + swv, y + s + 6, 1, "#5a4a2a")
  end
  if phase >= 2 then g.line(20, 7, 26, 9, "#2a1a08") end
  if phase >= 3 then g.line(42, 30, 43, 38, "#2a1a08") end
end

-- Silenzio: una nota tenuta troppo a lungo. Una semibreve enorme e vuota, il buco pieno di notte con due occhi
-- dentro, la corona (il segno del "tieni") sopra come un sopracciglio e la coda della nota che si sfilaccia sotto.
D.silenzio = function(g, pose, phase, f)
  local bone, void, mark = "#e8e8ff", "#0a0a18", (phase >= 3 and "#ff5a7a" or "#b090ff")
  local cx, cy, bob = 24, 25, (f % 4 < 2) and 0 or 1
  cy = cy + bob
  -- La legatura sotto: l'arco che tiene la nota, che si sfalda alle punte.
  for i = 0, 30 do
    local t = i / 30
    local x, y = cx - 17 + t * 34, cy + 13 + math.sin(t * math.pi) * 4
    if (t > 0.12 and t < 0.88) or (i + f) % 2 == 0 then
      g.px(x, y, "#c8c8f0"); g.px(x, y + 1, "#7a7ab0")
    end
  end
  -- La semibreve: anello ovale con il foro inclinato.
  local rx, ry = (pose == "act") and 19 or 17, (pose == "act") and 11 or 12
  local ca, sa = math.cos(-0.75), math.sin(-0.75)
  for y = -ry, ry do for x = -rx, rx do
    local o = (x / (rx + 0.5)) ^ 2 + (y / (ry + 0.5)) ^ 2
    if o <= 1 then
      local u, v = x * ca - y * sa, x * sa + y * ca
      local hole = (u / 10.5) ^ 2 + (v / 5.5) ^ 2
      if hole <= 1 then
        g.px(cx + x, cy + y, void)
      else
        local l = -0.6 * x / rx - 0.7 * y / ry
        local k = (l > 0.55 and 1) or (l > -0.2 and 0) or (l > -0.7 and -1) or -2
        g.px(cx + x, cy + y, tone(bone, k))
      end
    end
  end end
  -- Il vuoto dentro: stelle e due occhi.
  for i = 0, 5 do
    local a = i * 1.3 + f * 0.25
    g.px(cx + math.cos(a) * 6, cy + math.sin(a) * 3, (i % 2 == 0) and "#6a6aa0" or "#3a3a68")
  end
  local wide = pose ~= "idle"
  local eye = wide and "#ffffff" or "#d8d8ff"
  g.rect(cx - 5, cy + 1, 3, wide and 3 or 2, eye); g.rect(cx + 2, cy - 2, 3, wide and 3 or 2, eye)
  g.px(cx - 4, cy + 1, mark); g.px(cx + 3, cy - 2, mark)
  -- Crepe nelle fasi avanzate.
  if phase >= 2 then g.line(cx + 10, cy - 10, cx + 13, cy - 4, "#5a5a88"); g.line(cx + 13, cy - 4, cx + 11, cy, "#5a5a88") end
  if phase >= 3 then g.line(cx - 14, cy + 3, cx - 9, cy + 9, "#5a5a88"); g.line(cx - 6, cy - 11, cx - 4, cy - 7, "#5a5a88") end
  -- La corona sopra: arco e punto.
  local top = cy - ry - 7
  for i = 0, 24 do
    local a = math.pi + i / 24 * math.pi
    local x, y = cx + math.cos(a) * 12, top + 6 + math.sin(a) * 5
    g.px(x, y, mark); g.px(x, y + 1, tone(mark, -1))
  end
  local dot = pose == "windup" and 2 or 1
  g.sphere(cx, top + 4, dot, pose == "windup" and "#ffffff" or mark)
  if pose == "act" then for i = 0, 5 do local a = i / 6 * 2 * math.pi; g.px(cx + math.cos(a) * 23, cy + math.sin(a) * 15, "#e8e8ff") end end
end

-- Prima Voce: la Corifea com'era alla prima nota, fatta di luce d'oro. Stesso caschetto con la frangia, stessa veste
-- col colletto d'oro; occhi chiusi mentre canta, le note che le girano attorno, l'orlo che si scioglie in luce.
D.prima_voce = function(g, pose, phase, f)
  local hair, skin, robe, gold = "#ffd870", "#fff2dc", "#fff6dc", "#ffb02a"
  local bob = (f % 4 < 2) and 0 or 1
  if phase >= 2 then g.ring(24, 13 + bob, 12, "#ffcf5c"); g.ring(24, 13 + bob, 13, tone("#ffcf5c", -1)) end
  -- Veste a campana con l'orlo che si scioglie.
  for y = 25, 42 do
    local half = 7 + math.floor((y - 25) * 0.35)
    g.cylV(24 - half, y + bob, half * 2, 1, robe)
  end
  for i = 0, 6 do if (i + f) % 3 ~= 0 then g.px(15 + i * 3, 44 + bob + (i + f) % 2, "#ffe8a0") end end
  g.line(20, 28 + bob, 18, 42 + bob, tone(robe, -1)); g.line(28, 28 + bob, 30, 42 + bob, tone(robe, -1))
  -- Colletto d'oro con la gemma, come la Corifea.
  g.cylH(17, 24 + bob, 14, 2, gold); g.sphere(24, 26 + bob, 1, "#fff0b0")
  -- Braccia: giunte, poi aperte.
  local spread = (pose == "act" and 11) or (pose == "windup" and 6) or 0
  if spread == 0 then
    g.cylV(17, 27 + bob, 4, 7, robe); g.cylV(27, 27 + bob, 4, 7, robe); g.sphere(24, 33 + bob, 2, skin)
  else
    local rise = pose == "act" and 8 or 3
    for k = 0, spread do
      local y = 28 + bob - math.floor(k * rise / spread + 0.5)
      local w = k > spread - 3 and 3 or 4
      g.rect(17 - k, y, 1, w, (k % 3 == 0) and tone(robe, -1) or robe)
      g.rect(30 + k, y, 1, w, (k % 3 == 0) and tone(robe, -1) or robe)
    end
    g.sphere(16 - spread, 28 + bob - rise, 1, skin); g.sphere(31 + spread, 28 + bob - rise, 1, skin)
  end
  -- Testa grande: caschetto con la frangia, viso, occhi chiusi, bocca che canta.
  g.sphere(24, 13 + bob, 10, hair, 9)
  g.disc(24, 16 + bob, 6, skin)
  for x = 17, 31 do g.px(x, 11 + bob + ((x % 3 == 0) and 1 or 0), hair) end   -- frangia
  g.rect(17, 11 + bob, 15, 1, hair)
  g.cylV(14, 12 + bob, 3, 11, hair); g.cylV(31, 12 + bob, 3, 11, hair)         -- ciocche laterali
  local ink = "#8a5a10"
  if phase >= 3 then
    g.rect(20, 15 + bob, 2, 2, "#ffffff"); g.rect(27, 15 + bob, 2, 2, "#ffffff")  -- "Rispondi": apre gli occhi
  else
    g.px(20, 15 + bob, ink); g.px(21, 16 + bob, ink); g.px(22, 15 + bob, ink)
    g.px(26, 15 + bob, ink); g.px(27, 16 + bob, ink); g.px(28, 15 + bob, ink)
  end
  g.px(19, 18 + bob, "#ffb0a0"); g.px(29, 18 + bob, "#ffb0a0")
  if pose == "idle" then g.rect(23, 19 + bob, 3, 1, "#e8a080")
  else g.rect(23, 19 + bob, 3, pose == "act" and 3 or 2, "#8a4a20") end
  -- Le note che le girano attorno.
  for i = 0, (pose == "idle" and 1 or 2) do
    local a = f * 0.6 + i * 2.1
    local nx, ny = 24 + math.cos(a) * 19, 14 + math.sin(a) * 7
    g.rect(nx, ny, 2, 2, gold); g.rect(nx + 1, ny - 4, 1, 4, gold); g.px(nx + 2, ny - 4, gold)
  end
end

-- ─── Uscita ─────────────────────────────────────────────────────────────

local M = {}
M.SIZE = S + 2
M.IDS = { "acquasantiera", "bibliotecario", "campanone", "corale", "fanfara", "indice", "organaro", "orologio",
  "ottonaio", "palinsesto", "prima_voce", "scampanio", "silenzio", "ventilabro" }

function M.draw(id, pose, phase, f)
  local g = canvas()
  D[id](g, pose, phase, f)
  local img = Image(S + 2, S + 2, ColorMode.RGB)
  local solid = function(x, y)
    if x < 0 or y < 0 or x >= S or y >= S then return false end
    local c = g[y * S + x]
    return c ~= nil and c.alpha > 60
  end
  for y = -1, S do for x = -1, S do
    if solid(x, y) then
      img:drawPixel(x + 1, y + 1, g[y * S + x])
    elseif solid(x - 1, y) or solid(x + 1, y) or solid(x, y - 1) or solid(x, y + 1) then
      img:drawPixel(x + 1, y + 1, OUTLINE)
    end
  end end
  return img
end

return M
