# Zombie Bloom — 项目约定（给 AI agent 看的）

## 这是什么

2D 横版动作平台跳跃。主角是球棒少女，敌人是「暗影僵尸」。
Godot 4.7.2，内部分辨率 **640×360**（窗口 1280×720），GL Compatibility 渲染器，Windows 桌面。

## 引擎与命令

引擎（不要用 PATH 里的 `godot`，本机没有）：

```
E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe
```

| 目的 | 命令 |
| --- | --- |
| 玩 | `<引擎> --path E:\development\zombie-bloom` |
| 导入资源（改了 png 后必跑） | `<引擎> --headless --path . --import` |
| 冒烟测试（30 项断言，退出码 0=过） | `<引擎> --headless --path . res://tests/test_runner.tscn` |
| 自动通关探测（无敌人） | `<引擎> --headless --fixed-fps 60 --path . res://tests/traversal_probe.tscn` |
| 自动通关探测（带僵尸） | 同上，末尾加 `-- --zombies` |
| 截图（真实渲染，跑 3 秒脚本化操作后截图） | `<引擎> --path . -- --shot` → `.preview/shot.png` |

`--fixed-fps 60` 让 headless 跑得比实时快，是跑长时间探测的关键。

## 目录

```
scripts/autoload/   Game（血量/击杀/结局信号）、Sfx（音效池）
scripts/actors/     player.gd（状态机+手感）、zombie.gd（巡逻/追击/撕咬）
scripts/world/      level.gd（关卡=数据，含地形/刷怪/背景/相机）、camera_rig.gd
scripts/ui/         hud.gd（心、击杀数、结算、闪白）
scripts/util/       sprite_sheet.gd（从 png 组装 SpriteFrames）
scenes/             main / world/level_01 / actors/{player,zombie} / ui/hud
tests/              test_runner（断言）、traversal_probe（自动通关）
tools/              资源生成脚本（Python + Pillow）
assets/art/         出图原图（不要手改）
assets/hd/          游戏实际使用的图（由 tools 生成）
```

## 美术管线

- 主角是 **OFOX 出图的动漫立绘**（透明底），`tools/build_hero_frames.py` 把各姿势裁切、按同一缩放比缩到 176px 高、**底边对齐**装进 220×200 画布。
- 现有姿势：`hero_idle`、`hero_run_00/01`、`hero_jump_00`、`hero_fall_00`、`hero_hurt_00`、`hero_attack_00`、`hero_kick_00`、`hero_crouch_00`、`hero_sweep_00`。加新姿势 = 出图 → 在 `SOURCES` 里加一行 → 重跑脚本。
- **尺寸归一化**：不要按 bbox 高度缩放（跑姿的拖腿、跳姿的举棒会把 bbox 撑长，人就会变大）。`SOURCES` 里每个姿势有独立的 k，按"头身比接近 idle"手调；改完用 `res://tests/pose_sheet.tscn` 出一张游戏同尺度的对照图核对。自动测头/测脸都不稳（头发高光、奶白衣领都会误判），别再走那条路。
- 下蹲不要额外做"压扁"缩放，那会让人显胖显大；蹲姿只换贴图 + 换碰撞盒。
- 音效由 `tools/build_sfx.py` 生成到 `assets/sfx/`（振荡器 + 噪声 + 包络 + 状态变量带通）。调音色改参数重跑；`Sfx` 用名字查表，缺名不会崩。
- 二段运动在 `player.gd::_update_sprite_fx`：跑动起伏、空中拉伸、落地挤压、按速度倾斜。
- 挥击弧光由 `tools/build_slash.py` 生成，运行时实例化并淡出。
- 僵尸是 **程序化剪影**：`tools/build_hd_assets.py` 用关节角度算姿态，画胶囊体 + 月光蓝描边 + 红眼，3 种体型 × 6 帧。
- 地形/招牌/视差背景同样由 `build_hd_assets.py` 生成，夜间冷色调，32px 格子。
- 出图脚本：`C:\Users\lemon\.codex\skills\ofox-imagegen\scripts\generate.py`，key 在**机器级环境变量** `OFOX_IMG_API_KEY`（不在用户环境里，Python 里从 HKLM 读）。
- 每次出图都要显式要求：全透明底、无地面阴影、无文字、全身、厚描边平涂。

## 代码约定

- 主角手感参数集中在 `player.gd` 顶部常量；跳跃高度 ≈3.9 格（124px），2 格坑必然能过。二段跳 `AIR_JUMPS=1`，落地重置。
- 三连击配置在 `player.gd::COMBO`（每段的时长、判定窗口、伤害、位移、弧光）。`CROUCH_ATTACK` 是蹲下时的低扫。加招式改这两张表。
- 武器只做倍率（`scripts/game/weapons.gd`）：伤害 / 出招速度 / 攻击距离，套在同一套三连击上。加武器改这张表 + 捡拾分支。
- 全局状态（血量、红心、武器、副武器）都在 `Game` autoload，用信号通知 HUD；不要在 actor 里存副本。
- 烛台在敌人物理层（layer 4），靠玩家攻击的形状直查被命中；`take_damage()` 里生成掉落并自毁。
- 拾取物、匕首、烛台都是独立场景（`scenes/pickups`、`scenes/combat`、`scenes/props`），掉落表在 `level.gd::CANDLES`。
- 蹲下靠 `crouching` 布尔 + 碰撞盒高度切换（`_set_crouch`），不是独立 State——避免状态机分支爆炸。
- 攻击判定用 `PhysicsShapeQueryParameters2D` 直查（`_attack_query`），不要改回 Area2D 重叠缓存——开启 monitoring 的那一帧查不到，会漏刀。
- 攻击有 `state != State.ATTACK` 的互斥判断：连按不能重置攻击计时，否则判定窗口永远打不开。
- 挥击弧光的 `flip_h = facing < 0`：贴图月牙朝 +x，朝左时不用翻。
- 木平台是单向碰撞（能跳上去、能从下方穿过），见 `level.gd::_make_tileset`。
- 关卡是数据：`level.gd` 里 `_ground/_plat/_rect/_spawns`，改关卡只改这一段。
- 不用 `python -c "..."` 在 PowerShell 里做多行替换（引号会被吃掉），写 `.py` 到 `tools/` 再跑。

## 当前状态（2026-12-09）

M0 已过：一条 140 格关卡可跑跳砍通关，20 只僵尸，死亡重开，HUD，相机跟随+震屏。
详见 `docs/plan/v1-index.md`。

## 待办

- 跑步只有 2 帧，下一步做分层骨骼（头/躯干/持棒臂/腿）让四肢真的摆动
- 场景只有一条街，缺少可交互物件
- 音效已是程序化合成，但还没做混音总线与音量曲线
