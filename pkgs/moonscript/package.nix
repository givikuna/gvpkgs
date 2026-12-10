{ nixpkgs, system, ... }:
with nixpkgs;
with legacyPackages.${system};
with lua52Packages;
moonscript.overrideAttrs (prev: {
  meta = (if prev ? meta && builtins.isAttrs prev.meta then prev.meta else { }) // {
    stability = "stable";
  };
})
