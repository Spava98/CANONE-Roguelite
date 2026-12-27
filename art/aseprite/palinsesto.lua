-- Il Palinsesto (docs/plan/boss-redesign.md §16), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Una pergamena enorme appesa a tre uncini: bordi che si arricciano, tre strati di scritture che scorrono in versi diversi, un
-- buco al centro da cui si vede il muro. Celle 128×112: x = 0 al centro, y = 0 il bordo basso, y in su negativa.
-- Tre forme: 1 intera, raschietto piantato nel bordo; 2 strisce raschiate, scritture storte, buco più largo; 3 strati sollevati
-- come veli, sotto quattro righe di musica d'oro.
-- Esce: art/aseprite/bosses/palinsesto_gd.aseprite, godot/assets/anim/boss2_palinsesto.png + .json
--       godot/assets/anim/palinsesto_fx.png       40×40: macchia fresca ×2, sbiadita ×2, d'oro, goccia, goccia d'oro, nota azzurra ×2, nota
--                                                 d'oro, nota della canzone, graffio su una Voce
--       godot/assets/anim/palinsesto_words.png    120×24: sei parole senza lettere vere, d'inchiostro (riga 1–6) e sbiadite (7–12)
--       godot/assets/anim/palinsesto_scraper.png  56×56: raschietto intero ×2, spezzato (lama, manico)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local sin, cos, abs, floor, max, min, sqrt, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.sqrt, math.pi
local hash, lerp = K.hash, K.lerp
local FW, FH, OX, OY = 128, 112, 64, 104
local SKIN = K.ramp { "#1c1412", "#43332a", "#6e5744", "#9c8262", "#c4a97e", "#dfc89c", "#f3e4bd", "#fffbe0" }
local WARM = K.ramp { "#2a1a10", "#5a3c1e", "#8e6630", "#c0944a", "#e0ba6a", "#f4d88e", "#fff0c0", "#fffbe0" }
local STEEL, WOOD, GOLD, NAVY, BRASS = K.MARBLE, K.WOOD, K.GOLD, K.NAVY, K.BRASS
local INK, INK2, INK3 = K.col "#141a34", K.col "#3a3f5e", K.col "#7a6a64"
local TOP, HW = -86, 40

-- ─── Raschietto ─────────────────────────────────────────────────────────

-- Lama a mezzaluna col filo verso `d` (−1 sinistra, 1 destra), manico dall'altra parte. k = scala, piece: "blade" | "handle".
local function scraper(g, x, y, d, k, piece, tilt)
  tilt = tilt or 0
  if piece ~= "blade" then
    g.limb { x0 = x - d * 3, y0 = y, x1 = x - d * 25 * k, y1 = y + tilt * 10, r0 = 2.2, r1 = 3.4, ramp = WOOD, k = 0.12, mat = function(s) return WOOD, (floor(s * 9) % 3 == 0) and -0.12 or 0.08 end }
    g.limb { x0 = x - d * 1, y0 = y, x1 = x - d * 6, y1 = y + tilt * 2, r = 3.2, ramp = BRASS, k = 0.1 }
  end
  if piece ~= "handle" then
    g.part()
    local R = 22 * k
    for j = -floor(R), floor(R) do
      local t = j / R
      local out, inn = sqrt(max(0, 1 - t * t)) * R * 0.62, sqrt(max(0, 1 - t * t * 1.12)) * R * 0.2
      for i = floor(inn), floor(out) do
        local q = (i - inn) / max(1, out - inn)
        g.set(floor(x + d * i + 0.5), floor(y + j + 0.5), STEEL, q > 0.86 and 0.98 or 0.4 + q * 0.3 - t * 0.12 + ((i + j) % 7 == 0 and 0.1 or 0))
      end
    end
  end
end

-- ─── Il foglio ──────────────────────────────────────────────────────────

-- Una scrittura: true dove c'è inchiostro. `s` scorrimento, `row` passo fra le righe, `seed` strato.
local function script(x, y, s, row, seed)
  local r = floor(y / row)
  local j = floor(y) % row
  if j > 2 then return false end
  local q = floor(x + s)
  if hash(q // 11, r, seed) < 0.16 then return false end
  if j == 1 then return hash(q // 2, r, seed + 3) > 0.2 end
  return hash(q // 2, r * 3 + j, seed + 5) > (j == 0 and 0.62 or 0.5)
end

-- P: form, f (0–1 nel giro), sway, lift (angolo basso, −1 sinistra … 1 destra), shake, droop (0–1), run (scorrimento delle righe),
--    hole (raggio), stick (raschietto piantato), scrape (0–1 strisce raschiate), clean (0–1 inchiostro andato), gold (0–1 oro sotto),
--    veil (0–1 strati sollevati), curl (0–1 bordi che si chiudono), pull (−1…1 si tende di lato), drip, hooks (0 aperti … 1), fall (0–1)
local function sheet(g, P)
  local f = (P.f or 0) * 2 * PI
  local fall, droop, curl = P.fall or 0, P.droop or 0, P.curl or 0
  local shx = P.shake and P.shake * (hash(P.n or 0, 3) - 0.5) * 2 or 0
  local top = TOP + droop * 4 + fall * 26
  local bot = -6 + droop * 3 + fall * 7
  local gold, clean, veil = P.gold or 0, P.clean or 0, P.veil or 0
  local lift, pull = P.lift or 0, P.pull or 0
  local hole = P.hole or 11
  local hy = (top + bot) / 2 + 4
  -- Uncini.
  if (P.hooks or 1) > 0 then
    for _, hx in ipairs { -34, 0, 34 } do
      g.part()
      for q = 0, 9 do local a = q / 9 * PI * 1.25 - 0.3 g.set(floor(hx + cos(a) * 3 + 0.5), floor(TOP + 1 + sin(a) * 4), STEEL, 0.86 - q * 0.04) g.set(floor(hx + cos(a) * 3 + 1.5), floor(TOP + 1 + sin(a) * 4), STEEL, 0.4) end
      for q = 0, 8 do g.set(hx + 3, TOP - 1 - q, STEEL, 0.62) g.set(hx + 4, TOP - 1 - q, STEEL, 0.34) end
    end
  end
  local hooks = P.hooks or 1
  g.part()
  local skin = gold > 0.5 and WARM or SKIN
  g.ax, g.ay = floor(shx), 0
  for y = floor(top) - 6, floor(bot) + 8 do
    local t = (y - top) / (bot - top)
    local tc = max(0, min(1, t))
    -- Ondeggia sugli uncini: fermo in cima, libero in fondo.
    local cx = (P.sway or 0) * tc * tc * 5 + sin(f + tc * 3) * 1.1 * tc + shx * (0.3 + tc) + pull * 9 * tc * (1.3 - tc)
    local wl = HW + 2 * sin(tc * 7 + 1) - curl * (6 + 10 * tc) - droop * 5 * tc
    local wr = HW + 2 * sin(tc * 6 + 4) - curl * (6 + 10 * tc) - droop * 5 * tc
    if pull ~= 0 then if pull > 0 then wr = wr + pull * 6 * tc else wl = wl - pull * 6 * tc end end
    for x = floor(cx - wl) - 3, floor(cx + wr) + 3 do
      local u = x + 0.5 - cx
      local w = u < 0 and wl or wr
      local q = u / w
      -- Bordo alto che pende fra un uncino e l'altro, bordo basso smangiato.
      local sag = 3.2 * abs(sin((u + 34) / 34 * PI / 1)) * (1 - fall) + fall * (4 * hash(floor(u / 5), 8) + 2)
      local frayed = 2.6 * hash(floor(u / 4), 2) + 1.6 * sin(u * 0.31)
      local up = 0
      if lift ~= 0 then local s = lift > 0 and max(0, q) or max(0, -q) up = abs(lift) * 26 * s * s end
      local side = 1.6 * hash(floor(y / 5), u < 0 and 11 or 12) + (abs(sin(y * 0.24 + (u < 0 and 0 or 2))) > 0.93 and 2.4 or 0)
      if abs(u) < w - side and y >= top + sag and y <= bot - frayed - up then
        -- Coordinate sulla pelle: seguono la piega, così le scritture si muovono con lei.
        local sx, sy = u * HW / w, (y - top - sag * 0.4) * (80 / (bot - top - up * 0.9 + 0.01)) 
        local v = 0.7 + 0.1 * sin(q * 5.2 + tc * 1.4 + f) * (0.4 + tc) + 0.05 * sin(u * 0.13 + y * 0.09) - 0.1 * q - 0.07 * tc
        v = v + (hash(floor(sx / 2), floor(sy / 2), 4) - 0.5) * 0.06
        if hash(floor(sx / 7), floor(sy / 6), 9) > 0.9 then v = v - 0.09 end
        local e = w - side - abs(u)
        -- Arricciatura: una costa chiara e la sua ombra, come dita che si chiudono.
        local roll = 4 + curl * 7 + 2 * sin(y * 0.24)
        if e < roll then v = v + (e < roll * 0.45 and 0.12 or -0.24 * (1 - (e - roll * 0.45) / roll)) end
        if up > 1 and y > bot - frayed - up - 5 then v = v + 0.16 end
        if droop > 0 then v = v - 0.1 * droop * abs(sin(sy * 0.3)) end
        local r = skin
        g.set(x, y, r, v)
        -- Strisce raschiate: pelle viva, graffi.
        local bare = false
        for k, b in ipairs { { 8, 17 }, { 30, 40 }, { 60, 69 } } do
          local a = sx * 0.1 * (k % 2 == 0 and 1 or -1)
          if sy + a > b[1] and sy + a < b[2] and (sx + 40) / 80 < (P.scrape or 0) * 3 - (k - 1) then bare = true end
        end
        if bare then g.tint(x, y, 0.15 + ((x + y * 3) % 7 == 0 and -0.16 or 0)) end
        if e > 6 then
          local run = P.run or 0
          -- Strato più profondo: quattro righe di musica (oro in fase 3, appena un'ombra prima).
          if gold > 0 then
            local band = floor((sy - 7) / 18)
            local j = floor(sy - 7) % 18
            if band >= 0 and band < 4 and hash(floor(sx / 3), band, 2) < gold * 1.2 then
              if j % 3 == 0 and j < 13 then g.px(x, y, "#a06c28", true) end
              local m = floor((sx + 34) / 8.5)
              if m >= 0 and m < 8 then
                local deg = ({ { 1, 3, 5, 4, 3, 2, 3, 1 }, { 3, 5, 6, 5, 4, 3, 4, 2 }, { 5, 6, 8, 7, 6, 5, 6, 4 }, { 5, 4, 3, 2, 3, 2, 1, 1 } })[band + 1][m + 1]
                local nx, ny = -34 + m * 8.5 + 4, 13 - deg * 1.5
                local dx, dy = sx - nx, j - ny
                if (dx * dx) / 5 + dy * dy / 2.6 < 1 or (abs(dx - 1.6) < 0.6 and dy < 0 and dy > -7) then g.px(x, y, "#6a3c10", true) end
              end
            end
          end
          local keep = 1 - clean
          if veil < 0.95 and not (bare and hash(floor(sx), floor(sy), 6) > 0.2) then
            local function on(k) return hash(floor(sx / 2), floor(sy / 3), 40 + k) < keep * (1 - veil * 0.9) end
            -- Terzo strato, quasi andato, in verticale; secondo di traverso; primo dritto e nero.
            if P.form ~= 1 or true then
              if script(sy, sx + 60, -run * 0.5 + (P.f or 0) * 22, 9, 31) and on(1) and (x + y) % 2 == 0 then g.px(x, y, INK3, true) end
            end
            local c, s = cos(P.form == 2 and 0.34 or 0.14), sin(P.form == 2 and 0.34 or 0.14)
            if script(sx * c + sy * s + 70, sy * c - sx * s + 60, -run * 0.8 - (P.f or 0) * 22, 8, 17) and on(2) then g.px(x, y, INK2, true) end
            local ang = P.form == 2 and -0.12 or 0
            if script(sx + 80, sy + sx * ang + 20, run + (P.f or 0) * 22, 7, 5) and on(3) then g.px(x, y, INK, true) end
          end
        end
      end
    end
  end
  g.ax = 0
  -- Il buco: si vede il muro. Orlo strappato, chiaro sotto e in ombra sopra.
  local hx = shx * 0.7 + (P.sway or 0) * 1.4 + pull * 5
  for y = floor(hy - hole * 1.3) - 3, floor(hy + hole * 1.3) + 3 do for x = floor(hx - hole) - 4, floor(hx + hole) + 4 do
    local a = math.atan(y - hy, x - hx)
    local rr = hole * (1 + 0.16 * sin(a * 3 + 1) + 0.1 * sin(a * 7) + 0.06 * hash(floor(a * 6), 5))
    local d = sqrt((x - hx) ^ 2 + ((y - hy) / 1.18) ^ 2)
    if d < rr - 1 then g.erase(x, y)
    elseif d < rr + 1.4 then g.tint(x, y, y > hy and 0.26 or -0.3)
    elseif d < rr + 3.4 then g.tint(x, y, y > hy and 0.05 or -0.14) end
  end end
  if (P.voice or 0) > 0 then g.haze(hx, hy, hole * 0.95, hole * 1.1, gold > 0.5 and "#ffcf5c" or "#7a6a64", P.voice * 0.9) end
  -- Strati sollevati: due veli che si staccano dai lati e uno in cima, trasparenti.
  if veil > 0 then
    for k, d in ipairs { -1, 1 } do
      for y = floor(top) + 2, floor(bot) - 10 do
        local t = (y - top) / (bot - top)
        local out = veil * (16 + 7 * sin(t * 4 + f + k)) * (0.35 + t)
        local x0 = HW * 0.62 + out * 0.4
        for i = 0, floor(9 + 7 * t + 3 * sin(t * 9 + k)) do
          local x = d * (x0 + i + out * 0.5) + shx
          local a = 150 - i * 7
          local mark = script(i + k * 20, y + 90, f * 3, 7, 60 + k)
          if a > 20 and (hash(floor(i / 3), floor(y / 4), k) > 0.1) then
            local c = K.shade(SKIN, 0.72 + 0.12 * sin(i * 0.5 + t * 6 + f) - i * 0.012, floor(x) + 200, y + 200, 0.4)
            if mark then c = INK2 end
            g.fxp(x, y, { c[1], c[2], c[3], mark and 190 or a })
          end
        end
      end
    end
  end
  if P.drip then
    for k = 0, 8 do
      local x = -34 + k * 8.4 + 3 * hash(k, 3)
      local y = (P.drip * 26 * (0.5 + hash(k, 9)) + hash(k, 4) * 14) % 17
      for j = 0, 3 do g.fxp(x + shx, bot - 6 + y + j, gold > 0.5 and "#dba441" or (j == 3 and "#3a3f5e" or "#141a34")) end
    end
  end
  -- La punta degli uncini passa davanti al foglio.
  if hooks > 0 then for _, hx in ipairs { -34, 0, 34 } do g.part() for q = 0, 4 do g.set(hx - 3 + (q == 4 and 1 or 0), TOP + 1 + q, STEEL, 0.9 - q * 0.08) end end end
  if P.stick then scraper(g, 43 + shx, top + 27, -1, 0.66, nil, 0.3) end
end

-- ─── Animazioni ─────────────────────────────────────────────────────────

local ANIMS = {}
local function anim(name, n, ms, fn)
  local fr = {}
  for i = 0, n - 1 do
    local g = K.canvas(FW, FH, { ox = OX, oy = OY, amp = 0.45 })
    local P = fn(i / n, i, n > 1 and i / (n - 1) or 1)
    P.n = i
    sheet(g, P)
    fr[#fr + 1] = g.image()
  end
  ANIMS[#ANIMS + 1] = { name = name, frames = fr, ms = ms }
end
local function base(form, o)
  local P = form == 1 and { form = 1, hole = 11, stick = true } or form == 2 and { form = 2, hole = 13.5, scrape = 1 } or { form = 3, hole = 13, scrape = 1, gold = 1, veil = 0.8, clean = 0.35, voice = 0.25 }
  for k, v in pairs(o) do P[k] = v end
  return P
end
local function ease(k) return k * k * (3 - 2 * k) end

for form = 1, 2 do
  local p = "f" .. form .. "_"
  anim(p .. "idle", 8, 140, function(f) return base(form, { f = f, sway = sin(f * 2 * PI) * 0.5 }) end)
  anim(p .. "cast_pagina", 6, 110, function(_, i, k) return base(form, { f = k * 0.3, lift = ease(k) * 0.95, sway = -ease(k) * 0.8 }) end)
  anim(p .. "act_pagina", 4, 90, function(f) return base(form, { f = f, lift = 0.75 + 0.2 * sin(f * 2 * PI), sway = 0.8 * cos(f * 2 * PI) }) end)
  anim(p .. "cast_riga", 6, 110, function(_, i, k) return base(form, { f = 0, run = k * k * 40, pull = -ease(k) * 0.7 }) end)
  anim(p .. "act_riga", 4, 60, function(f) return base(form, { f = f, run = f * 22 + 40, pull = 0.8, voice = 0.2 }) end)
  anim(p .. "cast_macchie", 6, 90, function(_, i, k) return base(form, { f = k, shake = 1 + k * 3, curl = ease(k) * 0.35 }) end)
  anim(p .. "act_macchie", 4, 60, function(f) return base(form, { f = f, shake = 3, drip = f }) end)
  anim(p .. "spent", 6, 150, function(f) return base(form, { f = f, droop = 0.8 + 0.2 * sin(f * 2 * PI), sway = 0.4 * sin(f * 2 * PI) }) end)
end
anim("f2_cast_raschia", 6, 110, function(_, i, k) return base(2, { f = k, curl = ease(k) * 0.55, pull = ease(k) * 0.5, shake = k * 1.6 }) end)
anim("f2_act_raschia", 4, 70, function(f) return base(2, { f = f, curl = 0.4, shake = 1.8, voice = 0.25 }) end)
anim("f2_letto", 6, 180, function(f) return base(2, { f = 0.1, hole = 12, droop = 0.15, gold = 0.32 + 0.1 * sin(f * 2 * PI), sway = 0.25 * sin(f * 2 * PI) }) end)
anim("f3_idle", 8, 140, function(f) return base(3, { f = f, sway = sin(f * 2 * PI) * 0.4, veil = 0.75 + 0.12 * sin(f * 2 * PI) }) end)
anim("f3_cast_stesure", 6, 100, function(_, i, k) return base(3, { f = k * 0.4, veil = 0.8 + ease(k) * 0.55, curl = ease(k) * 0.2 }) end)
anim("f3_act_stesure", 4, 80, function(f) return base(3, { f = f, veil = 1.2 + 0.2 * sin(f * 2 * PI), shake = 1.2, drip = f }) end)
anim("f3_cast_canta", 8, 120, function(_, i, k) return base(3, { f = k * 0.5, veil = 0.8 + ease(k) * 0.4, voice = 0.25 + k * 0.6, hole = 13 - 2 * ease(k) }) end)
anim("f3_act_canta", 8, 95, function(f) return base(3, { f = f, veil = 1.15 + 0.15 * sin(f * 2 * PI), voice = 0.85, hole = 13 + 2.5 * sin(f * 4 * PI), sway = 0.5 * sin(f * 2 * PI) }) end)
anim("f3_spent", 6, 170, function(f) return base(3, { f = 0.1 + 0.03 * sin(f * 2 * PI), veil = 0.5, droop = 0.35, voice = 0.1, sway = 0.25 * sin(f * 2 * PI) }) end)
-- Cambio 1: il raschietto si stacca da solo, lui si chiude, la lama gli passa addosso dall'alto in basso.
anim("trans1", 12, 167, function(_, i, k)
  local c = i < 3 and i / 3 or (i < 10 and 1 or (12 - i) / 3)
  return base(1, { f = k, stick = i < 2, curl = c * 0.75, shake = i < 2 and 1.5 or (i >= 4 and i < 10 and 1.2 or 0), scrape = i < 4 and 0 or min(1, (i - 3) / 6), hole = lerp(11, 13.5, k), form = i > 8 and 2 or 1 })
end)
-- Cambio 2: si arriccia attorno alla lama, la tiene, la spezza; poi gli strati si sollevano e sotto c'è l'oro.
anim("trans2", 16, 157, function(_, i, k)
  local grip = i < 3 and i / 3 or (i < 6 and 1 or max(0, 1 - (i - 6) / 3))
  local open = max(0, min(1, (i - 7) / 7))
  return base(2, { f = k, curl = grip * 0.9, shake = i >= 3 and i <= 6 and 2.6 or 0, veil = ease(open) * 0.8, gold = open, clean = open * 0.35, voice = open * 0.25, form = open > 0.6 and 3 or 2 })
end)
-- Morte: l'inchiostro scivola via, gli uncini si aprono, il foglio si posa contro la parete con le quattro righe intere.
anim("death", 20, 167, function(_, i, k)
  local gone = min(1, i / 9)
  local down = max(0, min(1, (i - 10) / 6))
  return base(3, { f = 0, veil = max(0, 0.8 - i * 0.1), clean = 0.35 + gone * 0.65, drip = i < 10 and i / 5 or nil, voice = 0, hooks = i < 10 and 1 or 0, fall = ease(down), scrape = 1 - gone, droop = i >= 8 and i < 12 and 0.3 or 0, hole = lerp(13, 8, down), sway = (i > 10 and i < 17) and sin((i - 10) * 1.1) * 0.7 or 0 })
end)

local cols = 0
for _, a in ipairs(ANIMS) do cols = max(cols, #a.frames) end
local img = Image(FW * cols, FH * #ANIMS, ColorMode.RGB)
local spr = Sprite(FW, FH, ColorMode.RGB)
local json, n = {}, 0
for r, a in ipairs(ANIMS) do
  local from = n + 1
  for k, im in ipairs(a.frames) do
    n = n + 1
    if n > 1 then spr:newEmptyFrame() end
    spr:newCel(spr.layers[1], n, im)
    spr.frames[n].duration = a.ms / 1000
    img:drawImage(im, Point((k - 1) * FW, (r - 1) * FH))
  end
  spr:newTag(from, n).name = a.name
  json[#json + 1] = string.format('"%s":{"row":%d,"n":%d,"ms":%d}', a.name, r - 1, #a.frames, a.ms)
end
spr:saveAs(ROOT .. "art/aseprite/bosses/palinsesto_gd.aseprite")
spr:close()
img:saveAs(ANIM .. "boss2_palinsesto.png")
local fh = io.open(ANIM .. "boss2_palinsesto.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"still":[0,0,128,112,76],"anims":{%s}}', FW, FH, table.concat(json, ",")))
fh:close()

-- ─── Macchie, gocce, note ───────────────────────────────────────────────

local AZURE = K.ramp { "#0c1c34", "#14406a", "#2478a4", "#6fd6ff", "#b4ecff", "#f4fdff" }
local BLACK = K.ramp { "#05060e", "#0c1024", "#141a34", "#1c2648", "#2c3a68", "#5a6a98" }
local fx = Image(40 * 12, 40, ColorMode.RGB)
local function blot(g, ramp, k, seed, thin)
  g.part()
  for y = -18, 18 do for x = -18, 18 do
    local a = math.atan(y, x)
    local d = sqrt(x * x + y * y)
    local r = 13.6 + 1.1 * sin(a * 3 + seed) + 0.9 * sin(a * 7 + seed * 2)
    if d < r then
      if thin then if (d > r - 2 or (x + y) % 2 == 0) then g.fxp(x, y, { thin[1], thin[2], thin[3], d > r - 2 and 120 or 60 }) end
      else g.set(x, y, ramp, k + 0.2 * max(0, 1 - ((x + 4) ^ 2 + (y + 5) ^ 2) / 20) + (d > r - 2 and 0.12 or 0)) end
    end
  end end
  for q = 0, 5 do
    local a = q * 1.05 + seed + hash(q, seed) * 0.9
    local rr = 16 + 2 * hash(q, seed, 3)
    local x, y = cos(a) * rr, sin(a) * rr
    if thin then g.fxp(x, y, { thin[1], thin[2], thin[3], 110 }) else g.ball { cx = x, cy = y, rx = 1.6 + q % 2, ramp = ramp, k = k } end
  end
end
local function note(g, ramp, k, x, y, s)
  g.limb { x0 = x + 2.4 * s, y0 = y, x1 = x + 2.4 * s, y1 = y - 11 * s, r = 0.9, ramp = ramp, k = k }
  g.limb { x0 = x + 2.4 * s, y0 = y - 11 * s, x1 = x + 6 * s, y1 = y - 7 * s, r0 = 1.4, r1 = 0.7, ramp = ramp, k = k }
  g.ball { cx = x, cy = y, rx = 3.4 * s, ry = 2.7 * s, ramp = ramp, k = k }
end
for i = 0, 11 do
  local g = K.canvas(40, 40, { ox = 20, oy = 20, amp = 0.4 })
  if i < 2 then blot(g, BLACK, 0.34, i * 2.1)
  elseif i < 4 then blot(g, nil, 0, (i - 2) * 2.1, K.col "#8a93b8")
  elseif i == 4 then blot(g, GOLD, 0.5, 0.7)
  elseif i < 7 then
    local r = i == 5 and BLACK or GOLD
    g.ball { cx = 0, cy = 2, rx = 4, ry = 4.6, ramp = r, k = 0.16 } g.limb { x0 = 0, y0 = 0, x1 = 0, y1 = -9, r0 = 3.4, r1 = 0.6, ramp = r, k = 0.16, same = true }
  elseif i < 9 then note(g, AZURE, i == 8 and 0.26 or 0.08, 0, 4, 1.15)
  elseif i == 9 then note(g, GOLD, 0.14, 0, 2, 0.9)
  elseif i == 10 then
    -- La nota che scende: testa tonda, oro fuori e rosa dentro.
    g.ball { cx = 0, cy = 0, rx = 4.2, ry = 3.6, ramp = GOLD, k = 0.16 } g.px(-1, 0, "#ff5a7a") g.px(0, 0, "#ff5a7a") g.px(-1, 1, "#ff5a7a") g.px(0, 1, "#ff5a7a") g.px(1, 0, "#ff5a7a") g.px(1, -1, "#ffb0c0")
  else
    for q = -1, 1 do for d = -4, 4 do g.px(q * 3 + d * 0.5, d, d < 0 and "#f3e4bd" or "#b4a080") end end
  end
  fx:drawImage(g.image(), Point(i * 40, 0))
end
fx:saveAs(ANIM .. "palinsesto_fx.png")

-- ─── Parole ─────────────────────────────────────────────────────────────

local words = Image(120, 24 * 12, ColorMode.RGB)
for q = 0, 11 do
  local seed, faint = q % 6 + 1, q > 5
  local g = K.canvas(120, 24, { ox = 0, oy = 12, amp = 0.35, rim = "#ff5a7a", outline = not faint })
  local x = 5
  local c = 0
  while x < 112 do
    c = c + 1
    local h, w = hash(c, seed, 1), 5 + floor(hash(c, seed, 2) * 5)
    if faint then
      for i = 0, w - 1 do for j = -5, 5 do
        local on = (i < 2 and (h > 0.3 or j > -2)) or (abs(j) == 5 and h > 0.5) or (j == 0) or (i > w - 3 and j > -1)
        if on and (i + j) % 2 == 0 then g.fxp(x + i, j, { 138, 147, 184, 110 }) end
      end end
    else
      local y0 = h > 0.72 and -10 or -5
      local y1 = h < 0.2 and 10 or 5
      g.limb { x0 = x + 1.5, y0 = y0, x1 = x + 1, y1 = y1, r0 = 1.7, r1 = 1.4, ramp = BLACK, k = 0.3 }
      if h > 0.35 then g.limb { x0 = x + 1, y0 = -4, x1 = x + w - 1, y1 = -5 + h * 2, r = 1.2, ramp = BLACK, k = 0.36, same = true } end
      if h > 0.15 then g.limb { x0 = x + w - 2, y0 = -4, x1 = x + w - 1.5, y1 = 5, r = 1.6, ramp = BLACK, k = 0.3, same = true } end
      if h < 0.55 then g.limb { x0 = x + 1, y0 = 5, x1 = x + w - 1, y1 = 5, r = 1.1, ramp = BLACK, k = 0.2, same = true } end
    end
    x = x + w + (hash(c, seed, 5) > 0.82 and 7 or 3)
  end
  local im = g.image()
  if not faint then
    -- Il contorno è rosa: è inchiostro che ferisce.
    local pc = app.pixelColor
    for it in im:pixels() do local v = it() if pc.rgbaA(v) > 0 and pc.rgbaR(v) == 8 and pc.rgbaG(v) == 10 and pc.rgbaB(v) == 20 then it(pc.rgba(255, 90, 122, 255)) end end
  end
  words:drawImage(im, Point(0, q * 24))
end
words:saveAs(ANIM .. "palinsesto_words.png")

local sc = Image(56 * 4, 56, ColorMode.RGB)
for i = 0, 3 do
  local g = K.canvas(56, 56, { ox = 28, oy = 28, amp = 0.4 })
  if i < 2 then scraper(g, 6, 0, 1, 1, nil, i == 0 and 0 or 0.25) elseif i == 2 then scraper(g, -4, 0, 1, 1, "blade") else scraper(g, 14, 0, 1, 1, "handle", 0.3) end
  sc:drawImage(g.image(), Point(i * 56, 0))
end
sc:saveAs(ANIM .. "palinsesto_scraper.png")
return #ANIMS .. " animazioni del Palinsesto, foglio " .. img.width .. "x" .. img.height
