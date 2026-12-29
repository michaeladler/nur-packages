{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    crane.url = "github:ipetkov/crane";
    blood-nix.url = "github:polyvariant/blood-nix";
    blood-nix.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      crane,
      blood-nix,
      ...
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);

      # Discover packages under ./pkgs as { name = path; }. This must not
      # force values, otherwise applying the overlay below leads to infinite
      # recursion in nixpkgs' stdenv booter (it forces attr values to
      # determine the overlay's attribute set).
      pkgPaths =
        let
          inherit (builtins) readDir pathExists;
          inherit (nixpkgs.lib)
            mapAttrs'
            hasPrefix
            hasSuffix
            nameValuePair
            removeSuffix
            ;
          entries = readDir ./pkgs;
        in
        mapAttrs' (
          n: v:
          let
            path = ./pkgs + "/${n}";
          in
          if v == "directory" && !(hasPrefix "_" n) && pathExists (path + "/default.nix") then
            nameValuePair n path
          else if v == "regular" && !(hasPrefix "_" n) && n != "default.nix" && hasSuffix ".nix" n then
            nameValuePair (removeSuffix ".nix" n) path
          else
            nameValuePair "__skip_${n}" null
        ) entries;

      packageNames = builtins.filter (n: !nixpkgs.lib.hasPrefix "__skip_" n) (
        builtins.attrNames pkgPaths
      );

      # The packages overlay is the source of truth: it adds every package
      # under ./pkgs to nixpkgs. `packages` and `legacyPackages` are derived
      # from a nixpkgs instance with this overlay applied.
      packagesOverlay =
        final: prev:
        let
          callPackage = nixpkgs.lib.callPackageWith (final // { craneLib = crane.mkLib final; });
        in
        (blood-nix.overlays.default final prev)
        //
        {
          nix-update = prev.nix-update.overrideAttrs (old: rec {
            version = "1.17.1";
            src = final.fetchFromGitHub {
              owner = "Mic92";
              repo = "nix-update";
              tag = "v${version}";
              hash = "sha256-jl+wgLr2KdxZ5bkRR41SfYQTHIqOd9AkihZpa+5FEbM=";
            };
          });
        }
        // nixpkgs.lib.genAttrs packageNames (n: callPackage pkgPaths.${n} { });

      mkPkgs =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [ packagesOverlay ];
        };

    in

    {

      overlays.default = packagesOverlay;

      packages = forAllSystems (
        system:
        let
          pkgs = mkPkgs system;
        in
        nixpkgs.lib.genAttrs packageNames (n: pkgs.${n})
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = mkPkgs system;
        in
        {
          default = pkgs.mkShell {
            nativeBuildInputs = [
              pkgs.just
              pkgs.nixVersions.latest
              pkgs.nix-update
            ];
          };
        }
      );

    };
}
