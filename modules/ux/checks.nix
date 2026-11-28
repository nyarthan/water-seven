{ config, lib, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      requiredActions = lib.attrNames (
        lib.filterAttrs (_: action: action.support == "required") config.waterSeven.ux.desktop.actions
      );
      adapters = config.waterSeven.ux.desktop.adapters;
      missingActions = lib.mapAttrs (
        _: commands: lib.subtractLists (lib.attrNames commands) requiredActions
      ) adapters;
    in
    {
      checks.ux-contract =
        assert lib.assertMsg (
          lib.attrNames adapters == [
            "aerospace"
            "hyprland"
          ]
        ) "The desktop UX contract requires Aerospace and Hyprland adapters";
        assert lib.assertMsg (lib.all (missing: missing == [ ]) (
          lib.attrValues missingActions
        )) "Required desktop actions missing from adapters: ${builtins.toJSON missingActions}";
        pkgs.runCommand "water-seven-ux-contract" { } "touch $out";
    };
}
