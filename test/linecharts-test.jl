#!/usr/bin/env julia

using Luxor, Test, Random, Dates

Random.seed!(42)

@testset "linechart data and limits" begin
    Drawing(600, 400, :rec)
    origin()

    r = linechart([1, 4, 2, 8])
    @test length(r.positions) == 1
    @test length(r.positions[1]) == 4
    @test all(p -> isinside(p, r.chartbox), r.positions[1])
    @test r.positions[1][1] ≈ r.topoint(1, 1)
    # y increases upwards
    @test r.positions[1][4].y < r.positions[1][1].y
    @test r.ylims == (0.0, 8.0)

    # the chart stays inside its boundingbox
    bbox = BoundingBox(Point(-100, -80), Point(100, 80))
    r = linechart(rand(10), boundingbox=bbox, title="t", xlabel="x", ylabel="y")
    @test isinside(r.chartbox.corner1, bbox)
    @test isinside(r.chartbox.corner2, bbox)

    # shapes of input
    @test length(linechart([[1, 2], [3, 4, 5]]).positions) == 2
    @test length(linechart(rand(5, 3)).positions) == 3
    @test length(linechart(1:5, rand(5, 2)).positions) == 2
    @test length(linechart([1:3, 1:4], [rand(3), rand(4)]).positions) == 2
    @test length(linechart([sin, cos], 0:0.5:6).positions) == 2
    @test length(linechart(sin, 0:0.5:6).positions[1]) == 13
    @test length(linechart(0:0.5:6, [sin, cos]).positions) == 2
    @test length(linechart([(1, 2), (3, 4)]).positions[1]) == 2
    @test length(linechart([[Point(1, 2), Point(3, 4)], [Point(0, 0)]]).positions) == 2
    @test linechart([Point(1, 2), Point(3, 4)]).xlims == (1.0, 3.0)
    @test length(linechart(Float64[]).positions[1]) == 0

    # gaps
    r = linechart([1, missing, nothing, NaN, Inf, 2])
    @test count(p -> isnan(p.x), r.positions[1]) == 4
    @test r.ylims == (1.0, 2.0)

    # degenerate data
    @test linechart([3, 3, 3]).ylims == (2.0, 4.0)
    @test linechart([5]).xlims == (0.0, 2.0)
    @test linechart([NaN, NaN]).ylims == (0.0, 1.0)

    # limits
    r = linechart(1:10, 1:10, xlims=(2, 5), ylims=(0, nothing))
    @test r.xlims == (2.0, 5.0)
    @test r.ylims == (0.0, 10.0)
    @test linechart([1, 2], ylims=(5, nothing)).ylims == (5.0, 6.0)

    # flipping
    r = linechart([1, 2], xflip=true, yflip=true)
    @test r.positions[1][1].x > r.positions[1][2].x
    @test r.positions[1][1].y < r.positions[1][2].y

    # log scales
    r = linechart([1, 10, 100, 0, -1], yscale=:log10)
    @test r.ylims == (1.0, 100.0)
    @test r.yticks == [1.0, 2.0, 5.0, 10.0, 20.0, 50.0, 100.0]
    @test linechart([1, 1e5], yscale=:log10).yticks == exp10.(0:5)
    p = r.positions[1]
    @test p[1].y - p[2].y ≈ p[2].y - p[3].y
    @test isnan(p[4].x) && isnan(p[5].x)
    r = linechart([1, 10, 100], [1, 2, 3], xscale=:log10)
    @test r.positions[1][2].x ≈ midpoint(r.positions[1][1], r.positions[1][3]).x

    # error bars widen the limits
    @test linechart([1, 2], yerror=1).ylims == (0.0, 3.0)
    @test linechart([1, 2], yerror=(0, [1, 3])).ylims == (1.0, 5.0)
    @test linechart([[1, 2], [3, 4]], yerror=[nothing, 2]).ylims == (1.0, 6.0)
    @test linechart([[1, 2], [3, 4]], yerror=[nothing, nothing]).ylims == (1.0, 4.0)
    @test linechart(1:2, [1, 2], xerror=[1, 1], xlims=nothing).xlims == (0.0, 3.0)

    # area and stem include the baseline
    @test linechart([5, 6], style=:area).ylims[1] == 0.0
    @test linechart([5, 6], style=:stem, baseline=2).ylims[1] == 2.0

    # dates, times and categories
    r = linechart(Date(2026, 1, 1):Month(1):Date(2026, 12, 1), 1:12)
    @test r.positions[1][1] ≈ r.topoint(Date(2026, 1, 1), 1)
    @test length(r.xticks) > 1
    for span in (Second(20), Minute(45), Hour(30), Day(9), Week(12), Year(3), Year(300))
        t = DateTime(2026, 3, 5, 7, 8, 9)
        @test !isempty(linechart([t, t + span], [1, 2]).xticks)
    end
    r = linechart(["a", "b", "c"], [[1, 2, 3], [3, 2, 1]], vlines=["b"])
    @test r.xticks == [1.0, 2.0, 3.0]
    @test r.topoint("b", 2) ≈ r.positions[1][2]

    # ticks and formatting
    @test linechart([0, 1], yticks=[0, 0.5, 1, 7]).yticks == [0.0, 0.5, 1.0]
    @test isempty(linechart([0, 1], xticks=:none).xticks)
    @test linechart([0, 1], yticks=[0 => "low", 1 => "high"]).yticks == [0.0, 1.0]
    @test Luxor._lc_format(0.5, 0.25) == "0.50"
    @test Luxor._lc_format(20.0, 10.0) == "20"
    @test Luxor._lc_format(2.5e7, 5e6) == "2.5e7"
    @test Luxor._lc_format(-2.0e-5, 1.0e-5) == "-2e-5"

    finish()
end

@testset "linechart fonts" begin
    Drawing(600, 400, :rec)
    origin()
    bbox = BoundingBox(Point(-200, -120), Point(200, 120))
    base = linechart(1:5, rand(5), boundingbox=bbox, title="t", xlabel="x", ylabel="y", legend=["a"])
    big = linechart(1:5, rand(5), boundingbox=bbox, title="t", xlabel="x", ylabel="y", legend=["a"],
        titlefont=24, axisfont=("DejaVu Serif", 16), tickfont=14, legendfont="DejaVu Sans", pointlabelfont=12)
    # larger fonts take space from the plot area
    @test big.chartbox.corner2.y - big.chartbox.corner1.y < base.chartbox.corner2.y - base.chartbox.corner1.y
    @test big.chartbox.corner2.x - big.chartbox.corner1.x < base.chartbox.corner2.x - base.chartbox.corner1.x
    @test length(linechart(1:5, rand(5), fontface="DejaVu Serif", fontsize=12, pointlabels=true).positions) == 1
    @test_throws ErrorException linechart(1:5, rand(5), titlefont=:big)
    @test_throws ErrorException linechart(1:5, rand(5), tickfont=("DejaVu Sans", "x"))
    fontface("DejaVu Sans"); fontsize(23)
    linechart(1:5, rand(5), fontface="DejaVu Serif", titlefont=30, title="t", legend=["a"])
    @test get_fontsize() ≈ 23
    finish()
end

@testset "linechart aspectratio" begin
    Drawing(600, 400, :rec)
    @test_throws ErrorException linechart(1:5, rand(5), aspectratio=0)
    @test_throws ErrorException linechart(1:5, rand(5), aspectratio="wide")
    # xscale must be :linear or :log10
    @test_throws ErrorException linechart(1:5, rand(5), xscale=2, yscale=3, aspectratio=1)
    finish()
end

@testset "linechart errors and graphics state" begin
    Drawing(600, 400, :rec)
    origin()
    @test_throws ErrorException linechart([1, 2], [1, 2, 3])
    @test_throws ErrorException linechart([1, 2], style=:pie)
    @test_throws ErrorException linechart([1, 2], marker=:blob)
    @test_throws ErrorException linechart([1, 2], yscale=:log2)
    @test_throws ErrorException linechart([1, 2], ylims=(3, 1))
    @test_throws ErrorException linechart([1, 2], ylims=(1, 1))
    @test_throws ErrorException linechart([1, 2], yerror=[1, 2, 3])
    @test_throws ErrorException linechart([1, 2], legend=["a", "b"])
    @test_throws ErrorException linechart([1, "a"], [1, 2])
    @test_throws ErrorException linechart([Date(2026), Date(2027)])
    @test_throws ErrorException linechart([1, 2], boundingbox=BoundingBox(O, O + (20, 20)))

    # the caller's settings are left alone
    sethue("red")
    setline(7)
    fontsize(23)
    linechart([1, 2], legend=["a"], title="t")
    @test getline() == 7
    @test get_fontsize() ≈ 23
    @test (Luxor.sethue().r, Luxor.sethue().g) == (1.0, 0.0)
    finish()
end

function test_linechart(fname)
    Drawing(1200, 1200, fname)
    origin()
    background("white")
    sethue("black")
    tiles = Tiler(1200, 1200, 4, 3, margin=8)
    bb(n) = BoundingBox(box(tiles, n)) * 0.98
    x = range(0, 2π, length=25)
    linechart([sin, cos], x, boundingbox=bb(1), legend=["sin", "cos"], legendposition=:bottomleft,
        title="lines", xlabel="angle", ylabel="value")
    linechart(3randn(60), randn(60), boundingbox=bb(2), style=:scatter, marker=:diamond,
        zerolines=true, frame=:box, title="scatter")
    linechart(Date(2026, 1, 1):Day(7):Date(2026, 12, 31), cumsum(randn(53)), boundingbox=bb(3),
        style=:area, smooth=true, title="dates, area")
    linechart(["Mon", "Tue", "Wed", "Thu", "Fri"], [[3, 5, 2, 8, 6], [1, 4, 6, 5, 9]], boundingbox=bb(4),
        style=[:both, :step], legend=["a", "b"], legendposition=:right, title="categories")
    y = exp10.(range(0, 4, length=8))
    linechart(y, boundingbox=bb(5), yscale=:log10, style=:both, yerror=0.5y, title="log, errors")
    linechart([1, 3, missing, 4, 2, 6, 5], boundingbox=bb(6), style=:both, pointlabels=true,
        hlines=4, vlines=2, background="ivory", title="gaps, labels")
    linechart([-3, 5, 2, -1, 4, 6, -2], boundingbox=bb(7), style=:stem, marker=:star, xflip=true,
        title="stem, flipped x")
    linechart([fill(i, 5) for i in 1:8], boundingbox=bb(8), style=:scatter, markersize=5,
        marker=[:circle, :square, :triangle, :invertedtriangle, :cross, :plus, :star,
            (p, r) -> ngon(p, 1.3r, 6, 0, action=:stroke)], title="markers")
    linechart([DateTime(2026, 1, 1, h) for h in 0:23], 1e8 * rand(24), boundingbox=bb(9),
        linestyle=[6, 2], frame=:none, title="hours, large numbers")
    linechart([(a * cos(a), a * sin(a)) for a in 0:0.5:12], boundingbox=bb(10), style=:both,
        smooth=true, grid=:y, title="smooth parametric")
    linechart(1:10, rand(10), boundingbox=bb(11), style=:both, linestyle=:dash, xerror=0.3,
        xlims=(2, 9), ylims=(0.2, 0.8), markersize=(k, i, x, y) -> 2 + 8y, title="clipped, bubbles")
    linechart(string.("category number ", 1:12), rand(12), boundingbox=bb(12), style=:both,
        xtickangle=-π / 4, yformat=v -> "$(round(Int, 100v))%", title="rotated, formatted",
        epilog=info -> circle(info.topoint(info.xticks[3], 0.5), 8, action=:stroke))
    @test finish() == true
    println("...finished linechart test, saved in $(fname)")
end

test_linechart("linechart-test.png")

using ColorSchemes
@testset "linechart and barchart with ColorSchemes" begin
    Drawing(600, 400, :rec)
    origin()
    sethue("black"); fontsize(10)
    @test length(linechart(rand(5, 3), color=ColorSchemes.viridis, legend=["a", "b", "c"]).positions) == 3
    @test length(linechart(rand(5, 3), color=ColorSchemes.Paired_8, style=:both, background=ColorSchemes.leonardo).positions) == 3
    @test length(linechart(rand(5), color=ColorSchemes.leonardo.colors).positions) == 1
    @test length(barchart(rand(5), color=ColorSchemes.viridis)) == 5
    @test length(barchart(["a", "b"], [1, 2], color=ColorSchemes.Set1_4)) == 2
    @test Luxor.sethue().r == 0.0  # drawing state intact
    # legend colors
    r = linechart(rand(5, 2), legend=["a", "b"], legendcolor="white", legendbackground="black")
    @test length(r.positions) == 2
    @test length(linechart(rand(5, 2), legend=["a", "b"], legendcolor=ColorSchemes.leonardo,
        legendbackground=ColorSchemes.viridis, legendposition=:right).positions) == 2
    @test Luxor.sethue().r == 0.0
    finish()
    preview()
end