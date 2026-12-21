```@meta
CurrentModule = PatternFolds
```

# PatternFolds.jl

A folded vector stores one pattern, a gap between consecutive copies and a
count of copies. It exposes the resulting sequence as an abstract vector.
Use it when many blocks differ by the same additive offset.

## Traverse a pattern

```@example traversal
using PatternFolds

v = VectorFold([1, 3, 4], 7, 3)
@assert length(v) == 9
@assert v[4] == 8
@assert sum(v) == 87
collect(v)
```

Each traversal tracks its own position. Scalar indexing, forward iteration
and reverse iteration can be interleaved without moving the mutable fold.

```@example traversal
@assert [x for x in Iterators.reverse(v)] == reverse(collect(v))
@assert all(x == v[i] for (i, x) in enumerate(v))
first(Iterators.reverse(v))
```

## Detect repeated blocks

```@example detection
using PatternFolds

data = [1, 3, 4, 8, 10, 11, 15, 17, 18]
@assert check_pattern(data, 3, 7, 3)
@assert check_pattern(view(data, 1:3), view(data, 4:6), 7)
f = fold(data; kind = :immutable)
@assert unfold(f) == data
(pattern(f), gap(f), folds(f))
```

Pattern checks compare exact differences. Floating-point rounding can
therefore affect detection. For the four-argument check, supply a positive
block length, the gap and the number of blocks represented in the input.

## Performance and storage

For ordinary integer vectors, traversal and comparison only need scalar
iteration state. They can run without temporary arrays after compilation.
Constructing a fold from data stores the selected pattern. Both `collect`
and `unfold` return materialized vectors. To copy values into reusable
storage, supply the destination explicitly.

```@example traversal
destination = Vector{Int}(undef, length(v))
copyto!(destination, v)
@assert destination == collect(v)
destination
```

The constructors retain their input pattern. Treat it as shared storage.
Both iteration and `unfold` leave the source vector unchanged. The output
of `unfold` owns its storage. Changing the original pattern still changes
the folded vector, including an `IVectorFold`. Avoid writes during traversal.

```@example traversal
source = [1, 3]
f = VectorFold(source, 5, 3)
out = unfold(f; from = 2, to = 3)
@assert out == [6, 8, 11, 13]
out[1] = -1
@assert source == [1, 3]
collect(f)
```

## Sample folded collections

For a set of folded vectors, each position has equal probability. Repeated
values therefore receive proportionally more weight. For a set of interval
folds, the weight is the span times the number of copies. An all-point set
uses the number of nonempty point occurrences. Overlaps count multiple times.
Empty inputs raise an error. Interval sets require finite total span.

```@example sampling
using PatternFolds, Random
using Intervals: Interval, Open, Closed
rng = Xoshiro(42)
pool = Set([VectorFold([1], 0, 1), VectorFold([2], 0, 3)])
@assert rand(rng, pool) in (1, 2)
i = Interval{Open, Closed}(0.0, 1.0)
f = IntervalsFold(i, 2.0, 3)
@assert rand(rng, f) in f
ndims(f)
```

Earlier releases added `rand` and `ndims` methods directly to the external
`Interval` type. For a single floating-point interval, wrap it once as
`IntervalsFold(i, 0.0, 1)` and use the fold as the argument instead.

## Reference

```@index
```

```@autodocs
Modules = [PatternFolds]
```
