{ lib, ... }:
{
  perSystem =
    {
      pkgs,
      forHosts,
      ...
    }:
    let
      source = lib.fileset.toSource {
        root = ../../..;
        fileset = lib.fileset.unions [
          ../../../scripts/check-darwin-default-browser.sh
          ../../../scripts/prepare-darwin-homebrew-taps.sh
        ];
      };
    in
    {
      checks = lib.optionalAttrs pkgs.stdenv.isDarwin (
        forHosts "darwin" (
          {
            name,
            host,
            os,
            home,
            ...
          }:

          assert lib.assertMsg (
            host.platform != "darwin"
            || (
              home.home.sessionVariables.LANG == "en_US.UTF-8"
              && home.home.sessionVariables.LC_CTYPE == "en_US.UTF-8"
              && os.waterSeven.bootstrap.followUpSteps != [ ]
            )
          ) "Darwin hosts must declare a complete shell locale and manual permission guidance";

          assert lib.assertMsg os.system.defaults.LaunchServices.LSQuarantine
            "Darwin must retain application quarantine";

          pkgs.runCommand "water-seven-darwin-${name}"
            {
              nativeBuildInputs = [ pkgs.bash ];
              inherit source;
            }
            ''
              bash -n "$source/scripts/check-darwin-default-browser.sh"
              bash -n "$source/scripts/prepare-darwin-homebrew-taps.sh"
              homebrew_prefix="$TMPDIR/homebrew-prefix"
              mkdir -p "$homebrew_prefix/Library/Taps"
              bash "$source/scripts/prepare-darwin-homebrew-taps.sh" "$homebrew_prefix"
              test ! -e "$homebrew_prefix/Library/Taps"

              mkdir -p "$homebrew_prefix/Library/Taps"
              touch "$homebrew_prefix/Library/Taps/preserved"
              if bash "$source/scripts/prepare-darwin-homebrew-taps.sh" "$homebrew_prefix"; then
                echo "the Homebrew migration guard removed or accepted a nonempty Taps directory" >&2
                exit 1
              fi
              test -f "$homebrew_prefix/Library/Taps/preserved"
              rm -rf "$homebrew_prefix/Library/Taps"

              mkdir -p "$homebrew_prefix/declarative-taps"
              ln -s "$homebrew_prefix/declarative-taps" "$homebrew_prefix/Library/Taps"
              bash "$source/scripts/prepare-darwin-homebrew-taps.sh" "$homebrew_prefix"
              test -L "$homebrew_prefix/Library/Taps"
              rm "$homebrew_prefix/Library/Taps"
              bash "$source/scripts/prepare-darwin-homebrew-taps.sh" "$homebrew_prefix"

              touch "$out"
            ''
        )
      );
    };
}
