extends SceneTree

func _initialize() -> void:
    call_deferred("_capture_preview")

func _capture_preview() -> void:
    var packed_scene: PackedScene = load("res://scenes/main.tscn")
    var game: Node = packed_scene.instantiate()
    root.add_child(game)

    for frame in range(12):
        await process_frame

    var preview: Image = root.get_texture().get_image()
    var result: Error = preview.save_png("build/PROJECT_ATOM-preview.png")
    if result != OK:
        push_error("Could not save preview image: %s" % result)
        quit(1)
        return

    print("Preview saved: build/PROJECT_ATOM-preview.png")
    quit(0)
