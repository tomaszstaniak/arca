-- Icons drawn from geometry to sit next to Gorilla, the default icon set of
-- AROS. None of that set's pictures is used here.
-- NAME: capture, dockbar, arca (programs), text (a text file), add (add to
-- Dockbar) and capture-mark, dockbar-mark, arca-mark (small, for the drawers).
--   aseprite -b --script-param name=NAME --script-param outdir=DIR --script icons.lua
-- Writes DIR/NAME.png and DIR/NAME-selected.png.
local outdir = app.params.outdir
local pc = app.pixelColor
local N, K = 64, tonumber(app.params.k or 8)
local sqrt, abs, max, min, floor = math.sqrt, math.abs, math.max, math.min, math.floor
local BASE = 1.7              -- outer contour, px
local LINE = BASE
local BLACK, WHITE = {0, 0, 0}, {255, 255, 255}

local function box(u, v, u0, v0, u1, v1, r)   -- signed distance, rounded box
  local qx = abs(u - (u0 + u1) / 2) - (u1 - u0) / 2 + r
  local qy = abs(v - (v0 + v1) / 2) - (v1 - v0) / 2 + r
  local ax, ay = max(qx, 0), max(qy, 0)
  return sqrt(ax*ax + ay*ay) + min(max(qx, qy), 0) - r
end
local function seg(x, y, x0, y0, x1, y1, r)   -- signed distance, thick line
  local dx, dy = x1 - x0, y1 - y0
  local t = max(0, min(1, ((x-x0)*dx + (y-y0)*dy) / (dx*dx + dy*dy)))
  return sqrt((x-x0-dx*t)^2 + (y-y0-dy*t)^2) - r
end
local function near(f, x, y)                   -- f as a distance in pixels
  local d, e = f(x, y), 0.05
  if d <= 0 or d > 8 then return d end
  local gx, gy = (f(x+e, y) - f(x-e, y)) / (2*e), (f(x, y+e) - f(x, y-e)) / (2*e)
  return d / max(0.3, sqrt(gx*gx + gy*gy))
end
local function mix(a, b, t)
  t = max(0, min(1, t))
  return { a[1]+(b[1]-a[1])*t, a[2]+(b[2]-a[2])*t, a[3]+(b[3]-a[3])*t }
end


local function badge(x, y, hi, lo, rim, glyph)   -- disc, lower right
  local dx, dy = x - 51.5, y - 50.5
  local d = sqrt(dx*dx + dy*dy)
  local R = 11.3
  if d > R then return nil end
  if d > R - LINE then return BLACK end
  if glyph(dx, dy) then return WHITE end
  if d > R - LINE - 0.9 then return rim end
  return mix(hi, lo, (dy + 9) / 18)
end
local function camera(dx, dy)
  local lens = sqrt(dx*dx + (dy - 0.8)^2)
  if lens <= 1.5 then return true end
  return lens > 2.8 and min(box(dx, dy, -6, -3, 6, 4.8, 1.1), box(dx, dy, -2.7, -5, 2.7, 0, 0.8)) <= 0
end
local function plus(dx, dy) return min(box(dx, dy, -5.4, -1.6, 5.4, 1.6, 0.4), box(dx, dy, -1.6, -5.4, 1.6, 5.4, 0.4)) <= 0 end

local monitor, dock
do

-- Screen space of the monitor: u to the right and slightly down, v down.
local CX, CY = 29, 24.8
local UX, UY, VX, VY = 0.985, 0.15, -0.10, 0.99
local DET = UX * VY - UY * VX
local function toFront(x, y)
  local dx, dy = x - CX, y - CY
  return (dx * VY - dy * VX) / DET, (dy * UX - dx * UY) / DET
end
local function front(u, v) return box(u, v, -23.5, -16.8, 23.5, 17, 3) end
local function side(x, y)                     -- thickness, to the right and up
  local d = 99
  for t = 0, 5 do local u, v = toFront(x - t, y + t * 0.35); d = min(d, front(u, v)) end
  return d
end
local function ellipse(x, y, cx, cy, rx, ry)
  local k = sqrt(((x-cx)/rx)^2 + ((y-cy)/ry)^2)
  return (k - 1) * min(rx, ry)
end
local function base(x, y) return min(ellipse(x, y, 29, 53.5, 17, 5.2), ellipse(x, y, 29, 56, 17, 5.2)) end
local function neck(x, y) return box(x, y, 23, 38, 35, 53, 1) end

local SX0, SY0, SX1, SY1 = -19.5, -13, 19.5, 12.5         -- picture area
local MX0, MY0, MX1, MY1 = -12.5, -8.3, 12.5, 8             -- selection frame
local function marks(u, v)                                -- its four corners
  local a, b = min(u - MX0, MX1 - u), min(v - MY0, MY1 - v)
  return min(box(a, b, -1.1, -1.1, 6, 1.1, 0.4), box(a, b, -1.1, -1.1, 1.1, 5.4, 0.4))
end

local function monitorColour(x, y)
  local u, v = toFront(x, y)
  local f = front(u, v)
  if f <= 0 then
    local p = box(u, v, SX0, SY0, SX1, SY1, 1)
    if p <= 0 then
      if p > -1 then return {14, 20, 36} end
      local m = marks(u, v)
      if m <= 0 then return WHITE end
      if m <= 0.9 then return {12, 32, 84} end
      local inside = u > MX0 and u < MX1 and v > MY0 and v < MY1
      local c = mix({84, 142, 220}, {24, 62, 140}, (v - SY0) / 27)
      if inside then c = mix({156, 204, 252}, {72, 132, 216}, (v - MY0) / 17) end
      if v < 3 - (u + 20) * 0.28 then c = mix(c, WHITE, 0.16) end       -- gloss
      return c
    end
    if box(u, v, -19, 13.9, -15.6, 15.5, 0.6) <= 0 then return {112, 214, 50} end
    if f > -1.1 and (v < -13 or u < -20) then return WHITE end           -- lit rim
    return mix({250, 250, 251}, {176, 181, 190}, (u + 23) / 47 * 0.45 + (v + 18) / 35 * 0.6)
  end
  local s = side(x, y)
  if s <= 0 then
    if f <= 0.8 then return {30, 32, 38} end
    return mix({150, 155, 166}, {84, 90, 102}, (v + 18) / 35)
  end
  if near(side, x, y) <= LINE then return BLACK end
  local n, b = neck(x, y), base(x, y)
  if n <= 0 then return mix({150, 155, 165}, {66, 71, 82}, (x - 22) / 13) end
  if n <= 1.1 and y < 54 then return BLACK end
  if b <= 0 then
    local top = ellipse(x, y, 29, 53.5, 17, 5.2)
    if top <= 0 then return mix({250, 250, 251}, {176, 181, 190}, (x - 12) / 34) end
    if top <= 0.6 then return {92, 98, 110} end
    return mix({160, 165, 175}, {96, 102, 114}, (x - 12) / 34)
  end
  if min(near(base, x, y), n) <= LINE then return BLACK end
end


monitor = monitorColour
end
do
local dockColour

-- A box seen from above: a runs along the bar (right, up), b towards the
-- viewer (right, down), h upwards.
local X0, Y0 = 2.6, 45.5
local AX, AY, BX, BY = 0.94, -0.27, 0.62, 0.50
local DET = AX * BY - AY * BX
local function toTop(x, y, h)
  local dx, dy = x - X0, y + h - Y0
  return (dx * BY - dy * BX) / DET, (dy * AX - dx * AY) / DET
end
local function toWall(x, y, b)                -- upright plane at depth b
  local a = (x - X0 - b * BX) / AX
  return a, Y0 + a * AY + b * BY - y
end

local LEN, DEPTH, HIGH = 51, 17, 7
local function top(x, y, h)
  local a, b = toTop(x, y, h)
  return box(a, b, 0, 0, LEN, DEPTH, 3.5), a, b
end
local function slab(x, y)
  local d = 99
  for h = 0, HIGH do d = min(d, (top(x, y, h))) end
  return d
end

local function terminal(a, h)
  if min(seg(a, h, -3.6, 3, -0.8, 0.4, 0.8), seg(a, h, -0.8, 0.4, -3.6, -2.2, 0.8),
         seg(a, h, 0.6, -3, 3.8, -3, 0.8)) <= 0 then return WHITE end
end
local function compass(a, h)
  local d = sqrt(a*a + h*h)
  if d <= 1.1 then return {20, 60, 140} end
  local p, q = (a + h) * 0.7071, (a - h) * 0.7071         -- needle, 45 degrees
  if abs(p) / 5.6 + abs(q) / 2.1 <= 1 then
    return p > 0 and {255, 255, 255} or {176, 208, 246}
  end
  if d <= 7 and d > 5.9 then return {226, 240, 255} end
end
local function folder(a, h)
  if box(a, h, -4.6, -4, 4.6, 1.3, 0.7) <= 0 then return WHITE end
  if min(box(a, h, -4.6, -1, 4.6, 3, 0.5), box(a, h, -4.6, 0, -0.6, 4.6, 0.5)) <= 0
    then return {255, 222, 150} end
end
-- Tiles, the front one first: centre along the bar, size, colours, glyph.
local TILES = {
  { a = 25.6, s = 19, k = 1.12, hi = {112, 184, 255}, lo = {24, 88, 200}, edge = {14, 52, 128}, glyph = compass },
  { a = 8.4,  s = 14.4, k = 1.12, hi = {104, 112, 128}, lo = {30, 34, 44},  edge = {20, 22, 30},  glyph = terminal },
  { a = 42.8, s = 14.4, k = 1.12, hi = {255, 196, 84},  lo = {224, 122, 14}, edge = {146, 74, 6}, glyph = folder },
}
local FRONT, THICK = 10.5, 4                    -- depth of the tiles' faces

local function tileColour(x, y)
  local line = 99
  for _, t in ipairs(TILES) do
    if line <= 1 then return BLACK end                    -- parts the tiles
    local a, h = toWall(x, y, FRONT)
    a, h = a - t.a, h - HIGH - t.s / 2
    local r = t.s / 2
    local f = box(a, h, -r, -r, r, r, 3)
    if f <= 0 then
      local g = t.glyph(a / t.k, h / t.k)
      if g then return g end
      if f > -1 and (h > r - 3 or a < -r + 1) then return mix(t.hi, WHITE, 0.6) end
      return mix(t.hi, t.lo, (r - h) / t.s)
    end
    local e = f
    for b = 1, THICK do
      local p, q = toWall(x, y, FRONT - b)
      e = min(e, box(p - t.a, q - HIGH - r, -r, -r, r, r, 3))
    end
    if e <= 0 then return f <= 0.6 and BLACK or t.edge end
    line = min(line, e)
  end
  return nil, line
end

dockColour = function(x, y)
  local c, line = tileColour(x, y)
  if c then return c end
  if line <= 1.2 then return BLACK end
  local d, a, b = top(x, y, HIGH)
  if d <= 0 then
    if d > -1 then return WHITE end                       -- lit rim
    for _, t in ipairs(TILES) do                          -- contact shadow
      if box(a, b, t.a - t.s/2 + 1, FRONT, t.a + t.s/2 + 1.5, FRONT + 2.4, 1) <= 0 then
        return {140, 146, 158}
      end
    end
    return mix({250, 250, 251}, {190, 195, 204}, a / LEN * 0.6 + b / DEPTH * 0.4)
  end
  local s = slab(x, y)
  if s <= 0 then
    if d <= 0.6 then return {84, 90, 102} end
    local wa, wh = toWall(x, y, DEPTH)
    if box(wa, wh, 5, 1.7, 9, 3.7, 0.9) <= 0 then return {130, 230, 60} end
    return mix({176, 181, 191}, {96, 102, 114}, (x - 8) / 46)
  end
  if min(near(slab, x, y), line) <= LINE then return BLACK end
end

dock = dockColour
end

-- Smooth closed curves: points of the pouch picture, 1254 units wide.
local function curve(p, open)
  local o, n = {}, #p
  for i = 1, n do
    local a, b, c, d = p[(i-2)%n+1], p[i], p[i%n+1], p[(i+1)%n+1]
    if b[3] or c[3] and b[3] then o[#o+1] = {b[1], b[2]} else
    for k = 0, 4 do
      local t = k / 5
      local function f(j)
        return 0.5 * (2*b[j] + (c[j]-a[j])*t + (2*a[j]-5*b[j]+4*c[j]-d[j])*t*t + (3*b[j]-a[j]-3*c[j]+d[j])*t*t*t)
      end
      o[#o+1] = {f(1), f(2)}
    end end
  end
  return o
end
local U = 0.0605
local function P(l) local r = curve(l); for _, q in ipairs(r) do q[1] = (q[1]-620)*U + 31.5; q[2] = (q[2]-137)*U + 3 end; return r end
local function poly(x, y, p)                  -- signed distance to a polygon
  local d, ins, n = 1e9, false, #p
  local j = n
  for i = 1, n do
    local a, b = p[i], p[j]
    local ex, ey, wx, wy = b[1]-a[1], b[2]-a[2], x-a[1], y-a[2]
    local t = max(0, min(1, (wx*ex + wy*ey) / (ex*ex + ey*ey + 1e-9)))
    local qx, qy = wx - ex*t, wy - ey*t
    d = min(d, qx*qx + qy*qy)
    if (a[2] > y) ~= (b[2] > y) and x < (b[1]-a[1])*(y-a[2])/(b[2]-a[2]) + a[1] then ins = not ins end
    j = i
  end
  return ins and -sqrt(d) or sqrt(d)
end
local BODY = P{{243,410},{268,345},{340,278},{440,236},{545,230},{640,245},{700,264,1},{765,196},{860,147},{945,134},{984,158},{962,215},{925,290},{906,370},{922,450},{955,520},{975,640,1},{330,640,1},{296,540},{254,462}}
local JAW = P{{247,428,1},{320,428},{400,452},{480,473},{556,466},{620,510},{655,560},{672,640,1},{340,640,1},{300,540},{258,470}}
local function pouch(x, y, orca)
  local u, v = (x - 31.5)/U + 620, (y - 3)/U + 137
  -- zip: slider, pull and teeth
  local function px(d) return d * U end
  local s = px(box(u, v, 548, 598, 690, 720, 50))
  local pull = px(poly and box(u, v, 535 + max(0, 880-v)*0.10, 690, 700 - max(0, 880-v)*0.10, 890, 45))
  local zip = min(s, pull)
  if zip <= 0 then
    if px(box(u, v, 580, 800, 655, 846, 22)) <= 0 then return {60, 66, 80} end
    return mix({255, 255, 255}, {150, 154, 164}, (v - 600)/290*0.6 + (u - 540)/160*0.5)
  end
  if zip <= 0.9*1 then return BLACK end
  local front = px(box(u, v, 185, 610, 1055, 1095, 150))
  if v < 760 then front = px(box(u, v, 185, 610, 1055, 1200, 30)) end
  local rimf = px(box(u, v, 176, 604, 1064, 694, 36))
  if rimf <= 0 then
    if rimf > -0.9 and v < 640 then return WHITE end
    return mix({246, 247, 249}, {146, 151, 162}, (v - 600)/95*0.6 + (u - 180)/880*0.5)
  end
  if rimf <= 0.8 and v > 640 then return BLACK end
  if front <= 0 then
    if u > 545 and u < 692 then
      if v > 880 then
        local k = (v - 880) % 62
        if (u < 632 and u > 556 and k > 6 and k < 44) or (u > 606 and u < 682 and (k > 37 or k < 13)) then return {226, 229, 235} end
      end
      return {14, 32, 66}
    end
    local c = mix({64, 166, 240}, {10, 66, 142}, (v - 690)/400*0.75 + abs(u - 470)/900*0.55)
    if front > -1 and u < 400 and v > 700 then c = mix(c, {170, 220, 255}, 0.5) end
    return c
  end
  if orca then
    local b = poly(x, y, BODY)
    if v < 612 and b <= 0 then
      local e = sqrt((u-543)^2 + (v-400)^2)
      if e < 16 and u < 545 and v < 398 then return WHITE end
      if e < 34 then return {8, 8, 12} end
      local a = 0.56; local du, dv = u - 672, v - 415
      if ((du*math.cos(a)+dv*math.sin(a))/132)^2 + ((-du*math.sin(a)+dv*math.cos(a))/66)^2 <= 1 then return {250, 250, 252} end
      if poly(x, y, JAW) <= 0 then return mix({255, 255, 255}, {196, 202, 214}, (v - 430)/190) end
      local g = sqrt(((u-400)/170)^2 + ((v-300)/62)^2)
      local c = mix({64, 70, 88}, {20, 22, 32}, (v - 220)/260)
      if g < 1 then c = mix({150, 162, 186}, c, g) end
      if u > 760 and v < 330 then c = mix({110, 120, 144}, c, abs((u - 830) - (330 - v)*0.45)/60) end
      return c
    end
    if v < 640 and b <= LINE*0.8 then return BLACK end
  end
  local back = px(box(u, v, 185, 484, 1055, 800, 92))
  if back <= 0 then
    if back > -2 then return mix({250, 250, 252}, {150, 155, 166}, (u - 180)/880) end
    if back > -2 - 0.7 then return BLACK end
    return mix({6, 22, 50}, {22, 70, 132}, (u - 200)/850)
  end
  local o = min(back, rimf, front)
  if o <= LINE then return BLACK end
  if orca and v < 640 and poly(x, y, BODY) <= LINE then return BLACK end
end

local function page(x, y)
  local a = math.rad(-7)
  local dx, dy = x - 32, y - 32
  local u, v = dx*math.cos(a) + dy*math.sin(a), -dx*math.sin(a) + dy*math.cos(a)
  local L, T, R, B, F = -20, -26, 20, 26, 12
  local s = box(u, v, L, T, R, B, 2)
  local cut = ((u - (R - F)) - (v - T)) * 0.7071       -- the folded corner
  local d = max(s, cut)
  if d <= 0 then
    local fold = max(box(u, v, R - F, T, R + 5, T + F, 1.5), cut)
    if fold <= 0 then return mix({255, 255, 255}, {176, 184, 198}, (u - (R-F))/F*0.6 + 0.2) end
    if fold <= 1 then return BLACK end
    if box(u, v, -14.5, -19.5, 3, -15, 0.6) <= 0 then return mix({98, 172, 252}, {24, 88, 200}, (v + 20)/5) end
    for i = 0, 5 do
      local e = (i == 5) and 3 or (i == 2 and 9 or 14.5)
      if box(u, v, -14.5, -9.6 + i*5.6, e, -7.4 + i*5.6, 0.5) <= 0 then return {126, 136, 154} end
    end
    if d > -1.1 and u < 0 then return WHITE end
    return mix({255, 255, 255}, {204, 209, 219}, (u - L)/40*0.4 + (v - T)/52*0.6)
  end
  if d <= LINE then return BLACK end
end

local function small(f, ox, oy, s, x, y)
  LINE = BASE / s * 0.8
  local c = f((x - ox)/s, (y - oy)/s)
  LINE = BASE
  return c
end
local orca = function(x, y) return pouch(x, y, true) end
local ICONS = {
  capture = function(x, y) return badge(x, y, {255, 168, 62}, {214, 88, 10}, {255, 214, 150}, camera) or monitor(x, y) end,
  dockbar = dock,
  arca = orca,
  text = page,
  ["capture-mark"] = function(x, y) return small(monitor, 0, 0, 0.5, x, y) end,
  ["dockbar-mark"] = function(x, y) return small(dock, 0, 0, 0.56, x, y) end,
  ["arca-mark"] = function(x, y) return small(orca, 0, 0, 0.5, x, y) end,
  add = function(x, y) return badge(x, y, {120, 214, 96}, {22, 132, 40}, {190, 244, 170}, plus) or dock(x + 0.5, y + 6) end,
}
local NAME = app.params.name
local colour = ICONS[NAME]

-- Render with K x K samples per pixel, premultiplied.
local art = {}
for y = 0, N - 1 do for x = 0, N - 1 do
  local r, g, b, a = 0, 0, 0, 0
  for j = 0, K - 1 do for i = 0, K - 1 do
    local c = colour(x + (i + 0.5) / K, y + (j + 0.5) / K)
    if c then r = r + c[1]; g = g + c[2]; b = b + c[3]; a = a + 1 end
  end end
  local q = K * K
  art[y*N+x] = { r/q, g/q, b/q, a/q }
end end

-- Soft shadow to the lower right; the selected state is the same at 70 %.
local out, sel = Image(N, N, ColorMode.RGB), Image(N, N, ColorMode.RGB)
local function al(x, y) return (x >= 0 and y >= 0 and x < N and y < N) and art[y*N+x][4] or 0 end
for y = 0, N - 1 do for x = 0, N - 1 do
  local s, k = 0, {1, 2, 1}
  for j = -1, 1 do for i = -1, 1 do s = s + al(x-1+i, y-1+j) * k[i+2] * k[j+2] / 16 end end
  local c = art[y*N+x]
  local a = c[4] + 0.3 * s * (1 - c[4])
  if a > 0.01 then
    local function ch(v, f) return min(255, floor(v / a * f + 0.5)) end
    local A = floor(a * 255 + 0.5)
    out:drawPixel(x, y, pc.rgba(ch(c[1],1), ch(c[2],1), ch(c[3],1), A))
    sel:drawPixel(x, y, pc.rgba(ch(c[1],.7), ch(c[2],.7), ch(c[3],.7), A))
  end
end end
out:saveAs(outdir .. "/" .. NAME .. ".png")
sel:saveAs(outdir .. "/" .. NAME .. "-selected.png")
