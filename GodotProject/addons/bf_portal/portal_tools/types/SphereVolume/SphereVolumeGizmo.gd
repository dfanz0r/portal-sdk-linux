@tool
class_name SphereVolumeGizmo
extends EditorNode3DGizmoPlugin

const SphereVolume = preload("SphereVolume.gd")
const CIRCLE_SEGMENTS = 32
const SPHERE_RINGS = 16
const UNIT_SPHERE_RADIUS = 0.5
const ICON_PATH = "res://addons/bf_portal/portal_tools/types/SphereVolume/SphereVolumeIcon.svg"

var editor_plugin: EditorPlugin = null
var fill_material: StandardMaterial3D
var line_material: StandardMaterial3D


func _get_gizmo_name() -> String:
	return "SphereVolumeGizmo"


func _has_gizmo(for_node_3d: Node3D) -> bool:
	return for_node_3d is SphereVolume


func _init() -> void:
	create_handle_material("handles")
	line_material = StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_material.vertex_color_use_as_albedo = true
	line_material.set_flag(BaseMaterial3D.FLAG_SRGB_VERTEX_COLOR, true)

	fill_material = StandardMaterial3D.new()
	fill_material.albedo_color = Color(1, 1, 1, 0.0625)
	fill_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fill_material.render_priority = BaseMaterial3D.RENDER_PRIORITY_MIN + 1
	fill_material.cull_mode = BaseMaterial3D.CULL_BACK
	fill_material.set_flag(BaseMaterial3D.FLAG_DISABLE_FOG, true)
	fill_material.vertex_color_use_as_albedo = true
	fill_material.set_flag(BaseMaterial3D.FLAG_SRGB_VERTEX_COLOR, true)

	var contents = FileAccess.get_file_as_string(ICON_PATH)
	var new_image = Image.new()
	new_image.load_svg_from_string(contents, 3)
	var image_texture = ImageTexture.create_from_image(new_image)

	var mat_icon = StandardMaterial3D.new()
	mat_icon.albedo_color = Color.WHITE
	mat_icon.albedo_texture = image_texture
	mat_icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat_icon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_icon.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_icon.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat_icon.fixed_size = true
	add_material("icon", mat_icon)


func _redraw(gizmo: EditorNode3DGizmo) -> void:
	gizmo.clear()
	gizmo.add_unscaled_billboard(get_material("icon", gizmo), 0.04)
	var volume = gizmo.get_node_3d() as SphereVolume
	var lines = PackedVector3Array()

	for plane in range(3):
		for segment in range(CIRCLE_SEGMENTS):
			var start_angle = TAU * segment / CIRCLE_SEGMENTS
			var end_angle = TAU * (segment + 1) / CIRCLE_SEGMENTS
			lines.append(_circle_point(start_angle, plane))
			lines.append(_circle_point(end_angle, plane))

	if volume.debug_fill:
		gizmo.add_mesh(_create_sphere_mesh(volume.debug_color), fill_material)
	var line_color = volume.debug_color
	line_color.a = min(line_color.a * 2.0, 1.0)
	gizmo.add_lines(lines, line_material, false, line_color)
	var handles = PackedVector3Array([Vector3.RIGHT * UNIT_SPHERE_RADIUS])
	gizmo.add_handles(handles, get_material("handles", gizmo), [])


func _create_sphere_mesh(color: Color) -> ArrayMesh:
	var vertices = PackedVector3Array()
	var colors = PackedColorArray()
	var indices = PackedInt32Array()

	for ring in range(SPHERE_RINGS + 1):
		var latitude = PI * ring / SPHERE_RINGS
		for segment in range(CIRCLE_SEGMENTS):
			var longitude = TAU * segment / CIRCLE_SEGMENTS
			vertices.append(Vector3(sin(latitude) * cos(longitude), cos(latitude), sin(latitude) * sin(longitude)) * UNIT_SPHERE_RADIUS)
			colors.append(color)

	for ring in range(SPHERE_RINGS):
		for segment in range(CIRCLE_SEGMENTS):
			var next_segment = (segment + 1) % CIRCLE_SEGMENTS
			var top_left = ring * CIRCLE_SEGMENTS + segment
			var top_right = ring * CIRCLE_SEGMENTS + next_segment
			var bottom_left = (ring + 1) * CIRCLE_SEGMENTS + segment
			var bottom_right = (ring + 1) * CIRCLE_SEGMENTS + next_segment
			indices.append_array(PackedInt32Array([top_left, top_right, bottom_right, top_left, bottom_right, bottom_left]))

	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var sphere_mesh = ArrayMesh.new()
	sphere_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return sphere_mesh


func _circle_point(angle: float, plane: int) -> Vector3:
	match plane:
		0:
			return Vector3(cos(angle), sin(angle), 0) * UNIT_SPHERE_RADIUS
		1:
			return Vector3(cos(angle), 0, sin(angle)) * UNIT_SPHERE_RADIUS
		_:
			return Vector3(0, cos(angle), sin(angle)) * UNIT_SPHERE_RADIUS


func _get_handle_name(_gizmo: EditorNode3DGizmo, _handle_id: int, _secondary: bool) -> String:
	return "Uniform Scale"


func _get_handle_value(gizmo: EditorNode3DGizmo, _handle_id: int, _secondary: bool) -> Variant:
	var volume = gizmo.get_node_3d() as SphereVolume
	return volume.scale


func _set_handle(gizmo: EditorNode3DGizmo, _handle_id: int, _secondary: bool, camera: Camera3D, screen_pos: Vector2) -> void:
	var volume = gizmo.get_node_3d() as SphereVolume
	var axis_scale = volume.global_basis.x.length() / volume.scale.x
	if is_zero_approx(axis_scale):
		return

	var axis = volume.global_basis.x / axis_scale
	var camera_pos = camera.project_ray_origin(screen_pos)
	var ray_end = camera_pos + camera.project_ray_normal(screen_pos) * 4096
	var axis_end = volume.global_position + axis * 4096
	var closest_points = Geometry3D.get_closest_points_between_segments(
		volume.global_position, axis_end, camera_pos, ray_end
	)
	var uniform_scale = volume.global_position.distance_to(closest_points[0]) / axis_scale
	volume.scale = Vector3.ONE * max(uniform_scale, 0.001)


func _commit_handle(
	gizmo: EditorNode3DGizmo, _handle_id: int, _secondary: bool, restore: Variant, cancel: bool
) -> void:
	var volume = gizmo.get_node_3d() as SphereVolume
	if editor_plugin == null:
		printerr("Require editor plugin to function")
		return
	var undo_redo = editor_plugin.get_undo_redo()

	undo_redo.create_action("Edit SphereVolume Scale")
	undo_redo.add_do_property(volume, "scale", volume.scale)
	undo_redo.add_undo_property(volume, "scale", restore)
	if cancel:
		volume.scale = restore
	undo_redo.commit_action()