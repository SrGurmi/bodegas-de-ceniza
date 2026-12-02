extends SceneTree
## Vuelca sprites a una hoja PNG ampliada para revisarlos: godot --headless -s res://tools/sprite_sheet.gd -- salida.png
const SCALE: int = 3

func _initialize() -> void:
	var items: Array[Image] = []
	if OS.get_environment("SHEET") == "bosses":
		for id in ["barrica", "alambique", "maestro", "atanor"]:
			items.append(SpritesBosses.boss(id, 1).img)
			items.append(SpritesBosses.boss(id, 2).img)
	elif OS.get_environment("SHEET") == "items":
		for it: ItemData in ContentDB.items():
			items.append(SpritesItems.item_icon(String(it.icon_shape), it.icon_color, it.icon_color2).img)
		items.append(SpritesItems.pedestal(Color("c8a048")).img)
		items.append(SpritesActors.familiar("orbital").img)
		items.append(SpritesActors.familiar("shooter").img)
	else:
		for d in 3:
			items.append(SpritesActors.nix_head(d).img)
		for f in 3:
			items.append(SpritesActors.nix_body(f, false).img)
		for id in Art.ENEMY_IDS:
			items.append(SpritesActors.enemy(id).img)
	var rows: int = ceili(items.size() / 13.0) + 1
	var sheet: Image = Image.create(1200, 520 if OS.get_environment("SHEET") == "bosses" else rows * 100, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("3a3340"))
	var x: int = 8
	var y: int = 8
	for im: Image in items:
		var big: Image = im.duplicate()
		big.resize(im.get_width() * SCALE, im.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
		if x + big.get_width() > sheet.get_width():
			x = 8
			y += 100 if OS.get_environment("SHEET") != "bosses" else 250
		sheet.blend_rect(big, Rect2i(Vector2i.ZERO, big.get_size()), Vector2i(x, y))
		x += big.get_width() + 12
	sheet.save_png(OS.get_cmdline_user_args()[0])
	quit()

func _compose() -> Image:
	var c: Canvas = Canvas.new(28, 38)
	c.blit_canvas(SpritesActors.nix_body(0, false), Vector2i(4, 22))
	c.blit_canvas(SpritesActors.nix_head(0), Vector2i(0, 0))
	return c.img
