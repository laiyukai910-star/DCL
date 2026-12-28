# SPDX-License-Identifier: LGPL-3.0-only
extends RefCounted

# Deterministic game points. No world queries, input hooks or global clock.
const DEFAULTS := {"attack":false,"ammo":false,"defense":false,"damage":false,
	"difficulty":"standard","max_hp":100,"max_guard":25,"capacity":8,"points":10,
	"cooldown":2,"refill_ticks":4}
const MODES := ["simple","standard","advanced"]
const LIMITS := {"max_hp":1000000,"max_guard":1000000,"capacity":10000,"points":1000000,
	"cooldown":10000,"refill_ticks":10000}
const FLAGS := ["attack","ammo","defense","damage"]
var rules:Dictionary
var state:Dictionary
var switches:Dictionary={}

static func validate(config:Dictionary)->String:
	for field in DEFAULTS:
		if not config.has(field) or typeof(config[field])!=typeof(DEFAULTS[field]):return "Invalid type: "+field
		if LIMITS.has(field) and (config[field]<1 or config[field]>LIMITS[field]):return "Out of range: "+field
	if config.difficulty not in MODES:return "Unknown difficulty"
	return ""

func _init(config:Dictionary):
	rules={}
	for k in DEFAULTS:rules[k]=config[k]
	for key in FLAGS:switches[key]=rules[key]
	state={"hp":rules.max_hp,"guard":rules.max_guard,"stock":rules.capacity,"wait":0,"refill":0}

func enabled()->bool:
	for key in FLAGS:
		if rules[key]:return true
	return false

func save()->Dictionary:
	return {"rules":rules.duplicate(),"values":state.duplicate(),"switches":switches.duplicate()}

func decode(snapshot)->Dictionary:
	if not snapshot is Dictionary or snapshot.size()!=3 or not snapshot.get("rules") is Dictionary or not snapshot.get("values") is Dictionary:return {}
	if not snapshot.get("switches") is Dictionary or snapshot.switches.size()!=FLAGS.size():return {}
	for key in FLAGS:
		if not snapshot.switches.get(key) is bool or (snapshot.switches[key] and not rules[key]):return {}
	if snapshot.rules.size()!=rules.size() or snapshot.values.size()!=state.size():return {}
	for key in rules:
		if not snapshot.rules.has(key) or snapshot.rules[key]!=rules[key]:return {}
	var caps:={"hp":rules.max_hp,"guard":rules.max_guard,"stock":rules.capacity,"wait":rules.cooldown,"refill":rules.refill_ticks}
	var values:={}
	for key in caps:
		var v=snapshot.values.get(key)
		if not (v is int or v is float) or not is_finite(v) or v<0 or v>caps[key] or v!=int(v):return {}
		values[key]=int(v)
	if not rules.damage and values.hp!=rules.max_hp:return {}
	if not rules.defense and values.guard!=rules.max_guard:return {}
	if not rules.ammo and (values.stock!=rules.capacity or values.refill!=0):return {}
	if (not rules.attack or rules.difficulty=="simple") and values.wait!=0:return {}
	if values.refill!=0 and (values.stock==rules.capacity or rules.difficulty=="simple"):return {}
	return values

func toggle(key:String,on:bool)->bool:
	if key not in FLAGS or not rules[key] or switches[key]==on:return false
	switches[key]=on
	return true

func _reject(code:String)->Dictionary:
	return {"ok":false,"reason":code}

# Use preview to build buttons or tooltips without consuming any points.
func apply(action:String,amount:int,preview:bool)->Dictionary:
	if amount<1 or amount>1000000:return _reject("range")
	var s:=state.duplicate()
	var out:={"ok":true,"action":action}
	match action:
		"attack","spend":
			if action=="attack" and not switches.attack:return _reject("attack_off")
			if action=="spend" and not switches.ammo:return _reject("ammo_off")
			if switches.damage and s.hp==0:return _reject("inactive")
			if action=="attack" and s.wait>0:return _reject("cooldown")
			if switches.ammo:
				if s.refill>0:return _reject("refilling")
				var cost:=1 if action=="attack" else amount
				if s.stock<cost:return _reject("empty")
				s.stock-=cost
				if s.stock==0:
					if rules.difficulty=="simple":s.stock=rules.capacity
					elif rules.difficulty=="standard":s.refill=rules.refill_ticks
			if action=="attack":
				out.points=rules.points
				if rules.difficulty!="simple":s.wait=rules.cooldown
		"refill":
			if not switches.ammo:return _reject("ammo_off")
			if s.refill>0 or s.stock==rules.capacity:return _reject("unavailable")
			if rules.difficulty=="simple":s.stock=rules.capacity
			else:s.refill=rules.refill_ticks
		"hit":
			if not switches.damage and not switches.defense:return _reject("disabled")
			out.absorbed=mini(s.guard,amount) if switches.defense else 0
			s.guard-=out.absorbed
			out.loss=mini(s.hp,amount-out.absorbed) if switches.damage else 0
			s.hp-=out.loss
			out.remaining=amount-out.absorbed-out.loss
		"heal","guard":
			if action=="heal" and not switches.damage:return _reject("damage_off")
			if action=="guard" and not switches.defense:return _reject("defense_off")
			if action=="heal":s.hp=mini(rules.max_hp,s.hp+amount)
			else:s.guard=mini(rules.max_guard,s.guard+amount)
		"tick":
			if switches.attack:s.wait=maxi(0,s.wait-amount)
			if switches.ammo and s.refill>0:
				s.refill=maxi(0,s.refill-amount)
				if s.refill==0:s.stock=rules.capacity
		_:return _reject("unknown_action")
	out.changed=s!=state
	out.values=s.duplicate()
	if not preview:state=s
	return out
