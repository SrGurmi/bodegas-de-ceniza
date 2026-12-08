# Cambios

## Sin publicar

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
