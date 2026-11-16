# Bodegas de Ceniza — Documento de diseño

Roguelike twin-stick de mazmorras, vista cenital, sala por sala. Todo el contenido es original.

## Tema

**Nix**, aprendiz de alquimista, desciende por las bodegas de la Torre de Ceniza para recuperar
la Piedra Madre que su maestra dejó caer por el pozo de destilación. Cada planta es una bodega
más profunda y más vieja. Nix dispara **esencia** (gotas verdes de reactivo) con la mano.

Plantas:
1. **Despensa** — almacén de vino y conservas abandonado.
2. **Laboratorio hundido** — alambiques rotos, vapores.
3. **Cripta de los maestros** — tumbas de alquimistas anteriores.
4. **Horno frío** — la cámara del Atanor, donde se fundía la piedra.
5. **El Pozo** (final) — el fondo, con la Piedra Madre.

## Decisiones técnicas

### Renderer: Compatibility
- Juego 2D pixel art sin iluminación avanzada; `gl_compatibility` tiene menos sobrecarga.
- La exportación Web solo funciona con Compatibility. Un único renderer evita mantener dos rutas.

### Resolución y cámara
- Viewport interno 480×270, `stretch/mode=viewport`, `scale_mode=integer`, filtro `Nearest`.
- Sala de 30×14 tiles de 16 px = 480×224 px (interior jugable 28×12).
- La sala se pega al borde inferior de la pantalla; la banda superior de 46 px es para el HUD
  (corazones, monedas/bombas/llaves, objeto activo, minimapa).

### Arte generado por código
- `art/pixel_art.gd`: utilidades (plantillas de texto, círculos, ruido determinista).
- `art/sprites.gd`: todas las definiciones (personajes como plantillas de texto, tiles procedurales).
- `autoload/art.gd`: caché de `ImageTexture` en tiempo de carga (`Art.tex(&"player")`).
- `tools/generate_content.gd` exporta `art/tiles.png` + `art/tileset.tres` para que las plantillas de
  sala sean escenas `.tscn` editables en el editor. Se regenera con `tools/gen_content.sh`.

### Plantillas de sala
- Fuente en texto: `tools/room_layouts.gd` (28×12 caracteres por sala). El generador escribe
  `content/room_templates/<id>.tscn` con `TileMapLayer` + `Marker2D` (meta `role`, `tier`).
- Las plantillas solo contienen el interior (rocas, pinchos, fosos). Suelo y muros los pinta `Room`.
- Puertas en el centro de cada muro (2 tiles). Las plantillas dejan libres esos carriles.

### Capas de colisión
| bit | nombre            | uso                                   |
|-----|-------------------|---------------------------------------|
| 1   | player            | cuerpo del jugador                    |
| 2   | enemy             | cuerpos enemigos                      |
| 3   | player_projectile | esencia del jugador                   |
| 4   | enemy_projectile  | disparos enemigos                     |
| 5   | world             | muros                                 |
| 6   | pickup            | recogibles                            |
| 7   | rock              | rocas (bloquean todo salvo voladores) |
| 8   | pit               | fosos (bloquean a terrestres)         |
| 9   | door              | puertas cerradas                      |
| 10  | hazard            | pinchos, charcos                      |

Constantes en `game/layers.gd`; nunca números sueltos en escenas de código.

### Aleatoriedad
- `Game` tiene tres `RandomNumberGenerator`: `rng_floor`, `rng_loot`, `rng_enemies`.
- Semilla de cada uno = `hash([seed, salt, planta])`. Misma semilla → misma partida.

### Proyectiles
- `ProjectilePool` precrea 96 `Projectile` (Area2D). `fire()` reutiliza; `release()` devuelve al pool.
- Heredan el 35 % de la velocidad del jugador.
- Los `ShotModifier` se enganchan con hooks `on_fire`, `on_physics`, `on_hit`, `on_expire`.

### Estadísticas
- `PlayerStats` (Resource) guarda bases como constantes y recalcula los finales desde la lista de
  objetos (`recalculate(items)`). Vida en medios corazones.

### Plantas
- `game/floor_generator.gd` (puro): árbol de 10-15 salas ramificado desde el inicio; solo se acepta
  una celda con exactamente un vecino, así no hay bucles. Jefe = callejón más lejano; tesoro y
  tienda = callejones cercanos; desafío opcional. La secreta va en la celda vacía con más vecinos
  (nunca junto al jefe) y no cuenta como atajo para las distancias.
- Solo hay una `Room` instanciada; `FloorLayout.RoomInfo` guarda lo persistente (visitada, limpia,
  estado). Las salas se colocan en coordenadas de mundo `celda × 480×224` y la cámara se desliza
  con `Tween` entre ellas.
- `Game.reseed_for_room(cell)` resiembra `rng_loot` y `rng_enemies` con `hash([semilla, sal,
  planta, celda])`: el contenido de una sala no depende del orden de visita.
- Depuración (F1 en builds de debug): G invencible, K limpiar sala, N saltar a la siguiente sala
  no visitada, I darse objeto. `BDC_SEED=123 godot` fija la semilla.

## Hitos
1. ✅ Proyecto base, Input Map, capas, jugador que se mueve y dispara, colisiones con muros y rocas.
2. ✅ Enemigos básicos, vida, daño y game over.
3. ✅ Generación de plantas, puertas, minimapa y transiciones.
4. Recogibles, bombas, llaves, cofres, tienda y sala secreta.
5. Sistema de objetos y sinergias.
6. Jefes y progresión entre plantas.
7. Pulido.

## Verificación
```sh
godot --headless --quit                                    # importa y compila
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
godot -s res://tools/playtest.gd -- /ruta/salida "30:+move_right,60:-move_right,70:shot,80:quit"
```
