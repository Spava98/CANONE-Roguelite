extends TestCase
## Finestra e schermo intero (game/window_mode.gd): solo ingrandimenti interi, e mai più grandi dello schermo.

func test_misure() -> void:
	check_eq(WindowMode.scales(Vector2i(1920, 1032)), [2, 3], "Full HD con la barra: 960×540 e 1440×810")
	check_eq(WindowMode.scales(Vector2i(1366, 720)), [2], "portatile")
	check_eq(WindowMode.scales(Vector2i(2560, 1400)), [2, 3, 4, 5], "1440p")
	check_eq(WindowMode.scales(Vector2i(800, 500)), [1], "schermo minuscolo: c'è sempre una misura")
	check_eq(WindowMode.fit(3, Vector2i(1366, 720)), 2, "troppo grande: la più grande che ci sta")
	check_eq(WindowMode.fit(1, Vector2i(1920, 1032)), 2, "troppo piccola")


func test_profilo_vecchio() -> void:
	var s: Dictionary = Profile.default_settings()
	check_eq([s.window, s.scale, s.vsync], ["window", 3, true], "come prima: finestra a 1440×810")
