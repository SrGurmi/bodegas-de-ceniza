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
- Viewport interno 640×360, `stretch/mode=viewport`, `scale_mode=integer`, filtro `Nearest`
  (ventana 1280×720 por defecto; 1920×1080 = ×3).
- Proporciones de twin-stick clásico: interior jugable de 15×7 casillas de 32 px (480×224) rodeado
  de muros gruesos en perspectiva (80 px laterales, 68 px arriba/abajo). La sala ocupa la pantalla
  entera; el HUD se dibuja sobre el muro superior. Nix mide ~1 casilla.

### Arte generado por código
- `art/canvas.gd`: lienzo con primitivas sombreadas (elipses con volumen, cajas, polígonos),
  rampas de 5 tonos con desplazamiento de tono, tramado en fronteras y contorno selectivo.
- `art/sprites_actors.gd` (Nix con cabeza/cuerpo separados, enemigos, familiares),
  `art/sprites_world.gd` (fondo de sala por tema, rocas/pinchos/fosos, puertas, decoración,
  antorchas, trampilla), `art/sprites_items.gd` (recogibles, HUD, 39 formas de icono de objeto),
  `art/sprites_bosses.gd` (4 jefes × 2 fases).
- Un tema de color y decoración por planta (`SpritesWorld.THEMES`).
- `autoload/art.gd`: caché de texturas (`Art.tex(&"player_head_0")`, `Art.room_background(planta)`,
  `Art.tileset(planta)`, `Art.item_icon(item)`...).
- `tools/generate_content.gd` exporta `art/tiles.png` + `art/tileset.tres` (tema 1, para el editor),
  las plantillas de sala y los objetos. Se regenera con `tools/gen_content.sh`.
- Recursos externos (sonido, música, fuentes) son CC0: ver `CREDITS.md`. El arte es todo original.

### Plantillas de sala
- Fuente en texto: `game/room_layouts.gd` (15×7 caracteres por sala). El generador escribe
  `content/room_templates/<id>.tscn` con `TileMapLayer` + `Marker2D` (meta `role`, `tier`).
- Las plantillas solo contienen el interior (rocas, pinchos, fosos). Fondo y muros los pone `Room`.
- Puertas de 1 casilla en el centro de cada muro (columna 7 / fila 3); las plantillas dejan libre
  la casilla de la puerta y la contigua. La colisión de muros se construye con huecos en las puertas.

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
- Los `ShotModifier` se enganchan con hooks `on_fire`, `on_physics`, `on_hit`, `on_expire`. Son
  estrategias sin estado compartidas entre lágrimas; lo propio de cada una va en `projectile.data`.
  Implementados en `game/shot_mods.gd`: teledirigida, perforante, espectral, rebote, división,
  fuego, veneno, escarcha, explosiva, relámpago, onda, bumerán, crecimiento, crítico.

### Objetos
- `ItemData` (Resource). Catálogo en texto en `game/item_table.gd` (60 pasivos, 11 activos y
  15 sinergias); el generador escribe `content/items/<id>.tres`. La lista completa para
  jugadores está en `docs/OBJETOS.md` (se regenera con `tools/generate_docs.gd`).
- `Game.add_item()` aplica consumibles, curación, banderas y sinergias; `refresh_build()` recalcula
  estadísticas (`PlayerStats.recalculate`) con los objetos más un ItemData virtual por sinergia.
- Grupos (tesoro, jefe, tienda, secreta) con peso por calidad; nunca se repite un objeto visto.
- Activos con carga por sala limpiada (`game/active_items.gd`). Familiares en `scenes/items/familiar.gd`.

### Reactivos y aprendices
- **Reactivos** (`game/reagents.gd` datos y textos, `game/reagent_effects.gd` efectos): 12 frascos de
  un solo uso que se beben con `use_consumable` (Q / LB, botón táctil al llevar uno). `Game` guarda
  los que se llevan (1, o 2 con la bandera `reagent_pouch`), el aspecto de cada uno en la partida
  (`Reagents.looks_for_seed`: color + marca 5x5 por semilla, la marca sirve sin color) y los
  identificados. Salen como `Pickup.Kind.REAGENT` (recompensas, cofres, tienda, secreta); la
  pausa muestra los que se llevan y el cuaderno de la partida, y la galería los bebidos alguna vez
  (`ProgressData.reagents_known`). Furia y Lastre son bonos de sala (`Game.set_room_bonus`) que se
  borran en `room_entered`.
- **Aprendices** (`game/characters.gd`): Nix, Vela (paleta) y Orso (dibujo propio, regla
  `charge_shot`: mantener el disparo carga una gota; daño x3·f², la llena atraviesa; ver
  `Player._shoot_charged`). Orso se desbloquea bebiendo 6 reactivos distintos.

### Jefes
- `scenes/bosses/boss.gd` (base): vida, fase 2 al 50 %, invulnerable en la presentación, estados
  resistidos, contacto, muerte con secuencia (mata a los esbirros), barra en el HUD.
- Planta 1 Barrica Madre (saltos + anillos), 2 Gran Alambique (abanicos + espirales),
  3 Maestro Hueco (teletransporte + calaveras que persiguen), 4 Atanor (embestidas con rastro de
  fuego + lluvia de brasas). Al vencer: objeto de jefe, corazón y trampilla.
- Cada jefe tiene una variante rara (`Room.BOSS_VARIANT_CHANCE`, elegida en `Room.boss_for_floor`)
  con patrones propios: Barrica Agria (chorros en cruz), Alambique de Verdete (gotas que revientan
  en anillos + cortinas desde el muro), Maestro Áureo (círculos de transmutación + lanzas) y Atanor
  Negro (géiseres de fuego frío + pisotones con doble anillo). Los avisos en el suelo son
  `scenes/bosses/boss_mark.gd`.
- Campeones (`game/champions.gd`): un enemigo de sala puede salir como campeón (probabilidad por
  planta en `Difficulty.CHAMPION_CHANCE_BY_FLOOR`; nunca jefes ni lo que nace de otros enemigos).
  Seis principios (Azufre, Mercurio, Plomo, Sal, Vítreo, Volátil) con efecto propio, más vida, tinte,
  aura con partículas de forma distinta y su símbolo sobre la cabeza (`champion_aura.gd`), y una
  recompensa extra garantizada. La tirada sale de la semilla de cada enemigo: no altera el resto.
- Planta 5, El Pozo: una sala con la Piedra Madre; tocarla gana la partida.

### Menús y ajustes
- Título (`scenes/ui/title_screen.tscn`, escena principal), pausa (Esc/Start), opciones y controles.
- `Settings` guarda en `user://settings.cfg`: volúmenes (buses Master/SFX/Music), pantalla completa,
  tamaño de ventana, disparo en 8 direcciones, temblor, micro pausa al golpear, partículas, FPS.
- `Music` hace fundidos de potencia constante entre pistas: título, una por planta (la 5 es solo
  ambiente), jefe de las plantas 1-2, jefe de las plantas 3-4 y victoria. Al jefe se entra rápido,
  de él se sale despacio y la pista de la planta sigue por donde iba.
- Fin de partida (`scenes/ui/game_over.gd`): planta y tiempo, último golpe (`Game.last_hit`, que
  rellena `Player.hurt` con `RunSummary.cause_from`), enemigos derrotados, monedas gastadas,
  objetos, semilla copiable y aviso de récord (`ProgressData.run_record`).

### Táctil y móvil
- `TouchInput` (autoload) recuerda el último dispositivo usado (toque → táctil; tecla o mando → no)
  y da la zona segura. `TouchControls` (en `Main/UI`) pulsa las mismas acciones del Input Map que
  el teclado; `TouchStick` aparece donde se apoya el dedo, con zona muerta 0,2.
- `Settings` guarda `[touch] mode/size/opacity` (y modo zurdo). Los menús reciben los toques como
  clics (emulación de ratón de Godot).
- En móvil: pantalla completa y escala fraccional siempre, horizontal por sensor, efectos más
  ligeros (`Fx.amount_scale`, `Fx.max_stains`) y 60 Hz en iPhone. La pausa se abre con
  `NOTIFICATION_APPLICATION_FOCUS_OUT`/`_PAUSED` y el progreso se guarda con `_PAUSED`.

### Sensación de golpe
- Micro pausa (`Fx.hit_stop`): al matar (35-60 ms), al recibir daño (70 ms o más) y al vencer a un
  jefe. Pausa el árbol entero, física incluida, así que la lógica solo se retrasa: la misma semilla
  da la misma partida (`tests/test_sensacion.gd`). No se encadena ni levanta otra pausa.
- Temblor de cámara con raíz y tope (`GameCamera.amplitude`); la mitad con "reducir destellos".
- Restos por material (`Fx.remains_for`): esquirlas (vidrio, piedra, corcho), humo (ceniza,
  espíritus) o gotas; rocas, barriles y cajas sueltan astillas o piedras (`Fx.debris`).

### Impactos
- Cuerpo del enemigo/jefe = círculo en los pies (movimiento, muros, contacto). Las lágrimas del
  jugador dan en `ShotHurtbox`, un rectángulo del 80 %×85 % del sprite que sigue al sprite
  (saltos, vuelo); el proyectil ignora el cuerpo de quien tiene `shot_hurtbox`.
- Las lágrimas salen a la altura de la cabeza; `Player.shot_origin_inside_room` mete el origen en
  el interior de la sala y quita la velocidad heredada que empuja contra el muro.

### Recogibles alcanzables
- `Room.reachable_cells()` recorre el interior desde las puertas sin cruzar rocas ni fosos (se
  recalcula al romper una roca). `spawn_pickup`, `spawn_pedestal` y la trampilla pasan su sitio por
  `reachable_point` (la casilla alcanzable más cercana) y un recogible disparado rebota en vez de
  meterse en un foso. Por eso `FloorManager` llama a `restore_state` y `stock` tras añadir las puertas.

### Galería
- `ProgressData.discovered` guarda los ids de los objetos recogidos alguna vez (sección `[gallery]`
  de `user://progress.cfg`; el objeto inicial del aprendiz también cuenta). `GalleryPanel` los
  muestra en una rejilla de 19 columnas con la ficha del seleccionado debajo.
- Logros, aprendices y enemigos se traducen por id (`ACH_<ID>_NAME/DESC`, `CHAR_<ID>_TITLE/DESC`,
  `ENEMY_<ID>_NAME` en `i18n/contenido.csv`); `test_every_tr_key_in_code_exists` vigila que toda
  clave de `tr("...")` exista.

### Modo Ceniza
- Se desbloquea con el logro `piedra_madre` (`Unlocks.ASH_MODE`) y se elige en el título
  (fila «Modo»). Lo guarda `Difficulty.ash_mode`; el resto del juego pregunta con
  `Difficulty.is_ash_mode()` / `Difficulty.ash_scale()`. Más vida de enemigos (×1,3) y jefes
  (×1,25), más daño (contacto desde la planta 2, disparos de 1 ♥ desde la 3), un corazón menos
  (`Difficulty.ash_penalty_item()` en `Game.refresh_build`) y recompensas ×0,7.
- El desafío diario se juega siempre en Normal, para que el resultado sea comparable entre
  jugadores. Logro `corazon_de_ceniza` al ganar en Ceniza; `ProgressData.best_by_mode` guarda el
  mejor resultado de cada modo (se ve en Estadísticas). `BDC_CENIZA=1` lo activa sin título.

### Estadísticas
- `PlayerStats` (Resource) guarda bases como constantes y recalcula los finales desde la lista de
  objetos (`recalculate(items)`). Vida en medios corazones.

### Plantas
- `game/floor_generator.gd` (puro): árbol de 10-15 salas ramificado desde el inicio; solo se acepta
  una celda con exactamente un vecino, así no hay bucles. Jefe = callejón más lejano; tesoro y
  tienda = callejones cercanos; desafío opcional. La secreta va en la celda vacía con más vecinos
  (nunca junto al jefe) y no cuenta como atajo para las distancias.
- Tienda y tesoro (con llave) nunca caen en el camino inicio→jefe; si la planta es una cadena sin
  otra opción, se añade un callejón nuevo.
- Salas opcionales en callejones que sobren: altar, mesa de apuestas y las de alquimia
  (`FloorGenerator.ALCHEMY_ROOMS`, una por planta a veces y una segunda desde la planta 3; si no
  sobra callejón se crea uno sin pasar la distancia del jefe ni MAX_ROOMS):
  - **Laboratorio del maestro** (plantas 1-3, puerta con llave): 1 de 3 objetos del tesoro.
  - **Crisol maldito** (plantas 2-4): su puerta quema ½♥ al entrar mientras quede objeto; 1 de 2
    objetos de calidad 3 o más. Los pedestales con el mismo `choice_group` son una elección: al
    coger uno, `Room` hace desaparecer los demás.
  - **Pila de transmutación** (plantas 1-4, `scenes/items/transmute_pile.gd`): ½♥ por uso y un
    premio de la escalera de la partida (`Game.transmute_level`: monedas → llave → cofre →
    objeto), con un 25 % de fallo; al dar el objeto se agrieta y la escalera vuelve a empezar.
  Ninguna quita el último medio corazón. Cada una tiene icono en el minimapa, puerta decorada,
  emblema en modo daltonismo y un dibujo en el suelo (`SpritesWorld.alchemy_floor`).
- Solo hay una `Room` instanciada; `FloorLayout.RoomInfo` guarda lo persistente (visitada, limpia,
  estado). Las salas se colocan en coordenadas de mundo `celda × 640×360` y la cámara se desliza
  con `Tween` entre ellas.
- `Game.reseed_for_room(cell)` resiembra `rng_loot` y `rng_enemies` con `hash([semilla, sal,
  planta, celda])`: el contenido de una sala no depende del orden de visita.
- Depuración (F1 en builds de debug): G invencible, K limpiar sala, N saltar a la siguiente sala
  no visitada, I darse objeto. `BDC_SEED=123 godot` fija la semilla y `BDC_DEMO=partida` entra
  directo en una partida (para builds sin teclado, como el simulador de iOS).

## Hitos
1. ✅ Proyecto base, Input Map, capas, jugador que se mueve y dispara, colisiones con muros y rocas.
2. ✅ Enemigos básicos, vida, daño y game over.
3. ✅ Generación de plantas, puertas, minimapa y transiciones.
4. ✅ Recogibles, bombas, llaves, cofres, tienda y sala secreta.
5. ✅ Sistema de objetos y sinergias.
6. ✅ Jefes y progresión entre plantas.
7. ✅ Pulido: escala 640×360 y arte sombreado, partículas, sonido y música CC0, título, pausa,
   opciones, 60 FPS con 30 enemigos y 200 proyectiles, presets de exportación macOS y Web.

## Verificación
```sh
godot --headless --quit                                    # importa y compila
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
godot -s res://tools/playtest.gd -- /ruta/salida "30:+move_right,60:-move_right,70:shot,80:quit"
SHEET=items godot --headless -s res://tools/sprite_sheet.gd -- hoja.png   # revisar sprites
```
Acciones extra de `playtest.gd`: `give:<id_objeto>`, `god`, `floor:N`, `stress`, `info`,
`warp_trapdoor`, `tap:<acción>`, `call:Main/FloorManager.debug_goto_boss` (también `_treasure`,
`_shop`, `_altar`, `_gamble`, `_crucible`, `_lab`, `_transmute`), y en táctil `touch:N:x:y`, `drag:N:x:y`, `lift:N`. `PLAYTEST_SCENE=res://scenes/ui/title_screen.tscn` prueba otra escena.

### Exportación
Presets en `export_presets.cfg`: macOS universal, Web sin hilos, Windows y Linux (x86_64 y arm64),
iOS y Android. Hacen falta las plantillas de exportación de Godot 4.7.2. `tools/exportar.sh
<carpeta_fuera_del_repo> [versión]` exporta y empaqueta; `tools/comprobar_builds.sh` revisa los zips
(y que la Web no use hilos). `.github/workflows/release.yml`: un tag `v*` (igual a `config/version`)
crea un borrador de release; lanzado a mano solo deja artefactos. `pages.yml` publica la build Web.

- El icono del .exe lo pone Godot 4.7.2 sin rcedit; en macOS se usa `icon.icns`.
- iOS: preset sin Team ID (sin firmar). `tools/iconos_movil.gd` genera `art/ios/` (incluidas las
  variantes oscura y tintada de iOS 18) y `art/android/` desde `icon.svg`; hay que relanzarlo si
  cambia el icono. La plantilla de Godot 4.7.2 no trae simulador arm64: `tools/ios_simulador.sh`
  convierte la librería de dispositivo y añade un stub de dos símbolos de Metal. El nombre de la
  app no se traduce en iOS por una limitación de `name_localized` con `en`.
- `tests/test_export.gd`, `tests/test_movil.gd` y `tests/test_integridad.gd` vigilan presets,
  iconos y contenido; `tests/test_regresiones.gd` guarda un test por cada error corregido.
