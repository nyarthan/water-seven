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
          baratieCaskNames = [
            "affinity"
            "ausweisapp"
            "blender"
            "chatgpt"
            "libreoffice"
            "microsoft-teams"
            "steam"
            "tableplus"
            "yubico-authenticator"
          ];
          expectedDarwinCaskNames = [
            "ghostty"
            "helium-browser"
          ]
          ++ lib.optionals (name == "baratie") baratieCaskNames;
          baratieDarwinPackageNames = [
            "google-chrome"
            "orbstack"
            "proton-vpn"
            "slack"
            "verify-slack-update-policy"
            "whatsapp-for-mac"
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
          name != "baratie"
          || (
            builtins.elem "mos" homePackageNames
            && lib.any (
              step: lib.hasInfix "Mos" step && lib.hasInfix "Accessibility" step
            ) os.waterSeven.bootstrap.followUpSteps
          )
        ) "baratie must provide Mos with its required macOS consent guidance";
        assert lib.assertMsg (
          name != "baratie"
          || (
            slackAutoUpdateProfile != null
            && lib.any (
              step: lib.hasInfix "Slack" step && lib.hasInfix "slack-disable-auto-update.mobileconfig" step
            ) os.waterSeven.bootstrap.followUpSteps
          )
        ) "baratie must disable Slack self-updates through an approved managed profile";

        assert lib.assertMsg (
          lib.subtractLists darwinPackageNames [
            "aerospace"
            "bitwarden-desktop"
            "raycast"
            "verify-helium-policy"
          ] == [ ]
          && map (brew: brew.name) os.homebrew.brews == [ ]
          && lib.sort builtins.lessThan darwinCaskNames == lib.sort builtins.lessThan expectedDarwinCaskNames
          && os.homebrew.masApps == lib.optionalAttrs (name == "baratie") { "P-touch Editor" = 1453365242; }
          && (name != "baratie" || lib.all (p: builtins.elem p darwinPackageNames) baratieDarwinPackageNames)
        ) "Darwin applications must retain each host's package, Homebrew, and MAS selection";

        pkgs.runCommand "water-seven-darwin-applications-${name}"
          {
            nativeBuildInputs = [ pkgs.python3 ];

          }
          ''
            ${lib.optionalString (slackAutoUpdateProfile != null) ''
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
            ''}

            touch "$out"
          ''
      )
    );
  };
}
