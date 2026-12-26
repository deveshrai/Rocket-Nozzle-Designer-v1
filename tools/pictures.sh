#!/bin/sh
# The README's pictures: tools/pictures.sh <the built `pictures` program> <ffmpeg>
set -e
cd "$(dirname "$0")/.."
work=$(mktemp -d)
"$1" "$work"
for f in profile flow model cluster upper-stage; do
    "$2" -v error -y -i "$work/$f.png" -vf scale=1600:-1:flags=lanczos "docs/$f.png"
done
for f in altitude model flow; do
    "$2" -v error -y -framerate 20 -i "$work/$f/%04d.png" -vf \
        "scale=1000:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" \
        "docs/$f.gif"
done
echo "The frames are in $work"
