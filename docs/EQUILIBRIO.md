# Equilibrio

Generado por `tools/balance_report.gd` (no editar a mano). Para regenerarlo:

```sh
godot --headless --fixed-fps 60 -s res://tools/balance_report.gd
```

- Vida y daño en **medios corazones** (½♥). Nix empieza con 6 (3 corazones).
- Escalado por planta (`game/difficulty.gd`): vida de enemigos ×1.00, ×1.25, ×1.30, ×1.65 en las plantas 1..4, vida de jefes +20 % por planta, contacto +½♥ desde la planta 4, disparos de 1 ♥ desde la planta 5 (la 5 es El Pozo, sin enemigos).
- **Build típico**: mediana de 400 partidas simuladas con el objeto del tesoro de cada planta hasta la actual, el del jefe de las anteriores y el del laboratorio o el crisol cuando salen (ver «Salas opcionales»; sinergias incluidas; sin tienda, secreta, altar ni pila).
- **DPS aprox.** de un enemigo: ½♥ por segundo que recibe un Nix quieto y sin disparar durante 15 s de simulación (20 s por fase en los jefes). Mide la presión sobre un blanco fijo, no el daño de una partida real: moviéndose se recibe mucho menos y los patrones en espiral apenas tocan un punto fijo (por eso cuentan también los proyectiles por segundo). Los golpes dejan a Nix 1.0 s invulnerable.
- **Duración** de un combate: vida ÷ (DPS del build × 60 % de acierto).

## Nix

| Planta | Pasivos | Vida máx. | Daño | Cadencia | DPS (mediana) | DPS (percentil 25) |
|---|---|---|---|---|---|---|
| sin objetos | 0 | 6 | 3.50 | 2.80/s | 9.8 | 9.8 |
| 1 | 1.1 | 6 | 3.50 | 2.80/s | 9.8 | 9.8 |
| 2 | 3.0 | 6 | 3.80 | 2.80/s | 11.2 | 9.8 |
| 3 | 5.1 | 8 | 4.30 | 2.80/s | 12.6 | 11.2 |
| 4 | 7.2 | 8 | 4.70 | 2.80/s | 14.3 | 11.8 |

## Curva de dificultad

| Planta | Vida enemiga por sala | s por sala (build típico) | Jefe | Vida del jefe | s contra el jefe (build típico) | s contra el jefe (sin objetos) |
|---|---|---|---|---|---|---|
| 1 | 41 | 7.0 | Barrica Madre | 240 | 41 | 41 |
| 2 | 51 | 7.6 | Gran Alambique | 312 | 46 | 53 |
| 3 | 69 | 9.2 | Maestro Hueco | 420 | 56 | 71 |
| 4 | 94 | 10.9 | Atanor | 496 | 58 | 84 |

Objetivo: con el build típico, cada planta entre un 0 y un 30 % más larga que la anterior, tanto por sala como contra el jefe; los jefes de plantas más profundas tienen más vida; desde la planta 3 ningún enemigo muere de un disparo base. Lo vigila `tests/test_balance.gd`.

### Variantes de jefe

Cada jefe tiene una variante rara (15 % por planta, `Room.BOSS_VARIANT_CHANCE`) con patrones propios y dos fases. Su combate debe durar como el del jefe normal (±15 %), así no rompe la curva.

| Planta | Variante | Vida | s contra la variante (build típico) | vs. jefe normal | Proyectiles/s (fase 1 / fase 2) | DPS aprox. (fase 1 / fase 2) |
|---|---|---|---|---|---|---|
| 1 | Barrica Agria | 260 | 44 | +8 % | 7.20 / 18.90 | 0.95 / 1.00 |
| 2 | Alambique de Verdete | 324 | 48 | +4 % | 6.20 / 12.75 | 0.35 / 0.20 |
| 3 | Maestro Áureo | 434 | 57 | +3 % | 3.35 / 6.75 | 0.80 / 0.80 |
| 4 | Atanor Negro | 512 | 60 | +3 % | 4.00 / 5.60 | 0.20 / 0.00 |

### Campeones

Un enemigo de sala sale como campeón con un 5 %, 8 %, 12 %, 15 % de probabilidad en las plantas 1..4 (`Difficulty.CHAMPION_CHANCE_BY_FLOOR`); nunca los jefes ni lo que nace de otros enemigos. Más vida, un efecto propio y una recompensa extra garantizada al morir.

| Campeón | Vida | Velocidad | Intervalo de ataque | Efecto |
|---|---|---|---|---|
| Campeón de Azufre | ×1.60 | ×1.00 | ×1.00 | Deja un charco de fuego al morir |
| Campeón de Mercurio | ×1.40 | ×1.40 | ×0.70 | Más rápido y ataca más a menudo |
| Campeón de Plomo | ×2.20 | ×0.75 | ×1.15 | Blindado: mucha vida, lento y no retrocede |
| Campeón de Sal | ×1.50 | ×1.00 | ×1.00 | Se parte en dos pequeños al morir |
| Campeón Vítreo | ×1.40 | ×1.00 | ×1.00 | Un caparazón de vidrio para un golpe y se rehace |
| Campeón Volátil | ×1.50 | ×1.10 | ×1.00 | Estalla poco después de morir |

Campeones esperados por planta (combates × enemigos por sala × probabilidad):

| Planta | Enemigos de sala | Campeones esperados |
|---|---|---|
| 1 | 28.4 | 1.42 |
| 2 | 28.2 | 2.26 |
| 3 | 31.4 | 3.76 |
| 4 | 33.5 | 5.02 |

## Planta 1

| Enemigo | Nivel | Tipo | Vida | Contacto | Disparo | Velocidad | Proyectiles/s | DPS aprox. | Disparos (base) | Disparos (build típico) |
|---|---|---|---|---|---|---|---|---|---|---|
| Limo de barril | 1 | persigue | 8.0 | 1 | — | 68 | 0.00 | 0.80 | 3 | 3 |
| Rata de bodega | 1 | deambula | 5.0 | 1 | — | 135 | 0.00 | 0.00 | 2 | 2 |
| Retorta viva | 1 | torreta | 10.0 | 1 | 1 | 0 | 0.60 | 0.47 | 3 | 3 |
| Carnero de corcho | 2 | carga | 12.0 | 2 | — | 99 | 0.00 | 0.67 | 4 | 4 |
| Sapo de vapor | 1 | salta | 9.0 | 1 | — | 108 | 0.00 | 0.73 | 3 | 3 |
| Mercurio inquieto | 1 | se divide | 10.0 | 1 | — | 81 | 0.00 | 0.87 | 3 + 2×2 | 3 + 2×2 |
| Alambique errante | 2 | abanico | 14.0 | 1 | 1 | 40 | 1.67 | 0.73 | 4 | 4 |
| Chispa errante | 1 | orbita | 6.0 | 1 | — | 162 | 0.00 | 0.07 | 2 | 2 |
| Gusano de ceniza | 2 | se entierra | 12.0 | 1 | — | 99 | 0.00 | 0.80 | 4 | 4 |
| Homúnculo | 2 | invoca | 16.0 | 1 | — | 72 | 0.00 | 0.00 | 5 | 5 |
| Sudario errante | 1 | se desvanece | 12.0 | 1 | 1 | 60 | 1.60 | 0.00 | 4 | 4 |
| Lápida errante | 2 | se arrastra | 17.0 | 1 | 1 | 150 | 1.87 | 0.33 | 5 | 5 |
| Escoria ardiente | 1 | deja brasas | 10.0 | 1 | — | 78 | 0.00 | 0.87 | 3 | 3 |
| Crisol rabioso | 2 | golpea al caer | 18.0 | 1 | 1 | 95 | 4.27 | 0.47 | 6 | 6 |
| **Barrica Madre** (fase 1) | jefe | jefe | 120 | 1 | 1 | — | 4.80 | 0.95 | 35 | 35 |
| **Barrica Madre** (fase 2) | jefe | jefe | 120 | 1 | 1 | — | 13.50 | 1.00 | 35 | 35 |

## Planta 2

| Enemigo | Nivel | Tipo | Vida | Contacto | Disparo | Velocidad | Proyectiles/s | DPS aprox. | Disparos (base) | Disparos (build típico) |
|---|---|---|---|---|---|---|---|---|---|---|
| Limo de barril | 1 | persigue | 10.0 | 1 | — | 68 | 0.00 | 0.80 | 3 | 3 |
| Rata de bodega | 1 | deambula | 6.2 | 1 | — | 135 | 0.00 | 0.00 | 2 | 2 |
| Retorta viva | 1 | torreta | 12.5 | 1 | 1 | 0 | 0.60 | 0.47 | 4 | 4 |
| Carnero de corcho | 2 | carga | 15.0 | 2 | — | 99 | 0.00 | 0.67 | 5 | 4 |
| Sapo de vapor | 1 | salta | 11.2 | 1 | — | 108 | 0.00 | 0.73 | 4 | 3 |
| Mercurio inquieto | 1 | se divide | 12.5 | 1 | — | 81 | 0.00 | 0.87 | 4 + 2×2 | 4 + 2×2 |
| Alambique errante | 2 | abanico | 17.5 | 1 | 1 | 40 | 1.67 | 0.73 | 5 | 5 |
| Chispa errante | 1 | orbita | 7.5 | 1 | — | 162 | 0.00 | 0.07 | 3 | 2 |
| Gusano de ceniza | 2 | se entierra | 15.0 | 1 | — | 99 | 0.00 | 0.80 | 5 | 4 |
| Homúnculo | 2 | invoca | 20.0 | 1 | — | 72 | 0.00 | 0.00 | 6 | 6 |
| Sudario errante | 1 | se desvanece | 15.0 | 1 | 1 | 60 | 1.60 | 0.00 | 5 | 4 |
| Lápida errante | 2 | se arrastra | 21.2 | 1 | 1 | 150 | 1.87 | 0.33 | 7 | 6 |
| Escoria ardiente | 1 | deja brasas | 12.5 | 1 | — | 78 | 0.00 | 0.87 | 4 | 4 |
| Crisol rabioso | 2 | golpea al caer | 22.5 | 1 | 1 | 95 | 4.27 | 0.47 | 7 | 6 |
| **Gran Alambique** (fase 1) | jefe | jefe | 156 | 1 | 1 | — | 7.40 | 0.10 | 45 | 42 |
| **Gran Alambique** (fase 2) | jefe | jefe | 156 | 1 | 1 | — | 30.65 | 0.55 | 45 | 42 |

## Planta 3

| Enemigo | Nivel | Tipo | Vida | Contacto | Disparo | Velocidad | Proyectiles/s | DPS aprox. | Disparos (base) | Disparos (build típico) |
|---|---|---|---|---|---|---|---|---|---|---|
| Limo de barril | 1 | persigue | 10.4 | 1 | — | 68 | 0.00 | 0.80 | 3 | 3 |
| Rata de bodega | 1 | deambula | 6.5 | 1 | — | 135 | 0.00 | 0.00 | 2 | 2 |
| Retorta viva | 1 | torreta | 13.0 | 1 | 1 | 0 | 0.60 | 0.47 | 4 | 4 |
| Carnero de corcho | 2 | carga | 15.6 | 2 | — | 99 | 0.00 | 0.67 | 5 | 4 |
| Sapo de vapor | 1 | salta | 11.7 | 1 | — | 108 | 0.00 | 0.73 | 4 | 3 |
| Mercurio inquieto | 1 | se divide | 13.0 | 1 | — | 81 | 0.00 | 0.87 | 4 + 2×2 | 4 + 2×2 |
| Alambique errante | 2 | abanico | 18.2 | 1 | 1 | 40 | 1.67 | 0.73 | 6 | 5 |
| Chispa errante | 1 | orbita | 7.8 | 1 | — | 162 | 0.00 | 0.07 | 3 | 2 |
| Gusano de ceniza | 2 | se entierra | 15.6 | 1 | — | 99 | 0.00 | 0.80 | 5 | 4 |
| Homúnculo | 2 | invoca | 20.8 | 1 | — | 72 | 0.00 | 0.07 | 6 | 5 |
| Sudario errante | 1 | se desvanece | 15.6 | 1 | 1 | 60 | 1.60 | 0.00 | 5 | 4 |
| Lápida errante | 2 | se arrastra | 22.1 | 1 | 1 | 150 | 1.87 | 0.33 | 7 | 6 |
| Escoria ardiente | 1 | deja brasas | 13.0 | 1 | — | 78 | 0.00 | 0.87 | 4 | 4 |
| Crisol rabioso | 2 | golpea al caer | 23.4 | 1 | 1 | 95 | 4.27 | 0.47 | 7 | 6 |
| **Maestro Hueco** (fase 1) | jefe | jefe | 210 | 1 | 1 | — | 2.10 | 0.10 | 60 | 49 |
| **Maestro Hueco** (fase 2) | jefe | jefe | 210 | 1 | 1 | — | 9.80 | 0.25 | 60 | 49 |

## Planta 4

| Enemigo | Nivel | Tipo | Vida | Contacto | Disparo | Velocidad | Proyectiles/s | DPS aprox. | Disparos (base) | Disparos (build típico) |
|---|---|---|---|---|---|---|---|---|---|---|
| Limo de barril | 1 | persigue | 13.2 | 2 | — | 68 | 0.00 | 1.60 | 4 | 3 |
| Rata de bodega | 1 | deambula | 8.2 | 2 | — | 135 | 0.00 | 0.00 | 3 | 2 |
| Retorta viva | 1 | torreta | 16.5 | 2 | 1 | 0 | 0.60 | 0.47 | 5 | 4 |
| Carnero de corcho | 2 | carga | 19.8 | 3 | — | 99 | 0.00 | 1.00 | 6 | 5 |
| Sapo de vapor | 1 | salta | 14.8 | 2 | — | 108 | 0.00 | 1.47 | 5 | 4 |
| Mercurio inquieto | 1 | se divide | 16.5 | 2 | — | 81 | 0.00 | 1.73 | 5 + 2×2 | 4 + 2×2 |
| Alambique errante | 2 | abanico | 23.1 | 2 | 1 | 40 | 1.67 | 1.33 | 7 | 5 |
| Chispa errante | 1 | orbita | 9.9 | 2 | — | 162 | 0.00 | 0.13 | 3 | 3 |
| Gusano de ceniza | 2 | se entierra | 19.8 | 2 | — | 99 | 0.00 | 1.60 | 6 | 5 |
| Homúnculo | 2 | invoca | 26.4 | 2 | — | 72 | 0.00 | 0.00 | 8 | 6 |
| Sudario errante | 1 | se desvanece | 19.8 | 2 | 1 | 60 | 1.60 | 0.00 | 6 | 5 |
| Lápida errante | 2 | se arrastra | 28.0 | 2 | 1 | 150 | 1.87 | 0.47 | 9 | 6 |
| Escoria ardiente | 1 | deja brasas | 16.5 | 2 | — | 78 | 0.00 | 1.07 | 5 | 4 |
| Crisol rabioso | 2 | golpea al caer | 29.7 | 2 | 1 | 95 | 4.27 | 0.93 | 9 | 7 |
| **Atanor** (fase 1) | jefe | jefe | 248 | 2 | 1 | — | 2.00 | 0.25 | 71 | 53 |
| **Atanor** (fase 2) | jefe | jefe | 248 | 2 | 1 | — | 4.90 | 0.75 | 71 | 53 |

## Economía

Recompensa al limpiar una sala: 55 % de probabilidad (más con suerte). Media de 400 plantas simuladas por planta; la sala secreta se cuenta aparte porque hace falta una bomba para encontrarla.

| Planta | Salas | Combates | Monedas (p10–p90) | Con la secreta | Llaves | Llaves que pide | Bombas | ½♥ (más 2 del jefe) |
|---|---|---|---|---|---|---|---|---|
| 1 | 12.8 | 6.9 | 3.3 (0–7) | 6.2 | 1.12 | 1 | 0.57 | 0.72 |
| 2 | 12.8 | 6.8 | 3.2 (0–7) | 6.3 | 1.23 | 1 | 0.59 | 0.56 |
| 3 | 12.9 | 6.6 | 3.6 (0–10) | 6.5 | 1.02 | 2 | 0.56 | 0.64 |
| 4 | 13.0 | 6.8 | 3.5 (0–8) | 6.3 | 1.14 | 2 | 0.52 | 0.62 |

Reactivos que dan las recompensas y los cofres por planta (sin tienda ni secreta): 0.30, 0.26, 0.27, 0.28.

Partida completa (400 simulaciones, se arrastran monedas y llaves; llaves al empezar: 1). Nix abre primero el tesoro (con llave pasada la planta 2), luego la tienda si le queda llave, y compra el objeto si le llega. Los cofres traen un objeto del tesoro el 20 % de las veces. Sin sala secreta ni suerte.

| Planta | Monedas al llegar a la tienda | Abre el tesoro | Abre la tienda | Compra el objeto |
|---|---|---|---|---|
| 1 | 3.7 | 100 % | 100 % | 10 % |
| 2 | 6.2 | 100 % | 90 % | 19 % |
| 3 | 7.4 | 90 % | 69 % | 18 % |
| 4 | 9.2 | 83 % | 56 % | 22 % |

Precios de la tienda (`Room.SHOP_ITEM_PRICE` y `Room.SHOP_STOCK`): objeto 10, corazón 3, bomba 5, llave 5, cofre 8, reactivo 4.

## Salas opcionales

Fracción de 400 plantas generadas por planta que tienen cada sala opcional (todas van en callejones, fuera del camino al jefe). **Laboratorio del maestro** (puerta con llave): 1 de 3 objetos del tesoro. **Crisol maldito** (su puerta quema ½♥ al entrar mientras quede objeto): 1 de 2 objetos de calidad 3 o más. **Pila de transmutación**: ½♥ por uso; premio de la escalera de la partida (3 monedas → llave → cofre → objeto) o nada el 25 % de las veces. Ninguna quita el último medio corazón.

| Planta | Altar | Mesa de apuestas | Laboratorio | Crisol maldito | Pila de transmutación | Objetos extra (laboratorio + crisol) |
|---|---|---|---|---|---|---|
| 1 | 26 % | 23 % | 22 % | 0 % | 25 % | 0.21 |
| 2 | 25 % | 21 % | 14 % | 16 % | 16 % | 0.30 |
| 3 | 30 % | 22 % | 22 % | 22 % | 28 % | 0.44 |
| 4 | 23 % | 20 % | 0 % | 40 % | 42 % | 0.40 |

## Modo Ceniza

Se desbloquea al recuperar la Piedra Madre y se elige en el título (el desafío diario es siempre Normal). Respecto a Normal (`game/difficulty.gd`): vida de enemigos ×1.30 y de jefes ×1.25, contacto +½♥ desde la planta 2, disparos de 1 ♥ desde la planta 3, 1 corazón menos al empezar (4 ½♥) y recompensas al limpiar salas ×0.70 (39 % en vez de 55 %). Las tablas de arriba son del modo Normal.

## Calidad de los objetos por grupo

Pesos por calidad 0..4 (`ContentDB.QUALITY_WEIGHTS`): [1.0, 1.0, 0.8, 0.55, 0.35].

| Grupo | Calidad 0 | Calidad 1 | Calidad 2 | Calidad 3 | Calidad 4 |
|---|---|---|---|---|---|
| Tesoro | — | 37 (57 %) | 25 (31 %) | 13 (11 %) | 2 (1 %) |
| Jefe | — | 6 (30 %) | 9 (35 %) | 11 (30 %) | 3 (5 %) |
| Tienda | — | 26 (87 %) | 5 (13 %) | — | — |
| Secreta | — | 9 (40 %) | 13 (46 %) | 5 (12 %) | 1 (2 %) |

## Poder de los pasivos

Multiplicador del DPS de Nix sin objetos sobre un solo objetivo (solo estadísticas y lágrimas extra; los efectos de disparo no se cuentan).

| Objeto | Calidad | Grupos | ×DPS | Corazones | Efectos |
|---|---|---|---|---|---|
| Ojo de tritón | 1 | Tesoro, Jefe | 1.20 | — | — |
| Raíz de mandrágora | 1 | Tesoro, Jefe | 1.00 | +1 | — |
| Sal de amonio | 1 | Tesoro, Tienda | 1.21 | — | — |
| Botas de mercurio | 1 | Tesoro, Tienda | 1.00 | — | — |
| Lente de cuarzo | 1 | Tesoro, Tienda | 1.00 | — | — |
| Herradura oxidada | 1 | Tesoro, Tienda, Secreta | 1.00 | — | — |
| Corazón de piedra | 1 | Tesoro, Jefe | 1.00 | +2 | — |
| Azufre puro | 3 | Tesoro, Jefe | 1.39 | — | — |
| Cuerno molido | 2 | Tesoro, Jefe | 1.29 | — | — |
| Destilado aguado | 2 | Tesoro | 1.18 | — | — |
| Pluma de cuervo | 3 | Tesoro, Jefe | 1.00 | — | — |
| Sangre de dragón | 3 | Jefe | 1.29 | +1 | — |
| Mortero y mazo | 1 | Tesoro, Tienda | 1.23 | — | — |
| Corazón de cristal | 1 | Jefe, Tienda | 1.00 | +1 | — |
| Aceite de lámpara | 2 | Tesoro, Secreta | 1.00 | — | burn |
| Belladona | 2 | Tesoro, Secreta | 1.00 | — | poison |
| Escarcha de nitro | 1 | Tesoro | 1.00 | — | slow |
| Imán de magnetita | 3 | Tesoro, Jefe | 1.00 | — | homing |
| Aguja de plata | 2 | Tesoro, Tienda | 1.09 | — | piercing |
| Esencia espectral | 1 | Tesoro, Secreta | 1.00 | — | spectral |
| Resina elástica | 1 | Tesoro | 1.00 | — | bounce |
| Prisma roto | 2 | Tesoro, Secreta | 1.00 | — | split |
| Pólvora húmeda | 4 | Tesoro, Jefe | 0.70 | — | explode |
| Bobina de cobre | 3 | Tesoro, Jefe | 1.00 | — | chain |
| Péndulo de latón | 1 | Tesoro | 1.11 | — | wave |
| Bumerán de hueso | 1 | Tesoro | 1.00 | — | boomerang |
| Fermento vivo | 2 | Tesoro, Tienda | 1.00 | — | grow |
| Ojo de búho | 2 | Tesoro, Secreta | 1.00 | — | crit |
| Lentes gemelas | 3 | Tesoro, Jefe | 1.70 | — | — |
| Tres retortas | 3 | Tesoro, Jefe | 1.80 | — | — |
| Amuleto de ámbar | 2 | Tesoro, Tienda, Secreta | 1.00 | — | block_chance |
| Corona de espinas | 2 | Tesoro, Jefe | 1.00 | — | thorns |
| Vial de sanguijuelas | 3 | Tesoro, Secreta | 1.00 | — | heal_on_kill |
| Monedero de cuero | 1 | Tesoro, Secreta | 1.00 | — | — |
| Bolsa de pólvora | 1 | Tesoro, Tienda | 1.00 | — | big_bombs |
| Llavero de bronce | 1 | Tesoro, Tienda | 1.00 | — | — |
| Lupa de alquimista | 1 | Tesoro, Tienda, Secreta | 1.00 | — | map |
| Cuerno de la abundancia | 2 | Tesoro, Secreta | 1.00 | — | more_drops |
| Gota viva | 2 | Tesoro, Jefe | 1.00 | — | familiar orbital |
| Homúnculo de bolsillo | 3 | Tesoro, Secreta | 1.00 | — | familiar shooter |
| Cola de cometa | 2 | Tesoro, Jefe | 1.00 | — | accelerate |
| Semillas de cardo | 2 | Tesoro, Secreta | 1.00 | — | mine |
| Canica de mercurio | 3 | Tesoro, Jefe | 1.00 | — | ricochet |
| Puño de bronce | 1 | Tesoro, Tienda | 1.14 | — | knockback |
| Polvo de ensueño | 2 | Tesoro, Secreta | 1.00 | — | confuse |
| Pan de oro | 2 | Tesoro, Tienda, Secreta | 1.00 | — | midas |
| Diente de murciélago | 3 | Tesoro, Secreta | 1.00 | — | leech |
| Anillo de Saturno | 2 | Tesoro | 1.00 | — | orbit |
| Veneno de escorpión | 3 | Jefe, Secreta | 1.28 | — | poison |
| Ojo en la nuca | 2 | Tesoro, Jefe | 1.00 | — | rear_shot |
| Rosa de los vientos | 3 | Tesoro, Jefe | 0.85 | — | four_way |
| Ojos de araña | 4 | Tesoro, Jefe | 2.20 | — | — |
| Café de alquimista | 1 | Tesoro, Tienda | 1.21 | — | — |
| Seta gigante | 2 | Tesoro, Jefe | 1.14 | +1 | — |
| Elixir de vida | 2 | Jefe, Tienda | 1.00 | +1 | — |
| Lágrima de sirena | 1 | Tesoro, Tienda | 1.00 | — | — |
| Diente de león | 1 | Tesoro, Tienda, Secreta | 1.00 | — | — |
| Cuarzo rosa | 2 | Tesoro | 1.20 | — | — |
| Pluma de fénix | 4 | Jefe, Secreta | 1.00 | — | second_life |
| Bolsa sin fondo | 1 | Tesoro, Tienda | 1.00 | — | — |
| Fuelle de forja | 1 | Tesoro, Tienda | 1.18 | — | — |
| Urna funeraria | 1 | Tesoro, Secreta | 1.00 | +1 | — |
| Brasa eterna | 2 | Tesoro, Jefe | 1.14 | — | burn |
| Mortaja del maestro | 2 | Tesoro, Secreta | 1.00 | — | spectral |
| Crisol agrietado | 3 | Tesoro, Jefe | 1.18 | — | — |
| Calavera de alquimista | 2 | Tesoro, Secreta | 1.00 | — | map |
| Sal de ceniza | 1 | Tesoro, Tienda | 1.20 | — | knockback |
| Faltriquera de vidrio | 1 | Tesoro, Tienda | 1.00 | — | reagent_pouch |
| Tabla de afinidades | 1 | Tesoro, Tienda, Secreta | 1.00 | — | identify_reagents |
| Matraz de doble fondo | 2 | Tesoro, Secreta | 1.00 | — | reagent_double |
