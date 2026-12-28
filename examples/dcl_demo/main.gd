# SPDX-License-Identifier: LGPL-3.0-only
extends Node

var passed:=false
var kit

# Direct entry for Godot projects.
func start(runtime):
	return run(runtime.open(self,"dcl_demo"))

# Optional entry for the DefiladeSE adapter.
func _mod_init(api):
	var request={"owner":self,"api":api}
	api.emit("dcl.air_sea.open",request)
	passed=run(request.get("kit"))
	if passed:api.log_info("DCL demo PASS")
	else:api.log_error("DCL demo failed")

func run(session)->bool:
	kit=session
	if kit==null:return false
	var plane=kit.mount("sky",self,"air",{"variant":"airship","ammo":true,"attack":true,"points":12})
	var boat=kit.mount("sea",self,"naval",{"variant":"ferry","damage":true,"defense":true,"max_guard":5})
	if plane==null or boat==null:return false
	var preview=plane.command("attack",1,true)
	var action=plane.command("attack")
	if not preview.ok or not action.ok:return false
	var result=boat.command("hit",action.points)
	return result.ok and result.absorbed==5 and result.loss==7 and boat.snapshot().systems.values.hp==93

func _mod_unload():
	if kit!=null:
		kit.unmount("sky")
		kit.unmount("sea")
