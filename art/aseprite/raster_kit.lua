-- Rasterizzatore delle armi (lo caricano diapason.lua e arpa.lua): forme geometriche → pixel puliti, con la luce
-- dall'alto a sinistra a qualunque angolo e il contorno scuro di un pixel.
-- Una forma è { u0, v0, u1, v1, r, mat = { luce, tinta, ombra }, flat }: capsula, o barra squadrata se flat.

local INK = "#080a14"

local function hex(s)
  local n = tonumber(s:sub(2, 7), 16)
  return Color { r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255, a = 255 }
end
local cache = {}
local function ink(s) cache[s] = cache[s] or hex(s); return cache[s] end

local function dist(p, u, v)
  local du, dv = p.u1 - p.u0, p.v1 - p.v0
  local l2 = du * du + dv * dv
  if p.flat and l2 > 0 then
    local l = math.sqrt(l2)
    local a = ((u - p.u0) * du + (v - p.v0) * dv) / l
    local b = (-(u - p.u0) * dv + (v - p.v0) * du) / l
    local side = math.abs(b) - p.r
    return math.max(side, -a, a - l), -dv / l * b, du / l * b
  end
  local t = l2 > 0 and math.max(0, math.min(1, ((u - p.u0) * du + (v - p.v0) * dv) / l2)) or 0
  local x, y = u - p.u0 - t * du, v - p.v0 - t * dv
  return math.sqrt(x * x + y * y) - p.r, x, y
end

-- Fotogramma w×h con l'origine delle forme al centro.
local function render(parts, ang, w, h)
  local ca, sa = math.cos(ang), math.sin(ang)
  local grid = {}
  for y = 1, h - 2 do
    for x = 1, w - 2 do
      local px, py = x + 0.5 - w / 2, y + 0.5 - h / 2
      do
        local u, v = px * ca + py * sa, -px * sa + py * ca
        for i = #parts, 1, -1 do
          local d, nu, nv = dist(parts[i], u, v)
          if d < 0.12 then
            -- Normale riportata sullo schermo, contro la luce in alto a sinistra.
            local nx, ny = nu * ca - nv * sa, nu * sa + nv * ca
            local l = (-0.55 * nx - 0.83 * ny) / parts[i].r
            grid[y * w + x] = parts[i].mat[l > 0.3 and 1 or (l < -0.35 and 3 or 2)]
            break
          end
        end
      end
    end
  end
  local img = Image(w, h, ColorMode.RGB)
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local k = y * w + x
      if grid[k] then img:drawPixel(x, y, ink(grid[k]))
      elseif grid[k - 1] or grid[k + 1] or grid[k - w] or grid[k + w] then img:drawPixel(x, y, ink(INK)) end
    end
  end
  return img
end

return { render = render, hex = hex, bar = function(u0, v0, u1, v1, r, mat, flat)
  return { u0 = u0, v0 = v0, u1 = u1, v1 = v1, r = r, mat = mat, flat = flat }
end }
