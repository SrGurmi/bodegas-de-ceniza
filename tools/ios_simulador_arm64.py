#!/usr/bin/env python3
"""Crea un libgodot.a para el simulador de iOS en Mac con Apple Silicon.

La plantilla oficial de Godot 4.7.2 (ios.zip) trae la porción del simulador solo en x86_64,
y Xcode no la enlaza para arm64. Este script toma la librería de dispositivo (ios-arm64), marca
cada objeto como "iOS Simulator" (el código máquina arm64 es el mismo) y la une con
la de x86_64 en una librería universal. Los objetos ya traen LC_BUILD_VERSION (plataforma 2, iOS),
así que basta con cambiar ese campo a 7 (simulador) en el sitio; `vtool` no sirve porque quiere
más espacio para los comandos de carga del que dejan los .o.

Uso: tools/ios_simulador_arm64.py <libgodot.a ios-arm64> <libgodot.a simulador x86_64> <salida.a>
"""

import os
import struct
import subprocess
import sys
import tempfile

MH_MAGIC_64 = 0xFEEDFACF
LC_BUILD_VERSION = 0x32
LC_VERSION_MIN_IPHONEOS = 0x25
PLATAFORMA_IOS = 2
PLATAFORMA_SIMULADOR = 7


def miembros(ruta):
    """Lee un .a con formato BSD (nombres largos `#1/N`). Devuelve [(nombre, bytes)].
    Se lee a mano porque `ar x` pisa los objetos que comparten nombre (hay decenas)."""
    with open(ruta, "rb") as f:
        datos = f.read()
    if not datos.startswith(b"!<arch>\n"):
        raise SystemExit("%s no es un archivo ar" % ruta)
    pos = 8
    salida = []
    while pos + 60 <= len(datos):
        cab = datos[pos:pos + 60]
        nombre = cab[0:16].decode().strip()
        tam = int(cab[48:58].decode().strip())
        pos += 60
        cuerpo = datos[pos:pos + tam]
        if nombre.startswith("#1/"):
            largo = int(nombre[3:])
            nombre = cuerpo[:largo].rstrip(b"\0").decode()
            cuerpo = cuerpo[largo:]
        if not nombre.startswith("__.SYMDEF"):
            salida.append((nombre, cuerpo))
        pos += tam + (tam % 2)
    return salida


def a_simulador(obj, nombre):
    """Cambia la plataforma de LC_BUILD_VERSION de iOS a iOS Simulator en un Mach-O arm64."""
    obj = bytearray(obj)
    magic, _, _, _, ncmds, _, _ = struct.unpack_from("<IiiIIII", obj, 0)
    if magic != MH_MAGIC_64:
        raise SystemExit("%s no es un Mach-O de 64 bits" % nombre)
    pos = 32
    cambiados = 0
    for _ in range(ncmds):
        cmd, tam = struct.unpack_from("<II", obj, pos)
        if cmd == LC_BUILD_VERSION:
            plataforma = struct.unpack_from("<I", obj, pos + 8)[0]
            if plataforma == PLATAFORMA_IOS:
                struct.pack_into("<I", obj, pos + 8, PLATAFORMA_SIMULADOR)
                cambiados += 1
        elif cmd == LC_VERSION_MIN_IPHONEOS:
            raise SystemExit("%s usa LC_VERSION_MIN_IPHONEOS; hace falta otra conversión" % nombre)
        pos += tam
    if cambiados == 0:
        raise SystemExit("%s no tiene LC_BUILD_VERSION de iOS" % nombre)
    return bytes(obj)


def main():
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    disp, sim_x86, salida = sys.argv[1:]
    with tempfile.TemporaryDirectory() as tmp:
        objetos = []
        for i, (nombre, cuerpo) in enumerate(miembros(disp)):
            ruta = os.path.join(tmp, "%05d_%s" % (i, nombre))
            with open(ruta, "wb") as f:
                f.write(a_simulador(cuerpo, nombre))
            objetos.append(ruta)
        lista = os.path.join(tmp, "objetos.txt")
        with open(lista, "w") as f:
            f.write("\n".join(objetos))
        arm64 = os.path.join(tmp, "libgodot_arm64_sim.a")
        subprocess.check_call(["xcrun", "libtool", "-static", "-no_warning_for_no_symbols",
                               "-o", arm64, "-filelist", lista])
        subprocess.check_call(["lipo", "-create", arm64, sim_x86, "-output", salida])
    print("Librería del simulador (arm64 + x86_64): %s" % salida)


if __name__ == "__main__":
    main()
