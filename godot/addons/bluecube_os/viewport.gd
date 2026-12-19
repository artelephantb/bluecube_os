class_name BluecubeOS
extends SubViewport


signal pressed_start(app_id: StringName)
signal app_started(app_id: StringName)


const ICON_SIZE := 64

const SUN_ANGLE := -45.0

const CUBE_ROTATION_SPEED := 4
const CUBE_START_SPEED := 6

const APP_SHRINK_GROW_SPEED := 0.3


@export var time: Dictionary


var primary_color := Color.from_ok_hsl(0.7, 1.0, 0.5, 1.0)

var ui_theme := preload('res://addons/bluecube_os/theme.tres')
@onready var ui_theme_panel_stylebox := ui_theme.get_stylebox('panel', 'PanelContainer')


var scene := Node3D.new()
var camera_ref := Camera3D.new()

var environment_ref := WorldEnvironment.new()
var sun_ref := DirectionalLight3D.new()

var cube_ref := preload('res://addons/bluecube_os/models/cube.glb').instantiate()
enum CubeState {
	ERROR,
	APPEAR, DISAPPEAR,
	IDLE,
	ROTATE_LEFT, ROTATE_RIGHT,
	STARTING
}
var cube_state: CubeState

var model_ref := MeshInstance3D.new()

var canvas_ref := CanvasLayer.new()

var turn_left_icon_texture := preload('res://addons/bluecube_os/icons/arrow_left.png')
var turn_left_icon_ref := TextureRect.new()

var turn_right_icon_texture := preload('res://addons/bluecube_os/icons/arrow_right.png')
var turn_right_icon_ref := TextureRect.new()

var app_title_ref := Label.new()

var top_bar_ref := PanelContainer.new()
var time_label_ref := Label.new()

var blur_material := preload('res://addons/bluecube_os/materials/blur.tres')
var blur_overlay_ref := ColorRect.new()

var music := preload('res://addons/bluecube_os/audio/music/waves.mp3')
var music_player_ref := AudioStreamPlayer.new()

const SOUNDS: Dictionary[String, AudioStream] = {
	'error': preload('res://addons/bluecube_os/audio/sounds/error.mp3'),
	'menu_back': preload('res://addons/bluecube_os/audio/sounds/menu_back.mp3'),
	'menu_close': preload('res://addons/bluecube_os/audio/sounds/menu_close.mp3'),
	'menu_open': preload('res://addons/bluecube_os/audio/sounds/menu_open.mp3'),
	'menu_select': preload('res://addons/bluecube_os/audio/sounds/menu_select.mp3'),
	'press_start': preload('res://addons/bluecube_os/audio/sounds/press_start.mp3')
}

var playing_sounds: Array[AudioStreamPlayer] = []

var apps: Array[App] = []
var current_app: App
var app_idx := 0

var menus: Array[Control] = []

var turning_cube := false

var had_error := false


func play_sound(sound: String) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = SOUNDS[sound]
	playing_sounds.append(player)
	add_child(player)
	player.play()


func show_error(err: String) -> void:
	printerr(err)

	had_error = true
	set_cube_state(CubeState.ERROR)

	music_player_ref.stop()
	play_sound('error')


func register_app(app: App) -> void:
	apps.append(app)

func apps_loaded() -> Error:
	if len(apps) == 0:
		return Error.ERR_CANT_ACQUIRE_RESOURCE

	_load_app_idx()
	return Error.OK

func _load_app_idx() -> void:
	if app_idx == len(apps):
		app_idx = 0
	elif app_idx == -1:
		app_idx = len(apps) - 1
	current_app = apps[app_idx]
	app_title_ref.text = current_app.title

	model_ref.mesh = current_app.model

func _shrink_then_load_app() -> void:
	var tween_shrink := get_tree().create_tween()
	tween_shrink.tween_property(model_ref, 'scale', Vector3.ZERO, APP_SHRINK_GROW_SPEED)
	tween_shrink.finished.connect(func():
		_load_app_idx()
		var tween_grow := get_tree().create_tween()
		tween_grow.tween_property(model_ref, 'scale', Vector3.ONE, APP_SHRINK_GROW_SPEED)
	)


func set_cube_state(new_state: CubeState) -> void:
	cube_state = new_state
	match new_state:
		CubeState.ERROR:
			cube_ref.scale = Vector3.ONE
			cube_ref.rotation = Vector3.ZERO
		CubeState.APPEAR:
			app_title_ref.show()
			turn_left_icon_ref.show()
			turn_right_icon_ref.show()

			cube_ref.scale.x = 0.0
			cube_ref.scale.y = 0.0

			var tween := get_tree().create_tween()
			tween.set_trans(Tween.TRANS_QUAD)
			tween.tween_property(cube_ref, 'scale:x', 1.0, 0.2)
			tween.set_parallel(true)
			tween.tween_property(cube_ref, 'scale:y', 1.0, 0.5)
			set_cube_state(CubeState.IDLE)
		CubeState.DISAPPEAR:
			app_title_ref.hide()
			turn_left_icon_ref.hide()
			turn_right_icon_ref.hide()

			var tween := get_tree().create_tween()
			tween.set_trans(Tween.TRANS_QUAD)
			tween.tween_property(cube_ref, 'scale:x', 0.0, 0.2)
			tween.set_parallel(true)
			tween.tween_property(cube_ref, 'scale:y', 0.0, 0.5)
		CubeState.IDLE:
			turning_cube = false
		CubeState.ROTATE_LEFT:
			app_idx -= 1
			_shrink_then_load_app()

			turning_cube = true

			var tween := get_tree().create_tween()
			tween.set_trans(Tween.TRANS_QUAD)
			tween.set_parallel(true)
			tween.tween_property(cube_ref, 'position:y', sin((Time.get_ticks_msec() + CUBE_ROTATION_SPEED * 100) / 5000.0) * 0.1, CUBE_ROTATION_SPEED * 0.1)
			tween.tween_property(cube_ref, 'rotation:y', deg_to_rad(90.0), CUBE_ROTATION_SPEED * 0.1)
			tween.tween_property(cube_ref, 'rotation:x', -sin((Time.get_ticks_msec() + CUBE_ROTATION_SPEED * 100) / 10000.0) * 0.1, CUBE_ROTATION_SPEED * 0.1)
			tween.tween_property(cube_ref, 'rotation:z', 0.0, CUBE_ROTATION_SPEED * 0.1)
			tween.finished.connect(func():
				cube_ref.rotation.x = 0.0
				cube_ref.rotation.y = 0.0
				cube_ref.rotation.z = sin(Time.get_ticks_msec() / 10000.0) * 0.1
				set_cube_state(CubeState.IDLE)
			)
		CubeState.ROTATE_RIGHT:
			app_idx += 1
			_shrink_then_load_app()

			turning_cube = true

			var tween := get_tree().create_tween()
			tween.set_trans(Tween.TRANS_QUAD)
			tween.set_parallel(true)
			tween.tween_property(cube_ref, 'position:y', sin((Time.get_ticks_msec() + CUBE_ROTATION_SPEED * 100) / 5000.0) * 0.1, CUBE_ROTATION_SPEED * 0.1)
			tween.tween_property(cube_ref, 'rotation:y', -deg_to_rad(90.0), CUBE_ROTATION_SPEED * 0.1)
			tween.tween_property(cube_ref, 'rotation:x', sin((Time.get_ticks_msec() + CUBE_ROTATION_SPEED * 100) / 10000.0) * 0.1, CUBE_ROTATION_SPEED * 0.1)
			tween.tween_property(cube_ref, 'rotation:z', 0.0, CUBE_ROTATION_SPEED * 0.1)
			tween.finished.connect(func():
				cube_ref.rotation.x = 0.0
				cube_ref.rotation.y = 0.0
				cube_ref.rotation.z = sin(Time.get_ticks_msec() / 10000.0) * 0.1
				set_cube_state(CubeState.IDLE)
			)
		CubeState.STARTING:
			turning_cube = true

			var tween := get_tree().create_tween()
			tween.set_trans(Tween.TRANS_CUBIC)
			tween.set_parallel(true)
			tween.tween_property(cube_ref, 'scale', Vector3.ZERO, CUBE_START_SPEED * 0.1)
			tween.tween_property(cube_ref, 'position:y', 0.0, CUBE_START_SPEED * 0.1)
			tween.tween_property(cube_ref, 'rotation:y', 5.0, CUBE_START_SPEED * 0.1)
			tween.tween_property(cube_ref, 'rotation:z', 0.0, CUBE_START_SPEED * 0.1)
			tween.finished.connect(func():
				app_started.emit(current_app.id)
			)


func start_app() -> void:
	set_cube_state(CubeState.STARTING)
	music_player_ref.stop()
	play_sound('press_start')
	play_sound('menu_back')


func open_menu(menu: Control) -> void:
	if len(menus) != 0:
		menus[-1].hide()
	menus.append(menu)
	canvas_ref.add_child(menu)

	if cube_state != CubeState.DISAPPEAR:
		set_cube_state(CubeState.DISAPPEAR)
	play_sound('menu_open')

func close_menu() -> void:
	menus.pop_back().queue_free()
	if len(menus) == 0:
		set_cube_state(CubeState.APPEAR)
	play_sound('menu_close')


func _ready() -> void:
	own_world_3d = true

	add_child(scene)
	scene.add_child(camera_ref)

	environment_ref.environment = Environment.new()
	environment_ref.environment.background_mode = Environment.BG_COLOR
	environment_ref.environment.background_color = Color.BLACK
	scene.add_child(environment_ref)

	sun_ref.rotation = Vector3(deg_to_rad(SUN_ANGLE), 0.0, 0.0)
	sun_ref.light_energy = 0.1
	scene.add_child(sun_ref)

	cube_ref.position = Vector3(0.0, 0.0, -2.0)
	set_cube_state(CubeState.APPEAR)
	scene.add_child(cube_ref)

	cube_ref.add_child(model_ref)

	scene.add_child(canvas_ref)

	turn_left_icon_ref.texture = turn_left_icon_texture
	canvas_ref.add_child(turn_left_icon_ref)

	turn_right_icon_ref.texture = turn_right_icon_texture
	canvas_ref.add_child(turn_right_icon_ref)

	app_title_ref.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas_ref.add_child(app_title_ref)

	var top_bar_stylebox := ui_theme_panel_stylebox.duplicate()
	top_bar_stylebox.border_width_left = 0
	top_bar_stylebox.border_width_right = 0
	top_bar_stylebox.border_width_top = 0
	top_bar_ref.add_theme_stylebox_override('panel', top_bar_stylebox)
	top_bar_ref.set_anchors_preset(Control.PRESET_TOP_WIDE)
	canvas_ref.add_child(top_bar_ref)

	time_label_ref.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_bar_ref.add_child(time_label_ref)

	blur_overlay_ref.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur_overlay_ref.material = blur_material
	blur_overlay_ref.z_index = 1
	canvas_ref.add_child(blur_overlay_ref)

	music_player_ref.stream = music
	add_child(music_player_ref)
	music_player_ref.play()
	play_sound('menu_open')

func _process(_delta: float) -> void:
	process_cube_animation()
	process_ui()

	var sound_idx := 0
	while sound_idx < len(playing_sounds):
		var sound := playing_sounds[sound_idx]
		if sound.playing:
			sound_idx += 1
		else:
			sound.queue_free()
			playing_sounds.remove_at(sound_idx)

	if had_error: return
	if turning_cube: return
	if cube_state == CubeState.DISAPPEAR: return

	if Input.is_action_just_pressed('ui_accept'):
		pressed_start.emit(current_app.id)
	elif Input.is_action_just_pressed('ui_left'):
		set_cube_state(CubeState.ROTATE_LEFT)
		play_sound('menu_select')
	elif Input.is_action_just_pressed('ui_right'):
		set_cube_state(CubeState.ROTATE_RIGHT)
		play_sound('menu_select')


func process_cube_animation() -> void:
	match cube_state:
		CubeState.IDLE:
			cube_ref.position.y = sin(Time.get_ticks_msec() / 5000.0) * 0.1

			#cube_ref.rotation.y = sin(Time.get_ticks_msec() / 5000.0) * 0.2
			cube_ref.rotation.z = sin(Time.get_ticks_msec() / 10000.0) * 0.1

func process_ui() -> void:
	var viewport_size := get_visible_rect().size
	var viewport_turn_icons_y: float = viewport_size.y / 2.0 - sin(Time.get_ticks_msec() / 5000.0)

	turn_left_icon_ref.position = Vector2(viewport_size.x / 4.0 - ICON_SIZE * 0.5, viewport_turn_icons_y)
	turn_right_icon_ref.position = Vector2(3 * (viewport_size.x / 4.0) - ICON_SIZE * 0.5, viewport_turn_icons_y)

	app_title_ref.position = Vector2(viewport_size.x / 2.0 - app_title_ref.size.x * 0.5, 4 * (viewport_size.y / 5.0))

	if !time:
		var time_dict := Time.get_datetime_dict_from_system()
		time_label_ref.text = '%d:%d, %d/%d/%d' % [time_dict.hour, time_dict.minute, time_dict.year, time_dict.month, time_dict.day]
	else:
		time_label_ref.text = '%d:%d, %d/%d/%d' % [time.hour, time.minute, time.year, time.month, time.day]
