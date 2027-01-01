#!/bin/bash
# Regenerates Resources/AppIcon.icns from assets/logo/meetink-icon.svg.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
set_dir="$work/AppIcon.iconset"
mkdir "$set_dir"
sips -s format png assets/logo/meetink-icon.svg --out "$work/icon.png" > /dev/null
for size in 16 32 128 256 512; do
    sips -z $size $size "$work/icon.png" --out "$set_dir/icon_${size}x${size}.png" > /dev/null
    sips -z $((size * 2)) $((size * 2)) "$work/icon.png" --out "$set_dir/icon_${size}x${size}@2x.png" > /dev/null
done
iconutil -c icns "$set_dir" -o Resources/AppIcon.icns
rm -rf "$work"
