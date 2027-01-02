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
    rev = "56a21883b59a0a97bc50367e964f542488a70df8";
    sha256 = "sha256-WiDaa0Jgwzs38hFAiTrDnzS82l1HTjjDOxD1JSXMaPc=";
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
    version = "0.2.0-unstable-2027-01-01";
    __intentionallyOverridingVersion = true;
  })
