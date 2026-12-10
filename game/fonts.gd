extends RefCounted

# The faces of the interface: Kurale for headings, signs and buttons, Literata for body text.
# Picked by the user on 2026-12-10 over Caveat + Lora and four other storybook pairs.
static var display:Font
static var sign:Font
static var text:Font
# headings and body are set at the same nominal size; these scales even out their x-heights
static var scale:=1.0
static var text_scale:=0.97
# button captions are a touch larger so the main actions read from arm's length
static var button_scale:=1.12

static func _static_init() -> void:
	display=load("res://art/type/Kurale-Regular.ttf")
	sign=display
	var literata:=FontVariation.new()
	literata.base_font=load("res://art/type/Literata.ttf")
	literata.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):400}
	text=literata
