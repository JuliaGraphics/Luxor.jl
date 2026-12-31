# barcharts and linecharts

# a ColorScheme provides a list of colors
# anything else is passed through
_chart_colors(c::ColorScheme) = c.colors
_chart_colors(c) = c

# this is the default source of colours
const _lc_palette = ColorSchemes.seaborn_colorblind.colors

"""
    barchart(values;
            boundingbox = BoundingBox(O + (-250, -120), O + (250, 120)),
            bargap=10,
            margin = 5,
            border=false,
            color = none,
            labels=false,
            labelfunction = (values, i, lowpos, highpos, barwidth, scaledvalue) -> begin
                    label(string(values[i]), :n, highpos, offset=10)
              end,
            barfunction =  (values, i, lowpos, highpos, barwidth, scaledvalue) -> begin
                @layer begin
                    box(Point(lowpos.x - barwidth / 2, lowpos.y), Point(highpos.x + barwidth / 2, highpos.y), action = :fill)
                end
              end)

Draw a barchart where each bar is the height of a value in the `values` array. The bars
will be scaled to fit in a bounding box.

Text labels are drawn if the keyword `labels=true`.

# Extended help

Bars grow from zero: upwards for positive values, downwards for negative ones, and the scale
always includes zero. The function returns a vector of points; each is the center of a bar on
the zero line. `zeroline=false` hides the line drawn at zero when there are negative values.
`aspectratio` is the height of the plot area divided by its width (2 is twice as high as wide),
or `:equal` to make one unit of value as long as the width of one bar slot;
the chart is shrunk, centered, inside `boundingbox` to fit.

### Example

Draw a Fibonacci sequence as a barchart:

```julia
fib(n) = n > 2 ? fib(n - 1) + fib(n - 2) : 1
fibs = fib.(1:15)
@draw begin
    fontsize(12)
    barchart(fibs, labels=true)
end
```

To control the drawing of the text and bars, define functions that process the
end points:

`mybarfunction(values, i, lowpos, highpos, barwidth, scaledvalue)`

`mylabelfunction(values, i, lowpos, highpos, barwidth, scaledvalue)`

and pass them like this:

```julia
barchart(vals, barfunction=mybarfunction)
barchart(vals, labelfunction=mylabelfunction)
```

```julia
function myprologfunction(values, basepoint, minbarrange, maxbarrange, barchartheight)
    @layer begin
        setline(0.2)
        for i in 0:10:maximum(values)
            rule(boxbottomcenter(basepoint) + (0, -(rescale(i, minbarrange, maxbarrange) * barchartheight)))
        end
    end
end
```
"""
function barchart(
        values;
        boundingbox = BoundingBox(O + (-250, -120), O + (250, 120)),
        bargap = 10,
        margin = 5,
        border = false,
        labels = false,
        labelfunction = (values, i, lowpos, highpos, barwidth, scaledvalue) -> begin
            label(string(values[i]), values[i] < 0 ? :s : :n, highpos, offset = 10)
        end,
        barfunction = (values, i, lowpos, highpos, barwidth, scaledvalue) -> begin
            @layer begin
                box(Point(lowpos.x - barwidth / 2, lowpos.y), Point(highpos.x + barwidth / 2, highpos.y), action = :fill)
            end
        end,
        prologfunction = (values, basepoint, minbarrange, maxbarrange, barchartheight) -> (),
        zeroline = true,
        aspectratio = nothing,
        color = nothing,
        xlabels = nothing,
        title = "",
        xlabel = "",
        ylabel = ""
    )
    color = _chart_colors(color)
    # missing, nothing and NaN values leave gaps
    gaps = [!(v isa Real) || !isfinite(v) for v in values]
    if any(gaps)
        values = [g ? 0.0 : Float64(v) for (v, g) in zip(values, gaps)]
    end
    aspectratio === nothing || aspectratio === :equal || (aspectratio isa Real && aspectratio > 0) ||
        error("barchart() - aspectratio must be a positive number or :equal")
    fs = get_fontsize()
    minvalue, maxvalue = extrema(values)
    # leave room for value labels above the tallest and below the lowest bars
    toppad = labels && maxvalue > 0 ? 1.5fs : 0.0
    bottompad = labels && minvalue < 0 ? 1.5fs : 0.0
    # make room for the title, labels and tick labels inside the boundingbox
    left = isempty(ylabel) ? 0.0 : 1.5fs
    above = isempty(title) ? 0.0 : 2fs
    below = (xlabels === nothing ? 0.0 : 1.5fs + margin) + (isempty(xlabel) ? 0.0 : 1.5fs)
    outer = BoundingBox(boundingbox.corner1, boundingbox.corner2)
    if aspectratio !== nothing
        # shrink, centered: a number is height / width of the plot area; :equal makes one
        # unit of value as long as the width of one bar slot
        c = 2margin + toppad + bottompad
        w = boxwidth(outer) - left
        h = boxheight(outer) - above - below
        (w > 0 && h > c) || error("barchart() - the boundingbox is too small")
        if aspectratio === :equal
            yspan = max(maxvalue, 0.0) - min(minvalue, 0.0)
            yspan == 0 && (yspan = 1.0)   # all zero: the same range that is used for drawing
            wanted = length(values) / yspan   # width / bar height
            fitted = h - c
        else
            wanted = 1 / Float64(aspectratio)   # width / height
            fitted = h
        end
        if w > wanted * fitted
            d = (w - wanted * fitted) / 2
            outer = BoundingBox(outer.corner1 + (d, 0), outer.corner2 - (d, 0))
        else
            d = (fitted - w / wanted) / 2
            outer = BoundingBox(outer.corner1 + (0, d), outer.corner2 - (0, d))
        end
        # the margins and value labels must still leave room for the bars
        boxheight(outer) - above - below > c || error("barchart() - the boundingbox is too small")
    end
    boundingbox = BoundingBox(outer.corner1 + (left, above), outer.corner2 - (0, below))
    barchartwidth = boxwidth(boundingbox) - 2bargap - 2margin
    barchartheight = boxheight(boundingbox) - 2margin - toppad - bottompad
    barwidth = (barchartwidth - 2bargap) / length(values)
    if barwidth < 0.1
        throw(error("barchart() - bars are too small (< 0.1) at $(barwidth)"))
    end
    # bars grow from zero, up for positive values and down for negative ones
    minbarrange = min(minvalue, 0.0)
    maxbarrange = max(maxvalue, 0.0)
    maxbarrange == minbarrange && (maxbarrange = 1.0)
    unitheight = barchartheight / (maxbarrange - minbarrange)
    basepoint = boundingbox - (0, margin + bottompad)
    hpositions = between.(
        boxbottomleft(basepoint),
        boxbottomright(basepoint),
        # skip first and last, then take every other one, which is at halfway
        range(0.0, stop = 1.0, length = 2length(values) + 1)
    )[2:2:(end - 1)]
    # the point on the zero line at the middle of each bar
    zeropositions = hpositions .+ Ref(Point(0, minbarrange * unitheight))
    @layer begin
        if border
            box(boundingbox, :stroke)
        end
        prologfunction(values, basepoint, minbarrange, maxbarrange, barchartheight)
        if zeroline && minbarrange < 0
            @layer begin
                setline(0.5)
                line(Point(boxbottomleft(basepoint).x, zeropositions[1].y), Point(boxbottomright(basepoint).x, zeropositions[1].y), :stroke)
            end
        end
        for i in 1:length(values)
            scaledvalue = values[i] * unitheight # negative for negative values
            lowposition = zeropositions[i]
            highposition = lowposition - (0, scaledvalue) # -y coord
            gaps[i] && continue
            @layer begin
                color === nothing || sethue(color isa AbstractVector ? color[mod1(i, length(color))] : color)
                barfunction(values, i, lowposition, highposition, barwidth, scaledvalue)
            end
            labels && labelfunction(values, i, lowposition, highposition, barwidth, scaledvalue)
        end
        if xlabels !== nothing
            for i in eachindex(hpositions)
                i <= length(xlabels) && text(string(xlabels[i]), Point(hpositions[i].x, boundingbox.corner2.y + 0.3fs), halign = :center, valign = :top)
            end
        end
        isempty(xlabel) || text(xlabel, Point(midpoint(outer.corner1, outer.corner2).x, outer.corner2.y - margin), halign = :center, valign = :bottom)
        isempty(ylabel) || text(ylabel, Point(outer.corner1.x + 0.5fs, midpoint(outer.corner1, outer.corner2).y), halign = :center, valign = :middle, angle = -pi / 2)
        if !isempty(title)
            @layer begin
                fontsize(1.3fs)
                text(title, Point(midpoint(outer.corner1, outer.corner2).x, outer.corner1.y), halign = :center, valign = :top)
            end
        end
    end
    return zeropositions
end

"""
    barchart(x, y; kwargs...)

Draw a barchart of the numbers `y`, labelling the bars with `x` (strings, numbers or dates).
Accepts the same keywords as `barchart(values)`.
"""
barchart(x, y; kwargs...) = barchart(y; xlabels = x, kwargs...)

"""
    linechart(y; kwargs...)
    linechart(x, y; kwargs...)
    linechart(f::Function, x; kwargs...)

Draw a line chart and/or scatter chart of one or more
series, fitted inside `boundingbox`, on the current drawing.
Axes and text use the current color.

`y`: a vector of numbers, a vector of vectors, a matrix (one
series per column), a vector of Points or `(x, y)` tuples
(data values, y increasing upwards), a function, or a vector
of functions. `x`: numbers, dates, strings, or one vector
per series. `missing`, `nothing`, `NaN` and `Inf` leave
gaps.

Series keywords take one value, or a vector with one value
per series (cycled):

- `style`: `:line`, `:scatter`, `:both`, `:step`, `:stem`,
  `:area`
- `color` (a color, a vector of colors or a `ColorScheme`),
  `linewidth`, `linestyle` (a `setdash()` symbol or vector),
  `smooth`
- `marker`: `:circle`, `:square`, `:diamond`, `:triangle`,
  `:invertedtriangle`, `:cross`, `:plus`, `:star`, `:none`,
  or `(position, size) -> ...`
- `markersize`: a radius, or `(series, i, x, y) -> radius`

Axis keywords: `xlims`/`ylims` (`(low, high)`, either may be
`nothing`), `xscale`/`yscale` (`:linear`, `:log10`),
`xflip`, `yflip`, `xticks`/`yticks` (a count, a vector of
values or `value => label` pairs, or `:none`),
`xformat`/`yformat` (`value -> string`), `xtickangle`,
`grid` (`true`, `false`, `:x`, `:y`), `frame` (`:axes`,
`:box`, `:none`), `zerolines`.

Annotation keywords: `title`, `xlabel`, `ylabel`, `legend`
(vector of names), `legendposition` (`:topright`,
`:topleft`, `:bottomright`, `:bottomleft`, `:right`),
`legendcolor` (text color, default the current color),
`legendbackground` (box color, default `background` or
white; not drawn for `:right`), `pointlabels` (`true` or
`(series, i, x, y) -> string`), `hlines`, `vlines`,
`xerror`/`yerror` (a number, a vector, `(lower, upper)`, or
a vector of these per series).

Font keywords: `fontsize` and `fontface` set the default for
all text. `titlefont`, `axisfont` (axis labels), `tickfont`,
`legendfont` and `pointlabelfont` each take a size, a face
name, or `(face, size)`. The title is 1.3 times `fontsize`
by default.

Other keywords: `boundingbox`, `margin`, `aspectratio`
(height of the plot area divided by its width, so 2 is twice
as high as wide; or `:equal` for x and y units of the same
length, which needs numeric x values and `xscale` equal to
`yscale`; the plot area is shrunk and centered inside
`boundingbox` to fit), `background` (plot area color),
`baseline` (for `:area` and `:stem`), `prolog` and `epilog`
(called with the returned value before and after the data
are drawn).

Returns a named tuple: `positions` (a vector of Points for
each series, with `Point(NaN, NaN)` for gaps), `chartbox`,
`topoint(x, y)` (data to drawing coordinates), `xlims`,
`ylims`, `xticks` and `yticks`.

```julia
@draw linechart([sin, cos], range(0, 2π, length=50), legend=["sin", "cos"])
```
"""
function linechart(x, y; kwargs...)
    return _linechart(_lc_series(x, y)...; kwargs...)
end

linechart(y; kwargs...) = _linechart(_lc_series(nothing, y)...; kwargs...)

linechart(f::Function, x; kwargs...) = linechart(x, f; kwargs...)

linechart(fs::AbstractVector{<:Function}, x; kwargs...) = linechart(x, fs; kwargs...)

_lc_number(v::Real) = isfinite(v) ? Float64(v) : NaN
_lc_number(::Union{Missing, Nothing}) = NaN
_lc_number(v::Dates.TimeType) = Float64(Dates.value(Dates.DateTime(v)))

# x values can also be category names
_lc_x(v, categories) = _lc_number(v)

function _lc_x(v::Union{AbstractString, Symbol, AbstractChar}, categories)
    i = findfirst(==(string(v)), categories)
    i === nothing && error("linechart() - unknown category $v")
    return Float64(i)
end

_lc_ispair(v) = v isa Point || (v isa Tuple && length(v) == 2)
_lc_ispairs(v) = v isa AbstractVector && !isempty(v) && all(_lc_ispair, v)
_lc_pairx(p) = p isa Point ? p.x : p[1]
_lc_pairy(p) = p isa Point ? p.y : p[2]

# split y into a list of things that each describe one series
function _lc_split(y)
    y isa Function && return Any[y]
    y isa AbstractMatrix && return Any[y[:, j] for j in axes(y, 2)]
    _lc_ispairs(y) && return Any[y]
    if any(v -> v isa Union{AbstractVector, Function}, y)
        return Any[v for v in y]
    end
    return Any[y]
end

# returns (vector of (x, y) Float64 vectors, x kind, category names)
function _lc_series(x, y)
    ys = _lc_split(y)
    isempty(ys) && error("linechart() - there's no data to plot")
    pervector = x isa AbstractVector && !isempty(x) && all(v -> v isa AbstractVector, x)
    if pervector && length(x) != length(ys)
        error("linechart() - $(length(x)) x vectors supplied for $(length(ys)) series")
    end
    xs = Any[]
    for (k, s) in enumerate(ys)
        xk = pervector ? x[k] : x
        if _lc_ispairs(s)
            xk === nothing || error("linechart() - supply either x values or (x, y) pairs, not both")
            xk, ys[k] = _lc_pairx.(s), _lc_pairy.(s)
        elseif s isa Function
            xk === nothing && error("linechart() - a function needs x values")
            xk = collect(xk)
            ys[k] = s.(xk)
        elseif xk === nothing
            xk = 1:length(s)
        end
        length(xk) == length(ys[k]) ||
            error("linechart() - series $k has $(length(xk)) x values but $(length(ys[k])) y values")
        push!(xs, collect(xk))
    end
    values = [v for xk in xs for v in xk if !(v isa Union{Missing, Nothing})]
    kind, categories = :number, String[]
    if any(yk -> any(v -> v isa Union{Dates.TimeType, AbstractString}, yk), ys)
        error("linechart() - y values must be numbers")
    end
    if !isempty(values) && all(v -> v isa Union{AbstractString, Symbol, AbstractChar}, values)
        kind = :category
        categories = unique(string.(values))
        lookup = Dict(c => Float64(i) for (i, c) in enumerate(categories))
        xs = [Float64[v isa Union{Missing, Nothing} ? NaN : lookup[string(v)] for v in xk] for xk in xs]
    elseif !isempty(values) && all(v -> v isa Dates.TimeType, values)
        kind = all(v -> v isa Dates.Date, values) ? :date : :datetime
    elseif any(v -> v isa Union{Dates.TimeType, AbstractString}, values)
        error("linechart() - x values must all be numbers, all dates, or all strings")
    end
    data = [
        (x = Float64[_lc_number(v) for v in xk], y = Float64[_lc_number(v) for v in yk])
            for (xk, yk) in zip(xs, ys)
    ]
    return data, kind, categories
end

# the value of a per-series keyword for series k
_lc_pick(v, k) = v
_lc_pick(v::AbstractVector, k) = v[mod1(k, length(v))]

# a vector of numbers is a single dash pattern
_lc_pickdash(v, k) = v isa AbstractVector && all(d -> d isa Real, v) ? v : _lc_pick(v, k)

# expand an error specification into (lower, upper) vectors for series k
function _lc_errors(err, k, nseries, n)
    err === nothing && return (zeros(n), zeros(n))
    err isa Real && return (fill(abs(Float64(err)), n), fill(abs(Float64(err)), n))
    if err isa Tuple
        length(err) == 2 || error("linechart() - asymmetric errors are a (lower, upper) tuple")
        return (_lc_errors(err[1], k, nseries, n)[1], _lc_errors(err[2], k, nseries, n)[2])
    end
    err isa AbstractMatrix && return _lc_errors(err[:, k], 1, 1, n)
    # with several series, a `nothing` can only mean "no errors for this series"
    pointwise = nseries == 1 ? Union{Real, Missing, Nothing} : Union{Real, Missing}
    if all(v -> v isa pointwise, err)
        length(err) == n || error("linechart() - $(length(err)) error values for $n points")
        e = [(v = abs(_lc_number(d)); isnan(v) ? 0.0 : v) for d in err]
        return (e, e)
    end
    length(err) == nseries || error("linechart() - supply one error specification per series")
    return _lc_errors(err[k], 1, 1, n)
end

# transform between data values and axis values
_lc_forward(v, islog) = islog ? (v > 0 ? log10(v) : NaN) : v
_lc_inverse(t, islog) = islog ? exp10(t) : t

function _lc_nicestep(span, n)
    raw = span / max(n, 1)
    mag = exp10(floor(log10(raw)))
    for m in (1.0, 2.0, 2.5, 5.0)
        raw / mag <= m && return m * mag
    end
    return 10mag
end

function _lc_linearticks(lo, hi, n)
    step = _lc_nicestep(hi - lo, n)
    from, to = ceil(lo / step - 1.0e-9), floor(hi / step + 1.0e-9)
    return Float64[i * step for i in from:to], step
end

# limits in axis (possibly log) space
function _lc_limits(values, user, islog; nice = false, pad = 0.0, unit = 1.0)
    ulo, uhi = user === nothing ? (nothing, nothing) : user
    function convertlimit(v)
        v === nothing && return nothing
        t = _lc_forward(_lc_number(v), islog)
        isfinite(t) || error("linechart() - invalid axis limit $v")
        return t
    end
    lo, hi = convertlimit(ulo), convertlimit(uhi)
    finite = filter(isfinite, values)
    dlo, dhi = isempty(finite) ? (islog ? (0.0, 1.0) : (0.0, unit)) : extrema(finite)
    a = something(lo, hi === nothing ? dlo : min(dlo, hi))
    b = something(hi, max(dhi, a))
    if !(b - a > 1.0e-12 * max(abs(a), abs(b)))
        a == b && lo !== nothing && hi !== nothing && error("linechart() - axis limits are equal")
        d = islog ? 0.5 : unit
        a, b = lo === nothing ? a - d : a, hi === nothing ? b + d : b
    end
    a < b || error("linechart() - axis limits must be (low, high); use xflip or yflip to reverse")
    p = pad * (b - a)
    a, b = lo === nothing ? a - p : a, hi === nothing ? b + p : b
    if nice
        if islog
            a, b = lo === nothing ? floor(a) : a, hi === nothing ? ceil(b) : b
        else
            step = _lc_nicestep(b - a, 5)
            a = lo === nothing ? floor(a / step + 1.0e-9) * step : a
            b = hi === nothing ? ceil(b / step - 1.0e-9) * step : b
        end
    end
    return (a, b)
end

function _lc_format(v, step)
    v == 0 && return "0"
    if abs(v) >= 1.0e7 || abs(v) < 1.0e-4
        e = floor(Int, log10(abs(v)))
        m = round(v / exp10(e), digits = 6)
        abs(m) >= 10 && ((m, e) = (m / 10, e + 1))
        return string(isinteger(m) ? string(Int(m)) : string(m), "e", e)
    end
    # number of decimal places needed to show the step
    d = 0
    while d < 10 && !isapprox(step * exp10(d), round(step * exp10(d)), rtol = 1.0e-6)
        d += 1
    end
    d == 0 && return string(round(Int, v))
    whole, frac = split(string(round(v, digits = d)), '.')
    return string(whole, '.', rpad(frac, d, '0'))
end

function _lc_logticks(lo, hi, n)
    decades = floor(Int, lo):ceil(Int, hi)
    inrange(v) = lo - 1.0e-9 <= log10(v) <= hi + 1.0e-9
    every = max(1, ceil(Int, (hi - lo) / max(n, 1)))
    multipliers = hi - lo < 2.5 ? (1, 2, 5) : (1,)
    ticks = Float64[m * exp10(d) for d in decades[1:every:end] for m in multipliers if inrange(m * exp10(d))]
    if length(ticks) < 2
        ticks, _ = _lc_linearticks(exp10(lo), exp10(hi), n)
    end
    return ticks
end

# calendar-aware ticks; values are milliseconds as given by Dates.value()
function _lc_dateticks(lo, hi, n, kind)
    todatetime(v) = Dates.DateTime(Dates.UTM(round(Int64, v)))
    a, b = todatetime(lo), todatetime(hi)
    periods = Any[
        Dates.Second.((1, 2, 5, 10, 15, 30))..., Dates.Minute.((1, 2, 5, 10, 15, 30))...,
        Dates.Hour.((1, 2, 3, 6, 12))..., Dates.Day.((1, 2))..., Dates.Week.((1, 2))...,
        Dates.Month.((1, 2, 3, 6))..., Dates.Year.((1, 2, 5, 10, 20, 25, 50, 100, 200, 500, 1000))...,
    ]
    kind == :date && filter!(p -> p isa Union{Dates.Day, Dates.Week, Dates.Month, Dates.Year}, periods)
    approx(p) = p isa Dates.Year ? 365.25 * 86400000 * Dates.value(p) :
        p isa Dates.Month ? 30.44 * 86400000 * Dates.value(p) :
        Float64(Dates.value(Dates.Millisecond(p)))
    i = findfirst(p -> (hi - lo) / approx(p) <= n, periods)
    period = periods[something(i, length(periods))]
    t = if period isa Dates.Year
        Dates.DateTime(div(Dates.year(a), Dates.value(period)) * Dates.value(period))
    elseif period isa Dates.Month
        Dates.DateTime(Dates.year(a), div(Dates.month(a) - 1, Dates.value(period)) * Dates.value(period) + 1)
    elseif period isa Union{Dates.Day, Dates.Week}
        floor(a, period isa Dates.Week ? Dates.Week(1) : Dates.Day(1))
    else
        Dates.DateTime(Dates.Date(a))
    end
    ticks = Dates.DateTime[]
    while t <= b
        t >= a && push!(ticks, t)
        t += period
    end
    format = period isa Dates.Year ? "yyyy" :
        period isa Dates.Month ? "u yyyy" :
        period isa Union{Dates.Day, Dates.Week} ? "d u" :
        period isa Dates.Second ? "HH:MM:SS" : "HH:MM"
    labels = [Dates.format(t, t == floor(t, Dates.Day) && format[1] == 'H' ? "d u" : format) for t in ticks]
    return Float64.(Dates.value.(ticks)), labels
end

# returns tick values (in data units) and their labels
function _lc_ticks(spec, formatter, lims, islog, kind, categories, n)
    (spec === :none || spec === false) && return Float64[], String[]
    lo, hi = lims
    visible(v) = (t = _lc_forward(v, islog); lo - 1.0e-9 * (hi - lo) <= t <= hi + 1.0e-9 * (hi - lo))
    spec isa Integer && (n = spec; spec = nothing)
    local values, labels
    step = nothing
    if spec !== nothing
        given = collect(spec)
        raw = [v isa Pair ? v.first : v for v in given]
        values = Float64[_lc_x(v, categories) for v in raw]
        labels = String[
            v isa Pair ? string(v.second) :
                v isa Dates.TimeType ? string(v) :
                _lc_format(Float64(v), Float64(v)) for v in given
        ]
    elseif kind == :category
        every = max(1, ceil(Int, (hi - lo) / max(n, 1)))
        values = Float64.(1:every:length(categories))
        labels = categories[1:every:end]
    elseif kind in (:date, :datetime)
        values, labels = _lc_dateticks(lo, hi, n, kind)
    else
        if islog
            values = _lc_logticks(lo, hi, n)
        else
            values, step = _lc_linearticks(lo, hi, n)
        end
        labels = String[_lc_format(v, something(step, v)) for v in values]
    end
    if formatter !== nothing
        labels = String[
            string(
                    formatter(
                        kind in (:date, :datetime) ?
                        Dates.DateTime(Dates.UTM(round(Int64, v))) :
                        kind == :category && isinteger(v) && 1 <= v <= length(categories) ? categories[Int(v)] : v
                    )
                )
                for v in values
        ]
    end
    keep = findall(visible, values)
    return values[keep], labels[keep]
end

# let's draw some stuff

_lc_width(s) = isempty(s) ? 0.0 : textextents(s)[5]

# a font is a size, a face name, or (face, size); `nothing` means the default
function _lc_font(spec, size)
    spec === nothing && return (face = nothing, size = Float64(size))
    spec isa Real && return (face = nothing, size = Float64(spec))
    spec isa AbstractString && return (face = String(spec), size = Float64(size))
    if spec isa Tuple && length(spec) == 2 && spec[1] isa AbstractString && spec[2] isa Real
        return (face = String(spec[1]), size = Float64(spec[2]))
    end
    error("linechart() - a font is a size, a face name or (face, size), not $spec")
end

function _lc_usefont(font)
    font.face === nothing || Luxor.fontface(font.face)
    return Luxor.fontsize(font.size)
end

function _lc_widths(items, font)
    gsave()
    try
        _lc_usefont(font)
        return Float64[_lc_width(s) for s in items]
    finally
        grestore()
    end
end

_lc_isgap(p) = isnan(p.x) || isnan(p.y)

function _lc_marker(shape, p, r)
    return if shape isa Function
        @layer shape(p, r)
    elseif shape === :circle
        circle(p, r, action = :fill)
    elseif shape === :square
        box(p, 1.8r, 1.8r, action = :fill)
    elseif shape === :diamond
        poly([p + (0, -1.3r), p + (1.3r, 0), p + (0, 1.3r), p + (-1.3r, 0)], action = :fill, close = true)
    elseif shape === :triangle || shape === :invertedtriangle
        u = shape === :triangle ? 1.3r : -1.3r
        poly([p + (0, -u), p + (0.866u, 0.5u), p + (-0.866u, 0.5u)], action = :fill, close = true)
    elseif shape === :cross || shape === :plus
        d = shape === :cross ? Point(0.8r, 0.8r) : Point(1.2r, 0)
        e = shape === :cross ? Point(0.8r, -0.8r) : Point(0, 1.2r)
        setline(max(1.0, r / 2.5))
        line(p - d, p + d, :stroke)
        line(p - e, p + e, :stroke)
    elseif shape === :star
        star(p, 1.5r, 5, 0.45, -π / 2, action = :fill)
    end
end

# split series into runs
function _lc_runs(pts)
    runs = [Point[]]
    for p in pts
        if _lc_isgap(p)
            isempty(last(runs)) || push!(runs, Point[])
        else
            push!(last(runs), p)
        end
    end
    return filter!(!isempty, runs)
end

# tangents for smooth curves: 
# monotone cubic when x is monotonic, else Catmull-Rom
# TODO = refactor

function _lc_tangents(pts)
    n = length(pts)
    dx = [pts[i + 1].x - pts[i].x for i in 1:(n - 1)]
    if !(all(>(0), dx) || all(<(0), dx))
        return [(pts[min(i + 1, n)] - pts[max(i - 1, 1)]) / 6 for i in 1:n]
    end
    d = [(pts[i + 1].y - pts[i].y) / dx[i] for i in 1:(n - 1)]
    m = [i == 1 ? d[1] : i == n ? d[end] : d[i - 1] * d[i] <= 0 ? 0.0 : (d[i - 1] + d[i]) / 2 for i in 1:n]
    for i in 1:(n - 1)
        if d[i] == 0
            m[i] = m[i + 1] = 0.0
        else
            h = hypot(m[i] / d[i], m[i + 1] / d[i])
            h > 3 && ((m[i], m[i + 1]) = (3m[i] / h, 3m[i + 1] / h))
        end
    end
    h = [i == 1 ? dx[1] : i == n ? dx[end] : (dx[i - 1] + dx[i]) / 2 for i in 1:n]
    return [Point(h[i], m[i] * h[i]) / 3 for i in 1:n]
end

# add the path 

function _lc_trace(pts, style, smooth)
    move(pts[1])
    return if style === :step
        for i in 2:length(pts)
            line(Point(pts[i].x, pts[i - 1].y))
            line(pts[i])
        end
    elseif smooth && length(pts) > 2
        t = _lc_tangents(pts)
        for i in 1:(length(pts) - 1)
            curve(pts[i] + t[i], pts[i + 1] - t[i + 1], pts[i + 1])
        end
    else
        foreach(line, pts[2:end])
    end
end

function _linechart(
        data, kind, categories;
        boundingbox = BoundingBox(O + (-250, -175), O + (250, 175)), margin = 5,
        fontsize = 10, fontface = nothing, titlefont = nothing, axisfont = nothing,
        tickfont = nothing, legendfont = nothing, pointlabelfont = nothing,
        background = nothing, baseline = 0, aspectratio = nothing,
        style = :line, color = _lc_palette, linewidth = 1.5, linestyle = :solid,
        smooth = false, marker = nothing, markersize = 3,
        xlims = nothing, ylims = nothing, xscale = :linear, yscale = :linear,
        xflip = false, yflip = false, xticks = nothing, yticks = nothing,
        xformat = nothing, yformat = nothing, xtickangle = 0.0,
        grid = true, frame = :axes, zerolines = false,
        title = "", xlabel = "", ylabel = "", legend = nothing, legendposition = :topright,
        legendcolor = nothing, legendbackground = nothing,
        pointlabels = false, hlines = (), vlines = (), xerror = nothing, yerror = nothing,
        prolog = info -> nothing, epilog = info -> nothing
    )
    nseries = length(data)
    color = _chart_colors(color)
    # a ColorScheme given for a single color stands for its first color
    onecolor(c) = c isa ColorScheme ? first(c.colors) : c
    background, legendcolor, legendbackground = onecolor(background), onecolor(legendcolor), onecolor(legendbackground)
    for (name, value) in (("xscale", xscale), ("yscale", yscale))
        value in (:linear, :log10) || error("linechart() - $name must be :linear or :log10")
    end
    xlog, ylog = xscale === :log10, yscale === :log10
    xlog && kind != :number && error("linechart() - log x scale needs numeric x values")
    aspectratio === nothing || aspectratio === :equal || (aspectratio isa Real && aspectratio > 0) ||
        error("linechart() - aspectratio must be a positive number or :equal")
    if aspectratio === :equal
        kind == :number || error("linechart() - aspectratio = :equal needs numeric x values")
        xscale === yscale || error("linechart() - aspectratio = :equal needs xscale and yscale to be the same")
    end
    frame in (:axes, :box, :none) || error("linechart() - unknown frame $frame")
    legendposition in (:topright, :topleft, :bottomright, :bottomleft, :right) ||
        error("linechart() - unknown legendposition $legendposition")

    styles = [_lc_pick(style, k) for k in 1:nseries]
    all(in((:line, :scatter, :both, :step, :stem, :area)), styles) ||
        error("linechart() - unknown style in $style")
    markers = [
        something(_lc_pick(marker, k), styles[k] in (:scatter, :both, :stem) ? :circle : :none)
            for k in 1:nseries
    ]
    shapes = (:circle, :square, :diamond, :triangle, :invertedtriangle, :cross, :plus, :star, :none)
    all(m -> m isa Function || m in shapes, markers) || error("linechart() - unknown marker in $marker")
    colors = [_lc_pick(color, k) for k in 1:nseries]
    xerrs = [_lc_errors(xerror, k, nseries, length(data[k].x)) for k in 1:nseries]
    yerrs = [_lc_errors(yerror, k, nseries, length(data[k].y)) for k in 1:nseries]

    # data in axis space, including the extent of any error bars
    allx, ally = Float64[], Float64[]
    for (k, s) in enumerate(data)
        for i in eachindex(s.x)
            isfinite(_lc_forward(s.x[i], xlog)) && isfinite(_lc_forward(s.y[i], ylog)) || continue
            for v in (s.x[i] - xerrs[k][1][i], s.x[i], s.x[i] + xerrs[k][2][i])
                push!(allx, _lc_forward(v, xlog))
            end
            for v in (s.y[i] - yerrs[k][1][i], s.y[i], s.y[i] + yerrs[k][2][i])
                push!(ally, _lc_forward(v, ylog))
            end
        end
    end
    append!(allx, [_lc_forward(_lc_x(v, categories), xlog) for v in vlines])
    append!(ally, [_lc_forward(_lc_number(v), ylog) for v in hlines])
    !ylog && any(in((:area, :stem)), styles) && push!(ally, _lc_number(baseline))

    # keep markers and categories clear of the edges
    xpad = any(!=(:none), markers) || kind == :category ? 0.03 : 0.0
    xunit = kind in (:date, :datetime) ? 86400000.0 : 1.0
    xlims = xlims === nothing ? nothing : map(v -> v === nothing ? v : _lc_x(v, categories), Tuple(xlims))
    xl = _lc_limits(allx, xlims, xlog, pad = xpad, unit = xunit)
    yl = _lc_limits(ally, ylims, ylog, nice = true)

    legendnames = legend === nothing ? String[] : String[string(l) for l in legend]
    length(legendnames) <= nseries || error("linechart() - more legend names than series")

    result = nothing
    gsave()
    try
        fontface === nothing || Luxor.fontface(fontface) # Toy API
        Luxor.fontsize(fontsize)
        titlef, axisf, tickf = _lc_font(titlefont, 1.3fontsize), _lc_font(axisfont, fontsize), _lc_font(tickfont, fontsize)
        legendf, pointf = _lc_font(legendfont, fontsize), _lc_font(pointlabelfont, fontsize)
        setdash("solid")
        newpath()
        gap, ticklength = 0.4fontsize, 0.4fontsize

        # layout: vertical first, because y tick labels set the left margin
        local outer, top, bottom, left, right, height, width, angle, roughlabels, widest, yv, ylabels
        local legendwidth, outside

        # with an aspectratio the plot area is shrunk, a little more on each pass, to fit it:
        # a number is height / width of the plot area; :equal makes x and y units the same length
        wh = aspectratio === nothing ? nothing :
            aspectratio === :equal ? (xl[2] - xl[1]) / (yl[2] - yl[1]) :
            1 / Float64(aspectratio)
        shrink = (0.0, 0.0)
        for pass in 1:5
            outer = (
                top = boundingbox.corner1.y + margin + shrink[2], bottom = boundingbox.corner2.y - margin - shrink[2],
                left = boundingbox.corner1.x + margin + shrink[1], right = boundingbox.corner2.x - margin - shrink[1],
            )
            top = outer.top + (isempty(title) ? 0.6fontsize : titlef.size + 2gap)
            legendwidth = isempty(legendnames) ? 0.0 : maximum(_lc_widths(legendnames, legendf)) + 2.5legendf.size + 2gap
            outside = !isempty(legendnames) && legendposition === :right

            # x tick labels may be rotated, so find out how tall they are
            angle = Float64(xtickangle)
            _, roughlabels = _lc_ticks(xticks, xformat, xl, xlog, kind, categories, 6)
            widest = isempty(roughlabels) ? 0.0 : maximum(_lc_widths(roughlabels, tickf))
            xtickheight = isempty(roughlabels) ? 0.0 : tickf.size + abs(sin(angle)) * widest
            bottom = outer.bottom - xtickheight - ticklength - gap - (isempty(xlabel) ? 0.0 : axisf.size + 2gap)
            height = bottom - top
            height > 0 || error("linechart() - the boundingbox is too short")

            ycount = clamp(floor(Int, height / 3tickf.size), 2, 8)
            yv, ylabels = _lc_ticks(yticks, yformat, yl, ylog, :number, String[], ycount)
            left = outer.left + (isempty(ylabels) ? 0.0 : maximum(_lc_widths(ylabels, tickf)) + ticklength + gap) +
                (isempty(ylabel) ? 0.0 : axisf.size + 2gap)
            right = outer.right - (outside ? legendwidth + gap : 0.0)
            # leave room for half of the last x tick label
            right -= isempty(roughlabels) || angle != 0 ? 0.0 : _lc_widths([last(roughlabels)], tickf)[1] / 2
            # rotated labels stick out sideways from the first or last tick
            if angle != 0 && !isempty(roughlabels)
                overhang = abs(cos(angle)) * widest
                angle < 0 ? (left = max(left, outer.left + overhang)) : (right = min(right, outer.right - overhang))
            end
            width = right - left
            width > 0 || error("linechart() - the boundingbox is too narrow")
            wh === nothing && break
            abs(width / height - wh) <= 1.0e-6 * wh && break
            shrink = width > wh * height ? (shrink[1] + (width - wh * height) / 2, shrink[2]) :
                (shrink[1], shrink[2] + (height - width / wh) / 2)
        end

        # reduce the number of x ticks until the labels fit
        xcount = kind == :category ? length(categories) : 10
        xv, xlabels = _lc_ticks(xticks, xformat, xl, xlog, kind, categories, xcount)
        while xticks === nothing && xcount > 1 && !isempty(xlabels)
            needed = angle == 0 ? maximum(_lc_widths(xlabels, tickf)) + tickf.size : 1.3tickf.size / max(abs(sin(angle)), 0.2)
            length(xlabels) * needed <= width && break
            xcount -= 1
            xv, xlabels = _lc_ticks(xticks, xformat, xl, xlog, kind, categories, xcount)
        end

        chartbox = BoundingBox(Point(left, top), Point(right, bottom))
        function screenx(v)
            f = (_lc_forward(v, xlog) - xl[1]) / (xl[2] - xl[1])
            return left + (xflip ? 1 - f : f) * width
        end
        function screeny(v)
            f = (_lc_forward(v, ylog) - yl[1]) / (yl[2] - yl[1])
            return bottom - (yflip ? 1 - f : f) * height
        end
        topoint(x, y) = Point(screenx(_lc_x(x, categories)), screeny(_lc_number(y)))
        inside(p) = left - 0.01 <= p.x <= right + 0.01 && top - 0.01 <= p.y <= bottom + 0.01
        positions = [
            map((x, y) -> (p = Point(screenx(x), screeny(y)); _lc_isgap(p) ? Point(NaN, NaN) : p), s.x, s.y)
                for s in data
        ]
        datalimits(l, islog) = (_lc_inverse(l[1], islog), _lc_inverse(l[2], islog))
        result = (
            positions = positions, chartbox = chartbox, topoint = topoint,
            xlims = datalimits(xl, xlog), ylims = datalimits(yl, ylog), xticks = xv, yticks = yv,
        )

        if background !== nothing
            @layer begin
                sethue(background)
                box(chartbox, action = :fill)
            end
        end

        # grid
        @layer begin
            setopacity(0.15)
            setline(0.5)
            if grid === true || grid === :x
                foreach(v -> line(Point(screenx(v), top), Point(screenx(v), bottom), :stroke), xv)
            end
            if grid === true || grid === :y
                foreach(v -> line(Point(left, screeny(v)), Point(right, screeny(v)), :stroke), yv)
            end
        end

        @layer begin
            prolog(result)
        end
        # everything in this layer is clipped to the data area
        @layer begin
            box(chartbox, action = :clip)
            @layer begin
                setline(0.75)
                zerolines && !ylog && line(Point(left, screeny(0)), Point(right, screeny(0)), :stroke)
                zerolines && !xlog && kind == :number &&
                    line(Point(screenx(0), top), Point(screenx(0), bottom), :stroke)
                setdash("dash")
                for v in hlines
                    y = screeny(_lc_number(v))
                    isnan(y) || line(Point(left, y), Point(right, y), :stroke)
                end
                for v in vlines
                    x = screenx(_lc_x(v, categories))
                    isnan(x) || line(Point(x, top), Point(x, bottom), :stroke)
                end
            end
            base = ylog ? (yflip ? top : bottom) : screeny(_lc_number(baseline))
            for (k, pts) in enumerate(positions)
                styles[k] === :area || continue
                @layer begin
                    sethue(colors[k])
                    setopacity(0.25)
                    for run in _lc_runs(pts)
                        length(run) > 1 || continue
                        _lc_trace(run, :area, _lc_pick(smooth, k))
                        line(Point(last(run).x, base))
                        line(Point(first(run).x, base))
                        closepath()
                        fillpath()
                    end
                end
            end
            for (k, pts) in enumerate(positions)
                @layer begin
                    sethue(colors[k])
                    setline(_lc_pick(linewidth, k))
                    setdash(_lc_pickdash(linestyle, k))
                    if styles[k] === :stem
                        for p in pts
                            _lc_isgap(p) || line(Point(p.x, base), p, :stroke)
                        end
                    elseif styles[k] !== :scatter
                        for run in _lc_runs(pts)
                            length(run) > 1 || continue
                            _lc_trace(run, styles[k], _lc_pick(smooth, k))
                            strokepath()
                        end
                    end
                    # error bars
                    setdash("solid")
                    setline(1)
                    s, cap = data[k], 0.3fontsize
                    for i in eachindex(pts)
                        _lc_isgap(pts[i]) && continue
                        below, above = yerrs[k][1][i], yerrs[k][2][i]
                        if below > 0 || above > 0
                            y1, y2 = screeny(s.y[i] - below), screeny(s.y[i] + above)
                            # a lower limit that can't be shown on a log scale runs off the chart
                            isnan(y1) && (y1 = yflip ? top - cap : bottom + cap)
                            a, b = Point(pts[i].x, y1), Point(pts[i].x, y2)
                            line(a, b, :stroke)
                            line(a - (cap, 0), a + (cap, 0), :stroke)
                            line(b - (cap, 0), b + (cap, 0), :stroke)
                        end
                        below, above = xerrs[k][1][i], xerrs[k][2][i]
                        if below > 0 || above > 0
                            x1, x2 = screenx(s.x[i] - below), screenx(s.x[i] + above)
                            isnan(x1) && (x1 = xflip ? right + cap : left - cap)
                            a, b = Point(x1, pts[i].y), Point(x2, pts[i].y)
                            line(a, b, :stroke)
                            line(a - (0, cap), a + (0, cap), :stroke)
                            line(b - (0, cap), b + (0, cap), :stroke)
                        end
                    end
                end
            end
        end

        # markers and point labels are not clipped, but are only drawn inside the limits
        for (k, pts) in enumerate(positions)
            s = data[k]
            for (i, p) in enumerate(pts)
                (_lc_isgap(p) || !inside(p)) && continue
                r = _lc_pick(markersize, k)
                r isa Function && (r = r(k, i, s.x[i], s.y[i]))
                if markers[k] !== :none && r > 0
                    @layer begin
                        sethue(colors[k])
                        _lc_marker(markers[k], p, r)
                    end
                end
                if pointlabels !== false
                    value = round(s.y[i], sigdigits = 4)
                    str = pointlabels === true ? (isinteger(value) && abs(value) < 1.0e15 ? string(Int(value)) : string(value)) :
                        string(pointlabels(k, i, s.x[i], s.y[i]))
                    offset = (markers[k] === :none || r <= 0 ? 0 : r) + gap
                    @layer begin
                        _lc_usefont(pointf)
                        text(str, p - (0, offset), halign = :center, valign = :bottom)
                    end
                end
            end
        end

        # axes, ticks and labels
        @layer begin
            setline(1)
            if frame === :box
                box(chartbox, action = :stroke)
            elseif frame === :axes
                line(Point(left, top), Point(left, bottom), :stroke)
                line(Point(left, bottom), Point(right, bottom), :stroke)
            end
            _lc_usefont(tickf)
            for (v, str) in zip(xv, xlabels)
                p = Point(screenx(v), bottom)
                frame === :none || line(p, p + (0, ticklength), :stroke)
                q = p + (0, ticklength + gap)
                if angle == 0
                    text(str, q, halign = :center, valign = :top)
                else
                    text(str, q, halign = angle > 0 ? :left : :right, valign = :middle, angle = angle)
                end
            end
            for (v, str) in zip(yv, ylabels)
                p = Point(left, screeny(v))
                frame === :none || line(p, p - (ticklength, 0), :stroke)
                text(str, p - (ticklength + gap, 0), halign = :right, valign = :middle)
            end
        end
        center = midpoint(chartbox.corner1, chartbox.corner2)
        @layer begin
            _lc_usefont(axisf)
            isempty(xlabel) || text(xlabel, Point(center.x, outer.bottom), halign = :center, valign = :bottom)
            isempty(ylabel) || text(
                ylabel, Point(outer.left + axisf.size / 2, center.y),
                halign = :center, valign = :middle, angle = -π / 2
            )
        end
        if !isempty(title)
            @layer begin
                _lc_usefont(titlef)
                text(title, Point(center.x, outer.top), halign = :center, valign = :top)
            end
        end

        # legend
        if !isempty(legendnames)
            lsz = legendf.size
            rowheight = 1.5lsz
            legendheight = length(legendnames) * rowheight + gap
            x = outside ? right + gap :
                legendposition in (:topleft, :bottomleft) ? left + gap : right - gap - legendwidth
            y = legendposition in (:bottomleft, :bottomright) ? bottom - gap - legendheight :
                outside ? top : top + gap
            if !outside
                legendbox = BoundingBox(Point(x, y), Point(x + legendwidth, y + legendheight))
                @layer begin
                    sethue(something(legendbackground, background, "white"))
                    setopacity(0.85)
                    box(legendbox, action = :fill)
                end
                @layer begin
                    setopacity(0.3)
                    setline(0.5)
                    box(legendbox, action = :stroke)
                end
            end
            for (k, name) in enumerate(legendnames)
                p = Point(x + gap, y + gap / 2 + (k - 0.5) * rowheight)
                @layer begin
                    sethue(colors[k])
                    setline(styles[k] === :area ? 0.8lsz : _lc_pick(linewidth, k))
                    setdash(_lc_pickdash(linestyle, k))
                    styles[k] === :scatter || line(p, p + (2lsz, 0), :stroke)
                    setdash("solid")
                    markers[k] === :none || _lc_marker(markers[k], p + (lsz, 0), 0.3lsz)
                end
                @layer begin
                    _lc_usefont(legendf)
                    legendcolor === nothing || sethue(legendcolor)
                    text(name, p + (2.5lsz, 0), valign = :middle)
                end
            end
        end
        @layer begin
            epilog(result)
        end
    finally
        newpath()
        grestore()
    end
    return result
end
