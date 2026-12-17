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
var _side := 1.0
var _bank := 0.0
var _lens := 0.0
var _end_orbit := 0.0
var _ending := false

func _ready():
	current = true
	fov = 44
	near = 0.095
	far = 120.0

func follow(h: Dictionary, foes: Array, take: int, dt: float, kick: float, t: float, finale:=0.0, events:=[]):
	var cut := take != _take
	_take = take
	var duel := take == 0 or take == 4
	var origin: Vector2 = h.pos/55.0
	var lead: Vector2 = foes[0].pos/55.0
	var offset := lead-origin
	var distance := offset.length()
	var view := get_viewport().get_visible_rect().size
	var ratio := clampf(view.x/view.y,1.0,2.55)
	# After a cross-through, keep fighting from the other side of the frame
	# instead of dragging the camera and joystick axes through half a turn.
	if cut:
		_side=1.0
		_bank=0.0
		_lens=0.0
		_orbit_velocity=0.0
		_ending=false
	var finish := smoothstep(0.,1.82,finale)
	var overhead := 0.0
	if duel:
		var angle := offset.angle()
		var bias := lerpf(.095,.895,smoothstep(2.15,7.35,distance))
		var line := cos(angle-orbit)
		if distance>.72 and line*_side<-.41:
			_side=-_side
		var desired := angle + (bias if _side>0. else PI-bias)
		if take == 0:
			desired+=.083*sin(.47*t)-.045
		if finale>0:
			if not _ending: _end_orbit = orbit
			_ending=true
			desired=_end_orbit+angle_difference(_end_orbit,desired)*.85*finish-_side*.12*finish
		if cut:
			orbit = desired
		elif distance>0.01:
			var difference := angle_difference(orbit,desired)
			var turn := smoothstep(1.55,4.8,distance)
			var spin := clampf(difference*(2.54+0.87*turn),-1.86,1.86)
			_orbit_velocity=lerpf(_orbit_velocity,spin,1.-exp(-dt*10.0))
			orbit += _orbit_velocity*dt
		# Gain height briefly when the boss passes between the hero and lens.
		overhead = (1.-smoothstep(.15,1.68,absf(offset.rotated(-orbit).x)))*smoothstep(0.,1.55,offset.rotated(-orbit).y)
	else:
		orbit = -0.91 if take == 1 else 0.0
	# A short optical push on impact. The stick and simulation always follow
	# the physical camera axis, independently of the focal length.
	var pulse := 0.0
	for event in events:
		var weight: float = 0.0
		match event.kind:
			"counter": weight = 1.13
			"parry": weight = 2.35
			"hurt","land": weight = .86
			"phase": weight = -1.85
			"shatter": weight = 2.5
		weight *= 1.-smoothstep(0.,.64,event.age/event.life)
		if absf(weight)>absf(pulse): pulse=weight
	var surge:float = sin(h.p*PI) if h.state=="dash" else 0.
	_lens=lerpf(_lens,pulse-surge*1.6,1.-exp(-dt*16.))
	fov=44.0-_lens-.95*finish
	_bank=lerpf(_bank,clampf(-_orbit_velocity*.014,-.023,.023),1.-exp(-dt*5.3))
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
		pan = clampf(along.x*0.385,-1.96,1.96)
		back = 4.15+2.65*close+maxf(0,along.y*.96)
		back = maxf(back, (absf(along.x-pan)+1.9)*3.25*meters+along.y)
		rise = 1.88+2.08*close+1.24*overhead
		incline = 0.090+0.222*close+.134*overhead
		# Lead a leap with a modest tilt, keeping the raised sword visible.
		if h.state=="jump":
			var leap:=sin(h.p*PI)
			incline -= .076*leap
			back += .58*leap
		if take == 0:
			back += .70+.23*cos(.47*t)
			pan -= .112
			rise -= .10
			incline -= .031
		if finale>0:
			# Unwind into a low-angle dolly as the crown breaks into light.
			pan = lerpf(pan,along.x*.50,finish)
			rise = lerpf(rise,1.87,finish)
			incline = lerpf(incline,.046,finish)
			back = lerpf(back,5.56+maxf(0.,along.y),finish)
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
		var omega := 12.5 if duel else 14.0
		var decay := exp(-omega*dt)
		var delta := _base-_target
		var impulse := _velocity+omega*delta
		_base = _target + (delta+impulse*dt)*decay
		_velocity = (_velocity-impulse*omega*dt)*decay
		var tilt := _slope-incline
		var torque := _tilt_velocity+omega*tilt
		_slope = incline+(tilt+torque*dt)*decay
		_tilt_velocity=(_tilt_velocity-torque*omega*dt)*decay
	rotation = Vector3(-_slope,-orbit,_bank)
	# During a fast dash the smoothed camera can briefly be overtaken. Fit
	# the feet and heads to the vertical field of view before the next draw.
	var ground_camera := Vector2(_base.x,_base.z)
	var vertical := atan(0.9*tan(deg_to_rad(fov)*.5))
	var depth_min := _base.y/tan(vertical+_slope)
	var extra := 0.
	for actor in foes+[h]:
		if actor.hp<=0 and not (actor.kind=='boss' and actor.p<1.): continue
		var view_pos:Vector2 = (actor.pos/55.-ground_camera).rotated(-orbit)
		var top := (3.82 if actor.kind=="boss" else (2.35 if actor.kind=="heavy" else 1.9)) + float(actor.z)/55.
		var safe := maxf(depth_min,absf(view_pos.x)/(ratio*.34))
		if top > _base.y:
			safe = maxf(safe,(top-_base.y)/tan(maxf(.12,vertical-_slope)))
		extra = maxf(extra,safe+view_pos.y)
	if extra>0.:
		_base += Vector3(-sin(orbit),0,cos(orbit))*extra
	position = _base + basis * Vector3(sin(t*61.0),cos(t*52.0),0)*kick*.0034
