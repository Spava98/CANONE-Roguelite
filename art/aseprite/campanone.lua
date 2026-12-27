-- Il Campanone (docs/plan/boss-redesign.md §19), con la resa «lume». In Aseprite: dofile di questo file, o --script.
-- La campana è un solido vero, proiettato punto per punto: può pendere, rotolare, piantarsi e girarsi senza cambiare forma.
-- Celle 112×128: x = 0 al centro, y = 0 il pavimento sotto di lei, 16 px sotto. Il suo centro, appesa, sta a y = −29.
-- Tre forme: 1 intera, 2 crepata col ceppo spezzato, 3 crepata fino in cima.
-- Esce: art/aseprite/bosses/campanone_gd.aseprite, godot/assets/anim/boss2_campanone.png + .json
--       nel json, per ogni fotogramma: `m` bocca e verso (x, y, dx, dy, si vede), `l` `r` capi del ceppo (per le catene),
--       `c` la crepa di ogni anello di fusione, `g` l'arco davanti di ogni anello (view/campanone_view.gd li incrina e li accende)
--       godot/assets/anim/campanone_tongue.png  64×64 ×16 versi: il battaglio nella bocca; sotto, intero (in volo e piantato)

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ANIM = ROOT .. "godot/assets/anim/"
local K = dofile(ROOT .. "art/aseprite/lume_kit.lua")
local sin, cos, abs, floor, max, min, sqrt, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.sqrt, math.pi
local hash, lerp, smooth = K.hash, K.lerp, K.smooth
local FW, FH, FOOT = 112, 128, 16
local BRONZE = K.ramp { "#120c10", "#241816", "#3e2a20", "#5e402c", "#865c3e", "#b98455", "#e2b47c", "#fbe6bc" }
local BEAM = K.ramp { "#120c10", "#2a201e", "#4a372e", "#6e5240", "#94704f", "#b8925f", "#e0c08a" }
local IRON = K.ramp { "#0a0c12", "#181c24", "#2c333c", "#48525c", "#6c7880", "#9aa6aa", "#d4dcd8" }
local VERD = K.VERD
local pc = app.pixelColor
-- Vista di tre quarti dall'alto, come i personaggi.
local SE, CE = 0.36, 0.933
local HT, MID, LIP = 54, 27, 36
local OUTER = K.curve { { 0, 8 }, { 0.07, 15 }, { 0.2, 19 }, { 0.46, 21.5 }, { 0.7, 26 }, { 0.88, 32 }, { 1, LIP } }
local RINGS = { 7, 13.5, 20, 26.5, 33, 39.5, 46 }
-- Dove corre la crepa, all'altezza s.
local function rift(s) return 1.95 + 0.2 * sin(s * 0.42) + ({ 0.07, -0.05, 0.1, -0.09, 0.03, -0.1 })[floor(s / 3.4) % 6 + 1] end

local function canvas()
  return { z = {}, r = {}, v = {}, c = {}, top = -1e9 }
end
-- Un punto (x a destra, y verso chi guarda, z in su) con la sua normale.
local function put(g, x, y, z, nx, ny, nz, ramp, dv, flat)
  if g.floor and z < 0 then return end
  local X, Y = floor(x + FW / 2), floor(y * SE - z * CE + g.dy + FH - FOOT)
  if X < 0 or Y < 0 or X >= FW or Y >= FH then return end
  local d = y * CE + z * SE
  local k = Y * FW + X
  if g.z[k] and g.z[k] >= d then return end
  local sx, sy, sz = nx, ny * SE - nz * CE, ny * CE + nz * SE
  if sz < -0.15 then return end
  g.z[k] = d
  if flat then g.c[k] = flat return end
  g.c[k] = nil
  local l = K.light(sx, sy, max(0, sz))
  -- Una striscia di luce netta, il resto resta scuro: è bronzo, non terracotta.
  if ramp == BRONZE then l = l * 0.82 + 0.06 + (l > 0.72 and 0.16 or 0) end
  g.r[k], g.v[k] = ramp, l + dv
end

-- o: a = inclinazione dall'alto, p = verso in cui pende, yaw = giro su se stessa, sink = quanto è affondata, hang = appesa,
--    crack 0–1, cold 0–1 luce nella crepa, broken = ceppo spezzato, form
local function bell(o)
  local g = canvas()
  local a, p, yaw = o.a or 0, o.p or 0, o.yaw or 0
  local sa, ca, sp, cp = sin(a), cos(a), sin(p), cos(p)
  local D = { sa * cp, sa * sp, ca }
  local U = { ca * cp, ca * sp, -sa }
  local V = { -sp, cp, 0 }
  local function at(s, f, r)
    local q = f - p + yaw
    local u, v = cos(q) * r, sin(q) * r
    s = s - MID
    return U[1] * u + V[1] * v + D[1] * s, U[2] * u + V[2] * v + D[2] * s, U[3] * u + V[3] * v + D[3] * s, cos(q), sin(q)
  end
  local zc = 29 / CE
  if not o.hang then
    -- A terra: si appoggia sul punto più basso.
    local lo = 0
    for i = 0, 40 do
      local _, _, z = at(HT, i / 40 * 2 * PI, LIP) lo = min(lo, z)
      _, _, z = at(-9, i / 40 * 2 * PI, 9) lo = min(lo, z)
    end
    zc = -lo - (o.sink or 0)
    g.floor = true
  end
  g.dy = o.dy or 0
  local crack = o.crack or 0
  local function side(s, r0, r1, inner)
    local t = s / HT
    local r = r0
    local slope = (r1 - r0) / 0.45
    local n = sqrt(1 + slope * slope)
    local step = 0.44 / max(3, r)
    local f = 0
    while f < 2 * PI do
      local x, y, z, c, q = at(s, f, r)
      local sg = inner and -1 or 1
      local nx = sg * (U[1] * c + V[1] * q - D[1] * slope) / n
      local ny = sg * (U[2] * c + V[2] * q - D[2] * slope) / n
      local nz = sg * (U[3] * c + V[3] * q - D[3] * slope) / n
      if inner then
        put(g, x, y, z + zc, nx, ny, nz, BRONZE, -0.36 - 0.3 * (1 - t))
      else
        local ramp, dv = BRONZE, 0.02
        for _, k in ipairs(RINGS) do
          local e = s - k
          if e > -1.5 and e <= -0.5 then dv = -0.15 elseif abs(e) <= 0.6 then dv = 0.13 end
        end
        if t > 0.93 then dv = 0.16 elseif t > 0.9 then dv = -0.2 end
        -- Una fascia di lettere consumate, e il verderame che cola dagli anelli.
        if s > 34.6 and s < 38 and hash(floor(f * 11), floor(s), 3) > 0.52 then dv = dv - 0.18 end
        local drip = hash(floor(f * 7), 5)
        if drip > 0.66 and ((s - 0.5) % 6.5) > 6.5 * (1.6 - drip) and hash(floor(f * 20), floor(s * 1.5), 8) > 0.35 then ramp, dv = VERD, dv - 0.02 end
        put(g, x, y, z + zc, nx, ny, nz, ramp, dv)
      end
      f = f + step
    end
  end
  local s = 0
  while s <= HT do
    side(s, OUTER(s / HT), OUTER(min(1, (s + 0.45) / HT)))
    if s > 6 then side(s, OUTER(s / HT) - 3, OUTER(min(1, (s + 0.45) / HT)) - 3, true) end
    s = s + 0.45
  end
  -- Il labbro, e il fondo buio.
  for r = LIP - 3, LIP, 0.4 do
    local f = 0
    while f < 2 * PI do
      local x, y, z = at(HT, f, r)
      put(g, x, y, z + zc, D[1], D[2], D[3], BRONZE, 0.1 + (r > LIP - 1 and 0.12 or 0))
      f = f + 0.44 / r
    end
  end
  for r = 0, 16, 0.5 do local f = 0 while f < 2 * PI do local x, y, z = at(7, f, r) put(g, x, y, z + zc, D[1], D[2], D[3], IRON, -0.7) f = f + 0.45 / max(1, r) end end
  for r = 0, 10, 0.4 do local f = 0 while f < 2 * PI do local x, y, z = at(0, f, r) put(g, x, y, z + zc, -D[1], -D[2], -D[3], BRONZE, -0.05) f = f + 0.42 / max(1, r) end end
  -- Il ceppo di legno sotto la corona, con due staffe di ferro.
  local yq = yaw - p
  local A = { U[1] * cos(yq) + V[1] * sin(yq), U[2] * cos(yq) + V[2] * sin(yq), U[3] * cos(yq) + V[3] * sin(yq) }
  local B = { -U[1] * sin(yq) + V[1] * cos(yq), -U[2] * sin(yq) + V[2] * cos(yq), -U[3] * sin(yq) + V[3] * cos(yq) }
  local L0, L1 = -29, o.broken and 13 or 29
  local function box(u, v, h, n, dv)
    if o.broken and u > L1 - 5 * hash(floor(v), floor(h), 2) then return end
    local ramp = BEAM
    dv = dv + (hash(floor(u / 5), floor(h + v), 4) - 0.5) * 0.14
    if abs(abs(u) - 15) < 1.6 or abs(u) > 26 then ramp, dv = IRON, 0.12 end
    local x = A[1] * u + B[1] * v + D[1] * (h - MID)
    local y = A[2] * u + B[2] * v + D[2] * (h - MID)
    local z = A[3] * u + B[3] * v + D[3] * (h - MID)
    put(g, x, y, z + zc, n[1], n[2], n[3], ramp, dv)
  end
  local function neg(q) return { -q[1], -q[2], -q[3] } end
  for u = L0, L1, 0.45 do
    for h = -9, -1, 0.45 do box(u, 4.5, h, B, 0) box(u, -4.5, h, neg(B), 0) end
    for v = -4.5, 4.5, 0.45 do box(u, v, -1, D, 0.06) box(u, v, -9, neg(D), -0.06) end
  end
  for v = -4.5, 4.5, 0.45 do for h = -9, -1, 0.45 do box(L0, v, h, neg(A), 0) if not o.broken then box(L1, v, h, A, 0) end end end

  -- La crepa: dal labbro in giù, una linea sola, più larga in alto. Buia sui bordi, luce fredda dentro.
  if crack > 0 then
    local s0 = HT * (1 - crack)
    local core = K.mix("#0b0d14", "#d4e2e4", o.cold or 0.75)
    for pass = 1, 2 do
      local s = s0
      while s <= HT do
        local wide = 0.4 + 1.5 * (s - s0) / (HT - s0)
        local R = s >= HT - 0.6 and LIP - 1 or OUTER(s / HT) + 0.4
        for q = -wide - 1, wide + 1, 0.5 do
          if (pass == 1) or abs(q) <= wide * 0.6 then
            local x, y, z = at(s, rift(s) + q / R, R)
            z = z + zc
            local X, Y = floor(x + FW / 2), floor(y * SE - z * CE + g.dy + FH - FOOT)
            local k = Y * FW + X
            if g.z[k] and y * CE + z * SE > g.z[k] - 1.2 then g.c[k] = pass == 1 and K.col("#10131a") or core end
          end
        end
        s = s + 0.3
      end
    end
  end

  -- ── Immagine
  local img = Image(FW, FH, ColorMode.RGB)
  local function solid(x, y) return x >= 0 and y >= 0 and x < FW and y < FH and g.z[y * FW + x] ~= nil end
  local function dot(x, y, c) img:drawPixel(x, y, pc.rgba(floor(c[1] + 0.5), floor(c[2] + 0.5), floor(c[3] + 0.5), 255)) end
  for y = 0, FH - 1 do for x = 0, FW - 1 do
    local k = y * FW + x
    if g.z[k] then
      local c = g.c[k]
      if not c then
        local v = g.v[k]
        local r, u, d = solid(x + 1, y), solid(x, y - 1), solid(x, y + 1)
        -- Dove una parte passa davanti a un'altra, quella dietro si scurisce.
        local z = g.z[k]
        for _, q in ipairs { r and k + 1 or k, x > 0 and g.z[k - 1] and k - 1 or k, u and k - FW or k, d and k + FW or k } do if g.z[q] > z + 5 then v = v - 0.18 break end end
        c = K.shade(g.r[k], v, x, y, 0.4)
        if not r and v > 0.1 then c = K.mix(c, "#7f93a0", 0.4) elseif not u and v > 0.4 then c = K.mix(c, "#ffe9a0", 0.24) end
      end
      dot(x, y, c)
    elseif solid(x - 1, y) or solid(x + 1, y) or solid(x, y - 1) or solid(x, y + 1) then
      dot(x, y, K.col(K.INK))
    end
  end end
  if g.floor and (o.sink or 0) > 3 then
    -- Schegge di pavimento sollevate attorno a dove è piantata.
    for i = 0, 13 do
      local q = i / 14 * 2 * PI
      local X, Y = floor(FW / 2 + cos(q) * 23 + 0.5), floor(FH - FOOT + sin(q) * 9 + 0.5)
      if sin(q) > -0.3 then for j = 0, 2 + floor(hash(i, 3) * 4) do for w = 0, 3 - j // 3 do dot(X + w - 1, Y - j, K.col(j > 1 and "#64544a" or w == 0 and "#5c666c" or "#2a2220")) end end end
    end
  end

  -- ── Punti per la vista
  local function scr(x, y, z) return floor(x + 0.5), floor(y * SE - (z + zc) * CE + g.dy + 0.5), y * CE + (z + zc) * SE end
  local function seen(X, Y, d) local q = g.z[(Y + FH - FOOT) * FW + X + FW // 2] return q and d > q - 2.5 end
  local mx, my = scr(at(HT - 3, 0, 0))
  local bx, by = D[1], D[2] * SE - D[3] * CE
  local face = D[2] * CE + D[3] * SE
  local lx, ly = scr(A[1] * -27 + D[1] * (-5 - MID), A[2] * -27 + D[2] * (-5 - MID), A[3] * -27 + D[3] * (-5 - MID))
  local ru = o.broken and 10 or 27
  local rx, ry = scr(A[1] * ru + D[1] * (-5 - MID), A[2] * ru + D[2] * (-5 - MID), A[3] * ru + D[3] * (-5 - MID))
  local cr, gl = {}, {}
  for i, s in ipairs(RINGS) do
    local pts, arc = {}, {}
    local f0 = ({ 1.0, 2.3, 1.45, 0.7, 2.55, 1.2, 0.85 })[i]
    for j = -4, 4 do
      -- Una saetta che attraversa l'anello, dall'alto in basso.
      local s1 = max(1, min(HT, s + j * 1.05))
      local bend = ({ -2.2, 0.4, -0.8, 1.6, 0, 1.2, -1.4, 0.6, 2 })[j + 5] * (i % 2 == 0 and 1 or -1)
      local X, Y, d = scr(at(s1, f0 + bend / OUTER(s1 / HT), OUTER(s1 / HT) + 0.3))
      if seen(X, Y, d) then pts[#pts + 1] = X .. "," .. Y end
    end
    for j = 0, 30 do
      local X, Y, d = scr(at(s + 0.2, -PI / 2 + p - yaw + j / 30 * 2 * PI, OUTER(s / HT) + 0.3))
      if seen(X, Y, d) then arc[#arc + 1] = X .. "," .. Y end
    end
    cr[i], gl[i] = "[" .. table.concat(pts, ",") .. "]", "[" .. table.concat(arc, ",") .. "]"
  end
  local meta = string.format('{"m":[%d,%d,%.2f,%.2f,%.2f],"l":[%d,%d],"r":[%d,%d],"c":[%s],"g":[%s]}', mx, my, bx, by, face, lx, ly, rx, ry, table.concat(cr, ","), table.concat(gl, ","))
  return img, meta
end

local ANIMS = {}
local function add(name, n, ms, fn)
  local a = { name = name, ms = ms, frames = {}, at = {} }
  for i = 0, n - 1 do a.frames[i + 1], a.at[i + 1] = bell(fn(i, i / max(1, n - 1))) end
  ANIMS[#ANIMS + 1] = a
end
local function shake(i, k) return (hash(i, 3) - 0.5) * 2 * k end
local LAY, LP = 1.12, 0.42

add("f1_tilt", 13, 100, function(i) return { a = (i - 6) / 6 * 1.35, hang = true } end)
-- Fase 2: sul bordo.
add("f2_idle", 8, 140, function(i) local q = i / 8 * 2 * PI return { a = LAY + 0.05 * sin(q), p = LP + 0.07 * cos(q), crack = 0.55, broken = true, cold = 0.7 + 0.2 * sin(q) } end)
add("f2_rotola", 12, 40, function(i) local q = i / 12 * 2 * PI return { a = LAY + 0.06, p = LP + q, yaw = q * 0.5, crack = 0.55, broken = true } end)
add("f2_suona", 8, 60, function(i) return { a = ({ 1.12, 0.96, 0.78, 0.62, 0.52, 0.12, 0.3, 0.46 })[i + 1], p = LP, crack = 0.55, broken = true, cold = i == 5 and 1 or 0.75 } end)
add("f2_pianta", 5, 80, function(i, k) return { a = lerp(LAY, 0, smooth(0, 0.8, k)), p = LP, sink = 7 * smooth(0.6, 1, k), crack = 0.55, broken = true } end)
add("f2_giorni", 7, 100, function(i) return { a = (i % 2 == 0 and 0.05 or -0.05), sink = 7 + i * 0.7, crack = 0.55, broken = true, cold = 1 } end)
add("f2_conficcata", 6, 130, function(i) return { a = 0.07 * sin(i / 6 * 2 * PI), sink = 12, crack = 0.55, broken = true, cold = 0.45 } end)
add("f2_incastrata", 6, 80, function(i) return { a = 2.25 + 0.07 * sin(i / 6 * 2 * PI), p = LP + shake(i, 0.06), sink = 15, crack = 0.55, broken = true, cold = 0.5 } end)
add("f2_cade", 9, 45, function(i) return { a = ({ 0, 0, 0.1, 0.35, 0.7, 1.05, 1.2, 1.06, 1.12 })[i + 1], p = LP, sink = i < 2 and 6 or 0, crack = 0.3 + 0.03 * i, broken = true, cold = 1 } end)
-- Fase 3: piantata a bocca in su.
local function f3(o) o.crack, o.broken, o.sink = 1, true, o.sink or 8 return o end
add("f3_idle", 8, 150, function(i) local q = i / 8 * 2 * PI return f3 { a = 0.05 * sin(q), cold = 0.6 + 0.25 * cos(q) } end)
add("f3_muto", 8, 55, function(i) return f3 { a = ({ -0.05, -0.12, -0.2, -0.26, -0.28, 0.2, -0.08, 0.04 })[i + 1], cold = i == 5 and 1 or 0.6 } end)
add("f3_trema", 6, 45, function(i) return f3 { a = shake(i, 0.11), p = shake(i + 7, 0.5), cold = 0.8 + 0.2 * (i % 2) } end)
add("f3_ascolto", 6, 170, function(i) local s = sin(i / 6 * 2 * PI) return f3 { a = -0.56 + 0.04 * s, p = -0.35, sink = 5, cold = 0.35 } end)
add("f3_stordita", 6, 100, function(i) local q = i / 6 * 2 * PI return f3 { a = 0.2, p = q, sink = 6, cold = 0.3 } end)
-- Cambio 2: si raddrizza, la crepa sale un anello alla volta, si raccoglie, batte.
add("trans2", 20, 160, function(i)
  local k = smooth(0, 5, i)
  return { a = i < 6 and lerp(LAY, 0, k) or (i < 13 and shake(i, 0.03) or ({ -0.12, 0.22, -0.1, 0.07, -0.04, 0.02, 0 })[i - 12]), p = LP * (1 - k), sink = 8 * smooth(3, 6, i), crack = lerp(0.55, 1, smooth(4, 12, i)), broken = true, cold = i < 13 and 0.7 + 0.3 * (i % 2) or 0.6 }
end)
-- Morte: le corde la staccano da terra e lei si gira.
add("sale", 6, 120, function(i) return { a = shake(i, 0.05), hang = true, crack = 1, broken = true, cold = 0.5 } end)
add("gira", 14, 60, function(i, k) return { a = PI * smooth(0, 1, k), hang = true, crack = 1, broken = true, cold = 0.5 * (1 - k) } end)
add("dritta", 9, 100, function(i) return { a = PI + (i - 4) / 4 * 0.6, hang = true, crack = 1, broken = true, cold = 0.12 } end)

-- ─── Foglio ─────────────────────────────────────────────────────────────

local cols = 0
for _, a in ipairs(ANIMS) do cols = max(cols, #a.frames) end
local img = Image(FW * cols, FH * #ANIMS, ColorMode.RGB)
local json, metas = {}, {}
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
  metas[#metas + 1] = string.format('"%s":[%s]', a.name, table.concat(a.at, ","))
end
spr:saveAs(ROOT .. "art/aseprite/bosses/campanone_gd.aseprite")
spr:close()
img:saveAs(ANIM .. "boss2_campanone.png")
local fh = io.open(ANIM .. "boss2_campanone.json", "w")
fh:write(string.format('{"w":%d,"h":%d,"anims":{%s},\n"at":{%s}}', FW, FH, table.concat(json, ","), table.concat(metas, ",\n")))
fh:close()

-- ─── Il battaglio ───────────────────────────────────────────────────────

local out = Image(64 * 16, 64 * 2, ColorMode.RGB)
for d = 0, 15 do
  local a = d * PI / 8
  local ca, sa = cos(a), sin(a)
  for row = 0, 1 do
    local g = K.canvas(64, 64, { ox = 32, oy = 32, amp = 0.4, rim = "#7f93a0" })
    local s0, s1 = row == 0 and -4 or -20, row == 0 and 17 or 13
    local function at(s) return ca * s, sa * s end
    local x0, y0 = at(s0) local x1, y1 = at(s1)
    if row == 1 then
      -- L'occhiello, con la cinghia di cuoio strappata.
      local x, y = at(s0 - 3) g.ball { cx = x, cy = y, rx = 3.4, ramp = IRON, k = 0.1 } g.px(x, y, "#0a0c12") g.px(x + 1, y, "#0a0c12")
    end
    g.limb { x0 = x0, y0 = y0, x1 = x1, y1 = y1, r0 = 1.8, r1 = 3.4, ramp = IRON, k = 0.14, mat = function(s) if abs(s - 0.62) < 0.06 then return K.BRASS, 0.1 end return IRON, 0 end }
    x1, y1 = at(s1 + 3)
    g.ball { cx = x1, cy = y1, rx = 6.6, ry = 6.6, ramp = IRON, k = 0.14 }
    local x2, y2 = at(s1 + 10)
    g.limb { x0 = x1, y0 = y1, x1 = x2, y1 = y2, r0 = 3.4, r1 = 2.2, ramp = IRON, k = 0.1 }
    out:drawImage(g.image(), Point(d * 64, row * 64))
  end
end
out:saveAs(ANIM .. "campanone_tongue.png")
return #ANIMS .. " animazioni del Campanone, foglio " .. img.width .. "x" .. img.height .. ", fotogrammi " .. n
