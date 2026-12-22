@testset "Aqua.jl" begin
    import Aqua
    import PatternFolds

    Aqua.test_all(PatternFolds)
end
