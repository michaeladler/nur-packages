{
  lib,
  rustPlatform,
  fetchFromGitHub,
  git,
  nix-update-script,
  stdenv,
}:

rustPlatform.buildRustPackage {
  pname = "tsk";
  version = "0.14.1";

  src = fetchFromGitHub {
    owner = "smarzban";
    repo = "tsk";
    rev = "v0.14.1";
    hash = "sha256-1p1lty9lf5GXF7+psy98skwycFK3LQP28Q9aKskpQDk=";
  };

  cargoHash = "sha256-F7ESlgGda3lPIG4CDOV9Q9o15hdVMLQRYUBJQbhMQVA=";

  # These assume FHS shell utilities, absent from Linux Nix sandboxes.
  cargoTestFlags = lib.optionals stdenv.hostPlatform.isLinux [
    "--"
    "--skip=agents::tests::a_unix_launcher_hands_hostile_titles_to_the_agent_verbatim_under_every_shell"
    "--skip=git_base::local_git_queries_are_bounded_and_kill_output_holding_children"
  ];

  nativeCheckInputs = [ git ];

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version=stable"
    ];
  };

  meta = {
    description = "A shared task board for you and your agents, in the terminal";
    homepage = "https://github.com/smarzban/tsk";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
    maintainers = with lib.maintainers; [ michaeladler ];
    mainProgram = "tsk";
  };
}
