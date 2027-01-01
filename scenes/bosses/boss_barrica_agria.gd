class_name BossBarricaAgria
extends BossBarrica
## Barrica Agria: variante rara de la Barrica Madre (planta 1). Su vinagre no sale en anillo:
## al caer lanza chorros en cruz de tres gotas a distinta velocidad, girados en cada salto.
## Fase 2: seis chorros y un abanico hacia Nix.


func _init() -> void:
	super()
	boss_name = "Barrica Agria"
	variant = true
	max_hp = 260.0
	gore = Color("8fc03a")


func _build_textures() -> Dictionary:
	return {
		"normal": SpritesBosses.boss("barrica_agria", 1).texture(),
		"phase2": SpritesBosses.boss("barrica_agria", 2).texture(),
		"flash": PixelArt.silhouette(SpritesBosses.boss("barrica_agria", 1).img, Color.WHITE),
		"flash2": PixelArt.silhouette(SpritesBosses.boss("barrica_agria", 2).img, Color.WHITE),
	}


func _land(_ring_count: int) -> void:
	_jumps += 1
	_squash = 1.6
	Events.camera_shake_requested.emit(5.0)
	Fx.dust(global_position, 14)
	Audio.play(&"rock_break", -4.0, 0.6)
	var arms: int = 6 if phase == 2 else 4
	var offset: float = (PI / arms) * (_jumps % 2)
	for i: int in arms:
		var dir: Vector2 = Vector2.from_angle(offset + TAU * i / arms)
		for k: int in 3:
			shoot(dir, 120.0 + 55.0 * k, 1.3)
	Audio.play(&"enemy_shoot", -6.0, 0.6)
	if phase == 2:
		fan(3, 40.0, 210.0)
	var every: int = 2 if phase == 2 else 3
	if _jumps % every == 0 and minions() < 4:
		summon(&"limo_de_barril", 1 if phase == 1 else 2)
