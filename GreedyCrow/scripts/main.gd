# ---------------------------------
# This creates a SINGLE RUN
# Each new instantiation creates a
# player and starts the game
#
# Create this scene via `main.tscn`
# ---------------------------------

class_name Game
extends Node2D

const MAP_CHUNK_SCENE: PackedScene = preload("res://scenes/map_chunk.tscn")
const LAVA_SCENE: PackedScene = preload("res://scenes/rising_lava.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/characters/crow.tscn")
const GAME_OVER_SCENE: PackedScene = preload("res://scenes/ui/game_over.tscn")
const Layout = preload("res://scripts/helpers/map_layout.gd")
const Ledge = preload("res://scripts/helpers/ledge.gd")
const View = preload("res://scenes/ui/map_view.gd")
const LAVA = preload("res://assets/images/tiles/lava.png")
@export var use_climb_map:= true
@export var chunk_width: int = 200 # X Map Size
@export var chunk_height: int = 300 # Y Map Size
@export var map_seed := 42
@export var endless := false
@export var rising := true
@onready var left_barrier: CollisionShape2D = $Barriers/Left
@onready var right_barrier: CollisionShape2D = $Barriers/Right
@onready var player_spawn: CollisionShape2D = $Spawn/Player
@onready var chunk_spawn: CollisionShape2D = $Spawn/Chunk
@onready var ground: TileMapLayer = $Ground
@export_range(0,210) var start_floor := 0
@export_enum("Easy", "Normal", "Hard") var difficulty := 1
var highest_y_pixel: float = -20.0
var crow: CharacterBody2D
var cam: Camera2D
var back: View
var strip: View
var rows := {}
var best := 0
var surface := 0.0
var clock := 0.0
var peak := 0.0
var started := false
var finished := false
func _ready() -> void:
	if not use_climb_map:
		_start_original()
		return
	for old in [$Ground, $Barriers, $Spawn, $DebugCamera, $BackgroundLayer, $HUD]:
		old.process_mode = Node.PROCESS_MODE_DISABLED
		old.queue_free()
	_start_climb()

func _start_original() -> void:
	spawn_next_chunk()
	start_lava()
	spawn_player()
func spawn_next_chunk() -> TileMapLayer:
	# Ground
	generate_ground()
	
	# Map
	var new_chunk: MapChunk = MAP_CHUNK_SCENE.instantiate()
	new_chunk.global_position = chunk_spawn.global_position
	add_child(new_chunk)
	
	var layer: TileMapLayer = new_chunk.generate(chunk_width, chunk_height)
	new_chunk.spawn_objects()
	
	var tile_pixel_height: int = layer.tile_set.tile_size.y
	var chunk_pixel_height: float = chunk_height * tile_pixel_height
	
	highest_y_pixel -= chunk_pixel_height
	layer.position = Vector2(0, highest_y_pixel)

	return layer

func generate_ground() -> void:
	ground.clear()

	var ground_width := chunk_width
	var ground_height := 2

	for x in range(ground_width):
		for y in range(ground_height):
			var atlas_x := 1

			if x == 0:
				atlas_x = 0
			elif x == ground_width - 1:
				atlas_x = 2

			var atlas_y := 1 if y == 0 else 2

			ground.set_cell(
				Vector2i(x, y),
				0,
				Vector2i(atlas_x, atlas_y)
			)
	
	position_barriers()

func position_barriers() -> void:
	var tile_size := ground.tile_set.tile_size
	var map_width := chunk_width * tile_size.x

	var left_shape := WorldBoundaryShape2D.new()
	left_shape.normal = Vector2.UP
	left_shape.distance = 0
	left_barrier.shape = left_shape

	var right_shape := WorldBoundaryShape2D.new()
	right_shape.normal = Vector2.UP
	right_shape.distance = 0
	right_barrier.shape = right_shape

	left_barrier.rotation_degrees = 90
	right_barrier.rotation_degrees = 270

	left_barrier.position = Vector2(0, 0)
	right_barrier.position = Vector2(map_width, 0)
	
	left_barrier.disabled = false
	right_barrier.disabled = false

func start_lava() -> void:
	var tile_size := ground.tile_set.tile_size
	var map_width := chunk_width * tile_size.x
	var lava_height := 1000.0

	var lava_scene := LAVA_SCENE.instantiate()
	lava_scene.global_position = Vector2(chunk_spawn.global_position.x, chunk_spawn.global_position.y + 500)
	add_child(lava_scene)
	lava_scene.set_lava_size(map_width, lava_height)


func spawn_player() -> void:
	var player_scene := PLAYER_SCENE.instantiate()
	player_scene.global_position = player_spawn.global_position
	player_scene.game_won.connect(_game_won)
	add_child(player_scene)
	var camera := Camera2D.new()
	camera.zoom = Vector2(0.65, 0.65)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	player_scene.add_child(camera)
	camera.make_current()
	camera.reset_smoothing()

func _game_won(win: bool) -> void:
	var go_scene := GAME_OVER_SCENE.instantiate()
	
	go_scene.show_window(win)
	
	$pauseLayer/overlay.add_child(go_scene)
	
	center_node(go_scene)

func center_node(node: Control) -> void:
	node.set_anchors_preset(Control.PRESET_CENTER)
	node.position = (get_viewport_rect().size - node.size) / 2.0

func stream() -> void:
	var lo := best
	var hi := best + 8 if endless else mini(Layout.LAST, best + 8)
	for n in rows.keys():
		if n < lo:
			for old in rows[n]:
				old.queue_free()
			rows.erase(n)
	for n in range(lo, hi + 1):
		if rows.has(n):
			continue
		rows[n] = []
		for entry in Layout.row(n, map_seed, difficulty, endless):
			var pad := Ledge.new()
			pad.build(n, entry, endless, clock)
			add_child(pad)
			pad.set_physics_process(started)
			rows[n].append(pad)

func follow(dt: float) -> void:
	var size_px := get_viewport_rect().size
	cam.zoom = Vector2.ONE * size_px.x / 1080.0
	var height := size_px.y / cam.zoom.y
	var feet := crow.position.y + 23.8
	var target := minf(-best * Layout.STEP, feet + 213)
	peak = lerpf(peak, minf(peak, target), minf(1, dt * 10))
	cam.position = Vector2(480, maxf(peak, feet - height * 0.12) - height * 0.226)
	for panel in [back, strip]:
		panel.level = best
		panel.endless = endless
		panel.clock = clock
		panel.camera_y = peak
		panel.queue_redraw()
	queue_redraw()

func _draw() -> void:
	if not use_climb_map:
		return
	draw_rect(Rect2(-60, surface, 1080, 1200), Color("df3514"))
	for i in 11:
		draw_texture_rect(LAVA, Rect2(i * 105 - 60, surface, 105, 26), false)

func _start_climb() -> void:
	cam = Camera2D.new()
	back = View.new()
	strip = View.new()
	best = start_floor
	peak = -best * Layout.STEP
	surface = peak + (185 if best == 200 and not endless else 160)
	stream()
	crow = PLAYER_SCENE.instantiate()
	crow.position = rows[best][0].home - Vector2(0, 24)
	crow.scale = Vector2.ONE * 1.4
	crow.z_index = 2
	add_child(crow)
	crow.set_physics_process(false)
	crow.get_node("Pivot/AnimatedSprite2D").play("Idle")
	crow.velocity.y = -900
	add_child(cam)
	cam.make_current()
	strip.hud = true
	for panel in [back, strip]:
		var canvas := CanvasLayer.new()
		canvas.layer = 5 if panel == strip else -5
		add_child(canvas)
		canvas.add_child(panel)
	follow(1.0)
	process_physics_priority = 10

func _physics_process(dt: float) -> void:
	if not use_climb_map:
		return
	if Input.is_key_pressed(KEY_R):
		return
	if finished:
		return
	var move := Input.get_axis("player_left", "player_right")
	if not started:
		if move == 0 and not Input.is_action_just_pressed("player_jump"):
			return
		started = true
		for group in rows.values():
			for pad in group:
				pad.set_physics_process(true)
		crow.get_node("Pivot/AnimatedSprite2D").play("Jump")
	clock += dt
	crow.velocity.x = move * 415
	crow.velocity.y += 1680 * dt
	if move != 0:
		crow.get_node("Pivot").scale.x = signf(move)
	if Input.is_action_just_pressed("player_shoot"):
		crow.call("shoot")
	crow.move_and_slide()
	crow.position.x = wrapf(crow.position.x, -60.0, 1020.0)
	if crow.is_on_floor():
		for i in crow.get_slide_collision_count():
			var hit := crow.get_slide_collision(i)
			var pad := hit.get_collider() as Ledge
			if pad and hit.get_normal().y < -0.7:
				pad.land(crow)
				if pad.level > best:
					best = pad.level
					if best == 200 and not endless and rising:
						surface = -best * Layout.STEP + 185
					stream()
				break
	for shot in get_children():
		if not str(shot.name).begins_with("ThrownCoin") and not shot.has_method("launch"):
			continue
		for group in rows.values():
			for r in group:
				if r.kind == "switch" and absf(shot.position.x - r.position.x) < r.span/2 and absf(shot.position.y - r.position.y) < 12:
					r.enable(true)
	var stage := Layout.tier(best, endless)
	if rising:
		var base := 82.0 if best >= 200 else 30.0
		if endless:
			base = minf(104, 28 + mini(best,200) * 0.32 + stage * 3)
		var rate := 1.0 if clock < 5 else (1.5 if clock < 10 else 1.8)
		var speed := base * rate * (0.78 if difficulty == 0 else 1.0)
		surface = minf(surface - speed * dt, -best * Layout.STEP + maxi(340, 525 - stage * 24))
	var feet := crow.position.y + 23.8
	if feet >= surface:
		get_tree().reload_current_scene()
		return
	if best >= Layout.LAST and not endless:
		finished = true
		peak = -best * Layout.STEP
	follow(dt)
