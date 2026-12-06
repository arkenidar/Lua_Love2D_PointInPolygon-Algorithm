# Lua_Love2D_PointInPolygon-Algorithm

Point-in-polygon by **half-planes and convex decomposition**, in Lua on a Love2D
foundation. Mirrors the JS version — see its README for the full framing and
naming table: <https://github.com/arkenidar/point_in_polygon>.

## API (normalized, in main.lua)

- `cross(a, b, c)`, `halfplane(p, a, b)`, `winding(polygon)`
- `point_in_triangle(p, a, b, c)`, `point_in_triangle_strict(p, a, b, c)`
- `in_convex_polygon(point, polygon)` — convex PIP (intersection of half-planes)
- `in_polygon_by_difference(point, polygon)` — corrected mouth removal
- `in_polygon_by_union(point, polygon)` — ear clipping
- `in_polygon(point, polygon)` — default = by difference

Conventions: `point = { x = .., y = .. }`; `polygon = list of points`,
non-self-intersecting; algorithms are winding-independent.
Deprecated: `side` (use `halfplane`), `in_concave_polygon` (use `in_polygon`),
`inside_polygon` (convex-only reference).

## using Love2D (i.e. Lua):

https://github.com/arkenidar/Lua_Love2D_PointInPolygon-Algorithm

Early release of a Point In Polygon experimental algorithm. The method is naive, so it can be easily explained and taught. Enjoy and give feedback if possible. Thanks.

## (precendently) using DHTML5 : JS + HTML <canvas> element

https://github.com/arkenidar/point_in_polygon

## Love2D forums

https://love2d.org/forums/viewtopic.php?f=14&t=90542

<hr>

## VisualStudio Code extensions, you can add to it to add functionalities.

- extension related to Lua : <https://marketplace.visualstudio.com/items?itemName=sumneko.lua>
- extension related to Love 2D : <https://marketplace.visualstudio.com/items?itemName=pixelbyte-studios.pixelbyte-love2d>
- Lua related Debugger : <https://marketplace.visualstudio.com/items?itemName=tomblind.local-lua-debugger-vscode>
- Lua related Debugger : <https://marketplace.visualstudio.com/items?itemName=actboy168.lua-debug>

<hr>

## ZeroBrane Studio, specific to Lua and its derivations

<https://studio.zerobrane.com/>
