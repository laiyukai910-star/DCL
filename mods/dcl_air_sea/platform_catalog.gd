# SPDX-License-Identifier: LGPL-3.0-only
extends RefCounted

# Each path adds reversible edges. Shared nodes join paths for hybrid types.
const PATHS := {
	"surface":["docked","moored","sailing"],
	"tow":["moored","towed"],
	"dive":["sailing","diving","submerged"],
	"beach":["sailing","beached"],
	"foil":["sailing","foiling"],
	"runway":["parked","taxi","airborne"],
	"water":["afloat","water_taxi","airborne"],
	"vertical":["parked","hover","airborne"],
	"conversion":["hover","converting","cruise"],
	"glide":["airborne","gliding"],
	"lighter":["tethered","drifting","airborne"]
}
# Stable key, display label, movement paths, named presentation / content slots.
const TYPES := {
	"naval":{
		"vessel":["通用舰船","surface","bridge deck"],
		"launch":["交通艇","surface","cabin seats"],
		"tug":["拖船","surface tow","bridge tow_line"],
		"barge":["驳船","tow","hold ramp"],
		"ferry":["渡轮","surface","cabin seats ramp"],
		"freighter":["货轮","surface","bridge hold crane"],
		"tanker":["液货船","surface","bridge tanks hose"],
		"research_ship":["科考船","surface","lab crane sub_bay"],
		"icebreaker":["破冰船","surface","bridge ice_trail heli_pad"],
		"rescue_boat":["救援艇","surface tow","stretcher tow_line"],
		"landing_craft":["登陆艇","surface beach","ramp hold"],
		"carrier":["航空母舰","surface","deck hangar elevator"],
		"submersible":["潜航器","surface dive","cabin lights"],
		"submarine":["潜艇","surface dive","tower hatch bubbles"],
		"hydrofoil":["水翼艇","surface foil","foils cabin"],
		"hovercraft":["气垫船","surface beach","skirt ramp fans"]
	},
	"air":{
		"aircraft":["通用飞机","runway","cabin gear"],
		"fixed_wing":["固定翼飞机","runway glide","gear flaps"],
		"airliner":["客机","runway","cabin doors gear"],
		"cargo_plane":["运输机","runway","hold ramp gear"],
		"glider":["滑翔机","runway glide","canopy tow_line"],
		"helicopter":["直升机","vertical","rotor skids cabin"],
		"heavy_lift":["重吊直升机","vertical","rotor hook sling"],
		"rescue_helicopter":["救援直升机","vertical","rotor hoist stretcher"],
		"multicopter":["多旋翼机","vertical","rotors camera"],
		"drone":["固定翼无人机","runway glide","camera gear"],
		"tiltrotor":["倾转旋翼机","vertical conversion runway","nacelles rotors gear"],
		"vtol":["垂直起降机","vertical runway","gear lift_fan"],
		"seaplane":["水上飞机","water","floats propeller"],
		"amphibian":["水陆两栖机","water runway","floats gear"],
		"balloon":["气球","lighter","basket envelope"],
		"airship":["飞艇","lighter","gondola propellers"]
	}
}
var _profiles:Dictionary={}

func _init():
	for family in TYPES:
		_profiles[family]={}
		for key in TYPES[family]:
			var row:Array=TYPES[family][key]
			var graph:Dictionary={}
			for path in row[1].split(" "):
				var previous:=""
				for phase in PATHS[path]:
					if not graph.has(phase):graph[phase]=[]
					if previous!="" and not graph[previous].has(phase):
						graph[previous].append(phase)
						graph[phase].append(previous)
					previous=phase
			_profiles[family][key]={"family":family,"variant":key,"base":key,"label":row[0],
				"start":graph.keys()[0],"transitions":graph,"slots":Array(row[2].split(" "))}

func list_variants(family:String)->Dictionary:
	return _profiles.get(family,{}).duplicate(true)

func resolve(family:String,config:Dictionary)->Dictionary:
	var types:Dictionary=_profiles.get(family,{})
	var key:String=config.variant
	var base:String=config.base_variant
	if key.is_empty():key="vessel" if family=="naval" else "aircraft"
	if base.is_empty():base=key
	if not types.has(base) or not key.is_valid_identifier() or key.length()>48:return {}
	if types.has(key) and base!=key:return {}
	var spec:Dictionary=types[base].duplicate(true)
	spec.variant=key
	if key!=base:spec.label=key
	if config.extra_slots.length()>256:return {}
	if config.extra_slots!="":
		for item in config.extra_slots.split(","):
			var slot:String=item.strip_edges()
			if not slot.is_valid_identifier() or slot.length()>32 or slot in spec.slots or spec.slots.size()>=16:return {}
			spec.slots.append(slot)
	if config.phase!="":
		if not spec.transitions.has(config.phase):return {}
		spec.start=config.phase
	return spec
