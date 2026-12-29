class_name WindowMode
## Finestra, schermo intero e sincronia verticale. Il gioco è a 480×270 e si ingrandisce solo di un numero intero di volte, quindi
## anche le misure della finestra sono multipli: 960×540, 1440×810, 1920×1080…

const BASE := Vector2i(480, 270)
const FPS_FREE := 240   # senza sincronia: un tetto, o la scheda video lavora al massimo anche nei menu

var _last := []   # [intero, scala, sincronia] applicati: cambiare il volume non deve rimettere a posto una finestra trascinata


## Lo spazio per la finestra sullo schermo dov'è adesso, senza la barra delle applicazioni.
static func room() -> Vector2i:
	return DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size


## Le misure che ci stanno (almeno la più piccola).
static func scales(space := room()) -> Array:
	var out := [1]
	while BASE.x * (out.back() + 1) <= space.x and BASE.y * (out.back() + 1) <= space.y:
		out.append(out.back() + 1)
	return out.slice(1) if out.size() > 1 else out


static func fit(scale: int, space := room()) -> int:
	var list := scales(space)
	return clampi(scale, list[0], list.back())


static func label(scale: int) -> String:
	var s := BASE * fit(scale)
	return "%d×%d" % [s.x, s.y]


func apply(full: bool, scale: int, vsync: bool) -> void:
	var now := [full, scale, vsync]
	if now == _last or DisplayServer.get_name() == "headless":
		return
	var before := _last
	_last = now
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0 if vsync else FPS_FREE
	if full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if not before.is_empty() and before[0] == full and before[1] == scale:
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var size := BASE * fit(scale)
	DisplayServer.window_set_size(size)
	# Al centro, con la barra del titolo sempre raggiungibile.
	var title := DisplayServer.window_get_position().y - DisplayServer.window_get_position_with_decorations().y
	var pos := area.position + (area.size - size) / 2
	DisplayServer.window_set_position(Vector2i(maxi(pos.x, area.position.x), maxi(pos.y, area.position.y + title)))
