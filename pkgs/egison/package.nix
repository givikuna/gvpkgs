{ nixpkgs, system, ... }:
with nixpkgs;
with legacyPackages.${system};
with haskellPackages;
egison
