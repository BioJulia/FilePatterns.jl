@testset "single-star globs" begin
    dir = fixture(["a/one.ext", "a/two.ext", "a/one.txt", "b/three.ext", "root.ext"])
    @test Base.get_extension(FilePatterns, :FilePatternsGlobExt) !== nothing
    @test filesearch(glob"a/*.ext", dir) == [
        (filename = "one.ext", directory = joinpath(dir, "a"), glob = "one"),
        (filename = "two.ext", directory = joinpath(dir, "a"), glob = "two"),
    ]
    @test filesearch(glob"a/one.*", dir) == [
        (filename = "one.ext", directory = joinpath(dir, "a"), glob = "ext"),
        (filename = "one.txt", directory = joinpath(dir, "a"), glob = "txt"),
    ]

    @testset "wildcard directory" begin
        dir = fixture(["one/sample.ext", "two/sample.ext", "one/other.ext"])
        @test filesearch(glob"*/sample.ext", dir) == [
            (filename = "sample.ext", directory = joinpath(dir, "one"), glob = "one"),
            (filename = "sample.ext", directory = joinpath(dir, "two"), glob = "two"),
        ]
    end

    @testset "empty result has a concrete eltype" begin
        result = filesearch(glob"*.ext", fixture(String[]))
        @test isempty(result)
        @test eltype(result) == @NamedTuple{filename::String, directory::String, glob::String}
    end

    @testset "directories are not matched" begin
        dir = fixture(["a/fake.ext/inner"])
        @test isempty(filesearch(glob"a/*.ext", dir))
    end

    @testset "relative dir and invalid dir" begin
        dir = fixture(["a/one.ext"])
        cd(dir) do
            @test only(filesearch(glob"*.ext", "a")).directory == "a"
        end
        @test_throws ArgumentError filesearch(glob"*.ext", joinpath(dir, "absent"))
    end
end

@testset "unsupported globs" begin
    dir = fixture(["a/one.ext"])
    for pattern in (
            glob"a/one.ext",
            glob"a/??.ext",
            glob"a/[ot]ne.ext",
            glob"a/\\a*",
            glob"a/*/*.ext",
            glob"a/**/one.ext",
        )
        @test_throws ArgumentError filesearch(pattern, dir)
    end
    @test_throws ArgumentError filesearch(Glob.GlobMatch(Any[Glob.FilenameMatch("*.ext", 0)]), dir)
end
