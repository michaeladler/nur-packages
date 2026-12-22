{
  stdenv,
  lib,
  fetchFromGitHub,
  cmake,
  nix-update-script,
}:

let
  version = "2026.6";
in
stdenv.mkDerivation {
  pname = "goose-lang";
  inherit version;

  src = fetchFromGitHub {
    owner = "aardappel";
    repo = "goose";
    # Keep literal so nix-update can replace it with a commit SHA for branch updates.
    rev = "v2026.6";
    hash = "sha256-JytfaaEp1sqwfHjEVfabJk/REJZZMu+aOZHPq9RP+7Y=";
  };

  nativeBuildInputs = [ cmake ];

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--flake" "--version=stable" ];
  };

  cmakeFlags = [
    "-DCMAKE_BUILD_TYPE=Release"
    "-DGOOSE_BUILTIN_LIBS="
    "-DGOOSE_VERSION=v${version}"
    "-DGOOSE_TCC_LIB_PATH=${placeholder "out"}/lib/goose-lang/tcclib"
    "-DGOOSE_STDLIB_PATH=${placeholder "out"}/lib/goose-lang/stdlib"
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 goose "$out/lib/goose-lang/goose"
    cp -r tcclib "$out/lib/goose-lang/tcclib"
    cp -r ../stdlib "$out/lib/goose-lang/stdlib"
    install -d "$out/bin"
    ln -s "$out/lib/goose-lang/goose" "$out/bin/goose"
    install -Dm644 ../LICENSE "$out/share/licenses/goose-lang/LICENSE"

    runHook postInstall
  '';

  meta = with lib; {
    description = "Memory-safe systems language with no heap allocator, GC, or lifetime annotations";
    homepage = "https://github.com/aardappel/goose";
    license = licenses.asl20;
    mainProgram = "goose";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
