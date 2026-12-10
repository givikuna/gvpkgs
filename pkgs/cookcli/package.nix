{
  lib,
  rustPlatform,
  fetchFromGitHub,
  buildNpmPackage,
  tailwindcss_4,
  esbuild,
  pkg-config,
  sqlite,
  writeText,
  runCommand,
  ...
}:
let
  pname = "cookcli";
  version = "0.42.0";

  src = fetchFromGitHub {
    owner = "cooklang";
    repo = "cookcli";
    rev = "v${version}";
    hash = "sha256-iY3CPzRPbIMzx/MmDr05ctCsbvmoFd1WitWb596KKTA=";
  };

  assets = buildNpmPackage {
    pname = "${pname}-assets";
    inherit version src;

    npmDepsHash = "sha256-vzhz+KeTtH+0x03+7jWUGRqTIiI6oLHMxdNodZRlS34=";

    nativeBuildInputs = [
      tailwindcss_4
      esbuild
    ];

    env = {
      PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD = "1";
    };

    buildPhase = ''
      runHook preBuild

      ${lib.getExe tailwindcss_4} \
        -i ./static/css/input.css \
        -o ./static/css/output.css \
        --minify

      ${lib.getExe esbuild} \
        static/js/src/editor.js \
        --bundle \
        --outfile=static/js/editor.bundle.js \
        --format=iife \
        --minify

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      install -Dm644 static/css/output.css "$out/static/css/output.css"
      install -Dm644 static/js/editor.bundle.js "$out/static/js/editor.bundle.js"

      runHook postInstall
    '';
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  inherit pname version src;

  cargoHash = "sha256-ZEFBZM1n4Glyl/0rvqzeCneYWBKNKe+V3hmNgtIkH/k=";

  nativeBuildInputs = [ pkg-config ];
  builtInputs = [ sqlite ];

  env = {
    SQLITE3_LIB_DIR = "${lib.getLib sqlite}/lib";
    SQLITE3_INCLUDE_DIR = "${lib.getDev sqlite}/include";
  };

  buildNoDefaultFeatures = true;
  buildFeatures = [
    "sync"
    "server"
    "import"
    "lsp"
  ];

  postPatch = ''
    cp --no-preserve=mode ${assets}/static/css/output.css static/css/output.css
    cp --no-preserve=mode ${assets}/static/js/editor.bundle.js static/js/editor.bundle.js
  '';

  passthru = {
    inherit assets;
    tests.smoke =
      let
        recipe = writeText "pancakes.cook" ''
          Mix @flour{200%g} and @milk{300%ml} in a #bowl{}.
          Cook for ~{5%minutes}.
        '';
      in
      runCommand "cookcli-smoke-test" { } ''
        ${lib.getExe finalAttrs.finalPackage} --version
        ${lib.getExe finalAttrs.finalPackage} recipe ${recipe} | grep -q "flour"
        touch "$out"
      '';
  };

  meta = {
    description = "Command-line interface for managing and working with Cooklang recipes";
    homepage = "https://cooklang.org";
    changelog = "https://github.com/cooklang/cookcli/releases/tag/v${version}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ givikuna ];
    mainProgram = "cook";
    platforms = lib.platforms.unix;
    stability = "testing";
  };
})
