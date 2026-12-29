{
  lib,
  buildBloodApplication,
  fetchFromGitHub,
  unstableGitUpdater,
  makeWrapper,
  pkg-config,
  wayland-scanner,
  wayland-protocols,
  wgpu-native,
  cairo,
  libpng,
  harfbuzz,
  fontconfig,
  freetype,
  wayland,
  libxkbcommon,
  libxcb,
  curl,
  vulkan-loader,
}:

let
  # Package version is from VERSION plus the commit date; bump with updateScript.
  version = "0.1.0-unstable-2026-12-29";

  guiLibs = [
    wgpu-native
    cairo
    libpng
    harfbuzz
    fontconfig
    freetype
    wayland
    libxkbcommon
    libxcb
    vulkan-loader
  ];
in
buildBloodApplication {
  pname = "switchblade";
  inherit version;

  src = fetchFromGitHub {
    owner = "anomalyco";
    repo = "switchblade";
    rev = "9d26d088ef623f674256ba2e3e11c8e31b4fd62f";
    hash = "sha256-eMM3iqTGQRMYQwhgoail3N6b75plFH3eIw/c4F7e/o0=";
  };

  entry = "switchblade.main";
  depsHash = null;

  strictDeps = true;

  nativeBuildInputs = [
    makeWrapper
    pkg-config
    wayland-scanner
  ];

  # Include both lib and dev outputs so headers and link-time libraries resolve.
  buildInputs = lib.concatMap (p: [
    (lib.getLib p)
    (lib.getDev p)
  ]) (guiLibs ++ [ wayland-protocols ]);

  preConfigure = ''
    # `libs/ui/package.blood` links libgui2linux from `libs/ui/.build/linux`.
    # Compile its Linux host with the same Clang toolchain Blood uses.
    WGPU_NATIVE_PREFIX=${lib.getDev wgpu-native} \
      bash libs/gui2/linux/build.sh libs/ui/.build/linux
    ln -sf ${lib.getLib wgpu-native}/lib/libwgpu_native.so libs/ui/.build/linux/libwgpu_native.so
  '';

  # Upstream's suite needs /bin utilities, fontconfig config and a GPU runtime;
  # skip it in the build sandbox and smoke-test the installed binary instead.
  doCheck = false;

  postInstall = ''
    install -Dm644 packaging/aur/switchblade.desktop \
      $out/share/applications/switchblade.desktop
    install -Dm644 assets/AppIcon-1024.png \
      $out/share/icons/hicolor/1024x1024/apps/switchblade.png
    install -Dm644 assets/AppIcon-1024.png \
      $out/share/icons/hicolor/512x512@2/apps/switchblade.png
    install -Dm644 assets/icons/vamp.png \
      $out/share/icons/hicolor/512x512/apps/switchblade.png
    install -Dm644 LICENSE $out/share/licenses/switchblade/LICENSE
    install -Dm644 libs/bwasm/LICENSE $out/share/licenses/switchblade/LICENSE.bwasm
  '';

  postFixup = ''
    wrapProgram $out/bin/switchblade \
      --prefix PATH : ${lib.makeBinPath [ curl ]} \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ (lib.getLib wgpu-native) vulkan-loader ]}
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    HOME=$TMPDIR $out/bin/switchblade --version | grep -F "switchblade "
    HOME=$TMPDIR $out/bin/switchblade --help > /dev/null
  '';

  passthru.updateScript = unstableGitUpdater {
    url = "https://github.com/anomalyco/switchblade.git";
    branch = "dev";
  };

  meta = {
    description = "A small, sharp launcher for apps, files, clipboard and quick answers";
    homepage = "https://github.com/anomalyco/switchblade";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    mainProgram = "switchblade";
    platforms = [ "x86_64-linux" ];
  };
}
