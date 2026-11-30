#!/usr/bin/env bash
# Edita os clipes já gravados no OBS: recorta a região útil, corta o começo/fim
# e grava mp4 + gif em ~/Videos/dockrail-editado.
#
# uso:
#   ./edit-all.sh                  # pega tudo em ~/Videos de 29/11
#   ./edit-all.sh ~/Videos/outra   # ou uma pasta
#
# tipos:
#   dock    -> barra inferior (recorte 560x100 no centro-inferior)
#   sidebar -> rail vertical na esquerda (recorte 320x720)
#   full    -> sem recorte, só corte de tempo

set -euo pipefail

src_dir="${1:-/home/admin/Videos}"
out_dir="/home/admin/Videos/dockrail-editado"
mkdir -p "$out_dir"

# arquivo|tipo|inicio|duracao
mapa=(
  "2026-11-29 12-25-18.mp4|dock|0|6"
  "2026-11-29 12-25-29.mp4|dock|0|6"
  "2026-11-29 12-25-40.mp4|sidebar|1|6"
  "2026-11-29 12-27-24.mp4|sidebar|1|6"
  "2026-11-29 12-27-39.mp4|sidebar|1|6"
  "2026-11-29 12-29-00.mp4|sidebar|0|3"
  "2026-11-29 12-29-09.mp4|sidebar|0|6"
  "2026-11-29 12-29-19.mp4|sidebar|1|6"
)

for linha in "${mapa[@]}"; do
  IFS='|' read -r file tipo start dur <<<"$linha"
  src="$src_dir/$file"
  [ -f "$src" ] || { echo "falta: $src"; continue; }

  base="${file%.mp4}"; base="${base// /_}"
  case "$tipo" in
    dock)    crop="crop=560:100:360:620"; tag="dock" ;;
    sidebar) crop="crop=320:720:0:0";     tag="sidebar" ;;
    *)       crop="null";                 tag="full" ;;
  esac

  ffmpeg -y -loglevel error -ss "$start" -t "$dur" -i "$src" \
    -vf "$crop" -c:v libx264 -crf 18 -preset veryfast -an \
    "$out_dir/$base-$tag.mp4"

  ffmpeg -y -loglevel error -ss "$start" -t "$dur" -i "$src" \
    -vf "$crop,fps=15,scale=800:-1:flags=lanczos,palettegen" /tmp/epal.png
  ffmpeg -y -loglevel error -ss "$start" -t "$dur" -i "$src" -i /tmp/epal.png \
    -lavfi "$crop,fps=15,scale=800:-1:flags=lanczos[x];[x][1:v]paletteuse" \
    "$out_dir/$base-$tag.gif"

  printf "%-34s %s  mp4 %s  gif %s\n" "$base" "$tag" \
    "$(du -h "$out_dir/$base-$tag.mp4" | cut -f1)" \
    "$(du -h "$out_dir/$base-$tag.gif" | cut -f1)"
done
rm -f /tmp/epal.png
echo "saída: $out_dir"
