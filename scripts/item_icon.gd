extends Control
## Original low-detail inventory illustrations, readable at mobile sizes.
var item := ""
var level := 1

func poly(v: Array, color: String) -> void:
	var points := PackedVector2Array()
	for p in v: points.append(Vector2(p[0],p[1]))
	draw_colored_polygon(points,Color(color))

func _draw() -> void:
	var factor := minf(size.x,size.y)/64.0
	draw_set_transform(size*0.5-Vector2(32,32)*factor,0,Vector2.ONE*factor)
	match item:
		"axe":
			draw_line(Vector2(20,53),Vector2(42,17),Color("#aa8056"),8,true)
			draw_line(Vector2(20,53),Vector2(27,42),Color("#574b3c"),9,true)
			poly([[35,13],[49,17],[57,12],[57,30],[44,28],[31,22]],"#a8b9b1" if level==1 else "#d3dad1" if level==2 else "#e0c894")
			poly([[52,14],[57,12],[57,30],[52,29]],"#e9e8d4")
		"wood":
			poly([[11,29],[38,17],[53,25],[53,43],[25,54],[11,46]],"#85613f")
			poly([[11,29],[38,17],[53,25],[26,37]],"#b58a55")
			poly([[11,29],[26,37],[26,54],[11,46]],"#c99c65")
			draw_line(Vector2(29,40),Vector2(52,31),Color("#6a4b36"),2)
			draw_line(Vector2(29,48),Vector2(52,39),Color("#6a4b36"),2)
			draw_arc(Vector2(18,41),5,0,TAU,16,Color("#8a623f"),2,true)
		"metal":
			poly([[8,35],[31,16],[57,25],[34,46]],"#8ca2a5")
			poly([[8,35],[34,46],[34,53],[8,42]],"#496064")
			poly([[34,46],[57,25],[57,32],[34,53]],"#688085")
			var strip := PackedVector2Array([Vector2(15,29),Vector2(45,45)])
			draw_polyline(strip,Color("#c79a75"),7,true)
			draw_line(Vector2(15,28),Vector2(45,44),Color("#b8c3be"),3,true)
		"water":
			poly([[24,7],[40,7],[40,16],[46,23],[46,52],[42,57],[22,57],[18,52],[18,23],[24,16]],"#6f9fab")
			poly([[22,25],[26,25],[26,52],[22,50]],"#c0e2df")
			draw_rect(Rect2(23,5,18,9),Color("#345c6d"))
			draw_rect(Rect2(18,31,28,14),Color("#dbded0"))
			draw_line(Vector2(23,39),Vector2(40,39),Color("#60869e"),2)
		"food":
			draw_rect(Rect2(18,16,28,36),Color("#a76c44"))
			draw_ellipse_approx(Vector2(32,16),Vector2(14,5),Color("#c1c9bf"))
			draw_ellipse_approx(Vector2(32,52),Vector2(14,5),Color("#909f94"))
			draw_rect(Rect2(18,27,28,17),Color("#b95842"))
			draw_rect(Rect2(22,31,20,8),Color("#e7d6a4"))
			draw_arc(Vector2(32,16),6,0,TAU,16,Color("#677773"),2,true)
		_: pass

func draw_ellipse_approx(center: Vector2,radius: Vector2,color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(24):
		var a := TAU*i/24.0
		points.append(center+Vector2(cos(a)*radius.x,sin(a)*radius.y))
	draw_colored_polygon(points,color)
