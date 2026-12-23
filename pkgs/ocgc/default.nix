{
  lib,
  python3Packages,
  fetchFromGitHub,
  nix-update-script,
}:

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "ocgc";
  version = "0.1.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "whtsky";
    repo = "ocgc";
    tag = "v${finalAttrs.version}";
    hash = "sha256-gnkaO2hXEKcVa2BfWGOpwV/4BXIF0KbSFhEad20kzKk=";
  };

  build-system = with python3Packages; [ hatchling ];

  dependencies = with python3Packages; [
    click
    rich
  ];

  pythonImportsCheck = [ "ocgc" ];

  passthru.updateScript = nix-update-script { extraArgs = [ "--flake" ]; };

  meta = {
    description = "Analyze and reclaim storage used by OpenCode sessions, diffs, and snapshots";
    homepage = "https://github.com/whtsky/ocgc";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ michaeladler ];
    mainProgram = "ocgc";
  };
})
