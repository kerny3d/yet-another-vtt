class_name EditHistory
extends RefCounted
## What the master can undo and redo (feature 052).
##
## A step is one gesture: a brush stroke, a token moved, one removed. It holds
## the changes the gesture made, each as a pair of callables, undone last to
## first. Session records the changes; begin() and end() around several of them
## make them one step, and a change recorded outside is a step of its own.
##
## Changes refer to maps and tokens as objects, never by index: indices shift.

signal changed

const LIMIT := 100

## Steps: {kind, name, map, changes: [[undo, redo], ...]}, newest last.
var _done: Array[Dictionary] = []
var _undone: Array[Dictionary] = []
var _open: Dictionary = {}
var _last_id := 0
## True while undoing or redoing: what that changes is not a new step.
var _replaying := false

func clear() -> void:
	_done.clear()
	_undone.clear()
	_open = {}
	changed.emit()

## Start a step made of several changes. One left open - a stroke whose end was
## never heard of - ends here.
func begin(kind: String, name: String, map: MapData) -> void:
	end()
	_last_id += 1
	_open = _step(kind, name, map)
	_open["id"] = _last_id

func end() -> void:
	var step := _open
	_open = {}
	if not step.is_empty() and not step["changes"].is_empty():
		_push(step)

func is_open() -> bool:
	return not _open.is_empty()

## Tells one open step from another; 0 when none is.
func open_id() -> int:
	return _open.get("id", 0)

## `map` is where the change shows, or null when it is on no map in particular.
func record(kind: String, name: String, map: MapData, undo_it: Callable, redo_it: Callable) -> void:
	if _replaying:
		return
	if is_open():
		_open["changes"].append([undo_it, redo_it])
		return
	var step := _step(kind, name, map)
	step["changes"].append([undo_it, redo_it])
	_push(step)

func can_undo() -> bool:
	return not _done.is_empty() or (is_open() and not _open["changes"].is_empty())

func can_redo() -> bool:
	return not _undone.is_empty()

## Undo the last step and return it; empty when there is none.
func undo() -> Dictionary:
	end()
	if _done.is_empty():
		return {}
	var step: Dictionary = _done.pop_back()
	var changes: Array = step["changes"].duplicate()
	changes.reverse()
	_replay(changes, 0)
	_undone.append(step)
	changed.emit()
	return step

func redo() -> Dictionary:
	end()
	if _undone.is_empty():
		return {}
	var step: Dictionary = _undone.pop_back()
	_replay(step["changes"], 1)
	_done.append(step)
	changed.emit()
	return step

## What undo would undo, in the interface's language; "" for nothing.
func undo_label() -> String:
	return "" if _done.is_empty() else _label(_done.back())

func redo_label() -> String:
	return "" if _undone.is_empty() else _label(_undone.back())

func _replay(changes: Array, which: int) -> void:
	_replaying = true
	for change in changes:
		change[which].call()
	_replaying = false

func _push(step: Dictionary) -> void:
	_done.append(step)
	if _done.size() > LIMIT:
		_done.pop_front()
	_undone.clear()
	changed.emit()

static func _step(kind: String, name: String, map: MapData) -> Dictionary:
	return {"kind": kind, "name": name, "map": map, "changes": []}

static func _label(step: Dictionary) -> String:
	match step["kind"]:
		"move": return TranslationServer.translate("moving %s") % step["name"]
		"add": return TranslationServer.translate("adding %s") % step["name"]
		"remove": return TranslationServer.translate("removing %s") % step["name"]
		"dead": return TranslationServer.translate("%s dead") % step["name"]
		"alive": return TranslationServer.translate("%s alive") % step["name"]
		"hidden": return TranslationServer.translate("%s hidden") % step["name"]
		"shown": return TranslationServer.translate("%s shown") % step["name"]
	return TranslationServer.translate("fog")
