module VectorCases

using PatternFolds

function prepare()
    pattern = [1, 3, 4]
    data = [x + 7 * i for i in 0:1023 for x in pattern]
    return (; data, mutable_fold = VectorFold(copy(pattern), 7, 1024),
        immutable_fold = IVectorFold(copy(pattern), 7, 1024))
end

function scan(f)
    total = 0
    for value in f
        total += value
    end
    return total
end

function indexed(f)
    total = 0
    for i in eachindex(f)
        total += f[i]
    end
    return total
end

scan_mutable(ctx) = scan(ctx.mutable_fold)
scan_immutable(ctx) = scan(ctx.immutable_fold)
index_mutable(ctx) = indexed(ctx.mutable_fold)
index_immutable(ctx) = indexed(ctx.immutable_fold)
check_blocks(ctx) = check_pattern(ctx.data, 3, 7, 1024)
detect(ctx) = fold(ctx.data)

function make_case(params)
    operation = getproperty(@__MODULE__, Symbol(params["operation"]))
    function verify(ctx, result)
        operation === check_blocks && return result === true
        operation === detect && return collect(result) == ctx.data
        return result == sum(ctx.data) && collect(ctx.mutable_fold) == ctx.data &&
               collect(ctx.immutable_fold) == ctx.data
    end
    return (; prepare, operation, verify)
end

end
