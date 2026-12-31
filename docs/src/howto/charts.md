```@meta
DocTestSetup = quote
using Luxor, Colors, Random, ColorSchemes
end
```

# Charts

Luxor.jl is not intended to be a charting package. However, it does provide functions that can generate very simple charts, in case you don't want to incur the additional demands of installing a fully-capable professional package such as Plots.jl or Makie.jl just to draw a simple chart.

Luxor's chart functions are [`linechart()`](@ref) and [`barchart()`](@ref).

## Simple barcharts

For simple barcharts, use the [`barchart`](@ref) function, supplying an array of numbers. Graphics are added to the current drawing:

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("antiquewhite")
fontsize(7)
sethue("black")
v = rand(-100:100, 25)
barchart(v, labels=true, color = ColorSchemes.batlow10)
end
```

To change the way the bars and labels are drawn, define some functions and pass them as keyword arguments:

```@example
using Luxor, Colors

function mybarfunction(values, i, low, high, barwidth, scaledvalue)
    return @layer begin
        extremes = extrema(values)
        sethue(Colors.HSB(rescale(values[i], extremes[1], extremes[2], 0, 360), 1.0, 0.5))
        csize = rescale(values[i], extremes[1], extremes[2], 5, 15)
        circle(high, csize, action = :fill)
        setline(1)
        sethue("blue")
        line(low, high, action = :stroke)
        sethue("white")
        text(string(values[i]), high, halign = :center, valign = :middle)
    end
end

function mylabelfunction(values, i, low, high, barwidth, scaledvalue)
    return @layer begin
        translate(low)
        text(string(values[i]), O + (0, 10), halign = :center, valign = :middle)
    end
end

@drawsvg begin
    v = rand(-100:100, 15)
    bbox = BoundingBox() * 0.8
    box(bbox, action = :clip)
    sethue("cyan")
    p = barchart(
        v,
        boundingbox = bbox,
        aspectratio = 0.618,
        barfunction = mybarfunction,
        labelfunction = mylabelfunction,
        zeroline = true,
    )
end
```

## Simple line charts

The [`linechart()`](@ref) function adds graphics to the current drawing. They use the current foreground color (as set with `sethue()` or `setcolor()`) for chart decoration, and they use the current font as set with `fontface()` (but not the font size), for text labels. By default, colors in the `ColorSchemes.seaborn_colorblind` colorscheme are used for coloring each series. You can set a background color for the data area of the chart with a keyword; otherwise you'll see the current drawing contents behind the chart.

A chart fits inside a bounding box. You can specify the size and shape of the chart by supplying a bounding box to the `boundingbox` keyword. The default is `BoundingBox(O + (-250, -120), O + (250, 120))`. `aspectratio` controls the ratio of height to width, within the bounding box. A value of 2 makes the plot twice as tall as it is wide.

Supply data to the function:

-  `linechart(y; kwargs...)`

-  `linechart(x, y; kwargs...)`

-  `linechart(f::Function, x; kwargs...)`

where;

- `y` is vector of numbers, a vector of vectors, a matrix (one series per column), a vector of `Points` or `(x, y)` tuples (data values, y increasing upwards), a function, or a vector of functions
  
- `x` is a vector of numbers, dates, strings, or a vector per series

Here's an example of a simple chart:

```@example 
using Luxor, ColorSchemes
@drawsvg begin

background("grey10")
sethue("white")
x = range(0, 2π, length = 50)

linechart(
    [sin, cos, (x) -> sin(x)^2],
    x;
    legend = ["sin", "cos", "sin(x)^2"],
    legendcolor="gold", 
    legendbackground="grey20", 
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

The chart style is set with the `style` keyword, which can be `:line`, `:scatter`, `:both` (both `:line` and `:scatter`), `:step`, `:stem`, or `:area`.

## Functions that control keywords

To chart functions, supply them as arguments. For example, `linechart(sin, 0:0.1:6)` uses a `sin` function to specify the y values over the x range `0:0.1:6`.

Some keywords accept functions (either named or anonymous) as part of the chart specification.

1. `marker = (pt, size) -> ...` lets you draw your own marker shape at `pt` with `size` as calculated. A vector of such functions applies one to each series.

2. `markersize = (series, i, x, y) -> radius`, determines that the marker size depends on the value `series, i`. The function should return the radius of the marker. The function `markersize=(k, i, x, y) -> 2 + 8y` passes the value `k` (the series number), `i`, the `i`th number in that series, the `x` value, and the `y` value for each marker. So `2 + 8y` returns a markersize (and by default a circle) 2 + 8 * the `y` value.

3. `pointlabels = (series, i, x, y) -> string` displays the calculated string as the label for each point.

4. `xformat` and `yformat` accept functions `value -> string` for the tick labels. For date and category axes, the value passed in is the date or category name.

5. The `prolog` and `epilog` keywords allow you to provide functions that are called before, and after, the graphics for the chart is drawn. Each receives an argument that contains the returned information of the chart (`topoint`, `chartbox`, `positions` and so on) - see [Return value of linechart](@ref).

## Keywords

### Axis and layout keywords

`xlims`/`ylims` (`(low, high)`, either value can be `nothing`)

`xscale`/`yscale` (`:linear`, `:log10`)

`xflip`/`yflip` to reverse the axis

`xticks`/`yticks` (a count, a vector of values or `value => label` pairs, or `:none`)

`xformat`/`yformat` (value -> string), the text for the ticks 

`xtickangle` rotation of xtick labels, radians

`grid` (`true`, `false`, `:x`, `:y`)

`frame` (`:axes`, `:box`, or `:none`)

`zerolines` to draw a line if x or y is 0

###  Annotation keywords

`title`

`xlabel`, `ylabel` to label the axes

`legend` (a vector of names)

`legendposition` (`:topright`, `:topleft`, `:bottomright`, `:bottomleft`, `:right`)

`legendcolor` (the text color, defaults to the current color)

`legendbackground` (box color, default background or white; not drawn for :right)

`pointlabels` (true or `(series, i, x, y) -> string)`) 

`hlines`, `vlines` to draw straight lines on the chart

`xerror`/`yerror` (a number, a vector, `(lower, upper)`, or a vector of these per series)

### Other keywords

`boundingbox`

`margin`

`fontface`, `fontsize`, `titlefont`, `axisfont`, `tickfont`, `legendfont`, and `pointlabelfont`

`background` (color of the data area)

`baseline` (for `:area` and `:stem`)

`prolog` and `epilog` (called with the returned value before and after the data are drawn)

## Return value of linechart

The `linechart()` function returns a named tuple, which contains:

- `positions` (a vector of Points for each series, with Point(NaN, NaN) for gaps), 

- `chartbox` the BoundingBox of the data area of the chart

- `topoint(x, y)` (a function that converts data points to drawing points)

- `xlims`, `ylims`

- `xticks`, `yticks`

## Annotations

To annotate a chart, you can make use of the information in the return value of a call to `linechart()`.

```@example
using Luxor

@drawsvg begin
background("gray90")
x = range(0, 4π, length=100)
y = sin.(x) .* exp.(-x ./ 6)

# draw the chart and save the return value
chart = linechart(x, y, 
    boundingbox=BoundingBox(Point(-240, -140), Point(240, 140)), 
    title="Damped sine")

# first calculate the peak value
peak = argmax(y)

# now use `topoint()` in the returned value
# to convert the data coordinates of
# this peak value to 
# drawing coordinates

p = chart.topoint(x[peak], y[peak])

# use this point on the current drawing
@layer begin
    sethue("tomato")
    setline(1.5)
    circle(p, 6, action = :stroke)
    arrow(p + (50, -30), p + (8, -5))
    text("peak = $(round(y[peak], digits=2))", p + (54, -34), 
        valign = :bottom)
end

# use `topoint()` again to find the band 
# between x = 5 and x = 8 and shade it
# y can span from top to bottom

@layer begin
    setopacity(0.15)
    box(chart.topoint(5, chart.ylims[2]), chart.topoint(8, chart.ylims[1]), action = :fill)
end
end 
```

Use `prolog` for annotation that should sit behind the data, like shaded bands.

## Fonts

The font selection uses the Toy API. (See the chapter on Text and Fonts for more details.)

There are keywords to specify the fonts for the title, axis labels, tick labels, legend, and point labels.

The `fontface` keyword lets you set the font for all text.

If you don't use this keyword, the font set by the most recent call to `fontface()` will be the default font for all text, although sizes will be adjusted to fit.

The `titlefont`, `axisfont`, `tickfont`, `legendfont`, and `pointlabelfont` keywords set the font just for that single type of text. `axisfont` covers both axis labels.

The `--font` keywords take the following information:

- `nothing` (the default)

- point size, such as 14

- a font name, eg "JuliaMono-Bold", at the default size

- a `(face, size)` tuple, such as `("DejaVu Serif", 20)`

Here's an example of (dubious) font choices.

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

## Gallery of examples

This chart shows two functions over a range from 0 to 2π.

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

This scatter chart draws the markers as pentagons using the `ngon()` function.

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("grey90")
linechart(randn(30) .* 2, randn(30);  
    style = :scatter, 
    marker = (pt, sz) -> ngon(pt, 3sz, 5, 0, :stroke), 
    zerolines = true, 
    title = "scatter", 
    frame = :box,
    background = "azure"
    )
end
```

The `smooth` keyword smooths out jagged data.

```@example
using Luxor, ColorSchemes, Dates
@drawsvg begin
background("antiquewhite")
linechart(Date(2026, 1, 1):Day(7):Date(2026, 12, 31), 
    cumsum(randn(53));  
    style = :area, 
    title = "dates, area", 
    smooth = true)
end
```

The style `:both` combines line and scatter charts.

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("ivory")
linechart(["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"], 
    [[3, 5, 2, 8, 6], [1, 4, 6, 5, 9]];  
    style = [:both, :both], 
    legend = ["a", "b"], 
    legendposition = :right, 
    title = "categories")
end
```

Use `xerror` and `yerror` for errors. Add `ColorSchemes.jl` if you want to specify a colorscheme.

```@example
using Luxor, ColorSchemes
@drawsvg begin
    background("black")
    sethue("white")
    linechart(
        1:8, exp10.(range(0, 5, length = 8));
        yscale = :log10,
        style = :both,
        linewidth = 3,
        color = ColorSchemes.coffee,
        yerror = exp10.(range(0, 5, length = 8)) .* 0.9,
        title = "log, errors"
    )
end
```

`hlines` and `vlines` draw straight lines over the chart.

```@example
using Luxor, ColorSchemes
@drawsvg begin
    background("antiquewhite")
    linechart(
        [1, 3, missing, 4, 2, 6, 5];
        style = :both,
        pointlabels = true,
        hlines = [1, 2, 3, 4],
        vlines = [2],
        title = "gaps, labels",
        background = "ivory"
    )
end
```

`xflip` and `yflip` draw the axis the other way round.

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
There are seven built-in marker shapes, or you
can define your own with a function.

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("ivory")
m = [:circle, :square, :triangle, :invertedtriangle, :cross, :plus, :star]

linechart([fill(i, 5) for i in 1:7];  
    style = :scatter, 
    marker = m, 
    markersize = 15, 
    color = ColorSchemes.Peru1,
    title = "markers")
end
```

Custom marker shape:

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
linechart([DateTime(2027, 1, 1, h) for h in 0:23], 
    rand(24) .* 1.0e8;
    linewidth=5,
    tickfont = ("Lato Bold", 18),
    title = "hours, big numbers")
end
```

You can control the styling and content for point labels using a function.

```@example
using Luxor
@drawsvg begin
background("antiquewhite")
pts = [(cos(a) * a, sin(a) * a) for a in 0:0.5:42]
linechart(pts,
    style = :both, 
    smooth = true,
    pointlabelfont = 6,
    pointlabels = (series, i, x, y) -> string(round.(pts[i], digits=1)),
    title = "smooth parametric")
end
```

Use `xlims` and `ylims` to restrict the data shown.

```@example
using Luxor, ColorSchemes
using Luxor, Colors, Random
Random.seed!(42)
@drawsvg begin
    background("ivory")
    linechart(
        [1:10, 1:10],
        [rand(10), rand(10)],
        ylims = (0.1, 0.4),
        xlims = (2, 8),
        markersize = (k, i, x, y) -> 2 + i,
        style = :both,
        color = [colorant"red", colorant"blue"],
        xerror = 0.3,
        titlefont = ("Lato Black Italic", 30),
        title = "clipped, bubbles",
        linestyle = :dot
    )
end
```

Use `xtickangle` to set the rotation of the tick labels.

```@example
using Luxor, ColorSchemes
@drawsvg begin
background("grey15")
sethue("white"),
linechart(string.("category number ", 1:12), rand(12);
    xtickangle = deg2rad(20),
    title = "rotated",
    style = :both)
end
```
