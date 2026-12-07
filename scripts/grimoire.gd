class_name Grimoire
extends Control

## Pact menu shown with the phase panel: take one offered pact and switch which owned pacts are active.

@export var game_ui: Control
@export var phases_panel: Control
## While this panel is visible (e.g. the retry screen) the grimoire stays closed.
@export var blocking_panel: Control
@export var card_scene: PackedScene

@onready var offers_page: Control = $OffersPage
@onready var offers_list: VBoxContainer = $OffersPage/Offers
@onready var offers_slide: AnimationPlayer = $OffersSlide
@onready var pacts_page: Control = $PactsPage
@onready var pacts_hint: Label = $PactsPage/Hint
@onready var pacts_list: VBoxContainer = $PactsPage/Scroll/Owned
@onready var pacts_slide: AnimationPlayer = $PactsSlide
@onready var pacts_scroll: ScrollContainer = $PactsPage/Scroll
@onready var scroll_top_fade: TextureRect = $PactsPage/ScrollTopFade
@onready var scroll_bottom_fade: TextureRect = $PactsPage/ScrollBottomFade

var pact_book: PactBook
var _game_flow: GameFlow
var _open: bool = false
var _offers_open: bool = false


func _ready() -> void:
	var scrollbar: VScrollBar = pacts_scroll.get_v_scroll_bar()
	scrollbar.value_changed.connect(_on_scroll_value_changed)
	scrollbar.changed.connect(_update_scroll_cues)
	_bind.call_deferred()


func has_visible_pages() -> bool:
	return offers_page.is_visible_in_tree() or pacts_page.is_visible_in_tree()


func _bind() -> void:
	_game_flow = game_ui.get("game_flow")
	pact_book = _game_flow.pact_book
	pact_book.changed.connect(_refresh, CONNECT_DEFERRED)
	phases_panel.visibility_changed.connect(_on_phases_visibility_changed)
	_game_flow.phase_started.connect(_on_phase_started)
	if blocking_panel:
		blocking_panel.visibility_changed.connect(_on_phases_visibility_changed)
	_refresh()
	_on_phases_visibility_changed()


func _on_phase_started(_index: int, _phase: PhaseConfig) -> void:
	_on_phases_visibility_changed()


func _on_phases_visibility_changed() -> void:
	var want: bool = phases_panel.visible and _game_flow.pacts_available and not (blocking_panel and blocking_panel.visible)
	if _open == want:
		return
	_open = want
	_slide(pacts_slide, pacts_page, _open)
	_update_offers()


func _update_offers() -> void:
	var want: bool = _open and not pact_book.offers.is_empty()
	if want == _offers_open:
		return
	_offers_open = want
	_slide(offers_slide, offers_page, want)


func _slide(player: AnimationPlayer, page: Control, show_page: bool) -> void:
	if show_page:
		page.visible = true
		player.play(&"slide_in")
	else:
		player.play_backwards(&"slide_in")
	player.advance(0)


func _on_offers_slide_finished(_animation: StringName) -> void:
	if not _offers_open:
		offers_page.hide()


func _on_pacts_slide_finished(_animation: StringName) -> void:
	if not _open:
		pacts_page.hide()


func _refresh() -> void:
	if not pact_book.offers.is_empty():
		_fill(offers_list, pact_book.offers, false)
	_fill(pacts_list, pact_book.owned, true)
	if pact_book.owned.is_empty():
		pacts_hint.text = "No pacts sealed yet"
	else:
		pacts_hint.text = "Active %d/%d - tap a pact to switch" % [pact_book.active.size(), pact_book.max_active]
	_update_offers()
	_update_scroll_cues.call_deferred()


func _on_scroll_value_changed(_value: float) -> void:
	_update_scroll_cues()


func _update_scroll_cues() -> void:
	var scrollbar: VScrollBar = pacts_scroll.get_v_scroll_bar()
	var can_scroll_up: bool = scrollbar.value > scrollbar.min_value + 1.0
	var can_scroll_down: bool = scrollbar.value + scrollbar.page < scrollbar.max_value - 1.0
	scroll_top_fade.visible = can_scroll_up
	scroll_bottom_fade.visible = can_scroll_down


func _fill(list: VBoxContainer, pacts: Array[PactConfig], owned: bool) -> void:
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()
	for pact: PactConfig in pacts:
		var card: PactCard = card_scene.instantiate()
		list.add_child(card)
		card.show_pact(pact, owned and pact_book.active.has(pact))
		card.pressed.connect(_on_card_pressed.bind(pact, owned))


func _on_card_pressed(pact: PactConfig, owned: bool) -> void:
	if owned and _open:
		pact_book.toggle_active(pact)
	elif not owned and _offers_open:
		pact_book.acquire(pact)
