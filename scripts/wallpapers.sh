#!/bin/sh
# Lists the wallpapers in a folder, and makes small thumbnails for the picker.
#
#   wallpapers.sh FOLDER THUMBS SIZE [SKIP1 SKIP2] [pictures|videos] [list]
#     FOLDER, looked through 3 deep; SKIP1/SKIP2: folders inside it to leave out;
#     videos = Brook's kinds (mp4, webm, mkv, mov, m4v).
#     Prints "F<tab>path" for each one (sorted), then "E", then
#     "T<tab>path<tab>thumbnail" for each thumbnail that's ready. With "list" it
#     stops there and prints "M<tab>path" for each one still missing one (the
#     shell makes those separately, so a slow video never holds up the list);
#     without, it goes on to make them.
#
#   wallpapers.sh --make THUMBS SIZE pictures|videos PATH...
#     makes thumbnails (several at a time, at low priority), printing a "T" line
#     as each is ready. Pictures: vipsthumbnail, gdk-pixbuf-thumbnailer or
#     ImageMagick; videos: ffmpegthumbnailer or ffmpeg (a frame from the start).

thumb() { printf '%s/%s.png' "$cache" "$(printf '%s' "$1" | md5sum | cut -c1-32)"; }

make_thumbs() { # kind, then the paths on stdin, one per line
    kind=$1
    if [ "$kind" = videos ]; then
        if command -v ffmpegthumbnailer >/dev/null 2>&1; then
            tool=ffmpegthumbnailer
        elif command -v ffmpeg >/dev/null 2>&1; then
            tool=ffmpeg
        else
            return 0 # no thumbnails for videos without ffmpeg
        fi
    elif command -v vipsthumbnail >/dev/null 2>&1; then
        tool=vips
    elif command -v gdk-pixbuf-thumbnailer >/dev/null 2>&1; then
        tool=pixbuf
    elif command -v magick >/dev/null 2>&1; then
        tool=magick
    elif command -v convert >/dev/null 2>&1; then
        tool=convert
    else
        return 0 # no thumbnailer: the picker shrinks the pictures itself (slower)
    fi
    export tool size cache

    tr '\n' '\0' | nice -n 10 xargs -0 -r -n 1 -P "$(nproc 2>/dev/null || echo 2)" sh -c '
        f=$1
        t="$cache/$(printf "%s" "$f" | md5sum | cut -c1-32).png"
        tmp="$t.part.png"
        case $tool in
            vips) vipsthumbnail "$f" --size "${size}x${size}" -o "$tmp" ;;
            pixbuf) gdk-pixbuf-thumbnailer -s "$size" "$f" "$tmp" ;;
            magick) magick "$f[0]" -auto-orient -thumbnail "${size}x${size}" "$tmp" ;;
            convert) convert "$f[0]" -auto-orient -thumbnail "${size}x${size}" "$tmp" ;;
            ffmpegthumbnailer) ffmpegthumbnailer -i "$f" -o "$tmp" -s "$size" -t 5 -c png ;;
            ffmpeg) ffmpeg -nostdin -loglevel error -y -ss 0.4 -i "$f" -frames:v 1 -vf "scale=$size:-2" "$tmp"
                [ -s "$tmp" ] || ffmpeg -nostdin -loglevel error -y -i "$f" -frames:v 1 -vf "scale=$size:-2" "$tmp" ;;
        esac >/dev/null 2>&1 && [ -s "$tmp" ] && mv -f "$tmp" "$t" && printf "T\t%s\t%s\n" "$f" "$t"
        rm -f "$tmp"
    ' sh
}

if [ "$1" = --make ]; then
    cache=$2
    size=${3:-512}
    kind=$4
    shift 4
    mkdir -p "$cache"
    printf '%s\n' "$@" | make_thumbs "$kind"
    exit 0
fi

dir=$1
cache=$2
size=${3:-512}
skip1=${4:-/nonexistent/1}
skip2=${5:-/nonexistent/2}
kind=${6:-pictures}
listOnly=${7:-}

[ -d "$dir" ] || {
    echo E
    exit 0
}
mkdir -p "$cache"

if [ "$kind" = videos ]; then
    list=$(find -L "$dir" -maxdepth 3 -type f \( -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' \
        -o -iname '*.mov' -o -iname '*.m4v' \) -print 2>/dev/null | sort -fV)
else
    list=$(find -L "$dir" -maxdepth 3 \( -path "$skip1" -o -path "$skip2" \) -prune -o -type f \( -iname '*.jpg' \
        -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.jxl' \
        -o -iname '*.avif' \) -print 2>/dev/null | sort -fV)
fi
[ -n "$list" ] && printf '%s\n' "$list" | sed 's/^/F\t/'
echo E
[ -n "$list" ] || exit 0

todo=$(mktemp) || exit 0
trap 'rm -f "$todo"' EXIT
printf '%s\n' "$list" | while IFS= read -r f; do
    t=$(thumb "$f")
    if [ -s "$t" ] && [ "$t" -nt "$f" ]; then
        printf 'T\t%s\t%s\n' "$f" "$t"
    else
        printf '%s\n' "$f" >>"$todo"
    fi
done
[ -s "$todo" ] || exit 0

if [ "$listOnly" = list ]; then
    sed 's/^/M\t/' "$todo"
    exit 0
fi
make_thumbs "$kind" <"$todo"
