-- Pezzi di figura comuni a nemici, scene, mini-boss e boss, sopra lume_kit.lua: teste, vesti, braccia, note, fumo.
-- Coordinate: x = 0 al centro, y = 0 la riga dei piedi, y negativa in su (le celle si aprono con F.cell).
return function(K)
  local F = {}
  local sin, cos, abs, floor, max, PI = math.sin, math.cos, math.abs, math.floor, math.max, math.pi

  function F.cell(w, h, opt)
    opt = opt or {}
    opt.ox, opt.oy = w // 2, h - (opt.foot or 2)
    return K.canvas(w, h, opt)
  end

  function F.folds(u, t, n, k) return -(k or 0.14) * max(0, sin(u * n + t * 1.5)) ^ 2 * K.smooth(0.05, 0.5, t) end

  -- Veste a campana. o: x, y0, y1, w0, w1, ramp, yaw, sway, waist (semilarghezza in vita), n (pieghe), mat(u, t) → scala, dv
  -- oppure niente per il tessuto liscio, hem (orlo), torn (orlo a brandelli).
  function F.robe(g, o)
    local w = K.curve(o.waist and { { 0, o.w0 * 0.72 }, { 0.12, o.w0 }, { o.waistAt or 0.4, o.waist }, { 1, o.w1 } } or { { 0, o.w0 * 0.72 }, { 0.12, o.w0 }, { 1, o.w1 } })
    local sway, x = o.sway or 0, o.x or 0
    g.lathe { cx = function(t) return x + sway * t * t + (o.lean or 0) * (1 - t) end, y0 = o.y0, y1 = o.y1, w = w, yaw = o.yaw, k = o.k, mat = function(u, t, px, py)
      if o.torn and t > 1 - o.torn * (0.35 + 0.65 * K.hash(floor((u + 4) * 2.6), 3)) then return nil end
      if o.mat then
        local r, d = o.mat(u, t, px, py)
        if r ~= nil then return r, d end
      end
      if o.hem and t > 1 - (o.hemh or 0.08) then return o.hem, 0 end
      return o.ramp, F.folds(u, t, o.n or 6, o.fold)
    end }
  end

  -- Testa. o: x, y, r, ry, yaw, ramp, k, eyes ("open"|"half"|"closed"|"glow"|"none"), eye, glow, mouth ("shut"|"open"|"wide"|nil), brow, nose
  function F.head(g, o)
    local r, ry, yaw = o.r, o.ry or o.r, o.yaw or 0.5
    g.ball { cx = o.x, cy = o.y, rx = r, ry = ry, yaw = yaw, k = o.k or 0.16, mat = o.mat or function(u, v)
      local d = 0
      -- Orbite e guance scavate.
      if v > -0.35 and v < 0.15 and abs(abs(u) - 0.42) < 0.22 then d = -(o.sunk or 0.1) end
      if v > 0.25 and v < 0.7 and abs(abs(u) - 0.75) < 0.2 then d = -(o.sunk or 0.1) * 0.8 end
      return o.ramp, d
    end }
    local ex, sp = o.x + sin(yaw) * r * 0.62, r * 0.38 * max(0.55, cos(yaw) + 0.2)
    local ey = o.y - ry * 0.08 + (o.look or 0)
    local e = o.eyes or "open"
    local x1, x2 = floor(ex - sp), floor(ex + sp + 0.3)
    if x2 - x1 < 2 then x2 = x1 + 2 end
    ey = floor(ey)
    for _, x in ipairs { x1, x2 } do
      if e == "closed" then g.px(x, ey + 1, o.eye or "#0c0f1e") g.px(x + (x == x1 and -1 or 1), ey + 1, K.mix(o.eye or "#0c0f1e", o.ramp[3], 0.5))
      elseif e == "half" then g.px(x, ey, o.ramp[3]) g.px(x, ey + 1, o.eye or "#0c0f1e")
      elseif e == "open" then g.px(x, ey, o.eye or "#0c0f1e") g.px(x, ey + 1, o.iris or o.eye or "#0c0f1e")
      elseif e == "glow" then g.px(x, ey, o.glow or "#f6fbe6") g.px(x, ey + 1, o.glow2 or "#86cfcf") g.fxp(x, ey, o.glow or "#f6fbe6") end
      if o.brow and e ~= "none" then g.px(x, ey - 1, o.brow) end
    end
    if o.mouth and e ~= "none" then
      local mx, my = floor((x1 + x2) / 2 + 0.5), floor(o.y + ry * 0.5)
      if o.mouth == "shut" then g.px(mx, my, o.ramp[2]) g.px(mx + 1, my, o.ramp[3])
      else
        local h = o.mouth == "wide" and 2 or 1
        for j = 0, h do g.px(mx, my + j, "#1a0818") g.px(mx + 1, my + j, j == h and "#6c1a34" or "#1a0818") end
      end
    end
    return x1, x2, ey
  end

  -- Braccio: spalla → gomito → mano. o: x0, y0, x1, y1, r, r1, ramp, cuff, hand, hr, bend
  function F.arm(g, o)
    local r = o.r or 2
    local mx, my = (o.x0 + o.x1) / 2 + (o.bend or 0), (o.y0 + o.y1) / 2 + (o.bendy or 1)
    local r1 = o.r1 or r
    g.limb { x0 = o.x0, y0 = o.y0, x1 = mx, y1 = my, r0 = r, r1 = (r + r1) / 2, ramp = o.ramp, k = o.k }
    g.limb { x0 = mx, y0 = my, x1 = o.x1, y1 = o.y1, r0 = (r + r1) / 2, r1 = r1, same = true, k = o.k, mat = function(s, q)
      if o.cuff and s > 0.72 then return o.cuff, 0 end
      return o.ramp, 0
    end }
    if o.hand then
      local d = max(0.01, math.sqrt((o.x1 - mx) ^ 2 + (o.y1 - my) ^ 2))
      local hr = o.hr or 1.6
      g.ball { cx = o.x1 + (o.x1 - mx) / d * hr * 0.8, cy = o.y1 + (o.y1 - my) / d * hr * 0.8, rx = hr, ramp = o.hand, k = 0.14 }
    end
  end

  function F.shoes(g, x, dx, step, ramp, r)
    r = r or 1.5
    for i = -1, 1, 2 do
      local up = (step == i) and 1 or 0
      g.limb { x0 = x + i * dx - 0.8 + up, y0 = -0.6 - up, x1 = x + i * dx + 1.4 + up, y1 = -0.4 - up, r = r, ramp = ramp or K.BLACK }
    end
  end

  function F.note(g, x, y, c, c2)
    c2 = c2 or c
    g.fxp(x, y, c) g.fxp(x + 1, y, c) g.fxp(x, y + 1, c2) g.fxp(x + 1, y + 1, c2) g.fxp(x - 1, y + 1, c2)
    for j = 1, 5 do g.fxp(x + 1, y - j, c) end
    g.fxp(x + 2, y - 5, c) g.fxp(x + 3, y - 4, c2) g.fxp(x + 3, y - 3, c2)
  end
  function F.drip(g, x, y) g.fxp(x, y - 1, "#4aa3b4") g.fxp(x, y, "#c9f0dc") end
  function F.smoke(g, x, y, r, c) g.haze(x, y, r * 1.3, r, c or "#9a86d6", 1.1) g.haze(x - 0.6, y - 0.6, r * 0.7, r * 0.6, "#c9bcf0", 0.7) end
  -- Bagliore di carica: anello d'oro spezzato e una stella a quattro punte, come una luce di vetrata.
  function F.flare(g, x, y, r)
    g.fxring(x, y, r, r, "#ffcf5cb0", 0.5)
    for k = 1, 3 do
      local c = k == 1 and "#fffbe0" or (k == 2 and "#ffe9a0" or "#dba441")
      for _, d in ipairs { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do g.fxp(x + d[1] * (r + k - 1), y + d[2] * (r + k - 1), c) end
    end
  end
  function F.streaks(g, x, y, n, len, gap)
    for k = 0, n - 1 do for i = 0, len - 1 - (k % 2) do g.fxp(x + i, y + k * (gap or 4), i < len / 2 and "#4aa3b490" or "#f6fbe6c0") end end
  end
  -- Alga che pende, ondeggiando con f.
  function F.weed(g, x, y, len, f, keep)
    for j = 0, len do
      local dx = floor(sin(j * 0.9 + (f or 0)) * 0.9 + 0.5)
      g.px(x + dx, y + j, j % 3 == 1 and "#90cca6" or (j > len - 2 and "#1a4a46" or "#30705e"), keep)
    end
  end
  K.SPIRIT = K.ramp { "#0a2430", "#14484e", "#24766f", "#4aa894", "#86d2b8", "#c4f2dc", "#fbfde8" }

  -- Aggiunge alla tela le forme piatte dello strato fx usate dalle animazioni di mini-boss e boss.
  function F.flat(g)
    function g.fxrect(x, y, w, h, c) for j = 0, h - 1 do for i = 0, w - 1 do g.fxp(x + i, y + j, c) end end end
    function g.fxdisc(cx, cy, rx, ry, c)
      for y = -ry, ry do for x = -rx, rx do if (x * x) / (rx * rx + 0.3) + (y * y) / (ry * ry + 0.3) <= 1 then g.fxp(cx + x, cy + y, c) end end end
    end
    return g
  end
  -- Asta tornita con anelli (bastoni, aspersori) e pomo forato.
  function F.rod(g, x0, y0, x1, y1, r, rmp, k) g.limb { x0 = x0, y0 = y0, x1 = x1, y1 = y1, r = r or 1.3, butt = true, mat = function(s) return rmp or K.BRASS, (floor(s * 24) % 6 == 0 and 0.24 or 0) + (k or 0) end } end
  function F.knob(g, x, y, r)
    g.ball { cx = x, cy = y, rx = r, ramp = K.GOLD, k = 0.06 }
    for _, d in ipairs { { -1, -1 }, { 1, 0 }, { -1, 1 }, { 1, 2 } } do g.px(x + d[1] - 0.5, y + d[2] - 0.5, "#4a2e24", true) end
    g.px(x, y - r - 0.6, "#ffe9a0")
  end
  return F
end
