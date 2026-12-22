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
        version = "3.9.0";

        osMap = {
          "x86_64-linux" = "linux_amd64";
          "aarch64-linux" = "linux_arm64";
          "x86_64-darwin" = "darwin_amd64";
          "aarch64-darwin" = "darwin_arm64";
        };

        hashMap = {
          "x86_64-linux" = "aaea383d0c99e7c134718c79326c748891672d1387b6e42c1e429ed00aa3eb98";
          "aarch64-linux" = "dd22b881e94f06285081b69ee9ea4d9f3a4655d23353b3879de614cbf1b2c68a";
          "x86_64-darwin" = "ac3e29c2f44c7d3304b4cad306ec41876373b3cd2298941fc1cb9b7b82a18e2d";
          "aarch64-darwin" = "15a48f57596e7b31d409c7e0f4a73e442ee88eee18bb8b16eae26a5c6dd15ee0";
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
