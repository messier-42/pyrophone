#!/bin/sh
# Open three shell panes in the caller's current directory.
set -eu

support_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
export PYROPHONE_NIX_SHELL="$support_dir/../../../../shell.nix"
export PYROPHONE_SHELL_INIT="$support_dir/shell.sh"

# Keep the demo independent of the default server's shell environment and options.
tmux_socket=pyrophone-01-basic-mqtt
demo_tmux() {
    tmux -L "$tmux_socket" "$@"
}

# Source the demo's shell settings instead of the user's Bash startup files.
shell_command="nix-shell \"\$PYROPHONE_NIX_SHELL\" --run 'exec bash --noprofile --rcfile \"\$PYROPHONE_SHELL_INIT\" -i'"
session=$(demo_tmux new-session -d -P -F '#{session_id}' -c "$PWD" \
    -e "PYROPHONE_NIX_SHELL=$PYROPHONE_NIX_SHELL" -e "PATH=$PATH" \
    -e "PYROPHONE_SHELL_INIT=$PYROPHONE_SHELL_INIT" "$shell_command")
demo_tmux set-option -t "$session" default-command "$shell_command"
top_pane=$(demo_tmux display-message -p -t "$session:" '#{pane_id}')
bottom_pane=$(demo_tmux split-window -v -l 100% -t "$top_pane" -c "$PWD" -P -F '#{pane_id}')
demo_tmux split-window -h -l 66% -t "$top_pane" -c "$PWD"
demo_tmux select-pane -t "$bottom_pane"

if [ -n "${TMUX:-}" ]; then
    socket_path=$(demo_tmux display-message -p -t "$session:" '#{socket_path}')
    case "$TMUX" in
        "$socket_path",*) exec tmux -L "$tmux_socket" switch-client -t "$session" ;;
    esac
    # Attaching to a different server nests its client inside the current pane.
    unset TMUX
fi
exec tmux -L "$tmux_socket" attach-session -t "$session"
