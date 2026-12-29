#!/usr/bin/env bash
# Graba docs/img/juego.gif: una partida guionizada con la semilla 33 (sala del tesoro arriba y una
# sala de combate abajo), capturada fotograma a fotograma con tools/playtest.gd.
# Uso: tools/grabar_gif.sh [salida.gif]. Necesita ffmpeg y gifski (brew install ffmpeg gifski).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
OUT="${1:-docs/img/juego.gif}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

GUION="1:setting:show_fps=false,2:god,4:give:ojo_de_triton,5:give:sal_de_amonio,6:give:ojo_de_triton,\
10:+move_up,60:-move_up,90:+move_down,200:-move_down,190:+shoot_left,200:+move_left,212:-move_left,\
212:+move_down,222:-move_down,250:-shoot_left,250:+shoot_right,252:+move_right,280:-move_right,\
280:+move_up,300:-move_up,305:spawn:rata_de_bodega:3,305:spawn:chispa_errante:2,\
307:spawn:limo_de_barril:1,320:-shoot_right,320:+shoot_up,322:+move_left,350:-move_left,\
350:-shoot_up,350:+shoot_right,352:tap:bomb,352:+move_down,372:-move_down,375:+move_left,\
395:-move_left,400:-shoot_right,400:+shoot_down,405:+move_right,435:-move_right"
DESDE=14
HASTA=413
CAPTURAS=$(seq "$DESDE" "$HASTA" | sed 's/$/:shot/' | paste -sd, -)

BDC_SEED=33 "$GODOT" --fixed-fps 30 --resolution 1280x720 -s res://tools/playtest.gd -- \
	"$TMP" "$GUION,$CAPTURAS,$((HASTA + 2)):quit_now" > /dev/null 2>&1
# shot_1..shot_400 → f0001..f0400, para que ffmpeg las lea en orden.
for f in "$TMP"/shot_*.png; do
	n="${f##*/shot_}"
	mv "$f" "$TMP/$(printf 'f%04d.png' $((10#${n%.png})))"
done
mkdir "$TMP/gif"
ffmpeg -loglevel error -y -framerate 30 -start_number 1 -i "$TMP/f%04d.png" \
	-vf "format=rgb24,fps=20" "$TMP/gif/f%04d.png"
gifski --fps 20 --quality 85 --width 640 -o "$OUT" "$TMP"/gif/f*.png > /dev/null
ls -l "$OUT"
