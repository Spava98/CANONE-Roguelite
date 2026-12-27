-- Kit «lume»: la resa della schermata iniziale (title.lua) per personaggi, nemici, scene e boss.
-- Ogni forma è una superficie con la sua luce (0–1), ridotta a una scala corta di colori con retino di Bayer 4×4:
--   · luce chiave in alto a sinistra, filo freddo della vetrata sul bordo destro, filo caldo su quello in alto;
--   · «piombi»: dove una parte passa davanti a un'altra, quella dietro si scurisce di un pixel;
--   · disegni sulla superficie (ricami, pieghe, fughe, piume) dati da `mat`, che gira con la figura.
-- Uso: local K = dofile(ROOT .. "art/aseprite/lume_kit.lua"); local g = K.canvas(w, h); … ; g.image()

local K = {}

K.INK = "#080a14"

local function rgb(s)
  local n = tonumber(s:sub(2, 7), 16)
  return { (n >> 16) & 255, (n >> 8) & 255, n & 255, #s >= 9 and tonumber(s:sub(8, 9), 16) or 255 }
end
local cache = {}
local function col(c)
  if type(c) == "table" then return c end
  local r = cache[c]
  if not r then r = rgb(c) cache[c] = r end
  return r
end
K.col = col
local function mix(a, b, k)
  a, b = col(a), col(b)
  return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, a[4] }
end
K.mix = mix
local function ramp(t) local o = {} for i, s in ipairs(t) do o[i] = rgb(s) end return o end
K.ramp = ramp

-- ─── Scale: le prime quattro sono quelle del titolo, le altre ne seguono le ombre (blu notte) e le luci (avorio) ──
K.STONE = ramp { "#070d1a", "#102036", "#1e3450", "#34506c", "#54748a", "#83a2a8", "#b8d2c4", "#e6f4e0" }
K.COLD = ramp { "#0a1e34", "#12324c", "#1c4f6c", "#2b7590", "#4aa3b4", "#86cfcf", "#c9f0dc", "#f6fbe6" }
K.GOLD = ramp { "#24161e", "#4a2e24", "#7a5228", "#ac7c30", "#dba441", "#ffcf5c", "#ffe9a0", "#fffbe0" }
K.ROSE = ramp { "#140e2a", "#2a1f4a", "#43337a", "#6a55ac", "#9a86d6", "#c9bcf0", "#e8e2fa", "#fffbe0" }
K.NAVY = ramp { "#070b1c", "#0f1836", "#1a2a58", "#28427e", "#3c62a8", "#5c8ace", "#92bae8", "#d2ecf8" }
K.IVORY = ramp { "#2c2438", "#54465a", "#84706c", "#b49a80", "#d8c49a", "#f1e6c0", "#fffbe0" }
K.SKIN = ramp { "#3a2034", "#74424c", "#ac6e60", "#d8a07e", "#f0c8a0", "#fbe2c0", "#fff6e0" }
K.PALE = ramp { "#14203a", "#2c4660", "#4e7484", "#7ea6a6", "#aeccc0", "#d8e8d4", "#fbfde8" }
K.WINE = ramp { "#1a0818", "#3c1028", "#6c1a34", "#a02c3c", "#d0504a", "#f0926c", "#ffdcae" }
K.WOOD = ramp { "#120a12", "#26161a", "#432620", "#683e28", "#925e38", "#be8a54", "#e8c088" }
K.BRASS = ramp { "#14121e", "#30262a", "#58432c", "#866838", "#b4924c", "#dabe74", "#f8e8b0", "#fffbe0" }
K.VERD = ramp { "#061418", "#0e2a2e", "#1a4a46", "#30705e", "#569c7e", "#90cca6", "#d6f6d2" }
K.MARBLE = ramp { "#181a34", "#30345a", "#565c84", "#868eae", "#b4bcd0", "#dae0e6", "#f8faf0" }
K.BLACK = ramp { "#05060e", "#0c0f1e", "#171c32", "#262e4a", "#3e4a68", "#647690", "#a0b8c0" }
K.HAIR = ramp { "#0a0a14", "#1c1420", "#38222a", "#5e3830", "#8c5a3e", "#bc8a58", "#ecc890" }
K.FIRE = ramp { "#3c1028", "#7a1c2c", "#c0402c", "#f07830", "#ffb040", "#ffe27a", "#fffbe0" }
K.LILAC = ramp { "#1e1440", "#3c2a70", "#6248a0", "#8e70cc", "#b89cf0", "#dcc8ff", "#fbf2ff" }
K.HABIT = ramp { "#0c0b14", "#1e1a20", "#383028", "#584a30", "#7e6a40", "#ac965c", "#e0cc92" }
K.PLUM = ramp { "#0e0816", "#1e1228", "#34203e", "#523458", "#785074", "#a87c94", "#dcb8b8" }

local BAYER = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } }
-- Gradino della scala per la luce v; `amp` 0 = tinta netta, 1 = retino pieno come nel titolo.
local function shade(r, v, x, y, amp)
  local k = math.max(0, math.min(0.999, v)) * (#r - 1)
  local i = math.floor(k)
  local th = 0.5 + ((BAYER[y % 4 + 1][x % 4 + 1] + 0.5) / 16 - 0.5) * amp
  return r[i + (k - i > th and 2 or 1)]
end
K.shade = shade

function K.hash(a, b, c)
  local h = math.sin(a * 127.1 + (b or 0) * 311.7 + (c or 0) * 74.7) * 43758.5453
  return h - math.floor(h)
end
function K.lerp(a, b, k) return a + (b - a) * k end
function K.smooth(a, b, x) local k = math.max(0, math.min(1, (x - a) / (b - a))) return k * k * (3 - 2 * k) end

-- Curva per punti {t, valore}: profili di vesti, vasi, cappucci.
function K.curve(pts)
  return function(t)
    if t <= pts[1][1] then return pts[1][2] end
    for i = 2, #pts do
      if t <= pts[i][1] then
        local a, b = pts[i - 1], pts[i]
        local k = (t - a[1]) / (b[1] - a[1])
        k = k * k * (3 - 2 * k) * 0.5 + k * 0.5
        return a[2] + (b[2] - a[2]) * k
      end
    end
    return pts[#pts][2]
  end
end

local LX, LY, LZ = -0.50, -0.56, 0.66
local function light(nx, ny, nz) return 0.08 + 0.76 * math.max(0, nx * LX + ny * LY + nz * LZ) ^ 1.3 + 0.08 * math.max(0, nx) end
K.light = light
local function wrap(a) while a > math.pi do a = a - 2 * math.pi end while a < -math.pi do a = a + 2 * math.pi end return a end
K.wrap = wrap

-- opt: rim (colore del filo freddo a destra), warm (filo caldo in alto), amp (retino), outline (false = senza)
function K.canvas(W, H, opt)
  opt = opt or {}
  local g = { W = W, H = H, ox = opt.ox or 0, oy = opt.oy or 0, amp = opt.amp or 0.55, clip = nil, dim = 0, ax = 0, ay = 0 }
  local rim, warm = opt.rim or "#86cfcf", opt.warm or "#ffe9a0"
  local R, V, C, P, A, DX, DY = {}, {}, {}, {}, {}, {}, {}
  local fx, part = {}, 0

  -- Nuova parte: davanti a tutte le precedenti.
  function g.part() part = part + 1 return part end

  local function key(x, y)
    if g.clip and y > g.clip then return nil end
    x, y = x + g.ox, y + g.oy
    if x < 0 or y < 0 or x >= W or y >= H then return nil end
    return y * W + x
  end
  -- Pixel di superficie: scala e luce. Il retino è ancorato a (ax, ay): seguendo la parte che si muove non formicola.
  function g.set(x, y, r, v)
    local k = key(x, y)
    if k then R[k], V[k], C[k], P[k], A[k] = r, v - g.dim, nil, part, g.amp DX[k], DY[k] = math.floor(x - g.ax) + 256, math.floor(y - g.ay) + 256 end
  end
  -- Pixel a tinta fissa (occhi, braci, crepe). `keep`: solo dove c'è già il corpo.
  function g.px(x, y, c, keep)
    local k = key(math.floor(x + 0.5), math.floor(y + 0.5))
    if k and (not keep or P[k]) then C[k], P[k], R[k] = col(c), keep and P[k] or part, nil end
  end
  -- Schiarisce o scurisce una superficie già disegnata.
  function g.tint(x, y, dv)
    local k = key(math.floor(x + 0.5), math.floor(y + 0.5))
    if k and R[k] then V[k] = V[k] + dv end
  end
  function g.has(x, y) local k = key(math.floor(x + 0.5), math.floor(y + 0.5)) return k and P[k] ~= nil end
  function g.erase(x, y) local k = key(math.floor(x + 0.5), math.floor(y + 0.5)) if k then R[k], C[k], P[k] = nil, nil, nil end end
  function g.fxp(x, y, c)
    x, y = math.floor(x + 0.5) + g.ox, math.floor(y + 0.5) + g.oy
    if x >= 0 and y >= 0 and x < W and y < H then fx[y * W + x] = col(c) end
  end

  -- Solido di rotazione. o: cx (numero o fn(t)), y0, y1, w fn(t) = semilarghezza, yaw, mat fn(u, t, x, y) → scala, dv
  -- (nil = buco), ramp (se senza mat), k (luce in più), same (stessa parte di prima).
  function g.lathe(o)
    if not o.same then g.part() end
    local y0, y1 = math.floor(o.y0 + 0.5), math.floor(o.y1 + 0.5)
    local n = math.max(1, y1 - y0)
    local yaw = o.yaw or 0
    for y = y0, y1 do
      local t = (y - y0) / n
      local w = o.w(t)
      local cx = type(o.cx) == "function" and o.cx(t) or o.cx
      local slope = (o.w(math.min(1, t + 1 / n)) - o.w(math.max(0, t - 1 / n))) / 2
      local ny = -math.max(-0.8, math.min(0.8, slope * 0.55))
      for x = math.floor(cx - w), math.ceil(cx + w) do
        local nx = (x + 0.5 - cx) / w
        if nx > -1 and nx < 1 then
          local nz = math.sqrt(1 - nx * nx)
          local s = math.sqrt(1 - ny * ny)
          local r, dv = o.ramp, 0
          if o.mat then r, dv = o.mat(wrap(math.asin(nx) - yaw), t, x, y) end
          if r then g.set(x, y, r, light(nx * s, ny, nz * s) + (dv or 0) + (o.k or 0)) end
        end
      end
    end
  end

  -- Ellissoide. mat(u, v, x, y): u longitudine (0 = davanti), v −1 cima … 1 fondo.
  function g.ball(o)
    if not o.same then g.part() end
    local rx, ry, yaw = o.rx, o.ry or o.rx, o.yaw or 0
    for y = math.floor(o.cy - ry), math.ceil(o.cy + ry) do
      for x = math.floor(o.cx - rx), math.ceil(o.cx + rx) do
        local nx, ny = (x + 0.5 - o.cx) / rx, (y + 0.5 - o.cy) / ry
        local d = nx * nx + ny * ny
        if d < 1 then
          local nz = math.sqrt(1 - d)
          local r, dv = o.ramp, 0
          if o.mat then r, dv = o.mat(wrap(math.atan(nx, nz) - yaw), ny, x, y) end
          if r then g.set(x, y, r, light(nx, ny, nz) + (dv or 0) + (o.k or 0)) end
        end
      end
    end
  end

  -- Arto, manica, tubo, asta: capsula affusolata. mat(s, q, x, y): s 0–1 lungo l'asse, q −1…1 di traverso.
  function g.limb(o)
    if not o.same then g.part() end
    local x0, y0, x1, y1, r0, r1 = o.x0, o.y0, o.x1, o.y1, o.r0 or o.r, o.r1 or o.r
    local dx, dy = x1 - x0, y1 - y0
    local L2 = math.max(0.0001, dx * dx + dy * dy)
    local L = math.sqrt(L2)
    local m = math.max(r0, r1) + 1
    for y = math.floor(math.min(y0, y1) - m), math.ceil(math.max(y0, y1) + m) do
      for x = math.floor(math.min(x0, x1) - m), math.ceil(math.max(x0, x1) + m) do
        local px, py = x + 0.5 - x0, y + 0.5 - y0
        local raw = (px * dx + py * dy) / L2
        local s = math.max(0, math.min(1, raw))
        local r = r0 + (r1 - r0) * s
        local ex, ey = px - dx * s, py - dy * s
        local d = math.sqrt(ex * ex + ey * ey)
        if d < r and not (o.butt and (raw < 0 or raw > 1)) then
          local q = (px * -dy + py * dx) / L / r
          local nz = math.sqrt(math.max(0, 1 - (d / r) ^ 2))
          local rr, dv = o.ramp, 0
          if o.mat then rr, dv = o.mat(s, q, x, y) end
          if rr then g.set(x, y, rr, light(ex / r, ey / r, nz) + (dv or 0) + (o.k or 0)) end
        end
      end
    end
  end

  -- Poligono (ali, panneggi, tavole). val(x, y) → luce, oppure scala e luce.
  function g.poly(pts, r, val)
    g.part()
    local lo, hi = 1e9, -1e9
    for _, p in ipairs(pts) do lo, hi = math.min(lo, p[2]), math.max(hi, p[2]) end
    for y = math.floor(lo), math.ceil(hi) do
      local xs, yy = {}, y + 0.5
      for i = 1, #pts do
        local a, b = pts[i], pts[i % #pts + 1]
        if (a[2] <= yy) ~= (b[2] <= yy) then xs[#xs + 1] = a[1] + (b[1] - a[1]) * (yy - a[2]) / (b[2] - a[2]) end
      end
      table.sort(xs)
      for i = 1, #xs - 1, 2 do
        for x = math.floor(xs[i] + 0.5), math.floor(xs[i + 1] + 0.5) - 1 do
          local a, b = 0.5, nil
          if val then a, b = val(x, y) end
          if b then g.set(x, y, a, b) elseif a then g.set(x, y, r, a) end
        end
      end
    end
  end

  -- Tavola dritta con spigolo acceso in alto a sinistra e scuro in basso a destra. val(x, y, i, j) → dv, o scala e dv,
  -- o false (buco).
  function g.plate(x, y, w, h, r, v, val)
    g.part()
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    w, h = math.floor(w + 0.5), math.floor(h + 0.5)
    for j = 0, h - 1 do for i = 0, w - 1 do
      local e = 0
      if j == 0 then e = 0.2 elseif i == 0 then e = 0.12 elseif j == h - 1 then e = -0.2 elseif i == w - 1 then e = -0.14 end
      local rr, dv = r, 0
      if val then
        local a, b = val(x + i, y + j, i, j)
        if type(a) == "table" then rr, dv = a, b or 0 elseif a then dv = a end
        if a == false then rr = nil end
      end
      if rr then g.set(x + i, y + j, rr, v + e + dv - 0.12 * i / math.max(1, w - 1)) end
    end end
  end

  function g.line(x0, y0, x1, y1, c, keep)
    local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
    for i = 0, math.ceil(n) do local k = math.min(1, i / n) g.px(x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, c, keep) end
  end
  function g.fxline(x0, y0, x1, y1, c)
    local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
    for i = 0, math.ceil(n) do local k = math.min(1, i / n) g.fxp(x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, c) end
  end
  function g.fxring(cx, cy, rx, ry, c, gap)
    local n = math.max(6, math.floor((rx + ry) * 3.2))
    for i = 0, n - 1 do
      if not gap or K.hash(i, math.floor(rx)) > gap then
        local a = i / n * math.pi * 2
        g.fxp(cx + math.cos(a) * rx, cy + math.sin(a) * ry, c)
      end
    end
  end
  -- Macchia a retino: fumo, aloni, schizzi.
  function g.haze(cx, cy, rx, ry, c, dens)
    for y = math.floor(cy - ry), math.ceil(cy + ry) do for x = math.floor(cx - rx), math.ceil(cx + rx) do
      local d = ((x + 0.5 - cx) / rx) ^ 2 + ((y + 0.5 - cy) / ry) ^ 2
      if d < 1 and (1 - d) * (dens or 1) > (BAYER[y % 4 + 1][x % 4 + 1] + 0.5) / 16 then g.fxp(x, y, c) end
    end end
  end
  -- Specchio d'acqua: ellisse a scala fredda con il bordo acceso e i riflessi che scorrono (strato senza contorno).
  function g.pool(cx, cy, rx, ry, f, a, r)
    r = r or K.COLD
    for y = math.floor(cy - ry), math.ceil(cy + ry) do for x = math.floor(cx - rx), math.ceil(cx + rx) do
      local d = ((x + 0.5 - cx) / rx) ^ 2 + ((y + 0.5 - cy) / ry) ^ 2
      if d < 1 then
        local v = d > 0.78 and 0.6 or 0.36 + 0.12 * math.sin(x * 0.28 + y * 1.7 + f)
        if d < 0.72 and (math.floor(x) + y * 7 + f * 2) % 19 < 3 then v = 0.76 end
        local c = shade(r, v, x + 64, y + 64, 0.3)
        g.fxp(x, y, { c[1], c[2], c[3], a or 230 })
      end
    end end
  end

  local function solid(x, y) return x >= 0 and y >= 0 and x < W and y < H and P[y * W + x] ~= nil end

  function g.image()
    local img = Image(W, H, ColorMode.RGB)
    local pc = app.pixelColor
    local function put(x, y, c) img:drawPixel(x, y, pc.rgba(math.floor(c[1] + 0.5), math.floor(c[2] + 0.5), math.floor(c[3] + 0.5), math.floor(c[4] or 255))) end
    local out = col(K.INK)
    for y = 0, H - 1 do for x = 0, W - 1 do
      local k = y * W + x
      local p = P[k]
      if p then
        local c = C[k]
        if not c then
          local v = V[k]
          local l, r, u, d = solid(x - 1, y), solid(x + 1, y), solid(x, y - 1), solid(x, y + 1)
          -- Piombi: chi sta dietro si scurisce lungo il bordo di chi gli passa davanti.
          local front = (l and P[k - 1] > p) or (r and P[k + 1] > p) or (u and P[k - W] > p) or (d and P[k + W] > p)
          if front then v = v - 0.22 end
          if not front and (not u or not l) and v > 0.3 then v = v + 0.13 end
          c = shade(R[k], v, DX[k], DY[k], A[k])
          if not front then
            if not r and v > 0.1 then c = mix(c, rim, 0.34)
            elseif not u and v > 0.5 then c = mix(c, warm, 0.22) end
          end
        end
        put(x, y, c)
      elseif opt.outline ~= false and (solid(x - 1, y) or solid(x + 1, y) or solid(x, y - 1) or solid(x, y + 1)) then
        put(x, y, out)
      end
    end end
    for k, c in pairs(fx) do
      local x, y = k % W, k // W
      local a = c[4] or 255
      local under = img:getPixel(x, y)
      if a >= 255 or pc.rgbaA(under) == 0 then put(x, y, c)
      else
        local m = a / 255
        put(x, y, { pc.rgbaR(under) * (1 - m) + c[1] * m, pc.rgbaG(under) * (1 - m) + c[2] * m, pc.rgbaB(under) * (1 - m) + c[3] * m, 255 })
      end
    end
    return img
  end
  return g
end

return K
