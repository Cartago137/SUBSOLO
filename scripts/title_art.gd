extends Control
## Original illustrated skyline for the 2D-first launcher; no 3D driver until play.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO,size),Color("#202f34"))
	for i in range(20):
		var f := float(i)/20.0
		draw_rect(Rect2(0,h*f,w,h/20.0+1),Color("#263d43").lerp(Color("#a79472"),f*0.76))
	draw_circle(Vector2(w*0.78,h*0.27),h*0.115,Color("#dfbc7f"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,h*.62),Vector2(w*.16,h*.36),Vector2(w*.29,h*.60),Vector2(w*.43,h*.41),Vector2(w*.58,h*.58),Vector2(w*.70,h*.37),Vector2(w*.83,h*.52),Vector2(w,h*.34),Vector2(w,h),Vector2(0,h)]),Color("#53655f"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,h*.76),Vector2(w*.19,h*.58),Vector2(w*.38,h*.78),Vector2(w*.57,h*.54),Vector2(w*.77,h*.70),Vector2(w,h*.56),Vector2(w,h),Vector2(0,h)]),Color("#344b45"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,h*.84),Vector2(w*.25,h*.68),Vector2(w*.42,h*.84),Vector2(w*.64,h*.73),Vector2(w*.86,h*.84),Vector2(w,h*.71),Vector2(w,h),Vector2(0,h)]),Color("#202e2c"))
	# A solitary relay tower and bunker entrance.
	var x := w*.79
	var ground := h*.78
	var top := h*.32
	for sign_value in [-1.0,1.0]:
		draw_line(Vector2(x+sign_value*h*.07,ground),Vector2(x+sign_value*h*.018,top),Color("#172728"),h*.008,true)
	for i in range(6):
		var y := lerpf(top,ground,float(i)/6.0)
		var spread := lerpf(h*.018,h*.07,float(i)/6.0)
		draw_line(Vector2(x-spread,y),Vector2(x+spread,y),Color("#172728"),h*.004,true)
		draw_line(Vector2(x-spread,y),Vector2(x+spread,y+h*.065),Color("#273934"),h*.003,true)
	draw_line(Vector2(x,top-h*.065),Vector2(x,top),Color("#172728"),4,true)
	draw_circle(Vector2(x,top-h*.065),4,Color("#f1bc76"))
	var bx := w*.64
	draw_rect(Rect2(bx,ground-h*.07,w*.15,h*.09),Color("#192725"))
	draw_rect(Rect2(bx+w*.006,ground-h*.082,w*.147,h*.015),Color("#b19c72"))
	draw_rect(Rect2(bx+w*.055,ground-h*.054,w*.045,h*.07),Color("#101a1b"))
	for i in range(20):
		var f := float(i)/20.0
		draw_rect(Rect2(w*f,0,w/20.0+1,h),Color(0.04,0.07,0.08,0.86*(1-f)*(1-f)))
