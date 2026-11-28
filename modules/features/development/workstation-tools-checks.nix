{ lib, ... }:
{
  perSystem = { pkgs, forHosts, ... }: {
    checks = forHosts "workstation-tools" (
      {
        name,
        home,
        ...
      }:
      let
        homePackageNames = map (package: package.pname or (lib.getName package)) home.home.packages;
      in
      assert lib.assertMsg (
        name != "baratie"
        || (
          builtins.elem "uv" homePackageNames
          && home.home.sessionVariables.UV_TOOL_BIN_DIR == "$HOME/.local/share/uv/bin"
          && builtins.elem "$HOME/.local/share/uv/bin" home.home.sessionPath
        )
      ) "baratie must provide uv and expose uv-installed tools on PATH";

      pkgs.runCommand "water-seven-workstation-tools-${name}"
        {

        }
        ''

          touch "$out"
        ''
    );
  };
}
