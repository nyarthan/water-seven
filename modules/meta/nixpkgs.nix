{ lib, ... }:
let
  allowedUnfreePackages = [
    "google-chrome"
    "mos"
    "nvidia-settings"
    "nvidia-x11"
    "obsidian"
    "orbstack"
    "raycast"
    "slack"
    "steam"
    "steam-unwrapped"
    "tableplus"
  ];

  packagePolicy = {
    nixpkgs.config.allowUnfreePredicate =
      package: builtins.elem (lib.getName package) allowedUnfreePackages;
  };
in
{
  options.waterSeven.allowedUnfreePackages = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = allowedUnfreePackages;
    readOnly = true;
    description = "Explicit allowlist of unfree package names.";
  };

  config = {
    modules.nixos.package-policy = packagePolicy;
    modules.darwin.package-policy = packagePolicy;
  };
}
