#!/bin/sh
# Default apps for Grove's "Default Apps" page (services/DefaultApps.qml),
# through gio (glib2). It keeps them in ~/.config/mimeapps.list, the file that
# xdg-open, browsers, file managers and the launcher all go by.
#   default-apps.sh list           for each kind: "K<tab>kind<tab>default.desktop", then
#                                  "A<tab>kind<tab>app.desktop" per app that opens it; "E" at the end
#   default-apps.sh set KIND APP   APP opens KIND: each of the kind's types APP says it
#                                  can open ("all" after it: every one of them)
command -v gio >/dev/null 2>&1 || { echo "X	missing"; exit 0; }
export LC_ALL=C

KINDS="browser mail files text markdown pdf images video audio archives"

# each kind's file types, the main one first
types() {
    case $1 in
    browser) echo "x-scheme-handler/https x-scheme-handler/http text/html application/xhtml+xml" ;;
    mail) echo "x-scheme-handler/mailto" ;;
    files) echo "inode/directory" ;;
    text) echo "text/plain application/json application/x-shellscript text/x-python text/x-log text/x-csrc text/x-chdr text/x-c++src text/x-lua text/x-yaml application/x-yaml application/toml text/css application/javascript text/csv" ;;
    markdown) echo "text/markdown text/x-markdown" ;;
    pdf) echo "application/pdf" ;;
    images) echo "image/png image/jpeg image/gif image/webp image/bmp image/svg+xml image/tiff image/avif image/jxl image/heif" ;;
    video) echo "video/mp4 video/x-matroska video/webm video/quicktime video/x-msvideo video/mpeg video/ogg video/x-flv" ;;
    audio) echo "audio/mpeg audio/flac audio/ogg audio/x-wav audio/wav audio/aac audio/mp4 audio/x-m4a audio/opus audio/x-opus+ogg" ;;
    archives) echo "application/zip application/x-tar application/x-compressed-tar application/x-xz-compressed-tar application/x-zstd-compressed-tar application/x-7z-compressed application/vnd.rar application/x-rar application/gzip" ;;
    esac
}

# the types whose apps are offered: a browser is what opens links (not every
# text editor that can show an .html file), and an editor that opens .svg as
# text isn't a picture viewer
offered() {
    case $1 in
    browser) echo "x-scheme-handler/https x-scheme-handler/http" ;;
    images) types images | sed 's| image/svg+xml||' ;;
    *) types "$1" ;;
    esac
}

# gio mime TYPE → "D app" (its default) and "R app" (each app that can open it)
query() {
    gio mime "$1" 2>/dev/null | awk '
        /^Default application/ { sub(/.*: /, ""); print "D " $0; next }
        /^Registered applications:/ { r = 1; next }
        /^[^\t]/ { r = 0 }
        r && /^\t/ { sub(/^\t+/, ""); print "R " $0 }'
}

case $1 in
list)
    for k in $KINDS; do
        main=$(types "$k" | cut -d' ' -f1)
        printf 'K\t%s\t%s\n' "$k" "$(query "$main" | sed -n 's/^D //p' | head -n 1)"
        seen=" "
        for t in $(offered "$k"); do
            q=$(query "$t")
            for a in $(printf '%s\n' "$q" | sed -n 's/^R //p'); do
                case $seen in
                *" $a "*) ;;
                *)
                    seen="$seen$a "
                    printf 'A\t%s\t%s\n' "$k" "$a"
                    ;;
                esac
            done
        done
    done
    echo E
    ;;
set)
    kind=$2
    app=$3
    [ -n "$kind" ] && [ -n "$app" ] || exit 2
    ok=0
    for t in $(types "$kind"); do
        if [ "$4" = all ] || query "$t" | grep -qxF "R $app"; then
            gio mime "$t" "$app" >/dev/null 2>&1 && ok=1
        fi
    done
    # an app that doesn't say it opens any of them: the main type at least
    [ $ok = 1 ] || gio mime "$(types "$kind" | cut -d' ' -f1)" "$app" >/dev/null 2>&1
    ;;
esac
