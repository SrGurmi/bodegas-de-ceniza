extends SceneTree
## Genera los iconos de iOS y Android a partir de `icon.svg`: godot --headless -s res://tools/iconos_movil.gd
## Los deja en `art/ios/` y `art/android/` (con .gdignore: no se importan ni van al .pck).
## Los presets "iOS" y "Android" de export_presets.cfg apuntan a estos ficheros; vuelve a lanzarlo
## si cambia el icono.

const IOS_DIR: String = "res://art/ios"
const ANDROID_DIR: String = "res://art/android"
## Lados en píxeles de cada icono que admite el preset iOS (ver icons/* en export_presets.cfg).
const IOS_SIZES: Array[int] = [40, 58, 60, 76, 80, 87, 114, 120, 128, 136, 152, 167, 180, 192, 1024]
## Iconos adaptativos de Android: capas de 432 px. El lanzador recorta hasta un círculo o
## cuadrado de 288 px en el centro (zona segura), así que el dibujo va en ese centro.
const ADAPTIVE_SIDE: int = 432
const ADAPTIVE_SAFE: int = 288
## Fondo de icon.svg: es la capa de fondo del icono adaptativo.
const BG_RECT: String = "<rect width=\"16\" height=\"16\" fill=\"#1a1420\"/>"


func _initialize() -> void:
	var svg: PackedByteArray = FileAccess.get_file_as_bytes("res://icon.svg")
	for dir: String in [IOS_DIR, ANDROID_DIR]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for side: int in IOS_SIZES:
		icon_image(svg, side).save_png(ProjectSettings.globalize_path("%s/icono_%d.png" % [IOS_DIR, side]))
	var dark: Image = ios_dark(svg)
	dark.save_png(ProjectSettings.globalize_path(IOS_DIR + "/icono_1024_oscuro.png"))
	ios_tinted(dark).save_png(ProjectSettings.globalize_path(IOS_DIR + "/icono_1024_tintado.png"))
	icon_image(svg, 192).save_png(ProjectSettings.globalize_path(ANDROID_DIR + "/icono_192.png"))
	var fg: Image = adaptive_foreground(svg)
	fg.save_png(ProjectSettings.globalize_path(ANDROID_DIR + "/adaptativo_frente.png"))
	adaptive_background(svg).save_png(ProjectSettings.globalize_path(ANDROID_DIR + "/adaptativo_fondo.png"))
	monochrome(fg).save_png(ProjectSettings.globalize_path(ANDROID_DIR + "/adaptativo_mono.png"))
	print("Iconos: %d de iOS (+ oscuro y tintado) en %s y 4 de Android en %s" % [IOS_SIZES.size(), IOS_DIR, ANDROID_DIR])
	quit()


## Rasteriza el SVG (lienzo de 128 px) al lado pedido. El icono es arte en píxeles sobre fondo
## opaco, así que se quita el canal alfa: App Store rechaza iconos con transparencia.
static func icon_image(svg: PackedByteArray, side: int) -> Image:
	var img: Image = _render(svg, side)
	img.convert(Image.FORMAT_RGB8)
	return img


## Variante oscura de iOS 18+: el frasco sin fondo, en la misma posición que el icono normal.
## El sistema pone detrás su fondo oscuro (por eso aquí sí hay transparencia).
static func ios_dark(svg: PackedByteArray) -> Image:
	var img: Image = _render(_without_background(svg), 1024)
	img.convert(Image.FORMAT_RGBA8)
	return img


## Variante tintada de iOS 18+: la oscura en escala de grises; el sistema la colorea con el tono
## que elija el jugador. Se estira el contraste para que el frasco no quede apagado.
static func ios_tinted(dark: Image) -> Image:
	var out: Image = dark.duplicate()
	for y: int in out.get_height():
		for x: int in out.get_width():
			var c: Color = out.get_pixel(x, y)
			var v: float = clampf(c.get_luminance() * 1.25, 0.0, 1.0)
			out.set_pixel(x, y, Color(v, v, v, c.a))
	return out


## Capa delantera del icono adaptativo: el frasco sin el fondo, centrado en la zona segura.
static func adaptive_foreground(svg: PackedByteArray) -> Image:
	var art: Image = _render(_without_background(svg), ADAPTIVE_SAFE)
	art.convert(Image.FORMAT_RGBA8)
	var out: Image = Image.create(ADAPTIVE_SIDE, ADAPTIVE_SIDE, false, Image.FORMAT_RGBA8)
	var offset: int = (ADAPTIVE_SIDE - ADAPTIVE_SAFE) / 2
	out.blit_rect(art, Rect2i(Vector2i.ZERO, art.get_size()), Vector2i(offset, offset))
	return out


## Capa de fondo: el color de fondo de icon.svg, opaco.
static func adaptive_background(svg: PackedByteArray) -> Image:
	var corner: Color = _render(svg, 16).get_pixel(0, 0)
	var out: Image = Image.create(ADAPTIVE_SIDE, ADAPTIVE_SIDE, false, Image.FORMAT_RGB8)
	out.fill(Color(corner.r, corner.g, corner.b))
	return out


## Capa monocroma (iconos temáticos de Android 13+): silueta blanca con el alfa del frente.
static func monochrome(foreground: Image) -> Image:
	var out: Image = Image.create(foreground.get_width(), foreground.get_height(), false, Image.FORMAT_RGBA8)
	for y: int in foreground.get_height():
		for x: int in foreground.get_width():
			out.set_pixel(x, y, Color(1, 1, 1, foreground.get_pixel(x, y).a))
	return out


## El SVG sin su rectángulo de fondo (para las capas que llevan transparencia).
static func _without_background(svg: PackedByteArray) -> PackedByteArray:
	var text: String = svg.get_string_from_utf8()
	assert(text.contains(BG_RECT), "icon.svg ha cambiado de fondo: actualiza BG_RECT")
	return text.replace(BG_RECT, "").to_utf8_buffer()


static func _render(svg: PackedByteArray, side: int) -> Image:
	var img: Image = Image.new()
	img.load_svg_from_buffer(svg, side / 128.0)
	if img.get_width() != side or img.get_height() != side:
		img.resize(side, side, Image.INTERPOLATE_NEAREST)
	return img
