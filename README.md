# Bodegas de Ceniza

[![Tests](https://github.com/SrGurmi/bodegas-de-ceniza/actions/workflows/tests.yml/badge.svg?branch=development)](https://github.com/SrGurmi/bodegas-de-ceniza/actions/workflows/tests.yml)
[![Release](https://img.shields.io/github/v/release/SrGurmi/bodegas-de-ceniza)](https://github.com/SrGurmi/bodegas-de-ceniza/releases/latest)

Roguelike twin-stick de mazmorras con vista cenital, sala por sala, hecho en Godot 4.

**Nix**, aprendiz de alquimista, desciende por las bodegas de la Torre de Ceniza para recuperar
la Piedra Madre que su maestra dejó caer por el pozo de destilación. Cada planta es una bodega
más profunda y más vieja, con sus propios enemigos y un jefe al final.

## Hoja de ruta

![Grafo de sprints](docs/img/sprints-light.png)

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
| S13 | Lanzamiento en escritorio: Windows, Linux, macOS y Web | 🔄 |
| S14 | iPhone: controles táctiles y build para iOS | 🔄 |
| S15 | Android: controles táctiles y build para Android | ⏳ |

## Características

- **4 plantas** generadas proceduralmente (10-15 salas cada una) con tesoro, tienda, sala
  secreta y desafío opcional, más una planta final con la Piedra Madre.
- **4 jefes**, uno por planta, con dos fases.
- **11 enemigos** con comportamientos distintos: perseguir, torreta, carga, salto, división…
- **60 objetos pasivos, 11 activos y 15 sinergias.** El disparo se modifica con veneno, fuego,
  rebote, órbita, minas, Midas y más. La lista completa está en [docs/OBJETOS.md](docs/OBJETOS.md).
- Monedas, bombas, llaves, cofres y tienda.
- Arte pixel generado por código, efectos de sonido y música CC0.
- Partidas reproducibles por semilla.
- Teclado y mando.

## Controles

| Acción | Teclado | Mando |
|---|---|---|
| Moverse | WASD | Stick izquierdo |
| Disparar | Flechas | Stick derecho |
| Bomba | E | A |
| Objeto activo | Espacio | X |
| Mapa | Tab | Y |
| Pausa | Esc | Start |
| Reiniciar partida | Mantener R | — |
| Pantalla completa | F11 / Alt+Intro | — |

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
```

En builds de depuración, F1 activa los atajos: G invencible, K limpiar sala, N saltar a la
siguiente sala, I darse un objeto.

### Exportar

Hacen falta las plantillas de exportación de Godot 4.7.2
(Editor › Gestionar plantillas de exportación).

```sh
godot --headless --export-release "macOS" "export/macos/Bodegas de Ceniza.zip"
godot --headless --export-release "Web" export/web/index.html
```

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

### Ramas

- `main`: solo releases.
- `development`: rama de trabajo. Los cambios llegan a `main` al publicar una versión.

## Créditos

El arte y el código son originales. Los efectos de sonido, la música y las fuentes son de
dominio público (CC0); el detalle está en [CREDITS.md](CREDITS.md).
