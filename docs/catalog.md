# 海空变体目录 · Variant catalog

[首页](../README.md) · [接口指南](reference.md) · [Source](../mods/dcl_air_sea/platform_catalog.gd)

每个变体由一个或多个路径组成。相邻阶段可双向切换，同名阶段连接不同路径。表中的初始阶段可以用配置字段 `phase` 覆盖。插槽存储资源标识，模型由宿主提供。

Adjacent phases are reversible. Shared phases join paths. For instance, an amphibian can switch from the water path to the runway path at `airborne`. Slots store asset IDs.

## 阶段路径 · Paths

| Key | Transitions |
| --- | --- |
| `surface` | `docked` ↔ `moored` ↔ `sailing` |
| `tow` | `moored` ↔ `towed` |
| `dive` | `sailing` ↔ `diving` ↔ `submerged` |
| `beach` | `sailing` ↔ `beached` |
| `foil` | `sailing` ↔ `foiling` |
| `runway` | `parked` ↔ `taxi` ↔ `airborne` |
| `water` | `afloat` ↔ `water_taxi` ↔ `airborne` |
| `vertical` | `parked` ↔ `hover` ↔ `airborne` |
| `conversion` | `hover` ↔ `converting` ↔ `cruise` |
| `glide` | `airborne` ↔ `gliding` |
| `lighter` | `tethered` ↔ `drifting` ↔ `airborne` |

## 海上 · naval

| Variant | 名称 | Start | Paths | Slots |
| --- | --- | --- | --- | --- |
| `vessel` | 通用舰船 | `docked` | surface | `bridge` `deck` |
| `launch` | 交通艇 | `docked` | surface | `cabin` `seats` |
| `tug` | 拖船 | `docked` | surface + tow | `bridge` `tow_line` |
| `barge` | 驳船 | `moored` | tow | `hold` `ramp` |
| `ferry` | 渡轮 | `docked` | surface | `cabin` `seats` `ramp` |
| `freighter` | 货轮 | `docked` | surface | `bridge` `hold` `crane` |
| `tanker` | 液货船 | `docked` | surface | `bridge` `tanks` `hose` |
| `research_ship` | 科考船 | `docked` | surface | `lab` `crane` `sub_bay` |
| `icebreaker` | 破冰船 | `docked` | surface | `bridge` `ice_trail` `heli_pad` |
| `rescue_boat` | 救援艇 | `docked` | surface + tow | `stretcher` `tow_line` |
| `landing_craft` | 登陆艇 | `docked` | surface + beach | `ramp` `hold` |
| `carrier` | 航空母舰 | `docked` | surface | `deck` `hangar` `elevator` |
| `submersible` | 潜航器 | `docked` | surface + dive | `cabin` `lights` |
| `submarine` | 潜艇 | `docked` | surface + dive | `tower` `hatch` `bubbles` |
| `hydrofoil` | 水翼艇 | `docked` | surface + foil | `foils` `cabin` |
| `hovercraft` | 气垫船 | `docked` | surface + beach | `skirt` `ramp` `fans` |

## 空中 · air

| Variant | 名称 | Start | Paths | Slots |
| --- | --- | --- | --- | --- |
| `aircraft` | 通用飞机 | `parked` | runway | `cabin` `gear` |
| `fixed_wing` | 固定翼飞机 | `parked` | runway + glide | `gear` `flaps` |
| `airliner` | 客机 | `parked` | runway | `cabin` `doors` `gear` |
| `cargo_plane` | 运输机 | `parked` | runway | `hold` `ramp` `gear` |
| `glider` | 滑翔机 | `parked` | runway + glide | `canopy` `tow_line` |
| `helicopter` | 直升机 | `parked` | vertical | `rotor` `skids` `cabin` |
| `heavy_lift` | 重吊直升机 | `parked` | vertical | `rotor` `hook` `sling` |
| `rescue_helicopter` | 救援直升机 | `parked` | vertical | `rotor` `hoist` `stretcher` |
| `multicopter` | 多旋翼机 | `parked` | vertical | `rotors` `camera` |
| `drone` | 固定翼无人机 | `parked` | runway + glide | `camera` `gear` |
| `tiltrotor` | 倾转旋翼机 | `parked` | vertical + conversion + runway | `nacelles` `rotors` `gear` |
| `vtol` | 垂直起降机 | `parked` | vertical + runway | `gear` `lift_fan` |
| `seaplane` | 水上飞机 | `afloat` | water | `floats` `propeller` |
| `amphibian` | 水陆两栖机 | `afloat` | water + runway | `floats` `gear` |
| `balloon` | 气球 | `tethered` | lighter | `basket` `envelope` |
| `airship` | 飞艇 | `tethered` | lighter | `gondola` `propellers` |
