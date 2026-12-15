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
    rev = "aeb70825ff9030e5b07eb832690e17f2c197e568";
    sha256 = "sha256-uI+gL9eXtFs9f+Ng+2DAFoigplyYjdBqvZ0yk+xzvuk=";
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
    version = "0.2.0-unstable-2026-12-15";
    __intentionallyOverridingVersion = true;
  })
