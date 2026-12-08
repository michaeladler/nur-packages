{
  fetchurl,
  gnutar,
  lib,
  nix-update-script,
  stdenvNoCC,
}:

let
  arch = if stdenvNoCC.hostPlatform.isAarch64 then "arm64" else "amd64";
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "gomodel";
  version = "0.2.11";

  src = fetchurl {
    url = "https://github.com/ENTERPILOT/GoModel/releases/download/v${finalAttrs.version}/gomodel_${finalAttrs.version}_linux_${arch}.tar.gz";
    hash =
      if arch == "arm64" then
        "sha256-i+IoOo+WE8ytuDggaJkvmvJ8RrcFVybLZtTFuHrBwwU="
      else
        "sha256-FcfPezKRMKEvEXAGMEq2Xgql0CtNwdy7tgJK2WScARo=";
  };

  dontUnpack = true;
  dontBuild = true;
  dontPatchELF = true;

  nativeBuildInputs = [ gnutar ];

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--flake" "--version=stable" ];
  };

  installPhase = ''
    tar -xzf $src -C $TMPDIR gomodel LICENSE
    install -Dm755 $TMPDIR/gomodel $out/bin/gomodel
    install -Dm644 $TMPDIR/LICENSE $out/share/licenses/gomodel/LICENSE
  '';

  meta = {
    description = "AI gateway and control plane for LLM APIs";
    homepage = "https://github.com/ENTERPILOT/GoModel";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.michaeladler ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "gomodel";
  };
})
