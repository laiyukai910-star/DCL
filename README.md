# DCL · Defilade Common Library

[![Godot](https://img.shields.io/badge/Godot-4.7.1-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![GDScript](https://img.shields.io/badge/GDScript-standalone-147D72)](mods/dcl_air_sea/runtime.gd)
[![DefiladeSE](https://img.shields.io/badge/DefiladeSE-API_v4_optional-6855A3)](mods/dcl_air_sea/main.gd)
[![LGPL](https://img.shields.io/badge/license-LGPL--3.0--only-426584)](LICENSE)

**Air & Sea** 是给 Godot 4 项目和 Defilade 模组作者用的海空实体基础库。用同一套接口管理渡轮的离港、直升机的悬停和水陆两栖机的起降。你提供模型、输入和游戏时间，DCL 负责检查状态切换、同步显示并保存每个实例的进度。

[**下载 DCL.zip**](https://github.com/laiyukai910-star/DCL/releases/latest/download/DCL.zip)　·　[发行说明与校验值](https://github.com/laiyukai910-star/DCL/releases/latest)　·　[变体目录](docs/catalog.md)　·　[接口指南](docs/reference.md)　·　[English](README.en.md)

## 先选接入方式

| 你的项目 | 需要什么 | 从哪里开始 |
| --- | --- | --- |
| 独立 Godot 项目 | 将 `mods/dcl_air_sea` 复制到项目同名路径 | [运行渡轮示例](#让渡轮离港再读档) |
| Defilade 下游模组 | 基础包和支持 API v4 的 DefiladeSE | [声明依赖并取得会话](#在-defilade-中接入) |
| 想先验证安装 | 游戏内可选示例，或带测试的源码仓库 | [检查安装](#检查安装) |

**只安装基础包时，游戏里不会多出菜单或单位。** 它提供下游模组可以调用的脚本。独立 Godot 路径无需游戏、DefiladeSE 或完整版 DCL Core。

## 一套接口能复用什么

| 开发场景 | DCL 提供的能力 |
| --- | --- |
| 为多种载具编写同一套交互 | 内置 [16 种海上和 16 种空中变体](docs/catalog.md)。用 `next_phases()` 查询此刻可用的动作，再决定界面显示哪些选项。 |
| 给已有变体加一盏信号灯 | 继承基础变体，增加命名插槽。让已有的 `Node3D` 按阶段和插槽占用情况显示。 |
| 同一模板创建多份实例 | 每个实例单独保存阶段、插槽、数值和计时器。所有者退出场景时自动清理。 |
| 显示操作预览或保存进度 | 预览规则结果不会修改实例。快照可转 JSON，恢复前先校验，不匹配时保留现状。 |
| 控制模拟复杂度 | 四项规则默认关闭，可按需组合。由宿主推进逻辑步，支持三档难度。[规则与参数范围](docs/reference.md#可选游戏规则) |

```mermaid
flowchart LR
    G["Godot 场景"] --> R["共享运行时<br/>runtime.gd"]
    M["Defilade 模组"] --> A["可选适配器<br/>DefiladeSE API v4"]
    A --> R
    R --> S["按所有者隔离的会话"]
    S --> N["海上实例 · naval"]
    S --> P["空中实例 · air"]
    N --> V["状态事件 · 资源绑定 · 快照"]
    P --> V
    classDef host fill:#123457,stroke:#5794cb,color:#ecf7ff
    classDef core fill:#103f3c,stroke:#51b6a4,color:#e6fff6
    classDef adapter fill:#392c54,stroke:#a88ce5,color:#faf5ff
    class G,M host
    class R,S,N,P,V core
    class A adapter
```

## 让渡轮离港再读档

在 Godot 中新建一个场景，把以下脚本挂到根节点并运行。默认停靠的渡轮要先进入 `moored`，才能切换到 `sailing`。运行后控制台依次打印 **`sailing`** 和 **`docked`**。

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

想让不同载具共用这段逻辑，可以从 `kit.variants("naval")` 读取目录，用 `kit.validate(family, config)` 在挂载前取得具体错误。参见[如何扩展变体并绑定自己的模型](docs/reference.md#扩展变体与显示绑定)。

## 在 Defilade 中接入

1. 解压 [DCL.zip](https://github.com/laiyukai910-star/DCL/releases/latest/download/DCL.zip)，确认游戏目录下存在 `mods/dcl_air_sea/mod.json`。保留目录名，避免多套一层 `mods`。
2. 在下游模组的 `mod.json` 中，将 `"dcl_air_sea"` 加进现有的 `depends` 数组。[示例清单](examples/dcl_demo/mod.json)
3. 在下游模组入口请求会话。这里的 `self` 是进入场景树的模组节点。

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

[游戏适配器](mods/dcl_air_sea/main.gd) 会将变更转发为 `dcl.air_sea.changed` 事件。若同时安装完整版 DCL Core，还可注册海空组件与 `variants` 查询服务。

## 检查安装

- **游戏内**　可选地把 `examples/dcl_demo` 复制成 `mods/dcl_demo`。日志应先出现 `DCL Air & Sea ready`，再出现 `DCL demo PASS`。示例只验证状态，验证后可以移除。
- **源码仓库**　在仓库根目录运行下面的命令。测试覆盖 32 种变体、三档难度、16 种开关组合、状态隔离、预览、存档与卸载。测试环境为 Godot 4.7.1。

~~~sh
godot --headless --path . --script res://tests/run.gd
~~~

[查看测试源码](tests/run.gd)　·　[排查会话、挂载和读档问题](docs/reference.md#常见问题)

## 许可与范围

当前公开的海空基础包、示例和测试使用 [GNU LGPL-3.0-only](LICENSE)，随附其引用的 [GNU GPL v3 正文](LICENSES/GPL-3.0.txt)。[原始 1.0 发行包](https://github.com/laiyukai910-star/DCL/releases/tag/1.0) 保留发布时的 AGPL 许可。需要 LGPL 版请使用上方下载链接。

本仓库只包含 Air & Sea 及其独立运行所需的脚本、示例、文档和测试。游戏本体、DefiladeSE、完整版 DCL Core 和模型资源均未打包。
