```@meta
DocTestSetup = quote
using Luxor, Colors, Random, ColorSchemes
end
```

# Charts

Luxor.jl is not intended to be a plotting package. But it provides functions that can generate very simple plots, in case you don't want to incur the additional demands of installing a fully-capable professional plotting package such as Plots.jl or Makie.jl just to draw a simple graph.

Luxor's plot function is [`linechart()`](@ref).

## Simple plots

A chart is placed on the current drawing. It uses the current color for chart decoration, the current set font (but not font size), and by default the `ColorSchemes.seaborn_colorblind` colorscheme for coloring the series. There is no separate chart background.

You use keywords to set the values you require.

```@example 
using Luxor, ColorSchemes
@drawsvg begin

background("grey10")
sethue("white")
fontface("JuliaMono-BoldItalic")
x = range(0, 2π, length = 50)

linechart(
    [sin, cos, (x) -> sin(x)^2],
    x;
    legend = ["sin", "cos", "sin(x)^2"],
    legendcolor="gold", legendbackground="grey20", 
    color = ColorSchemes.Hokusai1,
    title = "Trig",
    linewidth = 1.5,
    xlabel = "angle",
    ylabel = "value",
    legendposition = :bottomleft
)
end
```

## Chart style

`style` can be `:line`, `:scatter`, `:both`, `:step`, `:stem`, or `:area`.

## Functions that control keywords

You can use functions as part of the chart specification.

1. `linechart(sin, 0:0.1:6)` uses a `sin` function to specify the y values over the x range `0:0.1:6`.

2. `marker = (point, size) -> ...` draws your own marker shape at `point` with `size` as the y value. A vector of such functions applies one to each series.

3. `markersize = (series, i, x, y) -> radius`, determines that the marker size depends on the value `series[i]`. The function should return the radius of the marker. For example, `markersize=(k, i, x, y) -> 2 + 8y` draws 'bubbles' of the y value.

4. `pointlabels = (seriesnumber, i, x, y) -> string` displays the calculated string as the label for each point.

5. `xformat` and `yformat` accept functions `value -> string` for the tick labels. For date and category axes, the value passed in is the date or category name.

6. `prolog` and `epilog` accept functions that receive the returned info `(topoint, plotbox, positions and so on). prolog runs before the data is drawn and epilog runs after.

## Keywords

### Axis keywords

xlims/ylims ((low, high), either may be nothing), xscale/yscale (:linear, :log10), xflip, yflip, xticks/yticks (a count, a vector of values or value => label pairs, or
:none), xformat/yformat (value -> string), xtickangle, grid (true, false, :x, :y), frame (:axes,
:box, :none), zerolines.

###  Annotation keywords

title, xlabel, ylabel, legend (vector of names), legendposition (:topright,
:topleft, :bottomright, :bottomleft, :right), legendcolor (text color, default the current
color), legendbackground (box color, default background or white; not drawn for :right),

pointlabels (true or (series, i, x, y) -> string), hlines, vlines, xerror/yerror (a number, a vector, (lower, upper), or a vector of these per series).

### Other keywords

boundingbox, margin, fontsize, background (plot area color), baseline (for :area and :stem), prolog and epilog (called with the returned value before and after the data are drawn).

## Return value of linechart

The `linechart()` function returns a named tuple: 

- positions (a vector of Points for each series, with Point(NaN, NaN) for gaps), 

- plotbox

- `topoint(x, y)` (function that converts data point to drawing coordinates)

- xlims, ylims

- xticks, yticks

## Annotating plots

To annotate a plot, use the information in the return value of a call to `linechart()`.

```@example
using Luxor

@drawsvg begin
background("gray90")
x = range(0, 4π, length=100)
y = sin.(x) .* exp.(-x ./ 6)

# draw the chart and save the return value
chart = linechart(x, y, boundingbox=BoundingBox(Point(-240, -140), Point(240, 140)), title="Damped sine")

# circle and label the peak
peak = argmax(y)

# use topoint to convert the data coordinate to 
# drawing coordinate

p = chart.topoint(x[peak], y[peak])

# now you can use this point on the current drawing
@layer begin
    sethue("tomato")
    setline(1.5)
    circle(p, 6, action = :stroke)
    arrow(p + (50, -30), p + (8, -5))
    text("peak = $(round(y[peak], digits=2))", p + (54, -34), 
        valign = :bottom)
end

# use topoint() again to find the band between 
# between x = 5 and x = 8 and shade it
# y can span from top to bottom

@layer begin
    setopacity(0.15)
    box(chart.topoint(5, chart.ylims[2]), chart.topoint(8, chart.ylims[1]), action = :fill)
end
end 
```

Use prolog for things that should sit behind the data, like shaded bands.

## Fonts

`linechart()` has font keywords for the title, axis labels, tick labels, legend, and point labels. This uses the Toy API.

`fontface` sets the default face for all text. If not used, a previous use of `fontface()` sets the font.

`titlefont`, `axisfont`, `tickfont`, `legendfont`, and `pointlabelfont` set the font for the type of text. `axisfont` covers both axis labels.

Each of these five takes one of:

- nothing (default)

- point size, such as 14

- font name, eg "JuliaMono-Bold", at the default size

- `(face, size)` tuple, such as `("DejaVu Serif", 20)`

```julia
using Luxor, ColorSchemes

@svg begin
background("white")
linechart([sin, cos], range(0, 2π, length=40),
    boundingbox = BoundingBox() * 0.95,
    title="Trigonometry",
    legend=["sin", "cos"],
    xlabel="angle", 
    ylabel="value",
    titlefont=("JuliaMono-Black", 20), 
    axisfont=("Impact", 20),
    tickfont=("Mistral", 40), 
    legendfont=("Zapfino", 20))
end 600 400 "/tmp/chartfonts.svg"
```

![fonts for charts](../assets/figures/chartfonts.svg)

### Behaviour

## Gallery of examples

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("midnightblue")
sethue("white")
x = range(0, 2π, length = 25)
linechart([sin, cos], x;  
    legend = ["sin", "cos"], 
    title = "lines", 
    xlabel = "angle", 
    ylabel = "value", 
    legendposition = :bottomleft)
end
```

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("grey90")
linechart(randn(60) .* 3, randn(60);  
    style = :scatter, 
    marker = :diamond, 
    zerolines = true, 
    title = "scatter", 
    frame = :box)
end
```

```@example
using Luxor, ColorSchemes, Dates
@drawsvg begin
background("antiquewhite")
linechart(Date(2026, 1, 1):Day(7):Date(2026, 12, 31), 
    cumsum(randn(53));  
    style = :area, 
    #font = "JuliaMono-LightItalic",
    title = "dates, area", 
    smooth = true)
end
```

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("ivory")
linechart(["Mon", "Tue", "Wednesday", "Thursday", "Fri"], 
    [[3, 5, 2, 8, 6], [1, 4, 6, 5, 9]];  
    style = [:both, :step], 
    legend = ["a", "b"], 
    legendposition = :right, 
    title = "categories")
end
```

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("black")
sethue("white")
linechart(1:8, exp10.(range(0, 4, length = 8)); 
    yscale = :log10,
    style = :both,
    color = ColorSchemes.viridis, 
    yerror = exp10.(range(0, 4, length = 8)) .* 0.5, 
    title = "log, errors")
end
```

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("antiquewhite")
linechart([1, 3, missing, 4, 2, 6, 5];  
   style = :both, 
   pointlabels = true, 
   hlines = [4], 
   vlines = [2], 
   title = "gaps, labels", 
   background = "ivory")
end
```

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("antiquewhite")
linechart([-3, 5, 2, -1, 4, 6, -2];  
    style = :stem, 
    marker = :star, 
    title = "stem, flipped x", 
    xflip = true)
end
```

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("ivory")
m = [:circle, :square, :triangle, :invertedtriangle, 
:cross, :plus, :star]

linechart([fill(i, 5) for i in 1:7];  
    style = :scatter, 
    marker = m, 
    markersize = 5, 
    title = "markers")
end
```

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("black")
sethue("azure")
linechart([fill(i, 5) for i in 1:7];  
    style = :scatter, 
    marker = (pos, size) -> ngon(pos, size, 5, 0, :stroke), 
    markersize = 5, 
    title = "markers")
end
```

```@example
using Luxor, ColorSchemes, Dates
@drawsvg begin
background("darkorange")
linechart([DateTime(2026, 1, 1, h) for h in 0:23], rand(24) .* 1.0e8;
    title = "hours, big numbers")
end
```

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("antiquewhite")
linechart([(cos(a) * a, sin(a) * a) for a in 0:0.5:12];
    smooth = true, 
    style = :both, 
    title = "smooth parametric")
end
```

```@example
using Luxor, Colors, Random
Random.seed!(42)
@drawsvg begin
    background("ivory")
    println("hi")
    linechart(
        [1:10, 1:10],
        [rand(10), rand(10)],
        ;
        ylims = (0.1, 0.4),
        xlims = (2, 10),
        markersize = (k, i, x, y) -> 2 + 20y,
        style = :both,
        color = [colorant"red", colorant"blue"],
        xerror = 0.3,
        titlefont = ("Lato Black Italic", 30),
        title = "clipped, bubbles",
        linestyle = :dash
    )
end
```

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("grey15")
sethue("white"),
linechart(string.("category number ", 1:12), rand(12); 
    xtickangle = -π / 4, 
    title = "rotated", 
    style = :both)
end 
```
