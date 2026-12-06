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
      is_inside = in_concave_polygon(x, y, polygon) -- concave polygons also. such as 5-pointed stars.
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

-- x,y: a given point, polygon: a polygon (list of points)
function in_convex_polygon(x, y, polygon)
  -- minimum of 3 vertices
  -- minimo 3 vertici oppure considerato punto esterno.
  if #polygon < 3 then return false end

  local point = { x = x, y = y }
  for i = 1, #polygon do
    local i1, i2
    i1 = ring_index(i, #polygon)
    i2 = ring_index(i + 1, #polygon)
    if side(point, polygon[i1], polygon[i2]) > 0 then
      return false
    end
  end

  return true
end

function in_concave_polygon(x, y, polygon)
  -- minimum of 3 vertices
  -- minimo 3 vertici oppure considerato punto esterno.
  if #polygon < 3 then return false end

  while true do
    -- find the first concavity vertex if there is one
    -- trova la prima concavità se c'è, ovvero
    -- il primo vertice che rende questo poligono un poligono concavo.
    local p = polygon
    local first_concavity_vertex = nil

    for i = 1, #polygon do
      local i1, i2, i3
      i1 = ring_index(i + 1, #polygon)
      i2 = ring_index(i - 1, #polygon)
      i3 = ring_index(i, #polygon)
      local is_concavity = side(p[i1], p[i2], p[i3]) == 1
      if is_concavity then
        first_concavity_vertex = i
        break
      end
    end

    -- if no concavity is found then the polygon is convex
    -- senza concavità il poligono è convesso.
    -- (la gestione dei poligoni convessi è semplice
    -- e si combina con questa casistica dei poligoni anche concavi
    -- se almeno una concavità è presente).
    if first_concavity_vertex == nil then
      return in_convex_polygon(x, y, polygon)
    end

    -- if polygon is concave:
    -- se il poligono è concavo:

    -- form a "concavity triangle"
    -- 1 - forma un triangolo di concavità
    -- con il vertice concavo ed i 2 vertici adiacenti
    local vertex_index = first_concavity_vertex

    local i1, i2, i3
    i1 = ring_index(vertex_index + 1, #polygon)
    i2 = ring_index(vertex_index, #polygon)
    i3 = ring_index(vertex_index - 1, #polygon)
    local concavity = { polygon[i1], polygon[i2], polygon[i3] }

    -- if point in "concavity triangle" return false (outside)
    -- 2 - se il punto è nel triangolo di concavità (passo 1)
    -- il punto è fuori
    if in_convex_polygon(x, y, concavity) then
      return false
    end

    -- form a new (!) polygon with the concavity removed
    -- 3 - forma un nuovo poligono con questa concavità rimossa
    -- (o meglio con rimosso il punto della prima concavità)

    local new_polygon = {}
    for i = 1, #polygon do
      if i ~= vertex_index then
        table.insert(new_polygon, polygon[i])
      end
    end

    -- go to the cycle beginning using the polygon
    -- with the concavity removed as a polygon to test
    -- 4 - ripeti ma usando il nuovo poligono con
    -- quel punto di concavità rimosso (passo 3) come poligono da testare
    polygon = new_polygon
  end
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
