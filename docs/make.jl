using PatternFolds
using Documenter

DocMeta.setdocmeta!(PatternFolds, :DocTestSetup, :(using PatternFolds); recursive = true)

makedocs(;
    root = @__DIR__,
    remotes = nothing,
    modules = [PatternFolds],
    authors = "Jean-Francois Baffier",
    sitename = "PatternFolds.jl",
    format = Documenter.HTML(;
        repolink = nothing, edit_link = nothing,
        prettyurls = get(ENV, "CI", "false") == "true",
        canonical = "https://juliaconstraints.github.io/PatternFolds.jl",
        assets = String[]
    ),
    pages = [
        "Home" => "index.md"
    ]
)

deploydocs(;
    repo = "github.com/JuliaConstraints/PatternFolds.jl",
    devbranch = "main"
)
