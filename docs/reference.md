# Air & Sea 接口指南

[返回首页](../README.md) · [变体目录](catalog.md) · [完整示例](../examples/dcl_demo/main.gd)

## 会话与实例

| 接口 | 行为 |
| --- | --- |
| `runtime.open(owner, provider)` | 运行时和所有者都要进入场景树。用合法标识符作为 provider。同一所有者重复请求相同 provider 会取得原会话。 |
| `kit.defaults()` / `kit.variants(family)` | 返回配置或目录副本，可用于生成编辑器选项。family 取 `air` 或 `naval`。 |
| `kit.validate(family, config)` | 返回空字符串表示通过。未知字段、错误类型、非法阶段或超范围的值会返回原因。 |
| `kit.mount(id, parent, family, config)` | 返回组件或 `null`。ID 非空且最多 96 个字符。父节点必须在场景树中。 |
| `part.profile()` / `part.snapshot()` | 前者提供变体定义和状态图，后者提供当前状态。 |
| `part.next_phases()` / `part.transition(phase)` | 只能前往相邻阶段。成功返回 true，拒绝时阶段不变。 |

## 扩展变体与显示绑定

下面的节点为直升机增加信号灯插槽。灯只在悬停且插槽被占用时显示。示例用空的 Node3D 验证可见性，接入时可以换成自己的模型节点。

~~~gdscript
extends Node3D

func _ready():
    var runtime = load("res://mods/dcl_air_sea/runtime.gd").new()
    add_child(runtime)
    var kit = runtime.open(self, "coast")
    if kit == null:
        return
    var config = {
        "variant": "coast_demo", "base_variant": "helicopter",
        "phase": "hover", "extra_slots": "beacon"
    }
    var issue = kit.validate("air", config)
    if issue != "":
        push_error(issue)
        return
    var part = kit.mount("sky", self, "air", config)
    if part == null:
        return
    var light = Node3D.new()
    part.get_parent().add_child(light)
    if part.bind_visual(light, ["hover"], "beacon"):
        part.assign("beacon", "coast/light")
        print(light.visible)  # true
        part.transition("airborne")
        print(light.visible)  # false
        part.unbind_visual(light)
~~~

- 自定义 `variant` 为最长 48 字符的合法标识符，不能覆盖其他内置变体。`base_variant` 必须来自同一类的内置目录。
- `extra_slots` 是逗号分隔的字符串，最长 256 字符。单个名称最长 32 字符，含继承项最多 16 个插槽。重复名称会使校验失败。
- 资源标识非空且最长 128 字符。要替换资源，先 `release(slot)` 再 `assign(slot, asset)`。解除可见性绑定用 `unbind_visual(node)`。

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
- `kit.variants("naval")` 和 `kit.variants("air")` 返回变体目录副本。[变体定义](../mods/dcl_air_sea/platform_catalog.gd) 包含阶段和插槽。用 `next_phases()`、`transition(phase)` 切换阶段，用 `assign(slot, asset)`、`release(slot)` 管理资源标识。使用 `bind_visual(node, phases, slot)` 时将自己的 Node3D 放在 `part.get_parent()` 下。
- `snapshot()` 可转 JSON。使用相同变体和规则挂载后调用 `restore(data)`。校验失败保留当前状态。场景对象与模型不写入快照。
- 监听实例的 `changed(action)` 或运行时的 `platform_changed(data)`。游戏适配器转发到 `dcl.air_sea.changed`。需要在通知后修改同一实例时使用延迟调用。
- 同一会话内 ID 唯一。用 `kit.unmount(id)` 移除单个实体，或用 `kit.close()` 关闭会话。所有者退出场景树时自动清理。

## 事件与存档

`platform_changed(data)` 含快照字段和 `owner`、`id`、`action`。多个模组共享运行时时，先按提供者和实例 ID 过滤。适配器优先走 DCL Core 事件服务，未接入 Core 时由 SE 转发。

快照的 `schema` 为 1 时保存基础状态，为 2 时还包含规则、数值和开关。存档时可用 `JSON.stringify(part.snapshot())`。读档时先用 `JSON.parse_string(text)` 解析，确认结果是 Dictionary，再检查 `part.restore(data)` 的返回值。跨场景需重新绑定模型节点。

## 常见问题

| 现象 | 如何定位 |
| --- | --- |
| 游戏日志没有 ready | 检查基础包目录层级、加载入口和 SE API 版本。独立 Godot 项目直接使用 runtime，无需查找适配器日志。 |
| 请求不到 kit | 检查模组依赖、节点是否已进入场景树，以及请求里是否使用当前模组的 api 和可写字典。 |
| mount 返回 null | 先打印 validate 的结果。若为空，继续检查父节点和会话内的 ID 是否重复。 |
| 切换阶段失败 | 用 next_phases 查询邻接阶段。若在 changed 回调中再次写入，同一实例会拒绝修改，可用 call_deferred 延后执行。 |
| restore 返回 false | 对比 family、variant、base、schema、规则配置和插槽。失败不会清空当前状态。 |
