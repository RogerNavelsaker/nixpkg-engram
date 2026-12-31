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
        version = "3.10.0";

        osMap = {
          "x86_64-linux" = "linux_amd64";
          "aarch64-linux" = "linux_arm64";
          "x86_64-darwin" = "darwin_amd64";
          "aarch64-darwin" = "darwin_arm64";
        };

        hashMap = {
          "x86_64-linux" = "12ea7c2661fa2ce9b04e7efa01a5c1ad710ec3792eea191a520a18b5f8cc2d2d";
          "aarch64-linux" = "3580e5cd141ecb6b878f0fa43ff722e933bfb2c0eb9532bd685eef96df321ea2";
          "x86_64-darwin" = "7a860997649edfc19b25d904b645e5de59f41d666b63ff864a270c1d2a145be6";
          "aarch64-darwin" = "ffdc8bbf83fa8545cb4aae7ea2ec13ac740a37f49aefd79815d342d2fb0585f1";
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
