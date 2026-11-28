{ lib, ... }:
{
  perSystem = { pkgs, forHosts, ... }: {
    checks = forHosts "aerospace" (
      {
        name,
        host,
        os,
        ...
      }:

      assert lib.assertMsg (
        host.platform != "darwin"
        || lib.any (
          p: (p.pname or (lib.getName p)) == "raycast" && lib.versionAtLeast p.version "2.0"
        ) os.environment.systemPackages
      ) "Darwin must provide Raycast 2 or newer";

      pkgs.runCommand "water-seven-aerospace-${name}"
        {

        }
        ''

          touch "$out"
        ''
    );
  };
}
