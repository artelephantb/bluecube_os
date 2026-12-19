extends Control


signal exit


@onready var text_ref := $'MarginContainer/VBoxContainer/Text'


var options := {
	'option_1': true,
	'option_2': true,
	'option_3': true
}
var selected_option := 0


func _ready() -> void:
	render()

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed('ui_cancel'):
		exit.emit()
	elif Input.is_action_just_pressed('ui_accept'):
		click()
	elif Input.is_action_just_pressed('ui_up') and selected_option > 0:
		selected_option -= 1
		render()
	elif Input.is_action_just_pressed('ui_down') and selected_option < len(options) - 1:
		selected_option += 1
		render()


func render() -> void:
	text_ref.text = ''

	var keys := options.keys()
	for option_idx in len(options):
		var option_id: String = keys[option_idx]
		text_ref.text += option_id.capitalize() + ': ' + str(options[option_id])
		if selected_option == option_idx:
			text_ref.text += ' <'
		text_ref.text += '\n'

func click() -> void:
	var option_id: String = options.keys()[selected_option]
	match typeof(options[option_id]):
		TYPE_BOOL:
			options[option_id] = !options[option_id]
		_:
			printerr('Unable to match type: ' + type_string(typeof(options[option_id])))

	render()
