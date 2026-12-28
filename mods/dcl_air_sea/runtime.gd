# SPDX-License-Identifier: LGPL-3.0-only
extends Node

# Independent Godot runtime. No loader singleton or game objects required.
signal platform_changed(data:Dictionary)
var catalog
var rules:GDScript
var platform:GDScript
var sessions:={}
var defaults:={"variant":"","base_variant":"","phase":"","extra_slots":""}

func setup(loader:Callable=Callable())->bool:
	if catalog!=null:return true
	if not loader.is_valid():loader=_sibling
	var library=loader.call("platform_catalog.gd")
	rules=loader.call("systems.gd")
	platform=loader.call("platform.gd")
	if library==null or rules==null or platform==null:return false
	catalog=library.new()
	defaults.merge(rules.DEFAULTS)
	return true

func _sibling(file:String):
	return load(get_script().resource_path.get_base_dir().path_join(file))

func open(owner:Node,provider:String):
	if not is_inside_tree() or not is_instance_valid(owner) or not owner.is_inside_tree() or owner.is_queued_for_deletion():return null
	if not provider.is_valid_identifier() or not setup():return null
	var id:=owner.get_instance_id()
	if not sessions.has(id):
		sessions[id]=Session.new(self,provider,id)
		if not owner.tree_exiting.is_connected(_close.bind(id)):
			owner.tree_exiting.connect(_close.bind(id),CONNECT_ONE_SHOT)
	return sessions[id] if sessions[id].provider==provider else null

func _close(id:int):
	if sessions.has(id):
		var kit=sessions[id]
		sessions.erase(id)
		kit.close()

func _exit_tree():
	for id in sessions.keys():_close(id)

func check(family:String,options:Dictionary)->String:
	if family not in ["naval","air"]:return "Unknown family"
	for k in options:
		if not defaults.has(k):return "Unknown field: "+str(k)
		if typeof(options[k])!=typeof(defaults[k]):return "Wrong type: "+str(k)
	var cfg:=defaults.merged(options,true)
	var issue:String=rules.validate(cfg)
	if issue!="":return issue
	if catalog.resolve(family,cfg).is_empty():return "Invalid variant, initial phase or extra slots"
	return ""

func _build(options:Dictionary,family:String):
	if check(family,options)!="":return null
	var cfg:=defaults.merged(options,true)
	var sim=rules.new(cfg)
	var part=platform.new(catalog.resolve(family,cfg),sim if sim.enabled() else null)
	part.name=family.capitalize()
	part.changed.connect(_notify.bind(part))
	return part

func _notify(action:String,part):
	if not is_inside_tree():return
	var root=part.get_parent()
	var data=part.snapshot()
	data.merge({"action":action,"owner":root.get_meta("dcl_owner"),"id":root.get_meta("dcl_id")})
	platform_changed.emit(data)

class Session extends RefCounted:
	var host
	var provider:String
	var _owner_id:int
	var _mounted:={}

	func _init(runtime,key:String,id:int):
		host=runtime
		provider=key
		_owner_id=id

	func variants(family:String)->Dictionary:
		return host.catalog.list_variants(family) if is_instance_valid(host) else {}

	func defaults()->Dictionary:
		return host.defaults.duplicate() if is_instance_valid(host) else {}

	func validate(family:String,options:Dictionary)->String:
		return host.check(family,options) if is_instance_valid(host) else "Closed session"

	func mount(id:String,parent:Node,family:String,options:Dictionary={}):
		if not is_instance_valid(host) or not is_instance_valid(parent) or not parent.is_inside_tree() or parent.is_queued_for_deletion():return null
		if id.strip_edges()=="" or id.length()>96 or _mounted.has(id):return null
		var part=host._build(options,family)
		if part==null:return null
		var root:Node=Node3D.new() if parent is Node3D else Node.new()
		root.name="DCLPlatform"
		root.set_meta("dcl_owner",provider)
		root.set_meta("dcl_id",id)
		root.add_child(part)
		_mounted[id]=root
		root.tree_exiting.connect(_exit.bind(id,root),CONNECT_ONE_SHOT)
		parent.add_child(root)
		if not is_instance_valid(root) or not root.is_inside_tree() or root.is_queued_for_deletion():
			unmount(id)
			return null
		return part

	func _exit(id:String,root:Node):
		if _mounted.get(id)==root:unmount(id)

	func unmount(id:String)->bool:
		if not _mounted.has(id):return false
		var root=_mounted[id]
		_mounted.erase(id)
		if is_instance_valid(root) and not root.is_queued_for_deletion():root.queue_free()
		return true

	func close():
		if is_instance_valid(host) and host.sessions.get(_owner_id)==self:
			host.sessions.erase(_owner_id)
		for id in _mounted.keys():unmount(id)
		host=null
