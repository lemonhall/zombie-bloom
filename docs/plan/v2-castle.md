# 0.2 设计：古堡（GBA 恶魔城参考）

## 参考要点（公开资料）

- **经验曲线**：AoS 的总经验 = `L(L+1)(3L+8)`，L1→L2 需要 62 点，L2→L3 需要 120 点（[RPGClassics 经验表](http://shrines.rpgclassics.com/gba/cvaos/experience.shtml)、[公式页](https://castlevania.fandom.com/wiki/In-Game_Formula)）
- **升级成长**：每级 HP +12，STR 早期每级 +1（[升级指南](https://gamefaqs.gamespot.com/xboxone/332289-castlevania-advance-collection/faqs/73362#1)）
- **房间重生**：离开房间再回来，小怪全部刷新——这是刷经验/刷掉落的基础节奏（[AoS 攻略里的刷怪点](https://gamefaqs.gamespot.com/gba/589456-castlevania-aria-of-sorrow/faqs/63508#5)）
- **地图**：格子化的城堡图，探索过的房间点亮

## 本项目的实现

### 房间

- `CastleData.ROOMS`：6 个房间排成 3×2 的格子，每间 110–140 格宽（≈原先整关的大小）
- 每间房由种子生成：地面段与坑、木平台、石块掩体、僵尸、烛台；数据全部落在 `room_def()` 返回值里，可检查可测试
- 难度 `tier`：房间越深，僵尸越多、血量 +2/级、经验 +6/级

### 连通

```
hall ──right── gallery ──right── corridor ──right── crypt
(crypt) ──left── church ──left── vault
```

- 门是房间边缘的 `Area2D`，走进即触发 `exited(side)`，城堡管理器销毁旧房、生成新房、把玩家放在对面墙边
- 竖直方向用"右门通往下一层"表示（走廊尽头的门读作楼梯），不额外做上下通道
- 房间重建 = 小怪重生，符合参考里的刷怪节奏

### 成长

- 击杀给经验：walker 12 / runner 16 / brute 40，再加 `tier*6`
- 升级：HP 上限 +12 并回血 12，攻击加成 +1（直接加到每次挥击伤害上）
- 死亡不再结束整局：原地复活（`Game.revive()`），同房间重建，等级与经验保留

### 地图屏（M）

- 3×2 格子，未探索为暗色、已探索为蓝灰、当前房间为金色
- 房间名显示在顶部

## 尚未做

- 竖直房间与多层城堡（现在是一条路线 + 一层下降）
- 存档（退出即丢进度）
- 技能树、掉落表解锁、Boss 房
- 房间之间的差异目前只有难度和随机布局，没有手工设计的地标
