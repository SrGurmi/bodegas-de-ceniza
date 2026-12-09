#!/usr/bin/env bash
# Revisa los zips que deja tools/exportar.sh: que tengan los ficheros esperados con un tamaño
# razonable y que cada .pck arranque con Godot en headless y cargue la pantalla de título sin
# errores. Lo usa también el workflow de release antes de subir nada.
# Uso: tools/comprobar_builds.sh <carpeta_con_zips> [version]
#   GODOT=/ruta/a/godot cambia el ejecutable de Godot (por defecto, `godot` del PATH).
set -euo pipefail

DIR="${1:?Uso: tools/comprobar_builds.sh <carpeta_con_zips> [version]}"
DIR="$(cd "$DIR" && pwd -P)"
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
VERSION="${2:-$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)}"
APP="$(sed -n 's/^config\/name="\(.*\)"/\1/p' project.godot)"
NAME="BodegasDeCeniza"
TITLE_SCENE="res://scenes/ui/title_screen.tscn"
# Fotogramas que se deja correr el juego antes de salir.
FRAMES=120

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FALLOS=0

fallo() {
	echo "  FALLO: $*" >&2
	FALLOS=$((FALLOS + 1))
}

# Comprueba que <fichero> exista dentro de la carpeta extraída y pese al menos <bytes>.
espera() {
	local path="$1" min="$2" size
	if [ ! -f "$path" ]; then
		fallo "falta ${path#"$TMP"/}"
		return
	fi
	size=$(wc -c < "$path" | tr -d ' ')
	if [ "$size" -lt "$min" ]; then
		fallo "${path#"$TMP"/} pesa $size bytes (mínimo $min)"
	else
		echo "  ok ${path#"$TMP"/} ($size bytes)"
	fi
}

# Arranca el .pck sin ventana ni sonido desde una carpeta vacía (sin project.godot al lado, para que
# no se cuele el proyecto) y con HOME temporal, para no tocar el user:// real del jugador.
arranca() {
	local pck="$1" plat="$2" log="$TMP/$plat.log"
	[ -f "$pck" ] || return
	mkdir -p "$TMP/run-$plat/home"
	if ! (cd "$TMP/run-$plat" && HOME="$TMP/run-$plat/home" XDG_DATA_HOME="$TMP/run-$plat/home" \
		"$GODOT" --headless --audio-driver Dummy --verbose --main-pack "$pck" --quit-after "$FRAMES" \
		> "$log" 2>&1); then
		fallo "$plat: Godot ha terminado con error (ver abajo)"
		tail -20 "$log" >&2
		return
	fi
	if ! grep -q "Completed load for: '$TITLE_SCENE'" "$log"; then
		fallo "$plat: no se ha cargado $TITLE_SCENE"
	fi
	# Los avisos de recursos u objetos vivos al salir son del cierre forzado y no cuentan.
	local errores
	errores=$(grep -E "SCRIPT ERROR|^ERROR|Parse Error" "$log" \
		| grep -v -E "still in use at exit|leaked at exit" || true)
	if [ -n "$errores" ]; then
		fallo "$plat: errores al arrancar:"
		echo "$errores" | head -10 >&2
	else
		echo "  ok arranca y carga el título ($FRAMES fotogramas)"
	fi
}

PLATAFORMAS="windows linux macos web"
# Las de arm64 son opcionales (ARM64=1 en tools/exportar.sh): se revisan si están.
for plat in windows-arm64 linux-arm64; do
	[ -f "$DIR/$NAME-$VERSION-$plat.zip" ] && PLATAFORMAS="$PLATAFORMAS $plat"
done

for plat in $PLATAFORMAS; do
	zip="$DIR/$NAME-$VERSION-$plat.zip"
	echo "== $plat"
	if [ ! -f "$zip" ]; then
		fallo "no existe $zip"
		continue
	fi
	mkdir -p "$TMP/$plat"
	unzip -q "$zip" -d "$TMP/$plat"
	case "$plat" in
		windows | windows-arm64)
			base="$TMP/$plat/$NAME-$VERSION-$plat"
			espera "$base/$NAME.exe" 10000000
			espera "$base/$NAME.pck" 1000000
			arranca "$base/$NAME.pck" "$plat"
			;;
		linux | linux-arm64)
			base="$TMP/$plat/$NAME-$VERSION-$plat"
			exe="$NAME.x86_64"
			[ "$plat" = "linux-arm64" ] && exe="$NAME.arm64"
			espera "$base/$exe" 10000000
			espera "$base/$NAME.pck" 1000000
			if ! unzip -Z "$zip" "$NAME-$VERSION-$plat/$exe" | grep -q '^-rwx'; then
				fallo "el ejecutable de Linux no tiene permiso de ejecución dentro del zip"
			fi
			arranca "$base/$NAME.pck" "$plat"
			;;
		macos)
			base="$TMP/$plat/$APP.app/Contents"
			espera "$base/MacOS/$APP" 10000000
			espera "$base/Resources/$APP.pck" 1000000
			espera "$base/Resources/icon.icns" 1000
			espera "$base/Info.plist" 100
			if [ -f "$base/Info.plist" ] && ! grep -q "<string>$VERSION</string>" "$base/Info.plist"; then
				fallo "Info.plist no lleva la versión $VERSION"
			fi
			arranca "$base/Resources/$APP.pck" "$plat"
			;;
		web)
			base="$TMP/$plat"
			espera "$base/index.html" 1000
			espera "$base/index.js" 10000
			espera "$base/index.wasm" 1000000
			espera "$base/index.pck" 1000000
			# Sin hilos: así funciona sin cabeceras COOP/COEP (GitHub Pages, itch.io).
			if [ -f "$base/index.html" ] && ! grep -q "GODOT_THREADS_ENABLED = false" "$base/index.html"; then
				fallo "la build Web usa hilos (necesitaría COOP/COEP)"
			fi
			arranca "$base/index.pck" "$plat"
			;;
	esac
done

if [ "$FALLOS" -gt 0 ]; then
	echo "$FALLOS fallo(s) en las builds" >&2
	exit 1
fi
echo "Builds correctas"
