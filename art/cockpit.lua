-- The inside of the tank, as it was first drawn: a script for Aseprite.
--
-- Run it from Aseprite (File > Scripts) or with `aseprite -b -script`, and it
-- writes cockpit.aseprite and cockpit.png beside itself.  The game is built
-- from cockpit.png (tools/mkhull.py); the picture can just as well be changed
-- by hand in Aseprite and exported again, and then this script is only how
-- it began -- running it again would draw over the changes.
--
-- 160 by 200 in the CPC's mode 0: sixteen pens, pixels twice as wide as they
-- are tall, which the sprite is told so that it looks right while it is
-- worked on.  Only the left half is drawn; every pixel is put down again
-- mirrored, because the game keeps one half and reflects it.
local OUT = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""

local INK = {            -- the game's sixteen pens, as the CPC shows them
  {0,0,0}, {0,0,128}, {0,0,255}, {255,0,0}, {128,0,0}, {0,128,128},
  {0,255,255}, {255,255,255}, {128,128,0}, {255,128,0}, {0,128,0},
  {0,255,0}, {128,0,128}, {255,0,255}, {128,255,0}, {128,128,128} }
local K, B, BB, RR, R4, T, C, W, Y, O, G, GG, MM, S = 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15

local spr = Sprite(160, 200, ColorMode.INDEXED)
spr.pixelRatio = Size(2, 1)
local pal = Palette(16)
for i, c in ipairs(INK) do pal:setColor(i - 1, Color{ r = c[1], g = c[2], b = c[3], a = 255 }) end
spr:setPalette(pal)

local img = Image(160, 200, ColorMode.INDEXED)
local function P(x, y, c)
  if x >= 0 and x < 80 and y >= 0 and y < 200 then
    img:drawPixel(x, y, c)
    img:drawPixel(159 - x, y, c)
  end
end
local function R(x0, y0, x1, y1, c) for y = y0, y1 do for x = x0, x1 do P(x, y, c) end end end
local function H(x0, x1, y, c) R(x0, y, x1, y, c) end
local function V(x, y0, y1, c) R(x, y0, x, y1, c) end
local function BOX(x0, y0, x1, y1, c) H(x0, x1, y0, c) H(x0, x1, y1, c) V(x0, y0, y1, c) V(x1, y0, y1, c) end
local function RIVET(x, y, c) P(x, y, c or S) P(x, y + 1, K) end

-- ---------------------------------------------------------------- the wall
R(0, 0, 79, 199, B)
V(0, 0, 199, K)
-- a rib, floor to roof, and the lit edge of the plates beside it
V(2, 0, 133, K) V(3, 0, 133, T) V(4, 0, 133, S) V(5, 0, 133, S) V(6, 0, 133, K)
for y = 10, 122, 16 do RIVET(4, y, W) end
V(7, 0, 133, BB)
-- three plates, a seam between each, and rivets either side of a seam
for _, y in ipairs{39, 95} do
  H(7, 26, y, K) H(7, 26, y + 1, T)
  for _, x in ipairs{9, 12, 21, 24} do RIVET(x, y - 4) RIVET(x, y + 4) end
end
-- a conduit down the wall, clamped to it three times
V(15, 0, 133, K) V(16, 0, 133, T) V(17, 0, 133, S) V(18, 0, 133, T)
for _, y in ipairs{20, 66, 112} do
  H(14, 19, y, S) H(14, 19, y + 1, S) H(14, 19, y + 2, T) H(14, 19, y + 3, K)
  P(14, y + 1, K) P(19, y + 1, K)
end
-- a gauge up by the roof
for dy = -6, 6 do
  local w = math.floor(3.4 * math.sqrt(1 - (dy / 6.5) ^ 2) + 0.5)
  H(11 - w, 11 + w, 22 + dy, S)
  if w > 1 then H(12 - w, 10 + w, 22 + dy, K) end
end
P(11, 17, W) P(12, 19, RR) P(12, 20, RR) P(11, 21, RR) P(11, 22, W)
-- two lamps in a box
BOX(8, 52, 13, 80, K) R(9, 53, 12, 79, T)
R(10, 57, 11, 61, RR) P(10, 57, W) H(10, 11, 61, R4)
R(9, 64, 12, 66, S)
R(10, 70, 11, 74, GG) P(10, 70, W) H(10, 11, 74, G)
-- a lever in its slot
BOX(9, 101, 12, 124, K) R(10, 102, 11, 123, K)
R(9, 107, 12, 111, S) H(9, 12, 107, W) H(9, 12, 111, T) H(9, 12, 112, K)
-- the maker's plate
BOX(19, 56, 25, 76, K) R(20, 57, 24, 75, S)
H(20, 24, 57, W) H(20, 24, 75, T)
H(21, 23, 61, K) H(21, 22, 64, K) H(21, 23, 67, K) H(21, 21, 70, K)
P(20, 58, K) P(24, 58, K) P(20, 74, K) P(24, 74, K)
-- a grille up by the roof
BOX(19, 12, 25, 30, K)
for y = 13, 29 do H(20, 24, y, (y % 2 == 1) and T or K) end
-- and a caution plate down by the dash
BOX(19, 100, 25, 113, K)
for y = 101, 112 do for x = 20, 24 do P(x, y, (((x * 2 + y) // 4) % 2 == 0) and Y or K) end end

-- ----------------------------------------------------- the slit and its frame
R(27, 0, 79, 133, K)
R(28, 2, 79, 131, T)
R(30, 5, 79, 129, S)
H(31, 79, 128, W)
R(32, 8, 79, 127, K)
for _, x in ipairs{39, 55, 71} do RIVET(x, 3, W) end
for y = 20, 116, 24 do RIVET(28, y, W) P(29, y + 1, K) end
P(28, 2, K) P(28, 3, K) P(29, 4, K) P(30, 5, K) P(30, 6, K) P(31, 7, K)
P(30, 129, K) P(29, 130, K) P(28, 131, K)

-- ---------------------------------------------------------------- the dash
R(0, 134, 79, 186, T)
R(0, 187, 79, 199, B)
H(0, 79, 134, W) H(0, 79, 135, S)
for x = 3, 67, 16 do P(x, 135, K) end
H(0, 79, 187, K)
V(0, 134, 199, K)
H(0, 79, 198, K) H(0, 79, 199, K)
-- four lights down the edge
for i, c in ipairs{GG, GG, O, RR} do
  local y = 136 + i * 10
  R(2, y, 3, y + 2, c) H(2, 3, y + 3, K)
end
-- the glass on the left (and, mirrored, the scanner's on the right)
BOX(6, 136, 54, 186, K)
R(7, 137, 53, 185, S)
H(7, 53, 137, W)
BOX(8, 139, 52, 183, T)
R(9, 140, 51, 182, K)
P(9, 140, T) P(51, 140, T) P(9, 182, T) P(51, 182, T)
P(7, 138, K) P(53, 138, K) P(7, 184, K) P(53, 184, K)
P(30, 138, K) P(30, 184, K) P(7, 161, K) P(53, 161, K)
-- slats under it
BOX(8, 189, 52, 197, K)
for y = 190, 196 do H(9, 51, y, (y % 2 == 0) and S or K) end
-- the orders' window, in the middle
BOX(57, 136, 79, 148, K)
R(58, 137, 79, 147, S)
H(58, 79, 137, W)
BOX(59, 138, 79, 146, T)
R(60, 139, 79, 145, K)
-- a dial under it
for dy = -16, 16 do
  local w = math.floor(8.5 * math.sqrt(1 - (dy / 16.5) ^ 2) + 0.5)
  local wi = 0
  if math.abs(dy) < 14 then wi = math.floor(7 * math.sqrt(1 - (dy / 14.5) ^ 2) + 0.5) end
  local c = S
  if dy < -8 then c = W elseif dy > 8 then c = T end
  if w > 0 then H(80 - w, 79, 168 + dy, c) end
  if wi > 0 then H(80 - wi, 79, 168 + dy, K) end
end
V(79, 155, 157, W) V(79, 179, 181, W) H(73, 74, 168, W)
P(75, 159, S) P(75, 177, S)
V(79, 159, 167, RR) V(79, 168, 169, S)
-- three lamps beside it
for i, c in ipairs{ {RR, R4}, {O, Y}, {GG, G} } do
  local y = 141 + i * 11
  BOX(61, y, 66, y + 7, K) R(62, y + 1, 65, y + 6, c[1]) H(62, 65, y + 6, c[2]) P(62, y + 1, W)
end
-- chevrons along the bottom
BOX(59, 189, 79, 197, K)
for y = 190, 196 do for x = 60, 79 do P(x, y, (((x * 2 + y) // 4) % 2 == 0) and Y or K) end end

-- -------------------------------------------- put it in the sprite and save
app.activeSprite = spr
app.activeLayer = spr.layers[1]
app.command.BackgroundFromLayer()
spr.layers[1]:cel(1).image = img
-- a second layer, not shown and so not exported: where the game writes, and
-- where the picture therefore has to stay black
local g = spr:newLayer()
g.name = "where the game writes"
local gi = Image(160, 200, ColorMode.INDEXED)
local function GB(x0, y0, x1, y1)
  for x = x0, x1 do gi:drawPixel(x, y0, MM) gi:drawPixel(x, y1, MM) end
  for y = y0, y1 do gi:drawPixel(x0, y, MM) gi:drawPixel(x1, y, MM) end
end
GB(32, 8, 127, 127) GB(10, 141, 50, 181) GB(109, 141, 149, 181) GB(60, 140, 99, 144)
spr:newCel(g, 1, gi, Point(0, 0))
g.isVisible = false
spr:saveAs(OUT .. "cockpit.aseprite")
spr:saveCopyAs(OUT .. "cockpit.png")
print("saved", spr.width, spr.height, #spr.layers, spr.layers[1].isBackground, spr.layers[2].isVisible)
