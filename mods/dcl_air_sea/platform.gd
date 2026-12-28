# SPDX-License-Identifier: LGPL-3.0-only
extends Node

# Instance state belongs to this assembly. Slots hold downstream asset identifiers,
# never engine nodes. Optional visual bindings are local and never serialized.
signal changed(action:String)
var _spec:Dictionary
var _phase:String
var _slots:Dictionary={}
var _visuals:Dictionary={}
var _emitting:=false
var _systems

func _init(spec:Dictionary,systems=null):
	_systems=systems
	_spec=spec.duplicate(true)
	_phase=spec.start

func profile()->Dictionary:
	return _spec.duplicate(true)

func snapshot()->Dictionary:
	var result:={"schema":1,"family":_spec.family,"variant":_spec.variant,"base":_spec.base,
		"phase":_phase,"slots":_slots.duplicate()}
	if _systems!=null:
		result.schema=2
		result.systems=_systems.save()
	return result

func command(action:String,amount:int=1,preview:bool=false)->Dictionary:
	if not _writable():return {"ok":false,"reason":"inactive"}
	if _systems==null:return {"ok":false,"reason":"disabled"}
	var result:Dictionary=_systems.apply(action,amount,preview)
	if result.ok and not preview and (result.changed or action=="attack" or action=="spend" or action=="hit"):
		_commit(action)
	return result

func set_enabled(key:String,on:bool)->bool:
	if not _writable() or _systems==null or not _systems.toggle(key,on):return false
	return _commit("switch")

func next_phases()->Array:
	return _spec.transitions[_phase].duplicate()

func _writable()->bool:
	return not _emitting and is_inside_tree() and not is_queued_for_deletion() and not get_parent().is_queued_for_deletion()

func _commit(action:String)->bool:
	_emitting=true
	_refresh()
	changed.emit(action)
	_emitting=false
	return true

func transition(phase:String)->bool:
	if not _writable() or not phase in _spec.transitions[_phase]:return false
	_phase=phase
	return _commit("phase")

func _valid_slot(slot,asset)->bool:
	return slot is String and slot in _spec.slots and asset is String and asset.length()<=128 and not asset.strip_edges().is_empty()

func assign(slot:String,asset:String)->bool:
	if not _writable() or not _valid_slot(slot,asset) or _slots.has(slot):return false
	_slots[slot]=asset
	return _commit("assigned")

func release(slot:String)->bool:
	if not _writable() or not _slots.erase(slot):return false
	return _commit("released")

# Restore atomically after validating every field, including JSON-decoded numbers.
func restore(data:Dictionary)->bool:
	if not _writable():return false
	var values:Dictionary={}
	if _systems==null:
		if data.size()!=6 or data.get("schema") not in [1,1.0]:return false
	else:
		if data.size()!=7 or data.get("schema") not in [2,2.0]:return false
		values=_systems.decode(data.get("systems"))
		if values.is_empty():return false
	for field in ["family","variant","base"]:
		if data.get(field)!=_spec[field]:return false
	if not data.get("phase") is String or not _spec.transitions.has(data.phase) or not data.get("slots") is Dictionary:return false
	for slot in data.slots:
		if not _valid_slot(slot,data.slots[slot]):return false
	if _systems!=null:
		_systems.state=values
		_systems.switches=data.systems.switches.duplicate()
	_phase=data.phase
	_slots=data.slots.duplicate()
	return _commit("restored")

# Restrict bindings to visuals explicitly parented under the caller's assembly.
func bind_visual(node:Node3D,phases:Array=[],slot:String="")->bool:
	if not _writable() or not is_instance_valid(node) or node.is_queued_for_deletion() or not get_parent().is_ancestor_of(node):return false
	if slot!="" and slot not in _spec.slots:return false
	if phases.is_empty() and slot=="":return false
	for p in phases:
		if not p is String or not _spec.transitions.has(p):return false
	var id:=node.get_instance_id()
	if _visuals.has(id):return false
	_visuals[id]={"node":weakref(node),"phases":phases.duplicate(),"slot":slot,"original":node.visible,"last":node.visible}
	_refresh()
	return true

func _refresh():
	for id in _visuals.keys():
		var item:Dictionary=_visuals[id]
		var node=item.node.get_ref()
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			_visuals.erase(id)
			continue
		if not get_parent().is_ancestor_of(node):
			_unbind(id)
			continue
		item.last=(item.phases.is_empty() or _phase in item.phases) and (item.slot=="" or _slots.has(item.slot))
		node.visible=item.last

func unbind_visual(node:Node3D)->bool:
	return is_instance_valid(node) and _unbind(node.get_instance_id())

func _unbind(id:int)->bool:
	if not _visuals.has(id):return false
	var item:Dictionary=_visuals[id]
	_visuals.erase(id)
	var node=item.node.get_ref()
	if is_instance_valid(node) and node.visible==item.last:node.visible=item.original
	return true

func _exit_tree():
	for id in _visuals.keys():_unbind(id)
