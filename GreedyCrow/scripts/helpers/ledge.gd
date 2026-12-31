extends AnimatableBody2D

const Layout = preload("res://scripts/helpers/map_layout.gd")
const NORMAL = preload("res://assets/images/tiles/stage1_tiles.png")
const BURNT = preload("res://assets/images/tiles/burnt_tiles.png")
const MARKS := {"move":"<>", "bounce":"^^", "switch":"E", "drop":"v", "crack":"!", "fade":"..."}

var route: String
var guarded: bool
var endless: bool
var level: int
var kind: String
var home: Vector2
var span: float
var age := 0.0
var timer := -1.0
var live := true
var collider := CollisionShape2D.new()

func build(n: int, data: Array, infinite: bool, clock: float) -> void:
	level = n
	age = clock
	endless = infinite
	route = data[3]
	guarded = data[4]
	span = data[1]
	kind = data[2]
	home = Vector2(data[0], -n * Layout.STEP)
	position = home
	collision_layer = 1
	collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(span, 8)
	collider.shape = shape
	collider.position.y = 4
	collider.one_way_collision = true
	collider.one_way_collision_margin = 6
	add_child(collider)
	if kind == "switch":
		enable(false)

func enable(value: bool) -> void:
	if live == value:
		return
	live = value
	collider.set_deferred("disabled", not live)
	modulate.a = 1.0 if live else 0.22
	
func land(body: CharacterBody2D) -> void:
	body.velocity.y = -1005 if kind == "bounce" else -900
	if kind in ["drop", "crack"] and timer < 0:
		timer = 0.6 if kind == "drop" else 1.25

func _physics_process(dt: float) -> void:
	age += dt
	if kind == "move":
		position.x = home.x + 24 * sin(age * 2 + level)
	if kind == "fade":
		enable(sin(age * 2 + level) > -0.4)
	if timer < 0:
		return
	timer = maxf(0, timer - dt)
	if not live:
		if timer == 0:
			position = home
			timer = -1
			enable(true)
		return
	if timer > 0:
		if kind == "drop":
			position.y += 180 * dt
		modulate.a = 0.7 + 0.3 * sin(age * 24)
	elif live:
		enable(false)
		timer = 2.0

func _draw() -> void:
	var tile := BURNT if Layout.zone(level, endless) in [1, 3] else NORMAL
	var parts := ceili(span / 150.0)
	for i in parts:
		var rect := Rect2(-span/2 + i*span/parts, 0, span/parts, 54)
		draw_texture_rect_region(tile, rect, Rect2(0, 16, 48, 32))
	var tint: Color = [Color("88ffc5"), Color("ff9061"), Color("d4a4ff"), Color("ff677e")][Layout.zone(level, endless)]
	if route in ["turn", "outer"]:
		tint = Color("7ff6bc")
	if guarded:
		tint = Color("ff6870")
	draw_rect(Rect2(-span/2, 0, span, 4), tint)
	if route == "turn":
		var side := 1 if home.x < 480 else -1
		for i in 3:
			var tip := Vector2(side * (span/2 + 18 + 16*i), -26 -13*i)
			draw_line(tip, tip + Vector2(-10*side, 0), Color("ffe894"), 3)
			draw_line(tip, tip + Vector2(0, 10), Color("ffe894"), 3)
	if route == "rim":
		draw_string(ThemeDB.fallback_font, Vector2(-24, 19), "<<" if home.x < 480 else ">>", HORIZONTAL_ALIGNMENT_CENTER, 48, 16)
	if MARKS.has(kind):
		draw_string(ThemeDB.fallback_font, Vector2(-20, 14), MARKS[kind], HORIZONTAL_ALIGNMENT_CENTER, 40, 13, Color.WHITE)
		
