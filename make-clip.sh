#!/usr/bin/env bash
# Converte um clipe gravado no OBS em GIF no formato que o README espera.
#
# uso:
#   ./make-clip.sh hero ~/Videos/"2026-11-29 12-25-29.mp4"
#   ./make-clip.sh sidebar ~/Videos/"2026-11-29 12-25-40.mp4" "" 1:5
#
# argumentos:
#   1 nome     hero | autohide | workspaces | pinning | theming | sidebar
#   2 arquivo  o .mp4 gravado no OBS (1280x720)
#   3 região   largura:altura:x:y do recorte (opcional, tem padrão por nome)
#   4 corte    inicio:duracao em segundos, ex. 1:5 (opcional)
#
# padrões para gravação 1280x720 com o dock embaixo e centralizado:
#   dock clássico -> 480:95:400:625   (barra + espaço da ampliação)
#   sidebar       -> 200:720:0:0      (tira vertical na esquerda, sem ampliar)

set -euo pipefail

name="${1:?informe o nome: hero|autohide|workspaces|pinning|theming|sidebar}"
src="${2:?informe o caminho do .mp4 gravado no OBS}"
region="${3:-}"
trim="${4:-}"

if [ -z "$region" ]; then
  if [ "$name" = "sidebar" ]; then region="200:720:0:0"; else region="480:95:400:625"; fi
fi

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$repo/docs/media"
out="$repo/docs/media/$name.gif"

IFS=: read -r w h x y <<<"$region"
crop="crop=$w:$h:$x:$y"

# a sidebar não estica: 200 px de largura é o tamanho real
if [ "$name" = "sidebar" ]; then scale=""; else scale=",scale=800:-1:flags=lanczos"; fi

seek=()
if [ -n "$trim" ]; then
  IFS=: read -r start dur <<<"$trim"
  seek=(-ss "$start" -t "$dur")
fi

tmpdir="$(mktemp -d /tmp/dockrail-clip.XXXXXX)"
trap 'rm -rf "$tmpdir"' EXIT

for fps in 15 12; do
  ffmpeg -y -loglevel error "${seek[@]}" -i "$src" -vf "$crop,fps=$fps$scale,palettegen" "$tmpdir/palette.png"
  ffmpeg -y -loglevel error "${seek[@]}" -i "$src" -i "$tmpdir/palette.png" \
    -lavfi "$crop,fps=$fps$scale[x];[x][1:v]paletteuse" "$out"
  bytes="$(stat -c%s "$out")"
  echo "$name.gif  ${fps}fps  ${bytes} bytes -> $out"
  [ "$bytes" -lt 5000000 ] && exit 0
  echo "passou de 5 MB, tentando 12 fps..."
done

echo "ainda acima de 5 MB: reduza a duração no argumento de corte" >&2
exit 1
