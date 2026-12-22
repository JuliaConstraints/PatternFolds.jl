module SamplingCases

using PatternFolds
using Intervals: Interval, Open, Closed
using Random: Xoshiro

function prepare()
    a = IntervalsFold(Interval{Open, Closed}(0.0, 1.0), 2.0, 128)
    b = IntervalsFold(Interval{Open, Closed}(2.0, 4.0), 5.0, 128)
    vectors = Set([VectorFold([1, 3, 4], 7, 128), VectorFold([2, 4, 5], 9, 128)])
    return (; rng = Xoshiro(42), intervals = Set([a, b]), vectors, interval = a,
        floats = zeros(1000), integers = zeros(Int, 1000))
end

function sample!(dest, rng, pool)
    for i in eachindex(dest)
        dest[i] = rand(rng, pool)
    end
    return dest
end

vectors(ctx) = sample!(ctx.integers, ctx.rng, ctx.vectors)
intervals(ctx) = sample!(ctx.floats, ctx.rng, ctx.intervals)
scan(ctx) = sum(first, ctx.interval)

function make_case(params)
    operation = getproperty(@__MODULE__, Symbol(params["operation"]))
    function verify(ctx, result)
        operation === scan && return result == 127 * 128
        pool = operation === vectors ? ctx.vectors : ctx.intervals
        allowed = Set(Iterators.flatten(pool))
        operation === vectors && return all(in(allowed), result)
        return all(x -> any(i -> x in i, allowed), result)
    end
    return (; prepare, operation, verify)
end

end
