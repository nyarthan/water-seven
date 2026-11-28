{
  perSystem =
    {
      pkgs,
      forHosts,
      ...
    }:
    {
      checks = forHosts "tmux" (
        {
          name,
          home,
          ...
        }:
        let
          source = ../../../native/tmux;
          tmuxFacts =
            pkgs.writeText "water-seven-tmux.conf"
              home.xdg.configFile."water-seven/generated/tmux.conf".text;
        in

        pkgs.runCommand "water-seven-tmux-${name}"
          {
            nativeBuildInputs = [ home.programs.tmux.package ];
            inherit source;
          }
          ''
            export HOME="$TMPDIR/home"
            export XDG_CONFIG_HOME="$HOME/.config"
            export TMUX_TMPDIR="$TMPDIR"
            trap 'tmux -L water-seven-check kill-server 2>/dev/null || true' EXIT
            mkdir -p "$XDG_CONFIG_HOME/water-seven/generated"
            cp "${tmuxFacts}" "$XDG_CONFIG_HOME/water-seven/generated/tmux.conf"
            tmux -L water-seven-check -f "$source/tmux.conf" new-session -d
            tmux -L water-seven-check list-sessions >/dev/null
            test "$(tmux -L water-seven-check show-options -gv prefix)" = C-b
            test "$(tmux -L water-seven-check show-options -gv default-terminal)" = tmux-256color
            test "$(tmux -L water-seven-check show-options -gv mode-keys)" = vi
            test "$(tmux -L water-seven-check show-options -gv status-keys)" = vi
            test "$(tmux -L water-seven-check show-options -gv renumber-windows)" = off
            test "$(tmux -L water-seven-check show-options -gv focus-events)" = on
            test "$(tmux -L water-seven-check show-options -gv extended-keys)" = on
            test "$(tmux -L water-seven-check show-options -gv extended-keys-format)" = csi-u
            test "$(tmux -L water-seven-check show-options -gv allow-passthrough)" = on
            test "$(tmux -L water-seven-check show-options -gv set-titles-string)" = '#{pane_title}'
            # Filter the table explicitly: the pinned tmux prints no binding
            # for the older "list-keys -T table key" invocation.
            tmux -L water-seven-check list-keys -T prefix | awk '$4 == "c"' | grep -F 'new-window -c "#{pane_current_path}"'
            tmux -L water-seven-check list-keys -T prefix | awk '$4 == "w"' | grep -F 'display-popup'
            tmux -L water-seven-check list-keys -T prefix | awk '$4 == "w"' | grep -F 'workmux dashboard'
            tmux -L water-seven-check list-keys -T root | awk '$4 == "M-h"' | grep -F 'select-pane -L'
            ! tmux -L water-seven-check list-keys | grep -F '$SHELL -lc work'
            tmux -L water-seven-check kill-server

            touch "$out"
          ''
      );
    };
}
