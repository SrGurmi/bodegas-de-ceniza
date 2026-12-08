class_name EnemyData
extends Resource
## Definición de un enemigo. Se guarda como .tres en res://content/enemies/.

enum Behavior {
	CHASER,       # persigue
	WANDERER,     # deambula
	TURRET,       # torreta fija
	CHARGER,      # carga en línea recta
	HOPPER,       # salta hacia el jugador
	SPLITTER,     # se divide al morir
	FAN_SHOOTER,  # dispara en abanico
	ORBITER,      # orbita al jugador y embiste
	BURROWER,     # se entierra y emerge bajo el jugador
	SUMMONER,     # invoca a otros
	PHASER,       # vaga intangible y se materializa para disparar en anillo
	SLIDER,       # se desliza en línea recta y dispara en cruz al parar
	EMBER_TRAIL,  # persigue dejando un rastro de brasas
	SLAMMER,      # salta alto y suelta un anillo de disparos al caer
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var behavior: Behavior = Behavior.CHASER
@export var sprite_id: StringName = &""
@export var max_hp: float = 10.0
@export var speed: float = 90.0
## Daño de contacto en medios corazones.
@export var contact_damage: int = 1
@export var flying: bool = false
## 1 = común, 2 = élite. Las plantillas piden un nivel por marcador.
@export var tier: int = 1
## Radio de la forma de colisión en píxeles.
@export var radius: float = 10.0
@export var shot_speed: float = 200.0
@export var attack_interval: float = 1.6
## Enemigo en el que se divide (SPLITTER) o que invoca (SUMMONER).
@export var spawn_child: EnemyData
@export var spawn_count: int = 2
## Dificultad mínima de planta en la que aparece.
@export var min_floor: int = 1
