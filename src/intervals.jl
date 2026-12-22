# TODO - Optimise the type of Intervals.Bound (currently abstract super type)
mutable struct IntervalsFold{T <: AbstractFloat, L <: Intervals.Bound, R <: Intervals.Bound}
    pattern::Interval{T, L, R}
    gap::T
    folds::Int
    current::Int
end

IntervalsFold(p, g, f, c = 1) = IntervalsFold(p, g, f, c)

Base.lastindex(isf::IntervalsFold) = folds(isf)

Base.getindex(isf::IntervalsFold, key...) = map(k -> get_fold!(isf, k), key)

function pattern(isf::IntervalsFold)
    distortion = gap(isf) * (isf.current - 1)
    return isf.pattern + (-distortion)
end

function unfold(isf::IntervalsFold{T, L, R}) where {T, L, R}
    reset_pattern!(isf)
    x = first(pattern(isf))
    y = last(pattern(isf))
    g = gap(isf)
    f = folds(isf)
    return [Interval{T, L, R}(x + g * i, y + g * i) for i in 0:(f - 1)]
end

function set_fold!(isf::IntervalsFold, new_fold = isf.current + 1)
    if new_fold != isf.current && 0 < new_fold ≤ isf.folds
        distortion = gap(isf) * (new_fold - isf.current)
        isf.pattern += distortion
        isf.current = new_fold
    end
end

function get_fold!(isf::IntervalsFold, f)
    set_fold!(isf, f)
    return isf.pattern
end

function Base.iterate(iter::IntervalsFold)
    reset_pattern!(iter)
    return pattern(iter), 1
end

# "Induction" iterate method
function Base.iterate(iter::IntervalsFold, state::Int)
    state ≥ folds(iter) && return nothing
    set_fold!(iter)
    return iter.pattern, state + 1
end

# Reverse iterate method
function Base.iterate(
        r_iter::Base.Iterators.Reverse{<:IntervalsFold}, state::Int = length(r_iter.itr)
)
    state < 1 && return nothing
    iter = r_iter.itr
    next_state = state - 1
    set_fold!(iter, state)
    return iter.pattern, next_state
end

function Base.in(val, isf::IntervalsFold)
    reset_pattern!(isf)
    return any(i -> val ∈ i, isf)
end

Base.size(isf::IntervalsFold) = span(isf.pattern) * folds(isf)

Base.length(isf::IntervalsFold) = folds(isf)

Base.eltype(::Type{<:IntervalsFold{T, L, R}}) where {T, L, R} = Interval{T, L, R}

is_point(i::Interval) = first(i) == last(i) !== nothing

value(isf::IntervalsFold) = pattern(isf) |> first

is_points(isf) = is_point(pattern(isf))

pattern_length(isf::IntervalsFold) = span(pattern(isf))

@testitem "IntervalsFold" tags=[:intervals] default_imports=false begin
    using Intervals
    using Test
    using PatternFolds

    i01 = Interval{Open, Closed}(0.0, 1.0)
    i23 = Interval{Open, Closed}(2.0, 3.0)
    i45 = Interval{Open, Closed}(4.0, 5.0)
    i67 = Interval{Open, Closed}(6.0, 7.0)
    i89 = Interval{Open, Closed}(8.0, 9.0)
    isf_dict = Dict([
        IntervalsFold(i01, 2.0, 5) => Dict(
        :pattern => i01,
        :gap => 2.0,
        :folds => 5,
        :length => 5,
        :size => 5.0,
        :unfold => [i01, i23, i45, i67, i89],
        :reverse => reverse([i01, i23, i45, i67, i89])
    )
    ])

    for (isf, results) in isf_dict
        @test pattern(isf) == results[:pattern]
        @test gap(isf) == results[:gap]
        @test folds(isf) == results[:folds]
        @test length(isf) == results[:length]
        @test size(isf) == results[:size]
        @test unfold(isf) == results[:unfold]
        @test ndims(isf) == 1
        for i in 1:1000
            @test rand(isf) ∈ isf
        end
        @test collect(isf) == [i for i in isf] == unfold(isf)
        @test collect(Iterators.reverse(isf)) == reverse(collect(isf)) == results[:reverse]
    end
    @test isempty(IntervalsFold(Interval{Open, Closed}(1.0, 1.0), 1.0, 1))
end

# Keep the sampling rule local to PatternFolds. Moving open endpoints inward
# avoids rejection loops for empty intervals or adjacent floating-point values.
function _sample_interval(rng::AbstractRNG, i::Interval{T, L, R}) where {T, L, R}
    lo, hi = first(i), last(i)
    lo = L === Open ? nextfloat(lo) : lo
    hi = R === Open ? prevfloat(hi) : hi
    lo <= hi || throw(ArgumentError("interval contains no representable value"))
    lo == hi && return lo
    if !isfinite(lo) || !isfinite(hi)
        limit = maxintfloat(T, Int)
        lo, hi = max(-limit, lo), min(limit, hi)
        lo <= hi || throw(ArgumentError("interval lies outside the sampling range"))
    end
    u = rand(rng, T)
    return clamp((one(T) - u) * lo + u * hi, lo, hi)
end

Base.rand(f::IntervalsFold) = rand(default_rng(), f)

function Base.rand(rng::AbstractRNG, f::IntervalsFold)
    folds(f) > 0 || throw(ArgumentError("cannot sample an empty fold"))
    index = rand(rng, 1:folds(f))
    return _sample_interval(rng, pattern(f) + (index - 1) * gap(f))
end

"""
    rand([rng], v::Set{<:IntervalsFold})

Choose a fold with probability proportional to its total span and sample
one of its intervals uniformly. If every interval is a point, weight by
the number of nonempty point occurrences. Overlaps count multiple times.
"""
Base.rand(v::Set{<:IntervalsFold}) = rand(default_rng(), v)

function Base.rand(rng::AbstractRNG, v::Set{<:IntervalsFold})
    isempty(v) && throw(ArgumentError("cannot sample an empty set"))
    total = sum(size, v)
    isfinite(total) || throw(ArgumentError("sampling requires a finite total span"))
    points = iszero(total)
    weight(f) = points ? (isempty(f) ? 0 : folds(f)) : size(f)
    mass = points ? sum(weight, v) : total
    mass > 0 || throw(ArgumentError("cannot sample empty intervals"))
    target = rand(rng) * mass
    last_positive = nothing
    for f in v
        w = weight(f)
        w > 0 || continue
        target < w && return rand(rng, f)
        target -= w
        last_positive = f
    end
    # Floating-point subtraction can leave a tiny nonnegative remainder.
    return rand(rng, last_positive)
end

@testitem "Sampling sets of folded intervals" tags=[:intervals] begin
    using Random: Xoshiro
    using Intervals: Interval, Open, Closed
    rng = Xoshiro(91)
    a = IntervalsFold(Interval{Open, Closed}(0.0, 1.0), 2.0, 2)
    b = IntervalsFold(Interval{Open, Closed}(10.0, 16.0), 8.0, 1)
    pool = Set([a, b])
    draws = [rand(rng, pool) for _ in 1:4000]
    @test all(x -> x in a || x in b, draws)
    @test 2800 < count(>=(10), draws) < 3200
    @test_throws ArgumentError rand(rng, empty(pool))
    empty_fold = IntervalsFold(Interval{Open, Closed}(1.0, 1.0), 1.0, 1)
    @test_throws ArgumentError rand(rng, empty_fold)
    @test_throws ArgumentError rand(rng, Set([empty_fold]))
    point = IntervalsFold(Interval{Closed, Closed}(3.0, 3.0), 2.0, 2)
    @test all(_ -> rand(rng, Set([point])) in (3.0, 5.0), 1:100)
    adjacent = IntervalsFold(Interval{Open, Open}(1.0, nextfloat(1.0)), 1.0, 1)
    @test_throws ArgumentError rand(rng, adjacent)
    sample(r, s) = sum(_ -> rand(r, s), 1:1000)
    @test @inferred(sample(rng, pool)) > 0
    @test (@allocated sample(rng, pool)) == 0
end
