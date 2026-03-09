extends Node2D

## 🔧 MECHANIC — Whack-a-Bolt Gate Lock (Level 2)
## Bolts pop up from a grid. Use the right tool for each type!
## Wrench for loose bolts, Hammer for bent brackets, drag Chain to lock points.
## Inspired by Whac-A-Mole meets Among Us tasks.
## Signals: task_complete(score), task_failed()

signal task_complete(score: int)
signal task_failed()

const TIMER_MAX     := 45.0
const SCORE_MULT    := 5
const FIXES_NEEDED  := 15
const GRID_COLS     := 4
const GRID_ROWS     := 3
const TOTAL_HOLES   := GRID_COLS * GRID_ROWS

const BG_COL    := Color(0.05, 0.04, 0.02, 0.97)
const PANEL_COL := Color(0.08, 0.06, 0.03, 0.95)
const ACCENT    := Color(0.85, 0.45, 0.15, 1.0)

# Bolt types
enum BoltType { NONE, LOOSE, BENT, CHAIN_LOCK }

var time_left    : float = TIMER_MAX
var anim_time    : float = 0.0
var game_over    : bool  = false
var game_won     : bool  = false
var fixes_done   : int   = 0

# Tool selection: 0=wrench, 1=hammer, 2=chain(drag)
var selected_tool : int = 0

# Grid holes
var hole_rects   : Array = []   # Rect2 per hole
var hole_states  : Array = []   # BoltType per hole
var hole_timers  : Array = []   # how long the bolt stays up
var hole_flash   : Array = []   # flash alpha per hole (correct/wrong feedback)
var hole_flash_col : Array = [] # flash color per hole

# Spawn timing
var spawn_timer  : float = 0.0
var spawn_rate   : float = 1.2   # seconds between spawns (gets faster)

# Chain drag
var dragging_chain : bool = false
var chain_pos      : Vector2 = Vector2.ZERO

# Tool button rects
var wrench_btn : Rect2 = Rect2()
var hammer_btn : Rect2 = Rect2()
var chain_btn  : Rect2 = Rect2()

# Spark particles
var sparks : Array = []

# Tension meter
var tension : float = 0.0

func _ready() -> void:
	_build_grid()
	spawn_timer = 0.8
	visible = true

func _build_grid() -> void:
	var vp = get_viewport_rect().size
	var cell_w = 100.0
	var cell_h = 80.0
	var gap = 14.0
	var grid_w = GRID_COLS * (cell_w + gap) - gap
	var grid_h = GRID_ROWS * (cell_h + gap) - gap
	var ox = vp.x * 0.30 - grid_w * 0.5
	var oy = vp.y * 0.48 - grid_h * 0.5

	hole_rects.clear()
	hole_states.clear()
	hole_timers.clear()
	hole_flash.clear()
	hole_flash_col.clear()

	for row in range(GRID_ROWS):
		for col in range(GRID_COLS):
			var x = ox + col * (cell_w + gap)
			var y = oy + row * (cell_h + gap)
			hole_rects.append(Rect2(Vector2(x, y), Vector2(cell_w, cell_h)))
			hole_states.append(BoltType.NONE)
			hole_timers.append(0.0)
			hole_flash.append(0.0)
			hole_flash_col.append(Color.WHITE)

	# Tool buttons (right side)
	var btn_w = 120.0; var btn_h = 52.0
	var btn_x = vp.x * 0.68
	wrench_btn = Rect2(Vector2(btn_x, vp.y * 0.35), Vector2(btn_w, btn_h))
	hammer_btn = Rect2(Vector2(btn_x, vp.y * 0.48), Vector2(btn_w, btn_h))
	chain_btn  = Rect2(Vector2(btn_x, vp.y * 0.61), Vector2(btn_w, btn_h))

func _input(event: InputEvent) -> void:
	if game_over: return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			# Check tool buttons first
			if wrench_btn.has_point(event.position):
				selected_tool = 0
				dragging_chain = false
			elif hammer_btn.has_point(event.position):
				selected_tool = 1
				dragging_chain = false
			elif chain_btn.has_point(event.position):
				selected_tool = 2
				dragging_chain = true
				chain_pos = event.position
			else:
				# Clicked elsewhere
				if selected_tool == 2:
					dragging_chain = true
					chain_pos = event.position
				
				# Still try to fix (handles clicks)
				_try_fix_hole(event.position)
		else:
			# Mouse release — if dragging chain, check drop
			if dragging_chain:
				_try_chain_drop(event.position)
				dragging_chain = false

	if event is InputEventMouseMotion and dragging_chain:
		chain_pos = event.position

func _try_fix_hole(pos: Vector2) -> void:
	for i in range(TOTAL_HOLES):
		if hole_rects[i].has_point(pos) and hole_states[i] != BoltType.NONE:
			var bt = hole_states[i]
			if bt == BoltType.LOOSE and selected_tool == 0:
				_fix_bolt(i)
			elif bt == BoltType.BENT and selected_tool == 1:
				_fix_bolt(i)
			elif bt == BoltType.CHAIN_LOCK and selected_tool == 2:
				_fix_bolt(i)
			else:
				_wrong_tool(i)
			return

func _try_chain_drop(pos: Vector2) -> void:
	for i in range(TOTAL_HOLES):
		if hole_rects[i].has_point(pos) and hole_states[i] == BoltType.CHAIN_LOCK:
			_fix_bolt(i)
			return
	# Dropped on nothing — just reset
	pass

func _fix_bolt(idx: int) -> void:
	hole_states[idx] = BoltType.NONE
	hole_timers[idx] = 0.0
	hole_flash[idx] = 1.0
	hole_flash_col[idx] = Color(0.3, 1.0, 0.4)
	fixes_done += 1
	tension = float(fixes_done) / FIXES_NEEDED
	_emit_sparks(hole_rects[idx].get_center(), Color(0.3, 1.0, 0.4), 6)
	if fixes_done >= FIXES_NEEDED:
		_win()

func _wrong_tool(idx: int) -> void:
	hole_flash[idx] = 1.0
	hole_flash_col[idx] = Color(1.0, 0.3, 0.2)
	_emit_sparks(hole_rects[idx].get_center(), Color(1.0, 0.4, 0.2), 4)

func _win() -> void:
	game_won  = true
	game_over = true
	tension = 1.0
	var score = int(time_left) * SCORE_MULT
	get_tree().create_timer(1.5).timeout.connect(func(): task_complete.emit(score))

func _emit_sparks(origin: Vector2, col: Color, count: int) -> void:
	for _i in range(count):
		var angle = randf() * TAU
		sparks.append({
			"pos": origin,
			"dir": Vector2(cos(angle), sin(angle)) * randf_range(40, 120),
			"life": randf_range(0.2, 0.5),
			"color": col
		})

func _process(delta: float) -> void:
	anim_time += delta

	if not game_over:
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			game_over = true
			task_failed.emit()

	# Bolt spawn
	if not game_over:
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			_spawn_bolt()
			spawn_rate = max(0.5, spawn_rate - 0.02)   # gets faster
			spawn_timer = spawn_rate

	# Bolt timers (they disappear if not fixed in time)
	for i in range(TOTAL_HOLES):
		if hole_states[i] != BoltType.NONE:
			hole_timers[i] -= delta
			if hole_timers[i] <= 0.0:
				hole_states[i] = BoltType.NONE   # missed it

	# Flash decay
	for i in range(TOTAL_HOLES):
		hole_flash[i] = max(0.0, hole_flash[i] - delta * 2.5)

	# Sparks
	var alive: Array = []
	for s in sparks:
		s["pos"] += s["dir"] * delta
		s["life"] -= delta
		if s["life"] > 0.0: alive.append(s)
	sparks = alive

	queue_redraw()

func _spawn_bolt() -> void:
	# Find empty holes
	var empty: Array = []
	for i in range(TOTAL_HOLES):
		if hole_states[i] == BoltType.NONE:
			empty.append(i)
	if empty.is_empty(): return

	var idx = empty[randi() % empty.size()]
	var btype = randi() % 3
	match btype:
		0: hole_states[idx] = BoltType.LOOSE
		1: hole_states[idx] = BoltType.BENT
		2: hole_states[idx] = BoltType.CHAIN_LOCK

	# Duration the bolt stays — gets shorter over time
	hole_timers[idx] = max(1.8, 3.5 - fixes_done * 0.1)

func _draw() -> void:
	var vp   = get_viewport_rect().size
	var font = ThemeDB.fallback_font

	# Background
	draw_rect(Rect2(Vector2.ZERO, vp), BG_COL)

	# Metal grid texture
	var gi = 0
	while gi < int(max(vp.x, vp.y)):
		draw_line(Vector2(gi, 0), Vector2(gi, vp.y), Color(0.10, 0.08, 0.05, 0.18), 1.0)
		draw_line(Vector2(0, gi), Vector2(vp.x, gi), Color(0.10, 0.08, 0.05, 0.18), 1.0)
		gi += 28

	# Panel
	var pw = vp.x * 0.94; var ph = vp.y * 0.94
	var px = (vp.x - pw) * 0.5; var py = (vp.y - ph) * 0.5
	draw_rect(Rect2(Vector2(px, py), Vector2(pw, ph)), PANEL_COL)
	draw_rect(Rect2(Vector2(px, py), Vector2(pw, ph)), Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.5), false, 2.5)

	# Title
	var ta = clamp(anim_time / 0.5, 0.0, 1.0)
	draw_string(font, Vector2(px + 22, py + 38),
		"🔧  MECHANIC — Whack-a-Bolt",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(ACCENT.r, ACCENT.g, ACCENT.b, ta))
	draw_string(font, Vector2(px + 22, py + 56),
		"Select tool → click the matching bolt!  •  Chains: drag to lock point",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.65, 0.55, 0.35, ta))

	# Timer bar
	var bw = pw - 44.0
	draw_rect(Rect2(Vector2(px + 22, py + 70), Vector2(bw, 6)), Color(0.12, 0.09, 0.04))
	var frac = time_left / TIMER_MAX
	var tcol = Color(0.3, 1.0, 0.4) if frac > 0.4 else (Color(1.0, 0.8, 0.1) if frac > 0.2 else Color(1.0, 0.3, 0.3))
	draw_rect(Rect2(Vector2(px + 22, py + 70), Vector2(bw * frac, 6)), tcol)
	draw_string(font, Vector2(px + bw - 36, py + 68), "%.1fs" % time_left,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.6, 0.5, 0.35))

	# ─── Grid of holes ───
	for i in range(TOTAL_HOLES):
		_draw_hole(i, font)

	# ─── Tool buttons (right side) ───
	_draw_tool_btn(wrench_btn, "🔧 WRENCH", 0, "Loose bolts", font)
	_draw_tool_btn(hammer_btn, "🔨 HAMMER", 1, "Bent brackets", font)
	_draw_tool_btn(chain_btn,  "⛓ CHAIN",  2, "Lock points (drag)", font)

	# ─── Progress / Tension meter (right side, below buttons) ───
	var mx = vp.x * 0.68; var my = vp.y * 0.77
	draw_string(font, Vector2(mx, my), "GATE TENSION", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.65, 0.55, 0.35))
	var tm_w = 120.0
	draw_rect(Rect2(Vector2(mx, my + 12), Vector2(tm_w, 14)), Color(0.12, 0.09, 0.04))
	var ten_col = Color(0.3, 1.0, 0.4) if tension >= 1.0 else ACCENT
	draw_rect(Rect2(Vector2(mx, my + 12), Vector2(tm_w * tension, 14)), ten_col)
	draw_string(font, Vector2(mx + tm_w + 8, my + 23), "%d / %d" % [fixes_done, FIXES_NEEDED],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ten_col)

	# ─── Dragging chain visual ───
	if dragging_chain:
		draw_circle(chain_pos, 8.0, Color(0.7, 0.6, 0.3, 0.8))
		draw_arc(chain_pos, 12.0, 0, TAU, 32, Color(0.7, 0.6, 0.3, 0.5), 3.0)
		# Chain links leading back to button
		var num_links = 6
		for li in range(num_links):
			var t = float(li) / (num_links - 1)
			var lp = chain_btn.get_center().lerp(chain_pos, t)
			draw_circle(lp, 4.0, Color(0.7, 0.6, 0.3, 0.5))

	# ─── Sparks ───
	for s in sparks:
		var sa = clamp(s["life"] / 0.3, 0.0, 1.0)
		draw_circle(s["pos"], 2.5 * sa, Color(s["color"].r, s["color"].g, s["color"].b, sa))

	# ─── Win/Lose ───
	if game_over:
		if game_won:
			var ga = (sin(anim_time * 4.0) + 1.0) * 0.15 + 0.15
			draw_rect(Rect2(Vector2(px + pw * 0.06, vp.y * 0.40), Vector2(pw * 0.88, 80)),
				Color(0.04, 0.18, 0.04, 0.95))
			draw_rect(Rect2(Vector2(px + pw * 0.06, vp.y * 0.40), Vector2(pw * 0.88, 80)),
				Color(0.3, 1.0, 0.4, ga), false, 4.0)
			draw_string(font, Vector2(px + pw * 0.10, vp.y * 0.46),
				"🔒  GATE SECURED — All Bolts Locked!",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.3, 1.0, 0.4))
		else:
			draw_rect(Rect2(Vector2(px + pw * 0.06, vp.y * 0.40), Vector2(pw * 0.88, 80)),
				Color(0.18, 0.04, 0.04, 0.95))
			draw_string(font, Vector2(px + pw * 0.18, vp.y * 0.46),
				"💀  TIME'S UP — Gate Unsecured!",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.3, 0.3))

func _draw_hole(idx: int, font: Font) -> void:
	var r   = hole_rects[idx]
	var st  = hole_states[idx]
	var fl  = hole_flash[idx]
	var fc  = hole_flash_col[idx]

	# Hole background (metallic dark)
	draw_rect(r, Color(0.06, 0.05, 0.03, 0.9))
	draw_rect(r, Color(0.25, 0.20, 0.12, 0.5), false, 2.0)

	# Flash overlay
	if fl > 0.05:
		draw_rect(r, Color(fc.r, fc.g, fc.b, fl * 0.35))
		draw_rect(r, Color(fc.r, fc.g, fc.b, fl * 0.6), false, 3.0)

	var center = r.get_center()

	if st == BoltType.NONE:
		# Empty hole — subtle dot
		draw_circle(center, 6.0, Color(0.15, 0.12, 0.08, 0.4))
		return

	# Timer bar (how long until bolt disappears)
	var timer_frac = hole_timers[idx] / max(1.8, 3.5 - fixes_done * 0.1)
	var bar_y = r.position.y + r.size.y - 6
	draw_rect(Rect2(Vector2(r.position.x + 2, bar_y), Vector2((r.size.x - 4) * timer_frac, 4)),
		Color(1.0, 0.8, 0.2, 0.7))

	# Pulsing pop-up animation
	var pulse = (sin(anim_time * 5.0 + idx) + 1.0) * 0.1 + 0.9

	match st:
		BoltType.LOOSE:
			# Loose bolt — amber hex with rotation hint
			var bolt_r = 16.0 * pulse
			draw_arc(center, bolt_r, 0, TAU, 6, Color(0.85, 0.65, 0.2, 0.9), 4.0)
			draw_circle(center, 6.0, Color(0.6, 0.5, 0.15))
			draw_string(font, Vector2(center.x - 16, center.y + bolt_r + 14), "🔧",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.7, 0.55, 0.2))

		BoltType.BENT:
			# Bent bracket — red jagged shape
			var br = 15.0 * pulse
			draw_line(center + Vector2(-br, -br * 0.5), center + Vector2(br * 0.3, -br),
				Color(0.9, 0.35, 0.2, 0.9), 4.0)
			draw_line(center + Vector2(br * 0.3, -br), center + Vector2(br, br * 0.5),
				Color(0.9, 0.35, 0.2, 0.9), 4.0)
			draw_string(font, Vector2(center.x - 16, center.y + br + 14), "🔨",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.4, 0.25))

		BoltType.CHAIN_LOCK:
			# Chain lock point — blue ring with cross
			var cr = 14.0 * pulse
			draw_arc(center, cr, 0, TAU, 32, Color(0.3, 0.6, 0.9, 0.9), 3.5)
			draw_line(center + Vector2(-6, 0), center + Vector2(6, 0), Color(0.3, 0.6, 0.9, 0.7), 2.0)
			draw_line(center + Vector2(0, -6), center + Vector2(0, 6), Color(0.3, 0.6, 0.9, 0.7), 2.0)
			draw_string(font, Vector2(center.x - 16, center.y + cr + 14), "⛓",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.4, 0.6, 0.85))

func _draw_tool_btn(rect: Rect2, label: String, tool_idx: int, hint: String, font: Font) -> void:
	var is_sel = (selected_tool == tool_idx)
	var bg_col = Color(0.18, 0.14, 0.06, 0.95) if is_sel else Color(0.10, 0.08, 0.04, 0.85)
	draw_rect(rect, bg_col)

	var border_col = ACCENT if is_sel else Color(0.25, 0.20, 0.10, 0.5)
	draw_rect(rect, border_col, false, 2.5 if is_sel else 1.5)

	# Pulse on selected
	if is_sel:
		var pa = (sin(anim_time * 4.0) + 1.0) * 0.12
		draw_rect(rect, Color(ACCENT.r, ACCENT.g, ACCENT.b, pa), false, 5.0)

	var text_col = Color(1.0, 0.9, 0.6) if is_sel else Color(0.55, 0.45, 0.3)
	draw_string(font, Vector2(rect.position.x + 12, rect.position.y + 28),
		label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, text_col)
	draw_string(font, Vector2(rect.position.x + 12, rect.position.y + 44),
		hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.5, 0.42, 0.3, 0.7))
