class_name StartMenu
extends MenuScreen
## The first screen: go on with the saved game, begin a new one, or choose a part of the story.

signal _chosen(quest: QuestData)

const HELP := "Choose with the mouse, or with the arrow keys and Enter"

var _parts: Array[QuestData] = []
var _saved: QuestData


## Use it with await. It returns the part that was chosen, or null to go on with the saved game.
## saved is the part that the saved game is in, or null when there is none.
func choose(parts: Array[QuestData], saved: QuestData) -> QuestData:
	_parts = parts
	_saved = saved
	_show_first_page()
	show()
	var quest: QuestData = await _chosen
	hide()
	return quest


func _show_first_page() -> void:
	_new_page(HELP)
	if _saved:
		_add("Continue: %s" % _saved.title, func() -> void: _chosen.emit(null))
	_add("New game", _begin.bind(_parts[0], _show_first_page))
	_add("Choose a part", _show_chapters)
	_add("Settings", _show_settings.bind(_show_first_page))
	_add("Quit", func() -> void: get_tree().quit())
	_focus_row()


## The title of a part is, for example, "Chapter 1, part 2". The first half is the chapter.
func _show_chapters() -> void:
	_new_page(HELP, _show_first_page)
	var chapters: Array[String] = []
	for part in _parts:
		var chapter := part.title.get_slice(",", 0)
		if chapter not in chapters:
			chapters.append(chapter)
			_add(chapter, _show_parts.bind(chapter))
	_add("Back", _show_first_page)
	_focus_row()


func _show_parts(chapter: String) -> void:
	_new_page(HELP, _show_chapters)
	for part in _parts:
		if part.title.get_slice(",", 0) == chapter:
			_add("%s: %s" % [part.title, part.part_title], _begin.bind(part, _show_parts.bind(chapter)))
	_add("Back", _show_chapters)
	_focus_row()


## There is one saved game, so a new beginning replaces it. That is asked first.
func _begin(part: QuestData, back: Callable) -> void:
	if _saved == null:
		_chosen.emit(part)
		return
	_new_page(HELP, back)
	var warning := Label.new()
	warning.text = "This replaces your saved game (%s)." % _saved.title
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.add_theme_font_size_override("font_size", 10)
	warning.add_theme_constant_override("outline_size", 6)
	warning.add_theme_color_override("font_outline_color", Color("14171c"))
	_list.add_child(warning)
	_add("No, keep my saved game", back)
	_add("Yes, begin with %s" % part.title, func() -> void: _chosen.emit(part))
	_focus_row(1)
