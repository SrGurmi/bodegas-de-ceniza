#!/usr/bin/env bash
# Exporta las cuatro plataformas de escritorio y Web en release y empaqueta un zip por plataforma.
# Lo usan el workflow de release (.github/workflows/release.yml) y las builds en local.
# Uso: tools/exportar.sh <carpeta_salida> [version]
#   GODOT=/ruta/a/godot cambia el ejecutable de Godot (por defecto, `godot` del PATH).
#   Sin version, se lee config/version de project.godot.
#   ARM64=1 exporta también Windows arm64 y Linux arm64 (zips -windows-arm64 y -linux-arm64).
# Necesita las plantillas de exportación de la misma versión de Godot.
set -euo pipefail

OUT="${1:?Uso: tools/exportar.sh <carpeta_salida> [version]}"
case "$OUT" in
	/*) ;;
	*) OUT="$PWD/$OUT" ;;
esac
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
VERSION="${2:-$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)}"
NAME="BodegasDeCeniza"

# Las builds nunca van dentro del proyecto: Godot las importaría como recursos.
case "$OUT/" in
	"$PWD/"*) echo "La carpeta de salida no puede estar dentro del proyecto: $OUT" >&2; exit 1 ;;
esac
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd -P)"

# Exporta un preset y falla si Godot no deja el fichero esperado.
exportar() {
	local preset="$1" path="$2"
	echo "== Exportando $preset"
	mkdir -p "$(dirname "$path")"
	"$GODOT" --headless --audio-driver Dummy --export-release "$preset" "$path"
	if [ ! -s "$path" ]; then
		echo "La exportación de $preset no ha generado $path" >&2
		exit 1
	fi
}

rm -rf "$OUT/windows" "$OUT/linux" "$OUT/macos" "$OUT/web" "$OUT/windows-arm64" "$OUT/linux-arm64"
exportar "Windows" "$OUT/windows/$NAME.exe"
exportar "Linux" "$OUT/linux/$NAME.x86_64"
exportar "macOS" "$OUT/macos/$NAME.zip"
exportar "Web" "$OUT/web/index.html"
CARPETAS="windows linux"
if [ "${ARM64:-0}" = "1" ]; then
	exportar "Windows arm64" "$OUT/windows-arm64/$NAME.exe"
	exportar "Linux arm64" "$OUT/linux-arm64/$NAME.arm64"
	CARPETAS="$CARPETAS windows-arm64 linux-arm64"
fi

# Windows y Linux van en una carpeta con el ejecutable y su .pck. -9 gana unos 200 KB por zip.
for plat in $CARPETAS; do
	dir="$NAME-$VERSION-$plat"
	tmp="$(mktemp -d)"
	mkdir "$tmp/$dir"
	cp -p "$OUT/$plat/"* "$tmp/$dir/"
	rm -f "$OUT/$dir.zip"
	(cd "$tmp" && zip -qr -9 -X "$OUT/$dir.zip" "$dir")
	rm -rf "$tmp"
done
# macOS: Godot ya genera el zip con la .app firmada ad hoc.
cp "$OUT/macos/$NAME.zip" "$OUT/$NAME-$VERSION-macos.zip"
# Web: index.html en la raíz del zip, como lo esperan itch.io y otros alojamientos.
rm -f "$OUT/$NAME-$VERSION-web.zip"
(cd "$OUT/web" && zip -q -9 -X "$OUT/$NAME-$VERSION-web.zip" ./*)

ls -l "$OUT"/*.zip
