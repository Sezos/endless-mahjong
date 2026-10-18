#!/bin/bash
# Builds the 9:16 ad videos (1080x1920, 15 s): 12 s of real self-played gameplay under the caption band, then the
# end card; the theme's own music, faded. Inputs: Builds/ua/raw/*.mov (tools/record-demo.sh) and
# Builds/ua/cards/*.png (tools/ad-cards.swift). Output: Builds/ua/<name>.mp4.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
make() { # <name> <raw clip> <start s> <music theme>
  local name="$1" raw="$2" ss="$3" theme="$4"
  ffmpeg -v error -y -ss "$ss" -t 12 -i "$raw" -loop 1 -t 12 -i "Builds/ua/cards/$name-caption.png" \
    -loop 1 -t 3 -i "Builds/ua/cards/$name-endcard.png" -i "assets/audio/music_$theme.m4a" -filter_complex "
    [0:v]fps=30,scale=1080:-2:flags=lanczos,crop=1080:1920:0:0,setsar=1[g];
    [g][1:v]overlay=0:0:format=auto,format=yuv420p[a];
    [2:v]fps=30,scale=1080:1920,setsar=1,format=yuv420p,fade=t=in:st=0:d=0.4[e];
    [a][e]concat=n=2:v=1:a=0[v];
    [3:a]atrim=0:15,asetpts=N/SR/TB,afade=t=in:st=0:d=0.8,afade=t=out:st=13.5:d=1.5,volume=0.9[m]" \
    -map "[v]" -map "[m]" -c:v libx264 -preset slow -crf 19 -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart \
    -r 30 -t 15 "Builds/ua/$name.mp4"
  echo "built Builds/ua/$name.mp4"
}
make big-tiles Builds/ua/raw/garden-l6.mov 3 garden
make no-timer Builds/ua/raw/beach-hint-l9.mov 3 beach
make new-board Builds/ua/raw/autumn-l4.mov 2 autumn
