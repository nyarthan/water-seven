{ lib, ... }:
{
  perSystem = { pkgs, forHosts, ... }: {
    checks = forHosts "browser" (
      {
        name,
        host,
        os,
        home,
        ...
      }:
      let
        homePackageNames = map (package: package.pname or (lib.getName package)) home.home.packages;
        browserHandlers = lib.attrByPath [
          "system"
          "defaults"
          "CustomUserPreferences"
          "com.apple.LaunchServices/com.apple.launchservices.secure"
          "LSHandlers"
        ] null os;
        heliumExtensionProfile = lib.attrByPath [
          "environment"
          "etc"
          "water-seven/profiles/helium-extension-policy.mobileconfig"
          "source"
        ] null os;
        heliumManagedPolicies = lib.attrByPath [
          "environment"
          "etc"
          "chromium/policies/managed/water-seven-extensions.json"
          "text"
        ] null os;
        heliumRecommendedPolicies = lib.attrByPath [
          "environment"
          "etc"
          "chromium/policies/recommended/water-seven-browser.json"
          "text"
        ] null os;
        heliumExtensions = [
          "nngceckbapebfimnlniiiahkandclblb"
          "eimadpbcbfnmbkopoojfekhnkhdbieeh"
          "mfnicocicmmlkpjnaffgihfjhdgjkdjg"
          "fmkadmapgofadopljbjfkapdkoienihi"
          "bggfcpfjbdkhfhfmkjpbhnkhnpjjeomc"
          "hlepfoohegkhhmjieoechaddaejaokhf"
        ];

      in
      assert lib.assertMsg (
        host.platform != "darwin"
        || lib.all (name: builtins.elem name homePackageNames) [
          "helium-primary"
          "helium-secondary"
          "verify-helium-profiles"
        ]
      ) "Darwin must provide launchers and verification for its native Helium profiles";
      assert lib.assertMsg (
        host.platform != "nixos"
        || (
          home.xdg.mimeApps.enable
          && home.xdg.mimeApps.defaultApplications."text/html" == [ "helium.desktop" ]
          && home.xdg.mimeApps.defaultApplications."x-scheme-handler/http" == [ "helium.desktop" ]
          && home.xdg.mimeApps.defaultApplications."x-scheme-handler/https" == [ "helium.desktop" ]
          &&
            builtins.fromJSON heliumManagedPolicies == {
              ExtensionInstallForcelist = heliumExtensions;
            }
          &&
            builtins.fromJSON heliumRecommendedPolicies == {
              DefaultBrowserSettingEnabled = true;
            }
        )
      ) "NixOS must install Helium with managed extensions and register it as the default handler";

      assert lib.assertMsg (
        host.platform != "darwin"
        || (
          browserHandlers == null
          && heliumExtensionProfile != null
          && lib.any (package: lib.getName package == "verify-helium-policy") os.environment.systemPackages
          && os.system.defaults.CustomUserPreferences."net.imput.helium".DefaultBrowserSettingEnabled
          && lib.any (
            step: lib.hasInfix "Helium" step && lib.hasInfix "approve the macOS prompt" step
          ) os.waterSeven.bootstrap.followUpSteps
          && lib.any (
            step:
            lib.hasInfix "Helium extensions" step && lib.hasInfix "helium-extension-policy.mobileconfig" step
          ) os.waterSeven.bootstrap.followUpSteps
        )
      ) "Darwin must deploy Helium policies and guide consent without forging browser handlers";
      pkgs.runCommand "water-seven-browser-${name}"
        {

        }
        ''
          ${lib.optionalString (heliumExtensionProfile != null) ''
            for extension in ${lib.escapeShellArgs heliumExtensions}; do
              grep -F "$extension" ${heliumExtensionProfile}
            done
          ''}
          touch "$out"
        ''
    );
  };
}
