{
  lib,
  rustPlatform,
  fetchFromGitHub,
  callPackage,
  zig_0_16,
  versionCheckHook,
  nix-update-script,
}:

let
  # Must match the vendor/ghostty submodule commit in hc-tui.
  ghosttySrc = fetchFromGitHub {
    owner = "ghostty-org";
    repo = "ghostty";
    rev = "1e5cdb865807abc990181efb8ebfa9122955cce2";
    hash = "sha256-WaOzgEyVokKpzYpd+TA12i8qO/4TyQPhH+RWDfvjKe0=";
  };

  zigDeps = callPackage "${ghosttySrc}/build.zig.zon.nix" { };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "hc-tui";
  version = "0.1.67";

  src = fetchFromGitHub {
    owner = "followcat";
    repo = "hc-tui";
    rev = "v${finalAttrs.version}";
    hash = "sha256-RGR9kpahF/p4FL4fFUGYZsMjekaIZOWRojrC9Ooyi6s=";
  };

  cargoLock.lockFile = "${finalAttrs.src}/Cargo.lock";

  env.ZIG = lib.getExe zig_0_16;

  # GitHub source archives omit submodules; supply the pinned Ghostty tree and
  # its Zig packages.
  postPatch = ''
    rm -rf vendor/ghostty
    cp -r ${ghosttySrc} vendor/ghostty
    chmod -R u+w vendor/ghostty
    cp -r ${zigDeps} vendor/ghostty/zig-pkg
    chmod -R u+w vendor/ghostty/zig-pkg
  '';

  preBuild = "export ZIG_GLOBAL_CACHE_DIR=$(mktemp -d)";

  cargoBuildFlags = [
    "-p"
    "hc-tui"
  ];

  # Some tests need a terminal and /usr/bin.
  doCheck = false;

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  postInstall = ''
    install -Dm644 LICENSE NOTICE -t $out/share/licenses/hc-tui
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version=stable"
    ];
  };

  meta = {
    description = "Terminal UI for herdr-core";
    homepage = "https://github.com/followcat/hc-tui";
    changelog = "https://github.com/followcat/hc-tui/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    maintainers = with lib.maintainers; [ michaeladler ];
    mainProgram = "hc-tui";
    platforms = lib.platforms.linux;
  };
})
