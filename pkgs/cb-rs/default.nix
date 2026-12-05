{
  lib,
  craneLib,
  fetchFromGitHub,
  installShellFiles,
  unstableGitUpdater,
}:

(craneLib.buildPackage rec {
  src = fetchFromGitHub {
    owner = "michaeladler";
    repo = "cb-rs";
    rev = "020198bc51fc9ec42ad275b7bd97fb25886031cf";
    sha256 = "sha256-XYolBMQqWwEvBF1hvbKKLtY09i3r0D4LZvbp1CzT9c8=";
  };

  cargoArtifacts = craneLib.buildDepsOnly {
    inherit src;
    strictDeps = true;
  };

  nativeBuildInputs = [
    installShellFiles
  ];

  postInstall = ''
    installManPage share/man/cb.1
    installShellCompletion \
      --bash share/completions/cb.bash \
      --fish share/completions/cb.fish \
      --zsh  share/completions/_cb
  '';

  # cachix needs cargoArtifacts pushed separately: buildDepsOnly output is a
  # build-time input, so it is not part of the package's runtime closure.
  passthru.cargoArtifacts = cargoArtifacts;

  passthru.updateScript = unstableGitUpdater {
    url = "https://github.com/michaeladler/cb-rs.git";
    tagPrefix = "v";
    branch = "main";
  };

  meta = {
    description = "a cut/copy/paste tool for the command line";
    homepage = "https://github.com/michaeladler/cb-rs";
    license = lib.licenses.asl20;
  };

}).overrideAttrs
  (_: {
    # Expose Cargo version in this flake for nix-update.
    version = "0.2.0-unstable-2026-12-01";
    __intentionallyOverridingVersion = true;
  })
