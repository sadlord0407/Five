extends Node3D
## A circular masonry floor on the XZ plane. All movement still takes place at y=0.
## Each material, including all twelve inscriptions, costs one surface per pass.

const SURFACE := preload("res://art3d/dial_surface.gdshader")
const CUTS := 288
const HOUR := TAU / 12.0
const NUMERALS := ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
enum { STONE, LAPIS, BRONZE, BRASS, GILT, LIGHT, OXIDE }

var _mesh := ArrayMesh.new()
var _batches := []
var _random := RandomNumberGenerator.new()

class Batch:
	var points := PackedVector3Array()
	var norms := PackedVector3Array()
	var uv := PackedVector2Array()
	var sizes := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u0: float, u1: float, size: Vector2, seed_value: float) -> void:
		var start := points.size()
		var normal := (c-a).cross(b-a).normalized()
		if normal.is_zero_approx():
			normal = Vector3.UP
		points.append_array(PackedVector3Array([a,b,c,d]))
		uv.append_array(PackedVector2Array([Vector2(u0,0),Vector2(u1,0),Vector2(u1,1),Vector2(u0,1)]))
		for k in 4:
			norms.append(normal)
			sizes.append(size)
			colors.append(Color(1,1,1,seed_value))
		indices.append_array(PackedInt32Array([start,start+1,start+2,start,start+2,start+3]))

	func attach(mesh: ArrayMesh, material: Material) -> void:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = sizes
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,material)

func _texture(cellular: bool) -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 571 if cellular else 1019
	noise.frequency = 0.028 if cellular else 0.026
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR if cellular else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE if cellular else FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.57
	var picture := noise.get_seamless_image(512,512)
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)

func setup() -> void:
	_random.seed = 332
	for i in 7:
		_batches.append(Batch.new())
	_paving()
	_compass()
	_hours()
	_rim()
	var grain := _texture(false)
	var cracks := _texture(true)
	var palette := ["76636b","182339","553221","9a5e2f","e49e49","ffdc8b","19445a"]
	var glow := [0.017,0.04,0.06,0.10,0.17,0.23,0.08]
	for i in _batches.size():
		var material := ShaderMaterial.new()
		material.shader = SURFACE
		material.set_shader_parameter("grain_map",grain)
		material.set_shader_parameter("fissures",cracks)
		material.set_shader_parameter("surface_kind",i)
		material.set_shader_parameter("tint",Color(palette[i]))
		material.set_shader_parameter("gleam",glow[i])
		_batches[i].attach(_mesh,material)
	_batches.clear()
	var dial := MeshInstance3D.new()
	dial.name = "Solarium"
	dial.mesh = _mesh
	dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dial)
	add_child(preload("res://art3d/dial_horizon.gd").new().make(grain))

func _axis(angle: float) -> Vector3:
	return Vector3(sin(angle),0,-cos(angle))

# Variable-height edges form a continuous profile from the centre to the lip.
func _band(mat: int, r0: float, r1: float, h0: float, h1: float, blocks: int = 24, offset: int = 0) -> void:
	var slices := int(CUTS / blocks)
	var size := Vector2(PI * (r0+r1) / blocks, Vector2(r1-r0,h1-h0).length())
	var shade := 0.0
	for j in CUTS:
		var step := j % slices
		if step == 0:
			shade = _random.randf()
		var a := _axis(TAU * (j+offset+1) / CUTS)
		var b := _axis(TAU * (j+offset) / CUTS)
		_batches[mat].face(a*r0+Vector3.UP*h0,b*r0+Vector3.UP*h0,
				b*r1+Vector3.UP*h1,a*r1+Vector3.UP*h1,
				float(step+1)/slices,float(step)/slices,size,shade)

func _inlay(radius: float, width: float) -> void:
	_band(BRONZE,radius,radius+width*0.12,0.0,0.006)
	_band(LIGHT,radius+width*0.12,radius+width*0.23,0.006,0.011)
	_band(BRASS,radius+width*0.23,radius+width*0.77,0.011,0.011)
	_band(GILT,radius+width*0.77,radius+width*0.88,0.011,0.006)
	_band(BRONZE,radius+width*0.88,radius+width,0.006,0.0)

func _paving() -> void:
	_band(LAPIS,0.004,0.44,0.0,0.0,4,36)
	_inlay(0.44,0.09)
	_band(STONE,0.53,1.02,0.0,0.0,8,19)
	_band(STONE,1.02,1.49,0.0,0.0,12,7)
	_band(STONE,1.49,2.02,0.0,0.0,16,4)
	_inlay(2.02,0.045)
	_band(STONE,2.065,2.51,0.0,0.0,18,9)
	_band(STONE,2.51,2.95,0.0,0.0,24,1)
	_band(STONE,2.95,3.44,0.0,0.0,24,7)
	_inlay(3.44,0.14)
	_band(STONE,3.58,4.02,0.0,0.0,32,1)
	_band(STONE,4.02,4.43,0.0,0.0,32,6)
	_band(STONE,4.43,4.91,0.0,0.0,36,0)
	_band(STONE,4.91,5.32,0.0,0.0,36,4)
	_band(STONE,5.32,5.77,0.0,0.0,48,1)
	_band(STONE,5.77,6.20,0.0,0.0,48,4)
	_band(STONE,6.20,6.67,0.0,0.0,48,1)
	_inlay(6.67,0.13)
	_band(LAPIS,6.8,7.49,0.0,0.0,48,3)
	_inlay(7.49,0.11)
	_band(STONE,7.60,8.13,0.0,0.0,48)

func _plate(mat: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	if (c-a).cross(b-a).y < 0:
		_batches[mat].face(c,b,a,d,0.0,1.0,Vector2.ONE,0.5)
	else:
		_batches[mat].face(a,b,c,d,0.0,1.0,Vector2.ONE,0.5)

func _triangle(mat: int, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Keep a single winding for the inlays regardless of which side of a spoke.
	if (c-a).cross(b-a).y < 0:
		_batches[mat].face(a,c,b,b,0.0,1.0,Vector2.ONE,0.5)
	else:
		_batches[mat].face(a,b,c,c,0.0,1.0,Vector2.ONE,0.5)

func _diamond(center: Vector3, axis: Vector3, h: float, w: float) -> void:
	var side := axis.cross(Vector3.UP) * w
	var v := axis*h
	var peak := center+Vector3.UP*0.008
	_triangle(LIGHT,center-v,center-side,peak)
	_triangle(GILT,center-v,center+side,peak)
	_triangle(BRONZE,center+v,center+side,peak)
	_triangle(BRASS,center+v,center-side,peak)

func _compass() -> void:
	for i in 8:
		var axis := _axis(TAU*i/8.0)
		var right := axis.cross(Vector3.UP)
		var length := 2.47 if i%2==0 else 1.48
		var width := 0.19 if i%2==0 else 0.13
		var base := axis*0.42 + Vector3.UP*0.015
		var tip := axis*length + Vector3.UP*0.015
		var spine := base + Vector3.UP*0.008
		var point := tip - axis*0.17
		for sign_x in [-1,1]:
			var side: Vector3 = right * sign_x
			var a := base+side*width
			var b := base+side*(width-0.027)
			_plate(GILT if sign_x==1 else LIGHT,a,b,point,tip)
			_triangle(OXIDE if sign_x==1 else BRASS,spine,b,point)
		_diamond(axis*3.51+Vector3.UP*0.015,axis,0.14,0.068)
		_diamond(axis*0.17+Vector3.UP*0.009,axis,0.169,0.061 if i%2==0 else 0.046)
	# Centre cabochon covers the inner pole of the tessellation.
	_diamond(Vector3.UP*0.021,Vector3.FORWARD,0.093,0.093)

# Fine slab-serif copperplate numerals, laid out on the tangent of each hour.
func _stroke(center: Vector3, axis: Vector3, a: Vector2, b: Vector2, thickness: float, mat: int) -> void:
	var right := axis.cross(Vector3.UP)
	var start := center+right*a.x+axis*a.y
	var end := center+right*b.x+axis*b.y
	var cross_axis := (end-start).normalized().cross(Vector3.UP)*thickness*0.5
	_plate(mat,start+cross_axis,start-cross_axis,end-cross_axis,end+cross_axis)

func _glyph(letter: String, pos: Vector3, axis: Vector3) -> void:
	var span := 0.142 if letter != "I" else 0.0
	for direction in [-1,1]:
		var left: float = direction*span
		var right: float = -left if letter == "X" else 0.0
		var gold := LIGHT if direction == -1 else GILT
		_stroke(pos,axis,Vector2(left,-0.202),Vector2(right,0.202),0.048 if direction == -1 else 0.023,gold)
		var raised := pos+Vector3.UP*0.0008
		_stroke(raised,axis,Vector2(left-0.077,-0.202),Vector2(left+0.077,-0.202),0.023,LIGHT)
		if letter != "V":
			_stroke(raised,axis,Vector2(right-0.077,0.202),Vector2(right+0.077,0.202),0.023,LIGHT)
		if letter == "I": break
		pos.y += 0.0015

func _hours() -> void:
	for i in 12:
		var label: String = NUMERALS[i]
		var center := PI-i*HOUR
		var width := 0.0
		for letter in label:
			width += 0.22 if letter=="I" else 0.45
		var cursor := -width*0.5
		for letter in label:
			var size := 0.22 if letter=="I" else 0.45
			var axis := _axis(center-(cursor+size*0.5)/7.145)
			_glyph(letter,axis*7.145+Vector3.UP*0.008,axis)
			cursor += size
		for j in range(2,9):
			var axis := _axis(center+HOUR*j/10.0)
			var at := axis*7.145+Vector3.UP*0.006
			if j==5:
				_diamond(at,axis,0.119,0.068)
			for side in [-1,1]:
				var a: float = 0.35*side
				var b: float = (0.18 if j==5 else (0.24 if j%2==0 else 0.29))*side
				_stroke(at,axis,Vector2(0,a),Vector2(0,b),0.023 if j==5 else 0.016,GILT)

func _rim() -> void:
	_band(GILT,8.13,8.185,0.0,0.018)
	_band(LIGHT,8.185,8.25,0.018,-0.025)
	_band(BRASS,8.25,8.25,-0.025,-0.104)
	_band(BRONZE,8.25,8.16,-0.104,-0.155)
	_band(LAPIS,8.16,8.16,-0.155,-0.55,48)
	_band(BRASS,8.16,8.20,-0.55,-0.59)
	_band(GILT,8.20,8.20,-0.59,-0.67)
	_band(BRONZE,8.20,7.96,-0.67,-0.81)
	_band(STONE,7.96,7.96,-0.81,-1.52,48)
	_band(BRONZE,7.96,7.54,-1.52,-1.84)
