#!/bin/sh
# Stop anticlamshell and remove everything install.sh put in place.
#
#   PREFIX=/some/dir ./uninstall.sh    if you installed with a custom PREFIX

set -eu

label="io.github.franciscolourenco.anticlamshell"
bin_dir="${PREFIX:-$HOME/.local}/bin"
domain="gui/$(id -u)"

launchctl bootout "$domain/$label" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$label.plist" "$bin_dir/anticlamshell" "$HOME/Library/Logs/anticlamshell.log"

echo "anticlamshell removed"
