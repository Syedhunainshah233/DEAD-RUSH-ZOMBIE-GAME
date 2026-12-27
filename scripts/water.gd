class_name Water
extends Node2D
## PAANI: gaari ke aage aadha shaffaf, upar lehar aur jhaag, neeche andhera. "rich" ho to upar ki cheezon ka aks bhi.

var terrain: Terrain
var view_x := 0.0
var _made := {}


func step() -> void:
	for i in terrain.pools.size():
		var p: Array = terrain.pools[i]
		var close: bool = p[1] > view_x - 1700.0 and p[0] < view_x + 1900.0
		if close and not _made.has(i):
			_made[i] = _build(p)
			add_child(_made[i])
		elif not close and _made.has(i):
			_made[i].queue_free()
			_made.erase(i)


func _build(p: Array) -> MeshInstance2D:
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var x: float = p[0] - 40.0
	var n := 0
	while true:
		var g := maxf(terrain.height_at(x) + 34.0, p[2] + 2.0)
		v.append_array([Vector2(x - p[0], -16.0), Vector2(x - p[0], g - p[2])])
		uv.append_array([Vector2(x - p[0], -16.0), Vector2(x - p[0], g - p[2])])
		if n > 0:
			var a := n * 2
			idx.append_array([a - 2, a, a - 1, a, a + 1, a - 1])
		n += 1
		if x >= p[1] + 40.0:
			break
		x = minf(x + 24.0, p[1] + 40.0)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := MeshInstance2D.new()
	m.mesh = mesh
	m.position = Vector2(p[0], p[2])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water_rich.gdshader" if Game.rich else "res://shaders/water.gdshader")
	mat.set_shader_parameter("noise", load("res://assets/fx/noise.webp"))
	var deep := terrain.in_tunnel(p[0])
	var ice: bool = p[3]
	mat.set_shader_parameter("shallow", Color(0.34, 0.56, 0.70) if ice else (Color(0.20, 0.27, 0.24) if deep else Color(0.30, 0.38, 0.36)))
	mat.set_shader_parameter("dark", Color(0.05, 0.14, 0.24) if ice else (Color(0.03, 0.05, 0.05) if deep else Color(0.06, 0.10, 0.11)))
	mat.set_shader_parameter("foam", Color(0.94, 0.98, 1.0) if ice else (Color(0.55, 0.60, 0.52) if deep else Color(0.82, 0.87, 0.84)))
	m.material = mat
	return m


func clear() -> void:
	for i: int in _made.keys():
		_made[i].queue_free()
	_made.clear()
