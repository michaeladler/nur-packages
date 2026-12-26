{
  buildGoModule,
  fetchFromGitHub,
  fetchurl,
  gnutar,
  lib,
  nix-update-script,
  stdenvNoCC,
}:

buildGoModule (finalAttrs: {
  pname = "gomodel";
  version = "0.2.15";

  src = fetchFromGitHub {
    owner = "ENTERPILOT";
    repo = "GoModel";
    rev = "v${finalAttrs.version}";
    hash = "sha256-HpG63sCQmxt+6sdxGBHcZZzQZ5dpzyVTgbbbaczvTlw=";
  };

  patches = [
    ./0001-fix-github-copilot-add-missing-Copilot-headers.patch
  ];

  postPatch = ''
    sed -i -E 's/^go 1\.27\.[0-9]+$/go 1.27.4/' go.mod
    tar -xzf ${finalAttrs.passthru.dashboard} -C .
  '';

  nativeBuildInputs = [ gnutar ];
  subPackages = [ "cmd/gomodel" ];
  vendorHash = "sha256-N5U/9SEKo5da3q7s4mKKKN7VG1rPgBsM5wDB2YQIaMM=";
  tags = [ "grpcnotrace" ];
  env.CGO_ENABLED = 0;
  dontPatchELF = true;
  ldflags = [
    "-s"
    "-w"
    "-X github.com/enterpilot/gomodel/internal/version.Version=v${finalAttrs.version}"
  ];

  postInstall = ''
    install -Dm644 LICENSE $out/share/licenses/gomodel/LICENSE
  '';

  checkPhase = ''
    runHook preCheck
    test -s internal/admin/dashboard/static/dist/index.html
    go test -tags=grpcnotrace -count=1 ./internal/providers/githubcopilot
    runHook postCheck
  '';

  passthru = {
    # Upstream source omits static/dist; releases publish this embedded UI separately.
    dashboard = stdenvNoCC.mkDerivation {
      pname = "gomodel-dashboard";
      version = finalAttrs.version;
      src = fetchurl {
        url = "https://github.com/ENTERPILOT/GoModel/releases/download/v${finalAttrs.version}/gomodel_${finalAttrs.version}_dashboard.tar.gz";
        hash = "sha256-UNQJ/p//52fOkzy8vd+m4E1LvJntfELX3ncmPcB6sOE=";
      };
      dontUnpack = true;
      installPhase = ''
        cp "$src" "$out"
      '';
    };

    updateScript = nix-update-script {
      extraArgs = [
        "--flake"
        "--version=stable"
        "--subpackage"
        "dashboard"
      ];
    };
  };

  meta = {
    description = "AI gateway and control plane for LLM APIs";
    homepage = "https://github.com/ENTERPILOT/GoModel";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.michaeladler ];
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "gomodel";
  };
})
