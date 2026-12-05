# Expose flake packages to nixpkgs' update-source-version helper.
let
  flake = builtins.getFlake (toString ./.);
in
flake.packages.${builtins.currentSystem} // {
  outPath = flake.sourceInfo.outPath;
}
