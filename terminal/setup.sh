#!/usr/bin/env bash
# terminal/setup.sh — Alacritty + zsh + Starship, Pinecone style.
#
#   ./terminal/setup.sh        (install.sh offers to run it too)
#   ./terminal/setup.sh -y     no questions
#
# It installs (pacman, only what's missing): alacritty zsh starship, zsh's
# completions, suggestions, syntax colours and history search, fzf, zoxide,
# eza, bat. Then it puts in place, keeping what was there as <file>.bak-<date>:
#   ~/.zshrc                         (your bash aliases and exports go to ~/.zshrc.local)
#   ~/.config/starship.toml          the prompt
#   ~/.config/alacritty/alacritty.toml + pinecone-colors.toml (follows dark/light)
# and makes zsh your login shell (chsh asks for your password).

set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(dirname "$here")
cfg=${XDG_CONFIG_HOME:-$HOME/.config}
stamp=$(date +%Y%m%d-%H%M%S)
YES=false
[[ ${1:-} == -y || ${1:-} == --yes ]] && YES=true

say() { printf '\e[32m::\e[0m %s\n' "$*"; }
note() { printf '   \e[2m%s\e[0m\n' "$*"; }
warn() { printf '\e[33m!!\e[0m %s\n' "$*" >&2; }

[[ $EUID -ne 0 ]] || { warn "run this as yourself, not root"; exit 1; }

# ── packages ────────────────────────────────────────────────────────────────
pkgs=(alacritty zsh zsh-completions zsh-autosuggestions zsh-syntax-highlighting
    zsh-history-substring-search starship fzf zoxide eza bat ttf-jetbrains-mono-nerd)
missing=()
for p in "${pkgs[@]}"; do
    pacman -Qq "$p" >/dev/null 2>&1 || missing+=("$p")
done
if ((${#missing[@]})); then
    say "Installing: ${missing[*]}"
    if $YES; then
        sudo pacman -S --needed --noconfirm "${missing[@]}"
    else
        sudo pacman -S --needed "${missing[@]}"
    fi
fi

# ── files ───────────────────────────────────────────────────────────────────
# put SRC at DST, keeping a different DST as DST.bak-<date>
place() {
    local src=$1 dst=$2
    mkdir -p "$(dirname "$dst")"
    if [[ -e $dst ]] && ! cmp -s "$src" "$dst"; then
        cp -a "$dst" "$dst.bak-$stamp"
        note "kept your old ${dst/#$HOME/\~} as ${dst/#$HOME/\~}.bak-$stamp"
    fi
    cp "$src" "$dst"
}

# your bash aliases and exports, carried over once (zsh reads them the same way)
if [[ ! -e $HOME/.zshrc.local && -f $HOME/.bashrc ]]; then
    lines=$(grep -E '^[[:space:]]*(alias|export)[[:space:]]' "$HOME/.bashrc" | grep -vE "PS1|PROMPT_COMMAND|starship init" || true)
    if [[ -n $lines ]]; then
        {
            echo "# Yours: read by ~/.zshrc. Carried over from ~/.bashrc by terminal/setup.sh."
            echo "$lines"
        } >"$HOME/.zshrc.local"
        say "Carried $(printf '%s\n' "$lines" | wc -l) alias/export line(s) from ~/.bashrc to ~/.zshrc.local"
    fi
fi

place "$here/zshrc" "$HOME/.zshrc"
place "$here/starship.toml" "$cfg/starship.toml"
place "$here/alacritty.toml" "$cfg/alacritty/alacritty.toml"

# the colours: dark or light, whichever Pinecone is in now
mode=dark
theme=$(qs ipc call appearance getTheme 2>/dev/null || true)   # "light", "dark", "auto (light now)"
[[ $theme == light || $theme == *"light now"* ]] && mode=light
cp "$root/assets/alacritty/$mode.toml" "$cfg/alacritty/pinecone-colors.toml"
say "Alacritty, zsh and the Starship prompt are set up ($mode colours)."

# bash keeps working (scripts, a TTY); give it the same prompt
if [[ -f $HOME/.bashrc ]] && ! grep -q 'starship init bash' "$HOME/.bashrc"; then
    printf '\n# the Starship prompt (terminal/setup.sh)\ncommand -v starship >/dev/null && eval "$(starship init bash)"\n' >>"$HOME/.bashrc"
fi

# ── login shell ─────────────────────────────────────────────────────────────
zsh=$(command -v zsh)
if [[ $(getent passwd "$USER" | cut -d: -f7) != "$zsh" ]]; then
    say "Making zsh your shell (chsh asks for your password)"
    chsh -s "$zsh" || warn "chsh didn't work; run it yourself: chsh -s $zsh"
    note "Alacritty uses zsh straight away; everything else after you log out and back in."
fi
