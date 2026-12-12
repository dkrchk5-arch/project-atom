extends Node2D

const SW := 320
const SH := 150
const WORLD_RECT := Rect2(76, 62, 1180, 552)
const CELL_EMPTY := 0
const SAND := 1
const WATER := 2
const STONE := 3
const WOOD := 4
const FIRE := 5
const SMOKE := 6
const OIL := 7
const ACID := 8
const METAL := 9

const MAT_NAMES := ["ПЕСОК", "ВОДА", "КАМЕНЬ", "ДЕРЕВО", "ОГОНЬ", "ДЫМ", "МАСЛО", "КИСЛОТА", "МЕТАЛЛ"]
const MAT_IDS := [SAND, WATER, STONE, WOOD, FIRE, SMOKE, OIL, ACID, METAL]
const MAT_COLORS := [
    Color("#d6ad70"), Color("#6598a5"), Color("#92978a"),
    Color("#9b704d"), Color("#ed8750"), Color("#929b91"),
    Color("#b68a42"), Color("#8ab66d"), Color("#aeb6b0")
]
const TOOL_NAMES := ["КИСТЬ", "ЛАСТИК", "ЛИНИЯ"]
const PALETTE := {
    SAND: [Color("#c79b61"), Color("#d9b47c"), Color("#e5c994"), Color("#b98c54")],
    WATER: [Color("#527f91"), Color("#6395a5"), Color("#76a9b3"), Color("#456e82")],
    STONE: [Color("#737d75"), Color("#879087"), Color("#9aa095"), Color("#68736c")],
    WOOD: [Color("#815b3e"), Color("#9b704d"), Color("#ae8058"), Color("#6f4d38")],
    FIRE: [Color("#e36f3e"), Color("#f19a4d"), Color("#ffc36b"), Color("#c84e35")],
    SMOKE: [Color("#78857d"), Color("#929c91"), Color("#aab0a2"), Color("#69766f")],
    OIL: [Color("#96702f"), Color("#b18a3d"), Color("#c29c4d"), Color("#795a2d")],
    ACID: [Color("#6f9c50"), Color("#8dbd62"), Color("#b0d477"), Color("#5b8745")],
    METAL: [Color("#929d9e"), Color("#b7c0ba"), Color("#717e82"), Color("#d0d0bd")]
}

var cells := PackedByteArray()
var variants := PackedByteArray()
var life := PackedByteArray()
var moved := PackedByteArray()
var pixels := PackedByteArray()
var image: Image
var texture: ImageTexture
var selected_material := SAND
var selected_tool := 0
var brush_size := 5
var paused := false
var drawing := false
var erase_drag := false
var previous_cell := Vector2i(-1, -1)
var frame_counter := 0
var fps_value := 60
var fps_timer := 0.0
var world_count := 0
var rng := RandomNumberGenerator.new()
var font: Font

func _ready() -> void:
    rng.randomize()
    font = ThemeDB.fallback_font
    cells.resize(SW * SH)
    variants.resize(SW * SH)
    life.resize(SW * SH)
    moved.resize(SW * SH)
    pixels.resize(SW * SH * 4)
    image = Image.create(SW, SH, false, Image.FORMAT_RGBA8)
    texture = ImageTexture.create_from_image(image)
    _build_chamber()
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    get_window().title = "PROJECT: ATOM — Material Laboratory"
    queue_redraw()

func _build_chamber() -> void:
    cells.fill(CELL_EMPTY)
    life.fill(0)
    for x in range(SW):
        _put(x, SH - 3, STONE)
        _put(x, SH - 2, STONE)
        _put(x, SH - 1, STONE)
    for y in range(20, SH - 3):
        _put(3, y, STONE)
        _put(SW - 4, y, STONE)
    # A broken observation platform and two scaffold fragments.
    for x in range(4, 76):
        _put(x, SH - 25, STONE)
    for x in range(244, SW - 4):
        _put(x, SH - 25, STONE)
    for y in range(SH - 43, SH - 24):
        _put(94, y, WOOD)
        _put(95, y, WOOD)
        _put(222, y, WOOD)
        _put(223, y, WOOD)
    for x in range(94, 224):
        if x % 2 == 0:
            _put(x, SH - 43, WOOD)
    # Small test materials already inside the chamber.
    for x in range(35, 67):
        for y in range(SH - 30, SH - 25):
            _put(x, y, WOOD)
    for x in range(128, 191):
        for y in range(SH - 10, SH - 3):
            if rng.randf() > 0.12:
                _put(x, y, SAND)
    for x in range(158, 177):
        for y in range(SH - 20, SH - 10):
            if rng.randf() > 0.22:
                _put(x, y, SAND)
    for x in range(264, 280):
        for y in range(SH - 29, SH - 25):
            _put(x, y, METAL)

func _put(x: int, y: int, kind: int) -> void:
    if x < 0 or x >= SW or y < 0 or y >= SH:
        return
    var i := y * SW + x
    cells[i] = kind
    variants[i] = rng.randi_range(0, 3)
    life[i] = rng.randi_range(32, 58) if kind == FIRE else (rng.randi_range(90, 150) if kind == SMOKE else 0)

func _swap(a: int, b: int) -> void:
    var t := cells[a]
    cells[a] = cells[b]
    cells[b] = t
    t = variants[a]
    variants[a] = variants[b]
    variants[b] = t
    t = life[a]
    life[a] = life[b]
    life[b] = t
    moved[a] = 1
    moved[b] = 1

func _solid(kind: int) -> bool:
    return kind == STONE or kind == WOOD or kind == METAL

func _step_cell(x: int, y: int) -> void:
    var i := y * SW + x
    var kind := int(cells[i])
    if kind == CELL_EMPTY or moved[i] == 1:
        return
    var below := i + SW
    var left_first := rng.randf() < 0.5
    var side := -1 if left_first else 1
    if kind == SAND:
        if cells[below] == CELL_EMPTY or cells[below] == WATER or cells[below] == OIL:
            _swap(i, below)
        elif x + side > 0 and x + side < SW - 1:
            var diag := below + side
            if cells[diag] == CELL_EMPTY or cells[diag] == WATER or cells[diag] == OIL:
                _swap(i, diag)
            elif cells[below - side] == CELL_EMPTY:
                _swap(i, below - side)
    elif kind == WATER or kind == OIL or kind == ACID:
        if cells[below] == CELL_EMPTY:
            _swap(i, below)
            return
        if cells[below] == SAND and kind == ACID and rng.randf() < 0.018:
            _put(x, y + 1, CELL_EMPTY)
            return
        if cells[below] == WATER and kind == OIL:
            pass
        for direction in [side, -side]:
            var run := rng.randi_range(1, 5 if kind == WATER else 3)
            for distance in range(1, run + 1):
                var nx := x + direction * distance
                if nx <= 1 or nx >= SW - 2:
                    break
                var ni := y * SW + nx
                if cells[ni] == CELL_EMPTY:
                    if distance == run:
                        _swap(i, ni)
                        return
                else:
                    break
        if kind == ACID:
            for neighbor in [i - 1, i + 1, i + SW, i - SW]:
                if neighbor >= 0 and neighbor < cells.size() and (cells[neighbor] == WOOD or cells[neighbor] == SAND) and rng.randf() < 0.012:
                    cells[neighbor] = CELL_EMPTY
    elif kind == FIRE:
        if cells[i - SW] == CELL_EMPTY and rng.randf() < 0.48:
            _swap(i, i - SW)
            return
        for neighbor in [i - 1, i + 1, i - SW, i + SW]:
            if neighbor >= 0 and neighbor < cells.size():
                var fuel := cells[neighbor]
                if (fuel == WOOD or fuel == OIL) and rng.randf() < (0.075 if fuel == OIL else 0.025):
                    _put(neighbor % SW, int(neighbor / SW), FIRE)
        life[i] -= 1
        if life[i] <= 0:
            _put(x, y, SMOKE if rng.randf() < 0.68 else CELL_EMPTY)
    elif kind == SMOKE:
        if y > 1 and cells[i - SW] == CELL_EMPTY and rng.randf() < 0.72:
            _swap(i, i - SW)
            return
        if y > 1 and cells[i - SW - side] == CELL_EMPTY and rng.randf() < 0.22:
            _swap(i, i - SW - side)
            return
        life[i] -= 1
        if life[i] <= 0:
            cells[i] = CELL_EMPTY

func _simulate() -> void:
    moved.fill(0)
    for y in range(SH - 2, 1, -1):
        if rng.randf() < 0.5:
            for x in range(2, SW - 2):
                _step_cell(x, y)
        else:
            for x in range(SW - 3, 1, -1):
                _step_cell(x, y)

func _render_world() -> void:
    world_count = 0
    for i in range(SW * SH):
        var kind := int(cells[i])
        var color := Color("#17201a")
        if kind != CELL_EMPTY:
            world_count += 1
            var palette: Array = PALETTE[kind]
            color = palette[variants[i] % palette.size()]
            if kind == WATER and (i / SW) % 5 == 0:
                color = color.lightened(0.055)
            if kind == FIRE and life[i] % 4 == 0:
                color = Color("#ffc16b")
        var p := i * 4
        pixels[p] = color.r8
        pixels[p + 1] = color.g8
        pixels[p + 2] = color.b8
        pixels[p + 3] = 255
    image.set_data(SW, SH, false, Image.FORMAT_RGBA8, pixels)
    texture.update(image)

func _process(delta: float) -> void:
    if not paused:
        _simulate()
        _simulate()
    _render_world()
    fps_timer += delta
    frame_counter += 1
    if fps_timer >= 0.5:
        fps_value = int(round(frame_counter / fps_timer))
        frame_counter = 0
        fps_timer = 0.0
    queue_redraw()

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.ctrl_pressed and event.keycode == KEY_S:
            _save_world()
            get_viewport().set_input_as_handled()
        elif event.ctrl_pressed and event.keycode == KEY_O:
            _load_world()
            get_viewport().set_input_as_handled()
        elif event.keycode == KEY_SPACE:
            paused = not paused
            get_viewport().set_input_as_handled()
        elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
            selected_material = MAT_IDS[event.keycode - KEY_1]
        elif event.keycode == KEY_B:
            selected_tool = 0
        elif event.keycode == KEY_E:
            selected_tool = 1
        elif event.keycode == KEY_L:
            selected_tool = 2
        elif event.keycode == KEY_BRACKETLEFT:
            brush_size = maxi(1, brush_size - 1)
        elif event.keycode == KEY_BRACKETRIGHT:
            brush_size = mini(18, brush_size + 1)
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
            brush_size = mini(18, brush_size + 1)
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
            brush_size = maxi(1, brush_size - 1)
        elif event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed and not WORLD_RECT.has_point(event.position):
                drawing = false
                _handle_click(event.position)
                previous_cell = Vector2i(-1, -1)
            else:
                drawing = event.pressed
                if drawing:
                    erase_drag = false
                    previous_cell = _screen_to_cell(event.position)
                    _paint_at(previous_cell, false)
                else:
                    previous_cell = Vector2i(-1, -1)
        elif event.button_index == MOUSE_BUTTON_RIGHT:
            drawing = event.pressed
            erase_drag = true
            if drawing:
                _paint_at(_screen_to_cell(event.position), true)
    elif event is InputEventMouseMotion and drawing:
        var cell := _screen_to_cell(event.position)
        if selected_tool == 2 and not erase_drag:
            if previous_cell.x >= 0:
                _draw_line_cells(previous_cell, cell, selected_material)
        else:
            _paint_at(cell, erase_drag or selected_tool == 1)
        previous_cell = cell

func _screen_to_cell(pos: Vector2) -> Vector2i:
    var local := (pos - WORLD_RECT.position) / WORLD_RECT.size
    return Vector2i(clampi(int(local.x * SW), 0, SW - 1), clampi(int(local.y * SH), 0, SH - 1))

func _handle_click(pos: Vector2) -> void:
    if pos.y > 632 and pos.y < 710:
        var start := 235.0
        var width := 108.0
        var slot := int(floor((pos.x - start) / width))
        if slot >= 0 and slot < MAT_IDS.size():
            selected_material = MAT_IDS[slot]
        return
    if pos.x < 68 and pos.y > 100 and pos.y < 360:
        selected_tool = clampi(int((pos.y - 100) / 86), 0, 2)
        return
    if pos.x > 1080 and pos.y < 54:
        if pos.x < 1170:
            paused = not paused
        else:
            _build_chamber()
        return
    _paint_at(_screen_to_cell(pos), false)

func _paint_at(cell: Vector2i, erase: bool) -> void:
    if cell.x < 1 or cell.x >= SW - 1 or cell.y < 1 or cell.y >= SH - 1:
        return
    var radius := brush_size - 1
    for dy in range(-radius, radius + 1):
        for dx in range(-radius, radius + 1):
            if dx * dx + dy * dy > radius * radius + 1:
                continue
            var x := cell.x + dx
            var y := cell.y + dy
            if x < 1 or x >= SW - 1 or y < 1 or y >= SH - 1:
                continue
            if erase or selected_tool == 1:
                cells[y * SW + x] = CELL_EMPTY
                life[y * SW + x] = 0
            else:
                _put(x, y, selected_material)

func _draw_line_cells(a: Vector2i, b: Vector2i, kind: int) -> void:
    var steps := maxi(absi(b.x - a.x), absi(b.y - a.y))
    for step in range(steps + 1):
        var t := float(step) / maxf(1.0, float(steps))
        _paint_at(Vector2i(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t))), false)

func _draw() -> void:
    draw_rect(Rect2(0, 0, 1280, 720), Color("#10140f"))
    # Framed instrument housing, not a floating web dashboard.
    draw_rect(Rect2(0, 0, 1280, 56), Color("#20261f"))
    draw_rect(Rect2(0, 55, 1280, 1), Color("#4b5143"))
    draw_rect(Rect2(0, 56, 66, 576), Color("#20261f"))
    draw_rect(Rect2(65, 56, 1, 576), Color("#4b5143"))
    draw_rect(WORLD_RECT.grow(5), Color("#0c100c"))
    draw_rect(WORLD_RECT.grow(2), Color("#68705e"))
    draw_texture_rect(texture, WORLD_RECT, false)
    _draw_chamber_overlay()
    _draw_topbar()
    _draw_tools()
    _draw_material_dock()
    _draw_status()

func _draw_chamber_overlay() -> void:
    draw_rect(Rect2(WORLD_RECT.position.x, WORLD_RECT.position.y, WORLD_RECT.size.x, 1), Color("#b3a17b", 0.42))
    draw_rect(Rect2(WORLD_RECT.position.x, WORLD_RECT.end.y - 1, WORLD_RECT.size.x, 1), Color("#b3a17b", 0.42))
    # Corner registration marks and subtle chamber measurement ticks.
    for k in range(0, 21):
        var x := WORLD_RECT.position.x + k * WORLD_RECT.size.x / 20.0
        draw_line(Vector2(x, WORLD_RECT.position.y - 5), Vector2(x, WORLD_RECT.position.y - (11 if k % 5 == 0 else 8)), Color("#7d846f", 0.55), 1.0)
    draw_rect(Rect2(WORLD_RECT.position + Vector2(18, 16), Vector2(3, 3)), Color("#d7b57b"))
    draw_string(font, WORLD_RECT.position + Vector2(30, 20), "CHAMBER 01  /  MATERIAL TEST", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#c8c3a9"))
    draw_string(font, WORLD_RECT.position + Vector2(WORLD_RECT.size.x - 170, 20), "320 × 150  /  PIXEL FIELD", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#87907e"))

func _draw_topbar() -> void:
    # Compact physical-machine identity plate.
    draw_rect(Rect2(19, 13, 27, 27), Color("#bd9862"))
    draw_rect(Rect2(24, 18, 17, 17), Color("#20261f"))
    draw_rect(Rect2(27, 21, 11, 11), Color("#bd9862"))
    draw_string(font, Vector2(58, 31), "PROJECT: ATOM", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#e7e1ce"))
    draw_string(font, Vector2(228, 29), "FIELD UNIT  /  001", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8e9685"))
    draw_circle(Vector2(866, 27), 3, Color("#a7b48a"))
    draw_string(font, Vector2(878, 31), "SIMULATION " + ("PAUSED" if paused else "RUNNING"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#aeb5a2"))
    _draw_button(Rect2(1090, 11, 70, 34), "Ⅱ" if not paused else "▶", "PAUSE")
    _draw_button(Rect2(1170, 11, 92, 34), "↻", "RESET")

func _draw_button(rect: Rect2, symbol: String, caption: String) -> void:
    draw_rect(rect, Color("#2c342a"))
    draw_rect(rect, Color("#59634f"), false, 1.0)
    draw_string(font, rect.position + Vector2(9, 23), symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#d5b47e"))
    draw_string(font, rect.position + Vector2(31, 21), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#c7c9b9"))

func _draw_tools() -> void:
    draw_string(font, Vector2(13, 80), "TOOLS", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#858e7d"))
    var symbols := ["✚", "×", "╱"]
    for i in range(3):
        var rect := Rect2(9, 96 + i * 82, 48, 62)
        draw_rect(rect, Color("#333b2e") if selected_tool == i else Color("#242b23"))
        draw_rect(rect, Color("#c2a16d") if selected_tool == i else Color("#4a5344"), false, 1.0)
        draw_string(font, rect.position + Vector2(15, 27), symbols[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#e2c18c") if selected_tool == i else Color("#a7ad9c"))
        draw_string(font, rect.position + Vector2(7, 47), ["КИСТЬ", "СТЕРЕТЬ", "ЛИНИЯ"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#e0d9c6") if selected_tool == i else Color("#929b8a"))
    draw_string(font, Vector2(11, 370), "SIZE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#858e7d"))
    draw_rect(Rect2(11, 389, 43, 3), Color("#59634f"))
    draw_rect(Rect2(11, 389, brush_size * 2.3, 3), Color("#c7a36d"))
    draw_circle(Vector2(11 + brush_size * 2.3, 390), 5, Color("#e0bd85"))
    draw_string(font, Vector2(23, 415), str(brush_size), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#d8b57c"))
    draw_string(font, Vector2(8, 448), "[ / ]", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7d8878"))

func _draw_material_dock() -> void:
    draw_rect(Rect2(0, 632, 1280, 88), Color("#20261f"))
    draw_rect(Rect2(0, 632, 1280, 1), Color("#515947"))
    draw_string(font, Vector2(18, 660), "MATERIAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#89917f"))
    draw_string(font, Vector2(18, 677), "LIBRARY", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#89917f"))
    for i in range(MAT_IDS.size()):
        var rect := Rect2(235 + i * 108, 644, 101, 58)
        var active := selected_material == MAT_IDS[i]
        draw_rect(rect, Color("#3a4030") if active else Color("#272e26"))
        draw_rect(rect, Color("#b79a69") if active else Color("#424b3d"), false, 1.0)
        draw_rect(Rect2(rect.position + Vector2(9, 13), Vector2(27, 27)), MAT_COLORS[i])
        draw_rect(Rect2(rect.position + Vector2(9, 13), Vector2(27, 27)), Color("#e4d8b9", 0.4), false, 1.0)
        draw_string(font, rect.position + Vector2(44, 27), MAT_NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#e5dfcd") if active else Color("#b3b8a8"))
        draw_string(font, rect.position + Vector2(44, 43), str(i + 1).pad_zeros(2), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#9a8b6b"))
    draw_string(font, Vector2(1190, 665), "ATOM", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#bd9d6c"))
    draw_string(font, Vector2(1170, 682), "0.1.0", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7e8979"))

func _draw_status() -> void:
    draw_rect(Rect2(0, 56, 1280, 1), Color("#59614e", 0.35))
    draw_string(font, Vector2(80, 628), "LMB  PLACE     RMB  ERASE     SPACE  PAUSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#9aa18e"))
    draw_string(font, Vector2(1040, 628), "CELLS  %06d     FPS  %02d" % [world_count, fps_value], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#b5a27e"))

func _save_world() -> void:
    var payload := {
        "version": 1,
        "cells": cells.hex_encode(),
        "variants": variants.hex_encode(),
        "life": life.hex_encode()
    }
    var file := FileAccess.open("user://atom_world.json", FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(payload))
        file.close()

func _load_world() -> void:
    if not FileAccess.file_exists("user://atom_world.json"):
        return
    var file := FileAccess.open("user://atom_world.json", FileAccess.READ)
    if file == null:
        return
    var parsed = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY or int(parsed.get("version", 0)) != 1:
        return
    var loaded_cells := PackedByteArray()
    var loaded_variants := PackedByteArray()
    var loaded_life := PackedByteArray()
    loaded_cells = PackedByteArray().hex_decode(str(parsed.get("cells", "")))
    loaded_variants = PackedByteArray().hex_decode(str(parsed.get("variants", "")))
    loaded_life = PackedByteArray().hex_decode(str(parsed.get("life", "")))
    if loaded_cells.size() != SW * SH or loaded_variants.size() != SW * SH or loaded_life.size() != SW * SH:
        return
    cells = loaded_cells
    variants = loaded_variants
    life = loaded_life
