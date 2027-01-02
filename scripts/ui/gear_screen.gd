class_name GearScreen
extends CanvasLayer
## Three pages: what the hunter wears and owns, his skills, and the glossary of animals and enemies.
## The game holds still while it is open.

enum Page { GEAR, GLOSSARY, SKILLS }

var _player: Player
var _glossary: Glossary
var _page: Page = Page.GEAR
var _chosen: EnemyData

@onready var _gear_tab: GameButton = $Panel/GearTab
@onready var _glossary_tab: GameButton = $Panel/GlossaryTab
@onready var _skills_tab: GameButton = $Panel/SkillsTab
@onready var _skills_page: SkillsPage = $Panel/Skills
@onready var _gear_page: Control = $Panel/Gear
@onready var _glossary_page: Control = $Panel/Glossary
@onready var _worn: VBoxContainer = $Panel/Gear/Worn
@onready var _bag: VBoxContainer = $Panel/Gear/Scroll/Bag
@onready var _about: Label = $Panel/Gear/About
@onready var _totals: Label = $Panel/Gear/Totals
@onready var _kinds: VBoxContainer = $Panel/Glossary/Scroll/Kinds
@onready var _picture: TextureRect = $Panel/Glossary/Picture
@onready var _name: Label = $Panel/Glossary/Name
@onready var _text: Label = $Panel/Glossary/Text


func _ready() -> void:
	hide()
	_gear_tab.pressed.connect(_show_page.bind(Page.GEAR))
	_glossary_tab.pressed.connect(_show_page.bind(Page.GLOSSARY))
	_skills_tab.pressed.connect(_show_page.bind(Page.SKILLS))


func watch(player: Player, glossary: Glossary) -> void:
	_player = player
	_glossary = glossary
	_skills_page.watch(player.progress)


func open(page: Page) -> void:
	get_tree().paused = true
	show()
	_show_page(page)


func close() -> void:
	if visible:
		hide()
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var wanted := _page
	if event.is_action_pressed("gear"):
		wanted = Page.GEAR
	elif event.is_action_pressed("glossary"):
		wanted = Page.GLOSSARY
	elif event.is_action_pressed("skills") and _player.progress.is_unlocked:
		wanted = Page.SKILLS
	elif not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	# The key of the page that is open closes it. The other key turns the page.
	if wanted == _page:
		close()
	else:
		_show_page(wanted)


func _show_page(page: Page) -> void:
	_page = page
	_gear_page.visible = page == Page.GEAR
	_skills_page.visible = page == Page.SKILLS
	_skills_tab.visible = _player.progress.is_unlocked
	_skills_tab.disabled = page == Page.SKILLS
	_glossary_page.visible = page == Page.GLOSSARY
	_gear_tab.disabled = page == Page.GEAR
	_glossary_tab.disabled = page == Page.GLOSSARY
	if page == Page.GEAR:
		_fill_gear()
	elif page == Page.SKILLS:
		_skills_page.fill()
	else:
		_fill_glossary()


func _fill_gear() -> void:
	_empty(_worn)
	_empty(_bag)
	var belongings := _player.belongings
	if _player.has_avenger:
		var avenger := _add(_worn, "Weapon: The Avenger")
		_explain(avenger, "The Avenger", "The crystal of Reedwick. It takes every shape that your hand needs.",
				"Keys 1 to 6: " + ", ".join(_player.avenger_shapes.map(func(shape: WeaponData) -> String: return shape.display_name.to_lower())))
	for weapon: WeaponData in [] if _player.has_avenger else [_player.melee_weapon, _player.ranged_weapon]:
		var place := "Melee" if weapon == _player.melee_weapon else "Ranged"
		var row := _add(_worn, "%s: %s" % [place, weapon.display_name if _player.armed else "none"])
		row.disabled = not _player.armed
		_explain(row, weapon.display_name, weapon.description, "")
	for slot: ItemData.Slot in ItemData.Slot.values():
		var item: ItemData = belongings.worn.get(slot)
		var row := _add(_worn, "%s: %s" % [ItemData.SLOT_NAMES[slot], item.display_name if item else "none"],
				item.icon if item else null)
		row.disabled = item == null
		if item:
			_explain(row, item.display_name, item.description, item.bonus_text() + "\nClick to take it off.")
			row.pressed.connect(_change.bind(belongings.take_off.bind(slot)))
	for item in belongings.items:
		if belongings.is_worn(item):
			continue
		var row := _add(_bag, item.display_name, item.icon)
		_explain(row, item.display_name, item.description, item.bonus_text() + "\nClick to put it on.")
		row.pressed.connect(_change.bind(belongings.wear.bind(item)))
	_about.text = "Point at something to read about it."
	if _bag.get_child_count() == 0:
		_about.text = "Your bag is empty." if belongings.worn.is_empty() else "You wear everything you own."
	_totals.text = "Health %d    Stamina %d    Coins %d" % [
			_player.health.maximum, _player.stamina.maximum, belongings.coins]
	_focus_first()


## Redraws after the click is over, because the clicked button is replaced.
func _change(action: Callable) -> void:
	action.call()
	_fill_gear.call_deferred()


func _explain(row: Button, title: String, text: String, extra: String) -> void:
	var words := "\n".join([title, text, extra]).strip_edges()
	var tell := func() -> void: _about.text = words
	row.mouse_entered.connect(tell)
	row.focus_entered.connect(tell)


func _fill_glossary() -> void:
	_empty(_kinds)
	for kind in _glossary.kinds:
		var known := kind in _glossary.seen
		var row := _add(_kinds, kind.display_name if known else "???")
		row.disabled = not known
		row.pressed.connect(_show_kind.bind(kind))
		row.focus_entered.connect(_show_kind.bind(kind))
	_show_kind(_chosen if _chosen in _glossary.seen else null)
	_focus_first()


func _show_kind(kind: EnemyData) -> void:
	_chosen = kind
	_picture.texture = kind.portrait if kind else null
	_name.text = kind.display_name if kind else "Nothing seen yet"
	if kind == null:
		_text.text = "Animals and enemies appear here once you have seen them."
		return
	var beaten: int = _glossary.beaten.get(kind, 0)
	if kind.max_health <= 0.0: # Somebody he only heard about.
		_text.text = "%s\n\n%s" % [kind.description, kind.advice]
		return
	_text.text = "%s\n\nHealth %d    Beaten %d\n\n%s" % [kind.description, kind.max_health, beaten,
			kind.advice if beaten > 0 else "Beat one to learn more."]


func _add(list: VBoxContainer, text: String, icon: Texture2D = null) -> GameButton:
	var row := GameButton.make(text, icon)
	list.add_child(row)
	return row


func _empty(list: VBoxContainer) -> void:
	for row in list.get_children():
		list.remove_child(row)
		row.queue_free()


## So that arrow keys and a gamepad work too. Things to put on come first.
func _focus_first() -> void:
	for list: VBoxContainer in ([_bag, _worn] if _page == Page.GEAR else [_kinds]):
		for row: Button in list.get_children():
			if not row.disabled:
				row.grab_focus()
				return
