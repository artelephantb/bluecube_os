extends Node3D

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	$'MeshInstance3D2'.rotate(Vector3(0.0, 3.0, 0.3).normalized(), 0.005)
