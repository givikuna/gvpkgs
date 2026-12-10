{ nixpkgs, system, ... }:
with nixpkgs;
with legacyPackages.${system};
with haskellPackages;
egison.overrideAttrs (prev: {
  meta = (if prev ? meta && builtins.isAttrs prev.meta then prev.meta else { }) // {
    stability = "stable";
  };
})
