#!/bin/sh
# Dark or light for everything outside the shell (the shell itself follows
# Theme.light). Run by services/Appearance.qml whenever it changes.
#
#   theme.sh light|dark APPS BORDERS lua|conf ACTIVE1 ACTIVE2 INACTIVE
#     APPS 1: GTK (colour-scheme + the -dark variant of your GTK and icon
#             themes), Qt through qt6ct/qt5ct (a light or dark colour scheme),
#             Alacritty if terminal/setup.sh set it up (pinecone-colors.toml)
#     BORDERS 1: Hyprland's window borders, for this session (ACTIVE1 → ACTIVE2
#             gradient, INACTIVE); 0 after 1 = your config's own again (reload)
#
# Apps already open pick it up if they follow the colour-scheme setting
# (GTK4/libadwaita, Firefox, Chromium, Electron); others when you reopen them.

mode=$1
apps=$2
borders=$3
flavour=$4
a1=$5
a2=$6
inactive=$7

# "Foo-dark" ↔ "Foo" (or "-Dark"/"-Light"), but only to a variant that's installed
variant() { # kind (themes|icons), current, mode
    cur=$2
    base=$(printf %s "$cur" | sed -E 's/-([Dd]ark|[Ll]ight)$//')
    if [ "$1" = themes ] && [ "$base" = Adwaita ]; then
        # built into GTK
        [ "$3" = dark ] && echo Adwaita-dark || echo Adwaita
        return
    fi
    if [ "$3" = dark ]; then set -- "$1" "$base-dark" "$base-Dark" "$base"; else set -- "$1" "$base" "$base-light" "$base-Light"; fi
    kind=$1
    shift
    for name; do
        for d in "$HOME/.local/share/$kind" "$HOME/.$kind" "/usr/share/$kind"; do
            [ -d "$d/$name" ] && { echo "$name"; return; }
        done
    done
    echo "$cur"
}

if [ "$apps" = 1 ]; then
    if command -v gsettings >/dev/null 2>&1; then
        gsettings set org.gnome.desktop.interface color-scheme "prefer-$mode"
        gtk=$(gsettings get org.gnome.desktop.interface gtk-theme | tr -d "'")
        new=$(variant themes "$gtk" "$mode")
        [ "$new" != "$gtk" ] && gsettings set org.gnome.desktop.interface gtk-theme "$new"
        icons=$(gsettings get org.gnome.desktop.interface icon-theme | tr -d "'")
        new=$(variant icons "$icons" "$mode")
        [ "$new" != "$icons" ] && gsettings set org.gnome.desktop.interface icon-theme "$new"
    fi
    # Qt apps through qt6ct / qt5ct: their bundled light (airy) or dark (darker) palette
    for v in 6 5; do
        conf="$HOME/.config/qt${v}ct/qt${v}ct.conf"
        [ -f "$conf" ] || continue
        scheme="/usr/share/qt${v}ct/colors/$([ "$mode" = dark ] && echo darker || echo airy).conf"
        [ -f "$scheme" ] || continue
        if grep -q '^color_scheme_path=' "$conf"; then
            sed -i "s|^color_scheme_path=.*|color_scheme_path=$scheme|" "$conf"
        else
            sed -i "/^\[Appearance\]/a color_scheme_path=$scheme" "$conf"
        fi
        if grep -q '^custom_palette=' "$conf"; then
            sed -i 's|^custom_palette=.*|custom_palette=true|' "$conf"
        else
            sed -i '/^\[Appearance\]/a custom_palette=true' "$conf"
        fi
    done
    # Alacritty (it reloads by itself): only once terminal/setup.sh made the file
    al="${XDG_CONFIG_HOME:-$HOME/.config}/alacritty/pinecone-colors.toml"
    colors="$(dirname "$0")/../assets/alacritty/$mode.toml"
    if [ -f "$al" ] && [ -f "$colors" ] && ! cmp -s "$colors" "$al"; then
        cp "$colors" "$al"
    fi
fi

if [ "$borders" = 1 ]; then
    if [ "$flavour" = lua ]; then
        hyprctl eval "hl.config({ [\"general.col.active_border\"] = { colors = { \"$a1\", \"$a2\" }, angle = 45 }, [\"general.col.inactive_border\"] = \"$inactive\" })" >/dev/null
    else
        hyprctl --batch "keyword general:col.active_border $a1 $a2 45deg ; keyword general:col.inactive_border $inactive" >/dev/null
    fi
elif [ "$borders" = reset ]; then
    hyprctl reload >/dev/null
fi
exit 0
