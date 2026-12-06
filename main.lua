--- debuggers

-- https://github.com/pkulchenko/MobDebug in e.g. ZeroBrane Studio IDE
if arg[#arg] == "-debug" then require("mobdebug").start() end -- see docs

-- https://love2d.org/forums/viewtopic.php?t=88570
-- https://stackoverflow.com/questions/65066037/how-to-debug-lua-love2d-with-vscode
-- tomblind.local-lua-debugger-vscode in Microsoft VisualStudio Code: see also ".vscode/launch.json"
if os.getenv("LOCAL_LUA_DEBUGGER_VSCODE") == "1" then require("lldebugger").start() end -- see docs

-- global objects:

function love.load()
  love.window.setTitle("Love2D - Concave Polygon PIP Algorithm ( concavity removal re-formulation technique ) ")
  love.window.setMode(500, 500, { resizable = true }) -- set window size
  -- from: http://notebook.kulchenko.com/zerobrane/love2d-debugging
  if arg[#arg] == "-debug" then require("mobdebug").start() end
end

-- current polygon ( initially empty , add vertices with mouse )
-- poligono corrente (inizialmente vuoto, aggiungi vertici con il mouse)
local polygon = {} -- initially empty

-- example polygons
-- note: "concave polygon" support check
local polygon1 = { { x = 50, y = 50 }, { x = 50, y = 100 }, { x = 70, y = 70 }, { x = 100, y = 100 }, { x = 100, y = 50 }, } -- concave

local polygon2 = { { x = 50, y = 50 }, { x = 50, y = 100 }, { x = 70, y = 70 }, { x = 100, y = 100 }, { x = 100, y = 50 }, } -- concave

-----------------------------------
-- https://love2d.org/forums/viewtopic.php?p=239370#p239370
-- DEPRECATED reference: convex-only, boundary excluded. Prefer in_polygon (or in_convex_polygon).
local function inside_polygon(polygon, point)
  for i = 1, #polygon do
    local p1 = polygon[i]
    local p2 = polygon[(i % #polygon) + 1]
    if cross(p1, p2, point) >= 0 then
      return false
    end
  end
  return true
end
-----------------------------------

function draw_polygon(polygon)
  for x = 0, 500 do
    for y = 0, 500 do
      local is_inside
      is_inside = in_polygon({ x = x, y = y }, polygon) -- concave polygons also. such as 5-pointed stars.
      ---is_inside = inside_polygon(polygon2, { x = x, y = y }) -- convex polygons only. not concave. such as triangles.
      if is_inside then
        love.graphics.points({ { x, y } })
      end
    end
  end
end

function set_polygon(new)
  polygon = new
end

function love.draw()
  draw_polygon(polygon)
end

function sign(x)
  if x == 0 then
    return 0
  elseif x > 0 then
    return 1
  else
    return -1
  end
end

-- ---- primitives -----------------------------------------------------------

-- signed area of triangle (a, b, c): the 2D cross product of (b - a) and (c - a).
-- This single value is the atomic "half-plane" quantity used throughout.
function cross(a, b, c)
  return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
end

-- which half-plane of the directed line a -> b contains point p (+1 / 0 / -1).
function halfplane(p, a, b)
  return sign(cross(a, b, p))
end

-- sign of the polygon's signed area (shoelace sum): +1 or -1 (0 = degenerate).
function winding(polygon)
  local sum = 0
  for i = 1, #polygon do
    local a = polygon[i]
    local b = polygon[(i % #polygon) + 1]
    sum = sum + a.x * b.y - b.x * a.y
  end
  return sign(sum)
end

-- true if p is inside or on the boundary of triangle (a, b, c), any winding.
function point_in_triangle(p, a, b, c)
  local d1 = cross(a, b, p)
  local d2 = cross(b, c, p)
  local d3 = cross(c, a, p)
  local has_neg = (d1 < 0) or (d2 < 0) or (d3 < 0)
  local has_pos = (d1 > 0) or (d2 > 0) or (d3 > 0)
  return not (has_neg and has_pos)
end

-- true only if p is strictly inside triangle (a, b, c), any winding.
-- (used to test whether a candidate ear/mouth triangle is "empty").
function point_in_triangle_strict(p, a, b, c)
  local d1 = cross(a, b, p)
  local d2 = cross(b, c, p)
  local d3 = cross(c, a, p)
  return (d1 > 0 and d2 > 0 and d3 > 0) or (d1 < 0 and d2 < 0 and d3 < 0)
end

-- DEPRECATED alias: use halfplane(p, a, b) instead.
function side(px, p1, p2)
  return halfplane(px, p1, p2)
end

function ring_index(index, size)
  if index <= size then
    if index < 1 then
      return index + size
    else
      return index
    end
  else
    return index - size
  end
end

-- point: a given point { x = .., y = .. }, polygon: a polygon (list of points).
-- Winding-independent: the point must lie on the same side (or on the boundary)
-- of every edge. Returns true for inside, false for outside.
function in_convex_polygon(point, polygon)
  if #polygon < 3 then return false end

  local seen_neg = false
  local seen_pos = false
  for i = 1, #polygon do
    local d = cross(polygon[i], polygon[(i % #polygon) + 1], point)
    if d < 0 then
      seen_neg = true
    elseif d > 0 then
      seen_pos = true
    end
    if seen_neg and seen_pos then
      return false
    end
  end

  return true
end

-- ---- concave test by DIFFERENCE : convex core minus notch triangles -------

-- Corrected mouth-removal algorithm (see geometric.js for the full rationale).
-- Represents a concave polygon as:  polygon = convex_core MINUS notch triangles.
function in_polygon_by_difference(point, polygon)
  if #polygon < 3 then return false end

  local p = {}
  for i = 1, #polygon do p[i] = polygon[i] end -- work on a copy

  while true do
    local W = winding(p)
    if W == 0 then return false end

    -- find the first mouth: a reflex vertex whose neighbour triangle is empty
    local mouth = nil
    for i = 1, #p do
      local prev = p[((i - 2) % #p) + 1]
      local v = p[i]
      local next = p[(i % #p) + 1]

      local turn = cross(prev, v, next)
      if turn ~= 0 and sign(turn) ~= W then
        local empty = true
        for k = 1, #p do
          if k ~= i and k ~= ((i - 2) % #p) + 1 and k ~= (i % #p) + 1 then
            if point_in_triangle_strict(p[k], prev, v, next) then
              empty = false
              break
            end
          end
        end
        if empty then
          mouth = i
          break
        end
      end
    end

    if mouth == nil then
      return in_convex_polygon(point, p)
    end

    local prev = p[((mouth - 2) % #p) + 1]
    local v = p[mouth]
    local next = p[(mouth % #p) + 1]
    if in_convex_polygon(point, { prev, v, next }) then
      return false
    end

    table.remove(p, mouth)
  end
end

-- Recommended entry point (difference decomposition).
function in_polygon(point, polygon)
  return in_polygon_by_difference(point, polygon)
end

-- ---- concave test by UNION : the polygon is a union of triangles ----------

-- Ear-clipping decomposition. Represents a concave polygon as a UNION of
-- triangles ("ears"); returns true if the point is inside any of them.
-- This is the union counterpart to in_polygon_by_difference.
function in_polygon_by_union(point, polygon)
  if #polygon < 3 then return false end

  local p = {}
  for i = 1, #polygon do p[i] = polygon[i] end -- work on a copy

  while #p >= 3 do
    local W = winding(p)
    if W == 0 then return false end

    local ear = nil
    for i = 1, #p do
      local prev = p[((i - 2) % #p) + 1]
      local v = p[i]
      local next = p[(i % #p) + 1]

      local turn = cross(prev, v, next)
      if turn ~= 0 and sign(turn) == W then
        local empty = true
        for k = 1, #p do
          if k ~= i and k ~= ((i - 2) % #p) + 1 and k ~= (i % #p) + 1 then
            if point_in_triangle_strict(p[k], prev, v, next) then
              empty = false
              break
            end
          end
        end
        if empty then
          ear = i
          break
        end
      end
    end

    if ear == nil then
      return false
    end

    local prev = p[((ear - 2) % #p) + 1]
    local v = p[ear]
    local next = p[(ear % #p) + 1]
    if point_in_triangle(point, prev, v, next) then
      return true
    end

    table.remove(p, ear)
  end

  return false
end

-- DEPRECATED: use in_polygon(point, polygon) instead.
function in_concave_polygon(x, y, polygon)
  return in_polygon({ x = x, y = y }, polygon)
end

-- from: https://love2d.org/wiki/Debug
function love.keypressed(key, u)
  --Debug
  if key == "rctrl" then
    --set to whatever key you want to use
    --currently bound to RightControl key
    debug.debug()
  end
end

function love.mousepressed(x, y, button, istouch, presses)
  -- add a vertex to the polygon
  -- aggiungi un vertice al poligono
  table.insert(polygon, { x = x, y = y })
end
