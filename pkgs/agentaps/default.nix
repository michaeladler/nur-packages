{
  lib,
  craneLib,
  fetchFromGitHub,
  unstableGitUpdater,
  pkg-config,
  gtk4,
  qt6,
  alsa-lib,
  fontconfig,
  freetype,
  libxcb,
  libxkbcommon,
  wayland,
  vulkan-loader,
  makeWrapper,
}:

(craneLib.buildPackage rec {

  src = fetchFromGitHub {
    owner = "cachix";
    repo = "agentaps";
    rev = "51b77c5cc33f3beeff8d54f2127e714fe0b7bad0";
    sha256 = "sha256-50BQ+HQ46hQlLN6aDivHXPkz1/uFwEectxnpinF12y4=";
  };

  # glib-sys probes glib-2.0 and native-theme-qt probes Qt6Widgets, so the
  # deps-only build needs the same libraries as the final build.
  guiDeps = [
    gtk4
    qt6.qtbase
    alsa-lib
    fontconfig
    freetype
    libxcb
    libxkbcommon
    wayland
    vulkan-loader
  ];

  cargoArtifacts = craneLib.buildDepsOnly {
    inherit src;

    nativeBuildInputs = [
      pkg-config
    ];

    buildInputs = guiDeps;

    # deps-only build only needs qtbase for its .pc files, not its wrapping
    dontWrapQtApps = true;

    strictDeps = true;
  };

  nativeBuildInputs = [
    pkg-config
    qt6.wrapQtAppsHook
    makeWrapper
  ];

  buildInputs = guiDeps;

  doCheck = false;

  postInstall = ''
    install -Dm444 ${./agentaps.desktop} $out/share/applications/agentaps.desktop
    install -Dm444 ${src}/assets/packaging/icon.png \
      $out/share/icons/hicolor/512x512/apps/agentaps.png
  '';

  postFixup =
    let
      runtimeDependencies = guiDeps;
    in
    ''
      wrapProgramShell $out/bin/agentaps \
        --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeDependencies}"
    '';

  passthru.updateScript = unstableGitUpdater {
    url = "https://github.com/cachix/agentaps.git";
    tagPrefix = "v";
  };

  # cachix needs cargoArtifacts pushed separately: buildDepsOnly output is a
  # build-time input, so it is not part of the package's runtime closure.
  passthru.cargoArtifacts = cargoArtifacts;

  meta = {
    description = "A universal GUI for coding harnesses";
    homepage = "https://github.com/cachix/agentaps";
    license = lib.licenses.asl20;
  };
}).overrideAttrs (_: {
  # Expose Cargo version here so update-source-version can bump it.
  version = "0.8.0-unstable-2026-12-03";
  __intentionallyOverridingVersion = true;
})
