{
  inputs,
  self,
  ...
}:
{
  imports = [
    inputs.devshell.flakeModule
    inputs.treefmt-nix.flakeModule
  ];

  perSystem =
    { pkgs, system, ... }:
    let
      smallpause = self.packages.${system}.default;
    in
    {
      devshells.default = {
        name = "pa-uimod-smallpause";
        packages = [ pkgs.python3 ];
        commands = [
          {
            category = "ci";
            name = "check";
            help = "Run all flake checks";
            command = "nix flake check";
          }
          {
            category = "ci";
            name = "unit-test";
            help = "Run smallpause's unit tests";
            command = ''python3 -m unittest discover -s "$(git rev-parse --show-toplevel 2>/dev/null || echo "$PRJ_ROOT")/tests" "$@"'';
          }
          {
            category = "dev";
            name = "fmt";
            help = "Format Nix and Python files with treefmt";
            command = "nix fmt";
          }
          {
            category = "dev";
            package = smallpause;
            help = "Check modinfo.json, or install the mod into the game's client_mods to try it (smallpause --help)";
          }
        ];
      };

      # The game loads the mod from modinfo.json alone, so a broken
      # manifest or scene path fails silently in-game; `smallpause
      # check-modinfo` catches both without the game.
      checks.modinfo = pkgs.runCommand "modinfo-check" { } ''
        ${pkgs.lib.getExe smallpause} --root ${../.} check-modinfo
        touch $out
      '';

      checks.unit-tests =
        pkgs.runCommand "smallpause-unit-tests" { nativeBuildInputs = [ pkgs.python3 ]; }
          ''
            cp -r ${../.} src && chmod -R u+w src && cd src
            python3 -m unittest discover -s tests -v
            touch $out
          '';

      # treefmt-nix also adds `checks.<system>.treefmt`, so `nix flake
      # check` fails on any unformatted file.
      treefmt = {
        projectRootFile = "flake.nix";
        programs.nixfmt.enable = true;
        programs.ruff-format.enable = true;
        settings.global.excludes = [
          ".agents/**" # installed third-party skills, not ours to reformat
          ".claude/**"
        ];
      };
    };
}
