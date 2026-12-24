#!/bin/sh
# Lays stills side by side. film/sheet.sh out.png a b c d
out=$1; shift; i=""; n=0
for f in "$@"; do i="$i -i build/film/$f.png"; n=$((n+1)); done
ffmpeg -v error -y $i -filter_complex "hstack=inputs=$n,scale=iw*0.62:-1" "$out"
