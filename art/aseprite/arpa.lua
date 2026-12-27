-- L'Arpa e le sue varianti (senza finestra):  aseprite.exe -b --script art/aseprite/arpa.lua
-- Vista di fianco verso destra: la cassa sta contro la spalla di chi suona, la colonna dalla parte del bersaglio.
-- Righe: modello (arpa, lira, da concerto). Colonne: a riposo, poi due fotogrammi di vibrazione per ogni corda
-- dell'arpeggio (4 passi; l'ultimo è la nota forte: vibrano tutte).
-- Esce: godot/assets/anim/arpa.png/.json (con i punti dove pizzicano le dita) e art/aseprite/preview_arpa.png.

local ROOT = "C:/Users/loren/Desktop/RogueLite/"
local R = dofile(ROOT .. "art/aseprite/raster_kit.lua")
local bar = R.bar
local W, H, STEPS = 32, 40, 4

local GOLD = { "#fff2b0", "#ffcf5c", "#b87a24" }
local WOOD = { "#c8884e", "#8a5230", "#4e2c1a" }
local PALE = { "#f6d8a0", "#cf9a58", "#85562e" }
local DARK = { "#a85a6a", "#6e2f48", "#3c1830" }
local JADE = { "#b8f8c8", "#4fb884", "#256a5c" }
local STRING, LIT, STRONG = "#e8e4d0", "#9dff9a", "#fffbe0"
local RED, BLUE = "#e0506a", "#6a9aff" -- le corde del Do e del Fa, come sulle arpe vere

-- strings: { x, y0, y1, colore }
local MODELS = {
  { id = "base", parts = {
      bar(-6, -6, 5, 10, 1.8, WOOD), bar(3, 10.5, 8, 10.5, 1.2, WOOD),
      bar(7, -9, 7, 9, 1.2, GOLD),
      bar(-6, -7, -3, -6.5, 1.3, GOLD), bar(-3, -6.5, 2, -9, 1.3, GOLD), bar(2, -9, 7, -10, 1.3, GOLD),
      bar(7, -11, 7, -11, 1.9, GOLD) },
    strings = { { -4, -5, -4, STRING }, { -2, -5, 0, RED }, { 0, -6, 3, STRING }, { 2, -7, 6, STRING }, { 4, -8, 8, BLUE } },
    hold = { 6, 0 } },
  { id = "lira", parts = {
      bar(-3, 5, 3, 5, 2.4, PALE), bar(-4, 4, -5, -1, 1.1, PALE), bar(-5, -1, -4, -6, 1.0, PALE), bar(4, 4, 5, -1, 1.1, PALE), bar(5, -1, 4, -6, 1.0, PALE),
      bar(-5, -5, 5, -5, 0.9, JADE), bar(-4.5, -7, -4.5, -7, 1.0, GOLD), bar(4.5, -7, 4.5, -7, 1.0, GOLD), bar(0, 5.5, 0, 5.5, 0.9, JADE) },
    strings = { { -3, -4, 3, STRING }, { -1, -4, 3, RED }, { 1, -4, 3, STRING }, { 3, -4, 3, BLUE } },
    hold = { 1, 7 } },
  { id = "concerto", parts = {
      bar(-9, -8, 6, 14, 2.4, DARK), bar(3, 15.5, 12, 15.5, 1.7, DARK), bar(5, 17, 12, 17, 0.8, GOLD),
      bar(10, -12, 10, 13, 1.7, GOLD), bar(8.5, 11.5, 11.5, 11.5, 1.6, GOLD), bar(8.5, -8, 11.5, -8, 1.5, GOLD),
      bar(-9, -10, -5, -8.5, 1.7, GOLD), bar(-5, -8.5, 2, -12.5, 1.7, GOLD), bar(2, -12.5, 9, -13.5, 1.7, GOLD),
      bar(8, -16, 8, -16, 1.1, GOLD), bar(12, -16, 12, -16, 1.1, GOLD), bar(10, -15, 10, -17, 1.5, GOLD), bar(10, -14.5, 10, -14.5, 1.1, JADE),
      bar(-9, -10, -9, -10, 1.1, JADE) },
    strings = { { -7, -7, -3, STRING }, { -5, -6, -1, RED }, { -3, -7, 2, STRING }, { -1, -8, 5, STRING }, { 1, -9, 8, BLUE }, { 3, -10, 11, STRING }, { 5, -10, 13, STRING }, { 7, -11, 14, RED } },
    hold = { 9, 1 } },
}

local COLS = 1 + STEPS * 2
local sheet = Image(W * COLS, H * #MODELS, ColorMode.RGB)
local meta = {}
for mi, M in ipairs(MODELS) do
  local n = #M.strings
  local pluck = {}
  -- La corda pizzicata a ogni passo: dalle lunghe (colonna) alle corte (spalla).
  local function at(step) return n - math.floor((step - 1) * (n - 1) / (STEPS - 1) + 0.5) end
  for s = 1, STEPS do
    local st = M.strings[at(s)]
    pluck[s] = string.format("[%d, %d]", st[1], math.floor((st[2] + st[3]) / 2))
  end
  for c = 0, COLS - 1 do
    local step, vib = (c + 1) // 2, (c % 2 == 1) and 1 or -1
    local img = R.render(M.parts, 0, W, H)
    for i, s in ipairs(M.strings) do
      local strong = step == STEPS
      local hit = step > 0 and (strong or at(step) == i)
      local len = s[3] - s[2]
      for y = s[2], s[3] do
        -- La corda che vibra si gonfia al centro, da una parte e dall'altra.
        local mid = len > 3 and y > s[2] + len * 0.25 and y < s[3] - len * 0.25
        local dx = (hit and mid) and vib * ((strong and i % 2 == 0) and -1 or 1) or 0
        img:drawPixel(W // 2 + s[1] + dx, H // 2 + y, R.hex(hit and (strong and STRONG or LIT) or s[4]))
      end
    end
    sheet:drawImage(img, Point(c * W, (mi - 1) * H))
  end
  meta[mi] = string.format('"%s": {"row": %d, "hold": [%d, %d], "pluck": [%s]}', M.id, mi - 1, M.hold[1], M.hold[2], table.concat(pluck, ", "))
end
sheet:saveAs(ROOT .. "godot/assets/anim/arpa.png")
local prev = Image(sheet.width, sheet.height, ColorMode.RGB)
prev:clear(R.hex("#3a3850"))
prev:drawImage(sheet, Point(0, 0))
prev:resize(sheet.width * 5, sheet.height * 5)
prev:saveAs(ROOT .. "art/aseprite/preview_arpa.png")
local fh = io.open(ROOT .. "godot/assets/anim/arpa.json", "wb")
fh:write(string.format('{"w": %d, "h": %d, "steps": %d, "models": {%s}}\n', W, H, STEPS, table.concat(meta, ", ")))
fh:close()
