class_name DialogBox
extends CanvasLayer
## Finestra modale con testo e scelte. Mentre è aperta il gioco è in pausa.
## options: Array di [testo, Callable] oppure [testo, Callable, disabilitato].

signal state_changed

var title_label: Label
var text_label: Label
var input: LineEdit
var scroll: ScrollContainer
var buttons: VBoxContainer


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 0)
	panel.add_theme_stylebox_override("panel", UiKit.box(Color(0.1, 0.1, 0.14)))
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	title_label = UiKit.label("", 22, Color(1, 0.85, 0.4))
	vb.add_child(title_label)
	text_label = UiKit.label("", 16)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(600, 0)
	vb.add_child(text_label)
	input = LineEdit.new()
	input.visible = false
	input.text_submitted.connect(func(_t: String): _submit_input())
	vb.add_child(input)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	buttons = VBoxContainer.new()
	buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(buttons)
	visible = false


func open(title: String, text: String, options: Array) -> void:
	title_label.text = title
	text_label.text = text
	input.visible = false
	_fill(options)
	visible = true
	state_changed.emit()


var _input_cb := Callable()


func open_input(title: String, text: String, cb: Callable) -> void:
	_input_cb = cb
	open(title, text, [["Conferma", _submit_input], ["Annulla", Callable()]])
	input.text = ""
	input.visible = true
	input.grab_focus.call_deferred()


func _submit_input() -> void:
	var text := input.text
	if visible:
		_close()
	if _input_cb.is_valid():
		_input_cb.call(text)


func _fill(options: Array) -> void:
	UiKit.clear(buttons)
	var first: Button = null
	for opt in options:
		var b := Button.new()
		b.text = opt[0]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = opt.size() > 2 and opt[2]
		b.pressed.connect(_on_option.bind(opt[1]))
		buttons.add_child(b)
		if first == null and not b.disabled:
			first = b
	scroll.custom_minimum_size = Vector2(600, minf(options.size() * 40.0, 400.0))
	if first:
		first.grab_focus.call_deferred()


func _on_option(cb: Callable) -> void:
	_close()
	if cb.is_valid():
		cb.call()


func _close() -> void:
	visible = false
	input.visible = false
	state_changed.emit()
