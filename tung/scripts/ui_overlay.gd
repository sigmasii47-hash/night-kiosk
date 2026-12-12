extends CanvasLayer

signal start_game_pressed
signal next_night_pressed
signal restart_pressed

var _root: Control
var _hud_container: Control
var _night_label: Label
var _money_label: Label
var _strikes_label: Label
var _hint_label: Label
var _hint_panel: PanelContainer

var _dialogue_panel: PanelContainer
var _dialogue_item_label: Label
var _dialogue_text_label: Label

var _violation_panel: PanelContainer
var _violation_body_label: Label
var _violation_timer: Timer

var _flash_rect: ColorRect

var _menu_overlay: ColorRect
var _summary_overlay: ColorRect
var _summary_title_label: Label
var _summary_earned_label: Label
var _summary_fines_label: Label
var _summary_bonus_label: Label
var _summary_total_label: Label
var _summary_btn: Button

var _gameover_overlay: ColorRect
var _gameover_money_label: Label

var _victory_overlay: ColorRect
var _victory_money_label: Label
var _victory_rating_label: Label


func _make_panel_style(bg: Color, border: Color, border_w: int = 2, radius: int = 6) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.border_width_left = border_w
	st.border_width_right = border_w
	st.border_width_top = border_w
	st.border_width_bottom = border_w
	st.set_corner_radius_all(radius)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	return st


func _make_button(text: String, accent: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(260, 48)
	btn.add_theme_font_size_override("font_size", 22)
	btn.add_theme_color_override("font_color", Color(0.96, 0.96, 0.98))
	btn.add_theme_stylebox_override("normal", _make_panel_style(accent.darkened(0.45), accent, 2, 6))
	btn.add_theme_stylebox_override("hover", _make_panel_style(accent.darkened(0.25), accent.lightened(0.2), 2, 6))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(accent.darkened(0.6), accent, 2, 6))
	return btn


func _make_label(text: String, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _ready() -> void:
	layer = 10

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Flash overlay
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(0.2, 0.9, 0.3, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash_rect)

	# HUD Container
	_hud_container = Control.new()
	_hud_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_container.visible = false
	_root.add_child(_hud_container)

	# Top HUD bar
	var top_bar: PanelContainer = PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 16
	top_bar.offset_right = -16
	top_bar.offset_top = 12
	top_bar.offset_bottom = 60
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.06, 0.11, 0.80), Color(0.24, 0.30, 0.48, 0.75), 1, 6))
	_hud_container.add_child(top_bar)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(hbox)

	_night_label = _make_label("Ночь 1/3", 22, Color(0.75, 0.88, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	_night_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(_night_label)

	_money_label = _make_label("Баланс: 0 ₽", 24, Color(0.45, 0.95, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
	_money_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(_money_label)

	_strikes_label = _make_label("Замечания: 0/3", 22, Color(0.95, 0.85, 0.65), HORIZONTAL_ALIGNMENT_RIGHT)
	_strikes_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(_strikes_label)

	# Dialogue panel (above window area, compact)
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.5
	_dialogue_panel.anchor_right = 0.5
	_dialogue_panel.anchor_top = 0.0
	_dialogue_panel.anchor_bottom = 0.0
	_dialogue_panel.offset_left = -330
	_dialogue_panel.offset_right = 330
	_dialogue_panel.offset_top = 70
	_dialogue_panel.offset_bottom = 165
	_dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue_panel.visible = false
	_dialogue_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.06, 0.12, 0.86), Color(0.28, 0.72, 0.76, 0.85), 2, 8))
	_hud_container.add_child(_dialogue_panel)

	var d_vbox: VBoxContainer = VBoxContainer.new()
	d_vbox.add_theme_constant_override("separation", 4)
	d_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue_panel.add_child(d_vbox)

	_dialogue_item_label = _make_label("Заказ: энергетик", 20, Color(1.0, 0.84, 0.35), HORIZONTAL_ALIGNMENT_CENTER)
	d_vbox.add_child(_dialogue_item_label)

	_dialogue_text_label = _make_label("", 20, Color(0.94, 0.95, 0.98), HORIZONTAL_ALIGNMENT_CENTER)
	d_vbox.add_child(_dialogue_text_label)

	# Bottom interaction hint
	_hint_panel = PanelContainer.new()
	_hint_panel.anchor_left = 0.5
	_hint_panel.anchor_right = 0.5
	_hint_panel.anchor_top = 1.0
	_hint_panel.anchor_bottom = 1.0
	_hint_panel.offset_left = -220
	_hint_panel.offset_right = 220
	_hint_panel.offset_top = -62
	_hint_panel.offset_bottom = -16
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.visible = false
	_hint_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.05, 0.09, 0.85), Color(0.90, 0.76, 0.32, 0.85), 1, 6))
	_hud_container.add_child(_hint_panel)

	_hint_label = _make_label("", 20, Color(0.98, 0.92, 0.68), HORIZONTAL_ALIGNMENT_CENTER)
	_hint_panel.add_child(_hint_label)

	# Violation receipt panel (4 seconds)
	_violation_panel = PanelContainer.new()
	_violation_panel.anchor_left = 1.0
	_violation_panel.anchor_right = 1.0
	_violation_panel.anchor_top = 0.0
	_violation_panel.anchor_bottom = 0.0
	_violation_panel.offset_left = -430
	_violation_panel.offset_right = -18
	_violation_panel.offset_top = 74
	_violation_panel.offset_bottom = 210
	_violation_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_violation_panel.visible = false
	_violation_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.24, 0.04, 0.05, 0.94), Color(0.95, 0.25, 0.25), 3, 6))
	_hud_container.add_child(_violation_panel)

	var v_vbox: VBoxContainer = VBoxContainer.new()
	v_vbox.add_theme_constant_override("separation", 6)
	v_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_violation_panel.add_child(v_vbox)
	v_vbox.add_child(_make_label("КВИТАНЦИЯ О НАРУШЕНИИ", 22, Color(1.0, 0.45, 0.45), HORIZONTAL_ALIGNMENT_CENTER))
	_violation_body_label = _make_label("", 19, Color(0.98, 0.92, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
	v_vbox.add_child(_violation_body_label)

	_violation_timer = Timer.new()
	_violation_timer.one_shot = true
	_violation_timer.wait_time = 4.0
	_violation_timer.timeout.connect(func() -> void: _violation_panel.visible = false)
	add_child(_violation_timer)

	# Modals
	_build_menu_modal()
	_build_summary_modal()
	_build_gameover_modal()
	_build_victory_modal()


func _create_modal_backdrop(border_color: Color) -> Dictionary:
	var overlay: ColorRect = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.01, 0.01, 0.04, 0.78)
	overlay.visible = false
	_root.add_child(overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.07, 0.13, 0.96), border_color, 3, 10))
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	return {"overlay": overlay, "vbox": vbox}


func _build_menu_modal() -> void:
	var m: Dictionary = _create_modal_backdrop(Color(0.20, 0.85, 0.80))
	_menu_overlay = m["overlay"]
	var vbox: VBoxContainer = m["vbox"]

	vbox.add_child(_make_label("НОЧНОЙ ЛАРЁК 24/7", 36, Color(0.28, 0.95, 0.88), HORIZONTAL_ALIGNMENT_CENTER))
	vbox.add_child(_make_label("Постсоветская ночная смена. Проверяй документы, купюры и приметы покупателей.", 20, Color(0.84, 0.86, 0.92), HORIZONTAL_ALIGNMENT_CENTER))
	vbox.add_child(_make_label("Управление:\n• ЛКМ — осмотр документов, чтение правил и кнопки прилавка\n• ПКМ / Esc / повторный ЛКМ — вернуть документ", 18, Color(0.68, 0.74, 0.85), HORIZONTAL_ALIGNMENT_CENTER))

	var btn_wrap: CenterContainer = CenterContainer.new()
	vbox.add_child(btn_wrap)
	var start_btn: Button = _make_button("Начать смену", Color(0.18, 0.72, 0.45))
	start_btn.pressed.connect(func() -> void: start_game_pressed.emit())
	btn_wrap.add_child(start_btn)


func _build_summary_modal() -> void:
	var m: Dictionary = _create_modal_backdrop(Color(0.32, 0.68, 0.95))
	_summary_overlay = m["overlay"]
	var vbox: VBoxContainer = m["vbox"]

	_summary_title_label = _make_label("ИТОГИ СМЕНЫ", 32, Color(0.45, 0.86, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_summary_title_label)

	_summary_earned_label = _make_label("", 22, Color(0.88, 0.95, 0.88), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_summary_earned_label)
	_summary_fines_label = _make_label("", 22, Color(0.95, 0.65, 0.65), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_summary_fines_label)
	_summary_bonus_label = _make_label("", 22, Color(1.0, 0.88, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_summary_bonus_label)
	_summary_total_label = _make_label("", 26, Color(0.45, 0.96, 0.58), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_summary_total_label)

	var btn_wrap: CenterContainer = CenterContainer.new()
	vbox.add_child(btn_wrap)
	_summary_btn = _make_button("Следующая ночь", Color(0.22, 0.55, 0.85))
	_summary_btn.pressed.connect(func() -> void: next_night_pressed.emit())
	btn_wrap.add_child(_summary_btn)


func _build_gameover_modal() -> void:
	var m: Dictionary = _create_modal_backdrop(Color(0.92, 0.22, 0.22))
	_gameover_overlay = m["overlay"]
	var vbox: VBoxContainer = m["vbox"]

	vbox.add_child(_make_label("УВОЛЬНЕНИЕ", 38, Color(1.0, 0.32, 0.32), HORIZONTAL_ALIGNMENT_CENTER))
	vbox.add_child(_make_label("Вы допустили 3 нарушения за время смен.", 21, Color(0.92, 0.86, 0.86), HORIZONTAL_ALIGNMENT_CENTER))
	_gameover_money_label = _make_label("", 24, Color(0.95, 0.85, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_gameover_money_label)

	var btn_wrap: CenterContainer = CenterContainer.new()
	vbox.add_child(btn_wrap)
	var btn: Button = _make_button("Начать заново", Color(0.75, 0.22, 0.22))
	btn.pressed.connect(func() -> void: restart_pressed.emit())
	btn_wrap.add_child(btn)


func _build_victory_modal() -> void:
	var m: Dictionary = _create_modal_backdrop(Color(0.95, 0.80, 0.26))
	_victory_overlay = m["overlay"]
	var vbox: VBoxContainer = m["vbox"]

	vbox.add_child(_make_label("ПОБЕДА! СМЕНЫ ЗАВЕРШЕНЫ", 34, Color(1.0, 0.88, 0.38), HORIZONTAL_ALIGNMENT_CENTER))
	vbox.add_child(_make_label("Вы успешно отработали все 3 ночи в «Ночном Ларьке 24/7»!", 21, Color(0.90, 0.94, 0.98), HORIZONTAL_ALIGNMENT_CENTER))
	_victory_money_label = _make_label("", 26, Color(0.45, 0.96, 0.58), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_victory_money_label)
	_victory_rating_label = _make_label("", 24, Color(1.0, 0.85, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_victory_rating_label)

	var btn_wrap: CenterContainer = CenterContainer.new()
	vbox.add_child(btn_wrap)
	var btn: Button = _make_button("Начать заново", Color(0.20, 0.70, 0.44))
	btn.pressed.connect(func() -> void: restart_pressed.emit())
	btn_wrap.add_child(btn)


func show_menu() -> void:
	_hud_container.visible = false
	_summary_overlay.visible = false
	_gameover_overlay.visible = false
	_victory_overlay.visible = false
	_menu_overlay.visible = true


func hide_menu() -> void:
	_menu_overlay.visible = false
	_hud_container.visible = true


func update_night(night: int) -> void:
	_night_label.text = "Ночь %d/3" % night


func update_money(amount: int) -> void:
	_money_label.text = "Баланс: %d ₽" % amount


func update_strikes(count: int) -> void:
	_strikes_label.text = "Замечания: %d/3" % count
	if count >= 2:
		_strikes_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	elif count == 1:
		_strikes_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.35))
	else:
		_strikes_label.add_theme_color_override("font_color", Color(0.85, 0.92, 0.85))


func show_dialogue(item: String, line: String) -> void:
	_dialogue_item_label.text = "Покупатель просит: " + item
	_dialogue_text_label.text = "«%s»" % line
	_dialogue_panel.visible = true


func hide_dialogue() -> void:
	_dialogue_panel.visible = false


func show_hint(text: String) -> void:
	if text == "":
		_hint_panel.visible = false
		return
	_hint_label.text = text
	_hint_panel.visible = true


func hide_hint() -> void:
	_hint_panel.visible = false


func show_violation(reason: String) -> void:
	_violation_body_label.text = reason
	_violation_panel.visible = true
	_violation_timer.start(4.0)


func hide_violation() -> void:
	_violation_timer.stop()
	_violation_panel.visible = false


func show_summary(night: int, earned: int, fines: int, bonus: int, total_money: int) -> void:
	_summary_title_label.text = "ИТОГИ СМЕНЫ — НОЧЬ %d" % night
	_summary_earned_label.text = "Заработано за смену: +%d ₽" % earned
	_summary_fines_label.text = "Штрафы: -%d ₽" % fines
	_summary_bonus_label.text = "Премия за ночь без замечаний: +%d ₽" % bonus
	_summary_total_label.text = "Общий баланс: %d ₽" % total_money
	_summary_btn.text = "К результатам" if night >= 3 else "Следующая ночь"
	_summary_overlay.visible = true


func hide_summary() -> void:
	_summary_overlay.visible = false


func show_gameover(total_earned: int) -> void:
	_gameover_money_label.text = "Итоговый баланс: %d ₽" % total_earned
	_gameover_overlay.visible = true


func hide_gameover() -> void:
	_gameover_overlay.visible = false


func show_victory(total_earned: int) -> void:
	_victory_money_label.text = "Итоговый баланс: %d ₽" % total_earned
	var rating: String = "Новичок киоска ★"
	if total_earned >= 2100:
		rating = "Легенда ночной смены ★★★"
	elif total_earned >= 1500:
		rating = "Надёжный продавец ★★"
	_victory_rating_label.text = "Рейтинг: " + rating
	_victory_overlay.visible = true


func hide_victory() -> void:
	_victory_overlay.visible = false


func flash_color(col: Color) -> void:
	_flash_rect.color = Color(col.r, col.g, col.b, 0.28)
	var tw: Tween = create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func flash_green() -> void:
	flash_color(Color(0.20, 0.95, 0.40))


func flash_red() -> void:
	flash_color(Color(0.95, 0.18, 0.20))


func flash_gold() -> void:
	flash_color(Color(0.98, 0.80, 0.22))
