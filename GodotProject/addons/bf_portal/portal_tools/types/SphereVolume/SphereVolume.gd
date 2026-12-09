@tool
@icon("SphereVolumeIcon.svg")
class_name SphereVolume
extends Node3D

var _previous_scale = Vector3.ONE
var _enforcing_uniform_scale = false

## Debug color for the sphere gizmo
@export var debug_color: Color = Color(ProjectSettings.get_setting_with_override("debug/shapes/collision/shape_color")):
	set(value):
		debug_color = value
		update_gizmos()

## Draw a translucent sphere inside the wireframe gizmo
@export var debug_fill: bool = true:
	set(value):
		debug_fill = value
		update_gizmos()

func _ready() -> void:
	set_notify_transform(true)
	_enforce_uniform_scale(scale)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and not _enforcing_uniform_scale:
		_enforce_uniform_scale(scale)


func _enforce_uniform_scale(requested_scale: Vector3) -> void:
	var changed_axis = -1
	for axis in range(3):
		if is_equal_approx(requested_scale[axis], _previous_scale[axis]):
			continue
		if changed_axis >= 0:
			changed_axis = -2
			break
		changed_axis = axis

	var uniform_scale = requested_scale[changed_axis] if changed_axis >= 0 else requested_scale.length() / sqrt(3.0)
	uniform_scale = max(uniform_scale, 0.001)
	var enforced_scale = Vector3.ONE * uniform_scale
	if not scale.is_equal_approx(enforced_scale):
		_enforcing_uniform_scale = true
		scale = enforced_scale
		_enforcing_uniform_scale = false
	_previous_scale = scale