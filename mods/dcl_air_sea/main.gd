# SPDX-License-Identifier: LGPL-3.0-only
extends Node

# Optional DefiladeSE / DCL Core adapter.
var api
var common
var runtime

func _mod_init(scoped):
	api=scoped
	var source=api.load_script("runtime.gd")
	if source==null:return
	runtime=source.new()
	if not runtime.setup(api.load_script):
		runtime.free()
		api.log_error("Incomplete DCL installation")
		return
	add_child(runtime)
	runtime.platform_changed.connect(_notify)
	var request:={"api":api,"owner":self}
	api.emit("dcl.v1.open",request)
	common=request.get("context")
	if common!=null:
		for family in ["naval","air"]:
			common.extensions.register(family,1,runtime._build.bind(family),runtime.defaults)
		common.publish("variants",runtime.catalog.list_variants)
	api.on("dcl.air_sea.open",_open)
	api.log_info("DCL Air & Sea ready")

func _open(request):
	if not request is Dictionary or request.is_read_only() or request.has("kit"):return
	var client=request.get("api")
	if not client is RefCounted or not client.has_method("get_se") or client.get_se()!=api.get_se():return
	if request.get("owner") is Node:request.kit=runtime.open(request.owner,client.mod_id)

func _notify(data):
	if common!=null:common.events.emit("dcl.air_sea.changed",data)
	elif api!=null:api.emit("dcl.air_sea.changed",data)

func _mod_unload():
	if common!=null:common.close()
	if is_instance_valid(runtime):
		remove_child(runtime)
		runtime.queue_free()
	common=null
	api=null
