-- Animazioni dei boss, generate in Aseprite (aseprite-live → run_lua: return dofile(<questo file>)).
-- Parte dall'arte ridisegnata in boss_art.lua (48×48, ombreggiata) e ne fa 8 fotogrammi veri per
-- posa e fase: in attesa respira e ondeggia (o fluttua, o oscilla come un pendolo), in carica si alza
-- tremando con il contorno che pulsa e l'energia che converge, nel colpo si schiaccia e manda un'onda d'urto.
-- Dalla seconda fase scintille, dalla terza anche il contorno acceso.
-- Esce: art/aseprite/bosses/<id>.aseprite (tag per posa e fase) e godot/assets/anim/boss_<id>.png + bosses.json.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local ART = dofile(ROOT .. "art/aseprite/boss_art.lua")
local CELL = ART.SIZE                    -- disegno del boss (48 + contorno)
local PADX, PADT = 8, 6                  -- margini nuovi: ai lati e sopra (i piedi restano sul fondo)
local FW, FH = CELL + 2 * PADX, CELL + PADT
local POSES = { "idle", "windup", "act" }
local MS = { idle = 120, windup = 70, act = 60 }
local OUTLINE = 0x080a14

-- Il movimento di base di ciascun boss: breathe (respira e ondeggia in cima), float (fluttua tutto),
-- swing (pendolo appeso in alto), tick (scatti d'orologio).
local STYLE = {
  campanone = "swing", scampanio = "swing", orologio = "tick",
  silenzio = "float", prima_voce = "float", indice = "float",
}

local pc = app.pixelColor

-- ─── Griglia di pixel ───────────────────────────────────────────────────
-- g[y][x] = colore (0 = trasparente), dimensioni FW×FH.

local function blank()
  local g = {}
  for y = 0, FH - 1 do g[y] = {} for x = 0, FW - 1 do g[y][x] = 0 end end
  return g
end

local function fromArt(id, pose, phase, k)
  local img = ART.draw(id, pose, phase, k)
  local g = blank()
  for y = 0, CELL - 1 do
    for x = 0, CELL - 1 do
      g[y + PADT][x + PADX] = img:getPixel(x, y)
    end
  end
  return g
end

local function bbox(g)
  local x0, y0, x1, y1 = FW, FH, -1, -1
  for y = 0, FH - 1 do for x = 0, FW - 1 do
    if pc.rgbaA(g[y][x]) > 0 then
      if x < x0 then x0 = x end; if x > x1 then x1 = x end
      if y < y0 then y0 = y end; if y > y1 then y1 = y end
    end
  end end
  return x0, y0, x1, y1
end

-- Sposta ogni riga di dx(y) (taglio/ondeggiamento).
local function shear(g, dxOf)
  local o = blank()
  for y = 0, FH - 1 do
    local dx = dxOf(y)
    for x = 0, FW - 1 do
      local sx = x - dx
      if sx >= 0 and sx < FW then o[y][x] = g[y][sx] end
    end
  end
  return o
end

-- Allunga (n > 0) o schiaccia (n < 0) all'altezza della riga s: la parte sopra sale o scende, i piedi restano.
local function stretch(g, s, n)
  if n == 0 then return g end
  local o = blank()
  for y = 0, FH - 1 do
    local sy
    if y >= s then sy = y
    elseif n > 0 then sy = (y + n >= s) and s or y + n
    else sy = y + n end
    if sy >= 0 and sy < FH then for x = 0, FW - 1 do o[y][x] = g[sy][x] end end
  end
  return o
end

-- Sposta tutto (dy < 0 = su).
local function move(g, dx, dy)
  local o = blank()
  for y = 0, FH - 1 do for x = 0, FW - 1 do
    local sx, sy = x - dx, y - dy
    if sx >= 0 and sx < FW and sy >= 0 and sy < FH then o[y][x] = g[sy][sx] end
  end end
  return o
end

-- Colora il contorno (i pixel scuri del bordo) con c.
local function rim(g, c)
  local edges = {}
  for y = 0, FH - 1 do for x = 0, FW - 1 do
    local v = g[y][x]
    if pc.rgbaA(v) > 0 and (pc.rgbaR(v) << 16 | pc.rgbaG(v) << 8 | pc.rgbaB(v)) == OUTLINE then
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local nx, ny = x + d[1], y + d[2]
        if nx < 0 or ny < 0 or nx >= FW or ny >= FH or pc.rgbaA(g[ny][nx]) == 0 then
          edges[#edges + 1] = { x, y }
          break
        end
      end
    end
  end end
  for _, e in ipairs(edges) do g[e[2]][e[1]] = c end
  return g
end

-- Pixel sul vuoto (effetti dietro il corpo).
local function dot(g, x, y, c)
  x, y = math.floor(x + 0.5), math.floor(y + 0.5)
  if x >= 0 and x < FW and y >= 0 and y < FH and pc.rgbaA(g[y][x]) == 0 then g[y][x] = c end
end

-- Ellisse dell'onda d'urto attorno ai piedi.
local function ring(g, cx, cy, r, c)
  local ry = math.max(1, r / 3)
  local n = math.floor(r * 4) + 8
  for i = 0, n - 1 do
    local a = i / n * 2 * math.pi
    dot(g, cx + math.cos(a) * r, cy + math.sin(a) * ry, c)
  end
end

-- Colore d'accento del boss: il più saturo e luminoso della sua arte.
local function accent(img)
  local best, bs = pc.rgba(255, 240, 180, 255), -1
  for y = 0, CELL - 1 do for x = 0, CELL - 1 do
    local v = img:getPixel(x, y)
    if pc.rgbaA(v) == 255 then
      local r, gg, b = pc.rgbaR(v), pc.rgbaG(v), pc.rgbaB(v)
      local mx, mn = math.max(r, gg, b), math.min(r, gg, b)
      local score = (mx - mn) + mx * 0.6
      if score > bs then bs, best = score, v end
    end
  end end
  return best
end

local function alpha(c, a) return pc.rgba(pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c), a) end
local function lighten(c, k)
  local f = function(v) return math.floor(v + (255 - v) * k) end
  return pc.rgba(f(pc.rgbaR(c)), f(pc.rgbaG(c)), f(pc.rgbaB(c)), 255)
end

-- ─── I fotogrammi ───────────────────────────────────────────────────────

local function frames(id, pose, phase)
  local style = STYLE[id] or "breathe"
  local acc = accent(ART.draw(id, "idle", 1, 0))
  local hot = lighten(acc, 0.55)
  local out = {}
  for k = 0, 7 do
    local g = fromArt(id, pose, phase, k)
    local x0, y0, x1, y1 = bbox(g)
    if x1 >= 0 then
      local h = y1 - y0 + 1
      local waist = y0 + math.floor(h * 0.55)
      local cx = (x0 + x1) / 2
      local s = math.sin(k / 8 * 2 * math.pi)
      local c = math.cos(k / 8 * 2 * math.pi)

      if pose == "idle" then
        if style == "breathe" then
          g = stretch(g, waist, (s > 0.5) and 1 or ((s < -0.5) and -1 or 0))
          local top = y0 + math.floor(h * 0.4)
          g = shear(g, function(y) return y < top and math.floor(c * (top - y) / h * 2.2 + 0.5) or 0 end)
        elseif style == "float" then
          g = move(g, 0, math.floor(-1.5 - s * 1.5 + 0.5))
          g = stretch(g, waist, (k % 4 == 1) and 1 or 0)
        elseif style == "swing" then
          local a = s * 3.4
          g = shear(g, function(y) return math.floor(a * (y - y0) / h + 0.5) end)
        elseif style == "tick" then
          local jerk = (k % 2 == 0) and 0 or ((k % 4 == 1) and 1 or -1)
          g = move(g, jerk, 0)
          g = stretch(g, waist, (k == 0 or k == 4) and -1 or 0)
        end
        if phase >= 2 then
          -- Scintille che salgono dal corpo.
          for i = 0, 2 + phase do
            local px = x0 + ((i * 13 + 7) % math.max(1, x1 - x0))
            local py = y1 - ((k * 3 + i * 11) % (h + 6))
            dot(g, px, py, (i + k) % 3 == 0 and hot or alpha(acc, 200))
          end
        end
        if phase >= 3 and k % 4 < 2 then g = rim(g, acc) end

      elseif pose == "windup" then
        local t = k / 7
        g = stretch(g, waist, math.floor(t * 3 + 0.5))
        local lean = math.floor(t * 2 + 0.5)
        local x0b, y0b = bbox(g)
        g = shear(g, function(y) return y < waist and -math.floor(lean * (waist - y) / (waist - y0b + 1) + 0.5) or 0 end)
        if t > 0.3 then g = move(g, (k % 2 == 0) and 1 or -1, 0) end
        if k % 2 == 1 or t > 0.8 then g = rim(g, (k % 4 == 3) and hot or acc) end
        -- Energia che converge al centro.
        local r = 22 * (1 - t) + 5
        local cy = y0 + h * 0.45
        for i = 0, 7 do
          local a = i / 8 * 2 * math.pi + k * 0.35
          dot(g, cx + math.cos(a) * r, cy + math.sin(a) * r * 0.8, (i % 2 == 0) and hot or acc)
          dot(g, cx + math.cos(a) * (r + 2), cy + math.sin(a) * (r + 2) * 0.8, alpha(acc, 120))
        end

      else -- act
        local squash = ({ -4, -3, -2, 0, 1, 1, 0, 0 })[k + 1]
        g = stretch(g, waist, squash)
        local lunge = ({ 2, 2, 1, 1, 0, 0, 0, 0 })[k + 1]
        local _, y0b = bbox(g)
        g = shear(g, function(y) return y < waist and math.floor(lunge * (waist - y) / (waist - y0b + 1) + 0.5) or 0 end)
        if k < 2 then g = rim(g, hot) elseif k < 4 then g = rim(g, acc) end
        if k < 6 then
          local r = math.min(FW / 2 - 1, (x1 - x0) / 2 + 1 + k * 3)
          ring(g, cx, y1 - 2, r, alpha(k < 2 and hot or acc, math.max(60, 255 - k * 38)))
          if k >= 1 then ring(g, cx, y1 - 2, r - 3, alpha(acc, 80)) end
        end
        if k < 3 then
          for i = 0, 5 do
            local a = i / 6 * 2 * math.pi + 0.4
            dot(g, cx + math.cos(a) * (h * 0.55 + k * 3), (y0 + y1) / 2 + math.sin(a) * (h * 0.45 + k * 2), hot)
          end
        end
      end
    end
    out[k + 1] = g
  end
  return out
end

local function toImage(g)
  local img = Image(FW, FH, ColorMode.RGB)
  for y = 0, FH - 1 do for x = 0, FW - 1 do
    if pc.rgbaA(g[y][x]) > 0 then img:drawPixel(x, y, g[y][x]) end
  end end
  return img
end

-- ─── Uscita ─────────────────────────────────────────────────────────────

local IDS = ART.IDS

local done = {}
for _, id in ipairs(IDS) do
  local sheet = Image(FW * 8, FH * 9, ColorMode.RGB)
  local spr = Sprite(FW, FH, ColorMode.RGB)
  app.transaction(function()
    local n = 0
    for pi, pose in ipairs(POSES) do
      for phase = 1, 3 do
        local fr = frames(id, pose, phase)
        local row = (pi - 1) * 3 + (phase - 1)
        for k, g in ipairs(fr) do
          local img = toImage(g)
          sheet:drawImage(img, Point((k - 1) * FW, row * FH))
          n = n + 1
          if n > 1 then spr:newEmptyFrame() end
          spr:newCel(spr.layers[1], spr.frames[n], img, Point(0, 0))
          spr.frames[n].duration = MS[pose] / 1000
        end
        spr:newTag(n - 7, n).name = pose .. "_" .. phase
      end
    end
    spr.layers[1].name = id
  end)
  spr:saveAs(ROOT .. "art/aseprite/bosses/" .. id .. ".aseprite")
  spr:close()
  sheet:saveAs(ROOT .. "godot/assets/anim/boss_" .. id .. ".png")
  done[#done + 1] = '"' .. id .. '"'
end

local out = io.open(ROOT .. "godot/assets/anim/bosses.json", "w")
out:write(string.format('{"w":%d,"h":%d,"frames":8,"poses":["idle","windup","act"],"ms":{"idle":%d,"windup":%d,"act":%d},"ids":[%s]}\n',
  FW, FH, MS.idle, MS.windup, MS.act, table.concat(done, ",")))
out:close()
return #done .. " boss animati"
