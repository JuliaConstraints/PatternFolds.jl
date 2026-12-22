"""
    VectorFold{T,V <: AbstractVector{T}}
A folded vector with a mutable position. Scalar indexing and iteration read
the pattern directly without changing its position.
"""
mutable struct VectorFold{T, V <: AbstractVector{T}} <: AbstractVectorFold{T}
    pattern::V
    gap::T
    folds::Int
    current::Int
end

VectorFold(p, g, f; c = 1) = VectorFold(p, g, f, c)

pattern_length(mvf::VectorFold) = length(mvf.pattern)

function pattern(mvf::VectorFold)
    distortion = gap(mvf) * (mvf.current - 1)
    return mvf.pattern .- distortion
end

@inline pattern(mvf::VectorFold, index) = mvf.pattern[index] - gap(mvf) * (mvf.current - 1)

"""
    set_fold!(mvf::VectorFold, new_fold = mvf.current + 1)
Set the *unfolded* pattern to `new_fold`. By default move the next *fold* after `current`.
"""
function set_fold!(mvf, new_fold = mvf.current + 1)
    if new_fold != mvf.current && 0 < new_fold ≤ mvf.folds
        distortion = gap(mvf) * (new_fold - mvf.current)
        mvf.pattern .+= distortion
        mvf.current = new_fold
    end
end

# The iteration state belongs to the traversal, so nested loops are independent.
@inline function Base.iterate(iter::VectorFold, state::Int = 0)
    state >= length(iter) && return nothing
    return iter[state + 1], state + 1
end

@inline function Base.iterate(
        rev::Base.Iterators.Reverse{<:VectorFold}, state::Int = length(rev.itr))
    state < 1 && return nothing
    return rev.itr[state], state - 1
end

# Specific dispatch for MVectorFold
function Base.rand(mvf::VectorFold)
    return Base.rand(mvf.pattern) +
           Base.rand((1 - mvf.current):(folds(mvf) - mvf.current)) * gap(mvf)
end

Base.rand(mvf::VectorFold, n::Int) = map(_ -> rand(mvf), 1:n)

# Specific dispatch for MVectorFold
function unfold(mvf::VectorFold; from = 1, to = folds(mvf))
    pl = pattern_length(mvf)
    ul = (to - from + 1) * pl
    v = similar(mvf.pattern, ul)
    offset = (from - 1) * pl
    for i in eachindex(v)
        v[i] = mvf[offset + i]
    end
    return v
end

make_vector_fold(pattern, gap, fold, ::Val{:mutable}) = VectorFold(pattern, gap, fold)

@testitem "VectorFold" tags=[:vectors] begin
    vf_dict = Dict([
        make_vector_fold([1, 2], 10, 5, :immutable) => Dict(
            :pattern => [1, 2],
            :gap => 10,
            :folds => 5,
            :length => 10,
            :unfold => [1, 2, 11, 12, 21, 22, 31, 32, 41, 42],
            :reverse => reverse([1, 2, 11, 12, 21, 22, 31, 32, 41, 42])
        ),
        make_vector_fold([1, 2], 10, 5, :mutable) => Dict(
            :pattern => [1, 2],
            :gap => 10,
            :folds => 5,
            :length => 10,
            :unfold => [1, 2, 11, 12, 21, 22, 31, 32, 41, 42],
            :reverse => reverse([1, 2, 11, 12, 21, 22, 31, 32, 41, 42])
        )
    ])

    for (vf, results) in vf_dict
        @test pattern(vf) == results[:pattern]
        @test gap(vf) == results[:gap]
        @test folds(vf) == results[:folds]
        @test length(vf) == results[:length]
        @test unfold(vf) == results[:unfold]
        @test ndims(vf) == 1
        @test mapreduce(x -> x ∈ vf, *, rand(vf, 10))
        @test collect(vf) == [i for i in vf] == unfold(vf)
        @test collect(Iterators.reverse(vf)) == results[:reverse]
        @test reverse(collect(vf)) == results[:reverse]
    end
    @test isempty(make_vector_fold(Vector(), 1, 1, :immutable))
    @test isempty(make_vector_fold(Vector(), 1, 1))

    v1 = make_vector_fold([42, 3, 45, 6], 13, 4)
    w1 = unfold(v1)
    v11 = fold(w1)

    @test unfold(v11) == w1

    v2 = make_vector_fold([34, 34, 43, 43], 10, 3)
    w2 = unfold(v2)
    v22 = fold(w2)

    @test unfold(v22) == w2

    v3 = make_vector_fold([42, 3, 45, 6], 13, 4, :immutable)
    w3 = unfold(v3)
    v33 = fold(w3)

    @test unfold(v33) == w3
    collect(Iterators.reverse(v33))
end

@testitem "Fold traversal and pattern checks" tags=[:vectors] begin
    function indexed(f)
        total = 0
        for i in eachindex(f)
            total += f[i]
        end
        return total
    end
    function scan(f)
        total = 0
        for x in f
            total += x
        end
        return total
    end
    check(v) = check_pattern(v, 3, 7, 1024)
    for F in (VectorFold, IVectorFold)
        for p in (Int[], [1], [1, 3], [1, 3, 4], [1, 3, 4, 8]), g in (-2, 0, 7)
            f = F(copy(p), g, 4)
            expected = [x + g * i for i in 0:3 for x in p]
            @test collect(f) == expected
            @test collect(Iterators.reverse(f)) == reverse(expected)
            @test [f[i] for i in eachindex(f)] == expected
            @test_throws BoundsError f[0]
            @test_throws BoundsError f[length(f) + 1]
            @test [(x, y) for x in f for y in f] ==
                  [(x, y) for x in expected for y in expected]
            @test pattern(f) == p
        end
        f = F([1, 3, 4], 7, 1024)
        values = unfold(f)
        @test @inferred(indexed(f)) == sum(values)
        @test @inferred(scan(f)) == sum(values)
        @test @inferred(check(values))
        @test (@allocated indexed(f)) == 0
        @test (@allocated scan(f)) == 0
        @test (@allocated check(values)) == 0
        values[end] -= 1
        @test !check(values)
    end
    @test check_pattern([1, 2], [4, 5], 3)
    @test !check_pattern([1, 2], [4, 4], 3)
    @test_throws DimensionMismatch check_pattern([1], [4, 5], 3)
end

@testitem "Unfold ownership and set sampling" tags=[:vectors] begin
    using Random: Xoshiro
    for F in (VectorFold, IVectorFold)
        storage = [1, 3, 5]
        f = F(view(storage, 1:2), 5, 3)
        dest = unfold(f; from = 2, to = 3)
        @test dest == [6, 8, 11, 13]
        dest[1] = -1
        @test storage == [1, 3, 5]
        @test unfold(f) == collect(f) == [1, 3, 6, 8, 11, 13]
        @test storage == [1, 3, 5]
    end
    rng = Xoshiro(36)
    pool = Set([VectorFold([1], 0, 1), VectorFold([2], 0, 3)])
    @test_throws ArgumentError rand(rng, empty(pool))
    @test_throws ArgumentError rand(rng, Set([VectorFold(Int[], 1, 1)]))
    draws = [rand(rng, pool) for _ in 1:4000]
    @test all(x -> x in (1, 2), draws)
    @test 2800 < count(==(2), draws) < 3200
    sample(r, s) = sum(_ -> rand(r, s), 1:1000)
    @test @inferred(sample(rng, pool)) > 0
    @test (@allocated sample(rng, pool)) == 0
end
