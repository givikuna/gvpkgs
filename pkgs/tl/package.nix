{ nixpkgs, system, ... }:
with nixpkgs;
with legacyPackages.${system};
with lua54Packages;
tl.overrideAttrs (prev: {
  meta = (if prev ? meta && builtins.isAttrs prev.meta then prev.meta else { }) // {
    stability = "stable";
  };
})
