-- Proiettili dei mini-boss della Navata rifatti (docs/plan/boss-redesign.md, sezioni 7 e 8), celle 8×8:
--   0 mazzo di chiavi (Sagrestano), 1 chiave singola, 2 nota verde-acqua (Cantoria).
-- Esce: godot/assets/anim/minibosses_fx.png. Uso: run_lua → return dofile(".../art/aseprite/minibosses_fx.lua")
local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local img = Image(32, 8, ColorMode.RGB)
local function hex(s) return Color { r = tonumber(s:sub(2, 3), 16), g = tonumber(s:sub(4, 5), 16), b = tonumber(s:sub(6, 7), 16), a = 255 } end
local function shape(ox, rows, pal)
  for y, row in ipairs(rows) do
    for x = 1, #row do
      local ch = row:sub(x, x)
      if pal[ch] then img:drawPixel(ox + x - 1, y - 1, hex(pal[ch])) end
    end
  end
end
local pal = { ["#"] = "#080a14", o = "#d8b450", O = "#fff0b0", d = "#8a6a28", g = "#7ff0d0", G = "#e8fff8", k = "#2a8a78" }
shape(0, { ".####...", "#oOo#...", "#o.o####", "#oOo#Oo#", ".####dd#", "..#o#.##", "..#O##..", "..###..." }, pal)
shape(8, { "........", ".###....", "#oO#####", "#o.oOoo#", "#oOd#d#d", ".###.#.#", "........", "........" }, pal)
shape(16, { "........", "....##..", "...#kg#.", "..#gGgk#", "..#ggGk#", "...#kk#.", "....##..", "........" }, pal)
img:saveAs(ROOT .. "godot/assets/anim/minibosses_fx.png")
return "minibosses_fx ok"
