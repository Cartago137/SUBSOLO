extends Control
## Original line icons drawn on the touch controls.
var action := ""
var tint := Color("#e6e8d8")

func _draw() -> void:
	var c := size*0.5
	var k := minf(size.x,size.y)/40.0
	var col := tint
	match action:
		"attack":
			draw_line(c+Vector2(-12,12)*k,c+Vector2(12,-12)*k,col,4*k,true)
			draw_line(c+Vector2(3,-12)*k,c+Vector2(12,-12)*k,col,4*k,true)
			draw_line(c+Vector2(12,-12)*k,c+Vector2(12,-3)*k,col,4*k,true)
			draw_line(c+Vector2(-13,3)*k,c+Vector2(-3,13)*k,col,3*k,true)
		"interact":
			draw_arc(c+Vector2(0,-2)*k,12*k,0.0,TAU,32,col,2.5*k,true)
			draw_circle(c+Vector2(0,-2)*k,3.5*k,col)
			draw_line(c+Vector2(0,1)*k,c+Vector2(0,15)*k,col,3*k,true)
			draw_line(c+Vector2(-5,11)*k,c+Vector2(0,16)*k,col,3*k,true)
			draw_line(c+Vector2(0,16)*k,c+Vector2(5,11)*k,col,3*k,true)
		"sprint":
			draw_circle(c+Vector2(6,-12)*k,4*k,col)
			var pts := PackedVector2Array([c+Vector2(-14,-4)*k,c+Vector2(-5,-10)*k,c+Vector2(5,-4)*k,c+Vector2(14,-2)*k])
			draw_polyline(pts,col,3*k,true)
			draw_line(c+Vector2(1,-6)*k,c+Vector2(-5,5)*k,col,3*k,true)
			draw_polyline(PackedVector2Array([c+Vector2(-13,13)*k,c+Vector2(-5,5)*k,c+Vector2(5,8)*k,c+Vector2(12,15)*k]),col,3*k,true)
		"pause":
			for x in [-5.0,5.0]:
				draw_line(c+Vector2(x,-9)*k,c+Vector2(x,9)*k,col,4*k,true)
		"bag":
			draw_rect(Rect2(c+Vector2(-11,-8)*k,Vector2(22,22)*k),col,false,2.5*k)
			draw_arc(c+Vector2(0,-8)*k,5*k,PI,TAU,12,col,2.5*k,true)
			draw_line(c+Vector2(-11,2)*k,c+Vector2(11,2)*k,col,2*k,true)
		"journal":
			draw_rect(Rect2(c+Vector2(-12,-13)*k,Vector2(24,26)*k),col,false,2.5*k)
			draw_line(c+Vector2(-3,-12)*k,c+Vector2(-3,12)*k,col,2*k,true)
			for y in [-6.0,0.0,6.0]:
				draw_line(c+Vector2(1,y)*k,c+Vector2(8,y)*k,col,2*k,true)
