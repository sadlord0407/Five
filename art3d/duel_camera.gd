extends Camera3D
## Track fighters in the camera's horizontal plane, independent of their animation.
## At long range the camera is just behind the left combatant's shoulder.
var orbit := 0.0
var _take := -1
var _target := Vector3.ZERO
var _slope := 0.0
var _base := Vector3.ZERO
var _orbit_velocity := 0.0
var _velocity := Vector3.ZERO
var _tilt_velocity := 0.0

func _ready():
	current = true
	fov = 44
	near = 0.095
	far = 120.0

func follow(h: Dictionary, foes: Array, take: int, dt: float, kick: float, t: float):
	var cut := take != _take
	_take = take
	var duel := take == 0 or take == 4
	var origin: Vector2 = h.pos/55.0
	var lead: Vector2 = foes[0].pos/55.0
	var offset := lead-origin
	var distance := offset.length()
	var view := get_viewport().get_visible_rect().size
	var ratio := clampf(view.x/view.y,1.0,2.55)
	# Let a roll pass across the lens. Do not spin 180 degrees to chase it.
	if duel:
		var desired := offset.angle() + lerpf(0.27,0.915,smoothstep(1.5,7.0,distance))
		if cut:
			orbit = desired
			_orbit_velocity = 0.
		elif distance>0.01:
			var difference := angle_difference(orbit,desired)
			var turn := smoothstep(1.55,4.8,distance)
			var spin := clampf(difference*(1.73+1.65*turn),-1.88,1.88)
			_orbit_velocity=lerpf(_orbit_velocity,spin,1.-exp(-dt*12.0))
			orbit += _orbit_velocity*dt
	else:
		orbit = -0.63 if take == 1 else 0.0
	var along := offset.rotated(-orbit)
	var meters := 1.0/maxf(0.01,ratio)
	var pan := 0.0
	var back := 0.0
	var rise := 0.0
	var incline := 0.0
	if duel:
		var wide := smoothstep(2.6,7.6,distance)
		# Rise when the fighters meet so the blade, feet and landing point stay visible.
		var close := 1.0-wide
		pan = clampf(along.x*0.43,-1.98,1.98)
		back = 4.55+2.85*close+maxf(0,along.y*.96)
		back = maxf(back, (absf(along.x-pan)+1.9)*3.25*meters+along.y)
		rise = 2.03+2.25*close
		incline = 0.100+0.244*close
		if take == 0:
			back += .62
			pan -= .14
			rise -= .075
			incline -= .052
	else:
		# A steady view in group fights. Accommodate a flanking enemy or retreat.
		var left := 0.0
		var right := 0.0
		var front := 0.0
		var rear := 0.0
		for enemy in foes:
			if enemy.hp <= 0: continue
			var rel: Vector2 = (enemy.pos/55.0-origin).rotated(-orbit)
			left = minf(left,rel.x)
			right = maxf(right,rel.x)
			front = minf(front,rel.y)
			rear = maxf(rear,rel.y)
		pan = (left+right)*0.42
		var across := (right-left)*0.5
		var size := maxf(across*3.45*meters+1.8,5.90)
		back = size+rear*0.80
		var melee := smoothstep(0.,5.,rear-front)
		rise = (3.22 if take==1 else 3.9)+maxf(0.0,size-6)*.65+rear*.52
		incline = atan2(rise-1.08,back+(-front-rear)*.37)-.012*melee-minf(.085,h.z*.00106) * (1.0 if take==1 else .21)
	var camera_plane := Vector2(pan,back).rotated(orbit)+origin
	_target = Vector3(camera_plane.x,rise,camera_plane.y)
	# Exact critically damped spring. Continuous velocity through changes in
	# direction, without the overshoot of a freely oscillating chase camera.
	if cut:
		_base = _target
		_velocity = Vector3.ZERO
		_slope = incline
		_tilt_velocity = 0.0
	else:
		var omega := 15.0
		var decay := exp(-omega*dt)
		var delta := _base-_target
		var impulse := _velocity+omega*delta
		_base = _target + (delta+impulse*dt)*decay
		_velocity = (_velocity-impulse*omega*dt)*decay
		var tilt := _slope-incline
		var torque := _tilt_velocity+omega*tilt
		_slope = incline+(tilt+torque*dt)*decay
		_tilt_velocity=(_tilt_velocity-torque*omega*dt)*decay
	rotation = Vector3(-_slope,-orbit,0)
	# During a fast dash the smoothed camera can briefly be overtaken. Fit
	# the feet and heads to the vertical field of view before the next draw.
	var ground_camera := Vector2(_base.x,_base.z)
	var vertical := atan(0.9*tan(deg_to_rad(fov)*.5))
	var depth_min := _base.y/tan(vertical+_slope)
	var extra := 0.
	for actor in foes+[h]:
		if actor.hp<=0: continue
		var view_pos:Vector2 = (actor.pos/55.-ground_camera).rotated(-orbit)
		var top := (3.52 if actor.kind=="boss" else 1.9) + float(actor.z)/55.
		var safe := maxf(depth_min,absf(view_pos.x)/(ratio*.34))
		if top > _base.y:
			safe = maxf(safe,(top-_base.y)/tan(maxf(.12,vertical-_slope)))
		extra = maxf(extra,safe+view_pos.y)
	if extra>0.:
		_base += Vector3(-sin(orbit),0,cos(orbit))*extra
	position = _base + basis * Vector3(sin(t*85.0),cos(t*67.0),0)*kick*.0045
