# SPDX-License-Identifier: LGPL-3.0-only
extends SceneTree

var checks:=0
var failures:=0
var events:=0

func verify(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize():run.call_deferred()

func run():
	var runtime=load("res://mods/dcl_air_sea/runtime.gd").new()
	root.add_child(runtime)
	runtime.platform_changed.connect(func(_data):events+=1)
	var demo=load("res://examples/dcl_demo/main.gd").new()
	root.add_child(demo)
	verify(demo.start(runtime),"standalone demo")
	demo.queue_free()
	await process_frame
	var owner=Node.new()
	root.add_child(owner)
	var kit=runtime.open(owner,"demo")
	if kit==null:quit(2);return
	verify(runtime.open(owner,"other")==null,"owner isolation")
	kit.close()
	verify(kit.mount("closed",root,"air")==null,"closed session")
	kit=runtime.open(owner,"demo")
	verify(kit.validate("air",{"variant":"coast_demo","base_variant":"helicopter","extra_slots":"beacon","phase":"hover"})=="","custom variant")
	for family in ["air","naval"]:
		var types:Dictionary=kit.variants(family)
		verify(types.size()==16,family)
		for key in types:
			var unit=kit.mount(key,root,family,{"variant":key})
			verify(unit!=null and unit.transition(unit.next_phases()[0]),key)
			verify(unit.snapshot().schema==1 and not unit.command("attack").ok,"legacy default")
			kit.unmount(key)
	for mode in ["simple","standard","advanced"]:
		for bits in 16:
			var options={"difficulty":mode,"capacity":1,"cooldown":2,"refill_ticks":4}
			for n in 4:options[["ammo","damage","defense","attack"][n]]=bool(bits & (1<<n))
			var part=kit.mount("test",root,"air",options)
			if part==null:verify(false,"mount");continue
			var initial=part.snapshot()
			var count=events
			var preview=part.command("attack",1,true)
			verify(preview.ok==options.attack and initial==part.snapshot() and count==events,"preview")
			var hit=part.command("hit",32)
			verify(hit.ok==(options.defense or options.damage),"hit flags")
			if hit.ok:
				verify(hit.absorbed==(25 if options.defense else 0),"guard")
				verify(hit.loss==((7 if options.defense else 32) if options.damage else 0),"hp")
			verify(part.command("attack").ok==options.attack,"action flag")
			if not options.attack:verify(part.command("spend").ok==options.ammo,"independent stock")
			var saved=part.snapshot()
			verify(part.restore(JSON.parse_string(JSON.stringify(saved))),"JSON")
			if bits!=0:
				var corrupted=saved.duplicate(true)
				corrupted.systems.values.stock=999999
				verify(not part.restore(corrupted) and part.snapshot()==saved,"atomic restore")
			if options.ammo:
				if mode=="advanced":
					verify(not part.command("spend").ok,"manual refill")
					verify(part.command("refill").ok,"refill")
				if mode!="simple":
					part.command("tick",3)
					verify(not part.command("spend").ok,"pending")
					part.command("tick")
				verify(part.command("spend").ok,"ready")
			kit.unmount("test")
	verify(kit.mount("bad",root,"air",{"max_hp":0})==null,"invalid range")
	verify(kit.mount("bad",root,"air",{"ammo":"true"})==null,"invalid type")
	var a=kit.mount("a",root,"air",{"attack":true,"damage":true})
	var b=kit.mount("b",root,"air",{"attack":true,"damage":true})
	verify(a.command("attack").ok and not a.command("attack").ok and b.command("attack").ok,"separate cooldown")
	a.command("hit",200)
	a.command("tick",5)
	verify(not a.command("attack").ok and a.command("heal",5).ok and a.command("attack").ok,"hp gate")
	verify(a.set_enabled("attack",false) and not a.command("attack").ok,"toggle off")
	var paused=a.snapshot()
	verify(a.set_enabled("attack",true) and not a.command("attack").ok,"timer preserved")
	verify(a.restore(paused) and not a.snapshot().systems.switches.attack,"restore switches")
	verify(not a.set_enabled("ammo",true),"capability not mounted")
	owner.queue_free()
	await process_frame
	await process_frame
	verify(not is_instance_valid(a) and not is_instance_valid(b),"unmount on owner exit")
	print("DCL checks=",checks," failures=",failures," events=",events)
	quit(0 if failures==0 else 1)
