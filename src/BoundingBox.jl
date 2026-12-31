mutable struct BoundingBox
    corner1::Point
    corner2::Point
end

function Base.show(io::IO, bbox::BoundingBox)
    return print(io, " ⤡ ", bbox.corner1, " : ", bbox.corner2)
end

"""
    BoundingBox()

`BoundingBox()` with no arguments returns a BoundingBox that
includes the current drawing.

The default `BoundingBox(;centered=true)` returns a
BoundingBox the same size and position as the current
drawing, and assumes the origin (0, 0) is at the center.

If the `centered` option is `false`, the function assumes
that the origin is at the top left of the drawing. So this
function doesn't really work if the current matrix has been
modified (by `translate()`, `scale()`, `rotate()` etc.)

An instance of the BoundingBox type holds two Points,
`corner1` and `corner2`.

```julia
BoundingBox(;centered = true)   # the bounding box of the Drawing
```

```julia
BoundingBox(s::AbstractString)  # the bounding box of a text string at the origin
```

```julia
BoundingBox(pt::Array)          # the bounding box of a polygon
```

```julia
BoundingBox(circle(O, 100))     # the bounding box of a path added by circle()
```

```julia
BoundingBox(path::Path)         # the bounding box of a Path
```

You can use `BoundingBox()` with the functions that add
graphic shapes to the current path (eg `box()`, `circle()`,
`star()`, `ngon()`). But note that eg `BoundingBox(box(O, 100, 100))` adds a
shape to the current path as well as returning a bounding box.
"""
function BoundingBox(;
        centered = true
    )
    if currentdrawing() == false
        # return a default bounding box of 600×600
        r = BoundingBox(Point(-300, -300), Point(300, 300))
    elseif centered
        # ignore current matrix
        r = BoundingBox(
            Point(
                -_current_width() / 2,
                -_current_height() / 2,
            ),
            Point(
                _current_width() / 2,
                _current_height() / 2,
            ),
        )
    else
        b = getmatrix()
        setmatrix([1.0, 0.0, 0.0, 1.0, 0.0, 0.0])
        r = BoundingBox(
            Point(0, 0),
            Point(_current_width(), _current_height()),
        )
        setmatrix(b)
    end
    return r
end

"""
    BoundingBox(pointlist::Vector)

Return the BoundingBox of a polygon (array of points).
"""
function BoundingBox(pointlist::Vector{Point})
    lowx, lowy = pointlist[1].x, pointlist[1].y
    highx, highy = pointlist[end].x, pointlist[end].y
    for p in pointlist
        p.x < lowx && (lowx = p.x)
        p.y < lowy && (lowy = p.y)
        p.x > highx && (highx = p.x)
        p.y > highy && (highy = p.y)
    end
    return BoundingBox(
        Point(lowx, lowy),
        Point(highx, highy)
    )
end

BoundingBox(pts::NTuple{2, Point}) = BoundingBox(pts...)

"""
    BoundingBox(str::AbstractString)

Return a BoundingBox that just encloses a text string, given the current font
selection. Uses the Toy text API (ie `text()` and `textextents()`).

Text is assumed to be placed at the origin (`0/0`).
"""
function BoundingBox(str::AbstractString)
    xbearing, ybearing, width, height, xadvance, yadvance =
        textextents(str)
    lcorner = Point(xbearing, ybearing)
    ocorner = Point(lcorner.x + width, lcorner.y + height)
    return BoundingBox(lcorner, ocorner)
end

#state is either 1 or 2!
function Base.iterate(bbox::BoundingBox)
    return (bbox.corner1, 2)
end

function Base.iterate(bbox::BoundingBox, state)
    if state > 2
        return
    end
    return state == 1 ? (bbox.corner1, state + 1) :
        state == 2 ? (bbox.corner2, state + 1) :
        error("this should never happen")
end

Base.last(bbox::BoundingBox) = bbox.corner2

Base.size(bbox::BoundingBox) = (2)

function Base.length(bbox::BoundingBox)
    return 2
end

unsafe_length(bbox::BoundingBox) = length(bbox)

Base.eltype(::Type{BoundingBox}) = Point

Base.lastindex(bbox::BoundingBox) = 2

function Base.getindex(bbox::BoundingBox, i::Int)
    if i == 1
        return bbox.corner1
    else
        return bbox.corner2
    end
end

Base.getindex(bbox::BoundingBox, i::Number) =
    bbox[convert(Int, i)]
Base.getindex(bbox::BoundingBox, I) = [bbox[i] for i in I]

function Base.setindex(bbox::BoundingBox, v::Point, i::Number)
    if i == 1
        return BoundingBox(v, bbox.corner2)
    else
        return BoundingBox(bbox.corner1, v)
    end
end

# basics
# adding a number to a box makes the box larger all round
+(z::Number, bb1::BoundingBox) =
    BoundingBox(bb1.corner1 - Point(z, z), bb1.corner2 + Point(z, z))
+(bb1::BoundingBox, z::Number) =
    BoundingBox(bb1.corner1 - Point(z, z), bb1.corner2 + Point(z, z))

# subtracting a number makes the box smaller all round
-(z::Number, bb1::BoundingBox) =
    BoundingBox(bb1.corner1 + Point(z, z), bb1.corner2 - Point(z, z))
-(bb1::BoundingBox, z::Number) =
    BoundingBox(bb1.corner1 + Point(z, z), bb1.corner2 - Point(z, z))

function (*)(bb::BoundingBox, s::Real)
    c = midpoint(bb...)
    newcorner1 = between(c, bb.corner1, s)
    newcorner2 = between(c, bb.corner2, s)
    return BoundingBox(newcorner1, newcorner2)
end

(*)(s::Real, bb::BoundingBox) = bb * s

function (/)(bb::BoundingBox, s::Real)
    c = midpoint(bb...)
    newcorner1 = between(c, bb.corner1, 1 / s)
    newcorner2 = between(c, bb.corner2, 1 / s)
    return BoundingBox(newcorner1, newcorner2)
end

(/)(s::Real, bb::BoundingBox) = bb / s

# modifying with tuples shifts the box in x and y
+(bb1::BoundingBox, shift::NTuple{2, Real}) =
    BoundingBox(
    Point(
        bb1.corner1.x + shift[1],
        bb1.corner1.y + shift[2]
    ),
    Point(
        bb1.corner2.x + shift[1],
        bb1.corner2.y + shift[2]
    )
)

-(bb1::BoundingBox, shift::NTuple{2, Real}) =
    BoundingBox(
    Point(
        bb1.corner1.x - shift[1],
        bb1.corner1.y - shift[2]
    ),
    Point(
        bb1.corner2.x - shift[1],
        bb1.corner2.y - shift[2]
    )
)

# also add/subtract a point to a bounding box shifts the box
+(bb1::BoundingBox, pt::Point) =
    +(bb1::BoundingBox, (pt.x, pt.y))
+(pt::Point, bb1::BoundingBox) = +(bb1, pt)
-(bb1::BoundingBox, pt::Point) =
    -(bb1::BoundingBox, (pt.x, pt.y))
-(pt::Point, bb1::BoundingBox) = -(bb1, pt)

# if you add two bounding boxes, you get the biggest enclosing box
function +(bb1::BoundingBox, bb2::BoundingBox)
    pts = [bb1.corner1, bb1.corner2, bb2.corner1, bb2.corner2]
    lox, hix = sort!(pts, by = a -> a.x, lt = (a, b) -> a < b)[[1, end]]
    loy, hiy = sort!(pts, by = a -> a.y, lt = (a, b) -> a < b)[[1, end]]
    return BoundingBox(
        Point(lox.x, loy.y),
        Point(hix.x, hiy.y)
    )
end

"""
    boxwidth(bb::BoundingBox=BoundingBox())

Return the width of bounding box `bb`.
"""
boxwidth(bb::BoundingBox = BoundingBox()) =
    abs(bb.corner1.x - bb.corner2.x)

"""
    boxheight(bb::BoundingBox=BoundingBox())

Return the height of bounding box `bb`.
"""
boxheight(bb::BoundingBox = BoundingBox()) =
    abs(bb.corner1.y - bb.corner2.y)

"""
    boxdiagonal(bb::BoundingBox=BoundingBox())

Return the length of the diagonal of bounding box `bb`.
"""
boxdiagonal(bb::BoundingBox = BoundingBox()) =
    hypot(boxwidth(bb), boxheight(bb))

"""
    boxaspectratio(bb::BoundingBox=BoundingBox())

Return the aspect ratio (the height divided by the width) of bounding box `bb`.
"""
boxaspectratio(bb::BoundingBox = BoundingBox()) =
    boxheight(bb) / boxwidth(bb)

"""
    convert(Point, bbox::BoundingBox)

Convert a BoundingBox to a four-point clockwise polygon.

    convert(Vector{Point}, BoundingBox())
"""
function Base.convert(::Type{Vector{Point}}, bbox::BoundingBox)
    return [
        bbox.corner1,
        Point(bbox.corner2.x, bbox.corner1.y),
        bbox.corner2,
        Point(bbox.corner1.x, bbox.corner2.y),
    ]
end

"""
    box(bbox::BoundingBox;
        action   = :none,
        vertices = false)
    box(bbox::BoundingBox, action::Symbol;
        vertices=false)

Define a box using the bounds in `bbox`.

Use `vertices = true` to return an array of the four corner points: bottom left,
top left, top right, bottom right.
"""
function box(
        bbox::BoundingBox;
        action = :none,
        vertices = false
    )
    if vertices || action == :none
        botleft = Point(bbox.corner1.x, bbox.corner2.y)
        topleft = bbox.corner1
        topright = Point(bbox.corner2.x, bbox.corner1.y)
        botright = bbox.corner2
        return [botleft, topleft, topright, botright]
    else
        box(bbox.corner1, bbox.corner2, action)
    end
end

box(bbox::BoundingBox, action::Symbol) =
    box(bbox, action = action, vertices = false)

"""
    poly(bbox::BoundingBox, :action; kwargs...)

Make a polygon around the BoundingBox in `bbox`.
"""
poly(bbox::BoundingBox, action::Symbol = :none; kwargs...) =
    poly(convert(Vector{Point}, bbox), action; kwargs...)

"""
    prettypoly(bbox::BoundingBox, action; kwargs...)

Make a decorated polygon around the BoundingBox in `bbox`. The vertices are in
the order: bottom left, top left, top right, and bottom right.
"""
prettypoly(
    bbox::BoundingBox, a::Symbol = :none;
    action = a,
    close = false,
    reversepath = false,
    vertexlabels = (n, l) -> ()
) =
    prettypoly(
    convert(Vector{Point}, bbox),
    action = action,
    close = close,
    reversepath = reversepath,
    vertexlabels = vertexlabels
)

"""
    boundingboxesintersect(bbox1::BoundingBox, bbox2::BoundingBox)
    boundingboxesintersect(acorner1::Point, acorner2::Point, bcorner1::Point, bcorner2::Point)

Return true if the two bounding boxes intersect.
"""
function boundingboxesintersect(
        acorner1::Point,
        acorner2::Point,
        bcorner1::Point,
        bcorner2::Point
    )
    minax, maxax = minmax(acorner1.x, acorner2.x)
    minay, maxay = minmax(acorner1.y, acorner2.y)

    minbx, maxbx = minmax(bcorner1.x, bcorner2.x)
    minby, maxby = minmax(bcorner1.y, bcorner2.y)

    maxax < minbx && return false
    maxbx < minax && return false

    maxay < minby && return false
    maxby < minay && return false
    return true # boxes overlap
end

boundingboxesintersect(bbox1::BoundingBox, bbox2::BoundingBox) =
    boundingboxesintersect(
    bbox1.corner1,
    bbox1.corner2,
    bbox2.corner1,
    bbox2.corner2
)

"""
    intersectboundingboxes(bb1::BoundingBox, bb2::BoundingBox)

Return a BoundingBox that's an intersection of the two bounding boxes.
"""
function intersectboundingboxes(bb1::BoundingBox, bb2::BoundingBox)
    !boundingboxesintersect(bb1, bb2) && return BoundingBox(O, O)
    minax, maxax = minmax(bb1.corner1.x, bb1.corner2.x)
    minay, maxay = minmax(bb1.corner1.y, bb1.corner2.y)

    minbx, maxbx = minmax(bb2.corner1.x, bb2.corner2.x)
    minby, maxby = minmax(bb2.corner1.y, bb2.corner2.y)
    return BoundingBox(
        Point(max(minax, minbx), max(minay, minby)),
        Point(min(maxax, maxbx), min(maxay, maxby))
    )
end

"""
    isinside(p::Point, bb:BoundingBox)

Returns `true` if `pt` is inside bounding box `bb`.
"""
isinside(p::Point, bb::BoundingBox) =
    (bb.corner1.x <= p.x <= bb.corner2.x) &&
    (bb.corner1.y <= p.y <= bb.corner2.y)

"""
    midpoint(bb::BoundingBox=BoundingBox())

Returns the point midway between the two points of the BoundingBox. This should
also be the center, unless I've been very stupid...
"""
midpoint(bb::BoundingBox = BoundingBox()) = midpoint(bb...)

"""
    between(bb::BoundingBox, x)

Find a point between the two corners of a BoundingBox corresponding to `x`,
where `x` is typically between 0 and 1.
"""
between(bb::BoundingBox, k = 0.5) = between(bb[1], bb[2], k)

"""
    boxtopleft(bb::BoundingBox=BoundingBox())

Return the point at the top left of the BoundingBox `bb`, defaulting to the drawing extent.

```
■ ⋅ ⋅
⋅ ⋅ ⋅
⋅ ⋅ ⋅
```
"""
boxtopleft(bb::BoundingBox = BoundingBox()) = bb[1]

"""
    boxtopcenter(bb::BoundingBox=BoundingBox())

Return the point at the top center of the BoundingBox `bb`, defaulting to the drawing extent.

```
⋅ ■ ⋅
⋅ ⋅ ⋅
⋅ ⋅ ⋅
```
"""
boxtopcenter(bb::BoundingBox = BoundingBox()) =
    midpoint(bb.corner1, bb.corner2) - (0, boxheight(bb) / 2)

"""
    boxtopright(bb::BoundingBox=BoundingBox())

Return the point at the top right of the BoundingBox `bb`, defaulting to the drawing extent.

```
⋅ ⋅ ■
⋅ ⋅ ⋅
⋅ ⋅ ⋅
```
"""
boxtopright(bb::BoundingBox = BoundingBox()) =
    Point(bb[2].x, bb[1].y)

"""
    boxmiddleleft(bb::BoundingBox=BoundingBox())

Return the point at the middle left of the BoundingBox `bb`, defaulting to the drawing extent.

```
⋅ ⋅ ⋅
■ ⋅ ⋅
⋅ ⋅ ⋅
```
"""
boxmiddleleft(bb::BoundingBox = BoundingBox()) =
    Point(bb[1].x, midpoint(bb[1], bb[2]).y)

"""
    boxmiddlecenter(bb::BoundingBox=BoundingBox())

Return the point at the center of the BoundingBox `bb`, defaulting to the drawing extent.

```
⋅ ⋅ ⋅
⋅ ■ ⋅
⋅ ⋅ ⋅
```
"""
boxmiddlecenter(bb::BoundingBox = BoundingBox()) =
    midpoint(bb[1], bb[2])

"""
    boxmiddleright(bb::BoundingBox=BoundingBox())

Return the point at the midde right of the BoundingBox `bb`, defaulting to the drawing extent.

```
⋅ ⋅ ⋅
⋅ ⋅ ■
⋅ ⋅ ⋅
```
"""
boxmiddleright(bb::BoundingBox = BoundingBox()) =
    Point(bb[2].x, midpoint(bb[1], bb[2]).y)

"""
    boxbottomleft(bb::BoundingBox=BoundingBox())

Return the point at the bottom left of the BoundingBox `bb`, defaulting to the drawing extent.

```
⋅ ⋅ ⋅
⋅ ⋅ ⋅
■ ⋅ ⋅
```
"""
boxbottomleft(bb::BoundingBox = BoundingBox()) =
    Point(bb[1].x, bb[2].y)

"""
    boxbottomcenter(bb::BoundingBox=BoundingBox())

Return the point at the bottom center of the BoundingBox `bb`, defaulting to the drawing extent.

```
⋅ ⋅ ⋅
⋅ ⋅ ⋅
⋅ ■ ⋅
```
"""
boxbottomcenter(bb::BoundingBox = BoundingBox()) =
    midpoint(bb.corner1, bb.corner2) +
    (0, boxheight(bb) / 2)

"""
    boxbottomright(bb::BoundingBox=BoundingBox())

Return the point at the bottom right of the BoundingBox `bb`, defaulting to the drawing extent.

```
⋅ ⋅ ⋅
⋅ ⋅ ⋅
⋅ ⋅ ■
```
"""
boxbottomright(bb::BoundingBox = BoundingBox()) = bb[2]

# legacy defs will be deprecated
boxtop(bb::BoundingBox) = boxtopcenter(bb)
boxbottom(bb::BoundingBox) = boxbottomcenter(bb)

"""
    pointcrossesboundingbox(pt, bbox::BoundingBox)

Find and return the point where a line from the center of bounding box
`bbox` to point `pt` would, if continued, cross the edges of the box.
"""
function pointcrossesboundingbox(pt, bbox::BoundingBox)
    minpt, maxpt = extrema(bbox)
    mp = midpoint(minpt, maxpt)
    midX, midY = mp.x, mp.y

    m = (midY - pt.y) / (midX - pt.x)
    if pt.x <= midX # left
        min_Xy = m * (minpt.x - pt.x) + pt.y
        if minpt.y <= min_Xy && min_Xy <= maxpt.y
            return Point(minpt.x, min_Xy)
        end
    end
    if pt.x >= midX # right
        max_Xy = m * (maxpt.x - pt.x) + pt.y
        if minpt.y <= max_Xy && max_Xy <= maxpt.y
            return Point(maxpt.x, max_Xy)
        end
    end
    if pt.y <= midY # top
        min_Yx = (minpt.y - pt.y) / m + pt.x
        if minpt.x <= min_Yx && min_Yx <= maxpt.x
            return Point(min_Yx, minpt.y)
        end
    end
    if pt.y >= midY # bottom
        max_Yx = (maxpt.y - pt.y) / m + pt.x
        if minpt.x <= max_Yx && max_Yx <= maxpt.x
            return Point(max_Yx, maxpt.y)
        end
    end
    if pt.x == midX && pt.y == midY
        return Point(pt.x, pt.y)
    end
    error("oh dear, something has gone wrong but I don't know what")
end

"""
    rand(bbox::BoundingBox)

Return a random `Point` that lies inside `bbox`.
"""
Base.rand(bb::BoundingBox) =
    Point(
    (bb.corner2.x - bb.corner1.x) * rand() + bb.corner1.x,
    (bb.corner2.y - bb.corner1.y) * rand() + bb.corner1.y
)

"""
    in(pt, bbox::BoundingBox)

Test whether `pt` is inside `bbox`.
"""
Base.in(pt::Point, bbox::BoundingBox) =
    isinside(pt, bbox::BoundingBox)

# for BoundingBox(path::Path) -> Path.jl

"""
    box(bbox::BoundingBox, cornerradii::Array;
        action = :none)

Make a box that is the size of the BoundingBox `bbox` with curved corners.
"""
function box(
        bbox::BoundingBox, cornerradii::Array;
        action = :none
    )
    centerpoint = boxmiddlecenter(bbox)
    width = boxwidth(bbox)
    height = boxheight(bbox)
    return box(
        centerpoint, width, height, cornerradii::Array;
        action = action
    )
end

"""
    box(bbox::BoundingBox, cornerradius::Real;
        action = :none)

Make a box that is the size of the BoundingBox `bbox` with curved corners.
"""
function box(
        bbox::BoundingBox, cornerradius::Real;
        action = :none
    )
    return box(
        bbox, fill(cornerradius, 4),
        action = action
    )
end

"""
    strokeextents()


"""
function strokeextents()
    dx1 = Cdouble[0]
    dx2 = Cdouble[0]
    dy1 = Cdouble[0]
    dy2 = Cdouble[0]
    ccall(
        (:cairo_stroke_extents, Luxor.Cairo.libcairo),
        Nothing, (
            Ptr{Nothing}, Ptr{Cdouble}, Ptr{Cdouble},
            Ptr{Cdouble}, Ptr{Cdouble},
        ),
        Luxor._get_current_cr().ptr, dx1, dy1, dx2, dy2
    )
    return BoundingBox(Point(dx1[1], dy1[1]), Point(dx2[1], dy2[1]))
end

"""
    pathextents()

"""
function pathextents()
    dx1 = Cdouble[0]
    dx2 = Cdouble[0]
    dy1 = Cdouble[0]
    dy2 = Cdouble[0]
    ccall(
        (:cairo_path_extents, Luxor.Cairo.libcairo),
        Nothing, (
            Ptr{Nothing}, Ptr{Cdouble}, Ptr{Cdouble},
            Ptr{Cdouble}, Ptr{Cdouble},
        ),
        Luxor._get_current_cr().ptr, dx1, dy1, dx2, dy2
    )
    return BoundingBox(Point(dx1[1], dy1[1]), Point(dx2[1], dy2[1]))
end

"""
    currentpathboundingbox(;
        stroke=false)

Return the Luxor BoundingBox of the current path's extents. If `stroke=true`,
the extent of the path when stroked will be returned - sharp corners
can stick out quite a bit further than the path.

```julia
    setline(4)
    setopacity(0.4)
    sethue("red")
    # make a path
    crescent(O, 90, O + (30, 0), 100, :path)

    # find its extents
    bbox = currentpathboundingbox()

    # stroke the path
    strokepath()

    # draw the bounding box
    sethue("blue")
    box(bbox, :stroke)

    # repeat for stroke
    crescent(O, 90, O + (30, 0), 100, :path)
    bbox = currentpathboundingbox(;stroke=true)
    sethue("green")
    box(bbox, :stroke)
```
"""
function currentpathboundingbox(; stroke = false)
    dx1 = Cdouble[0]
    dx2 = Cdouble[0]
    dy1 = Cdouble[0]
    dy2 = Cdouble[0]
    if stroke
        return strokeextents()
    else
        return pathextents()
    end
end
