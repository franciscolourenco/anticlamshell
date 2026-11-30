#!/bin/sh
# Build anticlamshell, install it for the current user, and start it now and at every login.
# Re-running it upgrades an existing install. No sudo needed.
#
#   PREFIX=/some/dir ./install.sh    install the binary to /some/dir/bin (default: ~/.local/bin)

set -eu

label="io.github.franciscolourenco.anticlamshell"
bin_dir="${PREFIX:-$HOME/.local}/bin"
plist="$HOME/Library/LaunchAgents/$label.plist"
log="$HOME/Library/Logs/anticlamshell.log"
domain="gui/$(id -u)"

cd "$(dirname "$0")"

echo "Building..."
swift build -c release

# Stop a running copy before replacing its binary, and wait until launchd has let go of it.
if launchctl print "$domain/$label" >/dev/null 2>&1; then
    launchctl bootout "$domain/$label" 2>/dev/null || true
    tries=0
    while launchctl print "$domain/$label" >/dev/null 2>&1 && [ "$tries" -lt 50 ]; do
        sleep 0.1
        tries=$((tries + 1))
    done
fi

mkdir -p "$bin_dir" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
rm -f "$bin_dir/anticlamshell"
cp .build/release/anticlamshell "$bin_dir/anticlamshell"
chmod 755 "$bin_dir/anticlamshell"

cat > "$plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$label</string>
	<key>ProgramArguments</key>
	<array>
		<string>$bin_dir/anticlamshell</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<true/>
	<key>ProcessType</key>
	<string>Interactive</string>
	<key>StandardOutPath</key>
	<string>$log</string>
	<key>StandardErrorPath</key>
	<string>$log</string>
</dict>
</plist>
EOF

launchctl bootstrap "$domain" "$plist"

echo "Installed $bin_dir/anticlamshell"
echo "Running as $label (log: $log)"
"$bin_dir/anticlamshell" --check
