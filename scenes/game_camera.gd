class_name GameCamera
extends Camera2D
## Cámara con temblor por ruido y desplazamiento con Tween entre salas.

const DECAY: float = 9.0
const TRANSITION_TIME: float = 0.45

var _strength: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()
var _t: float = 0.0


func _ready() -> void:
	_noise.seed = 7
	_noise.frequency = 1.0
	Events.camera_shake_requested.connect(shake)


func shake(strength: float) -> void:
	if not Settings.screen_shake:
		return
	_strength = maxf(_strength, strength)


func _process(delta: float) -> void:
	if _strength <= 0.01:
		offset = Vector2.ZERO
		return
	_t += delta * 60.0
	offset = Vector2(_noise.get_noise_1d(_t), _noise.get_noise_1d(_t + 100.0)) * _strength * 2.0
	_strength = lerpf(_strength, 0.0, DECAY * delta)


func slide_to(target: Vector2) -> Tween:
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", target, TRANSITION_TIME)
	return tween
