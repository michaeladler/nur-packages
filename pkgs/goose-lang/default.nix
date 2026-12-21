{
  stdenv,
  lib,
  fetchurl,
  cmake,
}:

let
  version = "2026.6";
in
stdenv.mkDerivation {
  pname = "goose-lang";
  inherit version;

  src = fetchurl {
    url = "https://github.com/aardappel/goose/archive/refs/tags/v${version}.tar.gz";
    hash = "sha256-MQuZry+Aw+yHQXyOMUHdiXNUkqVnMDZqDe4RnSkQ8Ok=";
  };

  nativeBuildInputs = [ cmake ];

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
