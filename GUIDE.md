# Changing Pinecone — a guide for future you

Everything here is a small edit to a text file. Quickshell watches its files and
reloads the moment you save, so you see each change straight away.

---

## Before you start

**Where to edit.** The running copy lives in `~/.config/quickshell`. The copy you
keep on GitHub is your clone of the repo. Pick one way of working:

- **Edit the repo, keep it linked** (recommended). Run `./install.sh --link` once.
  `~/.config/quickshell` then *is* your clone, so every edit is live and ready to
  commit:
  ```sh
  cd ~/path/to/your/clone
  git add -A && git commit -m "lavender → teal" && git push
  ```
- **Edit `~/.config/quickshell` directly**, then copy the files you changed back
  into the repo before you commit.

**If something breaks.** A typo usually means the shell vanishes or stops
updating. Then:

- `qs log` shows the error. The first `ERROR` line names the file and line number.
- Undo your last edit, or `git checkout -- <file>` in the repo.
- `qs kill; qs -d -n` restarts the shell by hand.

**Sizes are in rem.** Most sizes are written like `Theme.rem(2.75)`. 1 rem is a
13 px font (adjusted per screen). So `2.75` means "2.75 × the text size". Nudge
these numbers by small steps, like 0.1–0.3 at a time.

**Colours** are hex: `"#b4a7e0"`. With transparency it's `"#AARRGGBB"`, so
`"#12ffffff"` is white at 7 %.

---

## The two files you'll use most

| File | What's in it |
| --- | --- |
| `common/Config.qml` | behaviour: clock format, workspaces, timeouts, wallpapers, VPN apps, power menu commands, … |
| `common/Theme.qml` | looks: colours, fonts, sizes, corner radii, animation speeds |

Every setting has a comment next to it. The rest of this guide is recipes.

Many of them are in **Grove** too, the settings app (launcher → "Grove"). What
you set there goes in `~/.config/pinecone/settings.json` and wins over
Config.qml's value; the ↺ button on a row in Grove (or deleting the line) goes
back to Config.qml's. Hyprland's own settings: HyprMod (`yay -S hyprmod`).

---

## Colours — `common/Theme.qml`, `colors`

| Name | Used for |
| --- | --- |
| `frame` | the bar and everything that grows out of it (panels, power menu, pop-up) |
| `surface`, `raised` | cards in panels; hover, chips and slider tracks |
| `base`, `overlay` | floating glass: notification popups, launcher, screenshot chips |
| `border` | hairlines |
| `text`, `subtext`, `faint` | main text, secondary text, quiet text |
| `ink` | text on a coloured fill (the active workspace, a switch that's on) |
| `accent` | **the one colour**: active workspace, today, switches, sliders, selection rings, the launcher logo |
| `blue` | connected Wi-Fi and Bluetooth |
| `green` | a VPN that's on |
| `warn`, `critical` | amber (battery low) and rose (battery very low, critical notifications, the power button) |

**A different accent**, e.g. soft teal:
```qml
readonly property color accent: "#8fc7c1"
```
Keep accents light and slightly greyed, as `ink` (near-black) sits on top of them.

**A whole new scheme**: change `frame`, `surface`, `raised` and the three text
colours together, then `accent`. Lighter `frame` colours need darker text.

**Notification cards in each app's own colour**: `Config.notifications.appColors: true`.

---

## Fonts — `common/Theme.qml`, `font.family`

It must be a **Nerd Font**, because every icon is a character from it. For example:
```qml
readonly property string family: "JetBrainsMono Nerd Font Propo"
```
Install another with pacman (e.g. `ttf-firacode-nerd`), then use its name exactly
as `fc-list | grep -i nerd` shows it. The "Propo" variants keep icons from
looking cramped.

---

## Sizes

| To change… | Edit |
| --- | --- |
| the bar's height | `Config.bar.height` (rem, now 2.75) |
| icons and text on the bar *and* in its panels, all at once | `Config.bar.scale` (1.1 = 10 % bigger) |
| just the bar's icons / text | `Theme.ui.icon`, `Theme.ui.text` (and `small`, `tiny`, `title`) |
| space between bar icons | `Theme.ui.cell`: every icon sits centred in a square this big |
| Wi-Fi/battery and display/sound panel width | `implicitWidth: Theme.rem(22 …)` at the top of `modules/frame/panels/NetworkPanel.qml` / `ControlsPanel.qml` |
| calendar + notifications panel | `Calendar.qml` → `cell` (day size); `CentrePanel.qml` → `listWidth`, `maxListHeight` |
| wallpaper picker | `WallpaperPanel.qml` → `implicitWidth` (share of the screen: `0.64`, cap `78` rem) and `thumbH` (card height) |
| Wi-Fi rows before the list scrolls | `Config.network.maxNetworks` |
| power menu width | `Config.session.width` (share of the screen, never more than ⅕) |
| everything in the whole shell | Grove → General → Size, i.e. `Config.scaling.userScale` |
| Hyprland's own scale (apps too) | the Scale slider in the display panel |

---

## Shapes

- **Rounded corners**: `Theme.radius` (`sm`, `md`, `lg`).
- **The curves where a panel meets the bar**: `Config.bar.ears` (false = square joins).
- **Rounded screen corners under the bar**: `Config.bar.corners: true` (and `cornerRadius`).

---

## Speed of animations — `common/Theme.qml`, `anim`

- **All at once**: Grove → General → Animations (Relaxed · Normal · Quick · Off),
  which is `Config.general.animations`, a multiplier on every UI animation.
- `fast` 150 / `normal` 260 / `slow` 420 ms are the designed lengths, used everywhere
  (`Theme.ms(220)` for a one-off length that follows the multiplier too).
- **Scrolling**: Grove → General → Scroll speed (`Config.general.scrollSpeed`). The
  base distances are in `widgets/Scroller.qml`: `step` per mouse-wheel notch, `swipe`
  for touchpads.
- **Wallpaper change**: `Config.wallpaper.duration`, and `transition`: `"split"` · `"fade"` · `"none"`.
- **Power menu slide**: in `modules/frame/SessionPanel.qml`, `inAnim` (220) and `outAnim` (150).
- **Volume/brightness pop-up**: how long it stays is `Config.osd.timeout`. Turn it off with `Config.osd.enabled: false`.

---

## The chibi (power menu)

- **Use your own picture or GIF**: `Config.session.avatar: "~/Pictures/me.gif"`.
  With an animated GIF, set `Config.session.spin: "none"` so it isn't also spun.
- **How it moves**: `Config.session.spin`: `"twirl"` (spins on the spot) · `"turn"` · `"bob"` · `"none"`.
- **Its size**: in `modules/frame/SessionPanel.qml`, find the `Avatar` block:
  `width: Math.min(content.width * 0.85, Theme.rem(13))`. Raise `13` for bigger.
- **Recolour the built-in one**: open `assets/chibi.svg` in a text editor and swap the hex codes:

  | Part | Colours |
  | --- | --- |
  | hair (top → bottom) | `#b5a7e1` → `#8172bb` |
  | hoodie | `#9cb2d8` → `#647ead`, pocket `#5b75a5`, strings `#e4e9f3` |
  | skin, paws | `#f7ede5` → `#e9d5c8`, `#efdfd4` |
  | eyes (top → bottom) | `#29233f`, `#4f4783`, `#9fd0c9` |
  | inner ears, cheeks, mouth | `#e2b6c6`, `#e49cb0`, `#7d4b58` |
  | star clip | `#ecd8a2` with outline `#c7a361` |

  `assets/chibi-mono.svg` is a grey version: point `avatar` at it to use it.
- **Replace it entirely**: drop any SVG/PNG over `assets/chibi.svg`. A roughly
  square, see-through-background picture looks best.

---

## The power menu

- **Commands**: `Config.session` → `lock`, `suspend`, `reboot`, `poweroff`.
- **Add Hibernate**: `hibernate: ["systemctl", "hibernate"]`.
- **Labels, icons, keys, order**: the `actions` list in `services/Session.qml`.
  Each line is `{ id, label, glyph, key }`. Reorder the lines to reorder the menu.

---

## The bar

- **Clock / date**: `Config.bar.timeFormat` / `dateFormat` (Qt format).
  `"HH:mm"` = 24-hour, `"hh:mm AP"` = 12-hour, `"ddd dd MMM"` = Mon 19 Oct,
  `"dddd, d MMMM"` = Monday, 19 October.
- **Number of workspaces always shown**: `Config.bar.workspaces`.
- **Text when nothing's focused**: `Config.bar.windowFallback`.
- **Media pill**: `Config.bar.media` (Grove → Bar). How long it stays after you
  pause: `mediaRecent` (seconds, 600). It shows the player that's playing, else the
  one that played last. Its look: `modules/frame/MediaPill.qml` (`maxWidth` caps
  the title). What counts as a player: anything on MPRIS — `playerctl -l` lists them.
- **Clipboard icon**: `Config.bar.clipboard` (Grove → Bar). Off also stops the
  history being recorded.
- **Battery number**: `Config.bar.batteryPercent`. **Tray**: `Config.bar.tray`.
- **Hovering an icon swaps open panels**: `Config.bar.hoverSwitch`.
- **Reorder the right-hand icons**: in `modules/frame/Bar.qml`, the `── right ──`
  section lists them left to right. Each icon is a `BarIcon { … }` block inside a
  `BarButton` (one button = one panel). Move a block up or down to move the icon.

---

## Keys — `~/.config/hypr/quickshell.lua`

Change the key in any `hl.bind(...)` line. The names the shell offers:

| Name | Does |
| --- | --- |
| `quickshell:launcher` | app launcher |
| `quickshell:notifications` | calendar and notifications |
| `quickshell:network` | battery, Wi-Fi and VPN panel |
| `quickshell:controls` | display, sound and Bluetooth panel |
| `quickshell:wallpaper` | wallpaper picker |
| `quickshell:session` | power menu |
| `quickshell:lock` | lock the screen |
| `quickshell:grove` | Grove, the settings |
| `quickshell:theme` | dark ↔ light |
| `quickshell:glass` | see-through bar on/off |
| `quickshell:clipboard` | clipboard history |
| `quickshell:volumeUp` / `volumeDown` / `volumeMute` / `micMute` | volume keys, through the shell |
| `quickshell:brightnessUp` / `brightnessDown` | brightness keys, through the shell |

Screenshots are commands rather than names: `qs ipc call screenshot region`
(or `screen`, `window`, `screenIn 5`).

> If `hyprland.lua` already had Quickshell lines when you installed, the installer
> left it alone. Then these binds live in your own `hyprland.lua` instead. Also add
> this line there, so the bar and wallpaper appear without Hyprland's open animation:
> `hl.layer_rule({ match = { namespace = "^qs-" }, no_anim = true })`

---

## Wallpapers — `Config.wallpaper`

- **Folder**: `directory` (searched 3 levels deep). `qs ipc call wallpaper rescan` picks up new files at once; opening the picker also rescans.
- **Transition**: `transition` and `duration` (see *Speed* above).
- **Run something on every change**: `onChange`, where `%f` is the picture, e.g.
  `["matugen", "image", "%f"]` for a matching colour scheme.
- **Keep hyprpaper / swww instead**: `draw: false`, and put
  `["swww", "img", "%f"]` in `onChange`.
- **Thumbnails** are cached in `~/.cache/quickshell/…/wallpapers`. Delete that
  folder to rebuild them. `thumbnailSize` sets their size.
- **On a new machine**: put files in the repo's (or tarball's) `Wallpapers/Still`, `Brook` and
  `Canopy` folders before running `./install.sh`; it copies them into the same
  folders under `~/Pictures/Wallpapers` (never overwriting).
- **Still · Canopy · Brook**: the three chips in the picker (or
  `qs ipc call wallpaper setMode still|canopy|brook`). Each has its own folder:
  Still is `directory` (`~/Pictures/Wallpapers/Still`), Canopy is
  `canopyDirectory` (`…/Canopy`), Brook is `brookDirectory` (`…/Brook`). Switching
  goes back to the wallpaper you last had in that kind.
- **Brook** plays video loops (mp4, webm, mkv, mov) muted, on the same terms as
  Canopy moves (an empty workspace, or only `depth.apps`); otherwise it holds its
  frame. It needs `qt6-multimedia-ffmpeg` (the player) and `ffmpeg` (thumbnails, and
  the still frame the split transition uses). For hardware decoding on Intel
  graphics, `intel-media-driver`.
- **Canopy** moves in depth with the cursor: the view swings
  round the subject, so the world behind it shifts with the cursor, nearer things
  a little against it, and the subject barely moves (as in NextKde). It only
  moves on a workspace with no windows, or only windows from `depth.apps`
  (Alacritty), and never under a fullscreen window; otherwise it eases back to a
  still picture and costs nothing. Tune it in `Config.wallpaper.depth`:
  `swing` (degrees; how far), `vertical`, `subjectMove`, `zoom`, `smoothing` (how
  softly it follows), `sensitivity`, `invert`, `idle: "centre"` (drift back when the
  cursor rests), `apps`.
- **Its depth layers** are made by `scripts/depth.py` the first time you set a
  picture in Canopy (a few seconds; the picker shows how it's going). It needs
  `python-onnxruntime-cpu`. Two models download once to `~/.cache/quickshell/models`:
  Depth Anything V2 (~99 MB, how far everything is) and IS-Net (~179 MB, the
  subject's outline, down to strands of hair; `separator: false` skips it and cuts
  by depth alone). Results go to `~/.cache/quickshell/depth`. To make
  them all ahead of time and look at them:
  `python ~/.config/quickshell/scripts/depth.py --preview --all ~/Pictures/Wallpapers/Canopy`
  then open the `preview.jpg` in each folder (picture · depth · near part · fill).
  `qs ipc call depth status` says what it's doing; `qs ipc call depth prepare` retries.
- **Its shader** (`modules/wallpaper/shaders/depth.frag`) is compiled to
  `depth.frag.qsb` by `scripts/build-shaders.sh`, which needs `qt6-shadertools`. The
  installer and the shell run it for you; run it yourself after editing the `.frag`.
- **Glass** (see-through bar, panels, power menu, pop-up and launcher): on by itself
  with Canopy and Brook; flip it any time with the Glass chip in the display panel
  (SUPER+A), `qs ipc call appearance toggleGlass`, or a key bound to
  `quickshell:glass`. `glass` sets how solid they stay (`1` = not at all). For blur
  behind them, uncomment the `blur` layer rule in `~/.config/hypr/quickshell.lua`, and
  keep its `ignore_alpha` below `glass`.

---

## Dark and light — `Config.appearance`

- **Mode**: `style` — `"dark"`, `"light"` or `"auto"` (light from `lightFrom` until
  `lightUntil`). Also the Light/Dark chip in the controls panel (SUPER+A), Grove →
  Appearance, or `qs ipc call appearance setTheme light`.
- **The light colours** are the second value in each `root.light ? light : dark`
  line in `common/Theme.qml`. Change a colour in both if you want it everywhere.
- **What follows along**: `scripts/theme.sh` does the work. It sets GNOME's
  `color-scheme` (GTK 4, browsers, Electron), swaps your GTK and icon theme to their
  `-dark` twin if one exists, points qt6ct/qt5ct at a light or dark palette, and
  recolours Hyprland's borders. `apps: false` leaves your apps alone; `borders:
  false` leaves the borders alone. The border colours are in `applyTheme()` in
  `services/Appearance.qml` (light first, then dark).
- **Qt apps** follow only through qt6ct: install `qt6ct` and uncomment the
  `QT_QPA_PLATFORMTHEME` line in `~/.config/hypr/quickshell.lua` (then log out and in).

---

## Night light — `Config.appearance`

- `nightLight`: `"off"`, `"on"` or `"auto"` (from `nightFrom` until `nightUntil`).
- `nightTemp`: kelvin; lower is warmer. 6500 is no change, 4000 is gentle, 3000 is
  strong. Also Grove → Appearance → Night light, the moon chip in the controls panel,
  or `qs ipc call nightlight toggle`.
- The shell runs `hyprsunset --temperature <nightTemp>` itself and stops it when the
  night light goes off. Don't also start hyprsunset (or gammastep/wlsunset) from your
  Hyprland config — they'd fight over the screen's colours.

---

## Lock screen and idle — `Config.idle`

- `lockAfter`: seconds of no input before it locks (0 = never). It never locks while
  a video or music plays (apps that hold an idle inhibitor: browsers, mpv) or while
  something is fullscreen.
- `screenOffAfter`: seconds after locking before the screen goes off (0 = never).
- `lockBeforeSleep`: lock when the laptop sleeps (lid, power menu, `systemctl suspend`).
- `pam`: which `/etc/pam.d/` file checks the password (`login`, like a TTY login).
- **Coffee mode** (the cup next to the bell in the notifications panel, or
  `qs ipc call idle toggleCoffee`) keeps it all awake; the bell on the bar turns into
  a cup while it's on.
- **The look** is `modules/lock/LockSurface.qml`: the blur (`blurMax`, `blur`) is
  near the top, then the dimming, the clock and the password pill.
- **Use hyprlock instead**: `Config.session.lock: ["hyprlock"]` makes the power
  menu's Lock run it. SUPER+L, idle and sleep still use the shell's own lock; to
  hand all of it over, set `lockAfter: 0` and `lockBeforeSleep: false`, bind SUPER+L
  to hyprlock yourself and run hypridle.

---

## Clipboard history — `services/Clipboard.qml`

- It's [cliphist](https://github.com/sentriz/cliphist): the shell runs
  `wl-paste --watch cliphist store` for text and pictures while the clipboard icon is
  on, so don't also start that from your Hyprland config (every copy would be saved
  twice).
- **How many it shows**: the `"100"` in the `lister` command in `Clipboard.qml`.
  How many cliphist keeps (750 by default): add `"-max-items", "200"` before
  `"store"` in the two `wl-paste` commands there.
- **Forget everything**: "Clear all" in the panel, or `qs ipc call clipboard wipe`.
- **Passwords**: recent cliphist skips copies an app marks as sensitive (KeePassXC
  does). Others land in the history like any copy — delete them with the bin.
- Pictures are shown from a small cache in Quickshell's cache folder (`…/clipboard`).

---

## Tray menus

- Right-click a tray icon for its menu; the shell draws it (`modules/frame/TrayMenu.qml`).
  The **Close** item at the bottom asks the app to quit (`scripts/tray-close.sh`
  finds its process through D-Bus and sends it SIGTERM — the polite "please quit").
- Some apps only hide to the tray on SIGTERM-like requests or restart themselves;
  quit those from their own menu.

---

## Default apps — Grove → Default Apps

- Each row is a kind of file or link; click it to pick an app. The list shows the
  apps that say they open that kind; **Other app…** lists every app in the launcher.
- What it changes is `~/.config/mimeapps.list` (through `gio mime`), the file
  `xdg-open`, browsers, file managers and the launcher all go by. Editing that file
  by hand works too; Grove reads it fresh each time you open the page.
- **Which file types make up each kind**: the `types()` list in
  `scripts/default-apps.sh` (main type first). Add a type there and it's included
  the next time you pick an app for that kind.
- **An app you installed yourself** (in `~/.local/share/applications`) doesn't show
  in the short list until `update-desktop-database ~/.local/share/applications`; it's
  always under Other app….
- If a choice doesn't stick, look for `~/.config/hyprland-mimeapps.list`: that file
  wins over `mimeapps.list` under Hyprland.

---

## The terminal — `terminal/` in the repo

`terminal/setup.sh` (or yes to the question in `install.sh`) sets up Alacritty, zsh
and Starship. Run it again any time to put the repo's versions back; whatever it
replaces is kept as `<file>.bak-<date>`.

| File | What's in it |
| --- | --- |
| `~/.zshrc` | history, completion, keys, the tools below. **Don't edit it** — put your own things in `~/.zshrc.local` |
| `~/.zshrc.local` | yours: aliases, `export`s, PATH. It starts with what was in your `.bashrc` |
| `~/.config/starship.toml` | the prompt: its colours are the `[palettes.pinecone]` block at the bottom |
| `~/.config/alacritty/alacritty.toml` | font, size (`size = 11.5`), padding, see-through (`opacity`), cursor, keys |
| `~/.config/alacritty/pinecone-colors.toml` | written by the dark/light switch — change `assets/alacritty/dark.toml` / `light.toml` in the shell instead |

- **In zsh**: Tab completes (Tab again: a menu to arrow through), → or Ctrl+Space
  takes the grey suggestion, ↑/↓ search history by what you've typed, Ctrl+R searches
  all of it, Ctrl+T picks a file, Alt+C jumps to a folder, `z proj` jumps to a
  folder you've visited, a folder's name alone `cd`s into it. `ls`, `ll`, `la`, `lt`
  are eza (icons, git status); `cat` is bat (colours); man pages are coloured.
- **The prompt**: user and folder on grey, a teal arrow, the time on blue; git branch
  and status appear inside a repository, the duration after anything that took 2 s+,
  and the ❯ turns red after a failed command. Every module: https://starship.rs/config/
- **Back to bash**: `chsh -s /bin/bash`, and delete the `[terminal.shell]` lines in
  `alacritty.toml`. Bash gets the same prompt already.
- **Another terminal (kitty, foot…)**: the zsh and Starship parts work in any of them;
  only the colours are Alacritty's.
- **Alacritty as the launcher's terminal** (for `>` commands): `Config.launcher.terminal`.

---

## Grove — adding your own setting

Every row in Grove is one line in `modules/grove/Pages.qml`, and every setting is
one `Settings.pick(...)` in `common/Config.qml`. To add one:

1. In `Config.qml`, read it through Settings, with Config's default as the fallback:
   ```qml
   readonly property bool seconds: Settings.pick("bar.seconds", false)
   ```
2. Use `Config.bar.seconds` wherever you need it.
3. In `Pages.qml`, add a row to the right group:
   ```js
   { key: "bar.seconds", type: "switch", title: "Show seconds" },
   ```
   Row types: `switch`, `combo` / `segmented` (with `options: [[value, label], …]`),
   `slider` (`min`, `max`, `step`, `ends`), `spin`, `entry`, `folder`. `needs:
   ["other.key", "value"]` shows a row only when another setting has that value
   (`"!value"` for "anything but").
4. Add words people might search for to the page's `keywords`.

Grove saves only what differs from Config.qml's default, in
`~/.config/pinecone/settings.json`; the ↺ on a row (or deleting the line) goes back.

---

## Network and VPN — `Config.network`

- **VPN apps** are the `vpnProviders` list. Each entry has a `name`, a `match`
  (part of the connection or interface name the app creates), `connect` /
  `disconnect` commands and an optional `app`. Mullvad and Tailscale examples are
  in there, commented out.
- **Proton in a fixed country**: `connect: ["protonvpn", "connect", "--country", "CH"]`.
- **Country on the bar** for VPNs that don't put it in their connection name:
  `vpnCountryLookup: ["curl", "-sf", "--max-time", "5", "https://ipinfo.io/country"]`.
  That asks a web service where your traffic appears to come from.
- **Full names vs codes**: `countryNameMax` (names up to this many letters are written out).
- **"Network settings" button app**: `settingsApp`.

---

## Notifications, launcher, screenshots

- **Notifications** (`Config.notifications`): `timeout`, `timeoutLow`, `maxPopups`,
  `criticalSticky`, `width`.
- **Launcher** (`Config.launcher`): `width`, `lines`, `terminal` (e.g. `["kitty"]`),
  `hidden` (desktop ids to never show), `calculator`, `runCommands`.
- **Screenshots** (`Config.screenshot`): `copy`, `save`, `directory`, `confirmRegion`,
  `includeCursor`, `flash`.
- **Acorn**, the screenshot editor (`modules/acorn`): click a screenshot's
  notification. Keys: C crop · A arrow · L line · R box · E circle · P pen ·
  M highlighter · T text · N numbered step · B blur · X pixelate · 1 2 3 thickness ·
  Shift for straight lines and squares · Ctrl+Z / Ctrl+Shift+Z · Ctrl+C copy ·
  Ctrl+S save (into the Screenshots folder) · Enter copy and close · Esc close. The
  colours are in `Editor.qml` → `inks`. Hyprland floats it by its title (`^Acorn`).

---

## Volume, brightness, display scale

- **Scroll step on the icons**: `Config.audio.step`, `Config.brightness.step`.
- **Allow volume past 100 %**: `Config.audio.max: 1.5`.
- **Which backlight**: `Config.brightness.device` (a name from `/sys/class/backlight`).
- **Scale slider range**: `Config.display.minScale` / `maxScale`. Turn off
  remembering it with `rememberScale: false`.

---

## Where the rest lives

```
shell.qml                 what starts, in what order
common/                   Config, Theme, Settings (Grove's settings.json), Scaling, Countries
services/                 the logic: Audio, Battery, Brightness, Bt, Network, Notifs,
                          Wallpaper, Depth, DisplayScale, Session, Launcher, Screenshot, Osd,
                          Lock, Idle, Appearance (glass, dark/light), NightLight, Media,
                          Clipboard, Grove, …
modules/frame/            the bar (Bar.qml), its icons, the panel engine (Panels.qml),
                          the power menu (SessionPanel.qml)
modules/frame/panels/     each panel: CentrePanel, NetworkPanel, ControlsPanel,
                          WallpaperPanel, ClipboardPanel, and the pieces they share
modules/frame/            …also MediaPill.qml, Tray.qml and TrayMenu.qml
modules/lock/             the lock screen
modules/grove/            Grove: Pages.qml (every page and row), GroveWindow, the widgets
modules/acorn/            the screenshot editor
modules/wallpaper/        drawing the wallpaper and the split transition
modules/osd/              the volume / brightness pop-up
modules/launcher/, notifications/, screenshot/
widgets/                  Slider, Toggle, BatteryIcon, StyledText, PillButton
scripts/                  helpers: wallpaper thumbnails, depth.py (Canopy), theme.sh (dark/light),
                          clipboard.sh, default-apps.sh, tray-close.sh, screenshot notifications
assets/alacritty/         the terminal's dark and light colours
terminal/                 (repo only) the terminal setup: setup.sh, zshrc, starship.toml, alacritty.toml
assets/                   the chibi
hypr/                     the Hyprland files the installer sets up (keys, autostart)
```
