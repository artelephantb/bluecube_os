extends Control


@onready var os_ref := $'SubViewportContainer/BluecubeOS'

@onready var config_app := preload('res://apps/config.tres')


func _ready() -> void:
	os_ref.register_app(config_app)
	if os_ref.apps_loaded() != Error.OK:
		os_ref.show_error('Apps are unable to load.')

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _on_bluecube_os_pressed_start(app_id: StringName) -> void:
	if app_id.begins_with('sys.'):
		os_ref.show_menu()
	else:
		os_ref.start_app()

func _on_bluecube_os_app_started(app_id: StringName) -> void:
	print(app_id)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
