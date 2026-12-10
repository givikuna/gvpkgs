{ fenix, system, ... }:
with fenix;
with packages.${system};
with latest;
rust-analyzer.overrideAttrs (prev: {
  meta = (if prev ? meta && builtins.isAttrs prev.meta then prev.meta else { }) // {
    stability = "stable";
  };
})
