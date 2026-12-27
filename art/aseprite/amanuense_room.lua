-- La cella del copista, stanza dell'Amanuense (docs/plan/boss-redesign.md §17). In Aseprite: dofile di questo file.
-- Esce: godot/assets/env/boss_amanuense.png       fondale 480×270: assi nude, una finestra, una porticina, pile di fogli bianchi
--       godot/assets/env/boss_amanuense_open.png  la stessa con la luce dorata e la porticina aperta (la vista ne prende i pezzi)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin = K.hash, math.floor, math.max, math.min, math.abs, math.sin
local PLANK = K.ramp { "#0b0808", "#15100f", "#1f1815", "#2a201b", "#372a22", "#48382c", "#5e4a3a" }
local WALL = K.ramp { "#0c0a0e", "#1a1618", "#2c2624", "#403733", "#585049", "#787064" }
local WOOD, PAPER, BRASS = K.WOOD, K.IVORY, K.BRASS
local pc = app.pixelColor
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
local cur
local function px(x, y, c, a)
  x, y = floor(x), floor(y)
  if x < 0 or y < 0 or x >= W or y >= H then return end
  c = K.col(c)
  a = a or 1
  if a < 1 then
    local o = cur:getPixel(x, y)
    c = { pc.rgbaR(o) + (c[1] - pc.rgbaR(o)) * a, pc.rgbaG(o) + (c[2] - pc.rgbaG(o)) * a, pc.rgbaB(o) + (c[3] - pc.rgbaB(o)) * a }
  end
  cur:drawPixel(x, y, pc.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), 255))
end
local function s(x, y, r, v, amp) px(x, y, K.shade(r, max(0, min(1, v)), floor(x), floor(y), amp or 0.35)) end
local function rect(x, y, w, h, r, v, amp) for j = y, y + h - 1 do for i = x, x + w - 1 do s(i, j, r, v, amp) end end end

-- Quanta luce arriva dalla finestra (parete destra, y 58–110): una lama che scende verso sinistra.
local function beam(x, y)
  local k = (X1 - x) / 300
  if k < 0 or k > 1.08 then return 0 end
  local a, b = 58 + 116 * k, 110 + 128 * k
  if y < a or y > b then return 0 end
  local q = (y - a) / (b - a)
  if abs(q - 0.5) < 0.05 then return 0.1 end -- l'ombra del telaio
  return max(0, 1 - k * 0.94) ^ 0.8 * min(1, min(q, 1 - q) * 9)
end
local function stack(x, y, n, seed) -- pila di fogli bianchi
  for q = 0, n - 1 do
    local o = floor(hash(q, seed) * 3) - 1
    for i = 0, 11 do s(x + i + o, y - q * 2, PAPER, 0.7 - q % 2 * 0.1 - i * 0.012, 0.2) s(x + i + o, y - q * 2 + 1, PAPER, 0.36, 0) end
  end
  for i = 0, 11 do for j = 1, 4 do s(x + i, y - n * 2 + j - 3, PAPER, 0.84 - i * 0.01, 0.2) end end
  for i = -1, 13 do px(x + i, y + 2, "#000000", 0.5) end
end
local function room(gold)
  cur = Image(W, H, ColorMode.RGB)
  for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
    local r = (y - Y0) // 14
    local j = (y - Y0) % 14
    local seam = (x + r * 67 + floor(hash(r, 3) * 40)) % 118
    local v = 0.52 + (hash(r, (x + r * 67 + floor(hash(r, 3) * 40)) // 118) - 0.5) * 0.14 + 0.05 * sin(x * 0.05 + r * 9 + sin(y * 0.7) * 1.2) + (hash(x // 5, y, 4) - 0.5) * 0.06
    if j == 0 then v = 0.12 elseif j == 1 then v = v + 0.09 end
    if seam == 0 then v = 0.14 elseif (seam == 3 or seam == 115) and (j == 4 or j == 10) then v = 0.08 end
    -- Consumato attorno al banco, dove ha camminato per anni.
    local d = math.sqrt((x - 150) ^ 2 + ((y - 116) * 1.3) ^ 2)
    if d > 16 and d < 44 and hash(x, y, 8) > 0.4 + abs(d - 30) * 0.03 then v = v + 0.07 end
    s(x, y, PLANK, v, 0.24)
    local b = beam(x, y)
    if b > 0 then px(x, y, gold and "#ffb860" or "#8ea4c4", b * (gold and 0.26 or 0.17)) end
  end end
  -- Macchie d'inchiostro vecchie, sbiadite, vicino al banco.
  for q = 0, 9 do
    local cx, cy, r = 150 + (hash(q, 1) - 0.5) * 120, 128 + hash(q, 2) * 60, 2 + hash(q, 3) * 4
    for j = -6, 6 do for i = -7, 7 do if (i / r) ^ 2 + (j / (r * 0.7)) ^ 2 < 1 then px(cx + i, cy + j, "#0a0c1c", 0.34) end end end
  end
  -- Pareti: intonaco nudo, zoccolo di legno.
  for y = 0, H - 1 do for i = 0, 15 do
    local crack = hash((y // 9), i // 6, 2) > 0.9 and -0.1 or 0
    s(i, y, WALL, (i == 15 and 0.1 or i > 11 and 0.62 or 0.36 + crack), 0.3)
    s(479 - i, y, WALL, (i == 15 and 0.1 or i > 11 and 0.54 or 0.3 + crack), 0.3)
  end end
  rect(X0, 0, X1 - X0, Y0, WALL, 0.34, 0.3)
  for q = 0, 20 do local x, y = 20 + hash(q, 7) * 430, 3 + hash(q, 8) * 12 for i = 0, 5 do s(x + i, y + sin(i + q), WALL, 0.16, 0) end end
  rect(X0, 17, X1 - X0, 4, WOOD, 0.4) rect(X0, 17, X1 - X0, 1, WOOD, 0.7, 0) rect(X0, 21, X1 - X0, 1, WOOD, 0.04, 0)
  rect(0, Y1, W, 16, WALL, 0.3) rect(X0, Y1, X1 - X0, 1, WOOD, 0.76, 0) rect(X0, Y1 + 1, X1 - X0, 3, WOOD, 0.4)
  -- La finestra, tagliata nella parete destra.
  rect(465, 54, 15, 60, WOOD, 0.44) rect(465, 54, 1, 60, WOOD, 0.8, 0)
  for y = 58, 109 do for x = 468, 477 do
    if y == 83 or y == 84 or x == 473 then s(x, y, WOOD, 0.3, 0) else px(x, y, gold and (y < 84 and "#ffcc94" or "#ffa060") or (y < 84 and "#c2d4e4" or "#8ea4c4")) end
  end end
  -- La porticina: bassa, di assi; aperta, dietro c'è luce.
  rect(176, 0, 28, 22, WOOD, 0.3) rect(176, 0, 28, 2, WOOD, 0.7, 0) rect(177, 2, 1, 20, WOOD, 0.62, 0)
  if gold then
    for y = 2, 21 do for x = 180, 200 do px(x, y, ({ "#ffe6c4", "#ffd09c", "#ffb470", "#ff9c58" })[1 + floor(y / 5.6)]) end end
    rect(200, 2, 4, 20, WOOD, 0.56)
  else
    for x = 180, 200 do rect(x, 2, 1, 20, WOOD, x % 7 == 5 and 0.12 or 0.5) end
    rect(180, 6, 21, 2, K.BLACK, 0.5) rect(180, 16, 21, 2, K.BLACK, 0.5) rect(197, 11, 2, 2, BRASS, 0.8, 0)
  end
  -- Pile di canti copiati e consegnati: tutte bianche.
  for q, x in ipairs { 40, 104, 122, 140, 214, 300, 318, 336, 380, 398, 430 } do stack(x, 19, 2 + floor(hash(q, 5) * 3), q) end
  for q, y in ipairs { 70, 130, 150, 214 } do stack(1, y, 3 + q % 2 * 2, q + 20) end
  for q, y in ipairs { 150, 172, 232 } do stack(467, y, 3 + q % 2, q + 30) end
  for i = 0, 10 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.46 * (1 - i / 11)) end end
  for i = 0, 3 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 4)) if beam(X1 - 2, y) == 0 then px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 4)) end end end
end
room(false) cur:saveAs(ENV .. "boss_amanuense.png")
room(true) cur:saveAs(ENV .. "boss_amanuense_open.png")
return "cella"
