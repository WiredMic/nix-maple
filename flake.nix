{
  description = "Maple 2025 on NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      ...
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        fhs = pkgs.buildFHSEnv {
          name = "maple-fhs";
          targetPkgs =
            pkgs: with pkgs; [
              # Common dependencies for proprietary installers
              glibc
              xorg.libX11
              xorg.libXext
              xorg.libXrender
              xorg.libXtst
              xorg.libXi
              fontconfig
              freetype
              zlib
              stdenv.cc.cc.lib
              # Add more as needed based on installer requirements
            ];
          runScript = "bash";
        };
        shell = pkgs.mkShell {
          packages = with pkgs; [
          ];
        };

      in
      {
        devShells.default = fhs;
        packages = rec {
          maple = pkgs.callPackage ./maple.nix {
            # mapleSrc =  ;
            # licenseSrc = ;
          };
          default = maple;
        };
      }
    );
}
