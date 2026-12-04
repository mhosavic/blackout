<p align="center"><img src="docs/logo.png" width="128" alt="Blackout icon: a total eclipse"></p>

# Blackout

Black out your Mac screen while it keeps working. One hotkey, one menu bar icon, one command.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/mhosavic/blackout/main/install.sh | bash
```

Apple Silicon, macOS 14 or later, no Xcode tools needed. Blackout updates itself from then on. In a clone of this repository, `./install.sh` does the same. Installing with a coding agent: [AGENTS.md](AGENTS.md) has the steps.

## Features

- **Blacks out the screen** - dims the built-in display to 0%
- **Menu bar icon** - shows at a glance whether blackout is on; its menu shows what the current session did and holds every setting
- **Global hotkey** - `⌃⌥⌘\` toggles from anywhere, and you can change it to any shortcut you like
- **Saved settings** - choose what a session does once; the hotkey, the menu and the command all follow it
- **External monitor aware** - a connected monitor stays lit as your working screen (dimming it too is a setting, requires m1ddc)
- **Notifications where you can see them** - optionally switches the built-in display off while docked, so the external monitor becomes the main display and shows your notifications
- **Smart audio muting** - mutes audio, but leaves it on when an external monitor is in use
- **Prevents sleep** - keeps the Mac awake, even with the lid closed (after one-time `blackout setup-lid`)
- **Locks on lid close** - closing the lid locks the screen while everything keeps running; unlocking ends blackout
- **Restores everything** - brightness, volume and sleep come back exactly as they were; audio you had muted yourself stays muted
- **Updates itself** - checks for a new release once a day; one click in the menu installs it

## Requirements

- macOS 14.0 (Sonoma) or later, Apple Silicon
- Optional: [m1ddc](https://github.com/waydabber/m1ddc) for external monitor support (`brew install m1ddc`)
- To build from source: Xcode Command Line Tools (`xcode-select --install`)

## Installation

The [install line](#install) downloads `Blackout.app` (the menu bar app and the `blackout` command together) from the latest release, and:

- installs it to `~/Applications/Blackout.app`
- links the command at `~/bin/blackout` (add `~/bin` to your `PATH` to use it from a terminal)
- registers a LaunchAgent so the menu bar app starts at login

Running it again replaces the previous install in place.

### From source

```bash
git clone https://github.com/mhosavic/blackout.git
cd blackout
make install
```

`make install` builds a release, assembles the same `Blackout.app` and installs it the same way. Run it again after pulling changes.

### Updates

The menu shows the version you run. Once a day Blackout asks GitHub for the latest release; when it is newer, the menu offers **Update to 2.2** (or whichever version). Choosing it downloads the release, checks it is that version with an intact signature, and installs it the way `install.sh` does: the menu bar icon disappears for a moment and comes back as the new version.

**Check for Updates…** asks right away. From a terminal, `blackout update` does the same check and installs a newer release if there is one.

Blackout is signed ad hoc, not with an Apple Developer ID. That is why it installs with `curl` rather than a downloaded `.app`: macOS refuses to open an app a browser downloaded unless Apple has notarized it (System Settings can still allow it), but it does not mark files fetched with `curl` or by Blackout itself. It needs no privacy permissions, so nothing has to be granted again after an update.

### Enable lid-close sleep prevention (optional, one-time)

```bash
blackout setup-lid
```

macOS puts the Mac to sleep when the lid closes, even with `caffeinate` running — only `sudo pmset -a disablesleep` can override it, and that needs root. This one-time setup asks for your password and writes `/etc/sudoers.d/blackout`, allowing exactly two commands to run without a password:

```
pmset -a disablesleep 1
pmset -a disablesleep 0
```

Nothing else is granted. After setup, every blackout session disables lid-close sleep and restores it when it ends. Without setup, blackout still works; the menu and `blackout status` say the lid setup is missing.

> **Warning:** while blackout is active, closing the lid keeps the Mac fully awake — including in a backpack. Watch for heat and battery drain, and turn blackout off before packing it away.

## The menu bar icon

An open ring means blackout is off; a solid disc with an arc of light (an eclipse) means it is on. Click it for the menu:

```
Blackout is on · since 14:36
Turn Off                                  ⌃⌥⌘\
──────────────────────────────────────────
This session
  Built-in display dimmed (was 62%)
  External display left on
  Audio left on (external display connected)
  Awake with the lid closed
  Won't lock while the external display is on
──────────────────────────────────────────
Settings (apply the next time Blackout turns on)
  Mute audio                              ▸
  Dim the external display too
  Built-in display when docked            ▸
✓ Keep awake with the lid closed
✓ Lock when the lid closes
✓ Show notifications
  Change Hotkey (⌃⌥⌘\)…
──────────────────────────────────────────
Blackout 2.1 · up to date
Check for Updates…
Open Log
Quit Blackout
```

- **This session** says what blackout did when it turned on, and why. The lid-lock line follows the displays connected right now, because that decision is made at the moment the lid closes.
- **Settings** are saved and apply the next time blackout turns on. They are the same settings `blackout config` shows.
- A warning line appears when a setting is on but cannot work (for example the lid setup has not been run).
- **Change Hotkey** opens a small window: press the shortcut you want.
- **Check for Updates…** becomes **Update to …** when a newer release is out (see [Updates](#updates)).
- **Quit Blackout** also stops the hotkey until the next login.

## Settings

| Setting | `blackout config` key | Values | Default |
|---------|----------------------|--------|---------|
| Mute audio | `mute` | `auto` (only without an external display), `always`, `never` | `auto` |
| Dim the external display too | `dim-external` | `on`, `off` | `off` |
| Built-in display when docked | `builtin-off` | `off` (dim it), `on` (turn it off) | `off` |
| Keep awake with the lid closed | `lid` | `on`, `off` | `on` |
| Lock when the lid closes | `lock` | `on`, `off` | `on` |
| Show notifications | `notifications` | `on`, `off` | `on` |

Change them in the menu, or from a terminal:

```bash
blackout config                 # show the settings
blackout config mute never      # change one
```

They live in `~/.blackout/config.json`. A setting changed while blackout is on takes effect the next time it turns on.

### Turning the built-in display off when docked

With the lid open and an external monitor in use, a dimmed built-in display is still the Mac's main display, and macOS shows notification banners on the main display — so they land on a black screen. In the menu, under **Built-in display when docked**, choose "Turn it off" (or run `blackout config builtin-off on`) and blackout switches the built-in display off instead of dimming it. To macOS that looks like a closed lid:

- the external monitor becomes the main display and shows notifications, the Dock and new windows;
- windows that were on the built-in display move to the external one, and macOS moves them back when blackout turns off. This is the price of the mode: macOS cannot send notifications to the external monitor without also moving the windows. If you would rather keep every window where it is, choose "Dim it", the default;
- the keyboard, trackpad, camera and Touch ID keep working.

It only applies while an external monitor is in use, never to the last remaining screen. If you unplug the monitor while blackout is on, the built-in display comes back on, dimmed. It relies on an undocumented macOS call; if a macOS update removes it, blackout dims the display as before and the menu says so. If the built-in display ever stays off, close and reopen the lid.

### Changing the hotkey

The shortcut is `⌃⌥⌘\` (Control + Option + Command + Backslash) until you change it. To pick your own, choose **Change Hotkey** in the menu, or run:

```bash
blackout hotkey            # opens the same window
blackout hotkey default    # back to ⌃⌥⌘\
```

Press the shortcut you want in the window that opens. It needs at least one of ⌘, ⌃ or ⌥, so it cannot swallow ordinary typing. The change takes effect at once and is saved with your settings. Esc cancels, and the window closes by itself after 30 seconds, because the hotkey is switched off while it is open.

## Command line

```bash
blackout            # toggle
blackout on         # turn on (does nothing if already on)
blackout off        # turn off (does nothing if already off)
blackout status     # what is on, the settings, the setup
```

| Command | Description |
|---------|-------------|
| `blackout`, `blackout toggle` | Toggle blackout |
| `blackout on` / `blackout off` | Turn it on or off explicitly; safe to repeat, so good for scripts |
| `blackout status` | Session details, settings, setup checks, menu bar app status and recent log |
| `blackout config [<key> <value>]` | Show the saved settings, or change one |
| `blackout hotkey [default]` | Pick a new global shortcut, or go back to the default |
| `blackout setup-lid` | One-time setup for lid-close sleep prevention |
| `blackout update` | Install the latest release, if it is newer than the one running |
| `blackout install` / `blackout uninstall` | Register or remove the menu bar app (use `make install`) |
| `blackout help` | Show help |

Options override the saved settings for one run:

| Option | Description |
|--------|-------------|
| `-e`, `--dim-external` / `--no-dim-external` | Dim external monitors too, or leave them on |
| `--mute` / `-m`, `--no-mute` | Mute audio, or leave it on |
| `--lid` / `-l`, `--no-lid` | Keep awake with the lid closed, or not |
| `--lock` / `-k`, `--no-lock` | Lock the screen when the lid closes, or not |

An argument blackout does not recognize is an error; it never falls through to a toggle. The older spellings `--install`, `--uninstall`, `--status` and `--setup-lid` still work.

### What happens when blackout turns on

1. Your current brightness and volume are saved
2. The built-in display dims to 0% (or is switched off, when "Built-in display when docked" is set to "Turn it off" and an external monitor is in use)
3. External monitors stay untouched — they remain your working screen (unless "Dim the external display too" is on; requires m1ddc)
4. Audio is muted (left on when an external monitor is in use, unless set to always or never). If you had already muted it yourself, blackout leaves it alone and does not un-mute it afterwards.
5. `caffeinate` prevents idle sleep
6. Lid-close sleep is disabled (if `blackout setup-lid` was run; left alone if sleep was already disabled system-wide)
7. Closing the lid locks the screen immediately — the Mac keeps running, but nobody can open the lid into your session. The decision is made at the moment you close the lid: if an external display is connected and left undimmed, the lock is skipped so docked use keeps working (and the internal screen is re-dimmed when the lid reopens); otherwise it locks, even if the external was unplugged mid-session. Opening the lid onto a lock screen restores brightness so it is readable, and unlocking ends blackout entirely — always, regardless of connected displays.
8. A notification confirms it (unless notifications are off)

A monitor counts as "in use" when macOS lists it and m1ddc can read it. One that is switched off, or a virtual display, is treated as absent, so audio is muted rather than left playing on a dark machine. A monitor that does not answer m1ddc within 2 seconds counts as unreadable. m1ddc is asked only when a setting depends on the answer (audio muting left on automatic, dimming the external display, or turning the built-in off); otherwise a listed monitor is left as it is and reported as left on.

### What happens when it turns off

1. Original brightness is restored
2. External monitor brightness is restored (if it was dimmed)
3. Audio is unmuted and volume restored (if it was muted)
4. Sleep prevention is removed, lid-close sleep re-enabled, and the lid watcher stopped

## How It Works

```
   your hotkey         menu bar icon         $ blackout
        │                    │                    │
        └────────┬───────────┘                    │
                 ▼                                │
      Blackout.app (blackout-menu)                │
      starts at login, runs the CLI ──────────────┤
                                                  ▼
                                     blackout CLI  →  BlackoutCore
                                                  │
                    ┌─────────────────────────────┴──────────────┐
                    ▼                                            ▼
         OFF → turn on:                               ON → turn off:
         • read ~/.blackout/config.json               • restore everything
         • save brightness and volume                   named in the state file
           to ~/.blackout.state                       • stop caffeinate and
         • start caffeinate -d                          the lid watcher
         • disable lid sleep*                         • re-enable lid sleep
         • start the lid watcher
         • dim, mute

         *after one-time 'blackout setup-lid'
```

The menu bar app holds no state of its own: the icon and the menu are drawn from the state and settings files, so they always agree with what the hotkey, the command or the lid watcher did. Only one start or stop runs at a time; a second one fired at the same moment waits and then finds nothing left to do.

## File Locations

| File | Purpose |
|------|---------|
| `~/Applications/Blackout.app` | The menu bar app and the `blackout` command |
| `~/bin/blackout` | Symlink to the command inside the app |
| `~/.blackout/config.json` | Saved settings |
| `~/.blackout.state` | The running session: what to restore, and what it did |
| `~/.blackout/daemon.log` | Menu bar app log, including how long each toggle took |
| `~/.blackout/daemon.pid` | Menu bar app process ID |
| `~/.blackout/lock` | Held while a session starts or ends |
| `~/.blackout/update/` | The last release downloaded by the updater |
| `~/Library/LaunchAgents/com.blackout.daemon.plist` | LaunchAgent that starts the app at login |
| `/etc/sudoers.d/blackout` | Passwordless rule for `pmset disablesleep` (from `blackout setup-lid`) |

## Troubleshooting

### The icon is missing or the hotkey does not work

1. Check the app:
   ```bash
   blackout status
   ```

2. If it is not running, install again with the `curl` line under [Install](#install), or `make install` in the repository.

3. On macOS 26 and later, check System Settings → Menu Bar: the Blackout item can be hidden there.

4. Look at the log: `~/.blackout/daemon.log` (also under **Open Log** in the menu).

### External monitor not dimming

By default a connected monitor is deliberately left on — it's assumed to be
your working screen (e.g. lid closed on a dock). Turn on "Dim the external
display too" (or pass `--dim-external`) to dim it. If that still does nothing:

1. Install m1ddc:
   ```bash
   brew install m1ddc
   ```

2. Verify your monitor supports DDC/CI (most do, but some gaming monitors disable it)

3. Test m1ddc directly:
   ```bash
   m1ddc display list
   m1ddc set luminance 50
   ```

### Screen stays black after a crash

Just run `blackout` again. If a saved session exists — even one whose
caffeinate process died in a crash or reboot — blackout restores from it
instead of re-enabling. If the state file itself was lost:

```bash
# Restore brightness manually
brightness 1.0

# Or use the keyboard: press F2 (or fn+F2) repeatedly
```

### Mac won't sleep after a crash

If blackout crashed while active with lid-sleep prevention on, sleep stays disabled (the setting survives reboots). Check and reset with:

```bash
pmset -g | grep SleepDisabled   # 1 = sleep disabled
sudo pmset -a disablesleep 0
```

### The menu says the lid setup is missing

Run the one-time setup:

```bash
blackout setup-lid
```

### A second `blackout` process is running

That is the session watcher (`blackout --lid-watch`). It exists only while
blackout is active and exits when you turn blackout off — or when you unlock
after a lid close, which ends the session. It runs when "Lock when the lid
closes" is on, and also when the built-in display is switched off, where it
brings the display back if the monitor is unplugged.

### The lock screen is black after opening the lid

Blackout sets brightness to 0%, and it restores it when the lid opens. If that
did not happen, press the brightness-up key — it works at the lock screen — and
report it: the restore is the part of this feature most likely to be defeated by
a macOS change.

### Closing the lid does not lock the screen

If an external display was connected and left undimmed at that moment, the skip
is deliberate — the external is treated as your working screen (the menu says
"Won't lock while the external display is on"), and `blackout -e` locks
instead. Otherwise look at "This session" in the menu or `blackout status`:
"Cannot lock when the lid closes (macOS lock call missing)" means macOS no
longer exposes `SACLockScreenImmediate`, and locking would need another
mechanism.

### Locking manually leaves the screen dark

Locking with ⌃⌘Q (or the screensaver) while blackout is on does not restore
brightness — blackout would otherwise sit lit at the lock screen indefinitely,
since it prevents display sleep. Press the brightness-up key at the lock
screen, or unlock by Touch ID; unlocking ends blackout either way.

## Limitations

Cannot prevent sleep from:
- Closing laptop lid *before* `blackout setup-lid` has been run
- Apple menu → Sleep (greyed out while lid sleep is disabled)
- Low battery
- Thermal emergency

## Development

```bash
make test       # run the test suite (swift run blackout-tests)
make bundle     # build .build/Blackout.app without installing it
make install    # build and install
make icon       # redraw the app icon after changing scripts/make-icon.swift
make release VERSION=2.2   # publish a release
```

`make release` runs `scripts/release.sh`: from a clean `main` in sync with GitHub, it sets the version in `Resources/Info.plist`, runs the tests, builds the bundle, commits "Release 2.2" with the tag `v2.2`, pushes both and publishes `Blackout.zip` as a GitHub release, with the commits since the previous release as its notes. It needs the GitHub CLI (`gh`), logged in. Every release names its zip `Blackout.zip`, so `releases/latest/download/Blackout.zip` always serves the newest; installed copies find it through `BlackoutReleaseFeed` in `Info.plist`.

Code is organized as a `BlackoutCore` library holding all the logic, with two
thin executables on top: `blackout` (the CLI) and `blackout-menu` (the menu
bar app). Session logic talks to the Mac through one protocol,
`SystemControls`, so the tests run it against a recording fake instead of a
real display, speaker and lid.

Tests use [Swift Testing](https://developer.apple.com/documentation/testing) via the
dedicated `blackout-tests` runner, because `swift test` cannot execute Swift
Testing bundles with Command Line Tools alone (no full Xcode required this way).

## Uninstall

```bash
blackout uninstall    # removes the app, the command and the LaunchAgent; keeps your settings
./uninstall.sh        # removes everything, including settings and the sudo rule
```

Without a copy of the repository, run `uninstall.sh` straight from GitHub:

```bash
curl -fsSL https://raw.githubusercontent.com/mhosavic/blackout/main/uninstall.sh | bash
```

Both turn blackout off first if it is on.

## License

MIT
