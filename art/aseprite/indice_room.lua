-- Il catalogo proibito, stanza dell'Indice (docs/plan/boss-redesign.md §18). In Aseprite: dofile di questo file.
-- Esce: godot/assets/env/boss_indice.png       fondale 480×270: otto riquadri con la loro lettera, filetti d'ottone, pareti di cassetti
--       godot/assets/env/boss_indice_open.png  la stessa coi cassetti aperti e vuoti (dopo la morte)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin = K.hash, math.floor, math.max, math.min, math.abs, math.sin
local OAK = K.ramp { "#0b080a", "#140e12", "#1e151a", "#291d20", "#352628", "#453233", "#5a4340" }
local WOOD, PAPER, BRASS, WINE, BLACK = K.WOOD, K.IVORY, K.BRASS, K.WINE, K.BLACK
local pc = app.pixelColor
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
local TW, TH = 112, 116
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

-- Le otto voci, 7×9, tracciate nel legno grandi il triplo.
local LETTER = {
  { "..###..", ".#...#.", "#.....#", "#.....#", "#######", "#.....#", "#.....#", "#.....#", "#.....#" },
  { "#####..", "#....#.", "#....#.", "#....#.", "#####..", "#....#.", "#.....#", "#.....#", "######." },
  { "..####.", ".#....#", "#......", "#......", "#......", "#......", "#......", ".#....#", "..####." },
  { "#####..", "#....#.", "#.....#", "#.....#", "#.....#", "#.....#", "#.....#", "#....#.", "#####.." },
  { "#######", "#......", "#......", "#......", "#####..", "#......", "#......", "#......", "#######" },
  { "#######", "#......", "#......", "#......", "#####..", "#......", "#......", "#......", "#......" },
  { "..####.", ".#....#", "#......", "#......", "#...###", "#.....#", "#.....#", ".#....#", "..####." },
  { "#.....#", "#.....#", "#.....#", "#.....#", "#######", "#.....#", "#.....#", "#.....#", "#.....#" },
}
-- Un cassetto con la sua etichetta; aperto e vuoto si vede il buio dentro.
local function drawer(x, y, w, h, seed, open, dark)
  local v = 0.42 - (dark or 0) + (hash(seed, 1) - 0.5) * 0.12
  rect(x, y, w, h, WOOD, 0.08, 0)
  if open then
    rect(x + 1, y + 1, w - 2, h - 3, BLACK, 0.06, 0)
    rect(x + 1, y + h - 3, w - 2, 3, WOOD, v + 0.2) rect(x + 1, y + h - 3, w - 2, 1, WOOD, v + 0.4, 0)
    px(x + w // 2, y + h - 2, "#b4924c")
    return
  end
  rect(x + 1, y + 1, w - 2, h - 2, WOOD, v) rect(x + 1, y + 1, w - 2, 1, WOOD, v + 0.24, 0) rect(x + 1, y + 1, 1, h - 2, WOOD, v + 0.12, 0)
  local lw = min(6, w - 5)
  rect(x + (w - lw) // 2, y + 2, lw, 2, PAPER, 0.62 - (dark or 0), 0)
  if hash(seed, 2) > 0.7 then px(x + (w - lw) // 2 + 1, y + 2, "#a02c3c") px(x + (w - lw) // 2 + 2, y + 3, "#a02c3c") end
  if h > 6 then px(x + w // 2 - 1, y + h - 3, "#b4924c") px(x + w // 2, y + h - 3, "#58432c") end
end
local function room(open)
  cur = Image(W, H, ColorMode.RGB)
  -- Il pavimento: parquet, un riquadro per il lungo e uno per il largo.
  for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
    local c, r = (x - X0) // TW, (y - Y0) // TH
    local i, j = (x - X0) % TW, (y - Y0) % TH
    local flip = (c + r) % 2 == 1
    local a, b = flip and j or i, flip and i or j
    local plank = b // 9
    local cut = (a + plank * 37 + floor(hash(plank, c, r) * 20)) % 56
    local v = 0.5 + (hash(plank, (a + plank * 37) // 56, c + r * 4) - 0.5) * 0.16 + 0.05 * sin(a * 0.11 + plank * 5 + sin(b * 0.9)) + (hash(a // 6, b, 2) - 0.5) * 0.05
    if b % 9 == 0 then v = 0.16 elseif b % 9 == 1 then v = v + 0.07 end
    if cut == 0 then v = 0.18 end
    v = v - 0.06 * ((i / TW - 0.5) ^ 2 + (j / TH - 0.5) ^ 2) * 4
    s(x, y, OAK, v, 0.26)
    -- Fascia scura e filetto d'ottone attorno a ogni voce.
    local e = min(i, j, TW - 1 - i, TH - 1 - j)
    if e < 3 then s(x, y, OAK, e == 2 and 0.72 or 0.2, 0.1) end
    if e == 1 then s(x, y, BRASS, 0.34 + 0.12 * sin((x + y) * 0.05) + (hash(x // 3, y // 3) - 0.5) * 0.08, 0.2) end
    if e < 9 and (i < 9 or i > TW - 10) and (j < 9 or j > TH - 10) then
      local p, q = min(i, TW - 1 - i), min(j, TH - 1 - j)
      if p + q == 11 then s(x, y, BRASS, 0.36, 0.2) end
    end
  end end
  -- La lettera, intarsiata in basso nel riquadro: rosso vino, consumata.
  for n = 0, 7 do
    local cx, cy = X0 + TW * (n % 4) + 10, Y0 + TH * (n // 4) + 10
    for j = 1, 9 do for i = 1, 7 do if LETTER[n + 1][j]:sub(i, i) == "#" then
      for b = 0, 1 do for a = 0, 1 do
        local x, y = cx + i * 2 + a, cy + j * 2 + b
        if hash(x, y, 7) > 0.12 then s(x, y, WINE, 0.42 + (a + b == 0 and 0.14 or 0), 0.2) end
      end end
    end end end
  end
  -- Pareti: cassetti fino in cima; a destra e a sinistra di scorcio, con le schede infilzate.
  rect(0, 0, W, Y0, WOOD, 0.12, 0)
  for q = 0, 29 do for r = 0, 1 do drawer(q * 16, r * 9 + 1, 16, 9, q + r * 40, open and hash(q, r, 5) > 0.15) end end
  rect(0, 19, W, 3, WOOD, 0.4) rect(0, 19, W, 1, BRASS, 0.5, 0.2) rect(0, 21, W, 1, WOOD, 0.02, 0)
  for r = 0, 24 do
    local y = 22 + r * 10
    drawer(1, y, 12, 10, r + 90, open and hash(r, 6) > 0.3, 0.12) drawer(467, y, 12, 10, r + 130, open and hash(r, 7) > 0.3, 0.16)
  end
  for y = Y0, H - 1 do s(13, y, WOOD, 0.62, 0) s(14, y, WOOD, 0.3, 0) s(15, y, WOOD, 0.04, 0) s(464, y, WOOD, 0.04, 0) s(465, y, WOOD, 0.5, 0) s(466, y, WOOD, 0.26, 0) end
  for q, y in ipairs { 52, 118, 176, 226 } do for side = 0, 1 do
    local x = side == 0 and 3 or 469
    y = y + side * 17
    rect(x, y, 8, 11, PAPER, 0.62) rect(x, y, 8, 1, PAPER, 0.84, 0) rect(x, y + 10, 8, 1, PAPER, 0.3, 0)
    for i = 0, 5 do px(x + 1 + i, y + 3 + i, "#a02c3c") px(x + 6 - i, y + 3 + i, "#a02c3c") end
    px(x + 4, y, "#f8e8b0") px(x + 4, y - 1, "#866838")
  end end
  rect(0, Y1, W, 16, WOOD, 0.24)
  for q = 0, 29 do drawer(q * 16, 258, 16, 11, q + 300, open and hash(q, 8) > 0.3, 0.14) end
  rect(X0, Y1, X1 - X0, 1, BRASS, 0.5, 0.2) rect(X0, Y1 + 1, X1 - X0, 3, WOOD, 0.36)
  for i = 0, 10 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.44 * (1 - i / 11)) end end
  for i = 0, 3 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.34 * (1 - i / 4)) px(X1 - 1 - i, y, "#000000", 0.34 * (1 - i / 4)) end end
end
room(false) cur:saveAs(ENV .. "boss_indice.png")
room(true) cur:saveAs(ENV .. "boss_indice_open.png")
return "catalogo"
