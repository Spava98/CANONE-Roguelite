-- I due mini-boss della Navata (docs/plan/navata-art.md §9): sagrestano e cantoria, disegno 48×48 in celle 64×60.
--   aseprite-live → run_lua: return dofile("C:/Users/loren/Desktop/RogueLite/art/aseprite/navata_minibosses.lua")
-- Stesso stile dei nemici rifatti (navata_enemies.lua) e dell'Organaro: luce dall'alto a sinistra, 5 toni,
-- contorno #080a14 sul corpo, strato fx senza contorno. Rivolti a destra.
-- Per ora: f1_idle, f1_spent, f2_idle, f2_spent, trans1, death. Le pose dei gesti (cast_/act_) arrivano dopo
-- la scheda dei mini-boss della sessione dei boss. Telegrafi e proiettili non sono qui (boss_view.gd / fx).
-- Esce: godot/assets/anim/mini_<id>.png (una riga per animazione) + mini_<id>.json
--       {"w","h","foot","anims":{"<nome>":{"row","n","ms"}}}, letto come boss2_organaro.json.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local W, H, FOOT = 64, 60, 58
local OUTLINE = Color { r = 8, g = 10, b = 20, a = 255 }
local GLOW = "#fff0b0"

-- ─── Colori e tela (come navata_enemies.lua) ────────────────────────────

local function hex(s)
  if type(s) ~= "string" then return s end
  local n = tonumber(s:sub(2, 7), 16)
  local a = #s >= 9 and tonumber(s:sub(8, 9), 16) or 255
  return Color { r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255, a = a }
end
local function mix(a, b, k)
  return Color { r = a.red + (b.red - a.red) * k, g = a.green + (b.green - a.green) * k, b = a.blue + (b.blue - a.blue) * k, a = a.alpha }
end
local DEEP, WARM = hex("#1a1030"), hex("#fff4d0")
local function tone(col, k)
  local c = hex(col)
  if k < 0 then return mix(c, DEEP, math.min(0.85, -k * 0.27)) end
  if k > 0 then return mix(c, WARM, math.min(0.9, k * 0.3)) end
  return c
end
local function hash(a, b) local h = math.sin(a * 127.1 + b * 311.7) * 43758.5453 return h - math.floor(h) end

local function canvas()
  local g = { body = {}, fx = {} }
  local function put(t, x, y, col)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    if x >= 0 and y >= 0 and x < W and y < H then t[y * W + x] = hex(col) end
  end
  function g.px(x, y, col) put(g.body, x, y, col) end
  function g.fxp(x, y, col) put(g.fx, x, y, col) end
  function g.rect(x, y, w, h, col, fx)
    for yy = math.floor(y + 0.5), math.floor(y + h + 0.5) - 1 do
      for xx = math.floor(x + 0.5), math.floor(x + w + 0.5) - 1 do put(fx and g.fx or g.body, xx, yy, col) end
    end
  end
  function g.line(x0, y0, x1, y1, col, fx)
    local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
    for i = 0, n do
      local x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
      if fx then g.fxp(x, y, col) else g.px(x, y, col) end
    end
  end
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
  function g.ellipse(cx, cy, rx, ry, col, fx)
    for y = -ry, ry do for x = -rx, rx do
      if (x * x) / (rx * rx + 0.3) + (y * y) / (ry * ry + 0.3) <= 1 then
        if fx then g.fxp(cx + x, cy + y, col) else g.px(cx + x, cy + y, col) end
      end
    end end
  end
  function g.ring(cx, cy, rx, ry, col)
    local n = math.floor((rx + ry) * 4)
    for i = 0, n - 1 do
      local a = i / n * math.pi * 2
      g.fxp(cx + math.cos(a) * rx, cy + math.sin(a) * ry, col)
    end
  end
  -- Tonaca: dalle spalle (sy) all'orlo (hy), larghezza da ws a wh, pieghe verticali, `torn` = orlo strappato.
  function g.gown(cx, sy, hy, ws, wh, col, torn)
    for y = sy, hy do
      local t = (y - sy) / math.max(1, hy - sy)
      local w = math.floor(ws + (wh - ws) * t + 0.5)
      local x0 = cx - math.floor(w / 2)
      for i = 0, w - 1 do
        local u = i / math.max(1, w - 1)
        local k = (u < 0.16 and 1) or (u < 0.55 and 0) or (u < 0.82 and -1) or -2
        if (i % 5 == 2) and t > 0.25 then k = k - 1 end
        if y >= hy - 1 then k = k - 1 end
        if not (torn and y >= hy - 2 and hash(i, y) > 0.6) then g.px(x0 + i, y, tone(col, k)) end
      end
    end
  end
  function g.image()
    local img = Image(W, H, ColorMode.RGB)
    local function solid(x, y)
      if x < 0 or y < 0 or x >= W or y >= H then return false end
      return g.body[y * W + x] ~= nil
    end
    for y = 0, H - 1 do for x = 0, W - 1 do
      if solid(x, y) then img:drawPixel(x, y, g.body[y * W + x])
      elseif solid(x - 1, y) or solid(x + 1, y) or solid(x, y - 1) or solid(x, y + 1) then img:drawPixel(x, y, OUTLINE) end
    end end
    for i, c in pairs(g.fx) do
      local x, y = i % W, i // W
      local under = Color(img:getPixel(x, y))
      if c.alpha >= 255 or under.alpha == 0 then img:drawPixel(x, y, c)
      else img:drawPixel(x, y, mix(under, c, c.alpha / 255)) end
    end
    return img
  end
  return g
end

-- ─── Sagrestano ─────────────────────────────────────────────────────────
-- Vecchio sagrestano curvo: tonaca nera-viola, stola lilla (#b08ad8, il suo colore di gioco), testa calva col
-- naso lungo, mazzo di chiavi alla cintura, aspersorio d'ottone come bastone. Forma 2: fradicio, orlo strappato,
-- alghe sulla spalla, occhi lilla accesi, l'aspersorio che gocciola.

local SG_ROBE, SG_STOLE, SG_SKIN = "#2e2840", "#b08ad8", "#d8c8b8"
local SG_HAIR, SG_IRON, SG_BRASS = "#c8c8d0", "#8a8aa0", "#c8a050"
local SG_EYE2, ALG, DROP = "#e8c8ff", "#4aa86a", "#bff4ff"

-- o: form, sink (si abbassa), lean / headDy (testa), keys (oscillazione delle chiavi), eyes,
--    staff ({x, y, piede} del pomo dell'aspersorio) o nil, kneel (in ginocchio), drip (fase delle gocce)
-- Gesti: dx (sposta tutto il corpo), noBelt (le chiavi non sono alla cintura), hand {x, y} (mano destra libera)
--    con item "bunch" / "bell" / "bigkey" e itemA (angolo o inclinazione), lance {x0, y0, x1, y1, hx, hy} (asta
--    tenuta come una lancia: dal fondo al pomo, mano in hx, hy).
local KEY = "#d8b860"

-- Il mazzo: anello d'ottone e tre chiavi che pendono verso `a` (radianti, 0 = giù).
local function bunch(g, x, y, a)
  g.ring(x, y, 3, 3, KEY); g.ring(x, y, 2, 2, tone(KEY, -1))
  for k = -1, 1 do
    local b = a + k * 0.45
    local x1, y1 = x + math.sin(b) * 8, y + math.cos(b) * 8
    g.line(x + math.sin(b) * 2, y + math.cos(b) * 2, x1, y1, tone(KEY, k == -1 and 1 or 0), true)
    g.fxp(x1 + math.cos(b), y1 - math.sin(b), tone(KEY, -1))
  end
end

-- Campanello della sagrestia: manico corto, campana d'ottone svasata, batacchio; `t` = inclinazione (-1, 0, 1).
local function bell(g, x, y, t)
  t = t or 0
  g.rect(x - 1, y - 4, 2, 3, "#5a3a20")
  for r = 0, 5 do
    local w = 3 + r
    local ox = math.floor(t * r * 0.5 + 0.5)
    for i = -w // 2, w - w // 2 - 1 do g.px(x + i + ox, y - 1 + r, tone(SG_BRASS, (i < 0) and 1 or ((i > w // 2 - 2) and -1 or 0))) end
  end
  g.rect(x + t * 3, y + 5, 2, 2, "#3a2a10")
end

-- Chiave grande: anello all'impugnatura (x, y), fusto lungo 9 verso `a` (0 = su), ingegno a scalini in punta.
local function bigkey(g, x, y, a)
  local dx, dy = math.sin(a), -math.cos(a)
  g.ring(x, y, 2, 2, KEY); g.ring(x, y, 1, 1, tone(KEY, 1))
  local x1, y1 = x + dx * 11, y + dy * 11
  g.line(x + dx * 2, y + dy * 2, x1, y1, KEY)
  g.line(x + dx * 2 + 0.6 * -dy, y + dy * 2 + 0.6 * dx, x1 + 0.6 * -dy, y1 + 0.6 * dx, tone(KEY, -1))
  for k = 0, 2 do
    local px, py = x1 - dx * k * 1.5, y1 - dy * k * 1.5
    g.line(px, py, px + -dy * (k == 1 and 2 or 3), py + dx * (k == 1 and 2 or 3), tone(KEY, -1))
  end
end

local function sagrestano(g, o)
  local cx = 30 + (o.dx or 0)
  local sink = o.sink or 0
  local sy = 20 + sink
  local f2 = o.form == 2
  if not o.kneel then g.rect(cx - 7, 57, 6, 2, "#14121c"); g.rect(cx + 1, 57, 6, 2, "#14121c") end
  -- Asta dell'aspersorio (dietro la mano).
  local st = o.staff
  if st then
    g.line(st[1], st[2] + 3, st[1] + (st[3] or 0), 57, tone(SG_BRASS, -1))
    g.line(st[1] + 1, st[2] + 3, st[1] + 1 + (st[3] or 0), 57, tone(SG_BRASS, 0))
    -- Mano occupata: l'asta è appoggiata dietro la schiena, il pomo spunta oltre la spalla.
    if o.hand then
      g.sphere(st[1] + 1, st[2], 3, SG_BRASS)
      g.px(st[1], st[2], "#3a2a10"); g.px(st[1] + 2, st[2] + 1, "#3a2a10")
    end
  end
  -- Tonaca e gobba.
  g.gown(cx, sy + 2, 57, 14, o.kneel and 28 or 22, SG_ROBE, f2)
  g.ellipse(cx - 4, sy + 4, 9, 6, SG_ROBE)
  g.ellipse(cx - 6, sy + 2, 5, 3, tone(SG_ROBE, 1))
  g.ellipse(cx - 7, sy + 1, 2, 1, tone(SG_ROBE, 2))
  -- Stola lilla con le frange.
  for _, sx in ipairs({ cx + 1, cx + 6 }) do
    local len = math.max(4, 30 - sink)
    g.rect(sx, sy + 3, 3, len, f2 and tone(SG_STOLE, -1) or SG_STOLE)
    g.rect(sx + 2, sy + 3, 1, len, tone(SG_STOLE, -2))
    for k = 0, 2 do g.px(sx + k, sy + 3 + len, tone(SG_STOLE, 1)) end
  end
  if f2 then g.line(cx - 9, sy, cx - 4, sy + 5, ALG); g.line(cx - 6, sy - 1, cx - 7, sy + 6, ALG) end
  -- Chiavi alla cintura.
  -- Mazzo di chiavi: anello e tre chiavi corte e grosse, strette insieme, che dondolano.
  local kx, ky = cx - 7, 40 + sink // 2
  if not o.noBelt then g.ring(kx, ky, 2, 2, KEY) end
  local sw = o.keys or 0
  for k = -1, (o.noBelt and -2 or 1) do
    local x0, y0 = kx + k, ky + 2
    local x1, y1 = kx + k * 3 + sw, ky + 7
    g.line(x0, y0, x1, y1, tone(KEY, k == -1 and 1 or 0), true)
    g.fxp(x1 + 1, y1, KEY); g.fxp(x1 + 1, y1 - 1, tone(KEY, -1)); g.fxp(x0, y0 - 1, tone(KEY, 1))
  end
  -- Mano sinistra al petto.
  g.rect(cx - 2, sy + 9, 4, 3, tone(SG_ROBE, -1)); g.rect(cx - 1, sy + 10, 3, 2, SG_SKIN)
  -- Mano destra libera, con quello che tiene. Alzata sopra le spalle passa dietro la testa.
  local hd = o.hand
  local function handArm()
    -- Manica larga 3 px, con il polsino più scuro vicino alla mano.
    for k = 0, 2 do g.line(cx + 7 + k, sy + 2 + k, hd[1] - 1 + k, hd[2] + 1 + k, tone(SG_ROBE, 1 - k)) end
    g.rect(hd[1] - 1, hd[2] - 1, 3, 3, SG_SKIN); g.px(hd[1] + 1, hd[2] + 1, tone(SG_SKIN, -1))
    if o.item == "bunch" then bunch(g, hd[1] + math.sin(o.itemA or 0) * 3, hd[2] + math.cos(o.itemA or 0) * 2, o.itemA or 0)
    elseif o.item == "bell" then bell(g, hd[1], hd[2] + 3, o.itemA)
    elseif o.item == "bigkey" then bigkey(g, hd[1], hd[2] - 2, o.itemA or 0) end
  end
  -- Testa: calva, ciuffi grigi ai lati, naso lungo, sopracciglio folto.
  local hx, hyy = cx + 6 + (o.lean or 0), sy - 6 + (o.headDy or 0)
  g.sphere(hx, hyy, 6, SG_SKIN)
  -- Zucchetto viola scuro, ciuffi grigi sopra l'orecchio, orecchio, naso lungo a uncino, bocca all'ingiù.
  g.ellipse(hx - 1, hyy - 5, 4, 1, tone(SG_ROBE, 1))
  g.rect(hx - 6, hyy - 2, 3, 4, SG_HAIR); g.px(hx - 5, hyy - 3, SG_HAIR); g.px(hx - 7, hyy + 1, SG_HAIR)
  g.rect(hx - 3, hyy, 2, 3, tone(SG_SKIN, -1))
  g.rect(hx + 6, hyy - 1, 2, 3, SG_SKIN); g.rect(hx + 8, hyy, 1, 2, SG_SKIN); g.px(hx + 8, hyy + 2, tone(SG_SKIN, -1))
  g.rect(hx + 1, hyy - 3, 5, 1, SG_HAIR)
  local ey = o.eyes or "open"
  if ey == "closed" then g.rect(hx + 2, hyy - 1, 3, 1, tone(SG_SKIN, -2))
  elseif ey == "glow" or f2 then g.rect(hx + 2, hyy - 2, 3, 2, SG_EYE2); g.px(hx + 3, hyy - 2, "#ffffff"); g.fxp(hx + 5, hyy - 3, GLOW)
  else g.rect(hx + 2, hyy - 2, 3, 2, "#ffffff"); g.rect(hx + 3, hyy - 2, 2, 2, "#14121c") end
  g.rect(hx + 3, hyy + 3, 3, 1, tone(SG_SKIN, -2)); g.px(hx + 2, hyy + 4, tone(SG_SKIN, -2))
  -- Asta tenuta come una lancia, davanti al corpo.
  local L = o.lance
  if L then
    g.line(L[1], L[2], L[3], L[4], tone(SG_BRASS, -1))
    g.line(L[1], L[2] - 1, L[3], L[4] - 1, tone(SG_BRASS, 0))
    g.sphere(L[3] + 1, L[4] - 1, 3, SG_BRASS)
    g.px(L[3] + 2, L[4] - 2, "#3a2a10"); g.px(L[3], L[4], "#3a2a10")
    g.line(cx + 6, sy + 3, L[5], L[6], tone(SG_ROBE, 0))
    g.line(cx + 6, sy + 4, L[5], L[6] + 1, tone(SG_ROBE, -1))
    g.rect(L[5] - 1, L[6] - 1, 3, 3, SG_SKIN)
  end
  if hd then handArm() end
  -- Braccio destro e pomo forato dell'aspersorio.
  if st and not hd then
    g.line(cx + 6, sy + 3, st[1] - 1, st[2] + 6, tone(SG_ROBE, 0))
    g.line(cx + 6, sy + 4, st[1] - 1, st[2] + 7, tone(SG_ROBE, -1))
    g.rect(st[1] - 1, st[2] + 5, 3, 3, SG_SKIN)
    g.sphere(st[1] + 1, st[2], 3, SG_BRASS)
    g.px(st[1], st[2], "#3a2a10"); g.px(st[1] + 2, st[2] + 1, "#3a2a10")
    if f2 then
      local d = o.drip or 0
      g.fxp(st[1] + 1, st[2] + 4 + d % 4, DROP); g.fxp(st[1] + 3, st[2] + 6 + (d + 2) % 4, DROP)
    end
  end
  if f2 then
    local d = o.drip or 0
    g.fxp(cx - 9, 58 - d % 3, DROP); g.fxp(cx + 9, 57 - (d + 1) % 3, DROP)
  end
end

local function sagrestanoAnims()
  local A = {}
  local function anim(name, ms, frames) A[#A + 1] = { name = name, ms = ms, frames = frames } end
  local function frames(n, fn)
    local F = {}
    for i = 1, n do local g = canvas(); fn(g, i); F[#F + 1] = g.image() end
    return F
  end
  for form = 1, 2 do
    -- idle: respiro della gobba, chiavi che dondolano.
    anim("f" .. form .. "_idle", 130, frames(8, function(g, i)
      local b = ({ 0, 0, 1, 1, 1, 0, 0, 0 })[i]
      sagrestano(g, { form = form, sink = b, keys = ({ 0, 1, 1, 0, -1, -1, 0, 0 })[i], staff = { 44, 22 + b }, drip = i })
    end))
    -- spent: appoggiato all'aspersorio, testa giù, fiato corto.
    anim("f" .. form .. "_spent", 140, frames(6, function(g, i)
      local b = 3 + (i % 2)
      sagrestano(g, { form = form, sink = b, lean = 2, headDy = 3, eyes = "closed", staff = { 42, 26 + b, 2 }, drip = i })
      g.fxp(48, 18 + b - i % 3, "#d8e0f0a0"); g.fxp(50, 16 + b - (i + 1) % 3, "#d8e0f0a0")
    end))

    -- lancia: fa roteare il mazzo sopra la spalla, poi lo lancia: braccio avanti, mano vuota.
    anim("f" .. form .. "_cast_lancia", 80, frames(6, function(g, i)
      local a = i * 1.15
      sagrestano(g, { form = form, noBelt = true, hand = { 52, 10 }, item = "bunch", itemA = a, staff = { 15, 24 }, lean = -1, drip = i })
      for k = 1, 4 do
        local b = a - k * 0.4
        g.fxp(52 + math.sin(b) * 11, 10 + math.cos(b) * 5, GLOW .. string.format("%02x", 210 - k * 45))
      end
    end))
    anim("f" .. form .. "_act_lancia", 70, frames(4, function(g, i)
      local hx = ({ 52, 54, 53, 50 })[i]
      local hy = ({ 20, 22, 23, 26 })[i]
      sagrestano(g, { form = form, noBelt = true, hand = { hx, hy }, item = (i == 1) and "bunch" or nil, itemA = -1.4, staff = { 15, 24 }, lean = 2, dx = (i <= 2) and 1 or 0, drip = i })
      if i <= 3 then for k = 0, 2 do g.line(hx - 14 + i * 2, hy - 2 + k * 2, hx - 9 + i * 2, hy - 2 + k * 2, "#d8e8ff80", true) end end
    end))
    -- affonda: abbassa l'asta come una lancia e arretra, poi la spinge avanti.
    anim("f" .. form .. "_cast_affonda", 80, frames(6, function(g, i)
      local dxs = ({ 0, 0, -1, -2, -3, -3 })[i]
      local c = 30 + dxs
      local L = ({ { c + 4, 54, 50, 12, 42, 30 }, { c - 2, 46, 54, 22, 42, 32 }, { c - 8, 38, 54, 30, c + 12, 33 },
        { c - 10, 35, 52, 31, c + 11, 33 }, { c - 11, 35, 51, 31, c + 10, 33 }, { c - 11, 34 + i % 2, 51, 30 + i % 2, c + 10, 33 } })[i]
      sagrestano(g, { form = form, dx = dxs, sink = (i >= 3) and 2 or 0, lean = -1, lance = L, keys = -1, drip = i })
    end))
    anim("f" .. form .. "_act_affonda", 70, frames(4, function(g, i)
      local dxs = ({ 4, 6, 6, 3 })[i]
      local c = 30 + dxs
      sagrestano(g, { form = form, dx = dxs, lean = 2, lance = { c - 4, 33, (i == 4) and 56 or 59, 31, c + 12, 33 }, keys = 2, drip = i })
      if i <= 3 then for k = 0, 3 do g.line(c - 20 + i, 28 + k * 4, c - 12 + i, 28 + k * 4, "#d8e8ff90", true) end end
    end))
    -- suona: alza il campanello della sagrestia, poi lo scuote.
    anim("f" .. form .. "_cast_suona", 80, frames(6, function(g, i)
      local hy = ({ 36, 30, 24, 18, 12, 10 })[i]
      sagrestano(g, { form = form, hand = { 50 + i // 3, hy }, item = "bell", itemA = 0, staff = { 15, 24 }, drip = i })
    end))
    anim("f" .. form .. "_act_suona", 70, frames(4, function(g, i)
      local t = (i % 2 == 1) and -1 or 1
      sagrestano(g, { form = form, hand = { 53 + t, 9 }, item = "bell", itemA = t, staff = { 15, 24 }, lean = 1, drip = i })
      local side = (t < 0) and -1 or 1
      for k = 0, 1 do
        g.fxp(53 + side * (8 + k), 11 + k * 2, GLOW .. "c0"); g.fxp(53 + side * (9 + k), 14 + k * 2, GLOW .. "80")
        g.fxp(53 - side * (7 + k), 10 + k * 3, GLOW .. "60")
      end
    end))
  end
  -- chiude (solo forma 2): alza la chiave grande, poi la gira nell'aria con un lampo.
  anim("f2_cast_chiude", 80, frames(6, function(g, i)
    local hy = ({ 34, 28, 23, 19, 18, 18 })[i]
    sagrestano(g, { form = 2, hand = { 50, hy }, item = "bigkey", itemA = 0, staff = { 15, 24 }, eyes = "glow", drip = i })
    if i >= 4 then g.ring(50, hy - 13, i - 2, i - 2, GLOW .. string.format("%02x", 60 + i * 25)) end
  end))
  anim("f2_act_chiude", 70, frames(4, function(g, i)
    local a = ({ 0.5, 1.1, 1.57, 1.57 })[i]
    sagrestano(g, { form = 2, hand = { 50, 18 }, item = "bigkey", itemA = a, staff = { 15, 24 }, eyes = "glow", lean = 1, drip = i })
    if i == 2 or i == 3 then
      local tx, ty = 50 + math.sin(a) * 11, 16 - math.cos(a) * 11
      g.fxp(tx, ty, "#ffffff")
      for k = 1, (i == 2) and 3 or 2 do
        g.fxp(tx + k, ty, GLOW); g.fxp(tx - k, ty, GLOW); g.fxp(tx, ty + k, GLOW); g.fxp(tx, ty - k, GLOW)
      end
    end
  end))
  -- trans1: in ginocchio, l'acqua sale e lo bagna, si rialza fradicio con gli occhi accesi.
  anim("trans1", 90, frames(10, function(g, i)
    local form = (i >= 7) and 2 or 1
    local sink = ({ 1, 3, 8, 9, 9, 9, 7, 4, 2, 0 })[i]
    sagrestano(g, { form = form, sink = sink, kneel = i >= 3 and i <= 7, eyes = (i >= 7) and "glow" or "closed", keys = (i % 2) * 2 - 1, staff = { 44, 22 + sink }, drip = i })
    if i >= 3 and i <= 8 then
      local r = 8 + (i - 3) * 3
      g.ring(30, 57, r, 2 + (i - 3) // 2, "#bff4ffc0")
      g.ellipse(30, 57, r - 2, 1, "#3f9fc0a0", true)
    end
    if i >= 9 then g.ring(37, 14, 5, 4, GLOW .. "a0") end
  end))
  -- death: cade in ginocchio, poi in avanti; le chiavi e l'aspersorio restano a terra.
  anim("death", 90, frames(10, function(g, i)
    if i <= 5 then
      sagrestano(g, { form = 2, sink = ({ 2, 5, 9, 12, 15 })[i], kneel = i >= 2, lean = i, headDy = i, eyes = "closed", keys = i, staff = (i <= 3) and { 44 + i * 2, 22 + i * 3, i * 2 } or nil })
      if i >= 4 then g.line(40, 57, 56, 54, tone(SG_BRASS, -1)); g.sphere(57, 53, 3, SG_BRASS) end
    else
      local k = i - 6
      g.gown(28, 46 + k, 57, 24, 30, SG_ROBE, true)
      g.rect(30, 47 + k, 3, math.max(1, 10 - k), tone(SG_STOLE, -1))
      if i <= 8 then g.sphere(42, 50 + k, 5, SG_SKIN, 4) end
      g.line(40, 57, 56, 54, tone(SG_BRASS, -1)); g.sphere(57, 53, 3, SG_BRASS)
      g.ring(18, 56, 3, 2, SG_IRON); g.line(20, 57, 24, 57, SG_IRON, true)
      g.ellipse(32, 58, 18, 1, "#3f9fc080", true)
    end
  end))
  return A
end

-- ─── Cantoria ───────────────────────────────────────────────────────────
-- Una cantoria di legno che galleggia a mezz'aria: balconata con tre archi intagliati, un foglio di musica che
-- pende davanti; dietro la balaustra tre coristi spettrali (#7fd6c0, il suo colore di gioco) con la bocca a "O".
-- Forma 2: il legno è spaccato, il corista di sinistra è solo due occhi accesi, gli altri hanno gli occhi chiari.

local CT_WOOD, CT_SPIRIT, CT_PAPER = "#6a4a32", "#7fd6c0", "#e8dcc0"

-- o: form, dy (galleggio), tilt (il lato destro scende), heads {dy1,dy2,dy3}, mouths {m1,m2,m3}, eyes,
--    crack, drop (asse persa), gone {bool,bool,bool} (coristi già svaniti), drip,
--    lit {0..2, 0..2, 0..2} (il corista che canta si accende: viso chiaro, occhi bianchi, alone), notes {{x, y}, ...}

-- Una nota: testa 2×2 e gambo di 3 verso l'alto, verde acqua chiaro, sullo strato fx.
local function note(g, x, y, a)
  local col = "#e8fff8" .. (a or "")
  g.rect(x, y, 3, 2, col, true); g.line(x + 2, y, x + 2, y - 3, col, true); g.fxp(x + 3, y - 3, col); g.fxp(x + 4, y - 2, col)
end

local function cantoria(g, o)
  local dy = o.dy or 0
  local f2 = o.form == 2
  local tilt = o.tilt or 0
  local function ty(x) return math.floor(tilt * (x - 14) / 36 + 0.5) end
  -- Coristi dietro la balaustra.
  local hx = { 21, 32, 43 }
  for k = 1, 3 do
    local hdy = (o.heads and o.heads[k]) or 0
    local x, y = hx[k], 20 + dy + hdy + ty(hx[k])
    if f2 and k == 1 then
      g.fxp(x - 2, y, "#e8fff8"); g.fxp(x + 2, y, "#e8fff8"); g.fxp(x, y - 2, CT_SPIRIT .. "60")
    elseif not (o.gone and o.gone[k]) then
      -- Corista di faccia: tunica, gorgiera bianca a pieghe, viso pallido, occhi vuoti e bocca a "O".
      g.rect(x - 5, y + 5, 11, 5, tone(CT_SPIRIT, -1))
      for j = -4, 4 do g.px(x + j, y + 5, (j % 2 == 0) and "#f4f4f0" or "#c8d0d0"); g.px(x + j, y + 6, (j % 2 == 0) and "#d8dcd8" or "#a8b0b0") end
      local lit = (o.lit and o.lit[k]) or 0
      g.sphere(x, y, 4, (lit > 0) and "#c8fff0" or CT_SPIRIT, 5)
      if lit > 0 then
        g.ring(x, y, 7, 7, GLOW .. ((lit >= 2) and "b0" or "60"))
        if lit >= 2 then g.ring(x, y, 9, 8, GLOW .. "40") end
      end
      local m = (o.mouths and o.mouths[k]) or 1
      if lit > 0 then
        g.rect(x - 2, y - 2, 2, 2, "#ffffff"); g.rect(x + 1, y - 2, 2, 2, "#ffffff")
      elseif o.eyes == "closed" then
        g.rect(x - 2, y - 1, 2, 1, "#123a34"); g.rect(x + 1, y - 1, 2, 1, "#123a34")
      else
        local ec = (f2 or o.eyes == "glow") and "#ffffff" or "#0a2420"
        g.rect(x - 2, y - 2, 2, 2, ec); g.rect(x + 1, y - 2, 2, 2, ec)
      end
      if m > 0 then g.rect(x - 1, y + 1, 3, m + 1, "#0a2420"); g.px(x - 1, y + 1, "#1a4a44")
      else g.rect(x - 1, y + 2, 3, 1, "#0a2420") end
    end
  end
  -- Balaustra: corrimano.
  for x = 13, 51 do
    local yy = 28 + dy + ty(x)
    g.px(x, yy, tone(CT_WOOD, 1)); g.px(x, yy + 1, tone(CT_WOOD, 0)); g.px(x, yy + 2, tone(CT_WOOD, -1))
  end
  -- Pannello davanti con tre archi intagliati.
  for x = 14, 50 do
    local top = 31 + dy + ty(x)
    for y = top, top + 13 do
      local u = (x - 14) / 36
      local k = (u < 0.12 and 1) or (u < 0.6 and 0) or (u < 0.88 and -1) or -2
      if y == top + 13 then k = k - 1 end
      local a = (x - 14) % 12
      if a >= 3 and a <= 9 and y >= top + 3 and y <= top + 11 then
        if y > top + 3 + (math.abs(a - 6) >= 3 and 1 or 0) then k = k - 2 end
      end
      if not (o.drop and x < 22 and y > top + 8) then g.px(x, y, tone(CT_WOOD, k)) end
    end
  end
  -- Mensola sotto, a cuneo.
  for y = 0, 6 do
    local w = 18 - y * 2
    for x = 0, w - 1 do g.px(32 - w // 2 + x, 45 + dy + y + ty(32), tone(CT_WOOD, (x < 3) and 0 or -1)) end
  end
  -- Foglio di musica che pende davanti, con qualche nota.
  local px0, py0 = 29, 33 + dy + ty(29)
  g.rect(px0, py0, 7, 10, CT_PAPER); g.rect(px0 + 6, py0, 1, 10, tone(CT_PAPER, -1))
  for k = 0, 2 do g.rect(px0 + 1, py0 + 2 + k * 3, 5, 1, tone(CT_PAPER, -2)) end
  g.px(px0 + 2, py0 + 1, "#3a2a20"); g.px(px0 + 4, py0 + 4, "#3a2a20"); g.px(px0 + 3, py0 + 7, "#3a2a20")
  if f2 or o.crack then
    g.line(40, 31 + dy + ty(40), 44, 44 + dy + ty(44), "#1a1010")
    g.line(18, 33 + dy + ty(18), 21, 40 + dy + ty(21), "#1a1010")
  end
  -- Gocce che cadono dalla mensola.
  local d = o.drip or 0
  g.fxp(30, 53 + dy + d % 5, "#bff4ff"); g.fxp(35, 52 + dy + (d + 2) % 5, "#bff4ffa0")
  for _, n in ipairs(o.notes or {}) do note(g, n[1], n[2], n[3]) end
end

local function cantoriaAnims()
  local A = {}
  local function anim(name, ms, frames) A[#A + 1] = { name = name, ms = ms, frames = frames } end
  local function frames(n, fn)
    local F = {}
    for i = 1, n do local g = canvas(); fn(g, i); F[#F + 1] = g.image() end
    return F
  end
  for form = 1, 2 do
    -- idle: galleggia, i tre coristi cantano sfasati.
    anim("f" .. form .. "_idle", 130, frames(8, function(g, i)
      local b = ({ 0, -1, -1, -2, -2, -1, -1, 0 })[i]
      local function h(k) return ({ 0, -1, -1, 0 })[((i + k * 2) % 4) + 1] end
      local function m(k) return (((i + k) // 2) % 2 == 0) and 2 or 1 end
      cantoria(g, { form = form, dy = b, heads = { h(0), h(1), h(2) }, mouths = { m(0), m(1), m(2) }, drip = i })
    end))
    -- spent: inclinata in avanti, i coristi accasciati con gli occhi chiusi.
    anim("f" .. form .. "_spent", 140, frames(6, function(g, i)
      cantoria(g, { form = form, dy = 2 + (i % 2), tilt = 3, heads = { 4, 3, 4 }, mouths = { 0, 0, 0 }, eyes = "closed", drip = i })
    end))
  end
  -- Gesti: sx / cx / dx = canta il corista di quel lato, tutti = cantano tutti quelli rimasti (forma 2: niente sx).
  -- cast: chi canta si accende, alza la testa e apre la bocca; act: canta, le note escono verso il suo lato.
  local HX = { 21, 32, 43 }
  local DIR = { { -1, -0.6 }, { 0, -1 }, { 1, -0.6 } }
  for form = 1, 2 do
    local voices = (form == 1) and { { "sx", { 1 } }, { "cx", { 2 } }, { "dx", { 3 } }, { "tutti", { 1, 2, 3 } } }
      or { { "cx", { 2 } }, { "dx", { 3 } }, { "tutti", { 2, 3 } } }
    for _, v in ipairs(voices) do
      local who = {}
      for _, k in ipairs(v[2]) do who[k] = true end
      anim("f" .. form .. "_cast_" .. v[1], 80, frames(6, function(g, i)
        local lit, heads, mouths = {}, {}, {}
        for k = 1, 3 do
          if who[k] then
            lit[k] = (i >= 4) and 2 or ((i >= 2) and 1 or 0)
            heads[k] = -math.min(2, i // 2)
            mouths[k] = ({ 1, 1, 2, 2, 3, 3 })[i]
          else lit[k], heads[k], mouths[k] = 0, 1, 0 end
        end
        cantoria(g, { form = form, dy = -1, lit = lit, heads = heads, mouths = mouths, drip = i })
      end))
      anim("f" .. form .. "_act_" .. v[1], 70, frames(4, function(g, i)
        local lit, heads, mouths, notes = {}, {}, {}, {}
        for k = 1, 3 do
          if who[k] then
            lit[k], heads[k], mouths[k] = 2, -2 - (i % 2), 3
            local mx, my = HX[k], 22 - 2 - (i % 2)
            for j = 1, i do
              local t = (j - 1) * 5 + 9
              notes[#notes + 1] = { math.floor(mx + DIR[k][1] * t + ((j % 2 == 0) and 1 or -1)), math.floor(my + DIR[k][2] * t * 0.9), (j == i) and "" or "b0" }
            end
          else lit[k], heads[k], mouths[k] = 0, 1, 0 end
        end
        cantoria(g, { form = form, dy = -2, lit = lit, heads = heads, mouths = mouths, notes = notes, drip = i })
      end))
    end
  end
  -- trans1: trema, il legno si spacca, un'asse cade, il corista di sinistra si spegne, gli altri si accendono.
  anim("trans1", 90, frames(10, function(g, i)
    local sh = (i % 2 == 0) and 1 or -1
    local form = (i >= 7) and 2 or 1
    cantoria(g, { form = form, dy = (i <= 6) and sh or -1, crack = i >= 4, drop = i >= 5, heads = { -2, -2, -2 }, mouths = { 2, 2, 2 }, eyes = (i >= 7) and "glow" or "open", drip = i })
    if i >= 5 and i <= 8 then
      local fy = 44 + (i - 5) * 4
      g.rect(14, fy, 8, 2, CT_WOOD, true); g.rect(14, fy, 8, 1, tone(CT_WOOD, 1), true)
    end
    if i >= 7 then for k = 0, 2 do g.ring(32 + (k - 1) * 11, 20, 6, 5, GLOW .. "60") end end
  end))
  -- death: i coristi salgono e svaniscono, la balconata cade e si rompe a terra.
  anim("death", 90, frames(10, function(g, i)
    if i <= 5 then
      cantoria(g, { form = 2, dy = (i - 1) * 3, tilt = i, crack = true, drop = true, heads = { -i * 2, -i * 2, -i * 2 }, mouths = { 2, 2, 2 }, eyes = "glow", gone = { i >= 3, i >= 4, i >= 5 }, drip = i })
      for k = 1, 3 do if i >= k + 2 then g.ellipse(21 + (k - 1) * 11, 14 - i * 2, 3, 3, CT_SPIRIT .. "60", true) end end
    else
      local k = i - 6
      g.rect(12, 54, 16, 3, CT_WOOD); g.rect(12, 54, 16, 1, tone(CT_WOOD, 1))
      g.rect(30, 55, 20, 3, tone(CT_WOOD, -1)); g.rect(30, 55, 20, 1, CT_WOOD)
      g.line(20, 51, 28, 53, tone(CT_WOOD, 0)); g.line(44, 50, 50, 54, tone(CT_WOOD, -1))
      g.rect(33, 52, 6, 3, CT_PAPER)
      if k <= 1 then g.ellipse(32, 46 - k * 4, 3, 2, CT_SPIRIT .. "50", true) end
      g.ellipse(32, 58, 20, 1, "#3f9fc070", true)
    end
  end))
  return A
end

-- ─── Uscita ─────────────────────────────────────────────────────────────

local function export(id, A)
  local cols = 0
  for _, a in ipairs(A) do cols = math.max(cols, #a.frames) end
  local sheet = Image(W * cols, H * #A, ColorMode.RGB)
  local index = { w = W, h = H, foot = FOOT, anims = {} }
  for r, a in ipairs(A) do
    for i, img in ipairs(a.frames) do sheet:drawImage(img, Point((i - 1) * W, (r - 1) * H)) end
    index.anims[a.name] = { row = r - 1, n = #a.frames, ms = a.ms }
  end
  sheet:saveAs(ROOT .. "godot/assets/anim/mini_" .. id .. ".png")
  local f = io.open(ROOT .. "godot/assets/anim/mini_" .. id .. ".json", "w")
  f:write(json.encode(index))
  f:close()
  return #A
end

local n1 = export("sagrestano", sagrestanoAnims())
local n2 = export("cantoria", cantoriaAnims())
return "mini-boss: sagrestano " .. n1 .. " animazioni, cantoria " .. n2 .. " animazioni"
