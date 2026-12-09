# Zombie Bloom

球棒少女 × 暗影僵尸的 2D 横版动作平台跳跃。Godot 4.7.2，640×360，Windows。

**当前版本 0.1.0** — 第一条完整可玩关卡，详见 [CHANGELOG](CHANGELOG.md)。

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
| S 或 ↓ | 下蹲（可蹲行；蹲下攻击是扫腿） |
| Space / W / Z | 跳，空中再按一次＝二段跳（带空翻） |
| J / K / X | 攻击：三连击 挥棒 → 反手 → 飞踢（伤害随武器变） |
| L 或手柄 Y | 副武器：掷匕首（消耗 1 颗红心） |
| R | 结算后重开 |

## 玩法（恶魔城式）

- **烛台**：挥一下就打碎，掉红心 / 药水 / 武器 / 副武器。
- **红心**：副武器弹药，HUD 左上角显示。
- **药水**：回 1 心血；血量上限 5。
- **武器**：球棒（均衡）／短刀（快、近、弱）／长剑（慢、远、强）／**长鞭**（140px 判定，攻击范围最远），拾取即换，外观与弧光都跟着换。
- **副武器**：匕首，直线飞行，伤害 3。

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

- 主角：OFOX 生成立绘，10 个姿势（idle / run×2 / jump / fall / hurt / attack / kick / crouch / sweep），`assets/art/` 存原图，`tools/build_hero_frames.py` 生成游戏用图。
- 尺寸归一化：每个姿势按"头身比"单独定缩放（`SOURCES` 里的 k），避免跑动或下蹲时人变大。
- 二段运动：跑动起伏、空中拉伸、落地挤压、速度倾斜、跑速联动帧率。
- 三连击每段有不同的判定高度、伤害、弧光形状与位移。
- 音效：`tools/build_sfx.py` 程序化合成（振荡器 + 噪声 + 包络），不是素材包里的 8-bit 音。
- 僵尸与环境：程序化生成，`tools/build_hd_assets.py`；僵尸嘶吼取自 CC0 素材包。
