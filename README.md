# anticlamshell

Put your MacBook to sleep the moment you close the lid, even when an external display is attached.

By default macOS does the opposite: with a display and power connected, closing the lid keeps the Mac running on the external screen ("clamshell mode"), and there is no setting to turn that off. `anticlamshell` is a tiny background helper that makes a lid close mean sleep again.

## How it works

`anticlamshell` asks the macOS power-management system to notify it whenever the lid state changes. When the lid goes from open to closed, it requests sleep straight away.

- **No polling.** It reacts to the lid event itself, so there is no timer and no delay waiting for the next check. It uses no CPU while idle.
- **Only the moment of closing counts.** If you wake the Mac with the lid still shut (external keyboard or mouse), it stays awake. It will not sleep again until you open and close the lid.
- **No special permissions.** It runs as your user, with no sudo, no Accessibility access and no kernel extension.

## Install

Requires macOS 12 or later and the Xcode Command Line Tools (`xcode-select --install`). Use one of the two methods below, not both: each registers its own background service.

### Homebrew

```sh
brew install franciscolourenco/tap/anticlamshell
brew services start anticlamshell
```

The first command builds `anticlamshell` from source. The second starts it now and at every login. `brew upgrade` updates it.

In a `Brewfile`:

```ruby
tap "franciscolourenco/tap"
brew "franciscolourenco/tap/anticlamshell", trusted: true, restart_service: :changed
```

`trusted: true` lets Homebrew load the formula from this tap, which it requires for any tap outside the official ones. Installing with the full name, as above, grants the same trust for this one formula.

### From source

```sh
git clone https://github.com/franciscolourenco/anticlamshell.git
cd anticlamshell
./install.sh
```

This builds the binary, copies it to `~/.local/bin/anticlamshell`, and registers a LaunchAgent so it starts now and at every login. Run `./install.sh` again after pulling to upgrade.

To install the binary somewhere else, set `PREFIX` (the binary goes in `$PREFIX/bin`):

```sh
PREFIX="$HOME/tools" ./install.sh
```

## Usage

There is nothing to configure. Close the lid and the Mac sleeps.

Check that it can do its job without putting the Mac to sleep:

```sh
anticlamshell --check
```

Each lid close and open is logged with a timestamp:

| Installed with | Log file |
|---|---|
| Homebrew | `$(brew --prefix)/var/log/anticlamshell.log` |
| `install.sh` | `~/Library/Logs/anticlamshell.log` |

### Pause and resume

To use the Mac with the lid closed for a while, stop the helper, and start it again when you are done.

With Homebrew:

```sh
brew services stop anticlamshell
brew services start anticlamshell
```

Installed from source:

```sh
launchctl bootout gui/$(id -u)/io.github.franciscolourenco.anticlamshell
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/io.github.franciscolourenco.anticlamshell.plist
```

## Uninstall

With Homebrew:

```sh
brew services stop anticlamshell
brew uninstall anticlamshell
```

Installed from source:

```sh
./uninstall.sh
```

Either way this stops the helper and removes the binary and its LaunchAgent.

## Keep-awake tools

`anticlamshell` only acts at the moment the lid closes. It never causes or prevents idle sleep.

| Situation | What happens |
|---|---|
| Lid open, Mac idle | Nothing changes. `anticlamshell` does nothing while the lid is open, so a keep-awake tool such as `caffeinate` keeps the Mac awake exactly as before. |
| Lid closes while a tool is preventing idle sleep | The Mac sleeps. `anticlamshell` asks for sleep the same way choosing Sleep from the Apple menu does, and preventing idle sleep does not block that request. |
| Lid closes while sleep is disabled outright (`sudo pmset disablesleep 1`, or an app's "stay awake with the lid closed" mode) | Not tested. These use a stronger mechanism and may keep the Mac running. |

## Good to know

- **Sleep is not instant, but the display is.** The display goes dark as soon as the lid closes. macOS then takes a few seconds to finish going to sleep; that part is the system's own sleep sequence.
- **It sleeps on every lid close.** It does not check whether an external display is attached. Without one, macOS sleeps on lid close anyway, so the request is redundant but harmless.
- **Tested on little hardware so far.** It has been used on one Apple silicon MacBook Pro running macOS 27 with a Studio Display. Reports from other Macs and macOS versions are welcome.

## Alternatives

- [noclamshell](https://github.com/pirj/noclamshell) is the long-standing tool for this. It is a shell script that checks the lid state on a timer, so there is a delay of up to a few seconds, and a Mac woken with the lid closed is put back to sleep on the next check.
- [lumac](https://github.com/eliorpom-cmd/lumac) is a menu bar app for external-display brightness that also offers event-driven sleep on lid close.

## License

[MIT](LICENSE)
