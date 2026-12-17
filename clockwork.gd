extends RefCounted
## Nine bronze clock hands pivot behind the dancer, then travel to the edge of
## the existing attack zone. They never make a second or unmarked hit.
const BRASS := Color("e99b36")
const EDGE := Color("6d342b")
const LIGHT := Color("fff0a1")
const WHITE := Color("fff7d5")
const BLAZE := Color("bb3621")
var projection := 0.48

func hand(c: Node2D, root: Vector2, axis: Vector2, length: float, width: float, a: float, cast: float):
	if a < 0.02 or length < 3: return
	var d := axis.normalized()
	var n := d.orthogonal()*width
	var point := root+d*length
	var base := root+d*length*0.14
	var mid := root+d*length*0.65
	var edge := Color(EDGE,a)
	var light := Color(LIGHT,a)
	var bronze := Color(BRASS,a)
	var hot := smoothstep(0.05,0.54,cast)
	edge = edge.lerp(Color(Color("540924"),a),hot)
	light = light.lerp(Color(Color("fffbe9"),a),hot)
	bronze = bronze.lerp(Color(Color("fb2c32"),a),hot)
	c.draw_line(root-d*5,base,edge,width*0.72,true)
	c.draw_line(root-d*5,base,bronze,width*0.39,true)
	c.draw_circle(root-d*4,2.1,light)
	c.draw_colored_polygon(PackedVector2Array([base-n*0.61,mid-n,point,mid+n,base+n*0.61]),edge)
	c.draw_colored_polygon(PackedVector2Array([base,mid-n*0.72,point,mid+n*0.76]),bronze)
	c.draw_colored_polygon(PackedVector2Array([base,mid-n*0.76,point]),light)
	c.draw_colored_polygon(PackedVector2Array([mid-d*6,mid+n*0.45,point-d*6,mid-n*0.45]),Color(BLAZE,a))
	c.draw_line(base-n*1.36,base+n*1.36,edge,width*0.82,true)
	c.draw_line(base-n*1.25,base+n*1.25,light,width*0.44,true)
	c.draw_line(mid-n*0.77,point,Color(WHITE,a),1.3,true)

	if hot>0:
		var tail := point-d*length*0.52
		c.draw_colored_polygon(PackedVector2Array([tail-n*1.12,point,tail+n*1.12,tail+d*7]),Color(Color("ff1427"),hot*a))
		c.draw_polyline(PackedVector2Array([tail-n*1.12,point,tail+n*1.12]), Color(Color("65142c"),hot*a),3.7,true)
		c.draw_polyline(PackedVector2Array([tail-n*1.12,point,tail+n*1.12]),Color(Color("fffadd"),hot*a),1.5,true)
		c.draw_line(tail+d*5,point,Color(1,0.97,0.87,hot*a),2.2,true)
		c.draw_circle(point,3.2,Color(1.0,0.96,0.75,hot*a))

func fan(c: Node2D, f: Dictionary, clock: float, lock_point: Vector2):
	if f.kind != "boss": return
	var active: bool = f.phase == 2
	var pose: String = f.state
	var p: float = f.p
	var hub: Vector2 = f.origin - Vector2(0,(169 if active else 147)+4*sin(2.65*clock))
	var power := 0.0
	var flight := 0.0
	var alpha := 1.0
	var reach := 1.0
	if not active: alpha = 0.86
	match pose:
		"phase": power = sin(p*PI)
		"wind":
			power = smoothstep(0.0,0.72,p)
			if f.repeat: flight = smoothstep(0.76,1.0,p)
		"hold":
			power = 1
			flight = smoothstep(0.72,1.0,p)
		"strike":
			power = 1
			flight = 1 if active else 0
			alpha = 1.0-smoothstep(0.05,0.93,p)
		"recover":
			# Hands fold away to leave a plain silhouette during the counter.
			alpha = smoothstep(0.60,1.0,p)
			reach = alpha
		"dead": alpha = 1.0-p
		_: power = 0.035*sin(2.65*clock)
	var spread := 1.75+power*0.31
	var radius := 63.0+power*17
	if flight == 0 and alpha > 0.05:
		for r in [radius-9,radius-5]:
			c.draw_arc(hub,r,-PI/2-spread,-PI/2+spread,58,Color(EDGE,alpha*0.82),2.8,true)
			c.draw_arc(hub,r-1,-PI/2-spread,-PI/2+spread,58,Color(LIGHT,alpha),1.6,true)
	for i in 9:
		var sector := (i-4)*0.25
		var out := Vector2.from_angle(-PI/2+sector*spread)
		var mounted := hub+out*radius
		var length := (42.0+power*14+(10 if i%2==0 else 0))*reach
		var position := mounted
		var dir := out
		if flight > 0:
			var target: Vector2
			var aim: Vector2 = f.dir
			match f.move:
				"line": target = aim*f.reach+aim.orthogonal()*sector*f.width
				"cut": target = aim.rotated(f.arc*sector)*f.reach
				_: target = aim.rotated((i-4)*TAU/9)*f.reach
			var edge := lock_point + Vector2(target.x,target.y*projection)
			dir = (edge-mounted).normalized()
			var travel := flight
			if f.move == "line":
				# All hands converge into the marked lane, stagger on the blade axis.
				edge -= aim*Vector2(1,projection)*(i%3)*34.0
			length *= lerpf(1.0,0.68,travel)
			position = mounted.lerp(edge-dir*length,travel)
			var trail := position.lerp(mounted,0.5)
			c.draw_line(trail,position,Color(0.92,0.31,0.08,0.42*alpha),5,true)
			c.draw_line(trail,position,Color(1.0,0.84,0.4,0.85*alpha),1.6,true)
		hand(c,position,dir,length,4.5+power*1.35,alpha,flight)
