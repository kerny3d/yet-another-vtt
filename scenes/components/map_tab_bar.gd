extends Control
class_name MapTabBar
## MapTabBar manages the Chrome-like tab bar above the master's map view.
##
## Each tab corresponds to one MapData in Session.maps.
## Adding a tab calls Session.add_map(). Clicking a tab calls
## Session.switch_master_map(). The active tab index always reflects
## Session.master_map_index.

## Emitted when the user double-clicks a tab to rename it.
signal rename_requested(index: int, current_name: String)

@onready var _tab_bar: TabBar = $TabBar

func _ready() -> void:
	_tab_bar.tab_changed.connect(_on_tab_changed)
	_tab_bar.gui_input.connect(_on_tab_bar_gui_input)
	Session.map_added.connect(_on_map_added)
	Session.master_map_switched.connect(_on_map_switched)

func _on_tab_changed(index: int) -> void:
	Session.switch_master_map(index)

func _on_tab_bar_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.double_click and mb.button_index == MOUSE_BUTTON_LEFT:
			var idx := _tab_bar.get_tab_idx_at_point(mb.position)
			if idx >= 0:
				rename_requested.emit(idx, _tab_bar.get_tab_title(idx))

func _on_map_added(map: MapData) -> void:
	_tab_bar.add_tab(map.name)

func _on_map_switched(index: int, _map: MapData) -> void:
	if _tab_bar.current_tab != index:
		_tab_bar.current_tab = index

func add_map_from_file(path: String) -> void:
	var map := MapData.new()
	map.image_path = path
	map.name = path.get_file().get_basename()
	Session.add_map(map)

func rename_tab(index: int, new_name: String) -> void:
	if index < 0 or index >= Session.maps.size():
		return
	_tab_bar.set_tab_title(index, new_name)
	Session.maps[index].name = new_name
