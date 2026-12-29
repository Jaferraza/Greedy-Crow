extends Control
const Layout = preload("res://scripts/helpers/map_layout.gd")
const FONT = preload("res://assets/fonts/PixelifySans-Bold.ttf")
const SKY = preload("res://assets/images/background/Screen.png")
const ROCK = preload("res://assets/images/background/mountains.png")
const VOL = preload("res://assets/images/background/Volcano.png")
const CLOUD = preload("res://assets/images/background/Clouds.png")
const TITLES := ["Forgotten Caverns", "Burning Depths", "Corrupted Heights", "The Escape"]
var endless := false
var clock := 0.0
var hud := false
var level := 0
var camera_y := 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _draw() -> void:
	var z := Layout.zone(level, endless)
	# Use a virtual width of 600 on any window.
	var scale_factor := size.x / 600.0
	if scale_factor <= 0:
		return
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * scale_factor)
	var h := size.y / scale_factor
	var screen := Rect2(0, 0, 600, h)
	if not hud:
		draw_texture_rect(SKY, screen, false)
		var tint: Color = [Color("244e60a8"), Color("742e4650"), Color("493e91a0"), Color("7d283d78")][z]
		draw_rect(screen, tint)
		var drift := 8 * sin(-camera_y / 1500)
		draw_texture_rect(CLOUD, Rect2(-42 + 15*sin(clock*0.08), -32 + drift, 663, h), false, Color(1,1,1,0.53))
		draw_texture_rect(ROCK, Rect2(190, h*0.2 + drift, -625, h*0.94), false, Color(1,1,1,0.36))
		draw_texture_rect(ROCK, Rect2(-143, h*0.21 + drift*2, 700, h*1.05), false, Color(1,1,1,0.69))
		if z in [1,3]:
			draw_texture_rect(VOL, Rect2(-26, h*0.17 + drift, 640, h*0.96), false)
		else:
			draw_texture_rect(ROCK, Rect2(220, h*0.24 + drift*2, -706, h*1.06), false)
		var veil: Color = [Color("12394e66"), Color("48163266"), Color("34205277"), Color("65173077")][z]
		draw_rect(screen, veil)
		return
	var goal := "Summit reached"
	for target in [50, 100, 150, 200, 210]:
		if level < target:
			var title := "Next boss" if target <= 150 else ("Escape" if target == 200 else "Summit")
			goal = "%s in %d" % [title, target - level]
			break
	if endless and level >= 150:
		goal = "Endless  /  Tier %d" % (1 + Layout.tier(level, true))
	draw_rect(Rect2(0, 0, 600, 46), Color("130f25ef"))
	draw_string(FONT, Vector2(190, 19), "FLOOR %03d" % level, HORIZONTAL_ALIGNMENT_CENTER, 220, 18, Color("ffdc76"))
	draw_string(FONT, Vector2(190, 41), goal, HORIZONTAL_ALIGNMENT_CENTER, 220, 12)
	draw_string(FONT, Vector2(406, 26), TITLES[z], HORIZONTAL_ALIGNMENT_RIGHT, 182, 14)
	var progress := (level % 50) / 50.0
	if not endless and level >= 200:
		progress = (level - 200) / 10.0
	draw_rect(Rect2(225, 24, 150, 3), Color("49324d"))
	draw_rect(Rect2(225, 24, 150 * progress, 3), Color("8bf7c5"))
	if clock == 0:
		draw_string(FONT, Vector2(0, h-46), "Space to start   /   A and D to steer", HORIZONTAL_ALIGNMENT_CENTER, 600, 15)
