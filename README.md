# Pinecone

A minimal, quiet desktop shell for [Hyprland](https://hypr.land), built with
[Quickshell](https://quickshell.org). One thin bar across the top; everything
else grows out of it as a panel and tucks back in. Its parts: **Sprout** (the
launcher), **Acorn** (the screenshot editor), **Canopy** and **Brook** (the moving
wallpapers), and **Grove** (the settings).

- **Bar** — launcher, 5 workspaces, the focused app and what's playing · clock, notifications, date · tray, clipboard, brightness, volume, Bluetooth, Wi-Fi (with the VPN's country), battery, power
- **Media pill** beside the app name while something plays (Spotify, browsers, mpv — anything MPRIS), and for 10 minutes after it pauses: click to play/pause, right-click for next, middle-click for previous, scroll to skip
- **Clipboard history** (the clipboard icon): your last 100 copies, text and pictures. Click one to copy it again (it moves to the top); the bin beside each removes it; "Clear all" empties it
- **Tray menus** drawn by the shell, with a **Close** item at the bottom of every app's menu
- **Calendar + notifications** under the clock: do-not-disturb, history, clear all
- **Battery + Wi-Fi + VPN** panel: battery and power profile (three circles), Wi-Fi networks (join, forget, passwords typed in place), Ethernet, one switch per VPN — NetworkManager profiles and VPN apps like Proton VPN. The bar shows `󰤨 │ India` while a VPN is on
- **Display + sound + Bluetooth** panel: brightness and Hyprland's display scale, volume, microphone and outputs, Bluetooth devices (right-click one to forget it; "Pair again" when one won't reconnect)
- **Wallpaper picker** (SUPER+SHIFT+W): your wallpapers on an endless strip; Enter opens the screen down the middle onto the new one. Three kinds, each with its own folder: **Still** pictures (`~/Pictures/Wallpapers/Still`), **Canopy**, **Brook**
- **Canopy**: your own pictures, moving in depth with the cursor (the view swings round the subject: the world behind it shifts, the subject barely moves), on empty workspaces. Two small local AI models, run once per picture on the CPU, find how far everything is (Depth Anything V2) and the subject's outline (IS-Net). Folder: `~/Pictures/Wallpapers/Canopy`
- **Brook**: ready-made video loops (mp4, webm, mkv, mov), muted, playing on empty workspaces. Folder: `~/Pictures/Wallpapers/Brook`
- **Glass**: the bar and panels go see-through with Canopy and Brook, or whenever you flip the Glass chip
- **Dark or light** for the shell and your apps (GTK, Qt through qt6ct, browsers) and Hyprland's borders: a chip in the controls panel, or automatic by time of day
- **Night light**: warmer colours in the evening (hyprsunset) — on, off or automatic, with its own warmth; a chip in the controls panel
- **Lock screen and idle**: locks after a while away (never while a video plays or something is fullscreen), the screen goes off a minute later, and it locks when the laptop sleeps. The password is your login one (PAM). **Coffee mode** (the cup in the notifications panel) keeps it all awake
- **Grove**, the settings app (in the launcher), laid out like GNOME Settings: scroll and animation speed, the size of everything, wallpaper and Canopy's motion, dark/light and night light, glass, the bar and clock, default apps, notifications, the launcher, screenshots, sound, the lock screen and idle, and the power menu. Changes apply at once; Ctrl+Z undoes them. Hyprland's own settings are [HyprMod](https://github.com/BlueManCZ/hyprmod)'s job: Grove opens it
- **Default apps** (Grove → Default Apps): which app opens links, folders, text and code, Markdown, PDFs, archives, pictures, videos and music — any app can be picked, and changed again any time
- **A terminal to match** (optional): Alacritty in Pinecone's colours (following dark/light), zsh with menu completion, suggestions as you type, syntax colours and history search, fzf and zoxide, and a Starship prompt — `terminal/setup.sh`
- **Volume / brightness pop-up** that drops out of the bar whenever either changes
- **App launcher** with fuzzy search, a calculator (`=`), run-a-command (`>`) and launch history
- **Notifications** with actions, images and history: click one to open it (Firefox jumps to the tab that sent it), right-click to close it
- **Screenshots**: region / window / screen, copy, save; click the notification to edit it in **Acorn** (crop, blur, pixelate, arrows, boxes, circles, pen, highlighter, text, numbered steps, undo/redo, copy, save)
- **Power menu** with a small spinning companion (bring your own picture or GIF)

Monochrome with a few soft colours: lavender for "active", blue for connected,
amber and rose when something needs you.

<img width="3840" height="2160" alt="Screenshot_20261020_174634" src="https://github.com/user-attachments/assets/2d9b2e82-c821-40c2-a490-1423fdbb7789" />


To change how it looks or behaves — colours, sizes, the chibi, the bar's
height, keys, wallpapers — see **[GUIDE.md](GUIDE.md)**.

## Requirements

- Arch Linux (or an Arch-based distro) with Hyprland — a `hyprland.lua` (0.55+) or a `hyprland.conf` setup
- Quickshell 0.3.2 or newer (`pacman -S quickshell`)

Everything else is installed for you: NetworkManager, BlueZ, PipeWire, UPower,
power-profiles-daemon, brightnessctl, cliphist (clipboard history), hyprsunset
(night light), libvips, the JetBrains Mono Nerd Font and a polkit agent. It also
offers python-onnxruntime-cpu and qt6-shadertools for Canopy, qt6-multimedia-ffmpeg
and ffmpeg for Brook, satty, qt6ct (Qt apps follow dark/light) and — if you have
yay or paru — [HyprMod](https://github.com/BlueManCZ/hyprmod) from the AUR. The
lock screen is the shell's own, so hyprlock and hypridle aren't needed.

## Install

From the release tarball:

```sh
tar -xf PineConeShell.tar
cd PineConeShell
./install.sh
```

From git:

```sh
git clone https://github.com/sudomimiick/PineConeShell.git
cd PineConeShell
./install.sh
```

or in one go:

```sh
curl -fsSL https://raw.githubusercontent.com/sudomimiick/PineConeShell/main/install.sh | bash
```

The installer asks before anything big. It:

1. installs the missing packages with `pacman` (and HyprMod with your AUR helper, if you say yes);
2. turns on Bluetooth and power profiles, and NetworkManager if nothing else manages your network (if `iwd`/`systemd-networkd` does, it tells you how to switch instead of cutting you off);
3. copies the shell to `~/.config/quickshell` — an existing one is moved to `~/.config/quickshell.bak-<date>` — makes `~/Pictures/Wallpapers/Still`, `Brook` and `Canopy`, and copies in anything you put in this folder's `Wallpapers/` folders (it never overwrites a file);
4. puts `quickshell.lua` (or `quickshell.conf`) next to your Hyprland config and loads it from there — it starts the shell and binds the keys below. If your config already mentions Quickshell it's left alone;
5. if you say yes, sets up the terminal (`terminal/setup.sh`: Alacritty, zsh, Starship; your old files are kept as `.bak-<date>`, your bash aliases move to `~/.zshrc.local`);
6. starts the shell if you're in Hyprland right now.

Options: `--yes` (no questions), `--no-packages`, `--no-hypr`, `--link` (symlink to the clone, so `git pull` updates it), `--repo URL`, `--uninstall`.

Take other bars, notification daemons, wallpaper tools and idle/lock daemons
(waybar, mako, dunst, swaync, hyprpaper, swww, hypridle, swayidle…) out of your
autostart — the installer points them out.

## Keys

| Key | |
| --- | --- |
| `SUPER + D` | app launcher |
| `SUPER + N` | calendar and notifications |
| `SUPER + W` | battery, Wi-Fi and VPN |
| `SUPER + A` | display, sound and Bluetooth |
| `SUPER + SHIFT + W` | wallpaper picker |
| `SUPER + L` | lock the screen |
| `SUPER + Escape` | power menu |
| `Print` / `SHIFT + Print` / `SUPER + Print` | screenshot: region (or click a window) / screen / active window |

More are ready to uncomment in that file: Grove (`SUPER + I`), dark/light
(`SUPER + SHIFT + T`), glass (`SUPER + SHIFT + G`) and clipboard history
(`SUPER + V`, which Hyprland's default config uses for floating).
Change them in `~/.config/hypr/quickshell.lua`; `hyprctl globalshortcuts` lists
everything the shell offers. The volume and brightness keys keep working however
you bind them — the pop-up appears either way.

**On the bar:** scroll on the brightness or volume icon to change it,
middle-click the volume icon to mute and the Wi-Fi icon to turn Wi-Fi off, scroll
anywhere else to switch workspace, right-click the clock for do-not-disturb. With
a panel open, hovering another icon swaps to its panel; clicking anywhere else
closes it.

**In the wallpaper picker:** ← → (scroll, or drag the strip) to choose — it goes round, so the first comes after the last — Enter or a click to set
it, Esc to close.

<img width="3840" height="2160" alt="Screenshot_20261020_175942" src="https://github.com/user-attachments/assets/b650308e-49c2-4fa0-81f1-c365374e2cef" />

## Settings

**Grove** (type "Grove" or "settings" in the launcher) changes the everyday
things without editing anything: scroll and animation speed and the size of
everything, the wallpaper and how Canopy moves, dark/light,
night light, glass, the bar and clock (and its media and clipboard icons),
default apps, notifications, the launcher, screenshots, sound, the lock screen
and idle times, and the power menu. Changes apply at once (Ctrl+Z undoes them) and are kept in
`~/.config/pinecone/settings.json`.

For Hyprland's own settings (windows, animations, keyboard shortcuts, monitors,
mouse and touchpad) use [HyprMod](https://github.com/BlueManCZ/hyprmod)
(`yay -S hyprmod`); Grove's Hyprland page opens it.

Two files hold everything else:

- `~/.config/quickshell/common/Config.qml` — behaviour: clock format, workspaces,
  notification timeouts, launcher, screenshots, VPN apps, wallpapers, the pop-up…
- `~/.config/quickshell/common/Theme.qml` — looks: colours, sizes, fonts, motion.

Quickshell reloads as you save. **[GUIDE.md](GUIDE.md)** walks through the common changes.

### Proton VPN

The switch runs the official Proton VPN command-line app: `protonvpn connect` /
`protonvpn disconnect`. Sign in once in a terminal with `protonvpn signin`. The
button next to the switch opens the Proton app if you have it (`protonvpn-app`).

### Wallpapers

Put pictures in `~/Pictures/Wallpapers/Still`, depth ones in `…/Canopy` and video
loops in `…/Brook` (Grove → Wallpaper changes the folders).
The shell draws the wallpaper itself — that's what makes the transition possible —
so take hyprpaper / swww out of your autostart. To keep one of those instead, set
`wallpaper.draw: false` and have `wallpaper.onChange` run it.

### Display scale

The slider in the display panel sets Hyprland's scale for the screen you're on,
offering only scales Hyprland takes as they are. It applies when you let go and is
remembered per monitor; "Reset scale" goes back to your Hyprland config.

## Scripting it

```sh
qs ipc call drawers toggle network      # centre | network | controls | wallpaper
qs ipc call wallpaper next              # also: previous, random, set <file>, rescan, toggleMode, setMode still|canopy|brook
qs ipc call appearance toggleGlass      # also: setGlass on | off | auto
qs ipc call depth status                # Canopy; also: prepare (retry)
qs ipc call launcher search "="         # straight into the calculator
qs ipc call screenshot screenIn 5       # after a 5 s countdown
qs ipc call acorn open ~/Pictures/x.png # edit any picture in Acorn
qs ipc call notifs toggleDnd
qs ipc call audio set 40                # also: up, down, mute, micMute
qs ipc call brightness set 60           # also: up, down
qs ipc call display set 1.25            # also: options, reset
qs ipc call session toggle
qs ipc call lock lock                   # also: isLocked
qs ipc call idle toggleCoffee           # keep the screen awake; also: setCoffee true|false
qs ipc call appearance toggleTheme      # dark ↔ light
qs ipc call nightlight toggle
qs ipc call clipboard toggle            # open the history; also: wipe
qs ipc call grove open                  # the settings; also: openPage appearance
qs ipc show                             # everything else
```

## Updating and removing

Run `./install.sh` again after `git pull` (or install with `--link` and just pull).
Your previous copy is kept as `~/.config/quickshell.bak-<date>`, so carry any
changes you made to `Config.qml` / `Theme.qml` across — or better, make them in the
repo and commit them.

`./install.sh --uninstall` removes the shell, puts your previous config back and
takes it out of your Hyprland config. Packages stay installed.

## Troubleshooting

- **Nothing shows up** — `qs log` shows what went wrong; `qs -n` starts it by hand.
- **No notifications** — another notification daemon is running (`pgrep -a 'mako|dunst|swaync'`).
- **The wallpaper doesn't change** — another wallpaper tool is drawing over it (`pgrep -a 'hyprpaper|swww|swaybg'`).
- **The Wi-Fi panel is empty** — NetworkManager isn't running: `systemctl status NetworkManager`.
- **No power profile circles** — power-profiles-daemon isn't running (or TLP / auto-cpufreq is in charge).
- **No brightness icon** — no backlight under `/sys/class/backlight` (most desktops).
- **The clipboard panel says cliphist is missing** — `sudo pacman -S cliphist wl-clipboard`; history starts with your next copy.
- **Night light does nothing** — `sudo pacman -S hyprsunset`, and make sure nothing else (another hyprsunset, gammastep, wlsunset) is running.
- **Close in a tray menu doesn't close the app** — some apps only hide to the tray when asked; quit them from their own menu.
- **The lock screen won't take your password** — it checks it with `/etc/pam.d/login`, like a TTY login; try the same password on a TTY (Ctrl+Alt+F3). If the shell itself crashed while locked, Hyprland shows its "lock crashed" screen: from a TTY run `hyprctl --instance 0 dispatch exec "qs -n"` and the lock screen comes back.
- **Canopy doesn't move** — `qs ipc call depth status` says why; it only moves on a workspace with no windows (or only Alacritty). Brook plays on the same terms.
