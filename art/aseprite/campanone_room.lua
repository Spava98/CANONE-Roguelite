-- La cella grande, stanza del Campanone (docs/plan/boss-redesign.md §19). In Aseprite: dofile di questo file.
-- Esce: godot/assets/env/boss_campanone.png       fondale 480×270: assi in lungo, bifore sul cielo, il giogo sulla parete alta
--       godot/assets/env/boss_campanone_rotto.png  la stessa col giogo spezzato (dal cambio 1 in poi)
-- Pareti e muri sono i pezzi del livello (campanile_walls.png, campanile_tiles.png): va rifatta dopo campanile_env.lua.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ENV = ROOT .. "godot/assets/env/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local hash, floor, max, min, abs, sin = K.hash, math.floor, math.max, math.min, math.abs, math.sin
local DECK = K.ramp { "#0b0b0e", "#131216", "#1b191c", "#252122", "#312b29", "#40372f", "#54483b" }
local BEAM = K.ramp { "#120c10", "#2a201e", "#4a372e", "#6e5240", "#94704f", "#b8925f", "#e0c08a" }
local IRON = K.ramp { "#0a0c12", "#181c24", "#2c333c", "#48525c", "#6c7880", "#9aa6aa", "#d4dcd8" }
local pc = app.pixelColor
local W, H, X0, Y0, X1, Y1 = 480, 270, 16, 22, 464, 254
local tiles, walls = Image { fromFile = ENV .. "campanile_tiles.png" }, Image { fromFile = ENV .. "campanile_walls.png" }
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
local function piece(img, k, w, h, x, y, flip)
  for j = 0, h - 1 do for i = 0, w - 1 do
    local c = img:getPixel(k * w + (flip and w - 1 - i or i), j)
    if pc.rgbaA(c) > 0 and x + i < W and y + j < H then cur:drawPixel(x + i, y + j, c) end
  end end
end

-- Una trave da (xa, ya) a (xb, yb), alta h, luce di sopra.
local function timber(xa, ya, xb, yb, h, seed)
  for x = xa, xb do
    local y = ya + (yb - ya) * (x - xa) / max(1, xb - xa)
    for j = 0, h - 1 do
      local v = 0.62 - 0.42 * j / h + (hash(floor(x / 9), j // 2, seed) - 0.5) * 0.12
      if j == 0 then v = 0.86 elseif j == h - 1 then v = 0.1 end
      s(x, floor(y) + j, BEAM, v)
    end
    px(x, floor(y) - 1, "#080a14") px(x, floor(y) + h, "#080a14") px(x, floor(y) + h + 1, "#080a14", 0.45) px(x, floor(y) + h + 2, "#080a14", 0.25)
  end
end
local function strap(x, y, h)
  rect(x, y - 1, 5, h + 2, IRON, 0.46) rect(x, y - 1, 5, 1, IRON, 0.85, 0) rect(x + 4, y, 1, h + 1, IRON, 0.12, 0)
  px(x + 2, y + 2, "#d4dcd8") px(x + 2, y + h - 3, "#9aa6aa")
end
local function yoke(broken)
  -- Le mensole che lo reggono al muro.
  for _, x in ipairs { 150, 318 } do
    rect(x, 0, 12, 33, BEAM, 0.42) rect(x, 0, 1, 33, BEAM, 0.7, 0) rect(x + 11, 0, 1, 33, BEAM, 0.12, 0)
    for j = 0, 34 do px(x - 1, j, "#080a14") px(x + 12, j, "#080a14") end
    for i = 0, 11 do px(x + i, 33, "#080a14") px(x + i, 34, "#080a14", 0.5) end
    px(x + 5, 29, "#9aa6aa") px(x + 6, 29, "#48525c")
  end
  if not broken then
    timber(142, 9, 338, 9, 15, 3)
    for _, x in ipairs { 154, 196, 279, 321 } do strap(x, 9, 15) end
    -- Il bilico: il ferro in cui gira.
    for y = 8, 34 do for x = 228, 252 do
      local d = ((x - 240) / 11) ^ 2 + ((y - 21) / 11) ^ 2
      if d <= 1.2 then px(x, y, "#080a14") end
      if d <= 1 then s(x, y, IRON, 0.7 - (x - 232 + y - 14) / 40 - (d < 0.24 and 0.5 or 0)) end
    end end
    px(240, 21, "#d4dcd8")
  else
    -- Spezzato: due monconi che pendono, le schegge chiare del legno nuovo.
    timber(142, 9, 214, 15, 15, 3)
    timber(270, 17, 338, 9, 15, 3)
    for _, x in ipairs { 154, 321 } do strap(x, 9, 15) end
    strap(192, 13, 15) strap(283, 15, 15)
    for i = 0, 12 do
      local l, r = 2 + hash(i, 1) * 13, 2 + hash(i, 2) * 14
      for x = 0, l do s(215 + x, 16 + i, BEAM, 0.9 - i * 0.05) end px(216 + l, 16 + i, "#080a14")
      for x = 0, r do s(269 - x, 18 + i, BEAM, 0.86 - i * 0.05) end px(268 - r, 18 + i, "#080a14")
    end
  end
end

local function room(broken)
  cur = Image(W, H, ColorMode.RGB)
  -- Assi in lungo, larghe 13 px, teste sfalsate; al centro più consumate, dove lei ha dondolato per anni.
  for y = Y0, Y1 - 1 do for x = X0, X1 - 1 do
    local r = (y - Y0) // 13
    local j = (y - Y0) % 13
    local len = 92 + floor(hash(r, 1) * 5) * 14
    local u = x - X0 + floor(hash(r, 2) * len)
    local b, i = u // len, u % len
    local v = 0.49 + (hash(r, b, 3) - 0.5) * 0.3
    v = v + (hash(floor(x / 13), r * 5 + j // 2, 4) - 0.5) * 0.08
    if j == 0 then v = v + 0.14 elseif j == 12 then v = 0.05 end
    if i == 0 then v = 0.06 elseif i == 1 then v = v + 0.1 end
    if (i == 5 or i == len - 5) and (j == 3 or j == 9) then v = 0.86 end
    -- Qualche asse nuova, più chiara: rattoppi di quando qui saliva ancora qualcuno.
    if hash(r, b, 9) > 0.93 and j > 0 and j < 12 and i > 0 then v = v + 0.16 end
    -- Venature lunghe.
    if hash(r, floor(x / 34) + b * 7, 6) > 0.6 and j == 3 + floor(hash(r, floor(x / 34), 7) * 6) and i > 3 and i < len - 3 then v = v - 0.12 end
    local d = abs(math.sqrt((x - 240) ^ 2 + (y - 22) ^ 2) - 62)
    if y > 60 and d < 22 then v = v + 0.13 * (1 - d / 22) end
    s(x, y, DECK, v, 0.3)
  end end
  -- Due catene della torre di traverso, sotto le assi: si vedono le teste dei bulloni.
  for _, x in ipairs { 88, 392 } do for y = Y0 + 6, Y1 - 6, 13 do for q = -1, 1, 2 do
    px(x + q * 4, y, "#6c7880") px(x + q * 4 + 1, y, "#181c24") px(x + q * 4, y + 1, "#181c24")
  end end end
  -- Corde avvolte e attrezzi lasciati negli angoli.
  for _, q in ipairs { { 37, 24, 232 }, { 38, 40, 236 }, { 39, 436, 230 }, { 40, 420, 236 }, { 38, 440, 40 }, { 41, 26, 44 } } do piece(tiles, q[1], 16, 16, q[2], q[3]) end
  -- Ombre dei muri.
  for i = 0, 11 do for x = X0, X1 - 1 do px(x, Y0 + i, "#000000", 0.55 * (1 - i / 12)) end end
  for i = 0, 4 do for y = Y0, Y1 - 1 do px(X0 + i, y, "#000000", 0.36 * (1 - i / 5)) px(X1 - 1 - i, y, "#000000", 0.36 * (1 - i / 5)) end end
  for y = 0, H - 1, 16 do
    local k = (y // 16) % 4 == 2 and 31 or 30
    piece(tiles, k, 16, 16, 0, y) piece(tiles, k, 16, 16, X1, y, true)
  end
  for x = X0, X1 - 1, 16 do piece(tiles, ((x - X0) // 16) % 4 == 2 and 25 or 24, 16, 16, x, Y1) end
  -- Bifore sul cielo; una lanterna sola, accanto al giogo.
  for i, k in ipairs { 3, 13, 3, 7, 5, 4, 4, 4, 5, 4, 3, 3, 14, 3 } do piece(walls, k, 32, 22, X0 + (i - 1) * 32, 0) end
  yoke(broken)
  return cur
end
room(false):saveAs(ENV .. "boss_campanone.png")
room(true):saveAs(ENV .. "boss_campanone_rotto.png")
return "cella grande"
