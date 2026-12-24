#!/usr/bin/env bash
# Genera la música y los efectos de sonido OGG de CatSoul (mono, 44.1 kHz, Vorbis).
# Requiere: python3 y ffmpeg con libvorbis.
set -euo pipefail
cd "$(dirname "$0")/.."

python3 tools/gen_audio.py

mkdir -p assets/audio/music assets/audio/sfx
for dir in music sfx; do
  for wav in assets/audio/_wav/"$dir"/*.wav; do
    [ -e "$wav" ] || continue
    base="$(basename "$wav" .wav)"
    ffmpeg -y -loglevel error -i "$wav" -c:a libvorbis -ac 1 -ar 44100 -q:a 4 "assets/audio/$dir/$base.ogg"
  done
done

echo "Audio OGG generado:"
ls -lh assets/audio/music assets/audio/sfx
