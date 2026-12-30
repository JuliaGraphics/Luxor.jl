#!/usr/bin/env julia

using Luxor, Test, Random

Random.seed!(42)

@testset "barchart extras" begin
    Drawing(600, 400, :rec)
    origin()
    sethue("black"); fontsize(10)
    p = barchart([1, 2, 3])
    @test length(p) == 3
    bb = BoundingBox(Point(-100, -80), Point(100, 80))
    p1 = barchart([1, missing, NaN, 4], boundingbox=bb)
    @test length(p1) == 4
    @test bb.corner1 == Point(-100, -80)  # caller's box is untouched
    p2 = barchart(["a", "b", "c"], [3, 1, 2], color=["red", "green"], title="t", xlabel="x", ylabel="y", boundingbox=bb)
    @test length(p2) == 3
    @test get_fontsize() ≈ 10
    finish()
end

@testset "barchart negative values" begin
    Drawing(600, 400, :rec)
    origin()
    sethue("black"); fontsize(10)
    bb = BoundingBox(Point(-100, -80), Point(100, 80))
    p = barchart([2, -1, 3, -3], boundingbox=bb, labels=true)
    @test length(p) == 4
    @test all(q -> q.y == p[1].y, p)                 # all on the zero line
    @test -80 < p[1].y < 80                          # zero is inside the box
    highs = Point[]
    barchart([2, -1, 3, -3], boundingbox=bb, barfunction=(v, i, lo, hi, w, sv) -> push!(highs, hi))
    @test highs[1].y < p[1].y && highs[2].y > p[2].y # up for positive, down for negative
    @test (p[1].y - highs[3].y) / (highs[4].y - p[1].y) ≈ 1.0   # +3 and -3 are equal lengths
    # all positive: zero is at the bottom, and a bar twice as big is twice as tall
    hs = Float64[]
    barchart([1, 2], boundingbox=bb, barfunction=(v, i, lo, hi, w, sv) -> push!(hs, lo.y - hi.y))
    @test hs[2] ≈ 2hs[1]
    # all negative, all zero, a single value
    @test length(barchart([-3, -1, -2], boundingbox=bb)) == 3
    @test length(barchart([0, 0], boundingbox=bb)) == 2
    @test length(barchart([-5], boundingbox=bb, zeroline=false)) == 1
    finish()
end