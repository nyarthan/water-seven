{ lib, ... }:
{
  perSystem = { pkgs, forHosts, ... }: {
    checks = lib.optionalAttrs pkgs.stdenv.isDarwin (
      forHosts "darwin-applications" (
        {
          name,
          os,
          home,
          ...
        }:
        let
          homePackageNames = map (package: package.pname or (lib.getName package)) home.home.packages;
          expectedDarwinCaskNames = [
            "affinity"
            "ausweisapp"
            "blender"
            "chatgpt"
            "ghostty"
            "helium-browser"
            "libreoffice"
            "microsoft-teams"
            "steam"
            "tableplus"
            "yubico-authenticator"
          ];

          darwinSystemPackages = os.environment.systemPackages;
          darwinPackageNames = map (package: package.pname or (lib.getName package)) darwinSystemPackages;
          darwinCasks = os.homebrew.casks;
          darwinCaskNames = map (cask: cask.name) darwinCasks;
          slackAutoUpdateProfile = lib.attrByPath [
            "environment"
            "etc"
            "water-seven/profiles/slack-disable-auto-update.mobileconfig"
            "source"
          ] null os;

        in
        assert lib.assertMsg (
          builtins.elem "mos" homePackageNames
          && lib.any (
            step: lib.hasInfix "Mos" step && lib.hasInfix "Accessibility" step
          ) os.waterSeven.bootstrap.followUpSteps
        ) "Darwin must provide Mos with its required macOS consent guidance";
        assert lib.assertMsg (
          slackAutoUpdateProfile != null
          && lib.any (
            step: lib.hasInfix "Slack" step && lib.hasInfix "slack-disable-auto-update.mobileconfig" step
          ) os.waterSeven.bootstrap.followUpSteps
        ) "Darwin must disable Slack self-updates through an approved managed profile";

        assert lib.assertMsg (
          lib.subtractLists darwinPackageNames [
            "aerospace"
            "bitwarden-desktop"
            "google-chrome"
            "orbstack"
            "proton-vpn"
            "raycast"
            "slack"
            "utm"
            "verify-helium-policy"
            "verify-slack-update-policy"
            "whatsapp-for-mac"
          ] == [ ]
          && map (brew: brew.name) os.homebrew.brews == [ ]
          && lib.sort builtins.lessThan darwinCaskNames == lib.sort builtins.lessThan expectedDarwinCaskNames
          && os.homebrew.masApps == lib.optionalAttrs (name == "baratie") { "P-touch Editor" = 1453365242; }
        ) "Darwin must share Nix and Homebrew applications without requiring an App Store login on the VM";

        pkgs.runCommand "water-seven-darwin-applications-${name}"
          {
            nativeBuildInputs = [ pkgs.python3 ];
          }
          ''
            python - ${slackAutoUpdateProfile} <<'PY'
            import plistlib
            import sys

            with open(sys.argv[1], "rb") as profile_file:
                profile = plistlib.load(profile_file)

            assert profile["PayloadIdentifier"] == "dev.water-seven.slack.disable-auto-update"
            preferences, = profile["PayloadContent"]
            assert preferences["PayloadType"] == "com.tinyspeck.slackmacgap"
            assert preferences["AutoUpdate"] is False
            PY

            touch "$out"
          ''
      )
    );
  };
}
