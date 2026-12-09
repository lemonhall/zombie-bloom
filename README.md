# Zombie Bloom

球棒少女 × 暗影僵尸的 2D 横版动作平台跳跃。Godot 4.7.2，640×360，Windows。

![run](docs/m0-run.png)
![hit](docs/m0-hit.png)

跑动循环（两帧交替 + 起伏/倾斜）：
![run cycle](docs/anim-run.png)

## 运行

```
E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --path E:\development\zombie-bloom
```

用 Godot 编辑器打开 `E:\development\zombie-bloom\project.godot` 也可以。

## 操作

| 键 | 动作 |
| --- | --- |
| A / D 或 ← → | 左右移动 |
| Space / W / Z | 跳（长按跳更高） |
| J / K / X | 挥棒 |
| R | 结算后重开 |

## 现状

一条 140 格的关卡：地面断口、木平台、石块掩体、20 只僵尸（3 种体型）、出口结算、死亡重开、心形血量、击杀计数、相机跟随与震屏。

## 验证

```
# 30 项断言
<引擎> --headless --path . res://tests/test_runner.tscn

# 自动通关探测（跑完全程才返回 0）
<引擎> --headless --fixed-fps 60 --path . res://tests/traversal_probe.tscn
```

## 资源与动作

- 主角：OFOX 生成立绘，7 个姿势（idle / run×2 / jump / fall / hurt / attack），`assets/art/` 存原图，`tools/build_hero_frames.py` 生成游戏用图。
- 二段运动：跑动起伏、空中拉伸、落地挤压、速度倾斜、跑速联动帧率。
- 挥击有弧光，死亡是倒地旋转 + 渐隐。
- 僵尸与环境：程序化生成，`tools/build_hd_assets.py`。
- 素材授权：Ninja Adventure 的音效为 CC0。
