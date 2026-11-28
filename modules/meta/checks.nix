{ inputs, ... }:
{
  perSystem =
    {
      pkgs,
      source,
      system,
      ...
    }:
    let
      # Stable statix currently fails its own build on macOS.
      inherit (import inputs.nixpkgs-unstable { inherit system; }) statix;
    in
    {
      checks = {
        formatting =
          pkgs.runCommand "water-seven-formatting"
            {
              nativeBuildInputs = [ pkgs.nixfmt-tree ];
              inherit source;
            }
            ''
              cp -R "$source" work
              chmod -R u+w work
              cd work
              ${pkgs.lib.getExe pkgs.nixfmt-tree} --tree-root . --walk filesystem --ci
              touch "$out"
            '';
        nix-lint =
          pkgs.runCommand "water-seven-nix-lint"
            {
              nativeBuildInputs = [
                pkgs.deadnix
                statix
              ];
              inherit source;
            }
            ''
              deadnix --fail "$source"
              statix check "$source"
              touch "$out"
            '';
      };
      formatter = pkgs.nixfmt-tree;
      devShell = pkgs.mkShellNoCC {
        packages = [
          pkgs.deadnix
          pkgs.nixfmt-tree
          pkgs.ruby
          statix
          (import inputs.nixpkgs-unstable { inherit system; }).tack
        ];
      };
    };
}
