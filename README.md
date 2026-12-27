# DCL 1.0 · Air & Sea

为 Godot 4 项目和 Defilade 下游模组提供海空实体组件。内置 16 种海上变体、16 种空中变体，可复用状态迁移、资源插槽、可见性绑定和存档校验。每个实例独立持有状态。开发者决定何时推进游戏时间、怎样显示模型和处理动作结果。

**Standalone Godot library with an optional DefiladeSE adapter.** Copy `mods/dcl_air_sea` into your Godot project and call `runtime.open` from a node in the scene tree. No SE installation, DCL Core package or game assets are required for the standalone path.

## 在 Godot 项目中使用

把 `mods/dcl_air_sea` 放到项目同名路径。把下面的脚本挂到场景中的节点。多个模组可以共用一个 runtime，每个所有者节点用自己的标识打开会话。

~~~gdscript
extends Node

func _ready():
    var runtime = load("res://mods/dcl_air_sea/runtime.gd").new()
    add_child(runtime)
    runtime.platform_changed.connect(func(data): print(data))
    var kit = runtime.open(self, "my_pack")
    var config = {
        "variant": "coast_demo", "base_variant": "helicopter",
        "extra_slots": "beacon", "phase": "hover",
        "damage": true, "defense": true, "max_guard": 5
    }
    var issue = kit.validate("air", config)
    if issue != "":
        push_error(issue)
        return
    var part = kit.mount("sky", self, "air", config)
    if part == null:
        return
    part.assign("beacon", "my_pack/light")
    var before = part.snapshot()
    print(part.command("hit", 12, true))  # 预览，状态保持不变
    part.command("hit", 12)             # 扣除 5 护盾、7 生命
    print(part.snapshot().systems.values.hp)  # 93
    part.restore(before)
~~~

## 在 Defilade 中使用

1. 游戏发行版需要加载入口。已验证的路径使用 DefiladeSE API v4。下载发行页的 `DCL.zip`，把其中的 `mods/dcl_air_sea` 复制到游戏的 `mods` 目录。保留目录名。基础包默认不创建单位或菜单。
2. 下游模组在 `mod.json` 的 `depends` 数组中加入 `"dcl_air_sea"`。在 `_mod_init(api)` 中调用下方接口。若已安装完整版 DCL Core，适配器还可注册 `dcl_air_sea/naval`、`dcl_air_sea/air` 组件和 `variants` 查询服务。
3. 如需验证，把 [示例](examples/dcl_demo) 目录复制到游戏的 `mods/dcl_demo`。启动后查看日志中的 `DCL demo PASS`，验证完可移除示例。示例只演算状态，未绑定游戏模型。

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

## 可选游戏规则

四个布尔选项默认均为 false。挂载时声明需要的能力，之后用 `part.set_enabled("damage", false)` 暂停，用 true 恢复。未声明的能力需要重新挂载。暂停保留数值并冻结对应计时器。

| 选项 | 可用操作 | 默认值与整数范围 |
| --- | --- | --- |
| attack | attack 返回抽象动作点数，交给下游处理 | points 10（1–1000000），cooldown 2（1–10000） |
| ammo | spend 消耗库存，refill 补充。与 attack 同开时每次动作消耗 1 | capacity 8，refill_ticks 4（均为 1–10000） |
| defense | hit 优先消耗护盾，guard 恢复护盾 | max_guard 25（1–1000000） |
| damage | hit 扣除生命，heal 恢复生命。生命归零会暂停动作和消耗 | max_hp 100（1–1000000） |

- `difficulty` 选 `simple` 时无动作冷却，库存耗尽立即补满。默认 `standard` 有冷却，耗尽后自动开始补充。选 `advanced` 时须手动请求补充。
- `part.command(action, amount, preview)` 返回含 `ok` 的字典。数量默认为 1，范围 1–1000000。失败时读 `reason`。预览不会写入或发事件。由宿主调用 `command("tick", n)` 推进 n 个逻辑步。
- `kit.variants("naval")` 和 `kit.variants("air")` 返回变体目录副本。[变体定义](mods/dcl_air_sea/platform_catalog.gd) 包含阶段和插槽。用 `next_phases()`、`transition(phase)` 切换阶段，用 `assign(slot, asset)`、`release(slot)` 管理资源标识。使用 `bind_visual(node, phases, slot)` 时将自己的 Node3D 放在 `part.get_parent()` 下。
- `snapshot()` 可转 JSON。使用相同变体和规则挂载后调用 `restore(data)`。校验失败保留当前状态。场景对象与模型不写入快照。
- 监听实例的 `changed(action)` 或运行时的 `platform_changed(data)`。游戏适配器转发到 `dcl.air_sea.changed`。需要在通知后修改同一实例时使用延迟调用。
- 同一会话内 ID 唯一。用 `kit.unmount(id)` 移除单个实体，或用 `kit.close()` 关闭会话。所有者退出场景树时自动清理。

## 测试与许可

在源码仓库根目录运行以下命令。测试使用 Godot 4.7.1，覆盖所有变体、三档难度与 16 种开关组合、预览、存档和卸载。无需游戏。

~~~sh
godot --headless --path . --script res://tests/run.gd
~~~

本仓库的代码及示例采用 [GNU AGPL-3.0-only](LICENSE)。游戏、DefiladeSE 和模型资源均需另行获取。
