"""
    FilePatternsGlobExt

Adds `filesearch` support for Glob.jl patterns with literal path components and
exactly one `*` wildcard in one component. The text matched by `*` is returned
in the `glob` field. Matching and directory traversal are delegated to Glob.jl.
"""
module FilePatternsGlobExt

import FilePatterns
import Glob

const SUPPORT = "the Glob extension supports only non-empty literal path components and exactly one `*` wildcard in one component, as in glob\"a/*.ext\""

_unsupported() = throw(ArgumentError(SUPPORT))

function _wildcard(pattern::Glob.GlobMatch)
    indices = Int[]
    for (index, component) in enumerate(pattern.pattern)
        if component isa Glob.FilenameMatch
            push!(indices, index)
        elseif !(component isa AbstractString) || isempty(component) || component in (".", "..")
            _unsupported()
        end
    end
    length(indices) == 1 || _unsupported()

    component = pattern.pattern[only(indices)]
    component.options == (Glob.PERIOD | Glob.PATHNAME) || _unsupported()
    parts = split(component.pattern, '*'; keepempty = true)
    length(parts) == 2 || _unsupported()
    prefix, suffix = parts
    occursin(r"[?\\\[\]]", prefix * suffix) && _unsupported()
    return only(indices), String(prefix), String(suffix)
end

function FilePatterns.filesearch(pattern::Glob.GlobMatch, dir::AbstractString = ".")
    isdir(dir) || throw(ArgumentError("`dir` must be an existing directory, got $(repr(dir))"))
    index, prefix, suffix = _wildcard(pattern)
    T = NamedTuple{(:filename, :directory, :glob), NTuple{3, String}}
    matches = T[]
    for path in Glob.glob(pattern, dir; join = false)
        isfile(joinpath(dir, path)) || continue
        components = splitpath(path)
        length(components) == length(pattern.pattern) || _unsupported()
        component = components[index]
        startswith(component, prefix) && endswith(component, suffix) ||
            error("Glob.jl returned a path that does not match its literal prefix and suffix")
        glob = String(chopsuffix(chopprefix(component, prefix), suffix))
        parent = dirname(path)
        directory = isempty(parent) ? String(dir) : joinpath(dir, parent)
        push!(matches, T((String(basename(path)), String(directory), glob)))
    end
    return sort!(matches; by = m -> (m.directory, m.filename))
end

end
