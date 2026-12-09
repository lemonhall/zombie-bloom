# Zombie Bloom

球棒少女 × 暗影僵尸的 2D 横版动作平台跳跃。Godot 4.7.2，640×360，Windows。

一座 **120 间房** 的恶魔城式古堡：准线性动线、按空间深度算好的难度、100 种怪、RPG 成长、存档房。

![城堡](docs/m24-map.png)

## 运行

```
E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --path E:\development\zombie-bloom
```

用 Godot 编辑器打开 `project.godot` 也可以。

## 操作

| 键 | 动作 |
| --- | --- |
| A / D 或 ← → | 左右移动 |
| S 或 ↓ | 下蹲（可蹲行；蹲下攻击是扫腿） |
| Space / W / Z | 跳，空中再按一次＝二段跳 |
| J / K / X | 攻击：三连击（伤害随武器变） |
| L 或手柄 Y | 副武器：掷匕首（消耗 1 颗红心） |
| Q 或手柄 LB | 切换主武器（已获得的武器循环） |
| M | 城堡地图 |
| ↑ / F | 在石棺前存档 |
| ↓ | 站在竖井检修口上按下，向下层 |
| R | 死亡后重来 |

---

## 城堡结构（为什么不是网格）

**120 间房，18×14 的格子，但只有 123 条边、平均度数 2.05。**

第一版把每个相邻房间都连起来，结果是一张网——四面都通，没有动线。现在改成：

- 从入口做**深度优先生成一条贯穿全部房间的主线**，再额外开 12 条回环
- 主线纵深 49 间房，长走廊 + 死路支线，才像恶魔城
- 入口强制向右开，不会一进门就掉进墓穴

生成器：`tools/build_castle_map.py` → `scripts/castle/castle_map.gd` + `docs/castle-map.png`。

### 楼层与宽度

| 层 | 房间高度 | 宽度 | 专属段落 |
| --- | --- | --- | --- |
| 塔楼 TOWER | 24 行 | 180 格（9 屏） | 竖井列、横梁、齿轮升降台 |
| 上层 UPPER | 20 行 | 220 格（11 屏） | 双层回廊、书架墙 |
| 地面 GROUND | 16 行 | 200 格（10 屏） | 长柱廊、广场 |
| 墓穴 CRYPT | 12 行 | 170 格（8.5 屏） | 低拱顶、成排墓穴 |
| 深渊 ABYSS | 14 行 | 160 格（8 屏） | 裂谷、尖刺 |

竖直连通用**竖井**：左侧一列可攀爬的壁架，底部是可按 ↓ 下落的检修口。

### 每层专属材质与光照

- 塔楼冷钢灰（铆钉）、上层紫纹大理石、地面暖砂岩、墓穴湿绿苔石、深渊黑曜石裂纹
- 颜色不是调色相，而是按亮度乘以该层色板（否则灰石头会被推到绿色）
- 每处火把/蜡烛周围有暖色光晕
- 前景层（视差 1.3）有石柱、铁链、会摆动的吊灯；背景层（0.55）有拱券、拱顶、铁梁

### 地标与陈设

**房间名决定地标**（`Chapel of Ash` → 管风琴，`Library Stacks` → 书架墙，钟楼 → 大钟/齿轮）：

| 名字关键词 | 地标 |
| --- | --- |
| bell / chime / toll | 大钟 |
| clock / gear / pendulum | 齿轮 |
| library / shelf / archive | 书架墙 |
| chapel / altar / organ | 管风琴 |
| dining / feast / table | 长餐桌 |
| fountain / well / courtyard | 喷泉 |
| throne / crown / ash | 王座 |
| mirror / portrait / ballroom | 巨镜 |
| cell / dungeon / chain | 铁笼 |
| crypt / tomb / bone | 石像 |
| hall / foyer / corridor | 垂旗 |

每个地标带**陈设组合**（长桌配椅子烛台、礼拜堂配长椅帷幕、书库配长凳书堆），再撒 5 件散落杂物。家具共 19 种。

### 平台机制

- 移动平台（水平/垂直，可站上去跟随）
- 脆裂地板（踩 0.4 秒塌，2.6 秒恢复）
- 弹跳板（弹到普通跳跃够不到的高台）
- 尖刺（地面/天花板两种）
- 斜坡瓦片（`/` `\`，三角形碰撞）

---

## 难度是怎么算的

**不是拍脑袋放怪**，而是逆推：`tools/balance_rooms.py` 会算出玩家第一次到某个房间时"应该"是多少级，再按这个数值选怪。

```
经验曲线   exp_total(L) = L(L+1)(3L+8)      ← 照 Aria of Sorrow
最大血量   max_hp(L)    = 5 + 12(L-1)
攻击力     atk(L)       = 2 × 武器倍率 + (L-1)
```

**等级按离入口的空间距离算，不是按主线走多远**：

```
等级 = clamp(1 + 曼哈顿距离 / 2, 1, 17)
```

因为玩家是空间移动的——从入口走三间房到某处，不会因为主线绕了一圈就变成 13 级（早期版本就是这么错的，算出某个近处房间要 13 级、149 血）。

选怪规则：**最多 3 刀砍死**（`怪血量 ≤ 攻击力 × 3`）、经验总和贴近该房间预算、伤害不超过玩家血量的五分之一。

生成器输出 `scripts/game/room_spawns.gd`，每间房长这样：

```
"r0508": {"level": 1, "atk": 2.0, "max_hp": 5, "enemies": [...]}
```

游戏直接从这张表刷怪，通用选择器只作兜底。

实测：在入口房和相邻两间房**站着不动 5 秒**，掉血最多 1 点。

---

## 100 种怪

`tools/build_enemy_roster.py` 生成 100 只，各有**独立外形配方**（身体形态、眼睛数、角、翅膀、壳、尾巴、光环、皇冠、面具、肋骨、锁链 + 配色）和**独立 AI 组合**：

- **运动 30 种**：patrol / chase / charge_line / leap / follow_ground / fly_sine / hover / drift / circle8 / orbit / pendulum / rise / sink / ceiling / burrow / phase / teleport / mimic / backstep / strafe / ricochet / zigzag / wave_walk / spin_move / creep …
- **攻击 28 种**：shot / lob / spread3 / spread5 / mortar / arc_shot / tri_lob / fire_ring / homing / boomerang / mirror_shot / drop_spike / beam / laser_telegraph / ground_wave / poison_cloud / ice_shard / web / curse / summon / spawn_minion / heal / shield / rage / counter / contact / spin / tail_sweep

100 只各配一套**不重复**的（运动, 攻击）组合：`unique pairs: 100 / motions: 30 / attacks: 28`。

![100 只怪](docs/m22-roster.png)

---

## RPG 成长

- 击杀给经验，升级 **+12 上限血、+1 攻击**
- 死亡不结束整局：**原地复活**，等级与经验保留
- **存档房**（7 间）：礼拜堂石棺，按 ↑ 写入 `user://zombie_bloom.save.json`，别处存不了
- 地图屏（M）：已探索/当前/未探索三态

---

## 验证

```
# 95 项断言
<引擎> --headless --path . res://tests/test_runner.tscn

# 31 项验收：120 间房可达、240 次出生落地、走门、竖井、重生、存档、升级、死亡
<引擎> --headless --fixed-fps 60 --path . res://tests/acceptance.tscn

# 100 种怪全体跑一遍
<引擎> --headless --fixed-fps 60 --path . res://tests/enemy_sweep.tscn

# 数值探针
<引擎> --headless --fixed-fps 60 --path . res://tests/survive_probe.tscn   # 站着不动会不会被打死
<引擎> --headless --fixed-fps 60 --path . res://tests/thrower_probe.tscn   # 骨头真的会飞、会打中
```

可视化检查：`facing_check`（朝向）、`pose_sheet`（姿势尺度）、`zone_shot`（各层观感）、`setpiece_shot`（地标）、`crowd_shot`（怪群）。

---

## 资源管线

全部程序化生成，`tools/*.py`：

| 脚本 | 产出 |
| --- | --- |
| `build_castle_map.py` | 120 间地图、名字、主题、连通 |
| `balance_rooms.py` | 每间房的期望等级与怪表 |
| `build_enemy_roster.py` | 100 只怪 + 300 帧精灵 |
| `build_enemy_species.py` | 4 种骨架形态 |
| `build_castle_assets.py` | 城堡地砖、墙、立柱、拱、吊灯、石棺 |
| `build_zone_materials.py` | 五层材质与墙面 |
| `build_structure.py` | 拱券、铁梁、前景石柱、铁链、吊灯 |
| `build_setpieces.py` / `build_furniture.py` | 12 个地标 + 19 件家具 + 斜坡瓦片 |
| `build_hero_frames.py` | 主角 14 个姿势（每姿势单独定缩放） |
| `build_sfx.py` | 14 条程序化音效 |

改完资源后必须做一次导入：

```
<引擎> --headless --path . --import
```

---

## 已知缺口

- 五个 BOSS 房目前只有占位 boss，没有独立招式设计
- 家具是摆件，不能打碎/开箱
- 斜坡瓦片已做好，但还没大量铺进房间
- 存档只存角色与房间，不存已探索地图
