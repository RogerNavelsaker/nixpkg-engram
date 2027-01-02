{
  description = "Engram CLI and Cloud server Nix packages";

  nixConfig = {
    extra-substituters = [
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
      "https://rogernavelsaker.cachix.org"
      "https://nacosolutions.cachix.org"
    ];
    extra-trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "rogernavelsaker.cachix.org-1:n1DtzMNhA9Rz4Kg3xlXOi/KceULu8VrMbs9WXyMFQNQ="
      "nacosolutions.cachix.org-1:JzCiW2CLcuLXtwOVAg3SlSK/kpqWbfSFEVenyKVUlug="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        version = "3.11.0";

        osMap = {
          "x86_64-linux" = "linux_amd64";
          "aarch64-linux" = "linux_arm64";
          "x86_64-darwin" = "darwin_amd64";
          "aarch64-darwin" = "darwin_arm64";
        };

        hashMap = {
          "x86_64-linux" = "c4e256c34da6d97811bd5e725eeec620ce0c11e2e0876f31df782faf3c307be1";
          "aarch64-linux" = "40f5eab48416a63ee527bc83d55508cf8546e0024844802a624d394e4e4b3c45";
          "x86_64-darwin" = "38a9a1751c8033023e770e4305bffcc0719e704eac78dba445d4546c3e0fc8a5";
          "aarch64-darwin" = "7d4278e77e55ff5d2376a271107263eb1d1aff13c09c880e8209df35daa466e2";
        };

        target = osMap.${system} or (throw "Unsupported system: ${system}");
        sha256 = hashMap.${system} or (throw "Unsupported system: ${system}");
        url = "https://github.com/Gentleman-Programming/engram/releases/download/v${version}/engram_${version}_${target}.tar.gz";
        cli = pkgs.stdenv.mkDerivation {
          pname = "engram";
          inherit version;

          src = pkgs.fetchurl { inherit url sha256; };
          sourceRoot = ".";

          installPhase = ''
            runHook preInstall
            mkdir -p "$out/bin"
            cp engram "$out/bin/"
            chmod +x "$out/bin/engram"
            runHook postInstall
          '';

          meta = with pkgs.lib; {
            description = "Engram CLI: Persistent memory for AI coding agents";
            homepage = "https://github.com/Gentleman-Programming/engram";
            license = licenses.mit;
            mainProgram = "engram";
            maintainers = [ ];
            platforms = platforms.linux ++ platforms.darwin;
          };
        };

        cloudOutputs =
          if pkgs.stdenv.hostPlatform.isLinux then
            import ./nix/engram-cloud.nix { inherit pkgs self; }
          else
            { packages = { }; images = { }; };
      in {
        packages = {
          default = cli;
          engram = cli;
        } // cloudOutputs.packages // cloudOutputs.images;

        checks = cloudOutputs.packages // cloudOutputs.images;
      });
}
