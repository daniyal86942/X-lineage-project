class_name DeathBoard

const SAVE_PATH := "user://highscore.cfg"


static func get_high_score() -> int:
 var file := ConfigFile.new()
 if file.load(SAVE_PATH) != OK:
  return 0
 return file.get_value("game", "high_score", 0)


static func save_high_score(score: int) -> void:
 if score <= get_high_score():
  return
 var file := ConfigFile.new()
 file.set_value("game", "high_score", score)
 file.save(SAVE_PATH)


static func open(tree: SceneTree) -> void:
 # Do not open a second board.
 if tree.paused:
  return
 tree.paused = true
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

 var canvas := CanvasLayer.new()
 canvas.layer = 10
 canvas.process_mode = Node.PROCESS_MODE_ALWAYS

 var background := ColorRect.new()
 background.color = Color.BLACK
 background.set_anchors_preset(Control.PRESET_FULL_RECT)
 canvas.add_child(background)

 if ResourceLoader.exists("res://death_bg.png"):
  var picture := TextureRect.new()
  picture.texture = load("res://death_bg.png")
  picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
  picture.set_anchors_preset(Control.PRESET_FULL_RECT)
  canvas.add_child(picture)

 var center := CenterContainer.new()
 center.set_anchors_preset(Control.PRESET_FULL_RECT)
 canvas.add_child(center)

 var panel := PanelContainer.new()
 panel.custom_minimum_size = Vector2(360, 0)
 center.add_child(panel)

 var box := VBoxContainer.new()
 box.add_theme_constant_override("separation", 14)
 panel.add_child(box)

 var title := Label.new()
 title.text = "YOU DIED"
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 title.add_theme_font_size_override("font_size", 48)
 title.add_theme_color_override("font_color", Color.RED)
 box.add_child(title)

 var hud = tree.get_first_node_in_group("game_hud")
 if hud != null:
  hud.visible = false
  save_high_score(hud.score)
  var stats := Label.new()
  stats.text = "Score: %d\nHigh Score: %d\nDistance: %d m\nCoins: %d" % [
   hud.score, get_high_score(), int(hud.distance_travelled), hud.coins
  ]
  stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  stats.add_theme_font_size_override("font_size", 26)
  box.add_child(stats)

 var replay := Button.new()
 replay.text = "Replay"
 replay.pressed.connect(func():
  canvas.queue_free()
  tree.paused = false
  tree.reload_current_scene()
 )
 box.add_child(replay)

 var quit := Button.new()
 quit.text = "Quit"
 quit.pressed.connect(func(): tree.quit())
 box.add_child(quit)

 if ResourceLoader.exists("res://death_sound.mp3"):
  var sound := AudioStreamPlayer.new()
  sound.stream = load("res://death_sound.mp3")
  sound.autoplay = true
  canvas.add_child(sound)

 tree.current_scene.add_child(canvas)
 replay.grab_focus()
