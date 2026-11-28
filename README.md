# QuickPine

A minimal, quiet desktop shell for [Hyprland](https://hypr.land), built with
[Quickshell](https://quickshell.org). One thin bar across the top; everything
else grows out of it as a panel and tucks back in.

![QuickPine desktop](docs/screenshots/desktop.png)

## What's in it

| Part | What it is |
| --- | --- |
| **Bar** | launcher, workspaces, focused app, now-playing · clock and notifications · tray, clipboard, brightness, volume, Bluetooth, Wi-Fi (with the VPN's country), battery, power |
| **Panels** | calendar + notifications · battery, Wi-Fi and VPN · display, sound and Bluetooth · clipboard history (last 100 copies, text and images) |
| **Sprout** | the launcher: fuzzy search, calculator (`=`), run a command (`>`) |
| **Acorn** | screenshot editor: crop, blur, arrows, boxes, pen, text, numbered steps |
| **Canopy** | wallpapers that move in depth with the cursor (local AI depth models, CPU only) |
| **Brook** | looping video wallpapers |
| **Grove** | the settings app, laid out like GNOME Settings |
| **Lock screen** | the shell's own, with PAM login; locks on idle and on sleep |

Also: notifications with actions and history, a power menu, dark/light mode for
the shell and your apps (GTK, Qt via qt6ct, browsers), night light, a see-through
"glass" mode, a media pill (anything MPRIS), tray menus, and volume/brightness
pop-ups.

![Panels](docs/screenshots/panels.png)

## Requirements

- Arch Linux (or an Arch-based distro) with Hyprland: a `hyprland.lua` (0.55+) or `hyprland.conf` setup
- Quickshell 0.3.2 or newer (`pacman -S quickshell`)

The installer takes care of everything else (NetworkManager, BlueZ, PipeWire,
UPower, brightnessctl, cliphist, hyprsunset, fonts, a polkit agent…) and asks
before the optional parts: Canopy (`python-onnxruntime-cpu`, `qt6-shadertools`),
Brook (`qt6-multimedia-ffmpeg`, `ffmpeg`), `qt6ct`, `satty`, and HyprMod from the AUR.

## Install

```sh
git clone https://github.com/sudomimiick/quickpine.git
cd quickpine
./install.sh
```

or in one go:

```sh
curl -fsSL https://raw.githubusercontent.com/sudomimiick/quickpine/main/install.sh | bash
```

The installer:

1. installs missing packages with `pacman`;
2. enables Bluetooth, power profiles and NetworkManager (it won't switch you away from `iwd` or `systemd-networkd`; it tells you how);
3. copies the shell to `~/.config/quickshell` (an existing one is moved to `quickshell.bak-<date>`);
4. creates `~/Pictures/Wallpapers/{Still,Canopy,Brook}` and copies in the default wallpaper;
5. adds `quickshell.lua` (or `.conf`) next to your Hyprland config: it starts the shell and binds the keys;
6. starts the shell if you're in Hyprland.

Options: `--yes` (no questions), `--no-packages`, `--no-hypr`, `--link` (symlink
to the clone, so `git pull` updates it), `--wallpaper-pack`, `--repo URL`, `--uninstall`.

Remove other bars, notification daemons, wallpaper tools and idle daemons
(waybar, mako, dunst, swaync, hyprpaper, swww, hypridle…) from your autostart;
the installer points them out.

## Keys

| Key | |
| --- | --- |
| `SUPER + Space` | app launcher |
| `SUPER + N` | calendar and notifications |
| `SUPER + W` | battery, Wi-Fi and VPN |
| `SUPER + A` | display, sound and Bluetooth |
| `SUPER + SHIFT + W` | wallpaper picker |
| `SUPER + L` | lock the screen |
| `SUPER + Escape` | power menu |
| `Print` / `SHIFT + Print` / `SUPER + Print` | screenshot: region or window / screen / active window |

Grove (`SUPER + I`), dark/light (`SUPER + SHIFT + T`), glass (`SUPER + SHIFT + G`)
and clipboard (`SUPER + V`) are ready to uncomment in
`~/.config/hypr/quickshell.lua`. `hyprctl globalshortcuts` lists everything the
shell offers.

On the bar: scroll the brightness or volume icon to change it, middle-click
volume to mute and Wi-Fi to turn it off, scroll anywhere else to switch
workspace, right-click the clock for do-not-disturb.

![Wallpaper picker](docs/screenshots/wallpapers.png)

## Wallpapers

Three kinds, each with its own folder (change them in Grove → Wallpaper):

- **Still**: pictures, `~/Pictures/Wallpapers/Still`
- **Canopy**: pictures that move in depth, `~/Pictures/Wallpapers/Canopy`. Depth maps are made once per picture (a few seconds; two models download once, ~280 MB).
- **Brook**: video loops (mp4, webm, mkv, mov), `~/Pictures/Wallpapers/Brook`

A default wallpaper ships in `Wallpapers/Still` and is copied in on install. For
more, the installer can fetch the
[aesthetic-wallpapers](https://github.com/D3Ext/aesthetic-wallpapers) collection
(about 650 MB; `--wallpaper-pack` to accept without asking). Its pictures belong
to their respective owners, so check before reusing them elsewhere.

The shell draws the wallpaper itself, so take hyprpaper / swww out of your
autostart.

## Settings

**Grove** (search "Grove" or "settings" in the launcher) covers the everyday
things; changes apply at once, `Ctrl+Z` undoes them, and they're saved in
`~/.config/quickpine/settings.json`. For Hyprland's own settings use
[HyprMod](https://github.com/BlueManCZ/hyprmod) (`yay -S hyprmod`); Grove links to it.

Everything else is in two files, and Quickshell reloads as you save:

- `common/Config.qml`: behaviour (clock format, workspaces, timeouts, VPN apps…)
- `common/Theme.qml`: looks (colours, sizes, fonts, motion)

**[GUIDE.md](GUIDE.md)** walks through the common changes.

**Proton VPN:** the switch runs `protonvpn connect` / `disconnect`. Sign in once
with `protonvpn signin`.

## Scripting

```sh
qs ipc call drawers toggle network      # centre | network | controls | wallpaper | clipboard
qs ipc call wallpaper next              # previous, random, set <file>, setMode still|canopy|brook
qs ipc call appearance toggleTheme      # dark ↔ light
qs ipc call appearance toggleGlass
qs ipc call nightlight toggle
qs ipc call launcher search "="
qs ipc call screenshot screenIn 5       # after a 5 s countdown
qs ipc call acorn open ~/Pictures/x.png
qs ipc call audio set 40                # up, down, mute, micMute
qs ipc call brightness set 60
qs ipc call lock lock
qs ipc call idle toggleCoffee           # keep the screen awake
qs ipc call grove open
qs ipc show                             # everything else
```

## Updating and removing

Run `./install.sh` again after `git pull` (or install with `--link` and just
pull). Your previous copy is kept as `~/.config/quickshell.bak-<date>`.
`./install.sh --uninstall` removes the shell, restores your previous config and
takes it out of your Hyprland config. Packages stay installed.

## Troubleshooting

- **Nothing shows up**: `qs log` shows what went wrong; `qs -n` starts it by hand.
- **No notifications**: another daemon is running (`pgrep -a 'mako|dunst|swaync'`).
- **Wallpaper doesn't change**: another tool is drawing over it (`pgrep -a 'hyprpaper|swww|swaybg'`).
- **Wi-Fi panel empty**: NetworkManager isn't running (`systemctl status NetworkManager`).
- **No power profile circles**: power-profiles-daemon isn't running (or TLP / auto-cpufreq is in charge).
- **Clipboard panel says cliphist is missing**: `sudo pacman -S cliphist wl-clipboard`.
- **Night light does nothing**: install `hyprsunset` and make sure no other colour-temperature tool is running.
- **Lock screen rejects your password**: it checks `/etc/pam.d/login`; try the same password on a TTY. If the shell crashed while locked, run `hyprctl --instance 0 dispatch exec "qs -n"` from a TTY.
- **Canopy or Brook doesn't move**: `qs ipc call depth status` says why. They only play on an empty workspace.

## License

See [LICENSE](LICENSE).
