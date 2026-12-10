{
  lib,
  stdenv,
  fetchFromGitHub,
  runCommand,
  writeText,
  nixpkgs-20-03,
  system,
  ...
}:
let
  supportedSystems = [
    "x86_64-linux"
    "aarch64-linux"
    "x86_64-darwin"
  ];
  isSupported = builtins.elem system supportedSystems;

  legacyPkgs = import nixpkgs-20-03 { inherit system; };
  hpkgs = legacyPkgs.haskellPackages;

  ghcEnv = hpkgs.ghcWithPackages (
    ps: with ps; [
      ieee754
      text
      array
      filepath
      time
      directory
      deepseq
      template-haskell
      containers
      mtl
      bytestring
      parsec
    ]
  );

  cedilleStdenv = if isSupported then legacyPkgs.stdenv else stdenv;

  cedille = cedilleStdenv.mkDerivation {
    pname = "cedille";
    version = "1.1.2";

    src = fetchFromGitHub {
      owner = "cedille";
      repo = "cedille";
      rev = "v1.1.2";
      fetchSubmodules = true;
      hash = "sha256-6e2PrfMuJQu6Ud7Ke2s0M2DsdzdYcpMWg06MphMu5Mg=";
    };

    nativeBuildInputs = lib.optionals isSupported [
      ghcEnv

      hpkgs.Agda
      hpkgs.alex
      hpkgs.happy

      legacyPkgs.texinfo
      legacyPkgs.makeWrapper
    ];

    buildInputs = lib.optionals isSupported [
      legacyPkgs.zlib
      legacyPkgs.ncurses
    ];

    postPatch = ''
      patchShebangs .
      substituteInPlace Makefile \
        --replace "SHELL:=/bin/bash" "SHELL:=${cedilleStdenv.shell}"
    '';

    preBuild = ''
      export HOME="$TMPDIR"
    '';

    buildPhase = ''
      runHook preBuild

      ${
        if cedilleStdenv.isDarwin then
          ''
            make SHELL="${cedilleStdenv.shell}" core/cedille-core-mac cedille-mac
          ''
        else
          ''
            make SHELL="${cedilleStdenv.shell}" all
          ''
      }

      runHook postBuild
    '';

    doCheck = !cedilleStdenv.isDarwin;

    checkPhase = ''
      runHook preCheck

      export HOME="$TMPDIR"
      if [ -f language-overview/all.ced ]; then
        ./cedille language-overview/all.ced
      elif [ -f lib/everything.ced ]; then
        ./cedille lib/everything.ced
      fi

      runHook postCheck
    '';

    installPhase = ''
      runHook preInstall

      cedilleBin=""
      for candidate in cedille-mac bin/cedille cedille; do
        if [ -f "$candidate" ]; then
          cedilleBin="$candidate"
          break
        fi
      done
      install -Dm755 "$cedilleBin" "$out/bin/cedille"

      for candidate in core/cedille-core-mac core/cedille-core; do
        if [ -f "$candidate" ]; then
          install -Dm755 "$candidate" "$out/bin/cedille-core"
          break
        fi
      done

      ${lib.optionalString cedilleStdenv.isLinux ''
        wrapProgram "$out/bin/cedille" \
          --set LOCALE_ARCHIVE "${legacyPkgs.glibcLocales}/lib/locale/locale-archive"
        if [ -f "$out/bin/cedille-core" ]; then
          wrapProgram "$out/bin/cedille-core" \
            --set LOCALE_ARCHIVE "${legacyPkgs.glibcLocales}/lib/locale/locale-archive"
        fi
      ''}

      mkdir -p "$out/share/emacs/site-lisp/cedille-mode"
      cp -r cedille-mode se-mode "$out/share/emacs/site-lisp/cedille-mode/"
      install -Dm644 cedille-mode.el "$out/share/emacs/site-lisp/cedille-mode.el"

      if [ -f docs/info/cedille-info-main.info ]; then
        install -Dm644 docs/info/cedille-info-main.info \
          "$out/share/emacs/site-lisp/cedille-mode/cedille-info-main.info"
        install -Dm644 docs/info/cedille-info-main.info \
          "$out/share/info/cedille-info-main.info"
      fi

      sed -i \
        -e "s|^   \"bin/cedille\"\$|   \"$out/bin/cedille\"|" \
        -e "s|^   \"cedille\"\$|   \"$out/bin/cedille\"|" \
        -e "s|^   \"cedille-core\"\$|   \"$out/bin/cedille-core\"|" \
        "$out/share/emacs/site-lisp/cedille-mode.el"

      substituteInPlace "$out/share/emacs/site-lisp/cedille-mode.el" \
        --replace '"/usr/share/emacs/site-lisp/cedille-mode"' "\"$out/share/emacs/site-lisp/cedille-mode\"" \
        --replace '"/usr/local/share/emacs/site-lisp/cedille"' "\"$out/share/emacs/site-lisp/cedille-mode\""

      mkdir -p "$out/share/cedille"
      for dir in lib new-lib language-overview; do
        if [ -d "$dir" ]; then
          cp -r "$dir" "$out/share/cedille/"
        fi
      done

      runHook postInstall
    '';

    passthru.tests.smoke =
      let
        sample = writeText "smoke.ced" ''
          module smoke.

          id : ∀ X : ★. X ➔ X = Λ X. λ x. x.
        '';
      in
      runCommand "cedille-smoke-test"
        {
          LANG = "en_US.UTF-8";
          LC_ALL = "en_US.UTF-8";
          LOCALE_ARCHIVE = lib.optionalString cedilleStdenv.isLinux "${legacyPkgs.glibcLocales}/lib/locale/locale-archive";
        }
        ''
          export HOME="$TMPDIR"
          mkdir -p "$TMPDIR/work" "$TMPDIR/elab"
          cp ${sample} "$TMPDIR/work/smoke.ced"
          ${cedille}/bin/cedille --elab "$TMPDIR/elab" "$TMPDIR/work/smoke.ced"
          ${cedille}/bin/cedille-core "$TMPDIR/elab/smoke.cdle"
          touch "$out"
        '';

    LANG = "en_US.UTF-8";
    LC_ALL = "en_US.UTF-8";
    LOCALE_ARCHIVE = lib.optionalString cedilleStdenv.isLinux "${legacyPkgs.glibcLocales}/lib/locale/locale-archive";

    meta = {
      description = "Dependently typed programming language based on the Calculus of Dependent Lambda Eliminations";
      homepage = "https://cedille.github.io/";
      license = lib.licenses.mit;
      maintainers = with lib.maintainers; [ givikuna ];
      mainProgram = "cedille";
      platforms = supportedSystems;
      stability = "testing";
    };
  };
in
cedille
