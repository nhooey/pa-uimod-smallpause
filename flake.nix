{
  description = "pa-uimod-smallpause: a Planetary Annihilation UI mod that shrinks the pause dialogue";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    systems.url = "github:nix-systems/default";
  };

  outputs =
    { flake-parts, systems, ... }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = import systems;
      imports = [
        inputs.flake-parts.flakeModules.partitions
      ];

      partitionedAttrs = {
        checks = "dev";
        devShells = "dev";
        formatter = "dev";
      };

      partitions.dev = {
        extraInputsFlake = ./dev;
        module = {
          imports = [ ./dev/flake-module.nix ];
        };
      };

      perSystem =
        { pkgs, ... }:
        let
          # scripts/smallpause.py is standard-library Python; the package only
          # puts it on PATH under the nixpkgs interpreter.
          smallpause = pkgs.writeShellApplication {
            name = "smallpause";
            runtimeInputs = [ pkgs.python3 ];
            text = ''exec python3 ${./scripts/smallpause.py} "$@"'';
          };
        in
        {
          packages.default = smallpause;
          packages.smallpause = smallpause;
        };
    };
}
