#!/bin/sh
# Exporta el juego a un proyecto de Xcode, lo compila para el simulador de iPhone sin firmar,
# lo instala y lo lanza. Uso, desde la raíz del proyecto:
#   tools/ios_simulador.sh [carpeta_de_salida] [nombre_del_simulador]
# Por defecto: ../builds/ios y "iPhone 18 Pro". Arranca sin sonido (--audio-driver Dummy);
# con SONIDO=1 delante, con sonido. Con DEMO=1 entra directo en una partida (BDC_DEMO, sin
# teclado no se puede salir del título hasta que haya controles táctiles); BDC_SEED fija la semilla.
# Con SOLO_COMPILAR=1 exporta y compila sin arrancar el simulador. Con EQUIPO=<Team ID> el
# proyecto de Xcode exportado (<salida>/xcode) queda con ese equipo, para firmar en un iPhone. Hace falta Xcode y las plantillas de
# exportación de Godot 4.7.2 (con ios.zip). No necesita cuenta de Apple ni Team ID.
set -eu

RAIZ=$(cd "$(dirname "$0")/.." && pwd)
SALIDA=${1:-"$RAIZ/../builds/ios"}
SIMULADOR=${2:-"iPhone 18 Pro"}
GODOT=${GODOT:-godot}
BUNDLE_ID="com.aguzman.bodegasdeceniza"
NOMBRE="Bodegas de Ceniza"

mkdir -p "$SALIDA"
SALIDA=$(cd "$SALIDA" && pwd)
case "$SALIDA" in
	"$RAIZ"|"$RAIZ"/*) echo "La salida debe quedar fuera del proyecto: $SALIDA" >&2; exit 1 ;;
esac

# 1. Copia del proyecto con un Team ID. Godot no exporta a iOS con el Team ID vacío; para el
#    simulador no se firma nada y vale uno de relleno. Para el iPhone real, EQUIPO=<Team ID>
#    deja el proyecto de Xcode listo para firmar. Así el preset del repositorio no cambia.
EQUIPO=${EQUIPO:-SIMULADOR0}
echo "== Copiando el proyecto"
rsync -a --delete --exclude .git --exclude export "$RAIZ/" "$SALIDA/proyecto/"
sed -i '' "s/^application\/app_store_team_id=\"\"/application\/app_store_team_id=\"$EQUIPO\"/" \
	"$SALIDA/proyecto/export_presets.cfg"

# 2. Export del proyecto de Xcode (solo el proyecto: application/export_project_only=true).
echo "== Exportando con Godot"
rm -rf "$SALIDA/xcode"
mkdir -p "$SALIDA/xcode"
"$GODOT" --headless --path "$SALIDA/proyecto" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$SALIDA/proyecto" --export-debug "iOS" "$SALIDA/xcode/$NOMBRE.xcodeproj" \
	>"$SALIDA/export.log" 2>&1 || true
[ -f "$SALIDA/xcode/$NOMBRE.pck" ] || { tail -20 "$SALIDA/export.log" >&2; echo "El export de Godot falló" >&2; exit 1; }

# 3. La porción de simulador de la plantilla oficial solo trae x86_64: se le añade arm64
#    a partir de la librería de dispositivo (ver tools/ios_simulador_arm64.py).
echo "== Preparando libgodot para el simulador arm64"
XCF="$SALIDA/xcode/$NOMBRE.xcframework"
SIM_LIB="$XCF/ios-arm64_x86_64-simulator/libgodot.a"
if ! lipo -archs "$SIM_LIB" | grep -q arm64; then
	python3 -I "$RAIZ/tools/ios_simulador_arm64.py" "$XCF/ios-arm64/libgodot.a" "$SIM_LIB" "$SALIDA/libgodot_sim.a"
	mv "$SALIDA/libgodot_sim.a" "$SIM_LIB"
fi

# La librería de dispositivo usa dos constantes de Metal que el SDK del simulador no exporta.
# El juego usa gl_compatibility (no Metal), así que basta con definirlas en un objeto aparte.
cat >"$SALIDA/metal_sim.m" <<'FIN'
#import <Foundation/Foundation.h>
NSString *const MTLIOErrorDomain = @"MTLIOErrorDomain";
NSString *const MTLTensorDomain = @"MTLTensorDomain";
FIN
xcrun --sdk iphonesimulator clang -c -target arm64-apple-ios16.0-simulator \
	"$SALIDA/metal_sim.m" -o "$SALIDA/metal_sim.o"

# 4. Compilación para el simulador (arm64), sin firma. Xcode elige del .xcframework la
#    porción ios-arm64_x86_64-simulator.
echo "== Compilando con xcodebuild"
xcodebuild -project "$SALIDA/xcode/$NOMBRE.xcodeproj" -scheme "$NOMBRE" \
	-configuration Debug -sdk iphonesimulator -destination "generic/platform=iOS Simulator" ARCHS=arm64 \
	-derivedDataPath "$SALIDA/derived" \
	CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" DEVELOPMENT_TEAM="" \
	OTHER_LDFLAGS='$(inherited) "'"$SALIDA/metal_sim.o"'"' \
	build -quiet
APP="$SALIDA/derived/Build/Products/Debug-iphonesimulator/$NOMBRE.app"
[ -d "$APP" ] || { echo "No se encontró la app compilada: $APP" >&2; exit 1; }

if [ "${SOLO_COMPILAR:-0}" = 1 ]; then
	echo "== Compilado (sin simulador): $APP"
	exit 0
fi

# 5. Arranca el simulador (si no lo estaba), instala y lanza.
echo "== Instalando en $SIMULADOR"
xcrun simctl boot "$SIMULADOR" 2>/dev/null || true
xcrun simctl bootstatus "$SIMULADOR" -b >/dev/null
# La ventana de Simulator.app es opcional: simctl funciona sin ella.
open -b com.apple.iphonesimulator 2>/dev/null || true
xcrun simctl terminate "$SIMULADOR" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl install "$SIMULADOR" "$APP"
# simctl pasa a la app las variables SIMCTL_CHILD_*.
if [ "${DEMO:-0}" = 1 ]; then
	export SIMCTL_CHILD_BDC_DEMO=partida
fi
if [ -n "${BDC_SEED:-}" ]; then
	export SIMCTL_CHILD_BDC_SEED="$BDC_SEED"
fi
# Sin sonido salvo con SONIDO=1 (las pruebas nocturnas no deben hacer ruido).
if [ "${SONIDO:-0}" = 1 ]; then
	xcrun simctl launch "$SIMULADOR" "$BUNDLE_ID"
else
	xcrun simctl launch "$SIMULADOR" "$BUNDLE_ID" --audio-driver Dummy
fi
echo "== Lanzado. Log de Godot: xcrun simctl spawn \"$SIMULADOR\" log stream --predicate 'subsystem == \"$BUNDLE_ID\"'"
echo "== El simulador usa todos los núcleos: apágalo al acabar con: xcrun simctl shutdown all"
