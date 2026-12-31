# Luxor and Cairo

The aim of Luxor is to provide an easy to use
"scripting-like" interface to Cairo.jl.

!!! note

    Luxor.jl doesn't implement every function provided in
    Cairo.jl. Cairo.jl doesn't implement every function
    provided by the Cairo API.

As an example of the difference between Luxor and Cairo,
compare the two scripts below. Below left is one of
the original example files in the Cairo.jl repository. On the
right is a fairly literal conversion into a Luxor script.

![luxor and cairo](../assets/figures/luxor-cairo.png)

They both produce this image:

![sample arc](../assets/figures/sample_arc.png)

For convenience, and to provide a simpler interface, Luxor
introduces `Point`s and dispenses with `Context`s.

Both Cairo and Luxor use the same coordinate system (although the
Luxor `@-` macros position the `0/0` origin at the center of the
canvas). So although Cairo has to calculate the midpoint of
the drawing in line 13, Luxor has to calculate the position
of the top left corner in line 28.

A slighty more Luxor-idiomatic version of the code would be:

```julia
using Luxor

@png begin
    background(0.8, 0.8, 0.8)

    setline(10)
    setcolor("black")
    arc(centerpt, 100, π/4, π, :stroke)

    setcolor(1, 0.2, 0.2, 0.6)
    setline(6.0)

    circle(centerpt, 10.0, :fill)

    poly([polar(100, π), O, polar(100, π/4)], :stroke)

    setcolor("black")
    text(Libc.strftime(time()), boxtopleft(BoundingBox()) + (0,12))

end 256 256 "/tmp/sample_arc_luxor_2.png"
```

If you want to know more about how drawing in Cairo (and
by extension, Luxor) works, refer to the [Cairo
documentation](https://cairographics.org/documentation/).

## Adding Cairo functions

If a Cairo function isn't yet supported in Luxor.jl, a temporary workround is to add a direct call to the Cairo.jl library in your Luxor script.

For example, the Cairo function to convert coordinates you use for drawing into coordinates on the output surface after considering the current transformation matrix ([`cairo_user_to_device`](https://www.cairographics.org/manual/cairo-Transformations.html#cairo-user-to-device)) is not currently available Luxor.jl but it is in Cairo.jl. You can add it with code like this:

```julia
using Luxor

function usertodevice(p::Point)
    cr = currentdrawing().cr
    x = Ref{Cdouble}(p.x)
    y = Ref{Cdouble}(p.y)

    ccall((:cairo_user_to_device, Luxor.Cairo.libcairo), Cvoid,
          (Ptr{Cvoid}, Ref{Cdouble}, Ref{Cdouble}),
          cr.ptr, x, y)

    return Point(x[], y[])
end
```

and then use it like this:

```julia
@drawsvg begin
    background("white")
    rotate(π/2)
    scale(.6)
    translate(100, 30)

    ng = ngon(O, 100, 4, vertices=true)
    poly(ng, :stroke, close=true)
    for p in ng
        @show p, usertodevice(p)
    end
end

# (p, usertodevice(p)) = (Point(6.123233995736766e-15, 100.0), Point(222.0, 360.0))
# (p, usertodevice(p)) = (Point(-100.0, 1.2246467991473532e-14), Point(282.0, 300.0))
# (p, usertodevice(p)) = (Point(-1.8369701987210297e-14, -100.0), Point(342.0, 360.0))
# (p, usertodevice(p)) = (Point(100.0, -2.4492935982947064e-14), Point(282.0, 420.0))

```
In Luxor, this function converts coordinates you use for drawing into coordinates on the output surface. Translation, scaling, and rotation in the current Cairo context affect the result. The function only transforms the point.It doesn’t draw anything or change the transformation matrix.