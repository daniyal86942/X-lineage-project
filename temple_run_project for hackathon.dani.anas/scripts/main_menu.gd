extends Control

@export_file("*.tscn") var game_scene: String
@export var game_title: String = "TEMPLE RUN"
@export var background_picture: Texture2D


func _ready() -> void:
 get_tree().paused = false
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

 var background := ColorRect.new()
 background.color = Color(0.08, 0.12, 0.08)
 background.set_anchors_preset(Control.PRESET_FULL_RECT)
 add_child(background)

 if background_picture != null:
  var picture := TextureRect.new()
  picture.texture = background_picture
  picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
  picture.set_anchors_preset(Control.PRESET_FULL_RECT)
  add_child(picture)

 var center := CenterContainer.new()
 center.set_anchors_preset(Control.PRESET_FULL_RECT)
 add_child(center)

 var box := VBoxContainer.new()
 box.custom_minimum_size = Vector2(320, 0)
 box.add_theme_constant_override("separation", 20)
 center.add_child(box)

 var title := Label.new()
 title.text = game_title
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 title.add_theme_font_size_override("font_size", 56)
 title.add_theme_color_override("font_color", Color.GOLD)
 box.add_child(title)

 var best := Label.new()
 best.text = "High Score: %d" % DeathBoard.get_high_score()
 best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 best.add_theme_font_size_override("font_size", 28)
 box.add_child(best)

 var play := Button.new()
 play.text = "Play"
 play.add_theme_font_size_override("font_size", 28)
 play.pressed.connect(_on_play_pressed)
 box.add_child(play)

 var quit := Button.new()
 quit.text = "Quit"
 quit.add_theme_font_size_override("font_size", 28)
 quit.pressed.connect(func(): get_tree().quit())
 box.add_child(quit)

 var panel := PanelContainer.new()
 box.add_child(panel)

 var controls := Label.new()
 controls.text = """HOW TO PLAY
SPACE - Jump over obstacles
ALT - Crouch under obstacles
LEFT / RIGHT - Move across the path
LEFT / RIGHT at a corner - Turn
You get only one turn per corner, so choose well!
A music will play, change on 1000 m distance and again on 2000 and will stay there
Speed wil increase every 400 meters, cannot go above then 9
Collect coins and run as far as you can."""
 controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 controls.add_theme_font_size_override("font_size", 18)
 panel.add_child(controls)

 play.grab_focus()

 # Menu music. It stops by itself when the game scene opens.
 if ResourceLoader.exists("res://menu_music.mp3"):
  var music := AudioStreamPlayer.new()
  music.stream = load("res://menu_music.mp3")
  music.finished.connect(music.play)
  music.autoplay = true
  add_child(music)


func _on_play_pressed() -> void:
 if game_scene.is_empty():
  push_error("Choose the Game Scene in the Inspector.")
  return
 get_tree().change_scene_to_file(game_scene)
