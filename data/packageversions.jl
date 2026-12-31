# get current versions of packages from registry
# https://github.com/JuliaLang/Pkg.jl/issues/3926

import Pkg

function search(pkgname; min_version = v"0.0.0", max_version = nothing)
    registries = Pkg.Registry.reachable_registries()
    reg_index = findfirst(r -> r.name == "General", registries)
    reg_index === nothing && error("General registry is not installed")
    reg = registries[reg_index]

    matches = [entry for entry in values(reg.pkgs) if entry.name == pkgname]
    isempty(matches) && error("Package '$pkgname' not found in the General registry")
    pkg_entry = only(matches)
    isempty(matches) && error("Package '$pkgname' not found in the General registry")
    pkg_entry = only(matches)

    info = Pkg.Registry.registry_info(reg, pkg_entry)
    versions = filter(v -> !Pkg.Registry.isyanked(info, v), collect(keys(info.version_info)))

    upper = max_version === nothing ? maximum(versions; init = v"0.0.0") : max_version
    filter!(v -> min_version <= v <= upper, versions)
    sort!(versions; rev = true)

    version_list = first(versions, 3)
    println("Package $pkgname $(join(version_list, ", ")) ...")
    return nothing
end

for pk in [
        "Aqua",
        "Cairo",
        "ColorSchemes",
        "Colors",
        "DataStructures",
        "FFMPEG",
        "FileIO",
        "ImageIO",
        "LaTeXStrings",
        "MathTeXEngine",
        "PolygonAlgorithms",
        "PrecompileTools",
        "Rsvg",
        "Typstry",
    ]
    search(pk)
end
