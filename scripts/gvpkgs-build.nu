#!/usr/bin/env nu

def main [...args: string] {
    let wants_help = ($args | any { |a| $a in ["-h" "--help"] })

    if $wants_help or ($args | is-empty) {
        print "Usage: gvpkgs-build <package> [nix-build-args...]"
        print ""
        print "Build a package defined in ./pkgs using `nix build .#<package>`."
        print ""
        print "Options:"
        print "    -h, --help    Show this help message and exit"
        if $wants_help { return }
        error make { msg: "missing package name" }
    }

    let pkg = ($args | first)
    let extra = ($args | skip 1)
    let pkg_file = $"pkgs/($pkg)/package.nix"

    if not ($pkg_file | path exists) {
        print --stderr $"Error: package \"($pkg)\" not found at ($pkg_file)"
        exit 1
    }

    ^nix build $".#($pkg)" ...$extra
    let code = $env.LAST_EXIT_CODE
    if $code != 0 { exit $code }
}
