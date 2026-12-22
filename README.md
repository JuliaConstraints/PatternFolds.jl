# PatternFolds

[![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://juliaconstraints.github.io/PatternFolds.jl/stable)
[![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://juliaconstraints.github.io/PatternFolds.jl/dev)
[![Build Status](https://github.com/JuliaConstraints/PatternFolds.jl/workflows/CI/badge.svg)](https://github.com/JuliaConstraints/PatternFolds.jl/actions)
[![codecov](https://codecov.io/gh/JuliaConstraints/PatternFolds.jl/branch/main/graph/badge.svg?token=XCWI9E6NK7)](https://codecov.io/gh/JuliaConstraints/PatternFolds.jl)
[![SciML Code Style](https://img.shields.io/static/v1?label=code%20style&message=SciML&color=9558b2&labelColor=389826)](https://github.com/SciML/SciMLStyle)
[![ColPrac: Contributor's Guide on Collaborative Practices for Community Packages](https://img.shields.io/badge/ColPrac-Contributor's%20Guide-blueviolet)](https://github.com/SciML/ColPrac)
[![Discord chat](https://img.shields.io/discord/762167454973296644.svg?logo=discord&colorB=7289DA&style=flat-square)](https://discord.gg/7KC28q98nP)

## Traverse repeated blocks

```julia
using PatternFolds

v = VectorFold([1, 3, 4], 7, 3)
@assert v[4] == 8
@assert sum(v) == 87
```

Iteration computes each value directly. Use `collect(v)` to materialize the
sequence, or `copyto!(destination, v)` to reuse an existing output vector.
See the [guide](docs/src/index.md) for pattern detection and storage ownership.
