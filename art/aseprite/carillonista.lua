-- Il Carillonista (docs/plan/boss-redesign.md §21), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- Un omino a molla: gamba di acciaio, giacca di legno laccato, testa di porcellana, una grande chiave nella schiena. È un solido
-- vero, proiettato punto per punto: gira su se stesso, si schiaccia sulla molla, si apre lo sportello sul petto.
-- Celle 72×80: x = 0 al centro, y = 0 il pavimento sotto di lui, 10 px sotto. Due forme: 1 intero, 2 con la guancia crepata,
-- la chiave piegata e una molla che esce dal fianco.
-- Esce: art/aseprite/bosses/carillonista_gd.aseprite, godot/assets/anim/mini_carillonista.png + .json
--       godot/assets/anim/carillonista_fx.png  24×24 ×4: due note di metallo, una molla, un dente del pettine

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local sin, cos, abs, floor, max, min, sqrt, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.sqrt, math.pi
local hash, lerp, smooth = K.hash, K.lerp, K.smooth
local FW, FH, FOOT = 72, 80, 10
local LACQ = K.ramp { "#1a0c10", "#3a1416", "#64201e", "#943026", "#c44a34", "#e07a50", "#f4b888" }
local PORC = K.ramp { "#3a2c30", "#6c5654", "#a48c7e", "#d0bca4", "#ecdcc2", "#faf0da", "#fffbec" }
local BRASS = K.ramp { "#1c1410", "#46301c", "#7c5626", "#b08034", "#dcae50", "#f6d888", "#fff4cc" }
local STEEL = K.ramp { "#0a0c12", "#1c222a", "#38424c", "#5c6a74", "#8a9aa2", "#bccacc", "#f0f6f0" }
local BLUEW = K.ramp { "#0c0e14", "#181c26", "#262e3c", "#3a4456", "#566276", "#7e8a9a", "#b0bac2" }
local DARK = K.ramp { "#080a14", "#0c0c14", "#14121a", "#201a20", "#2e2428" }
local HAIR = K.HAIR
local pc = app.pixelColor
local SE, CE = 0.42, 0.907

local function spot(x, y, z) return x + FW / 2, y * SE - z * CE + FH - FOOT end

-- o: yaw (0 di fronte, π di schiena), lean (di lato), nod (avanti), sq (molla: 1 intera), lift, key (angolo), l / r = mani
--    {fuori, avanti, su} dalla spalla, door (0–1), form, eyes ("o" aperti, "c" chiusi, "x" sbarrati, "s" socchiusi), head (gira),
--    tilt (testa di lato), droop (il filo pende), dangle (gambe in aria)
local function man(o)
  local g = { z = {}, r = {}, v = {}, m = {}, c = {} }
  local form = o.form or 1
  local yaw, lean, nod = o.yaw or 0, o.lean or 0, o.nod or 0
  local cy, sy, cl, sl, cn, sn = cos(yaw), sin(yaw), cos(lean), sin(lean), cos(nod), sin(nod)
  local L = max(4, 13 * (o.sq or 1))
  local lift = o.lift or 0
  -- Il corpo pende dal fondo della molla.
  local function rot(x, y, z)
    y, z = cn * y + sn * z, -sn * y + cn * z
    x, z = cl * x + sl * z, -sl * x + cl * z
    return cy * x - sy * y, sy * x + cy * y, z
  end
  local function put(x, y, z, nx, ny, nz, ramp, dv, mat, flat)
    x, y, z = rot(x, y, z)
    nx, ny, nz = rot(nx, ny, nz)
    z = z + lift
    if z < -0.5 then return end
    local X, Y = spot(x, y, z)
    X, Y = floor(X), floor(Y)
    if X < 0 or Y < 0 or X >= FW or Y >= FH then return end
    local d = y * CE + z * SE
    local k = Y * FW + X
    if g.z[k] and g.z[k] >= d then return end
    local X2, Y2, Z2 = nx, ny * SE - nz * CE, ny * CE + nz * SE
    if Z2 < -0.12 then return end
    g.z[k], g.m[k], g.r[k] = d, mat, ramp
    g.v[k] = K.light(X2, Y2, max(0, Z2)) * 0.88 + 0.02 + (dv or 0)
  end
  local function ball(x, y, z, r, ramp, dv, mat, sz)
    local n = max(5, floor(r * 5))
    for i = 0, n do for j = 0, n * 2 do
      local a, b = i / n * PI, j / n * PI
      local nx, ny, nz = sin(a) * cos(b), sin(a) * sin(b), cos(a)
      put(x + nx * r, y + ny * r, z + nz * r * (sz or 1), nx, ny, nz, ramp, dv, mat)
    end end
  end
  local function rod(a, b, r, ramp, dv, mat)
    local q = sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
    for i = 0, floor(q / 0.8) do local k = i / max(1, floor(q / 0.8)) ball(lerp(a[1], b[1], k), lerp(a[2], b[2], k), lerp(a[3], b[3], k), r, ramp, dv, mat) end
  end
  -- Solido di rotazione; paint(a, t) → scala, luce, in fuori; a = 0 davanti.
  local function turn(z0, z1, w, paint, mat)
    local n = floor((z1 - z0) / 0.4)
    for i = 0, n do
      local t = i / n
      local r = w(t)
      local slope = (w(min(1, t + 0.05)) - w(max(0, t - 0.05))) / ((z1 - z0) * 0.1)
      for j = 0, 119 do
        local a = j / 120 * 2 * PI
        local ramp, dv, out = paint(K.wrap(a), t)
        if ramp then put(sin(a) * (r + (out or 0)), cos(a) * (r + (out or 0)), z0 + (z1 - z0) * t, sin(a), cos(a), -slope, ramp, dv, mat) end
      end
    end
  end
  local function lid(z, r, ramp, dv, mat)
    for i = -r * 2.4, r * 2.4 do for j = -r * 2.4, r * 2.4 do
      local x, y = i / 2.4, j / 2.4
      if x * x + y * y < r * r then put(x, y, z, 0, 0, 1, ramp, dv, mat) end
    end end
  end

  -- La molla: spire d'acciaio, su un piede di legno.
  lid(1.6, 6, BLUEW, 0.1, 1)
  turn(0, 1.6, function() return 6 end, function() return BLUEW, 0.02 end, 1)
  local n = 170
  for i = 0, n do
    local k = i / n
    local a = k * 2 * PI * 4.25 + 0.6
    ball(cos(a) * 4.4, sin(a) * 4.4, 2 + (L - 2) * k, 1.05, STEEL, 0.12, 2)
  end
  -- Giacca: legno laccato, falde, risvolti, due file di bottoni, cintura d'ottone.
  local BW = K.curve { { 0, 8.8 }, { 0.28, 7.2 }, { 0.45, 6.6 }, { 0.8, 7.6 }, { 1, 5.6 } }
  local door = o.door or 0
  turn(L, L + 17, BW, function(a, t)
    local dv = (hash(floor(a * 6), floor(t * 22), 3) - 0.5) * 0.08
    -- Scrostature: sotto il rosso torna il legno.
    if hash(floor(a * 3.4), floor(t * 8), 5 + form) > (form == 2 and 0.84 or 0.92) then return K.WOOD, 0.1 + dv end
    if t < 0.1 then return BRASS, 0.02, 0.4 end
    if t > 0.36 and t < 0.46 then return (abs(a) < 0.3 and BRASS or BLUEW), (abs(a) < 0.3 and 0.22 or 0.02), 0.5 end
    if door > 0 and abs(a) < 0.72 and t > 0.48 and t < 0.86 then
      -- Dentro: il pettine, e una luce calda.
      if t > 0.6 and t < 0.76 and floor((a + 2) * 9) % 2 == 0 then return BRASS, 0.2 * door, -1.2 end
      return DARK, 0.1, -2
    end
    if abs(a) < 0.62 and t > 0.48 and t < 0.92 then
      if abs(abs(a) - 0.36) < 0.13 and floor(t * 17) % 3 == 0 then return BRASS, 0.3, 0.6 end
      if abs(a) < 0.05 then return LACQ, -0.3 end
      return PORC, -0.08 + dv
    end
    if abs(abs(a) - 0.66) < 0.09 and t > 0.46 then return BRASS, 0.05, 0.2 end
    if t < 0.36 and abs(a) < 0.07 or abs(abs(a) - PI) < 0.08 and t < 0.36 then return LACQ, -0.34 end
    return LACQ, 0.06 + dv
  end, 3)
  lid(L + 17, 5.6, LACQ, 0, 3)
  if door > 0 then
    -- L'anta, aperta di lato.
    for i = 0, 18 do for j = 0, 18 do
      local q = i / 18 * 6 * door
      put(-5 - q * 0.8, 5.6 + q * 0.75, L + 8.4 + j / 18 * 6.4, 0.6, 0.8, 0, LACQ, (i < 2 or i > 16 or j < 2 or j > 16) and 0.2 or 0, 4)
    end end
  end
  -- Spalline d'ottone e braccia: bacchette con le mani di porcellana.
  local SH = L + 14.5
  for s = -1, 1, 2 do
    ball(s * 7.6, 0, SH, 2.7, BRASS, 0.08, 5, 0.7)
    for i = -1, 1 do ball(s * 9, i * 1.4, SH - 2, 0.7, BRASS, 0.2, 5) end
    local h = (s < 0 and o.l or s > 0 and o.r) or { 2.5, 2, -8 }
    local hx, hy, hz = s * (8 + h[1]), h[2], SH + h[3]
    local ex, ey, ez = s * (9.6 + h[1] * 0.5), h[2] * 0.4 - 1.2, SH + h[3] * 0.5 - 0.6
    rod({ s * 8.2, 0, SH }, { ex, ey, ez }, 1.7, LACQ, 0.02, 6)
    rod({ ex, ey, ez }, { hx, hy, hz }, 1.5, LACQ, 0.06, 6)
    ball(hx, hy, hz, 2, PORC, 0.06, 7)
  end
  -- Testa di porcellana, capelli dipinti, berretto da banda.
  local turnh, tilt = o.head or 0, o.tilt or 0
  local HZ = L + 24
  local eyes = o.eyes or "o"
  local R = 7.2
  for i = 0, 60 do for j = 0, 119 do
    local a, b = i / 60 * PI, j / 60 * PI
    local nx, ny, nz = sin(a) * sin(b), sin(a) * cos(b), cos(a)
    local u, v = K.wrap(b) * sin(a) * R, nz * R
    local ramp, dv, mat = PORC, 0.06, 8
    if v > 3.4 and ny < 0.55 or ny < -0.05 and v > -3.4 then ramp, dv = HAIR, (sin(b * 14) > 0.3 and 0.1 or 0) end
    -- Gira e s'inclina sul collo.
    local x, y, z = nx, ny, nz
    x, y = cos(turnh) * x + sin(turnh) * y, -sin(turnh) * x + cos(turnh) * y
    x, z = cos(tilt) * x + sin(tilt) * z, -sin(tilt) * x + cos(tilt) * z
    put(x * R, y * R, HZ + z * R * 0.96, x, y, z, ramp, dv, mat)
  end end
  local hx, hz = sin(tilt), cos(tilt)
  local function hat(a, r, h) return sin(a) * r * hz + hx * h, cos(a) * r, HZ + hz * h - sin(a) * r * hx end
  for i = 0, 14 do for j = 0, 99 do
    local a, h = j / 100 * 2 * PI, 5 + i / 14 * 4.6
    local r = 5.9 - i * 0.06
    local x, y, z = hat(a, r, h)
    put(x, y, z, sin(a), cos(a), 0.1, i < 4 and BRASS or LACQ, i < 4 and 0.1 or 0.02, 9)
  end end
  for i = 0, 10 do for j = 0, 60 do
    local a, r = j / 60 * 2 * PI, i / 10 * 5.2
    local x, y, z = hat(a, r, 9.8)
    put(x, y, z, 0, 0, 1, LACQ, i > 8 and 0.14 or -0.02, 9)
    -- La visiera.
    a, r = (j / 60 - 0.5) * 2, 5.4 + i / 10 * 1.7
    x, y, z = hat(a, r, 5.3 - i * 0.05)
    put(x, y, z, 0, 0.3, 0.95, DARK, 0.4, 10)
  end end
  -- Il filo spezzato, che sale: come se qualcuno lo tenesse ancora.
  local droop = o.droop or 0
  for i = 0, 26 do
    local k = i / 26
    ball(hx * 10 + sin(k * 7 + (o.wind or 0)) * 1.4 * k + droop * k * k * 9, 0, HZ + 9.6 + k * 11 * (1 - droop * 1.1 * k), 0.62, STEEL, 0.3, 11)
  end
  -- La chiave: gambo, due ali a cuore. Nella seconda forma è piegata.
  local ka = o.key or 0
  local kz = L + 9.5
  local bend = form == 2 and 0.32 or 0
  rod({ 0, -6, kz }, { 0, -11, kz - bend * 6 }, 1.2, BRASS, 0.1, 12)
  for s = -1, 1, 2 do for i = 0, 30 do
    local a = i / 30 * 2 * PI
    local px, pz = s * (4.9 + cos(a) * 3.7), sin(a) * 3.5
    ball(cos(ka) * px - sin(ka) * pz, -12.4 - bend * pz * 0.5, kz - bend * 8 + sin(ka) * px + cos(ka) * pz, 1.15, BRASS, 0.12, 12)
  end end
  if form == 2 then
    for i = 0, 40 do
      local k = i / 40
      local a = k * 2 * PI * 2.6
      ball(7 + k * 5.4, 2 + cos(a) * 1.9, L + 6 + sin(a) * 1.9 - k * k * 2.4, 0.7, STEEL, 0.2, 13)
    end
  end

  -- Il viso, pixel per pixel: segue la testa, sparisce quando si volta.
  local face = {}
  local function mark(u, v, list)
    local b = u / R
    local c = sqrt(max(0, 1 - (v / R) ^ 2))
    local x, y, z = sin(b) * c, cos(b) * c, v / R
    x, y = cos(turnh) * x + sin(turnh) * y, -sin(turnh) * x + cos(turnh) * y
    x, z = cos(tilt) * x + sin(tilt) * z, -sin(tilt) * x + cos(tilt) * z
    local nx, ny, nz = rot(x, y, z)
    if ny * CE + nz * SE < 0.3 then return end
    local px, py, pz = rot(x * R, y * R, HZ + z * R * 0.96)
    local X, Y = spot(px, py, pz + lift)
    X, Y = floor(X), floor(Y)
    for _, q in ipairs(list) do
      local k = (Y + q[2]) * FW + X + q[1]
      if g.m[k] == 8 then face[k] = K.col(q[3]) end
    end
  end
  local E1, WH, CH, MO = "#1c1218", "#fffbec", "#d8705a", "#8c2e28"
  for s = -1, 1, 2 do
    mark(s * 4.9, -2.6, { { 0, 0, CH }, { s > 0 and -1 or 1, 0, CH } })
    if eyes == "c" then mark(s * 2.9, 0, { { -1, 0, E1 }, { 0, 1, E1 }, { 1, 0, E1 } })
    elseif eyes == "s" then mark(s * 2.9, 0, { { 0, 0, E1 }, { s, 0, E1 }, { 0, 1, E1 } })
    elseif eyes == "x" then mark(s * 2.9, 0.4, { { 0, -1, WH }, { 0, 0, E1 }, { 0, 1, WH }, { -1, 0, WH }, { 1, 0, WH } })
    else mark(s * 2.9, 0.4, { { 0, -1, WH }, { 1, -1, E1 }, { 0, 0, E1 }, { 1, 0, E1 }, { 0, 1, E1 }, { 1, 1, E1 } }) end
  end
  mark(0, -4, eyes == "x" and { { 0, 0, MO }, { 0, 1, MO } } or { { 0, 0, MO }, { -1, 0, MO }, { 1, 0, MO } })
  if form == 2 then mark(3.4, 2.4, { { 0, 0, E1 }, { 1, 1, E1 }, { 1, 2, E1 }, { 2, 3, E1 }, { 1, 4, E1 }, { 2, 4, E1 } }) end

  local img = Image(FW, FH, ColorMode.RGB)
  local function has(x, y) return x >= 0 and y >= 0 and x < FW and y < FH and g.r[y * FW + x] end
  for y = 0, FH - 1 do for x = 0, FW - 1 do
    local k = y * FW + x
    if face[k] then
      local c = face[k]
      img:drawPixel(x, y, pc.rgba(c[1], c[2], c[3], 255))
    elseif g.r[k] then
      local v = g.v[k]
      local function edge(j) return g.m[j] and g.m[j] ~= g.m[k] and g.z[j] > g.z[k] + 1 end
      if edge(k - 1) or edge(k + 1) or edge(k - FW) or edge(k + FW) then v = v - 0.24 end
      if not has(x, y - 1) or not has(x - 1, y) then v = v + 0.1 end
      local c = K.shade(g.r[k], max(0, min(1, v)), x + 64, y + 64, 0.28)
      img:drawPixel(x, y, pc.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), 255))
    elseif has(x - 1, y) or has(x + 1, y) or has(x, y - 1) or has(x, y + 1) then
      img:drawPixel(x, y, pc.rgba(8, 10, 20, 255))
    end
  end end
  return img
end

-- ─── Animazioni ─────────────────────────────────────────────────────────

local ANIMS = {}
local function add(name, n, ms, fn)
  local a = { name = name, frames = {}, ms = ms }
  for i = 0, n - 1 do
    local o = fn(i, n > 1 and i / (n - 1) or 0)
    o.form = o.form or tonumber(name:match("^f(%d)")) or 2
    a.frames[#a.frames + 1] = man(o)
  end
  ANIMS[#ANIMS + 1] = a
end
local function wave(i, n, p) return sin(i / n * 2 * PI + (p or 0)) end
-- Il braccio che batte il tempo: una posa per nota.
local BEAT = { { 6, 4, 6 }, { 8, 5, 0 }, { 3, 7, 3 }, { 7, 3, 9 }, { 9, 4, 3 }, { 4, 7, -1 }, { 8, 4, 7 }, { 2, 6, 11 } }
for form = 1, 2 do
  local p = "f" .. form .. "_"
  local t = form == 2 and 0.1 or 0
  -- Le due ali tornano uguali a mezzo giro: la chiave fa π in un ciclo.
  add(p .. "idle", 6, 130, function(i) local w = wave(i, 6) return { yaw = 0.42, sq = 1 + w * 0.05, key = i / 6 * PI, tilt = t + w * 0.03, l = { 2.5, 2, -8 + w * 0.6 }, r = { 2.5, 2, -8 - w * 0.6 }, wind = i } end)
  add(p .. "passo", 6, 34, function(i, k)
    local h = sin(k * PI)
    return { yaw = 0.62, sq = i == 0 and 0.6 or i == 5 and 0.7 or 1.12, lift = h * 7, lean = (form == 2 and 0.14 or 0.08) * h, key = i / 6 * PI, tilt = t, l = { 4 + h * 4, 0, -7 + h * 7 }, r = { 4 + h * 4, 0, -7 + h * 7 }, wind = i }
  end)
  -- Si dà la carica: mostra la schiena, una mano sulla chiave.
  add(p .. "carica", 8, 70, function(i)
    local w = wave(i, 8)
    return { yaw = PI - 0.5, sq = 0.86 + 0.06 * w, key = i / 8 * PI, lean = w * 0.05, tilt = t, l = { -4 + w * 2, -9, -4 - w * 2 }, r = { 4, 1, -7 }, wind = i }
  end)
  -- Suona: di schiena, davanti al suo rullo, dirige.
  add(p .. "suona", 8, 100, function(i)
    local a, b = BEAT[i + 1], BEAT[(i + 4) % 8 + 1]
    return { yaw = PI + 0.3 * (i % 2 == 0 and 1 or -1), sq = i % 2 == 0 and 1.06 or 0.9, key = i / 8 * PI * 2, lean = (i % 2 == 0 and 0.06 or -0.06), tilt = t + (i % 2 == 0 and 0.08 or -0.08), l = b, r = a, wind = i }
  end)
  add(p .. "sportello", 6, 80, function(i, k)
    local q = smooth(0, 0.6, k)
    return { yaw = 0.2, sq = 1 - 0.1 * q, nod = -0.08 * q, door = q, key = i / 6 * PI, tilt = t, eyes = i > 3 and "c" or "o", l = { 3 + 5 * q, 3, -7 + 6 * q }, r = { 3 + 5 * q, 3, -7 + 6 * q }, wind = i }
  end)
  add(p .. "lancia", 4, 62, function(i) return { yaw = 0.2, sq = ({ 0.75, 1.15, 1.05, 0.95 })[i + 1], door = 1, nod = ({ -0.1, 0.1, 0.04, 0 })[i + 1], key = i / 4 * PI, tilt = t, eyes = "c", l = { 8, 3, -1 }, r = { 8, 3, -1 }, wind = i } end)
  add(p .. "schiaccia", 4, 60, function(i, k) return { yaw = 0.42, sq = 0.9 - 0.62 * smooth(0, 1, k), nod = 0.1 * k, key = k * 1.2, tilt = t, eyes = "s", l = { 6, 1, -7 + k * 2 }, r = { 6, 1, -7 + k * 2 }, wind = i } end)
  add(p .. "vola", 3, 50, function(i) return { yaw = 0.42 + (form == 2 and i * 0.3 or 0), sq = 1.4 - i * 0.05, lift = 1, key = i / 3 * PI, tilt = t, eyes = "x", l = { 7, 0, 7 + i % 2 }, r = { 7, 0, 8 - i % 2 }, wind = i } end)
  add(p .. "atterra", 4, 60, function(i, k) return { yaw = 0.42, sq = ({ 0.3, 0.45, 1.1, 1 })[i + 1], key = k, tilt = t, eyes = i < 2 and "c" or "o", l = { 8 - 5 * k, 2, -3 - 4 * k }, r = { 8 - 5 * k, 2, -3 - 4 * k }, wind = i } end)
  -- Scarico: la molla cede piano, la testa ciondola.
  add(p .. "scarico", 6, 140, function(i) local w = wave(i, 6) return { yaw = 0.3, sq = 0.62 + w * 0.05, nod = 0.24, lean = 0.05 * w, key = 0.5, tilt = t + 0.24 + w * 0.05, eyes = "s", l = { 1.5, 5 + w, -10 }, r = { 1.5, 5 - w, -10 }, droop = 0.55, wind = w } end)
  -- Inceppato: la chiave trema e scatta indietro, lui con lei.
  add(p .. "inceppato", 6, 60, function(i) local s = i % 2 == 0 and 1 or -1 return { yaw = 0.42 + s * 0.12, sq = 0.8 + s * 0.06, lean = s * 0.09, key = 0.5 + s * 0.22, tilt = -s * 0.2, eyes = "x", l = { 7, 1, s * 3 }, r = { 7, 1, -s * 3 }, wind = i } end)
end
-- Cambio: guarda il rullo caduto, si volta, gira la chiave dalla parte sbagliata, si crepa.
add("trans", 14, 107, function(i)
  if i < 4 then return { form = 1, yaw = PI - 0.3 * i, sq = i == 0 and 0.5 or 1, key = 0.3, eyes = "x", l = { 7, 2, 8 - i * 2 }, r = { 7, 2, 8 - i * 2 }, wind = i } end
  if i < 10 then local s = i % 2 == 0 and 1 or -1 return { form = i < 7 and 1 or 2, yaw = PI - 0.6, sq = 0.8 + s * 0.05, key = -(i - 4) / 6 * PI * 1.5, lean = -0.1 + s * 0.05, l = { -4 + s, -9, -4 }, r = { -4 - s, -9, -4 }, tilt = s * 0.08, wind = i } end
  local q = (i - 9) / 4
  return { yaw = lerp(PI - 0.6, 0.42, smooth(0, 1, q)), sq = 0.8 + 0.25 * q, key = -i, tilt = 0.1 + 0.2 * (1 - q), eyes = "x", l = { 6, 2, -6 + 4 * q }, r = { 6, 2, -6 + 4 * q }, wind = i }
end)
-- Addio: la chiave gira a vuoto; dirige sempre più piano (una posa per nota), poi la mano resta alzata ad aspettare l'ottava.
add("addio", 8, 100, function(i)
  local q = i / 7
  local a = BEAT[i + 1]
  return { yaw = 0.24, sq = 1 - 0.2 * q, key = i * 0.7, tilt = 0.1 + 0.05 * wave(i, 2), eyes = i > 4 and "s" or "o", l = { 2.5, 3, -9 }, r = { a[1] * (1 - q * 0.3), a[2], a[3] * (1 - q * 0.4) }, droop = q * 0.5, wind = i }
end)
add("aspetta", 4, 260, function(i) local w = wave(i, 4) return { yaw = 0.24, sq = 0.8 + w * 0.012, key = 0.5, tilt = 0.14, eyes = "o", l = { 2.5, 3, -9 }, r = { 5, 5, 9 + w * 0.5 }, droop = 0.5, wind = w } end)
add("posa", 8, 110, function(_, k) local q = smooth(0, 1, k) return { yaw = 0.24, sq = 0.8 - 0.26 * q, nod = 0.2 * q, key = 0.5, tilt = 0.14 + 0.12 * q, eyes = k > 0.5 and "c" or "s", l = { 2.5 - q, 3 + 2 * q, -9 }, r = { 5 - 3.5 * q, 5, 9 - 19 * q }, droop = 0.5 + 0.35 * q } end)

-- ─── Foglio ─────────────────────────────────────────────────────────────

local cols = 0
for _, a in ipairs(ANIMS) do cols = max(cols, #a.frames) end
local img = Image(FW * cols, FH * #ANIMS, ColorMode.RGB)
local json = {}
local spr = Sprite(FW, FH, ColorMode.RGB)
local n = 0
for r, a in ipairs(ANIMS) do
  local from = n + 1
  for k, im in ipairs(a.frames) do
    n = n + 1
    if n > 1 then spr:newEmptyFrame() end
    spr:newCel(spr.layers[1], n, im)
    spr.frames[n].duration = a.ms / 1000
    img:drawImage(im, Point((k - 1) * FW, (r - 1) * FH))
  end
  local tag = spr:newTag(from, n)
  tag.name = a.name
  json[#json + 1] = string.format('"%s":{"row":%d,"n":%d,"ms":%d}', a.name, r - 1, #a.frames, a.ms)
end
spr:saveAs(ROOT .. "art/aseprite/bosses/carillonista_gd.aseprite")
spr:close()
img:saveAs(ANIM .. "mini_carillonista.png")
local fh = io.open(ANIM .. "mini_carillonista.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"foot":%d,"anims":{%s}}', FW, FH, FH - FOOT, table.concat(json, ",")))
fh:close()

-- ─── Note di metallo, molla, dente ──────────────────────────────────────

local out = Image(24 * 4, 24, ColorMode.RGB)
for i = 0, 1 do
  local g = K.canvas(24, 24, { ox = 12, oy = 14, amp = 0.3 })
  local function stem(x, y0, y1) for y = y0, y1 do g.set(x, y, BRASS, 0.8) g.set(x + 1, y, BRASS, 0.42) end end
  if i == 0 then
    stem(2, -9, 2)
    for k = 0, 5 do g.set(4 + k // 2, -8 + k, BRASS, 0.7) g.set(3 + k // 2, -8 + k, BRASS, 0.86) end
    g.ball { cx = 0, cy = 3, rx = 3.6, ry = 2.8, ramp = BRASS, k = 0.12 }
  else
    stem(-3, -7, 3) stem(5, -8, 2)
    for x = -3, 6 do for y = 0, 2 do g.set(x, -8 + y - (x > 1 and 1 or 0), BRASS, 0.86 - y * 0.2) end end
    g.ball { cx = -5, cy = 4, rx = 3, ry = 2.4, ramp = BRASS, k = 0.12 }
    g.ball { cx = 3, cy = 3, rx = 3, ry = 2.4, ramp = BRASS, k = 0.12 }
  end
  out:drawImage(g.image(), Point(i * 24, 0))
end
local g = K.canvas(24, 24, { ox = 12, oy = 12, amp = 0.3 })
for i = 0, 60 do local k = i / 60 local a = k * 20 local x, y = -8 + k * 16, sin(a) * 4 g.set(floor(x), floor(y), STEEL, cos(a) > 0 and 0.8 or 0.4) g.set(floor(x), floor(y) + 1, STEEL, 0.3) end
out:drawImage(g.image(), Point(48, 0))
g = K.canvas(24, 24, { ox = 12, oy = 2, amp = 0.3 })
for y = 0, 14 do for x = -2, 1 do g.set(x, y, STEEL, 0.75 - (x + 2) * 0.14 - y * 0.015) end end
out:drawImage(g.image(), Point(72, 0))
out:saveAs(ANIM .. "carillonista_fx.png")
return #ANIMS .. " animazioni del Carillonista, foglio " .. img.width .. "x" .. img.height .. ", fotogrammi " .. n
