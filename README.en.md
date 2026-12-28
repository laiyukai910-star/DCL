# DCL · Defilade Common Library

[![Godot](https://img.shields.io/badge/Godot-4.7.1-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![GDScript](https://img.shields.io/badge/GDScript-standalone-147D72)](mods/dcl_air_sea/runtime.gd)
[![DefiladeSE](https://img.shields.io/badge/DefiladeSE-API_v4_optional-6855A3)](mods/dcl_air_sea/main.gd)
[![LGPL](https://img.shields.io/badge/license-LGPL--3.0--only-426584)](LICENSE)

**Air & Sea** gives Godot 4 projects and Defilade mods a shared way to manage ships and aircraft. Use one API to check whether a ferry can leave the dock, show a beacon while a helicopter hovers, or save a vehicle's progress. Your project owns the models, input and simulation clock.

[Download DCL.zip](https://github.com/laiyukai910-star/DCL/releases/latest/download/DCL.zip) · [Release notes and checksum](https://github.com/laiyukai910-star/DCL/releases/latest) · [32 variants and slots](docs/catalog.md) · [Example](examples/dcl_demo/main.gd) · [中文](README.md)

## Standalone Godot

Copy `mods/dcl_air_sea` to the same path in your project. No game installation, DefiladeSE or DCL Core is required. Attach this script to a scene root and run it. The ferry moves from docked to moored to sailing. Restoring its initial snapshot prints `docked` after `sailing`.

~~~gdscript
extends Node

func _ready():
    var runtime = load("res://mods/dcl_air_sea/runtime.gd").new()
    add_child(runtime)
    var kit = runtime.open(self, "harbor")
    if kit == null:
        push_error("Cannot open harbor session")
        return
    var boat = kit.mount("shuttle", self, "naval", {"variant": "ferry"})
    if boat == null:
        push_error("Cannot mount shuttle")
        return

    var saved = boat.snapshot()
    if boat.transition("moored") and boat.transition("sailing"):
        print(boat.snapshot().phase)
    if boat.restore(saved):
        print(boat.snapshot().phase)
~~~

## Defilade integration

1. Use the DefiladeSE API v4 adapter. Extract the library so the game sees `mods/dcl_air_sea/mod.json`. The package adds no units or menus on its own.
2. Append `"dcl_air_sea"` to the `depends` array in your [mod manifest](examples/dcl_demo/mod.json). Request a session from a node in the scene tree.

~~~gdscript
extends Node

func _mod_init(api):
    var request = {"owner": self, "api": api}
    api.emit("dcl.air_sea.open", request)
    var kit = request.get("kit")
    if kit != null:
        var boat = kit.mount("sea", self, "naval", {"variant": "ferry"})
        if boat != null:
            print(boat.next_phases())
~~~

3. For an optional smoke test, copy `examples/dcl_demo` to `mods/dcl_demo`. Look for `DCL Air & Sea ready` followed by `DCL demo PASS` in the log. Remove the demo after testing.

## Build on the library

| Task | API |
| --- | --- |
| Inspect a variant | `kit.variants("air")` and `kit.variants("naval")` return catalog copies. Check `kit.validate(family, config)` before mounting. An empty string means success. |
| Create a custom variant | Give it a unique `variant`, an existing `base_variant`, an optional start `phase` and comma-separated `extra_slots`. |
| Drive visuals | Parent your Node3D under `part.get_parent()`. Use `bind_visual(node, phases, slot)` to control visibility and `assign(slot, asset_id)` to populate a slot. |
| Control game rules | Four independent flags default to off. Choose `simple`, `standard` or `advanced`. Preview with `part.command(action, amount, true)` and advance time with `part.command("tick", n)`. |
| Observe changes | Subscribe to `part.changed`, `runtime.platform_changed` or the adapter event `dcl.air_sea.changed`. Defer writes to the same instance from event callbacks. |
| Save and restore | Serialize `part.snapshot()` as JSON. Mount with the same configuration before calling `restore(data)`. Invalid snapshots leave the current state intact. |
| Clean up | Use `kit.unmount(id)` for one instance or `kit.close()` for the session. Removing the owner from the scene tree closes its session automatically. |

## Verify from source

Run from the repository root with Godot 4.7.1. The [test suite](tests/run.gd) covers both families, all 16 flag combinations, three difficulty modes, instance isolation, previews, restoration and cleanup.

~~~sh
godot --headless --path . --script res://tests/run.gd
~~~

## License

The current library, examples and tests are licensed under [GNU LGPL-3.0-only](LICENSE). The incorporated [GNU GPL v3 text](LICENSES/GPL-3.0.txt) is included. The [original 1.0 release](https://github.com/laiyukai910-star/DCL/releases/tag/1.0) retains its original AGPL terms. Use the download link above for the LGPL edition. The game, DefiladeSE, full DCL Core and models are distributed separately.
