#!/usr/bin/env bash
# install.sh — set up Pinecone (a Quickshell desktop) on Arch Linux + Hyprland.
#
#   From a clone of the repository:   ./install.sh
#   From the PineConeShell.tar:       tar -xf PineConeShell.tar && cd PineConeShell && ./install.sh
#   Straight from GitHub:             curl -fsSL https://raw.githubusercontent.com/sudomimiick/PineConeShell/main/install.sh | bash
#
# What it does, asking before anything big:
#   1. installs the packages it needs with pacman (only the missing ones), and
#      offers HyprMod (Hyprland's own settings) from the AUR if you have yay or paru
#   2. turns on Bluetooth, power profiles and (if nothing else manages your network) NetworkManager
#   3. puts the shell in ~/.config/quickshell (your old one is moved to quickshell.bak-<date>),
#      and makes ~/Pictures/Wallpapers/{Still,Brook,Canopy} (copying in anything in Wallpapers/)
#   4. adds a small file to your Hyprland config that starts the shell and binds its keys
#      (and, if you say yes, sets up the terminal: Alacritty, zsh, Starship — terminal/setup.sh)
#   5. starts it, if you're in Hyprland right now
#
# Options:
#   -y, --yes        don't ask; take the defaults
#   --no-packages    leave pacman alone (install the dependencies yourself)
#   --no-hypr        don't touch your Hyprland config
#   --link           make ~/.config/quickshell a link to the clone (update with git pull)
#   --repo URL       clone this repository instead of the one below
#   --uninstall      remove the shell and put your old config back
#   -h, --help

set -euo pipefail

REPO="${QS_REPO:-https://github.com/sudomimiick/PineConeShell.git}"
BRANCH="${QS_BRANCH:-}" # empty = the repository's default branch

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
DEST="$CONFIG_HOME/quickshell"
HYPR="$CONFIG_HOME/hypr"
CLONE="$DATA_HOME/PineConeShell"
STAMP="$(date +%Y%m%d-%H%M%S)"
MARK="Quickshell desktop (install.sh)"

# what makes up the shell (everything else in the repo is for installing it)
ITEMS=(shell.qml common services modules widgets scripts assets GUIDE.md)

PACKAGES=(
    quickshell qt6-svg qt6-imageformats   # the shell (SVG/GIF/WebP avatars)
    adwaita-icon-theme                    # app and notification icons (unless you have your own theme)
    ttf-jetbrains-mono-nerd               # its font and icons
    pipewire wireplumber                  # sound
    networkmanager network-manager-applet # Wi-Fi/VPN panel, "Network settings"
    bluez bluez-utils                     # Bluetooth
    upower brightnessctl                  # battery, brightness
    wl-clipboard libnotify grim           # screenshots, copying, notifications from scripts
    xdg-utils desktop-file-utils          # opening files, and Grove's Default Apps
    cliphist                              # clipboard history
    hyprsunset                            # night light
    glib2                                 # gdbus/gsettings: lock on suspend, tray "Close", dark/light for apps
    libvips                               # fast wallpaper thumbnails
    hyprpolkitagent                       # password prompts (the lock screen is the shell's own)
    git curl
)
# asked about one by one: "package|default answer|what it's for"
OPTIONAL=(
    "satty|no|draw on screenshots"
    "python-onnxruntime-cpu|yes|Canopy, the depth wallpapers: depth maps, ~65 MB with its helpers"
    "qt6-shadertools|yes|Canopy: builds its shader once"
    "qt6-multimedia-ffmpeg|yes|Brook, the video wallpapers: the player"
    "ffmpeg|yes|Brook: video thumbnails and stills"
    "qt6ct|yes|Qt apps follow the dark/light switch"
)

YES=false
PKGS=true
HYPRCFG=true
LINK=false
UNINSTALL=false

# ── output ──────────────────────────────────────────────────────────────────
if [[ -t 1 ]]; then
    B=$'\e[1m' D=$'\e[2m' G=$'\e[32m' Y=$'\e[33m' R=$'\e[31m' N=$'\e[0m'
else
    B="" D="" G="" Y="" R="" N=""
fi
say() { printf '%s\n' "${G}::${N} $*"; }
note() { printf '%s\n' "   ${D}$*${N}"; }
warn() { printf '%s\n' "${Y}!!${N} $*" >&2; }
die() {
    printf '%s\n' "${R}error:${N} $*" >&2
    exit 1
}

# ask "question" yes|no — the answer comes from the terminal even under `curl | bash`
ask() {
    local q=$1 def=${2:-yes} hint reply
    [[ $def == yes ]] && hint="Y/n" || hint="y/N"
    if $YES || ! { : </dev/tty; } 2>/dev/null; then
        [[ $def == yes ]]
        return
    fi
    printf '%s' "${B}?${N} $q [$hint] " >/dev/tty
    read -r reply </dev/tty || reply=""
    reply=${reply:-$def}
    [[ $reply =~ ^[Yy] ]]
}

usage() {
    sed -n '2,/^$/p' "${BASH_SOURCE[0]}" 2>/dev/null | sed 's/^# \{0,1\}//' || true
    exit 0
}

while (($#)); do
    case $1 in
    -y | --yes) YES=true ;;
    --no-packages) PKGS=false ;;
    --no-hypr) HYPRCFG=false ;;
    --link) LINK=true ;;
    --repo)
        [[ $# -ge 2 ]] || die "--repo needs a URL"
        REPO=$2
        shift
        ;;
    --uninstall) UNINSTALL=true ;;
    -h | --help) usage ;;
    *) die "unknown option: $1 (try --help)" ;;
    esac
    shift
done

# ── checks ──────────────────────────────────────────────────────────────────
preflight() {
    [[ $EUID -ne 0 ]] || die "run this as yourself, not root (it uses sudo when it needs to)"
    command -v pacman >/dev/null || die "this installer is for Arch Linux (no pacman here)"
    if ! command -v Hyprland >/dev/null && ! command -v hyprland >/dev/null; then
        warn "Hyprland isn't installed."
        if $PKGS && ask "Install Hyprland too?" yes; then
            PACKAGES+=(hyprland xdg-desktop-portal-hyprland)
        fi
    fi
}

installed() { pacman -Qq "$1" >/dev/null 2>&1; }

# ── 1. packages ─────────────────────────────────────────────────────────────
install_packages() {
    local want=("${PACKAGES[@]}") missing=() p

    # PipeWire's PulseAudio stand-in, unless you run real PulseAudio
    if installed pulseaudio; then
        note "PulseAudio is installed; leaving it (the shell talks to PipeWire, so consider pipewire-pulse)."
    else
        want+=(pipewire-pulse)
    fi

    # power profiles, unless another power manager already does that job
    if installed tuned-ppd; then
        note "tuned-ppd provides power profiles; using it."
    elif installed tlp || installed auto-cpufreq; then
        note "TLP / auto-cpufreq manage power here, so the power profile circles will stay hidden."
    else
        want+=(power-profiles-daemon)
    fi

    local entry def why
    for entry in "${OPTIONAL[@]}"; do
        IFS='|' read -r p def why <<<"$entry"
        if ! installed "$p" && ask "Also install $p ($why)?" "$def"; then
            want+=("$p")
        fi
    done

    for p in "${want[@]}"; do
        installed "$p" || missing+=("$p")
    done
    if ((${#missing[@]} == 0)); then
        say "All packages are already installed."
        return
    fi
    say "Installing: ${missing[*]}"
    if $YES; then
        sudo pacman -S --needed --noconfirm "${missing[@]}"
    elif { : </dev/tty; } 2>/dev/null; then
        # pacman's questions come from the keyboard, not from `curl | bash`'s pipe
        sudo pacman -S --needed "${missing[@]}" </dev/tty
    else
        sudo pacman -S --needed --noconfirm "${missing[@]}"
    fi
}

# HyprMod (Hyprland's own settings app; Grove links to it) is only on the AUR.
# Never builds anything without an AUR helper you already have.
aur_extras() {
    local helper=""
    command -v paru >/dev/null && helper=paru
    command -v yay >/dev/null && helper=${helper:-yay}
    installed hyprmod && return 0
    if [[ -z $helper ]]; then
        note "HyprMod (settings for Hyprland itself) is on the AUR; install it with yay or paru if you want it."
        return 0
    fi
    ask "Also install HyprMod from the AUR with $helper (settings for Hyprland itself)?" no || return 0
    if $YES; then
        $helper -S --needed --noconfirm hyprmod || warn "couldn't install hyprmod"
    else
        $helper -S --needed hyprmod </dev/tty || warn "couldn't install hyprmod"
    fi
}

# Devices you also use with another computer (or the other OS of a dual boot)
# often come back with a new pairing key; BlueZ refuses that by default, so they
# won't reconnect until you forget and pair them again. Let them re-pair.
bt_repairing() {
    local conf=${BT_CONF:-/etc/bluetooth/main.conf}
    [[ -f $conf ]] || return 0
    grep -Eq '^[[:space:]]*JustWorksRepairing[[:space:]]*=[[:space:]]*always' "$conf" && return 0
    ask "Let Bluetooth devices you also use elsewhere reconnect without pairing again?" yes || return 0
    if grep -Eq '^[[:space:]]*JustWorksRepairing[[:space:]]*=' "$conf"; then
        ${SUDO-sudo} sed -i -E 's/^[[:space:]]*JustWorksRepairing[[:space:]]*=.*/JustWorksRepairing = always/' "$conf"
    elif grep -q '^\[General\]' "$conf"; then
        ${SUDO-sudo} sed -i '0,/^\[General\]/s//[General]\nJustWorksRepairing = always/' "$conf"
    else
        printf '\n[General]\nJustWorksRepairing = always\n' | ${SUDO-sudo} tee -a "$conf" >/dev/null
    fi
    ${SUDO-sudo} systemctl try-restart bluetooth.service 2>/dev/null || true
    say "Bluetooth: devices re-pair by themselves (JustWorksRepairing = always)"
}

# ── 2. services ─────────────────────────────────────────────────────────────
unit_exists() { systemctl cat "$1" >/dev/null 2>&1; }

enable_services() {
    local svc other=""
    for svc in bluetooth.service power-profiles-daemon.service; do
        unit_exists "$svc" || continue
        # never alongside another power manager
        if [[ $svc == power-profiles-daemon.service ]] && { installed tlp || installed auto-cpufreq; }; then
            continue
        fi
        if ! systemctl is-enabled --quiet "$svc" 2>/dev/null; then
            say "Turning on $svc"
            sudo systemctl enable --now "$svc" || warn "couldn't start $svc"
        fi
    done

    systemctl is-active --quiet NetworkManager.service && return 0
    unit_exists NetworkManager.service || return 0
    for svc in systemd-networkd.service iwd.service connman.service netctl.service; do
        systemctl is-active --quiet "$svc" 2>/dev/null && other+="${svc%.service} "
    done
    if [[ -n $other ]]; then
        warn "The Wi-Fi panel needs NetworkManager, but ${other}manages your network right now."
        note "Switching now could cut you off mid-install, so that's left to you:"
        note "  sudo systemctl disable --now ${other% } && sudo systemctl enable --now NetworkManager"
    elif ask "Turn on NetworkManager (the Wi-Fi panel needs it)?" yes; then
        sudo systemctl enable --now NetworkManager.service || warn "couldn't start NetworkManager"
    fi
}

# ── 3. the shell itself ─────────────────────────────────────────────────────
SRC=""
find_source() {
    local here=""
    if [[ -n ${BASH_SOURCE[0]:-} && -f ${BASH_SOURCE[0]} ]]; then
        here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
    fi
    if [[ -n $here && -f $here/shell.qml ]]; then
        SRC=$here
        return
    fi
    [[ $REPO != *YOUR-USER* ]] || die "set REPO at the top of install.sh to your repository (or run it from a clone, or pass --repo URL)"
    command -v git >/dev/null || sudo pacman -S --needed --noconfirm git
    if [[ -d $CLONE/.git ]]; then
        say "Updating $CLONE"
        git -C "$CLONE" pull --ff-only
    else
        say "Downloading $REPO"
        mkdir -p "$(dirname "$CLONE")"
        git clone --depth 1 ${BRANCH:+--branch "$BRANCH"} "$REPO" "$CLONE"
    fi
    SRC=$CLONE
    [[ -f $SRC/shell.qml ]] || die "$REPO doesn't look like this shell (no shell.qml at its top)"
}

same_dir() { [[ -e $1 && -e $2 && $(readlink -f "$1") == "$(readlink -f "$2")" ]]; }

install_files() {
    if same_dir "$DEST" "$SRC"; then
        say "The shell is already at $DEST."
        return
    fi
    if [[ -e $DEST || -L $DEST ]]; then
        mv "$DEST" "$DEST.bak-$STAMP"
        say "Moved your old config to ${DEST/#$HOME/\~}.bak-$STAMP"
    fi
    mkdir -p "$(dirname "$DEST")"
    if $LINK; then
        ln -s "$SRC" "$DEST"
        say "Linked ${DEST/#$HOME/\~} → $SRC (update with: git -C $SRC pull)"
    else
        mkdir -p "$DEST"
        local item
        for item in "${ITEMS[@]}"; do
            [[ -e $SRC/$item ]] && cp -a "$SRC/$item" "$DEST/"
        done
        say "Installed the shell in ${DEST/#$HOME/\~}"
    fi
    chmod +x "$DEST"/scripts/*.sh 2>/dev/null || true
    # app icons: your GTK icon theme, if you have one
    if ! $LINK; then
        local theme
        theme=$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null | tr -d "'")
        if [[ -n $theme && ( -d /usr/share/icons/$theme || -d $HOME/.local/share/icons/$theme || -d $HOME/.icons/$theme ) ]]; then
            sed -i "1s|^//@ pragma IconTheme .*|//@ pragma IconTheme $theme|" "$DEST/shell.qml"
            note "Icons: $theme"
        fi
    fi
    # Canopy's shader (the shell would also build it on first use)
    if [[ -x $DEST/scripts/build-shaders.sh ]] && sh "$DEST/scripts/build-shaders.sh" --if-needed >/dev/null 2>&1; then
        note "Built Canopy's shader."
    fi
}

# ~/Pictures/Wallpapers/{Still,Canopy,Brook}, plus anything in the tar's
# Wallpapers/<kind> (or an old repo's wallpapers/ → Still). Never overwrites yours.
install_wallpapers() {
    local walls="$HOME/Pictures/Wallpapers" f n=0 kind from
    # an Interactive folder from an older version becomes Canopy. (The shell itself
    # moves pictures left loose in Wallpapers into Still, once.)
    [[ -d $walls/Interactive && ! -e $walls/Canopy ]] && mv -- "$walls/Interactive" "$walls/Canopy"
    mkdir -p "$walls/Still" "$walls/Canopy" "$walls/Brook"
    for kind in Still Canopy Brook; do
        local sources=("$SRC/Wallpapers/$kind")
        [[ $kind == Still ]] && sources+=("$SRC/wallpapers")
        for from in "${sources[@]}"; do
            [[ -d $from ]] || continue
            while IFS= read -r -d '' f; do
                if [[ ! -e $walls/$kind/$(basename "$f") && ! -e $walls/$(basename "$f") ]]; then
                    cp "$f" "$walls/$kind/"
                    n=$((n + 1))
                fi
            done < <(find "$from" -maxdepth 1 -type f ! -name '.*' -print0)
        done
    done
    ((n == 0)) || say "Copied $n wallpaper(s) to ~/Pictures/Wallpapers"
    note "Wallpapers: pictures in ~/Pictures/Wallpapers/Still, videos in Brook, depth pictures in Canopy."
}

# ── 4. Hyprland ─────────────────────────────────────────────────────────────
setup_hyprland() {
    local main snippet line clash
    if [[ -f $HYPR/hyprland.lua ]]; then
        main=$HYPR/hyprland.lua
        snippet=quickshell.lua
        line="pcall(require, \"quickshell\") -- $MARK"
    elif [[ -f $HYPR/hyprland.conf ]]; then
        main=$HYPR/hyprland.conf
        snippet=quickshell.conf
        line="source = $HYPR/quickshell.conf # $MARK"
    else
        warn "No Hyprland config in $HYPR yet. Start Hyprland once (it writes one), then run this again,"
        note "or copy $SRC/hypr/quickshell.lua next to your hyprland.lua and add: pcall(require, \"quickshell\")"
        return 0
    fi

    if [[ -f $HYPR/$snippet ]] && ! cmp -s "$SRC/hypr/$snippet" "$HYPR/$snippet"; then
        cp "$HYPR/$snippet" "$HYPR/$snippet.bak-$STAMP"
    fi
    cp "$SRC/hypr/$snippet" "$HYPR/$snippet"

    if grep -qF "$MARK" "$main"; then
        say "Hyprland already loads $snippet."
    elif grep -qiE 'quickshell|(^|[^[:alnum:]_-])qs( |"|$)' "$main"; then
        warn "Your ${main/#$HOME/\~} already starts Quickshell or binds its keys, so it's left as it is"
        note "(loading mine too would make every key fire twice). Mine is in $HYPR/$snippet —"
        note "copy across anything you're missing, like the wallpaper key and the no_anim layer rule."
    else
        cp "$main" "$main.bak-$STAMP"
        printf '\n%s\n' "$line" >>"$main"
        say "Added the shell's autostart and keys to ${main/#$HOME/\~} (via $snippet)"
    fi

    # other bars and notification daemons would fight with this one (comments don't count)
    local others='waybar|mako|dunst|swaync|hyprpanel|ags|eww|fnott|hyprpaper|swww|swww-daemon|swaybg|wpaperd|mpvpaper|hypridle|swayidle'
    clash=$(grep -rhE "($others)" "$HYPR" --include='*.lua' --include='*.conf' 2>/dev/null |
        grep -vE '^[[:space:]]*(--|#)' | grep -oE "\b($others)\b" | sort -u | tr '\n' ' ' || true)
    if [[ -n $clash ]]; then
        warn "Your Hyprland config also starts: ${clash}— take those out."
        note "A second bar sits on top of this one, another notification daemon takes notifications away from it,"
        note "another wallpaper tool fights the shell's own wallpaper (pick yours with SUPER+SHIFT+W),"
        note "and another idle daemon would lock the screen a second time (the shell locks it itself)."
    fi
}

# Alacritty + zsh + Starship (terminal/setup.sh): only when asked, as it
# replaces ~/.zshrc and your login shell (keeping backups)
setup_terminal() {
    [[ -x $SRC/terminal/setup.sh ]] || return 0
    $PKGS || return 0
    ask "Set up the terminal too (Alacritty with zsh, the Starship prompt, autocomplete)?" no || return 0
    if $YES; then
        bash "$SRC/terminal/setup.sh" -y || warn "the terminal setup stopped early (run terminal/setup.sh again)"
    else
        bash "$SRC/terminal/setup.sh" </dev/tty || warn "the terminal setup stopped early (run terminal/setup.sh again)"
    fi
}

# ── 5. start ────────────────────────────────────────────────────────────────
start_shell() {
    if [[ -z ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
        say "Log into Hyprland and the shell starts by itself."
        return 0
    fi
    $HYPRCFG && { hyprctl reload >/dev/null 2>&1 || true; }
    local p
    for p in waybar mako dunst swaync hyprpaper swww-daemon swaybg; do
        if pgrep -x "$p" >/dev/null && ask "Stop $p now (it clashes with the shell)?" yes; then
            pkill -x "$p" || true
        fi
    done
    qs kill >/dev/null 2>&1 || true
    qs -d -n >/dev/null 2>&1 || setsid -f qs -n >/dev/null 2>&1
    say "The shell is running. Logs: qs log"
}

# ── uninstall ───────────────────────────────────────────────────────────────
uninstall() {
    local backup main
    qs kill >/dev/null 2>&1 || true
    if [[ -e $DEST || -L $DEST ]]; then
        rm -rf "$DEST"
        say "Removed ${DEST/#$HOME/\~}"
    fi
    backup=$(find "$(dirname "$DEST")" -maxdepth 1 -name "$(basename "$DEST").bak-*" 2>/dev/null | sort | tail -n 1)
    if [[ -n $backup ]] && ask "Put back your previous config (${backup/#$HOME/\~})?" yes; then
        mv "$backup" "$DEST"
        say "Restored it."
    fi
    for main in "$HYPR/hyprland.lua" "$HYPR/hyprland.conf"; do
        if [[ -f $main ]] && grep -qF "$MARK" "$main"; then
            cp "$main" "$main.bak-$STAMP"
            grep -vF "$MARK" "$main.bak-$STAMP" >"$main"
            say "Took the shell out of ${main/#$HOME/\~}"
        fi
    done
    rm -f "$HYPR/quickshell.lua" "$HYPR/quickshell.conf"
    note "Packages were left installed. Remove them with pacman if you don't need them."
}

main() {
    if $UNINSTALL; then
        uninstall
        return
    fi
    preflight
    say "${B}Pinecone${N} — installing for $(id -un)"
    $PKGS && install_packages
    $PKGS && enable_services
    $PKGS && bt_repairing
    $PKGS && aur_extras
    find_source
    install_files
    install_wallpapers
    $HYPRCFG && setup_hyprland
    setup_terminal
    start_shell
    printf '\n'
    say "Done. Keys: SUPER+D apps · SUPER+N notifications · SUPER+W battery & Wi-Fi · SUPER+A display & sound"
    note "SUPER+SHIFT+W wallpapers · SUPER+L lock · SUPER+Esc power menu · Print screenshot"
    note "Settings: open Grove from the launcher (search \"Settings\"). Deeper tweaks: ${DEST/#$HOME/\~}/GUIDE.md"
}

main
