# Bodegas de Ceniza

[![Tests](https://github.com/SrGurmi/bodegas-de-ceniza/actions/workflows/tests.yml/badge.svg?branch=development)](https://github.com/SrGurmi/bodegas-de-ceniza/actions/workflows/tests.yml)
[![Release](https://img.shields.io/github/v/release/SrGurmi/bodegas-de-ceniza)](https://github.com/SrGurmi/bodegas-de-ceniza/releases/latest)

Roguelike twin-stick de mazmorras con vista cenital, sala por sala, hecho en Godot 4.

![Nix entra en la sala del tesoro, coge un objeto y limpia una sala de la Despensa](docs/img/juego.gif)

**Nix**, aprendiz de alquimista, desciende por las bodegas de la Torre de Ceniza para recuperar
la Piedra Madre que su maestra dejó caer por el pozo de destilación. Cada planta es una bodega
más profunda y más vieja, con sus propios enemigos y un jefe al final.

## Descargar y jugar

Juega en el navegador o descárgalo en **[itch.io](https://srgurmi.itch.io/bodegas-de-ceniza)** (gratis; si te gusta,
puedes dejar una donación). También está en [Releases](https://github.com/SrGurmi/bodegas-de-ceniza/releases/latest):

| Sistema | Fichero | Cómo abrirlo |
|---|---|---|
| Windows 10/11 (64 bits) | `BodegasDeCeniza-<versión>-windows.zip` | Descomprime y abre `BodegasDeCeniza.exe`. Si Windows avisa, pulsa *Más información* → *Ejecutar de todas formas*. |
| macOS 11 o posterior (Intel y Apple Silicon) | `BodegasDeCeniza-<versión>-macos.zip` | Descomprime y, la primera vez, clic derecho sobre `Bodegas de Ceniza.app` → **Abrir**. |
| Linux (x86_64) | `BodegasDeCeniza-<versión>-linux.zip` | Descomprime y ejecuta `./BodegasDeCeniza.x86_64`. |
| Navegador | `BodegasDeCeniza-<versión>-web.zip` | Súbelo a un alojamiento web o sírvelo en local (`python3 -m http.server`) y abre `index.html`. |

En Windows y Linux, el `.pck` tiene que estar en la misma carpeta que el ejecutable. Las builds no
están firmadas ni notarizadas.

## Hoja de ruta

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/img/sprints-dark.png">
  <img alt="Grafo de sprints" src="docs/img/sprints-light.png">
</picture>

| Sprint | Contenido | Estado |
|---|---|---|
| S1 | Proyecto base: jugador, disparo, colisiones | ✅ |
| S2 | Enemigos, vida, daño y game over | ✅ |
| S3 | Generación de plantas, puertas, minimapa y transiciones | ✅ |
| S4 | Recogibles, bombas, llaves, cofres, tienda y sala secreta | ✅ |
| S5 | Objetos y sinergias | ✅ |
| S6 | Jefes y progresión entre plantas | ✅ |
| S7 | Pulido: arte, sonido, música, menús y exportación | ✅ |
| S8 | Repositorio, integración continua y primera release | ✅ |
| S9 | Equilibrio de dificultad con partidas reales | ✅ |
| S10 | Más contenido: enemigos, salas, variantes de jefe | ✅ |
| S11 | Progresión entre partidas: desbloqueos y logros | ✅ |
| S12 | Accesibilidad y UX: controles, idiomas, guardado | ✅ |
| S13 | Lanzamiento en escritorio: Windows, Linux, macOS y Web | ✅ |
| S14 | iPhone: controles táctiles y build para iOS | 🔄 en pruebas |
| S15 | Android: controles táctiles y build para Android | 🔄 preset preparado |

## Características

- **4 plantas** generadas proceduralmente (10-15 salas cada una) con tesoro, tienda, sala
  secreta y desafío opcional, más una planta final con la Piedra Madre.
- **4 jefes**, uno por planta, con dos fases, y una variante rara de cada uno.
- **14 enemigos** con comportamientos distintos (perseguir, torreta, carga, salto, división…) y
  **6 tipos de campeón** con efectos propios.
- **70 objetos pasivos, 12 activos y 18 sinergias**, y **12 reactivos** de un solo uso que hay que
  identificar. El disparo se modifica con veneno, fuego,
  rebote, órbita, minas, Midas y más. La lista completa está en [docs/OBJETOS.md](docs/OBJETOS.md).
- Monedas, bombas, llaves, cofres y tienda. Las llaves abren las puertas con candado (la tienda
  siempre; el tesoro desde la planta 3) y los cofres dorados: basta con tocarlos. Algunos cofres
  guardan un objeto.
- Salas de laboratorio, crisol maldito y pila de transmutación, además de altar y mesa de apuestas.
- Tres aprendices: Nix, Vela y Orso, que carga sus disparos.
- Modo Ceniza (difícil) tras vencer a la Piedra Madre.
- Galería con todos los objetos y reactivos descubiertos, logros y estadísticas, en español e inglés.
- Arte pixel generado por código, efectos de sonido y música CC0.
- Partidas reproducibles por semilla.
- Teclado, mando y pantalla táctil.

## Controles

| Acción | Teclado | Mando |
|---|---|---|
| Moverse | WASD | Stick izquierdo |
| Disparar | Flechas | Stick derecho |
| Bomba | E | A |
| Objeto activo | Espacio | X |
| Beber reactivo | Q | LB |
| Mapa | Tab | Y |
| Pausa | Esc | Start |
| Reiniciar partida | Mantener R | — |
| Pantalla completa | F11 / Alt+Intro | — |

Táctil: el pulgar izquierdo mueve y el derecho dispara; hay botones de bomba, objeto y pausa.
En Opciones › Controles táctiles se eligen Auto/Sí/No, el tamaño, la opacidad y el modo zurdo.

## Cómo jugar desde el código

Requisitos: [Godot 4.7](https://godotengine.org/download) (versión estándar, no .NET).

```sh
git clone https://github.com/SrGurmi/bodegas-de-ceniza.git
cd bodegas-de-ceniza
godot --path .
```

O abre `project.godot` desde el gestor de proyectos de Godot y pulsa **Ejecutar** (F5).

Para jugar con una semilla fija: `BDC_SEED=123 godot --path .`

## Desarrollo

```sh
# Importar y compilar
godot --headless --quit

# Tests (GUT)
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit

# Regenerar contenido (tileset, plantillas de sala, objetos)
tools/gen_content.sh

# Regenerar la lista de objetos
godot --headless -s res://tools/generate_docs.gd

# Regenerar el GIF del README (necesita ffmpeg y gifski)
tools/grabar_gif.sh
```

En builds de depuración, F1 activa los atajos: G invencible, K limpiar sala, N saltar a la
siguiente sala, I darse un objeto.

### Exportar

Hacen falta las plantillas de exportación de Godot 4.7.2
(Editor › Gestionar plantillas de exportación).

```sh
tools/exportar.sh ~/builds/0.2.0             # Windows, Linux, macOS y Web + un zip por plataforma
ARM64=1 tools/exportar.sh ~/builds/0.2.0     # además, Windows y Linux arm64
tools/comprobar_builds.sh ~/builds/0.2.0     # revisa los zips y arranca cada .pck hasta el título
```

La carpeta de salida tiene que estar fuera del proyecto. Al empujar un tag `vX.Y.Z` (igual a
`config/version`), el workflow **Release** pasa los tests, exporta, comprueba las builds y crea un
borrador de release con los zips. Lanzado a mano, solo deja los zips como artefactos.

**iOS (en pruebas).** Hacen falta Xcode y las plantillas de Godot 4.7.2.
`tools/ios_simulador.sh` exporta, compila sin firmar, instala y lanza en el simulador de iPhone
(`SOLO_COMPILAR=1` solo compila, `DEMO=1` entra directo en partida, `SONIDO=1` con sonido). El
workflow **iOS** compila la app en cada tag o a mano. **Android**: preset preparado, sin probar.

### Estructura

| Carpeta | Contenido |
|---|---|
| `autoload/` | Singletons: estado de partida, audio, música, ajustes, efectos |
| `game/` | Lógica pura: generador de plantas, objetos, sinergias, estadísticas |
| `scenes/` | Jugador, enemigos, jefes, salas, objetos e interfaz |
| `art/` | Sprites generados por código, tileset y fuentes |
| `content/` | Recursos generados: enemigos, objetos y plantillas de sala |
| `audio/` | Efectos y música |
| `tools/` | Generadores de contenido, documentación y pruebas automáticas |
| `tests/` | Tests GUT |
| `docs/` | Lista de objetos e imágenes |

Las decisiones técnicas están en [DESIGN.md](DESIGN.md).


## Créditos

El arte y el código son originales. Los efectos de sonido, la música y las fuentes son de
dominio público (CC0); el detalle está en [CREDITS.md](CREDITS.md).

## Licencia

El código y el arte se publican con licencia [MIT](LICENSE). Los recursos CC0 de
[CREDITS.md](CREDITS.md) siguen siendo de dominio público, y el addon GUT de `addons/gut` tiene
su propia licencia.
