{
  perSystem = { pkgs, forHosts, ... }: {
    checks = forHosts "git" (
      {
        name,
        home,
        ...
      }:
      let
        gitConfig = home.xdg.configFile."git/config".source;
      in

      pkgs.runCommand "water-seven-git-${name}"
        {
          nativeBuildInputs = [ home.programs.git.package ];

        }
        ''
          test "$(git config --file ${gitConfig} --get init.defaultBranch)" = main
          test "$(git config --file ${gitConfig} --get pull.rebase)" = true
          test "$(git config --file ${gitConfig} --get push.default)" = simple
          test "$(git config --file ${gitConfig} --get rebase.updateRefs)" = true
          test "$(git config --file ${gitConfig} --get merge.conflictStyle)" = zdiff3
          test "$(git config --file ${gitConfig} --get diff.algorithm)" = histogram

          touch "$out"
        ''
    );
  };
}
