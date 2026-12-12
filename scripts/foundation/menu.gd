extends Control

const GAME_SCENE := "res://scenes/foundation/game.tscn"
const SAVE_PATH := "user://rudi_foundation_save.json"

var reset_dialog: ConfirmationDialog

func _ready() -> void:
    _build_ui()

func _build_ui() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var background := ColorRect.new()
    background.color = Color("#203d32")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(420, 0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#f3ecd9")
    style.set_corner_radius_all(22)
    style.content_margin_left = 28
    style.content_margin_right = 28
    style.content_margin_top = 26
    style.content_margin_bottom = 26
    panel.add_theme_stylebox_override("panel", style)
    center.add_child(panel)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 13)
    panel.add_child(layout)

    var mascot := Label.new()
    mascot.text = "🦊"
    mascot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    mascot.add_theme_font_size_override("font_size", 64)
    layout.add_child(mascot)

    var heading := Label.new()
    heading.text = "RUDI RĘDZINIAK"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 30)
    heading.add_theme_color_override("font_color", Color("#68472d"))
    layout.add_child(heading)

    var subtitle := Label.new()
    subtitle.text = "i Lisek z Rędzin"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 18)
    subtitle.add_theme_color_override("font_color", Color("#62754c"))
    layout.add_child(subtitle)
    layout.add_child(HSeparator.new())

    var start := _button("START", Color("#47764a"))
    start.pressed.connect(_start_game)
    layout.add_child(start)

    var reset := _button("RESETUJ I ZACZNIJ OD NOWA", Color("#a66b35"))
    reset.pressed.connect(_ask_reset)
    layout.add_child(reset)

    var exit := _button("EXIT", Color("#80504a"))
    exit.pressed.connect(_exit_game)
    layout.add_child(exit)

    var note := Label.new()
    note.text = "Gra zapisuje postępy lokalnie na tym urządzeniu."
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_font_size_override("font_size", 12)
    note.add_theme_color_override("font_color", Color("#6f6658"))
    layout.add_child(note)

    reset_dialog = ConfirmationDialog.new()
    reset_dialog.title = "Zacząć od nowa?"
    reset_dialog.dialog_text = "UWAGA! Zostaną skasowane zapisane postępy, ekwipunek, odkrycia i zadania Rudiego. Tej operacji nie można cofnąć.\n\nCzy na pewno chcesz zacząć od nowa?"
    reset_dialog.ok_button_text = "Tak, skasuj postępy"
    reset_dialog.cancel_button_text = "Anuluj"
    reset_dialog.confirmed.connect(_reset_and_start)
    add_child(reset_dialog)

func _button(caption: String, tint: Color) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(340, 54)
    button.add_theme_font_size_override("font_size", 18)
    var normal := StyleBoxFlat.new()
    normal.bg_color = tint
    normal.set_corner_radius_all(10)
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = tint.lightened(0.12)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_color_override("font_color", Color.WHITE)
    return button

func _start_game() -> void:
    get_tree().change_scene_to_file(GAME_SCENE)

func _ask_reset() -> void:
    reset_dialog.popup_centered(Vector2i(540, 260))

func _reset_and_start() -> void:
    if FileAccess.file_exists(SAVE_PATH):
        var absolute_path := ProjectSettings.globalize_path(SAVE_PATH)
        var error := DirAccess.remove_absolute(absolute_path)
        if error != OK:
            push_error("Nie udało się usunąć zapisu gry: %s" % error)
            return
    _start_game()

func _exit_game() -> void:
    if OS.has_feature("web"):
        var dialog := AcceptDialog.new()
        dialog.title = "Wyjście z gry"
        dialog.dialog_text = "Możesz teraz zamknąć kartę przeglądarki."
        add_child(dialog)
        dialog.confirmed.connect(dialog.queue_free)
        dialog.popup_centered()
    else:
        get_tree().quit()
