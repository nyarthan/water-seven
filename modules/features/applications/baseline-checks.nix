{ lib, ... }:
{
  perSystem = { pkgs, forHosts, ... }: {
    checks = forHosts "baseline-applications" (
      {
        name,
        os,
        home,
        ...
      }:
      let
        homePackageNames = map (package: package.pname or (lib.getName package)) home.home.packages;
        systemPackageNames = map (
          package: package.pname or (lib.getName package)
        ) os.environment.systemPackages;

      in

      assert lib.assertMsg (
        builtins.elem "bitwarden-cli" homePackageNames
        && builtins.elem "bitwarden-desktop" systemPackageNames
        && (builtins.elem "google-chrome" systemPackageNames == (name == "baratie"))
      ) "Every host needs Bitwarden; only baratie currently selects Chrome";

      pkgs.runCommand "water-seven-baseline-applications-${name}"
        {

        }
        ''

          touch "$out"
        ''
    );
  };
}
