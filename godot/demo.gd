extends Control


@onready var os_ref := $'SubViewportContainer/BluecubeOS'

@onready var config_app := preload('res://apps/config.tres')


func _ready() -> void:
	#os_ref.register_app(config_app)
	if os_ref.apps_loaded() != Error.OK:
		os_ref.show_error('Apps are unable to load.')
