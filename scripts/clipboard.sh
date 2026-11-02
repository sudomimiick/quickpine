#!/bin/sh
# Clipboard history for the shell (services/Clipboard.qml), on top of cliphist.
#   clipboard.sh list CACHE [MAX]  "I<tab>id<tab>preview" per entry, newest first;
#                                  pictures are decoded into CACHE (once) and
#                                  printed as "P<tab>id<tab>file<tab>preview"
#   clipboard.sh copy ID           puts it on the clipboard again (it moves to the top)
#   clipboard.sh delete ID         removes it from the history
#   clipboard.sh wipe              forgets everything
command -v cliphist >/dev/null 2>&1 || { echo "X	missing"; exit 0; }

case $1 in
list)
    cache=$2
    max=${3:-100}
    mkdir -p "$cache"
    cliphist list 2>/dev/null | head -n "$max" | while IFS= read -r line; do
        id=${line%%"	"*}
        preview=${line#*"	"}
        case $preview in
        "[[ binary data"*)
            ext=$(printf %s "$preview" | grep -oE '\b(png|jpe?g|gif|webp|bmp)\b' | head -n1)
            f="$cache/clip-$id.${ext:-png}"
            [ -s "$f" ] || cliphist decode "$id" >"$f" 2>/dev/null
            printf 'P\t%s\t%s\t%s\n' "$id" "$f" "$preview"
            ;;
        *) printf 'I\t%s\t%s\n' "$id" "$preview" ;;
        esac
    done
    echo E
    ;;
copy)
    cliphist decode "$2" | wl-copy
    ;;
delete)
    # cliphist reads the id from the start of the line
    printf '%s\t\n' "$2" | cliphist delete
    ;;
wipe)
    cliphist wipe
    ;;
esac
