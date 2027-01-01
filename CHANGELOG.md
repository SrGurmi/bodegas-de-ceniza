# Cambios

## v0.3.0 — 2027-01-01

### Contenido
- Enemigos campeón: cualquier enemigo de sala puede salir como campeón (5 % en la planta 1, hasta
  15 % en la 4). Hay seis principios (Azufre, Mercurio, Plomo, Sal, Vítreo y Volátil), cada uno con
  su efecto, su símbolo sobre la cabeza y una recompensa extra garantizada.
- Una variante rara de jefe en las plantas 2, 3 y 4 (Alambique de Verdete, Maestro Áureo y Atanor
  Negro), con patrones nuevos y dos fases.
- Orso, aprendiz de destilador: carga cada gota manteniendo el disparo y la suelta al soltarlo; la
  carga completa atraviesa enemigos. Se desbloquea con el logro «Cuaderno de campo».
- Reactivos: 12 frascos de un solo uso que salen sin identificar (color y marca distintos en cada
  partida) y se beben con Q o LB. Nueve ayudan y tres no. Los que ya has bebido quedan en el
  cuaderno de la pausa y en la galería.
- Tres objetos para los reactivos: Faltriquera de vidrio, Tabla de afinidades y Matraz de doble fondo.
- Tres salas nuevas: Laboratorio del maestro (eliges 1 de 3 objetos), Crisol maldito (la puerta
  quema medio corazón y eliges 1 de 2 objetos buenos) y Pila de transmutación (medio corazón a
  cambio de un premio que mejora a lo largo de la partida).
- Modo Ceniza, que se desbloquea al vencer a la Piedra Madre: enemigos y jefes más duros, un
  corazón menos y menos recompensas. Mejor resultado por modo en las estadísticas.
- Cuatro logros nuevos.

### Sensación de juego
- Micro pausa al golpear, al recibir daño y al vencer a un jefe (se puede quitar en Opciones).
- Los enemigos se aplastan al recibir un golpe y dejan esquirlas, humo o gotas según su material;
  rocas, barriles y cajas sueltan astillas. Temblor de cámara más contenido.
- Pantalla de fin de partida nueva: planta, tiempo, enemigos, monedas gastadas, qué te mató, los
  objetos recogidos, la semilla (se puede copiar) y aviso de récord.
- Música propia para las plantas 3 y 4, para los jefes de las plantas 3 y 4 y para la victoria,
  con fundidos más suaves.

### Equilibrio
- Se dispara algo más rápido desde el principio (+8 %).
- Las lágrimas teledirigidas eligen el objetivo hacia donde apuntas, giran menos y ya no dan
  vueltas alrededor de enemigos que saltan.
- Para hacer sitio a los reactivos salen algo menos monedas y medios corazones al limpiar salas.

### Otros
- La misma semilla ya no da la misma planta que en versiones anteriores, tampoco en el desafío
  diario, que se juega siempre en modo normal.

## v0.2.3 — 2026-12-29

### Equilibrio
- Más objetos al principio: el tesoro tampoco lleva candado en la planta 2 (antes solo en la 1).
- Uno de cada cinco cofres trae un objeto del tesoro en lugar de monedas, llaves o bombas.

### Otros
- Ya se puede jugar y descargar en itch.io: https://srgurmi.itch.io/bodegas-de-ceniza
- Licencia MIT.
- GIF del juego en el README y `tools/grabar_gif.sh` para regenerarlo.
- Las capturas de las pruebas automáticas ya no salen vacías con la ventana tapada.

## v0.2.2 — 2026-12-10

### Corregido
- Las puertas con candado no se abrían aunque llevaras llaves: Nix chocaba con la puerta sin
  llegar a tocar el candado. Ahora se gasta la llave al chocar y se pasa a la sala sin retroceder.

## v0.2.1 — 2026-12-10

### Añadido
- Galería de objetos en el título: los recogidos alguna vez se ven con su nombre y descripción;
  el resto, como silueta (en rojo si aún los bloquea un logro).
- Aviso "Necesitas una llave" al tocar una puerta o un cofre con candado sin llaves, y ayuda sobre
  las llaves la primera vez.
- En la pausa, al pasar el ratón (o tocar) por un objeto sale una ficha con lo que hace: modos de
  lágrima, estadísticas, efecto del activo y su carga. La galería también lo muestra.

### Corregido
- Logros, aprendices, estadísticas, nombres de enemigos y varios avisos salían en español con el
  juego en inglés.
- Los textos del título (desafío diario y aprendiz) no cambiaban de idioma hasta reabrirlo.
- Pegado a un muro (sobre todo al de arriba), las lágrimas se rompían nada más salir.
- Las lágrimas dan donde se dibuja cada enemigo y jefe. Antes contaba un círculo en los pies: se
  podía atravesar el dibujo sin dar (la Chispa errante solo recibía en un 20 % de su sprite, el
  Maestro Hueco en un 41 %) y dar pasando por el suelo bajo el enemigo.
- Cofres, corazones, monedas y objetos ya no aparecen en fosos, sobre rocas ni en zonas cerradas:
  en 5 salas el centro (donde cae la recompensa por limpiarla) era un foso o una roca, y lo que
  salía disparado de un cofre cruzaba los fosos y se quedaba encima.

## v0.2.0 — 2026-12-09

### Equilibrio
- Escalado por planta reunido en un solo sitio: vida de enemigos y jefes, daño de contacto y de
  disparo.
- Economía rehecha: más monedas y llaves por planta para que la tienda y el tesoro sean
  alcanzables. Se empieza con una llave.
- Curva de dificultad más suave entre plantas y jefes con una duración creciente.
- Informe de equilibrio generado automáticamente en [docs/EQUILIBRIO.md](docs/EQUILIBRIO.md).

### Contenido
- 4 enemigos nuevos: Sudario errante y Lápida errante (Cripta), Escoria ardiente y Crisol rabioso
  (Horno frío).
- 8 salas nuevas para las plantas 3 y 4.
- Salas opcionales nuevas: Altar (un objeto de jefe a cambio de vida) y Mesa de apuestas.
- 8 objetos y 3 sinergias nuevos.
- Variante de jefe: Barrica Agria.

### Progresión
- Estadísticas, 12 logros y objetos que se desbloquean con ellos.
- Segundo personaje: Vela, aprendiz de fundidora.
- Desafío diario con semilla por fecha y mejor resultado del día.

### Accesibilidad
- Controles reasignables para teclado y mando.
- Inglés, además de español (por defecto, el idioma del sistema).
- Modo daltonismo, texto del HUD grande, reducir destellos y ayudas la primera vez.

### Táctil y móvil
- Controles táctiles: dos sticks, botones de bomba, objeto y pausa, y menús a toques.
- Opción Auto/Sí/No con tamaño y opacidad, modo zurdo, vibración, ayuda la primera vez y
  asistencia de apuntado opcional.
- En móvil: pantalla completa, zona segura, horizontal, efectos más ligeros y 60 Hz en iPhone. La
  partida se pausa y el progreso se guarda al salir de la app.
- Build de iOS en pruebas (sin firmar) con iconos oscuro y tintado y manifiesto de privacidad.
  Preset de Android preparado, sin probar.

### Plataformas
- Builds para Windows (x86_64), Linux (x86_64), macOS (universal) y navegador.
- Icono del juego en el ejecutable de Windows y en la app de macOS.
- Script de exportación y comprobación de builds, y workflow que crea el borrador de release al
  empujar un tag de versión.

### Corregido
- Si el Atanor moría con fuego en el suelo, la sala no se abría y la partida quedaba bloqueada.
- La tienda o el tesoro podían caer en el único camino al jefe y bloquear la partida sin llave.
- El Sudario errante atravesaba los muros mientras era intangible.
- Dos Sudarios materializados uno encima del otro se empujaban fuera de la sala.
- Los enemigos invocados (ratas del Homúnculo) podían nacer dentro del muro.
- Cambiar varias veces de objeto activo en un pedestal inflaba las estadísticas y el logro
  "Estantería llena".

### Conocido
- Las builds no están firmadas: en Windows, SmartScreen puede avisar la primera vez.
- La app de macOS no está notarizada. La primera vez, abre el menú contextual sobre la app y elige
  **Abrir**.

## v0.1.0 — 2026-12-02

Primera versión jugable de principio a fin: cuatro plantas con su jefe y la planta final con la
Piedra Madre.

### Jugabilidad
- Twin-stick con vista cenital, sala por sala. Movimiento con inercia y disparo en 4 u 8
  direcciones.
- 4 plantas generadas proceduralmente (10-15 salas) con tesoro, tienda, sala secreta y desafío
  opcional. Partidas reproducibles por semilla.
- 11 enemigos con comportamientos propios: perseguir, torreta, carga, salto, división, abanico,
  órbita…
- 4 jefes con dos fases: Barrica Madre, Gran Alambique, Maestro Hueco y Atanor.
- Monedas, bombas, llaves, cofres y tienda. Las bombas rompen rocas y revelan la sala secreta.

### Objetos
- 60 objetos pasivos, 11 activos y 15 sinergias.
- Modificadores de disparo: teledirigido, perforante, espectral, rebote, división, fuego, veneno,
  escarcha, explosivo, relámpago, minas, órbita, Midas, sanguijuela y más.
- Familiares que acompañan a Nix.
- Lista completa en [docs/OBJETOS.md](docs/OBJETOS.md).

### Presentación
- Arte pixel sombreado a 640×360 con un tema visual por planta.
- Partículas, efectos de sonido y música (CC0).
- Pantalla de título, pausa, opciones (volumen, pantalla, temblor, partículas) y controles.
- Pantalla completa por defecto (F11 o Alt+Intro para cambiar).
- Teclado y mando.

### Conocido
- La app de macOS no está notarizada. La primera vez, abre el menú contextual sobre la app y
  elige **Abrir**.
- Aún no hay builds de Windows, Linux ni Web.
